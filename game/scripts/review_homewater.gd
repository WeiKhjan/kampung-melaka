class_name ReviewHomeWater
extends RefCounted
## --check=homewater (with --demo=city): every household's water jar (HomeWater); its last part, f, is --check=onewell, on its
## own because it takes as long as all the others together.
##   0. whoever is out for water says so, over their head in pictures and in words, at every stage; an old person's stick
##      is out of the hand while the hands are full; the pot is on the head only where nothing on the head is in its way;
##      whoever pours stands before the house as the camera sees it, whichever way the house is turned;
##   a. a jar goes down by the number of people who live in the house, and by nothing else;
##   b. when it runs low somebody of the household who is free fetches water at the nearest place that has some: at a
##      Well what the jar gains is what left the Well, at a store what left the town's stores; the stores' last water
##      is left to the workshops;
##   party. somebody out for water is not called to play in the water (WaterPlay), nor the other way round
##   c. with no water to be had the homes are short: the kampung is less happy by the capped amount, nobody falls ill
##      or leaves, the home's card and the Well's say so, and it mends with the next fill; days of grace hold it off;
##   d. never more on the road than the cap, and none during a funeral or with a tiger about (a scene of a feast day
##      counts as the funeral does);
##   e. a kampung saved before households used water comes back with full jars and days of grace; the jars are kept
##      by a save of today; on a short run nothing of it is in force;
##   f. in a kampung of about 25 people ONE Well keeps the homes and today's five workshops supplied for five days
##      (the jars hold as much after five days as before); in one of 60 it does not: homes go short, the workshops do not.
## --homewater=<days>[,<wells kept>]  review: so many days of water in every jar (for pictures).
## --homewater=<draw|wait|out|back|pour|feet>[:<vessel>[:<which Well>]]  review: that scene of a trip, set up for a picture.
## Ends with "HOMEWATER all well", or "ONEWELL all well".

static var _bad := 0
static var _still := true   # nothing else happens in the kampung while it is looked at: no rain, raid, tiger or feast

static func _ok(yes: bool, text: String) -> void:
	print(("  ok   " if yes else "bad: ") + text)
	if not yes:
		_bad += 1

static func _run(m: Node, secs: float, each := Callable(), pace := 6.0) -> float:
	var t := 0.0
	Engine.time_scale = pace
	while t < secs:
		t += await Review._frame(m)
		if _still:
			_nothing(m.game)
		if each.is_valid() and each.call():
			break
	Engine.time_scale = 1.0
	return t

static func _homes(g: Game) -> Array[Game.Bld]:
	var l: Array[Game.Bld] = []
	for b in g.blds:
		if g.homewater.is_home(b) and b.res > 0:
			l.append(b)
	return l

static func _wells(g: Game) -> Array[Game.Bld]:
	var l: Array[Game.Bld] = []
	for b in g.blds:
		if b.id == "perigi" and not g.works.is_site(b):
			l.append(b)
	return l

## Whoever is out for water is at home again (between two parts of the check).
static func _all_in(g: Game) -> void:
	for tr: HomeWater.Trip in g.homewater.trips.values():
		g.homewater.stop(tr)

## The home with people that is nearest to a place of this sort ("perigi", or "" for a store).
static func _home_by(g: Game, id: String) -> Game.Bld:
	var best: Game.Bld = null
	var bd := 1e9
	for h in _homes(g):
		for b in g.blds:
			if (b.id == id if id != "" else D.is_store(b.id)) and not g.works.is_site(b):
				var d := g.door(h).distance_to(g.door(b)) + (0.0 if h.res >= 4 else 50.0)
				if d < bd:
					bd = d
					best = h
	return best

## No feast today, and no wedding, birth or funeral: their scenes are closed and none is to come. (A feast day's
## scenes keep everybody from the Well: that is looked at by itself.)
static func _no_feast(g: Game) -> void:
	var f := g.fest
	for p: Array in f._plan:
		if p[4] != null:
			f._close(p[4])
	f._plan.clear()
	f.today = {}
	f.events.now = {}

## Whatever would begin by itself is put off, at every step: a new day has a feast, a wedding or a funeral of its own.
static func _nothing(g: Game) -> void:
	g.sky.raining = false
	g.sky.next_rain = 99999.0
	g.raid_cd = 99999.0
	g.tiger_cd = -1.0
	g._grow_t = -1e6
	_nobody_dies(g)
	if not g.fest.today.is_empty() or not g.fest.events.now.is_empty():
		_no_feast(g)

## Nobody's last day, nor an accident at work (Hayat: one that was due at dawn takes somebody in the middle of the day).
static func _nobody_dies(g: Game) -> void:
	g.hayat._due.clear()
	g.hayat._doomed.clear()
	g.hayat.last_death = g.day

## A quiet day: no rain, no raid, no feast; every jar full, plenty of everything but water as it is.
static func _calm(g: Game, t: float) -> void:
	g.sky.raining = false
	g.sky.next_rain = 99999.0
	g.raid_cd = 99999.0
	g.tiger_cd = -1.0
	_no_feast(g)
	g._grow_t = -1e6   # (nobody new moves in while it is looked at)
	_nobody_dies(g)
	g.sky.t = t
	g.was_night = g.sky.is_night()   # (the hour is set, no night has passed: it is still the same day, and no feast)
	for b in g.blds:
		if g.homewater.is_home(b):
			b.stock["air"] = g.homewater.room(b)
		g._fill_jar(b)   # (the workshops' own water: they send nobody to the stores meanwhile)

## Review: --homewater=<days>[,<wells kept>]   or   --homewater=<draw|wait|out|back|pour|feet>[:<vessel 0 pot, 1 two pots, 2 bamboo>]
static func pose(m: Node, what: String) -> void:
	var g: Game = m.game
	if not what.is_valid_float() and not what.contains(","):
		stage(m, what)
		return
	var p := what.split(",")
	for b in g.blds:
		if g.homewater.is_home(b):
			b.stock["air"] = minf(g.homewater.room(b), float(p[0]) * maxf(g.homewater.use(b), HomeWater.USE))
	if p.size() > 1:
		_staff(g, int(p[1]))
	for b in _wells(g):   # (water lying at the Wells that are kept: whoever goes finds some)
		if b.workers > 0:
			b.stock["air"] = g.piles.unit(b) * 5.0
	g.peace = true
	_no_feast(g)
	g.homewater.grace = 0
	g.homewater.tick(0.6)

## Only the first `n` Wells are kept (the others stand without a keeper, and dry).
static func _staff(g: Game, n: int) -> void:
	var k := 0
	for b in _wells(g):
		k += 1
		if k > n:
			while b.workers > 0:
				g.assign(b, -1)
			b.stock.erase("air")
		elif b.workers == 0:
			g.assign(b, 1)
	g.agents.sync()

static func check(m: Node, supply := false) -> void:
	var g: Game = m.game
	var a := g.agents
	var w := g.homewater
	_bad = 0
	Prefs.auto_cam = false
	g.peace = true   # (peaceful, as the player may choose: no tiger at nightfall, which would send everybody indoors)
	print("water: %d people in %d homes, %d Wells, the stores hold %d water; a day is %d s" % [g.pop, _homes(g).size(), _wells(g).size(), int(g.res["air"]), int(DaySky.DAY_LEN)])
	_ok(w.on() and HomeWater.used, "households use water in the kampung")
	var only: String = m.arg("part")   # (while working on it: --part=fetch,calm)
	var parts := {"look": _look, "party": _party, "use": _use, "fetch": _fetch, "short": _short, "calm": _festival, "save": _save}
	if supply:
		parts = {"supply": _supply}
	for k: String in parts:
		if only == "" or k in only.split(","):
			await (parts[k] as Callable).call(m)
	var up := "ONEWELL" if supply else "HOMEWATER"
	print(up + (" all well" if _bad == 0 else ": %d things are wrong" % _bad))

