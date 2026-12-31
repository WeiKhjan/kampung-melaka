class_name CardView
extends RefCounted
## The card of the culture book: a large picture, the name, one short sentence. The whole text and the note on history
## wait behind "more". Arrows or a swipe lead to the next one, and where the thing itself stands in the kampung now, a
## button takes the camera there. Everything that opens a card of the book opens this one.
##
##   CardView.show_cards(ui, ids, at, act)    pages through culture cards; `act` = [glyph, word, Callable] one more button
##   CardView.show_page(ui, page)             any other page: {art | icon, name, line, body, extra, see, act}
##   CardView.fold(ui, to, short, all)        the same quiet "more" for a panel: a line, and what it unfolds

# where a card's thing is made or done, when no building bears its name (UI.CARD_OF has the others)
const AT := {"roti_canai": ["warung"], "teh_tarik": ["warung"], "nasi_lemak": ["warung"], "rendang": ["warung"], "kuih": ["kedai"], "satay": ["pasar"],
	"songket": ["tenun"], "pua_kumbu": ["rumah_panjang"], "keris": ["tukang", "gelanggang"], "tuak_lihing": ["lihing", "kedai_tuak"], "silat": ["gelanggang"],
	"pendekar": ["gelanggang"], "petani": ["sawah"], "nelayan": ["jeti"], "tin_money": ["lombong"], "shahbandar": ["pelabuhan"], "monsoon": ["pelabuhan"],
	"baba_nyonya": ["kedai"], "chitty": ["chetti"], "mamak": ["warung"], "bobohizan": ["kaamatan"], "lemambang": ["gawai"], "rempah": ["pasar", "pelabuhan"],
	"ketupat": ["sawah"], "pansoh": ["rumah_panjang"], "undang": ["istana", "balai"], "gamelan_gong": ["balai"], "open_house": ["balai"]}

static var _cards: PackedStringArray = []   # what is being paged through
static var _at := 0
static var _page := {}                      # ...or the one page that is open
static var _act: Array = []
static var _open := false                   # the whole text is unfolded (kept when the screen turns)

# ---------- opening ----------

static func show_cards(ui: UI, ids: PackedStringArray, at := 0, act: Array = []) -> void:
	_cards = ids
	_at = at
	_page = {}
	_act = act
	_open = false
	_build(ui)

static func show_page(ui: UI, page: Dictionary) -> void:
	_cards = []
	_page = page
	_act = page.get("act", [])
	_open = false
	_build(ui)

## The screen was turned: the same card, laid out for the other way (UI._reflow).
static func again(ui: UI) -> void:
	var was := _open
	_build(ui)
	if was:
		_unfold(ui)

## What stands on the card.
static func page_of(ui: UI, id: String) -> Dictionary:
	return {"art": id, "name": Cards.title(id, L.lang), "line": CardLines.of(id, L.lang), "body": Cards.body(id, L.lang), "extra": Cards.era(id, L.lang),
		"see": where(ui, id)}

static func good_page(ui: UI, id: String) -> Dictionary:
	var st: Story = ui.g.story
	return {"art": "good:" + id, "name": st.good_title(id), "line": CardLines.good(id, L.lang), "body": st.good_body(id), "extra": L.t("goods_from", [L.t("land_" + st.good_from(id))])}

static func tale_page(ui: UI, id: String) -> Dictionary:
	var e: Array = ui.g.fest.threads.seen[id]
	return {"art": "tale:" + id, "name": Threads.title(id), "line": CardLines.first(Threads.body(id)), "body": Threads.body(id), "extra": L.t("book_tale_seen", [int(e[0]), int(e[1])])}

static func fest_page(id: String, comm := "") -> Dictionary:
	var a := FestCard.about(id, comm)
	var d := {"icon": "f_" + id, "name": FestCard.title(id), "line": CardLines.feast(id, L.lang, a), "body": a, "extra": FestCard.here(id)}
	if FestCard.FROM_CARDS.has(id):
		d["line"] = CardLines.of(Festival.entry(id)["card"], L.lang)
	if FestCard.ART.has(id):
		d["art"] = FestCard.ART[id]
	return d

# ---------- where it is now ----------

