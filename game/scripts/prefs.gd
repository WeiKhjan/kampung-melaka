class_name Prefs
extends RefCounted
## Player settings, kept apart from the save so that "start over" does not lose them.

const PATH := "user://settings.json"
static var sound := true
static var music := true
static var low := false
static var seen_intro := false
static var auto_done := false   # the one-time speed check has run on this device

static var tutor := 0           # how far the first-minutes hints have got; -1: seen or skipped

static func load_all() -> void:
	var loc := OS.get_locale_language()
	L.lang = 0 if loc == "zh" else (2 if loc in ["ms", "id"] else 1)
	low = OS.has_feature("mobile") and OS.get_processor_count() <= 4
	if not FileAccess.file_exists(PATH):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if typeof(d) != TYPE_DICTIONARY:
		return
	L.lang = clampi(int(d.get("lang", L.lang)), 0, 2)
	sound = bool(d.get("sound", true))
	music = bool(d.get("music", true))
	low = bool(d.get("low", low))
	seen_intro = bool(d.get("intro", false))
	auto_done = bool(d.get("auto", false))
	tutor = int(d.get("tutor", 0))

static func save_all() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"lang": L.lang, "sound": sound, "music": music, "low": low, "intro": seen_intro, "auto": auto_done, "tutor": tutor}))
		f.close()
