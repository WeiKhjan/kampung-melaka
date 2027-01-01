shader_type spatial;
render_mode cull_back, diffuse_burley;
// COLOR.rgb zone colour, COLOR.a 1 = ground surface (down to 0.6: so much a sea beach) / 0 = cut side of the diorama slab
// UV = (grass, sand) weights   UV2 = (signed distance to water, jungle weight)
// noise_tex: R soft noise, G distance to the edge of a pebble-like cell, BA slope of R
// path_map / land_map: roads, wear and lamplight, painted by Look (scripts/look.gd)
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D path_map : repeat_disable, filter_linear, hint_default_black;
uniform sampler2D land_map : repeat_disable, filter_linear, hint_default_black;
uniform sampler2D dusk_map : repeat_disable, filter_linear, hint_default_white;   // how much of the lamplight is lit already (scripts/day_lamps.gd)
global uniform float night_glow;
global uniform float wetness;
global uniform vec4 sun_key;   // xyz towards the sun, w unobscured daylight
global uniform vec3 sky_reflection;
global uniform float fine_detail;
uniform float map_size = 48.0;     // tiles along one side of the land, set by Look
uniform vec3 strata = vec3(1.0);   // tint of the soil and rock layers at the cut edge
uniform vec3 lamp_col = vec3(1.0, 0.7, 0.4);
uniform vec3 shallow : source_color = vec3(0.5, 0.86, 0.76);   // the colour of the water where it is thin
global uniform float precipitation;
global uniform vec4 season;   // the year (scripts/year.gd): x wet months, y dry months
varying vec3 wp;
#include "shore.gdshaderinc"
varying float wave_ph;   // the clock of the waves here (it changes slowly from place to place: once a vertex is enough)
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wave_ph = waves > 0.0 ? wave_clock(wp.xz, TIME, fine_detail) : 0.0;
}

float hash21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }

vec3 soil(out float shine) {
	float run = wp.x + wp.z;
	vec4 w = texture(noise_tex, vec2(run * 0.045, 0.31));
	vec4 g = texture(noise_tex, vec2(run * 0.21, wp.y * 0.55));
	vec4 s = texture(noise_tex, vec2(run * 0.3, wp.y * 0.34));
	float y = wp.y + (w.r - 0.5) * 0.75 + (g.r - 0.5) * 0.1;
	// from the top: humus, topsoil, laterite, pale clay seam, gravel, grey shale
	vec3 c = vec3(0.07, 0.045, 0.028);
	c = mix(c, vec3(0.2, 0.115, 0.06), smoothstep(-0.2, -0.3, y));
	c = mix(c, vec3(0.35, 0.175, 0.085), smoothstep(-0.62, -0.74, y));
	c = mix(c, vec3(0.43, 0.25, 0.125), smoothstep(-1.2, -1.26, y));
	c = mix(c, vec3(0.56, 0.44, 0.29), smoothstep(-1.5, -1.54, y));
	c = mix(c, vec3(0.27, 0.17, 0.105), smoothstep(-1.72, -1.76, y));
	// a hill cut open: weathered rock under a thin skin of soil
	vec3 hillc = mix(vec3(0.2, 0.165, 0.13), vec3(0.4, 0.35, 0.29), smoothstep(0.35, 0.65, g.r)) * (0.75 + 0.5 * s.r);
	c = mix(c, hillc, smoothstep(0.05, 0.5, y));
	float gravel = smoothstep(-1.72, -1.8, y) * smoothstep(-2.42, -2.34, y);
	float stone = smoothstep(0.08, 0.24, s.g);
	c = mix(c, vec3(0.44, 0.38, 0.31) * (0.7 + s.r * 0.6), gravel * stone);
	float shale = smoothstep(-2.4, -2.46, y);
	c = mix(c, vec3(0.2, 0.19, 0.2) * (0.75 + 0.5 * step(0.5, fract(y * 5.5)) * 0.5 + g.r * 0.3), shale);
	c *= (0.72 + g.r * 0.56) * strata;
	c *= mix(1.0, 0.62, smoothstep(-2.6, -3.4, wp.y));
	shine = 0.05;
	return c;
}

