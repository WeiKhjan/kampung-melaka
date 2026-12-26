class_name MB
extends RefCounted
## Mesh builder: bakes simple primitives (with transform, vertex colour and a material id) into one mesh.
## Everything in the game world is assembled from these, so the whole village shares two materials.

const COL := 0.0
const THATCH := 1.0
const WOOD := 2.0
const WEAVE := 3.0
const STONE := 4.0
const TILE := 5.0
const GLOW := 6.0
const FIRE := 7.0
const GOLD := 8.0
const CLOTH := 9.0
const PADDY := 10.0
const PLASTER := 11.0   # lime-washed wall, grimy near the ground
const BRICK := 12.0     # laterite brick courses
const SHINGLE := 13.0   # staggered timber roof shingles
const CARVE := 14.0     # pierced floral wood carving (kerawang)
const SONGKET := 15.0   # rich cloth with gold-thread motifs
const PANDAN := 16.0    # fine two-tone woven mat
const GLAZE := 17.0     # glossy glazed ceramic
const LEAF := 20.0  # routed to the double-sided surface

class Buf:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()

var solid := Buf.new()
var leaf := Buf.new()
var base := Transform3D.IDENTITY
var sway := 0.0  # 0..1 wind sway baked into vertex alpha for following primitives

static var mat_solid: ShaderMaterial
static var mat_leaf: ShaderMaterial
static var mat_solid_see: ShaderMaterial   # the same two with a window in them, for what hides a followed villager
static var mat_leaf_see: ShaderMaterial

static func init_materials() -> void:
	if mat_solid != null:
		return
	mat_solid = ShaderMaterial.new()
	mat_solid.shader = load("res://shaders/diorama.gdshader")
	mat_leaf = ShaderMaterial.new()
	mat_leaf.shader = load("res://shaders/diorama_leaf.gdshader")
	mat_solid_see = ShaderMaterial.new()
	mat_solid_see.shader = load("res://shaders/diorama_see.gdshader")
	mat_leaf_see = ShaderMaterial.new()
	mat_leaf_see.shader = load("res://shaders/diorama_leaf_see.gdshader")

static func C(hex: String) -> Color:
	return Color.html(hex)

func at(x := 0.0, y := 0.0, z := 0.0, ry := 0.0, s := 1.0) -> MB:
	base = Transform3D(Basis(Vector3.UP, ry).scaled(Vector3(s, s, s)), Vector3(x, y, z))
	return self

func reset() -> MB:
	base = Transform3D.IDENTITY
	sway = 0.0
	return self

func _buf(mat: float) -> Buf:
	return leaf if mat >= LEAF else solid

func _xf(pos: Vector3, rot: Vector3) -> Transform3D:
	if rot == Vector3.ZERO:
		return base * Transform3D(Basis.IDENTITY, pos)
	return base * Transform3D(Basis.from_euler(rot), pos)

