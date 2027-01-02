class_name Meet
extends RefCounted
## The panel one sees while walking about as a villager: a talk with somebody, or what there is to do at a building.
## What is said comes from Parley and Talk, what can be done from Deeds, what it leads to from Bonds. Walk owns it.

const FAR := 2.6            # further apart than this and the talk is over
const GAP := 6

var w: Walk
var g: Game
var ui: UI
var box: PanelContainer
var kind := ""              # "" shut, "talk", "place"
var m: Agents.Unit          # whom we are talking with
var b: Game.Bld             # where we are
var view := ""              # within a talk: "" what to say, "gift", "errand" (they have asked for something)
var said := ""              # what they said last, or what came of the last deed
var mine := ""              # what the player's villager said
var gains := {}             # goods got by it
var card := ""              # a page found by it
var _from := Vector2.ZERO   # where one stood when the panel of a building opened
var _offer := {}
var _sig := ""
var _t := 0.0
var _speak := 0.0           # seconds for which they still move as if speaking
var _laugh := false
var _room := 0.0            # the height kept for what is said: what stands above and below it stays where it is
var _rows := 0.0            # ...and for what one can say or do
var _grid: GridContainer
var _laid := 0
var _cells: Array = []      # what stood in each place of that: [words, since when]

const SAID_TALK := 118.0    # room for what is said, in a talk and at a building: a longer answer is set in smaller letters
const SAID_PLACE := 50.0
const SIZES := [[18, 16], [17, 15], [16, 15], [15, 14]]

func _init(walk: Walk) -> void:
	w = walk
	g = w.g
	ui = w.ui
	box = PanelContainer.new()
	box.visible = false
	w.root.add_child(box)

func on() -> bool:
	return kind != ""

# ---------- opening and shutting ----------

func open_talk(u: Agents.Unit) -> void:
	shut()
	g.bonds.lapse()
	kind = "talk"
	m = u
	view = ""
	mine = ""
	gains = {}
	card = ""
	_hear(Parley.hello(g, u), false)
	if g.bonds.is_me(w.who):
		var f = g.bonds.take_favour(u)
		if not f.is_empty():
			said += " " + Parley.pick("favour")
			gains = f
	_draw()

func open_place(at: Game.Bld, text := "", got := {}, page := "") -> void:
	shut()
	g.bonds.lapse()
	kind = "place"
	b = at
	_from = w.who.pos
	said = text
	view = "dress" if text == "" and at.id == Later.of("cloth_stall").ID and g.stall.may_choose(at, w.who) else ""   # (at the cloth stall: what there is to put on)
	gains = got
	card = page
	_draw()

func shut() -> void:
	if m != null:
		for u: Agents.Unit in [m, w.who]:
			if u != null and not u.gone:
				u.gr = 0.0
				u.gm = null
				u.chat = ""
	kind = ""
	m = null
	b = null
	_offer = {}
	_sig = ""
	_room = 0.0
	_rows = 0.0
	_cells = []
	box.visible = false

func _hear(text: String, laugh: bool) -> void:
	said = text
	_laugh = laugh
	_speak = 3.5

# ---------- every frame ----------

func tick(dt: float) -> void:
	if kind == "":
		return
	var me := w.who
	if me == null or w.act != "" or w.stick_moved() or ui.sheet.visible:
		shut()
		return
	if kind == "talk":
		if m.gone or not is_instance_valid(m.node) or not m.node.visible or m.director != null or m.pos.distance_to(me.pos) > FAR:
			shut()
			return
		_speak = maxf(0.0, _speak - dt)
		for e: Array in [[m, me], [me, m]]:   # both stay where they are, turned to one another
			var u: Agents.Unit = e[0]
			u.gr = 1.0
			u.gm = e[1]
		m.chat = ("laugh" if _laugh else "talk") if _speak > 0.0 else "listen"
		me.chat = "listen" if _speak > 0.0 else "idle"
	elif not g.blds.has(b) or me.pos.distance_to(_from) > 1.0:
		shut()
		return
	_t -= dt
	if _t <= 0.0:   # what can be done changes with the hour and the stores
		_t = 0.5
		_draw()
	_lay()

func _lay() -> void:
	_laid += 1
	if _laid > 3 and is_instance_valid(_grid):   # (by now its words have found their lines) fewer to choose from: the panel does not shrink under the finger
		_rows = maxf(_rows, _grid.get_combined_minimum_size().y)
		_grid.custom_minimum_size.y = _rows
	var s := w.root.get_viewport_rect().size
	box.visible = not ui.hidden and not w.shy
	box.reset_size()
	var x := s.x - box.size.x - 10.0 - ui._side.y if s.x > s.y * 1.2 else (s.x - box.size.x) * 0.5
	box.position = Vector2(x, s.y - box.size.y - 10.0 - ui._inset_b)

