# PixelPong2D

2D pixel art ping pong game in Godot 4.8 (GL Compatibility, 480x270).
There is no GDD yet: ask the user before assuming rules, modes or platforms.
Godot is not on `PATH`: `D:\INSTALLERS\GAME_ENGINES\Godot\Godot_v4.8-stable_win64.exe`.

## Project layout

- `scenes/`, `scripts/`, `assets/`, `tests/`, `tools/`: created when they get their first file.
- Pixel art settings: 480x270 viewport, `viewport` stretch mode, integer scaling, nearest texture filter.
- `addons/`, `.agents/`, `skills-lock.json` and `.claude/skills/` are local tooling and are not versioned.
- The lines of `project.godot` that enable `godot_ai` (`[editor_plugins]` and the `_mcp_game_helper` autoload)
  stay uncommitted: without the plugin a clone would fail.

## Documents

Everything written about the project lives in `.claude/`, with English file names.

- `.claude/docs/gdd.md`: game design, written in Spanish.
- `.claude/docs/art-style.md`: visual design rules, written in Spanish. It is the only place where the art style
  is defined. Once it exists, import it here with `@docs/art-style.md`.
- `.claude/docs/specs/` and `.claude/docs/plans/`: superpowers specs and plans (instead of `docs/superpowers/`).
- `.claude/previews/`: every preview picture made for the user. Not versioned.
- Only `gdd.md` and `art-style.md` are in Spanish. Every other document is in English.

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

- Art is drawn by code: edit the `tools/draw_*.gd` script and run it, never the PNGs by hand.
- Created or edited sprites: make an enlarged, numbered sheet with new and changed tiles marked.
- Edited a scene's look or lighting: make a before and after. "Before" is where the branch left `main`,
  so make the pictures before merging.

## Tests

There are none yet. They run headless: `<godot> --headless --path . --script tests/run.gd -- <name>`
(names in its header). Run them all before merging.
After adding assets or a `class_name`, run `<godot> --headless --path . --import` twice first.
Always set a time limit: a script that does not compile leaves Godot running.

## Godot AI

Always work with the `godot-ai` MCP server.

- Check the connection first (`session_manage` list, `editor_state`). If this project's editor is not connected,
  ask the user to open it.
- Other projects' editors can be connected to the same server, and one of them may be the active session.
  Before any call that writes or runs, activate the session whose `project_path` is this folder.
- Edit scenes, nodes and resources through its tools, and play the game with `project_run`, `game_manage`,
  `editor_manage` `game_eval`, `editor_screenshot` and `logs_read`. Stop the run when done.
- A `game_eval` call is cut at 8 seconds: split long scenarios.
- The suites in `tests/` are not Godot AI suites: run them headless, as written above.

## Skills

For any game-development task, load the `router` skill first and follow the skill it points to.

- Open the skill `router` points to before writing code, and tell the user which one.
- Before any new mechanic, feature or design change, run `/superpowers:brainstorming` as a prior audit:
  what exists, what it touches, the options and their cost. Write no code until the user approves.
- The game skills come from `gamedev-skills/awesome-gamedev-agent-skills`.
