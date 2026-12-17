shader_type canvas_item;
// Full-screen "scary aura": drains colour, red-black vignette, film grain.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float intensity : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 s = texture(screen_tex, SCREEN_UV);
	float g = dot(s.rgb, vec3(0.3, 0.59, 0.11));
	vec3 col = mix(s.rgb, vec3(g) * vec3(1.0, 0.84, 0.82), intensity * 0.85);
	vec2 d = SCREEN_UV - 0.5;
	float v = smoothstep(0.2, 0.8, length(d * vec2(1.2, 1.0)) * 1.25);
	col = mix(col, vec3(0.1, 0.0, 0.01), v * intensity);
	col *= 1.0 - 0.25 * intensity;
	float n = fract(sin(dot(SCREEN_UV * vec2(12.9898, 78.233) + fract(TIME), vec2(1.0, 1.0))) * 43758.5453);
	col += (n - 0.5) * 0.09 * intensity;
	COLOR = vec4(col, 1.0);
}
