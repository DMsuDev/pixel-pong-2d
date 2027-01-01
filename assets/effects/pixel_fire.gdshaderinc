// What the fire and the smoke of the game share: their noise, and the colors of Fire and Smoke of art-style.md.

const vec3 FIRE_SMOULDER = vec3(0.431, 0.110, 0.204);
const vec3 FIRE_RED = vec3(0.706, 0.227, 0.173);
const vec3 FIRE_ORANGE = vec3(0.910, 0.416, 0.157);
const vec3 FIRE_AMBER = vec3(0.973, 0.647, 0.227);
const vec3 FIRE_YELLOW = vec3(0.988, 0.847, 0.408);
const vec3 FIRE_CORE = vec3(1.0, 0.965, 0.800);

const vec3 SMOKE_SHADOW = vec3(0.200, 0.173, 0.259);
const vec3 SMOKE_DARK = vec3(0.341, 0.306, 0.384);
const vec3 SMOKE_MIDDLE = vec3(0.459, 0.420, 0.471);
const vec3 SMOKE_BRIGHT = vec3(0.592, 0.549, 0.576);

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
