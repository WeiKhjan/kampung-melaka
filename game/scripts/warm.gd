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
##
## An app keeps what its driver has made (the engine's own store, user://shader_cache), but in the first start after an install and
## after every update there is nothing in it yet, and then it is a phone that makes them in the middle of the game: a hundred and more
## in the first minutes, thirty of them in one picture at the first dusk. So an app does the same ONCE for a build (`owed`, `once`), and with
## more in it, since it does not have to be done again. A phone is handed one kind at a time and the kite flies on between them: no
## long stop and no heap of work for its driver. NOTE says that it is done. It is a step of Stumble ("warm ...": a phone that
## falls there, has fallen before or is opened gently goes without for good with that build, and nothing else is changed by it).

const SHADERS := {   # what is not on the land when the game begins, and whether it is drawn many at once
	"blaze": false, "splash": true, "fx_smoke": false, "diorama_see": false, "diorama_leaf_see": false, "crown_see": false, "lens_far": false, "outland": false,
	"prints": true, "eaves": true}
# (Not fireworks, the shadow play, burnt paper and an open grave: each comes once in a season and is five programs, a tenth of a second
# at the most when it comes. Here all of them would make every start longer.)

static var force := -1                   # checks: 0 never, 1 always
static var made := 0                     # how many kinds were drawn the last time (checks)
static var ms := 0                       # ...and how long it took
static var told: Array = []              # what was said of the time it still takes: [msec since it began, seconds], whenever that changed
static var _kept := {}                   # kind -> the material

## In a browser, at every start.
static func wanted() -> bool:
	return force == 1 or (force < 0 and OS.has_feature("web") and DisplayServer.get_name() != "headless")

## Draws one grain of everything in front of `cam`; three pictures, and all of it is gone again.
static func up(main: Node, cam: Camera3D, terrain: Terrain) -> void:
	var t0 := Time.get_ticks_msec()
	var kinds := {}          # kind -> [material, many at once?, does it cast a shadow?]
	_walk(main, kinds)
	_eyes(kinds)
	_later(kinds, terrain)
	made = kinds.size()
	var hold := Node3D.new()
	hold.position = _before(cam)
	cam.add_child(hold)
	var meshes := _grain()
	for k: String in kinds:
		var e: Array = kinds[k]
		_kept[k] = e[0]
		hold.add_child(_node(e, meshes))
	var lamp := _lamp()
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

const NOTE := "user://prepared.json"   # {"n": the build, "gl": the driver, "done": ["full", "saver"], "tries": begun and not ended}
const LONGEST := 45000       # msec: what is not made by then is made in the game, as it always was (--warm, for the checks: however long it takes)
const TURN := 6000           # msec, the same for another picture quality in the middle of the game
const AT_ONCE := 6           # kinds handed over together, at most...
const QUICK := 50            # ...while each such handful takes no longer than this (msec) more than a picture with nothing in it
const MANY := ["eaves", "fx_rain", "fx_splash", "prints", "soles", "splash", "turf", "diorama_bloom", "diorama_bloom_leaf"]   # shaders of things drawn many at once
const ALONE := ["backdrop", "burning_sheet", "diorama_grave", "diorama_hang", "fall", "flag_cloth", "fw_burst", "fw_ground", "fw_rocket", "ground", "lens_far", "outland",
	"patch", "pool", "sky_dome", "water", "wayang"]   # ...and one by one. (Of those in neither list, both are made)
const RARE := ["flag_cloth", "wayang", "fw_rocket", "fw_burst", "fw_ground", "burning_sheet", "diorama_hang", "diorama_grave"]   # last of all: these can wait for a season

## Is there something to be drawn beforehand in this start of an app?
static func owed() -> bool:
	if OS.has_feature("web") or Stumble.cold != "" or force == 0:
		return false
	if force == 2:
		return true
	if DisplayServer.get_name() == "headless" and not "--warm" in OS.get_cmdline_user_args():
		return false
	var d := _note_of()
	return not _grade() in (d["done"] as Array) and (Stumble.on or int(d["tries"]) < 2)   # (a computer has no Stumble that would know of a fall)

