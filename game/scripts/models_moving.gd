class_name ModelsMoving
extends RefCounted
## What Moving shows: the load two carry on one pole, the sampan with goods in its bows, the sledge and its yoke, the
## load that lies on it, the log raft, the Log Landing. All built in code, each mesh made once and shared.

const SLING_DROP := 0.25    # how high the pole lies while its load stands on the ground

static var _meshes := {}

static func _built(b: MB) -> ArrayMesh:
	b.reset()
	# one surface, one draw call: the few leaves among the goods go in with the rest (as SiteStock does)
	var off0 := b.solid.v.size()
	b.solid.v.append_array(b.leaf.v)
	b.solid.n.append_array(b.leaf.n)
	b.solid.c.append_array(b.leaf.c)
	b.solid.uv.append_array(b.leaf.uv)
	b.solid.uv2.append_array(b.leaf.uv2)
	for i: int in b.leaf.idx:
		b.solid.idx.append(i + off0)
	b.leaf = MB.Buf.new()
	return b.build()

## The load of two: a bamboo pole (its middle at the origin, along z), and under it the good in two loops of rattan.
static func sling(lk: String, size: int) -> ArrayMesh:
	var key := "sling/%s/%d" % [lk, size]
	if _meshes.has(key):
		return _meshes[key]
	var b := MB.new()
	var lean := Props.lean
	Props.lean = 2
	var cane := Cargo.CANE.darkened(0.1)
	b.tube(PackedVector3Array([Vector3(0, 0.0, -0.47), Vector3(0, 0.006, 0.0), Vector3(0, 0.0, 0.47)]), 0.0125, cane, MB.BAMBOO, 6)
	for z: float in [-0.44, -0.2, 0.0, 0.2, 0.44]:   # the knots of the bamboo
		b.torus(0.0125, 0.003, 0, 0.003 if z == 0.0 else 0.0, z, cane.darkened(0.25), MB.BAMBOO, 6, 3, Vector3(PI * 0.5, 0, 0))
	var rope := Color(0.62, 0.46, 0.26)
	match lk:
		"tarah":   # beams hang lengthwise, two side by side and more on top
			var n := 2 + size
			var top := -0.105
			for k in n:
				var up := k / 2
				var x := (k % 2 - 0.5) * 0.056 if up == 0 or n - up * 2 >= 2 else 0.0
				var ln := 0.56 - 0.04 * (k % 3)
				b.box(0.052, 0.05, ln, x, -0.215 + up * 0.052, 0.0, Cargo.HEWN.darkened(0.06 * (k % 3)), MB.WOOD)
				for z: float in [-ln * 0.5 - 0.001, ln * 0.5 + 0.001]:   # the clean end grain
					b.box(0.042, 0.04, 0.004, x, -0.21 + up * 0.052, z, Color(0.78, 0.6, 0.38), MB.WOOD)
				top = maxf(top, -0.165 + up * 0.052)
			for z: float in [-0.17, 0.17]:   # a loop of rattan round the bundle, up to the pole
				b.torus(0.07 + 0.012 * size, 0.0055, 0, -0.176 + 0.014 * size, z, rope, MB.ROPE, 8, 3, Vector3(PI * 0.5, 0, 0))
				b.tube(PackedVector3Array([Vector3(-0.045, top - 0.01, z), Vector3(0, 0.0, z), Vector3(0.045, top - 0.01, z)]), 0.005, rope, MB.ROPE, 3)
				b.torus(0.015, 0.005, 0, 0.0, z, rope, MB.ROPE, 6, 3, Vector3(PI * 0.5, 0, 0))
		_:   # anything else: on a square of matting hung by its four corners
			b.box(0.3, 0.012, 0.3, 0, -0.226, 0, Cargo.CANE.darkened(0.2), MB.PANDAN)
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					b.tube(PackedVector3Array([Vector3(sx * 0.14, -0.216, sz * 0.14), Vector3(0, 0.0, sz * 0.05)]), 0.004, rope, MB.ROPE, 3)
			for sz: float in [-1.0, 1.0]:
				b.torus(0.015, 0.005, 0, 0.0, sz * 0.05, rope, MB.ROPE, 6, 3, Vector3(PI * 0.5, 0, 0))
			Cargo._core(b, Transform3D(Basis().scaled(Vector3.ONE * 1.4), Vector3(0, -0.214, 0)), lk, size)
	Props.lean = lean
	var m := _built(b)
	_meshes[key] = m
	return m

