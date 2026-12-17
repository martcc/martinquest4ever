shader_type canvas_item;
// Mary's "something is wrong" effect, used on her sprite and her portraits.
// amount: washes colour out and darkens. jitter: twitching, sliced glitch lines.

uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform float jitter : hint_range(0.0, 1.0) = 0.0;

float hash(float n) {
	return fract(sin(n) * 43758.5453);
}

void vertex() {
	float step_t = floor(TIME * 12.0);
	float j = jitter * jitter;
	// Mostly still, with sudden twitches.
	float twitch = step(0.7, hash(step_t + 3.3));
	VERTEX += vec2(hash(step_t) - 0.5, hash(step_t + 7.1) - 0.5) * 8.0 * j * twitch;
}

void fragment() {
	vec2 uv = UV;
	float step_t = floor(TIME * 12.0);
	float slice = step(0.97 - jitter * 0.15, hash(floor(uv.y * 48.0) + step_t * 1.7));
	uv.x += slice * (hash(step_t + uv.y) - 0.5) * 0.09 * jitter;
	vec4 c = texture(TEXTURE, uv);
	float g = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	c.rgb = mix(c.rgb, vec3(g), amount);
	c.rgb *= 1.0 - amount * 0.35;
	c.r += amount * 0.08 * c.a;
	COLOR = c;
}
