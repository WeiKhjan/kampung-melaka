shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// The sky over whoever looks out of their own eyes (Eyes, EyeSky). It is a picture that hangs behind everything and is worked out from the
// direction in which each point of it lies: haze at the horizon, in the very colour in which the land is lost (or its end would show),
// far hills there where no sea is, soft clouds (the same that drift in the water: sky_seen.gdshaderinc), the sun, the moon and the stars.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap, hint_default_white;
uniform sampler2D hills : repeat_enable, filter_linear;   // round the horizon from the south by the east: how high the hills stand
uniform vec3 haze = vec3(0.5, 0.65, 0.7);      // (linear, as all colours here)
uniform vec3 glow = vec3(0.0);                 // what the haze takes of the sun's light, toward it
uniform vec3 middle = vec3(0.3, 0.5, 0.7);
uniform vec3 zenith = vec3(0.1, 0.25, 0.55);
uniform vec3 hill = vec3(0.2, 0.35, 0.4);
uniform vec3 cloud_lit = vec3(1.0);
uniform vec3 cloud_dark = vec3(0.6);
uniform vec3 to_sun = vec3(0.0, 1.0, 0.0);
uniform vec3 sun_light = vec3(1.0);            // the sun's own colour; nothing when it is hidden
uniform float moon = 0.0;
uniform float stars = 0.0;
uniform vec3 drift = vec3(0.0, 0.0, 0.6);      // the clouds: how far they have gone, how much of the sky they fill
uniform float flash = 0.0;
global uniform float fine_detail;
#include "sky_seen.gdshaderinc"
varying vec3 dir;

void vertex() {
	dir = mat3(INV_VIEW_MATRIX) * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 d = normalize(dir);
	float h = max(d.y, 0.0);
	float sd = max(dot(d, to_sun), 0.0);
	vec3 air = haze + glow * pow(sd, 8.0);
	vec3 c = mix(middle, zenith, smoothstep(0.04, 0.72, h));
	c += sun_light * (0.10 * pow(sd, 6.0) + 0.22 * pow(sd, 48.0));
	c = mix(air, c, 1.0 - exp(-h * 6.5));
	if (stars > 0.001 && h > 0.04) {
		vec2 q = d.xz / (1.0 + h) * 46.0;
		vec2 id = fract(floor(q) * vec2(0.317, 0.473) + 0.5);
		id += dot(id, id.yx + 29.17);
		float pick = fract(id.x * id.y);
		float r = length(fract(q) - 0.2 - 0.6 * fract(id * vec2(9.2, 15.1)));
		c += vec3(0.82, 0.92, 1.0) * (1.0 - smoothstep(0.0, 0.08, r)) * smoothstep(0.72, 1.0, pick) * stars * smoothstep(0.05, 0.35, h);
	}
	// the sun, or the moon with its faint patches
	c += sun_light * smoothstep(0.99905, 0.9994, sd) * 1.6;
	if (moon > 0.0) {
		vec3 side = normalize(cross(to_sun, vec3(0.0, 1.0, 0.0)));
		vec2 on = vec2(dot(d, side), dot(d, cross(side, to_sun))) / 0.034;
		float disc = 1.0 - smoothstep(0.92, 1.0, length(on));
		c += vec3(0.16, 0.22, 0.34) * moon * pow(sd, 60.0);
		if (sd > 0.9) c = mix(c, vec3(0.86, 0.9, 0.92) * (0.72 + 0.5 * textureLod(noise_tex, on * 0.11 + 0.3, 0.0).r), disc * moon);
	}
	// clouds: the nearer the horizon the closer together, and lost in the haze there
	if (h > 0.01) {
		vec2 at = sky_real(d);
		float n = texture(noise_tex, at * 0.17 + drift.xy * 0.14).r * 0.68 + texture(noise_tex, at * 0.47 + drift.xy * 0.387).r * 0.32;
		if (fine_detail > 0.5) n += (texture(noise_tex, at * 1.57 + drift.xy * 0.5).g - 0.5) * 0.13;
		float much = smoothstep(0.59 - 0.3 * drift.z, 0.86 - 0.3 * drift.z, n);
		vec2 to = to_sun.xz * 0.5;
		float beyond_ = texture(noise_tex, (at + to) * 0.17 + drift.xy * 0.14).r;      // thinner toward the sun: that edge is lit
		float lit = clamp(0.62 + (n - beyond_) * 1.5 - 0.5 * smoothstep(0.55, 1.0, much) * (1.0 - h), 0.0, 1.0);
		vec3 k = mix(cloud_dark, cloud_lit, lit) + sun_light * 0.16 * pow(sd, 10.0) * (1.0 - 0.6 * much);
		c = mix(c, mix(air, k, smoothstep(0.02, 0.24, h)), much * 0.86 * smoothstep(0.015, 0.16, h));
	}
	// far hills, two rows of them, the farther the more of the haze they have taken
	float a = atan(d.x, d.z) * 0.15915494;
	float up = textureLod(hills, vec2(a, 0.5), 0.0).r;
	if (up > 0.01 && d.y < 0.14) {
		float one = textureLod(noise_tex, vec2(a * 2.0, 0.31), 0.0).r, two = textureLod(noise_tex, vec2(a * 9.0, 0.67), 0.0).r, three = textureLod(noise_tex, vec2(a * 31.0, 0.13), 0.0).r;
		float far_ = up * (0.012 + 0.13 * max(one - 0.32, 0.0) + 0.022 * two);
		float near_ = up * (0.006 + 0.07 * max(textureLod(noise_tex, vec2(a * 3.0, 0.83), 0.0).r - 0.3, 0.0) + 0.016 * three);
		c = mix(c, mix(air, hill, 0.34), smoothstep(0.002, -0.002, d.y - far_));
		c = mix(c, mix(air, hill, 0.55 * smoothstep(-0.02, 0.03, d.y)), smoothstep(0.002, -0.002, d.y - near_));
	}
	c += vec3(0.54, 0.7, 1.0) * flash * 0.4 * (0.4 + 0.6 * h);
	ALBEDO = mix(c, air, smoothstep(0.012, -0.004, d.y));
}
