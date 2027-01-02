class_name ReviewEyes
extends RefCounted
## Walking with the world seen out of the walker's own eyes (Eyes), looked at on the screen. (Command line only.)
##
## Film:   --eyes=<name>|<x>|<z>|<yaw>|<pitch>|<hour>|<rain>[|<what>][;<the next> ...] with --shot=out.png: out_<name>.png ... `x` may
##         be a building's id (`z` is then how far before its door, by the direction looked in). `yaw` in degrees: 0 to the south, 90
##         to the east. `what`: child, old, sit, talk, usual (the usual view from there), or nothing.

static var _bad := 0

static func _wait(m: Node, secs: float) -> void:
	await ReviewWet._wait(m, secs)

static func _one(m: Node, age := 1) -> Agents.Unit:
	for l: Array in [m.game.agents.folk, m.game.agents.kin]:
		for u: Agents.Unit in l:
			if u.node.visible and u.age == age and m.walk.can_walk(u):
				return u
	return null

## Takes one of them for a walk, in the eyes at once.
static func begin(m: Node, u: Agents.Unit, inside := true) -> void:
	if m.walk.mode != "":
		m.walk.close()
	m.walk.open(u)
	Prefs.eyes = false
	m.walk.walk()
	m.walk.eyes._switch(false)
	m.walk._cross = false
	m.walk._glide = false
	m.rig.zoom = Walk.CLOSE
	if inside:
		Prefs.eyes = true
		m.walk.eyes._rest = 9.0

static func put(m: Node, p: Vector2, yaw: float, pitch := -4.0) -> void:
	var w: Walk = m.walk
	w.who.pos = p
	w.who.lift = maxf(0.0, w.stand(p, 0.5))
	w.who.node.rotation.y = deg_to_rad(yaw)
	w.who.vel = 0.0
	m.rig.target = Vector3(p.x, 0, p.y)
	if Eyes.on:
		w.eyes._pos = Vector3(p.x + 90.0, 0, p.y)   # (carried there: at once)
	look(m, yaw, pitch)

static func look(m: Node, yaw: float, pitch: float) -> void:
	var e: EyeWalk = m.walk.eyes
	e._to_spin = EyeWalk._spin_of(Vector2.from_angle(PI * 0.5 - deg_to_rad(yaw)))
	e._to_pitch = deg_to_rad(pitch)
	e._free = 0.0
	if Eyes.on:
		CamRig.spin = e._to_spin
		e.pitch = e._to_pitch

static func film(m: Node, specs: String) -> void:
	var g: Game = m.game
	m.moments.on = false
	m.ui.close_sheet()
	g.peace = true
	m.ui.visible = m.arg("noui") == ""
	m.walk.visible = m.arg("noui") == ""
	if g.terrain.outland != null:
		g.terrain.outland.finish()
	Prefs.told_eyes = true
	if m.arg("weigh") != "":
		weigh(m)
	if specs == "cost":
		await cost(m)
		return
	for spec: String in specs.split(";"):
		var q := spec.split("|")
		var what := q[7] if q.size() > 7 else ""
		if what == "sultan" and g.court.sultan == null:
			ReviewSultan._day(g, true, float(q[5]))
			await _wait(m, 1.0)
		var u: Agents.Unit = g.court.sultan if what == "sultan" else _one(m, 0 if what == "child" else (2 if what == "old" else 1))
		if u == null:
			print("EYES nobody for ", spec)
			continue
		if m.walk.who != u or m.walk.mode != "walk" or Prefs.eyes == (what == "usual"):
			begin(m, u, what != "usual")
		ReviewWet.hold(g, float(q[5]), float(q[6]), 0.0)
		var p := Vector2.ZERO
		if q[1].is_valid_float():
			p = Vector2(float(q[1]), float(q[2]))
		elif q[1] == "deck":   # on the first bridge, so far from its western end
			var e: Array = g.terrain._decks[0]
			p = Vector2(float(e[0]) + float(q[2]), float(e[2]))
		else:
			var b := g.find(q[1])
			if b == null:
				print("EYES no ", q[1])
				continue
			p = g.door(b) - Vector2.from_angle(PI * 0.5 - deg_to_rad(float(q[3]))) * float(q[2])
		put(m, p, float(q[3]), float(q[4]))
		await _wait(m, 1.2)
		put(m, p, float(q[3]), float(q[4]))
		if what == "sultan":   # people of all five communities on both sides of his way, and he comes
			var taken: Array = []
			for k in 8:
				ReviewSultan._bring(g, D.COMM[k % 5], 1, p + Vector2(sin(deg_to_rad(float(q[3]))), cos(deg_to_rad(float(q[3])))) * (1.5 + k * 0.45) + Vector2(cos(deg_to_rad(float(q[3]))), -sin(deg_to_rad(float(q[3])))) * (0.75 if k % 2 == 0 else -0.75), taken, true)
			m.walk.auto = Vector2(0, -0.6)
			await _wait(m, 1.4)
			m.walk.auto = Vector2.ZERO
		if Prefs.low != (what == "saver"):
			Prefs.low = what == "saver"
			m.apply_quality()
			await _wait(m, 1.0)
		if what == "boat":   # under sail on the sea
			var bt: Boating = m.walk.boat
			bt.lay()
			u.pos = bt.bank(bt.pos)
			bt.board()
			bt._hop = 0.0
			bt.pos = bt._fit(p, 0.4)
			bt.sail = true
			bt.up = 1.0
			bt.yaw = deg_to_rad(float(q[3]))
			await _wait(m, 2.0)
		match what:
			"sit":
				m.walk._do("sit")
			"talk":
				m.walk._do("greet")
		await _wait(m, float(m.arg("settle", "1.2")))
		if what != "talk":
			look(m, float(q[3]), float(q[4]))
		for k in 2:
			await m.get_tree().process_frame
			RenderingServer.force_draw(true, 0.03)
		var img: Image = m.get_viewport().get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		img.save_png(m.arg("shot").replace(".png", "_%s.png" % q[0]))
		var rs := RenderingServer
		print("EYES %s at %s on=%s eye %.2f calls %d tris %d" % [q[0], m.walk.who.pos, Eyes.on, Eyes.at.y - m.walk.who.node.position.y, rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])

