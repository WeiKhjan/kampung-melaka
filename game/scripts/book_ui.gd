class_name BookUI
extends RefCounted
## What the interface shows of the kampung's memory (Story): the book (chronicle, culture cards found, treasures,
## milestones), a villager's life page, the name picker, the welcome-back card, and the photograph.
## Made anew with every UI.rebuild(), so what must outlive a turn of the screen is static.

const TABS := [["log", "quest"], ["cards", "book"], ["finds", "ikan"], ["goods", "gift"], ["miles", "star"], ["album", "camera"]]
const GROUP_ICON := {"building": "home", "festival": "star", "legend": "book", "wildlife": "tree", "food": "food", "craft": "build", "game": "fun", "people": "people", "history": "map"}
const MILE_ICON := {"pop": "people", "day": "sun", "kinds": "star", "weddings": "heart", "births": "smile", "meals": "food", "keris": "shield", "trades": "trade",
	"happy": "smile", "seri": "star", "comm": "harmony", "cards": "book", "goods": "gift", "photos": "camera", "friends": "heart", "errands": "quest", "places": "home", "found": "fd_kembung"}

static var tab := "log"
static var life_pid := 0          # whose life page is open (for a turn of the screen)
static var gone_rec := {}         # ...and which of those who have died
static var pick_a := 0
static var pick_b := 0

var ui: UI
var g: Game
var st: Story
var btn: Button                   # the book's button in the bottom bar
var _fresh := -1
var album: AlbumUI                # the last tab: the album that fills itself
var _busy := false                # a photograph is being taken
var _note: PanelContainer

func _init(u: UI) -> void:
	ui = u
	g = u.g
	st = g.story
	album = AlbumUI.new(u)

## The kampung's name: the player's, or the place's.
func title() -> String:
	return st.name if st.name != "" else UI.site_name()

## Called with the interface's own refresh: the button says when there is something new to read.
func refresh() -> void:
	var n := st.fresh + g.album.fresh
	if btn == null or not is_instance_valid(btn) or n == _fresh:
		return
	_fresh = n
	btn.text = L.t("book") + (" •" if _fresh > 0 else "")
	btn.add_theme_color_override("font_color", UI.GOLD if _fresh > 0 else UI.CREAM)

# ---------- the book ----------

func open(which := "") -> void:
	if which != "":
		tab = which
	ui._open("book", title(), "book")
	st.fresh = 0
	var w := ui._sheet_w() - 24.0
	var tabs := ui.hbox(6)
	ui.sheet_body.add_child(tabs)
	for t: Array in TABS:
		var id: String = t[0]
		var word := L.t("book_" + id) if w >= 560.0 or id == tab else ""
		if id == "album" and g.album.fresh > 0 and id != tab:   # a new picture: a dot, and nothing more
			word += " •" if word != "" else "•"
		var b := ui.ibtn(t[1], func() -> void:
			AlbumUI.big = ""
			AlbumUI.page = -1
			open(id), 0 if id == tab else 1, word, 24)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if id == "finds":
			b.icon = ui.tex_of("fd_kembung", 24, true)
		tabs.add_child(b)
	if tabs.get_combined_minimum_size().x > w:   # six words are too many here: only the open one says its name
		for k in TABS.size():
			if TABS[k][0] != tab:
				var b := tabs.get_child(k) as Button
				b.text = "•" if b.text.ends_with("•") else ""
				if b.text == "":
					b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.scroll_deadzone = 12
	sc.custom_minimum_size = Vector2(0, clampf(ui._sheet_max_h() - 150.0, 160.0, 560.0))
	ui.sheet_body.add_child(sc)
	var list := ui.vbox(6)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(list)
	match tab:
		"album":
			var room := ui._sheet_max_h() - 150.0
			album.show(list, w, room)
			sc.custom_minimum_size.y = clampf(list.get_combined_minimum_size().y, 160.0, room)
			refresh()
		"cards": _cards(list, w)
		"goods": _goods(list)
		"finds": _finds(list, w)
		"miles": _miles(list)
		_: _log(list, w)

func season_rows() -> Array:
	var s := st.season()
	var rows: Array = [UI.row("rain" if s == "ne" else ("sun" if s == "calm" else "cart"), L.t("sea_" + s), "", "sea_%s_d" % s)]
	if st.fruit() and g.day > 1:
		rows.append(UI.row("tree", L.t("durian"), "good", "durian_d"))
	return rows

