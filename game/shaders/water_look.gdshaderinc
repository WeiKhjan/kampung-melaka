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

// The golden hour. The water stays blue and green in its depth; the sky lies on it in lilac, and what leans to the light takes rose
// and gold. cloud: 0..1 how much of a cloud is seen here, lean: 0..1 how far the ripple leans to the light.
// rgb the light, a how much of the water's own colour goes for it
vec4 water_low_sun(float cloud, float lean) {
	vec3 l = mix(vec3(0.13, 0.15, 0.27), cloud_light.rgb * vec3(0.62, 0.62, 0.9), smoothstep(0.35, 0.8, lean));
	l = mix(l, cloud_light.rgb * (0.8 + 0.3 * lean), cloud);
	return vec4(l, 0.24 + 0.1 * lean + 0.36 * cloud);
}

// The path of the low sun on the water, toward it: where the picture shows it at this hour and from this side (DaySky._lay_path), one
// long streak of light that the waves break into dashes. s: the place in the picture (-1..1 across, and up), sparks: water_sparks here,
// band: 0..1 the wind on the water, high: 1 seen from so far up that a wave is smaller than a point of the picture
float sun_streak(vec2 s, float sparks, float band, float high) {
	float off = (s.x - sun_path.w * (0.86 + 0.3 * s.y) + (band - 0.5) * 0.26) / (0.24 - 0.05 * s.y);
	float near = exp(-off * off);
	float dash = smoothstep(1.27 - 0.33 * near, 1.5 - 0.31 * near, sparks);
	return near * mix(dash * (0.6 + 1.2 * near * dash) + 0.34 * smoothstep(0.3, 0.75, band), 0.05 + 0.4 * band, high);
}

// Single ripples, as wide as the view sees them: where the sum is high (1.27 and more), one of them throws the sun back
float water_sparks(vec2 q) {
	return texture(noise_tex, q * vec2(0.61, 2.9) + TIME * vec2(0.02, 0.013)).r + texture(noise_tex, q * vec2(1.07, 2.2) - TIME * vec2(0.017, 0.021)).r;
}
