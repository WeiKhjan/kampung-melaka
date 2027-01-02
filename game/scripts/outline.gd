class_name Outline
extends Node
## What is chosen has a line round itself: the building whose panel is open, or the villager whose card is up or whom the
## camera follows. Not round its plot: round the thing as it is seen, roof, posts, flag and swinging doors, or the
## villager with hat and load, wherever they go. A short glow when chosen, then a calm thin line.
##
## No model is made for it. The meshes that are there already get one more material laid over them (material_overlay),
## a chain of passes made from shaders/chosen_line.gdshaderinc. (What casts a shadow would draw all those passes into the
## shadow map too, twice the work: at a building such a mesh gets a twin instead, a child that shares the mesh, casts
## nothing and wears only the line.) The shape is noted in the stencil, then drawn a few
## times moved aside by some pixels wherever the shape is not. So the line moves, hides, swings and dies with the thing
## itself, and is as wide at every distance. When nothing is chosen no node wears it and nothing is drawn.
##
## Whoever the player walks as is the player just then and needs no pointing out. But what stands before them has a line on it where
## they are: a crown that has not stepped aside yet, the people of a feast, a banner, a stall. Only where they are covered is
## anything of it seen (the depth test the other way round), and it is worn only while something may be in the way (barred).
##
## The frame on the ground belongs to placing and moving alone (UI's ghost), and there nothing is chosen.

const FIRST := 8             # render priority of the shape; the lines follow. (Terrain's picked trees: 4 to 7)
const WIDE := 1.5            # the dark rim reaches this much further than the gold: it is what shows on bright sand
const GLOW := 0.7            # seconds of glow when something is chosen
const LOOK := 0.25           # seconds between two looks at what belongs to it (a yard piece, a new door)
const GOLD := Color(1.0, 0.84, 0.36)   # the interface's gold, lighter: the picture's own grading takes it down to that again
const RIM := Color(0.2, 0.1, 0.03, 0.72)
const WALKED := 0.85        # ...and of the one who is walked
const WAY := 14.0            # tiles toward the eye in which something may stand before whoever is walked
const BAR := 0.9             # seconds the line is kept after the last of it
const VEILED := 0.32         # how much of the line shows through what stands before it

var ui: UI
var walk: Walk
var g: Game
var on: Array[GeometryInstance3D] = []   # what wears the line just now
var _twins := {}             # what casts a shadow -> its twin
var _for: Object             # the building or villager it is for
var _root: Node3D            # their node when we last looked (a building raised a level gets a new one)
var _kids := 0
var _look_t := 0.0
var _age := 0.0
var _style := ""
var _cut := Vector2i.ZERO
var _bar_t := 0.0            # the line for whoever is walked is worn so long yet...
var _bar_look := 0.0         # ...and it is looked again in so long

static var _chains := {}     # style -> [the chain for all that is modelled, the same for the cloth of a flag]

func setup(u: UI, w: Walk) -> void:
	ui = u
	walk = w
	g = u.g

## What is chosen at this moment: a Game.Bld, an Agents.Unit or null.
func chosen() -> Object:
	if ui.title != null or ui.hidden or walk.shy or not ui.placing.is_empty() or is_instance_valid(ui.rig.front_row):
		return null   # (sitting back, a photograph: nothing is laid over the picture)
	if is_instance_valid(ui.rig.front_row):
		return null   # (in the front row of the Small Stage: the stage fills the picture)
	if ui.sheet_kind == "info" and ui.sel != null:
		return ui.sel if g.stands(ui.sel) else null
	# whoever is walked is the player just then, and needs no pointing out
	if (walk.mode == "card" or walk.mode == "follow") and walk.who != null and not walk.who.gone:
		return walk.who
	if walk.mode == "walk" and not Eyes.on and not walk.out() and _bar_t > 0.0 and walk.who != null and not walk.who.gone:
		return walk.who
	return null

