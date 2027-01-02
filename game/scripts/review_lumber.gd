class_name ReviewLumber
extends RefCounted
## Review and check of which tree a Lumber Camp fells next (Woods): from the nearest to the farthest, without a limit.
##   --check=lumber     in a new kampung in the jungle (no --demo). --part=look|row|far|boats: only that part
##   --part=pose        pictures, on a screen (--shot=x.png: x_place.png, x_far.png): a camp in hand, and its woodcutters at a tree 30 tiles off

static var _bad := 0

static func _ok(good: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if good else "FAIL", what])
	if not good:
		_bad += 1

static func _calm(g: Game) -> void:
	g.peace = true
	g.sky.raining = false
	g.sky.next_rain = 99999.0
	g.sky.t = 0.05

## What a camp felled next while woodcutters went no farther than nine tiles: the nearest as the crow flies, over water or not.
static func _as_it_was(g: Game, b: Game.Bld) -> Vector2i:
	var c := Vector2(b.i + 1.0, b.j + 1.0)
	var best := Vector2i(-1, -1)
	var bd := 1e9
	for j in range(b.j - 9, b.j + 11):
		for i in range(b.i - 9, b.i + 11):
			if not g.terrain.has_trunk(i, j):
				continue
			var d := Vector2(i + 0.5, j + 0.5).distance_to(c)
			if d <= 9.0 and d < bd and g.tree_stand(Vector2i(i, j), 0).x >= 0:
				bd = d
				best = Vector2i(i, j)
	return best

static func _camp_at(i: int, j: int) -> Game.Bld:
	var b := Game.Bld.new()
	b.id = "balak"
	b.i = i
	b.j = j
	return b

## The land as the engine's own way-finder knows it, with nothing built on it.
static func _ways(g: Game) -> AStarGrid2D:
	var a := AStarGrid2D.new()
	a.region = Rect2i(0, 0, Terrain.N, Terrain.N)
	a.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	a.default_estimate_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
	a.update()
	for j in Terrain.N:
		for i in Terrain.N:
			a.set_point_solid(Vector2i(i, j), not g.terrain.walkable(i, j))
	return a

static func _steps(a: AStarGrid2D, from: Vector2i, to: Vector2i) -> int:
	return a.get_id_path(from, to).size() - 1

## Every plot a camp could stand on: what it would fell first, against what it felled first before, and what the card says.
static func look(m: Node) -> void:
	var g: Game = m.game
	var ways := _ways(g)
	var n := 0
	var same := 0
	var other := 0
	var wrong := 0
	var card := 0
	var most := 0
	var ms := [0, 0, 0, 0]
	for j in range(0, Terrain.N - 1):
		for i in range(0, Terrain.N - 1):
			if g.can_place("balak", i, j) != "":
				continue
			n += 1
			var b := _camp_at(i, j)
			var t0 := Time.get_ticks_usec()
			var was := _as_it_was(g, b)
			var t1 := Time.get_ticks_usec()
			var near: int = g.woods.nearest(i, j, 2, 2)
			var t2 := Time.get_ticks_usec()
			var now := g.find_tree(b)
			var t3 := Time.get_ticks_usec()
			g.find_tree(b)
			var t4 := Time.get_ticks_usec()
			most = maxi(most, t3 - t2)
			for k in 4:
				ms[k] += [t1 - t0, t2 - t1, t3 - t2, t4 - t3][k]
			if now.x >= 0 and _steps(ways, Vector2i(i, j), g.tree_stand(now, 0)) < 0:
				wrong += 1
			if (near < 0) != (now.x < 0) or (now.x >= 0 and absf(Vector2(now.x - i - 0.5, now.y - j - 0.5).length() - 1.0 - near) > 0.51 and ways.get_id_path(Vector2i(i, j), now).size() < 12):
				card += 1
			if was == now:
				same += 1
			elif was.x >= 0 and _steps(ways, Vector2i(i, j), was) <= 20 and _steps(ways, Vector2i(i, j), was) >= 0:
				other += 1
				print("     camp %d,%d: was %s, is %s" % [i, j, was, now])
	print("LUMBER %s: %d plots; the same first tree as before on %d; milliseconds: a look before %.3f, now %.4f; the land looked over once %.2f (most %.1f), for the card %.2f" % [
		Terrain.site()["id"], n, same, ms[0] / 1000.0 / n, ms[3] / 1000.0 / n, ms[2] / 1000.0 / n, most / 1000.0, ms[1] / 1000.0 / n])
	_ok(n > 50 and wrong == 0, "%s: from every plot there is a way to the first tree (%d without)" % [Terrain.site()["id"], wrong])
	_ok(other == 0 and same > n * 0.8, "with trees near by the first one is the one it always was (%d others)" % other)
	_ok(card == 0, "the card tells how far that is (%d wrong)" % card)
	_ok(ms[3] < ms[0], "a look costs less than it did")
	var ui: UI = m.ui
	ui.start_place("balak")
	_ok(ui.placing.get("id", "") == "balak" and not ui.ghost.has_node("Reach") and BuildCard.reach("balak") == 0.0 and BuildCard.reach("semaian") == D.PLANT_RANGE, "a camp in hand draws no ring round itself; a nursery still has its own reach")
	ui.cancel_place()

