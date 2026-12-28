class_name UpdateNote
extends RefCounted
## What the player sees of a new version (Updater does the work): a small note at the title or, in play, above the
## bottom bar in a calm moment, and a row in the settings. It never covers a panel, a scene or walk mode, never takes
## a tap that was not meant for it, and in play goes away by itself when nobody touches it.

const T := {
	"new": ["有新版本了", "New version ready", "Versi baharu sudah ada"],
	"new_text": ["版本 %d，要下载 %s MB。你的甘榜会保留。", "Version %d, a %s MB download. Your kampung stays as it is.", "Versi %d, muat turun %s MB. Kampung anda kekal seperti biasa."],
	"update": ["更新", "Update", "Kemas kini"],
	"later": ["以后再说", "Later", "Nanti"],
	"getting": ["正在下载……", "Downloading…", "Memuat turun…"],
	"mb": ["%s / %s MB", "%s / %s MB", "%s / %s MB"],
	"cancel": ["取消", "Cancel", "Batal"],
	"testing": ["正在检查下载的文件……", "Checking the download…", "Memeriksa muat turun…"],
	"starting": ["正在打开新版本……", "Opening the new version…", "Membuka versi baharu…"],
	"ready": ["新版本下载好了", "Ready to install", "Sedia untuk dipasang"],
	"ready_exe": ["游戏会先保存，再重新打开。旧的程序会在旁边留一阵子，名字里有「(old)」。", "The game saves, closes and opens again. The old program stays beside it for a while, with “(old)” in its name.", "Permainan disimpan, ditutup, lalu dibuka semula. Program lama kekal di sebelahnya buat sementara, dengan “(old)” pada namanya."],
	"ready_apk": ["安卓会打开安装画面，点「安装」就行。第一次会先问是否允许本游戏安装应用。", "Android's Install screen opens: tap Install. The first time, Android asks you to allow installs from this game.", "Skrin pemasangan Android akan dibuka: tekan Pasang. Kali pertama, Android minta kebenaran untuk permainan ini."],
	"restart": ["现在重开", "Restart now", "Buka semula"],
	"install": ["安装", "Install", "Pasang"],
	"asked": ["还没装上？", "Not installed yet?", "Belum dipasang?"],
	"asked_text": ["如果安卓不让安装：这里的甘榜没事，这个版本照样能玩。卸载会删掉只存在手机里的甘榜，请先到「设置 → 云存档」给每个甘榜拿一个码并记下来。",
		"If Android refuses it: your kampung here is safe and this version goes on working. Uninstalling deletes kampungs kept only on this phone, so first get a code for each one under Settings → Cloud save and write it down.",
		"Jika Android menolaknya: kampung anda di sini selamat dan versi ini masih boleh dimainkan. Nyahpasang akan memadam kampung yang hanya ada dalam telefon ini, jadi dapatkan dahulu kod bagi setiap kampung di Tetapan → Simpanan awan dan catatkannya."],
	"other": ["新版本要重新安装", "The new version needs a fresh install", "Versi baharu perlu pemasangan baharu"],
	"other_text": ["它换了签名，安卓不能直接装在这个版本上面。这个版本照样能玩。想换的话，先到「设置 → 云存档」给每个甘榜拿一个码并记下来：卸载会删掉只存在手机里的甘榜。",
		"It is signed with a new key, so Android cannot put it over this version, which goes on working. To change over, first get a code for each kampung under Settings → Cloud save and write it down: uninstalling deletes kampungs kept only on this phone.",
		"Ia ditandatangani dengan kunci baharu, jadi Android tidak dapat memasangnya di atas versi ini. Versi ini masih boleh dimainkan. Untuk bertukar, dapatkan dahulu kod bagi setiap kampung di Tetapan → Simpanan awan dan catatkannya: nyahpasang akan memadam kampung yang hanya ada dalam telefon ini."],
	"browser": ["用浏览器下载", "Download in browser", "Muat turun di pelayar"],
	"web": ["已在浏览器打开下载", "The download is in your browser", "Muat turun dibuka di pelayar"],
	"web_exe": ["解压后关掉游戏，用新的程序换掉旧的。你的甘榜会保留。", "Unzip it, close the game and put the new program in place of the old one. Your kampung stays.", "Nyahzip, tutup permainan dan gantikan program lama dengan yang baharu. Kampung anda kekal."],
	"web_page": ["解压后关掉游戏，把新的拖进「应用程序」换掉旧的。你的甘榜会保留。", "Unzip it, close the game and drag the new one into Applications. Your kampung stays.", "Nyahzip, tutup permainan dan seret yang baharu ke Applications. Kampung anda kekal."],
	"web_apk": ["下载完后点开文件，再点「安装」。", "When it is done, open the file and tap Install.", "Selepas siap, buka fail itu dan tekan Pasang."],
	"ok": ["好", "OK", "OK"],
	"failed": ["这次没更新成", "The update did not work", "Kemas kini tidak berjaya"],
	"f_offline": ["连不上下载网站。", "The download site could not be reached.", "Laman muat turun tidak dapat dihubungi."],
	"f_changing": ["新版本正在上架，过几分钟再试。", "The new version is just being put up. Try again in a few minutes.", "Versi baharu sedang dimuat naik. Cuba lagi beberapa minit lagi."],
	"f_bad": ["下载的文件不对，已经删掉。", "The download was damaged and has been deleted.", "Fail yang dimuat turun rosak dan sudah dibuang."],
	"f_room": ["存储空间不够。", "There is not enough room on this device.", "Ruang simpanan peranti ini tidak cukup."],
	"f_folder": ["游戏所在的文件夹不能改动。", "The folder of the game cannot be changed.", "Folder permainan ini tidak boleh diubah."],
	"f_start": ["新版本打不开，已经换回原来的。", "The new version would not start, so the old one was put back.", "Versi baharu tidak dapat dibuka, jadi versi lama dikembalikan."],
	"f_save": ["甘榜没能保存，所以没有更新。", "The kampung could not be saved, so nothing was replaced.", "Kampung tidak dapat disimpan, jadi tiada apa yang diganti."],
	"f_install": ["安装画面打不开。", "The Install screen could not be opened.", "Skrin pemasangan tidak dapat dibuka."],
	"f_window": ["游戏还开着另一个窗口。先把那个关掉，再试一次。", "The game is open in another window too. Close that one first, then try again.", "Permainan ini turut dibuka di tetingkap lain. Tutup yang itu dahulu, kemudian cuba lagi."],
	"f_stuck": ["新版本打不开，旧的也没能换回原来的名字。旧的现在叫「%s」，在同一个文件夹里：请关掉游戏，以后打开那一个。你的甘榜没事。",
		"The new version would not start, and the old one could not get its name back. It is now called “%s”, in the same folder: close the game and open that one from now on. Your kampung is safe.",
		"Versi baharu tidak dapat dibuka, dan versi lama tidak dapat kembali kepada nama asalnya. Kini namanya “%s”, dalam folder yang sama: tutup permainan dan buka yang itu selepas ini. Kampung anda selamat."],
	"safe": ["这个版本和你的甘榜都没变。", "This version and your kampung are unchanged.", "Versi ini dan kampung anda tidak berubah."],
	"again": ["再试", "Try again", "Cuba lagi"],
	"version": ["版本", "Version", "Versi"],
	"check": ["检查更新", "Check for updates", "Semak kemas kini"],
	"checking": ["正在查看……", "Looking…", "Sedang menyemak…"],
	"same": ["已经是最新版本", "You have the newest version", "Ini versi terkini"],
}
const PATIENCE := 45.0        # seconds the note stays up in play when nobody touches it

