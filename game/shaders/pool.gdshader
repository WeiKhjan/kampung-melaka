shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// The glow of the lamps themselves in the night air close to a lit building: a wide, very soft skirt.
// The light that lies on the ground is painted by ground.gdshader from Look's land_map.
global uniform float night_glow;
global uniform float fine_detail;
global uniform float wind_power;
#include "wind_sway.gdshaderinc"
uniform sampler2D lit_map : repeat_disable, filter_nearest, hint_default_white;   // R: the lamps of this building are lit (scripts/day_lamps.gd)
uniform float map_size = 64.0;
uniform float damp = 0.0;   // rain, morning mist, the wet months (Fx): the light hangs in the air about each lamp, and falls from it in a soft cone
varying flat float beat;
void vertex() {
	vec3 centre = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float s = NODE_POSITION_WORLD.x * 3.0 + NODE_POSITION_WORLD.z * 5.0;
	if (UV2.x > 0.0) {
		if (paper_lantern(UV2.y)) {
			vec3 arm = vec3(0.0, UV2.y + 2.0, 0.0);
			mat3 basis = mat3(MODEL_MATRIX);
			vec2 lean = lamp_lean(centre - basis * arm, basis, TIME, wind_power);
			VERTEX += swing(arm, lean, sqrt(max(0.0, 1.0 - dot(lean, lean)))) - arm;
		}
		// One soft card centred on each real opening. Bring it just in front of the
		// pane, so intervening roofs and foliage still occlude the glow.
		vec3 offset = vec3(UV * UV2.x * (1.0 + 0.8 * damp) - vec2(0.0, 0.25 * UV2.x * damp), min(0.14, UV2.x * 0.29)) * fine_detail;
		VERTEX += transpose(mat3(MODELVIEW_MATRIX)) * offset;
		s += centre.x * 4.0 + centre.z * 7.0;
	} else {
		centre = (MODEL_MATRIX * vec4(VERTEX - vec3(UV.x, 0.0, UV.y) * UV2.y, 1.0)).xyz;
	}
	beat = 0.93 + 0.07 * sin(TIME * 1.9 + s) * sin(TIME * 4.3 + s * 2.0);
	beat *= textureLod(lit_map, centre.xz / map_size, 0.0).r;
}
void fragment() {
	float d = max(0.0, 1.0 - length(UV));
	if (UV2.x > 0.0) {
		float near = max(0.0, 1.0 - length(UV * (1.0 + 0.8 * damp) - vec2(0.0, 0.25 * damp)));   // (as wide as on a dry night)
		float halo = near * near * near * (0.50 + 0.40 * near * near);
		float cone = 1.0 - smoothstep(0.12, 0.62 + 0.2 * UV.y, abs(UV.x) / (0.35 - min(UV.y, 0.0)));
		halo += damp * d * d * (0.13 + 0.2 * cone * smoothstep(0.25, -0.3, UV.y));
		ALBEDO = COLOR.rgb * vec3(0.85, 0.52, 0.28) * halo * night_glow * beat;
	} else {
		d = d * d * (3.0 - 2.0 * d);
		ALBEDO = vec3(0.26, 0.125, 0.045) * d * night_glow * night_glow * beat;
	}
}
