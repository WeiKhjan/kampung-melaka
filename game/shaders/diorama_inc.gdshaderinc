// Shared body of the world material: every building, prop, character and plant is drawn with it.
// Vertex colour = albedo (sRGB), UV = world units, UV2.x = material id, COLOR.a = 1 - wind sway.
// UV2.y < 0 on flat faces: their size, so that the light can roll over their rims (MB.edge_code).
// Each material branch sets  d    brightness of the pattern
//                            g    surface slope along (u, v), used to bend the normal so light catches the relief
//                            c / rough / spec / metal / em as needed.
// Fine detail is faded with seen(): 0 once a repeat gets smaller than about two pixels, so nothing shimmers.
global uniform float night_glow;
global uniform vec4 sun_key;   // xyz towards the sun in world space, w unobscured daylight
uniform float fire_on = 1.0;   // 0 in MB.mat_cold, which Fx puts on the fire surface of a workplace whose fires are out
global uniform float wind_power;
global uniform float wetness;
global uniform float fine_detail;   // 0 in the Saver setting: skips the weathering that costs extra noise
global uniform vec3 sky_reflection;   // the colour of the air at this hour (DaySky): what smooth things show of the sky
global uniform vec4 season;        // the year (scripts/year.gd): x wet months, y dry months, z flowers out for a feast
#include "damp.gdshaderinc"
#include "sky_seen.gdshaderinc"
uniform sampler2D land_map : repeat_disable, filter_linear, hint_default_black;   // G = lamplight (scripts/look.gd)
uniform sampler2D dusk_map : repeat_disable, filter_linear, hint_default_white;    // how much of that lamplight is lit already (scripts/day_lamps.gd)
uniform sampler2D lit_map : repeat_disable, filter_nearest, hint_default_white;    // R: the lamps of the building that stands here
uniform sampler2D path_map : repeat_disable, filter_linear, hint_default_white;    // A: how new the building is that stands here (scripts/look.gd)
uniform float map_size = 48.0;   // tiles along one side of the land, set by Look
uniform vec3 lawn = vec3(0.2, 0.31, 0.11);   // the grass of this land, as ground.gdshader draws it on the whole (Look)
varying flat float v_mat;
varying flat vec3 v_rim;   // kind of flat face (1 rectangle, 2 strip, 3 disc; 0 = not flat), its size along u and v
varying flat float v_id;   // 0..1, one number per building: no two roofs have weathered alike
varying flat float v_night; // how far the lamps burn: night_glow, and 0 in a house whose lamps nobody has lit yet
varying flat vec2 v_old;   // leaf and wood of a building: how old it is, 0 new .. 1; how far it looks away from the sun
varying float v_lamp;      // lamplight reaching this spot from the houses around it
varying vec3 v_wp;      // world position before the wind moves it, so patterns never swim
#ifdef SEE_HOLE
#include "see_way.gdshaderinc"
uniform float see_fade[64];    // a building: how far each of its parts has gone (their numbers are in CUSTOM0: SeeParts)
varying flat float v_gone;
#endif

float hash21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1, 0)), f.x), mix(hash21(i + vec2(0, 1)), hash21(i + vec2(1, 1)), f.x), f.y);
}
// value noise with its exact slope: (value, d/dx, d/dy)
vec3 dnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	vec2 du = 6.0 * f * (1.0 - f);
	float a = hash21(i), b = hash21(i + vec2(1, 0)), c = hash21(i + vec2(0, 1)), e = hash21(i + vec2(1, 1));
	float k = a - b - c + e;
	return vec3(a + (b - a) * u.x + (c - a) * u.y + k * u.x * u.y, du * (vec2(b - a, c - a) + k * u.yx));
}
// The nearest of the points strewn one to a cell: (the way to it, its distance squared, its number). Pebbled leather, hammer marks.
vec4 cells(vec2 p) {
	vec2 i = floor(p - 0.5), f = p - i;   // the four squares about it are enough: no point lies near the edge of its own
	vec4 best = vec4(0.0, 0.0, 9.0, 0.0);
	for (int y = 0; y <= 1; y++) for (int x = 0; x <= 1; x++) {
		vec2 o = vec2(float(x), float(y));
		float h = hash21(i + o);
		vec2 to = o + vec2(h, fract(h * 37.7)) * 0.64 + 0.18 - f;
		float dd = dot(to, to);
		if (dd < best.z) best = vec4(to, dd, h);
	}
	return best;
}
// Noise along a line with its slope: strands of hair, rings of the wheel. (hash21 beats every few squares in a row; this does not.)
float hash11(float p) { p = fract(p * 0.1031); p *= p + 33.33; p *= p + p; return fract(p); }
vec2 rows(float x) {
	float i = floor(x), f = x - i, a = hash11(i), b = hash11(i + 1.0);
	return vec2(mix(a, b, f * f * (3.0 - 2.0 * f)), (b - a) * 6.0 * f * (1.0 - f));
}
// One short hair to a square, pointing toward higher y: (how light, slope across, its number)
vec3 hairs(vec2 p) {
	float col = floor(p.x);
	p.y += hash21(vec2(col, 3.0));                     // no two begin side by side
	float x = p.x - col - 0.5, t = fract(p.y);
	float body = max(1.0 - 4.0 * x * x, 0.0) * t * (1.0 - smoothstep(0.55, 1.0, t)) * 1.7;   // dark at the root, thin at the tip
	return vec3(body, x, hash21(vec2(col, floor(p.y))));
}
// how visible a pattern repeating `freq` times per unit is, given the pixel size in world units
float seen(float freq, float px) { return 1.0 - smoothstep(0.22, 0.5, freq * px); }

#ifdef HANGING
uniform vec4 hang = vec4(0.0);   // dip, sway, inverse free span, load bias
#endif
#ifdef GRAVE
// An opening in the ground without cutting the ground (scripts/burial.gd): whatever lies below its mouth is drawn where the eye sees
// it, but laid flat along the line of sight just above the grass, and only within the mouth. So it has depth from every side.
uniform mat4 grave_in = mat4(1.0);          // from the world to the opening: its middle, on the ground
uniform vec2 grave_half = vec2(0.13, 0.29);
uniform float grave_deep = 0.21;
const float LIP = 0.03;                     // its mouth lies so high above the ground (ModelsBurial.LIP)
varying vec3 v_open;                        // where on the mouth it is seen, and how high above it or below
#endif
#include "res://shaders/wind_sway.gdshaderinc"

void vertex() {
#ifdef BLOOM
	// flowers set out for a feast (Year): each plant comes up in its own time as the day nears, and goes after it
	VERTEX *= smoothstep(INSTANCE_CUSTOM.x, INSTANCE_CUSTOM.x + 0.4, season.z);
#endif
#ifdef HANGING
	// Match Gorge.foot, with both masts pinned at Gorge.ANCHOR.
	float u = clamp((VERTEX.x - 0.42) * hang.z, 0.0, 1.0);
	float free = 4.0 * u * (1.0 - u);
	VERTEX.y += hang.x * free * (1.0 + hang.w * (2.0 * u - 1.0));
	VERTEX.z += hang.y * free;
#endif
	v_mat = UV2.x;
	v_rim = vec3(0.0);
	if (UV2.y <= -4194304.0) {
		float e = -UV2.y;
		float q = floor(e / 4194304.0);
		e -= q * 4194304.0;
		float a = floor(e / 2048.0);
		vec2 ab = vec2(a, e - a * 2048.0) / 2047.0;
		v_rim = vec3(q, ab * ab * 8.0);
	}
	v_wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
#ifdef SEE_HOLE
	v_gone = 0.0;
	if (see_haze.y > 0.0) {
		v_gone = hazed(MODEL_MATRIX[3].xyz, map_size);
	}
	// (only in the player's own flat view: its shadow stays, and it stands in the photographs of the album, taken from elsewhere)
	if (PROJECTION_MATRIX[3][3] > 0.5 && dot(INV_VIEW_MATRIX[2].xyz, see_dir) > 0.9995) {
		if (see_crown.w < 0.5) {
			v_gone = see_fade[int(CUSTOM0.r * 255.0 + 0.5)];
		} else if (see_at.w > 0.02) {
			v_gone = max(v_gone, crown_gone(MODEL_MATRIX[3].xyz, length(MODEL_MATRIX[1].xyz)));
		}
	}
#endif
	v_id = hash21(floor(NODE_POSITION_WORLD.xz * 4.0 + 0.5) * 0.37 + 1.7);
	v_old = vec2(0.0);
	// (the land's buildings stand on the corners of its tiles: whatever else is of wood or leaf is neither old nor new)
	if ((UV2.x < 2.5 && UV2.x > 0.5 || UV2.x == 13.0) && dot(abs(NODE_POSITION_WORLD.xz - floor(NODE_POSITION_WORLD.xz + 0.5)), vec2(1.0)) < 0.002) {
		v_old.x = (1.0 - textureLod(path_map, (MODEL_MATRIX * vec4(0.5, 0.0, 0.5, 1.0)).xz / map_size, 0.0).a) * (0.85 + 0.35 * v_id);
		v_old.y = smoothstep(0.02, 0.6, dot(normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz), vec3(0.86, 0.0, -0.5)));   // (the sun goes round the -x side: Sky)
	}
	v_lamp = night_glow > 0.01 ? textureLod(land_map, v_wp.xz / map_size, 0.0).g * textureLod(dusk_map, v_wp.xz / map_size, 0.0).r * night_glow : 0.0;
	v_night = night_glow > 0.01 && UV2.x > 5.5 && UV2.x < 6.5 ? night_glow * textureLod(lit_map, v_wp.xz / map_size, 0.0).r : night_glow;
	wind_sway(VERTEX, NORMAL, v_wp, mat3(MODEL_MATRIX), UV, UV2, 1.0 - COLOR.a, TIME, wind_power);
#ifdef DIORAMA_LEAF
	if (PROJECTION_MATRIX[3][3] < 0.5) {   // (out of somebody's eyes, Eyes: what is right before them they bend aside)
		vec3 off = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD;
		float d = length(off);
		if (d < 0.5) {
			mat3 m = mat3(MODEL_MATRIX);
			VERTEX += ((off / max(d, 0.01) * vec3(1.0, 0.4, 1.0) * (0.5 - d)) * m) / vec3(dot(m[0], m[0]), dot(m[1], m[1]), dot(m[2], m[2]));
		}
	}
#endif
#ifdef GRAVE
	vec3 low = (grave_in * vec4(v_wp, 1.0)).xyz;
	v_open = vec3(low.xz, low.y);
	vec3 eye = PROJECTION_MATRIX[3][3] > 0.5 ? INV_VIEW_MATRIX[2].xyz : normalize(CAMERA_POSITION_WORLD - v_wp);
	float k = 0.07;   // (a little nearer, before the blades of grass that stood there)
	if (low.y < LIP - 0.0005) {
		vec3 to = mat3(grave_in) * eye;
		float up = (LIP - 0.008 * clamp((LIP - low.y) / (LIP + grave_deep), 0.0, 1.0) - low.y) / max(0.001, to.y);   // (what lies deeper stays behind)
		v_open.xy += to.xz * up;
		k += up;
	}
	VERTEX += inverse(mat3(MODEL_MATRIX)) * eye * k;
#endif
}

void fragment() {
#ifdef SEE_HOLE
	// a fine still grain (interleaved gradient noise) while it comes and goes, instead of a visible grid
	if (v_gone > 0.0 && v_gone > fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) * 0.98 + 0.01) {
		discard;
	}
#endif
	vec3 c = COLOR.rgb;
#ifdef GRAVE
	if (v_open.z < LIP - 0.001) {
		if (any(greaterThan(abs(v_open.xy), grave_half))) {
			discard;
		}
		c *= mix(1.0, 0.72, smoothstep(0.0, grave_deep * 0.8, -v_open.z));   // the light does not reach far down
	}
#endif
	vec2 uv = UV;
	vec3 n0 = normalize(NORMAL);
	vec3 up_v = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	float up = dot(n0, up_v);
#ifdef GRAVE
	vec3 true_v = (VIEW_MATRIX * vec4(v_wp, 1.0)).xyz;   // (where it is, not where it is laid)
	vec3 dpx = dFdx(true_v), dpy = dFdy(true_v);
#else
	vec3 dpx = dFdx(VERTEX), dpy = dFdy(VERTEX);
