class_name ReviewSport
extends RefCounted
## --check=sport (on --demo=city): the four sports places and Sports Day.
##   the places   each can be built where it should (three plots and more) and not where it should not; it has a model
##                at every level; people come to it of an evening; each of its games is played through - the ball is
##                kept up, arrows stick in the straw, the rope is pulled over, a lap is run, somebody swims out and
##                climbs back - and when they go nobody is left in a pose and nothing is left lying about;
##   Sports Day   three whole days from the opening to the prizes: in the test city with every place built (one contest
##                with the clock running at three times the speed, the sports ground moved in the middle of the race, the
##                player taking part with the tap and with the bow, the hall moved under the winners); in a new small
##                kampung with no sports place at all (race and rope on open ground, the player only watching, saved and
##                read again in the middle); and in a place without a river, in the rain. Each time: as many winners as
##                contests held, the champion in the kampung's book, and nothing left afterwards.

const POSES := ["tug", "raga_ring", "bow_shoot", "jump_in", "sprint_ready", "swim", "tread", "ladder_climb", "sepak_solo"]

static var bad: PackedStringArray = []

static func _ok(yes: bool, what: String) -> void:
	print("SPORT %s %s" % ["ok  " if yes else "BAD ", what])
	if not yes:
		bad.append(what)

static func _frames(m: Node, n: int) -> void:
	for k in n:
		await m.get_tree().process_frame

## Lets the game run until something holds, for so many seconds of its own time at the most. True if it came to hold.
static func _until(m: Node, secs: float, cond: Callable, rain := false) -> bool:
	var g: Game = m.game
	var t0: float = g.agents.clock
	var n := 0
	while g.agents.clock - t0 < secs and n < 40000:
		if cond.call():
			return true
		if rain:
			g.sky.raining = true
		n += 1
		await m.get_tree().process_frame
	return cond.call()

static func _hour(m: Node, h: float) -> void:
	var g: Game = m.game
	_peace(g)
	g.sky.t = h if h >= 0.0 else h + 1.0
	g.fest._slow = 0.0
	await _frames(m, 3)

## No tiger and no pirates: a feast waits while they are about, as it should.
static func _peace(g: Game) -> void:
	var a := g.agents
	g.tiger_cd = -1.0
	g.raid_cd = 99999.0
	for u: Agents.Unit in a.foes:
		u.dead = true
		a._vanish(u)
	a.foes.clear()
	a.raid = {}
	a._all_clear()

## The next Sports Day, at this hour.
static func _to_day(m: Node, hour: float) -> bool:
	var g: Game = m.game
	g.fest.stop_all(true)
	g.fest.forced = ""
	g.sky.t = hour if hour >= 0.0 else hour + 1.0
	await _frames(m, 4)   # (if a night ends with this, the day is counted on now, before one is chosen)
	var found := false
	for k in 70:
		g.day += 1
		if str(g.fest.on_day(g.day).get("id", "")) == "sukan":
			found = true
			break
	_peace(g)
	g.sky.t = hour if hour >= 0.0 else hour + 1.0
	g.fest._day = -1
	g.fest._slow = 0.0
	await _frames(m, 2)
	g.fest.snap_for = 3
	await _frames(m, 6)
	return found

static func _put(m: Node, id: String, lvl := 1) -> Game.Bld:
	var g: Game = m.game
	var at := Demo.spot(g, id)
	if at.x < 0:
		return null
	var b := g.place(id, at.x, at.y)
	if b == null:
		return null
	if g.works.is_site(b):
		g.works._drop(g.works.job_of(b))
		g._stand(b, false)
	for k in lvl - 1:
		g._raise(b)
	return b

static func _elsewhere(g: Game, b: Game.Bld) -> Vector2i:
	for j in range(4, Terrain.N - 6):
		for i in range(4, Terrain.N - 6):
			if Vector2(i, j).distance_to(Vector2(b.i, b.j)) > 5.0 and g.can_place(b.id, i, j, b, b.turn) == "":
				return Vector2i(i, j)
	return Vector2i(-1, -1)

static func _things(g: Game) -> int:
	var n := 0
	for host: Node in [g.sports, g.fest]:
		for c in host.get_children():
			n += int(c.has_meta("sport") and not c.is_queued_for_deletion())
	return n

static func _thing_names(g: Game) -> String:
	var out: PackedStringArray = []
	for host: Node in [g.sports, g.fest]:
		for c in host.get_children():
			if c.has_meta("sport") and not c.is_queued_for_deletion():
				out.append("%s/%s@%s" % [host.name, str((c as MeshInstance3D).mesh.get_meta("what", "?")), str((c as Node3D).position.snapped(Vector3.ONE * 0.1))])
	return ", ".join(out)