static func _tris(me: Mesh) -> int:
	var n := 0
	if me != null:
		for k in me.get_surface_count():
			var len_ := (me as ArrayMesh).surface_get_array_index_len(k)
			n += (len_ if len_ > 0 else (me as ArrayMesh).surface_get_array_len(k)) / 3
	return n

## What the plants weigh: of every kind how many stand there, and the triangles of its near, its usual and its far form.
static func weigh(m: Node) -> void:
	var t: Terrain = m.game.terrain
	for mm: MultiMesh in t._woods:
		var e: Array = t._woods[mm]
		print("WEIGH %-10s %5d  near %6d  usual %6d  far %6d" % [t._names[mm], mm.visible_instance_count, _tris(e[3]), _tris(e[0]), _tris(e[1])])
	if t.turf != null and t.turf.mi != null:
		print("WEIGH turf %d x %d" % [t.turf.mi.multimesh.visible_instance_count, _tris(t.turf.mi.multimesh.mesh)])

# ---------- --check=eyes ----------
## In and out by the button, V and the Back button of a phone; one looks where one walks, a finger turns the head and the stick walks where
## one looks; no wall, leaf or person in the lens; for a deed the usual view is there and the eyes come back; talking stays; a tapped notice
## has the usual view; nothing is changed by it afterwards, no die is thrown, and the choice is kept.

static func _ok(what: String, good: bool, more := "") -> void:
	print("EYES %s: %s%s" % [what, "yes" if good else "NO", (", " + more) if more != "" else ""])
	if not good:
		_bad += 1
		print("bad: %s %s" % [what, more])

static func _secs(m: Node, s: float) -> void:
	var end := Luck.ms() + int(s * 1000.0)
	while Luck.ms() < end:
		await m.get_tree().process_frame

static func _button(m: Node, icon := "view") -> Button:
	for k in m.walk.acts.get_child_count():
		var b := m.walk.acts.get_child(k) as Button
		if b != null and b.visible and b.text in [L.t("act_eyes"), L.t("act_eyes_out")]:
			return b
	for b: Button in m.walk.acts.find_children("*", "Button", true, false):
		for l: Label in b.find_children("*", "Label", true, false):
			if l.text in [L.t("act_eyes"), L.t("act_eyes_out")]:
				return b
	return null

static func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = code
		ev.pressed = down
		Input.parse_input_event(ev)

## Everything about the picture that looking out of somebody's eyes touches.
static func _state(m: Node) -> Dictionary:
	var g: Game = m.game
	var sky: DaySky = g.sky
	var cam: Camera3D = m.rig.cam
	g.terrain._cull_plants()   # (done before a picture is drawn, and here none is)
	var d := {"where": cam.global_transform, "size": cam.size, "flat": cam.projection, "near": cam.near, "far": cam.far, "sees": cam.cull_mask, "spin": CamRig.spin, "zoom": m.rig.zoom,
		"target": m.rig.target, "tight": m.rig.tight, "backdrop": sky.backdrop.visible, "dome": sky.through.dome.visible,
		"shade": sky.sun.directional_shadow_max_distance, "shade edge": sky.sun.directional_shadow_fade_start, "sun": sky.sun.light_energy,
		"solid": MB.mat_solid.shader.resource_path, "fire": MB.mat_fire.shader.resource_path, "cold": MB.mat_cold.shader.resource_path, "lod": m.get_viewport().mesh_lod_threshold,
		"path": sky.sun_path}
	for p: String in ["background_color", "fog_light_color", "fog_light_energy", "fog_density", "fog_depth_begin", "fog_depth_end", "fog_depth_curve", "fog_height_density", "fog_sun_scatter", "ambient_light_energy", "ambient_light_color"]:
		d["air " + p] = sky.env.get(p)
	for p: String in ["gold", "cloud", "blur", "sharpen", "to_sun"]:
		d["finish " + p] = sky.post_mat.get_shader_parameter(p)
	var n := 0
	var shown := 0
	for mm: MultiMesh in g.terrain._woods:
		shown += mm.visible_instance_count
		for b: Variant in [g.terrain._plants._batches[mm].near, g.terrain._plants._batches[mm].far]:
			n += (b.mm as MultiMesh).visible_instance_count if b != null else 0
	d["plants"] = shown
	d["plants in other clothes"] = n
	d["turf"] = g.terrain.turf.mi.multimesh.visible_instance_count if g.terrain.turf.mi != null else 0
	var own := []
	for v: VisualInstance3D in m.walk.who.node.find_children("*", "VisualInstance3D", true, false):
		own.append([v.layers, v.cast_shadow if v is GeometryInstance3D else 0])
	d["own figure"] = own
	return d

