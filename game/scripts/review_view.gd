class_name ReviewView
extends RefCounted
## --check=sight (with --demo=city): nothing stands in the way of the view. (Command line only; pictures of the same: ReviewSight.)
##   marks     land marked for clearing: gold only while one chooses, behind what stands nearer; afterwards small pegs; nothing
##             in the scenic view and while somebody is watched or walked
##   floors    in every building standing here the floor, the deck, the bench under a place where people stand or sit never goes
##   work      in the free view, see the cook from behind the stall, then leave the building whole again
##   hidden    who stands behind a building is hidden until they are watched; then what hides them goes as a whole and nothing
##             else, and it is all back afterwards; a word is not shown over a roof
##   wheel     the point of the land under the pointer stays there; nine notches or so for the whole range; a fast turn goes
##             farther; with somebody watched the view stays with them
##   woods     close over the forest the crowns before the land in the middle of the picture go, on a hill as on the plain
##   buttons   walking, the card, the buttons and the thumb's place lie side by side on every screen in three languages
##   left      an event the player has left by hand does not call the camera back with its next scene; another event does
##   edge      the land goes on beyond its edge on all sides, without a step, and by itself

static var _bad := 0

static func _ok(what: String, good: bool, more := "") -> void:
	print("SIGHT %s: %s%s" % [what, "yes" if good else "NO", (", " + more) if more != "" else ""])
	if not good:
		_bad += 1
		print("bad: %s %s" % [what, more])

static func _wait(m: Node, secs: float) -> void:
	await ReviewSight._wait(m, secs)

static func check(m: Node) -> void:
	_bad = 0
	var g: Game = m.game
	g.peace = true
	g.raid_cd = 99999.0
	g.tiger_cd = 99999.0
	g.kancil_cd = 99999.0
	g.sky.t = 0.2
	g.sky.speed = 0.0
	g.sky.raining = false
	g.sky.next_rain = 99999.0
	Prefs.auto_cam = false
	m.moments.on = false
	m.ui.close_sheet()
	await _wait(m, 1.0)
	await _edge(m)
	await _marks(m)
	await _floors(m)
	_workplace(m)
	await _hidden(m)
	await _wheel(m)
	await _woods(m)
	await _buttons(m)
	await _left(m)
	print("SIGHT all well" if _bad == 0 else "SIGHT %d things wrong" % _bad)

# ---------- the land beyond ----------

