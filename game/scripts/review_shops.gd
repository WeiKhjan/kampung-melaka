class_name ReviewShops
extends RefCounted
## --check=shops: what the app shops ask of the game (store/README.md). The licences are in the game, whole and readable
## with its own font; what others put on the scoreboard can be hidden and reported, and a name that the game did not make
## is not shown; a phone held sideways keeps everything clear of its camera hole at the left and at the right; a computer
## can have the whole screen and leave the game without a window frame. Ends with "SHOPS all well".

static func _wait(m: Node, n: int) -> void:
	for k in n:
		await m.get_tree().process_frame

static func _press(on: Node, word: String) -> bool:
	for b: Button in on.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and not b.is_queued_for_deletion() and b.text.begins_with(word):
			b.pressed.emit()
			return true
	return false

static func _said(on: Node) -> String:
	var t := ""
	for l: Label in on.find_children("*", "Label", true, false):
		if not l.is_queued_for_deletion():
			t += l.text + "\n"
	for b: Button in on.find_children("*", "Button", true, false):
		if not b.is_queued_for_deletion():
			t += b.text + "\n"
	return t

static func check(m: Node) -> void:
	var ui: UI = m.ui
	var bad := PackedStringArray()
	var was_lang := L.lang
	var was_size: Vector2i = m.get_window().size
	ui.set_speed(0)

	# ---- the licences, as a player comes to them: Settings, then the line at the bottom
	var face: Font = load("res://assets/fonts/ui.ttf")
	for lang in 3:
		L.lang = lang
		ui.rebuild()
		ui.open_settings()
		await _wait(m, 3)
		var line: Label = null
		for l: Label in ui.sheet_body.find_children("*", "Label", true, false):
			if l.text == About.t("title") and l.has_meta("tap"):
				line = l
		if line == null:
			bad.append("Settings has no way to the licences in " + L.NAMES[lang])
			continue
		for down: bool in [true, false]:
			var ev := InputEventMouseButton.new()
			ev.button_index = MOUSE_BUTTON_LEFT
			ev.pressed = down
			ev.global_position = line.get_global_rect().get_center()
			line.gui_input.emit(ev)
		await _wait(m, 3)
		var said := _said(ui.sheet_body)
		for must: String in ["Juan Linietsky", "THE SOFTWARE IS PROVIDED \"AS IS\"", "SIL OPEN FONT LICENSE", "LXGW", "Natural Earth"]:
			if ui.sheet_kind != "licences" or not must in said:
				bad.append("the licences in %s do not say '%s'" % [L.NAMES[lang], must])
		if not _press(ui.sheet_body, About.t("parts", [Engine.get_copyright_info().size()])):
			bad.append("no way to the engine's parts in " + L.NAMES[lang])
		await _wait(m, 3)
		if not "FreeType" in _said(ui.sheet_body) or not _press(ui.sheet_body, "FTL"):
			bad.append("the engine's parts are not all there in " + L.NAMES[lang])
		await _wait(m, 3)
		if not "FreeType Project" in _said(ui.sheet_body):
			bad.append("a licence does not open in " + L.NAMES[lang])
		ui.close_sheet()
	var all := Engine.get_license_text() + About.parts_text() + About.font_licence() + "".join(Engine.get_license_info().values())
	var lost := ""
	for ch in all:
		if ch.unicode_at(0) > 32 and not face.has_char(ch.unicode_at(0)) and not lost.contains(ch):
			lost += ch
	if lost != "":
		bad.append("characters of the licences that the font has not got: " + lost)
	L.lang = 1
	ui.rebuild()

	# ---- the scoreboard: what others put up
	var c: Cloud = m.cloud
	var was_hidden := c.hidden.duplicate()
	c.hidden = []
	for e: Array in [["Kampung Melati", "Kampung Melati"], ["Kuala Melaka", "Kuala Melaka"], ["浮罗交怡", "浮罗交怡"], ["something rude", "Kampung #7"], ["Kampung rude", "Kampung #7"], ["", "Kampung #7"]]:
		var shown := Story.board_name({"id": 7, "name": e[0]})
		if shown != e[1]:
			bad.append("the board shows '%s' for '%s'" % [shown, e[0]])
	var other := {"id": 7, "name": "Bukit Emas", "score": 10, "parts": {}, "shot": false}
	ui.board_top = [other]
	ui.open_board_entry(other, 1)
	await _wait(m, 3)
	var words := _said(ui.sheet_body)
	if not L.t("board_report") in words or not L.t("board_hide") in words:
		bad.append("an entry of somebody else cannot be reported or hidden")
	elif not _press(ui.sheet_body, L.t("board_hide")) or not c.hidden.has(7):
		bad.append("Hide does not hide")
	await _wait(m, 3)
	if "Bukit Emas" in _said(ui.sheet_body):
		bad.append("a hidden township is still on the board")
	var kept := ConfigFile.new()
	kept.load(Cloud.FILE)
	if not (kept.get_value("board", "hidden", []) as Array).has(7):
		bad.append("what was hidden is forgotten")
	c.board_id = 7
	ui.open_board_entry(other, 1)
	await _wait(m, 3)
	if L.t("board_report") in _said(ui.sheet_body):
		bad.append("one's own entry can be reported")
	c.board_id = 0
	c.hidden = was_hidden
	c._store()
	ui.board_top = []
	ui.close_sheet()

	# ---- a phone held sideways: nothing to read or press lies under the camera hole, in play, with a panel, on a walk
	for size: Vector2i in [Vector2i(844, 390), Vector2i(932, 430), Vector2i(780, 360)]:
		m.get_window().size = size
		ui.notch_side = Vector2(108, 108)
		for lang in 3:
			L.lang = lang
			ui.rebuild()
			for at: Array in [["in play", func() -> void: pass], ["with Settings", ui.open_settings], ["with the build menu", ui.open_build],
					["at the places", func() -> void: ui.show_sites(ui.show_title)], ["at the short runs", func() -> void: ui.rui.show_picker(ui.show_title)],
					["on a walk", func() -> void:
						ui._leave_title()
						for u: Agents.Unit in ui.g.agents.folk:
							if u.work != null and u.node.visible:
								m.walk.open(u)
								m.walk.walk()
								return]]:
				(at[1] as Callable).call()
				await _wait(m, 6)
				var vp := ui.root.get_viewport_rect().size
				var room := Rect2(108, 0, vp.x - 216, vp.y)
				var parts: Array = [ui.top, ui.btn_box, ui.quest_box, ui.bar, ui.sheet, ui.order_box, ui.me_box, ui.watch_box, ui.kui.chip, m.walk.card, m.walk.acts] if ui.title == null else []
				for p: Control in parts:
					if p != null and is_instance_valid(p) and p.is_visible_in_tree() and p.size.x > 1.0 and (p.global_position.x < room.position.x - 1.0 or p.get_global_rect().end.x > room.end.x + 1.0):
						bad.append("%s at %dx%d in %s: %s lies under the camera hole: %d..%d of %d..%d" % [at[0], size.x, size.y, L.NAMES[lang], p.name if p.name != "" else p.get_class(), p.global_position.x, p.get_global_rect().end.x, room.position.x, room.end.x])
				if ui.title == null and ui.top.get_global_rect().intersects(ui.btn_box.get_global_rect()):
					bad.append("%s at %dx%d in %s: the stores and the buttons lie over each other" % [at[0], size.x, size.y, L.NAMES[lang]])
				if ui.title != null:
					for t in ReviewMenus.off_screen(ui.title, room):
						bad.append("%s at %dx%d in %s: %s" % [at[0], size.x, size.y, L.NAMES[lang], t])
				ui.close_sheet()
			m.walk.close()
			await _wait(m, 2)
	ui.notch_side = Vector2.ZERO
	m.get_window().size = was_size

	# ---- a computer: the whole screen, and a way out
	L.lang = 1
	ui.rebuild()
	if Desk.here():
		ui.open_settings()
		await _wait(m, 3)
		var was_full := Prefs.full
		if not _press(ui.sheet_body, Desk.T["full"][1]) or Prefs.full == was_full:
			bad.append("Settings cannot switch the whole screen on")
		var f11 := InputEventKey.new()
		f11.keycode = KEY_F11
		f11.pressed = true
		Input.parse_input_event(f11)
		await _wait(m, 2)
		if Prefs.full != was_full:
			bad.append("F11 does not switch the whole screen off")
		if not Desk.T["quit"][1] in _said(ui.sheet_body):
			bad.append("no way to leave the game without a window frame")
		Prefs.full = was_full
		Prefs.save_all()
	ui.close_sheet()
	L.lang = was_lang
	ui.rebuild()
	for b in bad:
		print("bad: ", b)
	print("SHOPS all well" if bad.is_empty() else "SHOPS %d wrong" % bad.size())
