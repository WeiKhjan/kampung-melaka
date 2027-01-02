class_name Turf
extends RefCounted
## The short soft grass of the lawns: thousands of tiny blades over all green land, seen from close by. It has the colour
## of the ground it stands on (shaders/turf.gdshader takes it from the same noise as ground.gdshader), thins out where
## feet have worn the earth and is gone under roads and buildings: the maps of Look tell the shader so, nothing here has
## to know. It sinks into the ground as the view draws back, so that it never pops up or away, and the Saver setting
## does without it. It is for show alone: nothing stands in it, and it takes nothing from the game's luck.

const GONE := 13.0    # zoom from which there is none
const FULL := 8.0     # zoom at which it stands at its full height
const PER_TILE := 3

var mi: MultiMeshInstance3D
var batches := preload("res://scripts/plant_batches.gd").new()   # its own: so low a thing is gone from the draw as soon as it is out of the picture
var _t: Terrain
var _mat: ShaderMaterial
var _at := {}         # tile index -> [index, ...] of its patches
var _xf: Array = []   # as they stand when their tile is green
var _tint: Array = []
var _mats := {}       # index of a patch -> how many mats lie on it
var _grown := -1.0

func _init(t: Terrain) -> void:
	_t = t
	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	var n := Terrain.N
	var stand: Array = []
	for j in n:
		for i in n:
			var kind: int = t.tiles[j * n + i]
			if kind != Terrain.GRASS and kind != Terrain.JUNGLE:
				continue
			for k in PER_TILE:
				var x := i + (k + rng.randf()) / PER_TILE
				var z := j + fposmod(k * 0.618 + rng.randf() * 0.5, 1.0)
				var s := rng.randf_range(0.85, 1.25)
				var turn := rng.randf() * TAU
				if t.water_dist(x, z) < 0.45 or t.hill(x, z) > 0.12:
					continue
				var xf := Transform3D(Basis(Vector3.UP, turn).scaled(Vector3(s, s * rng.randf_range(0.8, 1.3), s)), Vector3(x, t._look_h(x, z) - 0.004, z))
				if not _at.has(j * n + i):
					_at[j * n + i] = []
				(_at[j * n + i] as Array).append(_xf.size())
				_xf.append(xf)
				_tint.append(Color.WHITE)
				stand.append(xf)
	if _xf.is_empty():
		return
	for key: int in _at:
		for q: int in _at[key]:
			_tint[q] = _green(_xf[q])
			if (_tint[q] as Color).a < 0.5:
				stand[q] = _none(_xf[q])
	_mat = t._shader("res://shaders/turf.gdshader")
	t.look.bind(_mat)
	mi = t._multi(_patch(), stand, false, _tint)
	batches.grid = 1.25
	batches.ends = 12.5   # (out of somebody's eyes: the shader has sunk it there)
	batches.add(mi.multimesh, null, stand, _tint)
	mi.visible = false

static func _none(xf: Transform3D) -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3.ZERO), xf.origin)

## The colour of the ground here, as its mesh carries it; alpha 0 where it is not a lawn.
func _green(xf: Transform3D) -> Color:
	var g := _t._ground_zone(xf.origin.x, xf.origin.z, _t.water_dist(xf.origin.x, xf.origin.z))
	var c: Color = g[0]
	return Color(c.r, c.g, c.b, 1.0 if float(g[1]) > 0.75 and float(g[3]) < 0.35 else 0.0)