func _panel(tone := "") -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", ui.sbox(UI.TONE_BG.get(tone, UI.PAPER2), UI.R_BTN, Color(UI.TEAK, 0.35), 1, 7))
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	return p

## What has been caught and found (Finds): a page for each kind, the ones still missing as shadows with a word on
## where and when to look.
func _finds(list: VBoxContainer, w: float) -> void:
	var fi := g.finds
	list.add_child(ui.chip(UI.row("ikan", "%d / %d" % [fi.found(), Finds.total()], "good" if fi.found() >= Finds.total() else ""), UI.F_M))
	list.add_child(ui.lbl(L.t("book_finds_d"), 15, UI.TEAK, true))
	for pg: String in Finds.PAGES:
		var kinds: Array = []
		var have := 0
		for k: Dictionary in Finds.KINDS:
			if Finds.page(k) == pg:
				kinds.append(k)
				have += 1 if fi.has(str(k["id"])) else 0
		list.add_child(ui.lbl("%s  %d / %d" % [L.t("fd_pg_" + pg), have, kinds.size()], 17, UI.MAROON))
		for k: Dictionary in kinds:
			var id := str(k["id"])
			var ok := fi.has(id)
			var p := _panel("good" if ok else "")
			list.add_child(p)
			var h := ui.hbox(10)
			p.add_child(h)
			var pic := ui.pic("fd_" + id, 50)
			if not ok:
				(pic.get_child(0) as CanvasItem).modulate = Color(0.24, 0.17, 0.1, 0.5)
			h.add_child(pic)
			var v := ui.vbox(2)
			v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			h.add_child(v)
			var wide := maxf(120.0, w - 110.0)
			if ok:
				var e: Array = fi.got[id]
				v.add_child(ui.lbl(Finds.tx(k["n"]), 18, UI.INK))
				var d := ui.lbl(Finds.tx(k["d"]), 15, UI.INK, true)
				d.custom_minimum_size = Vector2(wide, 0)
				v.add_child(d)
				var bits: PackedStringArray = [L.t("fd_times", [int(e[0])])]
				if int(e[1]) > 0:
					bits.append(L.t("fd_longest", [int(e[1])]))
				bits.append(L.t("day", [int(e[2])]))
				v.add_child(ui.lbl(" · ".join(bits), 14, UI.TEAK))
			else:
				v.add_child(ui.lbl(L.t("fd_unknown"), 18, UI.TEAK))
				var d := ui.lbl(fi.hint(k), 15, UI.TEAK, true)
				d.custom_minimum_size = Vector2(wide, 0)
				v.add_child(d)

func _log(list: VBoxContainer, w: float) -> void:
	list.add_child(ui.chips_live(season_rows))
	ui.kui.book_panel(list)
	var day := -1
	var box: VBoxContainer = null
	for k in range(st.log.size() - 1, -1, -1):
		var e: Array = st.log[k]
		if int(e[0]) != day:
			day = int(e[0])
			var p := _panel()
			list.add_child(p)
			var h := ui.hbox(10)
			p.add_child(h)
			var dl := ui.lbl(L.t("day", [day]), 15, UI.MAROON)
			dl.custom_minimum_size = Vector2(74, 0)
			dl.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			h.add_child(dl)
			box = ui.vbox(3)
			box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			h.add_child(box)
		var l := ui.lbl(st.text(e), 17, UI.INK, true)
		l.custom_minimum_size = Vector2(maxf(120.0, w - 120.0), 0)
		box.add_child(l)
	if st.log.is_empty():
		list.add_child(ui.lbl(L.t("book_empty"), UI.F_M, UI.TEAK, true))

## What has been seen happen here (Threads): no count of what is missing, these are memories and not a collection.
func _tales(list: VBoxContainer) -> void:
	var th: Threads = g.fest.threads if g.fest != null else null
	if th == null or th.seen.is_empty():
		return
	var hd := ui.hbox(6)
	list.add_child(hd)
	hd.add_child(ui.icon("star", 22))
	hd.add_child(ui.lbl(L.t("book_tales"), 18, UI.MAROON))
	list.add_child(ui.lbl(L.t("book_tales_d"), 15, UI.TEAK, true))
	var ids: Array = th.seen.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return int(th.seen[a][0]) < int(th.seen[b][0]) if int(th.seen[a][0]) != int(th.seen[b][0]) else a < b)
	var fl := ui.flow(6, 6)
	list.add_child(fl)
	for id: String in ids:
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", ui.sbox(UI.CREAM, UI.R_CHIP, Color(UI.TEAK, 0.5), 1, 6))
		p.mouse_filter = Control.MOUSE_FILTER_PASS
		p.add_child(ui.lbl(Threads.title(id), 16, UI.INK))
		fl.add_child(p)
		var tid: String = id
		ui.tappable(p, func() -> void: ui.show_card(Threads.title(tid), Threads.body(tid), L.t("book_tale_seen", [int(th.seen[tid][0]), int(th.seen[tid][1])])), true)

