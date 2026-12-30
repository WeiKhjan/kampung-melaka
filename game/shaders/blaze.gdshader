shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, world_vertex_coords, fog_disabled;
// A small open fire in one draw (scripts/joss_fire.gd): tongues of flame that lick, part and tear off, sparks that whirl
// up in the draught, and scraps of burnt paper that rise turning, lose their glow and sail away. Every vertex sits at the
// foot of its piece; UV is the corner, UV2 = (its number 0..1, 0 flame / 1 spark / 2 scrap / 3 the round of light
// it lays on the ground by night), COLOR.rg = half its size.
global uniform float wind_power;
global uniform float night_glow;
uniform float heat = 1.0;      // 0 out .. 1 burning well
uniform float flare = 0.0;     // more for a moment: a sheet has caught, a stick has stirred it
uniform float loose = 1.0;     // how much flies up from it (0: nothing, for a lamp or under a roof)
varying float kind;
varying float seed;
varying float age;
varying float look;
float hash11(float p) { p = fract(p * 0.1031); p *= p + 33.33; p *= p + p; return fract(p); }
float hash21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1, 0)), f.x), mix(hash21(i + vec2(0, 1)), hash21(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	kind = UV2.y;
	seed = UV2.x;
	float scale = length(MODEL_MATRIX[0].xyz);
	vec3 p = VERTEX;
	vec2 half_size = COLOR.rg * scale;
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 cam_up = INV_VIEW_MATRIX[1].xyz;
	float s = seed * 41.0;
	if (kind < 0.5) {
		float jump = 0.72 + 0.5 * vnoise(vec2(TIME * 2.7 + s, s));
		float tall = half_size.y * 2.0 * heat * jump * (1.0 + flare * 0.35);
		float wide = half_size.x * 0.88 * (0.55 + 0.45 * heat) * (1.0 + flare * 0.25);
		vec3 up = normalize(mix(vec3(0.0, 1.0, 0.0), cam_up, 0.3));
		vec3 lean = vec3(0.5 + 0.5 * wind_power, 0.0, -0.3) * 0.16 + vec3(sin(TIME * 3.1 + s), 0.0, cos(TIME * 2.6 + s * 1.7)) * 0.1;
		p += right * (UV.x * 2.0 - 1.0) * wide + (up + lean * UV.y) * UV.y * tall;
		look = heat > 0.03 ? 1.0 : 0.0;
		age = 0.0;
		if (look == 0.0) p = VERTEX;
	} else if (kind > 2.5) {
		p += vec3(UV.x * 2.0 - 1.0, 0.0, UV.y * 2.0 - 1.0) * half_size.x;
		look = night_glow * heat * (0.86 + 0.14 * vnoise(vec2(TIME * 2.7 + s, s)));
		if (look < 0.01) p = VERTEX;
	} else {
		bool spark = kind < 1.5;
		float rate = spark ? 0.62 + 0.3 * hash11(s) : 0.17 + 0.07 * hash11(s);
		float run = TIME * rate + seed * 7.0;
		age = fract(run);
		float turn = floor(run) + s;
		float some = step(hash11(turn * 1.7), (spark ? 0.45 : 0.62) * heat * loose + flare * 0.6 * loose);
		float a = hash11(turn) * 6.28 + age * (spark ? 5.0 : 7.0);
		float r = (spark ? 0.05 + 0.1 * age : 0.04 + 0.16 * age) * scale;
		float rise = spark ? age * (0.5 + 0.35 * hash11(turn + 3.0)) : (1.0 - pow(1.0 - age, 1.8)) * (0.85 + 0.5 * hash11(turn + 3.0)) - smoothstep(0.62, 1.0, age) * 0.22;
		p += vec3(cos(a) * r, (0.08 + rise) * scale, sin(a) * r) + vec3(1.0, 0.0, -0.5) * age * age * (0.12 + 0.45 * wind_power) * (spark ? 0.5 : 1.0) * scale;
		float w = TIME * (4.0 + 3.0 * hash11(turn + 5.0)) + turn;
		vec2 c = UV * 2.0 - 1.0;
		vec2 k = vec2(c.x * cos(w) - c.y * sin(w), c.x * sin(w) + c.y * cos(w));
		k.y *= spark ? 1.0 : 0.35 + 0.65 * abs(sin(w * 0.9 + 1.0));   // tumbling
		p += (right * k.x * half_size.x + cam_up * k.y * half_size.y) * some * (spark ? 1.0 - age * 0.6 : smoothstep(0.0, 0.08, age));
		look = some * (1.0 - smoothstep(0.75, 1.0, age));
	}
	VERTEX = p;
}
void fragment() {
	vec2 q = vec2(UV.x * 2.0 - 1.0, UV.y);
	float s = seed * 37.0;
	if (kind < 0.5) {
		float n = vnoise(vec2(q.x * 1.3 + s, q.y * 2.0 - TIME * 2.3));
		float n2 = vnoise(vec2(q.x * 3.2 - s, q.y * 4.6 - TIME * 4.4));
		// Let the fast eddies peel from the slower column near the tip.
		q.x += ((n - 0.5) * 1.25 + (n2 - 0.5) * q.y * 0.72) * q.y;
		float body = pow(max(1.0 - q.y, 0.0), 0.8) * (0.5 + 0.5 * smoothstep(0.0, 0.2, q.y)) * 0.92;
		float d = body - abs(q.x) + (n2 - 0.5) * 0.8 * smoothstep(0.05, 0.6, q.y);
		float a = smoothstep(0.0, 0.22, d);
		vec3 c = mix(vec3(1.0, 0.2, 0.03), vec3(1.0, 0.56, 0.09), smoothstep(0.08, 0.42, d));
		c = mix(c, vec3(1.0, 0.91, 0.58), smoothstep(0.35, 0.74, d + (n - 0.5) * 0.21) * (1.0 - smoothstep(0.16, 0.64, q.y)));
		ALBEDO = c * mix(1.35, 1.75, night_glow);
		ALPHA = a * look * (0.86 - 0.4 * q.y) * smoothstep(0.0, 0.05, UV.y);
	} else if (kind > 2.5) {
		float r = 1.0 - min(length(UV * 2.0 - 1.0), 1.0);
		ALBEDO = vec3(1.0, 0.6, 0.24);
		ALPHA = r * r * look * 0.5;
	} else {
		float r = length(UV * 2.0 - 1.0);
		if (kind < 1.5) {
			ALBEDO = mix(vec3(1.0, 0.78, 0.35), vec3(1.0, 0.28, 0.05), age) * 1.9;
			ALPHA = (1.0 - smoothstep(0.35, 1.0, r)) * look;
		} else {   // a scrap: torn edge, black, its rim alight while it is young
			float edge = 0.72 + 0.4 * (vnoise(UV * 5.0 + s) - 0.5);
			float glow = (1.0 - smoothstep(0.12, 0.5, age)) * smoothstep(edge - 0.4, edge, r) * (0.6 + 0.4 * sin(TIME * 13.0 + s));
			vec3 lit = mix(vec3(0.17, 0.155, 0.15), vec3(0.07, 0.068, 0.075), night_glow);
			ALBEDO = lit + vec3(1.7, 0.5, 0.08) * glow;
			ALPHA = (1.0 - smoothstep(edge - 0.06, edge, r)) * look * 0.95;
		}
	}
}
