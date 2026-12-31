class_name Stumble
extends RefCounted
## A game that falls over while it starts, on a phone nobody here can look at. Every step of the start is written down before
## it is taken (user://start.json) and struck out when the kampung stands. If the last start did not get that far, this one
##   - goes gently: the picture is the one of Saver;
##   - does without the shader that was being handed to the graphics driver when it fell: the one of build 229, which phones
##     have run for long, stands in for it (shaders/known), and if that falls too, a plain one of a few lines;
##   - says so, with what the phone itself noted about the fall, to be copied and sent (StumbleCard).
## After an update the shaders that the engine had stored ready-made are thrown away once: they are made again anyway, and
## stale ones are a known way for a graphics driver to fall.
##
## Only on phones and tablets. This file stands on its own feet, like Loading: boot.gd names it before the game is read.

const FILE := "user://start.json"
const STAMP := "res://baked/build.json"
const CACHE := "user://shader_cache"
const DIR := "res://shaders/"
const KNOWN := "res://shaders/known/"

static var on := OS.has_feature("mobile") or "--stumble" in OS.get_cmdline_user_args()
static var fell := 0             # so many starts in a row did not reach the end
static var at := ""              # where the last one was when it ended
static var plain := {}           # shaders that do not go down well with this phone -> 1: the known one, 2: the plain one; as long as this build is used
static var gentle := false
static var _kept: Array = []     # (what stands in for them, and those handed over: held, or they would be read again)
static var _here := {}

static func build() -> int:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(STAMP)) if FileAccess.file_exists(STAMP) else null
	return int((d as Dictionary).get("n", 0)) if d is Dictionary else 0

static func _read() -> Dictionary:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE)) if FileAccess.file_exists(FILE) else null
	return d if d is Dictionary else {}

## The very first thing.
static func begin() -> void:
	if not on:
		return
	var was := _read()
	var n := build()
	fell = 0
	at = ""
	plain = {}
	if int(was.get("n", -1)) != n:
		_sweep(CACHE)
		if was.is_empty() and _old_fell():   # (a build from before this file existed: its log tells)
			fell = 1
			at = "an older build"
			for id in shaders():   # it does not say where: all the known ones at once, so that this start gets through
				if FileAccess.file_exists(KNOWN + id + ".gdshader"):
					plain[id] = 1
	else:
		at = str(was.get("at", ""))
		fell = int(was.get("fell", 0)) + 1 if at != "" else 0
		if was.get("plain") is Dictionary:
			plain = was["plain"]
		if at.begins_with("shader "):
			var id := at.trim_prefix("shader ")
			var next := mini(int(plain.get(id, 0)) + 1, 2)
			if next == 1 and not FileAccess.file_exists(KNOWN + id + ".gdshader"):
				next = 2
			for k in (shaders() if id.begins_with("diorama") else PackedStringArray([id])):   # (these are one shader in six cuts)
				if k == id or k.begins_with("diorama"):
					plain[k] = next if FileAccess.file_exists(KNOWN + k + ".gdshader") else 2   # (one that build 229 did not have yet)
	gentle = fell > 0
	_here = {"n": n, "fell": fell, "at": "begin", "plain": plain}
	_write()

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
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(_here))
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
	var level := int(plain.get(id, 0))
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
	if id == "ground" or id.begins_with("diorama"):
		return "shader_type spatial;\nrender_mode cull_disabled;\nvoid fragment() { ALBEDO = pow(COLOR.rgb, vec3(2.2)); ROUGHNESS = 0.9; }\n"
	if id in ["flag_cloth", "wayang", "fx_wing", "backdrop"]:
		return "shader_type spatial;\nrender_mode cull_disabled;\nvoid fragment() { ALBEDO = COLOR.rgb; ROUGHNESS = 0.9; }\n"
	return "shader_type spatial;\nrender_mode unshaded, shadows_disabled;\nvoid fragment() { ALBEDO = vec3(0.0); ALPHA = 0.0; }\n"

## Empties the engine's own store of ready-made shaders (nothing else lies there).
static func _sweep(dir: String) -> void:
	for d in DirAccess.get_directories_at(dir):
		_sweep(dir + "/" + d)
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir + "/" + f)

# ---------- what to send ----------

## Everything that may say why, as text. `ask`: ask Android as well (not when that itself was the last thing done).
static func report(ask := true) -> String:
	var l := PackedStringArray()
	l.append("Kampung Malaysia %d · fell %d · at: %s" % [build(), fell, at])
	l.append("%s %s · %s · %s" % [OS.get_name(), OS.get_version(), OS.get_model_name(), OS.get_processor_name()])
	l.append("%s · %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version()])
	if not plain.is_empty():
		l.append("plain: %s" % [plain])
	if ask and OS.get_name() == "Android":
		l.append_array(_ends())
		l.append_array(_logcat())
	l.append_array(_log())
	return "\n".join(l)

## Why Android says the last runs ended (Android 11 and later).
static func _ends() -> PackedStringArray:
	var out := PackedStringArray()
	if not Engine.has_singleton("AndroidRuntime"):
		return out
	var activity: Variant = Engine.get_singleton("AndroidRuntime").getActivity()
	var manager: Variant = activity.getSystemService("activity") if activity != null else null
	var list: Variant = manager.getHistoricalProcessExitReasons(activity.getPackageName(), 0, 3) if manager != null else null
	if list == null:
		return out
	for k in mini(int(list.size()), 3):
		var e: Variant = list.get(k)
		if e != null:
			if k == 0:
				var tomb: Variant = e.getTraceInputStream()   # (Android 12 and later: the whole note about the crash)
				var raw: Variant = tomb.readAllBytes() if tomb != null else null
				if raw is PackedByteArray:
					out.append_array(tomb_lines(raw))
			out.append("end %d: reason %s, status %s, memory %s kB, %s" % [k, e.getReason(), e.getStatus(), e.getPss(), e.getDescription()])
	return out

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

## An app may read its own lines of the system's log: the note about a crash is among them.
static func _logcat() -> PackedStringArray:
	var got: Array = []
	OS.execute("/system/bin/logcat", ["-d", "-b", "crash", "-t", "150", "-v", "brief"], got, true)
	return crash_lines(str(got[0]) if not got.is_empty() else "")

static func crash_lines(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	for line in text.split("\n"):
		var s := line.strip_edges()
		for w: String in ["signal", "Abort", "Cause", "backtrace", "#0", "#1", "#2", "name:", "Exception", "at ", "beginning of crash"]:
			if w in s:
				out.append(s.substr(s.find("): ") + 3 if "): " in s else 0).left(200))
				break
	return out.slice(maxi(0, out.size() - 60))   # the last one is the one that matters

## The end of what the engine wrote in the run before this.
static func _log() -> PackedStringArray:
	var out := PackedStringArray()
	for line in _last_log().split("\n", false):
		if line.strip_edges() != "" and not line.strip_edges().begins_with("at:"):
			out.append(line.left(200))
	return out.slice(maxi(0, out.size() - 14))
