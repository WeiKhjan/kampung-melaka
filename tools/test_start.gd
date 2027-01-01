extends SceneTree
## A start that falls over is followed by one that does not (scripts/stumble.gd). The game itself is started, brought down on
## purpose at several places, and started again; and for each piece of the first drawing (scripts/first_light.gd) a phone that
## can only draw it plainly, or not at all, is played through without the game.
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

## A phone that falls over `what` until the ladder has come to where `good` says yes: how many starts it takes.
func _climb(what: String, good: Callable) -> int:
	_put(Stumble.FILE, JSON.stringify({"n": Stumble.build(), "at": "", "fell": 0}))
	for k in 8:
		Stumble.begin()
		if Stumble.gentle != (k > 0) or Stumble.card != (k > 0) or Stumble.fell != k:
			_check(false, "%s, start %d: fell %d, gentle %s, card %s" % [what, k + 1, Stumble.fell, Stumble.gentle, Stumble.card])
		if good.call():
			Stumble.step("light")
			Stumble.whole()
			return k + 1
		Stumble.step(what)
	return 99

## The ladder, without the game: whatever the piece is, the kampung opens by the fourth start, and what got it in is kept.
func _ladder() -> void:
	Stumble.on = true
	var plain_of := func(piece: String) -> bool:   # is everything that paints it plain?
		return Stumble.all or (Stumble.PAINT[piece] as Array).all(func(id: String) -> bool: return int(Stumble.plain.get(id, 0)) == 2)
	for piece: String in Stumble.PAINT:
		for id: String in Stumble.PAINT[piece]:
			_check(id in Stumble.shaders(), "%s is painted with %s, which there is" % [piece, id])
		_check(piece in FirstLight.PIECES, "%s is drawn as a piece of its own" % piece)
		var known := func() -> bool: return Stumble.all or (Stumble.PAINT[piece] as Array).all(func(id: String) -> bool: return int(Stumble.plain.get(id, 0)) >= 1)
		var n := _climb("draw " + piece, known)
		_check(n == 3 and not Stumble.all and not Stumble.off.has("shadows"), "%s: a phone that wants the known shaders is in at start %d: %s" % [piece, n, Stumble.ladder()])
		n = _climb("draw " + piece, plain_of.bind(piece))
		var kept := Stumble.ladder()
		_check(n <= 4, "%s: one that can only draw it plainly is in at start %d: %s" % [piece, n, kept])
		Stumble.begin()
		_check(plain_of.call(piece) and not Stumble.gentle and not Stumble.card, "...and the next start does the same, with nothing to say: %s" % Stumble.ladder())
		n = _climb("draw " + piece, func() -> bool: return Stumble.off.has("no " + piece))
		_check(n <= 5, "%s: one that cannot draw it at all is in at start %d, without it" % [piece, n])
	for what: String in Stumble.EXTRA:
		var n := _climb("draw " + what, func() -> bool: return Stumble.off.has(what))
		_check(n == 2 and not Stumble.all and Stumble.plain.is_empty(), "%s: left out from start %d on: %s" % [what, n, Stumble.ladder()])
	for what: String in ["draw panels", "draw together", "draw air", "light"]:
		var n := _climb(what, func() -> bool: return Stumble.all)
		_check(n == 3 and Stumble.off.has("shadows") and Stumble.off.has("size"), "%s, which names nothing: everything plain at start %d: %s" % [what, n, Stumble.ladder()])
	# here and there: the third fall in a row is the last
	_put(Stumble.FILE, JSON.stringify({"n": Stumble.build(), "at": "", "fell": 0}))
	for what: String in ["draw trees", "shader water", "draw people"]:
		Stumble.begin()
		Stumble.step(what)
	Stumble.begin()
	_check(Stumble.all and Stumble.fell == 3, "three falls at three places: everything plain")
	# whoever closes the game while it is still being read is not to end up with a plain picture
	_put(Stumble.FILE, JSON.stringify({"n": Stumble.build(), "at": "", "fell": 0}))
	for k in 5:
		Stumble.begin()
		Stumble.step("read")
	Stumble.begin()
	_check(Stumble.gentle and Stumble.fell == 5 and not Stumble.all and Stumble.plain.is_empty() and Stumble.off.is_empty(), "ended five times while reading: gently, and no more than that")
	# an update from a build that fell; those from Google Play up to 1.0.1 had the number 0, others have one
	for was: Dictionary in [{"n": -5, "fell": 3, "at": "light", "plain": {}}, {"n": -5, "fell": 0, "at": "", "plain": {"water": 1}}, {"n": -5, "fell": 0, "at": "", "off": {"shadows": 1}}]:
		_put(Stumble.FILE, JSON.stringify(was))
		Stumble.begin()
		_check(Stumble.gentle and not Stumble.card and Stumble.fell == 0 and Stumble.plain.is_empty() and Stumble.off.is_empty(), "an update after %s: gently, without a word" % [was])
		Stumble.step("draw trees")
		Stumble.begin()
		_check(Stumble.card and int(Stumble.plain.get("diorama", 0)) == 1, "...and if it falls all the same, it is a step further at once: %s" % Stumble.ladder())
	_put(Stumble.FILE, JSON.stringify({"n": -5, "fell": 0, "at": "", "plain": {}}))
	Stumble.begin()
	_check(not Stumble.gentle and Stumble.ladder() == "", "an update of a build that stood changes nothing")
	var words := Stumble.report()
	_check("memory: " in words and "MB" in words and "at: " in words and Stumble.kind() in words, "the report: %s" % words.left(500))
	Stumble.off = {}
	Stumble.plain = {}
	Stumble.all = false
	DirAccess.remove_absolute(Stumble.FILE)

