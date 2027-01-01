class_name Skyline
extends RefCounted
## How high the land rises, in the map and beyond its edge, as the eye meets it: for the view that has been turned round
## (CamRig.spin). In the usual view the hills lie behind; turned, they come between the camera and the place one looks at.
## From here the camera learns how steeply it has to look down to see that place over them (over), and how far before it the
## first hill stands that is in the picture (reach).
## Nobody asks as long as the view is the usual one. It is worked out once, a little in every picture after the land has been
## made (more), from the ground as it has been laid: no height is reckoned twice.

const FINE := 2                # cells to a tile, in the map
const W := Terrain.N * FINE
const STEP := 0.75             # along the line of sight (tiles)...
const FAR := 42.0              # ...so far
const AT := 32.0               # the same in broad strokes, as far out as the land goes on: squares of...
const BROAD := 4.0             # ...so many tiles
const ACROSS := int((Terrain.N + 2.0 * AT) / BROAD)
const ROUND := 16              # trees are asked for so many tiles beyond the edge
const SPAN := Terrain.N + 2 * ROUND
const ROOM := 0.3              # the line passes so high over the hills
const WOOD := 3.5              # no trees on a hill count for more than this

var t: Terrain
var _in := PackedFloat32Array()      # the highest ground in each cell of the map
var _broad := PackedFloat32Array()   # the highest in each broad square
var _trees := PackedFloat32Array()   # how high the trees stand over the ground, tile by tile, in the map and beyond it
var _whole := false                  # with what lies beyond the edge
var _jobs: Array[Callable] = []      # what is still to be done for it
var _top := 0.0                      # and the highest of all

func _init(land: Terrain) -> void:
	t = land

## A little of it in a picture, as soon as the land lies there to its far edge: when the view is turned all is ready.
func more() -> void:
	if _whole and _jobs.is_empty() or t.outland == null or not t.outland.ready_:
		return
	if not _whole:
		_begin()
	(_jobs.pop_front() as Callable).call()

func _learn() -> void:
	if _in.is_empty() or _whole != (t.outland != null and t.outland.ready_):   # (or the land beyond is there only now)
		_begin()
	while not _jobs.is_empty():
		(_jobs.pop_front() as Callable).call()

func _begin() -> void:
	_whole = t.outland != null and t.outland.ready_
	_top = 0.0
	_in.resize(W * W)
	_in.fill(-20.0)
	_broad.resize(ACROSS * ACROSS)
	_broad.fill(-20.0)
	_trees.resize(SPAN * SPAN)
	_trees.fill(0.0)
	_jobs.clear()
	for e: Array in t._ground.values():
		_jobs.append(_lay.bind(e[1]))
	# the rocks that stand on the ground as models: a wall in the north, or hills each by itself
	if Terrain.site_id in [1, 5]:
		for j in int(9.0 * Terrain.K * FINE):
			_jobs.append(_rock.bind(Rect2i(0, j, W, 1)))
	for r: Vector4 in t.rocks:
		_jobs.append(_rock.bind(Rect2i(floori((r.x - r.z * 1.3) * FINE), floori((r.y - r.z * 1.3) * FINE), ceili(r.z * 2.6 * FINE) + 1, ceili(r.z * 2.6 * FINE) + 1).intersection(Rect2i(0, 0, W, W))))
	for j in range(0, W, 8):
		_jobs.append(_broaden.bind(j))
	_jobs.append(_beyond)
	for mm: MultiMesh in t._woods:
		if t._names[mm] in Outland.TALL:
			_jobs.append(_wood.bind(mm.mesh, t._plants._batches[mm].transforms))
	if _whole:
		for e: Array in t.outland.stand:
			_jobs.append(_wood.bind(e[0], e[1]))

## (Trees that are felled later still count: the view is a little steeper there than it need be.)
func _wood(mesh: Mesh, where: Array) -> void:
	var tall := mesh.get_aabb().end.y
	for xf: Transform3D in where:
		var i := int(xf.origin.x + ROUND)
		var j := int(xf.origin.z + ROUND)
		if i > 0 and j > 0 and i < SPAN - 1 and j < SPAN - 1:
			var h := minf(tall * xf.basis.y.length(), WOOD)
			for k: int in [j * SPAN + i, j * SPAN + i - 1, j * SPAN + i + 1, (j - 1) * SPAN + i, (j + 1) * SPAN + i]:
				if h > _trees[k]:
					_trees[k] = h

## The trees there.
func wood(x: float, z: float) -> float:
	var i := int(x + ROUND)
	var j := int(z + ROUND)
	return _trees[j * SPAN + i] if i >= 0 and j >= 0 and i < SPAN and j < SPAN else 0.0

func _lay(v: PackedVector3Array) -> void:
	for k in (Terrain.CHUNK * Terrain.RES + 1) * (Terrain.CHUNK * Terrain.RES + 1):   # (after these come the cut sides)
		var p := v[k]
		var c := mini(int(p.z * FINE), W - 1) * W + mini(int(p.x * FINE), W - 1)
		if p.y > _in[c]:
			_in[c] = p.y

func _rock(r: Rect2i) -> void:
	for j in range(r.position.y, r.end.y):
		for i in range(r.position.x, r.end.x):
			_put(i, j, t.rock_h((i + 0.5) / FINE, (j + 0.5) / FINE))

