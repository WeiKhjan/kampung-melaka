shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// The cloth of a state flag on its staff (scripts/hall_flag.gd): the state's own picture, whole and the right way
// round, on dyed cotton that stands in the village's light like the walls beside it.
// The mesh lies in x 0..1 (hoist to fly) and y -0.5..0, UV = the picture; left of it (UV2.x 1) the canvas heading
// and (UV2.x 2) the cords round the staff. Everything that moves is here, nothing in script: folds roll out from
// the staff with the wind of the game, a squall whips the cloth, and in steady rain it is heavy and hangs.
// Its light is the game's own: the sun of the hour on the folds' real slopes, the shade of the hall, the mist,
// the night. Thin cloth lets the sun through: with the sun behind it the folds glow where they face it.
// Seen from behind it is the same cloth, so the picture is mirrored there, as on a real flag.
global uniform float wind_power;
global uniform float precipitation;
global uniform vec4 sun_key;        // xyz towards the sun
global uniform float night_glow;
global uniform float fine_detail;   // 0 in the Saver setting: no weave
uniform sampler2D flag : source_color, filter_linear_mipmap, repeat_disable;
// the dye (HallFlag.DYE, and HallFlag.dyed says the same in script): how much of the picture's colour is kept,
// how far black is lifted, how much it is greyed, the warmth of the thread
uniform vec4 dye = vec4(0.72, 0.03, 0.1, 0.0);
uniform vec3 thread = vec3(1.0, 0.96, 0.88);
varying float v_thin;   // how much sun comes through here (fragment to light)
varying float v_flat;   // how squarely the cloth still faces its own front: 1 flat, less on the flank of a fold
varying float v_side;   // which flank of a fold: towards the fly (+) or back towards the staff (-)
#include "flag_wave.gdshaderinc"

void vertex() {
	v_flat = 1.0;
	v_side = 0.0;
	if (UV.x >= 0.0 && UV2.x < 0.5) {
		float ph = flag_phase(NODE_POSITION_WORLD);
		vec3 p = flag_at(UV, ph, TIME, wind_power, precipitation);
		vec3 pu = flag_at(UV + vec2(0.02, 0.0), ph, TIME, wind_power, precipitation);
		vec3 pv = flag_at(UV + vec2(0.0, 0.04), ph, TIME, wind_power, precipitation);
		VERTEX = p;
		NORMAL = normalize(cross(pv - p, pu - p));
		v_side = NORMAL.x;
		v_flat = NORMAL.z;
	}
	// its shadow is thrown from a little way behind it, along the sun's own ray,, so that thin cloth does not stand in its own shade
	// (the sun that comes through it is its light)
	if (IN_SHADOW_PASS) {
		VERTEX -= (sun_key.xyz * mat3(MODEL_MATRIX)) * 0.6 / dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz);
	}
}

void fragment() {
	vec2 uv = UV;
	float px = max(length(dFdx(uv)), length(dFdy(uv)));
	vec3 c;
	float thin = 1.0;   // how much sun comes through
	if (UV2.x > 1.5) {          // cords of hemp
		c = vec3(0.42, 0.31, 0.17) * (0.85 + 0.15 * sin(uv.y * 900.0));
		thin = 0.0;
	} else if (UV2.x > 0.5) {   // the heading: a band of stout canvas, stitched
		c = vec3(0.55, 0.47, 0.33);
		c *= 1.0 - 0.12 * smoothstep(0.012, 0.008, abs(uv.x + 0.009)) * (1.0 - smoothstep(0.004, 0.012, px));
		thin = 0.15;
	} else {
		c = texture(flag, uv).rgb;
		// dyed cotton: no screen white and no pitch black, the colours a touch deeper and softer, the white warm
		c = mix(c, vec3(dot(c, vec3(0.3, 0.59, 0.11))), dye.z);
		c = (c * dye.x + dye.y) * thread;
		// the hem: cloth turned over and sewn down round the three free edges
		float edge = min(1.0 - uv.x, 0.5 * min(uv.y, 1.0 - uv.y));
		float hem = 1.0 - smoothstep(0.026, 0.032, edge);
		// (double cloth: paler in the light and less sun through it, a dark line where it is sewn down)
		c *= 1.0 + 0.14 * hem - 0.22 * smoothstep(0.012, 0.0, abs(edge - 0.034));
		thin = 1.0 - 0.5 * hem;
		if (fine_detail > 0.5) {   // the weave, close by
			float weave = sin(uv.x * 420.0) * sin(uv.y * 210.0);
			c *= 1.0 + 0.04 * weave * (1.0 - smoothstep(0.0012, 0.003, px));
		}
		c *= 1.0 - 0.22 * precipitation;   // wet cloth is darker
	}
	// a fold has a light side and a dark side, whatever the hour: the flank turned to the fly is in the day's warm
	// light, the one turned back to the staff in shade, and shade here is cool blue-violet as under the eaves,
	// never grey; the turn at the crest is crisp
	float side = smoothstep(-0.34, 0.0, v_side);   // (what lies flat is in the light)
	c *= mix(vec3(0.66, 0.66, 0.84), vec3(1.16, 1.11, 1.0), side);
	c *= 1.0 - 0.25 * night_glow;   // by night it is cloth in the dark, the palest thing there, and no lamp
	ALBEDO = c;
	ROUGHNESS = 0.9;
	SPECULAR = 0.15;
	v_thin = thin;
}

void light() {
	float thin = v_thin;
	float nl = dot(NORMAL, LIGHT);
	// a soft cloth takes light a little round the bend; what faces away lets some of it through
	float lit = clamp((nl + 0.18) / 1.18, 0.0, 1.0) * 0.8;
	float through = clamp(0.25 - nl * 0.8, 0.0, 0.75) * thin * (0.2 + 0.8 * sun_key.w);   // (the moon does not shine through)
	DIFFUSE_LIGHT += (lit + through) * ATTENUATION * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW);
	SPECULAR_LIGHT += pow(clamp(dot(NORMAL, h), 0.0, 1.0), 14.0) * 0.05 * ATTENUATION * LIGHT_COLOR;
}
