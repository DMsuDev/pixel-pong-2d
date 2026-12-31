# Settings and Audio Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Give the game saved settings (window, frame rate, volumes, camera shake, controls) and one place to play sounds and music, before any gameplay is written.

**Architecture:** Two autoload scenes, `Settings` and `Audio`, so their values can be tuned in the Inspector. `Settings` owns a `GameSettings` resource, saves it to `user://settings.cfg` and applies it to the window, the audio buses and the Input Map. `Audio` plays `SoundCue` resources and music; it does not know about settings, because the volumes live on the buses.

**Tech Stack:** Godot 4.8, typed GDScript, GL Compatibility, Godot AI for scenes, headless tests.

**Spec:** `.claude/docs/gdd.md`, sections "Controles", "Menú y ajustes" and "Audio".

## Global Constraints

- Viewport 960x540, `viewport` stretch mode, nearest filter.
- Text the player sees, code, comments and commits are in English.
- Scenes are built through Godot AI. Every tunable value is an `@export`, grouped with `@export_group`.
- Never commit the `_mcp_game_helper` autoload or the `[editor_plugins]` lines of `project.godot`. Stage only the lines a task adds.
- Every commit needs the user's yes first, with no mention of an AI. Work on `feat/settings-audio`, never on `main`.
- After adding a `class_name`, run `<godot> --headless --path . --import` twice before the tests.
- `<godot>` is `D:\INSTALLERS\GAME_ENGINES\Godot\Godot_v4.8-stable_win64.exe`. Set a time limit on every run.

## Review Focus

1. The settings file is damaged or edited by hand: the game starts, bad values go back to their defaults and good ones are kept (Task 1).
2. The saved window no longer fits, for example after unplugging a monitor: it shrinks to the largest size that fits (Task 2).
3. A key is given to an action when another action already uses it: the two swap keys, so no action is left without one (Task 3).
4. A volume is set to 0: the bus is muted and comes back when raised (Task 2).
5. The same sound is asked for many times in one frame (multiball): it stays under its limit and other sounds still play (Task 4).

## Files

| File | Responsibility |
|---|---|
| `scripts/settings/game_settings.gd` | The values, their limits, and reading and writing them |
| `assets/settings/default_settings.tres` | Default values, editable in the Inspector |
| `scripts/settings/settings_manager.gd`, `scenes/settings/settings_manager.tscn` | Autoload `Settings`: load, save, apply |
| `scripts/settings/input_bindings.gd` | Key changes in the Input Map |
| `default_bus_layout.tres` | Buses `Master`, `Music`, `SFX`, `UI` |
| `scripts/audio/sound_cue.gd` | One configurable sound |
| `scripts/audio/audio_manager.gd`, `scenes/audio/audio_manager.tscn` | Autoload `Audio`: sounds and music |
| `tools/build_sounds.gd` | Generates the sounds and the music |
| `scenes/settings/settings_screen.tscn`, `scripts/settings/settings_screen.gd` | The settings screen |
| `tests/test_settings.gd`, `tests/test_input.gd`, `tests/test_audio.gd` | Suites `settings`, `input`, `audio` |

---

### Task 1: Settings data and saving

**Files:** Create `scripts/settings/game_settings.gd`, `assets/settings/default_settings.tres`, `tests/test_settings.gd`. Modify `tests/run.gd`.

**Interfaces:**
- Consumes: the runner's suite contract, `run(root: Node) -> Array[String]`, one string per failure.
- Produces: `class_name GameSettings extends Resource` with
  - `enum WindowMode { WINDOWED, BORDERLESS, EXCLUSIVE }`, `enum Scaling { PIXEL_PERFECT, FILL }`
  - `window_mode: WindowMode = WINDOWED`, `window_scale: int = 2` (1 to 8), `scaling: Scaling = PIXEL_PERFECT`, `vsync: bool = true`, `max_fps: int = 0` (one of 0, 60, 120, 144, 240; 0 is unlimited)
  - `master_volume = 1.0`, `music_volume = 0.7`, `sfx_volume = 1.0`, `ui_volume = 0.8`, `camera_shake = 1.0` (floats, 0 to 1)
  - `key_bindings: Dictionary[StringName, int]`, action to physical keycode, only for changed keys
  - `func save_to(path: String) -> Error`
  - `func load_from(path: String) -> void`

