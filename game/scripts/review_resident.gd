class_name ReviewResident
extends RefCounted
## --check=resident: the guide to living here as a villager (TutorWalk, shown by Tutor). In a town whose Palace is
## brought from level 1 to 2 it proves that the guide comes by itself, once, at a calm moment and not before; plays
## all of it by real touches on a phone upright and on its side, and with the mouse and the keys on a wide screen, in
## the three languages, doing only what the hand shows; that no step of it lies over a button it does not mean or eats
## a tap; that what has been done already is left out; that its cross ends it, the settings bring it back, a kampung
## from before it is only offered it; that it steps aside, withdraws where nobody follows it, survives a turn of the
## screen and a save, and never comes in a short run. With --strip=<folder> (and a screen) it keeps pictures of one
## way at the size and in the language given (--lang=). Ends with "RESIDENT all well".

static var bad := 0
static var _strip := ""
static var _over := {}      # what the words lay on -> since when (msec)
static var _finger := false # a finger is on the stick
static var _keys := {}      # the keys held down

static func _fail(msg: String) -> void:
	print("bad: resident: ", msg)
	bad += 1

static func _wait(m: Node, n: int) -> void:
	for k in n:
		await m.get_tree().process_frame

static func _secs(m: Node, s: float) -> void:
	await ReviewGuide._secs(m, s)

## Waits for a state, not for a time: true as soon as it holds, false if it has not within so many seconds.
static func _till(m: Node, what: Callable, most := 60.0) -> bool:
	var end := Luck.ms() + int(most * 1000.0)
	while Luck.ms() < end:
		if what.call():
			return true
		await m.get_tree().process_frame
	return what.call()

static func _picture(m: Node, name_: String) -> void:
	if _strip == "":
		return
	RenderingServer.render_loop_enabled = true   # (drawn only while a picture is taken: drawing without a graphics card is slow. It needs --fixed-fps.)
	await _wait(m, 4)
	await ReviewGuide._picture(m, name_)
	RenderingServer.render_loop_enabled = false

# ---------- the player ----------

static func _key(m: Node, code: Key, down: bool) -> void:
	if bool(_keys.get(code, false)) == down:
		return
	_keys[code] = down
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.keycode = code
	ev.pressed = down
	Input.parse_input_event(ev)

static func _let_go(m: Node) -> void:
	if _finger:
		await ReviewGuide._touch(m, 0, m.walk._joy_at, false)
		_finger = false
	for k: Key in _keys:
		_key(m, k, false)
	await _wait(m, 2)

## One moment of steering along `d` on the screen: a thumb on the stick, or the keys.
static func _steer(m: Node, d: Vector2) -> void:
	var on_land := Vector2(d.x, d.y / maxf(m.rig.dir().y, 0.3)).normalized()   # (up and down the land is seen aslant)
	if Tutor.touch:
		var home: Vector2 = m.walk.stick_home()
		if not _finger:
			await ReviewGuide._touch(m, 0, home, true)
			_finger = true
		var ev := InputEventScreenDrag.new()
		ev.index = 0
		ev.position = Review._finger(m, home + on_land * Walk.R)
		Input.parse_input_event(ev)
	else:
		_key(m, KEY_W, on_land.y < -0.38)
		_key(m, KEY_S, on_land.y > 0.38)
		_key(m, KEY_A, on_land.x < -0.38)
		_key(m, KEY_D, on_land.x > 0.38)
	await _wait(m, 2)

