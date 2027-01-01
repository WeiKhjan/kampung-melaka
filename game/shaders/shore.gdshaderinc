// Waves on a sea beach. The water (water.gdshader), the sand (ground.gdshader) and the foam round the rocks
// (fall.gdshader) share this, because they have to agree on where every wave is. Nothing here reads a texture.
// Lengths are tiles; `up` is how far up the sand from the still waterline a point lies (negative: out at sea).
uniform float waves = 0.0;          // how much surf this place has (Terrain.SITES "waves"; 0: none, the water lies calm)
const float WAVE_EVERY = 6.4;       // seconds from one wave to the next at one spot, on average
const float WAVE_OUT = 2.7;         // how far out a swell line first shows
const float WAVE_IN = 0.52;         // share of that time it takes to come in; the rest is the run up the sand and back

// The clock of the waves at p: its whole part numbers the wave, its fraction says how far that wave has got.
// Places along the shore are not struck together, and (fine > 0.5) the gaps between waves are never quite the same.
float wave_clock(vec2 p, float t, float fine) {
	float ph = t / WAVE_EVERY + 0.33 * sin(p.x * 0.13 + p.y * 0.05) + 0.27 * sin(p.y * 0.11 - p.x * 0.07 + 2.0);
	return ph + fine * (0.085 * sin(t * 0.37) + 0.055 * sin(t * 0.23 + 1.0));
}

// How strong wave number n is at p (0.2..1): each one is high on some stretches of the shore and low on others.
float wave_strength(vec2 p, float n) {
	float a = 0.5 + 0.5 * sin(n * 2.399 + p.x * 0.29 + p.y * 0.23);
	float b = 0.5 + 0.5 * sin(n * 4.1 + p.x * 0.11 - p.y * 0.17 + 1.3);
	return (0.5 + 0.5 * a) * mix(0.4, 1.0, smoothstep(0.12, 0.55, b));
}

// How far up the sand a wave of that strength runs. rough: 1 in fair weather, more in rain.
float wave_reach(float strength, float rough) {
	return (0.16 + 0.6 * waves * rough) * strength;
}

// Where a wave is at u (the fraction of the clock): x = `up` of its foam front, y = `up` of the edge of the sheet of
// water behind it (the same until the sheet slides back), z = 0 while it comes in, then 0..1 through run-up and return.
vec3 wave_front(float u, float reach) {
	if (u < WAVE_IN) {
		float x = -WAVE_OUT * (1.0 - u / WAVE_IN);
		return vec3(x, x, 0.0);
	}
	float v = (u - WAVE_IN) / (1.0 - WAVE_IN);
	float top = reach * sin(min(v / 0.26, 1.0) * 1.5708);   // it slows as it climbs, and the foam stays where it stopped
	return vec3(top, mix(top, -0.12, smoothstep(0.3, 0.92, v)), v);
}

// How wet the sand still is, `since` wave-times after the water left it: dark at first, then drying slowly.
float wave_damp(float since) {
	return 1.0 - smoothstep(0.0, 1.3, since);
}

// The half of the surf that the sand does (ground.gdshader, and outland.gdshader beyond the edge of the map): each wave runs up the
// sand as a thin sheet with a lacy front, stops, slides back and leaves the sand dark and a few scraps of foam.
// up: tiles up the sand from the still waterline, ph: the clock, sea: how much this is the open sea, rag: how ragged the line is here,
// lace: 0..1, where the foam has its holes. x the sheet of water, y its foam, z how wet the sand is, w how deep the sheet is
vec4 wave_on_sand(vec2 p, float up, float ph, float sea, float rain, float rag, float lace, float fine) {
	float rough = 1.0 + 0.6 * rain;
	float wn = floor(ph);
	float u = ph - wn;
	float strength = wave_strength(p, wn);
	vec3 w = wave_front(u, wave_reach(strength, rough) * sea);
	float at = up + rag;
	float since = u - WAVE_IN - 0.26 * (1.0 - WAVE_IN);    // wave-times since this one stood at its highest
	// wet sand: under this wave and where it has been, and (drying) where the one before it came
	float damp = smoothstep(0.03, -0.03, at - w.x) * wave_damp(max(since, 0.0));
	if (fine > 0.5) damp = max(damp, smoothstep(0.03, -0.03, at - wave_reach(wave_strength(p, wn - 1.0), rough) * sea) * wave_damp(since + 1.0));
	vec4 o = vec4(0.0, 0.0, damp, 0.0);
	if (w.z > 0.0) {
		// the sheet of water: glassy, with a little of the sea's colour where it is deepest
		// (only from the waterline up, and it comes and goes softly: else the whole bed of the shallows shines from one moment to the
		// next as the wave breaks, and a hard bright end runs along the shore)
		o.x = smoothstep(0.03, -0.05, at - w.y) * smoothstep(-0.4, -0.05, up) * smoothstep(0.0, 0.12, w.z) * (1.0 - smoothstep(0.86, 1.0, w.z));
		o.w = clamp((w.y - at) * 2.5, 0.0, 1.0);
		// its front: a white rim while it climbs, lace behind the rim; then it stays where it stopped and melts
		float behind = w.x - at;
		float rim = smoothstep(-0.015, 0.015, behind) * smoothstep(0.13, 0.04, behind) * (1.0 - smoothstep(0.3, 0.7, w.z));
		float trail = smoothstep(0.0, 0.05, behind) * smoothstep(0.5, 0.08, behind) * lace * (1.0 - smoothstep(0.34, 0.97, w.z));
		o.y = max(rim, trail * 0.85) * (0.5 + 0.5 * strength) * smoothstep(0.0, 0.08, w.z) * sea;
	}
	return o;
}