## Plants that are drawn twice, or not at all although their cell is, or in a place that does not exist.
static func _plants_odd(m: Node) -> String:
	var plants: RefCounted = m.game.terrain._plants
	var twice := 0
	var none := 0
	var astray := 0
	for cell: RefCounted in plants._cells.values():
		for b: RefCounted in cell.groups:
			var worn: RefCounted = b.form(cell.how)
			for i: int in cell.groups[b]:
				var there: bool = (b.transforms[i] as Transform3D).basis.x != Vector3.ZERO
				for f: RefCounted in [b, b.near, b.far]:
					if f == null:
						continue
					if f.slot[i] >= 0 and f != worn:
						twice += 1
					elif f.slot[i] < 0 and f == worn and there:
						none += 1
					if f.slot[i] >= f.count or f.count < 0 or f.count != f.mm.visible_instance_count:
						astray += 1
	return "" if twice + none + astray == 0 else "%d drawn twice, %d missing, %d astray" % [twice, none, astray]

static func _differ(a: Dictionary, b: Dictionary) -> String:
	var out := PackedStringArray()
	for k: String in a:
		var same := false
		if a[k] is Transform3D:
			same = (a[k] as Transform3D).origin.distance_to(b[k].origin) < 0.02 and (a[k] as Transform3D).basis.is_equal_approx(b[k].basis)
		elif k == "plants":   # (somebody may have felled a tree meanwhile)
			same = absi(a[k] - b[k]) < 12
		elif a[k] is float:
			same = absf(a[k] - b[k]) < 0.002 * maxf(1.0, absf(a[k]))
		elif a[k] is Vector3:
			same = (a[k] as Vector3).distance_to(b[k]) < 0.01
		elif a[k] is Vector4:
			same = (a[k] as Vector4).distance_to(b[k]) < 0.001
		elif a[k] is Color:
			same = (a[k] as Color).is_equal_approx(b[k])
		else:
			same = a[k] == b[k]
		if not same:
			out.append("%s %s -> %s" % [k, a[k], b[k]])
	return "; ".join(out).left(400)

static var _walls := {}

## How near a wall, a post or a board comes to the lens: rays of this length all over the picture that hit something of a building.
static func _in_lens(m: Node, far: float) -> String:
	var g: Game = m.game
	var seen := {}
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var b: Game.Bld = g.occ.get(Vector2i(floori(Eyes.at.x) + dx, floori(Eyes.at.z) + dz))
			if b == null or b.mesh == null or b.mesh.mesh == null or seen.has(b):
				continue
			seen[b] = true
			if not _walls.has(b.mesh.mesh):
				_walls[b.mesh.mesh] = b.mesh.mesh.generate_triangle_mesh()
			var t: TriangleMesh = _walls[b.mesh.mesh]
			if t == null:
				continue
			var inv := b.mesh.global_transform.affine_inverse()
			for i in range(-2, 3):
				for j in range(-2, 3):
					var d := (Eyes.way + Eyes.right * Eyes.tx * i * 0.5 + Eyes.up * Eyes.ty * j * 0.5) * far
					if not t.intersect_segment(inv * Eyes.at, inv * (Eyes.at + d)).is_empty():
						return "%s at %s" % [b.id, Eyes.at]
	return ""

## Somebody whose head is so near the eyes, and who is drawn for them.
static func _face_near(m: Node, far: float) -> String:
	for l: Array[Agents.Unit] in m.game.agents._everyone:
		for u: Agents.Unit in l:
			if u == m.walk.who or u.gone or u.animal or not is_instance_valid(u.node) or not u.node.is_visible_in_tree() or not u.node.has_meta(&"rig"):
				continue
			var h := ElbowRoom.head(u.node, u.node.get_meta(&"rig"))
			if h.distance_to(Eyes.at) < far:
				for v: VisualInstance3D in u.node.find_children("*", "VisualInstance3D", true, false):
					if v.is_visible_in_tree() and v.layers & m.rig.cam.cull_mask and not v is MultiMeshInstance3D:
						return "%s %.2f from the eyes" % [u.role, h.distance_to(Eyes.at)]
	return ""

