class_name FarTown
extends Node3D
## The small parts of the buildings seen from far off: the leaves of their doors, the soft shade on the ground under them, the glow of their
## lamps in the night air. Each is a draw of its own, three or four to a house, and from far off a whole town of them is in the picture.
## Beyond FROM they are put together, one mesh of each material for the whole kampung, and the single ones are not drawn.
## The joined ones are laid anew when something is built or taken down and, once a second, when a door has swung. Coming nearer, the single
## ones are back. For the eye alone: nothing of the game asks for it.

const FROM := 40.0         # zoom (tiles across the short side of the screen)
const AT := Vector3(0.3, 0.0, 0.3)   # not on the corner of a tile: what stands on one is taken for a building and grows old (diorama_inc.gdshaderinc)

var g: Game
var on := false
var _hidden: Array[MeshInstance3D] = []
var _single: Array[MeshInstance3D] = []   # ...those of them that are lamps' light, and go on and off with the lamps
var _joined: Array[MeshInstance3D] = []
var _stamp := -1
var _count := -1
var _ajar := 0.0
var _wait := 0.0

func _init(game: Game) -> void:
	g = game
	name = "FarTown"
	position = AT
	process_priority = 80   # when the doors have swung

func _process(dt: float) -> void:
	var rig = g.agents.rig
	if rig == null or rig.cam == null:
		return
	var far: bool = rig.zoom > FROM + (-1.0 if on else 1.0) and not Eyes.on
	if not far:
		if on:
			_apart()
		return
	_wait -= dt
	if on and g.blds.size() == _count and g.made == _stamp:
		if _wait > 0.0:
			return
		_wait = 1.0
		if is_equal_approx(_doors(), _ajar):
			return
	_apart()
	_join()

func _doors() -> float:
	var s := 0.0
	for b in g.blds:
		s += b.ajar
	return s

func _join() -> void:
	on = true
	_wait = 1.0
	_count = g.blds.size()
	_stamp = g.made
	_ajar = _doors()
	var by := {}   # material -> SurfaceTool
	var back := global_transform.affine_inverse()
	for b in g.blds:
		for mi: MeshInstance3D in b.trims:
			if not is_instance_valid(mi) or mi.mesh == null:
				continue
			var light := mi.is_in_group(&"lamp_pools")
			# (one that is mirrored would show its inside; and the light of a lamp asks which way it lies itself)
			if b.flip or (light and absf(angle_difference(b.rot, 0.0)) > 0.01) or not (mi.visible or light) or not b.node.is_visible_in_tree():
				continue
			var mat := mi.mesh.surface_get_material(0)
			if mi.mesh.get_surface_count() != 1 or mi.material_override != null or mi.get_surface_override_material(0) != null:
				continue
			if not by.has(mat):
				by[mat] = SurfaceTool.new()
				(by[mat] as SurfaceTool).begin(Mesh.PRIMITIVE_TRIANGLES)
			(by[mat] as SurfaceTool).append_from(mi.mesh, 0, back * mi.global_transform)
			mi.visible = false
			if light:
				mi.remove_from_group(&"lamp_pools")
				_single.append(mi)
			else:
				_hidden.append(mi)
	for mat: Material in by:
		var all: SurfaceTool = by[mat]
		all.set_material(mat)
		var mi := MeshInstance3D.new()
		mi.mesh = all.commit()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mat == Game._pool_material:
			mi.add_to_group(&"lamp_pools")
			mi.visible = g.sky.lamps
			mi.extra_cull_margin = 1.0
		add_child(mi)
		_joined.append(mi)

func _apart() -> void:
	on = false
	for mi: Variant in _hidden:
		if is_instance_valid(mi):
			(mi as MeshInstance3D).visible = true
	for mi: Variant in _single:
		if is_instance_valid(mi):
			(mi as MeshInstance3D).add_to_group(&"lamp_pools")
			(mi as MeshInstance3D).visible = g.sky.lamps
	_hidden.clear()
	_single.clear()
	for mi in _joined:
		mi.queue_free()
		mi.visible = false
	_joined.clear()