## Box anchored at its bottom centre.
func box(w: float, h: float, d: float, x: float, y: float, z: float, col: Color, mat := COL, rot := Vector3.ZERO, shade := 0.22) -> MB:
	var b := _buf(mat)
	var t := _xf(Vector3(x, y, z), rot)
	var hw := w * 0.5
	var hd := d * 0.5
	var dark := Color(col.r * (1.0 - shade), col.g * (1.0 - shade), col.b * (1.0 - shade), 1.0 - sway)
	var lite := Color(col.r, col.g, col.b, 1.0 - sway)
	var m2 := Vector2(mat, 0)
	# faces: +x, -x, +z, -z, +y, -y
	var faces := [
		[Vector3(1, 0, 0), Vector3(hw, 0, hd), Vector3(hw, 0, -hd), d],
		[Vector3(-1, 0, 0), Vector3(-hw, 0, -hd), Vector3(-hw, 0, hd), d],
		[Vector3(0, 0, 1), Vector3(-hw, 0, hd), Vector3(hw, 0, hd), w],
		[Vector3(0, 0, -1), Vector3(hw, 0, -hd), Vector3(-hw, 0, -hd), w],
	]
	for f in faces:
		var nn: Vector3 = (t.basis * (f[0] as Vector3)).normalized()
		var p0: Vector3 = f[1]
		var p1: Vector3 = f[2]
		var ln: float = f[3]
		var i0 := b.v.size()
		b.v.append(t * p0); b.v.append(t * p1)
		b.v.append(t * (p1 + Vector3(0, h, 0))); b.v.append(t * (p0 + Vector3(0, h, 0)))
		b.n.append(nn); b.n.append(nn); b.n.append(nn); b.n.append(nn)
		b.c.append(dark); b.c.append(dark); b.c.append(lite); b.c.append(lite)
		b.uv.append(Vector2(0, 0)); b.uv.append(Vector2(ln, 0)); b.uv.append(Vector2(ln, h)); b.uv.append(Vector2(0, h))
		b.uv2.append(m2); b.uv2.append(m2); b.uv2.append(m2); b.uv2.append(m2)
		b.idx.append(i0); b.idx.append(i0 + 2); b.idx.append(i0 + 1); b.idx.append(i0); b.idx.append(i0 + 3); b.idx.append(i0 + 2)
	# top
	var nt := (t.basis * Vector3.UP).normalized()
	var j0 := b.v.size()
	b.v.append(t * Vector3(-hw, h, hd)); b.v.append(t * Vector3(hw, h, hd)); b.v.append(t * Vector3(hw, h, -hd)); b.v.append(t * Vector3(-hw, h, -hd))
	b.uv.append(Vector2(0, 0)); b.uv.append(Vector2(w, 0)); b.uv.append(Vector2(w, d)); b.uv.append(Vector2(0, d))
	for k in 4:
		b.n.append(nt); b.c.append(lite); b.uv2.append(m2)
	b.idx.append(j0); b.idx.append(j0 + 2); b.idx.append(j0 + 1); b.idx.append(j0); b.idx.append(j0 + 3); b.idx.append(j0 + 2)
	# bottom (only matters for things seen from below, e.g. floors on stilts)
	var nb := -nt
	j0 = b.v.size()
	b.v.append(t * Vector3(-hw, 0, -hd)); b.v.append(t * Vector3(hw, 0, -hd)); b.v.append(t * Vector3(hw, 0, hd)); b.v.append(t * Vector3(-hw, 0, hd))
	for k in 4:
		b.n.append(nb); b.c.append(dark); b.uv2.append(m2); b.uv.append(Vector2.ZERO)
	b.idx.append(j0); b.idx.append(j0 + 2); b.idx.append(j0 + 1); b.idx.append(j0); b.idx.append(j0 + 3); b.idx.append(j0 + 2)
	return self

## Cylinder / cone anchored at its bottom centre (rt = top radius, rb = bottom radius).
func cyl(rt: float, rb: float, h: float, x: float, y: float, z: float, col: Color, mat := COL, seg := 8, rot := Vector3.ZERO, shade := 0.22) -> MB:
	var b := _buf(mat)
	var t := _xf(Vector3(x, y, z), rot)
	var dark := Color(col.r * (1.0 - shade), col.g * (1.0 - shade), col.b * (1.0 - shade), 1.0 - sway)
	var lite := Color(col.r, col.g, col.b, 1.0 - sway)
	var m2 := Vector2(mat, 0)
	var i0 := b.v.size()
	var slope := (rb - rt) / maxf(h, 0.0001)
	var circ := TAU * maxf(rt, rb)
	for s in seg + 1:
		var a := TAU * s / seg
		var ca := cos(a)
		var sa := sin(a)
		var nn := (t.basis * Vector3(ca, slope, sa)).normalized()
		b.v.append(t * Vector3(ca * rb, 0, sa * rb)); b.v.append(t * Vector3(ca * rt, h, sa * rt))
		b.n.append(nn); b.n.append(nn)
		b.c.append(dark); b.c.append(lite)
		var u := circ * s / seg
		b.uv.append(Vector2(u, 0)); b.uv.append(Vector2(u, h))
		b.uv2.append(m2); b.uv2.append(m2)
	for s in seg:
		var a0 := i0 + s * 2
		b.idx.append(a0); b.idx.append(a0 + 3); b.idx.append(a0 + 1); b.idx.append(a0); b.idx.append(a0 + 2); b.idx.append(a0 + 3)
	if rt > 0.004:
		var nt := (t.basis * Vector3.UP).normalized()
		var c0 := b.v.size()
		b.v.append(t * Vector3(0, h, 0)); b.n.append(nt); b.c.append(lite); b.uv.append(Vector2.ZERO); b.uv2.append(m2)
		for s in seg + 1:
			var a := TAU * s / seg
			b.v.append(t * Vector3(cos(a) * rt, h, sin(a) * rt)); b.n.append(nt); b.c.append(lite); b.uv.append(Vector2(cos(a) * rt, sin(a) * rt)); b.uv2.append(m2)
		for s in seg:
			b.idx.append(c0); b.idx.append(c0 + 1 + s); b.idx.append(c0 + 2 + s)
	return self

