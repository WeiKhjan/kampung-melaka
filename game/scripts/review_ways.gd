class_name ReviewWays
extends RefCounted
## What stands in the way of somebody who walks. (Command line only.)
##
## Pictures: --ways=seen[:<how many places>[:<zoom,zoom...>[:<turn,turn...>]]] with --shot: whoever is walked, in red, among the trees: how
##           much of them is to be seen at each place, and a picture of the worst.
##           --check=ways --only=feasts[:<id,id...>]  how people stand at each feast (no picture)
##           --ways=plot | mat | banner[:<how near>] | wall | pole | rain   a plot chosen with people standing on it; the evening lesson on its
##           mat; the Palace's banner close by, the wall of its gate, a pole of a feast with somebody before it; a night of rain

static var _bad := 0

static func _ok(what: String, good: bool, more := "") -> void:
	print("WAYS %s: %s%s" % [what, "yes" if good else "NO", (", " + more) if more != "" else ""])
	if not good:
		_bad += 1
		print("bad: %s %s" % [what, more])

static func _wait(m: Node, secs: float) -> void:
	await ReviewWet._wait(m, secs)

static func check(m: Node) -> void:
	_bad = 0
	if m.arg("only") != "":   # (--only=feasts:theemithi: one of the measurements below, without a screen)
		print("WAYS %d grown people, %d others" % [m.game.agents.folk.size(), m.game.agents.kin.size()])
		await look(m, m.arg("only"))
		return
	var g: Game = m.game
	g.peace = true
	g.raid_cd = 99999.0
	g.tiger_cd = 99999.0
	g.kancil_cd = 99999.0
	m.moments.on = false
	m.ui.tutor.stop()
	m.ui.close_sheet()
	if g.terrain.outland != null:
		g.terrain.outland.finish()
	Prefs.told_eyes = true
	Prefs.tutor_me = -1
	ReviewWet.hold(g, 0.2, 0.0, 0.0)
	g.fest.stop_all(true)
	await _wait(m, 1.0)
	while not Solid._busy.is_empty() or not Solid._later.is_empty():
		Solid.work(50.0)
	await _crowns(m)
	_rain(m)
	_plot(m)
	_grass(m)
	await _walls(m)
	await _brushing(m)
	await _poles(m)
	_places(m)
	print("WAYS all well" if _bad == 0 else "WAYS %d things wrong" % _bad)

## Under the trees, from as far as one can walk and from close by, the view turned: nothing is left standing before them.
static func _crowns(m: Node) -> void:
	var u: Agents.Unit = ReviewEyes._one(m)
	ReviewEyes.begin(m, u, false)
	var n := 0
	var hid := PackedStringArray()
	for turn: float in [0.0, 120.0]:
		CamRig.spin = deg_to_rad(turn)
		for z: float in [WalkCam.FAR, 3.6]:
			for p: Vector2 in wooded(m, 6):
				m.rig.zoom = z
				m.walk._glide = false
				ReviewEyes.put(m, p, 30.0)
				await _wait(m, 1.0)
				n += 1
				var what: String = m.walk.through.in_front(u.node.global_position)
				if what != "":
					hid.append("%s turned %.0f from %.1f: %s" % [p, turn, z, what])
	CamRig.spin = 0.0
	_ok("whoever is walked is seen under the trees", n >= 12 and hid.is_empty(), "%d looks; %s" % [n, "; ".join(hid.slice(0, 4))])
	m.walk.close()

static func _rain(m: Node) -> void:
	var g: Game = m.game
	var light := func(t: float, rain: float) -> float:
		ReviewWet.hold(g, t, rain, rain)
		g.sky._flash = 0.0
		g.sky.apply(0.0)
		return g.sky.env.ambient_light_energy * g.sky.env.ambient_light_color.get_luminance() + g.sky.sun.light_energy * g.sky.sun.light_color.get_luminance() * 0.5
	var dry: float = light.call(0.78, 0.0)
	var wet: float = light.call(0.78, 1.0)
	var day: float = light.call(0.27, 1.0)
	ReviewWet.hold(g, 0.2, 0.0, 0.0)
	g.sky.apply(0.0)
	_ok("a night of rain has a little light, and is no day", wet > dry * 0.9 and wet < dry * 1.3, "dry night %.2f, rain at night %.2f, rain by day %.2f" % [dry, wet, day])

static func _plot(m: Node) -> void:
	var ui: UI = m.ui
	var g: Game = m.game
	ui.start_place("rumah")
	var free := Vector2i(-1, -1)
	for p: Vector2 in places(m, 3):
		if g.can_place("rumah", int(p.x), int(p.y)) == "":
			free = Vector2i(p.floor())
			break
	var said := []
	var good := free.x >= 0
	for on: Vector2i in [free, Vector2i(g.find("istana").i, g.find("istana").j)]:
		ui.placing["i"] = on.x
		ui.placing["j"] = on.y
		ui._update_ghost()
		ui._process(0.0167)
		var fill: StandardMaterial3D = ui.ghost_tile.material_override
		var edge: StandardMaterial3D = ui.ghost_edge.material_override if "ghost_edge" in ui else fill
		var high: float = ui.ghost_tile.global_position.y
		said.append("%s: over everything %s, its edge %s, %.3f above the ground" % ["free" if on == free else "taken", fill.no_depth_test, edge.no_depth_test, high])
		good = good and not fill.no_depth_test and edge.no_depth_test == (on != free) and high > 0.03 and high < 0.08
	ui.cancel_place()
	_ok("the plot in hand lies on the ground", good, "; ".join(said))