#endif
	vec2 dux = dFdx(uv), duy = dFdy(uv);
	float px = max(0.00001, max(length(dux), length(duy)));
	float bend = length(fwidth(NORMAL));         // > 0 on round things (posts, trunks, jars)
	float day = 1.0 - night_glow * 0.8;
	vec3 key = mat3(VIEW_MATRIX) * sun_key.xyz;

	float d = 1.0;
	vec2 g = vec2(0.0);
	float rough = 0.9;
	float metal = 0.0;
	float spec = 0.18;
	float shine = 0.0;       // strength of reflected sky and ground
	float rim = 0.1;         // soft light edge on round shapes
	float coat = 0.0;        // a thin clear layer over the stuff: glaze, lacquer, polish, the water that stands on it after rain
	vec3 em = vec3(0.0);

#ifdef DIORAMA_LEAF
	// foliage: dabs of light and dark leaves, sun glowing through
	bool soft = UV2.y > 1.5;   // one of the many small leaves, blades and petals of a round plant (scripts/green.gd)
	float dab;
	if (soft) {
		// It is lit as the body it grows on, whichever side of it is seen: the light rolls over the whole plant.
		if (!FRONT_FACING) { n0 = -n0; up = -up; }
		dab = smoothstep(0.1, 1.0, uv.y);
		d = 0.95 + 0.09 * dab - 0.07 * (1.0 - smoothstep(0.0, 0.14 + px, abs(uv.x))) * seen(3.0, px);
	} else {
	float leaf_seen = seen(9.0, px);
	vec3 a1 = dnoise(uv * vec2(9.0, 7.0));
	float fine = 0.5;
	if (fine_detail > 0.5 && px < 0.021) {
		fine = mix(0.5, vnoise(uv * vec2(24.0, 17.0) + 3.7), seen(24.0, px));
	}
	dab = smoothstep(0.35, 0.68, a1.x * 0.62 + fine * 0.38);
	d = mix(0.92, mix(0.8, 1.1, dab), 0.35 + 0.65 * leaf_seen);
	g = -a1.yz * 0.28 * leaf_seen;
	// Single blades have a central vein and pairs of ribs sweeping up toward the tip.
	if (UV2.y > 0.5 && fine_detail > 0.5 && px < 0.05) {
		float across = abs(uv.x);
		float midrib = 1.0 - smoothstep(0.003, 0.02 - 0.012 * uv.y + px, across);
		float rib = abs(fract(uv.y * 16.0 - across * (3.5 + uv.y) + a1.x * 0.18) - 0.5);
		float veins = seen(16.0, px) * (1.0 - smoothstep(0.0, 0.15 + px * 8.0, rib));
		// Broad blades have a pale spine and fine parallel ribs, with less mottling between them.
		d = mix(d, 0.95, 0.42);
		d *= 1.0 + 0.28 * midrib * leaf_seen + 0.13 * veins;
		c *= mix(vec3(1.0), vec3(1.35, 1.07, 0.94), midrib * leaf_seen);
	}
	}
	// the year: what is green deepens in the wet months and pales toward gold in the dry ones, the grass more than
	// the crowns. Flowers and fruit keep their colours, and so does the rice (v_mat 101: its colour tells its growth).
	float leafy = clamp((c.g - max(c.r, c.b)) * 7.0, 0.0, 1.0) * step(v_mat, 100.5);
	c *= mix(vec3(1.0), vec3(0.8, 0.95, 0.9), season.x * leafy);
	c = mix(c, c * vec3(1.24, 1.05, 0.7), season.y * leafy * mix(1.0, 0.42, smoothstep(0.2, 1.1, v_wp.y)));
	float patchy = vnoise(v_wp.xz * 0.55 + v_wp.y * 0.3);
	vec3 patch_ = mix(vec3(0.64, 0.83, 1.07), vec3(1.11, 1.04, 0.78), patchy * 0.65 + dab * 0.35);
	c *= soft ? mix(vec3(1.0), patch_, 0.12 + 0.6 * leafy) : patch_;   // (petals keep their colour clean)
	c *= mix(0.9, 1.06, smoothstep(0.0, 1.7, v_wp.y));    // the crowns take the sun, the undergrowth stays in shade
	// A cool, dense base with a lighter olive tint at the tips. Leave petals and rice alone.
	vec3 tint = mix(vec3(0.064, 0.16, 0.105), vec3(0.65, 0.63, 0.27), dab * 0.6 + patchy * 0.4);
	c = mix(c, tint, leafy * 0.19);
	rough = mix(0.83, 0.7, dab); spec = 0.14; rim = 0.1;
	BACKLIGHT = c * vec3(0.33, 0.29, 0.13) * (0.64 + 0.36 * dab);
	// Thin grass and reeds transmit much more light than the dense crowns above.
	float blade = 1.0 - smoothstep(0.18, 0.48, v_wp.y);
	em += c * vec3(0.32, 0.29, 0.18) * blade * day;
	if (soft) em += c * vec3(0.16, 0.16, 0.11) * day * (1.0 - blade);   // light finds its way in between small leaves
