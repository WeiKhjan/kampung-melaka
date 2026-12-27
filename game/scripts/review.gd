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

## --check=sound: in a real town, goes to the beach, the river, the forest, the school and the eating house, and
## listens there: which beds have come up, how loud each is and how far the music has stepped back.
## (Run with --demo=city --t=0.3; for the map of what is heard where, see tools/test_sound.gd.)
static func check_sound(m: Node) -> void:
	var g: Game = m.game
	var s: Sfx = m.sfx
	var bad := 0
	var mid := Terrain.N * 0.5
	var stops := [["beach", Vector3(mid, 0, Terrain.SEA_Z - 0.8), 5.0, "amb_sea"], ["open sea", Vector3(mid, 0, Terrain.N - 2.0), 6.0, "amb_swell"],
		["deep forest", Vector3(mid, 0, 3.0), 5.0, "amb_forest"]]
	if not Terrain._riv.is_empty():
		stops.append(["river", Vector3(Terrain.river_x(20.0) + float(Terrain.site()["half"]) + 0.4, 0, 20.0), 5.0, "amb_river" if Terrain.site_id != 1 else "amb_stream"])
	for e: Array in [["sekolah", "amb_class"], ["warung", "amb_chat"]]:
		var b := _bld(g, e[0])
		if b != null:
			stops.append([e[0], Vector3(b.i + b.w() * 0.5, 0, b.j + b.d() * 0.5), 4.0, e[1]])
	stops.append(["whole island", Vector3(mid, 0, mid), CamRig.ZOOM_MAX, ""])
	for st: Array in stops:
		m.rig.target = st[1]
		m.rig._has_goal = false
		m.rig.zoom = st[2]
		await m.get_tree().create_timer(6.0, true, false, true).timeout
		var lay := s.layers()
		var names := lay.keys()
		names.sort_custom(func(a: String, c: String) -> bool: return float(lay[a]) > float(lay[c]))
		var line := ""
		for n: String in names:
			if float(lay[n]) > 0.03:
				line += "%s %.2f (%.0f dB)  " % [n.trim_prefix("amb_"), lay[n], linear_to_db(float(lay[n])) + float(Sfx.LOOPS[n]) - 24.0]
		var heard := []
		for v: Dictionary in s.voices():
			heard.append("%s %.2f" % [v["id"], v["gain"]])
		print("SOUND %-12s music x%.2f | %s| %s" % [st[0], 1.0 - Sfx.DUCK * s._duck, line, ", ".join(heard)])
		var want: String = st[3]
		var shop := _bld(g, st[0])
		if shop != null and shop.idle_reason != "":
			print("SOUND note: the %s is not at work (%s), so it has its idle voice" % [st[0], shop.idle_reason])
		elif want != "" and (float(lay.get(want, 0.0)) < 0.5 or names[0] != want and float(lay[names[0]]) > float(lay.get(want, 0.0)) + 0.25):
			bad += 1
			print("SOUND wrong: %s should lead at the %s" % [want, st[0]])
		if want == "" and not names.is_empty() and float(lay[names[0]]) > 0.85:
			print("SOUND note: %s is at %.2f over the whole island" % [names[0], lay[names[0]]])
	print("sound check: %d stops, %d wrong" % [stops.size(), bad])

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

## --check=staff (with --demo=city): the player says whose work a place is; Muslims never work where rice wine is made or poured.
static func check_staff(m: Node) -> void:
	var g: Game = m.game
	var a := g.agents
	var bad: Array = []
	var ok := func(what: String, yes: bool) -> void:
		print("  %s %s" % ["ok " if yes else "BAD", what])
		if not yes:
			bad.append(what)
	var crew := func(b: Game.Bld) -> Array:
		var l: Array = []
		for u: Agents.Unit in a.folk:
			if u.work == b:
				l.append(u.comm)
		l.sort()
		return l
	var wine := 0
	for u: Agents.Unit in a.folk:
		if u.work != null and not D.halal(u.work.id):
			wine += 1
			if not D.COMM_INFO[u.comm]["tuak"]:
				bad.append("%s works at %s" % [u.comm, u.work.id])
	ok.call("%d at the tavern and brewery, none of them Muslim" % wine, wine > 0 and bad.is_empty())
	var br := g.find("lihing")
	g.prefer(br, "melayu")
	ok.call("Malays cannot be chosen for the brewery", br.pref.is_empty())
	var well := g.find("perigi")
	well.workers = well.slots
	g.recompute(false)
	g.prefer(well, "cina")
	ok.call("the well is Chinese: %s" % str(crew.call(well)), crew.call(well).size() == well.workers and crew.call(well).count("cina") == well.workers)
	g.prefer(well, "cina")
	ok.call("no choice again", well.pref.is_empty())
	g.prefer(well, "cina")
	# their New Year: with nobody else chosen the well is shut; with the Indians chosen too, they stand in
	g.sky.t = 0.3
	g.fest.today = g.fest.entry("cny")
	g.fest._direct()
	ok.call("New Year: the Chinese well is shut", g.fest.shut(well))
	g.prefer(well, "india")
	g.fest._direct()
	ok.call("with the Indians chosen too it is open: %s" % str(crew.call(well)), not g.fest.shut(well) and crew.call(well).has("india"))
	g.fest.today = {}
	g.fest._direct()
	# kept in the save
	g.SAVE_OFF = false
	g.settled = true
	var at := Vector2i(well.i, well.j)
	g.save_game()
	for b in g.blds:
		if b.node:
			b.node.queue_free()
	g.blds.clear()
	g.occ.clear()
	a.clear_all()
	a.folk.clear()
	ok.call("loads", g.load_game())
	var again: Game.Bld = g.occ.get(at)
	ok.call("the choice is kept: %s" % str(again.pref if again != null else []), again != null and again.pref == (["cina", "india"] as Array[String]))
	print("STAFF ", "all well" if bad.is_empty() else "%d bad: %s" % [bad.size(), str(bad)])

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
	var note: Control = null
	for c in ui.toasts.get_children():   # the newest that can be tapped: another note may arrive in the same moment
		if c.has_meta("tap"):
			note = c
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



## `--check=hazard`: the long rain puts only the low ground under and takes nothing; a roof struck by lightning is
## put out, scorched without a fire watch and unharmed with one; all of it survives a save and can be switched off.
## --check=door: going home by the door of the house at nightfall, and out by it in the morning.
static func check_door(m: Node) -> void:
	var g: Game = m.game
	var a := g.agents
	var bad := 0
	g.sky.raining = false
	g.sky.next_rain = 9999.0
	var houses := 0
	for b in g.blds:
		if b.id == "rumah":
			houses += 1
			if b.leaves.size() != 2:
				print("bad: a house without the two leaves of its door")
				bad += 1
	if Models.mesh("door_leaf", 2, 0).get_surface_count() == 0:
		print("bad: the leaf of a door has no shape")
		bad += 1
	# 1. nightfall
	g.sky.t = 0.6
	g.sky.speed = 1.0
	Engine.time_scale = 4.0
	var came := {}
	var high := 0.0
	var open_most := 0
	var small := 1.0
	var long := {}
	while g.sky.t < 0.74:
		var dt := await _frame(m)
		for u in a.folk:
			if u.state == "enter":
				long[u.serial] = float(long.get(u.serial, 0.0)) + dt
				came[u.serial] = true
				high = maxf(high, u.lift)
				small = minf(small, u.shrink)
		open_most = maxi(open_most, a._ajar.size())
	var stuck := 0
	var odd := 0
	var abed := 0
	var longest := 0.0
	for k: int in long:
		longest = maxf(longest, long[k])
	if longest > 25.0:
		stuck += 1
	for u in a.folk:
		if u.state == "sleep" and u.home != null:
			abed += 1
			if u.node.visible or u.lift != 0.0 or u.shrink != 1.0:
				odd += 1
	var ajar := 0
	for b in g.blds:
		if b.ajar > 0.0:
			ajar += 1
	print("DOOR night: %d houses, %d people came in by the door (highest %.2f, smallest %.2f), %d doors open at once at most; at t=0.74 %d in bed, the slowest took %.0f s from the steps to bed, %d left odd, %d doors open" % [houses, came.size(), high, small, open_most, abed, longest, odd, ajar])
	if came.is_empty() or high < 0.4 or small > 0.7 or stuck > 0 or odd > 0 or ajar > 1:
		print("bad: the way in by the door")
		bad += 1
	# 2. morning
	g.sky.t = D.WAKE_AT - 0.01
	var went := {}
	var t0 := 0.0
	while t0 < 60.0:
		t0 += await _frame(m)
		for u in a.folk:
			if u.state == "exit":
				went[u.serial] = true
	stuck = 0
	odd = 0
	for u in a.folk:
		if u.state == "exit" or u.state == "enter":
			stuck += 1
		elif u.node.visible and u.director == null and not u.led and (u.shrink != 1.0 or (u.lift > 0.3 and u.beat == null and u.state in ["idle", "to_work", "stroll"])):
			odd += 1
	ajar = 0
	for b in g.blds:
		if b.ajar > 0.0:
			ajar += 1
	print("DOOR morning: %d people came out by the door; a minute later %d still on the steps, %d left odd, %d doors open" % [went.size(), stuck, odd, ajar])
	if went.is_empty() or stuck > 0 or odd > 0 or ajar > 0:
		print("bad: the way out by the door")
		bad += 1
	Engine.time_scale = 1.0
	print("DOOR all well" if bad == 0 else "DOOR %d wrong" % bad)

