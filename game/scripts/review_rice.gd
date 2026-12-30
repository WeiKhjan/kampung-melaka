class_name ReviewRice
extends RefCounted
## Pictures of Kaamatan, moment by moment (RiceHome, RiceFeast; tools, never in play).
##   --rice=home:52:8:2:2.4   scene : first second : pictures : seconds between them [: zoom [: hour [: dx [: dz]]]], ...
##   scenes: home (the eve). The first second may be a stop of the march and a second there: field+12, bin-3.
##   Each becomes one image, <shot>-<number>.png; --cols --cw --ch: how it is laid out; --rain=1, --low=1 (Saver),
##   --natural=1 (nothing is jumped: they come walking; the seconds count from the call), --event=1 (as the camera frames it).

const STEP := 1.0 / 20.0
const HOURS := {"home": 0.445, "dance": 0.3, "gongs": 0.25, "jar": 0.48, "arms": 0.25}

static func make(m: Node, id: String) -> Festival.Act:
	var f: Festival = m.game.fest
	match id:
		"home": return RiceHome.evening(f)
		"gongs": return RiceFeast.gongs(f)
		"jar": return RiceFeast.jar(f)
		"arms": return RiceFeast.arms(f)
		"dance": return FestActs.dance(f, f.hall(), "sumazau", ["kadazan"], 8, 9)
	return null

static func run(m: Node, secs: float) -> void:
	var g: Game = m.game
	for k in int(round(secs / STEP)):
		g.fest._process(STEP)
		g.agents.tick(STEP)

static func stage(m: Node, id: String, hour := -9.0) -> Festival.Act:
	var g: Game = m.game
	var f: Festival = g.fest
	f.stop_all(true)
	f.forced = "kaamatan:eve" if id == "home" else "kaamatan"
	f._day = g.day
	f._new_day()
	f._plan.clear()
	g.sky.t = float(HOURS[id]) if hour < -8.0 else hour
	f._slow = 0.0
	run(m, 0.2)
	f.snap_for = 0 if m.arg("natural") != "" else 3
	var a := make(m, id)
	f.run(a, "main")
	run(m, 0.3)
	f.snap_for = 0
	return a

static func second(a: Festival.Act, what: String) -> float:
	for sign_: String in ["+", "-"]:
		if what.contains(sign_) and not what.begins_with("-"):
			return (a as ActMarch.Way).when(what.get_slice(sign_, 0), float(what.get_slice(sign_, 1)) * (1.0 if sign_ == "+" else -1.0))
	return float(what)

static func strip(m: Node, spec: String, file: String) -> void:
	var g: Game = m.game
	g.set_process(false)
	g.fest.set_process(false)
	m.ui.visible = false
	if m.arg("low") != "":
		Prefs.low = true
	m.walk.talk_layer.modulate.a = 0.0
	var list := spec.split(",")
	for k in list.size():
		var s := list[k].split(":")
		var fixed := s.size() > 5 and s[5] != ""
		var a := stage(m, s[0], float(s[5]) if fixed else -9.0)
		if a == null:
			print("RICE %s: there is no such scene here" % list[k])
			continue
		if m.arg("rain") != "":
			g.sky.rain_strength = 1.0
		var tale := a as Staged.Tale
		var from := second(a, s[1])
		if tale != null and m.arg("natural") == "":
			if not fixed:
				g.sky.t = float(HOURS[s[0]]) + (from + 8.0) / DaySky.DAY_LEN
			tale.jump(maxf(from - 2.0, 0.0))
			run(m, minf(2.0, from))
		else:
			run(m, from)
		var walk := a as ActMarch.Way
		if walk != null:
			var way := []
			for e: Array in walk.stops:
				way.append("%s %.1f-%.1f" % [e[0], e[1], e[2]])
			print("RICE way: %s, length %.1f, pace %.2f, %s" % [", ".join(way), walk._cum[-1], walk.pace, str(walk.line[0])])
		var n := int(s[2])
		var cols := mini(n, int(m.arg("cols", "4")))
		var cell := Vector2i(int(m.arg("cw", "400")), int(m.arg("ch", "360")))
		var out := Image.create(cell.x * cols, cell.y * ceili(float(n) / cols), false, Image.FORMAT_RGB8)
		for q in n:
			if q > 0:
				run(m, float(s[3]))
			if m.arg("cues") != "" and tale != null:   # what each figure is told
				for r: String in tale.role:
					var p := tale.part(r)
					if p != null:
						print("RICE %s %.1f %s %s %s" % [r, tale.clock, p.anim, p.u.anim, str((p.u.node.get_meta(&"rig") as Anim.Rig).cue)])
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
		print("RICE %s: clock %.1f, hour %.3f, %d people, %d props, draw calls %d" % [list[k], tale.clock if tale != null else a.t, g.fest.hour(), a.parts.size(), a.props.size(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		out.save_png(file.trim_suffix(".png") + ("" if list.size() == 1 else "-%d" % k) + ".png")