## Android, played: what it says about the last end, and why nothing comes when nothing comes.
class End extends RefCounted:
	func getReason() -> int: return 5
	func getStatus() -> int: return 11
	func getPss() -> int: return 812000
	func getDescription() -> Variant: return "crash"
	func getTraceInputStream() -> Variant: return self
	func readAllBytes() -> PackedByteArray: return "libGLESv2_adreno.so".to_ascii_buffer() + PackedByteArray([0])

class Ends extends RefCounted:
	var all: Array = []
	func toArray() -> Array: return all

class Phone extends RefCounted:
	var ends := Ends.new()
	var lacks := ""
	func has_java_method(what: String) -> bool: return what != lacks
	func getActivity() -> Variant: return self
	func getPackageName() -> String: return "my.kampung.malaysia"
	func getSystemService(_what: String) -> Variant: return self
	func getHistoricalProcessExitReasons(_app: String, _pid: int, _most: int) -> Variant: return ends

func _android() -> void:
	var p := Phone.new()
	p.ends.all = [End.new()]
	var l := Stumble._ends(p)
	_check(l.size() == 2 and l[0].begins_with("end 0: reason 5, status 11, memory 812000 kB, crash") and l[1] == "libGLESv2_adreno.so", "what Android says: %s" % l)
	p.ends.all = []
	l = Stumble._ends(p)
	_check(l.size() == 1 and "its list is empty" in l[0], "or why not: %s" % l)
	p.lacks = "getHistoricalProcessExitReasons"
	l = Stumble._ends(p)
	_check(l.size() == 1 and "there is no getHistoricalProcessExitReasons" in l[0], "or why not: %s" % l)
	l = Stumble._ends(null)
	_check(l.size() == 1 and "nothing to ask for getActivity" in l[0], "or why not: %s" % l)
	l = Stumble.driver_lines("E/Adreno-GSL( 123): <gsl_memory_alloc_pure:2297>: GSL MEM ERROR\nI/Adreno  ( 1): hello\nW/Other( 2): nothing\nF/libc    ( 1): Fatal signal 6\n")
	_check(l.size() == 2 and "GSL MEM ERROR" in l[0], "what the graphics driver said: %s" % l)