## --check=life: everybody's road through life (Hayat): the texts are whole in all three languages; somebody walked as chooses a way,
## does what it asks and is marked by it, or lets it go and is marked otherwise; two who are promised marry each other;
## left to themselves people come to crossroads and settle them; and a save keeps all of it.
##   godot --headless --path game --audio-driver Dummy -- --fresh --demo=city --check=life --shot=x.png --speed=3
static func check_life(m: Node) -> void:
	var g: Game = m.game
	var a := g.agents
	var w: Walk = m.walk
	var hy := g.hayat
	var bad := 0
	g.sky.t = 0.2
	g.sky.speed = 0.0
	g.sky.raining = false
	g.sky.next_rain = 9999.0
	var t0 := 0.0
	while t0 < 6.0:
		t0 += await _frame(m)
	# the texts
	var was := L.lang
	var n_ways := 0
	for c: Dictionary in Hayat.CHOICES:
		var texts: Array = [c["t"], c["d"]]
		for o: Dictionary in c["opts"]:
			n_ways += 1
			texts.append(o["t"])
			if not (o.get("do", []) as Array).is_empty() and not o.has("fail"):
				print("bad: ", c["id"], "/", o["id"], " asks something and says nothing of its not being done")
				bad += 1
			for t: Array in o.get("do", []):
				var key := "hy_do_" + str(t[0]) + ("_" + str(t[1]) if str(t[0]) == "greet" else "")
				if not L.T.has(key) or (str(t[0]) in ["work", "watch"] and str(t[1]) != "own" and not L.T.has("hy_g_" + str(t[1]))):
					print("bad: ", c["id"], "/", o["id"], " asks for ", t, ", which has no words")
					bad += 1
			for r: String in ["keep", "fail"]:
				if not o.has(r):
					continue
				texts.append(o[r]["say"])
				for tag: String in (o[r] as Dictionary).get("tag", []):
					if not L.T.has("hy_t_" + tag.replace(":", "_")):
						print("bad: the mark ", tag, " has no name")
						bad += 1
				var fx := str((o[r] as Dictionary).get("fx", ""))
				if fx.begins_with("to:") and not L.T.has("hy_t_" + fx.substr(3)):
					print("bad: the mark ", fx, " has no name")
					bad += 1
		for t in texts:
			if typeof(t) != TYPE_ARRAY or (t as Array).size() != 3 or str(t[0]) == "" or str(t[1]) == "" or str(t[2]) == "":
				print("bad: ", c["id"], " has a text that is not in three languages: ", t)
				bad += 1
			elif str(c.get("to", "")) == "" and (str(t[0]) + str(t[1]) + str(t[2])).contains("{to}"):
				print("bad: ", c["id"], " speaks of somebody it does not have: ", t[1])
				bad += 1
	print("LIFE %d crossroads, %d ways" % [Hayat.CHOICES.size(), n_ways])
	# somebody young, walked as, chooses the land and keeps to it
	var single := func(skip: Array) -> Agents.Unit:
		for c in a.folk:
			if c.age == 1 and c.wed <= 0 and c.node.visible and w.can_walk(c) and c.work != null and not skip.has(c) and hy.now(c).is_empty() \
					and not (Hayat.GROUPS["land"] as Array).has(c.work.id) and hy._target(c, "sweet") != null:
				return c
		return null
	var u: Agents.Unit = single.call([])
	var field := g.find("sawah")
	if u == null or field == null:
		print("bad: nobody young and single in this town, or no paddy field")
		bad += 1
	else:
		if not hy.offer(u, "y_trade") or not hy.at_cross(u) or hy.stage(u) != "youth":
			print("bad: ", a.name_of(u), " does not come to the crossroads of a trade")
			bad += 1
		var row: Array = w.about(u)[0]
		w.open(u)
		w.walk()
		await _frame(m)
		await _frame(m)
		var btns := w.card.find_children("*", "Button", true, false).size()
		print("LIFE %s (%s): %s | %s | %d ways, %d buttons on the card" % [a.name_of(u), hy.stage(u), row[1], hy.about(u), hy.options(u).size(), btns])
		if btns < hy.options(u).size() + 2:
			print("bad: the card does not offer the ways")
			bad += 1
		w._choose("land")
		var asked: Array = hy.tasks(u)
		if asked.size() != 1 or hy.at_cross(u):
			print("bad: choosing the land asks ", asked)
			bad += 1
		u.pos = g.door(field)
		u.lift = 0.0
		await _frame(m)
		w._do("work")
		t0 = 0.0
		while t0 < 240.0 and not hy.now(u).is_empty():
			t0 += await _frame(m)
		var tags: Dictionary = hy.life(u)["tags"]
		var road: Array = hy.road(u)
		print("LIFE kept after %.0f s: marks %s; works at %s; %s" % [t0, hy.marks(u), u.work.id if u.work != null else "-", road[0][3] if not road.is_empty() else "-"])
		if not tags.has("trade:land") or road.is_empty() or not road[0][0] or hy.mood(u).is_empty() or str(hy.mood(u)[1]) != "mood_proud":
			print("bad: lending a hand in the field does not make a farmer")
			bad += 1
		if u.work == null or not (Hayat.GROUPS["land"] as Array).has(u.work.id):
			print("bad: the new farmer does not work on the land")
			bad += 1
		if hy.offer(u, "") and str(hy.now(u)["id"]) == "y_trade":
			print("bad: the same crossroads twice")
			bad += 1
		hy.life(u)["now"] = {}
		w.close()
		await _frame(m)
	# somebody takes a thing on and lets it go
	var v: Agents.Unit = single.call([u])
	if v == null:
		print("bad: nobody else young and single")
		bad += 1
	else:
		hy.offer(v, "y_heart")
		var to: Agents.Unit = a.by_pid(int(hy.now(v).get("to", 0)))
		w.open(v)
		w.walk()
		await _frame(m)
		w._choose("court")
		var before := hy.key(v)
		hy.drop(v)
		var tags: Dictionary = hy.life(v)["tags"]
		print("LIFE %s let it go (%s): marks %s; %s" % [a.name_of(v), before, hy.marks(v), hy.road(v)[0][3] if not hy.road(v).is_empty() else "-"])
		if to == null or not tags.has("heartsore") or hy.vowed(v) or hy.vowed(to) or hy.road(v).is_empty() or hy.road(v)[0][0] or str(hy.mood(v)[1]) != "mood_weighed":
			print("bad: a word not kept leaves the wrong mark")
			bad += 1
		w.close()
		await _frame(m)
	# courting, kept: the two are promised, and the next wedding of their people is theirs
	var x: Agents.Unit = single.call([u, v])
	if x == null:
		print("bad: nobody left to go courting")
		bad += 1
	else:
		hy.offer(x, "y_heart")
		var to: Agents.Unit = a.by_pid(int(hy.now(x).get("to", 0)))
		w.open(x)
		w.walk()
		await _frame(m)
		w._choose("court")
		var need := int(hy.tasks(x)[0][2])
		hy.did(x, "greet", to)
		hy.did(x, "greet", to)   # (said twice in one breath, it counts once)
		var once := int(hy.tasks(x)[0][1])
		for k in need - 1:
			hy._cool.clear()
			hy.did(x, "greet", to)
		var pair: Array = hy.promised(x.comm)
		print("LIFE %s courts %s: %d greetings asked, %d after two at once; promised %s; warmth %s" % [a.name_of(x), a.name_of(to), need, once, not pair.is_empty(), hy.life(x)["bonds"].get(str(to.pid), 0)])
		if once != 1 or pair.is_empty() or not pair.has(x) or not pair.has(to) or not hy.vowed(x) or not hy.vowed(to):
			print("bad: courting does not end in a promise")
			bad += 1
		w.close()
		g.story.wedding(x.comm, "")
		if x.wed != to.pid or to.wed != x.pid or hy.vowed(x) or not (hy.life(x)["tags"] as Dictionary).has("lovematch"):
			print("bad: the promised two were not the ones married")
			bad += 1
		await _frame(m)
	# a child cannot lend a hand, but can stand and watch; and a greeting given in walk mode is counted
	var kid: Agents.Unit = null
	var old: Agents.Unit = null
	for c in a.kin:
		if c.node.visible and w.can_walk(c) and hy.now(c).is_empty():
			if c.age == 0 and kid == null:
				kid = c
			elif c.age == 2 and old == null:
				old = c
	if kid == null or old == null or field == null:
		print("bad: no child and no elder out of doors")
		bad += 1
	else:
		hy.offer(kid, "c_morning")
		w.open(kid)
		w.walk()
		await _frame(m)
		w._choose("tale")
		kid.pos = old.pos + Vector2(0.25, 0.1)
		kid.lift = old.lift
		await _frame(m)
		var who_near := w._near_person()
		w._do("greet")
		var heard: Array = hy.tasks(kid)
		print("LIFE %s greets %s (nearest: %s): %s" % [a.name_of(kid), a.name_of(old), a.name_of(who_near) if who_near != null else "-", heard])
		if who_near == old and int(heard[0][1]) != 1:
			print("bad: a greeting in walk mode is not counted")
			bad += 1
		hy.life(kid)["now"] = {}
		hy.life(kid)["seen"] = {}
		hy.offer(kid, "c_morning")
		w._choose("watch")
		kid.pos = g.door(field) + Vector2(0.3, 0.3)
		kid.lift = 0.0
		t0 = 0.0
		while t0 < 90.0 and not hy.now(kid).is_empty():
			t0 += await _frame(m)
		print("LIFE %s watched the field for %.0f s: marks %s" % [a.name_of(kid), t0, hy.marks(kid)])
		if not (hy.life(kid)["tags"] as Dictionary).has("handy"):
			print("bad: a child standing by the field learns nothing from it")
			bad += 1
		w.close()
		await _frame(m)
	# the old and the small have crossroads of their own; so do the married
	var seen := {}
	for l: Array in [a.kin, a.folk]:
		for c: Agents.Unit in l:
			var st := hy.stage(c)
			if seen.has(st) or not hy.now(c).is_empty():
				continue
			hy.life(c)["rest"] = 0
			if hy.offer(c):
				seen[st] = "%s: %s (%d ways)" % [a.name_of(c), hy.title(c), hy.options(c).size()]
				if hy.options(c).is_empty() or hy.thread(c).is_empty():
					print("bad: a crossroads with no way on")
					bad += 1
	print("LIFE by time of life: ", seen)
	if not seen.has("wed") and not seen.has("parent"):
		print("bad: nothing comes the way of the married")
		bad += 1
	for st: String in ["child", "youth", "elder"]:
		if not seen.has(st):
			print("bad: nothing comes the way of a ", st)
			bad += 1
	# left to themselves, day after day; and a save keeps it
	var day := g.day
	for k in 12:
		g.day += 1
		hy.new_day()
	var settled := 0
	var open := 0
	var kept := 0
	for k: String in hy.lives:
		for e: Array in hy.lives[k]["path"]:
			settled += 1
			kept += int(e[3])
		open += 0 if (hy.lives[k]["now"] as Dictionary).is_empty() else 1
	print("LIFE twelve days on: %d lives, %d things settled (%d kept), %d in hand; %d letters in a save" % [hy.lives.size(), settled, kept, open, JSON.stringify(hy.save()).length()])
	if settled < hy.lives.size() or kept == 0 or kept == settled or open == 0:
		print("bad: left to themselves, people's lives do not move")
		bad += 1
	var s1 := JSON.stringify(hy.save())
	hy.load_from(JSON.parse_string(s1))
	var s2 := JSON.stringify(hy.save())
	if s1 != s2 or hy.lives.is_empty():
		print("bad: a save does not keep people's lives (%d and %d letters)" % [s1.length(), s2.length()])
		bad += 1
	for lang in 3:   # every line that can be shown, in every language
		L.lang = lang
		for l: Array in [a.kin, a.folk]:
			for c: Agents.Unit in l:
				var all: String = str(hy.thread(c)) + str(hy.marks(c, 99)) + str(hy.road(c)) + str(hy.tasks(c)) + Talk.line(g, c, lang)
				for o: Dictionary in hy.options(c):
					all += hy.way(c, o) + hy.asks(c, o)
				if all.contains("hy_") or all.contains("{") or all.contains("%"):
					print("bad: words missing in language %d: %s" % [lang, all.left(300)])
					bad += 1
					break
	L.lang = was
	g.day = day
	print("LIFE all well" if bad == 0 else "LIFE %d things wrong" % bad)

