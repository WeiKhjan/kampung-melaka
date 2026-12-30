class_name ReviewRivers
extends RefCounted
## Longboats on the rivers of Borneo (BoatTrips) and the lighters at the Harbour (Lighters), as they are seen and checked.
##   --lighters=<from: ming ryukyu gujarat keling arab>[,<what the camera is on: pier ship boat both>[,<merchant 0/1>[,<deals 0/1>]]]
##       a ship of that country comes in now. For a picture: --mfilm=<come|work1|row1|work2|row2|work3|out|clear>+<seconds>:...
##       (ReviewMoving.film). A longboat: --site=4 --boat=4 (ReviewBoat), --mfilm=<board|out|turn|...>
##   --marketraft=1   the bamboo raft of the market evenings
##   --check=rivers [--part=long|lighters|raft]

static func pose(m: Node, a: String) -> void:
	if a == "off":   # (none all through: to lay a game beside one with them)
		Lighters.off = true
		return
	var g: Game = m.game
	var p := a.split(",")
	var from := p[0] if Story.ORIGIN.has(p[0]) else "ming"
	var on := p[1] if p.size() > 1 else "both"
	Lighters.merchant = int(p[2]) if p.size() > 2 else 1
	Lighters.watched = true
	var pel := g.find("pelabuhan")
	if pel == null:
		pel = ReviewBoat._put(m, "pelabuhan")
	if pel == null:
		print("LIGHTERS no harbour")
		return
	come(g, from)
	print("LIGHTERS a ship from %s; the harbour at %d,%d, level %d; room off shore: %s" % [from, pel.i, pel.j, pel.lvl, Lighters.room(g, pel)])
	if p.size() > 3 and p[3] == "1":
		for d: Dictionary in g.ship["deals"]:
			d["done"] = true
	var ag := g.agents
	ReviewMoving._phase = func() -> String:
		if ag._lighters == null:
			return "none"
		return ag._lighters.phase + (str(ag._lighters.visits) if ag._lighters.phase in ["work", "row"] else "")
	ReviewMoving._subject = func() -> Vector3:
		g.sky.next_rain = 99999.0
		var o := Vector3(pel.i, 0, pel.j)
		var l := ag._lighters
		if l != null and on.begins_with("boat"):
			var c: Lighters.Craft = l.boats[mini(int(on.substr(4)), l.boats.size() - 1)]
			return o + Vector3(c.pos.x, 0.2, c.pos.y)
		return o + {"pier": Vector3(1.5, 0.2, 4.4), "ship": Vector3(0.1, 0.3, 8.0), "house": Vector3(1.4, 0.2, 2.6)}.get(on, Vector3(0.9, 0.2, 6.2))

## --marketraft=1: the bamboo raft of the market evenings comes down now; --mfilm=<down|in|land|off|on>+<seconds>:...
static func pose_raft(m: Node) -> void:
	var g: Game = m.game
	var r := g.market_raft
	if r.market() == null:
		ReviewBoat._put(m, "tukar")
	Lighters.watched = true
	ReviewMoving._phase = func() -> String: return r.sail.state if r.sail != null else ("look" if r._looking else "none")
	ReviewMoving._subject = func() -> Vector3:
		g.sky.next_rain = 99999.0
		return Vector3(r.sail.pos.x, 0.2, r.sail.pos.y) if r.sail != null else Vector3(15, 0, 25)
	await ReviewBoat._frames(m, 30)   # (until every boat lies where it belongs)
	var ok := await r.start(true)
	print("RAFT %s; market %s; %s" % [ok, r.market().id if r.market() != null else "none", r._none])
	if not ok:
		print("RAFT ", "\n     ".join(r.note))
		return
	print("RAFT way %.1f long from %s, puts in after %.1f at %s, the bank %s" % [r.sail.long, r.sail.way[0], r.sail.stop, r.sail.berth, r.sail.bank])

## A ship comes in now, whatever the hour.
static func come(g: Game, from: String) -> void:
	var kind: String = Story.ORIGIN[from]["kind"]
	g.ship = {"kind": kind, "from": from, "t": 0.0, "docked": false, "deals": g.make_deals(kind)}
	g.agents.ship_arrive(kind, g.find("pelabuhan"))

