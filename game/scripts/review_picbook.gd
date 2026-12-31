class_name ReviewPicbook
extends RefCounted
## --check=picbook (on --demo=town): the kampung's book is one to look at.
##   the words    every card and every treasure has one short sentence, in all three languages, within its length;
##   the pictures every card, treasure and tale can be drawn, and one that is out of sight is let go again;
##   the pages    on a phone upright and sideways, a large screen and a nearly square one: nine subjects, one open, tiles that
##                lie beside each other, shadows only for the next few and no "?"; the subject is remembered;
##   the card     every one fits without sliding, picture, name, sentence; "more" unfolds the rest; arrows and a finger
##                lead on; "show me" goes there; the dot of a new one goes; the card is there after a turn of the screen;
##   the edge     no chip or note lies over an open sheet;
##   the lines    Chinese is broken where the line is full, not in the middle of a foreign name;
##   old saves    what was found stays found and is not called new.
## With --strip=<folder> (and a screen): pictures of the pages and cards at the window's size, in --lang.

const SIZES: Array[Vector2i] = [Vector2i(390, 844), Vector2i(844, 390), Vector2i(1280, 720), Vector2i(1078, 1172)]

static var bad: PackedStringArray = []

static func _ok(yes: bool, what: String) -> void:
	print("PICBOOK %s %s" % ["ok  " if yes else "BAD ", what])
	if not yes:
		bad.append(what)

static func _wait(m: Node, n: int) -> void:
	for k in n:
		await m.get_tree().process_frame

static func _with(on: Node, meta: String) -> Array[Control]:
	var out: Array[Control] = []
	for c: Control in on.find_children("*", "Control", true, false):
		if c.has_meta(meta) and c.is_visible_in_tree() and not c.is_queued_for_deletion():
			out.append(c)
	return out

## Half of every subject is found, two of them are new.
static func _some(g: Game) -> void:
	var st: Story = g.story
	st.quiet = true
	st.seen = {}
	st.unread = {}
	for grp: String in Cards.GROUPS:
		var ids := Cards.ids(grp)
		for k in ids.size():
			if k % 2 == 0:
				st.seen[ids[k]] = 1
	st.quiet = false
	st.unread["satay"] = true
	st.unread["harimau"] = true
	st.seen["satay"] = 1
	st.seen["harimau"] = 1
	for id: String in ["porcelain", "cloth", "fan"]:
		st.goods[id] = 2
	for e: Array in [["durian", 2, 2], ["wayang", 3, 3], ["pikat", 4, 1]]:
		g.fest.threads.seen[e[0]] = [e[1], e[2]]

static func _words() -> void:
	var wrong := PackedStringArray()
	var longest := [0, 0, 0]
	for l: Array in [[CardLines.FEAST.keys(), func(id: String, n: int) -> String: return CardLines.FEAST[id][n], func(id: String, n: int) -> String: return FestCard.ABOUT[id][n]],
			[Cards.CARDS.keys(), CardLines.of, Cards.body], [Story.GOODS.keys(), CardLines.good, func(id: String, n: int) -> String: return Story.GOODS[id]["body"][n]]]:
		for id: String in l[0]:
			for lang in 3:
				var s: String = (l[1] as Callable).call(id, lang)
				var n := s.length() if lang == 0 else s.split(" ", false).size()
				longest[lang] = maxi(longest[lang], n)
				if n == 0 or n > (CardLines.ZH_MAX if lang == 0 else CardLines.WORDS_MAX) or s.contains("\n") or not s[-1] in "。！.!":
					wrong.append("%s in %s: %d “%s”" % [id, L.NAMES[lang], n, s])
				if str((l[2] as Callable).call(id, lang)).length() <= s.length():
					wrong.append("%s in %s: the whole text is no longer than its sentence" % [id, L.NAMES[lang]])
	_ok(wrong.is_empty(), "%d cards, %d treasures and %d feasts have a short sentence in three languages (longest %d signs, %d and %d words) %s" % [Cards.CARDS.size(), Story.GOODS.size(), CardLines.FEAST.size(), longest[0], longest[1], longest[2], wrong])
	# the first sentence of the longer texts
	wrong = []
	var lang0 := L.lang
	for lang in 3:
		L.lang = lang
		for id: String in FestCard.kinds():
			for c: String in ["melayu", "cina", "india", "kadazan", "iban"]:
				var p: Dictionary = CardView.fest_page(id, c)
				if str(p["line"]) == "" or str(p["line"]).length() > str(p["body"]).length() or not (p.has("icon") or p.has("art")):
					wrong.append("%s in %s: “%s”" % [id, L.NAMES[lang], p["line"]])
		for id: String in Threads.TALES:
			var s := CardLines.first(Threads.body(id))
			if s == "" or not Threads.body(id).begins_with(s):
				wrong.append("the tale %s in %s: “%s”" % [id, L.NAMES[lang], s])
	L.lang = lang0
	_ok(wrong.is_empty(), "the feasts and the tales begin with one sentence %s" % wrong)

