class_name PhotoLens
extends RefCounted
## The soft background of photographs, as of a phone's portrait picture: who or what a photograph is of stays sharp from feet
## to hat, and the land behind, beside and before them softens the further away it is. Only photographs have it (the player's
## own, BookUI.photo; the album's, AlbumEye): the game itself is sharp from edge to edge, always, and nothing of this is ever
## on the screen (the owner had the blurred bands of the usual view taken out).
##
## How: the picture is drawn as it always is and read. Then the same moment is drawn once more, but in a violet that says how
## far everything is from what the picture is of (lens_far.gdshader), and over that the picture itself, softened by that
## (lens_soft.gdshader); that is read, and everything is as before.
##   take    the player's screen: both drawings are made at once, between two frames and without being shown
##   glass   the album's own eye (computers): a second small picture that is drawn in the same frame as the first
## The colours stay. Whoever cannot do it (a phone that does not tell how far things are, a shader that is stood in for)
## gives a picture that is not the same any more: that is seen (same), and the sharp one is used.
##
## Settings has a switch for it (Prefs.soft). Not in Saver mode, not for the kampung from afar.

const WIDE := 0.0135          # how far a point is spread at the most, as a part of the picture's shorter side
const NEAR := 9.0             # up to so many tiles across the picture it has its full strength...
const FAR := 17.0             # ...and from here on none: a view of the kampung, not of somebody
const LAYER := 1 << 17        # what only the glass of the album's eye sees

const HOLD := 180.0           # ms: a device that was held longer by the last one makes no more of them by itself (the album's)

static var last := {}         # what the last one took, in ms (review)
static var _quad: QuadMesh
static var _held := {}        # its two shaders: thrown away after each picture they had to be made again for the next, and it stood still longer
static var _cannot := false   # this device gave another picture: it is not asked again

## What is to stay sharp, and how fast the rest softens.
class Focus:
	var mid := Vector2.ZERO      # on the ground
	var half := Vector2.ZERO
	var clear := 0.5
	var far := 4.0
	var power := 1.0

static func on(m: Node) -> bool:
	return Prefs.soft and not Prefs.low and not _cannot and DisplayServer.get_name() != "headless" and (m.care == null or not m.care.busy)

## May the album do it on the player's screen, while they watch? Not where that made the picture stand still for long.
static func quick() -> bool:
	return float(last.get("first", 0.0)) + float(last.get("second", 0.0)) <= HOLD

## Round these points of the world, in a picture that shows `span` tiles of it across its shorter side. Null: nothing to soften.
static func round_(pts: Array[Vector3], span: float, sure := true) -> Focus:
	var power := 1.0 - smoothstep(NEAR, FAR, span)
	if pts.is_empty() or power < 0.05:
		return null
	var box := Rect2(pts[0].x, pts[0].z, 0, 0)
	for p in pts:
		box = box.expand(Vector2(p.x, p.z))
	var f := Focus.new()
	f.mid = box.get_center()
	f.half = box.size * 0.5
	f.clear = 0.35 + 0.05 * span
	f.far = 0.9 + 0.55 * span
	f.power = power
	if not sure:   # (nobody in particular: the middle of the view, and a hint of it only)
		f.clear += 0.2 * span
		f.power *= 0.55
	return f

# ---------- the player's screen ----------