#else
	int m = int(v_mat + 0.5);
	if (m == 54) { coat = 0.55; m = 2; }   // polished wood: timber under oil and wax
	if (m > 22) {
		// ---------- the fine surfaces (docs/SURFACES.md): what people wear, carry, keep and eat ----------
		// Each has a structure seen close, a broader unevenness that is left when the structure has faded, and the same
		// brightness near and far. The Saver setting keeps the structure and drops the second and third noise.
		bool rich = fine_detail > 0.5;
		if (m <= 25) { // handwoven cloth: warp and weft, slubs, a soft nap. 23 plain, 24 striped, 25 checked
			float bs = seen(20.0, px), ts = seen(100.0, px);
			float warp = 0.5, weft = 0.5;
			if (bs > 0.0) {
				weft = mix(0.5, vnoise(vec2(uv.x * 2.3 + 5.0, uv.y * 19.0)), bs);
				if (rich && px < 0.012) warp = mix(0.5, rows(uv.x * 21.0 + weft).x, bs);   // (a line of noise: half the price of a field of it)
			}
			float over = 0.5;
			d = 1.0 + (warp - 0.5) * 0.28 + (weft - 0.5) * 0.32;
			g = vec2(warp - 0.5, weft - 0.5) * 0.3;
			if (ts > 0.0) {
				vec2 q = uv * 118.26 + (vec2(weft, warp) - 0.5) * 1.3;      // beaten up by hand: no thread runs quite straight
				vec2 cell = floor(q), f = q - cell - 0.5;
				over = mod(cell.x + cell.y, 2.0);                          // 1 = the warp (along v) lies on top here
				float across = mix(f.y, f.x, over), along = mix(f.x, f.y, over);
				float yarn = hash21(vec2(mix(cell.y, cell.x, over), over * 7.0 + 2.0));
				float body = 1.0 - 2.4 * across * across - 1.1 * along * along;
				float clean = 1.0 - 0.45 * smoothstep(0.6, 0.92, min(c.r, min(c.g, c.b)));   // white cloth stays white
				d *= 1.0 + (mix(0.82, 1.08, body) - 1.0 + (yarn - 0.5) * 0.22) * ts * clean;
				g -= mix(vec2(along * 0.12, across * 0.38), vec2(across * 0.38, along * 0.12), over) * ts;
				over = mix(0.5, over, ts);
			}
			if (m > 23) {
				// The second colours are the cloth's own, bleached and dyed twice: whatever it is worn with still suits it.
				vec3 pale = mix(c, vec3(0.98, 0.92, 0.78), 0.52);
				vec3 deep = c * mix(vec3(0.42, 0.44, 0.52), vec3(0.34, 0.44, 0.62), smoothstep(0.5, 0.85, min(c.r, min(c.g, c.b))));
				vec2 k = m == 24 ? vec2(uv.x * 9.044, 0.0) : uv * 7.235;
				float w = px * 13.0;
				vec2 x = abs(fract(k) - 0.5);                              // 0 in the middle of a lane, 0.5 between two
				vec2 broad = 1.0 - smoothstep(vec2(0.15 - w * 0.5), vec2(0.15 + w * 0.5 + 0.01), x);
				vec2 pin = 1.0 - smoothstep(vec2(0.022), vec2(0.03 + w), abs(x - 0.33));
				vec2 hair = 1.0 - smoothstep(vec2(0.02), vec2(0.028 + w), abs(x - 0.05));
				float ls = seen(22.0, px), ps = seen(52.0, px);
				if (m == 24) {
					float up_top = mix(0.7, 1.0, over);                    // the weft, in the plain colour, crosses the stripes
					c = mix(c, deep, broad.x * 0.72 * ls * up_top);
					c = mix(c, pale, max(pin.x, hair.x * 0.85) * ps * up_top);
				} else {
					// where two lanes of the same dye cross, the cloth is darkest; elsewhere warp and weft mix thread by thread
					float side = mix(0.24, 0.76, over);
					float dk = mix(broad.y, broad.x, side), lt = mix(pin.y, pin.x, side);
					c = mix(c, deep, dk * 0.8 * ls);
					c = mix(c, pale, lt * 0.9 * ps);
				}
			}
			rough = 0.95; spec = 0.1; rim = 0.16;
		} else if (m == 26) { // silk: a close twill with a lustre that slides over the folds
			float ts = seen(74.0, px);
			float slub = 0.5;
			if (rich) slub = mix(0.5, vnoise(vec2(uv.x * 3.1, uv.y * 27.0)), seen(27.0, px));
			float tw = fract((uv.x + uv.y) * 74.0 + slub) - 0.5;
			float sheen = vnoise(uv * vec2(9.0, 3.5) + 3.0);                // where the cloth was pressed it answers the light differently
			d = 0.94 + 0.1 * sheen + (slub - 0.5) * 0.16 + (0.0833 - tw * tw) * 1.3 * ts;
			g = vec2(-tw * 0.36 * ts) + vec2(sheen - 0.5, slub - 0.5) * vec2(0.24, 0.2);
			rough = mix(0.67, 0.5, sheen); spec = 0.28; shine = 0.035; rim = 0.26;
		} else if (m == 27) { // hair combed along v, loose strands catching the sun
			float lock_ = rows(uv.x * 24.0 + uv.y * 0.6).x;
			vec2 s = mix(vec2(0.5, 0.0), rows(uv.x * 64.0 + lock_ * 2.0), seen(56.0, px));
			float fine = 0.5;
			if (rich && px < 0.004) fine = mix(0.5, rows(uv.x * 170.0 + lock_ * 3.0).x, seen(130.0, px));
			float strand = clamp(0.5 + (s.x - 0.5) * 0.63 + (fine - 0.5) * 0.86 + (lock_ - 0.5) * 0.12, 0.0, 1.0);
			d = 0.68 + 0.64 * strand;
			g = vec2(s.y * 0.24 + (lock_ - 0.5) * 0.09, 0.0);
			float lit = smoothstep(-0.25, 0.95, dot(n0, key)) * sun_key.w;
			c += vec3(0.046, 0.037, 0.032) * strand * (0.24 + lit * strand);
			rough = mix(0.8, 0.63, strand); spec = 0.16; rim = 0.13;
		} else if (m == 28) { // fur and hide: short fine hairs, all lying toward higher v, and a sheen that wanders over them
			float hs = seen(52.0, px);
			float lay = vnoise(uv * 5.0);
			float tip = 0.42, slope = 0.0;
			if (hs > 0.0) {
				vec2 q = vec2(uv.x * 62.0 + (lay - 0.5) * 3.0 + uv.y * 4.0, uv.y * 9.0);
				vec3 a = hairs(q), b = rich ? hairs(q * vec2(1.0, 1.3) + vec2(0.5, 7.4)) : vec3(0.4, 0.0, 0.5);   // a second coat between the first
				vec3 k = a.x > b.x ? a : b;
				tip = mix(0.42, k.x * (0.8 + 0.4 * k.z), hs); slope = k.y * hs;
			}
			d = 0.84 + 0.3 * tip + (lay - 0.5) * 0.07;
			c *= mix(vec3(0.96, 0.97, 1.0), vec3(1.05, 1.02, 0.95), tip);
			g = vec2(slope * 0.3 + (lay - 0.5) * 0.12, 0.0);
			float band = 1.0 - smoothstep(0.0, 0.4, abs(up - 0.45 + (lay - 0.5) * 0.5));
			em = c * band * (0.05 + 0.2 * tip) * (0.2 + 0.8 * day);
			rough = 0.8; spec = 0.2; rim = 0.34;
		} else if (m <= 30) { // lapped rows, their tips toward lower v. 29 feathers with shaft and barbs, 30 scales
			vec2 q = uv * vec2(22.0, 15.0);
			float fs = seen(34.0, px);
			float row = floor(q.y), fr = q.y - row;
			float x = (fract(q.x + 0.5 * mod(row, 2.0)) - 0.5) * 2.0;
			float tip = 0.62 * x * x;
			if (fr < tip) {   // below the round tip of this one lies the one under it
				row -= 1.0; fr += 1.0;
				x = (fract(q.x + 0.5 * mod(row, 2.0)) - 0.5) * 2.0;
				tip = 0.62 * x * x;
			}
			float id = hash21(vec2(floor(q.x + 0.5 * mod(row, 2.0)), row));
			float cover = 1.0 + 0.62 * (1.0 - abs(x)) * (1.0 - abs(x)) - fr;   // to the edge of the row that lies over it
			float lip = 1.0 - smoothstep(0.0, 0.3, fr - tip);
			float shade_ = 1.0 - smoothstep(0.0, 0.5, cover);
			d = 1.0 + (0.045 + (id - 0.5) * 0.2 - 0.44 * shade_ + 0.16 * lip) * fs;
			g = vec2(-x * 0.5, 0.5 - 0.7 * (1.0 - lip)) * fs;
			if (m == 29) {
				float ss = seen(60.0, px);
				float shaft = 1.0 - smoothstep(0.03, 0.09 + px * 22.0, abs(x));
				d *= 1.0 + 0.16 * shaft * fs;
				if (rich) {
					float barb = fract(fr * 5.0 - abs(x) * 2.6 + id) - 0.5;
					d *= 1.0 + (0.0833 - barb * barb) * 1.5 * ss;
				}
				c *= mix(vec3(1.0), mix(vec3(0.94, 0.97, 1.03), vec3(1.05, 1.01, 0.95), id), fs);
				rough = 0.7; spec = 0.28; rim = 0.26;
			} else {
				c *= mix(vec3(1.0), mix(vec3(0.9, 0.98, 1.08), vec3(1.08, 1.02, 0.92), id), fs);
				rough = 0.3; spec = 0.6; shine = 0.24; rim = 0.3;
			}
		} else if (m == 31) { // leather, and the skin of a drum: a fine pebbled grain, a few faint creases, darker where the edges wear
			float broad = vnoise(uv * 4.0);
			float cs = seen(100.0, px);
			float pale = smoothstep(0.45, 0.8, dot(c, vec3(0.3, 0.55, 0.15)));   // a scraped skin is smoother than a tanned one
			float deep = mix(1.0, 0.45, pale);
			d = 0.99 + (broad - 0.5) * 0.1;
			if (cs > 0.0) {
				vec4 k = cells(uv * 100.0);
				d *= 1.0 + (0.05 - k.z * 0.3 + (k.w - 0.5) * 0.07) * cs * deep;
				g = k.xy * 0.3 * cs * deep;
			}
			if (rich && px < 0.02) {
				vec3 b = dnoise(uv * vec2(7.0, 12.0) + 4.0);                    // the slope keeps a crease equally thin everywhere
				float crease = 1.0 - smoothstep(0.02, 0.09 + px * 12.0, abs(b.x - 0.5) / (0.2 + length(b.yz)));
				d *= 1.0 - 0.1 * crease * smoothstep(0.35, 0.6, broad) * seen(15.0, px) * deep;
			}
			float turn = 1.0 - clamp(dot(n0, VIEW), 0.0, 1.0);
			d *= 1.0 - 0.22 * turn * turn;
			if (v_rim.x > 0.5 && v_rim.x < 1.5) { vec2 to = min(uv, v_rim.yz - uv); d *= mix(0.8, 1.0, smoothstep(0.0, 0.02, min(to.x, to.y))); }
			c *= mix(vec3(0.98, 0.98, 1.0), vec3(1.03, 1.0, 0.95), broad);
			rough = mix(0.59, 0.8, pale); spec = 0.23; shine = 0.05 * deep; rim = 0.14;
		} else if (m == 32) { // unglazed clay: fine shallow rings of the wheel, grit, and the clouds left by the fire
			vec2 q = v_rim.x > 2.5 ? vec2(0.0, length(uv)) : uv;
			float cloud = vnoise(uv * 2.6 + 1.7);
			vec2 s = mix(vec2(0.5, 0.0), rows(q.y * 72.0 + cloud * 1.6), seen(62.0, px));
			float grit = 0.5;
			if (rich && px < 0.009) grit = mix(0.5, vnoise(uv * 76.0), seen(70.0, px));
			d = 0.99 + (s.x - 0.5) * 0.09 + (grit - 0.5) * 0.17;
			c *= mix(vec3(0.89, 0.89, 0.92), vec3(1.05, 1.01, 0.97), smoothstep(0.05, 0.75, cloud));
			g = vec2(0.0, s.y * 0.12);
			rough = 0.88; spec = 0.2; rim = 0.16;
		} else if (m == 33) { // bamboo and cane: long fibres and nodes. Round: one culm along v. Flat: split culms side by side along u
			bool culm = bend > 0.006 && (v_rim.x < 0.5 || v_rim.x > 2.5);
			vec2 q = culm ? uv.yx : uv;
			float ss = culm ? 0.0 : seen(13.0, px);
			float lane = culm ? 0.0 : floor(q.y * 13.0), fv = q.y * 13.0 - lane - 0.5;
			float id = culm ? 0.5 : hash21(vec2(lane, 4.0));
			float x = q.x * (culm ? 5.2 : 3.0) + id * 9.0;
			float sec = floor(x);
			x += (hash21(vec2(sec, lane)) - 0.5) * 0.24;
			float nd = (fract(x) - 0.5) / (culm ? 5.2 : 3.0);                             // distance to the node, in units
			float ns = seen(16.0, px);
			float ring_ = (1.0 - smoothstep(0.002, 0.005 + px, abs(nd))) * ns;
			float swell = (1.0 - smoothstep(0.004, 0.022, abs(nd))) * ns;
			float fib = 0.5;
			if (px < 0.008) fib = mix(0.5, vnoise(vec2(q.x * 3.0 + id * 9.0, q.y * 74.0)), seen(60.0, px));
			float tone = rich ? vnoise(vec2(q.x * 2.1 + id * 17.0, q.y * 5.0)) : 0.5;
			d = 0.96 + (fib - 0.5) * 0.3 + (tone - 0.5) * 0.16 + swell * 0.16 - ring_ * 0.58 + (id - 0.5) * 0.2 * ss;
			c *= mix(vec3(0.86, 1.0, 0.8), vec3(1.08, 1.0, 0.92), smoothstep(0.1, 0.75, tone * 0.7 + fract(id * 5.3) * 0.3));
			c *= mix(vec3(1.0), vec3(1.1, 1.05, 0.92), swell);
			vec2 slope = vec2(-sign(nd) * swell * (1.0 - ring_) * 0.75, 0.0);
			if (!culm) {
				d *= 1.0 + (0.1 - 0.62 * smoothstep(0.34, 0.5, abs(fv))) * ss;
				slope.y = -fv * 1.5 * ss;
			}
			g = culm ? slope.yx : slope;
			rough = mix(0.72, 0.57, fib); spec = 0.26; shine = 0.05; rim = 0.16;
		} else if (m == 50) { // bark: long ridges split by furrows, plates across them, lichen. A sawn face (a disc) shows its year rings
			float bs = seen(26.0, px);
			if (v_rim.x > 2.5) {
				float r = length(uv), way = vnoise(uv * 9.0);
				vec2 s = mix(vec2(0.5, 0.0), dnoise(vec2(r * 74.0 + way * 2.4, 0.5)).xy, seen(66.0, px));
				float split = 1.0 - smoothstep(0.03, 0.12, abs(fract(atan(uv.y, uv.x) * 0.955 + 0.13 * way) - 0.5) + 0.02 / (r * 14.0 + 0.1));
				d = 0.9 + 0.3 * s.x - 0.3 * split * smoothstep(0.01, 0.05, r) * bs;
				c *= mix(vec3(0.94, 0.86, 0.76), vec3(1.04, 1.02, 0.98), smoothstep(0.0, 0.5, s.x * 0.5 + r * 5.0));
			} else {
				float way = vnoise(uv * vec2(5.0, 2.2) + 2.0);
				d = 0.96;
				if (bs > 0.0) {   // (from afar only the tint is left)
					float bend = vnoise(uv * vec2(17.0, 6.0) + 7.0);
					float x = uv.x * 13.0 + way * 3.4 + bend * 1.1;
					float strip = floor(x), f = x - strip - 0.5;
					float id = hash21(vec2(strip, 5.0));
					float y = uv.y * (2.6 + 1.8 * id) + id * 7.0 + bend * 0.5 + f * (id - 0.5) * 0.9;   // (the cracks run askew)
					float plate = fract(y) - 0.5;
					float furrow = smoothstep(0.26, 0.5, abs(f));
					float across = smoothstep(0.38, 0.5, abs(plate)) * smoothstep(0.25, 0.75, hash21(vec2(strip, floor(y + 0.5) + 3.0)));   // some are only begun
					float fibre = 0.5;
					if (rich && px < 0.012) fibre = mix(0.5, vnoise(vec2(uv.x * 58.0 + way * 6.0, uv.y * 9.0)), seen(58.0, px));
					float lone = hash21(vec2(strip, floor(y)));
					d = 0.96 + (fibre - 0.5) * 0.3 + (0.1 + (lone - 0.5) * 0.22 - 0.5 * max(furrow, across * 0.6)) * bs;
					g = vec2(-f * 0.5 * furrow, -plate * 0.45 * across) * bs;
					c *= mix(vec3(0.94, 0.97, 1.0), vec3(1.06, 1.0, 0.93), mix(0.5, lone, bs));
				}
				c = mix(c, c * vec3(0.8, 0.94, 0.72) + vec3(0.02, 0.035, 0.015), smoothstep(0.6, 0.85, way) * 0.7);   // lichen where the rain runs
			}
			rough = 0.92; spec = 0.14; rim = 0.12;
		} else if (m == 51) { // the stem of a palm: a scar all round for every leaf it has dropped, with fine cracks between
			float ps = seen(12.0, px);
			float way = vnoise(vec2(uv.x * 7.0, uv.y * 3.0));
			float t = uv.y * 12.0 + (way - 0.5) * 0.58;
			float ring = floor(t), f = t - ring;
			float id = hash21(vec2(ring, 9.0));
			float scar = (1.0 - smoothstep(0.0, 0.17, f)) + smoothstep(0.93, 1.0, f);
			float crack = 0.5;
			if (rich && px < 0.012) crack = mix(0.5, vnoise(vec2(uv.x * 52.0 + id * 9.0, uv.y * 13.0)), seen(52.0, px));
			d = 0.98 + (crack - 0.5) * 0.41 + (0.04 - 0.32 * scar + 0.08 * smoothstep(0.5, 0.92, f) + (id - 0.5) * 0.14) * ps;
			g = vec2(0.0, (scar * 0.4 - 0.09) * ps);
			c *= mix(vec3(0.84, 0.89, 0.84), vec3(1.07, 1.0, 0.91), way);
			rough = 0.9; spec = 0.16; rim = 0.16;
		} else if (m == 52) { // leafage: the crown behind the loose leaves, pointed leaves lapped over each other, their tips toward lower v
			float ls = seen(25.0, px);
			if (ls > 0.0) {   // (from afar only its colour is left)
				vec2 q = uv * vec2(9.0, 7.0);
				q.x += (vnoise(uv * 4.0) - 0.5) * 1.6;   // (no rows as on a fish)
				float row = floor(q.y), fr = q.y - row;
				float x = (fract(q.x + 0.5 * mod(row, 2.0)) - 0.5) * 2.0;
				float tip = abs(x) * (0.55 + 0.4 * abs(x));
				if (fr < tip) {
					row -= 1.0; fr += 1.0;
					x = (fract(q.x + 0.5 * mod(row, 2.0)) - 0.5) * 2.0;
					tip = abs(x) * (0.55 + 0.4 * abs(x));
				}
				float id = hash21(vec2(floor(q.x + 0.5 * mod(row, 2.0)), row));
				float edge = smoothstep(0.0, 0.04 + px * 16.0, fr - tip);   // (over a pixel or so, or it would flicker)
				float under = smoothstep(0.55, 1.5, fr + abs(x) * 0.35);   // the dark where it comes out from below the next
				float vein = 1.0 - smoothstep(0.03, 0.1 + px * 9.0, abs(x));
				id = mix(0.5, id, edge);
				d = 1.0 + (0.06 + mix(-0.1, 0.18 + (id - 0.5) * 0.34 - 0.46 * under + 0.14 * vein, edge)) * ls;
				c *= mix(vec3(1.0), mix(vec3(0.88, 1.0, 0.98), vec3(1.14, 1.04, 0.86), id), ls);
				g = vec2(-0.24 * x / (abs(x) + 0.06 + px * 14.0), 0.18 * (id - 0.5)) * edge * ls;
			}
			rough = 0.8; spec = 0.2; rim = 0.14;
		} else if (m == 53) { // the bare skin of an elephant: folds that run across v, and a net of cracks between them where the dust lies
			vec3 broad = dnoise(uv * vec2(2.3, 3.1) + 9.0);
			float bs = seen(19.0, px), cs = seen(49.0, px);
			d = 0.99 + (broad.x - 0.5) * 0.14;
			g = broad.yz * vec2(0.04, 0.06);
			if (bs > 0.0) {
				vec3 w = dnoise(uv * vec2(5.6, 24.0) + vec2(broad.x * 0.7, broad.x * 1.6));
				float way = (w.x - 0.5) / (0.35 + length(w.yz));   // (the slope keeps a fold equally narrow everywhere)
				float fold = 1.0 - smoothstep(0.015, 0.1 + px * 9.0, abs(way));
				d *= 1.0 + (0.009 - 0.054 * fold + 0.026 * smoothstep(0.06, 0.2, way)) * bs;
				g += vec2(0.0, clamp(way, -0.2, 0.2) * 0.62) * bs;
			}
			if (cs > 0.0) {
				vec3 a = dnoise(uv * vec2(39.0, 48.0) + broad.x * 2.0);
				float way = (a.x - 0.5) / (0.4 + length(a.yz));
				float crack = 1.0 - smoothstep(0.02, 0.13 + px * 22.0, abs(way));
				d *= 1.0 + (0.016 - 0.05 * crack + (a.x - 0.5) * 0.055) * cs;
				g += a.yz * 0.032 * cs;
				if (rich) c = mix(c, c * vec3(1.12, 1.04, 0.94), (1.0 - crack) * a.x * 0.5 * cs);   // (dry earth on the high places)
			}
			c *= mix(vec3(0.95, 0.98, 1.03), vec3(1.05, 1.01, 0.95), broad.x);
			rough = 0.86; spec = 0.22; rim = 0.2;
		} else if (m == 34) { // rope, and bindings of rattan and cane: strands laid round one another
			float rs = seen(30.0, px);
			float t = (uv.x + uv.y) * 30.0;
			float strand = floor(t), fs = t - strand - 0.5;
			float id = hash21(vec2(strand, 6.0));
			float fib = 0.5;
			if (px < 0.007) fib = mix(0.5, vnoise(vec2(t * 4.5, (uv.x - uv.y) * 21.0 + id * 5.0)), seen(80.0, px));
			d = 0.98 + (fib - 0.5) * 0.4 + (0.16 + (id - 0.5) * 0.16 - 0.58 * smoothstep(0.2, 0.5, abs(fs))) * rs;
			c *= mix(vec3(0.94, 0.96, 1.0), vec3(1.06, 1.01, 0.92), fib);
			g = vec2(-fs * 0.95 * rs);
			rough = 0.88; spec = 0.2; rim = 0.2;
		} else if (m == 35) { // sacking and coarse mats of fibre: thick uneven yarn in an open weave
			float ts = seen(28.0, px);
			float bs = seen(15.0, px);
			float thick = mix(0.5, vnoise(vec2(uv.x * 3.0, uv.y * 13.0)), bs);
			float thin = rich ? mix(0.5, vnoise(vec2(uv.x * 14.0 + 3.0, uv.y * 2.6)), bs) : 0.5;
			d = 0.96 + (thick - 0.5) * 0.24 + (thin - 0.5) * 0.2;
			if (ts > 0.0) {
				vec2 q = uv * 28.0 + (vec2(thick, thin) - 0.5) * 1.5;
				vec2 cell = floor(q), f = q - cell - 0.5;
				float over = mod(cell.x + cell.y, 2.0);
				float across = mix(f.y, f.x, over), along = mix(f.x, f.y, over);
				float yarn = hash21(vec2(mix(cell.y, cell.x, over), over * 5.0 + 3.0));
				float gap = smoothstep(0.24 + yarn * 0.14, 0.5, abs(across)) * smoothstep(0.18, 0.46, abs(along));   // light falls through the corners
				float hairy = 0.5;
				if (rich && px < 0.007) hairy = mix(0.5, vnoise(vec2(across * 9.0 + yarn * 40.0, along * 2.0 + cell.x + cell.y)), seen(90.0, px));
				d *= 1.0 + (0.14 + (yarn - 0.5) * 0.24 + (hairy - 0.5) * 0.3 - 0.66 * gap - 0.9 * across * across) * ts;
				g = -mix(vec2(along * 0.7, across * 1.2), vec2(across * 1.2, along * 0.7), over) * ts;
			}
			rough = 0.95; spec = 0.12; rim = 0.16;
		} else if (m == 36) { // net: knotted cord in diamonds. What lies behind is painted dark, not cut out
			vec2 q = vec2(uv.x + uv.y, uv.x - uv.y) * 13.0;
			float ns = seen(34.0, px);
			vec2 f = abs(fract(q) - 0.5);                                 // 0.5 on a cord
			float w = px * 18.0;
			float cord = smoothstep(0.4 - w, 0.41, max(f.x, f.y));
			float knot = smoothstep(0.31 - w, 0.34, min(f.x, f.y));
			float lay = 0.5;
			if (rich) lay = mix(0.5, fract((uv.x * 2.0 + uv.y) * 58.0), seen(58.0, px));
			float on = max(cord, knot);
			d = mix(0.62, mix(0.36, 0.96 + 0.16 * knot + (lay - 0.5) * 0.4, on), ns);
			g = vec2(f.x - f.y, 0.0) * on * ns * 0.8;
			rough = 0.9; spec = 0.15;
		} else if (m == 37) { // skins of fruit and vegetables: a waxy bloom, pale pores, one cheek riper than the other
			float cheek = vnoise(uv * 4.0 + 2.0);
			vec2 q = uv * 30.0;
			vec2 cell = floor(q);
			float h = hash21(cell);
			float dotted = 1.0 - smoothstep(0.08, 0.17 + px * 24.0, length(q - cell - 0.5 - (vec2(h, fract(h * 37.7)) - 0.5) * 0.6));
			dotted *= step(0.3, h) * seen(30.0, px);
			float bloom = rich ? vnoise(uv * vec2(13.0, 5.0)) : 0.5;
			d = 0.93 + 0.14 * cheek + (bloom - 0.5) * 0.14;
			c *= mix(vec3(0.94, 1.03, 0.88), vec3(1.06, 0.98, 0.98), cheek);
			c = mix(c, c * 1.3 + 0.05, dotted * 0.45);
			g = vec2(cheek - 0.5, bloom - 0.5) * 0.16;
			rough = mix(0.47, 0.69, bloom); spec = 0.28; shine = 0.07; rim = 0.16;
		} else if (m == 40) { // trodden earth, garden soil, sand: crumbs and grit, a pebble here and there, paler where it is dry
			float dry = vnoise(uv * 1.7 + 4.0);
			float patch_ = vnoise(uv * 6.3);
			float cs = seen(27.0, px);
			d = 0.95 + (dry - 0.5) * 0.16 + (patch_ - 0.5) * 0.14;
			if (cs > 0.0) {
				vec4 k = cells(uv * 25.0 + (patch_ - 0.5) * 2.0);
				float stone = step(0.92, k.w);                                   // every twelfth crumb is a little stone
				float lump = 1.0 - smoothstep(0.02, 0.2 + 0.1 * stone, k.z);
				d *= 1.0 + (lump * mix(0.14, 0.28, stone) - 0.07 + (k.w - 0.5) * 0.09) * cs;
				c = mix(c, vec3(dot(c, vec3(0.34, 0.45, 0.21))) * vec3(1.12, 1.08, 1.0), stone * lump * 0.65 * cs);
				g = k.xy * lump * mix(0.32, 1.1, stone) * cs;
			}
			if (rich && px < 0.012) d *= 1.0 + (vnoise(uv * 71.0) - 0.5) * 0.26 * seen(71.0, px);
			c *= mix(vec3(0.94, 0.96, 0.98), vec3(1.06, 1.01, 0.93), dry);
			// the ground of a plot wears out into the trodden earth of the land (MB.soil; its colour: "dirt" in ground.gdshader)
			if (UV2.y > 0.0) c = mix(c, mix(vec3(0.27, 0.205, 0.135), vec3(0.42, 0.335, 0.225), dry * 0.6 + patch_ * 0.4) * mix(vec3(1.0), vec3(1.2, 1.15, 1.06), season.y) * (1.0 - 0.14 * season.x), UV2.y);
			rough = 0.95; spec = 0.12;
		} else if (m == 41) { // short grass, grazed or trodden: blades leaning this way and that, yellower where feet go
			float worn = vnoise(uv * 1.9 + 2.0);
			float tuft = vnoise(uv * 9.0 + 5.0);
			float hs = seen(36.0, px);
			d = 0.98 + (worn - 0.5) * 0.1 + (tuft - 0.5) * 0.16;
			vec3 tone = mix(vec3(0.94, 1.0, 0.98), vec3(1.06, 1.0, 0.95), worn);
			if (UV2.y > 0.0) {   // the lawn of a plot (MB.soil): of the grass of the land, all the more toward its edge, and it has the land's seasons
				c = mix(c, lawn * mix(vec3(0.8, 0.88, 0.9), vec3(1.2, 1.1, 1.0), worn), UV2.y);
				c *= mix(vec3(1.0), vec3(0.81, 0.95, 0.87), season.x) * mix(vec3(1.0), vec3(1.25, 1.1, 0.82), season.y * 0.75);
			}
			if (hs > 0.0) {
				float b1 = vnoise(vec2(uv.x * 46.0 + uv.y * 15.0, uv.y * 14.0 - uv.x * 5.0));
				float b2 = vnoise(vec2(uv.x * 41.0 - uv.y * 17.0 + 30.0, uv.y * 13.0 + uv.x * 5.0));
				float tip = max(b1, b2) - 0.62;                                  // the one in front hides the other
				d *= 1.0 + tip * 0.62 * hs;
				tone *= mix(vec3(1.0), vec3(1.16, 1.05, 0.84), clamp(tip * 1.6, 0.0, 1.0) * hs);
				g = vec2(b1 - b2, tip) * 0.12 * hs;
			}
			c *= tone;
			rough = 0.9; spec = 0.14;
		} else if (m == 42) { // dressed stone: strokes of the chisel, grain, weather in the hollows. STONE is the cobbles
			float old_ = vnoise(uv * 3.1 + 6.0);
			float ts = seen(34.0, px);
			vec3 t = vec3(0.5, 0.0, 0.0);
			if (ts > 0.0) t = mix(t, dnoise(vec2((uv.x + uv.y * 0.55) * 34.0 + old_ * 3.0, (uv.y - uv.x * 0.55) * 9.0)), ts);
			float grit = 0.5;
			if (rich && px < 0.011) grit = mix(0.5, vnoise(uv * 83.0), seen(83.0, px));
			d = 0.97 + (old_ - 0.5) * 0.2 + (t.x - 0.5) * 0.2 + (grit - 0.5) * 0.22;
			c *= mix(vec3(0.92, 0.96, 0.95), vec3(1.05, 1.01, 0.96), old_);
			if (rich) c = mix(c, c * vec3(0.76, 0.84, 0.66), smoothstep(0.62, 0.88, vnoise(uv * 5.3 + 11.0)) * 0.55);   // lichen
			g = t.yz * vec2(0.1, 0.05);
			rough = 0.82; spec = 0.24;
		} else if (m == 43) { // limewash and painted stucco: strokes of a broad brush one over another, hairline cracks, small chips
			vec3 a1 = dnoise(uv * vec2(7.0, 11.0) + 3.0);
			float bs = seen(38.0, px);
			float brush = 0.5;
			if (bs > 0.0) brush = mix(0.5, vnoise(mix(uv, uv.yx, step(0.5, vnoise(uv * 3.0))) * vec2(5.0, 44.0)), bs);
			d = 0.98 + (a1.x - 0.5) * 0.14 + (brush - 0.5) * 0.17;
			if (rich && px < 0.02) {
				float crack = abs(vnoise(uv * vec2(8.0, 6.0) + a1.x * 0.7 + 9.0) - 0.5);
				d *= 1.0 - 0.22 * (1.0 - smoothstep(0.0, 0.012 + px * 4.0, crack)) * smoothstep(0.42, 0.62, a1.x) * seen(18.0, px);
				float chip = smoothstep(0.84, 0.92, vnoise(uv * 31.0)) * seen(31.0, px);
				c = mix(c, c * 0.6 + vec3(0.34, 0.31, 0.26), chip * 0.5);
			}
			g = vec2(a1.y * 0.05, a1.z * 0.05 + (brush - 0.5) * 0.12);
			rough = 0.88; spec = 0.18;
		} else if (m == 55) { // lacquer: many thin coats rubbed smooth over wood; the grain still shows, and old lacquer has a net of hair cracks
			vec3 brush = dnoise(uv * vec2(3.0, 7.0) + 5.0);
			float broad = brush.x;
			float gs = seen(24.0, px);
			vec2 s = mix(vec2(0.5, 0.0), rows(uv.y * 30.0 + broad * 3.0), gs);
			d = 0.95 + (broad - 0.5) * 0.2 + (s.x - 0.5) * 0.22;
			// Carry the same brush strokes into the reflection, fixed to the wood as it turns.
			g = brush.yz * vec2(0.055, 0.11) + vec2(0.0, s.y * 0.05);
			if (rich && px < 0.012) {
				vec3 k = dnoise(uv * vec2(17.0, 14.0) + broad * 2.0);
				float crack = 1.0 - smoothstep(0.02, 0.08 + px * 14.0, abs(k.x - 0.5) / (0.3 + length(k.yz)));
				d *= 1.0 + (0.03 - 0.2 * crack * smoothstep(0.4, 0.6, broad)) * seen(20.0, px);
			}
			c *= mix(vec3(0.92, 0.94, 1.0), vec3(1.05, 1.0, 0.96), broad);
			rough = 0.5; spec = 0.35; rim = 0.24;
			coat = 0.8;
		} else { // 38 forged iron: nearly black, small shallow dishes left by the hammer, a dull light, a little rust in the hollows
			float hs = seen(42.0, px);
			float scale = rich ? mix(0.5, vnoise(uv * 62.0 + 5.0), seen(62.0, px)) : 0.5;
			float age = vnoise(uv * 6.0 + 8.0);
			float lum = dot(c, vec3(0.34, 0.45, 0.21));
			c = mix(vec3(1.04, 1.0, 0.95) * lum, c, 0.25) * 0.8;                 // iron is grey: whatever blue it was given is only a breath
			d = 0.98 + (scale - 0.5) * 0.16;
			float low = 0.3;
			if (hs > 0.0) {
				vec4 k = cells(uv * 40.0);
				low = mix(0.3, 1.0 - min(k.z * 3.0, 1.0), hs);
				d *= 1.0 + (k.z * 0.3 - 0.05 + (k.w - 0.5) * 0.12) * hs;
				g = -k.xy * 0.3 * hs;
			}
			c = mix(c, vec3(0.42, 0.2, 0.1) * (0.4 + 1.1 * lum), smoothstep(0.5, 0.85, age) * (0.2 + 0.8 * low) * 0.45);
			rough = mix(0.5, 0.62, scale); metal = 0.2; spec = 0.45; shine = 0.17; rim = 0.24;
		}
	} else if (m == 0) { // plain paint: strokes of the brush, thick and thin
		vec3 a1 = dnoise(uv * vec2(6.0, 13.0));
		float bs = seen(13.0, px);
		float hairs = 0.5;
		if (fine_detail > 0.5 && px < 0.011) hairs = mix(0.5, rows(uv.y * 54.0 + a1.x * 3.0).x, seen(54.0, px));
		d = 0.97 + (0.09 * (a1.x - 0.5) + 0.1 * (hairs - 0.5)) * bs;
		g = a1.yz * vec2(0.02, 0.045) * bs;
		rough = 0.8;
	} else if (m == 19) { // soft light returning through cheeks and ears beneath the brim
		em = c * vec3(0.16, 0.095, 0.06) * (0.45 + 0.55 * day) * (1.0 - smoothstep(-0.45, 0.7, up));
		// Wrap the daylight around the face. Cool light from the sky balances the warm bounce below.
		float wrap = smoothstep(-0.68, 0.95, dot(n0, key));
		em += c * mix(vec3(0.42, 0.49, 0.55), vec3(0.82, 0.88, 0.9), wrap) * sun_key.w;
		c *= 1.0 - 0.65 * sun_key.w;
		rough = 0.88; spec = 0.1; rim = 0.1;
	} else if (m == 20) { // granite, limestone, stream bed and exposed rock
		// Continuous coordinates across the facets, even where a rock turns a corner.
		vec2 strata = vec2(v_wp.x - v_wp.z * 0.71, v_wp.y + dot(v_wp.xz, vec2(0.14, 0.21)));
		float grit_px = max(length(dpx), length(dpy));
		float band = vnoise(strata * vec2(1.3, 3.6));
		float runoff = vnoise(v_wp.xz * 3.2 + v_wp.y * vec2(0.24, -0.17));
		d = 0.78 + 0.24 * band + 0.15 * runoff;
		if (fine_detail > 0.5) {
			vec3 grain = dnoise((v_wp.xz - v_wp.y * vec2(0.66, 0.75)) * 26.0);   // (laid so that it is not drawn out on the sides one sees)
			float micro = seen(26.0, grit_px);
			float grit = (grain.x - 0.5) * micro;
			float seam = abs(fract(strata.y * 1.85 + band * 0.46 + grit * 0.16) - 0.5);
			d *= 1.0 + grit * 0.62 - 0.26 * (1.0 - smoothstep(0.0, 0.07, seam)) * seen(6.0, grit_px);
			float moss = smoothstep(0.46, 0.62, (runoff + grit * 0.7 + band * 0.2) * smoothstep(-0.3, 0.7, up));   // in tufts with an edge, not a green haze
			c *= mix(vec3(1.0), vec3(0.53, 0.74, 0.35), moss * UV2.y);
			g = -grain.yz * 0.17 * micro;
		}
		float tidemark = 1.0 - smoothstep(-0.06, 0.12, v_wp.y + 0.07 * (runoff - 0.5));
		c *= mix(vec3(1.0), vec3(0.52, 0.58, 0.61), tidemark);
		rough = mix(0.88, 0.38, tidemark);
	} else if (m == 1) { // thatch: courses of straw bundles with ragged tips
		float bu = uv.x * 14.0 + v_id * 7.0;
		float bs = seen(14.0, px);
		float course = seen(4.5, px);
		float v = uv.y * 4.5;
		// Different lengths in each course. Let the bundles lean a little with the lay of the roof.
		if (bs > 0.0) v += (vnoise(vec2(bu * 1.6, v + v_id)) - 0.5) * 0.55 * bs;
		float row = floor(v), fr = v - row;
		float id = mix(0.5, hash21(vec2(floor(bu + row * 0.37), row)), bs);
		float ss = seen(30.0, px);
		vec3 fibre = vec3(0.5, 0.0, 0.0);
		if (fine_detail > 0.5 && ss > 0.0) {
			vec2 q = vec2(bu * 4.4 + (id - 0.5) * fr * 1.8, uv.y * 4.0 + row * 9.0);
			fibre = mix(fibre, dnoise(q), ss);
			// Single dry blades within the bundle, only while they still cover several pixels.
			if (px < 0.004) {
				float blade = rows(q.x * 2.3 + fibre.x * 0.6 + row * 17.0).x;
				fibre.x += (blade - 0.5) * 0.64 * seen(142.0, px);
			}
		}
		float straw = fibre.x;
		d = 0.86 + (id - 0.5) * 0.24 + (straw - 0.5) * 0.59;
		float tips = 1.0 - smoothstep(0.0, 0.18, fr);
		d *= mix(0.925, 1.0 - 0.32 * smoothstep(0.5, 1.0, fr) + 0.12 * tips, course);
		c *= mix(vec3(0.85, 0.81, 0.83), vec3(1.06, 1.02, 1.03), id * 0.6 + straw * 0.4);
		c *= mix(vec3(0.86, 0.88, 0.91), vec3(1.05, 1.01, 0.95), v_id);                 // no two roofs are of the same leaf
		c *= mix(vec3(1.17, 1.1, 0.93), vec3(0.87, 0.87, 0.88), v_old.x);               // fresh leaf is golden, the rain greys it
		if (fine_detail > 0.5) {
			// mended here and there: a few lengths of leaf from another year, with the ends of their bundles for an edge
			vec2 mend = vec2((uv.x + (id - 0.5) * 0.07) * 2.3 + row * 0.31, floor(row * 0.5) + floor(v_id * 90.0));
			float from = hash21(vec2(floor(mend.x), mend.y));
			float shown = (0.25 + 0.75 * min(v_old.x * 1.6, 1.0)) * seen(2.3, px);
			c = mix(c, c * vec3(1.24, 1.16, 0.94), step(0.87, from) * shown);                // newer
			c = mix(c, c * vec3(0.66, 0.66, 0.68), step(from, 0.1) * shown);                // older, thin already
			float patch_ = vnoise(uv * 1.3 + 7.0 + v_id * 23.0);
			c *= 0.86 + 0.28 * patch_;
			float wear = smoothstep(0.58, 0.86, vnoise(uv * vec2(1.7, 2.3) + v_id * 41.0));
			float grey = dot(c, vec3(0.3, 0.55, 0.15));
			c = mix(c, vec3(grey) * vec3(0.94, 0.92, 0.86), wear * (0.1 + 0.4 * v_old.x));   // straw greyed by the rain
			// moss, in cushions with an edge: on the side away from the sun, lowest down first
			float moss = smoothstep(0.5, 0.62, patch_ * 0.85 + straw * 0.14 + id * 0.14 + v_old.y * 0.2 - uv.y * 0.2 - 0.13) * v_old.y * min(v_old.x * 1.5, 1.0);
			c = mix(c, vec3(0.55, 0.78, 0.22) * grey, moss * 0.66);
		}
		float bx = fract(bu + row * 0.37) - 0.5;
		g = vec2(-bx * 0.56 * bs - fibre.y * 0.18, (-0.14 + 0.82 * tips) * course);
		rough = 0.96; spec = 0.08; rim = 0.1;
	} else if (m == 2 && px >= 0.072) { // planks smaller than two pixels
		d = 0.89;
		c *= mix(mix(vec3(0.792, 0.824, 0.76), vec3(0.66, 0.67, 0.61), v_old.x), vec3(1.0), smoothstep(0.0, 0.5 + 0.25 * v_id, v_wp.y));
		rough = 0.86;
	} else if (m == 2) { // timber: planks with seams, grain and knots; round posts get grain along their length
		bool post = bend > 0.006 && (v_rim.x < 0.5 || v_rim.x > 2.5);
		vec2 q = post ? uv.yx : uv;
		float v = q.y * 7.0;
		float row = floor(v), fr = v - row;
		// Vary the cut by board size, keeping the grain fixed to moving props.
		float id = post ? 0.5 : hash21(vec2(row, 3.0 + v_rim.y * 5.0));
		float ps = seen(7.0, px);
		// one knot now and then; the grain flows around it
		vec2 kc = vec2(q.x * 1.3 + id * 9.0, row);
		float kh = hash21(vec2(floor(kc.x), row + 11.0));
		vec2 kd = vec2((fract(kc.x) - 0.3 - kh * 0.4) * 5.0, (fr - 0.35 - kh * 0.3) * 1.3);
		float knot = (1.0 - smoothstep(0.0, 0.42, length(kd))) * step(0.55, kh) * ps * (post ? 0.0 : 1.0);
		float gs = seen(23.0, px);
		vec3 cut = vec3(0.5, 0.0, 0.0);
		float crossgrain = q.y * 46.0 + knot * 3.0 + (id - 0.5) * q.x * 2.0;
		if (gs > 0.0) cut = mix(cut, dnoise(vec2(q.x * 3.2 + id * 20.0, crossgrain)), gs);
		float grain = cut.x, fine = 0.5;
		if (fine_detail > 0.5 && px < 0.009 && coat < 0.01) fine = mix(0.5, vnoise(vec2(q.x * 9.0, crossgrain * 2.6 + grain)), seen(60.0, px));
		d = mix(0.89, 0.92 + (id - 0.5) * 0.3, ps) + (grain - 0.5) * 0.42 + (fine - 0.5) * 0.2;
		d *= 1.0 - 0.45 * smoothstep(0.1, 0.9, knot);
		c *= mix(vec3(1.07, 0.99, 0.9), vec3(0.95, 1.0, 1.05), mix(0.5, fract(id * 7.3), ps));
		if (!post) {
			float e = abs(fr - 0.5) * 2.0;
			if (v_rim.x > 0.5 && v_rim.z < 7.9) e *= smoothstep(0.004, 0.024, min(uv.y, v_rim.z - uv.y));   // no seam along a rounded rim
			d *= mix(1.0, 0.5, smoothstep(0.84, 1.0, e) * ps);
			d *= 1.0 + 0.14 * smoothstep(0.6, 0.78, fr) * (1.0 - smoothstep(0.78, 0.86, fr)) * ps;
			g.y = -sign(fr - 0.5) * smoothstep(0.62, 1.0, e) * 0.8 * ps;
			// butt joints with a pair of peg heads
			float jx = abs(fract(q.x * 0.55 + id * 5.0) - 0.5) / 0.55;
			d *= 1.0 - 0.45 * (1.0 - smoothstep(0.006, 0.006 + px * 1.5, jx)) * ps;
			float peg = length(vec2(jx - 0.035, (abs(fr - 0.5) - 0.24) / 7.0));
			d *= 1.0 - 0.4 * (1.0 - smoothstep(0.006, 0.006 + px, peg)) * seen(50.0, px);
		}
		// weathered toward the ground: damp, dark, a little green
		float damp = 1.0 - smoothstep(0.0, 0.5 + 0.25 * v_id, v_wp.y + (grain - 0.5) * 0.3);
		c *= mix(vec3(1.0), mix(vec3(0.72, 0.75, 0.68), vec3(0.5, 0.51, 0.45), v_old.x), damp);
		float ridge = -cut.z * 0.13;
		g += post ? vec2(ridge, 0.0) : vec2(0.0, ridge);
		rough = mix(0.93, 0.79, grain);
	} else if (m == 3) { // woven bamboo: split strips passing over and under
		// twill weave: every strip runs over two, under two, stepping along by one
		vec2 q = uv * 17.0;
		vec2 cell = floor(q), f = q - cell;
		float k = mod(cell.x + cell.y, 4.0);
		float over = 1.0 - step(1.5, k);              // 1 = the strip along u is on top here
		float ws = seen(10.0, px);
		float along = (mod(k, 2.0) + mix(f.y, f.x, over)) - 1.0;   // -1..1 along the visible float
		float across = mix(f.x, f.y, over) - 0.5;
		float strip = mix(0.5, hash21(vec2(mix(cell.x, cell.y, over), over * 7.0 + 1.0)), ws);
		float s = mix(0.9, 1.04, over) * (1.0 - 0.2 * smoothstep(0.3, 0.5, abs(across)));
		s *= 1.0 - 0.17 * smoothstep(0.55, 1.0, abs(along));
		s *= 0.93 + 0.14 * mix(0.5, vnoise(vec2(along * 1.5 + strip * 30.0, across * 7.0)), seen(40.0, px));
		d = mix(0.86, s, ws) * (0.97 + strip * 0.12);
		c *= mix(vec3(1.1, 0.96, 0.72), vec3(1.04, 0.96, 0.8), strip);
		g = mix(vec2(-across * 0.9, -along * 0.4), vec2(-along * 0.4, -across * 0.9), over) * ws;
		rough = 0.8; spec = 0.16;
	} else if (m == 4 && px >= 0.091) { // skip the nine-neighbour search beyond the last visible stone
		d = 0.8;
		rough = 0.78;
	} else if (m == 4) { // cobbles set in mossy earth
		vec2 q = uv * 5.5;
		vec2 ip = floor(q), fp = q - ip;
		float md = 9.0, md2 = 9.0;
		vec2 best = vec2(0.0), who = vec2(0.0);
		for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			float h = hash21(ip + o);
			vec2 r = o + vec2(h, fract(h * 37.7)) * 0.8 + 0.1 - fp;
			float dd = dot(r, r);
			if (dd < md) { md2 = md; md = dd; best = r; who = ip + o; }
			else if (dd < md2) { md2 = dd; }
		}
		float id = hash21(who + 5.0);
		float ss = seen(5.5, px);
		float gap = smoothstep(0.03, 0.2, sqrt(md2) - sqrt(md));
		float speck = vnoise(uv * 34.0);
		d = mix(0.8, 0.8 + id * 0.3, ss) * (0.93 + 0.14 * mix(0.5, speck, seen(20.0, px)));
		d *= mix(1.0, 1.06 - md * 0.45, ss);
		c *= mix(vec3(0.95, 0.99, 1.06), vec3(1.07, 1.0, 0.9), mix(0.5, fract(id * 5.7), ss));
		vec3 earth = c * mix(vec3(0.5, 0.47, 0.42), vec3(0.42, 0.52, 0.3), vnoise(uv * 1.7));
		c = mix(c, earth, (1.0 - gap) * ss);
		g = best * 1.7 * gap * ss;
		rough = 0.78;
	} else if (m == 5) { // clay roof tiles: rounded, lapped, sun-baked at different heats
		float q = uv.x * 8.276;
		float col = floor(q), x = (q - col) * 2.0 - 1.0;
		float v = uv.y * 5.0 + 0.16 * x * x;
		float row = floor(v), fr = v - row;
		float id = hash21(vec2(col, row));
		float ts = seen(8.3, px);
		float round_ = 1.0 - x * x;
		d = mix(0.85, 0.58 + round_ * 0.46, ts);
		d *= 1.0 + (id - 0.5) * 0.3 * ts;
		d *= mix(1.0, 0.52, smoothstep(0.74, 1.0, fr) * ts);
		d *= 1.0 + 0.2 * (1.0 - smoothstep(0.0, 0.16, fr)) * ts;
		c *= mix(vec3(0.86, 0.9, 1.02), vec3(1.1, 1.02, 0.86), mix(0.5, fract(id * 9.1), ts));
		float moss = smoothstep(0.62, 0.85, vnoise(uv * vec2(2.3, 1.6) + 4.0));
		c = mix(c, c * vec3(0.56, 0.7, 0.5), moss * 0.6);
		c *= mix(vec3(0.84, 0.88, 0.92), vec3(1.05, 1.0, 0.94), v_id);
		if (fine_detail > 0.5) c *= 0.9 + 0.2 * vnoise(uv * 0.9 + v_id * 20.0);
		g = vec2(-x * 1.15, 0.8 - smoothstep(0.0, 0.12, fr)) * ts;
		rough = mix(0.67, 0.92, moss); spec = 0.21; shine = 0.04 * (1.0 - moss);
	} else if (m == 6) { // windows and lanterns: dull panes by day, warm lamplight by night
		float fl = 0.94 + 0.06 * sin(TIME * 2.1 + v_wp.x * 4.0 + v_wp.z * 7.0) * sin(TIME * 5.3 + v_wp.x * 9.0);
		vec3 warm = c * mix(vec3(1.0), vec3(1.05, 0.86, 0.6), 0.75);
		if (paper_lantern(UV2.y)) {
			// A translucent belly behind horizontal ribs. Their contrast falls away at village scale.
			float paper = 0.65 + 0.35 * max(n0.z, 0.0);
			float rib = (UV2.y + 2.0) * 76.0;
			float detail = 1.0 - smoothstep(0.15, 0.62, fwidth(rib));
			paper *= 1.0 - detail * 0.38 * smoothstep(0.5, 1.0, cos(rib * 6.2831853));
			em = warm * paper * mix(0.24, 1.85 * fl, v_night);
			c *= 0.74 * paper;
		} else if (UV2.y > 0.5) {
			// An opening in shade, with a lit room behind a partially lowered reed blind.
			float room = fract(UV2.y + v_id);
			vec2 inset = min(uv, 1.0 - uv);
			float reveal = smoothstep(0.0, 0.16, min(inset.x, inset.y));
			float roll = 0.62 + 0.36 * room;
			float blind = smoothstep(roll - px, roll + px + 0.01, uv.y);
			float light = 1.0 - smoothstep(0.0, 0.74, length(uv - vec2(0.22 + 0.56 * room, 0.35)));
			float panel = mix(0.88, (0.5 + 0.5 * reveal) * (1.0 - 0.4 * blind), seen(3.0, px));
			if (fine_detail > 0.5 && px < 0.04) {
				panel *= 1.0 - blind * seen(14.0, px) * 0.38 * smoothstep(0.67, 1.0, fract(uv.y * 14.0));
			}
			c = mix(vec3(0.09, 0.15, 0.17), c * 0.48, light + (1.0 - light) * blind) * panel;
			em = warm * panel * mix(0.045 + 0.13 * light, (1.5 + 2.6 * light) * fl * (0.72 + 0.5 * room), v_night);
		} else {
			em = warm * mix(0.16, 3.0 * fl, v_night) * mix(1.12, 0.86, smoothstep(0.0, 0.4, uv.y));
			c *= 0.42;
		}
		if (!paper_lantern(UV2.y)) { rough = 0.35; spec = 0.4; shine = 0.18 * (1.0 - v_night); }
	} else if (m == 7) { // fire: licking upwards while fire_on (see Fx: a workplace with nothing to do lets it go out)
		float fl = vnoise(vec2(uv.x * 9.0 + v_wp.x * 5.0, uv.y * 7.0 - TIME * 5.0));
		float beat = 0.85 + 0.3 * vnoise(vec2(TIME * 7.0, v_wp.x + v_wp.z));
		em = c * mix(vec3(1.0, 0.62, 0.4), vec3(1.05, 1.1, 1.0), fl) * (1.9 + fl) * beat * fire_on;
		// out (nobody working, nothing to work with): cold charcoal and ash
		c = mix(vec3(0.085, 0.078, 0.074) * (0.75 + 0.5 * vnoise(uv * 38.0)), c * 0.3, fire_on);
		rough = mix(0.95, rough, fire_on);
	} else if (m == 8) { // burnished metal: gold leaf, brass, blades
		vec3 a1 = dnoise(uv * 26.0);
		g = a1.yz * 0.05 * seen(26.0, px);
		c = mix(c, c * vec3(1.12, 0.95, 0.75), clamp((c.r - c.b) * 1.5, 0.0, 1.0));   // yellow metal turns to warm gold
		d = 0.9 + 0.12 * a1.x;
		rough = 0.34; metal = 0.35; spec = 0.58; shine = 0.74; rim = 0.22;
		em = c * 0.16 * day;   // (after dark next to nothing of its own: gold is no lamp)
	} else if (m == 9) { // batik: wax-drawn flowers in a diamond lattice
		vec2 q = uv * 9.0;
		vec2 f = fract(q) - 0.5;
		float cs = seen(9.0, px);
		float dia = abs(f.x) + abs(f.y);
		float r = length(f);
		float petal = 0.13 + 0.09 * cos(atan(f.y, f.x) * 4.0);
		float w = max(px * 9.0, 0.03);
		float flower = 1.0 - smoothstep(petal - w * 0.5, petal + w * 0.5, r);
		float lattice = 1.0 - smoothstep(0.02, 0.02 + w, abs(dia - 0.47));
		float thread = mix(0.5, hash21(floor(uv * 90.0)), seen(60.0, px));
		d = 1.0 - 0.24 * flower * cs - 0.09 * lattice * cs + (thread - 0.5) * 0.08;
		c = mix(c, c * 0.55 + vec3(0.4, 0.34, 0.22), lattice * 0.24 * cs + (1.0 - smoothstep(0.04, 0.04 + w, r)) * 0.4 * cs);
		rough = 0.88; rim = 0.16;
	} else if (m == 10) { // flooded paddy: muddy mirror
		if (UV2.y > 0.5) {   // the water of a rice field: still and brown with silt, the sky lying in it
			float mud = vnoise(uv * 2.3);
			vec3 r1 = dnoise(uv * 1.6 + vec2(TIME * 0.04, TIME * 0.025));
			// the clouds over it, drifting, a little broken by what stirs the water; on Saver a soft light that wanders
			vec2 at = sky_clouds.w > 0.0 ? (PROJECTION_MATRIX[3][3] > 0.5 ? sky_over(v_wp.xz, SCREEN_UV, PROJECTION_MATRIX[0][0] / PROJECTION_MATRIX[1][1], INV_VIEW_MATRIX) : sky_real(normalize(v_wp - CAMERA_POSITION_WORLD) * vec3(1.0, -1.0, 1.0))) * 2.4 + sky_clouds.xy * 2.0 + r1.yz * 0.08 : uv * 0.7 + 7.0;
			float sky = smoothstep(0.3, 0.85, r1.x * 0.35 + 0.65 * vnoise(at));   // soft: no edges
			float furrow = abs(fract(uv.y * 4.4) - 0.5);   // the plough's lines under the water
			d = 0.84 + 0.12 * mud - 0.05 * (1.0 - smoothstep(0.0, 0.2, furrow)) * seen(4.4, px);
			c *= mix(vec3(0.88, 0.86, 0.8), vec3(1.08, 1.04, 0.96), mud);
			c = mix(c, mix(vec3(0.5, 0.6, 0.66) * mix(1.0, 0.3, night_glow), cloud_light.rgb * 0.8, cloud_light.a), 0.06 + sky * (0.34 + 0.14 * cloud_light.a));
			g = r1.yz * 0.03;
			rough = 0.1; spec = 0.6; metal = 0.1; shine = 0.25;
		} else {
			vec3 r1 = dnoise(uv * 5.0 + vec2(TIME * 0.22, TIME * 0.1));
			vec3 r2 = dnoise(uv * 11.0 - vec2(TIME * 0.18, -TIME * 0.24));
			float mud = vnoise(uv * 1.9);
			d = 0.84 + 0.18 * mud + 0.1 * r1.x;
			c = mix(c, c * vec3(0.92, 0.84, 0.6), smoothstep(0.45, 0.8, mud) * 0.7);
			c = mix(c, vec3(0.62, 0.76, 0.82) * mix(1.0, 0.35, night_glow), smoothstep(0.62, 0.86, r1.x * 0.6 + r2.x * 0.4) * 0.4);
			g = (r1.yz * 0.07 + r2.yz * 0.05);
			rough = 0.1; spec = 0.6; metal = 0.1; shine = 0.3;
		}
	} else if (m == 11) { // lime plaster: trowel marks, rain streaks, grime and flaking near the ground
		vec3 a1 = dnoise(uv * 3.2);
		float streak = vnoise(vec2(uv.x * 15.0, uv.y * 1.4 + 3.0));
		float fine = vnoise(uv * 21.0);
		d = 0.92 + 0.1 * a1.x + 0.04 * fine - 0.07 * smoothstep(0.55, 0.9, streak);
		c *= mix(vec3(0.97, 0.99, 1.02), vec3(1.03, 1.0, 0.94), a1.x);
		if (fine_detail > 0.5) c *= mix(vec3(1.0), vec3(0.8, 0.79, 0.72), smoothstep(0.5, 0.85, vnoise(vec2(uv.x * 6.0, uv.y * 0.9) + v_id * 9.0)) * 0.7);   // rain stains
		float low = 1.0 - smoothstep(0.0, 0.3, uv.y + 0.1 * (fine - 0.5) + 0.12 * (a1.x - 0.5));
		d *= mix(1.0, 0.74, low);
		c *= mix(vec3(1.0), vec3(0.96, 1.0, 0.88), low);
		float flake = smoothstep(0.7, 0.74, a1.x * 0.7 + fine * 0.3) * (1.0 - smoothstep(0.22, 0.5, uv.y));
		c = mix(c, vec3(0.62, 0.4, 0.3), flake * 0.55);
		g = a1.yz * 0.1;
		rough = 0.9;
	} else if (m == 12) { // laterite brick courses in lime mortar
		float v = uv.y * 13.0;
		float row = floor(v), fv = v - row - 0.5;
		float u = uv.x * 6.5 + 0.5 * mod(row, 2.0);
		float col = floor(u), fu = u - col - 0.5;
		float id = hash21(vec2(col, row));
		float bs = seen(10.0, px);
		float mx = smoothstep(0.43, 0.49, abs(fu)), my = smoothstep(0.37, 0.48, abs(fv));
		float mortar = max(mx, my) * bs;
		d = mix(0.97, 0.82 + id * 0.3, bs) + 0.12 * (vnoise(uv * 38.0) - 0.5) * seen(24.0, px);
		c *= mix(vec3(0.84, 0.86, 1.0), vec3(1.08, 1.0, 0.88), mix(0.5, fract(id * 6.3), bs));
		c = mix(c, c * 0.5 + vec3(0.34, 0.31, 0.26), mortar * 0.62);
		d = mix(d, 0.95, mortar);
		g = vec2(-sign(fu) * mx * 0.7, -sign(fv) * my * 0.9) * bs;
		rough = 0.88;
	} else if (m == 13) { // timber shingles: staggered, split, silvering with age
		float v = uv.y * 6.0;
		float col0 = hash21(vec2(floor(uv.x * 9.0), 8.0));
		v += (col0 - 0.5) * 0.12 * seen(9.0, px);
		float row = floor(v), fr = v - row;
		float u = uv.x * 9.0 + 0.5 * mod(row, 2.0);
		float fu = fract(u) - 0.5;
		float id = hash21(vec2(floor(u), row));
		float ss = seen(9.0, px);
		float grain = 0.5;
		if (fine_detail > 0.5 && px < 0.017) grain = mix(0.5, vnoise(vec2(uv.x * 60.0, v * 1.7 + id * 8.0)), seen(30.0, px));
		d = mix(0.82, 0.9 + (id - 0.5) * 0.4, ss) + (grain - 0.5) * 0.36;
		d *= mix(1.0, 0.46, smoothstep(0.68, 1.0, fr) * ss);
		d *= 1.0 + 0.22 * (1.0 - smoothstep(0.0, 0.14, fr)) * ss;
		d *= 1.0 - 0.45 * smoothstep(0.4, 0.5, abs(fu)) * ss;
		c = mix(c, vec3(dot(c, vec3(0.34, 0.45, 0.21))) * vec3(1.04, 1.03, 1.02), mix(0.5, fract(id * 7.7), ss) * 0.4);
		// every roof has aged differently: silver where the sun beats, moss where it stays damp, red new wood between
		float age = fine_detail > 0.5 ? vnoise(uv * vec2(0.9, 1.3) + v_id * 31.0) : 0.6;
		vec3 old_ = mix(vec3(0.27, 0.225, 0.185), vec3(0.34, 0.2, 0.125), v_id);
		c = mix(c, old_ * (dot(c, vec3(0.34, 0.45, 0.21)) * 5.2), (0.12 + 0.28 * v_old.x) + 0.4 * smoothstep(0.4, 0.8, age));
		float moss = fine_detail > 0.5 ? smoothstep(0.62, 0.84, vnoise(uv * vec2(2.1, 2.7) + v_id * 13.0) * 0.75 + (1.0 - age) * 0.25 + (v_old.y - 0.3) * 0.22) * (0.25 + 0.9 * min(v_old.x, 1.0)) : 0.0;
		c = mix(c, vec3(0.13, 0.15, 0.06) * (1.0 + (id - 0.5) * 0.6 * ss), moss * 0.42);
		c *= 1.12 + 0.25 * v_id;
		g = vec2(-sign(fu) * smoothstep(0.3, 0.5, abs(fu)) * 0.7, -0.22 + 1.2 * (1.0 - smoothstep(0.0, 0.12, fr))) * ss;
		rough = 0.78;
	} else if (m == 14) { // pierced wood carving: flowers with leaf scrolls between them
		vec2 q = uv * 9.0;
		vec2 f = fract(q) - 0.5;
		float cs = seen(8.0, px);
		float w = max(px * 9.0, 0.05);
		float r = length(f);
		float petal = 0.19 + 0.13 * abs(cos(atan(f.y, f.x) * 2.0));
		vec2 cf = 0.5 - abs(f);                       // corner leaves
		float leaf_ = length(cf - vec2(0.13)) - 0.09;
		float hole = (1.0 - smoothstep(petal - w, petal, r)) * smoothstep(0.05, 0.05 + w, r);
		hole = max(hole, 1.0 - smoothstep(-w * 0.5, w * 0.5, leaf_));
		d = mix(0.76, mix(1.08, 0.3, hole), cs);
		d *= 1.0 - 0.3 * smoothstep(0.44, 0.5, max(abs(f.x), abs(f.y))) * cs;
		float lip = (1.0 - smoothstep(petal, petal + 0.09, r)) * smoothstep(petal - 0.07, petal, r);
		d += lip * 0.14 * cs;
		g = f / max(r, 0.05) * lip * -0.9 * cs;
		c *= vec3(1.05, 1.0, 0.92);
		rough = 0.6; spec = 0.35;
	} else if (m == 15) { // songket: gold-thread stars, bands and bamboo-shoot points on silk
		vec2 q = uv * 11.0;
		vec2 cell = floor(q), f = q - cell - 0.5;
		float cs = seen(9.0, px);
		float w = max(px * 11.0, 0.04);
		vec2 af = abs(f);
		float star = min(af.x + af.y, max(af.x, af.y) * 1.45);
		float gold = 1.0 - smoothstep(0.26 - w * 0.5, 0.26 + w * 0.5, star);
		gold *= smoothstep(0.06, 0.06 + w, star);
		float bv = fract(uv.y * 2.75);
		float tooth = abs(fract(uv.x * 11.0) - 0.5) * 2.0;
		float inband = smoothstep(0.7, 0.72, bv);
		float shoots = step(tooth, 1.0 - (bv - 0.74) / 0.16) * step(0.74, bv) * step(bv, 0.9);
		float line = step(0.93, bv);
		gold = mix(gold, max(shoots * 0.9, line), inband);
		gold = mix(0.28, gold, cs);
		float thr = mix(hash21(floor(uv * vec2(70.0, 90.0))), hash21(floor(uv * vec2(420.0, 540.0))), seen(300.0, px));   // (close by: threads, not tiles)
		float glint = step(0.93, thr) * (0.5 + 0.5 * sin(TIME * 2.5 + thr * 900.0)) * seen(45.0, px);
		d = 0.94 + 0.12 * thr * seen(45.0, px);
		c = mix(c, vec3(1.0, 0.76, 0.3), gold * 0.88);
		em = vec3(1.0, 0.78, 0.36) * gold * (0.07 + glint * 0.6) * day;
		metal = gold * 0.3; rough = mix(0.55, 0.32, gold); spec = 0.5; shine = gold * 0.4 + 0.05; rim = 0.22;
	} else if (m == 16) { // pandan mat: fine two-tone diagonal weave
		vec2 q = vec2(uv.x + uv.y, uv.x - uv.y) * 20.0;
		vec2 cell = floor(q), f = q - cell - 0.5;
		float chk = mod(cell.x + cell.y, 2.0);
		float ps = seen(20.0, px);
		float across = mix(f.x, f.y, chk), along = mix(f.y, f.x, chk);
		float dye = step(0.8, hash21(floor(cell / 4.0) + 3.0));     // dyed blocks
		d = mix(0.93, mix(0.82, 1.08, chk) * (1.0 - 0.36 * smoothstep(0.28, 0.5, abs(across))) * (1.0 - 0.2 * smoothstep(0.25, 0.5, abs(along))), ps);
		c = mix(c, c * vec3(0.82, 0.6, 0.5), dye * 0.4);
		g = vec2(-across - along, across * (1.0 - 2.0 * chk) - along * (2.0 * chk - 1.0)) * 0.4 * ps;
		rough = 0.8; spec = 0.17;
	} else if (m == 17) { // glazed ceramic; near-white glaze is painted blue-and-white
		float pool = vnoise(uv * vec2(13.0, 6.0));
		d = 0.89 + 0.2 * pool;
		// Shallow throwing rings beneath the glaze. Keep the painted motif legible over them.
		if (fine_detail > 0.5 && px < 0.009 && v_rim.x < 0.5) {
			vec2 rings = rows(uv.y * 68.0 + pool * 0.6);
			float detail = seen(68.0, px);
			d += (rings.x - 0.5) * 0.12 * detail;
			g.y = -rings.y * 0.065 * detail;
		}
		float white = max(smoothstep(0.76, 0.84, min(c.r, min(c.g, c.b))), step(0.5, UV2.y));
		if (white > 0.0) {
			float bv = uv.y * 6.0;                     // a painted band every sixth of a unit
			float fb = fract(bv), w = max(px * 6.0, 0.05);
			float wave = fb - 0.5 - 0.17 * sin(uv.x * 62.0 + floor(bv) * 2.0);
			float ink = 1.0 - smoothstep(0.05, 0.05 + w, abs(wave));                  // scrolling vine
			vec2 bud = vec2(fract(uv.x * 9.87 + 0.25 * floor(bv)) - 0.5, fb - 0.5);
			ink = max(ink, 1.0 - smoothstep(0.13, 0.13 + w, length(bud * vec2(1.0, 1.1))));
			ink = max(ink, 1.0 - smoothstep(0.04, 0.04 + w, abs(abs(fb - 0.5) - 0.42)));  // border lines
			c = mix(c, mix(vec3(0.1, 0.2, 0.52), vec3(0.24, 0.38, 0.72), pool), ink * white * 0.86 * seen(6.0, px));
		}
		rough = mix(0.26, 0.18, pool); spec = 0.5; shine = 0.29; rim = 0.18;
		coat = 1.0;
	}
