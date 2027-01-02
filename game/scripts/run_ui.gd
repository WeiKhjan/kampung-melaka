class_name RunUI
extends RefCounted
## What the interface shows of the short runs (Cabaran): the five challenges as cards, what a run asks before its
## clock starts, the clock and the list of tasks while it runs, and the medal when it ends. Made anew with every
## UI.rebuild(), like FestUI.

const MEDAL_COL := [Color(0, 0, 0, 0), Color("b5713a"), Color("c3cad4"), Color("e6b33c")]
const HURRY := 60.0          # seconds before a medal is lost in which the clock turns red

## Where the title screen goes by itself after a run: "picker" the challenges, "play" straight into the kampung.
static var after := ""

var ui: UI
var g: Game
static var _pick := ""     ## the card that is marked (kept while the interface is made anew)
var _cards := {}
var _back: Callable
var _go: Button
var _clock: Label
var _clock_medal: Control
var _key := ""
var _modal: Control

func _init(u: UI) -> void:
	ui = u
	g = u.g

# ---------- small pieces ----------

## A medal as a coin: 1 bronze, 2 silver, 3 gold; `on` false for one that is still to be won.
func medal(n: int, px := 28, on := true) -> Control:
	var p := PanelContainer.new()
	var col: Color = MEDAL_COL[clampi(n, 1, 3)] if on else Color(UI.TEAK, 0.16)
	p.add_theme_stylebox_override("panel", ui.sbox(col, px / 2, col.darkened(0.4) if on else Color(UI.TEAK, 0.4), maxi(2, px / 14), 0))
	p.custom_minimum_size = Vector2(px, px)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := TextureRect.new()
	s.texture = Glyphs.tex("star", int(px * 0.62), UI.CREAM if on else Color(UI.TEAK, 0.45))
	s.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	s.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.custom_minimum_size = Vector2(px * 0.62, px * 0.62)
	s.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.add_child(s)
	return p

## The three medals of a challenge with the time each asks.
func _times(which: String, size := 15) -> HBoxContainer:
	var h := ui.hbox(10)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	var m := Cabaran.times(which)
	for k in [3, 2, 1]:
		var one := ui.hbox(4)
		one.add_child(medal(k, size + 9))
		one.add_child(ui.lbl(Cabaran.clock(float(m[3 - k])), size, UI.INK))
		h.add_child(one)
	return h

## The picture of a trophy at the look that a medal gives (0: still to be won, shown dim).
func _trophy(id: String, look: int, px: int) -> Control:
	var t := ui.icon("%s~%d" % [id, maxi(look, 1) - 1], px)
	if look == 0:
		t.modulate = Color(0.5, 0.47, 0.45, 0.8)
	return t

static func site_id(which: String) -> String:
	return str(Terrain.SITES[Cabaran.site_of(which)]["id"])

## A card in the middle of the screen that stays until one of its buttons is pressed. Returns the box to fill.
func _open_modal(width := 500.0) -> VBoxContainer:
	if _modal != null and is_instance_valid(_modal):
		_modal.queue_free()
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.03, 0.02, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.root.add_child(dim)
	ui.root.move_child(dim, ui.bubble_layer.get_index())
	_modal = dim
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.add_child(cc)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", ui.sbox(UI.PAPER, UI.R_PANEL + 2, UI.GOLD.darkened(0.15), 4, 14))
	var vs := ui.root.get_viewport_rect().size
	p.custom_minimum_size = Vector2(minf(width, vs.x - 24.0), 0)
	cc.add_child(p)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.scroll_deadzone = 12
	p.add_child(sc)
	var v := ui.vbox(8)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	# as tall as what is in it, up to the screen (it sits in the middle: as much free below as a camera hole takes above)
	var ins := ui._insets(vs)
	var fit := func() -> void:
		if is_instance_valid(sc) and is_instance_valid(v):
			sc.custom_minimum_size.y = minf(v.get_combined_minimum_size().y, vs.y - 60.0 - 2.0 * maxf(ins.x, ins.y))
	v.minimum_size_changed.connect(fit)
	fit.call_deferred()
	return v