## --check=fate: the years of a life and its end. A child of the house comes of age as the same person, the grown
## grow old, people die of age, at their work, of a fever, by a tiger, and whoever the player walks as too; those
## close to them grieve, the funeral is theirs, a favourite's turns are told, and the life is kept for the telling.
static func check_fate(m: Node) -> void:
	var g: Game = m.game
	var a := g.agents
	var w: Walk = m.walk
	var hy := g.hayat
	var ev: Events = g.fest.events
	var bad := 0
	g.sky.t = 0.3
	g.sky.speed = 0.0
	g.sky.raining = false
	g.sky.next_rain = 9999.0
	g.day = maxi(g.day, 6)
	var t0 := 0.0
	while t0 < 6.0:
		t0 += await _frame(m)
	var heard: Array = []
	g.spot.connect(func(text: String, _k: int, _w: Callable) -> void: heard.append(text))
	var told: Array = []
	g.passed.connect(func(rec: Dictionary, led: bool, tell: bool) -> void: told.append([rec, led, tell]))
	# everybody has years that suit them
	var ages := {0: [99, 0], 1: [99, 0], 2: [99, 0]}
	for l: Array in [a.folk, a.kin]:
		for c: Agents.Unit in l:
			var y := hy.years(c)
			ages[c.age][0] = mini(ages[c.age][0], y)
			ages[c.age][1] = maxi(ages[c.age][1], y)
			if y >= hy.span(c) or (c.age == 0 and y >= Hayat.GROWN_AT) or (c.age == 1 and (y < Hayat.GROWN_AT or y >= Hayat.OLD_AT)):
				print("bad: %s is %d (a %d), with %d years to live" % [a.name_of(c), y, c.age, hy.span(c)])
				bad += 1
	print("FATE years: children %s, the grown %s, elders %s" % [ages[0], ages[1], ages[2]])
	# a favourite child of the house comes of age: the same person, with what their childhood made of them
	var kid: Agents.Unit = null
	for c in a.kin:
		if c.age == 0 and c.home != null:
			kid = c
			break
	if kid == null or g.pop >= g.pop_cap:
		print("bad: no child in this town, or no bed for one more (%d of %d)" % [g.pop, g.pop_cap])
		bad += 1
	else:
		kid.pin = true
		hy.life(kid)["tags"]["handy"] = g.day
		hy.life(kid)["born"] = g.day - Hayat.GROWN_AT * Hayat.YEAR_DAYS
		var pid := kid.pid
		var name := a.name_of(kid)
		var before := g.pop
		hy._ages()
		var grown := a.by_pid(pid)
		print("FATE %s at sixteen: %s, pop %d -> %d, heard %s" % [name, "one of the villagers" if grown != null and grown.role == "villager" else "not", before, g.pop, heard])
		if grown == null or grown.role != "villager" or a.name_of(grown) != name or not grown.pin or not (hy.life(grown)["tags"] as Dictionary).has("handy") or g.pop < before + 1 or a.kin.has(kid):
			print("bad: a child of age does not join the villagers as who they were")
			bad += 1
		if heard.is_empty() or not str(heard[-1]).contains(name):
			print("bad: a favourite comes of age and nothing is said")
			bad += 1
	# a favourite among the grown turns sixty
	var old: Agents.Unit = null
	for c in a.folk:
		if c.age == 1 and c.node.visible and c.director == null and c.wed <= 0:
			old = c
			break
	old.pin = true
	hy.life(old)["born"] = g.day - Hayat.OLD_AT * Hayat.YEAR_DAYS
	heard.clear()
	hy._ages()
	t0 = 0.0
	while t0 < 4.0:
		t0 += await _frame(m)
	print("FATE %s at sixty: age %d, a %s; heard %s" % [a.name_of(old), old.age, hy.stage(old), heard])
	if old.age != 2 or hy.stage(old) != "elder" or heard.is_empty() or not is_instance_valid(old.node):
		print("bad: the grown do not grow old")
		bad += 1
	# somebody married dies of age: the one left behind, the chronicle, the funeral, the telling
	var x: Agents.Unit = null
	for c in a.folk:   # (a man and a woman of one community, married for the purpose if nobody is yet)
		if c == old or c.fem or c.wed > 0 or c.work == null:
			continue
		for d in a.folk:
			if d.fem and d.comm == c.comm and d.wed <= 0 and d != old and hy.now(d).is_empty() and x == null:
				c.wed = d.pid
				d.wed = c.pid
				x = c
		if x != null:
			break
	if x == null:
		print("bad: nobody married in this town")
		bad += 1
	else:
		var mate := a.by_pid(x.wed)
		var name := a.name_of(x)
		var tok := Story.who(x)
		var pid := x.pid
		var comm := x.comm
		x.pin = true
		mate.pin = true
		hy.offer(x, "w_home")
		hy.choose(x, "together")
		hy.did(x, "greet", mate)
		hy._cool = {}
		hy.did(x, "greet", mate)
		hy.did(x, "sit")
		hy.life(x)["born"] = g.day - 90 * Hayat.YEAR_DAYS
		var before := g.pop
		heard.clear()
		told.clear()
		hy._ages()
		var rec: Dictionary = hy.gone[-1] if not hy.gone.is_empty() else {}
		print("FATE %s at ninety: %s; pop %d -> %d; %s is %s, at %s; heard %s" % [name, "gone" if a.by_pid(pid) == null else "still here", before, g.pop,
			a.name_of(mate), hy.marks(mate, 9), hy.title(mate) if hy.at_cross(mate) else "no crossroads", heard])
		if a.by_pid(pid) != null or a.folk.has(x) or not x.gone or hy.lives.has(str(pid)) or g.pop > before - 1:
			print("bad: somebody whose years are up is still of the kampung")
			bad += 1
		if mate.wed != 0 or not (hy.life(mate)["tags"] as Dictionary).has("widowed") or not hy.at_cross(mate) or str(hy.now(mate)["id"]) != "g_grief" or Talk.mood(g, mate)[1] != "mood_grief":
			print("bad: the one left behind does not grieve")
			bad += 1
		if rec.is_empty() or int(rec["pid"]) != pid or str(rec["cause"]) != "age" or int(rec["kept"]) != 1 or int(rec["heir"]) != mate.pid or told.is_empty() or not bool(told[-1][2]):
			print("bad: the life of somebody who died is not kept, or not told: ", rec)
			bad += 1
		var noted := false
		for e: Array in g.story.log:
			noted = noted or (str(e[1]) == "died_age" and str(e[2]) == tok)
		if not noted or ev.passed.is_empty() or str(ev.passed[-1][3]) != tok:
			print("bad: the chronicle or the burial ground does not know of it")
			bad += 1
		ev.now = {}
		while ev.passed.size() > 1:
			ev.passed.pop_front()
		heard.clear()
		ev._choose()
		print("FATE the day after: %s; heard %s; chronicle: %s" % [ev.now, heard, g.story.text(g.story.log[-1])])
		if str(ev.now.get("kind", "")) != "funeral" or str(ev.now.get("comm", "")) != comm or heard.is_empty() or not str(heard[-1]).contains(name) or str(g.story.log[-1][1]) != "funeral_of":
			print("bad: the funeral is not theirs")
			bad += 1
		ev.now = {}
		m.ui.book.open_memorial(rec)
		await _frame(m)
		if not m.ui.sheet.visible:
			print("bad: the page of a life that is over does not open")
			bad += 1
		m.ui.close_sheet()
	# a tiger out for blood, and nobody near to stop it
	var prey: Agents.Unit = null
	for c in a.folk:
		if not c.node.visible or c.director != null or c.led or c == old:
			continue
		var safe := false
		for d in a._defenders():
			safe = safe or d.pos.distance_to(c.pos) < 8.0
		if not safe:
			prey = c
			break
	if prey == null:
		print("bad: nobody out of doors away from the warriors")
		bad += 1
	else:
		var name := a.name_of(prey)
		var pid := prey.pid
		a.spawn_tiger()
		var tiger: Agents.Unit = a.foes[-1]
		tiger.prey = true
		heard.clear()
		told.clear()
		t0 = 0.0
		while Hayat.GAP > 0 and t0 < 3.0:   # somebody has died today: where there is a gap between deaths, nobody else does for now, tiger or no tiger
			tiger.pos = prey.pos + Vector2(0.3, 0.2)
			tiger.cd = 0.0
			t0 += await _frame(m)
		if Hayat.GAP > 0 and (a.by_pid(pid) == null or hy.may_take() or hy.takes(prey)):
			print("bad: two die within the gap")
			bad += 1
		hy.last_death = -99
		t0 = 0.0
		while t0 < 20.0 and a.by_pid(pid) != null:
			tiger.pos = prey.pos + Vector2(0.3, 0.2)
			tiger.cd = 0.0
			t0 += await _frame(m)
		print("FATE a tiger beside %s: %s after %.1f s; told %s" % [name, "dead" if a.by_pid(pid) == null else "alive", t0, hy.died_text(hy.gone[-1])])
		if a.by_pid(pid) != null or str(hy.gone[-1]["cause"]) != "tiger" or tiger.prey or told.is_empty():
			print("bad: a tiger out for blood harms nobody")
			bad += 1
		a.foes.erase(tiger)
		tiger.node.queue_free()
		a._all_clear()
	# the sea takes a fisherman; a fever takes somebody nobody tended
	var fisher: Agents.Unit = null
	for c in a.folk:
		if c.work != null and Hayat.RISK.has(c.work.id) and not c.led and c.ill <= 0.0:
			fisher = c
			break
	if fisher == null:
		print("bad: nobody at dangerous work in this town")
		bad += 1
	else:
		var pid := fisher.pid
		var cause := str(Hayat.RISK[fisher.work.id])
		hy.last_death = -99
		hy._due = [[pid, -9.0, cause]]
		t0 = 0.0
		while t0 < 8.0 and a.by_pid(pid) != null:
			t0 += await _frame(m)
		print("FATE at work: ", hy.died_text(hy.gone[-1]))
		if a.by_pid(pid) != null or str(hy.gone[-1]["cause"]) != cause:
			print("bad: dangerous work never costs anybody")
			bad += 1
	var sick: Agents.Unit = a.folk[a.folk.size() / 2]
	var sick_pid := sick.pid
	hy.last_death = -99
	hy.doom(sick, "ill")
	hy.doom(sick, "ill")
	await _frame(m)
	await _frame(m)
	if a.by_pid(sick_pid) != null or str(hy.gone[-1]["cause"]) != "ill":
		print("bad: somebody doomed in the middle of a step is still here after it")
		bad += 1
	# whoever the player walks as can die too: the walk ends and their life is told
	var me: Agents.Unit = null
	for c in a.folk:
		if c.node.visible and w.can_walk(c) and c != old:
			me = c
			break
	w.open(me)
	w.walk()
	await _frame(m)
	told.clear()
	hy.die(me, "raid")
	await _frame(m)
	print("FATE walking as somebody who dies: mode '%s', page open %s, told %s" % [w.mode, m.ui.sheet.visible, told.size()])
	if w.mode != "" or w.who != null or not m.ui.sheet.visible or told.is_empty() or not bool(told[-1][1]):
		print("bad: the walk goes on after whoever is walked as has died")
		bad += 1
	m.ui.close_sheet()
	# an elder of a house: nobody takes their place at once
	var elder: Agents.Unit = null
	for c in a.kin:
		if c.age == 2 and c.home != null:
			elder = c
			break
	if elder != null:
		var home := elder.home
		hy.die(elder, "age")
		a.kith.sync()
		var again := false
		for c in a.kin:
			again = again or (c.age == 2 and c.home == home)
		if a.kin.has(elder) or again or not hy.still(home, 2):
			print("bad: an elder who dies is at once replaced")
			bad += 1
	# every life that is over can be told, in every language; and a save keeps them
	var was := L.lang
	for lang in 3:
		L.lang = lang
		for rec: Dictionary in hy.gone:
			var all := hy.died_text(rec) + str(hy.told_life(rec)) + str(hy.marks_of(rec, 99)) + str(hy.turns_of(rec)) + str(hy.road_of(rec["path"], str(rec["tok"])))
			if all.contains("hm_") or all.contains("hy_") or all.contains("{") or all.contains("%") or all.contains(":0:") or all.contains(":1:"):
				print("bad: words missing in language %d: %s" % [lang, all.left(400)])
				bad += 1
				break
		for k: String in Hayat.KEPT_LOG + ["ill", "well", "chose"]:
			if not L.T.has("hm_" + k):
				print("bad: the turn ", k, " has no words")
				bad += 1
	L.lang = 1
	for e: Array in hy.told_life(hy.gone[0]):
		print("FATE   ", e[1])
	L.lang = was
	var s1 := JSON.stringify(hy.save())
	var n_gone := hy.gone.size()
	hy.load_from(JSON.parse_string(s1))
	var s2 := JSON.stringify(hy.save())
	if s1 != s2 or hy.gone.size() != n_gone or n_gone < 5:
		print("bad: a save does not keep the lives that are over (%d and %d letters, %d lives)" % [s1.length(), s2.length(), hy.gone.size()])
		bad += 1
	var older: Dictionary = JSON.parse_string(s1)
	older["year"] = Hayat.YEAR_DAYS * 3   # (a save from when a year was three times as long)
	var somebody: Agents.Unit = a.folk[0]
	var age_was := hy.years(somebody)
	older["lives"][str(somebody.pid)]["born"] = g.day - age_was * Hayat.YEAR_DAYS * 3
	hy.load_from(older)
	if hy.years(somebody) != age_was:
		print("bad: a save from when a year was longer makes %s %d, not %d" % [a.name_of(somebody), hy.years(somebody), age_was])
		bad += 1
	hy.load_from(JSON.parse_string(s1))
	var e1 := JSON.stringify(ev.save())
	ev.passed.append([g.day, "melayu", "3,4", "n:melayu:0:1"])
	var keep: Dictionary = JSON.parse_string(JSON.stringify(ev.save()))
	ev.load_from(keep)
	if ev.passed.is_empty() or str(ev.passed[-1][3]) != "n:melayu:0:1":
		print("bad: a save forgets who is to be buried")
		bad += 1
	ev.load_from(JSON.parse_string(e1))
	# sixty days on, left to itself: people are born, grow up, grow old and die, and the kampung is still there
	var day := g.day
	var pop0 := g.pop
	var deaths0 := int(g.stats.get("deaths", 0))
	var most := 0
	var gap := 99
	var last := -99
	for k in 60:
		g.day += 1
		var d0 := int(g.stats.get("deaths", 0))
		hy.new_day()
		most = maxi(most, int(g.stats.get("deaths", 0)) - d0)
		if int(g.stats.get("deaths", 0)) > d0:
			gap = mini(gap, g.day - last)
			last = g.day
		for q in 3:
			await _frame(m)
		while g.pop < mini(pop0, g.pop_cap) and g.homeless == 0:   # (newcomers take the empty beds, as they do in a day)
			g._arrive()
	t0 = 0.0
	while t0 < 4.0:   # (those who turned sixty meanwhile come to look it)
		t0 += await _frame(m)
	var olds := 0
	for c in a.folk:
		olds += 1 if c.age == 2 else 0
	var whole := JSON.stringify(hy.gone).length()
	print("FATE sixty days on: pop %d -> %d, %d died (%d in the worst night, never fewer than %d days apart), %d of the villagers are old, %d lives remembered, %d letters in a save (%d of them the lives that are over)" % [pop0, g.pop,
		int(g.stats.get("deaths", 0)) - deaths0, most, gap, olds, hy.gone.size(), JSON.stringify(hy.save()).length(), whole])
	var died := int(g.stats.get("deaths", 0)) - deaths0
	if died < 4 or most > Hayat.AGE_DEATHS or gap < Hayat.GAP or g.pop < pop0 - 6 or hy.gone.size() > Hayat.GONE_MAX:
		print("bad: sixty days do not go by as they should")
		bad += 1
	g.day = day
	print("FATE all well" if bad == 0 else "FATE %d things wrong" % bad)

