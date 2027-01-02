class_name ReviewFire
extends RefCounted
## Review and check of the fire watch (Hazard, Rescue): wherever it stands, no roof of the kampung is scorched, and its
## men are seen to come and to put the fire out.
##   --check=firewatch   in a new kampung (no --demo; --site=8 and --site=2: among islands). --part=levels|far|cart|ways|sites: only that part. (ways: only in a
##                       ready-made town, --demo=city; a land in pieces comes last: it is left with its boats out)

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

## The trees on the way to a house are down and so are those round it, as they would be in a kampung: a cart can get there.
static func lane(g: Game, watch: Game.Bld, b: Game.Bld) -> void:
	var a := g.door(watch)
	var pts := g.grid.get_point_path(FireCart._tile(a), FireCart._tile(g.door(b)))
	var n := 0
	for p in pts:
		for dj in range(-1, 2):
			for di in range(-1, 2):
				var t := FireCart._tile(p + Vector2(di, dj))
				if g.terrain.is_tree(t.x, t.y) or g.terrain.has_trunk(t.x, t.y):
					g.terrain.fell(t.x, t.y)
					g.cleared[t] = 1e6
					n += 1
	g.recompute()

## What a cart must never do, looked at in every frame: it, its buffalo and its shafts over a plot, a tree or water.
static func _amiss(g: Game, c: FireCart) -> String:
	var hv := FireCart._vec(c.SH)
	var left := Vector2(hv.y, -hv.x)
	var ov := FireCart._vec(c.H)
	var spots: Array[Vector2] = [c.P, c.P + ov * 0.3, c.P - ov * 0.2, c.S, (c.S + c.P) * 0.5]
	for s: float in [-1.0, 1.0]:
		for z: float in [-0.3, 0.0, 0.3]:
			spots.append(c.S + left * s * 0.22 + hv * z)
	for p in spots:
		var t := FireCart._tile(p)
		var o: Game.Bld = g.occ.get(t)
		if o == c.watch or (o != null and o.id in ["jalan", "laluan"]):
			continue
		if o != null:
			return "over %s at %s (%s)" % [o.id, t, c.name_of()]
		if g.terrain.has_trunk(t.x, t.y):
			return "through the tree at %s (%s)" % [t, c.name_of()]
		if g.grid.is_point_solid(t) or g.terrain.ferry.get(t, 0) == 1:
			return "on closed ground at %s (%s)" % [t, c.name_of()]
	return ""

static func _cart(g: Game, watch: Game.Bld) -> FireCart:
	g.haz._look_carts()
	return g.haz.carts.get(watch)

static func _ready_in_yard(g: Game, c: FireCart) -> bool:
	var ok := c != null and c.state == FireCart.YARD and c.trip == null and c.P.distance_to(c._w(FireCart.BEAST)) < 0.01 and c.driver == null
	for p: Vector2 in [c.P + FireCart._vec(c.H) * 0.42, c.S - FireCart._vec(c.SH) * FireCart.HALF, c.S]:
		ok = ok and g.occ.get(FireCart._tile(p)) == c.watch
	return ok