## People still in a pose of some game, wearing a sash, led by a cue or standing in the air: there should be none.
## (Whoever is on the steps of a house passes the landing's height too.)
static func _stuck(g: Game) -> PackedStringArray:
	var out: PackedStringArray = []
	var all: Array = g.agents.folk.duplicate()
	for p in g.fest.pool:
		all.append(p.u)
	for u: Agents.Unit in all:
		if u.gone or not is_instance_valid(u.node):
			continue
		var r: Anim.Rig = u.node.get_meta(&"rig")
		var sport_spot: bool = u.visit != null and u.visit.id in Sports.IDS and u.state == "ev_at"
		if sport_spot:
			continue
		if POSES.has(u.anim) and not (u.anim == "swim" and u.afloat):
			out.append("%s in %s" % [g.agents.name_of(u), u.anim])
		elif str(r.fixed[Anim.SLOTS.find("back")]).begins_with("sash"):
			out.append("%s still in a sash" % g.agents.name_of(u))
		elif r.cue != Vector3.ZERO and u.director == null:
			out.append("%s still led" % g.agents.name_of(u))
		elif u.director == null and u.visit == null and not (u.state in ["enter", "exit"]) and (u.lift < -0.05 or absf(u.lift - ModelsSport.DECK) < 0.004):
			out.append("%s still at the water's height (%.2f)" % [g.agents.name_of(u), u.lift])
	return out

static func check(m: Node) -> void:
	bad.clear()
	var g: Game = m.game
	g.sky.speed = 0.0
	g.sky.raining = false
	g.sky.next_rain = 99999.0
	Engine.time_scale = 6.0
	await _frames(m, 10)
	await _places(m)
	await _evening(m)
	await _city_day(m)
	m = await _small_day(m)
	m = await _dry_day(m)
	Engine.time_scale = 1.0
	print("SPORT all well" if bad.is_empty() else "SPORT %d wrong: %s" % [bad.size(), ", ".join(bad)])

# ---------- the places ----------

static func _free_plots(g: Game, id: String) -> int:
	var n := 0
	for j in range(1, Terrain.N - 1):
		for i in range(1, Terrain.N - 1):
			n += int(g.can_place(id, i, j) == "")
	return n

static func _places(m: Node) -> void:
	var g: Game = m.game
	var water := Vector2i(-1, -1)
	var inland := Vector2i(-1, -1)
	for j in range(2, Terrain.N - 4):
		for i in range(2, Terrain.N - 4):
			if water.x < 0 and g.terrain.tile(i, j) == Terrain.WATER and g.terrain.tile(i + 1, j + 1) == Terrain.WATER:
				water = Vector2i(i, j)
			if inland.x < 0 and g.can_place("sasar", i, j) == "" and g.terrain.near_water(i, j, 2, 2) == Vector2i.ZERO and g.can_place("sepak_raga", i, j) == "":
				inland = Vector2i(i, j)
	var ist := g.find("istana")
	for id: String in Sports.IDS:
		var def: Dictionary = D.B[id]
		var n := _free_plots(g, id)
		_ok(n >= 3, "%s can be built in %d places" % [id, n])
		_ok(g.can_place(id, water.x, water.y) != "" and g.can_place(id, ist.i, ist.j) != "", "%s not on the water, not on the palace" % id)
		_ok(D.ORDER.has(id) and L.T.has("b_" + id) and L.T.has("d_" + id) and (L.T["d_" + id] as Array).size() == 3 and float((def["serve"] as Dictionary)["fun"][3]) > float((def["serve"] as Dictionary)["fun"][1]), "%s is in the build list with its name and its note, and gives more fun as it grows" % id)
		for lv in [1, 2, 3]:
			var mesh := Models.mesh(id, lv)
			_ok(mesh != null and Sheet.tris(mesh) > 150 and Sheet.tris(mesh) < 14000, "%s level %d has a model (%d triangles)" % [id, lv, Sheet.tris(mesh) if mesh != null else 0])
		var sp1 := Sports.spots(id, 1)
		var sp3 := Sports.spots(id, 3)
		var play := 0
		var look := 0
		for s: Array in sp3:
			play += int(s[5] == "sport")
			look += int(s[5] == "cheer" or s[5] == "shore")
			if s[0] < 0.0 or s[0] > def["w"] or s[1] < 0.0 or s[1] > float(def["d"]) + (1.0 if def.get("water", false) else 0.0):
				_ok(false, "%s: a place off its plot %s" % [id, str(s)])
		_ok(play >= 3 and look >= 3 and sp3.size() >= sp1.size() and not Deeds.AT.get(id, []).is_empty() and Sfx.BUILDING_SOUNDS.has(id), "%s: %d places to play, %d to look on, something to do there, its sounds" % [id, play, look])
	_ok(inland.x >= 0 and g.can_place("tepian", inland.x, inland.y) == "need_water", "the bathing landing wants water beside it")
	for id: String in Sports.IDS:
		var b := _put(m, id, 1)
		_ok(b != null and g.find(id) == b, "%s is built" % id)
		if b == null:
			continue
		_ok(g.count(id) >= D.limit(id, ist.lvl), "%s: one is enough for a kampung" % id)
		g._raise(b)
		g._raise(b)
		_ok(b.lvl == 3 and b.node != null, "%s is raised to level 3" % id)
	var tp := g.find("tepian")
	if tp != null:
		_ok(SportGames.Swim.reach_of(g, g.fest.of(tp)) > 0.5, "there is water to swim in off the landing: %.2f" % SportGames.Swim.reach_of(g, g.fest.of(tp)))
	await _frames(m, 5)