# ---------- 0. what is seen and said of it ----------

const STAGES := {HomeWater.HOME: "home for the vessel", HomeWater.OUT: "to the Well", HomeWater.WAIT: "waiting", HomeWater.DRAW: "drawing", HomeWater.BACK: "on the way home", HomeWater.POUR: "pouring", HomeWater.FEET: "washing feet"}

static func _look(m: Node) -> void:
	var g: Game = m.game
	var w := g.homewater
	var a := g.agents
	HomeWater.hold = true
	_all_in(g)
	_calm(g, 0.4)
	var well: Game.Bld = _wells(g)[0]
	# an old person with a stick (of a household with a jar), and a grown one
	var old: Agents.Unit = null
	var one: Agents.Unit = null
	for u: Agents.Unit in a.kin + a.folk:
		if u.home == null or not w.is_home(u.home) or not w._free(u):
			continue
		if u.age == 2 and old == null and (u.node.get_meta(&"rig") as Anim.Rig).stick != "":
			old = u
		elif u.age == 1 and u.role == "villager" and one == null:
			one = u
	_places(g)
	_ok(old != null and one != null, "an old person with a walking stick, and a grown one, are there to send")
	if old == null or one == null:
		return
	a.kith._leave_scene(old)   # (whatever they were at with others)
	# called away in the middle of a trip, by anything at all: the vessel does not stay in their hands
	var left: PackedStringArray = []
	for st: int in [HomeWater.OUT, HomeWater.BACK]:
		for by: String in ["idle", "ev_walk", "look_go"]:
			w.place(one, well, 0, st)
			var bore := one.pack
			one.state = by
			await _run(m, 0.3)
			if bore == "" or one.pack != "" or one.cargo != "" or one.loot > 0.0 or one.wt != 0 or w.trips.has(one):
				left.append("%s by '%s': '%s' in hand, was '%s'" % [STAGES[st], by, one.pack, bore])
	_ok(left.is_empty(), "called away in the middle of a trip, nobody goes about with the vessel (%s)" % ("none did" if left.is_empty() else "; ".join(left)))
	var lang := L.lang
	for u: Agents.Unit in [one, old]:
		var rig: Anim.Rig = u.node.get_meta(&"rig")
		var kind := w.kind_of(u)
		var house: String = u.home.id
		var want := {HomeWater.HOME: ["walk", "perigi"], HomeWater.OUT: ["walk", "perigi"], HomeWater.WAIT: [], HomeWater.DRAW: ["air"], HomeWater.BACK: ["air", "right", house], HomeWater.POUR: ["air", "right", house], HomeWater.FEET: []}
		var lines := {HomeWater.HOME: "fetch_go", HomeWater.OUT: "fetch_go", HomeWater.WAIT: "fetch_wait", HomeWater.DRAW: "fetch_draw", HomeWater.BACK: "fetch_home", HomeWater.POUR: "fetch_pour", HomeWater.FEET: "fetch_pour"}
		var wrong: PackedStringArray = []
		var stick: PackedStringArray = []
		for st: int in STAGES:
			var tr := w.place(u, well, kind, st)
			await Review._frame(m)
			await Review._frame(m)
			var t := Doing.task(g, u)
			var pics: Array = t[1] if not t.is_empty() else []
			if pics != want[st] or not pics.all(func(k: String) -> bool: return Doing.pic_ok(k)):
				wrong.append("%s: the pill shows %s" % [STAGES[st], str(pics)])
			if Says.doing(g, u) != [lines[st]] or Says.lines(lines[st]).size() < 2 or Says.tier_of(lines[st]) != "doing":
				wrong.append("%s: speaks from %s" % [STAGES[st], str(Says.doing(g, u))])
			if rig.stick != "" and st != HomeWater.HOME and rig.ids.has(rig.stick):
				stick.append(STAGES[st])
			if w.trips.has(u):
				u.loot = 0.0
				w._end(tr)
		_ok(wrong.is_empty(), "%s (%s), at %d stages: the pill over the head and the words are about the water%s" % [a.name_of(u), "old" if u.age == 2 else "grown", STAGES.size(), "" if wrong.is_empty() else "; WRONG " + "; ".join(wrong)])
		if u == old:
			_ok(stick.is_empty(), "the walking stick is put by while the hands are full of the vessel%s" % ("" if stick.is_empty() else "; in the hand while " + ", ".join(stick)))
	L.lang = lang
	# the pot on the head: every woman's dress there is, young and old
	var flat: PackedStringArray = []
	var high: PackedStringArray = []
	var u2 := Agents.Unit.new()
	var looks: Array = [["petani_f", ""], ["nyonya", ""], ["cina_f", ""], ["india_f", ""]]
	for id: String in Outfits.SETS:
		if id.contains("_f_") and not id.begins_with("kadazan") and not id.begins_with("iban"):
			looks.append([D.COMM_INFO[id.get_slice("_", 0)]["f"], id])
	for e: Array in looks:
		for age: int in [1, 2]:
			u2.node = Chars.make(e[0], 0, age, e[1])
			var top := (u2.node.get_meta(&"rig") as Anim.Rig).head_top
			(flat if HomeWater.way(u2, 0) == 1 else high).append("%s%s %.3f" % [e[1] if e[1] != "" else e[0], " (old)" if age == 2 else "", top])
			u2.node.free()
	u2.node = null
	print("    on the head: %s" % ", ".join(flat))
	print("    in the arms: %s" % ", ".join(high))
	_ok(flat.size() >= 10 and high.size() >= 1 and Cargo.bear(Cargo.pack("buyung", 0, 2)) == "carry", "a pot goes on the head over %d of the women's dresses; over the other %d, with the hair dressed high, it is borne in both arms" % [flat.size(), high.size()])
	HomeWater.hold = false

## Where the jar stands and whoever pours, at every home and whichever way it might be turned: before the house as the
## camera sees it, outside the plot, the jar inside it and before them, the face to be seen. (Where another plot, a tree
## or water comes right up to the house on that side it is by the steps as before.)
static func _places(g: Game) -> void:
	var w := g.homewater
	var bad: PackedStringArray = []
	var before := 0
	var shut := 0
	for b in _homes(g):
		var was := [b.turn, b.rot]
		for k in 4:
			b.turn = k
			b.rot = k * PI * 0.5
			var p := w.spot(b)
			var at := w.pour_at(b)
			var face := w.pour_dir(b)
			var jar := g.agents._world(b, p[0].x, p[0].y)
			var plot := Rect2(b.i, b.j, b.w(), b.d())
			var who := "%s at %d,%d turned %d" % [b.id, b.i, b.j, k]
			if (jar - at).normalized().dot(face) < 0.99 or absf(jar.distance_to(at) - AnimsHomeWater.POUR_Z) > 0.02:
				bad.append(who + ": the jar is not before whoever pours")
			if not plot.has_point(jar):
				bad.append(who + ": the jar stands outside the plot")
			if not p[2]:
				shut += 1
				continue
			before += 1
			if Walk._enter(plot, at, Front.CAM) >= 0.0 or plot.has_point(at):
				bad.append(who + ": the house is between them and us")
			if absf(rad_to_deg(Front.CAM.angle_to(face))) > 70.0:
				bad.append(who + ": seen from behind")
			if g.grid.is_point_solid(Vector2i(at.floor())):
				bad.append(who + ": nobody can stand there")
		b.turn = was[0]
		b.rot = was[1]
	_ok(bad.is_empty() and before > shut, "%d homes, each turned four ways: whoever pours stands before the house as we see it, the jar before them (%d; by the steps for want of room %d)%s" % [_homes(g).size(), before, shut, "" if bad.is_empty() else "; WRONG " + "; ".join(bad.slice(0, 6))])