## Ellipsoid centred at (x,y,z). rough > 0 displaces vertices for rocks and foliage clumps.
func sph(r: float, x: float, y: float, z: float, col: Color, mat := COL, sc := Vector3.ONE, seg := 10, rings := 6, rough := 0.0, seed_ := 0, shade := 0.3) -> MB:
	var b := _buf(mat)
	var t := _xf(Vector3(x, y, z), Vector3.ZERO)
	var m2 := Vector2(mat, 0)
	var i0 := b.v.size()
	for ri in rings + 1:
		var ph := PI * ri / rings
		var sy := cos(ph)
		var sr := sin(ph)
		for s in seg + 1:
			var a := TAU * s / seg
			var dir := Vector3(cos(a) * sr, sy, sin(a) * sr)
			var rr := r
			if rough > 0.0:
				var si := s % seg
				var hsh := sin(float(si * 37 + ri * 101 + seed_ * 53) * 12.9898) * 43758.5453
				rr *= 1.0 + (hsh - floorf(hsh) - 0.5) * rough * (0.3 + sr)
			var p := Vector3(dir.x * sc.x, dir.y * sc.y, dir.z * sc.z) * rr
			var nn := (t.basis * Vector3(dir.x / sc.x, dir.y / sc.y, dir.z / sc.z)).normalized()
			var k := 1.0 - shade * (0.5 - sy * 0.5)
			b.v.append(t * p); b.n.append(nn)
			b.c.append(Color(col.r * k, col.g * k, col.b * k, 1.0 - sway * (0.5 + sy * 0.5)))
			b.uv.append(Vector2(float(s) / seg * r * 6.0, float(ri) / rings * r * 3.0)); b.uv2.append(m2)
	var w := seg + 1
	for ri in rings:
		for s in seg:
			var a0 := i0 + ri * w + s
			b.idx.append(a0); b.idx.append(a0 + w + 1); b.idx.append(a0 + 1); b.idx.append(a0); b.idx.append(a0 + w); b.idx.append(a0 + w + 1)
	return self

func _tri(b: Buf, t: Transform3D, p0: Vector3, p1: Vector3, p2: Vector3, c0: Color, c1: Color, c2: Color, u0: Vector2, u1: Vector2, u2: Vector2, m2: Vector2) -> void:
	var nn := (t.basis * (p2 - p0).cross(p1 - p0)).normalized()
	var i0 := b.v.size()
	b.v.append(t * p0); b.v.append(t * p1); b.v.append(t * p2)
	b.n.append(nn); b.n.append(nn); b.n.append(nn)
	b.c.append(c0); b.c.append(c1); b.c.append(c2)
	b.uv.append(u0); b.uv.append(u1); b.uv.append(u2)
	b.uv2.append(m2); b.uv2.append(m2); b.uv2.append(m2)
	b.idx.append(i0); b.idx.append(i0 + 1); b.idx.append(i0 + 2)

## Gable roof anchored at the eave centre. Ridge runs along x (or z when axis_z). lift raises the ridge ends.
func gable(w: float, h: float, d: float, x: float, y: float, z: float, col: Color, axis_z := false, lift := 0.0, mat := THATCH, end_col := Color(0.45, 0.33, 0.22), ends := true) -> MB:
	var b := _buf(mat)
	var t := _xf(Vector3(x, y, z), Vector3(0, PI * 0.5 if axis_z else 0.0, 0))
	var hw := w * 0.5
	var hd := d * 0.5
	var sl := Vector2(hd, h).length()
	var m2 := Vector2(mat, 0)
	var dark := Color(col.r * 0.68, col.g * 0.68, col.b * 0.68)
	var seg := 6 if lift > 0.0 else 1
	for s in seg:
		var t0 := float(s) / seg
		var t1 := float(s + 1) / seg
		var x0 := -hw + w * t0
		var x1 := -hw + w * t1
		var l0 := lift * pow(absf(t0 * 2.0 - 1.0), 2.2)
		var l1 := lift * pow(absf(t1 * 2.0 - 1.0), 2.2)
		for sgn: float in [1.0, -1.0]:
			var a := Vector3(x0, 0, hd * sgn)
			var bb := Vector3(x1, 0, hd * sgn)
			var c := Vector3(x1, h + l1, 0)
			var e := Vector3(x0, h + l0, 0)
			if sgn > 0:
				_tri(b, t, a, c, bb, dark, col, dark, Vector2(x0, 0), Vector2(x1, sl), Vector2(x1, 0), m2)
				_tri(b, t, a, e, c, dark, col, col, Vector2(x0, 0), Vector2(x0, sl), Vector2(x1, sl), m2)
			else:
				_tri(b, t, a, bb, c, dark, dark, col, Vector2(x0, 0), Vector2(x1, 0), Vector2(x1, sl), m2)
				_tri(b, t, a, c, e, dark, col, col, Vector2(x0, 0), Vector2(x1, sl), Vector2(x0, sl), m2)
	if ends:
		var ins := 0.1
		var eh := h * (1.0 - ins / hd) + lift * 0.8
		var ec := Color(end_col.r * 0.75, end_col.g * 0.75, end_col.b * 0.75)
		var mm := Vector2(WOOD, 0)
		for sgn: float in [1.0, -1.0]:
			var ex := sgn * (hw - ins)
			var a := Vector3(ex, 0, -(hd - ins))
			var bb := Vector3(ex, 0, hd - ins)
			var c := Vector3(ex, eh, 0)
			if sgn > 0:
				_tri(solid, t, a, c, bb, ec, end_col, ec, Vector2(0, 0), Vector2(hd, eh), Vector2(d, 0), mm)
			else:
				_tri(solid, t, a, bb, c, ec, ec, end_col, Vector2(0, 0), Vector2(d, 0), Vector2(hd, eh), mm)
	return self

