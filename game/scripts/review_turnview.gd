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

## --thumb=<building id or x|z>[:<zoom>] with --shot: the compass on a phone, by real touches: at rest, held and slid, let go (shot_rest.png
## ...); --dense=2.75: as if the screen had so many pixels to a point; --walk: beside a villager, --steps=N: more pictures of the slide.
static func thumb(m: Node, what: String) -> void:
	var rig: CamRig = m.rig
	CamRig.dense = float(m.arg("dense", "0"))
	Compass.touch = true
	m.moments.on = false
	m.ui.tutor.stop()
	m.ui.close_sheet()
	var name_ := what.get_slice(":", 0)
	var b: Game.Bld = m.game.find(name_) if not name_.contains("|") else null
	var p: Vector3 = b.center() if b != null else Vector3(float(name_.get_slice("|", 0)), 0, float(name_.get_slice("|", 1)))
	rig.focus(p, float(what.get_slice(":", 1)) if what.contains(":") else 11.0)
	if m.arg("walk") != "":
		m.walk.open(_someone(m.game))
		m.walk.walk()
	RenderingServer.render_loop_enabled = false
	await _wait(m, 3.0)
	var shoot := func(which: String) -> void:
		RenderingServer.render_loop_enabled = true
		for q in 3:
			await RenderingServer.frame_post_draw
		m.get_viewport().get_texture().get_image().save_png(m.arg("shot").replace(".png", "_%s.png" % which))
		RenderingServer.render_loop_enabled = false
	await shoot.call("rest")
	var at: Vector2 = m.ui.compass.get_global_rect().get_center()
	await ReviewGuide._touch(m, 0, at, true)
	var n := int(m.arg("steps", "1"))
	for k in n:
		var to := at + Vector2(-95.0, 20.0) * rig.point() / n
		for q in 10:
			await _drag(m, 0, at.lerp(to, (q + 1) / 10.0), (to - at) / 10.0)
		at = to
		await _wait(m, 0.8)
		await shoot.call("held" if n == 1 else "held%d" % k)
	await ReviewGuide._touch(m, 0, at, false)
	await _wait(m, 0.8)
	await shoot.call("turned")
	RenderingServer.render_loop_enabled = true
	print("THUMB %.0f degrees" % _deg())

# ---------- --check=around ----------

## --check=around (with --demo=town): the view is turned as a player turns it, and turned back. Everything by real touches, keys and the mouse.
##   fingers   a pinch never turns it, straight or askew, and zooms as far as the fingers go; two fingers twisted do turn it, the way they are
##             twisted, round the land between them; past the back as well; and the size stays. Once the one, never the other until they
##             are lifted. The same while walking
##   mouse     the middle button, Shift and the right one, Q and E
##   compass   for fingers always there, quieter at the usual angle, for a mouse only while the view is turned; large enough, in nobody's
##             way on three screens in three languages, in both states; one tap: home by the shorter way, about the middle of the picture,
##             exactly to the usual angle; at the usual angle a quarter turn. The key Home too
##   thumb     slid on the compass it turns the view: left, right, up, down, slantwise and right round, off the dial and on, as far on an
##             upright screen as on a wide one; no tremble does; nothing beneath is touched; no other finger makes it jump. Beside
##             the stick, at an event and with the mouse too. Not there where it would be in the way
##   turned    the land follows a finger, a house is put where the finger says and built, trees under the finger are marked, a tap
##             finds the building, the stick leads where it points, what hides somebody from there is found
##   brought   an event, a plan of roads, sitting back bring the usual angle; whoever turns it at an event stays with the event; sitting
##             back gives back the player's own angle
##   lights    after dark the columns of light on the water lie toward whoever looks; where people go to look stays as it was
##   told      the one line that it can be turned: once, and never to somebody who has turned it
##   hills     at all twelve places, from eight sides, near and far: whoever looks at a place in the land sees it over the hills
##             before it, nothing of the land beyond the edge covers the middle of the picture, no hill is cut open by the camera and
##             no emptiness shows below the land; the view never jumps as it turns; the usual view is exactly what it was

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

## Two fingers, each along a way of its own: a and b are where they are at so much of it (0..1). What the view did: [the most it was
## turned (degrees), the most and the least the zoom was of what it began at].
static func _pair(m: Node, a: Callable, b: Callable, lift := true, down := true, steps := 30) -> Array:
	var rig: CamRig = m.rig
	var z := rig.zoom
	var from := CamRig.spin
	var out := [0.0, 1.0, 1.0]
	if down:
		await ReviewGuide._touch(m, 0, a.call(0.0), true)
		await ReviewGuide._touch(m, 1, b.call(0.0), true)
	for k in steps:
		for i in 2:
			var way: Callable = [a, b][i]
			await _drag(m, i, way.call((k + 1.0) / steps), (way.call((k + 1.0) / steps) as Vector2) - (way.call(float(k) / steps) as Vector2))
			out[0] = maxf(out[0], absf(rad_to_deg(angle_difference(from, CamRig.spin))))
			out[1] = maxf(out[1], rig.zoom / z)
			out[2] = minf(out[2], rig.zoom / z)
	if lift:
		await ReviewGuide._touch(m, 1, b.call(1.0), false)
		await ReviewGuide._touch(m, 0, a.call(1.0), false)
	return out

