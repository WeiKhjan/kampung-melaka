class_name HomeNote
extends RefCounted
## Whoever plays in a phone's browser is invited, now and then, to put the game on the home screen: a small card at the foot of
## the title, like the one that suggests turning the phone (TurnNote); the two never stand there together. What the browser
## can do is found out by the page (kmHome in web/shell.html):
##   ask    Android: the browser has offered to put it there. One button opens the browser's own question. The offer often comes
##          only after half a minute, so here the card may also come in a calm moment of play.
##   ios    iPhone, iPad: only the player can do it. Two taps are shown, with the signs to look for. An app on that home screen
##          begins with an empty store: a kampung played in the browser has to be taken along with its code (Cloud), and the
##          app's own first page asks for one (UI.ask_code).
##   menu   Firefox on Android: the same by hand.
##   inapp  The page was opened inside another app, which can do none of it: how to get to a real browser. Said once.
##   wait   Android, no offer (yet, or the game is there already): no card, but the tile in Settings shows how.
##   desk   A computer whose browser offers it: only the tile.
##   app    It runs from the home screen. have: it was put there just now. "" and these two: not a word.
## At most once a start and three times in all, not two days running, and "Not now" gives a week of peace. Nothing is counted
## anywhere but in the player's own settings.

const T := {
	"head": ["把《甘榜马来西亚》放到主屏幕吧", "Put Kampung Malaysia on your home screen", "Letakkan Kampung Malaysia di skrin utama"],
	"text": ["以后点一下图标就能玩：画面更大，没有网络也能打开。", "One tap opens it, with a bigger picture, even without the internet.", "Satu ketikan membukanya, dengan gambar lebih besar, walaupun tanpa internet."],
	"ios": ["以后点一下图标就能玩，没有网络也能打开。最好现在就放，再开始建甘榜。", "One tap opens it, even without the internet. Best done now, before you begin a kampung.",
		"Satu ketikan membukanya, walaupun tanpa internet. Elok dibuat sekarang, sebelum memulakan kampung."],
	"ios_mine": ["以后点一下图标就能玩，没有网络也能打开。你的甘榜可以用甘榜码带过去。", "One tap opens it, even without the internet. Your kampung can come along with its code.",
		"Satu ketikan membukanya, walaupun tanpa internet. Kampung anda boleh dibawa bersama dengan kodnya."],
	"in_head": ["用 Safari 或 Chrome 打开会更好", "Better in Safari or Chrome", "Lebih baik dalam Safari atau Chrome"],
	"in_text": ["这个页面是在别的应用里打开的。换到浏览器，就能把游戏放到主屏幕。", "This page is open inside another app. In a real browser the game can go on your home screen.",
		"Halaman ini dibuka di dalam aplikasi lain. Dalam pelayar sebenar, permainan ini boleh diletakkan di skrin utama."],
	"yes": ["放上去", "Put it there", "Letakkan"],
	"how": ["教我怎么放", "Show me how", "Tunjukkan caranya"],
	"no": ["先不用", "Not now", "Bukan sekarang"],
	"tile": ["放到主屏幕", "Add to home screen", "Letak di skrin utama"],
	"tile_in": ["用浏览器打开", "Open in a browser", "Buka dalam pelayar"],
	"tile_desk": ["装到这台电脑", "Install on this computer", "Pasang pada komputer ini"],
	# the steps; the phone may speak another language than the game, so the English words stand beside the others
	"ios_1": ["点“共享”（Share）。没看到？先点 •••", "Tap Share. Not there? Tap ••• first.", "Ketik Kongsi (Share). Tiada? Ketik ••• dahulu."],
	"ios_2": ["往下找，选“添加到主屏幕”（Add to Home Screen）", "Scroll down and choose “Add to Home Screen”.", "Skrol ke bawah, pilih “Tambah ke Skrin Utama” (Add to Home Screen)."],
	"ios_3": ["点“添加”（Add），以后就从主屏幕的图标打开", "Tap Add. From then on, open the game from its picture there.", "Ketik Tambah (Add). Selepas itu, buka permainan daripada ikonnya di situ."],
	"menu_1": ["打开浏览器的菜单：三个点，或者 ☰", "Open the browser's menu: three dots, or ☰", "Buka menu pelayar: tiga titik, atau ☰"],
	"menu_2": ["选“添加到主屏幕”（Add to Home screen）或“安装应用”（Install app）", "Choose “Add to Home screen” or “Install app”.", "Pilih “Tambahkan pada Skrin utama” (Add to Home screen) atau “Pasang apl” (Install app)."],
	"menu_3": ["以后就从主屏幕的图标打开。甘榜也会在那里。", "From then on, open the game from its picture there. Your kampung is there too.", "Selepas itu, buka permainan daripada ikonnya di situ. Kampung anda juga ada di sana."],
	"in_1": ["点屏幕边上的三个点", "Tap the three dots at the edge of the screen.", "Ketik tiga titik di tepi skrin."],
	"in_2": ["选“在浏览器中打开”（Open in browser）", "Choose “Open in browser”.", "Pilih “Buka dalam pelayar” (Open in browser)."],
	"link": ["复制网址", "Copy the address", "Salin alamat"],
	# the kampung that stays behind
	"mine": ["带上你的甘榜", "Take your kampung along", "Bawa kampung anda bersama"],
	"mine_ios": ["主屏幕上的游戏有自己的存档，不会自动带上这座甘榜。在那里的第一页点“我有甘榜码”，输入它的码就能接着玩。",
		"The game on the home screen keeps its own kampungs, and this one does not come by itself. Tap “I have a kampung code” on its first page and type in the code.",
		"Permainan di skrin utama menyimpan kampungnya sendiri; yang ini tidak ikut dengan sendirinya. Ketik “Saya ada kod kampung” pada halaman pertamanya dan masukkan kod."],
	"mine_in": ["浏览器有自己的存档，不会自动带上这座甘榜。在那里到“设置 → 云存档”输入它的码，就能接着玩。",
		"The browser keeps its own kampungs, and this one does not come by itself. Type its code in there, under Settings → Cloud save.",
		"Pelayar menyimpan kampungnya sendiri; yang ini tidak ikut dengan sendirinya. Masukkan kodnya di sana, di Tetapan → Simpanan awan."],
	"have": ["我有甘榜码", "I have a kampung code", "Saya ada kod kampung"],
}
const TIMES := 3              # so often in all; inside another app once
const DAY := 86400
const SETTLE := 120.0         # in play not before so many seconds of it
const PATIENCE := 40.0        # seconds it stays up there
const COLUMN := 620.0         # how wide the title's own column is
const BREATH := 1.5           # seconds between it and the next card

