// The land and the water beyond the edge of the map (scripts/outland.gd): the one lies under the other, so both have to thin out alike.
const float BEYOND_NEAR = 6.0;    // tiles beyond the edge where the haze begins...
const float BEYOND_FAR = 27.0;    // ...and where nothing is left

// How many tiles beyond the edge p is: 0 on the map.
float beyond(vec2 p, float size) {
	return length(max(max(-p, p - size), vec2(0.0)));
}

// How much of it is still there, along a wandering line.
float beyond_haze(vec2 p, float way) {
	float w = sin(p.x * 0.31 + 1.7 * sin(p.y * 0.23)) + sin(p.y * 0.37 - p.x * 0.17 + 2.0) + 0.5 * sin((p.x + p.y) * 0.83);
	return 1.0 - smoothstep(BEYOND_NEAR, BEYOND_FAR, way + 1.5 * w * smoothstep(1.0, 7.0, way));
}
