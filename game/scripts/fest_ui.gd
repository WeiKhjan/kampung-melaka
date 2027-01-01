class_name FestUI
extends RefCounted
## The little that the interface shows of the calendar: the name of the day's feast under the quest (a quiet label, and a button
## that goes to the scene for as long as there is one), its sheet,
## the year as a page of days, and the button that gives a feast from the great hall. Made anew with every UI.rebuild().

var ui: UI
var g: Game
var f: Festival
var box: PanelContainer
var _sig := ""
var live := false              # a scene is under way: the name of the feast is a button that goes there
var _pop: Tween
static var _since := 0         # when a scene was last seen (kept over a rebuild: a turned phone is no new scene)
static var _was := false

const GAP := 1500              # ms: one scene hands over to the next within this

func _init(u: UI) -> void:
	ui = u
	g = u.g
	f = g.fest
	box = PanelContainer.new()
	box.visible = false
	ui.hud.add_child(box)
	ui.hud.move_child(box, ui.quest_box.get_index())   # under the panels, as the other chips
	ui.tappable(box, go)

# ---------- what is on ----------

## [feast, days ahead] (0 = today, 1 = tomorrow, more = the next one).
func near() -> Array:
	if not f.today.is_empty():
		return [f.today, 0]
	if not f.eve_of().is_empty():
		return [f.tomorrow, 1]
	var n := f.next_after(g.day)
	return n

func _event() -> String:
	return str(f.events.now.get("kind", ""))

