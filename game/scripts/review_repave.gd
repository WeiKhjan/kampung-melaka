class_name ReviewRepave
extends RefCounted
## Review and check of rearranging the town (Repave, RepaveUI, Planner.village).
##   --repave=chart[:up]   the town as letters with the planner's lanes drawn in (":up": with every road taken up first)
##   --repave=<stage>      for a picture: sheet | ask | lift | up | upsheet | lanes | plan | after (see pose)
##   --check=repave        the whole of it, as a player would do it

static var _bad := 0

static func _ok(good: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if good else "FAIL", what])
	if not good:
		_bad += 1

## The town as letters: o a path, + a path the plan would lay, # a building (its first letter at its door side),
## : a field, ~ water, = a bridge or a boat lane, ^ jungle and rock, . open ground, * a doorstep with no path.
static func chart(g: Game, tiles: Array) -> String:
	var lo := Vector2i(Terrain.N, Terrain.N)
	var hi := Vector2i.ZERO
	for b in g.blds:
		lo = Vector2i(mini(lo.x, b.i), mini(lo.y, b.j))
		hi = Vector2i(maxi(hi.x, b.i + b.w()), maxi(hi.y, b.j + b.d()))
	lo = Vector2i(maxi(0, lo.x - 2), maxi(0, lo.y - 2))
	hi = Vector2i(mini(Terrain.N, hi.x + 2), mini(Terrain.N, hi.y + 2))
	var plan := {}
	for t: Vector2i in tiles:
		plan[t] = true
	var doors := {}
	for b in g.blds:
		if b.id != "jalan" and Works.takes(b.id) and D.B[b.id]["cat"] != "decor":
			doors[Planner._tile(g.door(b))] = true
	var out := ""
	for j in range(lo.y, hi.y):
		var line := "MAP "
		for i in range(lo.x, hi.x):
			var t := Vector2i(i, j)
			var c := "."
			var b: Game.Bld = g.occ.get(t, null)
			if plan.has(t):
				c = "+"
			elif g.road_at(t) != null:
				c = "o"
			elif b != null:
				c = ":" if b.id in ["sawah", "ladang", "kebun", "kandang"] else ("," if D.is_decor(b.id) else b.id.substr(0, 1).to_upper())
			elif g.terrain.bridge.has(t) or g.terrain.ferry.get(t, 0) == 1:
				c = "="
			elif g.terrain.tile(i, j) == Terrain.WATER:
				c = "~"
			elif not g.road_ok(i, j):
				c = "^"
			elif doors.has(t):
				c = "*"
			line += c
		out += line + "\n"
	return out

