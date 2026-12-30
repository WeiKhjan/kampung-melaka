class_name ReviewCourt
extends RefCounted
## The court on feast days, for pictures and for its check (--check=court).

## One piece of a sheet (Sheet, "e:"): the elephant after so many seconds of something, the litter, a comparison of sizes.
static func piece(it: String) -> Array:
	var p := it.split(":")
	var doing := p[1] if p.size() > 1 else "stand"
	var secs := float(p[2]) if p.size() > 2 else 1.0
	var way := PI * (float(p[3]) if p.size() > 3 else 0.75)
	match p[0]:
		"gajah":
			var n := Node3D.new()
			var e := Elephant.new()
			n.add_child(e.root)
			e.root.rotation.y = way
			elephant(e, doing, secs)
			e.root.position = Vector3.ZERO
			return [n, 1.9, 1.5, "e:" + it, "centre"]
		"size":
			var n := Node3D.new()
			var e := Elephant.new()
			n.add_child(e.root)
			e.dressed(false)
			elephant(e, "stand", 1.0)
			e.root.rotation.y = PI * 0.6
			var k := PenBeast.Rig.new(PenBeast.SIZE)
			var kn := Node3D.new()
			kn.add_child(k.root)
			for i in 10:
				k.pose(0.03)
			kn.position = Vector3(1.0, 0, -1.0)
			kn.rotation.y = PI * 0.6
			n.add_child(kn)
			var v := Chars.make("petani", 0)
			Chars.pose(v, "idle", 0.4)
			v.position = Vector3(-0.75, 0, 0.95)
			v.rotation.y = PI * 0.25
			n.add_child(v)
			return [n, 3.0, 2.0, "e:" + it, "centre"]
	var mi := MeshInstance3D.new()
	mi.mesh = {"litter": RoyalThings.litter, "white": RoyalThings.white_umbrella, "yellow": RoyalThings.yellow_umbrella, "steps": RoyalThings.steps, "stick": RoyalThings.stick}[p[0]].call()
	mi.rotation.y = way
	mi.position.y = RoyalThings.FOOT if p[0] == "litter" else 0.2
	var holder := Node3D.new()
	holder.add_child(mi)
	return [holder, 1.4, 1.2, "e:" + it, "centre"]

## Lets it do something for so many seconds.
static func elephant(e: Elephant, doing: String, secs: float) -> void:
	var dt := 1.0 / 30.0
	var bare := doing in ["drink", "mouth", "spray", "greet", "bare", "barewalk"]
	e.dressed(not bare)
	if doing in ["drink", "mouth", "spray", "greet", "sniff"]:
		e.trunk_do(doing)
	e.down_to = 1.0 if doing == "kneel" else 0.0
	if doing == "rise":
		e.down_to = 1.0
		for i in 150:
			e.pose(dt)
		e.down_to = 0.0
	for i in maxi(1, int(secs / dt)):
		if doing.ends_with("walk"):
			var f := Vector3(sin(e.root.rotation.y), 0, cos(e.root.rotation.y))
			e.root.position += f * 0.27 * dt
			e.step(0.27 * dt, 0.0, dt)
		else:
			e.step(0.0, 0.0, dt)
		e.pose(dt)

# ---------- the outing itself ----------

const STEP := 1.0 / 20.0
static var alone := false          # only the court goes on, the kampung stands still (where nothing of it is looked at)
static var bad: Array[String] = []

static func _ok(yes: bool, what: String) -> void:
	print("COURT %s %s" % ["ok  " if yes else "BAD ", what])
	if not yes:
		bad.append(what)

## Today is this feast (""), at this hour; the outing begins afresh.
static func _day(g: Game, id: String, t: float) -> void:
	g.fest.forced = id
	g.fest._new_day()
	if id == "":
		g.fest.today = {}
	g.sky.t = t

## The kampung and the court go on for so many seconds, or until `till` says so. How long it was.
static func _run(m: Node, secs: float, till := Callable(), each := Callable(), feast := false) -> float:
	var g: Game = m.game
	var n := int(round(secs / STEP))
	for k in n:
		if feast:
			g.fest._process(STEP)
		if not alone:
			g.agents.tick(STEP)
		g.outing.tick(STEP)
		if each.is_valid():
			each.call()
		if till.is_valid() and till.call():
			return (k + 1) * STEP
	return secs

