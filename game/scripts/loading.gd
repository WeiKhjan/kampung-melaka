class_name Loading
extends CanvasLayer
## The screen that says "it is running" while a kampung is being opened: at the start of the game and every time the
## land is built again (another kampung, a new place, a short run, back home). It lies over everything, swallows
## every tap and key, and is drawn between the pieces of the work.
##
##   if Loading.cover(get_tree(), "enter", name):     the screen is put up (false: a check, or a device so fast
##       await get_tree().process_frame               that it would only flash); one frame, and it is on the glass
##   await Loading.step("water")                      between two pieces of work: says what comes now, draws a frame
##   Loading.done()                                   the work is over: stays 0.6 s at least, then fades and goes
##
## It stands in the root of the tree and so lives through reload_current_scene. `busy` is true from cover() until the
## kampung is whole: nothing is saved in between (Game.save_game, Main._notification).
##
## This file must stay on its own feet: no other class of the game is named in it. The first scene (boot.gd) shows
## it while the game's scripts are still being read, and naming one of them here would pull them all in first.
##
## What it shows are scenes of the kampung (SCENES, Scenes): photographs that fill the screen, another one every few seconds. They
## are pictures that stand still, and not a film, on purpose: the engine lays out the land on the thread it draws with, and whatever
## moved would stop with it for a quarter of a second up to several seconds. A picture that stands still cannot stop. For the same
## reason nothing else moves over them: no kite, and the lozenges do not breathe. (In a browser the page's own cover lies over all
## this at the start, and that one plays the same scenes as a real film: web/shell.html. tools/make_loading_film.sh makes both.)
##
## Without the scenes (`plain`: the Saver, a start after one that fell over, or where the files are missing) it is the emblem with
## the kite, as it was before: splash.png, the same one the engine shows before any script runs (project.godot, boot_splash) and the
## browser page begins with, in the same place and on the same colour. tools/make_splash.gd draws it, with Emblem below. At the start
## the first scene comes up out of it softly.

const BG := Color(0.07, 0.1, 0.11)      # = boot_splash/bg_color, the clear colour and the browser page
const CREAM := Color("f0e6d0")          # the words of the browser page...
const GOLD := Color("e3b650")           # ...its moving bar...
const TRACK := Color("2c373b")          # ...and what the bar runs on
const TITLE := Color("ffe9a8")          # the title's own letters (UI.show_title)
const PAPER := Color("f7ead0")
const PAPER2 := Color("ecd9b0")
const TEAK := Color("6b4226")
const MAROON := Color("8c2b22")
const JADE := Color("2f7d5f")
const LEAF := Color("5fa646")
const INK := Color("3b2416")
const FONT := "res://assets/fonts/ui.ttf"
const SPLASH := "res://splash.png"

const GRACE := 300      # a build shorter than this (msec) is not worth a screen: it would only flash
const STAY := 600       # once shown, it stays at least this long (msec)
const FADE := 0.35      # and goes softly (s)
const SHOW := 4200      # a scene stays so long (msec), and then until the work lets the next picture through
const BLEND := 700      # one melts into the other in this time (msec), if pictures come quickly enough...
const QUICK := 100      # ...that is no further apart than this; otherwise one simply follows the other
const COME := 350       # the first one comes up out of the emblem at the start of the game (msec)
const PACE := 110       # between two pictures drawn in the middle of the work (msec): about nine a second

