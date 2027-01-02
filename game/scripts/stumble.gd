class_name Stumble
extends RefCounted
## A game that falls over while it starts, on a phone nobody here can look at. Every step of the start is written down before
## it is taken (user://start.json) and struck out when the kampung stands. The first drawing of the land is many such steps
## ("draw ground", "draw trees" ...: FirstLight). If the last start did not get that far, this one is another one, and every
## further fall takes it a step down the ladder (_down), so that the game opens by the fourth start at the latest:
##   1  gently: the picture is the one of Saver, and the engine's store of ready-made shaders is emptied. A shader that fell while it was
##      handed to the graphics driver is replaced at once by that of build 229, which phones have run for long (shaders/known), and if
##      that falls too by a plain one of a few lines. Shadows, the finish and the bloom, if it was one of them, are simply left out
##   2  the same piece of the drawing again: its shaders are the known ones (a plain one where there is none), the time after that plain
##   3  a third fall in a row, or a second one that no piece can be blamed for: everything plain, no shadows, fog, bloom or finish, half the size
##   4  even so: the piece is not drawn
## What got it in is kept as long as this build is used, and the player reads what the phone itself noted about the fall, to be copied
## and sent (StumbleCard). An update begins at the top again, but gently if the build before it fell, and two steps at a time.
## The player's kampung is never touched, and nothing here changes a phone that has not fallen.
## What is only there for smoothness is no rung of it: the first start of a build draws everything once that will be drawn later (Warm,
## the steps "warm ..."). If the program ends in the middle of that, the next start is as good as any other, without a word; it only does
## not try again with this build (`cold`). Nor does a phone that has just fallen, or is opened gently.
##
## Not every start that did not get there fell. Whoever goes to another app at any step has not fallen (Ear), and before a fall is counted
## Android is asked what it knows of that very run (_heard, verdict; Android 11 and later): swiped away from the list of apps, updated
## or put away by the system for its own reasons is no fall. No card, no rung, and Warm is as it was. But a game that hangs is swiped away
## too: the third such end in a row at the same step (HAND) counts as a fall. Where there is no answer, all is as without the question.
## After an update the shaders that the engine had stored ready-made are thrown away once: they are made again anyway, and
## stale ones are a known way for a graphics driver to fall.
##
## Only on phones and tablets. This file stands on its own feet, like Loading: boot.gd names it before the game is read.

const FILE := "user://start.json"
const STAMP := "res://baked/build.json"
const CACHE := "user://shader_cache"
const DIR := "res://shaders/"
const KNOWN := "res://shaders/known/"
## The pieces of the first drawing that can be drawn otherwise, and the shaders that paint them ("diorama": all of its cuts).
const PAINT := {
	"ground": ["ground", "patch", "turf", "outland"],
	"water": ["water", "fall"],
	"trees": ["diorama", "crown", "crown_see"],
	"houses": ["diorama", "contact", "flag_cloth", "pool", "smoke", "blaze", "diorama_grave"],
	"people": ["diorama", "blaze", "soles", "prints", "eaves"],
	"small things": ["fx_smoke", "fx_splash", "fx_sunbeams", "fx_wing", "fx_rain", "smoke", "pool", "contact", "blaze", "splash"],
	"sky": ["backdrop"],
}
const HAND := 3        # closed by hand so many times in a row at one step: it hangs there
const EXTRA := ["bloom", "shadows", "finish"]   # ...and those that a picture can do without

static var on := OS.has_feature("mobile") or "--stumble" in OS.get_cmdline_user_args()
static var fell := 0             # so many starts in a row did not reach the end
static var at := ""              # where the last one was when it ended
static var plain := {}           # shaders that do not go down well with this phone -> 1: the known one, 2: the plain one; as long as this build is used
static var off := {}             # what is left out, as long: EXTRA, "fog", "size" (drawn at half the size), "bones" (people do not bend), "no <piece>"
static var all := false          # everything plain
static var gentle := false
static var card := false         # there is something to tell the player
static var cold := ""            # why nothing is drawn beforehand as long as this build is used (Warm); "": it may be
static var _hard := 0            # so many of the falls in a row were at something that is drawn
static var _tries := {}          # piece -> how often this build fell there
static var _after := false       # the build before this one fell, and this one has not stood yet
static var _kept: Array = []     # (what stands in for them, and those handed over: held, or they would be read again)
static var _here := {}
static var swipes := 0           # so many times in a row it was closed by hand at that step
static var deaf := false         # Android is not asked with this build: that itself brought the game down
static var said := ""            # what was made of the last end, for the report and the log ("": the last start was whole)
static var phone: Object = null  # checks: stands in for Android
static var _ear: Ear

