# Effects and shaders implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** One node creates every effect in the right layer, and one file holds the noise and the colors of fire and smoke.

**Architecture:** `Effects` is a scene with three layers, placed in `match.tscn` and `backdrop.tscn`. `Items` and `Shots` get it through `@export`, and `Obstacle` through the group `effects`. The five fire and smoke shaders include one `.gdshaderinc`.

**Tech stack:** Godot 4.8, typed GDScript, GL Compatibility.

**Spec:** `.claude/docs/specs/2027-01-01-effects-and-shaders-design.md`

## Global constraints

- Branch `refactor/effects-and-shaders`. Ask the user before each commit. No push, no merge.
- No co-author lines. Leave the local lines of `project.godot` and `export_presets.cfg` out of every commit.
- Scenes are edited through Godot AI, on the session of this folder.
- Code, comments and commits are in English. Every tunable value is an `@export`.
- Tests: `<godot> --headless --path . --script tests/run.gd -- <names>`, with a time limit and with `APPDATA` set to a
  temporary folder, because `test_menus` resets the saved settings. The full run goes in four groups at the same time.
- After a new `class_name` or asset, run `--headless --import` twice.

## Review focus

- An unknown effect name: an error in the log and no crash (Task 1).
- Two balls in play: the added one is also over the `Middle` layer (Task 1).
- The smoke of the train goes over the cars behind the engine: the explosion is over it (Task 1).
- A rematch or a reset of the test room: no effect of the last match stays (Task 1, `room`).
- A dragon, a goal and the train at once: every shader compiles and looks the same as before (Task 2).

---

### Task 1: The `Effects` node

**Files:**
- Create: `scripts/effects/effects.gd`, `scenes/effects/effects.tscn`, `tests/test_effects.gd`
- Move, with their `.uid`: `scripts/menu/one_shot_effect.gd` to `scripts/effects/`, `scenes/menu/one_shot_effect.tscn` to `scenes/effects/`
- Modify: `scripts/match/match.gd`, `scripts/match/items.gd`, `scripts/cannon/shots.gd`, `scripts/obstacles/obstacle.gd`, `scripts/menu/backdrop.gd`, `scripts/dev/test_room.gd`
- Modify: `scenes/match/match.tscn`, `scenes/menu/backdrop.tscn`, `scenes/dev/test_room.tscn`, the three scenes `scenes/obstacles/*_obstacle.tscn`
- Test: `tests/test_effects.gd`, `tests/test_room.gd`, `tests/run.gd`

**Interfaces, all in `class_name Effects extends Node2D`:**
- `@export var effect_scene: PackedScene`, `@export var crater_scene: PackedScene`
- `@export var blasts: Dictionary[StringName, PackedScene]` with the keys `goal`, `hit` and `miss`
- `@export var under_the_ball: Array[StringName] = [&"explosion", &"pickup", &"dust", &"splinters", &"rubble"]`
- `func play(effect: StringName, at: Vector2) -> void`
- `func blast(kind: StringName, at: Vector2, way := Vector2.RIGHT) -> void`
- `func add_crater(at: Vector2) -> void`
- `func clear() -> void`

Every place is global and is rounded to whole pixels. An unknown name calls `push_error` and adds nothing.

- [ ] **Step 1: Write the failing test.** `tests/test_effects.gd` extends `test_match.gd`, and `run.gd` lists it as `effects`.
  A helper compares two canvas items by their total `z_index`, and by tree order when it is the same.
  - `play(&"explosion")`, `play(&"pickup")`, `play(&"dust")`: over `%Train`, its `%Smoke`, `%CartRed` and `%CartBlue`, and under `%Ball` and a ball added to `%Balls`.
  - `play(&"parry")`, `play(&"impact")`, `play(&"muzzle")`, and `blast` with each of the three kinds: over `%Ball`.
  - `add_crater`: under an obstacle in `%Items`, `%Train` and `%CartRed`.
  - `%Items.explode(at)`: its sprite is a child of `%Effects/Middle`. The same for `break_apart()` of an obstacle.
  - `play(&"parry", Vector2(100.4, 200.6))` lands on `Vector2(100, 201)`.
  - `play(&"nothing", at)` adds no node.