## What the player's view is of just now: whoever or whatever sitting back shows, or whoever is followed or chosen; else
## the middle of it. Null for a view of the whole kampung.
static func of_view(m: Node) -> Focus:
	if Eyes.on:   # (the haze does it there)
		return null
	var rig: Node = m.rig
	var span: float = rig.cam.size * minf(1.0, rig.vp_size().x / maxf(1.0, rig.vp_size().y))
	var pts: Array[Vector3] = []
	var b: RefCounted
	var who: Array = []
	if m.moments != null and m.moments.touring:
		var now: RefCounted = m.moments.show.now
		if now != null:
			if now.kind == "wide":
				return null
			if now.kind == "place":
				b = now.b
			else:
				who = m.moments.eye.who if m.moments.eye.on and not m.moments.eye.who.is_empty() else now.who
				if now.thing != null and is_instance_valid(now.thing):
					pts.append(now.thing.global_position)
	elif m.walk.who != null:
		who = [m.walk.who]
	elif m.ui.sel != null:
		b = m.ui.sel
	for u: RefCounted in who:
		if not u.gone and is_instance_valid(u.node) and u.node.is_visible_in_tree():
			pts.append(u.node.global_position)
	if b != null and b.mesh != null and b.mesh.mesh != null:
		var bx: AABB = b.mesh.global_transform * b.mesh.mesh.get_aabb()
		pts.append(bx.position)
		pts.append(bx.end)
	if pts.is_empty():
		return round_([rig.target + rig.aim] as Array[Vector3], span, false)
	return round_(pts, span)

## The player's screen as a photograph, with whatever lies over it (the kampung's name in the corner) sharp. Asked for
## between two frames (after SceneTree.process_frame): nothing has moved since the last one then, and nothing moves
## meanwhile. `part`: only so much of the screen's shorter side will be kept, and is to look as soft as a whole picture would.
## Null: there is nothing to soften, and nothing was done.
static func take(m: Node, f: Focus, part := 1.0) -> Image:
	if f == null or not on(m) or not m.sky.post_layer.visible:
		return null
	var t0 := Time.get_ticks_usec()
	var vp := m.get_viewport()
	var cam := vp.get_camera_3d()
	# everything here is told to the drawing itself, not to the nodes: none of them notices anything
	var over: Array[RID] = []
	for l in m.find_children("*", "CanvasLayer", false, false):
		if l.layer > 0 and l.visible:
			for c in l.get_children():
				if c is CanvasItem and c.visible:
					over.append(c.get_canvas_item())
	for c in over:
		RenderingServer.canvas_item_set_visible(c, false)
	RenderingServer.force_draw(false)
	var plain := vp.get_texture().get_image()
	for c in over:
		RenderingServer.canvas_item_set_visible(c, true)
	if plain == null or plain.is_empty():
		return null
	var t1 := Time.get_ticks_usec()
	var tex := ImageTexture.create_from_image(plain)
	var far := _far(f, cam)
	var soft := _soft(tex, part)
	var sheet := RenderingServer.instance_create2(_sheet().get_rid(), cam.get_world_3d().scenario)
	RenderingServer.instance_geometry_set_material_override(sheet, far.get_rid())
	RenderingServer.instance_geometry_set_cast_shadows_setting(sheet, RenderingServer.SHADOW_CASTING_SETTING_OFF)
	RenderingServer.instance_set_layer_mask(sheet, DaySky.LAYER)   # (what only the player's camera sees)
	RenderingServer.instance_set_ignore_culling(sheet, true)
	RenderingServer.instance_set_transform(sheet, cam.global_transform.translated_local(Vector3(0, 0, -cam.near - 1.0)))
	var post: RID = (m.sky.post_layer.get_child(0) as CanvasItem).get_canvas_item()
	var page := RenderingServer.canvas_item_create()
	RenderingServer.canvas_item_set_parent(page, m.sky.post_layer.get_canvas())
	RenderingServer.canvas_item_set_material(page, soft.get_rid())
	RenderingServer.canvas_item_add_texture_rect(page, Rect2(Vector2.ZERO, vp.get_visible_rect().size), tex.get_rid())
	RenderingServer.canvas_item_set_visible(post, false)
	RenderingServer.force_draw(false)
	var out := vp.get_texture().get_image()
	RenderingServer.free_rid(page)
	RenderingServer.free_rid(sheet)
	RenderingServer.canvas_item_set_visible(post, true)
	var good := same(plain, out)
	last = {"first": (t1 - t0) / 1000.0, "second": (Time.get_ticks_usec() - t1) / 1000.0, "same": good}
	if not good:   # not here, then, and not again: the picture as it always was
		_cannot = true
		Diag.note("photograph: no soft background on this device")
		RenderingServer.force_draw(false)
		out = vp.get_texture().get_image()
	return out

