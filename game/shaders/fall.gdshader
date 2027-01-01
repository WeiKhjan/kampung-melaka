shader_type spatial;
render_mode blend_mix, cull_disabled, unshaded, depth_draw_never;
// White water. mode 0: falling sheet (UV.x across, UV.y metres down)  1: churning plunge pool  2: foam collar round a boulder  3: bank of cloud
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform int mode = 0;
uniform float splash = 0.0;   // mode 2: so much a rock in the open sea, where a passing wave throws its collar up
#include "shore.gdshaderinc"
global uniform float night_glow;
uniform vec4 aside = vec4(0.0);   // mode 3, the view turned round: the place looked at, and the way from it to the camera, as long as the cloud there is thin
varying vec2 seed;
varying flat float here;
void vertex() {
	seed = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xz;
	here = 1.0 - length(aside.zw) * smoothstep(0.0, 3.5, dot(seed - aside.xy, aside.zw) / max(length(aside.zw), 0.001));
}
void fragment() {
	vec3 dim = mix(vec3(1.0), vec3(0.25, 0.34, 0.48), night_glow);
	if (mode == 0) {
		// Blue marks Bengoh's long drop. Broad currents break up into faster, finer whitewater.
		vec2 flow = UV * (vec2(1.0) + vec2(0.9, 0.8) * COLOR.b);
		float a = texture(noise_tex, vec2(flow.x * 0.42 + COLOR.g, flow.y * 0.07 - TIME * 0.2)).r;
		float b = texture(noise_tex, vec2(flow.x * 0.95 - COLOR.g, flow.y * 0.11 - TIME * 0.33) * (1.0 + 1.25 * COLOR.b)).r;
		float st = a * 0.55 + b * 0.45;
		float e = min(UV.x, 1.0 - UV.x) * 2.0;
		float edge = smoothstep(0.0, 0.3, e - (0.62 - st) * (0.55 + 0.48 * COLOR.b));
		vec3 c = mix(vec3(0.3, 0.62, 0.7), vec3(0.62, 0.87, 0.9), smoothstep(0.4, 0.56, st));
		c = mix(c, vec3(1.0), smoothstep(0.55, 0.66, st + COLOR.r * COLOR.r * 0.24));
		ALBEDO = c * dim;
		ALPHA = edge * clamp(0.72 + COLOR.r * 0.3 + st * 0.2, 0.0, 0.97) * COLOR.a;
	} else if (mode == 3) {
		vec2 q = UV * 2.0 - 1.0;
		float a = texture(noise_tex, vec2(UV.x * 0.35 + seed.x * 0.17 + TIME * 0.006, UV.y * 0.16 + seed.y * 0.1)).r;
		float b = texture(noise_tex, vec2(UV.x * 0.8 - TIME * 0.004, UV.y * 0.35 + seed.x * 0.3)).r;
		float body = 1.0 - length(q * vec2(1.0, 1.15));
		ALBEDO = mix(vec3(0.8, 0.86, 0.92), vec3(1.0), smoothstep(0.75, 0.2, UV.y)) * dim;
		ALPHA = smoothstep(0.0, 0.75, body + (a * 0.65 + b * 0.35 - 0.5) * 1.1) * 0.72 * here;
	} else {
		vec2 q = UV * 2.0 - 1.0;
		float r = length(q);
		float n = texture(noise_tex, q * 0.16 + seed * 0.13 + vec2(TIME * 0.02, -TIME * 0.03)).r;
		float al;
		if (mode == 1) {
			float w = fract(r * 1.6 - TIME * 0.3 + n * 0.8);
			al = smoothstep(1.0, 0.3, r + (n - 0.5) * 0.5) * mix(1.0, smoothstep(0.0, 0.25, w) * smoothstep(1.0, 0.6, w), smoothstep(0.25, 0.6, r));
		} else {
			float u = fract(wave_clock(seed, TIME, 1.0));   // (the rocks stand a tile or two out: the wave is there at about a third of its time)
			float hit = splash * waves * smoothstep(0.14, 0.3, u) * smoothstep(0.66, 0.34, u);
			float o = 0.62 + 0.05 * sin(TIME * 1.1 + seed.x * 3.0) + (n - 0.5) * 0.7 + q.y * 0.08 + 0.13 * hit;
			// torn lace that thins out into the water, not a white plate under the rock
			float cell = texture(noise_tex, q * 0.34 - seed * 0.21 + vec2(-TIME * 0.011, TIME * 0.016)).g;
			float lace = smoothstep(0.42, 0.06, cell);
			al = smoothstep(o + 0.1, o - 0.34, r) * (0.2 + 0.75 * lace + 0.3 * hit) * (0.75 + 0.25 * smoothstep(0.35, 0.55, n));
		}
		ALBEDO = vec3(0.95, 1.0, 1.0) * dim;
		ALPHA = clamp(al, 0.0, 0.95);
	}
}
