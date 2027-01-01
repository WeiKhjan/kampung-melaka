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
		w.eyes._pos = Vector3(p.x, 90, p.y)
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
	for spec: String in specs.split(";"):
		var q := spec.split("|")
		var what := q[7] if q.size() > 7 else ""
		var u := _one(m, 0 if what == "child" else (2 if what == "old" else 1))
		if u == null:
			print("EYES nobody for ", spec)
			continue
		if m.walk.who != u or m.walk.mode != "walk" or Prefs.eyes == (what == "usual"):
			begin(m, u, what != "usual")
		ReviewWet.hold(g, float(q[5]), float(q[6]), 0.0)
		var p := Vector2.ZERO
		if q[1].is_valid_float():
			p = Vector2(float(q[1]), float(q[2]))
		else:
			var b := g.find(q[1])
			if b == null:
				print("EYES no ", q[1])
				continue
			p = g.door(b) - Vector2.from_angle(PI * 0.5 - deg_to_rad(float(q[3]))) * float(q[2])
		put(m, p, float(q[3]), float(q[4]))
		await _wait(m, 1.2)
		put(m, p, float(q[3]), float(q[4]))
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
