class_name ReviewCalendar
extends RefCounted
## --check=calendar (on --demo=city): the year (FestUI.open_year) and the page behind each of its pictures (FestCard).
##   the words    every kind the calendar can show has a picture, a name, two to four plain sentences and what is to
##                be seen here, in all three languages; a wedding and a funeral in the way of each community;
##   the finger   on a small phone upright and sideways and on a large screen, in each language, every feast is
##                tapped in the calendar: its page opens and no other, fits, and nothing on it is too small; Back and
##                the button lead to the calendar, scrolled as it was; the screen is turned with a page open;
##   the day      what the page says ("in 5 days") is what comes: every feast's own day is gone to, and is that feast;
##   the houses   a wedding, a birth and a funeral stand in the calendar on their day, with a page of their own;
##   not kept     a feast nobody here keeps says what it is waiting for, and is kept once that is there;
##   see it       the button is there while something is to be seen, and only then.

static var bad: PackedStringArray = []

static func _ok(yes: bool, what: String) -> void:
	print("CALENDAR %s %s" % ["ok  " if yes else "BAD ", what])
	if not yes:
		bad.append(what)

static func _frames(m: Node, n: int) -> void:
	for k in n:
		await m.get_tree().process_frame

static func _click(m: Node, at: Vector2) -> void:
	for down: bool in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = Review._finger(m, at)
		ev.global_position = ev.position
		ev.pressed = down
		Input.parse_input_event(ev)
		await _frames(m, 2)

## The picture of a feast in the grid (`line`: its line above the grid).
static func _cell(ui: UI, id: String, line := false) -> Control:
	for c: Control in ui.sheet_body.find_children("*", "PanelContainer", true, false):
		if c.has_meta("fest") and str(c.get_meta("fest")) == id and (c.get_parent() is GridContainer) != line and not c.is_queued_for_deletion():
			return c
	return null

static func _button(ui: UI, meta: String) -> Button:
	for b: Button in ui.sheet_body.find_children("*", "Button", true, false):
		if b.has_meta(meta) and b.is_visible_in_tree() and not b.is_queued_for_deletion():
			return b
	return null

static func _sentences(t: String) -> int:
	var n := 0
	for c in ["。", "！", ". ", "! "]:
		n += t.count(c)
	return n + int(t.ends_with(".") or t.ends_with("!")) + t.count(".'") - t.count("a.s. ")

## A day on which nothing is kept, some way into the kampung's life.
static func _plain(f: Festival) -> int:
	var day := 35
	while not f.on_day(day).is_empty():
		day += 1
	return day

static func _at(m: Node, day: int, hour: float) -> void:
	var g: Game = m.game
	g.fest.stop_all(true)
	g.day = day
	g.sky.t = hour
	g.fest._day = -1
	g.fest._slow = 0.0
	await _frames(m, 3)

static func check(m: Node) -> void:
	var g: Game = m.game
	var ui: UI = m.ui
	var f := g.fest
	var was := [L.lang, m.get_window().size]
	bad = []
	ui.set_speed(0)
	_words()
	g.process_mode = Node.PROCESS_MODE_DISABLED   # (the menus alone: the kampung stands still meanwhile, and this is quick)
	await _fingers(m)
	g.process_mode = Node.PROCESS_MODE_INHERIT
	await _days(m)
	await _houses(m)
	await _unkept(m)
	await _see(m)
	await _chip(m)
	ui.close_sheet()
	f.events.forced = ""
	L.lang = was[0]
	m.get_window().size = was[1]
	ui.rebuild()
	for s in bad:
		print("bad: ", s)
	print("CALENDAR all well" if bad.is_empty() else "CALENDAR %d wrong" % bad.size())

static func _words() -> void:
	var n := 0
	var longest := [0, 0, 0]
	var before := bad.size()
	var ids := FestCard.kinds()
	for k: String in Events.new().next:
		if not ids.has(k):
			bad.append("no page for what can happen in a house: " + k)
	for id in ids:
		for c: String in (Festival.ALL if id in ["wedding", "funeral"] else [""]):
			n += 1
			var said: Array = []
			for lang in 3:
				var t := FestCard.about(id, c, lang)
				var h := FestCard.here(id, lang)
				var name := str(L.T[("ev_" if FestCard.HOUSE.has(id) else "fest_") + id][lang])
				if name == "" or h.length() < 12 or said.has(t):
					bad.append("%s %s: no name, no word of what is seen here, or the same text twice (%s)" % [id, c, L.NAMES[lang]])
				var s := _sentences(t)
				if s < 2 or s > 4:
					bad.append("%s %s has %d sentences in %s" % [id, c, s, L.NAMES[lang]])
				said.append(t)
				longest[lang] = maxi(longest[lang], t.length())
	_ok(bad.size() == before and n == Festival.CAL.size() + 11, "%d pages for %d kinds, each in three languages; the longest %s characters" % [n, ids.size(), longest])