## The sampan of the ferry lanes with goods aboard, as a thing that stands about whoever poles it (they stand a little
## aft of the middle, as in Agents._ferry_item): what they carry lies before them, in the bows.
static func sampan(lk: String) -> ArrayMesh:
	var out := ArrayMesh.new()
	var m: ArrayMesh = Later.of("rescue").sampan()
	for k in m.get_surface_count():
		var st := SurfaceTool.new()
		st.append_from(m, k, Transform3D(Basis(), Vector3(0, -0.035, 0.2)))
		st.set_material(m.surface_get_material(k))
		out = st.commit(out)
	var b := MB.new()
	var lean := Props.lean
	Props.lean = 2
	var floor_y := -0.035 + 0.022
	b.box(0.2, 0.01, 0.46, 0, floor_y, 0.5, Cargo.CANE.darkened(0.25), MB.PANDAN)   # a mat under them
	match lk:
		"kayu", "kayu_split":   # logs lengthwise, three and one on top
			for k in 4:
				var x := (k - 1) * 0.062 if k < 3 else 0.03
				var y := floor_y + 0.04 + (0.058 if k == 3 else 0.0)
				var rr := 0.032 - 0.003 * (k % 2)
				_log(b, x, y, 0.5 - 0.015 * (k % 2), 0.48 - 0.03 * (k % 2), rr, Cargo.BARK.lightened(0.05 * (k % 3)))
		"tarah":
			for k in 5:
				var up := k / 3
				var x := (k % 3 - 1) * 0.056 if up == 0 else (k - 3.5) * 0.058
				b.box(0.05, 0.046, 0.5 - 0.04 * (k % 2), x, floor_y + 0.006 + up * 0.05, 0.5, Cargo.HEWN.darkened(0.06 * (k % 3)), MB.WOOD)
		_:
			for k in 3:
				var o := Transform3D(Basis(Vector3.UP, 0.9 * k + 0.4).scaled(Vector3.ONE * (1.18 if k < 2 else 1.0)), Vector3(0.0 if k < 2 else 0.01, floor_y + 0.008, 0.36 + 0.21 * k))
				Cargo._core(b, o, lk, 1 if k != 1 else 2)
	Props.lean = lean
	var goods := _built(b)
	for k in goods.get_surface_count():
		var st := SurfaceTool.new()
		st.append_from(goods, k, Transform3D.IDENTITY)
		st.set_material(goods.surface_get_material(k))
		out = st.commit(out)
	return out

# ---------- the buffalo sledge ----------

const SL_WOOD := Color(0.5, 0.36, 0.23)
const SL_DARK := Color(0.36, 0.25, 0.16)
const SL_ROPE := Color(0.72, 0.6, 0.38)
const SL_MUD := Color(0.33, 0.26, 0.19)

