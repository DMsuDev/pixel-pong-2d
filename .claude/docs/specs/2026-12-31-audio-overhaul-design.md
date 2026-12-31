# Audio overhaul

## Effects

Recordings were tried for every effect on 2026-12-31. The user heard them in the game and kept two:

- Parry: the original iron ring with real blades on top, in 5 takes.
- Explosion of the train: 4 takes mixed from recordings.

Both cues are an `AudioStreamRandomizer` that also changes the pitch and the volume a little.
All the other effects stay as they were, made by `tools/build_sounds.gd`.

## Music

Not started. Approved so far:

- A calm theme for the menu and a livelier one for the match, 1.5 to 2 minutes each, plus a short victory ending.
- Recorded instruments, rests, and no constant high notes. The first theme played almost 7 notes per second
  in a loop of 29 seconds, and it was painful.
- The music goes down a little under the explosions.
