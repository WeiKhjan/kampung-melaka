class_name ReviewTemple
extends RefCounted
## Pictures of the road to the temple and of the walk over the embers, moment by moment (TempleRoad, EmberWalk; tools,
## never in play).
##   --temple=road:shed+4:4:5:3   scene : first second : pictures : seconds between them [: zoom [: hour [: dx [: dz]]]], ...
##   scenes: road (Thaipusam), ember (Theemithi). The first second of the road may be a stop and a second there.
##   Each becomes one image, <shot>-<number>.png; --cols --cw --ch: how it is laid out; --rain=1, --low=1 (Saver),
##   --natural=1 (nothing is jumped: they come walking; the seconds count from the call), --event=1 (as the camera frames it),
##   --whole=1 (the screen as the player has it: one picture each).

const STEP := 1.0 / 20.0
const HOURS := {"road": 0.0, "ember": 0.3}
const DAYS := {"road": "thaipusam", "ember": "theemithi"}

static func run(m: Node, secs: float) -> void:
	var g: Game = m.game
	for k in int(round(secs / STEP)):
		g.fest._process(STEP)
		g.agents.tick(STEP)

static func stage(m: Node, id: String, hour := -9.0) -> Festival.Act:
	var g: Game = m.game
	var f: Festival = g.fest
	f.stop_all(true)
	f.forced = DAYS[id]
	f._day = g.day
	f._new_day()
	f._plan.clear()
	g.sky.t = float(HOURS[id]) if hour < -8.0 else hour
	f._slow = 0.0
	run(m, 0.2)
	f.snap_for = 0 if m.arg("natural") != "" else 3
	var a: Festival.Act = FestActs.road_to_temple(f) if id == "road" else EmberWalk.walk(f)
	f.run(a, "main")
	run(m, 0.3)
	f.snap_for = 0
	return a