## May something stand before whoever is walked just now? Asked of the boxes of all that is drawn; the graphics chip then knows exactly.
func barred() -> bool:
	var u := walk.who
	if u == null or u.gone or not is_instance_valid(u.node) or not u.node.visible:
		return false
	var t := g.terrain
	for mm: MultiMesh in t._woods:   # a kind of plant of which one stands there (SeeThrough)
		if t._woods[mm][2]:
			return true
	var d := ui.rig.dir()
	var side := Vector3(-d.z, 0, d.x).normalized() * 0.16
	var at := u.node.global_position
	var space := ui.rig.get_world_3d().scenario
	for q: Vector3 in [Vector3(0, 0.45, 0) + side, Vector3(0, 0.45, 0) - side, Vector3(0, 0.15, 0)]:
		for id: int in RenderingServer.instances_cull_ray(at + q + d * 0.25, at + q + d * WAY, space):
			var n := instance_from_id(id) as GeometryInstance3D
			if n == null or n is MultiMeshInstance3D or n.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY or u.node.is_ancestor_of(n):
				continue
			var size := n.get_aabb().size
			if size.y > 0.12 and maxf(size.x, size.z) < 12.0:   # (not the land, nor a shadow on it)
				return true
	return false

func _process(dt: float) -> void:
	g.terrain.show_pegs(ui.title == null and not ui.hidden and not walk.shy and not walk.mode in ["walk", "follow"] and not is_instance_valid(ui.rig.front_row))
	if walk.mode == "walk" and not Eyes.on:
		var dt_ := minf(dt / Engine.time_scale, 0.1) if Engine.time_scale > 0.0 else 0.016
		_bar_t -= dt_
		_bar_look -= dt_
		if _bar_look <= 0.0:
			_bar_look = LOOK
			if barred():
				_bar_t = BAR
	else:
		_bar_t = 0.0
		_bar_look = 0.0
	var c := chosen()
	if c == null:
		if _for != null:
			clear()
		return
	var real := minf(dt / Engine.time_scale, 0.1) if Engine.time_scale > 0.0 else 0.016
	if c != _for:
		clear()
		_for = c
		_age = 0.0 if walk.mode != "walk" or not c is Agents.Unit else GLOW + 1.0   # (no glow for whoever is walked)
	var root := _node_of(c)
	var wear: SeeThrough.Wear = walk.through.worn.get(c) if c is Game.Bld and walk.through != null else null
	var cut := wear.cut if wear != null else Vector2i.ZERO
	_look_t -= real
	if root != _root or cut != _cut or _look_t <= 0.0 or (root != null and root.get_child_count() != _kids):
		_look_t = LOOK
		_root = root
		_kids = root.get_child_count() if root != null else 0
		_wear(wear)
	if _age <= GLOW:
		_age += real
		_shine(1.0 - minf(_age / GLOW, 1.0))

## Takes the line off everything.
func clear() -> void:
	_trim(Vector2i.ZERO)
	for n in on:
		if is_instance_valid(n):
			_lay(n, null)
	on.clear()
	_twins.clear()
	_for = null
	_root = null
	_kids = 0
	_look_t = 0.0

func _node_of(c: Object) -> Node3D:
	var n: Node3D = null
	if c is Agents.Unit:
		n = (c as Agents.Unit).node
	else:
		var b := c as Game.Bld
		n = b.node
		if g.works.is_site(b):   # not built yet: what stands there so far
			n = g.works.job_of(b).prop
	return n if n != null and is_instance_valid(n) and not n.is_queued_for_deletion() else null

## How much is drawn for the line: Saver, a building on a phone (the app or its browser), all else. A villager is small
## and soon behind something, so theirs is drawn in full there too.
static func look(c: Object, walked := false) -> String:
	if c is Agents.Unit and walked:
		return "walked" if not Prefs.low else "walked_plain"
	if Prefs.low:
		return "plain"
	var phone := OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")
	return "light" if phone and c is Game.Bld else "full"