static func _pictures(m: Node) -> void:
	var pics = Later.of("card_pics")
	var keys: PackedStringArray = PackedStringArray(pics.keys())
	var wrong := PackedStringArray()
	for id: String in Cards.CARDS:
		if not id in keys:
			wrong.append(id + " has none")
	for id: String in Story.GOODS:
		if not "good:" + id in keys:
			wrong.append("the treasure %s has none" % id)
	for id: String in Threads.TALES:
		if not "tale:" + id in keys:
			wrong.append("the tale %s has none" % id)
	for a: String in FestCard.ART.values() + BookCards.FACE.values():
		if not a in keys:
			wrong.append(a + " is asked for and has none")
	var n := 0
	for key in keys:
		var s: Node3D = pics.scene(key)
		if s == null:
			wrong.append(key + " cannot be drawn")
			continue
		var f: Array = pics.fitted(s)
		if s.find_children("*", "MeshInstance3D", true, false).is_empty() or not is_finite(float(f[2])) or float(f[2]) > 12.0:
			wrong.append("%s is empty (%s)" % [key, f[2]])
		(f[1] as Node3D).free()
		n += 1
		if n % 10 == 0:
			await _wait(m, 1)
	_ok(wrong.is_empty(), "%d pictures, one for every card, treasure and tale %s" % [n, wrong])
	# one is held only while it can be seen
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color.RED)
	var f := FileAccess.open("user://picbook.pic", FileAccess.WRITE)
	f.store_buffer(img.save_webp_to_buffer(true, 0.8))
	f.close()
	var sc := ScrollContainer.new()
	sc.size = Vector2(200, 200)
	var v := VBoxContainer.new()
	sc.add_child(v)
	var all: Array[CardPic] = []
	for k in 20:
		var p := CardArt.rect(m.ui, "x", 100.0)
		p.path = "user://picbook.pic"
		v.add_child(p)
		all.append(p)
	m.ui.root.add_child(sc)
	await _wait(m, 30)
	var held := func() -> int: return all.reduce(func(a: int, p: CardPic) -> int: return a + int(p.texture != null), 0)
	var top: int = held.call()
	var first := all[0].texture != null
	sc.scroll_vertical = 100000
	await _wait(m, 30)
	_ok(first and top <= 4 and all[0].texture == null and all[-1].texture != null and held.call() <= 4, "of 20 pictures in a list %d are held, after a slide %d others" % [top, held.call()])
	sc.free()
	DirAccess.remove_absolute("user://picbook.pic")

## What is drawn over the open sheet and does not belong there. (What people say and do is on a layer of its own below: Walk.)
static func over(ui: UI) -> PackedStringArray:
	var out := PackedStringArray()
	var r := ui.sheet.get_global_rect()
	var later: Array[Node] = []
	for c: Node in ui.hud.get_children().slice(ui.sheet.get_index() + 1):
		later.append(c)
	for c: Node in ui.root.get_children().slice(ui.hud.get_index() + 1):
		later.append(c)
	while not later.is_empty():
		var c: Node = later.pop_back()
		if c is CanvasItem and not (c as CanvasItem).is_visible_in_tree():
			continue
		if (c is PanelContainer or c is Label or c is Button or c is TextureRect) and (c as CanvasItem).modulate.a > 0.01 and (c as Control).get_global_rect().grow(-1.0).intersects(r):
			out.append("%s %s" % [c.name, ReviewMenus._word(c)])
		else:
			later.append_array(c.get_children())
	return out