# ---------- the play in the water (WaterPlay): neither takes the other's people ----------

static func _party(m: Node) -> void:
	var g: Game = m.game
	var w := g.homewater
	var wp := g.water
	HomeWater.hold = true
	_all_in(g)
	_calm(g, D.WORK_END - 0.005)
	wp.force = true   # (for now parties are sent by hand only)
	wp.survey()
	_ok(not wp.places.is_empty(), "there is a place to play in the water (%s)" % ", ".join(wp.places.map(func(p: WaterPlay.Place) -> String: return p.kind)))
	if wp.places.is_empty():
		return
	var pl: WaterPlay.Place = wp.places[0]
	var well: Game.Bld = _wells(g)[0]
	for b in _wells(g):
		b.stock["air"] = g.piles.unit(b) * 6.0
	for b in _homes(g):
		b.stock["air"] = 0.4 * w.use(b)
	# somebody whom either could have at this moment: a party would take them, and they would go for water
	var both := func(kin: bool) -> Agents.Unit:
		for u: Agents.Unit in (g.agents.kin if kin else g.agents.folk):
			if u.home != null and w.is_home(u.home) and wp.at_ease(u):
				HomeWater.hold = false
				var goes := w.send(u)
				HomeWater.hold = true
				if goes:
					w.stop(w.trips[u])
					return u
		return null
	var met: Array = [null, null]
	await _run(m, 90.0, func() -> bool:
		g.sky.t = D.WORK_END - 0.005   # (the hour stands still until two such are met with)
		for k in 2:
			if met[k] == null or not wp.at_ease(met[k]):
				met[k] = both.call(k == 1)
		return met[0] != null and met[1] != null)
	var one: Agents.Unit = met[0]
	var old: Agents.Unit = met[1]
	_ok(one != null and old != null, "a grown villager and an old one of a family are free both for a party and for the water")
	if one == null or old == null:
		wp.force = false
		return
	# 1. while they are out for water no party calls them
	var called: PackedStringArray = []
	for u: Agents.Unit in [one, old]:
		for st: int in STAGES:
			var tr := w.place(u, well, w.kind_of(u), st)
			if wp.at_ease(u):
				called.append("%s, %s" % [u.role, STAGES[st]])
			w.stop(tr)
	_ok(called.is_empty(), "nobody who is out for water is called to a party, at any stage of it (%s)" % ("none" if called.is_empty() else "; ".join(called)))
	# 2. at play they are not sent for water, whatever the jar says
	var home := one.home
	home.stock["air"] = 0.0
	w.place(one, well, 0, HomeWater.BACK)
	var bore := one.loot
	var gr := wp.spawn(pl.kind, [one], [], true)   # (by force, with a full pot on the way home)
	_ok(gr != null and one.director == wp and one.wt == 0 and not w.trips.has(one) and one.pack == "" and one.loot <= 0.0 and bore > 0.0 and w.jar(home) >= bore - 1.0, "taken for a party by force with a full pot: the water (%.0f) is in the jar (%.1f), and nothing in the hands ('%s')" % [bore, w.jar(home), one.pack])
	home.stock["air"] = 0.0
	HomeWater.hold = false
	var wanted := w.wants(home) and w.source(home) != null
	var sent := w.send(one)
	HomeWater.hold = true
	_ok(wanted and not sent and one.wt == 0 and one.director == wp, "at play in the water nobody is sent for water, though the jar at home is empty")
	wp.clear()
	_all_in(g)
	await _run(m, 2.0)
	# 3. both at once, each choosing for itself: never the same person
	_calm(g, D.WORK_END - 0.005)
	for b in _homes(g):
		b.stock["air"] = 0.4 * w.use(b)
	wp.survey()
	wp.force = false
	wp.eager = true
	for p: WaterPlay.Place in wp.places:
		p.wait = 0.0
	HomeWater.hold = false
	var n := [0, 0, 0]   # the most out for water, the most at play, the steps with both
	var twice: PackedStringArray = []
	await _run(m, 60.0, func() -> bool:
		if g.sky.t > 0.515:
			g.sky.t = 0.515   # (parties set out until 0.52)
		var playing := 0
		for q: WaterPlay.Group in wp.groups:
			for e: WaterPlay.Mem in q.mem:
				playing += 1
				if w.trips.has(e.u) or e.u.wt != 0 or e.u.pack != "":
					twice.append("%s at play with '%s', stage %d" % [e.u.role, e.u.pack, e.u.wt])
		for u: Agents.Unit in w.trips:
			if u.director != null:
				twice.append("%s out for water, borrowed" % u.role)
		n[0] = maxi(n[0], w.trips.size())
		n[1] = maxi(n[1], playing)
		n[2] += int(playing > 0 and not w.trips.is_empty())
		return twice.size() > 5)
	_ok(twice.is_empty() and n[0] > 0 and n[1] > 0 and n[2] > 0, "both at once of an afternoon, up to %d out for water and %d at play: never the same person (%s)" % [n[0], n[1], "none" if twice.is_empty() else "; ".join(twice)])
	wp.eager = false
	wp.clear()
	HomeWater.hold = true
	_all_in(g)

# ---------- a. the jar ----------

static func _use(m: Node) -> void:
	var g: Game = m.game
	var w := g.homewater
	HomeWater.hold = true
	_all_in(g)   # (whoever was out already when the check began)
	_calm(g, 0.1)
	var before := {}
	for b in g.blds:
		if w.is_home(b):
			before[b] = [w.jar(b), b.res]
	var d0: float = g.sky.t
	await _run(m, 60.0)
	var gone: float = fposmod(g.sky.t - d0, 1.0)   # the share of a day that went by
	var worst := 0.0
	var shown := 0
	var kinds := {}
	for b: Game.Bld in before:
		if b.res != int(before[b][1]):
			continue   # (somebody moved in or out meanwhile)
		var fell: float = float(before[b][0]) - w.jar(b)
		var due: float = float(before[b][1]) * HomeWater.USE * gone
		worst = maxf(worst, absf(fell - due))
		if not kinds.has(b.res) and shown < 4:
			kinds[b.res] = true
			shown += 1
			print("    a %s of %d people: the jar fell by %.2f in %.3f of a day (%.2f a day; %d people x %.0f = %.0f)" % [b.id, b.res, fell, gone, fell / gone, b.res, HomeWater.USE, b.res * HomeWater.USE])
	_ok(worst < 0.05 and kinds.size() >= 2, "every jar goes down by the number of people in the house, %.0f a day each (worst off by %.3f; houses of %s people)" % [HomeWater.USE, worst, str(kinds.keys())])
	var some: Game.Bld = _homes(g)[0]
	var late: Array = []   # (a load must fit into the jar as soon as a trip is wanted, whatever the house)
	for b in _homes(g):
		if w.room(b) - HomeWater.TRIP < HomeWater.LOW_DAYS * g.beds(b) * HomeWater.USE - 0.01:
			late.append("%s for %d, jar %d" % [b.id, g.beds(b), int(w.room(b))])
	_ok(late.is_empty(), "in every house a whole load fits into the jar from %.0f days down %s" % [HomeWater.LOW_DAYS, str(late)])
	_ok(w.room(some) >= HomeWater.JAR_LEAST and is_equal_approx(w.days(some), w.jar(some) / (some.res * HomeWater.USE)), "its card: %s" % str(w.row(some).get("text", w.row(some))))
	HomeWater.hold = false

