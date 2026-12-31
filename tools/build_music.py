# /// script
# requires-python = ">=3.11"
# dependencies = ["numpy", "scipy", "soundfile", "pyloudnorm"]
# ///
"""Plays the themes of the game with recorded instruments, always with the same result.

Run: uv run tools/build_music.py [menu|tavern|battle|victory ...]      No name builds them all.
The first run downloads the notes that it needs (CC0, see sound-credits.md) to tools/.instruments.

A melody is written as "note:beats", and "r" is a rest. "D4:1.5 r:.5" is a D of a beat and a half and a short rest.
"""
import json
import re
import sys
import urllib.parse
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from fnmatch import fnmatch
from functools import cache
from math import gcd
from pathlib import Path

import numpy as np
import pyloudnorm
import soundfile as sf
from scipy.signal import butter, fftconvolve, resample_poly, sosfilt

RATE = 44100
ROOT = Path(__file__).parent
CACHE = ROOT / ".instruments"
OUTPUT = ROOT.parent / "assets/audio/music"
LOUDNESS = -20.0  # LUFS. Quiet, so the effects stay on top.
TAIL = 4.0  # Seconds that the last notes ring.

VCSL = "sgossner/VCSL/7f9e4b50cf48d03092cbcb8091c77bc67cd81409"
VSCO = "sgossner/VSCO-2-CE/52ceb8232052f43e60090dbdccc6eff7d0252ac2"

# Name: (library, folder, files in order of preference, octaves between the file name and the real note).
INSTRUMENTS = {
    "harp": (VCSL, "Folk Harp", ["*_v2_*"], 1),
    "recorder": (VCSL, "Baroque Tenor Recorder/SusVib", ["*"], 1),
    "strumstick": (VCSL, "Strumstick/Finger", ["*_Main_*vl2*"], 1),
    "cello": (VSCO, "Cello Section/susvib", ["*_v1_1*"], 1),
    "viola": (VSCO, "Viola Section/susvib", ["*_v1_1*"], 1),
    "violin": (VSCO, "Solo Violin/Arco Vib", ["*_p.wav"], 0),
    "bass": (VSCO, "Solo Contrabass/Pizz", ["*rr1*"], 1),
    "soft_spiccato": (VSCO, "Cello Section/spic", ["*_v1_RR1*"], 1),
    "spiccato": (VSCO, "Cello Section/spic", ["*_v2_RR1*"], 1),
    "spiccato_2": (VSCO, "Cello Section/spic", ["*_v2_RR2*"], 1),
    "horn": (VSCO, "F Horn/sus", ["*_v3_1*", "*_D4_v1*", "*_F4_v1*"], 1),
    "trombone": (VSCO, "Tenor Trombone/sus", ["*_v3_1*"], 1),
    "trombone_stab": (VSCO, "Tenor Trombone/stac", ["*_v3_rr1*"], 1),
    "drum_low": (VCSL, "Frame Drum", ["*HDrumL_Hit_v2*"], 0),
    "drum_high": (VCSL, "Frame Drum", ["*HDrumS_HitMuted_v2*"], 0),
    "tambourine": (VCSL, "Tambourine 1", ["*Hit_v1*"], 0),
    "darbuka": (VCSL, "Darbuka", ["*2_hit_vl1*"], 0),
    "war_drum": (VSCO, "ethnic/giant/mallet", ["*hit_f_*"], 0),
    "war_drum_soft": (VSCO, "ethnic/giant/mallet", ["*hit_mf*"], 0),
    "war_sticks": (VSCO, "ethnic/giant/sticks", ["*hit_mf*"], 0),
    "bass_drum": (VCSL, "Bass Drum 1", ["*v3*"], 0),
    "snare": (VCSL, "Snare Drum, Rope Tension/Low", ["*low_sn_Main_vl2*"], 0),
}
# Their recordings swell, and a long note would get too loud.
LEVELLED = {"recorder", "cello", "viola", "violin"}
NAMES = {name: i for i, name in enumerate("C C# D D# E F F# G G# A A# B".split())}


def midi(name: str) -> int:
    return NAMES[name[:-1]] + 12 * (int(name[-1]) + 1)


def low(note: int, top: int) -> int:
    while note > top:
        note -= 12
    return note


def cut(sound, frequency, kind):
    return sosfilt(butter(2, frequency, kind, fs=RATE, output="sos"), sound, axis=0)


# Recordings