## What a lane network looks like, in numbers: its tiles, corners, dead ends that are no doorstep, tiles that lie
## beside another lane on two sides (a lane two wide), and doors that are by no road.
static func figures(g: Game, tiles: Array) -> Dictionary:
	var net := {}
	for t: Vector2i in tiles:
		net[t] = true
	for b in g.blds:
		if b.id == "jalan":
			net[Vector2i(b.i, b.j)] = true
	var doors := {}
	var lone := 0
	var names := PackedStringArray()
	var n_doors := 0
	for b in g.blds:
		if b.id == "istana" or b.id == "jalan" or not Works.takes(b.id) or D.B[b.id]["cat"] == "decor":
			continue
		n_doors += 1
		var d := Planner._tile(g.door(b))
		doors[d] = true
		var by := false
		for t in Planner._round(Rect2i(b.i, b.j, b.w(), b.d())):
			by = by or net.has(t)
		if not by:
			lone += 1
			names.append("%s@%d,%d" % [b.id, b.i, b.j])
	var corners := 0
	var ends := 0
	var fat := 0
	for t: Vector2i in tiles:
		var e := net.has(t + Vector2i(1, 0))
		var w := net.has(t + Vector2i(-1, 0))
		var s := net.has(t + Vector2i(0, 1))
		var n := net.has(t + Vector2i(0, -1))
		var nb := int(e) + int(w) + int(s) + int(n)
		if nb == 2 and not ((e and w) or (n and s)):
			corners += 1
		if nb <= 1 and not doors.has(t):
			ends += 1
		for q: Vector2i in [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
			if net.has(t + q) and net.has(t + Vector2i(q.x, 0)) and net.has(t + Vector2i(0, q.y)):
				fat += 1
				break
	return {"tiles": tiles.size(), "corners": corners, "ends": ends, "fat": fat, "lone": lone, "doors": n_doors, "who": ",".join(names)}

## --repave=chart / chart:up: what the planner would lay, as letters and in numbers, beside its three older plans.
static func show(m: Node, how: String) -> void:
	var g: Game = m.game
	var ist := g.find("istana")
	ist.lvl = maxi(ist.lvl, Planner.UNLOCK)
	if how.ends_with(":up"):
		g.repave.take_up()
	var t0 := Time.get_ticks_msec()
	var p := g.repave.plan()
	var took := Time.get_ticks_msec() - t0
	print(chart(g, p["tiles"]))
	print("REPAVE village: %s in %d ms; linked %d of %d (%d cut), all %d%s" % [figures(g, p["tiles"]), took, p["linked"], p["doors"], p["cut"], p["all"], ", cut short" if p["short"] else ""])
	for pl: Dictionary in Planner.plans(g):
		print("REPAVE %s: %s; linked %d of %d" % [pl["id"], figures(g, pl["tiles"]), pl["linked"], pl["doors"]])

# ---------- for pictures ----------

static func _wait(m: Node, n: int) -> void:
	for k in n:
		await m.get_tree().process_frame

## The wave runs out (it runs on the player's clock).
static func _settle(m: Node) -> int:
	var rp: Repave = m.game.repave
	var n := 0
	while (not rp.lifting.is_empty() or not rp.veiled.is_empty()) and n < 900:
		n += 1
		await m.get_tree().process_frame
	return n

## Paths of all three levels, as a town that has been looked after has them: every fifth of stone, every third of gravel.
static func _levels(g: Game) -> void:
	var k := 0
	for b in g.blds:
		if b.id != "jalan":
			continue
		b.lvl = 3 if k % 5 == 0 else (2 if k % 3 == 0 else 1)
		k += 1
	g.recompute()

## A free plot for this building at least `far` tiles from where it stands; `on_bed`: one that lies on a lane taken up.
static func _plot(g: Game, b: Game.Bld, far: int, on_bed: bool, taken: Array) -> Vector2i:
	var best := Vector2i(-1, -1)
	var bd := 1 << 30
	for j in range(1, Terrain.N - b.d() - 1):
		for i in range(1, Terrain.N - b.w() - 1):
			var d := maxi(absi(i - b.i), absi(j - b.j))
			if d < far or d >= bd or g.can_place(b.id, i, j, b, b.turn) != "":
				continue
			var beds := 0
			var clash := false
			for dj in b.d():
				for di in b.w():
					beds += 1 if g.repave.beds.has(Vector2i(i + di, j + dj)) else 0
			for r: Rect2i in taken:
				clash = clash or r.grow(1).intersects(Rect2i(i, j, b.w(), b.d()))
			if clash or (beds > 0) != on_bed:
				continue
			bd = d
			best = Vector2i(i, j)
	return best

## Three houses and where each could go: the first onto a lane that was taken up, the others a little way off.
static func three(g: Game) -> Array:
	var out: Array = []
	var taken: Array = []
	for b in g.blds:
		if b.id != "rumah" or out.size() >= 3:
			continue
		var to := _plot(g, b, 3, out.is_empty(), taken)
		if to.x < 0:
			continue
		taken.append(Rect2i(to.x, to.y, b.w(), b.d()))
		out.append([b, to])
	return out

## --repave=<stage>[:moved]: for a picture. sheet: the planner's sheet; ask: the sheet that asks; lift: the roads
## begin to go (film it with --frames); up: they are up; upsheet: ...and the planner's sheet is open; lanes: the plan on the land, no sheet; plan: the plan and
## its sheet; after: laid. ":moved": three houses are moved while the roads are up.
static func pose(m: Node, what: String) -> void:
	var g: Game = m.game
	var ui: UI = m.ui
	var rp := g.repave
	var stage := what.get_slice(":", 0)
	var ist := g.find("istana")
	if ist.lvl < Planner.UNLOCK:
		ist.lvl = Planner.UNLOCK
		g._make_node(ist)
	_levels(g)
	await _wait(m, 2)
	if stage == "sheet":
		ui.open_planner()
		return
	if stage == "ask":
		ui.pui.ask()
		return
	print("REPAVE taken up: %d" % rp.take_up())
	if stage == "lift":
		return
	await _settle(m)
	if what.contains("moved"):
		for e: Array in three(g):
			print("REPAVE moved %s from %d,%d to %s: %s" % [e[0].id, e[0].i, e[0].j, e[1], g.move(e[0], e[1].x, e[1].y)])
	if stage == "upsheet":
		ui.open_planner()
	elif stage == "lanes":
		var p := rp.plan()
		ui._plan_preview(p["tiles"])
		print("REPAVE plan: %s" % [figures(g, p["tiles"])])
	elif stage == "plan":
		ui.pui.show_plan()
	elif stage == "after":
		var p := rp.plan()
		print("REPAVE plan: %s; laying '%s'" % [figures(g, p["tiles"]), rp.lay_plan(p)])
		var n := 0
		while not g.plan_q.is_empty() and n < 2000:
			n += 1
			g._tick_plan(0.1)
		print("REPAVE laid, %d left in the stock" % rp.kept())
	await _wait(m, 30)   # (the ground is painted a quarter of a second later)
	var rig: CamRig = m.rig
	var n := 0
	while (rig._has_goal or rig._zoom_goal > 0.0) and n < 5000:   # the view gets to where it is going
		n += 1
		await m.get_tree().process_frame

## For the check of every panel: the planner's sheet as it is while paving is kept, the stock by level and a plan on
## show. (Only the stock is set, and it is taken away again before this returns, as is the plan: no building
## of the town is touched, nothing is drawn on the land, the sheet stays as it was built. With every button it has, the sheet is measured by --check=repave.)
static func panel(m: Node) -> void:
	var rp: Repave = m.game.repave
	rp.stock = [0, 75, 37, 28]
	m.ui.pui.shown = rp.plan()
	m.ui.open_planner(true)
	rp.clear()
	m.ui.pui.shown = {}

# ---------- the check ----------

## Presses the button with this word on it (or, if there is none, the one whose words begin with it). False: there is none to press.
static func _press(on: Node, word: String) -> bool:
	for exact: bool in [true, false]:
		for b: Button in on.find_children("*", "Button", true, false):
			if b.is_visible_in_tree() and not b.is_queued_for_deletion() and (b.text == word if exact else b.text.begins_with(word)):
				if not b.disabled:
					b.pressed.emit()
				return not b.disabled
	return false

static func _said(on: Node) -> String:
	var t := ""
	for l: Label in on.find_children("*", "Label", true, false):
		if not l.is_queued_for_deletion():
			t += l.text + "\n"
	for b: Button in on.find_children("*", "Button", true, false):
		if not b.is_queued_for_deletion():
			t += b.text + "\n"
	return t

static func _roads(g: Game) -> Dictionary:
	var out := {}
	for b in g.blds:
		if b.id == "jalan":
			out[Vector2i(b.i, b.j)] = [b.lvl, b.variant]
	return out

static func _by_level(g: Game) -> Array[int]:
	var n: Array[int] = [0, 0, 0, 0]
	for b in g.blds:
		if b.id == "jalan":
			n[b.lvl] += 1
	return n

static func _same_res(g: Game, was: Dictionary) -> String:
	var diff := PackedStringArray()
	for r: String in was:
		if absf(float(g.res[r]) - float(was[r])) > 0.001:
			diff.append("%s %+.1f" % [r, float(g.res[r]) - float(was[r])])
	return ", ".join(diff)

## One day of the kampung, dawn to dawn, quickly. The stores stand at a quarter all day, so that they ask for everything
## that is made and nothing is short: what comes home is then what the walking allows. Returns {"brought": uid -> goods brought home that day, "still": the longest
## anybody stood on one spot with somewhere to go (s), "solid": people standing inside a wall at the end, "hungry": was it ever}.
static func _day(m: Node) -> Dictionary:
	var g: Game = m.game
	var day0 := g.day
	var most := {}
	var last := {}
	var still := {}
	var worst := [0.0, ""]
	var hungry := [false]
	var hints := {}
	var t := 0.0
	var pace := Engine.time_scale
	Engine.time_scale = 12.0
	while t < DaySky.DAY_LEN * 1.6:
		var dt: float = await Review._frame(m)
		t += dt
		g.sky.raining = false
		g.sky.next_rain = 99999.0
		for r: String in g.res:
			if r != "emas":
				g.res[r] = g.cap * 0.25
		hungry[0] = hungry[0] or g.hungry
		for b in g.blds:
			var key := "%s@%d,%d" % [b.id, b.i, b.j]
			if b.del_day > float(most.get(key, 0.0)):
				most[key] = b.del_day
			if b.hint == "no_road":
				hints[key] = true
		for u: Agents.Unit in g.agents.folk:
			var moving := u.path.size() > u.pi and u.state != "idle"
			if moving and last.has(u) and (last[u] as Vector2).distance_to(u.pos) < 0.0005:
				still[u] = float(still.get(u, 0.0)) + dt
				if float(still[u]) > float(worst[0]):
					worst = [float(still[u]), "%s %s at %s" % [u.kind, u.state, u.pos]]
			else:
				still[u] = 0.0
			last[u] = u.pos
		if g.day > day0 and g.sky.t >= 0.3 and g.sky.t < 0.5:
			break
	Engine.time_scale = pace
	# The picture that has begun is still played at the day's own pace, a fifth of a second of the game, whatever the pace
	# is set to now: a load that is set down in it belongs to this day, and not to what is counted after it.
	await m.get_tree().process_frame
	var solid := 0
	for u: Agents.Unit in g.agents.folk:
		if g.grid.is_point_solid(Vector2i(int(floor(u.pos.x)), int(floor(u.pos.y)))) and u.state in ["walk", "to_work", "idle"]:
			solid += 1
	var total := 0.0
	for k: String in most:
		total += float(most[k])
	return {"brought": most, "total": total, "still": worst, "solid": solid, "hungry": hungry[0], "no_road": hints.size(), "days": g.day - day0}

## A land made up for this: the Palace's side with four houses, a river without a bridge, a bank with six houses beyond it
## (the doorstep of the last is shut in), and one house alone on an islet. What the planner makes of it, with all the
## room it wants and with little.
static func _two_banks() -> void:
	var l := Planner.Land.new()
	l.at.resize(l.n * l.n)
	l.soft.resize(l.n * l.n)
	var fill := func(r: Rect2i, v: int) -> void:
		for j in range(r.position.y, r.end.y):
			for i in range(r.position.x, r.end.x):
				l.at[j * l.n + i] = v
	fill.call(Rect2i(2, 2, 40, 28), 1)
	fill.call(Rect2i(20, 2, 2, 28), 0)      # the river
	fill.call(Rect2i(50, 50, 6, 6), 1)      # the islet
	fill.call(Rect2i(8, 10, 4, 4), 0)
	l.palace = Vector2i(10, 14)
	var at: Array[Vector2i] = [Vector2i(4, 5), Vector2i(15, 5), Vector2i(4, 20), Vector2i(15, 20),
		Vector2i(24, 6), Vector2i(31, 6), Vector2i(24, 16), Vector2i(33, 16), Vector2i(28, 24), Vector2i(36, 24), Vector2i(52, 51)]
	for p in at:
		fill.call(Rect2i(p.x, p.y, 2, 2), 0)
		l.doors.append(p + Vector2i(0, 2))
		l.plots.append(Rect2i(p.x, p.y, 2, 2))
	for t: Vector2i in [Vector2i(35, 26), Vector2i(37, 26), Vector2i(36, 27)]:
		fill.call(Rect2i(t.x, t.y, 1, 1), 0)
	var p := Planner.lanes_for(l, 9999)
	var net := {}
	for t: Vector2i in p["tiles"]:
		net[t] = true
	var by := 0
	for k in 10:
		by += 1 if Planner._by(l, net, k) else 0
	var wet := 0
	for t: Vector2i in net:
		wet += 0 if l.open(t) else 1
	_ok(by == 10 and wet == 0 and not Planner._by(l, net, 10) and int(p["linked"]) == 4 and int(p["cut"]) == 7 and int(p["apart"]) == 6 and not p["short"],
		"a bank beyond the river gets lanes of its own: %d of 10 houses by a lane (one with its doorstep shut in), %d linked to the Palace, %d on their own bank's lanes, none for the house alone; %d paths" % [by, p["linked"], p["apart"], net.size()])
	@warning_ignore("integer_division")
	for room: int in [net.size() - 1, net.size() / 2, net.size() / 4]:
		var few := Planner.lanes_for(l, room)
		var here := {}
		var there := {}
		var twice := {}
		for t: Vector2i in few["tiles"]:
			(here if t.x < 20 else there)[t] = true
			twice[t] = true
		var whole := true
		for side: Dictionary in [here, there]:
			var one := {}
			if not side.is_empty():
				Planner._join(l, side, one, [side.keys()[0]])
			whole = whole and one.size() == side.size() and not side.is_empty()
		_ok(whole and few["short"] and twice.size() == (few["tiles"] as Array).size() and twice.size() == room and here.has(l.palace),
			"with room for only %d paths both banks get some, each in one piece: %d by the Palace, %d beyond the river" % [room, here.size(), there.size()])

## Every building joined to the Palace by paths (and bridges): how many are not, and which. (By its doorstep; only where
## no path can come to the doorstep does a lane along another wall count.)
static func _unjoined(g: Game) -> PackedStringArray:
	var l := Planner.survey(g)
	var net := {}
	Planner._join(l, {}, net, [l.palace])
	var dist := PackedInt32Array()
	var from := PackedInt32Array()
	Planner._spread(l, {}, dist, from)
	var out := PackedStringArray()
	for k in l.doors.size():
		var d := l.doors[k]
		var shut := not l.ok(d) or dist[d.y * l.n + d.x] < 0
		if not (Planner._at_door(l, net, k) or (shut and Planner._by(l, net, k))):
			out.append("%s" % [l.plots[k].position])
	return out

static func check(m: Node) -> void:
	var g: Game = m.game
	var ui: UI = m.ui
	var rp := g.repave
	var ist := g.find("istana")
	_bad = 0
	g.peace = true
	g.sky.raining = false
	g.sky.next_rain = 99999.0
	var sounds := [0]
	g.sound.connect(func(n: String, _at: Vector3) -> void:
		if n == "broom" or n == "ore_drop":
			sounds[0] += 1)
	print("REPAVE the town: palace level %d, %d buildings, %d paths of %d allowed, one path costs %s" % [ist.lvl, g.blds.size(), g.count("jalan"), D.limit("jalan", ist.lvl), D.cost("jalan", 0)])
	_ok(g.planner_ok() and not rp.up(), "the planner is open and nothing is kept at the start")

	_two_banks()

	# ---- a town that has been looked after: three levels of path, a gate over one, a lane through a clearing ----
	_levels(g)
	var gate_at := Vector2i(-1, -1)
	for b in g.blds:
		if b.id == "jalan" and g.can_place("gate", b.i, b.j) == "":
			gate_at = Vector2i(b.i, b.j)
			break
	var gate := g.place("gate", gate_at.x, gate_at.y, true) if gate_at.x >= 0 else null
	var gate_road := g.road_at(gate_at)
	_ok(gate != null and gate_road != null and g.under.get(gate_at) == gate_road, "a gate stands over the path at %s" % [gate_at])
	var glades: Array[Vector2i] = []
	for j in range(2, Terrain.N - 2):
		for i in range(2, Terrain.N - 2):
			if glades.size() < 2 and g.terrain.is_tree(i, j) and g.terrain.has_trunk(i, j) and (glades.is_empty() or absi(glades[0].x - i) + absi(glades[0].y - j) > 3):
				for d: Vector2i in Planner.DIRS:
					if g.road_ok(i + d.x, j + d.y) and not g.occ.has(Vector2i(i, j) + d):
						g._fell(i, j)
						g.cleared[Vector2i(i, j)] = 40.0
						glades.append(Vector2i(i, j))
						break
	_ok(glades.size() == 2 and g.can_place("jalan", glades[0].x, glades[0].y) == "", "two clearings are felled at the forest's edge: %s" % [glades])
	if glades.size() == 2:
		g.place("jalan", glades[0].x, glades[0].y, true)
	g.recompute()
	Engine.time_scale = 0.0   # the game stands still but for the two days below: what changes in the stores is then this alone
	await _wait(m, 3)
	var before := _roads(g)
	var n0 := rp.count_loose()
	var all0 := n0[1] + n0[2] + n0[3]
	var res0: Dictionary = g.res.duplicate()
	var seri0 := g.seri
	var bridges0 := g.terrain.bridge.size()
	_ok(not g.save_text().contains("\"repave\""), "a save says nothing of this while nothing is kept")
	print("REPAVE before: %d paths (level 1 %d, level 2 %d, level 3 %d), %d under a gate; seri %d; %d bridge tiles" % [before.size(), n0[1], n0[2], n0[3], before.size() - all0, seri0, bridges0])

	# ---- a day with the roads down, to compare with ----
	var with_roads: Dictionary = await _day(m)
	print("REPAVE a day with the roads down: %d makers brought %.0f home; longest anybody stood still on the way %.1f s (%s)" % [(with_roads["brought"] as Dictionary).size(), with_roads["total"], with_roads["still"][0], with_roads["still"][1]])
	res0 = g.res.duplicate()

	# ---- taken up, as a player does it: the planner's sheet, the big button, the sheet that asks ----
	ui.open_planner()
	await _wait(m, 3)
	var said := _said(ui.sheet_body)
	_ok(said.contains(Repave.T.t("rp_title")) and said.contains(Repave.T.t("rp_take")) and said.contains(Repave.T.t("rp_repave")) and said.contains(Repave.T.t("rp_move")), "the planner's sheet has the part \"%s\" with its buttons" % Repave.T.t("rp_title"))
	_ok(not said.contains(Repave.T.t("rp_back")) and not said.contains(Repave.T.t("rp_return")), "...and offers neither putting back nor returning while nothing is kept")
	_ok(_press(ui.sheet_body, Repave.T.t("rp_take")), "\"%s\" can be pressed" % Repave.T.t("rp_take"))
	await _wait(m, 3)
	said = _said(ui.sheet_body)
	_ok(ui.sheet_kind == "repave_ask" and said.contains(Repave.T.t("rp_ask", [all0])) and said.contains("×%d" % n0[3]) and said.contains(Repave.T.t("rp_ask_gate", [1])) and said.contains(Repave.T.t("rp_ask_life")),
		"it asks first: %d paths, what of each level, that the one under the gate stays, and that life goes on" % all0)
	_ok(g.count("jalan") == before.size(), "nothing is taken up before the answer")
	_ok(_press(ui.sheet_body, Repave.T.t("rp_do")), "\"%s\" can be pressed" % Repave.T.t("rp_do"))
	_ok(rp.kept() == all0 and rp.stock[1] == n0[1] and rp.stock[2] == n0[2] and rp.stock[3] == n0[3], "the stock holds every tile at its level: %d + %d + %d = %d" % [rp.stock[1], rp.stock[2], rp.stock[3], rp.kept()])
	_ok(g.count("jalan") == before.size() - all0 and rp.loose().is_empty(), "%d paths are left on the land: the one under the gate" % g.count("jalan"))
	_ok(_same_res(g, res0) == "", "nothing was paid and nothing given: the stores are as they were %s" % _same_res(g, res0))
	_ok(g.seri == seri0, "the kampung's seri is what it was (%d): the paving is its own still" % g.seri)
	_ok(g.under.get(gate_at) == gate_road and g.road_at(gate_at) == gate_road and g.occ.get(gate_at) == gate and gate_road.lvl == int(before[gate_at][0]), "the gate stands as it stood, on its path")
	var sound_bridges := g.terrain.bridge.size() == bridges0
	for t: Vector2i in g.terrain.bridge:
		sound_bridges = sound_bridges and not g.grid.is_point_solid(t)
	_ok(sound_bridges, "the %d bridge tiles are the land's own: all there, all to be walked" % bridges0)
	# the wave: nothing vanishes in the frame it is taken up; then tile after tile, the Palace's side first
	var home := g.door(ist)
	var gone_at: Array = []   # [frame, distance from the Palace]
	var left := rp.lifting.duplicate()
	_ok(left.size() == all0, "in that frame every lane is still to be seen (%d)" % left.size())
	var frames := 0
	var steps := 0
	while not rp.lifting.is_empty() and frames < 600:
		frames += 1
		await _wait(m, 1)
		var any := false
		for t: Vector2i in left.keys():
			if not rp.lifting.has(t):
				left.erase(t)
				gone_at.append([frames, Vector2(t.x + 0.5, t.y + 0.5).distance_to(home)])
				any = true
		steps += 1 if any else 0
	var near := 0.0
	var far := 0.0
	var q := maxi(1, gone_at.size() / 4)
	for k in q:
		near += float(gone_at[k][1]) / q
		far += float(gone_at[gone_at.size() - 1 - k][1]) / q
	_ok(frames >= 45 and frames <= 150 and steps >= 20 and near < far * 0.6, "they lift in a wave: %d frames, in %d steps, the first quarter %.1f tiles from the Palace, the last %.1f" % [frames, steps, near, far])
	_ok(sounds[0] >= 3, "with a soft sweeping (%d sounds)" % sounds[0])
	await _wait(m, 20)
	var lv_now: PackedByteArray = g.terrain.look._levels
	var painted := 0
	for k in lv_now.size():
		painted += 1 if lv_now[k] > 0 else 0
	_ok(painted == g.count("jalan"), "the ground shows %d path tiles afterwards" % painted)
	var pile_at := rp.pile_tile()
	_ok(rp._pile != null and is_instance_valid(rp._pile) and pile_at.x >= 0 and not g.occ.has(pile_at) and not rp.beds.has(pile_at) and Rect2i(ist.i, ist.j, ist.w(), ist.d()).grow(2).has_point(pile_at) and pile_at != Vector2i(home.floor()),
		"a pile of paving lies by the Palace at %s, on free ground" % [pile_at])
	var told := 0
	for b in g.blds:
		told += 1 if g.work_hint(b) == "no_road" or str(g.status_row(b).get("tip", "")) == "no_road" else 0
	_ok(told == 0, "no building is told that it has no road")
	await _wait(m, 3)
	_ok(ui.pui.chip.visible and _said(ui.pui.chip).contains(Repave.T.t("rp_chip", [all0])) and Rect2(Vector2.ZERO, ui._vp).encloses(ui.pui.chip.get_global_rect()), "the chip is on screen: \"%s\"" % _said(ui.pui.chip).replace("\n", " · "))
	_ok(rp.can_put_back(), "it can all be put back")

	# ---- saved and read again in the middle ----
	Loading.args = {"moments": ""}
	Game.SAVE_OFF = false
	SaveFile.slot = ""
	var text := g.save_game()
	var saved: Variant = JSON.parse_string(text)
	_ok(typeof(saved) == TYPE_DICTIONARY and (saved as Dictionary).has("repave"), "the save holds the stock")
	g._unload()
	await _wait(m, 1)
	_ok(not rp.up() and rp.beds.is_empty(), "a land that is cleared keeps nothing")
	var read := g.load_game()
	Game.SAVE_OFF = true
	await _wait(m, 5)
	ist = g.find("istana")
	_ok(read and rp.stock[1] == n0[1] and rp.stock[2] == n0[2] and rp.stock[3] == n0[3] and rp.beds.size() == all0 and rp.whole, "read again: the stock %d + %d + %d, the %d places, and that it can be put back" % [rp.stock[1], rp.stock[2], rp.stock[3], rp.beds.size()])
	_ok(g.count("jalan") == before.size() - all0 and g.under.size() == 1, "...and the land without its paths, the gate over its own")
	ui._refresh()
	_ok(ui.pui.chip.visible and _said(ui.pui.chip).contains(Repave.T.t("rp_chip", [all0])), "...and the chip")
	_ok(rp._pile != null and is_instance_valid(rp._pile), "...and the pile by the Palace")
	res0 = g.res.duplicate()

	# ---- put back: exactly as it lay ----
	ui.open_planner()
	await _wait(m, 3)
	_ok(_press(ui.sheet_body, Repave.T.t("rp_back")), "\"%s\" can be pressed" % Repave.T.t("rp_back"))
	_ok(rp.veiled.size() == all0, "they come back in a wave too (%d still to be seen)" % rp.veiled.size())
	await _settle(m)
	await _wait(m, 20)
	var now := _roads(g)
	var wrong := 0
	for t: Vector2i in before:
		wrong += 0 if now.has(t) and now[t] == before[t] else 1
	_ok(now.size() == before.size() and wrong == 0, "every one of the %d paths lies where it lay, at its level and with its look (%d differ)" % [now.size(), wrong])
	_ok(not rp.up() and rp.beds.is_empty() and _same_res(g, res0) == "" and g.seri == seri0, "nothing is kept any more, the stores and the seri are as they were %s" % _same_res(g, res0))
	_ok(not ui.pui.chip.visible and (rp._pile == null or not is_instance_valid(rp._pile) or rp._pile.is_queued_for_deletion()), "the chip and the pile are gone")
	_ok(not g.save_text().contains("\"repave\""), "...and the save says nothing of it again")

	# ---- up again, and a day goes by ----
	ui.open_planner()
	await _wait(m, 3)
	_press(ui.sheet_body, Repave.T.t("rp_take"))
	await _wait(m, 3)
	_press(ui.sheet_body, Repave.T.t("rp_do"))
	await _settle(m)
	_ok(rp.kept() == all0 and g.count("jalan") == 1, "taken up again: %d kept" % rp.kept())
	var pop0 := g.pop
	var up_day: Dictionary = await _day(m)
	var lost := PackedStringArray()
	for k: String in with_roads["brought"]:
		if not (up_day["brought"] as Dictionary).has(k):
			lost.append(k)
	print("REPAVE a day with the roads up: %d makers brought %.0f home (with roads: %d, %.0f); longest anybody stood still on the way %.1f s (%s)" % [(up_day["brought"] as Dictionary).size(), up_day["total"],
		(with_roads["brought"] as Dictionary).size(), with_roads["total"], up_day["still"][0], up_day["still"][1]])
	_ok(int(up_day["days"]) == 1, "a day has gone by with the roads up")
	_ok(lost.is_empty(), "every maker that brought goods home with roads does so without: none stopped %s" % [lost])
	_ok(float(up_day["total"]) >= float(with_roads["total"]) * 0.5, "the kampung brought home %.0f that day, with roads %.0f: slower, not stopped" % [up_day["total"], with_roads["total"]])
	_ok(float(up_day["still"][0]) < maxf(30.0, float(with_roads["still"][0]) * 1.5) and int(up_day["solid"]) == 0, "nobody is stuck: the longest wait on the way %.1f s (with roads %.1f s), %d inside a wall" % [up_day["still"][0], with_roads["still"][0], up_day["solid"]])
	_ok(not up_day["hungry"] and g.pop >= pop0 and int(up_day["no_road"]) == 0, "nobody went hungry or left (%d people), and no site asked for a road" % g.pop)
	_ok(g.terrain.is_cleared(glades[0].x, glades[0].y) and not g.terrain.is_cleared(glades[1].x, glades[1].y), "the forest did not come back over the lane that was taken up, though it did beside it")
	_ok(g.seri >= seri0 - 3, "the seri is %d (was %d)" % [g.seri, seri0])

	# ---- three buildings moved, with the game's own tool ----
	g.res["tarah"] = 0.0   # (no beams for now: what is paid is paid in wood)
	res0 = g.res.duplicate()
	ui.open_planner()
	await _wait(m, 3)
	_ok(_press(ui.sheet_body, Repave.T.t("rp_move")), "\"%s\" can be pressed" % Repave.T.t("rp_move"))
	await _wait(m, 3)
	_ok(ui.pui.moving and ui.pui.band.visible and not ui.sheet.visible and not ui.pui.chip.visible, "the sheet closes and a line says: \"%s\"" % _said(ui.pui.band).get_slice("\n", 0))
	var moves := three(g)
	var moved := 0
	var by_tap := 0
	for e: Array in moves:
		var b: Game.Bld = e[0]
		var to: Vector2i = e[1]
		m.rig.target = b.center()
		m.rig._has_goal = false
		await _wait(m, 2)
		m._on_tap(m.rig.screen_of(Vector3(b.i + b.w() * 0.5, 0, b.j + b.d() * 0.5)))
		if ui.placing.is_empty() or ui.placing["move"] != b:   # (somebody stood in the way of the finger)
			ui.cancel_place()
			m.walk.close()
			ui.pui.pick(b)
		else:
			by_tap += 1
		await _wait(m, 2)
		if ui.placing.is_empty() or ui.placing["move"] != b:
			continue
		ui.placing["i"] = to.x
		ui.placing["j"] = to.y
		ui._update_ghost()
		ui.confirm_place()
		await _wait(m, 2)
		moved += 1 if b.i == to.x and b.j == to.y and ui.placing.is_empty() else 0
		if moved == 1:
			_ok(not rp.can_put_back(), "the first stands on a lane that was taken up: it can no longer all be put back")
	_ok(moves.size() == 3 and moved == 3 and by_tap >= 1, "three houses are moved, each picked up by a tap (%d by the finger itself) and set down with the move tool" % by_tap)
	_ok(ui.pui.moving and ui.pui.band.visible, "the line stays until Done")
	_ok(_press(ui.pui.band, Repave.T.t("rp_move_done")) and not ui.pui.moving, "Done ends it")
	await _wait(m, 3)
	_ok(ui.pui.chip.visible and _same_res(g, {"kayu": res0["kayu"], "emas": res0["emas"]}) == "", "the chip is back; moving cost neither wood nor gold")
	ui.open_planner()
	await _wait(m, 3)
	_ok(not _said(ui.sheet_body).contains(Repave.T.t("rp_back")) and _said(ui.sheet_body).contains(Repave.T.t("rp_return")), "the sheet no longer offers to put them back, but to return the rest")

	# ---- paved anew ----
	var room := D.limit("jalan", g.istana_lvl()) - g.count("jalan")
	var t0 := Time.get_ticks_msec()
	_ok(_press(ui.sheet_body, Repave.T.t("rp_repave")), "\"%s\" can be pressed" % Repave.T.t("rp_repave"))
	var took := Time.get_ticks_msec() - t0
	await _wait(m, 3)
	var p: Dictionary = ui.pui.shown
	var tiles: Array = p.get("tiles", [])
	var fig := figures(g, tiles)
	print("REPAVE the plan: %d paths (%d from the stock, %d new) for %s; %s" % [tiles.size(), p.get("free", 0), tiles.size() - int(p.get("free", 0)), p.get("cost", {}), fig])
	print("TIMING the planner thought for %d ms (%d steps of its search)" % [took, p.get("work", 0)])
	print(chart(g, tiles))
	_ok(not tiles.is_empty() and ui.plan_node != null and ui.plan_node.multimesh.instance_count == tiles.size(), "the plan is drawn on the land, %d tiles" % tiles.size())
	var unlay := 0
	var seen := {}
	for t: Vector2i in tiles:
		unlay += 1 if g.can_place("jalan", t.x, t.y) != "" or seen.has(t) or g.occ.has(t) else 0
		seen[t] = true
	_ok(unlay == 0, "every tile of it is free ground: none on a field, a fence or a building, none twice")
	_ok(tiles.size() <= room and not p["short"], "it keeps within what this Palace allows (%d of %d free)" % [tiles.size(), room])
	var one: Dictionary = D.cost("jalan", 0)
	var fair := int(p["free"]) == mini(all0, tiles.size())
	for r: String in one:
		fair = fair and int(p["cost"][r]) == int(one[r]) * (tiles.size() - int(p["free"]))
	_ok(fair and tiles.size() > all0, "the stock first, for nothing; only the %d beyond it are paid for: %s" % [tiles.size() - int(p["free"]), p["cost"]])
	var lv: Dictionary = p["lvl"]
	var busy: Dictionary = p["busy"]
	var by := [0, 0, 0, 0]
	var least := [999999, 999999, 999999, 999999]
	var most := [0, 0, 0, 0]
	for t: Vector2i in tiles:
		by[int(lv[t])] += 1
		least[int(lv[t])] = mini(least[int(lv[t])], int(busy[t]))
		most[int(lv[t])] = maxi(most[int(lv[t])], int(busy[t]))
	_ok(by[3] == n0[3] and by[2] == n0[2] and by[1] == n0[1] and by[0] == tiles.size() - all0 and least[3] >= most[2] and least[2] >= most[1] and least[1] >= most[0],
		"the best paving where most pass: stone on tiles with %d..%d ways over them, gravel %d..%d, the kept earth %d..%d, new paths %d..%d" % [least[3], most[3], least[2], most[2], least[1], most[1], least[0], most[0]])
	_ok(int(fig["fat"]) == 0 and int(fig["ends"]) <= 2 and int(fig["corners"]) * 6 <= tiles.size(), "they are lanes: none two wide, %d ends that lead nowhere, %d corners in %d tiles" % [fig["ends"], fig["corners"], tiles.size()])
	_ok(int(p["work"]) > 0 and int(p["work"]) < 400000, "the planner does not think long: %d steps of its search (a clock would differ from machine to machine)" % int(p["work"]))
	_ok(_said(ui.sheet_body).contains(Repave.T.t("rp_sum", [tiles.size(), int(p["free"]), tiles.size() - int(p["free"])])), "the sheet says so: \"%s\"" % Repave.T.t("rp_sum", [tiles.size(), int(p["free"]), tiles.size() - int(p["free"])]))
	# too poor for the rest: it is not begun
	g.res["kayu"] = 1.0
	ui.open_planner(true)
	await _wait(m, 3)
	_ok(not _press(ui.sheet_body, Repave.T.t("rp_lay")) and g.plan_q.is_empty(), "without the wood for the new ones it cannot be begun")
	g.res["kayu"] = 5000.0
	res0 = g.res.duplicate()
	ui.open_planner(true)
	await _wait(m, 3)
	_ok(_press(ui.sheet_body, Repave.T.t("rp_lay")) and g.plan_q.size() == tiles.size(), "\"%s\": the laying begins" % Repave.T.t("rp_lay"))
	_ok(_same_res(g, res0) == "", "nothing is paid for choosing")
	var odd_pay := 0   # steps at which wood went although the tile came from the stock, or did not although it was new
	var laid_frames := 0
	while not g.plan_q.is_empty() and laid_frames < 4000:
		laid_frames += 1
		var next: Vector2i = g.plan_q[0]
		var wood: float = g.res["kayu"]
		g._tick_plan(0.0501)   # (the planner's own step, one tile's worth of time a frame)
		odd_pay += 0 if is_equal_approx(wood - float(g.res["kayu"]), float(one["kayu"]) if int(lv[next]) == 0 else 0.0) else 1
		await _wait(m, 1)
	await _wait(m, 30)
	var paid := float(res0["kayu"]) - float(g.res["kayu"])
	_ok(g.count("jalan") == 1 + tiles.size() and laid_frames >= tiles.size(), "laid tile by tile: %d paths in %d steps" % [g.count("jalan") - 1, laid_frames])
	_ok(odd_pay == 0 and is_equal_approx(paid, float(p["cost"]["kayu"])) and _same_res(g, {"emas": res0["emas"], "padi": res0["padi"]}) == "", "the %d out of the stock cost nothing; the stores paid %d wood for the other %d, and nothing else" % [all0, int(paid), tiles.size() - all0])
	var lvl_now := _by_level(g)
	lvl_now[int(before[gate_at][0])] -= 1
	_ok(not rp.up() and lvl_now[3] == n0[3] and lvl_now[2] == n0[2] and lvl_now[1] == tiles.size() - n0[3] - n0[2], "the stock is used up, at its levels: on the land now %d of stone, %d of gravel, %d of earth" % [lvl_now[3], lvl_now[2], lvl_now[1]])
	var worst_lv := 0
	for t: Vector2i in tiles:
		var b := g.road_at(t)
		worst_lv += 0 if b != null and b.lvl == maxi(1, int(lv[t])) else 1
	_ok(worst_lv == 0, "each tile has the level the plan gave it")
	var out := _unjoined(g)
	_ok(out.size() <= int(p["cut"]), "every building is joined to the Palace (%d are not: %s; %d lie beyond water)" % [out.size(), out, p["cut"]])
	_ok(g.count("jalan") <= D.limit("jalan", g.istana_lvl()), "%d paths of %d allowed" % [g.count("jalan"), D.limit("jalan", g.istana_lvl())])
	await _wait(m, 3)
	_ok(not ui.pui.chip.visible and rp.beds.is_empty(), "the chip is gone: the roads are relaid")
	var again := rp.plan()
	_ok((again["tiles"] as Array).size() <= 2, "asked again, the planner has nothing more to add (%d)" % (again["tiles"] as Array).size())

	# ---- with hewn beams in the stores (Ways): what a path costs is paid in beams while there are more than are kept back ----
	rp.take_up()
	await _settle(m)
	g.res["kayu"] = 1000.0
	g.res["tarah"] = 23.0   # three to spare
	res0 = g.res.duplicate()
	var beam_moves := 0
	for k in 2:
		beam_moves += rp.put_back()
		beam_moves += rp.take_up()
	await _settle(m)
	_ok(beam_moves == 4 * rp.kept() and _same_res(g, res0) == "", "put back and taken up twice over with beams in the stores: not a beam, not a log more or less %s" % _same_res(g, res0))
	rp.stock[1] -= 5   # (as if five paths fewer had lain there)
	var bp := rp.plan()
	var fresh := (bp["tiles"] as Array).size() - rp.kept()
	_ok(fresh >= 5 and int(bp["cost"].get("tarah", 0)) == 3 and int(bp["cost"].get("kayu", 0)) == int(one["kayu"]) * (fresh - 3) and (bp["cost"] as Dictionary).size() == 2, "%d new paths are priced as the builders pay: %s, the 20 beams kept back" % [fresh, bp["cost"]])
	ui.pui.shown = bp
	ui.open_planner(true)
	await _wait(m, 3)
	_ok(_press(ui.sheet_body, Repave.T.t("rp_lay")), "...and can be laid from the sheet")
	laid_frames = 0
	while not g.plan_q.is_empty() and laid_frames < 4000:
		laid_frames += 1
		g._tick_plan(0.0501)
		if laid_frames % 10 == 0:   # (step by step it was watched above)
			await _wait(m, 1)
	_ok(not rp.up() and g.res["tarah"] == 20.0 and is_equal_approx(float(res0["kayu"]) - float(g.res["kayu"]), float(bp["cost"]["kayu"])), "laid: %d beams and %d logs were taken, as the sheet said, and nothing for the tiles out of the stock" % [23 - int(g.res["tarah"]), int(float(res0["kayu"]) - float(g.res["kayu"]))])
	g.res["tarah"] = 0.0

	# ---- what is left over ----
	var had := g.count("jalan") - 1
	rp.take_up()
	await _settle(m)
	g.demolish(g.find("rumah"))   # a smaller town needs fewer lanes
	g.res["kayu"] = 0.0
	var by_hand := Vector2i(-1, -1)
	for t: Vector2i in rp.beds:
		if g.can_place("jalan", t.x, t.y) == "":
			by_hand = t
			break
	_ok(g.can_build("jalan") == "", "a path can be laid by hand without any wood while paving is kept")
	var hb := g.place("jalan", by_hand.x, by_hand.y)
	_ok(hb.lvl == 1 and rp.kept() == had - 1 and float(g.res["kayu"]) == 0.0, "laid by hand it comes from the stock, the plain paving first (level %d), for nothing" % hb.lvl)
	rp.stock[1] += 30   # (as if the town had had more lanes than it needs now)
	var lean := rp.plan()
	var lt: Array = lean["tiles"]
	var keep: Array = lean["left"]
	_ok(int(lean["free"]) == lt.size() and int(lean["cost"]["kayu"]) == 0 and keep[1] + keep[2] + keep[3] == rp.kept() - lt.size() and keep[3] == 0, "a plan smaller than the stock is free and leaves %d over, the plain ones" % (keep[1] + keep[2] + keep[3]))
	ui.pui.shown = lean
	ui.open_planner(true)
	await _wait(m, 3)
	_ok(_said(ui.sheet_body).contains(Repave.T.t("rp_left", [keep[1] + keep[2] + keep[3]])) and _said(ui.sheet_body).contains(Repave.T.t("rp_free")), "the sheet says what will be left, and that it is free")
	_press(ui.sheet_body, Repave.T.t("rp_lay"))
	laid_frames = 0
	while not g.plan_q.is_empty() and laid_frames < 4000:
		laid_frames += 1
		g._tick_plan(0.0501)
		if laid_frames % 10 == 0:   # (step by step it was watched above)
			await _wait(m, 1)
	var rest := rp.kept()
	_ok(rest == keep[1] + keep[2] + keep[3] and float(g.res["kayu"]) == 0.0, "laid: %d are left in the stock, and it cost nothing" % rest)
	await _wait(m, 3)
	_ok(ui.pui.chip.visible and _said(ui.pui.chip).contains(Repave.T.t("rp_chip", [rest])), "the chip stays, with what is left: \"%s\"" % _said(ui.pui.chip).get_slice("\n", 0))
	ui.open_planner()
	await _wait(m, 3)
	g.res["tarah"] = 40.0   # (paths come back as pulled down paths do, whatever they were paid with: in logs)
	var ret := Repave.T.t("rp_return")
	_ok(_press(ui.sheet_body, ret) and rp.kept() == rest, "\"%s\" asks once more first" % ret)
	_ok(_press(ui.sheet_body, L.t("sure")), "...and is pressed again")
	await _wait(m, 3)
	var back := int(floor(float(one["kayu"]) * 0.5)) * rest
	_ok(not rp.up() and is_equal_approx(float(g.res["kayu"]), float(back)) and back > 0, "the rest goes back for what pulling down a path gives: %d wood for %d tiles" % [int(g.res["kayu"]), rest])
	_ok(not ui.pui.chip.visible and not g.save_text().contains("\"repave\""), "the chip is gone and the save says nothing of it")
	_ok(g.res["tarah"] == 40.0, "...and no beam came of it")
	var spot := Vector2i(-1, -1)
	for t: Vector2i in tiles:
		if g.can_place("jalan", t.x, t.y) == "":
			spot = t
			break
	if spot.x < 0:   # (every tile of the plan is paved: beside one)
		for t: Vector2i in tiles:
			for d: Vector2i in Planner.DIRS:
				if spot.x < 0 and g.can_place("jalan", t.x + d.x, t.y + d.y) == "":
					spot = t + d
	g.res["kayu"] = 10.0
	g.demolish(g.place("jalan", spot.x, spot.y))
	_ok(g.res["tarah"] == 39.0 and is_equal_approx(float(g.res["kayu"]), 11.0), "one more path, by hand and with nothing kept, costs a beam; pulled down it gives a log, as each piece returned did")

	# ---- a bank that nobody can walk or row to: the lanes planned for the houses there are laid as well ----
	var decks := g.terrain.bridge.duplicate()
	var place: Dictionary = Terrain._s
	var rowed := place.duplicate()
	rowed["boats"] = true   # (as in the land of many rivers; and without its bridges a bank of this one is cut off)
	Terrain._s = rowed
	g.terrain.bridge.clear()
	g._reach_old = true
	var over: Array = []
	for j in Terrain.N:
		for i in Terrain.N:
			if over.size() < 4 and g.can_place("jalan", i, j) == "need_boat":
				over.append(Vector2i(i, j))
	g.res["kayu"] = 100.0
	var laid_over: Array[int] = []
	for far_too: bool in [false, true]:
		var had_n := g.count("jalan")
		if far_too:
			var fresh_lvl := {}
			for t: Vector2i in over:
				fresh_lvl[t] = 0
			rp.lay_plan({"tiles": over, "lvl": fresh_lvl})
		else:
			g.plan_lay(over)
		for k in 20:
			g._tick_plan(0.0501)
		laid_over.append(g.count("jalan") - had_n)
	for t: Vector2i in over:
		if g.road_at(t) != null:
			g.demolish(g.road_at(t))
	Terrain._s = place
	g.terrain.bridge.merge(decks)
	g._reach_old = true
	g.recompute()
	_ok(over.size() == 4 and laid_over == ([0, 4] as Array[int]), "across water without bridge or boat the lanes of a rearranged town are laid too (%d of %d; the older plans keep to where people can go: %d)" % [laid_over[1], over.size(), laid_over[0]])

	# ---- on a phone upright, lying, and on a wide screen, in the three languages ----
	var keep_size: Vector2i = m.get_window().size
	var keep_lang := L.lang
	rp.take_up()
	await _settle(m)
	var misfit := PackedStringArray()
	var looked := 0
	for size: Vector2i in [Vector2i(390, 844), Vector2i(844, 390), Vector2i(1280, 720)]:
		m.get_window().size = size
		for lang in 3:
			L.lang = lang
			ui.rebuild()
			await _wait(m, 4)
			var vp := ui.root.get_viewport_rect().size
			var at := "%dx%d in %s" % [size.x, size.y, L.NAMES[lang]]
			var room_r := Rect2(Vector2.ZERO, vp).grow(-4.0)
			var cr := ui.pui.chip.get_global_rect()
			if not ui.pui.chip.visible or not room_r.encloses(cr) or cr.size.y < UI.TOUCH or cr.intersects(ui.bar.get_global_rect()) or cr.intersects(ui.top.get_global_rect()) or cr.intersects(ui.quest_box.get_global_rect()):
				misfit.append("the chip at %s: %s" % [at, cr])
			ui.pui.start_moving()
			await _wait(m, 3)
			var br := ui.pui.band.get_global_rect()
			if not ui.pui.band.visible or not room_r.encloses(br) or br.intersects(ui.bar.get_global_rect()) or br.intersects(ui.top.get_global_rect()):
				misfit.append("the line for moving at %s: %s" % [at, br])
			ui.pui.moving = false
			for way: Array in [["the planner's sheet", ui.pui.show_plan], ["the sheet that asks", func() -> void:
					rp.put_back()
					ui.pui.ask()
					]]:
				(way[1] as Callable).call()
				await _wait(m, 5)
				looked += 1
				var r := ui.sheet.get_global_rect()
				if not ui.sheet.visible or r.position.x < 4.0 or r.position.y < ui._top_bottom or r.end.x > vp.x - 4.0 or r.end.y > vp.y - 4.0:
					misfit.append("%s at %s is cut off: %s" % [way[0], at, r])
				if lang == 1 and way[0] == "the planner's sheet":   # the view goes out until the plan is seen beside the sheet
					var gone := 0
					while (gone < 20 or m.rig._has_goal or m.rig._zoom_goal > 0.0) and gone < 900:
						gone += 1
						await _wait(m, 1)
					var in_view := 0
					var whole_plan: Array = ui.pui.shown["tiles"]
					for t: Vector2i in whole_plan:
						var on := m.rig.screen_of(Vector3(t.x + 0.5, 0, t.y + 0.5)) as Vector2
						in_view += 1 if Rect2(Vector2.ZERO, vp).has_point(on) and not r.has_point(on) else 0
					print("REPAVE the plan at %s: %d of its %d paths are in view beside the sheet" % [at, in_view, whole_plan.size()])
					if in_view * 10 < whole_plan.size() * 9:
						misfit.append("the plan at %s: only %d of %d paths are in view" % [at, in_view, whole_plan.size()])
				for w in ReviewMenus.inside(ui.sheet, Rect2(Vector2.ZERO, vp)):
					misfit.append("%s at %s: %s" % [way[0], at, w])
				ui.close_sheet()
			rp.take_up()   # (its wave need not be waited for: the next one ends it)
	for w in misfit:
		print("bad: ", w)
	_ok(misfit.is_empty() and looked == 18, "the chip, the line for moving and both sheets fit a phone upright, a phone lying and a wide screen in the three languages (%d sheets looked at)" % looked)
	rp.put_back()
	m.get_window().size = keep_size
	L.lang = keep_lang
	ui.rebuild()
	await _wait(m, 3)
	Engine.time_scale = 1.0
	print("REPAVE all well" if _bad == 0 else "REPAVE %d wrong" % _bad)
