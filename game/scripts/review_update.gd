class_name ReviewUpdate
extends RefCounted
## --check=update: the real Updater and its note against a small server in this same program (127.0.0.1), pressed as a
## player would press them. The "program" that is replaced is a copy of the system's shell in a folder of its own.
## Needs Linux for the replacing; everything else runs anywhere.

const PASS := "-c sleep${IFS}20"      # what the stand-in is told to do: run for a while

static var bad := PackedStringArray()
static var srv: Server
static var up: Updater
static var m: Node

## Answers GET with what is in `files`: {path: {"body", "status", "to" (redirect), "say" (the length it claims), "cut" (bytes after which it hangs up), "slow" (bytes a frame)}}.
class Server:
	var tcp := TCPServer.new()
	var port := 0
	var files := {}
	var asked := PackedStringArray()
	var answered := 0
	var _open: Array = []   # [peer, what came in, what goes out, position, spec]

	func start() -> bool:
		for p in range(18080, 18180):
			if tcp.listen(p, "127.0.0.1") == OK:
				port = p
				return true
		return false

	func url() -> String:
		return "http://127.0.0.1:%d/" % port

	func tick() -> void:
		while tcp.is_connection_available():
			_open.append([tcp.take_connection(), "", PackedByteArray(), 0, {}])
		for c: Array in _open.duplicate():
			var p: StreamPeerTCP = c[0]
			p.poll()
			if p.get_status() != StreamPeerTCP.STATUS_CONNECTED:
				_open.erase(c)
				continue
			if (c[2] as PackedByteArray).is_empty():
				var n := p.get_available_bytes()
				if n > 0:
					c[1] += p.get_utf8_string(n)
				if not "\r\n\r\n" in c[1]:
					continue
				var path := (c[1] as String).get_slice(" ", 1).trim_prefix("/")
				asked.append(path)
				answered += 1
				var s: Dictionary = files.get(path, {"status": 404, "body": "no".to_utf8_buffer()})
				var body: PackedByteArray = s.get("body", PackedByteArray())
				var head := "HTTP/1.1 %d X\r\nContent-Length: %d\r\nConnection: close\r\n" % [s.get("status", 200), s.get("say", body.size())]
				if s.has("to"):
					head += "Location: %s\r\n" % s["to"]
				c[2] = (head + "\r\n").to_utf8_buffer() + body
				c[4] = s
				if s.has("cut"):
					c[2] = (c[2] as PackedByteArray).slice(0, head.length() + 2 + int(s["cut"]))
			var out: PackedByteArray = c[2]
			var r := p.put_partial_data(out.slice(c[3], c[3] + int(c[4].get("slow", 262144))))
			c[3] += r[1]
			if c[3] >= out.size():
				_open.erase(c)
				if c[4].has("cut"):
					p.disconnect_from_host()
				else:
					_last.append(p)   # (let go of a little later: the other side may still be reading)

	var _last: Array = []

static func _frame() -> void:
	srv.tick()
	await m.get_tree().process_frame

## Until the updater is in one of these states; false after `secs`.
static func _until(states: Array, secs := 20.0) -> bool:
	var end := Time.get_ticks_msec() + int(secs * 1000.0)
	while not up.state in states:
		if Time.get_ticks_msec() > end:
			return false
		await _frame()
	await _frame()
	await _frame()
	return true

static func _ok(good: bool, what: String) -> void:
	if not good:
		bad.append("%s (state %s %s)" % [what, up.state, up.why])

## Presses a button of the note (or of the settings row) by what it does; false when it is not on show.
static func _press(does: String, at: Node = null) -> bool:
	for b in (at if at != null else m.ui.news._box).find_children("*", "Button", true, false):
		if b.get_meta("does", "") == does and b.is_visible_in_tree() and not b.disabled:
			b.pressed.emit()
			return true
	bad.append("no button '%s' (state %s %s)" % [does, up.state, up.why])
	return false

static func _note_up() -> bool:
	m.ui.news.tick(0.01)
	return m.ui.news._box.is_visible_in_tree()

static func _text(at: Node) -> String:
	var s := ""
	for l in at.find_children("*", "Label", true, false):
		s += l.text + "\n"
	return s

static func _sha(b: PackedByteArray) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(b)
	return h.finish().hex_encode()

static func _list(n: int, file: String, of: PackedByteArray, more := {}) -> Dictionary:
	var f := {"size": of.size(), "sha256": _sha(of)}
	f.merge(more, true)
	return {"body": JSON.stringify({"format": 1, "number": n, "commit": "abc1234", "files": {file: f}}).to_utf8_buffer()}

## As if the game had just been opened.
static func _fresh() -> void:
	up._drop()
	up.state = ""
	up.why = ""
	up.show_note = false
	up.number = 0
	up._info = {}
	up.changed.emit()

