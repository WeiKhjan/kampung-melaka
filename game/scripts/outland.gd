class_name Outland
extends Node3D
## The land beyond the land. The map is a square, but the hills, the forest, the river and the sea do not end there: the same
## shapes go on outward on all four sides, with trees on them, and are lost in the haze after some twenty tiles. Nothing
## there can be reached, built on or walked; the game knows nothing of it.
## It is made after the land stands, a little in every frame, and then takes the place of the cut sides and the wooden stand.

const REACH := 30.0                                          # tiles
const TOP := 7.0             # no hill out there is higher
const STEPS := [1.0, 2.0, 3.0, 4.5, 6.0, 8.0, 10.0, 12.5, 15.0, 18.0, 22.0, 26.0, 30.0]
const EDGE := 1.0            # so far out the ground is as fine as the land's own, so that no seam shows
const TREES := 15.0          # so far out trees stand (Saver: half)
const TALL := ["rain", "rain2", "tall", "canopy", "palm", "bamboo", "mangrove", "nipah", "tea", "bush"]

var t: Terrain
var ready_ := false
var stand: Array = []        # its trees: [mesh, where they stand]
var made := 0                # trees (for the checks)
var _axis := PackedFloat32Array()   # the coarse ground beyond the first tile, as it is laid: where its points lie...
var _tall := PackedFloat32Array()   # ...and how high they are (Skyline)
var _jobs: Array[Callable] = []
var _mat: ShaderMaterial
var _far := {}               # mesh -> its copy that thins out with the distance

func _init(land: Terrain) -> void:
	t = land
	name = "Outland"

func _ready() -> void:
	var n := float(Terrain.N)
	_mat = t._shader("res://shaders/outland.gdshader")
	_mat.set_shader_parameter("map_size", n)
	_mat.render_priority = -1    # before the water: what stands before it hides it
	# coarse: everything beyond the first tile
	var axis := PackedFloat32Array()
	for k in range(STEPS.size() - 1, -1, -1):
		axis.append(-STEPS[k])
	for k in Terrain.N + 1:
		axis.append(k)
	for s: float in STEPS:
		axis.append(n + s)
	# fine: the first tile, and a little lap under what follows
	var fine := PackedFloat32Array([-EDGE - 0.15, -EDGE, -0.5])
	for k in Terrain.N * Terrain.RES + 1:
		fine.append(float(k) / Terrain.RES)
	fine.append_array(PackedFloat32Array([n + 0.5, n + EDGE, n + EDGE + 0.15]))
	_axis = axis
	_tall.resize(axis.size() * axis.size())
	var e := EDGE
	_lay(axis, axis, Rect2(-e, -e, n + 2.0 * e, n + 2.0 * e), 0.0)
	_lay(fine, fine, Rect2(0, 0, n, n), EDGE)
	_jobs.append(_trees)
	_jobs.append(func() -> void:
		ready_ = true
		t.take_stand_away()
		visible = true)
	visible = false

func _process(_dt: float) -> void:
	if Loading.busy:
		return
	var until := Time.get_ticks_usec() + 2500
	while not _jobs.is_empty() and Time.get_ticks_usec() < until:
		(_jobs.pop_front() as Callable).call()
	if _jobs.is_empty():
		set_process(false)

## All of it at once (checks, pictures).
func finish() -> void:
	while not _jobs.is_empty():
		(_jobs.pop_front() as Callable).call()

static func outside(x: float, z: float) -> float:
	var n := float(Terrain.N)
	return Vector2(maxf(maxf(-x, x - n), 0.0), maxf(maxf(-z, z - n), 0.0)).length()

## How high the land lies there: as the land's own shapes run on, but sinking by degrees, so that no mountain rises before the eye.
func high(x: float, z: float) -> float:
	var h := t._look_h(x, z)
	var o := outside(x, z)
	if h > 0.0:
		h = minf(h, TOP) * lerpf(1.0, 0.45, smoothstep(0.0, 20.0, o)) if o > 0.0 else h
	return h

## The same, near enough, as the ground was laid (nothing is reckoned anew); far out there is nothing.
func about(x: float, z: float) -> float:
	var n := float(Terrain.N)
	if _tall.is_empty() or maxf(maxf(-x, x - n), maxf(-z, z - n)) >= REACH:
		return -20.0
	var i := _before(x)
	var j := _before(z)
	var w := _axis.size()
	var u := clampf((x - _axis[i]) / (_axis[i + 1] - _axis[i]), 0.0, 1.0)
	var v := clampf((z - _axis[j]) / (_axis[j + 1] - _axis[j]), 0.0, 1.0)
	var c := j * w + i
	return lerpf(lerpf(_tall[c], _tall[c + 1], u), lerpf(_tall[c + w], _tall[c + w + 1], u), v)