## What is being done, in order. "read" (the game's scripts) is only there at the very start.
const STEPS := ["read", "land", "water", "trees", "sights", "village", "paint", "light"]
const WORDS := {
	"read": ["正在翻开故事……", "Opening the story...", "Membuka cerita..."],
	"land": ["正在铺开土地……", "Laying out the land...", "Membentang tanah..."],
	"water": ["正在引来河水……", "Letting the rivers in...", "Mengalirkan sungai..."],
	"trees": ["正在种下丛林……", "Planting the jungle...", "Menanam rimba..."],
	"sights": ["正在立起山石……", "Raising hills and rocks...", "Menegakkan bukit dan batu..."],
	"village": ["正在叫醒村民……", "Waking the villagers...", "Mengejutkan orang kampung..."],
	"paint": ["正在摆好器具……", "Setting out the tools...", "Menyusun perkakas..."],
	"light": ["正在点亮灯火……", "Lighting the lamps...", "Menyalakan pelita..."],
	"warm": ["正在准备你的甘榜……", "Preparing your kampung...", "Menyiapkan kampung anda..."],   # (only in the first start of an app: preparing)
}
## ...and what stands below it then, in the place of the tip.
const ONCE := ["只需这一次，以后打开就快了。", "Only this once. Next time it opens sooner.", "Sekali ini sahaja. Lain kali lebih cepat."]
## ...and under that, as soon as it can be told, how long it still takes (HowLong).
const LEFT := ["还要大约 %d 秒。", "About %d seconds left.", "Kira-kira %d saat lagi."]
const SOON := ["马上就好。", "Almost ready.", "Hampir siap."]
## ...and instead of both, when another picture quality has been chosen in the middle of the game (QualityTurn).
const OTHER := ["正在换成新的画质，请稍等。", "Changing the picture quality. One moment.", "Kualiti gambar sedang ditukar. Sebentar."]
## In the place of the tip while a phone reads the scripts, which it does on the thread that draws.
const STILL := ["画面会停几秒，游戏仍在打开。", "The picture may stand still for a few seconds. It is still opening.", "Gambar mungkin terhenti beberapa saat. Permainan masih dibuka."]
## The scenes, in their order; each of them once for a wide screen and once for an upright one (webp, 1600 x 900 and 900 x 1600).
const SCENES := ["fields", "kite", "sampan", "feast", "pair", "jetty"]
const SCENE := "res://assets/loading/%s_%s.webp"
const NAME := ["甘榜马来西亚", "Kampung Malaysia", "Kampung Malaysia"]
## Small true things about the game, one after the other.
const TIPS := [
	["慢慢来，海风不急。", "Take it slowly. The sea breeze is in no hurry.", "Perlahan-lahan, angin laut tak tergesa-gesa."],
	["点一位村民，可以跟着他走，也可以替他走一走。", "Tap a villager to follow them, or to walk the kampung as them.", "Ketik seorang penduduk untuk mengikutinya, atau berjalan sebagai dia."],
	["甘榜会自己存档，随时可以放下。", "The kampung saves itself. Put it down whenever you like.", "Kampung disimpan sendiri. Berhentilah bila-bila masa."],
	["点仓库里的货物，就知道它是哪里做的。", "Tap any goods in the stores to see where they are made.", "Ketik barang di stor untuk tahu di mana ia dibuat."],
	["悠闲模式里，什么都不会失去。", "In Cozy, nothing is ever lost.", "Dalam Santai, tiada apa yang hilang."],
	["手机吃力？设置里有“省电”。", "Phone struggling? Settings has Saver.", "Telefon berat? Tetapan ada Jimat."],
]

static var it: Loading            # the one that is up, or null
static var busy := false          # a kampung is being put together: nothing may be saved
static var force := -1            # checks: 1 always shown, 0 never
static var args := {}             # checks: start-up switches as Main.arg() shall read them (stands in for the command line)
static var lang := -1             # 0 中文, 1 English, 2 Bahasa Melayu; -1: as the settings file says
static var last_ms := -1          # how long the last build took on this device
static var trail: PackedStringArray = []   # checks: what happened, in order, as "what@frame"
static var eaten := 0             # checks: taps and keys swallowed
static var uses := 0              # how often it has been up (the tips take turns)
static var gentle := false        # this start follows one that fell over (Boot, from Stumble): nothing but the emblem
static var shown: PackedStringArray = []   # checks: the scenes, as "what@frame", "-" for the emblem; how they came: "cut" or "melt"
static var _turn := 0             # the scene that is next: another kampung opened begins where the last one ended

var kind := "enter"       # "boot": from the engine's own splash, so there at once and whole
var _keys: Array = []     # the steps of this run
var _share := -1.0        # how much of the long last step is done, 0..1 (preparing); -1: there is none
var _at := -1             # the one being done
var _t0 := 0              # msec: put up
var _step0 := 0           # msec: the present step began
var _last_frame := 0      # msec: the frame before this one
var _still := 0           # the longest the picture has stood still (msec)...
var _still_in := ""       # ...and during which step
var _times: PackedStringArray = []
var _leaving := false
var _hidden := false      # at the start in a browser: the page's cover lies over the game until it is whole (shell.html)
var _reads := false       # the words below say that the picture may stand still
var _was := ""            # the step before the present one...
var _turned := false      # ...left since the last picture
var _face: Control
var _kite: Control
var _scenes: Scenes       # the photographs, or null: the emblem and its kite
var _name: Label
var _line: Label
var _tip: Label
var _dots: Control
var _film := ""           # --loadfilm=DIR or DIR,MSEC: the pictures drawn go there, one every so often (review)
var _film_every := 100
var _film_n := 0
var _film_t := 0

# ---------- for the game ----------

## Whether a loading screen is wanted at all: not for checks, pictures and the automatic player, which have nobody
## watching and must run exactly as before. --loading=1 puts it up all the same.
static func wanted() -> bool:
	if force >= 0:
		return force == 1
	var user := OS.get_cmdline_user_args()
	for a: String in user:
		if a == "--loading" or a == "--loadonce" or a.begins_with("--loading=") or a.begins_with("--loadfilm="):
			return not a.ends_with("=0")
	if DisplayServer.get_name() == "headless":
		return false
	for a: String in user:
		for k: String in ["shot", "check", "bot", "bench", "sheet", "icon", "bake", "demo", "placed", "seed", "cloudtest"]:
			if a == "--" + k or a.begins_with("--" + k + "="):
				return false
	return true