static func _forget() -> void:
	DirAccess.remove_absolute(Updater.MEMORY)

static func _left() -> PackedStringArray:
	return DirAccess.get_files_at(Updater.DIR)

## For pictures: the note in one of its states, as it is at the title (no --demo) or in play. "other": signed with
## another key; "bad", "start" ...: what has failed.
static func pose(main: Node, state: String, how: String, where: String) -> void:
	Updater.test = {"update-url": "http://127.0.0.1:9/", "update-mine": "118", "update-way": how, "update-cert": _sha(PackedByteArray([1]))}
	main.updater._drop()
	main.updater.number = 118 if state == "same" else 123
	main.updater.size = {"exe": 60400000, "apk": 77100000}.get(how, 95000000)
	main.updater.got = 31000000
	main.updater.show_note = true
	main.updater._info = {"cert": _sha(PackedByteArray([2 if state == "other" else 1]))}
	var ok := state in ["", "checking", "same", "new", "getting", "testing", "ready", "starting", "asked", "web"]
	main.updater.why = "" if ok else state
	main.updater.state = "new" if state == "other" else (state if ok else "failed")
	Updater.stuck = "Kampung Malaysia (old).exe" if state == "stuck" else ""
	main.updater.set_process(false)
	Prefs.seen_intro = true
	main.ui.rebuild()
	if not main.playing:
		main.ui.show_title()
	main.ui.tutor.on = false
	if where == "settings":
		main.ui.open_settings()

static func check(main: Node) -> void:
	m = main
	bad.clear()
	up = m.updater
	up._tidy = 0
	up._counted = true   # (what it does some seconds after the start is tried by itself below)
	srv = Server.new()
	# ---- a copy without a number, as every local run is ----
	_ok(Updater.mine() == 0 or not OS.has_feature("editor"), "this run has a number: %d" % Updater.mine())
	if OS.has_feature("editor"):
		up.check()
		_ok(Updater.way() == "" and up.state == "" and m.ui.news._box == null, "a copy without a number asks or shows something")
	# ---- the addresses ----
	for u: String in [Updater.BASE + "version.json", "https://release-assets.githubusercontent.com/a?b=c", "https://GitHub.com/x"]:
		_ok(Updater.good_url(u), "refuses " + u)
	for u: String in ["http://github.com/x", "https://github.com.evil.example/x", "https://evil.example/github.com", "https://githubusercontent.com.evil.example/", "https://a@evil.example/.githubusercontent.com",
			"https://evil.example?.githubusercontent.com", "https://github.com@evil.example/", "https://x:1@evil.githubusercontent.com:99/", "file:///etc/passwd", "ftp://github.com/", "", "//github.com/x"]:
		_ok(not Updater.good_url(u), "would follow " + u)
	_ok(Updater.BASE.begins_with("https://github.com/WeiKhjan/kampung-melaka/"), "BASE is " + Updater.BASE)
	for k: String in UpdateNote.T:
		var three: Array = UpdateNote.T[k]
		if three.size() != 3 or three.has("") or three[0].count("%") != three[1].count("%") or three[1].count("%") != three[2].count("%"):
			bad.append("the text %s is not whole in three languages" % k)
	if FileAccess.file_exists("res://export_presets.cfg"):
		var cf := ConfigFile.new()
		cf.load("res://export_presets.cfg")
		for s in cf.get_sections():
			if s.ends_with(".options"):
				continue
			var store: bool = "store" in str(cf.get_value(s, "custom_features", "")).split(",")
			var asks: bool = "android.permission.REQUEST_INSTALL_PACKAGES" in cf.get_value(s + ".options", "permissions/custom_permissions", PackedStringArray())
			var n: String = cf.get_value(s, "name")
			_ok(store == (n in ["Google Play", "iOS", "Windows shops", "Mac shops", "Linux shops"]) and asks == (n == "Android"), "preset %s: store %s, may install %s" % [n, store, asks])
	if not srv.start():
		bad.append("no server")
	var home := ProjectSettings.globalize_path("user://standin")
	DirAccess.make_dir_recursive_absolute(home)
	var exe := home + "/Kampung Malaysia (2).exe"   # (renamed by its owner, which must not matter)
	Updater.test = {"update-url": srv.url(), "update-mine": "100", "update-way": "exe", "update-program": exe, "update-stay": "1", "update-pass": PASS}
	_forget()
	_fresh()
	m.ui.rebuild()
	m.ui.tutor.on = false
	await _asking()
	await _note()
	await _fetching(exe)
	await _windows(exe)
	await _titles(exe)
	await _replacing(exe)
	await _old_one(exe)
	await _android()
	await _mac()
	Updater.test = {}
	_fresh()
	m.ui.rebuild()
	print("UPDATE %d requests answered" % srv.answered)
	for b in bad:
		print("bad: ", b)
	print("UPDATE ", "all well" if bad.is_empty() else "%d things wrong" % bad.size())