## Everything is drawn once in the first start of a build (scripts/warm.gd, --warm: without a screen as well), and never by a phone that
## has fallen. Falling there is no fall of the game.
func _warming() -> void:
	Stumble.on = true
	for what: String in ["warm", "warm diorama", "away"]:
		_put(Stumble.FILE, JSON.stringify({"n": Stumble.build(), "at": what, "fell": 0, "plain": {}, "off": {}}))
		Stumble.begin()
		_check(not Stumble.gentle and not Stumble.card and Stumble.fell == 0 and Stumble.ladder() == "" and (Stumble.cold == "") == (what == "away"), "ended at '%s': a start like any other, %s" % [what, "nothing drawn beforehand" if Stumble.cold != "" else "and it is drawn beforehand"])
		Stumble.step("light")
		Stumble.whole()
		Stumble.begin()
		_check((Stumble.cold == "") == (what == "away"), "...and the one after it: '%s'" % Stumble.cold)
	_put(Stumble.FILE, JSON.stringify({"n": Stumble.build(), "at": "light", "fell": 0}))
	Stumble.begin()
	_check(Stumble.gentle and Stumble.cold != "", "a phone that fell over the first light draws nothing beforehand")
	Stumble.step("light")
	Stumble.whole()
	Stumble.begin()
	_check(not Stumble.gentle and Stumble.cold != "", "...nor later with this build")
	_put(Stumble.FILE, JSON.stringify({"n": -5, "fell": 0, "at": "", "cold": "warm"}))
	Stumble.begin()
	_check(Stumble.cold == "" and not Stumble.gentle, "an update tries again")
	_put(Stumble.FILE, JSON.stringify({"n": -5, "fell": 0, "at": "warm water"}))
	Stumble.begin()
	_check(Stumble.cold == "" and not Stumble.gentle, "...also if the build before it ended there")
	_put(Stumble.FILE, JSON.stringify({"n": -5, "fell": 1, "at": "light"}))
	Stumble.begin()
	_check(Stumble.cold != "" and Stumble.gentle, "...but not if the build before it fell")
	Stumble.cold = ""
	# the game itself. (Without that file the log of this test would be taken for that of an older build that fell)
	var well := JSON.stringify({"n": Stumble.build(), "at": "", "fell": 0})
	_put(Stumble.FILE, well)
	DirAccess.remove_absolute(Warm.NOTE)
	DirAccess.remove_absolute("user://settings.json")
	var said := "prepared "   # (Warm.once, in the log)
	var r := _start(["--warm"])
	var n := RegEx.create_from_string("prepared (\\d+) of (\\d+) kinds \\(full\\)").search(r[1])
	_check(n != null and int(n.get_string(1)) >= 60 and n.get_string(1) == n.get_string(2) and "start whole" in r[1], "the first start draws them: %s (%.0f s)" % [n.get_string() if n != null else "none", r[2]])
	_check(Warm._note_of()["done"] == ["full"] and int(Warm._note_of()["tries"]) == 0 and Stumble._read().get("at") == "", "and notes it: %s" % FileAccess.get_file_as_string(Warm.NOTE))
	r = _start(["--warm"])
	_check("start whole" in r[1] and not said in r[1], "the second does not (%.0f s)" % r[2])
	var d := Warm._note_of()
	d["n"] = -5
	Warm._write(d)
	r = _start(["--warm"])
	_check("start whole" in r[1] and said in r[1], "a new build does")
	# down in the middle of it
	DirAccess.remove_absolute(Warm.NOTE)
	_start(["--warm", "--fall=warm_water"])
	_check("warm " in str(Stumble._read().get("at")) and "water" in str(Stumble._read().get("at")), "brought down: %s" % Stumble._read())
	r = _start(["--warm"])
	_check("start whole" in r[1] and not said in r[1] and not "gently" in r[1] and (Stumble._read()["plain"] as Dictionary).is_empty() and (Stumble._read()["off"] as Dictionary).is_empty() and int(Stumble._read().get("fell", 9)) == 0, "the start after it: none of that, and otherwise as ever: %s" % Stumble._read())
	# gone to another app in the middle of it, and closed there
	_put(Stumble.FILE, well)
	_start(["--warm", "--fall=warm_water"])
	d = Stumble._read()
	d["at"] = "away"
	_put(Stumble.FILE, JSON.stringify(d))
	r = _start(["--warm"])
	_check("start whole" in r[1] and said in r[1] and not "gently" in r[1], "closed by the player meanwhile: the next start does it from the beginning")
	# one that fell over something else
	_put(Stumble.FILE, well)
	DirAccess.remove_absolute(Warm.NOTE)
	_start(["--warm", "--fall=light"])
	r = _start(["--warm"])
	_check("start whole" in r[1] and "gently" in r[1] and not said in r[1] and not FileAccess.file_exists(Warm.NOTE), "a gentle start draws nothing beforehand")
	DirAccess.remove_absolute(Stumble.FILE)
	DirAccess.remove_absolute(Warm.NOTE)
	DirAccess.remove_absolute("user://settings.json")

