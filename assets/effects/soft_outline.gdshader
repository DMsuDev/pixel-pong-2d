shader_type canvas_item;
// Repaints the dark outline of a sprite, so the props match the floor of their map.

#include "res://assets/arena/lights/pixel_light.gdshaderinc"

/// Tone of the joints of the floor.
uniform vec3 tone : source_color = vec3(0.1647, 0.1451, 0.1882);

const vec3 DRAWN = vec3(0.0431, 0.0353, 0.0667);

void fragment() {
	if (COLOR.a > 0.99 && distance(COLOR.rgb, DRAWN) < 0.02) {
		float open = 1.0;
		open = min(open, texture(TEXTURE, UV + vec2(TEXTURE_PIXEL_SIZE.x, 0.0)).a);
		open = min(open, texture(TEXTURE, UV - vec2(TEXTURE_PIXEL_SIZE.x, 0.0)).a);
		open = min(open, texture(TEXTURE, UV + vec2(0.0, TEXTURE_PIXEL_SIZE.y)).a);
		open = min(open, texture(TEXTURE, UV - vec2(0.0, TEXTURE_PIXEL_SIZE.y)).a);
		vec2 border = min(UV, 1.0 - UV) / TEXTURE_PIXEL_SIZE;
		if (open < 0.99 || min(border.x, border.y) < 1.0) {
			COLOR.rgb = tone;
		}
	}
}