static func strip(m: Node, spec: String, file: String) -> void:
	var g: Game = m.game
	g.set_process(false)
	g.fest.set_process(false)
	m.ui.visible = m.arg("whole") != ""
	if m.arg("low") != "":
		Prefs.low = true
	m.walk.talk_layer.modulate.a = 0.0
	if spec == "map":
		_map(m)
		return
	var list := spec.split(",")
	var last_id := ""
	var a: Festival.Act
	for k in list.size():
		var s := list[k].split(":")
		var fixed := s.size() > 5 and s[5] != ""
		if last_id != s[0] or m.arg("natural") != "" or a.over:
			a = stage(m, s[0], float(s[5]) if fixed else -9.0)
		last_id = s[0]
		if m.arg("rain") != "":
			g.sky.rain_strength = 1.0
		var tale := a as Staged.Tale
		if tale == null:
			print("TEMPLE %s: the plain scene" % list[k])
			continue
		var from := ReviewRice.second(a, s[1])
		if m.arg("natural") == "":
			g.sky.t = float(s[5]) if fixed else float(HOURS[s[0]]) + (from + 14.0) / DaySky.DAY_LEN
			tale.jump(maxf(from - 2.5, 0.0))
			run(m, minf(2.5, from))
		else:
			run(m, from)
		var walk := a as ActMarch.Way
		if walk != null and k == 0:
			var way := []
			for e: Array in walk.stops:
				way.append("%s %.1f-%.1f at %.1f" % [e[0], e[1], e[2], e[3]])
			print("TEMPLE way: %s, length %.1f, sides %s, from %s" % [", ".join(way), walk._cum[-1], str((walk as TempleRoad.Road).side), str(walk.line[0])])
		var n := int(s[2])
		var cols := mini(n, int(m.arg("cols", "4")))
		var cell := Vector2i(int(m.arg("cw", "400")), int(m.arg("ch", "360")))
		if m.arg("whole") != "":
			cell = m.get_viewport().get_texture().get_image().get_size()
		var out := Image.create(cell.x * cols, cell.y * ceili(float(n) / cols), false, Image.FORMAT_RGB8)
		for q in n:
			if q > 0:
				run(m, float(s[3]))
			if m.arg("cues") != "":
				for r: String in tale.role:
					var p := tale.part(r)
					if p != null:
						print("TEMPLE %s %.1f %s %s mode %d at %s cue %s" % [r, tale.clock, p.anim, p.u.anim, p.mode, str(p.u.pos), str((p.u.node.get_meta(&"rig") as Anim.Rig).cue)])
			m.rig.target = Vector3(a.mid.x + (float(s[6]) if s.size() > 6 else 0.0), 0, a.mid.z + (float(s[7]) if s.size() > 7 else 0.0))
			m.rig._has_goal = false
			m.rig.zoom = float(s[4]) if s.size() > 4 and s[4] != "" else 3.2
			if m.arg("event") != "":
				m.moments.eye.go(a.where, 6.0)
				for e in 40:
					m.moments.eye.tick(0.1)
				m.rig.target = m.rig._goal
				m.rig.zoom = m.moments.eye._zoom
				m.rig._has_goal = false
			m.rig.refresh()
			for e in 2 if q > 0 else 8:
				await RenderingServer.frame_post_draw
			var im: Image = m.get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			var w := minf(float(im.get_width()) / cell.x, float(im.get_height()) / cell.y)
			var size := Vector2i(cell * w)
			@warning_ignore("integer_division")
			im = im.get_region(Rect2i((im.get_size() - size) / 2, size))
			im.resize(cell.x, cell.y, Image.INTERPOLATE_LANCZOS)
			@warning_ignore("integer_division")
			out.blit_rect(im, Rect2i(Vector2i.ZERO, cell), Vector2i((q % cols) * cell.x, (q / cols) * cell.y))
		print("TEMPLE %s: clock %.1f, hour %.3f, %d people, %d props, draw calls %d" % [list[k], tale.clock, g.fest.hour(), a.parts.size(), a.props.size(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		out.save_png(file.trim_suffix(".png") + ("" if list.size() == 1 else "-%d" % k) + ".png")

## The ways to the temple that were weighed, and what can be seen of each, as text.
static func _map(m: Node) -> void:
	var f: Festival = m.game.fest
	var a := TempleRoad.road(f) as TempleRoad.Road
	if a == null:
		print("TEMPLE map: no road")
		return
	var on := {}
	for k in int(a._cum[-1] * 4.0):
		var q := a.spot(k / 4.0)
		on[Vector2i(q)] = true
	for e: Array in a.stops:
		on[Vector2i(a.spot(float(e[3])))] = str(e[0])[0]
	var to := FestActs.gate(f, "kuil")
	for j in range(int(to.y) - 13, int(to.y) + 14):
		var l := ""
		for i in range(int(to.x) - 13, int(to.x) + 14):
			var t := Vector2i(i, j)
			var c := "." if f.free_at(Vector2(i + 0.5, j + 0.5)) else ("T" if f.g.is_tree(i, j) or f.g.terrain.tile(i, j) == Terrain.JUNGLE else ("~" if f.g.terrain.tile(i, j) == Terrain.WATER else "#"))
			var h := a._behind(Vector2(i + 0.5, j + 0.5))
			if c == ".":
				c = "." if h < 0.4 else ("-" if h < 1.0 else ":")
			if on.has(t):
				c = str(on[t]) if on[t] is String else ("o" if h < 0.6 else "x")
			l += c
		print("TEMPLE map ", l)
	for k in range(int(a.stops[0][3] * 2.0) + 1, int(a._cum[-1] * 2.0)):
		var l := "TEMPLE map at %.1f:" % (k * 0.5)
		for id: String in ["water", "nuts", "shed"]:
			var e: Array = a._cost(id, k * 0.5)
			l += " %s %.1f %d" % [id, e[0], e[1]]
		print(l)
	print("TEMPLE map: %s, sides %s" % [str(a.stops), str(a.side)])

# ---------- the check: --check=templeroad ----------
static var bad: Array[String] = []
static func _ok(good: bool, what: String) -> void:
	print(("ok: " if good else "bad: ") + what)
	if not good:
		bad.append(what)

static func _say(m: Node, what: String) -> void:   # --cues=1: where to look when something is wrong
	if m.arg("cues") != "":
		print(what)

static func check(m: Node) -> void:
	bad.clear()
	var g: Game = m.game
	var f: Festival = g.fest
	var low := Prefs.low
	Prefs.low = false
	Anim.ready()
	g.sky.speed = 0.0
	g.set_process(false)
	f.set_process(false)
	if m.arg("temple") == "map":
		_map(m)
		return
	_calendar(m)
	await _road(m)
	_embers(m)
	_leaps(m)
	_few(m)
	f.stop_all(true)
	f.forced = ""
	var was := g.run
	g.run = Cabaran.from_save({"id": "rimba"})
	_ok(TempleRoad.road(f) == null and not (EmberWalk.walk(f) is Staged.Tale) and not (FestActs.road_to_temple(f) is Staged.Tale), "in a Cabaran run the two days are as they were")
	g.run = was
	f._venue.clear()
	Prefs.low = low
	g.set_process(true)
	f.set_process(true)
	if bad.is_empty():
		print("TEMPLEROAD all well")
	else:
		print("TEMPLEROAD: %d things are wrong" % bad.size())

## The calendar brings them, each at its hour.
static func _calendar(m: Node) -> void:
	var g: Game = m.game
	var f: Festival = g.fest
	for e: Array in [["thaipusam", 0.02, "temple_road"], ["theemithi", 0.32, "ember_walk"]]:
		f.stop_all(true)
		f.forced = e[0]
		f._day = g.day
		g.sky.t = e[1]
		f._new_day()
		f._slow = 0.0
		f.snap_for = 3
		run(m, 1.0)
		var n := 0
		for a: Festival.Act in f.acts:
			if a.topic == e[2] and not a.over:
				n = a.parts.size()
		_ok(n >= 6, "%s: the calendar begins it by itself, with %d people" % [e[0], n])

static func _palm_off(n: Node3D, at: Vector3) -> float:   # how far the nearer hand is from it
	return minf(Customs.palm(n, Anim.L).distance_to(at), Customs.palm(n, Anim.R).distance_to(at))

const NEVER := ["trance", "possess", "sword", "stab", "hurt", "cry"]

## Nobody is drawn here, so nobody moves their arms: they are put into their posture by hand.
static func _posed(a: Staged.Tale) -> void:
	for r: String in a.role:
		var p := a.part(r)
		if p != null:
			Anim.pose(p.u.node, p.u.anim, p.u.at, 0)

static func _road(m: Node) -> void:
	var g: Game = m.game
	var f: Festival = g.fest
	var a := stage(m, "road") as TempleRoad.Road
	_ok(a != null and a.stops.size() == 5, "there is a road to the temple, with its stops")
	if a == null:
		return
	a.jump(0.0)
	var from := a.head(0.0)
	var wall := 0
	var crush := 0
	var crowded := 0
	var steps := 0
	var washed := {}
	var drank := {}
	var givers := {}
	var cup_off := 0.0
	var cup_n := 0
	var rope_off := 0.0
	var seen := {}
	var unswept := 0
	var first_nut := -1.0
	var passed := -1.0
	var kids_load := 0
	var spun := 0.0
	var turn := a.wheels[0].rotation.x
	var till: float = a.stop("temple")[1] + TempleRoad.UP - 0.2
	while a.clock < till and not a.over:
		run(m, 0.1)
		steps += 1
		_posed(a)
		var c := a.clock
		var ch := a.chariot
		spun += absf(angle_difference(turn, a.wheels[0].rotation.x))
		turn = a.wheels[0].rotation.x
		for q: Vector3 in [Vector3(0.24, 0, 0.3), Vector3(-0.24, 0, 0.3), Vector3(0.24, 0, -0.3), Vector3(-0.24, 0, -0.3)]:
			var w := ch.transform * q
			wall += int(g.is_solid(Vector2i(floori(w.x), floori(w.z))))
		if passed < 0.0 and a.head(c) + TempleRoad.CHARIOT + 0.3 > float(a.stop("nuts")[3]) + 0.62:
			passed = c
			unswept = a.nuts.size() - a.swept
		if a.broken > 0 and first_nut < 0.0:
			first_nut = c
		for r: String in a.role:
			var p := a.part(r)
			if p == null:
				continue
			seen[p.u.anim] = true
			seen[p.anim] = true
			if a.beside.has(r) and (p.u.node.get_meta(&"rig") as Anim.Rig).age == 0:
				kids_load += int(r != "C")
			var l := ch.transform.affine_inverse() * p.u.node.position
			if absf(l.x) < 0.27 and absf(l.z) < 0.36:
				crush += 1
				_say(m, "under: %.1f %s %s mode %d at %s" % [c, r, p.anim, p.mode, str(l)])
		var all := a.role.keys()
		for i in all.size():
			for j in range(i + 1, all.size()):
				var p := a.part(all[i])
				var q := a.part(all[j])
				if p != null and q != null and p.mode == Festival.AT and q.mode == Festival.AT and p.u.pos.distance_to(q.u.pos) < 0.14:
					crowded += 1
					if m.arg("cues") != "":
						print("close: %.1f %s %s" % [c, all[i], all[j]])
		for e: Array in a.washes:
			var w := a.part(e[0])
			if w != null and w.anim == "road_wash" and c > a.when("water", float(e[2]) + 1.0) and c < a.when("water", float(e[3]) - 1.0) and w.u.pos.distance_to(a._at(e[1], "water")) < 0.6:
				washed[e[1]] = true
		for row: PassRow in a.rows:
			for run_: PassRow.Run in row.runs:
				if not run_.node.visible or run_.who.is_empty():
					continue
				var k := 0
				while k < run_.who.size() - 1 and c > run_.till[k] + 0.4:
					k += 1
				var p := a.part(run_.who[k])
				if p == null or c < run_.from[k] + 0.5 or c > run_.till[k] or p.mode != Festival.AT or a.since(run_.who[k], p.anim) < 0.6:   # (their arms come up)
					continue
				cup_n += 1
				cup_off = maxf(cup_off, _palm_off(p.u.node, run_.node.position))
				_say(m, "cup: %.1f %s %s off %.3f, cup at %s" % [c, run_.who[k], p.anim, _palm_off(p.u.node, run_.node.position), str(p.u.node.transform.affine_inverse() * run_.node.position)])
				if str(run_.who[k]).begins_with("N"):
					givers[p.u.comm] = true
				else:
					drank[run_.who[k]] = p.u.comm
		if c > 3.0 and c < float(a.stop("home")[2]):
			for r: String in ["P1", "P2", "P3", "P4"]:
				var p := a.part(r)
				if p != null:
					rope_off = maxf(rope_off, _palm_off(p.u.node, a._hand(r, 1.0 if (a.beside[r] as Vector2).y > 0.0 else -1.0)))
	_ok(a.head(a.clock) - from > 7.0 and spun > 20.0, "the chariot rolls %.1f tiles, its wheels turning (%.0f times round)" % [a.head(a.clock) - from, spun / TAU])
	_ok(wall == 0, "...and never through a house (%d of %d looks)" % [wall, steps])
	_ok(crush == 0, "nobody is under it (%d)" % crush)
	_ok(crowded < steps * 0.1, "they do not stand inside each other (%d in %d looks)" % [crowded, steps])
	_ok(rope_off < 0.09, "hands are on the ropes: %.3f off at the most" % rope_off)
	_ok(washed.size() >= 4, "water over the feet of %d who carry: %s" % [washed.size(), ", ".join(washed.keys())])
	_ok(givers.size() >= 2 and not givers.has("india") and drank.size() >= 4, "a drink from neighbours of %d communities (%s) for %d on the road: %s" % [givers.size(), ", ".join(givers.keys()), drank.size(), ", ".join(drank.keys())])
	_ok(cup_n > 100 and cup_off < 0.11, "whoever has the cup has a hand on it: %.3f off at the most (%d looks)" % [cup_off, cup_n])
	_ok(first_nut > 0.0 and passed > first_nut and unswept == 0, "the coconuts are broken at %.0f s, every piece is swept up, and at %.0f s the chariot goes by" % [first_nut, passed])
	var ill := seen.keys().filter(func(s: String) -> bool: return NEVER.any(func(n: String) -> bool: return s.contains(n)))
	_ok(ill.is_empty() and kids_load == 0, "nobody is hurt or beside themselves, and no child carries a load")
	var frames := 0
	run(m, 0.4)
	await m.get_tree().process_frame   # (what comes next is called at the end of a frame)
	run(m, 6.0)
	for k: MeshInstance3D in a.frames:
		frames += int(k.visible)
	var gone := false
	for b: Festival.Act in f.acts:
		_say(m, "act: %s %s over %s, %d people" % [b.key, b.topic, str(b.over), b.parts.size()])
	for b: Festival.Act in f.acts:
		if b.topic == "milk" or (b is Staged.Tale and b != a and b.key == "main"):
			gone = true
	_ok(frames == a.frames.size() and gone, "at the temple %d kavadi are set down, and the pots go up to the door" % frames)

static func _embers(m: Node) -> void:
	var a := stage(m, "ember") as EmberWalk.Embers
	a.jump(0.0)
	var logs := 0
	var stages := []
	var walkers := {}
	var together := 0
	var wrong := []
	var order := []
	var loud := 0
	var milk := {}
	var quick := 0.0
	var in_fire := 0
	var was := {}
	var crowded := 0
	var steps := 0
	var log_off := 0.0
	var log_n := 0
	var arm := {}
	while a.clock < a.length - 0.5 and not a.over:
		run(m, 0.1)
		steps += 1
		_posed(a)
		var c := a.clock
		logs = maxi(logs, int(a.pile.count))
		var now := "wood" if c < EmberWalk.BURNS else ("fire" if a.fire._wood.visible or c < EmberWalk.EMBERS else ("heap" if a.flat < 0.5 else ("bed" if a.heat > 0.5 else "dark")))
		if stages.is_empty() or stages[-1] != now:
			stages.append(now)
		var on := 0
		for r: String in a.role:
			var p := a.part(r)
			if p == null:
				continue
			var l := p.u.pos - a.v.at(EmberWalk.PIT.x, EmberWalk.PIT.y)
			l = l.rotated(a.v.rot)
			if absf(l.x) < ModelsTemple.BED.x and absf(l.y) < ModelsTemple.BED.y - 0.04 and c > EmberWalk.LIGHT:
				on += 1
				if not walkers.has(r):
					walkers[r] = true
					order.append(r)
				if (p.u.node.get_meta(&"rig") as Anim.Rig).age == 0 or (p.u.fem and p.u.kind != "sami") or not (r == "priest" or r.begins_with("F")):
					wrong.append(r)
					_say(m, "wrong: %.1f %s age %d fem %s at %s" % [c, r, (p.u.node.get_meta(&"rig") as Anim.Rig).age, str(p.u.fem), str(l)])
				if c < EmberWalk.WALK - 0.5:
					in_fire += 1
				if was.has(r):
					quick = maxf(quick, p.u.pos.distance_to(was[r]) / 0.1)
				if a.role.has("D1") and a.part("D1") != null and a.part("D1").u.anim.begins_with("drum"):
					loud += 1
			was[r] = p.u.pos
			if p.anim == "milk_step" and p.mode == Festival.AT and p.u.pos.distance_to(a.v.at(EmberWalk.FEET.x, EmberWalk.FEET.y)) < 0.1:
				milk[r] = true
				var h := a.part("A1")
				if h != null:
					_say(m, "arm: %.1f %s %s off %.3f, apart %.2f" % [c, r, h.anim, _palm_off(h.u.node, p.u.node.position + Vector3(0, 0.235, 0)), h.u.pos.distance_to(p.u.pos)])
				if h != null and h.anim == "road_arm" and _palm_off(h.u.node, p.u.node.position + Vector3(0, 0.235, 0)) < 0.2:
					arm[r] = true
		together = maxi(together, on)
		for run_: PassRow.Run in a.row.runs:
			for k in run_.who.size():
				if c > run_.from[k] and c < run_.till[k] and a.part(run_.who[k]) != null:
					log_n += 1
					var off := _palm_off(a.part(run_.who[k]).u.node, run_.node.position)
					log_off = maxf(log_off, off)
					if off > 0.12:
						_say(m, "log: %.1f %s off %.3f at %s" % [c, run_.who[k], off, str(a.part(run_.who[k]).u.node.transform.affine_inverse() * run_.node.position)])
		var all := a.role.keys()
		for i in all.size():
			for j in range(i + 1, all.size()):
				var p := a.part(all[i])
				var q := a.part(all[j])
				if p != null and q != null and p.mode == Festival.AT and q.mode == Festival.AT and p.u.pos.distance_to(q.u.pos) < 0.14:
					crowded += 1
					if m.arg("cues") != "":
						print("close: %.1f %s %s" % [c, all[i], all[j]])
	_ok(stages == ["wood", "fire", "heap", "bed", "dark"], "from wood to embers: %s" % ", ".join(stages))
	_ok(log_n > 50 and log_off < 0.16, "the logs go from hand to hand: %.3f off at the most (%d looks)" % [log_off, log_n])
	_ok(order.size() == a.men + 1 and order[0] == "priest", "over the embers, the priest first: %s" % ", ".join(order))
	_ok(together == 1 and in_fire == 0, "one at a time, and none before the bed is flat")
	_ok(wrong.is_empty(), "no child, and nobody who has not promised it" + ("" if wrong.is_empty() else ": " + ", ".join(wrong)))
	_ok(quick < 0.6, "nobody runs: %.2f tiles a second at the most" % quick)
	_ok(loud == 0, "the drums are still while somebody walks")
	_ok(milk.size() == order.size() and arm.size() == order.size(), "each steps into the milk (%d) and is taken by the arm (%d)" % [milk.size(), arm.size()])
	_ok(crowded < steps * 0.1, "they do not stand inside each other (%d in %d looks)" % [crowded, steps])
	var lit := 0
	for l: Staged.Row in a.lamps:
		lit += int(l.lit)
	_ok(a.heat < 0.2 and lit >= 10, "at the end the embers are dark, and %d lamps burn round them" % lit)

## Whoever opens the game in the middle finds it as it would be then.
static func _leaps(m: Node) -> void:
	var a := stage(m, "road") as TempleRoad.Road
	a.jump(a.leaves("nuts") - 2.0)
	run(m, 1.0)
	_ok(a.broken == a.nuts.size() and a.swept == a.nuts.size() and a.part("K1") != null and a.part("K1").u.pos.distance_to(a._at("K1", "nuts")) < 0.2, "opened on the way: the coconuts are swept up, the kavadi stands there")
	var b := stage(m, "ember") as EmberWalk.Embers
	b.jump(b.w0(1) + 2.0)
	run(m, 1.0)
	_ok(b.flat > 0.99 and b.heat > 0.8 and b.called and b.on_it(b.clock) == 1, "opened during the walk: the bed is flat and glows")

static func _few(m: Node) -> void:
	for id: String in ["road", "ember"]:
		var n: Array = []
		for few: bool in [false, true]:
			Prefs.low = few
			var a := stage(m, id) as Staged.Tale
			if id == "ember":
				a.jump(EmberWalk.HUSH)
			else:
				a.jump(30.0)
			run(m, 1.0)
			n.append(a.parts.size())
		Prefs.low = false
		_ok(n[1] < n[0] and n[0] <= 26, "%s: %d people, %d with Saver on" % [id, n[0], n[1]])