func _go() -> void:
	_warming()
	_ladder()
	_android()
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
	_check(not "prepared " in r[1] and not FileAccess.file_exists(Warm.NOTE), "without a screen nothing is drawn beforehand")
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
	_check("limit 0, gently · known: diorama" in r[1] and (Stumble._read()["plain"] as Dictionary).size() == six and int(Stumble._read()["plain"]["diorama_see"]) == 1 and Stumble._read().get("at") == "" and int(Stumble._read().get("fell", 9)) == 0, "then gently, with the known one for it and its kin (%.0f s): %s" % [r[2], Stumble._read()])
	_start(["--fall=shader_diorama_leaf"])
	r = _start([])
	_check("start whole" in r[1] and int(Stumble._read()["plain"]["diorama"]) == 2, "the known one falls too: the plain one: %s" % Stumble._read())
	# down while the scripts are read
	_start(["--fall=read"])
	r = _start([])
	_check("gently" in r[1] and int(Stumble._read()["plain"].get("diorama", 0)) == 2, "down while reading, then gently; the shader stays out: %s" % Stumble._read())
	# down at a piece of the first drawing, again and again: another start each time, and it opens
	DirAccess.remove_absolute(Stumble.FILE)
	DirAccess.remove_absolute("user://settings.json")   # (Saver was turned on above; with it there are no shadows and no finish)
	r = _start([])
	var pieces := RegEx.create_from_string("drawn in pieces in \\d+ ms: (.*)").search(r[1])
	var drawn := pieces.get_string(1) if pieces != null else ""
	for p: String in ["panels", "bloom", "shadows"] + FirstLight.PIECES + ["together", "finish"]:
		_check((p + " ") in drawn, "%s is a piece of its own" % p)
	for k in 3:
		r = _start(["--fall=draw_small_things"])
		_check(Stumble._read().get("at") == "draw small things" and int(Stumble._read().get("fell", 9)) == k, "brought down at the small things, fall %d (%.0f s)" % [k + 1, r[2]])
	r = _start(["--fall=draw_small_things"])
	_check("start whole" in r[1] and "everything plain" in r[1] and bool(Stumble._read().get("all", false)) and int(Stumble._read().get("fell", 9)) == 0, "the fourth start opens: %s" % Stumble._read())
	_start(["--fall=draw_shadows"])
	r = _start(["--fall=draw_shadows"])
	_check("start whole" in r[1] and not "SCRIPT ERROR" in r[1], "and what is left out is not drawn at all")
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