## The points of the coarse ground beyond the first tile.
func points() -> PackedVector3Array:
	var out := PackedVector3Array()
	for j in _axis.size():
		for i in _axis.size():
			if outside(_axis[i], _axis[j]) >= 1.0:
				out.append(Vector3(_axis[i], _tall[j * _axis.size() + i], _axis[j]))
	return out

## The last line of the coarse ground before this place.
func _before(x: float) -> int:
	var k := STEPS.size()
	if x >= 0.0 and x < Terrain.N:
		return k + int(x)
	return clampi(_axis.bsearch(x) - 1, 0, _axis.size() - 2)

## A grid of ground without its middle (`hole`), in strips.
func _lay(xs: PackedFloat32Array, zs: PackedFloat32Array, hole: Rect2, lap: float) -> void:
	var w := xs.size()
	var all := {}       # index of a point -> [place, colour, uv]
	var strip := 6
	var pts := func(j0: int, j1: int) -> void:
		for j in range(j0, j1):
			for i in w:
				var x := xs[i]
				var z := zs[j]
				if x > hole.position.x + 0.01 and x < hole.end.x - 0.01 and z > hole.position.y + 0.01 and z < hole.end.y - 0.01:
					continue
				var y := high(x, z)
				var wd := t.water_dist(x, z)
				var zone := t._ground_zone(x, z, wd)
				var sea := Terrain.WATER_Y - (minf(1.6, Gorge.drop(x, z)) if Gorge.on else 0.0)
				if wd < 0.0 and y < sea + 0.02:   # the face of the water; there is no bed under it to be seen
					y = sea
				elif wd < 0.0:
					wd = 0.0
				if lap > 0.0 and (x < -lap - 0.01 or z < -lap - 0.01 or x > hole.end.x + lap + 0.01 or z > hole.end.y + lap + 0.01):
					y -= 0.06
				var c: Color = zone[0]
				var wild: float = zone[3]
				var on := t._jungle_w(_back(x), _back(z))   # where the trees of this side stand once more there is a forest floor as well
				if on > wild and wd > 0.35 and _is(x, z) == 3:
					on = lerpf(wild, on, 1.0 - float(zone[2]))
					c = c.lerp((t._pal["floor"][0] as Color).lerp(t._pal["floor"][1], 0.5), (on - wild) * 0.92)
					wild = on
				c.a = smoothstep(Terrain.SEA_Z + 0.6, Terrain.SEA_Z - 2.2, z if t._shores.is_empty() else Terrain.SEA_Z + 1.0)
				if lap == 0.0:
					_tall[j * w + i] = y
				all[j * w + i] = [Vector3(x, y, z), c, Vector2(wd, wild), Vector2(zone[1], zone[2])]
	for j in range(0, zs.size(), strip):
		_jobs.append(pts.bind(j, mini(j + strip, zs.size())))
	var tiles := func(j0: int, j1: int) -> void:
		var v := PackedVector3Array()
		var nn := PackedVector3Array()
		var cc := PackedColorArray()
		var uv := PackedVector2Array()
		var uv2 := PackedVector2Array()
		var idx := PackedInt32Array()
		var at := {}
		var put := func(k: int) -> int:
			if not at.has(k):
				var p: Array = all[k]
				var here: Vector3 = p[0]
				var l: Vector3 = (all.get(k - 1, p) as Array)[0] if k % w > 0 else here
				var r: Vector3 = (all.get(k + 1, p) as Array)[0] if k % w < w - 1 else here
				var u: Vector3 = (all.get(k - w, p) as Array)[0]
				var d: Vector3 = (all.get(k + w, p) as Array)[0]
				at[k] = v.size()
				v.append(here)
				nn.append(Vector3((l.y - r.y) / maxf(r.x - l.x, 0.01), 1.0, (u.y - d.y) / maxf(d.z - u.z, 0.01)).normalized())
				cc.append(p[1])
				uv.append(p[2])
				uv2.append(p[3])
			return at[k]
		for j in range(j0, j1):   # (from the far end to the near one, as the camera looks: what is thin lies over what is behind it)
			for i in w - 1:
				var a := j * w + i
				var mid := Vector2((xs[i] + xs[i + 1]) * 0.5, (zs[j] + zs[j + 1]) * 0.5)
				if hole.has_point(mid):
					continue
				var q := [put.call(a), put.call(a + 1), put.call(a + w + 1), put.call(a + w)]
				idx.append_array([q[0], q[1], q[2], q[0], q[2], q[3]])
		if idx.is_empty():
			return
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = nn
		arr[Mesh.ARRAY_COLOR] = cc
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_TEX_UV2] = uv2
		arr[Mesh.ARRAY_INDEX] = idx
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		mesh.surface_set_material(0, _mat)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	var by := 16 if lap == 0.0 else 66
	for j in range(0, zs.size() - 1, by):
		_jobs.append(tiles.bind(j, mini(j + by, zs.size() - 1)))