# ---------- the album's own eye ----------

## The glass before the album's eye: a viewport round `vp` (which it holds, so that it is drawn after it, in the same frame).
static func glass(vp: SubViewport) -> SubViewport:
	var out := SubViewport.new()
	out.size = vp.size
	out.render_target_update_mode = SubViewport.UPDATE_DISABLED
	out.positional_shadow_atlas_size = 0
	out.gui_disable_input = true
	out.handle_input_locally = false
	out.add_child(vp)
	return out

## ...and what it is looked through at, once the eye stands where it is to stand.
static func look(out: SubViewport, eye: Camera3D, f: Focus) -> void:
	if f == null:
		return
	var cam := eye.duplicate(0) as Camera3D
	for c in cam.get_children():   # (the sky it carries: far away is far away)
		cam.remove_child(c)
		c.free()
	cam.cull_mask = eye.cull_mask | LAYER
	out.add_child(cam)
	cam.global_transform = eye.global_transform
	cam.current = true
	var sheet := MeshInstance3D.new()
	sheet.mesh = _sheet()
	sheet.material_override = _far(f, eye)
	sheet.layers = LAYER
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sheet.ignore_occlusion_culling = true
	sheet.position = Vector3(0, 0, -eye.near - 1.0)
	cam.add_child(sheet)
	var l := CanvasLayer.new()
	var page := TextureRect.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.texture = (out.get_child(0) as SubViewport).get_texture()
	page.material = _soft(page.texture)
	l.add_child(page)
	out.add_child(l)
	out.render_target_update_mode = SubViewport.UPDATE_ONCE

# ---------- both ----------

static func _sheet() -> QuadMesh:
	if _quad == null:
		_quad = QuadMesh.new()
	return _quad

static func _shader(id: String) -> Shader:
	if not _held.has(id):
		_held[id] = load("res://shaders/%s.gdshader" % id)
	return _held[id]

static func _far(f: Focus, cam: Camera3D) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = _shader("lens_far")
	mat.render_priority = 127   # (the last of all that is drawn)
	var a := -cam.global_basis.z
	mat.set_shader_parameter("ahead", Vector2(a.x, a.z).normalized())
	mat.set_shader_parameter("mid", f.mid)
	mat.set_shader_parameter("half_size", f.half)
	mat.set_shader_parameter("clear", f.clear)
	mat.set_shader_parameter("far", f.far)
	mat.set_shader_parameter("power", f.power)
	return mat

static func _soft(tex: Texture2D, part := 1.0) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = _shader("lens_soft")
	mat.set_shader_parameter("pic", tex)
	mat.set_shader_parameter("wide", minf(tex.get_width(), tex.get_height()) * WIDE * part)
	return mat

## Is this still the same picture, only softer? Its light and colours, all in all, are what they were, and most spots look
## much as before. (What lies over the softened one, a name in a corner, is a small part of it.)
static func same(plain: Image, soft: Image) -> bool:
	if soft == null or soft.is_empty() or soft.get_size() != plain.get_size():
		return false
	const N := 32
	var off := 0
	var sum := Vector3.ZERO
	for j in N:
		for i in N:
			var x := int((i + 0.5) / N * plain.get_width())
			var y := int((j + 0.5) / N * plain.get_height())
			var a := plain.get_pixel(x, y)
			var b := soft.get_pixel(x, y)
			var d := Vector3(b.r - a.r, b.g - a.g, b.b - a.b)
			if absf(d.x) + absf(d.y) + absf(d.z) > 0.75:
				off += 1
			else:
				sum += d
	sum /= N * N
	return off < N * N * 0.14 and absf(sum.x) + absf(sum.y) + absf(sum.z) < 0.06
