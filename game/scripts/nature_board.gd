class_name NatureBoard
extends RefCounted
## The animals, the plants, the rocks and the small things that lie on the land, one by one: for review sheets and for the
## check that none of them is only painted (tools/test_nature.gd).
##   godot --path game -- --sheet="n:cat,hen,goat;n:palm,banana" --shot=out.png      (n:<name>[~<how finely, 0 to 2: Green.level>][:<heading in half turns>])
##   n:beasts   n:birds   n:small   n:trees   n:plants   n:rocks   n:beach   n:made            a whole group

const GROUPS := {
	"beasts": ["kerbau", "harimau", "rusa", "kancil", "cat", "cat1", "cat2", "goat", "goat1", "turtle", "gajah"],
	"birds": ["ayam", "hen", "cock", "chick", "egret", "egret_peck", "duck", "duck1", "hornbill", "fish", "fish_hung", "fish_dry"],
	"small": ["s_dove", "s_egret", "s_heron", "s_kingfisher", "s_munia", "s_swallow", "s_hen", "s_chick", "s_duck_stand", "s_macaque_sit", "s_macaque_walk",
		"s_squirrel", "s_mousedeer", "s_otter_land", "s_monitor", "s_mudskipper", "s_turtle"],   # (SmallArt)
	"trees": ["rain", "rain2", "tall", "canopy", "palm", "banana", "bamboo", "mangrove", "nipah", "tualang"],
	"plants": ["bush", "flower", "fern", "pandan", "tuft", "wild", "clump", "reeds", "lotus", "tea", "pitcher", "rafflesia", "paddy"],
	"rocks": ["rock", "pebbles", "termites", "ore", "karst", "boulder", "shrine_stone"],
	"beach": ["shells", "driftwood", "coral", "vine", "husk", "frond", "stumps", "mushroom_log", "drift_log"],
	"made": ["rope_walk", "platform"],
}
const BIG := {"cat": 5.0, "cat1": 5.0, "cat2": 5.0, "hen": 5.0, "cock": 5.0, "chick": 6.0, "egret": 4.0, "egret_peck": 4.0, "duck": 5.0, "duck1": 5.0,
	"fish": 6.0, "fish_hung": 6.0, "fish_dry": 6.0, "goat": 3.0, "goat1": 3.0, "turtle": 3.0, "hornbill": 2.2, "ayam": 5.0, "kancil": 4.0, "kerbau": 3.0, "harimau": 3.0, "rusa": 3.0,
	"tualang": 0.4, "karst": 0.6, "tall": 0.6, "platform": 0.7, "shells": 2.0, "husk": 2.0, "pebbles": 2.5, "tuft": 2.0, "wild": 2.0, "paddy": 2.0, "driftwood": 1.6, "coral": 1.6}

## What a node (an animal in its parts) or a mesh is made of: the share of its surface that is plain paint, 0..1.
static func painted(what: Variant) -> float:
	var sum := Vector2.ZERO
	var todo: Array = [[what, Transform3D.IDENTITY]]
	while not todo.is_empty():
		var e: Array = todo.pop_back()
		var mesh: Mesh = null
		if e[0] is Mesh:
			mesh = e[0]
		elif e[0] is MeshInstance3D:
			mesh = (e[0] as MeshInstance3D).mesh
		if e[0] is Node:
			for ch in (e[0] as Node).get_children():
				todo.append([ch, Transform3D.IDENTITY])
		if mesh == null:
			continue
		for s in mesh.get_surface_count():
			var arr := mesh.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var k: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			for i in range(0, idx.size(), 3):
				var area := (v[idx[i + 1]] - v[idx[i]]).cross(v[idx[i + 2]] - v[idx[i]]).length()
				# (below 0: a card of a crown, whose leaves are on a sheet)
				sum += Vector2(area if absf(k[idx[i]].x) < 0.5 else 0.0, area)
	return sum.x / maxf(sum.y, 1e-9)

