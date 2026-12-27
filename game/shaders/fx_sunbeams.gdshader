shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, world_vertex_coords, fog_disabled;

// Shafts rise from openings in the trees towards the sun. Geometry in front cuts them off.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 to_sun;
uniform vec3 light;
varying float seed;

void vertex() {
	seed = UV2.x;
	float height = UV.y * (3.0 + seed * 1.8);
	float across = (UV.x - 0.5) * UV2.y * (2.8 - UV.y);
	VERTEX += to_sun * height / max(to_sun.y, 0.48) + INV_VIEW_MATRIX[0].xyz * across;
}

void fragment() {
	// Fine streaks shift together like light passing between swaying branches.
	float x = UV.x + seed + 0.007 * sin(TIME * 0.7 + seed * 41.0);
	float n = texture(noise_tex, vec2(x * 1.35, seed + TIME * 0.013 + 0.07 * UV.y)).r;
	float edges = smoothstep(0.0, 0.38, min(UV.x, 1.0 - UV.x));
	float height = smoothstep(0.0, 0.28, UV.y) * (1.0 - smoothstep(0.33, 1.0, UV.y));
	ALBEDO = light;
	ALPHA = edges * height * smoothstep(0.24, 0.94, n);
}
