shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, world_vertex_coords;
// Rings where raindrops land; each one hops to a new spot every time it plays.
uniform float amount = 0.0;
uniform vec2 centre;
uniform float reach = 13.0;   // how far round the centre, set from the zoom
uniform float map_size = 48.0;
varying float life;
float hash11(float p) { p = fract(p * 0.1031); p *= p + 33.33; p *= p + p; return fract(p); }
void vertex() {
	float id = float(INSTANCE_ID);
	float t = TIME * 1.7 + hash11(id + 3.0);
	float turn = mod(floor(t), 512.0);
	life = fract(t);
	vec2 at = vec2(hash11(id * 1.7 + turn * 7.3), hash11(id * 2.9 + turn * 3.1 + 50.0)) * 2.0 * reach - reach + centre;
	float on = amount > id / 90.0 && min(at.x, at.y) > 0.3 && max(at.x, at.y) < map_size - 0.3 ? 1.0 : 0.0;
	VERTEX = vec3(at.x, 0.05, at.y) + vec3(UV.x - 0.5, 0.0, UV.y - 0.5) * (0.08 + life * 0.42) * on;
}
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float ring = smoothstep(0.6, 0.85, r) * (1.0 - smoothstep(0.88, 1.0, r));
	ALBEDO = vec3(0.86, 0.94, 1.0);
	ALPHA = ring * (1.0 - life) * 0.55;
}
