class_name ReviewBurial
extends RefCounted
## --check=burial (on --demo=city): the laying to rest at a funeral (Burial), in the way of each community: the
## steps in their order, who does what, nobody standing in the earth, one grave for one death, nothing scattered
## before the grave is closed, and no open grave left behind when the rite is ended in the middle or the game is
## closed and opened again.
##
## And WHERE it is held: a community that has its burial ground lays its dead inside it (Pusara). The new grave and
## those who stand at it are within the fence, at one of the ground's places; nobody stands in a stone, a shelter, a
## tree, the fence or on another grave; nothing of the model stands between the camera and the grave; the procession
## and everybody after it come in by the gate; the family's later visits are inside too; an older save's graves
## beside the fence are found inside after loading; when every place is taken the oldest gives up its own; however
## the ground is turned, the same holds. Where no burial ground is built, the old rule: the edge of the forest, the water.
##
## And how they bear themselves: they go home by the gate too, not over the graves; the old have put their sticks by
## whenever their hands are needed; nobody smiles; only those present speak, from the respectful sets (Says), and
## whoever merely passes near says nothing.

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

## One picture of what the window shows now.
static func _snap(m: Node, file: String) -> void:
	await _frames(m, 8)
	Engine.time_scale = 0.02
	RenderingServer.render_loop_enabled = true
	for q in 3:
		await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png(file)
	RenderingServer.render_loop_enabled = false
	Engine.time_scale = 1.0

## With a window, --shot=<file>, --pick=<community> and --inside: the way in its burial ground (built here if the
## town has none), in four pictures by day and four in the rain: <file>_day_1.png the procession coming in by the
## gate, _2 the rite at the open grave, _3 the grave closed and the family about it, _4 a later visit, _5 the graves
## on the community's feast. --graves=<n>: so many older graves in the ground; --turn=<0..3>: the ground turned so.
static func _film_in(m: Node, c: String) -> void:
	var g: Game = m.game
	var f: Festival = g.fest
	var ev: Events = f.events
	RenderingServer.render_loop_enabled = false   # (drawn in software a frame takes seconds)
	g.peace = true
	g.sky.speed = 0.0
	Prefs.auto_cam = true
	var b := _place(m, D.GRAVE_OF[c])
	if m.arg("turn") != "":   # (the ground turned another way)
		g.move(b, b.i, b.j, int(m.arg("turn")))
		b = g.find(D.GRAVE_OF[c])
	await _solid(m, b)
	var v := f.of(b)
	m.moments.on = true
	for sky: String in ["day", "rain"]:
		var file := str(m.arg("shot")).replace(".png", "_%s_" % sky)
		g.sky.t = 0.16
		g.sky.raining = sky == "rain"
		g.sky.rain_left = 9999.0
		g.sky.rain_strength = 0.55 if sky == "rain" else 0.0
		g.sky.overcast = 0.75 if sky == "rain" else 0.0
		g.sky.wet = 1.0 if sky == "rain" else 0.0
		f.stop_all(true)
		ev.clear()
		for k in int(m.arg("graves", "0")):   # (older graves in the ground)
			var q: Array = Pusara.PLACES[b.id][k]
			ev.graves.append([c, v.at(q[0], q[1]).x, v.at(q[0], q[1]).y, v.rot, g.day - 30 + k])
		ev._stones()
		# the procession, its head a little way up the path
		ev.forced = "funeral:" + c
		ev.now = {}
		ev._choose()
		f.strew.sweep()
		g.sky.t = 0.1   # (the hour of the walk)
		var walk := ev.last_walk() as FestActs.March
		f.snap_for = 4
		f.run(walk, "main")
		walk.s = walk.length - 0.75
		walk.state = 1
		for p in walk.parts:
			p.u.pos = walk.slot(p.back, p.side)
		walk.pace = 0.0   # (held there for the picture)
		await _frames(m, 6)
		m.moments.eye.go(func() -> Vector3: return Vector3(v.at(1.5, 2.4).x, 0, v.at(1.5, 2.4).y), 6.5)
		await m.get_tree().create_timer(4.0, true, false, true).timeout
		await _snap(m, file + "1.png")
		var head := f._local(v, walk.slot(0.0, 0.0))
		print("BURIAL picture %s 1 of %s: the procession, its head at %.2f, %.2f of the ground, %d people" % [sky, c, head.x, head.y, walk.parts.size()])
		f._close(walk)
		f.stop_all(true)
		# the rite
		var a: FestActs.Scene = await _begin(m, c)
		var bur := ev.burial
		m.moments.eye.go(func() -> Vector3: return a.where(), 6.5)
		await m.get_tree().create_timer(4.0, true, false, true).timeout
		_to(a, bur, 6.0 if bur.water else 15.5)
		await _snap(m, file + "2.png")
		print("BURIAL picture %s 2 of %s: step %s at %.1f s, the grave at place %d, %d people" % [sky, c, bur.step, bur.t, ev.place_of(ev.graves[-1], v) + 1, a.parts.size()])
		_to(a, bur, float(bur._at()["done"]) + 0.5)
		for q in 60:   # (the prayers: whoever scatters has begun)
			a.tick_cb.call(a, 0.1)
			f.strew.step(0.1)
		await _snap(m, file + "3.png")
		print("BURIAL picture %s 3 of %s: step %s at %.1f s" % [sky, c, bur.step, bur.t])
		f._close(a)
		f.stop_all(true)
		# a later visit of the family
		var vis := ev.visitors(c) as FestActs.Scene
		if vis != null:
			f.snap_for = 4
			f.run(vis, "main")
			await _frames(m, 6)
			m.moments.eye.go(func() -> Vector3: return vis.where(), 6.5)
			await m.get_tree().create_timer(4.0, true, false, true).timeout
			for q in 40:
				if vis.tick_cb.is_valid():
					vis.tick_cb.call(vis, 0.1)
				f.strew.step(0.1)
			await _snap(m, file + "4.png")
			print("BURIAL picture %s 4 of %s: the visit, %d people" % [sky, c, vis.parts.size()])
			f._close(vis)
		f.stop_all(true)
		# the graves on the community's feast (Raya, Qingming, the eve of the three others)
		g.sky.t = 0.12
		f.strew.sweep()
		var feast: Festival.Act = FestActs.graves(f, "qingming" if c == "cina" else "raya") if c in ["melayu", "cina"] else FestActs.remember(f, c)
		if feast != null:
			f.snap_for = 4
			f.run(feast, "main")
			await _frames(m, 6)
			m.moments.eye.go(func() -> Vector3: return Vector3(v.at(1.5, 1.5).x, 0, v.at(1.5, 1.5).y), 6.5)
			await m.get_tree().create_timer(4.0, true, false, true).timeout
			for q in 40:
				for x: Festival.Act in f.acts:
					if x.tick_cb.is_valid():
						x.tick_cb.call(x, 0.1)
				f.strew.step(0.1)
			await _snap(m, file + "5.png")
			var there := 0
			for x: Festival.Act in f.acts:
				there += x.parts.size()
			print("BURIAL picture %s 5 of %s: the graves on the feast, %d people" % [sky, c, there])
			f._close(feast)
		f.stop_all(true)

