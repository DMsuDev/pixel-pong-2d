# PixelPong2D

2D pixel art ping pong game in Godot 4.8 (GL Compatibility, 960x540).
The rules are in `.claude/docs/gdd.md`: ask the user before assuming anything it does not say.
Godot is not on `PATH`: `D:\INSTALLERS\GAME_ENGINES\Godot\Godot_v4.8-stable_win64.exe`.

## Project layout

- `scenes/`, `scripts/`, `assets/`, `tests/`, `tools/`: created when they get their first file.
- `scenes/dev/test_room.tscn` (F6): test room to set off any power-up, weapon, train or effect. Only for development:
  keep the `dev` folders out of the exports, and add a button there for each new mechanic.
- Pixel art settings: 960x540 viewport, `viewport` stretch mode, integer scaling, nearest texture filter.
- `.claude/skills/` and `skills-lock.json` are versioned. Where the skills are junctions to `.agents/skills/`, git
  reads through them, so `.agents/` stays out. `addons/` is local tooling and is not versioned.
- The lines of `project.godot` that enable `godot_ai` (`[editor_plugins]` and the `_mcp_game_helper` autoload)
  stay uncommitted: without the plugin a clone would fail. A local git clean filter (`filter.godotai`, set in
  `.git/info/attributes`) hides them from `git status`.

## Working in Godot

Work as a developer would in the editor, so the user can open any scene and change it without reading code.

- Build the screens and objects of the game as `.tscn` scenes, with their nodes placed through Godot AI, one reusable
  scene per thing (ball, paddle, scoreboard). Do not create in code a node that can live in a scene.
- Make every value someone would tune (speed, size, bounce, colors, timings) an `@export` variable, grouped with
  `@export_group`. Use a custom `Resource` when several scenes share the values. No magic numbers.
- Paint maps in the editor with `TileMapLayer` nodes and a shared `TileSet` with terrains, through Godot AI, so the user
  can repaint them by hand. Never use a map as one picture, and never build it from code when the game runs.
- Mirror rails are optional: an `@export` switch on the map turns them on, and a power-up can also do it.
- Reference nodes with `@export` or unique names (`%Name`), not long paths. Communicate upward with signals.
- Define controls as named actions in the Input Map.
- One folder per feature, mirrored in `scenes/`, `scripts/` and `assets/`. Files in snake_case, classes and nodes in
  PascalCase, one responsibility per script, typed GDScript.

## Documents

Everything written about the project lives in `.claude/`, with English file names.

- `.claude/docs/gdd.md`: game design, written in Spanish.
- `.claude/docs/art-style.md`: visual design rules, written in Spanish. It is the only place where the art style
  is defined and it is imported below: read it before drawing, and correct it there, not here.
- `.claude/docs/specs/` and `.claude/docs/plans/`: superpowers specs and plans (instead of `docs/superpowers/`).
  Both are versioned.
- `.claude/previews/`: every preview picture made for the user. Not versioned.
- Only `gdd.md` and `art-style.md` are in Spanish. Every other document is in English.
- Run every document through the `humanizer` skill before showing or committing it, Spanish ones included.

## Language

- Code, comments, logs, tests, commits and branch names are in English.
- Text the player sees is in English. Chat with the user is in Spanish.

## Git

- Never work directly on `main`, and do not open a branch for every small thing: gather several changes in one
  general branch (`feat/ball-feel`), each in its own commit, and merge them together. Only big changes get their own.
- Commits follow Conventional Commits: `type(scope): summary`, imperative, lowercase, no final dot.
  - Types: `feat`, `fix`, `refactor`, `perf`, `style`, `test`, `docs`, `build`, `chore`.
  - Scopes: `ball`, `paddle`, `match`, `ui`, `audio`, `art`, `tools`, `project`.
  - One kind of change per commit. The body says why, when it is not obvious.
- Always ask the user before making a commit: say what goes in and the message, and wait for a yes.
  A yes covers that commit only.
- Never add yourself as co-author, or any mention of an AI, unless the user asks for it.
- Merge into `main` only after the user confirms it, even if every test passes. Leave the branch and say it
  is ready: `git merge --no-ff <branch> -m "merge: <branch>, <summary>"`.
- Always tell the user which branch you are working on, and remind them while it is not merged.
- Do not push or rewrite history that is already in `main` unless the user asks.

## Show the art

Always show the user what changed, without being asked. Look at each picture first, fix what is wrong,
then open it for them (`Start-Process <path>`, or the `.claude/previews` folder when there are several) and give
the full path in the reply.

- Draw sprites and animations with the `aseprite` MCP server. Keep the `.aseprite` source next to its exported PNG,
  edit the source and export again, never the PNG. Use absolute paths and `create_snapshot` before risky changes.
- Repetitive or procedural art (floors, walls, large effects) can be generated with a `tools/draw_*.gd` script instead.
- If `aseprite` is not connected, tell the user before drawing sprites another way.
- Created or edited sprites: make an enlarged, numbered sheet with new and changed tiles marked.
- Edited a scene's look or lighting: make a before and after. "Before" is where the branch left `main`,
  so make the pictures before merging.

@docs/art-style.md

## Tests

They run headless: `<godot> --headless --path . --script tests/run.gd -- <name>`
(names in its header). Run them all before merging.
After adding assets or a `class_name`, run `<godot> --headless --path . --import` twice first.
Always set a time limit: a script that does not compile leaves Godot running.

## Godot AI

Always work with the `godot-ai` MCP server.

- Check the connection first (`session_manage` list, `editor_state`). If this project's editor is not connected,
  ask the user to open it.
- Other projects' editors can be connected to the same server, and one of them may be the active session.
  Before any call that writes or runs, activate the session whose `project_path` is this folder.
- The server ports are an editor setting shared by all Godot projects. If the editor is open but missing from the
  list, compare its ports with `claude mcp get godot-ai`, then ask the user to reconnect with `/mcp`.
- Edit scenes, nodes and resources through its tools, and play the game with `project_run`, `game_manage`,
  `editor_manage` `game_eval`, `editor_screenshot` and `logs_read`. Stop the run when done.
- A `game_eval` call is cut at 8 seconds: split long scenarios.
- The suites in `tests/` are not Godot AI suites: run them headless, as written above.

## Skills

Before each task, check the skills in `.claude/skills/` and the installed ones, and use every one that applies.
Tell the user which.

- Game development: load `router` first and open the skill it points to before writing code. These skills come
  from `gamedev-skills/awesome-gamedev-agent-skills`.
- Any new mechanic, feature or design change: run `superpowers:brainstorming` first, as an audit of what exists,
  what it touches, the options and their cost. Write no code until the user approves.
- Multi-step work: `superpowers:writing-plans`. Bugs: `superpowers:systematic-debugging`. Before saying something
  works: `superpowers:verification-before-completion`.
- Documents: `humanizer`.
