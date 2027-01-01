class_name ReviewSultan
extends RefCounted
## The check of the Sultan's Birthday treat (--check=sultan) and its pictures (--sultan=<scene>). See Court.
##
## The check plays it as a player would: a tap on the Sultan, the button on his card, the stick, his own buttons.
## Between two looks the kampung is stepped by hand (Agents.tick and Court.tick with a fixed step), so nothing in
## it depends on how fast the machine is or on which frame a timer happens to fire in.

static var bad: PackedStringArray = []
static var g_court: Court
const STEP := 0.05
static var pinned: Array = []   # those brought to a place for a look: they stay there (_run)

static func _ok(yes: bool, what: String) -> void:
	print("SULTAN %s %s" % ["ok  " if yes else "BAD ", what])
	if not yes:
		bad.append(what)

## The kampung goes on for `secs`, the stick held at `stick` (as Walk reads it).
static func _run(m: Node, secs: float, stick := Vector2.ZERO, each := Callable(), feast := false) -> void:
	var g: Game = m.game
	var w: Walk = m.walk
	var n := int(round(secs / STEP))
	for k in n:
		for u: Agents.Unit in pinned:   # (children and the old are called to games and errands of their own: not these, not now)
			if g.agents.kith._of.has(u):
				g.agents.kith._leave_scene(u)
				u.state = "idle"
				u.timer = 900.0
				u.path = PackedVector2Array()
				u.pi = 0
		w._joy_v = stick
		if feast:
			g.fest._process(STEP)
		g.agents.tick(STEP)
		g.court.tick(STEP)
		if each.is_valid():
			each.call()
	w._joy_v = Vector2.ZERO

## The stick that walks somebody in this direction of the map (Walk._drive turns the screen's axes by 45 degrees).
static func _stick(way: Vector2) -> Vector2:
	return Vector2(way.x - way.y, way.x + way.y) * 0.70711

static func _button(root: Node, text: String) -> Button:
	if root is Button and (root as Button).text == text and not root.is_queued_for_deletion():
		return root
	for c in root.get_children():
		var b := _button(c, text)
		if b != null:
			return b
	return null

static func _buttons(root: Node, out: Array) -> void:
	if root is Button and not root.is_queued_for_deletion():
		out.append((root as Button).text)
	for c in root.get_children():
		_buttons(c, out)

## A straight piece of open ground `len` tiles long towards +x, with room beside it for people to stand, as near
## the Palace as there is one. INF: none. `street`: along a paved road only.
static func _strip(m: Node, len_: float, clear := 0.0, street := false) -> Vector2:
	var g: Game = m.game
	var a = g.agents
	var from := g.door(g.find("istana"))
	var best := Vector2.INF
	for j in Terrain.N:
		for i in Terrain.N:
			var p := Vector2(i + 0.5, j + 0.5)
			if p.distance_squared_to(from) >= best.distance_squared_to(from):
				continue
			var good := true
			for k in int(len_ * 2.0) + 1:
				for side: float in [0.0, 0.8, -0.8]:
					var q := p + Vector2(k * 0.5, side)
					var t := Vector2i(floori(q.x), floori(q.y))
					if (street and side == 0.0 and not (g.occ.has(t) and g.occ[t].id == "jalan")) or not g.fest.free_at(q) or (g.occ.has(t) and g.occ[t].id != "jalan") or not a._room_at(q) or m.walk.stand(q, 0.0) < -0.5:
						good = false
						break
				if not good:
					break
			var w := 1.5
			while good and w <= clear:   # for a picture: no roof beside the strip either
				for k in int(len_) + 1:
					for side: float in [w, -w]:
						var t := Vector2i(floori(p.x + k), floori(p.y + side))
						if g.occ.has(t) and g.occ[t].id != "jalan" and not D.is_decor(g.occ[t].id):
							good = false
				w += 1.0
			if good:
				best = p
	return best

## Somebody of the kampung brought to a place to stand there: of this people and age if there is one.
## `unarmed`: not one who bears arms at their work (a hunter with his spear grounds it, as the guards do, whatever his
## people: Court._rite_of), so that the bow looked at is the bow of their people.
static func _bring(g: Game, comm: String, age: int, at: Vector2, taken: Array, unarmed := false) -> Agents.Unit:
	var u: Agents.Unit = null
	for want_comm: bool in [true, false]:
		for o: Agents.Unit in (g.agents.folk if age == 1 else g.agents.kin):
			if u == null and o.age == age and (o.comm == comm or not want_comm) and not taken.has(o) and ReviewCustoms._usable(o) and o.pid > 0 and not (unarmed and o.kind == "pemburu"):
				u = o
	if u == null:
		return null
	taken.append(u)
	pinned = taken
	g.agents.kith._leave_scene(u)
	g.agents.take(u)
	u.comm = comm
	u.state = "idle"
	u.timer = 900.0
	u.gr = 0.0
	u.gm = null
	u.hail = 0.0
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

static func _free(u: Agents.Unit) -> bool:
	var r: Anim.Rig = u.node.get_meta(&"rig")
	return u.rite == "" and (u.gr <= 0.0 or u.gm != g_court.sultan) and r.cue == Vector3.ZERO and u.director == null   # (a greeting between two of them is their own business)

static func _day(g: Game, on: bool, t: float) -> void:
	g.fest.forced = Court.DAY if on else ""
	g.fest._new_day()
	if not on:
		g.fest.today = {}
	g.sky.t = t

