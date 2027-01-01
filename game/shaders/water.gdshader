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
#ifdef MIRROR
// The true picture of the bank in calm water (StillWater sets this up; not in the Saver setting, not from high up).
// The view is flat (orthographic) and level from side to side, so what a spot of still water shows stands straight above
// that spot on the screen, and is on the screen already: walk up the column until something stands before the ray.
uniform float clear = 0.0;   // it comes and goes softly (StillWater)
uniform sampler2D seen_tex : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
// one look at the picture beside the spot that was met: does the same thing stand there? (soft edges)
vec4 beside(vec2 at, float z, mat4 inv) {
	float gap = (textureLod(depth_tex, at, 0.0).r * 2.0 - 1.0) * inv[2][2] + inv[3][2] - z;
	float on = step(-0.25, gap) * step(gap, 0.9);
	return vec4(textureLod(seen_tex, at, 0.0).rgb * on, on);
}
// rgb what the water shows, a how sure that is. `from`: this spot, seen by the camera; `aside`: how far a ripple bends the ray
vec4 mirror(vec3 from, vec2 uv0, vec2 aside, mat4 view, mat4 proj, mat4 inv) {
	vec2 up = view[1].yz;                                    // the world's up as the camera sees it
	vec3 ray = vec3(0.0, 2.0 * up.x * up.y, 2.0 * up.y * up.y - 1.0);
	float along = ray.y * proj[1][1] * 0.5;                  // up the screen, for each unit the ray goes
	uv0.x += aside.x * proj[0][0] * 0.5;
	float was = 0.0, h = 0.07;         // height of the ray over the water: small steps first, then longer ones
	for (int i = 0; i < 9; i++) {
		float t = h / up.y;
		float v = uv0.y + along * t;
		if (v > 1.0) break;                                  // out of the picture
		float gap = (textureLod(depth_tex, vec2(uv0.x, v), 0.0).r * 2.0 - 1.0) * inv[2][2] + inv[3][2] - from.z - ray.z * t;
		if (gap > 0.0 && gap < t - was + 0.25) {
			float a = was, b = t;                            // between these two the ray met it
			for (int k = 0; k < 2; k++) {
				float m = (a + b) * 0.5;
				v = uv0.y + along * m;
				float g = (textureLod(depth_tex, vec2(uv0.x, v), 0.0).r * 2.0 - 1.0) * inv[2][2] + inv[3][2] - from.z - ray.z * m;
				if (g > 0.0) { b = m; gap = g; } else a = m;
			}
			if (gap < (b - a) + 0.45) {                      // (else it stands well before the ray: the near bank, a roof this side)
				// the higher a thing stands over the water, the softer it is drawn, and longer than it is wide
				vec2 at = vec2(uv0.x, uv0.y + along * b + aside.y * proj[1][1] * 0.5);
				vec2 soft = vec2(proj[0][0] * 0.5, proj[1][1] * 0.5) * vec2(0.012 + 0.014 * night_glow, 0.03 + 0.035 * night_glow) * (0.5 + min(b, 2.5));
				vec4 c = beside(at + soft * vec2(-1.0, 0.4), from.z + ray.z * b, inv) + beside(at + soft * vec2(1.0, -0.4), from.z + ray.z * b, inv);
				c += beside(at + soft * vec2(0.3, 1.3), from.z + ray.z * b, inv) + beside(at - soft * vec2(0.3, 1.3), from.z + ray.z * b, inv);
				if (c.a < 0.5) return vec4(0.0);
				c.rgb /= c.a;
				float flame = max(c.r, c.g) * smoothstep(0.02, 0.3, c.r - c.b);
				flame = night_glow * smoothstep(0.62, 0.95, flame);
				c.rgb = mix(vec3(dot(c.rgb, vec3(0.3, 0.59, 0.11))), c.rgb, 0.72 + 0.28 * flame);   // (water takes a little of the colour)
				return vec4(c.rgb * mix(vec3(1.0), vec3(1.5, 1.05, 0.62), flame), smoothstep(0.0, 4.0, c.a) * (1.0 - smoothstep(0.7, 3.1, b)) * (1.0 - smoothstep(0.88, 1.0, at.y)));
			}
		}
		was = t;
		h *= 1.56;
	}
	return vec4(0.0);
}
#endif
#include "shore.gdshaderinc"
global uniform vec4 sun_path;    // rgb the light of the low sun on the water (0: none), w where it lies across the picture
#include "sky_seen.gdshaderinc"
#include "water_look.gdshaderinc"
#include "beyond.gdshaderinc"
#include "wade.gdshaderinc"
varying float wave_ph;   // the clock of the waves here (it changes slowly from place to place: once a vertex is enough)
// Trace the reflected view back up through Look's tree and roof heights.
// Soft silhouettes need only the existing tile map, even on a wide river.
vec2 bank(vec2 p, vec2 slope, float height) {
	vec2 q = map_size - abs(map_size - abs(p - slope * height));   // (beyond the edge stand the trees of this side, as in a mirror: Outland)
	vec2 heights = texture(land_map, q / map_size).ba * 5.0;
	return smoothstep(vec2(height * 0.52), vec2(height + 0.24), heights);
}
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wave_ph = wave_clock(wp.xz, TIME, fine_detail);
	float amp = mix(0.028 * surf, 0.004, COLOR.g) * (1.0 + 0.55 * precipitation);
	vec2 rim = min(wp.xz, vec2(map_size) - wp.xz);
	amp *= smoothstep(0.0, 3.0, min(rim.x, rim.y));   // at the edge of the map it lies level with the water beyond (Outland)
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
		float gone = beyond(p, map_size);   // (the same water goes on beyond the edge of the map: Outland)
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
		vec3 c = water_body(d, flow);
		c *= 0.86 + 0.28 * mix(b.r, a.r, flow * 0.7);
		// a faint web of light on the surface (the strong one lies on the bed: ground.gdshader) and the paler lanes of the current
		bool flat_lens = PROJECTION_MATRIX[3][3] > 0.5;   // (not out of somebody's own eyes: Eyes; nor for the album)
		vec3 eye = flat_lens ? INV_VIEW_MATRIX[2].xyz : normalize(CAMERA_POSITION_WORLD - wp);
		vec2 q = flat_lens ? vec2(dot(INV_VIEW_MATRIX[0].xz, p), dot(normalize(INV_VIEW_MATRIX[2].xz), p)) : vec2(p.x - p.y, p.x + p.y) * 0.70711;   // (the ripples must not turn with the head)
		vec4 ripple = fine_detail > 0.5 ? texture(noise_tex, q * vec2(0.12, 0.8) + vec2(0.0, TIME * 0.042)) : b;   // thin bands of wind across the view
		float web = smoothstep(0.2, 0.0, b.g + a.g * 0.35) * (0.04 + 0.16 * smoothstep(1.6, 0.1, s));
		web *= 1.0 - pond * 0.8;
		float streak = 0.75 * smoothstep(0.5, 0.82, a.r + (b.r - 0.5) * 0.3) * flow * (1.0 - pond * 0.8) * (0.4 + rapid * 0.5) * (0.3 + 0.7 * smoothstep(0.42, 0.62, ripple.r));
		// foam: ragged lace at the waterline, crests rolling in from the sea, churn under the fall
		float lap = mix(0.075 + 0.05 * sin(TIME * 0.9 + p.x * 0.7 + 1.2), 0.015, flow);
		float lace = smoothstep(lap + 0.05, lap - 0.03, s + (b.r - 0.5) * 0.16 + (a.r - 0.5) * 0.08);
		float f = fract(s * 0.62 + TIME * 0.11 + (b.r - 0.5) * 0.5 + sin(p.x * 0.35) * 0.2);
		float roll = smoothstep(0.0, 0.03, f) * smoothstep(0.2, 0.05, f) * smoothstep(2.7, 0.7, s) * (1.0 - flow) * surf;
		roll *= smoothstep(0.28, 0.52, a.r) * smoothstep(0.02, 0.16, b.g + 0.05);
		lace *= mix(1.0, 0.12 + 0.6 * smoothstep(0.44, 0.66, a.r), flow) * (1.0 - pond * 0.6);   // a river only laps, here and there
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
			float born = smoothstep(0.0, 0.14, ph - wn);   // (it rises out of the sea: where one wave's number ends and the next begins there must be no step)
			back *= born;
			hollow *= born;
			c = mix(c, mix(c, shallow, 0.7) * 1.15, back * (0.3 + 0.35 * near) * strength * sea);
			c *= 1.0 - 0.26 * hollow * (0.4 + 0.6 * near) * strength * sea;
			// its crest whitens as it nears: first a broken line, then a ragged white edge with torn water behind it
			float crest = born * smoothstep(-0.03, 0.03, behind) * smoothstep(0.1 + 0.34 * near, 0.05, behind);
			float torn = smoothstep(0.02, 0.14, behind) * smoothstep(0.25 + 1.1 * near, 0.12, behind) * lacy;
			surf_w = max(crest * mix(lacy * 0.8, 1.0, near) * (0.34 + 0.66 * near), torn * sqrt(near)) * alive;
			// what is left of the one before lies at the edge as scraps
			surf_w = max(surf_w, smoothstep(0.5, 0.05, s + rag) * lacy * 0.55 * born * (1.0 - smoothstep(0.0, 0.5, ph - wn)) * step(w.z, 0.0));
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
		float ring_lit = 0.0;
		float open_sky = 1.0;
		vec4 shown = vec4(0.0);   // the bank in the water: rgb, how much of it
		float bare = 1.0;         // (and where nothing stands between the water and the clouds)
		if (fine_detail > 0.5) {
			vec2 slope = eye.xz / max(eye.y, 0.24);
			// Thin bands of wind break up the silhouettes along the view direction.
			vec2 bend = (ripple.ba - 0.5) * (0.52 + precipitation * 0.64) + g * 0.42;
			slope += bend * 0.46;
			vec2 base = p + bend;
			vec2 near_bank = max(bank(base, slope, 0.31) * vec2(0.4, 0.94), bank(base, slope, 0.87) * vec2(0.68, 1.0));
			vec2 far_bank = max(bank(base, slope, 1.55), bank(base, slope, 2.4) * 0.9);
			vec2 silhouette = max(near_bank, far_bank) * (1.0 - 0.35 * precipitation) * smoothstep(5.0, 1.5, gone);
			open_sky = 1.0 - max(silhouette.x, silhouette.y);
#ifdef MIRROR
			if (flat_lens && foam < 0.7 && high < 1.0) {   // (the photographs of the album are taken with another lens)
				shown = mirror(VERTEX, SCREEN_UV, bend * vec2(0.22, 0.42), VIEW_MATRIX, PROJECTION_MATRIX, INV_PROJECTION_MATRIX);
				bare = 1.0 - smoothstep(0.0, 0.5, shown.a) * clear;   // (however faintly the water shows it, it stands before the sky)
				shown.a *= clear * mix(0.8, 0.52 + 0.06 * night_glow, smoothstep(0.33, 0.61, eye.y)) * (1.0 - foam) * (1.0 - 0.45 * precipitation) * (1.0 - high) * thin;
				silhouette *= 1.0 - shown.a;
				open_sky = min(open_sky, 1.0 - shown.a);
			}
#endif
			c = mix(c, vec3(0.055, 0.19, 0.16), silhouette.x * 0.51);
			c = mix(c, vec3(0.23, 0.16, 0.12), silhouette.y * 0.55);
			float gold = 1.0 - smoothstep(0.28, 0.82, sun_key.y);
			float shine = max(0.0, dot(reflect(-eye, nw), sun_key.xyz));
			vec3 tint = mix(vec3(1.0, 0.96, 0.80), vec3(1.0, 0.55, 0.22), gold);
			light = sky_reflection * (0.035 + 0.16 * (1.0 - eye.y)) * (1.0 - night_glow);
			light += tint * sun_key.w * (0.13 * pow(shine, 5.0) + 0.62 * pow(shine, 48.0)) * ripple.r * (1.0 - 0.8 * cloud_light.a);   // (the low sun has a path of its own: sun_streak)
			light *= open_sky * (1.0 - foam) * (1.0 - 0.8 * pond) * (1.0 - 0.65 * precipitation);
		}
		c = mix(c, vec3(0.86, 1.0, 0.97), clamp(web + streak, 0.0, 0.75) * (1.0 - 0.85 * night_glow) * (1.0 - 0.7 * shown.a));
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
		if (p.x > wade_box.x && p.y > wade_box.y && p.x < wade_box.z && p.y < wade_box.w) {   // somebody wades here
			vec2 wade = wading(p);
			c = mix(c * (1.0 - 0.4 * wade.y), vec3(0.8, 0.93, 0.92), wade.x * 0.6);
			ring_lit = wade.x;
			shown.a *= 1.0 - 0.7 * max(wade.x, wade.y);   // (the mirror breaks on them)
		}
		c *= mix(vec3(1.0), vec3(0.62, 0.72, 0.76), precipitation);
		// the sky in the water: soft clouds, drifting, broken by the ripples; none where a house or a tree is mirrored
		vec3 above = vec3(0.0);
		float much = min(open_sky, bare) * (1.0 - foam) * smoothstep(0.02, 0.6, s) * thin * (1.0 - 0.6 * ring_lit);
		float cloud = 0.0;
		if (sky_clouds.w > 0.0 && fine_detail > 0.5) {
			vec2 at = flat_lens ? sky_over(p, SCREEN_UV, PROJECTION_MATRIX[0][0] / PROJECTION_MATRIX[1][1], INV_VIEW_MATRIX) : sky_real(-reflect(eye, nw));
			at += ((ripple.ba - 0.5) * 0.8 * (1.0 - 0.7 * high) + g * 0.5) * min(PROJECTION_MATRIX[0][0], 0.3);
			cloud = texture(noise_tex, at * 0.17 + sky_clouds.xy * 0.14).r * 0.68 + texture(noise_tex, at * 0.47 + sky_clouds.xy * 0.387).r * 0.32;
			cloud = smoothstep(0.59 - 0.3 * sky_clouds.z, 0.94 - 0.3 * sky_clouds.z, cloud);
			float shows = cloud * sky_clouds.w * (0.53 - 0.4 * eye.y) * much * (1.0 - cloud_light.a);
			c *= 1.0 - shows;
			above = cloud_light.rgb * shows;
		}
		// the hour of the low sun: lilac, rose and gold lie on the water
		if (cloud_light.a > 0.01) {
			vec4 l = water_low_sun(cloud, clamp(0.5 + (ripple.r - 0.5) * 0.9 * (1.0 - high) + g.y * 0.3, 0.0, 1.0));
			l.a *= cloud_light.a * much * (1.0 - 0.3 * pond);
			c *= 1.0 - l.a * (1.0 - 0.35 * cloud);
			above += l.rgb * l.a;
		}
		// after dark the water lies still and black, and the lights of the bank lie on it, broken by the ripples into soft glints
		// that come and go: close together in the middle of a light, few and scattered at its edge
		vec3 lit = vec3(0.0);
		if (night_glow > 0.02) {
			vec2 pe = vec2(-glim_dir.y, glim_dir.x);
			float al = dot(p, glim_dir), ac = dot(p, pe);
			vec2 way = (b.ba - 0.5) * 0.32;      // (no ripple lies quite straight)
			vec4 r1 = texture(noise_tex, vec2(ac * 0.17, al * 0.5) + way + vec2(TIME * 0.007, -TIME * 0.031));
			vec4 r2 = fine_detail > 0.5 ? texture(noise_tex, vec2(ac * 0.3 + 0.37, al * 0.78) - way.yx + vec2(-TIME * 0.011, TIME * 0.026)) : r1.grba;
			float slide = (r1.r - 0.5) * 0.4 + (r2.g - 0.5) * 0.26;                    // each one slides the light sideways
			vec4 gt = texture(glim_tex, (p + pe * slide) / glim_n);
			if (gone > 0.0) {   // that picture ends at the edge: the lamps fade out there, and the moon's path goes on (Glimmer._moon_path)
				vec2 m = p - vec2(map_size * 0.56, map_size - 2.0);
				float path = dot(m, pe) / 2.4;
				path = 0.4 * exp(-path * path) * smoothstep(-14.0, -4.0, dot(m, glim_dir)) * smoothstep(-11.0, -5.0, m.y) * smoothstep(14.0, 2.0, gone);
				gt = vec4(gt.rgb * smoothstep(1.6, 0.0, gone), path);
			}
			float facet = r1.g * 0.55 + r2.r * 0.45;
			float much = clamp(max(gt.r, gt.g) * 1.5, 0.0, 1.0);
			vec2 edge_ = mix(vec2(0.6, 0.52), vec2(0.38, 0.38), vec2(much, clamp(gt.a * 2.4, 0.0, 1.0)));
			vec2 dash = mix(vec2(0.24, 0.1) + 1.9 * smoothstep(edge_, edge_ + 0.26, vec2(facet)), vec2(0.9), high);
			// the lights lie on the water from the hour the lamps are lit until first light, not only in the dead of night;
			// a shower breaks them up but does not put them out
			float calm = (1.0 - foam) * mix(1.0, 0.5, precipitation) * smoothstep(0.1, 0.6, night_glow);
			lit = gt.rgb * mix(vec3(1.0), vec3(1.0, 0.66, 0.32), smoothstep(0.65, 0.85, min(gt.r, min(gt.g, gt.b)) / max(0.02, max(gt.r, max(gt.g, gt.b)))));   // (no lamp is white: they burn oil)
			lit *= dash.x * 2.5 * calm;
			lit += vec3(0.5, 0.66, 0.95) * gt.a * dash.y * 0.8 * smoothstep(0.35, 0.85, night_glow) * (1.0 - foam) * (1.0 - wetness) * (1.0 - flow);
		}
		ALBEDO = c * dim * (1.0 - shown.a);
		ALPHA = clamp(max(water_hides(s + full, flow) * thin, foam * 0.92 * mix(1.0, thin, 0.5)) + web * 0.2 * thin, 0.0, 1.0);
		ALPHA = mix(ALPHA, 1.0, shown.a) * beyond_haze(p, gone);
		ROUGHNESS = mix(0.2 + 0.1 * high, 0.7, foam);
		SPECULAR = (0.16 - 0.06 * high) * (1.0 - night_glow) * (1.0 - 0.85 * cloud_light.a);
		// sun and lamp glints that catch the bloom, and the path of the low sun
		if (fine_detail > 0.5 && night_glow < 0.9) {
			float sparks = water_sparks(q + (b.ba - 0.5) * vec2(2.2, 0.5));   // (no two rows of them alike)
			vec2 seen_at = (SCREEN_UV * 2.0 - 1.0) * vec2(1.0, sign(PROJECTION_MATRIX[1][1]));
			if (!flat_lens) seen_at = vec2(1.5 * atan(eye.x * sun_key.z - eye.z * sun_key.x, -dot(eye.xz, sun_key.xz)), 0.3);   // (how far beside the sun one looks)
			if (sun_path.r > 0.0) EMISSION = sun_path.rgb * sun_streak(seen_at, sparks, mix(ripple.r * 0.7 + b.r * 0.3, 0.35 + 0.3 * b.r, high), high) * much * (1.0 - 0.4 * pond);
			EMISSION += vec3(1.0, 0.95, 0.84) * smoothstep(1.27, 1.55, sparks) * smoothstep(0.48, 0.68, b.r) * (1.0 - foam) * (1.0 - wetness) * 0.4 * (1.0 - night_glow) * (1.0 - 0.6 * high) * (1.0 - pond * 0.7) * open_sky;
		}
		EMISSION += lit + light + above + shown.rgb * shown.a;
		ALPHA = max(ALPHA, ring_lit * 0.4);
		EMISSION += vec3(0.3, 0.38, 0.5) * (surf_w + 0.25 * ring_lit) * night_glow;   // the foam catches the moon
	}
}
