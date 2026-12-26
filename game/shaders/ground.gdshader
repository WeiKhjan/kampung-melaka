shader_type spatial;
render_mode cull_back, diffuse_burley;
varying vec3 wp;
float hash21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1, 0)), f.x), mix(hash21(i + vec2(0, 1)), hash21(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	// COLOR.a: 1 = soil strata on the diorama's cut sides, 0 = ground surface
	vec3 c = COLOR.rgb;
	float side = COLOR.a < 0.5 ? 1.0 : 0.0;
	float big = vnoise(wp.xz * 0.45);
	float mid = vnoise(wp.xz * 3.1);
	float fine = hash21(floor(wp.xz * 42.0));
	float blades = vnoise(vec2(wp.x * 30.0 + wp.z * 11.0, wp.z * 9.0));
	float d = 0.86 + big * 0.14 + mid * 0.12 + fine * 0.07 + blades * 0.06;
	if (side > 0.5) {
		float band = vnoise(vec2(wp.y * 7.0 + vnoise(vec2(wp.x + wp.z, 0.0) * 2.0) * 1.2, 1.0));
		float st = vnoise(vec2((wp.x + wp.z) * 6.0, wp.y * 14.0));
		d = 0.7 + band * 0.4 + st * 0.15;
	}
	ALBEDO = c * d;
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