## One funeral of a community from the arrival at the grave to the prayers, step by step. Held in its burial ground
## if it has one (then also: everything about the place, _within), else on open ground or at the water.
static func _steps(m: Node, c: String) -> void:
	var g: Game = m.game
	var f: Festival = g.fest
	var ev: Events = f.events
	var kinds := {"melayu": "petals", "cina": "joss", "india": "bunga"}
	var n0 := ev.graves.size()
	var a: FestActs.Scene = await _begin(m, c)
	var bur := ev.burial
	_ok("%s: a laying to rest begins with the rite, and there is one grave more (%d, %d before)" % [c, ev.graves.size(), n0], a != null and bur != null and ev.graves.size() == n0 + 1)
	if a == null or bur == null:
		return
	var stone: Node3D = ev._nodes[-1]
	var water := bur.water
	var want: Array = ["ground", "lower", "set", "done"] if water else Burial.STEPS
	# nobody stands in the open earth, in the heap or in what waits beside the grave (these are the people the camera shows)
	var inside := 0
	var before := 0
	var o := f._local(a.v, Vector2(bur.grave[1], bur.grave[2]))   # the grave in the frame of the rite: its middle on open ground
	for p in a.parts:
		var q := f._local(a.v, p.goal) - o
		inside += int(bur.in_earth(q))
		before += int((Pusara.in_view(q, bur.side) if a.v.b != null else bur.in_view(q)) and not water)
	var own := g.find(D.GRAVE_OF[c])
	if own != null:   # the community has its burial ground: the rite is held in it, not beside it
		_ok("%s: its burial ground is built (%s): the rite is held in it, the grave %s" % [c, own.id, "at one of its places" if a.v.b == own and ev.place_of(bur.grave, f.of(own)) >= 0 else "outside it"],
			a.v.b == own and ev.place_of(bur.grave, f.of(own)) >= 0)
	if a.v.b != null:
		await _within(m, c, a, bur)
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
		if a.v.b != null:   # the opening is drawn on the ground: the ground of the model, or its paving, must not lie over it
			var tri := a.v.b.mesh.mesh.generate_triangle_mesh()
			var pit: Node3D = bur._n["pit"]
			var over := -9.0
			for q: Vector2 in [Vector2.ZERO, Vector2(-0.6, -0.6), Vector2(0.6, -0.6), Vector2(-0.6, 0.6), Vector2(0.6, 0.6)]:
				var w := pit.global_transform * Vector3(q.x * ModelsBurial.PIT_W * 0.5, 0.011, q.y * ModelsBurial.PIT_D * 0.5)
				var inv := a.v.b.mesh.global_transform.affine_inverse()
				var hit := tri.intersect_ray(inv * (w + Vector3(0, 0.25, 0)), Vector3.DOWN)
				if not hit.is_empty():
					over = maxf(over, (hit["position"] as Vector3).y - (inv * w).y)
			_ok("%s: the open grave is seen: nothing of the ground lies over it (the highest of the ground under it is %.3f below it)" % [c, -over], over < -0.0015 and over > -0.05)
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
	_manners(m, c, a)
	var root := bur.root
	f._close(a)
	await _frames(m, 2)
	if a.v.b != null and a.v.b.id == "kubur_cina":   # (those who are about to go home stand on the slope, not in it)
		var sunk := 0
		var there := 0
		for p: Festival.Part in f.pool:
			if Rect2(0, 0, 3, 3).has_point(f._local(a.v, p.u.pos)):
				there += 1
				sunk += int(absf(p.u.lift - Pusara.lift("kubur_cina", f._local(a.v, p.u.pos))) > 0.02)
		_ok("%s: when the rite is over nobody sinks into the slope (%d of %d)" % [c, sunk, there], there >= 1 and sunk == 0)
	_ok("%s: when the rite ends nothing of it is left" % c, not is_instance_valid(root) and ev.graves.size() == n0 + 1)