static func build() -> int:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(STAMP)) if FileAccess.file_exists(STAMP) else null
	return int((d as Dictionary).get("n", 0)) if d is Dictionary else 0

static func _read() -> Dictionary:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE)) if FileAccess.file_exists(FILE) else null
	return d if d is Dictionary else {}

static func _dict(d: Dictionary, k: String) -> Dictionary:
	return d[k] if d.get(k) is Dictionary else {}

## The very first thing.
static func begin() -> void:
	if not on:
		return
	var was := _read()
	var n := build()
	swipes = 0
	deaf = false
	said = ""
	fell = 0
	at = ""
	plain = {}
	off = {}
	all = false
	_hard = 0
	_tries = {}
	_after = false
	cold = ""
	var last := str(was.get("at", ""))
	var warming := last.begins_with("warm")
	var heard := bool(was.get("away", false)) or last == "away"   # (the game itself noticed that the player went)
	deaf = bool(was.get("asking", false)) or (bool(was.get("deaf", false)) and int(was.get("n", -1)) == n)
	var end := "away" if heard else ""
	if last != "" and last != "away" and not (warming and heard):
		end = _asked(was, heard)
		if end == "hand" or (end == "away" and not heard):   # (nobody knows whether it was still moving)
			var place := "warm" if warming else last
			var row := _dict(was, "hand")
			swipes = int(row.get("k", 0)) + 1 if str(row.get("at", "")) == place else 1
			was["hand"] = {"at": place, "k": swipes}
			said += ", %d in a row" % swipes
			if swipes >= HAND:
				end = ""   # it hangs there
	var innocent := end != ""
	if innocent:
		if warming and not heard:
			_sweep(CACHE)   # (the program it was storing may be half a one)
		was["at"] = ""
	elif warming:
		was["at"] = ""   # (not a fall of the game, but not again with this build)
	if int(was.get("n", -1)) != n:
		_sweep(CACHE)
		if was.is_empty() and _old_fell():   # (a build from before this file existed: its log tells)
			fell = 1
			at = "an older build"
			for id in shaders():   # it does not say where: all the known ones at once, so that this start gets through
				if FileAccess.file_exists(KNOWN + id + ".gdshader"):
					plain[id] = 1
		elif str(was.get("at", "")) != "" or int(was.get("fell", 0)) > 0 or bool(was.get("all", false)) or not _dict(was, "plain").is_empty() or not _dict(was, "off").is_empty() or not _dict(was, "tries").is_empty():
			_after = true   # it is told nothing about it: the update may well be what mends it
			_hard = 1
	else:
		at = str(was.get("at", ""))
		fell = int(was.get("fell", 0)) + int(at != "")   # (an end that is no fall leaves the row as it is)
		plain = _dict(was, "plain")
		off = _dict(was, "off")
		all = bool(was.get("all", false))
		_tries = _dict(was, "tries")
		_hard = int(was.get("hard", 0))
		_after = bool(was.get("after", false))
		cold = str(was.get("cold", ""))
		if warming and not innocent:
			cold = last
			_sweep(CACHE)   # (the program it was storing may be half a one)
		if at.begins_with("shader ") or at.begins_with("draw ") or at == "light":
			_hard += 1
			_down()
	gentle = fell > 0 or _after
	card = at != ""
	if gentle and cold == "":
		cold = "gently"
	_here = {"n": n, "fell": fell, "at": "begin", "plain": plain, "off": off, "all": all, "hard": _hard, "tries": _tries, "after": _after, "cold": cold,
		"pid": OS.get_process_id(), "t": int(Time.get_unix_time_from_system() * 1000.0)}   # (by these Android's word is known to be about this run)
	if deaf:
		_here["deaf"] = true
	if swipes > 0 and int(was.get("n", -1)) == n and (innocent or at != ""):
		_here["hand"] = was["hand"]   # (also past HAND: swiped away there once more, that is the next fall)
	_write()
	if said != "":
		printerr("DIAG %s the last start ended at '%s': %s" % [Time.get_time_string_from_system(), last, said])

