shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, world_vertex_coords, fog_disabled;
// Every open flame of the game, any number of them in one draw (scripts/flames.gd): tongues that lick, lean and tear off, white-yellow at
// the wick, orange, a thin red tip, a little blue at the root of the small ones; sparks that whirl up in the draught, and scraps of
// burnt paper that rise turning, lose their glow and sail away. Every vertex sits at the foot of its piece; UV is the corner, UV2 = (its
// number 0..1, 0 flame / 1 spark / 2 scrap / 3 the round of light it lays on the ground by night), COLOR.rg = half its size
// (as a root: Flames.size), COLOR.b = how far it trails behind whoever carries it, or how high a spark goes, COLOR.a = 0: a
// lamp, which burns on when the hearth of its house is out.
global uniform float wind_power;
global uniform float night_glow;
uniform float heat = 1.0;      // 0 out .. 1 burning well
uniform float flare = 0.0;     // more for a moment: a sheet has caught, a stick has stirred it
uniform float thin = 0.0;      // how much the rain beats it down: narrower, redder tongues
uniform float wild = 0.0;      // a house on fire: as strong by day as by night, and more red in it
uniform float loose = 1.0;     // how much flies up from it (0: nothing, for a lamp or under a roof)
#ifdef SEE_HOLE
global uniform vec3 see_dir;
uniform float see_fade[64];    // it hangs on a part of a building that steps aside (as in diorama_inc.gdshaderinc)
#endif
varying float kind;
varying float seed;
varying float age;
varying float look;
varying float small;    // 1 the flame of a candle .. 0 that of a fire
varying float far;      // 1 where it is but a few points of the picture: a soft glow
float hash11(float p) { p = fract(p * 0.1031); p *= p + 33.33; p *= p + p; return fract(p); }
float hash21(vec2 p) { p = fract(mod(p, 64.0) * vec2(0.1234, 0.4562)); p += dot(p, p + 45.32); return fract(p.x * p.y); }   // (after an hour as fine as at first)
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1, 0)), f.x), mix(hash21(i + vec2(0, 1)), hash21(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	kind = UV2.y;
	float scale = length(MODEL_MATRIX[0].xyz);
	float burn = COLOR.a < 0.5 ? 1.0 : heat;
	vec3 p = VERTEX;
	vec2 half_size = COLOR.rg * COLOR.rg * vec2(scale, length(MODEL_MATRIX[1].xyz));   // (the anims stretch some)
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 cam_up = INV_VIEW_MATRIX[1].xyz;
	seed = fract(UV2.x + dot(floor(p.xz * 0.5), vec2(0.381, 0.227)));   // (the same lamp here and there is not in step)
	float s = seed * 41.0;
	small = 0.0;
	far = 0.0;
	age = 0.0;
	if (kind < 0.5) {
		small = 1.0 - smoothstep(0.035, 0.075, COLOR.g * COLOR.g);
		seed = UV2.x;
		float on = seed * 41.0 + dot(p.xz, vec2(1.3, 1.9));   // (smooth: it may be carried)
		float jump = mix(0.72, 0.86, small) + mix(0.5, 0.24, small) * vnoise(vec2(TIME * mix(2.2, 1.3, small) + on, seed * 41.0));
		float tall = half_size.y * 2.0 * burn * jump * (1.0 + flare * 0.35);
		float wide = half_size.x * (0.88 - 0.34 * thin) * (0.55 + 0.45 * burn) * smoothstep(0.0, 0.3, burn) * (1.0 + flare * 0.25);
		// so few points of the picture that a tongue would only glitter: it folds into a glow of the same strength
		float w = max((PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0)).w, 0.001);
		float points = half_size.y * 2.0 * PROJECTION_MATRIX[1][1] / w * 0.5 * VIEWPORT_SIZE.y;
		far = 1.0 - smoothstep(3.5, 9.0, abs(points));
		wide = mix(wide, tall * 0.62, far);
		vec3 up = normalize(mix(vec3(0.0, 1.0, 0.0), cam_up, 0.3));
		vec3 lean = vec3(0.5 + 0.5 * wind_power, 0.0, -0.3) * mix(0.16, 0.1, small) + vec3(sin(TIME * 1.9 + on), 0.0, cos(TIME * 1.6 + on * 1.7)) * mix(0.1, 0.05, small);
		lean += normalize(-MODEL_MATRIX[2].xyz * vec3(1.0, 0.0, 1.0) + vec3(0.0001, 0.0, 0.0)) * COLOR.b * (0.85 + 0.15 * sin(TIME * 2.3 + on));
		p += right * (UV.x * 2.0 - 1.0) * wide + (up + lean * UV.y * (1.0 - far)) * (UV.y - 0.16 * far) * tall;
		look = burn > 0.03 ? 1.0 : 0.0;
		if (look == 0.0) p = VERTEX;
	} else if (kind > 2.5) {
		p += vec3(UV.x * 2.0 - 1.0, 0.0, UV.y * 2.0 - 1.0) * half_size.x;
		look = night_glow * burn * (0.88 + 0.12 * vnoise(vec2(TIME * 1.1 + s, s)));   // (it breathes)
		if (look < 0.01) p = VERTEX;
	} else {
		bool spark = kind < 1.5;
		float rate = spark ? 0.62 + 0.3 * hash11(s) : 0.17 + 0.07 * hash11(s);
		float run = TIME * rate + seed * 7.0;
		age = fract(run);
		float turn = floor(run) + s;
		float some = step(hash11(turn * 1.7), (spark ? 0.45 : 0.62) * burn * loose + flare * 0.6 * loose);
		float a = hash11(turn) * 6.28 + age * (spark ? 5.0 : 7.0);
		float reach = scale * (COLOR.b > 0.0 ? COLOR.b : 1.0);
		float r = (spark ? 0.05 + 0.1 * age : 0.04 + 0.16 * age) * reach;
		float rise = spark ? age * (0.5 + 0.35 * hash11(turn + 3.0)) : (1.0 - pow(1.0 - age, 1.8)) * (0.85 + 0.5 * hash11(turn + 3.0)) - smoothstep(0.62, 1.0, age) * 0.22;
		p += vec3(cos(a) * r, (0.08 + rise) * reach, sin(a) * r) + vec3(1.0, 0.0, -0.5) * age * age * (0.12 + 0.45 * wind_power) * (spark ? 0.5 : 1.0) * reach;
		float w = TIME * (4.0 + 3.0 * hash11(turn + 5.0)) + turn;
		vec2 c = UV * 2.0 - 1.0;
		vec2 k = vec2(c.x * cos(w) - c.y * sin(w), c.x * sin(w) + c.y * cos(w));
		k.y *= spark ? 1.0 : 0.35 + 0.65 * abs(sin(w * 0.9 + 1.0));   // tumbling
		p += (right * k.x * half_size.x + cam_up * k.y * half_size.y) * some * (spark ? 1.0 - age * 0.6 : smoothstep(0.0, 0.08, age));
		look = some * (1.0 - smoothstep(0.75, 1.0, age));
	}
#ifdef SEE_HOLE
	if (PROJECTION_MATRIX[3][3] > 0.5 && dot(INV_VIEW_MATRIX[2].xyz, see_dir) > 0.9995) look *= 1.0 - see_fade[int(CUSTOM0.r * 255.0 + 0.5)];
#endif
	VERTEX = p;
}
void fragment() {
	vec2 q = vec2(UV.x * 2.0 - 1.0, UV.y);
	float s = seed * 37.0;
	if (kind < 0.5) {
		float n = vnoise(vec2(q.x * 1.3 + s, q.y * 2.0 - TIME * 1.9));
		float n2 = vnoise(vec2(q.x * 3.2 - s + 20.0, q.y * 4.6 - TIME * 3.5));
		// Let the fast eddies peel from the slower column near the tip. The flame of a wick stands stiller.
		q.x += ((n - 0.5) * mix(1.25, 0.7, small) + (n2 - 0.5) * q.y * mix(0.72, 0.22, small)) * q.y;
		float belly = mix(smoothstep(0.0, 0.2, q.y), smoothstep(-0.06, 0.3, q.y), small);
		belly = mix(belly, 1.0, wild);   // (it comes out of the thatch all along, not from a wick)
		float body = pow(max(1.0 - q.y, 0.0), mix(0.8, 0.92, small)) * (0.5 + 0.5 * belly) * mix(0.92, 0.88, small);
		float d = body - abs(q.x) + (n2 - 0.5) * mix(0.8, 0.18, small) * smoothstep(0.05, 0.6, q.y);
		float a = smoothstep(0.0, mix(0.22, 0.3, small), d);
		vec3 c = mix(vec3(1.0, 0.17, 0.02), vec3(1.0, 0.54, 0.09), smoothstep(0.06, 0.4, d + 0.12 * (1.0 - q.y)));
		c = mix(c, vec3(1.0, 0.9, 0.56), smoothstep(0.3, 0.7, d + (n - 0.5) * 0.21) * (1.0 - smoothstep(mix(0.16, 0.3, small), mix(0.64, 0.9, small), q.y)));
		c = mix(c, vec3(1.0, 0.2, 0.03), 0.6 * smoothstep(0.62, 0.95, q.y));   // the tip
		float blue = small * (1.0 - smoothstep(0.03, 0.17, q.y));
		c = mix(c, vec3(0.2, 0.36, 1.0), blue * 0.75);
		c = mix(c, c * vec3(1.0, 0.62, 0.45), thin * 0.6);
		a *= (1.0 - smoothstep(0.8, 1.0, abs(UV.x * 2.0 - 1.0))) * (1.0 - smoothstep(0.86, 1.0, UV.y));   // never the edge of the sheet it is painted on
		a *= (mix(0.86, 0.95, small) - mix(0.4, 0.25, small) * q.y) * smoothstep(0.0, mix(0.05, 0.3, wild), UV.y) * (1.0 - 0.45 * blue);
		// from afar: a soft round light
		vec2 g = vec2(UV.x * 2.0 - 1.0, UV.y * 2.0 - 0.9);
		float ga = max(1.0 - dot(g, g), 0.0);
		c = mix(c, vec3(1.0, 0.62, 0.2), far);
		a = mix(a, ga * mix(0.75, 0.95, night_glow), far);
		c = mix(c, c * vec3(1.0, mix(0.6, 0.86, d), 0.5), wild * (1.0 - far));
		ALBEDO = c * mix(1.3, 1.7, max(night_glow, wild * 0.5));
		ALPHA = min(a * mix(1.0, 1.25, wild), 1.0) * look * mix(0.86, 1.0, max(night_glow, wild));   // paler by day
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