// nearest and second nearest of scattered points: x gap between stones, yz towards the stone's middle, w its number
vec4 stones(vec2 q, float loose) {
	vec2 ip = floor(q), fp = q - ip;
	float md = 9.0, md2 = 9.0;
	vec2 best = vec2(0.0), who = vec2(0.0);
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 o = vec2(float(x), float(y));
		float h = hash21(ip + o);
		vec2 r = o + 0.5 + (vec2(h, fract(h * 37.7)) - 0.5) * loose - fp;
		float dd = dot(r, r);
		if (dd < md) { md2 = md; md = dd; best = r; who = ip + o; }
		else if (dd < md2) { md2 = dd; }
	}
	return vec4(sqrt(md2) - sqrt(md), best, hash21(who + 5.0));
}

void fragment() {
	vec3 c = COLOR.rgb;
	float rough = 0.95;
	float spec = 0.1;
	if (COLOR.a < 0.5) {
		c = soil(spec);
	} else {
		vec2 p = wp.xz;
		// Measure the longest pixel axis. Summing both projected axes was erasing
		// the stones even while each was still six to eight pixels wide.
		float footprint = max(length(dFdx(p)), length(dFdy(p)));
		float paving_detail = 1.0 - smoothstep(0.027, mix(0.064, 0.108, fine_detail), footprint);
		float wd = UV2.x;
		vec4 big = texture(noise_tex, p * 0.043);
		vec4 mid = texture(noise_tex, p * 0.31 + big.ba * 0.05);
		vec4 fin = texture(noise_tex, vec2(p.x * 0.9 + p.y * 0.35, p.y * 0.9 - p.x * 0.35) * 1.15);
		vec2 muv = p / map_size;
		vec4 land = texture(land_map, muv);
		vec4 path = texture(path_map, muv + (mid.ba - 0.5) * 0.384 / map_size);
		vec2 bump = (mid.ba - 0.5) * 0.5 + (fin.ba - 0.5) * 0.7;

		// lawn: tussocks lit on one side, sun-bleached crowns, deep damp hollows, drifts of clover
		vec4 tus = texture(noise_tex, vec2(p.x * 0.8 - p.y * 0.6, p.x * 0.6 + p.y * 0.8) * 0.85 + mid.ba * 0.09);
		float clump = smoothstep(0.0, 0.42, tus.g);
		float broad = big.r + (mid.r - 0.5) * 0.45;
		// Old blades and leaf litter between the tussocks temper the brightest greens.
		vec3 g = c * vec3(0.84, 0.86, 0.89);
		g = mix(g, vec3(dot(g, vec3(0.3, 0.6, 0.1))) * vec3(1.07, 0.99, 0.84), 0.24 - 0.12 * clump);
		g *= 0.67 + 0.27 * broad + 0.26 * clump * (0.6 + 0.4 * fin.r) + (fin.r - 0.5) * 0.24;
		g = mix(g, g * vec3(1.12, 1.04, 0.84), smoothstep(0.46, 0.78, broad) * 0.65);          // bleached by the sun
		g = mix(g, g * vec3(0.62, 0.8, 0.82), smoothstep(0.52, 0.24, broad) * 0.8);            // shade and damp
		// the year: the lawn drinks and deepens in the wet months; in the dry ones it pales to gold, the open crowns first
		g *= mix(vec3(1.0), vec3(0.81, 0.95, 0.87), season.x);
		vec3 straw = g * vec3(1.34, 1.14, 0.76);
		straw = mix(straw, vec3(dot(straw, vec3(0.3, 0.6, 0.1))) * vec3(1.12, 1.0, 0.8), 0.3);   // pale, not yellow
		g = mix(g, straw, season.y * (0.5 + 0.5 * smoothstep(0.3, 0.75, broad + (clump - 0.5) * 0.25)));
		if (fine_detail > 0.5) {
			float clover = smoothstep(0.5, 0.7, texture(noise_tex, p * 0.12 + 0.43).r + (tus.g - 0.2) * 0.12) * UV.x;
			g = mix(g, vec3(0.075, 0.15, 0.05) * (0.6 + 0.9 * smoothstep(0.02, 0.2, fin.g)), clover * 0.42);
			// Cooler sedges follow the banks. Patches on high ground dry to straw.
			float bank = (1.0 - smoothstep(0.4, 2.8, wd + 1.5 * (mid.r - 0.5))) * UV.x;
			g *= mix(vec3(1.0), vec3(0.68, 0.90, 1.13), bank);
			float ripe = smoothstep(0.54, 0.80, big.r + (tus.r - 0.5) * 0.36) * (1.0 - bank);
			g = mix(g, g * vec3(1.26, 1.03, 0.80), ripe * UV.x);
		}
		// jungle floor and the ground just outside the trees: leaf litter in browns and golds over moss
		float litter = smoothstep(0.47, 0.58, fin.r) * smoothstep(0.34, 0.54, mid.r);
		vec3 leafc = mix(vec3(0.15, 0.085, 0.04), vec3(0.3, 0.19, 0.06), smoothstep(0.55, 0.7, fin.r));
		g = mix(g, leafc, litter * clamp(UV2.y * 0.65 + smoothstep(0.0, 0.5, UV2.y) * 0.15, 0.0, 0.8));
		// sand: wind ripples and coarse grains
		float rip = sin((p.y * 1.0 + p.x * 0.35) * 26.0 + mid.r * 11.0);
		vec3 s = c * vec3(0.83, 0.82, 0.81) * (0.8 + big.r * 0.16 + mid.r * 0.16 + rip * 0.03 + (fin.r - 0.5) * 0.14);
		s *= 1.0 - 0.42 * night_glow;   // white sand must not outshine the lamps
		// bare earth and river bed
		vec3 e = c * (0.66 + mid.r * 0.44 + (fin.r - 0.5) * 0.3);
		float bare = max(0.0, 1.0 - UV.x - UV.y);
		// the lawn runs out into the sand in tongues, not along a line
		float gw = smoothstep(0.25, 0.75, UV.x + (mid.r - 0.5) * 0.7 * step(0.02, UV.y) + (clump - 0.6) * 0.2 * step(0.02, UV.y));
		gw = mix(UV.x, gw, step(0.02, UV.y));
		gw = min(gw, UV.x + UV.y);
		c = g * gw + s * (UV.y + UV.x - gw) + e * bare;

		// packed earth round the houses and along the villagers' tracks
		float ragged = (mid.r - 0.5) * 0.75 + (fin.r - 0.5) * 0.3 + (tus.g - 0.25) * 0.35;
		float dry = 1.0 - UV.y;
		float shoulder = smoothstep(0.03, 0.4, path.r);
		float worn = smoothstep(0.24, 0.62, max(land.r, shoulder * 0.72) + ragged);
		float thin = smoothstep(0.02, 0.4, max(land.r, shoulder * 0.6) + ragged * 0.8) * 0.45;   // tired grass before the earth shows
		vec3 dirt = mix(vec3(0.245, 0.185, 0.12), vec3(0.45, 0.365, 0.25), clamp(mid.r * 0.75 + fin.r * 0.4 - 0.05, 0.0, 1.0));
		dirt *= mix(vec3(1.0), vec3(1.2, 1.15, 1.06), season.y) * (1.0 - 0.14 * season.x);   // dusty in the dry months, dark and damp in the wet
		dirt = mix(dirt, vec3(0.5, 0.42, 0.3), smoothstep(0.2, 0.34, fin.g) * smoothstep(0.5, 0.62, mid.r) * 0.6);   // grit
		c = mix(c, c * vec3(1.18, 0.96, 0.72), thin * dry * UV.x);
		c = mix(c, dirt, worn * dry * 0.92);
		// loose stones where the earth runs out into the grass
		float loose = worn * (1.0 - worn) * 4.0 * dry * (1.0 - shoulder) * smoothstep(0.42, 0.6, mid.r) * paving_detail;
		float pebble = smoothstep(0.2, 0.3, fin.g) * loose;
		c = mix(c, mix(vec3(0.3, 0.275, 0.235), vec3(0.5, 0.465, 0.4), fin.r), pebble);
		bump *= 1.0 - 0.5 * worn;

		float paved = 0.0;
		// roads: trodden earth with cobbles; dressed flags with grass in the joints; red brick between stone kerbs
		if (path.r > 0.12) {
			float lv = path.g * 3.0 + (mid.r - 0.5) * 0.3;
			float edge = path.r + (mid.r - 0.5) * 0.22;
			vec3 pc; float on; vec2 pb;
			float dressed = smoothstep(1.35, 1.65, lv);
			vec3 distant = mix(vec3(0.37, 0.32, 0.25), vec3(0.46, 0.42, 0.34), dressed);
			distant = mix(distant, vec3(0.38, 0.24, 0.17), step(2.5, lv));
			distant *= 0.86 + mid.r * 0.28;
			float coverage = smoothstep(0.35, 0.59, edge);
			if (paving_detail <= 0.0) {
				pc = distant;
				on = coverage;
				pb = vec2(0.0);
			} else if (lv > 2.5) {
				vec2 q = vec2(p.x + p.y, p.x - p.y) * 4.6;
				vec2 i = floor(q), f = q - i;
				float t = mod(i.x - i.y, 4.0);
				vec2 l = t < 0.5 ? f : (t < 1.5 ? vec2(f.x + 1.0, f.y) : (t < 2.5 ? vec2(f.y + 1.0, f.x) : vec2(f.y, f.x)));
				vec2 who = t < 0.5 ? i : (t < 1.5 ? i - vec2(1.0, 0.0) : (t < 2.5 ? i - vec2(0.0, 1.0) : i));
				float id = hash21(who + 3.0);
				float joint = smoothstep(0.03, 0.11, min(min(l.x, 2.0 - l.x), min(l.y, 1.0 - l.y)));
				vec3 br = mix(vec3(0.3, 0.15, 0.1), vec3(0.47, 0.27, 0.18), id) * (0.78 + 0.4 * fin.r);
				br = mix(br, vec3(0.42, 0.34, 0.25), smoothstep(0.5, 0.75, mid.r) * 0.45);   // worn pale where feet pass
				pc = mix(vec3(0.24, 0.2, 0.15), br, joint);
				pb = vec2(0.0);
				edge = path.r + (mid.r - 0.5) * 0.08;
				on = smoothstep(0.5, 0.53, edge);
				vec4 st = stones(p * 6.2, 0.55);                               // kerb of pale stones
				float kerb = smoothstep(0.3, 0.34, edge + (st.w - 0.5) * 0.05) * (1.0 - smoothstep(0.58, 0.6, edge));
				float kg = smoothstep(0.04, 0.13, st.x);
				pc = mix(pc, mix(vec3(0.16, 0.13, 0.09), mix(vec3(0.38, 0.34, 0.27), vec3(0.54, 0.48, 0.38), st.w) * (0.85 + 0.3 * fin.r), kg), kerb);
				pb = mix(pb, st.yz * 1.3 * kg, kerb);
				on = max(on, kerb);
			} else {
				float flag_ = dressed;
				vec4 st = stones(p * mix(4.7, 3.3, flag_), 0.78);
				float gap = mix(smoothstep(0.08, 0.24, st.x), smoothstep(0.035, 0.12, st.x), flag_);
				float ps = paving_detail;
				gap = mix(0.72, gap, ps);
				st.w = mix(0.5, st.w, 0.35 + 0.65 * ps);
				vec3 cob = mix(vec3(0.30, 0.27, 0.22), vec3(0.48, 0.43, 0.35), st.w);
				vec3 fl = mix(vec3(0.38, 0.35, 0.29), vec3(0.55, 0.51, 0.43), st.w);
				pc = mix(cob, fl, flag_) * (0.8 + 0.4 * fin.r);
				pc = mix(pc, pc * vec3(0.72, 0.8, 0.55), smoothstep(0.55, 0.75, tus.r) * 0.6);   // moss
				pb = st.yz * mix(1.7, 0.9, flag_);
				// whole stones come and go along the border, a few lie out in the grass
				float keep = smoothstep(0.46, 0.5, edge + (st.w - 0.5) * 0.44 - mix(0.04, 0.0, flag_));
				keep *= mix(step(0.2, fract(st.w * 7.3)), 1.0, flag_);
				on = gap * keep;
				// a dark seat round every stone; grass creeps into the joints of the flags
				c *= 1.0 - 0.3 * keep * (1.0 - gap) * paving_detail;
			}
			// Traffic polishes the middle of the lane; damp, mossy joints remain at the verge.
			float wear = smoothstep(0.55, 0.9, path.r);
			float patina = smoothstep(0.47, 0.73, tus.r + (mid.r - 0.5) * 0.3) * (1.0 - wear);
			pc = mix(pc, pc * vec3(0.77, 0.83, 0.64), patina * 0.42 * paving_detail);
			pc = mix(distant, pc, paving_detail);
			on = mix(coverage, on, paving_detail);
			pb *= paving_detail * mix(1.0, 0.6, wear);
			c = mix(c, pc, on);
			bump = mix(bump, pb, on);
			paved = on;
			rough = mix(rough, 0.82, on);
			spec = mix(spec, 0.2, on);
		}

		// pebbles along the river edge
		float band = smoothstep(0.5, 0.1, wd + (mid.r - 0.5) * 0.7) * smoothstep(-0.75, -0.35, wd) * (1.0 - UV.y);
		if (band > 0.01) {
			vec4 pb = texture(noise_tex, p * 0.52);
			float dome = smoothstep(0.05, 0.3, pb.g);
			vec3 pc = mix(vec3(0.24, 0.22, 0.19), vec3(0.5, 0.45, 0.37), pb.r) * (0.75 + dome * 0.45);
			c = mix(c * (1.0 - 0.35 * band), pc, dome * smoothstep(0.35, 0.6, band));
		}
		// damp bank, then the wet margin: darker and shinier where the water has just been
		c *= mix(vec3(1.0), vec3(0.74, 0.76, 0.7), smoothstep(1.3, 0.3, wd + (mid.r - 0.5) * 0.9) * (1.0 - UV.y));
		float sea = clamp((1.0 - COLOR.a) * 2.5, 0.0, 1.0) * step(0.01, waves);
		float lap = 0.09 * sin(TIME * 0.9 + p.x * 0.7) * UV.y * (1.0 - sea);
		float wet = smoothstep(0.34, 0.06, wd + lap + (mid.r - 0.5) * 0.16 + 0.2 * sea);
		// ---- the sea beach: each wave runs up the sand as a thin sheet with a lacy front, stops, slides back and leaves
		// the sand dark and a few scraps of foam (shore.gdshaderinc; the water does the other half) ----
		float sheet = 0.0, surf_w = 0.0;
		if (sea > 0.01 && wd < 1.7) {
			float up = wd + 0.2;                                   // up the sand from the still waterline
			float rough_sea = 1.0 + 0.6 * precipitation;
			float ph = wave_ph;
			float wn = floor(ph);
			float u = ph - wn;
			float strength = wave_strength(p, wn);
			float reach = wave_reach(strength, rough_sea) * sea;
			vec3 w = wave_front(u, reach);
			float rag = (mid.r - 0.5) * 0.2 + (fin.r - 0.5) * 0.07;
			float at = up + rag;
			float since = u - WAVE_IN - 0.26 * (1.0 - WAVE_IN);    // wave-times since this one stood at its highest
			// wet sand: under this wave and where it has been, and (drying) where the one before it came
			float damp = smoothstep(0.03, -0.03, at - w.x) * wave_damp(max(since, 0.0));
			if (fine_detail > 0.5) damp = max(damp, smoothstep(0.03, -0.03, at - wave_reach(wave_strength(p, wn - 1.0), rough_sea) * sea) * wave_damp(since + 1.0));
			wet = max(wet, damp * 0.95);
			if (w.z > 0.0) {
				// the sheet of water: glassy, with a little of the sea's colour where it is deepest
				sheet = smoothstep(0.03, -0.05, at - w.y);
				float depth = clamp((w.y - at) * 2.5, 0.0, 1.0);
				// its front: a white rim while it climbs, lace behind the rim; then it stays where it stopped and melts
				float behind = w.x - at;
				float lace = mix(0.5, smoothstep(0.3, 0.05, min(fin.g, mid.g * 1.3 + 0.03)), paving_detail);   // (seen from far: even foam, no crawling dots)
				float rim = smoothstep(-0.015, 0.015, behind) * smoothstep(0.13, 0.04, behind) * (1.0 - smoothstep(0.3, 0.7, w.z));
				float trail = smoothstep(0.0, 0.05, behind) * smoothstep(0.5, 0.08, behind) * lace * (1.0 - smoothstep(0.34, 0.97, w.z));
				surf_w = max(rim, trail * 0.85) * (0.5 + 0.5 * strength) * smoothstep(0.0, 0.08, w.z) * sea;
				c = mix(c, mix(c * 0.7, shallow * (1.0 - 0.6 * night_glow), 0.3 + 0.3 * depth), sheet * (0.5 + 0.4 * depth) * sea);
			}
		}
		// the wet months: the banks of the streams stay dark, the water stands a little higher against them
		wet = max(wet, smoothstep(0.62, 0.2, wd + (mid.r - 0.5) * 0.3) * season.x * (1.0 - sea) * (1.0 - UV.y) * 0.7);
		c *= mix(vec3(1.0), mix(vec3(0.62, 0.57, 0.53), vec3(0.7, 0.67, 0.64), sea), wet);   // (pale beach sand darkens less)
		rough = mix(rough, 0.42, wet);
		spec = mix(spec, 0.4, wet);
		rough = mix(rough, 0.1, sheet);
		spec = mix(spec, 0.6, sheet);
		// the slope where the sand goes down into the sea: its gloss and grain caught the low moon as a strip of
		// hatching along the whole waterline. It is matt and smooth now; only the sheet of a wave shines on it.
		float under = sea * smoothstep(0.06, -0.04, wd);
		rough = mix(rough, 0.95, under * (1.0 - sheet));
		spec = mix(spec, 0.04, under * (1.0 - sheet));
		bump *= 1.0 - under;
		c = mix(c, vec3(0.93, 0.96, 0.93) * (1.0 - 0.5 * night_glow), surf_w);
		rough = mix(rough, 0.7, surf_w);
		bump *= 1.0 - 0.8 * max(sheet, surf_w);
		// monsoon: everything soaks up the water, puddles stand in the hollows of the worn ground
		// (in the wet months some of them never quite dry between the showers)
		float puddle = 0.0;
		float pooled = max(wetness, 0.45 * season.x);
		if (pooled > 0.01) {
			float hollow = mid.r + (big.r - 0.5) * 0.3;
			puddle = (1.0 - smoothstep(0.29, 0.47, hollow)) * smoothstep(0.15, 0.6, max(worn, shoulder)) * pooled * dry * step(0.0, wd);
			c *= mix(vec3(1.0), vec3(0.76, 0.78, 0.8), wetness);
			c *= 1.0 - 0.32 * puddle;
			// Rain beads on paving and pools in the ruts. The surrounding grass stays diffuse.
			float film = wetness * paved * 0.8;
			rough = mix(rough, min(rough, 0.48), film);
			rough = mix(rough, 0.12, puddle);
			spec = mix(spec, 0.5, max(film, puddle));
			bump *= 1.0 - puddle;
		}
		// Soft contact under trunks, including palms planted on pale sand.
		c *= mix(vec3(1.0), vec3(0.77, 0.83, 0.86), smoothstep(0.06, 0.72, land.b) * dry);
		// caustic light on the bed
		if (wd < -0.2) {
			float c1 = texture(noise_tex, p * 0.23 + TIME * vec2(0.012, 0.009)).g;
			float c2 = texture(noise_tex, p * 0.29 - TIME * vec2(0.011, 0.013) + 0.37).g;
			float web = smoothstep(0.24, 0.0, min(c1, c2) + abs(c1 - c2) * 0.35);
			c += vec3(0.2, 0.22, 0.17) * web * smoothstep(-0.2, -0.6, wd) * (1.0 - night_glow * 0.8);
		}
		vec3 nw = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz + vec3(bump.x, 0.0, bump.y) * -0.55);
		NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
		// after rain a film of water stands on the stones and the trodden ground: it shows the pale sky, and the sun in a sharp light
		float film = wetness * fine_detail * (1.0 - UV.y) * step(0.0, wd);
		vec3 shone = vec3(0.0);
		if (film > 0.01) {
			vec3 eye = INV_VIEW_MATRIX[2].xyz;
			vec3 nf = normalize(vec3(nw.x, nw.y * 1.6, nw.z));
			vec3 r = reflect(-eye, nf);
			float lies = mix(0.12, 1.0, max(paved, puddle)) * film * (0.45 + 0.85 * smoothstep(0.38, 0.62, mid.r));   // it gathers here and there
			float turn = 1.0 - clamp(dot(nf, eye), 0.0, 1.0);
			shone = sky_reflection * (0.3 + 1.1 * turn * turn) * smoothstep(0.1, 0.7, r.y) * lies;
			c *= 1.0 - 0.2 * lies;
			shone += vec3(1.0, 0.86, 0.62) * pow(max(dot(r, sun_key.xyz), 0.0), 36.0) * sun_key.w * 0.8 * lies;
		}
		// lamplight lying on the ground, uneven like light through lattice
		float alight = night_glow > 0.01 ? land.g * textureLod(dusk_map, muv, 0.0).r : 0.0;
		float lamp = alight * alight * (1.3 - 0.3 * alight) * (0.75 + 0.5 * mid.r);
		EMISSION = mix(c, vec3(dot(c, vec3(0.3, 0.59, 0.11))), 0.35) * lamp_col * lamp * night_glow * (1.5 + puddle);
		EMISSION += shone;
		// Shallow pools pick up the changing sky, especially at the low street-level angle.
		EMISSION += sky_reflection * puddle * (0.07 + 0.22 * (1.0 - abs(INV_VIEW_MATRIX[2].y)));
		EMISSION += sky_reflection * sheet * 0.05 + vec3(0.3, 0.38, 0.5) * surf_w * night_glow;   // the sheet takes the sky, the foam the moon
	}
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = spec;
}
