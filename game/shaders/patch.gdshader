shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley;
// Trodden earth with a ragged edge: under felled jungle tiles and round ore outcrops.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n = texture(noise_tex, wp.xz * 0.31).r;
	float f = texture(noise_tex, wp.xz * 1.1).r;
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	vec3 c = mix(vec3(0.2, 0.115, 0.055), vec3(0.42, 0.28, 0.15), n * 0.7 + f * 0.4);
	c = mix(c, vec3(0.62, 0.47, 0.26), smoothstep(0.62, 0.7, f) * 0.7);   // wood chips and pale grit
	ALBEDO = c;
	ALPHA = smoothstep(1.0, 0.72, r + (n - 0.5) * 0.7) * 0.94;
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
