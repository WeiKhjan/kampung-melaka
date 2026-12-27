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
	print("BENCH zoom=%.1f frames=%d frame=%.1fms scripts=%.2fms people=%.2fms (worst %.2fms) folk=%d draws=%d prims=%d" % [m.rig.zoom, n, all / n, cpu / n * 1000.0,
		Agents.prof / 1000.0 / n, worst / 1000.0, m.game.agents.folk.size(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])

## --weigh=1   where the triangles are: per kind of thing on the map, largest first (each counts twice when it casts a shadow).
static func weigh(m: Node) -> void:
	var sum := {}
	var t: Terrain = m.terrain
	for mi: Node in m.find_children("*", "GeometryInstance3D", true, false):
		if not (mi as Node3D).is_visible_in_tree():
			continue
		var mesh: Mesh = null
		var n := 1
		if mi is MultiMeshInstance3D:
			mesh = mi.multimesh.mesh
			n = mi.multimesh.instance_count if mi.multimesh.visible_instance_count < 0 else mi.multimesh.visible_instance_count
		elif mi is MeshInstance3D:
			mesh = mi.mesh
		if mesh == null:
			continue
		var tri := 0
		for k in mesh.get_surface_count():
			tri += (mesh.surface_get_array_index_len(k) if mesh is ArrayMesh and mesh.surface_get_array_index_len(k) > 0 else 384) / 3
		var key := "other"
		if t.is_ancestor_of(mi):
			key = "plants " + str(t._names.get(mi.multimesh, "?")) if mi is MultiMeshInstance3D else "land"
		else:
			for b in m.game.blds:
				if b.node.is_ancestor_of(mi):
					key = "house " + b.id
			for l: Array in [m.game.agents.folk, m.game.agents.kin, m.game.agents.clergy, m.game.agents.guards]:
				for u: Agents.Unit in l:
					if u.node.is_ancestor_of(mi):
						key = "people"
		var e: Array = sum.get(key, [0, 0])
		sum[key] = [e[0] + tri * n * (2 if mi.cast_shadow else 1), e[1] + n]
	var keys := sum.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return sum[a][0] > sum[b][0])
	for k: String in keys.slice(0, 40):
		print("WEIGH %-22s %8d  x%d" % [k, sum[k][0], sum[k][1]])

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
	if m.arg("brief") != "":   # stand: no tree between the camera and the people
		for n: Node in g.terrain.find_children("*", "MultiMeshInstance3D", true, false):
			(n as Node3D).visible = false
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
			if m.arg("brief") != "" and not row.is_empty():   # stand: --brief=1: only the first thing each of them does
				row = [row[0]]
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
					u.pos = u.path[u.path.size() - 1]   # stand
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
				for f in (9 if k == 0 else 2):   # stand: the camera glides there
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
	if m.arg("settle") != "":   # let the crowd of the demo's first moments spread out
		await m.get_tree().create_timer(float(m.arg("settle"))).timeout
	if who == "all":
		await _all(m)
		return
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
		steps = Array(m.arg("steps").split("_"))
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
				if s.begins_with("to="):   # set down before a building, beside somebody, or by a cat
					var at := s.substr(3)
					if at == "friend":
						for f: Agents.Unit in g.agents.folk:
							if f != u and f.node.visible and f.state in ["idle", "chat", "rest", "stroll", "to_work"]:
								u.pos = f.pos + Vector2(0.5, 0.1)
								break
					elif at == "cat":
						for p: Kin.Pet in g.agents.kith.pets:
							if p.cat:
								u.pos = p.pos + Vector2(0.3, 0.2)
								break
					else:
						for b in g.blds:
							if b.id == at:
								u.pos = g.door(b)
								if s.contains("jeti"):
									u.pos = g.agents._world(b, 1.2, 1.9)
									u.lift = 0.26
								if at == "taman":
									u.pos = g.agents._world(b, 1.75, 1.95)
								break
					m.rig.target = Vector3(u.pos.x, 0, u.pos.y)
					left = 0.3
				elif ":" in s:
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
		if m.arg("full") != "":   # whole frames, interface and all: <shot>_0.png ...
			im.save_png(m.arg("shot").replace(".png", "_%d.png" % k))
			continue
		var c := int(minf(im.get_width(), im.get_height()) * float(m.arg("crop", "0.7")))
		im = im.get_region(Rect2i((im.get_width() - c) / 2, (im.get_height() - c) / 2, c, c))
		im.resize(cell, cell, Image.INTERPOLATE_LANCZOS)
		out.blit_rect(im, Rect2i(0, 0, cell, cell), Vector2i((k % cols) * cell, (k / cols) * cell))
		if m.arg("say") != "":
			print("  ", k, " ", u.state, " ", u.anim, " ", L.t(Life.doing(u)), " ", u.pos, " lift %.2f" % u.lift)
	out.save_png(m.arg("shot"))

## Things done with one's own props or none, which can be done a step to the side as well.
const LOOSE := ["wipe_brow", "sweep", "winnow", "pan", "smelt", "cast_tin", "carve", "polish", "split_wood", "saw_log", "grind", "brew", "stir", "fan_fire", "wash", "water_plants",
	"feed", "squat", "talk", "pestle", "count", "chop_food", "tarik", "forge", "mine", "work", "plant", "harvest", "sow", "thresh", "net_mend", "study", "hang", "idle", "drink", "look_up"]
const NO_PROP := ["wipe_brow", "sweep", "winnow", "feed", "squat", "talk", "pestle", "idle", "drink", "look_up", "polish", "tarik"]

## --audit=1: every worker's place against the model of the building: is there a floor at that height, is the figure hidden from the
## close camera by the house itself, do two workers ever stand closer than a body's width. Whatever is not at home where the
## routine puts it is moved a step aside, and the result is written to scripts/life_spots.gd (run it again after a model or a
## routine has changed). --plan=<id>[@lvl] prints the floor plan instead.
static var _dolls := {}

