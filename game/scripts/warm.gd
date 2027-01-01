class_name Warm
extends RefCounted
## The first time something is drawn that has not been drawn before, the graphics driver has to make a small program for
## it, and the picture stops until that is done: at the first dusk, when the lamps begin to shine, it was twenty-five of
## them in one go and half a second. In a browser this cannot be done beside the game, and nothing is kept from one visit
## to the next. So there everything is drawn once behind the loading screen: a grain of each material that is anywhere in
## the kampung (shown or not) and of those that come later (`_later`), first by day and then in the light of a lamp.
##
## The engine makes its programs for a material's shader and for the light that falls into the picture, not for the
## material: so one of each kind is enough. What is drawn here is kept in `_kept`: a shader nobody holds any more is
## thrown away, and would have to be made again.

const SHADERS := {   # what is not on the land when the game begins, and whether it is drawn many at once
	"blaze": false, "splash": true, "fx_smoke": false, "diorama_see": false, "diorama_leaf_see": false, "crown_see": false, "lens_far": false, "outland": false,
	"prints": true, "eaves": true, "diorama_both": false}
# (Not fireworks, the shadow play, burnt paper and an open grave: each comes once in a season and is five programs, a tenth of a second
# at the most when it comes. Here all of them would make every start longer.)

static var force := -1                   # checks: 0 never, 1 always
static var made := 0                     # how many kinds were drawn the last time (checks)
static var ms := 0                       # ...and how long it took
static var _kept := {}                   # kind -> the material

## Only in the browser: an app keeps what its driver has made, and a phone's memory is better left alone at the start.
static func wanted() -> bool:
	return force == 1 or (force < 0 and OS.has_feature("web") and DisplayServer.get_name() != "headless")

## Draws one grain of everything in front of `cam`; three pictures, and all of it is gone again.
static func up(main: Node, cam: Camera3D, terrain: Terrain) -> void:
	var t0 := Time.get_ticks_msec()
	var kinds := {}          # kind -> [material, many at once?, does it cast a shadow?]
	_walk(main, kinds)
	_later(kinds, terrain)
	made = kinds.size()
	var hold := Node3D.new()
	hold.position = Vector3(0, 0, -88.0)   # (the camera stands 90 from what it looks at, and sees only what is about there)
	cam.add_child(hold)
	var grain := QuadMesh.new()
	grain.size = Vector2.ONE * 0.0005
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = grain
	many.instance_count = 1
	many.set_instance_transform(0, Transform3D.IDENTITY)
	for k: String in kinds:
		var e: Array = kinds[k]
		_kept[k] = e[0]
		var n: GeometryInstance3D
		if e[1]:
			n = MultiMeshInstance3D.new()
			(n as MultiMeshInstance3D).multimesh = many
		else:
			n = MeshInstance3D.new()
			(n as MeshInstance3D).mesh = grain
		n.material_override = e[0]
		n.custom_aabb = AABB(Vector3.ONE * -0.2, Vector3.ONE * 0.4)
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if e[2] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hold.add_child(n)
	var lamp := OmniLight3D.new()   # so faint that nobody could see it: that it is there is what counts
	lamp.light_energy = 0.0001
	lamp.omni_range = 1.0
	lamp.visible = false
	hold.add_child(lamp)
	var page := _page()
	main.add_child(page)
	for lit: bool in [false, true]:
		if not is_instance_valid(lamp):
			break
		lamp.visible = lit
		await main.get_tree().process_frame
		await main.get_tree().process_frame   # (that picture is drawn between the two)
	if is_instance_valid(hold):
		hold.queue_free()
	if is_instance_valid(page):
		page.queue_free()
	ms = Time.get_ticks_msec() - t0

## Every material there is under `n`, one of each kind.
static func _walk(n: Node, kinds: Dictionary) -> void:
	var g := n as GeometryInstance3D
	if g != null:
		var mesh: Mesh = null
		var many := false
		if g is MeshInstance3D:
			mesh = (g as MeshInstance3D).mesh
		elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh != null:
			mesh = (g as MultiMeshInstance3D).multimesh.mesh
			many = true
		elif g is CPUParticles3D:
			mesh = (g as CPUParticles3D).mesh
			many = true
		var casts := g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if g.material_override != null:
			_note(g.material_override, many, casts, kinds)
		elif mesh != null:
			for k in mesh.get_surface_count():
				_note(mesh.surface_get_material(k), many, casts, kinds)
	for c in n.get_children():
		_walk(c, kinds)

