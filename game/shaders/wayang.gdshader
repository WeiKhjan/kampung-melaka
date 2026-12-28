shader_type spatial;
render_mode unshaded, shadows_disabled;
// The lit cloth of the shadow play and the shadows of the puppets on it (scripts/wayang_show.gd).
// Each piece: where it is pinned on the cloth and how it is turned, which part of the atlas it is, its colour.

uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;
uniform vec2 size = vec2(1.8, 0.92);    // the cloth, in metres
uniform vec2 scale_uv = vec2(0.3, 0.8); // metres on the cloth -> atlas
uniform float lamp = 0.0;               // 0 dark .. 1 the lamp burns
uniform float flick = 1.0;
uniform int count = 0;
uniform vec4 fa[10];   // pin x, y; cos, sin of its turn, divided by its size
uniform vec4 fb[10];   // pin in the atlas (uv); facing (1 / -1); softness (mip level: held away from the cloth)
uniform vec4 fc[10];   // its box in the atlas (uv: min, max)
uniform vec4 fd[10];   // colour of the shadow, how dark

void fragment() {
	vec2 p = vec2((UV.x - 0.5) * size.x, (1.0 - UV.y) * size.y);
	vec2 q = (p - vec2(0.0, size.y * 0.62)) / size.y;   // the lamp hangs behind the upper middle
	float fall = exp(-dot(q, q) * 1.5);
	vec3 col = vec3(0.98, 0.70, 0.34) * (0.36 + 0.5 * fall) * flick;
	vec2 e = min(UV, 1.0 - UV);
	col *= 0.78 + 0.22 * smoothstep(0.0, 0.07, min(e.x, e.y * size.y / size.x));
	for (int i = 0; i < 10; i++) {
		if (i >= count) {
			break;
		}
		vec2 d = p - fa[i].xy;
		d.x *= fb[i].z;
		vec2 l = vec2(d.x * fa[i].z + d.y * fa[i].w, -d.x * fa[i].w + d.y * fa[i].z);
		vec2 uv = fb[i].xy + vec2(l.x, -l.y) * scale_uv;
		if (uv.x > fc[i].x && uv.y > fc[i].y && uv.x < fc[i].z && uv.y < fc[i].w) {
			float a = textureLod(atlas, uv, fb[i].w).r * fd[i].a;
			col = mix(col, fd[i].rgb * (0.5 + 0.5 * fall), a);
		}
	}
	ALBEDO = mix(vec3(0.2, 0.165, 0.12), col, lamp);
}