## Puts the screen up for a build that is about to begin. False when there is none (see wanted) or when the last
## build on this device was over before anyone could have read it. `kind_` "boot": at the start of the game.
static func cover(tree: SceneTree, kind_: String, name_: String) -> bool:
	if it != null and is_instance_valid(it) and not it._leaving:
		it._name.text = name_ if name_ != "" else it._name.text
		busy = true
		return true
	if not wanted() or (force < 0 and last_ms >= 0 and last_ms < GRACE and kind_ != "quality"):
		return false
	if it != null and is_instance_valid(it):   # still fading from the time before: that one goes at once
		it.queue_free()
	it = Loading.new()
	it.kind = kind_
	it._hidden = kind_ == "boot" and OS.has_feature("web")
	it._keys = STEPS.duplicate() if kind_ == "boot" else ([] if kind_ == "quality" else STEPS.slice(1))
	_note("cover:" + kind_)
	it._build()
	it._name.text = name_ if name_ != "" else NAME[tongue()]
	tree.root.add_child.call_deferred(it)   # (the root may be busy putting the first scene in)
	busy = true
	return true

## Between two pieces of work: the piece named `key` begins. A picture is drawn, so the kite moves on; but not more
## often than every PACE msec, because every picture costs a little (on a phone, the wait for the screen's next turn),
## and all of them together must not make the wait noticeably longer. Called more often than that, and whenever
## there is no screen, this returns at once and nothing waits.
static func step(key: String) -> void:
	if not busy or it == null or not is_instance_valid(it) or it._leaving:
		return
	var next := it._advance(key)
	if not next and Time.get_ticks_msec() - it._last_frame < PACE:
		return
	if it._hidden:   # (the browser's own cover is over all this, and moves by itself: no picture is needed)
		if next:
			_note("step:" + key)
			JavaScriptBridge.eval("window.kmStep && window.kmStep()", true)   # (a sign of life: the cover stays)
		return
	await Engine.get_main_loop().process_frame
	if next:
		_note("step:" + key)   # (now, with that picture drawn, the piece is begun)

## On a phone, between two parts of the scripts (boot.gd): so many hundredths of them are read.
static func reading(done: int) -> void:
	if it == null or not is_instance_valid(it) or it._leaving:
		return
	it._reads = true
	it._tip.text = STILL[tongue()]
	it._line.text = WORDS["read"][tongue()] + ("  %d%%" % done if done > 0 else "")

## At the start: the words are still coming in, and the first scene out of the emblem (Boot draws as often as it can until then).
static func coming() -> bool:
	return it != null and is_instance_valid(it) and it.is_inside_tree() and not it._leaving \
		and (it._name.modulate.a < 1.0 or (it._scenes != null and Time.get_ticks_msec() - it._t0 < COME))

## The one long step that an app takes in its first start (Warm): one more lozenge, a line below them that fills, and the words that
## say that it is only this once. `left`: so many seconds more, 0: almost ready, -1: that cannot be told yet.
static func preparing(share: float, left := -1) -> void:
	if not busy or it == null or not is_instance_valid(it) or it._leaving:
		return
	if it._share < 0.0:
		it._keys.append("warm")
		it._tip.add_theme_color_override("font_color", CREAM)   # (small on a phone held sideways, and here it is what one waits for)
	it._share = clampf(share, 0.0, 1.0)
	it._tip.text = (OTHER if it.kind == "quality" else ONCE)[tongue()] + ("" if left < 0 else "\n" + (SOON[tongue()] if left == 0 else LEFT[tongue()] % left))
	await step("warm")

## The kampung is whole. What is on the land is drawn once under the cover (that first picture is the slowest of
## all), then the screen fades and goes; taps are swallowed until it has gone.
static func done() -> void:
	busy = false
	if it == null or not is_instance_valid(it) or it._leaving:
		return
	var me := it
	if me._share < 0.0:   # (otherwise that has been long ago)
		me._advance("light")
	_note("step:light")
	var tree: SceneTree = Engine.get_main_loop()
	await tree.process_frame   # that one picture
	if not is_instance_valid(me):
		return
	if Time.get_ticks_msec() - me._last_frame > me._still:
		me._still = Time.get_ticks_msec() - me._last_frame
		me._still_in = "light"
	me._advance("")
	if me.kind != "quality":
		last_ms = Time.get_ticks_msec() - me._t0
	printerr("DIAG %s loading %s %d ms: %s; stood still %d ms at most (%s); whole %d ms after the start" % [Time.get_time_string_from_system(), me.kind, Time.get_ticks_msec() - me._t0, ", ".join(me._times), me._still, me._still_in, Time.get_ticks_msec()])
	_note("done")
	while Time.get_ticks_msec() - me._t0 < STAY:
		await tree.process_frame
		if not is_instance_valid(me):
			return
	me._leaving = true
	if OS.has_feature("web"):   # the page's own cover has hidden all this until now (shell.html), and fades over the kampung itself
		JavaScriptBridge.eval("window.kmWhole = true; window.kmFilm && window.kmFilm.saver(%s); window.kmReady && window.kmReady()" % ("true" if _saver() else "false"), true)
		if me._hidden:
			me._face.visible = false
	var from := Time.get_ticks_msec()   # (by the clock on the wall: a paused game must not keep the screen up)
	while is_instance_valid(me) and Time.get_ticks_msec() - from < FADE * 1000.0:
		me._face.modulate.a = 1.0 - smoothstep(0.0, 1.0, (Time.get_ticks_msec() - from) / (FADE * 1000.0))
		await tree.process_frame
	if not is_instance_valid(me):
		return
	var film := me._film
	var n := me._film_n
	me.queue_free()
	if it == me:
		it = null
	_note("gone")
	if "--loadonce" in OS.get_cmdline_user_args():   # timing: that is all
		tree.quit()
	elif film != "" and force < 0 and "--loadfilm-stay" not in OS.get_cmdline_user_args():   # review: two pictures of what it left behind, and that is all
		for k in 2:
			await tree.create_timer(0.5).timeout
			await RenderingServer.frame_post_draw
			tree.root.get_texture().get_image().save_png("%s/%02d_%03d_after%d.png" % [film, uses, n + 1 + k, k])
		tree.quit()