static func check(m: Node) -> void:
	var ui: UI = m.ui
	var g: Game = m.game
	bad = []
	if m.arg("strip") != "":
		await _strip(m)
		return
	var size0: Vector2i = m.get_window().size
	var lang0 := L.lang
	Prefs.auto_cam = false
	g.sky.speed = 0.0
	g.peace = true
	ui.set_speed(1)
	ui._leave_title()
	_words()
	await _pictures(m)
	_some(g)
	await _pages(m)
	await _card(m)
	await _edge(m)
	_lines(m)
	_saves(g)
	ui.close_card()
	ui.close_sheet()
	L.lang = lang0
	m.get_window().size = size0
	ui.rebuild()
	print("PICBOOK all well" if bad.is_empty() else "PICBOOK %d wrong" % bad.size())

# ---------- the pages and every card ----------

static func _pages(m: Node) -> void:
	var ui: UI = m.ui
	for size in SIZES:
		m.get_window().size = size
		ui.notch_side = Vector2(48, 24) if size.x == 844 else Vector2.ZERO
		for lang in 3:
			L.lang = lang
			ui.rebuild()
			await _wait(m, 4)
			var at := "%dx%d in %s" % [size.x, size.y, L.NAMES[lang]]
			var from := bad.size()
			var most := 0
			var tallest := 0.0
			for grp: String in BookCards.subjects(ui):
				Prefs.book_page = grp
				ui.book.open("cards")
				await _wait(m, 4)
				_page(ui, "%s, %s" % [at, grp])
				most = maxi(most, _with(ui.sheet, "tile").size())
			for t: String in ["goods", "finds"]:
				ui.book.open(t)
				await _wait(m, 4)
				_page(ui, "%s, %s" % [at, t])
			ui.close_sheet()
			# every card at once, page by page
			var ids := PackedStringArray(Cards.CARDS.keys())
			CardView.show_cards(ui, ids)
			for id in ids:
				await _wait(m, 2)
				tallest = maxf(tallest, _one(ui, at, id))
				CardView.step(ui, 1)
			ui.close_card()
			await _wait(m, 2)
			_say(from, "%s: ten subjects with at most %d tiles; %d cards fit without sliding (the tallest fills %d%% of the screen)" % [at, most, ids.size(), int(tallest * 100.0)])
	ui.notch_side = Vector2.ZERO

static func _say(from: int, what: String) -> void:
	print("PICBOOK %s %s %s" % ["ok  " if bad.size() == from else "BAD ", what, bad.slice(from, from + 6)])

static func _page(ui: UI, at: String) -> void:
	var vp := ui.root.get_viewport_rect().size
	if not Rect2(Vector2.ZERO, vp).encloses(ui.sheet.get_global_rect()):
		bad.append(at + ": the sheet is cut off")
	for t in ReviewMenus.inside(ui.sheet, ui.sheet.get_global_rect()):
		bad.append(at + ": " + t)
	if ReviewMenus._said(ui.sheet).contains("？") or ReviewMenus._said(ui.sheet).contains("?"):
		bad.append(at + ": a question mark")
	var tiles := _with(ui.sheet, "tile")
	if tiles.is_empty():
		bad.append(at + ": no tiles")
	for i in tiles.size():
		for j in range(i + 1, tiles.size()):
			if tiles[i].get_global_rect().grow(-0.5).intersects(tiles[j].get_global_rect()):
				bad.append("%s: %s lies over %s" % [at, tiles[i].get_meta("tile"), tiles[j].get_meta("tile")])
	var shades := tiles.filter(func(c: Control) -> bool: return c.get_meta("shade"))
	if shades.size() > (3 * Finds.PAGES.size() if BookUI.tab == "finds" else 5):
		bad.append("%s: %d shadows" % [at, shades.size()])
	for o in over(ui):
		bad.append("%s: over the sheet lies %s" % [at, o])

