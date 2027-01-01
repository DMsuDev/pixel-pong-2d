# Gamepad rumble

## Goal

The gamepad shakes on the strong moments of a match, and only for the player they happen to.

## Approaches

1. **Godot's own `Input.start_joy_vibration`, with one cue resource for each event.** No plugin. Each pad gets
   its own shake, and the strengths are edited like the sounds. Picked.
2. Follow the camera shake. Less code, but both pads would shake alike, so a player could not tell whose cart broke.
3. A plugin. Only worth it for adaptive triggers or HD haptics, which nobody asked for.

## Design

- `RumbleCue` resource: weak motor, strong motor and time. One file for each in `assets/controls/rumble/`.
- `Rumble` autoload: `play(cue, side)`, with side -1 red, 1 blue and 0 both. It shakes the pad of a player only
  when that player uses the gamepad, and never for the AI.
- A weaker cue does not cut a stronger one that still runs. The pause stops everything.
- Setting "Vibration", 0 to 100 %, in the settings screen. Moving it gives a short preview. With 0 nothing shakes.

| Event | Who | Weak / strong / seconds |
|---|---|---|
| A cart of yours breaks | you | 0.6 / 1.0 / 0.5 |
| The dragon burns your rail | you | 0.5 / 0.4 / 0.8 |
| A ball, bomb or bolt lands on your side | you | 0.3 / 0.5 / 0.2 |
| The TNT car explodes | both | 0.6 / 0.8 / 0.4 |
| You concede a goal | you | 0.4 / 0.9 / 0.45 |
| You parry | you | 0.45 / 0.0 / 0.1 |

A normal hit of the ball does not shake: it would never stop.

## Not checked by tests

The tests see which cue goes to which player. How it feels needs a real gamepad.
