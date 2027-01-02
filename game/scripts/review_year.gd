class_name ReviewYear
extends RefCounted
## --check=year: the living year (Year). Drives the kampung through more than a year of its days and proves that the
## land turns slowly and never jumps, at any pace; that the wet and the dry months are the story's own; that flowers
## come out before every feast and go after it; that they stand in nobody's way; that the rice keeps its own colours;
## that nothing of the land, the kampung or the save was touched; and that a loaded kampung looks at once as the one
## that lived to that day. Ends with "YEAR all well".

static func _at(m: Node, when: float) -> void:
	var g: Game = m.game
	g.day = int(floor(when))
	g.sky.t = fposmod(when - floor(when) + Year.TURN + 0.0005, 1.0)
	g.sky.apply(0.0)
	g.was_night = g.sky.is_night()

static func _save_of(g: Game) -> String:
	var d: Dictionary = JSON.parse_string(g.save_text())
	d.erase("time")
	return JSON.stringify(d)

static func check(m: Node) -> void:
	var g: Game = m.game
	var bad := 0
	var y: Year = m.get("year")
	if y == null:
		print("bad: the land does not know the year")
		print("YEAR 1 wrong")
		return
	var tr: Terrain = g.terrain
	var was_low := Prefs.low
	Prefs.low = false
	var speed0 := g.sky.speed
	g.sky.speed = 0.0
	g.set_process(false)
	m.set_process(false)
	y.set_process(false)

	# ---- what must not change: the land, where one may walk and build, what stands where, the save, the game's luck
	var land0 := Review.land_sig(tr)
	var walk0 := hash(tr.walk_map())
	var occ0 := hash(g.occ.keys())
	var day0 := g.day
	var t0 := g.sky.t
	var night0 := g.was_night
	var save0 := _save_of(g)
	seed(4242)
	var luck0 := [randi(), randi(), randf()]

	# ---- the shaders read it; the rice does not
	for path: String in ["res://shaders/ground.gdshader", "res://shaders/water.gdshader", "res://shaders/diorama_inc.gdshaderinc"]:
		var code := (load(path) as Shader).code if path.ends_with(".gdshader") else FileAccess.get_file_as_string(path)
		if not code.contains("season."):
			print("bad: ", path, " does not read the year")
			bad += 1
	# The shader turns what is green up to a limit, step(v_mat, limit), and the rice is marked just above it. The limit is
	# read from the shader itself: every kind of surface has to lie below it, leaves (MB.LEAF, the last kind) too, and
	# the rice alone above it.
	var ink := FileAccess.get_file_as_string("res://shaders/diorama_inc.gdshaderinc")
	var line := RegEx.create_from_string("(?m)^\\s*float leafy = .* \\* step\\(v_mat, ([0-9.]+)\\);").search_all(ink)
	var limit := float(line[0].get_string(1)) if line.size() == 1 else -1.0
	# Nothing takes a colour from the year past that limit, but the ground of a plot, which wears out into the land and has the
	# land's seasons (MB.soil): only where the shader draws trodden earth or turf and no other kind.
	var kind := RegEx.create_from_string("\\bif \\(m (==|<=|<|>=|>) ([0-9]+)")
	var here := ""
	for l: String in ink.split("\n"):
		var at := kind.search(l)
		if at != null:
			here = at.get_string(1) + at.get_string(2)
		if (l.contains("season.x") or l.contains("season.y")) and not l.strip_edges().begins_with("//") and not l.contains("leafy") \
				and not here in ["==%d" % MB.EARTH, "==%d" % MB.TURF]:
			limit = -1.0
	if MB.LEAF >= limit:
		print("bad: the leaves would not turn with the year, or the shader has no one limit for it: %.1f" % limit)
		bad += 1
	var rice := Models.mesh("rice")
	var marked := rice.get_surface_count() > 0
	for s in rice.get_surface_count():
		for uv: Vector2 in rice.surface_get_arrays(s)[Mesh.ARRAY_TEX_UV2]:
			marked = marked and uv.x > MB.LEAF + 0.5 and uv.x > limit
	if not marked or limit < 0.0:
		print("bad: the rice would change colour with the time of year: its colour must tell its growth only")
		bad += 1

	# ---- a year and a half of days, lived at two paces: quarter hours, and four times as fast
	var from := 31.0 + posmod(-g.fest.year_off, Festival.YEAR)   # the first dawn of a year
	var seen := {}     # moment (in steps of the slow pace) -> [wet, dry, bloom]
	for pace: int in [1, 4]:
		var h := pace / 96.0
		_at(m, from)
		y.refresh(true)
		var last := Vector3(y.wet, y.dry, y.bloom)
		var most := Vector3.ZERO
		var top_wet := 0.0
		var top_dry := 0.0
		var plain := 0
		var both := 0
		var n := int(45.0 * 96.0 / pace)
		for k in range(1, n + 1):
			var when := from + k * h
			_at(m, when)
			y.refresh(false)
			var now := Vector3(y.wet, y.dry, y.bloom)
			most = most.max((now - last).abs())
			last = now
			top_wet = maxf(top_wet, now.x)
			top_dry = maxf(top_dry, now.y)
			plain += 1 if now.x == 0.0 and now.y == 0.0 else 0
			both += 1 if now.x > 0.0 and now.y > 0.0 else 0
			var sent: Vector4 = y._sent   # (what Year told the shaders: a headless run has no renderer to ask)
			if absf(sent.x - now.x) > 0.001 or absf(sent.y - now.y) > 0.001 or g.sky.months.distance_to(Vector2(now.x, now.y)) > 0.001:
				print("bad: day ", when, ": the shaders or the sky were not told (", sent, " ", g.sky.months, " for ", now, ")")
				bad += 1
				break
			var key := k * pace
			if pace == 1:
				seen[key] = now
			elif seen.has(key) and ((seen[key] as Vector3) - now).abs().max_axis_index() >= 0 and ((seen[key] as Vector3) - now).length() > 0.002:
				print("bad: day ", when, ": lived four times as fast the land stands at ", now, ", not at ", seen[key])
				bad += 1
				break
			# the story's own seasons, at the middle of the day
			if k % (96 / pace) == 48 / pace:
				var s = g.story.season(g.day)
				if (s == "ne" and now.x < 0.25) or (s == "sw" and now.y < 0.25) or (s == "calm" and maxf(now.x, now.y) > 0.75):
					print("bad: day ", g.day, " is ", s, " in the story, and the land is wet ", now.x, " dry ", now.y)
					bad += 1
		# from the calm to the depth of a season takes two and a half days at the least: in a quarter of an hour of the
		# day the land may move by this much and no more
		var lim := Vector3(0.0066, 0.0066, Year.BLOOM_RATE / 96.0 + 0.0005) * pace
		print("YEAR pace x%d: most change in one step wet %.4f dry %.4f flowers %.4f (allowed %.4f, %.4f); deepest wet %.2f, dry %.2f; %d steps as it always was" % [pace, most.x, most.y, most.z, lim.x, lim.z, top_wet, top_dry, plain])
		if most.x > lim.x or most.y > lim.y or most.z > lim.z:
			print("bad: the land jumps")
			bad += 1
		if top_wet < 0.99 or top_dry < 0.99 or plain < 1 or both > 0:
			print("bad: the year should reach the wet and the dry and pass through the land as it always was between them")
			bad += 1

	# ---- flowers before every feast, gone after it: this kampung's own calendar, then a small kampung with few feasts
	var comm0 := g.comm.duplicate()
	var pop0 := g.pop
	for small: bool in [false, true]:
		if small:
			g.comm = {"melayu": 20}
			g.pop = 20
		y._feast_day = -1000
		var feasts: Array = []
		for d in range(int(from), int(from) + Festival.YEAR):
			var e = g.fest.on_day(d)
			if not e.is_empty():
				feasts.append([d, bool(e.get("major", false)), str(e["id"])])
		var gone := 0
		var came := 0
		for f: Array in feasts:
			var d := int(f[0])
			var top := 1.0 if bool(f[1]) else Year.TOP_SMALL
			var lead := Year.LEAD if bool(f[1]) else Year.LEAD_SMALL
			var early := y.at(d - lead * 0.5).z
			var dawn := y.at(float(d)).z
			var noon := y.at(d + 0.3).z
			if dawn < top - 0.001 or noon < top - 0.001 or early < top * 0.45:
				print("bad: ", f[2], " on day ", d, ": the flowers are not out for it (", early, " half way, ", dawn, " at its dawn)")
				bad += 1
			else:
				came += 1
			# after it: nothing left two days on, unless the next feast has brought its own
			var later := d + Year.HOLD + Year.FADE + 0.01
			var others := 0.0
			for o: Array in feasts + feasts.map(func(q: Array) -> Array: return [int(q[0]) + Festival.YEAR, q[1], q[2]]):
				if int(o[0]) != d:
					others = maxf(others, Year.flowering(later - float(o[0]), bool(o[1])))
			var left := y.at(later).z
			if absf(left - others) > 0.001:
				print("bad: ", f[2], " on day ", d, ": its flowers have not gone (", left, " left, ", others, " belong to other feasts)")
				bad += 1
			elif others == 0.0:
				gone += 1
		print("YEAR ", "a small kampung" if small else "this kampung", ": ", feasts.size(), " feasts in its year, flowers out for ", came, ", none left after ", gone)
		if feasts.size() < 3 or came < feasts.size() or (small and gone < 1):
			print("bad: flowers should come for every feast and be gone after it")
			bad += 1
		if small:
			# and through its year: bare, out, bare again
			var changes := 0
			var out := false
			for k in range(0, Festival.YEAR * 24):
				var b := y.at(from + k / 24.0).z > 0.0
				changes += 1 if b != out else 0
				out = b
			if changes < 2:
				print("bad: in a small kampung the flowers should come and go (", changes, " changes)")
				bad += 1
	g.comm = comm0
	g.pop = pop0
	y._feast_day = -1000

	# ---- the flowers themselves: on the eve of a feast they stand by the houses and the paths, and in nobody's way
	var eve := -1.0
	var bare := -1.0
	for k in range(0, Festival.YEAR * 8):
		var when := from + k / 8.0
		var b := y.at(when).z
		if b >= 0.99 and eve < 0.0:
			eve = when
		if b == 0.0 and bare < 0.0:
			bare = when
	if eve < 0.0:
		print("bad: no day with the flowers full out")
		bad += 1
	else:
		_at(m, eve)
		y.refresh(true)
		seed(77)
		y._sig = -1
		y._tend()
		var after := randi()
		seed(77)
		if randi() != after:
			print("bad: setting out the flowers used the game's own luck")
			bad += 1
		y.refresh(true)
		var doors: Array[Vector2] = []
		for b in g.blds:
			if b.id != "jalan" and D.B.has(b.id):
				doors.append(g.door(b))
		var wrong := 0
		var kinds := [0, 0, 0]
		for s: Array in y.spots:
			var p: Vector3 = s[0]
			var tile := Vector2i(int(floor(p.x)), int(floor(p.z)))
			kinds[int(s[1])] += 1
			if g.occ.has(tile) or not tr.walkable(tile.x, tile.y) or Terrain.water_dist(p.x, p.z) < 0.3:
				wrong += 1
			for dr in doors:
				if dr.distance_to(Vector2(p.x, p.z)) < 0.8:
					wrong += 1
		var plain_nodes := true
		for bed in y._beds:
			plain_nodes = plain_nodes and bed.get_child_count() == 0 and bed.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and bed.visible
		var sent: Vector4 = y._sent   # (what Year told the shaders: a headless run has no renderer to ask)
		print("YEAR on day ", eve, " ", y.flowers, " flowering plants stand in the kampung: ", kinds[0], " bunga raya, ", kinds[1], " bunga kertas, ", kinds[2], " kemboja (", y.weight(), " triangles in ", y._beds.size(), " batches); in the way: ", wrong)
		if y.flowers < 12 or y.flowers > Year.MAX_FLOWERS or kinds.min() < 1 or wrong > 0 or not plain_nodes or sent.z < 0.99 or y._beds.size() > 3:
			print("bad: the flowers of the feast are not as they should be")
			bad += 1
		var n_eve := y.flowers
		# the Saver setting: the very same ones in the very same places (nothing on the land changes with the setting), and no dearer than this
		var stood := y.spots.duplicate(true)
		Prefs.low = true
		y._tend()
		y.refresh(true)
		sent = y._sent   # (what Year told the shaders: a headless run has no renderer to ask)
		if y.spots != stood or y.flowers != n_eve or sent.z < 0.99 or y._beds.size() > 3 or y.weight() > 45000:
			print("bad: in the Saver setting other flowers stand on the land (%d for %d, %d triangles)" % [y.flowers, n_eve, y.weight()])
			bad += 1
		y._clear()   # ...and when the kampung is opened in that setting
		y._tend()
		if y.spots != stood:
			print("bad: opened in the Saver setting other flowers stand on the land")
			bad += 1
		Prefs.low = false
		y._tend()
		if y.flowers != n_eve:
			print("bad: the flowers do not come back the same (", y.flowers, " for ", n_eve, ")")
			bad += 1
		if bare >= 0.0:
			_at(m, bare)
			y.refresh(true)
			sent = y._sent   # (what Year told the shaders: a headless run has no renderer to ask)
			var hidden := true
			for bed in y._beds:
				hidden = hidden and not bed.visible
			if sent.z != 0.0 or not hidden:
				print("bad: day ", bare, " is no feast's, and flowers are still drawn")
				bad += 1

	# ---- nothing else was touched
	_at(m, float(day0))
	g.day = day0
	g.sky.t = t0
	g.sky.apply(0.0)
	g.was_night = night0
	y.refresh(true)
	seed(4242)
	var luck1 := [randi(), randi(), randf()]
	var same_save := _save_of(g) == save0
	print("YEAR land ", Review.land_sig(tr) == land0, ", walking ", hash(tr.walk_map()) == walk0, ", plots ", hash(g.occ.keys()) == occ0, ", save ", same_save, ", luck ", luck1 == luck0)
	if Review.land_sig(tr) != land0 or hash(tr.walk_map()) != walk0 or hash(g.occ.keys()) != occ0 or not same_save or luck1 != luck0:
		print("bad: the year changed something other than the look of the land")
		bad += 1

	# ---- the real clock over first light: the day is counted a little before the sky's clock comes round
	g.set_process(true)
	m.set_process(true)
	y.set_process(true)
	g.sky.speed = 1.0
	g.sky.t = 0.955
	g.sky.apply(0.0)
	g.was_night = true
	var d_before := g.day
	var scale0 := Engine.time_scale
	Engine.time_scale = 12.0
	for k in 3:
		await m.get_tree().process_frame
	var w0 := y._when
	var wmax := 0.0
	var back := 0
	var frames := 0
	while frames < 4000 and (g.day == d_before or g.sky.t > 0.9 or g.sky.t < 0.012):
		await m.get_tree().process_frame
		frames += 1
		wmax = maxf(wmax, absf(y._when - w0))
		back += 1 if y._when < w0 - 0.0001 else 0
		w0 = y._when
	Engine.time_scale = scale0
	print("YEAR over first light: ", frames, " frames, day ", d_before, " -> ", g.day, ", the largest step ", snappedf(wmax, 0.0001), " of a day")
	if g.day != d_before + 1 or wmax > 0.05 or back > 0:
		print("bad: the year stumbles where the day is counted (largest step ", wmax, ", backwards ", back, ")")
		bad += 1

	# ---- a loaded kampung stands at once where the one that lived to that day stood
	g.sky.speed = 0.0
	var lived_at := from + 11.3    # the land is drying, and a feast is near
	_at(m, lived_at - 2.0)
	y.refresh(true)
	for k in range(1, 2 * 96 + 1):   # live the two days up to it
		_at(m, lived_at - 2.0 + k / 96.0)
		y.refresh(false)
	y._sig = -1
	y._tend()
	y.refresh(false)
	var lived := Vector3(y.wet, y.dry, y.bloom)
	var lived_n := y.flowers
	var lived_spots := y.spots.duplicate(true)
	Game.SAVE_OFF = false
	g.settled = true
	var text := g.save_game()
	_at(m, lived_at + 16.0)   # somewhere else in the year
	y.refresh(true)
	var away := Vector3(y.wet, y.dry, y.bloom)
	for b in g.blds.duplicate():
		if b.node != null:
			b.node.queue_free()
	g.blds.clear()
	g.occ.clear()
	g.agents.clear_all()
	g.agents.folk.clear()
	var ok := g.load_game()
	Game.SAVE_OFF = true
	await m.get_tree().process_frame
	await m.get_tree().process_frame
	var loaded := Vector3(y.wet, y.dry, y.bloom)
	await m.get_tree().create_timer(Year.POLL * 2.0 + 0.5, true, false, true).timeout
	var same_spots := y.spots.size() == lived_spots.size()
	if same_spots:
		for k in lived_spots.size():
			same_spots = same_spots and (lived_spots[k][0] as Vector3).distance_to(y.spots[k][0]) < 0.01 and lived_spots[k][1] == y.spots[k][1]
	print("YEAR lived to day ", lived_at, ": ", lived, " with ", lived_n, " flowers; elsewhere ", away, "; loaded (", ok, ", ", text.length(), " letters): ", loaded, " with ", y.flowers, " flowers, in the same places: ", same_spots)
	if not ok or text == "" or (lived - loaded).length() > 0.02 or (lived - away).length() < 0.2 or lived.z <= 0.05 or y.flowers != lived_n or not same_spots:
		print("bad: a loaded kampung does not look as the one that lived to that day")
		bad += 1
	g.sky.speed = speed0
	Prefs.low = was_low
	print("YEAR all well" if bad == 0 else "YEAR %d wrong" % bad)