var ui: UI
var up: Updater
var _box: PanelContainer      # the note, in play
var _title: PanelContainer    # the note, at the title
var _column: Container       # what it stands below
var _row: Container           # the row in the settings
var _bars: Array = []         # [bar, label] of the downloads on show
var _shown := 0.0

static func t(key: String, args: Array = []) -> String:
	var s: String = (T[key] as Array)[L.lang]
	return s if args.is_empty() else s % args

## "77", or "1.3" for something small.
static func mb(bytes: int) -> String:
	var m := bytes / 1000000.0
	return str(ceili(m)) if m >= 10.0 else "%.1f" % m

func _init(u: UI) -> void:
	ui = u
	up = u.main.updater
	if Updater.way() == "":
		return
	_box = _panel()
	ui.hud.add_child(_box)
	ui.hud.move_child(_box, ui.sheet.get_index())   # under the panels
	up.changed.connect(changed)
	_draw(_box)

func _panel() -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", ui.sbox(UI.PAPER, UI.R_PANEL, UI.GOLD.darkened(0.15), 3, 12))
	p.visible = false
	return p

## At the title the note stands below the column of buttons, which must not move when it comes: somebody may just be
## about to press one.
func at_title(column: Container) -> void:
	if _box == null:
		return
	_title = _panel()
	ui.title.add_child(_title)
	_column = column
	_draw(_title)