func _wide() -> float:
	var s := w.root.get_viewport_rect().size
	return minf(500.0 if s.x > s.y * 1.2 else 600.0, s.x - 20.0)

# ---------- drawing ----------

func _draw() -> void:
	var rows: Array = _place_rows() if kind == "place" else _talk_rows()
	var dress: Array = g.stall.offers(b, w.who) if kind == "place" and view == "dress" else []
	var sig := "%s|%s|%s|%s|%s|%s|%d|%s" % [kind, view, said, mine, str(gains), card, L.lang, _wide()]
	for r: Array in rows:
		sig += "|%s%s%s" % [r[0], r[1], r[3]]
	sig += str(dress)
	if sig == _sig:
		return
	_sig = sig
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	box.add_theme_stylebox_override("panel", ui.sbox(Color(UI.PAPER, 0.97), UI.R_PANEL, UI.TEAK, 3, 10))
	var wd := _wide() - 26.0
	var col := ui.vbox(GAP)
	col.custom_minimum_size = Vector2(wd, 0)
	box.add_child(col)
	var h := ui.hbox(9)
	col.add_child(h)
	if kind == "place":
		h.add_child(ui.pic("%s%d" % [b.id, b.lvl] if not D.is_decor(b.id) else "%s~%d" % [b.id, b.variant & 15], 48, true))
	else:
		h.add_child(ui.pic(Walk.face_key(m), 48, true))
	var v := ui.vbox(0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	v.add_child(ui.lbl_clip(L.t("b_" + b.id) if kind == "place" else g.agents.name_of(m), 20, UI.MAROON, wd - 120.0))
	if kind == "place":
		var n := int(g.bonds.places.get(b.id, 0))
		if n > 0 and g.bonds.is_me(w.who):
			v.add_child(ui.lbl(L.t("meet_been", [n]), 15, UI.TEAK))
	elif g.bonds.is_me(w.who) and g.bonds.can_know(m):
		v.add_child(hearts(ui, g.bonds.level(m)))
	var x := ui.ibtn("close", shut, 1)
	x.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(x)
	# what is said has a room of its own, as high as it will be: the cross above it and the answers below it stay where they are
	var said_ := ui.vbox(GAP)
	col.add_child(said_)
	var own := "" if mine == "" else "%s: %s" % [g.agents.name_of(w.who), mine]
	var words := said
	if words == "" and kind == "place":
		words = L.t("meet_place" if view != "dress" else "meet_dress")
	if kind != "place" and words != "":
		words = "“%s”" % words
	var more := (GAP + 36.0 if not gains.is_empty() else 0.0) + (GAP + 48.0 if card != "" else 0.0)
	_room = maxf(_room, SAID_PLACE if kind == "place" else SAID_TALK)
	var px: Array = SIZES[-1]
	for e: Array in SIZES:
		if _high(own, e[1], wd) + (GAP if own != "" else 0) + _high(words, e[0], wd) + more <= _room:
			px = e
			break
	_room = maxf(_room, ceilf(_high(own, px[1], wd) + (GAP if own != "" else 0) + _high(words, px[0], wd) + more))
	said_.custom_minimum_size = Vector2(0, _room)
	if own != "":
		said_.add_child(_text(own, px[1], UI.TEAK, wd))
	if words != "":
		said_.add_child(_text(words, px[0], UI.INK, wd))
	if not gains.is_empty():
		var fl := ui.flow(6, 4)
		said_.add_child(fl)
		for r: String in gains:
			fl.add_child(ui.chip(UI.row(r, "+%d" % int(gains[r]), "good")))
	if card != "":
		var id := card
		said_.add_child(_button("book", L.t("meet_page", [Cards.title(id, L.lang)]), func() -> void: show_page(id), 0, wd))
	if not dress.is_empty():
		col.add_child(_sets(dress, wd))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", GAP)
	grid.add_theme_constant_override("v_separation", GAP)
	col.add_child(grid)
	var now := Luck.ms()
	var was := _cells
	_cells = []
	for r: Array in rows:
		var btn := _button(r[0], r[1], r[2], int(r[4]) if r.size() > 4 else 1, (wd - GAP) * 0.5)
		if r[3] != "":   # not now: faded, and a tap says why
			btn.modulate = Color(1, 1, 1, 0.5)
		var k := _cells.size()
		_cells.append([r[1], was[k][1] if k < was.size() and was[k][0] == r[1] else now])
		ActRow.guard(btn, _cells[k][1])   # (other words here than a moment ago: no press yet)
		grid.add_child(btn)
	_grid = grid
	_laid = 0
	grid.custom_minimum_size.y = _rows
	_lay()

## How high some words are, set like this.
func _high(text: String, size: int, wd: float) -> float:
	if text == "":
		return 0.0
	var f: Font = ui.font if ui.font != null else ThemeDB.fallback_font
	var tp := TextParagraph.new()
	tp.width = wd
	tp.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	tp.add_string(text, f, size)
	return tp.get_line_count() * (f.get_height(size) + 3.0) - 3.0

## The sets of clothes on offer, side by side: how the player's villager would look in each, its cloth, and what it brings
## the treasury.
func _sets(l: Array, wd: float) -> Control:
	var row := ui.hbox(GAP)
	var each := (wd - GAP * 2) / 3.0
	for e: Array in l:   # [set, grade, gold, theirs already]
		var set_: String = e[0]
		var u := w.who
		var btn := ui.btn("", w.choose_set.bind(b, set_) if not e[3] else _to_place, 1, 16)
		btn.custom_minimum_size = Vector2(each, 158)
		btn.tooltip_text = Outfits.name_of(set_)
		btn.modulate = Color(1, 1, 1, 0.55 if e[3] else 1.0)
		row.add_child(btn)
		var v := ui.vbox(2)
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 5)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(v)
		var p := ui.pic(Chars.face_key(g.agents._own_kind(u), u.variant, u.age, set_), 62, true)
		p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(p)
		var t := ui.lbl(Outfits.name_of(set_), 14, UI.CREAM, true)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.custom_minimum_size = Vector2(each - 12, 0)
		v.add_child(t)
		var c := ui.chip(UI.row("" if e[3] else "emas", L.t("dress_on") if e[3] else "+%d" % e[2], ""), 14, true, true)
		c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(c)
	return row