## True while the screen is up, fading included: no tap reaches the game.
static func up() -> bool:
	return it != null and is_instance_valid(it)

## For the checks: what happened, and in which frame (two things in one frame had no picture between them).
static func _note(what: String) -> void:
	trail.append("%s@%d" % [what, Engine.get_process_frames()])
	if trail.size() > 200:
		trail.remove_at(0)

static func tongue() -> int:
	if lang >= 0:
		return clampi(lang, 0, 2)
	var l := 2   # as Prefs has it: Bahasa Malaysia until the player chooses
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--lang="):
			return clampi(int(a.substr(7)), 0, 2)
	if FileAccess.file_exists("user://settings.json"):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("user://settings.json"))
		if d is Dictionary:
			l = clampi(int((d as Dictionary).get("lang", l)), 0, 2)
	return l

## The Saver is on: as the settings file says (Prefs is not to be named here).
static func _saver() -> bool:
	if FileAccess.file_exists("user://settings.json"):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("user://settings.json"))
		return d is Dictionary and bool((d as Dictionary).get("low", false))
	return false

# ---------- the screen itself ----------

func _init() -> void:
	layer = 120                           # over the interface, the title and every card
	process_mode = Node.PROCESS_MODE_ALWAYS

func _ready() -> void:
	_place()
	_face.grab_focus.call_deferred()

func _build() -> void:
	_t0 = Time.get_ticks_msec()
	_step0 = _t0
	_last_frame = _t0
	uses += 1
	_face = Control.new()
	_face.set_anchors_preset(Control.PRESET_FULL_RECT)
	_face.mouse_filter = Control.MOUSE_FILTER_STOP   # every tap ends here
	_face.focus_mode = Control.FOCUS_ALL
	add_child(_face)
	var back := Backdrop.new()
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.add_child(back)
	if not _hidden and not gentle and not _saver() and FileAccess.file_exists(SCENE % [SCENES[0], "wide"]):
		_scenes = Scenes.new()
		_scenes.set_anchors_preset(Control.PRESET_FULL_RECT)
		_scenes.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if kind == "boot":
			_turn = 0   # (always with the same one: it is the first of the film in the browser too)
		_scenes.begin(_turn)
		_face.add_child(_scenes)
	else:
		shown.append("-@%d" % Engine.get_process_frames())
	_kite = Kite.new()
	_kite.visible = _scenes == null
	_kite.set_anchors_preset(Control.PRESET_FULL_RECT)
	_kite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.add_child(_kite)
	var f: Font = load(FONT) if ResourceLoader.exists(FONT) else null
	_name = _label(f, 46, TITLE)
	_line = _label(f, 26, CREAM)
	_tip = _label(f, 22, Color(CREAM, 0.78))
	_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip.text = TIPS[(uses - 1) % TIPS.size()][tongue()]
	_dots = Dots.new()
	_dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.add_child(_dots)
	(_dots as Dots).of = self
	if kind == "boot":   # it follows the engine's own picture without a seam: what is new comes in softly (_process)
		for c: Control in [_scenes, _kite, _name, _line, _tip, _dots]:
			if c != null:
				c.modulate.a = 0.0
	_face.resized.connect(_place)
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--loadfilm="):
			_film = a.substr(11).get_slice(",", 0)
			_film_every = maxi(int(a.substr(11).get_slice(",", 1)), 50) if a.contains(",") else 100
			DirAccess.make_dir_recursive_absolute(_film)
	if kind == "boot":
		_advance(_keys[0])
		_note("step:" + _keys[0])

func _label(f: Font, px: int, col: Color) -> Label:
	var l := Label.new()
	if f != null:
		l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.clip_text = true
	_face.add_child(l)
	return l

## The picture fills a square as high or as wide as the screen's short side, in the middle (as the engine's splash
## does); the words stand in its lower part.
func _place() -> void:
	var vs := _face.size
	if _scenes != null:
		_place_low(vs)
		return
	var s := minf(vs.x, vs.y)
	var top := (vs.y - s) * 0.5
	var u := s / 1024.0
	var w := minf(vs.x - 40.0, 900.0)
	var x := (vs.x - w) * 0.5
	_name.position = Vector2(x, top + 748.0 * u)
	_name.size = Vector2(w, 62)
	_line.position = Vector2(x, top + 838.0 * u)
	_line.size = Vector2(w, 34)
	_dots.position = Vector2(x, top + 892.0 * u)
	_dots.size = Vector2(w, 22)
	_tip.position = Vector2(x, top + 934.0 * u)
	_tip.size = Vector2(w, 60)

