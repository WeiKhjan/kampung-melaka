shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, world_vertex_coords, fog_disabled;
// Living smoke (scripts/smoke.gd): every wisp is one ribbon that turns to the eye. It rises, sways, leans with the wind, widens
// and thins out. All its corners lie at the source; the shape is made here, so nothing of it is worked out by the game.
// UV: (side, height), UV2: (kind + a number of its own, size), COLOR: (goes ahead of its building, follows the building's own hour,
// how far aside it starts, strength)
global uniform float wind_power;
global uniform float night_glow;
global uniform float fine_detail;
uniform vec3 tint = vec3(0.95, 0.95, 0.94);   // the light of the hour (Fx)
uniform float amount = 1.0;                   // 0 folds every wisp up
uniform float tall = 1.0;                     // in cool air it stands taller
uniform sampler2D lit_map : repeat_disable, filter_nearest, hint_default_white;   // G: how much this building smokes (scripts/day_lamps.gd)
uniform float map_size = 64.0;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
// kinds:                    incense                     steam                       hearth                      furnace
const vec4 SHAPE[4] = vec4[](vec4(0.028, 0.20, 1.00, 1.30), vec4(0.075, 0.22, 0.60, 1.05), vec4(0.10, 0.48, 1.75, 1.05), vec4(0.12, 0.50, 1.55, 1.25));   // half width at the foot and at the top, height, how thick
const vec4 MOVE[4] = vec4[](vec4(0.40, 0.10, 0.20, 0.0), vec4(0.60, 0.09, 0.22, 0.0), vec4(0.36, 0.07, 0.42, 0.10), vec4(0.44, 0.06, 0.42, 0.22));      // how fast, how far it sways, how far it leans, how much of the fire shows at night
const vec3 SHADE[4] = vec3[](vec3(0.93, 0.95, 1.0), vec3(1.0, 1.0, 0.99), vec3(0.84, 0.87, 0.92), vec3(0.80, 0.78, 0.77));
varying flat int kind;
varying flat float own;
varying float much;
varying float reach;    // how high this wisp goes
varying float half_wide;

vec3 path(float h, float high, float seed, int k, vec3 way, float wind) {
	float t = TIME * MOVE[k].x;
	float swing = pow(h, 1.2) * MOVE[k].y * high;
	float gust = 0.85 + 0.3 * sin(TIME * 0.47 + seed - h * 1.6) + 0.15 * sin(TIME * 1.13 + seed * 2.0 - h * 3.0);
	vec3 p = vec3(sin(h * 6.5 - t * 4.0 + seed) + 0.35 * sin(h * 12.0 - t * 7.1 + seed * 1.7), 0.0, 0.8 * sin(h * 5.7 - t * 3.5 + seed * 2.3) + 0.3 * sin(h * 11.0 - t * 6.3 + seed)) * swing;
	p += way * h * h * MOVE[k].z * high * (0.35 + 1.5 * wind) * gust;
	p.y = h * high * (1.0 - 0.16 * h * wind);
	return p;
}

void vertex() {
	kind = int(UV2.x);
	float seed = fract(UV2.x) * 41.0;
	own = seed;
	float h = UV.y;
	much = amount * COLOR.a * mix(1.0, textureLod(lit_map, VERTEX.xz / map_size, 0.0).g, COLOR.g);
	float size = much > 0.012 ? UV2.y * length(MODEL_MATRIX[1].xyz) : 0.0;
	vec4 s = SHAPE[kind];
	reach = s.z * size * tall * mix(0.7, 1.0, smoothstep(0.0, 0.7, much));
	vec3 way = mix(vec3(0.9, 0.0, -0.45), normalize(MODEL_MATRIX[2].xyz + vec3(0.0001)) * 1.5, COLOR.r);
	vec3 p = path(h, reach, seed, kind, way, wind_power);
	vec3 along = path(h + 0.04, reach, seed, kind, way, wind_power) - p;
	along = mix(along, vec3(0.0, reach * 0.04 + 0.0001, 0.0), kind == 0 ? 0.55 : 0.8);   // (a wide one that bent as sharply as its middle would fold over itself)
	vec3 side = cross(INV_VIEW_MATRIX[2].xyz, along + vec3(0.0, 0.0001, 0.0));
	half_wide = mix(s.x, s.y, pow(h, 0.8)) * size;
	VERTEX += p + side / max(length(side), 0.00001) * (UV.x * 2.0 - 1.0) * half_wide;
}