## A plot for a landing whose boat has a good round: the longest one there is (not beside a bridge or in a pond).
static func landing_plot(g: Game) -> Vector2i:
	var t := g.terrain
	var probe := BoatTrips.new()
	var off := BoatTrips.land_off(t)
	for b in g.blds:
		if b.id in Solid.ON_WATER:
			off.append([Rect2(b.i, b.j, b.w(), b.d()).grow(2.0)])
	var l: Array = []
	for j in range(2, Terrain.N - 3):
		for i in range(2, Terrain.N - 3):
			if (i + j) % 2 == 1 or g.can_place("pangkalan", i, j) != "":
				continue
			var dir := t.near_water(i, j, 2, 2)
			if dir == Vector2i.ZERO:
				continue
			var bt := BoatTrips.Boat.new()
			bt.long = str(Terrain.site()["id"]) in BoatTrips.RIVERS
			var turn := Transform3D(Basis(Vector3.UP, atan2(float(dir.x), float(dir.y))), Vector3.ZERO)
			turn.origin = Vector3(i + 1.0, 0, j + 1.0) - turn.basis * Vector3(1.0, 0, 1.0)
			var w := turn * (BoatTrips.BERTH + Vector3(0, 0, BoatTrips.LONG_BERTH if bt.long else 0.0))
			bt.berth = Vector2(w.x, w.z)
			bt.berth_yaw = BoatTrips._yaw(Vector2(dir))
			var out := bt.berth + Vector2(dir) * 1.4
			if Terrain.water_dist(w.x, w.z) > -0.7 or not probe._clear(out, off):
				continue
			var near := 9.0
			for b: Vector2i in t.bridge:
				near = minf(near, Vector2(b).distance_to(bt.berth))
			l.append([minf(near, 9.0) + minf(3.0, -Terrain.water_dist(out.x, out.y)) + 0.01 * i, Vector2i(i, j), bt])
	l.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	var best := Vector2i(-1, -1)
	var most := 0.0
	var tried := 0
	for e: Array in l:
		if tried >= 6 or (best.x >= 0 and Vector2(best).distance_to(Vector2(e[1])) < 6.0):
			continue
		tried += 1
		var bt: BoatTrips.Boat = e[2]
		probe._plan_rounds(bt, off)
		var all := 0.0
		for r: PackedVector2Array in bt.rounds:
			all += minf(BoatTrips._length(r), 9.0)
		if all > most:
			most = all
			best = e[1]
	probe.free()
	return best

# ---------- the check ----------

static var bad: Array[String] = []

static func _ok(yes: bool, what: String) -> void:
	print("RIVERS %s %s" % ["ok  " if yes else "BAD ", what])
	if not yes:
		bad.append(what)

## --check=rivers: the longboat lies at the landings of its three rivers and nowhere else, its crew dips on one beat, a
## party gets in, sits and gets out, two boats that meet pass each other; and at the Harbour the lighters come with a ship
## and go with her, never more than two, with a merchant among the goods, while her trade is to the unit and to the second
## what it is without them. Saves made in the middle of either load well. In a run of Cabaran there are no lighters.
static func check(m: Node) -> void:
	bad.clear()
	ReviewBoat.bad.clear()
	var part: String = m.arg("part")
	m.game.sky.raining = false
	await ReviewBoat._frames(m, 10)
	if part in ["", "lighters"]:   # (first, in the big town the check was started with)
		await _trade(m)
		await _visit(m)
		await _no_room(m)
	if part in ["", "long", "raft"]:
		_where()
		for id: String in BoatTrips.RIVERS:
			await _river(m, id)
	Engine.time_scale = 1.0
	Lighters.off = false
	Lighters.merchant = -1
	Lighters.watched = false
	for s: String in ReviewBoat.bad:
		bad.append(s)
	print("RIVERS all well" if bad.is_empty() else "RIVERS %d wrong: %s" % [bad.size(), ", ".join(bad)])

# ---------- the Harbour ----------

## The kampung as a save holds it is put in the place of the one that stands (no time has passed in between).
static func _again(m: Node, text: String) -> void:
	var g: Game = m.game
	g.fest.stop_all(true)
	for b in g.blds:
		if b.node:
			b.node.queue_free()
	g.blds.clear()
	g.piers.clear()
	g.occ.clear()
	g.agents.clear_all()
	g.agents.folk.clear()
	var d: Dictionary = JSON.parse_string(text)
	d["time"] = Luck.date()
	_ok(g._load_from(d), "the save is read")

## One ship from her coming until the next has been told her hour: what she offered, what was struck, when she lay in and
## when she left, and what the stores held all along. The rest of the kampung stands still meanwhile, so that every
## difference there is would be the ship's.
static func _ledger(m: Node, text: String, off: bool) -> Dictionary:
	const STEP := 0.05
	var g: Game = m.game
	Lighters.off = off
	_again(m, text)
	g.set_process(false)
	seed(6262)
	g.ship_cd = 0.5
	var out := {"stores": [], "struck": [], "lit": 0, "boats": 0}
	var was := {}
	var docked := false
	for n in 3000:
		var t := n * STEP
		g._ship_tick(STEP)
		g.agents._ship(STEP)
		if g.agents._lighters != null:
			out["lit"] = 1
			out["boats"] = maxi(out["boats"], g.agents._lighters.landed + g.agents._lighters.shipped_out)
		if was.is_empty() and not g.ship.is_empty():
			out["came"] = snappedf(t, 0.001)
			out["from"] = g.ship["from"]
			out["deals"] = JSON.stringify(g.ship["deals"])
			was = g.ship
		if not docked and not was.is_empty() and was["docked"]:
			docked = true
			out["in"] = snappedf(t, 0.001)
		for k in 2:
			if docked and not g.ship.is_empty() and (out["struck"] as Array).size() == k and float(g.ship["t"]) > 20.0 + 18.0 * k:
				(out["struck"] as Array).append(g.do_deal(k))
		if n % 40 == 0:
			(out["stores"] as Array).append(JSON.stringify(g.res))
			await m.get_tree().process_frame
		if docked and g.ship.is_empty() and not out.has("left"):
			out["left"] = snappedf(t, 0.001)
			out["next"] = g.ship_cd
		if out.has("left") and g.agents.ship_node == null and g.agents._lighters == null:
			break
	out["last"] = JSON.stringify(g.res)
	out["trades"] = g.stats["trades"]
	out["die"] = randi()
	g.set_process(true)
	return out

