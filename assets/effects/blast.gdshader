shader_type canvas_item;
render_mode unshaded;
// Fire that turns into smoke, pieces and a wave, on whole pixels, in flat bands of color and without outline.

#include "res://assets/effects/pixel_fire.gdshaderinc"

const int MOST_PUFFS = 24;
const int MOST_CHIPS = 32;

// Place, radius and strength of each ball of fire, measured from the node.
uniform vec4 puffs[MOST_PUFFS];
uniform int count = 0;
// Place, turn and kind of each piece: 0 ember, 1 plank, 2 iron, 3 stone.
uniform vec4 chips[MOST_CHIPS];
uniform int chip_count = 0;
// Age, from 0 to 1.
uniform float share : hint_range(0.0, 1.0) = 0.0;
// Radius of the wave and how strong it still is.
uniform vec2 wave = vec2(0.0);

group_uniforms shape;
uniform float bumps : hint_range(0.0, 1.0) = 0.5;
uniform float bump_size : hint_range(3.0, 40.0) = 8.0;
// How long the fire lasts before only smoke is left.
uniform float burning : hint_range(0.05, 1.0) = 0.45;
// Age at which the smoke starts to break into pieces.
uniform float tear_from : hint_range(0.0, 1.0) = 0.3;

varying vec2 world;
varying flat vec2 center;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	center = floor((MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy);
}

void fragment() {
	vec2 pixel = floor(world) + 0.5;
	vec2 place = pixel - center;
	vec4 paint = vec4(0.0);

	// The wave is a thin ring with gaps, wider at the start.
	float ring = abs(length(place) - wave.x);
	if (wave.y > 0.0 && ring < 1.0 + wave.y * 2.5 && noise(pixel / 6.0 + 9.0) < 0.25 + wave.y * 0.75) {
		paint = vec4(wave.y > 0.6 ? FIRE_YELLOW : (wave.y > 0.3 ? FIRE_AMBER : SMOKE_BRIGHT), 1.0);
	}

	// Balls of fire, one over another.
	vec2 flow = pixel / bump_size + vec2(0.0, share * 3.0);
	float bump = noise(flow) * 0.65 + noise(flow * 2.3 + 17.0) * 0.35;
	float highest = 0.0;
	vec2 side = vec2(0.0);
	float heat = 0.0;
	for (int i = 0; i < count; i++) {
		vec2 away = (place - puffs[i].xy) / puffs[i].z;
		float height = 1.0 - dot(away, away) - (1.0 - bump) * bumps;
		if (height > 0.0 && sqrt(height) * puffs[i].z > highest) {
			highest = sqrt(height) * puffs[i].z;
			side = away;
			// The smallest balls go out first.
			heat = height + 1.2 - (1.0 - puffs[i].w) / burning * mix(1.5, 1.0, clamp(puffs[i].z / 20.0, 0.0, 1.0));
		}
	}
	float whole = noise(pixel / 7.0 + vec2(3.0, share * 2.0)) * 0.6 + noise(pixel / 11.0 + 40.0) * 0.4;
	float age = clamp((share - tear_from) / (1.0 - tear_from), 0.0, 1.0);
	if (highest > 0.0 && whole > age * 0.95) {
		float light = 0.5 - dot(side, vec2(0.5, 0.65)) + (bump - 0.5) * 0.7;
		vec3 color = light > 0.74 ? SMOKE_BRIGHT : (light > 0.40 ? SMOKE_MIDDLE : (light > 0.12 ? SMOKE_DARK : SMOKE_SHADOW));
		heat += (bump - 0.5) * 0.8;
		color = heat > 0.02 ? FIRE_SMOULDER : color;
		color = heat > 0.18 ? FIRE_RED : color;
		color = heat > 0.42 ? FIRE_ORANGE : color;
		color = heat > 0.74 ? FIRE_AMBER : color;
		color = heat > 1.08 ? FIRE_YELLOW : color;
		color = heat > 1.45 ? FIRE_CORE : color;
		paint = vec4(color, 1.0);
	}

	// Pieces over the fire. Each one goes away at its own moment.
	for (int i = 0; i < chip_count; i++) {
		float own = hash(vec2(float(i), 3.0));
		if (share > 0.62 + own * 0.36) {
			continue;
		}
		float turn = chips[i].z + own * 6.283;
		vec2 along = vec2(cos(turn), sin(turn));
		vec2 at = place - floor(chips[i].xy);
		vec2 on = vec2(dot(at, along), dot(at, vec2(-along.y, along.x)));
		int kind = int(chips[i].w + 0.5);
		if (kind == 0) {
			float size = share < 0.4 ? 1.5 : 1.0;
			if (max(abs(at.x), abs(at.y)) < size) {
				paint = vec4(share < 0.25 ? FIRE_CORE : (share < 0.45 ? FIRE_YELLOW : (share < 0.65 ? FIRE_AMBER : FIRE_ORANGE)), 1.0);
			}
			continue;
		}
		vec2 half_size = kind == 1 ? vec2(5.0 + own * 4.0, 1.8 + own) : (kind == 2 ? vec2(2.6 + own * 2.0, 1.6) : vec2(2.0 + own * 1.8, 1.8 + own));
		if (abs(on.x) < half_size.x && abs(on.y) < half_size.y) {
			// The side that looks to the top left is lit.
			float lit = dot(on.x * along + on.y * vec2(-along.y, along.x), vec2(-0.5, -0.85));
			vec3 low = kind == 1 ? vec3(0.431, 0.247, 0.227) : (kind == 2 ? vec3(0.345, 0.392, 0.518) : vec3(0.290, 0.259, 0.345));
			vec3 mid = kind == 1 ? vec3(0.576, 0.353, 0.259) : (kind == 2 ? vec3(0.518, 0.580, 0.659) : vec3(0.392, 0.357, 0.424));
			vec3 top = kind == 1 ? vec3(0.831, 0.604, 0.361) : (kind == 2 ? vec3(0.714, 0.769, 0.784) : vec3(0.647, 0.604, 0.580));
			vec3 color = lit > 0.7 ? top : (lit > -0.7 ? mid : low);
			// The tips of the planks are still burning.
			color = kind == 1 && share < 0.5 && on.x > half_size.x - 2.0 ? FIRE_ORANGE : color;
			paint = vec4(color, 1.0);
		}
	}
	COLOR = paint;
}
