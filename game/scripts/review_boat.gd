class_name ReviewBoat
extends RefCounted
## The boatman's boat (BoatTrips) as it is seen and checked.
##   --boat=<people>[,<state to hold: board, out, turn, back, land>[,<which landing>]]   a party sent to a landing's
##       boat, the camera on the boat; with a state, the boats stand still once it is reached (for a picture: --wait)
##   --check=boattrip [--part=water|one|day|two] [--why=1: a map of the water where a landing has no round]

static var bad: Array[String] = []

static func _ok(yes: bool, what: String) -> void:
	print("BOATTRIP %s %s" % ["ok  " if yes else "BAD ", what])
	if not yes:
		bad.append(what)

## Keeps the camera on a boat, and stops the clock of the boats once the wanted state is reached (for a picture).
class Hold extends Node:
	var m: Node
	var bt: BoatTrips.Boat
	var want := ""
	var share := 0.5
	var cam := true
	var done := false
	var log_t := 0.0
	func _process(_dt: float) -> void:
		var g: Game = m.game
		if bt == null or not is_instance_valid(bt.node):
			return
		log_t -= _dt
		if log_t <= 0.0 and not done:
			log_t = 3.0
			var l := ""
			for e: BoatTrips.Mem in bt.mem:
				l += " %s%s" % [e.st, "+" if e.cross else ""]
			print("BOATLOG %s t %.1f s %.1f/%.1f leg %d pos %s:%s" % [bt.state, bt.t, bt.s, bt.far, bt.leg, str(bt.pos), l])
		if cam:
			m.rig.target = Vector3(bt.pos.x, 0, bt.pos.y)
			m.rig._has_goal = false
		if want != "" and not done and bt.state == want and (want != "out" or bt.s > bt.far * share) and (want != "board" or bt.t > 2.0):
			done = true
			print("BOAT held at %s, %d aboard" % [want, bt.mem.size()])
			g.boats.set_process(false)

static func free_folk(g: Game, n: int, near: Vector2) -> Array:
	var l: Array = []
	for list: Array in [g.agents.kin, g.agents.folk]:
		for u: Agents.Unit in list:
			if g.boats.at_ease(u):
				l.append(u)
	l.sort_custom(func(a: Agents.Unit, b: Agents.Unit) -> bool: return a.pos.distance_to(near) < b.pos.distance_to(near))
	# a party to look at: an old one, a child, grown-ups
	var out: Array = []
	for age: int in [1, 0, 2, 1, 1, 1]:
		for u: Agents.Unit in l:
			if u.age == age and not out.has(u) and out.size() < n:
				out.append(u)
				break
	for u: Agents.Unit in l:
		if out.size() < n and not out.has(u):
			out.append(u)
	return out

## Says what the water off a landing looks like to its boat (when it found no round).
static func why_none(g: Game, bt: BoatTrips.Boat, tr: BoatTrips = null, off: Array = []) -> void:
	if tr == null:
		tr = g.boats
		off = tr._keep_off(bt)
	for e: Array in off:
		if e.size() == 1:
			print("BOAT  keep off ", e[0])
		elif bt.berth.distance_to(e[0]) < 5.0:
			print("BOAT  keep off %s r %.2f" % [str(e[0]), float(e[1])])
	for dz in range(-8, 9):
		var line := ""
		for dx in range(-8, 9):
			var q := bt.berth + Vector2(dx, dz) * 0.5
			line += "B" if dx == 0 and dz == 0 else ("#" if not tr._clear(q, off) else ("o" if Terrain.water_dist(q.x, q.y) < -1.0 else "."))
		print("BOAT  ", line)

static func pose(m: Node, a: String) -> void:
	var g: Game = m.game
	var p := a.split(",")
	var n := int(p[0])
	if g.piers.is_empty():
		_put(m, "pangkalan", ReviewRivers.landing_plot(g))   # (where its boat has a round)
	if g.piers.is_empty():
		print("BOAT no landing")
		return
	var pier: Game.Bld = g.piers[clampi(int(p[2]) if p.size() > 2 else 0, 0, g.piers.size() - 1)]
	g.boats.main = m
	g.boats.force = true
	Lighters.watched = true
	g.boats._sync()
	var bt: BoatTrips.Boat = g.boats.boat_of(pier)
	if bt == null:
		print("BOAT no boat")
		return
	g.boats._plan(bt)
	print("BOAT plan: ", g.boats.note)
	if bt.rounds.is_empty() and bt.lanes.is_empty():
		why_none(g, bt)
	var who := free_folk(g, n, BoatTrips.at_pier(pier, BoatTrips.FOOT))
	for u: Agents.Unit in who:   # (for a picture: they are near already)
		u.pos = g.agents.clear_spot(BoatTrips.at_pier(pier, BoatTrips.FOOT) - BoatTrips.dir_pier(pier, Vector2(0, 1)) * (1.0 + 0.5 * who.find(u)))
	g.boats.send(pier, who)
	print("BOAT %d sent to the landing at %d,%d; rounds %d, lanes %d" % [who.size(), pier.i, pier.j, bt.rounds.size(), bt.lanes.size()])
	var h := Hold.new()
	h.m = m
	h.bt = bt
	h.want = p[1] if p.size() > 1 else ""
	ReviewMoving._phase = func() -> String: return bt.state   # (--mfilm=out+2:8x0.22x300: frames of it side by side)
	ReviewMoving._subject = func() -> Vector3: return Vector3(bt.pos.x, 0.1, bt.pos.y)
	m.add_child(h)

