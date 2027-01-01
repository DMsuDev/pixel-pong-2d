shader_type canvas_item;
render_mode unshaded;
// Burnt floor with a hot edge that cools down. It lies flat, so it is wider than high.

#include "res://assets/effects/pixel_fire.gdshaderinc"

uniform float share : hint_range(0.0, 1.0) = 0.0;
uniform float radius = 13.0;

group_uniforms colors;
uniform vec3 pit : source_color = vec3(0.090, 0.075, 0.122);
uniform vec3 burnt : source_color = vec3(0.141, 0.114, 0.169);

varying vec2 world;
varying flat vec2 center;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	center = floor((MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy);
}

void fragment() {
	vec2 pixel = floor(world) + 0.5;
	vec2 place = (pixel - center) * vec2(1.0, 1.35);
	float rough = noise(pixel / 4.0 + 7.0);
	float inside = 1.0 - length(place) / radius + (rough - 0.5) * 0.5;
	// The heat stays longest in the cracks near the edge.
	float heat = (1.0 - share * 1.6) - abs(inside - 0.25) * 1.6 + (noise(pixel / 3.0 + 30.0) - 0.5) * 0.5;
	vec3 color = inside > 0.45 ? pit : burnt;
	color = heat > 0.05 ? FIRE_SMOULDER : color;
	color = heat > 0.25 ? FIRE_RED : color;
	color = heat > 0.48 ? FIRE_ORANGE : color;
	color = heat > 0.74 ? FIRE_AMBER : color;
	float gone = clamp((share - 0.6) / 0.4, 0.0, 1.0);
	COLOR = vec4(color, inside > 0.0 && noise(pixel / 5.0 + 50.0) > gone ? 1.0 : 0.0);
}
