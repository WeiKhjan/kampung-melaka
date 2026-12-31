class_name BookCards
extends RefCounted
## The pages of the kampung's book that are looked at before they are read: one subject at a time, its things as picture
## tiles with only a name. What has not been found yet is a soft shadow, and only the next few of them; how many more there
## are is one quiet number. The treasures and the catches are laid out in the same tiles.

# the picture that stands for a subject, and for the tales
const FACE := {"building": "rumah", "festival": "open_house", "legend": "sang_kancil_buaya", "wildlife": "harimau", "food": "satay", "craft": "wayang_kulit",
	"game": "wau", "people": "languages", "history": "monsoon", "tale": "tale:lipur"}

static func subjects(ui: UI) -> Array:
	var out: Array = Cards.GROUPS.duplicate()
	var th: Threads = ui.g.fest.threads if ui.g.fest != null else null
	if th != null and not th.seen.is_empty():
		out.append("tale")
	return out

# ---------- the culture cards ----------

static func cards(ui: UI, list: VBoxContainer, w: float) -> void:
	var st: Story = ui.g.story
	var all := subjects(ui)
	if not Prefs.book_page in all:
		Prefs.book_page = all[0]
	var at := Prefs.book_page
	# ---- the subjects: small pictures ----
	var tip := FestCard.finger(ui)
	var cols := all.size() if (w + 5.0) / all.size() >= tip + 5.0 else 5   # (in two rows where a fingertip would cover two)
	var row := GridContainer.new()
	row.columns = cols
	row.add_theme_constant_override("h_separation", 5)
	row.add_theme_constant_override("v_separation", 5)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list.add_child(row)
	var cw := floorf((w - 5.0 * (cols - 1)) / cols)
	var ch := minf(cw, maxf(tip, 58.0))
	for grp: String in all:
		var p := PanelContainer.new()
		var on := grp == at
		p.add_theme_stylebox_override("panel", ui.sbox(Color("fff8e6") if on else UI.PAPER2, UI.R_BTN, UI.GOLD.darkened(0.12) if on else Color(UI.TEAK, 0.2), 3 if on else 1, 3))
		p.custom_minimum_size = Vector2(cw, ch)
		p.set_meta("subject", grp)
		var cc := CenterContainer.new()
		cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(cc)
		cc.add_child(CardArt.rect(ui, FACE[grp], ch - 8.0))
		row.add_child(p)
		if grp != "tale":
			var ids := Cards.ids(grp)
			_dot(ui, p, func() -> bool:
				for id in ids:
					if st.unread.has(id):
						return true
				return false)
		var to: String = grp
		ui.tappable(p, func() -> void:
			Prefs.book_page = to
			Prefs.save_all()
			ui.book.open("cards"), true)
	# ---- the one that is open ----
	if at == "tale":
		_tales(ui, list, w)
		return
	var have: PackedStringArray = []
	var next: PackedStringArray = []
	for id in Cards.ids(at):
		if st.seen.has(id):
			have.append(id)
		else:
			next.append(id)
	_head(ui, list, L.t("cg_" + at), have.size(), have.size() + next.size())
	if have.is_empty():
		list.add_child(ui.lbl(L.t("book_cards_d"), FestCard.pt(ui, UI.F_S), UI.TEAK, true))
	var tiles: Array = []
	for k in have.size():
		var id := have[k]
		var n := k
		tiles.append({"art": id, "name": Cards.title(id, L.lang), "new": func() -> bool: return st.unread.has(id),
			"cb": func() -> void: CardView.show_cards(ui, have, n)})
	var shades: Array = []
	for id in next:
		shades.append({"art": id})
	grid(ui, list, w, tiles, shades)

static func _tales(ui: UI, list: VBoxContainer, w: float) -> void:
	var seen: Dictionary = ui.g.fest.threads.seen
	var ids: Array = seen.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return int(seen[a][0]) < int(seen[b][0]) if int(seen[a][0]) != int(seen[b][0]) else a < b)
	_head(ui, list, L.t("book_tales"))   # (no count of what is missing: these are memories and not a collection)
	var tiles: Array = []
	for id: String in ids:
		tiles.append({"art": "tale:" + id, "name": Threads.title(id), "cb": func() -> void: CardView.show_page(ui, CardView.tale_page(ui, id))})
	grid(ui, list, w, tiles, [])

# ---------- treasures and catches ----------

static func goods(ui: UI, list: VBoxContainer, w: float) -> void:
	var st: Story = ui.g.story
	var tiles: Array = []
	var shades: Array = []
	for id: String in Story.GOODS_ORDER:
		var from := L.t("land_" + st.good_from(id))
		if st.goods.has(id):
			tiles.append({"art": "good:" + id, "name": st.good_title(id), "small": from, "cb": func() -> void: CardView.show_page(ui, CardView.good_page(ui, id))})
		else:
			shades.append({"art": "good:" + id, "small": from})   # (a word on whose ships to look out for)
	_head(ui, list, L.t("book_goods"), tiles.size(), Story.GOODS_ORDER.size())
	if tiles.is_empty():
		list.add_child(ui.lbl(L.t("book_goods_d"), FestCard.pt(ui, UI.F_S), UI.TEAK, true))
	grid(ui, list, w, tiles, shades)

