class_name ReviewTurnview
extends RefCounted
## The view turned all the way round (CamRig.spin). (Command line only.)
## --around=<what>[:<zoom>];<what>... with --shot: each place from eight sides (or --sides=N), side by side on one sheet:
##   <building id>, x|z, all (the whole land), person (a villager, followed), event (whatever feast the day has)

static func _wait(m: Node, secs: float) -> void:
	await m.get_tree().create_timer(secs, true, false, true).timeout

static func pictures(m: Node, which: String) -> void:
	var rig: CamRig = m.rig
	var g: Game = m.game
	m.moments.on = false
	var n := int(m.arg("sides", "8"))
	var from := int(m.arg("side", "0"))
	m.ui.close_sheet()
	for what: String in which.split(";", false):
		var name_ := what.get_slice(":", 0)
		var z := float(what.get_slice(":", 1)) if what.contains(":") else 6.0
		var p := Vector3(Terrain.N * 0.5, 0, Terrain.N * 0.5)
		if name_ == "all":
			z = rig.far_end()
		elif name_.contains("|"):
			p = Vector3(float(name_.get_slice("|", 0)), 0, float(name_.get_slice("|", 1)))
		elif name_ == "event":
			for x: Festival.Act in g.fest.acts:
				if x.where() != Vector3.ZERO:
					p = x.where()
					m.moments.eye.go(func() -> Vector3: return p, z)
					break
		elif name_ == "person":
			for u: Agents.Unit in g.agents.folk:
				if u.node.visible and u.work != null and u.anim != "idle":
					m.walk.open(u)
					m.walk.follow()
					break
		else:
			var b := g.find(name_)
			if b == null:
				print("AROUND no ", name_)
				continue
			p = b.center()
		var sheet: Image = null
		for k in n:
			CamRig.spin = wrapf(TAU * ((k + from) % 8 if n <= 8 else k) / maxf(8.0, n), -PI, PI)
			if not name_ in ["event", "person"]:
				rig._has_goal = false
				rig._zoom_goal = -1.0
				rig.target = Vector3(p.x, 0, p.z)
				rig.zoom = z
			RenderingServer.render_loop_enabled = false
			await _wait(m, 0.8 if k > 0 else 1.6)
			RenderingServer.render_loop_enabled = true
			for q in 3:
				await RenderingServer.frame_post_draw
			var img: Image = m.get_viewport().get_texture().get_image()
			var t0 := Time.get_ticks_usec()
			for q in 6:
				await RenderingServer.frame_post_draw
			print("AROUND %s, %d degrees: %.1f ms a picture, %d draw calls, %d thousand triangles" % [name_, roundi(_deg()), (Time.get_ticks_usec() - t0) / 6000.0,
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
			img.convert(Image.FORMAT_RGB8)
			if n > 1:
				img.resize(img.get_width() * int(m.arg("size", "60")) / 100, img.get_height() * int(m.arg("size", "60")) / 100, Image.INTERPOLATE_LANCZOS)
			var cols := mini(n, 4 if img.get_width() < img.get_height() else 2)
			if sheet == null:
				sheet = Image.create_empty(img.get_width() * cols, img.get_height() * ceili(float(n) / cols), false, Image.FORMAT_RGB8)
			@warning_ignore("integer_division")
			sheet.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(k % cols * img.get_width(), k / cols * img.get_height()))
		sheet.save_png(m.arg("shot").replace(".png", "_%s.png" % name_.replace("|", "_")))
		CamRig.spin = 0.0
		if m.walk.mode != "":
			m.walk.close()
		print("AROUND ", name_)

# ---------- --check=around ----------

## --check=around (with --demo=town): the view is turned as a player turns it, and turned back. Everything by real touches, keys and the mouse.
##   fingers   a pinch never turns it; two fingers twisted do, the way they are twisted, round the land between them; past the back as well
##   mouse     the middle button, Shift and the right one, Q and E
##   compass   there only while the view is turned, large enough, in nobody's way on three screens in three languages; one tap: home by the
##             shorter way, about the middle of the picture, exactly to the usual angle, and it goes. The key Home too
##   turned    the land follows a finger, a house is put where the finger says and built, trees under the finger are marked, a tap
##             finds the building, the stick leads where it points, what hides somebody from there is found
##   brought   an event, a plan of roads, sitting back bring the usual angle; whoever turns it at an event stays with the event; sitting
##             back gives back the player's own angle
##   lights    after dark the columns of light on the water lie toward whoever looks; where people go to look stays as it was
##   told      the one line that it can be turned: once, and never to somebody who has turned it

static var _bad := 0

static func _ok(what: String, good: bool, more := "") -> void:
	print("AROUND %s: %s%s" % [what, "yes" if good else "NO", (", " + more) if more != "" else ""])
	if not good:
		_bad += 1
		print("bad: %s %s" % [what, more])

static func _frames(m: Node, n: int) -> void:
	for k in n:
		await m.get_tree().process_frame

static func _drag(m: Node, index: int, to: Vector2, by: Vector2) -> void:
	await ReviewMark._drag(m, index, to, by)

## Two fingers round `at`: from this angle and distance to that, `off` of it a tremble.
static func _two(m: Node, at: Vector2, a0: float, a1: float, d0: float, d1: float, shake := 0.0) -> void:
	var p := func(k: float, side: float) -> Vector2: return at + Vector2.from_angle(lerpf(a0, a1, k) + shake * sin(k * 21.0)) * lerpf(d0, d1, k) * 0.5 * side
	await ReviewGuide._touch(m, 0, p.call(0.0, 1.0), true)
	await ReviewGuide._touch(m, 1, p.call(0.0, -1.0), true)
	for k in 30:
		for i in 2:
			var s := 1.0 if i == 0 else -1.0
			var to: Vector2 = p.call((k + 1) / 30.0, s)
			await _drag(m, i, to, to - (p.call(k / 30.0, s) as Vector2))
	await ReviewGuide._touch(m, 1, p.call(1.0, -1.0), false)
	await ReviewGuide._touch(m, 0, p.call(1.0, 1.0), false)

static func _key(code: Key, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.pressed = down
	Input.parse_input_event(ev)

static func _face(m: Node, deg: float) -> void:
	m.rig.face(deg_to_rad(deg))
	await _frames(m, 3)

static func _deg() -> float:
	return rad_to_deg(CamRig.spin)

static func _at(m: Node, x: float, z: float, zoom: float) -> void:
	await ReviewMark._look(m, Vector3(x, 0, z), zoom)

static func _tap(m: Node, at: Vector2) -> void:
	await Review._tap(m, at)
	await _frames(m, 2)

static func check(m: Node) -> void:
	_bad = 0
	var g: Game = m.game
	var ui: UI = m.ui
	var rig: CamRig = m.rig
	g.peace = true
	g.raid_cd = 99999.0
	g.tiger_cd = 99999.0
	g.kancil_cd = 99999.0
	g.sky.t = 0.2
	g.sky.speed = 0.0
	g.sky.raining = false
	g.sky.next_rain = 99999.0
	Prefs.auto_cam = false
	Prefs.told_turn = false
	Prefs.told_trees = true
	Prefs.told_lay = true
	m.moments.on = false
	ui.tutor.stop()
	ui.close_sheet()
	await _wait(m, 1.0)
	await _fingers(m)
	await _mouse(m)
	await _compass(m)
	await _turned(m)
	await _brought(m)
	await _lights(m)
	await _told(m)
	rig.home(true)
	print("AROUND all well" if _bad == 0 else "AROUND %d things wrong" % _bad)

static func _fingers(m: Node) -> void:
	var rig: CamRig = m.rig
	var mid: Vector2 = m.ui._vp * Vector2(0.45, 0.5)
	await _at(m, 24, 24, 12.0)
	_ok("a new game looks from the usual side", CamRig.spin == 0.0 and not m.ui.compass.visible and rig.dir().is_equal_approx(Vector3(CamRig.DIR.x, rig.dir().y / rig.dir().x, CamRig.DIR.z).normalized()))
	for e: Array in [[120.0, 330.0, "apart"], [330.0, 110.0, "together"]]:
		var z := rig.zoom
		await _two(m, mid, 0.7, 0.7 + 0.12, e[0], e[1], 0.05)
		_ok("a pinch %s does not turn it" % e[2], CamRig.spin == 0.0 and absf(rig.zoom / z - 1.0) > 0.5, "%.2f degrees, zoom %.1f to %.1f" % [_deg(), z, rig.zoom])
	await _at(m, 24, 24, 12.0)
	var was := rig.land_at(mid)
	var arm := rig.screen_of(was + Vector3(2, 0, 0)) - rig.screen_of(was)
	await _two(m, mid, 0.3, 0.3 + PI * 0.5, 260.0, 260.0)
	var now := rig.land_at(mid)
	var arm2 := rig.screen_of(was + Vector3(2, 0, 0)) - rig.screen_of(was)
	_ok("two fingers twisted a quarter turn it", _deg() > 74.0 and _deg() < 90.5, "%.1f degrees" % _deg())
	_ok("the land between them stays there", now.distance_to(was) < 0.12, "%.3f tiles off" % now.distance_to(was))
	_ok("the land turns as the fingers do", arm.angle_to(arm2) > 0.8, "%.0f degrees on the screen" % rad_to_deg(arm.angle_to(arm2)))
	for k in 2:
		await _two(m, mid, 0.3, 0.3 + PI * 0.5, 260.0, 260.0)
	_ok("and on past the back of it", _deg() < -80.0 and _deg() > -138.0, "%.1f degrees" % _deg())
	await _two(m, mid, 0.3, 0.3 - PI * 0.5, 260.0, 260.0)
	_ok("and the other way", _deg() > 100.0 or _deg() < -170.0, "%.1f degrees" % _deg())
	await _face(m, 9.0)
	await _two(m, mid, 0.3, 0.3 - 0.28, 260.0, 260.0)
	await _wait(m, 1.3)
	_ok("let go beside the usual angle it settles there", CamRig.spin == 0.0, "%.2f degrees" % _deg())

static func _mouse(m: Node) -> void:
	var rig: CamRig = m.rig
	var mid: Vector2 = m.ui._vp * Vector2(0.45, 0.5)
	await _face(m, 0.0)
	await ReviewMark._mouse(m, MOUSE_BUTTON_MIDDLE, mid, mid + Vector2(150, 0))
	var a := _deg()
	_ok("the middle button turns it", absf(a) > 20.0, "%.1f degrees" % a)
	await ReviewMark._mouse(m, MOUSE_BUTTON_MIDDLE, mid, mid - Vector2(300, 0))
	_ok("and back over the other side", signf(_deg()) == -signf(a), "%.1f degrees" % _deg())
	await _face(m, 0.0)
	var at := rig.target
	for k in 8:
		var ev: InputEvent
		if k == 0 or k == 7:
			ev = InputEventMouseButton.new()
			ev.button_index = MOUSE_BUTTON_RIGHT
			ev.pressed = k == 0
		else:
			ev = InputEventMouseMotion.new()
			ev.relative = Review._finger(m, Vector2(30, 0)) - Review._finger(m, Vector2.ZERO)
			ev.button_mask = MOUSE_BUTTON_MASK_RIGHT
		ev.shift_pressed = true
		ev.position = Review._finger(m, mid + Vector2(30.0 * k, 0))
		ev.global_position = ev.position
		Input.parse_input_event(ev)
		await _frames(m, 1)
	_ok("Shift and the right button too", absf(_deg()) > 20.0 and rig.target.distance_to(at) < 0.6, "%.1f degrees" % _deg())
	await _face(m, 0.0)
	for e: Array in [[KEY_Q, "Q"], [KEY_E, "E"]]:
		var from := _deg()
		_key(e[0], true)
		await _wait(m, 0.8)
		_key(e[0], false)
		await _wait(m, 0.4)
		var by := _deg() - from
		await _wait(m, 0.3)
		_ok("the key %s turns it, and it stops" % e[1], absf(by) > 40.0 and signf(by) == (1.0 if e[0] == KEY_Q else -1.0) and absf(_deg() - from - by) < 0.01, "%.1f degrees" % by)
		await _face(m, 0.0 if e[0] == KEY_Q else 120.0)
	_key(KEY_HOME, true)
	_key(KEY_HOME, false)
	await _wait(m, 1.4)
	_ok("the key Home turns it back", CamRig.spin == 0.0)

static func _compass(m: Node) -> void:
	var rig: CamRig = m.rig
	var g: Game = m.game
	var ui: UI = m.ui
	var win: Window = m.get_window()
	var was := [win.size, L.lang]
	if g.orders.open.is_empty():
		g.orders.ask()
	for size: Vector2i in [Vector2i(390, 844), Vector2i(844, 390), Vector2i(1280, 720)]:
		win.size = size
		for lang in 3:
			L.lang = lang
			ui.rebuild()
			await _wait(m, 0.5)
			await _at(m, 24, 24, 12.0)
			for how: String in ["map", "sheet", "walk"]:
				if how == "sheet":
					ui.open_build()
				elif how == "walk":
					m.walk.open(_someone(g))
					m.walk.walk()
				await _face(m, 100.0)
				await _wait(m, 0.6)
				var c: Compass = ui.compass
				var here := c.get_global_rect()
				var css := float(mini(size.x, size.y)) / minf(ui._vp.x, ui._vp.y)
				var on: Array = []
				for o: Control in [ui.top, ui.watch_box, ui.quest_box, ui.order_box, ui.me_box, ui.btn_box, ui.bar, ui.place_bar, ui.sheet, ui.kui.chip, ui.fui.box, m.walk.card, m.walk.acts, m.walk.err_box, m.walk.find_box, m.walk.meet.box]:
					if o != null and o.is_visible_in_tree() and o.get_global_rect().intersects(here):
						on.append(o.get_global_rect())
				var may := how == "sheet" and not ui._wide   # (a sheet over the whole of a narrow screen: nothing to turn there)
				var good := may and not c.visible or c.visible and on.is_empty() and here.size.x * css >= 44.0 and Rect2(Vector2.ZERO, ui._vp).encloses(here)
				if not good or lang == 0:
					_ok("the compass on %d x %d, %s, %s" % [size.x, size.y, ["zh", "en", "ms"][lang], how], good, "%s at %s, %.0f points, over %s" % ["there" if c.visible else "not there", here, here.size.x * css, on])
				if how == "walk" and lang == 0 and c.visible:
					await _tap(m, here.get_center())
					await _wait(m, 1.3)
					_ok("one tap while walking turns it back", CamRig.spin == 0.0, "%.1f degrees" % _deg())
				m.walk.close()
				ui.close_sheet()
				await _frames(m, 2)
	win.size = was[0]
	L.lang = was[1]
	ui.rebuild()
	await _wait(m, 0.5)
	for from: float in [170.0, -100.0]:
		await _at(m, 24, 24, 12.0)
		await _face(m, from)
		await _wait(m, 0.4)
		_ok("turned by %.0f degrees it is there" % from, ui.compass.visible and ui.compass.modulate.a > 0.95)
		var mid := rig.vp_size() * 0.5
		var land := rig.land_at(mid)
		await _tap(m, ui.compass.get_global_rect().get_center())
		var last := absf(_deg())
		var steady := last > 1.0
		var most := 0.0
		var secs := 0.0
		while CamRig.spin != 0.0 and secs < 3.0:
			await _frames(m, 1)
			secs += 1.0 / 60.0
			steady = steady and absf(_deg()) <= last + 0.001 and (signf(_deg()) == signf(from) or CamRig.spin == 0.0)
			last = absf(_deg())
			most = maxf(most, rig.land_at(mid).distance_to(land))
		_ok("one tap: home by the shorter way", steady and CamRig.spin == 0.0 and secs < 1.3, "%.2f s" % secs)
		_ok("the land in the middle stays there", most < 0.12, "%.3f tiles" % most)
		await _wait(m, 0.5)
		_ok("and the compass is gone", not ui.compass.visible)

static func _someone(g: Game) -> Agents.Unit:
	for u: Agents.Unit in g.agents.folk:
		if u.age == 1 and u.visit == null and u.node.visible and u.director == null and g.occ.get(Vector2i(u.pos.floor())) == null and u.sl == 0.0:
			return u
	return g.agents.folk[0]

static func _turned(m: Node) -> void:
	var rig: CamRig = m.rig
	var g: Game = m.game
	var ui: UI = m.ui
	var vp: Vector2 = ui._vp
	Tutor.touch = true
	var win: Window = m.get_window()
	var size := win.size
	win.size = Vector2i(1280, 720)
	await _wait(m, 0.5)
	vp = ui._vp
	ui.set_speed(0)
	for r: String in g.res:
		g.res[r] = 400.0
	var made := 0
	for deg: float in [100.0, -45.0, 180.0]:
		await _at(m, 24, 26, 13.0)
		await _face(m, deg)
		# a finger drags the land
		var a := vp * Vector2(0.6, 0.6)
		var b := vp * Vector2(0.4, 0.45)
		var land := rig.ground_at(a)
		await ReviewMark._slide(m, a, b)
		_ok("%.0f: the land follows the finger" % deg, rig.ground_at(b).distance_to(land) < 0.15, "%.3f tiles" % rig.ground_at(b).distance_to(land))
		# a tap finds the building
		var ist := g.find("istana")
		await _at(m, ist.center().x, ist.center().z, 11.0)
		ui.close_sheet()
		await _tap(m, rig.screen_of(ist.center() + Vector3(0, 0.6, 0)))
		_ok("%.0f: a tap opens the palace" % deg, ui.sel == ist and ui.sheet_kind == "info")
		ui.close_sheet()
		# a house where the finger says
		for r: String in g.res:
			g.res[r] = 400.0
		await _at(m, 24, 26, 13.0)
		var house := ""
		for id: String in D.B:
			if D.size(id) == Vector2i(2, 2) and D.B[id]["cat"] != "decor" and not D.B[id].get("sight", false) and g.can_build(id) == "":
				house = id
				break
		ui.start_place(house)
		await ReviewMark._rest(m)
		var put := false
		for j in range(6, 40):
			for i in range(6, 40):
				var p := rig.screen_of(Vector3(i + 1.0, 0, j + 1.0))
				if put or not Rect2(vp * Vector2(0.15, 0.3), vp * Vector2(0.6, 0.3)).has_point(p) or g.can_place(house, i, j) != "" or absi(i - ui.placing["i"]) + absi(j - ui.placing["j"]) < 3:
					continue
				put = true
				await _tap(m, p)
				_ok("%.0f: the house goes where the finger says" % deg, absi(ui.placing["i"] - i) <= 1 and absi(ui.placing["j"] - j) <= 1, "%d, %d for %d, %d" % [ui.placing["i"], ui.placing["j"], i, j])
				await ReviewMark._rest(m)
				var to := Vector2i(ui.placing["i"], ui.placing["j"])
				await ReviewMark._press(m, ui.place_ok)
				made += 1 if g.occ.has(to) and (g.occ[to] as Game.Bld).id == house else 0
		ui.cancel_place()
		# trees under the finger
		g.marked.clear()
		g._show_marks()
		var tool := ""
		for id: String in D.B:
			if D.tool(id):
				tool = id
		var best := Vector2i(24, 24)
		var most := 0
		for j in range(5, Terrain.N - 5, 2):
			for i in range(5, Terrain.N - 5, 2):
				var k := 0
				for dj in range(-3, 4):
					for di in range(-3, 4):
						if g.terrain.has_trunk(i + di, j + dj) and g.can_mark(Vector2i(i + di, j + dj)):
							k += 1
				if k > most:
					most = k
					best = Vector2i(i, j)
		await _at(m, best.x + 0.5, best.y + 0.5, 7.0)
		ui.start_place(tool)
		await ReviewMark._rest(m)
		await _at(m, best.x + 0.5, best.y + 0.5, 7.0)
		var c: Vector2 = ui.lay.land().get_center()
		var want := ReviewMark._passed(ui, c - Vector2(70, 20), c + Vector2(70, 20))
		await ReviewMark._slide(m, c - Vector2(70, 20), c + Vector2(70, 20), 20)
		var same := want.size() <= g.marked.size() and want.size() > 0 and g.marked.size() <= want.size() + 3   # (between two looks of _passed there may be one more)
		for t: Vector2i in want:
			same = same and g.marked.has(t)
		_ok("%.0f: the trees under the finger are marked" % deg, same, "%d of %d" % [g.marked.size(), want.size()])
		ui.cancel_place()
		g.marked.clear()
		g._show_marks()
	_ok("houses built from every side", made == 3, "%d of 3" % made)
	win.size = size
	await _wait(m, 0.5)
	vp = ui._vp
	# the stick
	ui.set_speed(1)
	var u := _someone(g)
	m.walk.open(u)
	m.walk.walk()
	await _wait(m, 1.0)
	for deg: float in [100.0, 180.0]:
		await _face(m, deg)
		for way: Vector2 in [Vector2(1, 0), Vector2(0, -1), Vector2(-1, 0), Vector2(0, 1)]:
			var from := u.pos
			m.walk.auto = way
			await _wait(m, 0.7)
			m.walk.auto = Vector2.INF
			var d := Vector3(u.pos.x - from.x, 0, u.pos.y - from.y)
			var bs := rig.cam.global_transform.basis
			var s := Vector2(d.dot(bs.x), -d.dot(bs.y))
			if d.length() > 0.3:   # (a wall in the way is another matter)
				_ok("%.0f: the stick %s leads there" % [deg, way], s.normalized().dot(way) > 0.8, "%s" % s.normalized())
	await _face(m, 60.0)
	var mid := vp * Vector2(0.72, 0.4)
	await _two(m, mid, 0.3, 0.3 + PI * 0.5, 200.0, 200.0)
	_ok("two fingers turn it while walking", _deg() > 125.0, "%.1f degrees" % _deg())
	m.walk.close()
	# what hides somebody is found from there
	var see: SeeThrough = m.walk.through
	if see != null:
		var tried := 0
		var right := 0
		var free := 0
		for b in g.blds:
			if not SeeThrough.solid_thing(b) or b.mesh.mesh.get_aabb().end.y < 1.3 or tried >= 12:
				continue
			var map := see.map_of(b)
			for k in 200:
				if map.ready:
					break
				await _frames(m, 1)
			var behind := b.center() - Vector3(b.w() + 0.6, 0, b.d() + 0.6) * 0.5
			var before := b.center() + Vector3(b.w() + 0.6, 0, b.d() + 0.6) * 0.5
			await _face(m, 0.0)
			var one := see.covered(behind)
			if not one or see.covered(before):
				continue
			tried += 1
			await _face(m, 180.0)
			free += 0 if see.covered(behind) else 1
			right += 1 if see.covered(before) else 0
		_ok("from the other side the house hides who stands on the other side", tried > 3 and right >= tried * 0.6 and free >= tried * 0.5, "%d of %d, and %d of them no longer hide who is before them" % [right, tried, free])
	await _face(m, 0.0)

static func _brought(m: Node) -> void:
	var rig: CamRig = m.rig
	var g: Game = m.game
	var ui: UI = m.ui
	var eye: EventCam = m.moments.eye
	m.moments.on = true
	await _at(m, 24, 24, 12.0)
	await _face(m, 140.0)
	var ist := g.find("istana").center()
	eye.go(func() -> Vector3: return ist, Moments.EVENT_ZOOM)
	await _wait(m, 3.0)
	_ok("an event brings the usual angle", eye.on and CamRig.spin == 0.0 and rig.target.distance_to(ist) < 4.0, "%.1f degrees, %.1f tiles from it" % [_deg(), rig.target.distance_to(ist)])
	_key(KEY_Q, true)
	await _wait(m, 0.7)
	_key(KEY_Q, false)
	await _wait(m, 1.5)
	var at := rig.screen_of(ist)
	_ok("turned by hand there, the view stays with it", eye.on and _deg() > 30.0 and Rect2(Vector2.ZERO, ui._vp).grow(-40.0).has_point(at), "%.1f degrees, it is at %s" % [_deg(), at])
	eye.let_go()
	await _face(m, -120.0)
	await _at(m, 20, 28, 12.0)
	ui.set_hidden(true)
	m.moments.start_tour()
	await _wait(m, 2.0)
	_ok("sitting back looks from the usual side", m.moments.touring and CamRig.spin == 0.0, "%.1f degrees" % _deg())
	_ok("no compass there", not ui.compass.visible)
	m.moments.give_back()
	await _wait(m, 0.5)
	_ok("and gives the player's own view back", absf(_deg() + 120.0) < 0.1 and Vector2(rig.target.x, rig.target.z).distance_to(Vector2(20, 28)) < 0.5 and ui.compass.visible, "%.1f degrees at %s" % [_deg(), rig.target])
	m.moments.on = false
	var one := g.save_text()
	rig.face(0.0)
	_ok("the angle is not in the save", one.length() > 1000 and g.save_text() == one)
	await _face(m, 0.0)

static func _lights(m: Node) -> void:
	var g: Game = m.game
	g.sky.t = 0.92
	await _wait(m, 0.5)
	g.glim.paint()
	var spots: Array = g.glim.spots.duplicate(true)
	var mat: ShaderMaterial = g.terrain.water_mat
	await _face(m, 100.0)
	await _wait(m, 4.0)
	var way: Vector2 = mat.get_shader_parameter("glim_dir")
	_ok("the lights on the water lie toward the turned view", way.distance_to(CamRig.toward()) < 0.01 and absf(g.glim._lies - CamRig.spin) < 0.001, "%s, the view %s" % [way, CamRig.toward()])
	_ok("on the sea beyond the edge too", (g.terrain.outland._mat.get_shader_parameter("glim_dir") as Vector2).distance_to(way) < 0.001)
	_ok("the places to look at them from are the same", g.glim.spots == spots)
	m.rig.home()
	await _wait(m, 2.0)
	_ok("and back as they were", (mat.get_shader_parameter("glim_dir") as Vector2).distance_to(Glimmer.toward()) < 0.001 and g.glim._lies == 0.0, "%s, %.2f, the view %.2f, night %.2f" % [mat.get_shader_parameter("glim_dir"), g.glim._lies, CamRig.spin, g.sky.night])
	g.sky.t = 0.2

static func _told(m: Node) -> void:
	var ui: UI = m.ui
	var said := func() -> bool:
		for note in [ui.notes.cur] + ui.notes.waiting:
			if note != null and (note.text in Compass.TIP["touch"] or note.text in Compass.TIP["mouse"]):
				return true
		return false
	_ok("whoever has turned it is not told", Prefs.told_turn)
	m.moments.on = true
	for known: bool in [true, false]:
		Prefs.told_turn = known
		ui.compass._looks = 0
		for k in Compass.LOOKS + 1:
			m.rig._zoom_by(1.04 if k % 2 else 0.96)
		await _wait(m, 1.0)
		_ok("the line %s" % ("is not said" if known else "is said, once"), said.call() != known and Prefs.told_turn)
	m.moments.on = false