# ---------- an evening at them ----------

static func _seat(g: Game, u: Agents.Unit, b: Game.Bld, k: int) -> void:
	var a := g.agents
	a._claim(u, b, k)
	var s: Array = a._spots(b)[k]
	u.pos = a._world(b, s[0], s[1])
	u.path = PackedVector2Array()
	u.pi = 0
	u.node.visible = true
	a._arrive_place(u)
	u.timer = 200.0

static func _free_folk(g: Game, n: int) -> Array:
	var out: Array = []
	for u in g.agents.folk:
		if out.size() < n and g.fest.at_leisure(u) and u.visit == null and not u.led and u.role == "villager" and u.node.visible:
			out.append(u)
	return out

static func _bout(g: Game, id: String, role: String) -> SportGames.Bout:
	var b := g.find(id)
	return g.sports.fields.get(b, {}).get(role) if b != null else null

static func _evening(m: Node) -> void:
	var g: Game = m.game
	var sp: Sports = g.sports
	g.sky.t = 0.52
	# they come by themselves
	var seen := {}
	var came := await _until(m, 150.0, func() -> bool:
		for id: String in Sports.IDS:
			var b := g.find(id)
			if b != null:
				for u in b.guests:
					if u != null and (u as Agents.Unit).state == "ev_at":
						seen[id] = true
		return seen.size() >= 4)
	_ok(came, "people come to every sports place of an evening: %s" % str(seen.keys()))
	# and each game is played through, with people put at their places
	g.sky.t = 0.53
	await _until(m, 60.0, func() -> bool: return _free_folk(g, 16).size() >= 16)   # (at any one moment many are carrying something)
	var folk := _free_folk(g, 16)
	_ok(folk.size() >= 14, "%d villagers free for the games" % folk.size())
	if folk.size() < 14:
		return
	var seat := func(id: String, role: String, n: int, k0: int) -> void:
		var b := g.find(id)
		if b == null:
			return
		var spots: Array = g.agents._spots(b)
		var put := 0
		for q in spots.size():
			if put < n and (spots[q] as Array)[5] == "sport" and (spots[q] as Array)[6] == role:
				if b.guests[q] != null:
					g.agents._leave_place(b.guests[q])
				_seat(g, folk[k0 + put], b, q)
				put += 1
	for id: String in Sports.IDS:
		g.agents._free_spot(g.find(id))
	seat.call("sepak_raga", "raga", 3, 0)
	await _frames(m, 4)
	# sepak raga: the ball is kept up and is met by the foot
	var raga := _bout(g, "sepak_raga", "raga") as SportGames.Raga
	var top := {"n": 0, "y": 0.0, "near": 9.0}
	var ok := raga != null and await _until(m, 26.0, func() -> bool:
		top["n"] = maxi(int(top["n"]), raga.n)
		if raga.ball != null and raga.ball.visible:
			top["y"] = maxf(float(top["y"]), raga.ball.position.y)
			if raga.state == 1 and raga.t - raga.t0 < 0.06 and raga.a < raga.ring.size():
				var u: Agents.Unit = raga.ring[raga.a]
				top["near"] = minf(float(top["near"]), Vector2(raga.ball.position.x, raga.ball.position.z).distance_to(u.pos))
		return int(top["n"]) >= 5 and float(top["y"]) > 0.5)
	_ok(ok and float(top["near"]) < 0.2, "sepak raga: %d touches, the ball %.2f high, met %.2f from the one who plays it" % [top["n"], top["y"], top["near"]])
	seat.call("sasar", "bow", 2, 3)
	await _frames(m, 4)
	# the target ground: arrows fly and stick in the straw
	var bow := _bout(g, "sasar", "bow") as SportGames.Shoot
	ok = bow != null and await _until(m, 30.0, func() -> bool: return bow.stuck.size() >= 3)
	var off := 0.0
	if bow != null:
		for n: Node3D in bow.stuck:
			var l := g.fest._local(bow.v, Vector2(n.position.x, n.position.z))
			off = maxf(off, absf(l.x - ModelsSport.BUTT_X))
	_ok(ok and off < 0.12, "the target ground: %d arrows in the straw, none further than %.2f from it" % [bow.stuck.size() if bow != null else 0, off])
	seat.call("padang", "tug", 4, 5)
	await _frames(m, 4)
	# the rope: taken up by both sides, pulled, and one side takes it
	var tug := _bout(g, "padang", "tug") as SportGames.Tug
	var st := {"pull": false, "far": 0.0, "hands": 0}
	ok = tug != null and await _until(m, 60.0, func() -> bool:
		if tug.state == 1:
			st["pull"] = true
			st["far"] = maxf(float(st["far"]), absf(tug.shift))
			var n := 0
			for u: Agents.Unit in tug.who:
				n += int(u.anim == "tug")
			st["hands"] = maxi(int(st["hands"]), n)
		return bool(st["pull"]) and tug.state == 2)
	_ok(ok and int(st["hands"]) >= 4 and float(st["far"]) >= SportGames.Tug.WIN * 0.8 and tug.rope != null, "the tug of war: %d on the rope, pulled %.2f over, one side takes it" % [st["hands"], st["far"]])
	seat.call("padang", "run", 2, 9)
	await _frames(m, 4)
	# the track: a lap is run and they are back at the line
	var run := _bout(g, "padang", "run") as SportGames.Race
	var lap := {"ran": false, "far": 0.0}
	ok = run != null and await _until(m, 70.0, func() -> bool:
		for q in run.who.size():
			if q < run.st.size() and int(run.st[q]) == 1:
				lap["ran"] = true
				lap["far"] = maxf(float(lap["far"]), float(run.s[q]))
		return bool(lap["ran"]) and float(lap["far"]) > ModelsSport.lane_len() * 0.9 and not run.st.has(1) and not run.st.has(2))
	_ok(ok, "the track: a lap is run (%.1f of %.1f) and they stand at the line again" % [lap["far"], ModelsSport.lane_len()])
	seat.call("tepian", "swim", 2, 11)
	await _frames(m, 4)
	# the landing: in with a splash, out to the pole, back and up the ladder
	var swim := _bout(g, "tepian", "swim") as SportGames.Swim
	# (only those seen on the landing first: an evening visitor may be half way round already when the watching begins)
	var wet := {"low": 9.0, "out": 0.0, "back": false, "splash": 0}
	var from_dry := {}
	ok = swim != null and await _until(m, 90.0, func() -> bool:
		wet["splash"] = maxi(int(wet["splash"]), swim.rings.size())
		for q in swim.who.size():
			var u: Agents.Unit = swim.who[q]
			if q < swim.st.size() and int(swim.st[q]) <= 1:
				from_dry[u] = true
			if not from_dry.has(u):
				continue
			if q < swim.st.size() and int(swim.st[q]) >= 2 and int(swim.st[q]) <= 4:
				wet["low"] = minf(float(wet["low"]), u.node.position.y)
				wet["out"] = maxf(float(wet["out"]), g.fest._local(swim.v, u.pos).y - ModelsSport.DECK_END)
			if float(wet["out"]) > 0.5 and q < swim.st.size() and int(swim.st[q]) == 6 and absf(u.lift - ModelsSport.DECK) < 0.02:
				wet["back"] = true
		return bool(wet["back"]))
	_ok(ok and float(wet["low"]) < -0.2 and int(wet["splash"]) > 0, "the landing: in with a splash, %.2f out, down to %.2f in the water, and up on the planks again" % [wet["out"], wet["low"]])
	_ok(_things(g) >= 4, "the things of the games are out: %d" % _things(g))
	# those who look on, and the top
	var pd := g.find("padang")
	var gs := -1
	var ch := -1
	for q in g.agents._spots(pd).size():
		var s: Array = g.agents._spots(pd)[q]
		if s[5] == "gasing":
			gs = q
		elif s[5] == "cheer" and ch < 0:
			ch = q
	var k := 13
	if gs >= 0 and ch >= 0 and k + 1 < folk.size():
		_seat(g, folk[k], pd, gs)
		_seat(g, folk[k + 1], pd, ch)
		await _frames(m, 6)
		_ok((folk[k] as Agents.Unit).anim == "gasing" and (folk[k + 1] as Agents.Unit).anim in ["watch", "clap", "cheer", "point", "talk", "laugh", "listen", "nod", "idle"], "a top is spun and somebody looks on from the stands: %s, %s" % [(folk[k] as Agents.Unit).anim, (folk[k + 1] as Agents.Unit).anim])
	# the evening is over: they go, nobody stays in a pose, nothing is left lying
	for u: Agents.Unit in folk:
		u.timer = 0.0
	g.sky.t = 0.64   # bedtime: nobody new comes
	var gone := await _until(m, 60.0, func() -> bool:
		for u: Agents.Unit in folk:
			u.timer = minf(u.timer, 0.5)
		for id: String in Sports.IDS:
			for u in g.find(id).guests:
				if u != null:
					return false
		return sp.fields.is_empty() or _things(g) == 0)
	await _frames(m, 30)
	var left := _stuck(g)
	_ok(gone and left.is_empty() and _things(g) == 0, "they go home: nobody left in a pose (%s), nothing left lying (%d %s)" % [", ".join(left) if not left.is_empty() else "-", _things(g), _thing_names(g)])