## A finger already on the screen goes from here to there, some four points at a time. [How far the view turned meanwhile (degrees), the
## most it turned at once].
static func _go(m: Node, index: int, from: Vector2, to: Vector2, step := 4.0) -> Array:
	var n := maxi(1, ceili(from.distance_to(to) / m.rig.point() / step))
	var out := [0.0, 0.0]
	for k in n:
		var was := CamRig.spin
		await _drag(m, index, from.lerp(to, (k + 1.0) / n), (to - from) / n)
		var by := rad_to_deg(angle_difference(was, CamRig.spin))
		out[0] += by
		out[1] = maxf(out[1], absf(by))
	return out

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
	Compass.touch = false
	var win: Window = m.get_window()
	var size := win.size
	win.size = Vector2i(844, 390)   # (fingers are measured in points: a phone's screen, not the small one a check begins with)
	await _wait(m, 1.0)
	var parts := {"fingers": _fingers, "mouse": _mouse, "compass": _compass, "turned": _turned, "brought": _brought, "lights": _lights, "told": _told, "two": _one_thing, "thumb": _thumb}
	for k: String in parts:
		if m.arg("part") in ["", k]:   # (--part=thumb: that one alone, while one works on it)
			await (parts[k] as Callable).call(m)
	win.size = size
	await _wait(m, 0.5)
	if m.arg("part") != "":
		print("AROUND only a part, %d things wrong" % _bad)
		return
	await _hills(m)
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

## Two fingers do one thing until they are lifted.
static func _one_thing(m: Node) -> void:
	var rig: CamRig = m.rig
	var win: Window = m.get_window()
	var size := win.size
	for walking: bool in [false, true]:
		win.size = Vector2i(390, 844) if walking else Vector2i(844, 390)   # (a phone held sideways, and upright)
		await _wait(m, 0.5)
		var where := "walking" if walking else "on the map"
		if walking:
			m.walk.open(_someone(m.game))
			m.walk.walk()
			await _wait(m, 4.0)   # (the view has come down to them)
		var p := rig.point()
		var at: Vector2 = m.ui._vp * (Vector2(0.64, 0.42) if walking else Vector2(0.4, 0.5))   # (away from the stick, from what stands at the edges, and from the compass)
		var far := 6.0 if walking else 12.0
		# pinches: a thumb that stays, a finger that goes off askew; or both askew, as round a corner
		for e: Array in [[60.0, 150.0, "apart"], [150.0, 60.0, "together"], [45.0, 110.0, "apart, from close by"]]:
			for deg: float in [0.0, 18.0, -18.0, 35.0, -35.0, 54.0, -54.0]:
				far = 12.0 if not walking else 3.3 if e[1] < e[0] else 7.0   # (so that there is room for all of it)
				await _at(m, 24, 24, far)
				await _face(m, 0.0)
				if walking:
					rig.zoom = far
				var a0 := 0.9
				var thumb_at: Vector2 = at - Vector2.from_angle(a0) * e[0] * p * 0.5
				var n := absf(log(e[1] / e[0]))
				var one := func(k: float) -> Vector2: return thumb_at + Vector2.from_angle(k * 40.0) * 1.2 * p * minf(k * 8.0, 1.0)   # (it trembles a little)
				var two := func(k: float) -> Vector2: return thumb_at + Vector2.from_angle(a0 + tan(deg_to_rad(deg)) * n * k) * e[0] * exp(log(e[1] / e[0]) * k) * p
				var z := rig.zoom
				var got := await _pair(m, one, two)
				var want := (one.call(0.0) as Vector2).distance_to(two.call(0.0)) / (one.call(1.0) as Vector2).distance_to(two.call(1.0))
				var good: bool = got[0] == 0.0 and absf(rig.zoom / z / want - 1.0) < 0.01
				if not good or deg == 35.0:
					_ok("%s: fingers going %s, %.0f degrees askew, only zoom, and as far as they go" % [where, e[2], deg], good, "%.1f degrees, zoom %.3f for %.3f" % [got[0], rig.zoom / z, want])
		far = 6.0 if walking else 12.0
		# twists: the distance sways as fingers do
		for to: float in [1.2, -1.2]:
			for sway: float in [0.0, 0.05, -0.05]:
				await _at(m, 24, 24, far)
				await _face(m, 0.0)
				if walking:
					rig.zoom = far
				var z := rig.zoom
				var d := func(k: float) -> float: return 60.0 * p * (1.0 + sway * sin(k * 9.0))
				var got := await _pair(m, func(k: float) -> Vector2: return at + Vector2.from_angle(0.4 + to * k) * d.call(k), func(k: float) -> Vector2: return at - Vector2.from_angle(0.4 + to * k) * d.call(k))
				await _wait(m, 1.5)
				_ok("%s: twisted by %.0f degrees, swaying %.2f, it turns and the size stays" % [where, rad_to_deg(to), sway], absf(_deg()) > 52.0 and signf(_deg()) == signf(to) and absf(rig.zoom / z - 1.0) < 0.0015 and got[1] < 1.05 and got[2] > 0.95, "%.1f degrees, zoom %.4f, meanwhile %.3f to %.3f" % [_deg(), rig.zoom / z, got[2], got[1]])
		# sooner than it was: 0.16 until now
		await _at(m, 24, 24, far)
		await _face(m, 0.0)
		await _pair(m, func(k: float) -> Vector2: return at + Vector2.from_angle(0.155 * k) * 60.0 * p, func(k: float) -> Vector2: return at - Vector2.from_angle(0.155 * k) * 60.0 * p, false)
		_ok("%s: nine degrees of a twist already turn it" % where, _deg() > 0.5, "%.1f degrees" % _deg())
		# and then apart, without being lifted: still only turned
		var z0 := rig.zoom
		var then := await _pair(m, func(k: float) -> Vector2: return at + Vector2.from_angle(0.155 + 0.6 * k) * (60.0 + 60.0 * k) * p, func(k: float) -> Vector2: return at - Vector2.from_angle(0.155 + 0.6 * k) * (60.0 + 60.0 * k) * p, true, false)
		await _wait(m, 1.3)
		_ok("%s: fingers that twist do not zoom any more" % where, _deg() > 30.0 and absf(rig.zoom / z0 - 1.0) < 0.0015 and then[1] < 1.002 and then[2] > 0.998, "%.1f degrees, zoom %.4f" % [_deg(), rig.zoom / z0])
		# a pinch, and then a twist without being lifted
		await _at(m, 24, 24, far)
		await _face(m, 0.0)
		await _pair(m, func(k: float) -> Vector2: return at + Vector2(40.0 + 25.0 * k, 0) * p, func(k: float) -> Vector2: return at - Vector2(40.0 + 25.0 * k, 0) * p, false)
		z0 = rig.zoom
		then = await _pair(m, func(k: float) -> Vector2: return at + Vector2.from_angle(1.5 * k) * (65.0 - 15.0 * k) * p, func(k: float) -> Vector2: return at - Vector2.from_angle(1.5 * k) * (65.0 - 15.0 * k) * p, true, false)
		_ok("%s: fingers that pinch do not turn it any more, and go on zooming" % where, then[0] == 0.0 and absf(rig.zoom / z0 - 1.3) < 0.02, "%.1f degrees, zoom %.3f" % [then[0], rig.zoom / z0])
		if walking:
			m.walk.close()
	await _face(m, 0.0)
	win.size = size
	await _wait(m, 0.5)
	await _at(m, 24, 24, 12.0)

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
				for e: Array in [[0.0, true], [100.0, true], [100.0, false]]:   # (the last: for a mouse)
					var deg: float = e[0]
					Compass.touch = e[1]
					await _face(m, deg)
					await _wait(m, 0.6)
					var c: Compass = ui.compass
					var here := c.get_global_rect()
					var css := float(mini(size.x, size.y)) / minf(ui._vp.x, ui._vp.y)
					var on: Array = []
					for o: Control in [ui.top, ui.pill2, ui.watch_box, ui.quest_box, ui.order_box, ui.me_box, ui.btn_box, ui.bar, ui.place_bar, ui.sheet, ui.kui.chip, ui.fui.box, m.walk.card, m.walk.acts, m.walk.err_box, m.walk.find_box, m.walk.meet.box, ui.notes.pill]:
						if o != null and is_instance_valid(o) and o.is_visible_in_tree() and o.get_global_rect().intersects(here):
							on.append(o.get_global_rect())
					var fits := c.visible and on.is_empty() and here.size.x * css >= 44.0 and Rect2(Vector2.ZERO, ui._vp).encloses(here)
					var good := fits
					if how == "sheet" and deg == 0.0:   # (beside a sheet the view is not what one is at)
						good = not c.visible
					elif how == "sheet" and not ui._wide:   # (a sheet over the whole of a narrow screen: nothing to turn there)
						good = fits or not c.visible
					elif deg == 0.0:
						good = fits and c.modulate.a < 0.85
					else:
						good = fits and c.modulate.a > 0.95
					if not good or lang == 0:
						_ok("the compass on %d x %d, %s, %s, %s" % [size.x, size.y, ["zh", "en", "ms"][lang], how, "at the usual angle" if deg == 0.0 else "turned" if e[1] else "turned, for a mouse"], good, "%s at %s, %.0f points, %.2f of it, over %s" % ["there" if c.visible else "not there", here, here.size.x * css, c.modulate.a, on])
				Compass.touch = true
				if how == "walk" and lang == 0 and ui.compass.visible:
					await _tap(m, ui.compass.get_global_rect().get_center())
					await _wait(m, 1.3)
					_ok("one tap while walking turns it back", CamRig.spin == 0.0, "%.1f degrees" % _deg())
				m.walk.close()
				ui.close_sheet()
				await _frames(m, 2)
	win.size = was[0]
	L.lang = was[1]
	ui.rebuild()
	while m.walk.view._t > 0.0:   # (the view has gone up again from the last of them who was walked)
		await _frames(m, 1)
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
		_ok("and the compass is quiet again, and there for the thumb", ui.compass.visible and ui.compass.modulate.a < 0.85 and ui.compass._big < 0.85, "%.2f of it" % ui.compass.modulate.a)
		Compass.touch = false
		await _wait(m, 0.5)
		_ok("for a mouse it is gone", not ui.compass.visible)
		Compass.touch = true