# ---------- is there a newer one ----------

static func _asking() -> void:
	var zip := "KampungMalaysia-Windows.zip"
	var file := "x".repeat(5000).to_utf8_buffer()
	var more := {"exe_size": 9000, "exe_sha256": _sha(file)}
	for e: Array in [[99, "same", "older"], [100, "same", "the same"], [101, "new", "newer"]]:
		srv.files = {"version.json": _list(e[0], zip, file, more)}
		_fresh()
		up.check(false)
		_ok(await _until(["same", "new", "failed", ""]) and up.state == e[1], "an %s number" % e[2])
		_ok(up.show_note == (e[1] == "new"), "the note for %s" % e[2])
	print("UPDATE numbers: older, same and newer told apart")
	# whatever is wrong with the answer: silence, unless the player asked
	var good: String = (srv.files["version.json"]["body"] as PackedByteArray).get_string_from_utf8()
	var wrong := {"nothing there": {"status": 404}, "a server in trouble": {"status": 500, "body": good.to_utf8_buffer()},
		"not JSON": {"body": good.left(60).to_utf8_buffer()}, "a list": {"body": "[1,2]".to_utf8_buffer()}, "empty": {"body": PackedByteArray()},
		"a number in words": {"body": good.replace("101", "\"101\"").to_utf8_buffer()}, "a negative number": {"body": good.replace("101", "-101").to_utf8_buffer()},
		"half a number": {"body": good.replace("101", "101.5").to_utf8_buffer()}, "a huge size": {"body": good.replace("5000", "99999999999").to_utf8_buffer()},
		"no file for us": {"body": good.replace(zip, "../../evil.exe").to_utf8_buffer()}, "a sum that is none": {"body": good.replace(_sha(file), "../../x").to_utf8_buffer()},
		"another format": {"body": good.replace("\"format\":1", "\"format\":2").to_utf8_buffer()}, "far too long": {"body": (good + " ".repeat(70000)).to_utf8_buffer()},
		"cut off": {"body": good.to_utf8_buffer(), "cut": 40}, "sent elsewhere": {"status": 302, "to": "http://localhost:%d/version2.json" % srv.port, "body": PackedByteArray()},
		"round in circles": {"status": 302, "to": srv.url() + "version.json", "body": PackedByteArray()}}
	srv.files["version2.json"] = {"body": good.to_utf8_buffer()}
	for k: String in wrong:
		srv.files["version.json"] = wrong[k]
		for asked: bool in [false, true]:
			_fresh()
			up.check(asked)
			_ok(await _until(["same", "new", "failed", ""]) and up.state == ("failed" if asked else ""), "%s, %s" % [k, "asked by hand" if asked else "by itself"])
			_ok(not up.show_note, "a note after: " + k)
	_ok(not "version2.json" in srv.asked, "an address outside ours was followed")
	Updater.test["update-url"] = "http://127.0.0.1:9/"   # nobody listens there: no internet
	_fresh()
	up.check(false)
	_ok(await _until(["same", "new", "failed", ""]) and up.state == "", "no internet, by itself")
	Updater.test["update-url"] = srv.url()
	srv.files = {"version.json": {"status": 302, "to": srv.url() + "there.json", "body": PackedByteArray()}, "there.json": {"body": good.to_utf8_buffer()}}   # as GitHub does it
	_fresh()
	up.check(false)
	_ok(await _until(["new", "failed", ""]) and up.state == "new", "a redirect to a good address")
	print("UPDATE %d wrong answers and no internet: silent by itself, told when asked" % wrong.size())

# ---------- the note ----------