# ---------- Sports Day ----------

static func _press(panel: Control, which: int) -> bool:
	if panel == null or not is_instance_valid(panel):
		return false
	var found: Array = []
	var todo: Array = [panel]
	while not todo.is_empty():
		var n: Node = todo.pop_front()
		if n is Button:
			found.append(n)
		todo.append_array(n.get_children())
	if which >= found.size():
		return false
	(found[which] as Button).pressed.emit()
	return true

## One whole day. opts: join (kinds the player takes part in), walk (a villager is walked), rain, move (the sports
## ground in the race, the hall under the prizes), reload (after the first contest), x3 (the race by the clock at
## three times the speed). Returns what was seen.
static func _day(m: Node, name: String, opts: Dictionary) -> Node:
	var g: Game = m.game
	var f: Festival = g.fest
	var sp: Sports = g.sports
	var rain: bool = opts.get("rain", false)
	var on := await _to_day(m, -0.015)
	_ok(on and str(f.today.get("id", "")) == "sukan", "%s: Sports Day is on the calendar (day %d, %d people)" % [name, g.day, g.pop])
	if not on:
		return m
	g.sky.raining = rain
	# the opening
	var march := f.act("main") as FestActs.March
	var sashes := 0
	var drums := 0
	if march != null:
		for p in march.parts:
			sashes += int(str(p.items.get("back", "")).begins_with("sash"))
			drums += int(p.anim in ["kompang", "drum_stand", "gong_beat"])
	_ok(march != null and march.parts.size() >= 6 and sashes >= 3 and drums >= 2, "%s: the opening: %d walk from the palace, %d in sashes, %d with drums" % [name, march.parts.size() if march != null else 0, sashes, drums])
	if march != null:
		var s0 := march.s
		await _until(m, 14.0, func() -> bool: return march.s > s0 + 1.5, rain)
		_ok(march.s > s0 + 1.0, "%s: the procession moves off (%.1f)" % [name, march.s - s0])
	var walked: Agents.Unit = null
	if opts.get("walk", false):
		for u in g.agents.folk:
			if walked == null and u.role == "villager" and u.director == null and m.walk.can_walk(u) and u.node.visible and u.state != "sleep":
				walked = u
		if walked != null:
			m.walk.open(walked)
			m.walk.walk()
		_ok(walked != null and m.walk.mode == "walk", "%s: the player walks as %s (%s)" % [name, g.agents.name_of(walked) if walked != null else "-", L.t("sp_team_%d" % sp.team_of(walked)) if walked != null else "-"])
	# the contests
	var want := SportDay.held(f)
	var joined := 0
	var tapped := 0.0
	var aimed := 0
	for kind: String in Sports.KINDS:
		var slot: Array = SportDay.SLOT[kind]
		await _hour(m, float(slot[0]) + 0.003)
		var should := want.has(kind) and not sp.has_res(kind)
		if should:   # (what went before is put away first)
			await _until(m, 8.0, func() -> bool:
				f._slow = 0.0
				return f.act("main") is SportDay.Contest and (f.act("main") as SportDay.Contest).kind == kind)
		var c := f.act("main") as SportDay.Contest
		if c != null and c.kind != kind:
			c = null
		if c == null:
			_ok(not should, "%s: %s is %s" % [name, kind, "not held here" if not should else "missing"])
			continue
		var place := "open ground" if c.v.b == null else c.v.b.id
		var join: bool = (opts.get("join", []) as Array).has(kind) and walked != null
		var mine_at := {"tap": 0.0, "aim": 0, "answered": false, "moved": false}
		if opts.get("x3", "") == kind:
			Engine.time_scale = 3.0
			g.sky.speed = 1.0
		var done := await _until(m, 110.0, func() -> bool:
			if walked != null and not mine_at["answered"] and sp.ui.ask != null and is_instance_valid(sp.ui.ask):
				mine_at["answered"] = _press(sp.ui.ask, 0 if join else 1)
			if c.bout != null and c.bout.mine != null and sp.ui.play != null and is_instance_valid(sp.ui.play):
				if c.bout.want == "tap" and _press(sp.ui.play, 0):
					mine_at["tap"] = maxf(float(mine_at["tap"]), c.bout.push)
				elif c.bout.want == "aim" and sp.ui._aim != null and absf(float(sp.ui._aim.get_meta("x")) - 0.5) < 0.08 and _press(sp.ui.play, 0):
					mine_at["aim"] = int(mine_at["aim"]) + int(c.bout.aim > 0.8)
			if opts.get("move", "") == kind and not mine_at["moved"] and c.phase == 1 and c.c > 3.0 and c.v.b != null:
				var at := _elsewhere(g, c.v.b)
				mine_at["moved"] = at.x >= 0 and g.move(c.v.b, at.x, at.y)
				f._slow = 0.0
			return sp.has_res(kind) or not f.acts.has(c), rain)
		if opts.get("x3", "") == kind:
			_ok(done and f.hour() < float(slot[1]), "%s: at three times the speed the %s is over in its time (hour %.3f of %.3f)" % [name, kind, f.hour(), slot[1]])
			Engine.time_scale = 6.0
			g.sky.speed = 0.0
		var e: Array = sp.res[sp.res.size() - 1] if done and sp.has_res(kind) else []
		var people := c.ath.size()
		var in_sash := 0
		for p: Festival.Part in c.ath:
			in_sash += int(str((p.u.node.get_meta(&"rig") as Anim.Rig).fixed[Anim.SLOTS.find("back")]).begins_with("sash"))
		_ok(done and not e.is_empty() and people >= 2 and in_sash == people, "%s: %s at %s: %d in sashes, won by %s%s" % [name, kind, place, people, L.t("sp_team_%d" % int(e[1])) if not e.is_empty() else "nobody", (" (" + str(e[3]) + ")") if not e.is_empty() and str(e[3]) != "" else ""])
		if opts.get("move", "") == kind:
			_ok(mine_at["moved"] and c.v.b != null and c.phase == 2 and Vector2(c.mid.x, c.mid.z).distance_to(Vector2(c.v.b.i + c.v.b.w() * 0.5, c.v.b.j + c.v.b.d() * 0.5)) < 1.0, "%s: the %s was moved in the middle of the %s, and it was played out where it now stands" % [name, place, kind])
		if walked != null:
			_ok(mine_at["answered"], "%s: the player was asked about the %s and said %s" % [name, kind, "yes" if join else "no, just watching"])
		if join:
			joined += int(c.joined == walked or (c.bout != null and c.bout.mine == walked))
			tapped = maxf(tapped, float(mine_at["tap"]))
			aimed += int(mine_at["aim"])
		elif walked != null:
			_ok(c.joined == null and m.walk.mode == "walk", "%s: only watching the %s, the player walks on" % [name, kind])
		if opts.get("reload", false) and kind == "lari":
			m = await _reload(m, name)
			g = m.game
			f = g.fest
			sp = g.sports
			walked = null
			_ok(sp.has_res("lari") and sp.day == g.day and str(f.today.get("id", "")) == "sukan", "%s: saved and read again after the race: the day goes on, the race is remembered (%s)" % [name, str(sp.res)])
	var joins: Array = opts.get("join", [])
	if not joins.is_empty():
		_ok(joined == joins.size() and tapped > 0.2 and (not joins.has("panah") or aimed >= 1), "%s: the player took part in %d contests, the tap helped (%.2f), %d arrows loosed over the middle" % [name, joined, tapped, aimed])
		await _hour(m, 0.525)
		await _frames(m, 10)
		_ok(m.walk.mode == "walk" and m.walk.who == walked and walked.director == null, "%s: after the contest the player walks on as %s" % [name, g.agents.name_of(walked)])
	var held := sp.res.size()
	_ok(held == want.size() and held >= 2, "%s: %d contests held, %d winners: %s" % [name, want.size(), held, str(sp.pts)])
	# the prizes
	if m.walk.mode != "":
		m.walk.close()
	await _hour(m, float(SportDay.PRIZES[0]) + 0.004)
	var pr := f.act("main") as SportDay.Prizes
	_ok(pr != null, "%s: the prizes before the hall" % name)
	if pr != null:
		var hall := g.find("balai")
		var mv := {"moved": false}
		var log0 := g.story.log.size()
		var done := await _until(m, 90.0, func() -> bool:
			if opts.get("move", "") != "" and hall != null and not mv["moved"] and pr.at >= 0:
				var at := _elsewhere(g, hall)
				mv["moved"] = at.x >= 0 and g.move(hall, at.x, at.y)
				f._slow = 0.0
			return sp.told, rain)
		var got := 0
		var up := 0
		for p: Festival.Part in pr.win:
			got += int(str(p.items.get("back", "")).ends_with("_g"))
			up += int(p.u.lift > 0.05 and p.mode == Festival.AT)
		var last: Array = g.story.log[g.story.log.size() - 1] if g.story.log.size() > log0 else []
		_ok(done and pr.win.size() == held and got == held, "%s: %d winners on the step, %d garlands given" % [name, pr.win.size(), got])
		_ok(not last.is_empty() and str(last[1]).begins_with("sukan_") and g.story.text(last) != "" and not g.story.text(last).contains("…") and not sp.hist.is_empty() and int(sp.hist[sp.hist.size() - 1][1]) == sp.champion(), "%s: in the kampung's book: %s" % [name, g.story.text(last) if not last.is_empty() else "-"])
		if opts.get("move", "") != "" and hall != null:
			await _until(m, 20.0, func() -> bool:
				for p: Festival.Part in pr.win:
					if p.mode == Festival.GO:
						return false
				return true, rain)
			var near := 0
			for p: Festival.Part in pr.win:
				near += int(p.u.pos.distance_to(Vector2(hall.i + hall.w() * 0.5, hall.j + hall.d() * 0.5)) < 3.0)
			_ok(mv["moved"] and f.acts.has(pr) and near == pr.win.size(), "%s: the hall was moved under the prizes, and the winners went along: %d of %d" % [name, near, pr.win.size()])
		var medal := ""
		for u in g.agents.folk:
			if medal == "" and sp.medal(u) != "":
				medal = "%s: %s" % [g.agents.name_of(u), sp.medal(u)]
		var solo := 0
		for e: Array in sp.res:
			solo += int(str(e[2]).begins_with("n:") or str(e[2]).begins_with("h:"))
		_ok(medal != "" or solo == 0, "%s: a garland on a winner's card: %s" % [name, medal if medal != "" else "(all won by teams or guests)"])
	await _hour(m, 0.575)
	_ok(f.act("fw") != null, "%s: fireworks over the hall" % name)
	# and afterwards
	await _hour(m, 0.66)
	await _frames(m, 20)
	g.sky.raining = false
	await _hour(m, 0.7)
	await _until(m, 90.0, func() -> bool: return _stuck(g).is_empty() and _things(g) == 0)   # (the last of the evening's players go home)
	var acts := 0
	for a in f.acts:
		acts += int(a is SportDay.Contest or a is SportDay.Prizes or a.key == "main")
	var left := _stuck(g)
	_ok(acts == 0 and left.is_empty() and _things(g) == 0, "%s: afterwards nothing is left: %d scenes, %d things %s, people %s" % [name, acts, _things(g), _thing_names(g), ", ".join(left) if not left.is_empty() else "-"])
	return m