#endif

	// no knife edges: within a hand's breadth of a rim the face curves away, up to halfway round to its neighbour
	if (v_rim.x > 0.5) {
		vec2 to = min(uv, v_rim.yz - uv);                    // distance to the nearer rim along u and v
		vec2 way = sign(uv * 2.0 - v_rim.yz);                // which rim that is
		float small = min(v_rim.y, v_rim.z);
		if (v_rim.x > 2.5) {
			float l = length(uv);
			to = vec2(v_rim.y - l); way = uv / max(l, 0.0001); small = v_rim.y;
		} else if (v_rim.x > 1.5) {
			to.x = 9.0; small = v_rim.z;
		}
		float r = min(small * 0.36, 0.016);
		vec2 over = clamp(1.0 - to / r, 0.0, 1.0) * 0.7071 * smoothstep(0.4, 1.4, r / px);
		g -= way * over / sqrt(1.0 - over * over);
#ifndef DIORAMA_LEAF
		// paving that lies in the land keeps its line, but the land creeps over it: earth, and grass in it here and there
		if ((m == 4 || m == 42) && fine_detail > 0.5 && v_rim.x < 1.5 && small > 0.2 && v_wp.y < 0.05 && up > 0.95 && v_wp.y > 0.0) {
			float creep = vnoise(v_wp.xz * 7.0);
			float over_ = 1.0 - smoothstep(0.01, 0.05, min(to.x, to.y) - creep * 0.1 + 0.02);
			c = mix(c, mix(vec3(0.33, 0.255, 0.165), lawn, smoothstep(0.45, 0.6, creep)), over_ * 0.85);
			d = mix(d, 0.95, over_ * 0.7);
		}
#endif
	}

	// bend the normal by the pattern's slope (surface-gradient bump: no tangents or textures needed)
	vec3 r1 = cross(dpy, n0), r2 = cross(n0, dpx);
	float det = dot(dpx, r1);
	vec3 sg = sign(det) * (dot(g, dux) * r1 + dot(g, duy) * r2);
	vec3 n = normalize(max(abs(det), 1e-12) * n0 - sg);

	// contact shade where walls, posts and feet meet the ground, and under floors
	float side = 1.0 - smoothstep(0.3, 0.8, up);
	float contact = mix(1.0, 0.68 + 0.32 * smoothstep(-0.02, 0.3, v_wp.y), side * step(-0.05, v_wp.y));
	contact *= mix(0.88, 1.0, smoothstep(0.0, 0.6, v_wp.y));
	c *= contact;
	// cool light from the sky above, warm bounce from the ground below
	c *= mix(vec3(1.08, 0.98, 0.88), vec3(0.98, 1.0, 1.03), up * 0.5 + 0.5);
	// sunlight thrown back up by the ground onto walls and the undersides of eaves
	em += c * vec3(0.16, 0.11, 0.055) * (1.0 - smoothstep(-0.6, 0.7, up)) * (1.0 - smoothstep(0.2, 1.6, v_wp.y)) * day * (1.0 - 0.7 * wetness);
	// lamplight from the houses near by: strongest low down, on whatever stands in it
	em += c * d * vec3(1.0, 0.6, 0.27) * v_lamp * (0.3 + 0.7 * v_lamp) * (1.0 - smoothstep(0.3, 1.5, v_wp.y)) * (0.55 + 0.45 * max(1.0 - up, 0.0));

	// Absorbent surfaces darken in rain. Only exposed, sealed surfaces hold a film of water.
	float wet = wetness * smoothstep(-0.1, 0.6, up);
	float film = 0.0;