static func _note() -> void:
	var ui: UI = m.ui
	_ok(_note_up(), "the note is not there in a calm moment")
	_ok("101" in _text(ui.news._box) and "MB" in _text(ui.news._box), "the note does not say the version and the size: " + _text(ui.news._box))
	ui.open_build()
	_ok(not _note_up(), "the note over an open panel")
	ui.close_sheet()
	ui.start_place("rumah")
	_ok(not _note_up(), "the note while something is being placed")
	ui.cancel_place()
	ui.tutor.on = true
	_ok(not _note_up(), "the note during the first-minutes hints")
	ui.tutor.on = false
	m.walk.mode = "walk"
	_ok(not _note_up(), "the note in walk mode")
	m.walk.mode = ""
	ui.show_card("a", "b")
	_ok(not _note_up(), "the note over a card")
	ui._card_dim.free()
	ui.letterbox(2.0)
	ui._bars[0].visible = true
	_ok(not _note_up(), "the note over a scene")
	ui._bars_tw.kill()
	ui._bars[0].visible = false
	ui.set_hidden(true)
	_ok(not _note_up(), "the note with the interface hidden")
	ui.set_hidden(false)
	_ok(_note_up(), "the note did not come back")
	# at the title: in the column, below everything else
	var intro := Prefs.seen_intro
	Prefs.seen_intro = true
	ui.show_title()
	ui.news.tick(0.01)
	_ok(ui.news._title.is_visible_in_tree() and not ui.news._box.is_visible_in_tree(), "the note at the title")
	Prefs.seen_intro = false
	ui.news.tick(0.01)
	_ok(not ui.news._title.is_visible_in_tree(), "the note before the first game")
	Prefs.seen_intro = intro
	ui._leave_title()
	# "Later": quiet for this one and whatever comes out in the next days, then it is told again
	_note_up()
	_press("later")
	_ok(up.state == "" and not _note_up() and up.quiet(), "Later")
	var file := "y".repeat(5000).to_utf8_buffer()
	srv.files = {"version.json": _list(102, "KampungMalaysia-Windows.zip", file, {"exe_size": 9000, "exe_sha256": _sha(file)})}
	_fresh()
	up.check(false)
	_ok(await _until(["new", "failed", ""]) and up.state == "new" and not _note_up(), "a note in the days after Later")
	for days: float in [-0.01, 400.0]:   # the days are over; the clock was wrong
		var cf := ConfigFile.new()
		cf.set_value("later", "until", Time.get_unix_time_from_system() + days * 86400.0)
		cf.save(Updater.MEMORY)
		_fresh()
		up.check(false)
		_ok(await _until(["new", "failed", ""]) and _note_up(), "no note %.0f days before the end of the quiet" % days)
	# nobody touches it: it goes away by itself
	for k in 500:
		ui.news.tick(0.1)
	_ok(not up.show_note and up.state == "new", "the note stays up for ever")
	# the settings: the version, and a button that asks
	_fresh()
	srv.files = {"version.json": _list(100, "KampungMalaysia-Windows.zip", file, {"exe_size": 9000, "exe_sha256": _sha(file)})}
	ui.open_settings()
	_ok("100" in _text(ui.news._row), "the settings do not say the version")
	for b in ui.news._row.find_children("*", "Button", true, false):
		b.pressed.emit()
	_ok(await _until(["same", "new", "failed", ""]) and UpdateNote.t("same") in _text(ui.news._row), "asked in the settings")
	ui.close_sheet()
	print("UPDATE the note keeps out of the way, Later is kept, the settings ask")

# ---------- fetching ----------

## A zip that holds one file, as the build makes it.
static func _zip(name_in: String, body: PackedByteArray) -> PackedByteArray:
	var z := ZIPPacker.new()
	z.open("user://made.zip")
	z.start_file(name_in)
	z.write_file(body)
	z.close_file()
	z.close()
	return FileAccess.get_file_as_bytes("user://made.zip")

