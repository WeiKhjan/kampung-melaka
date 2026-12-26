shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_never, diffuse_burley, specular_schlick_ggx;
// COLOR.r depth 0..1, .g 1 = river / 0 = sea, .b churn below the waterfall, .a 0 = glassy cut face at the slab edge
// UV.x signed distance to the bank   UV2 = (offset from the river's centre line, distance downstream)
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 shallow : source_color = vec3(0.5, 0.86, 0.76);
uniform vec3 middle : source_color = vec3(0.13, 0.63, 0.66);
uniform vec3 deep : source_color = vec3(0.04, 0.36, 0.49);
uniform float surf = 1.0;    // how much the open water swells and breaks (great rivers: hardly at all)
uniform float rapid = 0.0;   // extra current streaks on mountain streams
global uniform float night_glow;
varying vec3 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float amp = mix(0.028 * surf, 0.004, COLOR.g);
	if (COLOR.a > 0.5 || UV.y > 0.5) VERTEX.y += (sin(TIME * 0.9 + wp.x * 0.7) + 0.5 * sin(TIME * 1.3 + wp.z * 1.7 - wp.x * 0.4)) * amp;
}
void fragment() {
	float dim = 1.0 - night_glow * 0.55;
	if (COLOR.a < 0.5) {   // looking into the sea through the cut edge
		float k = clamp((-0.05 - wp.y) / 0.5, 0.0, 1.0);
		ALBEDO = mix(middle * 1.15, deep * 0.8, k) + vec3(0.5) * smoothstep(0.07, 0.0, k);
		ALPHA = 0.86;
		ROUGHNESS = 0.12;
		SPECULAR = 0.6;
	} else {
		vec2 p = wp.xz;
		float flow = COLOR.g;
		float s = -UV.x - 0.2;   // distance out from the waterline
		vec4 a = texture(noise_tex, vec2(UV2.x * 0.3, UV2.y * 0.12 - TIME * 0.05));       // runs with the current
		vec4 b = texture(noise_tex, p * 0.17 + TIME * vec2(0.009, -0.013));                // slow swell
		vec2 g = (a.ba - 0.5) * mix(0.3, 1.0, flow) + (b.ba - 0.5) * mix(1.0, 0.5, flow);
		vec3 nw = normalize(vec3(-g.x * 0.9, 1.0, -g.y * 0.9));
		NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
		float d = s + (b.r - 0.5) * 0.35;
		vec3 c = mix(shallow, middle, smoothstep(0.0, 0.75, d));
		c = mix(c, deep, smoothstep(0.6, mix(3.6, 1.7, flow), d));
		c *= 0.86 + 0.28 * mix(b.r, a.r, flow * 0.7);
		// light web on the surface and current streaks
		float web = smoothstep(0.13, 0.0, b.g + a.g * 0.35) * (0.3 + 0.5 * smoothstep(1.6, 0.1, s));
		float streak = smoothstep(0.6, 0.74, a.r + (b.r - 0.5) * 0.3) * flow * (0.4 + rapid * 0.5);
		// foam: ragged lace at the waterline, crests rolling in from the sea, churn under the fall
		float lap = mix(0.075 + 0.05 * sin(TIME * 0.9 + p.x * 0.7 + 1.2), 0.015, flow);
		float lace = smoothstep(lap + 0.05, lap - 0.03, s + (b.r - 0.5) * 0.16 + (a.r - 0.5) * 0.08);
		float f = fract(s * 0.62 + TIME * 0.11 + (b.r - 0.5) * 0.5 + sin(p.x * 0.35) * 0.2);
		float roll = smoothstep(0.0, 0.03, f) * smoothstep(0.2, 0.05, f) * smoothstep(2.7, 0.7, s) * (1.0 - flow) * surf;
		roll *= smoothstep(0.28, 0.52, a.r) * smoothstep(0.02, 0.16, b.g + 0.05);
		float churn = smoothstep(1.02 - COLOR.b, 1.25 - COLOR.b, a.r * 0.55 + b.r * 0.45 + 0.12) * step(0.01, COLOR.b);
		float foam = clamp(max(max(lace * 0.9, roll * 0.85), churn), 0.0, 1.0);
		c = mix(c, vec3(0.86, 1.0, 0.97), clamp(web + streak, 0.0, 0.75));
		c = mix(c, vec3(0.97, 1.0, 0.99), foam);
		ALBEDO = c * dim;
		ALPHA = clamp(mix(0.34, 0.92, smoothstep(0.0, 1.0, s)) + foam * 0.55 + web * 0.2, 0.0, 0.97);
		ROUGHNESS = mix(0.09, 0.7, foam);
		SPECULAR = 0.6;
	}
}