static func _thumb(m: Node) -> void:
	var rig: CamRig = m.rig
	var g: Game = m.game
	var ui: UI = m.ui
	var win: Window = m.get_window()
	var size := win.size
	var taps := [0, 0]
	var on_tap := func(_p: Vector2) -> void: taps[0] += 1
	var on_drag := func() -> void: taps[1] += 1
	rig.tapped.connect(on_tap)
	rig.dragged.connect(on_drag)
	Compass.touch = true
	Prefs.told_thumb = false
	var per := 180.0 / Compass.HALF   # degrees for a point
	for screen: Vector2i in [Vector2i(390, 844), Vector2i(844, 390)]:
		var name_ := "%d x %d" % [screen.x, screen.y]
		win.size = screen
		await _wait(m, 0.6)
		await _at(m, 24, 24, 12.0)
		await _face(m, 0.0)
		await _wait(m, 0.6)
		var c: Compass = ui.compass
		var p := rig.point()
		var at := c.get_global_rect().get_center()
		_ok("%s: the thumb reaches it" % name_, c.visible and (ui._vp.x - at.x) / p < 60.0 and (ui._vp.y - at.y) / p < 260.0 and at.y > ui._vp.y * 0.5, "%.0f points from the right, %.0f from below" % [(ui._vp.x - at.x) / p, (ui._vp.y - at.y) / p])
		taps[0] = 0
		taps[1] = 0
		var mid := rig.vp_size() * 0.5
		# each way
		for e: Array in [[Vector2(-1, 0), 110.0, 1.0, "left"], [Vector2(1, 0), 34.0, -1.0, "right"], [Vector2(0, -1), 110.0, -1.0, "up"], [Vector2(0, 1), 110.0, 1.0, "down"]]:
			await _face(m, 0.0)
			await _wait(m, 0.2)
			var land := rig.land_at(mid)
			var to: Vector2 = at + (e[0] as Vector2) * e[1] * p
			await ReviewGuide._touch(m, 0, at, true)
			var got := await _go(m, 0, at, to)
			var big := c._big
			var held := _deg()
			await ReviewGuide._touch(m, 0, to, false)
			await _wait(m, 1.3)
			var want: float = (e[1] - Compass.SLIP) * per * e[2]
			_ok("%s: slid %s by %.0f points" % [name_, e[3], e[1]], absf(got[0] - want) < 1.0 and got[1] < 4.0 * per * 1.3 and absf(_deg() - held) < 0.01, "%.1f degrees for %.1f, never more than %.1f at once" % [got[0], want, got[1]])
			_ok("%s: the land in the middle stays" % name_, rig.land_at(mid).distance_to(land) < 0.15, "%.3f tiles" % rig.land_at(mid).distance_to(land))
			if e[3] == "left":
				_ok("%s: it grows under the thumb" % name_, big > 1.15, "%.2f" % big)
		# slantwise it does not stand still
		for way: Vector2 in [Vector2(-1, 1), Vector2(-1, -1), Vector2(-1, 0.8), Vector2(-0.8, -1)]:
			await _face(m, 0.0)
			await ReviewGuide._touch(m, 0, at, true)
			var got := await _go(m, 0, at, at + way.normalized() * 110.0 * p)
			await ReviewGuide._touch(m, 0, at + way.normalized() * 110.0 * p, false)
			_ok("%s: slid slantwise %s" % [name_, way], absf(got[0]) > 60.0 * per and absf(got[0]) < 112.0 * per, "%.1f degrees" % got[0])
		# right round, off the dial, over the land and its buttons, and back on
		await _face(m, 0.0)
		await ReviewGuide._touch(m, 0, at, true)
		var far := at + Vector2(-250, 0) * p
		var low := far + Vector2(0, 110) * p
		var sum: float = (await _go(m, 0, at, far))[0] + (await _go(m, 0, far, low))[0]
		_ok("%s: right round in one slide" % name_, sum > 355.0 and sum < 385.0, "%.1f degrees" % sum)
		sum += (await _go(m, 0, low, far))[0] + (await _go(m, 0, far, at))[0]
		_ok("%s: and back to the dial, the land is as it was" % name_, absf(sum) < 12.0, "%.1f degrees" % sum)
		await ReviewGuide._touch(m, 0, at, false)
		await _wait(m, 1.3)
		_ok("%s: let go on the dial is no tap" % name_, absf(_deg()) < 12.0, "%.1f degrees" % _deg())
		# let go beside the usual angle
		for e: Array in [[4.0, true], [12.0, false]]:
			await _face(m, 0.0)
			var to: Vector2 = at + Vector2(0, (Compass.SLIP + e[0] / per) * p)
			await ReviewGuide._touch(m, 0, at, true)
			await _go(m, 0, at, to)
			var there := _deg()
			await ReviewGuide._touch(m, 0, to, false)
			await _wait(m, 1.3)
			_ok("%s: let go %.0f degrees beside the usual angle it %s" % [name_, e[0], "settles there" if e[1] else "stays"], absf(there - e[0]) < 1.0 and (CamRig.spin == 0.0 if e[1] else absf(_deg() - there) < 0.01), "%.1f, then %.1f degrees" % [there, _deg()])
		# a tremble, and a tap
		await _face(m, 0.0)
		await _wait(m, 0.5)
		for deg: float in [0.0, 60.0]:
			await _face(m, deg)
			await ReviewGuide._touch(m, 0, at, true)
			var most := 0.0
			for k in 12:
				await _drag(m, 0, at + Vector2.from_angle(k * 2.1) * 6.0 * p, Vector2.ZERO)
				most = maxf(most, absf(_deg() - deg))
			await ReviewGuide._touch(m, 0, at + Vector2(4, 4) * p, false)
			_ok("%s: a thumb that trembles does not turn it" % name_, most < 0.001, "%.2f degrees" % most)
			await _wait(m, 1.3)
			_ok("%s: and it was a tap" % name_, absf(_deg() - (90.0 if deg == 0.0 else 0.0)) < 0.001, "%.1f degrees" % _deg())
		var land0 := rig.land_at(mid)
		await _tap(m, at)
		var secs := 0.0
		var last := _deg()
		var steady := true
		while _deg() < 89.999 and secs < 3.0:
			await _frames(m, 1)
			secs += 1.0 / 60.0
			steady = steady and _deg() >= last and _deg() - last < 5.0
			last = _deg()
		_ok("%s: one tap at the usual angle: a calm quarter turn" % name_, steady and secs > 0.45 and secs < 1.05 and absf(_deg() - 90.0) < 0.001 and rig.land_at(mid).distance_to(land0) < 0.15, "%.2f s, %.1f degrees" % [secs, _deg()])
		await _tap(m, at)
		await _wait(m, 0.3)
		var half := _deg()
		await _wait(m, 1.0)
		_ok("%s: and the next one brings it back" % name_, half > 0.0 and half < 90.0 and CamRig.spin == 0.0, "%.1f degrees, then %.1f" % [half, _deg()])
		await _tap(m, at)
		await _wait(m, 0.25)
		await _tap(m, at)
		await _wait(m, 1.3)
		_ok("%s: a tap in the middle of the quarter turn brings it back too" % name_, CamRig.spin == 0.0, "%.1f degrees" % _deg())
		await ReviewGuide._touch(m, 0, at, true)
		await _wait(m, 1.0)
		await ReviewGuide._touch(m, 0, at, false)
		await _wait(m, 1.0)
		_ok("%s: a thumb that only rested there turns nothing" % name_, CamRig.spin == 0.0, "%.1f degrees" % _deg())
		# other fingers meanwhile
		await _face(m, 50.0)
		var z := rig.zoom
		var look := rig.target
		await ReviewGuide._touch(m, 0, at, true)
		var here := at + Vector2(-40, 0) * p
		await _go(m, 0, at, here)
		var a := _deg()
		var other := ui._vp * Vector2(0.3, 0.5)
		await ReviewGuide._touch(m, 1, other, true)
		await _go(m, 1, other, other + Vector2(50, 40) * p)
		await ReviewGuide._touch(m, 2, at, true)   # (on the compass itself)
		await ReviewGuide._touch(m, 2, at, false)
		var b := _deg()
		await ReviewGuide._touch(m, 1, other + Vector2(50, 40) * p, false)
		_ok("%s: a second finger does not make it jump" % name_, absf(b - a) < 0.001 and absf(_deg() - a) < 0.001 and rig.zoom == z and c.held == 0, "%.2f and %.2f degrees" % [b - a, _deg() - a])
		var more := await _go(m, 0, here, here + Vector2(-34, 0) * p)
		_ok("%s: and the thumb goes on turning it" % name_, absf(more[0] - 34.0 * per) < 1.0, "%.1f degrees" % more[0])
		here += Vector2(-34, 0) * p
		a = _deg()
		for k in 21:
			var w := Vector2.from_angle(k * 0.05) * 45.0 * p
			if k == 0:
				await ReviewGuide._touch(m, 1, other + w, true)
				await ReviewGuide._touch(m, 2, other - w, true)
			else:
				await _drag(m, 1, other + w, Vector2.ZERO)
				await _drag(m, 2, other - w, Vector2.ZERO)
		_ok("%s: two others that twist do not turn it as well" % name_, absf(_deg() - a) < 0.001, "%.2f degrees" % (_deg() - a))
		await ReviewGuide._touch(m, 1, other, false)
		await ReviewGuide._touch(m, 2, other, false)
		await ReviewGuide._touch(m, 0, here, false)
		_ok("%s: nothing beneath was tapped, dragged or opened" % name_, taps == [0, 0] and not ui.covered() and ui.sel == null and ui.placing.is_empty() and m.walk.mode == "" and rig.target.distance_to(look) < 3.0, "%s, %s" % [taps, ui.sheet_kind])
		# a hand that drags the land goes over it as if it were not there; the thumb joins it
		await _face(m, 0.0)
		await _wait(m, 0.5)
		var from := at + Vector2(-90, -40) * p
		var land := rig.ground_at(from)
		await ReviewGuide._touch(m, 0, from, true)
		await _go(m, 0, from, at)
		await _go(m, 0, at, at + Vector2(-60, 50) * p)
		_ok("%s: the land follows a finger that comes over it" % name_, rig.ground_at(at + Vector2(-60, 50) * p).distance_to(land) < 0.3 and CamRig.spin == 0.0, "%.2f tiles" % rig.ground_at(at + Vector2(-60, 50) * p).distance_to(land))
		await ReviewGuide._touch(m, 1, at, true)
		var with_ := await _go(m, 1, at, at + Vector2(0, -50) * p)
		await ReviewGuide._touch(m, 1, at + Vector2(0, -50) * p, false)
		await ReviewGuide._touch(m, 0, at + Vector2(-60, 50) * p, false)
		_ok("%s: the thumb turns it although a finger lies on the land" % name_, with_[0] < -35.0, "%.1f degrees" % with_[0])
		# beside the stick
		await _face(m, 0.0)
		var u := _someone(g)
		m.walk.open(u)
		m.walk.walk()
		await _wait(m, 1.5)
		at = c.get_global_rect().get_center()
		var stick: Vector2 = m.walk.stick_home()
		await ReviewGuide._touch(m, 0, stick, true)
		await _drag(m, 0, stick + Vector2(0, -50), Vector2(0, -50))
		await ReviewGuide._touch(m, 1, at, true)
		var turn := await _go(m, 1, at, at + Vector2(0, 80) * p)
		_ok("%s: the one thumb walks, the other turns" % name_, c.visible and absf(turn[0] - (80.0 - Compass.SLIP) * per) < 1.0 and m.walk._joy == 0 and m.walk._joy_v.length() > 0.5, "%.1f degrees, the stick %s" % [turn[0], m.walk._joy_v])
		await ReviewGuide._touch(m, 1, at + Vector2(0, 80) * p, false)
		await ReviewGuide._touch(m, 0, stick + Vector2(0, -50), false)
		m.walk.close()
		await _face(m, 0.0)
		await _wait(m, 0.5)
	rig.tapped.disconnect(on_tap)
	rig.dragged.disconnect(on_drag)
	var c: Compass = ui.compass
	var at := c.get_global_rect().get_center()
	var p := rig.point()
	_ok("whoever has turned it with the thumb need not be told of it", Prefs.told_thumb)
	# at an event the view stays with it
	m.moments.on = true
	var ist := g.find("istana").center()
	m.moments.eye.go(func() -> Vector3: return ist, Moments.EVENT_ZOOM)
	await _wait(m, 3.0)
	at = c.get_global_rect().get_center()
	await ReviewGuide._touch(m, 0, at, true)
	await _go(m, 0, at, at + Vector2(-80, 0) * p)
	await ReviewGuide._touch(m, 0, at + Vector2(-80, 0) * p, false)
	await _wait(m, 1.0)
	_ok("turned with the thumb at an event, the view stays with it", m.moments.eye.on and _deg() > 60.0, "%.1f degrees" % _deg())
	m.moments.eye.let_go()
	m.moments.on = false
	# not where it would be in the way
	for e: Array in [["with the interface hidden", func() -> void: ui.set_hidden(true), func() -> void: ui.set_hidden(false), true],
			["while trees are marked", func() -> void: ui.start_place("tebang"), func() -> void: ui.cancel_place(), true],
			["on a photograph", func() -> void: m.walk.shy = true, func() -> void: m.walk.shy = false, false],
			["at a page", func() -> void: ui.open_settings(), func() -> void: ui.close_sheet(); ui.close_pop(), null]]:
		await _face(m, 0.0)
		await _wait(m, 0.5)
		var before := c.visible
		(e[1] as Callable).call()
		await _wait(m, 0.8)
		var quiet := c.visible
		await _face(m, 80.0)
		await _wait(m, 0.5)
		_ok("%s it is not there at the usual angle%s" % [e[0], "" if e[3] == null else ", and turned it is" if e[3] else ", nor turned"], before and not quiet and (e[3] == null or c.visible == e[3]), "%s %s %s" % [before, quiet, c.visible])
		(e[2] as Callable).call()
	# the mouse
	await _face(m, 40.0)
	Compass.touch = false
	await _wait(m, 0.6)
	at = c.get_global_rect().get_center()
	await ReviewMark._mouse(m, MOUSE_BUTTON_LEFT, at, at + Vector2(-90, 0) * p)
	await _wait(m, 0.5)
	_ok("the mouse slides on it as well", absf(_deg() - 40.0 - (90.0 - Compass.SLIP) * per) < 2.0, "%.1f degrees" % _deg())
	at = c.get_global_rect().get_center()
	await ReviewMark._mouse(m, MOUSE_BUTTON_LEFT, at, at)
	await _wait(m, 1.6)
	_ok("one click turns it back, and it goes", CamRig.spin == 0.0 and not c.visible, "%.1f degrees" % _deg())
	Compass.touch = true
	win.size = size
	await _wait(m, 0.5)

