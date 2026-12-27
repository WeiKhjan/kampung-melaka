shader_type canvas_item;
// The trailer's lens (trailer.gd swaps it in; the game itself uses post.gdshader, which has no blurred bands).
// Lens and grade, one full-screen pass: tilt-shift blur, a touch of sharpening in the focus band, drifting cloud
// shadows, low sun through the air, colour grade and vignette. Makes the village read as a photographed miniature.
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float blur = 1.8;                                    // strength of the tilt-shift, set by DaySky from the zoom
uniform float focus = 0.52;
uniform float band = 0.25;
uniform float vignette = 0.34;
uniform float sharpen = 0.2;
uniform float calm = 0.3;                                    // how far the loudest colours are pulled together
uniform float night = 0.0;                                   // from DaySky
uniform float gloom = 0.0;                                   // 1 = overcast, raining
uniform float fresh = 0.0;                                   // 1 = just after rain
uniform float gold = 0.0;                                    // 1 = low golden sun
uniform vec3 haze_col = vec3(0.8, 0.8, 0.9);
// cloud shadows (driven by Fx): ground position = gnd_o + gnd_x * SCREEN_UV.x + gnd_y * SCREEN_UV.y
uniform float cloud = 0.0;
uniform vec2 gnd_o;
uniform vec2 gnd_x;
uniform vec2 gnd_y;
uniform vec2 cloud_at;
uniform float map_size = 48.0;

float hash21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1, 0)), f.x), mix(hash21(i + vec2(0, 1)), hash21(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float a = smoothstep(band, 0.6, abs(uv.y - focus)) * step(0.05, blur);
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

	// cloud shadows sliding over the island, and pools of sun between them
	if (cloud > 0.0) {
		vec2 w = gnd_o + gnd_x * uv.x + gnd_y * uv.y;
		vec2 e = smoothstep(vec2(-1.0), vec2(2.0), w) * (1.0 - smoothstep(vec2(map_size - 2.0), vec2(map_size + 1.0), w));
		vec2 p = w * 0.085 + cloud_at;
		float n = vnoise(p) * 0.66 + vnoise(p * 2.7 + 5.0) * 0.34;
		float in_ = e.x * e.y * cloud;
		col *= mix(vec3(1.0), vec3(0.68, 0.75, 0.88), smoothstep(0.46, 0.68, n) * in_);
		col *= 1.0 + vec3(0.1, 0.07, 0.01) * smoothstep(0.42, 0.24, n) * in_;
	}

	// low sun: long soft shafts leaning in from the upper left
	if (gold > 0.01) {
		float beam = vnoise(vec2((uv.x + uv.y * 0.62) * 5.0 + 3.0, TIME * 0.03)) * 0.6 + vnoise(vec2((uv.x + uv.y * 0.62) * 13.0, TIME * 0.04 + 9.0)) * 0.4;
		float reach = (1.0 - smoothstep(0.0, 0.85, uv.y + uv.x * 0.25));
		col += (1.0 - col) * haze_col * (0.06 + 0.2 * smoothstep(0.45, 0.8, beam)) * reach * gold;
	}

	float l = dot(col, vec3(0.3, 0.59, 0.11));
	// greens turn from lime to warm leaf by day, deep teal at night
	float green = max(col.g - max(col.r, col.b), 0.0);
	col += green * mix(vec3(0.14, -0.2, 0.06), vec3(0.0, -0.8, 0.3), night);
	// the loudest colours come towards their neighbours, so that no single roof or banner shouts
	float hi = max(col.r, max(col.g, col.b)), lo = min(col.r, min(col.g, col.b));
	float loud = smoothstep(0.35, 0.9, hi - lo) * calm * (1.0 - night * 0.75);
	col = mix(col, mix(vec3(l), vec3(l) * vec3(1.12, 1.0, 0.82), 0.5), loud);
	// lamplight is the star of the night: push it warmer and brighter
	float lamp = smoothstep(0.02, 0.4, col.r - col.b) * night;
	col += lamp * vec3(0.13, 0.05, -0.02) * (0.4 + col.r);
	float blue = max(col.b - max(col.r, col.g), 0.0);
	col += blue * night * vec3(0.1, 0.1, -0.3);
	col = mix(col, vec3(l) * vec3(0.88, 1.0, 1.08), gloom * 0.26);
	col = mix(vec3(l), col, 1.0 + fresh * 0.14 * (1.0 - night));
	// film curve, split toning: teal in the shadows by day (blue at night), cream in the lights
	col = mix(col, col * col * (3.0 - 2.0 * col), 0.2);
	l = clamp(dot(col, vec3(0.3, 0.59, 0.11)), 0.0, 1.0);
	float sh = (1.0 - l) * (1.0 - l);
	col += mix(vec3(0.02, 0.03, 0.042), vec3(0.006, 0.014, 0.04), night) * sh;
	col *= mix(vec3(1.0), mix(vec3(1.05, 1.01, 0.93), vec3(1.03, 1.0, 0.96), night), smoothstep(0.3, 0.9, l));

	vec2 q = uv - 0.5;
	float v = smoothstep(0.3, 0.98, length(q * vec2(1.0, 1.12))) * vignette;
	col *= mix(vec3(1.0), mix(vec3(0.2, 0.17, 0.18), vec3(0.03, 0.04, 0.12), night), v);
	col += (hash21(FRAGCOORD.xy * 0.37) - 0.5) / 255.0;      // dither: no banding in the dusk gradients
	COLOR = vec4(col, 1.0);
}