## Catching and finding (--check=finds): the table of kinds, their pictures and their words; what lies about each day;
## picking up, creeping up on the shy ones, a line in the water from the wait to the catch; the book and the save.
## Best with --demo=city, and worth a run with --site=2 (no river) and --site=4 (no pond).
static func check_finds(m: Node) -> void:
	var g: Game = m.game
	var a := g.agents
	var w: Walk = m.walk
	var fi := g.finds
	var bad := PackedStringArray()
	Anim.ready()
	# ---- the table ----
	var ids := {}
	var per := {}
	for k: Dictionary in Finds.KINDS:
		var id := str(k["id"])
		if ids.has(id):
			bad.append("two kinds are called " + id)
		ids[id] = true
		for f: String in ["n", "d"]:
			var t: Array = k[f]
			if t.size() != 3 or str(t[0]) == "" or str(t[1]) == "" or str(t[2]) == "":
				bad.append("%s: its %s is not in three languages" % [id, f])
			for s: String in t:
				for c in s.length():
					if s.unicode_at(c) > 32 and not m.ui.font.has_char(s.unicode_at(c)):
						bad.append("no '%s' in the font, for %s" % [s[c], id])
		for at: String in k["at"]:
			if not (at in ["sea", "river", "pond", "shore", "forest", "field", "bank"]):
				bad.append("%s is found at '%s'" % [id, at])
			per[at] = int(per.get(at, 0)) + 1
		var on_line: bool = (k["at"] as Array)[0] in ["sea", "river", "pond"]
		if on_line != k.has("size"):
			bad.append("%s: only what is caught on a line has a length" % id)
		for r: String in k.get("get", {}):
			if not (r in D.RES):
				bad.append("%s gives '%s', which is no good of the stores" % [id, r])
		for h: String in k.get("when", []):
			if not (h in ["day", "dusk", "night"]):
				bad.append("%s is about at '%s'" % [id, h])
		if not (Finds.page(k) in Finds.PAGES) or not L.T.has("fd_pg_" + Finds.page(k)):
			bad.append("%s has no section in the book" % id)
		var pen := Glyphs.Pen.new()
		FindArt._sketch(pen, "fd_" + id, Glyphs.INK)
		if pen.out.ix.size() < 30:
			bad.append("%s has no picture" % id)
		var mk := FindArt.marker(k)
		if (mk.get_node("body") as MeshInstance3D).mesh.get_surface_count() == 0:
			bad.append("%s has nothing to lie on the ground" % id)
		FindArt.sway(mk, 1.0)
		mk.free()
		if on_line == false and bool(k.get("shy", false)) and not bool(k.get("bug", false)):
			bad.append("%s is shy and is no creature" % id)
	for key: String in ["act_cast", "act_pull", "act_pick", "fd_pull", "fd_fight", "fd_away", "fd_early", "fd_new", "fd_size", "fd_record", "fd_count", "fd_book", "fd_shy_tip",
			"fd_rain", "fd_fruit", "fd_site", "fd_season_ne", "fd_season_sw", "fd_unknown", "fd_longest", "fd_times", "fd_none_here", "book_finds", "book_finds_d", "ms_found",
			"fd_wait_sea", "fd_wait_river", "fd_wait_pond", "fd_when_day", "fd_when_dusk", "fd_when_night",
			"fd_at_sea", "fd_at_river", "fd_at_pond", "fd_at_shore", "fd_at_forest", "fd_at_field", "fd_at_bank"]:
		if not L.T.has(key) or (L.T[key] as Array).size() != 3:
			bad.append("no words for " + key)
	print("FINDS %d kinds: %s" % [Finds.total(), str(per)])
	# ---- something bites in every water at every hour, and the rare are rare ----
	g.sky.speed = 0.0
	g.sky.raining = false
	g.sky.next_rain = 9999.0
	g.peace = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for hr: Array in [["day", 0.2], ["dusk", 0.55], ["night", 0.8]]:
		g.sky.t = hr[1]
		if fi.hour() != hr[0]:
			bad.append("at %.2f of the day it is '%s', not %s" % [hr[1], fi.hour(), hr[0]])
		for water: String in ["sea", "river", "pond"]:
			var seen := {}
			for n in 3000:
				var k := fi._roll(water, rng, true)
				if not k.is_empty():
					seen[k["id"]] = int(seen.get(k["id"], 0)) + 1
			if seen.is_empty():
				bad.append("nothing bites in the %s by %s" % [water, hr[0]])
			var common := 0
			var seldom := 0
			for id: String in seen:
				if int(Finds.kind(id)["rare"]) == 0:
					common = maxi(common, int(seen[id]))
				elif int(Finds.kind(id)["rare"]) == 2:
					seldom = maxi(seldom, int(seen[id]))
			if seldom > 0 and common > 0 and seldom * 3 > common:
				bad.append("in the %s by %s the rare fish come as often as the common: %s" % [water, hr[0], str(seen)])
	# whatever the place, every kind that is said to live here can be come by
	var can := {}
	for hr: float in [0.2, 0.55, 0.8]:
		g.sky.t = hr
		for k: Dictionary in Finds.KINDS:
			var kk := k.duplicate()
			kk.erase("season")
			kk.erase("fruit")
			kk.erase("rain")
			if not fi.about(kk):
				continue
			for at: String in k["at"]:
				if at in ["sea", "river", "pond"]:
					var also: String = at if at == "sea" else ("pond" if Terrain.has_pond() else "river") if at == "pond" else ("river" if Terrain.has_river() else "pond")
					can[k["id"]] = also
				else:
					can[k["id"]] = at
	var never := PackedStringArray()
	for k: Dictionary in Finds.KINDS:
		if not can.has(k["id"]) and not k.has("site"):
			never.append(str(k["id"]))
	if not never.is_empty():
		bad.append("never to be had in this place: " + ", ".join(never))
	# ---- what lies about ----
	g.sky.t = 0.2
	fi.scatter()
	var lay := {}
	for s: Dictionary in fi.spots:
		var gr := fi.ground(s["p"])
		lay[gr] = int(lay.get(gr, 0)) + 1
		if gr == "" or not (Finds.kind(str(s["id"]))["at"] as Array).has(gr):
			bad.append("%s lies on '%s'" % [s["id"], gr])
	for s: Dictionary in fi.spots:
		for s2: Dictionary in fi.spots:
			if s != s2 and (s["p"] as Vector2).distance_to(s2["p"]) < Finds.APART:
				bad.append("two finds lie %.1f apart" % (s["p"] as Vector2).distance_to(s2["p"]))
	var first := str(fi.spots.map(func(s: Dictionary) -> String: return "%s@%s" % [s["id"], str(s["p"])]))
	fi.scatter()
	if first != str(fi.spots.map(func(s: Dictionary) -> String: return "%s@%s" % [s["id"], str(s["p"])])):
		bad.append("the same day lays out other things the second time")
	print("FINDS today: %d things lying about, %s" % [fi.spots.size(), str(lay)])
	if fi.spots.size() < 8:
		bad.append("only %d things lie about" % fi.spots.size())
	# ---- somebody to do it ----
	Engine.time_scale = 4.0
	var t0 := 0.0
	while t0 < 4.0:
		t0 += await _frame(m)
	var u: Agents.Unit = null
	for c in a.folk:
		if c.node.visible and w.can_walk(c) and c.age == 1:
			u = c
			break
	if u == null:
		print("bad: nobody to take in hand")
		return
	w.open(u)
	w.walk()
	await _frame(m)
	var shown := 0
	for s: Dictionary in fi.spots:
		shown += 1 if s["node"] != null else 0
	if shown == 0:
		bad.append("nothing to be seen on the ground while walking")
	# picking up: something that keeps still
	var still := -1
	var shy := -1
	for i in fi.spots.size():
		var k := Finds.kind(str(fi.spots[i]["id"]))
		if fi.there(i) and not bool(k.get("shy", false)) and still < 0:
			still = i
		elif not bool(k.get("shy", false)) or shy >= 0:
			continue
		elif fi.lives(k):
			shy = i
	var acts_of := func() -> PackedStringArray:
		var out := PackedStringArray()
		for b: Button in w.acts.get_children():
			out.append(b.text)
		return out
	if still < 0:
		bad.append("nothing that keeps still lies about today")
	else:
		var sp: Dictionary = fi.spots[still]
		var kd := Finds.kind(str(sp["id"]))
		u.pos = (sp["p"] as Vector2) + Vector2(0.4, 0.0)
		u.lift = 0.0
		for n in 3:
			await _frame(m)
		if not acts_of.call().has(L.t("act_pick")):
			bad.append("beside a %s nothing offers to pick it up: %s" % [sp["id"], str(acts_of.call())])
		var had := {}
		for r: String in kd.get("get", {}):
			had[r] = float(g.res[r])
			g.res[r] = minf(float(g.res[r]), float(g.cap) - 5.0)
			had[r] = float(g.res[r])
		w._do("pick")
		t0 = 0.0
		while w.act == "pick" and t0 < 8.0:
			t0 += await _frame(m)
		if not fi.has(str(sp["id"])) or fi.there(still) or sp["node"] != null:
			bad.append("a %s picked up is not in the book, or lies there still (%.1f s, act '%s')" % [sp["id"], t0, w.act])
		for r: String in had:   # (what the stores hold is being eaten all the while: what the find itself says counts)
			if int((w._find.get("get", {}) as Dictionary).get(r, 0)) < 1:
				bad.append("a %s brings the stores no %s" % [sp["id"], r])
		for n in 2:
			await _frame(m)
		if not w.find_box.visible or w._find.get("id", "") != sp["id"] or not bool(w._find.get("new", false)):
			bad.append("no card for the first %s" % sp["id"])
		if fi.near(u.pos) == still:
			bad.append("what was picked up can be picked up again")
	# the shy ones
	if shy < 0:
		bad.append("nothing shy lives here today")
	else:
		var sp: Dictionary = fi.spots[shy]
		var kd := Finds.kind(str(sp["id"]))
		g.sky.t = {"day": 0.2, "dusk": 0.55, "night": 0.8}[(kd.get("when", ["day"]) as Array)[0]]
		fi._t = 0.0
		u.pos = (sp["p"] as Vector2) + Vector2(1.2, 0.0)
		u.lift = 0.0
		u.vel = 1.0
		for n in 2:
			await _frame(m)
		if not fi.there(shy):
			bad.append("a %s is not about at its own hour" % sp["id"])
		var fled := fi.startle(u, 1.0)
		if fled < 1 or fi.there(shy):
			bad.append("a %s keeps still for somebody who comes running" % sp["id"])
		sp["off"] = false
		if fi.startle(u, 0.4) != 0 or not fi.there(shy):
			bad.append("a %s flees from somebody creeping up" % sp["id"])
		u.vel = 0.0
		u.pos = (sp["p"] as Vector2) + Vector2(0.3, 0.0)
		w._do("pick")
		t0 = 0.0
		while w.act == "pick" and t0 < 8.0:
			t0 += await _frame(m)
		if not fi.has(str(sp["id"])):
			bad.append("a %s crept up on is not caught" % sp["id"])
	g.sky.t = 0.2
	# by night the things of the day are not there
	var hidden := 0
	for i in fi.spots.size():
		var k := Finds.kind(str(fi.spots[i]["id"]))
		if k.has("when") and not (k["when"] as Array).has("day") and not fi.picked.has(i):
			hidden += 1
			if fi.there(i):
				bad.append("a %s is about by day" % k["id"])
	# ---- a line in the water ----
	var waters := {}
	for j in range(2, Terrain.N - 2):
		for i in range(2, Terrain.N - 2):
			var p := Vector2(i + 0.5, j + 0.5)
			if w.stand(p, 0.0) < -0.5 or g.occ.has(Vector2i(i, j)) or g.terrain.tile(i, j) == Terrain.WATER:
				continue
			var wa := fi.water_at(p, Vector2.DOWN)
			if wa.is_empty() or waters.has(wa["kind"]) or Terrain.water_dist(p.x, p.y) > Finds.REACH - 0.25:
				continue
			var sure := true   # (not where a river meets the sea, and a step aside is another water)
			for dq: Vector2 in [Vector2(0.05, 0), Vector2(-0.05, 0), Vector2(0, 0.05), Vector2(0, -0.05)]:
				for face: Vector2 in [Vector2.DOWN, Vector2.UP, Vector2.LEFT, Vector2.RIGHT]:
					sure = sure and fi.water_at(p + dq, face).get("kind", "") == wa["kind"]
			if sure:
				waters[wa["kind"]] = p
	print("FINDS water to fish in: %s" % str(waters))
	if not waters.has("sea") or waters.size() < 2:
		bad.append("no sea, or no fresh water, to fish in: " + str(waters))
	var caught := 0
	for wk: String in waters:
		if w.mode != "walk" or w.who != u:   # (a festival may have called them away)
			u.director = null
			w.open(u)
			w.walk()
		u.pos = waters[wk]
		u.lift = 0.0
		u.vel = 0.0
		w._rise()
		w._way = Vector2.DOWN
		w._acts_key = "-"
		for n in 3:
			await _frame(m)
		if not acts_of.call().has(L.t("act_cast")):
			bad.append("by the %s nothing offers to fish: %s (mode '%s', act '%s', talking %s, water %s, put at %s and now at %s, state %s, %.2f from the water)" % [wk, str(acts_of.call()), w.mode, w.act, str(w.meet.on()), str(fi.water_at(u.pos, w._way)), str(waters[wk]), str(u.pos), u.state, Terrain.water_dist(u.pos.x, u.pos.y)])
			continue
		w._do("cast")
		await _frame(m)
		if w.act != "fish" or not fi.fishing() or fi.line["kind"] != wk:
			bad.append("the line does not go out into the %s: act '%s', line %s, at %s" % [wk, w.act, str(fi.line), str(u.pos)])
			continue
		if not acts_of.call().has(L.t("act_pull")):
			await _frame(m)
		# too soon
		var till := float(fi.line["till"])
		w._do("pull")
		if float(fi.line["till"]) <= till or fi.line["phase"] != "wait":
			bad.append("a pull on an empty line costs nothing")
		# the bite, and letting it go
		fi.line["till"] = float(fi.line["t"])
		t0 = 0.0
		while fi.line["phase"] != "bite" and t0 < 3.0:
			t0 += await _frame(m)
		if fi.line["phase"] != "bite":
			bad.append("nothing ever bites in the %s" % wk)
			continue
		await _frame(m)
		if u.anim != "angle":
			bad.append("fishing looks like '%s'" % u.anim)
		t0 = 0.0
		while fi.line["phase"] == "bite" and t0 < 4.0:
			t0 += await _frame(m)
		if fi.line["phase"] != "wait" or not w._find.has("away"):
			bad.append("a bite nobody answers does not get away")
		# and landing three of them
		for n in 3:
			var before := int(g.stats.get("finds", 0))
			var fish := float(g.res["ikan"])
			g.res["ikan"] = minf(fish, float(g.cap) - 5.0)
			fish = float(g.res["ikan"])
			var pulls := 0
			t0 = 0.0
			fi.line["till"] = float(fi.line["t"])
			while int(g.stats.get("finds", 0)) == before and t0 < 20.0:
				t0 += await _frame(m)
				if fi.line.is_empty():
					break
				if fi.line["phase"] == "bite":
					w._do("pull")
					pulls += 1
				elif fi.line["phase"] == "fight":
					fi.line["till"] = float(fi.line["t"])
			if int(g.stats.get("finds", 0)) == before:
				bad.append("no fish landed in the %s after %d pulls" % [wk, pulls])
				break
			var res: Dictionary = fi.line["res"]
			var kd := Finds.kind(str(res["id"]))
			caught += 1
			if pulls != int(Finds.PULLS[int(kd["rare"])]):
				bad.append("a %s took %d pulls" % [res["id"], pulls])
			if int(res["size"]) < int(kd["size"][0]) or int(res["size"]) > int(kd["size"][1]):
				bad.append("a %s of %d cm" % [res["id"], int(res["size"])])
			if int((res.get("get", {}) as Dictionary).get("ikan", 0)) < 1:
				bad.append("a %s brings the stores no fish" % res["id"])
			if not ((kd["at"] as Array).has(wk) or not Terrain.has_pond() or not Terrain.has_river()):
				bad.append("a %s out of the %s" % [res["id"], wk])
			await _frame(m)
			if not w.find_box.visible:
				bad.append("no card for a %s" % res["id"])
			fi.line["till"] = float(fi.line["t"])   # (the catch has been looked at)
			await _frame(m)
		# up and away
		w.auto = Vector2(1, 0)
		t0 = 0.0
		while w.act == "fish" and t0 < 3.0:
			t0 += await _frame(m)
		w.auto = Vector2.INF
		if w.act != "" or fi.fishing():
			bad.append("one cannot walk away from the line")
	print("FINDS %d fish landed, %d kinds in the book" % [caught, fi.found()])
	# ---- the book, the milestones, the save ----
	if g.story.value("found") != fi.found() or fi.found() < 2:
		bad.append("the book counts %d kinds, the milestones %d" % [fi.found(), g.story.value("found")])
	w.leave()
	for s: Dictionary in fi.spots:
		if s["node"] != null:
			bad.append("things lie about for nobody to pick up")
			break
	for lang in 3:
		L.lang = lang
		m.ui.book.open("finds")
		await _frame(m)
		var rows: int = m.ui.sheet_body.find_children("*", "PanelContainer", true, false).size()
		if rows < Finds.total():
			bad.append("the book shows %d of %d kinds" % [rows, Finds.total()])
		for k: Dictionary in Finds.KINDS:
			if fi.hint(k) == "":
				bad.append("no word on where to look for " + str(k["id"]))
	m.ui.close_sheet()
	L.lang = 1
	fi.picked[0] = true   # (if a day has gone by meanwhile, what was picked up has been forgotten, as it should be)
	var saved := JSON.stringify(fi.save())
	var was_got: Dictionary = fi.got.duplicate(true)
	var was_picked := fi.picked.size()
	fi.load_from(JSON.parse_string(saved))
	var same := fi.got.size() == was_got.size()
	for id: String in was_got:
		same = same and fi.got.has(id) and str(fi.got[id]) == str(was_got[id])
	if not same or fi.picked.size() != was_picked or was_picked < 1:
		bad.append("the collection does not come back from a save: %d kinds and %d picked up before, %d and %d after" % [was_got.size(), was_picked, fi.got.size(), fi.picked.size()])
	fi.scatter()
	for i in fi.spots.size():
		if fi.picked.has(i) and fi.there(i):
			bad.append("what was picked up today lies there again after loading")
	fi.load_from({"got": {"nonesuch": [1, 0, 1], "kembung": "x"}})
	if fi.found() != 0:
		bad.append("a save with nonsense in it is believed")
	fi.load_from(null)
	Engine.time_scale = 1.0
	for b in bad:
		print("bad: ", b)
	print("FINDS all well" if bad.is_empty() else "FINDS %d things wrong" % bad.size())