static func _fetching(exe: String) -> void:
	var zip := "KampungMalaysia-Windows.zip"
	var shell := FileAccess.get_file_as_bytes("/bin/sh")
	var old := shell + "old".to_utf8_buffer()        # (bytes behind a Linux program do not matter to it)
	var fresh := shell + "new".to_utf8_buffer()
	var pad := PackedByteArray()
	pad.resize(2000000)   # large enough for several pieces: a part that packs well and a part that does not pack at all
	pad += Crypto.new().generate_random_bytes(1000000)
	fresh += pad
	_write(exe, old)
	FileAccess.set_unix_permissions(exe, 0x1ed)
	var body := _zip(Updater.PROGRAM, fresh)
	var more := {"exe_size": fresh.size(), "exe_sha256": _sha(fresh)}
	var list := _list(103, zip, body, more)
	var bent := body.duplicate()
	bent[5000] = bent[5000] ^ 1
	var other := _zip("evil.exe", fresh)
	var cases := {
		"a wrong sum": [list, {"body": bent}, "bad"],
		"too short": [list, {"body": body.slice(0, body.size() - 9)}, "bad"],
		"too long": [list, {"body": body + body}, "changing"],
		"cut off half way": [list, {"body": body, "cut": body.size() / 2}, "offline"],
		"just being replaced": [list, {"status": 404}, "changing"],
		"another program's sum": [_list(103, zip, body, {"exe_size": fresh.size(), "exe_sha256": _sha(old)}), {"body": body}, "bad"],
		"another program's size": [_list(103, zip, body, {"exe_size": fresh.size() - 1, "exe_sha256": _sha(fresh)}), {"body": body}, "bad"],
		"another name in the zip": [_list(103, zip, other, more), {"body": other}, "bad"],
		"no zip at all": [_list(103, zip, pad, more), {"body": pad}, "bad"],
	}
	for k: String in cases:
		srv.files = {"version.json": cases[k][0], zip: cases[k][1]}
		_forget()
		_fresh()
		up.check(false)
		await _until(["new"])
		_note_up()
		_press("update")
		_ok(await _until(["failed", "ready"]) and up.state == "failed" and up.why == cases[k][2], k)
		_ok(_note_up() and UpdateNote.t("safe") in _text(m.ui.news._box), "what the player is told: " + k)
		_ok(_left().is_empty() and not FileAccess.file_exists(exe + ".new"), "left lying after %s: %s" % [k, _left()])
		_ok(FileAccess.get_file_as_bytes(exe) == old, "the program was touched: " + k)
	print("UPDATE %d bad downloads refused and deleted" % cases.size())
	# "Try again" is answered in the note: no internet, nothing newer (any more), and else it goes straight on
	Updater.test["update-url"] = "http://127.0.0.1:9/"
	_press("again")
	_ok(await _until(["failed", "", "new", "same"]) and up.why == "offline" and _note_up() and UpdateNote.t("f_offline") in _text(m.ui.news._box), "again, without internet")
	Updater.test["update-url"] = srv.url()
	srv.files = {"version.json": _list(100, zip, body, more)}
	_press("again")
	_ok(await _until(["failed", "", "new", "same"]) and up.state == "same" and _note_up() and UpdateNote.t("same") in _text(m.ui.news._box), "again, and there is nothing newer")
	_press("ok")
	_ok(up.state == "" and not _note_up(), "OK under that")
	srv.files = {"version.json": list, zip: {"status": 404}}
	up.check(false)
	await _until(["new"])
	_note_up()
	_press("update")
	await _until(["failed"])
	srv.files = {"version.json": list, zip: {"body": body, "slow": 20000}}
	_note_up()
	_press("again")
	_ok(await _until(["getting"], 5.0) and _note_up(), "Try again goes straight on, and is seen to")
	print("UPDATE Try again: answered in the note, and straight on")
	# stopping half way
	for k in 20000:
		if up.got > 100000:
			break
		await _frame()
	_ok(up.state == "getting" and up.got > 100000 and up.got < up.size and _note_up() and m.ui.news._bars[0][0].value > 100000, "progress: %d of %d" % [up.got, up.size])
	_press("cancel")
	for k in 30:
		await _frame()
	_ok(up.state == "" and _left().is_empty() and not _note_up(), "stopped half way: %s" % [_left()])
	# a folder that cannot be written to: the browser, and nothing is fetched
	srv.asked.clear()
	Updater.test["update-program"] = "/proc/version"
	_fresh()
	up.check(false)
	await _until(["new"])
	up.show_note = true
	_note_up()
	_press("update")
	_ok(up.state == "web" and up.opened[-1] == srv.url() + zip and not zip in srv.asked, "a folder that cannot be written to")
	_press("ok")
	Updater.test["update-program"] = exe
	# the whole of it
	srv.files[zip] = {"status": 302, "to": srv.url() + "elsewhere", "body": PackedByteArray()}
	srv.files["elsewhere"] = {"body": body}
	_forget()
	_fresh()
	up.check(false)
	await _until(["new"])
	_note_up()
	_press("update")
	_ok(await _until(["ready", "failed"]) and up.state == "ready", "a good download")
	_ok(FileAccess.get_file_as_bytes(exe + ".new") == fresh and FileAccess.get_file_as_bytes(exe) == old, "the new program beside the old one")
	# put by, and wanted later: not fetched again
	_note_up()
	_press("later")
	_forget()
	_fresh()
	srv.asked.clear()
	up.check(false)
	await _until(["new"])
	_note_up()
	_press("update")
	_ok(await _until(["ready", "failed"]) and up.state == "ready" and not "elsewhere" in srv.asked, "a finished download is fetched again")
	print("UPDATE a good download: %d bytes, the program inside %d" % [body.size(), fresh.size()])

# ---------- changing the programs over ----------

