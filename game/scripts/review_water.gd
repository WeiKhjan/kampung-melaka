class_name ReviewWater
extends RefCounted
## --check=waterplay (on --demo=city; --site=N for another land): play in the water (WaterPlay). There is a place for
## it at the pool under the falls and on the beach (a shallow of the river bank where the land has neither), clear of
## where boats land and people work; on a free afternoon villagers of every age come down to it in small parties,
## never more than the place holds, keep to water they can stand in, play at least four different things, and go
## home happier by the small capped amount. Nobody comes at night, in rain, a storm or a flood, in a raid, on the day
## of a funeral or in a short run; whoever is in the water then goes home. The player's own villager can play too,
## and a child there splashes back. The game's dice are not thrown for any of it.
## --pick=places: only the first part, the places.
##
## Pictures:  --water=<place>:<parts>[:<ages>]  a party at its play, for --shot (pose): place pool/beach/river, parts
##            joined by "+" (WaterPlay.PARTS, PAIRS), ages as k a e, one for each person, in the order of the parts.
##            --wstrip=<n>x<seconds>[x<cell>[x<cols>]]  frames of it side by side instead (strip), --wst=<step> from
##            the moment the first person reaches that step of the part, --wwarm=<seconds> a while later.
##            The camera, the step and the while later may follow the ages instead (<place>:<parts>:<ages>:<wcam>:<wst>:<wwarm>),
##            and several such parties, joined by ";", each get a strip of their own in one go (<picture>_1.png, _2, ...).
##            --wlate=<0..1>: the hour is set to this once the strip begins (nobody goes into the water at night by themselves).
##            --wclear=<tiles>: what is built so near the falls is taken down first (the demo town has a stall there).

static var _bad: Array = []

static func _ok(what: String, yes: bool) -> void:
	print("  %s %s" % ["ok " if yes else "BAD", what])
	if not yes:
		_bad.append(what)

static func _calm(g: Game) -> void:
	g.peace = true
	g.sky.speed = 0.0
	g.sky.raining = false
	g.sky.heavy = false
	g.sky.rain_strength = 0.0
	g.sky.next_rain = 9999.0
	g.haz.storm = 0.0
	g.haz.storm_at = -1.0
	g.fest.stop_all(true)
	g.fest.today = {}

## So many seconds of the kampung's day, the play in the water included, in steps of a twentieth of a second.
static func _run(g: Game, secs: float, each := Callable()) -> void:
	for k in int(ceil(secs / 0.05)):
		g.agents.tick(0.05)
		g.water.tick(0.05)
		if not Splash.of(g).is_processing():
			Splash.of(g).tick(0.05)
		if each.is_valid():
			each.call()

## People for a party, of the ages asked for ("kkae": two children, a grown-up, an old one), set down by the place.
## E: an old one with a walking stick; A: a grown-up who is given a good set of clothes (Outfits).
static func _people(g: Game, pl: WaterPlay.Place, ages: String, skip: Array = [], bare := false) -> Array:
	var a = g.agents
	var out: Array = []
	for k in ages.length():
		var age := WaterPlay.AGE.find(ages[k].to_lower())
		var best: Agents.Unit = null
		for l: Array in [a.kin, a.folk]:
			for u: Agents.Unit in l:
				if u.age != age or out.has(u) or skip.has(u) or u.director != null or u.led or u.gone or u.ill > 0.0 or u.home == null or not is_instance_valid(u.node):
					continue
				if (ages[k] == "E" and (u.node.get_meta(&"rig") as Anim.Rig).stick == "") or (ages[k] == "A" and not Outfits.SETS.has(Outfits.id(u.comm, u.fem, 1))):
					continue
				if bare and WaterPlay.brim(u):
					continue
				if u.role != "kin" and u.role != "villager":
					continue
				if u.togs != "" and int((Outfits.SETS.get(u.togs, {}) as Dictionary).get("grade", 0)) >= 2:
					continue
				if best == null or (u.fem != (k % 2 == 0)) and best.fem == (k % 2 == 0):
					best = u
		if best != null:
			out.append(best)
			if ages[k] == "A":
				best.garb = Outfits.id(best.comm, best.fem, 1)
				a._reskin(best, a._own_kind(best), best.garb)
	for k in out.size():
		var u: Agents.Unit = out[k]
		u.director = g.water   # (taken out of their day first, then set down)
		a._held(u)
		u.director = null
		a._held(u)
		u.pos = g.water.land_at(pl, (k - out.size() * 0.5) * 0.5) - g.water.inward(pl, 0.0) * (0.2 + 0.15 * (k % 2))
		u.path = PackedVector2Array()
		u.pi = 0
		u.state = "idle"
		u.node.visible = true
	return out

static func _ages(parts: Array) -> String:
	var s := ""
	for r: String in parts:
		if WaterPlay.PAIRS.has(r):
			s += (WaterPlay.PAIRS[r]["who"][0] as String)[0] + (WaterPlay.PAIRS[r]["who"][1] as String)[0]
		elif WaterPlay.PARTS.has(r):
			s += (WaterPlay.PARTS[r]["who"] as String)[0]
	return s

