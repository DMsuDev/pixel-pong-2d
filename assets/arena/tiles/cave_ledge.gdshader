shader_type canvas_item;
// A worn step around the court of the cave. Paint the Curb terrain over the court.

#include "res://assets/arena/tiles/cave.gdshaderinc"
#include "res://assets/arena/lights/pixel_light.gdshaderinc"

uniform vec3 crack : source_color = vec3(0.09, 0.075, 0.12);
uniform vec3 rim : source_color = vec3(0.49, 0.435, 0.4);
uniform float inset : hint_range(0.0, 12.0) = 3.0;
uniform float rough : hint_range(0.0, 12.0) = 4.0;

varying vec2 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 pixel = floor(place) + 0.5;
	float inside = texture(NORMAL_TEXTURE, UV).r * FIELD_RANGE - edge_at(pixel, inset, rough);
	NORMAL = vec3(0.0, 0.0, 1.0);
	if (inside < -1.2 || inside > 6.0) {
		COLOR = vec4(0.0);
	} else if (inside < 0.0) {
		COLOR = vec4(rim, step(0.35, noise(pixel / 9.0 + 7.0)));
	} else {
		COLOR = vec4(crack, inside < 1.8 ? 1.0 : (inside < 4.0 ? 0.45 : 0.2));
	}
}