## Puts him, and his people about him, at a place, looking along +x.
static func _put(g: Game, at: Vector2) -> void:
	var c = g.court
	c.sultan.pos = at
	c.sultan.lift = 0.0
	c.sultan.node.rotation.y = g.agents.yaw(Vector2(1, 0))
	c._snap = true
	c._attend(0.0)
	c._snap = false
	for u in c.list:
		g.agents._place(u)

static func check(m: Node) -> void:
	bad.clear()
	pinned = []
	var g: Game = m.game
	var a = g.agents
	var c = g.court
	g_court = c
	var w: Walk = m.walk
	Anim.ready()
	g.sky.speed = 0.0
	g.sky.t = 0.2
	ReviewCustoms._calm(g)
	for k in 8:
		await m.get_tree().process_frame
	g.customs.off = true
	g.customs.stop_all()
	g.res["emas"] = 100.0
	var ist := g.find("istana")
	_ok(ist != null and g.run == null, "a kampung of one's own with a Palace")
	if ist == null:
		print("bad: no Palace")
		return

	# ---- another day ----
	_day(g, false, 0.2)
	_run(m, 0.2)
	_ok(c.list.is_empty() and not c.here() and not c.can_take(), "on another day there is no Sultan in the kampung and nothing to take")

	# ---- the figures ----
	var cs: Dictionary = Chars.COSTUMES["sultan"]
	var yellow := Color(str(cs["top"][0]))
	var others := 0
	for kind: String in Chars.COSTUMES:
		if kind == "sultan":
			continue
		for key: String in ["top", "bottom"]:
			for hex: Variant in (Chars.COSTUMES[kind][key] if Chars.COSTUMES[kind].has(key) else []):
				var col := Color(str(hex))
				if absf(col.h - yellow.h) < 0.03 and col.s > 0.8 and col.v > 0.9:
					others += 1
	_ok(yellow.s > 0.8 and yellow.v > 0.9 and absf(yellow.h - 0.13) < 0.04 and others == 0, "yellow is the Sultan's alone: his coat is, nobody else's dress is (%d others)" % others)
	_ok(str(cs.get("hat", "")) == "court" and CourtFigs.is_court("sultan") and CourtFigs.is_court("bentara") and not CourtFigs.is_court("melayu_m"), "he and his people are figures of the court (tied headcloth; no songkok, no crown)")
	var met := 0
	for id: String in AnimsCourt.BOWS + ["ry_walk", "ry_stand", "ry_seat", "ry_give", "ry_bless", "ry_payung", "ry_herald", "ry_tepak", "ry_take"]:
		met += int(not Chars.anim_info(id).is_empty())
	_ok(met == AnimsCourt.BOWS.size() + 9, "all the movements are there (%d)" % met)
	var three := true
	for key: String in Court.T:
		var e: Array = Court.T[key]
		three = three and e.size() == 3 and str(e[0]) != "" and str(e[1]) != "" and str(e[2]) != ""
	_ok(three, "every word of it in three languages (%d lines)" % Court.T.size())

	# ---- the day itself ----
	_day(g, true, 0.2)
	_run(m, 0.2)
	_ok(c.list.size() == 4 and c.sultan != null and c.state == "post" and c.here(), "on the day the Sultan stands in the kampung with three of his people (%d, %s)" % [c.list.size(), c.state])
	if c.sultan == null:
		print("bad: no Sultan")
		return
	var s = c.sultan
	_ok(s.pos.distance_to(c._fore()) < 0.05 and s.node.visible and s.kind == "sultan" and c.bearer.variant == 2 and c.heralds.size() == 2, "before the Palace door: he, the umbrella bearer and two heralds")
	_ok(a._everyone.has(c.list) and not a.folk.has(s) and not a.kin.has(s), "they are nobody's villagers (seen and tapped like everybody, counted with none)")
	var run_was := g.run
	g.run = Cabaran.new()
	var off = not c.here() and not c.marches() and c.joy() == 0.0
	g.run = run_was
	_ok(off, "in a Cabaran run there is none of it")

	# ---- the procession ----
	var rows_home := 0
	var act: FestActs.March = FestActs.royal(g.fest)
	rows_home = act.rows.size()
	var lone := 0
	for r: Dictionary in act.rows:
		lone += int(str(r["walk"]) == "procession" and not r.has("it"))
	_ok(c.march == act and lone == 0, "the procession is his: he walks in it, in the place of the parasol that went alone")
	g.fest.snap_for = 3
	g.fest.run(act, "main")
	_run(m, 0.2)
	g.fest.snap_for = 0
	_ok(c.state == "march" and s.pos.distance_to(act.slot(Court.BACK, 0.0)) < 0.05, "he is at his place in it (%.2f from it)" % s.pos.distance_to(act.slot(Court.BACK, 0.0)))
	var from = s.pos
	var st := {"over": 0.0, "far": false, "both": 0}   # (what the looks between two steps have seen)
	var watch := func() -> void: st["over"] = maxf(st["over"], c.canopy().distance_to(c.sultan.pos))
	for n in int(12.0 / STEP):   # (the procession is stepped by hand like everything here)
		act.t += STEP
		act.tick(STEP)
		for p: Festival.Part in act.parts:
			g.fest._part(p, STEP)
		_run(m, STEP, Vector2.ZERO, watch)
	_ok(s.pos.distance_to(from) > 1.0 and s.pos.distance_to(act.slot(Court.BACK, 0.0)) < 0.4 and float(st["over"]) < 0.01, "and goes with it under the umbrella (%.1f tiles in 12 s, the canopy never more than %.3f from over him)" % [s.pos.distance_to(from), st["over"]])
	g.fest._close(act)
	_run(m, 0.2)
	_ok(c.state == "post" and c.march == null, "when it has arrived he stays and stands in state")
	g.run = Cabaran.new()
	var act2: FestActs.March = FestActs.royal(g.fest)
	g.run = run_was
	_ok(act2.rows.size() == 16 and rows_home == 15 and c.march == null, "a Cabaran run keeps the procession it had (%d places; here %d and the four of the court)" % [act2.rows.size(), rows_home])

	# ---- a tap, the card, the button ----
	var where := _strip(m, 9.0)
	_ok(where != Vector2.INF, "a straight piece of open ground to walk along")
	if where == Vector2.INF:
		print("bad: no open ground")
		return
	_put(g, where)
	m.rig.target = s.node.position
	m.rig.zoom = 6.0
	m.rig._has_goal = false
	m.rig.refresh()
	var hit = a.pick_person(m.rig.screen_of(s.node.position + Vector3(0, 0.3, 0)), m.rig)
	_ok(hit == s, "a tap on him finds him")
	w.open(s)
	w._draw_card()
	var texts: Array = []
	_buttons(w.card, texts)
	var worded := texts.filter(func(x: String) -> bool: return x != "")
	_ok(w.mode == "card" and worded.size() == 1 and worded[0] == Court.t("walk"), "his card has one button with a word on it: %s" % [worded])
	var bt := _button(w.card, Court.t("walk"))
	if bt != null:
		bt.pressed.emit()
	_ok(w.mode == "walk" and w.who == s and c.state == "walk" and s.led, "pressed: the player walks as the Sultan")

	# ---- he walks in state, and does no work ----
	_put(g, where)
	var p0 = s.pos
	st["over"] = 0.0
	_run(m, 4.0, _stick(Vector2(1, 0)), watch)
	var v = s.pos.distance_to(p0) / 4.0
	_ok(v > 0.3 and v < 0.75 and s.anim == "ry_walk" and s.pack == "", "the stick right out: he walks at %.2f tiles a second (a villager: up to %.1f), and carries nothing" % [v, Walk.TOP])
	_ok(float(st["over"]) < 0.01 and c.bearer.pos.distance_to(s.pos) < Court.OVER + 0.01, "the umbrella stays over him (never more than %.3f off)" % st["over"])
	var f := Vector2(sin(s.node.rotation.y), cos(s.node.rotation.y))
	_ok((c.heralds[0].pos - s.pos).dot(f) > 0.3 and (c.heralds[1].pos - s.pos).dot(f) > 0.3 and (c.bearer.pos - s.pos).dot(f) < -0.3, "the heralds go before him, the bearer a step behind")
	var work: Game.Bld = null
	for b in g.blds:
		if work == null and int(D.B[b.id].get("workers", 0)) > 0 and not g.works.is_site(b) and b.woe == "" and Deeds.any(b.id) and not D.is_decor(b.id) and not D.flat(b.id):
			work = b
	_ok(work != null, "a place of work to stand at")
	if work != null:
		_put(g, g.door(work))
		c._near_at = 0.0
		w._place_t = 0.0
		w._acts_key = "-"
		w._actions()
		texts = []
		_buttons(w.acts, texts)
		var mine := [Court.t("alms"), Court.t("bless"), Court.t("seat"), Court.t("rise"), L.t("act_eyes")]   # (the last is no work: his own eyes)
		var foreign := texts.filter(func(x: String) -> bool: return not mine.has(x))
		_ok(w.near_place() == work and texts.has(Court.t("bless")) and foreign.is_empty() and w.act == "", "at the door of the %s a villager is offered its work; he is offered only %s" % [work.id, texts])
		_ok(g.felling.offer(w) == "" or foreign.is_empty(), "he is offered no tree to fell")
		# ---- bless the work ----
		var lvl := work.lvl
		var made := work.prog
		bt = _button(w.acts, Court.t("bless"))
		if bt != null:
			bt.pressed.emit()
		_ok(c.deed == "bless", "Bless the work, pressed")
		_run(m, 3.4)
		_ok(c.deed == "" and c.blessed.has(work) and c.blessed[work] is MeshInstance3D and work.lvl == lvl and work.prog == made, "a yellow pennant stands by its door; the place itself is as it was")
		c._near_at = 0.0
		_ok(not c.offers().has("bless"), "it is blessed once")

	# ---- the wave of bows ----
	_put(g, where)
	_run(m, 0.2)
	var taken: Array = []
	var crowd: Array = []   # [unit, what is expected]
	var k := 0
	for comm: String in D.COMM:
		var u := _bring(g, comm, 1, where + Vector2(2.6 + k * 0.6, 0.8 if k % 2 == 0 else -0.8), taken, true)
		if u != null:
			crowd.append([u, comm])
		k += 1
	_ok(crowd.size() == 5, "a crowd of all five communities along his way (%d)" % crowd.size())
	var kid := _bring(g, "melayu", 0, where + Vector2(2.9, 1.15), taken)
	var old := _bring(g, "cina", 2, where + Vector2(5.9, 0.8), taken)
	var far := _bring(g, "india", 1, where + Vector2(4.0, 0.8 + Court.NOTICE + 1.6), taken)
	var cane := _bring(g, "iban", 2, where + Vector2(5.5, -0.8), taken)   # an elder who walks with a stick
	if cane != null:
		var n := 1
		while (cane.node.get_meta(&"rig") as Anim.Rig).stick == "" and n < 40:   # (three in four do, by their number: one of those)
			Chars.set_person(cane.node, n)
			n += 1
	var guard: Agents.Unit = null
	for o: Agents.Unit in a.guards:
		if guard == null and not o.gone and o.node.visible and o.director == null and not o.lying:
			guard = o
	if guard != null:
		guard.pos = where + Vector2(6.5, -0.8)
		guard.path = PackedVector2Array()
		guard.pi = 0
		guard.state = "watch"   # (as the two who keep the Palace door stand)
		guard.timer = 900.0
		a._place(guard)
	# only these are looked at, and none of them has bowed yet today: whoever else happens to be about has just done so
	# (else passers-by might be the most that bow at once, or one of these have met him a minute ago, and be left out)
	for l: Array[Agents.Unit] in [a.folk, a.kin, a.guards, a.heroes]:
		for u: Agents.Unit in l:
			if c.bows.has(u):
				c._release(c.bows[u], true)
			c.met[u] = a.clock + 900.0
			if taken.has(u) or u == guard:
				c.met.erase(u)
				c.stay.erase(u)
	var seen := {}       # unit -> [times it went down, the rite, how near he was when it began, how deep, how far when first turned, seconds going down]
	st["pill"] = 0
	st["talk"] = 0
	var log := func() -> void:
		st["over"] = maxf(st["over"], c.canopy().distance_to(s.pos))
		if far != null and c.bows.has(far):
			st["far"] = true
		for rec: CourtBook.Bow in c.bows.values():
			st["pill"] = int(st["pill"]) + int(not Doing.task(g, rec.u).is_empty())
			st["talk"] = int(st["talk"]) + int(not c.minds(rec.u))
			if not seen.has(rec.u):
				seen[rec.u] = [0, "", 99.0, 0.0, rec.u.pos.distance_to(s.pos), 0.0, -1]
			var e: Array = seen[rec.u]
			if rec.phase >= 1 and int(e[6]) < 1:
				e[0] = int(e[0]) + 1
				e[1] = rec.rite
				e[2] = rec.u.pos.distance_to(s.pos)
			if rec.phase == 1 and rec.d < 1.0:
				e[5] = float(e[5]) + STEP
			e[6] = rec.phase
			e[3] = maxf(float(e[3]), rec.d)
		for u: Agents.Unit in seen:
			if not c.bows.has(u):
				seen[u][6] = -1
	st["over"] = 0.0
	_run(m, 0.6, Vector2.ZERO, log)
	var early := 0
	for e: Array in crowd:
		early += int(seen.has(e[0]) and int(seen[e[0]][0]) > 0)
	_ok(early == 0, "from 2.6 tiles and more away nobody bows yet (%d did)" % early)
	_run(m, 16.0, _stick(Vector2(1, 0)), log)
	_ok(s.pos.x > where.x + 7.0, "he has walked past them all (%.1f tiles)" % (s.pos.x - where.x))
	var want := {"melayu": ["ry_sembah", "ry_sembah_k"], "cina": ["ry_gong"], "india": ["ry_vanakkam"], "kadazan": ["ry_dada"], "iban": ["ry_dada"]}
	for e: Array in crowd:
		var u: Agents.Unit = e[0]
		var r: Array = seen.get(u, [0, "", 99.0, 0.0, 99.0, 0.0, -1])
		_ok(int(r[0]) == 1 and (want[e[1]] as Array).has(r[1]) and float(r[3]) >= 1.0 and float(r[2]) <= Court.BOW and float(r[4]) <= Court.NOTICE + 0.3 and _free(u),
			"%s: turned to him at %.1f tiles, bowed once (%s) when he was %.1f away, rose and is free again" % [e[1], float(r[4]), r[1], float(r[2])])
	if kid != null:
		var r: Array = seen.get(kid, [0, "", 99.0, 0.0, 99.0, 0.0, -1])
		_ok(int(r[0]) == 1 and str(r[1]) in ["ry_sembah", "ry_gong", "ry_vanakkam", "ry_dada"] and float(r[3]) >= 1.0 and _free(kid), "a child: wide-eyed, then a quick bow like the grown-up next to it (%d time, %s, down in %.2f s to %.1f)" % [int(r[0]), r[1], float(r[5]), float(r[3])])
	else:
		print("SULTAN      (no child in this kampung to try)")
	if old != null:
		var r: Array = seen.get(old, [0, "", 99.0, 0.0, 99.0, 0.0, -1])
		var grown: Array = seen.get(crowd[1][0], [0, "", 99.0, 0.0, 99.0, 0.0, -1]) if crowd.size() > 1 else r
		_ok(int(r[0]) == 1 and float(r[3]) >= 1.0 and float(r[5]) > float(grown[5]) + 0.2 and _free(old), "an elder bows more slowly (down in %.2f s, a grown-up in %.2f s)" % [float(r[5]), float(grown[5])])
	else:
		print("SULTAN      (no elder in this kampung to try)")
	if cane != null:
		var r: Array = seen.get(cane, [0, "", 99.0, 0.0, 99.0, 0.0, -1])
		var rg: Anim.Rig = cane.node.get_meta(&"rig")
		Chars.pose(cane.node, "ry_stick", 1.0)
		var kept := rg.stick != "" and rg.ids[0] == rg.stick
		Chars.pose(cane.node, "ry_sembah", 1.0)
		_ok(int(r[0]) == 1 and str(r[1]) == "ry_stick" and float(r[3]) >= 1.0 and kept and rg.ids[0] == "" and _free(cane), "an elder with a walking stick bows leaning on it (%s); it is put by where both hands are wanted" % r[1])
	else:
		print("SULTAN      (no second elder in this kampung to try)")
	_ok(int(st["pill"]) == 0 and int(st["talk"]) == 0 and (far == null or not c.minds(far)), "nobody who bows has a picture of their work over their head, nor small talk to make")
	if guard != null:
		var r: Array = seen.get(guard, [0, "", 99.0, 0.0, 99.0, 0.0, -1])
		_ok(int(r[0]) == 1 and str(r[1]) == "ry_guard", "a guard grounds his weapon and bows his head (%s)" % r[1])
	else:
		print("SULTAN      (no guard in this kampung to try)")
	_ok(far != null and not st["far"] and not seen.has(far), "somebody %.1f tiles from his way goes on with their day" % (Court.NOTICE + 1.6))
	_ok(float(st["over"]) < 0.01, "the umbrella was over him all the way (%.3f)" % st["over"])
	# back the same way at once: nobody bows a second time so soon
	_run(m, 16.0, _stick(Vector2(-1, 0)), log)
	var twice := 0
	for e: Array in crowd:
		twice += int(int(seen[e[0]][0]) > 1) if seen.has(e[0]) else 0
	_ok(twice == 0 and s.pos.x < where.x + 1.5, "walking back past them at once: nobody bows twice in a short while (%d did)" % twice)

	# ---- a crowd: so many at once and no more ----
	for u: Agents.Unit in c.bows.keys():
		c._release(c.bows[u], true)
	var many: Array = []   # [unit, where they were]
	for u: Agents.Unit in a.folk:
		if many.size() < Court.MOST + 6 and not taken.has(u) and c._free(u) and u.pack == "":
			many.append([u, u.pos])
			c.met.erase(u)
			c.stay.erase(u)
	var low_was := Prefs.low
	var at_once: Array = []
	for saver: bool in [false, true]:
		Prefs.low = saver
		for n in many.size():
			var u: Agents.Unit = many[n][0]
			if c.bows.has(u):
				c._release(c.bows[u], false)
			c.met.erase(u)
			c.stay.erase(u)
			u.pos = s.pos + Vector2(1.3, 0).rotated(TAU * n / many.size())
		c._look_round()
		at_once.append(c.bows.size())
	Prefs.low = low_was
	for e: Array in many:
		var u: Agents.Unit = e[0]
		if c.bows.has(u):
			c._release(c.bows[u], true)
		c.met[u] = a.clock + 900.0
		u.pos = e[1]
		a._place(u)
	_ok(many.size() == Court.MOST + 6 and at_once == [Court.MOST, 8], "with %d people round him at once %d bow, in Saver %d" % [many.size(), at_once[0], at_once[1]])

	# ---- alms ----
	var aside := where + Vector2(8.5, 0.0)   # (out of the way for a moment: further off than anybody turns to him)
	for e: Array in crowd:
		(e[0] as Agents.Unit).pos = aside
	for o: Agents.Unit in [kid, old, far, cane, guard]:
		if o != null:
			o.pos = aside + Vector2(0, 0.5)
	_put(g, where)
	_run(m, 0.5)
	var gold := float(g.res["emas"])
	var given := 0
	var again := false
	st["near"] = 0.0
	st["hands"] = 0
	var hand := func() -> void:   # how near he stands to them when the coins change hands
		if c.deed == "alms" and c.deed_t >= 1.45 and c.deed_t < 1.45 + STEP - 0.001:
			st["near"] = maxf(st["near"], s.pos.distance_to(c.deed_who.pos))
			st["hands"] = int(st["hands"]) + 1
	var joys: Array = []
	var got := {}
	for n in crowd.size() + 3:
		if given >= Court.ALMS_MAX:
			break
		var u: Agents.Unit = crowd[n % crowd.size()][0]
		u.pos = s.pos + Vector2(0.45, 0.1)
		a._place(u)
		_run(m, 0.2)
		c._near_at = 0.0
		w._acts_key = "-"
		w._actions()
		bt = _button(w.acts, Court.t("alms"))
		var to = c.alms_to()   # (the nearest who has had none: this one, unless somebody of the kampung stands nearer still)
		if given == 3:
			g.res["emas"] = 0.0   # an empty treasury does not stop him
		if bt != null and to != null and not got.has(to):
			bt.pressed.emit()
			for q in 12:   # (he may have a step or two to go to them first)
				if c.deed != "" or q < 1:
					_run(m, 0.5, Vector2.ZERO, hand)
			_run(m, 1.2)
			given += 1
			got[to] = true
			joys.append(c.joy())
			c._near_at = 0.0
			again = again or c.alms_to() == to or not c.alms.has(to.pid) or not _free(to)
			if given == 4:
				g.res["emas"] = gold - 3.0 * Court.ALMS_GOLD
		u.pos = aside
		a._place(u)
	_ok(given == 5 and not again and int(st["hands"]) == 5 and float(st["near"]) <= 0.75, "alms: five people are given once each, nobody a second time (%d gifts), and he steps up to them for it (%.2f tiles)" % [given, st["near"]])
	_ok(is_equal_approx(float(g.res["emas"]), gold - 4.0 * Court.ALMS_GOLD), "each gift is %d gold from the treasury (an empty treasury does not stop him): %d -> %d" % [int(Court.ALMS_GOLD), int(gold), int(g.res["emas"])])
	_ok(joys == [1.0, 2.0, 3.0, 4.0, 5.0] and c.joy() == Court.ALMS_JOY * Court.ALMS_MAX, "happiness +%d for each, +%d at most: %s" % [int(Court.ALMS_JOY), Court.ALMS_MAX, joys])
	var sixth := _bring(g, "melayu", 1, s.pos + Vector2(0.7, 0.2), taken)
	c._near_at = 0.0
	_ok(sixth != null and c.alms_to() == null and not c.offers().has("alms"), "a sixth is not offered: the alms of the day are capped")
	if sixth != null:
		sixth.pos = aside
	g.day += 1
	var next = c.joy()
	g.day -= 1
	_ok(next == 0.0, "the day after, that happiness is gone")

	# ---- the seat ----
	_put(g, c._fore())
	for n in mini(3, crowd.size()):
		var u: Agents.Unit = crowd[n][0]
		u.pos = a.clear_spot(c._fore() + c._out(ist) * (2.5 + n * 0.6) + Vector2(n - 1.0, 0) * 0.8)
		a._place(u)
	_run(m, 0.3)
	c._near_at = 0.0
	w._acts_key = "-"
	w._actions()
	bt = _button(w.acts, Court.t("seat"))
	_ok(bt != null, "before the Palace he is offered the seat")
	if bt != null:
		bt.pressed.emit()
		var bowed := {}
		var sit := func() -> void:
			var n := 0
			for gst: CourtBook.Guest in c.guests:
				n += int(gst.phase == 3)
				if gst.d >= 1.0:
					bowed[gst.u] = true
			st["both"] = maxi(st["both"], n)
			st["over"] = maxf(st["over"], c.canopy().distance_to(s.pos))
		st["over"] = 0.0
		_run(m, 8.0, Vector2.ZERO, sit)
		var came = c.guests.size()
		_ok(c.deed == "seat" and c.seated and c.seat_node != null and s.anim == "ry_seat" and came >= mini(3, crowd.size()), "he sits in state on the seat; %d people are called before him" % came)
		Chars.pose(s.node, "ry_seat", 1.0)
		var low := (s.node.get_meta(&"rig") as Anim.Rig).p[Anim.J.HIPS].y
		_ok(low < -0.06, "and he is SEATED there: cross-legged on the cushion (his hips %.3f under where they are when he stands)" % -low)
		_run(m, 45.0, Vector2.ZERO, sit)
		_ok(bowed.size() == came and int(st["both"]) == 1 and c.guests.is_empty() and float(st["over"]) < 0.01, "they come and bow one after the other (%d of %d, never two at once) and go back to their day; the umbrella over him" % [bowed.size(), came])
		var all_free := true
		for u: Agents.Unit in bowed:
			all_free = all_free and u.director == null
		w._acts_key = "-"
		w._actions()
		bt = _button(w.acts, Court.t("rise"))
		if bt != null:
			bt.pressed.emit()
		_run(m, 0.2)
		_ok(all_free and bt != null and c.deed == "" and c.seat_node == null and not c.seated and s.lift == 0.0, "Rise: the seat is put away, he stands, everybody is free")

	# ---- saved and loaded in the middle of it ----
	var kept: Dictionary = c.save()
	var whole: Variant = JSON.parse_string(g.save_text())
	c.load_from(JSON.parse_string(JSON.stringify(kept)))
	_ok(c.list.is_empty() and w.mode == "" and c.alms.size() == 5 and c.told and c.blessed.size() == (1 if work != null else 0), "saved and loaded while walking as him: the walk has ended cleanly, the alms and the pennant of today are kept")
	_run(m, 0.2)
	_ok(c.list.size() == 4 and c.state == "post" and c.sultan.pos.distance_to(c._fore()) < 0.05 and c.can_take(), "and he stands before the Palace again, to be taken again")
	s = c.sultan
	c.load_from(null)
	var none = c.alms.is_empty() and not c.told and c.blessed.is_empty() and c.list.is_empty()
	c.load_from(kept)
	_run(m, 0.2)
	s = c.sultan
	_ok(none and whole is Dictionary and (whole as Dictionary).get("court") is Dictionary, "it is in the kampung's save; a save from before this treat loads as nothing given and nothing told")

	# ---- step down ----
	var bar: bool = m.ui.bar.visible
	_put(g, where)
	w.open(s)
	w.walk()
	_run(m, 2.0, _stick(Vector2(1, 0)))
	w._key = ""
	w._draw_card()
	bt = _button(w.card, Court.t("down"))
	_ok(w.mode == "walk" and bt != null and not m.ui.bar.visible, "walking again: Step down is on his card")
	if bt != null:
		bt.pressed.emit()
	_ok(w.mode == "follow" and c.state == "post" and not s.led and s.director == c and m.ui.bar.visible == bar, "pressed: the player has the usual view and buttons back")
	var t := 0.0
	while t < 240.0 and s.pos.distance_to(c._fore()) > 0.05:
		_run(m, 1.0)
		t += 1.0
	var held := 0
	for u: Agents.Unit in taken:   # (the people of this check; whoever passes the Palace now bows to him there, as they should)
		held += int(u.director == c or (u.rite.begins_with("ry_") and u.pos.distance_to(s.pos) > Court.NOTICE + 1.0))
	_ok(s.pos.distance_to(c._fore()) < 0.05 and s.anim == "ry_stand" and c.bearer.pos.distance_to(s.pos) < Court.OVER + 0.01 and held == 0 and c.can_take(), "he has walked back to the Palace with his people (%d s) and stands there; nobody is left bowing" % int(t))
	w.close()

	# ---- dusk ----
	w.open(s)
	w.walk()
	_put(g, c._fore() + c._out(ist) * 1.5)
	_run(m, 0.5)
	g.sky.t = Court.DUSK + 0.005
	_run(m, 0.2)
	_ok(w.mode != "walk" and c.state == "leave", "at dusk the walk ends by itself and he turns for home")
	t = 0.0
	while t < 60.0 and not c.list.is_empty():
		_run(m, 1.0)
		t += 1.0
	_ok(c.list.is_empty() and c.sultan == null and w.mode == "" and w.who == null, "he has gone in (%d s); the card is closed" % int(t))
	_ok(not c.blessed.is_empty() or work == null, "the pennant still flies ...")
	g.sky.t = D.WORK_END + 0.01
	_run(m, 0.2)
	_ok(c.blessed.is_empty(), "... and comes down when the tools go down")

	# ---- the next day ----
	_day(g, false, 0.2)
	g.day += 1
	_run(m, 0.5)
	m.rig.target = Vector3(c._fore().x, 0, c._fore().y)
	m.rig.refresh()
	hit = a.pick_person(m.rig.screen_of(Vector3(c._fore().x, 0.3, c._fore().y)), m.rig)
	_ok(c.list.is_empty() and not c.can_take() and (hit == null or (hit.role != "sultan" and hit.role != "istana")) and c.joy() == 0.0, "the next day: a tap where he stood finds no Sultan, and nothing of it is offered")
	g.day -= 1
	# ---- the calendar's card says so, in one line ----
	FestCard.open(m.ui.fui, Court.DAY)
	var told := 0
	for lb: Label in m.ui.sheet_body.find_children("*", "Label", true, false):
		told += int(lb.text == Court.t("cal"))
	FestCard.open(m.ui.fui, "kaamatan")
	var other := 0
	for lb: Label in m.ui.sheet_body.find_children("*", "Label", true, false):
		other += int(lb.text == Court.t("cal"))
	m.ui.close_sheet()
	_ok(told == 1 and other == 0, "the calendar's card for the Sultan's Birthday has one line about the treat, no other card has it")
	if bad.is_empty():
		print("SULTAN all well")
	else:
		for b in bad:
			print("bad: ", b)