## --check=help: walk mode — the villager in the player's hand lends a hand at a workplace.
static func check_help(m: Node) -> void:
	var g: Game = m.game
	var a := g.agents
	var w: Walk = m.walk
	var bad := 0
	g.sky.t = 0.2
	g.sky.speed = 0.0
	g.sky.raining = false
	g.sky.next_rain = 9999.0
	var t0 := 0.0
	while t0 < 6.0:
		t0 += await _frame(m)
	for id: String in ["sawah", "balak", "jeti", "lombong", "tukang", "perigi", "kebun"]:
		var b := g.find(id)
		if b == null:
			print("HELP no ", id, " in this town")
			continue
		var u: Agents.Unit = null
		for c in a.folk:
			if c.work != b and c.work != null and c.node.visible and w.can_walk(c) and c.age == 1 and c.state == "work":
				u = c
				break
		if u == null:
			print("bad: nobody to take in hand")
			bad += 1
			break
		var own := u.work
		var slot := u.slot
		w.open(u)
		w.walk()
		u.pos = g.door(b)
		u.lift = 0.0
		await _frame(m)
		var near := w._near_work()
		if near != b:
			print("bad: at the door of the ", id, " the hand is offered at ", near.id if near != null else "nothing")
			bad += 1
			w.close()
			continue
		# the hands at the place before, and with ours
		var before := 0.0
		var n := 0
		t0 = 0.0
		while t0 < 3.0:
			t0 += await _frame(m)
			before += b.eff
			n += 1
		before /= maxf(1.0, n)
		w._do("work")
		var with := 0.0
		n = 0
		var anims := {}
		var far := 0.0
		t0 = 0.0
		while t0 < 24.0:
			t0 += await _frame(m)
			if t0 > 3.0:
				with += b.eff
				n += 1
			anims[u.anim] = int(anims.get(u.anim, 0)) + 1
			far = maxf(far, u.pos.distance_to(Vector2(b.center().x, b.center().z)))
		with /= maxf(1.0, n)
		var busy := 0
		for k: String in anims:
			if not (k in ["idle", "walk", "stroll"]):
				busy += int(anims[k])
		var all := 0
		for k: String in anims:
			all += int(anims[k])
		print("HELP %-8s hands %.2f -> %.2f; at work %d%% of the time; strayed %.1f tiles; %s" % [id, before, with, busy * 100 / maxi(1, all), far, str(anims.keys()).left(120)])
		if w.act != "work" or with < before + 0.8 or busy * 100 < all * 40 or far > 4.5:
			print("bad: lending a hand at the ", id, " does not come to much")
			bad += 1
		# the stick ends it; they are their own again
		w.auto = Vector2(0.0, 1.0)
		t0 = 0.0
		while t0 < 1.5:
			t0 += await _frame(m)
		w.auto = Vector2.INF
		if w.act != "" or w._job != null or u.slot != slot or u.beat != null or u.hold != "":
			print("bad: tools not put down: act '", w.act, "' slot ", u.slot, "/", slot, " hold '", u.hold, "'")
			bad += 1
		w.close()
		t0 = 0.0
		while t0 < 20.0 and not (u.state in ["to_work", "work_walk", "work"] and u.work == own):
			t0 += await _frame(m)
		if u.work != own or not (u.state in ["to_work", "work_walk", "work"]):
			print("bad: afterwards they do not go back to their own work: ", u.state)
			bad += 1
	# who is not asked: children, and at the brewery those who do not drink
	var kid: Agents.Unit = null
	for c in a.kin:
		if c.age == 0:
			kid = c
			break
	var field := g.find("sawah")
	if kid != null and field != null and w.can_walk(kid):
		w.open(kid)
		w.walk()
		kid.pos = g.door(field)
		await _frame(m)
		if w._near_work() != null:
			print("bad: a child is put to work")
			bad += 1
		w.close()
	var brew := g.find("lihing")
	for c in a.folk:
		if brew != null and not D.COMM_INFO[c.comm]["tuak"]:
			if w.can_help(brew, c):
				print("bad: somebody who does not drink is asked to brew")
				bad += 1
			break
	if not L.T.has("act_work") or not L.T.has("act_stop"):
		print("bad: a text is missing")
		bad += 1
	print("HELP all well" if bad == 0 else "HELP %d wrong" % bad)