## One step down the ladder, for what was being drawn when it fell.
static func _down() -> void:
	_sweep(CACHE)
	_sweep_driver()
	var piece := at.trim_prefix("draw ") if at.begins_with("draw ") else ""
	if at.begins_with("shader "):
		_plainer(at.trim_prefix("shader "), 2)
	elif piece in EXTRA:
		off[piece] = 1
	elif PAINT.has(piece):
		_tries[piece] = int(_tries.get(piece, 0)) + 1
		if int(_tries[piece]) + int(_after) >= 2:
			for id: String in PAINT[piece]:
				_plainer(id, 2)
	var again := int(_tries.get(piece, 0)) >= 2
	if all:
		if PAINT.has(piece):
			off["no " + piece] = 1
	elif _hard >= 3 or (_hard >= 2 and not at.begins_with("shader ") and not PAINT.has(piece) and not piece in EXTRA):
		all = true
		for k: String in ["shadows", "finish", "fog"]:
			off[k] = 1
		if not off.has("bloom"):   # (a smaller picture needs the same kind of buffer as the bloom: not if that is what fell)
			off["bloom"] = 1
			off["size"] = 1
		if again and piece == "people":
			off["bones"] = 1
		elif again and piece in ["small things", "sky"]:   # (not all of it is painted by our own shaders, and it is not missed)
			off["no " + piece] = 1

## The known shader in the place of this one, or if that is what fell, the plain one.
static func _plainer(id: String, most: int) -> void:
	var next := mini(int(plain.get(id, 0)) + 1, most)
	if next == 1 and not FileAccess.file_exists(KNOWN + id + ".gdshader"):
		next = 2
	for k in (shaders() if id.begins_with("diorama") else PackedStringArray([id])):   # (these are one shader in six cuts)
		if k == id or k.begins_with("diorama"):
			plain[k] = next if FileAccess.file_exists(KNOWN + k + ".gdshader") else 2   # (one that build 229 did not have yet)

## What this phone goes without, for the report and for Diag; "" when it is nothing.
static func ladder() -> String:
	var l := PackedStringArray()
	if gentle:
		l.append("gently" + (" after an update" if _after else ""))
	if all:
		l.append("everything plain")
	elif not plain.is_empty():
		var words := {1: PackedStringArray(), 2: PackedStringArray()}
		for id: String in plain:
			words[clampi(int(plain[id]), 1, 2)].append(id)
		if not words[1].is_empty():
			l.append("known: " + " ".join(words[1]))
		if not words[2].is_empty():
			l.append("plain: " + " ".join(words[2]))
	if not off.is_empty():
		l.append("off: " + ", ".join(PackedStringArray(off.keys())))
	return " · ".join(l)

## Did the run before this one end while the loading screen was still up?
static func _old_fell() -> bool:
	var text := _last_log()
	return text != "" and not " loading boot " in text

static func _last_log() -> String:
	var names := Array(DirAccess.get_files_at("user://logs"))
	names.sort()
	names.erase("godot.log")   # (this run)
	return FileAccess.get_file_as_string("user://logs/" + str(names[-1])) if not names.is_empty() else ""

static func _write() -> void:
	_put(_here)

static func _put(d: Dictionary) -> void:
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(d))
		f.close()

## This comes now.
static func step(what: String) -> void:
	if on and not _here.is_empty():
		_here["at"] = what
		_write()
		fall(what)

## The kampung stands.
static func whole() -> void:
	if on and not _here.is_empty() and _here["at"] != "":
		_here["at"] = ""
		_here["fell"] = 0
		_here["hard"] = 0
		_here["after"] = false
		_here.erase("hand")
		_here.erase("away")
		_write()

