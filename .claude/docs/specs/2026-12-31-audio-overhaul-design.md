# Audio overhaul

## Effects

Recordings were tried for every effect on 2026-12-31. The user heard them in the game and kept two:

- Parry: the original iron ring with real blades on top, in 5 takes.
- Explosion of the train: 4 takes mixed from recordings.

Both cues are an `AudioStreamRandomizer` that also changes the pitch and the volume a little.
All the other effects stay as they were, made by `tools/build_sounds.gd`.

## Music

The first theme was synthetic, played almost 7 notes per second in a loop of 29 seconds, and it was painful.
It is gone. `tools/build_music.py` plays the new ones with recorded instruments:

| File | Where | Length |
|---|---|---|
| `menu.ogg` | Menu | 108 s, loops |
| `tavern.ogg` | Tavern | 97 s, loops |
| `battle.ogg` | Dungeon, castle and cavern | 99 s, loops |
| `victory.ogg` | End of a match | 8 s, once |

- The user chose the themes from short previews. The tavern dance was the first idea for every match.
- Each map takes its music from `assets/match/maps.tres`, next to its gate.
- The battle has no cymbals or anvils, because they would sound like a parry.
- `music_dip` in a `SoundCue` lowers the music while that sound starts. The goal and the explosion use 6 dB.
  It moves an effect of the Music bus, so the volume that the player chose does not change.