## One patch: blades strewn over a round of a little more than half a tile, short and leaning every way.
func _patch() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var v := PackedVector3Array()
	var c := PackedFloat32Array()
	var idx := PackedInt32Array()
	for k in 190:
		var r := 0.46 * sqrt((k + 0.5) / 190.0)
		var a := k * 2.39996 + rng.randf_range(-0.3, 0.3)
		var o := Vector3(cos(a) * r, 0, sin(a) * r)
		var h := rng.randf_range(0.045, 0.1) * (1.0 - 0.4 * r / 0.46)
		var la := rng.randf() * TAU
		var lean := Vector3(cos(la), 0, sin(la)) * h * rng.randf_range(0.25, 0.8)
		var fa := rng.randf() * PI
		var w := Vector3(cos(fa), 0, sin(fa)) * rng.randf_range(0.007, 0.011)
		var g := rng.randf()
		var i := v.size()
		v.append(o - w); v.append(o + w); v.append(o + lean + Vector3.UP * h)
		c.append_array([0.0, g, 0.0, g, 1.0, g])   # how far up the blade, and which one it is
		idx.append_array([i, i + 1, i + 2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_CUSTOM0] = c
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RG_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	m.surface_set_material(0, _mat)
	return m

## The view is `zoom` tiles wide.
func seen_from(zoom: float) -> void:
	if mi == null:
		return
	var g := 0.0 if Prefs.low else 1.0 - smoothstep(FULL, GONE, zoom)
	if absf(g - _grown) > 0.01 or (g != _grown and (g == 0.0 or g == 1.0)):
		_grown = g
		mi.visible = g > 0.0
		_mat.set_shader_parameter("grown", g)

## The ground of these tiles has changed for good (jungle cleared into meadow, or grown back).
func refresh(keys: Array) -> void:
	for key: int in keys:
		for q: int in _at.get(key, []):
			_tint[q] = _green(_xf[q])
			batches.tint(mi.multimesh, q, _tint[q])
			batches.move(mi.multimesh, q, _stands(q))

func _stands(q: int) -> Transform3D:
	return _xf[q] if (_tint[q] as Color).a > 0.5 and int(_mats.get(q, 0)) == 0 else _none(_xf[q])

## Lies flat under mats and guests on these tiles, for as long as a gathering lasts, and stands again after it.
func lie(tiles: Array[Vector2i], flat: bool) -> void:
	if mi == null:
		return
	for t in tiles:
		for q: int in _at.get(t.y * Terrain.N + t.x, []):
			var up: Transform3D = _xf[q]
			if flat:   # pressed low, not taken away: bare ground would show as a dark patch in the lawn
				up.basis = up.basis.scaled(Vector3(1.0, 0.2, 1.0))
			batches.move(mi.multimesh, q, _none(_xf[q]) if (_tint[q] as Color).a < 0.5 or int(_mats.get(q, 0)) > 0 else up)

## Is this thing spread out on the ground (a mat, a cloth, a carpet, a picture laid on it)? Then nothing grows through it for as long
## as it lies there, neither the lawn nor the grass and the flowers that stand on it. Whoever clears it away need not think of that.
const FLAT := 0.34       # with what stands on it (the dishes of a feast)

static func spread(t: Terrain, n: MeshInstance3D, lift := 0.0) -> void:
	var box := n.mesh.get_aabb() if n.mesh != null else AABB()
	if lift > 0.06 or box.position.y > 0.05 or box.size.y > FLAT or minf(box.size.x, box.size.z) < 0.3 or box.size.x * box.size.z < 0.3:
		return
	take_up(t, n)
	var c := box.get_center()
	var e := [Vector2(n.position.x, n.position.z) + Vector2(c.x, c.z).rotated(-n.rotation.y), Vector2(box.size.x, box.size.z) * 0.5, n.rotation.y]
	n.set_meta("spread", e)
	_bare(t, e, true)
	var gone := take_up.bind(t, n)
	if not n.tree_exiting.is_connected(gone):
		n.tree_exiting.connect(gone)

static func take_up(t: Terrain, n: MeshInstance3D) -> void:
	if n.has_meta("spread"):
		var e: Array = n.get_meta("spread")
		n.remove_meta("spread")
		if is_instance_valid(t) and not t.is_queued_for_deletion():
			_bare(t, e, false)

static func _bare(t: Terrain, e: Array, down: bool) -> void:
	if t.turf != null:
		t.turf.under(e[0], e[1], e[2], down)
	t.mown(e[0], e[1], e[2], down)

## A mat is spread here (its middle, half its size, how it is turned): the blades lie down under it, and stand up again
## when it is taken away.
func under(at: Vector2, half: Vector2, rot: float, down: bool) -> void:
	if mi == null:
		return
	var r := half.length() + 0.4
	for j in range(floori(at.y - r), floori(at.y + r) + 1):
		for i in range(floori(at.x - r), floori(at.x + r) + 1):
			for q: int in _at.get(j * Terrain.N + i, []) if i >= 0 and i < Terrain.N else []:
				var o := (Vector2((_xf[q] as Transform3D).origin.x, (_xf[q] as Transform3D).origin.z) - at).rotated(rot)
				if absf(o.x) < half.x + 0.3 and absf(o.y) < half.y + 0.3:
					_mats[q] = maxi(0, int(_mats.get(q, 0)) + (1 if down else -1))   # (one mat may lie over another)
					batches.move(mi.multimesh, q, _stands(q))