## The feasts the pictures and the check use: one with a house of worship of its own, one for all at the hall.
const FEAST := "deepavali"

static func _set_out(m: Node, kind: String, id := FEAST, t := 0.1) -> bool:
	var g: Game = m.game
	g.outing.clear()
	_day(g, id, t)
	g.outing.forced = kind
	g.outing._look = 0.0
	_run(m, 1.6)
	return g.outing.kind == kind

## --court=gajah:mount:5 : until the elephant is being mounted, and five seconds more.
static func stage(m: Node, spec: String) -> void:
	var g: Game = m.game
	var p := spec.split(":")
	ReviewCustoms._calm(g)
	g.customs.off = true
	g.sky.speed = 0.0
	g.sky.t = 0.2
	Outing.ALWAYS = true
	for k in 400:   # (the big town begins with everybody at the Palace door: they go to their work first)
		g.agents.tick(0.1)
	var ist := g.find("istana")
	ist.lvl = maxi(ist.lvl, 5)
	if not _set_out(m, p[0], m.arg("feast", FEAST)):
		print("bad: they stay at home: ", g.outing.why)
		return
	var o := g.outing
	o.told = true
	var want := p[1] if p.size() > 1 else "go"
	var took := _run(m, 900.0, func() -> bool: return o.st == want or o.kind == "")
	print("COURT %s: %s after %.1f s, way %.1f tiles, lair %s fore %s goal %s water %s" % [o.kind, o.st, took, Outing.length(o.way), o.lair, o.fore, o.goal, o.water])
	_run(m, float(p[2]) if p.size() > 2 else 1.0)
	if p.size() > 3:
		g.sky.t = float(p[3])
	_look(m)

static func _look(m: Node) -> void:
	var o: Outing = m.game.outing
	m.rig.zoom = float(m.arg("zoom", "4.6"))
	m.rig._has_goal = false
	m.rig.target = Vector3(o.P.x + float(m.arg("dx", "0")), 0, o.P.y + float(m.arg("dz", "0")))
	m.rig.refresh()

## Several moments side by side: so many, so many seconds apart; or named ones, "mount:4,go:20:3.2" (the part of the outing,
## the seconds into it, how near).
static func strip(m: Node, spec: String, file: String) -> void:
	var named: PackedStringArray = spec.split(",") if not spec.get_slice(":", 0).is_valid_int() else PackedStringArray()
	var n := int(spec.get_slice(":", 0)) if named.is_empty() else named.size()
	var every := float(spec.get_slice(":", 1))
	var o: Outing = m.game.outing
	var since := [o.st, 0.0]   # the part of the outing, and how long it has been that
	var cols := mini(n, int(m.arg("cols", "4")))
	var cell := Vector2i(int(m.arg("cw", "420")), int(m.arg("ch", "380")))
	var out := Image.create(cell.x * cols, cell.y * ceili(float(n) / cols), false, Image.FORMAT_RGB8)
	m.ui.visible = false
	var fixed: Vector3 = m.rig.target
	for k in n:
		RenderingServer.render_loop_enabled = false   # (nothing is drawn while the seconds go by)
		if named.is_empty():
			_run(m, every if k > 0 else 0.1)
		else:
			var it := named[k].split(":")
			_run(m, 400.0, func() -> bool: return o.kind == "" or (o.st == it[0] and since[1] >= float(it[1])), func() -> void:
				since[1] = since[1] + STEP if since[0] == o.st else 0.0
				since[0] = o.st
				alone = not o.st.begins_with("wash") and (o.st != it[0] or since[1] < float(it[1]) - 10.0))   # (the kampung joins in for the last seconds: it is quicker)
			alone = false
			_run(m, 0.1)
		print("COURT picture %d: %s, %d children: %s, hour %.2f" % [k, o.st, o.kids.size(), str(o.kids.map(func(e: Array) -> Vector2: return (e[0] as Agents.Unit).pos)), m.game.fest.hour()])
		_look(m)
		if not named.is_empty() and named[k].get_slice_count(":") > 2:
			m.rig.zoom = float(named[k].get_slice(":", 2))
			m.rig.refresh()
		if m.arg("fixed") != "":
			m.rig.target = fixed
			m.rig.refresh()
		await m.get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		for q in 4:
			await RenderingServer.frame_post_draw
		var im: Image = m.get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		var f := minf(float(im.get_width()) / cell.x, float(im.get_height()) / cell.y)
		var size := Vector2i(cell * f)
		im = im.get_region(Rect2i((im.get_size() - size) / 2, size))
		im.resize(cell.x, cell.y, Image.INTERPOLATE_LANCZOS)
		@warning_ignore("integer_division")
		out.blit_rect(im, Rect2i(Vector2i.ZERO, cell), Vector2i((k % cols) * cell.x, (k / cols) * cell.y))
	out.save_png(file)

