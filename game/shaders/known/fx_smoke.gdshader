shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, world_vertex_coords, fog_disabled;
// Soft puffs moved entirely on the GPU: kitchen smoke (rises and leans with the wind) and river mist (drifts).
// Every vertex sits at the puff's origin; UV is the corner, UV2 = (start of its cycle, size).
global uniform float wind_power;
uniform vec3 tint = vec3(0.93, 0.92, 0.9);
uniform float amount = 0.0;    // 0 collapses the puffs, so an idle column costs nothing
uniform float rise = 1.7;
uniform float speed = 0.13;
uniform float plump = 1.0;     // how thick a column is (the first fires of the day: more)
uniform float drift = 0.0;     // > 0: mist wandering sideways instead of rising
uniform float ahead = 0.0;     // 1: leans toward the front of the building it belongs to instead of with the wind
uniform float own = 0.0;       // 1: how much smokes is each building's own (scripts/day_lamps.gd, G)
uniform sampler2D lit_map : repeat_disable, filter_nearest, hint_default_white;
uniform float map_size = 64.0;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
varying float fade;
varying float vseed;
float hash21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1, 0)), f.x), mix(hash21(i + vec2(0, 1)), hash21(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	float much = amount * (own > 0.5 ? textureLod(lit_map, MODEL_MATRIX[3].xz / map_size, 0.0).g : 1.0);
	float life = fract(TIME * speed + UV2.x);
	float seed = UV2.x * 17.0 + VERTEX.x * 1.7 + VERTEX.z;
	vseed = seed * 3.1 + life * 1.5;
	vec3 p = VERTEX;
	float lean = life * life * (0.5 + wind_power * 1.2);
	vec3 way = mix(vec3(1.0, 0.0, -0.5), normalize(MODEL_MATRIX[2].xyz) * 1.3, ahead);
	p += way * lean + vec3(sin(TIME * 0.9 + seed + life * 5.0) * 0.07 * life, life * rise, 0.0);
	p.xz += drift * vec2(life - 0.5, (life - 0.5) * 0.35);
	float size = much > 0.004 ? UV2.y * plump * mix(0.35 + drift, 1.25 + drift, life) : 0.0;
	vec2 k = (UV - 0.5) * 2.0;
	VERTEX = p + (INV_VIEW_MATRIX[0].xyz * k.x + INV_VIEW_MATRIX[1].xyz * k.y * (drift > 0.0 ? 0.32 : 1.0)) * size;
	fade = smoothstep(0.0, 0.18, life) * (1.0 - smoothstep(0.45, 1.0, life)) * much;
}
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float n;
	if (drift > 0.0) {
		vec2 uv = UV * vec2(0.9, 0.46) + vseed;
		n = texture(noise_tex, uv - vec2(TIME * 0.012, 0.0)).r;
		n = mix(n, texture(noise_tex, uv * 2.1 + vec2(0.0, TIME * 0.008)).r, 0.32);
	} else {
		n = vnoise(UV * 3.0 + vseed);
	}
	float a = 1.0 - smoothstep(0.0, 1.0, r + (n - 0.5) * 0.7 * (1.0 - r * 0.5));   // curling, never a clean disc
	ALBEDO = tint * (0.9 + 0.2 * (1.0 - UV.y));
	ALPHA = a * a * (3.0 - 2.0 * a) * fade * (1.0 - smoothstep(0.8, 1.0, r));
}
