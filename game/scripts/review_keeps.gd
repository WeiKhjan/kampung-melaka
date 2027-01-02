class_name ReviewKeeps
extends RefCounted
## --check=keeps: what the player reaches for stays where it is, and what they are told can be read.
##   the deeds of a walk, the tabs of the book and of the build menu, the cross and the answers of a talk do not move under the finger;
##   a talk gives the look back; a raid that is told of can be gone and seen from a walk, and then back again; ...
## Each part puts up its own scene. Best with --demo=town. --part=row,tabs,...: only these. --part=pics --pics=<folder>: pictures of
## them all, in three sizes, with a screen and the real renderer.

static var _bad := 0

static func _ok(what: String, good: bool, more := "") -> void:
	print("KEEPS %s: %s%s" % [what, "yes" if good else "NO", (", " + more) if more != "" else ""])
	if not good:
		_bad += 1
		print("bad: %s %s" % [what, more])

static func _wait(m: Node, secs: float) -> void:
	await ReviewWet._wait(m, secs)

static func _frames(m: Node, n: int) -> void:
	for k in n:
		await m.get_tree().process_frame

static func check(m: Node) -> void:
	_bad = 0
	var g: Game = m.game
	g.peace = true
	g.raid_cd = 99999.0
	g.tiger_cd = 99999.0
	g.kancil_cd = 99999.0
	m.moments.on = false
	m.ui.tutor.stop()
	m.ui.close_sheet()
	ReviewWet.hold(g, 0.27, 0.0, 0.0)
	Prefs.eyes = false
	Prefs.told_eyes = true
	Prefs.tutor_me = -1
	var keep := [L.lang, m.get_window().size]
	var only: String = m.arg("part")
	for e: Array in [["row", _row], ["tabs", _tabs], ["talk", _talk], ["look", _look], ["raid", _raid], ["pics", _pics]]:
		if only == "" and e[0] != "pics" or e[0] in only.split(","):
			await (e[1] as Callable).call(m)
			if m.walk.mode != "":
				m.walk.close()
			m.ui.close_sheet()
			Prefs.eyes = false
			if L.lang != keep[0] or m.get_window().size != keep[1]:
				await _screen(m, keep[1], keep[0])
	print("KEEPS all well" if _bad == 0 else "KEEPS %d wrong" % _bad)

static func _screen(m: Node, size: Vector2i, lang: int) -> void:
	m.get_window().size = size
	L.lang = lang
	await _frames(m, 2)
	m.ui.rebuild()
	await _frames(m, 4)

# ---------- hands ----------

static func _finger(m: Node, at: Vector2, down: bool, index := 0) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = index
	ev.position = m.get_viewport().get_screen_transform() * at
	ev.pressed = down
	Input.parse_input_event(ev)

static func _tap(m: Node, at: Vector2) -> void:
	for down: bool in [true, false]:
		_finger(m, at, down)
		await _frames(m, 2)

# ---------- the deeds of a walk ----------

static func _walker(m: Node) -> Agents.Unit:
	for u: Agents.Unit in m.game.agents.folk:
		if u.age == 1 and u.node.visible and m.walk.can_walk(u):
			return u
	return null

## Somebody else, free to be spoken to.
static func _other(m: Node, not_: Array) -> Agents.Unit:
	for u: Agents.Unit in m.game.agents.folk:
		if not u in not_ and u.age == 1 and u.node.visible and u.director == null and u.ride == null:
			return u
	return null

## So many pictures in which these stand where they are put: [[who, where], ...]
static func _stay(m: Node, l: Array, n: int, each := Callable()) -> void:
	for k in n:
		for e: Array in l:
			var u: Agents.Unit = e[0]
			u.pos = e[1]
			u.gr = 0.0
			u.lying = false
			u.vel = 0.0
			u.node.visible = true
		await m.get_tree().process_frame
		if each.is_valid():
			each.call()

static func _buttons(at: Control) -> Dictionary:
	var out := {}
	for b: Button in at.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and not b.is_queued_for_deletion():
			out[b.text] = b.get_global_rect()
	return out

static func _far(m: Node) -> Vector2:
	return Vector2(3.5, 3.5)