static func _camp(m: Node, hands := 2) -> Game.Bld:
	var g: Game = m.game
	var ist := g.find("istana")
	g.pop = maxi(g.pop, 8)
	g.recompute()
	var at := Vector2i(-1, -1)
	var bd := 1e9
	for j in range(ist.j - 14, ist.j + 16):
		for i in range(ist.i - 14, ist.i + 16):
			var d := Vector2(i - ist.i - 1, j - ist.j - 1).length()
			if d > 5.0 and d < bd and g.can_place("balak", i, j) == "":
				bd = d
				at = Vector2i(i, j)
	var camp := ReviewWood.built(g, "balak", at)
	g.recompute()
	for k in hands:
		g.assign(camp, 1)
	return camp

## All the trees of the land one after the other, as the camp would fell them: each the nearest that is left.
static func row(m: Node) -> void:
	var g: Game = m.game
	var camp := _camp(m)
	var c := Vector2(camp.i + 1.0, camp.j + 1.0)
	var ways := _ways(g)
	var reach := {}   # every trunk one can walk to -> how far it is: as the crow flies, and what the way round a water adds, by the way-finder
	for j in Terrain.N:
		for i in Terrain.N:
			var by := 9999
			for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:   # from the nearest corner of the camp
				var s := _steps(ways, Vector2i(camp.i, camp.j) + q, Vector2i(i, j)) if g.terrain.has_trunk(i, j) else -1
				by = mini(by, s) if s >= 0 else by
			if by < 9999:
				var plain := maxi(0, maxi(camp.i - i, i - camp.i - 1)) + maxi(0, maxi(camp.j - j, j - camp.j - 1))
				reach[Vector2i(i, j)] = Vector2(i + 0.5, j + 0.5).distance_to(c) + maxi(0, by - plain - Woods.WADE)
	var n := 0
	var wrong := 0
	var far := 0.0
	var past := [0, 0]
	var round_ := 0
	while n < 5000:
		var t := g.find_tree(camp)
		if t.x < 0:
			break
		var d := Vector2(t.x + 0.5, t.y + 0.5).distance_to(c)
		for q: Vector2i in reach:
			if float(reach[q]) < float(reach.get(t, 1e9)) - 0.001 and g.tree_stand(q, 0).x >= 0:
				wrong += 1
				if wrong < 5:
					print("     %s at %.1f was taken, and %s at %.1f was nearer" % [t, reach.get(t, -1.0), q, reach[q]])
				break
		far = maxf(far, d)
		past[0] += 1 if d > 9.0 else 0
		past[1] += 1 if d > 26.0 else 0
		g._fell(t.x, t.y)
		round_ += 1 if float(reach.get(t, 0.0)) > d + 0.001 else 0
		reach.erase(t)
		n += 1
	var left := 0
	for q: Vector2i in reach:
		left += 1 if g.tree_stand(q, 0).x >= 0 else 0
	_ok(n > 300 and wrong == 0, "%d trees, each the nearest that is left (%d not); for %d of them the way round a water or a rock counts" % [n, wrong, round_])
	_ok(past[1] > 20 and left == 0, "it goes on past nine tiles (%d trees) and past twenty-six (%d), to the last one that can be walked to, %.0f tiles off (%d left standing)" % [past[0], past[1], far, left])
	_ok(camp.no_tree and g.idle_reason(camp) == "no_tree", "then there is none, and the camp says so")
	# nothing left: it does not look the land over again and again
	var t0: int = g.woods.tried
	var us := Time.get_ticks_usec()
	for k in 1000:
		g.find_tree(camp)
	us = Time.get_ticks_usec() - us
	_ok(g.woods.tried == t0, "a thousand looks when there is none: %d trunks looked at, %.4f ms a look" % [g.woods.tried - t0, us / 1000000.0])
	# one grows again, far off: it is found at once, and nothing else is looked at for it
	var back := Vector2i(-1, -1)
	for key: int in g.terrain._cleared:
		@warning_ignore("integer_division")
		var t := Vector2i(key % Terrain.N, key / Terrain.N)
		if Vector2(t.x + 0.5, t.y + 0.5).distance_to(c) > 24.0:
			back = t
	g.terrain.regrow(back.x, back.y)
	t0 = g.woods.tried
	_ok(g.find_tree(camp) == back and not camp.no_tree and g.find_tree(camp) == back, "a tree grows again at %s: it is the next" % back)
	g.terrain.set_cleared([])
	var first := _as_it_was(g, camp)
	_ok(g.find_tree(camp) == back and g.woods.next(camp, {back: true}) == first, "the forest is back: first the one begun, then the nearest again")
	g.demolish(camp)

