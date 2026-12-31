# Gate Transitions and Icon Implementation Plan

**Goal:** No hard cuts between screens, a loading screen of the game itself, and its own icon.

**Architecture:** `Gate` is an autoload scene above everything. It is the only place that changes scenes. The boot picture is a capture of that same scene.

**Spec:** `.claude/docs/specs/2026-12-31-gate-transitions-and-icon-design.md`. Run in the current session, on `feat/transitions-and-icon`.

## Constraints

- Scenes are edited only through Godot AI. Every commit needs the user's yes.
- Tuned values are `@export`. Tests run headless, each suite with a time limit.

## Review Focus

1. Accept pressed twice on Rematch: one change of screen (Task 2).
2. A path that does not load: the gate opens again and the game goes on (Task 2).
3. Main menu from the pause: the game is not left stopped (Task 2).
4. A key pressed behind the closed gate: it chooses nothing (Task 2).
5. Coming back to a submenu whose signs were cut: they are whole again (Task 3).

### Task 1: Art and sounds of the gate

Files: `assets/gate/tavern_*`, `assets/gate/castle_*` (Aseprite sources next to each PNG), `tools/build_sounds.gd`, cues `gate_slam` and `gate_open`

- [x] Leaves of 480x540 with the colors of the art guide, and a sheet for the user

### Task 2: Gate

Files: `scenes/gate/gate.tscn`, `scripts/gate/gate.gd`, `tests/test_gate.gd`, `tests/run.gd`, `scripts/menu/main_menu.gd`, `scripts/menu/pause_menu.gd`, `scripts/match/result_menu.gd`, `scripts/match/match.gd`

- [x] `Gate.go_to(path: String, title := "", detail := "", haste := 1.0)`, `Gate.start_closed()`, `Gate.is_busy: bool`
- [x] Tests of the review focus, 1 to 4

### Task 3: Hit between menus

Files: `scripts/menu/main_menu.gd`, `scripts/ui/hanging_menu.gd`, `tests/test_menus.gd`

- [x] Test 5 of the review focus, and the menu suites still pass

### Task 4: Icon and boot picture

Files: `assets/icon/icon_*.aseprite`, `assets/icon/icon.png`, `assets/icon/icon.ico`, `tools/build_icon.gd`, `assets/gate/boot.png`, `project.godot`

- [x] Check the exported `.exe`: icon, boot picture and no jump when the gate opens

### Task 5: Documents

- [x] `gdd.md` and `art-style.md`
