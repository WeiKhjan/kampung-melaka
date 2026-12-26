shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;
global uniform float night_glow;
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float a = smoothstep(1.0, 0.0, d);
	a = a * a * (0.75 + 0.25 * sin(TIME * 2.3 + NODE_POSITION_WORLD.x * 3.0));
	ALBEDO = vec3(1.0, 0.62, 0.25) * a * night_glow * 0.95;
}