## Hip roof anchored at the eave centre; rl = ridge length along x (0 gives a pyramid).
func hip(w: float, h: float, d: float, x: float, y: float, z: float, col: Color, rl := 0.0, axis_z := false, mat := THATCH) -> MB:
	var b := _buf(mat)
	var t := _xf(Vector3(x, y, z), Vector3(0, PI * 0.5 if axis_z else 0.0, 0))
	var hw := w * 0.5
	var hd := d * 0.5
	var r := rl * 0.5
	var m2 := Vector2(mat, 0)
	var dark := Color(col.r * 0.68, col.g * 0.68, col.b * 0.68)
	var A := Vector3(-hw, 0, hd)
	var B := Vector3(hw, 0, hd)
	var Cc := Vector3(hw, 0, -hd)
	var Dd := Vector3(-hw, 0, -hd)
	var R0 := Vector3(-r, h, 0)
	var R1 := Vector3(r, h, 0)
	var sl := Vector2(hd, h).length()
	var sl2 := Vector2(hw - r, h).length()
	_tri(b, t, A, R1, B, dark, col, dark, Vector2(-hw, 0), Vector2(r, sl), Vector2(hw, 0), m2)
	_tri(b, t, A, R0, R1, dark, col, col, Vector2(-hw, 0), Vector2(-r, sl), Vector2(r, sl), m2)
	_tri(b, t, Cc, R0, Dd, dark, col, dark, Vector2(-hw, 0), Vector2(r, sl), Vector2(hw, 0), m2)
	_tri(b, t, Cc, R1, R0, dark, col, col, Vector2(-hw, 0), Vector2(-r, sl), Vector2(r, sl), m2)
	_tri(b, t, B, R1, Cc, dark, col, dark, Vector2(-hd, 0), Vector2(0, sl2), Vector2(hd, 0), m2)
	_tri(b, t, Dd, R0, A, dark, col, dark, Vector2(-hd, 0), Vector2(0, sl2), Vector2(hd, 0), m2)
	return self

## A drooping leaf or palm frond growing from (x,y,z) along heading ry, raised by tilt (radians).
func frond(length: float, wid: float, droop: float, x: float, y: float, z: float, ry: float, tilt: float, col: Color, tip := Color(-1, 0, 0), paddle := false, fold := 0.5) -> MB:
	var b := leaf
	var t := base * Transform3D(Basis.from_euler(Vector3(-tilt, ry, 0)), Vector3(x, y, z))
	var seg := 4
	var m2 := Vector2(LEAF, 0)
	var i0 := b.v.size()
	var tipc := col if tip.r < 0.0 else tip
	for s in seg + 1:
		var tt := float(s) / seg
		var taper := (sin(minf(1.0, tt * 1.15) * PI) * 0.9 + 0.1) if paddle else (1.0 - tt * 0.85)
		var yy := -droop * tt * tt * length
		var cc := col.lerp(tipc, tt)
		cc.a = 1.0 - (sway * tt)
		for px: float in [-0.5, 0.0, 0.5]:
			var p := Vector3(px * wid * taper, yy - absf(px) * wid * taper * fold, tt * length)
			b.v.append(t * p)
			b.n.append((t.basis * Vector3(px * 0.6, 1.0, -droop * tt)).normalized())
			b.c.append(Color(cc.r * (1.0 - absf(px) * 0.25), cc.g * (1.0 - absf(px) * 0.25), cc.b * (1.0 - absf(px) * 0.25), cc.a))
			b.uv.append(Vector2(px, tt)); b.uv2.append(m2)
	for s in seg:
		for k in 2:
			var a0 := i0 + s * 3 + k
			b.idx.append(a0); b.idx.append(a0 + 3); b.idx.append(a0 + 1); b.idx.append(a0 + 1); b.idx.append(a0 + 3); b.idx.append(a0 + 4)
	return self

