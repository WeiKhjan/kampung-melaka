shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back, diffuse_burley;
// The land beyond the land (scripts/outland.gd): hills, forest floor, beaches and the bed of the sea go on where the map ends, and are
// lost in haze. Plainer than ground.gdshader, but of the same colours, so that no seam shows where the one takes over from the other.
// The water over it is the water of the map itself (water.gdshader), which goes on out here in one piece.
// COLOR.rgb the ground there, .a as on the map: down to 0.6, so much a sea beach   UV: (distance to the bank, how much of it is forest)
// UV2: (grass, sand)
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 shallow : source_color = vec3(0.5, 0.86, 0.76);
uniform float map_size = 64.0;
global uniform float night_glow;
global uniform float wetness;
global uniform float precipitation;
global uniform float fine_detail;
global uniform vec3 sky_reflection;
global uniform vec4 season;
varying vec3 wp;
varying float wave_ph;   // the clock of the waves here, as in ground.gdshader
#include "shore.gdshaderinc"
#include "beyond.gdshaderinc"

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wave_ph = waves > 0.0 ? wave_clock(wp.xz, TIME, fine_detail) : 0.0;
}

void fragment() {
	vec2 p = wp.xz;
	float wd = UV.x;
	vec4 big = texture(noise_tex, p * 0.043);
	vec4 mid = texture(noise_tex, p * 0.31 + big.ba * 0.05);
	vec4 fin = texture(noise_tex, vec2(p.x * 0.9 + p.y * 0.35, p.y * 0.9 - p.x * 0.35) * 1.15);
	// the ground, as in ground.gdshader
	float broad = big.r + (mid.r - 0.5) * 0.45;
	vec3 g = COLOR.rgb * vec3(0.84, 0.86, 0.89) * (0.8 + 0.27 * broad + (fin.r - 0.5) * 0.3);
	g = mix(g, g * vec3(1.12, 1.04, 0.84), smoothstep(0.46, 0.78, broad) * 0.65);
	g = mix(g, g * vec3(0.62, 0.8, 0.82), smoothstep(0.52, 0.24, broad) * 0.8);
	g *= mix(vec3(1.0), vec3(0.81, 0.95, 0.87), season.x);
	g = mix(g, g * vec3(1.3, 1.12, 0.78), season.y * 0.6);
	float rip = sin((p.y * 1.0 + p.x * 0.35) * 26.0 + mid.r * 11.0);
	vec3 s = COLOR.rgb * vec3(0.83, 0.82, 0.81) * (0.8 + big.r * 0.16 + mid.r * 0.16 + rip * 0.03 + (fin.r - 0.5) * 0.14) * (1.0 - 0.42 * night_glow);
	vec3 e = COLOR.rgb * (0.66 + mid.r * 0.44 + (fin.r - 0.5) * 0.3);
	vec3 c = g * UV2.x + s * UV2.y + e * max(0.0, 1.0 - UV2.x - UV2.y);
	c *= 1.0 - 0.34 * UV.y;      // under the trees it is dark
	vec2 bump = (mid.ba - 0.5) * 0.5 + (fin.ba - 0.5) * 0.7;
	float rough = 0.95 - 0.35 * wetness * (1.0 - UV2.y);
	float spec = 0.1;
	// the bank, as in ground.gdshader: damp, then wet, and the waves that run up the sand
	c *= mix(vec3(1.0), vec3(0.74, 0.76, 0.7), smoothstep(1.3, 0.3, wd + (mid.r - 0.5) * 0.9) * (1.0 - UV2.y));
	float sea = clamp((1.0 - COLOR.a) * 2.5, 0.0, 1.0) * step(0.01, waves);
	float lap = 0.09 * sin(TIME * 0.9 + p.x * 0.7) * UV2.y * (1.0 - sea);
	float wet = smoothstep(0.34, 0.06, wd + lap + (mid.r - 0.5) * 0.16 + 0.2 * sea);
	vec4 run = vec4(0.0);
	if (sea > 0.01 && wd < 1.7) {
		float footprint = max(length(dFdx(p)), length(dFdy(p)));
		float lace = mix(0.5, smoothstep(0.3, 0.05, min(fin.g, mid.g * 1.3 + 0.03)), 1.0 - smoothstep(0.027, mix(0.064, 0.108, fine_detail), footprint));
		run = wave_on_sand(p, wd + 0.2, wave_ph, sea, precipitation, (mid.r - 0.5) * 0.2 + (fin.r - 0.5) * 0.07, lace, fine_detail);
		wet = max(wet, run.z * 0.95);
		c = mix(c, mix(c * 0.7, shallow * (1.0 - 0.6 * night_glow), 0.3 + 0.3 * run.w), run.x * (0.5 + 0.4 * run.w) * sea);
	}
	wet = max(wet, smoothstep(0.62, 0.2, wd + (mid.r - 0.5) * 0.3) * season.x * (1.0 - sea) * (1.0 - UV2.y) * 0.7);
	c *= mix(vec3(1.0), mix(vec3(0.62, 0.57, 0.53), vec3(0.7, 0.67, 0.64), sea), wet);
	rough = mix(mix(rough, 0.42, wet), 0.1, run.x);
	spec = mix(mix(spec, 0.4, wet), 0.6, run.x);
	float under = sea * smoothstep(0.06, -0.04, wd) * (1.0 - run.x);
	rough = mix(rough, 0.95, under);
	spec = mix(spec, 0.04, under);
	c = mix(c, vec3(0.93, 0.96, 0.93) * (1.0 - 0.5 * night_glow), run.y);
	rough = mix(rough, 0.7, run.y);
	bump *= (1.0 - sea * smoothstep(0.06, -0.04, wd)) * (1.0 - 0.8 * max(run.x, run.y));
	c *= mix(vec3(1.0), vec3(0.76, 0.78, 0.8), wetness);
	// the web of light on the bed
	if (wd < -0.2) {
		float c1 = texture(noise_tex, p * 0.23 + TIME * vec2(0.012, 0.009)).g;
		float c2 = texture(noise_tex, p * 0.29 - TIME * vec2(0.011, 0.013) + 0.37).g;
		c += vec3(0.2, 0.22, 0.17) * smoothstep(0.24, 0.0, min(c1, c2) + abs(c1 - c2) * 0.35) * smoothstep(-0.2, -0.6, wd) * (1.0 - night_glow * 0.8);
	}
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(bump.x, 0.0, bump.y, 0.0)).xyz * -0.55);
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = spec;
	ALPHA = beyond_haze(p, beyond(p, map_size));
	EMISSION = sky_reflection * run.x * 0.05 + vec3(0.3, 0.38, 0.5) * run.y * night_glow;
}