## A mat is laid out: nothing grows through it, and when it is taken away all of it stands again.
static func _grass(m: Node) -> void:
	var g: Game = m.game
	var t: Terrain = g.terrain
	var a: Festival.Act = g.fest.nights.mengaji()
	if a == null:
		_ok("the evening lesson could be held", false)
		return
	var before := t._aside.size()
	g.fest.run(a, "main")
	var mat: MeshInstance3D = null
	for p: Node in a.props:
		if mat == null and p is MeshInstance3D and (p as MeshInstance3D).mesh.get_aabb().size.y < 0.1 and (p as MeshInstance3D).mesh.get_aabb().size.x > 0.6:
			mat = p
	if mat == null:
		_ok("the school has a mat", false)
		return
	var box := mat.mesh.get_aabb()
	var up := 0
	var all := 0
	for j in range(-2, 3):
		for i in range(-2, 3):
			for e: Array in t.tufts.get((int(mat.position.z) + j) * Terrain.N + int(mat.position.x) + i, []):
				var xf: Transform3D = e[2]
				var q := mat.transform.affine_inverse() * xf.origin
				if absf(q.x) < box.size.x * 0.5 and absf(q.z) < box.size.z * 0.5 and not str(t._names[e[0]]) in ["pebbles", "shells", "frond", "husk"]:
					all += 1
					up += int(not t._aside.has(e) and not t._hidden.has((int(mat.position.z) + j) * Terrain.N + int(mat.position.x) + i))
	var lawn := 0
	var flat := 0
	if t.turf != null and t.turf.mi != null:
		for q in t.turf._xf.size():
			var l: Vector3 = mat.transform.affine_inverse() * (t.turf._xf[q] as Transform3D).origin
			if absf(l.x) < box.size.x * 0.5 and absf(l.z) < box.size.z * 0.5 and (t.turf._tint[q] as Color).a > 0.5:
				lawn += 1
				flat += int(t.turf._mats.get(q, 0) > 0)
	g.fest.stop_all(true)
	mat.queue_free()
	if mat.has_meta("spread"):
		Turf.take_up(t, mat)
	var left := t._aside.size() - before
	_ok("no grass comes through a mat", up == 0 and flat == lawn and left == 0 and all + lawn > 0, "%d of %d plants stand on it, %d of %d patches of lawn are flat; %d still gone when it is taken away" % [up, all, flat, lawn, left])

# ---------- on foot ----------

## The stick held this way over the land for so long, without waiting for the clock. each: called every step.
static func _steer(m: Node, way: Vector2, secs: float, each := Callable()) -> void:
	var w: Walk = m.walk
	var ag: Agents = m.game.agents
	for k in int(secs / 0.05):
		var x := CamRig.flat(Vector2(0.70711, -0.70711))   # where the stick leads to the right, and where down
		var y := CamRig.flat(Vector2(0.70711, 0.70711))
		w._joy_v = Vector2(way.dot(x), way.dot(y))
		w._drive(w.who, 0.05)
		ag._place(w.who)
		ElbowRoom.tick(ag, 0.05)
		if Eyes.on:
			w.eyes._live(0.05)
			w.eyes.place(m.rig.cam)
		if each.is_valid():
			each.call()
	w._joy_v = Vector2.ZERO

static func _eye() -> Vector2:
	return Vector2(Eyes.at.x, Eyes.at.z)

## Straight at a wall, and along it.
static func _walls(m: Node) -> void:
	var ist: Game.Bld = m.game.find("istana")
	var u: Agents.Unit = ReviewEyes._one(m)
	ReviewEyes.begin(m, u, true)
	await _wait(m, 1.0)
	# a stretch of wall with open ground before it
	var at := Vector2.INF
	var to := Vector2.ZERO
	for b: Game.Bld in [ist] + m.game.blds:
		if b.id in ["jalan", "sawah"] or at != Vector2.INF:
			continue
		for side: Vector2 in [Vector2(0, 1), Vector2(1, 0), Vector2(-1, 0), Vector2(0, -1)]:
			var half := b.plan() * 0.5
			var l := half + side * (half + Vector2(0.5, 0.5))
			var n := (_land(b, half + side) - _land(b, half)).normalized()
			var p := _land(b, l)
			var along := n.orthogonal()
			var bare := true
			for q: float in [-1.0, -0.6, -0.3, 0.0, 0.3, 0.6, 1.0]:
				bare = bare and m.walk.stand(p + along * q, 0.0) >= -0.5 and m.walk.stand(p + along * q - n * 0.25, 0.0) >= -0.5 and _first_wall(m, p + along * q, -n) < 0.9 and absf(_first_wall(m, p + along * q, -n) - _first_wall(m, p, -n)) < 0.06
			if bare:
				at = p
				to = -n
				break
	if at == Vector2.INF:
		_ok("a wall to walk against was found", false)
		return
	ReviewEyes.put(m, at, rad_to_deg(atan2(to.x, to.y)))
	_steer(m, to, 3.0)
	var eye := _first_wall(m, _eye(), to)
	_ok("a wall before the eyes is not the whole picture", eye > 0.2 and eye < 0.5, "%.2f tiles from it" % eye)
	ReviewEyes.put(m, at, rad_to_deg(atan2(to.x, to.y)))
	var along := to.orthogonal()
	_steer(m, (to + along * 0.45).normalized(), 2.0)
	var far := (u.pos - at).dot(along)
	_ok("one slides along a wall", far > 0.5, "%.2f tiles in two seconds, leaning on it" % far)
	m.walk.close()

