class_name Surfaces
extends RefCounted
## The sample board of the surface kinds (docs/SURFACES.md): each on a ball, a post and a flat panel, with its name.
##   godot --path game -- --sheet=x:surfaces --shot=out.png [--t=0.75] [--zoom=2.4 --at=x,z]      the whole board
##   ... --sheet=x:surfaces:33+34                                                                 only these kinds
## tools/test_surfaces.gd looks at the same samples, one at a time.

const PER_ROW := 6
const WIDE := 0.98    # room for one kind along the row
const DEEP := 1.3     # and from one row to the next

## kind -> [name, colour of the sample]
const KINDS := {
	0: ["COL", "c8553c"], 3: ["WEAVE", "ccb580"], 23: ["COTTON", "ead9a8"], 24: ["STRIPE", "8a4a38"], 25: ["CHECK", "2f5488"], 26: ["SILK", "b8342c"],
	27: ["HAIR", "211a1a"], 28: ["FUR", "a8703c"], 29: ["FEATHER", "c87838"], 30: ["SCALE", "6f9aa8"], 31: ["LEATHER", "7a4a2a"], 32: ["CLAY", "b8693f"],
	33: ["BAMBOO", "c8b060"], 34: ["ROPE", "c2a468"], 35: ["SACK", "b0905c"], 36: ["NET", "b8a274"], 37: ["PEEL", "e08a28"], 38: ["IRON", "4a4c52"],
	40: ["EARTH", "9a7a52"], 41: ["TURF", "6f9a4a"], 42: ["DRESSED", "b8b2a6"], 43: ["LIMEWASH", "3f9ea8"],
	50: ["BARK", "8f7658"], 51: ["PALM", "b09a7c"], 52: ["LEAFAGE", "4f8038"], 53: ["HIDE", "857c76"],
	54: ["POLISH", "7a4526"], 55: ["LACQUER", "a8281e"],
}

## One kind on a ball the size of a head, a post and a panel; x along the row.
static func sample(b: MB, kind: int, x := 0.0, z := 0.0, col := Color(-1, 0, 0)) -> void:
	var c := Color(str(KINDS[kind][1])) if col.r < 0.0 else col
	var m := float(kind)
	b.sph(0.15, x + 0.16, 0.15, z + 0.1, c, m, Vector3.ONE, 16, 10)
	b.cyl(0.06, 0.06, 0.42, x + 0.4, 0, z, c, m, 14)
	b.box(0.34, 0.42, 0.05, x + 0.66, 0, z, c, m, Vector3(-0.5, 0, 0))   # (leaning back: the sun reaches it)

static func board(which: Array = []) -> Node3D:
	var root := Node3D.new()
	var b := MB.new()
	var n := 0
	for kind: int in (KINDS.keys() if which.is_empty() else which):
		var at := Vector2(n % PER_ROW * WIDE, n / PER_ROW * DEEP)
		sample(b, kind, at.x, at.y)
		var l := Label3D.new()
		l.text = str(KINDS[kind][0])
		l.font_size = 48
		l.pixel_size = 0.0016
		l.outline_size = 14
		l.modulate = Color(1, 0.97, 0.88)
		l.outline_modulate = Color(0.15, 0.12, 0.1)
		l.position = Vector3(at.x + 0.42, 0.03, at.y + 0.36)
		l.rotation.x = -0.8
		root.add_child(l)
		n += 1
	root.add_child(b.instance())
	return root

static func size(count := KINDS.size()) -> Vector2:
	return Vector2(mini(count, PER_ROW) * WIDE, ceilf(float(count) / PER_ROW) * DEEP)
