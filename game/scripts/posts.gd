class_name Posts
extends RefCounted
## The slender things that stand upright at the height of a head: the poles of a feast, banners, lamps on a staff, the pillars of
## a porch. Whoever goes past one keeps his hat out of it (ElbowRoom), and whoever the player walks goes round those of a feast
## (Walk._room). Nobody writes down where they are: they are read off what is drawn, once for each model. For a building from the
## map it has anyway (Solid), for what a feast sets up from its own corners, a little at a time. Nothing here throws dice, and
## nobody asks for it who decides where people go by themselves.

const CELL := 0.08
const LOW := 0.34            # a head, above the feet: from here
const HIGH := 0.6            # ...to here
const MOST := 5              # cells that hang together: more than that is a wall, a stall or a tree
const SLICE := 400           # triangles read in one go

static var _of := {}         # a Solid.Grid -> {floor: posts}, a mesh -> posts: [[place, how thick], ...] in its own frame
static var _reading: Array = []   # [mesh, surface, triangle, cells]
static var _world := {}      # a building -> [how it stands, {floor: posts}] on the land

## The posts of a building beside somebody whose feet are so high above its plot.
static func of_building(b: Game.Bld, feet: float) -> Array:
	if b.mesh == null or b.id == "jalan" or b.id == "sawah":
		return []
	var g := Solid.of(b)
	if not g.ready or g.gw == 0:
		return []
	var k := int(maxf(0.0, feet) / 0.12)
	var as_ := [g, b.i, b.j, b.rot, b.flip]
	if not _world.has(b) or _world[b][0] != as_:
		if _world.size() > 120:
			_world.clear()
		_world[b] = [as_, {}]
	var floors: Dictionary = _world[b][1]
	if not floors.has(k):
		if not _of.has(g):
			_of[g] = {}
		if not _of[g].has(k):
			_of[g][k] = _slender(_cells(g, k * 0.12 + 0.02))
		var out: Array = []
		for e: Array in _of[g][k]:
			out.append([_out(b, e[0]), e[1]])
		floors[k] = out
	return floors[k]

## A point of a building's own plan on the land (the other way round: Walk.local).
static func _out(b: Game.Bld, l: Vector2) -> Vector2:
	var q := l - b.plan() * 0.5
	if b.flip:
		q.x = -q.x
	return Vector2(b.i + b.w() * 0.5, b.j + b.d() * 0.5) + Vector2(q.x * cos(b.rot) + q.y * sin(b.rot), -q.x * sin(b.rot) + q.y * cos(b.rot))

static func _cells(g: Solid.Grid, feet: float) -> Dictionary:
	var mask := 0
	for s in range(int((feet + LOW) / Solid.SLICE), mini(Solid.TALL, int((feet + HIGH) / Solid.SLICE) + 1)):
		mask |= 1 << s
	var out := {}
	for q in g.bits.size():
		if g.bits[q] & mask:
			@warning_ignore("integer_division")
			out[Vector2i(q % g.gw, q / g.gw)] = Vector2(q % g.gw - Solid.ROUND + 0.5, q / g.gw - Solid.ROUND + 0.5) * Solid.CELL
	return out

## What hangs together in no more than a few cells: [[its middle, how far it reaches from there], ...].
static func _slender(cells: Dictionary) -> Array:
	var out: Array = []
	var seen := {}
	for c0: Vector2i in cells:
		if seen.has(c0):
			continue
		seen[c0] = true
		var all: Array[Vector2i] = [c0]
		var k := 0
		while k < all.size():
			for dj in range(-1, 2):
				for di in range(-1, 2):
					var n := all[k] + Vector2i(di, dj)
					if cells.has(n) and not seen.has(n):
						seen[n] = true
						all.append(n)
			k += 1
		if all.size() > MOST:
			continue
		var mid := Vector2.ZERO
		for c in all:
			mid += (cells[c] as Vector2) / all.size()
		var r := 0.0
		for c in all:
			r = maxf(r, mid.distance_to(cells[c]))
		out.append([mid, r + 0.025])
	return out

## The posts of a thing set up on the ground. Nothing as long as it has not been read.
static func of_mesh(m: ArrayMesh) -> Array:
	if not _of.has(m):
		_of[m] = []
		if m.get_aabb().end.y > LOW:
			_reading.append([m, 0, 0, {}, [], PackedInt32Array()])
	return _of[m]

## Goes on reading, one slice.
static func read() -> void:
	if _reading.is_empty():
		return
	var e: Array = _reading[0]
	var m: ArrayMesh = e[0]
	if (e[4] as Array).is_empty():
		if int(e[1]) >= m.get_surface_count():
			_of[m] = _slender(e[3])
			_reading.pop_front()
			return
		e[4] = m.surface_get_arrays(e[1])
		e[5] = e[4][Mesh.ARRAY_INDEX] if e[4][Mesh.ARRAY_INDEX] != null else PackedInt32Array(range((e[4][Mesh.ARRAY_VERTEX] as PackedVector3Array).size()))
		e[2] = 0
	var v: PackedVector3Array = e[4][Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = e[5]
	var cells: Dictionary = e[3]
	var end := mini(int(e[2]) + SLICE * 3, ix.size())
	for n in range(e[2], end, 3):
		for q in 3:
			var a := v[ix[n + q]]
			var b := v[ix[n + (q + 1) % 3]]
			for h: float in [LOW + 0.03, (LOW + HIGH) * 0.5, HIGH - 0.03]:
				if (a.y < h) != (b.y < h):
					_mark(cells, a.lerp(b, (h - a.y) / (b.y - a.y)))
	e[2] = end
	if end >= ix.size():
		e[1] = int(e[1]) + 1
		e[4] = []

static func _mark(cells: Dictionary, p: Vector3) -> void:
	var c := Vector2i(floori(p.x / CELL), floori(p.z / CELL))
	if not cells.has(c):
		cells[c] = Vector2(p.x, p.z)

## What the feasts have set up within `far` of a point: [[place, how thick], ...] on the land.
static func of_feast(f: Festival, at: Vector2, far: float) -> Array:
	var out: Array = []
	for piv: Node3D in f._decor:
		if is_instance_valid(piv) and Vector2(piv.position.x, piv.position.z).distance_to(at) < far + 4.0:
			_add(out, piv.get_child(0), piv, at, far)
	for a: Festival.Act in f.acts:
		if a.mid != Vector3.ZERO and Vector2(a.mid.x, a.mid.z).distance_to(at) > far + 8.0:
			continue
		for n: Node3D in a.props:
			if is_instance_valid(n) and n is MeshInstance3D and n.visible and n.position.y < 0.3:
				_add(out, n, null, at, far)
	return out

static func _add(out: Array, n: MeshInstance3D, under: Node3D, at: Vector2, far: float) -> void:
	if not n.mesh is ArrayMesh:
		return
	var l := of_mesh(n.mesh)
	if l.is_empty():
		return
	var xf := n.transform if under == null else under.transform * n.transform
	for e: Array in l:
		var p := xf * Vector3(e[0].x, 0, e[0].y)
		var q := Vector2(p.x, p.z)
		if q.distance_to(at) < far:
			out.append([q, e[1]])