static func _one(ui: UI, at: String, id: String) -> float:
	var r := ui._card_pan.get_global_rect()
	var vp := ui.root.get_viewport_rect().size
	at = "%s, the card %s" % [at, id]
	if not Rect2(Vector2.ZERO, vp).grow(-4.0).encloses(r):
		bad.append("%s is cut off: %s of %s" % [at, r, vp])
	for t in ReviewMenus.inside(ui._card_pan, r):
		bad.append(at + ": " + t)
	var sc := ui._card_box.get_parent() as ScrollContainer
	if ui._card_box.get_combined_minimum_size().y > sc.size.y + 1.0:
		bad.append("%s slides: %d in %d" % [at, ui._card_box.get_combined_minimum_size().y, sc.size.y])
	var pic := _with(ui._card_box, "pic")
	var line := _with(ui._card_box, "line")
	if pic.size() != 1 or pic[0].size.x < 120.0:
		bad.append("%s: its picture is %s" % [at, pic[0].size if pic.size() == 1 else "not there"])
	if line.size() != 1 or L.soft(CardLines.of(id, L.lang)) != (line[0] as Label).text:
		bad.append(at + ": not its sentence")
	elif pic.size() == 1 and pic[0].get_global_rect().intersects(line[0].get_global_rect()):
		bad.append(at + ": the sentence lies over the picture")
	for l: Label in ui._card_box.find_children("*", "Label", true, false):
		if l.text == Cards.body(id, L.lang) and l.is_visible_in_tree():
			bad.append(at + ": the whole text is there at once")
	return r.size.y / vp.y

# ---------- a card in the hand ----------

static func _press(ui: UI, meta: String, value: Variant = null) -> bool:
	for c: Control in _with(ui._card_pan, meta):
		if c is Button and (value == null or c.get_meta(meta) == value):
			(c as Button).pressed.emit()
			return true
	return false

static func _drag(m: Node, a: Vector2, b: Vector2) -> void:
	for e: Array in [[a, true], [b, false]]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = Review._finger(m, e[0])
		ev.global_position = ev.position
		ev.pressed = e[1]
		Input.parse_input_event(ev)
		await _wait(m, 2)

static func _card(m: Node) -> void:
	var ui: UI = m.ui
	var g: Game = m.game
	m.get_window().size = SIZES[0]
	L.lang = 1
	ui.rebuild()
	await _wait(m, 4)
	_some(g)   # (all of them have been looked at by now)
	Prefs.book_page = "food"
	ui.book.open("cards")
	await _wait(m, 4)
	var dots := _with(ui.sheet_body, "dot").size()
	var tile: Control = null
	for c in _with(ui.sheet_body, "tile"):
		if c.get_meta("tile") == "satay":
			tile = c
	ui.sheet_scroll.ensure_control_visible(tile)
	ui._own_list().ensure_control_visible(tile)
	await _wait(m, 2)
	var at := tile.get_global_rect().get_center()
	var marked := not _with(tile, "dot").is_empty()
	await _drag(m, at, at)
	await _wait(m, 2)
	var opened: bool = ui.card_open() and (_with(ui._card_pan, "line")[0] as Label).text == CardLines.of("satay", 1)
	await _wait(m, 40)
	_ok(opened and marked and not g.story.unread.has("satay") and _with(tile, "dot").is_empty(), "a tap on a tile opens its card, and its dot goes (dots on the page: %d, then %d)" % [dots, _with(ui.sheet_body, "dot").size()])
	# on and back
	var have := PackedStringArray(Array(Cards.ids("food")).filter(func(id: String) -> bool: return g.story.seen.has(id)))
	var k := have.find("satay")
	_press(ui, "step", 1)
	await _wait(m, 3)
	var on: String = (_with(ui._card_pan, "line")[0] as Label).text
	var mid := _with(ui._card_pan, "pic")[0].get_global_rect().get_center()
	await _drag(m, mid + Vector2(-70, 0), mid + Vector2(70, 6))   # a finger to the right: the one before
	await _wait(m, 3)
	var back: String = (_with(ui._card_pan, "line")[0] as Label).text
	await _drag(m, mid + Vector2(70, 0), mid + Vector2(-70, 6))
	await _wait(m, 3)
	var again: String = (_with(ui._card_pan, "line")[0] as Label).text
	_ok(on == CardLines.of(have[(k + 1) % have.size()], 1) and back == CardLines.of("satay", 1) and again == on, "the arrow and a finger drawn sideways turn to the next and back")
	# more, and the screen turned
	var id: String = have[(k + 1) % have.size()]
	_press(ui, "more")
	await _wait(m, 3)
	var full := func() -> bool: return ui.card_open() and Array(ui._card_box.find_children("*", "Label", true, false)).any(func(l: Label) -> bool: return l.text == Cards.body(id, 1) and l.is_visible_in_tree())
	var unfolded: bool = full.call() and _with(ui._card_pan, "line").is_empty()
	await ReviewMenus._turn(m)
	_ok(unfolded and full.call() and Rect2(Vector2.ZERO, ui.root.get_viewport_rect().size).encloses(ui._card_pan.get_global_rect()), "'more' unfolds the whole text, and it is still there after the screen has turned")
	ui.close_card()
	# show me
	m.get_window().size = SIZES[0]
	await _wait(m, 6)
	var house: Game.Bld = null
	for b: Game.Bld in g.blds:
		if g.stands(b) and Cards.has(b.id) and b.id != "istana" and not D.is_decor(b.id):
			house = b
			break
	CardView.show_cards(ui, PackedStringArray([house.id]))
	await _wait(m, 3)
	var first: Game.Bld = g.find(house.id)
	m.rig.focus(first.center() + Vector3(9, 0, 9))
	var went := _press(ui, "see")
	await _wait(m, 240)
	var off := Vector2(m.rig.target.x - first.center().x, m.rig.target.z - first.center().z).length()
	_ok(went and not ui.card_open() and not ui.sheet.visible and off < 3.0, "'show me' takes the camera to the %s (%.1f off)" % [house.id, off])
	CardView.show_cards(ui, PackedStringArray(["ledang"]))
	await _wait(m, 3)
	_ok(_with(ui._card_pan, "see").is_empty(), "a legend stands nowhere: no 'show me'")
	ui.close_card()
	# the subject is remembered
	Prefs.book_page = "wildlife"
	Prefs.save_all()
	Prefs.book_page = "building"
	Prefs.load_all()
	L.lang = 1
	ui.rebuild()
	ui.book.open("cards")
	await _wait(m, 4)
	_ok(Prefs.book_page == "wildlife" and L.t("cg_wildlife") in ReviewMenus._said(ui.sheet_body), "the book opens at the subject that was open last")
	ui.close_sheet()

