class_name ReviewMountains
extends RefCounted
## Banjaran Bengoh (Terrain.SITES "bengoh"): its mountains, gorges and bamboo bridges, as they are seen and checked.
##   --titi=<bridge>[,<how many>]   for a picture, with --site=11 and a town: people come over that bridge, again and again
##   --check=mountains              land enough, every mountain within reach on foot, the gorges shut to everybody, every
##                                  bridge crossed and stood on, a plot for every building, goods home from the farthest
##                                  mountain, and the older lands and their bridges as they always were

static var _bad := 0

static func _ok(good: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if good else "FAIL", what])
	if not good:
		_bad += 1

# ---------- for a picture ----------

class Over extends Node:   # keeps people coming over one bridge
	var m: Node
	var d: Gorge.Deck
	var who: Array = []
	func _process(dt: float) -> void:
		m.game.sky.next_rain = 99999.0
		for u: Agents.Unit in who:
			u.anim = "walk"
			if m.game.agents.step(u, dt):
				ReviewMountains.send(m.game, u, d, who.find(u) % 2 == 0)
			m.game.agents._animate(u, dt)

static func pose(m: Node, a: String) -> void:
	var p := a.split(",")
	var g: Game = m.game
	var o := Over.new()
	o.m = m
	o.d = Gorge.decks[clampi(int(p[0]), 0, Gorge.decks.size() - 1)]
	var n := int(p[1]) if p.size() > 1 else 5
	var mid := middle(o.d)
	o.who = ReviewBoat.free_folk(g, n, mid)
	for u: Agents.Unit in o.who:
		u.director = o
	await ReviewBoat._frames(m, 2)
	for k in o.who.size():
		var u: Agents.Unit = o.who[k]
		var at := lerpf(Gorge.from(o.d), Gorge.to(o.d), (k + 0.5) / o.who.size())   # (they are on it already)
		u.pos = Vector2(o.d.lane + 0.5, at) if o.d.south else Vector2(at, o.d.lane + 0.5)
		send(g, u, o.d, k % 2 == 0)
	m.add_child(o)
	print("TITI %d people on the bridge at %s" % [o.who.size(), mid])

static func middle(d: Gorge.Deck) -> Vector2:
	var u := (Gorge.from(d) + Gorge.to(d)) * 0.5
	return Vector2(d.lane + 0.5, u) if d.south else Vector2(u, d.lane + 0.5)

## The ground before a bridge: its near (north or west) end or the far one.
static func foot(d: Gorge.Deck, far: bool, off := 0.9) -> Vector2:
	var u := Gorge.to(d) + off if far else Gorge.from(d) - off
	return Vector2(d.lane + 0.5, u) if d.south else Vector2(u, d.lane + 0.5)

static func send(g: Game, u: Agents.Unit, d: Gorge.Deck, far: bool) -> void:
	u.state = "stroll"
	u.timer = 60.0
	u.mate = null
	g.agents.go(u, foot(d, far), true)

# ---------- the check ----------

static func check(m: Node) -> void:
	_bad = 0
	var g: Game = m.game
	ReviewMoving._calm(g)
	g.sky.t = 0.3
	g.sky.speed = 0.0
	print("MOUNTAINS %s, a town of %d in %d buildings" % [Terrain.site()["id"], g.pop, g.blds.size()])
	_ok(str(Terrain.site()["id"]) == "bengoh" and Gorge.on, "it is played in the mountains")
	if not Gorge.on:
		print("MOUNTAINS %d wrong" % _bad)
		return
	var part: String = m.arg("part")   # (--part=land|shut|plots|cross|day|home|older: that one alone, to look into it)
	if part in ["", "land"]:
		_land()
	if part in ["", "shut"]:
		_shut(m)
	if part in ["", "plots"]:
		_plots(g)
	if part in ["", "cross"]:
		_flex()
		await _cross(m)
	if part in ["", "day"]:
		await _day(m)
	if part in ["", "home"]:
		await _home(m)
	if part in ["", "older"]:
		_older()
	print("MOUNTAINS all well" if _bad == 0 else "MOUNTAINS %d wrong" % _bad)

