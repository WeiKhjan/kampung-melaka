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
#include "res://shaders/known/grade.gdshaderinc"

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

	col = grade(col, uv, SCREEN_PIXEL_SIZE);
	col += (hash21(FRAGCOORD.xy * 0.37) - 0.5) / 255.0;      // dither: no banding in the dusk gradients
	COLOR = vec4(col, 1.0);
}