static func _first_wall(m: Node, p: Vector2, d: Vector2) -> float:
	for k in 60:
		if m.walk.stand(p + d * k * 0.02, 0.0) < -0.5:
			return k * 0.02
	return 9.0

## Right through people who stand close together.
static func _brushing(m: Node) -> void:
	var g: Game = m.game
	var at := Vector2.INF
	for p: Vector2 in places(m, 3):
		if Rect2(4, 4, Terrain.N - 8, Terrain.N - 8).has_point(p) and range(-4, 5).all(func(k: int) -> bool: return m.walk.stand(p + Vector2(k * 0.5, 0), 0.0) >= -0.5 and g.terrain.clear_at(p + Vector2(k * 0.5, 0), 0.4)) and _free_round(m, p):
			at = p
			break
	var u: Agents.Unit = ReviewEyes._one(m)
	ReviewEyes.begin(m, u, true)
	await _wait(m, 1.0)
	var us: Array = []
	for o: Agents.Unit in g.agents.folk:
		if o != u and us.size() < 9 and o.director == null and o.ill <= 0.0 and not o.led and o.ride == null:
			o.director = m
			g.agents._held(o)
			o.node.visible = true
			o.path = PackedVector2Array()
			o.seat = ""
			o.lift = 0.0
			o.sl = 0.0
			o.pos = at + Vector2(0.42 * (us.size() % 3 - 1), 0.4 * (floorf(us.size() / 3.0) - 1.0))
			o.anim = "idle"
			g.agents._place(o)
			us.append(o)
	var near := [9.0, 0.0]
	for free: bool in [true, false]:
		ReviewEyes.put(m, at + Vector2(-1.6, 0.03 if not free else 1.9), 90.0)
		m.rig.target = Vector3(at.x, 0, at.y)
		g.agents._near_at = at
		g.agents._near_r = 30.0
		ElbowRoom._till = 0.0
		var t := [0.0]
		var from := u.pos.x
		_steer(m, Vector2(1, 0), 9.0, func() -> void:
			if u.pos.x - from < 3.0:
				t[0] += 0.05
				if not free:
					for o: Agents.Unit in us:
						var h := ElbowRoom.head(o.node, o.node.get_meta(&"rig"))
						near[0] = minf(near[0], Vector2(h.x, h.z).distance_to(_eye())))
		if free:
			near[1] = t[0]
		else:
			_ok("people make way for whoever is walked through them", near[0] > 0.17, "no head nearer to the eyes than %.2f" % near[0])
			_ok("...one feels them, and comes through", t[0] > near[1] * 1.15 and t[0] < 8.5, "%.1f seconds, %.1f without them" % [t[0], near[1]])
	for o: Agents.Unit in us:
		o.director = null
		g.agents._held(o)
	m.walk.close()

static func _free_round(m: Node, p: Vector2) -> bool:
	for j in range(-2, 4):
		for i in range(-3, 4):
			if m.game.occ.has(Vector2i(p.floor()) + Vector2i(i, j)) or m.walk.stand(p + Vector2(i, j), 0.0) < -0.5:
				return false
	return true

