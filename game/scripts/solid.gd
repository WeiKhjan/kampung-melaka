class_name Solid
extends RefCounted
## Where a person can stand and walk inside a building, read off its model: the plot is cut into small cells and each cell
## remembers at which heights there is something. From that follow floors, steps, doorways and walls, for any building at any
## level, without a word of extra data. Worked out a little at a time, the first time a walker comes near.

const CELL := 0.1
const SLICE := 0.06
const TALL := 30            # slices looked at (1.8)
const HEAD := 8             # free slices a grown-up needs above the feet
const STEP := 0.17          # the highest step taken without climbing

const ON_WATER := ["jeti", "pelabuhan"]

class Grid:
	var w := 0
	var h := 0
	var bits := PackedInt32Array()
	var tops := PackedFloat32Array()
	var ready := false
	var mesh: ArrayMesh
	var surf := 0
	var tri := 0
	var vs := PackedVector3Array()
	var ix := PackedInt32Array()

static var _all := {}
static var _busy: Array[Grid] = []

static func of(b: Game.Bld) -> Grid:
	var key := "%s%d/%d" % [b.id, b.lvl, b.variant]
	if _all.has(key):
		return _all[key]
	var g := Grid.new()
	g.w = int(ceil(b.plan().x / CELL))   # tools
	g.h = int(ceil((b.plan().y + (1.0 if b.id in ON_WATER else 0.0)) / CELL))   # a pier runs out beyond its plot
	g.bits.resize(g.w * g.h)
	g.tops.resize(g.w * g.h * TALL)
	g.mesh = b.mesh.mesh as ArrayMesh
	if g.mesh == null:
		g.ready = true
	else:
		_busy.append(g)
	_all[key] = g
	return g

