shader_type canvas_item;
// The classic blue menu window (scripts/ui/blue.gd), drawn at 2x pixels: a rounded bevelled
// frame, a dithered blue gradient and a hard drop shadow 4px down and right. The node is 4px
// bigger than the window itself to fit the shadow. kind: 0 window, 1 tab, 2 selection bar,
// 3 inset (a dark sunken box).

uniform vec2 size = vec2(100.0, 100.0);   // the node's size in screen pixels (shadow included)
uniform int kind = 0;
uniform float alpha = 1.0;

float bayer(ivec2 p) {
	int i = (p.y & 3) * 4 + (p.x & 3);
	int b[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return float(b[i]) / 16.0;
}

vec3 hex(int h) {
	return vec3(float((h >> 16) & 255), float((h >> 8) & 255), float(h & 255)) / 255.0;
}

// Ring distance of a cell (negative = outside the rounded window).
float ring_d(ivec2 c, ivec2 wh, int rad) {
	int ex = min(c.x, wh.x - 1 - c.x);
	int ey = min(c.y, wh.y - 1 - c.y);
	if (ex < 0 || ey < 0) return -1.0;
	float d = float(min(ex, ey));
	if (rad > 0 && ex < rad && ey < rad) {
		vec2 v = vec2(float(rad - ex) - 0.5, float(rad - ey) - 0.5);
		d = min(d, floor(float(rad) - length(v) + 0.35));
	}
	return d;
}

void fragment() {
	ivec2 c = ivec2(floor(UV * size / 2.0));
	bool shadowed = kind < 2;
	ivec2 wh = ivec2(floor((size - (shadowed ? 4.0 : 0.0)) / 2.0));
	int rad = kind == 0 ? 5 : (kind == 1 ? 4 : (kind == 2 ? 3 : 2));
	float d = ring_d(c, wh, rad);
	if (d < 0.0) {
		if (shadowed && ring_d(c - ivec2(2), wh, rad) >= 0.0)
			COLOR = vec4(0.0, 0.0, 0.0, 0.5 * alpha);
		else
			COLOR = vec4(0.0);
	} else {
		int ex = min(c.x, wh.x - 1 - c.x);
		int ey = min(c.y, wh.y - 1 - c.y);
		bool lit = (c.y == ey && ey <= ex) || (c.x == ex && ex <= ey);
		int nr = kind == 0 ? 5 : (kind == 1 ? 4 : (kind == 2 ? 0 : 2));
		int id = int(d);
		vec3 col;
		float a = 1.0;
		if (id < nr) {
			if (kind == 3) {
				col = id == 0 ? (lit ? hex(0x000000) : hex(0x9aa0c0)) : hex(0x10101c);
			} else if (id == 0) {
				col = hex(0x05050c);
			} else if (id == 1) {
				col = lit ? hex(0xf4f6ff) : hex(0x8a8fa6);
			} else if (id == 2) {
				col = lit ? hex(0xc9cddd) : hex(0x6a6f88);
			} else if (id == 3) {
				col = lit ? hex(0x7d829a) : hex(0x484c64);
			} else {
				col = hex(0x0a0a22);
			}
		} else {
			vec2 f2 = vec2(c) / max(vec2(wh - 1), vec2(1.0));
			float f = f2.y * 0.75 + f2.x * 0.3;
			vec3 ca = vec3(48.0, 72.0, 200.0) / 255.0;
			vec3 cb = vec3(6.0, 8.0, 58.0) / 255.0;
			if (kind == 3) {
				ca = vec3(0.02, 0.02, 0.09);
				cb = mix(ca, vec3(1.0), 0.07);
			} else if (kind == 2) {
				ca = vec3(96.0, 130.0, 255.0) / 255.0;
				cb = ca * 0.55;
				a = 0.75 * (1.0 - f2.x);
			}
			float q = clamp(floor(f * 14.0 + bayer(c)) / 14.0, 0.0, 1.0);
			col = mix(ca, cb, q);
		}
		COLOR = vec4(col, a * alpha);
	}
}