## Over the scenes the words stand at the lower edge, on the dark ground there, clear of what the phone keeps for itself.
func _place_low(vs: Vector2) -> void:
	var w := minf(vs.x - 40.0, 900.0)
	var x := (vs.x - w) * 0.5
	var y := vs.y - maxf(vs.y * 0.035, 20.0) - _edge(vs.y) - 212.0
	_name.position = Vector2(x, y)
	_name.size = Vector2(w, 62)
	_line.position = Vector2(x, y + 66.0)
	_line.size = Vector2(w, 34)
	_dots.position = Vector2(x, y + 106.0)
	_dots.size = Vector2(w, 22)
	_tip.position = Vector2(x, y + 146.0)
	_tip.size = Vector2(w, 60)
	_scenes.ground = y

## How much of the lower edge the phone keeps for itself (the line at the bottom), in this screen's units.
func _edge(high: float) -> float:
	if not OS.has_feature("mobile"):
		return 0.0
	var px := float(DisplayServer.window_get_size().y)
	return clampf(px - DisplayServer.get_display_safe_area().end.y, 0.0, px * 0.1) / maxf(px, 1.0) * high

## False when `key` is the piece being done already (one piece, cut in two for a picture in between).
func _advance(key: String) -> bool:
	if key != "" and _at >= 0 and _at < _keys.size() and _keys[_at] == key:
		return false
	var now := Time.get_ticks_msec()
	_was = _keys[_at] if _at >= 0 and _at < _keys.size() else ""
	_turned = true
	if _at >= 0 and _at < _keys.size():
		_times.append("%s %d" % [_keys[_at], now - _step0])
	_step0 = now
	if key == "":
		_at = _keys.size()   # all done
	else:
		var k := _keys.find(key)
		if k < 0:
			return false
		_at = k
		_line.text = WORDS[key][tongue()]
		if _reads and key != "read":
			_reads = false
			_tip.text = TIPS[(uses - 1) % TIPS.size()][tongue()]
	_dots.queue_redraw()
	return true

func _process(_dt: float) -> void:
	var now := Time.get_ticks_msec()
	if not _leaving and now - _last_frame > _still:
		_still = now - _last_frame   # (the work between two pictures is that of the piece that has just been left)
		_still_in = _was if _turned and _was != "" else ("the old kampung going" if _at < 0 else (_keys[_at] if _at < _keys.size() else "end"))
	_turned = false
	_last_frame = now
	if kind == "boot" and _kite.modulate.a < 1.0:
		for c: Control in [_scenes, _kite, _name, _line, _tip, _dots]:
			if c != null:
				c.modulate.a = clampf((now - _t0) / float(COME), 0.0, 1.0)
	if _scenes != null and not _leaving:
		_scenes.tend(now, kind != "boot" or now - _t0 > COME, _reads)
	if get_index() != get_parent().get_child_count() - 1:
		get_parent().move_child(self, -1)   # last in the tree: first to be asked about every tap and key
	if _scenes == null:
		_kite.queue_redraw()
	_dots.queue_redraw()
	if _film != "" and now - _film_t >= _film_every:
		_film_t = now
		_shoot.call_deferred()

func _shoot() -> void:
	await RenderingServer.frame_post_draw
	if not is_instance_valid(self):
		return
	var img := get_viewport().get_texture().get_image()
	if img != null:
		_film_n += 1
		img.save_png("%s/%02d_%03d_%05d.png" % [_film, uses, _film_n, Time.get_ticks_msec() - _t0])

## Nothing gets past: not a tap, not a key, not Android's Back button as a key.
func _input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion or ev is InputEventScreenDrag:
		get_viewport().set_input_as_handled()
		return
	if ev.is_pressed():
		eaten += 1
	get_viewport().set_input_as_handled()

# ---------- what is drawn ----------

## The dark ground and the emblem in the middle of it.
class Backdrop extends Control:
	var tex: Texture2D
	func _ready() -> void:
		if ResourceLoader.exists(Loading.SPLASH):
			tex = load(Loading.SPLASH)
		resized.connect(queue_redraw)
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Loading.BG)
		var s := minf(size.x, size.y)
		var o := (size - Vector2(s, s)) * 0.5
		if tex != null:
			draw_texture_rect(tex, Rect2(o, Vector2(s, s)), false)
		else:
			Loading.Emblem.paint(self, o, s / 1024.0)

