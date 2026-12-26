// Shared body of the world material. Vertex colour = albedo (sRGB), UV2.x = material id, COLOR.a = 1 - wind sway.
global uniform float night_glow;
global uniform float wind_power;
varying flat float v_mat;

float hash21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1, 0)), f.x), mix(hash21(i + vec2(0, 1)), hash21(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	v_mat = UV2.x;
	float sway = 1.0 - COLOR.a;
	if (sway > 0.002) {
		vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float ph = wp.x * 0.7 + wp.z * 0.9;
		float k = sway * (0.6 + wind_power);
		VERTEX.x += sin(TIME * 1.3 + ph) * 0.07 * k;
		VERTEX.z += cos(TIME * 1.1 + ph * 1.3) * 0.05 * k;
	}
}

void fragment() {
	vec3 c = COLOR.rgb;
	float d = 1.0;
	float rough = 0.92;
	float metal = 0.0;
	vec3 em = vec3(0.0);
	int m = int(v_mat + 0.5);
	vec2 uv = UV;
	if (m == 1) { // thatch: overlapping rows of strands
		float v = uv.y * 4.5;
		float row = fract(v);
		float strand = hash21(vec2(floor(uv.x * 70.0), floor(v)));
		float fine = vnoise(vec2(uv.x * 160.0, v * 3.0));
		d = 0.72 + strand * 0.3 + fine * 0.14;
		d *= mix(1.0, 0.55, smoothstep(0.62, 1.0, row));
		d *= 1.0 + 0.12 * smoothstep(0.12, 0.0, row);
	} else if (m == 2) { // timber planks
		float v = uv.y * 7.0;
		float plank = hash21(vec2(floor(v), 3.0));
		float grain = vnoise(vec2(uv.x * 9.0 + plank * 20.0, v * 14.0));
		d = 0.8 + plank * 0.22 + grain * 0.12;
		float e = abs(fract(v) - 0.5) * 2.0;
		d *= mix(1.0, 0.6, smoothstep(0.86, 1.0, e));
	} else if (m == 3) { // woven bamboo
		vec2 g = uv * 13.0;
		vec2 f = fract(g);
		float chk = mod(floor(g.x) + floor(g.y), 2.0);
		d = mix(0.8, 1.04, chk) + (hash21(floor(g)) - 0.5) * 0.1;
		d *= 1.0 - 0.3 * smoothstep(0.8, 1.0, mix(f.x, f.y, chk));
	} else if (m == 4) { // cobbles
		vec2 g = uv * 5.5;
		vec2 ip = floor(g);
		float md = 9.0; float id = 0.0;
		for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			vec2 pp = o + vec2(hash21(ip + o), hash21(ip + o + 17.0)) * 0.8 + 0.1;
			float dd = length(pp - fract(g));
			if (dd < md) { md = dd; id = hash21(ip + o + 5.0); }
		}
		d = (0.74 + id * 0.34) * mix(1.05, 0.5, smoothstep(0.3, 0.62, md));
	} else if (m == 5) { // clay roof tiles
		float col = abs(sin(uv.x * 26.0));
		float row = fract(uv.y * 5.0);
		d = 0.62 + col * 0.42;
		d *= mix(1.0, 0.6, smoothstep(0.8, 1.0, row));
		rough = 0.6;
	} else if (m == 6) { // windows and lanterns: dim by day, glowing by night
		em = c * mix(0.25, 3.2, night_glow);
		c *= 0.35;
		rough = 0.4;
	} else if (m == 7) { // fire: always on, flickering
		float fl = 0.8 + 0.4 * vnoise(vec2(TIME * 9.0, uv.x * 3.0 + v_mat));
		em = c * 3.0 * fl;
	} else if (m == 8) { // gold
		rough = 0.32; metal = 0.6; em = c * 0.12;
	} else if (m == 9) { // cloth / batik: soft diamond pattern
		vec2 g = fract(uv * 9.0) - 0.5;
		d = 1.0 - 0.22 * step(abs(g.x) + abs(g.y), 0.28);
	} else if (m == 10) { // flooded paddy: muddy mirror
		d = 0.86 + 0.2 * vnoise(uv * 6.0 + vec2(TIME * 0.1, 0.0)) + 0.16 * smoothstep(0.55, 0.9, vnoise(uv * 2.2 - vec2(TIME * 0.05, 0.0)));
		rough = 0.12; metal = 0.15;
	} else if (m == 20) { // foliage
		d = 0.9 + 0.2 * vnoise(uv * vec2(14.0, 5.0));
		rough = 0.75;
	}
	ALBEDO = c * d;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = 0.25;
	EMISSION = em;
}
