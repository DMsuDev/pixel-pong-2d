shader_type canvas_item;
render_mode unshaded;
// A thin reflection that crosses the picture from the top left, in whole pixels, and then rests.

uniform vec3 color : source_color = vec3(1.0, 0.965, 0.8);
uniform float strength : hint_range(0.0, 1.0) = 0.6;

group_uniforms shape;
uniform float width : hint_range(1.0, 12.0, 1.0) = 3.0;
/** How far from the middle it starts and ends. */
uniform float reach = 48.0;

group_uniforms timing;
/** Seconds from one pass to the next. */
uniform float period = 2.4;
/** Seconds that a pass lasts. */
uniform float sweep = 0.5;

varying vec2 spot;
varying flat float delay;

void vertex() {
	spot = VERTEX;
	// Two obstacles never shine at the same time.
	delay = fract(MODEL_MATRIX[3].x * 0.0137) * period;
}

void fragment() {
	vec2 cell = floor(spot);
	float head = floor(mix(-reach, reach, mod(TIME + delay, period) / sweep));
	float behind = head - (cell.x + cell.y);
	// The band, a gap of one pixel and a thin line.
	bool is_lit = behind >= 0.0 && behind < width || behind == width + 1.0;
	COLOR = vec4(color, is_lit ? texture(TEXTURE, UV).a * strength : 0.0);
}
