class_name Sheet
extends RefCounted
## Review sheet for the art: lays models out in rows under the game's real light and camera angle and saves a picture.
##   --sheet="b:rumah,kedai;c:pendekar:0:silat,nyonya;a:harimau;p:coconut_palm;m:all" --shot=out.png [--t=0.3] [--zoom=N]
## Rows are separated by ';'. Items:  b:<building>[@level][#variant]  (no level = every level)   c:<kind>[:variant[:anim[:time[:heading]]]]
##   d:<decor id>[#variant[/mask]]   d:all:<group>   d:scene:garden   d:scene:joins:<v>   d:scene:paths:<v>   (decoration catalogue, see ModelsDecor)
##   a:<animal>[:speed[:time[:heading]]]   p:<Props function taking (MB, rng)>   m:all (material swatches)   x:prims (mesh-builder primitives)
## --parts also prints the triangles of every child node (body, limbs, head...).
## Prints "TRIS <item> <triangles>" for every model so that detail can be kept within budget.

## Footprints of buildings that are not in the data table yet.
const FOOT := {"kaamatan": [3, 3], "lihing": [2, 2], "gawai": [3, 3], "rumah_panjang": [4, 2], "balai": [4, 4]}

static func tris(m: Mesh) -> int:
	var n := 0
	if m == null:
		return 0
	for s in m.get_surface_count():
		var arr := m.surface_get_arrays(s)
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		n += idx.size() / 3
	return n

static func _node_tris(n: Node) -> int:
	var c := 0
	if n is MeshInstance3D:
		c += tris((n as MeshInstance3D).mesh)
	for ch in n.get_children():
		c += _node_tris(ch)
	return c

static func _prims() -> MeshInstance3D:
	var b := MB.new()
	b.lathe(PackedVector2Array([Vector2(0.12, 0), Vector2(0.2, 0.12), Vector2(0.22, 0.3), Vector2(0.1, 0.42), Vector2(0.13, 0.5)]), 0.3, 0, 0.3, Color(0.3, 0.45, 0.7), MB.GLAZE, 12)
	b.tube(PackedVector3Array([Vector3(0.8, 0, 0.3), Vector3(0.8, 0.4, 0.3), Vector3(1.0, 0.6, 0.3), Vector3(1.3, 0.55, 0.5)]), 0.05, Color(0.5, 0.4, 0.3), MB.WOOD, 6, 0.02)
	b.torus(0.25, 0.06, 1.8, 0.06, 0.4, Color(0.7, 0.7, 0.66), MB.STONE)
	b.torus(0.25, 0.04, 1.8, 0.3, 0.9, Color(0.8, 0.3, 0.2), MB.COL, 10, 5, Vector3(PI * 0.5, 0, 0), PI)
	b.extrude(PackedVector2Array([Vector2(-0.3, 0), Vector2(0.3, 0), Vector2(0.3, 0.3), Vector2(0, 0.6), Vector2(-0.3, 0.3)]), 0.1, 2.6, 0, 0.4, Color(0.9, 0.87, 0.78), MB.PLASTER)
	b.roof(1.4, 0.6, 1.0, 3.8, 0.4, 0.5, Color(0.6, 0.53, 0.38), false, 0.5, 0.25, 0.08, 0.06)
	b.box(1.1, 0.4, 0.7, 3.8, 0, 0.5, Color(0.7, 0.55, 0.36), MB.WEAVE)
	b.roof(1.0, 0.5, 1.2, 5.4, 0.4, 0.5, Color(0.72, 0.36, 0.26), true, 0.3, 0.0, 0.0, 0.05, MB.TILE)
	b.box(1.0, 0.4, 0.9, 5.4, 0, 0.5, Color(0.9, 0.87, 0.78), MB.PLASTER)
	return b.instance()