static func _ahead() -> Vector2:
	return Vector2(Eyes.way.x, Eyes.way.z).normalized()

static func check(m: Node) -> void:
	_bad = 0
	var g: Game = m.game
	var w: Walk = m.walk
	var rig: CamRig = m.rig
	g.peace = true
	g.raid_cd = 99999.0
	g.tiger_cd = 99999.0
	g.kancil_cd = 99999.0
	m.moments.on = false
	m.ui.tutor.stop()
	m.ui.close_sheet()
	if g.terrain.outland != null:
		g.terrain.outland.finish()
	ReviewWet.hold(g, 0.27, 0.0, 0.0)
	Prefs.eyes = false
	Prefs.told_eyes = true
	Prefs.tutor_me = -1
	await _secs(m, 1.0)
	await _in_and_out(m)
	await _looking(m)
	await _strolling(m)
	await _doing(m)
	await _children(m)
	await _ruler(m)
	_dice(m)
	_kept(m)
	w.close()
	rig.home(true)
	print("EYES all well" if _bad == 0 else "EYES %d wrong" % _bad)

static func _in_and_out(m: Node) -> void:
	var w: Walk = m.walk
	var u := _one(m)
	w.open(u)
	w.walk()
	await _secs(m, 1.0)
	put(m, _square(m), 180.0)
	await _secs(m, 5.0)
	var b := _button(m)
	_ok("there is a button for it", b != null)
	if b == null:
		return
	var r := b.get_global_rect()
	var s := rig_size(m)
	_ok("a thumb finds it", r.size.x >= 44.0 and r.size.y >= 44.0 and Rect2(Vector2.ZERO, s).encloses(r), "%s in %s" % [r, s])
	_ok("it is not over the stick or the card", r.position.x > w.stick_home().x + Walk.R * 1.35 and not r.intersects(w.card.get_global_rect()))
	_ok("the usual view is the usual one", not Eyes.on and m.rig.cam.projection == Camera3D.PROJECTION_ORTHOGONAL)
	var before := _state(m)
	await Review._tap(m, r.get_center())
	var t0 := Luck.ms()
	var least := 1.0
	while not (Eyes.on and w.eyes.step == "") and Luck.ms() < t0 + 4000:
		var was := Eyes.on
		await m.get_tree().process_frame
		if Eyes.on != was:
			least = 1.0 - w.eyes._shut()
			m.game.terrain._cull_plants()   # (as the drawing does at the end of the picture in which the view changed, before anything else has moved on)
	_ok("one tap and the world is seen out of their eyes", Eyes.on and m.rig.cam.projection == Camera3D.PROJECTION_PERSPECTIVE, "after %.1f s" % ((Luck.ms() - t0) / 1000.0))
	_ok("the change itself is not seen", least < 0.01, "the veil lets %.2f through" % least)
	var f := Vector2(sin(u.node.rotation.y), cos(u.node.rotation.y))
	_ok("they look where they stood looking", _ahead().dot(f) > 0.98)
	_ok("the eyes are in the head", absf(Eyes.at.y - u.node.position.y - 0.5 * u.node.scale.y) < 0.06, "%.2f over the ground" % (Eyes.at.y - u.node.position.y))
	var own := 0
	for v: VisualInstance3D in u.node.find_children("*", "VisualInstance3D", true, false):
		own += int(v.layers & m.rig.cam.cull_mask != 0)
	_ok("nobody sees their own head", own == 0, "%d parts" % own)
	_ok("there is a sky, and the land ends in haze before it ends", m.game.sky.through.dome.visible and m.game.sky.env.fog_depth_end < Eyes.reach() and m.game.sky.env.fog_light_color.is_equal_approx(m.game.sky.env.background_color), "haze from %.0f to %.0f tiles" % [m.game.sky.env.fog_depth_begin, m.game.sky.env.fog_depth_end])
	_lens(m)
	var l := _state(m)
	var odd := _plants_odd(m)
	_ok("from the first picture on every plant stands there once, in one of its forms", odd == "", odd)
	_ok("far plants wear plain clothes", int(l["plants in other clothes"]) > 0, "%d of %d" % [l["plants in other clothes"], int(l["plants in other clothes"]) + int(l["plants"])])
	# out again, by each of the ways
	await Review._tap(m, _button(m).get_global_rect().get_center())
	await _secs(m, 4.0)
	_ok("and a tap leads out", not Eyes.on and not Prefs.eyes)
	var d := _differ(before, _state(m))
	_ok("the usual view is given back exactly", d == "", d)
	_key(KEY_V)
	await _secs(m, 2.0)
	_ok("V leads in", Eyes.on)
	m.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _secs(m, 4.0)
	_ok("Back leads out of the eyes, and the walk goes on", not Eyes.on and w.mode == "walk")
	d = _differ(before, _state(m))
	_ok("the usual view is given back exactly, again", d == "", d)
	# the same with the usual view turned
	m.rig.face(1.0)
	await _secs(m, 3.0)
	before = _state(m)
	_key(KEY_V)
	await _secs(m, 2.5)
	_key(KEY_V)
	await _secs(m, 4.0)
	d = _differ(before, _state(m))
	_ok("also when it had been turned", d == "", d)
	m.rig.home(true)

