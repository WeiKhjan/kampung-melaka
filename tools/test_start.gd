extends SceneTree
## A start that falls over is followed by one that does not (scripts/stumble.gd). The game itself is started, brought down on
## purpose at several places, and started again; and for each piece of the first drawing (scripts/first_light.gd) a phone that
## can only draw it plainly, or not at all, is played through without the game.
##   godot --headless --path game --script ../tools/test_start.gd

## The most memory (MB, as the engine counts it) that reading the scripts may take. A phone closes the game a little above what
## build 274 took (see boot.gd). Over it? Then a circle between scripts has been closed again that later.gd keeps open (its four
## rules), or it is time for one more part. Do not simply raise it: no computer here shows the fault.
const READ_MOST := 450   # build 229, which ran on the phone that closed build 274, took 1015; 288 took 758, 371 about 520, this one 436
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
	for id: String in Later.BEFORE + Later.PARTS:
		_check(Later.DONE.has(id), "%s: how far the reading is then is known" % id)
	var twice := PackedStringArray()
	for id: String in Later.PARTS:   # (without Later.BEFORE, as on a computer)
		if id == "the_rest":
			var listed := FileAccess.get_file_as_string("res://scripts/the_rest.gd").get_slice("return [", 1)
			for c: Dictionary in ProjectSettings.get_global_class_list():
				if RegEx.create_from_string("\\b%s\\b" % c["class"]).search(listed) != null and ResourceLoader.has_cached(c["path"]):
					twice.append(c["class"])
		Later.of(id)
	_check(twice.is_empty(), "the last part names nothing that has been read before it: %s" % ", ".join(twice))
	load("res://main.tscn")
	var ours := Array(DirAccess.get_files_at("res://scripts")).filter(func(f: String) -> bool: return f.ends_with(".gd") and (f.begins_with("review") or f in ["demo.gd", "sheet.gd", "stand.gd"]))
	var too_many := ours.filter(func(f: String) -> bool: return ResourceLoader.has_cached("res://scripts/" + f))
	_check(ours.size() > 40 and too_many.is_empty(), "of the %d scripts of the checks the game reads none: %s" % [ours.size(), ", ".join(too_many)])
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

## Android, played (tools/phone.gd): what it says about the last end, and why nothing comes when nothing comes.
static func _phone(words := "none") -> Object:
	return load(ProjectSettings.globalize_path("res://").path_join("../tools/phone.gd")).say(words)

func _android() -> void:
	var p := _phone()
	p.add(5, 11).what = "crash"
	var l := Stumble._ends(p)
	_check(l.size() == 2 and l[0].begins_with("end 0: reason 5, status 11, memory 812000 kB, crash") and l[1] == "libGLESv2_adreno.so", "what Android says: %s" % l)
	p.all = []
	l = Stumble._ends(p)
	_check(l.size() == 1 and "its list is empty" in l[0], "or why not: %s" % l)
	p.lacks = "getHistoricalProcessExitReasons"
	l = Stumble._ends(p)
	_check(l.size() == 1 and "there is no getHistoricalProcessExitReasons" in l[0], "or why not: %s" % l)
	l = Stumble._ends(null)
	_check(l.size() == 1 and "nothing to ask for getActivity" in l[0], "or why not: %s" % l)
	# none of what is asked for has the name of one of the engine's own: in a published build that one would be called (_ends)
	var names := RegEx.create_from_string("_java\\([\\w\\[\\]]+, \"(\\w+)\"|\"(get[A-Z]\\w+)\"")
	var asked := {}
	for hit in names.search_all(FileAccess.get_file_as_string("res://scripts/stumble.gd")):
		asked[hit.get_string(1) + hit.get_string(2)] = true
	_check(asked.size() >= 12 and asked.has("getTimestamp") and asked.keys().all(func(k: String) -> bool: return not ClassDB.class_has_method("RefCounted", k)), "Java is asked by names that only Java has: %s" % [asked.keys()])
	# the whole of what it noted, and no more than three
	for k in 4:
		p.lacks = ""
		p.add(10, 0, 400)
	l = Stumble._ends(p)
	_check(l.size() == 4 and l[0] == "end 0: reason 10, status 0, memory 812000 kB, [REMOVE TASK] remove task, importance 400" and l[3].begins_with("end 2: "), "swiped away: %s" % l)
	# memory, as the phone's own table has it; here it is a Linux machine's
	var m := Stumble.meminfo("MemTotal:       11740000 kB\nMemFree:          512000 kB\nMemAvailable:    4096000 kB\nBuffers: 5 kB\n")
	_check(m == {"physical": 11740000 * 1024, "free": 512000 * 1024, "available": 4096000 * 1024} and Stumble.meminfo("").is_empty(), "the table of the memory is read: %s" % m)
	var here := Stumble.meminfo(Stumble._table(true))
	_check(OS.get_name() != "Linux" or int(here.get("physical", 0)) >> 20 == int(OS.get_memory_info()["physical"]) >> 20, "and the real one of this machine says what the engine says: %s" % here)
	# the marks that a phone puts between the parts of its log
	var marks := "--------- beginning of (HKS)3DEE72B4D7B3793C1C94FC0AE1859D88\n--------- beginning of main\n"
	_check(Stumble.log_text(marks) == "" and Stumble.crash_lines(Stumble.log_text(marks + "--------- beginning of crash\nF/libc    ( 1): Fatal signal 6\n")).size() == 2, "the phone's own marks in the log are left out, and a crash behind them is not")
	l = Stumble.driver_lines("E/Adreno-GSL( 123): <gsl_memory_alloc_pure:2297>: GSL MEM ERROR\nI/Adreno  ( 1): hello\nW/Other( 2): nothing\nF/libc    ( 1): Fatal signal 6\n")
	_check(l.size() == 2 and "GSL MEM ERROR" in l[0], "what the graphics driver said: %s" % l)

