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
	float swing = min(0.5 + 0.5 * live, 1.0);   // (the folds are there on a still day too, and no deeper in a gale)
	// held along the staff; the folds begin a tenth of the way out and grow to the fly
	float grip = smoothstep(0.03, 0.55, u) * (0.6 + 0.4 * u);
	// two big rolling folds over the whole length, each running down the whole height, a little aslant;
	// nothing fine down the height: a fold is a band, not a patch
	float a = (u + 0.22 * w) * 12.6 - time * 3.1 + ph;
	float b = (u - 0.12 * w) * 19.0 - time * 5.2 + ph * 1.7;
	float c = u * 27.0 + w * 2.0 - time * 10.5 + ph;
	float z = grip * ((sin(a) * 0.088 + sin(b) * 0.012) * swing + sin(c) * 0.022 * squall);
	// the free edge curls
	float tip = smoothstep(0.75, 1.0, u);
	z += tip * tip * 0.018 * swing * sin(w * 3.0 - time * 4.1 + ph * 1.3);
	// the edges rise and fall with the folds (down where a fold comes forward, as the camera above sees it too):
	// the upper and the lower edge are S curves
	float y = -0.5 * w + grip * (-sin(a - 0.3) * 0.056 * swing + sin(c + 0.7) * 0.012 * squall);
	// cloth that is folded is shorter than cloth laid flat
	float x = u - grip * u * 0.15 * swing - u * 0.015 * live * (0.5 + 0.5 * sin(a * 0.5 + 0.4));
	// it hangs from its upper corner: the upper edge dips between hoist and fly, the lower edge bellies a little
	y -= sin(u * 3.14159) * 0.02 * (1.0 - 0.6 * w) + u * u * 0.03;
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