## The poles of a feast: nobody's hat in one, and whoever is walked goes round.
static func _poles(m: Node) -> void:
	var g: Game = m.game
	_begin(m, "raya", 0.3)
	ReviewClose.run(m, 0.5)
	for k in 400:
		Posts.of_feast(g.fest, Vector2(Terrain.N, Terrain.N) * 0.5, 99.0)
		Posts.read()
	var l: Array = Posts.of_feast(g.fest, Vector2(Terrain.N, Terrain.N) * 0.5, 99.0)
	g.fest.acts.map(func(a: Festival.Act) -> void: a.until = 0.0)
	var u: Agents.Unit = ReviewEyes._one(m)
	ReviewEyes.begin(m, u, false)
	await _wait(m, 1.0)
	var n := 0
	var deep := 0.0
	var bare := 0.0
	var least := 9.0
	var stuck := 0
	for e: Array in l:
		var p: Vector2 = e[0]
		if n >= 8 or m.walk._room(p + Vector2(0.7, 0.02), Vector2(-1, 0), 0.0) < -0.5 or m.walk._room(p - Vector2(0.7, 0.02), Vector2(-1, 0), 0.0) < -0.5 or m.walk.stand(p + Vector2(0.1, 0.1), 0.0) < -0.5:
			continue
		n += 1
		ReviewEyes.put(m, p + Vector2(0.06, 0.05), 30.0)
		m.rig.target = Vector3(p.x, 0, p.y)
		g.agents._near_at = p
		g.agents._near_r = 30.0
		ElbowRoom._till = 0.0
		for k in 12:
			g.agents._place(u)
			ElbowRoom.tick(g.agents, 0.05)
		var h := ElbowRoom.head(u.node, u.node.get_meta(&"rig"))
		var want: float = ElbowRoom.clear(u, e[1]) - ElbowRoom.SPARE
		deep = maxf(deep, want - Vector2(h.x, h.z).distance_to(p))
		bare = maxf(bare, want - (Vector2(h.x, h.z) - u.sep).distance_to(p))
		ReviewEyes.put(m, p + Vector2(0.7, 0.02), 30.0)
		m.walk._poles_t = 0.0
		var near := [9.0]
		_steer(m, Vector2(-1, 0), 2.5, func() -> void: near[0] = minf(near[0], u.pos.distance_to(p)))
		least = minf(least, near[0])
		if u.pos.x > p.x - 0.2:
			stuck += 1
			print("  held at the pole %s (%.2f thick), by %s" % [p, e[1], u.pos])
	_ok("no head is in a pole of the feast", n >= 3 and deep < 0.06, "%d poles of %d; at most %.2f in it, %.2f without making way" % [n, l.size(), deep, bare])
	_ok("whoever is walked goes round it", n >= 3 and least > 0.1 and stuck == 0, "never nearer than %.2f, stuck at %d" % [least, stuck])
	m.walk.close()
	g.fest.stop_all(true)

## The walk over the embers with as many looking on as ever come: each has room, and nobody is in a shrub, a wall or a pole.
static func _places(m: Node) -> void:
	_begin(m, "theemithi", 0.42)
	var g: Game = m.game
	ReviewClose.run(m, 60.0)
	var said := PackedStringArray()
	var all := 0
	var close := 0
	var bad := 0
	for e: Array in _lookers(g):
		var got: PackedVector2Array = e[1]
		for p in got:
			var next := 9.0
			for q in got + e[0].marks:
				if q != p:
					next = minf(next, q.distance_to(p))
			all += 1
			close += int(next < 0.48)
			var what := shrub(g, p)
			if what == "" and g.terrain.bars(p, 0.1).size() > 0:
				what = "something that stands there"
			if what != "":
				bad += 1
				said.append("in %s" % what)
	g.fest.stop_all(true)
	g.fest.forced = ""
	_ok("who looks on at a feast has room and stands in no shrub", all >= 8 and close == 0 and bad == 0, "%d places, %d of them too near to somebody; %s" % [all, close, ", ".join(said.slice(0, 6))])

## As many looking on at every scene as ever come: [[the scene, their places, who], ...]
static func _lookers(g: Game) -> Array:
	var crowd: Crowd = g.agents.crowd
	crowd._t = 0.0
	crowd.tick(0.1)
	var out: Array = []
	var free: Array = g.agents.folk.filter(func(u: Agents.Unit) -> bool: return u.director == null and u.ill <= 0.0)
	for s: Crowd.Show in crowd.shows:
		if s.moving:
			continue
		s.seats.clear()
		var who: Array = []
		var got := PackedVector2Array()
		for k in mini(Crowd.ROOM + Crowd.KIDS, free.size()):
			var p := crowd.place(s, free[k])
			if p != Vector2.INF:
				s.seats.append(p)
				got.append(p)
				who.append(free[k])
		out.append([s, got, who])
	return out