## The sledge: two wooden runners turned up at the nose, three cross bars lashed on with rattan, a deck of split bamboo,
## four short stakes to keep the load on. No wheels. Its middle at the origin, on the ground, nose toward +z;
## 0.84 long and 0.36 wide; the deck lies Sledge.DECK up. Mud on the runners.
static func sledge() -> ArrayMesh:
	if _meshes.has("sledge"):
		return _meshes["sledge"]
	var b := MB.new()
	for s: float in [-1.0, 1.0]:
		var x := s * 0.15
		b.tube(PackedVector3Array([Vector3(x, 0.024, -0.42), Vector3(x, 0.02, -0.1), Vector3(x, 0.021, 0.24), Vector3(x, 0.04, 0.34), Vector3(x, 0.085, 0.405), Vector3(x, 0.13, 0.428)]), 0.021, SL_DARK, MB.WOOD, 6)
		b.sph(0.021, x, 0.13, 0.428, SL_WOOD.lightened(0.2), MB.WOOD, Vector3(1, 1, 0.5), 6, 3)   # the worn end of the nose
		# mud: caked along the foot of the runner, splashed up its side
		for k in 5:
			var z := -0.36 + 0.15 * k
			b.sph(0.026, x + s * 0.004, 0.012, z, SL_MUD.lightened(0.04 * (k % 3)), MB.EARTH, Vector3(1.05, 0.5, 1.9), 6, 3, 0.25, k + int(s) * 7)
		for k in 3:
			b.sph(0.013, x + s * 0.02, 0.03 + 0.008 * k, -0.25 + 0.24 * k, SL_MUD, MB.EARTH, Vector3(0.35, 1.0, 1.3), 5, 3)
		for z: float in [-0.3, -0.03, 0.22]:   # the legs up to the deck
			b.box(0.026, 0.036, 0.034, x, 0.037, z, SL_WOOD, MB.WOOD)
			b.torus(0.022, 0.0045, x, 0.047, z, SL_ROPE.darkened(0.25), MB.ROPE, 7, 3)   # the rattan that holds bar and runner together
		for z: float in [-0.36, 0.26]:   # stakes
			b.tube(PackedVector3Array([Vector3(s * 0.165, 0.045, z), Vector3(s * 0.172, 0.17, z)]), 0.0095, SL_WOOD.lightened(0.1), MB.WOOD, 5)
	for z: float in [-0.3, -0.03, 0.22]:
		b.tube(PackedVector3Array([Vector3(-0.18, 0.052, z), Vector3(0.18, 0.052, z)]), 0.012, SL_WOOD, MB.WOOD, 5)
	var deck := b.mark()
	for k in 6:   # the deck: split bamboo laid lengthwise, no two pieces alike
		var x := -0.125 + 0.05 * k
		var cane := Cargo.CANE.darkened(0.12 + 0.07 * (k % 3))
		b.box(0.044, 0.01, 0.7 - 0.03 * (k % 2), x, Later.of("sledge").DECK - 0.003, -0.04 + 0.012 * (k % 3), cane, MB.BAMBOO)
	b.pattern(deck, 1.0, true)   # (the culms run the length of the sledge, their nodes across it)
	for z: float in [-0.3, 0.22]:   # a binding of rattan across the deck at each end
		b.tube(PackedVector3Array([Vector3(-0.15, Later.of("sledge").DECK + 0.004, z), Vector3(0.15, Later.of("sledge").DECK + 0.004, z)]), 0.0045, SL_ROPE.darkened(0.2), MB.ROPE, 3)
	# the draw rope from nose to nose
	b.tube(PackedVector3Array([Vector3(-0.15, 0.118, 0.425), Vector3(-0.08, 0.09, 0.46), Vector3(0, 0.082, 0.47), Vector3(0.08, 0.09, 0.46), Vector3(0.15, 0.118, 0.425)]), 0.006, SL_ROPE, MB.ROPE, 4)
	var m := _built(b)
	_meshes["sledge"] = m
	return m

## The yoke, in the frame of the buffalo's body (PenBeast.Rig.body): a bow of wood over the neck before the hump, a
## peg down at each end, a rope under the throat. The traces go back from its ends (Sledge._process).
static func yoke() -> ArrayMesh:
	if _meshes.has("yoke"):
		return _meshes["yoke"]
	var b := MB.new()
	b.tube(PackedVector3Array([Vector3(-0.14, 0.275, 0.168), Vector3(-0.127, 0.36, 0.17), Vector3(-0.07, 0.417, 0.172), Vector3(0, 0.432, 0.172), Vector3(0.07, 0.417, 0.172), Vector3(0.127, 0.36, 0.17), Vector3(0.14, 0.275, 0.168)]), 0.0175, SL_WOOD.lightened(0.12), MB.WOOD, 6)
	for s: float in [-1.0, 1.0]:
		b.sph(0.022, s * 0.14, 0.272, 0.168, SL_DARK, MB.WOOD, Vector3(1, 1.2, 1), 6, 4)
		b.torus(0.02, 0.005, s * 0.137, 0.3, 0.168, SL_ROPE, MB.ROPE, 7, 3)   # where the trace is made fast
	b.tube(PackedVector3Array([Vector3(-0.132, 0.285, 0.172), Vector3(-0.1, 0.19, 0.184), Vector3(-0.04, 0.15, 0.19), Vector3(0.04, 0.15, 0.19), Vector3(0.1, 0.19, 0.184), Vector3(0.132, 0.285, 0.172)]), 0.0065, SL_ROPE, MB.ROPE, 4)
	var m := _built(b)
	_meshes["yoke"] = m
	return m

## One rope trace, from the origin to one metre along +z (it is stretched to its length), hanging a little.
static func trace() -> ArrayMesh:
	if _meshes.has("trace"):
		return _meshes["trace"]
	var b := MB.new()
	b.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0, -0.018, 0.3), Vector3(0, -0.022, 0.6), Vector3(0, 0, 1.0)]), 0.0065, SL_ROPE, MB.ROPE, 4)
	var m := _built(b)
	_meshes["trace"] = m
	return m