## The row in the settings: which version this is, a button that asks for a newer one, and what came of it.
func settings(into: Container) -> void:
	if _box == null:
		return
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", ui.sbox(UI.PAPER2, UI.R_BTN, Color(UI.TEAK, 0.4), 1, 8))
	into.add_child(p)
	_row = ui.vbox(6)
	p.add_child(_row)
	_draw(_row)

## The state has changed: everything that is on show is made again.
func changed() -> void:
	_shown = 0.0
	_bars.clear()
	for c in [_box, _title, _row]:   # (the title or the settings may be gone by now)
		if is_instance_valid(c) and not c.is_queued_for_deletion():
			for k in c.get_children():
				c.remove_child(k)
				k.queue_free()
			_draw(c)

func _draw(into: Container) -> void:
	if into == _row:
		if up.state in ["", "checking", "same"]:
			var h := ui.hbox(UI.GAP)
			_row.add_child(h)
			var v := ui.vbox(0)
			v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			v.alignment = BoxContainer.ALIGNMENT_CENTER
			h.add_child(v)
			v.add_child(ui.lbl("%s %s" % [t("version"), Updater.version()], 17, UI.INK, true))
			if up.state != "":
				v.add_child(ui.lbl(t(up.state), UI.F_S, UI.JADE if up.state == "same" else UI.TEAK, true))
			var b := ui.ibtn("reset", func() -> void: up.check(), 1, t("check"), 24)
			b.add_theme_font_size_override("font_size", 17)
			b.disabled = up.state == "checking"
			h.add_child(b)
		else:
			_fill(_row)
		return
	var v := ui.vbox(6)
	into.add_child(v)
	if up.state != "":
		_fill(v, into == _title)

## One state as a heading, a line or two, and its buttons. flat: on a wide screen the buttons stand beside the heading,
## because there is little room below the title.
func _fill(v: Container, flat := false) -> void:
	var s := up.state
	var other := up.other_key()
	var head := t({"new": "other" if other else "new"}.get(s, s))
	var body := ""
	var acts: Array = []   # [picture, word, colour, what it does]
	match s:
		"checking":
			acts = [["", "cancel", 1, up.cancel]]
		"same":
			acts = [["check", "ok", 2, up.put_by]]
		"new":
			body = t("other_text") if other else t("new_text", [up.number, mb(up.size)])
			acts = [["down", "browser" if other or Updater.way() == "page" else "update", 2, up.update], ["", "later", 1, up.later]]
		"getting":
			acts = [["", "cancel", 1, up.cancel]]
		"testing":
			acts = [["", "cancel", 1, up.cancel]]
		"ready":
			body = t("ready_" + Updater.way())
			acts = [["check", "restart" if Updater.way() == "exe" else "install", 2, up.install], ["", "later", 1, up.later]]
		"asked":
			body = t("asked_text")
			acts = [["check", "install", 2, up.install], ["down", "browser", 1, up.browse], ["", "later", 1, up.later]]
		"web":
			body = t("other_text") if other else t("web_" + Updater.way())
			acts = [["check", "ok", 2, up.later]]
		"failed":
			body = t("f_" + up.why) + ("\n" + t("safe") if up.number > Updater.mine() else "")
			acts = [["reset", "again", 2, up.retry], ["down", "browser", 1, up.browse], ["", "later", 1, up.later]]
			if up.why == "stuck":
				body = t("f_stuck", [Updater.stuck])
				acts = [["check", "ok", 2, up.put_by]]
	var seen := ui.root.get_viewport_rect().size
	var more := 3 if seen.y > seen.x else 0   # (upright the same letters come out smaller on a phone)
	var h := ui.hbox(UI.GAP)
	v.add_child(h)
	h.add_child(ui.icon("warn" if s == "failed" else "gift", 28))
	h.add_child(ui.lbl(head, 20 + more, UI.MAROON, true))
	if s == "getting":
		var n := ui.lbl("", UI.F_S + more, UI.TEAK)
		h.add_child(n)
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.max_value = maxf(1.0, up.size)
		bar.custom_minimum_size = Vector2(0, 14)
		bar.add_theme_stylebox_override("background", ui.sbox(Color(UI.TEAK, 0.22), 7, Color(0, 0, 0, 0), 0, 0))
		bar.add_theme_stylebox_override("fill", ui.sbox(UI.JADE, 7, Color(0, 0, 0, 0), 0, 0))
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(bar)
		_bars.append([bar, n])
		_progress()
	if body != "":
		v.add_child(ui.lbl(body, 16 + more, UI.INK, true))
	var f: Container = h
	if not flat or more > 0:
		f = ui.flow(UI.GAP, 6)
		(f as FlowContainer).alignment = FlowContainer.ALIGNMENT_END
		v.add_child(f)
	for e: Array in acts:
		var b: Button = ui.ibtn(e[0], e[3], e[2], t(e[1]), 24) if e[0] != "" else ui.btn(t(e[1]), e[3], e[2], 19)
		b.add_theme_font_size_override("font_size", 19 + more)
		b.custom_minimum_size = Vector2(110.0, UI.TOUCH + 4.0 + more * 3.0)
		b.set_meta("does", e[1])
		f.add_child(b)

