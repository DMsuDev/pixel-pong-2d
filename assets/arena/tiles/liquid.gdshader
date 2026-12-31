shader_type canvas_item;
render_mode unshaded;
// Lava or water with a natural bank. Paint the Liquid terrain and this draws the shape, in whole pixels.

#include "res://assets/arena/tiles/cave.gdshaderinc"

/// From the bank to the hottest or lightest part.
uniform vec3 ramp[6] : source_color;
/// Rock around the liquid: dark line and lit lip.
uniform vec3 crack : source_color = vec3(0.09, 0.075, 0.12);
uniform vec3 lip : source_color = vec3(0.37, 0.32, 0.32);
/// Lava has plates of crust. Water only has ripples.
uniform bool has_crust = true;
uniform float plate : hint_range(6.0, 40.0) = 20.0;
/// Part of the plates that are cold.
uniform float crust : hint_range(0.0, 1.0) = 0.4;
uniform float vein : hint_range(0.0, 6.0) = 1.5;
uniform float flow = 1.6;
uniform float breath_time = 5.0;
uniform float inset : hint_range(0.0, 12.0) = 5.0;
uniform float rough : hint_range(0.0, 12.0) = 6.0;

varying vec2 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

vec3 lava(vec2 pixel, float depth) {
	vec2 bent = pixel * vec2(1.0, 1.3) + 4.0 * vec2(sin(pixel.y * 0.21 + TIME * 0.23), sin(pixel.x * 0.17 - TIME * 0.19));
	bent += 5.0 * (vec2(noise(pixel / 9.0), noise(pixel / 9.0 + 30.0)) - 0.5);
	bent.x += TIME * flow;
	vec4 stone = stone_at(bent, vec2(plate));
	float heat = sin(TIME * TAU / breath_time + stone.y * TAU) * 0.5 + 0.5;
	if (depth < 1.6) {
		return ramp[1];
	}
	if (fract(stone.y * 7.0) < crust && stone.x > vein + 0.6) {
		return stone.x > vein + 2.6 - heat ? ramp[0] : ramp[1];
	}
	if (stone.x < vein) {
		return ramp[5];
	}
	if (stone.x < vein * 1.8 + heat) {
		return ramp[4];
	}
	return stone.x > 6.0 + heat * 2.0 ? ramp[2] : ramp[3];
}

vec3 water(vec2 pixel, float depth) {
	// The bank throws its shadow on the water from the top left.
	float shade = depth + (noise(pixel / 11.0) - 0.5) * 3.0;
	vec3 color = shade < 3.0 ? ramp[1] : ramp[2];
	vec2 at = vec2(pixel.x + floor(TIME * flow), pixel.y);
	vec2 cell = floor(at / vec2(17.0, 7.0));
	vec2 dice = hash(cell);
	vec2 part = at - cell * vec2(17.0, 7.0);
	float wide = 3.0 + dice.x * 6.0;
	float blink = sin(TIME * TAU / breath_time + dice.y * TAU);
	bool ripple = floor(part.y) == floor(dice.y * 6.0) && part.x > 2.0 && part.x < 2.0 + wide && dice.x > 0.45;
	return ripple && depth > 3.0 && blink > -0.3 ? ramp[blink > 0.6 ? 4 : 3] : color;
}

void fragment() {
	vec2 pixel = floor(place) + 0.5;
	float border = edge_at(pixel, inset, rough);
	float field = texture(NORMAL_TEXTURE, UV).r * FIELD_RANGE;
	float depth = field - border;
	if (depth < 0.0) {
		float reach = min(border * 0.8, 3.4);
		COLOR = depth > -1.4 ? vec4(crack, 1.0) : vec4(lip, step(-reach, depth));
	} else {
		COLOR = vec4(has_crust ? lava(pixel, depth) : water(pixel, depth), 1.0);
	}
}