static func _replacing(exe: String) -> void:
	if OS.get_name() != "Linux":
		return
	var old := FileAccess.get_file_as_bytes(exe)
	var fresh := FileAccess.get_file_as_bytes(exe + ".new")
	# the kampung cannot be saved: nothing is replaced
	var off := Game.SAVE_OFF
	Game.SAVE_OFF = false
	DirAccess.make_dir_absolute(SaveFile.FRESH)
	_note_up()
	_press("restart")
	_ok(await _until(["failed"]) and up.why == "save" and FileAccess.get_file_as_bytes(exe) == old, "a kampung that cannot be saved")
	DirAccess.remove_absolute(SaveFile.FRESH)
	SaveFile.clear()
	# the new program does not start: the old one is put back
	up.state = "ready"
	up.changed.emit()
	_write(exe + ".new", "not a program".to_utf8_buffer())
	_note_up()
	_press("restart")
	_ok(await _until(["failed"]) and up.why == "start" and FileAccess.get_file_as_bytes(exe) == old and not FileAccess.file_exists(exe + ".new") and not FileAccess.file_exists(_old_of(exe)), "a program that does not start")
	_ok(not up.closing and not Game.SAVE_OFF, "the game goes on after that")
	# the new one has gone missing (a virus guard)
	up.state = "ready"
	up.changed.emit()
	_note_up()
	_press("restart")
	_ok(await _until(["failed"]) and up.why == "folder" and FileAccess.get_file_as_bytes(exe) == old, "a new program that is gone")
	# and as it should be
	up.state = "ready"
	up.changed.emit()
	_write(exe + ".new", fresh)
	SaveFile.clear()
	_note_up()
	_press("restart")
	for k in 600:
		if up.closing or up.state == "failed":
			break
		await _frame()
	_ok(up.closing and FileAccess.get_file_as_bytes(exe) == fresh and FileAccess.get_file_as_bytes(_old_of(exe)) == old, "the programs changed over")
	_ok(not SaveFile.newest().is_empty() and Game.SAVE_OFF, "the kampung was saved first, and is left alone after")
	_stop(exe)
	# the new one is opened: it clears up, but the old one stays until it has been opened a second time
	up.closing = false
	_fresh()
	Updater.test["update-mine"] = "103"
	up._counted = false
	await _frame()
	await _frame()
	up.tidy()
	_ok(up._counted and Updater._starts() == 1 and FileAccess.get_file_as_bytes(_old_of(exe)) == old and FileAccess.file_exists(exe) and _left().is_empty(), "after the first start the old program stays: %s" % [_left()])
	_ok(_opens(_old_of(exe)), "the old program does not open")
	up._counted = false
	await _frame()
	await _frame()
	up.tidy()
	_ok(not FileAccess.file_exists(_old_of(exe)) and FileAccess.file_exists(exe), "the old program after the second start")
	Updater.test["update-mine"] = "100"
	SaveFile.clear()
	Game.SAVE_OFF = off
	print("UPDATE the program replaced and started; put back when the new one fails; the old one kept until the second start")

static func _old_of(exe: String) -> String:
	return exe.get_basename() + " (old).exe"

## Written and closed (an open file without a name of its own is closed some time later, with its last bytes).
static func _write(path: String, what: PackedByteArray) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(what)
	f.close()

static func _stop(exe: String) -> void:
	OS.execute("pkill", ["-f", exe.replace("(", "[(]").replace(")", "[)]")])

static func _opens(exe: String) -> bool:
	var pid := OS.create_process(exe, PackedStringArray(PASS.split(" ")))
	OS.delay_msec(300)
	var runs := pid > 0 and OS.is_process_running(pid)
	_stop(exe)
	return runs

## A second window of the same game: nothing is exchanged or cleared away under its feet.
static func _windows(exe: String) -> void:
	var theirs := Updater.OPEN + "/1"
	DirAccess.make_dir_recursive_absolute(Updater.OPEN)
	var say := func(folder: String, ago: float) -> void:
		_write(theirs, JSON.stringify({"folder": folder, "time": Time.get_unix_time_from_system() - ago}).to_utf8_buffer())
	var here := exe.get_base_dir().to_lower()
	var old := FileAccess.get_file_as_bytes(exe)
	say.call(here, 3.0)
	_note_up()
	_press("restart")
	for k in 200:
		if up.closing or up.state == "failed":
			break
		await _frame()
	_ok(up.state == "failed" and up.why == "window" and not up.closing and FileAccess.get_file_as_bytes(exe) == old and _note_up() and UpdateNote.t("f_window") in _text(m.ui.news._box), "changed over while a second window is open")
	_write(exe + ".next", PackedByteArray([1]))
	up.tidy()
	_ok(FileAccess.file_exists(exe + ".next") and up._tidy > 0, "cleared away while a second window is open")
	up._tidy = 0
	say.call("/another/folder", 3.0)
	_ok(not Updater.other_window(), "a window of a game in another folder")
	say.call(here, 60.0)
	_ok(not Updater.other_window(), "a window that crashed a minute ago")
	_ok(FileAccess.file_exists("%s/%d" % [Updater.OPEN, OS.get_process_id()]), "this window gives no sign of life")
	DirAccess.remove_absolute(theirs)
	up.tidy()
	_ok(not FileAccess.file_exists(exe + ".next"), "left lying: .next")
	# in the middle of the change-over nothing is cleared away
	_write(exe + ".new", PackedByteArray([1]))
	up.state = "starting"
	up.tidy()
	_ok(FileAccess.file_exists(exe + ".new"), "the new program is cleared away while it is being put in place")
	DirAccess.remove_absolute(exe + ".new")
	print("UPDATE a second window: asked to close it, nothing touched")

