class_name CardPics
extends RefCounted
## The large picture of every culture card, treasure and tale (CardView), made of the game's own things: the building, the
## animal, the dish, people at what they do. A picture is see-through around its subject, so that the card can put it on
## the colour of its page, and the page can show a thing not yet found as its shadow.
##
##   CardPics.scene(key)      the thing itself: a small stage, built in code (never kept)
##   CardPics.bake(thumbs)    the build draws each once (`-- --bake=thumbs`, after the thumbs) into baked/cards/<key>.pic
##
## Keys: a card's id ("satay"), "good:<id>" for a treasure (Story.GOODS), "tale:<id>" for what was seen (Threads.TALES).
## What the interface calls is in CardArt: this script knows the models and is read late (Later), that one is small.

const SIZE := 384
const FILL := 0.95
const DIR := "res://baked/cards/"

const LEAN := 0.33
const V3 := Vector3.ZERO
const CREAM := Color(0.96, 0.91, 0.78)
const RICE := Color(0.97, 0.95, 0.88)
const LEAFG := Color(0.24, 0.52, 0.2)
const WHITE := Color(0.95, 0.94, 0.91)
const TEAK := Color(0.45, 0.29, 0.17)
const BRASS := Color(0.9, 0.66, 0.24)
const RED := Color(0.78, 0.12, 0.08)

## The buildings are shown at the level at which they look most like themselves; the others at their second.
const LEVEL := {"istana": 4, "kelapa": 1, "jalan": 1, "pelita": 1, "taman": 1, "kubur": 1, "kandang": 2, "gerai_kain": 1}

## Every key there is, in the order of the book.
static func keys() -> PackedStringArray:
	var out := PackedStringArray()
	for grp: String in Cards.GROUPS:
		out.append_array(Cards.ids(grp))
	for id: String in CardArt.GOODS:
		out.append("good:" + id)
	for id: String in CardArt.TALES:
		out.append("tale:" + id)
	return out

# ---------- a small stage ----------

class Stage:
	var root := Node3D.new()
	var b := MB.new()          # what is modelled on the spot
	var turn := PI * 0.25      # the stage faces the one who looks at it
	var lean := 0.0            # leant back: people, animals and what stands upright are seen from lower down than the land is

	func put(mesh: Mesh, x := 0.0, y := 0.0, z := 0.0, ry := 0.0, s := 1.0) -> MeshInstance3D:
		var m := MeshInstance3D.new()
		m.mesh = mesh
		m.transform = Transform3D(Basis(Vector3.UP, ry).scaled(Vector3(s, s, s)), Vector3(x, y, z))
		root.add_child(m)
		return m

	## Somebody at something: `anim` at the moment `t`. o: age, garb, who, mood, l, r (what the hands hold), seat, y, s.
	func who(kind: String, v: int, anim: String, t: float, x := 0.0, z := 0.0, ry := 0.0, o := {}) -> Node3D:
		var c := Chars.make(kind, v, int(o.get("age", 1)), str(o.get("garb", "")), str(o.get("who", "")))
		Chars.set_seed(c, v)
		Chars.set_mood(c, str(o.get("mood", "happy")))
		if o.has("seat"):
			Chars.set_seat(c, o["seat"])
		for slot: String in ["l", "r"]:
			if o.has(slot):
				Chars.set_item(c, slot, o[slot])
		for q in range(12, -1, -1):
			Chars.pose_lod(c, anim, t - q / 30.0, 0)
		c.position = Vector3(x, float(o.get("y", 0.0)), z)
		c.rotation.y = ry
		root.add_child(c)
		return c

	func beast(kind: String, x := 0.0, z := 0.0, ry := 0.0, moving := 0.0, t := 0.0, s := 1.0) -> Node3D:
		var n := Chars.make_animal(kind)
		for q in range(12, -1, -1):
			Chars.pose_animal(n, moving, t - q / 30.0)
		n.position = Vector3(x, 0, z)
		n.rotation.y = ry
		n.scale = Vector3.ONE * s
		root.add_child(n)
		return n

	func add(n: Node3D, x := 0.0, y := 0.0, z := 0.0, ry := 0.0, s := 1.0) -> Node3D:
		n.position = Vector3(x, y, z)
		n.rotation.y = ry
		n.scale = Vector3.ONE * s
		root.add_child(n)
		return n

	func done() -> Node3D:
		if not b.is_empty():
			root.add_child(b.reset().instance(false))
		root.basis = Basis(Vector3(1, 0, -1).normalized(), -lean) * Basis(Vector3.UP, turn)
		return root

static func rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r

## The scene of a key; null if there is none.
static func scene(key: String) -> Node3D:
	MB.init_materials()
	var s := Stage.new()
	if key.begins_with("good:"):
		_good(s, key.substr(5))
	elif key.begins_with("tale:"):
		_tale(s, key.substr(5))
		s.lean = LEAN
	else:
		match Cards.group(key):
			"building": _building(s, key)
			"festival": _festival(s, key)
			"legend", "history": _story(s, key)
			"wildlife": _wild(s, key)
			"food": _food(s, key)
			"craft", "game": _craft(s, key)
			"people": _people(s, key)
		if Cards.group(key) != "food" and Cards.group(key) != "building" and s.lean == 0.0:
			s.lean = LEAN
	var n := s.done()
	if n.get_child_count() == 0:
		n.free()
		return null
	return n

# ---------- buildings ----------

static func _building(s: Stage, id: String) -> void:
	s.turn = 0.0
	if id == "jalan":   # a path is a row of stones, not one of them
		for k in 5:
			s.put(Models.mesh("jalan", 1), (k % 3) - 1.0 if k < 3 else 1.0, 0, 0.0 if k < 3 else k - 2.0)
		s.put(Models.mesh("pelita", 1), 0, 0, 1.0)
		s.put(Models.mesh("bunga", 1), -1, 0, 1.0)
		return
	var lvl := mini(int(LEVEL.get(id, 2)), D.max_lvl(id))
	s.put(Models.mesh(id, lvl))
	if id == "kedai_tuak":
		s.add(TavernSign.make(lvl))
	elif id == "kandang":
		s.beast("kerbau", 1.75, 1.45, PI * 0.35, 0.0, 6.0)
	elif id == "sawah":
		for k in 169:
			var p := Vector2(0.27 + (k % 13) * 0.205, 0.27 + int(k / 13.0) * 0.205)
			if p.x < 1.9 or p.y > 1.1:
				Props.paddy_tuft(s.b.at(p.x, 0.04, p.y, k * 1.3, 0.9), rng(k))
		s.b.reset()

# ---------- festivals ----------

static func _festival(s: Stage, id: String) -> void:
	match id:
		"raya":
			s.put(ModelsFest.mesh("feast_raya"), 0, 0, 0.1)
			s.who("petani", 0, "ry_sembah", 1.2, -0.17, -0.55, PI * 0.5, {"seat": "", "garb": "", "r": "none", "l": "none"})
			s.who("petani_f", 1, "salam_receive", 1.2, 0.2, -0.55, -PI * 0.5, {"age": 2, "r": "none", "l": "none"})
			for q: float in [-0.62, 0.62]:
				ModelsFest._stake_lamp(s.b, q, -0.35, 0.32)
		"cny":
			var l := LionDance.make(0)
			l.play("dance")
			for k in 30:
				l.advance(1.0 / 30.0)
			s.add(l, 0.12, 0, 0.15, 0.35, 1.35)
			s.who("cina", 1, "drum_lion", 0.4, -0.42, -0.2, 0.4)
			for q: float in [-0.62, 0.62]:
				ModelsFest._pole(s.b, q, -0.35, 1.1, 0.018)
				ModelsFest._lantern(s.b, q, 1.08, -0.35, 1.9)
		"qingming":
			s.put(ModelsStage.mesh("grave:0"), 0, 0, -0.35, 0, 1.0)
			s.put(ModelsFest.mesh("offer_qingming"), 0, 0, 0.28)
			s.who("cina", 0, "incense", 1.0, -0.5, 0.42, PI * 0.72, {"mood": "calm"})
			s.who("cina_f", 0, "joss_pray", 1.0, 0.52, 0.42, -PI * 0.72, {"mood": "calm"})
		"thaipusam":
			s.who("india", 1, "kavadi_walk", 0.5, 0, 0.1, 0.0, {"mood": "calm"})
			s.who("india_f", 0, "tm_pot", 0.6, -0.55, -0.2, 0.15, {"mood": "calm", "r": "tm_milk_pot"})
			s.who("india_f", 2, "clap", 0.4, 0.55, -0.2, -0.2, {"mood": "happy"})
		"theemithi":
			s.put(ModelsTemple.mesh("pit"), 0, 0, 0)
			var r := rng(7)
			for k in 170:
				s.b.sph(r.randf_range(0.018, 0.034), r.randf_range(-0.27, 0.27), 0.03, r.randf_range(-0.85, 0.85), Color(1.0, 0.45, 0.08).lerp(Color(0.55, 0.08, 0.03), r.randf()), MB.COL, Vector3(1.2, 0.6, 1), 6, 4)
			s.who("india", 0, "firewalk", 0.5, 0, 0.25, 0.0, {"mood": "calm", "y": 0.03})
		"deepavali":
			ModelsFest.kolam_at(s.b, 0, 0.004, 0.35, 0.55)
			for k in 9:
				var a := TAU * k / 9.0
				ModelsFest._diya(s.b, cos(a) * 0.62, 0.0, 0.35 + sin(a) * 0.62, 1.3)
			ModelsFest._brass_lamp(s.b, 0, 0.0, 0.35, 0.42)
			s.who("india_f", 1, "sparkler", 0.6, -0.42, -0.42, 0.35)
			s.who("india", 0, "sparkler", 1.0, 0.42, -0.42, -0.35, {"age": 0})
		"kaamatan_fest":
			ModelsFest._sheaf(s.b, -0.42, 0, -0.32, 1.5)
			ModelsFest._sheaf(s.b, 0.42, 0, -0.32, 1.5)
			s.who("kadazan", 0, "sumazau", 9.0, -0.27, 0.0, 0.1)
			s.who("kadazan_f", 0, "sumazau", 9.0, 0.27, 0.0, -0.1)
		"gawai_fest":
			s.put(ModelsFest.mesh("feast_gawai"), 0, 0, 0.35)
			s.who("iban", 0, "ngajat", 1.1, -0.32, -0.35, 0.2)
			s.who("iban_f", 0, "ngajat_pua", 1.1, 0.36, -0.35, -0.2)
		"open_house":
			s.put(ModelsStage.mesh("long_feast"), 0, 0, 0)
			var folk := [["petani_f", 0], ["cina", 0], ["india_f", 0], ["kadazan", 0], ["iban_f", 0]]
			for k in 5:
				s.who(folk[k][0], folk[k][1], "eat", 0.4 + k * 0.5, -0.72 + k * 0.36, -0.42, 0.0, {"seat": "floor"})
		"wedding":
			s.put(ModelsFest.mesh("pelamin"))
			s.who("petani", 1, "sit_bench", 0.5, -0.17, -0.06, 0.0, {"garb": "melayu_m_fine", "y": 0.12})
			s.who("petani_f", 0, "sit_bench", 0.5, 0.17, -0.06, 0.0, {"garb": "melayu_f_fine", "y": 0.12})
		"national":
			s.put(ModelsStage.decor_mesh("founding", 2.0, 0.4), -1.0, 0, -0.5)
			var five := [["petani", 0], ["cina_f", 0], ["india", 0], ["kadazan_f", 0], ["iban", 0]]
			for k in 5:
				s.who(five[k][0], five[k][1], "cheer" if k % 2 == 0 else "wave", 0.35 + k * 0.4, -0.8 + k * 0.4, 0.1 + 0.12 * (k % 2), 0.0, {"mood": "cheer", "r": "none", "l": "none"})