func _cards(list: VBoxContainer, _w: float) -> void:
	_tales(list)
	list.add_child(ui.chip(UI.row("book", "%d / %d" % [st.seen.size(), st.cards_total()], "good" if st.seen.size() >= st.cards_total() else ""), UI.F_M))
	list.add_child(ui.lbl(L.t("book_cards_d"), 15, UI.TEAK, true))
	for grp: String in Cards.GROUPS:
		var ids := Cards.ids(grp)
		var n := 0
		for id in ids:
			if st.seen.has(id):
				n += 1
		var hd := ui.hbox(6)
		list.add_child(hd)
		hd.add_child(ui.icon(GROUP_ICON.get(grp, "book"), 22))
		hd.add_child(ui.lbl("%s  %d/%d" % [L.t("cg_" + grp), n, ids.size()], 18, UI.MAROON))
		var fl := ui.flow(6, 6)
		list.add_child(fl)
		for id in ids:
			var known: bool = st.seen.has(id)
			var p := PanelContainer.new()
			p.add_theme_stylebox_override("panel", ui.sbox(UI.CREAM if known else Color(UI.PAPER2, 0.6), UI.R_CHIP, Color(UI.TEAK, 0.5 if known else 0.2), 1, 6))
			p.mouse_filter = Control.MOUSE_FILTER_PASS
			p.add_child(ui.lbl(Cards.title(id, L.lang) if known else "？", 16, UI.INK if known else Color(UI.INK, 0.35)))
			fl.add_child(p)
			if known:
				var cid: String = id
				ui.tappable(p, func() -> void: ui.show_card(Cards.title(cid, L.lang), Cards.body(cid, L.lang), Cards.era(cid, L.lang)), true)

func _goods(list: VBoxContainer) -> void:
	list.add_child(ui.chip(UI.row("gift", "%d / %d" % [st.goods.size(), Story.GOODS_ORDER.size()], "good" if st.goods.size() >= Story.GOODS_ORDER.size() else ""), UI.F_M))
	list.add_child(ui.lbl(L.t("book_goods_d"), 15, UI.TEAK, true))
	for id: String in Story.GOODS_ORDER:
		var known: bool = st.goods.has(id)
		var from := st.good_from(id)
		var p := _panel("good" if known else "")
		list.add_child(p)
		var h := ui.hbox(10)
		p.add_child(h)
		var ic := ui.icon("gift", 30)
		ic.modulate.a = 1.0 if known else 0.3
		h.add_child(ic)
		var v := ui.vbox(0)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(v)
		v.add_child(ui.lbl(st.good_title(id) if known else "？", 19, UI.INK if known else Color(UI.INK, 0.4)))
		v.add_child(ui.lbl(L.t("goods_from", [L.t("land_" + from)]), 14, UI.TEAK, true))
		if known:
			h.add_child(ui.lbl(L.t("day", [int(st.goods[id])]), 14, UI.TEAK))
			var gid := id
			ui.tappable(p, func() -> void: ui.show_card(st.good_title(gid), st.good_body(gid), L.t("goods_from", [L.t("land_" + st.good_from(gid))])), true)

