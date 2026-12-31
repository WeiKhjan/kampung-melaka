shader_type canvas_item;
// Grade, one full-screen pass: a touch of sharpening, drifting cloud shadows, low sun through the air, colour grade
// and a light vignette. No blurred bands at the top and bottom (the owner found them distracting, and on phones the
// smaller copies of the screen they were read from came out washed): the picture is sharp from edge to edge, and
// the screen is read at full size only. The trailer keeps the lens blur in post_film.gdshader.
uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;
uniform float vignette = 0.24;
uniform float sharpen = 0.2;
#include "res://shaders/known/grade.gdshaderinc"

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 col = texture(screen_tex, uv).rgb;
	if (sharpen > 0.0) {
		vec2 px = SCREEN_PIXEL_SIZE * 1.5;
		vec3 soft = (texture(screen_tex, uv + vec2(px.x, 0.0)).rgb + texture(screen_tex, uv - vec2(px.x, 0.0)).rgb
			+ texture(screen_tex, uv + vec2(0.0, px.y)).rgb + texture(screen_tex, uv - vec2(0.0, px.y)).rgb) * 0.25;
		col = max(col + clamp(col - soft, -0.2, 0.2) * sharpen, 0.0);
	}

	col = grade(col, uv, SCREEN_PIXEL_SIZE);
	col += (hash21(FRAGCOORD.xy * 0.37) - 0.5) / 255.0;      // dither: no banding in the dusk gradients
	COLOR = vec4(col, 1.0);
}
