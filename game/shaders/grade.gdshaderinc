uniform float calm = 0.3;                                    // how far the loudest colours are pulled together
uniform float night = 0.0;                                   // from DaySky
uniform float gloom = 0.0;                                   // 1 = overcast, raining
uniform float fresh = 0.0;                                   // 1 = just after rain
uniform float gold = 0.0;                                    // 1 = low golden sun
uniform float noon = 0.0;                                    // 1 = the sun stands high
uniform vec2 to_sun = vec2(-0.6, -0.8);
uniform vec3 haze_col = vec3(0.8, 0.8, 0.9);
// cloud shadows (driven by Fx): ground position = gnd_o + gnd_x * SCREEN_UV.x + gnd_y * SCREEN_UV.y
uniform float cloud = 0.0;
uniform vec2 gnd_o;
uniform vec2 gnd_x;
uniform vec2 gnd_y;
uniform vec2 cloud_at;
uniform float map_size = 48.0;

float hash21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1, 0)), f.x), mix(hash21(i + vec2(0, 1)), hash21(i + vec2(1, 1)), f.x), f.y);
}

vec3 grade(vec3 col, vec2 uv, vec2 pixel_size) {
	// cloud shadows sliding over the island, and pools of sun between them
	if (cloud > 0.0) {
		vec2 w = gnd_o + gnd_x * uv.x + gnd_y * uv.y;
		vec2 e = smoothstep(vec2(-1.0), vec2(2.0), w) * (1.0 - smoothstep(vec2(map_size - 2.0), vec2(map_size + 1.0), w));
		vec2 p = w * 0.085 + cloud_at;
		float n = vnoise(p) * 0.66 + vnoise(p * 2.7 + 5.0) * 0.34;
		float in_ = e.x * e.y * cloud;
		col *= mix(vec3(1.0), vec3(0.70, 0.80, 0.91), smoothstep(0.46, 0.68, n) * in_);
		col *= 1.0 + vec3(0.1, 0.07, 0.01) * (1.0 - smoothstep(0.24, 0.42, n)) * in_;
	}

	// The same angle as the shafts in the trees, including on a tall screen.
	if (gold > 0.001) {
		vec2 p = (uv - 0.5) * pixel_size.yx / max(pixel_size.x, pixel_size.y);
		float across = dot(p, vec2(-to_sun.y, to_sun.x));
		float beam = vnoise(vec2(across * 7.0 + 3.0, TIME * 0.03)) * 0.62
			+ vnoise(vec2(across * 19.0, TIME * 0.04 + 9.0)) * 0.38;
		float reach = smoothstep(-0.16, 0.64, dot(p, to_sun));
		col += (1.0 - col) * haze_col * (0.03 + 0.17 * smoothstep(0.4, 0.86, beam)) * reach * gold;
	}

	float l = dot(col, vec3(0.3, 0.59, 0.11));
	// greens turn from lime to warm leaf by day, deep teal at night
	float green = max(col.g - max(col.r, col.b), 0.0);
	col += green * mix(vec3(-0.08 + 0.07 * noon, -0.16, 0.19 - 0.08 * noon), vec3(0.0, -0.8, 0.3), night);
	// the loudest colours come towards their neighbours, so that no single roof or banner shouts
	float hi = max(col.r, max(col.g, col.b)), lo = min(col.r, min(col.g, col.b));
	float loud = smoothstep(0.35, 0.9, hi - lo) * calm * (1.0 - night * 0.75);
	col = mix(col, mix(vec3(l), vec3(l) * vec3(1.12, 1.0, 0.82), 0.5), loud);
	// lamplight is the star of the night: push it warmer and brighter
	float lamp = smoothstep(0.02, 0.4, col.r - col.b) * night;
	float lit = smoothstep(0.3, 0.62, hi);   // (only what is bright is lit: gilt ridges and yellow flags away from any lamp lie in the moon's cool light like the rest)
	col = mix(col, l * vec3(0.9, 0.98, 1.16), lamp * (1.0 - lit) * 0.42);
	col += lamp * lit * vec3(0.08, 0.055, -0.015) * (0.4 + col.r);
	float blue = max(col.b - max(col.r, col.g), 0.0);
	col += blue * night * vec3(0.1, 0.1, -0.3);
	col = mix(col, vec3(l) * vec3(0.88, 1.0, 1.08), gloom * 0.26);
	col = mix(vec3(l), col, 1.0 + fresh * 0.14 * (1.0 - night));
	// Shape the contrast with luminance, preserving colour in sunlit straw and faces.
	col = clamp(col, 0.0, 1.0);
	l = dot(col, vec3(0.27, 0.63, 0.10));
	float toe = 1.0 - smoothstep(0.0, 0.48, l);
	float shoulder = smoothstep(0.56, 1.0, l);
	col *= 1.0 + 0.30 * (l - 0.5) * (1.0 - l);
	col += mix(vec3(0.012, 0.042, 0.058), vec3(0.008, 0.023, 0.054), night) * toe;
	col += vec3(-0.024, 0.008, 0.012) * (1.0 - smoothstep(0.22, 0.58, l)) * (1.0 - toe);
	col = mix(col, col * vec3(0.99, 0.968, 0.90) + vec3(0.014, 0.013, 0.026), shoulder);
	// The golden hour: what the low sun strikes turns to gold, what lies in shade goes over to blue and violet, and what is
	// white already stays white.
	float struck = smoothstep(0.12, 0.5, l);
	col *= mix(vec3(1.0), mix(vec3(0.97, 0.95, 1.16), vec3(1.17, 1.045, 0.87), struck), gold * (1.0 - shoulder));
	col += mix(vec3(0.008, 0.002, 0.022), vec3(0.03, 0.012, -0.012), struck) * gold * (1.0 - shoulder);
	// A very soft falloff outside the centre keeps the edges legible on small displays.
	vec2 q = (uv - 0.5) * vec2(1.05, 1.12);
	float v = smoothstep(0.05, 0.65, dot(q, q)) * vignette;
	return col * mix(vec3(1.0), vec3(0.21, 0.27, 0.38), v);
}