## The best place near `at` for somebody who does all of `does` ([animation, seat, facing]) there: [place, what is still wrong with it].
static func _settle(m: Node, t: Stand.Tris, gr: Solid.Grid, b: Game.Bld, kind: String, at: Vector3, does: Array, season: String, reach: float, me: String, taken: Array, dir: Vector3) -> Array:   # stand
	if not _dolls.has(kind):
		_dolls[kind] = Chars.make(kind, 0, 1)
		Chars.set_seed(_dolls[kind], 0)
		m.add_child(_dolls[kind])
	var shapes: Array = []
	for d: Array in does:
		shapes.append([Stand.shape(_dolls[kind], kind, d[0], d[1], d[2]), Chars.anim_info(d[0]).get("lying", false)])
	if me[0] == "s":   # now and then they rest there as well
		shapes.append([Stand.shape(_dolls[kind], kind, "sit_floor", "floor", does[0][2]), false])
		shapes.append([Stand.shape(_dolls[kind], kind, "sit_bench", "", does[0][2]), false])
		shapes.append([Stand.shape(_dolls[kind], kind, "look_up", "", does[0][2]), false])
	var pier := b.id in Solid.ON_WATER
	var front := Vector2(sin(does[0][2]), cos(does[0][2])) * (0.0 if does[0][0] in NO_PROP or me[0] != "s" else 0.24)
	var stool: bool = does[0][1] == "stool"
	var opts: Array = []
	var n := int(round(reach / 0.05))
	for dz in range(-n, n + 1):
		for dx in range(-n, n + 1):
			var c := sqrt(dx * dx + dz * dz) * 0.05
			if c > reach + 0.01:
				continue
			var x := at.x + dx * 0.05
			var z := at.z + dz * 0.05
			if n > 0 and (dx != 0 or dz != 0) and (x < 0.12 or z < 0.12 or x > b.w() - 0.12 or z > b.d() + (0.8 if pier else -0.02)):
				continue
			c *= 1.0 if reach > 0.25 else 3.0
			var f := Stand.footing(t, x, at.y + 0.02, z, 0.2 if not stool else 0.02)
			var y := f.x
			if stool:
				y = at.y
			elif f.y > 0.05:
				c += 1.5
			elif absf(y - at.y) > 0.04:
				c += 0.45
			if absf(Solid.level(gr, Vector2(x, z), y) - y) > 0.06:   # on a rail or a chest
				c += 5.0
			if b.id == "lombong" and y < 0.004:   # on the trodden yard: a mine may lie right at a stream
				c += 3.0
			if pier and y < 0.1:
				c += 5.0
			if front != Vector2.ZERO:   # what they work on stands before them
				var o := Stand.footing(t, x + front.x, y, z + front.y, 0.1)
				if (o.x - y) > 0.04 or o.y > 0.05:
					c += 0.7
			if Solid.hides(gr, x, z, maxf(y, 0.0), dir):
				c += 1.0
			for e: Array in taken:
				if e[0] == me or not (season == "" or e[2] == "" or e[2] == season):
					continue
				var d: float = (e[1] as Vector2).distance_to(Vector2(x, z))
				if d < 0.36:
					c += (0.36 - d) * 4.0 + (3.0 if d < 0.22 else 0.0)
				if d < 0.62 and me[0] == "s":   # one right behind the other as the camera sees them
					c += maxf(0.0, 0.2 - absf(x - z - (e[1] as Vector2).x + (e[1] as Vector2).y) * 0.7071) * 2.5
				d = (e[3] as Vector2).distance_to(Vector2(x, z))
				if d < 0.24:
					c += (0.24 - d) * 3.0
				d = (e[1] as Vector2).distance_to(Vector2(x, z) + front)
				if d < 0.24:
					c += (0.24 - d) * 3.0
			opts.append([c, Vector3(x, y, z)])
	opts.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	var best := at
	var cost := 1e9
	for o: Array in opts:
		if o[0] >= cost:
			break
		var c: float = o[0]
		for k in shapes.size():
			var d: float = Stand.worst(t, shapes[k][0], shapes[k][1], o[1])[0]
			if d > 0.022:
				c += 2.0 + d * 20.0
				if c >= cost:
					break
		if c < cost:
			cost = c
			best = o[1]
	taken.append([me, Vector2(best.x, best.z), season, Vector2(best.x, best.z) + front])
	return [best, cost]

