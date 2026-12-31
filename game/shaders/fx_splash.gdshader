shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, world_vertex_coords;
// Rings where raindrops land; each one hops to a new spot every time it plays.
global uniform float precipitation;
global uniform float night_glow;
uniform sampler2D land_map : repeat_disable, filter_linear, hint_default_black;
uniform sampler2D gorge_map : repeat_disable, filter_nearest, hint_default_black;   // no ground to land on (Gorge.mask)
uniform vec2 centre;
uniform float reach = 13.0;   // how far round the centre, set from the zoom
uniform float map_size = 48.0;
varying float life;
varying float visibility;
float hash11(float p) { p = fract(p * 0.1031); p *= p + 33.33; p *= p + p; return fract(p); }
void vertex() {
	float id = float(INSTANCE_ID);
	float t = TIME * 1.7 + hash11(id + 3.0);
	float turn = mod(floor(t), 512.0);
	life = fract(t);
	vec2 seed = vec2(hash11(id * 1.7 + turn * 7.3), hash11(id * 2.9 + turn * 3.1 + 50.0));
	vec2 at = centre + mod(seed * 2.0 * reach - centre + reach, 2.0 * reach) - reach;
	float on = min(at.x, at.y) > 0.3 && max(at.x, at.y) < map_size - 0.3 ? 1.0 : 0.0;
	on *= 1.0 - textureLod(gorge_map, at / map_size, 0.0).r;
	// Fleeting pinpricks on grass, wider rings along the wet lanes.
	float wear = textureLod(land_map, at / map_size, 0.0).r;
	float diameter = (0.035 + life * 0.26) * (0.45 + 0.55 * wear) * (0.6 + 0.4 * precipitation);
	visibility = (0.32 + 0.55 * wear) * (1.0 - 0.52 * night_glow);
	VERTEX = vec3(at.x, 0.03, at.y) + vec3(UV.x - 0.5, 0.0, UV.y - 0.5) * diameter * on;
}
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float ring = smoothstep(0.6, 0.85, r) * (1.0 - smoothstep(0.88, 1.0, r));
	ALBEDO = vec3(0.86, 0.94, 1.0);
	ALPHA = ring * (1.0 - life) * 0.62 * visibility;
}
