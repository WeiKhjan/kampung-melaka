// How the cloth of a state flag moves: for the flag itself (flag_cloth.gdshader) and for the line round the hall it
// flies at (chosen_line.gdshaderinc), which must lie on the cloth as it is at that moment.
// The cloth lies in u 0..1 (hoist to fly) and v 0..1 (down); what has u < 0 is the heading band and the cords
// on the staff, which do not move.

// Where the point (u, v) of the cloth is. `ph`: this staff's own beat (flag_phase).
vec3 flag_at(vec2 uv, float ph, float time, float wind, float rain) {
	float u = max(uv.x, 0.0);
	float w = uv.y;
	float squall = smoothstep(0.62, 1.0, rain);
	float wet = rain * (1.0 - squall);
	float live = clamp(0.45 + wind * 0.8, 0.4, 1.5) * (1.0 - 0.6 * wet);
	float swing = min(0.35 + 0.65 * live, 1.0);   // (the folds are there on a still day too, and no deeper in a gale)
	float grip = u * (0.45 + 0.55 * u);   // held along the staff, freer towards the fly
	// rolling folds that run out from the upper corner at the hoist, slanting down the cloth, and grow to the fly
	float a = (u + 0.42 * w) * 10.5 - time * 3.3 + ph;
	float b = (u - 0.22 * w) * 16.5 - time * 5.7 + ph * 1.7;
	float c = u * 25.0 + w * 3.0 - time * 10.5 + ph;
	float z = grip * ((sin(a) * 0.07 + sin(b) * 0.034) * swing + sin(c) * 0.028 * squall);
	// the free edge curls, the corners more than the middle
	float tip = smoothstep(0.7, 1.0, u);
	z += tip * tip * 0.034 * swing * sin(w * 4.6 - time * 4.1 + ph * 1.3);
	// (the camera looks at the cloth face on: what it sees of a fold is its light and dark side, and the edge
	// rising and falling)
	float y = -0.5 * w + grip * (sin(a + 1.1) * 0.034 * swing + sin(c + 0.7) * 0.012 * squall);
	// cloth that is folded is shorter than cloth laid flat
	float x = u - grip * u * 0.075 * swing - u * 0.02 * live * (0.5 + 0.5 * sin(a * 0.5 + 0.4));
	// it hangs from its upper corner: the upper edge dips between hoist and fly, the lower edge bellies a little
	y -= sin(u * 3.14159) * 0.03 * (1.0 - 0.6 * w) + u * u * 0.03;
	// little wind, or cloth heavy with rain: the fly sinks and the cloth draws in towards the staff
	float sag = clamp(1.15 - live, 0.0, 1.0) * 0.5 + wet * 0.55;
	y -= sag * u * u * 0.33;
	x -= sag * u * u * 0.13;
	return vec3(x, y, z);
}

float flag_phase(vec3 node) {
	return node.x * 0.7 + node.z * 0.9;
}

void flag_wave(inout vec3 v, vec2 uv, vec3 node, float time, float wind, float rain, out float fold) {
	fold = 0.0;
	if (uv.x > 0.0) {
		v = flag_at(uv, flag_phase(node), time, wind, rain);
		fold = v.z;
	}
}