# ---------- b. a trip ----------

## What was taken at this building as "short" loads, by the list of the last loads (emptied when the part began).
static func _short_loads(g: Game, uid: int) -> float:
	var n := 0.0
	for e: Array in g.piles.log:
		if e[1] == "air" and e[2] == "short" and int(e[0]) == uid:
			n += float(e[4])
	return n

static func _fetch(m: Node) -> void:
	var g: Game = m.game
	var a := g.agents
	var w := g.homewater
	# 1. from a Well, after work
	_all_in(g)
	_calm(g, D.WORK_END - 0.004)
	for b in _wells(g):
		b.stock["air"] = g.piles.unit(b) * 4.0
	# (the stores hold plenty, as on most days: the keepers carry nothing off meanwhile, and a store is a place with water too)
	g.res["air"] = float(D.B["perigi"]["enough"]) + 20.0
	var home: Game.Bld = null
	var near := 1e9
	var store := 1e9
	for h in _homes(g):   # the home that has a Well nearer than any store, by the most
		var dw := 1e9
		var ds := 1e9
		for b in g.blds:
			if g.works.is_site(b):
				continue
			if b.id == "perigi":
				dw = minf(dw, g.door(h).distance_to(g.door(b)))
			elif D.is_store(b.id):
				ds = minf(ds, g.door(h).distance_to(g.door(b)))
		if h.res >= 4 and dw - ds < near - store:
			home = h
			near = dw
			store = ds
	home.stock["air"] = 0.4 * w.use(home)
	var src := w.source(home)
	_ok(near < store and src != null and src.id == "perigi" and absf(g.door(home).distance_to(g.door(src)) - near) < 0.01, "the nearest water for the %s at %d,%d is the Well at %s, %.1f tiles off (the nearest store is %.1f off)" % [home.id, home.i, home.j, str(Vector2i(src.i, src.j)) if src != null else "?", near, store])
	g.piles.log.clear()
	var got0 := w.fetched
	var jar0 := w.jar(home)
	var stages := {}
	var who: Array = [null]
	var wrong: Array = []
	var others := [0]
	var note := [""]
	var ticks := [0]
	var t := await _run(m, 240.0, func() -> bool:
		ticks[0] += 1
		if ticks[0] == 240 and who[0] == null:
			note[0] = _why_home(g, home)
		for u: Agents.Unit in w.trips:
			var tr: HomeWater.Trip = w.trips[u]
			if tr.home != home:
				others[0] += 1
				continue
			who[0] = u
			stages[u.wt] = true
			if u.wt in [HomeWater.OUT, HomeWater.STEP, HomeWater.BACK]:
				if u.state != "haul" or Cargo.good(u.pack.get_slice("/", 0)) != "air" or u.cargo != "air" or Cargo.bear(u.pack) != u.bear:
					wrong.append("stage %d: state %s, pack '%s', cargo '%s'" % [u.wt, u.state, u.pack, u.cargo])
			elif u.wt != HomeWater.STORE and u.pack != "" and tr.t > Cargo.DOWN_LEN + 0.5:
				wrong.append("stage %d with '%s' in hand" % [u.wt, u.pack])
			if u.work != null and g.on_shift(u.work) and not a.on_holiday(u):
				wrong.append("%s went in working hours" % a.name_of(u))
		return who[0] != null and not w.trips.has(who[0]) and w.fetched > got0)
	var u: Agents.Unit = who[0]
	_ok(u != null and u.home == home and u.role in ["villager", "kin"], "somebody of the household went: %s (%s)%s" % [a.name_of(u) if u != null else "nobody", ("work at the " + u.work.id) if u != null and u.work != null else "no work", "" if u != null else " " + note[0]])
	var want := [HomeWater.HOME, HomeWater.OUT, HomeWater.STEP, HomeWater.DRAW, HomeWater.BACK, HomeWater.POUR]
	_ok(want.all(func(s: int) -> bool: return stages.has(s)) and wrong.is_empty(), "home for the vessel, to the Well with it, to the rim, drawing, back, pouring: all seen in %.0f s, the vessel a load in hand on the way %s%s" % [t, str(wrong.slice(0, 3)), "" if stages.size() >= 6 else " (stages %s; %s)" % [str(stages.keys()), w.ended]])
	var left := _short_loads(g, src.uid)
	var gain := w.fetched - got0
	_ok(gain > 0.0 and absf(gain - left) < 0.01 and absf(gain - HomeWater.TRIP) < 0.01, "the Well gave %.1f (as \"short\" loads), the jar gained %.1f: one trip of %.0f%s" % [left, gain, HomeWater.TRIP, "" if absf(gain - left) < 0.01 else " (the Well is %d; loads %s)" % [src.uid, str(g.piles.log.slice(-6))]])
	_ok(w.jar(home) > jar0 + gain - w.use(home) * 0.5 and u != null and u.loot <= 0.0 and u.pack == "", "the jar holds %.1f now (%.1f before), and their hands are empty" % [w.jar(home), jar0])
	_ok(others[0] == 0, "nobody of a house with a full jar went")
	_ok(not g.piles.carried.has("none"), "no load without a reason: %s" % str(g.piles.carried))
	# 2. from the stores, when there is no Well with water: counted out of the town's stores, the last of it left alone
	HomeWater.hold = true
	_all_in(g)
	_staff(g, 0)
	await _run(m, 2.0)
	_calm(g, D.WORK_END - 0.004)
	g.res["air"] = HomeWater.KEEP + HomeWater.BUCKET + 5.0   # (less than a whole load is to spare)
	home = _home_by(g, "")
	home.stock["air"] = 0.3 * w.use(home)
	src = w.source(home)
	_ok(src != null and D.is_store(src.id), "no Well has water: the nearest is a store, the %s" % (src.id if src != null else "?"))
	got0 = w.fetched
	var res0 := float(g.res["air"])
	HomeWater.hold = false
	var seen := [false]
	who[0] = null
	t = await _run(m, 240.0, func() -> bool:
		for v: Agents.Unit in w.trips:
			who[0] = v
			seen[0] = seen[0] or v.wt == HomeWater.STORE
		return who[0] != null and not w.trips.has(who[0]) and w.fetched > got0)
	gain = w.fetched - got0
	_ok(seen[0] and gain > 0.0 and absf((res0 - float(g.res["air"])) - gain) < 0.01, "from the store by the usual carrying job: the stores fell by %.1f, the jar gained %.1f (%.0f s)" % [res0 - float(g.res["air"]), gain, t])
	_ok(absf(float(g.res["air"]) - HomeWater.KEEP) < 0.01 and gain < HomeWater.TRIP, "the stores held %.0f: only %.0f went, the last %.0f are the workshops'" % [res0, gain, HomeWater.KEEP])
	home.stock["air"] = 0.2 * w.use(home)
	_ok(w.source(home) == null, "with %.0f in the stores and no Well, there is none for a home" % float(g.res["air"]))
	_staff(g, 99)
	# 3. at first light: a jar that lasts until the evening waits for it; one that does not is seen to before work
	var changed := _busy_house(g)
	home = changed[0]
	_ok(home != null, "a household where everybody grown goes to work at first light: the %s of %d" % [home.id if home != null else "?", home.res if home != null else 0])
	if home == null:
		return
	var went: Array = []
	for days: float in [0.9, 0.3]:
		HomeWater.hold = true
		_all_in(g)
		_calm(g, D.SLEEP_AT + 0.05)
		await _run(m, 20.0)   # (to bed)
		_calm(g, D.WAKE_AT - 0.004)
		g.res["air"] = float(D.B["perigi"]["enough"]) + 20.0
		home.stock["air"] = days * w.use(home)
		HomeWater.hold = false
		who[0] = null
		got0 = w.fetched
		await _run(m, 60.0 if days > 0.5 else 200.0, func() -> bool:
			for v: Agents.Unit in w.trips:
				if w.trips[v].home == home:
					who[0] = v
			return who[0] != null and not w.trips.has(who[0]))
		went.append([who[0], w.fetched - got0, g.sky.t])
	_ok(went[0][0] == null, "at first light, 0.9 of a day in the jar: enough until the evening, everybody goes to work")
	u = went[1][0]
	_ok(u != null and u.work != null and u.work.id != "perigi" and absf(went[1][1] - HomeWater.TRIP) < 0.01 and w.jar(home) > 0.0, "at first light, 0.3 of a day in the jar: one of them goes before work (%s, who works at the %s) and brings %.0f; the jar holds %.1f at %.3f of the day%s" % [a.name_of(u) if u != null else "nobody", u.work.id if u != null and u.work != null else "?", went[1][1], w.jar(home), went[1][2], "" if u != null else " " + _why_home(g, home)])
	for two: Array in changed[1]:
		_change_homes(two[0], two[1])

