class_name ReviewWet
extends RefCounted
## Grass, water and wet feet, looked at on the screen. (Command line only.)
##
## Pictures:  --wet=<name>:<x>|<z>:<zoom>:<hour>[:<rain>[:<wet>[:<turned by, degrees>[:<seconds let go by>]]]];...  with --shot=out.png:
##            one picture of each place, out_<name>.png. rain 0..1 falls now, wet 0..1 is how wet everything is (after rain: 0:1;
##            film~soaked sets the two apart: 0~0.6). Instead of <x>|<z> also @grass @shallows @road @sand (somebody walks there, just
##            now, and a buffalo with them in the grass and the water) and @<building id>
## Check:     --check=wet [--part=sea|grass|water|prints|dry|eaves]: no line in the sea where the map ends, the grass that leans and comes
##            up again, rings where somebody wades, wet prints that come and go, the ground dark after rain and dry later, the eaves

static func _wait(m: Node, secs: float) -> void:   # (nothing is drawn meanwhile: without a graphics chip every picture takes a second)
	RenderingServer.render_loop_enabled = false
	await m.get_tree().create_timer(secs, true, false, true).timeout

## The weather and the hour held so.
static func hold(g: Game, t: float, rain: float, wet: float, soaked := -1.0) -> void:
	g.sky.t = t
	g.sky.speed = 0.0
	g.sky.heavy = false
	g.sky._peak = maxf(rain, 0.01)
	g.sky.raining = rain > 0.0
	g.sky.rain_left = 1.0e9
	g.sky.next_rain = 1.0e9
	g.sky.rain_strength = rain
	g.sky.overcast = sqrt(rain)
	g.sky.wet = maxf(wet, minf(1.0, rain * 1.6))
	if "soaked" in g.sky:
		g.sky.set("soaked", maxf(g.sky.wet, soaked))

static func aim(m: Node, p: Vector2, zoom: float, turn := 0.0) -> void:
	var rig: CamRig = m.rig
	CamRig.spin = deg_to_rad(turn)
	rig._has_goal = false
	rig._zoom_goal = -1.0
	rig.target = Vector3(p.x, 0, p.y)
	rig.zoom = zoom

const PLACES := ["grass", "shallows", "road", "sand", "path"]
const STEP := 1.0 / 60.0

static func wake(m: Node) -> Variant:
	return m.game.agents.find_children("*", "Wake", false, false)[0]

static func place(m: Node, kind: String) -> Vector2:
	if kind == "path":   # people have walked across a meadow for days (Trails)
		var at := ReviewFeet.spot(m, "grass")
		var look: Look = m.game.terrain.look
		for k in 60:
			for q in 49:
				look.trails.tread(at + Vector2(-3.0 + q * 0.125, 0.3 * sin((q - 24) * 0.2)), 0.5)
		look._paint_land()
		print("WETPIC a path at %s, trodden %.2f, beside it %.2f; %d cells" % [at, look.wear_at(at), look.wear_at(at + Vector2(0.0, 1.0)), look.trails.worn.size()])
		return at
	if kind != "sand":
		return ReviewFeet.spot(m, kind)
	var t: Terrain = m.game.terrain
	for j in range(int(Terrain.SEA_Z) - 8, Terrain.N - 1):
		for i in range(12, Terrain.N - 12):   # a beach with a little water before it and room to walk out
			var p := Vector2(i + 0.5, j + 0.5)
			if t.tile(i, j) == Terrain.SAND and t.tile(i, j + 1) == Terrain.WATER and t.tile(i, j - 1) == Terrain.SAND and not m.game.occ.has(Vector2i(i, j)) and not m.game.occ.has(Vector2i(i, j - 1)):
				return p
	return Vector2.INF

## People (and a buffalo) go about at such a place for some seconds, with Wake behind them; they stay as they are then. The caller
## sends them off with `away`.
static var _folk: Array = []
static var _beast: Node3D

