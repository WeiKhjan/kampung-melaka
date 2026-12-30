class_name Bodies
extends RefCounted
## What the game takes a wild plant to be: how tall a tree is (the taller, the longer it takes to fall: Felling) and how
## far a trunk or a bush reaches (people walk round it: Terrain.bars). This is not read off the picture. A plant can be
## drawn anew, with more leaves or fewer, and the kampung lives on exactly as it did.
## So here the plants stand in the plain form they had before they were drawn softly (Green). It is never shown.
## In the wild (of) they are measured once while the land is made. In a building (enter, leave) the plain form is noted
## beside what is drawn, and the map of where people walk there (Solid) is read from it (surface). Either way the plain
## form takes the throws of the dice, so that whatever comes after a plant keeps its place and its shape.

const GRASS := ["fern", "tuft", "wild", "reeds", "clump", "tea"]   # nobody walks round these: only their throws count
const FIRM := ["rain", "rain2", "tall", "canopy", "palm", "nipah", "mangrove", "bush", "flower"]

static var on := false      # Props._mass and Props._feather give their plain forms (below)

## The body of a plant, or null for one that is in nobody's way. `rng` goes on as it always did.
static func of(land: Terrain, kname: String, variant: int, rng: RandomNumberGenerator) -> ArrayMesh:
	if kname in GRASS:
		_throw(kname, rng)
		return null
	var b := MB.new()
	on = true
	if kname in ["bush", "flower"]:
		bush(b, rng, kname == "flower")
	else:
		land._grow(kname, variant, b, rng)
	on = false
	return b.build()

# ---------- in a building ----------

static var _in := false    # (a pot holds a bush, a bush has flowers: only the outermost of them is noted)

## A plant of a building begins: true if its plain form is to be drawn into b.bodies now. Then `leave` when it is drawn.
static func enter(b: MB) -> bool:
	if _in or not b.split_fire:   # (only Models.mesh sets that: nobody asks a loose thing where to walk)
		return false
	_in = true
	if b.bodies == null:
		b.bodies = MB.new()
	b.bodies.base = b.base
	b.cuts.append_array([b.solid.idx.size(), b.leaf.idx.size(), b.bodies.solid.idx.size(), b.bodies.leaf.idx.size()])
	return true

static func leave(b: MB) -> void:
	b.cuts.append_array([b.solid.idx.size(), b.leaf.idx.size(), b.bodies.solid.idx.size(), b.bodies.leaf.idx.size()])
	_in = false

## What was built in `m` has been set into `b`, moved by `x`: the plain forms of its plants go along. `solid` and `leaf`
## are how many indices b had before.
static func merge(b: MB, m: MB, x: Transform3D, solid: int, leaf: int) -> void:
	if m.bodies == null or not b.split_fire:
		return
	if b.bodies == null:
		b.bodies = MB.new()
	var from := [solid, leaf, b.bodies.solid.idx.size(), b.bodies.leaf.idx.size()]
	for pair: Array in [[b.bodies.solid, m.bodies.solid], [b.bodies.leaf, m.bodies.leaf]]:
		var d: MB.Buf = pair[0]
		var s: MB.Buf = pair[1]
		var i0 := d.v.size()
		d.v.append_array(x * s.v)
		for i in s.idx:
			d.idx.append(i0 + i)
	for k in m.cuts.size():
		b.cuts.append(m.cuts[k] + int(from[k % 4]))

## The same dice as they lie now: what is drawn throws these, the plain form the others.
static func twin(rng: RandomNumberGenerator) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.state = rng.state
	return r

