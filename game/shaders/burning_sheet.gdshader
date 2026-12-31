shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Sheets of joss paper with a square of gold or silver foil (scripts/joss_fire.gd), one draw for all that are on their way:
// INSTANCE_CUSTOM = (burnt 0..1, its number, silver 0/1, 0). A sheet catches at one corner; the fire eats inwards along
// a ragged glowing rim, what lies behind the rim blackens, curls up and is gone.
varying float burnt;
varying float seed;
varying float silver;
varying float eaten;
float hash21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1, 0)), f.x), mix(hash21(i + vec2(0, 1)), hash21(i + vec2(1, 1)), f.x), f.y);
}
vec2 corner(float n) { return vec2(step(0.5, fract(n * 3.7)), step(0.5, fract(n * 7.3))); }
void vertex() {
	burnt = INSTANCE_CUSTOM.x;
	seed = INSTANCE_CUSTOM.y;
	silver = INSTANCE_CUSTOM.z;
	vec2 start = corner(seed);
	// The rim must still be outside the paper while it is in the giver's hand.
	float lit = smoothstep(0.0, 0.07, burnt);
	eaten = burnt * 1.42 - length(UV - start) / 1.42 - (1.0 - lit) * 0.46;
	float curl = smoothstep(-0.29, 0.19, eaten);
	vec2 in_ = start - 0.5;
	// An uneven lengthwise crease catches the light as the foil turns over.
	float wave = (UV.y + seed) * 5.0 + TIME * 6.0;
	float fold = (0.007 + 0.004 * sin(wave)) * (1.0 - lit);
	VERTEX.y += abs(UV.x - 0.5) * fold + curl * curl * 0.055;
	VERTEX.xz -= in_ * curl * 0.045;
	NORMAL = normalize(NORMAL - vec3(sign(UV.x - 0.5) * fold / 0.074, 0.0, 0.0) - vec3(in_.x, 0.0, in_.y) * curl * 1.4);
}
void fragment() {
	float n = vnoise(UV * 7.0 + seed * 30.0) - 0.5;
	float e = eaten + n * 0.22;
	if (e > 0.12) discard;
	vec2 c = abs(UV - 0.5);
	float foil = 1.0 - smoothstep(0.24, 0.25, max(c.x, c.y * 1.05));
	float grain = vnoise(vec2(UV.x * 40.0, UV.y * 5.0));
	vec3 paper = vec3(0.93, 0.82, 0.55) * (0.94 + 0.12 * grain);
	vec3 leaf = mix(vec3(0.98, 0.72, 0.2), vec3(0.8, 0.83, 0.87), silver);
	vec3 col = mix(paper, leaf, foil);
	float char_ = smoothstep(-0.16, -0.015, e);
	col = mix(col, vec3(0.3, 0.15, 0.06), smoothstep(-0.3, -0.12, e));
	col = mix(col, vec3(0.03, 0.026, 0.025), char_);
	ALBEDO = col;
	ROUGHNESS = mix(0.85, 0.16 + 0.22 * grain, foil * (1.0 - char_));
	METALLIC = 0.35 * foil * (1.0 - char_);
	float rim = smoothstep(-0.035, 0.06, e) * (1.0 - smoothstep(0.085, 0.12, e));
	EMISSION = vec3(2.6, 0.85, 0.12) * rim * (0.75 + 0.5 * vnoise(UV * 9.0 + TIME * 3.0)) + leaf * foil * 0.1 * (1.0 - char_);
}