## What has been caught and found (Finds). A shadow answers here: a tap says where and when to look.
static func finds(ui: UI, list: VBoxContainer, w: float) -> void:
	var fi = ui.g.finds
	if fi.found() == 0:
		list.add_child(ui.lbl(L.t("book_finds_d"), FestCard.pt(ui, UI.F_S), UI.TEAK, true))
	for pg: String in Finds.PAGES:
		var tiles: Array = []
		var shades: Array = []
		for k: Dictionary in Finds.KINDS:
			if Finds.page(k) != pg:
				continue
			var id := str(k["id"])
			if fi.has(id):
				tiles.append({"icon": "fd_" + id, "name": Finds.tx(k["n"]), "cb": func() -> void: _find(ui, k, fi.got[id])})
			else:
				shades.append({"icon": "fd_" + id, "cb": func() -> void: CardView.show_page(ui, {"icon": "fd_" + id, "shade": true, "name": L.t("fd_unknown"), "line": fi.hint(k), "body": ""})})
		_head(ui, list, L.t("fd_pg_" + pg), tiles.size(), tiles.size() + shades.size())
		grid(ui, list, w, tiles, shades, 3)

static func _find(ui: UI, k: Dictionary, e: Array) -> void:
	var bits: PackedStringArray = [L.t("fd_times", [int(e[0])])]
	if int(e[1]) > 0:
		bits.append(L.t("fd_longest", [int(e[1])]))
	bits.append(L.t("day", [int(e[2])]))
	CardView.show_page(ui, {"icon": "fd_" + str(k["id"]), "name": Finds.tx(k["n"]), "line": CardLines.first(Finds.tx(k["d"])), "body": Finds.tx(k["d"]), "extra": " · ".join(bits)})

# ---------- the tiles ----------

static func _head(ui: UI, list: VBoxContainer, word: String, n := -1, of := 0) -> void:
	var h := ui.hbox(8)
	list.add_child(h)
	h.add_child(ui.lbl(word, FestCard.pt(ui, 20), UI.MAROON))
	if n >= 0:
		var c := ui.lbl("%d/%d" % [n, of], FestCard.pt(ui, 15), UI.TEAK)
		c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(c)

## Tiles of {art | icon, name, small, new, cb}, three to five in a row; then of `shades` as many as end the row begun, or one row (`most` at most).
static func grid(ui: UI, list: VBoxContainer, w: float, tiles: Array, shades: Array, most := 5) -> void:
	var cols := clampi(int((w + 8.0) / FestCard.pt(ui, 116)), 3, 5)
	var side := floorf((w - 8.0 * (cols - 1)) / cols)
	var g := GridContainer.new()
	g.columns = cols
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list.add_child(g)
	for t: Dictionary in tiles:
		g.add_child(_tile(ui, t, side, false))
	var few := posmod(-tiles.size(), cols)
	if few == 0:
		few = cols
	few = mini(mini(few, most), shades.size())
	if shades.size() > few and shades[0].has("cb"):
		few = mini(few, cols - 1 - tiles.size() % cols)   # (the last place of the row is for the number)
	for k in few:
		g.add_child(_tile(ui, shades[k], side, true))
	if shades.size() > few and shades[few].has("cb"):   # each of these answers (where to look for it): the number brings them all
		var rest := GridContainer.new()
		rest.columns = cols
		for k: String in ["h_separation", "v_separation"]:
			rest.add_theme_constant_override(k, 8)
		rest.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for k in range(few, shades.size()):
			rest.add_child(_tile(ui, shades[k], side, true))
		list.add_child(rest)
		CardView.fold(ui, g, [], [rest], "+%d" % (shades.size() - few))
	elif shades.size() > few:
		var more := ui.lbl("+%d" % (shades.size() - few), FestCard.pt(ui, 16), Color(UI.TEAK, 0.75))
		more.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		more.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		more.set_meta("rest", true)
		list.add_child(more)

static func _tile(ui: UI, t: Dictionary, side: float, shade: bool) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", ui.sbox(Color(UI.PAPER2, 0.45) if shade else Color("fff8e6"), UI.R_BTN, Color(UI.TEAK, 0.12 if shade else 0.3), 1, 4))
	p.custom_minimum_size = Vector2(side, 0)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.set_meta("tile", str(t.get("art", t.get("icon", ""))))
	p.set_meta("shade", shade)
	var v := ui.vbox(2)
	p.add_child(v)
	var px := side - 10.0
	var pic: Control
	if t.has("art"):
		pic = CardArt.rect(ui, t["art"], px, shade)
	else:
		pic = CenterContainer.new()
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic.custom_minimum_size = Vector2(px, px * 0.62)
		var ic := ui.icon(t["icon"], int(px * 0.6))
		if shade:
			ic.self_modulate = Color(0, 0, 0, 0.2)
		pic.add_child(ic)
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(pic)
	for e: Array in [["name", 15, UI.INK], ["small", 13, UI.TEAK]]:
		if t.has(e[0]):
			var l := ui.lbl(t[e[0]], FestCard.pt(ui, e[1]), e[2], true)   # (a long name takes two lines, it is not cut)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.custom_minimum_size.x = px
			v.add_child(l)
	if t.has("cb"):
		ui.tappable(p, t["cb"], true)
	if t.has("new"):
		_dot(ui, p, t["new"])
	return p

## The small dot of something not looked at yet; it goes as soon as it has been.
static func _dot(ui: UI, p: PanelContainer, on: Callable) -> void:
	if not on.call():
		return
	var d := Control.new()
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	d.set_meta("dot", true)
	d.draw.connect(func() -> void:
		d.draw_circle(Vector2(d.size.x - 7.0, 7.0), 6.0, UI.PAPER, true, -1.0, true)
		d.draw_circle(Vector2(d.size.x - 7.0, 7.0), 4.5, UI.MAROON.lightened(0.15), true, -1.0, true))
	p.add_child(d)
	ui.updaters.append(func() -> void:
		if is_instance_valid(d):
			d.visible = on.call())
