class_name Solid
extends RefCounted
## Where a person can stand and walk inside a building, read off its model: the plot is cut into small cells and each cell
## remembers at which heights there is something. From that follow floors, steps, doorways and walls, for any building at any
## level, without a word of extra data. Worked out a little at a time, the first time a walker comes near.

const CELL := 0.1
const SLICE := 0.06
const TALL := 20            # slices looked at (1.2)
const HEAD := 8             # free slices a grown-up needs above the feet
const STEP := 0.17          # the highest step taken without climbing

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
	g.w = int(ceil(b.w() / CELL))
	g.h = int(ceil(b.d() / CELL))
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
		for k in 60:
			if g.tri >= g.ix.size():
				break
			_fill(g, g.vs[g.ix[g.tri]], g.vs[g.ix[g.tri + 1]], g.vs[g.ix[g.tri + 2]])
			g.tri += 3

static func _fill(g: Grid, a: Vector3, b: Vector3, c: Vector3) -> void:
	var lo := minf(a.y, minf(b.y, c.y))
	var hi := maxf(a.y, maxf(b.y, c.y))
	if hi < 0.03 or lo > TALL * SLICE:
		return
	var n := clampi(int(ceil(maxf(a.distance_to(b), maxf(b.distance_to(c), c.distance_to(a))) / 0.07)), 1, 60)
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
	for s in range(mini(TALL - 1, int((feet + up) / SLICE) + 1), -1, -1):
		if s > 0 and not (m & (1 << (s - 1))):
			continue
		var top := g.tops[q * TALL + s - 1] if s > 0 else 0.0
		if top > feet + up or (s == 0 and wet):
			continue
		if (m >> s) & ((1 << HEAD) - 1) == 0:
			return top
	return -1.0
