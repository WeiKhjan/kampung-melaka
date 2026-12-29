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
	b.tube(PackedVector3Array([Vector3(0, 0.0, -0.47), Vector3(0, 0.006, 0.0), Vector3(0, 0.0, 0.47)]), 0.0125, cane, MB.COL, 6)
	for z: float in [-0.44, -0.2, 0.0, 0.2, 0.44]:   # the knots of the bamboo
		b.torus(0.0125, 0.003, 0, 0.003 if z == 0.0 else 0.0, z, cane.darkened(0.25), MB.COL, 6, 3, Vector3(PI * 0.5, 0, 0))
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
					b.box(0.042, 0.04, 0.004, x, -0.21 + up * 0.052, z, Color(0.78, 0.6, 0.38), MB.COL)
				top = maxf(top, -0.165 + up * 0.052)
			for z: float in [-0.17, 0.17]:   # a loop of rattan round the bundle, up to the pole
				b.torus(0.07 + 0.012 * size, 0.0055, 0, -0.176 + 0.014 * size, z, rope, MB.COL, 8, 3, Vector3(PI * 0.5, 0, 0))
				b.tube(PackedVector3Array([Vector3(-0.045, top - 0.01, z), Vector3(0, 0.0, z), Vector3(0.045, top - 0.01, z)]), 0.005, rope, MB.COL, 3)
				b.torus(0.015, 0.005, 0, 0.0, z, rope, MB.COL, 6, 3, Vector3(PI * 0.5, 0, 0))
		_:   # anything else: on a square of matting hung by its four corners
			b.box(0.3, 0.012, 0.3, 0, -0.226, 0, Cargo.CANE.darkened(0.2), MB.PANDAN)
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					b.tube(PackedVector3Array([Vector3(sx * 0.14, -0.216, sz * 0.14), Vector3(0, 0.0, sz * 0.05)]), 0.004, rope, MB.COL, 3)
			for sz: float in [-1.0, 1.0]:
				b.torus(0.015, 0.005, 0, 0.0, sz * 0.05, rope, MB.COL, 6, 3, Vector3(PI * 0.5, 0, 0))
			Cargo._core(b, Transform3D(Basis().scaled(Vector3.ONE * 1.4), Vector3(0, -0.214, 0)), lk, size)
	Props.lean = lean
	var m := _built(b)
	_meshes[key] = m
	return m

## The sampan of the ferry lanes with goods aboard, as a thing that stands about whoever poles it (they stand a little
## aft of the middle, as in Agents._ferry_item): what they carry lies before them, in the bows.
static func sampan(lk: String) -> ArrayMesh:
	var out := ArrayMesh.new()
	var m := Rescue.sampan()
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
				b.tube(PackedVector3Array([Vector3(x, y, 0.26), Vector3(x, y, 0.74 - 0.03 * (k % 2))]), rr, Cargo.BARK.lightened(0.05 * (k % 3)), MB.COL, 6)
				for z: float in [0.26, 0.74 - 0.03 * (k % 2)]:
					b.sph(rr * 0.88, x, y, z, Color(0.88, 0.7, 0.46), MB.COL, Vector3(1, 1, 0.12), 6, 3)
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
