shader_type canvas_item;
render_mode unshaded;
// Flat bands of light with the shadow of the bars, in whole pixels, and some dust in the air.

uniform vec2 size = vec2(320.0, 230.0);
instance uniform float top_width = 16.0;
instance uniform float bottom_width = 76.0;
/// Zero is a gap without a window: no bars, and soft edges.
instance uniform float bars = 4.0;
uniform float bands = 5.0;
uniform float strength : hint_range(0.0, 1.0) = 0.5;
uniform float dust_cell = 22.0;
uniform float dust_speed = 5.0;
instance uniform vec4 light : source_color = vec4(1.0, 0.8, 0.5, 0.5);
instance uniform float tilt = 0.0;

float hash(vec2 cell) {
	return fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 pixel = floor(UV * size);
	float down = pixel.y / size.y;
	float width = mix(top_width, bottom_width, down);
	float across = (pixel.x - size.x * 0.5 - floor(pixel.y * tilt)) / width + 0.5;
	float inside = step(0.0, across) * step(across, 1.0);
	// The bars of the window leave darker lines.
	float soft = ceil(clamp(min(across, 1.0 - across) * 4.0, 0.0, 1.0) * bands) / bands;
	float bar = bars > 0.0 ? step(0.22, fract(across * bars)) * 0.6 + 0.4 : soft;
	float fade = floor((1.0 - down) * bands + 0.3) / bands;
	float glow = inside * bar * fade * strength;
	vec2 moved = pixel + vec2(floor(TIME * dust_speed * 0.4), -floor(TIME * dust_speed));
	vec2 cell = floor(moved / dust_cell);
	vec2 speck = floor(vec2(hash(cell), hash(cell + 7.0)) * dust_cell);
	float dust = inside * fade * step(0.5, hash(cell + 3.0)) * step(length(floor(mod(moved, dust_cell)) - speck), 0.1);
	COLOR = vec4(light.rgb, light.a * clamp(glow + dust, 0.0, 1.0));
}
