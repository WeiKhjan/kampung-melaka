class_name Sheet
extends RefCounted
## Review sheet for the art: lays models out in rows under the game's real light and camera angle and saves a picture.
##   --sheet="b:rumah,kedai;c:pendekar:0:silat,nyonya;a:harimau;p:coconut_palm;m:all" --shot=out.png [--t=0.3] [--zoom=N]
## Rows are separated by ';'. Items:  b:<building>[@level][#variant]  (no level = every level)   c:<kind>[:variant[:anim[:time[:heading[:age[:mood[:seat[:outfit set[:whose face]]]]]]]]]
##   w:<street effect or shell>:<seconds>   (festival fireworks: burst0..3, rocket, crackers, cannon, fountain)
##   l:<variant>[:anim[:time[:heading]]]   (lion dance, shown at the same 3x scale as people)
##   h:<ModelsFest prop>:<kind>:<hand|shoulder|crown|neck>[:anim[:time]]   (prop carried by a villager)
##   f:<ModelsFest prop>[:scale]   f:decor:<festival>[:building behind it]
##   s:<kind>:<variant>:<anim>:<frames>[:age[:heading[:from[:to[:seat[:outfit set[:whose face[:room]]]]]]]]   film strip: one cycle (or part of it, 0..1) as a row of figures
##   g:<kind>:<look>:<way>:<size>[:anim[:time[:heading[:outfit set[:variant[:age]]]]]]   somebody with goods (Cargo): every good, in the arms, on the head, on a pole, on the shoulder
##   k:<anim>[:time[:x:z]]   the mamak cook at work in the stall, standing at x, z of its footprint
##   d:<decor id>[#variant[/mask]]   d:all:<group>   d:scene:garden   d:scene:joins:<v>   d:scene:paths:<v>   (decoration catalogue, see ModelsDecor)
##   n:<name or group>[:heading]   (animals, plants, rocks, things on the beach: NatureBoard.GROUPS)
##   t:<one of the small goods and yard pieces of Props: basket, sack, jar, crate, cart... (see _thing)>   t:<look>@<way>: a load of Cargo by itself
##   t:<find>@find: something of Finds as it lies there   t:<building>@stock: the pile beside it   t:<item>@held: a tool or a thing people hold (anims_*.gd)   t:<0..4>@home: a house's water jar
##   a:<animal>[:speed[:time[:heading]]]   p:<Props function taking (MB, rng)>   m:all (material swatches)   x:prims (mesh-builder primitives)   x:surfaces[:23+24] (the sample board of the surface kinds)
## --parts also prints the triangles of every child node (body, limbs, head...). --pack=0.5 stands people closer together; --rows=3.6 sets how far apart the rows are, whatever --pack says.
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

## One of the small goods and yard pieces of Props, standing by itself.
static func _thing(b: MB, id: String) -> void:
	match id:
		"spice": Props.spice(b, 0, 0, 0, MB.C("d8902c"))
		"basket": Props.basket(b, 0, 0, 0, MB.C("e0602c"))
		"empty": Props.basket(b, 0, 0, 0)
		"clothesline": Props.clothesline(b, -0.35, 0.35, 0.35, -0.35)
		"pelita": Props.pelita(b, 0, 0)
		"banner": Props.banner(b, 0, 0, 0.9, MB.C("b02a34"))
		"drying_rack": Props.drying_rack(b, 0, 0, PI * 0.25)
		"cart": Props.cart(b, 0, 0, PI * 0.25)
		"birdcage": Props.birdcage(b, 0, 0.3, 0)
		"sampan": Props.sampan(b)
		_: Callable(Props, id).call(b, 0.0, 0.0, 0.0)

