shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
// The glow of the lamps themselves in the night air close to a lit building: a wide, very soft skirt.
// The light that lies on the ground is painted by ground.gdshader from Look's land_map.
global uniform float night_glow;
varying flat float beat;
void vertex() {
	float s = NODE_POSITION_WORLD.x * 3.0 + NODE_POSITION_WORLD.z * 5.0;
	beat = 0.93 + 0.07 * sin(TIME * 1.9 + s) * sin(TIME * 4.3 + s * 2.0);
}
void fragment() {
	float d = clamp(1.0 - length(UV - 0.5) * 2.0, 0.0, 1.0);
	d = d * d * (3.0 - 2.0 * d);
	ALBEDO = vec3(0.26, 0.125, 0.045) * d * night_glow * night_glow * beat;
}