## Hears at every step of the start when the player goes to another app, and when they are back. (It stays: another kampung is such a start too.)
static func listen(root: Node) -> void:
	if on and not is_instance_valid(_ear):
		_ear = Ear.new()
		root.add_child.call_deferred(_ear)

## While a part of the scripts is read on the main thread nothing can be heard; the engine hands it on with the next picture. Who is gone for
## good by then is known to Android alone (verdict).
class Ear extends Node:
	func _notification(what: int) -> void:
		if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
			Stumble.away(true)
		elif what == NOTIFICATION_APPLICATION_RESUMED:
			Stumble.away(false)

static func away(gone: bool) -> void:
	if on and str(_here.get("at", "")) != "" and bool(_here.get("away", false)) != gone:
		if gone:
			_here["away"] = true
		else:
			_here.erase("away")
		_write()

## Tests: --fall=<step> really brings the program down there (never in what is published).
static func fall(what: String) -> void:
	if OS.has_feature("editor") and "--fall=" + what.replace(" ", "_") in OS.get_cmdline_user_args():
		OS.kill(OS.get_process_id())
		OS.delay_msec(5000)

static func shaders() -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at(DIR):
		if f.ends_with(".gdshader"):
			out.append(f.get_basename())
	return out

## Hands one shader to the driver, or a plain one in its place. From then on every load() of it gives this one.
static func ready_shader(id: String) -> void:
	var path := DIR + id + ".gdshader"
	var level := 2 if all else int(plain.get(id, 0))
	if level == 2:
		var s := Shader.new()
		s.code = stand_in(id, FileAccess.get_file_as_string(path))
		s.take_over_path(path)
		_kept.append(s)
		return
	step("shader " + id)
	if level == 1:
		var s: Shader = load(KNOWN + id + ".gdshader")
		s.get_rid()
		s.take_over_path(path)
		_kept.append(s)
		return
	var s: Shader = load(path)
	if s != null:
		s.get_rid()   # (this is what hands it over)
		_kept.append(s)

## A few lines any driver takes. What is painted by its vertices keeps its colours; a mere effect is not drawn.
static func stand_in(id: String, code: String) -> String:
	if "shader_type canvas_item" in code:
		return "shader_type canvas_item;\nvoid fragment() { COLOR = vec4(0.0); }\n"
	if id == "water":
		return "shader_type spatial;\nvoid fragment() { ALBEDO = vec3(0.1, 0.36, 0.42); ROUGHNESS = 0.4; }\n"
	if id == "ground" or id.begins_with("diorama"):   # (a third of the colour shines by itself: the fine ones let the light round the corners)
		var road := ["uniform sampler2D path_map : repeat_disable, filter_linear, hint_default_black;\nuniform float map_size = 48.0;\nvarying vec2 at;\nvoid vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz / map_size; }\n",
			"	c = mix(c, vec3(0.2, 0.13, 0.07), smoothstep(0.1, 0.35, texture(path_map, at).r) * step(0.5, COLOR.a));\n"] if id == "ground" else ["", ""]
		return "shader_type spatial;\nrender_mode cull_disabled;\n%svoid fragment() {\n	vec3 c = pow(COLOR.rgb, vec3(2.2)) * 1.4;\n%s	ALBEDO = c;\n	EMISSION = c * 0.35;\n	ROUGHNESS = 0.9;\n}\n" % road
	if id.begins_with("crown"):   # round scales where the bunches of leaves were, flat on the crown (Crowns.card lays them so)
		return "shader_type spatial;\nrender_mode cull_disabled;\nvoid fragment() {\n	if (length(fract(UV2 * vec2(4.0, 2.0)) * 2.0 - 1.0) > 0.95) {\n		discard;\n	}\n	vec3 c = pow(COLOR.rgb, vec3(2.2)) * 1.4;\n	ALBEDO = c;\n	EMISSION = c * 0.35;\n	ROUGHNESS = 0.9;\n}\n"
	if id == "flag_cloth":
		return "shader_type spatial;\nrender_mode cull_disabled;\nuniform sampler2D flag : source_color, repeat_disable;\nvoid fragment() { ALBEDO = UV2.x > 0.5 ? vec3(0.42, 0.31, 0.17) : texture(flag, UV).rgb; ROUGHNESS = 0.9; }\n"
	if id in ["wayang", "fx_wing", "backdrop"]:
		return "shader_type spatial;\nrender_mode cull_disabled;\nvoid fragment() { ALBEDO = COLOR.rgb; ROUGHNESS = 0.9; }\n"
	if id == "blaze":   # a still tongue of one colour: a fire that is not there at all would leave lamps with nothing on them
		return "shader_type spatial;\nrender_mode unshaded, cull_disabled, shadows_disabled, world_vertex_coords;\nuniform float heat = 1.0;\nuniform float flare = 0.0;\nuniform float loose = 1.0;\nuniform float thin = 0.0;\nuniform float wild = 0.0;\nvoid vertex() {\n	vec2 h = COLOR.rg * COLOR.rg * length(MODEL_MATRIX[1].xyz) * step(UV2.y, 0.5) * (COLOR.a < 0.5 ? 1.0 : heat);\n	VERTEX += INV_VIEW_MATRIX[0].xyz * (UV.x * 2.0 - 1.0) * h.x * 0.5 * (1.0 - UV.y) + vec3(0.0, UV.y * h.y * 1.5, 0.0);\n}\nvoid fragment() { ALBEDO = mix(vec3(1.0, 0.7, 0.25), vec3(1.0, 0.3, 0.05), UV.y); }\n"
	return "shader_type spatial;\nrender_mode unshaded, shadows_disabled;\nvoid fragment() { ALBEDO = vec3(0.0); ALPHA = 0.0; }\n"