static func _someone(g: Game) -> Agents.Unit:
	for u: Agents.Unit in g.agents.folk:
		if u.age == 1 and u.visit == null and u.node.visible and u.director == null and g.occ.get(Vector2i(u.pos.floor())) == null and u.sl == 0.0:
			return u
	return g.agents.folk[0]

## The middle of a piece of open ground nearest to the middle of the land: `r` tiles to every side without a trunk, a
## building or water. Where somebody happens to stand there may be something in the way, and they walk along it.
static func _open_ground(g: Game, r: int) -> Vector2:
	var mid := Vector2(Terrain.N, Terrain.N) * 0.5
	var best := Vector2.INF
	for j in range(r + 1, Terrain.N - r - 1):
		for i in range(r + 1, Terrain.N - r - 1):
			var p := Vector2(i + 0.5, j + 0.5)
			if best != Vector2.INF and p.distance_to(mid) >= best.distance_to(mid):
				continue
			var open := true
			for dj in range(-r, r + 1):
				for di in range(-r, r + 1):
					var t := Vector2i(i + di, j + dj)
					if g.occ.has(t) or g.terrain.has_trunk(t.x, t.y) or not g.terrain.buildable(t.x, t.y):
						open = false
						break
				if not open:
					break
			if open:
				best = p
	return best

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
		_ok("%.0f: the trees under the finger are marked" % deg, same, "%d of %d" % [g.marked.size(), want.size()] + ("" if same else ": %s for %s" % [g.marked.keys(), want.keys()]))
		ui.cancel_place()
		g.marked.clear()
		g._show_marks()
	_ok("houses built from every side", made == 3, "%d of 3" % made)
	# the stick
	ui.set_speed(1)
	var u := _someone(g)
	m.walk.open(u)
	m.walk.walk()
	await _wait(m, 1.0)
	var open := _open_ground(g, 2)
	_ok("there is open ground to walk on", open != Vector2.INF, "%s" % open)
	for deg: float in [100.0, 180.0]:
		await _face(m, deg)
		for way: Vector2 in [Vector2(1, 0), Vector2(0, -1), Vector2(-1, 0), Vector2(0, 1)]:
			u.pos = open
			await _wait(m, 0.1)
			var from := u.pos
			m.walk.auto = way
			await _wait(m, 0.7)
			m.walk.auto = Vector2.INF
			var d := Vector3(u.pos.x - from.x, 0, u.pos.y - from.y)
			var bs := rig.cam.global_transform.basis
			var s := Vector2(d.dot(bs.x), -d.dot(bs.y))
			_ok("%.0f: the stick %s makes them walk" % [deg, way], d.length() > 0.3, "%.2f" % d.length())
			if d.length() > 0.3:
				_ok("%.0f: the stick %s leads there" % [deg, way], s.normalized().dot(way) > 0.8, "%s" % s.normalized())
	await _face(m, 60.0)
	var mid := vp * Vector2(0.72, 0.4)
	await _two(m, mid, 0.3, 0.3 + PI * 0.5, 200.0, 200.0)
	_ok("two fingers turn it while walking", _deg() > 125.0, "%.1f degrees" % _deg())
	m.walk.close()
	win.size = size
	await _wait(m, 0.5)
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
	_ok("on the sea beyond the edge too", g.terrain._water.mesh.get_aabb().end.x > Terrain.N + 20.0 and g.terrain._water.mesh.surface_get_material(0) == mat)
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
	# [fingers, has been told of the other ways, and of the thumb, is told now]
	for e: Array in [[true, true, true, false], [false, true, false, false], [false, false, false, true], [true, true, false, true]]:
		ui.notes.make()
		ui.notes.cur = null
		ui.notes.waiting.clear()
		Compass.touch = e[0]
		Prefs.told_turn = e[1]
		Prefs.told_thumb = e[2]
		ui.compass._looks = 0
		for k in Compass.LOOKS + 1:
			m.rig._zoom_by(1.04 if k % 2 else 0.96)
		await _wait(m, 1.0)
		_ok("the line %s" % ("is not said" if not e[3] else "is said, once"), said.call() == e[3] and Prefs.told_turn and (Prefs.told_thumb or not e[0]), "%s" % [e])
	Prefs.told_thumb = false
	Prefs.told_turn = false
	m.rig.turn_by(0.3)
	_ok("two fingers do not know of the thumb yet", Prefs.told_turn and not Prefs.told_thumb)
	m.rig.home(true)
	Compass.touch = true
	m.moments.on = false

