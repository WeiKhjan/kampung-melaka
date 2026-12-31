shader_type canvas_item;
// A photograph's soft background, the second half (PhotoLens): the picture as it was, softened by the violet that lens_far
// has just drawn. A spot that is black there keeps its own colour exactly, and what is sharp does not run out into what is
// soft: no pale rim round the people. The light is mixed as light, so that lamps in the dark become small round spots.
uniform sampler2D pic : filter_linear, repeat_disable;
uniform sampler2D far_tex : hint_screen_texture, filter_nearest, repeat_disable;
uniform float wide = 8.0;            // the largest circle a point is spread to: its radius in pixels of the picture

const int MANY = 44;

float soft_at(vec2 uv) {
	vec3 c = textureLod(far_tex, uv, 0.0).rgb;
	return c.g > 0.03 || abs(c.r - c.b) > 0.03 ? 0.0 : min(c.r / 0.7, 1.0);   // (another colour: that is not from there)
}

void fragment() {
	vec2 px = 1.0 / vec2(textureSize(pic, 0));
	vec3 own = textureLod(pic, UV, 0.0).rgb;
	float r = soft_at(SCREEN_UV) * wide;
	if (r > 0.35) {
		vec3 sum = own * own;
		float all = 1.0;
		for (int i = 0; i < MANY; i++) {   // evenly over a circle, each a golden angle further round
			float a = float(i) * 2.39996;
			vec2 off = vec2(cos(a), sin(a)) * sqrt((float(i) + 0.5) / float(MANY)) * r * px;
			float w = smoothstep(0.15, 0.75, soft_at(SCREEN_UV + off) * wide / r);
			vec3 c = textureLod(pic, UV + off, 0.0).rgb;
			sum += c * c * w;
			all += w;
		}
		own = mix(own, sqrt(sum / all), smoothstep(0.35, 1.0, r));
	}
	COLOR = vec4(own, 1.0);
}