static func _swatches() -> MeshInstance3D:
	var b := MB.new()
	var cols := [Color(0.7, 0.7, 0.7), Color(0.6, 0.53, 0.38), Color(0.52, 0.39, 0.26), Color(0.8, 0.71, 0.5), Color(0.72, 0.7, 0.66), Color(0.72, 0.36, 0.26), Color(1.0, 0.72, 0.34), Color(1.0, 0.6, 0.2), Color(0.93, 0.76, 0.2), Color(0.72, 0.2, 0.16), Color(0.38, 0.52, 0.5), Color(0.91, 0.87, 0.78), Color(0.7, 0.36, 0.27), Color(0.42, 0.33, 0.26), Color(0.52, 0.39, 0.26), Color(0.5, 0.12, 0.2), Color(0.8, 0.71, 0.5), Color(0.25, 0.4, 0.7)]
	for k in cols.size():
		b.box(0.8, 0.8, 0.8, k * 1.0, 0, 0, cols[k], float(k))
		b.roof(0.8, 0.3, 0.8, k * 1.0, 0.8, 0, cols[k], false, 0.3, 0.0, 0.0, 0.03, float(k), false)
	b.sph(0.4, cols.size() * 1.0, 0.4, 0, Color(0.3, 0.55, 0.25), MB.LEAF)
	# near-white glaze: painted blue-and-white porcelain
	b.lathe(PackedVector2Array([Vector2(0.16, 0), Vector2(0.3, 0.2), Vector2(0.36, 0.5), Vector2(0.16, 0.78), Vector2(0.2, 0.9)]), cols.size() + 1.0, 0, 0, Color(0.93, 0.94, 0.95), MB.GLAZE, 16)
	b.cyl(0.12, 0.14, 1.1, cols.size() + 1.8, 0, 0, Color(0.52, 0.39, 0.26), MB.WOOD, 10)
	b.lathe(PackedVector2Array([Vector2(0.1, 0), Vector2(0.28, 0.1), Vector2(0.3, 0.3), Vector2(0.08, 0.5), Vector2(0.14, 0.62)]), cols.size() + 2.5, 0, 0, Color(0.93, 0.76, 0.2), MB.GOLD, 16)
	return b.instance()

## Decoration pieces: "<id>" (every variant), "<id>#v", "<id>#v/mask", "all:<group>", or "scene:garden" / "scene:joins:v" / "scene:paths:v".
static func _decor(it: String) -> Array:
	var out: Array = []
	if it.begins_with("scene:"):
		return [_decor_scene(it.substr(6))]
	var ids: Array = [it]
	if it.begins_with("all:"):
		ids = ModelsDecor.CATALOGUE.keys().filter(func(k: String) -> bool: return ModelsDecor.CATALOGUE[k]["group"] == it.get_slice(":", 1))
	for one: String in ids:
		var id := one.get_slice("#", 0)
		var c: Dictionary = ModelsDecor.CATALOGUE[id]
		var vs: Array = range(int(c["variants"]))
		var mask := 0
		if one.contains("#"):
			vs = [int(one.get_slice("#", 1).get_slice("/", 0))]
			mask = int(one.get_slice("/", 1)) if one.contains("/") else 0
		for v: int in vs:
			var mi := MeshInstance3D.new()
			mi.mesh = Models.mesh(id, 1, ModelsDecor.pack(v, mask))
			out.append([mi, float(c["w"]), float(c["d"]), "d:%s#%d/%d" % [id, v, mask]])
	return out

