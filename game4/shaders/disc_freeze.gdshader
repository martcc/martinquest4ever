shader_type canvas_item;
// A frozen frame like a DVD that stopped reading: the picture holds still, and from a third of
// the way across the right-hand part has slipped up a little, so the image doesn't line up.
uniform sampler2D frame : filter_nearest, repeat_disable;
uniform float split_x = 0.333;
uniform float shift = 0.0;   // how far the right part has moved up (fraction of the screen height)

void fragment() {
	vec2 uv = UV;
	if (uv.x > split_x) {
		uv.y = min(uv.y + shift, 0.999);   // the bottom edge smears its last row, as a stuck decoder does
	}
	COLOR = vec4(texture(frame, uv).rgb, 1.0);
}
