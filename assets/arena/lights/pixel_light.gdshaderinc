// Light of the whole game, in flat steps like the rest of the pixel art. Every shader that a lamp can reach includes it.

/// Flat steps between the dark and the center of a light.
uniform float light_steps : hint_range(2.0, 12.0, 1.0) = 6.0;
/// How much a lamp moves a material up its own ramp of tones. At 1 it only shows the drawn color.
uniform float light_lift : hint_range(0.4, 1.0, 0.01) = 0.62;
/// How much of the blue of the night a warm lamp takes away. Without it the fire looks pink.
uniform float light_purity : hint_range(0.0, 1.0, 0.01) = 0.7;

void light() {
	float peak = max(max(LIGHT_COLOR.r, LIGHT_COLOR.g), max(LIGHT_COLOR.b, 0.001));
	float power = peak * LIGHT_ENERGY * max(dot(NORMAL, LIGHT_DIRECTION), 0.0);
	float level = min(floor(power * light_steps + 0.5), light_steps) / light_steps;
	vec3 hue = mix(LIGHT_COLOR.rgb / peak, vec3(1.0), -light_purity);
	// Never over the lifted color of the material, so nothing gets burnt.
	LIGHT = vec4(pow(COLOR.rgb, vec3(light_lift)) * hue * level, LIGHT_COLOR.a);
}