func _to_place() -> void:
	view = ""
	_draw()

func _text(t: String, size: int, col: Color, wd: float) -> Label:
	var l := ui.lbl(t, size, col, true)
	l.custom_minimum_size = Vector2(wd, 0)
	return l

func _button(icon: String, text: String, cb: Callable, kind_: int, wd: float) -> Button:
	var btn := ui.btn(L.soft(text), cb, kind_, 16)
	btn.icon = ui.tex_of(icon, 26, true)
	btn.expand_icon = false
	btn.add_theme_constant_override("icon_max_width", 26)
	btn.add_theme_constant_override("h_separation", 7)
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn.custom_minimum_size = Vector2(wd, 48)
	return btn

static func hearts(u: UI, level: int) -> HBoxContainer:
	var h := u.hbox(2)
	for k in Bonds.LEVELS.size() - 1:
		var i := u.icon("heart", 17)
		if k >= level:
			i.modulate = Color(0.35, 0.3, 0.25, 0.28)
		h.add_child(i)
	h.add_child(u.lbl(" " + L.t("bond%d" % level), 15, UI.TEAK))
	return h

func show_page(id: String) -> void:
	Later.of("card_view").show_cards(ui, PackedStringArray([id]))

# ---------- at a building ----------

## [picture, text, what a tap does, why it cannot be done now or "", colour of the button]
func _place_rows() -> Array:
	var out: Array = []
	var u := w.who
	if view == "dress":
		return [["back", L.t("say_back"), _to_place, ""]]
	if g.bonds.is_me(u) and g.bonds.wants_here(b):
		var e = g.bonds.errand
		var from = g.agents.by_pid(int(e["from"]))
		var nm = g.agents.name_of(from) if from != null else "…"
		if e["kind"] == "look":
			out.append(["quest", L.t("err_do_look", [nm]), w.do_errand.bind(b), "", 2])
		else:
			var short := not g.afford({e["r"]: int(e["n"])})
			out.append([e["r"], L.t("err_do_fetch", [int(e["n"]), L.t(str(e["r"])), nm]), _no.bind("pay") if short else w.do_errand.bind(b), "pay" if short else "", 2])
	for e: Array in Deeds.menu(g, b, u):
		var d: Dictionary = e[0]
		var text := Deeds.title(d)
		for r: String in d.get("pay", {}):
			text += " · %d %s" % [int(d["pay"][r]), L.t(r)]
		out.append([d["icon"], text, _no.bind(e[1]) if e[1] != "" else w.do_deed.bind(b, d), e[1]])
	return out

func _no(why: String) -> void:
	said = L.t("cant_" + why)
	gains = {}
	card = ""
	_draw()

# ---------- a talk ----------

