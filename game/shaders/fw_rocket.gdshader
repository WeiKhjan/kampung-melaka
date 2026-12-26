shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
// A rocket climbing on a spark trail. UV = (across, back along the streak), CUSTOM0 = (0 streak / 1 spark, when born 0..1, seed, -).
uniform float age = 0.0;
uniform float dur = 1.0;       // seconds to the top
uniform float height = 5.0;
uniform float wobble = 0.12;
uniform vec3 c0 : source_color = vec3(1.0, 0.75, 0.35);
varying float power;
varying vec2 k;
varying vec3 tint;
varying flat float what;
float hash11(float p) { p = fract(p * 0.1031); p *= p + 33.33; p *= p + p; return fract(p); }
vec3 path(float u) {
	u = clamp(u, 0.0, 1.0);
	float e = 1.0 - (1.0 - u) * (1.0 - u);
	return vec3(sin(u * 5.0) * wobble * u, e * height, cos(u * 4.0) * wobble * u);
}
void vertex() {
	k = UV;
	what = CUSTOM0.x;
	vec3 q;
	float w;
	if (CUSTOM0.x < 0.5) {   // glowing head and tail
		float u = age / dur - UV.y * 0.3;
		q = path(u);
		w = 0.05 * (1.0 - UV.y * 0.8);
		power = (1.0 - UV.y) * (1.0 - step(dur, age));
		tint = mix(vec3(1.0, 0.95, 0.8), c0, UV.y) * 1.8;
		vec3 p = (MODELVIEW_MATRIX * vec4(q, 1.0)).xyz;
		p.xy += vec2(UV.x * w, UV.y < 0.01 ? w : 0.0);
		VERTEX = p;
	} else {   // sparks shed on the way
		float t = age - CUSTOM0.y * dur;
		float s = CUSTOM0.z;
		float on = step(0.0, t) * (1.0 - smoothstep(0.25, 0.4 + 0.3 * s, t));
		q = path(CUSTOM0.y) + vec3(cos(s * 40.0), 0.0, sin(s * 40.0)) * 0.24 * t - vec3(0.0, 0.5 * t + 1.1 * t * t, 0.0);
		vec3 p = (MODELVIEW_MATRIX * vec4(q, 1.0)).xyz;
		p.xy += UV * 0.05 * on * (0.6 + 0.6 * hash11(floor(TIME * 20.0) + s * 31.0));
		VERTEX = p;
		power = on;
		tint = mix(c0, vec3(1.0, 0.85, 0.5), s) * 1.6;
	}
}
void fragment() {
	float a = what < 0.5 ? 1.0 - abs(k.x) : max(0.0, 1.0 - length(k));
	ALBEDO = tint;
	ALPHA = clamp(a * power, 0.0, 1.0);
}