# ---------- legends and history ----------

static func _water(b: MB, w: float, d: float, y := 0.0, c := Color(0.2, 0.5, 0.56)) -> void:
	b.box(w, 0.05, d, 0, y - 0.05, 0, c, MB.GLAZE)
	for k in 7:
		b.box(w * (0.12 + 0.05 * (k % 3)), 0.004, 0.014, w * (0.36 * sin(k * 2.3)), y + 0.0, d * (-0.42 + k * 0.14), c.lightened(0.35), MB.GLAZE)

static func _story(s: Stage, id: String) -> void:
	var b := s.b
	match id:
		"kancil":
			Crowns.grow(b.at(-0.35, 0, -0.45, 0, 0.62), Crowns.Form.DOME, 2.6, 0.5, 0.0, rng(4))
			b.reset()
			_water(b.at(0.42, 0, 0.12), 0.7, 0.9)
			b.reset()
			s.put(SmallArt.mesh("mousedeer"), -0.18, 0.0, 0.22, PI * 0.5, 2.6)
			_white(s)
			_hound(b, 0.45, 0.06, 0.14)
		"hang_tuah":
			s.who("laksamana", 0, "idle", 0.8, 0, 0, 0.0, {"mood": "calm"})
			_keris(b, Vector3(0.42, 0.34, 0.05), 0.62)
		"ledang":
			for k in 5:   # the mountain, blue with distance
				var h: float = [0.55, 0.8, 1.25, 0.9, 0.5][k]
				b.cyl(0.02, 0.36 + h * 0.16, h, -0.8 + k * 0.4, 0, -0.75 + 0.08 * (k % 2), Color(0.38, 0.55, 0.5).lerp(Color(0.5, 0.66, 0.72), k * 0.2), MB.CRAG, 9)
			_bridge(b, 0.3, Color(0.98, 0.76, 0.22), -0.3)
			_bridge(b, 0.02, Color(0.82, 0.86, 0.92), 0.12)
			s.who("nyonya", 1, "ry_stand", 1.0, 0.0, 0.62, 0.0, {"garb": "melayu_f_fine", "mood": "calm", "l": "none", "r": "none"})
		"badang":
			s.who("petani", 2, "cheer", 0.18, 0, 0, 0.0, {"mood": "happy", "l": "none", "r": "none", "garb": "melayu_m_plain"})
			Props.rock(b.at(0.0, 0.7, 0.0, 0, 1.0), rng(3), 0.27)
			b.reset()
		"mahsuri":
			s.who("petani_f", 0, "idle", 0.7, 0, 0, 0.0, {"garb": "melayu_f_plain", "mood": "calm", "l": "none", "r": "none"})
			for k in 26:   # white blossom about her
				var a := k * 2.4
				var r := 0.26 + 0.012 * k
				Props.bloom(b, Vector3(cos(a) * r, 0.02, sin(a) * r), Vector3.UP, 0.045, Color(1.0, 0.86, 0.4), WHITE, 5, 0.6, 0.3)
		"sang_kancil_buaya":
			_water(b, 1.9, 1.0)
			b.reset()
			for k in 4:
				_croc(b.at(-0.66 + k * 0.44, 0.0, 0.02 + 0.05 * (k % 2), 0.0, 1.0))
			b.reset()
			s.put(SmallArt.mesh("mousedeer"), 0.22, 0.17, 0.02, PI * 0.5, 2.2)
		"monsoon":
			s.turn = PI * 0.7
			s.put(Models.mesh("junk", 1))
			_gusts(b)
		"zheng_he":
			s.turn = PI * 0.7
			s.put(Models.mesh("junk", 1))
			s.who("ming", 0, "guide_tell", 1.0, -0.95, 0.75, -PI * 0.45, {"mood": "calm", "l": "none", "r": "none"}).scale *= 1.5
		"tin_money":
			s.put(ModelsFest.mesh("tin_croc"), -0.2, 0, 0.14, 0.4, 1.3)
			s.put(ModelsFest.mesh("tin_tortoise"), 0.2, 0, 0.14, -0.5, 1.1)
			s.put(ModelsFest.mesh("tin_elephant"), -0.16, 0, -0.18, -0.5, 1.2)
			s.put(ModelsFest.mesh("tin_rooster"), 0.2, 0, -0.2, -0.6, 1.2)
		"languages":
			var folk := [["nakhoda", 0], ["cina", 1], ["india", 2], ["petani", 1]]
			for k in 4:
				s.who(folk[k][0], folk[k][1], "talk" if k % 2 == 0 else "laugh", 0.6 + k * 0.7, [-0.42, 0.42, -0.2, 0.22][k], [0.12, 0.12, -0.36, -0.36][k], [0.6, -0.6, 0.3, -0.3][k], {"mood": "talk" if k % 2 == 0 else "laugh", "l": "none", "r": "none"})
		"shahbandar":
			s.who("nakhoda", 0, "guide_tell", 0.8, -0.28, 0, 0.35, {"mood": "talk"})
			s.who("ming", 1, "idle", 0.8, 0.3, 0, -0.35, {"mood": "happy", "l": "none", "r": "none"})
			s.put(ModelsTale.mesh("chest"), 0.0, 0, -0.35, 0, 1.5)
		"orang_laut":
			_water(b, 1.7, 0.95, 0.06)
			b.reset()
			s.put(ModelsMoving.sampan(""), 0.0, 0.02, 0.0, PI * 0.5)
			s.who("nelayan", 1, "pole_boat", 0.6, 0.35, 0.0, -PI * 0.5, {"y": 0.12})
			s.who("nelayan", 2, "sit_floor", 0.5, -0.25, 0.02, 0.2, {"age": 0, "y": 0.1, "l": "none", "r": "none"})
		"undang":
			s.who("bentara", 1, "ry_herald", 0.8, 0, -0.12, 0.0, {"mood": "talk"})
			_book(b.at(0.0, 0.0, 0.34, 0, 1.0))
			b.reset()
		"gotong_royong":
			s.put(Models.mesh("rumah", 1), -0.62, 0.36, -0.62, 0, 0.62)
			for k in 6:
				var q := -0.62 + (k % 3) * 0.6
				s.who(["petani", "cina", "india", "iban", "kadazan", "petani"][k], k % 3, "walk", 0.2 + 0.13 * k, q, 0.42 if k < 3 else -0.5, PI * 0.5, {"l": "none", "r": "none", "mood": "happy"})
			for q: float in [0.36, -0.44]:
				b.cyl(0.028, 0.028, 1.9, -0.95, 0.42, q, Color(0.74, 0.68, 0.36), MB.BAMBOO, 7, Vector3(0, 0, -PI * 0.5))

## The mouse-deer of the founding is white.
static func _white(s: Stage) -> void:
	var m := s.root.get_child(s.root.get_child_count() - 1) as MeshInstance3D
	var am := ArrayMesh.new()
	for k in m.mesh.get_surface_count():
		var arr := m.mesh.surface_get_arrays(k)
		var c: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		for i in c.size():
			var g := c[i].get_luminance()
			if g > 0.12:
				c[i] = Color(0.99, 0.97, 0.93).darkened(0.22 * (1.0 - clampf(g * 2.2, 0.0, 1.0)))
		arr[Mesh.ARRAY_COLOR] = c
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		am.surface_set_material(k, m.mesh.surface_get_material(k))
	m.mesh = am

## A brown hunting dog tumbling into the water, legs up.
static func _hound(b: MB, x: float, y: float, z: float) -> void:
	var c := Color(0.55, 0.36, 0.2)
	b.at(x, y, z, 0.5, 1.0)
	b.sph(0.085, 0, 0.09, 0, c, MB.FUR, Vector3(1.6, 0.9, 0.9), 10, 6)
	b.sph(0.062, -0.17, 0.17, 0, c, MB.FUR, Vector3(1.05, 1, 1), 9, 6)
	b.sph(0.034, -0.235, 0.155, 0, c.lightened(0.25), MB.FUR, Vector3(1.3, 0.9, 0.9), 7, 5)
	b.sph(0.013, -0.275, 0.165, 0, Color(0.1, 0.07, 0.06), MB.GLAZE, V3 + Vector3.ONE, 5, 4)
	for q: float in [-1.0, 1.0]:
		b.sph(0.012, -0.21, 0.195, q * 0.036, Color(0.08, 0.06, 0.05), MB.GLAZE, Vector3.ONE, 5, 4)
		b.sph(0.03, -0.14, 0.2, q * 0.058, c.darkened(0.25), MB.FUR, Vector3(0.8, 1.3, 0.4), 6, 4)
		b.tube(PackedVector3Array([Vector3(-0.08, 0.12, q * 0.04), Vector3(-0.12, 0.22, q * 0.07)]), 0.02, c, MB.FUR, 6, 0.014)
		b.tube(PackedVector3Array([Vector3(0.1, 0.12, q * 0.04), Vector3(0.14, 0.22, q * 0.07)]), 0.02, c, MB.FUR, 6, 0.014)
	b.tube(PackedVector3Array([Vector3(0.13, 0.1, 0), Vector3(0.2, 0.15, 0), Vector3(0.23, 0.22, 0)]), 0.014, c, MB.FUR, 5, 0.006)
	b.reset()
	for k in 9:   # the splash
		var a := TAU * k / 9.0
		b.tube(PackedVector3Array([Vector3(x + cos(a) * 0.17, 0.0, z + sin(a) * 0.15), Vector3(x + cos(a) * 0.25, 0.12 + 0.05 * (k % 2), z + sin(a) * 0.22)]), 0.018, Color(0.82, 0.94, 0.96), MB.GLAZE, 5, 0.004)