## Flat quad on the ground plane (decals, paths), facing up.
func quad(w: float, d: float, x: float, y: float, z: float, col: Color, mat := COL) -> MB:
	var b := _buf(mat)
	var t := _xf(Vector3(x, y, z), Vector3.ZERO)
	var m2 := Vector2(mat, 0)
	var i0 := b.v.size()
	var hw := w * 0.5
	var hd := d * 0.5
	var c := Color(col.r, col.g, col.b, 1.0 - sway)
	b.v.append(t * Vector3(-hw, 0, hd)); b.v.append(t * Vector3(hw, 0, hd)); b.v.append(t * Vector3(hw, 0, -hd)); b.v.append(t * Vector3(-hw, 0, -hd))
	b.uv.append(Vector2(0, 0)); b.uv.append(Vector2(w, 0)); b.uv.append(Vector2(w, d)); b.uv.append(Vector2(0, d))
	var nn := (t.basis * Vector3.UP).normalized()
	for k in 4:
		b.n.append(nn); b.c.append(c); b.uv2.append(m2)
	b.idx.append(i0); b.idx.append(i0 + 2); b.idx.append(i0 + 1); b.idx.append(i0); b.idx.append(i0 + 3); b.idx.append(i0 + 2)
	return self

# ---------- richer primitives ----------

## Adds one triangle between existing vertices, wound so that it faces the way their normals point.
func _face(b: Buf, ia: int, ib: int, ic: int) -> void:
	var g := (b.v[ic] - b.v[ia]).cross(b.v[ib] - b.v[ia])
	if g.dot(b.n[ia] + b.n[ib] + b.n[ic]) < 0.0:
		b.idx.append(ia); b.idx.append(ic); b.idx.append(ib)
	else:
		b.idx.append(ia); b.idx.append(ib); b.idx.append(ic)

func _shaded(col: Color, k: float) -> Color:
	return Color(col.r * k, col.g * k, col.b * k, 1.0 - sway)

## Solid of revolution about the y axis. profile lists (radius, height) points from bottom to top.
## For jars, turned posts, finials, domes, lanterns, drums, tree trunks with a flare.
func lathe(profile: PackedVector2Array, x: float, y: float, z: float, col: Color, mat := COL, seg := 10, rot := Vector3.ZERO, shade := 0.25) -> MB:
	var b := _buf(mat)
	var t := _xf(Vector3(x, y, z), rot)
	var m2 := Vector2(mat, 0)
	var n := profile.size()
	var i0 := b.v.size()
	var y0 := profile[0].y
	var y1 := profile[n - 1].y
	var rmax := 0.0
	for p in profile:
		rmax = maxf(rmax, p.x)
	var run := 0.0
	for k in n:
		var p := profile[k]
		var tan := profile[mini(k + 1, n - 1)] - profile[maxi(k - 1, 0)]
		var nr := Vector2(tan.y, -tan.x)
		nr = nr.normalized() if nr.length() > 0.00001 else Vector2(1, 0)
		if k > 0:
			run += p.distance_to(profile[k - 1])
		var f := clampf((p.y - y0) / (y1 - y0), 0.0, 1.0) if y1 != y0 else 1.0
		var cc := _shaded(col, 1.0 - shade * (1.0 - f))
		for s in seg + 1:
			var a := TAU * s / seg
			b.v.append(t * Vector3(cos(a) * p.x, p.y, sin(a) * p.x))
			b.n.append((t.basis * Vector3(cos(a) * nr.x, nr.y, sin(a) * nr.x)).normalized())
			b.c.append(cc)
			b.uv.append(Vector2(TAU * rmax * s / seg, run)); b.uv2.append(m2)
	var w := seg + 1
	for k in n - 1:
		for s in seg:
			var a0 := i0 + k * w + s
			_face(b, a0, a0 + w + 1, a0 + 1)
			_face(b, a0, a0 + w, a0 + w + 1)
	var rt := profile[n - 1].x
	if rt > 0.004:
		var nt := (t.basis * Vector3.UP).normalized()
		var c0 := b.v.size()
		var lite := _shaded(col, 1.0)
		b.v.append(t * Vector3(0, y1, 0)); b.n.append(nt); b.c.append(lite); b.uv.append(Vector2.ZERO); b.uv2.append(m2)
		for s in seg + 1:
			var a := TAU * s / seg
			b.v.append(t * Vector3(cos(a) * rt, y1, sin(a) * rt)); b.n.append(nt); b.c.append(lite); b.uv.append(Vector2(cos(a) * rt, sin(a) * rt)); b.uv2.append(m2)
		for s in seg:
			_face(b, c0, c0 + 1 + s, c0 + 2 + s)
	return self

