shader_type canvas_item;
// Draws each puff as a round lump over the others, on whole pixels and in flat bands of color.

const int MOST = 48;

// Place on the screen, radius and strength of each puff.
uniform vec4 puffs[MOST];
uniform int count = 0;
uniform float clock = 0.0;

group_uniforms shape;
// How uneven the edge of a puff is.
uniform float bumps : hint_range(0.0, 1.0) = 0.45;
uniform float bump_size : hint_range(3.0, 40.0) = 9.0;
// Age, from 0 to 1, at which a puff starts to break into pieces.
uniform float tear_from : hint_range(0.0, 1.0) = 0.2;
uniform float opacity : hint_range(0.0, 1.0) = 0.92;

group_uniforms colors;
uniform vec3 shadow : source_color = vec3(0.200, 0.173, 0.259);
uniform vec3 dark : source_color = vec3(0.341, 0.306, 0.384);
uniform vec3 middle : source_color = vec3(0.459, 0.420, 0.471);
uniform vec3 bright : source_color = vec3(0.592, 0.549, 0.576);

varying vec2 world;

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
}

void fragment() {
	vec2 pixel = floor(world) + 0.5;
	vec2 flow = pixel / bump_size + vec2(0.0, clock * 1.2);
	float bump = noise(flow) * 0.65 + noise(flow * 2.3 + 17.0) * 0.35;
	float highest = 0.0;
	vec2 side = vec2(0.0);
	float left = 0.0;
	for (int i = 0; i < count; i++) {
		vec2 away = (pixel - puffs[i].xy) / puffs[i].z;
		float height = 1.0 - dot(away, away) - (1.0 - bump) * bumps;
		if (height > 0.0 && sqrt(height) * puffs[i].z > highest) {
			highest = sqrt(height) * puffs[i].z;
			side = away;
			left = puffs[i].w;
		}
	}
	// The light comes from the top left.
	float light = 0.5 - dot(side, vec2(0.5, 0.65)) + (bump - 0.5) * 0.7;
	vec3 color = shadow;
	color = light > 0.12 ? dark : color;
	color = light > 0.40 ? middle : color;
	color = light > 0.74 ? bright : color;
	// It goes away in pieces, from the thin parts to the thick ones.
	float age = clamp((1.0 - left - tear_from) / (1.0 - tear_from), 0.0, 1.0);
	float whole = noise(pixel / 7.0 + vec2(3.0, clock * 1.5)) * 0.6 + noise(pixel / 11.0 + 40.0) * 0.4;
	bool is_there = highest > 0.0 && whole > age * 0.95;
	COLOR = vec4(color, is_there ? opacity : 0.0);
}