## A crocodile lying in the water, its back out of it, looking along +z. 0.9 long.
static func _croc(b: MB) -> void:
	var c := Color(0.36, 0.47, 0.22)
	b.sph(0.12, 0, 0.05, -0.05, c, MB.SCALE, Vector3(1.0, 0.75, 2.4), 10, 7)
	b.sph(0.085, 0, 0.055, 0.27, c, MB.SCALE, Vector3(1.0, 0.7, 1.1), 9, 6)
	b.box(0.11, 0.045, 0.24, 0, 0.03, 0.42, c.lightened(0.06), MB.SCALE)
	b.sph(0.03, 0, 0.075, 0.53, c.lightened(0.12), MB.SCALE, Vector3(1.4, 0.6, 1), 7, 4)
	b.tube(PackedVector3Array([Vector3(0, 0.05, -0.3), Vector3(0.05, 0.04, -0.45), Vector3(-0.02, 0.03, -0.58)]), 0.065, c, MB.SCALE, 7, 0.01)
	for q: float in [-1.0, 1.0]:
		b.sph(0.03, q * 0.05, 0.115, 0.27, c.lightened(0.1), MB.SCALE, Vector3.ONE, 7, 5)
		b.sph(0.016, q * 0.055, 0.125, 0.292, Color(0.98, 0.85, 0.3), MB.GLAZE, Vector3.ONE, 6, 4)
		b.sph(0.008, q * 0.057, 0.127, 0.306, Color(0.06, 0.05, 0.05), MB.GLAZE, Vector3.ONE, 5, 3)
		for k in 4:
			b.cyl(0.0, 0.008, 0.018, q * 0.05, 0.02, 0.34 + k * 0.05, WHITE, MB.COL, 4, Vector3(PI, 0, 0))
	for k in 7:
		for q: float in [-1.0, 1.0]:
			b.cyl(0.0, 0.02, 0.035, q * 0.03, 0.125 - 0.004 * (k - 3) * (k - 3), 0.14 - k * 0.07, c.darkened(0.2), MB.SCALE, 4)

static func _bridge(b: MB, y: float, c: Color, z: float) -> void:
	var pts := PackedVector3Array()
	for k in 11:
		var u := k / 10.0
		pts.append(Vector3(lerpf(-0.95, 0.95, u), y + sin(u * PI) * 0.3, z))
	for k in 10:
		var m := (pts[k] + pts[k + 1]) * 0.5
		var a := atan2(pts[k + 1].y - pts[k].y, pts[k + 1].x - pts[k].x)
		b.box(0.2, 0.03, 0.22, m.x, m.y - 0.015, m.z, c, MB.GOLD, Vector3(0, 0, a))
	for q: float in [-0.1, 0.1]:
		var rail := PackedVector3Array()
		for k in 11:
			rail.append(pts[k] + Vector3(0, 0.13, q))
			b.cyl(0.009, 0.011, 0.13, pts[k].x, pts[k].y, z + q, c, MB.GOLD, 5)
		b.tube(rail, 0.012, c.lightened(0.1), MB.GOLD, 5)

## A keris standing on its point, its blade a little snake.
static func _keris(b: MB, at: Vector3, h: float) -> void:
	var old := b.base
	b.base = Transform3D(Basis(Vector3.UP, 0.0).rotated(Vector3(0, 0, 1), -0.35).scaled(Vector3.ONE * h), at)
	var steel := Color(0.93, 0.94, 0.97)
	var n := 24
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for k in n + 1:
		var u := float(k) / n
		var x := sin(u * TAU * 2.5) * 0.034 * (1.0 - u * 0.45)
		var w := lerpf(0.036, 0.003, pow(u, 1.2)) + 0.075 * pow(maxf(0.0, 1.0 - u * 9.0), 1.4)
		left.append(Vector2(x - w, 0.1 + u * 0.95))
		right.append(Vector2(x + w, 0.1 + u * 0.95))
	right.reverse()
	left.append_array(right)
	b.extrude(left, 0.014, 0, 0, 0, steel, MB.GOLD)
	b.torus(0.03, 0.014, 0, 0.09, 0, BRASS, MB.GOLD, 12, 6)
	b.tube(PackedVector3Array([Vector3(0, 0.08, 0), Vector3(0.0, 0.0, 0), Vector3(0.03, -0.08, 0), Vector3(0.09, -0.15, 0), Vector3(0.13, -0.17, 0)]), 0.03, Color(0.42, 0.24, 0.12), MB.POLISH, 8, 0.04)
	b.base = old

## The two winds, drawn as curls in the air.
static func _gusts(b: MB) -> void:
	for k in 4:
		var y := 0.75 + 0.42 * k
		var z := -1.75 + 0.3 * (k % 2)
		var pts := PackedVector3Array()
		for i in 14:
			var u := i / 13.0
			if u < 0.6:
				pts.append(Vector3(-0.9, y + sin(u * 9.0) * 0.04, z + u * 1.6))
			else:
				var a := (u - 0.6) / 0.4 * PI * 1.4 - PI * 0.5
				pts.append(Vector3(-0.9, y + 0.12 + sin(a) * 0.12, z + 0.96 + cos(a) * 0.12))
		b.tube(pts, 0.022, Color(0.86, 0.94, 0.97), MB.GLAZE, 6, 0.008)

## An open book on its stand.
static func _book(b: MB) -> void:
	for q: float in [-1.0, 1.0]:
		b.box(0.3, 0.02, 0.36, q * 0.145, 0.2, 0, Color(0.5, 0.16, 0.12), MB.LEATHER, Vector3(0.35, 0, q * 0.16))
		b.box(0.27, 0.03, 0.33, q * 0.14, 0.22, 0, Color(0.97, 0.92, 0.78), MB.COL, Vector3(0.35, 0, q * 0.16))
	b.box(0.05, 0.22, 0.05, -0.1, 0, 0, TEAK, MB.POLISH, Vector3(0, 0, 0.35))
	b.box(0.05, 0.22, 0.05, 0.1, 0, 0, TEAK, MB.POLISH, Vector3(0, 0, -0.35))

# ---------- animals and plants ----------

static func _wild(s: Stage, id: String) -> void:
	var b := s.b
	match id:
		"harimau":
			s.turn = PI * 0.6
			s.beast("harimau", 0, 0, 0, 0.0, 2.0)
		"rusa":
			s.turn = PI * 0.62
			s.beast("rusa", 0, 0, 0, 0.0, 6.0)
			Props.fern(b.at(0.1, 0, 0.32, 0, 0.6), rng(2))
			b.reset()
		"kerbau":
			s.turn = PI * 0.6
			s.beast("kerbau", 0, 0, 0, 0.0, 6.0)
		"enggang":
			b.cyl(0.05, 0.065, 1.0, -0.5, 0.0, 0.0, Color(0.45, 0.33, 0.22), MB.BARK, 8, Vector3(0, 0, -PI * 0.5))
			Props.hornbill_perched(b.at(0.0, 0.04, 0.0, 0.55, 1.5))
			for k in 5:
				b.reset()
				b.frond(0.3, 0.1, 0.5, -0.38 + 0.02 * k, 0.05, 0.0, TAU * k / 5.0, 0.4, Color(0.24, 0.5, 0.2), Color(0.45, 0.7, 0.3), true)
			b.reset()
		"tapir":
			s.turn = PI * 0.62
			_tapir(b)
		"rafflesia":
			ModelsTrophyB._rafflesia(b, 60)
			for k in 5:
				b.frond(0.5, 0.2, 0.3, 0, 0.0, 0, TAU * k / 5.0 + 0.9, 0.05, Color(0.2, 0.42, 0.17), Color(0.36, 0.6, 0.25), true)
		"kelip":
			Props.mangrove(b, rng(6))
			var r := rng(9)
			for k in 70:
				var a := r.randf() * TAU
				var h := r.randf_range(0.42, 1.25)
				var q := r.randf_range(0.2, 0.62)
				b.sph(0.026, cos(a) * q, h, sin(a) * q, Color(1.0, 0.97, 0.3), MB.COL, Vector3.ONE, 5, 4)
		"penyu":
			s.turn = PI * 0.55
			b.sph(0.8, 0, -0.02, 0, Color(0.93, 0.83, 0.6), MB.EARTH, Vector3(1, 0.05, 0.72), 20, 6)
			s.put(SmallArt.mesh("turtle"), -0.1, 0.03, -0.02, 0.0, 5.0)
			for k in 7:
				b.sph(0.035, 0.42 + 0.06 * (k % 3), 0.045 + 0.03 * int(k == 6), 0.12 + 0.055 * int(k / 3.0), WHITE, MB.CLAY, Vector3.ONE, 8, 6)
		"bekantan":
			_branch(b)
			_ape(b, true)
		"orangutan":
			_branch(b)
			_ape(b, false)
		"durian_tree":
			Crowns.grow(b, Crowns.Form.GIANT, 3.4, 0.4, 0.26, rng(5))
			var r := rng(12)
			for k in 12:
				var a := r.randf() * TAU
				var q := r.randf_range(0.25, 0.62)
				ModelsDecor._durian(b, Vector3(cos(a) * q, r.randf_range(1.75, 2.35), sin(a) * q), 0.13, 12)
			for k in 3:
				ModelsDecor._durian(b, Vector3(0.45 - k * 0.42, 0.1, 0.5 + 0.1 * (k % 2)), 0.13, 12)

static func _branch(b: MB) -> void:
	b.tube(PackedVector3Array([Vector3(-0.75, -0.06, 0), Vector3(-0.2, 0.0, 0.02), Vector3(0.3, -0.01, 0), Vector3(0.8, 0.07, 0.04)]), 0.075, Color(0.5, 0.38, 0.25), MB.BARK, 9, 0.045)
	for q: Array in [[-0.6, 0.6], [0.62, 0.7], [0.74, 0.5]]:
		for k in 6:
			b.frond(0.3 * q[1] * 1.4, 0.12, 0.5, q[0], 0.03, 0.0, TAU * k / 6.0 + q[0], 0.35, Color(0.22, 0.47, 0.18), Color(0.48, 0.72, 0.3), true)

## The black and white one, looking along +z, nose down a little. 0.95 long.
static func _tapir(b: MB) -> void:
	var dark := Color(0.17, 0.16, 0.18)
	var pale := Color(0.94, 0.93, 0.9)
	b.sph(0.21, 0, 0.42, -0.06, pale, MB.FUR, Vector3(0.95, 0.95, 1.45), 14, 10)
	b.sph(0.185, 0, 0.42, 0.2, dark, MB.FUR, Vector3(0.95, 1.0, 1.1), 12, 8)
	b.sph(0.15, 0, 0.36, -0.29, dark, MB.FUR, Vector3(1.05, 1.0, 0.75), 10, 7)
	b.sph(0.125, 0, 0.5, 0.38, dark, MB.FUR, Vector3(0.9, 1.0, 1.25), 12, 8)
	b.tube(PackedVector3Array([Vector3(0, 0.47, 0.46), Vector3(0, 0.44, 0.56), Vector3(0, 0.37, 0.62), Vector3(0, 0.32, 0.625)]), 0.066, dark, MB.FUR, 9, 0.034)
	b.sph(0.03, 0, 0.318, 0.632, dark.lightened(0.22), MB.HIDE, Vector3(1.1, 0.6, 1), 7, 5)
	for q: float in [-1.0, 1.0]:
		b.sph(0.05, q * 0.09, 0.62, 0.32, dark, MB.FUR, Vector3(0.75, 1.1, 0.4), 8, 6)
		b.sph(0.03, q * 0.093, 0.665, 0.327, pale, MB.FUR, Vector3(0.75, 0.5, 0.45), 6, 4)
		b.sph(0.022, q * 0.098, 0.535, 0.46, Color(0.05, 0.04, 0.04), MB.GLAZE, Vector3.ONE, 8, 6)
		b.sph(0.007, q * 0.112, 0.545, 0.472, Color.WHITE, MB.COL, Vector3.ONE, 5, 3)
		for z: float in [0.22, -0.27]:
			b.tube(PackedVector3Array([Vector3(q * 0.1, 0.34, z), Vector3(q * 0.105, 0.17, z + 0.01), Vector3(q * 0.105, 0.02, z + 0.01)]), 0.068, dark, MB.FUR, 9, 0.048)
			b.sph(0.055, q * 0.105, 0.02, z + 0.03, dark.lightened(0.14), MB.HIDE, Vector3(1, 0.5, 1.15), 8, 4)
	b.reset()

