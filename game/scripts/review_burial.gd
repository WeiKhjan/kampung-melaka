class_name ReviewBurial
extends RefCounted
## --check=burial (on --demo=city): the laying to rest at a funeral (Burial), in the way of each community: the
## steps in their order, who does what, nobody standing in the earth, one grave for one death, nothing scattered
## before the grave is closed, and no open grave left behind when the rite is ended in the middle or the game is
## closed and opened again.

static var _bad: Array = []

static func _ok(what: String, yes: bool) -> void:
	print("  %s %s" % ["ok " if yes else "BAD", what])
	if not yes:
		_bad.append(what)

static func _frames(m: Node, n: int) -> void:
	for k in n:
		await m.get_tree().process_frame

## A funeral of this community begins at its grave; everybody is at their place.
static func _begin(m: Node, c: String) -> FestActs.Scene:
	var g: Game = m.game
	var f: Festival = g.fest
	var ev: Events = f.events
	ev.forced = "funeral:" + c
	ev.now = {}
	ev._choose()
	g.sky.t = 0.16
	f.strew.sweep()
	var a := ev.rite() as FestActs.Scene
	if a != null:
		f.snap_for = 4
		f.run(a, "main")
		await _frames(m, 6)
	return a

## Goes on until the burial is at the second `t` of its own clock.
static func _to(a: FestActs.Scene, bur: Burial, t: float) -> void:
	for k in 2000:
		if bur.t >= t or not a.tick_cb.is_valid():
			return
		a.tick_cb.call(a, 0.1)

static func _role(bur: Burial, role: String) -> Festival.Part:
	for p: Festival.Part in bur._roles:
		if str(bur._roles[p]) == role:
			return p
	return null

static func _vis(bur: Burial, id: String) -> bool:
	return bur._n.has(id) and (bur._n[id] as Node3D).visible and bur.root.visible

## With a window, --shot=<file> and --pick=<community>: a film strip of that community's way instead, as the camera
## at events shows it (<file>_1.png ... one picture for each moment of AT_FILM).
const AT_FILM := [1.0, 7.5, 14.0, 17.5, 22.5, 30.5, 34.5, 41.0]
const AT_FILM_WATER := [1.5, 6.5, 10.0, 14.0, 19.0, 24.0]

static func _film(m: Node, c: String) -> void:
	var g: Game = m.game
	var f: Festival = g.fest
	var ev: Events = f.events
	RenderingServer.render_loop_enabled = false   # (drawn in software a frame takes seconds)
	g.peace = true
	g.sky.speed = 0.0
	g.sky.raining = false
	Prefs.auto_cam = true
	f.stop_all(true)
	ev.clear()
	var a: FestActs.Scene = await _begin(m, c)
	var bur := ev.burial
	m.moments.on = true
	m.moments.eye.go(func() -> Vector3: return a.where(), 6.5)
	await m.get_tree().create_timer(4.0, true, false, true).timeout
	var k := 0
	for t: float in (AT_FILM_WATER if bur.water else AT_FILM):
		k += 1
		if t > float(bur._at()["done"]):   # (the prayers: whoever scatters has begun)
			for q in 60:
				a.tick_cb.call(a, 0.1)
				f.strew.step(0.1)
		_to(a, bur, t)
		await _frames(m, 8)
		Engine.time_scale = 0.02
		RenderingServer.render_loop_enabled = true
		for q in 3:
			await RenderingServer.frame_post_draw
		m.get_viewport().get_texture().get_image().save_png(str(m.arg("shot")).replace(".png", "_%d.png" % k))
		RenderingServer.render_loop_enabled = false
		Engine.time_scale = 1.0
		var l := _role(bur, "L")
		print("BURIAL picture %d of %s: step %s at %.1f s, camera zoom %.1f, %d people; the one at the side: %s, holding %s" % [k, c, bur.step, bur.t, m.rig.zoom, a.parts.size(), l.u.anim if l != null else "-", str((l.u.node.get_meta(&"rig") as Anim.Rig).ids) if l != null else "-"])