static func rig_size(m: Node) -> Vector2:
	return m.walk.root.get_viewport_rect().size

## Open ground to stand on, near the middle of the town.
static func _square(m: Node) -> Vector2:
	var b: Game.Bld = m.game.find("istana")
	return m.game.door(b) + Vector2(0, 3.0) if b != null else Vector2(m.rig.target.x, m.rig.target.z)

## What Eyes says of the picture is what the camera shows.
static func _lens(m: Node) -> void:
	var cam: Camera3D = m.rig.cam
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var off := 0.0
	var missed := 0
	for k in 400:
		var p := Eyes.at + Vector3(rng.randf_range(-20, 20), rng.randf_range(-3, 6), rng.randf_range(-20, 20))
		if cam.is_position_in_frustum(p):
			missed += int(not Eyes.sees(p, 0.0))
			off = maxf(off, cam.unproject_position(p).distance_to(m.rig.screen_of(p)))
			var r: Array = m.rig.ray_at(m.rig.screen_of(p))
			off = maxf(off, (r[1] as Vector3).angle_to(p - (r[0] as Vector3)) * 500.0)
	_ok("what is asked of the lens is what it shows", missed == 0 and off < 1.5, "%d missed, %.2f points off" % [missed, off])

static func _looking(m: Node) -> void:
	var w: Walk = m.walk
	begin(m, _one(m))
	await _secs(m, 1.5)
	put(m, _square(m), 180.0)
	await _secs(m, 0.5)
	var s := rig_size(m)
	# a finger drawn to the right turns the head to the left, as if the picture were taken hold of... or to where one draws: to the right
	var was := CamRig.spin
	var from := s * Vector2(0.6, 0.45)
	await ReviewGuide._touch(m, 0, from, true)
	for k in 10:
		await ReviewMark._drag(m, 0, from + Vector2(k + 1, 0) * 12.0, Vector2(12, 0))
	var during := CamRig.spin
	await ReviewGuide._touch(m, 0, from + Vector2(120, 0), false)
	await _secs(m, 1.0)
	var turned := rad_to_deg(angle_difference(was, CamRig.spin))
	_ok("a finger drawn over the picture turns the head", absf(turned) > 15.0 and absf(turned) < 90.0 and during != was, "%.0f degrees for 120 points" % turned)
	var kept := CamRig.spin
	await _secs(m, 3.0)
	_ok("and it stays as it was left", absf(angle_difference(kept, CamRig.spin)) < 0.01)
	var full := 0.0
	var last := CamRig.spin
	for k in 60:
		w.eyes.turn(0.15, 0.0)
		await _secs(m, 0.05)
		full += angle_difference(last, CamRig.spin)
		last = CamRig.spin
	_ok("all the way round", absf(full) > TAU, "%.0f degrees" % rad_to_deg(absf(full)))
	w.eyes.turn(0.0, 3.0)
	await _secs(m, 1.5)
	var high := rad_to_deg(asin(Eyes.way.y))
	w.eyes.turn(0.0, -6.0)
	await _secs(m, 1.5)
	var deep := rad_to_deg(asin(Eyes.way.y))
	_ok("up to the sky and down to the feet, and no farther", absf(high - 50.0) < 1.5 and absf(deep + 45.0) < 1.5, "%.0f and %.0f degrees" % [high, deep])
	# the stick walks where one looks
	var bad := 0
	var level := 90.0
	for a: float in [0.0, 90.0, 200.0]:
		put(m, _square(m), a)
		await _secs(m, 0.4)
		var at: Vector2 = w.who.pos
		w.auto = Vector2(0, -1)
		await _secs(m, 1.0)
		var d: Vector2 = w.who.pos - at
		if d.length() < 0.2 or d.normalized().dot(_ahead()) < 0.9:
			bad += 1
			print("EYES    looking %.0f they went %s" % [a, d])
		w.auto = Vector2.ZERO
		await _secs(m, 0.3)
	_ok("with the stick up one goes where one looks", bad == 0)
	look(m, 180.0, 40.0)
	put(m, _square(m), 180.0, 40.0)
	w.auto = Vector2(0.7, 0.0)
	await _secs(m, 9.0)
	level = absf(rad_to_deg(asin(Eyes.way.y)))
	w.auto = Vector2.INF
	_ok("walking on, the head comes back to level", level < 12.0, "%.0f degrees" % level)
	w.eyes.widen(0.1)
	var narrow: float = w.eyes.fov
	w.eyes.widen(9.0)
	_ok("the look can be narrowed and widened a little", narrow == EyeWalk.FOV_LEAST and w.eyes.fov == EyeWalk.FOV_MOST)
	w.eyes.fov = EyeWalk.FOV