## The buffalo cart: to a fire a long way off and home again.
static func cart(m: Node) -> void:
	var g: Game = m.game
	calm(g)
	var watch := _watch(g)
	var huts := far_huts(g, watch)
	var b: Game.Bld = huts[0]
	for h in huts:
		if g.path_time(g.door(watch), g.door(h)) > g.path_time(g.door(watch), g.door(b)):
			b = h
	lane(g, watch, b)
	var c := _cart(g, watch)
	_ok(_ready_in_yard(g, c), "the cart stands ready in the yard, all of it on the plot")
	var tiles := _mid(b).distance_to(_mid(watch))
	var at: Array = []
	for lvl: int in [1, 2, 3]:
		watch.lvl = lvl
		g._make_node(watch)
		watch.workers = 1
		await _rest(m, 2.0)
		Sledge.ROOM_ALWAYS = true
		var see := {"people": [], "near": 9.0, "met": 0, "amiss": "", "slid": 0.0, "states": {}, "ride": 0, "far": 0.0, "over": 0.0, "last": c.S, "roll": 0.0, "jump": 0.0}
		var look := func(_act: Rescue.FireAct) -> void:
			see["states"][c.name_of()] = int(see["states"].get(c.name_of(), 0)) + 1
			var bad := _amiss(g, c)
			if bad != "" and see["amiss"] == "":
				see["amiss"] = bad
			c.rig.pose(1.0 / 60.0)
			see["slid"] = maxf(see["slid"], c.rig.slid)
			var ds := c.S.distance_to(see["last"])
			see["far"] += ds
			see["jump"] = maxf(see["jump"], ds)
			see["last"] = c.S
			if c.state == FireCart.OUT:
				see["ride"] = maxi(see["ride"], c._crew().size() + 1)
				if (see["people"] as Array).is_empty():   # three people stand in its way
					var busy: Array = c._crew().map(func(p: Festival.Part) -> Agents.Unit: return p.u)
					for u in g.agents.folk:
						if see["people"].size() < 3 and u != c.driver and not busy.has(u):
							see["people"].append([u, c._along(c.marks[c.marks.size() - 1] * (0.3 + 0.2 * see["people"].size()))])
				g.moving.give_room(c)
				var hv := FireCart._vec(c.H)
				var sv := FireCart._vec(c.SH)
				for e: Array in see["people"]:
					var u: Agents.Unit = e[0]
					if is_instance_valid(u.node) and (e[1] as Vector2).distance_to(c.P) < 1.5:
						var p := Vector2(u.node.position.x, u.node.position.z)
						see["met"] += 1
						see["near"] = minf(see["near"], minf(p.distance_to(Geometry2D.get_closest_point_to_segment(p, c.P - hv * 0.3, c.P + hv * 0.42)), p.distance_to(Geometry2D.get_closest_point_to_segment(p, c.S - sv * FireCart.HALF, c.S + sv * FireCart.HALF))))
					u.pos = e[1]
					u.node.visible = true
		var wheel: float = c.moved[0] + c.moved[1]
		var r := await burn(m, b, look)
		at.append(r["at"])
		_ok(see["states"].has("out") and see["ride"] == lvl + 2, "level %d: the cart goes, %d aboard or at its side" % [lvl, see["ride"]])
		_ok(r["woe"] == "" and not r["early"] and r["team"] > lvl and r["at"] < 20.0, "level %d: %.0f tiles off, %d men at the fire after %.1f s with %.0f of %.0f still to burn, out in %.1f s, the roof '%s'" % [lvl, tiles, r["team"], r["at"], r.get("had", 0.0), Hazard.BURN, r["burnt"], r["woe"]])
		_ok(c.state == FireCart.WAIT and c.P.distance_to(g.door(b)) < 7.0 and c.P.distance_to(g.door(b)) > 0.8, "it waits %.1f tiles from the door" % c.P.distance_to(g.door(b)))
		var t := 0.0
		Engine.time_scale = 4.0
		while t < 150.0 and c.state != FireCart.YARD:
			t += await Review._frame(m)
			look.call(null)
		Engine.time_scale = 1.0
		_ok(_ready_in_yard(g, c) and not g.fest.acts.has(r["act"]), "then it is driven home (%.0f s) and stands in its yard as before: %s" % [t, see["states"].keys()])
		Sledge.ROOM_ALWAYS = false
		_ok(see["met"] > 10 and see["near"] > 0.2, "people in its way step aside: nobody nearer than %.2f to the middle of beast and cart (%d looks)" % [see["near"], see["met"]])
		_ok(see["amiss"] == "", "never over a plot, a tree or water%s" % ("" if see["amiss"] == "" else ": " + see["amiss"]))
		_ok(see["slid"] < 0.012, "the buffalo's feet hold the ground (%.3f)" % see["slid"])
		var rolled: float = (c.moved[0] + c.moved[1] - wheel) * 0.5
		_ok(rolled > see["far"] * 0.93 and rolled < see["far"] * 1.25, "the wheels turn with the way: %.1f tiles of rim for %.1f tiles" % [rolled, see["far"]])
	_ok(at[0] > at[1] + 0.3 and at[1] > at[2] + 0.3, "a higher level is there sooner: %.1f, %.1f, %.1f s" % at)
	# what it costs: standing in its yard, and the one look over the land as it sets out
	var t0 := Time.get_ticks_usec()
	for k in 200:
		c._process(1.0 / 60.0)
	var t1 := Time.get_ticks_usec()
	FireCart.land(g)
	var t2 := Time.get_ticks_usec()
	var near := [0, 0]   # meshes, triangles: cart and buffalo near by
	for n: MeshInstance3D in c.find_children("*", "MeshInstance3D", true, false):
		if n.mesh != null and n != c.far:
			near[0] += n.mesh.get_surface_count()
			near[1] += n.mesh.get_faces().size() / 3
	print("FIREWATCH drawn: cart and buffalo near by %d pieces, %d triangles; from farther off the buffalo is one piece of %d" % [near[0], near[1], c.far.mesh.get_faces().size() / 3])
	print("FIREWATCH cost: the cart in its yard %.3f ms a frame (drawn near by), the land looked over once %.1f ms" % [(t1 - t0) / 200000.0, (t2 - t1) / 1000.0])
	# one cart to a watch, and nothing of it left behind
	await _rest(m, 25.0)
	_ok(g.fest.pool.is_empty() and g.fest.leaving.size() < 8 and g.fest.act("fire_cart") == null, "the crew has gone its way (%d waiting, %d leaving)" % [g.fest.pool.size(), g.fest.leaving.size()])
	for how: String in ["a second fire", "the watch is moved", "the house is pulled down", "the game is loaded", "the watch is pulled down"]:
		g.haz.strike(b)
		var f: Hazard.Fire = g.haz.fires[0]
		await _rest(m, 5.0)
		var was := c.state
		match how:
			"a second fire":
				g.haz.strike(huts[0] if huts[0] != b else huts[1])
				var two := g.haz.fires[1].act as Rescue.FireAct
				await _rest(m, 1.0)
				_ok(was == FireCart.OUT and c.fire == f and two.team.filter(func(p: Festival.Part) -> bool: return p.extra != "").all(func(p: Festival.Part) -> bool: return p.mode == Festival.GO) and g.haz.carts.size() == 1, "%s while it is out: there is the one cart, and that crew runs" % how)
			"the watch is moved":
				var to := Vector2i(-1, -1)
				for j in range(watch.j - 8, watch.j + 9):
					for i in range(watch.i - 8, watch.i + 9):
						if to.x < 0 and absi(i - watch.i) + absi(j - watch.j) > 5 and g.can_place("bomba", i, j, watch) == "":
							to = Vector2i(i, j)
				_ok(to.x >= 0 and g.move(watch, to.x, to.y), "the watch is moved")
			"the house is pulled down":
				g.demolish(b)
			"the game is loaded":
				var spot := [Vector2i(watch.i, watch.j), Vector2i(b.i, b.j)]
				var off := Game.SAVE_OFF
				Game.SAVE_OFF = false
				g.settled = true
				var text := g.save_game()
				g.works.clear()   # as when the game starts
				for o in g.blds.duplicate():
					if o.node != null:
						o.node.queue_free()
				g.blds.clear()
				g.occ.clear()
				g.agents.clear_all()
				g.agents.folk.clear()
				var back := g.load_game()
				_ok(was == FireCart.OUT and text != "" and not text.contains("cart") and back, "the game is saved while it is out, without a word of it, and loaded")
				Game.SAVE_OFF = off
				m.playing = true
				await _rest(m, 1.0)
				watch = g.occ[spot[0]]
				watch.workers = 1
				b = g.occ[spot[1]]
				huts = far_huts(g, watch)
				_ok(not is_instance_valid(c) and g.haz.carts.size() == 1 and g.fest.act("fire_cart") == null, "nothing of the old cart is left, and there is one")
				c = _cart(g, watch)
			"the watch is pulled down":
				g.demolish(watch)
				await _rest(m, 1.0)
				_ok(g.haz.carts.is_empty() and not is_instance_valid(c) and g.fest.act("fire_cart") == null, "%s while it is out: no cart is left" % how)
				break
		var t := 0.0
		while t < 170.0 and (c.state != FireCart.YARD or not g.haz.fires.is_empty()):
			await _rest(m, 1.0)
			t += 1.0
		_ok(_ready_in_yard(g, c), "%s while it is out: after %.0f s it stands in the yard" % [how, t])
		if how == "the house is pulled down":
			b = huts[0] if huts[0] != b else huts[1]
			lane(g, watch, b)
		b.woe = ""
		await _rest(m, 12.0)
	for h in huts:
		if g.blds.has(h):
			h.woe = ""
			g.demolish(h)