## A long-armed one sitting on the branch: the orang-utan (red, a fringe of hair), or the monkey with the great nose.
static func _ape(b: MB, nose: bool) -> void:
	var fur := Color(0.8, 0.47, 0.22) if nose else Color(0.72, 0.3, 0.09)
	var skin := Color(0.95, 0.68, 0.52) if nose else Color(0.42, 0.29, 0.24)
	var limb := Color(0.72, 0.69, 0.66) if nose else fur
	b.sph(0.2, 0, 0.24, 0, fur, MB.FUR, Vector3(1.0, 1.08, 0.88), 14, 10)
	if nose:   # the pale belly, and the long tail
		b.sph(0.175, 0, 0.215, 0.05, Color(0.95, 0.82, 0.62), MB.FUR, Vector3(1.0, 1.0, 0.84), 12, 9)
		b.tube(PackedVector3Array([Vector3(-0.06, 0.1, -0.14), Vector3(-0.16, -0.1, -0.13), Vector3(-0.17, -0.4, -0.1), Vector3(-0.13, -0.6, -0.08)]), 0.026, Color(0.86, 0.83, 0.79), MB.FUR, 7, 0.02)
	b.sph(0.155, 0, 0.55, 0.02, fur, MB.FUR, Vector3(1.0, 1.02, 0.95), 14, 10)
	b.sph(0.12, 0, 0.535, 0.075, skin, MB.HIDE if not nose else MB.SKIN, Vector3(1.0, 0.98, 0.72), 12, 9)
	if nose:
		b.sph(0.056, 0, 0.5, 0.18, Color(0.98, 0.6, 0.47), MB.SKIN, Vector3(0.75, 1.3, 0.85), 10, 8)
		b.sph(0.05, 0, 0.452, 0.19, Color(0.98, 0.56, 0.44), MB.SKIN, Vector3(0.85, 1.0, 0.85), 9, 7)
	else:
		b.sph(0.075, 0, 0.485, 0.12, skin.lightened(0.18), MB.HIDE, Vector3(1.1, 0.78, 0.75), 10, 7)
		for q: float in [-1.0, 1.0]:   # the broad cheeks, the nostrils
			b.sph(0.07, q * 0.125, 0.53, 0.06, skin.lightened(0.05), MB.HIDE, Vector3(0.65, 1.35, 0.5), 9, 7)
			b.sph(0.008, q * 0.016, 0.52, 0.178, Color(0.12, 0.08, 0.07), MB.COL, Vector3.ONE, 5, 3)
		b.box(0.075, 0.006, 0.006, 0, 0.462, 0.172, Color(0.16, 0.1, 0.09), MB.COL)
		for k in 9:   # wisps on the crown
			var a := (k - 4) * 0.32
			b.tube(PackedVector3Array([Vector3(sin(a) * 0.1, 0.67, 0.02), Vector3(sin(a) * 0.17, 0.75 - absf(a) * 0.05, 0.0)]), 0.022, fur.lightened(0.05), MB.FUR, 5, 0.004)
	for q: float in [-1.0, 1.0]:
		b.sph(0.02, q * 0.046, 0.575, 0.152, Color(0.07, 0.05, 0.05), MB.GLAZE, Vector3(1, 1.15, 0.8), 8, 6)
		b.sph(0.006, q * 0.052, 0.584, 0.17, Color.WHITE, MB.COL, Vector3.ONE, 5, 3)
		if q < 0.0:   # one arm up to a vine, the other on the knee
			b.tube(PackedVector3Array([Vector3(-0.15, 0.36, 0), Vector3(-0.3, 0.5, 0.02), Vector3(-0.33, 0.76, 0.02), Vector3(-0.3, 0.92, 0.02)]), 0.06, limb, MB.FUR, 9, 0.042)
			b.sph(0.05, -0.3, 0.95, 0.02, skin, MB.HIDE, Vector3.ONE, 8, 6)
		else:
			b.tube(PackedVector3Array([Vector3(0.15, 0.36, 0), Vector3(0.27, 0.25, 0.09), Vector3(0.2, 0.1, 0.22)]), 0.06, limb, MB.FUR, 9, 0.042)
			b.sph(0.048, 0.19, 0.08, 0.235, skin, MB.HIDE, Vector3.ONE, 8, 6)
		b.tube(PackedVector3Array([Vector3(q * 0.1, 0.12, 0.05), Vector3(q * 0.2, 0.12, 0.2), Vector3(q * 0.15, 0.0, 0.17), Vector3(q * 0.13, -0.05, 0.13)]), 0.066, limb, MB.FUR, 9, 0.042)
		b.sph(0.05, q * 0.13, -0.05, 0.13, skin, MB.HIDE, Vector3(1, 0.7, 1.3), 8, 5)
	b.tube(PackedVector3Array([Vector3(-0.33, 1.25, 0.03), Vector3(-0.29, 0.95, 0.03), Vector3(-0.33, 0.6, 0.05), Vector3(-0.38, 0.35, 0.05)]), 0.014, Color(0.35, 0.5, 0.22), MB.ROPE, 6)

# ---------- food ----------

static func _leafmat(b: MB, w := 1.1, d := 0.8, ry := 0.0) -> void:
	var old := b.base
	b.base = old * Transform3D(Basis(Vector3.UP, ry), V3)
	for q in 2:
		var s := -1.0 if q == 0 else 1.0
		var pts := PackedVector2Array()
		for k in 13:
			var u := k / 12.0
			pts.append(Vector2(lerpf(-w * 0.5, w * 0.5, u), s * d * 0.5 * pow(sin(clampf(u * 1.02 + 0.02, 0.0, 1.0) * PI), 0.45)))
		pts.append(Vector2(w * 0.5, 0))
		pts.append(Vector2(-w * 0.5, 0))
		b.extrude(pts, 0.012, 0, 0.006, 0, LEAFG.lightened(0.16 if q == 0 else 0.06), MB.PEEL, Vector3(-PI * 0.5, 0, 0))
	b.box(w * 0.98, 0.014, 0.022, 0, 0.006, 0, Color(0.7, 0.82, 0.42), MB.PEEL)
	for k in 9:
		for q: float in [-1.0, 1.0]:
			b.box(0.006, 0.004, d * 0.36, -w * 0.4 + k * w * 0.1, 0.0135, q * d * 0.2, Color(0.42, 0.66, 0.3), MB.COL, Vector3(0, q * 0.35, 0))
	b.base = old

static func _plate(b: MB, x: float, y: float, z: float, r: float, c := WHITE) -> void:
	b.lathe(PackedVector2Array([Vector2(r * 0.5, 0), Vector2(r * 0.62, r * 0.05), Vector2(r, r * 0.16), Vector2(r * 0.98, r * 0.2), Vector2(r * 0.6, r * 0.09), Vector2(0.001, r * 0.075)]), x, y, z, c, MB.GLAZE, 24)
	b.torus(r * 0.97, r * 0.014, x, y + r * 0.185, z, Color(0.2, 0.4, 0.68), MB.GLAZE, 28, 5)

static func _bowl(b: MB, x: float, y: float, z: float, r: float, c: Color, fill: Color, mat := MB.GLAZE, inside := MB.GLAZE) -> void:
	b.lathe(PackedVector2Array([Vector2(r * 0.42, 0), Vector2(r * 0.82, r * 0.28), Vector2(r, r * 0.68), Vector2(r * 0.94, r * 0.7), Vector2(r * 0.84, r * 0.56)]), x, y, z, c, mat, 18)
	b.cyl(r * 0.9, r * 0.84, r * 0.04, x, y + r * 0.56, z, fill, inside, 18)

## A heap of rice: many small grains over a mound.
static func _rice(b: MB, x: float, y: float, z: float, r: float, h := 0.6, c := RICE) -> void:
	b.sph(r, x, y, z, c, MB.EARTH, Vector3(1, h, 1), 14, 8, 0.06, 4)

static func _bamboo(b: MB, a: Vector3, c: Vector3, r: float, col := Color(0.5, 0.64, 0.26)) -> void:
	b.tube(PackedVector3Array([a, c]), r, col, MB.BAMBOO, 12)
	var d := (c - a).normalized()
	for k in 2:
		var p := a.lerp(c, 0.3 + 0.38 * k)
		b.tube(PackedVector3Array([p - d * r * 0.14, p + d * r * 0.14]), r * 1.1, col.darkened(0.15), MB.BAMBOO, 12)

