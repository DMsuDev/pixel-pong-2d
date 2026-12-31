shader_type canvas_item;
render_mode unshaded;
// Burnt floor with a hot edge that cools down. It lies flat, so it is wider than high.

uniform float share : hint_range(0.0, 1.0) = 0.0;
uniform float radius = 13.0;

group_uniforms colors;
uniform vec3 pit : source_color = vec3(0.090, 0.075, 0.122);
uniform vec3 burnt : source_color = vec3(0.141, 0.114, 0.169);
uniform vec3 smoulder : source_color = vec3(0.431, 0.110, 0.204);
uniform vec3 red : source_color = vec3(0.706, 0.227, 0.173);
uniform vec3 orange : source_color = vec3(0.910, 0.416, 0.157);
uniform vec3 amber : source_color = vec3(0.973, 0.647, 0.227);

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
	color = heat > 0.05 ? smoulder : color;
	color = heat > 0.25 ? red : color;
	color = heat > 0.48 ? orange : color;
	color = heat > 0.74 ? amber : color;
	float gone = clamp((share - 0.6) / 0.4, 0.0, 1.0);
	COLOR = vec4(color, inside > 0.0 && noise(pixel / 5.0 + 50.0) > gone ? 1.0 : 0.0);
}