static func _edge(m: Node) -> void:
	var t: Terrain = m.game.terrain
	for k in 1200:
		if t.outland.ready_:
			break
		await m.get_tree().process_frame
	var o := t.outland
	_ok("the land beyond the edge is there by itself", o.ready_ and o.visible)
	var box := AABB()
	for c in o.get_children():
		if c is MeshInstance3D:
			var b := (c as MeshInstance3D).mesh.get_aabb()
			box = b if box.size == Vector3.ZERO else box.merge(b)
	box = box.merge(t._water.mesh.get_aabb())   # (the open sea lies in the water's own mesh)
	var n := float(Terrain.N)
	_ok("it goes on on all four sides", box.position.x < -20.0 and box.position.z < -20.0 and box.end.x > n + 20.0 and box.end.z > n + 20.0, "%.0f..%.0f and %.0f..%.0f" % [box.position.x, box.end.x, box.position.z, box.end.z])
	# and there is no hole in it: whatever lies near outside has land or water under it
	var tris := PackedVector2Array()
	for c: Node in o.get_children() + [t._water]:
		if c is MeshInstance3D:
			var mesh := (c as MeshInstance3D).mesh
			for s_ in mesh.get_surface_count():
				var ar := mesh.surface_get_arrays(s_)
				var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
				var idx: Variant = ar[Mesh.ARRAY_INDEX]
				for k in (v.size() if idx == null else (idx as PackedInt32Array).size()):
					var q := v[k] if idx == null else v[idx[k]]
					tris.append(Vector2(q.x, q.z))
	var bare: Array = []
	var asked := 0
	for out: float in [3.3, 10.3, 25.3]:
		for k in 40:
			var d := Vector2.from_angle(k * TAU / 40.0 + 0.01)
			var p := Vector2(n, n) * 0.5 + d / maxf(absf(d.x), absf(d.y)) * (n * 0.5 + out)
			asked += 1
			var under := false
			for i in range(0, tris.size() - 2, 3):
				if (tris[i].x < p.x and tris[i + 1].x < p.x and tris[i + 2].x < p.x) or (tris[i].x > p.x and tris[i + 1].x > p.x and tris[i + 2].x > p.x):
					continue
				if Geometry2D.point_is_inside_triangle(p, tris[i], tris[i + 1], tris[i + 2]):
					under = true
					break
			if not under:
				bare.append(p.round())
	_ok("with no hole in it", bare.is_empty(), "%d places, bare: %s" % [asked, bare])
	# along the edge itself: the heights of both must be the same, or a slit shows
	var worst := 0.0
	var seen := {}
	for c in o.get_children():
		if not c is MeshInstance3D:
			continue
		for v: Vector3 in (c as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if (absf(v.x) < 0.001 or absf(v.x - n) < 0.001 or absf(v.z) < 0.001 or absf(v.z - n) < 0.001) and v.x > -0.001 and v.z > -0.001 and v.x < n + 0.001 and v.z < n + 0.001:
				seen[Vector2(v.x, v.z)] = true
				worst = maxf(worst, absf(v.y - t._look_h(v.x, v.z)))   # (the bed of the water too: one water lies over both)
	_ok("no step at the edge", worst < 0.03 and seen.size() >= Terrain.N * Terrain.RES * 4, "%.3f at the most, %d points" % [worst, seen.size()])
	# the water: the points along the edge belong to the map's part of its mesh and to the far one, at the same height and as deep
	var arr := t._water.mesh.surface_get_arrays(0)
	var wv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var wu: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var at := {}
	for k in wv.size():
		if absf(wv[k].x) < 0.001 or absf(wv[k].x - n) < 0.001 or absf(wv[k].z) < 0.001 or absf(wv[k].z - n) < 0.001:
			var q := Vector2i(roundi(wv[k].x * 60.0), roundi(wv[k].z * 60.0))
			if not at.has(q):
				at[q] = []
			(at[q] as Array).append(Vector3(wv[k].y, wu[k].x, wu[k].y))
	var alone := 0
	var apart := 0.0
	for q: Vector2i in at:
		var l: Array = at[q]
		if l.size() < 2 and q.x >= 0 and q.y >= 0 and q.x <= int(n) * 60 and q.y <= int(n) * 60:
			alone += 1
		for e: Vector3 in l:
			apart = maxf(apart, (e - (l[0] as Vector3)).length())
	_ok("the water goes on over it in one piece", alone == 0 and apart < 0.002 and t._water.mesh.get_surface_count() == 1, "%d points along the edge, %d of them on one side only, %.4f apart" % [at.size(), alone, apart])
	_ok("trees stand there", o.made > 200, str(o.made))
	_ok("the wooden stand is gone", t._stand == null)

# ---------- marked land ----------

static func _marks(m: Node) -> void:
	var g: Game = m.game
	var ui: UI = m.ui
	var t := g.terrain
	var land: Array[Vector2i] = []
	for j in Terrain.N:
		for i in Terrain.N:
			if t.can_open(i, j) and land.size() < 60:
				land.append(Vector2i(i, j))
	for q in land:
		g.marked[q] = true
	g._show_marks()
	t.bold_marks(true)
	await _wait(m, 0.6)
	var a := [t.marks_drawn(), t.pegs()]
	t.bold_marks(false)
	await _wait(m, 0.6)
	var b := [t.marks_drawn(), t.pegs()]
	ui.set_hidden(true)
	await _wait(m, 0.6)
	var c := [t.marks_drawn(), t.pegs()]
	ui.set_hidden(false)
	var u := ReviewSight._stand(m, Vector2(land[0]) + Vector2(0.5, 0.5))
	ReviewSight._follow(m, u)
	await _wait(m, 0.6)
	var d := [t.marks_drawn(), t.pegs()]
	m.walk.walk()
	await _wait(m, 0.6)
	var e := [t.marks_drawn(), t.pegs()]
	m.walk.close()
	u.director = null
	print("SIGHT marks on %d tiles [gold, pegs]: choosing %s, afterwards %s, scenic view %s, watching %s, walking %s" % [land.size(), a, b, c, d, e])
	_ok("gold while one chooses land", a[0] > 0 and a[1] == 0)
	_ok("only pegs afterwards", b[0] == 0 and b[1] > 0 and b[1] <= land.size())
	_ok("nothing in the scenic view, nor watching or walking", c == [0, 0] and d == [0, 0] and e == [0, 0])
	var through := ""
	for f: String in ["mark_fill", "mark_rim"]:
		if (load("res://shaders/%s.gdshader" % f) as Shader).code.contains("depth_test_disabled"):
			through += f + " "
	_ok("what stands nearer covers the gold", through == "", through)
	g.marked.clear()
	g._show_marks()

# ---------- what never goes ----------

static func _floors(m: Node) -> void:
	var g: Game = m.game
	var th: SeeThrough = m.walk.through
	var kinds := {}
	var places := 0
	var cut: Array[String] = []
	var borne := 0
	var goes := 0
	var high := 0
	var along := 0
	var alone: Array[String] = []
	for b in g.blds:
		var key := "%s%d" % [b.id, b.lvl]
		if kinds.has(key) or not SeeThrough.solid_thing(b):
			continue
		kinds[key] = true
		var x := th.map_of(b)
		SeeParts.finish(x)
		goes += int(x.n > 1)
		var fl := _flames(b.mesh.mesh)
		high += fl[0]
		along += fl[1]
		for e: String in fl[2]:
			alone.append(key + " " + e)
		var stands := th._posts(b)
		places += stands.size()
		if not stands.is_empty():
			for q: Array in stands:
				var on := _under(b.mesh.mesh, q)
				borne += int(on == 0)
				if on > 0:
					cut.append("%s at %.1f,%.1f,%.2f" % [key, q[0], q[1], q[2]])
			await m.get_tree().process_frame
	_ok("what people stand and sit on never goes", cut.is_empty() and borne > 80, "%d places in %d kinds of buildings, %d with a floor or a seat right under them; %s" % [places, kinds.size(), borne, ", ".join(cut)])
	_ok("lamps overhead go with what they hang on", alone.is_empty() and along > 0, "%d flames, %d of them on a part that can go; %s" % [high, along, "; ".join(alone)])
	_ok("most buildings have a part that can go", goes * 2 > kinds.size(), "%d of %d" % [goes, kinds.size()])

## The flames of a building that burn overhead, and which of them do not go with what they hang on or stand on (the point of the
## building nearest to their foot): [how many, how many of those on a part that can go, [where it is not so]].
static func _flames(mesh: ArrayMesh) -> Array:
	var out := [0, 0, []]
	for s in mesh.get_surface_count():
		if not Flames.is_fire(mesh.surface_get_material(s)):
			continue
		var arr := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var kind: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
		for k in range(0, v.size(), 4):
			if kind[k].y > 0.5 or v[k].y < 1.2:
				continue
			var near := 9.0
			var on := 0
			for o in mesh.get_surface_count():
				if o == s:
					continue
				var other := mesh.surface_get_arrays(o)
				var w: PackedVector3Array = other[Mesh.ARRAY_VERTEX]
				for q in w.size():
					var d := w[q].distance_squared_to(v[k])
					if d < near:
						near = d
						on = _part(other, q)
			out[0] += 1
			out[1] += int(on > 0)
			if _part(arr, k) != on:
				out[2].append("%s part %d on part %d, %.2f off" % [v[k], _part(arr, k), on, sqrt(near)])
	return out

static func _part(arr: Array, k: int) -> int:
	var c: Variant = arr[Mesh.ARRAY_CUSTOM0]
	@warning_ignore("integer_division")
	return int(c[k * (c.size() / (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())]) if c != null else 0

## Of what bears a person at q [x, z, height]: the number of the part it belongs to (0: it stays; -1: nothing there).
static func _under(mesh: ArrayMesh, q: Array) -> int:
	var p := Vector2(q[0], q[1])
	var out := -1
	var near := 0.09
	for s in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		if arr[Mesh.ARRAY_CUSTOM0] == null:
			continue
		var part: Variant = arr[Mesh.ARRAY_CUSTOM0]
		@warning_ignore("integer_division")
		var step: int = part.size() / v.size()
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
		for k in range(0, idx.size() - 2, 3):
			var a := v[idx[k]]
			if absf(a.y - float(q[2])) > 0.4 or absf(a.x - p.x) > 3.0 or absf(a.z - p.y) > 3.0:
				continue
			var b := v[idx[k + 1]]
			var c := v[idx[k + 2]]
			if absf((b - a).cross(c - a).normalized().y) < 0.8 or not Geometry2D.point_is_inside_triangle(p, Vector2(a.x, a.z), Vector2(b.x, b.z), Vector2(c.x, c.z)):
				continue
			var gap := absf((a.y + b.y + c.y) / 3.0 - float(q[2]))
			if gap < near:
				near = gap
				out = int(roundf(part[idx[k] * step]))
	return out

## Look in on the cook from the back, without following anybody. Step only the view, so nobody
## else comes in for a meal and the cook stays at this one place throughout.
static func _workplace(m: Node) -> void:
	var g: Game = m.game
	var a: Agents = g.agents
	var b := Review._bld(g, "warung")
	var rig: CamRig = m.rig
	var w: Walk = m.walk
	var th := w.through
	var crew := a.folk
	var u := Agents.Unit.new()
	var q: Life.Beat = Life.work(b.id, b.lvl, 0)[0]
	u.work = b
	u.pos = a._world(b, q.x, q.z)
	u.node = Chars.make("petani", 0)
	a.add_child(u.node)
	u.node.global_position = Vector3(u.pos.x, q.y, u.pos.y)
	Chars.pose(u.node, q.anim, 1.0)
	a.folk = [u]
	rig.face(PI + b.rot)
	ReviewSight._look(m, b.center(), 3.5)
	rig.refresh()
	for k in 15:
		w._duck(0.1)
	_ok("an empty workshop stays whole", not th.worn.has(b))
	u.state = "work"
	var eyes := w.sight.workplace(g, rig, null)
	_ok("both hands are tracked at the griddle", eyes.size() == 1 and eyes[0][2].size() == 2 and eyes[0][2][0].distance_to(u.node.global_position) < 0.65)
	var d := th._way()
	var map := th.map_of(b)
	var bits := th._rays(b, map, u.node.global_position, d, Vector3(-d.z, 0, d.x), false, true)
	for k in 10:
		w._duck(0.1)
	var clear := bits > 1 and not w.sight.on
	for k in range(1, map.n):
		clear = clear and is_equal_approx(th.gone(b, k), 1.0 if bits & (1 << k) else 0.0)
	_ok("only the parts across the cook go in the close view", clear)
	# (a feast may begin while one looks in here, and the great hall takes longest to read: it is read beforehand all the same)
	var hall := g.find("balai")
	if th.worn.has(hall):
		th._undress(hall)
	while not SeeParts.idle():
		SeeParts.work(50.0)
	SeeParts._all.erase(hall.mesh.mesh)
	for k in 5:
		w._duck(0.1)
	_ok("the hall is read while one looks into a workshop", th._at_work and SeeParts.known(hall.mesh.mesh))
	SeeParts.finish(th.map_of(hall))
	rig.zoom = 5.5
	rig.refresh()
	for k in 15:
		w._duck(0.1)
	_ok("the stall closes up at village scale", not th.worn.has(b))
	m.ui.open_info(b)
	for k in 10:
		w._duck(0.1)
		m.outline._process(0.1)
	_ok("the selected stall can still be watched", th.worn.has(b) and m.outline._cut != Vector2i.ZERO)
	u.node.visible = false
	for k in 15:
		w._duck(0.1)
		m.outline._process(0.1)
	_ok("the stall and its line return when the cook leaves", not th.worn.has(b) and m.outline._cut == Vector2i.ZERO)
	m.ui.close_sheet()
	m.outline.clear()
	a.folk = crew
	u.node.free()
	rig.home(true)
	rig.refresh()

# ---------- what hides somebody ----------

static func _hidden(m: Node) -> void:
	var g: Game = m.game
	var w: Walk = m.walk
	var th := w.through
	var tried := 0
	var freed := 0
	var face := 0
	var shy := 0
	var back := 0
	var odd: Array[String] = []
	var done := {}
	for b in g.blds:
		if tried >= 12:
			break
		if done.has(b.id) or not SeeThrough.solid_thing(b) or b.mesh.mesh.get_aabb().end.y < 1.3:
			continue
		var x := th.map_of(b)
		SeeParts.finish(x)
		if x.n < 2:
			continue
		var c := Vector2(b.center().x, b.center().z)
		ReviewSight._look(m, b.center(), 3.6)
		m.rig.refresh()
		var d := th._way()
		var at := c - Vector2(d.x, d.z) * (minf(b.w(), b.d()) * 0.5 + 0.6)
		var hid := th._rays(b, x, Vector3(at.x, 0, at.y), d, Vector3(-d.z, 0, d.x), false)
		if hid < 2 or hid & 1:   # (nothing of it before them there that may go)
			continue
		done[b.id] = true
		tried += 1
		var u := ReviewSight._stand(m, at)
		await _wait(m, 0.1)
		var inv := b.mesh.global_transform.affine_inverse()
		if SeeParts.hit(x, inv * Vector3(at.x, 0.36, at.y), inv.basis * d) > 1 and SeeParts.hit(x, inv * Vector3(at.x, 0.52, at.y), inv.basis * d) > 1:   # (their face, not only their feet)
			face += 1
			shy += int(th.covered(u.node.global_position) and not w.bubbles._can(u, m.rig.vp_size()))
		ReviewSight._follow(m, u)
		for k in 200:   # (every house round about is read first: on a slow machine that takes its time)
			if SeeParts.idle():
				break
			await m.get_tree().process_frame
		await _wait(m, 1.0)
		var wear: SeeThrough.Wear = th.worn.get(b)
		var whole := wear != null
		var more := ""
		if wear != null:
			hid = th._rays(b, x, u.node.global_position, th._way(), Vector3(-d.z, 0, d.x), false)
			for k in range(1, x.n):
				if hid & (1 << k) and wear.gone[k] < 0.99:
					whole = false
				if not hid & (1 << k) and wear.gone[k] > 0.0:
					more += " part %d though it is not in the way" % k
		if whole and more == "" and not th.covered(u.node.global_position):
			freed += 1
		else:
			odd.append("%s (gone as a whole %s%s, still covered %s)" % [b.id, whole, more, th.covered(u.node.global_position)])
		# the other way round: before the building nothing goes
		u.pos = c + Vector2(d.x, d.z) * (maxf(b.w(), b.d()) * 0.75 + 0.8)
		u.node.position = Vector3(u.pos.x, 0, u.pos.y)
		await _wait(m, 1.4)
		if th.worn.has(b):
			odd.append(b.id + " goes though they stand before it")
		w.close()
		await _wait(m, 1.3)
		var left := false
		for k in b.mesh.mesh.get_surface_count():
			var o := b.mesh.get_surface_override_material(k)
			left = left or (o != null and o != MB.mat_cold and o != Flames.cold())
		back += int(not th.worn.has(b) and not left)
		u.director = null
	print("SIGHT behind %s" % ", ".join(done.keys()))
	_ok("hidden behind a house, no word is shown over it", face >= 4 and shy == face, "%d of %d" % [shy, face])
	_ok("what hides them goes as a whole, and nothing else", tried >= 5 and freed == tried and odd.is_empty(), "%d of %d %s" % [freed, tried, "; ".join(odd)])
	_ok("it is all back afterwards", back == tried, "%d of %d" % [back, tried])

# ---------- the wheel ----------

static func _notch(m: Node, nearer: bool, at: Vector2, factor := 1.0) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_WHEEL_UP if nearer else MOUSE_BUTTON_WHEEL_DOWN
	ev.pressed = true
	ev.factor = factor
	ev.position = at
	m.rig.gesture(ev, true)

static func _still(m: Node) -> void:
	for k in 300:
		if m.rig._wheel < 0.0:
			break
		await m.get_tree().process_frame

static func _wheel(m: Node) -> void:
	var rig: CamRig = m.rig
	var t: Terrain = m.game.terrain
	var s := rig.vp_size()
	var worst := 0.0
	var mid := Terrain.N * 0.5
	var top := Vector3(mid, 0, mid)   # the highest land
	for j in range(8, Terrain.N - 8):
		for i in range(8, Terrain.N - 8):
			var h := t._look_h(i, j)
			if h > top.y:
				top = Vector3(i, h, j)
	var off_land := 0.0
	for at: Vector3 in [Vector3(0.25, 0.3, 0), Vector3(0.8, 0.35, 0), Vector3(0.7, 0.75, 0), Vector3(0.5, 0.5, 0), Vector3(0.5, 0.5, 1), Vector3(0.4, 0.62, 1)]:   # (z 1: over that height)
		ReviewSight._look(m, Vector3(mid, 0, mid) if at.z < 0.5 else Vector3(top.x, 0, top.z), 18.0)
		rig.refresh()
		var sp := Vector2(at.x, at.y) * s
		var p := rig.land_at(sp)
		off_land = maxf(off_land, absf(p.y - t._look_h(clampf(p.x, 0.0, Terrain.N), clampf(p.z, 0.0, Terrain.N))))
		for k in 3:
			_notch(m, true, sp)
			await m.get_tree().process_frame
		await _still(m)
		worst = maxf(worst, rig.screen_of(p).distance_to(sp))
		_notch(m, false, sp, 2.0)
		await _still(m)
		worst = maxf(worst, rig.screen_of(p).distance_to(sp))
	_ok("the land under the pointer stays there", worst < 4.0 and off_land < 0.1, "%.1f points off at the most, the highest place %.1f high, %.2f off the land" % [worst, top.y, off_land])
	ReviewSight._look(m, Vector3(mid, 0, mid), rig.far_end())
	var n := 0
	while rig.zoom > CamRig.ZOOM_MIN + 0.01 and n < 40:
		_notch(m, true, s * 0.5)
		await _still(m)
		n += 1
	var back := 0
	while rig.zoom < rig.far_end() - 0.01 and back < 40:
		_notch(m, false, s * 0.5)
		await _still(m)
		back += 1
	_ok("some nine notches for the whole range", n >= 7 and n <= 10 and back >= 7 and back <= 10, "%d in, %d out, %.1f to %.1f" % [n, back, CamRig.ZOOM_MIN, rig.far_end()])
	ReviewSight._look(m, Vector3(mid, 0, mid), 20.0)
	_notch(m, true, s * 0.5, 3.0)
	await _still(m)
	var fast := rig.zoom
	ReviewSight._look(m, Vector3(mid, 0, mid), 20.0)
	for k in 3:
		_notch(m, true, s * 0.5)
	var early := rig.zoom
	await _still(m)
	_ok("a fast turn goes as far as its notches, softly", absf(fast - rig.zoom) < 0.05 and early > 15.0, "%.2f and %.2f, just after the turn %.1f" % [fast, rig.zoom, early])
	var u := ReviewSight._stand(m, Vector2(mid, mid))
	ReviewSight._follow(m, u, 5.0)
	await _wait(m, 0.5)
	var was := rig.zoom
	_notch(m, true, s * Vector2(0.9, 0.2))
	await _still(m)
	await _wait(m, 0.2)
	var off := Vector2(rig.target.x, rig.target.z).distance_to(u.pos)
	_ok("watching somebody it stays with them", off < 0.2 and rig.zoom < was * 0.8 and m.walk.mode == "follow", "%.2f tiles off, zoom %.1f to %.1f" % [off, was, rig.zoom])
	m.walk.close()
	u.director = null

# ---------- the buttons while walking ----------

## The thickest forest on the plain, the highest there is, and by the edges the camera looks in over (trees beyond the edge stand
## before it there): is the opening where the land in the middle of the picture is, and does every crown before that land go?
static func _woods(m: Node) -> void:
	var t: Terrain = m.game.terrain
	var rig: CamRig = m.rig
	var spots := {}
	for j in range(5, Terrain.N - 5):
		for i in range(5, Terrain.N - 5):
			var n := 0
			for y in range(-2, 3):
				for x in range(-2, 3):
					n += int(t.can_open(i + x, j + y))
			var h := t._look_h(i + 0.5, j + 0.5)
			for e: Array in [["plain", n - absf(h) * 20.0], ["hill", h * 10.0 + n if n >= 15 else -99.0], ["by the edge", float(n if maxi(i, j) >= Terrain.N - 7 else -99)]]:
				if not spots.has(e[0]) or e[1] > spots[e[0]][0]:
					spots[e[0]] = [e[1], Vector2(i + 0.5, j + 0.5), h, n]
	var good := 0
	var before := 0
	var said := PackedStringArray()
	for name_: String in spots:
		var q: Vector2 = spots[name_][1]
		ReviewSight._look(m, Vector3(q.x, 0, q.y), 3.0)
		rig.refresh()
		var off: Vector3 = Vector3(q.x, spots[name_][2], q.y) - rig.land_at(rig.vp_size() * 0.5)   # (bring that very spot into the middle)
		ReviewSight._look(m, Vector3(q.x + off.x, 0, q.y + off.z), 3.0)
		await _wait(m, 2.0)
		var si: Sight = m.walk.sight
		var p := si.woods_at + Vector3(0, 0.5, 0)
		var deep := absf(p.y - t._look_h(p.x, p.z))
		var aside := rig.screen_of(p).distance_to(rig.vp_size() * 0.5) / rig.vp_size().y
		var open := 0
		for mm: MultiMesh in t._woods:
			open += int(t._woods[mm][2])
		var bar := _barred(m, p)
		said.append("%s (%d of 25 wooded, %.1f high): %.2f off the land, %.3f of the picture aside, %.1f wide, %d kinds open, %d crowns before it, %d of them beyond the edge, %d stay" % [name_, spots[name_][3], spots[name_][2], deep, aside, si.woods_r, open, bar[0], bar[1], bar[2]])
		good += int(si.woods and deep < 0.15 and aside < 0.03 and si.woods_r > 1.0 and open > 0 and bar[2] == 0)
		before += bar[0]
	_ok("close over the forest the crowns before the middle go", good == spots.size() and before > 0, "; ".join(said))
	var deaf := 0
	for e: Array in t.outland.stand:
		var told: Variant = ((e[0] as ArrayMesh).surface_get_material(0) as ShaderMaterial).get_shader_parameter("see_crown")
		deaf += int(not told is Vector4 or (told as Vector4).w != 1.0)
	_ok("the trees beyond the edge step aside as well", deaf == 0 and not t.outland.stand.is_empty(), "%d of %d kinds do not" % [deaf, t.outland.stand.size()])
	ReviewSight._look(m, Vector3(Terrain.N * 0.5, 0, Terrain.N * 0.5), 18.0)
	await _wait(m, 1.0)

## The crowns between the land at p and the eye: [how many, those beyond the edge, those that stay although the shader is told all it
## needs (diorama_inc.gdshaderinc) of the others].
static func _barred(m: Node, p: Vector3) -> Array:
	var out := [0, 0, 0]
	var d: Vector3 = m.walk.through._way()
	var at: Vector3 = m.walk.sight.woods_at
	var clear: float = m.walk.sight.woods_r * 0.8
	var t: Terrain = m.game.terrain
	var all: Array = t.outland.stand.duplicate() if t.outland != null else []
	for mm: MultiMesh in t._woods:
		all.append([mm.mesh, t._plants._batches[mm].transforms])
	for e: Array in all:
		var mesh: ArrayMesh = e[0]
		if mesh == null or mesh.get_surface_count() == 0 or mesh.get_aabb().end.y < 1.6:
			continue
		var mat := mesh.surface_get_material(0) as ShaderMaterial
		var told: Variant = mat.get_shader_parameter("see_crown") if mat != null else null
		var box := mesh.get_aabb()
		for xf: Transform3D in e[1]:
			var size := xf.basis.get_scale().y
			var wide := maxf(box.size.x, box.size.z) * 0.3 * size
			var v := Vector2(xf.origin.x - p.x, xf.origin.z - p.z)
			var s := v.x * d.x + v.y * d.z
			var side := absf(v.x * d.z - v.y * d.x)
			var y := p.y + s * d.y   # (how high the ray passes over its foot)
			if size < 0.1 or s < wide or s > 14.0 or side > wide or y > xf.origin.y + box.end.y * size * 0.9 or y < xf.origin.y + box.end.y * size * 0.6:
				continue
			out[0] += 1
			out[1] += int(maxf(xf.origin.x, xf.origin.z) > Terrain.N)
			if not told is Vector4 or (told as Vector4).w != 1.0:
				out[2] += 1
				continue
			var c: Vector4 = told * size
			var high := 0.35 + 0.35 * clear
			var foot := xf.origin.y - at.y
			if minf(minf(clear + c.x - side, s + c.x - 0.25), minf(foot + c.z + high - maxf(0.0, s - c.x) * d.y, high + (s + c.x) * d.y - foot - c.y)) < 0.25:
				out[2] += 1
	return out

static func _buttons(m: Node) -> void:
	var w: Walk = m.walk
	var ui: UI = m.ui
	var g: Game = m.game
	var keep := [L.lang, m.get_window().size]
	var mid := g.find("istana").center()
	var u := ReviewSight._stand(m, Vector2(mid.x, mid.z + 3.0))
	var seen := 0
	var over: Array[String] = []
	for size: Vector2i in [Vector2i(1280, 720), Vector2i(1366, 768), Vector2i(1920, 1080), Vector2i(1600, 1200), Vector2i(1024, 600), Vector2i(844, 390), Vector2i(390, 844), Vector2i(1078, 1172)]:
		m.get_window().size = size
		for lang in 3:
			L.lang = lang
			ui.rebuild()
			for k in 3:
				await m.get_tree().process_frame
			u.director = null
			w.open(u)
			w.walk()
			for k in 4:
				await m.get_tree().process_frame
			for many: Array in [["stop"], ["greet", "place"], ["greet", "place", "sit", "join"], ["pick", "greet", "place", "sit", "pet", "work"], ["greet", "place", "sit", "pet", "join", "work", "cast", "boat"]]:
				for c in w.acts.get_children():
					w.acts.remove_child(c)
					c.free()
				for e: String in many:
					var b := ui.ibtn("chat", func() -> void: pass, 2, L.t("act_" + e), 34, true)
					b.custom_minimum_size = Vector2(84, 78)
					w.acts.add_child(b)
				w.acts.visible = true
				w._place()
				seen += 1
				var vp := w.root.get_viewport_rect().size
				var at := w.stick_home()
				var thumb := Rect2(at - Vector2(Walk.R, Walk.R), Vector2(Walk.R, Walk.R) * 2.0)
				var a := Rect2(w.acts.position, w.acts.size)
				var c := Rect2(w.card.position, w.card.size)
				var wrong := ""
				if a.intersects(c):
					wrong += " buttons over the card"
				if a.intersects(thumb):
					wrong += " buttons over the thumb's place"
				if c.intersects(thumb):
					wrong += " card over the thumb's place"
				if not Rect2(Vector2.ZERO, vp).encloses(a) or not Rect2(Vector2.ZERO, vp).encloses(c):
					wrong += " off the screen"
				if wrong != "":
					over.append("%dx%d %s, %d buttons:%s (%s, %s)" % [size.x, size.y, L.NAMES[lang], many.size(), wrong, a, c])
			w._acts_key = "?"
			w.close()
	print("SIGHT %d times card and buttons on 8 screens in 3 languages" % seen)
	_ok("walking, card, buttons and thumb lie side by side", over.is_empty() and seen == 120, "%d over each other: %s" % [over.size(), "; ".join(over.slice(0, 6))])
	L.lang = keep[0]
	m.get_window().size = keep[1]
	ui.rebuild()
	u.director = null
	await _wait(m, 0.3)

# ---------- an event that has been left ----------

static func _left(m: Node) -> void:
	var g: Game = m.game
	var mo: Moments = m.moments
	var eye: EventCam = mo.eye
	var rig: CamRig = m.rig
	var f = g.fest
	var had: Array = [f.today, f.events.now]
	var acts: Array[Festival.Act] = []
	for p: Vector3 in [Vector3(20, 0, 20), Vector3(40, 0, 40), Vector3(20.5, 0, 20)]:   # a funeral at the house, its next scene at the graves; and a story told beside the house
		var act := Festival.Act.new()
		act.mid = p
		act.key = "main"
		act.own = acts.size() < 2
		act.topic = "" if act.own else "th_x"
		acts.append(act)
	f.today = {}
	f.events.now = {"kind": "funeral", "comm": "cina", "home": "", "day": g.day}
	mo.on = true
	Prefs.auto_cam = true
	eye._left.clear()
	var got: Array = []
	for how: String in ["drag", "Esc"]:
		eye._left.clear()
		eye.go(func() -> Vector3: return acts[0].mid, Moments.EVENT_ZOOM)
		eye._act = acts[0]
		var at_it := eye.on
		if how == "drag":
			rig.dragged.emit()
		else:
			var ev := InputEventKey.new()
			ev.physical_keycode = KEY_ESCAPE
			ev.pressed = true
			mo.heard(ev)
		var gone := not eye.on
		var row := [how, at_it, gone]
		for act in acts:
			row.append(eye.left(act.mid, act))
		got.append(row)
	f.events.now = {"kind": "wedding", "comm": "cina", "home": "x", "day": g.day}
	var next := eye.left(acts[0].mid, acts[0])   # the day after, a wedding at the same place
	f.today = had[0]
	f.events.now = had[1]
	eye.let_go()
	eye._left.clear()
	mo.on = false
	Prefs.auto_cam = false
	print("SIGHT left by hand [how, was there, let go, back to: the same scene, its next scene elsewhere, a story beside it]: ", got)
	_ok("an event left by hand stays left, another one does call", got == [["drag", true, true, true, true, false], ["Esc", true, true, true, true, false]] and not next)