#ifndef DIORAMA_LEAF
	if (m == 19) wet *= 0.25;
	// thatch, timber, woven walls and earth have drunk the rain: they stay dark when the film is gone, the sunny side for a shorter while
	if (soaked > 0.01 && (m == 1 || m == 2 || m == 3 || m == 4 || m == 13 || m == 14 || m == 33 || m == 40 || m == 41)) {
		float drunk = damp_left(0.25, max(0.0, dot(n0, key)) * sun_key.w, v_id * 0.5 + d * 0.3) * smoothstep(-0.25, 0.5, up) * (1.0 - wet);
		vec3 dark = vec3(m == 1 ? 0.68 : 0.74);
		// the ground of a plot dries with the land it wears out into (MB.soil), or its edge would show as long as it is wet
		if (m >= 40 && UV2.y > 0.0) {
			dark = mix(dark, damp_soil(m == 40 ? 1.0 : 0.0), UV2.y);
			drunk = mix(drunk, damp_left(0.2, sun_key.w * 0.6, 0.5), UV2.y);
		}
		c *= mix(vec3(1.0), dark, drunk);
	}
	// Trunks soak up rain along their sides. The crown stays matte beneath its outer leaves.
	if (m >= 50 && m <= 52) { wet = max(wet * 0.6, m < 52 ? wetness * 0.55 : 0.0); }
	if (wet > 0.01) {
		if (m == 5 || m == 6 || m == 8 || m == 17 || m == 30 || m == 37 || m == 38 || coat > 0.0)
			film = wet;
		else if (m == 4 || m == 20 || m == 42)
			film = wet * smoothstep(0.32, 1.0, d);  // bare stone, less where moss has taken hold
		else if (m == 2 || m == 13 || m == 14 || m == 33)
			film = wet * 0.32;
	}
