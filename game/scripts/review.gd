class_name Review
extends RefCounted
## Capture helpers for checking how people move (only used from the command line, never in play).
##   --bench=<seconds>     how long a frame takes at the current zoom (--zoom=, --at=); prints BENCH ...

## Frame cost at the present view: the whole frame, all scripts together, and the part spent on people.
static func bench(m: Node, secs: float) -> void:
	RenderingServer.render_loop_enabled = true
	var tree := m.get_tree()
	for k in 20:
		await tree.process_frame
	var n := 0
	var cpu := 0.0
	var worst := 0
	var t0 := Time.get_ticks_usec()
	Agents.prof = 0
	Agents.prof_max = 0
	while Time.get_ticks_usec() - t0 < int(secs * 1e6):
		await tree.process_frame
		n += 1
		cpu += Performance.get_monitor(Performance.TIME_PROCESS)
	worst = Agents.prof_max
	var all := (Time.get_ticks_usec() - t0) / 1000.0
	print("BENCH zoom=%.1f frames=%d frame=%.1fms scripts=%.2fms people=%.2fms (worst %.2fms) folk=%d draws=%d" % [m.rig.zoom, n, all / n, cpu / n * 1000.0,
		Agents.prof / 1000.0 / n, worst / 1000.0, m.game.agents.folk.size(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])

static func _snap(m: Node, name_: String, frames := 2) -> void:
	for q in frames:
		await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png(m.arg("shot").replace(".png", "_" + name_ + ".png"))

static func _bld(g: Game, id: String) -> Game.Bld:
	for b in g.blds:
		if b.id == id:
			return b
	return null

## --layout=<id>[@lvl],...   the building alone with its own coordinates written on the ground (for choosing work spots)
static func layout(m: Node, what: String) -> void:
	var g: Game = m.game
	g.set_process(false)
	m.ui.visible = false
	for it in what.split(","):
		var id := it.get_slice("@", 0)
		var b := _bld(g, id)
		if b == null:
			print("no ", id)
			continue
		for o in g.blds:
			o.node.visible = o == b
		for u in g.agents.folk:
			u.node.visible = false
		var lvs := [int(it.get_slice("@", 1))] if "@" in it else [1, 2, 3]
		for lv: int in lvs:
			b.lvl = lv
			b.rice_stage = -1
			g._make_node(b)
			if b.rice:
				g._update_rice(b)
			var marks := Node3D.new()
			m.add_child(marks)
			var x := 0.0
			while x <= b.w() + 0.01:
				var z := 0.0
				while z <= b.d() + 0.01:
					var l := Label3D.new()
					var p := g.agents._world(b, x, z)
					l.position = Vector3(p.x, 0.03, p.y)
					l.text = "%s,%s" % [str(x).trim_prefix("0") if x > 0.0 else "0", str(z).trim_prefix("0") if z > 0.0 else "0"] if int(x * 2) % 2 == int(z * 2) % 2 else "+"
					l.pixel_size = 0.0042
					l.font_size = 22
					l.outline_size = 8
					l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
					l.no_depth_test = true
					marks.add_child(l)
					z += 0.5
				x += 0.5
			m.rig.enabled = false
			m.rig.target = b.center()
			m.rig._has_goal = false
			m.rig.zoom = maxf(b.w(), b.d()) * 1.25 + 0.9
			await _snap(m, "%s%d" % [id, lv], 3)
			marks.queue_free()

## --survey=<id>[@lvl],...   every beat of every worker place at a building, one row per place (shot_<id><lvl>.png)
static func survey(m: Node, what: String) -> void:
	var g: Game = m.game
	var a: Agents = g.agents
	g.set_process(false)
	m.ui.visible = false
	m.rig.enabled = false
	var cell := int(m.arg("cell", "250"))
	for it in what.split(","):
		var id := it.get_slice("@", 0)
		var b := _bld(g, id)
		if b == null:
			print("no ", id)
			continue
		if "@" in it:
			b.lvl = int(it.get_slice("@", 1))
			g._make_node(b)
		for o in g.blds:
			o.node.visible = o == b or o.id == "jalan"
		for l: Array in [a.clergy, a.guards, a.heroes, a.beasts]:
			for u: Agents.Unit in l:
				u.node.visible = false
		var crew: Array = []
		for u in a.folk:
			u.node.visible = false
			if u.work == b:
				crew.append(u)
		var n := D.slots(id, b.lvl)
		for u in a.folk:
			if crew.size() < n and u.work != b:
				crew.append(u)
		var idle: bool = m.arg("idle") != ""
		var most := 0
		var rows: Array = []
		for s in n:
			var l := Life.idle(m.arg("idle"), s) if idle else Life.work(id, b.lvl, s)
			var row: Array = []
			for q: Life.Beat in l:
				row.append([q, 0.35])
				if Chars.anim_info(q.anim).get("len", 1.0) > 6.0:
					row.append([q, 0.75])
			rows.append(row)
			most = maxi(most, row.size())
		var out := Image.create(most * cell, n * cell, false, Image.FORMAT_RGB8)
		for s in n:
			var u: Agents.Unit = crew[s]
			u.work = b
			u.slot = s
			u.state = "work"
			u.node.visible = true
			u.beats = Life.work(id, b.lvl, s)
			u.bk = 0
			u.pos = a._spot_of(b, u)
			for k in rows[s].size():
				var q: Life.Beat = rows[s][k][0]
				if q.at != "" and b.rice != null:
					b.prog = {"young": 0.12, "grow": 0.5, "ripe": 0.9}[q.at]
					b.rice_stage = -1
					g._update_rice(b)
				a._start_beat(u, b, q)
				if u.walking:
					u.pos = u.path[0]
				u.walking = false
				u.lift = q.y
				u.sl = q.y
				u.worn = ""
				u.anim = q.anim
				u.near = false
				if u.face != Vector2.ZERO:
					u.node.rotation.y = atan2(u.face.x, u.face.y)
				var ln: float = Chars.anim_info(q.anim).get("len", 1.0)
				u.clocked = false
				u.at = 1000.0 * ln + ln * float(rows[s][k][1]) - 0.5
				m.rig.zoom = float(m.arg("zoom", "2.4"))
				m.rig.target = Vector3(u.pos.x, 0, u.pos.y)
				m.rig._has_goal = false
				for f in 3:
					a._animate(u, 0.1667)
				for f in 2:
					await RenderingServer.frame_post_draw
				var im: Image = m.get_viewport().get_texture().get_image()
				im.convert(Image.FORMAT_RGB8)
				var w := int(im.get_height() * float(m.arg("crop", "0.62")))
				im = im.get_region(Rect2i((im.get_width() - w) / 2, (im.get_height() - w) / 2, w, w))
				im.resize(cell, cell, Image.INTERPOLATE_LANCZOS)
				out.blit_rect(im, Rect2i(0, 0, cell, cell), Vector2i(k * cell, s * cell))
			u.node.visible = false
		out.save_png(m.arg("shot").replace(".png", "_%s%d.png" % [id, b.lvl]))

static func _find(g: Game, who: String, anim: String) -> Agents.Unit:
	var a := g.agents
	var id := who.get_slice("/", 0)
	var nth := int(who.get_slice("/", 1)) if "/" in who else -1
	var l: Array = a.folk
	match id:
		"child", "elder": l = a.kin
		"clergy": l = a.clergy
		"guard": l = a.guards
	for u: Agents.Unit in l:
		if not u.node.visible or (nth >= 0 and u.slot != nth and l == a.folk):
			continue
		if anim != "" and not (u.anim in anim.split("+")):
			continue
		var ok := id == "any" or id == "clergy" or id == "guard" or (id == "child" and u.age == 0) or (id == "elder" and u.age == 2)
		ok = ok or (u.work != null and u.work.id == id) or (id.begins_with("guest:") and u.visit != null and u.visit.id == id.substr(6)) or u.state == id
		if ok and (id != "clergy" or nth < 0 or a.clergy.find(u) == nth):
			return u
	return null

## --film=<who>[/n]   a film strip (one picture) of somebody going about their life: a building id, child, elder, clergy, guard,
## guest:<id>, any, or a state such as haul. --when=<anim>[+<anim>] waits until somebody is doing that. --n=8 pictures, --every= seconds
## apart, --cell= pixels, --cols=, --crop=, --zoom=. --card shows the follow card. --steps="<x>,<y>:<secs>;greet;sit;..." walks
## them about instead (stick directions and buttons).
static func film(m: Node, who: String) -> void:
	var g: Game = m.game
	var w: Walk = m.walk
	var want: String = m.arg("when")
	RenderingServer.render_loop_enabled = false
	var u: Agents.Unit = _find(g, who, want)
	var t0 := Time.get_ticks_msec()
	m.rig.zoom = 6.0
	while u == null and Time.get_ticks_msec() - t0 < int(m.arg("find", "90")) * 1000:
		await m.get_tree().process_frame
		u = _find(g, who, want)
	if u == null:
		print("FILM nobody: ", who, " ", want)
		return
	w.open(u)
	w.follow()
	w._glide = false
	var z := float(m.arg("zoom", "3.0"))
	m.rig.zoom = z
	m.rig.target = Vector3(u.pos.x, 0, u.pos.y)
	var steps: Array = []
	if m.arg("steps") != "":
		w.walk()
		w._glide = false
		steps = Array(m.arg("steps").split(";"))
	var n := int(m.arg("n", "8"))
	var cols := int(m.arg("cols", str(n)))
	var cell := int(m.arg("cell", "240"))
	var every := float(m.arg("every", "1.0"))
	var out := Image.create(cols * cell, ((n + cols - 1) / cols) * cell, false, Image.FORMAT_RGB8)
	var left := 0.0
	print("FILM %s %s age %d at %s, %s" % [g.agents.name_of(u), u.kind, u.age, u.pos, u.state])
	for k in n:
		var wait := every if k > 0 else 0.5
		while wait > 0.0:
			while left <= 0.0 and not steps.is_empty():
				var s: String = steps.pop_front()
				if ":" in s:
					w.auto = Vector2(float(s.get_slice(",", 0)), float(s.get_slice(":", 0).get_slice(",", 1)))
					left = float(s.get_slice(":", 1))
				else:
					w.auto = Vector2.ZERO
					w._do(s)
					left = 0.4
			await m.get_tree().process_frame
			var d := m.get_process_delta_time()
			wait -= d
			left -= d
			if left <= 0.0 and steps.is_empty() and w.mode == "walk":
				w.auto = Vector2.ZERO
		RenderingServer.render_loop_enabled = true
		for q in 2:
			await RenderingServer.frame_post_draw
		var im: Image = m.get_viewport().get_texture().get_image()
		RenderingServer.render_loop_enabled = false
		im.convert(Image.FORMAT_RGB8)
		var c := int(minf(im.get_width(), im.get_height()) * float(m.arg("crop", "0.7")))
		im = im.get_region(Rect2i((im.get_width() - c) / 2, (im.get_height() - c) / 2, c, c))
		im.resize(cell, cell, Image.INTERPOLATE_LANCZOS)
		out.blit_rect(im, Rect2i(0, 0, cell, cell), Vector2i((k % cols) * cell, (k / cols) * cell))
		if m.arg("say") != "":
			print("  ", k, " ", u.state, " ", u.anim, " ", L.t(Life.doing(u)), " ", u.pos, " lift %.2f" % u.lift)
	out.save_png(m.arg("shot"))