# ---------- how they bear themselves ----------

const HANDS := ["bier_lead", "bier_carry", "bier_carry_l", "strew_w", "gong_mourn_w", "mourn_w", "grave_dig", "grave_lower", "grave_lay", "earth_cast", "grave_tip",
	"mourn", "doa", "chant", "strew", "gong_mourn", "grave_tend", "grave_pray", "bow_low", "incense", "paper_burn", "offer", "miring"]
const GRAVE_FACE := ["bier_lead", "bier_carry", "bier_carry_l", "mourn_w", "mourn", "gong_mourn_w", "gong_mourn", "grave_dig", "grave_lower", "grave_lay", "earth_cast", "grave_tip"]

## At the rite `a` of the community `c`: what is said, and by whom.
static func _manners(m: Node, c: String, a: FestActs.Scene) -> void:
	var g: Game = m.game
	var f: Festival = g.fest
	var family := 0
	var guests := 0
	var other: Array = []
	for p in a.parts:
		var set_ := Says.hush(g, p.u, Says.act_of(g, p.u))
		if p.extra != "":   # (kin from elsewhere: nobody asks which act they are in, they are always spoken for)
			set_ = Says.hush(g, p.u, a)
		family += int(set_ == "res_family")
		guests += int(set_ == "res_near")
		if not set_ in ["res_family", "res_near"]:
			other.append(set_)
	var armed := 0
	for p in a.parts:
		var r: Anim.Rig = p.u.node.get_meta(&"rig")
		armed += int(p.anim == "idle" and p.dressed and r.stick == "" and r.own != "" and r.fixed[0] != "none")
	_ok("%s: nobody stands at the grave with a spear or a tool in the hand (%d)" % [c, armed], armed == 0)
	# somebody at their work who comes by on the other side of the fence
	var by: Agents.Unit = null
	for u in g.agents.folk:
		if u.director == null and not u.gone and not u.dead and u.ill <= 0.0 and u.comm != c and not f.events.mourns(u):
			by = u
			break
	var hears := "nobody"
	if by != null:
		var was := by.pos
		by.pos = Vector2(a.mid.x, a.mid.z) + Vector2(3.0, 0.5)
		hears = Says.hush(g, by, Says.act_of(g, by)) + "/" + Says.choose(g, by, 1).text
		by.pos = was
	_ok("%s: at the rite the family (%d) and the others there (%d) speak only from the respectful sets (%s); whoever comes by says nothing (%s)" % [c, family, guests, "nothing else" if other.is_empty() else str(other), hears],
		other.is_empty() and family + guests == a.parts.size() and family + guests > 0 and hears == Says.STILL + "/")