static func _trade(m: Node) -> void:
	var g: Game = m.game
	for r: String in g.res:   # (goods to trade with)
		g.res[r] = maxf(float(g.res[r]), 150.0)
	var text := g.save_text()
	var none := await _ledger(m, text, true)
	var same := await _ledger(m, text, true)
	var lit := await _ledger(m, text, false)
	for k: String in ["came", "in", "left", "next", "from", "struck", "trades", "last", "die"]:
		print("RIVERS   %-7s %s | %s | %s" % [k, str(none.get(k)).left(150), str(same.get(k)).left(150), str(lit.get(k)).left(150)])
	_ok(none["lit"] == 0 and same["lit"] == 0 and lit["lit"] == 1 and int(lit["boats"]) >= 10, "the same ship three times: twice at the quay, once at anchor with her lighters, who moved %d pieces" % lit["boats"])
	_ok(none.has("left") and (none["struck"] as Array) == [true, true], "she came, traded twice and left")
	for d: Dictionary in [none, same, lit]:   # (the boats are gone some seconds after her: only what was written until she left is laid side by side)
		d.erase("lit")
		d.erase("boats")
		d["stores"] = (d["stores"] as Array).slice(0, int(float(d["left"]) / 2.0))
	_ok(none == same, "the two that lay at the quay are one like the other: the same luck plays the same ship")
	_ok(none == lit, "and the one with lighters is like them to the unit and the second: her hours, her deals, every store at %d moments, the hour of the next ship, the next die thrown" % (lit["stores"] as Array).size())

## One ship with her lighters, looked at all the while.
static func _visit(m: Node) -> void:
	var g: Game = m.game
	var ag := g.agents
	Lighters.off = false
	Lighters.merchant = 1
	Lighters.watched = true   # (everybody is posed, though nothing is drawn)
	Engine.time_scale = 3.0
	await ReviewBoat._until(m, 60.0, func() -> bool: return ag._lighters == null and ag.ship_node == null)
	_ok(ag._lighters == null and ag.ship_node == null, "no ship, no lighters")
	come(g, "gujarat")
	var l := ag._lighters
	_ok(l != null and l.boats.size() == 2, "a ship comes, and two lighters behind her")
	if l == null:
		return
	var v := {"most": 0, "in": [], "out": [], "struck": false, "early": 0, "bank": -9.0, "sent": 0, "chest": 0, "wave": 0, "st": {}, "late": 0, "load": 0}
	var pel := g.find("pelabuhan")
	var done := await ReviewBoat._until(m, 160.0, func() -> bool:
		var now := ag._lighters   # (not kept from outside: it is freed when all is done)
		if now == null:
			return true
		for k: String in ["landed", "shipped_out", "apart", "sailed", "hands_off"]:
			v[k] = now.get(k)
		var n := 0
		for c: Lighters.Craft in now.boats:
			if not c.gone:
				n += 1
				v["bank"] = maxf(v["bank"], Terrain.water_dist(pel.i + c.pos.x, pel.j + c.pos.y))
				v["load"] = maxi(v["load"], c.load.size())
				for e: Array in c.load:
					v["sent"] += int(str(e[0]) in (g.ship["deals"][0]["give"] if not g.ship.is_empty() else {}))
				v["late"] += int(g.ship.is_empty() and ag.ship_node == null)
		v["most"] = maxi(v["most"], n)
		v["st"][now.guest.st] = true
		v["wave"] += int(now.guest.st in ["aboard", "deck"] and now.waving())
		for q: Array in [["in", now.pier_in.size()], ["out", now.pier_out.size()]]:
			var was: Array = v[q[0]]
			if was.is_empty() or int(was[-1]) != int(q[1]):
				was.append(q[1])
		if not v["struck"] and float(g.ship.get("t", 0.0)) > 14.0:
			v["struck"] = g.do_deal(0)
		return false)
	_ok(done and ag._lighters == null and ag.ship_node == null, "she has sailed, and boats, porters and goods are gone after her")
	_ok(int(v["most"]) == 2 and int(v["late"]) == 0, "at most %d boats at once, and none on the water when she is out of sight (%d)" % [v["most"], v["late"]])
	_ok(int(v["landed"]) >= 6 and int(v["shipped_out"]) >= 5, "%d pieces landed on the jetty, %d put aboard her, up to %d in a boat" % [v["landed"], v["shipped_out"], v["load"]])
	var ups := [0, 0]
	var downs := [0, 0]
	for q in 2:
		var row: Array = v[["in", "out"][q]]
		for k in range(1, row.size()):
			ups[q] += int(row[k] > row[k - 1])
			downs[q] += int(row[k] < row[k - 1])
	_ok(ups.min() >= 3 and downs.min() >= 3, "the stacks at the pier head grow and shrink: landed %s, to be shipped %s" % [str(v["in"]), str(v["out"])])
	_ok(v["struck"] and int(v["sent"]) > 0, "what was sold her in the first deal went out to her in a boat")
	_ok(float(v["apart"]) > 1.0 and float(v["bank"]) < -0.4, "the two passed each other %.2f apart, and never came nearer the shore than %.2f" % [v["apart"], -float(v["bank"])])
	_ok(v["sailed"] and (v["st"] as Dictionary).has("aboard") and (v["st"] as Dictionary).has("deck") and int(v["wave"]) > 0, "a merchant with a chest went out to her in a lighter, waved, and sailed with her (%s)" % ", ".join((v["st"] as Dictionary).keys()))
	_ok(float(v["hands_off"]) > 0.0 and float(v["hands_off"]) < 0.24, "hands on the goods: never more than %.2f from the middle of what they pass" % v["hands_off"])
	Lighters.watched = false
	# saved while the boats are between ship and shore
	come(g, "ming")
	var mid := await ReviewBoat._until(m, 90.0, func() -> bool: return ag._lighters != null and ag._lighters.phase == "row" and ag._lighters.pt > 3.0)
	var folk0 := ag.folk.size() + ag.kin.size()
	await ReviewBoat._reload(m)
	ag = m.game.agents
	await ReviewBoat._frames(m, 20)
	_ok(mid and ag._lighters == null and ag.ship_node == null and ag.folk.size() + ag.kin.size() == folk0, "saved with the goods half way and loaded: all %d people are there, no boat left lying about" % folk0)
	come(m.game, "ming")
	_ok(ag._lighters != null, "and the next ship has her lighters again")

