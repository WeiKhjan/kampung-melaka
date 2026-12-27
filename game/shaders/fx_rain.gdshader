shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, world_vertex_coords, fog_disabled;

// One camera-facing ribbon per drop, tilted along its flight and depth tested against the town.
global uniform float wind_power;
global uniform float precipitation;
global uniform float night_glow;
uniform vec2 centre;
uniform float span;
uniform float phase;
uniform float zoom;
uniform float flash;
varying float opacity;

vec3 scatter(float id) {
	vec3 p = fract(id * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.xxy + p.yzz) * p.zyx);
}

void vertex() {
	float id = float(INSTANCE_ID);
	float cycle = phase + fract(id * 0.618034);
	float age = fract(cycle);
	vec3 seed = scatter(id + 7.371 * mod(floor(cycle), 512.0));
	vec2 start = seed.xy * span;
	float depth = seed.z;
	float lean = (wind_power - 0.25) * (0.32 + 0.12 * depth);
	vec3 flight = vec3(lean, -1.0, -lean * 0.45);
	// Wrap only at the boundary of the field, keeping drops in place as the camera pans.
	vec2 offset = start + flight.xz * (age * 8.0) - centre;
	vec2 xz = centre + mod(offset + span * 0.5, span) - span * 0.5;
	vec3 head = vec3(xz.x, 8.0 * (1.0 - age), xz.y);
	float scale = clamp(zoom / 12.0, 0.32, 1.32);
	float length_ = (0.16 + 0.38 * precipitation) * (0.55 + 0.75 * depth) * scale;
	float width = max(0.005, zoom / min(VIEWPORT_SIZE.x, VIEWPORT_SIZE.y) * 1.95);
	VERTEX = head - flight * UV.y * length_ + INV_VIEW_MATRIX[0].xyz * (UV.x - 0.5) * width;
	opacity = (0.25 + 0.23 * depth) * smoothstep(0.0, 0.09, age)
		* (1.0 - smoothstep(0.95, 1.0, age)) * smoothstep(0.0, 0.18, precipitation);
}

void fragment() {
	float edge = 1.0 - abs(UV.x * 2.0 - 1.0);
	ALBEDO = vec3(0.78, 0.89, 1.0) * (1.0 - 0.40 * night_glow + 0.42 * flash);
	ALPHA = edge * (1.0 - UV.y * 0.89) * opacity;
}
