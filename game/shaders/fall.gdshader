shader_type spatial;
render_mode blend_mix, cull_disabled, unshaded, depth_draw_never;
float hash21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1, 0)), f.x), mix(hash21(i + vec2(0, 1)), hash21(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 uv = UV;
	float s = vnoise(vec2(uv.x * 22.0, uv.y * 2.5 + TIME * 2.6));
	float s2 = vnoise(vec2(uv.x * 9.0, uv.y * 1.2 + TIME * 1.7));
	float edge = smoothstep(0.0, 0.18, uv.x) * smoothstep(1.0, 0.82, uv.x);
	float a = (0.45 + s * 0.4 + s2 * 0.25) * edge;
	ALBEDO = mix(vec3(0.62, 0.84, 0.9), vec3(1.0), s * 0.7 + s2 * 0.3) * COLOR.rgb;
	ALPHA = clamp(a, 0.0, 0.95);
}
