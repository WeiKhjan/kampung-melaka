shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// The cloth of a state flag on its staff (scripts/hall_flag.gd): a real picture, shown whole and in its own colours.
// The mesh lies in x 0..1 (hoist to fly) and y -0.5..0, UV = the picture. Everything that moves is here, nothing in
// script: the folds run out from the staff with the wind of the game, a squall whips the cloth, and in steady rain
// it is heavy and hangs. Seen from behind it is the same cloth, so the picture is mirrored there, as on a real flag.
global uniform float wind_power;
global uniform float precipitation;
global uniform float night_glow;
uniform sampler2D flag : source_color, filter_linear_mipmap, repeat_disable;
varying float v_fold;
#include "flag_wave.gdshaderinc"

void vertex() {
	float fold;
	flag_wave(VERTEX, UV, NODE_POSITION_WORLD, TIME, wind_power, precipitation, fold);
	v_fold = fold;
}

// What has to be given so that the game's tone curve (filmic, white 3) puts out exactly `y`: the flag keeps its colours.
vec3 untone(vec3 y) {
	const float ka = 0.88;
	const float kb = 0.6;
	const float kc = 0.1;
	const float kd = 0.2;
	const float ke = 0.01;
	const float kf = 0.3;
	const float kw = 3.0;
	float wt = (kw * (ka * kw + kc * kb) + kd * ke) / (kw * (ka * kw + kb) + kd * kf) - ke / kf;
	vec3 t = min(y, vec3(1.0)) * wt + ke / kf;
	vec3 qa = ka * (1.0 - t), qb = kc * kb - t * kb, qc = kd * ke - t * kd * kf;
	return (-qb + sqrt(max(qb * qb - 4.0 * qa * qc, vec3(0.0)))) / (2.0 * qa);
}

void fragment() {
	vec3 c = texture(flag, UV).rgb;
	float shade = 1.0 - 0.17 * clamp(0.5 + 0.5 * v_fold, 0.0, 1.0) - (FRONT_FACING ? 0.0 : 0.07);   // a fold's far side, and the side away from us
	vec3 dusk = mix(vec3(1.0), vec3(0.36, 0.42, 0.56), night_glow);            // by night it is cloth in the dark, not a lamp
	vec3 grey = mix(vec3(1.0), vec3(0.8, 0.84, 0.88), precipitation);        // under rain clouds nothing is in the sun
	ALBEDO = untone(c * shade * dusk * grey);
}
