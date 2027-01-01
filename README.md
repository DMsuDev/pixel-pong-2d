<div align="center">

<img src=".github/media/banner.png" width="840" alt="Pixel Pong">

**A frantic ping pong between two minecarts, in a worn medieval tavern.**

[![Version](https://img.shields.io/badge/Version-1.1.0-e8664c?style=flat)](../../releases)
[![Tests](https://img.shields.io/github/actions/workflow/status/DMsuDev/pixel-pong-2d/tests.yml?branch=main&style=flat&label=Tests&logo=githubactions&logoColor=white)](../../actions/workflows/tests.yml)
[![Godot](https://img.shields.io/badge/Godot-4.8-58a8d8?style=flat&logo=godotengine&logoColor=white)](https://godotengine.org)
![Platform](https://img.shields.io/badge/Platform-Windows-586484?style=flat&logo=windows&logoColor=white)
![Players](https://img.shields.io/badge/Players-1--2-64a84c?style=flat)
[![Code](https://img.shields.io/badge/Code-GPL--3.0-8048c0?style=flat)](#license)

[Overview](#overview) · [Gallery](#gallery) · [Features](#features) · [Controls](#controls) · [Getting started](#getting-started) · [Credits](#credits) · [License](#license)

<img src=".github/media/war.gif" width="960" alt="A war train crosses the castle and takes aim at both carts">

</div>

## Overview

Two carts roll on rails at both ends of the court and send a ball of fire back and forth. A train crosses the middle, gets
in the way and brings help or trouble with it. Play against a friend on the same screen, or against the AI on easy,
normal or hard. The first to 7 goals wins, and you can change that number before the match.

A parry at the right moment sends the ball back quicker, or returns a cannon ball to whoever fired it.

## Gallery

<table>
  <tr>
    <td width="50%"><img src=".github/media/menu.png" alt="Main menu"></td>
    <td width="50%"><img src=".github/media/tavern.png" alt="Tavern"></td>
  </tr>
  <tr>
    <td><img src=".github/media/castle.png" alt="Castle"></td>
    <td><img src=".github/media/dungeon.png" alt="Dungeon"></td>
  </tr>
  <tr>
    <td><img src=".github/media/cavern.png" alt="Cavern"></td>
    <td><img src=".github/media/goal.png" alt="Goal"></td>
  </tr>
</table>

## Features

### Maps

<table>
  <tr>
    <td align="center" valign="bottom" width="25%"><img src=".github/media/map_tavern.png" alt=""></td>
    <td align="center" valign="bottom" width="25%"><img src=".github/media/map_dungeon.png" alt=""></td>
    <td align="center" valign="bottom" width="25%"><img src=".github/media/map_castle.png" alt=""></td>
    <td align="center" valign="bottom" width="25%"><img src=".github/media/map_cavern.png" alt=""></td>
  </tr>
  <tr>
    <td align="center" valign="top"><b>Tavern</b><br><sub>Only the train. The place to learn</sub></td>
    <td align="center" valign="top"><b>Dungeon</b><br><sub>Mirror rails: each player drives two carts that move in opposite directions</sub></td>
    <td align="center" valign="top"><b>Castle</b><br><sub>Four cannon towers, on top of the train</sub></td>
    <td align="center" valign="top"><b>Cavern</b><br><sub>Four crystals that the ball bounces off, faster than it came</sub></td>
  </tr>
</table>

### Trains

<table>
  <tr>
    <td align="center" valign="bottom" width="20%"><img src=".github/media/train_cargo.png" alt=""></td>
    <td align="center" valign="bottom" width="20%"><img src=".github/media/train_prize.png" alt=""></td>
    <td align="center" valign="bottom" width="20%"><img src=".github/media/train_tnt.png" alt=""></td>
    <td align="center" valign="bottom" width="20%"><img src=".github/media/train_war.png" alt=""></td>
    <td align="center" valign="bottom" width="20%"><img src=".github/media/train_random.png" alt=""></td>
  </tr>
  <tr>
    <td align="center" valign="top"><b>Cargo</b><br><sub>Leaves crates, rocks and spikes in the court</sub></td>
    <td align="center" valign="top"><b>Prize</b><br><sub>Hit it with the ball and it drops power-ups</sub></td>
    <td align="center" valign="top"><b>TNT</b><br><sub>Hit it and the fuse starts</sub></td>
    <td align="center" valign="top"><b>War</b><br><sub>Cannon, mortar, ballista or dragon, aimed at the players</sub></td>
    <td align="center" valign="top"><b>Random</b><br><sub>Any four cars</sub></td>
  </tr>
</table>

### Power-ups

<table>
  <tr>
    <td align="center" valign="bottom" width="14%"><img src=".github/media/power_boost.png" width="48" alt=""></td>
    <td align="center" valign="bottom" width="14%"><img src=".github/media/power_magnet.png" width="48" alt=""></td>
    <td align="center" valign="bottom" width="14%"><img src=".github/media/power_multiball.png" width="48" alt=""></td>
    <td align="center" valign="bottom" width="14%"><img src=".github/media/power_grow.png" width="48" alt=""></td>
    <td align="center" valign="bottom" width="14%"><img src=".github/media/power_shield.png" width="48" alt=""></td>
    <td align="center" valign="bottom" width="14%"><img src=".github/media/power_freeze.png" width="48" alt=""></td>
    <td align="center" valign="bottom" width="14%"><img src=".github/media/power_mirror.png" width="48" alt=""></td>
  </tr>
  <tr>
    <td align="center" valign="top"><b>Speed</b><br><sub>Your cart moves 50% faster</sub></td>
    <td align="center" valign="top"><b>Magnet</b><br><sub>The ball bends toward your cart</sub></td>
    <td align="center" valign="top"><b>Multiball</b><br><sub>Two more balls until the point ends</sub></td>
    <td align="center" valign="top"><b>Big cart</b><br><sub>Covers more of the goal</sub></td>
    <td align="center" valign="top"><b>Shield</b><br><sub>A row of shields stops one goal or one attack</sub></td>
    <td align="center" valign="top"><b>Freeze</b><br><sub>The rival moves at half speed</sub></td>
    <td align="center" valign="top"><b>Mirror rails</b><br><sub>A second cart that moves the other way</sub></td>
  </tr>
</table>

## Controls

| Action | Player 1 | Player 2 | Gamepad |
|---|---|---|---|
| Move | <kbd>W</kbd> <kbd>S</kbd> | <kbd>↑</kbd> <kbd>↓</kbd> | Stick or D-pad |
| Parry | <kbd>D</kbd> | <kbd>←</kbd> | Bottom button |
| Pause | <kbd>Esc</kbd> | <kbd>Esc</kbd> | Start |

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
| Art, music, name and logo | [All rights reserved](assets/LICENSE) |
| Agent skills in `.claude/skills/` | [Apache 2.0](.claude/skills/LICENSE) |

You can study, change and share the code under the terms of version 3 of the GPL. A version of your own needs its own art,
music, name and logo.

Copyright (c) 2026-2027 Dayron Mustelier.