## Where or when there are none: the harbour pulled down under her, a phone that saves power, no room, Cabaran.
static func _no_room(m: Node) -> void:
	var g: Game = m.game
	var ag := g.agents
	var pel := g.find("pelabuhan")
	await ReviewBoat._until(m, 90.0, func() -> bool: return ag._lighters != null and ag._lighters.phase == "work" and ag._lighters.pt > 2.0)
	g.demolish(pel)
	var gone := await ReviewBoat._until(m, 60.0, func() -> bool: return ag._lighters == null and ag.ship_node == null)
	_ok(gone and g.find("pelabuhan") == null, "the harbour pulled down in the middle of it: she sails, the boats row off, nobody is left behind")
	pel = ReviewBoat._put(m, "pelabuhan", Vector2i(pel.i, pel.j))
	_ok(pel != null and Lighters.room(g, pel), "a harbour again, with room off its pier")
	if pel == null:
		return
	var low := Prefs.low
	Prefs.low = true
	come(g, "arab")
	_ok(ag._lighters != null and ag._lighters.boats.size() == 1, "with the power saved there is one lighter")
	Prefs.low = low
	await ReviewBoat._until(m, 40.0, func() -> bool: return ag._lighters != null and ag._lighters.phase == "work")
	g.run = Cabaran.new()
	var none := not Lighters.room(g, pel)
	g.run = null
	_ok(none, "in a run of Cabaran there is none: she lies at the quay")
	ag.ship_leave()
	g.ship = {}
	Lighters.off = true
	come(g, "ming")
	_ok(ag._lighters == null and ag.ship_to.z < pel.j + 7.0, "with no room she lies at the quay as before (%.1f off the harbour)" % (ag.ship_to.z - pel.j))
	Lighters.off = false
	ag.ship_leave()
	g.ship = {}

# ---------- the rivers ----------

