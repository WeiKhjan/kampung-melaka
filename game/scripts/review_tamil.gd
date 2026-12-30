class_name ReviewTamil
extends RefCounted
## Pictures of the stories of tamil_mornings.gd, moment by moment (tools, never in play), and their part of the check of
## the feasts (ReviewFeast).
##   --tamil=pot:0:8:12:3.4,pot:52:8:0.6   scene : first second : pictures : seconds between them [: zoom [: hour]]
##   Each becomes one image, <shot>-<number>.png. --cols --cw --ch: how it is laid out; --rain=1: in the rain. --low=1: Saver. --cost=1: draw calls and time.

## scene -> [the feast, the hour, its class]
const SCENES := {"pot": ["ponggal", 0.0], "birds": ["ponggal", 0.07], "cattle": ["ponggal", 0.2], "bhogi": ["ponggal:eve", 0.5], "kolam": ["ponggal:eve", 0.49],
	"oil": ["deepavali", -0.02], "lamps": ["deepavali:eve", 0.54], "milk": ["thaipusam", 0.2], "walk": ["theemithi", 0.34], "bless": ["deepavali", 0.2]}
const STEP := 1.0 / 20.0
static var pace := STEP

static func make(f: Festival, id: String) -> Festival.Act:
	match id:
		"pot": return TamilMornings.boil(f, TamilMornings.yards(f)[0], false)
		"birds": return TamilMornings.birds(f)
		"cattle": return TamilMornings.cattle(f)
		"bhogi": return TamilMornings.bhogi(f)
		"kolam": return TamilMornings.kolam(f, TamilMornings.yards(f)[0], true, 0.2)
		"oil": return TamilMornings.oil(f)
		"lamps": return TamilMornings.lamps(f)
		"milk": return TamilMornings.milk(f)
		"walk": return FestActs.firewalk(f)
		"bless": return FestActs.open_houses(f, TamilMornings.INDIA, "feast_deepavali", 1, 4, TamilMornings.blessings(1))
	return null

static func stage(m: Node, id: String, hour := -9.0) -> Festival.Act:
	var g: Game = m.game
	var f: Festival = g.fest
	f.stop_all(true)
	Staged.Remains.sweep(m.get_tree())
	f.forced = SCENES[id][0]
	f._day = g.day
	f._new_day()
	f._plan.clear()
	var h: float = SCENES[id][1] if hour < -8.0 else hour
	g.sky.t = h if h >= 0.0 else h + 1.0
	f._slow = 0.0
	run(m, 0.2)
	f.snap_for = 3
	var a := make(f, id)
	if a != null:
		f.run(a, "main")
	run(m, 0.3)
	f.snap_for = 0
	return a