## Round bar swept along a list of points: ropes, railings, branches, curved beams, tusks.
## r1 < 0 keeps the radius constant; otherwise it tapers from r0 to r1.
func tube(pts: PackedVector3Array, r0: float, col: Color, mat := COL, seg := 5, r1 := -1.0, shade := 0.2, caps := true) -> MB:
	var b := _buf(mat)
	var m2 := Vector2(mat, 0)
	var n := pts.size()
	if n < 2:
		return self
	var i0 := b.v.size()
	var run := 0.0
	var dirs: Array[Vector3] = []
	for k in n:
		var tg := (pts[mini(k + 1, n - 1)] - pts[maxi(k - 1, 0)]).normalized()
		dirs.append(tg)
		var ref := Vector3.UP if absf(tg.y) < 0.95 else Vector3.RIGHT
		var u := tg.cross(ref).normalized()
		var v := tg.cross(u).normalized()
		var r := r0 if r1 < 0.0 else lerpf(r0, r1, float(k) / (n - 1))
		if k > 0:
			run += pts[k].distance_to(pts[k - 1])
		for s in seg + 1:
			var a := TAU * s / seg
			var o := u * cos(a) + v * sin(a)
			b.v.append(base * (pts[k] + o * r))
			b.n.append((base.basis * o).normalized())
			b.c.append(_shaded(col, 1.0 - shade * (0.5 - o.y * 0.5)))
			b.uv.append(Vector2(TAU * r0 * s / seg, run)); b.uv2.append(m2)
	var w := seg + 1
	for k in n - 1:
		for s in seg:
			var a0 := i0 + k * w + s
			_face(b, a0, a0 + w + 1, a0 + 1)
			_face(b, a0, a0 + w, a0 + w + 1)
	if caps:
		for e in 2:
			var k := 0 if e == 0 else n - 1
			var nn := (base.basis * (dirs[k] * (-1.0 if e == 0 else 1.0))).normalized()
			var c0 := b.v.size()
			b.v.append(base * pts[k]); b.n.append(nn); b.c.append(_shaded(col, 1.0)); b.uv.append(Vector2.ZERO); b.uv2.append(m2)
			for s in seg + 1:
				b.v.append(b.v[i0 + k * w + s]); b.n.append(nn); b.c.append(_shaded(col, 1.0)); b.uv.append(Vector2.ZERO); b.uv2.append(m2)
			for s in seg:
				_face(b, c0, c0 + 1 + s, c0 + 2 + s)
	return self

## Ring lying flat (axis = y) centred at (x,y,z): well rims, wheels, wreaths, hoops. arc < TAU gives an arch piece.
func torus(big_r: float, r: float, x: float, y: float, z: float, col: Color, mat := COL, seg := 14, sides := 6, rot := Vector3.ZERO, arc := TAU, shade := 0.22) -> MB:
	var b := _buf(mat)
	var t := _xf(Vector3(x, y, z), rot)
	var m2 := Vector2(mat, 0)
	var i0 := b.v.size()
	for k in seg + 1:
		var a := arc * k / seg
		var c := Vector3(cos(a), 0, sin(a))
		for s in sides + 1:
			var ph := TAU * s / sides
			var o := c * cos(ph) + Vector3.UP * sin(ph)
			b.v.append(t * (c * big_r + o * r))
			b.n.append((t.basis * o).normalized())
			b.c.append(_shaded(col, 1.0 - shade * (0.5 - sin(ph) * 0.5)))
			b.uv.append(Vector2(arc * big_r * k / seg, TAU * r * s / sides)); b.uv2.append(m2)
	var w := sides + 1
	for k in seg:
		for s in sides:
			var a0 := i0 + k * w + s
			_face(b, a0, a0 + w + 1, a0 + 1)
			_face(b, a0, a0 + w, a0 + w + 1)
	return self