static func node(id: String) -> Node3D:
	if Chars.ANIMALS.has(id):
		var n := Chars.make_animal(id)
		Chars.pose_animal(n, 0.0, 0.3)
		return n
	if id.begins_with("cat"):
		var c := Cat.make(int(id.substr(3)))
		for k in 30:
			Cat.pose(c, 0.3 if id == "cat1" else 0.0, k * 0.03)
		return c
	if id == "gajah":   # (bare, as it goes to bathe)
		var e := Elephant.new()
		e.dressed(false)
		return e.root
	if id.begins_with("s_"):
		var m := MeshInstance3D.new()
		m.mesh = SmallArt.mesh(id.substr(2))
		return m
	var b := MB.new()
	draw(b, id)
	return b.instance()

static func draw(b: MB, id: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var t := Terrain.new()
	match id:
		"goat": Models._w_goat(b, 0, 0, 0, Color(0.93, 0.85, 0.7))
		"goat1": Models._w_goat(b, 0, 0, 0, Color(0.42, 0.3, 0.22))
		"hen": Models._hen(b, 0, 0, 0, Color(0.82, 0.48, 0.22))
		"cock": Models._hen(b, 0, 0, 0, Color(0.36, 0.25, 0.2), true)
		"chick": Models._chick(b, 0, 0, 0)
		"egret": Models._w_egret(b, 0, 0, 0, 0)
		"egret_peck": Models._w_egret(b, 0, 0, 0, 0, true)
		"duck": Models._w_duck(b, 0, 0, 0, 0, Color(0.72, 0.64, 0.52))
		"duck1": Models._w_duck(b, 0, 0, 0, 0, Color(0.93, 0.9, 0.82), Color(0.93, 0.9, 0.82))
		"fish": Models._w_fish(b, 0, 0, -0.07, 0.16, Color(0.78, 0.85, 0.9), true)
		"fish_hung": Models._w_fish(b, 0, 0.2, 0, 0.16, Color(0.7, 0.77, 0.83))
		"fish_dry": Models._w_fish(b, 0, 0, -0.07, 0.16, MB.C("d49a6a"), true, 0.8)
		"turtle": Props.turtle(b, rng)
		"hornbill":
			b.at(0, 0.38, 0)
			Props.hornbill_perched(b)
		"termites": Props.termite_mound(b, rng)
		"mushroom_log": Props.mushroom_log(b, rng)
		"tualang": Props.tualang(b, rng)
		"rafflesia": Props.rafflesia(b, rng)
		"ore": Props.ore_outcrop(b, rng)
		"karst": Props.karst(b, rng)
		"boulder": Props.rock(b, rng, 0.8)
		"shrine_stone": Props.shrine_stone(b, rng)
		"coral": Props.coral(b, rng)
		"stumps": Props.stumps(b, rng)
		"rope_walk": Props.rope_walk(b, Vector3(-1.5, 0.3, 0), Vector3(1.5, 0.3, 0), 0.2)
		"platform": Props.tree_platform(b, 1.6, true)
		"drift_log": t._drift_log(b, -0.8, 0.0)
		_: t._grow(id, 0, b, rng)
	b.reset()
	t.free()

## For Sheet: [node, width, depth, name, "centre"] for a model or a group of them.
static func items(it: String) -> Array:
	var id := it.get_slice(":", 0)
	var out := []
	for one: String in GROUPS.get(id, [id]):
		if one.contains("~"):
			Green.level = int(one.get_slice("~", 1))
			one = one.get_slice("~", 0)
		var n := node(one)
		Green.level = 1
		n.scale *= float(BIG.get(one, 5.0 if one.begins_with("s_") else 1.0))
		n.rotation.y = PI * (float(it.get_slice(":", 1)) if it.contains(":") else 0.45)
		out.append([n, 1.0, 1.0, "n:" + one, "centre"])
	return out
