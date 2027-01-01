// The crowns of the trees: small cards with a bunch of leaves each (card_way.gdshaderinc, scripts/crowns.gd). Lit as the round
// crown they sit on, not as the flat things they are; the rest is as with all leaves (diorama_inc, DIORAMA_LEAF), but worked out for
// each corner instead of each point of the picture: a wood is many layers of leaves.
global uniform float night_glow;
global uniform vec4 sun_key;
global uniform float wind_power;
global uniform float wetness;
global uniform vec3 sky_reflection;
global uniform vec4 season;
global uniform vec4 cloud_light;   // a: how much of a golden hour it is
uniform sampler2D land_map : repeat_disable, filter_linear, hint_default_black;
uniform sampler2D dusk_map : repeat_disable, filter_linear, hint_default_white;
uniform float map_size = 48.0;
#include "card_way.gdshaderinc"
#ifdef SEE_HOLE
#include "see_way.gdshaderinc"
varying flat float v_gone;
#endif
varying vec2 v_leaf;    // where on the sheet
varying vec3 v_face;    // which way the crown faces, as the eye sees it
varying vec3 v_color;
varying vec3 v_own;     // light of its own: what finds its way in between small leaves, lamps, the edge toward the sun
varying vec3 v_through; // ...and what shines through the leaves at the rim of the crown
varying float v_shade;