## The kampung is saved, everything is cleared away and it is read again, as when the game is closed and opened.
static func _reload(m: Node, name: String) -> Node:
	var g: Game = m.game
	if m.walk.mode != "":
		m.walk.close()
	var was_off: bool = g.SAVE_OFF
	var was_set: bool = g.settled
	g.SAVE_OFF = false
	g.settled = true
	g.save_game()
	g.fest.stop_all(true)
	g.sports.clear()
	g.sports.res.clear()
	g.sports.day = -1
	for b in g.blds:
		if b.node:
			b.node.queue_free()
	g.blds.clear()
	g.occ.clear()
	g.agents.clear_all()
	g.agents.folk.clear()
	var ok: bool = g.load_game()
	g.SAVE_OFF = was_off
	g.settled = was_set
	g.fest._day = -1
	g.fest._slow = 0.0
	g.sky.speed = 0.0
	await _frames(m, 4)
	g.fest.snap_for = 3
	await _frames(m, 6)
	_ok(ok, "%s: the save is read" % name)
	return m

static func _city_day(m: Node) -> void:
	await _day(m, "city", {"walk": true, "join": ["tali", "panah"], "x3": "raga", "move": "lari"})
	# an older save knows nothing of sports, and reads as before
	var g: Game = m.game
	var d := g.sports.save()
	g.sports.load_from({})
	_ok(g.sports.res.is_empty() and g.sports.hist.is_empty() and g.sports.day == -1, "a kampung saved before there were sports reads with an empty book")
	g.sports.load_from(JSON.parse_string(JSON.stringify(d)))
	_ok(g.sports.hist.size() == 1 and g.sports.res.size() == (d["res"] as Array).size() and g.sports.medals.size() == (d["medals"] as Dictionary).size(), "the book of Sports Day goes into the save and comes out of it")