static func _where() -> void:
	var was := Terrain.site_id
	var l: Array = []
	for k in Terrain.SITES.size():
		if str((Terrain.SITES[k] as Dictionary)["id"]) in BoatTrips.RIVERS:
			l.append(Terrain.SITES[k]["id"])
	_ok(l.size() == 3 and l.has("rajang") and l.has("niah") and l.has("kinabatangan") and BoatTrips.RIVERS.size() == 3, "of %d places three have the longboat: %s" % [Terrain.SITES.size(), ", ".join(l)])
	# off how many of the shores there is water enough for a ship at anchor
	var wild := Terrain.wild_on
	Terrain.wild_on = false
	var with := 0
	var line := ""
	for k in Terrain.SITES.size():
		Terrain.use_site(k)
		var n := 0
		var of := 0
		var t := Terrain.new()
		for i in range(0, Terrain.N - 3):
			for j in range(int(Terrain.SEA_Z) - 4, int(Terrain.SEA_Z)):   # (as Game.can_place has it for a harbour)
				if t.near_water(i, j, 3, 3) == Vector2i(0, 1) and t.buildable(i, j) and t.buildable(i + 2, j) and t.buildable(i, j + 2) and t.buildable(i + 2, j + 2):
					of += 1
					n += int(Lighters.deep(i, j))
		t.free()
		with += int(n > 0)
		line += " %s %d of %d," % [Terrain.SITES[k]["id"], n, of]
	Terrain.wild_on = wild
	Terrain.use_site(was)
	print("RIVERS   plots on the shore with room for a ship at anchor:%s" % line)
	_ok(with >= 1, "at %d places a ship can lie at anchor off the harbour" % with)

## The blades of a crew over one stroke, posed as they are in the game: how far apart in height at any moment those of
## one side and the other are, how deep the shallowest of them goes, and how much their backs swing.
static func _strokes(bt: BoatTrips.Boat) -> Dictionary:
	var out := {"apart": 0.0, "deep": -9.0, "high": 9.0, "lean": 0.0, "lean_apart": 0.0}
	var low := {}
	var top := {}
	var swing := {}
	for k in 41:
		var c := AnimsBoats.STROKE * k / 20.0
		var ys: Array = []
		var leans: Array = []
		for e: Array in bt.crew:
			var n: Node3D = e[0]
			Chars.pose_lod(n, "long_paddle_" + ("l" if float(e[1]) > 0.0 else "r"), c, 0)
			if k <= 20:   # (until the pose has eased in)
				continue
			var r: Anim.Rig = n.get_meta(&"rig")
			var q := r.ids.find("boat_paddle")
			if q < 0:
				return {}
			# (in the boat's own frame, as she lies on level water: she rocks, and all of them with her)
			var tip: Vector3 = bt.node.transform.affine_inverse() * n.transform * ((r.nodes[q] as Node3D).transform * Vector3(0, -AnimsBoats.TIP, 0))
			var y := tip.y + BoatTrips.LONG_FLOATS
			ys.append(y)
			low[n] = minf(low.get(n, 9.0), y)
			top[n] = maxf(top.get(n, -9.0), y)
			var head := (r.skel.global_transform.affine_inverse() * n.global_transform).basis * r.skel.get_bone_global_pose(Anim.B.HEAD).origin
			leans.append(head.z)
			swing[n] = [minf((swing.get(n, [9.0, -9.0]) as Array)[0], head.z), maxf((swing.get(n, [9.0, -9.0]) as Array)[1], head.z)]
		if ys.size() > 1:
			out["apart"] = maxf(out["apart"], float(ys.max()) - float(ys.min()))
			out["lean_apart"] = maxf(out["lean_apart"], float(leans.max()) - float(leans.min()))
	for n: Node3D in low:
		out["deep"] = maxf(out["deep"], low[n])
		out["high"] = minf(out["high"], top[n])
	var least := 9.0
	for n: Node3D in swing:
		least = minf(least, swing[n][1] - swing[n][0])
	out["lean"] = least
	return out