static func go_about(m: Node, kind: String, at: Vector2, secs: float, beast := true) -> void:
	ReviewFeet.still(m)
	away(m)
	var w: Variant = wake(m)
	w.set_process(false)
	m.rig.refresh()
	var starts := [Vector2(-0.9, 0.25), Vector2(0.75, -0.35), Vector2(0.1, 0.85)]
	var ends := [Vector2(0.9, 0.35), Vector2(-0.8, -0.3), Vector2(0.1, 0.85)]
	if kind == "sand":   # out of the water and up the beach
		starts = [Vector2(-0.5, 1.1), Vector2(0.5, 0.9), Vector2(1.1, 0.9)]
		ends = [Vector2(-0.3, -1.4), Vector2(0.9, -1.2), Vector2(1.1, 0.9)]
	for k in 3:
		var u: Agents.Unit = ReviewFeet._one(m, ["grown", "child", "grown"][k], at + starts[k])
		u.path = PackedVector2Array([at + ends[k]]) if k < 2 else PackedVector2Array()
		_folk.append(u)
	if beast and kind in ["grass", "shallows"]:
		_beast = Chars.make_animal("kerbau")
		m.game.agents.add_child(_beast)
		_beast.rotation.y = PI * 0.5
	for q in int(secs / STEP):
		for k in 3:
			ReviewFeet._go(m, _folk[k], ["grown", "child", "grown"][k], STEP)
		m.game.agents.clock -= STEP * 2.0
		if is_instance_valid(_beast):
			var p := at + Vector2(-1.0 + 0.55 * minf(q * STEP, secs - 0.4), -1.0)
			_beast.position = Vector3(p.x, m.game.agents.ground_y(p), p.y)
		w.tick(STEP)
	print("WETPIC %s: %d near, %d lean the grass, %d rings, %d prints; grass grown %.2f" % [kind, w.near.size(), w.legs, Array(w.rings).filter(func(r: Vector4) -> bool: return r.w > 0.0).size(), w.prints(), m.game.terrain.turf._grown])

static func away(m: Node) -> void:
	for u: Agents.Unit in _folk:
		u.director = null
		u.node.position = Vector3(1, -9, 1)
		m.game.agents._held(u)
	_folk.clear()
	if is_instance_valid(_beast):
		_beast.free()

