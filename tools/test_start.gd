extends SceneTree
## A start that falls over is followed by one that does not (scripts/stumble.gd). The game itself is started, brought down on
## purpose at three places, and started again.
##   godot --headless --path game --script ../tools/test_start.gd

## The most memory (MB, as the engine counts it) that reading the scripts may take. A phone closes the game a little above what
## build 274 took (see boot.gd). Over it? Then a circle between scripts has been closed again that later.gd keeps open (its four
## rules), or it is time for one more part. Do not simply raise it: no computer here shows the fault.
const READ_MOST := 530   # build 229, which ran on the phone that closed build 274, took 1015; 288 took 758, this one 465
## ...and what may be left of it once they are read. More? Then the engine holds on to parsed text: rule 2 or 3 of later.gd.
const READ_LEFT := 190   # 288 kept 396, this one 150

var failures := 0

func _check(ok: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	failures += int(not ok)

## (closed at once: a file object without a name lives on until its place is needed, and would write over what the game wrote)
func _put(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()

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

## Whatever a script asks Later for is read behind the loading screen: the_rest.gd names it, or something else has brought it.
func _all_in_parts() -> void:
	var names := RegEx.create_from_string("Later\\.of\\(\"(\\w+)\"\\)")
	var asked := {}
	for f in DirAccess.get_files_at("res://scripts"):
		if f.ends_with(".gd") and not f.begins_with("review") and not f in ["later.gd", "boot.gd"]:
			for line in FileAccess.get_file_as_string("res://scripts/" + f).split("\n"):
				if not line.strip_edges().begins_with("#"):
					for hit in names.search_all(line):
						asked[hit.get_string(1)] = f
	for id: String in Later.PARTS:
		Later.of(id)
	load("res://main.tscn")
	var out: Array = asked.keys().filter(func(id: String) -> bool: return not ResourceLoader.has_cached("res://scripts/%s.gd" % id))
	_check(asked.size() > 40 and out.is_empty(), "all %d scripts asked for through Later are read at the start; not so: %s" % [asked.size(), out.map(func(id: String) -> String: return "%s (%s)" % [id, asked[id]])])

func _go() -> void:
	# the words of a crash as Android writes them
	var log_ := "--------- beginning of crash\nF/libc    ( 1234): Fatal signal 11 (SIGSEGV), code 1 (SEGV_MAPERR), fault addr 0x10 in tid 77 (GLThread 60)\nF/DEBUG   ( 99): backtrace:\nF/DEBUG   ( 99):       #00 pc 000000000 /vendor/lib64/egl/libGLESv2_adreno.so (abc+12)\nI/other   ( 1): nothing to see\n"
	var got := Stumble.crash_lines(log_)
	_check(got.size() == 4 and got[1].begins_with("Fatal signal 11") and "adreno" in got[3], "the lines about a crash are found: %d" % got.size())
	var tomb := PackedByteArray([10, 7, 1]) + "SIGABRT".to_ascii_buffer() + PackedByteArray([0, 114, 5]) + "Scudo ERROR: corrupted chunk header".to_ascii_buffer() + PackedByteArray([3, 0, 9]) + "ab".to_ascii_buffer() + PackedByteArray([0])
	_check(Array(Stumble.tomb_lines(tomb)) == ["SIGABRT", "Scudo ERROR: corrupted chunk header"], "the words in Android's note are found: %s" % Stumble.tomb_lines(tomb))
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
	_put(Stumble.CACHE + "/Old/a.cache", "x")
	_put(Stumble.FILE, JSON.stringify({"n": -5, "at": "", "fell": 0}))
	var r := _start([])
	_check("fps limit 0" in r[1], "the brake of the loading screen is off again")
	_check("parts right here" in r[1], "a phone reads the scripts without a second thread")
	_check(not "in the middle of the game" in r[1], "nothing is left to be read once the kampung is there")
	_all_in_parts()
	var found := RegEx.create_from_string("(\\d+) MB at the most").search(r[1])
	var mb := int(found.get_string(1)) if found != null else 0
	_check(mb > 100 and mb <= READ_MOST, "reading them takes %d MB, no more than the %d a phone has room for" % [mb, READ_MOST])
	found = RegEx.create_from_string("(\\d+) MB now").search(r[1])
	mb = int(found.get_string(1)) if found != null else 0
	_check(mb > 50 and mb <= READ_LEFT, "%d MB of it stay, no more than %d" % [mb, READ_LEFT])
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
		_put("user://logs/godot2099-01-01T00.00.00.log", "DIAG 01:00:00 boot: first picture after 100 ms\n" + ("" if old else "DIAG 01:00:09 loading boot 9000 ms: read 1\n"))
		Stumble.on = true
		Stumble.begin()
		_check((Stumble.fell == 1) == old, "the log of an older build %s: fell %d at '%s'" % ["breaks off" if old else "is whole", Stumble.fell, Stumble.at])
		_check(Stumble.plain.has("diorama") == old and Stumble.plain.has("water") == old and not Stumble.plain.has("smoke"), "...and the known shaders %s" % ("stand in" if old else "are not needed"))
		_check("first picture" in Stumble.report(), "its last lines are in the report")
	print("Start checks finished with %d failures" % failures)
	quit(1 if failures > 0 else 0)