## What lies on the sledge: so many batches of a good (1..6), lashed down with rattan. In the sledge's own frame.
static func sledge_load(lk: String, n: int) -> ArrayMesh:
	var key := "load/%s/%d" % [lk, n]
	if _meshes.has(key):
		return _meshes[key]
	var b := MB.new()
	var lean := Props.lean
	Props.lean = 2
	var y0: float = Later.of("sledge").DECK + 0.004
	var top := y0
	match Cargo.good(lk) if lk != "tarah" else "tarah":
		"kayu":   # logs lengthwise: three on the deck, two on those, one on top
			var spots := [Vector3(-0.1, 0.05, 0), Vector3(0.0, 0.05, 0), Vector3(0.1, 0.05, 0), Vector3(-0.05, 0.136, 0), Vector3(0.05, 0.136, 0), Vector3(0.0, 0.22, 0)]
			for k in mini(n, 6):
				var at: Vector3 = spots[k]
				var ln := 0.74 - 0.05 * (k % 3)
				var rr := 0.05 - 0.004 * (k % 2)
				var z0 := -0.04 - ln * 0.5 + 0.02 * (k % 2)
				_log(b, at.x, y0 + at.y, z0 + ln * 0.5, ln, rr, Cargo.BARK.lightened(0.05 * (k % 3)))
				top = maxf(top, y0 + at.y + rr)
		"tarah":   # squared beams: three abreast, the next three on them
			for k in mini(n, 6):
				var up := k / 3
				var ln := 0.74 - 0.04 * (k % 2)
				var x := (k % 3 - 1) * 0.09
				b.box(0.082, 0.07, ln, x, y0 + up * 0.072, -0.03 + 0.015 * (k % 3), Cargo.HEWN.darkened(0.07 * ((k + up) % 3)), MB.WOOD)
				for z: float in [-0.03 + 0.015 * (k % 3) - ln * 0.5 - 0.001, -0.03 + 0.015 * (k % 3) + ln * 0.5 + 0.001]:
					b.box(0.066, 0.056, 0.004, x, y0 + up * 0.072 + 0.007, z, Color(0.8, 0.62, 0.4), MB.WOOD)
				top = maxf(top, y0 + (up + 1) * 0.072)
		_:   # anything else: two abreast, from the tail forward
			for k in mini(n, 6):
				var o := Transform3D(Basis(Vector3.UP, 0.7 * k + 0.3).scaled(Vector3.ONE * 0.9), Vector3((k % 2 - 0.5) * 0.172, y0, -0.27 + 0.24 * (k / 2)))
				Cargo._core(b, o, lk, 1)
			b.base = Transform3D.IDENTITY
			top = y0 + 0.17
	if n >= 2:   # lashed down: rattan over the load, made fast to the stakes
		for z: float in ([-0.2, 0.14] if n >= 4 else [-0.2]):
			b.tube(PackedVector3Array([Vector3(-0.172, 0.1, z), Vector3(-0.15, top - 0.02, z), Vector3(-0.07, top + 0.006, z), Vector3(0.07, top + 0.006, z), Vector3(0.15, top - 0.02, z), Vector3(0.172, 0.1, z)]), 0.0055, SL_ROPE.darkened(0.15), MB.ROPE, 4)
	Props.lean = lean
	var m := _built(b)
	_meshes[key] = m
	return m

# ---------- the cart of the fire watch ----------

const FC_RED := Color(0.78, 0.16, 0.1)
const FC_BRASS := Color(0.86, 0.64, 0.26)
const FC_IRON := Color(0.3, 0.3, 0.33)