## What must hold whenever the guide shows something: the finger is on the thing meant, the words are on the screen and
## on nothing that can be pressed.
static func _look(m: Node) -> void:
	var ui: UI = m.ui
	var t: Tutor = ui.tutor
	var h := t.hint
	if t._box == null or h.is_empty() or (typeof(h["at"]) == TYPE_OBJECT and (not is_instance_valid(h["at"]) or not (h["at"] as Control).is_inside_tree())):
		return
	var s := t.name_now()
	var meant: Control = h["at"] if h["at"] is Control else null
	var box := t._box.get_global_rect()
	var settled := t._box.position.distance_to(t._goal) < 1.0 and t._box.modulate.a > 0.98
	if not settled:
		return
	var on := {}
	if not Rect2(Vector2.ZERO, ui._vp).grow(1.0).encloses(box):
		on["the words leave the screen: %s of %s" % [str(box), str(ui._vp)]] = true
	if meant != null and not meant.get_global_rect().has_point(t.hand.at):
		on["the finger is beside what it means"] = true
	for r: Node in [ui.root, m.walk.root]:
		for n in r.find_children("*", "BaseButton", true, false):
			var c := n as Control
			if not c.is_visible_in_tree() or c.is_queued_for_deletion() or t._box.is_ancestor_of(c):
				continue
			if meant != null and (c == meant or meant.is_ancestor_of(c) or c.is_ancestor_of(meant)):
				if c.get_global_rect().intersects(box.grow(-1.0)):
					on["words on what they speak of"] = true
				continue
			if c.get_global_rect().intersects(box.grow(-1.0)):
				on["words on the button '%s' %s" % [(c as Button).text if c is Button else "", str(c.get_path()).right(40)]] = true
			if meant == null and h["kind"] == "tap" and c.get_global_rect().has_point(t.hand.at):
				on["finger on '%s'" % ((c as Button).text if c is Button else "")] = true
	if h["kind"] == "way" and m.walk.who != null and box.grow(-4.0).intersects(t.me._figure(m.walk.who)):
		on["words on whoever walks"] = true
	for k: String in _over.keys():
		if not on.has(k):
			_over.erase(k)
	for k: String in on:
		if not _over.has(k):
			_over[k] = Luck.ms()
		elif Luck.ms() - int(_over[k]) > 1800:
			_fail("%s %s, at '%s' (%s): %s" % [str(m.get_window().size), L.NAMES[L.lang], s, t._key, k])
			_over[k] = Luck.ms() + 600000

