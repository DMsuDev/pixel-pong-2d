# Shared data, shared scenes and release implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans. Steps use checkbox syntax.

**Goal:** Close audit points 5, 6, 8 and 9.

**Spec:** `.claude/docs/specs/2027-01-01-shared-data-and-release-design.md`

## Global constraints

- Branch `refactor/shared-data`. Ask before committing, merging and tagging. No push. No co-author lines.
- The local lines of `project.godot` and `export_presets.cfg` stay out of every commit.
- Only the version label is new on screen.

## Review focus

- A moved wall moves the limits of the AI, also the AI that the test room creates (`match`, `room`).
- A power-up that a map does not allow (mirror in the dungeon) is still left out (`maps`).
- The inherited scenes hold the same values as before (dump before and after).
- The export takes the project version when its own fields are empty (check the documentation).

### Task 1: AI walls

- [x] Test: `AiController.limits(radius) -> Vector2` gives (132, 448) and follows a moved wall.
- [x] Code: exports `top_wall`, `bottom_wall` in `ai_controller.gd`, set in `match.tscn` and `test_room.gd`.

### Task 2: Power-ups

- [x] Tests: each `Items.kinds` entry has animation, icon and button; `start_power` takes a `PowerKind`.
- [x] Code: `power_kind.gd` (`id`, `time`, `target`), `assets/power_ups/kinds/*.tres`, `Items.kind_of(id)`,
      `PowerUp.kind: PowerKind`, `Team.start_power(kind: PowerKind)` without `power_time`.

### Task 3: Inherited scenes

- [x] Test: each red and blue scene inherits its base.
- [x] Scenes: `cart.tscn`, `shield_wall.tscn`, `score_banner.tscn`, `crystal.tscn`. The dump does not change.

### Task 4: Version and README

- [x] Test: `%Version` of the main menu and the README badge match `application/config/version`, which is `1.0.0`.
- [x] Code: the setting, the label, `README.md`, pictures in `.github/media/`.
- [x] Run every suite. Show the pictures. Ask for the commits, the merge and the tag.