@cache
def listing(library: str) -> list[str]:
    repo, commit = library.rsplit("/", 1)
    with urllib.request.urlopen(f"https://api.github.com/repos/{repo}/git/trees/{commit}?recursive=1", timeout=60) as answer:
        return [entry["path"] for entry in json.load(answer)["tree"]]


@cache
def files(instrument: str) -> list[Path]:
    """The recordings, best first. Downloads them when they are missing."""
    library, folder, patterns, _ = INSTRUMENTS[instrument]
    place = CACHE / instrument
    if not (place / "done").exists():
        place.mkdir(parents=True, exist_ok=True)

        def fetch(path: str) -> None:
            url = f"https://raw.githubusercontent.com/{library}/{urllib.parse.quote(path)}"
            with urllib.request.urlopen(url, timeout=60) as answer:
                (place / path.rsplit("/", 1)[1]).write_bytes(answer.read())

        wanted = [path for path in listing(library) if path.endswith(".wav") and path.rsplit("/", 1)[0].endswith(folder)
            and any(fnmatch(path.rsplit("/", 1)[1], pattern) for pattern in patterns)]
        if not wanted:
            raise FileNotFoundError(instrument)
        with ThreadPoolExecutor(8) as pool:
            list(pool.map(fetch, wanted))
        (place / "done").touch()
    return [path for pattern in patterns for path in sorted(place.glob("*.wav")) if fnmatch(path.name, pattern)]