## A surface of a building's mesh as [corners, indices], with the plain form of every plant in the place of the one drawn.
## Empty if nothing else but plants is on it.
static func surface(m: ArrayMesh, s: int) -> Array:
	var arr := m.surface_get_arrays(s)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ix := PackedInt32Array()
	if arr[Mesh.ARRAY_INDEX] != null:
		ix = arr[Mesh.ARRAY_INDEX]
	if ix.is_empty():
		ix = PackedInt32Array(range(v.size()))
	if not m.has_meta(&"bodies"):
		return [v, ix]
	var e: Array = m.get_meta(&"bodies")   # [which surface is which, the cuts, corners and indices of the solid and of the leafy part]
	var k: int = e[0][s]
	if k > 1:
		return [v, ix]
	var cuts: PackedInt32Array = e[1]
	var pv: PackedVector3Array = e[2 + k * 2]
	var px: PackedInt32Array = (e[3 + k * 2] as PackedInt32Array).duplicate()
	for n in px.size():
		px[n] += v.size()
	var out := PackedInt32Array()
	var at := 0
	for c in range(0, cuts.size(), 8):
		out.append_array(ix.slice(at, cuts[c + k]))
		out.append_array(px.slice(cuts[c + 2 + k], cuts[c + 6 + k]))
		at = cuts[c + 4 + k]
	out.append_array(ix.slice(at))
	return [] if out.is_empty() else [v + pv, out]

# ---------- the plain forms ----------

static func _r(rng: RandomNumberGenerator, a: float, b: float) -> float:
	return rng.randf_range(a, b)

static func _throw(kname: String, rng: RandomNumberGenerator) -> void:
	var n := 0
	match kname:
		"fern": n = 7 * 8
		"tuft": n = 7 * 6
		"wild": n = 3 * 4
		"reeds": n = 14 * 6 + 3
		"tea": n = 2 * (2 + 5 * 5 + 1 + 15 * 6)
		"clump":
			for i in 16:
				for k in 4:
					rng.randf_range(0.0, 1.0)
				rng.randf()
	for k in n:
		rng.randf_range(0.0, 1.0)

## A crown or the body of a shrub: a lumpy core under large leaves.
static func mass(b: MB, c: Vector3, rad: Vector3, leaves: int, size: float, rng: RandomNumberGenerator, seg: int, shrub := false) -> void:
	var f := b.solid
	var i0 := f.v.size()
	var lat := [1.0, 0.66, -0.12]
	for ri in 3:
		for s in seg:
			var a := TAU * (s + 0.5 * (ri % 2)) / seg
			var y: float = lat[ri]
			var hr := sqrt(maxf(0.0, 1.0 - y * y)) if ri > 0 else 0.0
			var d := Vector3(cos(a) * hr, y, sin(a) * hr)
			_solid(b, c + d * rad * (0.9 if ri == 0 else _r(rng, 0.8, 0.98)))
			rng.randf_range(0.0, 1.0)   # (its shade)
	for ri in 2:
		for s in seg:
			var a0 := i0 + ri * seg + s
			var a1 := i0 + ri * seg + (s + 1) % seg
			var b0 := a0 + seg
			var b1 := a1 + seg
			if ri % 2 == 0:
				if ri > 0: b._face(f, a0, b0, a1)
				b._face(f, a1, b0, b1)
			else:
				b._face(f, a0, b0, b1)
				b._face(f, a0, b1, a1)
	var ph := _r(rng, 0, TAU)
	for k in leaves:   # spiralling down from the top
		var y := 1.0 - pow((k + 0.5) / leaves, 1.15) * 1.3
		var a := ph + k * 2.39996 + _r(rng, -0.25, 0.25)
		var hr := sqrt(1.0 - y * y)
		var d := Vector3(cos(a) * hr, y, sin(a) * hr)
		var n := (d / rad).normalized()
		var down := Vector3(cos(a), 0, sin(a)).lerp(Vector3.DOWN, 0.55 - y * 0.35)
		down = (down - n * n.dot(down)).normalized().rotated(n, _r(rng, -0.8, 0.8))
		var sz := size * _r(rng, 0.8, 1.25)
		var p := c + d * rad * 0.96
		for q in 2:
			rng.randf_range(0.0, 1.0)   # (its colour)
		var lift := _r(rng, 0.1, 0.42)
		if shrub:
			var root := p - down * sz * 0.5
			var axis := down + n * lift
			var across := n.cross(down)
			var j := b.leaf.v.size()
			_leafy(b, root + axis * sz * 0.46 + n * sz * 0.10)
			for q in 8:
				var angle := q * PI * 0.25
				var t := 0.5 - 0.5 * cos(angle)
				var w := sin(angle) * (0.40 - t * 0.17)
				_leafy(b, root + (axis * t + across * w) * sz)
			for q in 8:
				b._face(b.leaf, j, j + 1 + q, j + 1 + (q + 1) % 8)
			continue
		Props._leaf(b, p - down * sz * 0.45, p + down * sz * 0.6 + n * sz * lift, n.cross(down) * sz * 0.31, n, Color.WHITE, Color.WHITE)