static func _row(m: Node) -> void:
	var w: Walk = m.walk
	var g: Game = m.game
	var u := _walker(m)
	w.open(u)
	w.walk()
	w._cross = false
	var a := _other(m, [u])
	var b := _other(m, [u, a])
	# the places: open ground before the palace, a building's door, a seat, the water
	var open := ReviewTurnview._open_ground(g, 4)
	var spots: Array = [["open ground", open]]
	var door: Game.Bld = null
	for x in g.blds:
		if Deeds.any(x.id) and not D.is_decor(x.id) and x.woe == "" and not g.works.is_site(x):
			door = x
			break
	spots.append(["a door", g.door(door)])
	for x in g.blds:
		for s: Array in g.agents._spots(x):
			if s[4] != "" and not D.B[x.id].has("pour") and spots.size() < 3:
				spots.append(["a seat", g.agents._world(x, s[0], s[1]) + Vector2(0.3, 0.0)])
	var seen := {"was": {}}
	var moved: Array = []
	var steps := [0, 0]
	var look := func() -> void:
		var now := _buttons(w.acts)
		var was: Dictionary = seen["was"]
		steps[1] += now.size()
		for t: String in now:
			if was.has(t) and (was[t] as Rect2).position.distance_to((now[t] as Rect2).position) > 0.5:
				moved.append("%s %s -> %s" % [t, (was[t] as Rect2).position, (now[t] as Rect2).position])
		seen["was"] = now
	var shade := Pentas.new()   # (an event's picture is up: then there is no looking out of one's own eyes)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	await _stay(m, [[u, open], [a, _far(m)], [b, _far(m)]], 60)
	for k in 40:
		var at: Array = spots[rng.randi() % spots.size()]
		var l: Array = [[u, at[1]], [a, at[1] + Vector2(0.5, 0.3) if rng.randf() < 0.6 else _far(m)], [b, at[1] + Vector2(-0.5, 0.4) if rng.randf() < 0.4 else _far(m)]]
		m.rig.front_row = shade if rng.randf() < 0.3 else null
		await _stay(m, l, 25 + rng.randi() % 60, look)
		steps[0] += 1
	m.rig.front_row = null
	_ok("no deed moves while it is offered", moved.is_empty() and steps[1] > 3000, "%d moves in %d scenes (%d buttons seen): %s" % [moved.size(), steps[0], steps[1], "; ".join(moved.slice(0, 5))])
	# the press that was on its way: whom one meant to talk to goes off, and the eyes are offered again
	var wrong := PackedStringArray()
	var tried := 0
	for k in 6:
		Prefs.eyes = false
		w.meet.shut()
		m.rig.front_row = shade
		await _stay(m, [[u, open], [a, open + Vector2(0.5, 0.3)], [b, _far(m)]], 100)
		var r: Dictionary = _buttons(w.acts)
		if not r.has(L.t("act_greet")):
			wrong.append("nobody to talk to: " + str(r.keys()))
			continue
		tried += 1
		var at: Vector2 = (r[L.t("act_greet")] as Rect2).get_center()
		m.rig.front_row = null
		await _stay(m, [[u, open], [a, _far(m)], [b, _far(m)]], 1 + k * 2)
		_finger(m, at, true)
		await _stay(m, [[u, open], [a, _far(m)], [b, _far(m)]], 2)
		_finger(m, at, false)
		await _stay(m, [[u, open], [a, _far(m)], [b, _far(m)]], 3)
		if Prefs.eyes or w.meet.on() or w.act != "":
			wrong.append("%d pictures after it had gone the press opened %s" % [1 + k * 2, "the eyes" if Prefs.eyes else ("a panel" if w.meet.on() else w.act)])
	shade.free()
	Prefs.eyes = false
	w.meet.shut()
	_ok("a press meant for Talk sets off nothing else", wrong.is_empty() and tried == 6, "; ".join(wrong))
	# and an ordinary press does what it says, with one finger and with the other one
	for index in 2:
		w.meet.shut()
		await _stay(m, [[u, open], [a, open + Vector2(0.5, 0.3)], [b, _far(m)]], 60)
		var at: Vector2 = (_buttons(w.acts).get(L.t("act_greet"), Rect2()) as Rect2).get_center()
		for down: bool in [true, false]:
			_finger(m, at, down, index)
			await _stay(m, [[u, open], [a, open + Vector2(0.5, 0.3)], [b, _far(m)]], 2)
		_ok("Talk is pressed, finger %d" % index, w.meet.kind == "talk" and w.meet.m == a)
	w.meet.shut()
	# the card of whoever is walked keeps its button, whatever they are doing and however much can be done
	var leave := {}
	for k in 12:
		var at: Array = spots[k % spots.size()]
		await _stay(m, [[u, at[1]], [a, at[1] + Vector2(0.5, 0.3) if k % 2 == 0 else _far(m)], [b, _far(m)]], 40)
		leave[(_buttons(w.card).get(L.t("walk_leave"), Rect2()) as Rect2).position.round()] = true
	_ok("the button that lets go of them stays where it is", leave.size() == 1, str(leave.keys()))