## The pictures of Saver are drawn by other programs: whoever goes over to it has them made in the start after that.
static func _grade() -> String:
	return "saver" if Prefs.low else "full"

## The note, as far as it is about this build and this driver (a new Android brings another one, and that makes everything anew).
static func _note_of() -> Dictionary:
	var gl := RenderingServer.get_video_adapter_api_version()
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(NOTE)) if FileAccess.file_exists(NOTE) else null
	if d is Dictionary and int(d.get("n", -1)) == Stumble.build() and str(d.get("gl", "")) == gl and d.get("done") is Array:
		return {"n": Stumble.build(), "gl": gl, "done": d["done"], "tries": int(d.get("tries", 0))}
	return {"n": Stumble.build(), "gl": gl, "done": [], "tries": 0}

static func _write(d: Dictionary) -> void:
	var f := FileAccess.open(NOTE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(d))
		f.close()

## Hears when the player goes to another app or closes the game meanwhile: nothing is handed over then. (That it has not fallen if it ends there, Stumble
## notes by itself.)
class Ear extends Node:
	var away := false
	func _notification(what: int) -> void:
		if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
			away = true
		elif what == NOTIFICATION_APPLICATION_RESUMED:
			away = false

## The same as `up` for an app: every kind by itself, by day and by lamplight, each really through the graphics chip before the next one
## comes (as in FirstLight), and a picture of the loading screen in between. The land is not drawn meanwhile and the kampung stands still.
## `turning`: in the middle of the game, because the picture quality was changed (QualityTurn). Somebody waits for that who wanted to go on
## playing: so first what stands there, by day and by night, however long it takes (it would stop the picture now or at the next dusk), and of the
## rest, the light of near lamps first, what can be done in TURN. All the others are made in the next start, as ever; nothing is noted down for that.
static func once(main: Node, cam: Camera3D, terrain: Terrain, turning := false) -> void:
	var t0 := Time.get_ticks_msec()
	var tree := main.get_tree()
	var d := _note_of()
	if not turning:
		d["tries"] += 1
		_write(d)
	Stumble.step("warm")
	var ear := Ear.new()
	tree.root.add_child(ear)
	var kinds := {}
	if not turning:
		_eyes(kinds)   # (first of all: what stands on the land is drawn under the loading screen in any case, in its first picture, and this is not)
	_walk(main, kinds)
	if turning:   # (the trees beyond the land are laid out for some time after the kampung was opened: a click may come before them)
		_soon(kinds)
		var far := ShaderMaterial.new()
		far.shader = load("res://shaders/outland.gdshader")
		_note(far, false, false, kinds)
	var standing := kinds.size()   # so many of them are there from the first picture on
	if turning:
		_eyes(kinds)
	_soon(kinds)
	_later(kinds, terrain)
	if not turning:
		_all(kinds)
	made = 0
	var was: Node.ProcessMode = main.process_mode
	main.process_mode = Node.PROCESS_MODE_DISABLED
	var shines := turning and main.find_children("*", "OmniLight3D", true, false).any(func(l: OmniLight3D) -> bool: return l.is_visible_in_tree())   # (most lamplight is painted, and is no light to the engine)
	var land := FirstLight._sorted(main)
	for p: String in land:
		FirstLight._show(land[p], false)
	var hold := Node3D.new()
	hold.position = _before(cam)
	cam.add_child(hold)
	var grains: Array = []       # [what it is called, the grain, and another for the small pictures in the panels, or null, how much work it is]
	var seen := {}
	var twins: Array = []
	var meshes := _grain()
	for k: String in kinds:
		var e: Array = kinds[k]
		_kept[k] = e[0]
		var what := _called(e[0])
		var same := "%s %s" % [what, e[1]]   # (one that only casts no shadow where the other does is made already)
		grains.append([what, _node(e, meshes), null, 0.2 if seen.has(same) and not what in ["plain", "made here"] else HowLong.weight(what)])
		seen[same] = true
		if not turning and not e[1] and (what in ["plain", "made here", "blaze", "contact", "flag_cloth"] or what.begins_with("diorama")):
			grains[-1][2] = _node(e, meshes)
			twins.append(["", grains[-1][2], 1.0, Vector3.ZERO])
			grains[-1][2].visible = false
		grains[-1][1].visible = false
		hold.add_child(grains[-1][1])
	var lamp := _lamp()
	hold.add_child(lamp)
	var page := _page()
	main.add_child(page)
	var panel: SubViewport = null if twins.is_empty() else main.thumbs._viewport(Vector2i(8, 8), 1, twins.size(), twins)   # (there is no haze in those: other programs)
	var eye := FirstLight._eye(main.get_viewport())
	var env: Environment = main.sky.env
	var bloom := env.glow_enabled
	var lights: Array = [[false, bloom], [true, bloom]]   # a lamp?, bloom?
	if Prefs.low and not bloom and not Stumble.off.has("bloom"):   # (Saver blooms by night only, and with it every program is another one)
		lights = [[false, false], [false, true], [true, true]]
	var must := 0
	if turning:
		var now := lights.filter(func(l: Array) -> bool: return not l[0])   # (in Saver twice, without bloom and with it: that comes with the next dusk, and would stop the picture then)
		if shines:
			now.append([true, bloom])
		var other := lights.filter(func(l: Array) -> bool: return not l in now)
		var first := grains.slice(0, standing)
		must = first.size()
		grains = first.map(func(g: Array) -> Array: return g.slice(0, 3) + [g[3] * now.size() / (other.size() + now.size()), now]) \
			+ first.map(func(g: Array) -> Array: return g.slice(0, 3) + [g[3] * other.size() / (other.size() + now.size()), other]) + grains.slice(standing)
	await Loading.preparing(0.0)
	await tree.process_frame   # (now everything stands where it belongs)
	var empty := 1000000
	for i in 2:   # (the first one has the buffers to make)
		var t := Time.get_ticks_msec()
		FirstLight._through(eye, "nothing")
		empty = mini(empty, Time.get_ticks_msec() - t)
	var k := 0
	var n := 1
	var slow := 0
	var slow_at := ""
	var limit := TURN if turning else (3600000 if "--warm" in OS.get_cmdline_user_args() else LONGEST)
	var work := 0.0
	var there := 0.0
	for i in grains.size():
		work += grains[i][3]
		if i < standing and not Stumble.on:   # (on a phone the land has been drawn already: FirstLight)
			there = work
	if turning:   # (what must be made is the work; the rest fits into the time or is left)
		work = 0.0
		for g: Array in grains.slice(0, must):
			work += g[3]
	var wait := HowLong.new(work, 600.0 if turning else limit / 1000.0, 0.0 if turning else there)
	told.clear()
	while k < grains.size() and (k < must or Time.get_ticks_msec() - t0 < limit):
		if ear.away:
			await tree.process_frame
			continue
		var some := grains.slice(k, k + n)
		var here: Array = some[0][4] if some[0].size() > 4 else lights
		some = some.filter(func(g: Array) -> bool: return (g[4] if g.size() > 4 else lights) == here)   # (they stand in groups)
		Stumble.step("warm " + " ".join(PackedStringArray(some.map(func(g: Array) -> String: return g[0]))))
		for g: Array in some:
			Stumble.fall("warm " + g[0])   # (tests)
		var longest := 0
		for l: Array in here:
			for g: Array in some:
				g[1].visible = true
				if g[2] != null:
					g[2].visible = not l[0]
			lamp.visible = l[0]
			env.glow_enabled = l[1]
			var t := Time.get_ticks_msec()
			FirstLight._through(eye, some[0][0])
			t = Time.get_ticks_msec() - t
			longest = maxi(longest, t)
			if t > slow:
				slow = t
				slow_at = some[0][0]
			for g: Array in some:
				g[1].visible = false
				if g[2] != null:
					g[2].visible = false
			wait.look((Time.get_ticks_msec() - t0) / 1000.0)
			if told.is_empty() or told[-1][1] != wait.said():
				told.append([Time.get_ticks_msec() - t0, wait.said()])
			await Loading.preparing(wait.share(), wait.said())
		work = 0.0
		for g: Array in some:
			work += g[3]
		wait.did(work, (Time.get_ticks_msec() - t0) / 1000.0)
		k += some.size()
		made += some.size()
		n = mini(n + 1, AT_ONCE) if longest - empty < QUICK else maxi(1, n / 2)
	var worked := Time.get_ticks_msec() - t0
	env.glow_enabled = bloom
	if k < standing and not turning and not Stumble.on and not ear.away:   # the time was up before all of it was made that is drawn next: in one picture that stands still for long
		work = maxf(0.0, there - wait.done) / FirstLight.PIECES.size()
		for p: String in FirstLight.PIECES:
			FirstLight._show(land[p], true)
			FirstLight._through(eye, p)
			FirstLight._show(land[p], false)
			wait.did(work, (Time.get_ticks_msec() - t0) / 1000.0)
			await Loading.preparing(wait.share(), wait.said())
	RenderingServer.free_rid(eye[1])
	RenderingServer.free_rid(eye[2])
	RenderingServer.free_rid(eye[0])
	hold.queue_free()
	page.queue_free()
	if panel != null:
		panel.queue_free()
	for p: String in land:
		FirstLight._show(land[p], true)
	main.process_mode = was
	await Loading.preparing(1.0, 0)
	ear.free()
	if turning:
		Stumble.step("light")
		Stumble.whole()
	else:
		d["tries"] = 0
		d["done"].append(_grade())
		_write(d)
		Stumble.step("light")
	ms = Time.get_ticks_msec() - t0
	var first := told.filter(func(e: Array) -> bool: return e[1] > 0)
	Diag.note("prepared %d of %d kinds (%s) in %d ms and the land in %d, the longest %d ms at %s, with nothing in it %d ms%s" % [made, kinds.size(), _grade(), worked, ms - worked, slow, slow_at, empty,
		"; after %.1f s it said %d s more" % [first[0][0] / 1000.0, first[0][1]] if not first.is_empty() else ""])