static var page := ""         # what the page says can be done (above); checks set it
static var answer := ""       # what came of the browser's own question
static var edge: Array[float] = [0.0, 0.0, 0.0, 0.0]   # what the phone keeps for itself: top, right, bottom, left, as parts of the page's height and width
static var posed := false     # (checks: a demo town, which is never saved, has a code too; and nobody asks the page)
static var asked := 0         # so often the browser was asked to ask (checks)
static var _refused := false  # the browser would not ask: then how it is done by hand
static var _closed := false   # (these outlive the interface, which is made anew when the screen turns)
static var _up := false
static var _at_title := false
static var _shown := 0.0
static var _played := 0.0
static var _rest := 0.0
static var _since := 0.0

var ui: UI
var box: PanelContainer

static func t(key: String) -> String:
	return (T[key] as Array)[L.lang]

func _init(u: UI) -> void:
	ui = u
	listen()

# ---------- the page ----------

static func listen() -> void:
	_since = 0.0
	if OS.has_feature("web") and not posed:
		hear(str(JavaScriptBridge.eval("window.kmHome ? kmHome.tell() : ''", true)))

## "ios||47,0,34,0|390|844": what can be done, what came of the question, the edges, the size of the page.
static func hear(said: String) -> void:
	var p := said.split("|")
	if p.size() != 5:   # (an older page with a newer game)
		page = ""
		return
	page = p[0]
	if p[1] != answer:
		answer = p[1]
		if answer == "no":
			peace(7)
		_refused = answer == "refused"
	if page in ["app", "have"] or answer == "yes":
		if Prefs.told_home < TIMES:   # it is there: never again
			Prefs.told_home = TIMES
			Prefs.save_all()
	var e := p[2].split_floats(",")
	var size := Vector2(maxf(1.0, p[3].to_float()), maxf(1.0, p[4].to_float()))
	if e.size() == 4:
		edge = [clampf(e[0] / size.y, 0.0, 0.3), clampf(e[1] / size.x, 0.0, 0.3), clampf(e[2] / size.y, 0.0, 0.3), clampf(e[3] / size.x, 0.0, 0.3)]

static func peace(days: int) -> void:
	Prefs.home_next = maxi(Prefs.home_next, int(Time.get_unix_time_from_system()) + days * DAY)
	Prefs.save_all()