## Through the town for a while, along walls, over steps and bridges and through the crowd.
static func _strolling(m: Node) -> void:
	var w: Walk = m.walk
	var g: Game = m.game
	var walls := ""
	var faces := ""
	var leap := 0.0
	var roll := 0.0
	var n := 0
	var far := 0.0
	var places := []
	for id: String in ["istana", "pasar", "kedai", "surau", "rumah", "jeti", "kedai_tuak", "wakaf"]:
		var b := g.find(id)
		if b != null:
			places.append([id, g.door(b)])
	if not g.terrain.bridge.is_empty():
		var t: Vector2i = g.terrain.bridge.keys()[0]
		places.append(["bridge", Vector2(t) + Vector2(0.5, 0.5)])
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for e: Array in places:
		put(m, e[1], rng.randf() * 360.0)
		await _secs(m, 0.3)
		var was := Eyes.at
		var from: Vector2 = w.who.pos
		for k in 360:   # six seconds, now this way, now that
			if k % 60 == 0:
				w.auto = Vector2(rng.randf_range(-0.5, 0.5), -1.0).normalized()
				w.eyes.turn(rng.randf_range(-1.2, 1.2), 0.0)
			await m.get_tree().process_frame
			if not Eyes.on:
				break
			n += 1
			if Vector2(Eyes.at.x - was.x, Eyes.at.z - was.z).length() < 0.4:
				leap = maxf(leap, absf(Eyes.at.y - was.y))
			was = Eyes.at
			roll = maxf(roll, absf(Eyes.right.y))
			if k % 4 == 0:
				var hit := _in_lens(m, 0.06)
				if hit != "":
					walls = hit
				var who := _face_near(m, 0.2)
				if who != "":
					faces = who
		far += from.distance_to(w.who.pos)
		w.auto = Vector2.ZERO
	w.auto = Vector2.INF
	_ok("they came about", far > 6.0 and n > 1500, "%d places, %d pictures" % [places.size(), n])
	_ok("no wall in the lens", walls == "", walls)
	_ok("no face in the lens", faces == "", faces)
	# and one who stands in the very eyes all the same
	var other: Agents.Unit = null
	for u: Agents.Unit in m.game.agents.folk:
		if u != w.who and not u.gone and is_instance_valid(u.node) and u.node.is_visible_in_tree() and not u.afloat and not u.aboard and not u.lying and u.seat == "":
			other = u
			break
	if other == null:
		_ok("there is somebody else", false)
		return
	var seen := ""
	for k in 30:
		other.pos = w.who.pos + _ahead() * 0.12
		other.node.position = Vector3(other.pos.x, w.who.node.position.y, other.pos.y)
		await m.get_tree().process_frame
		if k > 20:
			var who := _face_near(m, 0.2)
			if who != "":
				seen = who
	_ok("whoever gets into the eyes all the same is not seen for that moment", seen == "", seen)
	other.pos = w.who.pos + _ahead() * 1.5
	await _secs(m, 0.6)
	var back := false
	for v: VisualInstance3D in other.node.find_children("*", "VisualInstance3D", true, false):
		back = back or (v.layers & m.rig.cam.cull_mask) != 0
	_ok("and is there again a step farther", back)
	_ok("softly over steps and bridges", leap < 0.03, "%.3f tiles from one picture to the next" % leap)
	_ok("the horizon lies level", roll < 0.001)