## Where a grain is seen: the usual camera stands 90 from what it looks at, and sees only what is about there; somebody's own eyes see no
## farther than 50 (EyeWalk).
static func _before(cam: Camera3D) -> Vector3:
	return Vector3(0, 0, -88.0 if cam.projection == Camera3D.PROJECTION_ORTHOGONAL else -4.0)

static func _called(m: Material) -> String:
	if m is ShaderMaterial:
		var id := (m as ShaderMaterial).shader.resource_path.get_file().get_basename()
		return id if id != "" else "made here"
	return "plain"

## One small square, alone and as one of many.
static func _grain() -> Array:
	var grain := QuadMesh.new()
	grain.size = Vector2.ONE * 0.0005
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = grain
	many.instance_count = 1
	many.set_instance_transform(0, Transform3D.IDENTITY)
	return [grain, many]

static func _node(e: Array, meshes: Array) -> GeometryInstance3D:
	var n: GeometryInstance3D
	if e[1]:
		n = MultiMeshInstance3D.new()
		(n as MultiMeshInstance3D).multimesh = meshes[1]
	else:
		n = MeshInstance3D.new()
		(n as MeshInstance3D).mesh = meshes[0]
	n.material_override = e[0]
	n.custom_aabb = AABB(Vector3.ONE * -0.2, Vector3.ONE * 0.4)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if e[2] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n

