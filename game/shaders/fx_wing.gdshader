shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled, world_vertex_coords;
// Birds and butterflies: UV2.x = distance out along the wing, flapped here.
// Instance data = (beat phase, beat speed, wander radius, glide share). Radius 0 = moved by its node (birds).
uniform float size = 1.0;      // 0 hides the whole flock
uniform float height = 0.0;
varying vec3 tint;
void vertex() {
	float ph = INSTANCE_CUSTOM.x * 6.283;
	float glide = smoothstep(0.55, 0.8, sin(TIME * 0.7 + ph) * 0.5 + 0.5) * INSTANCE_CUSTOM.w;
	float beat = sin(TIME * INSTANCE_CUSTOM.y * 20.0 + ph) * (1.0 - glide) + glide * 0.35;
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 v = VERTEX - o;
	float out_ = UV2.x;
	v.y += beat * out_ * mix(0.55, 1.3, step(0.001, INSTANCE_CUSTOM.z)) * length(MODEL_MATRIX[0].xyz);
	float r = INSTANCE_CUSTOM.z * 8.0;
	if (r > 0.0) { // butterflies wander in loops round their flower patch, turning to face the way they go
		float t = TIME * 0.35 + ph;
		vec2 c = vec2(sin(t) + 0.5 * sin(t * 2.7), cos(t * 1.3) + 0.4 * cos(t * 3.1)) * r * 0.6;
		vec2 h = normalize(vec2(cos(t) + 1.35 * cos(t * 2.7), -1.3 * sin(t * 1.3) - 1.24 * sin(t * 3.1)) + 0.001);
		v = vec3(h.y * v.x + h.x * v.z, v.y, -h.x * v.x + h.y * v.z);
		o += vec3(c.x, sin(t * 5.0) * 0.12 + beat * 0.03, c.y);
	}
	VERTEX = o + v * size;
	NORMAL = vec3(0.0, 1.0, 0.0);
	tint = COLOR.rgb;
}
void fragment() {
	ALBEDO = tint;
	EMISSION = tint * 0.12;
	ROUGHNESS = 1.0;
}
