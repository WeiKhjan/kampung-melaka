class_name AnimsCore
extends RefCounted
## The everyday animations: getting about, resting, being with people, the basic work and fighting moves, and the
## mamak cook's flatbread and pulled tea. How to write more: see the guide at the top of anim.gd.

const J := Anim.J
const L := Anim.L
const R := Anim.R
const BOTH := Anim.BOTH
const ROOT := Anim.ROOT
const HEAD := Anim.HEAD
const HIPS := Anim.HIPS
const CHEST := Anim.CHEST

static func install() -> void:
	_items()
	# getting about: stride = ground covered by one cycle (two steps)
	Anim.register("walk", {"fn": _walk, "len": 0.62, "stride": 0.24, "rate_max": 3.0, "pace": 0.6, "items": {"r": "@own"}})
	Anim.register("stroll", {"fn": _stroll, "len": 1.05, "stride": 0.21, "rate_max": 1.6, "pace": 0.25, "items": {"r": "@own"}, "face": "calm"})
	Anim.register("run", {"fn": _run, "len": 0.42, "stride": 0.55, "rate_max": 3.3, "pace": 1.5, "items": {"r": "@own"}, "face": "focus"})
	Anim.register("carry", {"fn": _carry, "len": 0.7, "stride": 0.22, "rate_max": 3.0, "pace": 0.5, "items": {"both": "@load"}})
	Anim.register("carry_head", {"fn": _carry_head, "len": 0.74, "stride": 0.21, "rate_max": 3.0, "pace": 0.45, "items": {"head": "water_pot"}, "face": "calm"})
	Anim.register("carry_pole", {"fn": _carry_pole, "len": 0.66, "stride": 0.22, "rate_max": 3.0, "pace": 0.5, "items": {"shoulder": "pole_loads"}})
	Anim.register("child_skip", {"fn": _skip, "len": 0.8, "stride": 0.55, "rate_max": 2.4, "pace": 0.8, "face": "happy"})
	# resting
	Anim.register("idle", {"fn": _idle, "len": 4.6, "items": {"r": "@own"}, "variants": 12})
	Anim.register("wait", {"fn": _wait, "len": 6.0, "variants": 2})
	Anim.register("sit", {"fn": _sit, "len": 4.0, "seated": true, "face": "calm"})
	Anim.register("sit_floor", {"fn": _sit_floor, "len": 5.0, "seated": true, "face": "calm", "variants": 2, "items": {"r": "@stick"}})
	Anim.register("sit_bench", {"fn": _sit_bench, "len": 5.0, "seated": true, "face": "calm", "variants": 2, "items": {"r": "@stick"}})
	Anim.register("squat", {"fn": _squat, "len": 5.0, "seated": true})
	Anim.register("sleep", {"fn": _sleep, "len": 4.0, "lying": true, "face": "sleep", "items": {"prop": "mat"}, "blend": 0.5})
	Anim.register("lie_sick", {"fn": _lie_sick, "len": 6.0, "lying": true, "face": "sad", "items": {"prop": "mat", "prop2": "blanket"}, "blend": 0.5})
	Anim.register("swat", {"fn": _swat, "len": 10.0, "items": {"r": "palm_fan", "prop": "fly"}, "variants": 3})
	Anim.register("swat_sit", {"fn": _swat_sit, "len": 10.0, "items": {"r": "palm_fan", "prop": "fly"}, "seated": true, "variants": 3})
	# company
	Anim.register("talk", {"fn": _talk, "len": 2.4, "face": "happy", "variants": 6, "items": {"r": "@stick"}})
	Anim.register("listen", {"fn": _listen, "len": 3.2, "variants": 4, "items": {"r": "@stick"}})
	Anim.register("laugh", {"fn": _laugh, "len": 2.4, "face": "laugh", "variants": 2, "items": {"r": "@stick"}})
	Anim.register("wave", {"fn": _wave, "len": 1.6, "face": "cheer"})
	Anim.register("greet", {"fn": _greet, "len": 2.8, "face": "happy", "variants": 4})
	Anim.register("eat", {"fn": _eat, "len": 3.4, "seated": true, "items": {"prop": "@plate", "l": "@bowl", "r": "@sticks"}, "face": "happy"})
	Anim.register("drink", {"fn": _drink, "len": 4.2, "items": {"r": "cup"}})
	Anim.register("cheer", {"fn": _cheer, "len": 0.72, "face": "cheer", "items": {"r": "@own"}})
	Anim.register("clap", {"fn": _clap, "len": 0.9, "face": "happy"})
	Anim.register("point", {"fn": _point, "len": 3.0, "face": "talk"})
	Anim.register("look_up", {"fn": _look_up, "len": 5.0, "face": "surprise", "variants": 2})
	Anim.register("mourn", {"fn": _mourn, "len": 6.0, "face": "sad"})
	# work and fighting
	Anim.register("work", {"fn": _work, "len": 1.5, "items": {"r": "@tool"}, "face": "focus"})
	Anim.register("harvest", {"fn": _harvest, "len": 2.4, "items": {"r": "@sickle", "l": "padi_cut"}, "face": "focus"})
	Anim.register("fish", {"fn": _fish, "len": 7.0, "items": {"r": "@rod"}, "face": "calm"})
	Anim.register("angle", {"fn": _angle, "len": 7.0, "items": {"r": "rod_cast"}, "face": "calm"})
	Anim.register("shoot", {"fn": _shoot, "len": 1.3, "items": {"r": "@weapon"}, "face": "focus"})
	Anim.register("throw", {"fn": _throw, "len": 1.1, "items": {"r": "@weapon"}, "face": "focus"})
	Anim.register("silat", {"keys": SILAT, "fn": _silat, "items": {"r": "@weapon"}, "face": "focus"})
	Anim.register("attack", {"fn": _attack, "len": 0.625, "items": {"r": "@weapon"}, "face": "angry", "blend": 0.12})
	# the mamak stall
	Anim.register("roti", {"fn": _roti, "len": 9.0, "items": {"prop": "dough", "prop2": "roti_fold"}, "face": "focus"})
	Anim.register("tarik", {"fn": _tarik, "len": 4.8, "items": {"r": "jug", "l": "jug_l", "prop": "stream"}, "face": "happy"})

# ---------- things these animations use ----------

static func _items() -> void:
	for id: String in ["cane", "cane_branch", "cane_bamboo", "cane_fine", "cup", "jug", "palm_fan", "rice_sticks"]:
		Anim.register_item(id, _item.bind(id), "r")
	for id: String in ["jug_l", "padi_cut", "rice_bowl"]:
		Anim.register_item(id, _item.bind(id), "l")
	for id: String in ["water_pot", "head_basket"]:
		Anim.register_item(id, _item.bind(id), "head")
	Anim.register_item("pole_loads", _item.bind("pole_loads"), "shoulder")
	for id: String in ["mat", "blanket", "fly", "leaf_rice", "dough", "dough_disc", "roti_fold", "stream"]:
		Anim.register_item(id, _item.bind(id), "prop")

static func _item(id: String) -> ArrayMesh:
	var b := MB.new()
	var wood := Color(0.5, 0.33, 0.19)
	var cane := Color(0.82, 0.68, 0.4)
	var brass := Color(0.9, 0.66, 0.26)
	var dough := Color(0.99, 0.93, 0.78)
	match id:
		# walking sticks: the hand at the origin, the tip STICK below it
		"cane":   # ...with a crook
			b.tube(PackedVector3Array([Vector3(0, -STICK, 0), Vector3(0.003, -0.08, 0.002), Vector3(0, 0.0, 0), Vector3(0, 0.022, 0.006), Vector3(0, 0.026, 0.026)]), 0.0092, wood, MB.WOOD, 5)
		"cane_branch":   # ...a branch as it grew: crooked, with the stub of a twig and a knot for the palm
			var bark := Color(0.44, 0.34, 0.25)
			b.tube(PackedVector3Array([Vector3(0, -STICK, 0), Vector3(0.006, -0.112, 0.003), Vector3(-0.004, -0.058, -0.003), Vector3(0.003, -0.012, 0.001), Vector3(0, 0.022, 0.004)]), 0.0074, bark, MB.WOOD, 5, 0.0102)
			b.tube(PackedVector3Array([Vector3(-0.003, -0.05, -0.002), Vector3(-0.02, -0.03, -0.008)]), 0.0048, bark.darkened(0.1), MB.WOOD, 4, 0.003)
			b.sph(0.0125, 0, 0.03, 0.005, bark.lightened(0.08), MB.WOOD, Vector3(1.0, 0.85, 1.1), 7, 4)
		"cane_bamboo":   # ...a staff of bamboo, a hand's breadth taller than the grip
			var bam := Color(0.74, 0.69, 0.43)
			b.cyl(0.0086, 0.0098, STICK + 0.066, 0, -STICK, 0, bam, MB.BAMBOO, 6)
			for y: float in [-0.118, -0.066, -0.014, 0.038]:
				b.torus(0.0092, 0.0026, 0, y, 0, bam.darkened(0.3), MB.ROPE, 7, 3)
		"cane_fine":   # ...of dark carved wood, capped and shod with brass: the stick that goes with a fine set
			var dark := Color(0.3, 0.17, 0.11)
			b.cyl(0.0086, 0.0072, STICK + 0.004, 0, -STICK + 0.01, 0, dark, MB.BAMBOO, 6)
			for y: float in [-0.108, -0.084, -0.06]:   # (the carving: three raised bands)
				b.torus(0.0084, 0.0022, 0, y, 0, dark.lightened(0.16), MB.ROPE, 7, 3)
			b.cyl(0.008, 0.006, 0.022, 0, -STICK, 0, brass, MB.GOLD, 6)
			b.torus(0.0092, 0.0024, 0, -0.016, 0, brass, MB.GOLD, 7, 3)
			b.sph(0.0138, 0, 0.022, 0, brass, MB.GOLD, Vector3(1.0, 0.82, 1.0), 8, 5)
		"cup":    # clay cup with something hot
			b.lathe(PackedVector2Array([Vector2(0.002, -0.014), Vector2(0.017, -0.014), Vector2(0.025, 0.012), Vector2(0.026, 0.03), Vector2(0.022, 0.03), Vector2(0.02, 0.022), Vector2(0.002, 0.022)]), 0.012, 0, 0.018, Color(0.82, 0.5, 0.34), MB.WOOD, 8)
		"jug", "jug_l":   # brass pulling mug
			var s := 1.0 if id == "jug" else -1.0
			b.lathe(PackedVector2Array([Vector2(0.002, -0.026), Vector2(0.027, -0.026), Vector2(0.03, 0.0), Vector2(0.034, 0.034), Vector2(0.029, 0.034), Vector2(0.027, 0.018)]), s * 0.026, 0, 0.022, brass, MB.GOLD, 8)
			b.tube(PackedVector3Array([Vector3(s * 0.004, 0.024, 0.012), Vector3(-s * 0.012, 0.012, 0.004), Vector3(-s * 0.012, -0.012, 0.004), Vector3(s * 0.002, -0.02, 0.012)]), 0.005, brass, MB.GOLD, 4)
			b.cyl(0.029, 0.029, 0.002, s * 0.026, 0.02, 0.022, Color(0.86, 0.6, 0.38), MB.COL, 8)
		"palm_fan":   # round fan plaited from a palm leaf
			b.cyl(0.006, 0.0075, 0.13, 0, -0.045, 0, wood, MB.WOOD, 5)
			var out := PackedVector2Array()
			for k in 11:
				var a := lerpf(-2.35, 2.35, k / 10.0)
				out.append(Vector2(sin(a) * 0.058, 0.128 + cos(a) * 0.062))
			b.extrude(out, 0.006, 0, 0, 0, Color(0.88, 0.76, 0.44), MB.PANDAN)
			b.tube(PackedVector3Array([Vector3(0, 0.07, 0), Vector3(0, 0.185, 0)]), 0.0055, Color(0.74, 0.28, 0.18), MB.WOOD, 4)
		"fly":
			b.sph(0.0115, 0, 0, 0, Color(0.08, 0.08, 0.1), MB.COL, Vector3(0.85, 0.8, 1.3), 5, 4)
			for s: float in [-1.0, 1.0]:
				b.sph(0.0085, s * 0.011, 0.006, -0.005, Color(0.45, 0.48, 0.55), MB.COL, Vector3(1.0, 0.18, 0.55), 5, 3)
		"padi_cut":   # handful of cut stalks
			# Weighted tips droop past the stalks, with alternating kernels on each side.
			for k in 5:
				var x := (k - 2) * 0.021
				var y := 0.091 + 0.009 * sin(2.3 * k)
				var z := 0.041 + 0.009 * cos(2.3 * k)
				var tip := Vector3(x, y, z)
				var stem := PackedVector3Array([Vector3(-x * 0.32, -0.07, 0.0), Vector3(x * 0.16, 0, 0), Vector3(x * 0.65, y * 0.8, z * 0.22), tip, tip + Vector3(x * 0.23, -0.022, 0.024)])
				b.tube(stem, 0.004, Color(0.78, 0.69, 0.25), MB.BAMBOO, 5, 0.0015)
				for j in 4:
					var u := j / 3.0
					var at := tip + Vector3(x * 0.23 * u + (0.003 if j % 2 else -0.003), -0.022 * u * u, 0.024 * u)
					var hull := Color(0.98, 0.79, 0.28).darkened(0.05 * j)
					b.sph(0.006, at.x, at.y, at.z, hull, MB.COL, Vector3(0.9, 1.32, 1.13), 6, 4)
		"water_pot":   # tempayan on a cloth ring
			b.torus(0.045, 0.014, 0, 0.004, 0, Color(0.78, 0.26, 0.2), MB.CLOTH, 10, 4)
			b.lathe(PackedVector2Array([Vector2(0.03, 0.005), Vector2(0.075, 0.035), Vector2(0.085, 0.07), Vector2(0.06, 0.108), Vector2(0.034, 0.122), Vector2(0.036, 0.135), Vector2(0.048, 0.146), Vector2(0.038, 0.142)]), 0, 0, 0, Color(0.72, 0.38, 0.24), MB.CLAY, 12)
			b.lathe(PackedVector2Array([Vector2(0.0835, 0.056), Vector2(0.088, 0.064), Vector2(0.0835, 0.074)]), 0, 0, 0, Color(0.95, 0.84, 0.62), MB.CLAY, 12)
			Heft.ends(b, Color(0.78, 0.26, 0.2), MB.CLOTH)
		"head_basket":   # wide basket of fruit
			b.torus(0.045, 0.014, 0, 0.004, 0, Color(0.2, 0.45, 0.6), MB.CLOTH, 10, 4)
			b.lathe(PackedVector2Array([Vector2(0.06, 0.012), Vector2(0.115, 0.035), Vector2(0.13, 0.062), Vector2(0.12, 0.062)]), 0, 0, 0, cane, MB.WEAVE, 12)
			for k in 8:
				var a := TAU * k / 7.0
				var q := 0.075 if k < 7 else 0.0
				b.sph(0.036, cos(a) * q, 0.075 + (0.03 if k == 7 else 0.0), sin(a) * q, [Color(0.95, 0.74, 0.2), Color(0.85, 0.25, 0.18), Color(0.5, 0.68, 0.25)][k % 3], MB.PEEL, Vector3.ONE, 6, 4)
		"pole_loads":   # kandar: a springy pole along z with a load at each end
			b.tube(PackedVector3Array([Vector3(0, -0.046, -0.3), Vector3(0, -0.006, -0.14), Vector3.ZERO, Vector3(0, -0.006, 0.14), Vector3(0, -0.046, 0.3)]), 0.0105, cane.darkened(0.1), MB.WOOD, 5)
			for s: float in [-1.0, 1.0]:
				var z := s * 0.285
				for q in 3:
					var a := TAU * q / 3.0
					b.tube(PackedVector3Array([Vector3(0, -0.042, z), Vector3(cos(a) * 0.066, -0.193, z + sin(a) * 0.066)]), 0.003, wood, MB.WOOD, 3)
				b.lathe(PackedVector2Array([Vector2(0.04, -0.258), Vector2(0.074, -0.19), Vector2(0.066, -0.19)]), 0, 0, z, cane, MB.WEAVE, 9)
				for q in 4:
					var a := TAU * q / 3.0
					var rr := 0.032 if q < 3 else 0.0
					b.sph(0.031, cos(a) * rr, -0.186 + (0.026 if q == 3 else 0.0), z + sin(a) * rr, Color(0.42, 0.66, 0.26) if s > 0.0 else Color(0.93, 0.72, 0.24), MB.PEEL, Vector3.ONE, 6, 3)
		"mat":   # sleeping mat with a bolster, head towards -z
			b.box(0.34, 0.008, 0.72, 0, 0.0, -0.03, Color(0.86, 0.74, 0.46), MB.PANDAN)
			for s: float in [-1.0, 1.0]:
				b.box(0.02, 0.01, 0.72, s * 0.165, 0.0, -0.03, Color(0.72, 0.26, 0.2), MB.WOOD)
			b.tube(PackedVector3Array([Vector3(-0.12, 0.03, -0.27), Vector3(0.12, 0.03, -0.27)]), 0.034, Color(0.95, 0.9, 0.8), MB.CLOTH, 8)
		"blanket":   # batik cloth over a sleeper lying on the back
			var i0 := b.solid.v.size()
			for iz in 7:
				for ix in 9:
					var u := ix / 8.0 * 2.0 - 1.0
					var w := iz / 6.0
					var hh := lerpf(0.214, 0.165, smoothstep(0.3, 1.0, w)) * pow(maxf(0.0, cos(u * PI * 0.5)), 0.42) + 0.012
					Chars.Loft._vert(b, Vector3(u * 0.16, hh, 0.005 + w * 0.29), Vector3(u, 1.0, 0.15).normalized(), Color(0.3, 0.42, 0.62) if iz > 0 else Color(0.93, 0.88, 0.76), Vector2(u * 0.16, w * 0.3), MB.CLOTH, 0.15)
			for iz in 6:
				for ix in 8:
					var j := i0 + iz * 9 + ix
					Chars.Loft._tri(b, j, j + 10, j + 1)
					Chars.Loft._tri(b, j, j + 9, j + 10)
		"rice_bowl":
			var white := MB.C("fff4db")
			var blue := MB.C("325694")
			b.lathe(PackedVector2Array([Vector2(0.018, 0), Vector2(0.018, 0.008), Vector2(0.037, 0.02), Vector2(0.047, 0.042), Vector2(0.044, 0.043), Vector2(0.039, 0.032)]), 0, 0, 0, white, MB.GLAZE, 12)
			b.torus(0.046, 0.003, 0, 0.041, 0, blue, MB.GLAZE, 12, 4)
			b.torus(0.032, 0.003, 0, 0.017, 0, blue, MB.GLAZE, 12, 4)
			b.sph(0.043, 0, 0.038, 0, white, MB.COL, Vector3(1, 0.48, 1), 9, 4)
			b.sph(0.011, 0.015, 0.056, 0, MB.C("628545"), MB.COL, Vector3(1.5, 0.6, 1), 6, 3)
		"rice_sticks":
			for side: float in [-1, 1]:
				b.tube(PackedVector3Array([Vector3(-0.061, side * 0.009, side * 0.005), Vector3(0.08, side * 0.002, side * 0.001)]), 0.0045, wood, MB.WOOD, 5, 0.003)
			b.sph(0.009, 0.08, 0, 0, MB.C("fff3d6"), MB.COL, Vector3.ONE, 6, 3)
		"leaf_rice":   # banana leaf with rice, curry and greens
			b.box(0.17, 0.005, 0.12, 0, 0.0, 0, Color(0.3, 0.6, 0.28), MB.PANDAN)
			b.box(0.17, 0.0065, 0.008, 0, 0.0, 0, Color(0.5, 0.74, 0.36))
			b.sph(0.034, -0.02, 0.006, 0.0, Color(1.0, 0.98, 0.92), MB.COL, Vector3(1.1, 0.6, 1), 8, 4)
			b.sph(0.02, 0.038, 0.005, 0.018, Color(0.88, 0.45, 0.12), MB.COL, Vector3(1.2, 0.45, 1), 7, 4)
			b.sph(0.018, 0.04, 0.005, -0.024, Color(0.36, 0.62, 0.2), MB.COL, Vector3(1.1, 0.6, 1), 6, 4)
		"dough":   # ball of dough, resting on y = 0
			b.sph(0.036, 0, 0.026, 0, dough, MB.COL, Vector3(1, 0.75, 1), 9, 6)
		"dough_disc":   # sheet of dough, unit radius 0.1, slightly wavy so that its spin shows
			var n := 16
			for side: float in [1.0, -1.0]:
				var i0 := b.solid.v.size()
				Chars.Loft._vert(b, Vector3(0, 0.004 * side, 0), Vector3(0, side, 0), dough, Vector2.ZERO, MB.COL, 0.12)
				for ring in 2:
					for k in n:
						var a := TAU * k / n
						var rr: float = (0.062 if ring == 0 else 0.1) * (1.0 + 0.07 * sin(a * 3.0) * ring)
						var y := 0.007 * sin(a * 4.0) * (ring * 0.7 + 0.3) + 0.003 * side
						Chars.Loft._vert(b, Vector3(cos(a) * rr, y, sin(a) * rr), Vector3(cos(a) * 0.25 * ring, side, sin(a) * 0.25 * ring).normalized(), dough if ring == 0 else dough.darkened(0.07), Vector2(cos(a), sin(a)) * rr, MB.COL, 0.12)
				for k in n:
					var q := (k + 1) % n
					Chars.Loft._tri(b, i0, i0 + 1 + k, i0 + 1 + q)
					Chars.Loft._tri(b, i0 + 1 + k, i0 + 1 + n + k, i0 + 1 + n + q)
					Chars.Loft._tri(b, i0 + 1 + k, i0 + 1 + n + q, i0 + 1 + q)
			for k in 5:   # thin toasted spots
				var a := k * 2.4
				b.cyl(0.009, 0.009, 0.001, cos(a) * 0.05, 0.0055, sin(a) * 0.05, Color(0.93, 0.8, 0.55), MB.COL, 5)
		"roti_fold":   # folded square of flatbread
			b.box(0.1, 0.012, 0.1, 0, 0, 0, dough.darkened(0.05))
			b.box(0.05, 0.007, 0.094, -0.02, 0.012, 0, Color(0.97, 0.86, 0.62))
			b.box(0.092, 0.005, 0.05, 0.0, 0.0155, 0.014, Color(0.99, 0.9, 0.7))
			for q: Vector2 in [Vector2(-0.025, 0.01), Vector2(0.02, 0.022), Vector2(0.012, -0.028)]:
				b.cyl(0.01, 0.01, 0.0015, q.x, 0.0205, q.y, Color(0.82, 0.55, 0.26), MB.COL, 6)
		"stream":   # pouring tea: one unit long, hanging from the origin
			b.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0, -0.35, 0), Vector3(0, -0.7, 0), Vector3(0, -1, 0)]), 0.0095, Color(1.0, 0.83, 0.62), MB.COL, 6, 0.007)
	if not id in ["mat", "blanket"]:   # (small in the hand: the grain is as fine)
		b.pattern(0, 2.0)
	return b.build()

