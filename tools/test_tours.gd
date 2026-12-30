extends SceneTree
## The visitors' routes (game/scripts/tours.gd) fit the land they are drawn on: the landing is dry ground beside
## water deep enough for the boat, every stop can be walked to from it, and every part of every stop can be played
## (those who swim have water to swim in, those who stand have ground to stand on). Every animation and item a
## route names exists.
## Then a quarter of an hour of visitors at the place the game was started in (and on, up to an hour, until every part
## of the route has had its turn: which stops a party sees is luck): parties land, walk the route, do
## everything the route has to do, the parts of a stop going round evenly, keep to land or water as their part asks,
## and are gone when the weather turns.
## Then the Visitors' Lodge there: where it may stand, guides and what the visitors pay, a night at the lodge;
## and an afternoon outing of a kampung family to the water.
##   XDG_DATA_HOME="$(mktemp -d)" godot --headless --path game --audio-driver Dummy --script ../tools/test_tours.gd -- --fresh --site=8   (0..10)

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
	current_scene.queue_free()
	await process_frame
	await process_frame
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
	seed(int(main.arg("seed", "20261")))
	var astray := ""
	var most := 0
	var extended_outfit := false
	var ticks := 0
	# a quarter of an hour, a tenth of a second at a time; and on while something has not been done yet, an hour at most
	# (two or three grown visitors come to a stop at a time, and by luck a stop may see only two parties in a quarter of an hour)
	while ticks < 9000 or (ticks < 36000 and (ticks % 10 != 0 or not _missing(t).is_empty())):
		var k := ticks
		ticks += 1
		t.tick(0.1)
		most = maxi(most, t.parties.size())
		if k % 7 == 0:
			for p: Tours.Party in t.parties:
				for m: Tours.Guest in p.guests:
					if not m.guide and m.u.variant >= 3:
						extended_outfit = true
						_check(not m.kid and t._leisure.is_empty(), "Wide hats and packs need an adult on a dry route")
					var wd := Terrain.water_dist(m.u.pos.x, m.u.pos.y)
					if not m.wet and wd < -0.3 and not g.terrain.walkable(int(m.u.pos.x), int(m.u.pos.y)) and astray == "":   # (a ford is walked like any ground)
						astray = "somebody walks in the water at %s on the way to \"%s\"" % [m.u.pos, m.stop]
					if m.wet and m.mode == Tours.DO and m.leap < 0.0 and float(m.act.get("y", 0.0)) <= 0.0 and wd > 0.3 and astray == "" and not m.act.get("sky", false) and not m.act.get("bar", false):   # (up on a rope bridge, out on a sandbank)
						astray = "somebody swims on dry land at %s at \"%s\"" % [m.u.pos, m.stop]
	_check(astray == "", "everybody keeps to the land or the water their part asks for" if astray == "" else astray)
	if t._leisure.is_empty():
		_check(extended_outfit, "No visitors wore the new outfits on a dry route")
	_check(t.landed >= 5, "parties land one after another (%d)" % t.landed)
	_check(t.left >= 3, "and leave again when they have seen it (%d)" % t.left)
	_check(most <= int(t.route["most"]), "never more of them than the place takes (%d)" % most)
	_check(t.longest < 110.0, "nobody is long on the way to a stop (%.0f s at most)" % t.longest)
	var missing := _missing(t)
	_check(missing.is_empty(), "everything on the route was done by somebody (%d things)" % t.played.size() if missing.is_empty() else "in %d minutes nobody ever did %s" % [ticks / 600, ", ".join(missing)])
	var uneven := _uneven(t)
	_check(uneven.is_empty(), "the parts of every stop go round" if uneven.is_empty() else "the parts do not go round: %s" % ", ".join(uneven))
	# the weather turns
	t.force = -1
	for k in 2400:
		t.tick(0.1)
	_check(t.parties.is_empty(), "when the weather turns they all go back to their boat (%d parties left)" % t.parties.size())
	print("%s: %d parties landed, %d left, %d things done in %d minutes" % [id, t.landed, t.left, t.played.size(), ticks / 600])
	_lodge(g, t, id)

