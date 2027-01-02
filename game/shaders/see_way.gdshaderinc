// What may stand between the camera and somebody one watches (scripts/see_through.gd) goes as a whole, a roof, a wall, a tree,
// softly, and nothing is ever cut in two. Shared by the stuff of the world (diorama_inc) and the crowns of the trees (crown_inc).
global uniform vec4 see_at;    // xyz: the chest of whoever is watched, w: how wide it is kept clear about them in tiles (0 = not at all)
global uniform vec3 see_dir;   // from them towards the camera
uniform vec4 see_crown = vec4(0.0);   // a wild plant: how wide its crown is, how high it begins, how high it ends; w: 1
uniform float see_trunk = 0.0;         // ...and how thick it is at the height of a person: a buttressed foot hides the whole of them
uniform vec2 see_haze = vec2(0.0);     // a tree beyond the edge of the land (Outland): from how far out to how far it is lost in the haze

// How far a tree beyond the edge of the land is lost in the haze.
float hazed(vec3 at, float size) {
	vec2 beyond = max(max(-at.xz, at.xz - size), vec2(0.0));
	return smoothstep(see_haze.x, see_haze.y, length(beyond));
}

// The whole plant is judged by where it stands: does its crown reach into the way from there to the eye?
float crown_gone(vec3 at, float size) {
	float wide = see_crown.x * size, low = see_crown.y * size, top = see_crown.z * size;
	vec3 to = at - see_at.xyz;
	float flat_ = length(see_dir.xz), rise = see_dir.y / flat_;
	vec2 way = see_dir.xz / flat_;
	float s = dot(to.xz, way), side = abs(to.x * way.y - to.z * way.x);
	float clear = see_at.w * mix(0.25, 0.8, smoothstep(0.5, 1.2, top));   // (a bush only right before them)
	float high = 0.35 + 0.35 * clear;
	float in_way = min(min(clear + wide - side, s + wide - 0.25), min(to.y + top + high - max(0.0, s - wide) * rise, high + (s + wide) * rise - to.y - low));
	float trunk = min(min(max(0.62, 0.56 + see_trunk * size) - side, s - 0.15 + max(0.0, see_trunk * size - 0.2)), to.y + low + 0.5 - s * rise);   // its trunk right before them
	return smoothstep(0.0, 0.3, max(in_way, trunk)) * smoothstep(0.02, 0.5, see_at.w);
}