static func _doing(m: Node) -> void:
	var w: Walk = m.walk
	var g: Game = m.game
	# a line in the water: with the hands
	var at := Vector2.INF
	var way := Vector2.ZERO
	for z in range(4, Terrain.N - 4):
		for x in range(4, Terrain.N - 4):
			var p := Vector2(x + 0.5, z + 0.5)
			if at == Vector2.INF and w.stand(p, 0.5) >= 0.0 and absf(w.stand(p, 0.5)) < 0.05 and not g.occ.has(Vector2i(x, z)) and g.terrain.tile(x, z) != Terrain.WATER:
				for d: Vector2 in [Vector2.DOWN, Vector2.UP, Vector2.LEFT, Vector2.RIGHT]:
					if not g.finds.water_at(p, d).is_empty():
						at = p
						way = d
	put(m, at, rad_to_deg(atan2(way.x, way.y)))
	await _secs(m, 1.0)
	_ok("at the water", Eyes.on and at != Vector2.INF, "%s" % at)
	var usual := CamRig.usual()
	w._do("cast")
	await _secs(m, 1.5)
	_ok("for a deed the usual view is there", w.act == "fish" and not Eyes.on and m.rig.cam.projection == Camera3D.PROJECTION_ORTHOGONAL, "act %s" % w.act)
	_ok("as one had it", CamRig.toward().dot(usual) > 0.999)
	w._do("stand")
	await _secs(m, 3.0)
	_ok("and the eyes come back when it is done", w.act == "" and Eyes.on, "act '%s'" % w.act)
	# a word with somebody: one goes on looking out of one's eyes, and sees them
	put(m, _square(m), 180.0)
	await _secs(m, 0.3)
	var o: Agents.Unit = null
	for u: Agents.Unit in g.agents.folk:
		if u != w.who and u.age == 1 and u.node.visible and u.director == null and u.ride == null and w.can_walk(u) and not u.lying and u.seat == "" and (o == null or u.pos.distance_to(w.who.pos) < o.pos.distance_to(w.who.pos)):
			o = u
	o.pos = w.who.pos + _ahead() * 0.55
	g.agents.greet(w.who, o, 2.6)
	w.meet.open_talk(o)
	await _secs(m, 2.5)
	var h: Vector3 = ElbowRoom.head(o.node, o.node.get_meta(&"rig"))
	var sp: Vector2 = m.rig.screen_of(h)
	var free := Rect2(Vector2.ZERO, rig_size(m))
	_ok("talking one sees the other's face", Eyes.on and w.meet.on() and free.has_point(sp) and not w.meet.box.get_global_rect().has_point(sp), "%s of %s, the panel %s" % [sp, free.size, w.meet.box.get_global_rect()])
	m.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _secs(m, 0.3)
	_ok("Back ends the word first", not w.meet.on() and Eyes.on)
	# they are let go of and a notice is tapped: the usual view goes there; whoever walks on looks out of their eyes again
	var who: Agents.Unit = w.who
	w.close()
	m.ui.go_see(Vector3(20, 0, 20))
	await _secs(m, 1.5)
	_ok("a tapped notice has the usual view", not Eyes.on and m.rig.cam.projection == Camera3D.PROJECTION_ORTHOGONAL and m.moments.eye.on and Prefs.eyes)
	w.open(who)
	w.walk()
	await _secs(m, 3.0)
	_ok("walking on, the eyes are there again", Eyes.on)
	# and somebody who is called away in the middle of it
	w.leave()
	await _secs(m, 1.5)
	_ok("whoever is let go of in the middle gives the view back", not Eyes.on and CamRig.spin == 0.0 and m.rig.cam.projection == Camera3D.PROJECTION_ORTHOGONAL)

static func _children(m: Node) -> void:
	var c := _one(m, 0)
	if c == null:
		_ok("there is a child", false)
		return
	begin(m, c)
	await _secs(m, 1.5)
	put(m, _square(m), 180.0)
	await _secs(m, 1.0)
	_ok("a child looks from lower down", Eyes.on and Eyes.at.y - c.node.position.y < 0.42, "%.2f" % (Eyes.at.y - c.node.position.y))

## On his birthday the Sultan is walked: they bow to those eyes, his own people leave the view free, and for what he does he is seen.
static func _ruler(m: Node) -> void:
	var w: Walk = m.walk
	var g: Game = m.game
	var c: Court = g.court
	w.close()
	ReviewSultan._day(g, true, 0.3)
	for k in 20:
		await _secs(m, 0.5)
		if c.sultan != null and c.state != "":
			break
	if c.sultan == null:
		_ok("the Sultan has come", false)
		return
	begin(m, c.sultan)
	await _secs(m, 1.5)
	var p := g.door(g.find("istana")) + Vector2(0, 3.4)
	put(m, p, 180.0)
	var taken: Array = []
	for k in 6:
		ReviewSultan._bring(g, D.COMM[k % 5], 1, p + Vector2(0.75 if k % 2 == 0 else -0.75, -1.3 - 0.5 * k), taken, true)
	c.met.clear()
	var most := 0
	var before := 0
	w.auto = Vector2(0, -0.4)
	for k in 50:
		await _secs(m, 0.1)
		most = maxi(most, c.bows.size())
		if k < 15:   # (they take their places first)
			continue
		for h: Agents.Unit in c.heralds + [c.bearer]:   # (whoever stands near, in the middle of the picture)
			var d := h.pos - c.sultan.pos
			if d.length() < 1.2 and absf(angle_difference(d.angle(), _ahead().angle())) < 0.5:
				before += 1
				break
	w.auto = Vector2.ZERO
	_ok("they bow before the Sultan's eyes", Eyes.on and Eyes.who == c.sultan and most > 0, "%d at once" % most)
	_ok("his own people leave the view free", before < 9, "%d of 35 looks" % before)
	for k in 60:
		if not c.offers().is_empty():
			break
		await _secs(m, 0.1)
	var l := c.offers()
	if l.is_empty():
		_ok("he has something to do there", false)
	else:
		c.do(l[0])
		await _secs(m, 0.7)
		_ok("for what the Sultan does the usual view is there", c.deed != "" and not Eyes.on and m.rig.cam.projection == Camera3D.PROJECTION_ORTHOGONAL, str(l[0]))
		for k in 80:
			if c.deed == "" and Eyes.on:
				break
			if c.deed == "seat":
				c.do("rise")
			await _secs(m, 0.2)
		_ok("and it is his eyes again", c.deed == "" and Eyes.on)
	ReviewSultan.pinned = []
	w.close()
	ReviewSultan._day(g, false, 0.3)
	await _secs(m, 1.0)
	begin(m, _one(m))
	await _secs(m, 1.0)