# ---------- the check ----------

static func _frames(m: Node, n: int) -> void:
	for k in n:
		_quiet(m.game)
		await m.get_tree().process_frame

## Lets the game run until something holds, for so many seconds of its own time at the most. True if it came to hold.
static func _until(m: Node, secs: float, cond: Callable) -> bool:
	var g: Game = m.game
	var t0: float = g.agents.clock
	var n := 0
	while g.agents.clock - t0 < secs and n < 60000:
		if cond.call():
			return true
		_quiet(g)
		n += 1
		await m.get_tree().process_frame
	return cond.call()

## Nothing befalls the kampung while its boats are looked at.
static func _quiet(g: Game) -> void:
	if g == null:
		return
	g._sick_t = 0.0
	g._homeless_t = 0.0
	g._starve_t = 0.0
	g.tiger_cd = -1.0
	g.raid_cd = 99999.0
	g.sky.next_rain = 99999.0

static func _put(m: Node, id: String, at := Vector2i(-1, -1)) -> Game.Bld:
	var g: Game = m.game
	if at.x < 0:
		at = Demo.spot(g, id)
	if at.x < 0:
		return null
	var b := g.place(id, at.x, at.y)
	if b == null:
		return null
	if g.works.is_site(b):
		g.works._drop(g.works.job_of(b))
		g._stand(b, false)
	return b

## Is this one on dry land, or on the boards of a pier?
static func _dry(g: Game, u: Agents.Unit) -> bool:
	return not u.aboard and not u.afloat and (Terrain.water_dist(u.pos.x, u.pos.y) > -0.05 or g.agents.pier_at(u.pos) != null)

static func _afloat(g: Game) -> int:
	var n := 0
	for bt: BoatTrips.Boat in g.boats.boats:
		for e: BoatTrips.Mem in bt.mem:
			n += int(e.st in ["sit", "hop_in", "hop_out"] and bt.state in ["cast", "out", "turn", "back", "in"])
	return n

## --check=boattrip: the boatman's boat. Clear water for it at every place and every turn of a pier; from one landing
## people come, get in, sit, ride and come back; nobody is out at night, in a storm or after loading; no worker on shift
## is taken; how much of the day somebody is at the landing or afloat; and between two landings people are taken across.
static func check(m: Node) -> void:
	bad.clear()
	var g: Game = m.game
	g.sky.speed = 0.0
	g.sky.raining = false
	Engine.time_scale = 8.0
	await _frames(m, 10)
	var part: String = m.arg("part")   # (to look at one part alone: --part=water, one, day, two)
	if part == "" or part == "water":
		_waters(m)
	if part == "" or part == "one" or part == "day":
		await _one(m, part == "day")
	if part == "" or part == "day":
		await _day(m)
	if part == "" or part == "two":
		await _two(m)
	Engine.time_scale = 1.0
	print("BOATTRIP all well" if bad.is_empty() else "BOATTRIP %d wrong: %s" % [bad.size(), ", ".join(bad)])

