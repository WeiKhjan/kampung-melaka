class_name ReviewGuide
extends RefCounted
## --check=guide: the first guide of a new kampung (Tutor, GuideHand). Founds new kampungs in every place, on phones
## upright, small and on their side and on a wide screen, in the three languages, and does what the hand shows by real
## touches at the points it shows. Proves that every step is reached and finished, that the lumber camp stands and a
## piece of land is cleared at the end, that the guide never asks for what cannot be paid, never for anything but what
## the task chip asks, never lies over a button it does not mean, steps aside for pages, panels and messages, ends for
## good on its cross, comes back from the settings and as an offer, and survives save and load and a turn of the
## screen. With --strip=<folder> (and a screen to draw on) it also keeps pictures of the way. Ends with "GUIDE all well".

static var bad := 0
static var _strip := ""
static var _shot := 0
static var _over := {}    # what the words lay on -> since when (msec)

static func _fail(msg: String) -> void:
	print("bad: guide: ", msg)
	bad += 1

static func _wait(m: Node, n: int) -> void:
	for k in n:
		await m.get_tree().process_frame

static func _secs(m: Node, s: float) -> void:
	var till := Luck.ms() + int(s * 1000.0)
	while Luck.ms() < till:
		await m.get_tree().process_frame

static func _picture(m: Node, name_: String) -> void:
	if _strip == "":
		return
	await RenderingServer.frame_post_draw
	_shot += 1
	m.get_viewport().get_texture().get_image().save_png("%s/%02d_%s.png" % [_strip, _shot, name_])

