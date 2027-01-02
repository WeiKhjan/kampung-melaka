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
					var p = g.agents._world(b, x, z)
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
	var a = g.agents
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

## Sets somebody down beside the tree nearest to them that the player's villager could fell (Felling); its tile, or (-1, -1).
static func _by_jungle(m: Node, u: Agents.Unit, skip: Array = [], quiet := false) -> Vector2i:
	var g: Game = m.game
	var w: Walk = m.walk
	var best := Vector2i(-1, -1)
	var at := Vector2.ZERO
	var bd := 1e9
	var was := w.who
	w.who = u
	var from := u.pos
	for j in Terrain.N:
		for i in Terrain.N:
			var t := Vector2i(i, j)
			var d := Vector2(i + 0.5, j + 0.5).distance_to(from)
			if d >= bd or skip.has(t) or g.occ.has(t) or g.felling._tree(t).is_empty() or g.tree_stand(t, 0).x < 0:
				continue
			if quiet:   # a long way from every Lumber Camp: they fell many nearer trees before a woodcutter comes by here
				var busy := g.marked.has(t) or g.tree_hp.has(t)
				for b in g.blds:
					busy = busy or (D.B[b.id].get("fell", false) and Vector2(b.i + 1.0, b.j + 1.0).distance_to(Vector2(i + 0.5, j + 0.5)) < 26.0)
				if busy:
					continue
			u.pos = g.terrain.trunk(i, j)[0]
			var spot = g.felling._stand(w, t)
			if spot == Vector2.INF:
				continue
			var c: Vector2 = g.terrain.trunk(i, j)[0]
			var p = spot + (spot - c).normalized() * 0.25
			if w.stand(p, 0.0) < -0.5:
				p = spot
			bd = d
			best = t
			at = p
	w.who = was
	u.pos = at if best.x >= 0 else from
	u.lift = 0.0
	return best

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
	var t0 := Luck.ms()
	m.rig.zoom = 6.0
	while u == null and Luck.ms() - t0 < int(m.arg("find", "90")) * 1000:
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
					elif at == "jungle":   # beside a tree that may be felled by hand
						_by_jungle(m, u)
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
	var a = g.agents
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
	var a = g.agents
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
		var st = g.story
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
		var t0 := Luck.ms()
		while Luck.ms() - t0 < (6000 if m.arg("only") == "" else 40000):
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
	var a = g.agents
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
	a.spawn_raid(3, "lanun")
	var waited := 0.0
	while a.foes.is_empty() and waited < 200.0:
		await m.get_tree().process_frame
		waited += m.get_process_delta_time()
	var here = a.foes.size()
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
## --check=threads --days=N (with --speed=): lets the kampung live for N days and lists what stories and shows came
## of it by themselves, day by day.
static func watch_threads(m: Node, days: int) -> void:
	var g: Game = m.game
	var th: Threads = g.fest.threads
	var until := g.day + days
	var seen_day := g.day
	var night: Array = [0, 0, 0.0, -1]   # begun, most at once, hour the last was on, people out late
	var started := {}
	var at = g.story.log.size()
	var n := {}
	while g.day < until:
		await m.get_tree().process_frame
		var on := 0   # the small things of the night that are on now
		for act: Festival.Act in g.fest.acts:
			if act.key == Nights.KEY:
				on += 1
				night[2] = g.sky.t
				if not started.has(act):
					started[act] = true
					night[0] += 1
		night[1] = maxi(night[1], on)
		if g.sky.t > 0.86 and g.sky.t < 0.88 and night.size() < 5:
			var late: Array = []
			for u in g.agents.folk:
				if u.node.visible and u.state != "sleep" and (u.work == null or not g.on_shift(u.work)):
					late.append("%s %s%s" % [g.agents.name_of(u), u.state, " (in a scene)" if u.director != null else ""])
			night.append(late)
		if g.sky.t > 0.76 and g.sky.t < 0.78 and night[3] < 0:
			night[3] = 0
			for u in g.agents.folk:
				if u.node.visible and u.state != "sleep" and (u.work == null or not g.on_shift(u.work)):
					night[3] += 1
		if g.day != seen_day:
			print("  night of day %d: %s planned, %d begun, %d at once at most, the last ended at %.3f, %d still out of doors at 0.77, at 0.87: %s" % [seen_day, str(g.fest.nights.tonight), night[0], night[1], night[2], night[3], str(night[4]) if night.size() > 4 else "?"])
			night = [0, 0, 0.0, -1]
			started.clear()
			seen_day = g.day
			await m.get_tree().create_timer(3.0).timeout
			print("  day %d: feast %s, event %s, story %s, show %s, padi %d of %d, teller %s, plans %s" % [g.day, str(g.fest.today.get("id", "-")), str(g.fest.events.now.get("kind", "-")), th.now, th.show, int(g.res.get("padi", 0)), int(g.cap), str(th.facts.get("teller", "-")), str(g.fest._plan.map(func(p: Array) -> String: return "%.2f-%.2f" % [p[0], p[1]]))])
		while at < g.story.log.size():
			var e: Array = g.story.log[at]
			at += 1
			var k := str(e[1])
			if k.begins_with("th_") or k.begins_with("wedding") or k == "fest" or k == "funeral":
				n[k] = int(n.get(k, 0)) + 1
				if k.begins_with("th_") or k == "wedding_th":
					print("  day %d  %s  (%s)" % [int(e[0]), k, g.story.text(e)])
	print("THREADS in %d days: %s; tales kept: %d" % [days, str(n), th.seen.size()])

## --check=threads (with --demo=city): the stories that follow from what has happened, and the evenings of the arts.
## Every one has its words in three languages, can be staged, is written into the chronicle and kept as a tale;
## each comes for its reason and not otherwise; the two by the river are the two who marry; all of it survives a save.
static func check_threads(m: Node) -> void:
	var g: Game = m.game
	var f: Festival = g.fest
	var th: Threads = f.threads
	var bad: Array = []
	var ok := func(what: String, yes: bool) -> void:
		print("  %s %s" % ["ok " if yes else "BAD", what])
		if not yes:
			bad.append(what)
	var all: Array = Threads.STORIES + Threads.SHOWS
	var was := L.lang
	for id: String in all:
		var good: bool = Threads.TALES.has(id) and L.T.has("log_th_" + id) and L.T.has("th_" + id + "_t") and Talk.LINES.has("th_" + id)
		for k in 3:
			L.lang = k
			good = good and Threads.title(id) != "" and Threads.body(id).length() > 40 and L.t("th_" + id + "_t") != ""
		ok.call("words for " + id, good)
	L.lang = was
	# every one can be put on
	g.ship = {"kind": "junk", "from": "ming", "t": 20.0, "docked": true, "deals": []}
	g.story.told = "istana"
	g.sky.t = 0.55
	for id: String in all:
		th.forced = id
		if id == "pikat":
			th.facts.erase("court")
			th._court()
		var lines = g.story.log.size()
		var a: Festival.Act = th._begin(id)
		var marks := (a as FestActs.Scene).marks.size() if a is FestActs.Scene else 0
		if a != null:
			f.snap_for = 3
			f.run(a, "t_" + id)
			for k in 4:
				await m.get_tree().process_frame
		var here := a.parts.size() if a != null else 0
		var line = g.story.text(g.story.log[-1]) if g.story.log.size() > lines else ""
		ok.call("%s: %d of %d parts filled; \"%s\"" % [id, here, marks, line], a != null and marks >= 3 and here * 2 >= marks and line != "" and not line.contains("…") and not line.begins_with("th_") and th.seen.has(id))
		if a != null:
			f._close(a)
	ok.call("ten tales kept, of ten", th.seen.size() == all.size())
	# and survive a save
	var copy := Threads.new()
	copy.g = g
	copy.f = f
	th.facts["fire"] = [g.day, "3,4"]
	copy.load_from(JSON.parse_string(JSON.stringify(th.save())))
	ok.call("saved and read back", copy.seen.size() == th.seen.size() and typeof(copy.seen["wayang"][0]) == TYPE_INT and copy.facts.get("fire", []) == [g.day, "3,4"] and copy.last == th.last)
	copy.load_from({"seen": 5, "last": ["x"], "facts": {"court": "soon", "fire": [3], "rain": "wet", "won": 4.0}})
	ok.call("a damaged save does no harm", copy.seen.is_empty() and copy.last.is_empty() and not copy.facts.has("court") and not copy.facts.has("fire") and copy.facts.get("won") == 4)
	# each for its reason, and not otherwise
	var fresh := func(day: int) -> void:
		th.clear()
		th.forced = ""
		f.today = {}
		f.tomorrow = {}
		f.events.now = {}
		f.events.next = {"wedding": day + 30, "birth": day + 30, "funeral": day + 30}
		f._plan.clear()
		g.day = day
		g.story.told = ""
		g.res["padi"] = 0.0
	var fruit_day := -1
	var plain_day := -1
	for d in range(8, 70):
		if g.story.fruit(d) and fruit_day < 0:
			fruit_day = d
		if not g.story.fruit(d) and g.story.season(d) == "calm" and plain_day < 0:
			plain_day = d
	var had: bool = g.find("gelanggang") != null
	fresh.call(plain_day)
	th.new_day()
	ok.call("an ordinary day: no story%s" % ("" if had else " and no show"), th.now == "" and (had or th.show == ""))
	fresh.call(fruit_day)
	th.facts["rain"] = fruit_day - 1
	th.new_day()
	ok.call("rain in the night of durian season: the gathering at dawn", th.now == "durian" and f._plan.size() >= 1)
	fresh.call(fruit_day)
	th.new_day()
	ok.call("durian season without rain: none", th.now == "")
	fresh.call(plain_day)
	var hs := f.homes(Festival.ALL)
	th.facts["fire"] = [plain_day - 1, Events.key(hs[0])]
	th.new_day()
	ok.call("a fire yesterday: the meal of thanks", th.now == "syukur")
	fresh.call(plain_day)
	g.story.told = "istana"
	th.new_day()
	ok.call("a tale at dawn: the children's play", th.now == "lakon")
	f.events.now = {"kind": "funeral", "day": plain_day}
	f._plan.clear()
	th.new_day()
	ok.call("a funeral today: nothing", th.now == "" and th.show == "" and f._plan.is_empty())
	fresh.call(plain_day)
	g.story.told = "istana"
	th.facts["won"] = plain_day - 1
	f.today = Festival.entry("raya")
	th.new_day()
	ok.call("a great feast today: nothing", th.now == "" and th.show == "" and f._plan.is_empty())
	fresh.call(plain_day)
	g.story.told = "istana"
	th.facts["won"] = plain_day - 1
	f.today = Festival.entry("duanwu")
	f._plan.append([0.3, 0.63, Callable(), "main", null, false])   # (as a wedding would take the afternoon and the evening)
	th.new_day()
	ok.call("a small feast, the afternoon and evening taken: nothing either", th.now == "" and th.show == "" and f._plan.size() == 1)
	fresh.call(plain_day)
	g.story.told = "istana"
	th.facts["won"] = plain_day - 1
	f.today = Festival.entry("duanwu")
	f._plan.append([0.08, 0.3, Callable(), "main", null, false])
	th.new_day()
	ok.call("a small feast in the morning only: the play in the afternoon, silat at night", th.now == "lakon" and th.show == "silat")
	fresh.call(plain_day)
	th.facts["teller"] = plain_day - 1
	th.facts["show"] = plain_day - 1
	th.new_day()
	var waits: bool = th.show == "" and th.facts.has("teller")
	g.day = plain_day + 1
	f._plan.clear()
	th.new_day()
	ok.call("a teller waits for a free evening, then tells", waits and th.show == "lipur")
	fresh.call(plain_day)
	th.facts["teller"] = plain_day - 6
	th.new_day()
	ok.call("but not for ever: he sails on", th.show != "lipur" and not th.facts.has("teller"))
	fresh.call(plain_day)
	th.facts["won"] = plain_day - 1
	th.new_day()
	ok.call("pirates driven off yesterday: silat tonight", th.show == "silat")
	fresh.call(plain_day)
	th.facts["won"] = plain_day - 1
	th.facts["show"] = plain_day - 1
	th.new_day()
	ok.call("but not the evening after another show", th.show == "")
	fresh.call(plain_day)
	g.res["padi"] = float(g.cap)
	th.facts["teller"] = plain_day
	th.last["wayang"] = plain_day - 3
	th.last["silat"] = plain_day - 2
	th.new_day()
	ok.call("a teller ashore, shadow play and silat just been: the teller", th.show == "lipur")
	# the two by the river are the two who marry
	fresh.call(plain_day)
	f.events.next["wedding"] = plain_day + 1
	th.new_day()
	var c: Array = th.facts.get("court", [])
	ok.call("a wedding tomorrow: two are promised, the evening is theirs", c.size() == 4 and th.now == "pikat")
	if c.size() == 4:
		c[3] = 1
		g.day = plain_day + 1
		f.events.forced = ""
		f.events._choose()
		var e: Array = g.story.log[-1]
		var man := th._unit(int(c[1]))
		var woman := th._unit(int(c[2]))
		ok.call("next day they are married: \"%s\"" % g.story.text(e), str(e[1]) == "wedding_th" and man != null and woman != null and man.wed == woman.pid and woman.wed == man.pid and str(f.events.now.get("comm", "")) == man.comm and not th.facts.has("court"))
	# two who gave each other a promise in their own lives (Hayat) marry first; the two by the river are the next
	fresh.call(plain_day + 2)
	th.last.erase("pikat")
	f.events.next["wedding"] = plain_day + 3
	th.new_day()
	var c2: Array = th.facts.get("court", [])
	var vow_m: Agents.Unit = null
	var vow_w: Agents.Unit = null
	for u in g.agents.folk:
		if th._free(u) and c2.size() == 4 and u.pid != int(c2[1]) and u.pid != int(c2[2]) and int(g.comm.get(u.comm, 0)) >= 4:
			if not u.fem and vow_m == null and (vow_w == null or vow_w.comm == u.comm):
				vow_m = u
			elif u.fem and vow_w == null and (vow_m == null or vow_m.comm == u.comm):
				vow_w = u
	if c2.size() == 4 and vow_m != null and vow_w != null:
		c2[3] = 1
		g.hayat.life(vow_m)["vow"] = vow_w.pid
		g.hayat.life(vow_w)["vow"] = vow_m.pid
		g.day = plain_day + 3
		f.events.forced = ""
		f.events._choose()
		ok.call("a promise given in a life goes first", vow_m.wed == vow_w.pid and str(g.story.log[-1][1]) == "wedding" and th.betrothed().size() == 3)
		f.events.next["wedding"] = g.day
		f.events._choose()
		var m2 := th._unit(int(c2[1]))
		var w2 := th._unit(int(c2[2]))
		ok.call("and the two by the river are the next", m2 != null and w2 != null and m2.wed == w2.pid and str(g.story.log[-1][1]) == "wedding_th" and not th.facts.has("court"))
	else:
		ok.call("(nobody left to give a promise: not tried)", true)
	# ---- after dinner (nights.gd) ----
	var ni: Nights = f.nights
	ok.call("the night's note in three languages", L.T.has("malam_note") and (L.T["malam_note"] as Array).size() == 3)
	var planned := func() -> Array:   # [how many, are their hours as they should be]
		var n := 0
		var good := true
		for p: Array in f._plan:
			if str(p[3]) == Nights.KEY:
				n += 1
				good = good and float(p[0]) >= Nights.FIRST and float(p[0]) <= Nights.LAST + 0.001 and float(p[1]) <= Nights.END + 0.001 and float(p[1]) - float(p[0]) > 0.05
		return [n, good]
	fresh.call(plain_day)
	ni.clear()
	ni.forced = ""
	ni.new_day()
	var pl: Array = planned.call()
	ok.call("an ordinary night: %d small things planned %s" % [pl[0], str(ni.tonight)], int(pl[0]) >= 2 and int(pl[0]) <= Nights.MOST + 1 and pl[1])
	ok.call("and the evening is still free for a show", th.open_hours(Threads.HOURS["wayang"]))
	var first: Array = ni.tonight.duplicate()
	for kind: String in first:
		ni._last[kind] = plain_day
	fresh.call(plain_day + 1)
	ni.new_day()
	var again := 0
	for kind: String in ni.tonight:
		again += int(first.has(kind))
	ok.call("the next night mostly others %s" % str(ni.tonight), again * 2 <= ni.tonight.size() + 1)
	fresh.call(plain_day)
	f.events.now = {"kind": "funeral", "day": plain_day}
	ni.new_day()
	ok.call("the night of a funeral: none", int((planned.call() as Array)[0]) == 0)
	fresh.call(plain_day)
	f.today = Festival.entry("raya")
	ni.new_day()
	ok.call("the night of a great feast: none", int((planned.call() as Array)[0]) == 0)
	fresh.call(plain_day)
	var wet: bool = g.sky.raining
	g.sky.raining = false
	g.sky.t = 0.57
	var one: Festival.Act = null
	for kind: String in Nights.KINDS:
		ni.forced = kind
		th._shores.clear()
		f._venue.clear()
		var a: Festival.Act = ni._begin(kind)
		if a != null:
			f.snap_for = 3
			f.run(a, Nights.KEY)
			for k in 4:
				await m.get_tree().process_frame
		ok.call("%s: %d of them there" % [kind, a.parts.size() if a != null else 0], a != null and a.parts.size() >= 2)
		if a != null and kind != "unggun":
			f._close(a)
		elif a != null:
			one = a
	ni.forced = ""
	g.sky.raining = true
	ni._t = 2.0
	ni.tick(0.1)
	ok.call("rain sends them home", one != null and not f.acts.has(one))
	g.sky.raining = wet
	print("THREADS all well" if bad.is_empty() else "THREADS BAD: %s" % str(bad))

static func check_staff(m: Node) -> void:
	var g: Game = m.game
	var a = g.agents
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
	var a = g.agents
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
				var k = a._free_spot(pub)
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
	var want = g.works.jobs.size()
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
	var a = g.agents
	var mo: Moments = m.moments
	var ui: UI = m.ui
	var bad := 0
	var real := func(secs: float) -> void:
		var till := Luck.ms() + int(secs * 1000.0)
		while Luck.ms() < till:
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
	var astray := [0]   # (a lambda counts in a copy of a plain number)
	var trip := func(how: String, want: bool, send: Callable) -> void:
		m.rig.focus(home, 15.0)
		m.rig.target = home
		await real.call(0.3)
		send.call()
		await real.call(4.5)
		var there: bool = m.rig.target.distance_to(far) < 1.0
		print("MOMENTS camera, %s: %s (want %s), zoom %.1f" % [how, "went" if there else "stayed", "went" if want else "stayed", m.rig.zoom])
		if there != want:
			astray[0] += 1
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
	bad += int(astray[0])
	g.fest.acts.erase(act)
	g.spot.emit("check 2", 2, func() -> Vector3: return far)
	var note: Control = null
	for k in 100:   # one at a time: its turn comes when those before it have gone
		await real.call(0.2)
		if ui.notes.cur != null and ui.notes.cur.text == "check 2":
			note = ui.notes.pill
			break
	print("MOMENTS note: there %s, can be tapped %s" % [note != null, note != null and note.has_meta("tap")])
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
	# 6. sitting back: the director puts a picture up with its line of words, and lets go again (the whole of it: --check=sitback)
	ui.sit_back()
	await real.call(3.0)
	var up: Shots.Shot = mo.show.now
	print("MOMENTS sitting back: a picture of kind '%s', mode '%s', caption '%s'" % [up.kind if up != null else "", m.walk.mode, ui.tour_cap.text])
	if not mo.touring or up == null or m.walk.mode != "" or ui.tour_cap.text == "":
		bad += 1
	ui.set_hidden(false)
	await real.call(0.3)
	print("MOMENTS and back: touring %s, mode '%s'" % [mo.touring, m.walk.mode])
	if mo.touring or m.walk.mode != "":
		bad += 1
	print("MOMENTS %s" % ("all well" if bad == 0 else "%d wrong" % bad))



## `--check=hazard`: the long rain puts only the low ground under and takes nothing; a roof struck by lightning is
## put out, scorched without a fire watch and unharmed with one; all of it survives a save and can be switched off.
## --check=board (with --cloud=<server>, and a window: the picture needs a drawn frame): the score adds up, the
## township is posted with its picture, shows on the board, can be renewed under the same number, and the
## picture comes back as it was sent.
static func check_board(m: Node) -> void:
	var g: Game = m.game
	var ui: UI = m.ui
	var c: Cloud = m.cloud
	var bad := 0
	var parts := g.score_parts()
	var total := Game.score_of(parts)
	print("BOARD score %d: %s" % [total, parts])
	if parts.size() != Game.SCORE_ROWS.size() or total <= 0:
		bad += 1
	for k: String in Game.SCORE_ROWS:
		if not parts.has(k) or L.t("sc_" + k) == "sc_" + k:
			print("bad: row " + k)
			bad += 1
	if not c.available():
		print("BOARD no server given (--cloud=...): only the score was checked")
		print("BOARD all well" if bad == 0 else "BOARD %d wrong" % bad)
		return
	c.board_key = ""
	c.board_id = 0
	RenderingServer.render_loop_enabled = true    # (checks run without drawing; the picture needs a drawn frame)
	var jpg: PackedByteArray = await ui.board_picture()
	RenderingServer.render_loop_enabled = false
	var img := Image.new()
	var read := img.load_jpg_from_buffer(jpg) if not jpg.is_empty() else ERR_FILE_CANT_READ
	print("BOARD picture: %d bytes, %d x %d, panels back: %s" % [jpg.size(), img.get_width() if read == OK else 0, img.get_height() if read == OK else 0, ui.root.visible])
	if read != OK or img.get_width() != 480 or img.get_height() != 270 or jpg.size() > 110 * 1024 or not ui.root.visible:
		bad += 1
	var name_: String = ui.book.title()
	c.board_post(name_, parts, jpg)
	var r: Array = await c.board_posted
	print("BOARD posted '%s': %s %s %s" % [name_, r[0], r[1], r[2]])
	if not r[0] or int(r[1].get("score", -1)) != total or c.board_id <= 0 or c.board_key.length() != 16:
		bad += 1
	var id := c.board_id
	g.res["emas"] = float(g.res.get("emas", 0.0)) + 4000.0   # richer: post again
	var more := g.score_parts()
	c.board_post(name_, more, PackedByteArray())
	r = await c.board_posted
	print("BOARD posted again: %s, the same number: %s, score %d -> %d" % [r[0], c.board_id == id, total, int(r[1].get("score", 0))])
	if not r[0] or c.board_id != id or int(r[1].get("score", 0)) != Game.score_of(more) or Game.score_of(more) <= total:
		bad += 1
	c.board_top(50)
	var l: Array = await c.board_listed
	var mine := {}
	for e: Dictionary in l[1]:
		if int(e.get("id", 0)) == id:
			mine = e
	print("BOARD list: %s, %d townships, mine: %s" % [l[0], int(l[2]), mine])
	if not l[0] or mine.is_empty() or str(mine.get("name", "")) != name_ or not mine.get("shot", false) or int(mine.get("score", 0)) != Game.score_of(more):
		bad += 1
	c.board_shot(id)
	var p: Array = await c.board_pic
	var tex: Texture2D = p[1]
	print("BOARD picture back: %s" % [str(tex.get_size()) if tex != null else "none"])
	if tex == null or tex.get_size() != Vector2(480, 270):
		bad += 1
	ui.open_board()
	await m.get_tree().create_timer(0.25).timeout
	print("BOARD sheet: %s, rows %d" % [ui.sheet_kind, ui.board_top.size()])
	if ui.sheet_kind != "board" or ui.board_top.is_empty():
		bad += 1
	if m.arg("shot") != "":
		RenderingServer.render_loop_enabled = true
		await RenderingServer.frame_post_draw
		m.get_viewport().get_texture().get_image().save_png(m.arg("shot").replace(".png", "_board.png"))
		if not mine.is_empty():
			ui.open_board_entry(mine, 1)
			await m.get_tree().create_timer(0.25).timeout
			await RenderingServer.frame_post_draw
			m.get_viewport().get_texture().get_image().save_png(m.arg("shot").replace(".png", "_entry.png"))
	print("BOARD all well" if bad == 0 else "BOARD %d wrong" % bad)

## --check=spirit: a roof takes fire and the whole kampung turns out: an alarm, a line of pails from the water, a
## crowd of helpers; the fire goes out no faster for it; a cheer and the household's thanks when it is out, the
## kampung is the happier for it, and everybody goes back to their day.
static func check_spirit(m: Node) -> void:
	var g: Game = m.game
	var hz: Hazard = g.haz
	var bad := 0
	g.peace = true
	g.sky.t = 0.2
	g.sky.speed = 0.0
	var roof: Game.Bld = null
	for b in g.blds:
		if b.id == "rumah" and hz.can_burn(b) and (roof == null or b.center().distance_to(g.find("istana").center()) < roof.center().distance_to(g.find("istana").center())):
			roof = b
	var dramas := [0]
	g.drama.connect(func(_w: Callable, _s: float) -> void: dramas[0] += 1)
	var day0 := g.spirit_day
	hz.strike(roof)
	var f: Hazard.Fire = hz.fires[0]
	var act := f.act as Rescue.FireAct
	var marks := act.marks.size()
	var line := 0
	var drum := 0
	for k: Dictionary in act.marks:
		if k.get("all", false) and k["anim"] == "pail_pass":
			line += 1
		if k["anim"] == "drum_alarm":
			drum += 1
	var w := 0.0
	var most := 0
	var there := 0
	var rate_hands := 0
	Engine.time_scale = 5.0
	var astray := 0   # somebody who thinks they are at their place and is not
	while w < 120.0 and hz.fires.has(f):
		w += await _frame(m)
		most = maxi(most, act.turnout())
		var at := 0
		for p in act.parts:
			if p.mode == Festival.AT and not act.team.has(p):
				at += 1
			if p.mode == Festival.AT and not act.team.has(p) and p.u.pos.distance_to(p.goal) > 0.4 and p != act.runner:
				astray = maxi(astray, 1)
		there = maxi(there, at)
	var burnt := f.age
	var cheering := 0
	var thanks := 0
	for p in act.parts:
		if p.anim in ["cheer", "clap", "wipe_brow"]:
			cheering += 1
		if p.anim == "bow_low":
			thanks += 1
	var held = g.fest.acts.has(act)
	var w2 := 0.0
	while w2 < Rescue.RELIEF + 3.0 and g.fest.acts.has(act):
		w2 += await _frame(m)
	await _frame(m)
	Engine.time_scale = 1.0
	g.recompute()
	print("SPIRIT pop %d: %d marks at the fire (%d in the line of pails, %d at the alarm); %d of the kampung came, %d were at their places at once; the camera was called %d times" % [g.pop, marks, line, drum, most, there, dramas[0]])
	print("SPIRIT the fire burnt %.0f s (fire watch: %s); then %d cheered and %d gave thanks, the scene held %s for %.1f s and is closed %s; glad until day %d (today %d, was %d); happiness %d" % [burnt, f.watch != null, cheering, thanks, held, w2, not g.fest.acts.has(act), g.spirit_day, g.day, day0, int(g.happy)])
	if astray > 0:
		print("bad: somebody stands away from their place")
		bad += 1
	if most < 12 or line < 3 or drum != 1 or there < 8 or dramas[0] < 2 or cheering < 8 or not held or w2 < Rescue.RELIEF - 1.0 or g.fest.acts.has(act) or g.spirit_day != g.day + 1 or roof.woe == "fire":
		bad += 1
	print("SPIRIT all well" if bad == 0 else "SPIRIT %d wrong" % bad)

## --check=guns: a landing party from a ship (--who=portugis|belanda|inggeris): the ship fires its gun, two in three of
## the soldiers shoot from a few tiles off, the officer fights with his sabre; the raid ends as any other does.
static func check_guns(m: Node) -> void:
	var g: Game = m.game
	var a: Agents = g.agents
	var bad := 0
	var who: String = m.arg("who", "inggeris")
	g.sky.raining = false
	g.sky.next_rain = 9999.0
	g.sky.speed = 0.0
	g.tiger_cd = 99999.0
	g.raid_cd = 99999.0
	var s: Dictionary = Fight.seen
	for k: String in s:
		s[k] = 0.0 if k == "late" else 0
	a.spawn_raid(6, who)
	var w := 0.0
	var guns := 0
	var officers := 0
	var far := 0.0   # the furthest a musket was fired from
	var kinds := {}
	var counted := false
	var shot0 := 0
	var hp_lost := 0.0
	var hp_was := {}
	var landings := 1
	Engine.time_scale = 4.0
	while w < 800.0 and not a.raid.is_empty():
		w += await _frame(m)
		if a.raid.is_empty() and int(s["shots"]) < 3 and landings < 2:
			# the defenders were on them before the muskets spoke three times: a second landing, to see more of them
			landings += 1
			a.spawn_raid(6, who)
		if a.raid.get("spawned", false) and not counted:
			counted = true
			for u in a.foes:
				kinds[u.kind] = true
				if u.gun:
					guns += 1
				else:
					officers += 1
		for u in a.foes:
			if u.swing >= 0.0 and u.swing < 0.3 and u.swing_kind == "shoot" and u.swing_foe != null:   # (as the piece comes up: the one aimed at may be carried off before the shot)
				far = maxf(far, u.pos.distance_to(u.swing_foe.pos))
		for d in a._defenders():
			if hp_was.has(d) and d.hp < float(hp_was[d]):
				hp_lost += float(hp_was[d]) - d.hp
			hp_was[d] = d.hp
		if int(s["shots"]) > shot0:
			shot0 = int(s["shots"])
	Engine.time_scale = 1.0
	print("GUNS %s: %d with muskets, %d with the sabre, dressed as %s; the ship fired: %s" % [who, guns, officers, kinds.keys(), a.raid.is_empty() or a.raid.get("fired", false)])
	print("GUNS shots %d in %d landing(s) (from up to %.1f tiles), blows landed %d, missed %d, parried %d; the defenders lost %.0f hp; over after %.0f s: %s" % [s["shots"], landings, far, s["landed"], s["missed"], s["parried"], hp_lost, w, a.raid.is_empty()])
	if guns != 4 or officers != 2 or kinds.keys() != [who] or int(s["shots"]) < 3 or far < 1.2 or far > Fight.GUN_REACH + 0.5 or not a.raid.is_empty() or hp_lost <= 0.0:
		bad += 1
	print("GUNS all well" if bad == 0 else "GUNS %d wrong" % bad)

## --check=hunt: a kill stays where it fell; the hunter cuts it up and carries it home a load at a time, and the meat
## of the whole kill is D.KILL_MEAT times what one carried off whole used to give (the trips take that much longer).
static func check_hunt(m: Node) -> void:
	var g: Game = m.game
	var a: Agents = g.agents
	var bad := 0
	g.peace = true
	g.sky.raining = false
	g.sky.next_rain = 9999.0
	g.sky.t = 0.2
	g.sky.speed = 0.0
	var lodge := g.find("pemburu")
	if lodge == null:
		print("HUNT no hunters' lodge in this town")
		return
	var kills := {}   # the beast -> {kind, loads, meat, butchered secs, hunter}
	var load_of := {}   # hunter -> the load in hand, counted once
	var last := {}      # hunter -> the kill they last cut from
	var done := 0
	var w := 0.0
	var seen_anim := false
	var shrank := false
	Engine.time_scale = 5.0
	while w < 500.0 and done < 3:
		var dt: float = await _frame(m)
		w += dt
		for u: Agents.Unit in a.folk + a.heroes:
			if u.work == null or u.work.id != "pemburu":
				continue
			if u.state == "butcher" and u.foe != null and a.beasts.has(u.foe):
				last[u] = u.foe
				if not kills.has(u.foe):
					kills[u.foe] = {"kind": u.foe.kind, "loads": 0, "meat": 0.0, "secs": 0.0, "by": u, "left": false}
				kills[u.foe]["secs"] += dt
				if u.anim == "butcher":
					seen_anim = true
				if u.foe.cuts < D.cuts(u.foe.kind) and u.foe.node.scale.x < (1.15 if u.foe.kind == "rusa" else 1.0) - 0.05:
					shrank = true
			if u.state == "bring" and u.loot > 0.0 and not load_of.has(u):
				load_of[u] = u.loot
				var k: Agents.Unit = last.get(u, null)
				if k != null and kills.has(k):   # (two hunters may tie up the last two loads in the same moment)
					kills[k]["loads"] += 1
					kills[k]["meat"] += u.loot
					if not a.beasts.has(k) and not kills[k]["left"]:
						kills[k]["left"] = true
						done += 1
			elif u.state != "bring":
				load_of.erase(u)
	Engine.time_scale = 1.0
	var n := 0
	for k: Agents.Unit in kills:
		var e: Dictionary = kills[k]
		if not e["left"]:
			continue
		n += 1
		var whole: float = (14.0 if e["kind"] == "rusa" else 5.0) * D.KILL_MEAT * D.per_worker("pemburu", lodge.lvl) * (1.0 + g.hero_bonus("jaafar")) * g.bonus(lodge)
		print("HUNT a %s: %d loads (should be %d), %.1f meat in all (a whole kill is %.1f), %.1f s of cutting" % [e["kind"], e["loads"], D.cuts(e["kind"]), e["meat"], whole, e["secs"]])
		if e["loads"] != D.cuts(e["kind"]) or absf(e["meat"] - whole) > 0.05 or e["secs"] < D.BUTCHER_SECS * D.cuts(e["kind"]) - 0.5:
			bad += 1
	print("HUNT kills followed to the last load: %d in %.0f s; the cutting is played: %s; the carcass gets smaller: %s" % [n, w, seen_anim, shrank])
	if n < 2 or not seen_anim or not shrank:
		bad += 1
	print("HUNT all well" if bad == 0 else "HUNT %d wrong" % bad)

## --check=land: a new kampung stands in the jungle with a glade round its palace; land marked with the clear-land
## tool is felled before anything else and is meadow to build on from then on; marks and cleared land are saved.
## (run on a new game: --fresh --play=1)
static func check_land(m: Node) -> void:
	var g: Game = m.game
	var tr: Terrain = g.terrain
	var bad := 0
	g.peace = true
	g.sky.raining = false
	g.sky.next_rain = 9999.0
	g.sky.t = 0.2
	g.sky.speed = 0.0
	var ist := g.find("istana")
	var kinds := {}
	var glade := 0
	for j in Terrain.N:
		for i in Terrain.N:
			var k := tr.tile(i, j)
			kinds[k] = int(kinds.get(k, 0)) + 1
			if tr.buildable(i, j) and Vector2(i - ist.i - 2, j - ist.j - 2).length() < 13.0:
				glade += 1
	print("LAND %d tiles a side, jungle start %s: meadow %d (round the palace %d), sand %d, jungle %d, water %d, rock %d" % [Terrain.N, Terrain.wild_on, kinds.get(Terrain.GRASS, 0), glade, kinds.get(Terrain.SAND, 0), kinds.get(Terrain.JUNGLE, 0), kinds.get(Terrain.WATER, 0), kinds.get(Terrain.ROCK, 0)])
	if not Terrain.wild_on or glade < 170 or glade > 420 or int(kinds.get(Terrain.JUNGLE, 0)) < 1500:
		print("bad: not the jungle a new kampung should begin in")
		bad += 1
	# a camp at the edge of the glade, with its woodcutters
	g.pop = 8
	g.recompute()
	var at := Vector2i(-1, -1)
	var far := -1.0
	for j in range(ist.j - 12, ist.j + 14):
		for i in range(ist.i - 12, ist.i + 14):
			var d := Vector2(i - ist.i - 1, j - ist.j - 1).length()
			if i > ist.i + 4 and d > far and d < 11.0 and g.can_place("balak", i, j) == "":
				far = d
				at = Vector2i(i, j)
	var camp := g.place("balak", at.x, at.y, true)
	g._make_node(camp)
	g.recompute()
	for k in 2:
		g.assign(camp, 1)
	var c := Vector2(camp.i + 1.0, camp.j + 1.0)
	var cand: Array = []
	for j in range(camp.j - 8, camp.j + 10):
		for i in range(camp.i - 8, camp.i + 10):
			if tr.can_open(i, j):
				cand.append(Vector2i(i, j))
	cand.sort_custom(func(p: Vector2i, q: Vector2i) -> bool: return Vector2(p.x + 0.5, p.y + 0.5).distance_to(c) < Vector2(q.x + 0.5, q.y + 0.5).distance_to(c))
	var want: Array = cand.slice(0, 16)
	var other: Vector2i = cand[20]   # stays unmarked
	var no_build := 0
	for t: Vector2i in want:
		if (g.can_place("jalan", t.x, t.y) != "") == tr.standing(t.x, t.y) and not tr.buildable(t.x, t.y):   # only what a tree stands on is refused
			no_build += 1
	var water := Vector2i(-1, -1)
	for j in Terrain.N:
		for i in Terrain.N:
			if water.x < 0 and tr.tile(i, j) == Terrain.WATER:
				water = Vector2i(i, j)
	var refused := not g.mark_land(water) and not g.mark_land(Vector2i(ist.i + 5, ist.j + 5)) and g.can_place("tebang", ist.i + 5, ist.j + 5) == "mark_no"
	var trunks := 0
	for t: Vector2i in want:
		if tr.has_trunk(t.x, t.y):
			trunks += 1
		g.mark_land(t)
	var wood0 := float(g.res["kayu"])
	print("LAND camp at %s with %d woodcutters; %d tiles marked beside it (%d with a tree; %d refused or not as their trees say); water and meadow refused: %s; trees picked out: %d" % [at, camp.workers, want.size(), trunks, no_build, refused, tr.picked_count("mark")])
	if camp.workers < 2 or no_build != want.size() or not refused or g.marked.size() + g.opened.size() != want.size():
		print("bad: the marks were not taken as they should be")
		bad += 1
	# The tool points at trees: a marked tile shows on what grows there, and a tap on a tree's crown finds its tile
	# although the crown hangs over the tiles behind it; a tap on the meadow finds no tree.
	var shown := 0
	var picked := 0
	var tried := 0
	var look := Vector3(-0.5, -0.71, -0.5).normalized()
	for t: Vector2i in want:
		if not tr.tile_plants(t.y * Terrain.N + t.x).is_empty():
			shown += 1
		if tr.has_trunk(t.x, t.y):
			tried += 1
			var crown: Array = tr._measure_crowns(t.y * Terrain.N + t.x)[0]
			var top := Vector3((crown[0] as Vector2).x, float(crown[2]) - 0.3, (crown[0] as Vector2).y)   # in the crown, far above its own tile on the screen
			if tr.tree_under(top - look * 30.0, look, func(q: Vector2i) -> bool: return q == t) == t and g.can_mark(tr.tree_under(top - look * 30.0, look, g.can_mark)):
				picked += 1
	var meadow := tr.tree_under(Vector3(ist.i + 5.5, 0.0, ist.j + 5.5) - look * 30.0, look, g.can_mark)
	print("LAND marks shown on the trees of %d tiles of %d; a tap on the crown found the tree %d times of %d; on the meadow: %s" % [shown, want.size(), picked, tried, meadow])
	if shown < trunks or picked != tried or tried == 0 or meadow.x >= 0:
		print("bad: the clearing tool does not find the trees")
		bad += 1
	var w := 0.0
	var first := -1.0
	var astray := 0
	Engine.time_scale = 6.0
	while w < 900.0 and g.opened.size() < want.size():
		w += await _frame(m)
		if first < 0.0 and g.opened.size() > 0:
			first = w
		if not g.marked.is_empty() and camp.tree.x >= 0 and not g.marked.has(camp.tree) and tr.has_trunk(camp.tree.x, camp.tree.y):
			astray += 1
	Engine.time_scale = 1.0
	var built := 0
	for t: Vector2i in want:
		if tr.buildable(t.x, t.y) and tr.tile(t.x, t.y) == Terrain.GRASS and not g.cleared.has(t):
			built += 1
	var house := ""
	for t: Vector2i in want:
		if house != "ok" and g.can_place("rumah", t.x, t.y) == "":
			house = "ok"
	print("LAND first tile cleared after %.0f s, all %d after %.0f s (%.1f tiles a minute with two woodcutters); %d are meadow now; a house fits: %s; wood gained %d; frames spent on unmarked trees %d; the unmarked tile still jungle: %s" % [first, want.size(), w, want.size() * 60.0 / maxf(w, 1.0), built, house, int(float(g.res["kayu"]) - wood0), astray, tr.is_tree(other.x, other.y)])
	if built != want.size() or house != "ok" or astray > 0 or float(g.res["kayu"]) <= wood0 or not tr.is_tree(other.x, other.y):
		print("bad: the marked land was not cleared as it should be")
		bad += 1
	# marks can be taken off again; a felled tile that is marked becomes meadow at once
	var extra: Array = []
	for t: Vector2i in cand.slice(16):
		if extra.size() < 3 and tr.has_trunk(t.x, t.y):
			extra.append(t)
			g.mark_land(t)
	var off := g.unmark_land(extra[2]) and not g.marked.has(extra[2])
	g._fell(other.x, other.y)
	g.cleared[other] = D.regrow_secs()
	var at_once := g.mark_land(other) and tr.buildable(other.x, other.y) and not g.cleared.has(other)
	print("LAND a mark taken off: %s; a felled tile marked is meadow at once: %s" % [off, at_once])
	if not off or not at_once:
		bad += 1
	# what looks open can be built on: a plot is refused only for trees that stand on it, and those are the ones shown
	var lied := 0
	var gaps := 0
	for j in range(1, Terrain.N - 1):
		for i in range(1, Terrain.N - 1):
			var t := Vector2i(i, j)
			if g.occ.has(t) or not tr.can_open(i, j) or not g._by_open(i, j, Vector2i.ONE) or not g._in_reach("pokok", i, j, Vector2i.ONE, null):
				continue
			var why := g.can_place("pokok", i, j)
			if tr.standing(i, j):
				lied += int(why != "need_clear" or g.in_way("pokok", i, j) != [t])
			else:
				gaps += 1
				lied += int(why != "")
	var plot := Vector2i(-1, -1)
	for j in range(1, Terrain.N - 4):
		for i in range(1, Terrain.N - 4):
			var wood := 0
			for q in 9:
				wood += int(tr.can_open(i + q % 3, j + q / 3))
			if plot.x < 0 and wood == 9 and g._by_open(i, j, Vector2i(3, 3)) and g.in_way("sawah", i, j).size() >= 3 and g._in_reach("sawah", i, j, Vector2i(3, 3), null) and g.can_place("sawah", i, j) == "need_clear":
				plot = Vector2i(i, j)
	var felled := g.in_way("sawah", plot.x, plot.y)
	for t: Vector2i in felled:   # as the woodcutters leave it: stumps, and in time the trees come back
		g._fell(t.x, t.y)
		g.cleared[t] = D.regrow_secs()
	var fits := g.can_place("sawah", plot.x, plot.y) == ""
	var paddy := g.place("sawah", plot.x, plot.y, true)
	var stays := true
	for q in 9:
		var t := plot + Vector2i(q % 3, q / 3)
		stays = stays and tr.buildable(t.x, t.y) and g.opened.has(t) and not g.cleared.has(t)
	g.demolish(paddy)
	stays = stays and g.can_place("sawah", plot.x, plot.y) == ""
	print("LAND by the open: %d tiles without a tree, %d tiles that say something else than they show; a field where %d trees were felled at %s: fits %s, meadow for good %s" % [gaps, lied, felled.size(), plot, fits, stays])
	if lied > 0 or gaps == 0 or plot.x < 0 or not fits or not stays:
		print("bad: ground that looks open cannot be built on")
		bad += 1
	# the woodcutters have worn paths to where they work, and only in the grass
	var tl: Trails = tr.look.trails
	var trod := 0
	var wrong := 0
	for k: int in tl.worn:
		trod += int(float(tl.worn[k]) > 0.1)
		@warning_ignore("integer_division")
		var on := tr.tile(k % Trails.SIDE / Trails.PX, k / Trails.SIDE / Trails.PX)
		wrong += int(float(tl.worn[k]) > 0.1 and on in [Terrain.WATER, Terrain.ROCK, Terrain.SAND])   # (less: the rim of a step beside it)
	var day0 := g.day
	g.day = 9
	camp.laid = 6
	print("LAND paths: %d of %d cells worn, %d of them where no grass grows" % [trod, tl.worn.size(), wrong])
	if trod == 0 or wrong > 0:
		print("bad: no path where people walk, or one where no grass grows")
		bad += 1
	# saved and loaded
	var n_open := g.opened.size()
	var n_mark := g.marked.size()
	g.SAVE_OFF = false
	g.settled = true
	g.save_game()
	g.marked.clear()
	var empty := func() -> void:   # (a save is loaded into an empty land)
		for b in g.blds:
			if b.node:
				b.node.queue_free()
		g.blds.clear()
		g.occ.clear()
		g.agents.clear_all()
		g.agents.folk.clear()
	empty.call()
	var ok: bool = g.load_game()
	var same := 0
	for t: Vector2i in want:
		if tr.buildable(t.x, t.y):
			same += 1
	print("LAND saved and loaded: %s; cleared %d -> %d, marked %d -> %d, still meadow %d of %d, palace at %s" % [ok, n_open, g.opened.size(), n_mark, g.marked.size(), same, want.size(), Vector2i(g.find("istana").i, g.find("istana").j)])
	var ages := [0, 0]
	for b in g.blds:
		if b.id == "istana" or b.id == "balak":
			ages[int(b.id == "balak")] = b.laid
	print("LAND the paths saved and loaded: %d cells of %d; the roof of the palace is of day %d, that of the camp of day %d" % [tl.worn.size(), trod, ages[0], ages[1]])
	if absi(tl.worn.size() - trod) > trod / 3 + 2 or ages != [1, 6]:
		print("bad: the paths or the age of the roofs did not come back from the save")
		bad += 1
	g.day = day0
	if not ok or g.opened.size() != n_open or g.marked.size() != n_mark or same != want.size():
		print("bad: the cleared land did not come back from the save")
		bad += 1
	# a kampung saved on the land of 48 tiles: it moves as one piece with its palace
	var txt := FileAccess.get_file_as_string(Game.SAVE_PATH)
	var d: Dictionary = JSON.parse_string(txt)
	var was: Array = Terrain.site()["was48"]
	d["n"] = 48
	d.erase("opened")
	d.erase("marked")
	d.erase("wild")
	d.erase("trails")
	d.erase("laid")
	d["cleared"] = []
	var old_blds: Array = []
	for e: Array in d["blds"]:
		if e[0] == "istana":
			e[2] = was[0]
			e[3] = was[1]
			old_blds.append(e)
	old_blds.append(["rumah", 1, was[0] + 5, was[1] + 1, 0, 0.0, 0, 2, {}, -1.0])
	old_blds.append(["jalan", 1, was[0] + 4, was[1] + 4, 0, 0.0, 0, 0, {}, -1.0])
	old_blds.append(["jeti", 1, was[0], 39, 0, 0.0, 0, 0, {}, -1.0])
	d["blds"] = old_blds
	var f := FileAccess.open(Game.SAVE_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	empty.call()
	ok = g.load_game()
	var ni := g.find("istana")
	var nh := g.find("rumah")
	var nj := g.find("jeti")
	print("LAND a save from the smaller land loads: %s; palace %s (was %s), house %s, path laid: %s, jetty %s; wild flag of that save: %s" % [ok, Vector2i(ni.i, ni.j) if ni else null, was, Vector2i(nh.i - ni.i, nh.j - ni.j) if nh and ni else null, g.occ.has(Vector2i(ni.i + 4, ni.j + 4)) if ni else false, Vector2i(nj.i, nj.j) if nj else null, Game.saved_wild()])
	if not ok or ni == null or Vector2i(ni.i, ni.j) != Vector2i(int(Terrain.site()["istana"][0]), int(Terrain.site()["istana"][1])) or nh == null or Vector2i(nh.i - ni.i, nh.j - ni.j) != Vector2i(5, 1) or nj == null or Game.saved_wild():
		print("bad: the older save did not come over as it should")
		bad += 1
	if not tl.worn.is_empty() or g.blds.any(func(b: Game.Bld) -> bool: return b.laid != 1):
		print("bad: an older save comes with paths or with new roofs")
		bad += 1
	DirAccess.open("user://").remove("kampung.json")
	g.SAVE_OFF = true
	print("LAND all well" if bad == 0 else "LAND %d wrong" % bad)

## --check=planner: three plans for the town as it stands; each can be laid (only on free ground), links more
## doors to the palace than before, costs what it says, and is paid for only once it is chosen.
static func check_planner(m: Node) -> void:
	var g: Game = m.game
	var bad := 0
	g.peace = true
	var ist := g.find("istana")
	var lvl0 := ist.lvl
	ist.lvl = 2
	var early := g.plan_lay([Vector2i(1, 1)])
	ist.lvl = maxi(lvl0, Planner.UNLOCK)
	print("PLANNER at palace level 2: '%s'; opens at level %d; one path costs %s; paths now %d of %d allowed" % [early, Planner.UNLOCK, D.cost("jalan", 0), g.count("jalan"),
		D.limit("jalan", g.istana_lvl())])
	if early == "":
		bad += 1
	var t0 := Time.get_ticks_msec()
	var list := Planner.plans(g)
	var took := Time.get_ticks_msec() - t0
	var l := Planner.survey(g)
	var before: int = Planner._linked(l, {})
	print("PLANNER thought for %d ms; the town: %d doors, %d of them linked to the palace now, box %s" % [took, l.doors.size(), before, l.box])
	if list.size() != 3 or took > 1500:
		bad += 1
	var by := {}
	for pl: Dictionary in list:
		var tiles: Array = pl["tiles"]
		by[pl["id"]] = pl
		var wrong := 0
		var seen := {}
		for t: Vector2i in tiles:
			if g.can_place("jalan", t.x, t.y) != "" or seen.has(t):
				wrong += 1
			seen[t] = true
		var one: Dictionary = D.cost("jalan", 0)
		var fair := true
		for r: String in one:
			fair = fair and int(pl["cost"][r]) == int(one[r]) * tiles.size()
		print("PLANNER %s: %d paths (whole plan %d%s), cost %s, links %d of %d doors (%d out of reach); not layable %d" % [pl["id"], tiles.size(), pl["all"], ", cut short" if pl["short"] else "",
			pl["cost"], pl["linked"], pl["doors"], pl["cut"], wrong])
		if wrong > 0 or not fair or int(pl["linked"]) < before or (not pl["short"] and int(pl["linked"]) < int(pl["doors"]) - int(pl["cut"]) - 1):
			bad += 1
	if int(by["lanes"]["all"]) > int(by["grid"]["all"]) or int(by["lanes"]["all"]) > int(by["ring"]["all"]):
		print("bad: the lanes are not the cheapest plan")
		bad += 1
	# choosing one: too poor, then rich enough
	var pick: Dictionary = by["lanes"] if not (by["lanes"]["tiles"] as Array).is_empty() else by["grid"]
	var tiles: Array = pick["tiles"]
	var wood0 := 0.0
	g.res["kayu"] = 1.0
	var poor := g.plan_lay(tiles)
	g.cap = 9000
	g.res["kayu"] = 5000.0
	var roads0 := g.count("jalan")
	var rich := g.plan_lay(tiles)
	wood0 = float(g.res["kayu"])
	var w := 0.0
	var first_spend := -1.0
	while w < 60.0 and not g.plan_q.is_empty():
		w += await _frame(m)
		if first_spend < 0.0 and float(g.res["kayu"]) < wood0:
			first_spend = w
	var laid := g.count("jalan") - roads0
	var spent := wood0 - float(g.res["kayu"])
	var l2 := Planner.survey(g)
	var after: int = Planner._linked(l2, {})
	print("PLANNER chosen '%s': too poor '%s', then '%s'; nothing spent on choosing (%d wood), laid %d of %d in %.1f s for %d wood; doors linked %d -> %d" % [pick["id"], poor, rich, int(wood0),
		laid, tiles.size(), w, int(spent), before, after])
	if poor == "" or rich != "" or wood0 != 5000.0 or laid != tiles.size() or int(spent) != int(pick["cost"]["kayu"]) or after != int(pick["linked"]):
		bad += 1
	var seen2 := {}
	for b in g.blds:
		if b.id == "jalan":
			seen2[Vector2i(b.i, b.j)] = true
	var lone := []
	for b in g.blds:
		if b.id == "istana" or not Works.takes(b.id) or D.B[b.id]["cat"] == "decor":
			continue
		var d := Planner._tile(g.door(b))
		var hit := seen2.has(d)
		for dir: Vector2i in Planner.DIRS:
			hit = hit or seen2.has(d + dir)
		if not hit:
			lone.append("%s@%d,%d door %s land %d" % [b.id, b.i, b.j, d, l2.at[d.y * l2.n + d.x]])
	print("PLANNER no path at the door of: %s" % [lone])
	var next := Planner.plans(g)
	print("PLANNER asked again afterwards: lanes would add %d paths" % [(next[0]["tiles"] as Array).size()])
	if (next[0]["tiles"] as Array).size() > 2:
		bad += 1
	ist.lvl = lvl0
	print("PLANNER all well" if bad == 0 else "PLANNER %d wrong" % bad)

## --check=academy (with --placed=akademi): it needs a palace of level 4, its scholars come to work, a study
## moves only while they are at their desks, a finished one pays what it says, and all of it is kept in a save.
static func check_academy(m: Node) -> void:
	var g: Game = m.game
	var a: Agents = g.agents
	var bad := 0
	g.peace = true
	var b := g.find("akademi")
	print("ACADEMY needs palace level %d (the palace goes to %d); cost %s; stands: %s" % [int(D.B["akademi"]["unlock"]), int(D.B["istana"]["max"]), D.B["akademi"]["cost"], b != null])
	if b == null or int(D.B["akademi"]["unlock"]) != 4:
		print("ACADEMY wrong: no academy stands (run with --placed=akademi)")
		return
	g.sky.t = 0.05
	g.sky.speed = 0.0   # the morning stays
	Engine.time_scale = 6.0
	var w := 0.0
	while w < 60.0 and b.active < 1:
		w += await _frame(m)
	print("ACADEMY scholars at their desks after %.0f s: %d of %d; studying %s at %.3f %% a second (%.2f days to go)" % [w, b.active, b.workers, g.study_now, g.study_rate() * 100.0,
		(1.0 / maxf(g.study_rate(), 1e-9)) / DaySky.DAY_LEN])
	if b.active < 1 or g.study_now != "almanac" or g.study_rate() <= 0.0:
		bad += 1
	var seen := {}
	w = 0.0
	while w < 30.0:
		w += await _frame(m)
		for u in a.folk:
			if u.work == b and u.state in Agents.BEATING:
				seen[u.anim] = true
	print("ACADEMY what they do: %s" % [seen.keys()])
	var p0 := float(g.studies.get("almanac", 0.0))
	if p0 <= 0.0 or p0 >= 1.0 or seen.size() < 2:
		print("bad: after 30 s the almanac stands at %.3f" % p0)
		bad += 1
	# what a finished study is worth
	var sawah := g.find("sawah")
	var before := {"sawah": g.bonus(sawah) if sawah != null else 0.0, "tax": g.tax_rate(), "rate": g.market_rate(), "ill": 0.0}
	g.study_pick("ledger")
	var picked := g.study_now
	for k: String in D.STUDY_ORDER:
		g.studies[k] = 0.999
	g.study_now = "almanac"
	var toasts: Array = []
	var on_toast := func(t: String, _k: int) -> void:
		if t.contains(" — "):
			toasts.append(t)
	g.toast.connect(on_toast)
	w = 0.0
	while w < 40.0 and float(g.studies.get("arms", 0.0)) < 1.0:
		w += await _frame(m)
	g.toast.disconnect(on_toast)
	var after := {"sawah": g.bonus(sawah) if sawah != null else 0.0, "tax": g.tax_rate(), "rate": g.market_rate()}
	print("ACADEMY picked by hand: %s; all five done after %.0f s, told %d times; now studying '%s'" % [picked, w, toasts.size(), g.study_now])
	print("ACADEMY paddy x%.2f -> x%.2f; tax %.2f -> %.2f; market %.0f %% -> %.0f %%; mending -%d %%; arms +%d %%" % [before["sawah"], after["sawah"], before["tax"], after["tax"],
		float(before["rate"]) * 100.0, float(after["rate"]) * 100.0, int(g.study("physic") * 100.0), int(g.study("arms") * 100.0)])
	if picked != "ledger" or toasts.size() != 5 or g.study_now != "":
		bad += 1
	if sawah != null and not is_equal_approx(float(after["sawah"]) - float(before["sawah"]), 0.1):
		bad += 1
	if not is_equal_approx(float(after["tax"]) / maxf(float(before["tax"]), 0.001), 1.1) or (g.market() != null and not is_equal_approx(float(after["rate"]) - float(before["rate"]), 0.08)):
		bad += 1
	if g.market() != null:   # the market must still lose on a round trip, and never beat a ship
		g.res["kayu"] = 1000.0
		var got := g.market_get("kayu", "padi", 500.0)
		var back := g.market_get("padi", "kayu", float(got))
		if back >= 500 or g.market_rate() >= 1.0:
			print("bad: with the charts the market gives back %d of 500" % back)
			bad += 1
	# kept in a save
	g.SAVE_OFF = false
	g.save_game()
	var kept := g.studies.size()
	g.studies = {}
	for o in g.blds.duplicate():   # as when the game starts
		if o.node != null:
			o.node.queue_free()
	g.blds.clear()
	g.occ.clear()
	a.clear_all()
	a.folk.clear()
	var loaded: bool = g.load_game()
	g.SAVE_OFF = true
	await m.get_tree().create_timer(1.0).timeout
	print("ACADEMY saved %d studies; loaded %s; after loading %d are done" % [kept, loaded, g.studies.values().filter(func(v: float) -> bool: return v >= 1.0).size()])
	if g.study("arms") <= 0.0 or g.study("almanac") <= 0.0:
		bad += 1
	Engine.time_scale = 1.0
	print("ACADEMY all well" if bad == 0 else "ACADEMY %d wrong" % bad)

## --check=variety: people walk in more ways than one and not all alike; a lesson has more in it than reading;
## the warriors' drill goes through a programme; the way home from the tavern has its stops, and nobody is sick twice.
static func check_variety(m: Node) -> void:
	var g: Game = m.game
	var a: Agents = g.agents
	var bad := 0
	g.peace = true
	g.sky.raining = false
	g.sky.next_rain = 9999.0
	Anim.ready()
	var missing := []
	for n: String in ["walk_tired", "walk_brisk", "walk_yawn", "walk_look", "walk_hum", "walk_wipe", "walk_limp", "teach_count", "teach_check", "pupil_recite", "pupil_hand",
			"pupil_doze", "pupil_whisper", "drill_punch", "drill_kick", "spar_a", "spar_b", "tipsy_sing", "tipsy_stumble", "tipsy_retch", "guard", "flinch", "parry", "attack_heavy"]:
		if not Anim.ANIMS.has(n):
			missing.append(n)
	print("VARIETY animations missing: %s" % [missing])
	bad += missing.size()
	# 1. how people walk at four hours of the day
	var clock0 := a.clock
	for e: Array in [[0.99, "morning", ["walk_yawn", "walk_brisk"]], [0.27, "midday", ["walk_wipe"]], [0.45, "afternoon", ["walk_look"]], [0.56, "evening", ["walk_tired", "walk_hum"]]]:
		g.sky.t = e[0]
		var seen := {}
		var n := 0
		for k in 40:
			a.clock = clock0 + k * 6.0
			for u in a.folk:
				var w := a._gait(u)
				seen[w] = int(seen.get(w, 0)) + 1
				n += 1
		var plain := float(seen.get("walk", 0)) / maxf(n, 1.0)
		var lacks := []
		for w: String in e[2]:
			if not seen.has(w):
				lacks.append(w)
		print("VARIETY walking in the %s: %d%% plainly; %s" % [e[1], int(plain * 100.0), seen])
		if not lacks.is_empty() or plain < 0.25 or plain > 0.9:
			bad += 1
	a.clock = clock0
	# 2. a lesson and the drill, as the hours go by
	g.sky.t = 0.2
	Engine.time_scale = 6.0
	var pupils := {}
	var teacher := {}
	var drill := {}
	var sparring := 0
	var w := 0.0
	while w < 170.0:
		w += await _frame(m)
		for u in a.kin:
			if u.state == "school":
				pupils[u.anim] = true
		for u in a.folk:
			if u.work != null and u.work.id == "sekolah" and u.state in Agents.BEATING:
				teacher[u.anim] = true
		for u in a.guards:
			if u.state == "drill":
				drill[u.anim] = true
				if u.anim == "spar_a":
					sparring = maxi(sparring, 1)
	print("VARIETY lesson: pupils %s; teacher %s" % [pupils.keys(), teacher.keys()])
	print("VARIETY drill: %s" % [drill.keys()])
	if not (pupils.has("pupil_recite") and pupils.has("study") and (pupils.has("pupil_hand") or pupils.has("pupil_doze") or pupils.has("pupil_whisper"))):
		bad += 1
	if not (teacher.has("teach_count") and teacher.has("teach_check") and teacher.has("teach")):
		bad += 1
	if not (drill.has("silat") and drill.has("drill_punch") and drill.has("drill_kick")):
		bad += 1
	# 3. home from the tavern: six who have had their two cups walk a long way
	Engine.time_scale = 4.0
	g.sky.t = 0.56   # (in the evening: by day it is slept off)
	var walkers: Array = []
	for u in a.folk:
		if walkers.size() < 6 and u.node.visible and not u.lying and u.visit == null and u.home != null:
			u.tipsy = D.CUPS_MAX
			u.tip_sick = false
			u.tip_next = 2.0
			walkers.append(u)
	var acts := {}
	var sick := {}
	var stops := 0
	var moved := 0.0
	var from := {}
	var busy := {}
	for u: Agents.Unit in walkers:
		from[u] = u.pos
		busy[u] = false
		a.go(u, u.pos + Vector2(0.0, 0.0))
	w = 0.0
	while w < 70.0:
		var dt: float = await _frame(m)
		w += dt
		for u: Agents.Unit in walkers:
			if u.pi >= u.path.size() - 1:   # keep them walking: to and fro across the town
				a.go(u, g.door(g.blds[(walkers.find(u) * 7 + int(w)) % g.blds.size()]))
			g.sky.t = 0.56
			u.tipsy = D.CUPS_MAX
			a.step(u, dt)
			var was: bool = busy[u]
			busy[u] = u.tip_t > 0.0
			if u.tip_t > 0.0 and not was:
				stops += 1
				acts[u.tip_act] = int(acts.get(u.tip_act, 0)) + 1
				if u.tip_act == "tipsy_retch":
					sick[u] = int(sick.get(u, 0)) + 1
	for u: Agents.Unit in walkers:
		moved += (from[u] as Vector2).distance_to(u.pos)
		u.tipsy = 0
		u.tip_t = 0.0
	var twice := 0
	for u in sick:
		if int(sick[u]) > 1:
			twice += 1
	print("VARIETY tavern way home: %d walkers, %d stops in 70 s %s; sick at the roadside %d of them, twice %d; they got %.0f tiles on" % [walkers.size(), stops, acts, sick.size(), twice, moved])
	if walkers.size() < 3 or stops < 4 or not acts.has("tipsy_sing") or not acts.has("tipsy_stumble") or twice > 0 or moved < 6.0:
		bad += 1
	Engine.time_scale = 1.0
	print("VARIETY all well" if bad == 0 else "VARIETY %d wrong" % bad)

## --check=fight: a blow lands when its swing says so and not before; it stops both for a moment, rocks and knocks
## back whoever takes it and breaks off what he was about to do; some are heavy, some are parried; the dead fall
## the way the blow went; a spear leaves the hand at the release of the throw, and a hit deer gets away slower.
static func check_fight(m: Node) -> void:
	var g: Game = m.game
	var a: Agents = g.agents
	var bad := 0
	if m.arg("only") == "pairs":   # (the two parts of a fight alone, while working on them)
		print("FIGHT only these, %d wrong" % ReviewFight.pairs(m))
		return
	g.peace = true
	g.sky.raining = false
	g.sky.next_rain = 9999.0
	g.sky.t = 0.35
	Engine.time_scale = 2.0
	# 1. a raid on a town with warriors
	var men := a._defenders().size()
	a.spawn_raid(5, "lanun")
	var w := 0.0
	while a.foes.is_empty() and w < 60.0:
		w += await _frame(m)
	var raiders: Array = a.foes.duplicate()
	var most := {"stop": 0.0, "push": 0.0, "bend": 0.0, "lunge": 0.0, "reel": 0.0}
	var anims := {}
	var early := 0          # somebody lost blood before any blow had reached its contact
	var hp0 := 0.0
	for u: Agents.Unit in raiders + a._defenders():
		hp0 += u.hp
	var back := 0.0         # how far a dead raider's body has tipped
	var lying := 0
	w = 0.0
	while w < 150.0 and (not a.foes.is_empty() or w < 5.0):
		w += await _frame(m)
		var hp := 0.0
		for u: Agents.Unit in raiders + a.guards + a.heroes:
			if not is_instance_valid(u.node):
				continue
			hp += u.hp
			most["stop"] = maxf(most["stop"], u.stop)
			most["push"] = maxf(most["push"], u.push.length())
			most["bend"] = maxf(most["bend"], u.bend.length())
			most["lunge"] = maxf(most["lunge"], u.lunge.length())
			most["reel"] = maxf(most["reel"], u.reel)
			if u.fighter and not u.dead and u.state != "recover":
				anims[u.anim] = true
			if u.role == "lanun" and u.dead:
				back = minf(back, u.node.rotation.x)
		if Fight.seen["landed"] == 0 and Fight.seen["thrown"] == 0 and hp < hp0 - 0.01 and a.shots.is_empty():
			early += 1
	for u: Agents.Unit in raiders:
		if u.dead:
			lying += 1
	var s: Dictionary = Fight.seen
	print("FIGHT raid: %d raiders against %d; %d blows begun, %d landed (%d heavy), %d parried, %d out of reach, %d knocked out of the hand; contact at most %.3f s late" % [raiders.size(), men, s["begun"], s["landed"], s["heavy"], s["parried"], s["missed"], s["cut_short"], s["late"]])
	print("FIGHT raid: stop up to %.2f s, knocked back up to %.2f, rocked up to %.2f rad, step in up to %.2f, flinch up to %.2f s; poses seen %s; harm before any contact %d" % [most["stop"], most["push"], most["bend"], most["lunge"], most["reel"], anims.keys(), early])
	print("FIGHT raid: over after %.0f s; %d raiders struck down, %d fell (tipped back to %.2f rad); %d of ours wounded" % [w, lying, s["fell"], back, a.wounded()])
	if s["landed"] < 6 or s["heavy"] < 1 or s["late"] > 0.12 or early > 0:   # (a parry needs a defender who is free at that instant: some fights have none)
		bad += 1
	if most["stop"] < 0.06 or most["push"] < 0.08 or most["bend"] < 0.1 or most["lunge"] < 0.08 or not anims.has("guard"):
		bad += 1
	if lying < 1 or s["fell"] < lying or back > -1.4:
		bad += 1
	# 2. the hunt: the spear leaves the hand at the release; a hit deer is rocked and gets away slower; a dead one falls
	var hunter: Agents.Unit = a.folk[0]
	for u in a.folk:
		if u.node.visible and not u.lying and u.state != "sleep":
			hunter = u
			break
	var at := a._jungle_near(hunter.pos, 6)
	var deer := a._unit("rusa", "beast", at, 0, true)
	deer.hp = 30.0
	deer.hp_max = 30.0
	a.beasts.append(deer)
	hunter.pos = at + Vector2(1.6, 0.4)
	hunter.path = PackedVector2Array()
	Fight.begin(a, hunter, deer, 12.0, 1.5, "throw")
	var t_shot := -1.0
	var t_hit := -1.0
	var rocked := 0.0
	var fled := 0.0
	w = 0.0
	while w < 3.0:
		w += await _frame(m)
		a._animate(hunter, 0.0)   # (he is not at his lodge: nobody else looks after him here)
		if t_shot < 0.0 and a.shots.any(func(x: Dictionary) -> bool: return x["by"] == hunter):   # (his own spear: others hunt in the same moment)
			t_shot = w
		if t_hit < 0.0 and deer.hp < 30.0:
			t_hit = w
			fled = deer.speed
		rocked = maxf(rocked, deer.bend.length())
	print("FIGHT hunt: the spear left the hand %.2f s into the throw (release at %.2f), struck after %.2f s; the deer was rocked %.2f rad, ran off at %.2f (unhurt 2.70), hp %.0f/30" % [t_shot, Fight.CONTACT["throw"], t_hit, rocked, fled, deer.hp])
	if t_shot < Fight.CONTACT["throw"] - 0.02 or t_shot > Fight.CONTACT["throw"] + 0.15 or t_hit < t_shot or rocked < 0.05 or fled >= 2.7 or fled < 1.4:
		bad += 1
	var was := deer.pos
	Fight.impact(a, deer, Vector2(1, 0), true)
	a.hurt(deer, 99.0, hunter)
	w = 0.0
	while w < 1.0:
		w += await _frame(m)
	print("FIGHT hunt: the deer is dead %s, on its side %.2f rad, slid %.2f, still on the map %s" % [deer.dead, absf(deer.node.rotation.z), deer.node.position.distance_to(Vector3(was.x, deer.node.position.y, was.y)), a.beasts.has(deer)])
	if not deer.dead or absf(absf(deer.node.rotation.z) - PI * 0.5) > 0.1 or not a.beasts.has(deer):
		bad += 1
	# 3. the tiger springs, and every blow of its paw is a heavy one
	var heavy0: int = s["heavy"]
	var landed0: int = s["landed"]
	a.spawn_tiger()
	var tiger: Agents.Unit = a.foes[0] if not a.foes.is_empty() else null
	var leap := 0.0
	var by := 0             # so many at it at once, those nearest to it, and two of them side by side
	var near_ := 9.0
	var side := 9.0
	var thrust := 9.0       # how near a point comes to its hide as the blow lands
	var came := {}          # since when each of them has been at it
	var looks := 0          # so often two were looked at who both have had time to find their places
	var bay := 0.0          # seconds for which somebody has been at it (it may walk through half the town first, with all of them behind it)
	if tiger != null:   # held at bay, so that there is something to look at
		var men_ := a._defenders().slice(0, 4)
		tiger.hp = 900.0
		tiger.hp_max = 900.0
		tiger.pos = men_[0].pos + Vector2(1.6, 0.0)
		for k in men_.size():
			men_[k].hp = 9000.0
			men_[k].pos = men_[0].pos + Vector2(0.0, 0.05 * k)   # all from one side: they have to spread out
	w = 0.0
	while w < 120.0 and not a.foes.is_empty():
		var dt: float = await _frame(m)
		w += dt
		if tiger != null and is_instance_valid(tiger.node) and not tiger.dead:
			leap = maxf(leap, tiger.hop)
			if bay > 14.0:
				tiger.hp = minf(tiger.hp, 40.0)
			var at_it: Array = []
			for u: Agents.Unit in a.guards + a.heroes:
				if u.foe == tiger and u.state == "fight" and u.pos.distance_to(tiger.pos) < 0.7:
					var d := Vector2(u.node.position.x - tiger.node.position.x, u.node.position.z - tiger.node.position.z)
					near_ = minf(near_, d.length() - Fight.bulk(tiger, d) - Fight.CHEST * u.node.scale.y)
					if u.swing > float(Fight.CONTACT[u.swing_kind]) - 0.05 and u.swing <= float(Fight.CONTACT[u.swing_kind]):
						thrust = minf(thrust, absf(d.length() - Fight.bulk(tiger, d) - Fight.blade(u)))
					for o: Agents.Unit in at_it:
						if w - float(came[o]) > 4.0 and w - float(came.get(u, w)) > 4.0:   # (as they come up they may be one behind the other, and some come late)
							looks += 1
							side = minf(side, Vector2(o.node.position.x - u.node.position.x, o.node.position.z - u.node.position.z).length())
					if not came.has(u):
						came[u] = w
					at_it.append(u)
			by = maxi(by, at_it.size())
			bay += dt if not at_it.is_empty() else 0.0
	print("FIGHT tiger: up to %d at it at once, none nearer to its hide than %.2f (want 0 or more), side by side %.2f or more (%d looks), a thrust ended %.2f from the hide" % [by, near_, side, looks, thrust])
	if by < 2 or near_ < -0.01 or side < 0.2 or looks < 300 or thrust > 0.15:
		bad += 1
	print("FIGHT tiger: gone after %.0f s, sprang %.2f high, its blows %d of them heavy %d; on its side %s" % [w, leap, s["landed"] - landed0, s["heavy"] - heavy0, "yes" if tiger != null and tiger.dead else "no (it got away)"])
	if tiger == null or not a.foes.is_empty():
		bad += 1
	Engine.time_scale = 1.0
	bad += ReviewFight.pairs(m)
	bad += _held_up(m)
	print("FIGHT all well" if bad == 0 else "FIGHT %d wrong" % bad)

## Whoever is held up stands: the one the player walks as, pushed against the walls and fences of the kampung from all sides,
## either comes along them or stands still; and anybody whose feet get nowhere is drawn standing, not stepping on the spot.
static func _held_up(m: Node) -> int:
	var g: Game = m.game
	var a = g.agents
	var bad := 0
	var u: Agents.Unit = null
	for v: Agents.Unit in a.folk:
		if v.age == 1 and v.role == "villager" and u == null:
			u = v
	m.walk.open(u)
	m.walk.walk()
	var stood := 0
	var along := 0
	var on_spot := 0
	for b: Game.Bld in g.blds:
		if stood + along + on_spot >= 60 or D.flat(b.id):
			continue
		for k in 4:
			var d := Vector2.from_angle(k * PI * 0.5 + 0.2)
			var at := Vector2(b.center().x, b.center().z) - d * 2.6
			if m.walk.stand(at, 0.0) < -0.5:
				continue
			u.pos = at
			u.lift = 0.0
			u.vel = 0.0
			u.state = "led"
			m.walk._joy_v = Vector2(d.x - d.y, d.x + d.y) * 0.70711
			for q in 150:   # five seconds against it
				m.walk._drive(u, 1.0 / 30.0)
			var was := u.pos
			var steps := 0
			for q in 45:
				m.walk._drive(u, 1.0 / 30.0)
				steps += int(u.anim != "idle")
			if steps == 0:
				stood += 1
			elif u.pos.distance_to(was) > 0.12:
				along += 1
			else:
				on_spot += 1
	m.walk.leave()
	m.walk.close()
	# the figure itself: a second of walking, then a second held fast
	var n := Chars.make("petani", 1, 1)
	m.add_child(n)
	Chars.set_person(n, 7)
	var rg: Anim.Rig = n.get_meta(&"rig")
	var moved := [0.0, 0.0]
	for part in 2:
		for q in 60:
			var foot := rg.p[Anim.J.FOOT_L]
			if part == 0:
				n.position.x += 0.6 / 60.0
			Chars.pose_lod(n, "walk", (part * 60 + q) / 60.0, 0)
			if q > 30:
				moved[part] += rg.p[Anim.J.FOOT_L].distance_to(foot)
	n.queue_free()
	print("FIGHT held up: walked against %d walls: stood %d, went along %d, stepped on the spot %d; the foot of a walker goes %.2f in half a second, of one who is held %.3f" % [stood + along + on_spot, stood, along, on_spot, moved[0], moved[1]])
	if stood + along < 12 or stood < 1 or on_spot > 0 or moved[0] < 0.05 or moved[1] > 0.004:
		print("bad: somebody who is held up goes on stepping on the spot")
		bad += 1
	return bad

## --check=wounded: warriors struck down go to a sick-bed for days, share the beds with the sick, sit it out far
## longer when there is none, and are not counted among the defenders meanwhile.
static func check_wounded(m: Node) -> int:
	var g: Game = m.game
	var ag: Agents = g.agents
	var bad := 0
	g.peace = true
	g.sky.raining = false
	g.sky.next_rain = 9999.0
	g.sky.t = 0.3
	var beds := 0
	var wards: Array = []
	for b in g.blds:
		if D.B[b.id].has("keep") and b.workers > 0:
			beds += ag._spots(b).size() - ag.guests(b)
			wards.append("%s (%d beds, %d taken)" % [b.id, ag._spots(b).size(), ag.guests(b)])
	var hut := Game.Bld.new()
	hut.id = "tabib"
	var cots := []
	for lv in [1, 2, 3]:
		hut.lvl = lv
		cots.append(ag._spots(hut).size())
	print("WOUNDED the healer's hut has %s beds at its three levels" % [cots])
	if cots != [1, 2, 3]:
		bad += 1
	var n0 := ag._defenders().size()
	print("WOUNDED %d warriors and fighting heroes; sick-beds: %s" % [n0, ", ".join(wards) if not wards.is_empty() else "none"])
	if ag.guards.size() < 2:
		print("WOUNDED wrong: this town has no warriors to test with")
		return 1
	var down: Array = []
	for u in ag.guards:
		if down.size() < beds + 1:
			ag._die(u)
			down.append(u)
	var in_bed := 0
	var no_bed := 0
	for u: Agents.Unit in down:
		if u.visit != null:
			in_bed += 1
		else:
			no_bed += 1
	var days := []
	for u: Agents.Unit in down:
		days.append("%.1f" % (u.timer / DaySky.DAY_LEN))
	print("WOUNDED %d struck down: %d given a bed, %d without; days to mend %s; defenders left %d; wounded counted %d" % [down.size(), in_bed, no_bed, days, ag._defenders().size(), ag.wounded()])
	if in_bed != mini(beds, down.size()) or ag._defenders().size() != n0 - down.size() or ag.wounded() != down.size():
		bad += 1
	if no_bed > 0 and (down[down.size() - 1] as Agents.Unit).timer < D.WOUND_ALONE - 1.0:
		bad += 1
	# they reach their beds and lie there
	Engine.time_scale = 4.0
	var w := 0.0
	while w < 90.0:
		w += await _frame(m)
	var lying := 0
	var sitting := 0
	for u: Agents.Unit in down:
		if u.lying and u.anim == "lie_sick":
			lying += 1
		elif u.visit == null and not u.lying:   # (seen waiting at the arena now: Wounded)
			sitting += 1
	print("WOUNDED after 90 s: %d lying in a bed, %d sitting it out; still wounded %d" % [lying, sitting, ag.wounded()])
	if lying != in_bed or ag.wounded() != down.size():
		bad += 1
	# a villager who falls ill now finds the beds taken
	var care_now := ag._care(ag.folk[0])
	if in_bed == beds and beds > 0 and care_now != null:
		print("bad: a bed is still offered though the wounded fill them all")
		bad += 1
	# the days pass (here: at once): up they get, whole
	var first: Agents.Unit = down[0]
	first.timer = 0.5
	w = 0.0
	while w < 6.0:
		w += await _frame(m)
	print("WOUNDED the first is up again: state %s, lying %s, hp %.0f/%.0f, bed given up %s; defenders %d" % [first.state, first.lying, first.hp, first.hp_max, first.visit == null, ag._defenders().size()])
	if first.state == "recover" or first.lying or first.hp < first.hp_max or first.visit != null:
		bad += 1
	# and whoever had no bed takes the one that came free
	if no_bed > 0 and in_bed > 0:
		w = 0.0
		while w < 30.0:
			w += await _frame(m)
		var last: Agents.Unit = down[down.size() - 1]
		print("WOUNDED the one without a bed: now %s, %.1f days left" % ["has one" if last.visit != null else "still without", last.timer / DaySky.DAY_LEN])
		if last.visit == null:
			bad += 1
	Engine.time_scale = 1.0
	print("WOUNDED the rules: all well" if bad == 0 else "WOUNDED the rules: %d wrong" % bad)
	return bad   # (ReviewWounded goes on from here and says at the end whether all is well)

## --check=shore: the cook at the seaside grill is in plain view at the charcoal pit (ReviewGrill); the seaside pavilion fills of an evening (benches, the rail, a line in the water) and the seaside
## grill feeds its guests from the stores of fish, into the night (run with --placed=wakaf,ikan_bakar).
## --check=wayang: the shadow play. From dusk the dalang and his drummer sit behind the lit screen, villagers come
## and sit on the mats facing it, some stay on after bedtime; in the rain nobody comes (run with --placed=wayang).
static func check_wayang(m: Node) -> void:
	var g: Game = m.game
	var bad := 0
	var wy := g.find("wayang")
	if wy == null:
		print("WAYANG wrong: the stage was not placed")
		return
	g.peace = true
	g.sky.raining = false
	g.sky.next_rain = 9999.0
	var seats = g.agents._spots(wy).size()
	g.sky.t = 0.52
	g.sky.speed = 1.0
	Engine.time_scale = 4.0
	var most := 0
	var late := 0
	var anims := {}
	var who := {}
	var dalang := 0.0
	var drum := 0.0
	var off := 0.0   # the worst angle by which a seated guest looks away from the screen
	var w := 0.0
	var to: Vector2 = (g.agents._world(wy, 1.5, ModelsPlay.WAYANG_SCREEN_Z) - g.agents._world(wy, 1.5, 2.4)).normalized()   # from the mats to the screen
	var rw := ReviewWayang.new()
	while w < 300.0 and (g.sky.t > 0.5 and g.sky.t < 0.86):
		var dt: float = await _frame(m)
		w += dt
		rw.watch(g, wy, dt)
		var n := 0
		for u in g.agents.folk:
			if u.state == "ev_at" and u.visit == wy:
				n += 1
				who[u] = true
				anims[u.anim] = true
				var fw := Vector2(sin(u.node.rotation.y), cos(u.node.rotation.y))
				if u.at > 2.0:
					off = maxf(off, rad_to_deg(acos(clampf(fw.dot(to), -1.0, 1.0))))
			if u.work == wy and u.anim == "dalang":
				dalang += dt
			if u.work == wy and u.anim == "rebana_sit":
				drum += dt
		most = maxi(most, n)
		if g.phase() == "sleep":
			late = maxi(late, n)
	Engine.time_scale = 1.0
	var names: Array = anims.keys()
	names.sort()
	print("WAYANG %d mats; evening to t=%.2f: up to %d watching (%d still there after bedtime), %d different guests; dalang at the screen %.0f s, drummer %.0f s; a seated guest looks at most %.0f degrees away from it" % [seats, g.sky.t, most, late, who.size(), dalang, drum, off])
	print("WAYANG seen: " + ", ".join(names))
	if seats < 12 or most < 4 or late < 1 or dalang < 30.0 or drum < 20.0 or off > 40.0 or not anims.has("sit_floor"):
		bad += 1
	# in the rain the mats stay empty
	g.sky.t = 0.56
	g.sky.raining = true
	var wish := 0.0
	for u in g.agents.folk:
		wish = maxf(wish, g.agents._late_wish(u, wy))
	print("WAYANG in the rain the wish to go is %.1f" % wish)
	if wish > 0.0:
		bad += 1
	g.sky.raining = false
	bad += rw.evening(wy)                # the play itself, as it was seen this evening
	bad += await rw.more(m, wy)          # nobody sinks through the boards, however they come to sit there
	print("WAYANG all well" if bad == 0 else "WAYANG wrong: %d" % bad)

static func check_shore(m: Node) -> void:
	var g: Game = m.game
	var bad := 0
	var wk := g.find("wakaf")
	var gr := g.find("ikan_bakar")
	if wk == null or gr == null:
		print("SHORE wrong: the two seaside places were not placed")
		return
	g.peace = true
	g.sky.raining = false
	g.sky.next_rain = 9999.0
	for b: Game.Bld in [wk, gr]:
		var dir := g.terrain.near_water(b.i, b.j, b.w(), b.d())
		var wet := 0
		for s: Array in g.agents._spots(b):
			var p: Vector2 = g.agents._world(b, s[0], s[1])
			if g.terrain.tile(floori(p.x), floori(p.y)) == Terrain.WATER:
				wet += 1
		print("SHORE %s at %d,%d, water toward %s, %d places for guests, %d of them out over the water, cook %d" % [b.id, b.i, b.j, dir, g.agents._spots(b).size(), wet, b.workers])
		if dir == Vector2i.ZERO or wet == 0:
			bad += 1
	g.res["ikan"] = 60.0
	var fish0: float = g.res["ikan"]
	var gold0: float = g.res["emas"]
	g.sky.t = 0.56
	g.sky.speed = 1.0
	Engine.time_scale = 4.0
	var most := {"wakaf": 0, "ikan_bakar": 0}
	var late := 0
	var anims := {}
	var cook := 0.0
	var sunk := 0.0     # how far off the deck they stand for longer than a moment, also out over the water
	var adrift := 0.0
	var who := {}
	var w := 0.0
	while w < 300.0 and (g.sky.t > 0.5 and g.sky.t < 0.86):
		var dt: float = await _frame(m)
		w += dt
		var n := {"wakaf": 0, "ikan_bakar": 0}
		for u in g.agents.folk:
			if u.state == "ev_at" and u.visit != null and n.has(u.visit.id):
				n[u.visit.id] += 1
				who[u] = true
				anims[u.visit.id + ":" + u.anim] = true
			if u.work == gr and u.pos.distance_to(g.agents._world(gr, 0.34, 2.3)) < 0.5:   # behind the pit
				cook += dt
				var off: float = absf(u.node.position.y - ModelsPlay.DECK) if u.state == "work" and not u.walking and u.anim.begins_with("grill_") else 0.0
				adrift = adrift + dt if off > 0.03 else 0.0   # (they step up onto it within a moment)
				sunk = maxf(sunk, off) if adrift > 1.0 else sunk
		for k: String in n:
			most[k] = maxi(most[k], n[k])
		if g.phase() == "sleep":
			late = maxi(late, n["ikan_bakar"])
	Engine.time_scale = 1.0
	var eaten: float = fish0 - float(g.res["ikan"])
	var names: Array = anims.keys()
	names.sort()
	print("SHORE evening to t=%.2f: up to %d at the pavilion, up to %d at the grill (%d still there after bedtime), %d different guests; cook at the grill %.0f s; grill took %.0f gold today" % [g.sky.t, most["wakaf"], most["ikan_bakar"], late, who.size(), cook, gr.sold])
	print("SHORE seen: " + ", ".join(names) + "; the cook stands at most %.3f off the deck" % sunk)
	if sunk > 0.03:
		bad += 1
	bad += ReviewGrill.check(m)
	if most["wakaf"] < 2 or most["ikan_bakar"] < 2 or late < 1 or gr.sold < D.GRILL_PRICE * 2.0 or cook < 20.0:
		bad += 1
	if not anims.has("wakaf:fish") or not anims.has("ikan_bakar:eat"):
		print("bad: nobody fished from the pavilion, or nobody ate at the grill")
		bad += 1
	# with no fish in the stores the grill says so and nobody is charged
	g.res["ikan"] = 0.0
	var sold: float = gr.sold
	var got := g.serve(gr, "melayu", gr.center())
	if got != "" or gr.sold != sold:
		print("bad: a fish was served from empty stores")
		bad += 1
	print("SHORE all well" if bad == 0 else "SHORE %d wrong" % bad)

## --check=barter: gold buys goods, goods sell for gold, goods swap for goods; never at a profit, never past what
## the stores hold, and not without a trader (run with --placed=tukar).
static func check_market(m: Node) -> void:
	var g: Game = m.game
	var bad := 0
	var b := g.market()
	if b == null:
		print("MARKET wrong: no market stands")
		return
	g.sky.speed = 0.0
	g.cap = 5000
	for r: String in D.MARKET:
		g.res[r] = 1000.0
	var rate := g.market_rate()
	var lines := []
	# each pair, there and back: something is always lost, and what comes back is whole units
	var worst := 0.0
	for a: String in D.MARKET:
		for c: String in D.MARKET:
			if a == c:
				continue
			var got := g.market_get(a, c, 500.0)
			var back := g.market_get(c, a, float(got))
			worst = maxf(worst, back / 500.0)
			if back >= 500:
				print("bad: %s -> %s -> %s gives back %d of 500" % [a, c, a, back])
				bad += 1
	lines.append("round trips give back at most %.0f %% (rate %.0f %%)" % [worst * 100.0, rate * 100.0])
	# and never better than a ship's plain price or an order
	for r: String in D.PRICE:
		if D.MARKET.has(r) and g.market_get(r, "emas", 100.0) > 100.0 * float(D.PRICE[r]):
			print("bad: the market pays more than a ship for " + r)
			bad += 1
	# the three kinds of trade, done
	for t: Array in [["emas", "kayu", 50], ["padi", "emas", 100], ["ikan", "kayu", 100]]:
		var from: String = t[0]
		var to: String = t[1]
		var n: float = t[2]
		var f0: float = g.res[from]
		var t0: float = g.res[to]
		var want := g.market_get(from, to, n)
		var got := g.market_trade(from, to, n)
		lines.append("%d %s -> %d %s" % [int(n), from, got, to])
		if got != want or got <= 0 or absf(float(g.res[from]) - (f0 - n)) > 0.01 or absf(float(g.res[to]) - (t0 + got)) > 0.01:
			print("bad: %s for %s went wrong (%d, wanted %d)" % [from, to, got, want])
			bad += 1
	print("MARKET level %d, %d trader: %s" % [b.lvl, b.workers, "; ".join(lines)])
	# what stops a trade
	var stops := []
	g.res["kayu"] = 3.0
	stops.append(["too little to give", g.market_block("kayu", "padi", 50.0), "not_enough"])
	stops.append(["too little to get one", g.market_block("padi", "keris", 10.0), "mk_small"])
	g.cap = 250
	g.res["padi"] = 240.0
	stops.append(["no room", g.market_block("emas", "padi", 500.0), "mk_full"])
	var w := b.workers
	b.workers = 0
	stops.append(["no trader", g.market_block("emas", "kayu", 50.0), "mk_no_trader"])
	b.workers = w
	stops.append(["same for same", str(g.market_get("padi", "padi", 50.0)), "0"])
	stops.append(["water", str(g.market_get("emas", "air", 50.0)), "0"])
	var before: float = g.res["emas"]
	if g.market_trade("emas", "padi", 500.0) != 0 or g.res["emas"] != before:
		print("bad: a blocked trade took the gold")
		bad += 1
	# nor does a ship take gold for what the stores have no room for
	var ship_was: Dictionary = g.ship
	g.ship = {"kind": "junk", "from": "ming", "t": 20.0, "docked": true, "deals": [{"give": {"emas": 45}, "get": {"padi": 100}, "done": false}]}
	g.res["emas"] = 500.0
	if g.do_deal(0) or g.res["emas"] != 500.0 or g.res["padi"] != 240.0 or g.deal_block(0) != "mk_full":
		print("bad: a ship was paid for rice there was no room for")
		bad += 1
	g.res["padi"] = 100.0
	if not g.do_deal(0) or g.res["emas"] != 455.0 or g.res["padi"] != 200.0:
		print("bad: a deal there was room for was not done")
		bad += 1
	g.ship = ship_was
	for s: Array in stops:
		if str(s[1]) != str(s[2]):
			print("bad: %s gave %s, wanted %s" % s)
			bad += 1
		if str(s[2]) != "0" and not L.T.has(str(s[2])):
			bad += 1
	print("MARKET stops: " + ", ".join(stops.map(func(s: Array) -> String: return "%s: %s" % [s[0], s[1]])))
	# the trader keeps the stall, and the sheet opens
	m.ui.open_market()
	var w2 := 0.0
	var at_stall := 0.0
	Engine.time_scale = 4.0
	g.sky.t = 0.35
	g.sky.speed = 1.0
	while w2 < 60.0:
		var dt: float = await _frame(m)
		w2 += dt
		for u in g.agents.folk:
			if u.work == b and u.pos.distance_to(Vector2(b.i + 1.0, b.j + 0.8)) < 1.0:
				at_stall += dt
	Engine.time_scale = 1.0
	print("MARKET the trader was at the stall %.0f of 60 s; sheet open: %s" % [at_stall, m.ui.sheet_kind])
	if at_stall < 25.0 or m.ui.sheet_kind != "market":
		bad += 1
	print("MARKET all well" if bad == 0 else "MARKET %d wrong" % bad)

## --check=crops: a paddy field goes from bare water through planting, growing and gold to the harvest, and the
## fruit of the chilli farm and the spice garden sets, ripens and is picked.
static func check_crops(m: Node) -> void:
	var g: Game = m.game
	var bad := 0
	var n := 9
	var told := []
	var last := ""
	for k in 101:
		var t := k / 100.0
		var up := 0
		var tall := 0.0
		var gold := 0.0
		var stub := 0
		for a in n:
			for c in n:
				var look: Array = Game.rice_look(t, a, c, n)
				var h: float = look[0]
				var col: Color = look[1]
				if h > 0.2:
					up += 1
					tall += h
					gold += 1.0 if col.r > col.g else 0.0
				elif h > 0.05:
					stub += 1
		var word := "bare"
		if up == 0 and stub > 0 and t < 0.5:
			word = "stubble going under"
		elif up > 0 and up < n * n and t < 0.5:
			word = "being planted"
		elif up == n * n and tall / up < 1.2 and gold == 0.0:
			word = "growing"
		elif up == n * n and gold < up:
			word = "tall and green" if gold == 0.0 else "turning gold"
		elif up == n * n:
			word = "gold"
		elif up > 0:
			word = "being cut"
		elif stub == n * n:
			word = "stubble"
		if word != last:
			told.append("%s from %.2f" % [word, t])
			last = word
	print("CROPS paddy: " + ", ".join(told))
	for want: String in ["being planted", "growing", "gold", "being cut", "stubble"]:
		var found := false
		for s: String in told:
			if s.begins_with(want):
				found = true
		if not found:
			print("bad: the paddy field never shows: " + want)
			bad += 1
	if Game.rice_look(0.0, 3, 3, n, true)[0] != 0.0:
		print("bad: an untended field is not empty")
		bad += 1
	for id: String in D.FRUIT:
		var b := g.find(id)
		if b == null:
			print("CROPS %s: none in this town" % id)
			bad += 1
			continue
		var row := []
		var spots: Array = Models.bare(id, b.lvl)[1]
		var whole := Sheet.tris(Models.mesh(id, b.lvl, 0))
		var bare := Sheet.tris(Models.bare(id, b.lvl)[0])
		var seen := {}
		for t: float in [0.0, 0.05, 0.3, 0.5, 0.75, 0.89, 0.95, 0.99]:
			b.prog = t
			b.rice_stage = -9
			g._update_fruit(b)   # (must run without a hitch; what it draws cannot be read back without a screen)
			var on := 0
			var red := 0
			var size := 0.0
			for k in spots.size():
				var look := Game.fruit_look(t, k, (spots[k] as Transform3D).origin.x / b.w())
				if look.x > 0.05:
					on += 1
					size += look.x
					if look.y > 0.6:
						red += 1
			row.append("%.2f: %d on, %d red, size %.2f" % [t, on, red, size / maxi(1, on)])
			seen[t] = [on, red]
		print("CROPS %s (level %d, %d fruit kept apart; its own mesh %d triangles without them, %d with): %s" % [id, b.lvl, spots.size(), bare, whole, "; ".join(row)])
		if spots.size() < 10 or bare >= whole or int(seen[0.05][0]) > 0 or int(seen[0.5][0]) < spots.size() or int(seen[0.5][1]) > 0 or int(seen[0.89][1]) < spots.size() / 2 or int(seen[0.95][0]) >= int(seen[0.89][0]) or int(seen[0.99][0]) > 0:
			print("bad: the fruit of %s does not go bare -> green -> red -> picked" % id)
			bad += 1
		b.prog = 0.0
	print("CROPS all well" if bad == 0 else "CROPS %d wrong" % bad)

## --check=nursery: the foresters replant felled ground and it is forest again far sooner than when left alone
## (run with --placed=semaian).
static func check_nursery(m: Node) -> void:
	var g: Game = m.game
	var b := g.find("semaian")
	var bad := 0
	if b == null:
		print("NURSERY wrong: no nursery was placed")
		return
	g.peace = true
	g.sky.raining = false
	g.sky.next_rain = 9999.0
	g.sky.t = 0.12
	g.sky.speed = 0.0
	# fell the standing trees nearest to it, as a camp would have
	var c := Vector2(b.i + 1.0, b.j + 1.0)
	var trees: Array = []
	for j in range(b.j - 10, b.j + 12):
		for i in range(b.i - 10, b.i + 12):
			if g.terrain.has_trunk(i, j) and Vector2(i + 0.5, j + 0.5).distance_to(c) < D.PLANT_RANGE - 1.0:
				trees.append(Vector2i(i, j))
	trees.sort_custom(func(p: Vector2i, q: Vector2i) -> bool: return Vector2(p).distance_to(c) < Vector2(q).distance_to(c))
	var felled: Array = []
	for t: Vector2i in trees:
		if felled.size() >= 6:
			break
		if g.tree_stand(t, 0).x >= 0 or felled.size() > 0:
			g._fell(t.x, t.y)
			g.cleared[t] = D.regrow_secs()
			felled.append(t)
	g.recompute()
	var far := Vector2i(-1, -1)   # and one out of reach, left to itself
	for j in Terrain.N:
		for i in Terrain.N:
			if far.x < 0 and g.terrain.has_trunk(i, j) and Vector2(i + 0.5, j + 0.5).distance_to(c) > D.PLANT_RANGE + 6.0 and g.tree_stand(Vector2i(i, j), 0).x >= 0:
				far = Vector2i(i, j)
	if far.x >= 0:
		g._fell(far.x, far.y)
		g.cleared[far] = D.regrow_secs()
	print("NURSERY at %d,%d with %d foresters; %d tiles felled within reach, one far away at %s; chips %s" % [b.i, b.j, b.workers, felled.size(), far, g.replant_rows(b).map(func(r: Dictionary) -> String: return r["text"])])
	if felled.size() < 3 or b.workers < 1:
		bad += 1
	var w := 0.0
	var first_plant := -1.0
	var all_planted := -1.0
	var all_grown := -1.0
	var seen := {}
	var most_planting := 0
	Engine.time_scale = 4.0
	while w < 420.0 and all_grown < 0.0:
		w += await _frame(m)
		var planting := 0
		for u in g.agents.folk:
			if u.work == b:
				seen[u.state] = true
				if u.state == "planting":
					planting += 1
					seen["anim:" + u.anim] = true
					if not g.cleared.has(u.tree) or Vector2(u.tree.x + 0.5, u.tree.y + 0.5).distance_to(u.pos) > 0.6:   # (the town's own camp has felled ground of its own)
						seen["astray"] = true
		most_planting = maxi(most_planting, planting)
		var np := 0
		var ng := 0
		for t: Vector2i in felled:
			if g.planted.has(t):
				np += 1
			if g.is_tree(t.x, t.y):
				ng += 1
		if first_plant < 0.0 and np + ng > 0:
			first_plant = w
		if all_planted < 0.0 and np + ng == felled.size():
			all_planted = w
		if ng == felled.size():
			all_grown = w
	Engine.time_scale = 1.0
	var anims: Array = []
	for k: String in seen:
		if k.begins_with("anim:"):
			anims.append(k.substr(5))
	anims.sort()
	print("NURSERY first clearing planted after %.0f s, all %d after %.0f s, all forest again after %.0f s (left alone: %.0f s); up to %d planting at once; seen while planting: %s" % [first_plant, felled.size(), all_planted, all_grown, D.regrow_secs(), most_planting, anims])
	if all_grown < 0.0 or all_grown > D.regrow_secs() * 0.6:
		print("bad: the replanted ground was not forest again in good time")
		bad += 1
	if seen.has("astray"):
		print("bad: a forester planted away from the clearing")
		bad += 1
	for a: String in ["plant", "water_plants", "carry"]:
		if not anims.has(a):
			print("bad: never seen while planting: " + a)
			bad += 1
	if far.x >= 0 and (g.is_tree(far.x, far.y) or g.planted.has(far)):
		print("bad: the clearing out of reach was planted too")
		bad += 1
	# with nothing left to plant they tend the seed beds, inside their own fence
	w = 0.0
	var yard := 0.0
	var out := 0.0
	Engine.time_scale = 4.0
	while w < 60.0:
		var dt: float = await _frame(m)
		w += dt
		for u in g.agents.folk:
			if u.work == b and u.state == "yard":
				yard += dt
				if u.pos.x < b.i - 0.2 or u.pos.x > b.i + 2.2 or u.pos.y < b.j - 0.2 or u.pos.y > b.j + 2.6:
					out += dt
	Engine.time_scale = 1.0
	print("NURSERY afterwards: %.0f forester-seconds at the seed beds, %.0f of them outside the fence; chips %s" % [yard, out, g.replant_rows(b).map(func(r: Dictionary) -> String: return r["text"])])
	if yard < 30.0 or out > 3.0:
		bad += 1
	# a save keeps the saplings
	g.cleared[felled[0]] = 40.0
	g.planted[felled[0]] = true
	g.terrain.fell(felled[0].x, felled[0].y)
	var list: Array = JSON.parse_string(JSON.stringify(g.clearings_save()))
	g.cleared.clear()
	g.planted.clear()
	g._set_cleared(g.clearings_load(list, 10.0))
	var kept: bool = g.planted.has(felled[0]) and absf(float(g.cleared.get(felled[0], 0.0)) - 30.0) < 1.5 and g.is_cleared(felled[0].x, felled[0].y)
	print("NURSERY a save keeps the saplings: %s" % kept)
	if not kept:
		bad += 1
	print("NURSERY all well" if bad == 0 else "NURSERY %d wrong" % bad)

## --check=when: asking after today's event says when it begins, counts down, and shows the scene only when there
## is one (run with --event=birth).
static func check_when(m: Node) -> void:
	var g: Game = m.game
	var f = g.fest
	var bad := 0
	g.peace = true
	g.sky.raining = false
	g.sky.next_rain = 9999.0
	g.sky.speed = 0.0
	var mid := Vector3(Terrain.N * 0.5, 0, Terrain.N * 0.5)
	var seen := {}
	g.sky.t = 0.05
	f._day = -1      # the day is planned afresh from this early hour (the game was started later in the day)
	for t: float in [0.05, 0.12, 0.3, 0.6, 0.8]:   # (the evenings have their own small scenes: the day is over after them)
		g.sky.t = t
		g.sky.speed = 1.0
		Engine.time_scale = 4.0
		var w := 0.0
		while w < (16.0 if t > 0.2 and t < 0.5 else (6.0 if t > 0.7 else 2.0)):
			w += await _frame(m)
		Engine.time_scale = 1.0
		var st: Array = f.status()
		var where: Vector3 = st[2]
		var on: Game.Bld = g.occ.get(Vector2i(floori(where.x), floori(where.z))) if where != Vector3.INF else null
		var people := 0
		if where != Vector3.INF:
			for u in g.agents.folk:
				if u.node.visible and Vector2(where.x, where.z).distance_to(u.pos) < 3.5:
					people += 1
		seen[st[0]] = true
		print("WHEN t=%.2f: %s, in %s; the camera %s; %d people within 3.5 tiles of it" % [g.sky.t, st[0], FestUI._clock(st[1]), ("stays" if where == Vector3.INF else "goes to %.1f, %.1f (%s)" % [where.x, where.z, on.id if on != null else "open ground"]), people])
		if st[0] == "soon" and (float(st[1]) <= 0.0 or float(st[1]) > 400.0):
			bad += 1
		if st[0] == "on" and people < 2:
			print("bad: the scene the camera goes to is empty")
			bad += 1
		if st[0] != "on" and where != Vector3.INF and on == null:
			print("bad: before or after the scene the camera goes to open ground")
			bad += 1
		m.ui.fui._look(6.5)
		var rows: Array = m.ui.fui._when()
		if rows.size() != 1:
			bad += 1
	if seen.size() != 3:
		print("bad: wanted soon, on and over; got %s" % str(seen.keys()))
		bad += 1
	print("WHEN all well" if bad == 0 else "WHEN %d wrong" % bad)

## --check=rest: every community has its own resting ground, and its last journey ends there (run with
## --placed=kubur,kubur_cina,kubur_india,kubur_kadazan,kubur_iban).
static func check_rest(m: Node) -> void:
	var g: Game = m.game
	var ev: Events = g.fest.events
	var bad := 0
	for c: String in D.COMM_INFO:
		var id: String = D.GRAVE_OF.get(c, "")
		var ok: bool = id != "" and D.B.has(id) and D.GRAVES.has(id) and L.T.has("b_" + id) and L.T.has("d_" + id) and D.ORDER.has(id) and D.B[id].get("rest", false)
		var tris := []
		for lvl in [1, 2, 3]:
			var mesh := Models.mesh(id, lvl, int(D.B[id].get("variant", 0))) if ok else null
			tris.append(Sheet.tris(mesh))
			ok = ok and mesh != null and int(tris[lvl - 1]) > 200
		var b := g.find(id)
		var where := "not built"
		if b != null:
			var to: Array = ev._ground(c)
			var v: Festival.Venue = to[0]
			var spot: Vector2 = to[1]
			var near: float = spot.distance_to(Vector2(b.i + b.w() * 0.5, b.j + b.d() * 0.5))
			ok = ok and v != null and v.b == b and near < 4.0
			ev.now = {"kind": "funeral", "comm": c, "home": "", "day": g.day}
			var n0 := ev.graves.size()
			var act := ev.rite()
			# (the grave lies inside the ground, at one of its places: there the Hindu rite is the one in the earth, also
			# where the ground stands by the water)
			var at_place := ev.place_of(ev.graves[-1], v) if v != null and ev.graves.size() > n0 else -1
			where = "the new grave %.1f tiles from its middle, inside the ground at its place %d" % [near, at_place + 1]
			ok = ok and act != null and ev.graves.size() == n0 + 1 and at_place >= 0 and not (c == "india" and (ev.burial == null or ev.burial.water))
			var vis := ev.visitors(c)
			ok = ok and vis != null
		print("REST %s: %s, triangles at the three levels %s; %s%s" % [c, id, tris, where, "" if ok else "  <- wrong"])
		if not ok or b == null:
			bad += 1
	ev.now = {}
	print("REST all well" if bad == 0 else "REST %d wrong" % bad)

## --check=night: after bedtime the tavern and the warung still have guests, and in the end everyone is in bed.
static func check_night(m: Node) -> void:
	var g: Game = m.game
	var a = g.agents
	var bad := 0
	g.sky.raining = false
	g.sky.next_rain = 9999.0
	g.peace = true
	g.raid_cd = 99999.0
	Prefs.quick_night = false
	for b in g.blds:
		if b.id == "kedai_tuak":
			b.stock["tuak"] = 16.0
	g.sky.t = 0.5
	g.sky.speed = 1.0
	Engine.time_scale = 5.0
	var owls := 0
	for u in a.folk:
		if (u.serial + g.day) % D.OWLS == 0:
			owls += 1
	var eve := {"kedai_tuak": 0, "warung": 0}     # most guests at once before bedtime
	var late := {"kedai_tuak": 0, "warung": 0}    # and after
	var who := {}
	var up_most := 0
	var cups := 0
	while g.sky.t >= 0.5 and g.sky.t < 0.9:
		await _frame(m)
		var night: bool = g.sky.t >= D.SLEEP_AT + 0.02
		var now := {"kedai_tuak": 0, "warung": 0}
		var up := 0
		for u in a.folk:
			if u.visit != null and now.has(u.visit.id) and u.state == "ev_at":
				now[u.visit.id] += 1
				if night:
					who[u.serial] = u.visit.id
					cups = maxi(cups, u.cups)
			if night and u.node.visible and u.work != null and not g.on_shift(u.work) or (night and u.node.visible and u.work == null):
				up += 1
		for k: String in now:
			if night:
				late[k] = maxi(late[k], now[k])
			else:
				eve[k] = maxi(eve[k], now[k])
		if g.sky.t > D.LATE_SHUT + 0.05:
			up_most = maxi(up_most, up)
	var at_door := 0.0   # (whoever is on their own steps just now is let in first: that takes a few seconds)
	while at_door < 12.0 and a.folk.any(func(u: Agents.Unit) -> bool: return u.state == "enter"):
		at_door += await _frame(m)
	var abed := 0
	var about := 0
	for u in a.folk:
		if u.state == "sleep":
			abed += 1
		elif u.work == null or not g.on_shift(u.work):
			about += 1
			print("  about: %s, state %s" % [u.kind, u.state])
	print("NIGHT of %d villagers %d have their turn to stay up; before bedtime up to %d at the tavern and %d at the warung; after it up to %d and %d (%d different people, %d cups at most each)" % [a.folk.size(), owls, eve["kedai_tuak"], eve["warung"], late["kedai_tuak"], late["warung"], who.size(), cups])
	print("NIGHT at t=%.2f: %d in bed, %d still about who have no night work; the most about after the tavern shut: %d" % [g.sky.t, abed, about, up_most])
	if g.find("kedai_tuak") != null and late["kedai_tuak"] == 0:
		print("bad: nobody at the tavern after bedtime")
		bad += 1
	if g.find("warung") != null and late["warung"] == 0:
		print("bad: nobody at the warung after bedtime")
		bad += 1
	if who.size() > owls + 9 or cups > D.CUPS_MAX:
		print("bad: more people up, or more cups, than there should be")
		bad += 1
	if about > 0:
		print("bad: somebody did not go to bed")
		bad += 1
	Engine.time_scale = 1.0
	print("NIGHT all well" if bad == 0 else "NIGHT %d wrong" % bad)

## --check=crowd: whoever is free and near a celebration comes over and stands round it (run with --event=wedding,
## or --event=funeral for the quiet kind).
static func check_crowd(m: Node) -> void:
	var g: Game = m.game
	var a = g.agents
	var cr = a.crowd
	var bad := 0
	g.sky.raining = false
	g.sky.next_rain = 9999.0
	g.peace = true
	var quiet: bool = str(g.fest.events.forced).begins_with("funeral")
	g.sky.t = 0.17 if quiet else 0.47
	g.sky.speed = 0.0
	Engine.time_scale = 3.0
	var t := 0.0
	var most := 0
	var kids := 0
	var front := 0
	var close := 0
	var away := 0
	var turned := 0
	var far := 0
	var merry := 0
	var frames := 0
	var seen_show := false
	while t < 100.0:
		t += await _frame(m)
		if cr.shows.is_empty():
			continue
		seen_show = true
		var lookers: Array[Agents.Unit] = []
		var kid_n := 0
		for u in a.folk:
			if u.state == "look" and not u.walking:
				lookers.append(u)
		for u in a.kin:
			if a.kith.watching(u) and u.state != "go":
				lookers.append(u)
				kid_n += 1
		most = maxi(most, lookers.size())
		kids = maxi(kids, kid_n)
		frames += 1
		for u in lookers:
			var s = cr.show(u.look)
			if s == null or s.moving:
				continue
			var d = u.pos - s.c
			if (d.x + d.y) * 0.70710678 / maxf(0.01, d.length()) > 0.45:
				front += 1
			if d.length() > s.r + 1.6:
				far += 1
			for q in s.marks:
				if q.distance_to(u.pos) < 0.3:
					close += 1
			var want := atan2(-d.x, -d.y)
			if absf(angle_difference(u.node.rotation.y, want)) > 0.9 and a.folk.has(u) and u.at - u.t0 > 2.0:
				turned += 1
			if u.anim in ["clap", "laugh", "wave"]:
				merry += 1
			for o in lookers:
				if o != u and o.pos.distance_to(u.pos) < 0.22:
					away += 1
	print("CROWD %s: a scene to watch: %s; up to %d onlookers at once (%d of them children or old people), %d came in all; frames with one before the scene %d, among the performers %d, on top of another %d, facing away %d, too far off %d; clapping, laughing or waving %d" % ["funeral" if quiet else "celebration", seen_show, most, kids, cr.came, front, close, away, turned, far, merry])
	if not seen_show or most < 2 or front > 0 or close > 0 or away > 0 or turned > frames / 20 or far > 0:
		print("bad: the onlookers")
		bad += 1
	if quiet and merry > 0:
		print("bad: merry-making at a funeral")
		bad += 1
	if not quiet and merry == 0:
		print("bad: nobody clapped")
		bad += 1
	# when it is over they go their way
	g.sky.t = 0.3 if quiet else 0.66
	g.sky.speed = 1.0
	t = 0.0
	while t < 30.0:
		t += await _frame(m)
	var left := 0
	for u in a.folk:
		if u.state == "look" or u.state == "look_go":
			left += 1
	print("CROWD afterwards: %d scenes, %d still standing there" % [cr.shows.size(), left])
	if left > 0:
		print("bad: onlookers left behind")
		bad += 1
	Engine.time_scale = 1.0
	print("CROWD all well" if bad == 0 else "CROWD %d wrong" % bad)

## --check=music: a track that comes back is the same object (a browser decodes a new one all over again and
## keeps both), and what a browser keeps decoded goes to the day's music first, the beds next, festivals last.
static func check_music(m: Node) -> void:
	var sfx: Sfx = m.sfx
	var bad := 0
	Prefs.music = true
	Prefs.sound = true
	sfx.start()
	var seen := {}     # path -> {instance id: true}
	var times := {}
	var order := ["day", "evening", "night", "fest_raya", "day", "evening", "night", "fest_raya", "day"]
	for id: String in order:
		sfx.set_music(id, 0.15)
		var t := 0.0
		var got := false
		while t < 6.0 and not got:
			t += await _frame(m)
			for tr: Sfx.Track in sfx._tracks:
				if tr.id == id and tr.state == 2 and tr.p != null and tr.p.playing:
					if not seen.has(tr.path):
						seen[tr.path] = {}
					seen[tr.path][tr.p.stream.get_instance_id()] = true
					times[tr.path] = int(times.get(tr.path, 0)) + 1
					got = true
		if not got:
			print("bad: the track %s never played" % id)
			bad += 1
		t = 0.0
		while t < 0.6:      # let the one before fade out and go
			t += await _frame(m)
	sfx.clear_music(0.2)
	var most := 0
	for path: String in seen:
		most = maxi(most, (seen[path] as Dictionary).size())
	print("SOUND %d tracks played %d times in all; the most different objects one track came back as: %d; tracks held at the end: %d" % [seen.size(), order.size(), most, sfx._tracks.size()])
	if seen.size() != 4 or most != 1:
		print("bad: a track came back as a new object")
		bad += 1
	# what a browser keeps: every order of arrival, three sizes of device
	var lens := {}
	for f: String in DirAccess.get_files_at(Sfx.DIR):
		var file := f.trim_suffix(".import").trim_suffix(".remap")
		if (file.begins_with("music_") or file.begins_with("fest_") or file.begins_with("amb_")) and file.ends_with(".ogg") and not lens.has(file):
			lens[file] = (load(Sfx.DIR + file) as AudioStream).get_length()
	var all := 0.0
	var beds := 0.0
	for f: String in lens:
		all += lens[f]
		if f.begins_with("amb_"):
			beds += lens[f]
	if beds > Sfx.BEDS_LEN:
		print("bad: the beds are %.0f s, more than is kept free for them" % beds)
		bad += 1
	var names: Array = lens.keys()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for dev: Array in [[0.0, false, "phone, memory unknown"], [4.0, false, "phone with 4 GB"], [8.0, false, "phone with 8 GB"], [0.0, true, "computer"]]:
		var worst_day := 0
		var worst_bed := 0
		var least := 999
		var most_s := 0.0
		for trial in 40:
			var sx := Sfx.new()
			sx._is_web = true
			sx.web_sample_budget = Sfx.web_budget(dev[0], dev[1])
			var o := names.duplicate()
			for k in range(o.size() - 1, 0, -1):     # shuffle
				var j := rng.randi_range(0, k)
				var tmp: String = o[k]
				o[k] = o[j]
				o[j] = tmp
			if trial == 0:    # the worst: every festival before anything else
				o.sort_custom(func(x: String, y: String) -> bool: return int(x.begins_with("fest_")) > int(y.begins_with("fest_")))
			var day_s := 0
			var bed_s := 0
			var kept := 0
			for f: String in o:
				var fits := sx._fits(Sfx.DIR + f, lens[f])
				if fits:
					sx._sampled += lens[f]
					kept += 1
				elif f in Sfx.DAILY:
					day_s += 1
				elif f.begins_with("amb_"):
					bed_s += 1
			worst_day = maxi(worst_day, day_s)
			worst_bed = maxi(worst_bed, bed_s)
			least = mini(least, kept)
			most_s = maxf(most_s, sx._sampled)
			sx.free()
		print("SOUND %s: of %d tracks and beds (%.0f s) at least %d kept decoded, at most %.0f s (%.0f MB); streamed at worst: %d of the day's music, %d beds" % [dev[2], names.size(), all, least, most_s, most_s * 0.35, worst_day, worst_bed])
		# every bed is kept wherever the device has room for the day's music and all of them; a phone that does
		# not say how much memory it has keeps the ones that come first
		var room: bool = Sfx.web_budget(dev[0], dev[1]) >= Sfx.DAILY.size() * Sfx.DAILY_LEN + Sfx.BEDS_LEN
		if worst_day > 0 or (room and worst_bed > 0):
			print("bad: the day's music or a bed was pushed into a stream")
			bad += 1
		if dev[1] and least != names.size():
			print("bad: a computer should keep everything")
			bad += 1
	print("SOUND all well" if bad == 0 else "SOUND %d wrong" % bad)

## --check=school: the teacher gives the lesson only while children sit before them.
static func check_school(m: Node) -> void:
	var g: Game = m.game
	var a = g.agents
	var bad := 0
	g.sky.raining = false
	g.sky.next_rain = 9999.0
	g.peace = true
	var sch: Game.Bld = g.find("sekolah")
	if sch == null:
		print("bad: no school in this town")
		print("SCHOOL 1 wrong")
		return
	var lesson := ["teach", "talk", "clap", "point", "listen"]
	Engine.time_scale = 4.0
	var res := []
	# the morning, when children come; then the afternoon, when they do not
	for part: Array in [[0.1, 150.0], [0.44, 150.0]]:
		g.sky.t = part[0]
		g.sky.speed = 0.0
		var t := 0.0
		var skip := 110.0 if part[0] > 0.3 else 0.0   # the last pupils of the morning may sit a while yet
		var taught := 0.0     # the teacher at the lesson, children there
		var empty := 0.0      # the teacher at the lesson, nobody there
		var other := 0.0      # the teacher at something else, nobody there
		var idle := 0.0       # children there, the teacher not at the lesson
		var most := 0
		var run := 0.0
		var worst := 0.0
		while t < part[1] + skip:
			var dt := await _frame(m)
			t += dt
			if t < skip:
				continue
			var n = g.agents.kith.pupils(sch)
			most = maxi(most, n)
			var teacher: Agents.Unit = null
			for u in a.folk:
				if u.work == sch and u.state == "work" and u.slot == 0 and u.beat != null:
					teacher = u
			if teacher == null:
				continue
			var at_it: bool = teacher.beat.need == "@pupil" and not teacher.walking
			if at_it and n > 0:
				taught += dt
			elif at_it:
				empty += dt
				run += dt
				worst = maxf(worst, run)
			elif n > 0:
				idle += dt
			else:
				other += dt
			if not (at_it and n == 0):
				run = 0.0
		res.append([taught, empty, other, idle, most, worst])
		print("SCHOOL t=%.2f: up to %d children at their mats; lesson with them %.0f s, lesson to nobody %.0f s (longest %.1f s), other work alone %.0f s, children waiting for the teacher %.0f s" % [part[0], most, taught, empty, worst, other, idle])
	if res[0][4] == 0 or res[0][0] < 20.0:
		print("bad: no lesson was held in the morning")
		bad += 1
	if res[0][5] > 4.0 or res[1][5] > 4.0:
		print("bad: the teacher taught an empty room")
		bad += 1
	if res[1][2] < 60.0:
		print("bad: the teacher found nothing else to do in the afternoon")
		bad += 1
	if lesson.is_empty():
		bad += 1
	Engine.time_scale = 1.0
	print("SCHOOL all well" if bad == 0 else "SCHOOL %d wrong" % bad)

## --check=door: going home by the door of the house at nightfall, and out by it in the morning.
static func check_door(m: Node) -> void:
	var g: Game = m.game
	var a = g.agents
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
	var a = g.agents
	var w: Walk = m.walk
	var hy = g.hayat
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
		var before = hy.key(v)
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
		# two nights go by with them in the player's hand, standing still: nothing of it is done by itself; then one on their own
		var day0 := g.day
		var nw: Dictionary = hy.now(x)
		var nw_was := nw.duplicate(true)
		nw["fate"] = true
		for k in 2:
			g.day += 1
			hy._advance(x, hy.life(x))
		var stood := int(hy.tasks(x)[0][1]) if not hy.tasks(x).is_empty() else -1
		nw["held"] = 0
		x.led = false
		hy._advance(x, hy.life(x))
		var alone := int(hy.tasks(x)[0][1]) if not hy.tasks(x).is_empty() else -1
		print("LIFE %s stood still in the player's hand for two nights: %d of %d greetings; left alone as long: %d, and the card says so: %s" % [a.name_of(x), stood, need, alone, hy.by_self(x)])
		if stood != 0 or alone < 1 or not hy.by_self(x):
			print("bad: a promise goes on by itself while the player has them by the hand, or nobody is told that it did")
			bad += 1
		x.led = true
		g.day = day0
		hy.life(x)["now"] = nw_was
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
			var st = hy.stage(c)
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
	var a = g.agents
	var w: Walk = m.walk
	var hy = g.hayat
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
			var y = hy.years(c)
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
		var name = a.name_of(kid)
		var before := g.pop
		hy._ages()
		var grown = a.by_pid(pid)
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
	while t0 < 4.0 or (old.age != 2 and old.rite != "" and t0 < 40.0):   # (in the middle of a custom or a bow: they look it when that is over)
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
		var mate = a.by_pid(x.wed)
		var name = a.name_of(x)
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
		var name = a.name_of(prey)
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
		var before = hy.gone.size()
		while t0 < 20.0 and a.by_pid(pid) != null and hy.gone.size() == before:   # (it may as well take whoever stands beside them)
			tiger.pos = prey.pos + Vector2(0.3, 0.2)
			tiger.cd = 0.0
			t0 += await _frame(m)
		print("FATE a tiger beside %s: %s after %.1f s; told %s" % [name, "dead" if a.by_pid(pid) == null else "alive", t0, hy.died_text(hy.gone[-1])])
		if hy.gone.size() == before or str(hy.gone[-1]["cause"]) != "tiger" or tiger.prey or told.is_empty():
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
			var all = hy.died_text(rec) + str(hy.told_life(rec)) + str(hy.marks_of(rec, 99)) + str(hy.turns_of(rec)) + str(hy.road_of(rec["path"], str(rec["tok"])))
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
	var n_gone = hy.gone.size()
	hy.load_from(JSON.parse_string(s1))
	var s2 := JSON.stringify(hy.save())
	if s1 != s2 or hy.gone.size() != n_gone or n_gone < 5:
		print("bad: a save does not keep the lives that are over (%d and %d letters, %d lives)" % [s1.length(), s2.length(), hy.gone.size()])
		bad += 1
	var older: Dictionary = JSON.parse_string(s1)
	older["year"] = Hayat.YEAR_DAYS * 3   # (a save from when a year was three times as long)
	var somebody: Agents.Unit = a.folk[0]
	var age_was = hy.years(somebody)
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

## Out on the water (Boating): a berth one can walk to, the boat keeps to the water wherever it is steered, gets to every
## reach of it, under the bridges too; fishing from it, stepping ashore, and nobody left behind on a far bank.
static func check_sail(m: Node) -> void:
	var g: Game = m.game
	var a = g.agents
	var w: Walk = m.walk
	var bt = w.boat
	var bad := PackedStringArray()
	Anim.ready()
	for n in 4:
		await _frame(m)
	var u: Agents.Unit = null
	for f in a.folk:
		if w.can_walk(f) and f.age == 1 and f.node.visible:
			u = f
			break
	if bt.pos == Vector2.INF:
		print("bad: no berth for the boat at %s" % Terrain.site()["id"])
		return
	if not bt.home_side(bt.bank(bt.pos)):
		bad.append("one cannot walk to the berth")
	var took := Time.get_ticks_usec()
	bt.lay()
	print("SAIL (%.0f ms to find a berth)" % ((Time.get_ticks_usec() - took) / 1000.0))
	for t: Vector2i in g.terrain.bridge:   # (on foot, over the bridges)
		if w.stand(Vector2(t.x + 0.5, t.y + 0.5), 0.0) < 0.0:
			bad.append("nobody can walk over the bridge at %s" % str(t))
			break
	w.open(u)
	w.walk()
	u.pos = bt.bank(bt.pos)
	u.lift = 0.0
	var begin := u.pos
	w._acts_key = "-"
	for n in 3:
		await _frame(m)
	var words := func() -> Array:
		return w.acts.get_children().map(func(b: Button) -> String: return b.text)
	if not words.call().has(L.t("act_boat")):
		bad.append("no boat is offered at its berth: " + str(words.call()))
	w._do("boat")
	var go := func(way: Vector2, secs: float) -> void:   # steered so, without waiting for the clock
		w._joy_v = Vector2(way.x - way.y, way.x + way.y) * 0.70711
		var n := int(secs / 0.05)
		for k in n:
			w._drive(u, 0.05)
			bt.frame(0.05)
			a._place(u)
			if bt._hop > 0.0 or not bt.on:
				continue
			for e: float in [0.0, Boating.TIP, -Boating.TIP]:
				var p = bt.pos + Boating._dir(bt.yaw) * e
				if Terrain.water_dist(p.x, p.y) > (-0.2 if e == 0.0 else 0.02) or not bt._open(p):
					if bad.size() < 12:
						bad.append("the boat is aground at %s (%.2f)" % [str(p), Terrain.water_dist(p.x, p.y)])
	go.call(Vector2.ZERO, 1.0)
	if not bt.on or u.pos.distance_to(bt.pos) > 0.4 or absf(u.node.position.y - Terrain.WATER_Y) > 0.15:
		bad.append("not aboard: %s, boat %s, height %.2f" % [str(u.pos), str(bt.pos), u.node.position.y])
	# ---- every reach of the water, by the shortest way over it ----
	var n := Terrain.N
	var clear := func(q: Vector2i) -> bool:
		var c := Vector2(q.x + 0.5, q.y + 0.5)
		return bt.floats(c) and g.terrain.snags.all(func(s: Vector3) -> bool: return c.distance_to(Vector2(s.x, s.y)) > s.z + 0.6)
	var from := {}
	var start = a._tile(bt.pos)
	from[start] = start
	var line: Array[Vector2i] = [start]
	var i := 0
	while i < line.size():
		var c := line[i]
		i += 1
		for d: Vector2i in Game.SIDES:
			var q := c + d
			if not from.has(q) and clear.call(q):
				from[q] = c
				line.append(q)
	var big := line.size()
	var all := 0
	for k in n * n:
		all += 1 if clear.call(Vector2i(k % n, k / n)) else 0
	var clock := Time.get_ticks_msec()
	var goals: Array[Vector2i] = [line[-1], line[line.size() / 2]]
	var there := 0
	for goal in goals:
		var path: Array[Vector2i] = []
		var at := goal
		# (from where the boat is now: back to the berth and out again would do, but the short way is searched anew)
		from.clear()
		start = a._tile(bt.pos)
		from[start] = start
		line = [start]
		i = 0
		while i < line.size() and not from.has(goal):
			var c := line[i]
			i += 1
			for d: Vector2i in Game.SIDES:
				var q := c + d
				if not from.has(q) and clear.call(q):
					from[q] = c
					line.append(q)
		if not from.has(goal):
			bad.append("no way over the water from %s to %s" % [str(start), str(goal)])
			continue
		while at != start:
			path.push_front(at)
			at = from[at]
		if there == 0 and not bt.sail:
			w._do("sail")
		var secs := 0.0
		for k in path.size():
			var to := Vector2(path[k].x + 0.5, path[k].y + 0.5)
			var t0 := 0.0
			while bt.pos.distance_to(to) > 0.75 and t0 < 8.0:
				go.call((to - bt.pos).normalized() * (1.0 if k < path.size() - 1 else 0.5), 0.1)
				t0 += 0.1
			secs += t0
			if t0 >= 8.0:
				bad.append("stuck at %s on the way to %s (heading %.1f, under a bridge %.1f)" % [str(bt.pos), str(to), bt.yaw, bt._bridge(bt.pos)])
				break
		if bt.pos.distance_to(Vector2(goal.x + 0.5, goal.y + 0.5)) < 1.2:
			there += 1
		print("SAIL %s: %d tiles in %.0f s, %.1f a second" % [Terrain.site()["id"], path.size(), secs, path.size() / maxf(secs, 0.1)])
	if there < goals.size():
		bad.append("only %d of %d far waters reached" % [there, goals.size()])
	print("SAIL (%d ms for the way)" % (Time.get_ticks_msec() - clock))
	clock = Time.get_ticks_msec()
	# ---- steered anyhow: it never leaves the water ----
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for k in 120:
		go.call(Vector2.from_angle(rng.randf() * TAU), rng.randf_range(0.4, 2.0))
	print("SAIL (%d ms steered anyhow)" % (Time.get_ticks_msec() - clock))
	# ---- fishing from it ----
	go.call(Vector2.ZERO, 5.0)
	if bt.vel > 0.01:
		bad.append("the boat never comes to rest")
	w._acts_key = "-"
	await _frame(m)
	await _frame(m)
	if not words.call().has(L.t("act_cast")):
		bad.append("no fishing from the boat: " + str(words.call()))
	else:
		w._do("cast")
		go.call(Vector2.ZERO, 0.6)
		if w.act != "fish" or not bt.on or u.anim != "angle" or u.aboard != true:
			bad.append("fishing from the boat: act '%s', '%s'" % [w.act, u.anim])
		go.call(Vector2.RIGHT, 0.6)
		if w.act != "" or not bt.on:
			bad.append("the stick does not bring the line in")
	# ---- ashore, at the first bank ----
	var landed := false
	for k in 400:
		if bt.can_land():
			w._do("land")
			go.call(Vector2.ZERO, 1.0)
			landed = not bt.on and not u.aboard and w.stand(u.pos, u.lift) >= 0.0
			break
		var c = bt.pos
		go.call(Vector2.from_angle(rng.randf() * TAU) if k % 6 == 5 else -bt._off(c), 0.5)
	if not landed:
		bad.append("no way ashore from %s" % str(bt.pos))
	else:
		u.pos = bt.bank(bt.pos)
		if not bt.can_board():
			bad.append("the boat did not stay where one got out")
		# ---- let go of on the water: home again ----
		w._do("boat")
		go.call(Vector2.ZERO, 0.8)
		go.call(bt._off(bt.pos), 3.0)
	w.leave()
	await _frame(m)
	if bt.on or u.aboard or u.led or not bt.home_side(u.pos) or bt.pos == Vector2.INF:
		bad.append("left on the water: %s, boat %s" % [str(u.pos), str(bt.pos)])
	# ---- a festival calls while one is out; and somebody who is gone ----
	w.open(u)
	w.walk()
	u.pos = bt.bank(bt.pos)
	w._do("boat")
	go.call(Vector2.ZERO, 0.8)
	go.call(bt._off(bt.pos), 2.0)
	if not bt.on:
		bad.append("no second trip")
	u.director = g.works
	await _frame(m)
	await _frame(m)
	u.director = null
	if bt.on or u.aboard or w.mode == "walk" or not bt.home_side(u.pos):
		bad.append("the festival's call leaves them on the water: aboard %s %s, mode '%s', at %s" % [bt.on, u.aboard, w.mode, str(u.pos)])
	w.close()
	await _frame(m)
	var out := func(at: Vector2) -> void:   # on foot there, in the player's hand
		w.open(u)
		w.walk()
		u.pos = at
		u.lift = 0.0
	# ---- let go of, or called away, in the middle of a bridge: they stay where they are ----
	var mid := []
	for t: Vector2i in g.terrain.bridge:
		if g.reachable(t.x, t.y) and Game.SIDES.all(func(d: Vector2i) -> bool: return g.terrain.tile(t.x + d.x, t.y + d.y) == Terrain.WATER):
			mid.append(Vector2(t.x + 0.5, t.y + 0.5))
	for at: Vector2 in mid:
		out.call(at)
		w.leave()
		if u.pos != at:
			bad.append("let go of on the bridge at %s, they are at %s" % [str(at), str(u.pos)])
		w.close()
	for at: Vector2 in [begin] + mid.slice(0, 1):
		out.call(at)
		u.director = g.works
		await _frame(m)
		await _frame(m)
		if u.pos != at or u.director != g.works or w.mode == "walk":
			bad.append("called away at %s on the home side, they are at %s, mode '%s'" % [str(at), str(u.pos), w.mode])
		u.director = null
		w.close()
		await _frame(m)
	# ---- a festival calls while one is ashore on a far bank: home first, then to their part ----
	var decks := g.terrain.bridge.duplicate()
	var far := Vector2.INF
	for cut in 2:
		if cut == 1:   # (no bank here is cut off: without its bridges one is)
			g.terrain.bridge.clear()
			g._reach_old = true
		for k in n * n:
			if bt.water_size(Vector2i(k % n, k / n)) >= Boating.BIG:
				var s = bt.bank(Vector2(k % n + 0.5, k / n + 0.5))
				if s != Vector2.INF and not bt.home_side(s):
					far = s
					break
		if far != Vector2.INF or decks.is_empty():
			break
	if far != Vector2.INF:
		bt.lay()
		out.call(far)
		var f = g.fest
		f.run(FestActs.scene(f, f.hall(), [], [FestActs.m(1.0, 1.0, 0.0, "idle", {"u": u})]), "sail")
		for k in 4:
			await _frame(m)
		var part: Festival.Part = null
		for p: Festival.Part in f.act("sail").parts:
			if p.u == u:
				part = p
		print("SAIL called away on the far bank at %s%s: at %s, on their way by %s" % [str(far), "" if g.terrain.bridge.size() == decks.size() else " (bridges away)", str(u.pos), str(u.path.slice(0, 2))])
		if not bt.home_side(u.pos) or w.mode == "walk":
			bad.append("the festival's call leaves them on the far bank: at %s, mode '%s'" % [str(u.pos), w.mode])
		if u.director != f or part == null or part.mode != Festival.GO or u.path.is_empty() or u.path[0].distance_to(u.pos) > 2.5:
			bad.append("brought home from the far bank, they have lost their part or the way to it")
		f.end("sail")
		w.close()
	else:
		print("SAIL no far bank here")
	g.terrain.bridge.merge(decks)
	g._reach_old = true
	print("SAIL %s: %d of %d tiles of water, %d stones, %d rocks, berth %.0f tiles from the palace" % [Terrain.site()["id"], big, all, g.terrain.stones.size(), g.terrain.snags.size(), begin.distance_to(g.door(g.find("istana")))])
	# ---- a harbour pulled down with a trading ship lying at it ----
	var quay := g.find("pelabuhan")
	if quay == null:
		print("SAIL no harbour here")
	else:
		g.ship = {"kind": "junk", "from": "ming", "t": 20.0, "docked": true, "deals": []}
		a.ship_arrive("junk", quay)
		a.ship_state = "docked"
		while g.find("pelabuhan") != null:
			g.demolish(g.find("pelabuhan"))
		for k in 60:
			g._ship_tick(0.2)
			a._ship(0.2)
		if not g.ship.is_empty() or a.ship_node != null:
			bad.append("the harbour is gone and the ship lies there still")
	for t in bad:
		print("bad: " + t)
	print("SAIL all well" if bad.is_empty() else "SAIL %d things wrong" % bad.size())

## Catching and finding (--check=finds): the table of kinds, their pictures and their words; what lies about each day;
## picking up, creeping up on the shy ones, a line in the water from the wait to the catch; the book and the save.
## Best with --demo=city, and worth a run with --site=2 (no river) and --site=4 (no pond).
static func check_finds(m: Node) -> void:
	var g: Game = m.game
	var a = g.agents
	var w: Walk = m.walk
	var fi = g.finds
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
				var k = fi._roll(water, rng, true)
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
		var gr = fi.ground(s["p"])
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
		var fled = fi.startle(u, 1.0)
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
			var wa = fi.water_at(p, Vector2.DOWN)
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
		w._joy_v = Vector2.ZERO   # (the stick is let go at once: Walk itself only sees to that in its next frame, a step too late when the frame was a long one)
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
	var was_picked = fi.picked.size()
	fi.load_from(JSON.parse_string(saved))
	var same = fi.got.size() == was_got.size()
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

## --check=yards: the pieces of the five communities. Those the player places (ModelsShrine: a shrine, a drum, an altar,
## a memorial) are whole and stand on their own tile; the small one beside every house is that of the people who live
## there, and follows them when they change. Best with --demo=city.
static func check_yards(m: Node) -> void:
	var g: Game = m.game
	var a = g.agents
	var bad := PackedStringArray()
	# ---- the pieces the player places ----
	var placed := ["datuk_kong", "beduk", "kuil_kecil", "sininggazanak", "pandong"]
	for id: String in placed:
		if not D.B.has(id) or not D.is_decor(id) or not D.ORDER.has(id) or not ModelsDecor.CATALOGUE.has(id):
			bad.append("%s is not a decoration the player can place" % id)
			continue
		for key: String in ["b_" + id, "d_" + id]:
			if not L.T.has(key) or (L.T[key] as Array).size() != 3 or (L.T[key] as Array).has(""):
				bad.append("no text %s in three languages" % key)
		var mesh := Models.mesh(id, 1, 0)
		var box := mesh.get_aabb()
		var n := Sheet.tris(mesh)
		if n < 300 or n != int(ModelsDecor.CATALOGUE[id]["tris"]):
			bad.append("%s has %d triangles, the catalogue says %d" % [id, n, int(ModelsDecor.CATALOGUE[id]["tris"])])
		if box.position.x < -0.08 or box.position.z < -0.08 or box.end.x > 1.08 or box.end.z > 1.08 or box.position.y < -0.02 or box.size.y < 0.4:
			bad.append("%s does not stand on its own tile: %s" % [id, str(box)])
	# ---- the small pieces ----
	for c: String in D.COMM:
		var mesh := Models.mesh("sisi_" + c)
		var box := mesh.get_aabb()
		if Sheet.tris(mesh) < 100 or absf(box.position.x) > 0.3 or absf(box.end.x) > 0.3 or absf(box.position.z) > 0.3 or absf(box.end.z) > 0.3 or box.end.y > 0.85 or box.position.y < -0.02:
			bad.append("the piece of %s is not a small thing on the ground: %d triangles, %s" % [c, Sheet.tris(mesh), str(box)])
	# every piece beside every shape of house, whoever happens to live in this town (a finger's breadth over the edge is nothing)
	for e: Array in [["rumah", ModelsShrine.YARD_AT[0]], ["rumah", ModelsShrine.YARD_AT[1]], ["rumah", ModelsShrine.YARD_AT[2]], ["rumah_panjang", ModelsShrine.YARD_LONG]]:
		var ground := Rect2(Vector2.ZERO, Vector2(D.size(e[0]))).grow_individual(0.0, 0.0, 0.04, 0.04)
		for c: String in D.COMM:
			var box := Models.mesh("sisi_" + c).get_aabb()
			var foot := Rect2(Vector2(box.position.x, box.position.z) + e[1], Vector2(box.size.x, box.size.z))
			if not ground.encloses(foot):
				bad.append("the piece of %s would stand off the ground of a %s: %s" % [c, e[0], str(foot)])
	# ---- beside the houses ----
	for k in 3:
		await _frame(m)
	g.yards()
	var seen := {}
	var homes: Array = []
	for b in g.blds:
		if b.id != "rumah" and b.id != "rumah_panjang":
			if b.node != null and b.node.get_node_or_null("yard") != null:
				bad.append("a piece stands beside %s, which is no house" % b.id)
			continue
		var here := {}
		for u in a.folk:
			if u.home == b:
				here[u.comm] = int(here.get(u.comm, 0)) + 1
		var most := 0
		for c: String in here:
			most = maxi(most, int(here[c]))
		var got := g.yard_of(b)
		if here.is_empty() != (got == ""):
			bad.append("a house with %d people has the piece '%s'" % [here.size(), got])
		elif got != "" and int(here.get(got, 0)) != most:
			bad.append("the piece of %s beside a house of %s" % [got, str(here)])
		if got != "":
			seen[got] = true
			homes.append(b)
			var piece := b.node.get_node("yard") as MeshInstance3D
			var box := piece.mesh.get_aabb()
			box.position += piece.position
			if box.position.x < 0.0 or box.position.z < 0.0 or box.end.x > b.plan().x + 0.04 or box.end.z > b.plan().y + 0.04:   # (a finger's breadth over the edge is nothing)
				bad.append("the piece of a %s stands off its ground: %s" % [b.id, str(box)])
	print("YARDS %d houses with a piece, of %s" % [homes.size(), str(seen.keys())])
	if homes.is_empty():
		bad.append("no house with people in it")
	else:
		# the household changes: the piece follows; the house is built anew: it is back; nobody left: gone
		var b: Game.Bld = homes[0]
		var was := g.yard_of(b)
		var other: String = D.COMM[(D.COMM.find(was) + 1) % D.COMM.size()]
		var folk: Array = []
		for u in a.folk:
			if u.home == b:
				folk.append([u, u.comm])
				g.comm[u.comm] = int(g.comm[u.comm]) - 1   # (the kampung's count of each community says the same: a recount in the frames below then leaves them be)
				g.comm[other] = int(g.comm.get(other, 0)) + 1
				u.comm = other
		g.yards()
		if g.yard_of(b) != other:
			bad.append("the people changed to %s, the piece is still '%s'" % [other, g.yard_of(b)])
		g._make_node(b)
		if g.yard_of(b) != "":
			bad.append("a piece on a house that was only just built anew")
		for k in 3:
			await _frame(m)
		g.yards()
		if g.yard_of(b) != other or b.node.find_children("yard*", "", false, false).size() != 1:
			bad.append("built anew: the piece is '%s'" % g.yard_of(b))
		for e: Array in folk:
			(e[0] as Agents.Unit).home = null
		g.yards()
		if g.yard_of(b) != "":
			bad.append("nobody lives there, the piece stays")
		for e: Array in folk:
			(e[0] as Agents.Unit).home = b
			(e[0] as Agents.Unit).comm = e[1]
			g.comm[other] = int(g.comm[other]) - 1
			g.comm[e[1]] = int(g.comm[e[1]]) + 1
		g.yards()
		if g.yard_of(b) != was:
			bad.append("back as they were: '%s', not '%s'" % [g.yard_of(b), was])
		var text := g.save_text()
		if text.contains("sisi_"):
			bad.append("the pieces are in the save")
	for x in bad:
		print("bad: ", x)
	print("YARDS all well" if bad.is_empty() else "YARDS %d things wrong" % bad.size())

## What a hand feels (--check=feel): placing, finishing, raising and gathering each give a bounce that leaves everything as it
## was, dust, one sound and one buzz; not off the screen, not in a storm, and no buzz once it is switched off.
static func check_feel(m: Node) -> void:
	var g: Game = m.game
	var ui: UI = m.ui
	var f: Feel = m.feel
	var bad := PackedStringArray()
	var ok := func(what: String, yes: bool) -> void:
		print("  %s %s" % ["ok " if yes else "BAD", what])
		if not yes:
			bad.append(what)
	var rich := func() -> void:
		for r: String in g.res:
			g.res[r] = 3000.0
	var calm := func() -> void:   # until all is still, and the next thing may be felt again
		await m.get_tree().create_timer(1.1, true, false, true).timeout
	var look := func(b: Game.Bld) -> void:
		m.rig._has_goal = false
		m.rig.target = b.center()
		m.rig.zoom = 9.0
		m.rig.refresh()
	Prefs.low = false
	Prefs.buzz = true
	g.peace = true
	g.cap = 9999
	Engine.time_scale = 1.0
	rich.call()
	# ---- an ornament, put down as the player does ----
	await calm.call()
	var n := Feel.buzzed
	var puffs := f.dusted
	look.call(g.find("istana"))
	ui.start_place("pelita")
	var at := Vector2i(int(ui.placing["i"]), int(ui.placing["j"]))
	ui.confirm_place()
	ui.cancel_place()
	var b: Game.Bld = g.occ.get(at)
	ok.call("an ornament bounces", b != null and f.bouncing(b))
	ok.call("a puff of dust and one light buzz", f.dusted == puffs + 1 and Feel.buzzed == n + 1 and Feel.buzz_ms == Feel.BUZZ_LIGHT)
	# ---- a path, a fence and a house bounce about the middle of their own foot, and stand as before afterwards ----
	for id: String in ["rumah", "sawah", "jalan", "kedai"]:
		b = g.find(id)
		if b == null:
			continue
		look.call(b)
		await calm.call()
		var rest := b.node.transform
		var foot := Vector3(b.plan().x * 0.5, 0, b.plan().y * 0.5)
		var tiles := g.occ.duplicate()
		var door := g.door(b)
		g.stirred.emit(b)
		var most := 0.0
		var moved := 0.0
		var took := 0.0   # by the clock of the bounce, which counts no frame longer than 50 ms (Feel._process): a busy machine takes longer
		var was := Luck.usec()
		while f.bouncing(b) and took < 5000.0:
			most = maxf(most, (b.node.transform.basis.get_scale() - Vector3.ONE).length())
			moved = maxf(moved, (b.node.transform * foot).distance_to(rest * foot))
			await _frame(m)
			var now := Luck.usec()
			took += minf((now - was) * 0.001, 50.0)
			was = now
		ok.call("%s gives (%.2f) and settles in %d ms" % [id, most, took], most > 0.05 and most < 0.3 and took > 400.0 and took < 700.0)
		ok.call("%s: its middle stays (%.4f), and it stands exactly as before" % [id, moved], moved < 0.001 and b.node.transform == rest)
		ok.call("%s: tiles and door untouched" % id, g.occ == tiles and g.door(b) == door)
	# ---- a house: put down, then finished by the villagers, then raised ----
	await calm.call()
	rich.call()
	g.agents.kith.clear()
	ui.start_place("rumah")
	at = Vector2i(int(ui.placing["i"]), int(ui.placing["j"]))
	n = Feel.buzzed
	ui.confirm_place()
	b = g.occ.get(at)
	ok.call("a house put down buzzes once", b != null and g.works.is_site(b) and Feel.buzzed == n + 1 and Feel.buzz_ms == Feel.BUZZ)
	var plan := "%s%d/%d" % [b.id, b.lvl, b.variant]
	Solid._all.erase(plan)   # (the first of its kind: nobody has walked up to one yet)
	m.walk.stand(Vector2(b.i + b.w() * 0.5, b.j + b.d() * 0.5), 0.0)
	ok.call("and can be walked up to while it is being built", b.mesh == null and Solid._all.has(plan))
	for step: String in ["finished", "raised"]:
		if step == "raised":
			g.pop = maxi(g.pop, 30)
			rich.call()
			ok.call("the raising begins", g.upgrade(b))
		await calm.call()
		look.call(b)
		n = Feel.buzzed
		puffs = f.dusted
		var heard := f.done
		var t := 0.0
		Engine.time_scale = 3.0
		while g.works.busy(b) and t < 120.0:
			t += await _frame(m)
		Engine.time_scale = 1.0
		ok.call("a house %s after %.0f s: it bounces, with dust, a sound and a buzz" % [step, t], f.bouncing(b) and f.done == heard + 1 and Feel.buzzed == n + 1 and Feel.buzz_ms == Feel.BUZZ_DONE and f.dusted == puffs + 1)
	# ---- no storm ----
	await calm.call()
	n = Feel.buzzed
	puffs = f.dusted
	var heard := f.done
	m.rig.zoom = 60.0
	m.rig.target = Vector3(Terrain.N * 0.5, 0, Terrain.N * 0.5)
	m.rig.refresh()
	for o: Game.Bld in g.blds:
		g.stirred.emit(o)
		g.finished.emit(o)
	ok.call("%d finished at once: %d bounce, %d puffs, %d sounds, %d buzzes" % [g.blds.size(), f._bounces.size(), f.dusted - puffs, f.done - heard, Feel.buzzed - n],
		g.blds.size() > 40 and f._bounces.size() == Feel.MOST_BOUNCE and f.dusted - puffs == Feel.MOST_DUST and f.done == heard + 1 and Feel.buzzed == n + 1)
	await calm.call()
	ok.call("all is still again", f._bounces.is_empty() and not f.is_processing())
	# ---- nor out of the picture, at great speed, or while a save is read ----
	b = g.find("istana")
	n = Feel.buzzed
	heard = f.done
	look.call(b)
	m.rig.target = b.center() + Vector3(30.0 if b.i < Terrain.N / 2 else -30.0, 0, 0)
	m.rig.refresh()
	g.finished.emit(b)
	ok.call("out of the picture: nothing", not f.bouncing(b) and f.done == heard and Feel.buzzed == n)
	look.call(b)
	Engine.time_scale = 10.0
	g.finished.emit(b)
	Engine.time_scale = 1.0
	g.loading = true
	g.finished.emit(b)
	g.loading = false
	ok.call("running fast, or reading a save: nothing", not f.bouncing(b) and f.done == heard and Feel.buzzed == n)
	# ---- what is gathered ----
	await calm.call()
	rich.call()
	n = Feel.buzzed
	g.quest = 0
	g.quest_ok = true
	g.claim_quest()
	ok.call("a reward: the palace hops, goods jump out, a light buzz", f.bouncing(b) and f._pips.size() > 0 and Feel.buzzed == n + 1 and Feel.buzz_ms == Feel.BUZZ_LIGHT)
	await calm.call()
	ok.call("nothing is left in the air", f._pips.is_empty())
	var u: Agents.Unit = g.agents.folk[0]
	for c: Agents.Unit in g.agents.folk:   # the first of them who can be walked as: not one who lies ill, plays in the water or has a part in a feast just now
		if m.walk.can_walk(c):
			u = c
			break
	m.walk.open(u)
	m.walk.walk()
	g.sky.t = 0.2
	var got := false
	for i in g.finds.spots.size():
		if g.finds.there(i) and g.finds.spots[i]["node"] != null:
			u.pos = (g.finds.spots[i]["p"] as Vector2) + Vector2(0.3, 0.0)
			u.lift = 0.0
			for k in 60:   # (the camera comes along)
				await _frame(m)
			n = Feel.buzzed
			m.walk._do("pick")
			var t := 0.0
			while m.walk.act == "pick" and t < 8.0:
				t += await _frame(m)
			got = f._hops.size() == 1 and Feel.buzzed == n + 1 and g.finds.spots[i]["node"] == null
			break
	ok.call("a thing from the ground hops into the hand", got)
	await calm.call()
	ok.call("and is gone", f._hops.is_empty() and f.get_children().filter(func(c: Node) -> bool: return c.has_meta(&"air")).is_empty())
	m.walk.close()
	# ---- its own luck ----
	look.call(b)
	seed(99)
	var luck := randi()
	seed(99)
	f._stir(b)
	f._puff(b, false)
	f._spill(b.center(), {"emas": 5})
	ok.call("the game's luck is not touched", randi() == luck)
	# ---- Saver, and the switch in Settings ----
	await calm.call()
	Prefs.low = true
	puffs = f.dusted
	g.finished.emit(b)
	g.gathered.emit(b.center(), {"emas": 5}, b)
	ok.call("Saver: the bounce alone", f.bouncing(b) and f.dusted == puffs and f._pips.is_empty())
	Prefs.low = false
	for w: String in ["buzz"]:
		ok.call("words in three languages", L.T.has(w) and (L.T[w] as Array).size() == 3 and not (L.T[w] as Array).has(""))
	Feel.as_phone = 0
	ui.open_settings()
	ok.call("no such switch on a computer", ui.sheet_body.find_children("*", "Button", true, false).all(func(c: Button) -> bool: return not c.text.begins_with(L.t("buzz"))))
	Feel.as_phone = 1
	ui.open_settings()
	var tile: Button = null
	for c in ui.sheet_body.find_children("*", "Button", true, false):
		if (c as Button).text.begins_with(L.t("buzz")):
			tile = c
	ok.call("a switch in Settings, on at first", tile != null and tile.text.ends_with(L.t("on")))
	if tile != null:
		tile.pressed.emit()
	ok.call("switched off", not Prefs.buzz)
	await calm.call()
	n = Feel.buzzed
	g.finished.emit(b)
	ok.call("no buzz then, and all the rest", Feel.buzzed == n and f.bouncing(b))
	Prefs.buzz = true
	Prefs.load_all()
	ok.call("and remembered", not Prefs.buzz)
	Prefs.buzz = true
	Prefs.save_all()
	var cfg := FileAccess.get_file_as_string("res://export_presets.cfg")
	ok.call("Android is asked for leave to buzz", cfg.contains("permissions/vibrate=true"))
	for w in bad:
		print("bad: ", w)
	print("FEEL %s" % ("all well" if bad.is_empty() else "%d faults" % bad.size()))

## --check=help: walk mode — the villager in the player's hand lends a hand at a workplace.
static func check_help(m: Node) -> void:
	var g: Game = m.game
	var a = g.agents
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

## --check=flags: every place to settle is in a state of today's Malaysia, shows that state's flag on its card and on the
## chart, and has the state's name in the three languages; and each flag is the right one, looked at point by point.
static func check_flags(m: Node) -> void:
	var ui: UI = m.ui
	var bad := 0
	# what each flag must be at some of its points, in parts of its width and height: [x, y, colour]
	var want := {
		"melaka": [[0.1, 0.1, "002b7f"], [0.4, 0.4, "002b7f"], [0.7, 0.25, "c30000"], [0.5, 0.75, "ffffff"], [0.05, 0.9, "ffffff"], [0.138, 0.25, "fcd116"], [0.29, 0.25, "fcd116"], [0.95, 0.45, "c30000"]],
		"sabah": [[0.03, 0.05, "77ccff"], [0.3, 0.4, "002b7f"], [0.25, 0.6, "77ccff"], [0.75, 0.15, "0484d6"], [0.75, 0.5, "ffffff"], [0.5, 0.85, "f5362f"], [0.03, 0.85, "f5362f"], [0.49, 0.08, "77ccff"]],
		"kedah": [[0.6, 0.5, "d7111b"], [0.03, 0.05, "d7111b"], [0.97, 0.95, "d7111b"], [0.1, 0.8, "d7111b"], [0.291, 0.176, "ffec00"], [0.2676, 0.324, "ffec00"], [0.2, 0.355, "369d27"]],
		"pahang": [[0.5, 0.25, "ffffff"], [0.02, 0.45, "ffffff"], [0.5, 0.75, "000000"], [0.98, 0.55, "000000"]],
		"sarawak": [[0.9, 0.1, "fcd116"], [0.1, 0.9, "fcd116"], [0.75, 0.9, "ce1126"], [0.1, 0.2, "ce1126"], [0.15, 0.05, "000000"], [0.9, 0.75, "000000"], [0.5, 0.5, "fcd116"], [0.5, 0.3, "000000"], [0.3, 0.5, "ce1126"]],
		"terengganu": [[0.03, 0.5, "ffffff"], [0.5, 0.05, "ffffff"], [0.97, 0.95, "ffffff"], [0.15, 0.5, "000000"], [0.85, 0.25, "000000"], [0.38, 0.5, "ffffff"], [0.59, 0.5, "ffffff"], [0.5, 0.5, "000000"]],
	}
	for state: String in Negeri.STATES:
		var tex := Negeri.flag(state)
		if tex == null or tex.get_width() != tex.get_height() * 2 or tex.get_width() < 200:
			print("bad: no flag of ", state, ", or not 2 : 1")
			bad += 1
			continue
		if not want.has(state):
			print("bad: nobody looks at the flag of ", state)
			bad += 1
			continue
		var img := tex.get_image()
		for pt: Array in want[state]:
			var got := img.get_pixel(int(float(pt[0]) * img.get_width()), int(float(pt[1]) * img.get_height()))
			var col := Color(str(pt[2]))
			if absf(got.r - col.r) + absf(got.g - col.g) + absf(got.b - col.b) > 0.05 or got.a < 0.99:
				print("bad: the flag of %s is #%s at %.2f, %.2f where it should be #%s" % [state, got.to_html(false), pt[0], pt[1], pt[2]])
				bad += 1
		for l in 3:
			var nm: String = (L.T.get("negeri_" + state, ["", "", ""]) as Array)[l]
			if nm == "" or nm.begins_with("negeri_"):
				print("bad: %s has no name in language %d" % [state, l])
				bad += 1
	# the chart and the cards, as the player gets them, upright and wide alike, in each language
	var was := L.lang
	var seen := {}
	for l in 3:
		L.lang = l
		ui.show_sites(ui.show_title)
		await _frame(m)
		await _frame(m)
		if ui._cards.size() != Terrain.SITES.size():
			print("bad: %d cards for %d places" % [ui._cards.size(), Terrain.SITES.size()])
			bad += 1
		for k in mini(ui._cards.size(), Terrain.SITES.size()):
			var id := str(Terrain.SITES[k]["id"])
			var state := Negeri.of(id)
			if not Negeri.STATES.has(state):
				print("bad: ", id, " is in no state")
				bad += 1
				continue
			seen[state] = true
			var on_card := ""
			var texts := ""
			for c: Node in ui._cards[k].find_children("*", "", true, false):
				if c.has_meta("flag"):
					on_card = str(c.get_meta("flag"))
					if (c as Control).custom_minimum_size.x != (c as Control).custom_minimum_size.y * 2.0:
						print("bad: the flag on the card of ", id, " is out of shape")
						bad += 1
				elif c is Label:
					texts += (c as Label).text + "|"
			if on_card != state:
				print("bad: the card of %s shows the flag '%s', not that of %s" % [id, on_card, state])
				bad += 1
			var nm := Negeri.name_of(state)
			if not texts.contains(nm):
				print("bad: the card of %s does not name %s (language %d)" % [id, nm, l])
				bad += 1
			if texts.count("|" + nm + "|") > 0 and L.t("s_" + id).contains(nm):
				print("bad: the card of %s says '%s' twice over (language %d)" % [id, nm, l])
				bad += 1
		# a pin still answers a finger, and choosing a place puts up its card with its flag
		var sm := ui._site_map
		for k in mini(ui._cards.size(), sm._pt.size()):
			if sm._hit(sm._sea.position + sm._pt[k] - Vector2(0, sm._r * 1.3)) != k:
				print("bad: pin %d does not answer under the finger" % k)
				bad += 1
			if not Rect2(Vector2.ZERO, sm._sea.size).encloses(sm._lab[k]):
				print("bad: the name of place %d is off the chart" % k)
				bad += 1
			for j in k:
				if sm._lab[k].intersects(sm._lab[j]):
					print("bad: the names of places %d and %d lie on each other (language %d)" % [j, k, l])
					bad += 1
			for j in sm._pt.size():   # no name is written over a flag
				if sm._lab[k].intersects(sm._cloth(j, sm._grow(j))):
					print("bad: the name of place %d lies over the flag of place %d (language %d)" % [k, j, l])
					bad += 1
		var last := ui._cards.size() - 1
		sm.picked.emit(last)
		await _frame(m)
		if ui._pick != last or not ui._cards[last].visible:
			print("bad: choosing a place on the chart does not put up its card")
			bad += 1
		ui._pick_back.call()
		await _frame(m)
	L.lang = was
	for state: String in Negeri.STATES:
		if not seen.has(state):
			print("bad: no place is in ", state)
			bad += 1
	for id: String in Negeri.OF:
		var known := false
		for s: Dictionary in Terrain.SITES:
			known = known or str(s["id"]) == id
		if not known:
			print("bad: ", id, " has a state but is not a place")
			bad += 1
	print("FLAGS all well" if bad == 0 else "FLAGS %d wrong" % bad)

## --check=glimmer: the lights on the water after dark (Glimmer) and the people who come to look at them.
static func check_glimmer(m: Node) -> void:
	var g: Game = m.game
	var a = g.agents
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
	var lights = g.glim.lights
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
	var sent := false
	while g.sky.t < 0.6:
		var dt := await _frame(m)
		var now := 0
		for u in a.folk:
			if u.state == "gaze":
				now += 1
				seen[u.serial] = true
				sat[u.serial] = float(sat.get(u.serial, 0.0)) + dt
				var t := Vector2i(int(u.pos.x), int(u.pos.y))
				var way = g.glim.water_from(u.pos)
				if g.terrain.tile(t.x, t.y) == Terrain.WATER or way == Vector2.ZERO:
					wet += 1
				elif sat[u.serial] > 3.0 and absf(angle_difference(u.node.rotation.y, atan2(way.x, way.y))) > 0.3:
					askew += 1
		most = maxi(most, now)
		if seen.is_empty() and not sent and g.sky.t > 0.56:   # (whether anybody feels like it is luck: by now one is sent)
			for u in a.folk:
				if not sent and u.state == "idle" and u.node.visible and a._to_water(u):
					sent = true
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

## The kampung's story (--check=kisah): all six chapters to the end, twice (the first way of every choice, then the
## second), as a player would: the scene is seen, the chip opens the page, a button answers. On the way: a chapter
## that is ignored waits and is not pointed out twice; the camera goes only if allowed; one of its people dies and
## another takes the part; the child grows up; the save text is written and read back in the middle. Best with --demo=city.
static func check_kisah(m: Node) -> void:
	var g: Game = m.game
	var a = g.agents
	var ks = g.kisah
	var f = g.fest
	var ui: UI = m.ui
	var mo: Moments = m.moments
	var hy = g.hayat
	var bad := PackedStringArray()
	var was_cam := Prefs.auto_cam
	var was_lang := L.lang
	g.sky.speed = 0.0
	g.sky.raining = false
	g.sky.next_rain = 99999.0
	g.sky.t = 0.05
	g.day = maxi(g.day, 6)
	var t0 := 0.0
	while t0 < 4.0:
		t0 += await _frame(m)
	var frames := func(n: int) -> void:
		for k in n:
			await m.get_tree().process_frame
	var heard: Array = []
	g.spot.connect(func(text: String, _k: int, _w: Callable) -> void:
		if text.begins_with(Kisah.ui("new", [""])):
			heard.append(text))
	# 1. a save without it: the story has simply not begun; nothing on the bank, no chip
	ks.load_from({})
	ui.kui.layout()
	if ks.ch != 0 or ks.ph != "wait" or ks.boat_key() != "" or ui.kui.chip.visible or not ks.picks.is_empty():
		bad.append("a save without the story does not start clean: ch %d %s" % [ks.ch, ks.ph])
	# 2. every text in every language, with names of both kinds put in: nothing left open, nothing too long
	var who := {"t": "n:melayu:0:1", "k": "n:cina:1:2", "e": "n:india:1:0", "a": "n:kadazan:0:3", "b": "n:iban:1:4", "x": "n:melayu:1:5", "y": "n:cina:0:6", "n": "X"}
	var longest := 0
	for lang in 3:
		L.lang = lang
		var all: Array = [Kisah.tx(Kisah.LAST_END), Kisah.tx(Kisah.LAST_GONE), Kisah.tx(Kisah.GROWN), Kisah.tx(Kisah.LAST_DRY[0]), Kisah.tx(Kisah.LAST_DRY[1]), L.T["log_kisah_end_dry"][lang] % "x"]
		for c: Dictionary in Kisah.CH:
			all.append_array([Kisah.tx(c["t"]), Kisah.tx(c["open"]), Kisah.tx(c["ask"])])
			longest = maxi(longest, Kisah.tx(c["open"]).length() + Kisah.tx(c["ask"]).length() + maxi(Kisah.tx(c["ways"][0][1]).length(), Kisah.tx(c["ways"][1][1]).length()))
			for w: Array in c["ways"]:
				all.append_array([Kisah.tx(w[0]), Kisah.tx(w[1])])
				if Kisah.tx(w[0]).length() > (20 if lang == 0 else 42):
					bad.append("an answer too long for a button: %s" % Kisah.tx(w[0]))
		for e: Array in Kisah.LAST:
			all.append_array([Kisah.tx(e[0]), Kisah.tx(e[1])])
		for k: String in Kisah.PASS:
			all.append(Kisah.tx(Kisah.PASS[k]))
		for raw: String in all:
			var s := Kisah.fill(raw, who)
			if s == "" or s.contains("{") or s.contains("}") or s.contains("%"):
				bad.append("a text does not fill: %s" % s)
		for k: String in Kisah.UIT:
			if (Kisah.UIT[k] as Array).size() != 3 or str(Kisah.UIT[k][lang]) == "":
				bad.append("no words for %s" % k)
	L.lang = 1
	print("KISAH texts: %d chapters in 3 languages, the longest page %d characters" % [Kisah.CH.size(), longest])
	if longest > 900:
		bad.append("a chapter is more than a page")
	# helpers: a new morning; the hour; is a scene of ours on, and who is in it
	var dawn := func() -> void:
		g.day += 1
		g.sky.t = 0.05
		f._direct()
	var at_hour := func(h: float) -> void:
		g.sky.t = h
		f._direct()
	var on_stage := func() -> Array:   # the story's people who are in a scene of it just now
		var l: Array = []
		for act: Festival.Act in f.acts:
			if act.key == Kisah.KEY:
				for p: Festival.Part in act.parts:
					for r: String in ks.cast:
						if p.u.pid == int(ks.cast[r][0]) and p.u.director == f:
							l.append(r)
		return l
	var see := func() -> Array:   # ...in one of today's hours, or on one of the next days (a feast or a wedding has the hours and the people)
		for k in 8:
			for h: float in [0.12, 0.32, 0.53]:
				if h > f.hour():
					at_hour.call(h)
					var l: Array = on_stage.call()
					if not l.is_empty():
						return l
			dawn.call()
		return []
	for way in 2:
		ks.clear()
		heard.clear()
		Prefs.auto_cam = way == 0
		mo.on = true
		mo.went = 0
		var went0 := 0
		var answers0 = ks.played
		var day0 := g.day
		var lines0 = g.story.log.size()
		var killed := ""
		for c in Kisah.N:
			# the chapter opens by itself on some morning soon (not on the day of a funeral or a great feast)
			var tries := 0
			while ks.ph != "open" and tries < 12:
				tries += 1
				dawn.call()
			if ks.ph != "open" or ks.ch != c:
				bad.append("way %d: chapter %d does not open (ch %d %s, day %d, pop %d)" % [way, c + 1, ks.ch, ks.ph, g.day, g.pop])
				break
			# its scene is seen in the village, with its people in it
			mo._todo = []
			var seen: Array = see.call()
			if seen.is_empty():
				bad.append("way %d: chapter %d is not seen in the village" % [way, c + 1])
			if c == 0:   # the camera goes there, if the player lets it
				if (not mo._todo.is_empty()) != (way == 0):
					bad.append("way %d: the camera %s" % [way, "does not go to the scene" if way == 0 else "goes although it is not allowed to"])
				went0 = 1 if not mo._todo.is_empty() else 0
			if c == 0 and way == 0:   # ignored, it waits: staged again each day, pointed out once, nothing lost
				var again: Array = []
				for k in 3:
					dawn.call()
					again = see.call()
				await frames.call(3)
				if ks.ph != "open" or ks.ch != 0 or ks.told != 1 or heard.size() != 1 or again.is_empty():
					bad.append("an ignored chapter does not wait quietly: %s ch %d, pointed out %d times, heard %s" % [ks.ph, ks.ch, ks.told, heard])
			if c == 3 and way == 1:   # the save is written and read back while a chapter waits for its answer
				var txt := g.save_text()
				var d: Variant = JSON.parse_string(txt)
				var before := JSON.stringify(ks.save())
				var page = ks.page(c)
				ks.clear()
				if typeof(d) != TYPE_DICTIONARY or typeof((d as Dictionary).get("kisah")) != TYPE_DICTIONARY:
					bad.append("the story is not in the save")
				else:
					ks.load_from(d["kisah"])
					ks.plan()
					var same = JSON.stringify(ks.save()) == before and ks.page(c) == page
					if not same or (see.call() as Array).is_empty() or ks.ch != c or ks.ph != "open":
						bad.append("a chapter that waits does not come back from the save as it was: %s" % ("it is not staged again" if same else JSON.stringify(ks.save())))
			if c == 4 and way == 1:   # the boatbuilder dies while the scene is on: somebody takes up the adze, and it is set again
				var u = ks.unit("t")
				if u != null:
					killed = a.name_of(u)
					hy.life(u)
					hy.die(u, "ill")
					ks._t = 0.0
					ks.tick(1.0)
					f._direct()
					var nu = ks.unit("t")
					if nu == null or nu == u or ks.passes.is_empty() or not ks.page(c).contains(killed) or not on_stage.call().has("t"):
						bad.append("the boatbuilder dies and nobody takes the part, or the scene is not set again (%s)" % [on_stage.call()])
					print("KISAH %s dies in chapter %d: %s" % [killed, c + 1, ks.pass_lines(c)])
			# the player opens the page from the chip and answers
			ui.kui.layout()
			if not ui.kui.chip.visible:
				bad.append("way %d: chapter %d waits and there is no chip" % [way, c + 1])
			ui._press(ui.kui.chip)
			await frames.call(2)
			var page_text = ks.page(c)
			if ui.kui.ways.size() != 2 or page_text.contains("{") or page_text.length() < 60:
				bad.append("way %d: chapter %d has no page with two answers" % [way, c + 1])
				break
			var label = ui.kui.ways[way].text
			var played0 = ks.played
			ui._press(ui.kui.ways[way])
			await frames.call(2)
			if is_instance_valid(ui._card_dim):
				ui._card_dim.queue_free()
			if ks.picks.size() != c + 1 or int(ks.picks[c]) != way or (ks.ph == "open" and ks.ch == c):
				bad.append("way %d: the answer to chapter %d is not taken" % [way, c + 1])
				break
			var told_at = g.story.log.size() - 1
			if str(g.story.log[told_at][1]).begins_with("kisah_end"):   # (answered at dusk: the last evening has begun in the same moment, and has its own line after this one)
				told_at -= 1
			var line = g.story.text(g.story.log[told_at])
			if str(g.story.log[told_at][1]) != "kisah" or not line.contains(label) or line.contains("…"):
				bad.append("way %d: chapter %d is not in the chronicle: %s" % [way, c + 1, line])
			# what was chosen is seen happening: now, or in the next free hours; always before the next chapter comes
			f._direct()
			var after: Array = on_stage.call()
			if ks.owe >= 0:
				at_hour.call(0.53)
				after = on_stage.call()
			if ks.owe >= 0:
				after = see.call()
			if ks.owe >= 0 or after.is_empty() or ks.played != played0 + 1 or (c < Kisah.N - 1 and (ks.ch != c + 1 or ks.ph == "open")):
				bad.append("way %d: what was chosen in chapter %d is not seen before the next (owed %d, on stage %s, answers played %d, now chapter %d %s)" % [way, c + 1, ks.owe, after, ks.played - played0, ks.ch + 1, ks.ph])
			print("KISAH way %d, chapter %d on day %d: %s | on stage first %s, then %s | answers played %d | boat %s" % [way, c + 1, g.day, line, seen, after, ks.played, ks.boat_key()])
			if c == 1 and way == 0:   # the elder dies between two chapters: the next one is told with whoever follows
				var u = ks.unit("e")
				if u != null:
					killed = a.name_of(u)
					hy.life(u)
					hy.die(u, "age")
					ks._t = 0.0
					ks.tick(1.0)
					if ks.unit("e") == null or ks.passes.size() != 1 or str(g.story.log[-1][1]) != "kisah_pass" or not g.story.text(g.story.log[-1]).contains(killed):
						bad.append("the elder dies and nobody takes the part: %s" % [ks.cast.get("e")])
					print("KISAH %s dies after chapter %d: %s" % [killed, c + 1, g.story.text(g.story.log[-1])])
			if c == 1 and way == 1:   # the child comes of age: the same person stays in the story
				var u = ks.unit("k")
				if u != null and u.age == 0 and g.pop < g.pop_cap and g.homeless <= 0:
					var pid = u.pid
					for c2: Agents.Unit in a.kin:   # (others of age are waiting for a bed too: the one free bed is for this child)
						if c2 != u and c2.age == 0 and c2.pid > 0:
							hy.life(c2)["born"] = maxi(hy.born(c2), g.day - 8 * Hayat.YEAR_DAYS)
					hy.life(u)["born"] = g.day - Hayat.GROWN_AT * Hayat.YEAR_DAYS
					hy._ages()
					ks._t = 0.0
					ks.tick(1.0)
					var v = ks.unit("k")
					print("KISAH the child at sixteen: %s, grown %s" % [a.name_of(v) if v != null else "gone", ks.grown])
					if v == null or v.pid != pid or v.age == 0 or not ks.grown or not ks.passes.is_empty():
						bad.append("the child grows up and is no longer in the story")
			if c == 2 and way == 0:   # the save is written and read back between two chapters
				var d: Variant = JSON.parse_string(g.save_text())
				var before := JSON.stringify(ks.save())
				var p0 = ks.page(0)
				ks.clear()
				if typeof(d) != TYPE_DICTIONARY or typeof((d as Dictionary).get("kisah")) != TYPE_DICTIONARY:
					bad.append("the story is not in the save")
				else:
					ks.load_from(d["kisah"])
					ks.plan()
					ks._boat_refresh()
					if JSON.stringify(ks.save()) != before or ks.page(0) != p0 or ks._boat == null:
						bad.append("the story does not come back from the save as it was: %s" % JSON.stringify(ks.save()))
		# the end: the evening has been, the boat is in the water, the last page tells the choices, the book keeps it
		ui.kui.layout()
		var last = ks.last_page()
		var endline = g.story.text(g.story.log[-1]) if not g.story.log.is_empty() else ""
		print("KISAH way %d ends on day %d (%d days, %d lines in the chronicle, camera %d): %s" % [way, ks.end_day, g.day - day0, g.story.log.size() - lines0, went0, endline])
		print("KISAH last page: %s" % last.replace("\n", " "))
		if ks.ph != "end" or ks.picks.size() != Kisah.N or ks.end_day != g.day or not ks.boat_key().begins_with("afloat" if ks._afloat() else "named") or str(g.story.log[-1][1]) != ("kisah_end" if ks._afloat() else "kisah_end_dry"):
			bad.append("way %d: the story does not end (%s, %d answers, boat %s)" % [way, ks.ph, ks.picks.size(), ks.boat_key()])
		if last.contains("{") or not last.contains(ks.boat_name()) or not endline.contains(ks.boat_name()) or ks.boat_name() != Kisah.tx(Kisah.BOAT[way]):
			bad.append("way %d: the last page does not tell the choices" % way)
		if killed != "" and not last.contains(killed):
			bad.append("way %d: the last page forgets %s" % [way, killed])
		if not ui.kui.chip.visible:
			bad.append("way %d: the last page is not offered" % way)
		ui._press(ui.kui.chip)
		await frames.call(2)
		if ks.read or not ui.card_open():
			bad.append("way %d: the last page counts as read before it is closed" % way)
		ui._reflow()   # the phone is turned under it
		await frames.call(3)
		if not ui.card_open() or ks.read or ui.card_page != ["open"]:
			bad.append("way %d: turning the phone closes the last page (open %s, read %s)" % [way, str(ui.card_open()), str(ks.read)])
		m.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)   # Back on a phone closes the page, and nothing else
		await frames.call(2)
		if ui.card_open() or not ks.read:
			bad.append("way %d: Back does not close the last page" % way)
		if is_instance_valid(ui._card_dim):
			ui._card_dim.queue_free()
		ui.kui.layout()
		if ui.kui.chip.visible or not ks.read:
			bad.append("way %d: the chip stays after the last page was read" % way)
		ui.book.open("log")
		await frames.call(2)
		for c in Kisah.N:
			ui.kui.reread(c)
			if is_instance_valid(ui._card_dim):
				ui._card_dim.queue_free()
		ui.close_sheet()
		# and then it is over: nothing more comes, and it is not told twice
		var n := heard.size()
		for k in 3:
			dawn.call()
			at_hour.call(0.32)
		if ks.played - answers0 != Kisah.N:
			bad.append("way %d: %d of the six answers were seen happening" % [way, ks.played - answers0])
		if ks.ph != "end" or heard.size() != n or not on_stage.call().is_empty() or ks.picks.size() != Kisah.N:
			bad.append("way %d: the story goes on after its end" % way)
		if heard.size() != Kisah.N:
			bad.append("way %d: %d chapters were pointed out, not %d" % [way, heard.size(), Kisah.N])
		# the whole of it comes back from the save
		var d: Variant = JSON.parse_string(g.save_text())
		ks.clear()
		ks.load_from(d["kisah"] if typeof(d) == TYPE_DICTIONARY and typeof((d as Dictionary).get("kisah")) == TYPE_DICTIONARY else {})
		if ks.ph != "end" or ks.last_page() != last:
			bad.append("way %d: the story told is not kept by the save" % way)
	# 2b. the player walks as one of its people; a scene that could not begin is tried again through its hours; nobody
	# is taken out of the player's hand; and the same child after a load
	var ours := func(h: float) -> bool:   # one of our hours of today that holds this hour and is not yet on
		for p: Array in f._plan:
			if str(p[3]) == Kisah.KEY and h >= float(p[0]) and h < float(p[1]) - 0.01:
				return true
		return false
	Prefs.auto_cam = false
	ks.jump(0)
	var bt = ks.unit("t")
	if bt == null:
		bad.append("no boatbuilder to walk as")
	else:
		bt.led = true
		ks.pick(0)
		var tried := false
		for k in 8:
			ks.owe_day = g.day   # (still within the days it waits for them)
			at_hour.call(0.3)
			if ours.call(0.31):
				tried = true
				var p0 = ks.played
				at_hour.call(0.31)
				if ks.played != p0 or bt.director != null or not bt.led:
					bad.append("the story takes the boatbuilder out of the player's hand")
				if str(ks.status()[1]) != Kisah.ui("led", [a.name_of(bt)]):
					bad.append("nothing says that the story waits for the one the player walks as: %s" % [ks.status()])
				bt.led = false   # the player steps out of walk mode in the middle of the scene's hours
				ks.tick(1.1)
				at_hour.call(0.33)
				if ks.played != p0 + 1 or not on_stage.call().has("t"):
					bad.append("a scene that could not begin is not tried again in its hours (played %d, on stage %s)" % [ks.played - p0, on_stage.call()])
				break
			dawn.call()
		if not tried:
			bad.append("no free hour in 8 days to try the boatbuilder's scene in")
		# ...and if the player never lets go, the story does not stand still for ever
		ks.jump(0)
		bt = ks.unit("t")
		bt.led = true
		ks.pick(0)
		for k in 6:
			dawn.call()
			for h: float in [0.12, 0.32, 0.53]:
				at_hour.call(h)
				ks.tick(1.1)
				at_hour.call(h + 0.02)
		if ks.owe >= 0 or bt.director != null or not bt.led:
			bad.append("the story stands still while the player walks as the boatbuilder (owed %d, %s)" % [ks.owe, ks.status()])
		bt.led = false
	# the last evening: rain at its first hour, fine a little later: it is held that same evening; and everybody the
	# player might be walking as is left alone by the crowd
	ks.jump(Kisah.N - 1, 0, true)
	var held := false
	for k in 8:
		at_hour.call(0.45)
		if ours.call(0.51):
			g.sky.raining = true
			at_hour.call(0.51)
			if ks.ph == "end":
				bad.append("the evening is held in the rain")
			g.sky.raining = false
			var walked: Array = []
			for u: Agents.Unit in a.folk:
				if not ks._taken(u) and u.director == null and not u.led:
					u.led = true
					walked.append(u)
			ks.tick(1.1)
			at_hour.call(0.56)
			held = ks.ph == "end"
			if not held:
				bad.append("the last evening is tried once a day only: rain at its first hour loses the whole evening")
			var taken := 0
			for u: Agents.Unit in walked:
				taken += 1 if u.director != null else 0
				u.led = false
			if taken > 0:
				bad.append("the evening takes %d people out of the player's hand" % taken)
			print("KISAH the evening after rain: %s, %d people walked with and left alone" % ["held" if held else "not held", walked.size() - taken])
			break
		dawn.call()
	if not held:
		bad.append("no evening in 8 days")
	# a child of a house of two communities is the same child after a load, and keeps the part
	ks.jump(1)
	var ku = ks.unit("k")
	var pm: Agents.Unit = null
	if ku != null and ku.role == "kin":
		for u: Agents.Unit in a.folk:
			if u.home == ku.home and pm == null:
				pm = u
	if pm == null:
		bad.append("no child of a house in the story to load again")
	else:
		var kpid = ku.pid
		var ktok := Story.who(ku)
		var passes0 = ks.passes.size()
		var was_comm := pm.comm
		a.kith.saved = a.kith.to_save()
		ku.gone = true
		a.kin.erase(ku)
		ku.node.queue_free()
		for c: String in D.COMM_INFO:   # (the house lists somebody of another community first this time)
			if c != was_comm and pm.comm == was_comm:
				pm.comm = c
		a.kith.sync()
		a.kith.saved = []
		pm.comm = was_comm
		ks._people()
		var nu = ks.unit("k")
		if nu == null or nu.pid != kpid or Story.who(nu) != ktok or ks.passes.size() != passes0:
			bad.append("after a load the story's child is not the same child (%s, was %s; %d parts handed on)" % [Story.who(nu) if nu != null else "nobody", ktok, ks.passes.size() - passes0])
		else:
			print("KISAH the same child after a load: %s" % a.name_of(nu))
	ks.clear()
	# 3. not in a short run
	ks.clear()
	g.run = Cabaran.new()
	g.day += 3
	ks.plan()
	ks.tick(2.0)
	ui.kui.layout()
	if ks.ph != "wait" or ks.ch != 0 or ks.boat_key() != "" or ui.kui.chip.visible:
		bad.append("the story begins in a short run")
	g.run = null
	Prefs.auto_cam = was_cam
	L.lang = was_lang
	for b: String in bad:
		print("bad: ", b)
	print("KISAH all well" if bad.is_empty() else "KISAH %d things wrong" % bad.size())

## Role play (--check=deeds): every building has something to do and it can be done; new buildings get deeds without being told; talk,
## presents, errands and the saving of all that. Best with --demo=city.
static func check_deeds(m: Node) -> void:
	var g: Game = m.game
	var a = g.agents
	var w: Walk = m.walk
	var bo = g.bonds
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
						if anim == d["anim"]:   # it has begun: no need to watch all of it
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
		# ---- a meal begun while the game is paused, by somebody who still sits at the table: served once ----
		var inn := g.find("warung")
		if inn == null:
			bad.append("nowhere to sit down to a meal")
		else:
			g.res["makanan"] = 40.0
			inn.woe = ""
			for o: Agents.Unit in inn.guests:
				if o != null:
					a._leave_place(o)
			u.pos = g.door(inn)
			u.lift = 0.0
			w._begin_deed(inn, Deeds.of("warung").filter(func(d: Dictionary) -> bool: return d.get("do", "") == "serve")[0], false)
			if not w._deed_to.is_empty():
				u.pos = w._deed_to[0]
			u.walking = false
			u.path = PackedVector2Array()
			var had := int(g.stats["served"])
			for k in 12:   # (frames of no length, as when the game is paused)
				inn.active = 1
				w._drive(u, 0.0)
			had = int(g.stats["served"]) - had
			if had != 1 or w.act != "deed":
				bad.append("paused, a meal is served %d times over (act '%s')" % [had, w.act])
			print("DEEDS a meal begun while paused: served %d times" % had)
			w._rise()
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
			if not bo.can_know(w.meet.m):   # (a passer-by without a life of their own stood nearer: with them one only talks)
				print("DEEDS a passer-by was nearer: ", w.meet.m.role)
				w.meet.shut()
				w.meet.open_talk(o)
			o = w.meet.m
			var p0 = bo.points(o)
			for t: String in Parley.TONES:
				w.meet._tone(t)
			await _frame(m)
			if bo.points(o) <= p0:
				bad.append("a talk brings nobody closer (%s, %s, %.1f points)" % [o.role, "can be known" if bo.can_know(o) else "cannot be known", p0])
			var p1 = bo.points(o)
			w.meet._tone("kind")
			if bo.points(o) != p1:
				bad.append("a second talk on the same day counts again")
			for c: Callable in [w.meet._work, w.meet._self]:
				c.call()
				if w.meet.said == "":
					bad.append("no answer")
			var r: String = Bonds.likes(o)
			g.res[r] = maxf(float(g.res[r]), 5.0)   # (whoever likes a cooked meal best: by now the town may have eaten the last one)
			var stock := float(g.res[r])
			w.meet._give(r)
			if float(g.res[r]) > stock - 0.9 or bo.points(o) < p1 + Bonds.GIFT_LIKED - 0.1 or bo.can_give(o):
				bad.append("a present goes wrong (%s: %.1f in store, then %.1f; %.1f points, then %.1f; %s)" % [r, stock, float(g.res[r]), p1, bo.points(o), "one more may be given today" if bo.can_give(o) else "given"])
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
			var lf = g.hayat.life(u)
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
				while not g.fest.on_day(g.day).is_empty():   # a feast calls everybody away, whatever they are about
					g.day += 1
				var e = bo.offer(o)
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
					var gb = bo.goal_building()
					for go in 2:   # (the kampung's meal may empty the stores, or a storm strike the place, in these very seconds: that is luck, and it is tried once more)
						if e["kind"] == "fetch":
							g.res[e["r"]] = maxf(float(g.res[e["r"]]), 6.0)
						gb.woe = ""
						u.pos = g.door(gb)
						w.do_errand(gb)
						t0 = 0.0
						while w.act == "deed" and t0 < 30.0:
							t0 += await _frame(m)
						if int(bo.errand.get("step", 0)) == 1:
							break
						print("DEEDS the errand %s at %s was not done at once: act '%s' after %.1f s, the place '%s', in the stores %s" % [e["kind"], gb.id, w.act, t0, gb.woe, str(g.res.get(e["r"], "-"))])
					if int(bo.errand.get("step", 0)) != 1:
						bad.append("errand not done at " + gb.id)
						bo.drop()
						continue
				var to = bo.goal_person()
				var before = bo.points(to)
				var runs = bo.runs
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
	var hz = g.haz
	var bad := 0
	g.peace = true
	g.raid_cd = 99999.0
	var spin := func(secs: float) -> void:
		for k in int(ceil(secs / 0.2)):
			hz.tick(0.2)
	# 1. the land: the water reaches some of it, and far from all
	var lows = hz._lows()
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
	var hit = hz.strike(roof)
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
	# 4. the same with a staffed fire watch near: out sooner, nothing scorched, no wood spent; and just so for the house farthest from it
	var watch := Demo.put_near(g, "bomba", Vector2i(roof.i, roof.j))
	var far: Game.Bld = null
	if watch != null:
		for b in g.blds:
			if hz.can_burn(b) and (far == null or g.path_time(g.door(watch), g.door(b)) > g.path_time(g.door(watch), g.door(far))):
				far = b
	var wood := float(g.res["kayu"])
	var answers = hz.watch_for(roof)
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
		Vector2(far.center().x - watch.center().x, far.center().z - watch.center().z).length() if far != null and watch != null else -1.0, "answered" if far != null and hz.watch_for(far) != null else "not answered"])
	if watch == null or answers != watch or roof.woe != "" or wood != float(g.res["kayu"]) or (far != null and hz.watch_for(far) != watch) or hz.saved != 1:
		print("bad: the fire watch did not save the roof")
		bad += 1
	if far != null:   # a fire a long way off: the men of the watch are there in time, and it is they who put it out
		hz.strike(far)
		var fa: Hazard.Fire = hz.fires[0] if not hz.fires.is_empty() else null
		var fteam := (fa.act as Rescue.FireAct).team.size() if fa != null and fa.act != null else 0
		var ft := 0.0
		var there := 0
		var there_at := -1.0
		var to_burn := 0.0
		Engine.time_scale = 4.0
		while not hz.fires.is_empty() and ft < 90.0:
			ft += await _frame(m)
			var seen := 0
			if fa.act != null:
				for p: Festival.Part in (fa.act as Rescue.FireAct).team:
					if p.mode == Festival.AT:
						seen += 1
			if seen > 0 and there_at < 0.0:
				there_at = ft
				to_burn = fa.left
			there = maxi(there, seen)
		Engine.time_scale = 1.0
		print("HAZARD fire far off: %d of the fire watch set out, %d of them at the fire after %.0f s with %.0f of %.0f still to burn, out in %.0f s, the roof '%s'" % [fteam, there, there_at, to_burn, Hazard.BURN, ft, far.woe])
		if fteam < 2 or there < 2 or there_at > Hazard.SCORCH_AFTER - 4.0 or to_burn < 5.0 or ft >= 45.0 or far.woe != "":
			print("bad: the fire watch did not save a far roof")
			bad += 1
		far.woe = ""
	watch.workers = 0
	if hz.watch_for(roof) != null:
		print("bad: an empty fire watch answers")
		bad += 1
	# 4b. the heavy rain helps where nobody of the fire watch is at hand: every fire is out sooner and some roofs come off
	# unhurt; without the rain, and in a short run, all is as it was
	var roofs: Array[Game.Bld] = []
	for b in g.blds:
		if hz.can_burn(b) and roofs.size() < 12:
			roofs.append(b)
	var lasts := func(b: Game.Bld, wet: bool) -> float:   # seconds until it is out
		hz.strike(b)
		var secs := 0.0
		while not hz.fires.is_empty() and secs < 90.0:
			g.sky.heavy = wet
			g.sky.raining = wet
			g.sky.rain_strength = 1.0 if wet else 0.0
			hz._burn(hz.fires[0], 0.2)
			secs += 0.2
		return secs
	var dry_secs := 0.0
	var wet_secs := 0.0
	var spared := 0
	var slower := 0
	for b in roofs:
		var one: float = lasts.call(b, false)
		b.woe = ""
		var two: float = lasts.call(b, true)
		spared += 1 if b.woe == "" else 0
		b.woe = ""
		dry_secs += one
		wet_secs += two
		slower += 1 if two > one - 1.0 else 0
	g.run = Cabaran.new()
	var run_dry: float = lasts.call(roofs[0], false)
	roofs[0].woe = ""
	var run_wet: float = lasts.call(roofs[0], true)
	roofs[0].woe = ""
	g.run = null
	g.sky.heavy = false
	g.sky.raining = false
	g.sky.rain_strength = 0.0
	print("HAZARD fire in heavy rain, no watch: %d roofs, out in %.0f s on average (dry %.0f s), %d unhurt, %d no sooner; in a short run %.1f s dry and %.1f s wet" % [roofs.size(), wet_secs / roofs.size(), dry_secs / roofs.size(), spared, slower, run_dry, run_wet])
	if roofs.size() < 3 or slower > 0 or spared < 1 or not is_equal_approx(run_dry, run_wet):
		print("bad: the heavy rain does not help against a fire, or it does in a short run")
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
	var d = hz.to_save()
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
	live.call(Rescue.RELIEF + 1.5)   # (the cheer and the thanks afterwards keep the scene a few seconds more)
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
	var ev = hz.evac
	var n_boats = ev.boats.size() if ev != null else 0
	var n_houses = ev.houses.size() if ev != null else 0
	var site_id = ev.site.id if ev != null else "-"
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
	var level_then = hz.level
	var fetched = hz.fetched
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

## --check=rites: a funeral and a visit to the graves in the way of each community, what is scattered there, and the
## crackers of the New Year (run on --demo=city --placed=kubur_india,kubur_kadazan,kubur_iban).
static func check_rites(m: Node) -> void:
	var g: Game = m.game
	var f: Festival = g.fest
	var ev: Events = f.events
	var bad: Array = []
	var ok := func(what: String, yes: bool) -> void:
		print("  %s %s" % ["ok " if yes else "BAD", what])
		if not yes:
			bad.append(what)
	g.sky.t = 0.05
	# what is scattered flutters down and lies there until it is swept
	for kind: String in Strew.KINDS:
		ok.call("pieces of " + kind, Strew.pieces(kind).size() >= 3 and AnimsRite.HOLD.size() == Strew.KINDS.size() and Anim.ITEMS.has(AnimsRite.HOLD[Strew.KINDS.find(kind)]) and Anim.ITEMS.has(AnimsRite.PINCH[Strew.KINDS.find(kind)]))
	f.strew.sweep()
	var gy := g.terrain.walk_y(30.5, 30.5)
	f.strew.toss(Vector3(30.5, gy + 0.35, 30.5), Vector3(0.3, 0.4, 0.2), "joss", 6)
	var flying = f.strew._air.size()
	for k in 120:
		f.strew.step(0.05)
	ok.call("six sheets thrown, all down and lying there", flying == 6 and f.strew._air.is_empty() and f.strew.count("joss") == 6)
	f.strew.sweep()
	ok.call("swept in the morning", f.strew.count() == 0)
	# the last walk and the rite at the grave
	var ahead := {"melayu": "payung_kubur", "cina": "strew_w", "india": "strew_w", "kadazan": "gong_mourn_w", "iban": "gong_mourn_w"}
	for c: String in ahead:
		ev.forced = "funeral:" + c
		ev.now = {}
		ev._choose()
		var w := ev.last_walk() as FestActs.March
		var found := false
		for row: Dictionary in (w.rows if w != null else []):
			found = found or str(row.get("walk", "")) == ahead[c] or str((row.get("it", {}) as Dictionary).get("r", "")) == ahead[c]
		ok.call("%s: the one who walks ahead (%s), scattering %s" % [c, ahead[c], Events.SCATTER.get(c, "nothing")], w != null and found and w.tick_cb.is_valid() == Events.SCATTER.has(c))
		g.sky.t = 0.16
		f.strew.sweep()
		var a := ev.rite() as FestActs.Scene
		var strews := 0
		for mk: Dictionary in (a.marks if a != null else []):
			strews += int(str(mk.get("anim", "")) == "strew")
		if a != null:
			f.snap_for = 3
			f.run(a, "rite_" + c)
			for k in 12:
				await m.get_tree().process_frame
			var laid = ev.burial
			for k in 400:   # the laying to rest comes first (Burial): nothing is scattered before the grave is closed
				if ev.burial == null or ev.burial.over():
					break
				a.tick_cb.call(a, 0.2)
			ok.call("%s: laid to rest first, %s: %s" % [c, "the ashes given to the water" if laid != null and laid.water else "in the earth", str(laid.seen) if laid != null else "not at all"], laid != null and laid.over() and f.strew.count() == 0 and laid.seen == (["ground", "lower", "set", "done"] if laid.water else Burial.STEPS))
			for k in 4:
				await m.get_tree().process_frame
			for k in 30:
				if a.tick_cb.is_valid():
					a.tick_cb.call(a, 0.2)
				f.strew.step(0.2)
		var kind: String = {"melayu": "petals", "cina": "joss", "india": "bunga"}.get(c, "")
		ok.call("%s: the rite, %d of %d there, %d things set down, %d pieces of %s on the grave" % [c, a.parts.size() if a != null else 0, a.marks.size() if a != null else 0, a.things.size() if a != null else 0, f.strew.count(kind) if kind != "" else 0, kind if kind != "" else "nothing"],
			a != null and a.parts.size() * 2 >= a.marks.size() and (strews == 1) == (kind != "") and (kind == "" or f.strew.count(kind) >= 4) and (c == "melayu" or not a.things.is_empty()))
		if a != null:
			f._close(a)
		# the family comes back to it
		f.strew.sweep()
		var vis := ev.visitors(c) as FestActs.Scene
		if vis != null:
			f.snap_for = 3
			f.run(vis, "visit_" + c)
			for k in 4:
				await m.get_tree().process_frame
			for k in 30:
				if vis.tick_cb.is_valid():
					vis.tick_cb.call(vis, 0.2)
				f.strew.step(0.2)
		var vk: String = {"melayu": "petals", "cina": "tomb", "india": "bunga"}.get(c, "")
		ok.call("%s: a visit to the grave, %d there, %d pieces of %s" % [c, vis.parts.size() if vis != null else 0, f.strew.count(vk) if vk != "" else 0, vk if vk != "" else "nothing"], vis != null and vis.parts.size() >= 2 and (vk == "" or f.strew.count(vk) >= 4))
		if vis != null:
			f._close(vis)
	ev.forced = ""
	ev.now = {}
	# the feasts: Qingming and Raya at the old grounds, the eve of the three other feasts at theirs
	g.sky.t = 0.12
	for e: Array in [["qingming", "cina", "tomb"], ["raya", "melayu", "petals"]]:
		f.strew.sweep()
		var a: Festival.Act = FestActs.graves(f, e[0])
		if a != null:
			f.snap_for = 3
			f.run(a, "graves_" + str(e[0]))
			for k in 40:   # (until whoever scatters has come to the grave)
				await m.get_tree().process_frame
				var there := false
				for q: Festival.Act in f.acts:
					for part: Festival.Part in q.parts:
						there = there or (part.u != null and part.u.anim == "strew")
				if there and k >= 3:
					break
			for k in 30:
				for q: Festival.Act in f.acts:
					if q.tick_cb.is_valid():
						q.tick_cb.call(q, 0.2)
				f.strew.step(0.2)
		var who := ""
		for q: Festival.Act in f.acts:
			for part: Festival.Part in q.parts:
				if part.anim == "strew":
					who = "mode %d, wearing %s" % [part.mode, part.u.anim if part.u != null else "nobody"]
		ok.call("%s at the %s ground: %d pieces of %s scattered (by %s)" % [e[0], e[1], f.strew.count(e[2]), e[2], who], a != null and f.strew.count(e[2]) >= 4)
		if a != null:
			f._close(a)
	for c: String in ["india", "kadazan", "iban"]:
		var eve: Array = FestActs.plan(f, {"india": "deepavali", "kadazan": "kaamatan", "iban": "gawai"}[c], true)
		var a: Festival.Act = FestActs.remember(f, c)
		var n := 0
		if a != null:
			f.snap_for = 3
			f.run(a, "remember_" + c)
			for k in 4:
				await m.get_tree().process_frame
			for q: Festival.Act in f.acts:
				n += q.parts.size()
		ok.call("%s: the morning before the feast at %s, %d there" % [c, D.GRAVE_OF[c] if g.find(D.GRAVE_OF[c]) != null else "the graves", n], eve.size() >= 2 and float(eve[0][0]) < 0.2 and (a == null) == (g.find(D.GRAVE_OF[c]) == null and ev.visitors(c) == null) and (a == null or n >= 3))
		if a != null:
			f._close(a)
	# the red crackers of the New Year: at dawn when the doors are opened, the long string at the temple and the hall
	var day: Array = FestActs.plan(f, "cny", false)
	var eve2: Array = FestActs.plan(f, "cny", true)
	var cracks := 0
	var early := false
	for p: Array in day:
		if str(p[3]) == "crack":
			cracks += 1
			early = early or float(p[0]) < 0.05
	ok.call("New Year's Day: crackers %d times, the first at dawn; the eve %d times" % [cracks, eve2.size() - 1], cracks >= 4 and early and eve2.size() >= 3)
	g.sky.t = 0.57
	var before := f.fw._street.size()
	var long: Festival.Act = FestActs.long_crackers(f, ["cina"], FestActs.gate(f, "tokong"))
	if long != null:
		f.snap_for = 3
		f.run(long, "crack_long")
		for k in 4:
			await m.get_tree().process_frame
		for k in 40:
			long.tick_cb.call(long, 0.2)
	var big := false
	for fire: Fireworks.Fire in f.fw._street:
		big = big or fire.size > 1.5
	ok.call("the long string at the temple: %d there, lit, at %s; at the hall at %s" % [long.parts.size() if long != null else 0, str((long as FestActs.Scene).v.at(1.5, 0.8)) if long != null else "-", str(f.open_ground(3, 2, f.hall_gate()).at(1.5, 0.8))], long != null and long.parts.size() >= 3 and f.fw._street.size() > before and big)
	if long != null:
		f._close(long)
	print("RITES all well" if bad.is_empty() else "RITES %d wrong: %s" % [bad.size(), ", ".join(bad)])


## Clear Land by hand, and how a tree comes down (--check=fell): the player's villager walks up to the jungle, the button is pressed
## with a real tap, one round ends with one tree down, the tile and the wood are as a woodcutter's felling leaves them, the save holds
## it, walking off leaves the tree, refused places are refused, a child gathers sticks instead, and a woodcutter of the Lumber Camp
## fells with the same detail; the tree never comes down towards whoever fells it or onto a building. Best with --demo=city.
static func check_fell(m: Node) -> void:
	var g: Game = m.game
	var a = g.agents
	var w: Walk = m.walk
	var fe = g.felling
	var tr := g.terrain
	var bad := PackedStringArray()
	Anim.ready()
	g.sky.speed = 0.0
	g.sky.t = 0.3
	g.sky.raining = false
	g.sky.next_rain = 9999.0
	g.peace = true
	for key: String in ["act_fell", "act_twigs"]:
		if not L.T.has(key) or (L.T[key] as Array).size() != 3:
			bad.append("no words for " + key)
	if not Anim.ANIMS.has("fell"):
		bad.append("no pose for felling")
	Engine.time_scale = 4.0
	var t0 := 0.0
	while t0 < 4.0:
		t0 += await _frame(m)
	var acts_of := func() -> PackedStringArray:
		var out := PackedStringArray()
		for b: Button in w.acts.get_children():
			out.append(b.text)
		return out
	var tap := func(word: String) -> bool:   # a finger on the button with that word (the other thumb is on the stick)
		for b: Button in w.acts.get_children():
			if b.text == word and b.is_visible_in_tree():
				for down: bool in [true, false]:
					var ev := InputEventScreenTouch.new()
					ev.index = 1
					ev.pressed = down
					ev.position = b.get_global_rect().get_center()
					m.get_viewport().push_input(ev, true)
				return true
		return false
	var part_of := func(u: Agents.Unit) -> int:
		return int((u.node.get_meta(&"rig") as Anim.Rig).cue.x)
	var cleared_n := func() -> int:
		var n := 0
		for t: Vector2i in g.cleared:
			n += 1 if tr.is_cleared(t.x, t.y) else 0
		return n + g.opened.size()
	# on its way down: away from whoever felled it, over no building, and it does not rise again before it lands
	var fall_ok := func(f: Felling.Fall, from: Vector2, what: String) -> void:
		if f.dir == Vector2.ZERO:
			return
		var c: Vector2 = tr.trunk(f.tile.x, f.tile.y)[0]
		if f.dir.dot((from - c).normalized()) > 0.0:
			bad.append("%s: the tree comes down towards whoever fells it (%s, they stand at %s of it)" % [what, str(f.dir), str(from - c)])
		var s := 0.25
		while s < f.high + 0.3:
			var p := c + f.dir * s
			var b: Game.Bld = g.occ.get(Vector2i(floori(p.x), floori(p.y)))
			if b != null and b.id != "jalan" and b.id != "sawah":
				bad.append("%s: the tree comes down onto a %s" % [what, b.id])
				break
			s += 0.25
	var was := 0.0
	for k in 25:
		var now := Felling.lean_at(Felling.FALL * Felling.THUD * k / 24.0)
		if now < was:
			bad.append("the tree rises again on its way down")
		was = now
	if Felling.lean_at(0.3) > 0.1 or Felling.lean_at(Felling.FALL * Felling.THUD) < 1.4:
		bad.append("the tree does not tip slowly at first and lie flat at the end: %.2f, %.2f" % [Felling.lean_at(0.3), Felling.lean_at(Felling.FALL * Felling.THUD)])
	# ---- by hand ----
	var u: Agents.Unit = null
	for c in a.folk:
		if c.node.visible and w.can_walk(c) and c.age == 1 and c.state != "chop" and c.state != "to_tree":
			u = c
			break
	if u == null:
		print("bad: nobody to take in hand")
		return
	w.open(u)
	w.walk()
	await _frame(m)
	# out in the open nothing offers to fell
	var palace := g.find("istana")
	u.pos = g.door(palace) + Vector2(0.0, 0.6)
	u.lift = 0.0
	for n in 3:
		await _frame(m)
	if acts_of.call().has(L.t("act_fell")) or fe.offer(w) != "":
		bad.append("Clear Land is offered in the middle of the kampung")
	fe.begin(w, "fell")
	if w.act != "":
		bad.append("felling begins where there is nothing to fell")
	var t := _by_jungle(m, u, [], true)
	if t.x < 0:
		print("bad: no tree that can be felled by hand")
		return
	for n in 40:   # (a button that has just come under the finger does not take the press yet: ActRow.guard)
		await _frame(m)
	if not acts_of.call().has(L.t("act_fell")):
		bad.append("beside the jungle no Clear Land is offered: %s" % str(acts_of.call()))
	g.res["kayu"] = minf(float(g.res["kayu"]), float(g.cap) - 100.0)
	var wood := float(g.res["kayu"])
	var n0: int = cleared_n.call()
	var e: Array = fe._tree(t)
	var mm: MultiMesh = e[0]
	var pressed: bool = tap.call(L.t("act_fell"))
	for n in 3:
		await _frame(m)
	if not pressed or w.act != "fell":
		bad.append("a tap on Clear Land does not begin it (act '%s')" % w.act)
		fe.begin(w, "fell")
	var parts := PackedInt32Array()
	var notch := 0.0
	var notch_first := 0.0
	var shiver := 0.0
	var seen_fall := false
	var stump_hid := 0
	var stump_out := 0
	var fell_at := -1.0
	var swung := -1.0
	var lay_at := -1.0
	var mid_save := ""
	var late_save := ""
	t0 = 0.0
	while w.act == "fell" and t0 < 40.0:
		t0 += await _frame(m)
		var pt: int = part_of.call(u)
		if u.anim == "fell" and pt > 0 and (parts.is_empty() or parts[-1] != pt):
			parts.append(pt)
			swung = t0 if pt == 3 and swung < 0.0 else swung
		if fe._notch.has(t):
			var wd := (fe._notch[t][0] as Node3D).transform.basis.x.length()
			if notch_first == 0.0:
				notch_first = wd
			notch = maxf(notch, wd)
		if fe._shake.has(t):
			shiver = maxf(shiver, absf(Felling.shiver_at(float(fe._shake[t][0]), float(fe._shake[t][2]))))
		var job: Felling.Job = fe.jobs.get(u.serial)
		if job != null and job.hits == 2 and mid_save == "":
			mid_save = g.save_text()
		var f = fe._fall_of(t)
		if f != null and f.dir != Vector2.ZERO:   # the stump is not seen before the trunk has left it
			var on_stump: bool = Felling.lean_at(f.t) <= Felling.OFF
			var hid: bool = tr._falling.has(t.y * Terrain.N + t.x)
			var drawn := 0
			for key: int in tr._cleared:
				drawn += 0 if tr._paved.has(key) or tr._falling.has(key) else 1
			if on_stump:
				stump_hid += 1
			else:
				stump_out += 1
			if on_stump != hid or tr._stump_mm.visible_instance_count != drawn:
				bad.append("the stump is shown under the standing trunk, or not when the trunk has left it (lean %.2f, hidden %s, %d of %d stumps)" % [Felling.lean_at(f.t), hid, tr._stump_mm.visible_instance_count, drawn])
		if f != null and f.landed and lay_at < 0.0:
			lay_at = t0
		if f != null and not seen_fall:
			seen_fall = true
			fell_at = t0
			late_save = g.save_text()
			fall_ok.call(f, u.pos, "by hand")
			if f.dir == Vector2.ZERO:
				bad.append("by hand at the jungle's edge the tree has no way to fall")
			if not tr.is_cleared(t.x, t.y):
				bad.append("the tree tips and the tile is not yet felled")
			wood = float(g.res["kayu"]) - fe.brought   # (the stores go up and down by themselves all the while)
			if f.node == null or f.node.multimesh.mesh != mm.mesh or f.node.multimesh.instance_count != 1 or fe._tree(t).size() > 0:
				bad.append("the falling tree is not one thing of its own, or stands in the forest as well")
			if (tr._plants.plant_transform(f.e[0], f.e[1]) as Transform3D).basis.x != Vector3.ZERO:
				bad.append("the falling tree still has its place among the forest's plants")
	var took := t0
	var st: Vector2 = tr._stump(t.y * Terrain.N + t.x)
	print("FELL the stump: hidden for %d frames of the tip, shown for %d once the trunk leans past %.2f; it stands %.2f from where the trunk stood" % [stump_hid, stump_out, Felling.OFF, st.distance_to(tr.trunk(t.x, t.y)[0])])
	if stump_hid < 3 or stump_out < 3 or not tr._falling.is_empty() or st.distance_to(tr.trunk(t.x, t.y)[0]) > 0.01:
		bad.append("the tree does not come off its own stump")
	var got = fe.brought
	var want := D.TREE_CHOPS * Felling.load_by_hand()
	print("FELL by hand: one press, %.1f s, parts %s, %d trees down, tile %s, +%.0f wood (a woodcutter's tile: %.0f), notch %.3f -> %.3f, shiver %.4f, tipped at %.1f s" % [took, str(parts), fe.done, "cleared" if tr.is_cleared(t.x, t.y) else "not cleared", got, want, notch_first, notch, shiver, fell_at])
	if fe.done != 1 or cleared_n.call() < n0 + 1 or not tr.is_cleared(t.x, t.y) or not g.cleared.has(t) or g.tree_hp.has(t):
		bad.append("one round did not bring down exactly one tree and clear its tile (%d down)" % fe.done)
	if absf(got - want) > 0.6 or seen_fall and absf(float(g.res["kayu"]) - wood - want) > 40.0:
		bad.append("the wood of a tree felled by hand is %.1f, a woodcutter's tile gives %.1f" % [got, want])
	var big := Felling.BLOW + 0.5 if fe._tips(t) > Felling.ROUND else 0.0   # (a big tree takes a little longer)
	print("FELL pace by hand: the first swing at %.1f s, %.1f s of chopping until it tips, %.1f s until it lies, free again after %.1f s" % [swung, fell_at - swung, lay_at - fell_at, took])
	if took < 5.0 or took > ReviewFell.ROUND + big or fell_at - swung > ReviewFell.SWINGS + big or lay_at - fell_at > ReviewFell.DOWN + big or w.act != "":
		bad.append("the round took %.1f s (%.1f s of chopping, %.1f s to fall) and ends in '%s'" % [took, fell_at - swung, lay_at - fell_at, w.act])
	for need: int in [1, 2, 3, 4, 6, 7, 8, 9]:
		if not parts.has(need):
			bad.append("the felling leaves out part %d (%s)" % [need, str(parts)])
	for k in parts.size() - 1:
		if parts[k + 1] < parts[k] and not (parts[k] == 4 and parts[k + 1] == 3):
			bad.append("the parts of the felling come in the wrong order: %s" % str(parts))
			break
	if notch_first <= 0.0 or notch < notch_first * 1.3:
		bad.append("no notch that grows with the blows (%.3f -> %.3f)" % [notch_first, notch])
	if fe.shivers < 4 or absf(Felling.shiver_at(0.05, 1.0)) < 0.004 or absf(Felling.shiver_at(0.5, 1.0)) > 0.002:
		bad.append("the trunk does not shiver under the axe (%d blows shook it)" % fe.shivers)
	if not seen_fall:
		bad.append("the tree was never seen coming down")
	# the save: before the tree tips it stands, from then on its tile is a clearing; nothing of the felling itself is kept
	var has := func(txt: String) -> bool:
		if txt == "":
			return false
		for c: Array in (JSON.parse_string(txt) as Dictionary).get("cleared", []):
			if int(c[0]) == t.x and int(c[1]) == t.y:
				return true
		return false
	if mid_save == "" or has.call(mid_save) or not has.call(late_save) or not has.call(g.save_text()):
		bad.append("the save does not hold the tree standing before it tips and its tile cleared after")
	# ---- walking off in the middle leaves the tree standing ----
	t0 = 0.0
	while t0 < 5.0:   # (the first one is gone)
		t0 += await _frame(m)
	if not fe.falls.is_empty() or fe.get_child_count() > 0:
		bad.append("%d trees and %d things are left over after the felling" % [fe.falls.size(), fe.get_child_count()])
	var t2 := _by_jungle(m, u, [t], true)
	for n in 40:
		await _frame(m)
	if t2.x < 0 or not tap.call(L.t("act_fell")):
		bad.append("no second tree to fell")
	else:
		t0 = 0.0
		while t0 < 30.0 and (fe.jobs.get(u.serial) == null or (fe.jobs[u.serial] as Felling.Job).hits < 2):
			t0 += await _frame(m)
		if w.act != "fell" or fe.jobs.get(u.serial) == null:
			bad.append("the second felling did not begin")
		w.auto = Vector2(0.0, 1.0)
		t0 = 0.0
		while t0 < 1.5:
			t0 += await _frame(m)
		w.auto = Vector2.INF
		t0 = 0.0
		while t0 < 2.0:
			t0 += await _frame(m)
		var e2: Array = fe._tree(t2)
		var straight: bool = not e2.is_empty() and not fe._shake.has(t2) and fe._fall_of(t2) == null and (tr._plants.plant_transform(e2[0], e2[1]) as Transform3D).is_equal_approx(e2[2])   # (the forest itself is not drawn without a screen: what Felling holds of it)
		print("FELL walked off after two blows: act '%s', the tree %s, %d down and %.0f wood in all, %d things left" % [w.act, "stands" if straight else "does not stand as it stood", fe.done, fe.brought, fe.get_child_count()])
		if w.act != "" or not straight or fe.done != 1 or fe.brought > want + 0.5 or fe.jobs.has(u.serial) or fe.get_child_count() > 0 or g.tree_hp.has(t2) or not tr.is_tree(t2.x, t2.y):
			bad.append("walking off in the middle does not simply stop it")
	# ---- refused: a short run, a protected tile, under a building ----
	t2 = _by_jungle(m, u, [t], true)
	for n in 3:
		await _frame(m)
	var open_now = fe.offer(w)
	g.run = Cabaran.from_save({"id": "rimba"})
	fe._off_t = -9.0
	var in_run = fe.offer(w) if g.run != null else "?"
	g.run = null
	fe._off_t = -9.0
	var key := t2.y * Terrain.N + t2.x
	tr._fellable.erase(key)   # as a landmark's tile is
	var guarded = fe.offer(w)
	tr._fellable[key] = true
	fe._off_t = -9.0
	g.occ[t2] = palace
	var built = fe.offer(w)
	g.occ.erase(t2)
	fe._off_t = -9.0
	print("FELL refused: free '%s', in a Cabaran run '%s', a protected tile '%s', a built tile '%s'" % [open_now, in_run, guarded, built])
	if open_now != "fell" or in_run != "" or guarded == "fell" and fe._off_tile == t2 or built == "fell" and fe._off_tile == t2:
		bad.append("Clear Land is not refused where it must be")
	# ---- a child: no axe, a few sticks ----
	w.leave()
	w.close()
	var kid: Agents.Unit = null
	for c in a.kin:
		if c.age == 0 and c.node.visible and w.can_walk(c):
			kid = c
			break
	if kid == null:
		print("FELL no child about to try")
	else:
		w.open(kid)
		w.walk()
		await _frame(m)
		var kt := _by_jungle(m, kid, [t], true)
		for n in 40:
			await _frame(m)
		var offered: PackedStringArray = acts_of.call()
		g.res["kayu"] = minf(float(g.res["kayu"]), float(g.cap) - 100.0)
		wood = float(g.res["kayu"])
		var ok: bool = tap.call(L.t("act_twigs"))
		var axe := false
		var squat := false
		t0 = 0.0
		for n in 3:
			await _frame(m)
		var gain := 0.0
		while w.act == "twigs" and t0 < 12.0:
			var had := float(g.res["kayu"])
			t0 += await _frame(m)
			if w.act != "twigs":
				gain = float(g.res["kayu"]) - had   # (in the one frame in which the sticks come in)
			axe = axe or kid.anim == "fell" or kid.anim == "chop"
			squat = squat or kid.anim == "squat"
		print("FELL a child: offered %s, %.1f s, wood %+.0f, the tree %s" % [str(offered), t0, gain, "stands" if tr.is_tree(kt.x, kt.y) else "is down"])
		if offered.has(L.t("act_fell")) or not ok or axe or not squat or fe.done != 1 or not tr.is_tree(kt.x, kt.y) or gain < Felling.TWIGS - 0.6 or gain > Felling.TWIGS + 40.0 or w.act != "":
			bad.append("a child does not gather sticks in place of felling")
		w.leave()
		w.close()
	# ---- a woodcutter of the camp in a short run: the same felling, and the game counts as it did, load by load ----
	g.logs.clear()
	g.run = Cabaran.from_save({"id": "rimba", "briefed": false})   # (its clock stands still)
	var camp := _bld(g, "balak")
	var cutter: Agents.Unit = null
	t0 = 0.0
	while camp != null and cutter == null and t0 < 240.0:
		t0 += await _frame(m)
		for c in a.folk:
			if c.work != null and D.B[c.work.id].get("fell", false) and c.state == "chop" and c.timer > 0.9 * (D.CHOP_TIME - Agents.LIFTING) / (g.work_mult() * a._pace(c)) and tr.is_tree(c.tree.x, c.tree.y) and fe._fall_of(c.tree) == null:
				cutter = c
				break
	if cutter == null:
		bad.append("no woodcutter came to a tree in %d s" % int(t0))
	else:
		var ct := cutter.tree
		# (a tile holds D.TREE_CHOPS loads; workmates at the same trunk take theirs first: whoever takes the last one fells it)
		var mates := 0
		for c in a.folk:
			if c != cutter and c.tree == ct and c.state == "chop":
				mates += 1
				c.timer = minf(c.timer, cutter.timer - 0.5)
				fe.jobs.erase(c.serial)   # (planned for the loads the tile had before: one who thought theirs the last would bring it down now)
		g.tree_hp[ct] = 1 + mates
		fe.jobs.erase(cutter.serial)
		print("FELL a woodcutter with %d workmates at the same trunk" % mates)
		# far from the picture, or with Saver on, the tree goes as it always did; before the camera it comes down in full
		m.rig.target = Vector3(cutter.pos.x + 60.0, 0, cutter.pos.y)
		var capped = not fe._fancy(cutter.pos, false, true)
		m.rig.target = Vector3(cutter.pos.x, 0, cutter.pos.y)
		m.rig.zoom = 8.0
		Prefs.low = true
		capped = capped and not fe._fancy(cutter.pos, false, true) and fe._fancy(cutter.pos, true, true)
		Prefs.low = false
		if not capped or not fe._fancy(cutter.pos, false, true):
			bad.append("the falling trees are not kept to those near the camera, and off with Saver")
		parts = PackedInt32Array()
		var pre := false       # it tips before the load is counted
		var paused := false
		var real := false
		var hits := 0
		var load := g.batch(cutter.work)
		t0 = 0.0
		while cutter.state == "chop" and t0 < 30.0:
			t0 += await _frame(m)
			var pt: int = part_of.call(cutter)
			if cutter.state == "chop" and pt > 0 and (parts.is_empty() or parts[-1] != pt):
				parts.append(pt)
			var job: Felling.Job = fe.jobs.get(cutter.serial)
			hits = maxi(hits, job.hits if job != null else 0)
			var f = fe._fall_of(ct)
			if f != null and not pre and tr.is_tree(ct.x, ct.y):
				pre = true
				fall_ok.call(f, cutter.pos, "a woodcutter")
			if f != null and not paused and f.t > 0.5 and tr.is_tree(ct.x, ct.y):
				# the game paused in the middle of the tip: everything stands still, and goes on from there
				paused = true
				Engine.time_scale = 0.0
				await m.get_tree().process_frame   # (the frame under way is still at the old speed)
				await m.get_tree().process_frame
				var tip_t = f.t
				var timer := cutter.timer
				var clock = fe.clock
				var until := Luck.ms() + 1700
				while Luck.ms() < until:
					await m.get_tree().process_frame
				var still: bool = fe._fall_of(ct) == f and is_equal_approx(f.t, tip_t) and fe.jobs.get(cutter.serial) == job and is_equal_approx(fe.clock, clock) and is_equal_approx(cutter.timer, timer) and tr.is_tree(ct.x, ct.y)
				Engine.time_scale = 1.0
				for n in 3:
					await _frame(m)
				var on: bool = fe._fall_of(ct) == f and f.t > tip_t and f.t < tip_t + 0.4 and fe.jobs.get(cutter.serial) == job
				print("FELL paused 1.7 s in the middle of a woodcutter's tip (%.2f s over): it %s, then %s (%.2f s)" % [tip_t, "stands still" if still else "does not stand still", "goes on from there" if on else "does not go on from there", f.t])
				if not still or not on:
					bad.append("pausing in the middle of a tip: the tree stands up again or jumps")
		var f2 = fe._fall_of(ct)
		real = f2 != null and f2.real
		print("FELL a woodcutter: %.1f s, parts %s, %d blows, tips before the load is counted: %s, then '%s' with %.0f %s (a load: %.0f), tile %s" % [t0, str(parts), hits, pre, cutter.state, cutter.loot, cutter.cargo, load, "cleared" if tr.is_cleared(ct.x, ct.y) else "not cleared"])
		for need: int in [3, 6, 7, 8]:
			if not parts.has(need):
				bad.append("a woodcutter's felling leaves out part %d (%s)" % [need, str(parts)])
		# the one who works alone at a trunk, from the first blow of the last load: the brow, the last blow, the creak, the call
		var alone = fe._job(cutter, ct, 6.6, true, false)
		alone.fall_at = 6.6 - Felling.LEAD
		fe._plan(alone)
		fe.jobs.erase(cutter.serial)
		var whole := PackedInt32Array()
		for e2: Array in alone.plan:
			whole.append(int(e2[0]))
		var blows := 0
		for ev: Array in alone.events:
			blows += 1 if str(ev[1]) == "bite" else 0
		print("FELL a woodcutter alone on the last load of %.1f s: parts %s, %d blows" % [alone.span, str(whole), blows])
		if blows < 3 or not whole.has(6) or not whole.has(7) or whole[-1] != 8:
			bad.append("a woodcutter's last load has no time for the blows, the creak and the call")
		if not pre or not real or hits < 2 or not paused:
			bad.append("a woodcutter's tree does not come down with the detail (tips first %s, felled %s, %d blows)" % [pre, real, hits])
		if cutter.state != "haul" or cutter.cargo != "kayu" or absf(cutter.loot - load) > 0.01 or not tr.is_cleared(ct.x, ct.y):
			bad.append("the game does not count a woodcutter's felling as it did")
	g.run = null
	# ---- a woodcutter of the kampung, and how long it all takes ----
	bad.append_array(await ReviewFell.check(m))
	# ---- wherever a tree stands and whoever fells it from wherever: never towards them, never onto a building ----
	var tried := 0
	var sunk := 0
	var by_house := 0
	for j in Terrain.N:
		for i in Terrain.N:
			if not tr.has_trunk(i, j) or (i * 7 + j * 3) % 5 != 0:
				continue
			var c: Vector2 = tr.trunk(i, j)[0]
			var near_house := false
			for dj in range(-2, 3):
				for di in range(-2, 3):
					var b: Game.Bld = g.occ.get(Vector2i(i + di, j + dj))
					near_house = near_house or (b != null and b.id != "jalan" and b.id != "sawah")
			by_house += 1 if near_house else 0
			for k in 8:
				var from := c + Vector2(sin(k * TAU / 8.0), cos(k * TAU / 8.0)) * 0.42
				var d = fe.fall_dir(c, from, 2.2, null)
				tried += 1
				if d == Vector2.ZERO:
					sunk += 1
					continue
				if d.dot((from - c).normalized()) > 0.0:
					bad.append("a tree at %s felled from %s comes down towards them" % [str(c), str(from)])
				var s := 0.25
				while s < 2.5:
					var p = c + d * s
					var b: Game.Bld = g.occ.get(Vector2i(floori(p.x), floori(p.y)))
					if b != null and b.id != "jalan" and b.id != "sawah":
						bad.append("a tree at %s comes down onto a %s" % [str(c), b.id])
						break
					s += 0.25
	# a house in the way: it falls past it; houses all round: it does not fall at all
	var hemmed := Vector2.ONE
	var past := Vector2.ZERO
	t2 = Vector2i(-1, -1)   # a tree with nothing and nobody near it
	for j in range(4, Terrain.N - 4):
		for i in range(4, Terrain.N - 4):
			if t2.x >= 0 or not tr.has_trunk(i, j):
				continue
			var lone := true
			for dj in range(-3, 4):
				for di in range(-3, 4):
					lone = lone and not g.occ.has(Vector2i(i + di, j + dj))
			for c in a.folk:
				lone = lone and c.pos.distance_to(Vector2(i + 0.5, j + 0.5)) > 4.0
			if lone:
				t2 = Vector2i(i, j)
	if t2.x < 0:
		bad.append("no tree stands alone, to try a house in its way")
	else:
		var c2: Vector2 = tr.trunk(t2.x, t2.y)[0]
		var held := {}   # what stands there now, put back afterwards
		var ahead := t2 + Vector2i(0, 2)   # two tiles on, straight where it would fall
		held[ahead] = g.occ.get(ahead)
		g.occ[ahead] = palace
		past = fe.fall_dir(c2, c2 - Vector2(0, 0.42), 2.2, null)
		for dj in range(-3, 4):
			for di in range(-3, 4):
				var q := t2 + Vector2i(di, dj)
				if q != t2 and q != ahead:
					held[q] = g.occ.get(q)
					g.occ[q] = palace
		hemmed = fe.fall_dir(c2, c2 - Vector2(0, 0.42), 2.2, null)
		for q: Vector2i in held:
			if held[q] == null:
				g.occ.erase(q)
			else:
				g.occ[q] = held[q]
		if past == Vector2.ZERO or past.dot(Vector2(0, 1)) > 0.97 or hemmed != Vector2.ZERO:
			bad.append("a house in the way does not turn the tree aside (%s), or houses all round do not keep it from falling (%s)" % [str(past), str(hemmed)])
	print("FELL which way: %d fellings tried (%d trees beside buildings), %d with no room to fall; a house straight ahead: it falls to %s; houses all round: %s" % [tried, by_house, sunk, str(past.snappedf(0.01)), "it sinks where it stands" if hemmed == Vector2.ZERO else str(hemmed)])
	if tried < 40:
		bad.append("too few trees to try the fall on")
	# ---- saved in the middle of a felling, and loaded ----
	u = null
	for c in a.folk:
		if c.node.visible and w.can_walk(c) and c.age == 1 and c.state != "chop" and c.state != "to_tree":
			u = c
			break
	w.open(u)
	w.walk()
	await _frame(m)
	var t3 := _by_jungle(m, u, [t], true)
	for n in 3:
		await _frame(m)
	tap.call(L.t("act_fell"))
	t0 = 0.0
	while t0 < 30.0 and (fe.jobs.get(u.serial) == null or (fe.jobs[u.serial] as Felling.Job).hits < 3):
		t0 += await _frame(m)
	var e3: Array = fe._tree(t3)
	g.SAVE_OFF = false
	g.settled = true
	g.save_game()
	w.leave()
	w.close()
	for b in g.blds:
		if b.node:
			b.node.queue_free()
	g.blds.clear()
	g.occ.clear()
	a.clear_all()
	a.folk.clear()
	var loaded := g.load_game()
	t0 = 0.0
	while t0 < 2.0:
		t0 += await _frame(m)
	var stands: bool = not e3.is_empty() and tr.is_tree(t3.x, t3.y) and not fe._tree(t3).is_empty() and fe._shake.is_empty()
	print("FELL saved after three blows and loaded: %s; the tree %s, the first tile %s, %d jobs, %d falling, %d things" % [loaded, "stands" if stands else "is not as it was", "cleared" if tr.is_cleared(t.x, t.y) else "not cleared", fe.jobs.size(), fe.falls.size(), fe.get_child_count()])
	if not loaded or not stands or not tr.is_cleared(t.x, t.y) or not fe.jobs.is_empty() or not fe.falls.is_empty() or fe.get_child_count() > 0:
		bad.append("a game saved in the middle of a felling does not load cleanly")
	Engine.time_scale = 1.0
	for s in bad:
		print("bad: ", s)
	print("FELL all well" if bad.is_empty() else "FELL %d wrong" % bad.size())

## The kite stand or the congkak board of the place; put down near the palace if there is none yet.
static func _game_place(g: Game, id: String) -> Game.Bld:
	var b := g.find(id)
	if b != null:
		return b
	var mid := g.find("istana").center() if g.find("istana") != null else Vector3(Terrain.N * 0.5, 0, Terrain.N * 0.5)
	var best := Vector2i(-1, -1)
	for j in range(3, Terrain.N - 3):
		for i in range(3, Terrain.N - 3):
			if g.can_place(id, i, j) == "" and (best.x < 0 or Vector2(i, j).distance_to(Vector2(mid.x, mid.z)) < Vector2(best).distance_to(Vector2(mid.x, mid.z))):
				best = Vector2i(i, j)
	return g.place(id, best.x, best.y, true) if best.x >= 0 else null

## --check=eventcam: the camera beside the people of every kind of event, and the window through what stands before them.
## Too long for here: review_event.gd.
static func check_eventcam(m: Node) -> void:
	await ReviewEvent.run(m)

## A place of the picture as the window knows it (a check runs in a window of another size than the picture).
static func _finger(m: Node, at: Vector2) -> Vector2:
	return m.get_viewport().get_final_transform() * at

## A finger put down on the screen and lifted again.
static func _tap(m: Node, at: Vector2) -> void:
	for down: bool in [true, false]:
		var ev := InputEventScreenTouch.new()
		ev.index = 0
		ev.position = _finger(m, at)
		ev.pressed = down
		Input.parse_input_event(ev)
		await m.get_tree().process_frame
		await m.get_tree().process_frame

## --check=games: the two deeds that are played with one's own hands (Play). The kite goes up, is led by a thumb on the
## screen, stays in the picture, rings at a flower, floats when let go and is wound in with a kind word; rain brings it
## down. A round of congkak is played to its end by taps on the holes, the seeds all accounted for at every step, and
## another is left half way. Both leave the villager on their feet with nothing behind them, a line in the diary and
## the deed's cheer; and children still fly kites and sow seeds by themselves. Best with --demo=city.
static func check_games(m: Node) -> void:
	var g: Game = m.game
	var a = g.agents
	var w: Walk = m.walk
	var bo = g.bonds
	var bad := PackedStringArray()
	Anim.ready()
	# ---- the tables ----
	for e: Array in [["wau", "fly", "wau"], ["congkak", "play", "congkak"]]:
		var found := false
		for d: Dictionary in Deeds.of(e[0]):
			if d["id"] == e[1]:
				found = d.get("play", "") == e[2] and Play.make(e[2]) != null
		if not found:
			bad.append("%s/%s is not played by hand" % [e[0], e[1]])
		bad.append_array(Deeds.faults(e[0], Deeds.of(e[0])))
	var texts: Array = [PlayWau.HINT, PlayCongkak.HINT] + PlayWau.WORDS.values() + PlayCongkak.WORDS.values() + PlayCongkak.SAY.values()
	for key: String in ["act_reel", "do_wau", "do_congkak"]:
		if not L.T.has(key):
			bad.append("no words for " + key)
		else:
			texts.append(L.T[key])
	for t: Array in texts:
		if t.size() != 3 or t.has(""):
			bad.append("a text of the games is not in three languages: " + str(t))
		for s: String in t:
			for c in s.length():
				if s.unicode_at(c) > 32 and not m.ui.font.has_char(s.unicode_at(c)):
					bad.append("no '%s' in the font, for: %s" % [s[c], s])
	for an: Array in [["kite", "wau_fly"], ["congkak", "congkak"]]:   # what villagers do by themselves is as it was
		if not Anim.ANIMS.has(an[0]) or (Anim.ANIMS[an[0]]["items"] as Dictionary).get("prop", "") != an[1]:
			bad.append("the animation %s has lost its %s" % an)
	# ---- a villager in hand, a dry day ----
	g.sky.t = 0.2
	g.sky.speed = 0.0
	g.sky.raining = false
	g.sky.next_rain = 9999.0
	g.peace = true
	var t0 := 0.0
	while t0 < 2.0:
		t0 += await _frame(m)
	var kite_at := _game_place(g, "wau")
	var board_at := _game_place(g, "congkak")
	var u: Agents.Unit = null
	for c in a.folk:
		if c.node.visible and w.can_walk(c) and c.age == 1 and c.work != null:
			u = c
			break
	if u == null or kite_at == null or board_at == null:
		bad.append("nobody to take in hand, or nowhere to play (%s, %s)" % [str(kite_at), str(board_at)])
		for b in bad:
			print("bad: ", b)
		print("GAMES %d things wrong" % bad.size())
		return
	w.open(u)
	w.walk()
	var size: Vector2 = w.root.get_viewport_rect().size
	var begin := func(b: Game.Bld) -> Play:   # stand by it, choose the deed from its list as the panel would
		u.pos = Vector2(b.center().x + 0.2, b.center().z + 0.75)
		u.lift = 0.0
		w._place_t = 0.0
		var d := {}
		for e: Array in Deeds.menu(g, b, u):
			if (e[0] as Dictionary).has("play") and e[1] == "":
				d = e[0]
		if d.is_empty():
			return null
		w.do_deed(b, d)
		for k in 200:
			if w.play != null:
				break
			w._drive(u, 0.05)
		return w.play
	# ---- the kite ----
	var zoom_was: float = m.rig.zoom
	var joy_was: float = bo.joy()
	var been := int(bo.places.get("wau", 0))
	var pk := begin.call(kite_at) as PlayWau
	if pk == null:
		bad.append("the kite does not go up: act '%s'" % w.act)
	else:
		t0 = 0.0
		while t0 < 2.5:   # nobody touches anything: up it goes by itself
			t0 += await _frame(m)
		var floats := pk.p
		if floats.y < PlayWau.LOW or w.act != "deed" or u.anim != "kite_led":
			bad.append("left alone the kite is at %s (act '%s', anim '%s')" % [str(floats), w.act, u.anim])
		# a thumb on the screen, pushed to the right and up
		var press := InputEventScreenTouch.new()
		press.index = 0
		press.position = _finger(m, Vector2(80.0, size.y - 110.0))
		press.pressed = true
		Input.parse_input_event(press)
		await _frame(m)
		var drag := InputEventScreenDrag.new()
		drag.index = 0
		drag.position = _finger(m, Vector2(140.0, size.y - 155.0))
		drag.relative = drag.position - press.position
		Input.parse_input_event(drag)
		t0 = 0.0
		var seen := true
		var top := 0.0
		while t0 < 3.0:
			t0 += await _frame(m)
			if not is_instance_valid(pk.kite):
				break
			var sp: Vector2 = m.rig.screen_of(pk.kite.global_position)
			seen = seen and Rect2(Vector2.ZERO, size).grow(-10.0).has_point(sp)
			top = maxf(top, pk.p.y)
		if w.play != pk or pk.p.x < floats.x + 0.5 or top < pk.high - 0.3:
			bad.append("a thumb to the right and up takes the kite from %s to %s (as high as %.1f of %.1f)" % [str(floats), str(pk.p), top, pk.high])
		if not seen:
			bad.append("the kite flies out of the picture")
		if absf(m.rig.tight - 1.0) > 0.01 or m.rig.aim.length() > 0.01:   # (the kite reckons its sky by the watching view)
			bad.append("the walker's nearer view cuts the kite's sky: %.2f of it, shifted by %s" % [m.rig.tight, str(m.rig.aim)])
		if w.act != "deed" or u.pos.distance_to(Vector2(kite_at.center().x + 0.2, kite_at.center().z + 0.75)) > 0.05:
			bad.append("steering the kite walks its flier away")
		var lift := InputEventScreenTouch.new()
		lift.index = 0
		lift.position = drag.position
		lift.pressed = false
		Input.parse_input_event(lift)
		await _frame(m)
		if w.play == pk:
			(pk._blooms[0] as Array)[1] = pk.p   # a flower drifts right into it
			(pk._blooms[0] as Array)[4] = -1.0
			await _frame(m)
			await _frame(m)
			if pk.got < 1:
				bad.append("the kite goes through a flower and nothing comes of it")
			t0 = 0.0
			while t0 < 2.0:
				t0 += await _frame(m)
			if pk.p.y < PlayWau.LOW or pk.p.y > pk.high or absf(pk.p.x) > pk.wide or pk.over:
				bad.append("let go, the kite does not float: %s" % str(pk.p))
			var end_b: Button = null
			for c in w.acts.get_children():
				end_b = c as Button
			if end_b == null or w.acts.get_child_count() != 1:
				bad.append("no button to wind the kite in")
			else:
				await _tap(m, end_b.get_global_rect().get_center())
			await _frame(m)
			if w.play != null or w.act != "" or is_instance_valid(pk.node) and not pk.node.is_queued_for_deletion():
				bad.append("the kite is not wound in: act '%s'" % w.act)
			if w.meet.kind != "place" or w.meet.b != kite_at or not w.meet.said.contains(str(pk.got)):
				bad.append("no kind word after the kite: '%s'" % w.meet.said)
			if int(bo.places.get("wau", 0)) != been + 1 or bo.joy() <= joy_was or u.diary.is_empty() or (u.diary[-1] as Array)[1] != "do_wau":
				bad.append("the kite leaves no cheer or no line in the diary")
			if (u.node.get_meta(&"rig") as Anim.Rig).cue != Vector3.ZERO or u.hold != "" or u.walking:
				bad.append("the kite leaves something behind")
			w.meet.shut()
			t0 = 0.0
			while t0 < 2.5:
				t0 += await _frame(m)
			if absf(m.rig.zoom - zoom_was) > 0.4 or absf(m.rig.target.y) > 0.2:
				bad.append("the view is not given back after the kite: zoom %.1f (was %.1f), height %.2f" % [m.rig.zoom, zoom_was, m.rig.target.y])
		print("GAMES the kite: up to %.1f of %.1f, %d flower, in the picture: %s" % [top, pk.high, pk.got, str(seen)])
		# rain: not to be begun, and one that is up comes down dry
		pk = begin.call(kite_at) as PlayWau
		g.sky.raining = true
		if pk != null:
			w._drive(u, 0.05)
			w._drive(u, 0.05)
		if pk == null or w.play != null or w.act != "" or w.meet.said != PlayWau.WORDS["rain"][L.lang]:
			bad.append("rain does not bring the kite down kindly: '%s'" % w.meet.said)
		w.meet.shut()
		if begin.call(kite_at) != null:
			bad.append("the kite goes up in the rain")
		g.sky.raining = false
		w.meet.shut()
	# ---- congkak: a whole round ----
	been = int(bo.places.get("congkak", 0))
	var pc := begin.call(board_at) as PlayCongkak
	if pc == null:
		bad.append("the congkak board does not come up: act '%s'" % w.act)
	else:
		var warm = bo.points(pc.opp) if pc.opp != null else 0.0
		var taps := 0
		var again := 0
		var lost := false
		var mute := false
		var guard := 0
		await _frame(m)
		await _frame(m)
		if not pc.box.visible or pc.box.size.x > size.x or pc.board.size.x < 300.0 or w.acts.get_child_count() != 0:
			bad.append("the board does not fit the screen: %s on %s" % [str(pc.box.size), str(size)])
		var win: Vector2 = Vector2(m.get_window().size)   # a hole is wide enough for a thumb, in the pixels of the screen itself
		var thumb := absf(pc.spot(0).x - pc.spot(1).x) * win.x / size.x
		if thumb < 48.0 and win.x >= 380.0:
			bad.append("a hole of the board is only %.0f px wide on a screen of %s" % [thumb, str(win)])
		while w.play == pc and not pc.done and guard < 20000:
			guard += 1
			if pc.turn == 0 and pc.hand == 0:
				var l := pc.open(0)
				var pick: int = l[guard % l.size()]
				for i: int in l:
					if pc.good(i, 0):
						pick = i
				var will_again := pc.lands(pick, 0) == PlayCongkak.MINE
				var before := pc.moves
				await _tap(m, pc.spot(pick))
				if pc.moves != before + 1:
					bad.append("a tap on hole %d does nothing" % pick)
					break
				taps += 1
				while w.play == pc and pc.hand > 0:
					w._drive(u, 0.05)
					lost = lost or pc.hand + Array(pc.pits).reduce(func(x: int, y: int) -> int: return x + y, 0) != PlayCongkak.HOLES * PlayCongkak.SEEDS * 2
				if will_again and not pc.done:
					again += 1
					if pc.turn != 0:
						bad.append("the last seed fell into the house and the turn was lost")
			else:
				w._drive(u, 0.05)
				lost = lost or pc.hand + Array(pc.pits).reduce(func(x: int, y: int) -> int: return x + y, 0) != PlayCongkak.HOLES * PlayCongkak.SEEDS * 2
				mute = mute or (pc.turn == 1 and pc.hand > 0 and not pc.done and pc._msg != "theirs")
		var mine := pc.pits[PlayCongkak.MINE]
		var theirs := pc.pits[PlayCongkak.THEIRS]
		if not pc.done or lost or mine + theirs != PlayCongkak.HOLES * PlayCongkak.SEEDS * 2:
			bad.append("the round does not come to its end with every seed in a house: done %s, %d + %d, after %d taps" % [str(pc.done), mine, theirs, taps])
		if again == 0:
			bad.append("never once another go in a whole round")
		if mute:
			bad.append("the other side sows and the board does not say it is their turn")
		for k in 100:   # the board as it ended stays a moment, then the deed winds up by itself
			if w.play == null:
				break
			w._drive(u, 0.05)
		await _frame(m)
		if w.play != null or w.act != "" or u.seat != "" or w.meet.kind != "place" or not w.meet.said.contains(str(mine)) or not w.meet.said.contains(str(theirs)):
			bad.append("no kind word after the round: act '%s', '%s'" % [w.act, w.meet.said])
		if int(bo.places.get("congkak", 0)) != been + 1 or (u.diary[-1] as Array)[1] != "do_congkak":
			bad.append("the round leaves no line in the diary")
		if pc.opp == null or bo.points(pc.opp) <= warm:
			bad.append("a round together brings nobody closer")
		print("GAMES congkak: %d taps, %d times another go, %d to %d with %s" % [taps, again, mine, theirs, a.name_of(pc.opp) if pc.opp != null else "nobody"])
		w.meet.shut()
		# ---- and one left half way ----
		pc = begin.call(board_at) as PlayCongkak
		if pc != null:
			await _frame(m)
			await _frame(m)
			await _tap(m, pc.spot(pc.open(0)[0]))
			for k in 30:
				w._drive(u, 0.05)
			var x: Button = null
			for c in pc.box.find_children("*", "Button", true, false):
				x = c as Button
			await _tap(m, x.get_global_rect().get_center())
			await _frame(m)
		if pc == null or pc.moves != 1 or w.play != null or w.act != "" or w.meet.kind != "place" or w.meet.said == "" or pc.done or (is_instance_valid(pc.box) and not pc.box.is_queued_for_deletion()):
			bad.append("the board cannot be left half way: act '%s', '%s'" % [w.act, w.meet.said])
		w.meet.shut()
		# walking away from the villager altogether takes the game with it
		pc = begin.call(board_at) as PlayCongkak
		w.leave()
		await _frame(m)
		if w.play != null or u.led or (pc != null and is_instance_valid(pc.box) and not pc.box.is_queued_for_deletion()):
			bad.append("letting go of the villager leaves the board on the screen")
		# ---- on the player's own time: the same at three times the speed, and it goes on while the game is paused ----
		w.walk()
		pc = begin.call(board_at) as PlayCongkak
		if pc == null:
			bad.append("no second board to try")
		else:
			await _frame(m)
			await _frame(m)
			Engine.time_scale = 3.0
			var glow := pc._glow
			w._drive(u, 0.15)   # (a twentieth of a second of the player's)
			if absf(pc._glow - glow - 0.05) > 0.005:
				bad.append("at three times the speed the board runs %.1f times as fast" % ((pc._glow - glow) / 0.05))
			Engine.time_scale = 0.0
			await _tap(m, pc.spot(pc.open(0)[0]))
			for k in 400:
				if pc.moves == 1 and pc.hand == 0:
					break
				await _frame(m)
			if pc.moves != 1 or pc.hand > 0:
				bad.append("paused, the board is stuck: %d taps, %d seeds stay in the hand" % [pc.moves, pc.hand])
			Engine.time_scale = 1.0
			# Back on a phone: a step a press, as Escape, and never out of the game
			var steps := PackedStringArray()
			for k in 4:
				m.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
				await _frame(m)
				steps.append("%s%s%s" % [w.mode, "+game" if w.play != null else "", "+word" if w.meet.on() else ""])
			if ",".join(steps) != "walk+word,walk,follow,":
				bad.append("Back, four times: %s" % ",".join(steps))
			print("GAMES Back, four times: the game ends with its word, the word goes, the villager is let go, the card closes (%s)" % ",".join(steps))
		# ---- whoever is walked leaves the kampung in the middle of a round ----
		w.open(u)
		w.walk()
		pc = begin.call(board_at) as PlayCongkak
		if pc != null:
			u.gone = true
			u.led = false
			await _frame(m)
			await _frame(m)
			if w.play != null or w.mode != "" or w.act != "" or not w._deed.is_empty() or (is_instance_valid(pc.box) and not pc.box.is_queued_for_deletion()):
				bad.append("the villager in hand is gone and the board stays: mode '%s', act '%s', game %s" % [w.mode, w.act, str(w.play != null)])
			u.gone = false
			u.state = "idle"
		# ---- or is called away in the middle of one (a fire, a flood, a feast), with two fingers on the screen ----
		w.open(u)
		w.walk()
		pc = begin.call(board_at) as PlayCongkak
		if pc != null:
			for k in 2:
				var on_ := InputEventScreenTouch.new()
				on_.index = k
				on_.position = _finger(m, Vector2(60.0 + 90.0 * k, size.y - 70.0))
				on_.pressed = true
				w._unhandled_input(on_)
			u.director = g.works
			a._held(u)   # (Agents has let go of them before Walk hears of it)
			await _frame(m)
			await _frame(m)
			if w.play != null or w.mode != "follow" or w.act != "" or not w._deed.is_empty() or (is_instance_valid(pc.box) and not pc.box.is_queued_for_deletion()):
				bad.append("the villager in hand is called away and the board stays: mode '%s', act '%s', game %s" % [w.mode, w.act, str(w.play != null)])
			if not w._fingers.is_empty():
				bad.append("the fingers of a walk that is over are waited for in the next")
			u.director = null
			a._held(u)
		w.close()
		# ---- or with a cat on their lap, or a line in the water ----
		var puss := Kin.Pet.new()
		for what: String in ["pet", "fish"]:
			w.open(u)
			w.walk()
			w.act = what
			if what == "pet":
				puss.held = true
				w._cat = puss
			else:
				g.finds.cast({"kind": "river", "at": u.pos + Vector2(1, 0)})
			u.director = g.works
			a._held(u)
			await _frame(m)
			await _frame(m)
			if w.act != "" or puss.held or g.finds.fishing():
				bad.append("called away with '%s' in hand: act '%s', the cat is %s, a line is out: %s" % [what, w.act, "held" if puss.held else "free", str(g.finds.fishing())])
			u.director = null
			a._held(u)
			w.close()
		# ---- sitting back (the eye, then play) with the kite up ----
		for how in 2:
			w.open(u)
			w.walk()
			pk = begin.call(kite_at) as PlayWau
			if pk == null:
				bad.append("the kite does not go up again")
				break
			await _frame(m)
			if how == 0:
				m.moments.start_tour()
			else:
				w.follow()
			await _frame(m)
			await _frame(m)
			if w.mode == "walk" or w.play != null or u.led or w.act != "" or (is_instance_valid(pk.node) and not pk.node.is_queued_for_deletion()):
				bad.append("sitting back (%d) with the kite up: mode '%s', led %s, game %s" % [how, w.mode, str(u.led), str(w.play != null)])
			m.moments.stop_tour()
			w.close()
		# ---- the view comes down from the sky again, however the kite ended ----
		w.open(u)
		w.walk()
		pk = begin.call(kite_at) as PlayWau
		if pk != null:
			t0 = 0.0
			while t0 < 1.5:
				t0 += await _frame(m)
			var raised: float = m.rig.target.y
			w.close()
			t0 = 0.0
			while t0 < 3.0:
				t0 += await _frame(m)
			if raised < 0.2 or absf(m.rig.target.y) > 0.05:
				bad.append("after the kite the view stays raised: %.2f while it flew, %.2f afterwards" % [raised, m.rig.target.y])
			print("GAMES the view: %.2f up with the kite, %.2f afterwards" % [raised, m.rig.target.y])
	# ---- children by themselves: the kite and the board as before ----
	w.close()
	Engine.time_scale = 4.0
	g.sky.t = 0.45   # school is out
	var kids: Array = []
	t0 = 0.0
	while t0 < 40.0 and kids.size() < 3:
		t0 += await _frame(m)
		kids.clear()
		for c in a.kin:
			if c.age == 0 and not c.gone and c.node.visible and c.director == null and not a._held(c) and c.state != "sleep" and c.state != "home":
				kids.append(c)
	for c: Agents.Unit in kids.slice(0, 3):   # whatever they were at is over, as it would be in a while anyway
		if a.kith._of.has(c):
			a.kith._end(a.kith._of[c])
	if kids.size() < 3:
		print("GAMES only %d children free to play: their games are not watched" % kids.size())
	else:
		var c0: Vector2 = a.open_near(g.door((kids[0] as Agents.Unit).home), 4.0)
		a.kith._begin("kite", [kids[0]], c0, [Vector2.ZERO], ["kite 36 f225"], 36.0)
		var c1: Vector2 = a.open_near(g.door((kids[1] as Agents.Unit).home) + Vector2(1.5, 0.5), 4.0)
		a.kith._begin("congkak", [kids[1], kids[2]], c1, [Vector2(-0.186, 0), Vector2(0.186, 0)], ["congkak 60 f90 clk=1", "congkak_b 60 f-90 clk=1"], 48.0)
		var flew := false
		var sowed := false
		t0 = 0.0
		while t0 < 60.0 and not (flew and sowed):
			t0 += await _frame(m)
			flew = flew or (kids[0] as Agents.Unit).anim == "kite"
			sowed = sowed or ((kids[1] as Agents.Unit).anim == "congkak" and (kids[2] as Agents.Unit).anim == "congkak_b")
		if not flew or not sowed:
			bad.append("children by themselves: kite %s, congkak %s" % [str(flew), str(sowed)])
		print("GAMES children by themselves: a kite %s, a round of congkak %s" % [str(flew), str(sowed)])
	Engine.time_scale = 1.0
	for b in bad:
		print("bad: ", b)
	print("GAMES all well" if bad.is_empty() else "GAMES %d things wrong" % bad.size())


## Every panel fits (--check=panels): each one there is a way to open, on six shapes of screen and in the three languages,
## lies wholly inside the screen with nothing cut or too small to press, and its last item can be brought into view. Then a finger on the settings: a drag that
## begins on a tile, a button or a text scrolls and presses nothing, a tap presses, the page stays where it was when it is
## made again, the bars for sound still go sideways, and the wheel scrolls. Last the ways out (Back, Escape), turns of
## the screen and pages over a walk (ReviewMenus.steps). Best with --demo=city.
static func check_panels(m: Node) -> void:
	var g: Game = m.game
	var ui: UI = m.ui
	var bad := PackedStringArray()
	var keep := [L.lang, Prefs.sound, Prefs.music, Prefs.vol_sound, Prefs.vol_music, Prefs.low, m.get_window().size]
	Input.emulate_touch_from_mouse = true   # (without a screen to touch, lists do not listen to fingers)
	ui.set_speed(0)
	g.run = null
	# ---- something to show in every panel ----
	for k in 6:
		g.orders.ask()
	g.studies["almanac"] = 1.0
	g.study_now = "physic"
	ui.board_top = []
	for k in 50:
		ui.board_top.append({"id": 9000 + k, "name": "Kampung %d" % k, "score": 5000 - k, "parts": g.score_parts()})
	var who: Agents.Unit = null
	for u in g.agents.folk:
		if who == null and u.work != null and g.bonds.can_be_me(u):
			who = u
	m.walk.become(who)
	for u in g.agents.folk:
		if u != who:
			g.bonds.add(u, 40.0)
	var hy = g.hayat
	var rec := {}
	for u in g.agents.folk:
		if u != who and u.work != null and u.wed <= 0 and hy.offer(u, "y_neighbour"):
			hy.choose(u, "help")
			hy.die(u, "age")
			rec = hy.gone[-1]
			break
	var hall := g.find("istana")
	var bare := PackedStringArray()
	for id: String in D.ORDER:   # one of every building the town has not got (the market, the academy...)
		if not D.is_decor(id) and not D.tool(id) and g.find(id) == null:
			g.place(id, hall.i, hall.j, true)
			if g.find(id) == null:
				bare.append(id)
	for e: Array in [["market", g.market()], ["academy", g.academy()], ["planner", g.planner_ok()], ["orders", not g.orders.open.is_empty()], ["memorial", not rec.is_empty()], ["me", g.bonds.my_unit()]]:
		if not e[1]:
			bare.append(e[0])
	var port: String = Story.ORIGIN.keys()[0]
	g.ship = {"kind": Story.ORIGIN[port]["kind"], "from": port, "t": 10.0, "docked": true, "deals": g.make_deals(Story.ORIGIN[port]["kind"])}
	if not bare.is_empty():
		bad.append("nothing to show for " + ", ".join(bare))
	var kinds := {}
	for b in g.blds:
		if not kinds.has(b.id) or (b.slots > 0 and b.workers > kinds[b.id].workers):
			kinds[b.id] = b
	# ---- every way in ----
	var ways: Array = [["settings", ui.open_settings], ["log", ui.open_log], ["licences", func() -> void: About.open(ui)], ["the engine's parts", func() -> void: About.open(ui, "parts")], ["cloud", ui.open_cloud],
		["cloud with a code", func() -> void:
			m.cloud.code = "KMPG7H2QXR4T"
			ui.open_cloud()
			m.cloud.code = ""],
		["board", ui.open_board], ["a township on the board", func() -> void: ui.open_board_entry(ui.board_top[0], 1)],
		["kampungs", func() -> void:
			ui.open_kampungs()
			for k in 7:
				ui.sheet_body.add_child(ui._kampung_row({"id": "x%d" % k, "name": "Kampung Bunga Raya", "site": 1, "day": 48, "pop": 86, "time": 1.0, "bad": false, "code": ""}, func() -> void: pass))],
		["heroes", ui.open_heroes], ["town", ui.open_town], ["orders", ui.open_orders], ["trade", ui.open_trade],
		["market", ui.open_market], ["studies", ui.open_studies], ["planner", ui.open_planner],
		["the planner asking before every road is taken up", func() -> void: ui.pui.ask()], ["the planner with the roads up and its plan to pave anew", func() -> void: ReviewRepave.panel(m)],
		["feast", func() -> void: ui.fui.open_feast()], ["year", func() -> void: ui.fui.open_year()], ["a day of the calendar", func() -> void: FestCard.open(ui.fui, "gawai")], ["name", func() -> void: ui.book.pick_name()],
		["life", func() -> void: ui.book.open_life(who)], ["me", func() -> void: ui.book.open_me()], ["memorial", func() -> void: ui.book.open_memorial(rec)]]
	for t: Array in BookUI.TABS:
		ways.append(["book, " + str(t[0]), func() -> void: ui.book.open(t[0])])
	for cat: String in D.CATS:
		ways.append(["build, " + cat, func() -> void:
			ui.build_cat = cat
			ui.open_build()])
	for id: String in kinds:
		ways.append(["info, " + id, func() -> void: ui.open_info(kinds[id])])
	var seen := 0
	var slid := {}
	var pages_slid := {}
	var ks = g.kisah   # the story told to its end, with two parts handed over in its third chapter
	ks.jump(Kisah.N - 1, 0)
	ks.pick(0)
	ks._finish(func() -> Vector3: return Vector3.INF)
	var cast_now = ks.toks()
	for r: String in ["a", "e"]:
		ks.passes.append([2, r, cast_now.get(r, "n:melayu:0:1"), cast_now.get("t", "n:melayu:1:2")])
	for size: Vector2i in [Vector2i(390, 844), Vector2i(844, 390), Vector2i(1998, 892), Vector2i(1280, 720), Vector2i(640, 360), Vector2i(768, 1024)]:
		m.get_window().size = size
		for lang in 3:
			L.lang = lang
			ui.rebuild()
			for k in 3:
				await _frame(m)
			var vp := ui.root.get_viewport_rect().size
			if (vp.x > vp.y) != (size.x > size.y) or absf(vp.x / vp.y - float(size.x) / size.y) > 0.02:
				bad.append("the screen is %s for %s" % [vp, size])
			for way: Array in ways:
				(way[1] as Callable).call()
				for k in 5:
					await _frame(m)
				seen += 1
				var at := "%s at %dx%d in %s" % [way[0], size.x, size.y, L.NAMES[lang]]
				if not ui.sheet.visible:
					bad.append(at + " did not open")
					continue
				var r := ui.sheet.get_global_rect()
				if r.position.x < 4.0 or r.position.y < ui._top_bottom or r.end.x > vp.x - 4.0 or r.end.y > vp.y - 4.0:
					bad.append("%s is cut off: %d..%d of %d high, %d..%d of %d wide" % [at, r.position.y, r.end.y, vp.y, r.position.x, r.end.x, vp.x])
				for t in ReviewMenus.inside(ui.sheet, Rect2(Vector2.ZERO, vp)):
					bad.append(at + ": " + t)
				var last := _last_item(ui.sheet_body)
				var lists: Array[ScrollContainer] = []
				var up: Node = last
				while up != ui.sheet:
					if up is ScrollContainer and (up as ScrollContainer).vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
						lists.append(up)
					up = up.get_parent()
				var moving := 0
				for sc in lists:
					sc.scroll_vertical = 100000
					moving += 1 if sc.scroll_vertical > 0 else 0
				await _frame(m)
				if moving > 1:
					bad.append(at + " has a list that scrolls in a list that scrolls")
				if moving > 0:
					slid["%s %s" % [way[0], "upright" if size.y > size.x else "sideways"]] = true
				var e := last.get_global_rect().end.y
				var room := r
				for sc in lists:
					room = room.intersection(sc.get_global_rect())
				if e > minf(room.end.y, vp.y) + 1.0:
					bad.append("%s: its last item ends at %d and cannot be brought above %d" % [at, e, minf(room.end.y, vp.y)])
				ui.close_sheet()
			# the stores that drop down from the top, and the cards with a story
			ui.open_stores()
			for k in 4:
				await _frame(m)
			var pops: Array = [["the stores", ui.pop_panel.get_global_rect()]]
			ui.close_pop()
			if size.y != 892 and size.y != 720:   # (as high as the others)
				for k: String in Cards.CARDS:
					ui.show_card(Cards.title(k, lang), Cards.body(k, lang), Cards.era(k, lang))
					for f in 3:
						await _frame(m)
					pops.append(["card " + k, ui._card_pan.get_global_rect()])
					ui._card_dim.free()
			# the pages of the story, the longest of them: the head and the cross stay, the foot can be brought up
			for pg: Array in [["chapter 6 read again", func() -> void: ui.kui.reread(Kisah.N - 1)], ["a chapter with two hand-overs", func() -> void: ui.kui.reread(2)], ["the last page", ui.kui.open]]:
				(pg[1] as Callable).call()
				for f in 3:
					await _frame(m)
				var at := "%s at %dx%d in %s" % [pg[0], size.x, size.y, L.NAMES[lang]]
				if not ui.card_open():
					bad.append(at + " does not open")
					continue
				var sc := ui._card_box.get_parent() as ScrollContainer
				pops.append([pg[0], ui._card_pan.get_global_rect()])
				var head_r := ((sc.get_parent() as Control).get_child(0) as Control).get_global_rect()
				if not Rect2(Vector2.ZERO, vp).encloses(head_r) or head_r.size.y < 30.0:
					bad.append("%s: its title and cross are off the screen: %s" % [at, head_r])
				if ui._card_box.get_combined_minimum_size().y > sc.size.y + 1.0:
					pages_slid[str(pg[0])] = true
				sc.scroll_vertical = 100000
				await _frame(m)
				await _frame(m)
				var foot := (ui._card_box.get_child(-1) as Control).get_global_rect().end.y
				if foot > minf(sc.get_global_rect().end.y, vp.y) + 1.0:
					bad.append("%s: its foot ends at %d and cannot be brought above %d" % [at, foot, minf(sc.get_global_rect().end.y, vp.y)])
				ui._card_dim.free()
			for e: Array in pops:
				if not Rect2(Vector2.ZERO, vp).grow(-4.0).encloses(e[1]):
					bad.append("%s at %dx%d in %s is cut off: %s of %s" % [e[0], size.x, size.y, L.NAMES[lang], e[1], vp])
	print("PANELS %d opened (%d kinds, 6 screens, 3 languages); with more than fits: %s" % [seen, ways.size(), ", ".join(slid.keys())])
	print("PANELS pages of the story that slide somewhere: %s" % ", ".join(pages_slid.keys()))
	if not pages_slid.has("chapter 6 read again"):
		bad.append("chapter 6 read again is nowhere taller than the screen: nothing was tried")
	# ---- a finger and a wheel on the settings ----
	m.get_window().size = Vector2i(1998, 892)
	L.lang = 0
	ui.rebuild()
	ui.open_settings()
	for k in 5:
		await _frame(m)
	var list := _list_of(ui)
	if list == null:
		bad.append("the settings do not scroll")
	else:
		for from: String in ["Button", "chip", "sound button", "Button, the game going on"]:
			ui.set_speed(1 if "going" in from else 0)
			var c := _in_settings(ui, from)
			var p := c.get_global_rect().get_center()
			var was := [Prefs.low, L.lang, g.peace, g.santai, Prefs.sound, Prefs.music, ui.sheet_kind]
			var y0 := list.scroll_vertical
			await _swipe(m, p, p + Vector2(4, -170))
			for k in 40:   # it glides on a little
				await _frame(m)
			var y1 := list.scroll_vertical
			print("PANELS a drag that begins on a %s (%s): scrolled %d -> %d" % [from, (c as Button).text.get_slice("\n", 0) if c is Button else "the place", y0, y1])
			if y1 - y0 < 60 and y1 < list.get_v_scroll_bar().max_value - list.size.y - 1.0:
				bad.append("a drag that begins on a %s does not scroll" % from)
			if was != [Prefs.low, L.lang, g.peace, g.santai, Prefs.sound, Prefs.music, ui.sheet_kind]:
				bad.append("a drag that begins on a %s pressed something" % from)
			list.scroll_vertical = 0
			await _frame(m)
		ui.set_speed(0)
		var top_was := list.get_global_rect().position.y
		await _wheel(m, _in_settings(ui, "Button").get_global_rect().get_center())
		if list.scroll_vertical <= 0:
			bad.append("the wheel does not scroll")
		# a tap, far down: pressed, and the page made again just where it was
		list.scroll_vertical = 100000
		for k in 3:
			await _frame(m)
		var y2 := list.scroll_vertical
		var quick := Prefs.auto_cam
		var tile := _tile_of(ui, L.t("auto_cam"))
		list.ensure_control_visible(tile)
		for k in 3:
			await _frame(m)
		y2 = list.scroll_vertical
		var c0 := tile.get_global_rect().get_center()
		await _swipe(m, c0, c0)
		var worst := 0
		for k in 8:
			await _frame(m)
			worst = maxi(worst, absi(_list_of(ui).scroll_vertical - y2)) if _list_of(ui) != null else 999
		print("PANELS a tap: pressed %s, scroll %d -> %d (off by %d at most on the way)" % [Prefs.auto_cam != quick, y2, _list_of(ui).scroll_vertical, worst])
		if Prefs.auto_cam == quick:
			bad.append("a tap on a tile does not press it")
		Prefs.auto_cam = quick
		if y2 < 20 or worst > 2:
			bad.append("after a tile is pressed the settings jump from %d by %d" % [y2, worst])
		# the language makes the whole interface again
		_list_of(ui).scroll_vertical = 40
		for k in 3:
			await _frame(m)
		_tile_of(ui, L.t("lang")).pressed.emit()
		for k in 6:
			await _frame(m)
		if L.lang != 1 or absi(_list_of(ui).scroll_vertical - 40) > 2:
			bad.append("after the language is changed the settings are at %d, not 40" % _list_of(ui).scroll_vertical)
		if absf(_list_of(ui).get_global_rect().position.y - top_was) > 2.0:
			bad.append("the title moved")
		# the sound bar goes sideways
		_list_of(ui).scroll_vertical = 0
		for k in 3:
			await _frame(m)
		var bar: HSlider = ui.sheet_body.find_children("*", "HSlider", true, false)[0]
		var br := bar.get_global_rect()
		await _swipe(m, br.position + br.size * Vector2(0.9, 0.5), br.position + br.size * Vector2(0.4, 0.5))
		print("PANELS the sound bar dragged to the middle: %.2f" % Prefs.vol_sound)
		if absf(Prefs.vol_sound - 0.4) > 0.08 or _list_of(ui).scroll_vertical != 0:
			bad.append("the sound bar does not follow the finger: %.2f" % Prefs.vol_sound)
		# a list inside a panel, in a paused game: it follows the finger too and does not run away
		ui.open_heroes()
		for k in 5:
			await _frame(m)
		var own: ScrollContainer = ui.sheet_body.get_child(0)
		var mid := own.get_global_rect().get_center()
		await _swipe(m, mid, mid + Vector2(0, -60))
		for k in 5:
			await _frame(m)
		print("PANELS the heroes, dragged by 60 in a paused game: %d" % own.scroll_vertical)
		if own.scroll_vertical < 10 or own.scroll_vertical > 80:
			bad.append("the list of heroes does not follow the finger: %d" % own.scroll_vertical)
		ui.open_settings()
		for k in 5:
			await _frame(m)
		# another page begins at its top, and so do the settings when they are opened anew
		_list_of(ui).scroll_vertical = 100
		await _frame(m)
		ui.close_sheet()
		ui.open_settings()
		for k in 5:
			await _frame(m)
		if _list_of(ui).scroll_vertical != 0:
			bad.append("the settings opened anew do not begin at the top")
	ui.close_sheet()
	Prefs.sound = keep[1]; Prefs.music = keep[2]; Prefs.vol_sound = keep[3]; Prefs.vol_music = keep[4]; Prefs.low = keep[5]
	bad.append_array(await ReviewMenus.steps(m, who, rec))   # (last: the two it looks at die in it)
	L.lang = keep[0]; Prefs.sound = keep[1]; Prefs.music = keep[2]; Prefs.vol_sound = keep[3]; Prefs.vol_music = keep[4]; Prefs.low = keep[5]
	m.get_window().size = keep[6]
	Prefs.save_all()
	for b in bad:
		print("bad: " + b)
	print("PANELS all well" if bad.is_empty() else "PANELS %d wrong" % bad.size())

## What lies lowest in a panel: the last thing shown, inside a list of its own if it ends with one.
static func _last_item(at: Control) -> Control:
	var last: Control = at
	for c in at.get_children():
		if c is Control and (c as Control).is_visible_in_tree() and not c.is_queued_for_deletion() and (c as Control).size.y > 0.0 and not c is ScrollBar:
			last = c
	return _last_item(last) if last is ScrollContainer or (last is VBoxContainer and last != at) else last

## The list the settings lie in, if it has further to go.
static func _list_of(ui: UI) -> ScrollContainer:
	var up: Node = ui.sheet_body
	while up != ui.sheet:
		if up is ScrollContainer:
			return up
		up = up.get_parent()
	return null

static func _tile_of(ui: UI, word: String) -> Button:
	for b: Button in ui.sheet_body.find_children("*", "Button", true, false):
		if b.text.begins_with(word + "\n"):
			return b
	return null

static func _in_settings(ui: UI, what: String) -> Control:
	if what.begins_with("Button"):
		return _tile_of(ui, L.t("peace"))
	if what == "chip":
		return ui.sheet_body.get_child(0).get_child(0)
	return ui.sheet_body.get_child(1).get_child(0)   # the button beside the sound bar

## A finger comes down at `a`, moves to `b` in small steps and is lifted, as the phone reports it.
static func _swipe(m: Node, a: Vector2, b: Vector2) -> void:
	var to := m.get_viewport().get_screen_transform() as Transform2D
	var down := InputEventScreenTouch.new()
	down.position = to * a
	down.pressed = true
	Input.parse_input_event(down)
	await _frame(m)
	if a != b:
		for k in 10:
			var mv := InputEventScreenDrag.new()
			mv.position = to * a.lerp(b, (k + 1) / 10.0)
			mv.relative = to.basis_xform((b - a) / 10.0)
			Input.parse_input_event(mv)
			await _frame(m)
	var up := InputEventScreenTouch.new()
	up.position = to * b
	Input.parse_input_event(up)
	await _frame(m)

static func _wheel(m: Node, at: Vector2) -> void:
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_WHEEL_DOWN
		ev.pressed = down
		ev.position = (m.get_viewport().get_screen_transform() as Transform2D) * at
		ev.global_position = ev.position
		Input.parse_input_event(ev)
	for k in 3:
		await _frame(m)


## A picture in the middle of a check (which otherwise runs undrawn).
static func _shoot(m: Node, name_: String) -> void:
	RenderingServer.render_loop_enabled = true
	await _snap(m, name_, 3)
	RenderingServer.render_loop_enabled = false

## --check=view: walking as a villager — the view comes down and nearer without a jump and goes back when the walk is over,
## nothing turns as one steers, the stick and a tap mean on the screen what they seem to, a talk brings both faces nearer,
## the zoom is the player's and is kept, and away from a walk the camera is what it always was. Best with --demo=city.
## With a real screen and --shot it takes pictures of a walk in town, in the fields, by the water, afloat, in the woods and
## at night (--old=1: the same places in the watching view, to compare).
static func check_view(m: Node) -> void:
	var g: Game = m.game
	var a = g.agents
	var w: Walk = m.walk
	var rig: CamRig = m.rig
	var v = w.view
	var bad := PackedStringArray()
	var draw: bool = DisplayServer.get_name() != "headless" and m.arg("shot") != ""
	Anim.ready()
	g.sky.t = 0.22
	g.sky.speed = 0.0
	g.sky.raining = false
	g.sky.next_rain = 9999.0
	if not draw:
		m.get_window().size = Vector2i(390, 844)   # a phone held upright
	for n in 6:
		await _frame(m)
	var s := rig.vp_size()
	print("VIEW a screen of ", s)
	var tall := maxf(1.0, s.y / s.x)
	# what the camera has always done, to be held against it
	var old_dir := func(z: float) -> Vector3:
		return Vector3(CamRig.DIR.x, lerpf(CamRig.DIR.y, CamRig.LOW_Y, smoothstep(CamRig.FAR, CamRig.CLOSE, z)), CamRig.DIR.z).normalized()
	var as_ever := func(what: String) -> void:
		var z := rig.zoom
		var look := rig.target + Vector3(0, 0.28 * smoothstep(CamRig.FAR, CamRig.CLOSE, z), 0)
		rig.refresh()
		if absf(rig.cam.size - z * tall) > 0.0001 or rig.dir().distance_to(old_dir.call(z)) > 0.00001 or rig.cam.position.distance_to(look + old_dir.call(z) * 90.0) > 0.0005:
			bad.append("%s, zoom %.1f: the view is not what it was (size %.3f for %.3f, walk %.2f, tight %.2f, aim %s)" % [what, z, rig.cam.size, z * tall, rig.walk, rig.tight, str(rig.aim)])
	for z: float in [CamRig.ZOOM_MIN, 3.6, 6.0, 11.0, 30.0]:
		rig.zoom = z
		as_ever.call("watching the kampung")
	# ---- somebody to walk as, out in the open ----
	var u: Agents.Unit = null
	for f in a.folk:
		if w.can_walk(f) and f.age == 1 and f.node.visible:
			u = f
			break
	if u == null:
		print("bad: nobody to walk as")
		return
	var n_ := Terrain.N
	var free := PackedByteArray()   # the tiles one can stand on
	free.resize(n_ * n_)
	for k in n_ * n_:
		@warning_ignore("integer_division")
		free[k] = 1 if k % n_ > 0 and k / n_ > 0 and w.stand(Vector2(k % n_ + 0.5, k / n_ + 0.5), 0.0) > -0.5 else 0
	var around := func(c: Vector2i, r: int) -> Array:   # [buildings, trees, tiles one can stand on] round a tile
		var bl := {}
		var trees := 0
		var ok := 0
		for j in range(c.y - r, c.y + r + 1):
			for i in range(c.x - r, c.x + r + 1):
				var b: Game.Bld = g.occ.get(Vector2i(i, j))
				if b != null and b.id != "jalan" and b.id != "sawah":
					bl[b] = true
				if g.terrain.tufts.has(j * n_ + i) and not g.occ.has(Vector2i(i, j)) and not g.terrain.is_cleared(i, j):
					trees += 1
				ok += free[j * n_ + i]
		return [bl.size(), trees, ok]
	var town := Vector2i(-1, -1)
	var field := Vector2i(-1, -1)
	var woods := Vector2i(-1, -1)
	var best := [-1.0, -1.0, -1.0]
	for j in range(4, n_ - 4):
		for i in range(4, n_ - 4):
			var c := Vector2i(i, j)
			if free[j * n_ + i] == 0 or (g.occ.has(c) and (g.occ[c] as Game.Bld).id != "jalan"):
				continue
			var r: Array = around.call(c, 2)
			if float(r[0]) > best[0]:
				best[0] = float(r[0])
				town = c
			if int(r[0]) == 0 and int(r[2]) >= 20 and float(r[2]) - float(r[1]) > best[1]:
				best[1] = float(r[2]) - float(r[1])
				field = c
			if int(r[0]) == 0 and int(r[2]) >= 9 and float(r[1]) > best[2]:
				best[2] = float(r[1])
				woods = c
	print("VIEW town at %s (%d buildings round it), open ground at %s, woods at %s (%d tiles of trees)" % [str(town), int(best[0]), str(field), str(woods), int(best[2])])
	if town.x < 0 or field.x < 0:
		print("bad: no town or no open ground here")
		return
	var wait := func(secs: float, watch := false) -> Array:   # [the fastest the picture grew or shrank (per second), the fastest the view travelled (tiles a second), how far it turned]
		var t := 0.0
		var out := [0.0, 0.0, 0.0]
		var size := rig.cam.size
		var look := rig.target + rig.aim
		var yaw := atan2(rig.cam.global_transform.basis.z.x, rig.cam.global_transform.basis.z.z)
		var span := 0.0
		if draw:   # (drawn in software a frame takes seconds: the glides are run through undrawn)
			for k in int(secs / 0.1):
				v.frame(0.1)
				w._duck(0.1)
				rig.target = Vector3(u.pos.x, 0, u.pos.y)
			for k in 4:
				await _frame(m)
			return out
		while t < secs:
			var dt: float = await _frame(m)
			t += dt
			span += dt
			if watch and span >= 0.1:   # (over a tenth of a second: single frames are not timed evenly)
				out[0] = maxf(out[0], absf(log(rig.cam.size / size)) / span)
				out[1] = maxf(out[1], (rig.target + rig.aim).distance_to(look) / span)
				size = rig.cam.size
				look = rig.target + rig.aim
				span = 0.0
			out[2] = maxf(out[2], absf(angle_difference(yaw, atan2(rig.cam.global_transform.basis.z.x, rig.cam.global_transform.basis.z.z))))
		return out
	var put := func(q: Vector2) -> void:
		u.pos = q
		u.lift = 0.0
		u.vel = 0.0
		a._place(u)
		rig.target = Vector3(q.x, 0, q.y)
	var here := Vector2(field.x + 0.5, field.y + 0.5)
	if draw:   # pictures only: checking is for the build, without a screen
		v.off = m.arg("old") != ""
		var bt = w.boat
		var spots: Array = [["town", Vector2(town.x + 0.5, town.y + 0.5), 0.22], ["field", here, 0.22], ["woods", Vector2(woods.x + 0.5, woods.y + 0.5), 0.3],
			["night", Vector2(town.x + 0.5, town.y + 0.5), 0.78], ["water", bt.bank(bt.pos) if bt.pos != Vector2.INF else here, 0.22]]
		w.open(u)
		w.walk()
		for e: Array in spots:
			if (e[1] as Vector2).x < 0.0 or (m.arg("spots") != "" and not (e[0] in m.arg("spots").split(","))):
				continue
			g.sky.t = e[2]
			put.call(e[1])
			rig.zoom = Walk.CLOSE
			await wait.call(2.4)
			await _shoot(m, e[0])
			if e[0] == "field":
				for f in a.folk:
					if f != u and f.node.visible and Walk.speaks(f) and f.director == null and f.age == 1:
						a.take(f)
						f.pos = here + Vector2(0.55, -0.25)
						f.lift = 0.0
						f.gr = 1.0
						a._place(f)
						w.meet.open_talk(f)
						await wait.call(2.6)
						await _shoot(m, "talk")
						w.meet.shut()
						break
			if e[0] == "water" and bt.pos != Vector2.INF:
				w._acts_key = "-"
				await wait.call(0.3)
				w._do("boat")
				for k in 16:   # (the step aboard wants the people's own clock)
					await _frame(m)
				await wait.call(3.0)
				await _shoot(m, "boat")
				bt.toggle_sail()
				w.auto = Vector2(0.3, 1.0)
				for k in 12:
					await _frame(m)
				w.auto = Vector2.INF
				await wait.call(3.5)
				await _shoot(m, "sail")
		w.close()
		print("VIEW pictures taken")
		return
	w.open(u)
	w.follow()
	put.call(here)
	rig.zoom = Walk.CLOSE
	await wait.call(1.5)
	put.call(here)
	await wait.call(0.5)
	as_ever.call("following somebody")
	var size0 := rig.cam.size
	var pitch0 := rig.cam.rotation.x
	var tall_on := func() -> float:   # how much of the screen's height the walker takes up
		var p := u.node.position
		return (rig.screen_of(p).y - rig.screen_of(p + Vector3(0, 0.62, 0)).y) / s.y
	var was := float(tall_on.call())
	# ---- into the walk: down and in, gliding ----
	v.off = true   # (first in hand and standing still, then the view)
	w.walk()
	put.call(here)
	await wait.call(1.0)
	as_ever.call("walking, with the walk's view held back")
	v.off = m.arg("old") != ""
	var first: Array = await wait.call(0.22, true)
	var rest: Array = await wait.call(2.5, true)
	var now := float(tall_on.call())
	print("VIEW into the walk: the picture %.2f of what it was, the walker %.3f of the screen's height (%.3f before), view %.1f° lower; fastest %.2f /s, %.2f tiles/s, turned %.5f" % [
		rig.cam.size / size0, now, was, rad_to_deg(rig.cam.rotation.x - pitch0), maxf(first[0], rest[0]), maxf(first[1], rest[1]), maxf(first[2], rest[2])])
	if not v.off:
		if v.k < 0.999 or rig.cam.size > size0 * 0.72:
			bad.append("walking, the view is not nearer: %.2f of the watching view (k %.2f)" % [rig.cam.size / size0, v.k])
		if now < 0.125 or now < was * 1.4:
			bad.append("the walker takes up only %.3f of the screen's height (%.3f when watched)" % [now, was])
		if rig.cam.rotation.x <= pitch0 + deg_to_rad(1.0):
			bad.append("walking, the view is no lower")
		if float(first[0]) > 0.5 or float(first[1]) > 0.6:
			bad.append("the walk begins with a jump: %.2f /s, %.2f tiles/s in the first moment" % [first[0], first[1]])
		if float(rest[0]) > 1.6 or float(rest[1]) > 1.6:
			bad.append("the view hurries down: %.2f /s, %.2f tiles/s" % [rest[0], rest[1]])
		if maxf(first[2], rest[2]) > 0.0001:
			bad.append("the view turns on the way down")
		var mid := rig.screen_of(u.node.position + Vector3(0, 0.3, 0))
		if absf(mid.x - s.x * 0.5) > s.x * 0.04 or mid.y < s.y * 0.5 or mid.y > s.y * 0.66:
			bad.append("the walker stands at %s of a screen of %s: not a little below the middle" % [str(mid), str(s)])
		if w._see_r * 2.0 > 0.62 * rig.cam.size / tall or w._see_r < 0.4:
			bad.append("the window through what stands in the way is %.2f tiles wide, the screen %.2f" % [w._see_r * 2.0, rig.cam.size / tall])
	# ---- the stick: right is right, up is up, and nothing turns ----
	var yaw0 := atan2(rig.cam.global_transform.basis.z.x, rig.cam.global_transform.basis.z.z)
	for e: Array in [[Vector2(1, 0), "right"], [Vector2(0, -1), "up"], [Vector2(-1, 0), "left"], [Vector2(0, 1), "down"]]:
		put.call(here)
		await wait.call(0.3)
		var from := u.pos
		w.auto = e[0]
		var moved: Array = await wait.call(1.2, true)
		w.auto = Vector2.INF
		var d3 := Vector3(u.pos.x - from.x, 0, u.pos.y - from.y)
		var bs := rig.cam.global_transform.basis
		var on_screen := Vector2(d3.dot(bs.x), -d3.dot(bs.y))
		if d3.length() < 0.5 or on_screen.normalized().dot(e[0]) < 0.995:
			bad.append("the stick %s moves the walker %s on the screen (%.2f tiles)" % [e[1], str(on_screen.normalized()), d3.length()])
		if float(moved[2]) > 0.0001 or float(moved[0]) > 0.05:
			bad.append("steering %s the view turns or pumps: %.5f, %.3f /s" % [e[1], moved[2], moved[0]])
		var lag := rig.screen_of(u.node.position + Vector3(0, 0.3, 0))
		if lag.x < s.x * 0.2 or lag.x > s.x * 0.8 or lag.y < s.y * 0.3 or lag.y > s.y * 0.8:
			bad.append("walking %s the walker gets to %s of a screen of %s" % [e[1], str(lag), str(s)])
	await wait.call(0.6)
	if absf(angle_difference(yaw0, atan2(rig.cam.global_transform.basis.z.x, rig.cam.global_transform.basis.z.z))) > 0.0001:
		bad.append("the view has turned")
	# ---- a tap lands where it seems to ----
	for f: Vector2 in [Vector2(0.5, 0.5), Vector2(0.2, 0.3), Vector2(0.85, 0.7), Vector2(0.4, 0.9)]:
		var sp := f * s
		var on_ground := rig.ground_at(sp)
		var ray := rig.ray_at(sp)
		var eng := rig.cam.unproject_position(on_ground)
		if absf(on_ground.y) > 0.001 or rig.screen_of(on_ground).distance_to(sp) > 0.5 or eng.distance_to(sp) > 1.0 or rig.screen_of(ray[0] + ray[1] * 40.0).distance_to(sp) > 0.5:
			bad.append("a tap at %s lands at %s (drawn at %s)" % [str(sp), str(rig.screen_of(on_ground)), str(eng)])
	var head := rig.cam.unproject_position(u.node.position + Vector3(0, 0.5, 0))
	if rig.screen_of(u.node.position + Vector3(0, 0.5, 0)).distance_to(head) > 1.0:
		bad.append("the walker is drawn at %s and taken to be at %s" % [str(head), str(rig.screen_of(u.node.position + Vector3(0, 0.5, 0)))])
	# ---- a talk: a little nearer, both faces in what the panel leaves free ----
	put.call(here)
	var other: Agents.Unit = null
	for f in a.folk:
		if f != u and f.node.visible and Walk.speaks(f) and f.director == null and f.age == 1:
			other = f
			break
	if other != null:
		a.take(other)
		other.pos = here + Vector2(0.55, -0.25)
		other.lift = 0.0
		other.gr = 1.0   # they wait
		a._place(other)
		await wait.call(0.8)
		var alone := rig.cam.size
		w.meet.open_talk(other)
		var talk: Array = await wait.call(2.4, true)
		var top := w.card.position.y + w.card.size.y if s.x <= s.y * 1.2 else 0.0
		var low = w.meet.box.position.y if s.x <= s.y * 1.2 else s.y
		print("VIEW a talk: the picture %.2f of the walk's, faces at %s and %s between %.0f and %.0f" % [rig.cam.size / alone, str(rig.screen_of(u.node.position + Vector3(0, 0.5, 0))), str(rig.screen_of(other.node.position + Vector3(0, 0.5, 0))), top, low])
		if not v.off:
			if rig.cam.size > alone * 0.9:
				bad.append("a talk does not bring the view nearer: %.2f" % (rig.cam.size / alone))
			for f: Agents.Unit in [u, other]:
				for h: float in [0.0, 0.6]:
					var at := rig.screen_of(f.node.position + Vector3(0, h, 0))
					if at.x < 12.0 or at.x > s.x - 12.0 or at.y < top or at.y > low:
						bad.append("talking, %s (height %.1f) is at %s: not in the free part of the screen (%.0f..%.0f)" % ["the walker" if f == u else "the other", h, str(at), top, low])
			if float(talk[0]) > 1.0 or float(talk[1]) > 2.0 or float(talk[2]) > 0.0001:
				bad.append("the view hurries to a talk: %.2f /s, %.2f tiles/s, turned %.5f" % [talk[0], talk[1], talk[2]])
		w.meet.shut()
		await wait.call(2.4)
		if absf(rig.cam.size - alone) > alone * 0.02 or v.look > 0.01:
			bad.append("after the talk the view stays near: %.2f" % (rig.cam.size / alone))
	# ---- for others: ease closer to a point, and back ----
	var spot := Vector3(here.x + 1.2, 0, here.y - 1.2)
	var alone2 := rig.cam.size
	v.closer(spot)
	var to: Array = await wait.call(2.6, true)
	var seen := rig.screen_of(spot + Vector3(0, rig.lift(), 0))
	if not v.off:
		if rig.cam.size > alone2 * 0.9 or seen.distance_to(Vector2(s.x * 0.5, s.y * (0.5 + WalkCam.LOW))) > s.y * 0.03:
			bad.append("closer(): the picture is %.2f of the walk's and the point at %s" % [rig.cam.size / alone2, str(seen)])
		if float(to[0]) > 1.0 or float(to[1]) > 2.6 or float(to[2]) > 0.0001:
			bad.append("closer() hurries: %.2f /s, %.2f tiles/s, turned %.5f" % [to[0], to[1], to[2]])
	v.closer(spot, 0.0)
	await wait.call(2.4)
	if not v.off and (absf(rig.cam.size - alone2) > alone2 * 0.02 or rig.screen_of(spot + Vector3(0, rig.lift(), 0)).distance_to(Vector2(s.x * 0.5, s.y * (0.5 + WalkCam.LOW))) > s.y * 0.03):
		bad.append("closer(point, 0) should only look there: %.2f, %s" % [rig.cam.size / alone2, str(rig.screen_of(spot))])
	v.back()
	await wait.call(2.6)
	if absf(rig.cam.size - alone2) > alone2 * 0.02 or rig.screen_of(u.node.position).distance_to(Vector2(s.x * 0.5, s.y * 0.5)) > s.y * 0.2:
		bad.append("back(): the view does not come home to the walker")
	# ---- the zoom is the player's, within bounds, and kept ----
	var pinch := func(f: float, times: int) -> void:
		for k in times:
			var ev := InputEventMagnifyGesture.new()
			ev.factor = f
			w._unhandled_input(ev)
	pinch.call(0.6, 12)
	await wait.call(0.3)
	var out := rig.cam.size
	if absf(rig.zoom - WalkCam.FAR) > 0.001 or (not v.off and absf(out - WalkCam.FAR * tall) > 0.01):
		bad.append("pinched right out the zoom is %.2f and the picture %.2f (the watching view at %.1f: %.2f)" % [rig.zoom, out, WalkCam.FAR, WalkCam.FAR * tall])
	var last := rig.cam.size
	for k in 14:   # in again by degrees: nearer every time, never a step back
		pinch.call(1.12, 1)
		rig.refresh()
		await _frame(m)
		if rig.cam.size > last + 0.0001:
			bad.append("pinching in, the picture grew wider at zoom %.2f" % rig.zoom)
		last = rig.cam.size
	pinch.call(1.5, 8)
	if absf(rig.zoom - CamRig.ZOOM_MIN) > 0.001:
		bad.append("pinched right in the zoom is %.2f" % rig.zoom)
	pinch.call(1.0 / 1.25, 1)
	var mine := rig.zoom
	if absf(v.chosen - mine) > 0.001:
		bad.append("the zoom chosen is %.2f, kept as %.2f" % [mine, v.chosen])
	# ---- out of the walk: up and away again, gliding, to the view there always was ----
	await wait.call(0.5)
	w.leave()
	u.gr = 4.0   # (stands a while)
	var up1: Array = await wait.call(0.22, true)
	var up2: Array = await wait.call(2.4, true)
	print("VIEW out of the walk: fastest %.2f /s, %.2f tiles/s, turned %.5f; walk %.2f tight %.2f" % [maxf(up1[0], up2[0]), maxf(up1[1], up2[1]), maxf(up1[2], up2[2]), rig.walk, rig.tight])
	if float(up1[0]) > 0.5 or float(up1[1]) > 0.6 or float(up2[0]) > 1.6 or float(up2[1]) > 1.6 or maxf(up1[2], up2[2]) > 0.0001:
		bad.append("the walk ends with a jump: %.2f /s, %.2f tiles/s at first, then %.2f /s, %.2f tiles/s" % [up1[0], up1[1], up2[0], up2[1]])
	if rig.walk != 0.0 or rig.tight != 1.0 or rig.aim != Vector3.ZERO:
		bad.append("after the walk the view keeps something of it: walk %.3f, tight %.3f, aim %s" % [rig.walk, rig.tight, str(rig.aim)])
	as_ever.call("after a walk")
	if not v.off and absf(Prefs.walk_zoom - mine) > 0.001:
		bad.append("the zoom chosen is not written down for next time: %.2f" % Prefs.walk_zoom)
	rig.zoom = 7.0
	w.walk()
	a.take(u)
	await wait.call(3.2)
	if absf(rig.zoom - mine) > 0.08:
		bad.append("walking again the zoom goes to %.2f, not to the %.2f chosen" % [rig.zoom, mine])
	w.close()
	await wait.call(2.0)
	for z: float in [CamRig.ZOOM_MIN, 3.6, 11.0]:
		rig.zoom = z
		as_ever.call("with nobody in hand")
	Prefs.walk_zoom = 0.0
	for x in bad:
		print("bad: ", x)
	print("VIEW all well" if bad.is_empty() else "VIEW %d things wrong" % bad.size())

## --check=front: whatever the player's own villager does can be seen. Every deed of every building that stands here (two of
## each, turned as they are), come to from the camera's side and from the door; lending a hand; a line in the water; picking
## something up. Measured: the angle between where they look and the way to the camera, that they stand where one can stand,
## that they got there, and that their own building is not between them and us unless its window is open. --old=1: as it was.
## With a real screen and --shot: pictures of a few deeds instead.
static func check_front(m: Node) -> void:
	var g: Game = m.game
	var a = g.agents
	var w: Walk = m.walk
	var rig: CamRig = m.rig
	var bad := PackedStringArray()
	var draw: bool = DisplayServer.get_name() != "headless" and m.arg("shot") != ""
	Anim.ready()
	Front.off = m.arg("old") != ""
	w.view.off = Front.off
	g.sky.t = 0.22
	g.sky.speed = 0.0
	g.sky.raining = false
	g.sky.next_rain = 9999.0
	for n in 6:
		await _frame(m)
	var u: Agents.Unit = null
	for f in a.folk:
		if w.can_walk(f) and f.age == 1 and f.node.visible:
			u = f
			break
	if u == null:
		print("bad: nobody to walk as")
		return
	w.open(u)
	w.walk()
	var off_cam := func() -> float:   # degrees between where they look and the way to the camera
		var yw := u.node.rotation.y
		return rad_to_deg(absf(Front.CAM.angle_to(Vector2(sin(yw), cos(yw)))))
	var put := func(q: Vector2, look: Vector2) -> void:
		w._rise()
		u.pos = q
		u.lift = maxf(0.0, w.stand(q, 0.0))
		u.vel = 0.0
		u.gr = 0.0
		u.node.rotation.y = a.yaw(look)
		w._joy_v = Vector2.ZERO
		a._place(u)
	var run := func(secs: float) -> void:
		for k in int(secs / 0.05):
			w._drive(u, 0.05)
			a._place(u)
	# ---- the deeds ----
	var per := {}
	var done := 0
	var behind := 0
	var worst := 0.0
	var moved := 0
	var late := 0
	var shots: Array = []
	for b in g.blds:
		if b.mesh == null or b.woe != "" or g.works.is_site(b) or int(per.get(b.id, 0)) >= 2:
			continue
		var l: Array = Deeds.of(b.id).filter(func(d: Dictionary) -> bool: return d.get("do", "") != "crew" and d.get("do", "") != "about" and d.get("do", "") != "serve")
		if l.is_empty():
			continue
		var r := Rect2(b.i, b.j, b.w(), b.d())
		var mid := Vector2(b.center().x, b.center().z)
		var starts: Array = []
		for q: Vector2 in [Vector2(r.end.x + 0.4, mid.y), Vector2(mid.x, r.end.y + 0.4), g.door(b)]:   # as one comes to it: from our side, or by the door
			if w.stand(q, 0.0) > -0.5 and (starts.is_empty() or q == g.door(b)) and not (g.occ.get(a._tile(q)) != null and (g.occ[a._tile(q)] as Game.Bld).id != "jalan" and g.occ[a._tile(q)] != b):
				starts.append(q)
		if starts.is_empty():
			continue
		per[b.id] = int(per.get(b.id, 0)) + 1
		for d: Dictionary in l:
			for q: Vector2 in starts:
				put.call(q, mid - q)
				w._begin_deed(b, d, false)
				var placed: bool = not w._deed_to.is_empty() and not d.has("spot")
				var t := 0.0
				while w.act == "deed" and (u.walking or w.act_t < 0.9) and t < 9.0:
					run.call(0.05)
					t += 0.05
				if w.act != "deed":
					continue   # (it could not be done here: no free place, nothing to serve)
				done += 1
				var ang := float(off_cam.call())
				var most := 70.0
				if d.get("anim", "") in Front.KEEP or (u.seat != "" and u.seat != "floor"):
					most = 181.0   # these keep their way
				elif u.seat == "floor":
					most = 90.0
				if most < 181.0:
					worst = maxf(worst, ang)
				if ang > most + 0.5:
					behind += 1
					if behind <= 6 or not Front.off:
						bad.append("%s (turned %d), %s: seen at %.0f° from behind the %s" % [b.id, b.turn, d["id"], ang, "shoulder" if ang < 120.0 else "back"])
				if u.seat == "" and not d.has("spot") and (w.stand(u.pos, u.lift) < -0.5 or Terrain.water_dist(u.pos.x, u.pos.y) < -0.05 and a.pier_at(u.pos) == null and not g.terrain.bridge.has(a._tile(u.pos)) and not g.occ.has(a._tile(u.pos))):
					bad.append("%s, %s: done at %s, where nobody can stand" % [b.id, d["id"], str(u.pos)])
				if placed:
					moved += 1
					if u.pos.distance_to(w._deed_to[0]) > 0.12:
						late += 1
						bad.append("%s, %s: did not get to its place at the front (%.2f short after %.1f s)" % [b.id, d["id"], u.pos.distance_to(w._deed_to[0]), t])
					elif t > 4.0:
						bad.append("%s, %s: %.1f s on the way to its place" % [b.id, d["id"], t])
					if Walk._enter(r, u.pos, Front.CAM) >= 0.0:
						bad.append("%s, %s: its own building stands between them and us" % [b.id, d["id"]])
				if draw and shots.size() < 7 and q == starts[0] and not shots.any(func(e: Array) -> bool: return e[0] == b.id or e[1] == d["anim"]) and placed == not Front.off:
					shots.append([b.id, d["anim"], b, d, q])
	print("FRONT %d deeds done at %d buildings: %d seen from behind, the furthest turned away %.0f°; %d done at the front of the building (%d did not get there)" % [done, per.size(), behind, worst, moved, late])
	if done < 60:
		bad.append("only %d deeds could be tried" % done)
	if draw:
		if m.arg("old") != "":   # the same ones as in the pictures after
			shots.clear()
			for e: String in m.arg("which").split(",", false):
				for b in g.blds:
					if b.id == e.get_slice(":", 0):
						for d: Dictionary in Deeds.of(b.id):
							if d["id"] == e.get_slice(":", 1) and shots.all(func(x: Array) -> bool: return x[0] != b.id):
								var mid := Vector2(b.center().x, b.center().z)
								var q := Vector2(b.i + b.w() + 0.4, mid.y)
								shots.append([b.id, d["anim"], b, d, q if w.stand(q, 0.0) > -0.5 else Vector2(mid.x, b.j + b.d() + 0.4)])
		var names := PackedStringArray()
		for e: Array in shots:
			var b: Game.Bld = e[2]
			names.append("%s:%s" % [b.id, e[3]["id"]])
			put.call(e[4], Vector2(b.center().x, b.center().z) - e[4])
			rig.target = Vector3(u.pos.x, 0, u.pos.y)
			rig.zoom = Walk.CLOSE
			w._begin_deed(b, e[3], false)
			for k in 120:   # (drawn in software a frame takes seconds: gone through undrawn)
				if w.act != "deed" or (not u.walking and w.act_t > 1.5):
					break
				run.call(0.05)
			for k in 40:
				w.view.frame(0.1)
				w._duck(0.1)
				rig.target = Vector3(u.pos.x, 0, u.pos.y)
			for k in 4:
				w.act_t = minf(w.act_t, 1.5)   # (it lasts until the picture is taken)
				await _frame(m)
			await _shoot(m, "deed_" + b.id)
		print("FRONT pictures of ", ",".join(names))
		return
	# ---- lending a hand ----
	var hands := 0
	var hid := 0
	for b in g.blds:
		if not w.can_help(b, u) or int(per.get("w:" + b.id, 0)) >= 1:
			continue
		per["w:" + b.id] = 1
		put.call(g.door(b), Vector2(b.center().x, b.center().z) - g.door(b))
		if w._near_work() != b:
			continue
		w._do("work")
		var seen := 0
		var n := 0
		var far := 0.0
		for k in 400:   # twenty seconds of it
			run.call(0.05)
			if w.act != "work":
				break
			if not u.walking and u.beat != null and u.vel < 0.05 and (u.seat == "" or u.seat == "floor"):
				n += 1
				far = maxf(far, float(off_cam.call()))
				seen += 1 if float(off_cam.call()) <= 95.0 else 0
		if n > 20:
			hands += 1
			if seen < n * 0.8:   # (a moment to turn is allowed)
				hid += 1
				if hid <= 4 or not Front.off:
					bad.append("lending a hand at the %s: seen from behind %d times in %d (up to %.0f°)" % [b.id, n - seen, n, far])
	print("FRONT a hand lent at %d workplaces: at %d of them mostly seen from behind" % [hands, hid])
	# ---- a line in the water, and something picked up ----
	put.call(Vector2(1, 1), Vector2(1, 1))
	var fished := 0
	var bt = w.boat
	var from = bt.bank(bt.pos) if bt.pos != Vector2.INF else Vector2.INF
	if from != Vector2.INF:
		for k in 8:
			var way := Vector2.RIGHT.rotated(k * TAU / 8.0)
			put.call(from, way)
			w._way = way
			w._do("cast")
			if w.act != "fish":
				continue
			run.call(1.5)
			fished += 1
			if float(off_cam.call()) > 95.0:
				bad.append("fishing towards %s: seen at %.0f°" % [str(way), off_cam.call()])
	var picks := 0
	for i in g.finds.spots.size():
		var sp: Dictionary = g.finds.spots[i]
		if sp.get("off", false) or g.finds.picked.has(i) or picks >= 6:
			continue
		var p: Vector2 = sp["p"]
		for side: Vector2 in [Vector2(0.3, 0.3), Vector2(-0.3, 0.3)]:   # come to from our side: they would bend down with their back to us
			if w.stand(p + side, 0.0) < -0.5:
				continue
			put.call(p + side, -side)
			if g.finds.near(u.pos) != i:
				continue
			w._do("pick")
			run.call(0.6)
			if w.act != "pick":
				continue
			picks += 1
			if float(off_cam.call()) > 70.5:
				bad.append("picking up a %s: seen at %.0f°" % [sp["id"], off_cam.call()])
			w._rise()
			break
	print("FRONT fished %d ways, picked up %d things" % [fished, picks])
	if fished == 0 or picks == 0:
		bad.append("no fishing or nothing to pick up could be tried")
	w.close()
	for x in bad:
		print("bad: ", x)
	print("FRONT all well" if bad.is_empty() else "FRONT %d things wrong" % bad.size())

# ---------- the loading screen ----------

## Sits just under the loading screen and counts the taps that get past it (--check=loading).
class LdProbe extends Node:
	var got := 0
	func _init() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
	func _process(_dt: float) -> void:
		if get_index() != get_parent().get_child_count() - 1:
			get_parent().move_child(self, -1)   # asked before the game is (the loading screen, when up, goes behind it again)
	func _input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed:
			got += 1

static var _ld_bad := 0
static var _ld_sent := 0
static var _ld_text := ""   # the kampung as it would be saved, the moment it stood whole

## 10. how long the first start still takes (HowLong): what it says while a fast computer, a phone and a slow one do the work, each in its
## own time. Never more than before, in steps of five or ten, never before there is something to go by, nothing far from the truth.
static func _ld_how_long() -> void:
	var ids: Array = ["fall", "ground", "water", "diorama", "diorama", "crown", "diorama_leaf", "blaze", "patch", "backdrop", "sky_dome", "soles", "flag_cloth",
		"plain", "plain", "diorama_both", "diorama_both", "diorama_see", "diorama_leaf_see", "crown_see"]
	for k in 46:
		ids.append("plain")
	ids.append_array(["diorama_bloom", "diorama_hang", "diorama_grave"])
	var all := 0.0
	var land := 0.0   # what the first half of them come to: that is drawn in any case, in seven pieces, when the time was up before
	for k in ids.size():
		all += HowLong.weight(ids[k])
		if k < 35:
			land = all
	for unit: float in [0.01, 0.05, 0.15, 0.4, 0.9]:   # seconds for the least piece of work
		for other in 3:   # as thought; the large ones half as dear as thought; twice as dear
			var luck := RandomNumberGenerator.new()
			luck.seed = 7 + other
			var w := HowLong.new(all, 45.0, land)
			var now := 0.3
			var told: Array = []
			for id: String in ids:
				if now > 45.0:
					break
				var dear: float = [1.0, 0.5, 2.0][other] if HowLong.weight(id) > 5.0 else 1.0
				now += 0.03 + unit * HowLong.weight(id) * dear * luck.randf_range(0.8, 1.25)
				w.did(HowLong.weight(id), now)
				told.append([now, w.said(), w.share()])
			if w.done < land:
				var piece := (land - w.done) / 7.0
				for k in 7:
					now += unit * piece * 0.5
					w.did(piece, now)
					told.append([now, w.said(), w.share()])
			var end := now + unit * all * 0.035
			var off := 0.0
			for k in told.size():
				var s: int = told[k][1]
				if s > 0 and (s % 5 != 0 or s > 60 and s % 10 != 0):
					_ld_fail("how long: it says %d seconds" % s)
				if s >= 0 and (told[k][0] < HowLong.SOONEST or k == 0):
					_ld_fail("how long: a number after %.1f s, with nothing to go by" % told[k][0])
				if k > 0 and (told[k - 1][1] >= 0 and (s > told[k - 1][1] or s < 0) or told[k][2] < told[k - 1][2]):
					_ld_fail("how long: %s and then %s" % [told[k - 1], told[k]])
				if s >= 0:
					off = maxf(off, absf(s - (end - told[k][0])))
			print("  how long: %.2f s a piece, %s: %.0f s in all, it was %.0f s off at the most" % [unit, ["as thought", "the large ones cheap", "the large ones dear"][other], end, off])
			if off > 5.0 + 0.35 * end:
				_ld_fail("how long: %.0f s off in a wait of %.0f" % [off, end])
			if end > 12.0 and told.all(func(e: Array) -> bool: return e[1] <= 0):
				_ld_fail("how long: it never said anything in a wait of %.0f s" % end)

## The scenes behind the loading words: all there, for a wide screen and an upright one, light enough; one after the other by the
## clock, melting while pictures come quickly and a plain change when they do not; the words on their dark ground, inside the
## screen; and nothing of it on the Saver or after a start that fell over: there the emblem stands with its kite, as before.
static func _ld_scenes(tree: SceneTree) -> void:
	var bytes := 0
	for id: String in Loading.SCENES:
		for shape: String in ["wide", "tall"]:
			var raw := FileAccess.get_file_as_bytes(Loading.SCENE % [id, shape])
			var img := Image.new()
			bytes += raw.size()
			if raw.is_empty() or img.load_webp_from_buffer(raw) != OK or img.get_size() != (Vector2i(1600, 900) if shape == "wide" else Vector2i(900, 1600)):
				_ld_fail("the scene %s for a %s screen is missing or of another size" % [id, shape])
	print("  the scenes: %d files, %d KB" % [Loading.SCENES.size() * 2, bytes >> 10])
	if bytes > 2000000:
		_ld_fail("the scenes weigh %d KB" % (bytes >> 10))
	var was := tree.root.size
	for size: Vector2i in [Vector2i(1280, 720), Vector2i(720, 1560), Vector2i(720, 720), Vector2i(1560, 720)]:
		tree.root.size = size
		Loading.force = 1
		var wide := size.x >= size.y
		for plain: bool in [false, true]:
			Loading.gentle = plain
			Loading.cover(tree, "enter", "Gunung Kinabalu")
			for k in 3:
				await tree.process_frame
			var me := Loading.it
			if (me._scenes == null) != plain or me._kite.visible != plain:
				_ld_fail("after a start that fell over: %s, the scenes %s, the kite %s" % [plain, me._scenes, me._kite.visible])
			if not plain:
				if (me._scenes._now.get_width() > me._scenes._now.get_height()) != wide:
					_ld_fail("on a screen of %s the picture is %s" % [size, me._scenes._now.get_size()])
				me._face.set_anchors_preset(Control.PRESET_TOP_LEFT)
				me._face.size = Vector2(size) * 720.0 / mini(size.x, size.y)   # (as the window's stretching has it)
				me._place()
				me._tip.text = Loading.ONCE[1] + "\n" + Loading.LEFT[1] % 25
				var y := me._scenes.ground - 1.0
				for c: Control in [me._name, me._line, me._dots, me._tip]:
					if c.position.y < y or c.position.x < 0.0 or c.position.x + c.size.x > me._face.size.x or c.position.y + maxf(c.size.y, c.get_combined_minimum_size().y) > me._face.size.y:
						_ld_fail("on a screen of %s the words lie over one another or beside it: %s" % [size, c.get_rect()])
					y = c.position.y + c.size.y
				# the clock: pictures that come quickly, and pictures that do not
				var sc := me._scenes
				for quick: bool in [true, false]:
					var n0 := Loading.shown.size()
					var t := sc._last
					var gap := 16 if quick else 400
					var most := 0
					var end := t + 4 * Loading.SHOW
					while t < end:
						t += gap
						sc.tend(t, true)
						most = maxi(most, t - sc._since)
					var got := Loading.shown.slice(n0)
					if got.is_empty() or not Array(got).all(func(e: String) -> bool: return e.ends_with(":melt" if quick else ":cut")) or most > Loading.SHOW + Loading.BLEND + 2 * gap:
						_ld_fail("pictures every %d msec: %s, the longest stood %d msec" % [gap, ",".join(got), most])
				# while a phone reads the scripts there is only ever one of them, whatever the pace
				var at := sc._last
				var n1 := Loading.shown.size()
				for k in 300:
					at += 16 if k % 50 < 40 else 2500
					sc.tend(at, true, true)
					if sc._melt < 0 and sc._next != null or sc._now == null:
						_ld_fail("a second scene is held while the scripts are read")
						break
					if k == 0:
						n1 = Loading.shown.size()   # (what had begun to melt is through)
				if Loading.shown.size() - n1 < 5 or not Array(Loading.shown.slice(n1)).all(func(e: String) -> bool: return e.ends_with(":cut")):
					_ld_fail("while the scripts are read: %s" % [Loading.shown.slice(n1)])
			me.queue_free()
			Loading.it = null
			Loading.busy = false
			await tree.process_frame
	Loading.gentle = false
	tree.root.size = was

static func _ld_fail(what: String) -> void:
	print("bad: ", what)
	_ld_bad += 1

static func _ld_tap(tree: SceneTree) -> void:
	var at := tree.root.get_visible_rect().size * 0.5
	for down: bool in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = (tree.root.get_screen_transform() as Transform2D) * at
		ev.global_position = ev.position
		Input.parse_input_event(ev)
	Input.flush_buffered_events()   # now, while what is on the screen is still what the finger saw
	_ld_sent += 1

## What a kampung is, as far as a save holds it: its buildings where they stand, its people, its name.
static func _ld_print(g: Game) -> String:
	var rows := PackedStringArray()
	for b in g.blds:
		rows.append("%s@%d,%d:%d" % [b.id, b.i, b.j, b.lvl])
	rows.sort()
	return "%s site %d %s | %s" % [g.kid, Terrain.site_id, g.story.name, ",".join(rows)]

## Waits until the game stands again after `go` was called on it, tapping and pressing Back all the while, and looks
## at what the loading screen did. Returns the game's main node as it is afterwards.
##   screen: whether a loading screen is expected at all    old: the main node that is to be replaced by another
static func _ld_through(tree: SceneTree, what: String, screen: bool, from := 0, old: Node = null) -> Node:
	var probe: LdProbe = tree.root.get_node("LdProbe")
	var got0 := probe.got
	var eaten0 := Loading.eaten
	var sent0 := _ld_sent
	var shown0 := maxi(Loading.shown.size() - 1, 0)   # (the first scene came with the cover, before this was called)
	var saved := FileAccess.get_file_as_string(SaveFile.at(SaveFile.PATH))
	var t0 := Time.get_ticks_msec()
	if screen and not (Loading.up() and Loading.busy):
		_ld_fail("%s: the work was begun without the loading screen" % what)
	var n := 0
	var half := 0
	var empty := 0
	var held: Array[WeakRef] = []   # the scenes' pictures: none of them is to be left when the screen has gone
	_ld_text = ""
	while n < 20000:
		await tree.process_frame
		n += 1
		if Loading.up() and Loading.it._scenes != null:
			var two: Array = [Loading.it._scenes._now, Loading.it._scenes._next]
			empty += int(two[0] == null or (two[0] as Texture2D).get_width() < 900)
			for t: Texture2D in two:
				if t != null and (held.is_empty() or not held.any(func(w: WeakRef) -> bool: return w.get_ref() == t)):
					held.append(weakref(t))
		var m := tree.current_scene
		if _ld_text == "" and not Loading.busy and m != null and m.get("feel") != null and m.get("ui") != null and (m.ui as UI).root != null and (old == null or not is_instance_valid(old) or m != old):
			_ld_text = (m.game as Game).save_text()
		if Loading.up():
			if n % 4 == 1:
				_ld_tap(tree)
			if Loading.busy and m != null and m.get("game") != null:
				# Back, and the app sent to the background, in the middle of it: nothing is written, nothing stops
				m.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
				m.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
				if (m.game as Game).save_game() != "":
					_ld_fail("%s: a kampung half put together was saved" % what)
				half += 1
		elif m != null and m.get("feel") != null and m.get("ui") != null and (m.ui as UI).root != null and not Loading.busy and (old == null or not is_instance_valid(old) or m != old):
			break
	var main := tree.current_scene
	for k in 3:
		await tree.process_frame
	if main == null or n >= 20000:
		_ld_fail("%s: the game did not come back" % what)
		return main
	var marks := Loading.trail.slice(from)
	if not screen:
		if marks.size() > 0:
			_ld_fail("%s: a loading screen where none was wanted (%s)" % [what, ",".join(marks)])
		return main
	# there before the work, a picture between every two pieces, in order, and gone at the end
	var at := -1
	var frame := -1
	var steps := 0
	var order := ["cover"] + Loading.STEPS + ["done", "gone"]
	for e: String in marks:
		var name_ := e.get_slice("@", 0).get_slice(":", 1) if e.contains(":") and not e.begins_with("cover") else e.get_slice("@", 0).get_slice(":", 0)
		var f := int(e.get_slice("@", 1))
		var k := order.find(name_)
		if k <= at:
			_ld_fail("%s: out of order: %s" % [what, ",".join(marks)])
			break
		if e.begins_with("step:") and name_ != "read" and name_ != "light" and f <= frame:   # (those two are not work: the first is said at once, the last is the picture)
			_ld_fail("%s: no picture was drawn before \"%s\" (%s)" % [what, name_, ",".join(marks)])
		steps += 1 if e.begins_with("step:") else 0
		at = k
		frame = f
	if marks.is_empty() or not marks[0].begins_with("cover:") or not marks[marks.size() - 1].begins_with("gone@"):
		_ld_fail("%s: the screen did not come first and go last: %s" % [what, ",".join(marks)])
	if steps < 3:
		_ld_fail("%s: it did not advance: %s" % [what, ",".join(marks)])
	if Loading.up() or tree.root.find_children("*", "Loading", false, false).size() > 0:
		_ld_fail("%s: the loading screen is still there" % what)
	# the scenes: there from the first frame, each the next one in its turn, never an empty screen, and given back
	var seen := Loading.shown.slice(shown0)
	if held.is_empty() or seen.is_empty() or not seen[0].ends_with(":first") or seen[0].get_slice("@", 1).get_slice(":", 0) != marks[0].get_slice("@", 1):
		_ld_fail("%s: no scene in the first frame: %s, covered at %s" % [what, ",".join(seen), marks[0]])
	for k in range(1, seen.size()):
		if (Loading.SCENES.find(seen[k].get_slice("@", 0)) - Loading.SCENES.find(seen[k - 1].get_slice("@", 0)) + Loading.SCENES.size()) % Loading.SCENES.size() != 1:
			_ld_fail("%s: the scenes do not take turns: %s" % [what, ",".join(seen)])
	if empty > 0:
		_ld_fail("%s: %d frames without a picture" % [what, empty])
	if held.any(func(w: WeakRef) -> bool: return w.get_ref() != null):
		_ld_fail("%s: the scenes' pictures are still held" % what)
	print("LOADING %s, the scenes: %s" % [what, " ".join(seen)])
	if Time.get_ticks_msec() - t0 < Loading.STAY:
		_ld_fail("%s: it flashed: gone after %d ms" % [what, Time.get_ticks_msec() - t0])
	# no tap got through, and nothing was written while the kampung was half there
	if probe.got != got0 or Loading.eaten - eaten0 < _ld_sent - sent0 or _ld_sent == sent0:
		_ld_fail("%s: of %d taps %d were swallowed and %d got past" % [what, _ld_sent - sent0, Loading.eaten - eaten0, probe.got - got0])
	if (main.ui as UI).sheet.visible or main.walk.mode != "":
		_ld_fail("%s: a tap during loading opened something in the kampung" % what)
	if FileAccess.get_file_as_string(SaveFile.at(SaveFile.PATH)) != saved and what != "a broken save" and what != "a new place":   # (those two put the file away themselves)
		_ld_fail("%s: the save was written while loading" % what)
	print("LOADING %s: %s; %d taps swallowed, Back pressed %d times, %d ms" % [what, " ".join(marks), _ld_sent - sent0, half, Time.get_ticks_msec() - t0])
	return main

## --check=loading: every way into a kampung, as a player goes them (no start-up switch counts from here on): the
## loading screen is up before the work begins, moves on with a picture between the pieces, lets no tap through and
## goes; Back and the autosave do nothing meanwhile; the kampung is the same as one loaded without the screen; a
## save that cannot be read ends at the title with its message.
static func check_loading(m: Node) -> void:
	var tree := m.get_tree()
	_ld_bad = 0
	var probe := LdProbe.new()
	probe.name = "LdProbe"
	tree.root.add_child(probe)
	# from here on the game is a player's: its own save on this device, and a loading screen
	RenderingServer.render_loop_enabled = DisplayServer.get_name() != "headless"   # (with a screen to draw on, it is drawn: the times in the log are then real)
	Loading.args = {"moments": ""}
	Game.SAVE_OFF = false
	SaveFile.slot = ""
	if (m.game as Game).save_game() == "":
		_ld_fail("the town could not be saved")
	var town := _ld_print(m.game)
	# 1. the game is started: from the first scene, through the reading of the scripts, to the title
	Loading.force = 1
	var from := Loading.trail.size()
	tree.change_scene_to_file("res://boot.tscn")
	for k in 3:
		await tree.process_frame
	m = await _ld_through(tree, "the start", true, from)
	if m == null or m.ui.title == null or m.playing or not m.game.settled:
		_ld_fail("the start does not end at the title with the kampung behind it")
	elif _ld_print(m.game) != town:
		_ld_fail("the kampung read at the start is another one")
	if not Loading.trail[from].begins_with("cover:boot"):
		_ld_fail("the start was not covered from its first frame: " + Loading.trail[from])
	# 2. Cozy, continuing: the kampung is there already, so no screen, and at once
	from = Loading.trail.size()
	m.ui._leave_title()
	m.start_play()
	if not m.playing or Loading.up() or Loading.trail.size() != from:
		_ld_fail("going on from the title is not at once")
	# the probe itself works: a tap now arrives
	_ld_tap(tree)
	for k in 3:
		await tree.process_frame
	if probe.got != 1:
		_ld_fail("the check cannot tell a tap that arrives (%d)" % probe.got)
	m.ui.close_sheet()
	m.walk.close()
	# 3. a new place: another land is laid out
	from = Loading.trail.size()
	m.found(1)
	m = await _ld_through(tree, "a new place", true, from)
	if m == null or Terrain.site_id != 1 or not m.playing or not m.terrain.whole or m.game.terrain != m.terrain or m.process_mode != Node.PROCESS_MODE_INHERIT:
		_ld_fail("the new place is not played")
	if Shelf.count() != 1:
		_ld_fail("the town was not kept when the new place was begun")
	m.fx._tend()   # (twice a second it looks whether the land is another one)
	var lost := 0
	for p: Vector3 in m.fx._flutter_at:
		lost += int(m.terrain.tile(int(p.x), int(p.z)) != Terrain.GRASS)
	if lost > 0 or m.fx._flutter_at.is_empty():
		_ld_fail("butterflies of the old place in the trees and the water of the new one: %d of %d" % [lost, m.fx._flutter_at.size()])
	var hamlet := _ld_print(m.game)
	# 4. My kampungs: back to the town
	from = Loading.trail.size()
	if not m.open_kampung(Shelf.list()[0]["id"]):
		_ld_fail("the town could not be opened again")
	m = await _ld_through(tree, "my kampungs", true, from)
	if m == null or not m.playing or _ld_print(m.game) != town:
		_ld_fail("my kampungs: not the town as it was left")
	# 5. a Cabaran run, and 6. home again from it
	from = Loading.trail.size()
	m.go_run(str(Cabaran.ALL.keys()[0]))
	m = await _ld_through(tree, "a short run", true, from)
	if m == null or m.game.run == null or not m.playing:
		_ld_fail("the short run did not begin")
	from = Loading.trail.size()
	m.go_home()
	m = await _ld_through(tree, "home again", true, from)
	if m == null or m.game.run != null or m.ui.title == null or _ld_print(m.game) != town:
		_ld_fail("home again: not at the title with the town")
	# 7. the same kampung without the screen (as the checks and a very fast device get it)
	Loading.force = 0
	from = Loading.trail.size()
	m.go_home()
	m = await _ld_through(tree, "without the screen", false, from, m)
	if m == null or _ld_print(m.game) != town:
		_ld_fail("with and without the loading screen the kampung is not the same")
	var plain := _ld_text
	Loading.force = 1
	from = Loading.trail.size()
	m.go_home()
	m = await _ld_through(tree, "with the screen", true, from)
	var a: Dictionary = Shelf.parse(plain)
	var b: Dictionary = Shelf.parse(_ld_text)
	var differ := PackedStringArray()
	for k: String in a:
		if k != "time" and k != "t" and JSON.stringify(a[k]) != JSON.stringify(b.get(k)):   # (the hour it was written, and the hour of the kampung's day)
			differ.append("%s: %s / %s" % [k, JSON.stringify(a[k]).left(160), JSON.stringify(b.get(k)).left(160)])
	print("LOADING the save read with and without the screen: %d parts, differing: %s" % [a.size(), " ; ".join(differ) if differ.size() > 0 else "none"])
	if a.size() < 20 or differ.size() > 0:
		_ld_fail("read with the loading screen, the kampung would be saved differently")
	# 8. a save that cannot be read: the title, with the message that was always there
	for p: String in [SaveFile.PATH, SaveFile.BACKUP]:
		var f := FileAccess.open(SaveFile.at(p), FileAccess.WRITE)
		f.store_string("{\"site\": 0, \"blds\": [[\"istana\", 3")
		f.close()
	from = Loading.trail.size()
	m._restart("play")
	m = await _ld_through(tree, "a broken save", true, from)
	if m == null or m.game.settled or m.playing or m.ui.title == null or SaveFile.trouble != "damaged" or m.ui._card_box == null or not is_instance_valid(m.ui._card_box) or not m.ui._card_box.is_visible_in_tree():
		_ld_fail("a broken save does not end at the title with its message")
	# 9. the words: every step and every tip in the three languages, and short
	for key: String in Loading.STEPS:
		for l in 3:
			var w: String = Loading.WORDS[key][l]
			if w == "" or w.length() > 34:
				_ld_fail("the line for \"%s\" in language %d is missing or long" % [key, l])
	for tip: Array in Loading.TIPS:
		if tip.size() != 3 or (tip[1] as String).length() > 70 or (tip[2] as String).length() > 76 or (tip[0] as String).length() > 30:
			_ld_fail("a tip is long or not in three languages: " + str(tip))
	for line: Array in [Loading.ONCE, Loading.LEFT, Loading.SOON]:
		for l in 3:
			if line.size() != 3 or line[l] == "" or (line[l] as String).length() > 48:
				_ld_fail("a line of the first start is missing or long: %s" % [line])
			elif (load(Loading.FONT) as Font).get_string_size(line[l], HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x > 670.0:   # (two of them stand one under the other, and there is no room for a third line)
				_ld_fail("a line of the first start is broken in two on a phone held upright: %s" % line[l])
	_ld_how_long()
	await _ld_scenes(tree)
	# the picture the engine shows first is there, and its edge is the colour of everything that follows
	var pic := Image.load_from_file(ProjectSettings.globalize_path("res://splash.png")) if FileAccess.file_exists("res://splash.png") else null
	var splash := str(ProjectSettings.get_setting("application/boot_splash/image", ""))
	if pic == null or splash != Loading.SPLASH or not bool(ProjectSettings.get_setting("application/boot_splash/show_image", true)):
		_ld_fail("no boot splash picture")
	else:
		var edge := pic.get_pixel(1, 1)
		var bg: Color = ProjectSettings.get_setting("application/boot_splash/bg_color")
		var clear: Color = ProjectSettings.get_setting("rendering/environment/defaults/default_clear_color")
		for c: Color in [bg, clear, Loading.BG]:
			if absf(edge.r - c.r) + absf(edge.g - c.g) + absf(edge.b - c.b) > 0.012:
				_ld_fail("the splash picture's edge #%s is not the colour around it #%s" % [edge.to_html(false), c.to_html(false)])
	Loading.force = -1
	Loading.args = {}
	Game.SAVE_OFF = true
	if _ld_bad == 0:
		print("LOADING all well")
	else:
		print("LOADING: %d faults" % _ld_bad)
	tree.quit(0 if _ld_bad == 0 else 1)
	await tree.create_timer(600.0).timeout   # (the scene this was called from is long gone: nothing to go back to)

## The land as a save and a builder know it, in one number: what every tile is, whether one may build and walk on it,
## and what Finds asks of it to say what may lie there (how far the water, the coast and the forest are, how high it is).
static func land_sig(t: Terrain) -> int:
	var n := Terrain.N
	var b := PackedByteArray()
	b.resize(n * n * 5)
	for j in n:
		for i in n:
			var o := (j * n + i) * 5
			var x := i + 0.5
			var z := j + 0.5
			b[o] = t.tile(i, j) * 4 + (2 if t.buildable(i, j) else 0) + (1 if t.walkable(i, j) else 0)
			b[o + 1] = clampi(int(round(Terrain.water_dist(x, z) * 8.0)) + 128, 0, 255)
			b[o + 2] = clampi(int(round(Terrain.shore(x, z) * 4.0)) + 64, 0, 255)
			b[o + 3] = clampi(int(round(Terrain.forest(x, z, true) * 8.0)) + 128, 0, 255)
			b[o + 4] = clampi(int(round(t.height(x, z) * 40.0)) + 64, 0, 255)
	return hash(b)

## Waves on the beach (shaders/shore.gdshaderinc): every place says how much surf it has, and it is the open coasts
## that have it; the sea is told from rivers, ponds and lakes; water and sand are given the same waves; the land is
## tile for tile the land it was before there were waves (where one may build, what may be found); and on a beach
## with surf stand beach plants above the reach of the water, not reeds.
static func check_waves(m: Node) -> void:
	var g: Game = m.game
	var bad := 0
	var was := Terrain.site_id
	var wild := Terrain.wild_on
	# as the land was before the waves came, place by place (land_sig of main at 25f4f69)
	const SIG := [825201038, 3291241544, 573568484, 2209094685, 3806476231, 1058745832, 3986648742, 1147401030, 453672110, 2185535389, 292153122, 1858107069]
	const WANT := {"melaka": [0.3, 0.6], "kinabalu": [0.4, 0.8], "langkawi": [0.9, 1.0], "negara": [0.0, 0.0], "rajang": [0.0, 0.0], "niah": [0.8, 1.0],
		"kinabatangan": [0.0, 0.3], "cameron": [0.0, 0.0], "redang": [0.9, 1.0], "chini": [0.0, 0.0], "bujang": [0.2, 0.5], "bengoh": [0.0, 0.0]}
	# the shaders: all three know the waves, and this place's water and sand were given the same amount
	var tr: Terrain = g.terrain
	var here := float(Terrain.site().get("waves", -1.0))
	for mat: ShaderMaterial in [tr.water_mat, tr._ground_mat]:
		var has := false
		for u: Dictionary in mat.shader.get_shader_uniform_list():
			has = has or u["name"] == "waves"
		if not has or absf(float(mat.get_shader_parameter("waves")) - here) > 0.001:
			print("bad: ", mat.shader.resource_path, " was not given the waves of this place (", here, ")")
			bad += 1
	if not (load("res://shaders/fall.gdshader") as Shader).code.contains("shore.gdshaderinc"):
		print("bad: the foam round the rocks does not know the waves")
		bad += 1
	Terrain.wild_on = false
	for n in Terrain.SITES.size():
		Terrain.use_site(n)
		var s: Dictionary = Terrain.site()
		var id: String = s["id"]
		var w := float(s.get("waves", -1.0))
		var want: Array = WANT.get(id, [0.0, 1.0])
		if not s.has("waves") or w < float(want[0]) - 0.001 or w > float(want[1]) + 0.001:
			print("bad: ", id, " has waves ", w, ", wanted ", want)
			bad += 1
		var t := Terrain.new()
		if n < SIG.size() and land_sig(t) != int(SIG[n]):
			print("bad: the land of ", id, " is not what it was: ", land_sig(t))
			bad += 1
		# open sea in the south (and round an island), and none of it in a river, a pond or far inland
		var sea := 0
		var calm := 0
		var wrong := 0
		for j in Terrain.N:
			for i in Terrain.N:
				var x := i + 0.5
				var z := j + 0.5
				var wd := Terrain.water_dist(x, z)
				var k := Terrain.sea_w(x, z, wd)
				if k < -0.001 or k > 1.001:
					wrong += 1
				if absf(wd) < 0.6:
					var inland := Terrain.shore(x, z) > 2.5
					sea += 1 if k > 0.9 else 0
					calm += 1 if k < 0.1 else 0
					if inland and k > 0.05:   # a bank of a river or a pond, well away from the coast
						wrong += 1
					if Terrain.pond_dist(x, z) < 0.3 and Terrain.shore(x, z) > 1.0 and k > 0.05:
						wrong += 1
		if wrong > 0 or sea < 30 or (calm < 8 and (Terrain.has_river() or Terrain.has_pond())):
			print("bad: ", id, ": the sea is not told from the calm water (", sea, " shore tiles of sea, ", calm, " calm, ", wrong, " wrong)")
			bad += 1
		t.free()
	# the things that stand on the shore, on the two mainland beaches with surf and on one calm shore beside them
	for n: int in [5, 10, 3]:
		Terrain.use_site(n)
		var t := Terrain.new()
		m.add_child(t)
		var id: String = Terrain.site()["id"]
		var beach := Terrain.sea_beach()
		var reeds := 0
		var creepers := 0
		var wet := 0
		for key: int in t.tufts:
			for e: Array in t.tufts[key]:
				var kind := str(t._names.get(e[0], ""))
				var p: Vector3 = (e[2] as Transform3D).origin
				var wd := Terrain.water_dist(p.x, p.z)
				if absf(wd) > 1.6 or Terrain.sea_w(p.x, p.z, wd) < 0.5:
					continue
				reeds += 1 if kind in ["reeds", "lotus", "fern", "paddy"] else 0
				creepers += 1 if kind in ["vine", "husk"] else 0
				wet += 1 if kind in ["vine", "husk"] and wd < 0.6 else 0
		print("WAVES ", id, ": on its sea shore ", reeds, " reeds and the like, ", creepers, " beach creepers and husks (", wet, " within reach of the waves)")
		if beach and (reeds > 0 or creepers < 12 or wet > 0):
			print("bad: ", id, ": a beach with surf should have beach plants above the waves and no reeds")
			bad += 1
		if not beach and (creepers > 0 or reeds < 8):
			print("bad: ", id, ": a calm shore keeps its reeds")
			bad += 1
		m.remove_child(t)
		t.free()
	Terrain.wild_on = wild
	Terrain.use_site(was)
	if land_sig(tr) == 0 or Terrain.site_id != was:
		bad += 1
	# the surf sounds a little with them, and never where there are none
	var sw: float = (m.sfx as Sfx)._wave_swell()
	if sw < 0.85 or sw > 1.25:
		print("bad: the surf swells by ", sw)
		bad += 1
	bad += await _water_and_air(m)
	print("WAVES all well" if bad == 0 else "WAVES %d wrong" % bad)

## The rest of `waves`: the water clear at the bank and deeper in colour all the way out, one mesh and one shader for the near and
## the far sea and no dearer than it was, and the air: clear by day, in the middle of the picture always, mist in the low places.
static func _water_and_air(m: Node) -> int:
	var g: Game = m.game
	var tr: Terrain = g.terrain
	var bad := PackedStringArray()
	# --- the two waters
	var look := FileAccess.get_file_as_string("res://shaders/water_look.gdshaderinc")
	var mirror := RegEx.create_from_string("(?s)#ifdef MIRROR.*?#endif")
	var said := RegEx.create_from_string("//[^\\n]*")
	var reads := {}
	for n: String in ["water", "outland"]:
		var code := said.sub(mirror.sub((load("res://shaders/%s.gdshader" % n) as Shader).code, "", true), "", true)
		for f: String in ["water_body(", "water_hides(", "water_low_sun(", "water_sparks("]:
			if code.contains(f) != (n == "water"):
				bad.append("%s.gdshader %s %s)" % [n, "does not ask" if n == "water" else "paints a sea of its own:", f])
		for f: String in ["hint_screen_texture", "hint_depth_texture"]:
			if code.contains(f):
				bad.append("%s.gdshader reads the picture back (%s)" % [n, f])
		reads[n] = code.count("texture(") + (said.sub(look, "", true).count("texture(") if code.contains("water_look.gdshaderinc") else 0)
	if int(reads["water"]) > 12 or int(reads["outland"]) > 5:   # (the water: as many as before it was made clear. The land beyond had 13 as long as it drew a sea too)
		bad.append("the water reads more textures than it did: %s" % reads)
	if tr.outland != null:
		tr.outland.finish()
		var all := tr._water.mesh.get_aabb()
		if all.position.x > -20.0 or all.end.x < Terrain.N + 20.0 or all.end.z < Terrain.N + 20.0 or tr._water.mesh.get_surface_count() != 1:
			bad.append("the sea ends at the edge of the map: %s in %d pieces" % [all, tr._water.mesh.get_surface_count()])
		if tr._cut != null and tr._stand == null:
			bad.append("the cut sides of the water still stand in the open sea")
	var hides: Array = [0.0, 1.0, 4.0].map(func(d: float) -> float: return _shader_says(look, "water_hides", {"d": d, "flow": 0.0}))
	if float(hides[0]) > 0.15 or float(hides[1]) < 0.4 or float(hides[1]) > 0.75 or float(hides[2]) < 0.88:
		bad.append("the water hides %s of its bed at the bank, one and four tiles out" % [hides])
	var steps := 9.0
	for n in Terrain.SITES.size():
		var s: Dictionary = Terrain.SITES[n]
		var last := 0.0
		for d: float in [0.1, 1.5, 4.0, 10.0]:
			var with := {"d": d, "flow": 0.0, "night_glow": 0.0}
			for k: String in ["shallow", "middle", "deep"]:
				if s.has(k):
					with[k] = Vector3((s[k] as Color).r, (s[k] as Color).g, (s[k] as Color).b)
				else:   # (a place without colours of its own has those written in the shader)
					var at_ := tr.water_mat.shader.code.find("uniform vec3 " + k)
					var own := tr.water_mat.shader.code.substr(tr.water_mat.shader.code.find("vec3(", at_) + 5).get_slice(")", 0).split_floats(",")
					with[k] = Vector3(own[0], own[1], own[2])
			var v: Vector3 = _shader_says(look, "water_body", with)
			var l := v.dot(Vector3(0.3, 0.59, 0.11))
			if last > 0.0:
				steps = minf(steps, last / l)
				if last < l * 1.1:
					bad.append("the water of %s is no deeper %.1f tiles out" % [s["id"], d])
			last = l
	print("WATER hides %.2f, %.2f, %.2f of its bed at the bank, 1 and 4 tiles out; each step out at least %.2f times darker; %d and %d reads" % [hides[0], hides[1], hides[2], steps, reads["water"], reads["outland"]])
	# --- the air, by the hour
	var sky: DaySky = g.sky
	var keep := [sky.t, sky.overcast, sky.rain_strength, sky.raining, sky.heavy, sky.next_rain, sky.wet, g.is_processing(), sky.cam.size]
	g.set_process(false)
	var hung := float(Terrain.site().get("mist", 0.0))
	var top := {}
	for size: float in [7.0, 14.0, 26.0]:
		sky.cam.size = size
		for hour: Array in [["noon", 0.27, 0.0], ["day", 0.38, 0.0], ["dusk", 0.5, 0.0], ["night", 0.85, 0.0], ["dawn", 0.03, 0.0], ["rain", 0.27, 1.0]]:
			sky.raining = false
			sky.rain_strength = hour[2]
			sky.overcast = hour[2]
			sky.next_rain = 100.0
			sky.t = hour[1]
			sky.apply(0.0)
			var run := size * 0.5 / tan(-sky.cam.rotation.x)
			var mid := _haze(sky.env, 90.0, 0.2)
			var far := _haze(sky.env, 90.0 + run, 0.2)
			var low := _haze(sky.env, 90.0, -4.0)
			if size == 14.0:
				top[hour[0]] = far
				print("AIR %s: %.3f in the middle of the picture, %.3f at its far edge, %.3f in a deep valley" % [hour[0], mid, far, low])
			if mid > 0.01:
				bad.append("haze before what is looked at: %s, %.3f" % [hour[0], mid])
			if far > ((0.05 if hour[0] in ["noon", "day"] else 0.22 if hour[0] == "rain" else 0.12) + 0.06 * hung):
				bad.append("a veil over the far side of the picture: %s, %.3f" % [hour[0], far])
			if size > 9.0 and low < 0.25:
				bad.append("no mist in the deep valley: %s, %.3f" % [hour[0], low])
	if float(top["dawn"]) < float(top["noon"]) * 1.5 or float(top["rain"]) < float(top["noon"]) * 2.0:
		bad.append("the morning or the rain has no more air than noon")
	sky.t = keep[0]
	sky.overcast = keep[1]
	sky.rain_strength = keep[2]
	sky.raining = keep[3]
	sky.heavy = keep[4]
	sky.next_rain = keep[5]
	sky.wet = keep[6]
	sky.cam.size = keep[8]
	sky.apply(0.0)
	g.set_process(keep[7])
	# the banks of mist lie low, and in the highlands at the feet of the hills
	var at: PackedVector3Array = (m.fx as Fx)._banks.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var highest := 0.0
	for p in at:
		if p.x > 0.5 and p.z > 0.5 and p.x < Terrain.N - 0.5:
			highest = maxf(highest, p.y - maxf(0.0, tr.height(p.x, p.z)))
	print("MIST %d banks, the highest %.2f above the ground" % [at.size() / 4.0, highest])
	if highest > 1.3:
		bad.append("mist hangs in the air, not in the low places")
	for w in bad:
		print("bad: ", w)
	return bad.size()

## How much the haze covers at this distance from the eye and this height (as the engine reckons it).
static func _haze(env: Environment, dist: float, y: float) -> float:
	var z := smoothstep(env.fog_depth_begin, env.fog_depth_end, dist)
	return maxf(pow(z, env.fog_depth_curve) * env.fog_density, 1.0 - exp(minf(0.0, (y - env.fog_height) * env.fog_height_density)))

## What a small function of a shader text gives: its lines are sums this language can do as well.
static func _shader_says(code: String, name_: String, with: Dictionary) -> Variant:
	var body := code.substr(code.find(" " + name_ + "("))
	body = body.substr(body.find("{") + 1)
	body = body.substr(0, body.find("}"))
	var known := with.duplicate()
	for line in body.split(";", false):
		line = line.strip_edges().replace("mix(", "lerp(").replace("vec3(1.0)", "Vector3(1, 1, 1)").replace(" vec3(", " Vector3(")
		if line == "":
			continue
		var into := "return"
		if line.begins_with("return "):
			line = line.substr(7)
		else:
			into = line.get_slice(" = ", 0).get_slice(" ", line.get_slice(" = ", 0).get_slice_count(" ") - 1)
			line = line.substr(line.find(" = ") + 3)
		var e := Expression.new()
		if e.parse(line, PackedStringArray(known.keys())) != OK:
			print("bad: cannot reckon: ", line)
			return 0.0
		known[into] = e.execute(known.values())
	return known.get("return", 0.0)


## --check=notes: the messages at the top, one at a time (Notes). Ten at once, on five shapes of screen (one with a camera
## hole) and in three languages: never two to be seen, none on top of anything else, no word cut, warnings and the
## player's own people first and all of them shown, an answer to a press at once, and in the end nothing left hanging.
## Then a real finger on "go and see", a push upwards, the interface made anew in the middle, how long each may be read,
## and the longest there are. Also runs on the code before (which has no Notes) and says there what is wrong.
static func check_notes(m: Node) -> void:
	var g: Game = m.game
	var ui: UI = m.ui
	var bad := PackedStringArray()
	var keep := [L.lang, m.get_window().size]
	Prefs.auto_cam = false
	Input.emulate_touch_from_mouse = true
	var nt: Variant = ui.get("notes")
	var far := g.find("istana").center() + Vector3(9, 0, 7)
	var home: Vector3 = g.find("istana").center()
	for k in 3:
		g.orders.ask()
	for k in 10:
		await _frame(m)
	g.set_process(false)   # (the kampung itself has nothing to say meanwhile...
	var pace := g.sky.speed
	g.sky.speed = 0.0      # ...nor the evening that would come: "after dinner people go out" stood in the way of the notes tried here)
	# what can be seen of them, wherever they are drawn: [rect, text, whole]
	var seen := func() -> Array:
		var out: Array = []
		for p: Control in ui.toasts.get_children():
			if p.is_queued_for_deletion() or not p.is_visible_in_tree():
				continue
			var l: Label = p.find_children("*", "Label", true, false)[0]
			var whole := l.get_visible_line_count() >= l.get_line_count() and p.get_global_rect().grow(0.5).encloses(l.get_global_rect()) and (l.autowrap_mode != TextServer.AUTOWRAP_OFF or l.size.x >= ui.text_w(l.text, l.get_theme_font_size("font_size")) - 1.0)
			out.append([p.get_global_rect(), l.text, whole, p.modulate.a > 0.98])
		return out
	var most := [0]
	var said := {}   # each thing wrong is told once for a screen
	var look := func(at: String) -> Array:   # everything that must be true in every frame
		var l: Array = seen.call()
		most[0] = maxi(most[0], l.size())
		var wrong := func(what: String) -> void:
			if not said.has(at + what):
				said[at + what] = true
				bad.append(what + ", " + at)
		if l.size() > 1:
			wrong.call("more than one at a time")
		for e: Array in l:
			var r: Rect2 = e[0]
			if not e[2]:
				wrong.call("cut: " + e[1])
			var hole: Vector2 = ui.get("notch") if nt != null else Vector2.ZERO
			if e[3] and not Rect2(0, hole.x, ui._vp.x, ui._vp.y).encloses(r):   # (where it comes to rest; it slides in from a little above)
				wrong.call("over the edge or under the camera: %s %s" % [r, e[1]])
			var w: Walk = m.walk
			for o: Array in [["the name card", ui.top], ["the figures", ui.pill2], ["the buttons", ui.btn_box], ["the quest", ui.quest_box], ["the orders", ui.order_box], ["the own villager", ui.me_box],
					["the story", ui.kui.chip], ["the feast", ui.fui.box], ["the bar", ui.bar], ["the walker's card", w.card], ["the errand", w.err_box], ["the catch", w.find_box], ["the panel", ui.sheet]]:
				var c: Control = o[1]
				if c != null and c.is_visible_in_tree() and c.get_global_rect().grow(-0.5).intersects(r):
					wrong.call("on top of %s: %s, %s on %s" % [o[0], e[1], r, c.get_global_rect()])
		return l
	var trouble := func(lang: int) -> Array:   # ten at once, the way the game sends them; the first four matter
		var own := "★ " + L.t("me_new", ["Dara"])
		var t := [L.t("flood_rise"), L.t("hungry"), own, L.t("save_failed"), L.t("dawn_gone"), L.t("comm_first", [L.t("c_iban")]), L.t("quest_done"), L.t("gift_new", ["Keris"]).trim_prefix("★ "), L.t("plan_begun", [12]), L.t("sea_calm_t")]
		g.toast.emit(t[4], 0)
		g.spot.emit(t[5], 2, func() -> Vector3: return far)
		g.toast.emit(t[6], 2)
		g.toast.emit(t[7], 2)
		g.spot.emit(t[0], 1, func() -> Vector3: return far)
		g.toast.emit(t[8], 0)
		g.toast.emit(t[1], 1)
		g.toast.emit(t[9], 0)
		g.spot.emit(t[2], 2, func() -> Vector3: return home)
		g.toast.emit(t[3], 1)
		t[2] = own.trim_prefix("★ ")
		return t
	var shapes := [[Vector2i(390, 844), Vector2.ZERO], [Vector2i(360, 780), Vector2(62, 34)], [Vector2i(844, 390), Vector2.ZERO], [Vector2i(1280, 720), Vector2.ZERO], [Vector2i(768, 1024), Vector2.ZERO]]
	var least := 99.0
	for si in shapes.size():
		var size: Vector2i = shapes[si][0]
		m.get_window().size = size
		ui.set("notch", shapes[si][1])
		for lang in 3:
			L.lang = lang
			ui.rebuild()
			ui.set_speed(0 if lang == 0 else 3)   # to be read as long in a game that stands or runs
			for k in 4:
				await _frame(m)
			var at := "%dx%d in %s" % [size.x, size.y, L.NAMES[lang]]
			var real := si == 0 and lang == 0   # once by the clock on the wall
			if nt != null:
				nt.clear()
				nt.quick = 1.0 if real else 6.0
				nt.log.clear()
				nt.logging = true
				nt.rung = 0
			var t: Array = trouble.call(lang)
			var t0 := Luck.ms()
			var asked := false
			var now_t := ""
			var from := 0
			while Luck.ms() - t0 < (45000 if real else 12000):
				await _frame(m)
				var l: Array = look.call(at)
				var is_t: String = l[0][1] if not l.is_empty() else ""
				if real and is_t != now_t:
					if now_t != "" and asked and is_t != L.t("not_enough"):   # (the one that was pushed aside comes back)
						least = minf(least, (Luck.ms() - from) * 0.001)
					now_t = is_t
					from = Luck.ms()
				if not asked and Luck.ms() - t0 > (900 if real else 300):
					asked = true   # the player presses something it cannot do
					ui.toast(L.t("not_enough"), 1)
					await _frame(m)
					l = look.call(at)
					if not l.any(func(e: Array) -> bool: return e[1] == L.t("not_enough")):
						bad.append("the answer does not come at once, " + at)
				if asked and l.is_empty() and (nt == null or not nt.busy()):
					break
			if not (seen.call() as Array).is_empty():
				bad.append("still hanging there, " + at)
			if nt == null:
				continue
			var log: PackedStringArray = nt.log
			var order: Array = []
			var whole := "".join(log).replace("…", "").replace(" ", "")
			for k in 10:
				var i := whole.find(str(t[k]).replace(" ", ""))
				order.append(i)
				if i < 0 and k < 4:
					bad.append("never shown, %s: %s" % [at, t[k]])
			if lang == 1:
				print("NOTES %s: %d shown (%d of 10 messages), room %s, %s" % [at, log.size(), order.count(-1) * -1 + 10, nt._slot, " | ".join(log)])
			for k in range(4, 10):
				if order[k] >= 0 and order[k] < maxi(maxi(order[0], order[1]), maxi(order[2], order[3])):
					bad.append("chatter before a warning, %s: %s" % [at, t[k]])
			if nt.rung > 11 or nt.rung < 5:
				bad.append("%d sounds, %s" % [nt.rung, at])
	print("NOTES at most %d at a time; the shortest was there for %.1f s" % [most[0], least])
	if nt == null:
		for b in bad.slice(0, 12):
			print("bad: " + b)
		print("NOTES %d wrong" % bad.size())
		return
	if least < 1.8:
		bad.append("one was gone after %.2f s" % least)
	nt.quick = 1.0
	# ---- the longest there are, every shape and language: all of it can be read ----
	var paged := 0
	var tried := 0
	for sh: Array in shapes:
		m.get_window().size = sh[0]
		ui.set("notch", sh[1])
		for lang in 3:
			L.lang = lang
			ui.rebuild()
			for k in 4:
				await _frame(m)
			var at := "%dx%d in %s" % [sh[0].x, sh[0].y, L.NAMES[lang]]
			var long: Array = [L.t("boats_hint"), L.t("flood_gone_boats", [12]) + "\n" + L.t("spirit_flood", [14]), L.t("fire_scorched", [L.t("b_masjid"), 24]) + "\n" + L.t("spirit_fire", [23]),
				L.t("study_done", [L.t("study_charts")]) + " — " + L.t("sd_charts", [15]), L.t("evac_start_yard"), L.t("storm_comes"), L.t("need_drawer"), L.t("mark_camp"), L.t("tour_stay"), L.t("sea_ne_t"), L.t("tip_bomba")]
			for c: Dictionary in Hayat.CHOICES:
				for o: Dictionary in c["opts"]:
					for how: String in ["keep", "fail"].filter(func(x: String) -> bool: return o.has(x) and o[x].has("say")):
						var s: String = (o[how]["say"] as Array)[lang]
						if s.length() > (34 if lang == 0 else 84):
							long.append("Kumarasamy · " + s.replace("{me}", "Kumarasamy").replace("{to}", "Norhayati"))
			for s: String in long:
				nt.clear()
				nt.log.clear()
				ui.toast(s, 1, func() -> Vector3: return far)
				tried += 1
				var n := 0
				while true:
					await _frame(m)
					look.call(at)
					n += 1
					if not nt.cur.more():
						break
					nt.cur.from = nt.cur.to
					nt._turn()
				paged += 1 if n > 1 else 0
				if "".join(nt.log).replace("…", "").replace(" ", "").replace("\n", "") != s.trim_prefix("★ ").replace(" ", "").replace("\n", "") or n > 3:
					bad.append("in %d pages, not all of it, %s: %s" % [n, at, s])
			nt.clear()
			# the longest name a kampung can have
			var free: Rect2 = nt._slot
			for s: String in ["Kampung Bunga Raya", "甘榜甘榜甘榜甘榜甘榜"]:
				ui.place_name.text = s
				ui.era_lbl.text = "%s · %s" % [L.t("day", [1888]), L.t("era4")]
				ui.toast(L.t("not_enough"), 1)
				ui._layout()
				look.call(at + ", a long name")
				free = nt._slot if nt._slot.size.x < free.size.x else free
			if lang == 2:
				print("NOTES %s: with the longest name %d of %d wide is free" % [at, free.size.x, ui._vp.x])
			nt.clear()
	print("NOTES %d long ones, %d of them in more than one page" % [tried, paged])
	# ---- as a villager, with the errand's line; and a window nearly square ----
	m.get_window().size = Vector2i(390, 844)
	ui.set("notch", Vector2.ZERO)
	L.lang = 2
	ui.rebuild()
	ui.set_speed(1)
	var who: Agents.Unit = null
	for u in g.agents.folk:
		if who == null and m.walk.can_walk(u) and g.bonds.can_be_me(u) and u.node.visible:
			who = u
	m.walk.open(who)
	m.walk.walk()
	for sz: Vector2i in [Vector2i(390, 844), Vector2i(800, 720), Vector2i(844, 390)]:
		m.get_window().size = sz
		for k in 6:
			await _frame(m)
		ui.toast(L.t("boats_hint"), 0)
		for k in 6:
			await _frame(m)
			look.call("walking at %dx%d" % [sz.x, sz.y])
		if (seen.call() as Array).size() != 1:
			bad.append("nothing to be seen, walking at %s" % sz)
	m.walk.close()
	m.get_window().size = Vector2i(800, 720)
	for k in 6:
		await _frame(m)
	nt.clear()
	ui.toast(L.t("flood_rise"), 1)
	for k in 6:
		await _frame(m)
		look.call("at 800x720")
	# what the close camera keeps clear of (EventCam._free): the one that shows, and nothing of those that wait
	var pr: Rect2 = nt.pill.get_global_rect()
	var y0: float = m.moments.eye._free().position.y
	for k in 5:
		g.toast.emit("waiting %d" % k, 1)
	await _frame(m)
	print("NOTES the camera's free room begins at %.0f, the note ends at %.0f" % [y0, pr.end.y])
	if y0 < pr.end.y or m.moments.eye._free().position.y != y0:
		bad.append("the camera does not keep clear of the note")
	# ---- a finger ----
	m.get_window().size = Vector2i(390, 844)
	for k in 6:
		await _frame(m)
	nt.clear()
	m.rig.target = home
	g.spot.emit("go and see", 2, func() -> Vector3: return far)
	await m.get_tree().create_timer(0.4, true, false, true).timeout
	var r: Rect2 = nt.pill.get_global_rect()
	if r.size.y < UI.TOUCH:
		bad.append("too low for a thumb: %s" % r.size)
	await _swipe(m, r.position + Vector2(12, r.size.y - 6.0), r.position + Vector2(12, r.size.y - 6.0))
	await m.get_tree().create_timer(3.5, true, false, true).timeout
	print("NOTES a tap on 'go and see': %.1f from it, was %.1f; gone %s%s" % [m.rig.target.distance_to(far), home.distance_to(far), nt.cur == null, "" if nt.cur == null else " (%s)" % nt.cur.text])
	if m.rig.target.distance_to(far) > 1.0 or nt.cur != null:
		bad.append("a tap does not go to see")
	for how: String in ["a push upwards", "a tap"]:
		m.rig.focus(home, 15.0)
		m.rig.target = home
		await _frame(m)
		if how == "a push upwards":
			g.spot.emit("send it away", 0, func() -> Vector3: return far)
		else:
			g.toast.emit("read", 0)
		await m.get_tree().create_timer(0.4, true, false, true).timeout
		var c := (nt.pill as Control).get_global_rect().get_center()
		await _swipe(m, c, c + (Vector2(3, -30) if how != "a tap" else Vector2.ZERO))
		await m.get_tree().create_timer(0.5, true, false, true).timeout
		print("NOTES %s: gone %s%s, the camera moved by %.1f" % [how, nt.cur == null, "" if nt.cur == null else " (%s)" % nt.cur.text, m.rig.target.distance_to(home)])
		if nt.cur != null or m.rig.target.distance_to(home) > 0.5:
			bad.append(how + " does not send it away")
	# ---- the same again, what is over, and the interface made anew in the middle ----
	nt.clear()
	nt.log.clear()
	for k in 3:
		g.toast.emit("the same", 0)
	await m.get_tree().create_timer(0.3, true, false, true).timeout
	g.toast.emit("the same", 0)
	var there := [true]
	g.spot.emit("soon over", 2, func() -> Vector3: return far if there[0] else Vector3.INF)
	g.toast.emit(L.t("food_low"), 1)
	there[0] = false
	await m.get_tree().create_timer(1.2, true, false, true).timeout
	var mid: String = seen.call()[0][1]
	L.lang = 1
	ui.rebuild()
	await _frame(m)
	await _frame(m)
	if (seen.call() as Array).size() != 1 or seen.call()[0][1] != mid or nt.waiting.is_empty():
		bad.append("what waited is lost when the interface is made anew")
	m.get_window().size = Vector2i(844, 390)
	ui.set_hidden(true)
	for k in 5:
		g.toast.emit("trouble %d" % k, 1)
		g.toast.emit("chatter %d" % k, 0)
	await m.get_tree().create_timer(1.0, true, false, true).timeout
	if not (seen.call() as Array).is_empty():
		bad.append("seen while the interface is hidden")
	nt.quick = 8.0
	await m.get_tree().create_timer(4.0, true, false, true).timeout
	ui.set_hidden(false)
	var t1 := Luck.ms()
	while nt.busy() and Luck.ms() - t1 < 15000:
		await _frame(m)
		look.call("after hiding")
	print("NOTES made anew and hidden in between: ", ", ".join(nt.log))
	if nt.log.count("the same") != 1 or nt.log.has("soon over") or not nt.log.has(L.T["food_low"][2]) or not nt.log.has("trouble 0") or not nt.log.has("trouble 4") or nt.log.has("chatter 3"):
		bad.append("what is over, said twice or old is still told, or a warning is lost")
	if nt.busy() or ui.toasts.get_child_count() > 0:
		bad.append("something is left hanging")
	nt.quick = 1.0
	nt.logging = false
	g.sky.speed = pace
	g.set_process(true)
	L.lang = keep[0]
	m.get_window().size = keep[1]
	ui.rebuild()
	for b in bad.slice(0, 40):
		print("bad: " + b)
	print("NOTES all well" if bad.is_empty() else "NOTES %d wrong" % bad.size())