## What the route has to do and nobody has done yet, each with how often the parts of its stop were given out.
func _missing(t: Tours) -> Array[String]:
	var missing: Array[String] = []
	var named := {}
	for s: Dictionary in t.stops:
		for a: Dictionary in s["acts"]:
			var nm: String = String(a.get("row", "pole_boat")) if a.has("boat") and a.has("lap") else String(a["anims"][0][0]) if a.has("anims") else String(a["anim"])
			if a.get("kid", false):
				continue   # (a child's part waits for a child)
			var key := "%s/%s" % [s["id"], nm]
			if not t.played.has(key) and not named.has(key):
				named[key] = true
				missing.append("%s (its stop's parts were given out %s times)" % [key, _given(t, s)])
	return missing

## How often each part of a stop was given out, in the order of the route.
func _given(t: Tours, s: Dictionary) -> Array[int]:
	var n: Array[int] = []
	for c in (s["acts"] as Array).size():
		n.append(int(t._done.get("%s/%d" % [s["id"], c], 0)))
	return n

## The stops where one grown visitor's part was given out twice more than another: there somebody was passed over.
func _uneven(t: Tours) -> Array[String]:
	var uneven: Array[String] = []
	for s: Dictionary in t.stops:
		var given := _given(t, s)
		var grown: Array[int] = []
		for c in given.size():
			if not (s["acts"][c] as Dictionary).get("kid", false):
				grown.append(given[c])
		if not grown.is_empty() and int(grown.max()) - int(grown.min()) > 1:
			uneven.append("%s %s" % [s["id"], given])
	return uneven

