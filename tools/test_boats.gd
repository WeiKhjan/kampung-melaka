extends SceneTree
## The land of many rivers: a far bank cannot be built on until a boat landing joins it, and then people are poled across.
##   XDG_DATA_HOME="$(mktemp -d)" godot --headless --path game --audio-driver Dummy --script ../tools/test_boats.gd -- --fresh --site=6

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		failures += 1

func _run() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	while main.ui == null or main.moments == null or main.rig.target.x == 0.0:
		await process_frame
	var g: Game = main.game
	if not g.settled:
		main.found(Terrain.site_id)
		await process_frame
	_check(Terrain.boats(), "this is a place where people cross by boat (%s)" % Terrain.site()["id"])
	var ist := g.find("istana")
	_check(ist != null and g.reachable(ist.i - 1, ist.j), "the palace yard can be reached")
	# a free building plot on a bank nobody can get to
	var far := Vector2i(-1, -1)
	var count := 0
	for j in Terrain.N:
		for i in Terrain.N:
			if g.terrain.buildable(i, j) and not g.reachable(i, j):
				count += 1
				if far.x < 0 and g.can_place("rumah", i, j) == "need_boat":
					far = Vector2i(i, j)
	_check(count > 200, "much of the land lies across the water (%d tiles)" % count)
	_check(far.x >= 0, "a house on a far bank is refused for want of a boat")
	_check(g.can_place("rumah", ist.i - 3, ist.j + 1) in ["", "cant_place"], "a house by the palace is not")
	# the first landing has to stand where people are; the second may stand across the water
	var first := Vector2i(-1, -1)
	var other := Vector2i(-1, -1)
	for j in Terrain.N:
		for i in Terrain.N:
			var why := g.can_place("pangkalan", i, j)
			if why == "" and first.x < 0:
				first = Vector2i(i, j)
			if why == "need_boat" and other.x < 0:
				other = Vector2i(i, j)
	_check(first.x >= 0 and g.reachable(first.x, first.y), "the first landing can stand on the home bank")
	_check(other.x >= 0, "and not yet on a far one")
	g.res["kayu"] = 500.0
	var built := Demo.landings(g, 2, false)
	_check(built == 2 and g.piers.size() == 2, "two landings are put down (%d)" % built)
	_check(not g.terrain.ferry.is_empty(), "a lane of water joins them (%d tiles)" % g.terrain.ferry.size())
	_check(g.works.jobs.size() == 2, "the villagers have to build them")
	var a := g.piers[0]
	var b := g.piers[1]
	if g.reachable(b.i, b.j) and not g.reachable(a.i, a.j):
		a = g.piers[1]
		b = g.piers[0]
	_check(g.reachable(b.i, b.j), "the far landing can be reached now, for its builders")
	var gained := 0
	for j in Terrain.N:
		for i in Terrain.N:
			if g.terrain.buildable(i, j) and not g.reachable(i, j):
				gained += 1
	_check(gained < count - 20, "and the land behind it (%d tiles still out of reach)" % gained)
	if other.x >= 0:
		if g.occ.has(other):   # (the far landing was put on that very spot: any other spot out of reach will do)
			for j in Terrain.N:
				for i in Terrain.N:
					if g.occ.has(other) and not g.reachable(i, j) and g.can_place("pangkalan", i, j) == "":
						other = Vector2i(i, j)
		_check(g.can_place("pangkalan", other.x, other.y) == "", "a further landing may stand on any bank")
	# somebody crosses: by the lane, in a boat, and faster than on foot
	g.recompute()
	var u: Agents.Unit = g.agents.folk[0]
	u.pos = g.door(ist)
	var dest := Vector2(-1, -1)
	for r in range(2, 7):
		for dj in range(-r, r + 1):
			for di in range(-r, r + 1):
				var t := Vector2i(b.i + di, b.j + dj)
				if dest.x < 0 and g.terrain.buildable(t.x, t.y) and not g.occ.has(t) and g.reachable(t.x, t.y) and Terrain.water_dist(t.x + 0.5, t.y + 0.5) > 1.0:
					var pts := g.grid.get_point_path(g.agents._tile(u.pos), t)
					var wet := 0
					for p in pts:
						wet += 1 if g.terrain.ferry.has(Vector2i(int(p.x), int(p.y))) else 0
					if wet > 0:
						dest = Vector2(t.x + 0.5, t.y + 0.5)
	_check(dest.x >= 0, "the way from the palace to the far bank leads over the lane")
	if dest.x >= 0:
		g.agents.go(u, dest, true)
		var afloat := 0
		var waded := 0
		var steps := 0
		while not g.agents.step(u, 0.05) and steps < 6000:
			steps += 1
			if g.agents._afloat(u):
				afloat += 1
			elif Terrain.water_dist(u.pos.x, u.pos.y) < -0.2 and g.agents.pier_at(u.pos) == null and not g.occ.has(g.agents._tile(u.pos)):
				waded += 1
		_check(u.pos.distance_to(dest) < 0.6, "a villager gets there (%d steps)" % steps)
		_check(afloat > 10, "in a boat for part of the way (%d steps)" % afloat)
		_check(waded == 0, "and never wading (%d steps)" % waded)
	# the landings stand: nothing changes for the lanes; one is pulled down: the far bank is cut off again
	for j in g.works.jobs.duplicate():
		g.works._drop(j)
		g._stand(j.b, false)
	_check(g.blds.has(a) and g.blds.has(b), "the landings stand")
	g.demolish(b)
	_check(g.piers.size() == 1 and g.terrain.ferry.size() <= 2, "one pulled down: no lane any more")
	_check(far.x >= 0 and g.can_place("rumah", far.x, far.y) == "need_boat", "and the far bank is out of reach again")
	print("boats: %d failed" % failures)
	quit(1 if failures > 0 else 0)