## Every place, every turn of a pier: a landing on a bank has a round, and every point of it lies in clear water.
static func _waters(m: Node) -> void:
	var was := Terrain.site_id
	var wild := Terrain.wild_on
	Terrain.wild_on = false
	var probe := BoatTrips.new()
	var turns := [Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1)]
	for site in Terrain.SITES.size():
		Terrain.use_site(site)
		var t := Terrain.new()
		var off := BoatTrips.land_off(t)
		var plots: Array = [[], [], [], []]
		# the waters of the place: how many tiles each is (a bridge cuts a river in two, as it does for the boats)
		var size := {}
		for j in Terrain.N:
			for i in Terrain.N:
				var c := Vector2i(i, j)
				if size.has(c) or t.tile(i, j) != Terrain.WATER or t.bridge.has(c):
					continue
				var todo: Array[Vector2i] = [c]
				var body: Array[Vector2i] = []
				size[c] = 0
				while not todo.is_empty():
					var p: Vector2i = todo.pop_back()
					body.append(p)
					for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
						var q := p + d
						if q.x >= 0 and q.y >= 0 and q.x < Terrain.N and q.y < Terrain.N and not size.has(q) and t.tile(q.x, q.y) == Terrain.WATER and not t.bridge.has(q):
							size[q] = 0
							todo.append(q)
				for p: Vector2i in body:
					size[p] = body.size()
		var ponds := 0
		for j in range(2, Terrain.N - 3):
			for i in range(2, Terrain.N - 3):
				if not (t.buildable(i, j) and t.buildable(i + 1, j) and t.buildable(i, j + 1) and t.buildable(i + 1, j + 1)):
					continue
				var dir := t.near_water(i, j, 2, 2)
				if dir == Vector2i.ZERO:
					continue
				var head := Vector2(i + 1, j + 1) + Vector2(dir) * 1.6   # the tile under the head of the pier
				if int(size.get(Vector2i(floori(head.x), floori(head.y)), 0)) < Boating.BIG or Terrain.water_dist(head.x, head.y) > -0.6:
					ponds += 1   # (a pond, a brook too small to float in, a piece of river between a bridge and a fall: a boat lies there and goes nowhere)
					continue
				(plots[turns.find(dir)] as Array).append(Vector2i(i, j))
		var shown := 0
		var tried := 0
		var with := 0
		var per := [0, 0, 0, 0]
		var of := [0, 0, 0, 0]
		var worst := -9.0
		var longest := 0.0
		var secs := Vector2(1e9, 0.0)
		for k in 4:
			var l: Array = plots[k]
			for q in mini(4, l.size()):
				var at: Vector2i = l[int(float(q) * l.size() / mini(4, l.size()))]
				var b := Game.Bld.new()
				b.id = "pangkalan"
				b.i = at.x
				b.j = at.y
				b.rot = atan2(float(turns[k].x), float(turns[k].y))
				b.node = Node3D.new()
				b.node.rotation.y = b.rot
				b.node.position = b.center() - b.node.basis * Vector3(1.0, 0, 1.0)
				var bt := BoatTrips.Boat.new()
				bt.pier = b
				bt.berth = BoatTrips.at_pier(b, Vector2(BoatTrips.BERTH.x, BoatTrips.BERTH.z))
				bt.berth_yaw = BoatTrips._yaw(BoatTrips.dir_pier(b, Vector2(0, 1)))
				probe._plan_rounds(bt, off)
				b.node.free()
				tried += 1
				of[k] += 1
				var all := 0.0
				for r: PackedVector2Array in bt.rounds:
					all += 2.0 * BoatTrips._length(r)
					longest = maxf(longest, BoatTrips._length(r))
					var s := 0.0
					while s < BoatTrips._length(r):
						var p: Vector2 = BoatTrips._along(r, s)[0]
						worst = maxf(worst, Terrain.water_dist(p.x, p.y))
						if not probe._clear(p, off, 0.3, 0.12):   # (the way is laid with more room than this)
							worst = maxf(worst, 0.0)
							print("BOATTRIP   not clear at %s on the round of %s" % [str(p), str(at)])
						s += 0.1
				if all < BoatTrips.ROUND_LEAST:
					print("BOATTRIP   no round at %s turned %s: %s; berth %s" % [str(at), str(turns[k]), probe.note, str(bt.berth)])
					if shown < 1 and m.arg("why") != "":
						shown += 1
						why_none(null, bt, probe, off)
				if all >= BoatTrips.ROUND_LEAST:
					with += 1
					per[k] += 1
					var one := all if all <= 38.0 else 2.0 * BoatTrips._length(bt.rounds[0])
					var sec := one / clampf(one / BoatTrips.ROUND_SECS, 0.36, BoatTrips.PACE) + 4.0 * (2.0 if all <= 38.0 and bt.rounds.size() > 1 else 1.0) + 5.0
					secs = Vector2(minf(secs.x, sec), maxf(secs.y, sec))
		print("BOATTRIP water %-13s landings tried %2d on water of %d tiles or more that floats a boat (by turn %s of %s; %d more plots lie at smaller water), with a round %2d; a round takes %.0f to %.0f s, goes out up to %.1f tiles, never nearer a bank than %.2f" % [str(Terrain.site()["id"]), tried, Boating.BIG, str(per), str(of), ponds, with, secs.x if with > 0 else 0.0, secs.y, longest, -worst])
		_ok(tried > 0 and with * 10 >= tried * 7 and worst < -0.3, "%s: a landing has a round in clear water (%d of %d; the others lie boxed in between rapids, a fall or a bridge, and their boat stays at the pier)" % [str(Terrain.site()["id"]), with, tried])
		for k in 4:
			if int(of[k]) > 0:
				_ok(int(per[k]) > 0, "%s: also with the pier turned %s" % [str(Terrain.site()["id"]), str(turns[k])])
		t.free()
	probe.free()
	Terrain.wild_on = wild
	Terrain.use_site(was)