## A kampung founded just now at another place: a few houses, no sports place, no hall.
static func _small_day(m: Node) -> Node:
	await m.found(1)
	await _frames(m, 4)
	Demo.run(m, "town")
	m.game.loading = false
	m.game.sky.speed = 0.0
	m.game.sky.next_rain = 99999.0
	await _frames(m, 20)
	var g: Game = m.game
	_ok(g.find("padang") == null and g.find("balai") == null and g.pop < 60, "a new small kampung (%s, %d people): no sports place, no hall" % [str(Terrain.site()["id"]), g.pop])
	m = await _day(m, "small", {"walk": true, "reload": true})
	return m

## A place without a river, in the rain.
static func _dry_day(m: Node) -> Node:
	var n := -1
	for k in Terrain.SITES.size():
		if n < 0 and not (Terrain.SITES[k] as Dictionary).has("river") and not (Terrain.SITES[k] as Dictionary).has("streams"):
			n = k
	await m.found(n)
	await _frames(m, 4)
	Demo.run(m, "city")
	m.game.loading = false
	m.game.sky.speed = 0.0
	m.game.sky.next_rain = 99999.0
	await _frames(m, 20)
	var g: Game = m.game
	_ok(not Terrain.has_river(), "a place without a river: %s" % str(Terrain.site()["id"]))
	for id: String in ["padang", "sepak_raga"]:
		_put(m, id, 2)
	var tp := _put(m, "tepian", 1)
	print("SPORT      (%s: the bathing landing %s)" % [str(Terrain.site()["id"]), "stands at the sea, %.2f to swim" % SportGames.Swim.reach_of(g, g.fest.of(tp)) if tp != null else "finds no water to stand at"])
	m = await _day(m, "no river, rain", {"rain": true, "move": "none"})
	return m

