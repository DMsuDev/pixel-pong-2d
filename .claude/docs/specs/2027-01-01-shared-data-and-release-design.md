# Shared data, shared scenes and version 1.0.0

Approved on 2027-01-01. This closes the points of the audit that were left. On screen, only the version number of the
main menu is new.

## Court

The limits of the AI were two numbers that came from the walls and the radius of the ball, so moving a wall would have
made it guess wrong without any error. The AI now reads the walls of the match and the radius of the ball.

The limits of the power-ups, the menu backdrop and the rails are margins that are tuned on their own, and they stay.

## Power-ups

Each power-up has a `PowerKind` resource with its name, how long it works and who gets it: the player who takes it,
the rival or the balls. The match holds the list. A test checks that each one has its animation, its icon and its
button in the test room.

## Red and blue scenes

Carts, shield walls, score banners and crystals get a base scene, and the two variants inherit from it. Each variant
keeps its path, so nothing else changes. The two setup menus stay separate, because their layouts differ.

## Version and README

The project has version 1.0.0. The main menu shows it in a corner, and a Git tag `v1.0.0` marks the release. The
README, in English, has a transparent banner with the title of the game, badges and a gallery of pictures taken from
the game. There is no license file.

## Approaches

- Court: a `Court` resource for every limit was the other way. Only the AI derives its numbers from the walls, so
  reading them is enough.
- Power-ups: an `enum` would be shorter, but it gives no settings for each power-up in the inspector.
- Red and blue: one scene with its art set from code would leave the editor without a preview.