- [ ] **Step 1:** In `tests/run.gd`, register `settings` and put `await` before the suite's `run(root)`, so later suites can wait for frames.
- [ ] **Step 2: Write the failing tests** in `tests/test_settings.gd`, on `user://test_settings.cfg`, deleted at the end:
  - round trip: save `window_scale = 3`, `music_volume = 0.25`, `key_bindings = {&"p1_up": KEY_I}`; a new object loads the same three values.
  - missing file: every value stays at its default.
  - damaged file with the text `[display\nwindow_scale=`: every value stays at its default.
  - bad values `window_scale=99`, `music_volume="loud"`, `max_fps=7`, `vsync=false`: the first three load as `2`, `0.7`, `0`; `vsync` loads as `false`.
- [ ] **Step 3:** Run `<godot> --headless --path . --script tests/run.gd -- settings`. Expected: it fails because `GameSettings` does not exist.
- [ ] **Step 4: Implement** with `ConfigFile`, sections `display`, `audio`, `game`, `controls`, and `version=1` in `meta`. A value of the wrong type or outside its limits is skipped, not clamped. Store keycodes as integers, never `InputEvent` objects.
- [ ] **Step 5:** Import twice and run the suite. Expected: `settings: ok`, exit code 0.
- [ ] **Step 6:** Ask, then commit `feat(project): add saved game settings`.

### Task 2: Apply settings to the window and the buses

**Files:** Create `scripts/settings/settings_manager.gd`, `scenes/settings/settings_manager.tscn`, `default_bus_layout.tres`. Modify `project.godot`, `tests/test_settings.gd`.

**Interfaces:**
- Consumes: `GameSettings`.
- Produces: autoload `Settings` with
  - `signal changed`
  - `@export var defaults: GameSettings`, `@export var save_path := "user://settings.cfg"`
  - `var current: GameSettings`, a copy of `defaults`, loaded in `_ready()`
  - `func apply() -> void`: applies everything and emits `changed`
  - `func save() -> Error`
  - `func reset() -> void`: back to `defaults`, then `apply()` and `save()`
  - `static func fitting_scale(wanted: int, usable: Vector2i) -> int`

- [ ] **Step 1: Write the failing tests:**
  - `fitting_scale(4, Vector2i(1920, 1040))` is `1`, `fitting_scale(2, Vector2i(2560, 1400))` is `2`, `fitting_scale(3, Vector2i(800, 600))` is `1`.
  - `master_volume = 0.0` then `apply()`: bus `Master` is muted. Then `0.5`: not muted, and `AudioServer.get_bus_volume_linear()` is about `0.5`.
  - buses `Music`, `SFX` and `UI` exist and send to `Master`.
  - `max_fps = 120` sets `Engine.max_fps` to `120`; `FILL` sets the root window's `content_scale_stretch` to `CONTENT_SCALE_STRETCH_FRACTIONAL`, and `PIXEL_PERFECT` to `CONTENT_SCALE_STRETCH_INTEGER`.
  - `reset()` restores `music_volume` to `0.7` and saves it.

  Each test makes its own manager with `save_path` set before `add_child`, and restores the engine values it changed.
- [ ] **Step 2:** Run the suite. Expected: it fails because the manager does not exist.
- [ ] **Step 3: Implement.** The windowed size is 960x540 times `fitting_scale`, centered on the current screen's usable area; the smallest result is 1. `BORDERLESS` is `Window.MODE_FULLSCREEN` and `EXCLUSIVE` is `Window.MODE_EXCLUSIVE_FULLSCREEN`. Mute a bus at 0 instead of setting its volume. Skip the window mode and size when the game is embedded in the editor or headless.
- [ ] **Step 4:** Build the scene and register the `Settings` autoload through Godot AI.
- [ ] **Step 5:** Run `settings` and `tiles`. Expected: both `ok`.
- [ ] **Step 6:** Check on a real window: run `tavern.tscn` as its own process, go through the three modes and both scalings, and take a capture of each. Expected: no blurred pixels, and black bars only with `PIXEL_PERFECT`.
- [ ] **Step 7:** Ask, then commit `feat(project): apply display and volume settings`.

### Task 3: Controls and key changes

**Files:** Create `scripts/settings/input_bindings.gd`, `tests/test_input.gd`. Modify `project.godot`, `scripts/settings/settings_manager.gd`, `tests/run.gd`.