# ---------- over the hills ----------

class Ground:   # the land and what lies beyond its edge, as they are drawn: asked once for all of it, for thousands of lines of sight
	const AT := 30.0
	const FINE := 2
	const W := int(Terrain.N + 2 * AT) * FINE + 1
	var h := PackedFloat32Array()
	var top := 0.0
	var trees := {}   # tile -> how high a tree stands there (a good half of it: its tip hides nothing)

	func wood(x: float, z: float) -> float:
		return trees.get(Vector2i(floori(x), floori(z)), 0.0)

	func _init(t: Terrain) -> void:
		var list := t.outland.stand.duplicate()
		for mm: MultiMesh in t._woods:
			if t._names[mm] in Outland.TALL:
				list.append([mm.mesh, t._plants._batches[mm].transforms])
		for e: Array in list:
			var tall: float = (e[0] as Mesh).get_aabb().end.y * 0.6
			for xf: Transform3D in e[1]:
				var c := Vector2i(floori(xf.origin.x), floori(xf.origin.z))
				trees[c] = maxf(trees.get(c, 0.0), minf(tall * xf.basis.y.length(), 3.0))
		h.resize(W * W)
		for pass_ in 2:
			for j in W:
				for i in W:
					var x := float(i) / FINE - AT
					var z := float(j) / FINE - AT
					var o := Outland.outside(x, z)
					var between := o > 1.0 and (i % FINE or j % FINE)   # (out there every tile will do, and what lies between them)
					if between and pass_ == 1:
						var a := j * W + i
						h[a] = (h[a - j % FINE * W - i % FINE] + h[a + j % FINE * W + i % FINE]) * 0.5
					elif not between and pass_ == 0:
						var y := t.outland.high(x, z) if o > 0.0 else t._look_h(x, z)
						if z > 0.0 and o == 0.0 or not t.backs.is_empty():   # (the rocks are models that stand on it)
							y = maxf(y, t.rock_h(x, absf(z)))
						h[j * W + i] = maxf(y, Terrain.WATER_Y if not Gorge.on else -99.0)
						top = maxf(top, h[j * W + i])

	func high(x: float, z: float) -> float:
		var u := clampf((x + AT) * FINE, 0.0, W - 1.001)
		var w := clampf((z + AT) * FINE, 0.0, W - 1.001)
		var i := int(u)
		var j := int(w)
		var c := j * W + i
		return lerpf(lerpf(h[c], h[c + 1], u - i), lerpf(h[c + W], h[c + W + 1], u - i), w - j)

	## Down a line of sight that begins at o: the first land it meets (INF: none; the y is 1000 more where it begins under the ground: cut open).
	func meet(o: Vector3, d: Vector3) -> Vector3:
		if o.y < high(o.x, o.z):
			return o + Vector3(0, 1000, 0)
		var s := maxf(0.0, (o.y - top) / -d.y)
		var was := s
		while s < 220.0:
			var p := o + d * s
			if p.y < high(p.x, p.z):
				for k in 5:
					var mid := (was + s) * 0.5
					p = o + d * mid
					if p.y < high(p.x, p.z):
						s = mid
					else:
						was = mid
				return o + d * s
			was = s
			s += 0.3
		return Vector3.INF

