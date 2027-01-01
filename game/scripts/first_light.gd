class_name FirstLight
extends RefCounted
## The first drawing of the land on a phone. There everything is new to the graphics driver at once: it makes the real programs
## for every surface, with light, haze and crowds of the same thing, and the buffers for bloom, shadows and finish. When a phone falls
## over that, one drawing of everything names nothing. So it is drawn in pieces, still under the loading screen and with its own
## materials and light: each one is written down first (Stumble.step) and really through the graphics chip before the next one is.
## The picture stands still for a piece at a time only. Nothing is told to the nodes: only the drawing knows of it (RenderingServer),
## and afterwards everything is as it was. What this phone is to go without (Stumble.off) is left out for good.
##
## Only once in a run of the program, and only where Stumble.on is: phones and tablets.

const PIECES := ["ground", "water", "trees", "houses", "people", "small things", "sky"]

static var _seen := false
static var took: PackedStringArray = []   # each piece and its time

static func draw(main: Node) -> void:
	var vp: Viewport = main.get_viewport()
	if _seen:   # another kampung in the same run: the driver has all this
		vp.disable_3d = false
		_leave_out(main, _sorted(main))
		return
	_seen = true
	var tree: SceneTree = main.get_tree()
	var t0 := Time.get_ticks_msec()
	var eye := _eye(vp)
	# the title or the panels, without the land; everything takes its first step and stands where it is to stand
	Stumble.step("draw panels")
	await tree.process_frame
	_through(eye, "panels")
	main.process_mode = Node.PROCESS_MODE_DISABLED
	var sets := _sorted(main)
	for p: String in PIECES:
		_show(sets[p], false)
	var sky: Node = main.sky
	var shadows: bool = sky.sun.shadow_enabled
	var finish: bool = sky.post_layer.visible
	sky.sun.shadow_enabled = false
	sky.post_layer.visible = false
	vp.disable_3d = false
	var air := "air" if Stumble.off.has("bloom") else "bloom"
	Stumble.step("draw " + air)   # nothing but the air: the buffers that the land will be drawn into, and what is done to them
	_through(eye, air)
	if shadows:   # the same with the buffer for the shadows. From here on it is on: without it, every surface would need a program more
		Stumble.step("draw shadows")
		sky.sun.shadow_enabled = true
		_through(eye, "shadows")
	for p: String in PIECES:
		if sets[p].is_empty() or Stumble.off.has("no " + p):
			continue
		await Loading.step("light")
		Stumble.step("draw " + p)
		_show(sets[p], true)
		_through(eye, p)
		_show(sets[p], false)
	await Loading.step("light")
	Stumble.step("draw together")
	for p: String in PIECES:
		_show(sets[p], true)
	_leave_out(main, sets)
	_through(eye, "together")
	if finish:
		await Loading.step("light")
		Stumble.step("draw finish")
		sky.post_layer.visible = true
		_through(eye, "finish")
	RenderingServer.free_rid(eye[1])
	RenderingServer.free_rid(eye[2])
	RenderingServer.free_rid(eye[0])
	main.process_mode = Node.PROCESS_MODE_INHERIT
	Diag.note("drawn in pieces in %d ms: %s" % [Time.get_ticks_msec() - t0, ", ".join(took)])

## All that can be seen, piece by piece.
static func _sorted(main: Node) -> Dictionary:
	var sets := {}
	for p: String in PIECES:
		sets[p] = []
	for g: GeometryInstance3D in main.find_children("*", "GeometryInstance3D", true, false):
		if g.is_visible_in_tree() and g.get_viewport() == main.get_viewport():
			sets[piece_of(g, main)].append(g)
	return sets

## What this phone fell over even when it was plain is not drawn at all.
static func _leave_out(main: Node, sets: Dictionary) -> void:
	for p: String in PIECES:
		if Stumble.off.has("no " + p):
			_show(sets[p], false)
	# (of these, new ones come as time goes by)
	if Stumble.off.has("no sky"):
		main.sky.backdrop.visible = false
		main.sky.flies.visible = false
	if Stumble.off.has("no people"):
		main.game.agents.visible = false
	if Stumble.off.has("no small things"):
		main.fx.visible = false
		if main.small != null:
			main.small.visible = false

## Which piece something belongs to: by where it hangs and by what it is painted with.
static func piece_of(g: GeometryInstance3D, main: Node) -> String:
	var n: Node = g
	var under: Node = g
	while n != null and n != main:
		if n == main.game.agents:
			return "people"
		under = n
		n = n.get_parent()
	if under == main.game:
		return "houses"
	if under == main.sky or under == main.rig:
		return "sky"
	if under == main.terrain:
		var paint := paint_of(g)
		for id: String in ["ground", "patch", "turf"]:
			if id in paint:
				return "ground"
		for id: String in ["water", "fall"]:
			if id in paint:
				return "water"
		if "diorama_leaf" in paint or "crown" in paint or (g is MultiMeshInstance3D and "diorama" in paint):
			return "trees"
	return "small things"

static func paint_of(g: GeometryInstance3D) -> PackedStringArray:
	var out := PackedStringArray()
	var mats: Array[Material] = [g.material_override]
	var mesh: Mesh = g.mesh if g is MeshInstance3D else (g.multimesh.mesh if g is MultiMeshInstance3D and g.multimesh != null else null)
	if g.material_override == null and mesh != null:
		for k in mesh.get_surface_count():
			mats.append(g.get_active_material(k) if g is MeshInstance3D else mesh.surface_get_material(k))
	for m in mats:
		if m is ShaderMaterial and m.shader != null:
			out.append(m.shader.resource_path.get_file().get_basename())
	return out

static func _show(what: Array, yes: bool) -> void:
	for g: Variant in what:
		if is_instance_valid(g):
			RenderingServer.instance_set_visible(g.get_instance(), yes and g.is_visible_in_tree())

## Draws now, and comes back when the graphics chip is done with it: a driver works behind, and a fall would otherwise come during one of
## the next pieces. Drawing without putting it on the screen makes the engine wait for the chip (glFinish), and in case a driver takes that
## lightly, the whole picture made very small is read back, which cannot be had before the picture itself is there.
static func _through(eye: Array, what: String) -> void:
	var t := Time.get_ticks_usec()
	RenderingServer.force_draw(false)
	var got := RenderingServer.texture_2d_get(RenderingServer.viewport_get_texture(eye[0]))
	last = got
	took.append("%s %d" % [what, roundi((Time.get_ticks_usec() - t) / 1000.0)])

static var last: Image   # (checks: what was read back)

## The small picture of the picture. It hangs on no other viewport and is newer than the window's, so it is drawn after it.
static func _eye(vp: Viewport) -> Array:
	var eye := RenderingServer.viewport_create()
	RenderingServer.viewport_set_size(eye, 8, 8)
	RenderingServer.viewport_set_disable_3d(eye, true)
	RenderingServer.viewport_set_update_mode(eye, RenderingServer.VIEWPORT_UPDATE_ALWAYS)
	RenderingServer.viewport_set_active(eye, true)
	var canvas := RenderingServer.canvas_create()
	RenderingServer.viewport_attach_canvas(eye, canvas)
	var page := RenderingServer.canvas_item_create()
	RenderingServer.canvas_item_set_parent(page, canvas)
	RenderingServer.canvas_item_add_texture_rect(page, Rect2(0, 0, 8, 8), RenderingServer.viewport_get_texture(vp.get_viewport_rid()))
	return [eye, page, canvas]