## At the title a finished download is put in place at once, but not while a place, a kampung or a challenge is chosen.
static func _titles(exe: String) -> void:
	var ui: UI = m.ui
	var intro := Prefs.seen_intro
	Prefs.seen_intro = true
	m.playing = false
	var on: Array = [["the choice of a place", func() -> void: ui.show_sites(ui.show_title)], ["the list of kampungs", ui.show_kampungs], ["the choice of a challenge", func() -> void: ui.rui.show_picker(ui.show_title)]]
	for e: Array in on:
		ui.show_title()
		_forget()
		_fresh()
		up.check(false)
		await _until(["new"])
		ui.news.tick(0.01)
		_press("update", ui.news._title)
		(e[1] as Callable).call()
		await _until(["ready", "starting", "failed"])
		for k in 10:
			await _frame()
		_ok(up.state == "ready" and not up.closing, "the game closes itself over " + e[0])
	ui.show_title()
	ui.news.tick(0.01)
	_ok(up.state == "ready" and not up.closing and ui.news._title.is_visible_in_tree(), "asked afterwards at the title")
	_press("later", ui.news._title)
	_forget()
	up.check(false)
	await _until(["new"])
	ui.news.tick(0.01)
	var fresh := FileAccess.get_file_as_bytes(exe + ".new")
	var off := Game.SAVE_OFF
	var old := FileAccess.get_file_as_bytes(exe)
	_press("update", ui.news._title)
	for k in 3000:
		if up.closing or up.state == "failed":
			break
		await _frame()
	_ok(up.closing, "at the plain title it does not go straight on")
	_stop(exe)
	# as it was, for what comes next
	Game.SAVE_OFF = off
	up.closing = false
	DirAccess.remove_absolute(_old_of(exe))
	DirAccess.remove_absolute(exe)   # (a program that still runs cannot be written to)
	_write(exe, old)
	FileAccess.set_unix_permissions(exe, 0x1ed)
	_write(exe + ".new", fresh)
	_forget()
	Prefs.seen_intro = intro
	ui._leave_title()
	m.playing = true
	up.state = "ready"
	up.show_note = true
	up.changed.emit()
	print("UPDATE the title: straight on there, never over a choice")

## What can still go wrong with the programs, with real files that will not move.
static func _old_one(exe: String) -> void:
	if OS.get_name() != "Linux":
		return
	var shell := FileAccess.get_file_as_bytes("/bin/sh")
	var old := shell + "old".to_utf8_buffer()
	var fresh := shell + "new".to_utf8_buffer()
	var set_up := func() -> void:
		OS.execute("rm", ["-rf", exe, exe + ".new", exe + ".next", exe + ".old", _old_of(exe)])
		_write(exe, old)
		FileAccess.set_unix_permissions(exe, 0x1ed)
		_write(exe + ".new", fresh)
	# something holds the new program: the old one is not even touched
	set_up.call()
	DirAccess.make_dir_recursive_absolute(exe + ".next/held")
	var before := FileAccess.get_file_as_bytes(exe)
	_ok(Updater.change_over(103) == "folder" and FileAccess.get_file_as_bytes(exe) == before and not FileAccess.file_exists(_old_of(exe)), "a new program that is held")
	# the new one dies and its name is not free again for four seconds: the old one still comes back
	set_up.call()
	Updater.test["update-pass"] = "-c rm${IFS}\"$0\";mkdir${IFS}-p${IFS}\"$0/x\"${IFS}\"$0.next/x\"${IFS}\"$0.new/x\";(sleep${IFS}4;rm${IFS}-r${IFS}\"$0\")&"
	_ok(Updater.change_over(103) == "start" and FileAccess.get_file_as_bytes(exe) == old and _opens(exe), "putting back after four seconds")
	# ... and never free again: that is said, with the name of the file that opens
	set_up.call()
	Updater.test["update-pass"] = "-c rm${IFS}\"$0\";mkdir${IFS}-p${IFS}\"$0/x\"${IFS}\"$0.next/x\"${IFS}\"$0.new/x\""
	_fresh()
	up.number = 103
	up.state = "ready"
	up.show_note = true
	up.changed.emit()
	var off := Game.SAVE_OFF
	Game.SAVE_OFF = true
	_note_up()
	_press("restart")
	await _until(["failed"], 40.0)
	var name_now := _old_of(exe).get_file()
	_note_up()
	_ok(up.why == "stuck" and name_now in _text(m.ui.news._box) and not UpdateNote.t("safe") in _text(m.ui.news._box) and _opens(_old_of(exe)), "what is said when the old program cannot be put back: " + _text(m.ui.news._box))
	up.tidy()
	_ok(FileAccess.file_exists(_old_of(exe)), "the only program that opens is cleared away")
	_press("ok")
	Game.SAVE_OFF = off
	Updater.stuck = ""
	# a new one that dies after three seconds, which looks like a good start: the old one is there and opens
	set_up.call()
	Updater.test["update-pass"] = "-c sleep${IFS}3"
	_forget()
	_ok(Updater.change_over(103) == "", "a program that dies later")
	OS.delay_msec(2500)
	_ok(_opens(_old_of(exe)), "the old program beside one that dies after three seconds")
	# the player opens the old one: no note about the build that failed, but one about the next; that takes the place of the failed one
	Updater.test["update-program"] = _old_of(exe)
	Updater.test["update-pass"] = PASS
	_ok(Updater.is_old() and Updater.target() == exe, "the old program does not know what it is")
	for k in 2:
		up._counted = false
		await _frame()
		await _frame()
	up.tidy()
	_ok(FileAccess.file_exists(_old_of(exe)) and FileAccess.file_exists(exe), "the old program clears itself away")
	var zip := "KampungMalaysia-Windows.zip"
	for n: int in [103, 104]:
		srv.files = {"version.json": _list(n, zip, fresh, {"exe_size": 9000, "exe_sha256": _sha(fresh)})}
		_fresh()
		up.check(false)
		_ok(await _until(["new"]) and up.show_note == (n == 104), "the old program and build %d" % n)
	var better := shell + "better".to_utf8_buffer()
	_write(exe + ".new", better)
	_ok(Updater.change_over(104) == "" and FileAccess.get_file_as_bytes(exe) == better and FileAccess.get_file_as_bytes(_old_of(exe)) == old and int(Updater._recall("old", "to", 0)) == 104, "an update from the old program")
	_stop(exe)
	var there := DirAccess.get_files_at(exe.get_base_dir())
	_ok(there.size() == 2, "more than one old copy: %s" % [there])
	# a file of the player's own with that name stays
	Updater.test["update-program"] = exe
	set_up.call()
	_forget()
	_write(_old_of(exe), PackedByteArray([7]))
	var r := Updater.change_over(103)
	var there_now := DirAccess.get_files_at(exe.get_base_dir())
	_ok(r == "" and FileAccess.get_file_as_bytes(_old_of(exe)).size() == 1, "a file of the player's own: '%s', %s" % [r, there_now])
	_stop(exe)
	set_up.call()
	_forget()
	print("UPDATE the old program: always one that opens, put back or named")