static func look(m: Node, list: String) -> void:
	var q := list.split(":")
	m.moments.on = false
	m.ui.close_sheet()
	m.game.peace = true
	match q[0]:
		"seen":
			await _seen(m, int(q[1]) if q.size() > 1 else 20, q[2] if q.size() > 2 else "3.6,6,9", q[3] if q.size() > 3 else "0,120")
		"plot", "mat", "banner", "wall", "pole", "rain":
			await _picture(m, q[0], float(q[1]) if q.size() > 1 else 0.0)
		"feast":
			await _feast_picture(m, q[1], float(q[2]), float(q[3]) if q.size() > 3 else 25.0)
		"spot":   # somebody walked just there: spot:x:z:zoom
			ReviewWet.hold(m.game, float(m.arg("t", "0.2")), 0.0, 0.0)
			m.ui.visible = false
			m.walk.visible = false
			await _at(m, Vector2(float(q[1]), float(q[2])), Vector2.ZERO, false)
			m.rig.zoom = float(q[3])
			await _wait(m, 1.5)
			await _shoot(m)
		"cost":   # what keeping apart costs for one picture, at the embers with everybody there
			_begin(m, "theemithi", 0.42)
			ReviewClose.run(m, 40.0)
			for e: Array in _lookers(m.game):
				m.rig.target = Vector3(e[0].c.x, 0, e[0].c.y)
			var ag: Agents = m.game.agents
			m.rig.zoom = 6.0
			ag._near_at = Vector2(m.rig.target.x, m.rig.target.z)
			ag._near_r = 9.0
			for turn in 3:
				var t0 := Time.get_ticks_usec()
				for k in 600:
					ElbowRoom.tick(ag, 1.0 / 60.0)
				var each := (Time.get_ticks_usec() - t0) / 600.0
				t0 = Time.get_ticks_usec()
				for k in 60:
					ag.crowd.tick(1.0)
				print("WAYS cost: heads apart %.0f us for a picture (%d people near), the scenes %.0f us a second" % [each, ElbowRoom._who.size(), (Time.get_ticks_usec() - t0) / 60.0])
		"feasts":
			await _feasts(m, q[1] if q.size() > 1 else "")

## How people stand at each feast: who stands in a shrub, a fence or a wall, and how near they are to one another.
##   returns {"n": looks at somebody, "in": how many of them in something, "tight": nearer than TIGHT to two others or more, "most": the most within a tile}
const TIGHT := 0.34

static func standing(g: Game) -> Array:
	var out: Array = []
	var ask := func(u: Agents.Unit, a: Festival.Act) -> void:
		if u.gone or u.animal or not is_instance_valid(u.node) or not u.node.visible or u.aboard or u.afloat or u.lying or not u.path.is_empty() and u.pi < u.path.size() or g.is_solid(Vector2i(u.pos.floor())):
			return
		out.append([u, a])
	var seen := {}
	for a: Festival.Act in g.fest.acts:
		for p: Festival.Part in a.parts:
			if p.mode == Festival.AT and not seen.has(p.u):
				seen[p.u] = true
				ask.call(p.u, a)
	for l: Array in g.agents._everyone:
		for u: Agents.Unit in l:
			if not seen.has(u) and u.state in ["look", "idle", "chat", "play", "watch"] and u.director == null:
				ask.call(u, null)
	return out

## What of the height of a shrub grows where somebody stands.
static func shrub(g: Game, p: Vector2) -> String:
	var t: Terrain = g.terrain
	for j in range(-1, 2):
		for i in range(-1, 2):
			var c := (int(p.y) + j) * Terrain.N + int(p.x) + i
			if t._hidden.has(c):
				continue
			for e: Array in t.tufts.get(c, []):
				var kind := str(t._names.get(e[0], ""))
				var xf: Transform3D = e[2]
				if kind in ["bush", "flower", "fern", "pitcher", "pandan"] and not t._aside.has(e) and not t._aside.has(xf) and Vector2(xf.origin.x, xf.origin.z).distance_to(p) < 0.2:
					return kind
	return ""

## Parts of a scene who stand in the walls of another building.
static func walled(g: Game) -> Array:
	var out: Array = []
	for a: Festival.Act in g.fest.acts:
		if a is FestActs.Scene:
			for p: Festival.Part in a.parts:
				if p.mode == Festival.AT and p.u.node.visible and a._walled(p.u.pos):
					out.append([p.u, a])
	return out

static func census(g: Game, sum: Dictionary) -> void:
	var us := standing(g)
	for e: Array in walled(g):
		sum["in"] = int(sum.get("in", 0)) + 1
		sum["w walled in %s/%s" % [e[1].key, e[1].topic]] = int(sum.get("w walled in %s/%s" % [e[1].key, e[1].topic], 0)) + 1
	for e: Array in us:
		var u: Agents.Unit = e[0]
		var near := 0
		var about := 0
		var next := 9.0
		for o: Array in us:
			if o[0] != u:
				var d: float = u.pos.distance_to(o[0].pos)
				near += int(d < TIGHT)
				about += int(d < 1.0)
				next = minf(next, d)
		if e[1] == null and u.state == "look":   # those who came to look on
			sum["lookers"] = int(sum.get("lookers", 0)) + 1
			sum["close"] = int(sum.get("close", 0)) + int(next < 0.44)
		var bush := "" if u.sl > 0.05 else shrub(g, u.pos)
		if bush != "":
			sum["in a shrub"] = int(sum.get("in a shrub", 0)) + 1
			var whose := "b %s: %s %s" % [bush, u.state, "" if e[1] == null else "%s/%s/%s" % [e[1].key, e[1].topic, u.anim]]
			sum[whose] = int(sum.get(whose, 0)) + 1
		sum["n"] = int(sum.get("n", 0)) + 1
		sum["most"] = maxi(int(sum.get("most", 0)), about)
		var what := "%s in %s" % [u.state if e[1] == null else "part", "nothing" if e[1] == null else "%s/%s/%s" % [e[1].key, e[1].topic, u.anim]]
		if near >= 2:
			sum["tight"] = int(sum.get("tight", 0)) + 1
			sum["t " + what] = int(sum.get("t " + what, 0)) + 1
		if u.sl < 0.05 and g.terrain.bars(u.pos, 0.04).any(func(b: Array) -> bool: return not b in g.terrain.laid):
			sum["in"] = int(sum.get("in", 0)) + 1
			if not sum.has("i " + what):
				for b: Array in g.terrain.bars(u.pos, 0.04):
					print("    %s at %s stands in a %s" % [what, u.pos, "stump" if not b[2] is Array else g.terrain._names.get((b[2] as Array)[0], "?")])
			sum["i " + what] = int(sum.get("i " + what, 0)) + 1

