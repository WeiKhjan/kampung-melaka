// What the water looks like, for the water of the map (water.gdshader) and for the water beyond its edge (outland.gdshader):
// one text, so that no line can show where the one takes over from the other. Whoever includes this has declared noise_tex,
// shallow, middle, deep and the globals first.
// d: tiles out from the bank, flow: 1 a river, 0 the sea, q: the place on the water as the view lies (across it, along it)

// Its own colour: pale where the sand lies just below, then the colour of the place, and darker all the way out.
vec3 water_body(float d, float flow) {
	float k = max(d, 0.0) * mix(1.0, 2.2, flow);
	vec3 c = mix(shallow, middle, smoothstep(0.05, 1.7, k));
	c = mix(c, deep, smoothstep(1.2, 5.5, k));
	return c * mix(vec3(1.0), vec3(0.46, 0.62, 0.76), smoothstep(3.0, 10.0, k) * (1.0 - 0.7 * night_glow));
}

// How much of the ground below it hides: next to nothing at the bank, half of it a tile out, all of it where it is deep.
float water_hides(float d, float flow) {
	return 1.0 - 0.89 * exp(-max(d, 0.0) * mix(0.8, 1.7, flow));
}

// The hour of the low sun. The water stays blue and green; only the ripples that lean to the light carry rose and gold.
// rgb the light, a how much of the water's own colour goes for it
vec4 water_low_sun(vec2 q, vec2 wobble, float tilt, float high) {
	float wide = texture(noise_tex, q * vec2(0.02, 0.05) + vec2(TIME * 0.004, -TIME * 0.007)).r;
	float fine_ = fine_detail > 0.5 ? texture(noise_tex, q * vec2(0.3, 1.05) + wobble * 0.2 + vec2(0.0, TIME * 0.03)).g : 0.36 + wobble.x;
	float lean = 0.5 + (wide - 0.5) * 0.65 + (mix(fine_, 0.36, high) - 0.36) * 1.0 + tilt * 0.3;
	vec3 l = mix(vec3(0.015, 0.115, 0.15), vec3(0.42, 0.33, 0.34), smoothstep(0.34, 0.66, lean));
	l = mix(l, vec3(0.92, 0.56, 0.30), smoothstep(0.54, 0.92, lean));
	return vec4(l, 0.24 + 0.34 * smoothstep(0.34, 0.76, lean));
}

// The sun on single ripples: short soft dashes, as wide as the view sees them
float water_sparks(vec2 q) {
	return smoothstep(1.27, 1.55, texture(noise_tex, q * vec2(0.9, 2.9) + TIME * vec2(0.02, 0.013)).r + texture(noise_tex, q * vec2(1.3, 2.2) - TIME * vec2(0.017, 0.021)).r);
}