func _broaden(from: int) -> void:
	for j in range(from, mini(from + 8, W)):
		for i in W:
			_spread((i + 0.5) / FINE, (j + 0.5) / FINE, _in[j * W + i])
			if j < 8 * FINE and not t.backs.is_empty():   # (and the mountain that goes on beyond the edge)
				_spread((i + 0.5) / FINE, (j + 0.5) / -FINE, _in[j * W + i])

func _beyond() -> void:
	if _whole:
		for p in t.outland.points():
			_spread(p.x, p.z, p.y)
	for h in _broad:
		_top = maxf(_top, h + ROOM)

## The ground one looks at there, or the rock that stands on it.
func ground(x: float, z: float) -> float:
	return maxf(t._look_h(x, z), t.rock_h(x, z))

func _spread(x: float, z: float, h: float) -> void:
	var c := int((z + AT) / BROAD) * ACROSS + int((x + AT) / BROAD)
	if h > _broad[c]:
		_broad[c] = h

func _put(i: int, j: int, h: float) -> void:   # (and beside it: rocks are ragged)
	for k: int in [j * W + i, j * W + maxi(i - 1, 0), j * W + mini(i + 1, W - 1), maxi(j - 1, 0) * W + i, mini(j + 1, W - 1) * W + i]:
		if h > _in[k]:
			_in[k] = h

## How high it is there, in the map or beyond it.
func high(x: float, z: float) -> float:
	var n := float(Terrain.N)
	var o := maxf(maxf(-x, x - n), maxf(-z, z - n))
	if o > 0.0 and _whole:
		if z < 0.0 and z > -8.0 and x > 0.5 and x < n - 0.5 and not t.backs.is_empty():   # (the mountain goes on there)
			return maxf(t.outland.about(x, minf(z, -1.0)), high(x, -z))
		if o >= 1.0:
			return t.outland.about(x, z)
		var b := Vector2(clampf(x, 0.0, n), clampf(z, 0.0, n))   # (over the first tile from the one to the other)
		return lerpf(high(b.x, b.y), t.outland.about(x + signf(x - b.x) * (1.0 - o), z + signf(z - b.y) * (1.0 - o)), o)
	var u := clampf(x * FINE - 0.5, 0.0, W - 1.001)
	var w := clampf(z * FINE - 0.5, 0.0, W - 1.001)
	var i := int(u)
	var j := int(w)
	var c := j * W + i
	return lerpf(lerpf(_in[c], _in[c + 1], u - i), lerpf(_in[c + W], _in[c + W + 1], u - i), w - j)

## How steep the view has to be (a tangent) for the land at p, and what lies `wide` tiles to either side of it and before it, to be seen from
## that side (`way`: on the ground, toward the camera). Never less than `least`.
func over(p: Vector2, way: Vector2, wide: float, least: float) -> float:
	_learn()
	var side := Vector2(-way.y, way.x)
	var n := Terrain.N - 0.5
	var out := least
	for u: Vector2 in ([Vector2.ZERO, side * -wide, side * wide, way * wide] if wide > 0.0 else [Vector2.ZERO]):
		var q := (p + u).clamp(Vector2(0.5, 0.5), Vector2(n, n))
		var y := ground(q.x, q.y)
		var s := 0.5
		while s < FAR and out * s < _top + WOOD - y:   # (beyond that nothing is high enough)
			var x := q.x + way.x * s
			var z := q.y + way.y * s
			var h := high(x, z) - y
			if h > 0.0:
				h += ROOM * smoothstep(0.2, 1.0, h)
				if h > 0.5 and s > 1.5:   # (trees on the plain, and those right beside the place, are in the way from every side)
					h += wood(x, z) * smoothstep(0.5, 2.0, h) * smoothstep(1.5, 4.0, s)
				out = maxf(out, h / s)
			s += STEP if s > 3.0 else 0.5 if s > 1.5 else 0.25   # (a wall of rock may stand right before it)
	return out

## How far before the place looked at, along the line of sight, the first ground stands that is in the picture: the camera must
## begin to see there (DaySky._fit_shadows). d: the direction to the camera, tall, wide: the picture in tiles.
func reach(p: Vector3, d: Vector3, tall: float, wide: float) -> float:
	_learn()
	var flat := Vector2(d.x, d.z)
	var c := flat.length()
	var way := flat / c
	var side := Vector2(-way.y, way.x)
	var out := 0.0
	var rows := ceili(wide / BROAD) + 1
	for k in rows:
		var q := Vector2(p.x, p.z) + side * (float(k) / (rows - 1) - 0.5) * wide
		var s := 0.0
		while (_top + WOOD - p.y) * c - s * d.y > tall * -0.5:
			var i := int((q.x + way.x * s + AT) / BROAD)
			var j := int((q.y + way.y * s + AT) / BROAD)
			if i < 0 or j < 0 or i >= ACROSS or j >= ACROSS:
				break
			var h := _broad[j * ACROSS + i] - p.y
			if h > 0.0:
				h += WOOD * smoothstep(0.3, 2.0, h)
			if h * c - s * d.y > tall * -0.5:   # (it stands higher than the lower edge of the picture)
				out = maxf(out, (s + BROAD * 0.5) * c + h * d.y)
			s += BROAD * 0.75
	return out
