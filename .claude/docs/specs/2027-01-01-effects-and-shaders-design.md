# Effects and shaders

Approved on 2027-01-01.

**Why:** five scripts created effects, each one in its own layer. The explosion of a car was drawn under the train, and
the ring of a power-up under the cart. Five shaders had the same noise and the same colors.

## Effects

- The scene `scenes/effects/effects.tscn` creates every flash, explosion and crater. The match has one, and so does the
  scenery of the menu. Whoever wants an effect says which one and where.
- It has three layers:

| Layer | Where | What |
|---|---|---|
| `Floor` | Under the obstacles, the train and the carts | Craters |
| `Middle` | Over the train, its smoke and the carts, under the ball | Explosion of a car, power-up, dust, splinters and rubble |
| `Top` | Over the ball, as before | Parry, impact, muzzle, and the explosions of goals and shots |

- The list of effects that go in `Middle` is in the inspector. An effect that is not in it goes in `Top`.
- `Items` and `Shots` have the node in the inspector. An obstacle appears during the match, so it finds the node by its
  group, as the cannons find `Shots`.
- The test room uses the node of its match, so it shows what the match shows.

## Shaders

- `assets/effects/pixel_fire.gdshaderinc` has the noise and the colors of Fire and Smoke. The ball, the fire of the
  dragon, the explosions, the crater and the smoke of the train include it.
- Those colors are no longer in the inspector of each material. They change in that file, for every effect at once.
- The picture does not change.

## Approaches

- **A node in the scene (chosen):** its effects go away with the match, and its layers can be seen in the editor.
- **An autoload:** shorter to call, but the effects would outlive their match and its layers would be far from the court.
- **Only a higher `z_index`:** one line fixes the explosion, but the five copies stay.

## Not included

The camera shake and the sounds stay with whoever causes them. The noise of the cavern and of the light rays is
different, so it stays apart.