# ---------- Android and Mac: the parts that can be tried without them ----------

static func _android() -> void:
	var apk := "KampungMalaysia-Android.apk"
	var body := "apk".repeat(3000).to_utf8_buffer()
	var key := _sha("key".to_utf8_buffer())
	Updater.test["update-way"] = "apk"
	Updater.test["update-cert"] = key
	srv.files = {"version.json": _list(104, apk, body, {"cert": key}), apk: {"body": body}}
	_forget()
	_fresh()
	m.ui.rebuild()
	m.ui.tutor.on = false
	up.check(false)
	await _until(["new"])
	_note_up()
	_press("update")
	_ok(await _until(["ready", "failed"]) and up.state == "ready", "the APK")
	_note_up()
	_press("install")
	var want := ProjectSettings.globalize_path("user://update/104-" + apk)
	_ok(up.state == "asked" and up.opened[-1] == want and want.begins_with("/") and FileAccess.get_file_as_bytes(want) == body, "the Install screen: " + up.opened[-1])
	# still here afterwards: said what to do, the kampung's code before anything else, and the browser as the way out
	_note_up()
	_ok(UpdateNote.t("asked_text") in _text(m.ui.news._box), "what is said when Android has not installed it")
	_press("browser")
	_ok(up.state == "web" and up.opened[-1] == srv.url() + apk, "the APK in the browser")
	Updater.test["update-refuse"] = "1"
	up.state = "ready"
	up.changed.emit()
	_note_up()
	_press("install")
	_ok(up.state == "failed" and up.why == "install", "an Install screen that does not open")
	_note_up()
	_press("browser")
	_ok(up.state == "web", "the browser after that")
	Updater.test.erase("update-refuse")
	# signed with another key: told before anything is fetched
	srv.files["version.json"] = _list(105, apk, body, {"cert": _sha("another".to_utf8_buffer())})
	srv.asked.clear()
	_fresh()
	up.check(false)
	await _until(["new"])
	up.show_note = true
	_note_up()
	_ok(UpdateNote.t("other_text") in _text(m.ui.news._box), "what is said about another key")
	_press("browser")
	_ok(up.state == "web" and not apk in srv.asked, "an APK that Android would refuse was fetched")
	print("UPDATE Android: handed over %s, the browser as the way out, another key told beforehand" % want.get_file())

static func _mac() -> void:
	var zip := "KampungMalaysia-Mac.zip"
	Updater.test["update-way"] = "page"
	srv.files = {"version.json": _list(104, zip, "mac".to_utf8_buffer())}
	_forget()
	_fresh()
	m.ui.rebuild()
	m.ui.tutor.on = false
	up.check(false)
	await _until(["new"])
	_note_up()
	_press("browser")
	_ok(up.state == "web" and up.opened[-1] == srv.url() + zip and not zip in srv.asked, "the Mac's download in the browser")