## A browser, by a player's tap: it opens its own question.
static func ask() -> void:
	asked += 1
	answer = "asking"
	if OS.has_feature("web"):
		JavaScriptBridge.eval("kmHome.ask()", true)

static func copy(text: String) -> void:
	DisplayServer.clipboard_set(text)
	if OS.has_feature("web"):
		JavaScriptBridge.eval("if (navigator.clipboard && navigator.clipboard.writeText) navigator.clipboard.writeText(%s);" % JSON.stringify(text), true)

# ---------- the card ----------

## Is it there, or was it a moment ago? (The other cards wait for that.)
func up() -> bool:
	return _rest > 0.0 or (box != null and is_instance_valid(box) and box.visible)

func due() -> bool:
	if _closed or not page in ["ask", "ios", "menu", "inapp"] or Loading.busy or ui.news._card_up():
		return false
	if not _up and (Prefs.told_home >= (1 if page == "inapp" else TIMES) or Time.get_unix_time_from_system() < Prefs.home_next):
		return false
	var other = ui.turn_note.box
	if other != null and is_instance_valid(other) and other.visible:
		return false
	if ui.title != null:
		return not ui.picking and not ui.cab_picking and not ui.listing and not (is_instance_valid(ui.news._title) and ui.news._title.visible)
	return page == "ask" and _played >= SETTLE and ui.news.calm() and not (ui.news._box != null and ui.news._box.visible) and ui.code_note.box == null

func tick(real: float) -> void:
	_since += real
	if _since >= 1.0:
		listen()
	_rest = maxf(0.0, _rest - real)
	if _refused:
		_refused = false
		steps()
	if _closed and box == null:
		return
	if ui.main.playing:
		_played += real
	if _up and _at_title and ui.title == null:   # the player has gone on to play: that is an answer too
		done()
		return
	var on := due()
	var home: Control = ui.title if ui.title != null else ui.hud
	if box != null and (not is_instance_valid(box) or box.is_queued_for_deletion() or box.get_parent() != home):
		_drop()
	if on and box == null:
		_make(home)
	if box == null:
		return
	box.visible = on
	if not on:
		return
	if not _up:
		_up = true
		_at_title = ui.title != null
		Prefs.told_home += 1
		peace(1)
	var beside := ui.title != null and UI.is_wide(ui._vp)   # a phone held sideways has no room below the title, but at its side
	box.custom_minimum_size = Vector2(clampf((ui._vp.x - COLUMN) * 0.5 - 12.0 - ui._side.y, 300.0, 440.0) if beside else minf(680.0, ui._vp.x - 24.0), 0)
	box.reset_size()
	var low := ui._vp.y - ui._inset_b - 14.0 if ui.title != null else ui.bar.position.y - 10.0
	box.position = Vector2(ui._vp.x - ui._side.y - 12.0 - box.size.x if beside else (ui._vp.x - box.size.x) * 0.5, low - box.size.y)
	if ui.title == null:
		_shown += real
		if _shown > PATIENCE:
			done()

## Not again before the game is started the next time.
func done() -> void:
	_closed = true
	_up = false
	_rest = BREATH
	_drop()

func _drop() -> void:
	if box != null and is_instance_valid(box):
		box.visible = false
		box.queue_free()
	box = null

func not_now() -> void:
	peace(7)
	done()

func yes() -> void:
	done()
	ask()

func how() -> void:
	peace(7)
	done()
	steps()

func _make(home: Control) -> void:
	box = PanelContainer.new()
	box.add_theme_stylebox_override("panel", ui.sbox(UI.PAPER, UI.R_PANEL, UI.GOLD.darkened(0.15), 3, 14))
	home.add_child(box)
	if home == ui.hud:
		ui.hud.move_child(box, ui.sheet.get_index())   # under the panels
	var v := ui.vbox(8)
	box.add_child(v)
	var h := ui.hbox(14)
	v.add_child(h)
	var beside := home == ui.title and UI.is_wide(ui._vp)
	h.add_child(Sign.new("lands", 64.0 if beside else 88.0))
	var words := ui.vbox(4)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(words)
	words.add_child(ui.lbl(t("in_head" if page == "inapp" else "head"), 22 if beside else 27, UI.MAROON, true))
	words.add_child(ui.lbl(t({"inapp": "in_text", "ios": "ios_mine" if ui.g.settled else "ios"}.get(page, "text")), 18 if beside else 21, UI.INK, true))
	var f := ui.flow(UI.GAP, 6)
	(f as FlowContainer).alignment = FlowContainer.ALIGNMENT_END
	v.add_child(f)
	for e: Array in [["yes", yes, 2] if page == "ask" else ["how", how, 2], ["no", not_now, 1]]:
		f.add_child(_button(e[0], e[1], e[2]))

