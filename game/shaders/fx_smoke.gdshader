shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, world_vertex_coords, fog_disabled;
// River mist: soft banks that drift, moved entirely on the GPU (smoke and steam: smoke.gdshader).
// Every vertex sits at the bank's origin; UV is the corner, UV2 = (start of its cycle, size).
global uniform float wind_power;
uniform vec3 tint = vec3(0.93, 0.92, 0.9);
uniform float amount = 0.0;    // 0 collapses the banks, so mist that is not there costs nothing
uniform float rise = 0.25;
uniform float speed = 0.035;
uniform float drift = 1.6;     // how far it wanders sideways
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
varying float fade;
varying float vseed;
void vertex() {
	float life = fract(TIME * speed + UV2.x);
	float seed = UV2.x * 17.0 + VERTEX.x * 1.7 + VERTEX.z;
	vseed = seed * 3.1 + life * 1.5;
	vec3 p = VERTEX;
	float lean = life * life * (0.5 + wind_power * 1.2);
	p += vec3(1.0, 0.0, -0.5) * lean + vec3(sin(TIME * 0.9 + seed + life * 5.0) * 0.07 * life, life * rise, 0.0);
	p.xz += drift * vec2(life - 0.5, (life - 0.5) * 0.35);
	float size = amount > 0.004 ? UV2.y * mix(0.35 + drift, 1.25 + drift, life) : 0.0;
	vec2 k = (UV - 0.5) * 2.0;
	VERTEX = p + (INV_VIEW_MATRIX[0].xyz * k.x + INV_VIEW_MATRIX[1].xyz * k.y * 0.32) * size;
	vec4 on = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
	float away = smoothstep(-0.9, 0.8, on.y / on.w);   // (further up the picture is further off: thin near the eye, thick toward the far side)
	fade = smoothstep(0.0, 0.18, life) * (1.0 - smoothstep(0.45, 1.0, life)) * amount * mix(0.45, 1.3, away);
}
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	vec2 uv = UV * vec2(0.9, 0.46) + vseed;
	float n = texture(noise_tex, uv - vec2(TIME * 0.012, 0.0)).r;
	n = mix(n, texture(noise_tex, uv * 2.1 + vec2(0.0, TIME * 0.008)).r, 0.32);
	float a = 1.0 - smoothstep(0.0, 1.0, r + (n - 0.5) * 0.7 * (1.0 - r * 0.5));   // curling, never a clean disc
	ALBEDO = tint * (0.9 + 0.2 * (1.0 - UV.y));
	ALPHA = a * a * (3.0 - 2.0 * a) * fade * (1.0 - smoothstep(0.8, 1.0, r));
}