## Where the thing of this card can be seen at this moment: a Callable that says where (it may walk), or none.
static func where(ui: UI, id: String) -> Callable:
	var g: Game = ui.g
	if ui.main.walk.mode == "walk" or g.agents == null:   # (who walks as somebody goes there on their own feet)
		return Callable()
	if Cards.group(id) == "festival":
		if not g.fest.today.is_empty() and str(g.fest.today.get("card", "")) == id and g.fest.day_scene() != null:
			return func() -> Vector3:
				var s = g.fest.day_scene()
				return s.where() if s != null else Vector3.INF
	var kinds: Array = AT.get(id, [])
	for b: Game.Bld in g.blds:
		if (b.id == id or UI.culture_of(b.id) == id or kinds.has(b.id)) and g.stands(b):
			return func() -> Vector3: return b.center() if g.stands(b) else Vector3.INF
	if D.COMM_INFO.has(id):   # a people: one of them who is out and about
		for u: Agents.Unit in g.agents.folk:
			if u.comm == id and not u.gone and is_instance_valid(u.node) and u.node.visible:
				return func() -> Vector3: return u.node.global_position if is_instance_valid(u.node) and not u.gone else Vector3.INF
	return Callable()

# ---------- the card ----------

## On a phone held sideways the words stand beside the picture: below it there is no room for both.
static func beside(ui: UI) -> bool:
	return ui._wide and FestCard.finger(ui) > UI.TOUCH * 1.3

static func _build(ui: UI) -> void:
	ui.close_card()
	ui._card("", "", "", {})
	ui.card_page = ["book"]
	var pan := ui._card_pan
	var wide := beside(ui)
	var w := minf(FestCard.pt(ui, 660 if wide else 460), ui._vp.x - 32.0 - 2.0 * maxf(ui._side.x, ui._side.y))
	pan.custom_minimum_size.x = w
	var hl: Label = ((ui._card_box.get_parent().get_parent() as Control).get_child(0) as Control).get_child(0)
	hl.add_theme_font_size_override("font_size", FestCard.pt(ui, UI.F_S + 1))
	hl.add_theme_color_override("font_color", UI.TEAK)
	hl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var v := ui._card_box
	v.mouse_filter = Control.MOUSE_FILTER_PASS
	v.gui_input.connect(_swipe.bind(ui))
	_fill(ui, w - 40.0, wide)

## The name, the sentence, the picture: made anew for each card, in the same frame.
static func _fill(ui: UI, w: float, wide: bool) -> void:
	var v := ui._card_box
	for c in v.get_children():
		v.remove_child(c)
		c.queue_free()
	(v.get_parent() as ScrollContainer).scroll_vertical = 0
	var page := _page
	var head := str(page.get("head", ""))
	if not _cards.is_empty():
		var id := _cards[_at]
		page = page_of(ui, id)
		ui.g.story.unread.erase(id)
		head = L.t("cg_" + Cards.group(id))
		if _cards.size() > 1:
			head += "  %d/%d" % [_at + 1, _cards.size()]
	var hl: Label = ((v.get_parent().get_parent() as Control).get_child(0) as Control).get_child(0)
	hl.text = head
	var to: BoxContainer = v
	var room := ui._vp.y - 150.0
	var high := minf(w * 0.76, room * 0.52)
	if wide:
		to = ui.hbox(14)
		v.add_child(to)
		high = minf(room - 8.0, 330.0)
	var top := _picture(ui, page, w if not wide else minf(high * 1.15, w * 0.42), high)
	to.add_child(top)
	if wide:
		top.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		to = ui.vbox(8)
		to.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.get_child(0).add_child(to)
	var nm := ui.lbl(str(page["name"]), FestCard.pt(ui, 25), UI.MAROON, true)
	var ln := ui.lbl(str(page["line"]), FestCard.pt(ui, 19), UI.INK, true)
	ln.set_meta("line", true)
	for l: Label in [nm, ln]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if wide else HORIZONTAL_ALIGNMENT_CENTER
		to.add_child(l)
	var body := ui.lbl(str(page["body"]), FestCard.pt(ui, 17), UI.INK, true)
	var more: Array[Control] = [body]
	to.add_child(body)
	if str(page.get("extra", "")) != "":
		var ep := PanelContainer.new()
		ep.add_theme_stylebox_override("panel", ui.sbox(UI.PAPER2, UI.R_CHIP, Color(0, 0, 0, 0), 0, 9))
		ep.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ep.add_child(ui.lbl(str(page["extra"]), FestCard.pt(ui, UI.F_S), UI.TEAK, true))
		to.add_child(ep)
		more.append(ep)
	var acts := ui.flow(8, 8)
	acts.alignment = FlowContainer.ALIGNMENT_BEGIN if wide else FlowContainer.ALIGNMENT_CENTER
	to.add_child(acts)
	var see: Callable = page.get("see", Callable())
	if see.is_valid():
		var sb := ui.ibtn("target", func() -> void:
			ui.close_card()
			ui.go_see(see.call(), 6.5, see), 2, L.t("card_see"), 22)
		sb.set_meta("see", true)
		acts.add_child(sb)
	if not _act.is_empty():
		acts.add_child(ui.ibtn(_act[0], func() -> void:
			var cb: Callable = _act[2]
			ui.close_card()
			cb.call(), 1, _act[1], 22))
	if str(page["body"]) != str(page["line"]) or more.size() > 1:
		acts.add_child(_more(ui, [ln] if str(page["body"]) != "" else [], more))
	else:
		body.visible = false
	acts.visible = acts.get_child_count() > 0
	for b: Button in acts.get_children():
		b.custom_minimum_size.y = maxf(b.custom_minimum_size.y, FestCard.finger(ui))
		b.add_theme_font_size_override("font_size", FestCard.pt(ui, 17))
	if wide and _cards.size() > 1:
		var turn := ui.hbox(8)
		for k: int in [-1, 1]:
			turn.add_child(_arrow(ui, k))
		to.add_child(turn)