func _button(word: String, does: Callable, kind: int) -> Button:
	var b: Button = ui.btn(t(word), does, kind, 22)
	b.custom_minimum_size = Vector2(150.0, UI.TOUCH + 14.0)
	b.set_meta("does", word)
	return b

# ---------- the steps ----------

## What is to be tapped, and the kampung that would stay behind.
func steps() -> void:
	var inside := page == "inapp"
	ui.show_card(t("in_head" if inside else "head"), "")
	var tall: bool = not UI.is_wide(ui._vp)
	var v: VBoxContainer = ui._card_box
	ui._card_pan.custom_minimum_size.x = minf(660.0, ui._vp.x - 32.0)
	var size := 23 if tall else 20
	var rows := [["dots", "in_1"], ["globe", "in_2"]] if inside else \
		([["share", "ios_1"], ["add", "ios_2"], ["lands", "ios_3"]] if page == "ios" else [["menu", "menu_1"], ["add", "menu_2"], ["lands", "menu_3"]])
	for k in rows.size():
		var h := ui.hbox(12)
		v.add_child(h)
		h.add_child(ui.lbl(str(k + 1), size + 6, UI.MAROON))
		h.add_child(Sign.new(rows[k][0], 64.0 if tall else 54.0))
		var l := ui.lbl(t(rows[k][1]), size, UI.INK, true)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(l)
	if inside:
		var b := _button("link", func() -> void: pass, 1)
		b.size_flags_horizontal = Control.SIZE_SHRINK_END
		b.pressed.connect(func() -> void:
			copy(Cloud.default_server() + "/")
			ui.bubble(L.t("cloud_copied"), b))
		v.add_child(b)
	if page in ["ios", "inapp"] and can_take():
		_take_along(v, size)

## Is there a kampung here that could have a code? (Not a short run, and not without a server.)
func can_take() -> bool:
	var c: Cloud = ui.main.cloud
	return c != null and c.available() and ui.g.settled and ui.g.run == null and (not Game.SAVE_OFF or posed)

func _take_along(v: VBoxContainer, size: int) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", ui.sbox(UI.PAPER2, UI.R_CHIP, Color(0, 0, 0, 0), 0, 10))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(p)
	var w := ui.vbox(6)
	p.add_child(w)
	w.add_child(ui.lbl(t("mine"), size + 1, UI.MAROON, true))
	w.add_child(ui.lbl(t("mine_in" if page == "inapp" else "mine_ios"), size - (1 if size > 20 else 3), UI.INK, true))
	var h := ui.hbox(UI.GAP)
	w.add_child(h)
	var c: Cloud = ui.main.cloud
	if c.code != "":
		_code(h, size)
		if not c.busy and not c.newer:   # the copy in the cloud is brought up to what was played last
			_send()
		return
	var state := ui.lbl("", size - 3, UI.JADE, true)
	var b: Button = ui.ibtn("save", func() -> void: pass, 2, L.t("cloud_get"), 24)
	b.add_theme_font_size_override("font_size", size - 2)
	b.custom_minimum_size.y = UI.TOUCH + 8.0
	b.set_meta("does", "code")
	h.add_child(b)
	h.add_child(state)
	b.pressed.connect(func() -> void:
		if c.busy:
			return
		state.text = L.t("cloud_wait")
		var r: Array = await _send()
		if not is_instance_valid(state):
			return
		if r[0] and c.code != "":
			for k in h.get_children():
				h.remove_child(k)
				k.queue_free()
			_code(h, size)
		else:
			state.text = L.t("cloud_slow" if r[2] == "slow_down" else "cloud_fail"))

func _send() -> Array:
	var c: Cloud = ui.main.cloud
	c.push(ui.g.save_text())
	return await c.saved

## The code, large, with a button that copies it.
func _code(h: HBoxContainer, size: int) -> void:
	var text := Cloud.pretty(ui.main.cloud.code)
	var l := ui.lbl(text, size + 9, UI.MAROON)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.set_meta("code", text)
	h.add_child(l)
	var b: Button = ui.ibtn("book", func() -> void: pass, 1, L.t("cloud_copy"))
	b.custom_minimum_size.y = UI.TOUCH + 8.0
	b.pressed.connect(func() -> void:
		copy(text)
		ui.bubble(L.t("cloud_copied"), b))
	h.add_child(b)