static func _fingers(m: Node) -> void:
	var g: Game = m.game
	var ui: UI = m.ui
	for size: Vector2i in [Vector2i(360, 800), Vector2i(800, 360), Vector2i(1280, 720)]:
		m.get_window().size = size
		for lang in 3:
			L.lang = lang
			ui.rebuild()
			await _frames(m, 4)
			var at := "%dx%d in %s" % [size.x, size.y, L.NAMES[lang]]
			var from := bad.size()
			var px := float(size.x) / ui._vp.x   # points of the screen to a unit of the interface
			var least := 999.0
			var slid := 0
			ui.fui.open_year()
			await _frames(m, 4)
			for e: Dictionary in Festival.CAL:
				var id: String = e["id"]
				var c := _cell(ui, id)
				if c == null:
					bad.append("%s: %s is not in the calendar" % [at, id])
					continue
				ui.sheet_scroll.ensure_control_visible(c)
				await _frames(m, 2)
				var y := ui.sheet_scroll.scroll_vertical
				slid += int(y > 0)
				least = minf(least, minf(c.size.x, c.size.y) * px)
				await _click(m, c.get_global_rect().get_center())
				await _frames(m, 4)
				if ui.sheet_kind != "fest_card" or FestCard.shown != id:
					bad.append("%s: a tap on %s opens %s %s" % [at, id, ui.sheet_kind, FestCard.shown])
					ui.fui.open_year()
					await _frames(m, 4)
					continue
				_fits(ui, "%s: %s" % [at, id])
				var said := ReviewMenus._said(ui.sheet)
				for want: String in [FestCard.title(id), FestCard.about(id), FestCard.here(id)]:
					if want == "" or not want in said:
						bad.append("%s: the page of %s does not say '%s'" % [at, id, want.left(30)])
				var b := _button(ui, "back")
				ui.sheet_scroll.ensure_control_visible(b)
				await _frames(m, 2)
				if not ui.sheet_scroll.get_global_rect().grow(1.0).encloses(b.get_global_rect()):
					bad.append("%s: the way back from %s cannot be brought into view" % [at, id])
				least = minf(least, b.size.y * px)
				if int(e["yd"]) % 2 == 0:
					await _click(m, b.get_global_rect().get_center())
				else:
					m.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)   # Back on a phone
				await _frames(m, 5)
				if ui.sheet_kind != "year" or not ui.sheet.visible:
					bad.append("%s: Back from %s leads to '%s'" % [at, id, ui.sheet_kind])
					ui.fui.open_year()
					await _frames(m, 4)
				elif absi(ui.sheet_scroll.scroll_vertical - y) > 1:
					bad.append("%s: the calendar was at %d and is at %d after %s" % [at, y, ui.sheet_scroll.scroll_vertical, id])
			if least < 43.9:
				bad.append("%s: a target of only %.1f points" % [at, least])
			_ok(bad.size() == from, "%s: %d feasts tapped, read and left again; smallest target %.0f points; %d of them with the calendar scrolled" % [at, Festival.CAL.size(), least, slid])
			for id: String in FestCard.HOUSE:   # (their pages, by whoever they are of)
				for c: String in Festival.ALL:
					FestCard.open(ui.fui, id, c)
					await _frames(m, 4)
					_fits(ui, "%s: %s of %s" % [at, id, c])
			ui.close_sheet()
	# the screen is turned with a page open
	m.get_window().size = Vector2i(360, 800)
	await _frames(m, 6)
	ui.fui.open_year()
	FestCard.open(ui.fui, "kaamatan")
	await ReviewMenus._turn(m)
	_ok(ui.sheet.visible and ui.sheet_kind == "fest_card" and FestCard.about("kaamatan") in ReviewMenus._said(ui.sheet), "a page is still there after the screen has turned")
	m.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames(m, 3)
	m.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames(m, 3)
	_ok(not ui.sheet.visible, "Back once more closes the calendar")

static func _fits(ui: UI, at: String) -> void:
	var vp := ui.root.get_viewport_rect().size
	var r := ui.sheet.get_global_rect()
	if not Rect2(Vector2.ZERO, vp).encloses(r) or r.position.y < ui._top_bottom:
		bad.append("%s is cut off: %s of %s" % [at, r, vp])
	for t in ReviewMenus.inside(ui.sheet, Rect2(r.position, r.size)):
		bad.append(at + ": " + t)
	for l: Label in ui.sheet.find_children("*", "Label", true, false):
		if l.is_visible_in_tree() and l.autowrap_mode != TextServer.AUTOWRAP_OFF and l.get_line_count() > l.get_visible_line_count():
			bad.append("%s: only %d of %d lines are seen of '%s'" % [at, l.get_visible_line_count(), l.get_line_count(), l.text.left(24)])