**Interfaces:**
- Consumes: `GameSettings.key_bindings`.
- Produces: Input Map actions with these defaults, plus `class_name InputBindings` with
  - `const ACTIONS: Array[StringName]`, the seven actions in table order
  - `static func key_of(action: StringName) -> int`
  - `static func rebind(settings: GameSettings, action: StringName, keycode: int) -> void`
  - `static func apply(settings: GameSettings) -> void`, called by `Settings.apply()`

| Action | Key | Gamepad |
|---|---|---|
| `p1_up`, `p1_down` | W, S | left stick and D-pad, device 0 |
| `p1_parry` | D | A (bottom button), device 0 |
| `p2_up`, `p2_down` | Up, Down | left stick and D-pad, device 1 |
| `p2_parry` | Left | A (bottom button), device 1 |
| `pause` | Escape | Start, any device |

- [ ] **Step 1: Write the failing tests:**
  - every action exists with the key above, and keeps its gamepad events after `apply()`.
  - `rebind(s, &"p1_up", KEY_I)`: `key_of(&"p1_up")` is `KEY_I`, and an `InputEventKey` with physical keycode W no longer matches `p1_up`.
  - `rebind(s, &"p1_up", KEY_S)` from the defaults: `p1_up` has S and `p1_down` has W.
  - after a save and a load in a new object, `apply()` gives the changed keys again.
  - applying settings with an empty `key_bindings` brings the default keys back.
- [ ] **Step 2:** Run `-- input`. Expected: it fails because the actions do not exist.
- [ ] **Step 3:** Add the actions through Godot AI, with physical keycodes so the positions hold on other keyboard layouts and a 0.3 deadzone on the sticks.
- [ ] **Step 4: Implement `InputBindings`.** Read the defaults from `ProjectSettings`, not from the live Input Map. Only keyboard events are replaced.
- [ ] **Step 5:** Run all suites. Expected: all `ok`.
- [ ] **Step 6:** Ask, then commit `feat(project): add input actions and key changes`.

### Task 4: Audio manager

**Files:** Create `scripts/audio/sound_cue.gd`, `scripts/audio/audio_manager.gd`, `scenes/audio/audio_manager.tscn`, `tests/test_audio.gd`. Modify `project.godot`, `tests/run.gd`.

**Interfaces:**
- Consumes: the buses of Task 2.
- Produces:
  - `class_name SoundCue extends Resource`: `stream: AudioStream`, `bus: StringName = &"SFX"`, `volume_db: float = 0.0`, `max_instances: int = 4`. Variants and random pitch come from Godot's `AudioStreamRandomizer` used as `stream`.
  - autoload `Audio`: `func play(cue: SoundCue, pitch: float = 1.0) -> void`, `func play_music(stream: AudioStream, fade: float = 1.0) -> void`, `func stop_music(fade: float = 1.0) -> void`, `func playing_count(cue: SoundCue) -> int`

- [ ] **Step 1: Write the failing tests** with a generated 1 second `AudioStreamWAV`:
  - `play(cue)` 10 times in one frame with `max_instances = 4`: `playing_count(cue)` is `4`; another cue played after it has a count of `1`.
  - the player in use has the cue's bus, and pitch `1.5` after `play(cue, 1.5)`.
  - `play(null)` and a cue without a stream do nothing and do not crash.
  - `play_music(a, 0.0)` then `play_music(b, 0.0)`: only `b` is playing. Asking for `b` again does not restart it.
- [ ] **Step 2:** Run `-- audio`. Expected: it fails because `SoundCue` does not exist.
- [ ] **Step 3: Implement.** The scene holds 16 `AudioStreamPlayer` nodes under `Voices` and two under `Music`, all with `process_mode` set to always, so the menu sounds work in pause. A cue over its limit restarts its own oldest voice; when all 16 are busy, the oldest voice of any cue is reused.
- [ ] **Step 4:** Build the scene and register the `Audio` autoload through Godot AI. Import twice and run all suites. Expected: all `ok`.
- [ ] **Step 5:** Run `.claude/skills/godot-audio/assets/check_audio_buses.gd` headless. Expected: no unknown bus.
- [ ] **Step 6:** Ask, then commit `feat(audio): add sound and music manager`.

