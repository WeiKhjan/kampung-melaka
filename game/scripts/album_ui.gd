class_name AlbumUI
extends RefCounted
## The last tab of the village book: the album that fills itself (Album), as the pages of a book. Two pictures a page
## (one above the other on an upright phone, side by side on a wide screen), the oldest in front, opened at the newest;
## under each its line in the player's language, the day and the age of the kampung. A tap shows a picture large: there it
## can be kept (never dropped to make room), saved among the device's pictures as a photograph is, or deleted.
## A picture whose file is not on this device is an empty frame. Nothing here asks anything of the player.
## Belongs to BookUI, and is made anew with it: what must outlive a turn of the screen is static.

const RATIO := 1.6             # a picture's width by its height (AlbumEye.SIZE)
const PER_PAGE := 2
const GAP := 12
const CACHE := 8               # pictures kept ready

static var page := -1          # -1: the newest
static var big := ""           # the file of the picture that is shown large, "" = the pages
static var _tex := {}          # path -> ImageTexture (or null: not here)

var ui: UI
var al: Album
var _sure := false             # "Delete" has been pressed once
var _saving := false

func _init(u: UI) -> void:
	ui = u
	al = u.g.album

func pages() -> int:
	@warning_ignore("integer_division")
	return maxi(1, (al.pics.size() + PER_PAGE - 1) / PER_PAGE)

func tex(p: Array) -> Texture2D:
	var path := al.folder().path_join(p[Album.FILE])
	if not _tex.has(path):
		if _tex.size() >= CACHE:
			_tex.erase(_tex.keys()[0])
		var im := al.picture(p)
		_tex[path] = ImageTexture.create_from_image(im) if im != null else null
	return _tex[path]

## The picture in its mount: a pale card with a thin edge, or an empty one with a word when the file is not here.
func _frame(p: Array, w: float) -> PanelContainer:
	var f := PanelContainer.new()
	f.add_theme_stylebox_override("panel", ui.sbox(Color("fffaf0"), 5, Color(UI.TEAK, 0.45), 1, 7))
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := tex(p)
	var size := Vector2(w - 16.0, roundf((w - 16.0) / RATIO))
	if t != null:
		var r := TextureRect.new()
		r.texture = t
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		r.custom_minimum_size = size
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		f.add_child(r)
	else:
		var e := PanelContainer.new()
		e.add_theme_stylebox_override("panel", ui.sbox(UI.PAPER2, 3, Color(UI.TEAK, 0.25), 1, 10))
		e.custom_minimum_size = size
		e.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var v := ui.vbox(6)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		e.add_child(v)
		var ic := ui.icon("camera", 40)
		ic.modulate.a = 0.35
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(ic)
		var l := ui.lbl(L.t("al_gone"), 16, UI.TEAK, true)
		l.custom_minimum_size = Vector2(minf(300.0, size.x - 20.0), 0)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
		f.add_child(e)
	return f