static func _note(m: Material, many: bool, casts: bool, kinds: Dictionary) -> void:
	if m == null or (m is ShaderMaterial and (m as ShaderMaterial).shader == null):
		return
	var k := "%s %d %d" % [_kind(m), int(many), int(casts)]
	if not kinds.has(k):
		kinds[k] = [m, many, casts]

## What the engine tells materials apart by: the shader, or for the engine's own kind which of its parts are used.
static func _kind(m: Material) -> String:
	if m is ShaderMaterial:
		return str((m as ShaderMaterial).shader.get_instance_id())
	var b := m as BaseMaterial3D
	if b == null:
		return str(m.get_instance_id())
	return "%d %d %d %d %d %d %d %d %d %d %d %d" % [b.transparency, b.blend_mode, b.cull_mode, b.depth_draw_mode, b.shading_mode, b.billboard_mode,
		int(b.billboard_keep_scale), int(b.no_depth_test), int(b.vertex_color_use_as_albedo), int(b.disable_fog), int(b.disable_receive_shadows), int(b.albedo_texture != null)]

static func _later(kinds: Dictionary, terrain: Terrain) -> void:
	for id: String in SHADERS:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/%s.gdshader" % id)
		_note(m, SHADERS[id], id in ["diorama_see", "diorama_leaf_see", "crown_see", "diorama_both"], kinds)
	for through: bool in [true, false]:   # whatever is chosen has a line round it, a person and a wood alike
		var m := ShaderMaterial.new()
		m.shader = Outline._shader(through, false)
		_note(m, false, false, kinds)
	for m: Material in terrain._pick_materials("mark", 1, 4) + terrain._pick_materials("hover", 2, 6):
		_note(m, true, false, kinds)
	_note(SmallArt.glow(), true, false, kinds)
	_note(Flames.see(), false, false, kinds)   # the flames of a house one looks through
	const A := BaseMaterial3D.TRANSPARENCY_ALPHA
	const SOLID := BaseMaterial3D.TRANSPARENCY_DISABLED
	const NO := BaseMaterial3D.BILLBOARD_DISABLED
	const TURNED := BaseMaterial3D.BILLBOARD_PARTICLES
	_note(StandardMaterial3D.new(), false, true, kinds)                        # the wood of a felled tree
	_note(_plain(A, TURNED, true, true, false, terrain.soft_tex), true, false, kinds)   # the dust of a new building (Feel)
	_note(_plain(SOLID, TURNED, false, false, false), true, false, kinds)      # sparks (DayLife)
	_note(_plain(SOLID, NO, false, false, true), true, false, kinds)           # the leaves of a felled tree (Felling)
	var chip := StandardMaterial3D.new()
	chip.cull_mode = BaseMaterial3D.CULL_DISABLED
	_note(chip, true, true, kinds)                                             # its chips
	_note(_plain(A, NO, false, true, true, null, true), false, false, kinds)   # the light of the small lamps (ModelsRaya)
	var mark := _plain(A, NO, false, false, false)                             # where a building would stand (UI)
	mark.no_depth_test = true
	_note(mark, false, false, kinds)

static func _plain(see: BaseMaterial3D.Transparency, face: BaseMaterial3D.BillboardMode, keep: bool, tinted: bool, both: bool,
		tex: Texture2D = null, clear := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = see
	m.billboard_mode = face
	m.billboard_keep_scale = keep
	m.vertex_color_use_as_albedo = tinted
	m.cull_mode = BaseMaterial3D.CULL_DISABLED if both else BaseMaterial3D.CULL_BACK
	m.albedo_texture = tex
	m.disable_fog = clear
	return m

## The one shader of the flat things that comes late: the soft background of the pictures for the album (PhotoLens).
static func _page() -> CanvasLayer:
	var l := CanvasLayer.new()
	var r := ColorRect.new()
	r.size = Vector2.ONE
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/lens_soft.gdshader")
	_kept["lens_soft"] = m
	r.material = m
	l.add_child(r)
	return l