## Does what the hand shows until the guide is over (or stands at `till`). What was seen: {"steps", "keys", "kinds"}.
static func _drive(m: Node, till := "", turn := false) -> Dictionary:
	var seen := {"steps": {}, "keys": {}, "kinds": {}}
	var t0 := Luck.ms()
	var last := ""
	var since := 0
	var told := 0
	var spot := Vector2.INF     # where whoever walks was, and since when
	var stuck := 0
	var aside := 0
	_over.clear()
	while Luck.ms() - t0 < 240000:
		await _wait(m, 2)
		var ui: UI = m.ui
		var t: Tutor = ui.tutor
		var w: Walk = m.walk
		if not t.on:
			break
		var s := t.name_now()
		if OS.get_cmdline_user_args().has("--tell") and (not seen["steps"].has(s) or Luck.ms() > told + 4000):
			told = Luck.ms()
			print("  %5.1f s  %s  '%s' t %.1f idle %.1f away %s mode '%s' act '%s' meet '%s'" % [(told - t0) / 1000.0, s, t._key, t._t, t._idle, t.away(), w.mode, w.act, w.meet.kind])
		if not seen["steps"].has(s) and s in ["me_greet", "me_place"] and s != till and w.mode == "walk":
			await _let_go(m)
			if s == "me_place":   # (the talk is ended by walking on)
				w.meet.shut()
			_apart(m, s)
		seen["steps"][s] = true
		if s == till:
			break
		seen["said"] = seen.get("said", false) or w.meet.mine != ""
		if t._box == null or t.hint.is_empty():
			last = ""
			await _let_go(m)
			continue
		_look(m)
		var kind: String = t.hint["kind"]
		var key := t._key if kind != "way" else s + "_way"
		seen["keys"][t._key] = true
		seen["kinds"][kind] = true
		if key != last:
			last = key
			since = Luck.ms()
			spot = Vector2.INF
			stuck = Luck.ms()
			if kind != "way":
				await _let_go(m)
			if _strip != "":
				await _secs(m, 0.8)
				for k in (4 if kind in ["stick", "keys", "way"] else 1):
					if t.hand != null and is_instance_valid(t.hand):
						t.hand.clock = {"stick": [0.8, 1.3, 1.7, 2.2], "keys": [0.4, 1.3, 2.2, 3.1], "way": [0.2, 0.6, 1.0, 1.4]}.get(kind, [0.62])[k]
						await _wait(m, 1)
						await _picture(m, "%s_%s_%d" % [s, kind, k])
			continue
		if Luck.ms() - since < 700:   # the player looks first
			continue
		if turn and kind == "way":
			seen["turned"] = true
			turn = false
			await _let_go(m)
			await _turned(m)
			last = ""
			continue
		match kind:
			"tap":
				var at := t.hand.at
				var fingers := Tutor.touch
				await ReviewGuide._tap(m, at)
				Tutor.touch = fingers   # (for pictures it taps with a finger on any screen)
				await _wait(m, 6)
				since = Luck.ms()
				if s == "me_tap" and t.name_now() == "me_tap" and w.mode == "" and not ui.sheet.visible:
					seen["missed"] = int(seen.get("missed", 0)) + 1
			"stick", "keys":
				await _steer(m, Vector2.RIGHT.rotated(int(Luck.ms() / 900) % 4 * PI * 0.5))
			"way":
				var d: Vector2 = t.hint["to"] - t.hint["at"]
				if spot == Vector2.INF or w.who.pos.distance_to(spot) > 0.25:
					spot = w.who.pos
					stuck = Luck.ms()
				elif Luck.ms() - stuck > 2500 and Luck.ms() > aside:   # against something: round it, as anybody would
					aside = Luck.ms() + 900
				if Luck.ms() < aside:
					d = d.orthogonal() if (aside / 1000) % 2 == 0 else -d.orthogonal()
				await _steer(m, d)
	await _let_go(m)
	return seen

## The screen is turned on its side and back in the middle of a walk: the same step, on the screen.
static func _turned(m: Node) -> void:
	var size: Vector2i = m.get_window().size
	var at: String = m.ui.tutor.name_now()
	for sz: Vector2i in [Vector2i(size.y, size.x), size]:
		m.get_window().size = sz
		var up := await _till(m, func() -> bool:
			var t: Tutor = m.ui.tutor
			return t._box != null and Vector2i(m.ui._vp).x > Vector2i(m.ui._vp).y == (sz.x > sz.y) and Rect2(Vector2.ZERO, m.ui._vp).grow(1.0).encloses(t._box.get_global_rect()), 20.0)
		if not up or m.ui.tutor.name_now() != at or m.walk.mode != "walk":
			_fail("after a turn of the screen the guide is at '%s' (on %s, shown %s, walking '%s'), not at '%s'" % [m.ui.tutor.name_now(), m.ui.tutor.on, up, m.walk.mode, at])
	print("RESIDENT the screen turned and turned back at '%s'" % at)

