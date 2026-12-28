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

void vertex() {
	float u = UV.x;
	float ph = NODE_POSITION_WORLD.x * 0.7 + NODE_POSITION_WORLD.z * 0.9;
	float squall = smoothstep(0.62, 1.0, precipitation);
	float wet = precipitation * (1.0 - squall);
	float live = clamp(0.45 + wind_power * 0.8, 0.4, 1.5) * (1.0 - 0.6 * wet);
	float a = u * 5.6 - TIME * 3.1 + ph;
	float b = u * 10.0 - TIME * 5.3 + ph * 1.7 + UV.y * 1.4;
	float c = u * 15.0 - TIME * 10.5 + ph;
	float grip = u * (0.35 + 0.65 * u);   // held along the staff, freer towards the fly
	VERTEX.z += grip * (sin(a) * 0.07 * live + sin(b) * 0.02 * live + sin(c) * 0.035 * squall);
	// (the camera looks at the cloth face on: what it sees of a fold is the edge rising and falling, and its shade)
	VERTEX.y += grip * (sin(a + 1.1) * 0.03 * live + sin(c + 0.7) * 0.012 * squall);
	VERTEX.x -= u * 0.03 * live * (0.5 + 0.5 * sin(a * 0.5 + 0.4));
	// little wind, or cloth heavy with rain: the fly sinks and the cloth draws in towards the staff
	float sag = clamp(1.15 - live, 0.0, 1.0) * 0.5 + wet * 0.55;
	VERTEX.y -= sag * u * u * 0.36;
	VERTEX.x -= sag * u * u * 0.13;
	v_fold = cos(a) * grip * live;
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
