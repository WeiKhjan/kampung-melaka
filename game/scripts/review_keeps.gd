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
	for e: Array in [["row", _row], ["tabs", _tabs], ["orders", _orders], ["talk", _talk], ["look", _look], ["raid", _raid], ["bubbles", _bubbles], ["aims", _aims], ["inland", _inland], ["names", _names], ["mouse", _mouse], ["pics", _pics]]:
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
						if what == "book" and ui.text_w((row[k] as Button).text, (row[k] as Button).get_theme_font_size("font_size")) > UI.word_room(row[k]) + 0.6:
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

# ---------- the basket: one order is given, and the next comes under the finger ----------

static func _orders(m: Node) -> void:
	var g: Game = m.game
	var ui: UI = m.ui
	await _screen(m, Vector2i(390, 844), 1)
	var was := [g.orders.open.duplicate(), g.res.duplicate()]
	var u := _walker(m)
	g.orders.open.clear()
	for r: String in ["kayu", "padi", "ikan"]:
		g.res[r] = 500.0
		g.orders.open.append({"by": "folk", "r": r, "n": 10, "gold": 12, "day": g.day, "c": u.comm, "name": g.agents.name_of(u), "who": Walk.face_key(u)})
	ui.open_orders()
	await _frames(m, 10)
	var give := func() -> Array:
		return ui.sheet_body.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "" and b.is_visible_in_tree())
	var at := ((give.call() as Array)[1] as Button).get_global_rect().get_center()
	await _tap(m, at)
	await _tap(m, at)   # (the finger trembled)
	await _wait(m, 1.0)
	var left: int = g.orders.open.size()
	_ok("two taps on one order give that order, not the next as well", left == 2, "%d of 3 left" % left)
	await _tap(m, ((give.call() as Array)[0] as Button).get_global_rect().get_center())
	await _wait(m, 0.3)
	_ok("...and the next when it is meant", g.orders.open.size() == left - 1)
	g.orders.open = was[0]
	g.res = was[1]
	ui.close_sheet()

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

# ---------- words that can be read ----------

## What lies over the words people say: everything of the interface that stands there.
static func _lying(m: Node) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var w: Walk = m.walk
	var l: Array = [m.ui.compass, w.card, w.err_box, w.meet.box]
	l.append_array(w.acts.get_children() if w.acts.visible else [])
	for c: Node in m.ui.hud.get_children():
		l.append_array([c] if c is PanelContainer or c == m.ui.btn_box else c.get_children())
	for c: Variant in l:
		if c is Control and (c is PanelContainer or c is BoxContainer or c is Button) and c.is_visible_in_tree():
			out.append((c as Control).get_global_rect())
	return out

static func _bubbles(m: Node) -> void:
	var w: Walk = m.walk
	var g: Game = m.game
	for size: Vector2i in [Vector2i(1280, 720), Vector2i(390, 844)]:
		await _screen(m, size, 2)
		var u := _walker(m)
		var open := ReviewTurnview._open_ground(g, 4)
		w.open(u)
		w.walk()
		w._cross = false
		await _stay(m, [[u, open]], 150)
		var s := w.root.get_viewport_rect().size
		var under := 0
		var seen := 0
		var all := 0
		var first := ""
		for k in 24:
			var o := _other(m, [u])
			w.bubbles.clear()
			# heads all over the picture, and most of them where something of the interface is
			var at := Vector2(s.x * (0.1 + 0.16 * (k % 6)), s.y * [0.1, 0.16, 0.3, 0.9][k / 6])
			var p: Vector3 = m.rig._at_height(at, 0.8)
			w.bubbles.say(o, "Hujan lebat semalam, atap rumah kami bocor lagi; esok saya ganti daunnya." if k % 2 == 0 else "Apa khabar?", 4.0)
			for q in 60:
				await _stay(m, [[u, open], [o, Vector2(p.x, p.z)]], 1)
				for e: Array in w.bubbles.says:
					var c: Control = e[1]
					if q < 30 or e[0] != o:
						continue
					all += 1
					if c.modulate.a < 0.5:
						continue
					seen += 1
					for r in _lying(m):
						var i := r.intersection(c.get_global_rect().grow(-3.0))
						if i.has_area() or c.position.y < m.ui._top_bottom - 4.0:
							under += 1
							if first == "":
								first = "%s under %s" % [c.get_global_rect(), r]
							break
		_ok("%dx%d: no words of anybody lie under the interface" % [size.x, size.y], under == 0 and seen > all * 0.3 and all > 300, "%d of %d pictures of words under it (%d of %d seen); %s" % [under, seen, seen, all, first])
		w.close()

