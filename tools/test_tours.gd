extends SceneTree
## The visitors' routes (game/scripts/tours.gd) fit the land they are drawn on: the landing is dry ground beside
## water deep enough for the boat, every stop can be walked to from it, and every part of every stop can be played
## (those who swim have water to swim in, those who stand have ground to stand on). Every animation and item a
## route names exists.
## Then a quarter of an hour of visitors at the place the game was started in: parties land, walk the route, do
## everything the route has to do, keep to land or water as their part asks, and are gone when the weather turns.
##   XDG_DATA_HOME="$(mktemp -d)" godot --headless --path game --audio-driver Dummy --script ../tools/test_tours.gd -- --fresh --site=8

var failures := 0

func _check(ok: bool, what: String) -> void:
	if not ok:
		print("  FAIL  %s" % what)
		failures += 1

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var first := Terrain.site_id
	_land()
	Terrain.use_site(first)
	await _life()
	print("Tour checks finished with %d failures" % failures)
	quit(1 if failures > 0 else 0)

func _life() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	while main.ui == null or main.moments == null or main.rig.target.x == 0.0:
		await process_frame
	var g: Game = main.game
	if not g.settled:
		main.found(Terrain.site_id)
		await process_frame
	var id: String = Terrain.site()["id"]
	var t: Tours = g.tours
	t.tick(0.01)
	_check(not t.route.is_empty(), "%s has a route" % id)
	if t.route.is_empty():
		return
	t.force = 1
	seed(20261)
	var astray := ""
	var most := 0
	for k in 9000:   # a quarter of an hour, a tenth of a second at a time
		t.tick(0.1)
		most = maxi(most, t.parties.size())
		if k % 7 == 0:
			for p: Tours.Party in t.parties:
				for m: Tours.Guest in p.guests:
					var wd := Terrain.water_dist(m.u.pos.x, m.u.pos.y)
					if not m.wet and wd < -0.3 and not g.terrain.walkable(int(m.u.pos.x), int(m.u.pos.y)) and astray == "":   # (a ford is walked like any ground)
						astray = "somebody walks in the water at %s on the way to \"%s\"" % [m.u.pos, m.stop]
					if m.wet and m.mode == Tours.DO and m.leap < 0.0 and float(m.act.get("y", 0.0)) <= 0.0 and wd > 0.3 and astray == "":
						astray = "somebody swims on dry land at %s at \"%s\"" % [m.u.pos, m.stop]
	_check(astray == "", "everybody keeps to the land or the water their part asks for" if astray == "" else astray)
	_check(t.landed >= 8, "parties land one after another (%d)" % t.landed)
	_check(t.left >= 3, "and leave again when they have seen it (%d)" % t.left)
	_check(most <= int(t.route["most"]), "never more of them than the place takes (%d)" % most)
	_check(t.longest < 80.0, "nobody is long on the way to a stop (%.0f s at most)" % t.longest)
	var missing: Array[String] = []
	for s: Dictionary in t.stops:
		for a: Dictionary in s["acts"]:
			var nm: String = String(a.get("row", "pole_boat")) if a.has("boat") and a.has("lap") else String(a["anims"][0][0]) if a.has("anims") else String(a["anim"])
			if a.get("kid", false):
				continue   # (a child's part waits for a child)
			if not t.played.has("%s/%s" % [s["id"], nm]) and not missing.has("%s/%s" % [s["id"], nm]):
				missing.append("%s/%s" % [s["id"], nm])
	_check(missing.is_empty(), "everything on the route was done by somebody (%d things)" % t.played.size() if missing.is_empty() else "nobody ever did %s" % ", ".join(missing))
	# the weather turns
	t.force = -1
	for k in 2400:
		t.tick(0.1)
	_check(t.parties.is_empty(), "when the weather turns they all go back to their boat (%d parties left)" % t.parties.size())
	print("%s: %d parties landed, %d left, %d things done" % [id, t.landed, t.left, t.played.size()])

func _land() -> void:
	Anim.ready()
	AnimsStage.install()   # (the paddlers' animations come with the festivals)
	for id: String in Tours.ROUTES:
		var site := -1
		for k in Terrain.SITES.size():
			if Terrain.SITES[k]["id"] == id:
				site = k
		_check(site >= 0, "%s: no such place" % id)
		if site < 0:
			continue
		Terrain.use_site(site)
		var land := Terrain.new()
		var route: Dictionary = Tours.ROUTES[id]
		var gate := Vector2(route["gate"][0], route["gate"][1])
		var reach := Tours.reach_from(land, gate)
		_check(Tours.dry(reach, gate), "%s: the landing %s is not dry ground" % [id, route["gate"]])
		_check(Terrain.water_dist(route["boat"][0], route["boat"][1]) < -0.3, "%s: the visitors' boat at %s is not afloat" % [id, route["boat"]])
		_check(gate.distance_to(Vector2(route["boat"][0], route["boat"][1])) < 4.0, "%s: the boat lies far from the landing" % id)
		var dropped: Array[String] = []
		var stops := 0
		var kinds := {}
		for s: Dictionary in route["stops"]:
			if not Tours.usable(reach, s, dropped).is_empty():
				stops += 1
			_check(int(s["secs"]) >= 10, "%s/%s: too short a stop" % [id, s["id"]])
			for a: Dictionary in s["acts"]:
				var names: Array = [a.get("anim", "idle")]
				for e: Array in a.get("anims", []):
					names.append(e[0])
				if a.has("boat") and a.has("lap"):
					names = [a.get("row", "pole_boat")]
				if a.has("boat") and not a["boat"] is bool:
					_check(Anim.ITEMS.has(a["boat"]), "%s/%s: no boat \"%s\"" % [id, s["id"], a["boat"]])
				for nm: String in names:
					kinds[nm] = true
					_check(Anim.ANIMS.has(nm), "%s/%s: no animation \"%s\"" % [id, s["id"], nm])
				for slot: String in a.get("items", {}):
					_check(Anim.ITEMS.has(a["items"][slot]), "%s/%s: no item \"%s\"" % [id, s["id"], a["items"][slot]])
		for d in dropped:
			_check(false, "%s: the land does not allow %s" % [id, d])
		_check(stops >= int(route["takes"][1]), "%s: %d stops, a party may want %d" % [id, stops, route["takes"][1]])
		print("%-13s %d stops, %d different things to do" % [id, stops, kinds.size()])