static func audit(m: Node) -> void:
	var dir := Vector3(1.0, 0.6, 1.0).normalized()
	var plan: String = m.arg("plan")
	var lines: Array[String] = []
	Life.raw = true
	for id: String in D.B:
		if D.is_decor(id) or id == "jalan" or (plan != "" and plan.get_slice("@", 0) != id) or (m.arg("only") != "" and not (id in m.arg("only").split(","))):
			continue
		for lvl in range(1, D.max_lvl(id) + 1):
			if plan != "" and "@" in plan and int(plan.get_slice("@", 1)) != lvl:
				continue
			var b := Game.Bld.new()
			b.id = id
			b.lvl = lvl
			b.mesh = MeshInstance3D.new()
			b.mesh.mesh = Models.mesh(id, lvl, 0)
			var gr := Solid.of(b)
			while not gr.ready:
				Solid.work(50.0)
			if plan != "":
				print("%s@%d  floor in tenths (. ground, # blocked, letters = hidden from the camera), 0.1 apart, z down" % [id, lvl])
				for z in gr.h:
					var line := "%4.1f " % (z * 0.1)
					for x in gr.w:
						var f := Solid.floor_at(gr, x * 0.1 + 0.05, z * 0.1 + 0.05, 0.4, 0.3)
						var c := "#" if f < 0.0 else ("." if f < 0.05 else str(int(round(f * 10.0))))
						if f >= 0.0 and Solid.hides(gr, x * 0.1 + 0.05, z * 0.1 + 0.05, f, dir):
							c = "o" if f < 0.05 else char(97 + int(round(f * 10.0)))
						line += c
					print(line)
				continue
			# stand: every place is tried with the posed body itself (Stand), not with the plan of the house alone
			var t := Stand.tris(b.mesh.mesh)
			var taken: Array = []   # [who, place, season, front]
			var ag: Agents = m.game.agents
			b.i = 0
			b.j = 0
			var spots := ag._spots(b)
			if Agents.LEADER.has(id):
				var q := Agents.leader_at(id, lvl)
				var does: Array = []
				var f: float = q[3]
				for e: Life.Beat in Life.keeper(id):
					f = e.face if e.turn else f
					does.append([e.anim, e.seat, f])
				var v := _settle(m, t, gr, b, D.COMM_INFO[D.B[id]["faith"]]["leader"], Vector3(q[0], q[2], q[1]), does, "", 0.4, "leader", taken, dir)
				if v[0].distance_to(Vector3(q[0], q[2], q[1])) > 0.012:
					lines.append('\t"%s@%d/keeper": Vector3(%.2f, %.3f, %.2f),' % [id, lvl, v[0].x, v[0].y, v[0].z])
				if v[1] > 0.9:
					print("  still bad: %s@%d keeper %s cost %.2f" % [id, lvl, v[0], v[1]])
			var g_does := {"eat": ["eat"], "shop": ["haggle"], "browse": ["talk", "look_up"], "drink": ["drink", "laugh"], "square": ["dance_free", "talk"], "pray": ["doa"] if id != "tokong" else ["incense", "kneel_pray"], "garden": ["look_up", "talk"], "pub": ["drink", "laugh"]}
			for k in spots.size():
				var q: Array = spots[k]
				if q[5] == "bed":
					taken.append(["g%d" % k, Vector2(q[0], q[1]), "", Vector2(q[0], q[1])])
					continue
				var does: Array = []
				for e: String in g_does[q[5]]:
					does.append([e, q[4], q[3]])
				var reach: float = 0.0 if q[4] == "stool" else float({"eat": 0.1, "shop": 0.2}.get(q[5], 0.6))   # (a stool stays where it is)
				var v := _settle(m, t, gr, b, "cina", Vector3(q[0], q[2], q[1]), does, "", reach, "g%d" % k, taken, dir)
				if v[0].distance_to(Vector3(q[0], q[2], q[1])) > 0.012:
					lines.append('\t"%s@%d/g%d": Vector3(%.2f, %.3f, %.2f),' % [id, lvl, k, v[0].x, v[0].y, v[0].z])
				if v[1] > 0.9:
					print("  still bad: %s@%d guest %d %s %s -> %s cost %.2f" % [id, lvl, k, q[5], Vector2(q[0], q[1]), v[0], v[1]])
			for s in (D.slots(id, lvl) if Life.WORK.has(id) else 0):
				var l := Life.work(id, lvl, s)
				var f := 0.0
				for k in l.size():
					var q: Life.Beat = l[k]
					f = q.face if q.turn else f
					if q.here:
						continue
					var does: Array = []
					var fk := f
					for n in range(k, l.size()):   # and what is done there after it
						if n > k and not l[n].here:
							break
						fk = l[n].face if l[n].turn else fk
						does.append([l[n].anim, l[n].seat, fk])
					var reach := 0.0 if q.anim == "draw_water" else 0.7 if q.anim in LOOSE and not (q.y > 0.1 and id != "jeti") else (0.3 if q.anim in LOOSE else 0.12)
					var at := Vector3(q.x, q.y, q.z)
					var v := _settle(m, t, gr, b, "petani", at, does, q.at, reach, "s%d" % s, taken, dir)
					if v[0].distance_to(at) > 0.012:
						lines.append('\t"%s@%d/%d/%d": Vector3(%.2f, %.3f, %.2f),' % [id, lvl, s, k, v[0].x, v[0].y, v[0].z])
					if v[1] > 0.9:
						print("  still bad: %s@%d #%d/%d %s %s -> %s  cost %.2f" % [id, lvl, s, k, q.anim, at, v[0], v[1]])
	Life.raw = false
	if plan == "" and m.arg("only") == "":
		var f := FileAccess.open("res://scripts/life_spots.gd", FileAccess.WRITE)
		f.store_string("class_name LifeSpots\nextends RefCounted\n## Made by --audit=1 (see Review.audit): where a beat of a working routine really takes place at one level of a building, when the place\n## in Life.WORK is taken, blocked or out of sight there. \"<id>@<level>/<worker>/<beat>\": (x, height, z); /g<n>: a guest, /keeper: the leader.\nconst AT := {\n" + "\n".join(lines) + "\n}\n")
		f.close()
		print("moved ", lines.size())

## --check=director: hands a few people of every kind to an outside director for a while and gives them back; prints what is wrong.
static func check_director(m: Node) -> void:
	var g: Game = m.game
	var a := g.agents
	var who: Array = []
	for l: Array in [a.folk.slice(0, 12), a.kin.slice(0, 4), a.clergy.slice(0, 3), a.guards.slice(0, 3), a.heroes.slice(0, 1)]:
		who.append_array(l)
	for u: Agents.Unit in who:
		u.director = m
	await m.get_tree().create_timer(0.5).timeout
	var at := {}
	for u: Agents.Unit in who:
		u.pos += Vector2(0.3, 0.2)
		at[u] = [u.pos, u.node.position]
	await m.get_tree().create_timer(6.0).timeout
	var bad := 0
	for u: Agents.Unit in who:
		if at[u][0] != u.pos or at[u][1] != u.node.position or u.state != "led" or a._guest(u.visit, u.place) == u if u.visit != null else false:
			bad += 1
			print("  moved while directed: ", u.role, " ", u.state)
		u.director = null
	await m.get_tree().create_timer(40.0).timeout
	for u: Agents.Unit in who:
		print("  %s %s: %s %s, moved %.1f" % [u.role, a.name_of(u), u.state, u.anim, (at[u][0] as Vector2).distance_to(u.pos)])
	print("director check: %d people, %d wrong" % [who.size(), bad])

## --check=fields: how many people walk through standing rice (or anything else that is not a way) in two minutes.
static func check_fields(m: Node) -> void:
	var g: Game = m.game
	var seen := {}
	for k in 240:
		await m.get_tree().create_timer(0.5).timeout
		for u: Agents.Unit in g.agents.folk:
			if u.vel < 0.1 or not (u.state in ["haul", "to_work", "stroll", "ev_walk", "home", "pickup", "to_tree"]):
				continue
			var b: Game.Bld = g.occ.get(Vector2i(int(u.pos.x), int(u.pos.y)))
			if b != null and b.id != "jalan" and b != u.work and b != u.home and b != u.visit and b != u.src and b != u.dst:
				var key: String = u.state + " " + b.id
				seen[key] = int(seen.get(key, 0)) + 1
	print("samples of people crossing a building that is not theirs: ", seen)