func _progress() -> void:
	for e: Array in _bars:
		if is_instance_valid(e[0]):
			e[0].value = up.got
			e[1].text = t("mb", [mb(up.got), mb(up.size)])

## The plain title is up: not the list of kampungs, the choice of a place or of a challenge, and no card over it.
func at_the_title() -> bool:
	return ui.title != null and is_instance_valid(_title) and _title.get_parent() == ui.title and calm()

## Nothing is going on that the note could be in the way of.
func calm() -> bool:
	var m := ui.main
	if ui.title != null:
		return Prefs.seen_intro and not ui.picking and not ui.cab_picking and not _card_up()
	return m.playing and not ui.hidden and not ui.sheet.visible and ui.placing.is_empty() and ui.pop_kind == "" \
		and m.walk != null and m.walk.mode == "" and not ui.tutor.on and not ui._alert and ui.g.run == null \
		and not (m.moments != null and m.moments.touring) and not (not ui._bars.is_empty() and ui._bars[0].visible) and not _card_up()

## A card lies in the middle of the screen (UI._card, RunUI).
func _card_up() -> bool:
	return (is_instance_valid(ui._card_dim) and not ui._card_dim.is_queued_for_deletion()) or (is_instance_valid(ui.rui._modal) and not ui.rui._modal.is_queued_for_deletion())

func tick(real: float) -> void:
	if _box == null:
		return
	var on := up.show_note and up.state != "" and calm()
	if is_instance_valid(_title):
		_title.visible = on and ui.title != null
		if _title.visible and is_instance_valid(_column):
			var long := up.state in ["asked", "failed"] or up.other_key()
			_title.custom_minimum_size = Vector2(minf(1100.0 if long else 700.0, ui._vp.x - 24.0), 0)
			_title.reset_size()
			var low := _column.global_position.y + _column.size.y + 14.0
			_title.position = Vector2((ui._vp.x - _title.size.x) * 0.5, minf(low, ui._vp.y - ui._inset_b - _title.size.y - 8.0))
	_box.visible = on and ui.title == null
	if _box.visible:
		var w := minf(600.0 if ui._vp.y > ui._vp.x else 460.0, ui._vp.x - 16.0)
		_box.custom_minimum_size = Vector2(w, 0)
		_box.reset_size()
		_box.position = Vector2((ui._vp.x - w) * 0.5, ui.bar.position.y - _box.size.y - 10.0)
		_shown += real
		if _shown > PATIENCE and up.state in ["new", "same"]:   # not now, then: the settings still have it
			up.show_note = false
	_progress()
