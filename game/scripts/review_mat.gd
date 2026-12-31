class_name ReviewMat
extends RefCounted
## Pictures of the night of the long mat, moment by moment (LongMat; tools, never in play).
##   --mat=eve:40:8:0.5:2.4   scene : first second : pictures : seconds between them [: zoom [: hour [: dx [: dz]]]], ...
##   the day itself (GawaiDay): guests (at the ladder), dance (one at a time round the ranyai), band (the four players of the evening)
##   scenes: eve, after (the morning it is rolled up), before (what the eve was before), ground (no longhouse), fire
##   Each becomes one image, <shot>-<number>.png; --cols --cw --ch: how it is laid out; --rain=1, --level=2, --low=1 (Saver),
##   --natural=1 (nothing is jumped: they come walking and climb the ladder; the seconds count from the call).

const STEP := 1.0 / 20.0
const HOURS := {"eve": 0.5, "ground": 0.5, "after": 0.03, "before": 0.5, "fire": 0.54, "guests": 0.12, "dance": 0.24, "band": 0.5}

static func make(m: Node, id: String) -> Festival.Act:
	var f: Festival = m.game.fest
	match id:
		"eve", "ground": return LongMat.night(f)
		"fire": return HarvestFire.evening(f, "iban")
		"after": return LongMat.morning(f)
		"guests": return GawaiDay.guests(f)
		"dance": return GawaiDay.dance(f)
		"band": return GawaiDay.evening(f)
		"before": return FestActs.worship(f, "iban", 10)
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
	f.forced = "gawai" if id in ["guests", "dance", "band"] else "gawai:eve"
	f._day = g.day
	f._new_day()
	f._plan.clear()
	g.sky.t = float(HOURS[id]) if hour < -8.0 else hour
	f._slow = 0.0
	for b in g.blds:   # (a house turned away from the camera is one the feast is not held at)
		if b.id == "rumah_panjang":
			b.flip = id == "ground"
	run(m, 0.2)
	var walk: bool = m.arg("natural") != ""
	f.snap_for = 0 if walk else 3
	var a := make(m, id)
	f.run(a, "main")
	run(m, 0.3)
	f.snap_for = 0
	return a

static func strip(m: Node, spec: String, file: String) -> void:
	var g: Game = m.game
	g.set_process(false)
	g.fest.set_process(false)
	m.ui.visible = false
	if m.arg("low") != "":
		Prefs.low = true
	m.walk.talk_layer.modulate.a = 0.0
	if m.arg("level") != "":
		for b in g.blds:
			if b.id == "rumah_panjang":
				b.lvl = int(m.arg("level"))
				g._make_node(b)
	var list := spec.split(",")
	for k in list.size():
		var s := list[k].split(":")
		var a := stage(m, s[0], float(s[5]) if s.size() > 5 and s[5] != "" else (0.455 + float(s[1]) / DaySky.DAY_LEN if s[0] in ["eve", "ground"] else -9.0))
		if m.arg("rain") != "":
			g.sky.rain_strength = 1.0
		var tale := a as Staged.Tale
		if tale != null and m.arg("natural") == "":
			tale.jump(maxf(float(s[1]) - 2.0, 0.0))
			run(m, minf(2.0, float(s[1])))
		else:
			run(m, float(s[1]))
		var n := int(s[2])
		var cols := mini(n, int(m.arg("cols", "4")))
		var cell := Vector2i(int(m.arg("cw", "400")), int(m.arg("ch", "360")))
		var out := Image.create(cell.x * cols, cell.y * ceili(float(n) / cols), false, Image.FORMAT_RGB8)
		for q in n:
			if q > 0:
				run(m, float(s[3]))
			m.rig.target = Vector3(a.mid.x + (float(s[6]) if s.size() > 6 else 0.0), 0, a.mid.z + (float(s[7]) if s.size() > 7 else 0.0))
			m.rig._has_goal = false
			m.rig.zoom = float(s[4]) if s.size() > 4 and s[4] != "" else 3.2
			if m.arg("event") != "":   # (as the camera of an event frames it)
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
		print("MAT %s: clock %.1f, %d people, %d props, draw calls %d" % [list[k], tale.clock if tale != null else a.t, a.parts.size(), a.props.size(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		out.save_png(file.trim_suffix(".png") + ("" if list.size() == 1 else "-%d" % k) + ".png")