# ---------- the check ----------

## Somebody of the kampung set down at a place, to stand there until told otherwise.
static func _stand(g: Game, at: Vector2, taken: Array, age := 1) -> Agents.Unit:
	var u: Agents.Unit = null
	for o: Agents.Unit in (g.agents.folk if age == 1 else g.agents.kin):
		if u == null and o.age == age and not taken.has(o) and o.pid > 0 and ReviewCustoms._usable(o):
			u = o
	if u == null:
		return null
	taken.append(u)
	g.agents.kith._leave_scene(u)
	g.agents.take(u)
	u.state = "idle"
	u.timer = 9000.0
	u.seat = ""
	u.cargo = ""
	u.pack = ""
	u.lift = 0.0
	u.sl = 0.0
	u.visit = null
	u.pos = at
	u.path = PackedVector2Array()
	u.pi = 0
	g.agents._place(u)
	return u

static func _keep(g: Game, taken: Array) -> void:   # (children and the old are called to games of their own: not these, not now)
	for u: Agents.Unit in taken:
		if g.agents.kith._of.has(u):
			g.agents.kith._leave_scene(u)
			u.state = "idle"
			u.timer = 9000.0
			u.path = PackedVector2Array()
			u.pi = 0

## Where somebody is seen on the map.
static func _seen_at(u: Agents.Unit) -> Vector2:
	return Vector2(u.node.position.x, u.node.position.z)

## How far a place is from the body of the litter or the elephant, on the map (its poles and its trunk included).
static func _from_body(o: Outing, p: Vector2) -> float:
	var f := Vector2(sin(o.H), cos(o.H))
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, o.P - f * 0.62, o.P + f * 0.74))

## What there is of it on the map: 1, the wave of bows, when nobody is out.
static func _left(o: Outing) -> int:
	return o.get_children().filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()).size()

