# Cart Weight and Living Fire Implementation Plan

**Goal:** Carts with inertia and sparks, and a ball made of moving fire.

**Architecture:** `Cart` keeps its speed and chooses between accelerating, rolling and braking. `Flame` records where the ball has been and gives that path to a shader, which draws the fire.

**Spec:** `.claude/docs/specs/2026-12-31-cart-weight-and-living-fire-design.md`. Run in the current session, on `feat/first-match`.

## Constraints

- Scenes are edited only through Godot AI. Every commit needs the user's yes.
- Tuned values are `@export`. Tests run headless, each suite with a time limit.

## Review Focus

1. A new serve moves the ball at once: the tail must not cross the screen (Task 2).
2. Pause: the fire stops too, so the shader does not use `TIME` (Task 2).
3. Holding a key at the end of the rail: the cart comes to rest (Task 1).
4. Two balls at once: each needs its own copy of the material (Task 3).

### Task 1: Cart inertia

Files: `scripts/cart/cart.gd`, `scripts/cart/ai_controller.gd`, `tests/test_match.gd`

- [x] Tests: start, rolling, turning back, bounce at the end, skid only at high speed
- [x] `Cart.is_skidding: bool`, and `AiController` steers by its braking distance
- [x] `match` and `ai` pass

### Task 2: Fire

Files: `scripts/ball/flame.gd`, `assets/ball/flame.gdshader`, `tests/test_flame.gd`, `tests/run.gd`

- [x] Tests: the tail bends at the corner, grows with the speed, and restarts with a serve
- [x] `Flame.restart()`, `Flame.trail() -> PackedVector2Array`
- [x] Demo for the user in `.claude/previews/`

### Task 3: Scenes, through Godot AI

- [x] `scenes/ball/flame.tscn` with its material local to the scene and its embers; use it in `ball.tscn` and `backdrop.tscn`
- [x] `Sparks` in both cart scenes, emitting while `is_skidding`
- [x] Remove `Ball.animation_toward` and the 32 drawn directions, once nothing uses them
- [x] All suites, captures of before and after, and the art style guide