## --check=glimmer: the lights on the water after dark (Glimmer) and the people who come to look at them.
static func check_glimmer(m: Node) -> void:
	var g: Game = m.game
	var a := g.agents
	var bad := 0
	var was_told := Prefs.told_glim
	Prefs.told_glim = true
	g.sky.raining = false
	g.sky.next_rain = 9999.0
	if g.terrain.water_mat == null:
		print("bad: the water has no material to give the lights to")
		bad += 1
	# 1. dusk: the picture is painted, there are lights in it and places on the bank to see them from
	g.sky.t = 0.53
	g.sky.speed = 1.0
	Engine.time_scale = 4.0
	var t0 := 0.0
	while t0 < 5.0:
		t0 += await _frame(m)
	var lights := g.glim.lights
	print("GLIMMER ", lights, " lights painted, ", g.glim.spots.size(), " places on the bank, the brightest at ", g.glim.best(), ", night ", snappedf(g.sky.night, 0.01))
	if g.glim.tex == null or lights <= 0 or g.glim.spots.is_empty():
		print("bad: nothing lies on the water")
		bad += 1
	elif g.terrain.water_mat.get_shader_parameter("glim_tex") != g.glim.tex:
		print("bad: the water was not given the picture")
		bad += 1
	for s: Array in g.glim.spots:
		var t := Vector2i(int(s[0].x - s[1].x * 0.22), int(s[0].y - s[1].y * 0.22))
		if g.terrain.tile(t.x, t.y) == Terrain.WATER or g.occ.has(t) or g.terrain.tile(t.x + int(s[1].x), t.y + int(s[1].y)) != Terrain.WATER:
			print("bad: a place to look from that is not on the bank: ", s)
			bad += 1
	# 2. the evening: people come down, sit on dry ground and face the water
	var seen := {}
	var most := 0
	var wet := 0
	var askew := 0
	var sat := {}
	while g.sky.t < 0.6:
		var dt := await _frame(m)
		var now := 0
		for u in a.folk:
			if u.state == "gaze":
				now += 1
				seen[u.serial] = true
				sat[u.serial] = float(sat.get(u.serial, 0.0)) + dt
				var t := Vector2i(int(u.pos.x), int(u.pos.y))
				var way := g.glim.water_from(u.pos)
				if g.terrain.tile(t.x, t.y) == Terrain.WATER or way == Vector2.ZERO:
					wet += 1
				elif sat[u.serial] > 3.0 and absf(angle_difference(u.node.rotation.y, atan2(way.x, way.y))) > 0.3:
					askew += 1
		most = maxi(most, now)
	print("GLIMMER by t=0.60: ", seen.size(), " people came to look, ", most, " at once; not on the bank ", wet, ", not facing the water ", askew)
	if seen.is_empty() or wet > 0 or askew > 0:
		print("bad: nobody on the bank, or somebody in the wrong place")
		bad += 1
	# 3. a new lamp by the water is in the picture soon after
	var lamp := Demo.put_near(g, "pelita", Vector2i(int(g.glim.best().x), int(g.glim.best().y)))
	t0 = 0.0
	while t0 < 4.0:
		t0 += await _frame(m)
	print("GLIMMER a lamp more: ", lights, " -> ", g.glim.lights, " lights")
	if lamp == null or g.glim.lights != lights + 1:
		print("bad: the new lamp is not on the water")
		bad += 1
	# 4. rain sends them indoors; nobody is left sitting there through the night
	g.sky.t = 0.56
	t0 = 0.0
	while t0 < 30.0 and _gazing(a) == 0:
		t0 += await _frame(m)
	var before := _gazing(a)
	g.sky.raining = true
	g.sky.rain_left = 30.0
	t0 = 0.0
	while t0 < 3.0:
		t0 += await _frame(m)
	print("GLIMMER rain: ", before, " on the bank, ", _gazing(a), " a moment later")
	if _gazing(a) > 0:
		print("bad: somebody sits in the rain")
		bad += 1
	g.sky.raining = false
	g.sky.rain_left = 0.0
	g.sky.next_rain = 9999.0
	g.sky.t = 0.6
	while g.sky.t < 0.7:
		await _frame(m)
	print("GLIMMER at t=0.70: ", _gazing(a), " still on the bank")
	if _gazing(a) > 0:
		print("bad: somebody stays out on the bank all night")
		bad += 1
	if not L.T.has("glim_note") or not L.T.has("do_gaze"):
		print("bad: a text is missing")
		bad += 1
	Engine.time_scale = 1.0
	Prefs.told_glim = was_told
	print("GLIMMER all well" if bad == 0 else "GLIMMER %d wrong" % bad)

static func _gazing(a: Agents) -> int:
	var n := 0
	for u in a.folk:
		if u.state == "gaze" or u.state == "gaze_go":
			n += 1
	return n

static func _frame(m: Node) -> float:
	await m.get_tree().process_frame
	return m.get_process_delta_time()

