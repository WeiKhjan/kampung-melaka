shader_type spatial;
// Soft dark patch under a building: grounds it on the grass like the contact shadow of a model on a table.
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;
uniform vec2 half_size = vec2(1.0, 1.0);   // footprint half extents in tiles
uniform float soft = 0.55;                 // how far the shade spreads past the footprint
global uniform float night_glow;
void fragment() {
	vec2 p = (UV - 0.5) * 2.0 * (half_size + soft);
	vec2 q = abs(p) - (half_size - 0.25);
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0);
	float a = smoothstep(soft + 0.25, 0.0, d);
	ALBEDO = vec3(0.07, 0.09, 0.05);
	ALPHA = a * a * mix(0.36, 0.2, night_glow);
}
