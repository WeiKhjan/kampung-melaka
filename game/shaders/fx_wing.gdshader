shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
// Local space keeps the hinge in the same place at any bank angle.
// Instance data: phase, frequency, wander radius and glide amount.
uniform float size = 1.0;
uniform bool soaring = false;
varying vec3 tint;

vec2 turn(vec2 v, float a) {
	float c = cos(a), s = sin(a);
	return vec2(c * v.x - s * v.y, s * v.x + c * v.y);
}

void vertex() {
	vec4 data = INSTANCE_CUSTOM;
	if (UV2.x < 0.0) {
		// Dragonflies hover in place. Only the wings turn, each pair on its own beat.
		data = vec4(0.0);
		if (UV2.y > 0.0) {
			float phase = TIME * 48.0 + float(INSTANCE_ID) * 2.4 + UV2.y;
			float lift = sign(VERTEX.x) * (0.1 + 0.32 * sin(phase));
			VERTEX.xy = turn(VERTEX.xy, lift);
			NORMAL.xy = turn(NORMAL.xy, lift);
		}
	} else if (soaring) {
		data = vec4(fract(MODEL_MATRIX[3].y * 0.37), 0.47, 0.0, 1.0);
	}
	float ph = data.x * 6.28318;
	float cycle = TIME * data.y * 20.0 + ph;
	float rest = sin(TIME * 0.83 + ph);
	float glide = smoothstep(-0.14, 0.62, rest) * data.w;
	if (soaring) {
		glide = smoothstep(-0.99, -0.70, rest);
	}
	float r = data.z * 8.0;
	float beat = sin(cycle);
	if (UV2.x > 0.0) {
		float wrist = smoothstep(0.35, 1.0, UV2.y);
		float stroke = sin(cycle - 0.56 * wrist);
		float angle = mix(0.55 * stroke + 0.08, 0.15 + 0.035 * rest, glide);
		if (UV.x > 0.0) {
			// A bat flexes its fingers and pulls the outer membrane in on the recovery stroke.
			float fold = UV.x * max(0.0, cos(cycle - 0.56 * wrist)) * (1.0 - glide);
			VERTEX.x *= 1.0 - 0.26 * fold;
			VERTEX.z -= 0.21 * abs(VERTEX.x) * fold;
			angle += 0.18 * stroke * UV.x;
		}
		if (r > 0.0) {
			angle = 0.43 + beat * (0.88 - 0.5 * glide);
		}
		angle *= sign(VERTEX.x);
		VERTEX.xy = turn(VERTEX.xy, angle);
		NORMAL.xy = turn(NORMAL.xy, angle);
	}
	if (r > 0.0) {
		// Follow the tangent of a flower-patch loop. The offset is in world units.
		float t = TIME * 0.35 + ph;
		vec2 c = vec2(sin(t) + 0.5 * sin(t * 2.7), cos(t * 1.3) + 0.4 * cos(t * 3.1)) * r * 0.6;
		vec2 h = vec2(cos(t) + 1.35 * cos(t * 2.7), -1.3 * sin(t * 1.3) - 1.24 * sin(t * 3.1));
		float yaw = -atan(h.x, h.y);
		NORMAL.xz = turn(NORMAL.xz, yaw);
		VERTEX.xz = turn(VERTEX.xz, yaw);
		VERTEX = VERTEX * size + vec3(c.x, sin(t * 5.0) * 0.12 + beat * 0.016, c.y) / length(MODEL_MATRIX[0].xyz);
	} else {
		VERTEX.y -= 0.017 * beat * (1.0 - glide);
	}
	tint = COLOR.rgb;
}

void fragment() {
	ALBEDO = tint;
	BACKLIGHT = tint * 0.16;
	ROUGHNESS = 0.86;
}