## Whoever walks is set down where nobody (or no house with something to do) is at hand, but somebody (or one) is to be
## seen a few steps off: there is a way to be shown, however the day has gone.
static func _apart(m: Node, s: String) -> void:
	var g: Game = m.game
	var w: Walk = m.walk
	var me: TutorWalk = m.ui.tutor.me
	var home := w.who.pos
	var best := Vector2.INF
	var least := 1e9
	for j in range(-12, 13):
		for i in range(-12, 13):
			var p := Vector2(floorf(home.x) + i + 0.5, floorf(home.y) + j + 0.5)
			if w.stand(p, 0.0) < -0.5 or g.occ.has(Vector2i(int(p.x), int(p.y))):
				continue
			var near := 99.0
			if s == "me_greet":
				for l: Array in g.agents._everyone:
					for u: Agents.Unit in l:
						if u != w.who and u.node.visible and not u.gone:
							near = minf(near, u.pos.distance_to(p) if me._company(u) or u.pos.distance_to(p) < 3.0 else 99.0)
			else:
				for b in g.blds:
					if Deeds.any(b.id):
						near = minf(near, p.distance_to(Vector2(clampf(p.x, b.i, b.i + b.w()), clampf(p.y, b.j, b.j + b.d()))))
			var far := absf(near - (4.5 if s == "me_greet" else 2.5)) + home.distance_to(p) * 0.05
			if near > 1.8 and far < least and me._next_step(p).size() > 0:
				least = far
				best = p
	if best == Vector2.INF:
		print("RESIDENT note: no place apart was found at '%s'" % s)
		return
	w.who.pos = best
	w.who.lift = 0.0
	w._place_t = 0.0

# ---------- the scenes ----------

## A fine quiet morning, nobody of one's own yet, nothing on the screen; the guide has not been spoken of.
static func _fresh(m: Node, size: Vector2i, lang: int, touch: bool) -> void:
	var g: Game = m.game
	await _let_go(m)
	m.walk.close()
	m.get_window().size = size
	if L.lang != lang:
		L.lang = lang
	Tutor.touch = touch
	m.ui.close_sheet()
	m.ui.close_card()
	m.ui.rebuild()
	m.ui.tutor.on = false
	m.ui.tutor.second = false
	m.ui.tutor._clear()
	m.ui.tutor._drop_offer()
	m.ui.tutor.me = TutorWalk.new(m.ui.tutor)
	g.bonds.clear()
	g.stats["helped"] = 0.0
	g.guide = ""
	g.guide_me = ""
	g.sky.t = 0.22
	g.sky.raining = false
	g.sky.next_rain = 99999.0
	Prefs.tutor = -1
	Prefs.tutor_me = 0
	m.ui.notes.clear()
	await _wait(m, 6)

static func _palace(m: Node, lvl: int) -> void:
	var g: Game = m.game
	var b := g.find("istana")
	b.lvl = lvl
	g._make_node(b)
	g.recompute()

## A whole way has been gone.
static func _whole(m: Node, seen: Dictionary, what: String, steps: Array, kinds: Array) -> void:
	for s: String in steps:
		if not seen["steps"].has(s):
			_fail("%s: the step '%s' was never reached" % [what, s])
	for k: String in kinds:
		if not seen["kinds"].has(k):
			_fail("%s: the hand never showed '%s'" % [what, k])
	var g: Game = m.game
	if m.ui.tutor.on or g.guide_me != "done" or Prefs.tutor_me != -1:
		_fail("%s: at its end the guide is not over (on %s at '%s', kampung '%s', device %d)" % [what, m.ui.tutor.on, m.ui.tutor.name_now(), g.guide_me, Prefs.tutor_me])
	if m.walk.mode != "":
		_fail("%s: at its end the player is not back over the kampung ('%s')" % [what, m.walk.mode])
	if g.bonds.my_unit() == null:
		_fail("%s: nobody has become the player's own" % what)
	if not seen.get("said", false):
		_fail("%s: nobody was spoken to" % what)
	print("RESIDENT %s: %s | %s | taps that found nobody %d" % [what, " ".join(seen["steps"].keys()), " / ".join(seen["keys"].keys()), int(seen.get("missed", 0))])

