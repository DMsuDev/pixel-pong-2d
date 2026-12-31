# Gate transitions, loading screen and icon

Approved on 2026-12-31.

**Why:** starting a match, the rematch and going back to the menu were hard cuts, and the game still opened with the picture and the icon of Godot.

## What it is

- **Gate:** two leaves of wood and iron, one red and one blue, slam shut over the whole screen. The screen changes behind them. The ball of fire is the lock.
  - Play shows the map and the goals on a hanging sign. With the random map it says "Random".
  - Rematch is faster and says "Rematch".
  - Main menu is slower and has no text. The pause menu uses it too.
- **Loading:** the closed gate is the loading screen. The ball goes from ember to fire with the real progress. The boot picture is the same closed gate, so the game opens with the gate opening. That first picture cannot move.
- **Between menus:** the ball hits the chosen sign, the signs below it fall, and the next ones come down without waiting. Going back keeps the winch.
- **Icon:** the ball of fire hits the red shield, with two blue lances in front, in a frame of iron and brass. Sizes of 16, 24, 32, 48, 64 and 128 px are drawn apart. It is used by the window and by the `.exe`.

- **Two gates:** the wooden one of the tavern is the default, and a stone wall leads to the dungeon, the castle and the cavern. Each gate is a scene (`leaves_*.tscn`). `assets/match/maps.tres` holds the maps and the gate of each one, and the menu and the match share it. An empty place means the default gate, which is `default_leaves` in `gate.tscn`.

## Rules

- Keys do nothing while the gate closes and stays shut. They work as soon as it starts to open.
- A second order while the gate moves is ignored.
- If a screen cannot be loaded, the gate opens again on the current one.
- The shake of the slam follows the camera shake setting.

## Approaches

- **Gate (chosen):** it hides the load, says what comes next, and also works as the boot picture.
- **The train and its smoke:** it already crosses every match, so it would tire.
- **A burn that eats the screen:** more generic, and it is no use as a loading screen.

## Not included

A progress bar (screens load in less than half a second), and a new way out for Quit, which keeps its own.
