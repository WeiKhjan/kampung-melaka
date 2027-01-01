// Soft rings round the legs of whoever wades (scripts/wake.gd): each stays where it began, widens and is gone. No texture is read.
uniform vec4 wade_rings[16];                            // x, z, how old (0..1), how strong
uniform vec4 wade_box = vec4(1.0, 1.0, -1.0, -1.0);     // all of them lie within this; empty: nobody wades
vec2 wading(vec2 p) {   // x the light crest, y the dark hollow before it
	vec2 sum = vec2(0.0);
	for (int k = 0; k < 16; k++) {
		vec4 r = wade_rings[k];
		if (r.w <= 0.0) continue;
		float d = length(p - r.xy) - (0.06 + 0.5 * sqrt(r.z));
		float wide = 0.028 + 0.04 * r.z;
		float much = r.w * (1.0 - r.z) * (1.0 - r.z) * smoothstep(0.0, 0.06, r.z);
		vec2 a = vec2(d, d - wide * 1.5) / wide;
		vec2 b = vec2(d + wide * 3.4) / wide;   // a fainter one follows
		sum += (exp(-a * a) + vec2(0.45, 0.0) * exp(-b * b)) * much;
	}
	return min(sum, vec2(1.0));
}
