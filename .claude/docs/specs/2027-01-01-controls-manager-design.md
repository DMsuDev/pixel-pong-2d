# Controls manager

Approved on 2027-01-01.

**Why:** the settings only knew about the keyboard. The controls hint found out on its own if a player was using a
gamepad, and nothing else could ask.

## What it is

- The autoload `Controls` (`scenes/controls/controls_manager.tscn`) knows the last device used, in general and by
  each player, and says when it changes. A stick at rest does not count. Moving the mouse counts as the keyboard.
- It also gives the icon or the name of each action, so the settings and the hint show the same one.
- The Controls page of the settings changes as soon as the player touches the other device.
- Gamepad buttons can be changed like the keys: the parry, the pause and the D-pad. The stick always moves.
  A button that is already in use is swapped, only among the actions that share a gamepad.
- In the menus the stick works as a D-pad: one push is one step, and holding it repeats after a short wait. The node
  `MenuStick` of the manager does it, and holds the distances and the times.
- With one gamepad connected, "Single gamepad" chooses which player has it. Against the AI it is always player 1.
- While the game waits for a button, a key or a click cancels, and the other way round.
- In the scene of the manager: how far a stick has to move, how far the mouse has to move, the place of each icon in
  the sheet, the name of each button and `Forced Device`, for recordings.

## Approaches

- **An autoload over the Input Map (chosen):** the match already reads actions, so the game itself does not change.
- **Static functions, as before:** they cannot listen to the devices or send a signal.
- **An input addon:** it brings icon sets of each brand, and the game draws its own without brands.

## Not included

Triggers as buttons, the brand of each gamepad and pausing when a gamepad is unplugged.
