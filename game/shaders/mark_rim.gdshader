shader_type spatial;
// The line round a plant that is picked out: the plant again, a few pixels aside on the screen, drawn only where
// mark_fill.gdshader has not noted a picked plant. Six of these, one to each side, make a line of even width
// round the whole shape, leaves and all; picked plants side by side share one line.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
stencil_mode read, compare_not_equal, 1;

uniform vec4 tint : source_color = vec4(1.0, 0.62, 0.16, 1.0);
uniform vec2 aside = vec2(1.0, 0.0);   // which way, on the screen
global uniform float wind_power;
#include "res://shaders/card_way.gdshaderinc"
varying vec2 v_leaf;   // on a card of a crown: where on the sheet of leaves

void vertex() {
	v_leaf = on_sheet(UV2);
	bool card = UV2.x < -0.5;
	if (card) {
		VERTEX = card_middle(VERTEX, NORMAL, UV);
	}
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float sway = 1.0 - COLOR.a;
	if (sway > 0.002) {
		float ph = wp.x * 0.7 + wp.z * 0.9;
		float gust = 0.7 + 0.5 * sin(wp.x * 0.32 + wp.z * 0.21 - TIME * 0.9);
		float k = sway * (0.6 + wind_power) * gust;
		vec3 gust_dir = vec3(sin(TIME * 1.3 + ph) * 0.07 + sin(TIME * 4.7 + ph * 5.0) * 0.012,
			0.0, cos(TIME * 1.1 + ph * 1.3) * 0.05 + cos(TIME * 5.3 + ph * 6.0) * 0.01);
		VERTEX += (gust_dir * mat3(MODEL_MATRIX)) * k / max(0.001, length(MODEL_MATRIX[0].xyz));
	}
	vec4 at = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	if (card) {
		at.xy += UV * length(MODEL_MATRIX[1].xyz);
	}
	POSITION = PROJECTION_MATRIX * at;
	vec4 near = PROJECTION_MATRIX * (at + vec4(0.0, 0.0, 0.12, 0.0));   // (as in mark_fill.gdshader)
	POSITION.z = near.z / near.w * POSITION.w;
	// (as wide on a phone as on a desk: about 2.5 pixels at 720 across the short side)
	float px = max(1.5, 0.0035 * min(VIEWPORT_SIZE.x, VIEWPORT_SIZE.y));
	POSITION.xy += aside * px * 2.0 / VIEWPORT_SIZE * POSITION.w;
}

void fragment() {
	if (v_leaf.x < 1.5) {
		vec2 a = dFdx(v_leaf) * vec2(512.0, 256.0), b = dFdy(v_leaf) * vec2(512.0, 256.0);
		if (no_leaf(texture(leaves, v_leaf).rgb, max(length(a), length(b)))) {
			discard;
		}
	}
	ALBEDO = tint.rgb;
	ALPHA = tint.a;
}