static func run(m: Node, secs: float) -> void:
	var g: Game = m.game
	for k in maxi(1, int(round(secs / pace))):
		g.fest._process(pace)
		if pace == STEP:   # (the check has no use for the passers-by)
			g.agents.tick(pace)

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
	var k := 0
	for one: String in spec.split(","):
		var s := one.split(":")
		var a := stage(m, s[0], float(s[5]) if s.size() > 5 else -9.0)
		if m.arg("rain") != "":
			g.sky.rain_strength = 1.0
		if a == null:
			print("TAMIL %s: nothing" % s[0])
			continue
		var tale := a as Staged.Tale
		if tale != null:
			tale.jump(maxf(float(s[1]) - 1.5, 0.0))
			run(m, minf(1.5, float(s[1])))
		else:
			run(m, float(s[1]))
		var n := int(s[2])
		var cols := mini(n, int(m.arg("cols", "4")))
		var cell := Vector2i(int(m.arg("cw", "400")), int(m.arg("ch", "360")))
		var out := Image.create(cell.x * cols, cell.y * ceili(float(n) / cols), false, Image.FORMAT_RGB8)
		for q in n:
			if q > 0:
				run(m, float(s[3]))
			var off := Vector2(-1.1, -0.1) if s[0] == "bless" else Vector2.ZERO
			m.rig.target = Vector3(a.mid.x + off.x + float(m.arg("dx", "0")), 0, a.mid.z + off.y + float(m.arg("dz", "0")))
			m.rig._has_goal = false
			if m.arg("dbg") != "":
				for p: Festival.Part in a.parts:
					var rg: Anim.Rig = p.u.node.get_meta(&"rig")
					print("DBG %d %s %s mode %d at %.2f cue %s cue2 %s hips %s pos %s" % [q, p.u.kind, p.u.anim, p.mode, p.u.at, rg.cue, rg.cue2, rg.skel.get_bone_pose_position(Anim.B.HIPS), p.u.pos])
			m.rig.zoom = float(s[4]) if s.size() > 4 and s[4] != "" else 3.2
			m.rig.refresh()
			for e in 2 if q > 0 else 8:
				await RenderingServer.frame_post_draw
			var im: Image = m.get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			var w := minf(float(im.get_width()) / cell.x, float(im.get_height()) / cell.y)
			var size := Vector2i(cell * w)
			im = im.get_region(Rect2i((im.get_size() - size) / 2, size))
			im.resize(cell.x, cell.y, Image.INTERPOLATE_LANCZOS)
			@warning_ignore("integer_division")
			out.blit_rect(im, Rect2i(Vector2i.ZERO, cell), Vector2i((q % cols) * cell.x, (q / cols) * cell.y))
		for l: Array in [g.agents.folk, g.agents.kin]:
			for u: Agents.Unit in l:
				if u.director == null and u.node.visible and u.pos.distance_to(Vector2(a.mid.x, a.mid.z)) < 1.1:
					print("  passer-by: %s %s, %s, %s, off %s, role %s, look %s" % [u.kind, u.state, u.anim, str(u.pos - Vector2(a.mid.x, a.mid.z)), str(u.off), u.role, str(u.rite)])
		print("TAMIL %s: clock %.1f, %d people, %d props, draw calls %d" % [one, tale.clock if tale != null else a.t, a.parts.size(), a.props.size(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		if m.arg("cost") != "":   # the same view without the things of the story, and what a step of it takes
			for n3: Node3D in a.props:
				n3.visible = false
			for e in 3:
				await RenderingServer.frame_post_draw
			var bare := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			var from := Time.get_ticks_usec()
			for e in 100:
				a.tick(0.001)
			print("TAMIL cost %s: without its things %d draw calls; a step %.3f ms" % [s[0], bare, (Time.get_ticks_usec() - from) / 100000.0])
		out.save_png(file.trim_suffix(".png") + ("" if spec.split(",").size() == 1 else "-%d" % k) + ".png")
		k += 1

# ---------- their part of --check=feast ----------

## Plays each story from the first second to the last, headless, and holds it to what it promises. `ok` is ReviewFeast's.
static func check(m: Node, ok: Callable) -> void:
	var g: Game = m.game
	var f: Festival = g.fest
	var was := [g.is_processing(), f.is_processing()]
	g.set_process(false)
	f.set_process(false)
	pace = 0.1
	var hs := TamilMornings.yards(f)
	for v in hs:
		print("  a yard at %s, covered %.1f" % [v.at(1.0, 3.0), TamilMornings.shade(f, v)])
		if m.arg("dbg") != "":
			for b: Game.Bld in g.blds:
				if Vector2(b.i, b.j).distance_to(v.at(1.0, 3.0)) < 8.0:
					print("DBG ", b.id, " ", b.i, ",", b.j, " ", b.w(), "x", b.d(), " ", b.mesh.mesh.get_aabb().end.y if b.mesh and b.mesh.mesh else -1.0)
	_pot(m, ok)
	_kolam(m, ok)
	_bhogi(m, ok)
	_oil(m, ok)
	_lamps(m, ok)
	_milk(m, ok)
	_embers(m, ok)
	_greet(m, ok)
	f.stop_all(true)
	await m.get_tree().process_frame
	ok.call(g.terrain.laid.is_empty() and m.get_tree().get_nodes_in_group("fest_remains").is_empty(), "the ground is free again once the stories are over")
	var run_was := g.run
	g.run = Cabaran.from_save({"id": "rimba"})
	ok.call([TamilMornings.ponggal(f), TamilMornings.ponggal_eve(f), TamilMornings.bhogi(f), TamilMornings.birds(f), TamilMornings.cattle(f), TamilMornings.oil(f), TamilMornings.lamps(f), TamilMornings.milk(f)].all(func(a: Festival.Act) -> bool: return a == null), "in a Cabaran run nobody is called away for any of it")
	g.run = run_was
	pace = STEP
	g.set_process(was[0])
	f.set_process(was[1])

## Plays a story on for `secs`, `each` being called every tenth of a second; counts who treads in a thing set down.
static func _play(m: Node, a: Staged.Tale, secs: float, each: Callable) -> Array:
	var tread := 0
	var seen := 0
	var who := {}
	for k in int(secs * 10.0):
		run(m, 0.1)
		each.call()
		for p in a.parts:
			if p.mode != Festival.AT:
				continue
			seen += 1
			for e: Array in a.solid:
				if p.u.node.visible and p.u.pos.distance_to(a.v.at((e[0] as Vector2).x, (e[0] as Vector2).y)) < float(e[1]) * 0.55 and p.seat == "" and p.lift == 0.0 and p != a.part("gran"):   # (she sits on her own stool)
					tread += 1
					who[p.anim + "@" + str(e[0])] = int(who.get(p.anim + "@" + str(e[0]), 0)) + 1
	if not who.is_empty():
		print("  trodden: %s" % str(who))
	return [tread, seen]

static func _pot(m: Node, ok: Callable) -> void:
	var a := stage(m, "pot") as TamilMornings.Boil
	if a == null:
		ok.call(false, "a pot is set on its hearth")
		return
	a.jump(0.0)
	var s := {"level": -1.0, "sinks": 0, "over": -1.0, "call": -1.0, "early": 0, "callers": 0}
	ok.call(a.pot.level <= 0.01 and a.fire.heat < 0.1, "the pot begins empty and the hearth cold: %.2f, %.2f" % [a.pot.level, a.fire.heat])
	var t := _play(m, a, 122.0, func() -> void:
		s["sinks"] += int(a.pot.level < float(s["level"]) - 0.001)
		s["level"] = a.pot.level
		if a.pot.over > 0.3 and s["over"] < 0.0:
			s["over"] = a.clock
		var up := a.parts.filter(func(p: Festival.Part) -> bool: return p.anim == "tm_call").size()
		s["callers"] = maxi(s["callers"], up)
		if up > 0 and s["call"] < 0.0:
			s["call"] = a.clock)
	ok.call(s["sinks"] == 0 and s["over"] > 50.0 and s["call"] >= s["over"] - 0.3 and s["call"] < s["over"] + 3.0, "the milk rises for %.0f s, runs over, and only then they call: %.1f" % [s["over"], s["call"]])
	ok.call(s["callers"] >= 4, "%d of them call out together" % s["callers"])
	var full := a.meals.filter(func(e: Array) -> bool: return (e[1] as Node3D).visible).size()
	ok.call(full == a.meals.size() and full == 4, "everybody's leaf is filled: %d of %d" % [full, a.meals.size()])
	ok.call(t[0] == 0 and t[1] > 2000, "nobody treads in the hearth: %d of %d" % t)

static func _kolam(m: Node, ok: Callable) -> void:
	var a := stage(m, "kolam") as TamilMornings.Kolam
	if a == null:
		ok.call(false, "a kolam is begun")
		return
	var s := {"n": 0.0, "back": 0, "far": 0.0}
	var first: int = a.draw.count()
	var t := _play(m, a, 74.0, func() -> void:
		s["back"] += int(a.draw.drawn < float(s["n"]) - 0.0001)
		s["n"] = a.draw.drawn
		var p := a.part("hand")
		if p != null and p.mode == Festival.AT and p.anim == "tm_kolam" and a.clock > 4.0 and a.clock < 66.0:
			var tip := a.draw.tip(a.draw.drawn)
			s["far"] = maxf(s["far"], p.u.pos.distance_to(a.v.at(TamilMornings.KOLAM.x + tip.x, TamilMornings.KOLAM.y + tip.y))))
	ok.call(first == 0 and s["back"] == 0 and s["n"] > 0.99, "the kolam grows from nothing to the whole: %d to %.2f, %d steps back" % [first, s["n"], s["back"]])
	ok.call(s["far"] > 0.1 and s["far"] < 0.75, "her hand is always at the end of the line: %.2f tiles at the most" % s["far"])
	ok.call(t[0] == 0, "nobody treads on it: %d of %d" % t)

static func _bhogi(m: Node, ok: Callable) -> void:
	var a := stage(m, "bhogi") as TamilMornings.Bhogi
	if a == null:
		ok.call(false, "a fire is laid on the eve of Ponggal")
		return
	var s := {"laid": 0.0, "lit": -1.0, "at": -1.0, "hot": 0.0}
	var t := _play(m, a, 90.0, func() -> void:
		if a.fire.heat > 0.05 and s["lit"] < 0.0:
			s["lit"] = a.clock
			s["at"] = s["laid"]
		s["laid"] = maxf(s["laid"], a.pile.count)
		s["hot"] = maxf(s["hot"], a.fire.heat))
	ok.call(s["at"] > 2.9 and s["hot"] > 0.8 and a.fire.heat < 0.3 and a.fire.ember > 0.3, "three worn things are laid down, then lit, and burn to embers: %.1f, heat %.2f to %.2f" % [s["at"], s["hot"], a.fire.heat])
	ok.call(t[0] == 0, "nobody treads in the fire: %d of %d" % t)

static func _oil(m: Node, ok: Callable) -> void:
	var a := stage(m, "oil") as TamilMornings.Oil
	if a == null:
		ok.call(false, "oil is put on before dawn")
		return
	var came: Array = []
	var s := {"bow": 0, "bless": 0}
	var t := _play(m, a, a.length - 2.0, func() -> void:
		for r: String in a.order:
			var p := a.part(r)
			if p != null and p.anim == "tm_oiled" and p.mode == Festival.AT and not came.has(r):
				came.append(r)
			if p != null and p.anim == "cs_pada" and p.mode == Festival.AT:
				s["bow"] |= 1 << a.order.find(r)
		if a.part("gran") != null and a.part("gran").anim == "cs_asirvad":
			s["bless"] += 1)
	ok.call(came == TamilMornings.LAST and came.size() == 5, "from the eldest to the smallest: %s" % ", ".join(came))
	ok.call(s["bow"] == 24 and s["bless"] > 40, "both children bow to her feet and are blessed")
	var gran := a.part("gran")
	ok.call(gran != null and (gran.u.age == 2 or gran.extra == "elder"), "it is a grandmother who puts it on")
	ok.call(t[0] == 0, "nobody walks through the bath house: %d of %d" % t)

static func _lamps(m: Node, ok: Callable) -> void:
	var a := stage(m, "lamps") as TamilMornings.Lamps
	if a == null:
		ok.call(false, "lamps are lit from one another")
		return
	var s := {"out": 0, "early": 0}
	var lit: Array = []
	lit.resize(a.rows.size())
	lit.fill(0.0)
	_play(m, a, a.length, func() -> void:
		for k in a.rows.size():
			var n: float = (a.rows[k] as Staged.Row).lit
			s["out"] += int(n < lit[k] - 0.001)
			if k > 0 and n > 0.0 and lit[k - 1] < TamilMornings.LAMPS:
				s["early"] += 1
			lit[k] = n)
	ok.call(a.rows.size() >= 2 and lit.min() >= TamilMornings.LAMPS and s["out"] == 0, "%d rows of lamps, all burning at the end, none gone out: %s" % [a.rows.size(), str(lit)])
	ok.call(s["early"] == 0, "no house has light before it is brought from the last")

static func _milk(m: Node, ok: Callable) -> void:
	var a := stage(m, "milk") as TamilMornings.Milk
	if a == null:
		ok.call(false, "milk is carried to the temple")
		return
	var gave := {}
	var s := {"far": 0.0, "tread": 0}
	_play(m, a, a.length - 1.0, func() -> void:
		s["tread"] += a.parts.filter(func(p: Festival.Part) -> bool: return p.anim == "milk_step").size()
		var pr := a.part("priest")
		for k in a.n:
			var p := a.part("b%d" % k)
			if p != null and pr != null and a.since("b%d" % k, "tm_give_pot") > 1.0 and a.since("priest", "tm_take_pot") > 0.5:
				gave[k] = true
				s["far"] = maxf(s["far"], p.u.pos.distance_to(pr.u.pos)))
	ok.call(gave.size() == a.n and s["far"] < 0.55 and s["tread"] == 0, "%d pots of %d go into the priest's hands, %.2f tiles apart; nobody treads in milk here" % [gave.size(), a.n, s["far"]])

static func _embers(m: Node, ok: Callable) -> void:
	var a := stage(m, "walk") as FestActs.Embers
	if a == null:
		ok.call(false, "the pit of embers is there")
		return
	var over: Array = []
	var s := {"two": 0, "women": 0}
	for k in 900:
		run(m, 0.1)
		var on := 0
		for p in a.parts:
			if p.mode == Festival.MARCH and p.u.anim == "firewalk":
				on += 1
				s["women"] += int(p != a.priest and (p.u.fem or p.u.age == 0))
				if not over.has(p):
					over.append(p)
		s["two"] += int(on > 1)
	ok.call(over.size() >= 3 and a.priest != null and over[0] == a.priest, "the priest crosses first, %d after him" % (over.size() - 1))
	ok.call(s["two"] == 0 and s["women"] == 0, "one at a time, and grown men only: %d, %d" % [s["two"], s["women"]])

## Tamil families greet their elders in their own way at the open houses, not with the hand kiss of the Malays.
static func _greet(m: Node, ok: Callable) -> void:
	var a := stage(m, "bless")
	run(m, 6.0)
	var bow := 0
	var kiss := 0
	for p in (a.parts if a != null else []):
		bow += int(p.anim in ["cs_pada", "cs_asirvad", "tm_dab", "tm_hands"])
		kiss += int(p.anim.begins_with("salam"))
	ok.call(bow >= 2 and kiss == 0, "a child at the open house bows to the feet: %d, %d" % [bow, kiss])
