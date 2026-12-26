shader_type spatial;
render_mode cull_back, diffuse_burley;
// COLOR.rgb zone colour, COLOR.a 1 = ground surface / 0 = cut side of the diorama slab
// UV = (grass, sand) weights   UV2 = (signed distance to water, jungle weight)
// noise_tex: R soft noise, G distance to the edge of a pebble-like cell, BA slope of R
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
global uniform float night_glow;
uniform vec3 strata = vec3(1.0);   // tint of the soil and rock layers at the cut edge
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

vec3 soil(out float shine) {
	float run = wp.x + wp.z;
	vec4 w = texture(noise_tex, vec2(run * 0.045, 0.31));
	vec4 g = texture(noise_tex, vec2(run * 0.21, wp.y * 0.55));
	vec4 s = texture(noise_tex, vec2(run * 0.3, wp.y * 0.34));
	float y = wp.y + (w.r - 0.5) * 0.75 + (g.r - 0.5) * 0.1;
	// from the top: humus, topsoil, red laterite, pale clay seam, gravel, grey shale
	vec3 c = vec3(0.07, 0.045, 0.028);
	c = mix(c, vec3(0.2, 0.115, 0.06), smoothstep(-0.2, -0.3, y));
	c = mix(c, vec3(0.42, 0.185, 0.075), smoothstep(-0.62, -0.74, y));
	c = mix(c, vec3(0.5, 0.27, 0.12), smoothstep(-1.2, -1.26, y));
	c = mix(c, vec3(0.62, 0.47, 0.29), smoothstep(-1.5, -1.54, y));
	c = mix(c, vec3(0.27, 0.17, 0.105), smoothstep(-1.72, -1.76, y));
	float gravel = smoothstep(-1.72, -1.8, y) * smoothstep(-2.42, -2.34, y);
	float stone = smoothstep(0.08, 0.24, s.g);
	c = mix(c, vec3(0.44, 0.38, 0.31) * (0.7 + s.r * 0.6), gravel * stone);
	float shale = smoothstep(-2.4, -2.46, y);
	c = mix(c, vec3(0.2, 0.19, 0.2) * (0.75 + 0.5 * step(0.5, fract(y * 5.5)) * 0.5 + g.r * 0.3), shale);
	c *= (0.72 + g.r * 0.56) * strata;
	c *= mix(1.0, 0.62, smoothstep(-2.6, -3.4, wp.y));
	shine = 0.05;
	return c;
}

void fragment() {
	vec3 c = COLOR.rgb;
	float rough = 0.95;
	float spec = 0.1;
	if (COLOR.a < 0.5) {
		c = soil(spec);
	} else {
		vec2 p = wp.xz;
		float wd = UV2.x;
		vec4 big = texture(noise_tex, p * 0.043);
		vec4 mid = texture(noise_tex, p * 0.31 + big.ba * 0.05);
		vec4 fin = texture(noise_tex, vec2(p.x * 0.9 + p.y * 0.35, p.y * 0.9 - p.x * 0.35) * 1.15);
		// lawn: sunlit and shaded patches, short brush strokes
		float strokes = texture(noise_tex, vec2(p.x + p.y * 0.5, p.y * 0.32) * 1.9).r;
		vec3 g = c * (0.56 + big.r * 0.52 + mid.r * 0.3 + (strokes - 0.5) * 0.36);
		g = mix(g, g * vec3(1.22, 1.06, 0.8), smoothstep(0.52, 0.76, big.r + (mid.r - 0.5) * 0.35) * 0.5);
		// jungle floor: leaf litter in browns and golds over moss
		float litter = smoothstep(0.5, 0.6, fin.r) * smoothstep(0.36, 0.56, mid.r);
		g = mix(g, mix(vec3(0.2, 0.11, 0.045), vec3(0.36, 0.22, 0.06), smoothstep(0.55, 0.7, fin.r)), litter * UV2.y * 0.55);
		// sand: wind ripples and coarse grains
		float rip = sin((p.y * 1.0 + p.x * 0.35) * 26.0 + mid.r * 11.0);
		vec3 s = c * (0.86 + big.r * 0.14 + mid.r * 0.1 + rip * 0.025 + (fin.r - 0.5) * 0.12);
		// bare earth and river bed
		vec3 e = c * (0.68 + mid.r * 0.44 + (fin.r - 0.5) * 0.3);
		float bare = max(0.0, 1.0 - UV.x - UV.y);
		c = g * UV.x + s * UV.y + e * bare;
		// pebbles along the river edge
		float band = smoothstep(0.42, 0.1, wd + (mid.r - 0.5) * 0.5) * smoothstep(-0.75, -0.35, wd) * (1.0 - UV.y);
		if (band > 0.01) {
			vec4 pb = texture(noise_tex, p * 0.52);
			float dome = smoothstep(0.05, 0.3, pb.g);
			vec3 pc = mix(vec3(0.3, 0.27, 0.23), vec3(0.6, 0.54, 0.44), pb.r) * (0.75 + dome * 0.45);
			c = mix(c * (1.0 - 0.35 * band), pc, dome * smoothstep(0.35, 0.6, band));
		}
		// wet margin: darker and shinier where the water has just been; follows the lapping waves of the sea
		float lap = 0.09 * sin(TIME * 0.9 + p.x * 0.7) * UV.y;
		float wet = smoothstep(0.34, 0.06, wd + lap + (mid.r - 0.5) * 0.16);
		c *= mix(vec3(1.0), vec3(0.66, 0.6, 0.55), wet);
		rough = mix(rough, 0.42, wet);
		spec = mix(spec, 0.4, wet);
		// caustic light on the bed
		if (wd < -0.2) {
			float c1 = texture(noise_tex, p * 0.23 + TIME * vec2(0.012, 0.009)).g;
			float c2 = texture(noise_tex, p * 0.29 - TIME * vec2(0.011, 0.013) + 0.37).g;
			float web = smoothstep(0.2, 0.0, min(c1, c2) + abs(c1 - c2) * 0.35);
			c += vec3(0.42, 0.46, 0.34) * web * smoothstep(-0.2, -0.45, wd) * (1.0 - night_glow * 0.8);
		}
	}
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = spec;
}
