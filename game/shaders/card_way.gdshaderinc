// The small cards the crowns of the trees are made of (scripts/crowns.gd): each carries a bunch of leaves (assets/leaves.png) and
// always turns its face to whoever looks, from every side and for the sun's shadow as well. Shared by the crowns themselves and by
// the line and the wash round a tree that is picked out (mark_rim, mark_fill).
// NORMAL: which way the crown faces there. The card was laid across it: UV is how far this corner lies from its middle.
// UV2: where on the sheet of leaves, less 2 along u (nothing else has a UV2.x below 0: that is how a card is known), or less 3
// if it is left out of the sun's shadow, for which half of the bunches are enough.
uniform sampler2D leaves : repeat_disable, filter_linear_mipmap, hint_default_white;

// From the corner of a card to its middle (in the mesh). Crowns.card lays it out the same way.
vec3 card_middle(vec3 corner, vec3 n, vec2 at) {
	vec3 u = normalize(cross(abs(n.y) < 0.7 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0), n));
	return corner - u * at.x - cross(n, u) * at.y;
}

bool shadeless(vec2 uv2) {
	return uv2.x < -2.0;
}

vec2 on_sheet(vec2 uv2) {
	return uv2 + vec2(shadeless(uv2) ? 3.0 : 2.0, 0.0);
}

// A way in the world, in the measures of a mesh that is turned and stretched by `m`.
vec3 into_mesh(vec3 way, mat3 m) {
	return (way * m) / vec3(dot(m[0], m[0]), dot(m[1], m[1]), dot(m[2], m[2]));
}

// Is there a leaf here? Near by every leaf has its edge; from afar, where they would only flicker, the bunch as a whole has one.
bool no_leaf(vec3 sheet, float texels) {
	return mix(sheet.r, sheet.b, smoothstep(1.3, 3.2, texels)) < 0.5;
}