## A household whose grown people all begin work at first light, so that nobody of it is at leisure then. Most have an old
## one or somebody with other hours: those change homes for a while with people of other houses. [the home, who changed].
static func _busy_house(g: Game) -> Array:
	var a := g.agents
	var fits := func(v: Agents.Unit) -> bool:
		return v.role == "villager" and v.age == 1 and v.ill <= 0.0 and v.work != null and not (v.work.id in ["perigi", "pemburu"]) and is_equal_approx(float(D.shift(v.work.id)[0]), D.WAKE_AT) and not a.on_holiday(v)
	var all: Array = a.folk + a.kin
	var home: Game.Bld = null
	var fewest := 99
	for h in _homes(g):
		var own := all.filter(func(v: Agents.Unit) -> bool: return v.home == h)
		var grown := own.filter(func(v: Agents.Unit) -> bool: return v.age > 0)
		var n := grown.filter(func(v: Agents.Unit) -> bool: return not fits.call(v)).size()
		if h.res >= 4 and h.res < 10 and grown.size() - n >= 2 and n < fewest:
			fewest = n
			home = h
	if home == null:
		return [null, []]
	var swaps: Array = []
	for v: Agents.Unit in all:
		if v.home != home or v.age == 0 or fits.call(v):
			continue
		var other: Agents.Unit = null
		for o: Agents.Unit in all:   # (a villager for a villager, and a child for an old one)
			if o.home != null and o.home != home and o.role == v.role and (fits.call(o) if v.role == "villager" else o.age == 0):
				other = o
				break
		if other == null:
			return [null, swaps]
		_change_homes(v, other)
		swaps.append([v, other])
	return [home, swaps]

static func _change_homes(p: Agents.Unit, q: Agents.Unit) -> void:
	var h := p.home
	p.home = q.home
	q.home = h

# ---------- c. short of water ----------

static func _short(m: Node) -> void:
	var g: Game = m.game
	var w := g.homewater
	HomeWater.hold = true
	_all_in(g)
	_calm(g, 0.2)
	w.grace = 0
	w.tick(0.6)
	g._refresh_needs()
	var h0 := g.happy
	var pop0 := g.pop
	var sick0 := g.sick
	_ok(w.shorts() == 0 and w.dip() == 0.0, "every jar full: no home is short (happiness %.1f)" % h0)
	var homes := _homes(g)
	# half of them dry
	var people := 0
	for k in homes.size():
		if k % 2 == 0:
			homes[k].stock["air"] = 0.0
			people += homes[k].res
	w.tick(0.6)
	g._refresh_needs()
	var part := HomeWater.DIP * people / float(g.pop)
	@warning_ignore("integer_division")
	_ok(w.shorts() == (homes.size() + 1) / 2 and absf((h0 - g.happy) - part) < 0.01, "%d of %d homes dry (%d of %d people): happiness %.2f lower (%.1f x that share = %.2f)" % [w.shorts(), homes.size(), people, g.pop, h0 - g.happy, HomeWater.DIP, part])
	# all of them
	for b in homes:
		b.stock["air"] = 0.0
	w.tick(0.6)
	g._refresh_needs()
	_ok(w.shorts() == homes.size() and absf((h0 - g.happy) - minf(HomeWater.DIP, h0)) < 0.01 and HomeWater.DIP <= 5.0, "every home dry: happiness %.1f lower, the most it can be (%.1f)" % [h0 - g.happy, HomeWater.DIP])
	var no := Chain.lack(g, homes[0])
	_ok(no.get("marks", []) == ["air"] and str(no.get("say", "")) != "", "the home's card says so: '%s'; its row: '%s'" % [no.get("say", ""), str(w.row(homes[0]).get("text", ""))])
	var well: Game.Bld = _wells(g)[0]
	_ok(str(Chain.lack(g, well).get("say", "")) == L.t("water_short_n", [homes.size()]), "the Well's card: '%s'" % Chain.lack(g, well).get("say", ""))
	_ok((Chain.steps("rumah")[0] as Array) == ["air"] and Chain.uses("air")[0] == "homes", "the line of a home begins with water, and water is %s" % Chain._all_of(Chain.uses("air")))
	await _run(m, 20.0)
	_ok(g.pop == pop0 and not g.needs.has("air") and not D.NEEDS.has("air"), "nothing harsh comes of it: %d people as before, and water is no need that can make anybody ill or leave (ill for other reasons: %d, %d before)" % [g.pop, g.sick, sick0])
	# days of grace
	w.grace = g.day + 3
	w.tick(0.6)
	g._refresh_needs()
	_ok(w.shorts() == 0 and absf(g.happy - h0) < 0.01, "in the days of grace no home counts as short (happiness %.1f)" % g.happy)
	w.grace = 0
	# it mends with a fill
	for b in homes:
		w.fill(b, HomeWater.TRIP)
	w.tick(0.6)
	g._refresh_needs()
	_ok(w.shorts() == 0 and absf(g.happy - h0) < 0.01, "one load in every jar: nobody is short, happiness is %.1f again" % g.happy)
	HomeWater.hold = false

# ---------- d. calm ----------