static func _begin(m: Node, id: String, hour: float) -> void:
	var g: Game = m.game
	g.fest.stop_all(true)
	g.fest.forced = id
	g.sky.t = hour
	g.sky.speed = 0.0
	g.sky.raining = false
	g.sky.next_rain = 1.0e9
	g.fest._day = g.day
	g.fest._new_day()
	g.agents._near_r = -1.0

## A feast as it stands after a while, from above and through somebody's eyes who stands with them.
static func _feast_picture(m: Node, id: String, hour: float, secs: float) -> void:
	var g: Game = m.game
	m.ui.visible = false
	m.walk.visible = false
	_begin(m, id, hour)
	ReviewClose.run(m, secs)
	var whole := {}
	census(g, whole)
	print("WAYS %s: %s" % [id, whole])
	var a: Festival.Act = null
	for b: Festival.Act in g.fest.acts:
		if a == null or b.parts.size() > a.parts.size():
			a = b
	var full := 0
	for e: Array in _lookers(g):   # (as many as ever come, so that it is the same picture every time)
		if e[1].size() > full:
			full = e[1].size()
			for k in e[1].size():
				var u: Agents.Unit = e[2][k]
				u.director = m
				g.agents._held(u)
				u.node.visible = true
				u.path = PackedVector2Array()
				u.seat = ""
				u.lift = 0.0
				u.sl = 0.0
				u.anim = "watch"
				u.pos = e[1][k]
				u.node.rotation.y = g.agents.yaw((e[0].c - u.pos).normalized())
				g.agents._place(u)
	m.rig.target = Vector3(a.mid.x, 0, a.mid.z)
	m.rig.zoom = 5.0
	m.rig._has_goal = false
	await _wait(m, 0.5)
	await _shoot(m)
	var to := Vector2(a.mid.x, a.mid.z)
	var best := Vector2.INF
	for k in 24:
		for r: float in [1.9, 2.3, 2.7]:
			var p := to + Vector2.from_angle(k * TAU / 24.0) * r
			if m.walk.stand(p, 0.0) >= -0.5 and not g.occ.has(Vector2i(p.floor())) and (best == Vector2.INF or _crowded(g, p) > _crowded(g, best)):
				best = p
	await _at(m, best, to, true)
	await _wait(m, 1.5)
	await _shoot(m, "_eyes")

static func _crowded(g: Game, p: Vector2) -> int:
	var n := 0
	for e: Array in standing(g):
		n += int((e[0] as Agents.Unit).pos.distance_to(p) < 1.0)
	return n

static func _feasts(m: Node, ids: String) -> void:
	var g: Game = m.game
	m.ui.visible = false
	for e: Dictionary in Festival.CAL:
		if ids != "" and not e["id"] in ids.split(","):
			continue
		var whole := {}
		for hour: float in [0.3, 0.42, 0.56]:
			_begin(m, e["id"], hour)
			ReviewClose.run(m, 14.0)
			for k in 6:
				ReviewClose.run(m, 3.0)
				census(g, whole)
			await m.get_tree().process_frame
		var l: Array = whole.keys().filter(func(k: String) -> bool: return k.contains(" "))
		l.sort_custom(func(a: String, b: String) -> bool: return whole[a] > whole[b])
		print("WAYS feast %s: %d looks, %d in something, %d tight, at most %d others within a tile; %s" % [e["id"], whole.get("n", 0), whole.get("in", 0), whole.get("tight", 0), whole.get("most", 0), ", ".join(l.slice(0, 7).map(func(k: String) -> String: return "%s %d" % [k, whole[k]]))])
	g.fest.forced = ""

## A point of a building's own plan on the land.
static func _land(b: Game.Bld, l: Vector2) -> Vector2:
	var q := l - b.plan() * 0.5
	if b.flip:
		q.x = -q.x
	return Vector2(b.i + b.w() * 0.5, b.j + b.d() * 0.5) + Vector2(q.x * cos(b.rot) + q.y * sin(b.rot), -q.x * sin(b.rot) + q.y * cos(b.rot))

static func _shoot(m: Node, more := "") -> void:
	for k in 4:
		await m.get_tree().process_frame
	RenderingServer.force_draw(true, 0.03)
	m.get_viewport().get_texture().get_image().save_png(m.arg("shot").replace(".png", more + ".png"))