## Empties the engine's own store of ready-made shaders (nothing else lies there).
static func _sweep(dir: String) -> void:
	if not DirAccess.dir_exists_absolute(dir):
		return
	for d in DirAccess.get_directories_at(dir):
		_sweep(dir + "/" + d)
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir + "/" + f)

## ...and the one that Android keeps for the graphics driver, in this app's own folder (a cache: Android may empty it at any time as well).
## What the driver has read of it already is still used by this start.
static func _sweep_driver() -> void:
	if OS.get_name() != "Android":
		return
	var parts := OS.get_user_data_dir().split("/", false)   # /data/user/0/<app>/files, or /data/data/<app>/files
	if parts.size() < 3:
		return
	for home: String in ["/data/user_de/0/", "/data/user/0/"]:
		var dir := home + parts[-2] + "/code_cache"
		if not DirAccess.dir_exists_absolute(dir):
			continue
		for d in DirAccess.get_directories_at(dir):
			if "shaders_cache" in d:
				_sweep(dir + "/" + d)
		for f in DirAccess.get_files_at(dir):
			if "shaders_cache" in f:
				DirAccess.remove_absolute(dir + "/" + f)

# ---------- how the last one ended ----------

const AWAY := 300   # ActivityManager.RunningAppProcessInfo: from here on (a mere service, asleep, kept in store) nothing of the app is on the screen

## What ended a run, by Android's ApplicationExitInfo: "hand" the player closed it, "system" Android did, for reasons of its own, "away" it was ended
## from outside while the player was elsewhere; "": a fall. `gone`: the game itself had noticed that the player went.
static func verdict(reason: int, status: int, importance: int, gone: bool) -> String:
	match reason:
		10:                             # user requested: swiped away, or stopped in the phone's settings
			return "hand"
		8, 11, 12, 13, 14, 15, 16:      # a permission changed, the phone's user changed, something it hung on died, other, frozen, the package changed, updated
			return "system"
		4, 5, 6, 7:                     # crash, native crash, does not answer, would not start
			return ""
		3, 9:                           # too little memory, too much of something: a fall of the game if it was in front (gently needs less), and not if it lay in store
			return "away" if gone or importance >= AWAY else ""
		2:                              # a signal. 9 is the one that comes from outside: phones that do not tell of too little memory, and the engine when it is swiped away and its picture does not end in 1.5 s
			return "away" if status == 9 and (gone or importance >= AWAY) else ""
	return "away" if gone else ""       # unknown, ended by itself: only what was noticed counts