## A person who has been doing something for a while (so that cloth and gaze have settled), three times life size.
static func _acted(kind: String, variant: int, anim: String, time: float, age: int, mood: String, seat: String, garb := "", who := "") -> Node3D:
	var n := Chars.make(kind, variant, age, garb, who)
	Chars.set_seed(n, 0)
	Chars.set_mood(n, mood)
	Chars.set_seat(n, seat)
	var k := maxi(0, int((minf(time, 1.0) if Chars.anim_info(anim).get("loop", true) else time) * 30.0))   # (one that is played once is played from its beginning)
	for q in range(k, -1, -1):
		Chars.pose(n, anim, time - q / 30.0)
	n.scale *= 3.0
	return n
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
	elif name == "shrines":   # the shrine, drum, altars and memorial of the five communities among houses
		size = Vector2i(10, 4)
		tiles = {Vector2i(0, 1): ["datuk_kong", 0], Vector2i(2, 1): ["beduk", 0], Vector2i(4, 1): ["kuil_kecil", 0], Vector2i(6, 1): ["sininggazanak", 0], Vector2i(8, 1): ["pandong", 0]}
	elif name.begins_with("yard"):   # yard:<level>: the small piece of each community beside a house of every shape
		size = Vector2i(12, 3)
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
	if name.begins_with("yard"):
		for k in 5:
			var house := MeshInstance3D.new()
			house.mesh = Models.mesh("rumah", maxi(1, int(name.get_slice(":", 1))), k % 3)
			house.position = Vector3(k * 2.5, 0, 0)
			root.add_child(house)
			var piece := MeshInstance3D.new()
			piece.mesh = Models.mesh(ModelsShrine.YARDS.keys()[k])
			piece.position = house.position + Vector3(ModelsShrine.YARD_AT[k % 3].x, 0, ModelsShrine.YARD_AT[k % 3].y)
			root.add_child(piece)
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
	var room := 1.2   # the ground a person is given; --pack=0.5 stands them close, for many poses on one sheet
	var deep := -1.0  # --rows=3.6 sets the rows that far apart whatever --pack says (an upright phone: close columns, clear rows)
	var close := -1.0   # --close=0.1 (with --rows) sets things that far apart and frames them tightly: for small goods
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pack="):
			room = float(a.substr(7))
		elif a.begins_with("--close="):
			close = float(a.substr(8))
		elif a.begins_with("--rows="):
			deep = float(a.substr(7))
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
					var burn := it.count("!")   # b:menara@2! has it on fire, b:menara@2!! in the long rain
					it = it.replace("!", "")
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
						if burn > 0:
							var fire := HouseFire.new(mi.mesh)
							fire.heat = 1.0
							fire._age = 60.0
							fire.rain = burn - 1.0
							mi.add_child(fire)
						items.append([mi, w, d, "%s@%d#%d" % [id, lv, vr]])
				"c":
					var p := it.split(":")
					var n := _acted(p[0], int(p[1]) if p.size() > 1 else 0, p[2] if p.size() > 2 else "idle", float(p[3]) if p.size() > 3 else 0.35, int(p[5]) if p.size() > 5 else 1, p[6] if p.size() > 6 else "", p[7] if p.size() > 7 else "", p[8] if p.size() > 8 else "", p[9] if p.size() > 9 else "")
					n.rotation.y = PI * (float(p[4]) if p.size() > 4 else 0.25)   # heading in half turns; 0.25 faces the camera
					items.append([n, room, room, "c:" + it, "centre"])
				"s":
					var p := it.split(":")
					var an := p[2] if p.size() > 2 else "walk"
					var cnt := int(p[3]) if p.size() > 3 else 8
					var a0 := float(p[6]) if p.size() > 6 else 0.0
					var a1 := float(p[7]) if p.size() > 7 else 1.0
					var ln: float = Chars.anim_info(an).get("len", 2.0)
					for k in cnt:
						var tt := ln * lerpf(a0, a1, float(k) / cnt)
						var n := _acted(p[0], int(p[1]) if p.size() > 1 else 0, an, tt, int(p[4]) if p.size() > 4 else 1, "", p[8] if p.size() > 8 else "", p[9] if p.size() > 9 else "", p[10] if p.size() > 10 else "")
						n.rotation.y = PI * (float(p[5]) if p.size() > 5 else 0.25)
						items.append([n, float(p[11]) if p.size() > 11 else 0.45, 0.45, "s:%s:%.2fs" % [it, tt], "centre"])   # ([11]: room for a frame whose work piece is large)
				"g":   # g:<kind>:<look>:<way>:<size>[:anim[:time[:heading]]]   goods carried (Cargo)
					var p := it.split(":")
					var pk := Cargo.pack(p[1], maxi(0, Cargo.WAYS.find(p[2])), int(p[3]) if p.size() > 3 else 1)
					var n := Chars.make(p[0], int(p[8]) if p.size() > 8 else 0, int(p[9]) if p.size() > 9 else 1, p[7] if p.size() > 7 else "")
					Chars.set_seed(n, 0)
					Chars.set_item(n, Cargo.slot(pk), Cargo.item(pk))
					var an := Cargo.anim(p[4] if p.size() > 4 else "idle", pk)
					var tt := float(p[5]) if p.size() > 5 else 0.35
					for q in range(maxi(0, int(minf(tt, 1.0) * 30.0)), -1, -1):
						Chars.pose(n, an, tt - q / 30.0)
					n.scale *= 3.0
					n.rotation.y = PI * (float(p[6]) if p.size() > 6 else 0.25)
					items.append([n, minf(room, 0.75), minf(room, 0.75), "g:" + it, "centre"])
				"k":   # the mamak cook at work in the stall
					var mi := MeshInstance3D.new()
					mi.mesh = Models.mesh("warung", 1, 0)
					var n := _acted("india", 0, it.get_slice(":", 0), float(it.get_slice(":", 1)) if it.contains(":") else 2.3, 1, "", "")
					n.scale = Vector3.ONE
					n.position = Vector3(float(it.get_slice(":", 2)), 0.06, float(it.get_slice(":", 3))) if it.get_slice_count(":") > 3 else Vector3(0.82, 0.06, 0.72)
					mi.add_child(n)
					items.append([mi, 2, 2, "k:" + it])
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
				"t":
					if it.contains("@"):   # t:padi@arms: a load by itself, as large as on a person of the sheet
						var gm := MeshInstance3D.new()
						var what := it.get_slice("@", 0)
						match it.get_slice("@", 1):
							"find":
								gm.mesh = FindArt._mesh(Finds.kind(what))
							"home":   # the water jar beside a house, so full (0..4), and what stands by it
								var jb := MB.new()
								AnimsHomeWater.jar(jb, int(what), 1 + int(what) % 2, int(what) == 3, int(what) == 1, Color(0.18, 0.38, 0.5) if what == "2" else Color(0.5, 0.29, 0.18))
								gm.mesh = jb.build()
								gm.scale /= 1.5
							"held":
								Anim.ready()
								gm.mesh = Anim.item(what)
							"stock":
								gm.mesh = SiteStock.mesh(what, {"balak": "kayu", "bangsal": "tarah", "pemburu": "venison", "jeti": "ikan", "zirah": "baju_kulit"}.get(what, "padi"), 5)
								gm.scale /= 3.0
							_:
								gm.mesh = Cargo.mesh(what, maxi(0, Cargo.WAYS.find(it.get_slice("@", 1))), 1)
						gm.scale *= 3.0
						gm.rotation.y = PI * 0.25
						items.append([gm, 0.6, 0.6, "t:" + it, "centre"])
						continue
					var b := MB.new()
					_thing(b, it)
					items.append([b.instance(), 0.3, 0.3, "t:" + it, "centre"])
				"e":   # e:<what>[:<doing>[:<seconds>[:<heading>]]]   the royal elephant and the litter (ReviewCourt)
					items.append(ReviewCourt.piece(it))
				# --- festival kit: begin ---
				"w":
					items.append([_fw_item(it), 1.6, 1.6, "w:" + it, "centre"])
				"l":
					var p := it.split(":")   # l:<variant>[:anim[:time[:heading]]]
					var li := LionDance.make(int(p[0]))
					if p.size() > 1:
						li.play(p[1])
					li._clock = 1.0
					li.advance(float(p[2]) if p.size() > 2 else 0.4)
					li.process_mode = Node.PROCESS_MODE_DISABLED
					li.scale *= 3.0
					li.rotation.y = PI * (float(p[3]) if p.size() > 3 else 0.12)
					items.append([li, 1.9, 1.9, "l:" + it, "centre"])
				"h":
					var p := it.split(":")   # h:<prop>:<kind>:<where>[:anim[:time]]
					var n := Chars.make(p[1], 0)
					Chars.pose(n, p[3] if p.size() > 3 else "idle", float(p[4]) if p.size() > 4 else 0.35)
					var pid := "fest_" + p[0]
					Anim.register_item(pid, ModelsFest.mesh.bind(p[0]), "r")
					Chars.set_item(n, {"hand": "r", "shoulder": "shoulder", "crown": "head", "neck": "head"}.get(p[2], "r"), pid)
					n.scale *= 3.0
					n.rotation.y = PI * 0.2
					items.append([n, 1.4, 1.4, "h:" + it, "centre"])
				"f":   # f:<prop>[:scale]   f:decor:<festival>[:building]
					var p := it.split(":")
					if p[0] == "decor":
						var bid := p[2] if p.size() > 2 else ""
						var dw := float(D.B[bid]["w"]) if D.B.has(bid) else 2.0
						var dd := float(D.B[bid]["d"]) if D.B.has(bid) else 2.0
						var dm := MeshInstance3D.new()
						dm.mesh = ModelsFest.decor_mesh(p[1], dw, dd)
						if bid != "":
							print("TRIS decor:%s %d" % [p[1], tris(dm.mesh)])
							var hm := MeshInstance3D.new()
							hm.mesh = Models.mesh(bid, 2, 0)
							dm.add_child(hm)
						items.append([dm, dw, dd, "f:" + it])
					else:
						var fm := MeshInstance3D.new()
						fm.mesh = ModelsFest.mesh(p[0])
						var fs := float(p[1]) if p.size() > 1 else 1.0
						fm.scale *= fs
						var ab := fm.mesh.get_aabb()
						print("SIZE %s %s from %s" % [p[0], ab.size.snappedf(0.01), ab.position.snappedf(0.01)])
						items.append([fm, maxf(0.4, ab.size.x * fs), maxf(0.4, ab.size.z * fs), "f:" + it, "centre"])
				# --- festival kit: end ---
				"d":   # d:<id>[#variant][/mask]   d:all:<group>   d:scene:<name>
					items.append_array(_decor(it))
				"n":   # an animal, a plant, a rock of the land, or a group of them (NatureBoard)
					items.append_array(NatureBoard.items(it))
				"m":
					items.append([_swatches(), 21.0, 1.0, "m:all", "line"])
				"x":
					if it.begins_with("surfaces"):   # the sample board of the surface kinds (Surfaces)
						var which := Array(it.get_slice(":", 1).split("+", false)).map(func(k: String) -> int: return int(k)) if it.contains(":") else []
						items.append([Surfaces.board(which), Surfaces.size(which.size() if not which.is_empty() else Surfaces.KINDS.size()).x, 1.2, "x:" + it, "line"])
					else:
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
			x += span + (0.6 if close <= -1.0 else close)
			depth = maxf(depth, span if mode != "line" else 2.0)
		max_w = maxf(max_w, x)
		row_off += deep if deep > 0.0 else depth * 0.8 + 2.6
	var g := MB.new()
	g.quad(120, 120, 0, -0.01, 0, Color(0.36, 0.55, 0.27))
	var gi := g.instance(false)
	root.add_child(gi)
	if spec.begins_with("x:surfaces"):   # framed closely: its things are small
		var n := spec.count("+") + 1 if spec.count(":") > 1 else Surfaces.KINDS.size()
		var sz := Surfaces.size(n)
		return [right * (sz.x * 0.5 - 0.08) + down * (sz.y * 0.5 - 0.72), maxf(sz.x / aspect, sz.y * 0.56 - 0.12) * 1.04]
	if close > -1.0 and deep > 0.0:
		return [right * ((max_w - close) * 0.5) + down * (row_off - deep) * 0.5, maxf(max_w / aspect, row_off * 0.62) * 1.04]
	var centre := right * (max_w * 0.5) + down * (row_off * 0.5 - 2.4)
	return [centre, maxf(max_w / aspect, row_off * 0.6 + 1.5) * 1.06]