## Bare ground for so many tiles round the camp, as years of felling would leave it.
static func _bare(g: Game, camp: Game.Bld, far: float) -> void:
	var c := Vector2(camp.i + 1.0, camp.j + 1.0)
	for j in Terrain.N:
		for i in Terrain.N:
			if g.terrain.is_tree(i, j) and Vector2(i + 0.5, j + 0.5).distance_to(c) < far:
				g.terrain.fell(i, j)
				g.cleared[Vector2i(i, j)] = 1e6
	g.recompute()

static func _run(m: Node, secs: float, each: Callable) -> float:
	var t := 0.0
	Engine.time_scale = 6.0
	while t < secs:
		t += await Review._frame(m)
		if each.call():
			break
	Engine.time_scale = 1.0
	return t

static func _crew(g: Game, camp: Game.Bld) -> Array:
	return g.agents.folk.filter(func(u: Agents.Unit) -> bool: return u.work == camp)

## The crew itself, with the first tree a long walk away.
static func far(m: Node) -> void:
	var g: Game = m.game
	_calm(g)
	g.sky.speed = 0.0
	g.sky.t = 0.1
	g.res["kayu"] = 0.0
	g.res["padi"] = 200.0
	g.res["air"] = 100.0
	var camp := _camp(m)
	_bare(g, camp, 28.0)
	var c := Vector2(camp.i + 1.0, camp.j + 1.0)
	var t := camp.tree
	var d := Vector2(t.x + 0.5, t.y + 0.5).distance_to(c) if t.x >= 0 else 0.0
	_ok(d >= 28.0 and not camp.no_tree, "no tree within 28 tiles: the camp goes to one %.1f tiles off" % d)
	if d < 28.0:
		return
	var says := g.arrives(camp)
	_ok(g.is_far(camp) and g.work_hint(camp) == "far" and g.far_tip(camp) == "far_trees", "its panel says that it is far (%.0f s to the store), and what would help" % camp.trip)
	var st := {"wet": 0, "down": 0, "n": 0, "lay": 0}
	var wet := func() -> void:
		for u: Agents.Unit in _crew(g, camp):
			st["n"] += 1
			if u.state in ["to_tree", "to_log", "haul"] and not g.terrain.walkable(floori(u.pos.x), floori(u.pos.y)):
				st["wet"] += 1
	var down0: int = g.terrain._cleared.size()
	var took := await _run(m, 500.0, func() -> bool:
		wet.call()
		return g.terrain._cleared.size() > down0)
	_ok(g.logs.lying.keys().any(func(q: Vector2i) -> bool: return Vector2(q.x + 0.5, q.y + 0.5).distance_to(c) >= 28.0), "a far tree comes down after %.0f s" % took)
	# what reaches the stores, against what the panel promises
	await _run(m, 120.0, func() -> bool:
		wet.call()
		return false)
	var wood0 := float(g.res["kayu"])
	var secs := await _run(m, 900.0, func() -> bool:
		wet.call()
		return false)
	var got := (float(g.res["kayu"]) - wood0) * 60.0 / secs
	says = g.arrives(camp)
	_ok(got > 0.0 and absf(got - says) < says * 0.3, "it brings in %.1f a minute; the panel says %.1f" % [got, says])
	_ok(st["wet"] == 0 and st["n"] > 500, "nobody walked over water (%d looks)" % st["n"])
	# evening while somebody is out there
	g.sky.speed = 1.0
	g.sky.t = D.WORK_END - 0.004
	await _run(m, D.DAY_LEN * (D.SLEEP_AT - D.WORK_END + 0.2), func() -> bool: return false)
	var abed := 0
	for u: Agents.Unit in _crew(g, camp):
		abed += 1 if u.state == "sleep" else 0
	_ok(abed == _crew(g, camp).size() and abed == 2, "evening: all %d are at home and asleep by the middle of the night" % abed)
	# ...and out again in the morning; the game is put away while the logs lie there and somebody is on the way
	g.sky.t = D.WAKE_AT
	took = await _run(m, 400.0, func() -> bool:
		return not g.logs.lying.is_empty() and _crew(g, camp).any(func(u: Agents.Unit) -> bool: return u.state == "haul" and u.pos.distance_to(Vector2(t.x, t.y)) < 12.0))
	var loads := 0
	for q: Vector2i in g.logs.lying:
		loads += int(g.logs.lying[q][0])
	var wood := float(g.res["kayu"])
	_ok(loads > 0, "the next morning they are out there again after %.0f s (%d loads lie by the stumps)" % [took, loads])
	var text := g.save_text()
	g._unload()
	_ok(g._load_from(JSON.parse_string(text)), "the game is put away and read again")
	_calm(g)
	camp = g.find("balak")
	var again := 0
	for q: Vector2i in g.logs.lying:
		again += int(g.logs.lying[q][0])
	_ok(again == loads and float(g.res["kayu"]) >= wood, "the logs lie where they lay (%d of %d loads), and no wood is lost" % [again, loads])
	g.recompute()
	_ok(camp.tree.x >= 0 and Vector2(camp.tree.x + 0.5, camp.tree.y + 0.5).distance_to(c) > 26.0, "the next tree is as far off as before")
	# those logs are all fetched, also when there are trees beside the camp again
	g.sky.speed = 0.0
	var old: Array = g.logs.lying.keys()
	for q: Vector2i in g.terrain._timber.keys().map(func(k: int) -> Vector2i: return Woods._tile(k)):
		if g.cleared.has(q) and Vector2(q.x + 0.5, q.y + 0.5).distance_to(c) < 9.0:
			g.cleared.erase(q)
			g.terrain.regrow(q.x, q.y)
	g.recompute()
	took = await _run(m, 900.0, func() -> bool: return not old.any(func(q: Vector2i) -> bool: return g.logs.lying.has(q)))
	_ok(not old.any(func(q: Vector2i) -> bool: return g.logs.lying.has(q)), "with trees beside the camp again, the far logs are fetched all the same (%.0f s)" % took)
	# land marked far away comes before the trees beside the camp
	var mark := Vector2i(-1, -1)
	for q: Vector2i in g.terrain._timber.keys().map(func(k: int) -> Vector2i: return Woods._tile(k)):
		if mark.x < 0 and g.terrain.has_trunk(q.x, q.y) and g.tree_stand(q, 0).x >= 0 and g.woods.reaches(camp, q) and Vector2(q.x + 0.5, q.y + 0.5).distance_to(c) > 30.0:
			mark = q
	g.mark_land(mark)
	_ok(mark.x >= 0 and g.find_tree(camp) == mark and g.marks_reach() == [1, 0], "land marked %.0f tiles off is the next all the same" % Vector2(mark.x + 0.5, mark.y + 0.5).distance_to(c))
	g.sky.speed = 1.0

