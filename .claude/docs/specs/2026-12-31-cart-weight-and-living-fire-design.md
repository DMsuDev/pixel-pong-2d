# Cart weight and living fire

Approved on 2026-12-31, after the first look at the match.

**Why:** the carts change speed at once and feel weightless. The ball is a picture with 32 fixed angles, and its tail jumps to the other side on each bounce.

## Cart

- About 0.3 s to reach 420 px/s. It rolls about 60 px after the key is released.
- Turning back brakes first, in about 0.16 s, and then pulls away.
- A short bounce at the ends of the rail.
- A few short sparks from the wheels, only when it turns back at high speed.
- The AI has the same inertia and brakes earlier.

## Ball

- A round core, almost white and always visible. The collision does not change.
- A shader moves the flame, on whole pixels and with the fire colors of the palette.
- The tail follows the real path of the ball, bends at the corner of a bounce and grows with the speed.
- A few embers. The ball of the menu uses the same fire.

## Approaches

- **Shader over the real path (chosen):** no fixed angles and no gaps.
- **Particles only:** gaps at high speed, and the ball is harder to read.
- **More drawn angles:** still a picture that turns.

## Not included

Train, new sounds and the carts of the menu. AI levels change only if the matches between AIs get out of order.