## --water=...: a party set at its play before the picture is taken.
static func pose(m: Node, spec: String) -> WaterPlay.Group:
	var g: Game = m.game
	var w = g.water
	var bits := spec.get_slice(";", 0).split(":")
	_calm(g)
	if m.arg("t") == "":
		g.sky.t = 0.43
	w.force = true
	if m.arg("wstrip") != "":
		Splash.of(g).set_process(false)
		w.set_process(false)   # (the frames are stepped by hand: nothing runs on between them)
	if m.arg("wclear") != "":   # (the big town of the demo has a stall on the pool's bank, before the camera: a picture of a kampung that has not)
		for b in g.blds.duplicate():
			if b.id != "jalan" and b.id != "istana" and Vector2(b.i + b.w() * 0.5, b.j + b.d() * 0.5).distance_to(Terrain.fall_at()) < float(m.arg("wclear")):
				print("WATER cleared away for the picture: ", b.id)
				g.demolish(b)
	w.survey()
	var pl = w.place_of(bits[0])
	if pl == null:
		print("WATER no place: ", bits[0])
		return null
	var parts: Array = Array(bits[1].split("+")) if bits.size() > 1 and bits[1] != "" else []
	var ages: String = bits[2] if bits.size() > 2 else (_ages(parts) if not parts.is_empty() else "kkae")
	var gr: WaterPlay.Group = null
	if ages != "-":
		gr = w.spawn(bits[0], _people(g, pl, ages, [], parts.any(func(r: String) -> bool: return WaterPlay.BARE_HEAD.has(r))), parts, true)
	if m.arg("at") == "":   # --wcam=mid (the usual), rock, fall, or how far along the bank
		var c = pl.at + pl.into * 0.25
		var cam: String = bits[3] if bits.size() > 3 and bits[3] != "" else m.arg("wcam", "mid")
		match cam:
			"mid": pass
			"rock": c = pl.rock + pl.rock_into * 0.15
			"fall": c = pl.under
			"who": c = Vector2.INF
			_: c = w.bank(pl, float(cam)) + w.inward(pl, float(cam)) * 0.25
		_look(m, c if c != Vector2.INF else pl.at)
	print("WATER %s at %s into %s, %d people" % [pl.kind, pl.at, pl.into, gr.mem.size() if gr != null else 0])
	if gr == null:
		return null
	var st := int(bits[4] if bits.size() > 4 and bits[4] != "" else m.arg("wst", "-1"))
	var t := 0.0
	while t < 60.0 and ((st < 0 and t < 16.0) or (st >= 0 and (gr.mem[0] as WaterPlay.Mem).st != st)):
		_run(g, 0.05)
		t += 0.05
	_run(g, float(bits[5] if bits.size() > 5 else m.arg("wwarm", "0")))
	print("WATER slots %d: %s" % [pl.slots.size(), ", ".join(gr.mem.map(func(q: WaterPlay.Mem) -> String: return "%s %s at %.2f" % [WaterPlay.AGE[q.u.age], q.role, q.a]))])
	if bits.size() > 3 and bits[3] == "who":   # (wherever the first of them is)
		_look(m, (gr.mem[0] as WaterPlay.Mem).u.pos)
	return gr

static func _look(m: Node, c: Vector2) -> void:
	m.rig._has_goal = false
	m.rig.target = Vector3(c.x, 0, c.y)
	m.rig.zoom = float(m.arg("zoom", "5.5"))
	m.rig.refresh()

## --wstrip=...: frames of the party's play side by side.
static func strip(m: Node, spec: String, path: String) -> void:
	var all: PackedStringArray = m.arg("water").split(";")
	for k in all.size():
		if k > 0:
			var seen_: Array = []
			var pl_: WaterPlay.Place = m.game.water.places[0]
			for gr: WaterPlay.Group in m.game.water.groups:
				for mm: WaterPlay.Mem in gr.mem:
					seen_.append(mm.u)
			m.game.water.clear()
			_run(m.game, 0.1)
			for u: Agents.Unit in seen_:   # (out of the next picture)
				if is_instance_valid(u.node):
					u.pos = pl_.at - pl_.into * 5.0
			pose(m, all[k])
		var b := all[k].split(":")   # (a seventh field: seconds between its frames)
		await _strip(m, spec if b.size() < 7 else "%s x%s x%s" % [spec.get_slice("x", 0), b[6], spec.get_slice("x", 2)] + ("" if spec.get_slice_count("x") < 4 else " x" + spec.get_slice("x", 3)), path if all.size() == 1 else "%s_%d.png" % [path.get_basename(), k + 1])

static func _strip(m: Node, spec: String, path: String) -> void:
	var g: Game = m.game
	var bits := spec.split("x")
	var n := int(bits[0])
	var every := float(bits[1]) if bits.size() > 1 else 0.2
	var cell := int(bits[2]) if bits.size() > 2 else 300
	var cols := int(bits[3]) if bits.size() > 3 else n
	var real := bits.size() > 4   # (...x<cols>xreal: as the clock runs, for the surf, which is drawn by the engine's own time)
	Splash.of(g).set_process(real)
	if real:
		g.water.set_process(true)
		RenderingServer.render_loop_enabled = true
	else:
		g.water.set_process(false)
		Engine.time_scale = 0.02
	if m.arg("wlate") != "":
		g.sky.t = float(m.arg("wlate"))
		g.sky.apply(0.0)
	var vp := m.get_viewport()
	var size := Vector2i(cell, cell) if cell > 0 else Vector2i(vp.get_texture().get_size())   # (cell 0: each picture whole, as on the phone)
	var out := Image.create_empty(size.x * cols, size.y * ((n + cols - 1) / cols), false, Image.FORMAT_RGB8)
	for k in n:
		if k > 0 and real:
			await m.get_tree().create_timer(every, true, false, true).timeout
		elif k > 0:
			_run(g, every)
		RenderingServer.render_loop_enabled = true
		for q in (1 if real else 2):
			await RenderingServer.frame_post_draw
		var im := vp.get_texture().get_image()
		RenderingServer.render_loop_enabled = real
		im.convert(Image.FORMAT_RGB8)
		for gr: WaterPlay.Group in g.water.groups:
			for mm: WaterPlay.Mem in gr.mem:
				print("WATER   %d: %s step %d, %.2f s, %s, %.2f from the bank, hand %s, set %s" % [k + 1, mm.role, mm.st, mm.t, mm.u.anim, WaterPlay._wd(mm.u.pos), (mm.u.node.get_meta(&"rig") as Anim.Rig).ids[0], mm.u.togs])
		out.blit_rect(im, Rect2i((im.get_size() - size) / 2, size), Vector2i(k % cols, k / cols) * size)
	out.save_png(path)
	Engine.time_scale = 1.0
	print("WATER strip ", path)

