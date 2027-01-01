# Maps and players implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans. Steps use checkbox syntax.

**Goal:** Each map and each player is written once.

**Spec:** `.claude/docs/specs/2027-01-01-maps-and-players-design.md`

## Global constraints

- Branch `refactor/maps-and-players`. Ask before each commit. No push, no merge. No co-author lines.
- Leave the local lines of `project.godot` and `export_presets.cfg` out of every commit.
- Resources and scenes go through Godot AI, on the session of this folder.
- Tests run with `APPDATA` in a temporary folder and in four groups at the same time.
- Nothing changes on screen.

## Review focus

- The random map and a place out of the list give the default gate and no music (`gate`, `audio`).
- A list with one more map shows its name in the menu, and "Random" stays last (`menus`).
- The mirror carts have the profile of their player (`match`).
- The second player still moves with `p2` (`match`).

### Task 1: Maps

**Files:** create `scripts/match/map_info.gd` and `assets/match/map_{tavern,dungeon,castle,cavern}.tres`; modify
`map_list.gd`, `maps.tres`, `match.gd`, `backdrop.gd`, `setup_menu.gd`, both setup scenes and `test_panel.gd`; tests
`test_menus`, `test_room`, `test_gate`, `test_audio`.

**Interfaces:** `MapInfo.title/scene/gate/music`, `MapList.entries: Array[MapInfo]`, `MapList.titles() -> PackedStringArray`,
`SetupMenu.maps: MapList`.

- [x] Write the checks and see them fail.
- [x] Write the resources and the code.
- [x] Run `menus room gate audio maps`: all `ok`.

### Task 2: Players

**Files:** create `scripts/match/player_profile.gd` and `assets/match/player_{red,blue}.tres`; modify `cart.gd`,
`shot.gd`, `fire_zone.gd`, `player_controller.gd`, `player_hint.gd`, `result_menu.gd`, the two cart scenes,
`result_menu.tscn`, `match.tscn` and `controls_hints.tscn`; tests `test_match`.

**Interfaces:** `PlayerProfile.side/title/color/prefix`, `Cart.profile`, `Cart.side` read from it,
`ResultMenu.players: Array[PlayerProfile]` (left, right).

- [x] Write the checks and see them fail.
- [x] Write the resources and the code.
- [x] Run every suite: all `ok`. The `ai` suite may fail at random (issue #1).
- [x] Look at a setup menu in the game.
- [ ] Ask for the commits: `refactor(ui)` for the maps, `refactor(match)` for the players, `docs(project)` for the spec.
