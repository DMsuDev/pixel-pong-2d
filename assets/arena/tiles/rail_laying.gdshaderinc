// The second rail comes and goes piece by piece. In each pair, x is the left player and y the right one.

/// How much of the rail is there.
uniform vec2 laid = vec2(1.0);
/// At 1 it falls apart from the place that was hit, instead of from the ends.
uniform vec2 torn = vec2(0.0);
/// Height where it starts.
uniform vec2 middle = vec2(290.0);

const float PIECE = 10.0;
const float LONGEST = 400.0;

bool is_laid(vec2 at) {
	bool is_left = at.x < 480.0;
	float share = is_left ? laid.x : laid.y;
	float piece = floor(at.y / PIECE);
	float ragged = fract(sin(piece * 12.9898 + (is_left ? 0.0 : 7.0)) * 43758.5453);
	float far = clamp(abs(at.y - (is_left ? middle.x : middle.y)) / LONGEST, 0.0, 1.0) * 0.8 + ragged * 0.19;
	return share > ((is_left ? torn.x : torn.y) > 0.5 ? 0.99 - far : far);
}
