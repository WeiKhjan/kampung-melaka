class_name ReviewFire
extends RefCounted
## Review and check of the fire watch (Hazard, Rescue): wherever it stands, no roof of the kampung is scorched, and its
## men are seen to come and to put the fire out.
##   --check=firewatch   in a new kampung (no --demo; --site=8 and --site=2: among islands). --part=levels|far|sites: only that part. (a land in pieces comes last: it is left with its boats out)

static var _bad := 0
const PLACES := [8, 2, 6]     # the lands in pieces: Redang, Langkawi, Kinabatangan

static func _ok(good: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if good else "FAIL", what])
	if not good:
		_bad += 1

static func calm(g: Game) -> void:
	g.peace = true
	g.sky.raining = false
	g.sky.heavy = false
	g.sky.next_rain = 99999.0
	g.sky.t = 0.1
	g.sky.speed = 0.0
	g.haz.storm = 0.0
	g.haz.storm_at = -1.0
	g.haz.next_in = 99

static func _mid(b: Game.Bld) -> Vector2:
	return Vector2(b.center().x, b.center().z)

## A hut on the land where it takes the watch longest to come to: one for each quarter of the land round the watch.
static func far_huts(g: Game, watch: Game.Bld) -> Array[Game.Bld]:
	var from := g.door(watch)
	var all: Array = [[], [], [], []]
	for j in range(2, Terrain.N - 4, 2):
		for i in range(2, Terrain.N - 4, 2):
			var dry := true
			for q: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 2), Vector2i(1, 2)]:
				dry = dry and g.terrain.walkable(i + q.x, j + q.y) and g.terrain.tile(i + q.x, j + q.y) != Terrain.WATER
			if dry:
				var k := (1 if i > from.x else 0) + (2 if j > from.y else 0)
				all[k].append([g.path_time(from, Vector2(i + 1.0, j + 2.3)), i, j])
	var out: Array[Game.Bld] = []
	for row: Array in all:
		row.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		for e: Array in row:
			if g.can_place("rumah", e[1], e[2]) == "need_boat":
				continue
			var dug := false
			for q in 16:
				var t := Vector2i(int(e[1]) - 1 + q % 4, int(e[2]) - 1 + q / 4)
				if g.terrain.has_trunk(t.x, t.y) or g.terrain.is_tree(t.x, t.y):
					g.terrain.fell(t.x, t.y)
					g.cleared[t] = 1e6
					dug = true
			if dug:
				g.recompute()
			if g.can_place("rumah", e[1], e[2]) != "":
				continue
			var b := ReviewWood.built(g, "rumah", Vector2i(e[1], e[2]))
			if b != null:
				out.append(b)
				break
	return out

## Lightning into `b`, and everything that follows, as it is played. What is seen of it:
static func burn(m: Node, b: Game.Bld, each := Callable()) -> Dictionary:
	var g: Game = m.game
	var out := {"at": -1.0, "secs": 0.0, "left": 0.0, "early": false, "team": 0, "woe": "", "ride": false}
	g.haz.strike(b)
	var f: Hazard.Fire = g.haz.fires[0]
	var act := f.act as Rescue.FireAct
	Engine.time_scale = 4.0
	while g.haz.fires.has(f) and out["secs"] < 90.0:
		out["left"] = f.left
		out["secs"] += await Review._frame(m)
		var n := 0
		for p in act.team:
			n += 1 if p.mode == Festival.AT and p.extra != "" else 0
		out["team"] = maxi(out["team"], n)
		if n > 0 and out["at"] < 0.0:
			out["at"] = f.age
			out["had"] = f.left
		if each.is_valid():
			each.call(act)
	out["early"] = out["at"] < 0.0
	out["burnt"] = f.age
	out["woe"] = b.woe
	out["act"] = act
	Engine.time_scale = 1.0
	return out

static func _rest(m: Node, secs: float) -> void:
	var t := 0.0
	Engine.time_scale = 6.0
	while t < secs:
		t += await Review._frame(m)
	Engine.time_scale = 1.0

## The captain would be there without any watch: for a fire that nobody answers he is taken off the land.
static func _no_captain(g: Game) -> Array[Agents.Unit]:
	var out: Array[Agents.Unit] = []
	for u: Agents.Unit in g.agents.heroes.duplicate():
		if u.hero == "jaga":
			out.append(u)
			g.agents.heroes.erase(u)   # (the list itself: Agents goes through it by that)
	return out

static func _watch(g: Game, lvl := 1) -> Game.Bld:
	var ist := g.find("istana")
	g.pop = maxi(g.pop, 8)
	g.recompute()
	return Demo.put_near(g, "bomba", Vector2i(ist.i, ist.j), lvl)