# ---------- pictures ----------

static var _pic := false

## Review pictures of a game in full swing: --sportpic=<what>[:<seconds into it>[:<pictures>[:<seconds apart>]]] with --shot=out.png
## --wait=99999. What: lari, tali, raga, panah, renang (Sports Day's contests; with --fest=sukan --look=1 and --t= a little
## before), prizes, opening, or a sports place's id for an evening game at it (with --at=<id>). Nothing is drawn until then.
static func picture(m: Node) -> void:
	if _pic:
		return
	_pic = true
	var a: PackedStringArray = m.arg("sportpic").split(":")
	var secs := float(a[1]) if a.size() > 1 else 4.0
	var n := int(a[2]) if a.size() > 2 else 1
	var gap := float(a[3]) if a.size() > 3 else 0.7
	var g: Game = m.game
	var at := Vector3.INF
	var join: String = m.arg("sportjoin")   # "ask": the question to the walked villager; "play": they said yes
	if join != "":
		for u in g.agents.folk:
			if m.walk.mode != "walk" and u.role == "villager" and u.director == null and m.walk.can_walk(u) and u.node.visible:
				m.walk.open(u)
				m.walk.walk()
	for k in 400000:
		await m.get_tree().process_frame
		RenderingServer.render_loop_enabled = false
		var ask: Control = g.sports.ui.ask
		if join == "ask" and ask != null and is_instance_valid(ask):
			at = Vector3.ZERO
			break
		if join == "play" and ask != null and is_instance_valid(ask):
			_press(ask, 0)
		at = _in_swing(g, a[0], secs)
		if at != Vector3.INF and (join != "play" or (g.sports.ui.play != null and is_instance_valid(g.sports.ui.play))):
			break
	print("SPORTPIC %s at %s, hour %.3f" % [a[0], str(at), g.fest.hour()])
	var path: String = m.arg("shot")
	for k in n:
		RenderingServer.render_loop_enabled = true
		if m.arg("at") == "" and at != Vector3.ZERO:
			m.rig.target = at
			m.rig._has_goal = false
		for q in 5:
			await RenderingServer.frame_post_draw
		m.get_viewport().get_texture().get_image().save_png(path if n == 1 else path.replace(".png", "_%d.png" % k))
		RenderingServer.render_loop_enabled = false
		var t0: float = g.agents.clock
		while g.agents.clock - t0 < gap:
			await m.get_tree().process_frame
	m.get_tree().quit()

