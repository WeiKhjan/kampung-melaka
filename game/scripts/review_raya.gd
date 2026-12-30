class_name ReviewRaya
extends RefCounted
## Pictures of the stories of raya_nights.gd and raya_day.gd, moment by moment (tools, never in play), and their part of the check of
## the feasts (ReviewFeast).
##   --raya=pan:0:8:12:3.4,pan:52:8:0.6   scene : first second : pictures : seconds between them [: zoom [: hour]]
##   Each becomes one image, <shot>-<number>.png. --cols --cw --ch: how it is laid out; --rain=1: in the rain.

## scene -> [the feast, the hour, its class]
const SCENES := {"pan": ["raya:eve", 0.2], "ketupat": ["raya:eve", 0.34], "lemang": ["raya:eve", 0.3], "likur3": ["", 0.475], "likur2": ["", 0.475], "moon": ["raya:eve", 0.468], "drum": ["raya:eve", 0.5],
	"arch": ["raya:eve", 0.52], "rounds": ["raya:eve", 0.61], "pardon": ["raya", 0.09], "shares": ["haji", 0.06], "soup": ["haji", 0.23], "eve": ["raya:eve", 0.5]}
const STEP := 1.0 / 20.0

static func make(f: Festival, id: String) -> Festival.Act:
	match id:
		"pan": return RayaNights.pan(f)
		"ketupat": return RayaNights.ketupat(f, RayaNights.yards(f)[0])
		"lemang": return RayaNights.lemang(f, RayaNights.yards(f)[0])
		"likur3": return RayaNights.likur(f, 3)
		"likur2": return RayaNights.likur(f, 2)
		"moon": return RayaNights.moon(f)
		"drum": return RayaNights.drum(f)
		"arch": return RayaNights.arch(f)
		"rounds": return RayaNights.rounds(f)
		"pardon": return RayaDay.pardon(f)
		"shares": return RayaDay.shares(f)
		"soup": return RayaDay.soup(f)
	return null

static func stage(m: Node, id: String, hour := -9.0) -> Festival.Act:
	var g: Game = m.game
	var f: Festival = g.fest
	f.stop_all(true)
	Staged.Remains.sweep(m.get_tree())
	f.forced = SCENES[id][0] if SCENES[id][0] != "" else "none"
	RayaLamps.of(f).force = {"likur3": 3, "likur2": 5}.get(id, -1)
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
	for k in int(round(secs / STEP)):
		g.fest._process(STEP)
		g.agents.tick(STEP)

static func strip(m: Node, spec: String, file: String) -> void:
	var g: Game = m.game
	g.set_process(false)
	g.fest.set_process(false)
	m.ui.visible = false
	if m.arg("says") == "":
		m.walk.talk_layer.modulate.a = 0.0
	var k := 0
	for one: String in spec.split(","):
		var s := one.split(":")
		var a := stage(m, s[0], float(s[5]) if s.size() > 5 else -9.0)
		if m.arg("rain") != "":
			g.sky.rain_strength = 1.0
		if a == null:
			print("RAYA %s: nothing" % s[0])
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
			var off := Vector2.ZERO
			m.rig.target = Vector3(a.mid.x + off.x + float(m.arg("dx", "0")), 0, a.mid.z + off.y + float(m.arg("dz", "0")))
			if m.arg("who") != "" and tale != null and tale.part(m.arg("who")) != null:   # one of them in the middle
				var one_ := tale.part(m.arg("who")).u.pos
				m.rig.target = Vector3(one_.x, 0, one_.y)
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
		print("RAYA %s: clock %.1f, %d people, %d props, draw calls %d" % [one, tale.clock if tale != null else a.t, a.parts.size(), a.props.size(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		out.save_png(file.trim_suffix(".png") + ("" if spec.split(",").size() == 1 else "-%d" % k) + ".png")
		k += 1