static func _shot(m: Node, name_: String) -> void:
	RenderingServer.render_loop_enabled = true
	for k in 3:
		await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png(str(m.arg("shot")).replace(".png", "_%s.png" % name_))
	RenderingServer.render_loop_enabled = false

static func pose(m: Node) -> void:
	var g: Game = m.game
	_calm(g)
	g.sky.speed = 0.0
	g.sky.t = 0.12
	for r: String in g.res:
		g.res[r] = 200.0
	m.ui.start_place("balak")
	for k in 90:
		await Review._frame(m)
	await _shot(m, "place")
	m.ui.cancel_place()
	m.ui.about.open("balak")
	for k in 40:
		await Review._frame(m)
	await _shot(m, "card")
	m.ui.close_card()
	var camp := _camp(m)
	_bare(g, camp, 30.0)
	await _run(m, 300.0, func() -> bool:
		return _crew(g, camp).any(func(u: Agents.Unit) -> bool: return u.state == "chop" and u.timer < u.span * 0.6))
	for u: Agents.Unit in _crew(g, camp):
		if u.state == "chop":
			m.rig.zoom = 6.0
			m.rig.target = Vector3(u.pos.x, 0, u.pos.y)
			m.rig.refresh()
			break
	for k in 30:
		await Review._frame(m)
	await _shot(m, "far")
	m.ui.open_info(camp)
	for k in 40:
		await Review._frame(m)
	await _shot(m, "panel")

static func check(m: Node) -> void:
	_bad = 0
	if m.arg("part") == "pose":
		await pose(m)
		return
	var part: String = m.arg("part")
	_calm(m.game)
	if part in ["", "look"]:
		look(m)
	if part in ["", "row"]:
		row(m)
	if part in ["", "far"]:
		await far(m)
	if part in ["", "boats"]:   # a place in pieces, with water between them
		if Terrain.site()["id"] != "kinabatangan":
			m.game.settled = false
			_ok(await m.found(6), "a new kampung among the rivers")
			await Review._frame(m)
			_calm(m.game)
		look(m)
	print("LUMBER all well" if _bad == 0 else "LUMBER %d wrong" % _bad)