const FEW := 60     # a patch of ground smaller than this is a ledge, not a mountain

## Which patch of ground one can walk about on without a bridge each tile belongs to: [per tile its number, their sizes].
static func patches(t: Terrain, bridges: bool) -> Array:
	var n := Terrain.N
	var of := PackedInt32Array()
	of.resize(n * n)
	of.fill(-1)
	var size: Array[int] = []
	for k in n * n:
		@warning_ignore("integer_division")
		var at := Vector2i(k % n, k / n)
		if of[k] >= 0 or not t.walkable(at.x, at.y) or (t.bridge.has(at) and not bridges):
			continue
		var todo: Array[Vector2i] = [at]
		of[k] = size.size()
		var many := 0
		while not todo.is_empty():
			var q: Vector2i = todo.pop_back()
			many += 1
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var w := q + d
				if w.x < 0 or w.y < 0 or w.x >= n or w.y >= n or of[w.y * n + w.x] >= 0 or not t.walkable(w.x, w.y) or (t.bridge.has(w) and not bridges):
					continue
				of[w.y * n + w.x] = size.size()
				todo.append(w)
		size.append(many)
	return [of, size]

static func _land() -> void:
	print("MOUNTAINS 1. the land")
	var was := Terrain.wild_on
	for wild: bool in [true, false]:
		Terrain.wild_on = wild
		var t := Terrain.new()
		var all := 0
		var here := 0
		for k in Terrain.N * Terrain.N:
			@warning_ignore("integer_division")
			var q := Vector2i(k % Terrain.N, k / Terrain.N)
			if t.tile(q.x, q.y) in [Terrain.GRASS, Terrain.SAND] or t._fellable.has(k):
				all += 1
				here += int(t._home.has(q))
		_ok(all >= 2300 and here >= 1300, "%s: %d tiles are or can become building land, %d of them without crossing a bridge" % ["begun in the jungle" if wild else "with the forest open", all, here])
		if not wild:
			_waterfall(t)
			var ist: Array = Terrain.site()["istana"]
			var p := patches(t, false)
			var big: Array = []
			for k in (p[1] as Array).size():
				if p[1][k] >= FEW:
					big.append(k)
			var q := patches(t, true)
			var home: int = q[0][int(ist[1]) * Terrain.N + int(ist[0])]
			var reached := 0
			var sizes: Array = []
			for k: int in big:
				sizes.append(p[1][k])
				reached += int(q[0][(p[0] as PackedInt32Array).find(k)] == home)
			_ok(big.size() >= 4 and reached == big.size(), "%d mountains with no way between them but the bridges (%s tiles to walk on); from the palace one walks to %d of them" % [big.size(), sizes, reached])
			var long := 0
			var south := 0
			var joins := 0
			for d in Gorge.decks:
				long = maxi(long, d.last - d.first + 1)
				south += int(d.south)
				var a := foot(d, false, 0.3)
				var b := foot(d, true, 0.3)
				var ka: int = p[0][floori(a.y) * Terrain.N + floori(a.x)]
				var kb: int = p[0][floori(b.y) * Terrain.N + floori(b.x)]
				joins += int(ka in big and kb in big and ka != kb)
			_ok(Gorge.decks.size() >= 4 and joins == Gorge.decks.size() and south > 0 and south < Gorge.decks.size(), "%d bridges, %d of them from north to south, the longest over %d tiles of gorge; each joins two mountains" % [Gorge.decks.size(), south, long])
		t.free()
	Terrain.wild_on = was

## Test between rows too. A single long segment used to cut through the rim.
static func _waterfall(t: Terrain) -> void:
	var path := Bengoh.fall_line(t)
	var clear := true
	for i in range(1, path.size()):
		var a: Vector3 = path[i - 1][0]
		var b: Vector3 = path[i][0]
		if a.y < -0.5:
			break
		for k in 10:
			var p := a.lerp(b, k * 0.1)
			if p.y < t._look_h(p.x, p.z):
				clear = false
	_ok(clear and not path.is_empty() and path[-1][0].y < -0.5, "the stream clears the rock all the way over the lip of the waterfall")