## Lays the line over all that belongs to the thing, and takes it off what no longer does.
func _wear(wear: SeeThrough.Wear = null) -> void:
	var was := on
	on = []
	var cloth: Array[GeometryInstance3D] = []
	if _root != null:
		_gather(_root, cloth)
	if wear != null:   # things hung on the roof, such as the tavern sign
		for n in wear.kids:
			var part: int = wear.kids[n][0]
			if part > 0 and wear.gone[part] > 0.5 and is_instance_valid(n):
				on.erase(n)
	var style := look(_for, walk.mode == "walk")
	if style != _style:
		_trim(Vector2i.ZERO)
		_style = style
		_shine(maxf(0.0, 1.0 - _age / GLOW))
	_trim(wear.cut if wear != null else Vector2i.ZERO)
	var mats := _chain(style)
	for n in on:
		var m: Material = mats[1] if cloth.has(n) else mats[0]
		_lay(n, m)
	for n in was:
		if is_instance_valid(n) and not on.has(n):
			_lay(n, null)

## A roof that has stepped aside must leave no line hanging in the air. The stencil and
## every pass round it follow the same part numbers as the building (SeeParts).
func _trim(cut: Vector2i) -> void:
	if _cut == cut:
		return
	_cut = cut
	var m: ShaderMaterial = _chain(_style)[0]
	while m != null:
		m.set_shader_parameter("cut_parts", cut)
		m = m.next_pass as ShaderMaterial

## The line's material on one mesh (null: none), on itself or on its twin.
func _lay(n: GeometryInstance3D, m: Material) -> void:
	var twin: GeometryInstance3D = _twins.get(n)
	if m == null:
		n.material_overlay = null
		if twin != null and is_instance_valid(twin):
			n.remove_child(twin)
			twin.queue_free()
		_twins.erase(n)
		return
	if _for is Agents.Unit or n.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
		if n.material_overlay != m:
			n.material_overlay = m
		return
	if twin == null:
		if n is MultiMeshInstance3D:
			twin = MultiMeshInstance3D.new()
		else:
			twin = MeshInstance3D.new()
		twin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_twins[n] = twin
		n.add_child(twin)
	if n is MultiMeshInstance3D:
		(twin as MultiMeshInstance3D).multimesh = (n as MultiMeshInstance3D).multimesh
	elif (twin as MeshInstance3D).mesh != (n as MeshInstance3D).mesh:
		(twin as MeshInstance3D).mesh = (n as MeshInstance3D).mesh
	twin.material_override = m

## The line's material as this mesh wears it, or null.
func worn(n: GeometryInstance3D) -> Material:
	var twin: GeometryInstance3D = _twins.get(n)
	return twin.material_override if twin != null else n.material_overlay