## Decoration laid out on a tile grid, with the neighbour masks worked out as the game would.
static func _decor_scene(name: String) -> Array:
	var root := Node3D.new()
	var tiles := {}   # Vector2i -> [id, variant]
	var size := Vector2i(10, 10)
	if name.begins_with("joins") or name.begins_with("paths"):   # joins:<v>, paths:<v>: small courts with every kind of corner
		var v := int(name.get_slice(":", 1))
		size = Vector2i(5, 5)
		for i in 5:
			for j in 5:
				if i in [0, 2, 4] or j in [0, 2, 4]:
					tiles[Vector2i(i, j)] = ["pagar" if name.begins_with("joins") else "laluan", v]
		if name.begins_with("joins"):
			tiles[Vector2i(1, 4)] = ["gate", v]
			tiles[Vector2i(4, 1)] = ["gate", v]
			tiles.erase(Vector2i(2, 1))
	else:
		var plan := {
			Vector2i(3, 2): ["rumah", 0], Vector2i(0, 0): ["pokok", 5], Vector2i(1, 1): ["pokok", 1], Vector2i(2, 1): ["pokok", 3], Vector2i(6, 1): ["pokok_hujan", 0],
			Vector2i(0, 9): ["pokok", 0], Vector2i(1, 5): ["kolam_teratai", 0], Vector2i(1, 3): ["bangku", 2], Vector2i(1, 7): ["bunga", 1], Vector2i(2, 7): ["bunga", 0],
			Vector2i(4, 5): ["lampu", 0], Vector2i(6, 5): ["bunga", 3], Vector2i(7, 5): ["bunga", 4], Vector2i(7, 7): ["kebun_mini", 1], Vector2i(6, 7): ["kebun_mini", 3],
			Vector2i(4, 7): ["bunga", 2], Vector2i(7, 3): ["bunga", 5], Vector2i(9, 3): ["pokok", 6], Vector2i(9, 8): ["lampu", 1], Vector2i(4, 9): ["tiang_panji", 2],
			Vector2i(6, 9): ["tugu_kancil", 0], Vector2i(9, 5): ["gerai", 0], Vector2i(2, 9): ["wau", 0], Vector2i(8, 9): ["bangku", 0], Vector2i(9, 6): ["sangkar_merbok", 0]}
		for k in 9:
			tiles[Vector2i(k, 8)] = ["pagar", 3 if k < 5 else 0]
			tiles[Vector2i(8, k)] = ["pagar", 0]
		tiles[Vector2i(5, 8)] = ["gate", 0]
		for k in [4, 5, 6, 7, 9]:
			tiles[Vector2i(5, k)] = ["laluan", 2]
		for k in [3, 4]:
			tiles[Vector2i(k, 4)] = ["laluan", 0]
		tiles.merge(plan)
	for at: Vector2i in tiles:
		var id: String = tiles[at][0]
		var v: int = tiles[at][1]
		var set_ := ["pagar", "gate"] if id in ["pagar", "gate"] else (["laluan", "jalan", "gate"] if id in ["laluan", "jalan"] else [])
		if not set_.is_empty():
			var mask := 0
			for q: Array in [[Vector2i(0, -1), 1], [Vector2i(1, 0), 2], [Vector2i(0, 1), 4], [Vector2i(-1, 0), 8]]:
				var n: Vector2i = at + (q[0] as Vector2i)
				if tiles.has(n) and tiles[n][0] in set_:
					mask |= int(q[1])
			v = ModelsDecor.pack(v, mask)
		var mi := MeshInstance3D.new()
		mi.mesh = Models.mesh(id, 1, v)
		mi.position = Vector3(at.x, 0, at.y)
		root.add_child(mi)
	var shift := ((size.x + size.y) * 0.7071 * 0.8 + 2.6) * 0.5 - 2.4   # the sheet frames a single row a little below its middle
	for n: Node3D in root.get_children():
		n.position += Vector3(1, 0, 1).normalized() * shift
	return [root, float(size.x), float(size.y), "d:scene:" + name]