static func check(m: Node) -> void:
	bad.clear()
	var g: Game = m.game
	var a := g.agents
	var o := g.outing
	Anim.ready()
	Outing.ALWAYS = true
	ReviewCustoms._calm(g)
	g.sky.speed = 0.0
	g.sky.t = 0.2
	for k in 8:
		await m.get_tree().process_frame
	g.customs.off = true
	g.customs.stop_all()
	var ist := g.find("istana")
	_ok(ist != null and g.run == null, "a kampung of one's own with a Palace")
	if ist == null:
		print("bad: no Palace")
		return
	for k in 600:   # (the big town begins with everybody at the Palace door: they go to their work first)
		a.tick(0.1)
	var lvl_was := ist.lvl

	# ---- which land, which level, which day ----
	var both: Array = []
	var one: Array = []
	var none: Array = []
	var early := true
	for site: Dictionary in Terrain.SITES:
		var id := str(site["id"])
		for lvl in range(1, Outing.LITTER_FROM):
			early = early and Outing.allowed(id, lvl).is_empty()
		var l := Outing.allowed(id, 5)
		early = early and not Outing.allowed(id, 4).has("gajah")
		(both if l.size() == 2 else (one if l == ["litter"] else none)).append(id)
	_ok(early, "below level %d of the Palace neither, the elephant from level %d on" % [Outing.LITTER_FROM, Outing.ELEPHANT_FROM])
	none.sort()
	_ok(none == ["kinabatangan", "niah", "rajang"] and one == ["kinabalu"] and both.size() == Terrain.SITES.size() - 4, "neither at %s; the litter alone at %s; both in %d lands: %s" % [", ".join(none), ", ".join(one), both.size(), ", ".join(both)])
	var here: Array = []
	for lvl in range(1, 6):
		ist.lvl = lvl
		o.clear()
		_day(g, FEAST, 0.1)
		_run(m, 1.6)
		here.append(o.kind)
	_ok(here == ["", "", "", "litter", "gajah"], "on a feast day at the levels 1 to 5: %s" % str(here))
	ist.lvl = 5
	var turns: Array = []
	o.clear()
	for k in 5:
		_day(g, FEAST, 0.1)
		o._look = 0.0
		_run(m, 1.6)
		turns.append(o.kind)
		o.put_away()
		o.day = -1
	_ok(turns == ["gajah", "litter", "gajah", "litter", "gajah"], "at level 5 in turn: %s" % str(turns))
	var days := {}
	for id: String in ["", "sultan", "qingming", "ghost", "raya", "cny", "deepavali", "fair", "gawai"]:
		o.clear()
		_day(g, id, 0.1)
		_run(m, 1.6)
		days[id] = o.kind != ""
	_ok(not days[""] and not days["sultan"] and not days["qingming"] and not days["ghost"] and days["raya"] and days["cny"] and days["deepavali"] and days["fair"] and days["gawai"], "no common day, not the birthday, no day of the dead; the feasts: %s" % str(days))
	o.clear()
	_day(g, FEAST, 0.35)
	_run(m, 0.1)
	_ok(o.kind == "" and o.why == "late", "nobody sets out late in the day (%s)" % o.why)
	g.run = Cabaran.new()
	o.clear()
	_day(g, FEAST, 0.1)
	for k in 40:
		o.tick(STEP)
	var off := o.kind == "" and o.wave.list.is_empty() and _left(o) == 1
	g.run = null
	_ok(off, "in a Cabaran run there is none of it")

	# ---- the words, the umbrellas ----
	var three := true
	for key: String in Outing.T:
		var e: Array = Outing.T[key]
		three = three and e.size() == 3 and str(e[0]) != "" and str(e[1]) != "" and str(e[2]) != ""
	_ok(three, "every word of it in three languages (%d lines)" % Outing.T.size())
	var bear: Array = []
	for id: String in Anim.ANIMS:
		for slot: String in (Anim.ANIMS[id]["items"] as Dictionary):
			if str(Anim.ANIMS[id]["items"][slot]) in ["payung_putih", "payung_kerabat"]:
				bear.append(id)
	bear.sort()
	var worn := 0
	for kind: String in Chars.COSTUMES:
		worn += int(str(Chars.COSTUMES[kind].get("item", "")).contains("payung_putih") or str(Chars.COSTUMES[kind].get("item", "")).contains("payung_kerabat"))
	_ok(bear == ["ut_kerabat", "ut_putih"] and worn == 0, "the white and the yellow umbrella are borne by their two bearers and nobody else (%s)" % ", ".join(bear))
	var story := true
	for e: Array in [[0, "bendahara"], [1, "bendahara"], [2, "bendahara"]]:
		story = story and str(Cards.CARDS["istana"]["body"][e[0]]).contains(e[1])
	_ok(story, "the Palace card tells of the bendahara and his litter")

	# ---- how long the looking for a way takes ----
	ist.lvl = 5
	_day(g, FEAST, 0.1)
	var took := [0, 0, 0, Time.get_ticks_usec()]
	for k in 4:
		o._gr = null
		var kind := "gajah" if k % 2 == 0 else "litter"
		o.grid_for(kind)
		took[0] += Time.get_ticks_usec() - int(took[3])
		took[3] = Time.get_ticks_usec()
		o._plan(kind)
		took[1] += Time.get_ticks_usec() - int(took[3])
		took[3] = Time.get_ticks_usec()
		o._find_water(o.grid_for(kind), Outing._flood(o.grid_for(kind), Outing._tile(o.lair)))
		took[2] += Time.get_ticks_usec() - int(took[3])
		took[3] = Time.get_ticks_usec()
	print("TIMING the map for a way %.0f ms (over some twenty pictures), the way %.0f ms, the water %.0f ms" % [took[0] / 4000.0, took[1] / 4000.0, took[2] / 4000.0])

	# ---- the litter ----
	var set_out := _set_out(m, "litter")
	_ok(set_out, "the litter sets out (%s)" % o.why)
	if not set_out:
		print("bad: no litter")
		return
	var spears := o.walkers.filter(func(w: Outing.Walker) -> bool: return w.part in ["spear", "betel"]).size()
	_ok(o.walkers.size() == 10 and spears == 2 and o.beast == null, "ten go with it: four bearers, the white umbrella, two heralds, the ruler, one of the family, the yellow umbrella (%d)" % o.walkers.size())
	alone = true
	var t1 := _run(m, 200.0, func() -> bool: return o.st == "mount" and o.part == 1)
	var low := o._frame().origin.y - o._ground(o.P)
	_ok(o.up == 0.0 and low < 0.26 and low > 0.18, "set down before the Palace after %.0f s, the poles %.3f over the ground, its feet on it" % [t1, low])
	var t2 := _run(m, 60.0, func() -> bool: return o.st == "go")
	alone = false
	_ok(o.st == "go" and o.riding and o.ruler.anim == "ry_seat", "the ruler takes the seat and the four rise with it (%.1f s)" % t2)
	await _on_the_road(m, "litter")

	# ---- the elephant ----
	set_out = _set_out(m, "gajah")
	_ok(set_out, "the elephant sets out (%s)" % o.why)
	if not set_out:
		print("bad: no elephant")
		return
	alone = true
	_run(m, 200.0, func() -> bool: return o.st == "mount")
	var order: Array = []
	var feet := [0.0, 0.0, 0]
	var watch := func() -> void:
		if o.beast == null:
			return
		feet[0] = maxf(feet[0], o.beast.slid)
		feet[1] = maxf(feet[1], o.beast.off_floor)
		feet[2] = maxi(feet[2], o.beast.in_air)
		if o.beast.down >= 1.0 and not order.has("knelt"):
			order.append("knelt")
		if o.k_neck > 0.0 and not order.has("keeper"):
			order.append("keeper")
		if o.astride and not order.has("astride"):
			order.append("astride")
		if o.k_ride > 0.0 and not order.has("ruler"):
			order.append("ruler")
		if o.riding and not order.has("seated"):
			order.append("seated")
	t2 = _run(m, 90.0, func() -> bool: return o.st == "go", watch)
	alone = false
	_ok(order == ["knelt", "keeper", "astride", "ruler", "seated"] and o.beast.down <= 0.0, "it kneels, the keeper climbs to the neck, the ruler goes up the steps, it rises: %.1f s, %s" % [t2, str(order)])
	_ok(feet[0] < 0.004 and feet[1] < 0.012, "its feet meanwhile: a standing one moved %.4f at most in a frame and was %.4f off its ground" % [feet[0], feet[1]])
	await _on_the_road(m, "gajah")

	# ---- the bath ----
	_run(m, 60.0, func() -> bool: return o.st != "stay")
	alone = true
	t2 = _run(m, 300.0, func() -> bool: return o.st == "away" or o.kind == "")
	alone = false
	_ok(o.st == "away" and o.ruler != null and not o.ruler.node.visible, "home again: the ruler is in the Palace, the elephant goes round behind it (%.0f s)" % t2)
	alone = true
	t2 = _run(m, 200.0, func() -> bool: return (o.st == "wash_go" and o.total() - o.s < 12.0) or o.kind == "")
	alone = false
	t2 += _run(m, 200.0, func() -> bool: return o.st == "wash" or o.kind == "")
	_ok(o.st == "wash" and not o.beast.howdah.visible and o.ruler == null and o.guide != null, "without its trappings it goes to the water, the keeper on its neck (%.0f s)" % t2)
	if o.st == "wash":
		var deep := o._ground(o.P) - Terrain.WATER_Y
		var kids := o.kids.size()
		var near := [99.0]
		var spray := [0]
		var knelt := [0.0]
		t2 = _run(m, 120.0, func() -> bool: return o.st != "wash", func() -> void:
			for e: Array in o.kids:
				near[0] = minf(near[0], _from_body(o, _seen_at(e[0])))
			if o.drops != null and o.drops.on:
				spray[0] += 1
			if o.beast != null:
				knelt[0] = maxf(knelt[0], o.beast.down))
		_ok(deep < -0.2 and deep > -0.5, "it stands %.2f deep in the water" % -deep)
		_ok(spray[0] > 60 and knelt[0] > 0.9 and t2 > 30.0, "it bathes for %.0f s, throws water for %.0f s of them and lies down once" % [t2, spray[0] * STEP])
		_ok(kids >= 1 and float(near[0]) > 0.9, "%d children look on, never nearer than %.2f" % [kids, near[0]])
	alone = true
	t2 = _run(m, 200.0, func() -> bool: return o.kind == "")
	alone = false
	_ok(o.kind == "" and o.done == 3 and o.wave.list.is_empty() and o.kids.is_empty(), "and goes home; nothing of it is left on the map")
	_run(m, 5.0)
	_ok(o.kind == "" and o.shoved.is_empty(), "nobody sets out a second time that day, and everybody stands where they are")

	# ---- what comes first ----
	var first: Array = []
	for what: String in ["raid", "tiger", "family"]:
		o.clear()
		_day(g, FEAST, 0.1)
		var ev: Dictionary = g.fest.events.now
		match what:
			"raid": a.raid = {"n": 1, "killed": 0, "stolen": 0, "gone": 0, "t": 0.0, "land": Vector2(30, 60), "spawned": false, "who": "lanun", "fired": false}
			"tiger": g.tiger_cd = 5.0
			"family": g.fest.events.now = {"kind": "wedding"}
		for k in 60:
			o.tick(STEP)
		first.append("%s: %s" % [what, o.why if o.kind == "" else "BAD"])
		a.raid = {}
		g.tiger_cd = -1.0
		g.fest.events.now = ev
	_ok(not str(first).contains("BAD") and first.size() == 3, "they stay at home for as long as there is something else: %s" % str(first))
	for k in 60:
		o.tick(STEP)
	_ok(o.kind != "", "and set out when it is over (%s)" % o.kind)

	# ---- a raid on the way ----
	alone = true
	for e: Array in [["litter", "go"], ["litter", "stay"], ["gajah", "go"], ["gajah", "stay"]]:
		var kind := str(e[0])
		_set_out(m, kind)
		_run(m, 300.0, func() -> bool: return o.st == e[1] and (o.s > 9.0 or e[1] == "stay") and o.clock > 6.0)
		var was := o.s
		a.raid = {"n": 1, "killed": 0, "stolen": 0, "gone": 0, "t": 0.0, "land": Vector2(30, 60), "spawned": false, "who": "lanun", "fired": false}
		var n := 0
		for k in int(160.0 / STEP):
			o.tick(STEP)
			n = k
			if o.kind == "":
				break
		_ok(o.kind == "" and o.done == 3 and o.wave.bows.is_empty() and o.wave.list.is_empty() and n * STEP < 130.0, "a raid when the %s was out (%s, %.0f tiles of the way): home in %.0f s, and nothing is owed" % [kind, e[1], was, n * STEP])
		a.raid = {}

	# ---- saved in the middle ----
	for kind: String in ["litter", "gajah"]:
		_set_out(m, kind)
		_run(m, 300.0, func() -> bool: return o.st == "go" and o.s > 5.0)
		var d1: Dictionary = JSON.parse_string(JSON.stringify(o.save()))
		o.load_from(d1)
		var away := o.kind == "" and o.wave.list.is_empty()
		_run(m, 2.6)
		var back1 := o.kind == kind and o.st == "mount" and o.P.distance_to(o.fore) < 0.1
		_run(m, 300.0, func() -> bool: return o.st == "stay")
		var d2: Dictionary = JSON.parse_string(JSON.stringify(o.save()))
		o.load_from(d2)
		_run(m, 2.6)
		var back2 := o.kind == kind and o.st == "stay" and o.P.distance_to(o.goal) < 0.1 and o.ruler.node.visible
		var t3 := _run(m, 100.0, func() -> bool: return o.st == "back")
		_ok(away and back1 and back2 and o.st == "back", "the %s saved on the way: before the Palace again (%s); saved at the feast: there (%s), and from there home (%.0f s)" % [kind, back1, back2, t3])
	var whole: Variant = JSON.parse_string(g.save_text())
	o.load_from(null)
	_ok(whole is Dictionary and (whole as Dictionary).get("outing") is Dictionary and o.kind == "" and o.last == "" and o.done == 0, "it is in the kampung's save; a save from before it loads as nothing done")
	var odd := 0
	for d: Variant in [[], "x", {"day": "a", "done": {}, "last": 5}, {"day": g.day, "done": 99, "last": "naga"}, {"done": 1}]:
		o.load_from(d)
		_run(m, 0.2)
		odd += 1
	_ok(odd == 5, "and what cannot be read does no harm")

	# ---- the kampung's luck ----
	_set_out(m, "gajah")
	_run(m, 300.0, func() -> bool: return o.st == "go" and o.s > 3.0)
	for rec: Court.Bow in o.wave.bows.values():
		o.wave._release(rec, false)
	seed(77)
	var dice := randi()
	seed(77)
	for k in 90:
		o._act(STEP)
		o._carry(STEP)
		o._people(STEP)
		o._make_way(STEP)
	_ok(randi() == dice, "it throws no die of the kampung")

	alone = false

	# ---- the camera ----
	var mo: Moments = m.moments
	o._shown = ""
	_ok(o.on_show() and o.calls() and not o.calls(), "the camera is called to it once")
	var was := [mo.on, Prefs.auto_cam, mo._todo, mo._still]   # with the camera at something else (a funeral, a birth) it waits; let go, it is called
	mo.on = true
	Prefs.auto_cam = true
	mo.eye.let_go()
	mo._todo = []
	mo._scenes()   # (whatever feast there is has been seen)
	mo._todo = []
	o._shown = ""
	mo.eye.go(func() -> Vector3: return Vector3(6, 0, 6), Moments.EVENT_ZOOM)
	mo.tick(0.05)
	var kept: bool = mo.eye.on and mo._todo.is_empty() and o._shown == ""
	mo.eye.let_go()
	mo.tick(0.05)
	kept = kept and not mo.eye.on and mo._todo.is_empty()   # (not in the same breath either)
	mo._still = Moments.REST + 0.1
	mo._scenes()
	_ok(kept and mo._todo.size() == 3 and (mo._todo[0] as Callable).call() == o.where(), "it takes the camera from nothing else, and is shown a little after that is over")
	mo.on = was[0]
	Prefs.auto_cam = was[1]
	mo._todo = was[2]
	mo._still = was[3]
	var shot: Shots.Shot = null
	for x: Shots.Shot in mo.show.shots.find():
		if x.rare == "court":
			shot = x
	_ok(shot != null and shot.who.size() >= 2 and str(shot.words.call()) != "" and shot.thing == o.body(), "sitting back knows it: \"%s\", %d in the picture" % [str(shot.words.call()) if shot != null else "", shot.who.size() if shot != null else 0])
	var eye := EventCam.new(m)
	eye.go(func() -> Vector3: return o.where(), Moments.EVENT_ZOOM)
	_ok(eye.on and eye.who.has(o.ruler) and eye.who.has(o.guide), "the camera frames the ruler and whoever is by them (%d)" % eye.who.size())
	eye.let_go()

	# ---- the Saver ----
	var low_was := Prefs.low
	Prefs.low = true
	_set_out(m, "gajah")
	_ok(o.kind == "gajah" and o.walkers.size() == 6, "with the Saver on, without the heralds (%d go with it)" % o.walkers.size())
	Prefs.low = low_was
	o.clear()
	_day(g, "", 0.2)
	ist.lvl = lvl_was
	_run(m, 1.0)
	_ok(_left(o) == 1 and o.shoved.is_empty(), "and nothing is left of any of it")
	if bad.is_empty():
		print("COURT all well")
	else:
		for b in bad:
			print("bad: ", b)

