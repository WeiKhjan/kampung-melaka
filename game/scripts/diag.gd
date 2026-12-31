class_name Diag
extends RefCounted
## A small record for bug reports from phones, where nobody can read the system log. The engine writes its log to
## user://logs (project setting debug/file_logging); this picks the lines that matter out of the current run and the
## runs before it, so that Settings can show them and the player can copy them: after something went wrong, close the
## game, open it again, Settings, tap the small device line.

const KEEP := ["ERROR", "WARNING", "DIAG", "GL ", "EGL", "SCRIPT", "OpenGL", "Vulkan"]

## One line in the log, written at once (errors are flushed to the file; ordinary prints may wait in a buffer).
static func note(text: String) -> void:
	printerr("DIAG %s %s" % [Time.get_time_string_from_system(), text])

## The lines worth reading, newest run first.
static func report(runs := 3, per_run := 40) -> PackedStringArray:
	var out := PackedStringArray()
	out.append("%s · %s · %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version(), OS.get_model_name()])
	out.append("%s %s · Godot %s · v%s (%d, %s)" % [OS.get_name(), OS.get_version(), Engine.get_version_info()["string"], Updater.version(), Updater.mine(), Stumble.kind()])
	if Stumble.fell > 0 or Stumble.ladder() != "":
		out.append("fell %d%s · %s" % [Stumble.fell, " at " + Stumble.at if Stumble.at != "" else "", Stumble.ladder()])
	var dir := DirAccess.open("user://logs")
	if dir == null:
		out.append("(no log folder)")
		return out
	var names: Array = []
	for f in dir.get_files():
		if f.ends_with(".log"):
			names.append(f)
	names.sort()
	names.reverse()                      # godot<date>.log newest first...
	if names.has("godot.log"):           # ...and the current run before them all
		names.erase("godot.log")
		names.push_front("godot.log")
	for k in mini(runs, names.size()):
		out.append("— %s —" % names[k])
		var lines := FileAccess.get_file_as_string("user://logs/" + names[k]).split("\n")
		var keep := PackedStringArray()
		var last := ""
		for l: String in lines:
			var s := l.strip_edges()
			if s == "" or s.begins_with("at:") or s == last:
				continue
			for w: String in KEEP:
				if w in s:
					keep.append(s.left(180))
					last = s
					break
		if keep.size() > per_run:   # the start (what the device is) and the end (what went wrong)
			keep = keep.slice(0, 6) + PackedStringArray(["…"]) + keep.slice(keep.size() - per_run + 7)
		out.append_array(keep)
	return out
