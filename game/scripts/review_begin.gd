class_name ReviewBegin
extends RefCounted
## Pictures of the small beginnings (Beginnings, HillDays; tools, never in play), and their check.
##   --begin=bath:river+16:8:2:2.2     scene : first second (or stop+seconds) : pictures : seconds between them [: zoom [: hour [: dx [: dz]]]], ...
##   scenes: bath, pun, bird, bird_home, sowing, yarn; ears: one of the Iban in the ripe field, with the knife in the palm
##   Each becomes one image, <shot>-<number>.png; --cols --cw --ch: how it is laid out; --low=1: Saver; --says=1: with what people say.
##   --check=begin: plays every one of them from the first second to the last and holds it to what it promises.

const STEP := 1.0 / 20.0
const HOURS := {"bath": 0.01, "pun": 0.22, "bird": 0.02, "bird_home": 0.02, "sowing": 0.12, "yarn": 0.21}
const TOPIC := {"bath": "bath_iban", "pun": "padi_pun", "bird": "bird_day", "bird_home": "bird_home", "sowing": "sowing", "yarn": "yarn_tread"}

static func make(f: Festival, id: String) -> Festival.Act:
	var a: Festival.Act = null
	match id:
		"bath": a = Beginnings.bath(f)
		"pun": a = Beginnings.pun(f)
		"sowing": a = HillDays.sowing(f)
		"yarn": a = HillDays.yarn(f)
		"bird", "bird_home":
			var day := f.g.day
			f.g.day = 4
			while HillDays.good_day(f.g.day) != (id == "bird"):
				f.g.day += Beginnings.EVERY
			a = HillDays.bird(f)
			f.g.day = day
	return Festival.about(a, TOPIC[id]) if a != null else null

static func run(m: Node, secs: float) -> void:
	var g: Game = m.game
	for k in maxi(1, int(round(secs / STEP))):
		g.fest._process(STEP)
		g.agents.tick(STEP)

static func stage(m: Node, id: String, hour := -9.0) -> Festival.Act:
	var g: Game = m.game
	var f: Festival = g.fest
	f.stop_all(true)
	Staged.Remains.sweep(m.get_tree())
	f.forced = ""
	f.today = {}
	f.tomorrow = {}
	f.events.now = {}
	f._day = g.day
	f._venue.clear()
	f._plan.clear()
	g.sky.t = float(HOURS[id]) if hour < -8.0 else hour
	f._slow = 0.0
	run(m, 0.2)
	f._plan.clear()
	f.stop_all(true)
	f.snap_for = 3
	var a := make(f, id)
	if a != null:
		f.run(a, "main")
	run(m, 0.3)
	f.snap_for = 0
	return a

static func second(a: Festival.Act, what: String) -> float:
	if what.contains("+"):
		return (a as ActMarch.Way).when(what.get_slice("+", 0), float(what.get_slice("+", 1)))
	return float(what)

