shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
// Street fireworks: firecracker strings, the bamboo cannon and clay-pot fountains. Glow is added, paper and smoke cover.
// VERTEX = throwing velocity, UV = corner -1..1, UV2 = (sideways offset, height share) of where it starts,
// CUSTOM0 = (0 spark, 1 pop flash, 2 paper scrap, 3 smoke; phase 0..1; lifetime; size).
global uniform float night_glow;
uniform float age = 0.0;
uniform float secs = 3.0;      // how long new sparks keep coming; 0 = one single bang
uniform float reach = 0.0;     // length of the firecracker string, which burns from the bottom up
uniform float grav = 2.6;
uniform vec3 aim = vec3(0.0, 1.0, 0.0);   // the cannon's direction
uniform vec3 c0 : source_color = vec3(1.0, 0.75, 0.3);
uniform vec3 c1 : source_color = vec3(1.0, 0.4, 0.1);
varying vec3 tint;
varying vec2 k;
varying float power;
varying flat float what;
float hash11(float p) { p = fract(p * 0.1031); p *= p + 33.33; p *= p + p; return fract(p); }
void vertex() {
	what = CUSTOM0.x;
	k = UV;
	float L = CUSTOM0.z;
	float t, on, turn = 0.0;
	if (secs > 0.0) {
		float cyc = age / L + CUSTOM0.y;
		turn = floor(cyc);
		t = (cyc - turn) * L;
		float born = age - t;
		on = step(0.0, born) * step(born, secs);
		if (what > 1.5 && what < 2.5) {   // paper is thrown once and stays on the ground
			born = CUSTOM0.y * secs;
			t = age - born;
			on = step(0.0, t) * (1.0 - smoothstep(secs + 1.2, secs + 2.4, age));
		}
	} else {
		t = age - CUSTOM0.y * 0.25;
		on = step(0.0, t) * step(t, L);
	}
	float r = hash11(turn * 3.7 + CUSTOM0.y * 71.0);
	vec3 v = VERTEX;
	vec3 o = vec3(UV2.x, 0.0, 0.0);
	if (reach > 0.0) {   // the burning end climbs the string
		float burn = clamp((age - t) / max(secs, 0.01), 0.0, 1.0);
		o = vec3(UV2.x * 0.5, 0.86 - reach * (1.0 - burn) + reach * (1.0 - burn) * UV2.y * 0.35, (r - 0.5) * 0.12);
	}
	float x = clamp(t / L, 0.0, 1.0);
	vec3 q;
	float size = CUSTOM0.w;
	power = on;
	vec2 corner = UV;
	if (what < 0.5) {   // spark: a short streak along its flight
		v *= 0.8 + 0.4 * r;
		q = o + v * t - vec3(0.0, 0.5 * grav * t * t, 0.0);
		vec3 d = (MODELVIEW_MATRIX * vec4(v - vec3(0.0, grav * t, 0.0), 0.0)).xyz;
		vec2 dir = normalize(d.xy + 0.0001);
		float ln = 1.0 + 1.6 * clamp(length(d.xy), 0.0, 1.6);
		corner = dir * UV.y * ln + vec2(-dir.y, dir.x) * UV.x;
		power *= (1.0 - x * x) * (0.65 + 0.5 * hash11(floor(TIME * 22.0) + r * 40.0));
		tint = mix(mix(vec3(1.0, 0.95, 0.8), c0, smoothstep(0.0, 0.25, x)), c1, smoothstep(0.35, 1.0, x)) * 1.8;
		if (q.y < 0.02) { q.y = 0.02; }
	} else if (what < 1.5) {   // the flash of a cracker or of the cannon's mouth
		q = o + v * 0.05;
		size *= 0.55 + 0.9 * x + 0.4 * r;
		power *= (1.0 - x) * (1.0 - x);
		tint = mix(vec3(1.0, 0.94, 0.75), c0, x) * 2.0;
	} else if (what < 2.5) {   // red paper scrap: flutters down and settles
		float drop = 0.5 * grav * 0.55;
		float hang = (v.y * 0.55 + sqrt(v.y * v.y * 0.3 + 4.0 * drop * max(o.y, 0.05))) / (2.0 * drop);
		float tt = min(t, hang);
		q = o + vec3(v.x, 0.0, v.z) * tt * 0.8;
		q.y = max(o.y + v.y * 0.55 * tt - drop * tt * tt, 0.03);
		q.x += sin(tt * 9.0 + r * 9.0) * 0.03;
		float spin = tt * 11.0 + CUSTOM0.y * 60.0;
		corner = vec2(UV.x * cos(spin) - UV.y * 0.6 * sin(spin), (UV.x * sin(spin) + UV.y * 0.6 * cos(spin)) * (t < hang ? abs(cos(tt * 7.0 + r * 5.0)) * 0.7 + 0.3 : 0.6));
		tint = mix(c1, c0, step(0.75, CUSTOM0.y * 7.0 - floor(CUSTOM0.y * 7.0))) * mix(1.0, 0.62, night_glow);
		size *= on;
	} else {   // smoke
		q = o + v * (1.0 - exp(-2.2 * t)) * 0.45 + vec3(0.1, 0.22, -0.05) * t;
		size *= 0.5 + 1.3 * x;
		power *= smoothstep(0.0, 0.12, x) * (1.0 - x) * 0.42;
		tint = mix(vec3(0.85, 0.83, 0.8), vec3(0.52, 0.52, 0.6), night_glow);
		tint = mix(tint, c0, (1.0 - smoothstep(0.0, 0.25, x)) * 0.6);
	}
	vec3 p = (MODELVIEW_MATRIX * vec4(q, 1.0)).xyz;
	p.xy += corner * size * step(0.001, on);
	VERTEX = p;
}
void fragment() {
	float d = length(k);
	float a;
	if (what < 0.5) {
		a = max(0.0, 1.0 - d) * power;
		ALBEDO = tint * a;
		ALPHA = 0.0;
	} else if (what < 1.5) {   // spiky star of light
		float an = atan(k.y, k.x);
		a = max(0.0, 1.0 - d * (1.0 + 0.7 * abs(sin(an * 4.0))));
		ALBEDO = tint * a * power;
		ALPHA = 0.0;
	} else if (what < 2.5) {
		ALBEDO = tint * power;
		ALPHA = power;
	} else {
		a = 1.0 - smoothstep(0.1, 1.0, d);
		a *= power;
		ALBEDO = tint * pow(a, 0.62);   // the tone curve crushes faint light: lift the thin edges
		ALPHA = a;
	}
}