## One landing in a kampung of some fifty people.
static func _one(m: Node, brief := false) -> void:
	var g: Game = m.game
	var tr: BoatTrips = g.boats
	tr.main = m
	_ok(g.piers.is_empty(), "the town has no landing yet")
	var pier := _put(m, "pangkalan")
	_ok(pier != null and g.piers.size() == 1 and g.terrain.ferry.size() <= 2, "one landing is built, and no lane leads anywhere")
	if pier == null:
		return
	g.sky.t = 0.36
	await _frames(m, 40)
	var bt: BoatTrips.Boat = tr.boat_of(pier)
	_ok(bt != null and bt.state == "moor" and is_instance_valid(bt.node) and is_instance_valid(bt.man), "a boat with its boatman lies at the pier")
	if bt == null:
		return
	tr._plan(bt)
	print("BOATTRIP the landing at %d,%d: %s" % [pier.i, pier.j, tr.note])
	if bt.rounds.is_empty():
		why_none(g, bt)
	_ok(not bt.rounds.is_empty(), "it has a round to go")
	if brief:
		return
	# people come by themselves in the afternoon
	var seen := {}
	var anims := {}
	var riders: Array = []
	var v := {"most": 0, "far": 0.0, "wake": 0, "left": -1.0, "back": -1.0, "seated": true}   # (a lambda keeps its own copy of plain numbers)
	var t0: float = g.agents.clock
	var done := await _until(m, 420.0, func() -> bool:
		var n := 0
		for e: BoatTrips.Mem in bt.mem:
			seen[e.st] = true
			if e.st == "sit":
				n += 1
				if not riders.has(e.u) and float(v["back"]) < 0.0:
					riders.append(e.u)
				if bt.state in ["out", "back"]:
					anims[e.u.anim] = true
					if not (e.u.seat == "floor" and e.u.state == "led" and e.u.aboard and e.u.pos.distance_to(bt.pos) < 0.9):   # (headless nobody is posed: what the pose is made from)
						v["seated"] = false
						v["why"] = "seat '%s', aboard %s, %.2f from the middle of the boat, %s" % [e.u.seat, str(e.u.aboard), e.u.pos.distance_to(bt.pos), e.u.state]
		v["most"] = maxi(v["most"], n)
		v["far"] = maxf(v["far"], bt.pos.distance_to(bt.berth))
		v["wake"] = maxi(v["wake"], bt.trail.size())
		if v["left"] < 0.0 and bt.state == "cast":
			v["left"] = g.agents.clock
		if v["left"] >= 0.0 and v["back"] < 0.0 and bt.state == "land":
			v["back"] = g.agents.clock
		if float(v["back"]) < 0.0:
			return false
		for e: BoatTrips.Mem in bt.mem:   # (the next ones may stand on the pier already)
			if riders.has(e.u):
				return false
		return bt.state != "land")
	var took: float = v["back"] - v["left"]
	_ok(done, "a party came, went out and came back within %.0f s (states seen: %s)" % [g.agents.clock - t0, ", ".join(seen.keys())])
	_ok(seen.has("come") and seen.has("wait") and seen.has("to_step") and seen.has("hop_in") and seen.has("sit") and seen.has("hop_out") and seen.has("off"), "they walked to the landing, waited on the pier, stepped in one by one, sat, stepped ashore and walked on")
	_ok(int(v["most"]) >= 1 and int(v["most"]) <= BoatTrips.SEATS and bool(v["seated"]), "%d sat in the boat, on its mat%s" % [int(v["most"]), ("" if bool(v["seated"]) else " (" + str(v.get("why", "")) + ")")])
	_ok(float(v["far"]) > 2.0 and int(v["wake"]) >= 3, "the boat left the pier (%.1f tiles off) and drew a wake" % float(v["far"]))
	_ok(took >= 20.0 and took <= 75.0, "from casting off to landing took %.0f s" % took)
	_ok(anims.size() >= 2, "in the boat they %s" % ", ".join(anims.keys()))
	var ashore := true
	for u: Agents.Unit in riders:
		ashore = ashore and _dry(g, u) and u.director == null and u.seat == ""
	_ok(not riders.is_empty() and ashore and bt.pos.distance_to(bt.berth) < 0.05, "all %d are on land again, on their own feet, and the boat lies at its berth" % riders.size())
	_ok(tr.shallow <= 0.0 and tr.on_shift == 0, "the boat kept to the water (%.2f), and nobody on shift was taken (%d)" % [tr.shallow, tr.on_shift])
	# the card of the boat
	var c: Array = tr.card(bt)
	_ok(c.size() == 3 and str(c[0]) != "" and str(c[1]) != "" and str(c[2]) != "", "its card: %s / %s / %s" % [c[0], c[1], str(c[2]).replace("\n", " ")])
	for key: String in BoatTrips.TEXT:
		_ok((BoatTrips.TEXT[key] as Array).size() == 3, "text %s in three languages" % key)
	tr.force = true
	await _until(m, 150.0, func() -> bool: return bt.state == "moor" and bt.mem.is_empty())   # (those who came meanwhile have their round)
	await _ride(m, pier, bt)
	# a storm while it is out: home first, then tied up
	tr.send(pier, free_folk(g, 3, bt.berth))
	var out := await _until(m, 120.0, func() -> bool: return bt.state == "out" and bt.s > 1.0)
	_ok(out, "a party sent by hand is out on the water")
	g.haz.storm = 45.0
	var t1: float = g.agents.clock
	var home := await _until(m, 40.0, func() -> bool: return bt.state == "moor" and bt.mem.is_empty())
	_ok(home and _afloat(g) == 0, "a storm breaks: everybody is brought home first (%.0f s), then the boat is tied up" % (g.agents.clock - t1))
	tr.send(pier, free_folk(g, 2, bt.berth))
	await _until(m, 8.0, func() -> bool: return false)
	_ok(bt.state == "moor" and _afloat(g) == 0, "nobody goes out while it blows")
	g.haz.storm = 0.0
	g.sky.raining = false   # (the storm brought rain; the sky clears)
	g.sky.heavy = false
	g.sky.rain_strength = 0.0
	# at night
	g.sky.t = 0.7
	await _frames(m, 30)
	tr.send(pier, free_folk(g, 2, bt.berth))
	await _until(m, 8.0, func() -> bool: return false)
	_ok(tr.shut() == "night" and bt.state == "moor" and bt.mem.is_empty() and _afloat(g) == 0, "at night the boat lies tied up and nobody is afloat (%s, the boat %s, %d about it)" % [tr.shut(), bt.state, bt.mem.size()])
	# saved and loaded while a party is out
	g.sky.t = 0.3
	await _until(m, 25.0, func() -> bool: return free_folk(g, 4, bt.berth).size() >= 3)   # (they get up)
	tr.send(pier, free_folk(g, 4, bt.berth))
	out = await _until(m, 120.0, func() -> bool: return bt.state == "out" and bt.s > 1.0)
	var n_out := _afloat(g)
	var why_not := "shut '%s', the boat %s with %d" % [tr.shut(), bt.state, bt.mem.size()]
	var folk0 = g.agents.folk.size() + g.agents.kin.size()
	m = await _reload(m)
	g = m.game
	var wet := 0
	for l: Array in [g.agents.folk, g.agents.kin]:
		for u: Agents.Unit in l:
			wet += int(not _dry(g, u) or u.director == g.boats or u.ride != null)
	await _frames(m, 20)
	var bt2: BoatTrips.Boat = g.boats.boat_of(g.piers[0]) if not g.piers.is_empty() else null
	_ok(out and n_out > 0 and wet == 0 and g.agents.folk.size() + g.agents.kin.size() == folk0 and bt2 != null and bt2.state == "moor" and bt2.mem.is_empty(), "saved with %d out on the water and loaded: all %d people are there and on land, the boat at its pier (%s before; %d wet, %d people, the boat %s)" % [n_out, folk0, why_not, wet, g.agents.folk.size() + g.agents.kin.size(), bt2.state if bt2 != null else "none"])
	g.boats.force = false

