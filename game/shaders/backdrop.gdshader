shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// The air behind and below the diorama: a soft gradient with slow banks of cloud, so the island floats in weather
// instead of standing in a dark room. Three texture reads per pixel, nothing else.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap, hint_default_white;
uniform vec3 top = vec3(0.4, 0.55, 0.6);
uniform vec3 low = vec3(0.2, 0.32, 0.38);
uniform vec3 puff = vec3(0.7, 0.8, 0.82);
uniform float cover = 0.4;
uniform vec2 shift = vec2(0.0);   // pans a little with the camera: parallax
uniform float span = 1.0;         // height of the view in world units
void fragment() {
	float y = 1.0 - UV.y;
	vec2 p = (UV - 0.5) * vec2(VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, 1.0) * span * 0.012 + shift;
	float a = texture(noise_tex, p * vec2(0.9, 1.9) + vec2(TIME * 0.0016, 0.0)).r;
	float b = texture(noise_tex, p * vec2(2.3, 4.4) - vec2(TIME * 0.0024, 0.3)).r;
	float e = texture(noise_tex, p * vec2(6.1, 10.7) - vec2(TIME * 0.003, 0.1)).r;
	float n = a * 0.56 + b * 0.3 + e * 0.14;
	vec3 c = mix(low, top, smoothstep(0.0, 1.0, y));
	float m = smoothstep(0.42, 0.78, n) * mix(1.0, 0.45, y);
	ALBEDO = mix(c, puff, m * cover);
}