## Convex outline of (x, y) points extruded along z by depth, centred on z: gable walls, pediments,
## wedges, ramps, shaped boards, boat ribs. The outline may be given in either direction.
func extrude(outline: PackedVector2Array, depth: float, x: float, y: float, z: float, col: Color, mat := COL, rot := Vector3.ZERO, shade := 0.22) -> MB:
	var b := _buf(mat)
	var t := _xf(Vector3(x, y, z), rot)
	var m2 := Vector2(mat, 0)
	var n := outline.size()
	var lo := outline[0]
	var hi := outline[0]
	var mid := Vector2.ZERO
	for p in outline:
		lo = lo.min(p); hi = hi.max(p); mid += p / n
	var hz := depth * 0.5
	var span := maxf(hi.y - lo.y, 0.0001)
	for sgn: float in [1.0, -1.0]:
		var nn := (t.basis * Vector3(0, 0, sgn)).normalized()
		var c0 := b.v.size()
		for p in outline:
			b.v.append(t * Vector3(p.x, p.y, hz * sgn)); b.n.append(nn)
			b.c.append(_shaded(col, 1.0 - shade * (1.0 - (p.y - lo.y) / span)))
			b.uv.append(p - lo); b.uv2.append(m2)
		for k in range(1, n - 1):
			_face(b, c0, c0 + k, c0 + k + 1)
	var run := 0.0
	for k in n:
		var p0 := outline[k]
		var p1 := outline[(k + 1) % n]
		var e := p1 - p0
		var o := Vector2(e.y, -e.x).normalized()
		if o.dot((p0 + p1) * 0.5 - mid) < 0.0:
			o = -o
		var nn := (t.basis * Vector3(o.x, o.y, 0)).normalized()
		var c0 := b.v.size()
		var ln := e.length()
		for q: Array in [[p0, hz, run], [p1, hz, run + ln], [p1, -hz, run + ln], [p0, -hz, run]]:
			var pp: Vector2 = q[0]
			b.v.append(t * Vector3(pp.x, pp.y, q[1])); b.n.append(nn)
			b.c.append(_shaded(col, 1.0 - shade * (1.0 - (pp.y - lo.y) / span)))
			b.uv.append(Vector2(q[2], float(q[1]) + hz)); b.uv2.append(m2)
		_face(b, c0, c0 + 1, c0 + 2)
		_face(b, c0, c0 + 2, c0 + 3)
		run += ln
	return self