func layout() -> void:
	if f == null or not is_instance_valid(box):
		return
	var on: bool = ui.title == null and ui.main.playing
	var id := ""
	var word := ""
	if on and not f.today.is_empty():
		id = f.today["id"]
		word = L.t("fest_" + id)
	elif on and _event() != "" and (f.hour() < 0.65 or f.day_scene() != null):
		id = _event()
		word = L.t("ev_" + id)
	elif on and not f.eve_of().is_empty():
		id = f.tomorrow["id"]
		word = L.t("fest_" + id)
	var eve := f.today.is_empty() and _event() == ""
	var now := Luck.ms()
	var scene: bool = id != "" and not eve and f.day_scene() != null
	if scene:
		_since = now
	elif _was and now - _since < GAP and now >= _since and id != "" and not eve:
		scene = true
	var begun: bool = scene and not _was
	_was = scene
	live = scene and ui.main.walk.mode != "walk"   # (who walks as somebody goes there on their own feet)
	var sig := "%s|%s|%d|%s" % [id, word, f._day, live]
	if sig != _sig:
		_sig = sig
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
		if _pop != null:
			_pop.kill()
		box.scale = Vector2.ONE
		# only what can be tapped looks and behaves like it: a label lets the finger through to the kampung
		box.mouse_filter = Control.MOUSE_FILTER_STOP if live else Control.MOUSE_FILTER_IGNORE
		if live:
			box.set_meta("tap", true)
		else:
			box.remove_meta("tap")
		if live:
			box.add_theme_stylebox_override("panel", ui.sbox(Color(UI.MAROON, 0.92), UI.R_BTN, UI.GOLD, 2, 7))
			box.custom_minimum_size = Vector2(0, UI.TOUCH)
			var h := ui.hbox(6)
			box.add_child(h)
			h.add_child(ui.icon("f_" + id, 28, true))
			h.add_child(ui.lbl_clip(word, 18, UI.CREAM, 190.0))
			h.add_child(ui.icon("target", 22, true))
		elif id != "":
			box.add_theme_stylebox_override("panel", ui.sbox(Color(UI.INK, 0.5), UI.R_CHIP, Color(0, 0, 0, 0), 0, 4))
			box.custom_minimum_size = Vector2.ZERO
			var h := ui.hbox(5)
			box.add_child(h)
			h.add_child(ui.icon("f_" + id, 20, true))
			if eve:
				h.add_child(ui.icon("moon", 15, true))
			h.add_child(ui.lbl_clip(word, UI.F_S, UI.CREAM, 190.0))
	box.visible = id != ""
	if not box.visible:
		return
	box.reset_size()
	var q := ui.quest_box
	box.position = Vector2(q.position.x, q.position.y + q.size.y + 6.0)
	if begun and live:   # it has begun: the button springs up from its left edge, where the name stood
		box.pivot_offset = Vector2(0, box.size.y * 0.5)
		box.scale = Vector2(0.55, 0.55)
		_pop = box.create_tween()
		_pop.tween_property(box, "scale", Vector2(1.12, 1.12), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_pop.tween_property(box, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_SINE)

## The button: the camera goes to the scene, close, and stays with it. No panel in the way; what the feast is about stands
## in the calendar.
func go() -> void:
	var a := f.day_scene()
	if a == null:
		return
	ui.go_see(a.where(), Moments.EVENT_ZOOM, func() -> Vector3:
		var s := f.day_scene()
		return s.where() if s != null else Vector3.INF)

func open(what: String) -> void:
	if what == "feast":
		open_feast()
	else:
		open_year()

## Glide to the scene and say in a few chips who, where and what it gives.
func open_feast() -> void:
	var ev := _event()
	if f.today.is_empty() and ev != "":
		ui._open("feast", L.t("ev_" + ev), "f_" + ev)
		_info(ev, str(f.events.now.get("comm", "melayu")))
		ui.sheet_body.add_child(ui.chips_live(func() -> Array:
			var c := str(f.events.now.get("comm", "melayu"))
			var rows: Array = [ui.row("c_" + c, L.t("c_" + c))]
			if ev == "wedding":
				rows.append(ui.row("smile", "+3", "good", "tip_fest_happy"))
			rows.append_array(_when())
			return rows))
		_foot(false)
		_look(6.5)
		return
	var n := near()
	if n.is_empty():
		open_year()
		return
	var e: Dictionary = n[0]
	var id: String = e["id"]
	ui._open("feast", L.t("fest_" + id), "f_" + id)
	_info(id)
	ui.sheet_body.add_child(ui.chips_live(func() -> Array:
		var rows: Array = []
		if int(n[1]) > 0:
			rows.append(ui.row("clock", L.t("fest_in", [n[1]]) if int(n[1]) > 1 else L.t("fest_tomorrow"), "", ""))
		var comms: Array = e["comm"]
		rows.append(ui.row("people", L.t("fest_all")) if comms.size() > 1 else ui.row("c_" + str(comms[0]), L.t("c_" + str(comms[0]))))
		var place := _place(e)
		if place != "":
			rows.append(ui.row("map", L.t("b_" + place)))
		var w := f.worth(e)
		rows.append(ui.row("smile", "+%d" % int(round(float(w[0]))), "good", "tip_fest_happy"))
		if not f.held.has(id):
			rows.append(ui.row("star", "+1", "good", "tip_fest_seri"))
		var o: Array = e["off"]
		if float(o[1]) > float(o[0]):
			rows.append(ui.row("sleep", L.t("st_holiday"), "", "tip_holiday"))
		if w[1] != "":
			rows.append(ui.row("up", (L.t("b_" + w[1]) if D.B.has(w[1]) else L.t(w[1])), "warn", "tip_fest_more"))
		if int(n[1]) == 0:
			rows.append_array(_when())
		return rows))
	_foot(true)
	if int(n[1]) == 0 or not f.acts.is_empty():
		_look(6.5)

## The camera goes to the scene only when there is one: before it begins (or after) it goes to the house or the
## place of worship concerned if that is known, and otherwise stays where it is. Never to an empty spot.
func _look(zoom: float) -> void:
	var st: Array = f.status()
	if st[2] != Vector3.INF:
		if ui.main.walk.mode == "":   # beside the people there, and it stays with them behind the panel
			ui.main.moments.eye.go(func() -> Vector3: return f.status()[2], zoom)
		else:
			ui.rig.focus(st[2], zoom)
	if st[0] == "soon":
		g.toast.emit(L.t("fest_starts", [_clock(st[1])]), 0)
	elif st[0] == "over":
		g.toast.emit(L.t("fest_done"), 0)

## One chip that says where today's feast stands: under way, how long until it begins (counting down), or over.
func _when() -> Array:
	var st: Array = f.status()
	match st[0]:
		"on": return [ui.row("target", L.t("fest_now"), "good", "")]
		"soon": return [ui.row("clock", L.t("fest_starts", [_clock(st[1])]), "warn", "")]
	return [ui.row("clock", L.t("fest_done"), "", "")]

static func _clock(secs: float) -> String:
	var s := int(ceil(maxf(0.0, secs)))
	return "%d:%02d" % [s / 60, s % 60]

func _foot(_year: bool) -> void:
	var h := ui.hbox(UI.GAP)
	ui.sheet_body.add_child(h)
	for e: Array in [["target", func() -> void: _look(4.5), "fest_watch"], ["f_year", open_year, "fest_year"]]:
		var b := ui.ibtn("target", e[1], 2 if e[0] == "target" else 1, L.t(e[2]), 24)
		if e[0] == "target":   # (only while there is something to watch)
			var upd := func() -> void:
				if is_instance_valid(b):
					b.visible = f.day_scene() != null
			ui.updaters.append(upd)
			upd.call()
		b.icon = ui.tex_of(e[0], 24, true)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(b)

## The button in the head of a feast's sheet that tells what it is about (the same words as its page in the calendar).
func _info(id: String, comm := "") -> void:
	var ib := ui.ibtn("info", func() -> void: Later.of("card_view").show_page(ui, Later.of("card_view").fest_page(id, comm)), 1)
	ib.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	ui.head_box.add_child(ui.spacer())
	ui.head_box.add_child(ib)

func _place(e: Dictionary) -> String:
	var id: String = e["id"]
	if id == "qingming":
		return "kubur_cina"
	if g.find("balai") != null and (e.get("big", false) or (e["comm"] as Array).size() > 1):
		return "balai"
	if (e["comm"] as Array).size() == 1 and g.find(Festival.FAITH[e["comm"][0]]) != null:
		return Festival.FAITH[e["comm"][0]]
	return ""

## The year as a page of days: today ringed, feasts by their picture, those that nobody here keeps greyed. A tap on a
## feast opens its page (FestCard); `back`: from there, to the same place in the year.
func open_year(back := false) -> void:
	ui._open("year", L.t("fest_year"), "f_year")
	if back:
		ui._keep_at = Vector2i(FestCard.year_at, 0)
	# what happens in a house today, and the next feast, each a line that opens its page; made again when the day changes
	var sig := _year_sig()
	ui.updaters.append(func() -> void:
		if ui.sheet_kind == "year" and _year_sig() != sig:
			(func() -> void:
				if ui.sheet_kind == "year":
					open_year()).call_deferred())
	var ev := _event()
	if not f.today.is_empty():
		ui.sheet_body.add_child(FestCard.line(self, str(f.today["id"]), "", FestCard.say("today")))
	elif ev != "":
		ui.sheet_body.add_child(FestCard.line(self, ev, str(f.events.now.get("comm", "melayu")), FestCard.say("today")))
	var n := f.next_after(g.day)
	if not n.is_empty():
		ui.sheet_body.add_child(FestCard.line(self, str(n[0]["id"]), "", L.t("fest_in", [n[1]]) if int(n[1]) > 1 else L.t("fest_tomorrow")))
	ui.sheet_body.add_child(ui.lbl(FestCard.say("tap"), FestCard.pt(ui, UI.F_S), UI.TEAK, true))
	var w := ui._sheet_w() - 24.0
	# as many to a row as a fingertip leaves room for: six on most screens, fewer on a small phone held sideways
	var tip := FestCard.finger(ui)
	var cols := clampi(int((w + 5.0) / (tip + 7.0)), 4, 6 if w < 520.0 or tip > 60.0 else 10)
	var cell := floorf((w - 5.0 * (cols - 1)) / cols)
	var high := clampf(cell * 0.92, tip, maxf(tip, 66.0))
	var grid := GridContainer.new()
	grid.columns = cols
	grid.add_theme_constant_override("h_separation", 5)
	grid.add_theme_constant_override("v_separation", 5)
	ui.sheet_body.add_child(grid)
	var now := f.yd(g.day)
	for y in range(1, Festival.YEAR + 1):
		var e := {}
		for q: Dictionary in Festival.CAL:
			if int(q["yd"]) == y:
				e = q
		var p := PanelContainer.new()
		var kept := not e.is_empty() and f._kept(e)
		p.add_theme_stylebox_override("panel", ui.sbox(Color("d3ebd6") if kept else UI.PAPER2, 9, UI.MAROON if y == now else Color(UI.INK, 0.15), 3 if y == now else 1, 2))
		p.custom_minimum_size = Vector2(cell, high)
		var c := CenterContainer.new()
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(c)
		if e.is_empty():
			c.add_child(ui.lbl(str(y), FestCard.pt(ui, 14), Color(UI.INK, 0.45)))
		else:
			var id := str(e["id"])
			var ic := ui.icon("f_" + id, int(minf(minf(cell, high) - 12.0, FestCard.pt(ui, 36))))
			ic.modulate.a = 1.0 if kept else 0.35
			c.add_child(ic)
			ui.tappable(p, func() -> void: FestCard.open(self, id), true)
			p.set_meta("fest", id)
		grid.add_child(p)

## What the top of the calendar and its greying hang on.
func _year_sig() -> String:
	var s := "%d|%s|%s" % [g.day, f.today.get("id", ""), _event()]
	for e: Dictionary in Festival.CAL:
		s += "1" if f._kept(e) else "0"
	return s

func town_btn(to: Container) -> void:
	var b := ui.ibtn("clock", open_year, 1, L.t("fest_year"), 24)
	b.icon = ui.tex_of("f_year", 24, true)
	to.add_child(b)

## On the great hall's panel: a feast for everyone, paid for in food.
func host_btn(b: Game.Bld, acts: Container) -> void:
	if b.id != "balai":
		return
	var h := ui.ibtn("food", func() -> void:
		var why := f.host_reason()
		if why != "":
			ui.toast(L.t(why), 1)
		elif f.host():
			ui.main.sfx.play("good")
			ui.close_sheet()
			ui.go_see(b.center(), 6.0, func() -> Vector3: return b.center() if f.hosting > 0.0 and g.blds.has(b) else Vector3.INF), 2, "%s %d" % [L.t("host"), int(Festival.HOST_COST)], 24)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	acts.add_child(h)

## A small mark over the shops that are shut for the feast.
func draw() -> void:
	if f == null or f._shut.is_empty() or ui.rig.zoom > 26.0:
		return
	var t := ui.tex_of("f_" + f.sign_of(), 22, false)
	for b: Game.Bld in f._shut:
		if not g.blds.has(b) or b.idle_reason != "holiday":
			continue
		var p := ui.rig.screen_of(b.center() + Vector3(0, 1.2, 0))
		ui.overlay.draw_circle(p, 15.0, Color(UI.PAPER, 0.92), true, -1.0, true)
		ui.overlay.draw_arc(p, 15.0, 0, TAU, 24, UI.MAROON, 2.0, true)
		ui.overlay.draw_texture_rect(t, Rect2(p - Vector2(11, 11), Vector2(22, 22)), false)

# ---------- pictures ----------

static var _texs := {}

static func tex(name: String, px: int, col: Color) -> Texture2D:
	var k := "%s|%d|%s" % [name, px, col.to_html()]
	if not _texs.has(k):
		var t := FestTex.new()
		t.name = name
		t.px = px
		t.col = col
		_texs[k] = t
	return _texs[k]

class FestTex extends Glyphs.GlyphTex:
	func _draw(ci: RID, pos: Vector2, modulate: Color, _transpose: bool) -> void:
		FestUI.paint(ci, Rect2(pos, Vector2(px, px)), name, col, modulate)
	func _draw_rect(ci: RID, rect: Rect2, _tile: bool, modulate: Color, _transpose: bool) -> void:
		FestUI.paint(ci, rect, name, col, modulate)
	func _draw_rect_region(ci: RID, rect: Rect2, _src: Rect2, modulate: Color, _transpose: bool, _clip_uv: bool) -> void:
		FestUI.paint(ci, rect, name, col, modulate)

static func paint(ci: RID, rect: Rect2, name: String, col: Color, mod: Color) -> void:
	Glyphs.paint(ci, rect, name, col, mod, _sketch)

static func _sketch(p: Glyphs.Pen, name: String, col: Color) -> void:
	var k := col
	var red := Glyphs.RED
	var gold := Glyphs.GOLD
	var white := Glyphs.WHITE
	match name.substr(2):
		"year":
			p.rb(3.5, 5, 17, 15.5, 2, Glyphs.PAPER)
			p.rr(3.5, 5, 17, 5, 1.6, red)
			for q in 6:
				p.d(7.5 + (q % 3) * 4.5, 13.2 + (q / 3) * 4.0, 1.3, gold if q == 4 else k)
		"raya":     # ketupat
			p.fb([12, 4, 20, 12, 12, 20, 4, 12], Glyphs.LEAF)
			for q in 2:
				p.l(8 + q * 4.0, 8 + q * 4.0 + 0.0, 8 + q * 4.0, 16 - q * 4.0 + 0.0, white, 1.1)
			p.l(8, 8, 16, 16, gold, 1.5)
			p.l(16, 8, 8, 16, gold, 1.5)
			p.pl([12, 4, 14, 1.8], k, 1.4)
			p.pl([12, 20, 10, 22.5], k, 1.4)
		"haji":     # a parcel to share
			p.rb(4, 9, 16, 10, 2, Glyphs.LEAF)
			p.l(12, 9, 12, 19, gold, 2.2)
			p.l(4, 14, 20, 14, gold, 2.2)
			p.pl([9, 6, 12, 9, 15, 6], k, 1.6)
		"maulid":   # hand drum
			p.db(12, 12, 8.4, Glyphs.WOOD)
			p.d(12, 12, 6.0, white)
			for q in 4:
				var a := q * PI * 0.5 + 0.78
				p.d(12 + cos(a) * 8.4, 12 + sin(a) * 8.4, 1.5, gold)
		"cny":      # lantern
			p.l(12, 2, 12, 5, k)
			p.e(12, 12, 8, 6.6, red)
			p.el(12, 12, 8, 6.6, k)
			p.el(12, 12, 3.4, 6.6, gold, 1.2)
			p.rr(8.5, 4.4, 7, 2, 0.8, gold)
			p.rr(8.5, 17.8, 7, 2, 0.8, gold)
			p.l(12, 20, 12, 22.8, gold, 1.8)
		"chapgoh":  # mandarin
			p.db(12, 13.5, 7.4, Color("f08a24"))
			p.l(12, 6, 12.5, 3.5, k, 1.6)
			p.f([12.5, 5.5, 18.5, 2.5, 18, 6.8], Glyphs.LEAF)
		"qingming": # tablet and joss sticks
			p.rb(7.5, 4, 9, 13, 3.5, Glyphs.STONE)
			p.rr(4.5, 17, 15, 3.2, 0.8, k)
			p.l(5, 17, 4, 9.5, red, 1.4)
			p.l(19, 17, 20, 9.5, red, 1.4)
			p.d(4, 9, 1.3, gold)
			p.d(20, 9, 1.3, gold)
		"duanwu":   # rice dumpling
			p.fb([12, 4, 20.5, 19, 3.5, 19], Glyphs.LEAF.darkened(0.1))
			p.l(6.6, 13.6, 17.4, 13.6, Glyphs.STRAW, 2.0)
			p.l(12, 4, 12, 19, Glyphs.LEAF.lightened(0.3), 1.2)
			p.pl([12, 4, 14.5, 1.8], k, 1.4)
		"ghost":    # three joss sticks in a bowl
			for q in 3:
				p.l(12, 14, 8 + q * 4.0, 4.5, red, 1.6)
				p.d(8 + q * 4.0, 4.0, 1.5, gold)
			p.f(p._arc_pts(12, 13.5, 7.5, 7, 0.0, 180.0), Glyphs.STONE)
			p.pl(p._arc_pts(12, 13.5, 7.5, 7, 0.0, 180.0), k, -1.0, true)
		"autumn":   # moon and mooncake
			p.db(14, 9, 6.6, Color("f3e3a0"))
			p.db(8.5, 16.5, 5.2, Glyphs.WOOD)
			p.d(8.5, 16.5, 2.6, Glyphs.STRAW)
		"solstice": # bowl of rice balls
			for q in 3:
				p.db(7.8 + q * 4.2, 10.5 - (q % 2) * 1.6, 2.7, [white, Color("f2a0a8"), white][q])
			p.f(p._arc_pts(12, 12, 8.8, 8, 0.0, 180.0), Glyphs.SKY)
			p.pl(p._arc_pts(12, 12, 8.8, 8, 0.0, 180.0), k, -1.0, true)
		"ponggal":  # pot boiling over
			p.db(12, 14.5, 6.6, Color("c06a3c"))
			p.rb(7.5, 7, 9, 3, 1.4, Color("c06a3c"))
			p.d(9, 6.4, 2.2, white)
			p.d(12, 5.2, 2.6, white)
			p.d(15, 6.4, 2.2, white)
			p.l(8.6, 7, 8.2, 11, white, 1.8)
			p.l(15.6, 7, 16, 12, white, 1.8)
		"thaipusam": # kavadi arch
			p.pl(p._arc_pts(12, 14, 8.5, 9.5, 180.0, 360.0), Glyphs.JADE, 3.4)
			p.l(3.5, 14, 20.5, 14, k, 2.2)
			for q in 5:
				var a := deg_to_rad(200 + q * 35.0)
				p.d(12 + cos(a) * 8.5, 14 + sin(a) * 9.5, 1.7, gold)
			p.d(6, 17.5, 1.9, white)
			p.d(18, 17.5, 1.9, white)
		"theemithi": # fire
			p.fb([12, 2.5, 17.5, 10, 18.5, 16, 12, 21, 5.5, 16, 7, 9.5, 9.5, 11.5], Color("f08a24"))
			p.f([12, 10.5, 15, 15.5, 12, 19, 9, 15.5], gold)
		"deepavali": # oil lamp
			p.fb([12, 2.8, 14.8, 8, 12, 11, 9.2, 8], gold)
			p.f([3, 12.5, 21, 12.5, 16.5, 19, 7.5, 19], Color("c06a3c"))
			p.pl([3, 12.5, 21, 12.5, 16.5, 19, 7.5, 19], k, -1.0, true)
			p.d(12, 15.6, 1.4, gold)
		"kaamatan": # sheaf of rice
			for q in 5:
				var x := 6.0 + q * 3.0
				p.l(12, 20.5, x, 6.5 + absf(q - 2.0) * 0.9, Glyphs.STRAW.darkened(0.15), 1.8)
				p.d(x, 5.6 + absf(q - 2.0) * 0.9, 1.9, gold)
			p.l(9.4, 15, 14.6, 15, red, 2.6)
		"gawai":    # shield with a feather
			p.fb([12, 3, 16.5, 7, 16.5, 17, 12, 21.5, 7.5, 17, 7.5, 7], red.darkened(0.15))
			p.l(12, 6, 12, 18.5, gold, 1.6)
			p.l(9.4, 12.2, 14.6, 12.2, gold, 1.6)
			p.fb([18, 2.5, 21.5, 6.5, 19, 13], white)
		"fair":     # stall
			p.rb(5, 13, 14, 7, 0.8, Glyphs.WOOD)
			for q in 4:
				p.f([3.5 + q * 4.25, 5, 7.75 + q * 4.25, 5, 7.75 + q * 4.25, 11, 3.5 + q * 4.25, 11], red if q % 2 == 0 else white)
			p.pl([3.5, 5, 20.5, 5, 20.5, 11, 3.5, 11], k, -1.0, true)
		"sukan":    # three pennants: red, yellow, blue
			for q in 3:
				var x := 5.0 + q * 6.5
				p.l(x, 4, x, 21, k, 1.8)
				p.fb([x, 4, x + 6.0, 6.8, x, 9.6], [red, gold, Glyphs.SKY][q])
		"sultan":   # royal parasol
			p.f(p._arc_pts(12, 11.5, 9, 7.5, 180.0, 360.0), gold)
			p.pl(p._arc_pts(12, 11.5, 9, 7.5, 180.0, 360.0), k, -1.0, true)
			p.l(12, 11.5, 12, 22, k, 2.0)
			p.d(12, 3, 1.7, gold)
			for q in 4:
				p.l(5.4 + q * 4.4, 11.8, 5.4 + q * 4.4, 14, red, 1.5)
		"founding": # rocket stars
			for q in 8:
				var a := q * TAU / 8.0
				p.l(12 + cos(a) * 3.4, 12 + sin(a) * 3.4, 12 + cos(a) * 8.4, 12 + sin(a) * 8.4, [gold, red, Glyphs.JADE, Glyphs.SKY][q % 4], 2.2)
			p.d(12, 12, 2.2, white)
		"wedding":  # two rings of flowers
			p.r(8.8, 13, 5.4, gold, 2.6)
			p.r(15.2, 13, 5.4, red, 2.6)
			p.d(12, 5.2, 2.0, white)
		"birth":    # cradle
			p.l(3.5, 4.5, 20.5, 4.5, k, 2.2)
			p.l(7, 4.5, 6, 12, k, 1.4)
			p.l(17, 4.5, 18, 12, k, 1.4)
			p.f(p._arc_pts(12, 12, 7, 7.5, 0.0, 180.0), Glyphs.SKY)
			p.pl(p._arc_pts(12, 12, 7, 7.5, 0.0, 180.0), k, -1.0, true)
			p.db(9.5, 11.2, 2.4, Glyphs.SKIN)
		"funeral":  # a white flower
			p.pl([12, 12, 12.5, 18, 11, 22], Glyphs.LEAF, 2.0)
			for q in 5:
				var a := q * TAU / 5.0 - PI * 0.5
				p.db(12 + cos(a) * 4.2, 9.5 + sin(a) * 4.2, 2.9, white)
			p.d(12, 9.5, 2.2, gold)