## Is the text of this label there as a whole?
static func _whole(ui: UI, l: Label, rows := 2) -> bool:
	var px := l.get_theme_font_size("font_size")
	if l.autowrap_mode == TextServer.AUTOWRAP_OFF:
		return not l.clip_text and l.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING or ui.text_w(l.text, px) <= l.size.x + 0.6
	return l.get_line_count() <= rows and l.get_visible_line_count() == l.get_line_count()

static func _aims(m: Node) -> void:
	var g: Game = m.game
	var ui: UI = m.ui
	var was := [g.quest, g.quest_ok, g.peace]
	var n := 0
	var cut: Array = []
	var px := 99
	for size: Vector2i in [Vector2i(390, 844), Vector2i(1280, 720)]:
		for lang in 3:
			await _screen(m, size, lang)
			ui.quest_open = false
			g.process_mode = Node.PROCESS_MODE_DISABLED   # (or a task that is fulfilled is ticked off meanwhile)
			for which: String in [""] + Cabaran.ALL.keys():
				g.run = Cabaran.make(which) if which != "" else null
				for peace: bool in [false, true] if which == "" else [false]:
					g.peace = peace
					for k in g.tasks().size():
						for ok: bool in [false, true]:
							g.quest = k
							g.quest_ok = ok
							ui._quest_key = ""
							if which != "":
								ui.rui._key = ""
							ui._quest_draw()
							await _frames(m, 1)
							var want: String = L.t(g.quest_id()) if which == "" else Cabaran.task_text(g.run.tasks[k])
							var hit := false
							for l: Label in ui.quest_box.find_children("*", "Label", true, false):
								if l.text == want or which != "" and l.text == want.get_slice(" (", 0).get_slice("（", 0):
									hit = true
									n += 1
									if l.get_theme_font_size("font_size") < 13:
										cut.append("small %s %s %d" % [which, want, l.get_theme_font_size("font_size")])
									px = mini(px, l.get_theme_font_size("font_size"))
									if not _whole(ui, l) or not Rect2(Vector2.ZERO, ui._vp).encloses(ui.quest_box.get_global_rect()) or ui.quest_box.size.x > 418.0:
										cut.append("%dx%d %s (%s, %d px, chip %d)" % [size.x, size.y, want, l.size, l.get_theme_font_size("font_size"), ui.quest_box.size.x])
							if not hit:
								cut.append("not there: " + want)
	g.process_mode = Node.PROCESS_MODE_INHERIT
	g.run = null
	g.quest = was[0]
	g.quest_ok = was[1]
	g.peace = was[2]
	ui._quest_key = ""
	ui._quest_draw()
	var some := {}
	for t: String in cut:
		some[t] = true
	_ok("every aim can be read whole, in three languages", cut.is_empty() and n > 400 and px >= 13, "%d looked at, smallest letters %d, %d cut: %s" % [n, px, cut.size(), "; ".join(some.keys().slice(0, 12))])

# ---------- a place without a sea ----------

const NO_SEA := ["negara", "cameron", "chini", "bengoh"]   # a river far up, two highland lakes, a lake in the forest

