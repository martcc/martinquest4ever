shader_type canvas_item;
// A frozen frame breaking up like a disc that can't be read: rows tear sideways,
// blocks get smeared and stuck, colours split and the picture flickers.
uniform sampler2D frame : filter_nearest;
uniform float amount = 0.0;   // 0 = clean freeze, 1 = wrecked
uniform float seed = 0.0;     // changes every few frames so the corruption jumps, not slides

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7)) + seed * 17.13) * 43758.5453); }

void fragment() {
	vec2 uv = UV;
	// horizontal tearing in bands
	float band = floor(uv.y * mix(6.0, 40.0, hash(vec2(seed, 1.0))));
	float h = hash(vec2(band, 3.0));
	if (h < amount * 0.6) uv.x += (hash(vec2(band, 7.0)) - 0.5) * 0.25 * amount;
	// macroblocks stuck on a wrong part of the picture
	vec2 blk = floor(uv * vec2(24.0, 14.0));
	if (hash(blk) < amount * 0.25) uv = (floor(uv * vec2(24.0, 14.0)) + vec2(hash(blk + 1.0), hash(blk + 2.0))) / vec2(24.0, 14.0);
	// vertical smear: some columns repeat one row
	if (hash(vec2(floor(uv.x * 60.0), 9.0)) < amount * 0.15) uv.y = floor(uv.y * 8.0) / 8.0;
	uv = fract(uv);
	float split = 0.012 * amount;
	vec3 c;
	c.r = texture(frame, uv + vec2(split, 0.0)).r;
	c.g = texture(frame, uv).g;
	c.b = texture(frame, uv - vec2(split, 0.0)).b;
	// green/magenta block corruption like a bad MPEG stream
	if (hash(blk + 5.0) < amount * 0.08) c = mix(c, vec3(0.1, 0.9, 0.2), 0.7);
	if (hash(blk + 6.0) < amount * 0.05) c = mix(c, vec3(0.9, 0.1, 0.8), 0.7);
	// brightness stutter
	c *= 1.0 - amount * 0.35 * step(0.7, hash(vec2(seed, 4.0)));
	COLOR = vec4(c, 1.0);
}