static func _days(m: Node) -> void:
	var g: Game = m.game
	var f := g.fest
	var day := _plain(f)
	var ui: UI = m.ui
	L.lang = 1
	ui.rebuild()
	var from := bad.size()
	var far := {}
	for e: Dictionary in Festival.CAL:
		await _at(m, day, 0.2)
		var id: String = e["id"]
		var n := FestCard.days_to(f, id)
		FestCard.open(ui.fui, id)
		await _frames(m, 2)
		var word := L.t("fest_in", [n]) if n > 1 else (L.t("fest_tomorrow") if n == 1 else "")
		if n < 0 or not word in ReviewMenus._said(ui.sheet):
			bad.append("%s is said to come in %d days, and the page says %s" % [id, n, ReviewMenus._said(ui.sheet).left(60)])
			continue
		far[id] = n
		await _at(m, day + n, 0.2)
		if str(f.today.get("id", "")) != id or FestCard.days_to(f, id) != 0:
			bad.append("%s was to come in %d days, and then it is '%s'" % [id, n, f.today.get("id", "")])
		if L.t("fest_in", [n]) in ReviewMenus._said(ui.sheet) and n > 1:
			bad.append("the open page of %s still counts the days when the day has come" % id)
	_ok(bad.size() == from and far.size() == Festival.CAL.size(), "the days agree for %d feasts (from day %d: %s)" % [far.size(), day, str(far)])
	# the calendar left open overnight
	await _at(m, day, 0.2)
	ui.fui.open_year()
	await _frames(m, 2)
	var id2 := str(f.next_after(day)[0]["id"])
	await _at(m, day + int(f.next_after(day)[1]), 0.2)
	await _frames(m, 4)
	var top := _cell(ui, id2, true)
	_ok(top != null and FestCard.say("today") in ReviewMenus._said(top), "the open calendar goes on with the day (%s is today)" % id2)

static func _houses(m: Node) -> void:
	var g: Game = m.game
	var f := g.fest
	var day := _plain(f)
	var ui: UI = m.ui
	for e: String in ["wedding:melayu", "wedding:iban", "birth:india", "funeral:cina", "funeral:kadazan"]:
		var kind := e.get_slice(":", 0)
		var c := e.get_slice(":", 1)
		f.events.now = {}
		f.events.forced = e
		await _at(m, day, 0.2)
		ui.fui.open_year()
		await _frames(m, 4)
		var line := _cell(ui, kind, true)
		if line == null:
			_ok(false, "%s stands in the calendar" % e)
			continue
		await _click(m, line.get_global_rect().get_center())
		await _frames(m, 4)
		var said := ReviewMenus._said(ui.sheet)
		_ok(ui.sheet_kind == "fest_card" and FestCard.about(kind, c) in said and FestCard.say("today") in said and L.t("c_" + c) in said, "%s: in the calendar on its day, with a page of its own" % e)
	f.events.forced = ""
	f.events.now = {}
	ui.close_sheet()

static func _unkept(m: Node) -> void:
	var g: Game = m.game
	var f := g.fest
	var day := _plain(f)
	var ui: UI = m.ui
	await _at(m, day, 0.2)
	var n := int(g.comm["iban"])
	g.comm["iban"] = 0
	FestCard.open(ui.fui, "gawai")
	await _frames(m, 2)
	var why := FestCard.why_not(f, Festival.entry("gawai"))
	var before := FestCard.days_to(f, "gawai")
	var said := ReviewMenus._said(ui.sheet)
	g.comm["iban"] = n
	_ok(before == -1 and why != "" and why in said and FestCard.about("gawai") in said and FestCard.days_to(f, "gawai") > 0, "nobody here keeps it: '%s'; and once they live here it comes in %d days" % [why, FestCard.days_to(f, "gawai")])
	var pop := g.pop
	g.pop = 7
	why = FestCard.why_not(f, Festival.entry("founding"))
	_ok("8" in why and not f._kept(Festival.entry("founding")), "a small kampung: '%s'" % why)
	g.pop = pop
	for id: String in ["qingming", "thaipusam", "theemithi"]:
		var b := g.find(Festival.needs_place(id))
		g.blds.erase(b)
		why = FestCard.why_not(f, Festival.entry(id))
		g.blds.append(b)
		_ok(L.t("b_" + b.id) in why and FestCard.why_not(f, Festival.entry(id)) == "", "%s without its place: '%s'" % [id, why])