## Goes on reading models for a few milliseconds.
static func work(ms := 3.0) -> void:
	if _busy.is_empty():
		return
	var until := Time.get_ticks_usec() + int(ms * 1000.0)
	while not _busy.is_empty() and Time.get_ticks_usec() < until:
		var g := _busy[0]
		if g.tri >= g.ix.size():
			if g.surf >= g.mesh.get_surface_count():
				g.ready = true
				g.vs = PackedVector3Array()
				g.ix = PackedInt32Array()
				_busy.remove_at(0)
				continue
			var arr := g.mesh.surface_get_arrays(g.surf)
			g.surf += 1
			g.vs = arr[Mesh.ARRAY_VERTEX]
			g.tri = 0
			if arr[Mesh.ARRAY_INDEX] != null and not (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty():
				g.ix = arr[Mesh.ARRAY_INDEX]
			else:
				g.ix = PackedInt32Array(range(g.vs.size()))
			continue
		# most triangles are smaller than a cell: one mark in the middle is enough for them
		var vs := g.vs
		var ix := g.ix
		var tri := g.tri
		var end := mini(tri + 900, ix.size())
		var w := g.w
		var h := g.h
		while tri < end:
			var a := vs[ix[tri]]
			var b := vs[ix[tri + 1]]
			var c := vs[ix[tri + 2]]
			tri += 3
			if a.y > 1.8 and b.y > 1.8 and c.y > 1.8:
				continue
			var ab := (b - a).abs()
			var ac := (c - a).abs()
			if ab.x + ab.y + ab.z > 0.11 or ac.x + ac.y + ac.z > 0.11:
				_fill(g, a, b, c)
				continue
			var p := (a + b + c) * 0.33333
			if p.y < 0.03 or p.y >= 1.8 or p.x < 0.0 or p.z < 0.0:
				continue
			var x := int(p.x * 10.0)
			var z := int(p.z * 10.0)
			if x < w and z < h:
				var q := z * w + x
				var s := int(p.y / SLICE)
				g.bits[q] |= 1 << s
				if p.y > g.tops[q * TALL + s]:
					g.tops[q * TALL + s] = p.y
		g.tri = tri

static func _fill(g: Grid, a: Vector3, b: Vector3, c: Vector3) -> void:
	var lo := minf(a.y, minf(b.y, c.y))
	var hi := maxf(a.y, maxf(b.y, c.y))
	if hi < 0.03 or lo > TALL * SLICE:
		return
	var n := clampi(int(ceil(maxf(a.distance_to(b), maxf(b.distance_to(c), c.distance_to(a))) / 0.06)), 1, 80)
	for i in n + 1:
		for j in n + 1 - i:
			var p := a + (b - a) * (float(i) / n) + (c - a) * (float(j) / n)
			var s := int(p.y / SLICE)
			if p.y < 0.03 or s >= TALL:
				continue
			var x := int(p.x / CELL)
			var z := int(p.z / CELL)
			if x < 0 or z < 0 or x >= g.w or z >= g.h or p.x < 0.0 or p.z < 0.0:
				continue
			var q := z * g.w + x
			g.bits[q] |= 1 << s
			g.tops[q * TALL + s] = maxf(g.tops[q * TALL + s], p.y)

## The height of the floor at a point of the plot for someone whose feet are at `feet`; -1 where they cannot stand.
static func floor_at(g: Grid, x: float, z: float, feet: float, up := STEP, wet := false) -> float:
	if not g.ready:
		return -1.0
	var cx := int(floor(x / CELL))
	var cz := int(floor(z / CELL))
	if cx < 0 or cz < 0 or cx >= g.w or cz >= g.h:
		return -1.0 if wet else 0.0
	var q := cz * g.w + cx
	var m := g.bits[q]
	if m == 0:
		return -1.0 if wet else 0.0
	for s in range(mini(TALL - HEAD, int((feet + up) / SLICE) + 1), -1, -1):
		if s > 0 and not (m & (1 << (s - 1))):
			continue
		var top := g.tops[q * TALL + s - 1] if s > 0 else 0.0
		if top > feet + up or (s == 0 and wet):
			continue
		if (m >> s) & ((1 << HEAD) - 1) == 0:
			return top
	return -1.0

# ---------- a building opened up ----------

class Low:
	var src: ArrayMesh
	var out := ArrayMesh.new()
	var y := 0.0
	var surf := 0
	var ready := false

static var _lows := {}

## The same building with everything above height y taken off, for looking inside; null until it has been made.
static func low(b: Game.Bld, y: float) -> ArrayMesh:
	var lv := int(round(y * 10.0))
	var key := "%s%d/%d/%d" % [b.id, b.lvl, b.variant, lv]
	var l: Low = _lows.get(key)
	if l == null:
		l = Low.new()
		l.src = Models.mesh(b.id, b.lvl, b.variant)
		l.y = lv * 0.1
		if _lows.size() > 12:
			_lows.clear()
		_lows[key] = l
	if not l.ready:
		if l.surf >= l.src.get_surface_count():
			l.ready = true
		else:
			_lower(l)
	return l.out if l.ready else null

static func _lower(l: Low) -> void:
	var arr := l.src.surface_get_arrays(l.surf)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ix := PackedInt32Array()
	if arr[Mesh.ARRAY_INDEX] != null:
		ix = arr[Mesh.ARRAY_INDEX]
	if ix.is_empty():
		ix = PackedInt32Array(range(vs.size()))
	var keep := PackedInt32Array()
	var y := l.y
	for k in range(0, ix.size(), 3):
		if vs[ix[k]].y < y or vs[ix[k + 1]].y < y or vs[ix[k + 2]].y < y:
			keep.append(ix[k])
			keep.append(ix[k + 1])
			keep.append(ix[k + 2])
	if not keep.is_empty():
		for k in vs.size():
			if vs[k].y > y:
				vs[k].y = y
		arr[Mesh.ARRAY_VERTEX] = vs
		arr[Mesh.ARRAY_INDEX] = keep
		var n := l.out.get_surface_count()
		l.out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, l.src.surface_get_format(l.surf) & ~((1 << Mesh.ARRAY_INDEX) | ((1 << Mesh.ARRAY_INDEX) - 1)))
		l.out.surface_set_material(n, l.src.surface_get_material(l.surf))
	l.surf += 1

## Is somebody standing at (x, z) with their feet at y hidden from a camera in direction dir? (x, z and dir in the building's frame)
static func hides(g: Grid, x: float, z: float, y: float, dir: Vector3) -> bool:
	if not g.ready:
		return false
	var hit := 0
	for h: float in [0.2, 0.34, 0.48]:
		var p := Vector3(x, y + h, z) + dir * 0.24
		var st := dir * 0.09
		while p.y < TALL * SLICE and p.x >= 0.0 and p.z >= 0.0 and p.x < g.w * CELL and p.z < g.h * CELL:
			if g.bits[int(p.z / CELL) * g.w + int(p.x / CELL)] & (1 << int(p.y / SLICE)):
				hit += 1
				break
			p += st
	return hit >= 2
