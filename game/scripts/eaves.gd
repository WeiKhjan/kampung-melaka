class_name Eaves
extends MultiMeshInstance3D
## Rain runs off the roofs: drops fall from the eaves of the houses that are seen close by, in the rain and, fewer and fewer, for a while
## after it, each with a small ring where it lands. One mesh, one draw for all of them, and none when it is dry; the graphics chip alone
## moves them (shaders/eaves.gdshader). Where a roof ends is read from the model as HouseFire does it, a little in every frame and once
## for each model. For show alone: its dice are its own. The Saver setting does without it.

const MOST := 72             # places from which it drips
const HOUSES := 5            # so many houses at most
const NEAR := 10.0           # not from farther away than this
const TRIS := 500            # so many triangles of a model are looked at in one frame
const AFTER := 42.0          # seconds it goes on dripping when the rain has stopped

var g: Game
var drip := 0.0              # 0..1: how much falls
var seats: Array = []        # [place, height it falls, house uid] of those that drip (for the check)
var _edge := {}              # mesh -> [[place, height], ...] in the model's own space
var _scan: HouseFire.Scan
var _of: Mesh
var _sig := 0
var _till := 0.0
var _mat: ShaderMaterial

func _init(of: Node) -> void:
	g = of.g
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/eaves.gdshader")
	_mat.render_priority = 6
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _drop()
	mm.instance_count = MOST
	mm.visible_instance_count = 0
	multimesh = mm
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-2, -1, -2), Vector3(Terrain.N + 4, 9.0, Terrain.N + 4))
	top_level = true
	visible = false

## A drop (UV2.x 0) that looks at the eye, and the ring it makes (UV2.x 1), flat on the ground.
func _drop() -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()
	for part in 2:
		for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			v.append(Vector3(c.x, 0, c.y))
			uv.append(c)
			uv2.append(Vector2(part, 0))
		for k: int in [0, 1, 2, 0, 2, 3]:
			idx.append(part * 4 + k)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.surface_set_material(0, _mat)
	return m

func _process(dt: float) -> void:
	tick(dt)

func tick(dt: float) -> void:
	var rain: float = g.sky.rain_strength
	if rain > 0.03:
		drip = move_toward(drip, minf(1.0, 0.45 + rain), dt / 4.0)   # (the thatch must be wet through first)
	else:
		drip = move_toward(drip, 0.0, dt / AFTER)
	var rig: CamRig = g.agents.rig
	if drip <= 0.0 or Prefs.low or rig == null or rig.cam == null or rig.zoom >= NEAR:
		if visible:
			visible = false
			seats.clear()
			_sig = 0
		_till = 0.0
		return
	_till -= dt
	if _scan != null:
		if _scan.go(TRIS):
			_edge[_of] = _ends(_scan)
			_scan = null
			_till = 0.0
	elif _till <= 0.0:
		_till = 0.4
		_look(rig)
	_mat.set_shader_parameter("much", drip * (1.0 - smoothstep(NEAR - 2.5, NEAR, rig.zoom)))

## The places along the edge of a roof, and how far it is from there to whatever lies below.
func _ends(s: HouseFire.Scan) -> Array:
	var out: Array = []
	for e: Array in s.seats(1.0):
		if int(e[3]) != HouseFire.EAVES:
			continue
		var p: Vector3 = e[0]
		var x := floori((p.x - s._at.x) / HouseFire.CELL)
		var y := floori((p.z - s._at.y) / HouseFire.CELL)
		var low := maxf(0.0, s._high(x, y))
		if p.y - low > 0.2:
			out.append([p, p.y - low])
	return out

## The houses nearest the middle of the picture.
func _look(rig: CamRig) -> void:
	var mid := Vector2(rig.target.x, rig.target.z)
	var close: Array = []
	for b: Game.Bld in g.blds:
		if b.mesh == null or b.node == null or b.mesh.mesh == null or b.id == "jalan" or not b.node.is_visible_in_tree():
			continue
		var d := mid.distance_to(Vector2(b.node.position.x, b.node.position.z))
		if d < rig.zoom * 0.95 + 1.5:
			close.append([d, b])
	close.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var sig := 1
	var take: Array = []
	for e: Array in close:
		var b: Game.Bld = e[1]
		if not _edge.has(b.mesh.mesh):
			if _edge.size() > 60:   # (many a model has been looked at: begin anew)
				_edge.clear()
			_of = b.mesh.mesh
			_scan = HouseFire.Scan.new(_of)
			break
		if (_edge[b.mesh.mesh] as Array).is_empty():   # no roof: a fence, a garden
			continue
		take.append(b)
		sig = hash([sig, b.uid, b.mesh.mesh.get_instance_id(), b.mesh.global_transform])
		if take.size() >= HOUSES:
			break
	if sig == _sig:
		return
	_sig = sig
	seats.clear()
	for b: Game.Bld in take:
		var gt := b.mesh.global_transform
		var l: Array = _edge[b.mesh.mesh]
		for k in mini(l.size(), MOST / HOUSES + 6):
			if seats.size() < MOST:
				seats.append([gt * (l[k][0] as Vector3), float(l[k][1]), b.uid])
	for k in seats.size():
		var at: Vector3 = seats[k][0]
		multimesh.set_instance_transform(k, Transform3D(Basis.IDENTITY, at))
		multimesh.set_instance_custom_data(k, Color(seats[k][1], fposmod(at.x * 7.31 + at.z * 3.77, 1.0), fposmod(at.x * 2.17 + at.z * 9.13, 1.0), 0.0))
	multimesh.visible_instance_count = seats.size()
	visible = not seats.is_empty()