# ---------- the settings ----------

## The tile that finds it again: always on a phone's browser, on a computer where the browser offers it.
func tile(grid: Container) -> void:
	if not page in ["ask", "ios", "menu", "inapp", "wait", "desk"]:
		return
	var b: Button = ui._tile("down", t({"inapp": "tile_in", "desk": "tile_desk"}.get(page, "tile")), "", 1, ask if page in ["ask", "desk"] else steps)
	b.set_meta("does", "home")
	grid.add_child(b)

# ---------- the signs ----------

## The signs to look for, as phones draw them, each on a white tile; and ("lands") the game coming to its place among the others.
class Sign extends Control:
	const BLUE := Color("2f7de1")
	const GREY := Color("3c4043")
	var kind: String
	var _t := 0.0

	func _init(k: String, px: float) -> void:
		kind = k
		custom_minimum_size = Vector2(px, px)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_process(kind == "lands")

	func _process(dt: float) -> void:
		_t = fposmod(_t + minf(dt / maxf(Engine.time_scale, 0.01), 0.1), 3.6)
		queue_redraw()

	func _draw() -> void:
		var u := size.x / 24.0   # (drawn on 24 x 24, as the glyphs are)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(u, u))
		var tile := StyleBoxFlat.new()
		tile.set_corner_radius_all(4)
		tile.corner_detail = 6
		tile.anti_aliasing_size = 0.1
		tile.bg_color = UI.INK if kind == "lands" else Color.WHITE
		draw_style_box(tile, Rect2(5, 0, 14, 24) if kind == "lands" else Rect2(0, 0, 24, 24))
		match kind:
			"share":   # a box, and an arrow that goes up out of it
				draw_polyline(PackedVector2Array([Vector2(9, 9.5), Vector2(6, 9.5), Vector2(6, 20), Vector2(18, 20), Vector2(18, 9.5), Vector2(15, 9.5)]), BLUE, 1.5, true)
				draw_line(Vector2(12, 3.8), Vector2(12, 14.5), BLUE, 1.5, true)
				draw_polyline(PackedVector2Array([Vector2(8.6, 7), Vector2(12, 3.6), Vector2(15.4, 7)]), BLUE, 1.5, true)
			"add":     # a plus in a box
				tile.bg_color = Color.WHITE
				tile.border_color = GREY
				tile.set_border_width_all(1)
				draw_style_box(tile, Rect2(4.5, 4.5, 15, 15))
				draw_line(Vector2(12, 8), Vector2(12, 16), GREY, 1.5, true)
				draw_line(Vector2(8, 12), Vector2(16, 12), GREY, 1.5, true)
			"dots":
				for k in 3:
					draw_circle(Vector2(6.0 + 6.0 * k, 12), 1.7, GREY, true, -1.0, true)
			"menu":
				for k in 3:
					draw_circle(Vector2(12, 6.0 + 6.0 * k), 1.7, GREY, true, -1.0, true)
			"globe":
				draw_arc(Vector2(12, 12), 8.0, 0.0, TAU, 40, BLUE, 1.5, true)
				draw_line(Vector2(4, 12), Vector2(20, 12), BLUE, 1.2, true)
				draw_set_transform(Vector2(12, 12) * u, 0.0, Vector2(u * 0.45, u))
				draw_arc(Vector2.ZERO, 8.0, 0.0, TAU, 40, BLUE, 1.8, true)
			"lands":   # a phone with its icons, and one more that settles among them
				draw_rect(Rect2(6.2, 2, 11.6, 20), Color("a9d8e6"))
				for k in 8:
					draw_rect(Rect2(7.4 + 3.4 * (k % 3), 4.0 + 3.6 * (k / 3), 2.4, 2.4), Color(1, 1, 1, 0.75))
				var go := smoothstep(0.3, 1.0, _t) * (1.0 - smoothstep(3.3, 3.6, _t))
				var s := lerpf(8.0, 3.4, go)
				var at := Vector2(lerpf(12.0, 15.4, go), lerpf(16.0, 12.4, go))
				draw_rect(Rect2(at - Vector2(s, s) * 0.5, Vector2(s, s)), UI.JADE)
				var q := s / 8.0
				draw_rect(Rect2(at + Vector2(-2.0, 0.0) * q, Vector2(4.0, 2.8) * q), Color("f0d9a8"))
				draw_colored_polygon(PackedVector2Array([at + Vector2(-3.2, 0.4) * q, at + Vector2(0, -3.0) * q, at + Vector2(3.2, 0.4) * q]), UI.MAROON)
