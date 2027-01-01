# Gamepad rumble implementation plan

**Goal:** per player gamepad rumble on the strong events of a match.
**Spec:** `.claude/docs/specs/2027-01-01-gamepad-rumble-design.md` (values and events are there).

## Review focus

- A cue for the AI or for a keyboard player must not move a pad (`rumble`).
- A parry must not cut the shake of a broken cart (`rumble`).
- The pause leaves no motor running (`rumble`).

### Task 1: cue and autoload

- [x] Test `tests/test_rumble.gd`: who gets a cue, priority, pause, setting at 0.
- [x] `RumbleCue` (`weak`, `strong`, `time`), `Rumble` (`play`, `preview`, `is_shaking`, signal `shook`),
      `Controls.pad_of`, `GameSettings.vibration`, six `.tres`.

### Task 2: events

- [x] Test: a break, a goal, TNT, dragon, landing and parry reach the right player.
- [x] Exports in `cart.gd`, `shots.gd`, `items.gd`, `match.gd`, set in the scenes.

### Task 3: settings and test room

- [x] Test: the value is saved, the row exists, the test room has a button for each cue.
- [x] Slider row, GDD lines, buttons in the test room.
- [x] Every suite, pictures, ask for the commits.