static func _river(m: Node, id: String) -> void:
	var site := -1
	for k in Terrain.SITES.size():
		if Terrain.SITES[k]["id"] == id:
			site = k
	Engine.time_scale = 1.0
	await m.found(site)
	await ReviewBoat._frames(m, 4)
	Demo.run(m, "town")
	m.game.loading = false
	var g: Game = m.game
	g.sky.t = 0.3
	g.sky.speed = 0.0
	g.sky.raining = false
	await ReviewBoat._frames(m, 20)
	Engine.time_scale = 8.0
	var tr: BoatTrips = g.boats
	tr.main = m
	if g.piers.is_empty():
		ReviewBoat._put(m, "pangkalan", landing_plot(g))
	if g.piers.is_empty():
		_ok(false, "%s: no landing" % id)
		return
	await ReviewBoat._frames(m, 10)
	tr.force = true
	tr._sync()
	var bt: BoatTrips.Boat = null
	for b: BoatTrips.Boat in tr.boats:
		tr._plan(b)
		if bt == null and not (b.rounds.is_empty() and b.lanes.is_empty()) and not g.works.is_site(b.pier):
			bt = b
	_ok(tr.boats.size() > 0 and tr.boats.all(func(b: BoatTrips.Boat) -> bool: return b.long and b.crew.size() == 6), "%s: at all %d landings lies a longboat with three pairs at the paddles" % [id, tr.boats.size()])
	if bt == null:
		_ok(false, "%s: none of its boats has anywhere to go: %s" % [id, tr.note])
		return
	var st := _strokes(bt)
	_ok(not st.is_empty() and float(st["apart"]) < 0.02 and float(st["deep"]) < -0.02 and float(st["high"]) > 0.02 and float(st["lean"]) > 0.03 and float(st["lean_apart"]) < 0.02,
		"%s: all six blades dip together (never more than %.3f apart in height), %.3f under the water and %.3f clear of it; the backs swing %.3f, never %.3f apart" % [id, st.get("apart", 9.0), -float(st.get("deep", 9.0)), st.get("high", 0.0), st.get("lean", 0.0), st.get("lean_apart", 9.0)])
	# a party gets in, sits two by two, and gets out
	await ReviewBoat._until(m, 200.0, func() -> bool: return bt.state == "moor" and bt.mem.is_empty())
	var who := ReviewBoat.free_folk(g, 4, BoatTrips.at_pier(bt.pier, BoatTrips.FOOT))
	for u: Agents.Unit in who:
		u.pos = g.agents.clear_spot(BoatTrips.at_pier(bt.pier, BoatTrips.FOOT) - BoatTrips.dir_pier(bt.pier, Vector2(0, 1)) * (1.0 + 0.5 * who.find(u)))
		u.path = PackedVector2Array()
	tr.send(bt.pier, who)
	var v := {"sat": {}, "st": {}, "seats": {}, "beat": 0.0, "off": 0, "out": false}
	var home := await ReviewBoat._until(m, 260.0, func() -> bool:
		for e: BoatTrips.Mem in bt.mem:
			v["st"][e.st] = true
			if e.st == "sit" and who.has(e.u):
				v["sat"][e.u] = true
				if bt.state == "out":
					v["out"] = true
					v["seats"][e.k] = true
					v["off"] += int(e.u.pos.distance_to(bt.pos) > 0.6)
		if v["out"] and BoatTrips.stroke_of(bt, 1.0) != BoatTrips.stroke_of(bt, -1.0) and bt.state in ["out", "back"]:
			v["off"] += 1
		return v["out"] and bt.state == "moor" and not bt.mem.any(func(e: BoatTrips.Mem) -> bool: return who.has(e.u)))
	var dry := who.all(func(u: Agents.Unit) -> bool: return ReviewBoat._dry(g, u) and u.director == null and u.seat == "")
	_ok(home and dry and (v["sat"] as Dictionary).size() == who.size() and (v["seats"] as Dictionary).size() == who.size() and int(v["off"]) == 0, "%s: %d got in, sat down each in a seat of their own, and stepped ashore again (%s)" % [id, (v["sat"] as Dictionary).size(), ", ".join((v["st"] as Dictionary).keys())])
	_ok(tr.shallow <= 0.0 and tr.astray == 0 and tr.on_shift == 0, "%s: the boat kept to the water, and no worker on shift was taken" % id)
	if id == "kinabatangan":
		await _meet(m)
	await _raft_way(g, id)
	if id == "rajang":   # saved while they are out
		tr.send(bt.pier, ReviewBoat.free_folk(g, 3, bt.berth))
		var out := await ReviewBoat._until(m, 150.0, func() -> bool: return bt.state == "out" and bt.s > 1.0)
		var folk0 := g.agents.folk.size() + g.agents.kin.size()
		await ReviewBoat._reload(m)
		g = m.game
		var wet := 0
		for l: Array in [g.agents.folk, g.agents.kin]:
			for u: Agents.Unit in l:
				wet += int(not ReviewBoat._dry(g, u) or u.director == g.boats)
		await ReviewBoat._frames(m, 20)
		_ok(out and wet == 0 and g.agents.folk.size() + g.agents.kin.size() == folk0 and g.boats.boats.all(func(b: BoatTrips.Boat) -> bool: return b.long and b.state == "moor"), "%s: saved with a party out on the river and loaded: all %d are there and on land, the longboat at its pier" % [id, folk0])
		await _raft(m)