## Its bed with what lies on it, without the wheels: the axle over the origin, the head toward +z, the boards FireCart.DECK up.
## Level 1: two water jars, a squirt and a thatch hook; 2: a cask between them and a second squirt; 3: a pump with two brass barrels.
static func fire_cart(lvl: int) -> ArrayMesh:
	var key := "fire_cart/%d" % lvl
	if _meshes.has(key):
		return _meshes[key]
	var b := MB.new()
	var y0: float = Later.of("fire_cart").DECK
	var wood := SL_WOOD.lightened(0.08) if lvl < 3 else SL_WOOD.lerp(FC_RED, 0.3)
	b.tube(PackedVector3Array([Vector3(-0.235, 0.17, 0), Vector3(0.235, 0.17, 0)]), 0.014, SL_DARK, MB.WOOD, 6)   # the axle,
	for s: float in [-1.0, 1.0]:
		b.box(0.03, 0.03, 0.12, s * 0.13, 0.172, 0, SL_DARK, MB.WOOD)   # its blocks,
		b.tube(PackedVector3Array([Vector3(s * 0.15, y0 - 0.014, -0.33), Vector3(s * 0.15, y0 - 0.014, 0.33)]), 0.016, SL_WOOD, MB.WOOD, 6)   # the two long bearers
		b.sph(0.016, s * 0.15, y0 - 0.014, -0.33, SL_WOOD.lightened(0.2), MB.WOOD, Vector3(1, 1, 0.5), 6, 3)
	var deck := b.mark()
	for k in 5:
		b.box(0.07, 0.014, 0.64 - 0.02 * (k % 2), -0.148 + 0.074 * k, y0 - 0.012, 0.006 * (k % 3), wood.darkened(0.07 * (k % 3)), MB.WOOD)
	b.pattern(deck, 1.0, true)
	for z: float in [-0.29, 0.0, 0.29]:
		b.box(0.38, 0.018, 0.03, 0, y0 - 0.03, z, SL_DARK, MB.WOOD)
	for s: float in [-1.0, 1.0]:   # low rails, open behind and before
		for z: float in [-0.29, -0.02, 0.26]:
			b.tube(PackedVector3Array([Vector3(s * 0.178, y0, z), Vector3(s * 0.186, y0 + 0.1, z)]), 0.009, SL_WOOD.lightened(0.1), MB.WOOD, 5)
		b.tube(PackedVector3Array([Vector3(s * 0.186, y0 + 0.098, -0.31), Vector3(s * 0.186, y0 + 0.098, 0.28)]), 0.0105, FC_RED if lvl > 1 else wood, MB.WOOD, 5)
	# the water amidships
	var jar := Color(0.5, 0.29, 0.18) if lvl < 3 else Color(0.16, 0.38, 0.52)
	for s: float in [-1.0, 1.0]:
		b.base = Transform3D(Basis().scaled(Vector3.ONE * 0.66), Vector3(s * 0.088, y0 + 0.002, 0.03))
		if lvl < 3 or s < 0.0:
			Props.tempayan(b, 0, 0, 0, jar.lightened(0.05 if s > 0.0 else 0.0))
		b.base = Transform3D.IDENTITY
	if lvl == 2:   # a cask lying across behind the jars
		b.cyl(0.062, 0.062, 0.3, -0.15, y0 + 0.064, -0.08, Color(0.56, 0.4, 0.25), MB.WOOD, 12, Vector3(0, 0, -PI * 0.5))
		for x: float in [-0.1, 0.1]:
			b.torus(0.063, 0.005, x, y0 + 0.064, -0.08, FC_IRON, MB.IRON, 12, 3, Vector3(0, 0, PI * 0.5))
	elif lvl == 3:   # the pump: a chest of water, two brass barrels, the rocking beam with a handle at each end
		b.box(0.15, 0.1, 0.21, 0.07, y0, -0.01, FC_RED, MB.WOOD)
		b.box(0.16, 0.012, 0.22, 0.07, y0 + 0.1, -0.01, FC_BRASS, MB.GOLD)
		for z: float in [-0.06, 0.04]:
			b.cyl(0.024, 0.024, 0.1, 0.07, y0 + 0.11, z, FC_BRASS, MB.GOLD, 10)
			b.box(0.008, 0.06, 0.008, 0.07, y0 + 0.2, z, FC_IRON, MB.IRON)
		b.tube(PackedVector3Array([Vector3(0.07, y0 + 0.235, -0.13), Vector3(0.07, y0 + 0.265, 0.11)]), 0.01, SL_WOOD.lightened(0.15), MB.WOOD, 5)
		for e: Vector2 in [Vector2(-0.125, y0 + 0.236), Vector2(0.105, y0 + 0.264)]:
			b.tube(PackedVector3Array([Vector3(0.0, e.y, e.x), Vector3(0.14, e.y, e.x)]), 0.008, SL_DARK, MB.WOOD, 5)
	# the tools along the rails: bamboo squirts on one side, a thatch hook on the other
	var cane := Color(0.74, 0.66, 0.36)
	for k in mini(lvl, 2):
		b.tube(PackedVector3Array([Vector3(0.158, y0 + 0.03 + 0.045 * k, -0.28), Vector3(0.158, y0 + 0.034 + 0.045 * k, 0.16)]), 0.018, cane.darkened(0.08 * k), MB.BAMBOO, 7)
		b.tube(PackedVector3Array([Vector3(0.158, y0 + 0.034 + 0.045 * k, 0.16), Vector3(0.158, y0 + 0.035 + 0.045 * k, 0.27)]), 0.007, SL_DARK, MB.WOOD, 5)
	b.tube(PackedVector3Array([Vector3(-0.16, y0 + 0.118, -0.42), Vector3(-0.16, y0 + 0.118, 0.3)]), 0.0085, cane, MB.BAMBOO, 5)
	b.box(0.012, 0.05, 0.012, -0.16, y0 + 0.085, -0.415, FC_IRON, MB.IRON)
	b.box(0.05, 0.012, 0.012, -0.14, y0 + 0.085, -0.415, FC_IRON, MB.IRON)
	# a pail swinging under the tail, and a red pennon
	b.cyl(0.036, 0.027, 0.062, 0.07, y0 - 0.115, -0.27, FC_RED, MB.WOOD, 9)
	for s: float in [-1.0, 1.0]:
		b.tube(PackedVector3Array([Vector3(0.07 + s * 0.033, y0 - 0.055, -0.27), Vector3(0.07, y0 - 0.02, -0.27)]), 0.003, SL_ROPE, MB.ROPE, 3)
	b.tube(PackedVector3Array([Vector3(-0.18, y0, -0.3), Vector3(-0.19, y0 + 0.42, -0.33)]), 0.0065, SL_DARK, MB.WOOD, 5)
	b.box(0.006, 0.075, 0.15, -0.189, y0 + 0.33, -0.405, FC_RED, MB.COTTON)
	var m := _built(b)
	_meshes[key] = m
	return m

