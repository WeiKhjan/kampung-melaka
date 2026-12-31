class_name StumbleCard
extends CanvasLayer
## Shown before the game is read when the last start did not come to its end: that it will go gently this time, what the phone
## noted (to be copied and sent), and a button to go on. It names no class but Loading and Stumble (see there).

signal gone

const T := {
	"head": ["上次没能打开", "It did not open last time", "Kali lepas ia tidak terbuka"],
	"say": ["你的甘榜还在，没有丢。这次会用较轻的画面打开。请点“复制”，把下面的字发给我们，我们就能修好它。",
		"Your kampung is safe. This time it opens with a lighter picture. Please tap Copy and send us the words below, so that we can mend it.",
		"Kampung anda selamat. Kali ini ia dibuka dengan gambar yang lebih ringan. Sila ketik Salin dan hantarkan tulisan di bawah kepada kami supaya kami dapat membaikinya."],
	"copy": ["复制", "Copy", "Salin"],
	"copied": ["已复制", "Copied", "Disalin"],
	"go": ["打开游戏", "Open the game", "Buka permainan"],
}

var text := ""
var go: Button
var copy: Button

static func t(k: String) -> String:
	return T[k][Loading.tongue()]

func _init(words: String) -> void:
	text = words
	layer = 121

func _ready() -> void:
	var back := ColorRect.new()
	back.color = Loading.BG
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, 40)
	m.add_theme_constant_override("margin_top", 60)
	m.add_theme_constant_override("margin_bottom", 40)
	add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	m.add_child(v)
	v.add_child(_words(t("head"), 34, Loading.TITLE))
	v.add_child(_words(t("say"), 22, Loading.CREAM))
	var s := ScrollContainer.new()
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(s)
	var w := _words(text, 15, Color(Loading.CREAM, 0.7))
	w.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(w)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	v.add_child(h)
	copy = _button("copy", Loading.JADE)
	copy.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(text)
		copy.text = t("copied"))
	h.add_child(copy)
	go = _button("go", Loading.MAROON)
	go.pressed.connect(func() -> void: gone.emit())
	h.add_child(go)

func _font() -> Font:
	return load(Loading.FONT) if ResourceLoader.exists(Loading.FONT) else null

func _words(what: String, px: int, col: Color) -> Label:
	var l := Label.new()
	if _font() != null:
		l.add_theme_font_override("font", _font())
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", col)
	l.text = what
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func _button(k: String, col: Color) -> Button:
	var b := Button.new()
	if _font() != null:
		b.add_theme_font_override("font", _font())
	b.add_theme_font_size_override("font_size", 24)
	b.add_theme_color_override("font_color", Loading.CREAM)
	b.text = t(k)
	b.custom_minimum_size = Vector2(0, 64)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for st: String in ["normal", "hover", "pressed", "focus"]:
		var x := StyleBoxFlat.new()
		x.bg_color = col.darkened(0.2) if st == "pressed" else col
		x.set_corner_radius_all(14)
		b.add_theme_stylebox_override(st, x)
	return b
