<div align="center">

<img src=".github/media/banner.png" width="840" alt="Pixel Pong">

**A frantic ping pong between two minecarts, in a worn medieval tavern.**

[![Version](https://img.shields.io/badge/version-1.1.0-e8664c?style=flat-square)](../../releases)
[![Godot](https://img.shields.io/badge/Godot-4.8-58a8d8?style=flat-square&logo=godotengine&logoColor=white)](https://godotengine.org)
![Platform](https://img.shields.io/badge/platform-Windows-586484?style=flat-square&logo=windows&logoColor=white)
![Players](https://img.shields.io/badge/players-1--2-64a84c?style=flat-square)
[![License](https://img.shields.io/badge/code-GPL--3.0-8048c0?style=flat-square)](#license)

[Overview](#overview) · [Gallery](#gallery) · [Features](#features) · [Controls](#controls) · [Getting started](#getting-started) · [Credits](#credits) · [License](#license)

<img src=".github/media/war.gif" width="960" alt="A war train crosses the castle and takes aim at both carts">

</div>

## Overview

Two carts roll on rails at both ends of the court and send a ball of fire back and forth. A train crosses the middle, gets
in the way and brings help or trouble with it. A bell warns you first. Play against a friend on the same screen, or
against the AI on easy, normal or hard. The first to 7 goals wins, and you can change that number before the match.

The ball gets faster with every hit, and where it touches the cart decides the angle. A parry at the right moment sends
it back quicker, or returns a cannon ball to whoever fired it.

## Gallery

<table>
  <tr>
    <td width="50%"><img src=".github/media/menu.png" alt="Main menu"><br><sub>Wooden signs on chains</sub></td>
    <td width="50%"><img src=".github/media/tavern.png" alt="Tavern"><br><sub>Tavern: shield wall and multiball</sub></td>
  </tr>
  <tr>
    <td><img src=".github/media/castle.png" alt="Castle"><br><sub>Castle at dusk: the towers take aim</sub></td>
    <td><img src=".github/media/dungeon.png" alt="Dungeon"><br><sub>Dungeon by night: two rails each</sub></td>
  </tr>
  <tr>
    <td><img src=".github/media/cavern.png" alt="Cavern"><br><sub>Cavern: lava, crystals and a blast</sub></td>
    <td><img src=".github/media/goal.png" alt="Goal"><br><sub>A goal blows up where the ball went in</sub></td>
  </tr>
</table>

## Features

### Maps

| Map | What is different |
|---|---|
| Tavern | Only the train. The place to learn |
| Dungeon | Mirror rails: each player drives two carts that move in opposite directions |
| Castle | Four cannon towers, on top of the train |
| Cavern | Four crystals that the ball bounces off, faster than it came |

Dawn, day, dusk and night pass during the match. In the cavern it is always night. "Random" picks a map for you.

### Trains

| Train | Cars |
|---|---|
| Cargo | Leaves crates, rocks and spikes in the court |
| Prize | Hit it with the ball and it drops power-ups |
| TNT | Hit it and the fuse starts |
| War | Cannon, mortar, ballista or dragon, aimed at the players |
| Random | Any four cars |

Every shot shows where it will land before it fires, so you can move, parry or hide behind an obstacle.

### Power-ups

| | Name | Effect |
|:---:|---|---|
| <img src=".github/media/power_boost.png" width="24" alt=""> | Speed | Your cart moves 50% faster |
| <img src=".github/media/power_magnet.png" width="24" alt=""> | Magnet | The ball bends toward your cart |
| <img src=".github/media/power_multiball.png" width="24" alt=""> | Multiball | Two more balls until the point ends |
| <img src=".github/media/power_grow.png" width="24" alt=""> | Big cart | Covers more of the goal |
| <img src=".github/media/power_shield.png" width="24" alt=""> | Shield | A row of shields stops one goal or one attack |
| <img src=".github/media/power_freeze.png" width="24" alt=""> | Freeze | The rival moves at half speed |
| <img src=".github/media/power_mirror.png" width="24" alt=""> | Mirror rails | A second cart that moves the other way |

## Controls

| Action | Player 1 | Player 2 | Gamepad |
|---|---|---|---|
| Move | <kbd>W</kbd> <kbd>S</kbd> | <kbd>↑</kbd> <kbd>↓</kbd> | Stick or D-pad |
| Parry | <kbd>D</kbd> | <kbd>←</kbd> | Bottom button |
| Pause | <kbd>Esc</kbd> | <kbd>Esc</kbd> | Start |

Keys and buttons can be changed in the settings. The gamepad vibrates when your cart breaks, when you concede and on other
strong moments, only for the player they happen to. Its strength is also in the settings, under Controls.

## Getting started

You need [Godot 4.8](https://godotengine.org/download).

```bash
git clone https://github.com/DMsuDev/pixel-pong-2d.git
```

Import the folder in Godot and press <kbd>F5</kbd>. To build the game for Windows, use the export preset of the project.

### Tests

The suites run without a window:

```bash
godot --headless --path . --import
godot --headless --path . --script tests/run.gd
```

Add a suite name after `--` to run only that one. The names are listed at the top of `tests/run.gd`.

### Development

- `scenes/dev/test_room.tscn` (<kbd>F6</kbd>) sets off any power-up, weapon, train or effect on demand.
- `tools/draw_readme.gd` takes the pictures of this page from the game.
- The design is in [`.claude/docs/gdd.md`](.claude/docs/gdd.md) and the art rules in
  [`.claude/docs/art-style.md`](.claude/docs/art-style.md), both in Spanish.

## Credits

The art, the font and the melodies were made for this game. The recordings behind the music and some of the effects are
CC0. Their authors are listed in [sound credits](.claude/docs/sound-credits.md).

## License

| What | License |
|---|---|
| Game code | [GPL-3.0](LICENSE) |
| Art, music, name and logo | [All rights reserved](LICENSE-ASSETS) |
| Agent skills in `.claude/skills/` | [Apache 2.0](.claude/skills/LICENSE) |

You can study, change and share the code under the terms of version 3 of the GPL. A version of your own needs its own art,
music, name and logo.

Copyright (c) 2026-2027 Dayron Mustelier.
