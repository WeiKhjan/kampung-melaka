shader_type spatial;
// The soft shade between somebody's feet and what they stand on (scripts/soles.gd): one patch for each person, with a small dark
// spot under either foot and a wide faint one under the body. It is what is left when no sun draws a shadow: strong in the rain,
// in the shade and at dusk, weak in full sun.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
global uniform vec4 sun_key;      // w: how strongly the sun shines
varying vec2 at;                  // on the ground, in the measure of the figure
varying flat vec4 feet;           // where the left foot is, and the right one
varying flat vec3 how;            // how firmly each of them stands, and how dark it is under the body
void vertex() {
	at = VERTEX.xz;
	feet = INSTANCE_CUSTOM;
	how = COLOR.rgb;
	// a little nearer to the eye, which moves nothing in the picture (it is seen without perspective): the ground is not as flat as the patch
	POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0) + vec4(0.0, 0.0, 0.022, 0.0));
}
float spot(vec2 d) {
	float q = max(0.0, 1.0 - dot(d, d));
	return q * q;
}
void fragment() {
	float dull = 1.0 - sun_key.w;
	float l = spot((at - feet.xy) / vec2(0.088, 0.116)) * how.x;
	float r = spot((at - feet.zw) / vec2(0.088, 0.116)) * how.y;
	float body = spot(at / vec2(0.245, 0.225)) * how.z;
	float a = 1.0 - (1.0 - max(l, r) * mix(0.7, 0.92, dull)) * (1.0 - body * mix(0.3, 0.68, dull));
	ALBEDO = vec3(0.03, 0.034, 0.042);
	ALPHA = a;
}
