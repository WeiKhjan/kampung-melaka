class_name CrowdShade
extends MultiMeshInstance3D
## The shadows of everybody in the kampung in one draw. Each figure has a squat ball at its feet that casts its shadow and
## is never seen itself (Chars._shade): a hundred people were a hundred draws of one and the same ball. Here they are one.
## The ball of whoever is counted here is switched off, and switched on again when they leave the lists of Agents.
## Drawn exactly as before: the same ball, in the same place.

const MOST := 256

var _of: Agents
var _stamp := 0
var _mine := {}      # ball -> the last frame it was counted in

func _init(of: Agents) -> void:
	_of = of
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Chars.shade_mesh()
	mm.instance_count = MOST
	mm.visible_instance_count = 0
	multimesh = mm
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	custom_aabb = AABB(Vector3(-2, -0.5, -2), Vector3(Terrain.N + 4, 3.0, Terrain.N + 4))
	top_level = true
	process_priority = 90   # when all have moved

func _process(_dt: float) -> void:
	_stamp += 1
	var n := 0          # balls drawn...
	var met := 0        # ...and people met, indoors too
	for l: Array[Agents.Unit] in _of._everyone:
		for u: Agents.Unit in l:
			if u.gone or not is_instance_valid(u.node):
				continue
			var ball: MeshInstance3D = u.node.get_meta(&"shade") if u.node.has_meta(&"shade") else null
			if ball == null or met >= MOST:
				continue
			if not _mine.has(ball):
				ball.visible = false
			_mine[ball] = _stamp
			met += 1
			if u.node.is_visible_in_tree():
				multimesh.set_instance_transform(n, ball.global_transform)
				n += 1
	multimesh.visible_instance_count = n
	visible = n > 0
	if _mine.size() == met:
		return
	for ball: Variant in _mine.keys():   # whoever is no longer on the lists casts their own shadow again
		if not is_instance_valid(ball):
			_mine.erase(ball)
		elif int(_mine[ball]) != _stamp:
			(ball as MeshInstance3D).visible = true
			_mine.erase(ball)