static func _shut(m: Node) -> void:
	print("MOUNTAINS 2. the gorges")
	var g: Game = m.game
	var t := g.terrain
	var many := 0
	var open := 0
	var wet := 0
	for k in Terrain.N * Terrain.N:
		@warning_ignore("integer_division")
		var q := Vector2i(k % Terrain.N, k / Terrain.N)
		if t.tile(q.x, q.y) != Terrain.GORGE:
			continue
		many += 1
		wet += int(Terrain.water_dist(q.x + 0.5, q.y + 0.5) < 0.0 and Gorge.drop(q.x + 0.5, q.y + 0.5) > 0.3)
		if t.bridge.has(q):
			open += int(t.buildable(q.x, q.y) or t.can_open(q.x, q.y))
			continue
		open += int(t.walkable(q.x, q.y) or t.buildable(q.x, q.y) or t.can_open(q.x, q.y) or not g.grid.is_point_solid(q) or t.is_tree(q.x, q.y) or g.occ.has(q))
	_ok(many > 500 and open == 0 and wet == 0, "%d tiles of gorge: nobody walks, builds, fells or draws water on any of them (%d open, %d wet)" % [many, open, wet])
	# whatever one tries to put there, also with one corner over the rim, or across a bridge
	var took := 0
	var tried := 0
	for id: String in ["jalan", "rumah", "sawah", "balak", "jeti", "pelita", "tepian", "sumur", "wakaf"]:
		if not D.B.has(id):
			continue
		var sz := D.size(id)
		for j in range(0, Terrain.N - sz.y):
			for i in range(0, Terrain.N - sz.x):
				var over := false
				for dj in sz.y:
					for di in sz.x:
						over = over or t.tile(i + di, j + dj) == Terrain.GORGE
				if over:
					tried += 1
					took += int(g.can_place(id, i, j) == "")
	_ok(took == 0 and tried > 3000, "nothing can be built with even a corner over the rim (%d plots tried)" % tried)
	# somebody the player walks as stops at the rim
	var fell := 0
	var rims := 0
	var stops := 0.0
	for j in range(2, Terrain.N - 2):
		for i in range(2, Terrain.N - 2):
			if not t.walkable(i, j) or t.bridge.has(Vector2i(i, j)) or g.occ.has(Vector2i(i, j)):
				continue
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var w := Vector2i(i, j) + d
				if t.tile(w.x, w.y) != Terrain.GORGE or t.bridge.has(w):
					continue
				rims += 1
				var p := Vector2(i + 0.5, j + 0.5)
				for s in 30:
					var q := p + Vector2(d) * 0.05
					if m.walk.stand(q, 0.0) < -0.5:
						break
					p = q
				stops = maxf(stops, -Gorge.dist(p.x, p.y))
				fell += int(t.tile(floori(p.x), floori(p.y)) == Terrain.GORGE)
	_detours(t)
	_ok(rims > 100 and fell == 0, "walking as a villager one stops at the rim, at every one of %d places (at most %.2f of a tile over its edge)" % [rims, stops])