func _gather(n: Node, cloth: Array[GeometryInstance3D]) -> void:
	if n is GeometryInstance3D:
		var mesh: Mesh = null
		if n is MeshInstance3D:
			mesh = (n as MeshInstance3D).mesh
		elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null:
			mesh = (n as MultiMeshInstance3D).multimesh.mesh
		# only what is modelled: no shade on the ground, light, smoke, flames or stand-in that casts a shadow
		if mesh != null and mesh.get_surface_count() > 0 and (n as GeometryInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			var m: Material = (n as GeometryInstance3D).material_override
			var sm := (m if m != null else mesh.surface_get_material(0)) as ShaderMaterial
			var path := sm.shader.resource_path.get_file() if sm != null and sm.shader != null else ""
			if path.begins_with("diorama") or path == "flag_cloth.gdshader":
				on.append(n)
				if path == "flag_cloth.gdshader":
					cloth.append(n)
	for c in n.get_children():
		_gather(c, cloth)

# ---------- the line itself ----------

enum { BEFORE, THROUGH, BEHIND }   # hidden by what stands nearer; seen through everything; seen only where something stands nearer

## The passes of a style: [which of the three, how far aside, how many sides, what colour].
static func _passes(style: String) -> Array:
	var gold := untone(GOLD)
	var rim := untone(RIM)
	if style == "plain":   # Saver: the gold alone, over everything
		return [[THROUGH, 1.0, 4, gold]]
	if style == "walked_plain":
		return [[BEHIND, 1.1, 4, Color(gold, WALKED)]]
	if style == "walked":
		return [[BEHIND, 1.0, 4, Color(gold, WALKED)], [BEHIND, WIDE, 4, rim]]
	if style == "light":   # a phone: gold and rim, a third fewer drawings, and nothing through what stands before it
		return [[BEFORE, 1.0, 4, gold], [BEFORE, WIDE, 4, rim]]
	return [[BEFORE, 1.0, 6, gold], [BEFORE, WIDE, 4, rim], [THROUGH, 0.9, 4, Color(gold, VEILED)]]

static func _chain(style: String) -> Array:
	if _chains.has(style):
		return _chains[style]
	var out: Array = []
	for cloth in 2:
		var first := _material(THROUGH, cloth == 1, FIRST, Color(untone(GOLD), 0.0), Vector2.ZERO)
		var last := first
		var order := FIRST
		for p: Array in _passes(style):
			order += 1
			for k: int in p[2]:
				var m := _material(p[0], cloth == 1, order, p[3], Vector2.from_angle((k + 0.5) * TAU / p[2]) * float(p[1]))
				last.next_pass = m
				last = m
		out.append(first)
	_chains[style] = out
	return out

static func _material(how: int, cloth: bool, order: int, tint: Color, aside: Vector2) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader(how, cloth)
	m.render_priority = order
	m.set_shader_parameter("tint", Vector4(tint.r, tint.g, tint.b, tint.a))
	m.set_shader_parameter("aside", aside)
	m.set_meta("aside", aside)
	return m

static var _shaders := {}
static func _shader(how: int, cloth: bool) -> Shader:
	var key := how + 3 * int(cloth)
	if not _shaders.has(key):
		var sh := Shader.new()
		sh.code = "shader_type spatial;\nrender_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled%s;\n%s%s#include \"res://shaders/chosen_line.gdshaderinc\"\n" % [
			["", ", depth_test_disabled", ", depth_test_inverted"][how], "" if how == THROUGH else "#define NEAR\n", "#define CLOTH\n" if cloth else ""]
		_shaders[key] = sh
	return _shaders[key]

## Just chosen (1) to calm (0): the thing is washed with a little gold and its line is broader.
func _shine(q: float) -> void:
	var gold := untone(GOLD)
	var e := q * q
	for first: ShaderMaterial in _chain(_style if _style != "" else "full"):
		first.set_shader_parameter("tint", Vector4(gold.r, gold.g, gold.b, 0.4 * e))
		var m := first.next_pass as ShaderMaterial
		while m != null:
			m.set_shader_parameter("aside", (m.get_meta("aside") as Vector2) * (1.0 + 0.9 * e))
			m = m.next_pass as ShaderMaterial

## What a colour of the interface has to be so that the game's tone curve (filmic, white 3) puts out just that colour
## (the same sum as in flag_cloth.gdshader).
static func untone(c: Color) -> Color:
	var l := c.srgb_to_linear()
	return Color(_untone(l.r), _untone(l.g), _untone(l.b), c.a)

static func _untone(y: float) -> float:
	const A := 0.88
	const B := 0.6
	const C := 0.1
	const D_ := 0.2
	const E := 0.01
	const F := 0.3
	const W := 3.0
	const WT := (W * (A * W + C * B) + D_ * E) / (W * (A * W + B) + D_ * F) - E / F
	var t := minf(y, 1.0) * WT + E / F
	var qa := A * (1.0 - t)
	var qb := C * B - t * B
	var qc := D_ * E - t * D_ * F
	return (-qb + sqrt(maxf(qb * qb - 4.0 * qa * qc, 0.0))) / (2.0 * qa)