# ---------- pictures ----------

## --sultan=<scene>[:<seconds>]: the day is the Sultan's Birthday and the scene is set under the camera, played by
## hand for so many seconds (so that the picture is the same on a slow machine as on a fast one).
##   stand   he and his people before the Palace          card    his card, just tapped
##   wave    walking down a line of people who bow        bows    the five communities, a child and an elder, bowing close up
##   seat    sitting in state, people before him          alms    giving alms
##   march   in the procession                            bless   blessing a place of work
##   strip   nine moments of the wave in one picture, as he walks down a street (--every= seconds apart, --shot= the file)
static func stage(m: Node, spec: String) -> void:
	var g: Game = m.game
	var a = g.agents
	var c = g.court
	var w: Walk = m.walk
	var what := spec.get_slice(":", 0)
	var secs := float(spec.get_slice(":", 1)) if spec.contains(":") else -1.0
	ReviewCustoms._calm(g)
	g.customs.off = true
	g.sky.speed = 0.0
	g.sky.t = 0.2
	for k in 600:   # (the big town begins with everybody at the Palace door: they go to their work first)
		g.agents.tick(0.1)
	_day(g, true, 0.2)
	c.told = true
	g.agents.tick(STEP)
	c.tick(STEP)
	if c.sultan == null:
		print("bad: no Sultan to show")
		return
	var s = c.sultan
	var ist := g.find("istana")
	var zoom := float(m.arg("zoom")) if m.arg("zoom") != "" else 0.0
	var walked := false
	match what:
		"stand":
			_run(m, maxf(secs, 1.0))
			zoom = zoom if zoom > 0.0 else 3.6
		"card":
			_run(m, maxf(secs, 1.0))
			zoom = zoom if zoom > 0.0 else 5.0
			w.open(s)
		"march":
			var act: FestActs.March = FestActs.royal(g.fest)
			g.fest.snap_for = 3
			g.fest.run(act, "main")
			g.fest.snap_for = 0
			for n in int(maxf(secs, 6.0) / STEP):
				act.t += STEP
				act.tick(STEP)
				for p: Festival.Part in act.parts:
					g.fest._part(p, STEP)
				_run(m, STEP)
			zoom = zoom if zoom > 0.0 else 5.0
		"wave", "bows", "alms", "strip":
			var where := _strip(m, 7.0, 1.5, true) if what == "strip" else Vector2.INF
			if where == Vector2.INF:
				where = _strip(m, 9.0, 4.5)
			if where == Vector2.INF:
				where = _strip(m, 9.0)
			if where == Vector2.INF:
				print("bad: no open ground")
				return
			var taken: Array = []
			var k := 0
			var crowd: Array = []
			for comm: String in D.COMM:
				crowd.append(_bring(g, comm, 1, where + Vector2(2.4 + k * 0.8, 1.05 if k % 2 == 0 else -1.05), taken))
				k += 1
			crowd.append(_bring(g, "melayu", 0, where + Vector2(2.8, 1.2), taken))
			crowd.append(_bring(g, "cina", 2, where + Vector2(6.4, 1.05), taken))
			crowd.append(_bring(g, "india", 0, where + Vector2(4.4, -1.2), taken))
			crowd.append(_bring(g, "melayu", 1, where + Vector2(4.8, 1.1), taken))
			crowd.append(_bring(g, "iban", 2, where + Vector2(7.0, -1.05), taken))
			for u: Agents.Unit in crowd:
				if u != null:
					u.node.rotation.y = a.yaw(Vector2(0, -1) if u.pos.y > where.y else Vector2(0, 1))
			_put(g, where + (Vector2(3.5, 0) if what == "bows" else (Vector2(2.2, 0) if what == "alms" else Vector2.ZERO)))
			if what == "strip":   # most of them on the far side of the street, so that the camera sees their faces
				for n in crowd.size():
					var u: Agents.Unit = crowd[n]
					if u != null:
						u.pos = where + (Vector2(1.6 + n * 0.62, -0.95 - 0.3 * (n % 2)) if n < 8 else Vector2(2.2 + (n - 8) * 2.4, 1.1))
						u.node.rotation.y = a.yaw(Vector2(1, 0))
						a._place(u)
			if what == "bows":   # round him on the far side, so that the camera sees their faces
				for n in crowd.size():
					var u: Agents.Unit = crowd[n]
					if u != null:
						u.pos = s.pos + Vector2(-1, -1).normalized().rotated((n - (crowd.size() - 1) * 0.5) * 0.36) * (1.1 + 0.28 * (n % 2))
						u.node.rotation.y = a.yaw(s.pos - u.pos)
						a._place(u)
			w.open(s)
			w.walk()
			walked = true
			if what == "wave" or what == "strip":
				_run(m, maxf(secs, 0.0), _stick(Vector2(1, 0)))
				if what == "wave":
					w.auto = _stick(Vector2(1, 0))
			elif what == "bows":
				_run(m, maxf(secs, 2.4))
			else:
				if crowd[0] != null:
					(crowd[0] as Agents.Unit).pos = s.pos + Vector2(0.42, -0.5)   # (beside him as the camera sees it)
				_run(m, 2.0)
				c._near_at = 0.0
				c.do("alms")
				_run(m, maxf(secs, 1.2))
		"bless":
			var work: Game.Bld = null
			for b in g.blds:
				if b.id == m.arg("pick", "kebun") and work == null:
					work = b
			if work == null:
				print("bad: no such place")
				return
			_put(g, g.door(work) + c._out(work) * 0.3)
			w.open(s)
			w.walk()
			walked = true
			_run(m, 0.5)
			c._near_at = 0.0
			c.do("bless")
			_run(m, maxf(secs, 1.6))
		"seat":
			var taken: Array = []
			var k := 0
			for comm: String in D.COMM:
				_bring(g, comm, 1, a.clear_spot(c._fore() + c._out(ist) * (2.2 + (k % 2) * 0.6) + Vector2(k - 2.0, 0) * 0.7), taken)
				k += 1
			w.open(s)
			w.walk()
			walked = true
			_run(m, 0.3)
			c._near_at = 0.0
			c.do("seat")
			_run(m, maxf(secs, 8.0))
		_:
			print("bad: no such scene: ", what)
			return
	m.rig.target = Vector3(s.node.position.x, 0, s.node.position.z)
	m.rig._has_goal = false
	if walked:   # the walker's view, there at once
		w.view._t = 1.0
		w._glide = false
		m.rig.zoom = zoom if zoom > 0.0 else w.view.zoom()
	else:
		m.rig.zoom = zoom
	m.rig.refresh()

