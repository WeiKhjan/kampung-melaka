class_name KisahUI
extends RefCounted
## What the interface shows of the kampung's story (Kisah): a small chip under the others at the right while a
## chapter waits to be read, the page itself (a few lines, one question, two answers), and "the story now" at the
## head of the book's chronicle, where the chapters told can be read again. Nothing here calls for attention twice.
## Made anew with every UI.rebuild().

var ui: UI
var g: Game
var ks: Kisah
var chip: PanelContainer
var ways: Array[Button] = []      # the two answers of the page that is open (review)
var _key := ""

func _init(u: UI) -> void:
	ui = u
	g = u.g
	ks = g.kisah
	chip = PanelContainer.new()
	chip.visible = false
	ui.hud.add_child(chip)
	ui.hud.move_child(chip, ui.quest_box.get_index())
	ui.tappable(chip, func() -> void:
		ui.main.sfx.play("tap")
		open())

## The chip: under the orders and the player's own villager, only while a page waits.
func layout() -> void:
	var w = ui.main.get("walk")
	chip.visible = ks.waiting() and ui.playing_now() and not (ui.sheet.visible and ui._wide) and (w == null or w.mode == "") and ui.placing.is_empty()
	if not chip.visible:
		return
	var key := "%d|%s|%d" % [ks.ch, ks.ph, L.lang]
	if key != _key:
		_key = key
		for c in chip.get_children():
			chip.remove_child(c)
			c.queue_free()
		chip.add_theme_stylebox_override("panel", ui.sbox(Color(UI.INK, 0.84), UI.R_BTN, UI.GOLD, 2, 7))
		chip.custom_minimum_size = Vector2(0, UI.TOUCH)
		var h := ui.hbox(5)
		chip.add_child(h)
		h.add_child(ui.icon("book", 28, true))
		h.add_child(ui.lbl("%d/%d" % [mini(ks.ch + 1, Kisah.N), Kisah.N], 17, UI.CREAM))
	chip.reset_size()
	var y := ui._top_bottom + 6.0
	for o: Control in [ui.order_box, ui.me_box]:
		if o != null and o.visible:
			y += o.size.y + 6.0
	chip.position = Vector2(ui._vp.x - 8.0 - ui._side.y - chip.size.x, y)

func _faces(c: int) -> Control:
	var h := ui.hbox(6)
	for r: String in Kisah.NEED[c]:
		var u := ks.unit(r)
		if u != null and is_instance_valid(u.node):
			h.add_child(ui.pic(Walk.face_key(u), 46, true))
	return h

func _see_btn(to: Container) -> void:
	if ks.scene_at() == Vector3.INF:
		return
	var b := ui.ibtn("target", func() -> void:
		var p := ks.scene_at()
		if is_instance_valid(ui._card_dim):
			ui._card_dim.queue_free()
		ui.go_see(p, 6.5, ks.scene_at), 1, Kisah.ui("see"), 22)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	to.add_child(b)

## The page that waits: the open chapter with its question, or the last page.
func open() -> void:
	ways.clear()
	if ks.ph == "end":   # read once the player has closed it (not when the screen turns under it)
		ui.show_card(ks.head(Kisah.N - 1), ks.last_page(), Kisah.ui("kept", [ks.end_day]))
		ui.card_page = ["open"]
		ui._card_dim.set_meta("done", func() -> void:
			ks.read = true
			layout())
		layout()
		return
	if ks.ph != "open":
		return
	var c := ks.ch
	ks.read = true
	ui.show_card(ks.head(c), ks.page(c))
	ui.card_page = ["open"]
	var v := ui._card_box
	var dim := ui._card_dim
	var f := _faces(c)
	v.add_child(f)
	v.move_child(f, 0)
	v.add_child(ui.lbl(ks.ask(c), 19, UI.MAROON, true))
	for w in 2:
		var way := w
		var b := ui.btn(L.soft(ks.way_label(c, w)), func() -> void:
			if is_instance_valid(dim):
				dim.queue_free()
			ks.pick(way)
			told(c), 2 if w == 0 else 1, 19)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(0, UI.TOUCH + 12.0)
		v.add_child(b)
		ways.append(b)
	_see_btn(v)

## A chapter that has been answered: what came of it, and what comes next.
func told(c: int) -> void:
	if c >= ks.picks.size():
		return
	var st := ks.status()
	ui.show_card(ks.head(c), ks.after(c), str(st[1]) if ks.ph != "end" else "")
	ui.card_page = ["told", c]
	var f := _faces(c)
	ui._card_box.add_child(f)
	ui._card_box.move_child(f, 0)
	_see_btn(ui._card_box)
	layout()

## A chapter read again from the book: as it was told, with the names of that day.
func reread(c: int) -> void:
	if c >= ks.picks.size():
		return
	var body := ks.page(c)
	if c == Kisah.N - 1 and ks.ph == "end":
		body = "%s\n\n%s" % [ks.fill(Kisah.tx(Kisah.CH[c]["open"]), ks.names_of(c)), ks.last_page()]
	ui.show_card(ks.head(c), body, Kisah.ui("chose", [ks.way_label(c, int(ks.picks[c]))]))
	ui.card_page = ["reread", c]

## The page that was open when the screen turned (UI._reflow): there again.
func again(page: Array) -> void:
	match str(page[0]):
		"open": open()
		"told": told(int(page[1]))
		"reread": reread(int(page[1]))

## At the head of the chronicle: the story now, what comes next, and the chapters told so far.
func book_panel(list: Container) -> void:
	if g.run != null:
		return
	var st := ks.status()
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", ui.sbox(UI.CREAM, UI.R_BTN, Color(UI.GOLD.darkened(0.2), 0.9), 2, 9))
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	list.add_child(p)
	var v := ui.vbox(5)
	p.add_child(v)
	var h := ui.hbox(8)
	v.add_child(h)
	h.add_child(ui.icon("book", 24))
	var t := ui.lbl(str(st[0]), 18, UI.MAROON, true)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	if ks.waiting():
		h.add_child(ui.icon("right", 18))
		ui.tappable(p, open, true)
	var l := ui.lbl(str(st[1]), 15, UI.TEAK, true)
	v.add_child(l)
	if ks.picks.is_empty():
		return
	var fl := ui.flow(6, 6)
	v.add_child(fl)
	for c in ks.picks.size():
		var q := PanelContainer.new()
		q.add_theme_stylebox_override("panel", ui.sbox(UI.PAPER2, UI.R_CHIP, Color(UI.TEAK, 0.5), 1, 6))
		q.mouse_filter = Control.MOUSE_FILTER_PASS
		q.custom_minimum_size = Vector2(0, UI.TOUCH - 6.0)
		q.add_child(ui.lbl("%d · %s" % [c + 1, ks.title(c)], 15, UI.INK))
		fl.add_child(q)
		var n := c
		ui.tappable(q, func() -> void: reread(n), true)