float hash21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1, 0)), f.x), mix(hash21(i + vec2(0, 1)), hash21(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	mat3 m = mat3(MODEL_MATRIX);
	float size = length(m[1]);
	vec3 mid = card_middle(VERTEX, NORMAL, UV);
	vec3 wp = (MODEL_MATRIX * vec4(mid, 1.0)).xyz;
	vec3 nw = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	vec3 nv = mat3(VIEW_MATRIX) * nw;
	float facing = nv.z;
	float there = 1.0;
	if (PROJECTION_MATRIX[3][3] < 0.5) {   // (out of somebody's eyes, Eyes: every crown is seen from its own side, and no leaf hangs right before them)
		vec3 to = CAMERA_POSITION_WORLD - wp;
		float d = length(to);
		facing = dot(nw, to) / max(d, 0.001);
		there = smoothstep(0.3, 0.7, d);
	}
	v_leaf = on_sheet(UV2);
#ifdef SEE_HOLE
	v_gone = see_haze.y > 0.0 ? hazed(MODEL_MATRIX[3].xyz, map_size) : 0.0;
	// (only in the player's own flat view: its shadow stays, and it stands in the photographs of the album, taken from elsewhere)
	if (PROJECTION_MATRIX[3][3] > 0.5 && see_at.w > 0.02 && dot(INV_VIEW_MATRIX[2].xyz, see_dir) > 0.9995) {
		v_gone = max(v_gone, crown_gone(MODEL_MATRIX[3].xyz, size));
	}
#endif
	// the wind: the sway of diorama_inc, so that leaf and branch move together, and the bunch nods a little on its twig
	float sway = 1.0 - COLOR.a;
	float ph = wp.x * 0.7 + wp.z * 0.9;
	float k = sway * (0.6 + wind_power) * (0.7 + 0.5 * sin(wp.x * 0.32 + wp.z * 0.21 - TIME * 0.9));
	vec3 move = vec3(sin(TIME * 1.3 + ph) * 0.07 + sin(TIME * 4.7 + ph * 5.0) * 0.012, 0.0, cos(TIME * 1.1 + ph * 1.3) * 0.05 + cos(TIME * 5.3 + ph * 6.0) * 0.01) * k;
	float nod = sin(TIME * 2.1 + ph * 7.0 + wp.y * 9.0) * 0.16 * k;
	vec2 at = vec2(UV.x - UV.y * nod, UV.y + UV.x * nod) * size;
	// (on the far side of the crown, where nobody sees it, it draws in: half of the leaves need no painting)
	at *= smoothstep(-0.2, 0.1, facing) * there;
	if (dot(INV_VIEW_MATRIX[2].xyz, sun_key.xyz) > 0.9999) {   // (this is the sun looking)
		// a bunch turned to the sun would cut straight through the same bunch as the player sees it, and leave half of it dark
		move -= INV_VIEW_MATRIX[2].xyz * length(UV) * size;
		at = shadeless(UV2) ? vec2(0.0) : at;
	}
	VERTEX = mid + into_mesh(move + INV_VIEW_MATRIX[0].xyz * at.x + INV_VIEW_MATRIX[1].xyz * at.y, m);
	v_face = nv + vec3(UV, 0.0) * (0.5 * size / max(length(at), 0.02));

	float day = 1.0 - night_glow * 0.8;
	float up = nw.y;
	vec3 c = COLOR.rgb;
	// the year, as in diorama_inc: what is green deepens in the wet months and pales toward gold in the dry ones
	float leafy = clamp((c.g - max(c.r, c.b)) * 7.0, 0.0, 1.0);
	c *= mix(vec3(1.0), vec3(0.8, 0.95, 0.9), season.x * leafy);
	c = mix(c, c * vec3(1.24, 1.05, 0.7), season.y * leafy * mix(1.0, 0.42, smoothstep(0.2, 1.1, wp.y)));
	float patchy = vnoise(wp.xz * 0.55 + wp.y * 0.3);
	c *= mix(vec3(1.0), mix(vec3(0.72, 0.87, 1.02), vec3(1.11, 1.04, 0.78), patchy), 0.12 + 0.6 * leafy);
	c *= mix(0.9, 1.06, smoothstep(0.0, 1.7, wp.y)) * mix(0.88, 1.0, smoothstep(0.0, 0.6, wp.y)) * 1.06;
	c *= mix(vec3(1.08, 0.98, 0.88), vec3(0.98, 1.0, 1.03), up * 0.5 + 0.5);
	float wet = wetness * smoothstep(-0.1, 0.6, up);
	float lamp = night_glow > 0.01 ? textureLod(land_map, wp.xz / map_size, 0.0).g * textureLod(dusk_map, wp.xz / map_size, 0.0).r * night_glow : 0.0;
	vec3 own = c * vec3(0.17, 0.2, 0.1) * day;
	own += c * vec3(1.0, 0.6, 0.27) * lamp * (0.3 + 0.7 * lamp) * (1.0 - smoothstep(0.3, 1.5, wp.y)) * (0.55 + 0.45 * max(1.0 - up, 0.0));
	float edge = 1.0 - clamp(facing, 0.0, 1.0);
	float toward = dot(nw, sun_key.xyz);
	// a narrow warm edge where the crown turns to the sun
	own += (c + 0.18) * vec3(1.0, 0.73, 0.36) * smoothstep(0.12, 0.88, toward) * edge * edge * sun_key.w * mix(0.66, 0.16, smoothstep(0.38, 0.88, sun_key.y)) * (1.0 + 0.9 * cloud_light.a);
	own += sky_reflection * wet * (0.03 + 0.1 * edge * edge);   // rain on the leaves shows the sky
	c *= mix(1.0, 0.62, wet);
	// and where it turns away from it the light comes through the outermost leaves, yellow and green
	vec3 through = c * vec3(1.5, 1.3, 0.3) * sun_key.w * smoothstep(0.35, 0.95, edge) * (0.3 + 0.7 * smoothstep(0.35, -0.5, toward));
	// one light for all that grows, as the day goes (diorama_inc)
	float late = smoothstep(0.36, 0.8, night_glow);
	float grey = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(c, vec3(0.66, 0.92, 0.82) * grey * (1.0 - 0.45 * grey), late * 0.6);
	own = mix(own, vec3(dot(own, vec3(0.3, 0.59, 0.11))), late * 0.5 * (1.0 - lamp));
	v_color = c;
	v_own = own;
	v_through = through * (1.0 - late);
	v_shade = mix(0.78, 1.0, clamp(up * 0.5 + 0.62, 0.0, 1.0));
}

void fragment() {
	vec3 sheet = texture(leaves, v_leaf).rgb;
	float texels = max(length(dFdx(v_leaf) * vec2(512.0, 256.0)), length(dFdy(v_leaf) * vec2(512.0, 256.0)));
	if (no_leaf(sheet, texels)) {
		discard;
	}
#ifdef SEE_HOLE
	// (the grain of diorama_inc, so that trunk and leaves go together)
	if (v_gone > 0.0 && v_gone > fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) * 0.98 + 0.01) {
		discard;
	}
#endif
	float d = 0.4 + 0.96 * sheet.g;
	NORMAL = normalize(v_face);
	ALBEDO = v_color * d;
	BACKLIGHT = v_color * vec3(0.38, 0.34, 0.13) * (0.5 + 0.6 * sheet.g) * (1.0 - 0.8 * smoothstep(0.36, 0.8, night_glow));
	EMISSION = v_own * d + v_through * (0.35 + 0.75 * sheet.g);
	ROUGHNESS = 0.8;
	AO = v_shade;
}
