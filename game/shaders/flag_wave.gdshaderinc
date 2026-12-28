// How the cloth of a state flag moves: for the flag itself (flag_cloth.gdshader) and for the line round the hall it
// flies at (chosen_line.gdshaderinc), which must lie on the cloth as it is at that moment.
void flag_wave(inout vec3 v, vec2 uv, vec3 node, float time, float wind, float rain, out float fold) {
	float u = uv.x;
	float ph = node.x * 0.7 + node.z * 0.9;
	float squall = smoothstep(0.62, 1.0, rain);
	float wet = rain * (1.0 - squall);
	float live = clamp(0.45 + wind * 0.8, 0.4, 1.5) * (1.0 - 0.6 * wet);
	float a = u * 5.6 - time * 3.1 + ph;
	float b = u * 10.0 - time * 5.3 + ph * 1.7 + uv.y * 1.4;
	float c = u * 15.0 - time * 10.5 + ph;
	float grip = u * (0.35 + 0.65 * u);   // held along the staff, freer towards the fly
	v.z += grip * (sin(a) * 0.07 * live + sin(b) * 0.02 * live + sin(c) * 0.035 * squall);
	// (the camera looks at the cloth face on: what it sees of a fold is the edge rising and falling, and its shade)
	v.y += grip * (sin(a + 1.1) * 0.03 * live + sin(c + 0.7) * 0.012 * squall);
	v.x -= u * 0.03 * live * (0.5 + 0.5 * sin(a * 0.5 + 0.4));
	// little wind, or cloth heavy with rain: the fly sinks and the cloth draws in towards the staff
	float sag = clamp(1.15 - live, 0.0, 1.0) * 0.5 + wet * 0.55;
	v.y -= sag * u * u * 0.36;
	v.x -= sag * u * u * 0.13;
	fold = cos(a) * grip * live;
}