# ---------- festival kit: begin ----------

## One firework frozen at a chosen moment: w:burst0:0.8, w:crackers:2.
static func _fw_item(it: String) -> Node3D:
	var fw := Fireworks.make()
	var id := it.get_slice(":", 0)
	var t := float(it.get_slice(":", 1)) if it.contains(":") else 0.8
	var pals := Fireworks.PAL.values()
	match id:
		"crackers": fw.crackers(Vector3.ZERO, 4.0)
		"cannon": fw.cannon(Vector3(0, 0.3, 0), Vector3(1, 0.5, 0))
		"fountain": fw.fountain(Vector3.ZERO, 5.0, Color(1.0, 0.75, 0.3))
		"rocket": fw.rocket(Vector3.ZERO, 4.0, pals[0])
		_: fw._burst(Vector3(0, 1.0, 0), pals[(int(id[5]) + 1) % pals.size()], int(id[5]), 0.0)
	for k in 60:
		fw.step(t / 60.0)
	fw.process_mode = Node.PROCESS_MODE_DISABLED
	return fw

## A running show over the real town (main scene flag --fw=<festival>).
static func fireworks(root: Node3D, fest: String, at: Vector3) -> void:
	var fw := Fireworks.make()
	root.add_child(fw)
	fw.show_at(at, 5.0, 60.0, Fireworks.PAL.get(fest, Fireworks.PAL["cny"]))
	for k in 90:   # start in full swing
		fw.step(0.1)
		if k % 45 == 40:
			fw.crackers(at + Vector3(0.6, 0, 1.0), 12.0)
			fw.fountain(at + Vector3(2.2, 0, 0.2), 12.0, Color(1.0, 0.75, 0.3))

# ---------- festival kit: end ----------