static func strip(m: Node, spec: String, file: String) -> void:
	var g: Game = m.game
	g.set_process(false)
	g.fest.set_process(false)
	m.ui.visible = false
	if m.arg("low") != "":
		Prefs.low = true
		m.apply_quality()
	if m.arg("says") == "":
		m.walk.talk_layer.modulate.a = 0.0
	var list := spec.split(",")
	for k in list.size():
		var s := list[k].split(":")
		var a: Festival.Act = null
		var u: Agents.Unit = null
		if s[0] == "ears":
			u = reaper(m)
			if u == null:
				print("BEGIN ears: nobody of the Iban works in a field")
				continue
		else:
			a = stage(m, s[0], float(s[5]) if s.size() > 5 and s[5] != "" else -9.0)
			if a == null:
				print("BEGIN %s: there is no such scene here" % list[k])
				continue
			var from := second(a, s[1])
			(a as Staged.Tale).jump(maxf(from - 2.0, 0.0))
			run(m, minf(2.0, maxf(from, 0.1)))
			var way := a as ActMarch.Way
			if way != null:
				print("BEGIN way: %s, length %.1f, pace %.2f" % [", ".join(way.stops.map(func(e: Array) -> String: return "%s %.1f-%.1f" % [e[0], e[1], e[2]])), way._cum[-1], way.pace])
		var n := int(s[2])
		var cols := mini(n, int(m.arg("cols", "4")))
		var cell := Vector2i(int(m.arg("cw", "400")), int(m.arg("ch", "360")))
		var out := Image.create(cell.x * cols, cell.y * ceili(float(n) / cols), false, Image.FORMAT_RGB8)
		for q in n:
			if q > 0:
				run(m, float(s[3]))
			var at := a.where() if a != null else Vector3(u.pos.x, 0, u.pos.y)
			m.rig.target = Vector3(at.x + (float(s[6]) if s.size() > 6 else 0.0), 0, at.z + (float(s[7]) if s.size() > 7 else 0.0))
			m.rig._has_goal = false
			m.rig.zoom = float(s[4]) if s.size() > 4 and s[4] != "" else 2.6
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
		if m.arg("dbg") != "" and a != null:
			for p in a.parts:
				var rg: Anim.Rig = p.u.node.get_meta(&"rig")
				print("BEGIN dbg %s mode %d %s cue %s cue2 %s sc %s" % [p.anim, p.mode, p.u.pos, rg.cue, rg.cue2, p.u.node.scale])
		if a != null:
			print("BEGIN %s: clock %.1f, %d people (%d of the kampung), %d props, draw calls %d" % [list[k], (a as Staged.Tale).clock, a.parts.size(), a.parts.filter(func(p: Festival.Part) -> bool: return p.extra == "").size(), a.props.size(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		out.save_png(file.trim_suffix(".png") + ("" if list.size() == 1 else "-%d" % k) + ".png")

## Somebody at work in the ripe field, taken for one of the Iban: how they cut it. null: nobody works there.
static func reaper(m: Node) -> Agents.Unit:
	var g: Game = m.game
	var u := ReviewRice.reaper(m)
	for k in 1200:
		if u != null and u.comm == "iban" and u.anim == "reap_ears" and not u.walking and u.state == "work":
			Anim.pose(u.node, u.anim, (u.node.get_meta(&"rig") as Anim.Rig).last + STEP)
			return u
		if u != null:
			u.comm = "iban"
		g.agents.tick(STEP * 2.0)
		for q: Agents.Unit in g.agents.folk:
			if u == null and q.anim == "harvest" and not q.walking and q.state == "work":
				q.comm = "iban"
				u = q
	return null

# ---------- the check ----------

static var bad: Array = []
const TICK := 0.1

static func _ok(yes: bool, what: String) -> void:
	print(("  ok   " if yes else "bad: ") + what)
	if not yes:
		bad.append(what)

static func check(m: Node) -> void:
	bad.clear()
	var g: Game = m.game
	g.sky.speed = 0.0
	g.sky.raining = false
	g.sky.next_rain = 9999.0
	for k in 5:
		await m.get_tree().process_frame
	g.set_process(false)
	g.fest.set_process(false)
	var low := Prefs.low
	Prefs.low = false
	var only: String = m.arg("only")
	for id: String in ["bath", "pun", "bird", "bird_home", "sowing", "yarn"]:
		if only == "" or only == id:
			_scene(m, id)
	if only == "":
		_walk_up(m)
		_ears(m)
		_apart(m)
		_days(m)
	Prefs.low = low
	g.fest.stop_all(true)
	await m.get_tree().process_frame
	var dumb := Beginnings.TOPICS.filter(func(k: String) -> bool: return SaysWhy.of(k).is_empty())
	_ok(dumb.is_empty() and TOPIC.values().all(func(k: String) -> bool: return Beginnings.TOPICS.has(k)), "each of the %d has somebody who asks why, and an answer" % Beginnings.TOPICS.size())
	print("BEGIN all well" if bad.is_empty() else "BEGIN %d wrong" % bad.size())

static func _rig(p: Festival.Part) -> Anim.Rig:
	return p.u.node.get_meta(&"rig")

## Where the palm of somebody is in the world (0 left, 1 right).
static func _palm(p: Festival.Part, side: int) -> Vector3:
	var s := 1.0 - 2.0 * side
	return p.u.node.transform * (_rig(p).skel.get_bone_global_pose(Anim.B.HAND_L + side * 3) * Vector3(s * Anim.GRIP.x, Anim.GRIP.y, Anim.GRIP.z))

## The figures move only while their picture is drawn; here they are posed by hand, for the hands to be where they belong.
static func _pose(p: Festival.Part) -> void:
	var r := _rig(p)
	for k in 12:
		Anim.pose(p.u.node, p.u.anim, r.last + TICK)

## What the game holds that the player would miss: nothing of it may move by any of this.
static func _purse(g: Game) -> String:
	return "%s | %s | %d" % [str(g.res), str(g.blds.map(func(b: Game.Bld) -> String: return "%s%d%.4f%d" % [b.id, b.lvl, b.prog, b.workers])), Luck._n]

## Plays one from the first second to the last.
static func _scene(m: Node, id: String) -> void:
	var g: Game = m.game
	var f: Festival = g.fest
	var at_work := {}
	f.stop_all(true)
	for u: Agents.Unit in g.agents.folk:
		if u.state in ["work", "work_walk", "to_work", "haul", "fetch", "bring", "chop"]:
			at_work[u] = u.state
	Staged.Remains.sweep(m.get_tree())
	var a := stage(m, id) as Staged.Tale
	_ok(a != null, id + ": there is such a scene")
	if a == null:
		return
	var called := 0
	for p in a.parts:
		called += int(at_work.has(p.u))
	_ok(called == 0 and a.parts.size() >= 2 and a.parts.size() <= 13, "%s: %d people, %d of the kampung, nobody called from work (%d are at work)" % [id, a.parts.size(), a.parts.filter(func(p: Festival.Part) -> bool: return p.extra == "").size(), at_work.size()])
	var purse := _purse(g)
	var n := 0
	var close := 9.0
	var who := ""
	var seen := {}
	while a.clock < a.length and not a.over and n < 2400:
		g.agents.clock += TICK      # (the ground under them is looked at; nobody else moves)
		f._process(TICK)
		for p in a.parts:
			g.agents._place(p.u)
		n += 1
		if a.over:
			break
		var l: Array = a.role.keys()
		for i in l.size():
			for j in range(i + 1, l.size()):
				var p := a.part(l[i])
				var q := a.part(l[j])
				if p == null or q == null or p.mode == Festival.GO or q.mode == Festival.GO or a.clock < 1.0:
					continue
				var d := p.u.pos.distance_to(q.u.pos)
				if d < close:
					close = d
					who = "%s and %s at %.1f" % [l[i], l[j], a.clock]
		match id:
			"bath": _watch_bath(g, a as Beginnings.Bath, seen)
			"pun": _watch_pun(a as Beginnings.Pun, seen)
			"bird", "bird_home": _watch_bird(g, a as HillDays.Bird, seen)
			"sowing": _watch_sowing(a as HillDays.Sowing, seen)
			"yarn": _watch_yarn(a as HillDays.Yarn, seen)
	_ok(a.clock >= a.length, "%s: played to its end, %.0f seconds" % [id, a.clock])
	var room := (a.ends - float(HOURS[id])) * DaySky.DAY_LEN
	_ok(room > a.length + 8.0, "%s: its hours have room for it (%.0f seconds)" % [id, room])
	_ok(close > 0.17, "%s: nobody stands in anybody: the nearest two are %.2f apart (%s)" % [id, close, who])
	_ok(_purse(g) == purse, id + ": the stores, the work and the luck of the kampung are what they were")
	match id:
		"bath": _promise_bath(a as Beginnings.Bath, seen)
		"pun": _promise_pun(a as Beginnings.Pun, seen)
		"bird", "bird_home": _promise_bird(a as HillDays.Bird, seen, id == "bird")
		"sowing": _promise_sowing(a as HillDays.Sowing, seen)
		"yarn": _promise_yarn(seen)
	f.stop_all(true)

static func _least(seen: Dictionary, key: String, v: float) -> void:
	seen[key] = minf(float(seen.get(key, 1e9)), v)

static func _most(seen: Dictionary, key: String, v: float) -> void:
	seen[key] = maxf(float(seen.get(key, -1e9)), v)

static func _watch_bath(_g: Game, a: Beginnings.Bath, seen: Dictionary) -> void:
	var c := a.clock
	var gm := a.part("GM")
	var rc := c - a.when("river", 0.0)
	if gm != null and a.babe != null and a.babe.visible:
		seen["held"] = int(seen.get("held", 0)) + 1
		var at := a.babe.position
		_most(seen, "from_her", Vector2(at.x, at.z).distance_to(gm.u.pos))
		if rc > 0.0 and rc < Beginnings.Bath.GO:
			_least(seen, "above", at.y - 0.05 - Terrain.WATER_Y)
	var gf := a.part("GF")
	if gf != null and rc > 5.0 and rc < 30.0:
		_most(seen, "depth", Terrain.WATER_Y - gf.u.node.position.y)
		if rc > 5.4 and rc < 9.0:
			_pose(gf)
			_least(seen, "palm", minf(_palm(gf, 0).distance_to(Vector3(_palm(gf, 0).x, Terrain.WATER_Y, _palm(gf, 0).z)), absf(_palm(gf, 1).y - Terrain.WATER_Y)))
			if not seen.has("palm_at"):
				seen["palm_at"] = rc
	if a.water != null and a.water.visible:
		if not seen.get("runs", false):
			seen["pours"] = int(seen.get("pours", 0)) + 1
			if not seen.has("first"):
				seen["first"] = rc
		seen["bare"] = seen.get("bare", true) and a.babe.mesh == ModelsBegin.mesh("babe_bath")
		_most(seen, "aside", Vector2(a.water.position.x - a.babe.position.x, a.water.position.z - a.babe.position.z).length())
	seen["runs"] = a.water != null and a.water.visible
	if rc > Beginnings.Bath.WRAP + 1.0 and a.babe != null and a.babe.mesh != ModelsBegin.mesh("babe_pua"):
		seen["cold"] = true
	# out: the cloth on the pole before everybody; home: the child before everybody
	for e: Array in [["out", a.leaves("home") + 6.0, a.when("river", -2.0), "F"], ["home", a.leaves("river") + 6.0, a.when("d2", 3.0), "GM"]]:
		if c > float(e[1]) and c < float(e[2]):
			var first := a.part(e[3])
			for r: String in a.file:
				var p := a.part(r)
				if r != e[3] and p != null and first != null and p.mode != Festival.GO:
					_least(seen, e[0], p.u.pos.distance_to(a.spot(a.head(c))) - first.u.pos.distance_to(a.spot(a.head(c))))
	for k in 3:
		var u := c - a.when("d%d" % k, 0.0)
		var d := a.part("D%d" % k)
		if d != null and u > 1.2 and u < 2.4 and d.anim == "bb_touch":
			_pose(d)
			_least(seen, "touch%d" % k, minf(_palm(d, 0).distance_to(a.babe.position), _palm(d, 1).distance_to(a.babe.position)))

static func _promise_bath(a: Beginnings.Bath, seen: Dictionary) -> void:
	print("     %s" % str(seen))
	_ok(int(seen.get("held", 0)) > 900 and float(seen["from_her"]) < 0.3, "bath: from the first step to the last the child is on her arms (never farther than %.2f)" % float(seen["from_her"]))
	_ok(float(seen["above"]) > 0.03, "bath: the child is never in the river itself: the lowest of it stays %.2f over the water" % float(seen["above"]))
	_ok(float(seen.get("depth", 9.0)) > 0.02 and float(seen["depth"]) < 0.17, "bath: the grandfather stands in the water, %.2f deep, to the knees and no more" % float(seen.get("depth", -1.0)))
	_ok(float(seen.get("palm", 9.0)) < 0.06 and float(seen["palm_at"]) < float(seen.get("first", 0.0)), "bath: his flat hand is on the water (%.2f) before any of it is poured" % float(seen.get("palm", -1.0)))
	_ok(int(seen.get("pours", 0)) == 3 and seen.get("bare", false) and float(seen["aside"]) < 0.06, "bath: three times water runs over it, out of its cloth (%d)" % int(seen.get("pours", 0)))
	_ok(not seen.has("cold"), "bath: then it is back in the cloth")
	_ok(float(seen.get("out", -1.0)) > 0.1, "bath: the red cloth on the pole goes before everybody (by %.2f)" % float(seen.get("out", -1.0)))
	_ok(float(seen.get("home", -1.0)) > 0.1, "bath: home again, and the child before everybody (by %.2f)" % float(seen.get("home", -1.0)))
	for k in 3:
		if a.part("D%d" % k) != null:
			_ok(float(seen.get("touch%d" % k, 9.0)) < 0.12, "bath: at door %d a hand is on the cloth (%.2f)" % [k + 1, float(seen.get("touch%d" % k, 9.0))])

static func _watch_pun(a: Beginnings.Pun, seen: Dictionary) -> void:
	var c := a.clock
	var gm := a.part("GM")
	if gm == null:
		return
	var cut := a.left_.count(false)
	if cut < int(seen.get("cut", 0)):
		seen["regrown"] = true
	for k in range(1, a.left_.size()):
		if a.left_[k - 1] and not a.left_[k]:
			seen["jumbled"] = true
	seen["cut"] = cut
	if c > a.leaves("edge") + 1.0 and c < a.when("pun", 0.0):
		if seen.has("was"):
			_most(seen, "step", gm.u.pos.distance_to(seen["was"]))
		seen["was"] = gm.u.pos
	var pc := c - a.when("pun", 0.0)
	if pc > 0.5 and pc < 2.0:
		seen["alone"] = cut == a.left_.size()
	for k in 3:
		var u: float = pc - float(Beginnings.Pun.TAKE[k])
		if u > 0.0 and u < 0.35 and not seen.has("bare%d" % k):
			_pose(gm)
			seen["bare%d" % k] = gm.anim == "hd_act" and not _rig(gm).ids.has("rice_knife")
			_least(seen, "reach", minf(_palm(gm, 0).distance_to(a.ear_at[k * 2]), _palm(gm, 1).distance_to(a.ear_at[k * 2])))
	if c > a.when("out", -4.0) and c < a.when("out", 0.0) and gm.anim == "line_bear":
		_most(seen, "carried", Vector2(a.basket.position.x, a.basket.position.z).distance_to(gm.u.pos))
		for e in a.ear_at:
			_most(seen, "in_it", e.distance_to(a.basket.position))
		var to := a.stop("out")
		seen["first"] = a.file.all(func(r: String) -> bool: return a.part(r) == null or a.part(r).mode == Festival.GO or a.part(r).u.pos.distance_to(a.spot(float(to[3]))) >= gm.u.pos.distance_to(a.spot(float(to[3]))))

static func _promise_pun(a: Beginnings.Pun, seen: Dictionary) -> void:
	seen.erase("was")
	print("     %s" % str(seen))
	_ok(int(seen.get("cut", 0)) == a.left_.size() and a.left_.size() >= 20 and not seen.has("regrown") and not seen.has("jumbled"), "pun: %d tufts are cut, one after the other along the way" % a.left_.size())
	_ok(float(seen.get("step", 9.0)) < 0.06, "pun: the way never breaks: no step longer than %.3f in a tenth of a second" % float(seen.get("step", 9.0)))
	_ok(seen.get("alone", false), "pun: when she comes to it, it is the last that stands")
	_ok(seen.get("bare0", false) and seen.get("bare1", false) and seen.get("bare2", false) and float(seen["reach"]) < 0.09, "pun: three times she takes from it with her bare hand, the knife put away (%.2f from the ears)" % float(seen.get("reach", -1.0)))
	_ok(float(seen.get("in_it", 9.0)) < 0.12 and float(seen.get("carried", 9.0)) < 0.25, "pun: the ears lie in the small basket, and she carries it herself")
	_ok(seen.get("first", false), "pun: ...in front of the others")

static func _watch_bird(g: Game, a: HillDays.Bird, seen: Dictionary) -> void:
	var c := a.clock
	var fa := a.part("Fa")
	if fa == null:
		return
	if c > 1.0 and c < HillDays.Bird.RISE - 0.5:
		seen["quiet"] = seen.get("quiet", true) and Says.silent(g, fa.u, a)
	if c > HillDays.Bird.RISE + 1.0 and c < HillDays.Bird.RISE + 8.0:
		seen["speaks"] = not Says.silent(g, fa.u, a) and FestTalk.CALM.has(fa.anim)
	if c > HillDays.Bird.DOWN + 3.0 and c < HillDays.Bird.RISE - 1.0:
		var so := a.part("So")
		seen["low"] = fa.seat == "squat" and so != null and so.seat == "squat"
	seen["twig"] = a.stick.visible
	if c > a.length - 1.5:
		var field := Beginnings.patch(g.fest, "sow")
		seen["nearer"] = a.fa.distance_to(field) - fa.u.pos.distance_to(field)

static func _promise_bird(a: HillDays.Bird, seen: Dictionary, good: bool) -> void:
	print("     %s" % str(seen))
	var id := "bird" if good else "bird_home"
	_ok(a.good == good and a.calls().size() == (3 if good else 2), "%s: it calls %s" % [id, "again" if good else "no second time"])
	_ok(seen.get("quiet", false) and seen.get("low", false), id + ": they sit on their heels, and nobody says a word while they listen")
	_ok(seen.get("speaks", false), id + ": afterwards the boy may ask what it said")
	_ok(seen.get("twig", false), id + ": the twig stands in the ground")
	if good:
		_ok(float(seen.get("nearer", -9.0)) > 0.5, "bird: they go toward the field (%.1f nearer)" % float(seen.get("nearer", -9.0)))

static func _watch_sowing(a: HillDays.Sowing, seen: Dictionary) -> void:
	seen["ahead"] = seen.get("ahead", true) and a.sown <= a.made
	_most(seen, "made", a.made)
	_most(seen, "sown", a.sown)
	if a.made > 0 and not seen.has("t_made"):
		seen["t_made"] = a.clock
	if a.sown > 0 and not seen.has("t_sown"):
		seen["t_sown"] = a.clock
	var x: Array[float] = []
	for k in a.rows:
		var man := a.part("M%d" % k)
		var w := a.part("W%d" % k)
		if man != null and man.mode == Festival.AT and man.anim == "bb_dibble" and a.clock > 3.0 and a.clock < 30.0:
			x.append(man.u.pos.x)
			if w != null and w.mode == Festival.AT and w.anim == "bb_drop":
				_least(seen, "behind", man.u.pos.x - w.u.pos.x)
	if x.size() > 1:
		_most(seen, "crooked", float(x.max()) - float(x.min()))

static func _promise_sowing(a: HillDays.Sowing, seen: Dictionary) -> void:
	print("     %s" % str(seen))
	var all := a.rows * HillDays.Sowing.STEPS * 2
	_ok(int(seen["made"]) == all and int(seen["sown"]) == all, "sowing: %d holes, and seed in every one of them (%d)" % [int(seen["made"]), int(seen["sown"])])
	_ok(seen.get("ahead", false) and float(seen["t_sown"]) - float(seen["t_made"]) > 3.0, "sowing: first the hole, then the seed: %.1f seconds behind" % (float(seen["t_sown"]) - float(seen["t_made"])))
	_ok(float(seen.get("behind", -1.0)) > 0.35 and float(seen.get("crooked", 9.0)) < 0.12, "sowing: the men in a line (%.2f), the women behind them (%.2f)" % [float(seen.get("crooked", 9.0)), float(seen.get("behind", -1.0))])

static func _watch_yarn(a: HillDays.Yarn, seen: Dictionary) -> void:
	var c := a.colour(a.clock)
	seen["back"] = seen.get("back", false) or c < int(seen.get("colour", 0))
	seen["colour"] = c
	_most(seen, "treads", range(a.three).filter(func(k: int) -> bool: return a.part("W%d" % k) != null and a.part("W%d" % k).anim == "bb_tread").size())
	if absf(a.clock - 22.0) < 0.06:
		for k in a.three - 1:
			var p := a.part("W%d" % k)
			var q := a.part("W%d" % (k + 1))
			if p != null and q != null:
				_pose(p)
				_pose(q)
				_most(seen, "arm", _palm(p, 0).distance_to(q.u.node.transform * Vector3(-0.066, 0.3, 0.02)))
				_most(seen, "arm", _palm(q, 1).distance_to(p.u.node.transform * Vector3(0.066, 0.3, 0.02)))
	seen["skein"] = seen.get("skein", false) or a.skein.visible

static func _promise_yarn(seen: Dictionary) -> void:
	print("     %s" % str(seen))
	_ok(int(seen["treads"]) >= 2 and float(seen.get("arm", 9.0)) < 0.08, "yarn: %d tread together, a hand on the shoulder of the next (%.2f)" % [int(seen["treads"]), float(seen.get("arm", 9.0))])
	_ok(int(seen["colour"]) == 5 and not seen["back"], "yarn: from white it takes the colour, step by step, and keeps it")
	_ok(seen.get("skein", false), "yarn: at the end a skein is held up")

static func _ears(m: Node) -> void:
	_ok(AnimsRice.harvest_of("iban") == "reap_ears" and AnimsRice.harvest_of("kadazan") == "reap_ears" and AnimsRice.harvest_of("melayu") == "harvest" and AnimsRice.harvest_of("cina") == "harvest", "the Iban harvest with the hand knife too, the others as before")
	var u := reaper(m)
	if u == null:
		print("  (nobody works in a ripe field here)")
	else:
		_ok(u.comm == "iban" and u.anim == "reap_ears" and (u.node.get_meta(&"rig") as Anim.Rig).ids.has("rice_knife"), "one of them in the ripe field cuts ear by ear")

## As in play: nobody is put anywhere, they come from where they are, and the hour runs on.
static func _walk_up(m: Node) -> void:
	var g: Game = m.game
	var f: Festival = g.fest
	for id: String in ["bath", "sowing", "pun", "yarn"]:
		stage(m, id)
		f.stop_all(true)
		for k in 40:
			g.agents.tick(TICK)
		g.sky.t = float(HOURS[id])
		var a := make(f, id) as Staged.Tale
		f.run(a, "main")
		var came := -1.0
		while g.sky.t < a.ends and not a.over:
			g.sky.t += TICK / DaySky.DAY_LEN
			f._process(TICK)
			g.agents.tick(TICK)
			if came < 0.0 and a.clock >= 0.0:
				came = (g.sky.t - float(HOURS[id])) * DaySky.DAY_LEN
		_ok(a.clock > a.length - 6.0, "%s: they come from where they are, begin after %.0f seconds, and at the end of the hours it is told: %.0f of %.0f" % [id, came, a.clock, a.length])
	f.stop_all(true)

## Saver, and the short runs.
static func _apart(m: Node) -> void:
	var g: Game = m.game
	var f: Festival = g.fest
	for id: String in ["bath", "pun", "sowing", "yarn"]:
		Prefs.low = false
		var full := (stage(m, id) as Staged.Tale).score.size()     # (the parts there are: who has time for them differs)
		Prefs.low = true
		var few := (stage(m, id) as Staged.Tale).score.size()
		_ok(few < full, "%s: %d parts to play, %d with Saver on" % [id, full, few])
	Prefs.low = false
	f.stop_all(true)
	var was := g.run
	g.run = Cabaran.from_save({"id": "rimba"})
	var none := true
	for id: String in TOPIC:
		none = none and make(f, id) == null
	_ok(none, "in a Cabaran run there is none of it")
	g.run = was

## The days they are planned for: by the number of the day, never on a feast, and no dice are thrown.
static func _days(m: Node) -> void:
	var g: Game = m.game
	var f: Festival = g.fest
	f.stop_all(true)
	var day := g.day
	var forced := f.events.forced
	var count := {"bath": 0, "bird": 0, "sowing": 0, "yarn": 0, "pun": 0}
	var hours := {"bath": Beginnings.BATH_HOURS, "bird": HillDays.BIRD_HOURS, "sowing": HillDays.SOW_HOURS, "yarn": HillDays.YARN_HOURS, "pun": Beginnings.PUN_HOURS}
	var feast := 0
	var luck := Luck._n
	seed(7)
	var fall := randi()
	seed(7)
	for d in 180:
		g.day = 10 + d
		f.events.now = {}
		f.today = f.on_day(g.day)
		f._plan.clear()
		Beginnings.new_day(f)
		if not f.today.is_empty():
			feast += f._plan.size()
		for e: Array in f._plan:
			for id: String in hours:
				count[id] += int(is_equal_approx(e[0], hours[id][0]) and is_equal_approx(e[1], hours[id][1]))
	_ok(randi() == fall and Luck._n == luck, "no dice are thrown for any of it")
	var want := 0
	var twice := 0
	for d in 180:
		if Beginnings.small_day(10 + d) == "sow" and f.on_day(10 + d).is_empty():
			want += 1
			twice += int(HillDays.good_day(10 + d))
	print("     in 180 days: %s; feast days with any: %d" % [str(count), feast])
	_ok(Beginnings.folk(f) < 3 or (count["bird"] == want and count["sowing"] == twice and twice < want and twice * 2 > want), "they listen on %d mornings, it calls again on %d of them, and on those they sow" % [count["bird"], count["sowing"]])
	_ok(Beginnings.folk(f) < 3 or (count["yarn"] >= 9 and count["pun"] >= 9), "the yarn is trodden on %d days, the last rice brought home on %d" % [count["yarn"], count["pun"]])
	_ok(feast == 0 and count["bath"] == 0, "none of it on a feast, and no bath without a birth")
	# a birth
	while not f.on_day(g.day).is_empty():
		g.day += 1
	f.today = {}
	for c: String in ["iban", "melayu"]:
		f._plan.clear()
		f.events.now = {}
		f.events.forced = "birth:" + c
		f.events._choose()
		Beginnings.new_day(f)
		var n := f._plan.filter(func(e: Array) -> bool: return is_equal_approx(e[1], Beginnings.BATH_HOURS[1])).size()
		if n > 0:
			var made: Festival.Act = f._plan.filter(func(e: Array) -> bool: return is_equal_approx(e[1], Beginnings.BATH_HOURS[1]))[0][2].call()
			_ok(made is Beginnings.Bath and made.topic == "bath_iban", "...and when its hour comes it begins")
		_ok(n == int(c == "iban"), "the morning a child is born to the %s: %d first bath at the river" % [c, n])
	# asked to begin before the hours are free, it steps aside
	f._plan.clear()
	f.events.now = {}
	g.day = 10
	while Beginnings.small_day(g.day) != "pun" or not f.on_day(g.day).is_empty():
		g.day += 1
	f._plan.append([0.25, 0.3, Callable(), "main", null, false])
	Beginnings.new_day(f)
	_ok(f._plan.size() == 1, "where something else has the hour, it stays away")
	f._plan.clear()
	f.events.forced = forced
	f.events.now = {}
	f.today = {}
	g.day = day