## The player walks as a villager: "Ride" by the landing, a seat in the boat, "Step ashore" out on the water.
static func _ride(m: Node, pier: Game.Bld, bt: BoatTrips.Boat) -> void:
	var g: Game = m.game
	var tr: BoatTrips = g.boats
	var me: Agents.Unit = null
	for u: Agents.Unit in g.agents.folk:
		if me == null and u.role == "villager" and u.age == 1 and u.director == null and m.walk.can_walk(u) and u.node.visible and u.state != "sleep":
			me = u
	if me == null:
		_ok(false, "somebody to walk as")
		return
	m.walk.open(me)
	m.walk.walk()
	_ok(m.walk.mode == "walk" and not tr.offer(m.walk), "the player walks as %s; far from the landing there is no Ride" % g.agents.name_of(me))
	me.pos = BoatTrips.at_pier(pier, BoatTrips.FOOT) - BoatTrips.dir_pier(pier, Vector2(0, 1)) * 0.5
	me.path = PackedVector2Array()
	await _frames(m, 5)
	_ok(tr.offer(m.walk), "by the landing, with the boat in: Ride")
	m.walk._do("ride")
	await _frames(m, 3)
	_ok(m.walk.act == "ride" and tr.riding(), "the player makes for the boat")
	var sat := await _until(m, 60.0, func() -> bool: return bt.state == "out" and bt.s > 1.5 and me.aboard)
	var c: Array = tr.card(bt)
	_ok(sat and me.pos.distance_to(bt.pos) < 0.9 and m.walk.act == "ride" and str(c[2]).contains(g.agents.name_of(me)), "the player sits in the boat out on the water; its card: %s / %s" % [c[1], str(c[2]).replace("\n", " ")])
	var s0 := bt.far
	m.walk._do("ashore")
	var off := await _until(m, 80.0, func() -> bool: return not tr.riding() and m.walk.act == "")
	_ok(off and bt.far <= s0 and _dry(g, me) and me.director == null and m.walk.mode == "walk" and m.walk.who == me, "Step ashore: the boatman turns for home, and the player walks on from the pier")
	m.walk.close()
	await _until(m, 30.0, func() -> bool: return bt.state == "moor" and bt.mem.is_empty())

## The kampung is saved, everything is cleared away and it is read again, as when the game is closed and opened.
static func _reload(m: Node) -> Node:
	var g: Game = m.game
	var was_off: bool = g.SAVE_OFF
	var was_set: bool = g.settled
	g.SAVE_OFF = false
	g.settled = true
	g.save_game()
	g.fest.stop_all(true)
	for b in g.blds:
		if b.node:
			b.node.queue_free()
	g.blds.clear()
	g.piers.clear()
	g.occ.clear()
	g.agents.clear_all()
	g.agents.folk.clear()
	var ok: bool = g.load_game()
	g.SAVE_OFF = was_off
	g.settled = was_set
	g.sky.speed = 0.0
	await _frames(m, 6)
	_ok(ok, "the save is read")
	return m