static func check(m: Node) -> void:
	var g: Game = m.game
	var f: Festival = g.fest
	var ev: Events = f.events
	_bad = []
	if DisplayServer.get_name() != "headless" and m.arg("shot") != "" and m.arg("pick") != "":
		await _film(m, m.arg("pick"))
		return
	f.stop_all(true)
	ev.clear()
	var kinds := {"melayu": "petals", "cina": "joss", "india": "bunga"}
	for c: String in Festival.ALL:
		var n0 := ev.graves.size()
		var a: FestActs.Scene = await _begin(m, c)
		var bur := ev.burial
		_ok("%s: a laying to rest begins with the rite, and there is one grave more (%d, %d before)" % [c, ev.graves.size(), n0], a != null and bur != null and ev.graves.size() == n0 + 1)
		if a == null or bur == null:
			continue
		var stone: Node3D = ev._nodes[-1]
		var water := bur.water
		var want: Array = ["ground", "lower", "set", "done"] if water else Burial.STEPS
		# nobody stands in the open earth, in the heap or in what waits beside the grave (these are the people the camera shows)
		var inside := 0
		var before := 0
		for p in a.parts:
			inside += int(bur.in_earth(f._local(a.v, p.goal) - Vector2(1.5, 1.5)))
			before += int(bur.in_view(f._local(a.v, p.goal) - Vector2(1.5, 1.5)) and not water)
		var men := true
		for p: Festival.Part in bur._roles:
			if str(bur._roles[p]) != "" and str(bur._roles[p]) != "give":
				men = men and not p.u.fem
		_ok("%s: %d people there, %d of them standing in the earth, %d between the camera and the grave; the finished grave is not yet seen; %s covered beside the place" % [c, a.parts.size(), inside, before, Burial.CASKET[c]],
			a.parts.size() >= 5 and inside == 0 and before == 0 and not stone.visible and _vis(bur, "casket") and not _vis(bur, "pit"))
		if c == "melayu":
			_ok("melayu: those who dig, lower and let earth fall are men (%d of them)" % bur._roles.values().filter(func(r: String) -> bool: return r != "").size(), men and _role(bur, "L") != null and _role(bur, "R") != null and _role(bur, "kin") != null)
		var both := 0   # the open grave and the finished one at the same time
		if water:
			_to(a, bur, 8.0)
			var giver := _role(bur, "give")
			_ok("india, at the water: nothing is dug; the pot is given to the water by one who bends down to it (%s), flowers with it" % (giver.anim if giver != null else "nobody"), not bur._n.has("pit") and giver != null and giver.anim == "grave_lay" and _vis(bur, "garland") and not stone.visible and f.strew.count("bunga") == 0)
			_to(a, bur, Burial.WATER_END - 7.5)
			var pot: Node3D = bur._n["casket"]
			_ok("india, at the water: the pot has drifted out %.2f and gone under (%.2f below the water)" % [pot.position.z - bur.edge, Terrain.WATER_Y - (bur.root.position.y + pot.position.y)], pot.position.z > bur.edge + 0.4 and g.terrain.water_dist(bur.root.to_global(pot.position).x, bur.root.to_global(pot.position).z) < 0.0 and bur.root.position.y + pot.position.y < Terrain.WATER_Y - 0.1 and stone.visible)
		else:
			_to(a, bur, 7.0)
			var l := _role(bur, "L")
			_ok("%s: the ground is opened with the hoe (%s), the earth heaped" % [c, l.anim if l != null else "nobody"], bur.step == "dig" and _vis(bur, "pit") and _vis(bur, "heap") and l != null and l.anim == "grave_dig" and not stone.visible)
			both += int(_vis(bur, "pit") and stone.visible)
			_to(a, bur, 18.4)
			var cas: Node3D = bur._n["casket"]
			var how := "grave_lower" if c in Burial.ROPES else "grave_lay"
			_ok("%s: let down %s (%s), %.2f deep" % [c, "on ropes" if c in Burial.ROPES else "by hand", l.anim if l != null else "nobody", -cas.position.y], bur.step == "lower" and l != null and l.anim == how and absf(cas.position.x) < 0.02 and cas.position.y < (0.0 if c != "kadazan" else 0.03) and (c == "kadazan" or cas.position.y < -0.1))
			both += int(_vis(bur, "pit") and stone.visible)
			_to(a, bur, 22.0)
			var kin := _role(bur, "kin")
			_ok("%s: earth is let fall by hand (%s), three handfuls in %.1f s; nothing scattered yet" % [c, kin.anim if kin != null else "nobody", Burial.EARTH_TIME], bur.step == "earth" and kin != null and kin.anim == "earth_cast" and is_equal_approx(Burial.EARTH_TIME / AnimsBurial.CAST, 3.0) and f.strew.count() == 0)
			_to(a, bur, 31.0)
			var r := _role(bur, "R")
			_ok("%s: the grave is filled, with the hoe and a basket (%s)" % [c, r.anim if r != null else "nobody"], bur.step == "fill" and r != null and r.anim == "grave_tip" and (_vis(bur, "mound") or c == "kadazan") and not stone.visible)
			both += int(_vis(bur, "pit") and stone.visible)
			_to(a, bur, 34.0)
			_ok("%s: the marker stands: the finished grave, and no open earth" % c, bur.step == "set" and stone.visible and not _vis(bur, "pit") and not _vis(bur, "heap") and not _vis(bur, "mound") and (c == "kadazan" or not _vis(bur, "casket")) and both == 0)
		_to(a, bur, float(bur._at()["done"]) + 0.2)
		var after := ""
		for p in a.parts:
			if p.anim.begins_with("grave_dig") or p.anim in ["grave_lower", "grave_lay", "earth_cast", "grave_tip"]:
				after = p.anim
		_ok("%s: the steps in their order %s, %.0f s; then the prayers as before" % [c, str(bur.seen), float(bur._at()["done"])], bur.seen == want and bur.over() and after == "" and float(bur._at()["done"]) >= 15.0 and float(bur._at()["done"]) <= 40.0)
		await _frames(m, 4)   # (they take up what the rite has for them)
		for k in 40:
			a.tick_cb.call(a, 0.2)
			f.strew.step(0.2)
		ev.tick(0.1)
		_ok("%s: afterwards %d pieces of %s on the grave; the burial is over (%s)" % [c, f.strew.count(kinds[c]) if kinds.has(c) else 0, kinds.get(c, "nothing"), "over" if ev.burial == null else "still on"], ev.burial == null and stone.visible and (not kinds.has(c) or f.strew.count(kinds[c]) >= 4))
		var root := bur.root
		f._close(a)
		await _frames(m, 2)
		_ok("%s: when the rite ends nothing of it is left" % c, not is_instance_valid(root) and ev.graves.size() == n0 + 1)
	# the rite is ended in the middle (the hour, a raid, a flood: all of them close the act)
	var todays := func() -> int:
		var n := 0
		for e: Array in ev.graves:
			n += int(str(e[0]) == "melayu" and int(e[4]) == g.day)
		return n
	for e: Array in ev.graves.duplicate():
		if str(e[0]) == "melayu":
			ev.graves.erase(e)
	ev._stones()
	var a2: FestActs.Scene = await _begin(m, "melayu")
	var b2 := ev.burial
	_to(a2, b2, 14.0)
	var open := _vis(b2, "pit") and not ev._nodes[-1].visible
	var root2 := b2.root
	f._close(a2)
	ev.tick(0.01)
	await _frames(m, 2)
	_ok("called away while the grave is open (%s): the finished grave stands at once, no open grave is left, one grave" % ("open" if open else "not open"), open and ev.burial == null and ev._nodes[-1].visible and not is_instance_valid(root2) and todays.call() == 1)
	# the same day once more: the grave is there, it is not dug again
	var a3: FestActs.Scene = await _begin(m, "melayu")
	_ok("the rite of the same grave begun again: no second burial, one grave", a3 != null and ev.burial == null and ev._nodes[-1].visible and todays.call() == 1)
	f._close(a3)
	# the game is closed in the middle and opened again
	for e: Array in ev.graves.duplicate():
		if str(e[0]) == "melayu":
			ev.graves.erase(e)
	ev._stones()
	var a4: FestActs.Scene = await _begin(m, "melayu")
	_to(a4, ev.burial, 14.0)
	var n4 := ev.graves.size()
	var keep: Variant = JSON.parse_string(JSON.stringify(ev.save()))
	var root4 := ev.burial.root
	f.stop_all(true)
	ev.load_from(keep)
	await _frames(m, 2)
	var all_seen := true
	for q in ev._nodes:
		all_seen = all_seen and q.visible
	_ok("saved with the grave open and loaded: %d graves (%d before), all of them finished, nothing open; the save holds nothing but the grave" % [ev.graves.size(), n4], ev.graves.size() == n4 and todays.call() == 1 and all_seen and ev.burial == null and not is_instance_valid(root4) and not (keep as Dictionary).has("burial"))
	g.sky.t = 0.16
	var a5 := ev.rite() as FestActs.Scene
	_ok("the rite goes on after loading without a second burial", a5 != null and ev.burial == null and todays.call() == 1 and ev._nodes[-1].visible)
	# a save from before all this: nothing is missing
	ev.load_from({})
	_ok("a save without any of it loads as before", ev.graves.is_empty() and ev.burial == null)
	ev.forced = ""
	ev.now = {}
	f.stop_all(true)
	print("BURIAL all well" if _bad.is_empty() else "BURIAL %d wrong: %s" % [_bad.size(), ", ".join(_bad)])
