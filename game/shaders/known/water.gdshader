shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_never, diffuse_burley, specular_schlick_ggx;
// COLOR.r depth 0..1, .g 1 = river / 0 = sea, .b churn below the waterfall, .a 0 = glassy cut face at the slab edge, 0.75 = a still pond
// UV.x signed distance to the bank, UV.y - 1 how much the water is open sea   UV2 = (offset from the river's centre line, distance downstream)
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 shallow : source_color = vec3(0.5, 0.86, 0.76);
uniform vec3 middle : source_color = vec3(0.13, 0.63, 0.66);
uniform vec3 deep : source_color = vec3(0.04, 0.36, 0.49);
uniform float surf = 1.0;    // how much the open water swells and breaks (great rivers: hardly at all)
uniform float rapid = 0.0;   // extra current streaks on mountain streams
uniform sampler2D land_map : repeat_disable, filter_linear, hint_default_transparent;
uniform float map_size = 48.0;
global uniform vec4 sun_key;
global uniform vec3 sky_reflection;
uniform sampler2D glim_tex : repeat_disable, filter_linear, hint_default_transparent;   // the lights of the kampung on the water: rgb the lamps, a the moon (Glimmer)
uniform vec2 glim_dir = vec2(0.7071, 0.7071);   // from a light toward the viewer, on the ground
uniform float glim_n = 48.0;                    // tiles across that picture
global uniform float night_glow;
global uniform float wetness;
global uniform float precipitation;
global uniform float fine_detail;
global uniform vec4 season;   // the year (scripts/year.gd): x wet months, y dry months
varying vec3 wp;
#include "res://shaders/known/shore.gdshaderinc"
varying float wave_ph;   // the clock of the waves here (it changes slowly from place to place: once a vertex is enough)
// Trace the reflected view back up through Look's tree and roof heights.
// Soft silhouettes need only the existing tile map, even on a wide river.
vec2 bank(vec2 p, vec2 slope, float height) {
	vec2 q = p - slope * height;
	vec2 edge = min(q, vec2(map_size) - q);
	vec2 heights = texture(land_map, q / map_size).ba * 5.0;
	return smoothstep(vec2(height * 0.52), vec2(height + 0.24), heights)
		* smoothstep(-0.1, 0.4, min(edge.x, edge.y));
}
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wave_ph = wave_clock(wp.xz, TIME, fine_detail);
	float amp = mix(0.028 * surf, 0.004, COLOR.g) * (1.0 + 0.55 * precipitation);
	if (COLOR.a > 0.5 || UV.y > 0.5) VERTEX.y += (sin(TIME * 0.9 + wp.x * 0.7) + 0.5 * sin(TIME * 1.3 + wp.z * 1.7 - wp.x * 0.4)) * amp;
}
void fragment() {
	float dim = 1.0 - night_glow * 0.66;
	if (COLOR.a < 0.5) {   // looking into the sea through the cut edge
		float k = clamp((-0.05 - wp.y) / 0.5, 0.0, 1.0);
		ALBEDO = mix(middle * 1.15, deep * 0.8, k) + vec3(0.5) * smoothstep(0.07, 0.0, k);
		ALPHA = 0.86;
		ROUGHNESS = 0.12;
		SPECULAR = 0.6;
	} else {
		vec2 p = wp.xz;
		float flow = COLOR.g;
		float pond = step(COLOR.a, 0.9);
		float s = -UV.x - 0.2;   // distance out from the waterline
		vec4 a = texture(noise_tex, vec2(UV2.x * 0.3, UV2.y * 0.12 - TIME * 0.05));       // runs with the current
		vec4 b = texture(noise_tex, p * 0.17 + TIME * vec2(0.009, -0.013));                // slow swell
		vec2 g = (a.ba - 0.5) * mix(0.3, 1.0, flow) + (b.ba - 0.5) * mix(1.0, 0.5, flow);
		float high = smoothstep(0.03, 0.07, fwidth(p.x));   // seen from high up: ripples smaller than a pixel must not sparkle
		g *= 1.0 - 0.72 * high;
		g *= 1.0 - 0.9 * night_glow + 0.54 * precipitation;   // calm after dark unless rain disturbs the surface
		vec3 nw = normalize(vec3(-g.x * 0.9, 1.0, -g.y * 0.9));
		NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
		// the year: rivers and ponds run full and a little clouded in the wet months, low and clear in the dry ones
		float full = (0.3 * season.x - 0.22 * season.y) * max(flow, pond);
		float d = s + (b.r - 0.5) * 0.35 + full;
		vec3 c = mix(shallow, middle, smoothstep(0.0, 0.75, d));
		c = mix(c, deep, smoothstep(0.6, mix(3.6, 1.7, flow), d));
		c *= 0.86 + 0.28 * mix(b.r, a.r, flow * 0.7);
		// light web on the surface and current streaks
		float web = smoothstep(0.13, 0.0, b.g + a.g * 0.35) * (0.3 + 0.5 * smoothstep(1.6, 0.1, s));
		web *= 1.0 - pond * 0.8;
		float streak = smoothstep(0.6, 0.74, a.r + (b.r - 0.5) * 0.3) * flow * (0.4 + rapid * 0.5);
		// foam: ragged lace at the waterline, crests rolling in from the sea, churn under the fall
		float lap = mix(0.075 + 0.05 * sin(TIME * 0.9 + p.x * 0.7 + 1.2), 0.015, flow);
		float lace = smoothstep(lap + 0.05, lap - 0.03, s + (b.r - 0.5) * 0.16 + (a.r - 0.5) * 0.08);
		float f = fract(s * 0.62 + TIME * 0.11 + (b.r - 0.5) * 0.5 + sin(p.x * 0.35) * 0.2);
		float roll = smoothstep(0.0, 0.03, f) * smoothstep(0.2, 0.05, f) * smoothstep(2.7, 0.7, s) * (1.0 - flow) * surf;
		roll *= smoothstep(0.28, 0.52, a.r) * smoothstep(0.02, 0.16, b.g + 0.05);
		lace *= 1.0 - pond * 0.75;
		roll *= 1.0 - pond;
		// ---- the sea beach: waves come in, whiten, break and run up the sand (shore.gdshaderinc; the sand does its half) ----
		float sea = clamp(UV.y - 1.0, 0.0, 1.0) * (1.0 - pond) * step(0.01, waves);
		float thin = 1.0;      // the water thins out over the sand instead of ending at a line
		float surf_w = 0.0;    // white water of the waves
		if (sea > 0.01 && s < WAVE_OUT + 1.2) {   // (further out there is nothing of them to draw)
			float rough = 1.0 + 0.6 * precipitation;
			float ph = wave_ph;
			float wn = floor(ph);
			float strength = wave_strength(p, wn);
			vec3 w = wave_front(ph - wn, wave_reach(strength, rough));
			float rag = (b.r - 0.5) * 0.34 + (a.r - 0.5) * 0.12;
			float behind = s + w.x + rag;                           // tiles behind the front of the wave (it is at s = -w.x)
			float near = smoothstep(WAVE_OUT, 0.35, -w.x);          // 0 far out, 1 as it reaches the sand
			float alive = 1.0 - smoothstep(0.05, 0.75, w.z);        // after it broke the white water thins away
			// foam is lace, not paint: the cells of the noise, finer close to the sand
			float cells = b.g + a.g * 0.35;
			if (fine_detail > 0.5) cells = min(cells, texture(noise_tex, p * 0.83 + vec2(0.0, w.x * 0.05)).g * 1.6 + 0.02);
			float lacy = mix(smoothstep(0.3, 0.06, cells), 0.5, high);   // from high up the lace is smaller than a pixel: even foam, no crawling dots
			// the swell: a long light back with a dark hollow before it, far out no more than that
			float back = smoothstep(-0.06, 0.12, behind) * smoothstep(1.0, 0.15, behind) * (1.0 - w.z) * smoothstep(WAVE_OUT + 1.1, WAVE_OUT + 0.5, s);
			float hollow = smoothstep(-0.42, -0.08, behind) * smoothstep(0.03, -0.08, behind) * step(w.z, 0.0);
			c = mix(c, mix(c, shallow, 0.7) * 1.15, back * (0.3 + 0.35 * near) * strength * sea);
			c *= 1.0 - 0.26 * hollow * (0.4 + 0.6 * near) * strength * sea;
			// its crest whitens as it nears: first a broken line, then a ragged white edge with torn water behind it
			float crest = smoothstep(-0.03, 0.03, behind) * smoothstep(0.1 + 0.34 * near, 0.05, behind);
			float torn = smoothstep(0.02, 0.14, behind) * smoothstep(0.25 + 1.1 * near, 0.12, behind) * lacy;
			surf_w = max(crest * mix(lacy * 0.8, 1.0, near) * (0.34 + 0.66 * near), torn * sqrt(near)) * alive;
			// what is left of the one before lies at the edge as scraps
			surf_w = max(surf_w, smoothstep(0.5, 0.05, s + rag) * lacy * 0.55 * (1.0 - smoothstep(0.0, 0.5, ph - wn)) * step(w.z, 0.0));
			surf_w *= (0.45 + 0.55 * strength) * sea * min(1.0, 0.55 + 0.6 * waves + 0.3 * precipitation);
			thin = mix(1.0, smoothstep(0.03, 0.5, s + rag * 0.4), sea);
			lace *= 1.0 - sea;
			roll *= 1.0 - sea;
		}
		c = mix(c, c * vec3(1.0, 0.93, 0.76) + vec3(0.03, 0.02, 0.0), 0.3 * season.x * flow);   // silt carried down by the rains
		c = mix(c, c * vec3(0.4, 0.42, 0.34) + vec3(0.02, 0.035, 0.012), pond * 0.9);   // dark, leafy water
		float churn = smoothstep(1.02 - COLOR.b, 1.25 - COLOR.b, a.r * 0.55 + b.r * 0.45 + 0.12) * step(0.01, COLOR.b);
		float foam = clamp(max(max(max(lace * 0.9, roll * 0.85), churn), surf_w), 0.0, 1.0);
		vec3 light = vec3(0.0);
		float open_sky = 1.0;
		if (fine_detail > 0.5) {
			vec3 eye = INV_VIEW_MATRIX[2].xyz;
			vec2 slope = eye.xz / max(eye.y, 0.24);
			// Thin bands of wind break up the silhouettes along the view direction.
			vec2 across = INV_VIEW_MATRIX[0].xz;
			vec2 patch_uv = vec2(dot(across, p), dot(eye.xz, p));
			vec4 ripple = texture(noise_tex, patch_uv * vec2(0.12, 0.96) + vec2(0.0, TIME * 0.042));
			vec2 bend = (ripple.ba - 0.5) * (0.52 + precipitation * 0.64) + g * 0.42;
			slope += bend * 0.46;
			vec2 base = p + bend;
			vec2 near_bank = max(bank(base, slope, 0.31) * vec2(0.4, 0.94), bank(base, slope, 0.87) * vec2(0.68, 1.0));
			vec2 far_bank = max(bank(base, slope, 1.45), bank(base, slope, 2.02));
			far_bank = max(far_bank, bank(base, slope, 2.6) * 0.86);
			vec2 silhouette = max(near_bank, far_bank) * (1.0 - 0.35 * precipitation);
			open_sky = 1.0 - max(silhouette.x, silhouette.y);
			c = mix(c, vec3(0.055, 0.19, 0.16), silhouette.x * 0.51);
			c = mix(c, vec3(0.23, 0.16, 0.12), silhouette.y * 0.55);
			float gold = 1.0 - smoothstep(0.28, 0.82, sun_key.y);
			float shine = max(0.0, dot(reflect(-eye, nw), sun_key.xyz));
			vec3 tint = mix(vec3(1.0, 0.96, 0.80), vec3(1.0, 0.55, 0.22), gold);
			light = sky_reflection * (0.035 + 0.16 * (1.0 - eye.y)) * (1.0 - night_glow);
			light += tint * sun_key.w * (0.13 * pow(shine, 5.0) + 0.62 * pow(shine, 48.0)) * ripple.r;
			light *= open_sky * (1.0 - foam) * (1.0 - 0.8 * pond) * (1.0 - 0.65 * precipitation);
		}
		c = mix(c, vec3(0.86, 1.0, 0.97), clamp(web + streak, 0.0, 0.75) * (1.0 - 0.85 * night_glow));
		c = mix(c, vec3(0.93, 0.96, 0.93), foam);
		// a touch of earth in the turquoise, so that the sea belongs to the same picture as the land
		c = mix(c, vec3(dot(c, vec3(0.3, 0.55, 0.15))) * vec3(0.74, 1.04, 1.05), 0.32);
		// rain: rings everywhere, and the light goes out of the water
		if (precipitation > 0.02 && fine_detail > 0.5 && high < 1.0) {
			vec2 rq = p * 3.2; vec2 ri = floor(rq), rf = fract(rq) - 0.5;
			float rh = fract(sin(dot(ri, vec2(12.9898, 78.233))) * 43758.5453);
			float rt = fract(TIME * 1.1 + rh);
			float rr = length(rf - (vec2(rh, fract(rh * 7.7)) - 0.5) * 0.4);
			float ring = 1.0 - smoothstep(0.0, 0.07, abs(rr - rt * 0.32));
			c += vec3(0.5) * ring * (1.0 - rt) * precipitation * (1.0 - high);
		}
		c *= mix(vec3(1.0), vec3(0.62, 0.72, 0.76), precipitation);
		// after dark the water lies still and black, and the lights of the bank lie on it in long broken columns
		vec3 lit = vec3(0.0);
		if (night_glow > 0.02) {
			vec2 pe = vec2(-glim_dir.y, glim_dir.x);
			float al = dot(p, glim_dir), ac = dot(p, pe);
			vec4 r1 = texture(noise_tex, vec2(ac * 0.07, al * 0.55 - TIME * 0.035));   // thin ripples lying across the column, drifting
			vec4 r2 = texture(noise_tex, vec2(ac * 0.045 + 0.37, al * 0.23 + TIME * 0.021));
			float slide = (r1.r - 0.5) * 0.34 + (r2.g - 0.5) * 0.22;                    // each one slides the light sideways
			vec4 gt = texture(glim_tex, (p + pe * slide) / glim_n);
			float dash = 0.6 + 1.2 * smoothstep(0.36, 0.7, r1.g * 0.6 + r2.r * 0.4);
			// the lights lie on the water from the hour the lamps are lit until first light, not only in the dead of night;
			// a shower breaks them up but does not put them out
			float calm = (1.0 - foam) * mix(1.0, 0.5, precipitation) * smoothstep(0.1, 0.6, night_glow);
			lit = gt.rgb * dash * 2.4 * calm;
			lit += vec3(0.62, 0.74, 0.95) * gt.a * dash * smoothstep(0.35, 0.85, night_glow) * (1.0 - foam) * (1.0 - wetness) * (1.0 - flow);
		}
		ALBEDO = c * dim;
		ALPHA = clamp(mix(0.34, 0.92, smoothstep(0.0, 1.0, s + full)) * thin + foam * 0.55 * mix(1.0, thin, 0.5) + web * 0.2 * thin, 0.0, 0.97);
		ROUGHNESS = mix(0.09 + 0.2 * high, 0.7, foam);
		SPECULAR = (0.6 - 0.46 * high) * (1.0 - 0.9 * night_glow);
		// sun and lamp glints that catch the bloom
		if (fine_detail > 0.5) {
			float gl = texture(noise_tex, p * vec2(1.5, 2.1) + TIME * vec2(0.02, 0.013)).r + texture(noise_tex, p * vec2(1.9, 1.3) - TIME * vec2(0.017, 0.021)).r;
			EMISSION = vec3(1.0, 0.95, 0.84) * smoothstep(1.3, 1.4, gl) * smoothstep(0.5, 0.62, b.r) * (1.0 - foam) * (1.0 - wetness) * mix(0.9, 0.08, night_glow) * (1.0 - smoothstep(0.02, 0.06, fwidth(p.x)) * 0.6) * (1.0 - high * 0.6) * (1.0 - pond * 0.7) * open_sky;
		}
		EMISSION += lit + light;
		EMISSION += vec3(0.3, 0.38, 0.5) * surf_w * night_glow;   // the foam catches the moon
	}
}
