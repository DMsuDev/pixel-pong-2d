shader_type canvas_item;
render_mode unshaded;
// Fire along the path of the ball, on whole pixels and in flat bands of color.

const int POINTS = 16;
const int SPARKS = 18;

// Measured from the node. While it is empty, as in the editor, the fire is round.
uniform vec2 path[POINTS];
// How far the flames have gone. It stops with the pause, unlike TIME.
uniform vec2 drift = vec2(0.0);
// A waiting ball: an ember without fire, hotter on the side it will go to.
uniform bool is_ember = false;
uniform vec2 aim = vec2(0.0);
uniform float breath : hint_range(0.0, 1.0) = 0.0;
// While a new ball is made, sparks come from outside and join it.
uniform float born : hint_range(0.0, 1.0) = 1.0;

group_uniforms shape;
uniform float head_radius : hint_range(4.0, 20.0) = 12.0;
uniform float core_radius : hint_range(1.0, 12.0) = 6.0;
uniform float tail_radius : hint_range(0.0, 14.0) = 8.0;

uniform float ember_radius : hint_range(4.0, 20.0) = 10.0;
// How far from the middle the hottest spot of an ember is.
uniform float aim_shift : hint_range(0.0, 8.0) = 3.0;

group_uniforms birth;
uniform float spark_reach : hint_range(10.0, 80.0) = 46.0;
// Turn of the sparks on their way in.
uniform float spark_turn : hint_range(0.0, 6.0) = 2.4;

group_uniforms motion;
uniform float flame_size : hint_range(2.0, 20.0) = 7.0;
uniform float raggedness : hint_range(0.0, 2.0) = 1.15;
// How far the tail sways.
uniform float sway : hint_range(0.0, 20.0) = 4.0;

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
	// The noise stays in the room and goes along the tail, so the ball leaves its fire behind.
	vec2 flow = pixel - floor(drift);
	float wind = noise(flow / 13.0 + 5.0) - 0.5;
	// Hottest part of the path for this pixel, and how old the fire is there.
	float heat = -1.0;
	float age = 0.0;
	for (int i = 0; i < POINTS - 1; i++) {
		vec2 along = path[i + 1] - path[i];
		float t = clamp(dot(place - path[i], along) / max(dot(along, along), 0.0001), 0.0, 1.0);
		// Only to the sides, so the tail keeps its direction.
		vec2 side = vec2(-along.y, along.x) / max(length(along), 0.01);
		float here = (float(i) + t) / float(POINTS - 1);
		float radius = mix(head_radius, tail_radius, pow(here, 0.7));
		vec2 middle_of_fire = path[i] + along * t + side * wind * sway * 2.0 * smoothstep(0.1, 0.8, here);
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
	if (is_ember) {
		float hot = 1.0 - distance(place, aim * aim_shift) / (ember_radius + 3.0);
		// Dark cracks that close when it glows.
		hot += breath * 0.14 - noise(place / 2.5 + 40.0) * mix(0.4, 0.2, breath);
		color = hot > 0.0 ? red : smoulder;
		color = hot > 0.18 ? orange : color;
		color = hot > 0.36 ? amber : color;
		color = hot > 0.52 ? yellow : color;
		color = hot > 0.68 ? core : color;
		// The ball grows with the sparks that arrive, and glows whole for a moment.
		float size = ember_radius * smoothstep(0.35, 0.9, born);
		color = born < 1.0 && middle < size * 0.7 ? mix(born > 0.75 ? core : yellow, color, step(0.94, born)) : color;
		color = middle > size - 1.5 ? smoulder : color;
		heat = middle < size ? 1.0 : 0.0;
		for (int i = 0; i < SPARKS && born < 1.0; i++) {
			float own = hash(vec2(float(i), 11.0));
			float way = clamp((born - own * 0.35) / 0.6, 0.0, 1.0);
			if (way >= 1.0) {
				continue;
			}
			float turn = float(i) * 2.399 + spark_turn * way * way;
			// Two more spots behind each spark, so its way can be seen.
			for (int j = 0; j < 3; j++) {
				float before = max(way - float(j) * 0.07, 0.0);
				float far = spark_reach * (0.6 + own * 0.4) * (1.0 - before * before);
				vec2 at = floor(vec2(cos(turn - float(j) * 0.12), sin(turn - float(j) * 0.12)) * far) + 0.5;
				if (max(abs(place.x - at.x), abs(place.y - at.y)) < (j == 0 ? 1.6 : 1.0) && born > own * 0.2) {
					color = j == 0 ? (way > 0.6 ? core : yellow) : (j == 1 ? amber : red);
					heat = 1.0;
				}
			}
		}
	}
	COLOR = vec4(color, heat > 0.0 || (!is_ember && middle < core_radius + 2.0) ? 1.0 : 0.0);
}
