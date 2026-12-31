# /// script
# requires-python = ">=3.11"
# dependencies = ["numpy", "scipy", "soundfile"]
# ///
"""Mixes the recordings of tools/sounds into the parry and the explosion, always with the same result.

Run: uv run tools/build_sounds.py [name ...]      No name builds them all.
Every file comes out equally loud. The mix lives in volume_db of each cue, in assets/audio/cues.
The other sounds come from build_sounds.gd.
"""
import sys
from functools import cache
from math import gcd
from pathlib import Path

import numpy as np
import soundfile as sf
from scipy.signal import butter, fftconvolve, resample_poly, sosfilt

RATE = 44100
ROOT = Path(__file__).parent
SOURCES = ROOT / "sounds"
OUTPUT = ROOT.parent / "assets/audio/sfx"
LOUDNESS = -15.0  # dB of the loudest 0.1 seconds, weighted like the ear
CEILING = 0.89


@cache
def read(name: str) -> np.ndarray:
    files = sorted(SOURCES.glob(name + ".*"))
    if len(files) != 1:
        raise FileNotFoundError(f"{name}: {len(files)} files")
    sound, rate = sf.read(files[0], always_2d=True)
    sound = sound.mean(axis=1)
    if rate != RATE:
        step = gcd(rate, RATE)
        sound = resample_poly(sound, RATE // step, rate // step)
    # The silence before the hit goes away: a late sound feels like lag.
    start = np.flatnonzero(np.abs(sound) > 0.06 * np.abs(sound).max())[0]
    return sound[max(0, start - 60):] / np.abs(sound).max()


def cut(sound, low=0.0, high=0.0):
    if low:
        sound = sosfilt(butter(2, low, "highpass", fs=RATE, output="sos"), sound)
    if high:
        sound = sosfilt(butter(2, min(high, 20000), "lowpass", fs=RATE, output="sos"), sound)
    return sound


def layer(name, gain=1.0, at=0.0, pitch=0.0, low=0.0, high=0.0, length=0.0):
    """One recording: pitch in semitones, low and high in Hz, times in seconds."""
    sound = read(name)
    if pitch:
        ratio = 2.0 ** (pitch / 12.0)
        sound = np.interp(np.arange(0, len(sound) - 1, ratio), np.arange(len(sound)), cut(sound, high=RATE / 2.2 / max(ratio, 1.0)))
    if length:
        sound = sound[: int(length * RATE)].copy()
        fade = min(len(sound), int(max(0.012, length * 0.35) * RATE))
        sound[-fade:] *= np.cos(np.linspace(0, np.pi / 2, fade)) ** 2
    sound = cut(sound, low, high)
    return int(at * RATE), sound / max(np.abs(sound).max(), 1e-9) * gain


@cache
def stone_room() -> np.ndarray:
    """The echo of the room: noise that dies in less than half a second."""
    t = np.arange(int(0.45 * RATE)) / RATE
    echo = cut(np.random.default_rng(7).standard_normal(len(t)) * np.exp(-t * 22.0), 300, 6000)
    echo[: int(0.008 * RATE)] = 0.0
    return echo / np.sqrt((echo ** 2).sum())


def mix(*layers, room=0.12, length=0.0):
    """Sums the layers in the same stone room. Too much room makes a hit sound far away."""
    size = max(start + len(sound) for start, sound in layers)
    total = np.zeros(size + int(0.45 * RATE))
    for start, sound in layers:
        total[start:start + len(sound)] += sound
    if room:
        total += room * fftconvolve(total, stone_room())[: len(total)]
    return finish(total, length)


def weigh(sound):
    """What the ear hears: less bass and a little more of the high middle."""
    return cut(sound, 120) + 0.4 * cut(sound, 2000)


def loudness(sound) -> float:
    size = min(len(sound), int(0.1 * RATE))
    total = np.concatenate([[0.0], np.cumsum(weigh(sound) ** 2)])
    return 10 * np.log10((total[size:] - total[:-size]).max() / size + 1e-12)


def finish(sound, length=0.0):
    sound = cut(sound, 35)
    if length:
        sound = sound[: int(length * RATE)]
    for _ in range(4):
        sound = sound * 10 ** ((LOUDNESS - loudness(sound)) / 20)
        # Peaks bend instead of breaking.
        knee = 0.6
        over = np.abs(sound) > knee
        sound[over] = np.sign(sound[over]) * (
            knee + (CEILING - knee) * np.tanh((np.abs(sound[over]) - knee) / (CEILING - knee)))
    loud = np.flatnonzero(np.abs(sound) > 0.0015)
    sound = sound[: loud[-1] + 1]
    fade = min(len(sound), int(0.02 * RATE))
    sound[-fade:] *= np.linspace(1, 0, fade)
    return sound


# Partials of the parry: (frequency ratio, volume, seconds to fade).
WOOD = [(1.0, 1.0, 0.05), (2.57, 0.5, 0.025), (4.7, 0.25, 0.012)]
IRON = [(1.0, 1.0, 0.45), (2.76, 0.6, 0.3), (5.4, 0.35, 0.16), (8.93, 0.18, 0.08)]


def strike(frequency, material, gain=1.0, at=0.0, seconds=0.9):
    """A body that rings. Each partial is a pair slightly out of tune, so it shimmers like real iron."""
    t = np.arange(int(seconds * RATE)) / RATE
    sound = sum(
        volume * np.exp(-t / fade) * (np.sin(2 * np.pi * frequency * ratio * t) + 0.35 * np.sin(2 * np.pi * frequency * ratio * 1.004 * t))
        for ratio, volume, fade in material)
    return int(at * RATE), sound / np.abs(sound).max() * gain


L = layer


def crack(name, gain=0.8, pitch=0.0):
    """The first instant of a bang without its bass. It is what makes a hit feel close."""
    return L(name, gain, pitch=pitch, low=1500, length=0.09)


def parry(i):
    """The bright iron of the first version of the game, with the bite of two real blades."""
    tone = 2.0 ** ([0, 2, -2, 3, -1][i] / 12.0)
    second = [1.5, 1.5, 1.5, 1.335, 1.335][i]
    clash = ["clash/sword_clash.4", "clash/sword_clash.10", "clash/sword_clash.1", "clash/sword_clash.7", "clash/sword_clash.6"][i]
    return mix(
        strike(210 * tone, WOOD, 0.6), strike(740 * tone, IRON, 1.0), strike(740 * second * tone, IRON, 0.55, at=0.03, seconds=0.7),
        L(clash, 0.4, low=1800, length=0.25), L("bfh/bfh1_metal_hit_04", 0.35), room=0.1, length=0.95)


def explosion(i):
    bang = ["bang/bang_06", "bang/bang_09", "bang/cannon_01", "bang/cannon_04"][i]
    snap = ["bang/cannon_03", "bang/cannon_05", "bang/shot_02", "bang/shot_03"][i]
    crash = ["wm/wood_falling_05", "bfh/bfh1_wood_falling_01", "wm/wood_falling_01", "wm/wood_falling_06"][i]
    return mix(
        L(bang, 1.0, pitch=-1), crack(snap, 0.9), L(snap, 0.5), L("battle/cannon_fire", 0.35, length=0.5),
        L("battle/cannon_hit_ship_short", 0.25, at=0.04, pitch=i, length=1.0), L(crash, 0.35, at=0.16), room=0.1, length=1.6)


VARIANTS = {parry: 5, explosion: 4}


def main(names: list[str]) -> None:
    unknown = set(names) - {make.__name__ for make in VARIANTS}
    if unknown:
        sys.exit("unknown sounds: " + ", ".join(sorted(unknown)))
    for make, count in VARIANTS.items():
        if names and make.__name__ not in names:
            continue
        for i in range(count):
            sound = make(i)
            assert np.isfinite(sound).all() and np.abs(sound).max() <= CEILING + 0.01, make.__name__
            sf.write(OUTPUT / f"{make.__name__}_{i + 1}.wav", sound, RATE, subtype="PCM_16")
            print(f"{make.__name__}_{i + 1:<3} {len(sound) / RATE:.2f} s  loudness {loudness(sound):6.1f}  peak {np.abs(sound).max():.2f}")


if __name__ == "__main__":
    main(sys.argv[1:])