## Asks Android about the run that `was` is from, and gives the verdict. That it asks is written down first: should that bring the game down, it is
## not done again with this build, and the end before it counts as it would without an answer.
static func _asked(was: Dictionary, gone: bool) -> String:
	var silent := "away" if gone else ""
	if gone:
		said = "the player was elsewhere"
	if deaf or str(was["at"]) == "report":   # (the report asks Android too)
		said = "Android is not asked%s" % (", " + said if gone else "")
		return silent
	var runtime := _runtime()
	if runtime == null:
		return silent
	var pid := int(was.get("pid", 0))
	var since := int(was.get("t", FileAccess.get_modified_time(FILE) * 1000))   # (a build before this one wrote neither: the last one to end after the file was written is that run)
	var asking := was.duplicate()
	asking["asking"] = true
	_put(asking)
	fall("ask")
	var e := _end_of(runtime, pid, since)
	if e.has("why"):
		said = "Android does not say (%s)%s" % [e["why"], ", " + said if gone else ""]
		return silent
	var v := verdict(e["reason"], e["status"], e["importance"], gone)
	said = "Android: reason %d, status %d, importance %d%s: %s" % [e["reason"], e["status"], e["importance"], ", " + said if gone else "",
		{"hand": "closed by hand", "system": "ended by the system", "away": "ended while the player was elsewhere", "": "a fall"}[v]]
	return v

static func _runtime() -> Object:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--phone=") and OS.has_feature("editor") and phone == null:   # checks: an Android that says this (tools/phone.gd)
			phone = load(ProjectSettings.globalize_path("res://").path_join("../tools/phone.gd")).say(a.substr(8))
	if phone != null:
		return phone
	return Engine.get_singleton("AndroidRuntime") if OS.get_name() == "Android" and Engine.has_singleton("AndroidRuntime") else null

## What Android has noted of the run with this number that ended after `since` (msec); {"why": ...} when there is no such note.
static func _end_of(runtime: Object, pid: int, since: int) -> Dictionary:
	var why: Array[String] = []
	var list := _exits(runtime, pid, 1, why)
	if not why.is_empty():
		return {"why": why[0]}
	if list.is_empty():
		return {"why": "no note of that run"}
	var d := {}
	for k: String in ["getPid", "getTimestamp", "getReason", "getStatus", "getImportance"]:
		var got: Variant = _java(list[0], k, [], why)
		if not got is int:
			return {"why": why[0] if not why.is_empty() else "%s gave no number" % k}
		d[k.trim_prefix("get").to_lower()] = got
	if (pid > 0 and d["pid"] != pid) or d["timestamp"] < since:
		return {"why": "its note is about another run"}
	return d

## Android's notes about the last ends of this app, the newest first (Android 11 and later); `pid` 0: of any run.
static func _exits(runtime: Object, pid: int, most: int, why: Array[String]) -> Array:
	var activity: Variant = _java(runtime, "getActivity", [], why)
	var manager: Variant = _java(activity, "getSystemService", ["activity"], why)
	var app: Variant = _java(activity, "getPackageName", [], why)
	var list: Variant = _java(manager, "getHistoricalProcessExitReasons", [app, pid, most], why)
	var ends: Variant = _java(list, "toArray", [], why)
	return ends if ends is Array else []

# ---------- what to send ----------