## The scenes of the kampung, filling the screen whatever its shape. One is on the glass, and one more is got ready in good time
## before its turn: there are never more than two, and both go with the screen.
class Scenes extends Control:
	var ground := 0.0         # from here down the words stand
	var _now: Texture2D
	var _next: Texture2D
	var _k := 0               # which one is next
	var _since := 0           # msec: the present one is there alone
	var _melt := -1           # msec: the next one began to come (-1: it does not yet)
	var _last := 0            # msec: the picture before this one
	var _slow := 9            # so many pictures ago they came too slowly for one scene to melt into another

	func _init() -> void:
		resized.connect(queue_redraw)

	func begin(k: int) -> void:
		_k = k
		_now = _read()
		_mark("first")
		_since = Time.get_ticks_msec()
		_last = _since

	## The next one, from its file (some 30 msec). The one for a wide screen also serves an upright one, cut to it, and the other way
	## round: when the phone is turned meanwhile.
	func _read() -> Texture2D:
		var vs := ((Engine.get_main_loop() as SceneTree).root as Window).size
		var img := Image.new()
		for shape: String in (["tall", "wide"] if vs.y > vs.x else ["wide", "tall"]):
			if img.load_webp_from_buffer(FileAccess.get_file_as_bytes(Loading.SCENE % [Loading.SCENES[_k], shape])) == OK:
				return ImageTexture.create_from_image(img)
		return null

	func _mark(how: String) -> void:
		Loading.shown.append("%s@%d:%s" % [Loading.SCENES[_k], Engine.get_process_frames(), how])
		if Loading.shown.size() > 200:
			Loading.shown.remove_at(0)
		_k = (_k + 1) % Loading.SCENES.size()
		Loading._turn = _k

	## Before every picture. `may`: another one may come. `one`: a phone reads the scripts, which needs more memory than anything after
	## it, and stands still meanwhile; so the next one is only read when its turn has come, and there are never two of them for long.
	func tend(now: int, may: bool, one := false) -> void:
		_slow = 0 if now - _last > Loading.QUICK else _slow + 1
		_last = now
		if _melt >= 0:
			if _slow == 0 or now - _melt >= Loading.BLEND:   # (held up in the middle of it: then it is over)
				_take(now)
			queue_redraw()
		elif not may:
			return
		if _melt < 0 and _next == null:
			if now - _since > (Loading.SHOW if one else Loading.SHOW / 2):
				_next = _read()
				if _next == null:
					_since = now   # (not to be read: the present one stays)
		if _melt < 0 and _next != null and now - _since > Loading.SHOW:
			if _slow >= 3 and not one:
				_mark("melt")
				_melt = now
			else:
				_mark("cut")
				_take(now)
			queue_redraw()

	func _take(now: int) -> void:
		_now = _next
		_next = null
		_melt = -1
		_since = now

	func _draw() -> void:
		_fill(_now, 1.0)
		if _melt >= 0 and _next != null:
			_fill(_next, smoothstep(0.0, 1.0, (_last - _melt) / float(Loading.BLEND)))
		# a soft dark ground under the words
		var top := ground - 100.0
		var mid := ground + 30.0
		_shade(top, mid, 0.0, 0.62)
		_shade(mid, size.y, 0.62, 0.86)

	func _shade(y0: float, y1: float, a0: float, a1: float) -> void:
		var c0 := Color(Loading.BG, a0)
		var c1 := Color(Loading.BG, a1)
		draw_polygon(PackedVector2Array([Vector2(0, y0), Vector2(size.x, y0), Vector2(size.x, y1), Vector2(0, y1)]), PackedColorArray([c0, c0, c1, c1]))

	func _fill(t: Texture2D, a: float) -> void:
		if t == null:
			return
		var ts := t.get_size()
		var part := size / maxf(size.x / ts.x, size.y / ts.y)   # so much of it is seen
		draw_texture_rect_region(t, Rect2(Vector2.ZERO, size), Rect2((ts - part) * 0.5, part), Color(1, 1, 1, a))