## The name of the day's feast on the screen: a label that lets the finger through while nothing is going on, a button that goes to the
## scene while there is one. The evenings of the arts and the like are not the feast.
static func _chip(m: Node) -> void:
	var g: Game = m.game
	var f := g.fest
	var ui: UI = m.ui
	var day := _plain(f)
	ui.close_sheet()
	await _at(m, day, 0.2)
	var n := FestCard.days_to(f, "raya")
	var box := ui.fui.box
	var pace := g.sky.speed
	# the hours come from the day's own plan: one with a scene of the feast in it, and one between two scenes or after the last
	await _at(m, day + n, 0.3)
	var on_at := -1.0
	var off_at := -1.0
	for k in 60:
		var h := 0.02 + k * 0.012
		var on := false
		var near := false
		for p: Array in f._plan:
			if p.size() > 6:
				on = on or (h > float(p[0]) + 0.012 and h < float(p[1]) - 0.03)
				near = near or (h > float(p[0]) - 0.012 and h < float(p[1]) + 0.012)
		if on and on_at < 0.0:
			on_at = h
		if not near:
			off_at = h
	_ok(on_at > 0.0 and off_at > 0.0, "the day of Hari Raya has scenes (%.2f) and rests (%.2f)" % [on_at, off_at])
	for e: Array in [["the eve", day + n - 1, 0.3, false], ["a scene", day + n, on_at, true], ["none", day + n, off_at, false]]:
		await _at(m, e[1], e[2])
		if e[0] == "the eve":   # (whatever happens in a house that day has a button of its own)
			f.events.now = {}
			f._plan = f._plan.filter(func(p: Array) -> bool: return p.size() <= 6)
			for a: Festival.Act in f.acts.duplicate():
				if a.own:
					f._close(a)
		g.sky.speed = 0.0
		f._slow = 0.0
		var end := Luck.ms() + FestUI.GAP + 400
		while Luck.ms() < end:
			await m.get_tree().process_frame
		var at := "%s: shown %s, a button %s, %.0f high" % [e[0], box.visible, ui.fui.live, box.size.y]
		var says := (L.t("fest_raya") in ReviewMenus._said(box))
		_ok(box.visible and says and ui.fui.live == e[3] and (box.mouse_filter == Control.MOUSE_FILTER_STOP) == e[3], at)
		_ok(box.size.y >= UI.TOUCH if e[3] else box.size.y < 34.0, "...and of the size of %s" % ("a fingertip" if e[3] else "a small label"))
		var far := Vector3(4, 0, 4)
		m.rig.focus(far, 14.0)
		m.moments.eye.let_go()
		await _frames(m, 3)
		var had := ui.sheet.visible
		if e[3]:
			await _click(m, box.get_global_rect().get_center())
			end = Luck.ms() + 6000
			while Luck.ms() < end:
				await m.get_tree().process_frame
			var off := Vector2(m.rig.target.x, m.rig.target.z).distance_to(Vector2(f.day_scene().where().x, f.day_scene().where().z)) if f.day_scene() != null else 99.0
			_ok(off < 5.0 and m.rig.zoom < 9.0 and not ui.sheet.visible and not had, "a tap goes there: %.1f tiles from the scene, zoom %.1f, no panel in the way" % [off, m.rig.zoom])
		else:
			for c: Node in box.find_children("*", "Control", true, false):
				if (c as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE:
					_ok(false, "the label holds the finger back (%s)" % c.get_class())
	g.sky.speed = pace
	# something else that goes on is not the feast
	await _at(m, day, 0.3)
	f._slow = 0.0
	await _frames(m, 4)
	var a := Festival.Act.new()
	a.mid = Vector3(5, 0, 5)
	f.run(a, "main")
	_ok(f.day_scene() == null and str(f.status()[0]) != "on", "a scene of another kind is not taken for the feast")
	f._close(a)

static func _see(m: Node) -> void:
	var g: Game = m.game
	var f := g.fest
	var day := _plain(f)
	var ui: UI = m.ui
	await _at(m, day, 0.2)
	var n := FestCard.days_to(f, "raya")
	FestCard.open(ui.fui, "raya")
	await _frames(m, 3)
	var early := _button(ui, "see") != null
	await _at(m, day + n, 0.3)
	f._slow = 0.0
	await _frames(m, 6)
	var see := _button(ui, "see")
	_ok(not early and see != null, "'See it' only while there is something to see (Hari Raya, open house)")
	if see != null:
		ui.sheet_scroll.ensure_control_visible(see)
		await _frames(m, 2)
		await _click(m, see.get_global_rect().get_center())
		await _frames(m, 4)
		_ok(ui.sheet_kind == "feast", "'See it' goes to the feast")
	for b: Button in ui.head_box.find_children("*", "Button", true, false):
		b.pressed.emit()
	await _frames(m, 2)
	_ok(ui.card_open() and FestCard.about("raya") in ReviewMenus._said(ui._card_pan), "the feast's own sheet tells the same words")
	ui.close_card()