## Everything that may say why, as text. `ask`: ask Android as well (not when that itself was the last thing done).
static func report(ask := true) -> String:
	var l := PackedStringArray()
	l.append("Kampung Malaysia %s (%d, %s) · fell %d · at: %s%s" % [ProjectSettings.get_setting("application/config/version"), build(), kind(), fell, at,
		" · closed by hand %d times" % swipes if swipes > 0 else ""])
	l.append("%s %s · %s · %s" % [OS.get_name(), OS.get_version(), OS.get_model_name(), OS.get_processor_name()])
	l.append("%s · %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version()])
	l.append(memory(ask))
	l.append("this start: %s%s" % [ladder(), " · nothing drawn beforehand: " + cold if cold != "" else ""])
	if said != "":
		l.append("that start: " + said)
	if ask and OS.get_name() == "Android":
		l.append_array(_ends(_runtime()))
		l.append_array(_logcat())
	l.append_array(_log())
	return "\n".join(l)

## Where this copy is from: "store" or "apk" (the download).
static func kind() -> String:
	return "store" if OS.has_feature("store") else ("apk" if OS.get_name() == "Android" else "download")

## On Android the engine knows nothing of it: the system's own table is read there.
static func memory(ask := true) -> String:
	var m := OS.get_memory_info()
	if int(m.get("physical", -1)) <= 0:
		m = meminfo(_table(ask))
	var mb := func(k: String) -> String: return "%d MB" % (int(m.get(k, 0)) >> 20) if int(m.get(k, -1)) > 0 else "?"
	return "memory: %s, free %s, to be had %s" % [mb.call("physical"), mb.call("free"), mb.call("available")]

static func _table(ask: bool) -> String:
	var f := FileAccess.open("/proc/meminfo", FileAccess.READ)
	if f != null:
		var text := ""
		while not f.eof_reached() and text.length() < 4000:   # (its length is said to be 0: line by line)
			text += f.get_line() + "\n"
		return text
	var got: Array = []
	if ask and OS.get_name() == "Android":   # (the engine opens no file there outside of the app's own folders)
		OS.execute("/system/bin/cat", ["/proc/meminfo"], got, true)
	return str(got[0]) if not got.is_empty() else ""

static func meminfo(text: String) -> Dictionary:
	var out := {}
	for line in text.split("\n"):
		var k: String = {"MemTotal": "physical", "MemFree": "free", "MemAvailable": "available"}.get(line.get_slice(":", 0).strip_edges(), "")
		if k != "":
			out[k] = int(line.get_slice(":", 1).strip_edges().get_slice(" ", 0)) * 1024   # (in kB)
	return out

## Why Android says the last runs ended (Android 11 and later). In a published build a call to Java that goes wrong says nothing and
## gives null, so every step is looked at, and what stood in the way is said in one line.
## Never call a method of Java that has the name of one of the engine's own (get, set, call ...): in a published build the engine's
## own is taken, and that gives null too. list.get(0) did, and so the reports until 1.0.1 held nothing from Android.
static func _ends(runtime: Object) -> PackedStringArray:
	var why: Array[String] = []
	var out := PackedStringArray()
	var ends := _exits(runtime, 0, 3, why)
	if ends.is_empty() and why.is_empty():
		why.append("its list is empty")
	for k in mini(ends.size(), 3):
		var e: Variant = ends[k]
		var no: Array[String] = []
		out.append("end %d: reason %s, status %s, memory %s kB, %s, importance %s" % [k, _java(e, "getReason", [], why), _java(e, "getStatus", [], no), _java(e, "getPss", [], no),
			_java(e, "getDescription", [], no), _java(e, "getImportance", [], no)])
		if k == 0:
			var tomb: Variant = _java(e, "getTraceInputStream", [], no)   # (Android 12 and later: the whole note about the crash)
			var raw: Variant = _java(tomb, "readAllBytes", [], no) if tomb != null else null
			if raw is PackedByteArray:
				out.append_array(tomb_lines(raw))
			else:
				out.append("(no note about the crash: %s)" % ("; ".join(PackedStringArray(no)) if not no.is_empty() else "Android has none"))
	if not why.is_empty():
		out.append("Android does not say how it ended: %s" % why[0])
	return out

## Calls `method`; null and a word in `why` when that is not possible. (Once something has gone wrong, what hangs on it is not tried.)
static func _java(o: Variant, method: String, args: Array, why: Array[String]) -> Variant:
	if o == null or not o is Object:
		if why.is_empty():
			why.append("nothing to ask for %s" % method)
		return null
	if o.has_method("has_java_method") and not o.has_java_method(method):
		why.append("there is no %s" % method)
		return null
	var got: Variant = (o as Object).callv(method, args)
	var wrong: Variant = Engine.get_singleton("JavaClassWrapper").get_exception() if Engine.has_singleton("JavaClassWrapper") else null
	if wrong != null:
		why.append("%s: %s" % [method, str(wrong.toString()).left(200)])
		return null
	if got == null and why.is_empty() and method != "getDescription":
		why.append("%s gave nothing" % method)
	return got

## The words in Android's own note about a crash, which is not plain text: what it was ended for, and the names of what was running.
static func tomb_lines(raw: PackedByteArray) -> PackedStringArray:
	var out := PackedStringArray()
	var from := -1
	for k in mini(raw.size(), 400000):
		var c := raw[k]
		if c >= 32 and c < 127:
			if from < 0:
				from = k
		elif from >= 0:
			if k - from >= 6:
				var s := raw.slice(from, k).get_string_from_ascii()
				var worth := "abort" in s.to_lower() or "SIG" in s or "error" in s.to_lower() or " " in s or "_Z" in s or s.ends_with(".so")
				if worth and not s in out:
					out.append(s.left(200))
					if out.size() >= 90:
						return out
			from = -1
	return out

## An app may read its own lines of the system's log: the note about a crash is among them, and what the graphics driver said.
static func _logcat() -> PackedStringArray:
	var got: Array = []
	var code := OS.execute("/system/bin/logcat", ["-d", "-b", "crash", "-t", "150", "-v", "brief"], got, true)
	var text := log_text(str(got[0]) if not got.is_empty() else "")
	var out := crash_lines(text)
	if not out.is_empty():
		return out
	out.append("Android's log has no crash: exit %d, %d letters%s" % [code, text.length(), ": " + text.get_slice("\n", 0).left(120) if text != "" else ""])
	got.clear()
	OS.execute("/system/bin/logcat", ["-d", "-t", "1500", "-v", "brief"], got, true)
	out.append_array(driver_lines(str(got[0]) if not got.is_empty() else ""))
	return out

## The log without what stands between its parts ("--------- beginning of main"), and without the phone maker's own marks there, which say nothing
## to us ("--------- beginning of (HKS)3DEE72B4...", "(HKE)..."). That a part about a crash begins is kept.
static func log_text(text: String) -> String:
	var out := PackedStringArray()
	for line in text.split("\n", false):
		var s := line.strip_edges()
		if s != "" and s != "--------- beginning of crash" and (s.begins_with("---------") or s.begins_with("(HK")):
			continue
		out.append(line)
	return "\n".join(out).strip_edges()

## Of all the lines, those of the graphics driver and of what ends a program.
static func driver_lines(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	for line in text.split("\n"):
		var s := line.strip_edges()
		if s.length() < 3 or s[1] != "/" or not s[0] in "WEF":
			continue
		var from := s.substr(2).get_slice("(", 0).to_lower()
		for w: String in ["adreno", "gsl", "kgsl", "egl", "gles", "vulkan", "mali", "libc", "debug", "gralloc", "godot"]:
			if w in from:
				s = s.left(200)
				if not s in out:
					out.append(s)
				break
	return out.slice(maxi(0, out.size() - 25))

static func crash_lines(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	for line in text.split("\n"):
		var s := line.strip_edges()
		for w: String in ["signal", "Abort", "Cause", "backtrace", "#0", "#1", "#2", "name:", "Exception", "at ", "beginning of crash"]:
			if w in s:
				out.append(s.substr(s.find("): ") + 3 if "): " in s else 0).left(200))
				break
	return out.slice(maxi(0, out.size() - 60))   # the last one is the one that matters

## What the engine wrote in the run before this: its errors, and the end.
static func _log() -> PackedStringArray:
	var errors := PackedStringArray()
	var out := PackedStringArray()
	for line in _last_log().split("\n", false):
		var s := line.strip_edges()
		if s == "" or s.begins_with("at:"):
			continue
		out.append(line.left(200))
		if "ERROR" in s and errors.size() < 8 and not line.left(200) in errors:
			errors.append(line.left(200))
	out = out.slice(maxi(0, out.size() - 14))
	for e in errors:
		if not e in out:
			out.insert(0, e)
	return out
