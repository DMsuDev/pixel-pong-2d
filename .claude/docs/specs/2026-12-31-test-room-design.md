# Test room

Approved on 2026-12-31.

**Why:** to look at a power-up, a weapon or an effect, someone had to play until it came up.

## What it is

- `scenes/dev/test_room.tscn`, opened with F6. No menu leads to it, and it stays out of the exports.
- It runs the real match, next to a panel. The window grows to make room, so the panel never covers the court.
- Trains and towers only come when asked for.
- The chosen side gets the power-ups, the attacks and the breaks.
- Each weapon can come alone. A train can be one of the four sorts, or four cars chosen by hand.
- Time can stop, go slower or advance one drawn frame.
- A click on the court shows the last effect again, there.
- The cavern is always dark, here too.

## Approaches

- **The real match with a panel (chosen):** what is tested is what is played.
- **Secret keys in the match:** quicker to make, but they mix development code with the game.
- **A room with its own rules:** it would stop matching the game.

## Not included

Saved setups, and changing values from the panel. The inspector already does that.
