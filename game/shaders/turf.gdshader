shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// The short grass of the lawns (scripts/turf.gd). COLOR: the zone colour of the ground under the patch; CUSTOM0: how far
// up the blade, and which blade it is. Its colour is worked out once per vertex, as
// ground.gdshader works out that of the lawn, so that it grows out of the ground without a seam.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D path_map : repeat_disable, filter_linear, hint_default_black;
uniform sampler2D land_map : repeat_disable, filter_linear, hint_default_black;
uniform sampler2D dusk_map : repeat_disable, filter_linear, hint_default_white;
global uniform float night_glow;
global uniform float wetness;
global uniform float wind_power;
global uniform vec4 season;
global uniform vec4 cloud_light;   // a: how much of a golden hour it is
uniform float map_size = 48.0;
uniform float grown = 1.0;   // 0 sunk into the ground (the view is far) .. 1
// Who stands or goes in the grass (scripts/wake.gd): it is down from the legs (xy) back to where they were a moment ago (zw)
uniform int legs = 0;
uniform vec4 pressed[10];
uniform vec2 press_how[10];   // how far it is pushed aside, and how much
uniform vec4 press_box;       // all of them lie within this
varying vec3 tone;
varying vec3 glow;

void vertex() {
	float t = CUSTOM0.x;
	float who = CUSTOM0.y;
	vec3 root = (MODEL_MATRIX * vec4(VERTEX.x, 0.0, VERTEX.z, 1.0)).xyz;
	vec2 p = root.xz;
	vec2 muv = p / map_size;
	vec4 path = textureLod(path_map, muv, 0.0);
	vec4 land = textureLod(land_map, muv, 0.0);
	vec4 big = textureLod(noise_tex, p * 0.043, 0.0);
	vec4 mid = textureLod(noise_tex, p * 0.31 + big.ba * 0.05, 0.0);
	// as the lawn in ground.gdshader
	float broad = big.r + (mid.r - 0.5) * 0.45;
	vec3 g = COLOR.rgb * vec3(0.84, 0.86, 0.89) * (0.84 + 0.27 * broad);
	g = mix(g, g * vec3(1.12, 1.04, 0.84), smoothstep(0.46, 0.78, broad) * 0.65);
	g = mix(g, g * vec3(0.62, 0.8, 0.82), smoothstep(0.52, 0.24, broad) * 0.8);
	g *= mix(vec3(1.0), vec3(0.81, 0.95, 0.87), season.x);
	vec3 straw = g * vec3(1.34, 1.14, 0.76);
	g = mix(g, straw, season.y * (0.5 + 0.5 * smoothstep(0.3, 0.75, broad)));
	g *= mix(vec3(0.62, 0.7, 0.72), vec3(1.42, 1.36, 1.02), t) * (0.86 + 0.28 * who);
	tone = g * mix(1.0, 0.76, wetness);
	// no blade in a road, under a house or on worn earth; the last ones before it are short
	float bare = max(max(path.r * 2.4, path.b * 3.0), land.r * 2.2 + (mid.r - 0.5) * 0.5);
	float tall = grown * (1.0 - smoothstep(0.3 + 0.35 * who, 0.55 + 0.45 * who, bare)) * (0.55 + 0.75 * smoothstep(0.25, 0.6, mid.r));
	if (PROJECTION_MATRIX[3][3] < 0.5) tall *= 1.0 - smoothstep(8.5, 12.5, distance(root, CAMERA_POSITION_WORLD));   // (out of somebody's eyes, Eyes: it sinks into the ground with the distance)
	VERTEX.y *= tall;
	float gust = 0.7 + 0.5 * sin(root.x * 0.32 + root.z * 0.21 - TIME * 0.9);
	float ph = root.x * 0.7 + root.z * 0.9;
	vec3 lean = vec3(sin(TIME * 1.3 + ph) + 0.3 * sin(TIME * 4.7 + ph * 5.0), 0.0, cos(TIME * 1.1 + ph * 1.3)) * 0.011;
	VERTEX += (lean * mat3(MODEL_MATRIX)) * t * tall * (0.6 + wind_power) * gust;
	if (legs > 0 && p.x > press_box.x && p.y > press_box.y && p.x < press_box.z && p.y < press_box.w) {
		vec2 push = vec2(0.0);
		float low = 0.0;
		for (int k = 0; k < legs; k++) {
			vec2 ab = pressed[k].zw - pressed[k].xy;
			vec2 o = p - pressed[k].xy;
			float back = clamp(dot(o, ab) / max(dot(ab, ab), 0.0001), 0.0, 1.0);   // 0 at the legs .. 1 where it is up again
			vec2 off = o - ab * back;
			float far = length(off);
			float w = (1.0 - smoothstep(0.3 * press_how[k].x, press_how[k].x, far)) * press_how[k].y * (1.0 - back * back);
			push += off / max(far, 0.01) * w;
			low = max(low, w);
		}
		VERTEX += (vec3(push.x, 0.0, push.y) * mat3(MODEL_MATRIX)) * t * tall * 0.085;
		VERTEX.y *= 1.0 - 0.72 * low;
		tone *= 1.0 - 0.16 * low * t;   // (a leaning blade shows more of its dark side)
	}
	NORMAL = vec3(0.0, 1.0, 0.0);
	float lamp = night_glow > 0.01 ? land.g * textureLod(dusk_map, muv, 0.0).r : 0.0;
	glow = mix(g, vec3(dot(g, vec3(0.3, 0.59, 0.11))), 0.35) * vec3(1.0, 0.7, 0.4) * lamp * lamp * night_glow * 1.4;
	glow += tone * vec3(0.5, 0.3, 0.08) * cloud_light.a * t * t;   // the low sun in the tips of the blades
}

void fragment() {
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);   // lit as the ground is, whichever side is seen
	ALBEDO = tone;
	EMISSION = glow;
	ROUGHNESS = mix(0.95, 0.5, wetness * 0.8);
	SPECULAR = 0.1;
}
