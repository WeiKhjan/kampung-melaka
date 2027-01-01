shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// The island floats above layers of distant hills and drifting cloud.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap, hint_default_white;
uniform vec3 top = vec3(0.4, 0.55, 0.6);
uniform vec3 low = vec3(0.2, 0.32, 0.38);
uniform vec3 puff = vec3(0.7, 0.8, 0.82);
uniform float cover = 0.4;
uniform float gold = 0.0;
uniform float starlight = 0.0;
global uniform float fine_detail;
uniform float storm = 0.0;
uniform vec2 lightning = vec2(0.0); // horizontal position and strength of light within the clouds
uniform vec2 shift = vec2(0.0);   // pans a little with the camera: parallax
uniform float veil = 0.0;         // the view is turned round: below the land there lies mist, as about it, and not the blue
uniform float span = 1.0;         // height of the view in world units

float ridge(float x, float y, float seed) {
	float a = texture(noise_tex, vec2(x, seed)).r;
	float b = texture(noise_tex, vec2(x * 3.4, seed + 0.2)).r;
	float e = texture(noise_tex, vec2(x * 12.0, seed + 0.5)).r;
	float h = (a - 0.5) * 0.32 + (b - 0.5) * 0.085 + (e - 0.5) * 0.026;
	return smoothstep(h - 0.006, h + 0.006, y);
}

void fragment() {
	float y = 1.0 - UV.y;
	vec2 screen = (UV - 0.5) * vec2(VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, 1.0);
	vec2 p = screen * span * 0.012 + shift;
	float a = texture(noise_tex, p * vec2(0.9, 1.9) + vec2(TIME * 0.0016, 0.0)).r;
	float b = texture(noise_tex, p * vec2(2.3, 4.4) - vec2(TIME * 0.0024, 0.3)).r;
	float e = texture(noise_tex, p * vec2(6.1, 10.7) - vec2(TIME * 0.003, 0.1)).r;
	float n = a * 0.56 + b * 0.3 + e * 0.14;
	vec3 c = mix(low * vec3(0.55, 0.78, 0.93), top * vec3(0.76, 0.92, 1.05), smoothstep(0.0, 0.82, y));
	float bank = 1.0 - smoothstep(0.0, 0.42, abs(UV.y - 0.35));
	c = mix(c, puff, bank * 0.48);
	vec2 delta = screen + vec2(0.56, 0.32);
	c += vec3(0.50, 0.27, 0.115) * gold * exp(-dot(delta, delta) * 4.0);
	if (fine_detail > 0.5) {
		float x = screen.x * 0.42;
		float far_hills = ridge(x + shift.x * 0.16, UV.y - 0.32, 0.24);
		float near_hills = ridge(x * 1.3 + shift.x * 0.34, UV.y - 0.41, 0.76);
		vec3 shade = vec3(0.54, 0.72, 0.88);
		c *= mix(vec3(1.0), shade, (far_hills * 0.45 + near_hills * 0.54) * bank);
		if (starlight > 0.001) {
			vec2 q = (screen + shift * 0.08) * 32.0;
			vec2 id = fract(floor(q) * vec2(0.317, 0.473));
			id += dot(id, id.yx + 29.17);
			float h = fract(id.x * id.y);
			float r = length(fract(q) - 0.2 - 0.6 * fract(id * vec2(9.2, 15.1)));
			float star = (1.0 - smoothstep(0.0, 0.085, r)) * smoothstep(0.80, 1.0, h);
			c += vec3(0.82, 0.92, 1.0) * star * starlight * smoothstep(0.64, 0.92, y) * (1.0 - n);
		}
	}
	float m = smoothstep(0.42, 0.78, n) * mix(1.0, 0.45, y);
	c = mix(c, puff, m * cover);
	if (veil > 0.0) {
		c = mix(c, puff * vec3(0.9, 0.98, 1.07) * (0.74 + 0.3 * n), veil * smoothstep(0.3, 0.75, UV.y));
	}
	// Dense banks have dark undersides. Light spreads through the cloud from behind.
	c *= 1.0 - storm * (0.1 + 0.46 * smoothstep(0.34, 0.7, n + 0.12 * b));
	if (lightning.y > 0.0) {
		vec2 d = UV - vec2(0.5 + lightning.x * 0.48, 0.26);
		float light = 1.0 - smoothstep(0.0, 0.52, length(d * vec2(0.85, 1.2)));
		c += vec3(0.54, 0.7, 1.0) * light * lightning.y * (0.32 + 0.68 * b);
	}
	ALBEDO = c;
}