func _close_modal() -> void:
	if _modal != null and is_instance_valid(_modal):
		_modal.queue_free()
	_modal = null

## Back on a phone, Escape on a computer: as the card's own button that leaves the run.
func modal_back() -> void:
	if g.run != null and g.run.over != "":
		RunUI.after = "play"
	ui.main.go_home()

## The screen has turned: the card that was up is made again.
func modal_again() -> void:
	if g.run != null and g.run.over != "":
		show_result(true)
	else:
		show_brief()

func modal_open() -> bool:
	return _modal != null and is_instance_valid(_modal)

func _centre(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

# ---------- choosing a challenge ----------

## The five challenges as cards: a row in landscape, a list in portrait. `back` runs when the player changes their mind.
func show_picker(back: Callable) -> void:
	_back = back
	var left := Cabaran.unfinished()
	if _pick == "":
		_pick = left if left != "" else Cabaran.ORDER[0]
		for c: String in Cabaran.ORDER:   # the first one not won yet
			if left == "" and Piala.medal_of(c) == 0:
				_pick = c
				break
	ui._new_title()
	ui.cab_picking = true
	ui._pick_back = back
	var vs := ui.root.get_viewport_rect().size
	var wide := vs.x > vs.y
	ui._pick_wide = wide
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.05, 0.035, 0.03, 0.74)
	ui.title.add_child(shade)
	var pad := MarginContainer.new()
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 16 + int({"left": ui._side.x, "right": ui._side.y}.get(side, 0.0)))
	var ins := ui._insets(vs)
	var room := vs.y - ins.x - ins.y   # what a camera hole and the phone's own bar below leave: the buttons stay above it
	pad.add_theme_constant_override("margin_top", int(ins.x) + 16)
	pad.add_theme_constant_override("margin_bottom", int(ins.y) + 16)
	ui.title.add_child(pad)
	var v := ui.vbox(8)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	pad.add_child(v)
	var hl := _centre(ui.lbl(L.t("cab_pick"), 34, Color("ffe9a8")))
	hl.add_theme_color_override("font_outline_color", Color("4a1810"))
	hl.add_theme_constant_override("outline_size", 12)
	v.add_child(hl)
	var sub := _centre(ui.lbl(L.t("cab_pick_sub"), 17, UI.CREAM, true))
	sub.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.02))
	sub.add_theme_constant_override("outline_size", 6)
	v.add_child(sub)
	var scroll := ScrollContainer.new()
	scroll.scroll_deadzone = 14
	var n := Cabaran.ORDER.size()
	var gap := 12
	var cards: BoxContainer
	var card := Vector2.ZERO
	if wide:
		card = Vector2(clampf((vs.x - 32.0 - gap * (n - 1)) / n, 228.0, 300.0), minf(480.0, room - 256.0))
		cards = ui.hbox(gap)
		cards.alignment = BoxContainer.ALIGNMENT_CENTER
		scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.custom_minimum_size = Vector2(0, card.y)
	else:
		card = Vector2(vs.x - 32.0, clampf((room - 290.0 - gap * (n - 1)) / n, 164.0, 196.0))   # all five without scrolling where they fit
		cards = ui.vbox(gap)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.custom_minimum_size = Vector2(0, minf(card.y * n + gap * (n - 1), room - 290.0))
	cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(scroll)
	scroll.add_child(cards)
	_cards.clear()
	for c: String in Cabaran.ORDER:
		var p := _card(c, card, wide, left)
		cards.add_child(p)
		_cards[c] = p
	# the prize for all five
	var gl := Piala.looks(Cabaran.GRAND)
	var grand := PanelContainer.new()
	grand.add_theme_stylebox_override("panel", ui.sbox(Color(UI.PAPER, 0.94), UI.R_BTN, UI.GOLD if gl > 0 else UI.TEAK, 2, 5))
	grand.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gh := ui.hbox(8)
	grand.add_child(gh)
	gh.add_child(_trophy(Cabaran.GRAND, gl, 44))
	var won := 0
	for c: String in Cabaran.ORDER:
		won += 1 if Piala.medal_of(c) > 0 else 0
	gh.add_child(ui.lbl(L.t("cab_grand", [L.t("b_" + Cabaran.GRAND), won, n]), 16, UI.INK, true))
	(gh.get_child(1) as Control).custom_minimum_size.x = minf(420.0, vs.x - 130.0)
	v.add_child(grand)
	var row := ui.hbox(14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	var bb := ui.ibtn("back", func() -> void: _back.call(), 1, L.t("back"), 26)
	bb.add_theme_font_size_override("font_size", 22)
	bb.custom_minimum_size = Vector2(150, 58)
	row.add_child(bb)
	_go = ui.ibtn("play", func() -> void:
		ui.main.go_run("" if _pick == Cabaran.unfinished() else _pick), 2, L.t("cab_start"), 28)
	_go.add_theme_font_size_override("font_size", 24)
	_go.custom_minimum_size = Vector2(minf(320.0, vs.x - 210.0), 58)
	row.add_child(_go)
	_mark()

func _card(which: String, sz: Vector2, wide: bool, left: String) -> PanelContainer:
	var def: Dictionary = Cabaran.ALL[which]
	var got := Piala.medal_of(which)
	var p := PanelContainer.new()
	p.custom_minimum_size = sz
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	p.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
			if ev.pressed:
				p.set_meta("at", ev.global_position)
			elif p.has_meta("at") and (ev.global_position as Vector2).distance_to(p.get_meta("at")) < 16.0 and _pick != which:   # a tap, not a swipe
				_pick = which
				ui.main.sfx.play("tap")
				_mark())
	var box: BoxContainer = ui.vbox(5) if wide else ui.hbox(10)
	p.add_child(box)
	var pic := TextureRect.new()
	pic.texture = UI.site_picture(site_id(which))
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.custom_minimum_size = Vector2(0, roundf(minf((sz.x - 16.0) * 0.62, sz.y * 0.36))) if wide else Vector2(roundf(sz.x * 0.34), 0)
	pic.clip_contents = true
	box.add_child(pic)
	var prize := PanelContainer.new()
	prize.add_theme_stylebox_override("panel", ui.sbox(Color(UI.PAPER, 0.92) if got > 0 else Color(UI.PAPER2.darkened(0.12), 0.92), UI.R_CHIP, UI.GOLD if got > 0 else UI.TEAK, 2, 2))
	prize.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prize.add_child(_trophy(str(def["trophy"]), got, 76 if wide else 50))
	if not wide:   # on a phone: in the corner of the picture
		pic.add_child(prize)
		prize.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 4)
	var v := ui.vbox(3)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if not wide:
		v.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(v)
	v.add_child(ui.lbl(Cabaran.title(which), 22, UI.MAROON, true))
	v.add_child(ui.lbl(L.t("s_" + site_id(which)) + (" · " + L.t("cab_left") if which == left else ""), 15, UI.JADE, true))
	v.add_child(ui.lbl(L.t("cab_%s_twist" % which), 16, UI.INK, true))
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL if wide else Control.SIZE_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(fill)
	if wide:   # the prize: what it is, and how much of it is won
		var pr := ui.hbox(8)
		pr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		prize.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pr.add_child(prize)
		var pv := ui.vbox(1)
		pv.alignment = BoxContainer.ALIGNMENT_CENTER
		pv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pv.add_child(ui.lbl(L.t("b_" + str(def["trophy"])), 16, UI.MAROON, true))
		pv.add_child(ui.lbl(L.t("cab_looks_n", [got]) if got > 0 else L.t("cab_prize_locked"), 14, UI.JADE if got > 0 else UI.TEAK, true))
		pr.add_child(pv)
		v.add_child(pr)
	var mr := ui.hbox(5)
	mr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k in [1, 2, 3]:
		mr.add_child(medal(k, 26, got >= k))
	mr.add_child(ui.spacer())
	mr.add_child(ui.icon("clock", 20))
	mr.add_child(ui.lbl(Cabaran.clock(float(Piala.best[which])) if Piala.best.has(which) else "–", 17, UI.INK))
	v.add_child(mr)
	return p

