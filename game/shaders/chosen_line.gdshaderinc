// The line round what is chosen (scripts/outline.gd): the thing itself drawn again over itself, once in its place to
// note its shape in the stencil, then a few times moved aside by some pixels, drawn only where nothing has been noted
// yet. What is drawn is noted too, so every spot of the screen is coloured once, by the first that comes to it: the
// gold next to the thing, the dark rim outside the gold, and last, faintly, what something else stands in front of.
// Number 4 in the stencil: 1 and 2 are the trees picked out (mark_fill.gdshader), whose lines this never touches.
// Outline makes the shaders from this: with NEAR defined the line is hidden by what stands before the thing, without
// it is seen through everything; CLOTH is for the flag on its staff.
stencil_mode read, write, compare_not_equal, 4;

uniform vec4 tint = vec4(1.0, 0.7, 0.2, 1.0);   // (as it goes into the tone curve: Outline.untone)
uniform vec2 aside = vec2(0.0);                 // which way, on the screen, and how far: 1 = the width of the line
uniform ivec2 cut_parts = ivec2(0);             // the two halves of SeeThrough's mask
global uniform float wind_power;
global uniform float night_glow;
varying float v_y;
#ifdef CLOTH
global uniform float precipitation;
#include "res://shaders/flag_wave.gdshaderinc"
#endif

void vertex() {
#ifdef CLOTH
	float fold;
	flag_wave(VERTEX, UV, NODE_POSITION_WORLD, TIME, wind_power, precipitation, fold);
#else
	if (UV2.x > 17.5 && UV2.x < 18.5) VERTEX = vec3(0.0);   // a free-standing flame: the line goes round what it burns on
	// the sway of diorama_inc.gdshaderinc, so that the line moves with the leaves
	float sway = 1.0 - COLOR.a;
	if (sway > 0.002) {
		vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float ph = wp.x * 0.7 + wp.z * 0.9;
		float gust = 0.7 + 0.5 * sin(wp.x * 0.32 + wp.z * 0.21 - TIME * 0.9);
		float k = sway * (0.6 + wind_power) * gust;
		vec3 gust_dir = vec3(sin(TIME * 1.3 + ph) * 0.07 + sin(TIME * 4.7 + ph * 5.0) * 0.012,
			0.0, cos(TIME * 1.1 + ph * 1.3) * 0.05 + cos(TIME * 5.3 + ph * 6.0) * 0.01);
		VERTEX += (gust_dir * mat3(MODEL_MATRIX)) * k / max(0.001, length(MODEL_MATRIX[0].xyz));
	}
	int part = int(CUSTOM0.r * 255.0 + 0.5);
	if (part > 0 && part < 64 && (cut_parts[part >> 5] & (1 << (part & 31))) != 0) VERTEX = vec3(0.0);
#endif
	v_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	vec4 at = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	POSITION = PROJECTION_MATRIX * at;
#ifdef NEAR
	// judged a little nearer than it is, so that the ground it stands on and the wall behind do not cut the line
	vec4 near = PROJECTION_MATRIX * (at + vec4(0.0, 0.0, 0.3, 0.0));
	POSITION.z = near.z / near.w * POSITION.w;
#endif
	// as wide on a phone as on a desk, and at every distance
	float px = max(1.6, 0.0034 * min(VIEWPORT_SIZE.x, VIEWPORT_SIZE.y));
	POSITION.xy += aside * px * 2.0 / VIEWPORT_SIZE * POSITION.w;
}

void fragment() {
	if (v_y < -0.068) discard;   // the piles of a pier go on below the water (Terrain.WATER_Y): not so the line
	// at full strength it would shine like a lamp in the dark, and the lamplight there turns gold to orange
	ALBEDO = tint.rgb * mix(vec3(1.0), vec3(0.55, 0.66, 0.6), night_glow);
	ALPHA = tint.a;
}