## Builds the sheet under `root`; returns the bounding rectangle centre and the zoom that fits it.
static func build(root: Node3D, spec: String, aspect := 1.78) -> Array:
	var right := Vector3(1, 0, -1).normalized()   # screen right for the game camera
	var down := Vector3(1, 0, 1).normalized()     # towards the viewer
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var row_off := 0.0
	var max_w := 0.0
	var rows := spec.split(";", false)
	for r in rows:
		var items: Array = []   # [node, footprint w, footprint d, label]
		var kind := "b"
		for raw in r.split(",", false):
			var it := raw.strip_edges()
			if it.length() > 2 and it[1] == ":":
				kind = it[0]
				it = it.substr(2)
			match kind:
				"b":
					var vr := int(it.get_slice("#", 1)) if it.contains("#") else 0
					it = it.get_slice("#", 0)
					var id := it.get_slice("@", 0)
					var w := float(D.B[id]["w"]) if D.B.has(id) else float(FOOT.get(id, [3, 3])[0])
					var d := float(D.B[id]["d"]) if D.B.has(id) else float(FOOT.get(id, [3, 3])[1])
					var lvls: Array = []
					if it.contains("@"):
						lvls = [int(it.get_slice("@", 1))]
					else:
						for lv in range(1, (D.max_lvl(id) if D.B.has(id) else (3 if FOOT.has(id) else 1)) + 1):
							lvls.append(lv)
					for lv: int in lvls:
						var mi := MeshInstance3D.new()
						mi.mesh = Models.mesh(id, lv, vr)
						items.append([mi, w, d, "%s@%d#%d" % [id, lv, vr]])
				"c":
					var p := it.split(":")
					var n := Chars.make(p[0], int(p[1]) if p.size() > 1 else 0)
					Chars.pose(n, p[2] if p.size() > 2 else "idle", float(p[3]) if p.size() > 3 else 0.35)
					n.scale *= 3.0
					n.rotation.y = PI * (float(p[4]) if p.size() > 4 else 0.25)   # heading in half turns; 0.25 faces the camera
					items.append([n, 1.2, 1.2, "c:" + it, "centre"])
				"a":
					var p := it.split(":")
					var n := Chars.make_animal(p[0])
					Chars.pose_animal(n, float(p[1]) if p.size() > 1 else 0.0, float(p[2]) if p.size() > 2 else 0.3)
					n.scale *= 3.0
					n.rotation.y = PI * (float(p[3]) if p.size() > 3 else 0.6)
					items.append([n, 2.0, 2.0, "a:" + it, "centre"])
				"p":
					var b := MB.new()
					Callable(Props, it).call(b, rng)
					items.append([b.instance(), 2.4, 2.4, "p:" + it, "centre"])
				"d":   # d:<id>[#variant][/mask]   d:all:<group>   d:scene:<name>
					items.append_array(_decor(it))
				"m":
					items.append([_swatches(), 21.0, 1.0, "m:all", "line"])
				"x":
					items.append([_prims(), 6.2, 1.2, "x:prims", "line"])
		var x := 0.0
		var depth := 0.0
		for it: Array in items:
			var n: Node3D = it[0]
			var w: float = it[1]
			var d: float = it[2]
			var mode: String = it[4] if it.size() > 4 else "foot"
			var span := (w + d) * 0.7071 if mode != "line" else w
			var c := right * (x + span * 0.5) + down * row_off
			if mode == "centre":
				n.position = c
			elif mode == "line":   # the model's own x axis runs along the screen
				n.rotation.y = PI * 0.25
				n.position = right * x + down * row_off
			else:
				n.position = c - Vector3(w * 0.5, 0, d * 0.5)
			if (it[3] as String).get_slice("@", 0) in ["junk", "dhow", "lanun"]:   # ships lie as they do at the pier
				n.rotation.y = -PI * 0.5
				n.position = c
			root.add_child(n)
			print("TRIS %s %d" % [it[3], _node_tris(n)])
			if OS.get_cmdline_user_args().has("--parts"):   # triangles of every part of a figure
				var parts: Array = []
				for ch in n.get_children():
					parts.append(_node_tris(ch))
				print("  parts ", parts)
			x += span + 0.6
			depth = maxf(depth, span if mode != "line" else 2.0)
		max_w = maxf(max_w, x)
		row_off += depth * 0.8 + 2.6
	var g := MB.new()
	g.quad(120, 120, 0, -0.01, 0, Color(0.36, 0.55, 0.27))
	var gi := g.instance(false)
	root.add_child(gi)
	var centre := right * (max_w * 0.5) + down * (row_off * 0.5 - 2.4)
	return [centre, maxf(max_w / aspect, row_off * 0.6 + 1.5) * 1.06]