## The picture of the game: a round paper window with a teak rim, a house on stilts and a palm in it, and a ring of
## batik lozenges around. Drawn on a field of 1024 x 1024 with `u` screen units to one of its own; `o` is its corner.
class Emblem:
	const C := Vector2(512, 430)
	const R := 232.0

	static func paint(ci: CanvasItem, o: Vector2, u: float) -> void:
		var c := o + C * u
		# the lattice of lozenges round the window
		for k in 28:
			var a := TAU * k / 28.0
			var p := c + Vector2(cos(a), sin(a)) * (R + 46.0) * u
			_lozenge(ci, p, a, (11.0 if k % 2 == 0 else 7.0) * u, Loading.GOLD if k % 2 == 0 else Loading.JADE)
		ci.draw_circle(c, (R + 20.0) * u, Loading.TEAK, true, -1.0, true)
		ci.draw_circle(c, (R + 6.0) * u, Loading.GOLD, true, -1.0, true)
		ci.draw_circle(c, R * u, Loading.PAPER, true, -1.0, true)
		# evening sun
		ci.draw_circle(c + Vector2(88, -52) * u, 58.0 * u, Color("f6d98a"), true, -1.0, true)
		ci.draw_circle(c + Vector2(88, -52) * u, 42.0 * u, Loading.GOLD, true, -1.0, true)
		# a far hill and the ground, cut to the round window
		_segment(ci, c, R * u, 30.0 * u, Color("a9c48a"), 26.0 * u, 0.6)
		_segment(ci, c, R * u, 96.0 * u, Loading.JADE, 0.0, 0.0)
		_segment(ci, c, R * u, 170.0 * u, Color("5d93a8"), 0.0, 0.0)   # the strait
		# the palm
		var foot := c + Vector2(128, 104) * u
		var crown := c + Vector2(150, -78) * u
		var trunk := PackedVector2Array()
		for k in 9:
			var t := k / 8.0
			trunk.append(foot.lerp(crown, t) + Vector2(sin(t * PI) * -16.0 * u, 0))
		ci.draw_polyline(trunk, Loading.TEAK, 12.0 * u, true)
		for a: float in [-2.9, -2.35, -1.75, -1.2, -0.6, -0.1]:
			_frond(ci, crown, a, 92.0 * u, Loading.JADE if a < -0.9 and a > -2.5 else Color("276a50"))
		ci.draw_circle(crown + Vector2(4, 12) * u, 9.0 * u, Loading.TEAK, true, -1.0, true)
		ci.draw_circle(crown + Vector2(-12, 14) * u, 8.0 * u, Loading.INK, true, -1.0, true)
		# the house on its stilts
		var h := c + Vector2(-62, 40) * u
		for x: float in [-70.0, -24.0, 24.0, 70.0]:
			ci.draw_line(h + Vector2(x, 34) * u, h + Vector2(x, 72) * u, Loading.TEAK, 9.0 * u, true)
		ci.draw_rect(Rect2(h + Vector2(-84, 28) * u, Vector2(168, 10) * u), Loading.TEAK)
		ci.draw_rect(Rect2(h + Vector2(-76, -30) * u, Vector2(152, 60) * u), Loading.PAPER2)
		ci.draw_rect(Rect2(h + Vector2(-76, -30) * u, Vector2(152, 60) * u), Loading.TEAK, false, 5.0 * u)
		ci.draw_rect(Rect2(h + Vector2(-16, -12) * u, Vector2(32, 42) * u), Loading.INK)
		for x: float in [-52.0, 40.0]:
			ci.draw_rect(Rect2(h + Vector2(x, -12) * u, Vector2(16, 20) * u), Loading.TEAK)
		var roof := PackedVector2Array([h + Vector2(-112, -26) * u, h + Vector2(-98, -44) * u, h + Vector2(-60, -84) * u, h + Vector2(-74, -112) * u,
			h + Vector2(-40, -92) * u, h + Vector2(40, -92) * u, h + Vector2(74, -112) * u, h + Vector2(60, -84) * u, h + Vector2(98, -44) * u, h + Vector2(112, -26) * u])
		ci.draw_colored_polygon(roof, Loading.MAROON)
		roof.append(roof[0])
		ci.draw_polyline(roof, Loading.INK, 4.0 * u, true)
		ci.draw_line(h + Vector2(-84, -52) * u, h + Vector2(84, -52) * u, Color("b0483a"), 4.0 * u, true)
		# steps down to the ground
		for k in 3:
			ci.draw_line(h + Vector2(-14, 44 + k * 10) * u, h + Vector2(14, 44 + k * 10) * u, Loading.INK, 4.0 * u, true)

	static func _lozenge(ci: CanvasItem, p: Vector2, a: float, r: float, col: Color) -> void:
		var d := Vector2(cos(a), sin(a))
		var n := Vector2(-d.y, d.x)
		var pts := PackedVector2Array([p + d * r * 1.5, p + n * r, p - d * r * 1.5, p - n * r])
		ci.draw_colored_polygon(pts, col)
		pts.append(pts[0])
		ci.draw_polyline(pts, col, 1.0, true)

	## The part of the disc below the line `drop` under its middle; `bump` > 0 lifts the line into a hill.
	static func _segment(ci: CanvasItem, c: Vector2, r: float, drop: float, col: Color, bump: float, at: float) -> void:
		var a0 := asin(clampf(drop / r, -1.0, 1.0))
		var pts := PackedVector2Array()
		for k in 33:
			var a := a0 + (PI - 2.0 * a0) * k / 32.0
			pts.append(c + Vector2(cos(a), sin(a)) * r)
		if bump > 0.0:
			var x0 := pts[pts.size() - 1].x
			var x1 := pts[0].x
			for k in range(1, 16):
				var t := k / 16.0
				pts.append(Vector2(lerpf(x0, x1, t), c.y + drop - bump * exp(-pow((t - at) * 3.4, 2.0)) * 2.4))
		ci.draw_colored_polygon(pts, col)

	static func _frond(ci: CanvasItem, from: Vector2, a: float, l: float, col: Color) -> void:
		var d := Vector2(cos(a), sin(a))
		var n := Vector2(-d.y, d.x)
		var pts := PackedVector2Array()
		for k in 9:
			var t := k / 8.0
			pts.append(from + d * l * t + Vector2(0, l * 0.42 * t * t) + n * sin(t * PI) * l * 0.13)
		for k in range(7, 0, -1):
			var t := k / 8.0
			pts.append(from + d * l * t + Vector2(0, l * 0.42 * t * t) - n * sin(t * PI) * l * 0.05)
		ci.draw_colored_polygon(pts, col)
		pts.append(pts[0])
		ci.draw_polyline(pts, col, 1.0, true)

