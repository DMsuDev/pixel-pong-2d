shader_type canvas_item;
// Loose rocks with a natural outline for the walls of the cave. Paint the Wall terrain and this draws the stones.

#include "res://assets/arena/tiles/cave.gdshaderinc"
#include "res://assets/arena/lights/pixel_light.gdshaderinc"

/// From the darkness to the lightest stone.
uniform vec3 ramp[6] : source_color;
uniform vec2 stone_size = vec2(16.0, 14.0);
/// How much taller than wide the stones get. High values make the columns of a cliff.
uniform float stretch : hint_range(1.0, 5.0) = 1.0;
uniform float light : hint_range(0.0, 1.0) = 0.6;
/// Difference between the stones.
uniform float tone : hint_range(0.0, 1.0) = 0.35;
uniform float inset : hint_range(0.0, 12.0) = 6.0;
uniform float rough : hint_range(0.0, 12.0) = 6.0;
/// How deep the cracks bite the outline.
uniform float notch : hint_range(0.0, 8.0) = 3.0;
/// Pixels that the stones take to get lost in the dark. Zero keeps them all.
uniform float fade : hint_range(0.0, 20.0) = 12.0;
uniform float shadow : hint_range(0.0, 1.0) = 0.5;
/// Contrast between the lit left side and the dark right side of each stone. It turns tall stones into a cliff.
uniform float facet : hint_range(0.0, 1.0) = 0.0;
/// How much darker the stones get at the foot of the wall.
uniform float foot : hint_range(0.0, 1.0) = 0.0;

varying vec2 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 pixel = floor(place) + 0.5;
	float border = edge_at(pixel, inset, rough);
	float field = texture(NORMAL_TEXTURE, UV).r * FIELD_RANGE;
	vec4 stone = stone_at(vec2(pixel.x, pixel.y / stretch), stone_size);
	float inside = field - border - (1.0 - clamp(stone.x / 3.0, 0.0, 1.0)) * notch;
	NORMAL = vec3(0.0, 0.0, 1.0);
	if (inside < 0.0) {
		float dark = step(border * 0.35, field) * 0.5 + step(border * 0.7, field) * 0.5;
		COLOR = vec4(ramp[0], dark * shadow);
	} else if (inside < 1.3 || stone.x < 0.9) {
		COLOR = vec4(ramp[0], 1.0);
	} else {
		float bevel = 1.0 - clamp(stone.x / 4.5, 0.0, 1.0);
		float value = light + (stone.y - 0.5) * tone + step(stone.x, 2.4) * dot(stone.zw, vec2(-0.5, -0.8)) * 0.2;
		value -= sign(stone.z) * step(stone.x, 5.0) * facet;
		value -= (1.0 - smoothstep(2.0, 12.0, inside)) * foot;
		if (fade > 0.0) {
			value -= clamp((inside - 5.0 + (stone.y - 0.5) * 9.0) / fade, 0.0, 1.0) * (light + 0.2);
		}
		COLOR = vec4(ramp[int(clamp(value, 0.0, 0.99) * 6.0)], 1.0);
		NORMAL = normalize(vec3(stone.zw * bevel * 0.9, 1.0));
	}
}