## The day's plan of a funeral says what it is about; the hands of the old are free; nobody smiles at the grave.
static func _bearing(m: Node) -> void:
	var g: Game = m.game
	var f: Festival = g.fest
	var ev: Events = f.events
	var plan := f._plan.duplicate()
	f._plan.clear()
	ev.forced = "funeral:melayu"
	ev.now = {}
	ev.new_day()
	var topics: Array = []
	for e: Array in f._plan:
		var x: Festival.Act = (e[2] as Callable).call()
		topics.append(x.topic if x != null else "none")
	_ok("the day of a funeral: the last walk and the rite are both held as a funeral (%s)" % ", ".join(topics), topics == ["funeral", "funeral"])
	f._plan.assign(plan)
	f.stop_all(true)
	ev.clear()
	var held: Array = []
	var smiles: Array = []
	var posed := 0
	for c: String in Festival.ALL:
		for fem: bool in [false, true]:
			var n := Chars.make(D.COMM_INFO[c]["f" if fem else "m"], 0, 2)
			var r: Anim.Rig = n.get_meta(&"rig")
			for pid in range(1, 40):
				if r.stick != "":
					break
				Chars.set_person(n, pid)
			for anim: String in HANDS:
				for at: float in [0.1, 0.35, 0.6, 0.85]:
					Chars.pose(n, anim, at * float(Chars.anim_info(anim).get("len", 1.0)))
					posed += 1
					if r.stick == "" or r.ids.has(r.stick):
						held.append("%s %s" % [c, anim])
					var mouth := roundi(r.p[Anim.J.EXPR].x)
					if anim in GRAVE_FACE and mouth in [1, 5]:   # (the mouths of happy and of cheer)
						smiles.append("%s %s" % [c, anim])
			n.free()
	_ok("the old put their walking stick by at the bier, with the hoe, at prayer and when they scatter (%d poses; in the hand: %s)" % [posed, str(held) if not held.is_empty() else "never"], held.is_empty() and posed == HANDS.size() * 40)
	_ok("nobody carries, digs, lowers, mourns or beats the gong of a funeral with a smile (%s)" % (str(smiles) if not smiles.is_empty() else "none"), smiles.is_empty())

# ---------- where it is held ----------

## A burial ground of this kind stands (the big town has the Malay and the Chinese one: the others are built).
static func _place(m: Node, id: String) -> Game.Bld:
	var g: Game = m.game
	var b := g.find(id)
	if b == null:
		var at := Demo.spot(g, id)
		b = g.place(id, at.x, at.y)
		if g.works.is_site(b):
			g.works._drop(g.works.job_of(b))
			g._stand(b, false)
		print("BURIAL built %s at %d,%d" % [id, b.i, b.j])
	return b

## The model of a ground as people can stand in it (Solid), read to its end.
static func _solid(m: Node, b: Game.Bld) -> Solid.Grid:
	var grid := Solid.of(b)
	for k in 6000:
		if grid.ready:
			break
		Solid.work(8.0)
		if k % 40 == 39:
			await m.get_tree().process_frame
	return grid

## Can somebody stand at this place of a ground (in its own frame), as the model is drawn: not in the fence or the
## wall, a stone, a shelter, a jar or a tree?
static func _stands(grid: Solid.Grid, id: String, p: Vector2) -> bool:
	return Solid.floor_at(grid, p.x, p.y, Pusara.lift(id, p), 0.12 if id == "kubur_cina" else 0.06) >= 0.0

## The direction toward the camera in the frame of a ground, at this zoom (CamRig.dir).
static func _dir(v: Festival.Venue, zoom: float) -> Vector3:
	var d := Vector3(CamRig.DIR.x, lerpf(CamRig.DIR.y, CamRig.LOW_Y, smoothstep(CamRig.FAR, CamRig.CLOSE, zoom)), CamRig.DIR.z).normalized()
	return Vector3(d.x * cos(v.rot) - d.z * sin(v.rot), d.y, d.x * sin(v.rot) + d.z * cos(v.rot))

## Does something of the model stand between the camera and a point of the ground, so high above it? Something
## with a body: a shelter, a roof, a tree, a stone. A rail of the fence, the bar or the arch of a gate, a thin
## post are passed in less than two tenths of a tile and are not counted.
static func _behind(grid: Solid.Grid, p: Vector2, y: float, dir: Vector3) -> bool:
	var q := Vector3(p.x, y, p.y) + dir * 0.3
	var run := 0
	while q.y < Solid.TALL * Solid.SLICE and q.x >= 0.0 and q.z >= 0.0 and q.x < 3.0 and q.z < 3.0:
		if grid.bits[(int(q.z / Solid.CELL) + Solid.ROUND) * grid.gw + int(q.x / Solid.CELL) + Solid.ROUND] & (1 << int(q.y / Solid.SLICE)):
			run += 1
			if run >= 6:
				return true
		else:
			run = 0
		q += dir * 0.04
	return false

## Is a grave at this place of the ground seen from the camera, far off (the map) and near (as the camera comes for
## an event)? Looked at in five points of the grave, low and at the height of its stone: seen if at most two of the
## ten lines are crossed, from each of the two distances.
static func _seen(grid: Solid.Grid, v: Festival.Venue, p: Vector2) -> bool:
	var sz: Array = Pusara.SIZE[v.b.id]
	for zoom: float in [CamRig.FAR, EventCam.BUILDING]:
		var hid := 0
		for o: Vector2 in [Vector2.ZERO, Vector2(float(sz[0]) * 0.6, 0), Vector2(-float(sz[0]) * 0.6, 0), Vector2(0, float(sz[2]) * 0.6), Vector2(0, -float(sz[1]) * 0.6)]:
			for h: float in [0.09, 0.26]:
				hid += int(_behind(grid, p + o, Pusara.lift(v.b.id, p + o) + h, _dir(v, zoom)))
		if hid > 2:
			return false
	return true