## Two landings with a lane between them: both boats set out at once and meet half way.
static func _meet(m: Node) -> void:
	var g: Game = m.game
	var tr: BoatTrips = g.boats
	var pair: Array = []
	var short := 1e9
	for a: BoatTrips.Boat in tr.boats:
		for b: BoatTrips.Boat in tr.boats:
			if a.pier.uid < b.pier.uid and a.lanes.has(b.pier.uid) and b.lanes.has(a.pier.uid):
				var far := BoatTrips._length(a.lanes[b.pier.uid])
				if far > 4.0 and far < short:
					short = far
					pair = [a, b]
	_ok(not pair.is_empty(), "two landings with a lane between them, %.1f tiles" % short)
	if pair.is_empty():
		return
	var walkers: Array = []
	var v := {}
	var over := false
	for again in 4:   # (somebody of the kampung on an errand may step into one of the boats, and it goes where they must go: then once more)
		await ReviewBoat._until(m, 200.0, func() -> bool: return pair.all(func(b: BoatTrips.Boat) -> bool: return b.state == "moor" and b.mem.is_empty()))
		tr.stuck_most = 0.0
		tr.crossed = 0
		tr.waited_most = 0.0
		walkers.clear()
		var grown := func() -> int: return ReviewBoat.free_folk(g, 99, pair[0].berth).filter(func(u: Agents.Unit) -> bool: return u.age == 1).size()
		await ReviewBoat._until(m, 90.0, func() -> bool: return grown.call() >= 4)   # (two parties of two, both with time to spare)
		for a: BoatTrips.Boat in pair:   # a party from either side at once, for a ride across and back
			var foot := BoatTrips.at_pier(a.pier, BoatTrips.FOOT)
			var some: Array = []
			for u: Agents.Unit in ReviewBoat.free_folk(g, 99, foot):
				if u.age == 1 and not walkers.has(u) and some.size() < 2:
					u.pos = g.agents.clear_spot(foot - BoatTrips.dir_pier(a.pier, Vector2(0, 1)) * (0.8 + 0.5 * some.size()))
					u.path = PackedVector2Array()
					some.append(u)
					walkers.append(u)
			a.trip = a.lanes.keys().find((pair[1 - pair.find(a)] as BoatTrips.Boat).pier.uid)   # (bound for each other's landing)
			tr.send(a.pier, some)
		v = {"near": 99.0, "both": 0, "out": {}, "else": false}
		over = await ReviewBoat._until(m, 300.0, func() -> bool:
			var a: BoatTrips.Boat = pair[0]
			var b: BoatTrips.Boat = pair[1]
			for q: BoatTrips.Boat in pair:
				if q.state == "out":
					if not v["out"].has(q) and q.dest != (pair[1 - pair.find(q)] as BoatTrips.Boat).pier:
						v["else"] = true
					v["out"][q] = true
			if a.state in ["out", "back"] and b.state in ["out", "back"]:
				v["both"] += 1
				v["near"] = minf(v["near"], a.pos.distance_to(b.pos))
			return (v["out"] as Dictionary).size() == 2 and pair.all(func(q: BoatTrips.Boat) -> bool: return q.state == "moor" and q.mem.is_empty()))
		if not v["else"]:
			break
		print("RIVERS   one of the two boats went elsewhere first, with somebody on an errand: set up again")
	_ok(not v["else"], "nobody else took one of the two boats, in one of four goes")
	_ok(walkers.size() == 4, "two parties of two at the landings on either side")
	print("RIVERS   %d set out from two sides; taken across %d, the longest wait %.1f s; both boats out for %d pictures, nearest %.2f; held up %.1f s" % [walkers.size(), tr.crossed, tr.waited_most, v["both"], v["near"], tr.stuck_most])
	_ok(over and (v["out"] as Dictionary).size() == 2 and int(v["both"]) > 0 and float(v["near"]) < 2.2, "two longboats set out towards each other and met (%.2f apart at the nearest)" % float(v["near"]))
	_ok(float(v["near"]) > 0.6 and tr.stuck_most < 30.0, "they passed side by side, and neither waited for the other for good (%.1f s)" % tr.stuck_most)
	_ok(tr.waited_most <= BoatTrips.WAIT_MOST, "nobody waited longer than %.0f s for a boat across (%.1f)" % [BoatTrips.WAIT_MOST, tr.waited_most])

# ---------- the bamboo raft ----------

## Is there a way down the river to the market, and does it keep to it: always down, always in clear water?
static func _raft_way(g: Game, id: String) -> void:
	var r := g.market_raft
	if r.market() == null:
		ReviewBoat._put(g.get_parent(), "tukar")
	if r.market() == null:
		print("RIVERS   %s: no ground for a market" % id)
		return
	var p := await r.plan(r.market())
	if p.is_empty():
		print("RIVERS   %s: no market raft here: %s" % [id, r._none])
		return
	var up := 0.0
	var wd := -9.0
	var way: PackedVector2Array = p["way"]
	for k in range(1, way.size()):
		up = maxf(up, way[k - 1].y - way[k].y)
	var rock := 9.0
	var boat := 9.0
	var s := 0.0
	while s < BoatTrips._length(way):
		var q: Vector2 = BoatTrips._along(way, s)[0]
		wd = maxf(wd, Terrain.water_dist(q.x, q.y))
		for sn: Vector3 in g.terrain.snags + g.terrain.stones:
			rock = minf(rock, q.distance_to(Vector2(sn.x, sn.y)) - sn.z)
		boat = minf(boat, _gap(r, q, BoatTrips._along(way, s)[1]))
		s += 0.1
	boat = minf(boat, _gap(r, p["berth"], BoatTrips._along(way, p["stop"])[1]))
	_ok(up <= 0.0 and wd < -0.35 and rock > 0.3 and boat > 0.1, "%s: a way of %.0f tiles for the market raft, all of it down the river, %.2f from any bank, %.2f from any rock and %.2f from the visitors' boat; it puts in %.1f from the market" % [id, BoatTrips._length(way), -wd, rock, boat, (p["bank"] as Vector2).distance_to(g.door(r.market()))])