## So faint that nobody could see it: that it is there is what counts.
static func _lamp() -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.light_energy = 0.0001
	lamp.omni_range = 1.0
	lamp.visible = false
	return lamp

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

## What the world is drawn with out of somebody's own eyes, and in no other view (EyeWalk): houses and people one by one, goods and trees
## many at once. (Its sky hangs on the camera from the beginning: _walk.)
static func _eyes(kinds: Dictionary) -> void:
	for many: bool in [false, true]:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/diorama_both.gdshader")
		_note(m, many, true, kinds)

## For an app, whose time for this is limited: what takes longest of all and is wanted in the first minute comes first.
static func _soon(kinds: Dictionary) -> void:
	for id: String in ["diorama_see", "diorama_leaf_see", "crown_see"]:   # many at once, with their shadows
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/%s.gdshader" % id)
		_note(m, true, true, kinds)
	if not Prefs.low:
		var w := ShaderMaterial.new()
		w.shader = StillWater.clear_shader()
		_note(w, false, false, kinds)

static func _later(kinds: Dictionary, terrain: Terrain) -> void:
	for id: String in SHADERS:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/%s.gdshader" % id)
		_note(m, SHADERS[id], id in ["diorama_see", "diorama_leaf_see", "crown_see"], kinds)
	for how: int in [Outline.THROUGH, Outline.BEFORE, Outline.BEHIND]:   # whatever is chosen has a line round it, a person and a wood alike
		var m := ShaderMaterial.new()
		m.shader = Outline._shader(how, false)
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
	_note(_plain(A, NO, false, false, false), false, false, kinds)