- [ ] **Step 2: Run `effects`.** Expected: FAILED, the suite finds no `Effects`.
- [ ] **Step 3: Write the script and the scene.** Root `Effects` in the group `effects`, with `Floor` (z 0), `Middle` (z 2) and `Top` (z 3).
- [ ] **Step 4: Place it.** In `match.tscn` it replaces the old `Effects` node, keeps the unique name and goes right before `Items`.
  The balls have z 2 too and come later in the tree, so they stay over `Middle`. In `backdrop.tscn` it goes before `Train`, as `%Effects`.
- [ ] **Step 5: Use it.** Remove `add_effect`, `_add_effect`, `_add_blast`, `_add_crater`, `_blow_up`, and the exports `effect_scene`, `goal_blast`, `hit_blast`, `miss_blast`, `crater_scene` and `floor_layer` from the other scripts and scenes. `Items` and `Shots` get `@export var effects: Effects`. The test room loses `blasts`, and its `clear()` calls `Effects.clear()`.
- [ ] **Step 6: Update `test_room.gd`.** After every effect button: 3 children in `%Items`, 1 in `%Effects/Floor`, and at least 7 between `Middle` and `Top`. After `clear()`, none in any of them.
- [ ] **Step 7: Run every suite.** Expected: 24 `ok`.
- [ ] **Step 8: Look at it.** In the test room, take the explosion and the pickup again, and the explosion with the ball over it.
- [ ] **Step 9: Ask for the commit.** `refactor(art): create every effect in one node`. The body says that the explosion and the pickup were under the train and the cart.

### Task 2: One file for the fire and smoke shaders

**Files:**
- Create: `assets/effects/pixel_fire.gdshaderinc`
- Modify: `assets/ball/flame.gdshader`, `assets/cannon/fire.gdshader`, `assets/effects/blast.gdshader`, `assets/effects/crater.gdshader`, `assets/train/smoke.gdshader`
- Modify: `scenes/ball/flame.tscn`, `scenes/cannon/fire_zone.tscn`, `scenes/train/smoke.tscn`

**Interfaces:**
- `float hash(vec2 p)` and `float noise(vec2 p)`, as they are in `flame.gdshader`
- `const vec3` `FIRE_SMOULDER`, `FIRE_RED`, `FIRE_ORANGE`, `FIRE_AMBER`, `FIRE_YELLOW`, `FIRE_CORE`
- `const vec3` `SMOKE_SHADOW`, `SMOKE_DARK`, `SMOKE_MIDDLE`, `SMOKE_BRIGHT`

The values are the ones of `blast.gdshader`. The prefixes avoid a clash with local variables such as `middle` in `flame.gdshader`.
The colors `pit` and `burnt` stay in the crater, which is the only one that uses them.

- [ ] **Step 1: Take the pictures of before.** A script in the scratchpad draws the five effects with fixed parameters (seed 7, fixed clock, game paused) and saves one PNG for each.
- [ ] **Step 2: Run it twice.** Expected: the two sets are the same byte by byte. If not, fix what still moves before going on.
- [ ] **Step 3: Write the include and use it.** Remove the copies of the functions and the color uniforms from the five shaders, and the color parameters from the three scenes.
- [ ] **Step 4: Take the pictures again.** Expected: 0 different pixels in each one.
- [ ] **Step 5: Run every suite.** Expected: 24 `ok`, and no `SHADER ERROR` in the logs.
- [ ] **Step 6: Ask for the commit.** `refactor(art): share the noise and the colors of the fire shaders`.

### Task 3: Documents

- [ ] **Step 1:** In `.claude/docs/art-style.md`, in Spanish, add the three layers and say that the colors of Fire and Smoke of the shaders are in `pixel_fire.gdshaderinc`. Run it through `humanizer`.
- [ ] **Step 2: Ask for the commit.** `docs(art): describe the layers of the effects`, with the spec.
- [ ] **Step 3:** Show the sheet of before and after, and say that the branch is ready to merge.