## Two who live close to one another with a gorge between them, and where the one wants to go everything about it is built up:
## the way there leads over the bridges, never straight across from the nearest spot that can be reached.
static func _detours(t: Terrain) -> void:
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(0, 0, Terrain.N, Terrain.N)
	grid.offset = Vector2(0.5, 0.5)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	grid.fill_solid_region(grid.region)
	var ways := 0
	var none := 0
	var across: Array = []
	for j in Terrain.N:
		for i in Terrain.N:
			var a := Vector2i(i, j)
			if not t.walkable(i, j) or t.bridge.has(a):
				continue
			for d: Vector2i in [Vector2i(3, 0), Vector2i(3, 1), Vector2i(1, 3), Vector2i(0, 3), Vector2i(-2, 3), Vector2i(4, 0), Vector2i(0, 4)]:
				for turn in 2:
					var from := a if turn == 0 else a + d
					var to := a + d if turn == 0 else a
					if not t.walkable(a.x + d.x, a.y + d.y) or t.bridge.has(a + d) or not Gorge.between(Vector2(from) + Vector2(0.5, 0.5), Vector2(to) + Vector2(0.5, 0.5)):
						continue
					ways += 1
					for shut: Vector2i in [to, from]:   # (the goal is built up; or they stand in the middle of it themselves)
						var open_ := from if shut == to else to
						grid.set_point_solid(open_, false)
						var pts := Gorge.way(t, grid, from, to)
						grid.set_point_solid(open_, true)
						none += int(pts.is_empty())
						for k in range(1, pts.size()):
							for q in 9:
								if Gorge.air(pts[k - 1].lerp(pts[k], q / 8.0)) and not across.has([from, to]):
									across.append([from, to])
	_ok(ways > 30 and none == 0 and across.is_empty(), "%d times somebody over there wants to come here, and all about is built up: round by the bridges each time (%d find no way, %d go straight through the air%s)" % [ways, none, across.size(), "" if across.is_empty() else ", the first from %s to %s" % across[0]])

static func _plots(g: Game) -> void:
	print("MOUNTAINS 3. a plot for everything")
	var none: Array = []
	var not_here: Array = []
	var n := 0
	var fewest := 1 << 30
	var least := ""
	for id: String in D.B:
		if D.tool(id) or id == "istana":
			continue
		if not g.offered(id):
			not_here.append(id)
			continue
		n += 1
		var sz := D.size(id)
		var many := 0
		for j in Terrain.N - sz.y + 1:
			for i in Terrain.N - sz.x + 1:
				many += int(g.can_place(id, i, j) == "")
		if many == 0:
			none.append(id)
		if many < fewest:
			fewest = many
			least = id
	_ok(none.is_empty(), "each of the %d buildings has a valid place although the town stands already (fewest for %s: %d)%s" % [n, least, fewest, "" if none.is_empty() else "; none for: " + ", ".join(none)])
	_ok(not_here == [Moving.LANDING], "only what needs a great river is not offered here: %s" % ", ".join(not_here))

## Mirrored loads on east-west and north-south spans at two frame rates.
static func _flex() -> void:
	var reference := 0.0
	for fps in [30, 60]:
		var d := Gorge.Deck.new()
		d.first = 1
		d.last = 7
		d.south = fps == 60
		var length := Gorge.to(d) - Gorge.from(d)
		var near := length * (0.75 if d.south else 0.25)
		var height := func(x: float) -> float:
			var q := Gorge.from(d) + x
			return Gorge.foot(d, 0.5 if d.south else q, q if d.south else 0.5) - Gorge.deck_y(x, length)
		for i in fps:
			height.call(near)
			Gorge._flex(d, 1.0 / fps, (i + 1.0) * 3.4 / fps)
		var under: float = height.call(near)
		var away: float = height.call(length - near)
		_ok(under < away and away < 0.0 and is_zero_approx(height.call(Gorge.ANCHOR)) and is_zero_approx(height.call(length - Gorge.ANCHOR)),
			"the span gives most under the walker and stays pinned at both masts at %d fps" % fps)
		if fps == 30:
			reference = under
		else:
			_ok(is_equal_approx(under, reference), "the bow follows the load equally in either direction at 30 and 60 fps")
		for i in 4 * fps:
			Gorge._flex(d, 1.0 / fps, 0.0)
		_ok(d.stir == 0.0 and d.bias == 0.0 and d.dip == 0.0, "the empty bridge settles at %d fps" % fps)