## A frond with a few broad leaflets on both sides.
static func feather(b: MB, o: Vector3, ry: float, length: float, rise: float, droop: float, wid: float, pairs: int, hang: float, rib: bool) -> void:
	var fwd := Vector3(sin(ry), 0, cos(ry))
	var side := Vector3(cos(ry), 0, -sin(ry))
	var at := func(t: float) -> Vector3:
		return o + fwd * length * (t - 0.18 * t * t * droop) + Vector3.UP * length * (rise * t - droop * t * t)
	for k in pairs:
		var t := 0.14 + 0.86 * float(k) / pairs
		var p: Vector3 = at.call(t)
		var q: Vector3 = at.call(minf(t + 0.1, 1.0))
		var ax := (q - p).normalized()
		var n0 := side.cross(ax)
		if n0.y < 0.0:
			n0 = -n0
		var w := wid * (0.45 + 0.55 * sin(minf(1.0, t * 1.1 + 0.18) * PI))
		for s: float in [-1.0, 1.0]:
			var out := (side * s + ax * 0.75 - n0 * hang).normalized()
			Props._leaf(b, p, p + out * w, ax * length * 0.62 / pairs, n0, Color.WHITE, Color.WHITE, 0.35)
	if not rib:
		return
	var a0: Vector3 = o
	for k in 3:
		var a1: Vector3 = at.call((k + 1) / 3.0)
		Props._leaf(b, a0 + Vector3(0, 0.006, 0), a1 + Vector3(0, 0.006, 0), side * length * 0.016, Vector3.UP, Color.WHITE, Color.WHITE, 0.5)
		a0 = a1

static func bush(b: MB, rng: RandomNumberGenerator, blooms: bool) -> void:
	rng.randf_range(0.0, 1.0)   # (its green)
	var turn := _r(rng, 0, TAU)
	for i in 2:
		var a := turn + PI * i
		var cr := 0.23 if i == 0 else 0.17
		mass(b, Vector3(cos(a) * 0.1, cr * 0.62, sin(a) * 0.1), Vector3(cr, cr * 0.86, cr), 22 if i == 0 else 15, 0.17, rng, 5, true)
	if not blooms:
		return
	for i in 5:
		var a := turn + TAU * i / 5.0 + _r(rng, -0.3, 0.3)
		var n := Vector3(cos(a), _r(rng, 0.5, 1.1), sin(a)).normalized()
		var sprig := Vector3(0, 0.12, 0) + Vector3(cos(turn), 0, sin(turn)) * (0.07 if i == 0 else 0.0)
		var p := sprig + n * Vector3(0.26, 0.29, 0.26)
		Props.stem(b, sprig, p, 0.006)
		flower(b, p, n, 0.075)

static func flower(b: MB, p: Vector3, n: Vector3, r: float, petals := 5) -> void:
	Props.bloom(b, p, n, r, Color.WHITE, Color.WHITE, petals, 0.51)
	var end := p + n * r * 0.12
	if r >= 0.06:
		end += (n + n.cross(Vector3.RIGHT) * 0.3) * r * 0.52
		b.tube(PackedVector3Array([p, end]), r * 0.075, Color.WHITE, MB.LEAF, 5, r * 0.047)
	var j := b.leaf.v.size()
	var u := n.cross(Vector3.RIGHT if absf(n.x) < 0.9 else Vector3.FORWARD).normalized()
	var radius := r * (0.14 if r >= 0.06 else 0.225)
	_leafy(b, end + n * radius)
	for k in 10:
		_leafy(b, end + (u.rotated(n, TAU * k / 10.0) - n * 0.36) * radius)
	for k in 10:
		b._face(b.leaf, j, j + k + 1, j + (k + 1) % 10 + 1)