## The same place on this side of the edge, as in a mirror.
static func _back(x: float) -> float:
	return Terrain.N - absf(Terrain.N - absf(x))

## What a place is: trees are set only where the land beyond is like the land they are taken from.
func _is(x: float, z: float) -> int:
	if t.water_dist(x, z) < 0.35:
		return 0
	if t.hill(x, z) > 0.3 * Terrain.K:
		return 1
	return 2 if t.forest(x, z) > 0.0 else 3

## The trees along the edge stand beyond it once more, as in a mirror, fewer and fewer.
func _trees() -> void:
	var n := float(Terrain.N)
	var reach := TREES * (0.5 if Prefs.low else 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var lists := {}   # [mesh, side] -> [transforms, tints]
	var todo: Array = []
	for mm: MultiMesh in t._woods:
		if not t._names[mm] in TALL:
			continue
		var e: Array = t._woods[mm]
		todo.append([mm, e[1] if e[1] != null else e[0]])
	var some := func(e: Array) -> void:
		var batch = t._plants._batches[e[0]]
		var tea: bool = t._names[e[0]] in ["tea", "bush"]
		for k in batch.transforms.size():
			var xf: Transform3D = batch.transforms[k]
			var p := xf.origin
			var dice := rng.randf()
			if xf.basis.x == Vector3.ZERO:   # (felled just now: it does not matter beyond the edge)
				continue
			for side in 8:
				var q := p
				if side in [0, 4, 6]:
					q.x = -p.x
				elif side in [1, 5, 7]:
					q.x = 2.0 * n - p.x
				if side in [2, 4, 5]:
					q.z = -p.z
				elif side in [3, 6, 7]:
					q.z = 2.0 * n - p.z
				var o := outside(q.x, q.z)
				if o > reach or o < 0.5 or (tea and o > reach * 0.5) or fposmod(dice + side * 0.37, 1.0) > lerpf(1.0, 0.45, o / reach):
					continue
				if (_is(q.x, q.z) != _is(p.x, p.z) and mini(_is(q.x, q.z), _is(p.x, p.z)) < 2) or minf(minf(t.water_dist(q.x - 1.2, q.z), t.water_dist(q.x + 1.2, q.z)), minf(t.water_dist(q.x, q.z - 1.2), t.water_dist(q.x, q.z + 1.2))) < 0.1:
					continue
				var key := [e[1], side]
				if not lists.has(key):
					lists[key] = [[], []]
				q.y = high(q.x, q.z) - 0.02
				lists[key][0].append(Transform3D(xf.basis, q))
				lists[key][1].append(batch.colors[k])
	for e: Array in todo:
		_jobs.push_front(some.bind(e))
	_jobs.insert(todo.size(), func() -> void:
		for key: Array in lists:
			var mi := t._multi(_thin(key[0]), lists[key][0], false, lists[key][1], self)
			mi.name = "Trees"
			stand.append([_thin(key[0]), lists[key][0]])
			made += (lists[key][0] as Array).size())

func _thin(m: ArrayMesh) -> ArrayMesh:
	if not _far.has(m):
		var c: ArrayMesh = m.duplicate()
		var crown := Terrain.crown_of(m)
		for k in c.get_surface_count():
			var mat := MB.see_of(c.surface_get_material(k))
			mat.set_shader_parameter("see_haze", Vector2(TREES * (0.3 if not Prefs.low else 0.15), TREES * (1.0 if not Prefs.low else 0.5)))
			mat.set_shader_parameter("see_crown", crown)   # (near the edge they stand before whoever is watched as well)
			t.look.bind(mat)
			c.surface_set_material(k, mat)
		_far[m] = c
	return _far[m]