## From the Palace to the feast, with ten people standing in the middle of the way.
static func _on_the_road(m: Node, kind: String) -> void:
	var g: Game = m.game
	var a := g.agents
	var o := g.outing
	var taken: Array = []
	var stood := {}
	for k in 10:
		var d := 3.6 + k * 0.95
		if d > o.total() - 3.0:
			break
		var u := _stand(g, o.at(d) + Vector2(0.03 * (k % 3), 0.02), taken, 1 if k % 5 != 4 else 0)
		if u != null:
			stood[u] = u.pos
	var body := [99.0, 99.0, 0.0, 0.0, 0.0, 0.0, 0, 0.0, 0.0, 99.0]   # [nearest to the body, to one on foot, slid, off the ground, bearers off their place, out of step, feet in the air, tilt, most aside, height under the pole]
	var bowed := {}
	var top := [0.0]
	var each := func() -> void:
		_keep(g, taken)
		if o.kind == "" or o.st != "go":
			return
		top[0] = maxf(top[0], o.v)
		for u: Agents.Unit in stood:
			if u.pos.distance_to(stood[u]) > 0.01:   # (called away by something of their own: they are looked at no more)
				continue
			if o.wave.bows.has(u) and (o.wave.bows[u] as Court.Bow).d > 0.9:
				bowed[u] = true
			var p := _seen_at(u)
			body[0] = minf(body[0], _from_body(o, p))
			for w in o.walkers:
				if w.out and w.u != o.ruler and w.u != o.guide and w.u.node.visible and not w.part.begins_with("bear"):
					body[1] = minf(body[1], _seen_at(w.u).distance_to(p))
			if o.shoved.has(u):
				body[8] = maxf(body[8], (o.shoved[u][1] as Vector2).length())
		if o.beast != null:
			body[2] = maxf(body[2], o.beast.slid)
			body[3] = maxf(body[3], o.beast.off_floor)
			body[6] = maxi(body[6], o.beast.in_air)
		else:
			var fr := o._frame()
			body[7] = maxf(body[7], rad_to_deg(fr.basis.y.angle_to(Vector3.UP)))
			var ph := (o.walkers[0].u.node.get_meta(&"rig") as Anim.Rig).ph
			for k in 4:
				var w := o.walkers[k]
				var at := fr * Vector3(signf(w.side) * RoyalThings.POLE_X, 0, w.ahead)
				body[4] = maxf(body[4], absf(w.u.pos.distance_to(Vector2(at.x, at.z)) - (RoyalThings.BEAR_X - RoyalThings.POLE_X)))
				body[5] = maxf(body[5], absf(wrapf((w.u.node.get_meta(&"rig") as Anim.Rig).ph - ph, -0.5, 0.5)))
				body[9] = minf(body[9], at.y - w.u.node.position.y)
				body[3] = maxf(body[3], absf(at.y - w.u.node.position.y - AnimsOuting.POLE * 1.05))
	var t := _run(m, 200.0, func() -> bool: return o.st == "stay" or o.kind == "", each)
	_ok(o.st == "stay" and o.riding == false and o.ruler.node.visible, "along the main road to the feast: %.0f tiles, %.0f s with getting off, at most %.2f tiles a second" % [Outing.length(o.way), t, top[0]])
	if kind == "gajah":
		_ok(float(body[2]) < 0.004 and float(body[3]) < 0.02 and int(body[6]) <= 2, "the elephant's feet: a standing one moved %.4f at most in a frame, was %.4f off its ground, %d in the air at once at most" % [body[2], body[3], body[6]])
	else:
		_ok(float(body[4]) < 0.03 and float(body[5]) < 0.01, "the four in step: %.3f off their places at the poles, their steps %.3f of a round apart" % [body[4], body[5]])
		_ok(float(body[7]) < 9.0 and float(body[3]) < 0.06, "the seat stays level (%.1f degrees at most, with the ground), the poles on the shoulders (%.3f off at most)" % [body[7], body[3]])
	_ok(stood.size() >= 6 and float(body[0]) > 0.36 and float(body[1]) > 0.27, "%d people stood in the way: the nearest was %.2f from the middle line of it, %.2f from one on foot; they went %.2f aside" % [stood.size(), body[0], body[1], body[8]])
	_ok(bowed.size() * 2 >= stood.size(), "%d of them bowed as it came by" % bowed.size())
	_run(m, 12.0, Callable(), func() -> void: _keep(g, taken))
	var back := 0
	for u: Agents.Unit in stood:
		back += int(u.pos.distance_to(stood[u]) < 0.01 and _seen_at(u).distance_to(u.pos) < 0.35)
	var away := 0
	for u: Agents.Unit in stood:
		away += int(u.pos.distance_to(stood[u]) >= 0.01)
	_ok(back + away == stood.size(), "and then stood where they had stood (%d; %d had gone about their own day)" % [back, away])
	for u: Agents.Unit in taken:
		u.timer = 0.5
	await m.get_tree().process_frame
