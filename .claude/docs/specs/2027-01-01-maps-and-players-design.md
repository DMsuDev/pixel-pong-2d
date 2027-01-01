# Maps and players

Approved on 2027-01-01. Nothing changes on screen.

Before this change, `maps.tres` had three parallel lists, the names of the maps were typed again in both setup menus
and in the test room, and the light red and blue of the players were copied in three places.

## Maps

Each map has a `MapInfo` resource with its name, scene, gate and music, and `maps.tres` is one list of them. The setup
menus take the names from the list and add "Random" at the end. The test room takes the names too. A new map needs its
file, its place in the list and a button in the test room.

## Players

Each player has a `PlayerProfile` resource with its side, name, color and the prefix of its controls. Each cart holds
the profile of its player, and the shots, the fire of the dragon, the controls and the hints read it from the cart. The
sign of the winner uses the same two files.

## Approaches

The chosen one is a resource for each map and each player: short files that are easy to edit in the inspector. The
other was one resource with everything, which means fewer files, but it is harder to edit and mixes two things.

## Not included

The `-1` and `1` of the sides stay, because they also give directions. The art of the red and blue players stays as it
is, so a new color in a profile does not repaint carts or banners. The AI keeps its three levels.