## --check=save: names, households and children survive a save and a load; a save from before they were written loads too.
## (Writes the save file: run it with XDG_DATA_HOME set to an empty folder.)
static func check_save(m: Node) -> void:
	var g: Game = m.game
	g.SAVE_OFF = false
	g.settled = true
	var a := g.agents
	var who := func() -> Array:
		var l: Array = []
		for u: Agents.Unit in a.folk:
			l.append("%s|%s|%s|%d|%d|%s|%d|%d|%d|%d" % [u.comm, u.fem, a.name_of(u), u.variant, u.hh, u.work.id if u.work != null else "-", u.pid, u.since, u.wed, u.kid])   # (and their lives: Story)
		var kids := 0
		for u: Agents.Unit in a.kin:
			l.append("kin %s|%s|%s|%d" % [u.comm, u.fem, a.name_of(u), u.age])
			kids += 1
		l.sort()
		return l
	# the kampung's memory goes into the save too: give it something to remember
	for k in 60:   # (what the kampung has is written down first, so that nothing new turns up after loading)
		g.story._scan()
	g.story.name = "Kampung Melati"
	g.story.wedding(g.founder(), "")
	g.story.birth(g.founder(), "")
	g.story.goods["silk"] = g.day
	g.story.find("kancil", "")
	g.story.done["photo1"] = g.day
	var tale := func() -> String:
		var st := g.story
		var married := 0
		for u: Agents.Unit in a.folk:
			if u.wed > 0 and a.by_pid(u.wed) != null and a.by_pid(u.wed).wed == u.pid:
				married += 1
		var got: Array = st.goods.keys()
		var reached: Array = st.done.keys()
		got.sort()
		reached.sort()
		return "name=%s log=%d cards=%d goods=%s done=%s births=%d married=%d santai=%s" % [st.name, st.log.size(), st.seen.size(), str(got), str(reached), g.fest.events.births.size(), married, g.santai]
	var told: String = tale.call()
	var was: Array = who.call()
	g.save_game()
	var empty := func() -> void:   # as when the game starts
		for b in g.blds.duplicate():
			if b.node != null:
				b.node.queue_free()
		g.blds.clear()
		g.occ.clear()
		a.clear_all()
		a.folk.clear()
	empty.call()
	print("load: ", g.load_game())
	await m.get_tree().create_timer(2.0).timeout
	var now: Array = who.call()
	var same := 0
	for s: String in was:
		if s in now:
			same += 1
	print("people before %d, after %d, the same %d" % [was.size(), now.size(), same])
	print("story before: ", told)
	print("story after:  ", tale.call())
	print("story the same: ", told == tale.call())
	if same < was.size():
		for s: String in was:
			if not (s in now):
				print("  lost ", s)
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Game.SAVE_PATH))
	print("size of folk+kin in the save: ", JSON.stringify(d["folk"]).length() + JSON.stringify(d["kin"]).length(), " of ", JSON.stringify(d).length())
	d.erase("folk")
	d.erase("kin")
	var f := FileAccess.open(Game.SAVE_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	empty.call()
	d.erase("story")   # and from before there was a book
	d.erase("santai")
	f = FileAccess.open(Game.SAVE_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	empty.call()
	print("load an older save: ", g.load_game())
	await m.get_tree().create_timer(4.0).timeout
	print("people now ", who.call().size(), ", e.g. ", who.call()[0])
	print("story of an older save: ", tale.call(), " quiet=", g.story.quiet, " first line: ", g.story.text(g.story.log[0]) if not g.story.log.is_empty() else "-")

## --film=all [--only=<id>,...]: one still of somebody at work in every kind of building that has workers, and of those who keep the places of worship.
static func _all(m: Node) -> void:
	var g: Game = m.game
	var w: Walk = m.walk
	var ims: Array = []
	var ids: Array = Life.WORK.keys().filter(func(k: String) -> bool: return not ("@" in k)) + ["balak", "clergy/0", "clergy/1", "clergy/2", "clergy/3", "clergy/4", "guard"]
	if m.arg("only") != "":
		ids = Array(m.arg("only").split(","))
	for id: String in ids:
		if id == "balak" and m.arg("only") == "" and ims.size() < 5:
			continue
		var u: Agents.Unit = null
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < (6000 if m.arg("only") == "" else 40000):
			await m.get_tree().process_frame
			for v: Agents.Unit in (g.agents.folk if not ("/" in id or id == "guard") else []):
				if v.work != null and v.work.id == id and v.state in ["work", "chop", "yard"] and not v.walking and not (v.anim in ["idle", "talk", "wipe_brow", "walk"]):
					u = v
					break
			if u == null and ("/" in id or id == "guard"):
				u = _find(g, id, "")
			if u != null:
				break
		if u == null:
			print("nobody at ", id)
			continue
		w.open(u)
		w.follow()
		w._glide = false
		m.rig.zoom = 2.7
		m.rig.target = Vector3(u.pos.x, 0, u.pos.y)
		await m.get_tree().create_timer(1.6).timeout
		RenderingServer.render_loop_enabled = true
		for q in 2:
			await RenderingServer.frame_post_draw
		var im: Image = m.get_viewport().get_texture().get_image()
		RenderingServer.render_loop_enabled = false
		im.convert(Image.FORMAT_RGB8)
		var c := int(minf(im.get_width(), im.get_height()) * 0.72)
		im = im.get_region(Rect2i((im.get_width() - c) / 2, (im.get_height() - c) / 2, c, c))
		im.resize(320, 320, Image.INTERPOLATE_LANCZOS)
		ims.append(im)
		print("ALL %d %s %s %s" % [ims.size(), id, u.anim, Life.doing(u)])
	var out := Image.create(6 * 320, ((ims.size() + 5) / 6) * 320, false, Image.FORMAT_RGB8)
	for k in ims.size():
		out.blit_rect(ims[k], Rect2i(0, 0, 320, 320), Vector2i((k % 6) * 320, (k / 6) * 320))
	out.save_png(m.arg("shot"))

## --check=hands: how many hands are at work on average over a day, building by building (to compare two versions of the game).
static func check_hands(m: Node) -> void:
	var g: Game = m.game
	Engine.time_scale = 12.0
	var sum := {}
	var n := 0
	var t := 0.0
	while t < 720.0:
		await m.get_tree().process_frame
		t += m.get_process_delta_time()
		n += 1
		for b in g.blds:
			if b.eff > 0.0:
				sum[b.id] = float(sum.get(b.id, 0.0)) + b.eff
	var all := 0.0
	var line := ""
	for id: String in sum:
		all += float(sum[id]) / n
		line += "%s %.2f  " % [id, float(sum[id]) / n]
	print("HANDS %.2f  | " % all, line)

## --check=tavern: two evenings and nights of a town (use --demo=city --t=0.45 --speed=20): who sits in the tavern, who keeps it, who
## walks home swaying, who is still out after bedtime; and what happens when somebody of a community that abstains is sent there
## all the same. Prints "bad" lines for anything that should not be.
## --check=watch (with --demo=city): the night watch. Guards are up on the tower at night and off it by day, the
## tower shoots only with a guard on it, raiders set out only at night and whoever is still here at dawn leaves.
static func check_watch(m: Node) -> void:
	var g: Game = m.game
	var a := g.agents
	var tw: Game.Bld = g.find("menara")
	var bad := 0
	if tw == null:
		print("WATCH no tower in this town")
		return
	var c := Vector2(tw.i + 0.5, tw.j + 0.5)
	var crew := func() -> Array:
		var l: Array = []
		for u: Agents.Unit in a.folk:
			if u.work == tw:
				l.append(u)
		return l
	var run := func(secs: float) -> void:
		var left := secs
		while left > 0.0:
			await m.get_tree().process_frame
			left -= m.get_process_delta_time()
	g.sky.speed = 1.0
	Engine.time_scale = 6.0
	# 1. by day nobody is up there
	g.sky.t = 0.2
	await run.call(40.0)
	var up := 0
	for u: Agents.Unit in crew.call():
		if u.pos.distance_to(c) < 0.7 and u.lift > 1.0:
			up += 1
	print("WATCH day: %d of %d guards on the tower (want 0), marker '%s'" % [up, tw.workers, g.idle_reason(tw)])
	if up > 0 or g.idle_reason(tw) != "":
		bad += 1
	# 2. no raid sets out by day
	g.raid_cd = 0.0
	await run.call(20.0)
	print("WATCH day raid: raid %s foes %d (want none)" % [not a.raid.is_empty(), a.foes.size()])
	if not a.raid.is_empty() or a.has_foe():
		bad += 1
	# 3. at night they are at their posts
	g.raid_cd = 9999.0
	g.sky.t = 0.6
	await run.call(120.0)
	up = 0
	for u: Agents.Unit in crew.call():
		print("   guard %s at %.2f from the tower, height %.2f, %s / %s" % [a.name_of(u), u.pos.distance_to(c), u.lift, u.state, u.anim])
		if u.pos.distance_to(c) < 0.7 and u.lift > 1.0:
			up += 1
	print("WATCH night t=%.2f: %d of %d guards on the tower" % [g.sky.t, up, tw.workers])
	if up < tw.workers:
		bad += 1
	# 4. a manned tower shoots, an empty one does not
	var shot := func(secs: float) -> int:
		var n := 0
		var left := secs
		a.spawn_tiger()
		var f: Agents.Unit = a.foes[a.foes.size() - 1]
		f.hp = 9999.0
		f.hp_max = f.hp
		var was: float = tw.cd
		while left > 0.0:
			await m.get_tree().process_frame
			left -= m.get_process_delta_time()
			if not a.foes.has(f):
				break
			f.pos = c + Vector2(2.0, 2.0)
			f.hp = 9999.0
			if tw.cd > was + 0.5:
				n += 1
			was = tw.cd
		if a.foes.has(f):
			f.dead = true
			a._vanish(f)
			a.foes.erase(f)
		return n
	var with: int = await shot.call(12.0)
	var had: int = tw.workers
	while tw.workers > 0:
		g.assign(tw, -1)
	var def0: float = g.defence()
	var without: int = await shot.call(12.0)
	for k in had:
		g.assign(tw, 1)
	print("WATCH arrows: %d with guards, %d with none; defence %.1f with none, %.1f with guards" % [with, without, def0, g.defence()])
	if with == 0 or without > 0 or g.defence() <= def0:
		bad += 1
	# 5. a raid at night; at first light whoever is left runs
	g.sky.t = 0.72
	a.spawn_raid(3)
	var waited := 0.0
	while a.foes.is_empty() and waited < 200.0:
		await m.get_tree().process_frame
		waited += m.get_process_delta_time()
	var here := a.foes.size()
	g.sky.t = 0.968
	await run.call(12.0)
	var staying := 0
	for f: Agents.Unit in a.foes:
		if f.state != "leave":
			staying += 1
	print("WATCH dawn t=%.2f: %d raiders ashore in the night, %d still attacking after first light (want 0), raid at sea: %s" % [g.sky.t, here, staying, not a.raid.is_empty() and not a.raid["spawned"]])
	if staying > 0:
		bad += 1
	Engine.time_scale = 1.0
	print("WATCH all well" if bad == 0 else "WATCH %d wrong" % bad)

static func check_tavern(m: Node) -> void:
	var g: Game = m.game
	var a := g.agents
	var seen := {"guest": {}, "keeper": {}, "tipsy": {}, "sway": {}}
	var bad := 0
	var late := 0.0
	var cups := 0
	var left := 2
	var was: float = g.sky.t
	var up := 0
	var out_late := {}
	g.sky.speed = 1.0   # (--t= stops the clock)
	while left > 0:
		await m.get_tree().process_frame
		var t: float = g.sky.t
		if was < 0.9 and t >= 0.9:
			left -= 1
		if int(t * 20.0) != int(was * 20.0):
			print("  t %.2f  %s" % [t, seen])
		was = t
		for l: Array in [a.folk, a.kin, a.clergy, a.guards]:
			for u: Agents.Unit in l:
				var dry: bool = u.comm != "" and not D.COMM_INFO[u.comm]["tuak"]
				var here: bool = u.visit != null and D.B[u.visit.id].has("pour")
				var keeps: bool = l == a.folk and u.work != null and D.B[u.work.id].has("pour")
				for k: Array in [["guest", here], ["keeper", keeps], ["tipsy", u.tipsy > 0], ["sway", u.anim == "tipsy_walk"]]:
					if k[1]:
						(seen[k[0]] as Dictionary)[u.comm] = int(seen[k[0]].get(u.comm, 0)) + 1
						if dry:
							bad += 1
							if bad < 6:
								print("bad: ", k[0], " ", u.comm, " ", a.name_of(u))
				if dry and (u.hold == "tuak_cup" or u.got == "tuak" or u.anim == "tuak_toast"):
					bad += 1
					print("bad: a cup in the hand of ", u.comm, " ", a.name_of(u))
				cups = maxi(cups, u.cups)
				if t > D.SLEEP_AT and t < 0.9 and l == a.folk and u.node.visible and u.home != null and u.ill <= 0.0 and u.state != "haul":
					late = maxf(late, t)
					if t > 0.72:
						out_late["%s %s" % [a.name_of(u), u.state]] = [snappedf(t, 0.001), u.tipsy, u.work.id if u.work != null else "", u.pos, u.home.id if u.home != null else ""]
				if t > 0.2 and t < 0.3 and u.tipsy > 0:
					up += 1
	print("TAVERN frames seen, by community: ", seen)
	print("TAVERN most cups ", cups, ", last one out of doors at t=%.3f" % late, ", still tipsy next day ", up)
	print("TAVERN out after t=0.72: ", out_late)
	# somebody who abstains, sent there by hand
	var pub := _bld(g, "kedai_tuak")
	var who: Agents.Unit = null
	for u in a.folk:
		if not D.COMM_INFO[u.comm]["tuak"]:
			who = u
			break
	if pub != null and who != null:
		pub.active = 1
		pub.stock["tuak"] = 9.0
		if g.serve(pub, who.comm, Vector3.ZERO) != "":
			bad += 1
			print("bad: served")
		for k in a._spots(pub).size():
			a._claim(who, pub, k)   # (says "not a guest here" each time)
		if who.visit != null:
			bad += 1
			print("bad: seated")
		var w: Walk = m.walk
		for comm: String in [who.comm, "iban"]:
			var keep := who.comm
			who.comm = comm
			w.who = who
			var s: Array = a._spots(pub)[0]
			who.pos = a._world(pub, s[0], s[1])
			var seat := w._near_seat()
			var here: bool = not seat.is_empty() and seat[4] == pub
			print("TAVERN on foot, ", comm, ": seat offered ", here)
			if here == (comm == keep):
				bad += 1
			who.comm = keep
		w.who = null
		# the player walks somebody of a drinking community there: sit, drink, get up
		for u in a.folk:
			if D.COMM_INFO[u.comm]["tuak"] and u.visit == null and u.ill <= 0.0 and (u.work == null or u.work != pub):
				w.open(u)
				w.walk()
				var k := a._free_spot(pub)
				var s: Array = a._spots(pub)[maxi(k, 0)]
				u.pos = a._world(pub, s[0], s[1])
				pub.active = 1
				w._do("sit")
				var can := w.u_can_drink()
				var had: float = g.stock_of(pub, "tuak")
				w._do("tuak")
				print("TAVERN walking ", u.comm, ": may drink ", can, ", does ", w.act, ", jar ", had, " -> ", g.stock_of(pub, "tuak"))
				if not can or w.act != "tuak":
					bad += 1
				w._acting(u, 7.0)
				print("TAVERN then tipsy ", u.tipsy)
				w.leave()
				break
	print("TAVERN ", "all well" if bad == 0 else "%d bad" % bad)

## --check=site: building sites from beginning to end (use --fresh --demo=town --speed=10): times, what a site may and may not do,
## giving the materials back, a save in the middle and an older save. Writes the save file: use an empty XDG_DATA_HOME.  # site
static func check_site(m: Node) -> void:
	var g: Game = m.game
	var bad: Array = []
	var ok := func(what: String, yes: bool) -> void:
		print("  %s %s" % ["ok " if yes else "BAD", what])
		if not yes:
			bad.append(what)
	var rich := func() -> void:
		for r: String in g.res:
			g.res[r] = 3000.0
	var until := func(b: Game.Bld, most: float) -> float:
		var t := 0.0
		while g.works.busy(b) and t < most:
			await m.get_tree().process_frame
			t += m.get_process_delta_time()
		return t
	rich.call()
	var ids: Array = []
	for id: String in D.ORDER:
		if Works.takes(id):
			ids.append(id)
	print("built by hand: ", ids)
	# a house: nothing until it is finished
	var beds := g.pop_cap
	var had: float = g.res["kayu"]
	var at := Demo.spot(g, "rumah")
	var all := g.count("rumah")
	var b := g.place("rumah", at.x, at.y)
	ok.call("counted at once", g.count("rumah") == all + 1 and g.built("rumah") == all)
	ok.call("no beds yet", g.pop_cap == beds and not g.blds.has(b))
	ok.call("tiles taken", g.can_place("rumah", at.x, at.y) != "")
	g.demolish(b)
	ok.call("everything back", is_equal_approx(g.res["kayu"], had) and g.count("rumah") == all and g.can_place("rumah", at.x, at.y) == "")
	# one after another: how long each takes
	g.agents.kith.clear()
	for id: String in ids:
		rich.call()
		if D.B[id].get("unique", false) and g.count(id) > 0:
			continue
		var s := Demo.spot(g, id)
		if s.x < 0:
			continue
		b = g.place(id, s.x, s.y)
		var way := g.path_time(g.works._store(b, g.works.job_of(b).loads[0]), g.door(b))
		var t: float = await until.call(b, 90.0)
		ok.call("%-14s %4.1f s  (%d trips, way %.0f s, t %.2f)" % [id, t, g.works.times.back()[2] if not g.works.times.is_empty() else 0, way, g.sky.t], t < 48.0 and g.blds.has(b))
	for id: String in ["rumah", "istana", "sawah", "gudang"]:
		rich.call()
		b = g.find(id)
		if b == null:
			continue
		g.cap = 9999
		g.pop = maxi(g.pop, 30)
		if g.upgrade_reason(b) != "":
			print("  - ", id, ": ", g.upgrade_reason(b))
			continue
		var was := b.lvl
		g.upgrade(b)
		ok.call("old level meanwhile, no second upgrade", b.lvl == was and not g.upgrade(b))
		var t: float = await until.call(b, 90.0)
		ok.call("%s raised in %.1f s" % [id, t], t < 48.0 and b.lvl == was + 1)
	# moving house while it is being raised; and tearing it down half way
	rich.call()
	b = null
	for o in g.blds:
		if o.id == "rumah" and g.upgrade_reason(o) == "":
			b = o
			break
	if b != null:
		var was := b.lvl
		var to := Demo.spot(g, "rumah")
		g.upgrade(b)
		await m.get_tree().create_timer(4.0).timeout
		ok.call("moved while it is being raised", g.move(b, to.x, to.y, b.turn))
		await until.call(b, 90.0)
		ok.call("and raised where it stands now", b.lvl == was + 1 and b.i == to.x)
	for o in g.blds:
		if o.id == "rumah" and g.upgrade_reason(o) == "":
			var wood: float = g.res["kayu"]
			g.upgrade(o)
			var paid: float = wood - g.res["kayu"]
			await m.get_tree().create_timer(4.0).timeout
			g.demolish(o)
			ok.call("torn down half way: the raising (%d) comes back, %d in all, crew free" % [paid, g.res["kayu"] - wood + paid], g.res["kayu"] >= wood - 1.0 and not g.works.busy(o))
			break
	# a save in the middle
	rich.call()
	Game.SAVE_OFF = false
	g.settled = true
	at = Demo.spot(g, "rumah")
	b = g.place("rumah", at.x, at.y)
	var up: Game.Bld = null
	for o in g.blds:
		if o.id == "istana" or o.id == "gudang" or o.id == "rumah":
			if g.upgrade_reason(o) == "":
				up = o
				break
	if up != null:
		g.upgrade(up)
	await m.get_tree().create_timer(6.0).timeout
	g.save_game()
	print("  saved: ", JSON.stringify(g.works.to_save()))
	var n := g.blds.size()
	var want := g.works.jobs.size()
	var ui_id := up.id if up != null else ""
	var from := up.lvl if up != null else 0
	var i := up.i if up != null else 0
	var empty := func() -> void:   # as when the game starts
		g.works.clear()
		for o in g.blds.duplicate():
			if o.node != null:
				o.node.queue_free()
		g.blds.clear()
		g.occ.clear()
		g.agents.clear_all()
		g.agents.folk.clear()
	empty.call()
	ok.call("loaded", g.load_game())
	ok.call("%d works resumed" % want, g.works.jobs.size() == want and g.blds.size() == n)
	b = g.occ.get(at)
	ok.call("the site is a site", b != null and g.works.is_site(b))
	await until.call(b, 90.0)
	ok.call("and gets finished", g.blds.has(b))
	for o in g.blds:
		if o.id == ui_id and o.i == i:
			await until.call(o, 90.0)
			ok.call("the raised one too", o.lvl == from + 1)
	# an older save: everything stands
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Game.SAVE_PATH))
	d.erase("works")
	var f := FileAccess.open(Game.SAVE_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	empty.call()
	ok.call("an older save loads", g.load_game() and g.works.jobs.is_empty() and g.blds.size() == (d["blds"] as Array).size())
	# nobody there at all
	g.pop = 1
	g.agents.clear_all()
	g.agents.folk.clear()
	g.comm = {}
	rich.call()
	at = Demo.spot(g, "rumah")
	b = g.place("rumah", at.x, at.y)
	var t0 := 0.0
	while g.works.busy(b) and t0 < 90.0:
		for u in g.agents.folk:
			u.ill = 999.0
		await m.get_tree().process_frame
		t0 += m.get_process_delta_time()
	var alone := t0
	ok.call("nobody at all: %.1f s" % alone, alone < 40.0 and g.blds.has(b))
	print("SITE ", "all well" if bad.is_empty() else "%d bad: %s" % [bad.size(), str(bad)])

## --build=<id>[:x,z][:<secs>] or --build=up:<id>[:<secs>]: the player builds (or raises) something, <secs> before the first picture; the
## camera goes there. With --frames, --every and --follow=carrier: a film of it. --info=1 opens its panel, --again=1 saves and loads after <secs>.  # site
static func build(m: Node, what: String) -> void:
	var g: Game = m.game
	for r: String in g.res:
		g.res[r] = maxf(g.res[r], 2000.0)
	g.cap = 9999
	var p := what.split(":")
	var b: Game.Bld
	var secs := 0.0
	if p[0] == "up":
		b = g.find(p[1])
		g.pop = maxi(g.pop, int((D.ISTANA[mini(b.lvl + 1, 5)] as Dictionary).get("pop", 0)))
		print("BUILD up ", p[1], " ", g.upgrade_reason(b), " ", g.upgrade(b))
		secs = float(p[2]) if p.size() > 2 else 0.0
	else:
		var at := Demo.spot(g, p[0])
		if p.size() > 1 and "," in p[1]:
			at = Vector2i(int(p[1].get_slice(",", 0)), int(p[1].get_slice(",", 1)))
		print("BUILD ", p[0], " at ", at, " ", g.can_place(p[0], at.x, at.y))
		b = g.place(p[0], at.x, at.y)
		secs = float(p[p.size() - 1]) if p.size() > 1 and not ("," in p[p.size() - 1]) else 0.0
	if m.arg("at") == "":
		m.rig.target = b.center()
	m.rig._has_goal = false
	if m.arg("info") != "":
		m.ui.open_info(b)
	if secs > 0.0:
		await m.get_tree().create_timer(secs).timeout
	print("BUILD ", g.works.state(b), " ", g.works.to_save())
	if m.arg("again") != "":   # saved and loaded in the middle of it
		Game.SAVE_OFF = false
		g.settled = true
		g.save_game()
		g.works.clear()
		for o in g.blds:
			if o.node != null:
				o.node.queue_free()
		g.blds.clear()
		g.occ.clear()
		g.agents.clear_all()
		g.agents.folk.clear()
		print("BUILD loaded ", g.load_game(), " ", g.works.to_save())

## Moments: the tasks of a peaceful kampung and of the later years, the quick night, the camera going to what happens,
## the bubble over a workshop short of something, diaries and favourites, and sitting back. `--demo=town --check=moments`.
static func check_moments(m: Node) -> void:
	var g: Game = m.game
	var a := g.agents
	var mo: Moments = m.moments
	var ui: UI = m.ui
	var bad := 0
	var real := func(secs: float) -> void:
		var till := Time.get_ticks_msec() + int(secs * 1000.0)
		while Time.get_ticks_msec() < till:
			await m.get_tree().process_frame
	# 1. every task has its words, a check the game knows and a reward it can pay; a peaceful kampung has none about arms
	var was_q := g.quest
	var was_p := g.peace
	for peace: bool in [false, true]:
		g.peace = peace
		for k in D.QUESTS.size():
			g.quest = k
			var q := g.quest_def()
			var p := g.quest_progress()
			var ok: bool = L.T.has(q[0]) and int(p[1]) == int(q[3]) and q[1] in ["build", "pop", "stat", "istana", "troops", "herolvl", "seri", "have", "sig", "comm", "faith", "happy"]
			for r: String in q[4]:
				ok = ok and g.res.has(r)
			if q[1] == "build":
				ok = ok and D.B.has(q[2])
			if peace and (q[1] == "troops" or q[2] in ["gelanggang", "menara", "tigers", "raids"]):
				ok = false
			if not ok:
				print("bad: task ", q, " peace ", peace)
				bad += 1
	g.quest = was_q
	g.peace = was_p
	print("MOMENTS tasks: %d, of which %d differ in a peaceful kampung" % [D.QUESTS.size(), D.PEACE_QUESTS.size()])
	# 2. the night goes by faster while everyone sleeps, and only then
	mo.on = true
	Prefs.quick_night = true
	Prefs.auto_cam = true
	Prefs.told_night = true
	g.sky.speed = 1.0
	ui.set_speed(1)
	g.raid_cd = 99999.0
	g.peace = true   # (or a tiger may set out at nightfall, and then the night is not hurried)
	g.sky.t = 0.75
	await real.call(2.5)
	g.tiger_cd = -1.0
	await real.call(1.5)
	print("MOMENTS night: pace %.1f, game speed %.1f (want %.1f); foes %s, scenes %d" % [mo.pace, Engine.time_scale, D.NIGHT_PACE, a.has_foe(), g.fest.acts.size()])
	if not is_equal_approx(Engine.time_scale, D.NIGHT_PACE):
		bad += 1
	g.tiger_cd = 400.0   # a tiger is on its way: no hurry now
	await real.call(2.0)
	print("MOMENTS night with a tiger about: game speed %.1f (want 1.0)" % Engine.time_scale)
	if not is_equal_approx(Engine.time_scale, 1.0):
		bad += 1
	g.tiger_cd = -1.0
	Prefs.quick_night = false
	await real.call(2.0)
	print("MOMENTS night, switched off: game speed %.1f (want 1.0)" % Engine.time_scale)
	if not is_equal_approx(Engine.time_scale, 1.0):
		bad += 1
	Prefs.quick_night = true
	g.peace = was_p
	g.sky.t = 0.2
	await real.call(2.0)
	print("MOMENTS day: game speed %.1f (want 1.0)" % Engine.time_scale)
	if not is_equal_approx(Engine.time_scale, 1.0):
		bad += 1
	# 3. the camera goes to trouble and to a scene; not when it is switched off, not while the player is building
	var ist := g.find("istana")
	var far := Vector3(clampf(ist.center().x + 14.0, 4.0, Terrain.N - 4.0), 0, clampf(ist.center().z + 12.0, 4.0, Terrain.N - 4.0))
	var home := ist.center()
	var trip := func(how: String, want: bool, send: Callable) -> void:
		m.rig.focus(home, 15.0)
		m.rig.target = home
		await real.call(0.3)
		send.call()
		await real.call(4.5)
		var there: bool = m.rig.target.distance_to(far) < 1.0
		print("MOMENTS camera, %s: %s (want %s), zoom %.1f" % [how, "went" if there else "stayed", "went" if want else "stayed", m.rig.zoom])
		if there != want:
			bad += 1
	var alarm := func() -> void: g.spot.emit("check", 1, func() -> Vector3: return far)
	await trip.call("trouble", true, alarm)
	Prefs.auto_cam = false
	await trip.call("switched off", false, alarm)
	Prefs.auto_cam = true
	ui.open_town()
	await trip.call("a panel open", false, alarm)
	ui.close_sheet()
	mo._todo = []
	var act := Festival.Act.new()
	act.key = "main"
	act.mid = far
	await trip.call("a scene of a feast", true, func() -> void: g.fest.acts.append(act))
	g.fest.acts.erase(act)
	var notes := ui.toasts.get_child_count()
	g.spot.emit("check", 2, func() -> Vector3: return far)
	await real.call(0.2)
	var note: Control = ui.toasts.get_child(ui.toasts.get_child_count() - 1) if ui.toasts.get_child_count() > 0 else null
	print("MOMENTS note: %d -> %d, can be tapped %s" % [notes, ui.toasts.get_child_count(), note != null and note.has_meta("tap")])
	if note == null or not note.has_meta("tap"):
		bad += 1
	m.rig.target = home
	ui.go_see(far)
	await real.call(4.0)
	print("MOMENTS note tapped: camera %s" % ("went" if m.rig.target.distance_to(far) < 1.0 else "stayed"))
	if m.rig.target.distance_to(far) >= 1.0:
		bad += 1
	# 4. a workshop short of something says what
	var shop: Game.Bld = null
	for b in g.blds:
		if not (D.B[b.id].get("in", {}) as Dictionary).is_empty() and b.workers > 0:
			shop = b
			break
	if shop == null:
		print("MOMENTS no workshop in this town")
	else:
		g.sky.t = 0.2
		Engine.time_scale = 8.0
		var left := 400
		while left > 0 and g.idle_reason(shop) != "no_input":
			for r: String in D.B[shop.id]["in"]:
				shop.stock[r] = 0.0
				g.res[r] = 0.0
			shop.prog = 0.0
			left -= 1
			await m.get_tree().process_frame
		print("MOMENTS %s without goods: '%s', short of %s" % [shop.id, g.idle_reason(shop), g.missing(shop)])
		if g.idle_reason(shop) != "no_input" or g.missing(shop).is_empty():
			bad += 1
		Engine.time_scale = 1.0
	# 5. diaries fill up through a morning; the card has something to say; favourites go into the save
	g.sky.t = 0.05
	Engine.time_scale = 8.0
	await real.call(6.0)
	Engine.time_scale = 1.0
	var wrote := 0
	var lines := 0
	for u: Agents.Unit in a.folk:
		if not u.diary.is_empty():
			wrote += 1
		lines = maxi(lines, m.walk.about(u).size())
	print("MOMENTS diaries: %d of %d villagers have one; the fullest card has %d lines" % [wrote, a.folk.size(), lines])
	if wrote * 2 < a.folk.size() or lines < 3:
		bad += 1
	var star: Agents.Unit = a.folk[0]
	star.pin = true
	var kept: Array = a.to_save()[0]
	print("MOMENTS favourite in the save: ", kept.size() > 7 and bool(kept[7]))
	if kept.size() < 8 or not bool(kept[7]):
		bad += 1
	# 6. sitting back: the camera finds somebody, names them, and lets go again
	ui.set_hidden(true)
	mo.start_tour()
	await real.call(3.0)
	var with_ := a.name_of(m.walk.who) if m.walk.who != null else "nobody"
	print("MOMENTS sitting back: with %s, mode '%s', caption '%s'" % [with_, m.walk.mode, ui.tour_cap.text])
	if m.walk.mode != "follow" or m.walk.who == null or ui.tour_cap.text == "":
		bad += 1
	ui.set_hidden(false)
	await real.call(0.3)
	print("MOMENTS and back: touring %s, mode '%s'" % [mo.touring, m.walk.mode])
	if mo.touring or m.walk.mode != "":
		bad += 1
	print("MOMENTS %s" % ("all well" if bad == 0 else "%d wrong" % bad))