static func check(m: Node) -> void:
	bad = 0
	_strip = m.arg("strip")
	ReviewGuide._strip = _strip
	var g: Game = m.game
	var size0: Vector2i = m.get_window().size
	var lang0 := L.lang
	if m.ui.tutor.allowed():
		_fail("the guide would come in a check's own town")
	var want_lang := int(m.arg("lang", "1"))
	var hour: String = m.arg("t")
	var till: String = m.arg("till")   # pictures: the step to stop at
	Loading.args = {"moments": ""}   # from here on the game is a player's own
	Game.SAVE_OFF = false
	SaveFile.slot = ""
	g.sky.speed = 0.0
	g.peace = true
	Prefs.auto_cam = false
	Engine.time_scale = 1.0
	m.ui.speed = 1
	await _wait(m, 10)
	if _strip != "":
		DirAccess.make_dir_recursive_absolute(_strip)
		RenderingServer.render_loop_enabled = false
		await _fresh(m, size0, want_lang, size0.x < 1000)
		if hour != "":
			g.sky.t = float(hour)
		_palace(m, 2)
		m.ui.tutor.again_me()
		var got: Dictionary = await _drive(m, till)
		print("RESIDENT pictures in %s: %s" % [_strip, " ".join(got["steps"].keys())])
		if till != "":
			print("RESIDENT all well" if bad == 0 else "RESIDENT %d wrong" % bad)
			return
		await _secs(m, 1.0)
		await _picture(m, "after")
		m.ui.open_settings()
		await _secs(m, 1.0)
		m.ui.sheet_scroll.scroll_vertical = 99999
		await _wait(m, 3)
		await _picture(m, "settings")
		m.ui.close_sheet()
		g.guide_me = ""
		Prefs.tutor_me = 0
		g.bonds.clear()
		m.ui.tutor.me = TutorWalk.new(m.ui.tutor)
		await _till(m, func() -> bool: return m.ui.tutor._offer != null and m.ui.tutor._offer.modulate.a > 0.99, 60.0)
		await _picture(m, "offer")
		print("RESIDENT all well" if bad == 0 else "RESIDENT %d wrong" % bad)
		return

	# ---- 1. the Palace reaches level 2: not before, not over something else, then by itself; a phone, in Chinese ----
	await _fresh(m, Vector2i(390, 844), 0, true)
	_palace(m, 1)
	await _secs(m, 9.0)
	if m.ui.tutor.on or m.ui.tutor._offer != null or g.guide_me != "":
		_fail("with the Palace at level 1 there is a guide already ('%s')" % g.guide_me)
	m.ui.open_stores()
	g._raise(g.find("istana"))
	if g.guide_me != "wait":
		_fail("the Palace is at level %d and no guide is due ('%s')" % [g.istana_lvl(), g.guide_me])
	await _secs(m, 9.0)
	if m.ui.tutor.on:
		_fail("the guide begins while the stores are open")
	var kept: Variant = JSON.parse_string(g.save_game())
	if typeof(kept) != TYPE_DICTIONARY or str(kept.get("guide_me", "")) != "wait":
		_fail("the save does not say that the guide is due")
	m.ui.close_pop()
	if not await _till(m, func() -> bool: return m.ui.tutor.on and m.ui.tutor.second and m.ui.tutor._box != null):
		_fail("the Palace is at level 2 and the guide does not come: due '%s', %s" % [g.guide_me, m.ui.tutor.me.what_is_on()])
	elif m.ui.tutor.name_now() != "me_tap" or g.guide_me != "me_tap":
		_fail("the guide begins at '%s'" % m.ui.tutor.name_now())
	await _aside(m)
	var seen: Dictionary = await _drive(m, "", true)
	_whole(m, seen, "upright, 中文", TutorWalk.STEPS, ["tap", "stick", "way"])
	if not seen.has("turned"):
		_fail("the turn of the screen was not tried")
	if seen["kinds"].has("keys"):
		_fail("on a phone the guide shows keys")
	# ---- 2. once only: the next level, and the next time the kampung is opened ----
	m.walk.close()
	g._raise(g.find("istana"))
	m.ui.rebuild()
	await _secs(m, 10.0)
	if m.ui.tutor.on or m.ui.tutor._offer != null:
		_fail("the guide is back at the next level")
	# ---- 3. the settings; a computer, with the mouse and the keys, in English ----
	await _fresh(m, Vector2i(1280, 720), 1, false)
	g.guide_me = "done"
	Prefs.tutor_me = -1
	m.ui.open_settings()
	await _wait(m, 6)
	var line := TutorWalk._button(m.ui.sheet, L.t("res_offer"))
	if line == null:
		_fail("the settings have no line for the guide")
	else:
		m.ui.sheet_scroll.ensure_control_visible(line)
		await _wait(m, 4)
		await ReviewGuide._tap(m, line.get_global_rect().get_center())
		if not await _till(m, func() -> bool: return m.ui.tutor.on and m.ui.tutor.second and m.ui.tutor._box != null, 20.0):
			_fail("the line in the settings does not begin the guide")
	seen = await _drive(m)
	_whole(m, seen, "wide, English", TutorWalk.STEPS, ["tap", "keys", "way"])
	if seen["kinds"].has("stick"):
		_fail("on a computer the guide shows a thumb")
	# ---- 4. an older kampung: only an offer, which goes by itself; taken, and then its cross ----
	await _fresh(m, Vector2i(390, 844), 1, true)
	if not await _till(m, func() -> bool: return m.ui.tutor._offer != null and m.ui.tutor._offer.is_visible_in_tree()):
		_fail("a kampung whose Palace had grown before has no offer: %s" % m.ui.tutor.me.what_is_on())
	elif m.ui.tutor.on:
		_fail("a kampung whose Palace had grown before gets the guide unasked")
	else:
		var r: Rect2 = m.ui.tutor._offer.get_global_rect()
		for n in m.ui.root.find_children("*", "BaseButton", true, false):
			var c := n as Control
			if c != m.ui.tutor._offer and c.is_visible_in_tree() and c.get_global_rect().intersects(r):
				_fail("the offer lies on " + str(c.get_path()))
	if not await _till(m, func() -> bool: return m.ui.tutor._offer == null, 30.0) or g.guide_me != "done":
		_fail("the offer does not go away by itself, for good ('%s')" % g.guide_me)
	await _secs(m, 8.0)
	if m.ui.tutor._offer != null or m.ui.tutor.on:
		_fail("the offer is back")
	await _fresh(m, Vector2i(390, 844), 1, true)
	await _till(m, func() -> bool: return m.ui.tutor._offer != null and m.ui.tutor._offer.is_visible_in_tree())
	if m.ui.tutor._offer != null:
		await ReviewGuide._tap(m, m.ui.tutor._offer.get_global_rect().get_center())
	if not await _till(m, func() -> bool: return m.ui.tutor.on and m.ui.tutor.second and m.ui.tutor._box != null, 30.0):
		_fail("a tap on the offer does not begin the guide")
	else:
		await _drive(m, "me_move")
		await _till(m, func() -> bool: return m.ui.tutor._box != null, 20.0)
		var cross: Control = m.ui.tutor._box.find_children("*", "Button", true, false)[0]
		await ReviewGuide._tap(m, cross.get_global_rect().get_center())
		await _wait(m, 6)
		var t: Tutor = m.ui.tutor
		if t.on or t._box != null or t.hand != null or Prefs.tutor_me != -1 or g.guide_me != "done":
			_fail("a tap on the cross does not end the guide at once")
		if m.walk.mode != "walk":
			_fail("the cross has ended the walk as well")
	# ---- 5. on its side, in Bahasa Melayu, by a player who walks already: those steps are left out ----
	await _fresh(m, Vector2i(844, 390), 2, true)
	g.guide_me = "wait"
	var u: Agents.Unit = null
	for q: Agents.Unit in g.agents.folk:
		if m.ui.tutor.me._fit(q) and m.ui.tutor.me._company(q):
			u = q
			break
	m.walk.open(u)
	m.walk.walk()
	if not await _till(m, func() -> bool: return m.ui.tutor.on and m.ui.tutor.second and m.ui.tutor._box != null):
		_fail("the guide does not come to somebody who is out walking: %s" % m.ui.tutor.me.what_is_on())
	seen = await _drive(m)
	_whole(m, seen, "on its side, Bahasa Melayu, already walking", ["me_move", "me_greet", "me_place", "me_back", "me_mine"], ["stick", "way", "tap"])
	if seen["keys"].has("res_tap") or seen["keys"].has(L.t("res_walk", [L.t("walk_as")])):
		_fail("somebody who walks already is shown how to begin")
	# ...and one who has walked, talked and lent a hand before: nothing is left to show
	m.walk.close()
	m.ui.close_sheet()
	g.guide_me = "wait"
	Prefs.tutor_me = 0
	g.bonds.places["sawah"] = 1
	g.bonds.talked["%d/1" % g.bonds.me] = g.day
	m.ui.tutor.me = TutorWalk.new(m.ui.tutor)
	if not await _till(m, func() -> bool: return g.guide_me == "done") or m.ui.tutor.on:
		_fail("somebody who lives here already gets the guide (at '%s', '%s', %s)" % [m.ui.tutor.name_now(), g.guide_me, m.ui.tutor.me.what_is_on()])
	# ---- 6. nobody follows it: it withdraws, and does not press ----
	await _fresh(m, Vector2i(390, 844), 1, true)
	g.guide_me = "wait"
	await _till(m, func() -> bool: return m.ui.tutor.on and m.ui.tutor._box != null)
	if not await _till(m, func() -> bool: return not m.ui.tutor.on, 90.0):
		_fail("the guide stays though nobody follows it")
	await _secs(m, 8.0)
	if m.ui.tutor.on or m.ui.tutor._offer != null or g.guide_me != "" or Prefs.tutor_me != 0:
		_fail("a guide nobody followed is over for good, or presses ('%s', %d)" % [g.guide_me, Prefs.tutor_me])
	# ---- 7. never in a short run, for the automatic player, the test towns or pictures; saves from before it ----
	await _fresh(m, Vector2i(390, 844), 1, true)
	g.guide_me = "wait"
	g.run = Cabaran.make(str(Cabaran.ALL.keys()[0]))
	for k in 20:
		m.ui.tutor.me.wait(1.0)
	if m.ui.tutor.on:
		_fail("the guide begins in a short run")
	g.run = null
	for a: String in ["bot", "demo", "shot", "play"]:
		Loading.args = {"moments": "", a: "1"}
		for k in 20:
			m.ui.tutor.me.wait(1.0)
		if m.ui.tutor.on:
			_fail("the guide begins with --" + a)
	Loading.args = {"moments": ""}
	g.guide_me = ""
	kept = JSON.parse_string(g.save_game())
	if typeof(kept) != TYPE_DICTIONARY or kept.has("guide_me"):
		_fail("a kampung that has nothing of the guide has it in its save")
	Game.SAVE_OFF = true
	Engine.time_scale = 1.0
	L.lang = lang0
	m.get_window().size = size0
	print("RESIDENT all well" if bad == 0 else "RESIDENT %d wrong" % bad)

## With a hint on the screen: whatever lies over the land comes first, and the guide is there again after it.
static func _aside(m: Node) -> void:
	var ui: UI = m.ui
	for e: Array in [["a page", func() -> void: ui.show_card("Head", "Body"), ui.close_card], ["the stores", ui.open_stores, ui.close_pop], ["the settings", ui.open_settings, ui.close_sheet],
			["a feast's dark bars", func() -> void: ui.letterbox(30.0), ui.letterbox_off], ["the hidden interface", func() -> void: ui.set_hidden(true), func() -> void: ui.set_hidden(false)]]:
		(e[1] as Callable).call()
		await _wait(m, 6)
		if ui.tutor._box != null or ui.tutor.hand != null:
			_fail("the guide lies over " + str(e[0]))
		(e[2] as Callable).call()
		if not await _till(m, func() -> bool: return ui.tutor._box != null, 30.0):
			_fail("the guide does not come back after " + str(e[0]))