func _miles(list: VBoxContainer) -> void:
	list.add_child(ui.chip(UI.row("star", "%d / %d" % [st.done.size(), Story.MILES.size()], "good" if st.done.size() >= Story.MILES.size() else ""), UI.F_M))
	list.add_child(ui.lbl(L.t("book_miles_d"), 15, UI.TEAK, true))
	for pass_ in 2:   # what is still ahead first, then what has been reached
		for m: Array in Story.MILES:
			var ok: bool = st.done.has(m[0])
			if ok != (pass_ == 1):
				continue
			var goal := int(m[2]) if m[1] != "cards" else mini(int(m[2]), st.cards_total())
			var p := _panel("good" if ok else "")
			list.add_child(p)
			var h := ui.hbox(10)
			p.add_child(h)
			h.add_child(ui.icon("ok" if ok else MILE_ICON.get(m[1], "star"), 28))
			var v := ui.vbox(2)
			v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			h.add_child(v)
			v.add_child(ui.lbl(L.t("ms_" + str(m[1]), [goal]), 18, UI.INK, true))
			if ok:
				v.add_child(ui.lbl(L.t("day", [int(st.done[m[0]])]), 14, UI.TEAK))
			else:
				var have := mini(st.value(m[1]), goal)
				var bar := ProgressBar.new()
				bar.show_percentage = false
				bar.max_value = goal
				bar.value = have
				bar.custom_minimum_size = Vector2(0, 8)
				bar.add_theme_stylebox_override("background", ui._bar_box(Color(UI.TEAK, 0.25)))
				bar.add_theme_stylebox_override("fill", ui._bar_box(UI.JADE))
				bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
				v.add_child(bar)
				v.add_child(ui.lbl("%d / %d" % [have, goal], 14, UI.TEAK))
			h.add_child(ui.chip(UI.row("emas", "+%d" % int(m[3]), "good" if ok else ""), 16, true))

# ---------- a villager's life ----------

func _who(pid: int) -> Agents.Unit:
	return g.agents.by_pid(pid)

func _link(to: Container, key: String, u: Agents.Unit, glyph: String) -> void:
	var p := _panel()
	to.add_child(p)
	var h := ui.hbox(8)
	p.add_child(h)
	h.add_child(ui.icon(glyph, 24))
	var l := ui.lbl(L.t(key, [g.agents.name_of(u)]), 18, UI.INK, true)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	h.add_child(ui.icon("right", 18))
	ui.tappable(p, func() -> void: open_life(u), true)

func _line(to: Container, glyph: String, text: String) -> void:
	var h := ui.hbox(8)
	to.add_child(h)
	var ic := ui.icon(glyph, 22)
	ic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(ic)
	var l := ui.lbl(text, 17, UI.INK, true)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)

func open_life(u: Agents.Unit) -> void:
	if u == null or u.gone:
		return
	var a := g.agents
	ui._open("life", a.name_of(u), "c_" + u.comm if u.comm != "" else "people")
	life_pid = u.pid
	var body := ui.sheet_body
	var hd := ui.hbox(12)
	body.add_child(hd)
	hd.add_child(ui.pic(Walk.face_key(u), 84, true))
	var hv := ui.vbox(4)
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hd.add_child(hv)
	hv.add_child(ui.chips_live(func() -> Array:
		if u.gone:
			return []
		var m := Talk.mood(g, u)
		var rows: Array = [UI.row("c_" + u.comm, L.t("c_" + u.comm)), UI.row(str(m[0]), L.t(str(m[1])), str(m[2]))]
		if u.age == 0:
			rows.append(UI.row("smile", L.t("life_child")))
		elif u.age == 2:
			rows.append(UI.row("sit", L.t("life_elder")))
		else:
			rows.append(UI.row("star", L.t("trait_" + Talk.trait_of(u))))
		return rows, 16))
	var doing := ui.lbl("", 17, UI.TEAK, true)
	hv.add_child(doing)
	var acts := ui.hbox(GAPS)
	# what they are saying
	var qp := PanelContainer.new()
	qp.add_theme_stylebox_override("panel", ui.sbox(UI.CREAM, UI.R_BTN, Color(UI.TEAK, 0.4), 1, 9))
	body.add_child(qp)
	var qh := ui.hbox(8)
	qp.add_child(qh)
	var qi := ui.icon("chat", 24)
	qi.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	qh.add_child(qi)
	var say := ui.lbl("", 18, UI.INK, true)
	say.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	say.custom_minimum_size = Vector2(0, 46)
	qh.add_child(say)
	ui.updaters.append(func() -> void:
		if not is_instance_valid(say):
			return
		if u.gone:   # they have left the kampung, or died, while their page was read: nobody to go to any more
			acts.visible = false
			return
		doing.text = L.t(Life.doing(u))
		var asleep := u.anim == "sleep" or not is_instance_valid(u.node) or not u.node.visible
		var t := "…" if asleep else "“%s”" % Talk.line(g, u, int(Luck.ms() / 9000.0))
		if say.text != t:
			say.text = t)
	# their story so far
	var facts := ui.vbox(6)
	body.add_child(facts)
	if u.role == "kin":
		_line(facts, "home", L.t("life_kin_child" if u.age == 0 else "life_kin_elder"))
	elif u.kid != 0:
		_line(facts, "smile", L.t("life_born", [maxi(1, u.since)]))
	elif u.since == 0:
		_line(facts, "star", L.t("life_founder"))
	elif u.since > 0:
		_line(facts, "walk", L.t("life_since", [u.since]))
	else:
		_line(facts, "clock", L.t("life_old"))
	if u.pid > 0:
		_line(facts, "sun", L.t("hy_age", [g.hayat.years(u)]))
	if u.since > 0 and g.day > u.since and u.kid == 0:
		_line(facts, "clock", L.t("life_days", [g.day - u.since]))
	if u.role != "kin":
		_line(facts, "worker", L.t("life_work", [L.t("b_" + u.work.id)]) if u.work != null else L.t("life_nowork"))
	_line(facts, "bed", L.t("life_home", [L.t("b_" + u.home.id)]) if u.home != null else L.t("life_nohome"))
	var mate := _who(u.wed)
	if mate != null:
		_link(facts, "life_wed", mate, "heart")
	var parent := _who(u.kid)
	if parent != null:
		_link(facts, "life_kid", parent, "people")
	for m in a.folk:
		if m.kid == u.pid and u.pid > 0 and not m.gone:
			_link(facts, "life_parent", m, "smile")
	_road(body, u)
	body.add_child(acts)
	var fb := ui.ibtn("eye", func() -> void:
		ui.close_sheet()
		ui.main.walk.open(u)
		ui.main.walk.follow(), 2, L.t("follow"), 24)
	fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	acts.add_child(fb)
	if g.bonds.can_be_me(u) and not g.bonds.is_me(u):
		var mb := ui.ibtn("hero", func() -> void:
			ui.main.walk.become(u)
			open_life(u), 1, L.t("me_make"), 24)
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		acts.add_child(mb)
	elif g.bonds.my_unit() != null and g.bonds.can_know(u):
		hv.add_child(Meet.hearts(ui, g.bonds.level(u)))

