// Shared by the diorama and its selection outline. UV2.y near -2 is reserved for a hanging
// lantern. Its UVs carry the offset from the knot in the rest pose (Models._h_lantern).
bool paper_lantern(float tag) {
	return tag < -1.0 && tag > -3.0;
}

// Rotate a hanging vertical axis towards lean, without stretching the cord or the paper.
vec3 swing(vec3 v, vec2 lean, float c) {
	float along = dot(v.xz, lean);
	return vec3(v.xz - lean * (v.y + along / (1.0 + c)), v.y * c + along).xzy;
}

vec2 lamp_lean(vec3 knot, mat3 basis, float t, float wind) {
	float ph = dot(knot.xz, vec2(0.7, 0.9));
	float gust = 0.7 + 0.5 * sin(dot(knot.xz, vec2(0.32, 0.21)) - t * 0.9);
	float beat = t * 2.5 + ph * 2.0;
	vec2 breeze = vec2(0.12 + sin(t * 1.3 + ph) * 0.09, cos(t * 1.1 + ph * 1.3) * 0.07);
	breeze += vec2(sin(beat), cos(beat * 0.87)) * 0.055;
	return (vec3(breeze.x, 0.0, breeze.y) * basis).xz * (min(1.45, (wind + 0.25) * gust) / max(0.001, length(basis[0])));
}

void wind_sway(inout vec3 pos, inout vec3 normal, vec3 wp, mat3 basis, vec2 uv, vec2 kind, float sway, float t, float wind) {
	if (paper_lantern(kind.y)) {
		vec3 arm = vec3(uv.x, kind.y + 2.0, uv.y);
		vec3 knot = wp - basis * arm;
		vec2 lean = lamp_lean(knot, basis, t, wind);
		float c = sqrt(max(0.0, 1.0 - dot(lean, lean)));
		pos += swing(arm, lean, c) - arm;
		normal = swing(normal, lean, c);
		// Only the free tips of the silk tassels have sway of their own.
	}
	if (sway > 0.002) {
		float ph = wp.x * 0.7 + wp.z * 0.9;
		float gust = 0.7 + 0.5 * sin(wp.x * 0.32 + wp.z * 0.21 - t * 0.9);
		float k = sway * (0.6 + wind) * gust;
		if (kind.y == 4.0 && kind.x == 9.0) {
			// Air getting under a taut awning. Both rails stay fixed.
			pos.y += k * (0.05 * sin(t * 2.7 - ph * 3.0) + 0.02 * sin(t * 4.9 - ph * 6.0));
		} else {
			// Rotate the gust into the plant's frame. Randomly turned instances lean together.
			vec3 gust_dir = vec3(sin(t * 1.3 + ph) * 0.07 + sin(t * 4.7 + ph * 5.0) * 0.012,
				0.0, cos(t * 1.1 + ph * 1.3) * 0.05 + cos(t * 5.3 + ph * 6.0) * 0.01);
			pos += (gust_dir * basis) * k / max(0.001, length(basis[0]));
		}
	}
}