## Curved Malay roof anchored at the eave centre; the ridge runs along x (or z when axis_z).
## curve > 0 makes the slopes sag (steep at the ridge, shallow at the eaves); lift raises the ridge ends;
## flare kicks the eave corners up; thick gives the roof a visible edge. ends closes the gables with boards.
func roof(w: float, h: float, d: float, x: float, y: float, z: float, col: Color, axis_z := false, curve := 0.35, lift := 0.0, flare := 0.0, thick := 0.05, mat := THATCH, ends := true, end_col := Color(0.45, 0.33, 0.22), end_inset := 0.1) -> MB:
	var b := _buf(mat)
	var t := _xf(Vector3(x, y, z), Vector3(0, PI * 0.5 if axis_z else 0.0, 0))
	var hw := w * 0.5
	var hd := d * 0.5
	var m2 := Vector2(mat, 0)
	var nu := 8 if (lift != 0.0 or flare != 0.0) else 1
	var nv := 5 if curve != 0.0 else 1
	var sl := Vector2(hd, h).length()
	var edge := _shaded(col, 0.5)
	var prof := func(u: float, v: float, sgn: float) -> Vector3:
		var e := pow(absf(u * 2.0 - 1.0), 2.2)
		return Vector3(-hw + w * u, h * pow(v, 1.0 + curve) + lift * e * v + flare * e * (1.0 - v), sgn * hd * (1.0 - v))
	for sgn: float in [1.0, -1.0]:
		var i0 := b.v.size()
		for iu in nu + 1:
			for iv in nv + 1:
				var u := float(iu) / nu
				var v := float(iv) / nv
				var p: Vector3 = prof.call(u, v, sgn)
				var du: Vector3 = prof.call(minf(u + 0.02, 1.0), v, sgn) - prof.call(maxf(u - 0.02, 0.0), v, sgn)
				var dv: Vector3 = prof.call(u, minf(v + 0.02, 1.0), sgn) - prof.call(u, maxf(v - 0.02, 0.0), sgn)
				var nn := du.cross(dv).normalized()
				if nn.y < 0.0:
					nn = -nn
				b.v.append(t * p); b.n.append((t.basis * nn).normalized())
				b.c.append(_shaded(col, 0.68 + 0.32 * v))
				b.uv.append(Vector2(p.x, v * sl)); b.uv2.append(m2)
		var row := nv + 1
		for iu in nu:
			for iv in nv:
				var a0 := i0 + iu * row + iv
				_face(b, a0, a0 + row + 1, a0 + 1)
				_face(b, a0, a0 + row, a0 + row + 1)
		if thick > 0.0:
			# eave edge
			var mm := Vector2(COL, 0)
			var ne := (t.basis * Vector3(0, 0, sgn)).normalized()
			var e0 := b.v.size()
			for iu in nu + 1:
				var p: Vector3 = prof.call(float(iu) / nu, 0.0, sgn)
				b.v.append(t * p); b.v.append(t * (p - Vector3(0, thick, 0)))
				b.n.append(ne); b.n.append(ne); b.c.append(edge); b.c.append(_shaded(col, 0.4))
				b.uv.append(Vector2.ZERO); b.uv.append(Vector2.ZERO); b.uv2.append(mm); b.uv2.append(mm)
			for iu in nu:
				_face(b, e0 + iu * 2, e0 + iu * 2 + 2, e0 + iu * 2 + 3)
				_face(b, e0 + iu * 2, e0 + iu * 2 + 3, e0 + iu * 2 + 1)
			# rake edges at both gable ends
			for u: float in [0.0, 1.0]:
				var nr := (t.basis * Vector3(u * 2.0 - 1.0, 0, 0)).normalized()
				var r0 := b.v.size()
				for iv in nv + 1:
					var p: Vector3 = prof.call(u, float(iv) / nv, sgn)
					b.v.append(t * p); b.v.append(t * (p - Vector3(0, thick, 0)))
					b.n.append(nr); b.n.append(nr); b.c.append(edge); b.c.append(_shaded(col, 0.4))
					b.uv.append(Vector2.ZERO); b.uv.append(Vector2.ZERO); b.uv2.append(mm); b.uv2.append(mm)
				for iv in nv:
					_face(b, r0 + iv * 2, r0 + iv * 2 + 2, r0 + iv * 2 + 3)
					_face(b, r0 + iv * 2, r0 + iv * 2 + 3, r0 + iv * 2 + 1)
	if ends:
		var mm := Vector2(WOOD, 0)
		var k := (hd - end_inset) / hd
		for sx: float in [1.0, -1.0]:
			var ex := sx * (hw - end_inset)
			var u := (ex + hw) / w
			var nn := (t.basis * Vector3(sx, 0, 0)).normalized()
			var c0 := solid.v.size()
			solid.v.append(t * Vector3(ex, 0, 0)); solid.n.append(nn); solid.c.append(_shaded(end_col, 0.75)); solid.uv.append(Vector2(hd, 0)); solid.uv2.append(mm)
			var cnt := 0
			for sgn: float in [1.0, -1.0]:
				for iv in nv + 1:
					var v := float(iv) / nv if sgn > 0.0 else 1.0 - float(iv) / nv
					var p: Vector3 = prof.call(u, v, sgn)
					solid.v.append(t * Vector3(ex, p.y * k, p.z * k)); solid.n.append(nn)
					solid.c.append(_shaded(end_col, 0.75 + 0.25 * v)); solid.uv.append(Vector2(p.z * k + hd, p.y * k)); solid.uv2.append(mm)
					cnt += 1
			for q in cnt - 1:
				_face(solid, c0, c0 + 1 + q, c0 + 2 + q)
	return self

func is_empty() -> bool:
	return solid.v.is_empty() and leaf.v.is_empty()

func build() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for pair in [[solid, mat_solid], [leaf, mat_leaf]]:
		var b: Buf = pair[0]
		if b.v.is_empty():
			continue
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = b.v
		arr[Mesh.ARRAY_NORMAL] = b.n
		arr[Mesh.ARRAY_COLOR] = b.c
		arr[Mesh.ARRAY_TEX_UV] = b.uv
		arr[Mesh.ARRAY_TEX_UV2] = b.uv2
		arr[Mesh.ARRAY_INDEX] = b.idx
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		mesh.surface_set_material(mesh.get_surface_count() - 1, pair[1])
	solid = Buf.new()
	leaf = Buf.new()
	reset()
	return mesh

func instance(shadows := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = build()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