static func fern(b: MB, rng: RandomNumberGenerator) -> void:
	for i in 7:
		feather(b, Vector3(0, 0.02, 0), TAU * i / 7.0 + _r(rng, -0.2, 0.2), _r(rng, 0.38, 0.58), _r(rng, 0.8, 1.2), _r(rng, 0.9, 1.15), 0.15, 5, 0.15, false)
		for q in 4:
			rng.randf_range(0.0, 1.0)   # (its greens)

static func tuft(b: MB, rng: RandomNumberGenerator) -> void:
	for i in 7:
		var a := TAU * i / 7.0 + _r(rng, -0.4, 0.4)
		var d := Vector3(cos(a), 0, sin(a))
		var o := d * _r(rng, 0.02, 0.09)
		var tip := o + d * _r(rng, 0.07, 0.17) + Vector3.UP * _r(rng, 0.11, 0.23)
		var side := Vector3(-d.z, 0, d.x)
		for q in 2:
			rng.randf_range(0.0, 1.0)   # (its green)
		_blade(b, o, tip, side * 0.016)
		if i % 2 == 0:
			var root := o + d * 0.091
			_blade(b, root, root + (tip - o) * 0.68 + side * 0.07, (side - d) * 0.010)

static func wildflower(b: MB, rng: RandomNumberGenerator) -> void:
	for i in 3:
		var a := TAU * i / 3.0 + _r(rng, -0.6, 0.6)
		var p := Vector3(cos(a) * _r(rng, 0.07, 0.19), _r(rng, 0.13, 0.23), sin(a) * _r(rng, 0.07, 0.19))
		var root := Vector3(p.x * 0.6, 0, p.z * 0.6)
		var d := Vector3(cos(a), 0, sin(a))
		Props.stem(b, root, p, 0.003)
		_blade(b, root, root + d * 0.065 + Vector3.UP * 0.072, d.cross(Vector3.UP) * 0.014)
		flower(b, p, (Vector3.UP + d * 0.43).normalized(), 0.059 + 0.009 * sin(a))

static func reeds(b: MB, rng: RandomNumberGenerator) -> void:
	for i in 14:
		var a := TAU * i / 14.0 + _r(rng, -0.3, 0.3)
		var d := Vector3(cos(a), 0, sin(a))
		var o := d * _r(rng, 0.02, 0.16)
		_blade(b, o, o + d * _r(rng, 0.06, 0.24) + Vector3.UP * _r(rng, 0.36, 0.68), Vector3(-d.z, 0, d.x) * 0.014)
		for q in 2:
			rng.randf_range(0.0, 1.0)   # (its green)

## The bush of a pot.
static func potted(b: MB, x: float, y: float, z: float) -> void:
	b.sph(0.1, x, y + 0.17, z, Color.WHITE, MB.TURF, Vector3(1, 0.95, 1), 6, 4, 0.4, 2)
	for k in 3:
		b.sph(0.03, x + [0.06, -0.03, 0.03][k], y + [0.22, 0.25, 0.17][k], z + [0.03, 0.05, 0.09][k], Color.WHITE, MB.FEATHER, Vector3.ONE, 4, 3)

static func bed_flower(b: MB, x: float, z: float, h: float) -> void:
	var a := x * 12.0 + z * 7.0
	var d := Vector3(cos(a), 0, sin(a))
	var root := Vector3(x, 0, z)
	var tip := root + Vector3.UP * (h + 0.02) + d * 0.028
	Props.stem(b, root, tip, 0.004)
	for k in 5:
		var dir := d.rotated(Vector3.UP, 2.4 * k)
		_blade(b, root, root + dir * 0.076 + Vector3.UP * (0.055 + 0.014 * k), dir.cross(Vector3.UP) * 0.026)
	flower(b, tip, (Vector3.UP + d * 0.5).normalized(), 0.061)

static func topiary(b: MB, x: float, z: float) -> void:
	b.sph(0.12, x, 0.32, z, Color.WHITE, MB.LEAF, Vector3.ONE, 7, 5, 0.2, 3)
	b.sph(0.075, x, 0.47, z, Color.WHITE, MB.LEAF, Vector3.ONE, 6, 4, 0.2, 5)

