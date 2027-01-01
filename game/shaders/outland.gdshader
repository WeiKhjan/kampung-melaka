shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back, diffuse_burley;
// The land beyond the land (scripts/outland.gd): hills, forest floor and water go on where the map ends, and are lost in haze.
// Plainer than ground and water, but of the same colours, so that no seam shows where the one takes over from the other.
// COLOR.rgb the ground there, .a 1 = river / 0 = sea   UV: (distance to the bank, how much of it is forest)   UV2: (grass, sand)
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 shallow : source_color = vec3(0.5, 0.86, 0.76);
uniform vec3 middle : source_color = vec3(0.13, 0.63, 0.66);
uniform vec3 deep : source_color = vec3(0.04, 0.36, 0.49);
uniform sampler2D land_map : repeat_disable, filter_linear, hint_default_transparent;
uniform float map_size = 64.0;
uniform vec2 glim_dir = vec2(0.7071, 0.7071);   // as in water.gdshader: from a light toward the viewer (Glimmer._aim)
uniform float near = 6.0;    // tiles beyond the edge where the haze begins...
uniform float far = 27.0;    // ...and where nothing is left
global uniform float night_glow;
global uniform float wetness;
global uniform float precipitation;
global uniform float fine_detail;
global uniform vec4 sun_key;
global uniform vec3 sky_reflection;
global uniform vec4 season;
varying vec3 wp;

