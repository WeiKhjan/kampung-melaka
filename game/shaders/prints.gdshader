shader_type spatial;
// The print of a wet foot (scripts/wake.gd): dark where the water has soaked in, with a little of the sky on it while it is fresh; it
// dries from its rim inwards. INSTANCE_CUSTOM: when it was made, how wet, which foot (0 left, 1 right), 1 = a hoof
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, diffuse_burley;
global uniform vec3 sky_reflection;
uniform float clock = 0.0;
varying flat vec4 how;
void vertex() {
	how = INSTANCE_CUSTOM;
	how.x = clamp((clock - how.x) / 11.0, 0.0, 1.0);   // Wake.DRIES
	if (how.x >= 1.0 || how.x < 0.0) VERTEX = vec3(0.0);
	// a little nearer to the eye, as the soft shade (soles.gdshader): the ground is not as flat as the print
	POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0) + vec4(0.0, 0.0, 0.016, 0.0));
}
float oval(vec2 p, vec2 at, vec2 size) { return 1.0 - length((p - at) / size); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	p.x *= how.z > 0.5 ? -1.0 : 1.0;
	// the ball of the foot, the outer side, the heel, a hint of toes; v runs to the front
	float foot = max(max(oval(p, vec2(0.04, 0.36), vec2(0.78, 0.5)), oval(p, vec2(-0.12, -0.12), vec2(0.5, 0.6))), oval(p, vec2(-0.04, -0.58), vec2(0.58, 0.42)));
	foot = max(foot, max(oval(p, vec2(0.34, 0.84), vec2(0.2, 0.15)), oval(p, vec2(-0.2, 0.8), vec2(0.34, 0.11))));
	float cleft = max(oval(p, vec2(0.42, 0.0), vec2(0.4, 0.62)), oval(p, vec2(-0.42, 0.0), vec2(0.4, 0.62)));
	float d = mix(foot, cleft, how.w);
	float soft = clamp(fwidth(d) * 0.5, 0.06, 0.4);   // (small in the picture: soft, but no fainter)
	float a = smoothstep(how.x * 0.55 - soft, how.x * 0.55 + soft, d) * (1.0 - smoothstep(0.3, 1.0, how.x));
	ALBEDO = vec3(0.1, 0.075, 0.05);
	ROUGHNESS = 0.4;
	SPECULAR = 0.3;
	EMISSION = sky_reflection * 0.05 * (1.0 - how.x);
	ALPHA = a * how.y * 0.85;
}