static func _inland(m: Node) -> void:
	var g: Game = m.game
	var was := [Terrain.site_id, L.lang]
	var wrong := PackedStringArray()
	var calm := PackedStringArray()
	var boats := PackedStringArray()
	var dice := {}
	for n in Terrain.SITES.size():
		Terrain.use_site(n)
		var id := str(Terrain.SITES[n]["id"])
		var away := id in NO_SEA
		for lang in 3:
			L.lang = lang
			for k: String in ["era3", "q_ist3", "raid_warn", "raid_warn_portugis", "raid_warn_belanda", "raid_warn_inggeris", "foe_lanun", "q_raid", "ship_in", "ship_ming", "ship_arab", "tour_land", "need_sea"]:
				var t := L.t(k).to_lower()
				var salt := ["港城", "战船", "海盗", "宝船", "商船", "海边", "乘船", "port city", "ship", "pirate", "dhow", "seashore", "pelabuhan", "kapal", "lanun", "laut"].any(func(x: String) -> bool: return x in t)
				if away and salt:
					wrong.append("%s: %s" % [id, L.t(k)])
				if not away and L.t(k) != (L.T[k] as Array)[lang]:
					calm.append("%s: %s" % [id, L.t(k)])
		for who: String in ["lanun", "inggeris"]:
			seed(77)
			g.agents.spawn_raid(5, who)
			dice[[who, randi()]] = true
			var ship: bool = (g.agents.raid_boat as MeshInstance3D).mesh in [Models.mesh("lanun"), Models.mesh("kapal_inggeris")]
			if ship == away:
				boats.append("%s %s" % [id, who])
			g.agents.raid = {}
			g.agents.raid_boat.queue_free()
			g.agents.raid_boat = null
	Terrain.use_site(was[0])
	L.lang = was[1]
	_ok("no port, no ship and no pirate in the words of a place without a sea", wrong.is_empty(), "%d: %s" % [wrong.size(), "; ".join(wrong.slice(0, 8))])
	_ok("the places by the sea and the great rivers keep theirs", calm.is_empty(), "; ".join(calm.slice(0, 4)))
	_ok("no ship of war and no pirate's boat comes there, and elsewhere they do", boats.is_empty(), ", ".join(boats))
	_ok("the dice fall the same everywhere", dice.size() == 2)

# ---------- one name for one thing ----------

const ABOUT_A_CRAFT := ["pondok_serat", "tenun", "celup", "zirah", "gerai_kain"]   # the page is about what is made there, and is called so

static func _names(m: Node) -> void:
	var other := PackedStringArray()
	var n := 0
	for id: String in D.B:
		if not Cards.CARDS.has(id) or Cards.CARDS[id]["group"] != "building" or id in ABOUT_A_CRAFT:
			continue
		for lang in 3:
			n += 1
			var b: String = L.T["b_" + id][lang]
			var c: String = Cards.CARDS[id]["title"][lang]
			if c.trim_prefix("The ") != b:
				other.append("%s / %s" % [b, c])
	_ok("a building is called the same in the book as in the build menu", other.is_empty() and n > 90, "%d names; %s" % [n, "; ".join(other)])
	var twice := PackedStringArray()
	for k: String in L.T:
		var t: String = L.T[k][0]
		if not "%s" in t:
			continue
		for c: String in D.COMM:
			var said := t.replace("%s", L.T["c_" + c][0])
			if "人人" in said:
				twice.append(said)
	_ok("no people is a people twice over", twice.is_empty(), "; ".join(twice))
	_ok("a switch is on or off in Malay, not open or shut", L.T["on"][2] == "Hidup" and L.T["off"][2] == "Mati")

# ---------- a mouse and keys ----------

