shader_type canvas_item;
render_mode unshaded;
// Fire along the path of the ball, on whole pixels and in flat bands of color.

const int POINTS = 16;

// Measured from the node. While it is empty, as in the editor, the fire is round.
uniform vec2 path[POINTS];
uniform float clock = 0.0;

group_uniforms shape;
uniform float head_radius : hint_range(4.0, 20.0) = 12.0;
uniform float core_radius : hint_range(1.0, 12.0) = 6.0;
uniform float tail_radius : hint_range(0.0, 14.0) = 8.0;

group_uniforms motion;
uniform float flame_size : hint_range(2.0, 20.0) = 7.0;
uniform float flame_speed : hint_range(0.0, 200.0) = 90.0;
uniform float raggedness : hint_range(0.0, 2.0) = 1.15;
// How far the tail sways.
uniform float sway : hint_range(0.0, 20.0) = 11.0;
uniform float steps_per_second : hint_range(4.0, 60.0) = 24.0;

group_uniforms colors;
uniform vec3 smoulder : source_color = vec3(0.431, 0.110, 0.204);
uniform vec3 red : source_color = vec3(0.706, 0.227, 0.173);
uniform vec3 orange : source_color = vec3(0.910, 0.416, 0.157);
uniform vec3 amber : source_color = vec3(0.973, 0.647, 0.227);
uniform vec3 yellow : source_color = vec3(0.988, 0.847, 0.408);
uniform vec3 core : source_color = vec3(1.0, 0.965, 0.800);

varying vec2 world;
varying flat vec2 center;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x),
			mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	center = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 pixel = floor(world) + 0.5;
	vec2 place = pixel - center;
	// The noise stays in the room and goes up, so the ball leaves its fire behind.
	float tick = floor(clock * steps_per_second) / steps_per_second;
	vec2 flow = pixel + vec2(0.0, tick * flame_speed);
	vec2 wind = vec2(noise(flow / 13.0 + 5.0), noise(flow / 13.0 + 41.0)) - 0.5;
	// Hottest part of the path for this pixel, and how old the fire is there.
	float heat = -1.0;
	float age = 0.0;
	for (int i = 0; i < POINTS - 1; i++) {
		vec2 along = path[i + 1] - path[i];
		float t = clamp(dot(place - path[i], along) / max(dot(along, along), 0.0001), 0.0, 1.0);
		float here = (float(i) + t) / float(POINTS - 1);
		float radius = mix(head_radius, tail_radius, pow(here, 0.7));
		vec2 middle_of_fire = path[i] + along * t + wind * sway * 2.0 * smoothstep(0.1, 0.8, here);
		float found = 1.0 - distance(place, middle_of_fire) / radius;
		if (found > heat) {
			heat = found;
			age = here;
		}
	}
	float flicker = noise(flow / flame_size) * 0.65 + noise(flow / flame_size * 2.1 + 17.0) * 0.35;
	flicker = smoothstep(0.2, 0.8, flicker);
	heat -= flicker * raggedness * mix(0.35, 1.0, age);
	heat = heat * mix(1.6, 0.85, age) + 0.1;
	float middle = distance(pixel, floor(center) + 0.5);
	vec3 color = smoulder;
	color = heat > 0.12 ? red : color;
	color = heat > 0.28 ? orange : color;
	color = heat > 0.48 ? amber : color;
	color = heat > 0.70 ? yellow : color;
	color = middle < core_radius + 2.0 ? yellow : color;
	color = middle < core_radius ? core : color;
	COLOR = vec4(color, heat > 0.0 || middle < core_radius + 2.0 ? 1.0 : 0.0);
}
