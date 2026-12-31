class_name ReviewSight
extends RefCounted
## What stands in the way of the view. (Command line only.)
## --sight=<scene>,<scene>... with --shot: pictures of each: marks (trees marked for clearing: the tool open, shut, the scenic
##   view, walking), grill (a guest of the Seaside Grill followed), behind[:<building id>] (somebody behind it, followed),
##   in:<building id> (inside it), parts[:<building id>] (what each building standing here is made of for the eye, in numbers;
##   and every part of that one gone), woods (close over the forest), edge (the ends of the land from all sides).

static var _n := 0

static func _wait(m: Node, secs: float) -> void:
	await m.get_tree().create_timer(secs, true, false, true).timeout

static func _pic(m: Node, name_: String, secs := 1.2) -> void:
	RenderingServer.render_loop_enabled = false
	await _wait(m, 0.3)
	for k in 400:
		if SeeParts.idle():
			break
		await m.get_tree().process_frame
	await _wait(m, secs)
	RenderingServer.render_loop_enabled = true
	for k in 3:
		await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png(m.arg("shot").replace(".png", "_%s.png" % name_))
	print("SIGHT picture ", name_)

static func _extent(x: SeeParts.Map, k: int) -> Array:
	var r := Rect2()
	var lo := 99.0
	var hi := 0.0
	var first := true
	for c in x.w * x.h:
		var up := x.up[c] == k
		if up or x.wall[c] == k:
			@warning_ignore("integer_division")
			var p := Vector2(c % x.w, c / x.w) * 0.1
			r = Rect2(p, Vector2.ZERO) if first else r.expand(p)
			first = false
			lo = minf(lo, x.up_lo[c] if up else x.wall_lo[c])
			hi = maxf(hi, x.up_hi[c] if up else x.wall_hi[c])
	return [r.size.x, r.size.y, lo, hi]

static func _look(m: Node, p: Vector3, zoom: float) -> void:
	m.rig._has_goal = false
	m.rig._zoom_goal = -1.0
	m.rig.target = Vector3(p.x, 0, p.z)
	m.rig.zoom = zoom

## Somebody grown up and free, set down here and held; followed or walked.
static func _stand(m: Node, at: Vector2, y := 0.0, face := 0.6, anim := "idle") -> Agents.Unit:
	var g: Game = m.game
	var u: Agents.Unit = null
	for x: Agents.Unit in g.agents.folk:
		if x.age == 1 and x.visit == null and x.node.visible and x.director == null:
			u = x
			break
	u.director = m
	u.pos = at
	u.sl = y
	u.lift = y
	u.node.visible = true
	u.node.position = Vector3(at.x, y, at.y)
	u.node.rotation.y = face
	Chars.pose(u.node, anim, 1.0)
	return u

static func _follow(m: Node, u: Agents.Unit, zoom := 3.6) -> void:
	m.walk.open(u)
	m.walk.zoom_to = zoom
	m.walk.follow()
	m.walk._glide = false
	_look(m, Vector3(u.pos.x, 0, u.pos.y), zoom)