## Marks of a scene in a burial ground that are wrong: [standing in the model or the fence, on a grave, outside
## where nobody can stand, between the camera and the grave `o`, nearer than a step to somebody else].
static func _wrong(f: Festival, grid: Solid.Grid, v: Festival.Venue, marks: Array, o: Vector2, side: Vector2, graves: Array[Rect2]) -> Array:
	var out := [0, 0, 0, 0, 0]
	for i in marks.size():
		var p := Vector2(marks[i]["x"], marks[i]["z"])
		if Rect2(0, 0, 3, 3).has_point(p):
			out[0] += int(not _stands(grid, v.b.id, p))
			for r in graves:
				if r.has_point(p):
					out[1] += 1
					break
		else:
			out[2] += int(p.y < 3.2 or absf(p.x - 1.5) > 1.4 or not f.free_at(v.at(p.x, p.y)))
		out[3] += int(Pusara.in_view(p - o, side))
		for j in i:
			out[4] += int(p.distance_to(Vector2(marks[j]["x"], marks[j]["z"])) < 0.24)
	return out

## Everybody of a scene is sent to their place from outside the ground (or, `home`, from their place to a point
## outside: the villagers as they go about their day, the others as the festival sends them): how many of their ways
## cross the fence anywhere but at the gate, and how many cross a grave or what stands in the ground. Then they are
## put back.
static func _ways(f: Festival, a: FestActs.Scene, from: Vector2, graves: Array[Rect2], home := false) -> Array:
	var v := a.v
	var bl := Pusara.blocks(v.b.id, v.b.lvl, Pusara.turn_of(v.rot))
	bl.append_array(graves)
	var out := [0, 0, 0]
	for p in a.parts:
		if not Rect2(0, 0, 3, 3).has_point(f._local(v, p.goal)):
			continue
		var was := p.u.pos
		var spot := p.goal
		p.u.pos = spot if home else from
		if not home:
			f.send(p, p.goal, v)
		elif p.extra != "":
			f.send(p, from, null)
		else:
			f.g.agents.go(p.u, from)
		var fence := false
		var grave := false
		var last := p.u.pos
		for q in p.u.path:
			var n := maxi(1, int(last.distance_to(q) / 0.04))
			for k in range(1, n + 1):
				var l := f._local(v, last.lerp(q, float(k) / n))
				if not (Rect2(0.05, 0.05, 2.9, 2.9) if home else Rect2(0, 0, 3, 3)).has_point(l):   # (on the lane somebody may cut the corner of the plot by a hand's breadth, outside the wall)
					continue
				if minf(minf(l.x, l.y), minf(3.0 - l.x, 3.0 - l.y)) < 0.2 and not (l.y > 2.5 and absf(l.x - 1.5) < 0.34):
					fence = true
				for r in bl:
					if r.has_point(l) and l.distance_to(f._local(v, spot)) > 0.12:
						grave = true
			last = q
		out[0] += 1
		out[1] += int(fence)
		out[2] += int(grave)
		p.u.pos = was
		p.goal = spot
		p.u.path = PackedVector2Array()
		p.u.pi = 0
		p.mode = Festival.AT
	return out