# ---------- the check ----------

## Three children at the stage for a while: who leaps, how, and what the water does.
static func _leaps(g: Game, pl: WaterPlay.Place) -> void:
	print("the stage at the %s" % pl.kind)
	var w = g.water
	w.clear()
	w.survey()
	pl = w.place_of(pl.kind)
	var who := _people(g, pl, "kkk")
	var gr = w.spawn(pl.kind, who, ["jump", "jump", "jump"], true)
	if gr == null or who.size() < 3:
		_ok("three children for it", false)
		return
	var seen := {}          # the ways they leap
	var was := {}           # how high each one's feet were
	var n := Splash.made
	var bodies := 0
	var worst := 0.0        # how far from the water's face the feet are when it splashes
	var ahead := true
	var on := 0.0           # the run-up is on the planks
	var hail := 0.0
	var near := 9.0         # two in the queue
	var most := 0
	var pairs := 0
	var apart := Vector2(9.0, 0.0)
	var off := 0
	var t := 0.0
	while t < 75.0:
		_run(g, 0.05)
		t += 0.05
		most = maxi(most, gr.mem.filter(func(q: WaterPlay.Mem) -> bool: return q.st == 2 or q.st == 3).size())
		var line: Array = pl.queue.filter(func(q: WaterPlay.Mem) -> bool: return q.t > 1.5)
		for a: WaterPlay.Mem in line:
			hail += 0.05 * float(a.u.anim in ["cheer", "clap"])
			for b: WaterPlay.Mem in line:
				if a != b:
					near = minf(near, a.u.pos.distance_to(b.u.pos))
		if pl.duo != null and pl.turn != null and pl.turn.st == 3 and pl.duo.st == 3:
			pairs += 1
			var d := pl.turn.u.pos.distance_to(pl.duo.u.pos)
			apart = Vector2(minf(apart.x, d), maxf(apart.y, d))
		for q: WaterPlay.Mem in gr.mem:
			var y := q.u.node.position.y
			if q.st == 3:
				seen[q.u.anim] = true
			if q.u.anim == "run" and q.st == 2:
				on = maxf(on, absf(y - pl.top))
			off += int(q.st in [2, 3] and absf(y - pl.top) > 0.6)
			was[q] = y
		for k in range(maxi(0, Splash.last.size() - (Splash.made - n)), Splash.last.size()):
			var e: Array = Splash.last[k]
			if int(e[3]) == Splash.BODY:
				bodies += 1
				var best := 9.0
				for q: WaterPlay.Mem in gr.mem:
					if q.u.pos.distance_to(Vector2(e[1].x, e[1].z)) < 0.05:
						best = minf(best, absf(q.u.node.position.y - Terrain.WATER_Y))
				worst = maxf(worst, best)
				var way: Vector3 = e[4]
				ahead = ahead and Vector2(way.x, way.z).dot(pl.rock_into) > 0.4
		n = Splash.made
	_ok("they leap one after another, never more than two at once: %d leaps in %.0f seconds" % [bodies, t], bodies >= 7 and most <= 2 and off == 0)
	_ok("in different ways (%s)" % ", ".join(seen.keys().filter(func(an: String) -> bool: return WaterPlay.LEAPS.has(an))), WaterPlay.LEAPS.filter(func(an: String) -> bool: return seen.has(an)).size() >= 3)
	_ok("...and two of them hand in hand, side by side all the way (%.2f to %.2f apart)" % [apart.x, apart.y], pairs > 0 and apart.x > 0.14 and apart.y < 0.26)
	_ok("the water goes up as they touch it (at most %.2f from its face) and away before them" % worst, worst < 0.14 and ahead)
	_ok("the run-up is on the planks (%.2f), those behind wait clear of each other (%.2f) and cheer (%.0f s)" % [on, near, hail], on < 0.02 and near > 0.14 and hail > 3.0)
	w.clear()
	w.survey()