## For an app, which does it only once: every shader there is, whatever the season, the ones that are written in scripts, and the plain
## ones of this and that. A new shader is taken up by itself.
static func _all(kinds: Dictionary) -> void:
	for code: Shader in [Outline._shader(Outline.THROUGH, true), Outline._shader(Outline.BEFORE, true), Hazard._shader(Hazard.SHEET)]:
		var m := ShaderMaterial.new()
		m.shader = code
		_note(m, false, false, kinds)
	const A := BaseMaterial3D.TRANSPARENCY_ALPHA
	const SOLID := BaseMaterial3D.TRANSPARENCY_DISABLED
	const NO := BaseMaterial3D.BILLBOARD_DISABLED
	const FACE := BaseMaterial3D.BILLBOARD_ENABLED
	const TURNED := BaseMaterial3D.BILLBOARD_PARTICLES
	var tex := GradientTexture2D.new()
	for e: Array in [[_plain(A, NO, false, true, true), false],                # the wake of a boat
			[_plain(A, NO, false, false, false), false],                       # a reef, a patch on the map
			[_plain(SOLID, NO, false, true, true), false],                     # the line of a kite
			[_plain(SOLID, NO, false, false, false), false],                   # a swarm of lights (Nights)
			[_plain(SOLID, NO, false, true, false), false],                    # what shines in the small pictures of the panels
			[_plain(A, FACE, true, false, false, tex), false],                 # the light round a flame, the glint of something found
			[_plain(SOLID, TURNED, true, false, true), true]]:                 # stars that fly up
		_note(e[0], e[1], false, kinds)
	for glow: bool in [false, true]:
		var p := Hazard.puffs(1, 1.0, Vector3.ONE, 0.1, [0.1, 0.1], [Color.WHITE, Color.WHITE, Color.WHITE], glow)   # a roof that burns
		_note(p.mesh.surface_get_material(0), true, false, kinds)
		p.free()
	var ids := Array(Stumble.shaders()).filter(func(id: String) -> bool: return not id in RARE)
	for id: String in ids + RARE:
		var sh: Shader = load(Stumble.DIR + id + ".gdshader")
		if sh == null or sh.get_mode() != Shader.MODE_SPATIAL:
			continue
		var m := ShaderMaterial.new()
		m.shader = sh
		var casts := id.begins_with("diorama") or id.begins_with("crown") or id in ["flag_cloth", "fx_wing"]
		for many: bool in [false, true]:
			if not (id in (ALONE if many else MANY)):
				_note(m, many, casts, kinds)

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
