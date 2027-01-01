class_name DayCycle
extends Resource
## Light of a whole day. Everything goes from 0 (dawn) to 1 (the next dawn), with noon at 0.25 and midnight at 0.75.

@export_custom(PROPERTY_HINT_NONE, "suffix:s") var duration := 60.0
## Hours of a match that starts at dawn, by day, at sunset and at night, in that order.
@export var start_hours: Array[float] = [0.05, 0.25, 0.44, 0.75]
## Color of everything that no lamp reaches.
@export var ambient: Gradient
## Light that comes in through the windows. Its alpha is its strength.
@export var rays: Gradient
@export var torch_energy: Curve
## Size of the light of a torch. A short one leaves dark corners between them.
@export_range(0.5, 4.0, 0.1) var torch_reach := 1.4
## Share of plain light that low quality adds at night, because its torches light nothing.
@export_range(0.0, 1.0, 0.05) var low_quality_light := 0.35
## How far to the side the light of the windows falls at sunrise and sunset, for each pixel down.
@export_range(0.0, 1.0, 0.05) var widest_tilt := 0.45