## Where the game asked for is being played just now (ZERO: wherever the camera is), INF while it is not.
static func _in_swing(g: Game, what: String, secs: float) -> Vector3:
	for act in g.fest.acts:
		if act is SportDay.Contest and (act as SportDay.Contest).kind == what:
			var c := act as SportDay.Contest
			if c.phase >= 1 and c.bout != null and c.bout.t >= secs:
				return c.mid
		elif act is SportDay.Prizes and what == "prizes" and (act as SportDay.Prizes).at >= int(secs):
			return Vector3.ZERO
		elif act is FestActs.March and what == "opening" and act.key == "main" and (act as FestActs.March).s >= secs:
			return Vector3.ZERO
	if what == "prizes" and g.fest.hour() < float(SportDay.PRIZES[0]):   # (the clock is held for pictures: on to the next contest)
		var live := g.fest.act("main") as SportDay.Contest
		if g.fest.act("main") == null or (live != null and live.phase == 2 and live.c > 6.0):
			var nxt := float(SportDay.PRIZES[0])
			for k: String in Sports.KINDS:
				var s0 := float(SportDay.SLOT[k][0])
				if s0 > g.fest.hour() + 0.004 and s0 < nxt:
					nxt = s0
			g.sky.t = nxt + 0.003
			g.fest._slow = 0.0
	var b := g.find(what)
	if b != null:
		for r: String in g.sports.fields.get(b, {}):
			var bout: SportGames.Bout = g.sports.fields[b][r]
			if bout.who.size() >= 2 and bout.t >= secs and (not (bout is SportGames.Tug) or (bout as SportGames.Tug).state == 1):
				return Vector3.ZERO
	return Vector3.INF