# ---------- the tabs of the book and of the build menu ----------

static func _cross(m: Node) -> Rect2:   # of the sheet that is open
	var head: Control = m.ui.head_box.get_parent()
	return (head.get_child(head.get_child_count() - 1) as Control).get_global_rect()

static func _tabs(m: Node) -> void:
	var ui: UI = m.ui
	var moved := {}
	var small := PackedStringArray()
	var n := 0
	for size: Vector2i in [Vector2i(1280, 720), Vector2i(844, 390), Vector2i(390, 844), Vector2i(1024, 768)]:
		for lang in 3:
			await _screen(m, size, lang)
			for what: String in ["book", "build"]:
				var first := {}
				var kinds: Array = BookUI.TABS.map(func(t: Array) -> String: return t[0]) if what == "book" else D.CATS
				for which: String in kinds:
					if what == "book":
						ui.book.open(which)
					else:
						ui.build_cat = which
						ui.open_build()
					await _frames(m, 4)
					var now := {"the cross": _cross(m)}
					var row: Array = (ui.sheet_body.get_child(0) as Control).get_children() if what == "book" else ui.sheet.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.has_meta("cat"))
					for k in row.size():
						now["tab %d" % k] = (row[k] as Control).get_global_rect()
						if what == "book" and ui.text_w((row[k] as Button).text, (row[k] as Button).get_theme_font_size("font_size")) > (row[k] as Button).size.x - 10.0:
							small.append("%s %s" % [size, (row[k] as Button).text])
					for k: String in now:
						n += 1
						if first.has(k) and ((first[k] as Rect2).position - (now[k] as Rect2).position).abs().x + ((first[k] as Rect2).position - (now[k] as Rect2).position).abs().y > 0.6:
							var key := "%s %dx%d" % [what, size.x, size.y]
							if not moved.has(key):
								moved[key] = "%s on %s: %s -> %s" % [k, which, (first[k] as Rect2).position.round(), (now[k] as Rect2).position.round()]
					if first.is_empty():
						first = now
			ui.close_sheet()
	_ok("the tabs and the cross stay where they are on every page", moved.is_empty() and n > 300, "%d looked at; %s" % [n, str(moved)])
	_ok("the names on the book's tabs can be read whole", small.is_empty(), "; ".join(small))

# ---------- a talk ----------

static func _talk(m: Node) -> void:
	var w: Walk = m.walk
	var g: Game = m.game
	var moved := PackedStringArray()
	var n := 0
	var most := 0.0
	for size: Vector2i in [Vector2i(1280, 720), Vector2i(390, 844)]:
		for lang in 3:
			await _screen(m, size, lang)
			var u := _walker(m)
			w.open(u)
			w.walk()
			var open := ReviewTurnview._open_ground(g, 4)
			var others: Array = []
			for k in 3:
				others.append(_other(m, [u] + others))
			for o: Agents.Unit in others:
				u.pos = open
				o.pos = open + Vector2(0.5, 0.3)
				w.meet.open_talk(o)
				await _frames(m, 6)
				var first := _buttons(w.meet.box)
				for t: String in Parley.TONES + Parley.TONES + ["work", "self", "help", "back", "tale"]:
					if t in Parley.TONES: w.meet._tone(t)
					elif t == "work": w.meet._work()
					elif t == "self": w.meet._self()
					elif t == "help": w.meet._help()
					elif t == "back": w.meet._to("")
					elif o.age == 2: w.meet._tale()
					await _frames(m, 6)
					n += 1
					var now := _buttons(w.meet.box)
					for b: String in now:
						if first.has(b) and (first[b] as Rect2).position.distance_to((now[b] as Rect2).position) > 0.6:
							moved.append("%s %dx%d lang %d '%s' %s -> %s" % [t, size.x, size.y, lang, b, (first[b] as Rect2).position.round(), (now[b] as Rect2).position.round()])
							break
					most = maxf(most, w.meet.box.size.y)
				w.meet.shut()
			w.close()
	_ok("the cross and the answers of a talk stay where they are", moved.is_empty() and n > 150, "%d answers, %d moved something; the panel is %.0f high; %s" % [n, moved.size(), most, "; ".join(moved.slice(0, 6))])