# ---------- the edge of the screen ----------

static func _edge(m: Node) -> void:
	var ui: UI = m.ui
	var g: Game = m.game
	# a day with everything at the edge: the eve of a feast, a task, an order, the player's own villager
	var day := g.day
	var k := 1
	while str(g.fest.on_day(day + k).get("id", "")) == "" and k < 40:
		k += 1
	g.day = day + k - 1
	g.fest._new_day()
	for size in SIZES:
		m.get_window().size = size
		L.lang = 0
		ui.rebuild()
		await _wait(m, 5)
		var from := bad.size()
		var chips := PackedStringArray()
		for e: Array in [["quest", ui.quest_box], ["feast", ui.fui.box], ["orders", ui.order_box], ["me", ui.me_box], ["story", ui.kui.chip]]:
			if (e[1] as Control).visible:
				chips.append(e[0])
		for w: Array in [["the book", func() -> void: ui.book.open("cards")], ["the chronicle", func() -> void: ui.book.open("log")], ["the settings", ui.open_settings], ["the town", ui.open_town], ["the heroes", ui.open_heroes],
				["the trade", ui.open_trade], ["the calendar", func() -> void: ui.fui.open_year()], ["to build", ui.open_build], ["a building", func() -> void: ui.open_info(g.find("istana"))]]:
			(w[1] as Callable).call()
			await _wait(m, 4)
			for o in over(ui):
				bad.append("%s at %dx%d: over it lies %s" % [w[0], size.x, size.y, o])
			var r := ui.sheet.get_global_rect()
			for c: Control in [ui.quest_box, ui.fui.box, ui.order_box, ui.me_box, ui.kui.chip]:
				if c.is_visible_in_tree() and c.modulate.a > 0.0 and c.get_global_rect().intersects(r):
					bad.append("%s at %dx%d: a piece of %s looks out from under it" % [w[0], size.x, size.y, ReviewMenus._word(c)])
		ui.close_sheet()
		await _wait(m, 2)
		if ui.quest_box.visible and ui.quest_box.modulate.a < 1.0:
			bad.append("the task does not come back when the sheet is closed")
		_say(from, "%dx%d: nothing lies over nine kinds of sheets (at the edge: %s)" % [size.x, size.y, " ".join(chips)])
	g.day = day

# ---------- lines of Chinese ----------

