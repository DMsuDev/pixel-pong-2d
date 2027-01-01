# Display options, shader warm-up and quality

## Why

A pixel art game looks right only at whole multiples of its size. The first explosion and the first crater of a
session also stopped the game for about 9 ms on a fast PC, while their shaders were prepared.

## What the player gets

- **Fullscreen**: on or off. It is borderless. The old exclusive mode is gone.
- **Window**: it opens at the largest multiple of 960x540 that fits. The player drags or maximizes it, and the game
  remembers that. It shrinks when it does not fit, or when the resolution of the screen goes down.
- The picture always fills the window, without changing its shape.
- **Screen fit**: pixel perfect with black bars (default), or fill. The row only appears in fullscreen, on screens
  where the two look different, such as 1440p and 768p.
- **Quality**: low or high (default). It only changes which lights are on.

Settings saved by version 1 are converted when they are read: both kinds of whole screen become fullscreen, and the
window starts again at its largest exact size.

## How it works

- `Settings` compares the size of the window on every frame. In `viewport` stretch mode, `size_changed` does not fire
  when the player drags the window.
- Only a size that the player gives is remembered. When the game shrinks the window, the saved size stays, so it comes
  back on a larger screen.
- Lights in the group `high_lights` need high quality. `Settings` turns them on or off, also when they
  enter the tree later. At low quality `DayNight` adds `low_quality_light` to the ambient color.
- `shader_warmup.tscn` draws each effect shader on 2x2 px under the red cart, and leaves after two drawn frames. `Gate`
  does not open while one is in the tree. A new effect shader needs its own rectangle there.

## Approaches

- **Window scale from x1 to x4**: built and removed. The game is 960x540, so on a 1080p screen only x1 fits in a window
  and the option did nothing.
- **Pixel perfect in a window**: built and removed. A maximized window on a 1080p screen kept the game at 960x540 with
  black all around it.
- **Medium quality**: built and removed. It only turned off the crystals, the mushrooms and the obstacles, so it looked
  like high and saved at most 0.03 ms.
- **Object pool**: rejected. Creating an explosion takes 0.2 ms, and GDScript has no garbage collector pauses.
- **Loading text in a corner**: rejected. The gate already shows the progress, and the load takes about 0.6 s.
- **Warm-up inside the `Gate` scene**: rejected. There the shaders would not be drawn with the lights of the map.
- **Warm-up inside the match and the menu**: chosen.

## Measured on an RTX 5060 laptop, with an empty Godot shader cache

- Worst frame of the first explosion: 8.6 to 12.4 ms before, 1.1 to 1.6 ms after. First crater: 8.7 to 10.1 ms
  before, 1.5 to 1.6 ms after. The gate stays shut about 40 ms longer.
- GPU time by night, low against high: 0.15 and 0.21 ms in the tavern, 0.18 and 0.25 ms in the cavern.
- Not measured on integrated graphics.