# ---------- after a talk one looks where one looked before ----------

static func _look(m: Node) -> void:
	var w: Walk = m.walk
	var g: Game = m.game
	var u := _walker(m)
	var o := _other(m, [u])
	var open := ReviewTurnview._open_ground(g, 4)
	Prefs.eyes = true
	w.open(u)
	w.walk()
	var l: Array = [[u, open], [o, _far(m)]]
	await _stay(m, l, 180)
	_ok("one looks out of one's own eyes", Eyes.on)
	for way: float in [0.0, 1.3, 2.8, -2.0]:   # they stand before one, to the side, behind
		for by_hand: bool in [false, true]:
			w.eyes.turn(angle_difference(CamRig.spin, way), 0.0)
			await _stay(m, l, 60)
			var was := Vector2(CamRig.spin, w.eyes.pitch)
			w.meet.open_talk(o)
			l[1][1] = open + Vector2(0.5, 0.3)
			await _stay(m, l, 90)
			var there := CamRig.spin
			if by_hand:
				w.eyes.turn(-0.5, 0.0)
				await _stay(m, l, 40)
				was.x = CamRig.spin
			w.meet.shut()
			await _stay(m, l, 150)
			var off := absf(angle_difference(CamRig.spin, was.x))
			_ok("%s the look %s" % ["turned by hand in the talk," if by_hand else "after it", "stays there" if by_hand else "goes back to where it was"],
				Eyes.on and off < 0.05 and (by_hand or absf(w.eyes.pitch - was.y) < 0.05), "%.2f, at them %.2f, after it %.2f" % [was.x, there, CamRig.spin])
	# whoever walks off goes where they look
	w.eyes.turn(angle_difference(CamRig.spin, 2.8), 0.0)
	await _stay(m, l, 60)
	w.meet.open_talk(o)
	await _stay(m, l, 90)
	var at := CamRig.spin
	w.auto = Vector2(0, -1)
	w.meet.shut()
	await _frames(m, 90)
	w.auto = Vector2.INF
	_ok("whoever walks off at once is not turned round", absf(angle_difference(CamRig.spin, at)) < 0.25, "%.2f -> %.2f" % [at, CamRig.spin])

# ---------- a raid while one walks ----------

static func _click(m: Node, at: Vector2) -> void:
	for down: bool in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = m.get_viewport().get_screen_transform() * at
		ev.global_position = ev.position
		ev.pressed = down
		Input.parse_input_event(ev)
		await _frames(m, 2)

