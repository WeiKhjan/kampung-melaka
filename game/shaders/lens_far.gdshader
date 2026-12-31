shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, depth_test_disabled, depth_draw_never, cull_disabled;
// A photograph's soft background, the first half (PhotoLens): how far every spot of the picture is from what the picture is
// of, in a violet that no scene has: black = sharp. Drawn over everything, only while a photograph is taken, and never shown on the screen.
// Measured on the ground, round the plot or the people the picture is of: whatever stands on one spot is as sharp from
// its feet to its hat.
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec2 mid;                    // the middle of what is to be sharp (x, z)...
uniform vec2 half_size;              // ...and how far it reaches to each side
uniform vec2 ahead = vec2(0.0, 1.0); // which way the camera looks, on the ground
uniform float side = 0.85;           // what lies beside them softens a little more slowly than what lies behind
uniform float clear = 0.5;           // tiles round them that stay sharp
uniform float far = 4.0;             // tiles from there until it is as soft as it gets
uniform float power = 1.0;

float look(vec2 uv) { return textureLod(depth_tex, uv, 0.0).r; }

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 0.0, 1.0);
}

// A device that cannot read the depth says the same everywhere: then all of it stays sharp.
float good() {
	float lo = 1.0, hi = 0.0;
	for (int k = 0; k < 9; k++) {
		float d = look((vec2(float(k % 3), float(k / 3)) + 0.5) / 3.0);
		lo = min(lo, d);
		hi = max(hi, d);
	}
	return step(0.0005, hi - lo);
}

void fragment() {
	vec4 v = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, look(SCREEN_UV)) * 2.0 - 1.0, 1.0);
	vec2 p = (INV_VIEW_MATRIX * vec4(v.xyz / v.w, 1.0)).xz - mid;
	vec2 off = max(abs(p) - half_size, 0.0) * sign(p);
	float d = length(vec2(dot(off, vec2(-ahead.y, ahead.x)) * side, dot(off, ahead)));
	float soft = smoothstep(0.0, 1.0, (d - clear) / far) * power * good();
	// The view's own film curve and the step to the screen's values are taken back, so that the violet arrives evenly.
	float y = soft * 0.7;
	y = y <= 0.04045 ? y / 12.92 : pow((y + 0.055) / 1.055, 2.4);
	const float A = 0.88, B = 0.6, CB = 0.06, DE = 0.002, DF = 0.06, EF = 0.01 / 0.3, W = 3.0;
	y = y * ((W * (A * W + CB) + DE) / (W * (A * W + B) + DF) - EF) + EF;
	float a = A * (1.0 - y), b = CB - y * B, c = DE - y * DF;
	ALBEDO = vec3(1.0, 0.0, 1.0) * (max((-b + sqrt(max(b * b - 4.0 * a * c, 0.0))) / (2.0 * a), 0.0)) * step(0.002, soft);
	ALPHA = 1.0;
}
