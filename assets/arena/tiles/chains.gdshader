shader_type canvas_item;
// Moves the chains and the gears of the mirror rails with the carts. The links of the tiles repeat, so they slide inside
// their own tile, and each gear shows one of its drawn turns.

#include "res://assets/arena/tiles/rail_laying.gdshaderinc"

const float TILE = 20.0;
// Godot leaves a pixel around each tile in the texture that it makes from the sheet.
const float PADDING = 1.0;
// Column of the first turn of the gear in the sheet, its row, how many there are and the angle between two teeth.
const vec2 GEAR = vec2(5.0, 2.0);
const float TURNS = 4.0;
const float TOOTH = 1.047198;

uniform sampler2D sheet : source_color, filter_nearest;
uniform sampler2D sheet_normal : hint_normal, filter_nearest;
// Pixels that each player has pulled: x is the left one and y the right one. Down is positive.
uniform vec2 pulled = vec2(0.0);
// Middle of the loops, from the center of the screen, and the height that divides their upper and lower sides.
uniform float loop_middle = 290.0;
uniform vec2 center = vec2(480.0, 290.0);
uniform float gear_radius = 9.0;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 pixel = UV / TEXTURE_PIXEL_SIZE;
	vec2 cell = floor(pixel / (TILE + 2.0 * PADDING));
	vec2 inside = mod(pixel, TILE + 2.0 * PADDING) - PADDING;
	vec2 from = world - center;
	float side = sign(from.x);
	float travel = floor(from.x < 0.0 ? pulled.x : pulled.y);
	if (cell.x == 5.0) {
		// The outer chain goes with the main cart and the inner one goes back.
		inside.y = mod(inside.y - travel * (abs(from.x) > loop_middle ? 1.0 : -1.0), TILE);
	} else if (cell.x == 6.0) {
		// Above it goes to the outside, and below it comes back.
		inside.x = mod(inside.x - travel * side * (from.y < 0.0 ? 1.0 : -1.0), TILE);
	} else {
		float turn = travel * side / gear_radius;
		cell = GEAR + vec2(floor(mod(turn / TOOTH, 1.0) * TURNS), 0.0);
	}
	vec2 uv = (cell * TILE + inside) / vec2(textureSize(sheet, 0));
	COLOR = texture(sheet, uv);
	COLOR.a *= is_laid(world) ? 1.0 : 0.0;
	NORMAL_MAP = texture(sheet_normal, uv).rgb;
}
