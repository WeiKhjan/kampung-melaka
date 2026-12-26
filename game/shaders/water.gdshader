shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_never, diffuse_burley, specular_schlick_ggx;
uniform vec3 deep : source_color = vec3(0.07, 0.3, 0.36);
uniform vec3 shallow : source_color = vec3(0.3, 0.62, 0.58);
global uniform float night_glow;
varying vec3 wp;
float hash21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1, 0)), f.x), mix(hash21(i + vec2(0, 1)), hash21(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(TIME * 1.1 + wp.x * 0.8 + wp.z * 0.6) * 0.012 * COLOR.r;
}
void fragment() {
	float dep = COLOR.r;            // 0 at the shore, 1 in deep water
	float flow = COLOR.g;           // 1 = river (flows), 0 = sea
	vec2 p = wp.xz;
	vec2 q = p + vec2(0.0, -TIME * 0.35 * flow);
	float n1 = vnoise(q * 2.3 + vec2(TIME * 0.12, 0.0));
	float n2 = vnoise(q * 5.1 - vec2(0.0, TIME * 0.2));
	float e = 0.08;
	float dx = vnoise((q + vec2(e, 0.0)) * 2.3 + vec2(TIME * 0.12, 0.0)) - n1 + (vnoise((q + vec2(e, 0.0)) * 5.1 - vec2(0.0, TIME * 0.2)) - n2) * 0.6;
	float dz = vnoise((q + vec2(0.0, e)) * 2.3 + vec2(TIME * 0.12, 0.0)) - n1 + (vnoise((q + vec2(0.0, e)) * 5.1 - vec2(0.0, TIME * 0.2)) - n2) * 0.6;
	vec3 nw = normalize(vec3(-dx * 2.2, 1.0, -dz * 2.2));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	vec3 c = mix(shallow, deep, smoothstep(0.0, 0.9, dep));
	c *= 0.9 + n1 * 0.2;
	// sparkle streaks and shore foam
	float sp = smoothstep(0.78, 0.9, n2 * 0.6 + n1 * 0.5);
	float foam = smoothstep(0.2, 0.02, dep + (n2 - 0.5) * 0.12 + sin(TIME * 1.4 + p.x * 3.0 + p.y * 2.0) * 0.02);
	c = mix(c, vec3(0.95, 1.0, 1.0), clamp(foam * 0.75 + sp * 0.25, 0.0, 1.0) * (1.0 - night_glow * 0.5));
	ALBEDO = c;
	ALPHA = mix(0.5, 0.9, smoothstep(0.0, 0.6, dep)) + foam * 0.3;
	ROUGHNESS = 0.06;
	SPECULAR = 0.7;
	METALLIC = 0.1;
}