static func _cross(m: Node) -> void:
	print("MOUNTAINS 4. over the bridges")
	var g: Game = m.game
	var a = g.agents
	for d in Gorge.decks:
		var who := ReviewBoat.free_folk(g, 3, middle(d))
		var there := {}
		var on := {}
		var worst := 0.0
		var where := ""
		var side := 0.0
		var stir := 0.0
		m.rig.target = Vector3(middle(d).x, 0, middle(d).y)   # (from near: far off, feet are set down again only now and then)
		m.rig._has_goal = false
		m.rig.zoom = 9.0
		m.rig.refresh()
		for u: Agents.Unit in who:
			u.director = m   # (led by hand: the kampung has nothing else in mind for them meanwhile)
		await ReviewBoat._frames(m, 2)
		for k in who.size():
			var u: Agents.Unit = who[k]
			a.take(u)
			u.lift = 0.0   # (taken from a bench or a verandah, they would go on over the bridge as high as they sat there)
			u.sl = 0.0
			u.pos = foot(d, k == 1)
			send(g, u, d, k != 1)
		var got := false
		var last: float = a.clock
		var t0: float = a.clock
		while a.clock - t0 < 60.0 and not got:
			ReviewBoat._quiet(g)
			await m.get_tree().process_frame
			got = true
			var dt: float = a.clock - last
			last = a.clock
			stir = maxf(stir, d.stir)
			for k in who.size():
				var u: Agents.Unit = who[k]
				if there.has(u):
					continue
				got = false
				u.anim = "walk"
				var came = a.step(u, dt)
				a._animate(u, dt)
				if came:
					there[u] = true
					continue
				var over := Gorge.deck_at(u.pos.x, u.pos.y)
				if over == d and Gorge.dist(u.pos.x, u.pos.y) < -0.2:
					on[u] = true
					side = maxf(side, absf((u.pos.x if d.south else u.pos.y) - d.lane - 0.5))
					var along := (u.pos.y if d.south else u.pos.x) - Gorge.from(d)
					var off := absf(u.node.position.y - Gorge.deck_y(along, Gorge.to(d) - Gorge.from(d)))
					if off > worst:
						worst = off
						where = "%s, %.1f along, floor %.2f, ground %.2f" % [u.kind, along, u.sl, u.gy]
				elif over == null and Gorge.drop(u.pos.x, u.pos.y) > 0.3:
					side = 9.0   # (beside the bridge, in the air)
		for u: Agents.Unit in who:
			u.director = null
		_ok(who.size() == 3 and there.size() == 3 and on.size() == 3 and worst < 0.12 and side < 0.36 and stir > 0.2,
			"the bridge at %s, %d tiles %s: %d of %d came over it in %.0f s, their feet within %.2f of the bamboo at rest (%s), never more than %.2f from its middle (the rail is at 0.42), and it moved under them (%.2f)" % [
			middle(d), d.last - d.first + 1, "from north to south" if d.south else "from west to east", there.size(), who.size(), a.clock - t0, worst, where, side, stir])

## A day of the town's own comings and goings: nobody ever walks on air.
static func _day(m: Node) -> void:
	print("MOUNTAINS 5. a day in the mountains")
	var g: Game = m.game
	var a = g.agents
	var air := {}
	var came := false
	var strange := {}
	var was := {}
	var over := {}
	var t0: float = a.clock
	Engine.time_scale = ReviewMoving.PACE
	g.sky.speed = 1.0
	var look := float(m.arg("daylong", str(DAY_LOOK)))   # (--daylong=<seconds>: longer, to search)
	while a.clock - t0 < look:
		ReviewBoat._quiet(g)
		await m.get_tree().process_frame
		if a.clock - t0 > look * 0.6 and not came:   # (the pirates and a tiger find their way too, and the warriors to them)
			came = true
			a.spawn_raid(6)
			a.spawn_tiger()
		for l: Array in [a.folk, a.kin, a.guards, a.clergy, a.heroes, a.beasts, a.foes]:
			for u: Agents.Unit in l:
				if l == a.foes:
					strange[u] = u.kind
				if g.terrain.tile(floori(u.pos.x), floori(u.pos.y)) != Terrain.GORGE:
					continue
				if Gorge.deck_at(u.pos.x, u.pos.y, 0.1) != null:
					over[u] = true
				elif Gorge.drop(u.pos.x, u.pos.y) > 0.3 and u.lift == 0.0:
					if not air.has(u):
						print("        in the air: a %s (%s) at %s, on the way %s from %s" % [u.role, u.state, u.pos, u.path.slice(maxi(u.pi - 1, 0), u.pi + 3), was.get(u, "?")])
					air[u] = true
				if not air.has(u):
					was[u] = [u.pos, u.state, u.pi, u.path]
	Engine.time_scale = 1.0
	g.sky.speed = 0.0
	_ok(strange.size() >= 5, "%d pirates and tigers came up the mountains" % strange.size())
	_ok(air.is_empty() and over.size() >= 5, "in %.0f s of the town's own life %d of its %d people went over a bridge, and %d walked where no bridge is" % [a.clock - t0, over.size(), a.folk.size() + a.kin.size(), air.size()])

