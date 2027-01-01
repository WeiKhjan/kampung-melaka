// The sky, for whatever mirrors it: water, puddles, a flooded field, glaze (docs/SURFACES.md, "The sky in the water"). One sky for all
// of them, drifting the way the shadows of the clouds slide over the land (Fx). There is no picture of it: whoever includes this asks
// a noise of its own at the place sky_over names.
global uniform vec4 sky_clouds;    // xy how far they have drifted, z how much of the sky they fill, w how clearly water shows them (0: not at all, Saver)
global uniform vec4 cloud_light;   // rgb their colour at this hour, a how much of a golden hour it is (DaySky.golden)

// Which part of the sky a level mirror shows at this spot of the picture. A far thing keeps its place on the screen while the water
// slides away beneath it; only a little of the way goes with the land (p). uv: SCREEN_UV, tall: height of the picture for its width,
// PROJECTION_MATRIX[0][0] / [1][1] (less than nothing where the renderer counts the picture from the top, and that turns uv the right way up)
vec2 sky_over(vec2 p, vec2 uv, float tall, mat4 inv_view) {
	vec2 s = (uv * 2.0 - 1.0) * vec2(1.0, tall) * pow(abs(tall) * 1.78, -0.3);   // (on a phone held upright the clouds are no smaller than on a wide screen)
	vec2 away = -normalize(inv_view[2].xz + vec2(0.0001));
	return inv_view[0].xz * s.x + away * s.y * 2.1 + p * 0.016;
}

// The same place for a real lens (Eyes: out of somebody's eyes): which part of the sky lies in this direction. The sky itself is drawn by it, too
// (sky_dome.gdshader), so that the water shows the cloud that stands over it. r: the way one looks, or the way a mirror sends the look on
vec2 sky_real(vec3 r) {
	return r.xz / (max(r.y, 0.0) + 0.16) * 0.9;
}