static func pictures(m: Node, spec: String) -> void:
	var g: Game = m.game
	m.moments.on = false
	m.ui.close_sheet()
	m.ui.visible = m.arg("noui") == ""
	g.peace = true
	if g.terrain.outland != null:
		g.terrain.outland.finish()
	for e: String in spec.split(";", false):
		var q := e.split(":")
		var set_ := q[1].begins_with("@")
		var at := Vector2.ZERO if set_ else Vector2(float(q[1].get_slice("|", 0)), float(q[1].get_slice("|", 1)))
		var rain := float(q[4]) if q.size() > 4 else 0.0
		var wet := float(q[5].get_slice("~", 0)) if q.size() > 5 else 0.0
		var soaked := float(q[5].get_slice("~", 1)) if q.size() > 5 and "~" in q[5] else -1.0
		hold(g, float(q[3]), rain, wet, soaked)
		if set_ and not q[1].substr(1) in PLACES:
			var id := q[1].substr(1)
			var b := g.find(id)
			if b == null:
				b = _build(g, id)
			if b == null:
				print("WETPIC no room for %s here" % id)
				continue
			at = Vector2(b.node.position.x, b.node.position.z) + b.plan() * 0.5
			set_ = false
		elif set_:
			at = place(m, q[1].substr(1))
		aim(m, at, float(q[2]), float(q[6]) if q.size() > 6 else 0.0)
		await _wait(m, float(q[7]) if q.size() > 7 else 1.0)
		hold(g, float(q[3]), rain, wet, soaked)
		if set_:
			aim(m, at, float(q[2]), float(q[6]) if q.size() > 6 else 0.0)
			go_about(m, q[1].substr(1), at, 1.9)
		await m.get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		for k in 3:
			await RenderingServer.frame_post_draw
		var t0 := Time.get_ticks_usec()
		for k in 3:
			await RenderingServer.frame_post_draw
		var img: Image = m.get_viewport().get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		img.save_png(m.arg("shot").replace(".png", "_%s.png" % q[0]))
		print("WETPIC %s %.0f ms, %d draw calls, %d thousand triangles" % [q[0], (Time.get_ticks_usec() - t0) / 3000.0,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
	CamRig.spin = 0.0

## Such a building in the nearest free place, a few weeks old.
static func _build(g: Game, id: String) -> Game.Bld:
	for k in 900:
		var p := (Vector2(Terrain.N, Terrain.N) * 0.5 + Vector2.from_angle(k * 2.39996) * sqrt(k) * 0.7).floor()
		if g.can_place(id, int(p.x), int(p.y)) == "":
			var b := g.place(id, int(p.x), int(p.y), true)
			b.laid = g.day - 20
			g.terrain.look.touch()
			return b
	return null

# ---------- the check ----------

static var _bad := 0

static func _ok(what: String, ok: bool, more := "") -> void:
	print("WET %s %s%s" % ["ok  " if ok else "BAD ", what, "" if more == "" else ": " + more])
	_bad += int(not ok)

static func check(m: Node) -> void:
	var g: Game = m.game
	m.moments.on = false
	m.ui.close_sheet()
	m.ui.visible = false
	g.peace = true
	if g.terrain.outland != null:
		g.terrain.outland.finish()
	ReviewFeet.still(m)
	_bad = 0
	var part: String = m.arg("part")
	for p: Array in [["sea", _sea], ["grass", _grass], ["water", _water], ["prints", _prints], ["dry", _dries], ["eaves", _eaves]]:
		if part == "" or part == p[0]:
			await (p[1] as Callable).call(m)
	away(m)
	CamRig.spin = 0.0
	print("WET all well" if _bad == 0 else "WET %d wrong" % _bad)

static func _shot(m: Node) -> Image:
	m.rig.refresh()
	m.game.sky.apply(0.0)
	RenderingServer.render_loop_enabled = true   # (in between nothing is drawn)
	for k in 2:
		await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	var img: Image = m.get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	return img

## The colour of the picture about a place of the world (the mean of a few points round it).
static func _at(m: Node, img: Image, p: Vector3) -> Vector3:
	var q: Vector2 = m.rig.cam.unproject_position(p) * Vector2(img.get_size()) / m.get_viewport().get_visible_rect().size
	var sum := Vector3.ZERO
	var n := 0
	for d: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var k := Vector2i(q) + d
		if k.x >= 0 and k.y >= 0 and k.x < img.get_width() and k.y < img.get_height():
			var c := img.get_pixelv(k)
			sum += Vector3(c.r, c.g, c.b) * 255.0
			n += 1
	return sum / maxf(1.0, n)

## Where the sea begins along a line x.
static func _waterline(x: float) -> float:
	var z := Terrain.SEA_Z - 2.0
	while z < Terrain.N - 2.0 and Terrain.water_dist(x, z) > -0.25:
		z += 0.05
	return z

static var _worst := 0.0   # (where along the line it was)

## How much the picture changes across a line x, in 255ths: along the line in short stretches from north to south, each the middle one of
## many steps at several moments. A glint, or a wave that happens to lie there, is gone from that; a line that stays is not.
static func _step(m: Node, moments: Array, x: float, from: float, to: float) -> float:
	var most := 0.0
	var last := 0.0
	var z := from
	while z < to:
		var d := [[], [], []]
		for img: Image in moments:
			for k in 12:
				var zz := z + k * 0.05
				var c4: Array = [-0.42, -0.14, 0.14, 0.42].map(func(o: float) -> Vector3: return _at(m, img, Vector3(x + o, Terrain.WATER_Y, zz)))
				# the step here without the slope to its left and right: weed on the sea bed has soft sides, a line has none
				var e: Vector3 = (c4[2] - c4[1]) - 0.5 * ((c4[3] - c4[2]) + (c4[1] - c4[0]))
				for c in 3:
					(d[c] as Array).append(e[c])
		var sum := 0.0
		for c in 3:
			var l: Array = d[c]
			l.sort()
			sum += absf(float(l[l.size() / 2])) / 3.0
		if minf(sum, last) > most:   # two stretches one after the other: a line runs on, a scrap of foam or a glint does not
			most = minf(sum, last)
			_worst = z
		last = sum
		z += 0.6
	return most

## The sea goes on across the edge of the map: nothing changes there that does not change as much a tile or two beside it.
static func _sea(m: Node) -> void:
	var g: Game = m.game
	var t: Terrain = g.terrain
	if not t._shores.is_empty():
		print("WET (an island: the sea is all round it)")
	var hidden: Array = []
	for n: Node3D in [g.agents, g.small if "small" in g else null]:
		if n != null and n.visible:
			n.visible = false
			hidden.append(n)
	for e: Array in [["east", float(Terrain.N)], ["west", 0.0]]:
		var x0: float = e[1]
		var z0 := _waterline(x0)
		for look: Array in [["by day", 0.3, 0.0, 0.0], ["at dusk", 0.49, 0.0, 0.0], ["in the rain", 0.3, 0.8, 0.0], ["at night", 0.9, 0.0, 0.0], ["turned round", 0.3, 0.0, 45.0]]:
			hold(g, look[1], look[2], 0.0)
			aim(m, Vector2(x0, z0 + 1.6), 4.6, look[3])
			var seen: Array = []
			for again in 4:   # so many moments of the waves
				seen.append(await _shot(m))
				await _wait(m, 1.1)
			var edge := _step(m, seen, x0, z0 - 0.3, z0 + 3.0)
			var where := _worst
			var l := PackedFloat32Array()
			for d: float in [-2.0, -1.5, -1.0, 1.0, 1.5, 2.0]:
				var zd := _waterline(x0 + d)   # (the shore runs aslant: each of them begins at its own)
				l.append(_step(m, seen, x0 + d, zd - 0.3, zd + 3.0))
			l.sort()
			var beside := (l[2] + l[3]) * 0.5   # (the middle one: a rock or a roof in the way of the others does not count)
			if m.arg("keep") != "" and (edge >= beside * 1.5 + 6.0):   # --keep=1: what it looked like
				(seen[0] as Image).save_png(m.arg("shot").replace(".png", "_%s_%s.png" % [e[0], String(look[0]).replace(" ", "")]))
			_ok("no line in the sea at the %s edge %s" % [e[0], look[0]], beside > 0.0 and edge < beside * 1.5 + 6.0, "%.1f of 255 across it (%.1f tiles from the waterline, %s in the picture), %.1f beside it" % [edge, where - z0, m.rig.cam.unproject_position(Vector3(x0, Terrain.WATER_Y, where)).round(), beside])
	for n: Node3D in hidden:
		n.visible = true

## How much the picture changed about a place, in 255ths: the third of the spots that changed most (between the blades there is bare soil,
## which nobody can press down).
static func _dull(img: Image, other: Image, m: Node, mid: Vector2, r: float, y: float) -> float:
	var all := PackedFloat32Array()
	for k in 90:
		var q := mid + Vector2.from_angle(k * 2.39996) * r * sqrt((k + 0.5) / 90.0)
		all.append((_at(m, img, Vector3(q.x, y, q.y)) - _at(m, other, Vector3(q.x, y, q.y))).length())
	all.sort()
	var d := 0.0
	for k in range(60, 90):
		d += all[k] / 30.0
	return d

static func _grass(m: Node) -> void:
	var g: Game = m.game
	var at := place(m, "grass")
	hold(g, 0.3, 0.0, 0.0)
	aim(m, at, 2.6)
	go_about(m, "grass", at, 1.5)
	var w: Variant = wake(m)
	var u: Agents.Unit = _folk[2]   # (stands still)
	var beast := Vector2(_beast.position.x, _beast.position.z)
	var mat: ShaderMaterial = g.terrain.turf._mat
	_ok("the grass is told of those who stand in it", int(mat.get_shader_parameter("legs")) >= 3 and w.legs <= w.LEGS, "%d" % w.legs)
	var there := u.pos
	_send_off(m)
	var down: Image = await _shot(m)
	var n: int = w.legs
	for k in 60:
		w.tick(STEP * 4.0)
	_ok("and it is up again when they have gone", w.legs == 0 and int(mat.get_shader_parameter("legs")) == 0, "%d, %d" % [n, w.legs])
	var up: Image = await _shot(m)
	var still_: Image = await _shot(m)
	var y := g.terrain.height(at.x, at.y)
	var wind := maxf(_dull(up, still_, m, there, 0.15, y), _dull(up, still_, m, beast, 0.25, y))
	_ok("a person's legs press it down", _dull(down, up, m, there, 0.15, y) > wind * 1.5 + 2.0, "%.1f of 255, the wind alone %.1f" % [_dull(down, up, m, there, 0.15, y), wind])
	_ok("and a buffalo's", _dull(down, up, m, beast, 0.25, y) > wind * 1.5 + 2.0, "%.1f" % _dull(down, up, m, beast, 0.25, y))
	# what it costs, in the middle of the town (docs/PERFORMANCE.md)
	aim(m, _middle(g), 12.0)
	m.rig.refresh()
	for k in 30:
		w.tick(STEP)
	var each := PackedInt64Array()
	for k in 600:
		var t0 := Time.get_ticks_usec()
		w.tick(STEP)
		each.append(Time.get_ticks_usec() - t0)
	each.sort()
	print("TIMING Wake: %d us in the middle one of 600 frames, for %d people and animals in the picture" % [each[300], w.near.size()])
	aim(m, at, 2.6)
	m.rig.refresh()
	# the grass behind somebody comes up in its own time
	go_about(m, "grass", at, 1.0, false)
	var one: Variant = w.near[_folk[0].node.get_instance_id()]
	var behind: float = one.tail.distance_to(_folk[0].pos)
	for k in 120:
		w.tick(STEP)
	_ok("it stays down for a moment behind whoever goes", behind > 0.15 and behind < 1.2 and one.tail.distance_to(_folk[0].pos) < 0.1, "%.2f tiles, then %.2f" % [behind, one.tail.distance_to(_folk[0].pos)])
	var low := Prefs.low
	Prefs.low = true
	w.tick(STEP)
	_ok("none of it on Saver", w.near.is_empty() and int(mat.get_shader_parameter("legs")) == 0)
	Prefs.low = low
	away(m)

## Where the houses are: most people are about there.
static func _middle(g: Game) -> Vector2:
	var sum := Vector2.ZERO
	var n := 0
	for b: Game.Bld in g.blds:
		sum += Vector2(b.node.position.x, b.node.position.z)
		n += 1
	return sum / maxf(1.0, n)

## Out of the picture, but the shaders still think them there until Wake looks again.
static func _send_off(m: Node) -> void:
	away(m)

static func _water(m: Node) -> void:
	var g: Game = m.game
	var w: Variant = wake(m)
	var at := place(m, "shallows")
	hold(g, 0.3, 0.0, 0.0)
	aim(m, at, 2.6)
	go_about(m, "shallows", at, 2.2)
	var mat: ShaderMaterial = g.terrain.water_mat
	var box: Vector4 = mat.get_shader_parameter("wade_box")
	var far := 0.0
	var n := 0
	for r: Vector4 in w.rings:
		if r.w <= 0.0:
			continue
		n += 1
		var near_ := 9.0
		for u: Agents.Unit in _folk:
			near_ = minf(near_, Vector2(r.x, r.y).distance_to(u.pos))
		near_ = minf(near_, Vector2(r.x, r.y).distance_to(Vector2(_beast.position.x, _beast.position.z)))
		far = maxf(far, near_)
		if g.terrain.tile(floori(r.x), floori(r.y)) != Terrain.WATER:
			far = 99.0
	_ok("rings where somebody wades", n >= 2 and box.z > box.x and far < 1.4, "%d, at most %.2f tiles from them" % [n, far])
	var who := Vector2.ZERO
	for u: Agents.Unit in _folk:
		if u.node.position.y < Terrain.WATER_Y - 0.02:
			who = u.pos
	away(m)
	var with: Image = await _shot(m)
	for k in 150:
		w.tick(STEP)
	box = mat.get_shader_parameter("wade_box")
	var none := Array(w.rings).all(func(r: Vector4) -> bool: return r.w <= 0.0)
	_ok("and none where nobody does", none and box.z < box.x, str(box))
	var calm: Image = await _shot(m)
	var again: Image = await _shot(m)
	var a := _dull(with, calm, m, who, 0.45, Terrain.WATER_Y)
	var b := _dull(calm, again, m, who, 0.45, Terrain.WATER_Y)
	_ok("they are seen in the picture", a > b * 1.4 + 1.5, "%.1f of 255, the water alone %.1f" % [a, b])
	aim(m, place(m, "grass"), 2.6)
	go_about(m, "grass", place(m, "grass"), 1.0)
	_ok("nor round people in the grass", w.legs >= 3 and Array(w.rings).all(func(r: Vector4) -> bool: return r.w <= 0.0))
	away(m)

static func _prints(m: Node) -> void:
	var g: Game = m.game
	var w: Variant = wake(m)
	# on a dry day nobody leaves any on the road...
	hold(g, 0.3, 0.0, 0.0)
	var road := place(m, "road")
	aim(m, road, 3.0)
	_forget(w)
	var was: int = w.laid
	go_about(m, "road", road, 1.8)
	_ok("dry feet leave no prints", w.laid == was, "%d" % (w.laid - was))
	away(m)
	# ...after a shower some do, and not in the shower
	_forget(w)
	hold(g, 0.3, 0.0, 0.0, 0.6)
	go_about(m, "road", road, 1.8)
	_ok("after rain they do", w.laid - was >= 3 and w.visible, "%d" % (w.laid - was))
	away(m)
	_forget(w)
	was = w.laid
	hold(g, 0.3, 0.7, 0.0)
	go_about(m, "road", road, 1.8)
	_ok("none in the rain itself", w.laid == was, "%d" % (w.laid - was))
	away(m)
	# a path in the grass: bare enough that no blade of the lawn stands on it, and a wet foot shows there, but not beside it
	var path := place(m, "path")
	var worn: float = g.terrain.look.wear_at(path)
	var lawn: float = g.terrain.look.wear_at(path + Vector2(0.0, 1.0))
	_ok("a path in the grass is bare and takes prints, the grass beside it does not", worn * 2.2 > 1.0 and w.shows(path) > 0.5 and lawn < 0.2 and w.shows(path + Vector2(0.0, 1.0)) == 0.0, "trodden %.2f and %.2f" % [worn, lawn])
	# out of the water and up the beach
	var sand := place(m, "sand")
	if sand == Vector2.INF:
		print("WET (no beach here)")
		return
	hold(g, 0.3, 0.0, 0.0)
	aim(m, sand, 2.6)
	_forget(w)
	was = w.laid
	go_about(m, "sand", sand, 2.2)
	var n: int = w.laid - was
	_ok("who comes out of the water leaves a row of them", n >= 4 and n < 60 and w.prints() >= n, "%d" % n)
	away(m)
	var on := 0
	var wrong := 0
	var marks: Array[Vector3] = []
	for k in w.PRINTS:
		if w._clock - w._born[k] < 6.0 and w._born[k] > 0.0:
			var p: Vector3 = w.multimesh.get_instance_transform(k).origin
			on += 1
			wrong += int(w.shows(Vector2(p.x, p.z)) <= 0.0 or absf(p.y - g.agents.ground_y(Vector2(p.x, p.z))) > 0.06)
			if w._clock - w._born[k] < 2.4:
				marks.append(p)
	_ok("on the ground, where a print shows", on > 0 and wrong == 0, "%d of %d are not" % [wrong, on])
	var with: Image = await _shot(m)
	var t := 0.0
	while t < w.DRIES + 0.5:
		w.tick(0.1)
		t += 0.1
	_ok("they dry and are gone, and so is their draw", w.prints() == 0 and not w.visible, "%d" % w.prints())
	var bare: Image = await _shot(m)
	var darker := 0
	for p in marks:
		darker += int((_at(m, bare, p) - _at(m, with, p)).dot(Vector3.ONE) > 12.0)
	_ok("they are seen in the picture", darker >= 2, "%d of %d darken the ground" % [darker, marks.size()])

static func _forget(w: Variant) -> void:
	w.near.clear()
	w._line.clear()
	w._till = 0.0
	w._born.fill(-99.0)

static func _dries(m: Node) -> void:
	var g: Game = m.game
	away(m)
	# the weather itself: the film goes soon, what the earth has drunk stays, and goes in the end
	var sky: DaySky = g.sky
	hold(g, 0.3, 0.7, 1.0)
	sky.speed = 0.0
	sky.raining = false
	sky.rain_left = 0.0
	sky.next_rain = 1.0e9
	var gone := [0.0, 0.0]
	var mid := 0.0
	for k in 4000:
		sky.apply(0.1)
		if sky.wet > 0.0:
			gone[0] = k * 0.1
			mid = sky.soaked
		if sky.soaked > 0.0:
			gone[1] = k * 0.1
	_ok("the film dries within a minute, the earth over minutes", gone[0] < 70.0 and mid > 0.5 and gone[1] > gone[0] * 2.0 and gone[1] < 300.0, "%.0f s and %.0f s; %.2f is left of the one when the other is gone" % [gone[0], gone[1], mid])
	# the picture: a road, trodden earth and a thatched roof, dark after the rain, half dry, dry
	var spots := {}
	var road := place(m, "road")
	spots["the road"] = Vector3(road.x, 0.0, road.y)
	for j in range(4, Terrain.N - 4):
		for i in range(4, Terrain.N - 4):
			var q := Vector2(i + 0.5, j + 0.5)
			if not spots.has("trodden earth") and g.terrain.tile(i, j) == Terrain.GRASS and g.terrain.look.wear_at(q) > 0.55 and not g.occ.has(Vector2i(i, j)) and g.terrain.look._roof[j * Terrain.N + i] <= 0.0:
				spots["trodden earth"] = Vector3(q.x, 0.0, q.y)
	var beach := place(m, "sand")
	if beach != Vector2.INF:
		spots["sand"] = Vector3(beach.x, 0.0, beach.y - 0.8)
	# the ground a plot brings with it (MB.soil) and a path in the grass (Trails) are of the same earth
	var market := g.find("pasar")
	if market == null:
		market = _build(g, "pasar")
	if market != null:
		var mid_ := Vector2(market.node.position.x, market.node.position.z) + market.plan() * 0.5
		spots["the ground of a plot"] = Vector3(mid_.x - 0.6, 0.0, mid_.y + 0.6)
	var path := place(m, "path")
	spots["a path in the grass"] = Vector3(path.x, 0.0, path.y)
	g.terrain.look.set_process(false)
	var dark := {}
	g.agents.visible = false
	for name_: String in spots:
		var p: Vector3 = spots[name_]
		p.y = g.terrain._look_h(p.x, p.z)
		aim(m, Vector2(p.x, p.z), 4.0)
		var l := PackedFloat32Array()
		for soaked: float in [0.95, 0.45, 0.0]:
			hold(g, 0.3, 0.0, 0.0, soaked)
			var img: Image = await _shot(m)
			var sum := 0.0
			for k in 80:
				var o := Vector2.from_angle(k * 2.39996) * (0.12 if name_ == "a path in the grass" else 0.25 if name_ == "the ground of a plot" else 0.45) * sqrt((k + 0.5) / 80.0)
				sum += _at(m, img, p + Vector3(o.x, 0, o.y)).dot(Vector3.ONE) / 240.0
			l.append(sum)
		var say := "%.0f, %.0f, %.0f of 255" % [l[0], l[1], l[2]]
		dark[name_] = l[0] / l[2]
		if name_ == "sand":
			_ok("sand is not darkened for so long", absf(l[0] - l[2]) < l[2] * 0.06, say)
		else:
			_ok("%s is dark after rain, paler later and dry in the end" % name_, l[0] < l[2] * 0.9 and l[1] >= l[0] and l[1] <= l[2] * 1.03, say)
	g.agents.visible = true
	g.terrain.look.set_process(true)
	if dark.has("the ground of a plot"):
		_ok("a plot is as dark as the path that leads to it", absf(dark["the ground of a plot"] - dark["a path in the grass"]) < 0.16, "%.2f and %.2f of what they are when dry" % [dark["the ground of a plot"], dark["a path in the grass"]])
	var damp := FileAccess.get_file_as_string("res://shaders/damp.gdshaderinc")
	var says := func(cover: float, sun: float, soaked: float) -> float:
		return by_review()._shader_says(damp, "damp_left", {"cover": cover, "sun": sun, "patchy": 0.5, "soaked": soaked})
	_ok("open and sunny places dry first", says.call(0.0, 1.0, 0.45) < says.call(0.0, 0.0, 0.45) and says.call(0.0, 0.0, 0.45) < says.call(1.0, 0.0, 0.45) and says.call(0.0, 0.0, 0.0) == 0.0 and says.call(0.0, 1.0, 1.0) > 0.99, "%.2f in the sun, %.2f in the open, %.2f under trees" % [says.call(0.0, 1.0, 0.45), says.call(0.0, 0.0, 0.45), says.call(1.0, 0.0, 0.45)])
	var wide := PackedFloat32Array()
	for pooled: float in [1.0, 0.6, 0.3, 0.0]:
		var n := 0.0
		for k in 50:
			n += float(by_review()._shader_says(damp, "pool_here", {"pooled": pooled, "hollow": 0.2 + k * 0.01})) / 50.0
		wide.append(n)
	_ok("a puddle shrinks", wide[0] > wide[1] and wide[1] > wide[2] and wide[2] > 0.0 and wide[3] == 0.0, str(wide))

static func by_review() -> Variant:
	return load("res://scripts/review.gd")

static func _eaves(m: Node) -> void:
	var g: Game = m.game
	var e: Variant = g.agents.find_children("*", "Eaves", false, false)[0]
	e.set_process(false)
	var b := g.find("rumah")
	aim(m, Vector2(b.node.position.x, b.node.position.z) + b.plan() * 0.5, 5.0)
	m.rig.refresh()
	hold(g, 0.3, 0.0, 0.0)
	e.drip = 0.0
	e.tick(STEP)
	_ok("nothing drips on a dry day", not e.visible)
	hold(g, 0.3, 0.7, 0.0)
	for k in 1200:
		e.tick(STEP)
	var wrong := 0
	var houses := {}
	for s: Array in e.seats:
		houses[s[2]] = true
		wrong += int((s[0] as Vector3).y - float(s[1]) < -0.3 or float(s[1]) < 0.2 or (s[0] as Vector3).y > 6.0)
	_ok("in the rain it drips from the eaves", e.visible and e.seats.size() >= 12 and houses.size() >= 2 and wrong == 0, "%d places at %d houses, %d of them wrong" % [e.seats.size(), houses.size(), wrong])
	hold(g, 0.3, 0.0, 0.0, 0.9)
	for k in 600:
		e.tick(STEP)
	var later: float = e.drip
	_ok("for a while after it, ever fewer", e.visible and later > 0.3 and later < 0.95, "%.2f after 10 s" % later)
	for k in 600:
		e.tick(0.1)
	_ok("and then no more", not e.visible and e.drip == 0.0)
	hold(g, 0.3, 0.7, 0.0)
	var low := Prefs.low
	Prefs.low = true
	for k in 60:
		e.tick(STEP)
	_ok("nor on Saver", not e.visible)
	Prefs.low = low
	e.set_process(true)
	hold(g, 0.3, 0.0, 0.0)