## A day at the landing: for how much of each hour somebody waits, gets in or is afloat.
static func _day(m: Node) -> void:
	var g: Game = m.game
	var tr: BoatTrips = g.boats
	tr.force = false
	tr.busy.fill(0.0)
	tr.hours.fill(0.0)
	var made0 := {}
	for r: String in ["padi", "ikan", "kayu", "makanan"]:
		made0[r] = float(g.res[r])
	g.sky.t = 0.0
	g.sky.speed = 1.0
	Engine.time_scale = 12.0
	var d0 := g.day
	var rode0: Array = tr.rode.duplicate()
	var seen := {"night": 0}
	await _until(m, DaySky.DAY_LEN * 0.56, func() -> bool:   # from dawn until night has fallen
		if tr.shut() == "night":
			if _afloat(g) > 0 and int(seen["night"]) == 0:
				seen["when"] = "at %.3f of the day, the boat %s" % [g.sky.t, (tr.boats[0] as BoatTrips.Boat).state]
			seen["night"] = maxi(seen["night"], _afloat(g))
		return false)
	var night: int = seen["night"]
	Engine.time_scale = 8.0
	g.sky.speed = 0.0
	var line := ""
	var free := 0.0
	var free_n := 0.0
	var work := 0.0
	var work_n := 0.0
	for h in 24:
		if tr.hours[h] <= 0.0:
			continue
		var sh := tr.busy[h] / tr.hours[h]
		var t := (h + 0.5) / 24.0
		if t >= BoatTrips.FIRST_OUT and t < BoatTrips.LAST_OUT:
			line += " %02d:%2.0f%%" % [h, sh * 100.0]
			if t >= 0.458:
				pass   # (the last boat is out or home: it lies tied up before the light goes)
			elif t >= 0.32:
				free += tr.busy[h]
				free_n += tr.hours[h]
			else:
				work += tr.busy[h]
				work_n += tr.hours[h]
	var kin := 0
	for u: Agents.Unit in g.agents.kin:
		kin += 1
	print("BOATTRIP a day (%d villagers, %d children and old people, day %d to %d): share of each hour of the sky's clock with somebody waiting, getting in or afloat:%s" % [g.pop, kin, d0, g.day, line])
	print("BOATTRIP rides that day: %d children, %d grown-ups, %d old people; afloat at night: %d; on shift taken: %d" % [tr.rode[0] - int(rode0[0]), tr.rode[1] - int(rode0[1]), tr.rode[2] - int(rode0[2]), night, tr.on_shift])
	_ok(free_n > 0.0 and free / free_n >= 0.8, "in the afternoon, until the last boat before dusk, somebody is at the landing or afloat for %.0f%% of the time" % (100.0 * free / maxf(free_n, 1.0)))
	_ok(work_n > 0.0 and work / work_n >= 0.3, "and in the morning for %.0f%%" % (100.0 * work / maxf(work_n, 1.0)))
	_ok(night == 0 and tr.on_shift == 0 and tr.shallow <= 0.0, "nobody afloat at night, no worker on shift taken, the boat never out of its water %s" % str(seen.get("when", "")))