## The funeral of `c` is held inside its burial ground: the rite `a` has just begun at its grave.
static func _within(m: Node, c: String, a: FestActs.Scene, bur: Burial) -> void:
	var g: Game = m.game
	var f: Festival = g.fest
	var ev: Events = f.events
	var v := a.v
	var id := v.b.id
	var grid: Solid.Grid = await _solid(m, v.b)
	var e := bur.grave
	var o := f._local(v, Vector2(e[1], e[2]))
	var k := ev.place_of(e, v)
	_ok("%s: the new grave is dug inside the burial ground (%s, level %d): at its place %d of %d, %.2f, %.2f from its corner; free ground there, and seen from the camera (%s)" % [c, id, v.b.lvl, k + 1, (Pusara.PLACES[id] as Array).size(), o.x, o.y, "seen" if _seen(grid, v, o) else "hidden"],
		k >= 0 and Rect2(0.2, 0.2, 2.6, 2.6).has_point(o) and _stands(grid, id, o) and _seen(grid, v, o))
	# the six at the grave are the first six marks: who leads the prayers, the two who dig, who lets earth fall, two of the family
	var six := 0
	var hid := 0
	var far := 0.0
	for i in mini(6, a.marks.size()):
		var p := Vector2(a.marks[i]["x"], a.marks[i]["z"])
		six += int(Rect2(0, 0, 3, 3).has_point(p))
		hid += int(Solid.hides(grid, p.x, p.y, Pusara.lift(id, p), _dir(v, CamRig.CLOSE)))
		far = maxf(far, p.distance_to(o))
	var roles := 0
	for mk: Array in bur.marks:
		roles += int(Rect2(0, 0, 3, 3).has_point(f._local(v, mk[0])) and (mk[0] as Vector2).distance_to(Vector2(e[1], e[2])) < 0.95)
	var out := 0
	for mk: Dictionary in a.marks:
		out += int(not Rect2(0, 0, 3, 3).has_point(Vector2(mk["x"], mk["z"])))
	var w: Array = _wrong(f, grid, v, a.marks, o, bur.side, ev.in_ground(v))
	_ok("%s: who leads the prayers, the two who dig, who lets earth fall and the family stand inside, at the grave (%d of 6 inside, the furthest %.2f from it, %d of them behind something; %d of 3 at work beside it); %d more stand at the gate outside" % [c, six, far, hid, roles, out],
		six == 6 and far < 1.75 and hid == 0 and roles == 3 and a.marks.size() >= 11)
	_ok("%s: nobody stands in a stone, a shelter, a tree or the fence (%d), on a grave (%d), where there is no standing outside (%d), between the camera and the grave (%d), or in somebody else (%d); %d places" % [c, w[0], w[1], w[2], w[3], w[4], a.marks.size()],
		w == [0, 0, 0, 0, 0])
	# what waits beside the grave, and the heap of earth: on free ground inside
	var beside := 0
	var lies := Rect2(o + bur.rest - (Vector2(0.28, 0.13) if bur.across else Vector2(0.13, 0.28)), Vector2(0.56, 0.26) if bur.across else Vector2(0.26, 0.56))
	if Burial.PIT.has(c):   # (an urn, a jar)
		lies = Rect2(o + bur.rest - Vector2(0.1, 0.1), Vector2(0.2, 0.2))
	var heap := Rect2(o + bur.heap - Vector2(0.15, 0.15) * bur.heap_k, Vector2(0.3, 0.3) * bur.heap_k)
	for r: Rect2 in [lies, heap]:
		var free := Rect2(0.2, 0.2, 2.6, 2.6).encloses(r)
		for q: Vector2 in [r.get_center(), r.position, r.end, Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.position.y)]:
			free = free and _stands(grid, id, q)
		for o2 in ev.in_ground(v, e):
			free = free and not o2.intersects(r)
		beside += int(free)
	_ok("%s: what is laid to rest waits by the grave (%s from it%s) and the earth is heaped by it (%s from it), each on free ground inside, not on another grave, and not on one another" % [c, bur.rest, ", lying across" if bur.across else "", bur.heap],
		beside == 2 and not lies.intersects(heap) and bur.rest.length() < 0.9 and bur.heap.length() < 1.0)
	# the procession: in by the gate and up the path
	var walk := ev.last_walk() as FestActs.March
	var inside := 0
	var off := 0
	for q in walk.line:
		var l := f._local(v, q)
		if Rect2(-0.05, -0.05, 3.1, 3.1).has_point(l):
			inside += 1
			off += int(absf(l.x - 1.5) > 0.22)
	var head := f._local(v, walk.line[walk.line.size() - 1])
	var door := f._local(v, g.door(v.b))
	_ok("%s: the procession comes in by the gate (%.2f, %.2f) and walks up the path to %.2f, %.2f (%d points of its way inside, %d of them off the path)" % [c, door.x, door.y, head.x, head.y, inside, off],
		inside >= 3 and off == 0 and head.y < 2.0 and absf(door.x - 1.5) < 0.1 and door.y > 3.0)
	# everybody of the rite, sent from the house of the dead: in by the gate, and round the graves
	var ways: Array = _ways(f, a, walk.line[0], ev.in_ground(v, e))
	_ok("%s: %d people of the rite sent from the house: %d ways through the fence, %d across a grave or what stands in the ground" % [c, ways[0], ways[1], ways[2]], ways[0] >= 6 and ways[1] == 0 and ways[2] == 0)
	var back: Array = _ways(f, a, walk.line[0], ev.in_ground(v), true)
	_ok("%s: afterwards they go home by the gate too: %d people, %d ways through the fence, %d across a grave (the new one among them) or what stands in the ground" % [c, back[0], back[1], back[2]], back[0] >= 6 and back[1] == 0 and back[2] == 0)

