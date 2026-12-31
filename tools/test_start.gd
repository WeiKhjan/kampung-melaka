extends SceneTree
## A start that falls over is followed by one that does not (scripts/stumble.gd). The game itself is started, brought down on
## purpose at three places, and started again.
##   godot --headless --path game --script ../tools/test_start.gd

var failures := 0

func _check(ok: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	failures += int(not ok)

func _init() -> void:
	_go.call_deferred()

## Starts the game and waits for its end; [exit code, what it wrote, seconds].
func _start(more: Array) -> Array:
	var out: Array = []
	var t := Time.get_ticks_msec()
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--audio-driver", "Dummy", "--", "--loading=1", "--stumble"] + more, out, true)
	var text := "\n".join(PackedStringArray(out))
	for w in ["SCRIPT ERROR", "Parse Error", "SHADER ERROR"]:
		if w in text:
			_check(false, "%s in the game started with %s" % [w, more])
			print(text.right(1500))
	return [code, text, (Time.get_ticks_msec() - t) / 1000.0]

func _go() -> void:
	# the words of a crash as Android writes them
	var log_ := "--------- beginning of crash\nF/libc    ( 1234): Fatal signal 11 (SIGSEGV), code 1 (SEGV_MAPERR), fault addr 0x10 in tid 77 (GLThread 60)\nF/DEBUG   ( 99): backtrace:\nF/DEBUG   ( 99):       #00 pc 000000000 /vendor/lib64/egl/libGLESv2_adreno.so (abc+12)\nI/other   ( 1): nothing to see\n"
	var got := Stumble.crash_lines(log_)
	_check(got.size() == 4 and got[1].begins_with("Fatal signal 11") and "adreno" in got[3], "the lines about a crash are found: %d" % got.size())
	var ids := Stumble.shaders()
	_check(ids.size() > 25 and "diorama" in ids, "%d shaders to hand over" % ids.size())
	for id in ids:
		var s := Shader.new()
		s.code = Stumble.stand_in(id, FileAccess.get_file_as_string(Stumble.DIR + id + ".gdshader"))
		_check(s.get_mode() == (load(Stumble.DIR + id + ".gdshader") as Shader).get_mode(), "%s: what stands in is of its kind" % id)
	for f in DirAccess.get_files_at(Stumble.KNOWN):
		if f.ends_with(".gdshader"):
			var s: Shader = load(Stumble.KNOWN + f)
			_check(ids.has(f.get_basename()) and s.get_mode() == (load(Stumble.DIR + f) as Shader).get_mode() and s.get_shader_uniform_list().size() > 0, "%s: the known one is whole" % f)
	# a store from before an update is emptied, and a good start leaves nothing behind
	DirAccess.make_dir_recursive_absolute(Stumble.CACHE + "/Old")
	FileAccess.open(Stumble.CACHE + "/Old/a.cache", FileAccess.WRITE).store_string("x")
	FileAccess.open(Stumble.FILE, FileAccess.WRITE).store_string(JSON.stringify({"n": -5, "at": "", "fell": 0}))
	var r := _start([])
	_check("start whole" in r[1] and not "gently" in r[1] and Stumble._read().get("at") == "", "a good start (%.0f s): %s" % [r[2], Stumble._read()])
	_check(not FileAccess.file_exists(Stumble.CACHE + "/Old/a.cache"), "the store of an older build is emptied")
	# down in the middle of a shader: the next start does without it
	_start(["--fall=shader_diorama"])
	_check(Stumble._read().get("at") == "shader diorama", "brought down: %s" % Stumble._read())
	r = _start([])
	var six := ids.size() - Array(ids).filter(func(k: String) -> bool: return not k.begins_with("diorama")).size()
	_check("gently, without: {" in r[1] and (Stumble._read()["plain"] as Dictionary).size() == six and int(Stumble._read()["plain"]["diorama_see"]) == 1 and Stumble._read().get("at") == "" and int(Stumble._read().get("fell", 9)) == 0, "then gently, with the known one for it and its kin (%.0f s): %s" % [r[2], Stumble._read()])
	_start(["--fall=shader_diorama_leaf"])
	r = _start([])
	_check("start whole" in r[1] and int(Stumble._read()["plain"]["diorama"]) == 2, "the known one falls too: the plain one: %s" % Stumble._read())
	# down while the scripts are read
	_start(["--fall=read"])
	r = _start([])
	_check("gently" in r[1] and int(Stumble._read()["plain"].get("diorama", 0)) == 2, "down while reading, then gently; the shader stays out: %s" % Stumble._read())
	# an older build, without this file, that fell: only its log is there
	DirAccess.remove_absolute(Stumble.FILE)
	for old in [true, false]:
		DirAccess.remove_absolute(Stumble.FILE)
		for f in DirAccess.get_files_at("user://logs"):
			if f != "godot.log":
				DirAccess.remove_absolute("user://logs/" + f)
		FileAccess.open("user://logs/godot2099-01-01T00.00.00.log", FileAccess.WRITE).store_string("DIAG 01:00:00 boot: first picture after 100 ms\n" + ("" if old else "DIAG 01:00:09 loading boot 9000 ms: read 1\n"))
		Stumble.on = true
		Stumble.begin()
		_check((Stumble.fell == 1) == old, "the log of an older build %s: fell %d at '%s'" % ["breaks off" if old else "is whole", Stumble.fell, Stumble.at])
		_check(Stumble.plain.has("diorama") == old and Stumble.plain.has("water") == old and not Stumble.plain.has("smoke"), "...and the known shaders %s" % ("stand in" if old else "are not needed"))
		_check("first picture" in Stumble.report(), "its last lines are in the report")
	print("Start checks finished with %d failures" % failures)
	quit(1 if failures > 0 else 0)