## One of its wheels, standing, its hub at the origin, turning about x.
static func cart_wheel() -> ArrayMesh:
	if _meshes.has("cart_wheel"):
		return _meshes["cart_wheel"]
	var b := MB.new()
	var r: float = Later.of("fire_cart").WHEEL
	b.torus(r - 0.018, 0.018, 0, 0, 0, SL_WOOD, MB.WOOD, 18, 5, Vector3(0, 0, PI * 0.5))
	b.torus(r - 0.003, 0.0055, 0, 0, 0, FC_IRON, MB.IRON, 18, 3, Vector3(0, 0, PI * 0.5))
	for k in 8:
		var a := TAU * k / 8.0
		b.tube(PackedVector3Array([Vector3(0, cos(a), sin(a)) * 0.02, Vector3(0, cos(a), sin(a)) * (r - 0.02)]), 0.0085, SL_WOOD.lightened(0.12 if k % 2 == 0 else 0.06), MB.WOOD, 5)
	b.cyl(0.032, 0.032, 0.06, -0.03, 0, 0, SL_DARK, MB.WOOD, 9, Vector3(0, 0, -PI * 0.5))
	b.torus(0.032, 0.004, -0.026, 0, 0, FC_IRON, MB.IRON, 9, 3, Vector3(0, 0, PI * 0.5))
	b.torus(0.032, 0.004, 0.026, 0, 0, FC_IRON, MB.IRON, 9, 3, Vector3(0, 0, PI * 0.5))
	var m := _built(b)
	_meshes["cart_wheel"] = m
	return m

## One shaft, from the origin to one metre along +z (it is stretched to its length).
static func shaft() -> ArrayMesh:
	if _meshes.has("shaft"):
		return _meshes["shaft"]
	var b := MB.new()
	b.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0, -0.02, 0.45), Vector3(0, 0, 1.0)]), 0.0145, SL_WOOD.lightened(0.05), MB.WOOD, 6)
	b.torus(0.017, 0.005, 0, 0, 0.97, SL_ROPE, MB.ROPE, 6, 3, Vector3(PI * 0.5, 0, 0))
	var m := _built(b)
	_meshes["shaft"] = m
	return m

# ---------- the Log Landing and the raft ----------

const WET := Color(0.3, 0.21, 0.14)        # bark that has lain in the river
const CUT := Color(0.86, 0.68, 0.44)       # the cut end of a log

