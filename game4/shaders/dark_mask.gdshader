shader_type canvas_item;
// The darkness drawn in front of a pitch-black room (nurse_dark.png): firelight punches soft holes in it.
// level.gd sets the lights (world px) each frame; "flash" fades the whole thing (an explosion lighting
// the room for a moment). The circle is lit as normal, fading to dark only near its rim; the fade is snapped to the room's 4 px
// pixels and finely banded, so it stays pixel art.

uniform vec4 lights[6];     // xy = world position, z = radius (0 = off)
uniform float flash = 0.0;
// reveal: the other way round, for a torchlit layer (bg_west_hall_lit.png) shown only inside the light
uniform bool reveal = false;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 p = floor(world / 4.0) * 4.0 + 2.0;
	float k = 1.0;
	for (int i = 0; i < 6; i++) {
		if (lights[i].z > 0.0) {
			float d = distance(p, lights[i].xy) / lights[i].z;
			k = min(k, smoothstep(0.72, 1.0, d));   // normal light over most of the circle, a soft edge (Martin)
		}
	}
	k = floor(k * 12.0 + 0.5) / 12.0;
	c.a *= reveal ? max(1.0 - k, flash) : k * (1.0 - flash);
	COLOR = c;
}