# ---------- getting about ----------

## One foot through its step: f 0..1 of its own cycle, on the ground until duty, s = half the length of the ground stroke.
static func _step(p: PackedVector3Array, side: int, f: float, s: float, lift: float, duty: float, wide := 0.0) -> void:
	var z := 0.0
	var y := 0.0
	var pitch := 0.0
	if f < duty:   # heel, sole, toe-off
		var u := f / duty
		var off := smoothstep(0.62, 1.0, u)
		z = lerpf(s, -s, u)
		y = off * 0.016
		pitch = off * 0.75 - (1.0 - smoothstep(0.0, 0.2, u)) * 0.3
	else:
		var u := (f - duty) / (1.0 - duty)
		var e := u * u * (3.0 - 2.0 * u)
		z = lerpf(-s, s, e)
		y = sin(PI * u) * lift + 0.016 * (1.0 - u)
		pitch = lerpf(0.75, -0.3, smoothstep(0.1, 0.9, u))
	p[J.FOOT_L + side * 2] = Vector3(wide if side == L else -wide, y, z)
	p[J.LEG_L + side * 2] = Vector3(pitch, 0.1, 0.05)

## Arms swinging against the legs, unless the right one has something to hold.
static func _swing(p: PackedVector3Array, r: Anim.Rig, c: float, amp: float, flex: float) -> void:
	var fl := maxf(0.0, -c)
	var fr := maxf(0.0, c)
	p[J.ARM_L] = Vector3(-c * amp + 0.06, 0.12, 0.12)
	p[J.ELB_L] = Vector3(flex * (0.3 + fl * 0.7), 0, 0)
	p[J.ARM_R] = Vector3(c * amp + 0.06, 0.12, 0.12)
	p[J.ELB_R] = Vector3(flex * (0.3 + fr * 0.7), 0, 0)
	if r.own == "" or r.ids[0] == "":
		return
	match r.own:
		"hoe", "rod", "pick":            # over the shoulder
			Anim.hand(p, R, Vector3(-0.128, 0.24 + absf(c) * 0.006, 0.085), CHEST, 0.2)
			p[J.ITEM_R] = Vector3(-0.72 + c * 0.03, 0, 0.3)
		"spear", "staff", "sumpit":      # planted with every other step
			Anim.hand(p, R, Vector3(-0.145, 0.19 + fr * 0.03, 0.075 + c * 0.05), CHEST, 0.2)
			p[J.ITEM_R] = Vector3(0.1 - c * 0.22, 0, 0)
		"cane", "cane_branch", "cane_bamboo", "cane_fine":   # (planted by stick() below)
			Anim.hand(p, R, Vector3(-0.13, 0.172 + fr * 0.022, 0.085 + c * 0.05), CHEST, 0.1)
			p[J.ITEM_R] = Vector3(-c * 0.3, 0, 0)
		"dulang", "tray":                # level in both hands
			_hold_tray(p, 0.0)
		"lamp", "incense", "padi", "chart":
			Anim.hand(p, R, Vector3(-0.065, 0.225, 0.105), CHEST, 0.25)
			p[J.ITEM_R] = Vector3(0.05, 0, 0)
		"basket":
			Anim.hand(p, R, Vector3(-0.142, 0.18, 0.055 + c * 0.02), CHEST, 0.3)
			p[J.ITEM_R] = Vector3(-c * 0.18, 0, 0.06)
		"parang", "keris":
			p[J.ITEM_R] = Vector3(1.1 - c * 0.3, 0, 0.1)
		_:
			p[J.ITEM_R] = Vector3(0.25 - c * 0.2, 0, 0)

static func _hold_tray(p: PackedVector3Array, dy: float) -> void:
	Anim.hand(p, R, Vector3(-0.07, 0.202 + dy, 0.062), CHEST, 0.35)
	Anim.hand(p, L, Vector3(0.068, 0.208 + dy, 0.12), CHEST, 0.35)

## Hips, spine and head of a walk; a = angle through the cycle (left foot lands at 0).
static func _gait(p: PackedVector3Array, a: float, bob: float, sway: float, twist: float, lean: float) -> void:
	var s := sin(a)
	var c := cos(a)
	p[J.HIPS] = Vector3(s * sway, -bob * (1.0 + cos(a * 2.0 - 0.35)), 0)
	p[J.HIPR] = Vector3(lean * 0.35, -c * twist * 0.7, s * sway * 5.0)
	p[J.CHEST] = Vector3(lean * 0.65 + cos(a * 2.0) * 0.03, c * twist * 1.7, -s * sway * 7.0)
	p[J.HEAD] = Vector3(-lean * 0.7 - cos(a * 2.0 - 0.9) * 0.035, -c * twist, s * sway * 3.0)

## 0 at an easy pace .. 1 when the ground passes quickly (a paved road): longer steps, less time on each foot. Together
## with the cadence this keeps the feet from sliding at every speed people go at.
static func _haste(r: Anim.Rig) -> float:
	return clampf((r.vel - 0.45) / 0.85, 0.0, 1.0)