static func _food(s: Stage, id: String) -> void:
	var b := s.b
	match id:
		"ketupat":
			_leafmat(b)
			for q: Array in [[-0.2, 0.1, 0.03], [0.17, 0.12, -0.05], [-0.02, -0.12, 0.05]]:
				ModelsFest._ketupat(b, q[0], 0.02, q[1], 2.9, Color(0.72, 0.8, 0.34) if q[0] < 0 else Color(0.84, 0.86, 0.42), false)
			ModelsFest._ketupat(b, 0.0, 0.16, 0.04, 2.9, Color(0.78, 0.84, 0.38), false)
		"lemang":
			_leafmat(b, 1.2, 0.85)
			for k in 3:
				_bamboo(b, Vector3(-0.45, 0.075, -0.2 + k * 0.15), Vector3(0.2, 0.075, -0.24 + k * 0.15), 0.066, Color(0.56, 0.62, 0.28).darkened(0.12 * (k % 2)))
				b.tube(PackedVector3Array([Vector3(0.2, 0.075, -0.24 + k * 0.15), Vector3(0.215, 0.075, -0.24 + k * 0.15)]), 0.054, CREAM, MB.COL, 12)
			for k in 5:
				b.cyl(0.062, 0.062, 0.045, -0.3 + k * 0.13, 0.05, 0.3, CREAM, MB.COL, 14, Vector3(PI * 0.5 - 0.5, 0.2, 0))
				b.torus(0.061, 0.007, -0.3 + k * 0.13, 0.066, 0.31, LEAFG, MB.PEEL, 14, 4, Vector3(PI * 0.5 - 0.5, 0.2, 0))
		"rendang":
			_plate(b, 0, 0, 0, 0.5)
			var r := rng(5)
			for k in 22:
				var a := r.randf() * TAU
				var q := sqrt(r.randf()) * 0.27
				b.sph(r.randf_range(0.06, 0.085), cos(a) * q, 0.09 + (0.3 - q) * 0.45 * r.randf(), sin(a) * q, Color(0.4, 0.19, 0.08).lerp(Color(0.6, 0.32, 0.13), r.randf()), MB.CRAG, Vector3(1.2, 0.75, 1), 8, 6, 0.3, k)
			for k in 5:
				b.box(0.1, 0.006, 0.012, -0.12 + k * 0.06, 0.25 - 0.012 * absf(k - 2), 0.02 * (k % 3), Color(0.35, 0.6, 0.22), MB.PEEL, Vector3(0.2, k * 1.3, 0.1))
			for k in 3:
				_chilli(b, Vector3(0.05 - k * 0.09, 0.24, 0.08), 0.5 + k, 0.14)
		"nasi_lemak":
			_leafmat(b, 1.25, 0.95)
			_rice(b, 0, 0.02, 0, 0.26, 0.72)
			for q: float in [-1.0, 1.0]:   # half an egg twice
				b.sph(0.09, 0.02 + q * 0.09, 0.075, 0.31, WHITE, MB.COL, Vector3(1.2, 0.7, 0.9), 12, 8)
				b.sph(0.046, 0.02 + q * 0.09, 0.115, 0.335, Color(1.0, 0.7, 0.16), MB.EARTH, Vector3(1, 0.7, 0.8), 10, 6)
			for k in 5:
				b.cyl(0.075, 0.075, 0.02, 0.32 + 0.02 * k, 0.03 + 0.014 * k, -0.18 + k * 0.075, Color(0.72, 0.86, 0.5), MB.PEEL, 16, Vector3(0.45, 0, 0))
				b.cyl(0.062, 0.062, 0.022, 0.32 + 0.02 * k, 0.031 + 0.014 * k, -0.18 + k * 0.075, Color(0.9, 0.96, 0.78), MB.PEEL, 16, Vector3(0.45, 0, 0))
			b.sph(0.12, -0.3, 0.04, 0.16, Color(0.7, 0.1, 0.05), MB.CRAG, Vector3(1.1, 0.55, 0.9), 10, 6, 0.2, 2)
			var r := rng(8)
			for k in 16:
				b.sph(0.022, -0.36 + r.randf() * 0.18, 0.035 + r.randf() * 0.03, -0.12 + r.randf() * 0.14, Color(0.72, 0.34, 0.18), MB.PEEL, Vector3(1.3, 0.9, 0.9), 6, 4)
			for k in 12:
				b.sph(0.045, -0.12 + r.randf() * 0.28, 0.035 + r.randf() * 0.03, -0.36 + r.randf() * 0.1, Color(0.78, 0.6, 0.36), MB.SCALE, Vector3(1.0, 0.25, 0.28), 6, 4)
		"satay":
			_plate(b, 0, 0, 0, 0.52)
			for k in 6:
				var z := -0.24 + k * 0.085
				var y := 0.1 + 0.035 * (k % 2)
				b.cyl(0.008, 0.008, 1.0, -0.62, y, z, Color(0.86, 0.74, 0.48), MB.BAMBOO, 6, Vector3(0, 0.05 * (k - 3), -PI * 0.5))
				for j in 5:
					b.sph(0.045, -0.06 + j * 0.078, y, z + 0.004 * (j % 2) - 0.004 * (k - 3) * j, Color(0.72, 0.38, 0.13).darkened(0.2 * ((j + k) % 3) * 0.6), MB.CRAG, Vector3(1.05, 0.85, 0.95), 8, 6, 0.15, k * 7 + j)
			_bowl(b, 0.42, 0.02, 0.42, 0.17, Color(0.72, 0.4, 0.24), Color(0.68, 0.36, 0.12), MB.CLAY)
			for k in 4:
				b.box(0.085, 0.085, 0.085, -0.34 + 0.1 * (k % 2), 0.05 + 0.085 * int(k / 3.0), 0.3 + 0.095 * int(k % 3 == 2), RICE, MB.COL, Vector3(0, 0.3 * k, 0))
		"roti_canai":
			_plate(b, -0.08, 0, 0, 0.55, Color(0.9, 0.86, 0.76))
			for k in 3:
				b.cyl(0.36 - k * 0.012, 0.37 - k * 0.01, 0.035, -0.08 + 0.02 * k, 0.085 + k * 0.037, 0.0 - 0.015 * k, Color(0.95, 0.76, 0.42).darkened(0.05 * (k % 2)), MB.EARTH, 26)
			var r := rng(3)
			for k in 26:   # where the griddle browned it
				var a := r.randf() * TAU
				var q := sqrt(r.randf()) * 0.3
				b.sph(0.045, -0.04 + cos(a) * q, 0.193, -0.03 + sin(a) * q, Color(0.7, 0.4, 0.14), MB.EARTH, Vector3(1.3, 0.14, 0.9), 7, 4)
			_bowl(b, 0.5, 0.0, 0.3, 0.2, WHITE, Color(0.93, 0.62, 0.14))
		"teh_tarik":
			var tea := Color(0.76, 0.46, 0.22)
			b.cyl(0.17, 0.14, 0.3, 0.0, 0.0, 0.0, tea, MB.GLAZE, 20)
			b.cyl(0.172, 0.172, 0.06, 0.0, 0.3, 0.0, Color(0.95, 0.85, 0.68), MB.COL, 20)
			for k in 14:
				var a := k * 2.4
				b.sph(0.04, cos(a) * 0.012 * k, 0.36, sin(a) * 0.012 * k, Color(0.98, 0.91, 0.78), MB.COL, Vector3(1, 0.7, 1), 7, 5)
			b.torus(0.1, 0.024, 0.2, 0.18, 0.0, tea.lightened(0.25), MB.GLAZE, 16, 7, Vector3(PI * 0.5, 0, 0))
			b.tube(PackedVector3Array([Vector3(-0.43, 1.02, 0), Vector3(-0.28, 1.0, 0), Vector3(-0.14, 0.86, 0), Vector3(-0.06, 0.62, 0), Vector3(-0.03, 0.34, 0)]), 0.034, tea.lightened(0.14), MB.GLAZE, 9, 0.026)
			b.cyl(0.15, 0.13, 0.3, -0.72, 1.06, 0.0, Color(0.74, 0.78, 0.82), MB.GOLD, 18, Vector3(0, 0, -PI * 0.5 - 0.25))
			b.torus(0.09, 0.02, -0.62, 1.25, 0.0, Color(0.7, 0.74, 0.78), MB.GOLD, 14, 6, Vector3(PI * 0.5, 0, 0))
		"cili":
			for k in 9:
				var a := TAU * k / 9.0
				_chilli(b, Vector3(cos(a) * 0.12, 0.04 + 0.05 * (k % 3), sin(a) * 0.12), a, 0.42, k % 4 == 3)
			_chilli(b, Vector3(0.0, 0.16, 0.02), 0.8, 0.46)
		"kuih":
			_plate(b, 0, 0, 0, 0.56, Color(0.86, 0.72, 0.42))
			for k in 6:   # layered cakes, blue rice cakes, green balls in coconut
				var a := TAU * k / 6.0
				var x := cos(a) * 0.33
				var z := sin(a) * 0.33
				match k % 3:
					0:
						for j in 5:
							b.box(0.17, 0.03, 0.13, x, 0.07 + j * 0.03, z, [Color(0.93, 0.35, 0.45), WHITE][j % 2], MB.PEEL, Vector3(0, a, 0))
					1:
						b.box(0.17, 0.1, 0.13, x, 0.07, z, WHITE, MB.EARTH, Vector3(0, a, 0))
						b.box(0.17, 0.05, 0.13, x, 0.165, z, Color(0.42, 0.7, 0.28), MB.PEEL, Vector3(0, a, 0))
						b.sph(0.03, x, 0.17, z + 0.066, Color(0.25, 0.35, 0.75), MB.EARTH, Vector3(1.5, 0.5, 0.3), 7, 4)
					2:
						b.box(0.16, 0.11, 0.14, x, 0.07, z, Color(0.3, 0.42, 0.82), MB.EARTH, Vector3(0, a, 0))
			for k in 4:
				var a := TAU * k / 4.0 + 0.4
				var p := Vector3(cos(a) * 0.1, 0.13, sin(a) * 0.1) if k < 3 else Vector3(0, 0.25, 0)
				b.sph(0.088, p.x, p.y, p.z, Color(0.4, 0.68, 0.26), MB.PEEL, Vector3.ONE, 12, 8)
				for j in 16:
					var u := j * 2.4
					var h := 1.0 - 2.0 * (j + 0.5) / 16.0
					var q := sqrt(1.0 - h * h)
					b.box(0.034, 0.008, 0.008, p.x + cos(u) * q * 0.09, p.y + h * 0.09, p.z + sin(u) * q * 0.09, WHITE, MB.COL, Vector3(u, u * 1.7, h))
		"hinava":
			_leafmat(b, 1.15, 0.9)
			_bowl(b, -0.05, 0.02, -0.02, 0.36, Color(0.52, 0.34, 0.2), Color(0.97, 0.87, 0.84), MB.WOOD, MB.COL)
			var r := rng(4)
			for k in 26:
				var a := r.randf() * TAU
				var q := sqrt(r.randf()) * 0.24
				b.box(0.13, 0.03, 0.055, -0.05 + cos(a) * q, 0.23 + (0.24 - q) * 0.3, -0.02 + sin(a) * q, Color(0.99, 0.8, 0.76).lerp(Color(0.98, 0.93, 0.9), r.randf()), MB.COL, Vector3(r.randf() * 0.5, r.randf() * TAU, 0.1))
			for k in 9:
				var a := r.randf() * TAU
				var q := r.randf() * 0.18
				_chilli(b, Vector3(-0.05 + cos(a) * q, 0.31, -0.02 + sin(a) * q), a, 0.06, k % 3 == 2) if k < 4 else b.torus(0.034, 0.008, -0.05 + cos(a) * q, 0.315, -0.02 + sin(a) * q, Color(0.72, 0.35, 0.6), MB.PEEL, 12, 4)
			for k in 3:   # limes
				b.sph(0.085, 0.4 - 0.05 * k, 0.09, 0.2 - k * 0.17, Color(0.46, 0.68, 0.2), MB.PEEL, Vector3.ONE, 12, 8)
			b.cyl(0.08, 0.08, 0.02, 0.27, 0.075, 0.34, Color(0.88, 0.95, 0.6), MB.PEEL, 16, Vector3(0.9, 0.0, 0))
			b.cyl(0.085, 0.07, 0.05, 0.27, 0.035, 0.32, Color(0.46, 0.68, 0.2), MB.PEEL, 16, Vector3(0.9, 0.0, 0))
		"pansoh":
			for q: float in [-0.5, 0.5]:   # two forked stakes and a bar over the fire
				b.cyl(0.025, 0.03, 0.62, q, 0, -0.1, TEAK, MB.BARK, 7)
			b.cyl(0.024, 0.024, 1.2, -0.6, 0.58, -0.1, TEAK, MB.BARK, 7, Vector3(0, 0, -PI * 0.5))
			for k in 4:
				_bamboo(b, Vector3(-0.33 + k * 0.22, 0.05, 0.22), Vector3(-0.33 + k * 0.22, 0.74, -0.16), 0.068, Color(0.44, 0.6, 0.24).darkened(0.1 * (k % 2)))
				for j in 4:
					b.frond(0.16, 0.08, 0.5, -0.33 + k * 0.22, 0.74, -0.16, TAU * j / 4.0 + k, 0.9, LEAFG, Color(0.5, 0.74, 0.3), true)
			for k in 5:
				b.cyl(0.035, 0.04, 0.5, -0.32 + k * 0.15, 0.03, 0.28 + 0.05 * (k % 2), Color(0.32, 0.22, 0.16), MB.BARK, 7, Vector3(0.0, 0.7 * (k - 2), -PI * 0.5))
			b.flame(0.0, 0.04, 0.2, 0.13, 0.32, 3, 0)
		"tuak_lihing":
			b.lathe(PackedVector2Array([Vector2(0.15, 0), Vector2(0.27, 0.2), Vector2(0.28, 0.42), Vector2(0.17, 0.6), Vector2(0.15, 0.68), Vector2(0.19, 0.72), Vector2(0.13, 0.7)]), -0.16, 0, -0.08, Color(0.5, 0.27, 0.13), MB.GLAZE, 22)
			b.torus(0.265, 0.014, -0.16, 0.45, -0.08, Color(0.85, 0.62, 0.28), MB.GLAZE, 24, 5)
			b.torus(0.255, 0.012, -0.16, 0.16, -0.08, Color(0.85, 0.62, 0.28), MB.GLAZE, 24, 5)
			b.cyl(0.16, 0.17, 0.08, -0.16, 0.7, -0.08, LEAFG, MB.PEEL, 14)
			b.torus(0.17, 0.014, -0.16, 0.71, -0.08, Color(0.8, 0.68, 0.42), MB.ROPE, 18, 5)
			for q: Array in [[0.26, 0.1, Color(0.97, 0.94, 0.84)], [0.12, 0.34, Color(0.96, 0.78, 0.3)]]:
				b.cyl(0.085, 0.08, 0.2, q[0], 0, q[1], Color(0.72, 0.66, 0.36), MB.BAMBOO, 14)
				b.cyl(0.07, 0.07, 0.006, q[0], 0.198, q[1], q[2], MB.COL, 14)
		"durian":
			ModelsDecor._durian(b, Vector3(-0.2, 0.25, -0.12), 0.27, 60)
			b.cyl(0.02, 0.028, 0.12, -0.2, 0.54, -0.12, TEAK, MB.BARK, 7)
			_open_durian(b.at(0.22, 0, 0.2, 0.25, 1.0))
			b.reset()
		"rempah":
			var heaps := [Color(0.95, 0.68, 0.1), Color(0.78, 0.2, 0.08), Color(0.2, 0.16, 0.14), Color(0.58, 0.34, 0.16)]
			for k in 4:
				var x := -0.24 + 0.48 * (k % 2)
				var z := -0.24 + 0.48 * int(k / 2.0)
				b.lathe(PackedVector2Array([Vector2(0.13, 0), Vector2(0.2, 0.1), Vector2(0.215, 0.16), Vector2(0.2, 0.15)]), x, 0, z, Color(0.8, 0.64, 0.38), MB.WEAVE, 18)
				b.cyl(0.0, 0.2, 0.17, x, 0.13, z, heaps[k], MB.EARTH, 18)
			for k in 6:   # cinnamon, star anise
				b.cyl(0.018, 0.018, 0.36, -0.17, 0.02 + 0.03 * int(k / 3.0), 0.5 + 0.038 * (k % 3), Color(0.62, 0.34, 0.16), MB.BARK, 8, Vector3(0, 0, -PI * 0.5))
			for q: Array in [[0.34, 0.52], [0.5, 0.42]]:
				for k in 8:
					var a := TAU * k / 8.0
					b.sph(0.03, q[0] + cos(a) * 0.045, 0.02, q[1] + sin(a) * 0.045, Color(0.45, 0.24, 0.12), MB.WOOD, Vector3(1.5, 0.5, 0.55), 6, 4) if k % 2 == 0 else b.sph(0.026, q[0] + cos(a) * 0.04, 0.02, q[1] + sin(a) * 0.04, Color(0.5, 0.27, 0.13), MB.WOOD, Vector3(1, 0.5, 1), 6, 4)