static func _festival(m: Node) -> void:
	var g: Game = m.game
	var a := g.agents
	var w := g.homewater
	_all_in(g)
	_calm(g, D.WORK_END - 0.004)
	g.res["air"] = 150.0
	for b in _wells(g):
		b.stock["air"] = g.piles.unit(b) * 6.0
	for b in _homes(g):
		b.stock["air"] = 0.5 * w.use(b)
	w.most = 0
	var over := [0]
	var top := [0]
	await _run(m, 45.0, func() -> bool:
		top[0] = maxi(top[0], w.trips.size())
		if w.trips.size() > w.cap():
			over[0] += 1
		return false)
	_ok(over[0] == 0 and top[0] >= 2 and w.most <= w.cap(), "every jar low, %d homes: never more than %d on the road at once (the cap is %d for %d people)%s" % [_homes(g).size(), top[0], w.cap(), g.pop, "" if top[0] >= 2 else " " + _why_not(g)])
	# a scene somewhere in the kampung that is no feast's and no funeral's keeps nobody from the Well...
	var act := Festival.Act.new()
	act.key = "main"
	act.mid = g.find("istana").center()
	_no_feast(g)
	g.fest.acts.append(act)
	await _run(m, 1.5)
	_ok(not w.quiet() and not w.trips.is_empty(), "a wedding or an evening's show elsewhere: they go on (%d out)" % w.trips.size())
	# ...a funeral does (as a scene of a feast day, a raid and a tiger do)
	_still = false
	g.fest.events.now = {"kind": "funeral", "comm": "melayu", "home": "0,0", "day": g.day}
	await _run(m, 1.5)
	var walking := 0
	var during := [0]
	for u: Agents.Unit in a.folk + a.kin:
		if u.wt != 0 or u.state == "water" or (u.pack != "" and Cargo.good(u.pack.get_slice("/", 0)) == "air" and u.cargo == "air" and u.src != null and u.src.id != "perigi"):
			walking += 1
	await _run(m, 20.0, func() -> bool:
		during[0] = maxi(during[0], w.trips.size())
		return false)
	_ok(walking == 0 and during[0] == 0 and w.trips.is_empty(), "a funeral begins: within a moment nobody is out for water, and nobody sets out while it lasts (%d, %d)" % [walking, during[0]])
	g.fest.acts.erase(act)
	_no_feast(g)
	_still = true
	g.tiger_cd = 4.0
	var tiger := w.quiet()
	g.tiger_cd = -1.0
	_ok(tiger and not w.quiet(), "a tiger is heard near the kampung: nobody goes; it is gone: they may")
	g.sky.t = D.WORK_END - 0.004   # (the end of the day's work once more: that is when most of them think of it)
	await _run(m, 50.0, func() -> bool: return w.trips.size() > 0)
	_ok(w.trips.size() > 0, "the scene is over: they go again%s" % ("" if w.trips.size() > 0 else " " + _why_not(g)))
	HomeWater.hold = true
	await _run(m, 150.0, func() -> bool: return w.trips.is_empty())
	_ok(w.trips.is_empty(), "those who were out come home and pour")
	HomeWater.hold = false

# ---------- e. saves, and the short run ----------

static func _save(m: Node) -> void:
	var g: Game = m.game
	var w := g.homewater
	var homes := _homes(g)
	# today's save keeps the jars, the dry ones too
	homes[0].stock["air"] = 0.0
	homes[1].stock["air"] = 7.5
	w.grace = g.day + 2
	var d: Variant = JSON.parse_string(g.save_text())
	_ok(typeof(d) == TYPE_DICTIONARY and typeof((d as Dictionary).get("homewater")) == TYPE_DICTIONARY, "the save has the households' water: %s" % str((d as Dictionary).get("homewater")).left(90))
	var kept := 0.0
	for e: Array in d["blds"]:
		if int(e[2]) == homes[1].i and int(e[3]) == homes[1].j:
			kept = float((e[8] as Dictionary).get("air", -1.0))
	homes[0].stock.erase("air")   # (as a building comes back from a save: an empty stock is not written)
	w.grace = 0
	w.load_from(d["homewater"])
	_ok(absf(kept - 7.5) < 0.01 and homes[0].stock.has("air") and w.jar(homes[0]) == 0.0 and w.grace == g.day + 2, "read back: the dry jar is dry, the other holds %.1f, the days of grace are kept" % kept)
	# a save from before: no "homewater" at all, no jar in any house
	for b in g.blds:
		if w.is_home(b):
			b.stock.erase("air")
	var told: Array = []
	var hear := func(text: String, _kind: int) -> void: told.append(text)
	g.toast.connect(hear)
	w.load_from(null)
	var full := 0
	for b in homes:
		if absf(w.jar(b) - w.room(b)) < 0.01:
			full += 1
	_ok(full == homes.size() and w.shorts() == 0 and w.grace == 0 and told.is_empty(), "a kampung saved before households used water, with Wells: all %d jars full, nothing to tell" % full)
	# ...and one without a Well: told once, a week before any home counts as short
	var wells := _wells(g)
	for b in wells:
		g.blds.erase(b)
	for b in homes:
		b.stock.erase("air")
	w.load_from(null)
	_ok(told.size() == 1 and told[0] == L.t("water_well") and w.grace == g.day + HomeWater.GRACE, "...and without a Well: told once ('%s'), nobody short before day %d (today is day %d)" % [str(told[0] if not told.is_empty() else "").left(44), w.grace, g.day])
	for b in homes:
		b.stock["air"] = 0.0
	w.tick(0.6)
	_ok(w.shorts() == 0 and not w.short(homes[0]), "every jar empty in those days: no home is short")
	for b in wells:
		g.blds.append(b)
	g.toast.disconnect(hear)
	w.grace = 0
	# a short run: none of it
	var run := g.run
	g.run = Cabaran.make(Cabaran.ALL.keys()[0])
	var jar0 := 5.0
	homes[0].stock["air"] = jar0
	w.tick(30.0)
	var h1 := g.happy - w.dip()
	var free: Agents.Unit = null
	for u in g.agents.folk:
		if u.home == homes[0]:
			free = u
	_ok(not w.on() and w.jar(homes[0]) == jar0 and w.dip() == 0.0 and w.row(homes[0]).is_empty() and not w.short(homes[0]) and (free == null or not w.send(free)) and w.short_line() == "" and w.note() == "",
		"on a short run households use no water: the jar stays at %.0f, no row, no dip (happiness %.1f), nobody sets out" % [w.jar(homes[0]), h1])
	g._make_node(homes[0])
	w.tick(2.0)
	var plain := HomeWater.of(homes[0]) == null and homes[0].mesh.mesh == Models.mesh(homes[0].id, homes[0].lvl, homes[0].variant)
	g.run = run
	g._make_node(homes[0])
	w._show(homes[0])
	var ours := HomeWater.of(homes[0]) != null and homes[0].mesh.mesh != Models.mesh(homes[0].id, homes[0].lvl, homes[0].variant)
	g.run = Cabaran.make(Cabaran.ALL.keys()[0])
	_ok(plain and (ours or homes[0].id != "rumah"), "on a short run the house stands as it always did, its jar part of it; in the kampung the jar is one that shows what is in it")
	var was := [float(g.res["air"]), wells[0].prog, wells[0].workers]
	g.res["air"] = float(D.B["perigi"]["enough"]) + 1.0
	wells[0].prog = 0.0
	wells[0].stock.erase("air")
	if wells[0].workers == 0:
		wells[0].workers = 1
	g.sky.t = 0.2
	var there := g.idle_reason(wells[0])
	g.run = run
	var here := g.idle_reason(wells[0])
	_ok(there == "enough" and here == "", "a Well with %d in the stores: on a short run it stops ('%s') as it always did; in the kampung it goes on while there is room at it ('%s')" % [int(g.res["air"]), there, here])
	g.res["air"] = was[0]
	wells[0].prog = was[1]
	wells[0].workers = was[2]
	g.run = run
	for b in homes:
		b.stock["air"] = w.room(b)
	w.tick(0.6)

# ---------- f. how many people a Well serves ----------

static func _level(g: Game, b: Game.Bld, lvl: int) -> void:
	if b.lvl != lvl:
		b.lvl = lvl
		g._make_node(b)

