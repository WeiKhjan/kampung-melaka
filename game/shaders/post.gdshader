shader_type canvas_item;
// Lens and grade, one full-screen pass: tilt-shift blur, a touch of sharpening in the focus band, drifting cloud
// shadows, distance haze, colour grade and vignette. Makes the village read as a photographed miniature.
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float blur = 1.8;
uniform float focus = 0.52;
uniform float band = 0.25;
uniform float vignette = 0.42;
uniform float sharpen = 0.22;
uniform float night = 0.0;                                   // from DaySky
uniform float gloom = 0.0;                                   // 1 = overcast, raining
uniform vec3 haze_col = vec3(0.8, 0.8, 0.9);
uniform float haze = 0.1;
// cloud shadows (driven by Fx): ground position = gnd_o + gnd_x * SCREEN_UV.x + gnd_y * SCREEN_UV.y
uniform float cloud = 0.0;
uniform vec2 gnd_o;
uniform vec2 gnd_x;
uniform vec2 gnd_y;
uniform vec2 cloud_at;

float hash21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1, 0)), f.x), mix(hash21(i + vec2(0, 1)), hash21(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float a = smoothstep(band, 0.6, abs(uv.y - focus));
	vec3 col;
	if (a > 0.02) { // out of focus: a small ring of blurry samples
		float lod = a * blur;
		vec2 px = SCREEN_PIXEL_SIZE * (0.6 + lod * 2.4);
		col = textureLod(screen_tex, uv, lod).rgb * 0.28;
		col += textureLod(screen_tex, uv + px * vec2(1.0, 0.0), lod).rgb * 0.12;
		col += textureLod(screen_tex, uv + px * vec2(-1.0, 0.0), lod).rgb * 0.12;
		col += textureLod(screen_tex, uv + px * vec2(0.5, 0.87), lod).rgb * 0.12;
		col += textureLod(screen_tex, uv + px * vec2(-0.5, 0.87), lod).rgb * 0.12;
		col += textureLod(screen_tex, uv + px * vec2(0.5, -0.87), lod).rgb * 0.12;
		col += textureLod(screen_tex, uv + px * vec2(-0.5, -0.87), lod).rgb * 0.12;
	} else { // in focus: sharpen slightly against a blurred copy
		col = textureLod(screen_tex, uv, 0.0).rgb;
		vec3 soft = textureLod(screen_tex, uv, 1.6).rgb;
		col = max(col + clamp(col - soft, -0.2, 0.2) * sharpen * (1.0 - a * 50.0), 0.0);
	}

	// cloud shadows sliding over the island
	if (cloud > 0.0) {
		vec2 w = gnd_o + gnd_x * uv.x + gnd_y * uv.y;
		vec2 e = smoothstep(vec2(-1.0), vec2(2.0), w) * (1.0 - smoothstep(vec2(30.0), vec2(33.0), w));
		vec2 p = w * 0.085 + cloud_at;
		float n = vnoise(p) * 0.66 + vnoise(p * 2.7 + 5.0) * 0.34;
		col *= mix(vec3(1.0), vec3(0.6, 0.67, 0.82), smoothstep(0.44, 0.62, n) * cloud * e.x * e.y);
	}

	// far side of the island fades into the air
	col += (1.0 - col) * haze_col * haze * (1.0 - smoothstep(0.0, 0.6, uv.y));

	// calm neon greens: towards warm leaf green by day, deep teal at night
	float green = max(col.g - max(col.r, col.b), 0.0);
	col += green * mix(vec3(0.2, -0.2, 0.0), vec3(0.0, -0.8, 0.3), night);
	// lamplight is the star of the night: push it warmer and brighter
	float lamp = smoothstep(0.02, 0.4, col.r - col.b) * night;
	col += lamp * vec3(0.16, 0.05, -0.03) * (0.4 + col.r);
	float blue = max(col.b - max(col.r, col.g), 0.0);
	col += blue * night * vec3(0.12, 0.12, -0.34);
	col = mix(col, vec3(dot(col, vec3(0.3, 0.59, 0.11))) * vec3(0.9, 0.98, 1.06), gloom * 0.36);
	// gentle film curve, warm lifted shadows (blue at night), creamy highlights
	col = mix(col, col * col * (3.0 - 2.0 * col), 0.22);
	float l = dot(col, vec3(0.3, 0.59, 0.11));
	col += mix(vec3(0.034, 0.018, 0.012), vec3(0.006, 0.012, 0.034), night) * (1.0 - l);
	col *= mix(vec3(1.0), vec3(1.035, 1.005, 0.95), smoothstep(0.35, 0.9, l));

	vec2 q = uv - 0.5;
	float v = smoothstep(0.28, 0.95, length(q * vec2(1.0, 1.12))) * vignette;
	col *= mix(vec3(1.0), mix(vec3(0.16, 0.1, 0.1), vec3(0.03, 0.04, 0.12), night), v);
	col += (hash21(FRAGCOORD.xy * 0.37) - 0.5) / 255.0;      // dither: no banding in the dusk gradients
	COLOR = vec4(col, 1.0);
}