func _mark() -> void:
	for c: String in _cards:
		var on: bool = c == _pick
		(_cards[c] as PanelContainer).add_theme_stylebox_override("panel", ui.sbox(UI.PAPER if on else UI.PAPER2, UI.R_PANEL, UI.GOLD if on else UI.TEAK, 6 if on else 3, 8))
		(_cards[c] as Control).modulate = Color.WHITE if on else Color(0.9, 0.88, 0.86)
	if _go != null and is_instance_valid(_go):
		_go.text = L.t("cab_continue" if _pick == Cabaran.unfinished() else "cab_start")

# ---------- before the clock starts ----------

## What this run asks, read with the world standing still; its clock starts with the button.
func show_brief() -> void:
	var r := g.run
	if r == null or r.briefed or r.over != "":
		return
	ui.set_speed(0)
	var vs := ui.root.get_viewport_rect().size
	var low := vs.x > vs.y and vs.y < 900.0   # a phone on its side: the tasks in two columns
	var v := _open_modal(820.0 if low else 520.0)
	var hh := ui.hbox(10)
	v.add_child(hh)
	hh.add_child(_trophy(str(r.def["trophy"]), 3, 84))
	var hv := ui.vbox(2)
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hh.add_child(hv)
	hv.add_child(ui.lbl(Cabaran.title(r.id), 26, UI.MAROON, true))
	hv.add_child(ui.lbl(L.t("s_" + site_id(r.id)), 16, UI.JADE))
	hv.add_child(ui.lbl(L.t("cab_prize", [L.t("b_" + str(r.def["trophy"]))]), 15, UI.TEAK, true))
	var tw := PanelContainer.new()
	tw.add_theme_stylebox_override("panel", ui.sbox(UI.TONE_BG["warn"], UI.R_CHIP, Color(0, 0, 0, 0), 0, 8))
	tw.add_child(ui.lbl(L.t("cab_%s_twist" % r.id) + "\n" + L.t("cab_rules"), 16, UI.TONE_FG["warn"], true))
	v.add_child(tw)
	v.add_child(_task_list(r, UI.INK, 16, 2 if low else 1))
	v.add_child(ui.lbl(L.t("cab_medals"), 15, UI.TEAK, true))
	v.add_child(_times(r.id, 17))
	var row := ui.hbox(12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	var out := ui.ibtn("back", func() -> void: ui.main.go_home(), 1, L.t("back"), 24)
	out.custom_minimum_size = Vector2(130, 56)
	row.add_child(out)
	var ok := ui.ibtn("play", func() -> void:
		r.briefed = true
		_close_modal()
		ui.set_speed(1)
		ui.main.sfx.play("win"), 2, L.t("cab_go"), 28)
	ok.add_theme_font_size_override("font_size", 24)
	ok.custom_minimum_size = Vector2(220, 56)
	row.add_child(ok)

## Every task of the run in order: a tick for what is done, the present one marked.
## `cols` 2 lays them side by side, first half then second, where the screen is wide and low.
func _task_list(r: Cabaran, col: Color, size: int, cols := 1) -> BoxContainer:
	var v := ui.vbox(2)
	var out: BoxContainer = v
	var half := r.tasks.size()
	if cols == 2:
		out = ui.hbox(18)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		out.add_child(v)
		half = ceili(r.tasks.size() * 0.5)
	for k in r.tasks.size():
		if k == half:
			v = ui.vbox(2)
			v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			out.add_child(v)
		var h := ui.hbox(6)
		var done: bool = k < g.quest
		var mark := ui.icon("check" if done else ("right" if k == g.quest else "dot"), size + 2, col != UI.INK)
		mark.modulate = Color(1, 1, 1, 1.0 if done or k == g.quest else 0.5)
		h.add_child(mark)
		var l := ui.lbl(Cabaran.task_text(r.tasks[k]), size, col, true)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.modulate = Color(1, 1, 1, 0.6 if done else 1.0)
		h.add_child(l)
		v.add_child(h)
	return out

# ---------- while it runs ----------

## The quest chip of a run: the medal still to be had and the time left for it, the task, how far it is.
## A tap opens the whole list.
func quest_draw() -> void:
	var r := g.run
	var box := ui.quest_box
	var prog := g.quest_progress()
	var now := r.medal_now()
	var key := "%d|%d|%d|%s|%d|%d|%s" % [g.quest, prog[0], prog[1], str(ui.quest_open), now, L.lang, r.over]
	if key == _key and _clock != null and is_instance_valid(_clock):
		return
	_key = key
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	box.add_theme_stylebox_override("panel", ui.sbox(Color(UI.INK, 0.86), UI.R_BTN, MEDAL_COL[now] if now > 0 else UI.RED, 2, 7))
	var maxw := minf(360.0, ui._vp.x - 16.0)
	box.custom_minimum_size = Vector2(maxw if ui.quest_open else 0.0, UI.TOUCH)
	var v := ui.vbox(3)
	box.add_child(v)
	var h := ui.hbox(UI.GAP)
	v.add_child(h)
	_clock_medal = medal(maxi(now, 1), 28, now > 0)
	h.add_child(_clock_medal)
	_clock = ui.lbl("", 22, UI.GOLD)
	_clock.custom_minimum_size.x = 64.0
	h.add_child(_clock)
	var done := g.quest >= r.tasks.size()
	if not ui.quest_open:
		var what := L.t("cab_done") if done else Cabaran.task_text(r.tasks[g.quest])
		what = what.get_slice(" (", 0).get_slice("（", 0)   # (what is added in brackets stands in the list: a tap opens it)
		h.add_child(ui.lbl_two(what, 17, UI.CREAM, maxw - 148.0 - ui.text_w("%d/%d" % [prog[0], prog[1]], 16)))
	else:
		h.add_child(ui.lbl(Cabaran.title(r.id), 17, UI.CREAM))
		h.add_child(ui.spacer())
	if not done:
		h.add_child(ui.lbl("%d/%d" % [prog[0], prog[1]], 16, UI.GOLD))
	if ui.quest_open:
		v.add_child(_task_list(r, UI.CREAM, 15))
		var foot := ui.hbox(8)
		v.add_child(foot)
		var m := Cabaran.times(r.id)
		for k in [3, 2, 1]:
			foot.add_child(medal(k, 20, now >= k))
			foot.add_child(ui.lbl(Cabaran.clock(float(m[3 - k])), 14, Color(UI.CREAM, 0.85 if now >= k else 0.4)))
	tick()

## Every frame: the clock.
func tick() -> void:
	var r := g.run
	if r == null or _clock == null or not is_instance_valid(_clock):
		return
	var left := r.left()
	var text := Cabaran.clock(left) if r.over == "" else Cabaran.clock(r.t)
	if _clock.text != text:
		_clock.text = text
		_clock.add_theme_color_override("font_color", UI.RED.lightened(0.25) if left < HURRY and r.over == "" else UI.GOLD)
	if r.medal_now() != int(_key.get_slice("|", 4)):   # a medal has just gone by
		ui._dirty = true

# ---------- when it is over ----------

func show_result(turned := false) -> void:
	var r := g.run
	if r == null or r.over == "":
		return
	ui.set_speed(0)
	ui.close_sheet()
	ui.cancel_place()
	if not turned:
		ui.main.sfx.play("win" if r.over == "won" else "alarm")
	var v := _open_modal(470.0)
	var won := r.over == "won"
	v.add_child(_centre(ui.lbl(L.t("cab_won") if won else L.t("cab_lost"), 30, UI.MAROON, true)))
	v.add_child(_centre(ui.lbl(Cabaran.title(r.id), 18, UI.JADE)))
	if won:
		var mh := ui.hbox(12)
		mh.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_child(mh)
		mh.add_child(medal(r.medal, 72))
		var mv := ui.vbox(0)
		mh.add_child(mv)
		mv.add_child(ui.lbl(L.t("cab_medal_%d" % r.medal), 24, UI.INK))
		mv.add_child(ui.lbl(L.t("cab_time", [Cabaran.clock(r.t)]), 19, UI.INK))
		if bool(r.fresh.get("best", false)) and Piala.runs > 1:
			mv.add_child(ui.lbl(L.t("cab_best_new"), 16, UI.TONE_FG["good"]))
		elif Piala.best.has(r.id):
			mv.add_child(ui.lbl(L.t("cab_best", [Cabaran.clock(float(Piala.best[r.id]))]), 16, UI.TEAK))
		for id: String in [str(r.fresh.get("trophy", "")), Cabaran.GRAND if bool(r.fresh.get("grand", false)) else ""]:
			if id == "":
				continue
			var th := ui.hbox(10)
			th.alignment = BoxContainer.ALIGNMENT_CENTER
			var tp := PanelContainer.new()
			tp.add_theme_stylebox_override("panel", ui.sbox(UI.TONE_BG["good"], UI.R_BTN, UI.GOLD, 2, 6))
			tp.add_child(th)
			v.add_child(tp)
			var look := Piala.looks(id)
			th.add_child(_trophy(id, look, 92))
			var opened := bool(r.fresh.get("grand_first" if id == Cabaran.GRAND else "first", look == 1))
			var tl := ui.lbl(L.t("cab_unlocked" if opened else "cab_look", [L.t("b_" + id), L.t("cab_medal_%d" % look)]), 17, UI.TONE_FG["good"], true)
			tl.custom_minimum_size.x = 230.0
			th.add_child(tl)
		if r.medal < 3:
			v.add_child(_centre(ui.lbl(L.t("cab_faster", [L.t("cab_medal_%d" % (r.medal + 1)), Cabaran.clock(float(Cabaran.times(r.id)[2 - r.medal]))]), 15, UI.TEAK, true)))
	else:
		v.add_child(_centre(ui.lbl(L.t("cab_lost_text", [g.quest, r.tasks.size()]), 18, UI.INK, true)))
		if g.quest < r.tasks.size():
			v.add_child(_centre(ui.lbl(L.t("cab_stuck", [Cabaran.task_text(r.tasks[g.quest])]), 16, UI.TEAK, true)))
	var row := ui.flow(10, 8)
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	v.add_child(row)
	var again := ui.ibtn("reset" if Glyphs.has("reset") else "play", func() -> void: ui.main.go_run(r.id), 2, L.t("cab_again"), 24)
	again.custom_minimum_size = Vector2(150, 54)
	row.add_child(again)
	var more := ui.ibtn("quest", func() -> void:
		RunUI.after = "picker"
		ui.main.go_home(), 1, L.t("cab_more"), 24)
	more.custom_minimum_size = Vector2(150, 54)
	row.add_child(more)
	var home := ui.ibtn("home", func() -> void:
		RunUI.after = "play"
		ui.main.go_home(), 0, L.t("cab_home"), 24)
	home.custom_minimum_size = Vector2(150, 54)
	row.add_child(home)
