class_name ReviewMenus
extends RefCounted
## Parts of the review that look inside the menus (called by Review.check_panels).

const LEAST := 40.0       # a button is at least this high and wide, in the units of the interface
const LEAST_CHIP := 38.0  # a face, a chip or a picture that answers a tap (a line of words may be lower: the one about the device)

## What is wrong with the things that lie on `on` (a sheet, a card, a page): sticking out of it sideways, too small for a
## finger, or a word cut in a button. `edge` is what nothing may stick out of. Returns one line for each.
static func inside(on: Control, edge: Rect2) -> PackedStringArray:
	var bad := PackedStringArray()
	var names := {}   # of the buildings, the communities and the heroes: these are read whole, or a player cannot tell two of them apart
	for k: String in L.T:
		if k.begins_with("b_") or k.begins_with("c_") or k.begins_with("h_"):
			names[L.t(k)] = true
	for c: Control in on.find_children("*", "Control", true, false):
		if not c.is_visible_in_tree() or c.is_queued_for_deletion() or c is ScrollBar:
			continue
		var r := c.get_global_rect()
		if r.size.x < 1.0 or r.size.y < 1.0:
			continue
		var word := _word(c)
		if (r.position.x < edge.position.x - 1.0 or r.end.x > edge.end.x + 1.0) and not _slides_sideways(c, on):
			bad.append("%s sticks out: %d..%d of %d..%d" % [word, r.position.x, r.end.x, edge.position.x, edge.end.x])
		var least := LEAST if c is Button else (LEAST_CHIP if c.has_meta("tap") and not c is Label else 0.0)
		if r.size.x < least - 0.5 or r.size.y < least - 0.5:
			bad.append("%s is only %d x %d" % [word, r.size.x, r.size.y])
		if c is Label and (c as Label).text != "" and (c as Label).autowrap_mode == TextServer.AUTOWRAP_OFF and not (c as Label).clip_text and (c as Label).text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING:
			if c.get_minimum_size().x > r.size.x + 1.0:
				bad.append("%s is cut: %d in %d" % [word, c.get_minimum_size().x, r.size.x])
		var room := UI.word_room(c) if c is Button and (c as Button).clip_text else (r.size.x if c is Label and (c as Label).clip_text and names.has((c as Label).text) else INF)
		for line: String in ("" if room == INF else str(c.get("text"))).split("\n", false):
			var need := c.get_theme_font("font").get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, c.get_theme_font_size("font_size")).x
			if need > room + 1.5:
				bad.append("%s is cut: “%s” needs %d and has %d" % [word, line, need, room])
	return bad

static func _slides_sideways(c: Control, on: Control) -> bool:
	var up := c.get_parent()
	while up != null and up != on:
		if up is ScrollContainer and (up as ScrollContainer).horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
			return true
		up = up.get_parent()
	return false

static func _word(c: Control) -> String:
	var t := ""
	if c is Button:
		t = (c as Button).text
	elif c is Label:
		t = (c as Label).text
	if t == "":
		for l: Label in c.find_children("*", "Label", true, false):
			t += l.text + " "
	return "%s “%s”" % [c.get_class(), t.replace("\n", " ").left(28)]

## Buttons that lie outside `room` (the screen without a camera hole and the phone's own bar), unless a list brings them.
static func off_screen(on: Control, room: Rect2) -> PackedStringArray:
	var bad := PackedStringArray()
	for b: Button in on.find_children("*", "Button", true, false):
		if not b.is_visible_in_tree() or b.is_queued_for_deletion():
			continue
		var up := b.get_parent()
		while up != null and not up is ScrollContainer:
			up = up.get_parent()
		var r := b.get_global_rect()
		if up == null and r.size.x > 1.0 and not room.grow(1.0).encloses(r):
			bad.append("%s is off the screen: %s of %s" % [_word(b), r, room])
	return bad