static func pictures(m: Node, list: String) -> void:
	var g: Game = m.game
	var ui: UI = m.ui
	g.sky.t = float(m.arg("t", "0.2"))
	g.sky.speed = 0.0
	g.sky.raining = false
	g.sky.next_rain = 99999.0
	RenderingServer.render_loop_enabled = false
	for what: String in list.split(",", false):
		var id := what.get_slice(":", 0)
		var of := what.get_slice(":", 1) if what.contains(":") else ""
		m.walk.close()
		ui.close_sheet()
		match id:
			"marks":
				var c := Vector3.ZERO
				var best: Array = []
				for b in g.blds:   # the building with most trees round it
					var near: Array = []
					for j in range(b.j - 4, b.j + b.d() + 4):
						for i in range(b.i - 4, b.i + b.w() + 4):
							if i >= 0 and j >= 0 and i < Terrain.N and j < Terrain.N and g.terrain.can_open(i, j):
								near.append(Vector2i(i, j))
					if near.size() > best.size():
						best = near
						c = b.center()
				for t: Vector2i in best:
					g.marked[t] = true
				g._show_marks()
				g.terrain.bold_marks(true)
				_look(m, c, 12.0)
				await _pic(m, "marks_tool")
				g.terrain.bold_marks(false)
				await _pic(m, "marks_shut")
				_look(m, c, 5.0)
				await _pic(m, "marks_near")
				ui.set_hidden(true)
				await _pic(m, "marks_scenic")
				ui.set_hidden(false)
				var u := _stand(m, Vector2(c.x, c.z - 2.2))
				_follow(m, u)
				await _pic(m, "marks_follow")
				m.walk.close()
				u.director = null
				g.marked.clear()
				g._show_marks()
			"grill":
				ReviewGrill.pose(m, of if of != "" else "3,0")
				await _wait(m, 0.5)
				var b := g.find("ikan_bakar")
				var s: Array = g.agents._spots(b)
				var who: Agents.Unit = null
				for k: int in [0, 3, 6]:
					var p: Vector2 = g.agents._world(b, s[k][0], s[k][1])
					for u: Agents.Unit in g.agents.folk:
						if u.pos.distance_to(p) < 0.05 and u.node.visible:
							who = u
					if who == null:
						continue
					who.sl = s[k][2]
					_follow(m, who)
					await _pic(m, "grill_%d" % k)
				m.walk.close()
			"behind", "in":
				var b := g.find(of)
				if b == null:
					print("SIGHT no ", of)
					continue
				var d: Vector3 = m.rig.dir()
				var c := Vector2(b.center().x, b.center().z)
				var back := Vector2(d.x, d.z).normalized() * (minf(b.w(), b.d()) * 0.5 + 0.55)
				var u := _stand(m, c - back if id == "behind" else c + Vector2(float(m.arg("dx", "0")), float(m.arg("dz", "0"))))
				if id == "in":
					u.sl = maxf(0.0, m.walk.stand(u.pos, 0.3))
					u.node.position.y = u.sl
				_follow(m, u)
				await _pic(m, "%s_%s" % [id, of], 2.0)
				if m.arg("ways") != "":
					for z: float in [6.0, 2.6]:
						m.rig.zoom = z
						await _pic(m, "%s_%s_%.0f" % [id, of, z])
				m.walk.close()
				u.director = null
			"parts":
				var seen := {}
				for b in g.blds:
					var key := "%s%d" % [b.id, b.lvl]
					if seen.has(key) or not SeeThrough.solid_thing(b) or (of != "" and b.id != of):
						continue
					seen[key] = true
					var fresh := not SeeParts._all.has(b.mesh.mesh)
					var x := SeeParts.of(b.mesh.mesh, m.walk.through._posts.bind(b))
					var most := 0
					var all := 0
					var steps := {}
					while not x.ready:
						var t0 := Time.get_ticks_usec()
						var was := "%d.%d" % [x._stage, x._step]
						SeeParts.work(0.0)
						var t := Time.get_ticks_usec() - t0
						if t > int(steps.get(was, 0)):
							steps[was] = t
						most = maxi(most, t)
						all += t
					if fresh:
						var line := ""
						for k in range(1, x.n):
							line += " %s%.1fx%.1f@%.1f-%.1f" % (["o" if x._over[k] == 1 else "w"] + _extent(x, k))
						print("SIGHT parts %-16s %2d parts, %.0f ms, longest %.1f ms %s |%s" % [key, x.n - 1, all / 1000.0, most / 1000.0, steps, line])
					if of != "":
						_look(m, b.center(), 5.0)
						await _pic(m, "parts_%s" % of)
						var w: SeeThrough.Wear = m.walk.through._dress(b, x)
						for k in range(1, x.n):
							w.held[k] = 9.0
						await _pic(m, "parts_%s_gone" % of)
						m.walk.through._undress(b)
			"woods":
				var far := Vector2i(-1, -1)
				var top := -1
				for j in range(5, Terrain.N - 5):
					for i in range(5, Terrain.N - 5):
						var n := 0
						for y in range(-3, 4):
							for x in range(-3, 4):
								n += int(g.terrain.can_open(i + x, j + y))
						if n > top:
							top = n
							far = Vector2i(i, j)
				for z: float in [9.0, 5.0, 3.0]:
					_look(m, Vector3(far.x, 0, far.y), z)
					await _pic(m, "woods_%.0f" % z)
			"edge":
				var n := float(Terrain.N)
				var t0 := Time.get_ticks_msec()
				if g.terrain.get("outland") != null:
					g.terrain.outland.finish()
					print("SIGHT the land beyond: %d trees, made in %d ms" % [g.terrain.outland.made, Time.get_ticks_msec() - t0])
				_look(m, Vector3(n * 0.5, 0, n * 0.5), 999.0)
				m.rig._zoom_by(1.0)
				await _pic(m, "edge_all")
				for e: Array in [["w", 0.0, 0.5], ["e", 1.0, 0.5], ["n", 0.5, 0.0], ["s", 0.5, 1.0], ["se", 1.0, 1.0]]:
					if of != "" and of != e[0]:
						continue
					_look(m, Vector3(n * e[1], 0, n * e[2]), 20.0)
					await _pic(m, "edge_%s" % e[0])
			_:
				print("SIGHT what is ", what)
