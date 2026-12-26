shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, world_vertex_coords, fog_disabled;
// Soft puffs moved entirely on the GPU: kitchen smoke (rises and leans with the wind) and river mist (drifts).
// Every vertex sits at the puff's origin; UV is the corner, UV2 = (start of its cycle, size).
global uniform float wind_power;
global uniform float night_glow;
uniform vec3 tint = vec3(0.93, 0.92, 0.9);
uniform float amount = 0.0;    // 0 collapses the puffs, so an idle column costs nothing
uniform float rise = 1.7;
uniform float speed = 0.13;
uniform float drift = 0.0;     // > 0: mist wandering sideways instead of rising
varying float fade;
void vertex() {
	float life = fract(TIME * speed + UV2.x);
	float seed = UV2.x * 17.0 + VERTEX.x * 1.7 + VERTEX.z;
	vec3 p = VERTEX;
	float lean = life * life * (0.5 + wind_power * 1.2);
	p += vec3(lean + sin(TIME * 0.9 + seed + life * 5.0) * 0.07 * life, life * rise, -lean * 0.5);
	p.xz += drift * vec2(life - 0.5, (life - 0.5) * 0.35);
	float size = amount > 0.004 ? UV2.y * mix(0.35 + drift, 1.25 + drift, life) : 0.0;
	vec2 k = (UV - 0.5) * 2.0;
	VERTEX = p + (INV_VIEW_MATRIX[0].xyz * k.x + INV_VIEW_MATRIX[1].xyz * k.y * (drift > 0.0 ? 0.42 : 1.0)) * size;
	fade = smoothstep(0.0, 0.18, life) * (1.0 - smoothstep(0.45, 1.0, life)) * amount;
}
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float a = 1.0 - smoothstep(0.0, 1.0, r);
	ALBEDO = tint * mix(1.0, 0.5, night_glow);
	ALPHA = a * a * fade;
}