## What a higher level is worth, at a house next door: seconds from the stroke to the last spark, and what the card says.
static func levels(m: Node) -> void:
	var g: Game = m.game
	calm(g)
	var watch := _watch(g)
	var hut := Demo.put_near(g, "rumah", Vector2i(watch.i, watch.j))
	_ok(watch != null and hut != null and g.haz.can_burn(hut), "a fire watch, and a house next to it")
	var took: Array = []
	for lvl: int in [1, 2, 3]:
		watch.lvl = lvl
		g._make_node(watch)
		watch.workers = 1
		var r := await burn(m, hut)
		took.append(r["burnt"])
		_ok(r["woe"] == "" and not r["early"] and r["team"] >= lvl and absf(r["burnt"] - Hazard.out_in(lvl)) < 4.0, "level %d: %d men there after %.1f s, out in %.1f s, the roof '%s' (the card says about %d s)" % [lvl, r["team"], r["at"], r["burnt"], r["woe"], Hazard.out_in(lvl)])
		await _rest(m, Rescue.RELIEF + 4.0)
		_ok(g.fest.acts.is_empty() or not g.fest.acts.has(r["act"]), "the crew has gone home again")
	_ok(took[0] > took[1] + 1.0 and took[1] > took[2] + 0.5 and took[0] < Hazard.SCORCH_AFTER, "every level is quicker than the one before: %.1f, %.1f, %.1f s" % took)
	watch.workers = 0
	var captain := _no_captain(g)
	var r := await burn(m, hut)
	g.agents.heroes.append_array(captain)
	_ok(r["woe"] in ["scorch", "mend"] and r["burnt"] > Hazard.SCORCH_AFTER, "with nobody on duty the roof is scorched as ever (out in %.0f s)" % r["burnt"])
	hut.woe = ""
	g.demolish(hut)
	g.demolish(watch)

## A house as far away as the land allows, in each quarter of it.
static func far(m: Node) -> void:
	var g: Game = m.game
	calm(g)
	var place: String = Terrain.site()["id"]
	var watch := _watch(g)
	_ok(watch != null, "%s: a fire watch of the first level by the palace" % place)
	if watch == null:
		return
	if Terrain.boats():   # the far banks are reached from a landing, by sampan
		Demo.landings(g, 6, true)
		g.recompute()
	var huts := far_huts(g, watch)
	_ok(huts.size() >= 2, "%s: %d houses far off" % [place, huts.size()])
	for b in huts:
		var tiles := _mid(b).distance_to(_mid(watch))
		var walk := g.path_time(g.door(watch), g.door(b))
		var r := await burn(m, b)
		_ok(r["woe"] == "" and not r["early"] and r["at"] < Hazard.SCORCH_AFTER - 4.0 and r["team"] >= 2, "%s: a fire %.0f tiles off (%.0f s at a walk): %d men there after %.1f s with %.0f of %.0f still to burn, out in %.1f s, the roof '%s'" % [
			place, tiles, walk, r["team"], r["at"], r.get("had", 0.0), Hazard.BURN, r["burnt"], r["woe"]])
		await _rest(m, Rescue.RELIEF + 3.0)
	if not huts.is_empty():
		watch.workers = 0
		var captain := _no_captain(g)
		var r := await burn(m, huts[0])
		g.agents.heroes.append_array(captain)
		_ok(r["woe"] in ["scorch", "mend"], "%s: with nobody on duty that roof is scorched" % place)
	for b in huts:
		b.woe = ""
		g.demolish(b)
	g.demolish(watch)

static func check(m: Node) -> void:
	_bad = 0
	m.playing = true   # (only then does anybody take their part in a scene)
	var part: String = m.arg("part")
	if part in ["", "levels"]:
		await levels(m)
		var ui: UI = m.ui
		ui.start_place("bomba")
		_ok(ui.placing.get("id", "") == "bomba" and not ui.ghost.has_node("Reach") and BuildCard.reach("bomba") == 0.0 and BuildCard.reach("perigi") > 0.0, "a fire watch in hand draws no ring round itself; a well still does")
		ui.cancel_place()
	if part in ["", "far"]:
		await far(m)
	if part in ["", "sites"]:
		for k: int in PLACES:
			m.game.settled = false
			_ok(await m.found(k), "a new kampung at place %d" % k)
			await Review._frame(m)
			m.playing = true
			await far(m)
	print("FIREWATCH all well" if _bad == 0 else "FIREWATCH %d wrong" % _bad)
