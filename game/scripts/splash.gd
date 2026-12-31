class_name Splash
extends MultiMeshInstance3D
## All splashes of the game: whoever leaps into the water, splashes, throws a handful or comes up dripping asks this one for it, so that
## water is one kind everywhere, at the pool, under the fall, on the beach and off the bathing landing. One mesh, one draw for all of them
## at once, moved on the graphics chip alone (shaders/splash.gdshader), and nothing at all while the water is still.
##
##   var s := Splash.of(game)
##   s.leap(p, way, 1.0, 1.0)        somebody goes in at p, falling along `way`: size 1 a child, 1.6 a grown-up; how deep 0..1
##   s.hand(p, way, 0.7)             a handful at the water's face
##   s.hit(at, way, 0.8)             ...and where it bursts on somebody, at a height
##   s.throw(from, to)               ...and on its way there
##   s.run_off(u, high)              what runs off somebody who has come up
##   s.ripple(p, 0.6)                only rings

enum { BODY, HAND, HIT, THROW, RUN_OFF, RIPPLE }
const SLOTS := 28
const LONG := [2.3, 2.3, 1.0, 0.7, 2.2, 1.5]     # seconds until nothing is left of each

static var _one: Splash
static var _mesh := {}
static var made := 0          # (for the checks; counted without a picture too)
static var last: Array = []   # ...and what the last ones were: [clock, place, size, kind, way]

var clock := 1.0
var _mat: ShaderMaterial
var _till := PackedFloat32Array()
var _next := 0
var _slots := SLOTS
var _warm := 4               # frames in which it is drawn with nothing in it: its shader is made ready then, not in the middle of the first leap

static func of(g: Node) -> Splash:
	if not is_instance_valid(_one) or _one.get_parent() != g:
		_one = Splash.new()
		_one.name = "Splash"
		g.add_child(_one)
	return _one

func _init() -> void:
	_slots = 12 if Prefs.low else SLOTS
	_till.resize(_slots)
	_till.fill(-1.0)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if Agents.HEADLESS:
		return
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/splash.gdshader")
	_mat.render_priority = 5   # after all the water; before the flames and the smoke
	material_override = _mat
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh(Prefs.low)
	multimesh.instance_count = _slots
	for k in _slots:
		multimesh.set_instance_transform(k, Transform3D(Basis(Vector3(-99, 0, 0), Vector3.ZERO, Vector3.ZERO), Vector3.ZERO))
	custom_aabb = AABB(Vector3(-4, -2, -4), Vector3(Terrain.N + 8, 12, Terrain.N + 8))   # (an instance's own box means nothing: see the shader)

func _process(dt: float) -> void:
	tick(dt)

## (The checks and the film strips move it on by hand.)
func tick(dt: float) -> void:
	clock += dt
	var any := false
	for t in _till:
		if t > clock:
			any = true
			break
	visible = any or _warm > 0
	_warm -= int(_warm > 0)
	if any and _mat != null:
		_mat.set_shader_parameter("clock", clock)
	elif not any and clock > 600.0:   # (begins again, so that it stays exact)
		clock = 1.0
		_till.fill(-1.0)
		if multimesh != null:
			for k in _slots:
				multimesh.set_instance_transform(k, Transform3D(Basis(Vector3(-99, 0, 0), Vector3.ZERO, Vector3.ZERO), Vector3.ZERO))

func _lay(kind: int, at: Vector3, size: float, way: Vector3, deep := 0.0, below := 0.0, wait := 0.0) -> void:
	made += 1
	last.append([clock + wait, at, size, kind, way])
	if last.size() > 40:
		last.remove_at(0)
	if multimesh == null:
		return
	# a free one, or the one that has least left to show; rings alone never take the place of a splash
	var k := -1
	for q in _slots:
		var c := (_next + q) % _slots
		if _till[c] <= clock:
			k = c
			break
	if k < 0:
		if kind == RIPPLE:
			return
		k = 0
		for q in _slots:
			if _till[q] < _till[k]:
				k = q
	_next = k + 1
	_till[k] = clock + wait + float(LONG[kind])
	multimesh.set_instance_transform(k, Transform3D(Basis(Vector3(clock + wait, size, kind), Vector3(deep, below, made % 97), way), at))

static func _flat(p: Vector2) -> Vector3:
	return Vector3(p.x, Terrain.WATER_Y + 0.012, p.y)

static func _along(way: Vector2) -> Vector3:
	return Vector3(way.x, 0, way.y).limit_length(1.0)

func leap(p: Vector2, way: Vector2, size: float, deep: float) -> void:
	_lay(BODY, _flat(p), size, _along(way), deep)

func hand(p: Vector2, way: Vector2, size: float, wait := 0.0) -> void:
	_lay(HAND, _flat(p), size, _along(way), 0.0, 0.0, wait)

func hit(at: Vector3, way: Vector2, size: float, wait := 0.0) -> void:
	_lay(HIT, at, size, _along(way), 0.0, maxf(at.y - Terrain.WATER_Y, 0.0), wait)

func throw(from: Vector3, to: Vector3) -> void:
	_lay(THROW, from, 1.0, to - from, 0.0, maxf(from.y - Terrain.WATER_Y, 0.0))

## `at` the crown of the head, `high` how far that is above the water or the planks they stand on.
func run_off(at: Vector3, high: float, wide := 1.0) -> void:
	_lay(RUN_OFF, at, wide, Vector3.ZERO, 0.0, high)

func ripple(p: Vector2, size: float, wait := 0.0) -> void:
	_lay(RIPPLE, _flat(p), size, Vector3.ZERO, 0.0, 0.0, wait)

## What each of them is drawn with: a sheet for the water's face, a crown, a column, drops, and the small rings.
static func mesh(low: bool) -> ArrayMesh:
	if _mesh.has(low):
		return _mesh[low]
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	var drops := 22 if low else 70
	var list := [[0.0, 0.0]]
	for k in (4 if low else 12):
		list.append([(k * 5 + 0.5) / 70.0, 4.0])
	list.append([0.5, 3.0])
	for k in drops:
		list.append([(k + 0.5) / drops, 1.0])
	for n in list.size():
		var e: Array = list[n]
		if n == list.size() - drops - 1:   # the crown, before the column and the drops
			var seg := 18 if low else 36
			var i0 := v.size()
			for x in seg + 1:
				for y in 4:
					v.append(Vector3.ZERO)
					uv.append(Vector2(float(x) / seg, y / 3.0))
					uv2.append(Vector2(0.0, 2.0))
					col.append(Color(y / 3.0, 0, 0))
			for x in seg:
				for y in 3:
					var a := i0 + x * 4 + y
					idx.append_array([a, a + 4, a + 5, a, a + 5, a + 1])
		var j0 := v.size()
		for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			v.append(Vector3.ZERO)
			uv.append(c)
			uv2.append(Vector2(e[0], e[1]))
			col.append(Color.BLACK)
		idx.append_array([j0, j0 + 1, j0 + 2, j0, j0 + 2, j0 + 3])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.custom_aabb = AABB(Vector3(-1, -1, -1), Vector3(2, 2, 2))
	_mesh[low] = m
	return m
