shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
// One firework shell opening in the sky. The whole flower is a single mesh moved here from `age`:
// VERTEX = the star's direction (length = its share of the radius), UV = (across -1..1, back along the trail 0..1),
// CUSTOM0 = (what it is: 0 star, 1 falling glitter, 2 flash and lit haze; seed; colour pick 0..1; trail share).
uniform float age = 0.0;
uniform float life = 2.4;
uniform float radius = 2.0;
uniform float drag = 2.6;      // how soon the stars stop
uniform float fall = 0.5;      // how heavily they droop
uniform float trail = 0.4;     // seconds of glowing trail
uniform float thick = 0.045;
uniform vec3 c0 : source_color = vec3(1.0, 0.3, 0.1);
uniform vec3 c1 : source_color = vec3(1.0, 0.8, 0.2);
uniform vec3 c2 : source_color = vec3(1.0, 0.7, 0.2);
varying vec3 tint;
varying vec2 k;
varying float power;
varying float round_;
varying flat float what;
float hash11(float p) { p = fract(p * 0.1031); p *= p + 33.33; p *= p + p; return fract(p); }
vec3 path(vec3 v, float a) {
	return v * radius * (1.0 - exp(-drag * a)) - vec3(0.0, fall * a * a / (1.0 + 0.45 * a), 0.0);
}
void vertex() {
	what = CUSTOM0.x;
	round_ = 1.0 - smoothstep(0.1, 0.45, trail);
	float seed = CUSTOM0.y;
	k = UV;
	float x = age / life;
	float tail = smoothstep(0.1, 0.45, trail);   // round beads or long streaks
	vec3 p;
	if (what < 0.5) {   // a burning star and its trail
		float a = max(age - UV.y * trail * CUSTOM0.w, 0.0);
		p = (MODELVIEW_MATRIX * vec4(path(VERTEX, a), 1.0)).xyz;
		vec3 d = (MODELVIEW_MATRIX * vec4(path(VERTEX, a + 0.03) - path(VERTEX, max(a - 0.03, 0.0)), 0.0)).xyz;
		vec2 t = normalize(d.xy + vec2(0.0001, 0.0002));
		float w = thick * (1.0 - UV.y * 0.75 * tail) * mix(1.3, 0.8, x);
		p.xy += vec2(-t.y, t.x) * UV.x * w + t * w * (UV.y < 0.01 ? 1.4 : (UV.y > 0.99 ? -1.4 : 0.0));
		float ends = 1.0 - smoothstep(0.55 + 0.25 * seed, 0.8 + 0.2 * seed, x);
		float flick = mix(1.0, step(0.45, hash11(floor(TIME * 16.0) + seed * 91.0)), smoothstep(0.5, 0.75, x) * 0.8);
		power = ends * flick * mix(1.0, pow(1.0 - UV.y, 1.35), tail);
		vec3 star = CUSTOM0.z < 0.5 ? c0 : c1;
		tint = mix(star, c2, smoothstep(0.2, 0.9, UV.y) * 0.75);
		tint = mix(tint, vec3(1.0, 0.95, 0.85), (1.0 - smoothstep(0.0, 0.13, x)) * 0.7);   // white-hot at first
		tint *= 1.7;
	} else if (what < 1.5) {   // glitter crackling as it drifts down
		float born = 0.22 + 0.3 * seed;
		vec3 q = path(VERTEX, max(age, 0.0)) - vec3(0.0, 0.22 * max(age - born * life, 0.0), 0.0);
		p = (MODELVIEW_MATRIX * vec4(q, 1.0)).xyz;
		float tw = hash11(floor(TIME * 13.0 + seed * 7.0) + seed * 57.0);
		float on = smoothstep(born, born + 0.08, x) * (1.0 - smoothstep(0.78 + seed * 0.12, 1.0, x)) * step(0.42, tw);
		p.xy += UV * thick * 1.9 * on;
		power = on;
		tint = mix(c2, vec3(1.0, 0.96, 0.86), 0.45) * 1.8;
	} else {   // the flash of the bursting charge, and the haze it lights up
		p = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		float hot = 1.0 - smoothstep(0.0, 0.2, age);
		float haze = smoothstep(0.0, 0.12, age) * (1.0 - smoothstep(0.15, 0.85, x));
		p.xy += UV * radius * mix(1.25, 0.75, hot);
		power = hot * 0.9 + haze * 0.2;
		tint = mix(mix(c0, c1, 0.4), vec3(1.0, 0.92, 0.8), hot * 0.7);
	}
	VERTEX = p;
}
void fragment() {
	float a;
	if (what < 0.5) {
		float s = 1.0 - mix(abs(k.x), min(length(vec2(k.x, k.y * 2.0 - 1.0)), 1.0), round_);
		a = s * (2.0 - s) * mix(smoothstep(0.0, 0.07, k.y), 1.0, round_);
	} else if (what < 1.5) {   // four-pointed sparkle
		vec2 q = abs(k);
		a = max(0.0, 1.0 - (q.x + q.y + 7.0 * q.x * q.y));
	} else {
		a = max(0.0, 1.0 - dot(k, k));
		a *= a;
	}
	a = clamp(a * power, 0.0, 1.0);
	// a white-hot core, deep colour at the edges; the stars also cover what is behind them so that the colour stays pure
	ALBEDO = (what < 0.5 ? mix(tint * 0.75, tint + 0.22, a * a) : tint) * a;
	ALPHA = what < 0.5 ? a * 0.75 : (what < 1.5 ? a * 0.5 : 0.0);
}