## Landings on several banks, in the land of rivers without bridges: people whose way leads over are taken across.
static func _two(m: Node) -> void:
	var site := -1
	for k in Terrain.SITES.size():
		if site < 0 and (Terrain.SITES[k] as Dictionary).get("boats", false):
			site = k
	await m.found(site)
	await _frames(m, 4)
	Demo.run(m, "town")
	m.game.loading = false
	await _frames(m, 20)
	var g: Game = m.game
	var tr: BoatTrips = g.boats
	tr.main = m
	g.sky.t = 0.3
	g.sky.speed = 0.0
	g.sky.raining = false
	await _frames(m, 20)
	# two landings with a lane between them: the pair with the shortest way
	var a: Game.Bld = null
	var b: Game.Bld = null
	var short := 1e9
	for bt: BoatTrips.Boat in tr.boats:
		tr._plan(bt)
		for uid: int in bt.lanes:
			var far := BoatTrips._length(bt.lanes[uid])
			if far < short and far > 3.0:
				for o in g.piers:
					if o.uid == uid:
						short = far
						a = bt.pier
						b = o
	_ok(a != null and b != null and g.piers.size() >= 2, "%s, a kampung of %d: %d landings, %d of them with a boat; the two nearest lie %.1f tiles of water apart" % [str(Terrain.site()["id"]), g.pop, g.piers.size(), tr.boats.size(), short])
	if a == null or b == null:
		return
	await _frames(m, 40)
	var ba: BoatTrips.Boat = tr.boat_of(a)
	var bb: BoatTrips.Boat = tr.boat_of(b)
	_ok(ba != null and bb != null, "each landing has its boat (%d boats; being built: %s %s)" % [tr.boats.size(), str(g.works.is_site(a)), str(g.works.is_site(b))])
	if ba == null or bb == null:
		return
	tr._plan(ba)
	tr._plan(bb)
	_ok(ba.lanes.has(b.uid) and bb.lanes.has(a.uid), "and each boat knows the way to the other landing (%.1f tiles)" % (BoatTrips._length(ba.lanes[b.uid]) if ba.lanes.has(b.uid) else 0.0))
	var worst := -9.0
	for bt: BoatTrips.Boat in tr.boats:
		for uid: int in bt.lanes:
			var r: PackedVector2Array = bt.lanes[uid]
			var s := 0.6
			while s < BoatTrips._length(r) - 0.4:
				var p: Vector2 = BoatTrips._along(r, s)[0]
				worst = maxf(worst, Terrain.water_dist(p.x, p.y))
				s += 0.1
	_ok(worst < -0.2, "the way keeps to the water (never nearer a bank than %.2f)" % -worst)
	# people whose way leads across: from the first landing to open ground behind the second, and back
	tr.crossed = 0
	tr.astray = 0
	tr.waited_most = 0.0
	tr.own_way = 0
	var sent := 0
	var got := 0
	var walkers: Array = []
	var goals: Array = []
	var air := {}
	var riding := {}
	var in_air := func() -> bool:   # who is set ashore and keeps the height of the pier under the feet, wherever they go from there
		for u: Agents.Unit in g.agents.folk:
			if u.ride != null:
				riding[u] = true
			elif riding.erase(u) and u.lift > 0.05:
				air[u] = true
		return false
	for b2: Game.Bld in [a, b]:   # (how high the boards of a pier lie is known once the player has walked as somebody: Solid)
		while not Solid.of(b2).ready:
			Solid.work()
	for round_ in 12:   # (people are sent over until enough have crossed: not left to the day's comings and goings)
		if tr.crossed >= 5:
			break
		var from := a if round_ % 2 == 0 else b
		var to := b if round_ % 2 == 0 else a
		var dest := BoatTrips.at_pier(to, BoatTrips.FOOT) - BoatTrips.dir_pier(to, Vector2(0, 1)) * 1.6
		var two := 0
		for u: Agents.Unit in free_folk(g, 6, BoatTrips.at_pier(from, BoatTrips.FOOT)):
			if u.age == 0 or u.role != "villager" or walkers.has(u) or two >= 2:
				continue
			u.pos = g.agents.clear_spot(BoatTrips.at_pier(from, BoatTrips.FOOT) - BoatTrips.dir_pier(from, Vector2(0, 1)) * 1.2)
			u.state = "stroll"
			u.mate = null
			g.agents.go(u, dest, true)
			var wetway := 0
			for p: Vector2 in u.path:
				wetway += int(int(g.terrain.ferry.get(Vector2i(floori(p.x), floori(p.y)), 0)) == 1)
			if wetway == 0:
				continue
			sent += 1
			two += 1
			walkers.append(u)
			goals.append(dest)
		await _until(m, 10.0, in_air)
	var been := {}   # (once over they go about their day again, perhaps back across)
	var arrived := func() -> int:
		for k in walkers.size():
			var u: Agents.Unit = walkers[k]
			if u.pos.distance_to(goals[k]) < 3.0 and u.ride == null and _dry(g, u):
				been[u] = true
		return been.size()
	await _until(m, 200.0, func() -> bool:
		in_air.call()
		arrived.call()
		return tr.crossed >= 5)
	got = arrived.call()
	print("BOATTRIP across (the kampung's own comings and goings, and %d people sent over by hand until enough had crossed): %d taken across by the boatman, %d went on by their own sampan; the longest wait %.1f s" % [sent, tr.crossed, tr.own_way, tr.waited_most])
	_ok(tr.crossed >= 4 and tr.astray == 0, "%d were taken across in the boatman's boat and set ashore on the pier they were bound for" % tr.crossed)
	_ok(tr.waited_most <= BoatTrips.WAIT_MOST, "nobody waited longer than %.0f s (%.1f)" % [BoatTrips.WAIT_MOST, tr.waited_most])
	var lost := 0   # in a boat that does not know of them, or told off for a boat that has gone
	for l: Array in [g.agents.kin, g.agents.folk]:
		for u: Agents.Unit in l:
			lost += int(u.director == tr and tr.of(u) == null)
	_ok(lost == 0 and tr.shallow <= 0.0, "nobody is left on the water, and no boat left its water")
	_ok(air.is_empty(), "whoever was taken across walks on by the ground, not at the height of the pier (%d of them)" % air.size())
	# somebody who sits in the boat on the way across is busy: no crew, no feast and no player has them at the same time
	var over: Array = []
	var aboard := func() -> bool:
		for bt: BoatTrips.Boat in tr.boats:
			for e: BoatTrips.Mem in bt.mem:
				if e.cross and e.st == "sit":
					over.assign([e.u])
					return true
		return false
	for round_ in 8:
		for u: Agents.Unit in free_folk(g, 2, BoatTrips.at_pier(a, BoatTrips.FOOT)):
			if u.age > 0 and u.role == "villager":
				u.pos = g.agents.clear_spot(BoatTrips.at_pier(a, BoatTrips.FOOT) - BoatTrips.dir_pier(a, Vector2(0, 1)) * 1.2)
				u.state = "stroll"
				u.mate = null
				g.agents.go(u, BoatTrips.at_pier(b, BoatTrips.FOOT) - BoatTrips.dir_pier(b, Vector2(0, 1)) * 1.6, true)
		if await _until(m, 30.0, aboard):
			break
	_ok(not over.is_empty(), "somebody sits in the boat on the way across")
	if not over.is_empty():
		var u: Agents.Unit = over[0]
		_ok(not g.fest.at_leisure(u) and not m.walk.can_walk(u), "meanwhile no feast calls them and the player cannot walk as them")
		var p = g.fest.take(u)   # (somebody a feast cannot do without all the same: the boat lets go of them)
		await _frames(m, 3)
		_ok(p != null and u.director == g.fest and u.ride == null and tr.of(u) == null and not u.aboard and _dry(g, u), "called to a part that is theirs alone, they are out of the boat, on land, and in one pair of hands")
		if p != null:
			g.fest.let_go(p)
	# rides for pleasure go on beside that: a party sent by hand rides to the other landing and back
	tr.force = true
	var r0: int = tr.rode[0] + tr.rode[1] + tr.rode[2]
	await _until(m, 120.0, func() -> bool: return ba.state == "moor" and tr._room(ba) >= 3)   # (the boat in, and room in it)
	var party := free_folk(g, 3, ba.berth)
	for u: Agents.Unit in party:   # (they stand by the landing: nobody has to come from another bank)
		u.pos = g.agents.clear_spot(BoatTrips.at_pier(a, BoatTrips.FOOT) - BoatTrips.dir_pier(a, Vector2(0, 1)) * (1.0 + 0.5 * party.find(u)))
		u.path = PackedVector2Array()
	var dbg := "shut '%s', the boat %s at_dest %s with %d, room %d; party:" % [tr.shut(), ba.state, str(ba.at_dest), ba.mem.size(), tr._room(ba)]
	for u: Agents.Unit in party:
		dbg += " %s age %d %.1f off, walk %.0f s;" % [u.state, u.age, u.pos.distance_to(ba.berth), g.path_time(u.pos, BoatTrips.at_pier(a, BoatTrips.FOOT))]
	tr.send(a, party)
	var joined := 0
	for u: Agents.Unit in party:
		joined += int(tr.of(u) != null)
	dbg += " joined %d" % joined
	_ok(party.size() >= 2 and joined == party.size(), "%d people by the landing are sent for a ride across, and all set out for the boat" % party.size())
	var log := {"t": "", "s": ""}
	var round_done := await _until(m, 240.0, func() -> bool:
		var now := "%s%s %d" % [ba.state, "@" if ba.at_dest else "", ba.mem.size()]
		if now != str(log["t"]):   # (what the boat did, for the line below should it not come home)
			log["t"] = now
			log["s"] += " | %.0f s %s" % [g.agents.clock, now]
		return tr.rode[0] + tr.rode[1] + tr.rode[2] >= r0 + joined and ba.state == "moor")
	var stood := tr.stuck_most
	_ok(round_done, "a party for pleasure rode to the other landing and back%s" % ("" if round_done else " (%s%s)" % [dbg, str(log["s"])]))
	_ok(stood < 30.0, "no boat lies waiting for another that waits for it (the longest any boat had something in its way: %.1f s)" % stood)
	await _left(m, a, b)
	tr.force = false