static func check(m: Node) -> void:
	var g: Game = m.game
	var a = g.agents
	var w = g.water
	_bad = []
	_calm(g)
	w.set_process(false)   # (the clock is in our hand)
	Splash.of(g).set_process(false)
	w.force = true
	w._wt = 0.0   # (the surf from its beginning, not from when the engine was started)
	w.rng.seed = 20241
	w._went = {}
	g.sky.t = 0.42
	for k in 3:
		await m.get_tree().process_frame
	m.rig.target = Vector3(2, 0, 2)   # far off: nobody is being watched
	m.rig.zoom = 40.0
	m.rig.refresh()
	for k in 40:
		a.tick(0.05)
	var kids := 0
	var olds := 0
	for u: Agents.Unit in a.kin:
		kids += int(u.age == 0)
		olds += int(u.age == 2)
	print("the kampung: %d grown, %d children, %d old; %s; day %d" % [a.folk.size(), kids, olds, Terrain.site().get("id", "?"), g.day])

	print("the places")
	var t0 := Time.get_ticks_usec()
	w.survey()
	print("  (looking the land over for them took %.1f ms)" % ((Time.get_ticks_usec() - t0) / 1000.0))
	var want: Array = []
	if Terrain.fall_at().x > 0.0:
		want.append("pool")
	if Terrain.sea_beach():
		want.append("beach")
	if want.is_empty():
		want.append("river")
	var off = w._keep_off()
	for kind: String in want:
		var pl = w.place_of(kind)
		_ok("there is a %s to play at%s" % [kind, "" if pl == null else " (%.1f, %.1f), %d places along %.1f tiles of bank" % [pl.at.x, pl.at.y, pl.slots.size(), pl.half * 2.0]], pl != null)
		if pl == null:
			print("    (%d stretches of such bank; why none would do: %s)" % [(w._bank[kind] as Array).size(), w.why.get(kind, {})])
			if m.arg("map") != "":   # the land about the falls, a letter to the tile: ~ water, . grass, s sand, J jungle, c cleared, # other; capitals: built on or closed; ^ high
				var f := Terrain.fall_at()
				print("    falls at %s, foot %s, pool %s" % [f, WaterPlay.fall_foot(), Terrain._pools[0]])
				for c: Vector2 in w._bank[kind]:
					var line := "    bank (%.2f, %.2f) h %.2f: %s;" % [c.x, c.y, g.terrain.height(c.x, c.y), w._slot_ok(kind, c, off)]
					for k in 6:
						var q := WaterPlay._snap(c, 0.3 + 0.15 * k)
						line += " (%.1f,%.1f t%d h%.2f%s%s)" % [q.x, q.y, g.terrain.tile(floori(q.x), floori(q.y)), g.terrain.height(q.x, q.y), " occ" if g.occ.has(Vector2i(floori(q.x), floori(q.y))) else "", " solid" if g.grid.is_point_solid(Vector2i(floori(q.x), floori(q.y))) else ""]
					for e: Array in off:
						if (e[0] as Vector2).distance_to(c) < float(e[1]) + 0.4:
							line += " off %s r %.1f" % [e[0], e[1]]
					print(line)
				for j in range(int(f.y) - 7, int(f.y) + 9):
					var row := "    %2d " % j
					for i in range(int(f.x) - 7, int(f.x) + 9):
						var tl := g.terrain.tile(i, j)
						var ch := "~" if WaterPlay._wd(Vector2(i + 0.5, j + 0.5)) < 0.0 else ("." if tl == Terrain.GRASS else ("s" if tl == Terrain.SAND else ("j" if tl == Terrain.JUNGLE else ("c" if tl == Terrain.CLEARED else "#"))))
						if ch != "~" and (g.occ.has(Vector2i(i, j)) or g.grid.is_point_solid(Vector2i(i, j))):
							ch = "B" if g.occ.has(Vector2i(i, j)) else ch.to_upper()
						if ch != "~" and g.terrain.height(i + 0.5, j + 0.5) >= 0.2:
							ch = "^"
						row += ch
					print(row)
			continue
		var firm := true
		var clear := true
		var beds: Array = [0.0, 0.0, 0.0]
		for k in pl.slots.size():
			var base = w.bank(pl, w.slot_a(pl, k))
			var dry = w.land_at(pl, w.slot_a(pl, k))
			var good = g.terrain.walkable(floori(dry.x), floori(dry.y)) and not g.occ.has(Vector2i(floori(dry.x), floori(dry.y))) and dry.distance_to(base) < 1.4 and WaterPlay._wd(WaterPlay._snap(base, -0.3)) < -0.25
			if not good:
				print("    place %d: bank %s (%.2f), dry %s (%.2f, walkable %s, built %s), wet %s (%.2f)" % [k, base, WaterPlay._wd(base), dry, WaterPlay._wd(dry), g.terrain.walkable(floori(dry.x), floori(dry.y)), g.occ.has(Vector2i(floori(dry.x), floori(dry.y))), WaterPlay._snap(base, -0.3), WaterPlay._wd(WaterPlay._snap(base, -0.3))])
			firm = firm and good
			for q in 6:
				var p := WaterPlay._snap(base, 0.3 - 0.18 * q)
				clear = clear and a.pier_at(p) == null and not g.terrain.ferry.has(Vector2i(floori(p.x), floori(p.y))) and not g.terrain.bridge.has(Vector2i(floori(p.x), floori(p.y)))
				for b in g.blds:
					if b.id in ["jeti", "pelabuhan", "pangkalan", "tepian"] or (D.B.get(b.id, {}) as Dictionary).get("water", false):
						var r := b.cut if b.cut.has_area() else Rect2(b.i, b.j, b.w(), b.d())
						clear = clear and not r.grow(1.0).has_point(p)
			for age in 3:
				var deep := WaterPlay._snap(base, -float(WaterPlay.DEPTH[age]))
				beds[age] = maxf(beds[age], Terrain.WATER_Y - g.terrain.height(deep.x, deep.y))
		_ok("its bank is firm ground with open water before it", firm)
		_ok("no boat lands there and nobody works there: clear of piers, ferries, bridges and the buildings at the water", clear)
		# where each may go at the furthest, the water stands no higher than the waist of a child (0.11) and the chest of a grown-up (0.26)
		_ok("at the furthest a child goes the water is %.2f deep, a grown-up %.2f, an old one %.2f: all can stand" % beds, beds[0] <= 0.115 and beds[1] <= 0.26 and beds[2] <= 0.26)
		if pl.rock != Vector2.INF:
			var up: float = pl.top
			var over := 9.0
			for k in 8:
				var q = pl.rock - pl.rock_into * 0.1 * k
				over = minf(over, up - g.terrain.height(q.x, q.y))
			var foot = w._waits(pl, 0)
			_ok("a stage of planks to leap from: %.2f above the water, clear of the ground all along (%.2f), its steps and those who wait on dry land" % [up - Terrain.WATER_Y, over], up - Terrain.WATER_Y > 0.12 and up - Terrain.WATER_Y < 0.6 and over > 0.06 and WaterPlay._wd(foot) > 0.1 and WaterPlay._wd(w._waits(pl, 2)) > 0.1)
		if kind == "pool":
			_ok("its end stands at the pool's edge, and there is a place under the fall", pl.rock != Vector2.INF and absf(WaterPlay._wd(pl.rock)) < 0.25 and pl.under != Vector2.INF and WaterPlay._wd(pl.under) < -0.25)
			var land := WaterPlay._snap(pl.rock + pl.rock_into * WaterPlay.ROCK_OUT, -0.32)
			_ok("the leap from it comes down in water a child stands in", WaterPlay._wd(land) < -0.2 and WaterPlay._wd(land) >= -float(WaterPlay.DEPTH[0]) and land.distance_to(pl.rock) < 0.75)
	var mid = w.place_of(want[0])
	if mid != null:
		_ok("a place with a landing in the middle of it would not be taken", w._front(mid.kind, mid.at, [[mid.at + mid.into * 0.3, 2.5]]) == null and w._front(mid.kind, mid.at, off) != null)

	if m.arg("pick") == "places":   # (only where people play on this land: quick, for all twelve one after another)
		print("WATERPLAY places: %s" % ("all well" if _bad.is_empty() else "; ".join(_bad)))
		return

	print("a free afternoon")
	var luck := Luck._n
	var thrown := 0
	var parties := {"pool": "kkae", "beach": "kkkaae", "river": "kkae"}
	var all_roles := {}
	for kind: String in want:
		var pl = w.place_of(kind)
		if pl == null:
			continue
		w.seen = {}
		w.came = [0, 0, 0]
		w.homes = 0
		w.deepest = -9.0
		w.rings = 0
		w._joy = 0.0
		var who := _people(g, pl, parties[kind])
		var gr = w.spawn(kind, who)
		_ok("a party of %d sets out for the %s" % [who.size(), kind], gr != null and who.size() == (parties[kind] as String).length() and gr.mem.size() == who.size())
		if gr == null:
			continue
		var held := true
		var pier := false
		var full := ""   # who has something in the hand in the water
		var most := 0
		var t := 0.0
		while t < 140.0 and w.groups.has(gr):
			a.tick(0.05)
			var n0 := Luck._n
			w.tick(0.05)
			thrown += Luck._n - n0
			t += 0.05
			most = maxi(most, w.count(pl))
			for mm: WaterPlay.Mem in gr.mem:
				if mm.gone:
					continue
				held = held and mm.u.director == w and mm.u.state == "led"
				pier = pier or a.pier_at(mm.u.pos) != null
				a._dress(mm.u)   # (nobody is dressed or posed where nothing is drawn)
				Chars.pose(mm.u.node, mm.u.anim, mm.u.at)
				var has: String = (mm.u.node.get_meta(&"rig") as Anim.Rig).ids[0]
				if mm.here and WaterPlay._wd(mm.u.pos) < 0.05 and not (has in ["", "none", "bamboo_tube"]):
					full = "%s (%s)" % [has, mm.u.anim]
		var roles: Array = []
		for r: String in w.seen:
			if float(w.seen[r]) >= 2.0:
				roles.append(r)
				all_roles[r] = true
		roles.sort()
		_ok("children and grown-ups come down to the water (%d children, %d grown, %d old)" % w.came, w.came[0] >= 2 and w.came[1] + w.came[2] >= 1 and w.came[0] + w.came[1] + w.came[2] == who.size())
		_ok("they stay ours while they play, and within what the place holds (%d of %d)" % [most, w.cap(kind)], held and most <= w.cap(kind) and most == who.size())
		_ok("nobody is ever out of their depth (nearest %.2f tiles short of it)" % -w.deepest, w.deepest <= 0.001 and w.deepest > -8.0)
		_ok("nobody stands on a pier or a deck", not pier)
		_ok("nobody carries anything in the water but the bamboo tube: %s" % ("so it is" if full == "" else full), full == "")
		_ok("at least four different things are played: %s" % ", ".join(roles), roles.size() >= 4)
		_ok("the water answers: %d rings and splashes" % w.rings, w.rings >= 10)
		var home := true
		for u: Agents.Unit in who:
			home = home and u.director == null and WaterPlay._wd(u.pos) > 0.1 and absf(u.lift) < 0.001 and u.state != "led"
		_ok("after %.0f seconds they are out of the water, dry and back in their day" % t, home and not w.groups.has(gr) and t < 139.0)
		var due := minf(WaterPlay.JOY_MAX, who.size() * WaterPlay.JOY_EACH)
		_ok("each who played makes the kampung %.2f happier: %.2f for %d (never above %.1f)" % [WaterPlay.JOY_EACH, w.joy(), w.homes, WaterPlay.JOY_MAX], w.homes == who.size() and w.joy() <= due and w.joy() > due - 0.12)
	_ok("the dice of the game are not thrown for it", thrown == 0)
	print("  (dice thrown by the kampung meanwhile: %d)" % (Luck._n - luck))

	for kind: String in want:
		if w.place_of(kind) != null and w.place_of(kind).rock != Vector2.INF:
			_leaps(g, w.place_of(kind))

	print("the happiness")
	var pop_was := g.pop
	g.pop *= 3   # (a kampung with too little of everything: its happiness is not at the top, where nothing could be added)
	w._joy = 0.0
	g._refresh_needs()
	var plain := g.happy
	w._joy = 1.0
	g._refresh_needs()
	_ok("it is counted with the other small pleasures (%.1f -> %.1f)" % [plain, g.happy], plain < 98.0 and is_equal_approx(g.happy, plain + 1.0))
	g.pop = pop_was
	w._joy = 0.0
	g._refresh_needs()
	for k in 40:
		w._joy = minf(WaterPlay.JOY_MAX, w._joy + WaterPlay.JOY_EACH)
	_ok("forty who played are worth no more than %.1f" % WaterPlay.JOY_MAX, is_equal_approx(w.joy(), WaterPlay.JOY_MAX))
	w.force = true
	for k in 24:
		w.tick(DaySky.DAY_LEN / 24.0 / 4.0)
	var half = w.joy()
	for k in 80:
		w.tick(DaySky.DAY_LEN / 24.0 / 4.0)
	_ok("and it fades over a day (%.2f after a quarter of one, %.2f after one)" % [half, w.joy()], half < WaterPlay.JOY_MAX and half > 1.0 and w.joy() == 0.0)
	_ok("nothing of it goes into the save", not g.save_text().contains("water_play") and not g.save_text().contains("WaterPlay"))

	print("who comes by themselves, and how many")
	w.clear()
	w.survey()
	w.force = false
	w.eager = true
	var tally := {}
	for hour: float in [0.42, 0.515]:
		g.sky.t = hour
		for k in 60:
			a.tick(0.05)
		var over := false
		var strangers := false
		for k in 60:
			for pl: WaterPlay.Place in w.places:
				pl.wait = 0.0
			w._plan()
			for pl: WaterPlay.Place in w.places:
				over = over or w.count(pl) > w.cap(pl.kind)
		var n := 0
		var ages := [0, 0, 0]
		for gr: WaterPlay.Group in w.groups:
			for mm: WaterPlay.Mem in gr.mem:
				n += 1
				ages[mm.u.age] += 1
				strangers = strangers or mm.u.home == null or g.door(mm.u.home).distance_to(gr.place.at) > WaterPlay.REACH or (mm.u.role == "villager" and not (mm.u.work == null or a.off_hours or not g.on_shift(mm.u.work) or a.on_holiday(mm.u)))
		tally[hour] = n
		_ok("at %.2f of the day %d are on their way in %d parties (%d children, %d grown, %d old): never more than a place holds" % [hour, n, w.groups.size(), ages[0], ages[1], ages[2]], not over and n > 0)
		_ok("all of them live within a sensible walk, and none has left work for it", not strangers)
	var lows := true
	Prefs.low = true
	for pl: WaterPlay.Place in w.places:
		lows = lows and w.cap(pl.kind) == int(WaterPlay.CAP_LOW[pl.kind]) and w.cap(pl.kind) < int(WaterPlay.CAP[pl.kind])
	Prefs.low = false
	_ok("with Saver a place holds fewer", lows)
	w.eager = false
	var some := 0
	var days := 0
	var first: Agents.Unit = a.kin[0] if not a.kin.is_empty() else a.folk[0]
	var was_day := g.day
	for d in 40:
		g.day = 100 + d
		days += int(w._keen(first))
		for u: Agents.Unit in a.folk:
			some += int(w._keen(u))
	g.day = was_day
	_ok("each one only now and then: one child on %d days of 40, the grown-ups on %.0f%% of theirs" % [days, 100.0 * some / maxf(1.0, 40.0 * a.folk.size())], days > 8 and days < 34 and some > 4 * a.folk.size() and some < 26 * a.folk.size())
	w.clear()

	print("when nobody comes")
	w.eager = true
	w.survey()
	var whys := {}
	var conds: Array = ["night", "sleep", "rain", "rough", "storm", "flood", "raid", "funeral", "run"]
	for c: String in conds:
		_calm(g)
		g.sky.t = 0.45
		var run_was = g.run
		match c:
			"night": g.sky.t = 0.7
			"sleep": g.sky.t = 0.9
			"rain":
				g.sky.raining = true
				g.sky.rain_left = 60.0
			"rough": g.sky.rain_strength = 0.5   # (the rain has stopped, the sea has not yet calmed)
			"storm": g.haz.storm = 60.0
			"flood": g.haz.level = 0.3
			"raid": a.raid = {"check": true}
			"funeral": g.fest.events.now = {"kind": "funeral", "comm": "melayu", "home": "", "day": g.day}
			"run": g.run = Cabaran.make("pelabuhan")
		g.sky.apply(0.0)
		var why = w.shut()
		for k in 30:
			for pl: WaterPlay.Place in w.places:
				pl.wait = 0.0
			w._plan()
		whys[c] = why
		_ok("%s: nobody sets out (%s)" % [c, why], why != "" and w.groups.is_empty())
		match c:
			"flood": g.haz.level = 0.0
			"raid": a.raid = {}
			"funeral": g.fest.events.now = {}
			"run": g.run = run_was
	_calm(g)
	g.sky.t = 0.45
	g.sky.apply(0.0)
	_ok("and on a fair afternoon they may", w.shut() == "" and w.hour_ok())
	g.sky.t = 0.3
	var early = w.hour_ok()
	g.sky.t = 0.1
	var morning = w.hour_ok()
	g.fest.today = {"id": "check"}
	var feast = w.hour_ok()
	g.fest.today = {}
	_ok("not in the working morning, but on the morning of a feast day", not early and not morning and feast)
	w.eager = false
	w.force = true
	w.survey()
	for c: String in ["rain", "night"]:
		g.sky.t = 0.45
		g.sky.apply(0.0)
		var pl: WaterPlay.Place = w.place_of(want[0]) if w.place_of(want[0]) != null else w.places[0]
		var who := _people(g, pl, "kka")
		var gr = w.spawn(pl.kind, who)
		_run(g, 26.0)
		var wet := 0
		for k in 600:   # (those who leap from the stage are on dry land half of the time: when two of them are in)
			wet = 0
			for u: Agents.Unit in who:
				wet += int(WaterPlay._wd(u.pos) < 0.0)
			if wet >= 2:
				break
			_run(g, 0.05)
		if c == "rain":
			g.sky.raining = true
			g.sky.rain_left = 60.0
		else:
			g.sky.t = 0.56
		var t := 0.0
		while t < 40.0 and w.groups.has(gr):
			_run(g, 0.05)
			t += 0.05
		var out := true
		for u: Agents.Unit in who:
			out = out and u.director == null and WaterPlay._wd(u.pos) > 0.1
		_ok("%s: the %d in the water are out and away within %.0f seconds" % ["it begins to rain" if c == "rain" else "dusk falls", wet, t], wet >= 2 and out and t < 39.0)
		g.sky.raining = false
	g.sky.t = 0.45
	g.sky.apply(0.0)

	print("the player's own villager")
	var walk: Walk = m.walk
	for kind: String in want:
		var pl = w.place_of(kind)
		if pl == null:
			continue
		var grown: Agents.Unit = null
		var child: Agents.Unit = null
		for u: Agents.Unit in a.folk:
			if grown == null and u.director == null and u.role == "villager" and u.ill <= 0.0 and u.home != null:
				grown = u
		for u: Agents.Unit in a.kin:
			if child == null and u.director == null and u.age == 0 and u.ill <= 0.0:
				child = u
		# a child of the kampung is at play there already, with a little boat
		var mates := _people(g, pl, "k", [child])
		var gr = w.spawn(kind, mates, ["boat"], true)
		_run(g, 14.0)
		var kid: WaterPlay.Mem = gr.mem[0] if gr != null and not gr.mem.is_empty() else null
		var big := {}   # how much water, by age
		for me: Agents.Unit in [grown, child]:
			for what: String in (["splash", "jump"] if kind == "pool" else ["splash"]):
				if me == null or kid == null:
					continue
				walk.open(me)
				walk.walk()
				me.pos = g.door(me.home)
				me.lift = 0.0
				w._off_t = -9.0
				var far = w.offer(walk)
				var beside: float = kid.a + (0.7 if kid.a < 0.0 else -0.7)   # (on the other side of the child, where the stage stands on this one)
				if pl.rock != Vector2.INF and w._by_stage(pl, w.land_at(pl, beside), 0.0):
					beside = 2.0 * kid.a - beside
				me.pos = WaterPlay._snap(pl.rock - pl.rock_into * 0.5, 0.3) if what == "jump" else w.land_at(pl, beside)
				w._off_t = -9.0
				w._my_leaps = 6 - me.serial % 3   # (both with their knees up, so that their splashes can be compared)
				var here = w.offer(walk)
				var from := me.pos
				var back0 = w.backs
				var rings0 = w.rings
				walk._do("water")
				var began := walk.act == "water"
				var anims := {}
				var faced := false
				var deep := -9.0
				var high := 0.0
				var t := 0.0
				var turned := false
				while t < 40.0 and walk.act == "water":
					w.led(walk, me, 0.05)
					_run(g, 0.05)
					walk.act_t += 0.05
					t += 0.05
					anims[me.anim] = true
					deep = maxf(deep, -WaterPlay._wd(me.pos) - float(WaterPlay.DEPTH[me.age]))
					high = maxf(high, me.lift)
					faced = faced or absf(angle_difference(me.node.rotation.y, PI * 0.25)) < 0.2
					if kid.role == "back":
						var d := me.pos - kid.u.pos
						turned = turned or (kid.u.anim == "splash_at" and absf(angle_difference(kid.u.node.rotation.y, atan2(d.x, d.y))) < 0.3)
				var label := "%s %s at the %s" % ["a child" if me.age == 0 else "a grown-up", "leaps from the stage" if what == "jump" else ("runs from the wave" if w._me_what == "wave" else "splashes"), kind]
				var did := WaterPlay.LEAPS.any(func(an: String) -> bool: return anims.has(an)) and anims.has("come_up") and high > 0.1 if what == "jump" else (anims.has("splash_at") or anims.has("wave_flee"))
				_ok("%s: offered at the water and not away from it, done in %.0f seconds, and out again on dry land" % [label, t], far == "" and here == "water" and began and did and t < 39.0 and WaterPlay._wd(me.pos) > 0.1 and absf(me.lift) < 0.001 and me.pos.distance_to(from) < 0.2)
				_ok("  never out of depth, the water answers (%d rings)%s" % [w.rings - rings0, ", facing the camera" if what == "jump" else ""], deep <= 0.001 and w.rings > rings0 and (faced or what != "jump"))
				if what == "jump":
					var body: Array = Splash.last.filter(func(e: Array) -> bool: return int(e[3]) == Splash.BODY)
					big[me.age] = float(body.back()[2]) if not body.is_empty() else 0.0
					if big.size() == 2:
						_ok("  a grown-up throws up more water than a child (%.2f, %.2f)" % [big[1], big[0]], float(big[1]) > float(big[0]) * 1.2)
				if what == "splash" and w._me_what != "wave":
					_ok("  the child there turns and splashes back", w.backs == back0 + 1 and turned)
				_ok("  it reads as playing in the water on their card", true if me == null else L.t("do_splash") != "do_splash" and L.t("act_water") != "act_water")
				# the stick is moved in the middle of it: out of the water first
				me.pos = w.land_at(pl, beside)
				w._off_t = -9.0
				walk._do("water")
				for k in 70:
					w.led(walk, me, 0.05)
					_run(g, 0.05)
				var in_water := WaterPlay._wd(me.pos) < 0.1 or absf(me.lift) > 0.01
				var free_at_once = w.let_go(walk)
				var t2 := 0.0
				while t2 < 20.0 and walk.act == "water":
					if w.let_go(walk):
						walk._rise()
						break
					w.led(walk, me, 0.05)
					_run(g, 0.05)
					t2 += 0.05
				_ok("  walking off in the middle of it: %s, never left standing in the water" % ("waded out first (%.1f s)" % t2 if in_water else "from the sand at once"), in_water != free_at_once and walk.act == "" and WaterPlay._wd(me.pos) > 0.1 and absf(me.lift) < 0.001)
				walk.close()
				_run(g, 4.0)
		if kind == "beach" and child != null:
			walk.open(child)
			walk.walk()
			child.pos = w.land_at(pl, -1.0)
			child.lift = 0.0
			w._off_t = -9.0
			walk._do("water")
			var fled := false
			var down := false
			var t := 0.0
			while t < 40.0 and walk.act == "water":
				w.led(walk, child, 0.05)
				_run(g, 0.05)
				t += 0.05
				fled = fled or (child.anim == "wave_flee" and WaterPlay._wd(child.pos) > 0.15)
				down = down or WaterPlay._wd(child.pos) < 0.0
			_ok("a child on the beach runs from the wave and back after it (%.0f s)" % t, w._me_what == "wave" and fled and down and walk.act == "" and WaterPlay._wd(child.pos) > 0.1)
			walk.close()
		g.sky.t = 0.7
		g.sky.apply(0.0)
		if grown != null:
			walk.open(grown)
			walk.walk()
			grown.pos = w.land_at(pl, 0.0)
			w._off_t = -9.0
			_ok("at night it is not offered", w.offer(walk) == "")
			walk.close()
		g.sky.t = 0.45
		g.sky.apply(0.0)
		w.clear()
		w.survey()
	_ok("nobody is left in our hands", w.groups.is_empty() and a.folk.all(func(u: Agents.Unit) -> bool: return u.director != w) and a.kin.all(func(u: Agents.Unit) -> bool: return u.director != w))

	# one of a party is no more in the middle of it (a child of a house that is taken down, as Kin lets them go): the
	# others are given their new parts at half time as always, and go home when their time is up
	print("one of a party is no more")
	if not w.places.is_empty():
		_calm(g)
		g.sky.t = 0.45
		g.sky.apply(0.0)
		w.force = true
		var pl: WaterPlay.Place = w.place_of(want[0]) if w.place_of(want[0]) != null else w.places[0]
		var who := _people(g, pl, "kka")
		var gr = w.spawn(pl.kind, who)
		_ok("a party of three at the %s" % pl.kind, gr != null and who.size() == 3 and (who[0] as Agents.Unit).role == "kin")
		if gr != null and who.size() == 3:
			var t := 0.0
			while t < 40.0 and not gr.mem.all(func(mm: WaterPlay.Mem) -> bool: return mm.here):   # all three down at the water
				_run(g, 0.05)
				t += 0.05
			var whole = not gr.swapped and gr.mem.all(func(mm: WaterPlay.Mem) -> bool: return mm.here and not mm.gone)
			var lost: Agents.Unit = who[0]
			a.kith._leave_scene(lost)
			lost.gone = true
			a.kin.erase(lost)
			lost.node.free()
			_run(g, 0.5)
			whole = whole and not gr.swapped
			while t < 90.0 and w.groups.has(gr) and not gr.swapped:
				_run(g, 0.05)
				t += 0.05
			_run(g, 1.0)
			var parts: PackedStringArray = []
			var gone := 0
			for mm: WaterPlay.Mem in gr.mem:
				if mm.gone:
					gone += 1
				else:
					parts.append(mm.role)
			_ok("a child of it is no more: at half time (%.0f s) the other two are given their new parts (%s)" % [t, ", ".join(parts)], whole and gr.swapped and gone == 1 and parts.size() == 2 and not parts.has(""))
			while t < 150.0 and w.groups.has(gr):
				_run(g, 0.05)
				t += 0.05
			var home := true
			for u: Agents.Unit in who:
				if u != lost:
					home = home and u.director == null and WaterPlay._wd(u.pos) > 0.1 and absf(u.lift) < 0.001 and u.state != "led"
			_ok("and are out of the water and back in their day when their time is up (%.0f s)" % t, home and not w.groups.has(gr) and t < 149.0)
		w.clear()
		w.survey()

	print("the motions")
	var missing: PackedStringArray = []
	for an: String in WaterPlay.MINE:
		if not Anim.ANIMS.has(an):
			missing.append(an)
	for it: String in ["bamboo_tube", "sand_heap", "crab", "husk_boat"]:
		if not Anim.ITEMS.has(it):
			missing.append(it)
	_ok("all %d are there, and the things that go with them%s" % [WaterPlay.MINE.size(), "" if missing.is_empty() else ": missing " + ", ".join(missing)], missing.is_empty())
	var hands := true
	for an: String in WaterPlay.MINE:
		var items: Dictionary = Anim.ANIMS[an]["items"]
		hands = hands and not items.has("l") and (not items.has("r") or an in ["fill_tube", "bank_watch"])
	_ok("none of them needs what a hand may be holding (but for the old one who looks on, the stick across the knees)", hands and (Anim.ANIMS["bank_watch"]["items"] as Dictionary).get("r", "") == "@stick")
	print("WATERPLAY all well" if _bad.is_empty() else "WATERPLAY %d wrong: %s" % [_bad.size(), "; ".join(_bad)])