## Somebody grown up who can be walked, as through their own eyes or not, at a place, looking this way (degrees on the land).
static func _at(m: Node, p: Vector2, to: Vector2, eyes: bool) -> Agents.Unit:
	var u: Agents.Unit = ReviewEyes._one(m)
	ReviewEyes.begin(m, u, eyes)
	await _wait(m, 1.0)
	ReviewEyes.put(m, p, rad_to_deg(atan2(to.x - p.x, to.y - p.y)) if eyes else 30.0)
	return u

static func _picture(m: Node, what: String, near: float) -> void:
	var g: Game = m.game
	m.ui.visible = false
	m.walk.visible = false
	ReviewWet.hold(g, float(m.arg("t", "0.2")), 1.0 if what == "rain" else 0.0, 1.0 if what == "rain" else 0.0)
	var ist := g.find("istana")
	match what:
		"plot":
			m.ui.start_place("rumah")
			var at := Vector2.ZERO
			for p: Vector2 in places(m, 3):
				if g.can_place("rumah", int(p.x), int(p.y)) == "" and p.distance_to(Vector2(ist.i, ist.j)) < 14.0 and not g.terrain.tile_plants(int(p.y) * Terrain.N + int(p.x)).is_empty():
					at = Vector2(int(p.x), int(p.y))
					break
			m.ui.placing["i"] = int(at.x)
			m.ui.placing["j"] = int(at.y)
			m.ui._update_ghost()
			var n := 0
			for u: Agents.Unit in g.agents.folk:
				if n < 9 and u.director == null and u.ill <= 0.0:
					u.director = m
					g.agents._held(u)
					u.node.visible = true
					u.pos = at + Vector2(0.35 + 0.62 * (n % 3), 0.5 + 0.6 * floorf(n / 3.0))
					u.anim = "idle"
					u.path = PackedVector2Array()
					g.agents._place(u)
					n += 1
			m.rig.target = Vector3(at.x + 1.0, 0, at.y + 1.0)
			m.rig.zoom = 5.0
			m.rig._has_goal = false
		"mat":
			g.fest.stop_all(true)
			g.fest.snap_for = 3
			var a: Festival.Act = g.fest.nights.mengaji()
			g.fest.run(a, "main")
			await _wait(m, 1.0)
			m.rig.target = Vector3(a.mid.x, 0, a.mid.z)
			m.rig.zoom = 4.0
			m.rig._has_goal = false
		"banner", "wall":
			var l := Vector2(2.0 - 0.86, 3.62) if what == "banner" else Vector2(2.0 - 0.72, 3.86)
			var at: Vector2 = _land(ist, l)
			var from: Vector2 = _land(ist, l + Vector2(-0.05, 1.0))
			var d := (from - at).normalized()
			await _at(m, at + d * (near if near > 0.0 else 0.5), at, true)
			if what == "wall":   # the stick straight at it
				m.walk._joy_v = Vector2(0, -1)
				m.walk._joy = 1
				await _wait(m, 2.0)
				m.walk._joy_v = Vector2.ZERO
				print("WAYS wall: %.3f from the middle of the gatepost" % (ReviewEyes._one(m) as Agents.Unit).pos.distance_to(at))
		"pole":   # somebody with a hat walked past a pole of Raya
			_begin(m, "raya", 0.3)
			ReviewClose.run(m, 3.0)
			for k in 400:
				Posts.of_feast(g.fest, Vector2(Terrain.N, Terrain.N) * 0.5, 99.0)
				Posts.read()
			var n := 0
			for e: Array in Posts.of_feast(g.fest, Vector2(Terrain.N, Terrain.N) * 0.5, 99.0):
				if m.walk.stand(e[0] + Vector2(0.1, 0.1), 0.0) >= -0.5 and not Vector2i((e[0] as Vector2).floor()) in g.occ:
					n += 1
					if n == maxi(1, int(near)):
						await _at(m, e[0] + Vector2(0.06, 0.05), Vector2.ZERO, false)
						m.rig.zoom = 2.6
						break
			await _wait(m, 1.0)
		"rain":
			var u := await _at(m, Vector2(ist.i + 2.0, ist.j + 5.5), Vector2.ZERO, false)
			m.rig.zoom = 5.0
			print("WAYS rain at %s" % u.pos)
	await _wait(m, 0.6)
	await _shoot(m)
	if what == "rain":
		var img: Image = Image.load_from_file(m.arg("shot"))
		img.resize(64, 36, Image.INTERPOLATE_LANCZOS)
		var sum := 0.0
		for y in 36:
			for x in 64:
				sum += img.get_pixel(x, y).get_luminance()
		print("WAYS the whole picture: %.3f" % (sum / 2304.0))

## Places all over the land where one can walk, strewn.
static func places(m: Node, step := 7) -> Array:
	var out: Array = []
	for k in range(0, Terrain.N * Terrain.N, step):
		@warning_ignore("integer_division")
		var t := Vector2i(k % Terrain.N, k / Terrain.N)
		var p := Vector2(t) + Vector2(0.5, 0.5)
		if m.walk.stand(p, 0.0) >= -0.5 and not m.game.occ.has(t):
			out.append(p)
	return out