const DAY_LOOK := 240.0

static func _home(m: Node) -> void:
	print("MOUNTAINS 6. goods from the farthest mountain")
	var g: Game = m.game
	g.sky.t = 0.3
	g.recompute()
	var id := "kebun"
	var best := Vector2i(-1, -1)
	var far := 0.0
	for j in range(1, Terrain.N - 4):
		for i in range(1, Terrain.N - 4):
			if g.terrain._home.has(Vector2i(i, j)) or g.can_place(id, i, j) != "":
				continue
			var w := ReviewMoving._walk_from(g, id, i, j)
			if float(w[0]) > far and float(w[0]) < 200.0:
				far = float(w[0])
				best = Vector2i(i, j)
	_ok(best.x >= 0 and far > 15.0, "the farthest plot for a garden is at %s, %.0f s on foot from the stores" % [best, far])
	if best.x < 0:
		return
	var b := ReviewWood.built(g, id, best)
	ReviewWood.staff(g, b)
	g.recompute()
	var over := 0
	for p in Gorge.over_land(g.terrain, Vector2i(g.door(b)), Vector2i(g.door(b.drop))) if b.drop != null else PackedVector2Array():
		over += int(g.terrain.bridge.has(Vector2i(floori(p.x), floori(p.y))))
	var got := await ReviewMoving._brought(m, b, 240.0, Callable(), 12.0, 4.0)
	_ok(over >= 4 and got > 0.0, "its people carry over the bridges (%d tiles of bridge on the way) and bring home %.0f in four minutes" % [over, got])

# What the older lands were before this one came: tiles, heights and what one stands on, bridges (see _sig).
const WERE := [2694384157, 3380635147, 3021336079, 401671130, 1970699986, 2326853305, 238705040, 1889171262, 2158979302, 2001077519, 3796518490]

static func _sig(t: Terrain) -> int:
	var l := PackedInt32Array()
	for j in Terrain.N * 2:
		for i in Terrain.N * 2:
			l.append(int(round(t.walk_y(i * 0.5 + 0.25, j * 0.5 + 0.25) * 100.0)))
			l.append(int(round(t._look_h(i * 0.5 + 0.25, j * 0.5 + 0.25) * 100.0)))
	return hash([Review.land_sig(t), l, t.bridge.keys(), t._fellable.keys(), t._decks.size()])

static func _older() -> void:
	print("MOUNTAINS 7. the older lands")
	var was := Terrain.site_id
	var wild := Terrain.wild_on
	Terrain.wild_on = false
	var now: Array = []
	var other: Array = []
	for k in 11:
		Terrain.use_site(k)
		var t := Terrain.new()
		now.append(_sig(t))
		if k >= WERE.size() or now[k] != WERE[k]:
			other.append(Terrain.SITES[k]["id"])
		t.free()
	Terrain.wild_on = wild
	Terrain.use_site(was)
	_ok(other.is_empty(), "the %d older lands, their heights and their bridges are what they were%s" % [now.size(), "" if other.is_empty() else ", but not %s: %s" % [other, now]])