const GAPS := 8

# ---------- the player's own villager ----------

## Who one is here: the errand in hand, the friends made, the places seen.
func open_me() -> void:
	var bo := g.bonds
	var u := bo.my_unit()
	if u == null:
		return
	ui._open("me", g.agents.name_of(u), "hero")
	var body := ui.sheet_body
	var hd := ui.hbox(12)
	body.add_child(hd)
	hd.add_child(ui.pic(Walk.face_key(u), 84, true))
	var hv := ui.vbox(4)
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hd.add_child(hv)
	var been := bo.seen_places()
	var rows := ui.flow(6, 6)
	hv.add_child(rows)
	for r: Dictionary in [UI.row("heart", L.t("me_friends", [bo.circle().filter(func(o: Agents.Unit) -> bool: return bo.level(o) >= 2).size()])), UI.row("quest", L.t("me_errands", [bo.runs])), UI.row("home", L.t("me_places", been))]:
		rows.add_child(ui.chip(r, 16))
	var acts := ui.hbox(GAPS)
	body.add_child(acts)
	if ui.main.walk.mode != "walk":
		var wb := ui.ibtn("walk", func() -> void:
			ui.close_sheet()
			ui.main.walk.as_me(), 2, L.t("walk_as"), 24)
		wb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		acts.add_child(wb)
	var lb := ui.ibtn("book", func() -> void: open_life(u), 1, L.t("me_life"), 24)
	lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	acts.add_child(lb)
	var thread: Array = g.hayat.thread(u)   # the crossroads they stand at, or the promise they are keeping
	if not thread.is_empty():
		var tp := _panel("warn")
		body.add_child(tp)
		var th := ui.hbox(8)
		tp.add_child(th)
		th.add_child(ui.icon(str(thread[0]), 26))
		th.add_child(ui.lbl(str(thread[1]), 17, UI.INK, true))
	var ep := _panel()
	body.add_child(ep)
	var eh := ui.hbox(8)
	ep.add_child(eh)
	eh.add_child(ui.icon("quest", 26))
	var todo := Parley.todo(g)
	eh.add_child(ui.lbl(todo if todo != "" else L.t("me_noerr"), 17, UI.INK, true))
	if todo != "":
		eh.add_child(ui.ibtn("close", func() -> void:
			bo.drop()
			open_me(), 1))
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.scroll_deadzone = 12
	body.add_child(sc)
	var list := ui.vbox(6)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(list)
	var circle := bo.circle()
	if circle.is_empty():
		list.add_child(ui.lbl(L.t("me_nofriends"), 16, UI.TEAK, true))
	for o: Agents.Unit in circle:
		var p := _panel()
		list.add_child(p)
		var h := ui.hbox(8)
		p.add_child(h)
		h.add_child(ui.pic(Walk.face_key(o), 40, true))
		var v := ui.vbox(0)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(v)
		v.add_child(ui.lbl(g.agents.name_of(o), 17, UI.MAROON))
		v.add_child(Meet.hearts(ui, bo.level(o)))
		h.add_child(ui.icon("right", 18))
		ui.tappable(p, func() -> void: open_life(o), true)
	sc.custom_minimum_size = Vector2(0, minf(list.get_combined_minimum_size().y, maxf(90.0, ui._sheet_max_h() - 300.0)))