def read(path: Path, seconds: float, threshold: float) -> np.ndarray:
    sound, rate = sf.read(path, always_2d=True)
    sound = sound[: int(rate * seconds)].mean(axis=1)
    if rate != RATE:
        sound = resample_poly(sound, RATE // gcd(rate, RATE), rate // gcd(rate, RATE))
    # The silence before the note goes away, or the band would play late.
    return sound[max(0, np.flatnonzero(np.abs(sound) > threshold * np.abs(sound).max())[0] - 60):]


@cache
def recorded(instrument: str) -> dict[int, Path]:
    notes = {}
    for path in files(instrument):
        name = re.search(r"_([A-G]#?\d)[_.]", path.name)
        if name:
            notes.setdefault(midi(name[1]) + 12 * INSTRUMENTS[instrument][3], path)
    return notes


@cache
def tuned(instrument: str, key: int) -> tuple[np.ndarray, float]:
    """A recording at a fixed loudness, and how many semitones it is out of tune."""
    sound = read(recorded(instrument)[key], 9.0, 0.12)
    part = sound[int(0.08 * RATE): int(0.9 * RATE)]
    size = 1 << 18
    spectrum = np.abs(np.fft.rfft(part * np.hanning(len(part)), size))
    frequencies = np.fft.rfftfreq(size, 1 / RATE)
    right = 440 * 2 ** ((key - 69) / 12)
    peaks = []
    for harmonic in (1, 2):
        near = np.abs(frequencies / (right * harmonic) - 1) < 0.035
        peaks.append((spectrum[near].max(), 12 * np.log2(frequencies[near][spectrum[near].argmax()] / right / harmonic)))
    if instrument in LEVELLED:
        window = int(0.25 * RATE)
        level = np.sqrt(np.maximum(fftconvolve(sound ** 2, np.ones(window) / window, "same"), 0)) + 1e-6
        sound = sound * np.clip(np.median(level[: 3 * RATE]) / level, 0.15, 1.6) ** 0.85
    return sound / np.sqrt((sound[: RATE // 2] ** 2).mean()) * 0.1, max(peaks)[1]


def play(instrument, note, seconds, gain, release=0.15, attack=0.0):
    key = min(recorded(instrument), key=lambda other: abs(other - note))
    source, off = tuned(instrument, key)
    size = int((seconds + release) * RATE)
    sound = np.interp(np.arange(size) * 2 ** ((note - key - off) / 12), np.arange(len(source)), source, right=0)
    fade = int(release * RATE)
    sound[-fade:] *= np.cos(np.linspace(0, np.pi / 2, fade)) ** 2
    rise = min(int(attack * RATE), size)
    sound[:rise] *= np.linspace(0, 1, rise) ** 1.5
    return sound * gain


class Song:
    def __init__(self, seconds: float, seed: int):
        self.seconds = seconds
        self.dry = np.zeros((int((seconds + TAIL) * RATE), 2))
        self.wet = np.zeros_like(self.dry)
        self.random = np.random.default_rng(seed)

    def add(self, sound, time, pan=0.0, room=0.3):
        """Pan goes from -1, left, to 1. The players are never exactly in time."""
        start = int(max(0.0, time + self.random.normal(0, 0.006)) * RATE)
        sound = sound[: len(self.dry) - start]
        angle = (pan + 1) * np.pi / 4
        both = np.stack([sound * np.cos(angle), sound * np.sin(angle)], axis=1)
        self.dry[start: start + len(sound)] += both
        self.wet[start: start + len(sound)] += both * room

    def note(self, instrument, note, time, seconds, gain, pan=0.0, room=0.3, release=0.15, attack=0.0):
        self.add(play(instrument, note, seconds, gain * self.random.uniform(0.93, 1.05), release, attack), time, pan, room)

    def line(self, instrument, text, time, beat, gain, pan=0.0, room=0.35, accent=6, held=1.0, release=0.12, attack=0.0, shift=0):
        at = 0.0
        for word in text.split():
            name, beats = word.split(":")
            if name != "r":
                self.note(instrument, midi(name) + shift, time + at * beat, float(beats) * beat * held,
                    gain * (1.12 if at % accent == 0 else 0.94), pan, room, release, attack)
            at += float(beats)

    def drum(self, name, time, gain, pan=0.0, room=0.2):
        sound = read(files(name)[self.random.integers(len(files(name)))], 1.2, 0.1)
        self.add(sound / np.abs(sound).max() * gain * self.random.uniform(0.88, 1.05), time, pan, room)

    def save(self, name: str, loops: bool) -> None:
        t = np.arange(int(1.7 * RATE)) / RATE
        echo = np.random.default_rng(1).standard_normal((len(t), 2)) * np.exp(-t * 4.2)[:, None]
        echo = cut(cut(echo, 4200, "lowpass"), 220, "highpass")
        echo[: int(0.018 * RATE)] = 0.0
        echo /= np.sqrt((echo ** 2).sum(axis=0))
        sound = self.dry + np.stack([fftconvolve(self.wet[:, side], echo[:, side])[: len(self.dry)] for side in (0, 1)], axis=1)
        sound = cut(sound, 38, "highpass")
        sound += 0.8 * cut(sound, 2200, "highpass")
        if loops:
            # The last notes ring over the start, so the loop has no gap.
            size = int(self.seconds * RATE)
            rest = sound[size:]
            sound = sound[:size]
            sound[: len(rest)] += rest
        else:
            sound[-RATE:] *= np.linspace(1, 0, RATE)[:, None] ** 2
        sound *= 10 ** ((LOUDNESS - pyloudnorm.Meter(RATE).integrated_loudness(sound)) / 20)
        assert np.isfinite(sound).all() and np.abs(sound).max() < 0.95, name
        OUTPUT.mkdir(parents=True, exist_ok=True)
        with sf.SoundFile(OUTPUT / f"{name}.ogg", "w", RATE, 2, format="OGG", subtype="VORBIS") as file:
            # libsndfile crashes when it gets a long Vorbis sound in one piece.
            for start in range(0, len(sound), RATE):
                file.write(sound[start: start + RATE])
        print(f"{name}: {len(sound) / RATE:.1f} s, peak {np.abs(sound).max():.2f}")


# Themes

FOLK_CHORDS = {
    "Dm": "D3 A3 D4 F4", "C": "C3 G3 C4 E4", "Am": "A2 E3 A3 C4", "F": "F2 C3 A3 C4", "G": "G2 D3 G3 B3", "Em": "E2 B2 G3 B3"}


def menu():
    """A slow waltz: harp and recorder, and the strings come in later. D dorian."""
    beat = 60 / 80
    bar = 3 * beat
    a = ("D4:1.5 E4:.5 F4:1 A4:2.5 r:.5 G4:1.5 F4:.5 E4:1 C4:2.5 r:.5 "
        "D4:1.5 E4:.5 F4:1 A4:1.5 C5:.5 A4:1 G4:1 E4:1 C4:1 D4:2.5 r:.5")
    b = ("A4:2 C5:1 G4:2.5 r:.5 B4:1.5 A4:.5 G4:1 A4:2.5 r:.5 "
        "C5:1.5 A4:.5 F4:1 G4:1 E4:1 C4:1 E4:1.5 F4:.5 E4:1 D4:2.5 r:.5")
    b_low = "F4:3 E4:3 E4:3 D4:3"
    c = ("E4:3 C4:2 D4:1 F4:3 A4:2 G4:1 G4:2 E4:1 D4:2.5 r:.5 E4:1.5 D4:.5 C4:1 D4:2.5 r:.5")
    a_chords = "Dm Dm C Am Dm F C Dm"
    b_chords = "F C G Dm F C Am Dm"
    chords = " ".join(["Dm Dm", a_chords, b_chords, "Dm C Am Dm", a_chords, "Am Am F F C G Am Dm", b_chords, "Dm Dm"]).split()
    song = Song(len(chords) * bar, 5)
    for i, chord in enumerate(chords):
        notes = [midi(name) for name in FOLK_CHORDS[chord].split()]
        time = i * bar
        calm = 30 <= i < 38
        steps = [(0, 0), (0.5, 1), (1, 2), (1.5, 3), (2, 2), (2.5, 1)] if i % 2 == 0 and not calm else [(0, 0), (1, 2), (1.5, 3), (2, 1)]
        for step, n in steps:
            song.note("harp", notes[n], time + step * beat, 2.6, 0.67 if step == 0 else 0.49, -0.25, 0.35, 0.8)
        if i >= 2 and i < len(chords) - 2:
            song.note("cello", notes[0], time - 0.05, bar, 0.26, 0.25, 0.4, 0.5, 0.35)
        if 10 <= i < 18 or 22 <= i < 30 or 38 <= i < 46:
            song.note("viola", notes[2], time - 0.05, bar, 0.2, 0.4, 0.45, 0.5, 0.4)
    song.line("recorder", a, 2 * bar, beat, 0.95, 0.08, 0.45, 3)
    for start in (10, 38):
        song.line("violin", b, start * bar, beat, 0.62, 0.15, 0.5, 3, release=0.2, attack=0.05)
        song.line("recorder", b_low, (start + 4) * bar, beat, 0.4, -0.1, 0.5, 3, release=0.2)
    song.line("violin", a, 22 * bar, beat, 0.6, 0.15, 0.5, 3, release=0.2, attack=0.05)
    song.line("recorder", c, 30 * bar, beat, 0.85, 0.08, 0.5, 3)
    song.save("menu", True)


def tavern():
    """A dance for the tavern: strumstick, bass and hand drums under a recorder and a violin. A minor, 6/8."""
    beat = 60 / 104 / 3
    bar = 6 * beat
    a = ("A4:2 B4:1 C5:2 A4:1 B4:2 G4:1 D4:2 r:1 A4:2 B4:1 C5:1 D5:1 C5:1 B4:3 E4:2 r:1 "
        "A4:2 B4:1 C5:2 E5:1 D5:2 B4:1 G4:2 r:1 A4:2 F4:1 G4:2 B4:1 A4:4 r:2")
    b = ("E5:3 C5:2 D5:1 D5:3 B4:2 r:1 C5:2 B4:1 A4:2 B4:1 G4:3 E4:2 r:1 "
        "A4:2 B4:1 C5:3 G4:2 A4:1 E4:3 B4:2 C5:1 B4:2 G4:1 A4:4 r:2")
    b_low = "A4:3 G4:3 G4:3 G4:3 E4:3 E4:3 E4:3 B3:3 C4:3 C4:3 C4:3 C4:3 D4:3 D4:3 C4:4 r:2"
    c = ("A4:3 C5:2 A4:1 G4:3 E4:2 r:1 B4:2 A4:1 G4:3 A4:3 E4:2 r:1 "
        "F4:2 A4:1 C5:3 G4:2 E4:1 C5:3 B4:2 A4:1 G4:3 A4:4 r:2")
    parts = {"-": "Am Am G Am", "a": "Am G Am Em Am G F Am", "A": "Am G Am Em Am G F Am", "b": "C G Am Em F C G Am", "c": "F C G Am F C Em Am"}
    form = "-aAb-cAba-cb"
    bars = [(part, i, chord) for part in form for i, chord in enumerate(parts[part].split())]
    song = Song(len(bars) * bar, 5)
    for i, (part, n, chord) in enumerate(bars):
        notes = [midi(name) for name in FOLK_CHORDS[chord].split()]
        time = i * bar
        full = part in "Ab"
        song.note("bass", low(notes[0], 47), time, 2.4 * beat, 0.62, 0, 0.08, 0.12)
        song.note("bass", low(notes[1], 47), time + 3 * beat, 2.4 * beat, 0.46, 0, 0.08, 0.12)
        for step, pair in ((0, (1, 2)), (2, (2, 3)), (3, (1, 2)), (5, (2, 3))):
            for m, string in enumerate(pair):
                song.note("strumstick", notes[string], time + step * beat + m * 0.012, 1.6 * beat, 0.4 if step % 3 == 0 else 0.27, -0.35, 0.2, 0.12)
        song.drum("drum_low", time, 0.42, 0.05)
        song.drum("drum_high", time + 3 * beat, 0.2, 0.15)
        if part != "-":
            song.drum("drum_high", time + 5 * beat, 0.11, 0.15)
        if n % 4 == 3 or part == "-" and i > 4:
            song.drum("darbuka", time + 4 * beat, 0.14, -0.2)
            song.drum("darbuka", time + 5 * beat, 0.18, -0.2)
        if full:
            song.drum("tambourine", time + 3 * beat, 0.09, 0.35)
            for step in (0, 2, 3, 5):
                root = notes[0] if notes[0] >= 45 else notes[0] + 12
                song.note("soft_spiccato", root, time + step * beat, 0.25, 0.29 if step % 3 == 0 else 0.19, 0.3, 0.25, 0.1)
        if part in "bc":
            song.note("viola", notes[2], time - 0.04, bar, 0.2, 0.45, 0.4, 0.3, 0.2)
        if n > 0:
            continue
        if part == "a":
            song.line("recorder", a, time, beat, 0.95, 0.1, held=0.93, release=0.07)
        elif part == "A":
            song.line("violin", a, time, beat, 0.85, 0.15, held=0.95, release=0.08, attack=0.012)
        elif part == "b":
            song.line("recorder", b, time, beat, 0.95, 0.1, held=0.93, release=0.07)
            song.line("violin", b_low, time, beat, 0.42, 0.35, 0.4, held=0.97, attack=0.03)
        elif part == "c":
            song.line("violin", c, time, beat, 0.8, 0.15, held=0.96, attack=0.02)
    song.save("tavern", True)


# Root, fifth and third of the low strings, and the chord of the brass.
BATTLE_CHORDS = {
    "Dm": ("D3 A3 F3", "D3 A3 D4 F4"), "Bb": ("A#2 F3 D3", "A#2 F3 D4 F4"), "C": ("C3 G3 E3", "C3 G3 C4 E4"),
    "Gm": ("G2 D3 A#2", "G2 D3 A#3 D4"), "A": ("A2 E3 C#3", "A2 E3 A3 C#4")}


def battle():
    """War drums, low strings and horns. No cymbals: they would sound like a parry. D minor, 4/4."""
    beat = 60 / 136
    bar = 4 * beat
    a = ("D4:1.5 F4:.5 A4:2 A#4:1.5 A4:.5 F4:2 G4:1.5 A4:.5 G4:1 E4:1 D4:3 r:1 "
        "D4:1.5 F4:.5 A4:2 D5:1.5 C5:.5 A#4:2 A#4:1.5 A4:.5 G4:1 F4:1 E4:3 r:1")
    a_low = "F4:4 D4:4 E4:4 D4:3 r:1 A4:4 F4:4 D4:4 C#4:3 r:1"
    b = ("D5:3 C5:1 C5:2 G4:2 A4:3 F4:1 A4:2.5 r:1.5 "
        "A#4:1.5 C5:.5 D5:2 E5:1.5 D5:.5 C5:2 C#5:3 A4:1 C#5:2.5 r:1.5")
    b_low = "A#3:4 G3:4 F3:4 D3:3 r:1 D3:4 G3:4 E3:4 A3:3 r:1"
    c = ("G3:1.5 A3:.5 A#3:2 D4:3 C4:1 A3:1.5 G3:.5 F3:2 A3:3 r:1 "
        "A#3:1.5 C4:.5 D4:2 E4:1.5 D4:.5 C4:2 C#4:3 E4:1 C#4:2.5 r:1.5")
    parts = {"-": "Dm Dm Dm Dm", "a": "Dm Bb C Dm Dm Bb Gm A", "A": "Dm Bb C Dm Dm Bb Gm A", "b": "Bb C Dm Dm Bb C A A", "c": "Gm Gm Dm Dm Bb C A A"}
    bars = [(part, i, chord) for part in "-aAb-cAb" for i, chord in enumerate(parts[part].split())]
    song = Song(len(bars) * bar, 5)
    for i, (part, n, chord) in enumerate(bars):
        strings, brass = ([midi(name) for name in text.split()] for text in BATTLE_CHORDS[chord])
        time = i * bar
        full = part in "Ab"
        # Eighths with the accents in 3-3-2.
        for step, tone in enumerate((0, 0, 1, 0, 0, 1, 0, 2)):
            accent = step in (0, 3, 6)
            if part == "-" and n < 2 and not accent:
                continue
            at = time + step * beat / 2
            song.note(("spiccato", "spiccato_2")[step % 2], strings[tone], at, 0.3, 0.62 if accent else 0.34, 0.25, 0.22, 0.1)
            if accent:
                song.note("bass", low(strings[tone], 44), at, beat * 0.7, 0.5, 0, 0.08, 0.12)
        song.drum("war_drum", time, 0.84, -0.1, 0.3)
        song.drum("war_drum_soft", time + 1.5 * beat, 0.57, -0.1, 0.3)
        song.drum("war_drum_soft", time + 3 * beat, 0.65, -0.1, 0.3)
        if i % 2:
            song.drum("war_sticks", time + 2.5 * beat, 0.27, 0.3, 0.3)
            song.drum("war_sticks", time + 3.5 * beat, 0.38, 0.3, 0.3)
        if full:
            song.drum("bass_drum", time, 0.57, 0, 0.3)
        if part != "-":
            roll = ((1, 0.32), (2.5, 0.15), (3, 0.25), (3.25, 0.19), (3.5, 0.28), (3.75, 0.34)) if n % 4 == 3 else ((1, 0.32), (3, 0.32), (3.5, 0.13))
            for at, gain in roll:
                song.drum("snare", time + at * beat, gain * (1.15 if full else 0.85), 0.15, 0.25)
        if part in "aAc" and n % 2:
            for at in (3, 3.5) if full else (3,):
                for note in brass[1:]:
                    song.note("trombone_stab", note, time + at * beat, 0.25, 0.5, 0.35, 0.35, 0.12)
        if part == "b":
            for note in brass[1:]:
                song.note("trombone", note, time, bar * 0.92, 0.24, 0.35, 0.4, 0.25, 0.08)
        if n > 0:
            continue
        if part in "aA":
            song.line("horn", a, time, beat, 0.95 if part == "a" else 0.85, -0.13, 0.4, 4, 0.95)
        if part == "A":
            song.line("violin", a, time, beat, 0.55, 0.1, 0.4, 4, 0.97, attack=0.02)
            song.line("viola", a_low, time, beat, 0.4, 0.4, 0.4, 4, release=0.2, attack=0.1)
        elif part == "b":
            song.line("violin", b, time, beat, 0.72, 0.1, 0.4, 4, 0.97, attack=0.02)
            song.line("horn", b_low, time, beat, 0.5, -0.25, 0.4, 4, release=0.2)
        elif part == "c":
            song.line("horn", c, time, beat, 0.95, -0.13, 0.4, 4, 0.95)
            song.line("viola", c, time, beat, 0.4, 0.4, 0.4, 4, 0.97, attack=0.05, shift=12)
    song.save("battle", True)


def victory():
    """The horns of the battle, now in D major. It plays once."""
    beat = 60 / 120
    song = Song(9 * beat, 5)
    for i in range(8):
        song.drum("snare", i * beat / 8, 0.12 + 0.04 * i, 0.15, 0.25)
    song.line("horn", "D4:.75 D4:.25 F#4:1 A4:2 A#4:2 C5:2 D5:3.5", beat, beat, 0.95, -0.13, 0.4, 4, 0.95, 0.4)
    song.line("violin", "D4:.75 D4:.25 F#4:1 A4:2 A#4:2 C5:2 D5:3.5", beat, beat, 0.55, 0.1, 0.4, 4, 0.97, 0.4, 0.02)
    for at, beats, chord in ((1, 4, "D3 A3 D4 F#4"), (5, 2, "A#2 F3 A#3 D4"), (7, 2, "C3 G3 C4 E4"), (9, 3.5, "D3 A3 D4 F#4")):
        notes = [midi(name) for name in chord.split()]
        for note in notes:
            song.note("trombone", note, at * beat, beats * beat * 0.94, 0.26, 0.35, 0.4, 0.4, 0.04)
        song.note("spiccato", low(notes[0], 50), at * beat, 0.6, 0.8, 0.25, 0.3, 0.3)
        song.drum("war_drum", at * beat, 0.84, -0.1, 0.3)
        song.drum("bass_drum", at * beat, 0.57, 0, 0.3)
    song.save("victory", False)


THEMES = {theme.__name__: theme for theme in (menu, tavern, battle, victory)}

if __name__ == "__main__":
    if unknown := set(sys.argv[1:]) - set(THEMES):
        sys.exit("unknown themes: " + ", ".join(sorted(unknown)))
    for name in sys.argv[1:] or THEMES:
        THEMES[name]()