## Places to walk on with trees between them and the eye, as the view is turned.
static func wooded(m: Node, n: int) -> Array:
	var t: Terrain = m.game.terrain
	var all: Array = []
	var d := CamRig.toward()
	for j in range(2, Terrain.N - 2):
		for i in range(2, Terrain.N - 2):
			var p := Vector2(i + 0.5, j + 0.5)
			if m.walk.stand(p, 0.0) < -0.5 or m.game.occ.has(Vector2i(i, j)):
				continue
			var trees := 0
			for k in range(1, 5):
				var c := Vector2i((p + d * k * 0.8).floor())
				for e: Array in t.tufts.get(c.y * Terrain.N + c.x, []):
					var mm: MultiMesh = e[0]
					if mm.mesh != null and mm.mesh.get_aabb().end.y * (e[2] as Transform3D).basis.y.length() > 0.9:
						trees += 1
			if trees > 0:
				all.append([trees, p])
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var out: Array = []
	var step := maxf(1.0, minf(all.size(), n * 6.0) / n)
	for k in n:
		if int(k * step) < all.size():
			out.append(all[int(k * step)][1])
	return out

static func _red(m: Node, u: Agents.Unit, on: bool, through := false) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = "shader_type spatial;\nrender_mode unshaded, cull_disabled, shadows_disabled, fog_disabled%s;\nvoid fragment() { ALBEDO = vec3(8.0, 0.0, 0.0); }" % (", depth_test_disabled" if through else "")
	mat.render_priority = 100 if through else 0
	for v: GeometryInstance3D in u.node.find_children("*", "GeometryInstance3D", true, false):
		v.material_override = mat if on else null

static func _count(m: Node) -> int:
	for k in 2:
		await m.get_tree().process_frame
	RenderingServer.force_draw(true, 0.03)
	var img: Image = m.get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	var by: PackedByteArray = img.get_data()
	var n := 0
	for k in range(0, by.size(), 3):
		if by[k] > 170 and by[k + 1] < 70 and by[k + 2] < 70:
			n += 1
	return n

## What stands between a place and the eye: [kind, how far before it, how far aside, how thick its foot is, how high its crown begins].
static func _before(m: Node, p: Vector2) -> Array:
	var t: Terrain = m.game.terrain
	var d := CamRig.toward()
	var out: Array = []
	for j in range(floori(p.y) - 3, floori(p.y) + 4):
		for i in range(floori(p.x) - 3, floori(p.x) + 4):
			for e: Array in t.tufts.get(j * Terrain.N + i, []):
				var xf: Transform3D = e[2]
				var o := Vector2(xf.origin.x, xf.origin.z) - p
				var s := o.dot(d)
				var side := absf(o.cross(d))
				if s > 0.0 and s < 2.0 and side < 0.5 and not str(t._names[e[0]]) in Terrain.BLADES:
					var full: ArrayMesh = t._woods[e[0]][0]
					out.append([t._names[e[0]], s, side, t.foot_of(full) * xf.basis.x.length(), Terrain.crown_of(full).y * xf.basis.y.length()])
	return out

static func _seen(m: Node, n: int, zooms: String, turns: String) -> void:
	var g: Game = m.game
	ReviewWet.hold(g, float(m.arg("t", "0.2")), 0.0, 0.0)
	m.ui.visible = false
	m.walk.visible = false
	var u: Agents.Unit = ReviewEyes._one(m)
	ReviewEyes.begin(m, u, false)
	var worst := 2.0
	for turn: String in turns.split(","):
		CamRig.spin = deg_to_rad(float(turn))
		for z: String in zooms.split(","):
			var low: Array = []
			for p: Vector2 in wooded(m, n):
				m.rig.zoom = float(z)
				m.walk._glide = false
				ReviewEyes.put(m, p, 30.0)
				await _wait(m, 1.2)
				_red(m, u, true, true)
				var all: int = await _count(m)
				_red(m, u, true)
				var got: int = await _count(m)
				_red(m, u, false)
				var part := got / maxf(1.0, all)
				low.append(part)
				if part < 0.35:
					print("WAYS hidden at %s turned %s zoom %s: %d of %d; %s" % [p, turn, z, got, all, m.walk.through.in_front(u.node.global_position)])
					for e: Array in _before(m, p):
						print("WAYS   %s, %.2f before them and %.2f aside, foot %.2f, crown from %.2f" % e)
				if part < worst:
					worst = part
					for k in 2:
						await m.get_tree().process_frame
					RenderingServer.force_draw(true, 0.03)
					m.get_viewport().get_texture().get_image().save_png(m.arg("shot"))
					print("WAYS picture: %s turned %s zoom %s, %.2f" % [p, turn, z, part])
			low.sort()
			print("WAYS turned %s zoom %s: %s" % [turn, z, ", ".join(low.map(func(x: float) -> String: return "%.2f" % x))])