## Their road through life (Hayat): what they have in hand, what life has made of them, whom they are close to, and
## the crossroads behind them with what came of each.
func _road(body: Container, u: Agents.Unit) -> void:
	var hy := g.hayat
	var thread: Array = hy.thread(u)
	var marks := hy.marks(u)
	var near: Array = hy.close_to(u)
	var road: Array = hy.road(u)
	if thread.is_empty() and marks.is_empty() and near.is_empty() and road.is_empty():
		return
	body.add_child(ui.lbl(L.t("hy_road"), 19, UI.MAROON))
	if not thread.is_empty():
		var p := _panel("warn")
		body.add_child(p)
		var h := ui.hbox(8)
		p.add_child(h)
		h.add_child(ui.icon(str(thread[0]), 24))
		var l := ui.lbl(str(thread[1]), 17, UI.INK, true)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
	_chips(body, marks)
	if not near.is_empty():
		var names: PackedStringArray = []
		for m: Agents.Unit in near:
			names.append(g.agents.name_of(m))
		_line(body, "heart", L.t("hy_near", [", ".join(names)]))
	for e: Array in road:
		_line(body, "check" if e[0] else "warn", "%s · %s — %s" % [L.t("hy_day", [e[1]]), e[2], e[3]])

func _chips(body: Container, marks: PackedStringArray) -> void:
	if marks.is_empty():
		return
	var fl := ui.flow(6, 6)
	body.add_child(fl)
	for m: String in marks:
		var chip := PanelContainer.new()
		chip.add_theme_stylebox_override("panel", ui.sbox(UI.PAPER2, UI.R_BTN, Color(UI.TEAK, 0.45), 1, 5))
		chip.add_child(ui.lbl(m, 15, UI.TEAK))
		fl.add_child(chip)

## A life that is over (Hayat.gone): who they were, how it ended, what life had made of them, the turns it took and
## the crossroads on the way; and whoever is left to walk on as.
func open_memorial(rec: Dictionary) -> void:
	var hy := g.hayat
	var name := st.word(str(rec["tok"]))
	ui._open("memorial", name, "c_" + str(rec["comm"]))
	life_pid = 0
	gone_rec = rec
	var body := ui.sheet_body
	var hd := ui.hbox(12)
	body.add_child(hd)
	hd.add_child(ui.pic(str(rec["face"]), 84, true))
	var hv := ui.vbox(4)
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hd.add_child(hv)
	hv.add_child(ui.lbl(L.t("hm_title", [name]), 20, UI.MAROON, true))
	hv.add_child(ui.lbl(hy.died_text(rec), 16, UI.TEAK, true))
	var facts := ui.vbox(6)
	body.add_child(facts)
	for e: Array in hy.told_life(rec):
		_line(facts, str(e[0]), str(e[1]))
	_chips(body, hy.marks_of(rec))
	var turns: Array = hy.turns_of(rec)
	var road: Array = hy.road_of(rec["path"], str(rec["tok"]))
	if not turns.is_empty() or not road.is_empty():
		body.add_child(ui.lbl(L.t("hy_road"), 19, UI.MAROON))
	for e: Array in turns:
		_line(body, "star", "%s · %s" % [L.t("hy_day", [e[0]]), e[1]])
	for e: Array in road:
		_line(body, "check" if e[0] else "warn", "%s · %s — %s" % [L.t("hy_day", [e[1]]), e[2], e[3]])
	var h := hy.heir_of(rec)
	if h != null and ui.main.walk.can_walk(h):
		var wb := ui.ibtn("walk", func() -> void:
			ui.close_sheet()
			ui.main.walk.close()
			ui.main.walk.open(h)
			ui.main.walk.walk(), 2, L.t("hm_walk_on", [g.agents.name_of(h)]), 24)
		wb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		body.add_child(wb)