static func _shot(m: Node, name_: String, at: Vector2, zoom: float) -> void:
	m.rig.zoom = zoom
	m.rig.target = Vector3(at.x, 0, at.y)
	m.rig.refresh()
	await Review._frame(m)
	RenderingServer.render_loop_enabled = true
	for k in 3:
		await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png(str(m.arg("shot")).replace(".png", "_%s.png" % name_))
	RenderingServer.render_loop_enabled = false   # (between two pictures nothing is drawn: a virtual screen is slow)

## Pictures, on a screen, in a ready-made kampung (--demo=town --lvl=1..3, --wet=1: in the rain): the yard, off, on the way, at the fire, going home.
static func pose(m: Node) -> void:
	var g: Game = m.game
	calm(g)
	g.sky.t = 0.2
	var heart := Vector2(g.find("istana").i, g.find("istana").j)
	var plot := Vector2i(-1, -1)
	var far_ := 1e9
	for j in Terrain.N - 8:
		for i in Terrain.N - 8:
			if Vector2(i, j).distance_to(heart) < far_ and g.can_place("bomba", i, j) == "":
				var clear := true   # (nothing that would hide it from the camera)
				for q in 49:
					var t := Vector2i(i + q % 7, j + q / 7)
					clear = clear and not g.terrain.is_tree(t.x, t.y) and (not g.occ.has(t) or g.occ[t].id == "jalan")
				if clear:
					far_ = Vector2(i, j).distance_to(heart)
					plot = Vector2i(i, j)
	var watch := ReviewWood.built(g, "bomba", plot, maxi(1, int(m.arg("lvl"))))
	watch.workers = 1
	m.ui.visible = false
	var c := _cart(g, watch)
	var b: Game.Bld = null
	var land := FireCart.land(g)
	for h in g.blds:
		if g.haz.can_burn(h) and h.id == "rumah":
			var r := c._way_to(g.fest.of(h), land)
			if r.size() > 6 and (b == null or r.size() > int(b.get_meta("way"))):
				h.set_meta("way", r.size())
				b = h
	for k in 60:
		await Review._frame(m)
	await _shot(m, "yard", _mid(watch), 3.0)
	await _shot(m, "yard2", _mid(watch), 7.0)
	if m.arg("wet") != "":
		g.sky.raining = true
		g.sky.rain_left = 600.0
		g.sky._peak = g.sky.STORM
		for k in 600:
			await Review._frame(m)
	g.haz.strike(b)
	var f: Hazard.Fire = g.haz.fires[0]
	var act := f.act as Rescue.FireAct
	for e: Array in [["climb", FireCart.BOARD, 0.5, 3.0], ["off", FireCart.OUT, 0.5, 3.5], ["way", FireCart.OUT, 1.7, 3.0], ["road", FireCart.OUT, 2.6, 8.0], ["down", FireCart.GET_DOWN, 0.2, 3.5], ["fire", FireCart.WAIT, 4.0, 5.0], ["wide", FireCart.WAIT, 6.0, 9.0], ["turn", FireCart.TURN, 1.2, 4.0], ["home", FireCart.BACK, 2.5, 3.5], ["back", FireCart.BACK_IN, 1.0, 3.5]]:
		var t := 0.0
		while t < 90.0 and not (c.state == e[1] and c.t >= e[2]) and c.state <= e[1]:
			t += await Review._frame(m)
		print("FIREPOSE %s: %s %.1f s, at %s, %.1f tiles a second" % [e[0], c.name_of(), c.t, c.P, c.vel])
		await _shot(m, e[0], c.P.lerp(_mid(b), 0.45) if e[0] in ["fire", "wide", "down"] else (c.P + c.S) * 0.5, e[3])
	print("FIREPOSE done")