// The dark of trees and roofs in the water, as in water.gdshader (bank); beyond the edge stand the trees of this side, as in a mirror.
vec2 bank(vec2 p, vec2 slope, float height) {
	vec2 q = map_size - abs(map_size - abs(p - slope * height));
	return smoothstep(vec2(height * 0.52), vec2(height + 0.24), texture(land_map, q / map_size).ba * 5.0);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wp.xz;
	vec2 beyond = max(max(-p, p - map_size), vec2(0.0));
	float way = length(beyond);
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
	vec3 s = COLOR.rgb * vec3(0.83, 0.82, 0.81) * (0.8 + big.r * 0.16 + mid.r * 0.16 + (fin.r - 0.5) * 0.14) * (1.0 - 0.42 * night_glow);
	vec3 e = COLOR.rgb * (0.66 + mid.r * 0.44 + (fin.r - 0.5) * 0.3);
	vec3 c = g * UV2.x + s * UV2.y + e * max(0.0, 1.0 - UV2.x - UV2.y);
	c *= 1.0 - 0.34 * UV.y;      // under the trees it is dark
	c *= mix(vec3(1.0), vec3(0.76, 0.78, 0.8), wetness);
	c *= mix(vec3(1.0), vec3(0.66, 0.62, 0.58), smoothstep(0.34, 0.0, UV.x + (mid.r - 0.5) * 0.16));
	vec3 slope = vec3(mid.b - 0.5, 0.0, mid.a - 0.5) * -0.4;
	float rough = 0.95 - 0.35 * wetness;
	float spec = 0.1;
	vec3 shine = vec3(0.0);
	if (UV.x < 0.05) {   // the water, as in water.gdshader
		vec4 b = texture(noise_tex, p * 0.17 + TIME * vec2(0.009, -0.013));
		vec4 a = texture(noise_tex, p * vec2(0.3, 0.12) - vec2(0.0, TIME * 0.05));
		float flow = COLOR.a;
		float d = -UV.x - 0.2 + (b.r - 0.5) * 0.35;
		vec3 w = mix(shallow, middle, smoothstep(0.0, 0.75, d));
		w = mix(w, deep, smoothstep(0.6, mix(3.6, 1.7, flow), d));
		w *= 0.86 + 0.28 * mix(b.r, a.r, flow * 0.7);
		w = mix(w, vec3(0.86, 1.0, 0.97), smoothstep(0.13, 0.0, b.g + a.g * 0.35) * 0.3 * (1.0 - 0.85 * night_glow));
		w = mix(w, vec3(dot(w, vec3(0.3, 0.55, 0.15))) * vec3(0.74, 1.04, 1.05), 0.32);
		w *= mix(vec3(1.0), vec3(0.62, 0.72, 0.76), precipitation) * (1.0 - night_glow * 0.66);
		float high = smoothstep(0.03, 0.07, fwidth(p.x));
		vec2 lie = ((a.ba - 0.5) * mix(0.3, 1.0, flow) + (b.ba - 0.5) * mix(1.0, 0.5, flow)) * (1.0 - 0.72 * high) * (1.0 - 0.9 * night_glow + 0.54 * precipitation);
		float wet = smoothstep(0.05, -0.05, UV.x) * mix(0.34, 0.92, smoothstep(0.0, 1.0, d));
		float open_sky = 1.0;
		if (fine_detail > 0.5) {
			vec3 eye = INV_VIEW_MATRIX[2].xyz;
			vec2 to = eye.xz / max(eye.y, 0.24) + lie * 0.42;
			vec2 dark = max(max(bank(p, to, 0.31) * vec2(0.4, 0.94), bank(p, to, 0.87) * vec2(0.68, 1.0)), bank(p, to, 1.8)) * (1.0 - 0.35 * precipitation) * smoothstep(5.0, 1.5, way);
			w = mix(w, vec3(0.055, 0.19, 0.16) * (1.0 - night_glow * 0.66), dark.x * 0.45);
			w = mix(w, vec3(0.23, 0.16, 0.12) * (1.0 - night_glow * 0.66), dark.y * 0.5);
			open_sky = 1.0 - max(dark.x, dark.y);
			vec3 up = normalize(vec3(-lie.x * 0.9, 1.0, -lie.y * 0.9));
			float sun = max(0.0, dot(reflect(-eye, up), sun_key.xyz));
			vec3 tint = mix(vec3(1.0, 0.96, 0.80), vec3(1.0, 0.55, 0.22), 1.0 - smoothstep(0.28, 0.82, sun_key.y));
			vec4 ripple = texture(noise_tex, vec2(dot(INV_VIEW_MATRIX[0].xz, p), dot(eye.xz, p)) * vec2(0.12, 0.96) + vec2(0.0, TIME * 0.042));
			shine = sky_reflection * (0.035 + 0.16 * (1.0 - eye.y)) * (1.0 - night_glow);
			shine += tint * sun_key.w * (0.13 * pow(sun, 5.0) + 0.62 * pow(sun, 48.0)) * ripple.r;
			shine *= (1.0 - 0.65 * precipitation) * wet * open_sky;
			float gl = texture(noise_tex, p * vec2(1.5, 2.1) + TIME * vec2(0.02, 0.013)).r + texture(noise_tex, p * vec2(1.9, 1.3) - TIME * vec2(0.017, 0.021)).r;
			shine += vec3(1.0, 0.95, 0.84) * smoothstep(1.3, 1.4, gl) * smoothstep(0.5, 0.62, b.r) * (1.0 - wetness) * mix(0.9, 0.08, night_glow) * (1.0 - smoothstep(0.02, 0.06, fwidth(p.x)) * 0.6) * (1.0 - high * 0.6) * wet * open_sky;
		}
		// the hour of the low sun, as in water.gdshader
		float low_sun = (1.0 - smoothstep(0.45, 0.8, sun_key.y)) * smoothstep(0.0, 0.3, sun_key.w) * (1.0 - precipitation);
		if (low_sun > 0.01) {
			vec2 q = vec2(dot(INV_VIEW_MATRIX[0].xz, p), dot(normalize(INV_VIEW_MATRIX[2].xz), p));
			float wide = texture(noise_tex, q * vec2(0.02, 0.05) + vec2(TIME * 0.004, -TIME * 0.007)).r;
			float small_ = texture(noise_tex, q * vec2(0.3, 1.05) + (b.ba - 0.5) * 0.2 + vec2(0.0, TIME * 0.03)).g;
			float lean = clamp(0.5 + (wide - 0.5) * 1.1 + (mix(small_, 0.5, high) - 0.5) * 1.1 + lie.y * 0.3, 0.0, 1.0);
			vec3 evening = mix(vec3(0.24, 0.27, 0.5), vec3(0.78, 0.36, 0.38), smoothstep(0.1, 0.62, lean));
			evening = mix(evening, vec3(1.0, 0.62, 0.34), smoothstep(0.42, 0.95, lean));
			float much = low_sun * open_sky * smoothstep(0.02, 0.6, -UV.x - 0.2);
			w *= 1.0 - 0.62 * much;
			shine += evening * 0.6 * much;
		}
		if (night_glow > 0.35 && flow < 0.5) {   // the moon's path goes on out here (Glimmer._moon_path; the glints as in water.gdshader)
			vec2 on_ = glim_dir, across_ = vec2(-glim_dir.y, glim_dir.x);
			vec2 m = p - vec2(map_size * 0.56, map_size - 2.0);
			float path = dot(m, across_) / 2.4;
			path = 0.4 * exp(-path * path) * smoothstep(-14.0, -4.0, dot(m, on_)) * smoothstep(14.0, 2.0, way);
			if (path > 0.002) {
				float al = dot(p, on_), ac = dot(p, across_);
				vec2 bent = (b.ba - 0.5) * 0.32;
				float facet = texture(noise_tex, vec2(ac * 0.17, al * 0.5) + bent + vec2(TIME * 0.007, -TIME * 0.031)).g * 0.55
					+ texture(noise_tex, vec2(ac * 0.3 + 0.37, al * 0.78) - bent.yx + vec2(-TIME * 0.011, TIME * 0.026)).r * 0.45;
				float edge_ = mix(0.52, 0.38, clamp(path * 2.4, 0.0, 1.0));
				shine += vec3(0.5, 0.66, 0.95) * path * mix(0.1 + 1.9 * smoothstep(edge_, edge_ + 0.26, facet), 0.9, high) * 0.8
					* smoothstep(0.35, 0.85, night_glow) * (1.0 - wetness) * wet;
			}
		}
		c = mix(c, w, wet);
		c = mix(c, vec3(0.93, 0.96, 0.93) * (1.0 - 0.6 * night_glow), 0.8 * smoothstep(0.09, 0.03, abs(-UV.x - 0.12 + (b.r - 0.5) * 0.2 + (mid.r - 0.5) * 0.08)));   // foam at the waterline
		slope = mix(slope, vec3(-lie.x * 0.9, 0.0, -lie.y * 0.9), wet);
		rough = mix(rough, 0.09 + 0.2 * high, wet);
		spec = mix(spec, (0.6 - 0.46 * high) * (1.0 - 0.9 * night_glow), wet);
	}
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(slope, 0.0)).xyz);
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = spec;
	ALPHA = 1.0 - smoothstep(near, far, way + (big.r - 0.5) * 16.0 * smoothstep(1.0, 7.0, way));
	EMISSION = shine;
}