## The picture, with the arrows on its sides when there is a next one.
static func _picture(ui: UI, page: Dictionary, w: float, h: float) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", ui.sbox(Color("fff8e6"), UI.R_BTN, Color(UI.TEAK, 0.25), 1, 4))
	p.custom_minimum_size = Vector2(w, h)
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	p.gui_input.connect(_swipe.bind(ui))
	var cc := CenterContainer.new()
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(cc)
	var side := minf(w, h) - 10.0
	var pic: Control = CardArt.rect(ui, page["art"], side) if page.has("art") else ui.icon(page.get("icon", "book"), int(side * 0.62))
	if page.get("shade", false):
		pic.self_modulate = Color(0, 0, 0, 0.2)
	pic.set_meta("pic", true)
	cc.add_child(pic)
	if _cards.size() > 1 and not beside(ui):   # (beside the words the picture is too narrow for them: they stand under the words)
		var on := Control.new()
		on.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(on)
		for k: int in [-1, 1]:
			var b := _arrow(ui, k)
			b.modulate.a = 0.75
			on.add_child(b)
			b.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT if k < 0 else Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_MINSIZE)
			b.grow_horizontal = Control.GROW_DIRECTION_END if k < 0 else Control.GROW_DIRECTION_BEGIN
	return p

static func _arrow(ui: UI, k: int) -> Button:
	var b := ui.ibtn("left" if k < 0 else "right", step.bind(ui, k), 1, "", 24)
	b.set_meta("step", k)
	b.custom_minimum_size = Vector2(maxf(FestCard.finger(ui) * 0.8, UI.TOUCH), FestCard.finger(ui))
	return b

static func step(ui: UI, k: int) -> void:
	if _cards.size() < 2 or not ui.card_open():
		return
	_at = posmod(_at + k, _cards.size())
	_open = false
	var wide := beside(ui)
	_fill(ui, ui._card_pan.custom_minimum_size.x - 40.0, wide)

## A finger drawn sideways over the card turns the page.
static func _swipe(ev: InputEvent, ui: UI) -> void:
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and is_instance_valid(ui._card_box):
		var v := ui._card_box
		if ev.pressed:
			v.set_meta("from", ev.global_position)
		elif v.has_meta("from"):
			var d: Vector2 = ev.global_position - (v.get_meta("from") as Vector2)
			v.remove_meta("from")
			if absf(d.x) > 48.0 and absf(d.x) > absf(d.y) * 1.5:
				step.call_deferred(ui, -1 if d.x > 0.0 else 1)

# ---------- "more" ----------

static func _more(ui: UI, short: Array, all: Array) -> Button:
	for c: Control in all:
		c.visible = false
	var b := ui.ibtn("down", func() -> void: pass, 1, L.t("card_more"), 18)
	b.add_theme_font_size_override("font_size", FestCard.pt(ui, 16))
	b.custom_minimum_size.y = FestCard.finger(ui)
	b.set_meta("more", true)
	for st: String in ["normal", "hover", "pressed"]:   # quiet: a word on the paper, not one more thing that calls
		b.add_theme_stylebox_override(st, ui.sbox(UI.PAPER2, UI.R_BTN, Color(UI.TEAK, 0.3), 1, 8))
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, UI.TEAK)
	b.icon = Glyphs.tex("down", 18, UI.TEAK)
	b.pressed.connect(func() -> void:
		_open = true
		for c: Control in short:
			c.visible = false
		for c: Control in all:
			c.visible = true
		b.visible = false)
	return b

static func _unfold(ui: UI) -> void:
	for b: Button in ui._card_box.find_children("*", "Button", true, false):
		if b.has_meta("more"):
			b.pressed.emit()

## In a panel: `short` stands there, and a quiet "more" puts `all` in its place. (All of it is made at once, only not shown.)
static func fold(ui: UI, to: Container, short: Array, all: Array, word := "") -> void:
	for c: Control in short + all:
		if c.get_parent() == null:
			to.add_child(c)
	var b := _more(ui, short, all)
	if word != "":
		b.text = word
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	to.add_child(b)
