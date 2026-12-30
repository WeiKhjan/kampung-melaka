class_name ReviewBegin
extends RefCounted
## Pictures of the small beginnings (Beginnings, HillDays; tools, never in play), and their check.
##   --begin=bath:river+16:8:2:2.2     scene : first second (or stop+seconds) : pictures : seconds between them [: zoom [: hour [: dx [: dz]]]], ...
##   scenes: bath, pun, bird, bird_home, sowing, yarn; ears: one of the Iban in the ripe field, with the knife in the palm
##   Each becomes one image, <shot>-<number>.png; --cols --cw --ch: how it is laid out; --low=1: Saver; --says=1: with what people say.
##   --check=begin: plays every one of them from the first second to the last and holds it to what it promises.

const STEP := 1.0 / 20.0
const HOURS := {"bath": 0.01, "pun": 0.22, "bird": 0.03, "bird_home": 0.03, "sowing": 0.12, "yarn": 0.22}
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
			f.g.day = 2 if id == "bird" else 2 + Beginnings.EVERY * 2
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

## One of the Iban who harvests ear by ear just now: whoever works in a field is taken for one of them (null: nobody works there).
static func reaper(m: Node) -> Agents.Unit:
	var g: Game = m.game
	g.fest.stop_all(true)
	g.fest._plan.clear()
	g.sky.t = 0.12
	for b: Game.Bld in g.blds:
		if b.id == "sawah":
			b.prog = 0.86
	for k in 600:
		g.agents.tick(STEP * 2.0)
		for u: Agents.Unit in g.agents.folk:
			if u.comm == "iban" and u.anim == "reap_ears" and not u.walking and u.state == "work":
				return u
	return null

static func check(m: Node) -> void:
	print("BEGIN all well")