static func _touch(m: Node, index: int, at: Vector2, down: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = index
	ev.position = Review._finger(m, at)
	ev.pressed = down
	Input.parse_input_event(ev)
	await _wait(m, 2)

static func _slide(m: Node, index: int, from: Vector2, to: Vector2) -> void:
	for k in range(1, 9):
		var ev := InputEventScreenDrag.new()
		ev.index = index
		ev.position = Review._finger(m, from.lerp(to, k / 8.0))
		ev.relative = Review._finger(m, to - from) / 8.0
		Input.parse_input_event(ev)
		await _wait(m, 1)

## A tap as this player gives it: a finger, or a click of the mouse.
static func _tap(m: Node, at: Vector2) -> void:
	if _strip != "":   # (pictures are drawn slowly: down and up in one of them, or it would be no tap)
		for down: bool in [true, false]:
			var ev := InputEventScreenTouch.new()
			ev.position = Review._finger(m, at)
			ev.pressed = down
			Input.parse_input_event(ev)
		await _wait(m, 2)
		return
	if Tutor.touch:
		await Review._tap(m, at)
		return
	for down: bool in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = Review._finger(m, at)
		ev.global_position = ev.position
		ev.pressed = down
		Input.parse_input_event(ev)
		await _wait(m, 2)

## The mouse held down and moved.
static func _pull(m: Node, from: Vector2, to: Vector2) -> void:
	for k in 10:
		var ev: InputEvent
		if k == 0 or k == 9:
			var b := InputEventMouseButton.new()
			b.button_index = MOUSE_BUTTON_LEFT
			b.pressed = k == 0
			ev = b
		else:
			var mv := InputEventMouseMotion.new()
			mv.relative = Review._finger(m, to) / 8.0 - Review._finger(m, from) / 8.0
			mv.button_mask = MOUSE_BUTTON_MASK_LEFT
			ev = mv
		ev.position = Review._finger(m, from.lerp(to, clampf((k - 1) / 7.0, 0.0, 1.0)))
		ev.global_position = ev.position
		Input.parse_input_event(ev)
		await _wait(m, 1)

## What must hold whenever the guide shows something.
static func _look(m: Node) -> void:
	var ui: UI = m.ui
	var g: Game = m.game
	var t: Tutor = ui.tutor
	var h := t.hint
	var s := t.name_now()
	var asks: String = h.get("asks", "")
	# what it asks for can be paid, and is what the chip asks for
	if D.B.has(asks) and ui.placing.is_empty() and g.can_build(asks) != "":
		_fail("at '%s' it asks for %s, which cannot be had: %s" % [s, asks, g.can_build(asks)])
	if g.quest_ok and asks != "claim" and asks != "":
		_fail("at '%s' it asks for %s while the chip waits to hand over its reward" % [s, asks])
	if not g.quest_ok and g.quest < g.tasks().size() and asks != "" and asks != "claim":
		var q := g.quest_def()
		if q[1] == "build" and asks != q[2]:
			_fail("at '%s' it asks for %s, the chip for %s" % [s, asks, q[2]])
		if q[0] == "q_buka" and asks != "tebang":
			_fail("at '%s' it asks for %s, the chip for land to be cleared" % [s, asks])
	if asks == "claim" and not g.quest_ok:
		_fail("it points at a reward that is not there")
	# the finger is on the thing meant, and on nothing else that can be pressed
	if h["at"] is Object and (not is_instance_valid(h["at"]) or not (h["at"] as Control).is_inside_tree()):
		return   # (the chip has just been drawn anew: the guide looks again in its next picture)
	var meant: Control = h["at"] if h["at"] is Control else null
	var box := t._box.get_global_rect()
	var settled := t._box.position.distance_to(t._goal) < 1.0 and t._box.modulate.a > 0.98
	if settled and not Rect2(Vector2.ZERO, ui._vp).grow(1.0).encloses(box):
		_fail("at '%s' (%s) the words leave the screen: %s of %s" % [s, t._key, str(box), str(ui._vp)])
	var now := Luck.ms()
	var on := {}
	if meant != null and h["kind"] == "tap" and not meant.get_global_rect().has_point(t.hand.at):
		on["the finger is beside what it means"] = true
	for n in ui.root.find_children("*", "BaseButton", true, false):
		var c := n as Control
		if not c.is_visible_in_tree() or c.is_queued_for_deletion() or t._box.is_ancestor_of(c):
			continue
		if meant != null and (c == meant or meant.is_ancestor_of(c) or c.is_ancestor_of(meant)):
			continue
		var r := c.get_global_rect()
		if meant == null and h["kind"] == "tap" and r.has_point(t.hand.at):
			on["finger on " + str(c.get_path())] = true
		if settled and r.intersects(box.grow(-1.0)):
			on["words on " + str(c.get_path())] = true
	if settled and ui.sheet.visible and ui.sheet.get_global_rect().intersects(box.grow(-1.0)):
		on["words on the open panel"] = true
	if ui.notes.cur != null and ui.notes.pill != null and ui.notes.pill.is_visible_in_tree() and ui.notes.pill.get_global_rect().intersects(box.grow(-1.0)) and settled:
		on["words on the message at the top"] = true
	for k: String in _over.keys():
		if not on.has(k):
			_over.erase(k)
	for k: String in on:
		if not _over.has(k):
			_over[k] = now
		elif now - int(_over[k]) > 1500:   # (half a second is allowed for getting out of the way of what has just come)
			_fail("at '%s' (%s): %s" % [s, t._key, k])
			_over[k] = now + 600000

## Does what the hand shows, with real touches where it shows it.
static func _act(m: Node) -> void:
	var ui: UI = m.ui
	var t: Tutor = ui.tutor
	var s := t.name_now()
	var at := t.hand.at
	var key := t._key
	match t.hint["kind"]:
		"tap":
			await _tap(m, at)
			await _wait(m, 8)
			if s == "tap" and key == "tut_tap":
				if not ((ui.sheet.visible and ui.sheet_kind == "info") or m.walk.mode != "") and m.ui.tutor.name_now() == "tap":
					_fail("a tap where the hand taps opens nothing")
				ui.close_sheet()
				m.walk.close()
			elif s == "walk" and key == "tut_walk":
				if m.walk.mode == "":
					_fail("a tap where the hand taps finds no villager")
				else:
					m.walk.follow()
					await _wait(m, 8)
					m.walk.close()
		"drag", "slide":
			var to := t.hand.to
			if not Tutor.touch:
				await _pull(m, at, to)
				return
			await _touch(m, 0, at, true)
			await _slide(m, 0, at, to)
			await _touch(m, 0, to, false)
		"pinch":
			var v := GuideHand.APART
			await _touch(m, 0, at - v * GuideHand.NEAR, true)
			await _touch(m, 1, at + v * GuideHand.NEAR, true)
			for k in range(1, 7):
				for sgn: int in [-1, 1]:
					var ev := InputEventScreenDrag.new()
					ev.index = 0 if sgn < 0 else 1
					ev.position = Review._finger(m, at + v * lerpf(GuideHand.NEAR, GuideHand.FAR, k / 6.0) * sgn)
					Input.parse_input_event(ev)
				await _wait(m, 1)
			await _touch(m, 1, at + v * GuideHand.FAR, false)
			await _touch(m, 0, at - v * GuideHand.FAR, false)
		"wheel":
			for k in 3:
				for down: bool in [true, false]:
					var ev := InputEventMouseButton.new()
					ev.button_index = MOUSE_BUTTON_WHEEL_UP
					ev.position = Review._finger(m, at)
					ev.pressed = down
					Input.parse_input_event(ev)
					await _wait(m, 1)

## Plays along until the guide is over (or stands at `till`). What was seen: {"steps": {}, "keys": {}}.
static func _drive(m: Node, till := "", events := true) -> Dictionary:
	var seen := {"steps": {}, "keys": {}, "saved": false, "turned": false}
	var t0 := Luck.ms()
	var last := ""
	var since := 0
	var quiet := 0
	var told := 0
	_over.clear()
	while Luck.ms() - t0 < (1500000 if _strip != "" else 420000):
		await _wait(m, 2)
		var ui: UI = m.ui
		var t: Tutor = ui.tutor
		var g: Game = m.game
		if not t.on:
			break
		var s := t.name_now()
		if _strip != "":   # (pictures: nothing is drawn while there is only waiting, so the waiting is short)
			RenderingServer.render_loop_enabled = not t.hint.is_empty() or t._rest > 0.0
		Engine.time_scale = 10.0 if s in ["fell", "clear"] or t.hint.is_empty() else 2.0   # (the builders' and woodcutters' work goes by faster; the guide keeps the clock on the wall)
		if not seen["steps"].has(s) or Luck.ms() > told + 5000:
			told = Luck.ms()
			if m.arg("tell") != "" or OS.get_cmdline_user_args().has("--tell"):
				print("  %4.1f s  %s  key '%s' t %.1f idle %.1f rest %.1f away %s chip %s%s wants '%s' kayu %d sheet %s placing %s houses %d camps %d pop %d" % [(told - t0) / 1000.0, s, t._key, t._t, t._idle, t._rest, t.away(), g.quest_id(), "!" if g.quest_ok else "", t.chip_wants(), int(g.res["kayu"]), ui.sheet.visible, str(ui.placing.get("id", "")), g.count("rumah"), g.count("balak"), g.pop])
		seen["steps"][s] = true
		if s == till:
			break
		if events and s == "clear" and not seen["saved"] and t._key == "tut_clear":
			seen["saved"] = true
			ui.close_sheet()
			await _save_load(m)
			continue
		if t._box == null or t.hint.is_empty():
			last = ""
			continue
		_look(m)
		var key := t._key
		if key != last:
			last = key
			since = Luck.ms()
			quiet = 0
			continue
		if events and s == "sawah" and not seen["turned"] and Luck.ms() - since > 300:
			seen["turned"] = true
			await _turn(m)
			last = ""
			continue
		if Luck.ms() - since < 700 + quiet:   # the player looks first
			continue
		if not seen["keys"].has(key):
			seen["keys"][key] = true
			if _strip != "":
				if t.hint["kind"] in ["drag", "slide", "pinch", "wheel"] or s == "tap":
					t.hand.fresh()
					for k in 6:
						await _secs(m, 0.3)
						await _picture(m, "%s_%d" % [s, k])
				else:
					t.hand.clock = 0.62   # (the press)
					await _wait(m, 1)
					await _picture(m, key.replace(" ", "_") if L.T.has(key) else "tab")
		await _act(m)
		quiet += 500
		since = Luck.ms()
	return seen

## The kampung is saved in the middle and read again: the guide goes on where it was.
static func _save_load(m: Node) -> void:
	var g: Game = m.game
	var at: String = m.ui.tutor.name_now()
	m.ui.cancel_place()   # (the player puts the tool down, and leaves)
	var text := g.save_game()
	var d: Variant = JSON.parse_string(text)
	if text == "" or typeof(d) != TYPE_DICTIONARY or str(d.get("guide", "")) != at:
		_fail("the save does not say where the guide stands (%s)" % at)
	g.guide = ""
	for o in g.blds.duplicate():   # (the kampung is put away, as when the game is left)
		if o.node != null:
			o.node.queue_free()
	g.blds.clear()
	g.occ.clear()
	g.agents.clear_all()
	g.agents.folk.clear()
	if not g.load_game():
		_fail("the save could not be read again")
	m.ui.rebuild()
	await _wait(m, 6)
	if not m.ui.tutor.on or m.ui.tutor.name_now() != at:
		_fail("after save and load the guide is at '%s' (on %s), not at '%s'" % [m.ui.tutor.name_now(), m.ui.tutor.on, at])
	print("GUIDE saved and read again at '%s'" % at)

## The screen is turned on its side and back: the guide is still there, at the same step, on the screen.
static func _turn(m: Node) -> void:
	var size: Vector2i = m.get_window().size
	var at: String = m.ui.tutor.name_now()
	for sz: Vector2i in [Vector2i(size.y, size.x), size]:
		m.get_window().size = sz
		await _secs(m, 2.5)
		var t: Tutor = m.ui.tutor
		if not t.on or t.name_now() != at:
			_fail("after a turn of the screen the guide is at '%s' (on %s), not at '%s'" % [t.name_now(), t.on, at])
		elif t._box == null:
			_fail("after a turn of the screen to %s the guide shows nothing at '%s'" % [str(sz), at])
		elif not Rect2(Vector2.ZERO, m.ui._vp).grow(1.0).encloses(t._box.get_global_rect()):
			_fail("after a turn of the screen the words are off it: %s of %s" % [str(t._box.get_global_rect()), str(m.ui._vp)])
		else:
			_look(m)
	print("GUIDE the screen turned and turned back at '%s'" % at)

static func _found(m: Node, site: int, size: Vector2i, lang: int) -> void:
	m.get_window().size = size
	if L.lang != lang:
		L.lang = lang
		m.ui.rebuild()
	await _wait(m, 4)
	m.ui.set_speed(1)
	m.game.settled = false   # (the kampung before is not kept: the shelf has room for a few only)
	if not await m.found(site):
		_fail("no new kampung at place %d" % site)
	await _wait(m, 6)

static func check(m: Node) -> void:
	bad = 0
	_strip = m.arg("strip")
	var only := int(m.arg("only", "-1"))   # pictures: the place
	var till: String = m.arg("till")       # ...and the step to stop at
	if _strip != "":
		DirAccess.make_dir_recursive_absolute(_strip)
		RenderingServer.render_loop_enabled = true
	var lang0 := L.lang
	var size0: Vector2i = m.get_window().size
	var part: String = m.arg("part")
	if m.ui.tutor.allowed():
		_fail("the guide would come in a check's own town")
	# from here on the game is a player's own: saved on this device, begun from the title
	var want_lang := int(m.arg("lang", "1"))
	Loading.args = {"moments": ""}
	Loading.force = 0
	Game.SAVE_OFF = false
	SaveFile.slot = ""
	Prefs.tutor = 0
	Tutor.touch = true
	var ui: UI = m.ui
	var g: Game = m.game
	g.sky.speed = 0.0   # (it stays morning: at night the woodcutters sleep, and how long a run takes depends on the machine)
	if part == "mark":   # marking and laying by a finger alone (ReviewMark)
		await _found(m, maxi(only, 0), size0 if _strip != "" else Vector2i(390, 844), want_lang)
		if _strip != "":
			await ReviewMark.pictures(m, _strip)
		else:
			bad += await ReviewMark.check(m)
		print("GUIDE all well" if bad == 0 else "GUIDE %d wrong" % bad)
		return
	if _strip != "":   # pictures: one whole way at the size and in the language given
		await _found(m, maxi(only, 0), size0, want_lang)
		Tutor.touch = size0.x < 1000
		var seen: Dictionary = await _drive(m, till, false)
		print("GUIDE pictures: %d in %s, steps %s" % [_shot, _strip, str(seen["steps"].keys())])
		print("GUIDE all well" if bad == 0 else "GUIDE %d wrong" % bad)
		return

	# ---- 1. a new kampung on a device that has not seen it: the whole way, upright, in Chinese ----
	await _found(m, 0, Vector2i(390, 844), 0)
	var t: Tutor = m.ui.tutor
	if not t.on or t.name_now() != "look" or g.guide != "look":
		_fail("a new kampung does not begin with the guide (on %s, at '%s')" % [t.on, t.name_now()])
	var t0 := Luck.ms()
	var seen: Dictionary = await _drive(m)
	_whole(m, seen, "upright, 中文", true)
	if not seen["saved"] or not seen["turned"]:
		_fail("save and load (%s) or the turn of the screen (%s) were not tried" % [seen["saved"], seen["turned"]])
	print("GUIDE the whole way in %d s: %s" % [(Luck.ms() - t0) / 1000, " ".join(seen["keys"].keys())])
	if Prefs.tutor != -1 or g.guide != "" or m.ui.tutor.on:
		_fail("at its end the guide is not over (%d, '%s')" % [Prefs.tutor, g.guide])

	# ---- 2. seen before: the next kampung only offers it, and the offer goes by itself ----
	await _found(m, 1, Vector2i(390, 844), 1)
	t = m.ui.tutor
	await _secs(m, 1.0)
	if t.on or t._offer == null or not t._offer.is_visible_in_tree():
		_fail("where it was seen before, a new kampung has no quiet offer (on %s)" % t.on)
	else:
		var r := t._offer.get_global_rect()
		for n in m.ui.root.find_children("*", "BaseButton", true, false):
			var c := n as Control
			if c != t._offer and c.is_visible_in_tree() and c.get_global_rect().intersects(r):
				_fail("the offer lies on " + str(c.get_path()))
		await _picture(m, "offer")
	for k in 140:
		m.ui.tutor.tick(0.1)
	await _wait(m, 3)
	if m.ui.tutor._offer != null or m.ui.tutor.on:
		_fail("the offer does not go away by itself")
	# ...taken: the guide from its beginning; then the cross, for good
	await _found(m, 2, Vector2i(390, 844), 1)
	await _secs(m, 1.0)
	t = m.ui.tutor
	if t._offer == null:
		_fail("no offer the second time")
	else:
		await _tap(m, t._offer.get_global_rect().get_center())
		await _secs(m, 2.5)
	t = m.ui.tutor
	if not t.on or t.name_now() != "look" or t._box == null:
		_fail("a tap on the offer does not begin the guide (on %s)" % t.on)
	else:
		var cross: Control = t._box.find_children("*", "Button", true, false)[0]
		var target0: Vector3 = m.rig.target
		await _tap(m, cross.get_global_rect().get_center())
		await _wait(m, 6)
		t = m.ui.tutor
		if t.on or t._box != null or t.hand != null or Prefs.tutor != -1 or m.game.guide != "":
			_fail("a tap on the cross does not end the guide at once")
		await _secs(m, 2.0)
		m.ui.rebuild()
		await _wait(m, 6)
		if m.ui.tutor.on or m.ui.tutor._box != null:
			_fail("the guide is back after its cross")
		if m.rig.target.distance_to(target0) > 0.01:
			_fail("the tap on the cross went through to the land")

	# ---- 3. the line in the settings brings it back; it steps aside for whatever lies over the land ----
	m.ui.open_settings()
	await _wait(m, 6)
	var line: Button = null
	for n in m.ui.sheet.find_children("*", "Button", true, false):
		if (n as Button).text == L.t("tut_offer"):
			line = n
	if line == null:
		_fail("the settings have no line for the guide")
	else:
		m.ui.sheet_scroll.ensure_control_visible(line)
		await _wait(m, 4)
		await _tap(m, line.get_global_rect().get_center())
		await _secs(m, 2.5)
	t = m.ui.tutor
	if not t.on or t.name_now() != "look" or m.ui.sheet.visible or Prefs.tutor != 0:
		_fail("the line in the settings does not begin the guide (on %s, at '%s')" % [t.on, t.name_now()])
	elif t._box == null:
		_fail("the guide from the settings shows nothing")
	else:
		await _aside(m)
	m.ui.tutor.stop()

	# ---- 4. a small phone, in English, with a mouse wheel; a phone on its side, in Bahasa Melayu ----
	Prefs.tutor = 0
	Tutor.touch = false
	await _found(m, 5, Vector2i(360, 640), 1)
	seen = await _drive(m, "", false)
	_whole(m, seen, "small, English", false)
	if not seen["keys"].has("tut_wheel") or seen["keys"].has("tut_pinch"):
		_fail("with a mouse the guide does not show the wheel")
	Prefs.tutor = 0
	Tutor.touch = true
	await _found(m, 8, Vector2i(844, 390), 2)
	seen = await _drive(m, "", false)
	_whole(m, seen, "on its side, Bahasa Melayu", false)

	# ---- 5. empty stores: what cannot be paid is left out quietly, the rest is shown ----
	Prefs.tutor = 0
	await _found(m, 3, Vector2i(1280, 720), 1)
	m.game.res["kayu"] = 0.0
	seen = await _drive(m, "", false)
	for k: String in ["tut_build", "tut_pick", "tut_spot", "tut_paddy", "tut_house", "tut_road", "tut_clear"]:
		if seen["keys"].has(k):
			_fail("with empty stores the guide still says " + k)
	for k: String in ["tut_look", "tut_pinch", "tut_tap", "tut_end"]:   # (the chip goes on asking for the camp: the tips after it keep quiet too)
		if not seen["keys"].has(k):
			_fail("with empty stores the guide leaves out " + k)
	if m.ui.tutor.on:
		_fail("with empty stores the guide does not come to its end")
	print("GUIDE empty stores: %s" % " ".join(seen["keys"].keys()))

	# ---- 6. every other place: a plot beside the trees is found and the camp stands where the hand showed ----
	for site in Terrain.SITES.size():
		if site in [0, 5, 8]:
			continue
		Prefs.tutor = 0
		await _found(m, site, Vector2i(390, 844) if site % 2 == 0 else Vector2i(1280, 720), site % 3)
		seen = await _drive(m, "fell", false)
		var camp: Game.Bld = m.ui.tutor._camp()
		if camp == null or not seen["keys"].has("tut_spot"):
			_fail("%s: no lumber camp by the guide's way (%s)" % [Terrain.SITES[site]["id"], " ".join(seen["keys"].keys())])
		elif m.game.find_tree(camp).x < 0:
			_fail("%s: the camp the hand placed has no tree within reach" % Terrain.SITES[site]["id"])
		else:
			print("GUIDE %s: the camp stands at %d,%d beside the trees" % [Terrain.SITES[site]["id"], camp.i, camp.j])
		m.ui.tutor.stop()

	# ---- 7. marking trees and laying roads, by everything a finger may do ----
	Prefs.tutor = 0
	await _found(m, 0, Vector2i(390, 844), 1)
	for k in 400:   # (the view is still on its way from where the last kampung was left)
		if not m.rig._has_goal:
			break
		await _wait(m, 1)
	bad += await ReviewMark.check(m)

	# ---- 8. never in a short run, for the automatic player, the test towns or pictures ----
	Prefs.tutor = 0
	t = m.ui.tutor
	m.game.run = Cabaran.make(str(Cabaran.ALL.keys()[0]))
	t.begin()
	if t.on or t._offer_t > 0.0:
		_fail("the guide begins in a short run")
	m.game.run = null
	for a: String in ["bot", "demo", "shot", "play"]:
		Loading.args = {"moments": "", a: "1"}
		t.begin()
		if t.on or t._offer_t > 0.0:
			_fail("the guide begins with --" + a)
	Loading.args = {"moments": ""}
	Prefs.tutor = -1
	m.game.guide = "balak"
	if Tutor.new(m.ui).on:
		_fail("a kampung read on a device that has dismissed the guide shows it again")
	m.game.guide = ""
	Game.SAVE_OFF = true
	Engine.time_scale = 1.0
	L.lang = lang0
	m.get_window().size = size0
	print("GUIDE all well" if bad == 0 else "GUIDE %d wrong" % bad)

## A whole way has been gone: every step, the words of each, the camp and the cleared land.
static func _whole(m: Node, seen: Dictionary, what: String, strict: bool) -> void:
	var g: Game = m.game
	for s: String in Tutor.STEPS:
		if not seen["steps"].has(s):
			_fail("%s: the step '%s' was never reached" % [what, s])
	var keys: Array = ["tut_look", "tut_tap", "tut_build", "tut_pick", "tut_spot", "tut_tick", "tut_claim", "tut_clear", "tut_slide", "tut_done", "tut_paddy", "tut_ok", "tut_house", "tut_road", "tut_lay", "tut_close", "tut_speed", "tut_walk", "tut_end"]
	for k: String in keys:
		if not seen["keys"].has(k):
			_fail("%s: the guide never said '%s'" % [what, k])
	if m.ui.tutor.on:
		_fail("%s: the guide did not come to its end" % what)
	if g.built("balak") < 1:
		_fail("%s: no lumber camp stands at the end" % what)
	if int(g.stats.get("opened", 0)) < 1:
		_fail("%s: no land was cleared" % what)
	if g.count("sawah") < 1 or g.count("rumah") < 2 or g.count("jalan") < 1:
		_fail("%s: paddy %d, houses %d, path %d at the end" % [what, g.count("sawah"), g.count("rumah"), g.count("jalan")])
	if strict and g.quest < 3:
		_fail("%s: the chip is only at task %d" % [what, g.quest])
	print("GUIDE %s (%s): camp %d, land opened %d, task %d" % [what, Terrain.SITES[Terrain.site_id]["id"], g.built("balak"), int(g.stats.get("opened", 0)), g.quest])

## With a hint on the screen: a page, the stores, a message at the top, walk mode, a feast's dark bars, another language.
static func _aside(m: Node) -> void:
	var ui: UI = m.ui
	for e: Array in [["a page", func() -> void: ui.show_card("Head", "Body"), ui.close_card], ["the stores", ui.open_stores, ui.close_pop],
			["the settings", ui.open_settings, ui.close_sheet], ["a villager's card", func() -> void: m.walk.open(m.game.agents.folk[0]), m.walk.close],
			["a feast's dark bars", func() -> void: ui.letterbox(30.0), ui.letterbox_off], ["the hidden interface", func() -> void: ui.set_hidden(true), func() -> void: ui.set_hidden(false)]]:
		(e[1] as Callable).call()
		await _wait(m, 6)
		if ui.tutor._box != null or ui.tutor.hand != null:
			_fail("the guide lies over " + str(e[0]))
		(e[2] as Callable).call()
		await _secs(m, 1.0)
		if not ui.tutor.on:
			_fail("the guide is gone after " + str(e[0]))
	await _secs(m, 1.5)
	if ui.tutor._box == null:
		_fail("the guide does not come back after what lay over the land")
		return
	# a message at the top: the words keep clear of it
	_over.clear()
	ui.notes.news(L.t("boats_hint"), 1)
	for k in 40:
		await _secs(m, 0.1)
		if ui.tutor._box != null and not ui.tutor.hint.is_empty():
			_look(m)
	ui.notes.clear()
	# another language: the same step, in its words
	for lang: int in [0, 2, 1]:
		L.lang = lang
		ui.rebuild()
		await _secs(m, 1.6)
		var t: Tutor = ui.tutor
		var said := ""
		if t._box != null:
			said = (t._box.find_children("*", "Label", true, false)[0] as Label).text
		if not t.on or said == "" or (L.T.has(t._key) and said != L.t(t._key)):
			_fail("in language %d the guide says '%s' at '%s'" % [lang, said, t.name_now()])
	print("GUIDE steps aside and comes back; three languages")
