shader_type spatial;
// The drops that fall from the edge of a roof, and the ring each makes on the ground (scripts/eaves.gd). INSTANCE_CUSTOM: how far it
// falls, when it begins, and its place in the order in which they give out after the rain. UV2.x: 0 the drop, 1 the ring
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
global uniform vec3 sky_reflection;
global uniform float night_glow;
uniform float much = 0.0;   // 0..1: how many of them drip
varying vec2 at;
varying flat vec3 how;      // how clear it is, 1 = the ring, how old the ring is
void vertex() {
	float high = INSTANCE_CUSTOM.x;
	float falls = sqrt(high / 2.6);      // (they fall slowly, as all does in this small world)
	float every = falls + 0.8 + 1.4 * INSTANCE_CUSTOM.y * INSTANCE_CUSTOM.y;
	float t = fract(TIME / every + INSTANCE_CUSTOM.y * 7.0) * every;
	float on = step(INSTANCE_CUSTOM.z, much * 1.02);
	at = UV;
	vec3 wp = MODEL_MATRIX[3].xyz;
	if (UV2.x < 0.5) {
		float hang = 0.25;               // it swells at the edge first
		float q = max(0.0, t - hang);
		on *= step(q, falls);
		wp.y -= 2.6 * q * q;
		float size = 0.013 * smoothstep(0.0, hang, t);
		wp += INV_VIEW_MATRIX[0].xyz * VERTEX.x * size + vec3(0.0, 1.0, 0.0) * VERTEX.z * size * (1.2 + 5.0 * q);
		how = vec3(0.85, 0.0, 0.0);
	} else {
		float old = (t - 0.25 - falls) / 0.5;
		on *= step(0.0, old) * step(old, 1.0);
		wp.y -= high - 0.012;
		wp += vec3(VERTEX.x, 0.0, VERTEX.z) * (0.02 + 0.075 * old);
		how = vec3(0.8 * (1.0 - old), 1.0, old);
	}
	if (on < 0.5) wp = MODEL_MATRIX[3].xyz;   // (folded up)
	how.x *= on;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(wp, 1.0) + vec4(0.0, 0.0, 0.03, 0.0));
}
void fragment() {
	float d = length(at);
	float drop = 1.0 - smoothstep(0.55, 1.0, d);
	float ring = smoothstep(0.5, 0.8, d) * (1.0 - smoothstep(0.8, 1.0, d));
	ALBEDO = (sky_reflection * 0.8 + vec3(0.3, 0.34, 0.36)) * (1.0 - 0.55 * night_glow);
	ALPHA = mix(drop, ring, how.y) * how.x;
}