static func _chilli(b: MB, p: Vector3, ry: float, ln: float, green := false) -> void:
	var c := Color(0.86, 0.1, 0.05) if not green else Color(0.28, 0.58, 0.16)
	var old := b.base
	b.base = old * Transform3D(Basis(Vector3.UP, ry), p)
	b.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(ln * 0.3, ln * 0.03, 0), Vector3(ln * 0.65, 0, ln * 0.06), Vector3(ln, -ln * 0.05, ln * 0.17)]), ln * 0.105, c, MB.PEEL, 9, ln * 0.012)
	b.sph(ln * 0.11, 0, 0, 0, Color(0.25, 0.5, 0.15), MB.PEEL, Vector3(0.7, 1, 1), 8, 5)
	b.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(-ln * 0.12, ln * 0.05, 0), Vector3(-ln * 0.2, ln * 0.14, 0)]), ln * 0.028, Color(0.3, 0.52, 0.18), MB.PEEL, 5)
	b.base = old

static func _open_durian(b: MB) -> void:
	var husk := Color(0.6, 0.6, 0.24)
	b.sph(0.27, 0, 0.15, 0, husk.darkened(0.1), MB.PEEL, Vector3(1.2, 0.55, 0.85), 16, 8)
	for k in 26:
		var a := TAU * k / 26.0
		b.cyl(0.0, 0.03, 0.06, cos(a) * 0.31, 0.12 + 0.05 * (k % 2), sin(a) * 0.22, husk, MB.PEEL, 4, Vector3(sin(a) * 1.4, 0, -cos(a) * 1.4))
	b.sph(0.25, 0, 0.21, 0, Color(0.97, 0.94, 0.82), MB.PEEL, Vector3(1.16, 0.38, 0.8), 16, 7)
	for k in 5:
		b.sph(0.078, -0.16 + (k % 3) * 0.16 + (0.08 if k > 2 else 0.0), 0.29, 0.06 if k < 3 else -0.08, Color(1.0, 0.83, 0.36), MB.PEEL, Vector3(1.0, 0.75, 1.2), 11, 8)

# ---------- crafts and games ----------

static func _craft(s: Stage, id: String) -> void:
	var b := s.b
	match id:
		"keris":
			_keris(b, Vector3(-0.1, 0.35, 0), 1.0)
			b.at(0.35, 0.1, 0.0, 0, 1.0)
			b.base = b.base * Transform3D(Basis(Vector3(0, 0, 1), -0.12), V3)
			b.box(0.1, 0.95, 0.045, 0, 0.05, 0, Color(0.5, 0.29, 0.14), MB.POLISH)
			var boat := PackedVector2Array()   # the mouth of the sheath, a little boat with raised ends
			for k in 13:
				var u := k / 12.0
				boat.append(Vector2(lerpf(-0.2, 0.34, u), 0.15 + pow(absf(u * 2.0 - 1.0), 2.4) * 0.12))
			for k in 13:
				var u := 1.0 - k / 12.0
				boat.append(Vector2(lerpf(-0.17, 0.3, u), pow(absf(u * 2.0 - 1.0), 2.0) * 0.12))
			boat.reverse()
			b.extrude(boat, 0.07, 0, 0.95, 0, Color(0.62, 0.38, 0.18), MB.POLISH)
			b.box(0.11, 0.1, 0.05, 0, 0.0, 0, BRASS, MB.GOLD)
			b.box(0.108, 0.05, 0.05, 0, 0.55, 0, BRASS, MB.GOLD)
			b.reset()
		"batik":
			s.who("petani_f", 0, "batik", 1.0, -0.1, -0.1, 0.2, {"mood": "calm"})
		"songket":
			_cloth(b, Color(0.5, 0.05, 0.12), 1)
		"pua_kumbu":
			_cloth(b, Color(0.45, 0.14, 0.09), 2)
		"labu_sayong":
			var black := Color(0.13, 0.12, 0.12)
			b.lathe(PackedVector2Array([Vector2(0.14, 0), Vector2(0.29, 0.14), Vector2(0.31, 0.28), Vector2(0.2, 0.44), Vector2(0.09, 0.52), Vector2(0.13, 0.62), Vector2(0.14, 0.7), Vector2(0.07, 0.8), Vector2(0.055, 0.9), Vector2(0.075, 0.94)]), 0, 0, 0, black, MB.CLAY, 26)
			for k in 3:
				b.torus([0.3, 0.255, 0.31][k], 0.006, 0, [0.21, 0.38, 0.28][k], 0, Color(0.42, 0.4, 0.38), MB.CLAY, 28, 4)
			b.cyl(0.03, 0.05, 0.08, 0, 0.94, 0, black, MB.CLAY, 12)
			b.sph(0.03, 0, 1.03, 0, black, MB.CLAY, Vector3.ONE, 9, 6)
			b.cyl(0.09, 0.07, 0.15, 0.42, 0, 0.16, Color(0.7, 0.4, 0.26), MB.CLAY, 16)
			b.cyl(0.075, 0.075, 0.006, 0.42, 0.145, 0.16, Color(0.6, 0.82, 0.86), MB.GLAZE, 16)
		"wayang_kulit":
			s.put(ModelsFest.mesh("wayang"))
		"dondang_sayang":
			s.who("nyonya", 0, "sing", 0.8, -0.28, 0, 0.3, {"mood": "happy"})
			s.who("petani", 1, "sing", 1.6, 0.28, 0, -0.3, {"mood": "talk", "l": "none", "r": "none"})
			s.who("baba", 0, "rebana_sit", 0.7, 0.0, -0.45, 0.0, {"mood": "happy"})
		"kompang":
			for k in 3:
				s.who("petani", k, "kompang", 0.3 + 0.25 * k, -0.38 + k * 0.38, 0.0 if k != 1 else 0.14, 0.12 * (1 - k), {"garb": "melayu_m_good"})
		"gamelan_gong":
			s.put(Models.mesh("gong_besar", 1), -0.5, 0, -0.5)
		"kavadi":
			s.put(ModelsFest.mesh("kavadi"))
		"kolam":
			ModelsFest.kolam_at(b, 0, 0.004, 0, 0.5)
			s.who("india_f", 0, "kolam_draw", 1.0, -0.1, -0.62, 0.15, {"mood": "focus"})
		"silat":
			s.who("pendekar", 0, "silat", 0.7, -0.28, 0, 0.7, {"mood": "focus", "r": "none", "l": "none"})
			s.who("pendekar", 1, "silat", 2.1, 0.28, 0, -0.7, {"mood": "focus", "r": "none", "l": "none"})
		"sepak_raga":
			s.who("petani", 1, "sepak", 0.45, -0.32, 0.05, 0.8, {"l": "none", "r": "none"})
			s.who("cina", 2, "sepak_b", 0.9, 0.36, 0.05, -0.8, {"l": "none", "r": "none"})
			ModelsFest._raga(b, Vector3(0.02, 0.62, 0.25), 0.085)
		"congkak":
			s.put(ModelsFest.mesh("congkak"), 0, 0, 0, 0, 1.0)
			s.who("petani_f", 0, "congkak", 0.8, 0.0, -0.36, 0.0, {"mood": "focus", "l": "none", "r": "none"})
		"gasing":
			_top(b)
		"wau":
			s.put(ModelsFest.mesh("wau_fly"))
		"lion_dance":
			var l := LionDance.make(1)
			l.play("dance")
			for k in 45:
				l.advance(1.0 / 30.0)
			s.add(l, 0, 0, 0, 0.5)
		"sumazau":
			s.who("kadazan", 1, "sumazau", 10.0, -0.29, -0.05, 0.0)
			s.who("kadazan_f", 1, "sumazau", 10.0, 0.29, -0.05, 0.0)
		"ngajat":
			s.who("iban", 0, "ngajat", 1.5, 0, 0, 0.0, {"mood": "focus"})