## The later visit of the family to the newest grave of `c`, the graves of an older save, a full ground, and the
## ground turned the four ways.
static func _later(m: Node, c: String) -> void:
	var g: Game = m.game
	var f: Festival = g.fest
	var ev: Events = f.events
	var b := g.find(D.GRAVE_OF[c])
	var id := b.id
	var v := f.of(b)
	var pl: Array = Pusara.PLACES[id]
	var grid: Solid.Grid = await _solid(m, b)
	f.stop_all(true)
	# an older save: three graves in the row along the fence outside, one of another community far off
	var far_off := ev.edge(g.door(b) + Vector2(9, 9))
	var other: String = Festival.ALL[(Festival.ALL.find(c) + 1) % 5]
	var keep := {"graves": [[c, v.at(3.5, 0.4).x, v.at(3.5, 0.4).y, v.rot, 3], [c, v.at(3.5, 0.95).x, v.at(3.5, 0.95).y, v.rot, 5], [c, v.at(-0.5, 0.4).x, v.at(-0.5, 0.4).y, v.rot, 9]]}
	ev.load_from(JSON.parse_string(JSON.stringify(keep)))
	var at_place := 0
	var in_order := true
	for k in ev.graves.size():
		at_place += int(ev.place_of(ev.graves[k], v) == k)
		in_order = in_order and int(ev.graves[k][4]) == [3, 5, 9][k]
	ev._show()
	var shown := 0
	for q in ev._nodes:
		shown += int(q.visible)
	_ok("%s: a save with three graves beside the fence: after loading they lie inside, at the first three places, in their order, and are seen (%d graves, %d at their place, %d seen)" % [c, ev.graves.size(), at_place, shown],
		ev.graves.size() == 3 and at_place == 3 and in_order and shown == 3)
	# the visit to the newest of them
	var vis := ev.visitors(c) as FestActs.Scene
	var o := f._local(v, Vector2(ev.graves[-1][1], ev.graves[-1][2]))
	if vis != null:
		f.snap_for = 4
		f.run(vis, "main")
		await _frames(m, 6)
	var in_it := vis != null and vis.v.b == b   # (held in the ground: else there is nothing of it to look at)
	var w: Array = _wrong(f, grid, v, vis.marks, o, Pusara.near(Pusara.turn_of(v.rot)), ev.in_ground(v)) if in_it else [9]
	var ways: Array = _ways(f, vis, g.door(b) + Vector2(0.5, 3.0), ev.in_ground(v)) if in_it else [0, 9, 9]
	var near := 9.0
	if vis != null:
		near = 0.0
		for mk: Dictionary in vis.marks:
			near = maxf(near, Vector2(mk["x"], mk["z"]).distance_to(o))
	_ok("%s: the family's later visit is inside the ground, at the grave (%d people, the furthest %.2f from it; wrong places %s; %d ways through the fence, %d across a grave)" % [c, vis.parts.size() if vis != null else 0, near, str(w), ways[1], ways[2]],
		vis != null and vis.v.b == b and vis.parts.size() >= 2 and near < 1.3 and w == [0, 0, 0, 0, 0] and ways[1] == 0 and ways[2] == 0)
	if vis != null:
		f._close(vis)
	# every place taken: the oldest grave gives up its own, and there are never more graves than places
	ev.clear()
	var day := g.day
	for k in pl.size():
		ev.graves.append([c, v.at(pl[k][0], pl[k][1]).x, v.at(pl[k][0], pl[k][1]).y, v.rot, day - 60 + k])
	ev._stones()
	var a: FestActs.Scene = await _begin(m, c)
	var mine := 0
	var oldest := false
	for e: Array in ev.graves:
		mine += int(str(e[0]) == c)
		oldest = oldest or int(e[4]) == day - 60
	var e2: Array = ev.graves[-1]
	var o2 := f._local(v, Vector2(e2[1], e2[2]))
	var w2: Array = _wrong(f, grid, v, a.marks, o2, ev.burial.side, ev.in_ground(v)) if a != null and ev.burial != null and a.v.b == b else [9]
	var inside2 := 0
	for mk: Dictionary in (a.marks if a != null else []):
		inside2 += int(Rect2(0, 0, 3, 3).has_point(Vector2(mk["x"], mk["z"])))
	_ok("%s: with all %d places taken the next grave takes the place of the oldest (place %d), whose stone is gone: %d graves; among the stones %d of %d stand inside, the others at the gate, wrong places %s" % [c, pl.size(), ev.place_of(e2, v) + 1, mine, inside2, a.marks.size() if a != null else 0, str(w2)],
		a != null and mine == pl.size() and not oldest and ev.place_of(e2, v) == 0 and int(e2[4]) == day and w2 == [0, 0, 0, 0, 0] and inside2 >= 6)
	if a != null:
		f._close(a)
	f.stop_all(true)
	# turned the four ways: the graves go along; a burial at every place, the ground full, has everybody on free
	# ground and nobody before the grave; and no tree stands before a place
	var rows: Array = []
	var all_well := true
	var built := b.turn
	for step in 4:
		var turn := (built + 1 + step) % 4   # (the last is the way it was built)
		var moved := g.move(b, b.i, b.j, turn)
		ev.settle()
		v = f.of(b)
		grid = await _solid(m, b)
		var along := 0
		for e: Array in ev.graves:
			along += int(str(e[0]) == c and ev.place_of(e, v) >= 0)
		var bad_marks := 0
		var seen := 0
		var free := 0
		var six_seen := 0
		for k in pl.size():
			var p := Vector2(pl[k][0], pl[k][1])
			var others: Array[Rect2] = []
			for q in pl.size():
				if q != k:
					others.append(Pusara.grave_rect(id, Vector2(pl[q][0], pl[q][1])).grow(0.03))
			var d := Pusara.plan(id, b.lvl, turn, p, others, [], 7, func(q: Vector2) -> bool: return f.free_at(v.at(q.x, q.y)), Burial.PIT.get(c, Vector2.ONE), grid)
			var marks: Array = []
			for slot: String in Pusara.SPOTS:
				marks.append({"x": (d[slot] as Vector2).x, "z": (d[slot] as Vector2).y})
				six_seen += int(not Solid.hides(grid, (d[slot] as Vector2).x, (d[slot] as Vector2).y, Pusara.lift(id, d[slot]), _dir(v, CamRig.CLOSE)))
			for q: Vector2 in d["rows"]:
				marks.append({"x": q.x, "z": q.y})
			var w3: Array = _wrong(f, grid, v, marks, p, d["side"], others)
			bad_marks += int(w3[0]) + int(w3[1]) + int(w3[2]) + int(w3[3]) + int(w3[4]) + int(marks.size() < 9)
			var corners_free := _stands(grid, id, p)
			var r := Pusara.grave_rect(id, p).grow(-0.03)
			for q: Vector2 in [r.position, r.end, Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.position.y)]:
				corners_free = corners_free and _stands(grid, id, q)
			free += int(corners_free)
			seen += int(_seen(grid, v, p))
		var first: int = Pusara.order(id, turn, grid)[0]
		var first_seen := _seen(grid, v, Vector2(pl[first][0], pl[first][1]))
		rows.append("turn %d: %d of %d graves went along, %d places free ground, %d seen from the camera (the first taken, place %d: %s), %d of %d at the graves seen, %d wrong standing places" % [turn, along, pl.size(), free, seen, first + 1, "seen" if first_seen else "hidden", six_seen, pl.size() * 6, bad_marks])
		all_well = all_well and moved and along == pl.size() and free == pl.size() and bad_marks == 0 and seen >= pl.size() - 2 and first_seen
	for r: String in rows:
		print("  BURIAL %s %s" % [c, r])
	_ok("%s: turned the four ways the graves go along with the ground, every place is free ground, at a burial at any place of the full ground everybody has room, the place taken first is seen from the camera and at most two others are behind the ground's shelter" % c, all_well)
	ev.clear()