static func blades(b: MB, x: float, y: float, z: float, n: int, h: float, k: int, spread: float) -> void:
	for i in n:
		var a := TAU * Models._w_h(k * 7 + i, 1)
		var o := Vector3(x + (Models._w_h(k + i * 3, 2) - 0.5) * 2.0 * spread, y, z + (Models._w_h(k + i * 5, 3) - 0.5) * 2.0 * spread)
		var side := Vector3(cos(a), 0, sin(a)) * h * 0.105
		_blade(b, o, o + Vector3(-sin(a) * h * 0.45, h * (0.7 + 0.5 * Models._w_h(k + i, 4)), cos(a) * h * 0.45), side)

static func sapling(b: MB, x: float, y: float, z: float, h: float, seed_: int) -> void:
	b.sph(0.026 + h * 0.15, x, y + h * 0.8, z, Color.WHITE, MB.TURF, Vector3(1.0, 0.75, 1.0), 6, 4, 0.3, seed_)
	if h > 0.14:
		b.sph(0.02 + h * 0.11, x + 0.015, y + h * 1.06, z - 0.01, Color.WHITE, MB.TURF, Vector3(0.9, 0.9, 0.9), 6, 3, 0.3, seed_ + 3)

## One of the marigolds in rows: the i-th of the j-th.
static func marigold(b: MB, p: Vector3, i: int, j: int, rng: RandomNumberGenerator) -> void:
	rng.randf()   # (its green)
	b.sph(0.085, p.x, p.y + 0.05, p.z, Color.WHITE, MB.TURF, Vector3(1, 0.8, 1), 5, 2, 0.3, i * 4 + j, 0.5)
	for q in 3 if (i + j) % 3 == 0 else 2:
		var a := q * 2.3 + i + j * 1.7
		b.cyl(0.03, 0.045, 0.036, p.x + cos(a) * 0.052, p.y + 0.105 + 0.015 * q, p.z + sin(a) * 0.052, Color.WHITE, MB.FEATHER, 4, Vector3(0, a, 0), 0.35)

## A clipped hedge from x0 on, `ln` long.
static func hedge(b: MB, x0: float, ln: float) -> void:
	var xc := x0 + ln * 0.5
	b.box(ln, 0.275, 0.17, xc, 0, 0, Color.WHITE, MB.TURF, Vector3.ZERO, 0.45)
	b.quad(ln, 0.17, xc, 0.279, 0, Color.WHITE, MB.TURF)
	var n := int(round(ln / 0.072))
	for k in n:
		var x := x0 + (k + 0.5) * ln / n
		for q in 6:   # two on each face, two rows on top
			var h := Models._w_h(k * 6 + q + int(x0 * 40.0) + 60, 41)
			var side := [1.0, 1.0, -1.0, -1.0, 0.0, 0.0][q] as float
			var y := [0.09, 0.2, 0.09, 0.2, 0.285, 0.285][q] as float + 0.05 * (h - 0.5) * (1.0 if q < 4 else 0.2)
			var nn := Vector3(0, 0.35, side).normalized() if q < 4 else Vector3.UP
			var p := Vector3(x + 0.04 * (h - 0.5), y, 0.088 * side + (0.05 * (2 * q - 9) if q > 3 else 0.0))
			var up := Vector3(0.5 * (h - 0.5), -0.7, side * 0.55) if q < 4 else Vector3(cos(h * 6.0), 0.12, sin(h * 6.0))
			Props._leaf(b, p - up * 0.05, p + up * 0.075 + nn * 0.012, nn.cross(up).normalized() * 0.042, nn, Color.WHITE, Color.WHITE)

static func _blade(b: MB, root: Vector3, tip: Vector3, side: Vector3) -> void:
	Props.blade(b, root, tip, side, Color.WHITE, Color.WHITE, 0.0)

static func _leafy(b: MB, p: Vector3) -> void:
	Props._plant_vertex(b, p, Vector3.UP, Color.WHITE, 0.0, Vector2.ZERO)

static func _solid(b: MB, p: Vector3) -> void:
	var f := b.solid
	f.v.append(b.base * p)
	f.n.append(Vector3.UP)
	f.c.append(Color.WHITE)
	f.uv.append(Vector2.ZERO)
	f.uv2.append(Vector2(MB.LEAFAGE, 0))