## The Visitors' Lodge: it may stand near the sight of the place and nowhere else; with guides in it every party is
## met and led and pays; from level 2 a party stays the night (the fire, a sight by night, to bed, the sunrise, home).
func _lodge(g: Game, t: Tours, id: String) -> void:
	var sz := D.size(Tours.LODGE)
	var near := 0
	var wrong := 0
	var far := 0
	var at := Vector2i(-1, -1)
	var jungle := Vector2i(-1, -1)
	for j in Terrain.N:
		for i in Terrain.N:
			var why := g.can_place(Tours.LODGE, i, j)
			var by := Tours.near_sight(i, j, sz.x, sz.y)
			if why == "need_sight":
				far += 1
			if (why == "" or why == "need_sight") and (why == "") != by:
				wrong += 1
			if why == "" and (at.x < 0 or absi(i - Terrain.N / 2) + j < absi(at.x - Terrain.N / 2) + at.y):
				at = Vector2i(i, j)
			if why == "need_clear" and by and jungle.x < 0:
				jungle = Vector2i(i, j)
			if why == "" or (why == "need_clear" and by):
				near += 1
	_check(wrong == 0, "%s: a lodge may stand near the sight and nowhere else (%d plots wrong)" % [id, wrong])
	_check(near >= 12 and far >= 1, "%s: %d plots for a lodge, %d refused as too far" % [id, near, far])
	if at.x < 0 and jungle.x >= 0:   # all of it is jungle still: clear a plot, as the player would
		for dj in sz.y:
			for di in sz.x:
				g.terrain.open_land(jungle.x + di, jungle.y + dj)
		at = jungle
	_check(at.x >= 0 and g.can_place(Tours.LODGE, at.x, at.y) == "", "%s: there is a plot for the lodge" % id)
	if at.x < 0 or g.can_place(Tours.LODGE, at.x, at.y) != "":
		return
	var b := g.place(Tours.LODGE, at.x, at.y, true)
	b.lvl = 2
	b.workers = 2
	_check(t.lodge() == b and t.beds() >= 1, "%s: the lodge is open and has a room" % id)
	# a day: every party is met by a guide, and pays
	t.clear()
	t.force = 0
	g.sky.t = 0.1
	g.sky.night = 0.0
	g.sky.raining = false
	var led := 0
	var unled := 0
	var flag := true
	var astray := ""
	var seen := {}
	for k in 4200:
		t.tick(0.1)
		if g.sky.raining or g.sky.night > 0.0:   # (the test holds the sky still)
			g.sky.raining = false
			g.sky.night = 0.0
		for p: Tours.Party in t.parties:
			if not seen.has(p):
				seen[p] = true
				if p.guide != null:
					led += 1
				else:
					unled += 1
			if p.guide != null and not p.guests.has(p.guide):
				flag = false
			if k % 7 == 0:
				astray = _astray(g, p, astray)
	_check(led >= 2, "%s: the guides meet the parties at the landing (%d led, %d not)" % [id, led, unled])
	_check(flag, "%s: a guide walks with the party" % id)
	_check(astray == "", "%s: led parties keep to land and water too" % id if astray == "" else astray)
	_check(b.sold >= 10.0 and t.guided >= 4, "%s: the visitors pay (%d gold from %d visitors)" % [id, int(b.sold), t.guided])
	_check(t.guides_out() <= b.workers, "%s: no more parties led than there are guides" % id)
	# the evening: a led party stays. It is a party on its round that the lodge keeps (one that has seen everything
	# and is on its way down to the boat goes home). On a large land a round takes nearly as long as the day above, and
	# by luck every guide may be bringing a party back just now: then the day goes on until the next one is met
	var late := 0
	while late < 3000 and not _on_round(t):
		t.tick(0.1)
		late += 1
		g.sky.raining = false
		g.sky.night = 0.0
	var before := b.sold
	g.sky.t = 0.5
	g.sky.night = 0.5
	for k in 1500:
		t.tick(0.1)
		if t.staying() > 0:
			break
	_check(t.staying() >= 1 and t.staying() <= t.beds(), "%s: a party stays the night (%d staying, %d rooms)" % [id, t.staying(), t.beds()])
	var fire := false
	for k in 900:   # dusk: round the fire before the lodge
		t.tick(0.1)
		for p: Tours.Party in t.parties:
			for m: Tours.Guest in p.guests:
				if p.stay and m.mode == Tours.DO and m.stop == "lodge":
					fire = true
			if k % 7 == 0:
				astray = _astray(g, p, astray)
	_check(fire, "%s: they sit round the fire before the lodge" % id)
	g.sky.t = 0.7
	g.sky.night = 1.0
	var abed := false
	var night := t.night_stop.is_empty()
	for k in 3000:   # the night: one sight by lamplight, then to bed
		t.tick(0.1)
		var all_in := not t.parties.is_empty()
		for p: Tours.Party in t.parties:
			for m: Tours.Guest in p.guests:
				if p.stay and not t.night_stop.is_empty() and m.mode == Tours.DO and m.stop == String(t.night_stop["id"]):
					night = true
				if not p.stay or m.mode != Tours.DO or m.stop != "bed" or m.u.node.visible:
					all_in = false
			if k % 7 == 0:
				astray = _astray(g, p, astray)
		if all_in:
			abed = true
			break
	_check(night, "%s: they are shown a sight by night" % id)
	_check(abed, "%s: they go to bed in the lodge" % id)
	_check(astray == "", "%s: nobody astray by night" % id if astray == "" else astray)
	g.sky.t = 0.02
	g.sky.night = 0.2
	var dawn := t.dawn_stop.is_empty()
	for k in 3600:   # the morning: the sunrise, and home
		t.tick(0.1)
		g.sky.night = 0.0 if k > 300 else 0.2
		for p: Tours.Party in t.parties:
			for m: Tours.Guest in p.guests:
				if p.stay and not t.dawn_stop.is_empty() and m.mode == Tours.DO and m.stop == String(t.dawn_stop["id"]):
					dawn = true
			if k % 7 == 0:
				astray = _astray(g, p, astray)
		if t.staying() == 0 and k > 300:
			break
	_check(dawn, "%s: they see the day break" % id)
	_check(t.staying() == 0, "%s: and leave in the morning (%d still there)" % [id, t.staying()])
	_check(b.sold >= before + float(Tours.PAY["night"]), "%s: the night is paid for (%d gold more)" % [id, int(b.sold - before)])
	_check(astray == "", "%s: nobody astray in the morning" % id if astray == "" else astray)
	# an afternoon: a family of the kampung goes down to the water, and home again before dark
	t.clear()
	g.pop = maxi(g.pop, 12)
	g.sky.t = 0.33
	g.sky.night = 0.0
	t._local_wait = 0.0
	var out := false
	var bathed := false
	for k in 3000:
		t.tick(0.1)
		g.sky.night = 0.0
		g.sky.raining = false
		for p: Tours.Party in t.parties:
			if p.local:
				out = true
				for m: Tours.Guest in p.guests:
					bathed = bathed or m.mode == Tours.DO
			if k % 7 == 0:
				astray = _astray(g, p, astray)
	if t._leisure.is_empty():   # (the caves of Niah have no water to play in)
		_check(not out, "%s: no water on the route, no outings" % id)
	else:
		_check(out and bathed, "%s: a family of the kampung goes out to the water (%d outings)" % [id, t.outings])
	_check(astray == "", "%s: nobody astray on an outing" % id if astray == "" else astray)
	# the lodge taken down, the night come: those out with a guide go home by themselves, and the families too
	g.demolish(b)
	for k in 3000:
		t.tick(0.1)
		g.sky.night = 0.6   # (no new parties)
	_check(t.guides_out() == 0, "%s: without a lodge nobody is led (%d guides out)" % [id, t.guides_out()])
	_check(t.parties.is_empty(), "%s: by night everybody has gone home (%d parties left)" % [id, t.parties.size()])
	print("%s: lodge at %s, %d parties led, %d gold, %d stayed the night, %d outings" % [id, at, led, int(b.sold), t.stayed, t.outings])