static func _raid(m: Node) -> void:
	var w: Walk = m.walk
	var g: Game = m.game
	var ui: UI = m.ui
	var flat := func(p: Vector3) -> Vector2: return Vector2(p.x, p.z)
	for eyes: bool in [false, true]:
		var what := "with the usual view" if not eyes else "out of one's own eyes"
		ui.notes.clear()
		Prefs.eyes = eyes
		var u := _walker(m)
		w.open(u)
		w.walk()
		var home: Vector2 = Vector2(g.find("istana").center().x, g.find("istana").center().z + 3.0)
		u.pos = home
		await _frames(m, 150)
		g.agents.spawn_raid(6, "lanun")
		g.spot.emit(L.t("raid_warn"), 1, g.agents.foe_at)
		await _frames(m, 40)
		var pill: Control = ui.notes.pill
		_ok("%s: the raid is told of" % what, pill != null and ui.notes.cur.text == L.t("raid_warn"))
		if pill == null:
			continue
		await _click(m, pill.get_global_rect().get_center())
		await _frames(m, 150)
		var d: float = flat.call(m.rig.target).distance_to(flat.call(g.agents.foe_at()))
		_ok("%s: pressed, the view goes to it" % what, not Eyes.on and d < 4.0 and u.pos.distance_to(home) < 1.0, "%.1f tiles from it" % d)
		_ok("%s: and the line stays" % what, ui.notes.cur != null and ui.notes.cur.text == L.t("raid_warn"))
		var seen := 0
		var n := 0
		var stood := 0
		while g.agents.has_foe() and n < 7200:
			await _frames(m, 1)
			n += 1
			if g.agents.has_foe():
				seen += int(flat.call(m.rig.target).distance_to(flat.call(g.agents.foe_at())) < 5.0)
				stood += int(ui.notes.cur != null and ui.notes.cur.text == L.t("raid_warn") or ui.notes.waiting.any(func(x: Notes.Note) -> bool: return x.text == L.t("raid_warn")))
		_ok("%s: it stays with it until it is over" % what, not g.agents.has_foe() and seen > n * 0.9 and stood > n * 0.95, "%d of %d pictures at it, told in %d" % [seen, n, stood])
		await _frames(m, 90)
		_ok("%s: and a moment longer" % what, flat.call(m.rig.target).distance_to(u.pos) > 4.0)
		await _frames(m, 420)
		d = flat.call(m.rig.target).distance_to(u.pos)
		_ok("%s: then it is back with them" % what, w.mode == "walk" and w.who == u and Eyes.on == eyes and d < 1.5, "%.1f tiles off" % d)
		_ok("%s: the line has gone" % what, ui.notes.cur == null or ui.notes.cur.text != L.t("raid_warn"))
		# something else that is told of: for a while, or until one steers
		for steer: bool in [false, true]:
			CamRig.spin = 0.0
			ui.go_see(Vector3(20, 0, 30) if home.distance_to(Vector2(20, 30)) > 8.0 else Vector3(36, 0, 20))
			var to := Vector2(20, 30) if home.distance_to(Vector2(20, 30)) > 8.0 else Vector2(36, 20)
			await _frames(m, 240)
			var there: bool = flat.call(m.rig.target).distance_to(to) < 2.5
			if steer:
				w.auto = Vector2(1, 0)
				await _frames(m, 20)
				w.auto = Vector2.INF
				await _frames(m, 220)
			else:
				await _frames(m, 800)
			_ok("%s: another place, and back %s" % [what, "as soon as one steers" if steer else "after a while"], there and flat.call(m.rig.target).distance_to(u.pos) < 1.5 and w.mode == "walk" and Eyes.on == eyes)
		w.close()

# ---------- pictures ----------

static func _pic(m: Node, name: String) -> void:
	RenderingServer.render_loop_enabled = true
	for k in 2:
		await RenderingServer.frame_post_draw
	var s: Vector2i = m.get_window().size
	var out: String = "%s/%s-%dx%d-%s.png" % [m.arg("pics"), name, s.x, s.y, ["zh", "en", "ms"][L.lang]]
	m.get_viewport().get_texture().get_image().save_png(out)
	RenderingServer.render_loop_enabled = false

static func _pics(m: Node) -> void:
	var which: PackedStringArray = (m.arg("which") if m.arg("which") != "" else "walk,book,build,talk").split(",")
	var w: Walk = m.walk
	var ui: UI = m.ui
	for e: Array in [[Vector2i(1280, 720), 1], [Vector2i(844, 390), 2], [Vector2i(390, 844), 0]]:
		await _screen(m, e[0], e[1])
		var u := _walker(m)
		var a := _other(m, [u])
		var open := ReviewTurnview._open_ground(m.game, 4)
		if "walk" in which or "talk" in which:
			w.open(u)
			w.walk()
			w._cross = false
			var l: Array = [[u, open], [a, open + Vector2(0.5, 0.3)]]
			await _stay(m, l, 90)
			if "walk" in which:
				await _pic(m, "walk")
			if "talk" in which:
				w.meet.open_talk(a)
				await _stay(m, l, 40)
				await _pic(m, "talk-1")
				w.meet._tone("joke")
				await _stay(m, l, 20)
				await _pic(m, "talk-2")
			w.meet.shut()
			w.close()
			await _frames(m, 30)
		if "book" in which:
			for t: Array in BookUI.TABS:
				ui.book.open(t[0])
				await _frames(m, 20)
				await _pic(m, "book-" + str(t[0]))
			ui.close_sheet()
		if "build" in which:
			for c: String in D.CATS:
				ui.build_cat = c
				ui.open_build()
				await _frames(m, 20)
				await _pic(m, "build-" + c)
			ui.close_sheet()