static func _lines(m: Node) -> void:
	var was := L.soften
	L.soften = true
	var wrong := PackedStringArray()
	var mark := char(0x200b)
	for id: String in Cards.CARDS:
		for t: String in [Cards.body(id, 0), Cards.era(id, 0), CardLines.of(id, 0)]:
			var s := L.soft(t)
			if s.replace(mark, "") != t:
				wrong.append(id + ": the text is another")
			if L.soft(s) != s:
				wrong.append(id + ": it is marked twice")
			for k in range(1, s.length() - 1):
				if s[k] == mark and (s[k + 1] in "，。、）；：」" or s[k - 1] in "（「" or (s.unicode_at(k - 1) < 0x2e80 and s.unicode_at(k + 1) < 0x2e80)):
					wrong.append("%s: broken in “%s”" % [id, s.substr(maxi(0, k - 4), 9)])
	var roti := L.soft("印度煎饼（roti canai）是用面粉做的")
	_ok(wrong.is_empty() and roti.contains("（roti canai）" + mark + "是") and roti.contains("印" + mark + "度"), "Chinese may be broken between its signs, never in a foreign name or before a full stop %s" % wrong.slice(0, 5))
	var plain := "Roti canai is torn by hand."
	var l: Label = m.ui.lbl("水和面粉", 18, UI.INK, true)
	m.ui.root.add_child(l)
	_ok(L.soft(plain) == plain and l.text == L.soft("水和面粉") and l.text.contains(mark), "a label of several lines does it by itself, and other languages are left alone")
	l.free()
	L.soften = was

static func _saves(g: Game) -> void:
	var st: Story = g.story
	st.unread["harimau"] = true
	var now: Dictionary = st.save()
	var old := now.duplicate(true)
	old.erase("unread")
	st.load_from(old)
	var fine: bool = st.seen.size() == (now["seen"] as Dictionary).size() and st.unread.is_empty() and st.seen.size() > 40
	st.load_from(now)
	st.seen.erase("durian")
	st.find("durian", "")
	var d: Dictionary = JSON.parse_string(JSON.stringify(st.save()))
	st.load_from(d)
	_ok(fine and st.unread.has("durian") and st.unread.has("harimau"), "an old save keeps its %d cards and calls none of them new; a new one keeps its dots" % (now["seen"] as Dictionary).size())

# ---------- pictures ----------

static func _strip(m: Node) -> void:
	var ui: UI = m.ui
	var g: Game = m.game
	var dir: String = m.arg("strip")
	DirAccess.make_dir_recursive_absolute(dir)
	Prefs.auto_cam = false
	ui._leave_title()
	g.sky.speed = 0.0
	if m.arg("t") != "":
		g.sky.t = float(m.arg("t"))
	_some(g)
	if ui._vp.x > ui._vp.y * 1.6 and ui._vp.y < 500.0:
		ui.notch_side = Vector2(48, 24)
	RenderingServer.render_loop_enabled = false   # (drawn only for the pictures; it needs --fixed-fps)
	await _wait(m, 60)
	var page := func(s: String) -> void:
		Prefs.book_page = s
		ui.book.open("cards")
	var shots: Array = [["food", page.bind("food")], ["building", page.bind("building")], ["people", page.bind("people")], ["tale", page.bind("tale")], ["goods", func() -> void: ui.book.open("goods")],
		["finds", func() -> void: ui.book.open("finds")], ["log", func() -> void: ui.book.open("log")], ["miles", func() -> void: ui.book.open("miles")],
		["card", func() -> void:
			page.call("food")
			CardView.show_cards(ui, PackedStringArray(["satay", "roti_canai", "kuih"]), 1)], ["more", func() -> void: _press(ui, "more")],
		["card_house", func() -> void: ui.open_culture(g.find("rumah"))], ["card_fest", func() -> void: CardView.show_page(ui, CardView.fest_page("duanwu"))],
		["year", func() -> void: ui.fui.open_year()], ["fest", func() -> void: FestCard.open(ui.fui, "gawai")], ["info", func() -> void: ui.open_info(g.find("rumah"))],
		["heroes", ui.open_heroes], ["town", ui.open_town]]
	var only: String = m.arg("only")
	for e: Array in shots:
		if only != "" and not e[0] in only.split(","):
			continue
		if e[0] != "more":
			ui.close_card()
		(e[1] as Callable).call()
		await _wait(m, 60)
		RenderingServer.render_loop_enabled = true
		await _wait(m, 3)
		await RenderingServer.frame_post_draw
		m.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, e[0]])
		RenderingServer.render_loop_enabled = false
	print("PICBOOK pictures in %s: all well" % dir)