## Nothing of it throws the dice of the game, and it says nothing to the game itself: in and out, a look round, and the same luck follows.
static func _dice(m: Node) -> void:
	var w: Walk = m.walk
	var g: Game = m.game
	var purse := [g.res.duplicate(), g.time_s if "time_s" in g else 0.0]
	seed(99)
	var want := [randi(), randi()]
	seed(99)
	var n := Luck._n
	for k in 3:
		w.eyes._switch(false)
		g.sky.apply(0.016)
		w.eyes._switch(true)
		w.eyes.turn(0.5, 0.1)
		w.eyes.frame(0.016)
		g.sky.apply(0.016)
		g.terrain._plants.update(m.rig.cam, g.sky.sun, 0.0)
	_ok("no die of the game is thrown", [randi(), randi()] == want and Luck._n == n)
	_ok("and nothing of the game is changed", purse == [g.res, g.time_s if "time_s" in g else 0.0])

static func _kept(m: Node) -> void:
	Prefs.eyes = true
	Prefs.save_all()
	Prefs.eyes = false
	Prefs.load_all()
	var on := Prefs.eyes
	Prefs.eyes = false
	Prefs.save_all()
	Prefs.eyes = true
	Prefs.load_all()
	_ok("the choice is kept", on and not Prefs.eyes)

# ---------- --eyes=cost ----------
## What it costs beside the usual walk and the whole town (with --shot=): what is drawn, and the time of the processor for a picture.
static func cost(m: Node) -> void:
	var g: Game = m.game
	m.moments.on = false
	m.ui.close_sheet()
	g.peace = true
	Prefs.told_eyes = true
	if g.terrain.outland != null:
		g.terrain.outland.finish()
	ReviewWet.hold(g, 0.27, 0.0, 0.0)
	await _wait(m, 1.0)
	m.walk.close()
	for z: float in [CamRig.ZOOM_MAX, 30.0]:
		m.rig.target = Vector3(Terrain.N * 0.5, 0, Terrain.N * 0.5)
		m.rig.zoom = z
		await _wait(m, 1.0)
		await _weighed(m, "from above, zoom %.0f" % z, false)
	var u := _one(m)
	var b := g.find("istana")
	var places := [["the square", g.door(b) + Vector2(0, 4), 180.0], ["the market", g.door(g.find("pasar")) + Vector2(0, 2), 180.0], ["the town from the beach", Vector2(30, 54), 180.0], ["along the beach", Vector2(30, 54), -70.0], ["the wood", Vector2(41, 8), 200.0], ["across the town", Vector2(36, 30), 230.0]]
	for inside: bool in [false, true]:
		for e: Array in places:
			begin(m, u, inside)
			await _wait(m, 1.0)
			put(m, e[1], e[2])
			await _wait(m, 2.5)
			await _weighed(m, "%s, %s" % ["eyes" if Eyes.on else "walk", e[0]], Eyes.on)

static func _weighed(m: Node, what: String, turning: bool) -> void:
	var rs := RenderingServer
	for k in 3:
		await m.get_tree().process_frame
		rs.force_draw(true, 0.03)
	var calls := rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var tris := rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var t: Array[String] = []
	RenderingServer.render_loop_enabled = false
	for turns: bool in ([false, true] if turning else [false]):
		var l: Array[float] = []
		for k in 90:
			if turns:
				m.walk.eyes.turn(0.02, 0.0)
			var t1 := Time.get_ticks_usec()   # (nothing is drawn meanwhile: this is the work of the game alone)
			await m.get_tree().process_frame
			l.append((Time.get_ticks_usec() - t1) / 1000.0)
		l.sort()
		t.append("%.1f" % l[45])
	var t0 := Time.get_ticks_usec()
	for k in 20:
		m.game.terrain._plants.again = true
		m.game.terrain._cull_plants()
	var cull := (Time.get_ticks_usec() - t0) / 20000.0
	print("COST %-34s %5d calls %6.2f M triangles  %s ms a picture  %.2f ms for the plants to be looked at anew" % [what, calls, tris / 1000000.0, " and turning ".join(t), cull])