## Role play (--check=deeds): every building has something to do and it can be done; new buildings get deeds without being told; talk,
## presents, errands and the saving of all that. Best with --demo=city.
static func check_deeds(m: Node) -> void:
	var g: Game = m.game
	var a := g.agents
	var w: Walk = m.walk
	var bo := g.bonds
	var bad := PackedStringArray()
	Anim.ready()
	# ---- the tables ----
	for id: String in D.B:
		var l := Deeds.of(id)
		if l.is_empty() and not (id in Deeds.DRESS):
			bad.append("nothing to do at " + id)
		if not l.is_empty() and D.B[id]["cat"] != "decor" and l.size() < 3:
			bad.append("only %d things to do at %s" % [l.size(), id])
		bad.append_array(Deeds.faults(id, l))
	var count := PackedStringArray()
	for id: String in D.B:
		count.append("%s %d" % [id, Deeds.of(id).size()])
	print("DEEDS ", ", ".join(count))
	for k: String in Deeds.KINDS:
		bad.append_array(Deeds.faults("kind " + k, Deeds.KINDS[k]))
	for c: String in Deeds.WHEN + ["pay", "serve"]:
		if not (c in Deeds.HIDE) and not L.T.has("cant_" + c):
			bad.append("no words for why not: " + c)
	# buildings nobody has heard of yet
	for e: Array in [["wayang", {"cat": "town", "serve": {"fun": [0, 20, 30, 40]}}, "show"], ["pelancong", {"cat": "town", "workers": [2], "kind": "guide"}, "guide"],
			["kilang_x", {"cat": "trade", "workers": [2], "in": {"kayu": 1}, "out": {"emas": 1}}, ""], ["apa_x", {"cat": "town"}, ""], ["hias_x", {"cat": "decor"}, ""]]:
		var k := Deeds.kind_of(e[0], e[1])
		var l := Deeds.list_for(e[0], e[1])
		print("DEEDS a new building %s would be a %s with %d deeds" % [e[0], k, l.size()])
		if l.is_empty() or (e[2] != "" and k != e[2]):
			bad.append("a new building '%s' gets kind '%s' and %d deeds" % [e[0], k, l.size()])
	# ---- the letters: the font of the game holds only the characters it needs ----
	var texts: Array = []
	for id: String in D.B:
		for d: Dictionary in Deeds.of(id):
			texts.append_array([d["name"]] + (d["say"] as Array))
	for k: String in Deeds.KINDS:
		for d: Dictionary in Deeds.KINDS[k]:
			texts.append_array([d["name"]] + (d["say"] as Array))
	for k: String in Parley.LINES:
		texts.append_array(Parley.LINES[k])
	for k: String in L.T:
		texts.append(L.T[k])
	var lost := {}
	for t: Array in texts:
		for s: String in t:
			for c in s.length():
				if s.unicode_at(c) > 32 and not m.ui.font.has_char(s.unicode_at(c)):
					lost[s[c]] = s
	for c: String in lost:
		bad.append("no '%s' in the font, for: %s" % [c, lost[c]])
	# ---- doing it ----
	g.sky.t = 0.2
	g.sky.speed = 0.0
	g.sky.raining = false
	g.sky.next_rain = 9999.0
	g.peace = true
	Engine.time_scale = 4.0
	for r: String in D.RES:
		g.res[r] = maxf(float(g.res.get(r, 0.0)), 60.0)
	var t0 := 0.0
	while t0 < 6.0:
		t0 += await _frame(m)
	var u: Agents.Unit = null
	for c in a.folk:
		if c.node.visible and w.can_walk(c) and c.age == 1 and c.work != null:
			u = c
			break
	if u == null:
		bad.append("nobody to take in hand")
	else:
		w.open(u)
		w.walk()
		if not bo.is_me(u):
			bad.append("the first villager walked as is not the player's own")
		var seen := {}
		var places := 0
		var tried := 0
		var crews := 0
		for b in g.blds.duplicate():
			if seen.has(b.id) or not Deeds.any(b.id) or g.works.is_site(b) or b.woe != "":
				continue
			seen[b.id] = true
			places += 1
			u.pos = g.door(b) if D.B[b.id]["cat"] != "decor" else Vector2(b.center().x, b.center().z)
			u.lift = 0.0
			w._place_t = 0.0
			await _frame(m)
			var near := w.near_place()
			if near == null or (near.id != b.id and D.B[b.id]["cat"] != "decor"):
				bad.append("at the door of %s one is offered %s" % [b.id, near.id if near != null else "nothing"])
			var menu := Deeds.menu(g, b, u)
			if menu.is_empty():
				bad.append("an empty panel at " + b.id)
			var done := 0
			for e: Array in menu:
				var d: Dictionary = e[0]
				if d.get("do", "") == "crew":
					if Deeds.why_not(g, b, u, d) == "" and crews < 12:   # over to them, and a talk opens
						crews += 1
						w.do_deed(b, d)
						var cw := w._crew
						t0 = 0.0
						while w.act == "deed" and t0 < 30.0:
							t0 += await _frame(m)
						if w.meet.kind != "talk" or w.meet.m.work != b or w._crew != null:
							bad.append("no talk with those who work at %s: after %.1f s, panel '%s', %s, %.1f apart" % [b.id, t0, w.meet.kind, cw.state if cw != null else "-", cw.pos.distance_to(u.pos) if cw != null else 0.0])
						w.meet.shut()
					continue
				if Deeds.why_not(g, b, u, d) != "" or done >= 1 + int(places % 6 == 0):
					continue
				var was := int(bo.places.get(b.id, 0))
				w.do_deed(b, d)
				if w.act != "deed":
					bad.append("%s/%s does not begin" % [b.id, d["id"]])
					continue
				t0 = 0.0
				var anim := ""
				while w.act == "deed" and t0 < 30.0:
					t0 += await _frame(m)
					if w.act == "deed" and not u.walking:
						anim = u.anim
						w.act_t = maxf(w.act_t, float(d.get("secs", 8.0)) - 0.4)
				tried += 1
				done += 1
				var short: bool = d.get("do", "") == "serve" and int(bo.places.get(b.id, 0)) == was
				if w.act != "" or (not short and (anim != d["anim"] or int(bo.places.get(b.id, 0)) != was + 1)):
					bad.append("%s/%s: after %.0f s act '%s' anim '%s'" % [b.id, d["id"], t0, w.act, anim])
				if u.path.size() > 0 or u.walking or u.hold != "" or u.visit != null:
					bad.append("%s/%s leaves something behind" % [b.id, d["id"]])
				await _frame(m)
				if d.get("do", "") != "trade" and (w.meet.kind != "place" or w.meet.b != b or (w.meet.said == "" and d.get("do", "") != "about")):
					bad.append("%s/%s: what came of it is not shown" % [b.id, d["id"]])
				m.ui.close_sheet()
				if is_instance_valid(m.ui._card_dim):
					m.ui._card_dim.queue_free()
				w.meet.shut()
		print("DEEDS %d done at %d sorts of building, %d talks with who works there" % [tried, places, crews])
		if crews == 0:
			bad.append("nobody at work to talk with anywhere")
		# ---- a hand at the places that make nothing ----
		var hands := PackedStringArray()
		for b in g.blds.duplicate():
			if D.B[b.id].has("out") or not w.can_help(b, u) or b.id in hands:
				continue
			hands.append(b.id)
			u.pos = g.door(b)
			u.lift = 0.0
			await _frame(m)
			w._do("work")
			var busy := false
			t0 = 0.0
			while t0 < 14.0:
				t0 += await _frame(m)
				busy = busy or not (u.anim in ["idle", "walk", "stroll"])
			if w.act != "work" or not busy:
				bad.append("no hand to lend at %s (act '%s')" % [b.id, w.act])
			w._rise()
			await _frame(m)
		print("DEEDS a hand lent at ", ", ".join(hands))
		# ---- a talk ----
		var o: Agents.Unit = null
		for c in a.folk:
			if c != u and c.node.visible and not c.lying and c.age == 1 and c.home != u.home and c.wed != u.pid and c.director == null and c.role == "villager":
				o = c
				break
		u.pos = o.pos + Vector2(0.4, 0.0)
		w._do("greet")
		if w.meet.kind != "talk":
			bad.append("no talk with somebody near")
		else:
			o = w.meet.m
			var p0 := bo.points(o)
			for t: String in Parley.TONES:
				w.meet._tone(t)
			await _frame(m)
			if bo.points(o) <= p0:
				bad.append("a talk brings nobody closer")
			var p1 := bo.points(o)
			w.meet._tone("kind")
			if bo.points(o) != p1:
				bad.append("a second talk on the same day counts again")
			for c: Callable in [w.meet._work, w.meet._self]:
				c.call()
				if w.meet.said == "":
					bad.append("no answer")
			var r: String = Bonds.likes(o)
			var stock := float(g.res[r])
			w.meet._give(r)
			if float(g.res[r]) > stock - 0.9 or bo.points(o) < p1 + Bonds.GIFT_LIKED - 0.1 or bo.can_give(o):
				bad.append("a present goes wrong")
			w.meet.shut()
			if u.gr != 0.0 or o.chat != "":
				bad.append("a talk leaves something behind")
			# ---- hand in hand with their road through life (Hayat) ----
			var far: Agents.Unit = null
			for c in a.folk:
				if bo.can_know(c) and c.home != u.home and c.wed != u.pid and c.kid != u.pid and u.kid != c.pid and bo.points(c) < 1.0:
					far = c
					break
			if far != null:
				g.hayat.warm(u, far, 4)
				if absf(bo.points(far) - 4.0 * Bonds.WARMTH) > 0.1:
					bad.append("warmth from their life so far is not felt as friendship")
				bo.felt(u, far, -2)
				if bo.points(far) > 4.0 * Bonds.WARMTH:
					bad.append("a broken promise brings two closer")
			var lf := g.hayat.life(u)
			lf["now"] = {}
			if g.hayat.offer(u, "y_neighbour" if u.wed <= 0 else "w_home"):
				w._cross = true
				w.meet.open_talk(o)
				await _frame(m)
				var folded := w.card.get_combined_minimum_size().y
				w.meet.shut()
				await _frame(m)
				await _frame(m)
				if folded > 110.0 or w.card.get_combined_minimum_size().y <= folded:
					bad.append("the crossroads and a talk are open at once (%.0f, %.0f)" % [folded, w.card.get_combined_minimum_size().y])
				var back := JSON.stringify(g.hayat.save()["lives"][str(u.pid)]["now"])
				w.meet.open_talk(o)
				w.meet._tone("kind")
				if JSON.stringify(g.hayat.save()["lives"][str(u.pid)]["now"]) != back:
					bad.append("a talk takes the crossroads away")
				w.meet.shut()
			else:
				bad.append("no crossroads to try a talk at")
			lf["now"] = {}
			# ---- the errands, one of each sort ----
			var kinds := {}
			for day in 60:
				g.day += 1
				var e := bo.offer(o)
				if e.is_empty():
					bad.append("no errand on day %d" % g.day)
					break
				if Parley.request(g, e) == "" or Parley.request(g, e).contains("b_"):
					bad.append("asked badly: " + Parley.request(g, e))
				if kinds.has(e["kind"]):
					continue
				kinds[e["kind"]] = true
				bo.accept(e)
				if bo.goal_at() == Vector2.INF or Parley.todo(g) == "":
					bad.append("an errand that leads nowhere: " + str(e))
				var saved := JSON.stringify(bo.to_save())
				bo.load_from(JSON.parse_string(saved))
				if JSON.stringify(bo.to_save()) != saved:
					bad.append("not the same after saving: %s / %s" % [saved, JSON.stringify(bo.to_save())])
				if e["kind"] != "carry":
					var gb := bo.goal_building()
					u.pos = g.door(gb)
					w.do_errand(gb)
					t0 = 0.0
					while w.act == "deed" and t0 < 30.0:
						t0 += await _frame(m)
					if int(bo.errand.get("step", 0)) != 1:
						bad.append("errand not done at " + gb.id)
						bo.drop()
						continue
				var to := bo.goal_person()
				var before := bo.points(to)
				var runs := bo.runs
				w.meet.open_talk(to)
				w.meet._finish()
				w.meet.shut()
				if bo.runs != runs + 1 or not bo.errand.is_empty() or (before < 100.0 and bo.points(to) <= before):
					bad.append("errand not thanked for: " + str(e))
				if kinds.size() == 3:
					break
			print("DEEDS errands ", kinds.keys(), "; ", bo.friends(), " friends, happiness +%.1f" % bo.joy())
			if kinds.size() < 3:
				bad.append("only these errands in 60 days: " + str(kinds.keys()))
		w.leave()
		if w.act != "" or u.led:
			bad.append("still led after leaving")
		m.ui.book.open_me()
		await _frame(m)
		m.ui.close_sheet()
	Engine.time_scale = 1.0
	for t in bad:
		print("bad: ", t)
	print("DEEDS ", "all well" if bad.is_empty() else "%d bad" % bad.size())