#else
	if (!soft) film = 0.65 * wet * seen(16.0, px);
#endif
	coat = max(coat, film * 0.72);
	c *= d * (1.03 - 0.37 * wet);
	rough = mix(rough, min(rough, 0.38), film);
	spec = mix(spec, max(spec, 0.35), film);
	shine += film * 0.08;

	// Reflections stay aligned with the horizon as the camera moves. Metals tint the reflected light.
	float edge = 1.0 - clamp(dot(n, VIEW), 0.0, 1.0);
	float grazing = edge * edge * edge;
	if (shine > 0.0) {
		float elevation = dot(reflect(-VIEW, n), up_v);
		vec3 light = mix(vec3(0.23, 0.16, 0.09) * day, sky_reflection, smoothstep(-0.3, 0.65, elevation));
		float metallic = clamp(metal * 2.6, 0.0, 1.0);
		vec3 tint = mix(vec3(1.0), c * 1.45, metallic);
		em += light * tint * shine * (0.14 + 0.42 * metallic + 0.48 * grazing);
	}
	// A smoother clear layer over the grain catches the sky at grazing angles and nearby lamps at night.
	if (coat * fine_detail > 0.01) {
		vec3 nc = normalize(n0 * 3.0 + n);
		vec3 r = reflect(-VIEW, nc);
		float turn = 1.0 - clamp(dot(nc, VIEW), 0.0, 1.0);
		float elevation = dot(r, up_v);
		float sky_ = smoothstep(-0.24, 0.64, elevation);
		float glint = sun_key.w > 0.0 ? pow(clamp(dot(r, key), 0.0, 1.0), 128.0) * sun_key.w : 0.0;
		float veil = 0.105 + 0.61 * turn * turn * turn;
#ifdef DIORAMA_LEAF
		veil = min(veil, 0.2);
#endif
		float lamps = v_lamp * (1.0 - smoothstep(0.0, 0.35, abs(elevation - 0.12)));
		c *= 1.0 - 0.11 * coat;
		vec3 heaven = sky_reflection;
		if (sky_clouds.w > 0.0 && sky_ > 0.0) {   // light and dark go over it as the clouds pass
			vec3 rw = mat3(INV_VIEW_MATRIX) * r;
			float cloud = smoothstep(0.3, 0.8, vnoise(rw.xz / (rw.y + 0.7) * 2.6 + v_wp.xz * 0.35 + sky_clouds.xy * 2.0));
			heaven *= mix(vec3(0.8), 0.7 + cloud_light.rgb * 0.75, cloud * sky_clouds.w);
		}
		em += (heaven * veil * sky_ + vec3(1.0, 0.86, 0.62) * glint * 0.82
			+ vec3(1.0, 0.62, 0.28) * lamps * (0.12 + veil)) * coat;
	}
	em += c * sky_reflection * grazing * rim * max(0.0, 0.42 + 0.58 * up) * step(0.0002, bend);
	// A narrow warm edge on the sunward side of a silhouette. Leave flat walls alone.
	if (fine_detail > 0.5) {
		float rim_light = smoothstep(0.12, 0.88, dot(n, key)) * edge * edge * sun_key.w;
		rim_light *= mix(1.0, 0.24, smoothstep(0.38, 0.88, sun_key.y)) * (1.0 + 0.9 * cloud_light.a);   // (most of all in the golden hour)
#ifdef DIORAMA_LEAF
		rim_light *= 0.42 + 0.5 * dab;
#else
		rim_light *= 0.40 * smoothstep(0.0002, 0.009, bend);
#endif
		em += (c + 0.09) * vec3(1.0, 0.76, 0.43) * rim_light;
	}

	// One light for all that grows: as the light goes, leaves and bark lose their own colours and draw together, as they do
	// for the eye. (Bark is paler than a leaf by day; left so, trunks stood out of the dark crowns like posts of pink stone,
	// and the yellower crowns glowed among the others when the people beside them were in the dusk already.)
	float late = smoothstep(0.36, 0.8, night_glow);
