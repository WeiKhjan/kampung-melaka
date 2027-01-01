// After the rain. `wetness` is the film that stands on everything in a shower and is gone within a minute; `soaked` is what the earth,
// the thatch and the timber have drunk, and that goes slowly (DaySky.soaked), the open and sunny places first.
global uniform float soaked;

// How dark it still is here. cover: 0 open to the sky .. 1 under trees or close to a wall; sun: 0..1, how the sun falls on it;
// patchy: a noise about 0.5, so that it dries in spots. (`last`: it is dry here when so much is left elsewhere.)
float damp_left(float cover, float sun, float patchy) {
	float last = 0.52 - 0.4 * cover + 0.16 * sun + (patchy - 0.5) * 0.5;
	return smoothstep(last, last + 0.42, soaked * 1.42);
}

// What damp soil is darkened by, from a lawn (0) to trodden earth (1): the land and the plots that wear out into it say the same.
vec3 damp_soil(float worn) {
	return mix(vec3(0.84, 0.88, 0.86), vec3(0.6, 0.57, 0.56), worn);
}

// The water that stands in the hollows of stone and trodden earth: its edge draws in as it dries, its middle stays as it was.
// pooled: 0..1, how full they are; hollow: a noise, low = deep
float pool_here(float pooled, float hollow) {
	float rim = mix(0.25, 0.47, pooled);
	return (1.0 - smoothstep(rim - mix(0.07, 0.18, pooled), rim, hollow)) * smoothstep(0.0, 0.12, pooled);
}
