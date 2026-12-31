shader_type canvas_item;
// Rails and sleepers of the second cart.

#include "res://assets/arena/tiles/rail_laying.gdshaderinc"

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	COLOR.a *= is_laid(world) ? 1.0 : 0.0;
}