## One look at a place as the camera really stands: what it is that is wrong with the picture ("" nothing).
static func _seen(rig: CamRig, land: Ground, p: Vector2, mist: bool) -> String:
	var vp := rig.vp_size()
	var d := rig.dir()
	var it := Vector3(p.x, land.high(p.x, p.y) + 0.2, p.y)
	if rig.screen_of(it).distance_to(vp * 0.5) > vp.y * 0.16:
		return "in the middle"
	var s := 0.3
	while s < 90.0 - rig.cam.near:
		var q := it + d * s
		var h := land.high(q.x, q.z)
		if h > q.y:
			return "seen"
		if h > it.y + 2.0 and Vector2(q.x - p.x, q.z - p.y).length() > 4.0 and h + land.wood(q.x, q.z) > q.y:
			return "clear of the trees on a hill"
		s += 0.2
	var from := func(at: Vector2) -> Vector3: return land.meet((rig.ray_at(vp * at)[0] as Vector3) - d * rig.cam.near, -d)
	for at: Vector2 in [Vector2(0.45, 0.5), Vector2(0.55, 0.5), Vector2(0.5, 0.45), Vector2(0.5, 0.55)]:   # round about it (the first tile beyond the edge is still the land running out)
		var hit: Vector3 = from.call(at)
		if hit.y < 900.0 and Outland.outside(hit.x, hit.z) > 1.0 and (hit - it).dot(d) > 0.05 * rig.cam.size * Vector2(d.x, d.z).length() / d.y + 4.0:
			return "free of the land beyond the edge"
	for at: Vector2 in [Vector2(0.02, 0.98), Vector2(0.25, 0.98), Vector2(0.5, 0.98), Vector2(0.75, 0.98), Vector2(0.98, 0.98), Vector2(0.02, 0.75), Vector2(0.5, 0.75), Vector2(0.98, 0.75)]:
		var hit: Vector3 = from.call(at)
		if hit.y > 900.0:
			return "whole: a hill is cut open"
		if not mist and (hit == Vector3.INF or Outland.outside(hit.x, hit.z) > EMPTY):
			return "without emptiness below the land"
	for at: Vector2 in [Vector2(0.02, 0.02), Vector2(0.5, 0.02), Vector2(0.98, 0.02)]:
		var hit: Vector3 = from.call(at)
		if hit != Vector3.INF and hit.y < 900.0 and Outland.outside(hit.x, hit.z) < EMPTY and (rig.cam.position - hit).dot(d) > rig.cam.far:
			return "whole: the land behind is cut off"
	return ""