## The ways out of everything and a turn of the screen (part of --check=panels): Escape puts away what lies on top, one thing
## a press; what was open is there again after a turn; the walk's buttons, the hints and the stick keep out from under a page.
static func steps(m: Node, who: Agents.Unit, rec: Dictionary) -> PackedStringArray:
	var ui: UI = m.ui
	var g: Game = m.game
	var w: Walk = m.walk
	var bad := PackedStringArray()
	var up := Vector2i(390, 844)
	m.get_window().size = up
	L.lang = 1
	ui.rebuild()
	ui.set_speed(0)
	await _wait(m, 4)
	# ---- Escape (and Back, which goes the same way), one step a press ----
	var plain := func() -> bool: return not ui.sheet.visible and not ui.card_open() and ui.pop_kind == "" and ui.placing.is_empty() and not ui.hidden and ui.title == null and not ui.rui.modal_open()
	var ends: Array = [["a panel", ui.open_settings], ["the stores", ui.open_stores], ["a card", func() -> void: ui.show_card("Head", "Body")],
		["a building in hand", func() -> void: ui.start_place("rumah")], ["the hidden interface", func() -> void: ui.set_hidden(true)]]
	for e: Array in ends:
		(e[1] as Callable).call()
		await _wait(m, 4)
		if plain.call():
			bad.append("%s did not open" % e[0])
		await _key(m, KEY_ESCAPE)
		if not plain.call():
			bad.append("Escape does not put away " + str(e[0]))
		ui.close_card()
		ui.close_pop()
		ui.cancel_place()
		ui.close_sheet()
		ui.set_hidden(false)
		await _wait(m, 2)
	if ui.tour_cap.visible:
		bad.append("the word about sitting back stays over the bar when the interface is back")
	for e: Array in [["the places", func() -> void: ui.show_sites(ui.show_title)], ["the short runs", func() -> void: ui.rui.show_picker(ui.show_title)], ["the list of kampungs", ui.show_kampungs]]:
		ui.show_title()
		await _wait(m, 2)
		(e[1] as Callable).call()
		await _wait(m, 3)
		var was := ui.title
		await _key(m, KEY_ESCAPE)
		if ui.title == null or ui.title == was or ui.picking or ui.cab_picking:
			bad.append("Escape does not go from %s back to the title" % e[0])
		# turned: the same page of the title, laid out for the other way
		ui.show_title()
		(e[1] as Callable).call()
		await _wait(m, 3)
		var said := _said(ui.title).left(12)   # (its heading: what is on the cards differs between upright and sideways)
		await _turn(m)
		if ui.title == null or _said(ui.title).left(12) != said:
			bad.append("%s: after a turn of the screen another page is there: %s" % [e[0], _said(ui.title) if ui.title != null else "none"])
		m.get_window().size = up
		await _wait(m, 5)
	ui._leave_title()
	# ---- a turn of the screen ----
	for e: Array in [["kampungs", ui.open_kampungs], ["log", ui.open_log], ["licences", func() -> void: About.open(ui, "parts")], ["cloud", func() -> void: ui.open_cloud()], ["feast", func() -> void: ui.fui.open_feast()], ["year", func() -> void: ui.fui.open_year()],
			["memorial", func() -> void: ui.book.open_memorial(rec)], ["board_entry", func() -> void: ui.open_board_entry(ui.board_top[0], 1)], ["life", func() -> void: ui.book.open_life(who)]]:
		(e[1] as Callable).call()
		await _wait(m, 3)
		if e[0] == "cloud":
			ui._cloud_typed = "KMPG7"
		await _turn(m)
		if not ui.sheet.visible or ui.sheet_kind != e[0]:
			bad.append("a turn of the screen closes the panel " + str(e[0]))
		elif e[0] == "cloud" and (ui._cloud_typed != "KMPG7" or not "KMPG-7" in _said(ui.sheet)):
			bad.append("a turn of the screen forgets the letters typed: '%s'" % ui._cloud_typed)
		ui.close_sheet()
	ui.show_card("Head", "Body")
	await _wait(m, 3)
	await _turn(m)
	if not ui.card_open():
		bad.append("a turn of the screen closes a card")
	ui.close_card()
	ui.open_stores()
	await _wait(m, 3)
	await _turn(m)
	if ui.pop_kind != "stores":
		bad.append("a turn of the screen closes the stores")
	ui.close_pop()
	ui.set_hidden(true)
	await _turn(m)
	if not ui.watch_box.is_visible_in_tree():
		bad.append("after a turn of the screen no button brings the hidden interface back")
	ui.set_hidden(false)
	g.run = Cabaran.make(Cabaran.ORDER[0])
	for over: String in ["", "lost"]:
		g.run.over = over
		if over == "":
			ui.show_brief()
		else:
			ui.rui.show_result()
		await _wait(m, 3)
		await _turn(m)
		if not ui.rui.modal_open():
			bad.append("a turn of the screen takes away the card %s a run, and the world stands still" % ("before" if over == "" else "after"))
		ui.rui._close_modal()
	g.run = null
	ui.rebuild()
	# ---- a page over a walk: a second finger and a key do not reach the buttons below it ----
	m.get_window().size = Vector2i(844, 390)
	await _wait(m, 5)
	w.open(who)
	w.walk()
	await _wait(m, 20)
	if w.mode != "walk" or w.acts.get_child_count() == 0:
		bad.append("nobody walks: nothing was tried under a page")
	else:
		var n := [0, 0]
		for b: Node in w.acts.get_children():
			if b is Button:
				(b as Button).pressed.connect(func() -> void: n[0] += 1)
		ui.open_settings()
		await _wait(m, 5)
		var ev := InputEventScreenTouch.new()
		ev.index = 1
		ev.pressed = true
		ev.position = m.get_viewport().get_screen_transform() * (w.acts.get_child(0) as Control).get_global_rect().get_center()
		Input.parse_input_event(ev)
		await _wait(m, 3)
		ev = ev.duplicate()
		ev.pressed = false
		Input.parse_input_event(ev)
		await _key(m, KEY_E)
		if n[0] > 0:
			bad.append("%d presses go through a page to the walk's buttons" % n[0])
		w.meet.shut()
		if not ui.sheet.visible:
			ui.open_settings()
		await _key(m, KEY_ESCAPE)
		if ui.sheet.visible or w.mode != "walk":
			bad.append("Escape with a page open over a walk: the page is %s, the walk '%s'" % ["there" if ui.sheet.visible else "away", w.mode])
	# ---- the one who is walked, and whose page is read, dies ----
	if w.mode != "walk":
		w.open(who)
		w.walk()
	ui.set_speed(1)
	await _wait(m, 6)
	var drawn := [0]
	var draws := func() -> void: drawn[0] += 1 if w.mode == "" else 0
	w.stick.draw.connect(draws)
	g.hayat.die(who, "age")
	await _wait(m, 12)
	w.stick.draw.disconnect(draws)
	if w.mode != "" or drawn[0] == 0:
		bad.append("the one walked has died: the walk is '%s', the stick stays on the screen" % w.mode)
	if not ui.quest_box.visible:
		bad.append("the one walked has died: the task does not come back")
	ui.close_card()
	var u: Agents.Unit = null
	for c in g.agents.folk:
		if c.work != null and g.bonds.can_be_me(c) and not c.gone:
			u = c
	ui.book.open_life(u)
	await _wait(m, 3)
	g.hayat.die(u, "age")
	await _wait(m, 40)
	if ui.sheet_kind == "life":
		for b: Button in ui.sheet_body.find_children("*", "Button", true, false):
			if b.is_visible_in_tree() and b.text in [L.t("me_make"), L.t("follow")]:
				bad.append("the page of one who has died still offers '%s'" % b.text)
	ui.close_card()
	ui.close_sheet()
	# ---- the orders, read while one runs out ----
	ui.open_orders()
	await _wait(m, 3)
	g.orders.open.remove_at(0)
	await _wait(m, 40)
	if ui.sheet_kind == "orders" and ui.sheet_body.get_children().filter(func(c: Node) -> bool: return c is PanelContainer and not c.is_queued_for_deletion()).size() != g.orders.open.size():
		bad.append("an order that has run out stays in the panel")
	ui.close_sheet()
	# ---- the hints of the first minutes wait under a card and the stores ----
	var tutor_was := ui.tutor
	var seen_was := Prefs.tutor
	ui.tutor = Tutor.new(ui, true)
	ui.tutor.step = Tutor.STEPS.find("speed")
	ui.tutor._rest = 0.0
	ui.set_speed(1)
	await _wait(m, 5)
	if ui.tutor._box == null:
		bad.append("no hint is shown: nothing was tried under a card")
	for e: Array in [["a card", func() -> void: ui.show_card("Head", "Body")], ["the stores", ui.open_stores]]:
		(e[1] as Callable).call()
		await _wait(m, 5)
		if ui.tutor._box != null:
			bad.append("a hint lies over " + str(e[0]))
		ui.close_card()
		ui.close_pop()
		await _wait(m, 2)
	ui.tutor._clear()
	ui.tutor = tutor_was
	Prefs.tutor = seen_was
	# ---- a camera hole and the phone's own bar: nothing to press lies under them, or outside ----
	for size: Vector2i in [Vector2i(360, 640), Vector2i(844, 390)]:
		m.get_window().size = size
		ui.notch = Vector2(90, 48) if size.y > size.x else Vector2(40, 40)
		for lang in 3:
			L.lang = lang
			ui.rebuild()
			ui._vp = Vector2.ZERO
			await _wait(m, 4)
			g.run = null
			for e: Array in [["the title", ui.show_title], ["the places", func() -> void: ui.show_sites(ui.show_title)], ["the short runs", func() -> void: ui.rui.show_picker(ui.show_title)],
					["the card before a run", func() -> void:
						ui._leave_title()
						g.run = Cabaran.make(Cabaran.ORDER[0])
						ui.show_brief()],
					["the card after a run", func() -> void:
						ui.rui._close_modal()
						g.run.over = "lost"
						ui.rui.show_result()]]:
				(e[1] as Callable).call()
				await _wait(m, 5)
				var vp := ui.root.get_viewport_rect().size
				var ins := ui._insets(vp)
				var on: Control = ui.title if ui.title != null else ui.rui._modal
				for t in off_screen(on, Rect2(0, ins.x, vp.x, vp.y - ins.x - ins.y)):
					bad.append("%s with a camera hole at %dx%d in %s: %s" % [e[0], size.x, size.y, L.NAMES[lang], t])
			ui.rui._close_modal()
			g.run = null
	ui.notch = Vector2.ZERO
	L.lang = 1
	# ---- a folding phone on its side, nearly square: the bars of the game keep to the screen and off each other ----
	m.get_window().size = Vector2i(1172, 1078)
	ui.rebuild()
	ui._vp = Vector2.ZERO
	ui._leave_title()
	await _wait(m, 4)
	if ui.top.get_global_rect().intersects(ui.btn_box.get_global_rect()):
		bad.append("on a folding phone the figures lie over the buttons at the top")
	ui.start_place("bunga")   # (a decoration: the widest bar)
	await _wait(m, 4)
	if not ui.root.get_viewport_rect().grow(1.0).encloses(ui.place_bar.get_global_rect()):
		bad.append("on a folding phone the bar for placing is off the screen: %s of %s" % [ui.place_bar.get_global_rect(), ui.root.get_viewport_rect().size])
	ui.cancel_place()
	m.get_window().size = up
	ui.rebuild()
	ui._vp = Vector2.ZERO
	ui.set_speed(0)
	await _wait(m, 4)
	# ---- Back itself: with the stores open the game goes on ----
	ui.open_stores()
	await _wait(m, 3)
	for b in bad:   # (told already now: a Back that is not heeded closes the game)
		print("PANELS so far: ", b)
	print("PANELS Back with the stores open (if this is the last line, it has closed the game)")
	m.get_tree().root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait(m, 5)
	if ui.pop_kind != "":
		bad.append("Back does not close the stores")
	ui.close_pop()
	print("PANELS ways out, turns and pages over a walk: %d wrong" % bad.size())
	return bad

static func _wait(m: Node, n: int) -> void:
	for k in n:
		await m.get_tree().process_frame

static func _key(m: Node, code: int) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await _wait(m, 2)

static func _turn(m: Node) -> void:
	var s: Vector2i = m.get_window().size
	m.get_window().size = Vector2i(s.y, s.x)
	await _wait(m, 6)

static func _said(on: Control) -> String:
	var t := ""
	for l: Label in on.find_children("*", "Label", true, false):
		if not l.is_queued_for_deletion():
			t += l.text + "|"
	return t