void fragment() {
	float u = UV.x * 2.0 - 1.0;
	float h = UV.y;
	float rise = TIME * MOVE[kind].x;
	float a;
	float body;    // where it is dense: lighter
	if (kind == 0) {
		// two fine threads that wind about each other, part, fray and dissolve
		float n1 = texture(noise_tex, vec2(own * 0.137, h * 0.34 * reach - rise * 0.15)).r - 0.5;
		float n2 = texture(noise_tex, vec2(own * 0.311 + u * 0.06, h * 0.62 * reach - rise * 0.24)).r;
		float fine = (0.0095 + 0.045 * h * h) / half_wide;    // as thin as a thread below, a veil above
		fine = max(fine, fwidth(u) * 0.95);                   // (never thinner than a point of the screen: it would break up)
		float d1 = (u - n1 * 2.2 * h) / fine;
		float d2 = (u + n1 * 1.5 * h + (n2 - 0.5) * 1.3 * h) / (fine * 1.5);
		a = 0.85 * exp(-d1 * d1) + 0.55 * smoothstep(0.08, 0.35, h) * exp(-d2 * d2);
		a += 0.3 * smoothstep(0.12, 0.5, h) * smoothstep(0.36, 0.66, n2) * (1.0 - u * u);
		a *= mix(1.0, 0.6, smoothstep(0.0, 0.7, h)) * (1.0 - smoothstep(0.45, 1.0, h + (n2 - 0.5) * 0.4));
		body = n2;
	} else {
		// billows: noise bent by noise, carried upward, eaten away toward the edge and the top
		vec2 q = vec2(u * half_wide, h * reach - rise * 0.62);
		float scale = kind == 1 ? 1.0 : 0.42;
		vec2 at = q * scale + vec2(own * 0.37, own * 0.11);
		float n1 = texture(noise_tex, at * 0.8).r;
		float n2 = texture(noise_tex, at * 1.7 + (n1 - 0.5) * vec2(0.24, 0.16) + vec2(0.0, rise * 0.05)).r;
		body = mix(n1, n2, 0.55);
		if (fine_detail > 0.5)
			body = mix(body, texture(noise_tex, at * 3.9 + (n2 - 0.5) * 0.12).r, 0.16);
		float edge = abs(u) + (0.5 - body) * 1.7 * smoothstep(0.0, 0.25, h);
		a = 1.0 - smoothstep(0.12, 0.92, edge);
		a *= 1.0 - smoothstep(0.25, 1.0, h + (0.5 - body) * 0.9);
	}
	a *= (1.0 - smoothstep(0.72, 1.0, abs(u))) * smoothstep(0.0, kind == 0 ? 0.02 : 0.09, h);
	float glow = pow(1.0 - h, 5.0) * MOVE[kind].w * night_glow;
	// after dark the lamps about it light it from below: warm at the foot, the colour of the night above
	vec3 lamps = vec3(1.0, 0.70, 0.44) * (0.42 * night_glow * pow(1.0 - h, 1.4));
	ALBEDO = (tint + lamps) * SHADE[kind] * (kind == 3 ? 0.38 + 1.05 * body : 0.80 + 0.36 * body) + vec3(1.0, 0.45, 0.14) * glow;
	ALPHA = clamp(a * SHAPE[kind].w * min(much, 1.25) * mix(0.72, 1.0, fine_detail), 0.0, 0.92);
}
