class_name About
extends RefCounted
## The pages "Licences" (Settings, at the very bottom): what the game is made with and on what terms. The licences ask
## that their text goes with every copy of the program, also where nothing but the program itself is handed on (the .exe,
## an app from a shop), so it has to be in here. Godot's own part comes from the engine and is right for whatever version
## the game is built with. They are legal texts: they stay in English, only the lines around them are in three languages.

const FONT_LICENCE := "res://assets/fonts/OFL.txt"   # (named in the include_filter of every export preset)
const T := {
	"title": ["许可证", "Licences", "Lesen"],
	"text": ["这个游戏用下面这些免费的作品做成。它们的作者要求把许可证附在每一份游戏里。许可证原文是英文。",
		"This game is made with the free works below. Their makers ask that their licences go with every copy.",
		"Permainan ini dibuat dengan karya percuma di bawah. Pembuatnya meminta supaya lesen disertakan dengan setiap salinan. Teks lesen dalam bahasa Inggeris."],
	"engine": ["游戏引擎", "Game engine", "Enjin permainan"],
	"font": ["字体", "Font", "Fon"],
	"font_text": ["霞鹜文楷（LXGW WenKai），只取游戏用到的字，并改名为 Kampung UI。", "LXGW WenKai, cut down to the characters the game uses and renamed Kampung UI.",
		"LXGW WenKai, dikecilkan kepada aksara yang digunakan dan dinamakan semula Kampung UI."],
	"map": ["地图轮廓", "Map outlines", "Garis peta"],
	"map_text": ["Natural Earth（naturalearthdata.com），公有领域。", "Natural Earth (naturalearthdata.com), public domain.", "Natural Earth (naturalearthdata.com), domain awam."],
	"parts": ["引擎里的其他作品（%d）", "Other works inside the engine (%d)", "Karya lain dalam enjin (%d)"],
	"full": ["许可证全文", "Licence texts", "Teks lesen"],
	"back": ["返回", "Back", "Kembali"],
}

static func t(key: String, args: Array = []) -> String:
	var s: String = (T[key] as Array)[L.lang]
	return s if args.is_empty() else s % args

## What is open: "" the first page, "parts" the list of the engine's parts, anything else the licence of that name. It is
## there again after the screen has turned.
static var page := ""

static func font_licence() -> String:
	return FileAccess.get_file_as_string(FONT_LICENCE).strip_edges()

static func open(ui: UI, what := "") -> void:
	page = what
	ui._open("licences", t("title"), "book")
	ui.sheet_scroll.scroll_vertical = 0
	ui._keep_n = 0   # (each page begins at its top)
	var into := ui.sheet_body
	if what == "":
		into.add_child(ui.lbl(t("text"), UI.F_S, UI.TEAK, true))
		_part(ui, t("engine") + " · Godot Engine", "godotengine.org", Engine.get_license_text())
		into.add_child(_link(ui, "book", t("parts", [Engine.get_copyright_info().size()]), "parts"))
		_part(ui, t("font") + " · LXGW WenKai", t("font_text"), font_licence())
		_part(ui, t("map"), t("map_text"), "")
	elif what == "parts":
		into.add_child(_link(ui, "back", t("back"), ""))
		into.add_child(_small(ui, parts_text()))
		into.add_child(ui.lbl(t("full"), 19, UI.MAROON, true))
		for name: String in Engine.get_license_info():
			into.add_child(_link(ui, "book", name, name))
	else:
		into.add_child(_link(ui, "back", t("back"), "parts"))
		into.add_child(ui.lbl(what, 19, UI.MAROON, true))
		into.add_child(_small(ui, str(Engine.get_license_info().get(what, ""))))

## Who made each part of the engine, and under which licence: "name, © lines, licence" for one after the other.
static func parts_text() -> String:
	var out := PackedStringArray()
	for c: Dictionary in Engine.get_copyright_info():
		out.append(str(c["name"]))
		for p: Dictionary in c["parts"]:
			for who: String in p["copyright"]:
				out.append("© " + who)
			out.append(str(p["license"]))
		out.append("")
	return "\n".join(out).strip_edges()

static func _part(ui: UI, head: String, line: String, text: String) -> void:
	ui.sheet_body.add_child(ui.lbl(head, 19, UI.MAROON, true))
	ui.sheet_body.add_child(ui.lbl(line, UI.F_S, UI.TEAK, true))
	if text != "":
		ui.sheet_body.add_child(_small(ui, text))

static func _small(ui: UI, text: String) -> Label:
	return ui.lbl(text, 13, UI.INK, true)

static func _link(ui: UI, glyph: String, word: String, to: String) -> Button:
	var b := ui.ibtn(glyph, open.bind(ui, to), 1, word, 22)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.clip_text = true
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b
