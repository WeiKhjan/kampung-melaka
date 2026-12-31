shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back, diffuse_burley;
// The land beyond the land (scripts/outland.gd): hills, forest floor and water go on where the map ends, and are lost in haze.
// COLOR.rgb the ground there, UV: (distance to the bank, how much of it is forest)
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 shallow : source_color = vec3(0.5, 0.86, 0.76);
uniform vec3 middle : source_color = vec3(0.13, 0.63, 0.66);
uniform vec3 deep : source_color = vec3(0.04, 0.36, 0.49);
uniform float map_size = 64.0;
uniform float near = 6.0;    // tiles beyond the edge where the haze begins...
uniform float far = 27.0;    // ...and where nothing is left
global uniform float night_glow;
global uniform float wetness;
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 a = texture(noise_tex, wp.xz * 0.045);
	vec4 b = texture(noise_tex, wp.xz * 0.31);
	vec2 out_ = max(max(-wp.xz, wp.xz - map_size), vec2(0.0));
	float way = length(out_);
	vec3 c = COLOR.rgb * (0.66 + 0.68 * b.r) * (0.88 + 0.24 * a.r);
	c *= 1.0 - 0.42 * UV.y;      // under the trees it is dark
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	vec3 slope = vec3(-(b.b - 0.5), 0.0, -(b.a - 0.5)) * 1.1;
	float rough = 0.95 - 0.25 * wetness;
	float spec = 0.15;
	if (UV.x < 0.0) {
		vec4 w = texture(noise_tex, wp.xz * 0.17 + TIME * vec2(0.009, -0.013));
		float d = -UV.x - 0.2 + (w.r - 0.5) * 0.35;
		vec3 sea = mix(shallow, middle, smoothstep(0.0, 0.75, d));
		sea = mix(sea, deep, smoothstep(0.6, 3.6, d)) * (0.86 + 0.28 * w.r);
		sea *= 1.0 - night_glow * 0.66;
		float wet = smoothstep(0.0, 0.12, -UV.x);
		c = mix(c, sea, wet);
		slope = mix(slope, vec3(-(w.b - 0.5), 0.0, -(w.a - 0.5)) * 0.25 * (1.0 - 0.9 * night_glow), wet);
		rough = mix(rough, 0.24, wet);
		spec = mix(spec, 0.5, wet);
	}
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(slope, 0.0)).xyz);
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = spec;
	ALPHA = 1.0 - smoothstep(near, far, way + (a.r - 0.5) * 16.0 * smoothstep(1.0, 7.0, way));
}
