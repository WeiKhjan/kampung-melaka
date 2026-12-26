shader_type canvas_item;
// Tilt-shift blur + vignette: makes the village read as a miniature diorama.
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float blur = 1.7;
uniform float focus = 0.52;
uniform float band = 0.24;
uniform float vignette = 0.5;
uniform vec3 tint : source_color = vec3(1.0);

void fragment() {
	float dy = abs(SCREEN_UV.y - focus);
	float a = smoothstep(band, 0.62, dy);
	float lod = a * blur;
	vec2 px = SCREEN_PIXEL_SIZE * lod * 2.2;
	vec3 col = textureLod(screen_tex, SCREEN_UV, lod).rgb * 0.4;
	col += textureLod(screen_tex, SCREEN_UV + px * vec2(1.0, 0.6), lod).rgb * 0.15;
	col += textureLod(screen_tex, SCREEN_UV + px * vec2(-1.0, -0.6), lod).rgb * 0.15;
	col += textureLod(screen_tex, SCREEN_UV + px * vec2(-0.6, 1.0), lod).rgb * 0.15;
	col += textureLod(screen_tex, SCREEN_UV + px * vec2(0.6, -1.0), lod).rgb * 0.15;
	vec2 q = SCREEN_UV - 0.5;
	float v = 1.0 - smoothstep(0.25, 0.95, length(q * vec2(1.0, 1.15))) * vignette;
	COLOR = vec4(col * v * tint, 1.0);
}