## A start that did not get to its end, and what Android knows of it: no fall is counted for what was none.
func _swiped() -> void:
	Stumble.on = true
	var n := Stumble.build()
	var ended := func(at: String, more := {}) -> void:   # a run of this build that wrote down `at` and was over a moment later
		var d := {"n": n, "fell": 0, "at": at, "plain": {}, "off": {}, "pid": 4242, "t": int(Time.get_unix_time_from_system() * 1000.0)}
		d.merge(more, true)
		_put(Stumble.FILE, JSON.stringify(d))
	var clean := func() -> bool: return not Stumble.gentle and not Stumble.card and Stumble.fell == 0 and Stumble.at == "" and Stumble.ladder() == "" and Stumble.cold == ""
	var fallen := func() -> bool: return Stumble.gentle and Stumble.card and Stumble.fell == 1 and Stumble.cold != ""
	# reason, status -> is it a fall? in front / lying in store / in front, and the game had noticed that the player went
	var table := {[0, 0]: [1, 1, 0], [1, 0]: [1, 1, 0], [2, 6]: [1, 1, 1], [2, 9]: [1, 0, 0], [3, 0]: [1, 0, 0], [4, 0]: [1, 1, 1], [5, 11]: [1, 1, 1], [6, 0]: [1, 1, 1], [7, 0]: [1, 1, 1],
		[8, 0]: [0, 0, 0], [9, 0]: [1, 0, 0], [10, 0]: [0, 0, 0], [11, 0]: [0, 0, 0], [12, 0]: [0, 0, 0], [13, 0]: [0, 0, 0], [14, 0]: [0, 0, 0], [15, 0]: [0, 0, 0], [16, 0]: [0, 0, 0],
		[17, 0]: [1, 1, 0]}
	for k: Array in table:
		for how in 3:
			for at: String in ["read", "draw trees"]:
				ended.call(at, {"away": true} if how == 2 else {})
				Stumble.phone = _phone("%d,%d,%d" % [k[0], k[1], 400 if how == 1 else 100])
				Stumble.begin()
				var fall: bool = table[k][how] == 1
				_check((fallen if fall else clean).call() and (at == "read" or (Stumble._tries.is_empty() != fall)), "reason %d, status %d, %s, at '%s': %s (%s)" % [k[0], k[1], ["in front", "in store", "the player gone"][how], at, "a fall" if fall else "none", Stumble.said])
	# no answer, or not about that run: as it always was
	var as_ever := func(what: String) -> void:
		Stumble.begin()
		_check(fallen.call() and Stumble.at == "read", "%s: as without asking (%s)" % [what, Stumble.said])
	ended.call("read")
	Stumble.phone = null
	as_ever.call("a phone with nothing to ask")
	ended.call("read")
	Stumble.phone = _phone()
	as_ever.call("no note")
	for what: String in ["getActivity", "getSystemService", "getHistoricalProcessExitReasons"]:
		ended.call("read")
		Stumble.phone = _phone("10,0,400")
		Stumble.phone.lacks = what
		as_ever.call("an Android that does not know %s" % what)
	for what: String in ["getReason", "getTimestamp", "getImportance", "getPid"]:
		ended.call("read")
		Stumble.phone = _phone("10,0,400")
		Stumble.phone.all[0].lacks = what
		as_ever.call("a note without %s" % what)
	ended.call("read")
	Stumble.phone = _phone()
	Stumble.phone.add(10, 0, 400, -1, -60000)
	as_ever.call("a note from a minute before that run began")
	ended.call("read")
	Stumble.phone = _phone()
	Stumble.phone.add(10, 0, 400, 77)
	as_ever.call("a note about another run")
	ended.call("read")
	Stumble.phone = _phone("5,11,100")
	Stumble.phone.add(10, 0, 400, 77)
	as_ever.call("a crash, and a later one of another number that was swiped away")
	# what the game noticed by itself counts without any answer
	ended.call("read", {"away": true})
	Stumble.phone = null
	Stumble.begin()
	_check(clean.call(), "gone to another app, on a phone that does not answer: no fall")
	# a good start asks nothing
	ended.call("")
	Stumble.phone = _phone("10,0,400")
	Stumble.begin()
	_check(clean.call() and Stumble.phone.asked == 0 and Stumble.said == "", "after a whole start nothing is asked")
	# a game that hangs: swiped away at the same step again and again
	ended.call("read")
	for k in 5:
		if k > 0:
			Stumble.step("read")
		Stumble.phone = _phone("10,0,400")
		Stumble.begin()
		_check((clean.call() if k < 2 else Stumble.gentle and Stumble.card and Stumble.fell == k - 1 and Stumble.at == "read") and ("closed by hand %d times" % (k + 1)) in Stumble.report(), "swiped away %d times while reading: %s" % [k + 1, "a fall" if k > 1 else "none"])
	_check(not Stumble.all and Stumble.off.is_empty() and Stumble.plain.is_empty(), "...and no more than gently for that")
	for k in 3:   # (also when the game noticed that the player went: the picture may have been black)
		ended.call("land", {"away": true, "hand": {"at": "land", "k": k}})
		Stumble.phone = _phone("10,0,400")
		Stumble.begin()
		_check((fallen if k == 2 else clean).call(), "gone to the list of apps and swiped away there, %d times at 'land': %s" % [k + 1, "a fall" if k == 2 else "none"])
	ended.call("draw trees")
	var steps := 1
	while not Stumble.plain.has("crown") and steps < 9:
		Stumble.phone = _phone("10,0,400")
		Stumble.begin()
		Stumble.step("draw trees")
		steps += 1
	_check(steps == 5, "one that hangs over the trees has the known shaders at start %d" % steps)
	# ...but not at different ones, nor with a good start between
	ended.call("read")
	for at: String in ["land", "village", "read", "land", "village"]:
		Stumble.phone = _phone("10,0,400")
		Stumble.begin()
		_check(clean.call() and Stumble.swipes == 1, "swiped away here and there, then at '%s'" % at)
		Stumble.step(at)
	for k in 3:
		Stumble.phone = _phone("10,0,400")
		Stumble.begin()
		Stumble.whole()
		Stumble.step("read")
	Stumble.phone = _phone("10,0,400")
	Stumble.begin()
	_check(clean.call() and Stumble.swipes == 1, "swiped away now and then, with good starts between")
	# an end that is none, in a row of falls: it stays gentle, without the card
	ended.call("village", {"fell": 2, "cold": "gently"})
	Stumble.phone = _phone("10,0,400")
	Stumble.begin()
	_check(Stumble.gentle and not Stumble.card and Stumble.fell == 2, "fallen twice, then swiped away: still gently, and nothing is said again")
	# in the one long first start (Warm)
	for k in 3:
		ended.call("warm water", {"hand": {"at": "warm", "k": k}})
		Stumble.phone = _phone("10,0,400")
		Stumble.begin()
		_check(not Stumble.gentle and not Stumble.card and (Stumble.cold == "") == (k < 2), "swiped away %d times while it is drawn beforehand: %s" % [k + 1, "not again" if Stumble.cold != "" else "it is done from the beginning"])
	for e: Array in [["5,11,100", false], ["3,0,100", false], ["3,0,400", true], ["16,0,100", true]]:
		ended.call("warm water")
		Stumble.phone = _phone(e[0])
		Stumble.begin()
		_check(not Stumble.gentle and not Stumble.card and (Stumble.cold == "") == e[1], "ended there with %s: %s" % [e[0], "from the beginning" if e[1] else "not again with this build"])
	ended.call("warm water", {"away": true, "hand": {"at": "warm", "k": 2}})
	Stumble.phone = _phone("10,0,400")
	Stumble.begin()
	_check(clean.call() and Stumble.phone.asked == 0, "the player went to another app there and closed it: from the beginning, as ever")
	# an update in between. A build before this one wrote no number and no time: the file tells when it was last written
	for e: Array in [[{"n": -5, "at": "read", "fell": 0}, 0, false], [{"n": -5, "at": "read", "fell": 0}, -60000, true], [{"n": -5, "at": "read", "fell": 1}, 0, true]]:
		_put(Stumble.FILE, JSON.stringify(e[0]))
		Stumble.phone = _phone()
		Stumble.phone.add(10, 0, 400, 77, e[1])
		Stumble.begin()
		_check(not Stumble.card and Stumble.gentle == e[2] and (Stumble.cold == "") != e[2], "an update after %s, swiped away %s: %s" % [e[0], "then" if e[1] == 0 else "long before", "gently" if e[2] else "a start like any other"])
	# who hears it: at every step, until the kampung stands
	Stumble.phone = null
	_put(Stumble.FILE, JSON.stringify({"n": n, "at": "", "fell": 0}))
	Stumble.begin()
	Stumble.listen(root)
	await process_frame
	for at: String in ["read", "village", "draw trees"]:
		Stumble.step(at)
		root.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
		_check(Stumble._read().get("away") == true and Stumble._read()["at"] == at, "gone to another app at '%s': written down" % at)
		root.propagate_notification(Node.NOTIFICATION_APPLICATION_RESUMED)
		_check(not Stumble._read().has("away"), "...and back")
	Stumble.whole()
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_check(not Stumble._read().has("away") and Stumble._read()["at"] == "", "once the kampung stands it is of no account")
	# asking brings the game itself down: not asked again, and it opens. (That it is swiped away while it reads: _warming)
	_put(Stumble.FILE, JSON.stringify({"n": n, "at": "", "fell": 0}))
	_start(["--fall=read"])
	_start(["--phone=10,0,400", "--fall=ask"])
	_check(Stumble._read().get("asking") == true and Stumble._read().get("at") == "read", "brought down while asking: %s" % Stumble._read())
	var r := _start(["--phone=10,0,400", "--fall=ask"])
	_check("start whole" in r[1] and "gently" in r[1] and "Android is not asked" in r[1] and Stumble._read().get("deaf") == true, "the next start does not ask, and opens: %s" % Stumble._read())
	Stumble.begin()
	Stumble.step("read")
	Stumble.phone = _phone("10,0,400")
	Stumble.begin()
	_check(fallen.call() and Stumble.phone.asked == 0 and Stumble._read().get("deaf") == true, "nor do later ones of this build")
	_check(_saver(), "(a fall turns Saver on)")
	DirAccess.remove_absolute(Stumble.FILE)
	DirAccess.remove_absolute("user://settings.json")