static func _mouse(m: Node) -> void:
	var ui: UI = m.ui
	var g: Game = m.game
	var w: Walk = m.walk
	var rules: GDScript = load("res://scripts/ui.gd")
	await _screen(m, Vector2i(1280, 720), 1)
	ui.notes.clear()
	# every picture that can be pressed and has no word on it
	var mute := {}
	var n := [0]
	var look := func(where: String, box: Node) -> void:
		for c: Control in box.find_children("*", "Control", true, false):
			if not c.is_visible_in_tree() or c.mouse_filter == Control.MOUSE_FILTER_IGNORE:
				continue
			if c is Button:
				if (c as Button).text.strip_edges() != "" or not c.find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return l.visible and _wordy(l.text)).is_empty():
					continue
			elif not c.has_meta("tap") or c is Label or c.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.visible and _wordy(l.text)):
				continue
			n[0] += 1
			if c.get_tooltip(Vector2.ZERO) == "":
				mute["%s: %s" % [where, str(c.name) if c is Button else c.get_class()]] = true
	var first: Agents.Unit = _walker(m)
	g.bonds.become(first)
	await _frames(m, 20)
	look.call("bars", ui.top)
	look.call("bars", ui.btn_box)
	for c: Control in [ui.order_box, ui.me_box, ui.compass]:
		n[0] += 1
		if c.tooltip_text == "":
			mute["bars: " + ("the basket" if c == ui.order_box else "the footsteps" if c == ui.me_box else "the compass")] = true
	ui.open_stores()
	await _frames(m, 10)
	look.call("stores", ui.pop_layer)
	# ...and it is told on a ground that can be read, to a mouse that rests on it
	var cell: Control = null
	for c: Control in ui.pop_layer.find_children("*", "PanelContainer", true, false):
		if c.has_meta("tap") and c.is_visible_in_tree() and c.size.y < 70.0:
			cell = c
	var told := await _rest_on(m, cell.get_global_rect().get_center(), false)
	_ok("a mouse on a good is told its name", told != null and told.text == cell.tooltip_text and told.text != "", "\"%s\"" % (told.text if told != null else ""))
	if told != null:
		var sb := (told.get_parent() as Window).get_theme_stylebox("panel", "TooltipPanel") as StyleBoxFlat
		var fg := told.get_theme_color("font_color", "TooltipLabel")
		_ok("on a ground of its own, in dark on light", sb != null and sb.bg_color.a > 0.9 and absf(sb.bg_color.get_luminance() - fg.get_luminance()) > 0.45, "%s on %s" % [fg, sb.bg_color if sb != null else Color.BLACK])
	await _rest_on(m, Vector2(600, 400), false)
	told = await _rest_on(m, cell.get_global_rect().get_center(), true)
	_ok("a finger on it is told nothing more than before", told == null)
	ui.close_pop()
	for e: Array in [["heroes", func() -> void: ui.open_heroes()], ["build", func() -> void: ui.open_build()], ["settings", func() -> void: ui.open_settings()], ["book", func() -> void: ui.book.open()]]:
		ui.bubble("", null)
		(e[1] as Callable).call()
		await _frames(m, 10)
		look.call(e[0], ui.sheet)
		ui.close_sheet()
	for b: Game.Bld in g.blds:
		if b.slots > 0:
			ui.open_info(b)
			await _frames(m, 6)
			look.call("a workplace", ui.sheet)
			ui.close_sheet()
			break
	# nothing of a phone in the settings, and figures beside the bars
	ui.open_settings()
	await _frames(m, 6)
	var words := ""
	for b: Button in ui.sheet_body.find_children("*", "Button", true, false):
		words += b.text + "|"
	_ok("no switch for a phone's buzzing on a computer", not L.t("buzz") in words)
	var figures := 0
	for s: HSlider in ui.sheet_body.find_children("*", "HSlider", true, false):
		s.value = 0.42
		for l: Label in s.get_parent().find_children("*", "Label", true, false):
			figures += int(l.text == "42%")
	_ok("sound and music say how loud they are, and follow the hand", figures == 2, str(figures))
	m.sfx.apply()
	ui.close_sheet()
	# the bar at the side of a list
	var sc := ScrollContainer.new()
	ui.sheet_body.add_child(sc)
	var bar := sc.get_v_scroll_bar()
	var ink := func(k: String) -> float:
		var sb := bar.get_theme_stylebox(k) as StyleBoxFlat
		return UI.PAPER.lerp(Color(sb.bg_color, 1.0), sb.bg_color.a).get_luminance() if sb != null else 1.0
	_ok("the handle of a list's bar is plainly darker than its track", ink.call("grabber") < ink.call("scroll") - 0.25, "%.2f on %.2f" % [ink.call("grabber"), ink.call("scroll")])
	sc.free()
	# a walk
	(load("res://scripts/prefs.gd") as GDScript).set("told_keys", false)
	ui.notes.log.clear()
	ui.notes.logging = true
	rules.set("fingers", false)
	if ui.tutor != null:
		ui.tutor.stop()
	ui.notes.clear()
	w.open(first)
	await _frames(m, 4)
	look.call("a villager's card", w.card)
	w.walk()
	await _frames(m, 20)
	look.call("walk", w.root)
	_ok("every picture without a word has a name for the mouse", mute.is_empty() and n[0] > 40, "%d looked at; without: %s" % [n[0], ", ".join(PackedStringArray(mute.keys()))])
	var said := 0
	w.leave()
	w.open(first)
	w.walk()   # (not a second time)
	await _wait(m, 3.0)
	for l: String in ui.notes.log:
		said += int(L.T.has("walk_keys") and l.contains(L.t("walk_keys")))
	ui.notes.logging = false
	_ok("the keys are told at the first walk, once", said == 1, "%d; %s" % [said, " | ".join(ui.notes.log)])
	_ok("no stick while nobody touches the glass", w.has_method("stick_shown") and not w.call("stick_shown"))
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.pressed = true
	ev.position = Vector2(900, 300)
	Input.parse_input_event(ev)
	await _frames(m, 3)
	_ok("there as soon as a finger does", w.has_method("stick_shown") and w.call("stick_shown"))
	ev = ev.duplicate()
	ev.pressed = false
	Input.parse_input_event(ev)
	await _frames(m, 3)
	w.leave()
	w.close()