func _words(to: VBoxContainer, p: Array, w: float, size: int) -> void:
	var l := ui.lbl(al.text(p), size, UI.INK, true)
	l.custom_minimum_size = Vector2(w, 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	to.add_child(l)
	var h := ui.hbox(5)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	to.add_child(h)
	if p[Album.KEPT]:
		h.add_child(ui.icon("star", 18))
	h.add_child(ui.lbl(al.when(p), 15, UI.TEAK))

## What is on the list is higher than the room there is: the pictures give way, so that nothing has to be scrolled for.
func _fit(list: VBoxContainer, frames: Array, room: float, stacked: bool) -> void:
	var over := list.get_combined_minimum_size().y - room
	if over <= 0.0 or frames.is_empty():
		return
	for f: PanelContainer in frames:
		var c := f.get_child(0) as Control
		var h := maxf(90.0, c.custom_minimum_size.y - ceilf(over / (frames.size() if stacked else 1)))
		c.custom_minimum_size = Vector2(roundf(h * RATIO), h)

# ---------- the pages ----------

func show(list: VBoxContainer, w: float, room: float) -> void:
	_sure = false
	al.fresh = 0
	var one := _find()
	if one >= 0:
		_large(list, w, room, one)
		return
	big = ""
	if al.pics.is_empty():
		var v := ui.vbox(10)
		list.add_child(v)
		var ic := ui.icon("camera", 56)
		ic.modulate.a = 0.4
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(ic)
		var l := ui.lbl(L.t("al_empty" if Prefs.album else "al_off"), UI.F_M, UI.TEAK, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.custom_minimum_size = Vector2(w, 0)
		v.add_child(l)
		return
	var n := pages()
	var at := n - 1 if page < 0 else clampi(page, 0, n - 1)
	var wide := ui._wide
	var pw := (w - GAP) * 0.5 if wide else w
	var frames: Array = []
	var box: BoxContainer = ui.hbox(GAP) if wide else ui.vbox(GAP)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	list.add_child(box)
	for k in range(at * PER_PAGE, mini((at + 1) * PER_PAGE, al.pics.size())):
		var p: Array = al.pics[k]
		var c := PanelContainer.new()
		c.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var v := ui.vbox(3)
		c.add_child(v)
		var f := _frame(p, pw)
		f.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		frames.append(f)
		v.add_child(f)
		_words(v, p, pw - 8.0, 18)
		box.add_child(c)
		var file: String = p[Album.FILE]
		ui.tappable(c, func() -> void:
			big = file
			ui.book.open.call_deferred(), true)
	if n > 1:
		list.add_child(_turn(at, n, func(to: int) -> void:
			page = to if to < pages() - 1 else -1
			ui.book.open.call_deferred()))
	if not Prefs.album:
		var o := ui.lbl(L.t("al_off"), 14, UI.TEAK, true)
		o.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		list.add_child(o)
	_fit(list, frames, room, not wide)

## Leafing: back, which page this is, on; and with many pages to the very first and the last.
func _turn(at: int, n: int, go: Callable) -> HBoxContainer:
	var h := ui.hbox(10)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	var step := func(glyph: String, to: int, word: String) -> void:
		var b := ui.ibtn(glyph, func() -> void: go.call(to), 1, "", 24) if glyph != "" else ui.btn(word, func() -> void: go.call(to), 1, 19)
		b.custom_minimum_size = Vector2(62, UI.TOUCH)
		b.disabled = to < 0 or to >= n or to == at
		if b.disabled:
			b.modulate.a = 0.35
		h.add_child(b)
	if n > 4:
		step.call("", 0, "1")
	step.call("left", at - 1, "")
	var l := ui.lbl("%d / %d" % [at + 1, n], 17, UI.TEAK)
	l.custom_minimum_size = Vector2(76, 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_child(l)
	step.call("right", at + 1, "")
	if n > 4:
		step.call("", n - 1, str(n))
	return h

# ---------- one picture, large ----------

func _find() -> int:
	if big != "":
		for k in al.pics.size():
			if al.pics[k][Album.FILE] == big:
				return k
	return -1

## Back from a picture to its page. False: no picture was open.
func back() -> bool:
	var k := _find()
	if k < 0:
		return false
	big = ""
	_to_page(k)
	ui.book.open()
	return true

func _to_page(k: int) -> void:
	@warning_ignore("integer_division")
	page = clampi(k, 0, maxi(0, al.pics.size() - 1)) / PER_PAGE
	if page >= pages() - 1:
		page = -1

func _large(list: VBoxContainer, w: float, room: float, k: int) -> void:
	var p: Array = al.pics[k]
	var f := _frame(p, w)
	f.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	list.add_child(f)
	ui.tappable(f, func() -> void: back.call_deferred(), true)
	_words(list, p, w - 8.0, 21)
	list.add_child(_turn(k, al.pics.size(), func(to: int) -> void:
		big = al.pics[to][Album.FILE]
		ui.book.open.call_deferred()))
	var acts := ui.hbox(8)
	acts.alignment = BoxContainer.ALIGNMENT_CENTER
	list.add_child(acts)
	acts.add_child(ui.ibtn("back", func() -> void: back.call_deferred(), 1, "", 24))
	acts.add_child(ui.ibtn("star", func() -> void:
		al.keep(p, not p[Album.KEPT])
		ui.book.open.call_deferred(), 2 if p[Album.KEPT] else 1, L.t("al_kept" if p[Album.KEPT] else "al_keep"), 24))
	if tex(p) != null:
		acts.add_child(ui.ibtn("save", func() -> void: save(p), 1, L.t("al_save"), 24))
	var d: Array[Button] = [null]
	d[0] = ui.ibtn("demolish", func() -> void:
		if not _sure:   # (a picture is gone for good: asked once more, on the button itself)
			_sure = true
			d[0].text = L.t("al_sure")
			d[0].add_theme_color_override("font_color", UI.GOLD)
			return
		al.drop(p)
		big = ""
		_to_page(k)
		ui.book.open.call_deferred(), 1, L.t("al_drop"), 24)
	acts.add_child(d[0])
	_fit(list, [f], room, true)

# ---------- saved as a photograph ----------

## Among the device's pictures, twice as large, on its card with the kampung's name, its line and the day.
func save(p: Array) -> void:
	if _saving:
		return
	_saving = true
	var out := await card(p)
	_saving = false
	var where := BookUI.save_image(out, "kampung_%s_%d.png" % [str(p[Album.FILE]).trim_suffix(".jpg"), p[Album.DAY]]) if out != null else ""
	if where == "":
		ui.toast(L.t("photo_fail"), 1)
		return
	ui.main.sfx.play("camera")
	var parts := where.split("/")
	ui.toast(L.t("photo_saved", ["…/" + "/".join(parts.slice(maxi(0, parts.size() - 3))) if parts.size() > 3 else where]), 0)

## The picture on its card; the bare picture where nothing can be drawn off the screen; null when its file is not here.
func card(p: Array) -> Image:
	var im := al.picture(p)
	if im == null or Agents.HEADLESS:
		return im
	var vp := SubViewport.new()
	vp.size = Vector2i(1320, 960)
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var bg := ColorRect.new()
	bg.color = Color("fffaf0")
	bg.size = vp.size
	vp.add_child(bg)
	var r := TextureRect.new()
	r.texture = ImageTexture.create_from_image(im)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.position = Vector2(20, 20)
	r.size = Vector2(1280, 800)
	vp.add_child(r)
	for e: Array in [[al.text(p), 38, UI.INK, 830.0], ["%s · %s" % [ui.book.title(), al.when(p)], 26, UI.TEAK, 892.0]]:
		var l := ui.lbl(e[0], e[1], e[2])
		l.add_theme_font_override("font", ui.font)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.position = Vector2(20, e[3])
		l.size = Vector2(1280, 50)
		l.clip_text = true
		vp.add_child(l)
	ui.add_child(vp)
	await ui.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var out := vp.get_texture().get_image()
	vp.queue_free()
	return im if out == null or out.is_empty() or AlbumEye.blank(out) else out

# ---------- the card of somebody who comes back ----------

## The newest picture on the card "while you were away", if there is room for it.
func on_card(box: VBoxContainer, body: String, gains: int) -> void:
	if al.pics.is_empty() or not Prefs.album or box == null:
		return
	var p: Array = al.pics[-1]
	var w := minf(330.0, ui._vp.x - 90.0)
	# (how high the words are is reckoned: the card is not laid out yet)
	var high := ui.font.get_multiline_string_size(body, HORIZONTAL_ALIGNMENT_LEFT, minf(470.0, ui._vp.x - 32.0) - 32.0, 19).y + (0.0 if gains == 0 else 100.0 + 40.0 * ceilf(gains / 4.0))
	if tex(p) == null or high + w / RATIO + 170.0 > ui._vp.y - 40.0:
		return
	var v := ui.vbox(2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var f := _frame(p, w)
	f.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(f)
	_words(v, p, w, 17)
	box.add_child(v)
	box.move_child(v, mini(1, box.get_child_count() - 1))
