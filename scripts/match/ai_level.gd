class_name AiLevel
extends Resource
## How well the AI plays. It never moves or parries better than a player can.

## Time until it notices that the ball has a new direction.
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var reaction := 0.22
## Largest mistake when it guesses where the ball arrives, at the starting speed. Faster balls make it larger.
@export_custom(PROPERTY_HINT_NONE, "suffix:px") var error := 36.0
@export_range(0.0, 1.0) var parry_chance := 0.2
## How often it moves away from a cannon ball that it will not parry.
@export_range(0.0, 1.0) var dodge_chance := 0.65