static func rules_fingers(on: bool) -> void:
	(load("res://scripts/ui.gd") as GDScript).set("fingers", on)

static func _wordy(t: String) -> bool:   # (a figure is no word)
	return t.strip_edges().lstrip("0123456789+-/%.,:×x ") != ""

## The mouse (or a finger that is held) comes to rest there: the label that tells something, if one comes.
static func _rest_on(m: Node, at: Vector2, finger: bool) -> Label:
	if finger:
		var t := InputEventScreenTouch.new()
		t.pressed = true
		t.position = m.get_viewport().get_screen_transform() * at
		Input.parse_input_event(t)
	for k in 3:
		var ev: InputEvent
		if finger:
			ev = InputEventScreenDrag.new()
			(ev as InputEventScreenDrag).relative = Vector2(1, 0)
		else:
			ev = InputEventMouseMotion.new()
			(ev as InputEventMouseMotion).relative = Vector2(1, 0)
		ev.position = m.get_viewport().get_screen_transform() * (at + Vector2(k, 0))
		Input.parse_input_event(ev)
		await _frames(m, 2)
	var out: Label = null
	var until := Time.get_ticks_msec() + 1500
	while out == null and Time.get_ticks_msec() < until:
		await _frames(m, 1)
		for c: Node in m.get_tree().root.find_children("*", "PopupPanel", true, false):
			if (c as Window).visible and (c as Window).theme_type_variation == &"TooltipPanel":
				for l: Node in c.find_children("*", "Label", true, false):
					out = l
	if finger:
		var t := InputEventScreenTouch.new()
		t.position = m.get_viewport().get_screen_transform() * at
		Input.parse_input_event(t)
		await _frames(m, 2)
	return out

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
	var which: PackedStringArray = (m.arg("which") if m.arg("which") != "" else "walk,book,build,talk,aims,bubbles").split(",")
	var w: Walk = m.walk
	var ui: UI = m.ui
	var g: Game = m.game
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
		if "aims" in which:
			for id: String in ["q_hero", "q_trade", "q_harmony5"]:
				for k in D.QUESTS.size():
					if D.QUESTS[k][0] == id:
						m.game.quest = k
				m.game.quest_ok = false
				await _frames(m, 20)
				await _pic(m, "aim-" + id)
			m.game.quest = 0
		if "bubbles" in which:
			w.open(u)
			w.walk()
			w._cross = false
			await _stay(m, [[u, open]], 90)
			var s := w.root.get_viewport_rect().size
			w.bubbles.clear()
			var heads: Array = [[u, open]]
			for at: Vector2 in [Vector2(0.3, 0.13), Vector2(0.62, 0.2), Vector2(0.55, 0.88)]:
				var o := _other(m, heads.map(func(e: Array) -> Agents.Unit: return e[0]))
				var p: Vector3 = m.rig._at_height(at * s, 0.8)
				heads.append([o, Vector2(p.x, p.z)])
				w.bubbles.say(o, ["昨晚下大雨，我家屋顶又漏水了，明天得换棕叶。", "It rained hard last night and the roof leaks again; tomorrow I change the thatch.", "Hujan lebat semalam, atap rumah kami bocor lagi; esok saya ganti daunnya."][L.lang], 4.0)
			await _stay(m, heads, 60)
			await _pic(m, "bubbles")
			w.close()
			await _frames(m, 30)
		if "inland" in which:   # (with --site=7)
			ui.notes.clear()
			g.agents.spawn_raid(6, "inggeris")
			g.spot.emit(L.t("raid_warn_inggeris"), 1, g.agents.foe_at)
			m.rig.focus(g.agents.foe_at(), 7.0)
			await _frames(m, 400)
			await _pic(m, "raid")
			while not g.agents.foes.is_empty() or not g.agents.raid.is_empty():
				for f: Agents.Unit in g.agents.foes.duplicate():
					f.hp = 0.0
					g.agents.foes.erase(f)
					f.node.queue_free()
				await _frames(m, 30)
				if g.agents.raid.get("spawned", false) and g.agents.foes.is_empty():
					g.agents._raid_check()
			ui.notes.clear()
			if g.find("pelabuhan") != null:
				g.ship_cd = 0.0
				m.rig.focus(g.find("pelabuhan").center() + Vector3(0, 0, 3), 9.0)
				await _frames(m, 780)
				await _pic(m, "merchants")
				ui.open_trade()
				await _frames(m, 20)
				await _pic(m, "trade")
				ui.close_sheet()
				g.ship = {}
				g.agents.ship_leave()
			await _frames(m, 20)
		if "mouse" in which and e[0] != Vector2i(390, 844):
			rules_fingers(false)
			ui.open_stores()
			await _frames(m, 20)
			for c: Control in ui.pop_layer.find_children("*", "PanelContainer", true, false):
				if c.has_meta("tap") and c.is_visible_in_tree() and c.size.y < 70.0 and c.get_index() == 4:
					m.get_tree().paused = false
					await _rest_on(m, c.get_global_rect().get_center(), false)
					break
			await _pic(m, "stores")
			ui.close_pop()
			ui.open_settings()
			await _frames(m, 20)
			await _pic(m, "settings")
			ui.open_heroes()
			await _frames(m, 20)
			await _pic(m, "heroes")
			ui.close_sheet()
			w.open(g.bonds.my_unit() if g.bonds.my_unit() != null else _walker(m))
			w.walk()
			await _frames(m, 40)
			await _pic(m, "walk-keys")
			w.leave()
			w.close()
			await _frames(m, 10)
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