## Has the game that was started turned Saver on?
func _saver() -> bool:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("user://settings.json")) if FileAccess.file_exists("user://settings.json") else null
	return d is Dictionary and bool((d as Dictionary).get("low", false))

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
	Stumble.phone = null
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
	# swiped away while the scripts were read, as Android says: it has all its first start still to come
	_put(Stumble.FILE, well)
	DirAccess.remove_absolute(Warm.NOTE)
	_start(["--warm", "--fall=read"])
	_check(Stumble._read().get("at") == "read" and int(Stumble._read().get("pid", 0)) > 0, "brought down while it read: %s" % Stumble._read())
	r = _start(["--warm", "--phone=10,0,400"])
	_check("start whole" in r[1] and said in r[1] and not "gently" in r[1] and Warm._note_of()["done"] == ["full"], "swiped away, says Android: the next start draws everything beforehand")
	_check("closed by hand, 1 in a row" in r[1] and Stumble._read().get("cold") == "" and int(Stumble._read().get("fell", 9)) == 0 and not Stumble._read().has("hand") and not _saver(), "...and is a start like any other: %s" % Stumble._read())
	DirAccess.remove_absolute(Warm.NOTE)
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
	await _swiped()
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
	# on a phone the picture stands still while a part is read: none of them is most of it (before there were more of them for a phone: 72 %)
	var took := RegEx.create_from_string("right here in (\\d+) ms \\(([^)]*)\\)").search(r[1])
	var longest := 0
	for part in (took.get_string(2).split(", ") if took != null else PackedStringArray()):
		var ms := int(part.get_slice(" ", part.get_slice_count(" ") - 1))
		longest = maxi(longest, ms)
		_check(ms > 50, "%s ms: nothing before it has brought that part" % part)   # otherwise two parts are one: a circle has been closed (later.gd)
	_check(longest > 0 and longest * 2 < int(took.get_string(1)), "the longest part is less than half of the reading: %d ms of %s" % [longest, took.get_string() if took != null else "?"])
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