#ifndef DIORAMA_LEAF
	if (m < 50 || m > 52) late = 0.0;
#endif
	if (late > 0.0) {
		float grey = dot(c, vec3(0.3, 0.59, 0.11));
#ifdef DIORAMA_LEAF
		vec3 dusk_ = vec3(0.66, 0.92, 0.82) * grey * (1.0 - 0.45 * grey);
		c = mix(c, dusk_, late * (soft ? 0.45 : 0.72));
		BACKLIGHT *= 1.0 - 0.8 * late;
		em = mix(em, vec3(dot(em, vec3(0.3, 0.59, 0.11))), late * 0.5 * (1.0 - v_lamp));
#else
		if (m == 52) c = mix(c, vec3(0.66, 0.92, 0.82) * grey * (1.0 - 0.45 * grey), late * 0.72);
		else {
		vec3 dusk_ = vec3(0.6, 0.62, 0.5) * grey / (1.0 + 3.4 * grey);   // (the pale trunks most of all)
		c = mix(c, dusk_, late * 0.85);
		}
#endif
	}
	NORMAL = n;
	ALBEDO = c;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = spec;
	AO = mix(0.78, 1.0, clamp(up * 0.5 + 0.62, 0.0, 1.0)) * mix(0.85, 1.0, contact);
	EMISSION = em;
}