static func _top(b: MB) -> void:
	b.cyl(0.05, 0.055, 0.34, 0, 0, 0, TEAK, MB.WOOD, 12)
	b.cyl(0.09, 0.09, 0.03, 0, 0.32, 0, BRASS, MB.GOLD, 16)
	b.at(0, 0.34, 0, 0, 1.0)
	b.base = b.base * Transform3D(Basis.from_euler(Vector3(0.12, 0, -0.1)), V3)
	b.lathe(PackedVector2Array([Vector2(0.006, 0), Vector2(0.05, 0.05), Vector2(0.4, 0.12), Vector2(0.44, 0.17), Vector2(0.4, 0.22), Vector2(0.15, 0.28), Vector2(0.06, 0.31), Vector2(0.055, 0.42), Vector2(0.075, 0.45), Vector2(0.001, 0.46)]), 0, 0, 0, Color(0.62, 0.22, 0.13), MB.POLISH, 30)
	b.torus(0.425, 0.04, 0, 0.17, 0, Color(0.62, 0.64, 0.68), MB.GOLD, 34, 8)
	b.torus(0.27, 0.01, 0, 0.255, 0, BRASS, MB.GOLD, 28, 5)
	b.reset()

## A length of fine cloth, hung over a bar in three folds. k: 1 gold thread on wine red, 2 the blanket of the Iban.
static func _cloth(b: MB, c: Color, k: int) -> void:
	for q: float in [-0.62, 0.62]:
		b.cyl(0.03, 0.04, 1.22, q, 0, 0, TEAK, MB.POLISH, 10)
	b.cyl(0.03, 0.03, 1.4, -0.7, 1.2, 0, TEAK, MB.POLISH, 10, Vector3(0, 0, -PI * 0.5))
	var n := 40
	var rows := 26
	for side in 2:
		for i in n:
			for j in rows:
				var u := (i + 0.5) / n
				var v := (j + 0.5) / rows
				var x := lerpf(-0.52, 0.52, u)
				var z := (0.045 + 0.018 * sin(u * 22.0) * v) * (1.0 if side == 0 else -1.0)
				var y := 1.2 - v * (1.02 if side == 0 else 0.8)
				if side == 1 and i % 40 != 0:
					continue
				b.box(1.04 / n + 0.002, 1.02 / rows + 0.002, 0.012, x, y - 0.51 / rows, z, _weave(c, k, i, j, n, rows), MB.SILK if k == 1 else MB.COTTON, V3, 0.0)

static func _weave(c: Color, k: int, i: int, j: int, n: int, rows: int) -> Color:
	var e := mini(i, n - 1 - i)
	if k == 1:
		var gold := Color(0.97, 0.78, 0.3)
		if j >= rows - 6:   # the border: a row of bamboo shoots
			var t := absi((i % 6) - 3)
			return gold if (j - (rows - 6)) >= 1 + t or j == rows - 6 else c
		if e < 3:
			return gold if e == 2 or (e < 2 and (j + e) % 3 == 0) else c.darkened(0.15)
		return gold if absi((i % 8) - 4) + absi((j % 8) - 4) in [0, 2] else c
	var pale := Color(0.93, 0.8, 0.58)
	if e < 5:
		return [Color(0.8, 0.25, 0.1), c.darkened(0.35), pale, c.darkened(0.35), Color(0.2, 0.12, 0.12)][e]
	var a := i % 10 if i % 20 < 10 else 9 - i % 10
	var d := absi(a - (j % 10 if j % 20 < 10 else 9 - j % 10))
	return pale if d == 0 or d == 4 else (c.darkened(0.45) if d in [2, 6] else c)

# ---------- people ----------

static func _people(s: Stage, id: String) -> void:
	match id:
		"melayu": _pair(s, "petani", "petani_f", 0, 0, "greet", {"garb": "melayu_m_good"}, {"garb": "melayu_f_good"})
		"cina": _pair(s, "cina", "cina_f", 0, 1, "cs_yi", {}, {})
		"baba_nyonya": _pair(s, "baba", "nyonya", 0, 0, "idle", {}, {})
		"india": _pair(s, "india", "india_f", 1, 1, "idle", {}, {})
		"chitty": _pair(s, "india", "nyonya", 2, 2, "idle", {}, {"l": "none", "r": "none"})
		"mamak":
			s.who("india", 0, "tarik", 0.8, 0, 0, 0.0, {"mood": "happy", "garb": ""})
		"kadazan": _pair(s, "kadazan", "kadazan_f", 0, 0, "idle", {}, {})
		"iban": _pair(s, "iban", "iban_f", 0, 0, "idle", {}, {})
		"bobohizan":
			s.who("bobohizan", 0, "magavau_lead", 1.0, 0, 0, 0.0, {"mood": "calm"})
		"lemambang":
			s.who("lemambang", 0, "chant", 1.0, 0, 0, 0.0, {"mood": "talk"})
		"pendekar":
			s.who("pendekar", 0, "silat", 1.2, 0, 0, 0.0, {"mood": "focus"})
		"nelayan":
			s.who("nelayan", 0, "fish", 1.0, 0, 0, 0.35, {"mood": "calm"})
		"petani":
			s.who("petani", 0, "plant", 0.6, -0.1, 0, 0.3, {"mood": "happy"})
			for k in 9:
				Props.paddy_tuft(s.b.at(-0.35 + 0.34 * (k % 3), 0, 0.22 + 0.2 * int(k / 3.0), k * 1.1, 0.6), rng(k))
			s.b.reset()

static func _pair(s: Stage, m: String, f: String, vm: int, vf: int, anim: String, om: Dictionary, of: Dictionary) -> void:
	var a := {"l": "none", "r": "none", "mood": "happy"}
	a.merge(om, true)
	var c := {"mood": "happy"}
	c.merge(of, true)
	s.who(m, vm, anim, 0.9, -0.21, 0, 0.18, a)
	s.who(f, vf, "idle", 0.9, 0.21, 0.02, -0.18, c)

# ---------- treasures and tales ----------