## Water between the raft lying there, from end to end, and the visitors' boat (half as wide as 0.45 and 0.35).
static func _gap(r: MarketRaft, at: Vector2, along: Vector2) -> float:
	var out := 9.0
	for o in r.visitors_boat():
		var a := along * ModelsBoats.RAFT * 0.5
		out = minf(out, Geometry2D.get_closest_point_to_segment(o, at - a, at + a).distance_to(o) - 0.8)
	return out

## One market evening on the Rajang.
static func _raft(m: Node) -> void:
	var g: Game = m.game
	var r := g.market_raft
	Engine.time_scale = 4.0
	g.sky.speed = 0.0
	g.day = 6
	r._day = -1
	g.sky.t = 0.3
	await ReviewBoat._until(m, 4.0, func() -> bool: return r.sail != null)
	var none := r.sail == null
	g.sky.t = 0.48
	g.day = 7
	await ReviewBoat._until(m, 4.0, func() -> bool: return r.sail != null)
	none = none and r.sail == null
	g.run = Cabaran.new()
	none = none and r.shut()
	g.run = null
	_ok(none and r.market() != null, "no market raft in the morning, nor every evening, nor in a run of Cabaran")
	g.day = 8
	g.sky.t = 0.44   # (below a fall it lies at the far bank already, elsewhere it comes with the river)
	await ReviewBoat._until(m, 9.0, func() -> bool: return r.sail != null)
	g.sky.t = 0.48
	var folk0 := g.agents.folk.size() + g.agents.kin.size()
	Lighters.watched = true
	r.hands_off = 0.0
	var landed0 := r.landed
	await ReviewBoat._until(m, 4.0, func() -> bool: return r.sail != null)
	_ok(r.sail != null, "on a market evening a raft comes into sight (%s)" % r._none)
	if r.sail == null:
		return
	g.agents.rig.zoom = 9.0   # (as near as one looks at hands)
	var v := {"st": {}, "ashore": false, "dry": true}
	var done := await ReviewBoat._until(m, 200.0, func() -> bool:
		if r.sail == null:
			return true
		v["st"][r.sail.state] = true
		if r.sail.goer.node.get_parent() == r:
			v["ashore"] = true
			var at := r.sail.goer.node.position
			v["dry"] = v["dry"] and Terrain.water_dist(at.x, at.z) > -0.1
		return false)
	_ok(done and (v["st"] as Dictionary).size() >= 5 and v["ashore"] and v["dry"], "it came down, put in, somebody stepped ashore, and it went on to the sea (%s)" % ", ".join((v["st"] as Dictionary).keys()))
	_ok(r.landed - landed0 == 3 and r.stack.size() == 3 and r.hands_off > 0.0 and r.hands_off < 0.24, "%d pieces from hand to hand onto the bank (hands never more than %.2f off)" % [r.landed - landed0, r.hands_off])
	_ok(r.upstream <= 0.0001 and r.shoal < -0.3 and g.agents.folk.size() + g.agents.kin.size() == folk0, "never up the river (%.4f), never nearer a bank than %.2f, and nobody of the kampung went with it (%d of %d are there)" % [r.upstream, -r.shoal, g.agents.folk.size() + g.agents.kin.size(), folk0])
	Lighters.watched = false
	g.sky.t = 0.7
	await ReviewBoat._until(m, 6.0, func() -> bool: return r.stack.is_empty())
	_ok(r.stack.is_empty(), "by night the bank is clear again")
	g.sky.t = 0.44
	await ReviewBoat._frames(m, 5)   # (the clock put back counts as a new day)
	g.day = 10
	await ReviewBoat._until(m, 9.0, func() -> bool: return r.sail != null)
	g.sky.t = 0.48
	await ReviewBoat._until(m, 20.0, func() -> bool: return r.sail != null and r.sail.s > 3.0)
	var on := r.sail != null
	if on and m.walk != null and m.walk.boat != null:   # the player ties up just where it means to put in
		var own: Boating = m.walk.boat
		var lay := own.pos
		var free := r.berth_free(r.sail)
		var far := lay.distance_to(r.sail.berth)
		v["st"] = {}
		await ReviewBoat._until(m, 60.0, func() -> bool:
			if r.sail != null:
				own.pos = r.sail.berth
				v["st"][r.sail.state] = true
			return r.sail == null or r.sail.state != "down")
		_ok(free and far > 1.1 and r.sail != null and r.sail.state == "on" and not v["st"].has("in"), "its berth is %.2f from the player's sampan; and when that is tied up right there, the raft drifts by (%s)" % [far, ", ".join((v["st"] as Dictionary).keys())])
		own.pos = lay
	else:
		_ok(false, "the player's sampan is there to be tied up in its way")
	await ReviewBoat._reload(m)
	_ok(on and m.game.market_raft.stack.is_empty() and m.game.market_raft.sail == null, "saved with a raft on the river and loaded: all is well (%s, %s, %d)" % [on, r._none, m.game.market_raft.stack.size()])