## One log lying along z, its middle at (x, y, z): in its bark, the year rings on its two cut ends (Props.end_grain).
static func _log(b: MB, x: float, y: float, z: float, ln: float, rr: float, col: Color, wet := false) -> void:
	b.tube(PackedVector3Array([Vector3(x, y, z - ln * 0.5), Vector3(x, y, z + ln * 0.5)]), rr, col, MB.BARK, 7, -1.0, 0.2, false)
	for e: float in [-1.0, 1.0]:
		Props.end_grain(b, Vector3(x, y, z + e * ln * 0.5), Vector3(0, 0, e), rr, CUT.darkened(0.25) if wet else CUT, 2.0, 7)

## The Log Landing, a small plot on the river bank (the water lies beyond z = 1): trodden earth, two skids down
## into the water for the logs to be rolled in, two stout mooring posts with a hank of rattan, a rail with coils
## of rattan and spare poles for lashing. (The logs that lie there are drawn by Moving.show_stack.)
static func landing(b: MB) -> void:
	var wd := Models.WD
	var wm := Models.WM
	var wl := Models.WL
	b.quad(0.94, 0.94, 0.5, 0.008, 0.5, Color(0.56, 0.46, 0.33), MB.EARTH)
	b.cyl(0.3, 0.34, 0.012, 0.5, 0, 0.62, Color(0.5, 0.41, 0.3), MB.EARTH, 10)
	# the skids: two poles from under the stack down the bank into the water
	for x: float in [0.3, 0.7]:
		b.tube(PackedVector3Array([Vector3(x, 0.035, 0.14), Vector3(x, 0.035, 0.7), Vector3(x, 0.0, 0.98), Vector3(x, -0.11, 1.3)]), 0.022, wm, MB.WOOD, 6)
		for z: float in [0.2, 0.62]:   # pegged down
			b.tube(PackedVector3Array([Vector3(x + 0.03, 0.0, z), Vector3(x + 0.034, 0.075, z)]), 0.009, wd, MB.WOOD, 4)
	# mooring posts at the water's edge, worn where the rope goes round; a hank of rattan on one
	for x: float in [0.1, 0.9]:
		b.cyl(0.03, 0.036, 0.34, x, -0.08, 0.95, wd, MB.WOOD, 7)
		b.torus(0.033, 0.007, x, 0.17, 0.95, Color(0.78, 0.66, 0.42), MB.ROPE, 8, 3)
		b.sph(0.031, x, 0.262, 0.95, wl, MB.WOOD, Vector3(1, 0.45, 1), 7, 3)
	b.torus(0.05, 0.013, 0.9, 0.11, 0.95, Color(0.7, 0.56, 0.32), MB.ROPE, 10, 4, Vector3(0.5, 0, 0.2))
	# the rail at the back: coils of rattan for the lashings, two cross poles and a long punting pole leaning on it
	for x: float in [0.12, 0.62]:
		b.tube(PackedVector3Array([Vector3(x, 0, 0.07), Vector3(x, 0.3, 0.07)]), 0.016, wd, MB.WOOD, 5)
	b.tube(PackedVector3Array([Vector3(0.08, 0.29, 0.07), Vector3(0.66, 0.29, 0.07)]), 0.013, wm, MB.WOOD, 5)
	for k in 3:
		b.torus(0.042 - 0.004 * k, 0.009, 0.22 + 0.13 * k, 0.245, 0.074, Color(0.74, 0.6, 0.36).darkened(0.08 * k), MB.ROPE, 10, 4, Vector3(PI * 0.5, 0, 0))
	for k in 2:
		b.tube(PackedVector3Array([Vector3(0.74 + 0.05 * k, 0.012, 0.1), Vector3(0.76 + 0.05 * k, 0.3, 0.05)]), 0.012, Models.BAMBOO.darkened(0.1 * k), MB.BAMBOO, 5)
	b.tube(PackedVector3Array([Vector3(0.93, 0.012, 0.3), Vector3(0.9, 0.42, 0.06), Vector3(0.885, 0.62, -0.02)]), 0.009, Models.BAMBOO, MB.BAMBOO, 5)
	# an adze cut log end for a seat, chips about it
	b.cyl(0.05, 0.055, 0.09, 0.9, 0.0, 0.6, wm, MB.WOOD, 8)
	for k in 6:
		b.box(0.022, 0.004, 0.012, 0.74 + 0.045 * (k % 3), 0.012, 0.52 + 0.06 * (k / 3) + 0.02 * (k % 2), CUT.darkened(0.1 * (k % 2)), MB.WOOD, Vector3(0, 0.6 * k, 0))