## The big town is cut down to a kampung of `people`: ONE Well (the one nearest a store), the five workshops of today
## that take water, at their first level and fully manned, houses of `home_lvl` for just so many, and as many of the
## other work sites manned as there are hands left (two stay free).
static func _hamlet(m: Node, people: int, home_lvl: int) -> Game.Bld:
	var g: Game = m.game
	HomeWater.hold = true
	_all_in(g)
	var well: Game.Bld = null
	var bd := 1e9
	for b in _wells(g):
		for s in g.blds:
			if D.is_store(s.id) and g.door(b).distance_to(g.door(s)) < bd:
				bd = g.door(b).distance_to(g.door(s))
				well = b
	var beds := 0
	for b in g.blds.duplicate():
		if not g.blds.has(b):
			continue
		if (b.id == "perigi" and b != well) or b.id == "rumah_panjang" or (b.id == "rumah" and beds >= people):
			g.demolish(b)
		elif b.id == "rumah":
			_level(g, b, home_lvl)
			beds += g.beds(b)
		elif b.id == "perigi" or D.B[b.id].get("in", {}).has("air"):
			_level(g, b, 1)
	g.troops = 0
	g._grow_t = -1e6   # (nobody new moves in)
	g.pop = mini(people, beds)
	g.recompute()
	var free := g.pop - 2
	for b in g.blds:
		b.workers = 0
	for turn in 2:
		for b in g.blds:
			var first: bool = b.id == "perigi" or D.B[b.id].get("in", {}).has("air")
			if first == (turn == 0) and D.B[b.id].has("workers") and not g.works.is_site(b):
				b.workers = mini(D.slots(b.id, b.lvl), free)
				free -= b.workers
	g.recompute(false)
	g.agents.sync()
	for b in g.blds:
		var want := g.wants(b)
		for r: String in want:
			b.stock[r] = float(want[r])
	HomeWater.hold = false
	if m.arg("near") == "":
		m.rig.target = Vector3(2, 0, 2)   # (the camera looks elsewhere: people far from it are not moved limb by limb, and the days go by faster)
	m.rig._has_goal = false
	return well

## So many days in a kampung of `people` with one Well. Returns [most homes short at once, the days of water
## in the jars at the end (they begin with 1.5), seconds workshops stood still without water in the house, loads fetched a day, water the Well made a day,
## home-seconds short, people, what the workshops used a day, the days of water in the emptiest jar at its lowest, of the
## seconds workshops stood: those in which they were in want of water (none to fetch, or nobody bringing any), people at the beginning].
static func _days(m: Node, people: int, home_lvl: int, days: int) -> Array:
	var g: Game = m.game
	var w := g.homewater
	var well := _hamlet(m, people, home_lvl)
	await _run(m, 3.0)
	_calm(g, D.WAKE_AT + 0.003)
	for b in _homes(g):
		b.stock["air"] = w.use(b) * 1.5   # (a day and a half of water in every jar)
	well.stock["air"] = g.piles.unit(well) * 2.0
	g.res["air"] = 100.0
	w.grace = 0
	w.tick(0.6)   # (the count of the homes that are short is this kampung's own, not that of the one looked at before)
	var began := g.pop
	var day0 := g.day
	var made0 := float(g.piles.made.get("air", 0.0))
	var got0 := w.fetched
	var most := [0]
	var dry := [0.0]
	var starved := [0.0]
	var used := [0.0]
	var held := {}
	var skipped := {}
	var by_day: PackedStringArray = []
	var last := [g.day]
	var makes := ["keris", "ubat", "tuak", "makanan"]
	var dries := {}
	var tells := [0]
	var low := [99.0]
	var bare := [0.0]
	var spent := {}   # what the Well's keeper does with the shift, in seconds
	await _run(m, DaySky.DAY_LEN * days * 1.2, func() -> bool:
		var dt := m.get_process_delta_time()   # (no feast in these days either: its scenes keep everybody from the Well for some hours)
		for r: String in makes:   # (the workshops never have "enough": they work, and take water, all day)
			g.res[r] = minf(float(g.res[r]), 6.0)
		for r: String in ["padi", "cili", "ikan", "rempah", "timah", "kayu", "daging"]:
			g.res[r] = maxf(float(g.res[r]), 200.0)
		if g.on_shift(well):
			var who: Array = g.agents.folk.filter(func(u: Agents.Unit) -> bool: return u.work == well)
			var at: String = "nobody" if who.is_empty() else "%s age %d" % [who[0].state, who[0].age]
			if at.begins_with("work") and g.idle_reason(well) != "":
				at += " idle " + g.idle_reason(well)
			spent[at] = float(spent.get(at, 0.0)) + dt / days
		for b in _homes(g):
			low[0] = minf(low[0], w.days(b))
			if w.short(b) != dries.has(b):
				if dries.has(b):
					print("      a home of %d has water again after %.0f s" % [b.res, g.agents.clock - float(dries[b])])
					dries.erase(b)
				else:
					dries[b] = g.agents.clock
					if tells[0] < 6:   # (the first few: which home, when, and what keeps its people)
						tells[0] += 1
						print("      a home of %d is short, day %d %s" % [b.res, g.day - day0 + 1, _why_home(g, b)])
		most[0] = maxi(most[0], w.shorts())
		dry[0] += w.shorts() * dt
		for b: Game.Bld in g.blds:
			if b.workers > 0 and D.B[b.id].get("in", {}).has("air"):
				var have := g.stock_of(b, "air")
				if held.has(b) and have < float(held[b]):
					used[0] += float(held[b]) - have
				held[b] = have
				if have < float(D.B[b.id]["in"]["air"]) and g.on_shift(b):
					starved[0] += dt
					# in want of water: there is none for it to fetch, or somebody is at their post and nobody brings any. (Else it
					# is on its way, or its own people are all out with other goods: so a workshop's day goes, with any number of Wells.)
					if g.piles.reach(b, "air") < float(D.B[b.id]["in"]["air"]) or (not g.agents.on_way(b, "air") and g.agents.folk.any(func(u: Agents.Unit) -> bool: return u.work == b and u.state == "work")):
						bare[0] += dt
		if g.day != last[0]:
			last[0] = g.day
			by_day.append("day %d: %d short, stores %d, at the Well %d" % [g.day - day0, w.shorts(), int(g.res["air"]), int(g.stock_of(well, "air"))])
		# the dead of night, when nothing is made or carried, is passed over (the households use their water all the same)
		if not skipped.has(g.day) and g.phase() == "sleep" and g.sky.t > 0.68 and g.sky.t < 0.9 and w.trips.is_empty():
			skipped[g.day] = true
			w.pass_time((0.955 - g.sky.t) * DaySky.DAY_LEN)
			g.sky.t = 0.955
		return g.day >= day0 + days and g.sky.t >= D.WAKE_AT and g.sky.t < 0.99, 12.0)
	var need := 0.0
	var have := 0.0
	for b in _homes(g):
		need += w.use(b)
		have += w.jar(b)
	print("    %d people in %d homes, one Well: %s" % [g.pop, _homes(g).size(), "; ".join(by_day)])
	var did: Array = spent.keys().filter(func(k: String) -> bool: return spent[k] >= 3.0)
	did.sort_custom(func(p: String, q: String) -> bool: return spent[p] > spent[q])
	print("    the keeper's shift, seconds a day: ", ", ".join(did.map(func(k: String) -> String: return "%s %.0f" % [k, spent[k]])))
	return [most[0], have / need, starved[0], (w.fetched - got0) / HomeWater.TRIP / days, (float(g.piles.made.get("air", 0.0)) - made0) / days, dry[0], g.pop, used[0] / days, low[0], bare[0], began]

