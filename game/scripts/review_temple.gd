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