static func _walk(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	# a stroll at low speed, a scurry with flying steps when the ground passes quickly
	var q := _haste(r)
	var s := lerpf(0.06, 0.09, q) * (lerpf(0.78, 0.86, q) if r.skirt else 1.0)
	var duty := lerpf(0.54, 0.38, q)
	if r.stick != "" and r.ids[0] == r.stick:   # with a walking stick: fewer steps and longer on each foot, never a scurry
		s = lerpf(0.074 * (0.9 if r.skirt else 1.0), 0.098, q)   # (on the best road the step is as long in a skirt: else the feet could not keep up and would slip)
		duty = lerpf(0.48, 0.44, q)
		q = minf(q, 0.5)
	r.stride = 2.0 * s / duty
	var a := r.ph * TAU
	# Vary the upper body without changing distance-driven footfall timing.
	var bounce := 1.24 if r.age == 0 else (0.76 if r.age == 2 else 1.0)
	var swing := bounce * (0.91 + 0.18 * r.rnd(132))
	_gait(p, a, lerpf(0.006, 0.011, q) * bounce, 0.006, (0.12 + q * 0.05) * swing, 0.08 + q * 0.12)
	_step(p, L, r.ph, s, 0.03 + q * 0.012, duty)
	_step(p, R, fposmod(r.ph + 0.5, 1.0), s, 0.03 + q * 0.012, duty)
	_swing(p, r, cos(a - 0.09), (0.5 + q * 0.25) * swing, 0.5 + q * 0.7)
	if r.ids[0] == "" and r.ids[1] == "" and r.ids[2] == "":
		var trail := sin(a - 0.35) * 0.15 * swing
		p[J.HND_L].x = trail
		p[J.HND_R].x = -trail
	if not r.look_on:
		var u := t * 0.19 + r.rnd(133)
		var glance := Anim.hill(fposmod(u, 1.0), 0.14, 0.21, 0.31, 0.43) * (1.0 - q)
		p[J.HEAD] += Vector3(-0.08, 0.4 if (int(u) + r.seed) % 2 else -0.4, 0.05) * glance

static func _stroll(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var s := 0.053 * (0.8 if r.skirt else 1.0)
	r.stride = 2.0 * s / 0.58
	var a := r.ph * TAU
	_gait(p, a, 0.0045, 0.0085, 0.09, -0.02)
	_step(p, L, r.ph, s, 0.022, 0.58)
	_step(p, R, fposmod(r.ph + 0.5, 1.0), s, 0.022, 0.58)
	_swing(p, r, cos(a), 0.3, 0.4)
	if not r.female and r.age > 0:   # one hand behind the back
		Anim.hand(p, L, Vector3(0.015, 0.185, -0.1), CHEST, 0.3)
	var look := smoothstep(0.2, 0.8, sin(t * 0.5 + r.rnd(3) * 6.0)) - smoothstep(0.2, 0.8, sin(t * 0.37 + r.rnd(4) * 6.0))
	p[J.HEAD] += Vector3(-0.05, look * 0.55, 0)

static func _run(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var s := 0.102 * (0.8 if r.skirt else 1.0)
	r.stride = 2.0 * s / 0.32
	var a := r.ph * TAU
	_gait(p, a, 0.0, 0.004, 0.2, 0.34)
	# airborne between the strides
	p[J.HIPS].y = absf(sin(a - 0.5)) * 0.03 - 0.012
	_step(p, L, r.ph, s, 0.07, 0.32)
	_step(p, R, fposmod(r.ph + 0.5, 1.0), s, 0.07, 0.32)
	_swing(p, r, cos(a), 0.95, 1.35)

static func _carry(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var q := _haste(r)
	var s := lerpf(0.05, 0.082, q) * (lerpf(0.82, 0.88, q) if r.skirt else 1.0) * Heft.steps(r)
	var duty := lerpf(0.56, 0.4, q)
	r.stride = 2.0 * s / duty
	var a := r.ph * TAU
	_gait(p, a, lerpf(0.0065, 0.009, q), 0.009, 0.07, lerpf(-0.1, -0.02, q))
	_step(p, L, r.ph, s, 0.026 + q * 0.01, duty, 0.008)
	_step(p, R, fposmod(r.ph + 0.5, 1.0), s, 0.026 + q * 0.01, duty, 0.008)
	# the load rides on the belly and arrives a little late
	var b := cos(a * 2.0 - 1.1) * 0.005
	Anim.hand(p, BOTH, Vector3(0.078, 0.2 + b, 0.147), CHEST, 0.5)   # (round it from below, not behind it)
	p[J.LOAD_P] = Vector3(0, 0.032, 0.016)
	p[J.LOAD_R] = Vector3(b * 5.0, 0, sin(a) * 0.05)
	p[J.HEAD].x += 0.05
	Heft.bear(p, r, -0.16)

static func _carry_head(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var q := _haste(r)
	var s := lerpf(0.048, 0.08, q) * (lerpf(0.82, 0.9, q) if r.skirt else 1.0) * Heft.steps(r)
	var duty := lerpf(0.57, 0.42, q)
	r.stride = 2.0 * s / duty
	var a := r.ph * TAU
	_gait(p, a, 0.004, 0.011, 0.1, -0.03)
	_step(p, L, r.ph, s, 0.022 + q * 0.008, duty)
	_step(p, R, fposmod(r.ph + 0.5, 1.0), s, 0.022 + q * 0.008, duty)
	# hips sway, the head stays level
	p[J.HEAD] = Vector3(0.0, -cos(a) * 0.1 * 1.0, sin(a) * 0.011 * 2.0)
	p[J.LOAD_R] = Vector3(cos(a * 2.0) * 0.02, 0, sin(a - 0.6) * 0.035)
	var side := R if r.seed % 2 == 0 else L
	var x := -1.0 if side == R else 1.0
	Heft.at_cloth(p, r, side)
	Anim.palm(p, side, Vector3(-0.3, 0, 0))
	Anim.arm(p, 1 - side, -cos(a) * 0.4 * x, 0.2, 0.1, 0.35)
	p[J.HEAD].y += smoothstep(0.6, 0.95, sin(t * 0.6)) * 0.35
	Heft.bear(p, r, 0.0)

## Every so often the pole is slid across the back of the neck to the other shoulder, without a break in the step: the
## head ducks, both hands are on it for a moment, the loads swing. r.pole says where it lies (Cargo's standing, taking up and
## putting down read it), counted from when it was taken up (Cargo._up_pole), so that it always starts on the right.
const POLE_FIRST := 5.0     # seconds on the first shoulder
const POLE_EVERY := 8.0     # ... and between two changes after that (a little more or less for each person)
const POLE_SWAP := 1.1      # how long the change takes

static func pole_side(r: Anim.Rig, t: float) -> float:
	if r.seed == 0:
		return r.pole   # (review sheets: as it was put)
	var since := t - r.pole_t0
	var every := POLE_EVERY + float(r.seed % 5)
	var want := 1.0
	if since > POLE_FIRST or since < 0.0:
		want = -1.0 if int(maxf(since - POLE_FIRST, 0.0) / every) % 2 == 0 else 1.0
		if since < 0.0:
			want = signf(r.pole) if r.pole != 0.0 else 1.0
	var dt := clampf(t - r.pole_at, 0.0, 0.1)
	r.pole_at = t
	r.pole = move_toward(r.pole, want, dt * 2.0 / POLE_SWAP)
	return r.pole

## What a pole on the way from one shoulder to the other does to a pose: where it lies, the head out of its way, the hands.
static func pole_across(p: PackedVector3Array, s: float, lift: float, t: float) -> void:
	var mid := 1.0 - s * s                     # 1 on the nape
	var e := smoothstep(-1.0, 1.0, s) * 2.0 - 1.0
	p[J.LOAD_P] = Vector3(0.118 * (1.0 - e), lift + 0.014 * mid, -0.022 * mid)
	p[J.LOAD_R] = Vector3(p[J.LOAD_R].x, 0.06 * e + 0.5 * mid * signf(s + 0.0001), 0.12 * mid * sin(t * 9.0))
	p[J.HEAD] = Vector3(p[J.HEAD].x + 0.32 * mid, p[J.HEAD].y + 0.05 * e, p[J.HEAD].z - 0.1 * e)
	p[J.CHEST] = Vector3(p[J.CHEST].x + 0.1 * mid, p[J.CHEST].y, p[J.CHEST].z + 0.05 * e)
	Anim.reach(p, R, Vector3(-0.118 + p[J.LOAD_P].x * 0.6, 0.325 + lift, 0.11), smoothstep(-0.75, 0.1, s), CHEST, 0.2)
	Anim.reach(p, L, Vector3(0.118 - (0.236 - p[J.LOAD_P].x) * 0.6, 0.325 + lift, 0.11), 1.0 - smoothstep(-0.1, 0.75, s), CHEST, 0.2)

static func _carry_pole(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var q := _haste(r)
	var s := lerpf(0.05, 0.084, q) * (lerpf(0.82, 0.88, q) if r.skirt else 1.0) * Heft.steps(r)
	var duty := lerpf(0.54, 0.4, q)
	r.stride = 2.0 * s / duty
	var a := r.ph * TAU
	_gait(p, a, 0.008, 0.007, 0.08, 0.1)
	_step(p, L, r.ph, s, 0.028 + q * 0.008, duty)
	_step(p, R, fposmod(r.ph + 0.5, 1.0), s, 0.028 + q * 0.008, duty)
	# the free arm swings (whichever it is), the other is on the pole; the pole springs a beat behind the steps
	var side := pole_side(r, t)
	Anim.arm(p, L, -cos(a) * 0.55, 0.22, 0.1, 0.4)
	Anim.arm(p, R, cos(a) * 0.55, 0.22, 0.1, 0.4)
	p[J.LOAD_R] = Vector3(sin(a * 2.0 - 1.0) * 0.045 - 0.05, 0, 0)
	pole_across(p, side, -cos(a * 2.0 - 1.9) * 0.008, t)
	Heft.bear(p, r, 0.2)
	Heft.level(p)

static func _skip(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	# step-hop on one foot, step-hop on the other, the free knee flung up
	r.stride = 0.42
	var a := r.ph * TAU
	var hop := absf(sin(a - 0.6))
	var up_l := maxf(0.0, sin(a))
	var up_r := maxf(0.0, -sin(a))
	p[J.HIPS] = Vector3(sin(a) * -0.008, hop * 0.042 - 0.012, 0)
	p[J.HIPR] = Vector3(0.05, sin(a) * -0.15, sin(a) * -0.05)
	p[J.CHEST] = Vector3(0.04, sin(a) * 0.35, sin(a) * 0.1)
	p[J.HEAD] = Vector3(-0.12, sin(a) * -0.15, sin(a * 0.5 + 0.4) * 0.12)
	p[J.FOOT_L] = Vector3(0, up_l * 0.055 + hop * 0.03, cos(a) * 0.05 + up_l * 0.035)
	p[J.LEG_L] = Vector3(up_l * 0.5 + hop * 0.25, 0.1, 0.1)
	p[J.FOOT_R] = Vector3(0, up_r * 0.055 + hop * 0.03, -cos(a) * 0.05 + up_r * 0.035)
	p[J.LEG_R] = Vector3(up_r * 0.5 + hop * 0.25, 0.1, 0.1)
	p[J.ARM_L] = Vector3(-sin(a) * 1.1 + 0.2, 0, 0.45 + hop * 0.25)
	p[J.ARM_R] = Vector3(sin(a) * 1.1 + 0.2, 0, 0.45 + hop * 0.25)
	p[J.ELB_L] = Vector3(0.4, 0, 0)
	p[J.ELB_R] = Vector3(0.4, 0, 0)
	Anim.talk(p, t)

# ---------- the walking stick of the old ----------

const STICK := 0.162   # from the hand on a walking stick down to its tip (a hanging hand is as high above the ground)

## What an elder does with the walking stick in hand (Anim.pose calls this last, whatever the animation is). The stick
## is led by its tip (Rig.tip): walking, it is set down with the step of the other foot and stands where it was set,
## the ground passing under the walker, until that foot leaves the ground; then it swings forward. The hand rides on it
## as high as the stick is long, so it carries weight. Standing, it is planted before the right foot; listening,
## laughing, and now and then when nothing happens, both hands rest on it and the body leans in. Sitting, it lies
## across the knees. Running, it is carried. (Everything else has the hands full and the stick put by: the
## animations that keep it ask for "@own" or "@stick".)
static func stick(p: PackedVector3Array, r: Anim.Rig, t: float) -> void:
	if r.lying or r.anim == "cheer":
		return
	var side := R if r.ids[0] == r.stick else L
	var sx := -1.0 if side == R else 1.0
	if r.sit >= 0 or bool(r.spec["seated"]):   # across the knees, the hand in the lap
		Anim.hand(p, side, Vector3(sx * 0.062, 0.158, 0.1), CHEST, 0.3)
		p[J.HND_L + side * 5] = Vector3.ZERO
		p[J.ITEM_L + side] = Vector3(0.12, 0.0, -sx * 1.42)
		return
	if r.stride > 0.0:
		if r.anim == "run" or r.stride > 0.5:   # in a hurry: carried, the tip before them and clear of the ground
			p[J.ITEM_L + side] = Vector3(-1.15, 0, 0)
			return
		var st := r.stride * r.small
		var dp := minf(0.5, 0.15 / maxf(r.stride, 0.05))          # the part of a cycle it stands
		var f := r.ph if side == R else fposmod(r.ph + 0.5, 1.0)   # (the left foot lands at 0: a stick in the right hand lands with it)
		var z0 := st * dp * 0.5 + 0.035
		var g := Vector3(sx * 0.14, 0.0, z0 - st * f)
		var w := 0.0
		if f < dp:
			w = Anim.hill(f / dp, 0.0, 0.18, 0.75, 1.0)
		else:
			var u := (f - dp) / (1.0 - dp)
			g.y = sin(PI * u) * 0.024
			g.z = lerpf(z0 - st * dp, z0, u * u * (3.0 - 2.0 * u))
		var h := Vector3(sx * 0.128, 0.0, 0.05 + (g.z - 0.035) * 0.38)
		h.y = g.y + sqrt(maxf(0.0004, STICK * STICK - (h.x - g.x) * (h.x - g.x) - (h.z - g.z) * (h.z - g.z)))
		Anim.hand(p, side, h, ROOT, 0.12)
		p[J.HND_L + side * 5] = Vector3.ZERO
		p[J.CHEST] += Vector3(0.05 * w, 0, -sx * 0.035 * w)   # a little weight on it
		r.tip = g
		r.tip_on = side
		return
	var lean := 0.0
	if r.anim == "idle":   # a pause to lean on it, now and then
		var c := t / 7.5 + r.rnd(71) * 7.0
		if r.rnd(int(c) + 300) < 0.5:
			lean = Anim.hill(fposmod(c, 1.0), 0.08, 0.2, 0.72, 0.86)
	elif r.anim != "talk":   # listening, laughing, bowing over it
		lean = 1.0
	var g := Vector3(sx * lerpf(0.105, 0.03, lean), 0.0, lerpf(0.105, 0.128, lean))
	var h := Vector3(g.x, sqrt(STICK * STICK - 0.0002), g.z - 0.014)
	Anim.hand(p, side, h, ROOT, 0.25)
	p[J.HND_L + side * 5] = Vector3.ZERO
	if lean > 0.0:
		Anim.reach(p, 1 - side, h + Vector3(-sx * 0.013, 0.009, 0.003), lean, ROOT, 0.25)
		p[J.CHEST].x += 0.09 * lean
		p[J.HEAD].x -= 0.05 * lean
	r.tip = g
	r.tip_on = side

# ---------- resting ----------

## How a person stands with what they carry; free = whether the right hand may leave it.
static func _rest(p: PackedVector3Array, r: Anim.Rig, t: float) -> void:
	p[J.ARM_L] = Vector3(sin(t * 2.2 - 0.6) * 0.03 + 0.03, 0.08, 0.13)
	p[J.ARM_R] = Vector3(sin(t * 2.2 - 0.9) * 0.03 + 0.03, 0.08, 0.13)
	p[J.ELB_L].x = 0.22
	p[J.ELB_R].x = 0.22
	if r.sit >= 0:   # hands in the lap or on the knees
		Anim.hand(p, BOTH, Vector3(0.055, 0.155, 0.1), CHEST, 0.3)
		p[J.ITEM_R] = Vector3(0.9, 0.4, 0.5)
		return
	match r.rest if not r.tidy else "idle":
		"staff":   # leaning on the shaft
			Anim.hand(p, R, Vector3(-0.152, 0.176, 0.055), ROOT, 0.25)
			if r.own == "hoe":
				# Angle the blade away from the face and the brim of the terendak.
				p[J.ITEM_R] = Vector3(0.12, -0.55, 0.22)
			p[J.HIPS].x -= 0.006
			p[J.CHEST].z += 0.03
		"cane":
			Anim.hand(p, R, Vector3(-0.105, 0.163, 0.1), ROOT, 0.3)
			Anim.hand(p, L, Vector3(0.02, 0.18, -0.1), CHEST, 0.3)
		"shoulder":
			Anim.hand(p, R, Vector3(-0.128, 0.24, 0.085), CHEST, 0.2)
			p[J.ITEM_R] = Vector3(-0.72, 0, 0.3)
		"hold":
			if r.own == "tray" or r.own == "dulang":
				_hold_tray(p, sin(t * 1.5) * 0.004)
			elif r.own == "basket":
				Anim.hand(p, R, Vector3(-0.142, 0.182, 0.06), CHEST, 0.35)
				p[J.ITEM_R] = Vector3(sin(t * 1.5) * 0.06, 0, 0.05)
			else:   # held up before the chest, the other hand supporting
				Anim.hand(p, R, Vector3(-0.04, 0.225, 0.115), CHEST, 0.35)
				Anim.hand(p, L, Vector3(0.028, 0.205, 0.11), CHEST, 0.35)
				p[J.ITEM_R] = Vector3(sin(t * 1.5) * 0.04, 0, 0)
		"clasp":
			Anim.hand(p, R, Vector3(-0.012, 0.2, 0.116), CHEST, 0.35)
			Anim.hand(p, L, Vector3(0.018, 0.195, 0.108), CHEST, 0.35)
			p[J.ITEM_R] = Vector3(0.0, 0, 0)
		"fan":     # fluttering her fan
			var f := sin(t * 7.0) * smoothstep(-0.4, 0.1, sin(t * 0.9))
			Anim.hand(p, R, Vector3(-0.085, 0.275 + f * 0.004, 0.115), CHEST, 0.25)
			Anim.hand(p, L, Vector3(0.0, 0.2, 0.1), CHEST, 0.3)
			p[J.ITEM_R] = Vector3(-0.15 + f * 0.3, 0.7, -0.25)
		"proud":   # feet apart, one hand on the hip, the other on the belt
			p[J.FOOT_L].x = 0.016
			p[J.FOOT_R].x = -0.016
			p[J.LEG_L].y = 0.25
			p[J.LEG_R].y = 0.25
			p[J.CHEST].x -= 0.06
			Anim.hand(p, L, Vector3(0.112, 0.182, 0.042), CHEST, 1.05)
			Anim.hand(p, R, Vector3(-0.045, 0.182, 0.112), CHEST, 0.6)
		"ready":   # a rogue's slouch, blade on the shoulder now and then
			p[J.FOOT_L].x = 0.018
			p[J.FOOT_R].x = -0.018
			Anim.hand(p, L, Vector3(0.11, 0.18, 0.045), CHEST, 1.0)
			Anim.hand(p, R, Vector3(-0.15, 0.21, 0.09), CHEST, 0.3)
			p[J.ITEM_R] = Vector3(0.35 + sin(t * 2.2) * 0.06, 0, 0.25)

static func _idle(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	# weight from foot to foot, the hips leading, the shoulders answering
	var sh := sin(t * 0.7)
	p[J.HIPS] = Vector3(sh * 0.011, -0.003 - absf(sh) * 0.003, 0)
	p[J.HIPR] = Vector3(0, sh * 0.05, sh * 0.055)
	p[J.CHEST] = Vector3(0.0, -sh * 0.04, -sh * 0.085)
	p[J.HEAD] = Vector3(sin(t * 1.1) * 0.025, 0, sh * 0.05)
	p[J.LEG_L] = Vector3(0, 0.22, 0.12)
	p[J.LEG_R] = Vector3(0, 0.22, 0.12)
	_rest(p, r, t)
	# one small gesture every few seconds, never at the start of a turn
	var n := int(t / 4.6)
	var c := t - n * 4.6
	var choice := r.rnd(n + 10)
	var g := int(choice * 12.0)
	var free := r.ids[0] == "" and r.rest != "clasp"      # both hands empty
	var calm := r.folk == "elder" or r.rest == "clasp"    # people of dignity do not fidget
	if calm or r.sit >= 0:
		g = [0, 1, 8, 5, 1, 0, 1, 8, 5][int(choice * 9.0)]
	elif g >= 9 and (r.ids[1] != "" or r.ids[2] != "" or p[J.IK_L].x > 0.0):
		g = 1
	elif not free and (g == 3 or g == 7):
		g = 2
	match g:
		1:   # look left, look right
			var e := Anim.hill(c, 0.5, 0.95, 1.7, 2.0) - Anim.hill(c, 2.0, 2.5, 3.5, 4.1)
			p[J.HEAD] += Vector3(-0.03 * absf(e), e * 0.75, 0)
			p[J.CHEST].y += e * 0.18
		2:   # scratch the back of the head, puzzled
			var e := Anim.hill(c, 0.6, 1.1, 2.9, 3.5)
			Anim.reach(p, L, Vector3(0.12, 0.5 + sin(t * 17.0) * 0.012, -0.03), e, HEAD, 0.8)
			p[J.HEAD] += Vector3(0.12, -0.15, 0.16) * e
			p[J.EXPR].x = 4.0 if e > 0.5 else p[J.EXPR].x
			p[J.FACE].z = e * 0.8
		3:   # a long stretch, up on the toes
			var e := Anim.hill(c, 0.6, 1.6, 2.6, 3.3)
			var q := Anim.bump(c, 1.4, 2.8)
			Anim.reach(p, BOTH, Vector3(0.17, 0.5 + q * 0.03, -0.02), e, CHEST, 0.3)
			p[J.CHEST].x -= e * 0.28
			p[J.HEAD].x -= e * 0.2
			p[J.HIPS] += Vector3(0, q * 0.012, 0)
			p[J.FOOT_L].y += q * 0.012
			p[J.FOOT_R].y += q * 0.012
			p[J.LEG_L].x += q * 0.6
			p[J.LEG_R].x += q * 0.6
			p[J.FACE] = Vector3(q, q * 0.8, q)
			p[J.EXPR].x = 3.0 if q > 0.15 else 0.0
		4:   # yawn behind a hand
			var e := Anim.hill(c, 0.8, 1.5, 2.6, 3.3)
			Anim.reach(p, L, Vector3(0.025, 0.36, 0.185), e, HEAD, 0.5)
			p[J.HEAD].x -= e * 0.22
			p[J.CHEST].x -= e * 0.12
			p[J.FACE] = Vector3(smoothstep(0.3, 0.9, e), e, e * 0.8)
			p[J.EXPR].x = 3.0 if e > 0.2 else 0.0
		5:   # nod to oneself, content
			var e := Anim.hill(c, 0.6, 1.0, 2.6, 3.4)
			p[J.HEAD].x += e * (0.08 + sin(c * 7.0) * 0.07)
			p[J.EXPR].x = 1.0 if e > 0.3 else p[J.EXPR].x
		6:   # tap a foot, waiting
			var e := Anim.hill(c, 0.6, 0.9, 3.0, 3.4)
			var q := maxf(0.0, sin(c * 13.0)) * e
			p[J.LEG_L].x = -q * 0.45
			p[J.FOOT_L] += Vector3(0.006 * e, q * 0.005, 0.02 * e)
			p[J.HEAD] += Vector3(sin(c * 13.0 - 0.5) * 0.03 * e, 0.25 * e, 0)
		7:   # dust off the hands and the front
			var e := Anim.hill(c, 0.6, 1.0, 2.4, 2.9)
			var q := sin(c * 16.0) * 0.016
			Anim.reach(p, L, Vector3(0.01, 0.225 + q, 0.125), e, CHEST, 0.5)
			Anim.reach(p, R, Vector3(-0.01, 0.225 - q, 0.125), e, CHEST, 0.5)
			p[J.HEAD].x += 0.22 * e
		8:   # look up at the sky and take a deep breath
			var e := Anim.hill(c, 0.6, 1.5, 2.8, 3.8)
			p[J.HEAD] += Vector3(-0.32 * e, 0.2 * e, 0)
			p[J.CHEST].x -= 0.1 * e
			p[J.FACE].x = maxf(p[J.FACE].x, smoothstep(0.7, 1.0, e))
			p[J.EXPR].x = 1.0 if e > 0.4 else p[J.EXPR].x
		9:   # cup one ear, turning to locate a distant sound
			var e := Anim.hill(c, 0.4, 1.0, 3.2, 3.8)
			var scan := (0.16 - 0.46 * Anim.seg(c, 1.3, 2.6)) * e
			p[J.HEAD] += Vector3(0.02 * e, scan, -0.09 * e)
			p[J.CHEST].y += scan * 0.36
			Anim.reach(p, L, Vector3(0.176, 0.394, 0.025), e, HEAD, 0.65)
			p[J.HND_L].z = -0.42 * e
			p[J.FACE].x = 0.36 * e
		10:   # fan the neck, pause, one last flick
			var e := Anim.hill(c, 0.6, 1.0, 3.3, 3.8)
			var fan := sin(c * 11.0) * (1.0 - Anim.hill(c, 2.14, 2.35, 2.7, 2.94))
			Anim.reach(p, L, Vector3(0.136 + fan * 0.038, 0.3 + fan * 0.017, 0.099), e, CHEST, 0.64)
			p[J.HND_L].z = (-0.42 + fan * 0.62) * e
			p[J.HEAD] += Vector3(-0.15, -0.24, 0.12) * e
			p[J.FACE].x = Anim.hill(c, 2.16, 2.34, 2.61, 2.92)
		11:   # something catches the eye, lean sideways for a better view
			var e := Anim.hill(c, 0.6, 1.22, 2.87, 3.55)
			var peek := Anim.hill(c, 0.35, 0.82, 3.09, 3.71)
			p[J.HIPS].x += 0.018 * e
			p[J.CHEST] += Vector3(0.09, 0.18, -0.21) * e
			p[J.HEAD] += Vector3(-0.1, 0.43, 0.14) * peek
			p[J.FACE].z = peek
			Anim.reach(p, L, Vector3(0.134, 0.201, 0.047), e, CHEST, 0.9)

static func _wait(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var sh := sin(t * 0.8)
	p[J.HIPS] = Vector3(0.012 + sh * 0.004, -0.004, 0)
	p[J.HIPR] = Vector3(0, 0.06, 0.07)
	p[J.CHEST] = Vector3(-0.04, -0.05, -0.1 + sh * 0.02)
	p[J.HEAD] = Vector3(0.02, smoothstep(0.3, 0.8, sin(t * 0.55)) * 0.6 - smoothstep(0.3, 0.8, sin(t * 0.55 + 2.4)) * 0.6, 0.04)
	p[J.LEG_R] = Vector3(0, 0.35, 0.2)
	p[J.FOOT_R] = Vector3(-0.012, 0, 0.018)
	if (r.seed + int(r.female)) % 2 == 0:   # arms folded, a foot tapping
		Anim.hand(p, R, Vector3(0.052, 0.222, 0.098), CHEST, 0.75)
		Anim.hand(p, L, Vector3(-0.05, 0.236, 0.092), CHEST, 0.75)
		p[J.LEG_R].x = -maxf(0.0, sin(t * 9.0)) * 0.4 * smoothstep(-0.2, 0.2, sin(t * 0.9))
	else:                                   # hands behind the back, rocking on the heels
		var q := sin(t * 1.7)
		Anim.hand(p, R, Vector3(-0.012, 0.18, -0.105), CHEST, 0.3)
		Anim.hand(p, L, Vector3(0.016, 0.172, -0.1), CHEST, 0.3)
		p[J.HIPS].z = q * 0.008
		p[J.LEG_L].x = maxf(0.0, q) * 0.2 - maxf(0.0, -q) * 0.15
		p[J.LEG_R].x = p[J.LEG_L].x

## Resting on the ground after a fight or a day's work: legs out, leaning back on one hand.
static func _sit(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var b := sin(t * 1.9)
	Anim.seat(p, Anim.SIDE if r.skirt and r.female else Anim.LEGS_OUT)
	p[J.CHEST] += Vector3(-0.1 + b * 0.03, 0, 0.05)
	p[J.HEAD] = Vector3(0.14 - b * 0.03, sin(t * 0.5) * 0.25, 0.06)
	Anim.hand(p, L, Vector3(0.15, 0.022, -0.075), ROOT, 0.2)
	var wipe := Anim.hill(fposmod(t, 6.0), 2.0, 2.5, 3.6, 4.1)   # wipes the brow
	Anim.hand(p, R, Vector3(-0.075, 0.075, 0.1), ROOT, 0.35)
	if wipe > 0.0:
		p[J.TGT_R] = p[J.TGT_R].lerp(Vector3(-0.055 + sin(t * 6.0) * 0.03, 0.29, 0.185), wipe)
		p[J.HEAD].x -= wipe * 0.1
		p[J.FACE].x = maxf(p[J.FACE].x, wipe)

static func _sit_floor(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var b := sin(t * 1.9)
	var sw := sin(t * 0.6)
	Anim.seat(p, Anim.SIDE if r.skirt and r.female else Anim.CROSSED)
	p[J.CHEST] += Vector3(0.05 + b * 0.015, 0, sw * 0.04)
	p[J.HEAD] = Vector3(0.02, sin(t * 0.43) * 0.3 - p[J.HIPR].y * 0.1, -sw * 0.05)
	if r.skirt and r.female:
		Anim.hand(p, L, Vector3(0.028, 0.1, 0.115), HIPS, 0.3)
		Anim.hand(p, R, Vector3(-0.022, 0.108, 0.12), HIPS, 0.3)
	else:
		Anim.hand(p, BOTH, Vector3(0.1, 0.13, 0.09), HIPS, 0.55)

static func _sit_bench(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var b := sin(t * 1.9)
	Anim.seat(p, Anim.STOOL)
	# feet dangle and swing
	var f := sin(t * 2.6) * (0.012 if r.age != 0 else 0.026)
	p[J.FOOT_L] += Vector3(-0.012, 0, f)
	p[J.FOOT_R] += Vector3(0.012, 0, -f)
	p[J.CHEST] = Vector3(0.08 + b * 0.015, 0, sin(t * 0.6) * 0.05)
	p[J.HEAD] = Vector3(-0.02, sin(t * 0.47) * 0.45, -sin(t * 0.6) * 0.06)
	if (r.seed % 2) == 0:
		Anim.hand(p, BOTH, Vector3(0.052, 0.165, 0.098), HIPS, 0.35)
	else:   # propped on straight arms
		Anim.hand(p, BOTH, Vector3(0.118, 0.115, 0.03), HIPS, 0.1)

static func _squat(p: PackedVector3Array, _r: Anim.Rig, t: float, _k: float) -> void:
	var b := sin(t * 1.9)
	Anim.seat(p, Anim.SQUAT)
	p[J.HIPR] = Vector3(0.12, 0, 0)
	p[J.CHEST] = Vector3(0.26 + b * 0.015, 0, sin(t * 0.5) * 0.04)
	p[J.HEAD] = Vector3(-0.24, sin(t * 0.52) * 0.4, 0)
	Anim.hand(p, L, Vector3(0.03, 0.16, 0.15), HIPS, 0.35)
	Anim.hand(p, R, Vector3(-0.028, 0.15, 0.155), HIPS, 0.35)

static func _sleep(p: PackedVector3Array, _r: Anim.Rig, t: float, _k: float) -> void:
	var b := sin(t * TAU / 4.0)   # slow deep breaths
	Anim.lie(p, -1.2, 0.088, 0.24)
	p[J.CHEST] = Vector3(0.16 + b * 0.035, 0, 0.1)
	p[J.HEAD] = Vector3(0.12 + b * 0.02, -0.05, 0.12)
	# knees drawn up, one arm under the cheek
	p[J.FOOT_L] = Vector3(-0.01, 0.045, 0.045)
	p[J.LEG_L] = Vector3(0.3, 0, 0.1)
	p[J.FOOT_R] = Vector3(0.0, 0.03, 0.02)
	p[J.LEG_R] = Vector3(0.3, 0, 0)
	Anim.hand(p, R, Vector3(-0.115, 0.335, 0.085), HEAD, 0.0)
	Anim.hand(p, L, Vector3(0.0, 0.19 + b * 0.004, 0.13), CHEST, 0.3)
	var snore := smoothstep(0.1, 0.9, b)
	p[J.EXPR].x = 3.0 if snore > 0.3 else 0.0
	p[J.FACE].y = snore * 0.5

static func _lie_sick(p: PackedVector3Array, _r: Anim.Rig, t: float, _k: float) -> void:
	var b := sin(t * 2.4)
	Anim.lie(p, 0.0, 0.086, 0.16)
	p[J.CHEST] = Vector3(0.05 + b * 0.02, 0, 0)
	var toss := sin(t * 0.8)
	p[J.HEAD] = Vector3(0.05, toss * 0.35, toss * 0.05)
	Anim.hand(p, L, Vector3(0.045, 0.245 + b * 0.003, 0.125), CHEST, 0.5)
	Anim.hand(p, R, Vector3(-0.045, 0.25 + b * 0.003, 0.125), CHEST, 0.5)
	p[J.FACE].x = 0.55 + 0.45 * smoothstep(0.0, 0.5, sin(t * 0.55))
	# a cough shakes the shoulders
	var c := fposmod(t, 6.0)
	if c > 4.2 and c < 5.2:
		var q := absf(sin((c - 4.2) * PI * 3.0)) * (1.0 - (c - 4.2) * 0.6)
		p[J.CHEST].x += q * 0.22
		p[J.HEAD].x += q * 0.12
		p[J.EXPR].x = 3.0
		p[J.FACE] = Vector3(1, q, 0)
		Anim.reach(p, R, Vector3(-0.02, 0.36, 0.175), Anim.hill(c, 4.0, 4.3, 5.0, 5.3), HEAD, 0.3)

# ---------- no customers: the shopkeeper and the fly ----------

static func _swat(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_fly_hunt(p, r, t, r.sit >= 0)

static func _swat_sit(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	Anim.seat(p, Anim.STOOL if r.sit < 0 else r.sit)
	_fly_hunt(p, r, t, true)

## Slumped with the chin in a hand, a yawn, then a fly. seated: elbow on the knee; standing: elbow propped on the other arm.
static func _fly_hunt(p: PackedVector3Array, r: Anim.Rig, t: float, seated: bool) -> void:
	var n := int(t / 10.0)
	var c := t - n * 10.0
	var how := (n + r.seed) % 3   # 0 got it, 1 it lands on the nose, 2 gives up
	var slump := 1.0 - smoothstep(3.1, 3.5, c) + smoothstep(9.1, 9.9, c)
	var yawn := Anim.hill(c, 0.9, 1.6, 2.3, 2.8) if how != 1 else 0.0
	var b := sin(t * 1.7)
	# where the fly is: loops around the head, darts off when swatted at
	var a := t * 3.1
	var f := Vector3(-0.06 + sin(a) * 0.13, 0.47 + sin(a * 1.7) * 0.055, 0.23 + cos(a * 1.3) * 0.035)
	if c > 5.25:
		f += Vector3(0.17, 0.06, 0.0) * Anim.hill(c, 5.3, 5.5, 6.2, 6.9)
	var nose := Vector3(0, 0.412, 0.17)
	if how == 1:
		f = f.lerp(nose, Anim.hill(c, 6.2, 6.7, 7.75, 7.95))
	f += Vector3(sin(t * 47.0), sin(t * 53.0), 0) * 0.004
	var seen := Anim.hill(c, 2.6, 2.9, 9.0, 9.4)
	if how == 0 and c > 7.4:   # got it
		seen = 0.0
	var dy := p[J.HIPS].y if seated else 0.0
	p[J.PROP_P] = f + Vector3(0, dy, 0)
	p[J.PROP_R] = Vector3(0, a, sin(t * 30.0) * 0.4)
	p[J.PROP_S] = Vector3.ONE * maxf(seen, 0.001)
	# body: sagging, then alert
	if not seated:
		p[J.HIPS] = Vector3(0.015 * slump, -0.006 * slump - 0.002, 0)
		p[J.HIPR] = Vector3(0, 0, 0.09 * slump)
		p[J.LEG_R] = Vector3(0, 0.35, 0.25)
		p[J.FOOT_R] = Vector3(-0.012, 0, 0.022)
		p[J.LEG_L] = Vector3(0, 0.2, 0.05)
	p[J.CHEST] = Vector3((0.24 if seated else 0.1) * slump + b * 0.015, 0, -0.11 * slump)
	# eyes on the fly
	var look := 1.0 - slump
	p[J.HEAD] = Vector3((-0.06 if seated else 0.02) * slump + b * 0.02 * slump - yawn * 0.35 + look * (0.42 - f.y) * 1.6, look * atan2(f.x, f.z) * 0.95, -0.27 * slump)
	# left hand: under the chin, over a yawn, then on the hip
	if seated:
		Anim.hand(p, L, Vector3(0.09, 0.155, 0.09), HIPS, 0.5)
	else:
		Anim.hand(p, L, Vector3(0.11, 0.185, 0.045), CHEST, 0.95)
	var chin := Vector3(0.05, 0.338, 0.125).lerp(Vector3(0.015, 0.365, 0.18), yawn)
	if slump > 0.0:
		p[J.TGT_L] = p[J.TGT_L].lerp(chin, slump)
		p[J.IK_L] = Vector3(1.0, HEAD if slump > 0.5 else p[J.IK_L].y, 0.25)
	# right hand with the fan: hanging limp, lifted, strikes
	var idle_r := Vector3(-0.085, 0.15, 0.12) if seated else Vector3(0.02, 0.212, 0.105)
	var up := Anim.hill(c, 3.9, 4.9, 5.2, 5.32) + Anim.hill(c, 6.3, 6.65, 6.95, 7.05) + Anim.hill(c, 7.12, 7.2, 7.26, 7.34)
	var hit := Anim.hill(c, 5.2, 5.32, 5.6, 6.2) + Anim.hill(c, 6.95, 7.05, 7.1, 7.18) + Anim.hill(c, 7.26, 7.34, 7.7, 8.4)
	if how == 1 and c > 6.3:   # slaps the fly on the own nose
		up = Anim.hill(c, 6.9, 7.4, 7.6, 7.74)
		hit = 0.0
	var ready := Vector3(-0.17, 0.33, 0.1)
	var strike := Vector3(-0.075, 0.27, 0.19)
	Anim.hand(p, R, idle_r.lerp(ready, clampf(up, 0.0, 1.0)).lerp(strike, clampf(hit, 0.0, 1.0)), CHEST, 0.35)
	p[J.ITEM_R] = Vector3(1.75, 0.5, 0.3).lerp(Vector3(-0.45, 0, 0.25), clampf(up, 0.0, 1.0)).lerp(Vector3(1.25, 0.25, -0.1), clampf(hit, 0.0, 1.0))
	if not seated and slump > 0.5:
		p[J.ITEM_R] = Vector3(1.5, 0.9, 0.9)
	p[J.CHEST] += Vector3(hit * 0.16 - up * 0.1, hit * 0.3 - up * 0.3, 0)
	p[J.HIPS].z += hit * 0.008
	# face
	var lid := 0.55 * slump
	p[J.EXPR].x = 0.0
	if yawn > 0.15:
		p[J.EXPR].x = 3.0
		p[J.FACE] = Vector3(maxf(lid, yawn), yawn, yawn)
		return
	p[J.FACE] = Vector3(lid, 0, 0.6 * look)
	if hit > 0.3:
		p[J.EXPR] = Vector3(5, 0, -0.8)
		p[J.FACE].y = 0.4
	elif c > 5.7 and c < 6.6:
		p[J.EXPR].x = 3.0   # missed!
		p[J.FACE] = Vector3(0, 0.7, 1)
	if c < 7.5 or slump > 0.4:
		return
	match how:
		0:   # smug
			var e := Anim.hill(c, 7.6, 8.0, 8.8, 9.3)
			p[J.EXPR].x = 1.0
			p[J.FACE].x = 0.35 * e
			p[J.CHEST].x -= 0.1 * e
			p[J.HEAD] = p[J.HEAD].lerp(Vector3(-0.1 + sin(c * 9.0) * 0.05, 0, 0.1), e)
		1:   # smack
			var e := Anim.hill(c, 7.62, 7.74, 8.2, 8.7)
			Anim.reach(p, L, Vector3(0.005, 0.4, 0.185), e, HEAD, 0.4)
			p[J.HEAD] = Vector3(-0.3 * e, 0, 0)
			if e > 0.2:
				p[J.EXPR] = Vector3(3, 0, 1)
				p[J.FACE] = Vector3(1, 0.8, 1)
		2:   # shrugs and sighs
			var e := Anim.hill(c, 7.7, 8.1, 8.5, 9.1)
			Anim.reach(p, L, Vector3(0.16, 0.23, 0.1), e, CHEST, 0.2)
			Anim.palm(p, L, Vector3(0, 0, 1.0 * e))
			p[J.CHEST].x += 0.08 * e
			p[J.HEAD] = Vector3(0.12 * e, sin(c * 6.0) * 0.18 * e, 0.12 * e)
			p[J.EXPR] = Vector3(4, 0, 0.7)
			p[J.FACE] = Vector3(0.4, 0, 0.6)

# ---------- company ----------

static func _stand(p: PackedVector3Array, t: float) -> void:
	var sh := sin(t * 0.8)
	p[J.HIPS] = Vector3(sh * 0.009, -0.004, 0)
	p[J.HIPR] = Vector3(0, 0, sh * 0.045)
	p[J.CHEST] = Vector3(0, 0, -sh * 0.07)
	p[J.LEG_L] = Vector3(0, 0.2, 0.1)
	p[J.LEG_R] = Vector3(0, 0.2, 0.1)

static func _talk(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_stand(p, t)
	var n := int(t / 2.4)
	var c := (t - n * 2.4) / 2.4
	var e := Anim.hill(c, 0.04, 0.2, 0.78, 0.98)
	var beat := sin(t * 5.2) * e
	Anim.hand(p, BOTH, Vector3(0.05, 0.195, 0.108), CHEST, 0.35)
	var g := int(r.rnd(n + 40) * 6.0)
	match g:
		0:   # explaining with an open palm
			p[J.TGT_R] = p[J.TGT_R].lerp(Vector3(-0.175, 0.285 + beat * 0.02, 0.145), e)
			p[J.HND_R] = Vector3(-0.3, 0, 0.9) * e
			p[J.CHEST].y = 0.14 * e
			p[J.HEAD] = Vector3(beat * 0.06, -0.1 * e, 0.08 * e)
		1:   # both hands show how big it was
			var w := 0.12 + 0.065 * smoothstep(0.3, 0.6, c)
			p[J.TGT_L] = p[J.TGT_L].lerp(Vector3(w, 0.285 + beat * 0.012, 0.14), e)
			p[J.TGT_R] = Vector3(-p[J.TGT_L].x, p[J.TGT_L].y, p[J.TGT_L].z)
			p[J.CHEST].x = -0.1 * e
			p[J.HEAD] = Vector3(-0.08 * e + beat * 0.04, 0, -0.06 * e)
			p[J.FACE].z = e
		2:   # counting it off, leaning in
			p[J.TGT_R] = p[J.TGT_R].lerp(Vector3(-0.045, 0.285 + absf(beat) * 0.03, 0.17), e)
			p[J.TGT_L] = p[J.TGT_L].lerp(Vector3(0.025, 0.225, 0.13), e)
			p[J.CHEST].x = 0.14 * e
			p[J.HEAD] = Vector3(0.04 + beat * 0.07, 0.08 * e, 0)
		4:   # a questioning shrug, palms up one after the other
			var answer := Anim.hill(c, 0.18, 0.33, 0.77, 0.93)
			p[J.TGT_R] = p[J.TGT_R].lerp(Vector3(-0.182, 0.277, 0.117), e)
			p[J.TGT_L] = p[J.TGT_L].lerp(Vector3(0.173, 0.27, 0.123), answer)
			p[J.HND_R].z = 1.22 * e
			p[J.HND_L].z = -1.22 * answer
			p[J.HEAD] = Vector3(-0.12, 0.09, 0.17) * e
			p[J.FACE].z = answer
		5:   # trace a route in the air, glance back at the listener
			var arc := Anim.seg(c, 0.23, 0.66)
			p[J.TGT_L] = p[J.TGT_L].lerp(Vector3(0.013 + 0.19 * arc, 0.255 + sin(arc * PI) * 0.05, 0.151), e)
			p[J.CHEST].y = (arc - 0.4) * e * 0.36
			p[J.HEAD].y = Anim.hill(c, 0.18, 0.44, 0.6, 0.78) * 0.48
			p[J.HEAD].x = 0.11 * Anim.bump(c, 0.7, 0.91)
		_:   # hand on the heart, a little shake of the head
			p[J.TGT_L] = p[J.TGT_L].lerp(Vector3(0.028, 0.248, 0.098), e)
			p[J.CHEST].y = -0.1 * e
			p[J.HEAD] = Vector3(0.05 * e, sin(t * 6.0) * 0.12 * e, -0.1 * e)
	Anim.talk(p, t)

static func _listen(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_stand(p, t + 1.3)
	var n := int(t / 3.2)
	var c := (t - n * 3.2) / 3.2
	var e := Anim.hill(c, 0.1, 0.25, 0.75, 0.92)
	if r.female or r.seed % 2 == 0:
		Anim.hand(p, R, Vector3(-0.012, 0.195, 0.114), CHEST, 0.35)
		Anim.hand(p, L, Vector3(0.02, 0.19, 0.106), CHEST, 0.35)
	else:
		Anim.hand(p, L, Vector3(0.11, 0.182, 0.044), CHEST, 1.0)
	p[J.HEAD] = Vector3(0.02, 0, -0.07)
	match int(r.rnd(n + 70) * 4.0):
		0:   # nods: yes, yes
			p[J.HEAD].x += absf(sin(c * PI * 5.0)) * 0.17 * e
			p[J.EXPR].x = 1.0
		1:   # chin in hand, thinking it over
			Anim.reach(p, R, Vector3(-0.022, 0.332, 0.14), e, HEAD, 0.3)
			p[J.HEAD] += Vector3(0.04, 0.12, 0.13) * e
			p[J.FACE].z = -0.6 * e
		3:   # lean closer, then answer with a small double nod
			var nod := Anim.bump(c, 0.52, 0.66) + 0.6 * Anim.bump(c, 0.69, 0.81)
			p[J.CHEST] += Vector3(0.15, -0.14, 0.08) * e
			p[J.HEAD] += Vector3(-0.1 * e + 0.2 * nod, 0.22 * e, -0.1 * e)
			p[J.FACE].z = 0.8 * e
			p[J.EXPR].x = 1.0
		_:   # oh? leans back in surprise
			var q := Anim.hill(c, 0.35, 0.45, 0.7, 0.9)
			p[J.CHEST].x = -0.12 * q + 0.08 * e
			p[J.HEAD].x -= 0.1 * q
			p[J.FACE] = Vector3(0, q * 0.8, q)
			p[J.EXPR].x = 3.0 if q > 0.4 else 1.0

static func _laugh(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_stand(p, t)
	var e := 0.55 + 0.45 * sin(t * TAU / 2.4 - 0.9)   # swells and ebbs
	var sh := absf(sin(t * 11.0)) * e
	p[J.HIPS].y -= 0.006 + sh * 0.006
	if (int(t / 4.8) + r.seed) % 2 == 0:   # holding the belly, head thrown back
		p[J.CHEST].x = -0.2 * e + sh * 0.07
		p[J.HEAD] = Vector3(-0.3 * e + sh * 0.06, 0, 0.09 * sin(t * 1.3))
		Anim.hand(p, L, Vector3(0.028, 0.195, 0.112), CHEST, 0.55)
		Anim.hand(p, R, Vector3(-0.03, 0.182, 0.114), CHEST, 0.55)
	else:                                  # doubled up, slapping a knee
		var slap := absf(sin(t * 5.5))
		p[J.CHEST].x = 0.3 * e + sh * 0.06
		p[J.HIPR].x = 0.12 * e
		p[J.HEAD] = Vector3(-0.36 * e + sh * 0.05, 0.12, 0.1)
		Anim.hand(p, L, Vector3(0.025, 0.2, 0.112), CHEST, 0.5)
		Anim.hand(p, R, Vector3(-0.075, 0.115 + slap * 0.075, 0.125), ROOT, 0.4)
	p[J.FACE].y = 0.45 + sh * 0.55

static func _wave(p: PackedVector3Array, _r: Anim.Rig, t: float, _k: float) -> void:
	_stand(p, t)
	var w := sin(t * TAU / 0.8)
	p[J.CHEST] += Vector3(-0.05, 0.1, -0.1)
	p[J.HEAD] = Vector3(-0.08, 0, 0.12 + w * 0.03)
	Anim.hand(p, R, Vector3(-0.21 + w * 0.032, 0.445, 0.05), CHEST, 0.25)
	p[J.HND_R] = Vector3(-0.2, 0, -w * 0.5)
	p[J.HIPS].y += absf(w) * 0.003
	Anim.arm(p, L, 0.1, 0.22, 0.0, 0.3)

## Everyone greets in the way of their own people.
static func _greet(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph
	p[J.LEG_L] = Vector3(0, 0.15, 0.05)
	p[J.LEG_R] = Vector3(0, 0.15, 0.05)
	match r.way:
		1:   # salam: both hands reach out, then the right touches the heart
			var give := Anim.hill(c, 0.06, 0.24, 0.42, 0.54)
			var heart := Anim.hill(c, 0.44, 0.58, 0.84, 0.98)
			Anim.reach(p, R, Vector3(-0.03, 0.25, 0.21), give, CHEST, 0.2)
			Anim.reach(p, L, Vector3(0.018, 0.238, 0.205), give, CHEST, 0.2)
			p[J.CHEST].x = 0.2 * give + 0.12 * heart
			if heart > give:
				Anim.reach(p, R, Vector3(0.012, 0.248, 0.1), heart, CHEST, 0.45)
				p[J.IK_L].x = 0.0
			p[J.HEAD].x = -0.06 * give + 0.1 * heart
			p[J.FACE].x = heart * 0.8
		2:   # gongshou: fist in palm, a bow, the hands dip twice
			var e := Anim.hill(c, 0.06, 0.22, 0.82, 0.98)
			var bow := Anim.hill(c, 0.24, 0.42, 0.62, 0.8)
			var dip := sin(clampf((c - 0.34) / 0.3, 0.0, 1.0) * TAU * 2.0) * 0.014
			Anim.reach(p, R, Vector3(-0.012, 0.268 + dip, 0.142), e, CHEST, 0.6)
			Anim.reach(p, L, Vector3(0.016, 0.266 + dip, 0.152), e, CHEST, 0.6)
			p[J.HIPR].x = 0.14 * bow
			p[J.HIPS].z = -0.014 * bow
			p[J.CHEST].x = 0.27 * bow
			p[J.HEAD].x = 0.06 * bow
			p[J.FACE].x = bow * 0.7
		3:   # vanakkam: palms together at the chest, head bowed
			var e := Anim.hill(c, 0.06, 0.24, 0.82, 0.98)
			var bow := Anim.hill(c, 0.28, 0.44, 0.64, 0.82)
			Anim.reach(p, BOTH, Vector3(0.0165, 0.272, 0.13), e, CHEST, 0.95)
			Anim.palm(p, BOTH, Vector3(-0.5, 0, 0) * e)
			p[J.CHEST].x = 0.12 * bow
			p[J.HEAD].x = 0.2 * bow
			p[J.FACE].x = bow
		_:   # a hand raised and a friendly nod
			var e := Anim.hill(c, 0.06, 0.24, 0.66, 0.86)
			Anim.reach(p, R, Vector3(-0.185, 0.36, 0.09), e, CHEST, 0.25)
			p[J.HND_R] = Vector3(-0.3, 0, sin(t * 9.0) * 0.25) * e
			p[J.HEAD].x = Anim.bump(c, 0.3, 0.55) * 0.3 - 0.06 * e
			p[J.CHEST].x = Anim.bump(c, 0.3, 0.6) * 0.12
	if p[J.IK_L].x == 0.0:
		p[J.ARM_L].x = 0.05

static func _eat(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	# On the floor or a stool, with a banana leaf or a bowl in hand.
	var stool := r.sit == Anim.STOOL
	Anim.seat(p, r.sit if r.sit >= 0 and not (r.sit == Anim.CROSSED and r.skirt and r.female) else (Anim.SIDE if r.skirt and r.female else Anim.CROSSED))
	var c := r.ph
	var plate := Vector3(0.0, 0.004, 0.185) if not stool else Vector3(0.0, 0.135, 0.17)
	var up := Anim.hill(c, 0.3, 0.44, 0.54, 0.68)
	var mix := sin(t * 10.0) * (1.0 - up) * 0.012
	var yaw := p[J.HIPR].y + p[J.CHEST].y
	p[J.PROP_P] = plate
	p[J.CHEST] += Vector3(0.3 - up * 0.16, 0, 0.03)
	p[J.HEAD] = Vector3(0.12 - up * 0.12, -yaw, 0)
	if r.bowl:
		# The dish stays level in the left palm. Solve the right hand from the
		# tips of the chopsticks so each bite reaches the lips on either seat.
		p[J.CHEST].x = 0.14
		p[J.HEAD].x = 0.09 * (1.0 - up)
		var bowl := Vector3(0.044, 0.244 + p[J.HIPS].y + up * 0.018, 0.144)
		var lip := Vector3(-0.009, 0.36 + p[J.HIPS].y, 0.154)
		var bite := (bowl + Vector3(-0.012 + mix, 0.055, 0.0)).lerp(lip, up)
		var roll := lerpf(-0.62, 0.49, up)
		Anim.hand(p, L, bowl, ROOT, 0.38)
		Anim.hand(p, R, bite - Vector3(cos(roll), sin(roll), 0.0) * 0.08, ROOT, 0.33)
		p[J.ITEM_R].z = roll
	else:
		Anim.hand(p, L, Vector3(0.092, 0.128, 0.09), HIPS, 0.4)
		# from the leaf to the mouth: the target rides up on the figure's own head
		var mouth := Vector3(-0.012, 0.335 + p[J.HIPS].y + 0.02, 0.2)
		Anim.hand(p, R, (plate + Vector3(-0.022 + mix, 0.05, -0.01 - absf(mix))).lerp(mouth, up) + Vector3(0, 0, up * (1.0 - up) * 0.09), ROOT, 0.25)
		p[J.HND_R] = Vector3(0.5 - up * 0.6, 0, 0)
	# opens wide, then chews with full cheeks
	if up > 0.35 and c < 0.5:
		p[J.EXPR].x = 2.0
		p[J.FACE].y = smoothstep(0.35, 0.9, up)
	elif c > 0.54 or c < 0.2:
		p[J.EXPR].x = 0.0 if sin(t * 13.0) > 0.0 else 1.0
		p[J.HEAD].x += absf(sin(t * 6.5)) * 0.035
		p[J.FACE].x = 0.9 if c > 0.58 and c < 0.8 else 0.0

static func _drink(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_stand(p, t)
	var c := r.ph
	var up := Anim.hill(c, 0.18, 0.32, 0.56, 0.68)
	var blow := Anim.bump(c, 0.02, 0.2)
	Anim.hand(p, R, Vector3(-0.05, 0.235, 0.125), CHEST, 0.35)
	Anim.hand(p, L, Vector3(0.022, 0.215, 0.12), CHEST, 0.35)
	if up > 0.0:
		p[J.TGT_R] = p[J.TGT_R].lerp(Vector3(-0.022, 0.338, 0.17), up)
		p[J.IK_R] = Vector3(1.0, HEAD, 0.45)
		p[J.TGT_L] = p[J.TGT_L].lerp(Vector3(0.02, 0.26, 0.12), up)
	p[J.ITEM_R] = Vector3(-0.95 * smoothstep(0.5, 1.0, up), 0, 0)
	p[J.HEAD] = Vector3(0.1 - up * 0.34, 0, 0.0)
	p[J.CHEST].x = 0.05 - up * 0.1
	p[J.FACE].x = smoothstep(0.6, 1.0, up)
	p[J.EXPR].x = 3.0 if blow > 0.2 or up > 0.3 else 1.0
	p[J.FACE].y = 0.1
	var ah := Anim.hill(c, 0.7, 0.76, 0.86, 0.95)   # ahh!
	if ah > 0.2:
		p[J.EXPR].x = 2.0
		p[J.FACE] = Vector3(0.7 * ah, ah * 0.8, ah)
		p[J.CHEST].x -= ah * 0.08

static func _cheer(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph   # crouch, leap, land
	var air := Anim.bump(c, 0.26, 0.82)
	var sq := Anim.bump(c, 0.0, 0.28) + Anim.bump(c, 0.8, 1.0) * 0.8
	p[J.HIPS] = Vector3(0, air * 0.075 - sq * 0.026, 0)
	p[J.HIPR] = Vector3(sq * 0.1, sin(t * 2.2) * 0.12, 0)
	p[J.CHEST] = Vector3(sq * 0.2 - air * 0.14, 0, sin(t * 4.4) * 0.05)
	p[J.HEAD] = Vector3(-0.16 * air + sq * 0.05, 0, sin(t * 4.4) * 0.1)
	var ft := Vector3(air * 0.022, air * 0.062, -air * 0.028)
	Anim.foot(p, BOTH, ft, air * 0.8, 0.2, 0.3)
	Anim.hand(p, BOTH, Vector3(0.175, 0.455 - sq * 0.07 + air * 0.02, 0.03), CHEST, 0.3)
	p[J.TGT_R].y += sin(t * 9.0) * 0.012
	p[J.TGT_R].x -= 0.05 * r.hangs[0]   # (a basket swung beside the head)
	p[J.ITEM_R] = Vector3(0.0, 0, 0.2)
	p[J.FACE].y = 0.6 + air * 0.4

static func _clap(p: PackedVector3Array, _r: Anim.Rig, t: float, _k: float) -> void:
	_stand(p, t)
	var b := absf(sin(t * TAU / 0.9))   # two claps a cycle
	var w := 0.016 + b * 0.09
	Anim.hand(p, BOTH, Vector3(w, 0.285 + b * 0.015, 0.14), CHEST, 0.35)
	p[J.HIPS].y -= (1.0 - b) * 0.006
	p[J.CHEST].x = 0.04 - b * 0.05
	p[J.HEAD] = Vector3((1.0 - b) * 0.08 - 0.04, 0, sin(t * TAU / 1.8) * 0.12)
	p[J.EXPR].x = 5.0 if sin(t * 1.7) > 0.0 else 1.0
	p[J.FACE].y = 0.5

static func _point(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_stand(p, t)
	var c := r.ph
	var e := Anim.hill(c, 0.05, 0.2, 0.82, 0.97)
	var jab := Anim.bump(c, 0.28, 0.4) + Anim.bump(c, 0.46, 0.58)
	Anim.arm(p, L, 0.1, 0.2, 0.0, 0.3)
	Anim.reach(p, R, Vector3(-0.215, 0.35, 0.125 + jab * 0.03), e, CHEST, 0.15)
	p[J.CHEST] += Vector3(0.05, 0.22, 0) * e
	p[J.HEAD] = Vector3(-0.04, (-0.42 if c < 0.62 else 0.0) * e, 0.0)
	p[J.HIPS].z += 0.008 * e
	Anim.talk(p, t)

## Watching fireworks: head back, mouth open, every so often an arm shoots up to point.
static func _look_up(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_stand(p, t)
	var n := int(t / 2.5)
	var c := (t - n * 2.5) / 2.5
	var wow := Anim.hill(c, 0.04, 0.12, 0.35, 0.8)
	var way := r.rnd(n + 90) - 0.5
	p[J.CHEST].x = -0.14 - wow * 0.06
	p[J.HEAD] = Vector3(-0.42 - wow * 0.08, way * 0.7, way * 0.12)
	p[J.HIPS].y += Anim.bump(c, 0.03, 0.18) * 0.008
	Anim.hand(p, L, Vector3(0.026, 0.24, 0.115), CHEST, 0.4)
	Anim.hand(p, R, Vector3(-0.018, 0.232, 0.118), CHEST, 0.4)
	if (n + r.seed) % 2 == 0:   # there!
		var e := Anim.hill(c, 0.06, 0.16, 0.7, 0.92)
		p[J.TGT_R] = p[J.TGT_R].lerp(Vector3(-0.2 + way * 0.05, 0.44, 0.1), e)
		p[J.CHEST].y = way * 0.3
	p[J.EXPR].x = 3.0 if wow > 0.3 else 5.0
	p[J.FACE].y = 0.5 + wow * 0.5

static func _mourn(p: PackedVector3Array, _r: Anim.Rig, t: float, _k: float) -> void:
	var b := sin(t * 1.5)
	var c := fposmod(t, 6.0)
	p[J.HIPS] = Vector3(sin(t * 0.5) * 0.005, -0.006, 0)
	p[J.CHEST] = Vector3(0.17 + b * 0.02, 0, 0)
	p[J.HEAD] = Vector3(0.3 + b * 0.02, sin(t * 0.4) * 0.06, 0.05)
	Anim.hand(p, R, Vector3(-0.012, 0.188, 0.116), CHEST, 0.3)
	Anim.hand(p, L, Vector3(0.02, 0.182, 0.108), CHEST, 0.3)
	var wipe := Anim.hill(c, 3.2, 3.9, 4.7, 5.4)   # dabs at an eye
	if wipe > 0.0:
		p[J.TGT_L] = p[J.TGT_L].lerp(Vector3(0.05, 0.4 + sin(t * 8.0) * 0.006, 0.165), wipe)
		p[J.IK_L] = Vector3(1.0, HEAD if wipe > 0.5 else CHEST, 0.35)
	var sob := Anim.bump(c, 4.0, 4.3) + Anim.bump(c, 4.35, 4.65)
	p[J.CHEST].x += sob * 0.06
	p[J.FACE].x = 0.55 + 0.45 * maxf(wipe, smoothstep(0.2, 0.6, b))

# ---------- work ----------

static func _work(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var tool := r.ids[0]
	if tool == "hoe" or tool == "pick" or tool == "parang" or tool == "spear":
		_dig(p, r, tool)
	else:
		_busy(p, r, t)

## Swinging a hoe, a pick or a blade: slow lift, a breath at the top, the drop, the bite, a drag back.
static func _dig(p: PackedVector3Array, r: Anim.Rig, tool: String) -> void:
	var c := r.ph
	var up := Anim.hill(c, 0.02, 0.4, 0.5, 0.61)
	var hit := Anim.hill(c, 0.5, 0.61, 0.78, 1.0)
	var bite := Anim.bump(c, 0.61, 0.74)
	var drag := Anim.hill(c, 0.66, 0.8, 0.86, 1.0)
	# a wide stance, weight rocking from the back foot to the front
	var s := 0.8 if r.skirt else 1.0
	p[J.FOOT_L] = Vector3(0.008, 0, 0.046 * s)
	p[J.FOOT_R] = Vector3(-0.012, up * 0.004, -0.04 * s)
	p[J.LEG_L] = Vector3(0, 0.15, 0.1)
	p[J.LEG_R] = Vector3(up * 0.3, 0.45, 0.15)
	p[J.HIPS] = Vector3(0, -0.014 - hit * 0.012 + up * 0.006, hit * 0.018 - up * 0.014 - drag * 0.012)
	p[J.HIPR] = Vector3(0.05 + hit * 0.12, -up * 0.2 + hit * 0.06, 0)
	p[J.CHEST] = Vector3(0.12 - up * 0.34 + hit * 0.34 - bite * 0.07, -up * 0.22 + hit * 0.1, up * 0.06)
	p[J.HEAD] = Vector3(0.08 + up * 0.14 - hit * 0.12 + bite * 0.1, up * 0.25, 0)
	var top := Vector3(-0.165, 0.375, 0.085)
	var low := Vector3(-0.045, 0.175 - bite * 0.004, 0.155 - drag * 0.035)
	var mid := Vector3(-0.09, 0.225, 0.135)
	var at := mid.lerp(top, up).lerp(low, hit)
	var turn := Vector3(0.7, 0.1, 0).lerp(Vector3(-0.75, 0.0, 0.3), up).lerp(Vector3(1.27 + bite * 0.06 - drag * 0.1, 0.12, 0), hit)
	if tool == "hoe" or tool == "pick":
		Anim.tool(p, at, turn, -0.085, CHEST, 0.35)
	else:
		Anim.hand(p, R, at, CHEST, 0.3)
		p[J.ITEM_R] = turn
		Anim.arm(p, L, 0.5 - hit * 0.3, 0.5, 0.0, 0.7)
	p[J.FACE] = Vector3(0.1 + bite, bite * 0.6, -0.3)
	p[J.EXPR].x = 4.0 if bite > 0.2 else 0.0

## Handwork at waist height for those with no tool: sorting, kneading, counting, a look at the result.
static func _busy(p: PackedVector3Array, r: Anim.Rig, t: float) -> void:
	_stand(p, t)
	var c := fposmod(t, 4.5)
	var show := Anim.hill(c, 3.0, 3.4, 4.0, 4.4)
	var a := t * 5.5
	p[J.CHEST].x = 0.2 - show * 0.16 + sin(a) * 0.02
	p[J.CHEST].y = sin(a * 0.5) * 0.08
	p[J.HEAD] = Vector3(0.24 - show * 0.2, sin(t * 0.9) * 0.1, show * 0.14)
	Anim.hand(p, R, Vector3(-0.042 + cos(a) * 0.02, 0.2 + sin(a) * 0.012 + show * 0.055, 0.132 + sin(a) * 0.012), CHEST, 0.45)
	Anim.hand(p, L, Vector3(0.042 + cos(a) * 0.02, 0.2 - sin(a) * 0.012 + show * 0.055, 0.132 - sin(a) * 0.012), CHEST, 0.45)
	p[J.ITEM_R] = Vector3(0.5, 0, -0.4)
	if show > 0.5:
		p[J.EXPR].x = 1.0
		p[J.FACE] = Vector3(0, 0, 0.6)
	if r.rest == "fan":
		p[J.ITEM_R] = Vector3(1.2, 0, 0)

static func _harvest(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	# grasp a bunch, two pulls of the sickle, straighten and lift it to look
	var c := r.ph
	var rise := Anim.hill(c, 0.56, 0.7, 0.84, 1.0)
	var grab := Anim.hill(c, 0.02, 0.14, 0.95, 1.0)
	var cut := sin(clampf((c - 0.16) / 0.38, 0.0, 1.0) * TAU * 2.0)
	var s := 0.8 if r.skirt else 1.0
	p[J.FOOT_L] = Vector3(0.012, 0, 0.04 * s)
	p[J.FOOT_R] = Vector3(-0.016, 0, -0.032 * s)
	p[J.LEG_L] = Vector3(0, 0.2, 0.25)
	p[J.LEG_R] = Vector3(0.1, 0.4, 0.25)
	p[J.HIPS] = Vector3(0.004, -0.03 + rise * 0.022, -0.02 + rise * 0.012)
	p[J.HIPR] = Vector3(0.34 - rise * 0.3, 0, 0)
	p[J.CHEST] = Vector3(0.46 - rise * 0.4, cut * 0.1 + rise * 0.12, 0)
	p[J.HEAD] = Vector3(-0.32 + rise * 0.24, rise * 0.22, rise * 0.1)
	Anim.hand(p, L, Vector3(0.055, 0.075, 0.2).lerp(Vector3(0.1, 0.3, 0.165), rise), ROOT, 0.25)
	p[J.ITEM_L] = Vector3(0.1, 0, 0).lerp(Vector3(-0.1, 0.3, -0.3), rise)
	Anim.hand(p, R, Vector3(-0.055 + cut * 0.05, 0.06, 0.165 - cut * 0.02).lerp(Vector3(-0.13, 0.175, 0.08), rise), ROOT, 0.35)
	p[J.ITEM_R] = Vector3(1.35, 0.55 + cut * 0.5, 0).lerp(Vector3(0.5, 0, 0.2), rise)
	r.show("l", "padi_cut" if grab > 0.0 and c > 0.3 else "")
	if rise > 0.5:
		p[J.EXPR].x = 1.0
		p[J.FACE] = Vector3(0, 0, 0.5)

## Fishing with the player's hand on the line (Walk): the rig's cue says how much of a bite (x), of the pull (y) and
## of holding the catch up (z) there is; with none of them it is the patient wait.
static func _angle(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var nib := r.cue.x
	var strike := r.cue.y
	var up := r.cue.z
	var b := sin(t * 1.6)
	p[J.FOOT_L] = Vector3(0.004, 0, 0.026)
	p[J.FOOT_R] = Vector3(-0.008, 0, -0.022)
	p[J.LEG_R] = Vector3(0, 0.4, 0.1)
	p[J.HIPS] = Vector3(b * 0.004, -0.006 - nib * 0.01, nib * 0.008 - strike * 0.024)
	p[J.CHEST] = Vector3(0.06 + nib * 0.14 - strike * 0.42 - up * 0.12, -strike * 0.1, 0)
	p[J.HEAD] = Vector3(0.1 - nib * 0.05 + strike * 0.25 - up * 0.22, b * 0.05 * (1.0 - nib), 0)
	var tw := sin(t * 34.0) * 0.035 * nib
	var pitch := 0.95 + b * 0.03 + tw - strike * 0.75 - up * 0.6
	Anim.tool(p, Vector3(-0.045, 0.215 + strike * 0.07 + up * 0.05, 0.125), Vector3(pitch, 0, 0), -0.075, CHEST, 0.35)
	if up > 0.5:
		p[J.FACE] = Vector3(0.6, 0.2, 0.0)

static func _fish(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	# drowsy patience, a nibble, the strike, and nothing on the hook
	var c := t - int(t / 7.0) * 7.0
	var nib := Anim.hill(c, 3.6, 3.8, 4.5, 4.7)
	var strike := Anim.hill(c, 4.7, 4.88, 5.3, 6.1)
	var sad := Anim.hill(c, 5.3, 5.6, 6.2, 6.8)
	var doze := Anim.hill(c, 0.8, 2.2, 3.4, 3.6)
	var b := sin(t * 1.6)
	p[J.FOOT_L] = Vector3(0.004, 0, 0.026)
	p[J.FOOT_R] = Vector3(-0.008, 0, -0.022)
	p[J.LEG_R] = Vector3(0, 0.4, 0.1)
	p[J.HIPS] = Vector3(b * 0.004, -0.006 - nib * 0.01, nib * 0.008 - strike * 0.024)
	p[J.CHEST] = Vector3(0.06 + doze * 0.08 + nib * 0.14 - strike * 0.42, -strike * 0.1, 0)
	p[J.HEAD] = Vector3(0.1 + doze * 0.12 + absf(sin(t * 0.9)) * doze * 0.06 - nib * 0.05 + strike * 0.25, b * 0.05, sad * 0.1)
	var tw := sin(t * 34.0) * 0.03 * nib
	var pitch := 0.95 + b * 0.03 + tw - strike * 0.75
	Anim.tool(p, Vector3(-0.045, 0.215 + strike * 0.07, 0.125), Vector3(pitch, 0, 0), -0.075, CHEST, 0.35)
	if r.ids[0] != "rod_cast":
		p[J.ITEM_R].x = 0.4
	p[J.FACE] = Vector3(maxf(0.62 * doze, 0.2) * (1.0 - nib) * (1.0 - strike), 0.6 * strike, nib)
	p[J.EXPR] = Vector3(0, 0, 0)
	if nib > 0.4:
		p[J.EXPR].x = 3.0
	elif strike > 0.4 and c < 5.3:
		p[J.EXPR].x = 5.0
	elif sad > 0.4:
		p[J.EXPR] = Vector3(4, 0, 0.9)

## Wind up, step through, let go half a second in, follow through. The thrown weapon is out of the hand for a while.
static func _throw(p: PackedVector3Array, r: Anim.Rig, _t: float, k: float) -> void:
	var c := fposmod(k, 1.1)
	var wind := Anim.hill(c, 0.0, 0.26, 0.34, 0.48)
	var rel := Anim.hill(c, 0.34, 0.5, 0.75, 1.1)
	p[J.HIPS] = Vector3(0, -0.012 - rel * 0.012, -wind * 0.02 + rel * 0.034)
	p[J.HIPR] = Vector3(rel * 0.08, -wind * 0.4 + rel * 0.2, 0)
	p[J.CHEST] = Vector3(-wind * 0.2 + rel * 0.38, -wind * 0.45 + rel * 0.5, 0)
	p[J.HEAD] = Vector3(wind * 0.1 - rel * 0.2, wind * 0.75 - rel * 0.55, 0)
	p[J.FOOT_L] = Vector3(0, Anim.bump(c, 0.1, 0.4) * 0.03, 0.02 + wind * 0.02 + rel * 0.05)
	p[J.FOOT_R] = Vector3(-0.01, 0, -0.04)
	p[J.LEG_R] = Vector3(rel * 0.8, 0.4, 0.1)
	Anim.hand(p, R, Vector3(-0.14, 0.25, 0.06).lerp(Vector3(-0.2, 0.4, -0.05), wind).lerp(Vector3(-0.05, 0.26, 0.2), rel), CHEST, 0.3)
	p[J.ITEM_R] = Vector3(1.4 + rel * 0.35 - p[J.CHEST].x, wind * 0.75 - rel * 0.6, 0)
	Anim.hand(p, L, Vector3(0.09, 0.24, 0.12).lerp(Vector3(0.06, 0.33, 0.19), wind).lerp(Vector3(0.17, 0.2, -0.04), rel), CHEST, 0.3)
	p[J.FACE] = Vector3(0, rel * 0.7, -0.6)
	p[J.EXPR] = Vector3(2 if rel > 0.3 else 0, 0, -0.8)
	if c > 0.48 and r.ids[0] != "":
		p[J.ITEM_R] = Vector3(0, 0, 0)
		r.show("r", "")
	elif c < 0.4 and r.ids[0] == "":
		r.show("r", r.own)

## A musket brought up to the shoulder, held on the mark, fired (at 0.74 s: Fight.CONTACT) and taken down again.
## The left foot goes forward and the body turns side-on; the shot kicks the shoulder back.
static func _shoot(p: PackedVector3Array, r: Anim.Rig, _t: float, k: float) -> void:
	var c := fposmod(k, 1.3)
	var up := Anim.hill(c, 0.0, 0.34, 1.05, 1.3)
	var kick := Anim.hill(c, 0.74, 0.78, 0.84, 1.02)
	p[J.HIPS] = Vector3(0, -0.012 * up, -0.012 * kick)
	p[J.HIPR] = Vector3(0, -0.3 * up, 0)
	p[J.CHEST] = Vector3(0.05 * up - 0.14 * kick, -0.25 * up, 0)
	p[J.HEAD] = Vector3(0.06 * up, 0.5 * up, -0.14 * up)
	p[J.FOOT_L] = Vector3(0.005, 0, 0.055 * up)
	p[J.FOOT_R] = Vector3(-0.012, 0, -0.045 * up)
	p[J.LEG_R] = Vector3(0, 0.5 * up, 0)
	Anim.hand(p, R, Vector3(-0.14, 0.25, 0.06).lerp(Vector3(-0.085, 0.335, 0.06 - 0.03 * kick), up), CHEST, 0.3)
	p[J.ITEM_R] = Vector3((PI * 0.5 - 0.1 * kick) * up, 0.5 * up, 0)
	Anim.hand(p, L, Vector3(0.09, 0.24, 0.12).lerp(Vector3(0.07, 0.345, 0.2 - 0.03 * kick), up), CHEST, 0.3)
	p[J.FACE] = Vector3(0, 0, -0.5 * up)
	p[J.EXPR] = Vector3(2 if kick > 0.2 else 0, 0, -0.6 * up)

# Silat as key poses: guard, langkah step, bunga hand flourish, keris thrust, turn-away, high kick, low sweep,
# open-armed rise, sembah salute, back to guard.
const SILAT := [
	[0.0, {J.HIPS: Vector3(0.008, -0.03, 0), J.HIPR: Vector3(0, 0.25, 0), J.CHEST: Vector3(0.08, 0.15, 0), J.HEAD: Vector3(0, -0.38, 0), J.ARM_L: Vector3(1.55, 0.1, 0.25), J.ELB_L: Vector3(0.7, 0, 0), J.ARM_R: Vector3(0.55, 0, 0.6), J.ELB_R: Vector3(1.2, 0, 0), J.FOOT_L: Vector3(0.012, 0, 0.055), J.LEG_L: Vector3(0, 0.1, 0.4), J.FOOT_R: Vector3(-0.022, 0, -0.05), J.LEG_R: Vector3(0, 0.6, 0.45), J.ITEM_R: Vector3(0.75, 0, 0)}],
	[0.6, {J.HIPS: Vector3(0.012, -0.036, 0.004), J.HIPR: Vector3(0, 0.28, 0), J.CHEST: Vector3(0.1, 0.18, 0), J.HEAD: Vector3(0, -0.42, 0), J.ARM_L: Vector3(1.7, 0.1, 0.3), J.ELB_L: Vector3(0.5, 0, 0), J.HND_L: Vector3(-0.9, 0, 0), J.ARM_R: Vector3(0.6, 0, 0.7), J.ELB_R: Vector3(1.3, 0, 0), J.FOOT_L: Vector3(0.012, 0, 0.055), J.LEG_L: Vector3(0, 0.1, 0.4), J.FOOT_R: Vector3(-0.022, 0, -0.05), J.LEG_R: Vector3(0, 0.6, 0.45), J.ITEM_R: Vector3(0.65, 0, 0)}],
	[1.05, {J.HIPS: Vector3(0.022, -0.018, 0.01), J.HIPR: Vector3(0, -0.2, 0), J.CHEST: Vector3(0.0, -0.2, 0), J.HEAD: Vector3(0, 0.3, 0), J.ARM_L: Vector3(0.6, 0, 1.0), J.ELB_L: Vector3(0.5, 0, 0), J.ARM_R: Vector3(2.3, 0, 0.4), J.ELB_R: Vector3(0.7, 0, 0), J.HND_R: Vector3(-0.6, 0, 0), J.FOOT_L: Vector3(0.012, 0, 0.03), J.LEG_L: Vector3(0, 0.3, 0.3), J.FOOT_R: Vector3(-0.01, 0.05, 0.05), J.LEG_R: Vector3(0.6, 0.2, 0.3), J.ITEM_R: Vector3(0.1, 0, 0)}],
	[1.5, {J.HIPS: Vector3(-0.01, -0.038, 0.012), J.HIPR: Vector3(0, -0.35, 0), J.CHEST: Vector3(0.12, -0.25, 0), J.HEAD: Vector3(0, 0.5, 0), J.ARM_L: Vector3(1.3, 0.7, 0.15), J.ELB_L: Vector3(1.3, 0, 0), J.HND_L: Vector3(-0.8, 0, 0), J.ARM_R: Vector3(1.2, 0, 0.9), J.ELB_R: Vector3(0.9, 0, 0), J.FOOT_L: Vector3(0.014, 0, -0.055), J.LEG_L: Vector3(0.1, 0.6, 0.4), J.FOOT_R: Vector3(-0.012, 0, 0.055), J.LEG_R: Vector3(0, 0.1, 0.4), J.ITEM_R: Vector3(0.5, 0, 0)}],
	[1.9, {J.HIPS: Vector3(0, -0.032, -0.016), J.HIPR: Vector3(0, -0.45, 0), J.CHEST: Vector3(-0.08, -0.35, 0), J.HEAD: Vector3(0, 0.65, 0), J.ARM_L: Vector3(1.4, 0.2, 0.3), J.ELB_L: Vector3(0.7, 0, 0), J.ARM_R: Vector3(-0.35, 0, 0.45), J.ELB_R: Vector3(1.7, 0, 0), J.FOOT_L: Vector3(0.014, 0, -0.05), J.LEG_L: Vector3(0.0, 0.6, 0.4), J.FOOT_R: Vector3(-0.012, 0, 0.05), J.LEG_R: Vector3(0, 0.1, 0.3), J.ITEM_R: Vector3(1.2, 0, 0)}],
	[2.1, {J.HIPS: Vector3(0, -0.042, 0.035), J.HIPR: Vector3(0.1, 0.25, 0), J.CHEST: Vector3(0.22, 0.35, 0), J.HEAD: Vector3(-0.15, -0.55, 0), J.ARM_L: Vector3(-0.5, 0, 0.8), J.ELB_L: Vector3(0.4, 0, 0), J.ARM_R: Vector3(1.6, 0.35, 0.0), J.ELB_R: Vector3(0.05, 0, 0), J.FOOT_L: Vector3(0.012, 0, -0.065), J.LEG_L: Vector3(0.6, 0.5, 0.2), J.FOOT_R: Vector3(-0.008, 0, 0.085), J.LEG_R: Vector3(0, 0, 0.3), J.ITEM_R: Vector3(1.5, -0.4, 0), J.EXPR: Vector3(2, 0, -1), J.FACE: Vector3(0, 0.9, -0.7)}],
	[2.55, {J.HIPS: Vector3(0, -0.045, 0.038), J.HIPR: Vector3(0.1, 0.27, 0), J.CHEST: Vector3(0.24, 0.37, 0), J.HEAD: Vector3(-0.15, -0.58, 0), J.ARM_L: Vector3(-0.6, 0, 0.9), J.ELB_L: Vector3(0.4, 0, 0), J.ARM_R: Vector3(1.6, 0.35, 0.0), J.ELB_R: Vector3(0.05, 0, 0), J.FOOT_L: Vector3(0.012, 0, -0.065), J.LEG_L: Vector3(0.6, 0.5, 0.2), J.FOOT_R: Vector3(-0.008, 0, 0.085), J.LEG_R: Vector3(0, 0, 0.3), J.ITEM_R: Vector3(1.5, -0.4, 0)}],
	[3.05, {J.HIPS: Vector3(0.024, -0.018, 0.0), J.HIPR: Vector3(0, -0.1, 0), J.CHEST: Vector3(0.12, -0.15, 0), J.HEAD: Vector3(0, 0.15, 0), J.ARM_L: Vector3(1.4, 0, 0.5), J.ELB_L: Vector3(1.0, 0, 0), J.ARM_R: Vector3(1.0, 0, 0.6), J.ELB_R: Vector3(1.3, 0, 0), J.FOOT_L: Vector3(0, 0, 0), J.LEG_L: Vector3(0, 0.3, 0.2), J.FOOT_R: Vector3(-0.008, 0.075, 0.07), J.LEG_R: Vector3(0.5, 0, 0.1), J.ITEM_R: Vector3(0.5, 0, 0)}],
	[3.3, {J.HIPS: Vector3(0.022, -0.004, -0.006), J.HIPR: Vector3(-0.28, -0.1, 0), J.CHEST: Vector3(-0.12, -0.15, 0), J.HEAD: Vector3(0.3, 0.2, 0), J.ARM_L: Vector3(0.9, 0, 0.95), J.ELB_L: Vector3(0.6, 0, 0), J.ARM_R: Vector3(0.35, 0, 1.3), J.ELB_R: Vector3(0.4, 0, 0), J.FOOT_L: Vector3(0, 0, 0), J.LEG_L: Vector3(0, 0.4, 0.05), J.FOOT_R: Vector3(-0.012, 0.135, 0.115), J.LEG_R: Vector3(-1.2, 0, 0), J.ITEM_R: Vector3(0.3, 0, 0), J.EXPR: Vector3(2, 0, -1), J.FACE: Vector3(0, 0.9, -0.7)}],
	[3.55, {J.HIPS: Vector3(0.022, -0.006, -0.006), J.HIPR: Vector3(-0.26, -0.1, 0), J.CHEST: Vector3(-0.1, -0.15, 0), J.HEAD: Vector3(0.3, 0.2, 0), J.ARM_L: Vector3(0.9, 0, 0.95), J.ELB_L: Vector3(0.6, 0, 0), J.ARM_R: Vector3(0.35, 0, 1.3), J.ELB_R: Vector3(0.4, 0, 0), J.FOOT_L: Vector3(0, 0, 0), J.LEG_L: Vector3(0, 0.4, 0.05), J.FOOT_R: Vector3(-0.012, 0.128, 0.112), J.LEG_R: Vector3(-1.2, 0, 0), J.ITEM_R: Vector3(0.3, 0, 0)}],
	[4.0, {J.HIPS: Vector3(0.02, -0.066, -0.012), J.HIPR: Vector3(0.2, 0.15, 0), J.CHEST: Vector3(0.2, 0.2, 0), J.HEAD: Vector3(-0.3, -0.3, 0), J.ARM_L: Vector3(1.3, 0, 0.5), J.ELB_L: Vector3(0.8, 0, 0), J.ARM_R: Vector3(0.4, 0, 1.2), J.ELB_R: Vector3(0.6, 0, 0), J.FOOT_L: Vector3(0.02, 0, 0.02), J.LEG_L: Vector3(0.2, 0.3, 0.8), J.FOOT_R: Vector3(-0.08, 0, 0.03), J.LEG_R: Vector3(-0.2, 0.5, 0.2), J.ITEM_R: Vector3(1.4, 0, 0)}],
	[4.6, {J.HIPS: Vector3(0, -0.044, 0), J.HIPR: Vector3(0.05, -0.15, 0), J.CHEST: Vector3(0.08, -0.15, 0), J.HEAD: Vector3(0, 0.2, 0), J.ARM_L: Vector3(0.7, 0, 1.25), J.ELB_L: Vector3(0.7, 0, 0), J.HND_L: Vector3(-0.8, 0, 0), J.ARM_R: Vector3(0.7, 0, 1.25), J.ELB_R: Vector3(0.7, 0, 0), J.FOOT_L: Vector3(0.045, 0, 0), J.LEG_L: Vector3(0, 0.7, 0.8), J.FOOT_R: Vector3(-0.045, 0, 0), J.LEG_R: Vector3(0, 0.7, 0.8), J.ITEM_R: Vector3(0.2, 0, 0)}],
	[5.1, {J.CHEST: Vector3(-0.12, 0, 0), J.HEAD: Vector3(-0.12, 0, 0), J.ARM_L: Vector3(2.6, 0, 0.6), J.ELB_L: Vector3(0.25, 0, 0), J.ARM_R: Vector3(2.6, 0, 0.6), J.ELB_R: Vector3(0.25, 0, 0), J.ITEM_R: Vector3(-0.2, 0, 0)}],
	[5.6, {J.CHEST: Vector3(0.1, 0, 0), J.HEAD: Vector3(0.2, 0, 0), J.TGT_L: Vector3(0.016, 0.275, 0.13), J.IK_L: Vector3(1, 0, 0.8), J.TGT_R: Vector3(-0.016, 0.275, 0.13), J.IK_R: Vector3(1, 0, 0.8), J.FACE: Vector3(1, 0, 0)}],
	[6.0, {J.CHEST: Vector3(0.12, 0, 0), J.HEAD: Vector3(0.22, 0, 0), J.TGT_L: Vector3(0.016, 0.275, 0.13), J.IK_L: Vector3(1, 0, 0.8), J.TGT_R: Vector3(-0.016, 0.275, 0.13), J.IK_R: Vector3(1, 0, 0.8), J.FACE: Vector3(1, 0, 0)}],
	[6.6, {J.HIPS: Vector3(0.008, -0.03, 0), J.HIPR: Vector3(0, 0.25, 0), J.CHEST: Vector3(0.08, 0.15, 0), J.HEAD: Vector3(0, -0.38, 0), J.ARM_L: Vector3(1.55, 0.1, 0.25), J.ELB_L: Vector3(0.7, 0, 0), J.ARM_R: Vector3(0.55, 0, 0.6), J.ELB_R: Vector3(1.2, 0, 0), J.FOOT_L: Vector3(0.012, 0, 0.055), J.LEG_L: Vector3(0, 0.1, 0.4), J.FOOT_R: Vector3(-0.022, 0, -0.05), J.LEG_R: Vector3(0, 0.6, 0.45), J.ITEM_R: Vector3(0.75, 0, 0)}],
]

## A slow roll of the wrists and the weight keeps the holds alive.
static func _silat(p: PackedVector3Array, _r: Anim.Rig, t: float, _k: float) -> void:
	p[J.HIPS].x += sin(t * 2.1) * 0.004
	p[J.ARM_L].z += sin(t * 3.0) * 0.07
	p[J.ARM_R].z += cos(t * 3.0) * 0.07
	p[J.HND_L].x += sin(t * 3.4) * 0.25

static func _attack(p: PackedVector3Array, r: Anim.Rig, _t: float, k: float) -> void:
	var c := fposmod(k / 0.625, 1.0)   # coil, lunge, recover
	var coil := Anim.hill(c, 0.0, 0.25, 0.3, 0.42)
	var hit := Anim.hill(c, 0.3, 0.44, 0.62, 1.0)
	p[J.HIPS] = Vector3(0, -0.024 - hit * 0.016, -coil * 0.018 + hit * 0.042)
	p[J.HIPR] = Vector3(hit * 0.1, -coil * 0.3 + hit * 0.25, 0)
	p[J.CHEST] = Vector3(0.05 - coil * 0.18 + hit * 0.24, -coil * 0.35 + hit * 0.42, 0)
	p[J.HEAD] = Vector3(-hit * 0.12, coil * 0.55 - hit * 0.6, 0)
	p[J.FOOT_L] = Vector3(0.012, 0, -0.045)
	p[J.LEG_L] = Vector3(hit * 0.7, 0.5, 0.3)
	p[J.FOOT_R] = Vector3(-0.01, Anim.bump(c, 0.22, 0.44) * 0.03, 0.03 + hit * 0.055)
	p[J.LEG_R] = Vector3(0, 0.1, 0.3)
	Anim.arm(p, L, 1.1 - hit * 1.3, 0.35 + hit * 0.5, 0.1, 0.9)
	if r.own == "keris" or r.own == "spear" or r.own == "sumpit":   # a thrust
		Anim.hand(p, R, Vector3(-0.13, 0.23, 0.08).lerp(Vector3(-0.15, 0.22, -0.045), coil).lerp(Vector3(-0.05, 0.27, 0.24), hit), CHEST, 0.35)
		p[J.ITEM_R] = Vector3(1.25 - hit * 0.05 + coil * 0.15, coil * 0.4 - hit * 0.45, 0)
	else:                                                         # a chop from above
		Anim.hand(p, R, Vector3(-0.14, 0.26, 0.09).lerp(Vector3(-0.185, 0.42, 0.0), coil).lerp(Vector3(-0.02, 0.21, 0.2), hit), CHEST, 0.3)
		p[J.ITEM_R] = Vector3(0.6, 0, 0.1).lerp(Vector3(-0.6, 0, 0.3), coil).lerp(Vector3(1.35, 0.3, 0), hit)
	p[J.FACE].y = 0.3 + hit * 0.7

# ---------- the mamak stall ----------

const BOARD := 0.292   # height of the stall's work top above the cook's floor

## Roti canai: slap the ball flat, stretch and toss the sheet wider and wider, swing it out, fold it, flick it to the griddle.
static func _roti(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 9.0
	p[J.LEG_L] = Vector3(0, 0.2, 0.1)
	p[J.LEG_R] = Vector3(0, 0.25, 0.1)
	p[J.FOOT_L] = Vector3(0.008, 0, 0.012)
	p[J.FOOT_R] = Vector3(-0.012, 0, -0.012)
	p[J.PROP2_S] = Vector3.ONE * 0.001
	var top := Vector3(0, BOARD, 0.19)
	if c < 1.7:
		# --- pressing: three slaps, the ball gives way
		r.show("prop", "dough")
		var n := int(c / 0.5)
		var q := c - n * 0.5
		var up := Anim.hill(q, 0.02, 0.2, 0.24, 0.32) if n < 3 else 0.0
		var flat := clampf((n + smoothstep(0.26, 0.34, q)) / 3.0, 0.0, 1.0)
		var jig := Anim.bump(q, 0.3, 0.48) if n < 3 else 0.0
		p[J.PROP_P] = top
		p[J.PROP_S] = Vector3(1.0 + flat * 0.75 + jig * 0.12, 1.0 - flat * 0.62 - jig * 0.1, 1.0 + flat * 0.75 + jig * 0.12)
		Anim.hand(p, BOTH, Vector3(0.03 + up * 0.03, BOARD + 0.052 - flat * 0.012 + up * 0.09, 0.19), ROOT, 0.45)
		Anim.palm(p, BOTH, Vector3(-0.9, 0, 0))
		p[J.HIPS] = Vector3(0, -0.004 - (1.0 - up) * 0.007, 0.004)
		p[J.CHEST] = Vector3(0.13 - up * 0.2, 0, 0)
		p[J.HEAD] = Vector3(-0.04 + up * 0.08, 0, 0.05)
		p[J.EXPR].x = 4.0 if jig > 0.2 else 0.0
		return
	r.show("prop", "dough_disc")
	if c < 5.3:
		# --- tossing: scoop, throw, spin, catch; every throw higher and the sheet wider
		var n := int((c - 1.7) / 1.2)
		var q := (c - 1.7) / 1.2 - n
		var big := 0.72 + n * 0.24 + smoothstep(0.25, 0.6, q) * 0.24
		var fly := clampf((q - 0.24) / 0.56, 0.0, 1.0)
		var ht := 4.0 * fly * (1.0 - fly) * (0.13 + n * 0.055)
		var gather := Anim.hill(q, 0.0, 0.13, 0.17, 0.26)
		var throw := Anim.hill(q, 0.17, 0.3, 0.38, 0.62)
		var hold := Vector3(0, 0.36, 0.2)
		var y := hold.y - gather * 0.045 + ht - Anim.bump(q, 0.8, 1.0) * 0.03
		p[J.PROP_P] = Vector3(sin(fly * PI) * 0.02, y, 0.205)
		p[J.PROP_R] = Vector3(0.18 - sin(fly * TAU) * 0.55, -t * 11.0, sin(fly * PI) * 0.35)
		var wob := sin(t * 21.0) * 0.07 * (1.0 - fly * 0.5)
		p[J.PROP_S] = Vector3(big * (1.0 + wob), 1.0 + ht * 5.0, big * (1.0 - wob))
		var hy := hold.y - 0.028 - gather * 0.045 + throw * 0.085 - Anim.bump(q, 0.8, 1.0) * 0.03
		Anim.hand(p, L, Vector3(0.062 + throw * 0.05, hy + 0.012, 0.18), ROOT, 0.4)
		Anim.hand(p, R, Vector3(-0.062 - throw * 0.05, hy - 0.004, 0.18), ROOT, 0.4)
		Anim.palm(p, BOTH, Vector3(-1.1, 0, 0))
		p[J.HIPS] = Vector3(sin(q * TAU) * 0.007, -0.008 - gather * 0.022 + throw * 0.01, 0)
		p[J.CHEST] = Vector3(0.1 + gather * 0.14 - throw * 0.22, sin(q * TAU) * 0.1, 0)
		p[J.HEAD] = Vector3(-0.1 + gather * 0.08 - clampf(ht * 2.4, 0.0, 0.38), sin(q * TAU) * -0.08, 0)
		p[J.LEG_L].x = throw * 0.5
		p[J.LEG_R].x = throw * 0.5
		p[J.FOOT_L].y = throw * 0.01
		p[J.FOOT_R].y = throw * 0.01
		p[J.EXPR].x = 3.0 if fly > 0.05 and fly < 0.9 else 1.0
		p[J.FACE] = Vector3(0, 0.3 + ht * 2.0, 0.9)
		return
	if c < 6.4:
		# --- the flourish: swung round over the shoulder and slapped down paper-thin
		var q := (c - 5.3) / 1.1
		var a := smoothstep(0.05, 0.72, q)
		var ang := a * TAU
		var amp := Anim.hill(q, 0.0, 0.3, 0.5, 0.75)
		var at := Vector3(-sin(ang) * 0.17 * amp, 0.36 + amp * 0.1 - smoothstep(0.6, 0.76, q) * 0.06, 0.2 + amp * 0.12)
		var slap := Anim.bump(q, 0.74, 0.98)
		p[J.PROP_P] = at.lerp(top + Vector3(0, 0.008, 0), smoothstep(0.62, 0.76, q))
		p[J.PROP_R] = Vector3(-0.35 * amp + cos(ang) * 0.35 * amp, -ang * 1.5, sin(ang) * 0.8 * amp)
		p[J.PROP_S] = Vector3(1.7 + slap * 0.12, 1.0, 1.55 + slap * 0.12)
		Anim.hand(p, L, p[J.PROP_P] + Vector3(0.08, 0.0, -0.03 - amp * 0.09), ROOT, 0.3)
		Anim.hand(p, R, p[J.PROP_P] + Vector3(-0.08, 0.0, -0.03 - amp * 0.09), ROOT, 0.3)
		p[J.HIPS] = Vector3(sin(ang) * -0.014, -0.008, 0)
		p[J.CHEST] = Vector3(0.05 + smoothstep(0.6, 0.76, q) * 0.1, -sin(ang) * 0.35, sin(ang) * 0.1)
		p[J.HEAD] = Vector3(-0.1 + smoothstep(0.6, 0.76, q) * 0.08, -sin(ang) * 0.2, 0)
		p[J.EXPR].x = 5.0
		p[J.FACE] = Vector3(0, 0.6, 0.8)
		return
	if c < 7.7:
		# --- folding: left over, right over, near edge up
		var q := (c - 6.4) / 1.3
		var f1 := Anim.hill(q, 0.02, 0.26, 0.26, 0.4)
		var f2 := Anim.hill(q, 0.34, 0.6, 0.6, 0.74)
		var fold1 := smoothstep(0.05, 0.28, q)
		var fold2 := smoothstep(0.38, 0.62, q)
		var fold3 := smoothstep(0.7, 0.9, q)
		p[J.PROP_P] = top + Vector3((fold1 - fold2) * -0.02, 0.008, 0)
		p[J.PROP_S] = Vector3(1.7 - fold1 * 0.55 - fold2 * 0.55, 1.0 + fold1 + fold2, 1.55 - fold3 * 0.95)
		if q > 0.86:   # now a neat square
			p[J.PROP_S] = Vector3.ONE * 0.001
			p[J.PROP2_S] = Vector3.ONE
		p[J.PROP2_P] = top
		Anim.hand(p, L, Vector3(0.105 - f1 * 0.12 - fold3 * 0.055, BOARD + 0.04 + sin(f1 * PI) * 0.035, 0.18), ROOT, 0.45)
		Anim.hand(p, R, Vector3(-0.105 + f2 * 0.12 + fold3 * 0.055, BOARD + 0.04 + sin(f2 * PI) * 0.035, 0.18), ROOT, 0.45)
		Anim.palm(p, BOTH, Vector3(-0.4, 0, 0))
		p[J.HIPS] = Vector3(0, -0.01, 0.005)
		p[J.CHEST] = Vector3(0.12, (f1 - f2) * -0.16, 0)
		p[J.HEAD] = Vector3(0.0, (f1 - f2) * -0.1, (f1 - f2) * 0.1)
		return
	# --- a flick to the griddle on the right, dust off the hands, well pleased
	var q := (c - 7.7) / 1.3
	var fl := clampf((q - 0.16) / 0.3, 0.0, 1.0)
	var swing := Anim.hill(q, 0.0, 0.14, 0.4, 0.62)
	p[J.PROP_S] = Vector3.ONE * 0.001
	p[J.PROP2_P] = top.lerp(Vector3(-0.38, BOARD + 0.018, 0.3), fl) + Vector3(0, sin(fl * PI) * 0.12, 0)
	p[J.PROP2_R] = Vector3(0, 0, fl * TAU)
	p[J.PROP2_S] = Vector3.ONE * (1.0 - smoothstep(0.9, 1.0, q))
	var pat := Anim.hill(q, 0.56, 0.66, 0.9, 1.0)
	var s := sin(t * 19.0) * 0.018 * pat
	Anim.hand(p, L, Vector3(0.045, 0.3 + s - swing * 0.02, 0.17), ROOT, 0.4)
	Anim.hand(p, R, Vector3(-0.045, 0.3 - s, 0.17).lerp(Vector3(-0.21, 0.345, 0.2), swing), ROOT, 0.35)
	p[J.HIPS] = Vector3(-swing * 0.014, -0.006, 0)
	p[J.CHEST] = Vector3(0.12 - pat * 0.12, -swing * 0.4, swing * 0.08)
	p[J.HEAD] = Vector3(-0.08, -swing * 0.4, pat * 0.14)
	p[J.EXPR].x = 5.0 if pat > 0.3 else 1.0
	p[J.FACE] = Vector3(0, 0.3, 0.6)

## Teh tarik, as they would have pulled spiced milk: from the high mug to the low one in a long stream, and back again.
static func _tarik(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var half := r.ph >= 0.5
	var q := fposmod(r.ph * 2.0, 1.0)
	# hands together, the pouring one climbs while the other sinks, then they meet again
	var pull := Anim.hill(q, 0.12, 0.42, 0.7, 0.92)
	var flow := Anim.hill(q, 0.1, 0.2, 0.76, 0.86)
	var hi := Vector3(-0.08, 0.27, 0.15).lerp(Vector3(-0.165, 0.475, 0.115), pull)
	var lo := Vector3(0.05, 0.225, 0.155).lerp(Vector3(0.075, 0.145, 0.155), pull)
	Anim.hand(p, R, hi, ROOT, 0.25)
	Anim.hand(p, L, lo, ROOT, 0.3)
	# the high mug tips inward, the low one leans to meet the stream
	p[J.ITEM_R] = Vector3(0.1, 0, -1.35 * flow)
	p[J.ITEM_L] = Vector3(0.0, 0, 0.25 * flow)
	p[J.HIPS] = Vector3(-0.01 * pull, -0.006 - pull * 0.006, 0)
	p[J.HIPR] = Vector3(0, 0, -0.05 * pull)
	p[J.CHEST] = Vector3(-0.03, -0.1 * pull, -0.16 * pull)
	p[J.HEAD] = Vector3(-0.14 * pull + 0.02, 0.2 * pull, 0.1 * pull)
	p[J.LEG_L] = Vector3(0, 0.25, 0.1)
	p[J.LEG_R] = Vector3(pull * 0.3, 0.25, 0.1)
	# the stream runs from lip to lip, thinning as it stretches
	var a := hi + Vector3(0.05, 0.022, 0.024)
	var b := lo + Vector3(-0.024, 0.026, 0.024)
	if half:   # everything the other way round
		Anim.mirror(p)
		a.x = -a.x
		b.x = -b.x
	var d := b - a
	var ln := d.length()
	p[J.PROP_P] = a
	p[J.PROP_R] = Quaternion(Vector3.DOWN, d / ln).get_euler()
	var th := flow * (1.45 - pull * 0.4) * (1.0 + sin(t * 40.0) * 0.08)
	p[J.PROP_S] = Vector3(maxf(th, 0.001), maxf(ln * smoothstep(0.0, 0.6, flow), 0.001), maxf(th, 0.001))
	p[J.EXPR].x = 5.0 if pull > 0.6 else 1.0
	p[J.FACE] = Vector3(0, 0.3 + pull * 0.4, pull * 0.8)