## In the kampung's page: the faces of those who have died, newest first; a tap tells their life.
func gone_row(to: Container) -> void:
	var l: Array = g.hayat.gone
	if l.is_empty():
		return
	var fr := ui.hbox(6)
	fr.add_child(ui.icon("book", 22))
	for k in range(l.size() - 1, -1, -1):
		if fr.get_child_count() > 8:
			break
		var rec: Dictionary = l[k]
		var pc := ui.pic(str(rec["face"]), 40, true)
		pc.modulate = Color(0.82, 0.82, 0.82)
		pc.tooltip_text = st.word(str(rec["tok"]))
		ui.tappable(pc, func() -> void: open_memorial(rec))
		fr.add_child(pc)
	to.add_child(fr)

## After a turn of the screen: the life page that was open, if they are still here.
func reopen_life() -> void:
	var u := _who(life_pid)
	if u != null:
		open_life(u)

# ---------- the kampung's name ----------

func open_name() -> void:
	ui._open("name", L.t("name_title"), "map")
	var body := ui.sheet_body
	var now := "%s %s" % [Story.NAME_A[pick_a], Story.NAME_B[pick_b]]
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", ui.sbox(UI.CREAM, UI.R_BTN, UI.GOLD.darkened(0.15), 2, 10))
	body.add_child(p)
	var nl := ui.lbl(now, 26, UI.MAROON)
	nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(nl)
	body.add_child(ui.lbl(L.t("name_d"), 15, UI.TEAK, true))
	for part in 2:
		var fl := ui.flow(6, 6)
		body.add_child(fl)
		var words: Array = Story.NAME_A if part == 0 else Story.NAME_B
		for k in words.size():
			var on := k == (pick_a if part == 0 else pick_b)
			var b := ui.btn(str(words[k]), func() -> void:
				if part == 0:
					pick_a = k
				else:
					pick_b = k
				open_name(), 0 if on else 1, 17)
			b.custom_minimum_size = Vector2(0, UI.TOUCH)
			fl.add_child(b)
		if part == 0:
			body.add_child(HSeparator.new())
	var acts := ui.hbox(GAPS)
	body.add_child(acts)
	var rb := ui.ibtn("back", func() -> void:
		st.name = ""
		g.save_game()
		ui.close_sheet()
		ui._dirty = true, 1, UI.site_name(), 22)
	rb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rb.clip_text = true
	acts.add_child(rb)
	var ok := ui.ibtn("check", func() -> void:
		if st.name != now:
			st.name = now
			st.note("named", [now])
			g.save_game()
		ui.close_sheet()
		ui.toast(L.t("named", [now]), 2)
		ui._dirty = true, 2, L.t("done"), 22)
	ok.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	acts.add_child(ok)

## Opens the picker on the name the kampung has now, if it is one of the picker's.
func pick_name() -> void:
	var parts := st.name.split(" ")
	if parts.size() == 2 and Story.NAME_A.has(parts[0]) and Story.NAME_B.has(parts[1]):
		pick_a = Story.NAME_A.find(parts[0])
		pick_b = Story.NAME_B.find(parts[1])
	open_name()

# ---------- welcome back ----------

## After a save is read: how long the player was away, what the stores gained, and what happened meanwhile.
func welcome() -> void:
	var gains: Dictionary = g.offline_gain
	if gains.is_empty() and st.news.is_empty() and st.away < 600.0:
		return
	var lines: PackedStringArray = []
	if st.away >= 90.0:
		lines.append(L.t("away_for", [Story.span(st.away)]))
	for n: Array in st.news:
		lines.append("· " + L.t(str(n[0]), n[1]))
	if st.news.is_empty() and gains.is_empty():
		lines.append(L.t("away_quiet"))
	ui._card(L.t("welcome_back"), "\n".join(lines), "", gains)
	album.on_card(ui._card_box, "\n".join(lines), gains.size())
	g.offline_gain = {}
	st.news = []
	st.away = 0.0

# ---------- the photograph ----------