## What moves: a wau bulan on its line over the kampung, swaying in the wind by the clock (never by the game's dice).
class Kite extends Control:
	func _draw() -> void:
		var s := minf(size.x, size.y)
		var o := (size - Vector2(s, s)) * 0.5
		var u := s / 1024.0
		var t := Time.get_ticks_msec() * 0.001
		var hand := o + (Loading.Emblem.C + Vector2(-150, 150)) * u            # where the line is held, at the edge of the window
		var at := o + Vector2(742.0 + sin(t * 0.9) * 46.0 + sin(t * 2.3) * 9.0, 150.0 + cos(t * 1.25) * 26.0 + sin(t * 0.55) * 12.0) * u
		var lean := sin(t * 0.9 + 0.7) * 0.2 + sin(t * 2.3) * 0.05 + 0.18
		# the line sags a little and swings after the kite
		var line := PackedVector2Array()
		for k in 17:
			var q := k / 16.0
			line.append(hand.lerp(at, q) + Vector2(0, sin(q * PI) * (34.0 + sin(t * 1.7) * 8.0) * u))
		draw_polyline(line, Color(Loading.CREAM, 0.55), maxf(1.5 * u, 1.0), true)
		draw_set_transform(at, lean, Vector2(u, u))
		# two streamers from the wing tips, waving
		for side: float in [-1.0, 1.0]:
			var tail := PackedVector2Array()
			for k in 12:
				var q := k / 11.0
				tail.append(Vector2(side * 92.0 + sin(t * 5.0 + q * 5.0 + side) * 10.0 * q, 6.0 + q * 120.0))
			draw_polyline(tail, Loading.GOLD, 3.5, true)
		# the wing: a broad bow
		var wing := PackedVector2Array()
		for k in 25:
			var a := PI + PI * k / 24.0
			wing.append(Vector2(cos(a) * 96.0, sin(a) * 40.0 + 4.0))
		for k in 25:
			var a := PI * k / 24.0
			wing.append(Vector2(cos(a) * 96.0, sin(a) * 15.0 + 4.0))
		draw_colored_polygon(wing, Loading.MAROON)
		wing.append(wing[0])
		draw_polyline(wing, Loading.GOLD, 3.0, true)
		# the leaf pattern on the paper
		for side: float in [-1.0, 1.0]:
			draw_arc(Vector2(side * 44.0, -6.0), 15.0, 0.0, TAU, 20, Loading.GOLD, 2.5, true)
			draw_circle(Vector2(side * 44.0, -6.0), 5.0, Loading.PAPER, true, -1.0, true)
		draw_circle(Vector2(0, -12), 9.0, Loading.GOLD, true, -1.0, true)
		# the spine and the moon under it
		draw_line(Vector2(0, -44), Vector2(0, 74), Loading.GOLD, 4.0, true)
		draw_colored_polygon(PackedVector2Array([Vector2(0, -62), Vector2(9, -40), Vector2(-9, -40)]), Loading.GOLD)
		var moon := PackedVector2Array()
		for k in 25:
			var a := PI * k / 24.0
			moon.append(Vector2(cos(a) * 46.0, 62.0 + sin(a) * 46.0))
		for k in 25:
			var a := PI - PI * k / 24.0
			moon.append(Vector2(cos(a) * 46.0, 62.0 + sin(a) * 24.0))
		draw_colored_polygon(moon, Loading.PAPER)
		moon.append(moon[0])
		draw_polyline(moon, Loading.GOLD, 3.0, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## One lozenge for every piece of the work: gold when done, breathing while it is being done, dim before.
class Dots extends Control:
	var of: Loading
	func _draw() -> void:
		if of == null:
			return
		var n := of._keys.size()
		var gap := 30.0
		var x0 := size.x * 0.5 - gap * (n - 1) * 0.5
		var t := Time.get_ticks_msec() * 0.001
		var still := of._scenes != null   # (over a photograph nothing breathes: it would be seen to stop)
		for k in n:
			var p := Vector2(x0 + k * gap, size.y * 0.5)
			var r := 7.0
			var col := Color(Loading.CREAM, 0.3) if still else Loading.TRACK
			if k < of._at:
				col = Loading.GOLD
			elif k == of._at:
				r = 9.0 if still else 8.0 + sin(t * 5.0) * 2.0
				col = Loading.CREAM if still else Loading.GOLD.lerp(Loading.CREAM, 0.5 + 0.5 * sin(t * 5.0))
			var pts := PackedVector2Array([p + Vector2(r * 1.25, 0), p + Vector2(0, r), p - Vector2(r * 1.25, 0), p - Vector2(0, r)])
			draw_colored_polygon(pts, col)
			pts.append(pts[0])
			draw_polyline(pts, col, 1.0, true)
		if of._share >= 0.0:
			var w := gap * (n - 1)
			var y := size.y * 0.5 + 15.0
			draw_line(Vector2(x0, y), Vector2(x0 + w, y), Color(Loading.CREAM, 0.3) if still else Loading.TRACK, 3.0)
			draw_line(Vector2(x0, y), Vector2(x0 + w * of._share, y), Loading.GOLD, 3.0)