func _talk_rows() -> Array:
	var out: Array = []
	var bo = g.bonds
	var mine_ = bo.is_me(w.who)
	if view == "gift":
		for r: String in bo.presents(m):
			out.append([r, L.t(r), _give.bind(r), "", 2])
		out.append(["back", L.t("say_back"), _to.bind(""), ""])
		return out
	if view == "errand":
		out.append(["check", L.t("say_yes"), _accept, "", 2])
		out.append(["back", L.t("say_no"), _to.bind(""), ""])
		return out
	for t: String in Parley.TONES:
		out.append([Parley.TONE_ICON[t], L.t("say_" + t), _tone.bind(t), ""])
	if m.role == "villager" and m.work != null:
		out.append(["worker", L.t("say_work"), _work, ""])
	if Walk.has_life(m):
		out.append(["people", L.t("say_self"), _self, ""])
	if m.age == 2:
		out.append(["book", L.t("say_tale"), _tale, ""])
	if mine_ and bo.can_know(m):
		out.append(["quest", L.t("say_help"), _help, ""])
		out.append(["gift", L.t("say_gift"), _to.bind("gift") if bo.can_give(m) else _no.bind("gift"), "" if bo.can_give(m) else "gift"])
	elif bo.can_be_me(w.who) and not mine_:
		out.append(["hero", L.t("say_become", [g.agents.name_of(w.who)]), func() -> void:
			w.become(w.who)
			_draw(), ""])
	if mine_ and bo.ends_with(m):   # (the last: the others keep their places when it has been said)
		out.append(["gift", L.t("say_done"), _finish, "", 2])
	return out

func _to(v: String) -> void:
	view = v
	mine = ""
	gains = {}
	if v == "gift":
		said = L.t("meet_gift") if not g.bonds.presents(m).is_empty() else L.t("cant_gifts")
	elif said == L.t("meet_gift") or said == L.t("cant_gifts"):
		said = Parley.pick("bye")
	_draw()

func _say(own: String, theirs: String, laugh := false) -> void:
	mine = own
	gains = {}
	card = ""
	_hear(theirs, laugh)
	_draw()

func _closer(yes: bool) -> void:
	if not yes:
		return
	ui._on_floater(m.node.position + Vector3(0, 0.75, 0), "", "heart")
	ui.notes.news("★ " + L.t("bond_up", [g.agents.name_of(m), L.t("bond%d" % g.bonds.level(m))]), 2)

func _tone(t: String) -> void:
	var r := {"liked": Parley.tone_of(m) == t, "closer": false, "counts": false}
	if g.bonds.is_me(w.who):
		r = g.bonds.talk(m, t)
	_say(Parley.pick("me_" + t), Parley.answer(g, m, t, r["liked"]), t == "joke" and r["liked"])
	if r["counts"] and r["liked"]:
		ui._on_floater(m.node.position + Vector3(0, 0.75, 0), "", "heart")
	if r["liked"]:
		Chars.set_mood(m.node, "happy")
		w.main.sfx.play_at("laugh", m.node.position, 0.4)
	_closer(r["closer"])

func _work() -> void:
	_say(L.t("say_work"), Parley.work(m) if m.work != null else Talk.line(g, m, randi() % 1000))

func _self() -> void:
	var shy = g.bonds.is_me(w.who) and g.bonds.can_know(m) and g.bonds.level(m) == 0
	_say(L.t("say_self"), Parley.pick("shy") if shy else Parley.self_(g, m))

func _tale() -> void:
	var id = g.bonds.tale()
	_say(L.t("say_tale"), Parley.pick("no_tale") if id == "" else L.t("meet_tale", [Cards.title(id, L.lang)]))
	card = id
	_draw()

func _help() -> void:
	if not g.bonds.errand.is_empty():
		_say(L.t("say_help"), Parley.pick("busy_errand"))
		return
	_offer = g.bonds.offer(m)
	if _offer.is_empty():
		_say(L.t("say_help"), Parley.pick("no_errand"))
		return
	view = "errand"
	_say(L.t("say_help"), Parley.request(g, _offer))

func _accept() -> void:
	g.bonds.accept(_offer)
	_offer = {}
	view = ""
	_say(L.t("say_yes"), Parley.pick("yes"))
	w.main.sfx.play("good")

func _finish() -> void:
	var e = g.bonds.errand.duplicate()
	var r = g.bonds.finish(m)
	if r.is_empty():
		return
	_say(L.t("say_done"), Parley.thanks(g, e))
	gains = {"emas": r["gold"]}
	Chars.set_mood(m.node, "happy")
	w.main.sfx.play("win" if r["closer"] else "good")
	_closer(r["closer"])
	_draw()

func _give(r: String) -> void:
	var got = g.bonds.give(m, r)
	view = ""
	if got.is_empty():
		_draw()
		return
	_say(L.t("say_here"), Parley.pick("gift_liked" if got["liked"] else "gift_plain"), got["liked"])
	ui._on_floater(m.node.position + Vector3(0, 0.75, 0), "", "heart")
	w.main.sfx.play("good")
	_closer(got["closer"])