## Every house of a big town, from fire watches in several places: the way there, the turn, the way home and into the
## yard, as the cart would go them. (Only the cart: nobody is called, nothing burns.)
static func ways(m: Node) -> void:
	var g: Game = m.game
	var n := 0
	var none := 0
	var narrow := 0
	var wrong := {}
	var longest := 0.0
	for spot: Vector2i in [Vector2i(20, 20), Vector2i(44, 20), Vector2i(20, 44), Vector2i(44, 44), Vector2i(32, 32)]:
		var watch := Demo.put_near(g, "bomba", spot)
		if watch == null:
			continue
		var c := _cart(g, watch)
		var open := FireCart.land(g)
		for b: Game.Bld in g.blds.duplicate():
			if not g.haz.can_burn(b):
				continue
			var way := c._way_to(g.fest.of(b), open)
			if way.is_empty():
				none += 1
				continue
			if FireCart._length(way) < FireCart.FAR_FROM - FireCart.ROOM:
				continue
			n += 1
			longest = maxf(longest, FireCart._length(way))
			c.park()
			way.insert(0, c.P)
			c._set_route(way, open)
			var bad := ""
			var k := 0
			c.state = FireCart.OUT
			while k < 3000 and not c._go(1.0 / 30.0, 4.0):
				k += 1
				bad = _amiss(g, c) if bad == "" else bad
			c._begin_home()
			while c.state == FireCart.TURN and not c._turning(1.0 / 30.0):
				c.t += 1.0 / 30.0
				k += 1
				bad = _amiss(g, c) if bad == "" else bad
			if c.state == FireCart.TURN:
				c._enter(FireCart.BACK)
				while k < 6000 and not c._go(1.0 / 30.0, 1.5):
					k += 1
					bad = _amiss(g, c) if bad == "" else bad
				var tight := c._turn_to(c._w(FireCart.GATE), c._outward()) >= 1.0
				narrow += 1 if tight else 0
				c._enter(FireCart.GATE_TURN)
				while not tight and not c._turning(1.0 / 30.0):
					c.t += 1.0 / 30.0
					bad = _amiss(g, c) if bad == "" else bad
			if k >= 3000:
				bad = "it never came"
			if bad != "":
				wrong[bad] = int(wrong.get(bad, 0)) + 1
			c.park()
		g.demolish(watch)
		g.haz._look_carts()
	print("FIREWATCH ways: %d there and back (the longest %.0f tiles), %d houses no cart gets near, %d times no room to turn before the gate; amiss: %s" % [n, longest, none, narrow, wrong])
	_ok(n > 40 and wrong.is_empty(), "in a big town the cart goes to every far house and home again without touching anything")