static func _good(s: Stage, id: String) -> void:
	var b := s.b
	match id:
		"porcelain":
			var blue := Color(0.14, 0.27, 0.68)
			b.lathe(PackedVector2Array([Vector2(0.12, 0), Vector2(0.24, 0.22), Vector2(0.27, 0.45), Vector2(0.17, 0.64), Vector2(0.09, 0.72), Vector2(0.09, 0.86), Vector2(0.15, 0.94)]), 0, 0, 0, WHITE, MB.GLAZE, 28)
			for q: Array in [[0.05, 0.16], [0.62, 0.187], [0.78, 0.095], [0.91, 0.13]]:
				b.torus(q[1], 0.009, 0, q[0], 0, blue, MB.GLAZE, 28, 5)
			for k in 7:
				var a := TAU * k / 7.0
				for j in 5:
					var t := TAU * j / 5.0
					var h := 0.38 + sin(t) * 0.055
					b.sph(0.03, cos(a + cos(t) * 0.2) * 0.258, h, sin(a + cos(t) * 0.2) * 0.258, blue.lightened(0.12 * (j % 2)), MB.GLAZE, Vector3(1, 1, 1), 7, 5)
				b.sph(0.024, cos(a) * 0.268, 0.38, sin(a) * 0.268, blue.lightened(0.45), MB.GLAZE, Vector3.ONE, 7, 5)
			_plate(b, 0.42, 0, 0.26, 0.2)
			b.torus(0.1, 0.008, 0.42, 0.024, 0.26, blue, MB.GLAZE, 22, 4)
		"silk":
			for k in 5:
				var c: Color = [Color(0.82, 0.16, 0.2), Color(0.98, 0.84, 0.66), Color(0.16, 0.52, 0.5), Color(0.55, 0.22, 0.5), Color(0.92, 0.5, 0.2)][k]
				b.cyl(0.1, 0.1, 0.82, -0.41, 0.1 + (0.17 if k > 2 else 0.0), (-0.21 + k * 0.21) if k < 3 else (-0.1 + (k - 3) * 0.21), c, MB.SILK, 20, Vector3(0, 0, -PI * 0.5))
				b.cyl(0.03, 0.03, 0.9, -0.45, 0.1 + (0.17 if k > 2 else 0.0), (-0.21 + k * 0.21) if k < 3 else (-0.1 + (k - 3) * 0.21), TEAK, MB.WOOD, 10, Vector3(0, 0, -PI * 0.5))
		"lacquer":
			for k in 3:
				var r := 0.36 - k * 0.055
				b.cyl(r, r, 0.17, 0, k * 0.18, 0, Color(0.6, 0.07, 0.05) if k % 2 == 0 else Color(0.12, 0.08, 0.08), MB.LACQUER, 28)
				b.torus(r, 0.012, 0, k * 0.18 + 0.165, 0, BRASS, MB.GOLD, 28, 5)
				for j in 9:
					var a := TAU * j / 9.0
					b.sph(0.024, cos(a) * r, k * 0.18 + 0.085, sin(a) * r, BRASS, MB.GOLD, Vector3(1, 1, 0.6), 7, 5)
			b.lathe(PackedVector2Array([Vector2(0.25, 0), Vector2(0.2, 0.07), Vector2(0.06, 0.1), Vector2(0.03, 0.14), Vector2(0.001, 0.17)]), 0, 0.54, 0, Color(0.6, 0.07, 0.05), MB.LACQUER, 26)
		"fan":
			for k in 17:
				var a := lerpf(-1.25, 1.25, k / 16.0)
				b.tube(PackedVector3Array([Vector3(0, 0, 0.004 * (k % 2)), Vector3(sin(a) * 0.86, cos(a) * 0.86, 0.004 * (k % 2))]), 0.012, Color(0.8, 0.64, 0.38), MB.BAMBOO, 5)
				if k < 16:
					var a2 := lerpf(-1.25, 1.25, (k + 1) / 16.0)
					var c := WHITE if k % 2 == 0 else Color(0.9, 0.88, 0.84)
					b.extrude(PackedVector2Array([Vector2(sin(a), cos(a)) * 0.34, Vector2(sin(a), cos(a)) * 0.88, Vector2(sin(a2), cos(a2)) * 0.88, Vector2(sin(a2), cos(a2)) * 0.34]), 0.01, 0, 0, 0.012, c, MB.COL)
			for q: Array in [[-0.32, 0.55, 0.075], [-0.12, 0.66, 0.055], [0.3, 0.6, 0.085], [0.12, 0.48, 0.05]]:
				Props.bloom(b, Vector3(q[0], q[1], 0.03), Vector3(0, 0, 1), q[2] * 1.3, Color(1.0, 0.85, 0.4), Color(0.88, 0.25, 0.35), 5, 0.6, 0.1)
			b.sph(0.03, 0, 0, 0.01, BRASS, MB.GOLD, Vector3.ONE, 8, 6)
		"cloth", "pelikat":
			var cols := [Color(0.72, 0.16, 0.12), Color(0.16, 0.28, 0.5), Color(0.85, 0.6, 0.25)] if id == "cloth" else [Color(0.2, 0.36, 0.55), Color(0.24, 0.46, 0.34), Color(0.52, 0.2, 0.24)]
			for k in 3:
				b.box(0.78 - 0.03 * k, 0.14, 0.54 - 0.02 * k, 0, k * 0.145, 0, cols[k], MB.CHECK if id == "pelikat" else MB.CLOTH, Vector3(0, 0.05 * (k - 1), 0))
				if id == "cloth":
					for j in 6:
						Props.bloom(b, Vector3(-0.3 + j * 0.12, k * 0.145 + 0.07, 0.275 - 0.01 * k), Vector3(0, 0, 1), 0.045, CREAM, Color(0.98, 0.86, 0.66), 6, 0.6, 0.1)
			if id == "cloth":
				for j in 15:
					Props.bloom(b, Vector3(-0.28 + (j % 5) * 0.14, 0.437, -0.16 + int(j / 5.0) * 0.16), Vector3.UP, 0.058, Color(0.7, 0.16, 0.12), CREAM, 6, 0.6, 0.1)
		"beads":
			for ring in 3:
				var n: int = [26, 20, 14][ring]
				for k in n:
					var a := TAU * k / n
					var r: float = [0.44, 0.32, 0.2][ring]
					b.sph(0.05 if k % 5 else 0.066, cos(a) * r, 0.05 + 0.012 * ring, sin(a) * r * 0.9, [Color(0.86, 0.28, 0.08), Color(0.95, 0.45, 0.14), Color(0.68, 0.16, 0.06)][(k + ring) % 3], MB.GLAZE, Vector3.ONE, 10, 8)
		"lamp":
			ModelsFest._brass_lamp(b, 0, 0, 0, 0.7, 5)
		"rosewater":
			b.lathe(PackedVector2Array([Vector2(0.1, 0), Vector2(0.06, 0.04), Vector2(0.17, 0.16), Vector2(0.17, 0.26), Vector2(0.05, 0.4), Vector2(0.03, 0.72), Vector2(0.05, 0.76), Vector2(0.001, 0.8)]), 0, 0, 0, Color(0.93, 0.62, 0.7), MB.GLAZE, 24)
			b.torus(0.168, 0.012, 0, 0.21, 0, BRASS, MB.GOLD, 24, 5)
			b.torus(0.045, 0.01, 0, 0.44, 0, BRASS, MB.GOLD, 16, 5)
			for q: Array in [[0.3, 0.1, 0.12], [-0.27, 0.16, 0.1], [0.08, 0.32, 0.09]]:
				for j in 3:
					Props.bloom(b, Vector3(q[0], 0.03 + 0.035 * j, q[1]), Vector3.UP, q[2] * (1.0 - 0.25 * j), Color(0.98, 0.55, 0.62), Color(0.85, 0.2, 0.34).lightened(0.12 * j), 6, 0.75, 0.5 + 0.3 * j)
		"incense":
			b.lathe(PackedVector2Array([Vector2(0.17, 0), Vector2(0.07, 0.06), Vector2(0.06, 0.14), Vector2(0.24, 0.26), Vector2(0.27, 0.4), Vector2(0.24, 0.39)]), 0, 0, 0, BRASS, MB.GOLD, 24)
			b.cyl(0.235, 0.23, 0.02, 0, 0.36, 0, Color(0.32, 0.27, 0.25), MB.EARTH, 20)
			for k in 7:
				b.sph(0.045, cos(k * 2.4) * 0.032 * k * 0.8, 0.39, sin(k * 2.4) * 0.032 * k * 0.8, Color(1.0, 0.42, 0.1), MB.COL, Vector3(1, 0.7, 1), 7, 5)
			for k in 12:
				b.sph(0.034, 0.32 + 0.05 * (k % 4), 0.03 + 0.04 * int(k > 7), 0.1 + 0.05 * int(k / 4.0), Color(0.97, 0.88, 0.62), MB.COL, Vector3(1.1, 0.8, 0.9), 7, 5)
			for q: float in [-0.05, 0.06]:
				var pts := PackedVector3Array()
				for k in 9:
					pts.append(Vector3(q + sin(k * 0.9 + q * 20.0) * 0.05, 0.44 + k * 0.075, 0.0))
				b.tube(pts, 0.024, Color(0.9, 0.9, 0.92), MB.COL, 7, 0.006)

static func _tale(s: Stage, id: String) -> void:
	match id:
		"durian":
			s.put(ModelsTale.mesh("durian_heap"), 0.1, 0, 0.3)
			s.who("petani", 1, "pick", 0.7, -0.45, -0.1, 0.6, {"l": "none", "r": "none"})
			s.who("petani_f", 1, "eat", 0.7, 0.35, -0.3, -0.3, {"seat": "floor", "l": "none"})
		"syukur":
			s.put(ModelsStage.mesh("long_feast"), 0, 0, 0)
			for k in 4:
				s.who(["petani", "petani_f", "cina", "india_f"][k], k % 3, "eat", 0.5 + k * 0.4, -0.55 + k * 0.36, -0.42, 0.0, {"seat": "floor"})
		"nakhoda", "pelaut":
			s.who("nakhoda", 0, "greet", 0.8, -0.24, 0, 0.3, {"mood": "happy", "l": "none", "r": "none"})
			s.who("petani", 0, "greet", 0.9, 0.26, 0, -0.3, {"mood": "happy", "l": "none", "r": "none", "garb": "melayu_m_good"})
			s.put(ModelsTale.mesh("chest"), 0.0, 0, 0.32, 0, 1.4)
		"wayang":
			s.put(ModelsFest.mesh("wayang"))
		"lakon":
			s.put(ModelsTale.mesh("kelir"))
		"lipur":
			s.put(ModelsTale.mesh("tikar:1.3:0.9"), 0, 0, 0.1)
			s.who("lipur", 0, "tale_tell", 1.0, 0, -0.15, 0.0, {"mood": "talk"})
			for k in 3:
				s.who(["petani", "cina_f", "india"][k], k, "tale_hear", 0.6 + k, -0.45 + k * 0.45, 0.4, PI, {"age": 0, "l": "none", "r": "none"})
		"silat":
			s.who("pendekar", 2, "silat", 0.9, -0.3, 0, 0.5, {"mood": "focus"})
			s.who("pendekar", 0, "silat", 1.7, 0.3, 0, -0.5, {"mood": "focus"})
		"wau":
			s.who("petani", 2, "kite", 0.8, -0.3, 0.1, 0.4, {"l": "none"})
			s.put(ModelsFest.mesh("wau_fly"), 0.45, 0.95, -0.3, -0.2, 0.8)
		_:
			s.who("petani", 0, "laugh", 0.6, -0.24, 0, 0.3, {"l": "none", "r": "none"})
			s.who("petani_f", 0, "laugh", 0.9, 0.24, 0, -0.3, {"l": "none", "r": "none"})

# ---------- drawing them (the build, or a game run from source) ----------

## [node, scale, offset]: turned to the one who looks and filling its square (as Thumbs._fit_node, by its real points).
static func fitted(node: Node3D) -> Array:
	var cam := Basis.looking_at(-CamRig.DIR.normalized(), Vector3.UP)
	var pts := PackedVector3Array()
	Thumbs._points(node, Transform3D(node.basis, V3), pts)
	var lo := Vector2(1e9, 1e9)
	var hi := Vector2(-1e9, -1e9)
	for p in pts:
		var q := Vector2(p.dot(cam.x), p.dot(cam.y))
		lo = lo.min(q)
		hi = hi.max(q)
	var hold := Node3D.new()   # (who places it sets the size of the outer one)
	hold.add_child(node)
	var mid := (lo + hi) * 0.5
	var s := FILL / maxf(maxf(hi.x - lo.x, hi.y - lo.y), 0.05)
	return ["", hold, s, -(cam.x * mid.x + cam.y * mid.y)]

## One picture (needs a screen). `px`: its side.
static func draw(th: Thumbs, key: String, px := SIZE) -> Image:
	var n := scene(key)
	if n == null:
		return null
	var vp := th._viewport(Vector2i(px, px), 1, 1, [fitted(n)])
	for c in vp.get_children():   # lit from the side of the one who looks: a picture in a book, not a corner of the land
		if c is DirectionalLight3D:
			(c as Node3D).rotation = Vector3(deg_to_rad(-46.0), deg_to_rad(8.0), 0)
	for k in 3:
		await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	vp.queue_free()
	return img

## All of them into baked/cards/. `only`: the keys that begin so (while working on one).
static func bake(th: Thumbs, only := "") -> bool:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var ok := true
	var n := 0
	var bytes := 0
	for key in keys():
		if only != "" and not key in only.split(","):
			continue
		var img: Image = await draw(th, key, SIZE * 2)   # drawn twice as large: its edges come out smooth
		if img == null or img.is_empty() or th._cell_empty(img, 0, 0, SIZE * 2):
			push_error("bake: the picture of the card %s came out empty" % key)
			ok = false
			continue
		img.resize(SIZE, SIZE, Image.INTERPOLATE_TRILINEAR)
		img.convert(Image.FORMAT_RGBA8)
		var buf := img.save_webp_to_buffer(true, 0.8)
		var f := FileAccess.open(CardArt.file(key), FileAccess.WRITE)
		f.store_buffer(buf)
		f.close()
		n += 1
		bytes += buf.size()
	print("BAKE cards: %d pictures of %d px, %d kB, ok=%s" % [n, SIZE, bytes / 1024, ok])
	return ok