## Logs stacked across two skids (they lie along x): 1..8, three in the bottom row. For the stack at a Log Landing
## and for the logs of a raft that has been broken up on the bank. Its middle at the origin, on the ground.
static func landing_logs(k: int) -> ArrayMesh:
	var key := "logs/%d" % k
	if _meshes.has(key):
		return _meshes[key]
	var b := MB.new()
	b.base = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO)
	var spots := [Vector3(-0.115, 0.058, 0), Vector3(0.0, 0.058, 0), Vector3(0.115, 0.058, 0), Vector3(0.23, 0.058, 0), Vector3(-0.058, 0.156, 0), Vector3(0.058, 0.156, 0), Vector3(0.172, 0.156, 0), Vector3(0.0, 0.254, 0)]
	for i in mini(k, 8):
		var at: Vector3 = spots[i]
		_log(b, at.x - 0.05, at.y, 0.012 * (i % 3 - 1), 0.62 - 0.035 * (i % 3), 0.055 - 0.004 * (i % 2), Cargo.BARK.lightened(0.05 * (i % 3)))
	b.base = Transform3D.IDENTITY
	var m := _built(b)
	_meshes[key] = m
	return m

## The raft with k of its seven logs in the water (k = 8: all of them, the two cross poles lashed on, the rattan
## round every log). Low in the water: the origin is at the water's face. Nose toward +z.
static func raft(k: int) -> ArrayMesh:
	var key := "raft/%d" % k
	if _meshes.has(key):
		return _meshes[key]
	var b := MB.new()
	var rope := Color(0.78, 0.66, 0.42)
	for i in mini(k, 7):
		var x := (i - 3) * 0.104
		var ln := 1.16 - 0.06 * (i % 3) - (0.05 if i == 0 or i == 6 else 0.0)
		var rr := 0.054 - 0.004 * (i % 2)
		# bark dark with the river below, a paler back where the sun has dried it
		_log(b, x, -0.012, 0.03 * (i % 2) - 0.02, ln, rr, WET.lightened(0.04 * (i % 3)), true)
		b.box(rr * 1.05, 0.006, ln * 0.82, x, rr - 0.016, 0.03 * (i % 2) - 0.02, Cargo.BARK.lightened(0.16), MB.BARK)
	if k >= 8:
		for z: float in [-0.36, 0.36]:
			b.tube(PackedVector3Array([Vector3(-0.39, 0.052, z), Vector3(0.39, 0.052, z)]), 0.02, Models.BAMBOO.darkened(0.15), MB.BAMBOO, 6)
			for i in 7:   # rattan over the pole and round each log
				var x := (i - 3) * 0.104
				b.torus(0.03, 0.006, x, 0.04, z, rope, MB.ROPE, 7, 3, Vector3(0, 0, PI * 0.5))
		# the tail of the rope, coiled at the stern
		b.torus(0.045, 0.01, 0.2, 0.05, -0.2, rope.darkened(0.12), MB.ROPE, 9, 4)
	var m := _built(b)
	_meshes[key] = m
	return m

## The little wave before the raft's nose and the wash along its sides. In the raft's frame.
static func bow_wave() -> ArrayMesh:
	if _meshes.has("wave"):
		return _meshes["wave"]
	var b := MB.new()
	var foam := Color(0.9, 0.96, 0.98)
	for s: float in [-1.0, 1.0]:
		for i in 5:
			var u := i / 4.0
			b.sph(0.045 - 0.022 * u, s * (0.06 + 0.37 * u), 0.004, 0.62 - 0.3 * u, foam.lerp(Color(0.7, 0.88, 0.94), u), MB.COL, Vector3(1.5, 0.22, 1.0), 6, 3)
		for i in 3:
			b.sph(0.03 - 0.006 * i, s * (0.43 + 0.03 * i), 0.002, 0.1 - 0.32 * i, Color(0.78, 0.9, 0.95), MB.COL, Vector3(0.7, 0.16, 2.2), 6, 3)
	b.sph(0.05, 0, 0.006, 0.64, foam, MB.COL, Vector3(1.6, 0.25, 0.8), 7, 3)
	var m := _built(b)
	_meshes["wave"] = m
	return m
