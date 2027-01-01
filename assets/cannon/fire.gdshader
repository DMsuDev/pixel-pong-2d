shader_type canvas_item;
render_mode unshaded;
// Fire of a dragon on whole pixels: the jet from its mouth and the stretch of rail that burns.

#include "res://assets/effects/pixel_fire.gdshaderinc"

// Measured from the middle of the stretch.
uniform vec2 mouth = vec2(100.0, 0.0);
uniform float jet : hint_range(0.0, 1.0) = 0.0;
// How far the jet has gone.
uniform float jet_length : hint_range(0.0, 1.0) = 1.0;
uniform float half_length = 46.0;
uniform float strength : hint_range(0.0, 1.0) = 1.0;
uniform float clock = 0.0;

group_uniforms shape;
uniform float wall_radius : hint_range(6.0, 40.0) = 21.0;
uniform float mouth_radius : hint_range(2.0, 20.0) = 6.0;
uniform float jet_radius : hint_range(4.0, 40.0) = 19.0;
uniform float flame_size : hint_range(3.0, 30.0) = 9.0;
uniform float rise_speed : hint_range(0.0, 200.0) = 70.0;

varying vec2 world;
varying flat vec2 center;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	center = floor((MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy);
}

float flames(vec2 at) {
	return noise(at) * 0.65 + noise(at * 2.1 + 17.0) * 0.35;
}

void fragment() {
	vec2 pixel = floor(world) + 0.5;
	vec2 place = pixel - center;
	// The rail: tongues that go up from a line of fire.
	vec2 up = vec2(place.x, place.y + clock * rise_speed);
	float lick = flames(up / vec2(flame_size * 0.8, flame_size * 1.5));
	float above = clamp(-half_length - place.y, 0.0, 100.0);
	float below = clamp(place.y - half_length, 0.0, 100.0);
	float away = length(vec2(place.x, above * 0.7 + below * 1.3)) / wall_radius;
	float heat = half_length > 1.0 ? 1.15 - away - lick * 1.05 - (1.0 - strength) * 1.2 : -1.0;
	heat = heat * 1.25 + (heat > -0.4 ? 0.28 : 0.0);
	// The jet: narrow in the mouth and wide on the rail.
	if (jet > 0.0) {
		vec2 tip = mouth * (1.0 - jet_length);
		vec2 along = tip - mouth;
		float t = clamp(dot(place - mouth, along) / max(dot(along, along), 0.001), 0.0, 1.0);
		vec2 way = normalize(-mouth);
		vec2 stream = vec2(dot(place, way), dot(place, vec2(-way.y, way.x))) - vec2(clock * 420.0, 0.0);
		float ragged = flames(stream / vec2(flame_size * 2.2, flame_size * 0.8));
		float radius = mix(mouth_radius, jet_radius, t) * (0.4 + 0.6 * jet);
		float found = 1.2 - distance(place, mouth + along * t) / radius - ragged * mix(0.5, 1.0, t);
		heat = max(heat, found);
	}
	vec3 color = FIRE_SMOULDER;
	color = heat > 0.10 ? FIRE_RED : color;
	color = heat > 0.24 ? FIRE_ORANGE : color;
	color = heat > 0.44 ? FIRE_AMBER : color;
	color = heat > 0.66 ? FIRE_YELLOW : color;
	color = heat > 0.90 ? FIRE_CORE : color;
	COLOR = vec4(color, heat > 0.0 ? 1.0 : 0.0);
}