## What becomes of a party on the water when its landing is taken down, and when a new kampung is begun (an error in a script fails the check).
static func _left(m: Node, a: Game.Bld, b: Game.Bld) -> void:
	var g: Game = m.game
	var tr: BoatTrips = g.boats
	for pier: Game.Bld in [b, a]:
		var bt := tr.boat_of(pier)
		await _until(m, 120.0, func() -> bool: return bt.state == "moor" and bt.mem.is_empty())
		var party := free_folk(g, 3, bt.berth)
		for u: Agents.Unit in party:
			u.pos = g.agents.clear_spot(BoatTrips.at_pier(pier, BoatTrips.FOOT) - BoatTrips.dir_pier(pier, Vector2(0, 1)) * (1.0 + 0.5 * party.find(u)))
			u.path = PackedVector2Array()
		tr.send(pier, party)
		await _until(m, 120.0, func() -> bool: return bt.state == "out" and bt.s > 1.0)
		var out: Array = bt.mem.map(func(e: BoatTrips.Mem) -> Agents.Unit: return e.u)
		if pier == b:
			g.demolish(b)
			await _until(m, 10.0, func() -> bool: return tr.boat_of(b) == null)   # (looked at at once: a moment later they may be on a bridge)
			var wet := out.filter(func(u: Agents.Unit) -> bool: return not _dry(g, u) or tr.of(u) != null)
			for u: Agents.Unit in wet:
				print("BOATTRIP   not on land: at %s, water %.2f, %s, aboard %s, the landing's foot was at %s" % [u.pos, Terrain.water_dist(u.pos.x, u.pos.y), u.state, u.aboard, bt.foot])
			_ok(out.size() >= 2 and wet.is_empty() and tr.boat_of(b) == null, "a landing is taken down with %d of its people on the water: they are on land, and its boat is gone (%d not)" % [out.size(), wet.size()])
		else:
			g.reset_game()
			_ok(out.size() >= 2 and tr.boats.is_empty() and g.blds.size() < 10, "a new kampung is begun with %d people on the water: no boat is left over from the old one" % out.size())
			await _frames(m, 40)