## Is a party with a guide still on its round (not yet on its way back to the boat)?
func _on_round(t: Tours) -> bool:
	for p: Tours.Party in t.parties:
		if p.guide != null and not p.stay and p.at < p.plan.size():
			return true
	return false

func _astray(g: Game, p: Tours.Party, was: String) -> String:
	if was != "":
		return was
	for m: Tours.Guest in p.guests:
		var wd := Terrain.water_dist(m.u.pos.x, m.u.pos.y)
		if not m.wet and wd < -0.3 and not g.terrain.walkable(int(m.u.pos.x), int(m.u.pos.y)):
			return "%s walks in the water at %s on the way to \"%s\"" % ["the guide" if m.guide else "somebody", m.u.pos / Terrain.K, m.stop]
		if m.wet and m.mode == Tours.DO and m.leap < 0.0 and float(m.act.get("y", 0.0)) <= 0.0 and wd > 0.3 and not m.act.get("sky", false) and not m.act.get("bar", false):
			return "somebody swims on dry land at %s at \"%s\"" % [m.u.pos, m.stop]
	return ""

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
		var gate := Tours._v(route["gate"])
		var boat := Tours._v(route["boat"])
		var reach := Tours.reach_from(land, gate)
		_check(Tours.dry(reach, gate), "%s: the landing %s is not dry ground" % [id, route["gate"]])
		_check(Terrain.water_dist(boat.x, boat.y) < -0.3, "%s: the visitors' boat at %s is not afloat" % [id, route["boat"]])
		_check(gate.distance_to(boat) < 4.0 * Terrain.K, "%s: the boat lies far from the landing" % id)
		var dropped: Array[String] = []
		var stops := 0
		var kinds := {}
		var all_stops: Array = (route["stops"] as Array).duplicate()
		for extra: String in ["night", "dawn"]:   # what those who stay at the lodge are shown
			if route.has(extra):
				all_stops.append(route[extra])
		for s: Dictionary in all_stops:
			if not Tours.usable(reach, s, dropped).is_empty() and (route["stops"] as Array).has(s):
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
		# a Visitors' Lodge has to stand near the sight of the place: there is ground for one there
		_check(route.has("mark"), "%s: no sight for a lodge to stand near" % id)
		if route.has("mark"):
			var plots := 0
			for j in Terrain.N - 3:
				for i in Terrain.N - 3:
					var fits := Tours.near_sight(i, j, 3, 3)
					for dj in 3:
						for di in 3:
							fits = fits and (land.buildable(i + di, j + dj) or land.can_open(i + di, j + dj)) and reach.has(Vector2i(i + di, j + dj))
					if fits:
						plots += 1
			_check(plots >= 12, "%s: %d plots for a lodge near its sight" % [id, plots])
		_check(stops >= int(route["takes"][1]), "%s: %d stops, a party may want %d" % [id, stops, route["takes"][1]])
		print("%-13s %d stops, %d different things to do" % [id, stops, kinds.size()])
		land.free()