static func check(m: Node) -> void:
	_bad = 0
	m.playing = true   # (only then does anybody take their part in a scene)
	var part: String = m.arg("part")
	if part == "pose":
		await pose(m)
		return
	if part in ["", "levels"]:
		await levels(m)
		var ui: UI = m.ui
		ui.start_place("bomba")
		_ok(ui.placing.get("id", "") == "bomba" and not ui.ghost.has_node("Reach") and BuildCard.reach("bomba") == 0.0 and BuildCard.reach("perigi") > 0.0, "a fire watch in hand draws no ring round itself; a well still does")
		ui.cancel_place()
	if part in ["", "far"]:
		await far(m)
	if part in ["", "cart"]:
		await cart(m)
	if part == "ways" or (part == "" and m.arg("demo") != ""):
		calm(m.game)
		ways(m)
	if part in ["", "sites"]:
		for k: int in PLACES:
			var g: Game = m.game
			var watch := _watch(g)
			g.haz.strike(far_huts(g, watch)[0])
			await _rest(m, 4.0)
			var old: Array = g.haz.carts.values()
			g.settled = false
			_ok(await m.found(k), "a new kampung at place %d" % k)
			await Review._frame(m)
			_ok(g.haz.carts.is_empty() and old.all(func(c: Variant) -> bool: return not is_instance_valid(c) or (c as Node).is_queued_for_deletion()) and g.fest.act("fire_cart") == null, "nothing of the old kampung's cart is left")
			m.playing = true
			await far(m)
	print("FIREWATCH all well" if _bad == 0 else "FIREWATCH %d wrong" % _bad)