### Task 5: First sounds

**Files:** Create `tools/build_sounds.gd`, `assets/audio/sfx/*.wav`, `assets/audio/music/menu.wav`, `assets/audio/cues/*.tres`. Modify `tests/test_audio.gd`.

**Interfaces:**
- Consumes: `SoundCue`.
- Produces: cues `ui_move`, `ui_confirm`, `ui_back` (bus `UI`), `ball_hit`, `wall_hit`, `goal`, `train_warning`, `cannon_aim`, `cannon_lock`, `cannon_shot` (bus `SFX`), and a looping menu theme.

- [ ] **Step 1:** Write the generator with a fixed seed, so running it twice gives the same files: 44100 Hz, 16 bits, mono, no clipping. The materials are wood, iron and fire, to match the tavern. `cannon_aim` lasts 1 second and `cannon_lock` 0.4, the times in the GDD.
- [ ] **Step 2:** Write them first to `.claude/previews/audio/` and open the folder. **Stop here until the user has listened and approved.**
- [ ] **Step 3: Write the failing test:** every `.tres` in `assets/audio/cues/` is a `SoundCue` with a stream and an existing bus; the menu theme's `loop_mode` is not `LOOP_DISABLED`.
- [ ] **Step 4:** Generate the approved files into `assets/audio/`, set the music's loop in its import settings and make the cues through Godot AI.
- [ ] **Step 5:** Run all suites. Expected: all `ok`.
- [ ] **Step 6:** Ask, then commit `feat(audio): add first sounds and menu theme`.

### Task 6: Hanging signs

The user chose menu A and approved the motion of `.claude/previews/53_menu_alive.html`.

**Files:** Create `scripts/ui/hanging_motion.gd`, `scripts/ui/hanging_sign.gd`, `scripts/ui/hanging_rig.gd`, `assets/ui/`, `tests/test_signs.gd`.

**Interfaces:**
- Produces: `HangingRig` with `drop(fold: bool)`, `hoist()`, `settle()`, `cut(index: int)`, `nudge(sign: HangingSign)`, `step(delta: float)`, `is_unfolded() -> bool` and the signals `landed(sign, force)` and `hoisted`. Its `HangingSign` children rest where they are placed in the editor. `HangingMotion` holds the numbers all rigs share.

- [ ] **Step 1: Write the failing tests:** after `drop` every sign rests within 8 px of its place in the editor; after 3 minutes no sign has moved more than 16 px or tilted over the limit; no chain stretches more than the limit; `settle` unfolds everything at once; `hoist` takes the signs off the screen and emits `hoisted`; a sign that was cut falls.
- [ ] **Step 2:** Write the rig. Signs tilt by moving columns up and down, never by rotating.
- [ ] **Step 3:** Export the art, the pixel font and the theme to `assets/ui/`.

### Task 7: Menu, pause and settings screens

**Files:** Create `scenes/ui/`, `scenes/menu/`, `scenes/settings/settings_screen.tscn`, `scenes/match/match.tscn` and their scripts, `tests/test_menus.gd`.

**Interfaces:**
- Consumes: `HangingRig`, `Settings`, `InputBindings`, `Audio`, the `ui_*` and `sign_*` cues.
- Produces: `main_menu.tscn`, `pause_menu.tscn`, and `settings_screen.tscn` with `open()` and `signal closed`, used by both.

- [ ] **Step 1: Write the failing tests:** each screen has a focused control when it opens; changing the music slider changes the setting and the bus at once; closing saves; a key pressed while waiting for one is only bound; an unanswered `Keep these settings?` goes back after 10 seconds; pausing stops the tree and resuming starts it.
- [ ] **Step 2:** Build the scenes through Godot AI. They must work with mouse, keyboard and gamepad. No screen makes the player wait for its animation.
- [ ] **Step 3:** For a key change, the button waits up to 5 seconds. A click or B on the gamepad cancels. Escape is a valid key, because `pause` uses it. `Reset` asks for confirmation.
- [ ] **Step 4:** Run all suites, play every screen and show captures to the user.
- [ ] **Step 5:** Ask, then commit.

## Out of scope

Choosing map and difficulty, ball, carts, train, AI and match rules. `match.tscn` only shows a rally as scenery, so that the pause can be tried. The first playable match gets its own plan after this one.