## --sultan=strip: the wave of bows as nine pictures in one, each some seconds after the one before (stepped by hand).
static func strip(m: Node, file: String) -> void:
	var s: Agents.Unit = m.game.court.sultan
	var every := float(m.arg("every", "1.3"))
	var cell := Vector2i(560, 400)
	var out := Image.create(cell.x * 3, cell.y * 3, false, Image.FORMAT_RGB8)
	m.ui.visible = false
	for k in 9:
		RenderingServer.render_loop_enabled = false
		_run(m, every if k > 0 else 0.5, _stick(Vector2(1, 0)))
		m.rig.target = Vector3(s.node.position.x, 0, s.node.position.z)
		m.rig.refresh()
		await m.get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		for q in 4:
			await RenderingServer.frame_post_draw
		var im: Image = m.get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		var size := Vector2i(mini(im.get_width(), int(cell.x * 1.5)), mini(im.get_height(), int(cell.y * 1.5)))
		im = im.get_region(Rect2i((im.get_size() - size) / 2, size))
		im.resize(cell.x, cell.y, Image.INTERPOLATE_LANCZOS)
		out.blit_rect(im, Rect2i(Vector2i.ZERO, cell), Vector2i((k % 3) * cell.x, (k / 3) * cell.y))
	out.save_png(file)