static func check_hazard(m: Node) -> void:
	var g: Game = m.game
	var hz := g.haz
	var bad := 0
	g.peace = true
	g.raid_cd = 99999.0
	var spin := func(secs: float) -> void:
		for k in int(ceil(secs / 0.2)):
			hz.tick(0.2)
	# 1. the land: the water reaches some of it, and far from all
	var lows := hz._lows()
	var under := 0
	var land := 0
	for k in lows.size():
		if g.terrain.tiles[k] != Terrain.WATER:
			land += 1
			if lows[k] < Hazard.REACH - 0.25:
				under += 1
	print("HAZARD land: %d of %d tiles can go under (%d%%)" % [under, land, under * 100 / maxi(land, 1)])
	if under < 20 or under * 100 > land * 45:
		print("bad: the low ground is ", under, " tiles")
		bad += 1
	# 2. a long rain: a workshop by the water waits and starts again, one on high ground never notices
	var shop: Game.Bld = null
	var high: Game.Bld = null
	var field: Game.Bld = null
	for b in g.blds:
		if hz.stops(b) and hz.low_ground(b) and shop == null:
			shop = b
		if hz.stops(b) and hz.low_of(b) > Hazard.REACH + 0.5 and high == null:
			high = b
		if b.id in Hazard.FIELDS and hz.low_ground(b) and field == null:
			field = b
	if shop == null:   # nothing of this town stands low: a smithy is put by the water
		var spot_at := Vector2i(-1, -1)
		for j in Terrain.N:
			for i in Terrain.N:
				if spot_at.x < 0 and lows[j * Terrain.N + i] < 1.0 and g.can_place("tukang", i, j) == "":
					spot_at = Vector2i(i, j)
		if spot_at.x >= 0:
			shop = g.place("tukang", spot_at.x, spot_at.y, true)
			g.recompute()
			shop.workers = maxi(shop.workers, 1)
	if field == null:
		for j in Terrain.N:
			for i in Terrain.N:
				if field == null and lows[j * Terrain.N + i] < 1.0 and g.can_place("sawah", i, j) == "":
					field = g.place("sawah", i, j, true)
		g.recompute()
	var n_blds := g.blds.size()
	var goods := 0.0
	for r: String in g.res:
		goods += float(g.res[r])
	var was_bonus := g.bonus(field) if field != null else 0.0
	var notes: Array = []
	var hear := func(text: String, kind: int, _w: Callable) -> void: notes.append([text, kind])
	g.spot.connect(hear)
	hz.begin(0, 1.0)
	spin.call(Hazard.RISE_AFTER - 2.0)
	var early := shop.woe if shop != null else "?"
	spin.call(Hazard.RISE + 6.0)
	print("HAZARD high water: level %.2f, raining %s; by the water %s '%s' (was '%s' at the start), on high ground %s '%s', field silt %.0f days" % [hz.level, g.sky.raining,
		shop.id if shop != null else "-", shop.woe if shop != null else "", early, high.id if high != null else "-", high.woe if high != null else "", field.silt if field != null else -1.0])
	if hz.level < 0.95 or not g.sky.raining or shop == null or shop.woe != "flood" or early != "" or g.idle_reason(shop) != "flood" or (high != null and high.woe != "") or notes.is_empty():
		print("bad: the flood did not come as it should; notes ", notes)
		bad += 1
	if field == null or field.silt <= 0.0 or field.woe != "" or g.bonus(field) < was_bonus + Hazard.SILT - 0.01:
		print("bad: the field got no silt")
		bad += 1
	spin.call(hz.storm + Hazard.FALL + 8.0)
	var goods2 := 0.0
	for r: String in g.res:
		goods2 += float(g.res[r])
	print("HAZARD after it: level %.2f, storm %.0f, heavy %s, the workshop '%s', buildings %d (were %d), goods %.0f (were %.0f)" % [hz.level, hz.storm, g.sky.heavy, shop.woe if shop != null else "", g.blds.size(), n_blds, goods2, goods])
	if hz.level > 0.0 or hz.storm > 0.0 or g.sky.heavy or (shop != null and shop.woe != "") or g.blds.size() != n_blds or goods2 < goods - 0.5:
		print("bad: something stayed behind after the flood")
		bad += 1
	# 3. lightning with no fire watch: the neighbours put it out, the roof is scorched and mended for a little wood
	for b in g.blds:
		if b.id == "bomba":
			b.workers = 0
	var roof: Game.Bld = null
	for b in g.blds:
		if b.id == "rumah" and hz.can_burn(b):
			roof = b
			break
	var cannot := 0
	for id: String in ["istana", "sawah", "perigi", "jalan"]:
		var e := g.find(id)
		if e != null and hz.can_burn(e):
			cannot += 1
	g.res["kayu"] = 0.0
	notes.clear()
	var hit := hz.strike(roof)
	var lit := roof.woe
	var hands := 0
	if not hz.fires.is_empty() and hz.fires[0].act != null:
		var sc := hz.fires[0].act as FestActs.Scene
		hands = sc.parts.size() + sc.todo.size()
	spin.call(Hazard.SCORCH_AFTER)
	var mid := roof.woe
	spin.call(Hazard.BURN - Hazard.SCORCH_AFTER + 2.0)
	var after := roof.woe
	spin.call(6.0)
	var waits := roof.woe
	g.res["kayu"] = 100.0
	spin.call(1.0)
	var paid := 100.0 - float(g.res["kayu"])
	var mending := roof.woe
	spin.call(Hazard.MEND + 1.0)
	print("HAZARD fire, no watch: struck %s, '%s', %d called to it; still '%s' after %.0f s; then '%s'; without wood '%s'; with wood '%s' for %.0f; in the end '%s'; fires left %d" % [hit, lit, hands, mid,
		Hazard.SCORCH_AFTER, after, waits, mending, paid, roof.woe, hz.fires.size()])
	if not hit or lit != "fire" or hands < 3 or mid != "fire" or after != "scorch" or waits != "scorch" or mending != "mend" or absf(paid - Hazard.mend_cost(roof)) > 0.01 or roof.woe != "" or not hz.fires.is_empty() or cannot > 0 or notes.is_empty():
		print("bad: the fire without a watch went wrong (", cannot, " of the things that cannot burn could)")
		bad += 1
	# 4. the same with a staffed fire watch near: out sooner, nothing scorched, no wood spent; out of its reach it does not help
	var watch := Demo.put_near(g, "bomba", Vector2i(roof.i, roof.j))
	var far: Game.Bld = null
	if watch != null:
		for b in g.blds:
			if hz.can_burn(b) and Vector2(b.center().x - watch.center().x, b.center().z - watch.center().z).length() > Hazard.reach_of(1) + 1.0:
				far = b
	var wood := float(g.res["kayu"])
	var answers := hz.watch_for(roof)
	hz.strike(roof)
	var team_n := (hz.fires[0].act as Rescue.FireAct).team.size() if not hz.fires.is_empty() and hz.fires[0].act != null else 0
	var out_in := 0.0
	while not hz.fires.is_empty() and out_in < 60.0:
		hz.tick(0.2)
		out_in += 0.2
	print("HAZARD fire, with a watch: %d of the fire watch came, out in %.0f s (a roof is scorched after %.0f)" % [team_n, out_in, Hazard.SCORCH_AFTER])
	if team_n < 2 or out_in >= Hazard.SCORCH_AFTER:
		print("bad: the fire watch was too slow")
		bad += 1
	print("HAZARD fire, with a watch: placed %s, answers %s, the roof '%s', wood spent %.0f; a roof %.0f tiles off is %s" % [watch != null, answers == watch, roof.woe, wood - float(g.res["kayu"]),
		Vector2(far.center().x - watch.center().x, far.center().z - watch.center().z).length() if far != null and watch != null else -1.0, "covered" if far != null and hz.watch_for(far) != null else "not covered"])
	if watch == null or answers != watch or roof.woe != "" or wood != float(g.res["kayu"]) or (far != null and hz.watch_for(far) != null) or hz.saved != 1:
		print("bad: the fire watch did not save the roof")
		bad += 1
	watch.workers = 0
	if hz.watch_for(roof) != null:
		print("bad: an empty fire watch answers")
		bad += 1
	# 5. pulling down a burning house ends its fire; a scorched roof and the next storm survive a save
	hz.strike(roof)
	var keep := g.blds.size()
	g.demolish(roof)
	if not hz.fires.is_empty() or g.blds.size() != keep - 1:
		print("bad: a fire outlived its house")
		bad += 1
	var other: Game.Bld = null
	for b in g.blds:
		if b.id == "rumah" and hz.can_burn(b):
			other = b
			break
	other.woe = "scorch"
	hz.next_in = 3
	var d := hz.to_save()
	other.woe = ""
	hz.next_in = -1
	hz.load_from(JSON.parse_string(JSON.stringify(d)))
	print("HAZARD save: the roof '%s', next storm in %d days" % [other.woe, hz.next_in])
	if other.woe != "scorch" or hz.next_in != 3:
		print("bad: the save lost it")
		bad += 1
	other.woe = ""
	# 6. the calendar: none when switched off, none in the first days, then one every few days, in the morning
	var was_day := g.day
	Prefs.hazards = false
	hz.next_in = -1
	var none := 0
	for k in 20:
		g.day += 1
		hz.new_day()
		if hz.storm_at >= 0.0:
			none += 1
	Prefs.hazards = true
	hz.next_in = -1
	g.day = 1
	var days: Array = []
	for k in 40:
		hz.new_day()
		if hz.storm_at >= 0.0:
			days.append(g.day)
			if hz.storm_at < 0.1 or hz.storm_at > 0.3:
				bad += 1
		g.day += 1
	g.day = was_day
	hz.storm_at = -1.0
	print("HAZARD calendar: %d storms when switched off; in 40 days from a new kampung on days %s" % [none, days])
	var ok := none == 0 and days.size() >= 4 and days.size() <= 10 and int(days[0]) >= Hazard.FIRST_DAY
	for k in range(1, days.size()):
		ok = ok and int(days[k]) - int(days[k - 1]) >= Hazard.GAP[0]
	if not ok:
		print("bad: the calendar of storms")
		bad += 1
	# 7. who puts a fire out: the neighbours' pails hardly count, the fire watch does, and its captain makes it faster
	var fest: Festival = g.fest
	var live := func(secs: float) -> void:
		for k in int(ceil(secs / 0.2)):
			hz.tick(0.2)
			fest._process(0.2)
	var burn := func(b: Game.Bld) -> Array:   # [seconds it burnt, how it ended, most neighbours at it, most of the team at it]
		hz.strike(b)
		var secs := 0.0
		var most := 0
		var most_team := 0
		while not hz.fires.is_empty() and secs < 90.0:
			hz.tick(0.2)
			fest._process(0.2)
			secs += 0.2
			var act := hz.fires[0].act as Rescue.FireAct if not hz.fires.is_empty() else null
			if act != null:
				var n := 0
				var tn := 0
				for p in act.parts:
					if p.mode == Festival.AT:
						if act.team.has(p):
							tn += 1
						else:
							n += 1
				most = maxi(most, n)
				most_team = maxi(most_team, tn)
		var how := b.woe
		b.woe = ""
		for k in 10:
			fest._process(0.2)
		return [secs, how, most, most_team]
	g.res["kayu"] = 0.0
	g.heroes.erase("jaga")
	g.agents.sync()
	watch.workers = 0
	var alone: Array = burn.call(other)
	g.heroes["jaga"] = 1
	g.agents.sync()
	var cap: Array = burn.call(other)
	g.heroes.erase("jaga")
	g.agents.sync()
	g.demolish(watch)
	watch = Demo.put_near(g, "bomba", Vector2i(other.i, other.j))
	g.heroes.erase("jaga")
	g.agents.sync()
	var team: Array = burn.call(other)
	g.heroes["jaga"] = 10
	g.agents.sync()
	var led: Array = burn.call(other)
	var held := 0
	for u in g.agents.folk:
		if u.director != null:
			held += 1
	print("HAZARD rescue at a fire: neighbours alone %.0f s '%s' (%d with pails); the captain alone %.0f s '%s'; the fire watch %.0f s '%s' (%d of its men); with the captain at level 10 %.0f s '%s'; %d people still held" % [
		alone[0], alone[1], alone[2], cap[0], cap[1], team[0], team[1], team[3], led[0], led[1], held])
	if alone[1] != "scorch" or int(alone[2]) < 3 or float(alone[0]) < Hazard.BURN / (1.0 + 6 * Rescue.HAND) - 0.5 or team[1] != "" or float(team[0]) > float(alone[0]) * 0.6 or int(team[3]) < 2 \
			or float(led[0]) > float(team[0]) - 1.0 or float(cap[0]) > float(alone[0]) - 1.0 or held > 0 or Rescue.HAND * 6 > Rescue.TEAM * 0.2:
		print("bad: the rescue at a fire is not as it should be")
		bad += 1
	g.heroes["jaga"] = 1
	g.agents.sync()
	# 8. in a flood the sampans fetch the stranded to dry ground, and the fire watch banks a workshop's door
	var first := Demo.low_houses(g, 3)
	if shop != null and g.blds.has(shop):
		g.demolish(watch)
		watch = Demo.put_near(g, "bomba", Vector2i(shop.i, shop.j))
		shop.workers = maxi(shop.workers, 1)
	hz.begin(0, 1.0)
	live.call(Hazard.RISE_AFTER + Hazard.RISE * Hazard.EVAC_AT + 3.0)
	var ev := hz.evac
	var n_boats := ev.boats.size() if ev != null else 0
	var n_houses := ev.houses.size() if ev != null else 0
	var site_id := ev.site.id if ev != null else "-"
	var on_land := 0
	var secs := 0.0
	var banked_at := -1.0
	while ev != null and secs < 150.0:
		live.call(1.0)
		secs += 1.0
		for bt in ev.boats:   # a boat never leaves the water
			var t := Vector2i(floori(bt.pos.x), floori(bt.pos.y))
			if not ev._wet_tile(t):
				on_land += 1
		if banked_at < 0.0 and shop != null and hz.banked.has(shop) and shop.woe == "":
			banked_at = secs
		var left := 0
		for h in ev.houses:
			if not h.done:
				left += 1
		if left == 0 and ev.banks.is_empty():
			break
	var level_then := hz.level
	var fetched := hz.fetched
	var at_site := 0
	if ev != null:
		for p in ev.parts:
			if p.mode == Festival.AT and p.u.pos.distance_to(Vector2(ev.site.center().x, ev.site.center().z)) < 6.0:
				at_site += 1
	print("HAZARD rescue in a flood: %d doors in the water, %d boats, to the %s; after %.0f s (water at %.2f) %d fetched by boat, %d people at the %s; boat on dry land %d times; the %s banked after %.0f s, now '%s'" % [
		n_houses, n_boats, site_id, secs, level_then, fetched, at_site, site_id, on_land, shop.id if shop != null else "-", banked_at, shop.woe if shop != null else ""])
	if ev == null or n_boats < 1 or n_houses < 1 or fetched < 1 or at_site < 2 or on_land > 0 or level_then <= 0.0 or first == null or (watch != null and shop != null and hz.watch_for(shop) != null and banked_at < 0.0):
		print("bad: the rescue in a flood is not as it should be")
		bad += 1
	live.call(hz.storm + Hazard.FALL + 12.0)
	held = 0
	for u in g.agents.folk:
		if u.director != null:
			held += 1
	print("HAZARD after the flood: evacuation %s, %d people still held, %d doors banked, the workshop '%s'" % ["over" if hz.evac == null and fest.act("evac") == null else "still on", held, hz.banked.size(), shop.woe if shop != null else ""])
	if hz.evac != null or fest.act("evac") != null or held > 0 or not hz.banked.is_empty() or (shop != null and shop.woe != ""):
		print("bad: the evacuation did not end")
		bad += 1
	if not D.HEROES.has("jaga") or not Chars.COSTUMES.has("jaga") or not Chars.COSTUMES.has("bomba"):
		print("bad: the captain or his men are missing")
		bad += 1
	for an: String in ["pail_throw", "pail_pass", "pail_run", "beat_fire", "bail", "wave_help", "wade", "wade_load", "squirt", "hook_pull", "drum_alarm", "command", "sandbag", "pole_boat", "help_aboard"]:
		if not Anim.ANIMS.has(an):
			print("bad: no animation ", an)
			bad += 1
	for key: String in ["h_jaga", "ht_jaga", "hb_jaga", "hu_jaga", "flood_gone_boats", "flood_banked", "evac_start", "evac_start_yard"]:
		if not L.T.has(key) or (L.T[key] as Array).size() != 3:
			print("bad: no words for ", key)
			bad += 1
	for key: String in ["b_bomba", "d_bomba", "s_bomba", "storm_comes", "flood_rise", "flood_fields", "flood_gone", "fire_at", "fire_at_alone", "fire_saved", "fire_scorched", "tip_bomba",
			"st_flood", "st_fire", "st_scorch", "st_mend", "w_flood", "w_fire", "w_scorch", "w_mend", "tip_silt", "low_ground", "tip_low_ground", "hazards", "tip_bomba_range"]:
		if not L.T.has(key) or (L.T[key] as Array).size() != 3:
			print("bad: no words for ", key)
			bad += 1
	g.spot.disconnect(hear)
	print("HAZARD all well" if bad == 0 else "HAZARD %d wrong" % bad)
