// Shared by the cave shaders. The normal map of the cavern's Wall, Curb and Liquid tiles holds the distance to the
// edge of the painted shape, so one irregular edge can run across all of its tiles.

const float FIELD_RANGE = 20.0;

vec2 hash(vec2 cell) {
	return fract(sin(vec2(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)))) * 43758.5453);
}

float noise(vec2 at) {
	vec2 cell = floor(at);
	vec2 part = fract(at);
	part = part * part * (3.0 - 2.0 * part);
	float top = mix(hash(cell).x, hash(cell + vec2(1.0, 0.0)).x, part.x);
	float bottom = mix(hash(cell + vec2(0.0, 1.0)).x, hash(cell + vec2(1.0, 1.0)).x, part.x);
	return mix(top, bottom, part.y);
}

/// How far inside the painted tiles the edge runs at this place.
float edge_at(vec2 pixel, float inset, float rough) {
	return inset + ((noise(pixel / 23.0) - 0.5) * 1.5 + (noise(pixel / 7.0 + 40.0) - 0.5) * 0.7) * rough;
}

/// Distance to the crack (x), number of the stone (y) and direction to the nearest crack (zw).
vec4 stone_at(vec2 pixel, vec2 size) {
	vec2 at = pixel / size;
	vec2 cell = floor(at);
	vec2 first = vec2(1e3);
	vec2 second = vec2(1e3);
	vec2 id = vec2(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 other = cell + vec2(float(i), float(j));
			vec2 to = (other + 0.15 + 0.7 * hash(other) - at) * size;
			if (dot(to, to) < dot(first, first)) {
				second = first;
				first = to;
				id = other;
			} else if (dot(to, to) < dot(second, second)) {
				second = to;
			}
		}
	}
	vec2 way = normalize(second - first);
	return vec4(dot((first + second) * 0.5, way), hash(id + 5.0).y, way);
}
