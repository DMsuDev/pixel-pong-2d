# Controls hint

Approved on 2026-12-31.

**Why:** the only way to discover the parry was to open the settings.

## What it is

- Before the first serve, the keys of each player appear around their cart: up above it, down below it and the parry
  in front. They follow the cart.
- A key lights up when the player presses it. The hint leaves when the three are lit, or after 6 seconds.
- The first ball waits until both players are done. The time does not count behind the gate or in the pause menu.
- Only people see it, once each. Player 2 still sees it the first time that a second person plays.
- It shows the key that the player chose in the settings, or the stick and the lower button of a gamepad. The last
  device used decides. With a gamepad connected, it starts with the gamepad.
- "Show controls" in the settings brings it back before every match.
- `Show Mode` in `scenes/hint/controls_hints.tscn` can turn it off or force it. The times, the distances and the hold
  of the serve are there and in `player_hint.tscn`.
- `-- --no-hints` turns it off from the command line. The tests also run without it.
- The test room has a button that shows it to the chosen player.

## Approaches

- **Keys around the cart (chosen):** each key is on the side where it moves the cart, and the court stays clear.
- **Hanging sign:** the same look as the menus, but it covers the court and has to be read.
- **Marks burned in the floor:** harder to read, and each map would need its own.
- **Banner of the player:** too close to the score banner.
- **Ghost cart:** the best one to teach the parry, and the most expensive.
- **Plate with the three keys:** the idea of lighting them came from here. The player had to look away from the cart.

## Not included

A lesson about when to parry.