const EMPTY := 24.0   # so far beyond the edge the last of the land is lost in the haze

static func _stand_at(m: Node, p: Vector2, zoom: float, a: float) -> void:
	var rig: CamRig = m.rig
	rig.target = Vector3(p.x, 0, p.y)
	rig.zoom = zoom
	rig.face(a)
	rig._process(0.016)
	m.sky._fit_shadows()

static func _hills(m: Node) -> void:
	var rig: CamRig = m.rig
	var was := [rig.hills, rig.land, Terrain.site_id, Terrain.wild_on, rig.target, rig.zoom, m.get_window().size]
	Terrain.wild_on = false
	rig._has_goal = false
	rig._zoom_goal = -1.0
	rig._wheel = -1.0
	var only: String = m.arg("only")
	for n in Terrain.SITES.size():
		if only != "" and not str(n) in only.split(","):
			continue
		Terrain.use_site(n)
		var name_ := str(Terrain.site()["id"])
		var t := Terrain.new()
		m.add_child(t)
		if not t.whole:
			await t.built
		t.outland.finish()
		m.get_window().size = Vector2i(1280, 720) if n % 2 == 0 else Vector2i(390, 844)   # (wide and upright in turn)
		await _frames(m, 2)
		rig.enabled = false
		rig.land = func(x: float, z: float) -> float: return t._look_h(x, z)
		rig.hills = Skyline.new(t)
		var land := Ground.new(t)
		var wrong := {}
		var looks := 0
		var bad := 0
		var steepest := 0.0
		var k := 0
		for j in range(2, Terrain.N - 1, 4):
			for i in range(2, Terrain.N - 1, 4):
				if not t.tile(i, j) in [Terrain.GRASS, Terrain.SAND, Terrain.JUNGLE, Terrain.CLEARED, Terrain.ORE, Terrain.ROCK]:
					continue
				var p := Vector2(i, j)
				if [Vector2.ZERO, Vector2(0.5, 0), Vector2(-0.5, 0), Vector2(0, 0.5), Vector2(0, -0.5)].any(func(q: Vector2) -> bool: return t.rock_h(p.x + q.x, p.y + q.y) > t._look_h(p.x, p.y) + 0.3):
					continue   # (a wall of rock, or right against it: nobody gets there)
				k += 1
				for a in range(1, 8):
					var zoom: float = [2.4, 4.0, 7.0, 11.0, 20.0][(k + a) % 5]
					_stand_at(m, p, zoom, wrapf(a * PI * 0.25, -PI, PI))
					looks += 1
					steepest = maxf(steepest, rad_to_deg(asin(rig.dir().y)))
					var what := _seen(rig, land, p, m.sky._back_mat.get_shader_parameter("veil") == 1.0)
					if what != "":
						bad += 1
						if not wrong.has(what):
							wrong[what] = [0, "%d, %d from %d degrees at zoom %.1f" % [i, j, a * 45, zoom]]
						wrong[what][0] += 1
		_ok("%s, %d looks from all sides: the place is seen" % [name_, looks], bad == 0 and looks > 200, "%d not %s; down to %.0f degrees" % [bad, wrong, steepest])
		# turned once round with the key, where the hills are near: softly, and the place stays in the middle and in sight
		var p0 := Vector2(18, 16)
		_stand_at(m, p0, 6.0, 0.0)
		var mid := rig.vp_size() * 0.5
		var d0 := rig.dir()
		var it := rig.land_at(mid)
		var jump := 0.0
		var slip := 0.0
		var hid := 0
		for f in 240:
			rig.turn_by(TAU / 240.0)
			rig._process(1.0 / 60.0)
			m.sky._fit_shadows()
			jump = maxf(jump, rad_to_deg(d0.angle_to(rig.dir())))
			d0 = rig.dir()
			slip = maxf(slip, rig.screen_of(it).distance_to(mid) / rig.vp_size().y * rig.cam.size)
			var hit := land.meet((rig.ray_at(mid)[0] as Vector3) - rig.dir() * rig.cam.near, -rig.dir())
			hid += 1 if hit.distance_to(it) > 1.5 else 0
		_ok("%s: turned once round, softly" % name_, jump < 3.0 and slip < 0.3 and hid < 8, "at most %.2f degrees in a picture, the place at most %.2f tiles from the middle, hidden in %d pictures of 240" % [jump, slip, hid])
		rig.face(0.0)
		rig._process(0.016)
		m.sky._fit_shadows()
		var c := rig.closeness()
		var half := minf(snappedf(rig.cam.size * 0.66, 2.0) + 12.0, Terrain.N * 1.2 + 12.0)
		_ok("%s: the usual view is what it always was" % name_, rig.dir() == Vector3(CamRig.DIR.x, lerpf(CamRig.DIR.y, CamRig.LOW_Y, c), CamRig.DIR.z).normalized() and rig.cam.near == 90.0 - half
			and rig.cam.position == rig.target + Vector3(0, 0.28 * c, 0) + rig.dir() * 90.0)
		rig.hills = was[0]
		rig.land = was[1]
		t.free()
	Terrain.use_site(was[2])
	Terrain.wild_on = was[3]
	rig.target = was[4]
	rig.zoom = was[5]
	rig.enabled = true
	m.get_window().size = was[6]
	await _wait(m, 0.5)
