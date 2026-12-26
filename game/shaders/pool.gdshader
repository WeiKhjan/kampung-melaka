shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;
// Lamplight spilling onto the ground around a lit building: a bright amber core with a wide, dim skirt.
global uniform float night_glow;
varying flat float beat;
void vertex() {
	float s = NODE_POSITION_WORLD.x * 3.0 + NODE_POSITION_WORLD.z * 5.0;
	beat = 0.93 + 0.07 * sin(TIME * 1.9 + s) * sin(TIME * 4.3 + s * 2.0);
}
void fragment() {
	float d = clamp(1.0 - length(UV - 0.5) * 2.0, 0.0, 1.0);
	float a = d * d * (0.7 + 0.3 * d);
	ALBEDO = mix(vec3(1.0, 0.36, 0.1), vec3(1.0, 0.54, 0.2), d) * a * night_glow * beat * 1.15;
}
