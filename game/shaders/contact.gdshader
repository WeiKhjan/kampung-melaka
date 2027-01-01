shader_type spatial;
// Soft dark patches: one under a building, which grounds it on the grass like the contact shadow of a model on a table, and a small
// one round the foot of each post, pot, basket, wall and stone in it (Game._contact_mesh: UV is the place in tiles, UV2 half the size
// of what stands there, COLOR.r how far its shade spreads, COLOR.g 1 for a small one). Without UV2 it is a plain sheet (Agents.foot_shadows).
// They are darkest in dull light: where the sun shines there is a real shadow.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec2 half_size = vec2(1.0, 1.0);   // footprint half extents in tiles
uniform float soft = 0.55;                 // how far the shade spreads past the footprint
global uniform float night_glow;
global uniform vec4 sun_key;               // w: how strongly the sun shines
varying vec2 at;
varying flat vec4 how;                     // half the size, how far, a small one?
void vertex() {
	bool sheet = UV2.x <= 0.0;
	how = sheet ? vec4(half_size, soft, 0.0) : vec4(UV2, COLOR.rg);
	at = sheet ? (UV - 0.5) * 2.0 * (half_size + soft) : UV;
	// the small ones a little nearer to the eye (which moves nothing in the picture): boards and stones are not as flat as they
	POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0) + vec4(0.0, 0.0, 0.008 * how.w, 0.0));
}
void fragment() {
	float dull = 1.0 - sun_key.w;
	float into = mix(0.25, min(0.01, how.x), how.w);
	vec2 q = abs(at) - (how.xy - into);
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0);
	float a = 1.0 - smoothstep(mix(-0.15, 0.0, how.w), how.z + into, d);
	ALBEDO = vec3(0.045, 0.05, 0.055);
	ALPHA = a * a * mix(mix(0.5, 0.56, dull) * mix(1.0, 0.6, night_glow), mix(0.5, 0.74, dull), how.w);
}