static func _supply(m: Node) -> void:
	var no := await _days(m, 60, 2, 4)   # (the larger kampung first: houses are taken down for the smaller)
	print("    %d people use %.0f a day; the five workshops took %.0f a day; the Well made %.0f a day" % [no[6], no[6] * HomeWater.USE, no[7], no[4]])
	var ok := await _days(m, 25, 1, 5)
	print("    %d people use %.0f a day; the five workshops took %.0f a day; the Well made %.0f a day" % [ok[6], ok[6] * HomeWater.USE, ok[7], ok[4]])
	_ok(ok[6] >= 24 and ok[6] <= 28 and ok[0] == 0 and ok[1] >= 1.5 and ok[9] < 30.0 and ok[7] > 50.0, "ONE Well, %d people and the workshops at full work, five days: enough (homes short at the worst %d, for %.0f home-seconds; the jars began with 1.5 days of water and hold %.1f at the end, the emptiest never had less than %.2f of a day; the workshops stood %.0f s for want of water, and %.0f s while it was on its way or their people were out with goods; %.1f loads a day fetched)" % [ok[6], ok[0], ok[5], ok[1], ok[8], ok[9], ok[2] - ok[9], ok[3]])
	# (in four days somebody may die of old age, or a child grow up, there as anywhere: sixty when it begins, and about as many after)
	_ok(no[10] == 60 and absi(no[6] - 60) <= 4 and no[0] > 0 and no[9] < 30.0, "ONE Well, 60 people (%d at the end), four days: not enough for the homes (%d of them short at the worst, %.0f home-seconds short; %.1f days in the jars at the end; %.1f loads a day fetched), and the workshops did not go without (they stood %.0f s for want of water, %.0f s while it was on its way)" % [no[6], no[0], no[5], no[1], no[3], no[9], no[2] - no[9]])
	_staff(m.game, 99)

## Who lives at this home and what each is at; whether it wants water and where from.
static func _why_home(g: Game, home: Game.Bld) -> String:
	var w := g.homewater
	var l: Array = []
	for u: Agents.Unit in g.agents.folk + g.agents.kin:
		if u.home == home:
			l.append("%s %s age %d %s%s%s" % [u.role, u.state, u.age, "free" if w._free(u) else "not free", " at work at " + u.work.id if u.work != null else "", " led" if u.led else ""])
	var src := w.source(home)
	return "(t %.3f %s; hold %s, quiet %s, rain %s; the home wants %s, jar %.1f; source %s; out %d of %d; %s)" % [g.sky.t, g.phase(), str(HomeWater.hold), str(w.quiet()), str(g.sky.raining), str(w.wants(home)), w.jar(home), src.id if src != null else "none", w.trips.size(), w.cap(), "; ".join(l)]

## Why nobody goes (when a check finds too few on the road): how many of the people pass each gate.
static func _why_not(g: Game) -> String:
	var w := g.homewater
	var n := {"free": 0, "home wants": 0, "source": 0, "all": 0}
	for u: Agents.Unit in g.agents.folk + g.agents.kin:
		if u.home == null:
			continue
		n["all"] += 1
		if w._free(u):
			n["free"] += 1
			if w.wants(u.home):
				n["home wants"] += 1
				if w.source(u.home) != null:
					n["source"] += 1
	var st := {}
	for u: Agents.Unit in g.agents.folk:
		st[u.state] = int(st.get(u.state, 0)) + 1
	return "(%s; states %s; t %.3f, phase %s; quiet %s, acts %d, feast %s; last end: %s)" % [str(n), str(st), g.sky.t, g.phase(), str(w.quiet()), g.fest.acts.size(), str(g.fest.today.get("id", "-")), w.ended]

## Review, for pictures: a scene of a trip is set up at the home nearest a Well, and the camera put on it.
##   draw: one of the household draws, two others wait and talk    wait: the same, a moment earlier
##   out / back: three on the road, each with another vessel       pour / feet: at the house jar
static func stage(m: Node, what: String) -> void:
	var g: Game = m.game
	var w := g.homewater
	var a := g.agents
	g.peace = true
	_no_feast(g)
	HomeWater.hold = true
	_all_in(g)
	var p := what.split(":")
	var kind := int(p[1]) if p.size() > 1 else 0
	var home := _home_by(g, "perigi")
	var well: Game.Bld = null
	for b in _wells(g):
		if well == null or g.door(b).distance_to(g.door(home)) < g.door(well).distance_to(g.door(home)):
			well = b
	if p.size() > 2:   # (the n-th Well, and the home nearest to it)
		well = _wells(g)[int(p[2]) % _wells(g).size()]
		for h in _homes(g):
			if g.door(h).distance_to(g.door(well)) < g.door(home).distance_to(g.door(well)):
				home = h
	if m.arg("home") != "":   # --home=3, --home=rumah_panjang, --home=3@1: the n-th home, or the first of a kind; at that level
		var which: String = m.arg("home").get_slice("@", 0)
		var kindred := _homes(g).filter(func(h: Game.Bld) -> bool: return which.is_valid_int() or h.id == which)
		home = kindred[int(which) % kindred.size()]
		if m.arg("home").contains("@"):
			_level(g, home, int(m.arg("home").get_slice("@", 1)))
	well.stock["air"] = g.piles.unit(well) * float(m.arg("pile", "3"))
	home.stock["air"] = w.use(home) * 0.6
	# who: of this house first, then of any; a woman for the pot on the head, a man for the pole
	var pick := func(kd: int, own: bool, taken: Array) -> Agents.Unit:
		for turn in 3:
			for u: Agents.Unit in a.folk:
				if taken.has(u) or u.home == null or not w.is_home(u.home) or u.age != 1 or u.led or (own and u.home != home):
					continue
				var fits: bool = (kd == 0 and u.fem) or (kd == 1 and not u.fem) or (kd == 2 and u.comm in HomeWater.BAMBOO)
				if fits or turn == 2 or (turn == 1 and kd == 2):
					return u
		return null
	var st: String = p[0]
	var taken: Array = []
	var at := g.door(well)
	match st:
		"draw", "wait":
			var u: Agents.Unit = pick.call(kind, true, taken)
			taken.append(u)
			if st == "draw":
				w.place(u, well, kind, HomeWater.DRAW)
			else:
				w.place(u, well, kind, HomeWater.WAIT, 0)
			for k in 2:
				var v: Agents.Unit = pick.call((kind + 1 + k) % 3, false, taken)
				if v != null:
					taken.append(v)
					w.place(v, well, (kind + 1 + k) % 3, HomeWater.WAIT, k + 1)
			at = w.draw_at(well).lerp(g.door(well), 0.35)
		"out", "back":
			for k in 3:
				var v: Agents.Unit = pick.call((kind + k) % 3, k == 0, taken)
				if v != null:
					taken.append(v)
					var tr := w.place(v, well, (kind + k) % 3, HomeWater.OUT if st == "out" else HomeWater.BACK, k)
					# (one behind the other on the open ground by the Well, for the picture)
					var way := (g.door(home) - g.door(well)).normalized()
					v.pos = g.door(well) + way * (1.5 + 0.8 * k) + Vector2(way.y, -way.x) * 0.25 * (k - 1)
					v.node.position = Vector3(v.pos.x, v.node.position.y, v.pos.y)
					if k == 1:
						at = v.pos
					if st == "out":
						a.go(v, a.apart(v, w.wait_at(well, k)))
					else:
						w._go_in(v, tr.home, w.pour_at(tr.home))
		"pour", "feet":
			var u: Agents.Unit = pick.call(kind, true, taken)
			w.place(u, well, kind, HomeWater.POUR if st == "pour" else HomeWater.FEET)
			at = u.pos
	m.rig.target = Vector3(at.x, 0, at.y)
	m.rig._has_goal = false
	print("HOMEWATER stage %s: home %s at %d,%d lvl %d turned %d, its jar's things turned %d; Well at %d,%d; camera %.1f,%.1f" % [what, home.id, home.i, home.j, home.lvl, int(rad_to_deg(home.rot)), int(rad_to_deg(g.homewater.jar_turn(home))), well.i, well.j, at.x, at.y])