## Where no burial ground is built the old rule holds: the edge of the forest, or the water for the ashes; and such
## a grave stays where it is when the game is opened again.
static func _open_ground(m: Node) -> void:
	var g: Game = m.game
	var f: Festival = g.fest
	var ev: Events = f.events
	for c: String in ["india", "kadazan", "iban"]:
		if g.find(D.GRAVE_OF[c]) != null:
			continue
		f.stop_all(true)
		ev.clear()
		var to: Array = ev._ground(c)
		var a: FestActs.Scene = await _begin(m, c)
		var e: Array = ev.graves[-1] if not ev.graves.is_empty() else [c, 0.0, 0.0, 0.0, 0]
		var at := Vector2(e[1], e[2])
		var keep: Variant = JSON.parse_string(JSON.stringify(ev.save()))
		f.stop_all(true)
		ev.load_from(keep)
		var stays := ev.graves.size() == 1 and Vector2(ev.graves[0][1], ev.graves[0][2]).is_equal_approx(at)
		_ok("%s has no burial ground: the grave is %s as before, on open ground, and stays there when the game is opened again" % [c, "at the water" if ev._by_water(at) else "at the edge of the forest"],
			to[0] == null and a != null and a.v.b == null and at.distance_to(to[1]) < 0.01 and g.occ.get(Vector2i(floori(at.x), floori(at.y))) == null and (c != "india" or ev._by_water(at)) and stays)
	f.stop_all(true)
	ev.clear()

static func check(m: Node) -> void:
	var g: Game = m.game
	var f: Festival = g.fest
	var ev: Events = f.events
	_bad = []
	if DisplayServer.get_name() != "headless" and m.arg("shot") != "" and m.arg("pick") != "":
		if m.arg("inside") != "":
			await _film_in(m, m.arg("pick"))
		else:
			await _film(m, m.arg("pick"))
		return
	f.stop_all(true)
	ev.clear()
	_bearing(m)
	for c: String in Festival.ALL:   # as the town stands: the Malay and the Chinese have their grounds, the others not
		await _steps(m, c)
	var pace := g.sky.speed   # the clock stands still for what follows: it takes many frames, and a new day would begin a funeral of its own
	g.sky.speed = 0.0
	await _open_ground(m)
	# every community with its own burial ground: the three that had none lay their dead inside it now
	f.stop_all(true)
	ev.clear()
	for id: String in D.GRAVES:
		_place(m, id)
	for c: String in ["india", "kadazan", "iban"]:
		await _steps(m, c)
	for c: String in Festival.ALL:
		await _later(m, c)
	f.stop_all(true)
	ev.clear()
	g.sky.speed = pace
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