## A small line under the buttons that are left when the interface is hidden.
func note(text: String) -> void:
	if _note != null and is_instance_valid(_note):
		_note.queue_free()
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", ui.sbox(Color(UI.PAPER, 0.94), UI.R_CHIP, UI.TEAK, 2, 7))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := ui.lbl(text, 16, UI.INK, true)
	l.custom_minimum_size = Vector2(minf(300.0, ui._vp.x - 40.0), 0)
	p.add_child(l)
	ui.root.add_child(p)
	p.reset_size()
	p.position = Vector2(ui._vp.x - p.size.x - 8.0 - ui._side.y, ui.watch_box.position.y + ui.watch_box.size.y + 6.0)
	_note = p
	var tw := p.create_tween()
	tw.tween_interval(3.5)
	tw.tween_property(p, "modulate:a", 0.0, 0.6)
	tw.tween_callback(p.queue_free)

## The picture as it is on the screen, with the kampung's name in the corner, written to the device's pictures
## (the browser's downloads on the web).
func photo() -> void:
	if _busy:
		return
	_busy = true
	var img := await view()
	_busy = false
	if img == null or img.is_empty():
		note(L.t("photo_fail"))
		return
	var file := "kampung_%s.png" % Time.get_datetime_string_from_system().replace(":", "").replace("-", "").replace("T", "_")
	var where := save_image(img, file)
	if where == "":
		note(L.t("photo_fail"))
		return
	ui.main.sfx.play("camera")
	_flash()
	st.photos += 1
	var parts := where.split("/")   # only the end of a long path: the folder and the file
	note(L.t("photo_saved", ["…/" + "/".join(parts.slice(maxi(0, parts.size() - 3))) if parts.size() > 3 else where]))

## What the photograph shows. Whoever or whatever it is of is sharp and the background soft (PhotoLens), if the player likes.
func view() -> Image:
	var walk: Walk = ui.main.walk
	ui.watch_box.visible = false
	ui.tour_cap.visible = false   # (sitting back: the photograph has its own caption)
	if _note != null and is_instance_valid(_note):
		_note.visible = false
	walk.shy = true
	var cap := PanelContainer.new()
	cap.add_theme_stylebox_override("panel", ui.sbox(Color(UI.PAPER, 0.9), UI.R_CHIP, UI.TEAK, 2, 8))
	var cv := ui.vbox(0)
	cap.add_child(cv)
	cv.add_child(ui.lbl(title(), 20, UI.MAROON))
	cv.add_child(ui.lbl("%s · %s" % [L.t("day", [g.day]), L.t("era%d" % g.istana_lvl())], 14, UI.TEAK))
	ui.root.add_child(cap)
	cap.reset_size()
	cap.position = Vector2(12.0 + ui._side.x, ui._vp.y - cap.size.y - 12.0 - ui._inset_b)
	var tree := ui.get_tree()
	await tree.process_frame
	await RenderingServer.frame_post_draw
	var img: Image
	if PhotoLens.on(ui.main):   # the background goes soft (never on the screen itself)
		await tree.process_frame
		img = PhotoLens.take(ui.main, PhotoLens.of_view(ui.main))
		if img == null:
			await RenderingServer.frame_post_draw
	if img == null:
		img = ui.get_viewport().get_texture().get_image()
	cap.queue_free()
	walk.shy = false
	ui.watch_box.visible = ui.hidden and ui.title == null
	ui.tour_cap.visible = ui.main.moments != null and ui.main.moments.touring
	return img

## Returns where the picture went ("" = nowhere).
static func save_image(img: Image, file: String) -> String:
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(img.save_png_to_buffer(), file, "image/png")
		return file
	var dir := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	if dir != "":
		dir = dir.path_join("KampungMalaysia")
		if DirAccess.make_dir_recursive_absolute(dir) == OK and img.save_png(dir.path_join(file)) == OK:
			return dir.path_join(file)
	# no way into the device's pictures (no permission, or no such folder): keep it with the game's own files
	DirAccess.make_dir_recursive_absolute("user://photos")
	if img.save_png("user://photos/" + file) == OK:
		return ProjectSettings.globalize_path("user://photos/" + file)
	return ""

func _flash() -> void:
	var f := ColorRect.new()
	f.color = Color(1, 1, 1, 0.7)
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.root.add_child(f)
	var tw := f.create_tween()
	tw.tween_property(f, "color:a", 0.0, 0.35)
	tw.tween_callback(f.queue_free)
