shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, world_vertex_coords, fog_disabled;
// Every splash of the game, all of them in one draw (scripts/splash.gd): the crown that is thrown up where somebody goes in, tears and
// falls apart in strands and drops along true arcs; the white column that shoots up behind a deep one; foam that spreads and fades, rings
// that run out, and the small rings where the drops come down again. A splash is one instance of the mesh; where the turn of an instance
// would be, it carries what it is (Splash._lay):
//   column 0 = (when it began on `clock`, its size, what kind: 0 a body, 1 a handful at the water, 2 against somebody, 3 a throw, 4 what
//              runs off, 5 only rings),  column 1 = (how deep it went 0..1, the water below its place, its number),  column 2 = the way it is thrown
// A vertex: UV the corner, UV2 = (its number 0..1, 0 the water's face / 1 drop / 2 crown / 3 column / 4 small ring), COLOR.r = up the crown.
global uniform float night_glow;
uniform float clock = 0.0;
varying float piece;
varying float seed;
varying float age;
varying float look;
varying vec4 part;   // size, kind, deep, spare
const float G = 5.2;       // how fast it all comes down: the people are small
// From 1 down to 0 as x goes from a to b (a smoothstep the wrong way round means nothing on some phones).
float fall(float a, float b, float x) { return 1.0 - smoothstep(a, b, x); }
float hash11(float p) { p = fract(p * 0.1031); p *= p + 33.33; p *= p + p; return fract(p); }
float hash21(vec2 p) { p = fract(mod(p, 64.0) * vec2(0.1234, 0.4562)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1, 0)), f.x), mix(hash21(i + vec2(0, 1)), hash21(i + vec2(1, 1)), f.x), f.y);
}
// ...that comes round to its beginning after `turn` cells.
float ringnoise(float x, float y, float turn) {
	float i = floor(x), f = x - i, j = floor(y), g = y - j;
	f = f * f * (3.0 - 2.0 * f); g = g * g * (3.0 - 2.0 * g);
	float i0 = mod(i, turn), i1 = mod(i + 1.0, turn);
	return mix(mix(hash21(vec2(i0, j)), hash21(vec2(i1, j)), f), mix(hash21(vec2(i0, j + 1.0)), hash21(vec2(i1, j + 1.0)), f), g);
}
// Where a drop starts and how fast: the same for the drop and for the ring it makes. x, z along the ground, y up.
void drop(float n, float s, float k, vec2 way, float deep, out vec3 from, out vec3 speed, out float begun) {
	float h1 = hash11(n * 91.7 + s), h2 = hash11(n * 57.3 + s + 3.0), h3 = hash11(n * 33.1 + s + 7.0);
	float a = 6.2832 * fract(n * 7.618 + s * 0.13);
	vec2 d = vec2(cos(a), sin(a));
	float ahead = dot(d, way);
	begun = 0.02 + 0.13 * h3;                       // they tear off the rim of the crown while it rises
	float r = (0.06 + 0.7 * begun) * k;
	from = vec3(d.x * r, 0.8 * begun * k, d.y * r);
	float out_ = (0.14 + 0.62 * h1 * h1) * k * (1.0 + 0.7 * ahead);
	speed = vec3(d.x * out_ + way.x * 0.16 * k, (0.75 + (1.0 + 0.35 * deep) * h2) * k * (1.0 + 0.18 * ahead), d.y * out_ + way.y * 0.16 * k);
}
void vertex() {
	float born = MODEL_MATRIX[0].x, size = MODEL_MATRIX[0].y, kind = MODEL_MATRIX[0].z;
	float deep = MODEL_MATRIX[1].x, below = MODEL_MATRIX[1].y, own = MODEL_MATRIX[1].z;
	vec3 way = MODEL_MATRIX[2].xyz;
	vec3 at = MODEL_MATRIX[3].xyz;
	vec3 right = INV_VIEW_MATRIX[0].xyz, up = INV_VIEW_MATRIX[1].xyz;
	piece = UV2.y;
	seed = UV2.x;
	age = clock - born;
	part = vec4(size, kind, deep, 0.0);
	float k = sqrt(max(size, 0.0));
	float s = fract(own * 0.618) * 61.0;   // (no two alike)
	vec2 c = UV * 2.0 - 1.0;
	look = age < 0.0 || size <= 0.0 ? 0.0 : 1.0;
	vec3 p = at;
	if (piece < 0.5) {   // the face of the water: rings and foam
		float reach = k * 1.15;
		look *= (1.0 - smoothstep(1.7, 2.3, age)) * step(kind, 1.5) + step(4.5, kind) * (1.0 - smoothstep(1.1, 1.5, age));
		p += vec3(c.x, 0.0, c.y) * reach;
		seed = s;
	} else if (piece < 1.5) {   // a drop
		vec3 from, speed;
		float begun = 0.0, grain = hash11(seed * 23.0 + s);
		float d = 0.0085 + 0.0135 * grain * grain;
		float strand = step(0.72, hash11(seed * 71.0 + 2.0));
		float ground = -below;
		if (kind < 2.5) {
			drop(seed, s, k, way.xz, deep, from, speed, begun);
			if (kind > 1.5) { speed.y *= 0.55; from.y = 0.0; }   // (against somebody: it bursts and drops)
			look *= kind > 0.5 ? step(seed, 0.6) : 1.0;
		} else if (kind < 3.5) {   // a double handful, strung out on its way to somebody
			float h = hash11(seed * 91.7 + s), side = hash11(seed * 57.3 + s) - 0.5;
			begun = 0.1 * h;
			float fly = 0.36 + 0.08 * grain;
			from = vec3(-way.z, 0.0, way.x) * side * 0.12;
			speed = way / fly + vec3(-way.z, 0.0, way.x) * side * 0.95 + vec3(0.0, 0.5 * G * fly + (grain - 0.5) * 0.5, 0.0);
			look *= 1.0 - smoothstep(fly * 1.05, fly * 1.3, age - begun);
		} else {   // what runs off somebody who has come up: from the hair, the elbows and the clothes
			begun = 1.5 * seed * seed;
			float a = seed * 47.0 + s;
			from = vec3(cos(a) * 0.075, 0.0, sin(a) * 0.075) * k - vec3(0.0, below * 0.75 * hash11(seed * 13.0 + s), 0.0);
			speed = vec3(cos(a), 0.0, sin(a)) * 0.05;
			d *= 0.8;
		}
		float t = age - begun;
		vec3 v = speed - vec3(0.0, G * t, 0.0);
		vec3 q = from + speed * t - vec3(0.0, 0.5 * G * t * t, 0.0);
		look *= step(0.0, t) * step(ground, q.y);
		vec2 dir = vec2(dot(v, right), dot(v, up));
		float quick = length(dir);
		dir = quick > 0.05 ? dir / quick : vec2(0.0, 1.0);
		float stretch = 1.0 + quick * 0.42 + strand * 3.6 * fall(0.05, 0.42, t);   // a strand of water, before it breaks
		float thin = 1.0 - 0.3 * strand;
		d *= mix(0.85, 1.25, clamp(k - 0.6, 0.0, 1.0)) * (1.0 - 0.3 * smoothstep(0.3, 0.9, t));
		vec2 o = vec2(-dir.y, dir.x) * c.x * d * thin + dir * c.y * d * stretch;
		p += q + right * o.x + up * o.y;
	} else if (piece < 2.5) {   // the crown: a thin wall of water, open above, torn at its rim
		float a = 6.2832 * UV.x;
		vec2 d = vec2(cos(a), sin(a));
		float ahead = dot(d, way.xz);
		float swell = 1.0 + 0.16 * sin(a * 3.0 + s) + 0.1 * sin(a * 7.0 - s * 2.0);   // (its torn rim is drawn below, finer than the mesh is)
		float high = max((1.42 + 0.3 * deep) * k * age - 0.5 * G * 1.15 * age * age, 0.0) * swell * (1.0 + 0.35 * ahead) * (kind > 0.5 ? 0.5 : 1.0);
		float r = (0.05 + 0.5 * pow(max(age, 0.0), 0.75)) * k * (1.0 + 0.22 * ahead);
		r *= 1.0 + COLOR.r * COLOR.r * (0.3 + 0.5 * age);
		p += vec3(d.x * r + way.x * 0.12 * age, high * COLOR.r, d.y * r + way.z * 0.12 * age);
		look *= (1.0 - smoothstep(0.3, 0.62, age)) * (1.0 - step(1.5, kind)) * step(0.02, high);
	} else if (piece < 3.5) {   // the column, a moment later, where the hole closes
		float t = age - 0.17;
		float high = max((1.9 + 0.9 * deep) * k * t - 0.5 * G * t * t, 0.0);
		float wide = 0.055 * k * (1.0 + 0.5 * t);
		look *= step(0.35, deep) * step(kind, 0.5) * step(0.0, t) * step(0.01, high);
		p += right * c.x * wide + vec3(way.x, 0.0, way.z) * -0.05 * UV.y + vec3(0.0, high * UV.y, 0.0);
	} else {   // a small ring where a drop came down
		vec3 from, speed;
		float begun;
		drop(seed, s, k, way.xz, deep, from, speed, begun);
		float fly = (speed.y + sqrt(speed.y * speed.y + 2.0 * G * (from.y + below))) / G;
		vec3 q = from + speed * fly;
		age -= begun + fly;
		look *= step(0.0, age) * (1.0 - smoothstep(0.25, 0.6, age)) * step(kind, 1.5);
		p += vec3(q.x, -below + 0.002, q.z) + vec3(c.x, 0.0, c.y) * (0.02 + 0.13 * age);
	}
	VERTEX = look > 0.0 ? p : at;
}
void fragment() {
	if (look <= 0.0) discard;
	vec3 dim = mix(vec3(1.0), vec3(0.34, 0.42, 0.56), night_glow);   // (as shaders/fall.gdshader: at night it has the night's light)
	vec2 c = UV * 2.0 - 1.0;
	float r = length(c);
	vec3 col = vec3(0.9, 0.97, 1.0);
	float a = 0.0;
	if (piece < 0.5) {
		float k = sqrt(part.x), at = r * k * 1.15;   // (so far from the middle)
		float whole = step(part.y, 0.5), hand = step(part.y, 1.5);
		for (int q = 0; q < 3; q++) {
			float t = age - 0.3 * float(q);
			float run = (0.05 + 0.44 * t * (1.0 - 0.13 * t)) * k;
			float thick = (0.011 + 0.018 * t) * (0.7 + 0.3 * k);
			float line = fall(0.0, thick, abs(at - run)) * step(0.0, t) * (1.0 - smoothstep(0.5, 1.5, t));
			a = max(a, line * (q == 2 ? whole * 0.4 : (q == 1 ? 0.45 : 0.62)));
		}
		a *= part.y > 4.5 ? 0.62 : 1.0;   // (only somebody moving in the water: quieter)
		// foam: it spreads, breaks into islands and is gone
		float wide = (0.1 + 0.36 * (1.0 - exp(-age * 2.4))) * k * mix(0.72, 1.0, whole);
		float ang = atan(c.y, c.x);
		float big = vnoise(c * k * 7.0 + seed), small = vnoise(c * k * 19.0 - seed);
		float n = big * 0.6 + small * 0.4;
		float gone = smoothstep(0.15, 1.7, age);
		float lace = 1.0 - smoothstep(0.04, 0.24, abs(small - 0.5) + 0.3 * abs(big - 0.5));   // the threads between the holes
		float foam = fall(0.5, 1.0, at / wide + (n - 0.5) * 0.9) * smoothstep(0.0, 0.08, age);
		foam *= mix(smoothstep(0.2 + 0.4 * gone, 0.42 + 0.4 * gone, n), lace, smoothstep(0.35, 1.0, age)) * (1.0 - gone * gone);
		a = max(a, foam * 0.85 * hand);
		a *= 1.0 - smoothstep(0.85, 1.0, r);
	} else if (piece < 1.5) {
		a = (1.0 - smoothstep(0.45, 1.0, r)) * 0.92;
		col = mix(vec3(0.7, 0.88, 0.95), vec3(1.0), fall(0.1, 0.7, length(c - vec2(-0.2, 0.3))));
	} else if (piece < 2.5) {
		float up = COLOR.r;
		float round_ = UV.x * 28.0;   // (comes round to where it began: the noise below repeats at 28)
		float n = ringnoise(round_, up * 1.6 - age * 4.0 + seed, 28.0);
		float fine = ringnoise(round_ * 2.0, up * 3.0 - age * 6.0 - seed, 56.0);
		float finger = ringnoise(round_, seed * 3.0 + age * 1.5, 28.0) * 0.7 + ringnoise(round_ * 2.0, seed * 5.0, 56.0) * 0.3;
		float rim = mix(0.62, 0.2, smoothstep(0.08, 0.5, age)) + 0.62 * finger;   // it stands in fingers, longer and thinner as it falls apart
		float inside = fall(rim - 0.16, rim, up);
		float holes = smoothstep(0.1, 0.55, age);
		float whole = smoothstep(holes * 0.8 - 0.1, holes * 0.8 + 0.2, n * 0.7 + fine * 0.3);
		float edge = smoothstep(rim - 0.34, rim - 0.1, up);   // thickest and whitest at the rim, clear below
		a = inside * whole * mix(0.26 + 0.42 * fine * (1.0 - 0.5 * up), 0.95, edge);
		col = mix(vec3(0.66, 0.86, 0.93), vec3(1.0), max(edge, fine * 0.7));
	} else if (piece < 3.5) {
		float n = vnoise(vec2(c.x * 2.0 + 7.0, UV.y * 6.0 - age * 6.0));
		float body = mix(0.95, 0.4, UV.y) * (0.75 + 0.5 * n);
		a = fall(body - 0.4, body, abs(c.x)) * (1.0 - smoothstep(0.86, 1.0, UV.y)) * fall(0.45, 0.78, age) * 0.9;
		col = mix(vec3(0.75, 0.9, 0.96), vec3(1.0), n);
	} else {
		a = fall(0.0, 0.3, abs(r - 0.7)) * 0.5 * (1.0 - smoothstep(0.1, 0.6, age));
	}
	ALBEDO = col * dim;
	ALPHA = clamp(a * min(look, 1.0), 0.0, 1.0);
}
