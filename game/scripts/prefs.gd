class_name Prefs
extends RefCounted
## Player settings, kept apart from the save so that "start over" does not lose them.

const PATH := "user://settings.json"
static var sound := true
static var music := true
static var vol_sound := 1.0     # the two volume bars in Settings, 0..1 (how far the bar is; Sfx squares it)
static var vol_music := 1.0
static var low := false
static var seen_intro := false
static var by_hand := false     # the player has chosen the graphics: the speed check leaves them alone

static var quick_night := true  # the hours in which the whole kampung sleeps go by faster (Moments)
static var hazards := true      # the long rain with its flood and lightning comes now and then (Hazard)
static var auto_cam := true     # the camera goes by itself to feasts, family days and trouble (Moments)
static var buzz := true         # phones: a short buzz when something is built or gathered (Feel)
static var doing := true        # small pictures over people's heads tell what they are doing (Doing)
static var sit_back := true     # after a few minutes without a touch the interface fades and a programme of pictures begins (Moments)
static var album := true          # the kampung's album takes small pictures of its special moments by itself (AlbumWatch)
static var soft := true          # photographs: the background is soft, who or what they are of is sharp (PhotoLens)
static var told_sit := false    # the note about that has been shown
static var told_glim := false   # the note about the lights on the water has been shown
static var told_night := false  # the note about the quick night has been shown
static var told_malam := false  # the note about what goes on after dinner has been shown
static var told_code := false   # the player has been asked whether the kampung should have a code (CodeNote)

static var told_trees := false  # the sliding hand has been shown for the Clear Land tool (Laying)
static var told_lay := false    # ...and for roads and fences
static var told_turn := false   # the line that the view can be turned has been shown, or it has been turned (Compass)
static var told_thumb := false  # ...that one thumb on the compass does it, or one has (the same)

static var told_side := 0       # so often the card that suggests turning an upright phone has come (TurnNote)
static var told_home := 0       # so often the card about the phone's home screen has come (HomeNote); 3: done with
static var home_next := 0       # ...and not before this time (unix)
static var sideways := false    # phones, in the app: the picture lies sideways however the phone is held

static var book_page := "building"   # the subject of the book of culture that was open last (BookCards)
static var full := false         # computers: the whole screen (Desk)

static var walk_zoom := 0.0     # how near the player likes the view when walking as a villager (0: not chosen yet; WalkCam)

static var eyes := false         # walking as a villager one looks out of their own eyes (Eyes)
static var told_keys := false    # which keys walk has been said, to somebody without fingers on the glass (Walk)
static var told_eyes := false    # ...and how to look round there has been said

static var tutor := 0           # how far the first-minutes hints have got; -1: seen or skipped
static var tutor_me := 0        # ...and the guide to living here as a villager (TutorWalk): -1 likewise

static func load_all() -> void:
	L.lang = 2   # everybody starts in Bahasa Malaysia; the choice made in the game is kept (below)
	low = OS.has_feature("mobile") and OS.get_processor_count() <= 4
	if not FileAccess.file_exists(PATH):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if typeof(d) != TYPE_DICTIONARY:
		return
	L.lang = clampi(int(d.get("lang", L.lang)), 0, 2)
	sound = bool(d.get("sound", true))
	music = bool(d.get("music", true))
	vol_sound = clampf(float(d.get("vs", 1.0)), 0.0, 1.0)
	vol_music = clampf(float(d.get("vm", 1.0)), 0.0, 1.0)
	low = bool(d.get("low", low))
	seen_intro = bool(d.get("intro", false))
	by_hand = bool(d.get("hand", false))
	tutor = int(d.get("tutor", 0))
	tutor_me = int(d.get("tutor_me", 0))
	quick_night = bool(d.get("qn", true))
	auto_cam = bool(d.get("cam", true))
	hazards = bool(d.get("hz", true))
	buzz = bool(d.get("bz", true))
	doing = bool(d.get("dg", true))
	sit_back = bool(d.get("sb", true))
	told_sit = bool(d.get("tsb", false))
	album = bool(d.get("al", true))
	soft = bool(d.get("sf", true))
	told_night = bool(d.get("tn", false))
	told_glim = bool(d.get("tg", false))
	told_malam = bool(d.get("tm", false))
	told_code = bool(d.get("tc", false))
	told_trees = bool(d.get("ts", false))
	told_lay = bool(d.get("tl", false))
	told_turn = bool(d.get("tv", false))
	told_thumb = bool(d.get("tt", false))
	told_side = int(d.get("tw", 0))
	told_home = int(d.get("hm", 0))
	home_next = int(d.get("hn", 0))
	sideways = bool(d.get("sw", false))
	walk_zoom = float(d.get("wz", 0.0))
	eyes = bool(d.get("ey", false))
	told_eyes = bool(d.get("te", false))
	told_keys = bool(d.get("tk", false))
	full = bool(d.get("full", false))
	book_page = str(d.get("bk", "building"))

static func save_all() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"lang": L.lang, "sound": sound, "music": music, "vs": vol_sound, "vm": vol_music, "low": low, "intro": seen_intro, "hand": by_hand, "tutor": tutor, "tutor_me": tutor_me,
			"qn": quick_night, "cam": auto_cam, "hz": hazards, "bz": buzz, "dg": doing, "tn": told_night, "tg": told_glim, "tm": told_malam, "tc": told_code, "tw": told_side, "hm": told_home, "hn": home_next, "sw": sideways, "ts": told_trees, "tl": told_lay, "tv": told_turn, "tt": told_thumb, "wz": walk_zoom, "ey": eyes, "te": told_eyes, "tk": told_keys, "full": full, "sb": sit_back, "tsb": told_sit, "al": album, "sf": soft, "bk": book_page}))
		f.close()
