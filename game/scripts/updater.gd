class_name Updater
extends Node
## Keeps an installed copy of the game up to date from inside the game: asks whether there is a newer build, fetches
## it when the player wants it, and puts it in place. What the player sees of it is UpdateNote (update_note.gd).
##
## Every build of .github/workflows/build.yml has a number that only goes up. tools/stamp_build.py writes it into the
## game (res://baked/build.json) and into the Android version code, and puts version.json beside the downloads:
##   {"format": 1, "number": 123, "commit": "abc1234", "files": {"<file name>": {"size": .., "sha256": "..", ...}}}
##   Android also has "cert" (which key signed it), Windows "exe_size" and "exe_sha256" (the program inside the zip).
## A copy without a number (the editor, a build made by hand) never asks and never shows anything.
##
## By system (way): Windows "exe": fetch the zip, unpack the program beside the running one, change their names, start
## the new one, quit. Android "apk": fetch the APK, then Android's own Install screen. Mac "page": the download's address
## in the browser. Browser build, iPhone and anything else "": nothing at all.
##
## This code replaces programs on people's computers. The rules it keeps:
##  - Only the addresses written here are asked for, only over https, and a redirect is followed only to GitHub's own
##    hosts. Nothing in version.json is ever used as a name, an address or a path: it only gives sizes and sums.
##  - A download is used only when its size and its SHA-256 are right; anything else is deleted.
##  - The kampung is saved first, in the game's own way. If that fails nothing is replaced. Saves stay in user://.
##  - The old program is put back when any step fails. It stays beside the new one, under a name that opens, until the
##    new one has been opened twice. No script is run and no administrator rights are asked for: where that would be needed, the browser is opened instead.
##  - Whatever goes wrong by itself is silent; only what the player asked for gets an answer.

signal changed   ## the state is another one (progress has no signal: see got and size)

## Left out of a build for an app store, which brings its own updates: the feature tag "store" (the "Google Play"
## preset has it). false here leaves it out everywhere.
const ON := true
## Never rename or delete this account or repository: installed copies trust whatever lies at this address, and somebody
## else could take the name over.
const BASE := "https://github.com/WeiKhjan/kampung-melaka/releases/download/latest/"
const LIST := "version.json"
const FILES := {"exe": "KampungMalaysia-Windows.zip", "apk": "KampungMalaysia-Android.apk", "page": "KampungMalaysia-Mac.zip"}
const PROGRAM := "Kampung Malaysia.exe"        # the one file in the Windows zip
const STAMP := "res://baked/build.json"
const DIR := "user://update"                   # downloads wait here; saves are elsewhere
const MEMORY := "user://update.cfg"
const QUIET_DAYS := 3.0         # after "Later" nothing is shown by itself for so long, however many builds come out
const AGAIN := 6 * 3600000      # msec between two looks by itself, for a game that is left open
const STALL := 30000            # msec without a byte: the connection is gone
const MOST := 600000000         # no build is anywhere near as large as this

## "" nothing to say, "checking", "same" (this is the newest), "new", "getting" (got of size), "testing" (the sum, and
## unpacking), "ready", "starting" (the programs are being changed over), "asked" (Android's Install screen was opened, and here we still are), "web" (the browser was
## opened), "failed" (see why).
var state := ""
## What failed: "offline", "changing" (the downloads are just being replaced), "bad" (the download was damaged),
## "room" (disk full), "folder" (the program's folder cannot be written to), "start" (the new one did not start),
## "save", "install", "window" (the game is open in a second window), "stuck" (see `stuck`).
var why := ""
var by_hand := false      ## the player asked: answers are shown, also "nothing new"
var show_note := false    ## the note may come up by itself (UpdateNote still waits for a calm moment)
var number := 0           ## of the newer build
var size := 0             ## of its download, in bytes
var got := 0              ## bytes so far
var main: Node            ## the running game (another one after every restart of the scene)
var closing := false      ## the new program is running, this one is on its way out

var _info := {}           # what version.json says of the file for this system
var _http: HTTPRequest
var _done: Callable       # what to do with the answer: done(result, status, body)
var _path := ""           # where the present download goes ("": into memory)
var _limit := 0
var _hops := 0
var _still := 0           # msec without anything new
var _tick := 0
var _seen := -1
var _looked := 0          # when we last asked, msec
var _thread: Thread
var _stop := false        # tells the thread to leave off
var _tidy := 8000         # msec until what an update left behind is cleared away
var _onward := false      # "Try again" was pressed: what is found is fetched at once

static var it: Updater

## The one updater: it outlives a restart of the scene, so that a download goes on while the player changes kampung.
static func of(m: Node) -> Updater:
	if it == null or not is_instance_valid(it):
		it = Updater.new()
		it.name = "Updater"
		m.get_tree().root.add_child.call_deferred(it)
	it.main = m
	return it

# ---------- which build this is ----------

static var _stamp := {}
static func stamp() -> Dictionary:
	if _stamp.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string(STAMP)) if FileAccess.file_exists(STAMP) else null
		_stamp = d if typeof(d) == TYPE_DICTIONARY else {"n": 0}
	return _stamp

## This build's number, 0 when it has none.
static func mine() -> int:
	return int(test_arg("update-mine", str(int(stamp().get("n", 0)))))

## "0.1.0 · 123"; from a shop "1.0.1", as the shop says it.
static func version() -> String:
	var v := str(ProjectSettings.get_setting("application/config/version"))
	return "%s · %d" % [v, mine()] if mine() > 0 and not OS.has_feature("store") else v

## Checks may name another server and pretend to be another build or system. Only the editor's program and test builds
## for a computer listen to these switches: no build that is published does (the APK is a debug build for now).
static func testing() -> bool:
	return OS.has_feature("editor") or (OS.is_debug_build() and OS.get_name() in ["Linux", "Windows"])

static var test := {}      # the same switches, set by a check while the game runs (ReviewUpdate)
static func test_arg(key: String, def := "") -> String:
	if testing():
		if test.has(key):
			return test[key]
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--" + key + "="):
				return a.substr(key.length() + 3)
	return def

## How this copy is updated, "" not at all.
static func way() -> String:
	if not ON or OS.has_feature("store") or mine() <= 0 or (OS.has_feature("editor") and test_arg("update-url") == ""):
		return ""
	return test_arg("update-way", str({"Windows": "exe", "Android": "apk", "macOS": "page"}.get(OS.get_name(), "")))

static func base() -> String:
	return test_arg("update-url", BASE)

## The download itself, for the browser.
static func address() -> String:
	return base() + str(FILES.get(way(), ""))

## May this address be asked? Ours and GitHub's file hosts, over https and nothing else.
static func good_url(url: String) -> bool:
	var test := test_arg("update-url")
	if test != "" and url.begins_with(test):
		return true
	if not url.begins_with("https://"):
		return false
	var host := url.substr(8).get_slice("/", 0).get_slice("?", 0).get_slice("#", 0).to_lower()   # (with "user@" or a port it is not one of ours)
	return host == "github.com" or (host.ends_with(".githubusercontent.com") and not host.contains("@") and not host.contains(":"))

# ---------- asking ----------

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_tick = Time.get_ticks_msec()
	if way() != "":
		_look.call_deferred()

## By itself: when the game opens, and now and then in one that is left open.
func _look() -> void:
	_looked = Time.get_ticks_msec()
	if state == "":
		check(false)

func check(asked := true, onward := false) -> void:
	if way() == "" or stuck != "" or state in ["checking", "getting", "testing", "starting"]:
		return
	by_hand = asked
	_onward = onward
	show_note = onward   # (who asked in the settings is told there; who asked in the note, in the note)
	_looked = Time.get_ticks_msec()
	_turn("checking")
	_ask(base() + LIST, "", 65536, func(result: int, status: int, body: PackedByteArray) -> void:
		if result != HTTPRequest.RESULT_SUCCESS or status != 200:
			_fail("changing" if status == 404 else "offline")   # (no list: a new release is being put up just now)
			return
		var d := read_list(body.get_string_from_utf8(), way())
		if d.is_empty():
			_fail("offline")
			return
		_info = d
		number = d["number"]
		size = d["size"]
		if number <= mine():
			_turn("same")
			return
		if not by_hand and not quiet() and not (is_old() and number <= int(_recall("old", "to", 0))):   # (the one the player has just gone back from)
			show_note = true
		_turn("new")
		if _onward and not other_key():   # (another key: the note says so first)
			update())

## What the list says of the file for a system: {number, size, sha256, ...}; empty unless all of it makes sense.
static func read_list(text: String, how: String) -> Dictionary:
	var j := JSON.new()
	if j.parse(text) != OK or typeof(j.data) != TYPE_DICTIONARY:
		return {}
	var d: Dictionary = j.data
	var n := _whole(d.get("number"), 2000000000)
	if _whole(d.get("format"), 1) != 1 or n == 0 or typeof(d.get("files")) != TYPE_DICTIONARY:
		return {}
	var f = d["files"].get(FILES.get(how, ""))
	if typeof(f) != TYPE_DICTIONARY:
		return {}
	var out := {"number": n, "size": _whole(f.get("size"), MOST), "sha256": _sum(f.get("sha256")), "cert": _sum(f.get("cert"))}
	if out["size"] == 0 or out["sha256"] == "":
		return {}
	if how == "exe":
		out["exe_size"] = _whole(f.get("exe_size"), MOST)
		out["exe_sha256"] = _sum(f.get("exe_sha256"))
		if out["exe_size"] == 0 or out["exe_sha256"] == "":
			return {}
	return out

static func _whole(v, most: int) -> int:
	return int(v) if (v is float or v is int) and v >= 1 and v <= most and float(v) == floorf(float(v)) else 0

static func _sum(v) -> String:
	return v if v is String and v.length() == 64 and v.is_valid_hex_number() and v == v.to_lower() else ""

## The new APK is signed with another key than this copy: Android will not put it over this one.
func other_key() -> bool:
	var here := _sum(test_arg("update-cert", str(stamp().get("cert", ""))))
	return way() == "apk" and here != "" and str(_info.get("cert", "")) != "" and here != _info["cert"]

# ---------- "Later" ----------

func quiet() -> bool:
	var cf := ConfigFile.new()
	if cf.load(MEMORY) != OK:
		return false
	var left := float(cf.get_value("later", "until", 0.0)) - Time.get_unix_time_from_system()
	return left > 0.0 and left <= QUIET_DAYS * 86400.0   # (further off than that: the clock was wrong)

func later() -> void:
	if number <= mine():   # (nothing newer was found: there is nothing to be quiet about)
		put_by()
		return
	_remember("later", {"number": number, "until": Time.get_unix_time_from_system() + QUIET_DAYS * 86400.0})
	put_by()

## The note goes away; a finished download stays and is used the next time.
func put_by() -> void:
	show_note = false
	by_hand = false
	_turn("")

# ---------- fetching ----------

func _file() -> String:
	return "%s/%d-%s" % [DIR, number, FILES[way()]]

## After something went wrong: ask afresh, the list may be another one by now, and go straight on with what it says.
func retry() -> void:
	check(true, true)

## The player wants it.
func update() -> void:
	if state != "new" or number <= mine() or _info.is_empty():
		return
	show_note = true
	if way() == "page" or other_key():
		browse()
		return
	if way() == "exe" and other_window():
		_fail("window")
		return
	if way() == "exe" and not can_replace(target(), _info["exe_size"]):
		browse()
		return
	DirAccess.make_dir_recursive_absolute(DIR)
	var dir := DirAccess.open(DIR)
	if dir == null:
		_fail("room")
		return
	var have := _length(_file()) == size
	for f in dir.get_files():
		if not have or f != _file().get_file():
			dir.remove(f)
	if have:   # fetched before and not used: only looked over again
		_test()
		return
	if dir.get_space_left() < size + 20000000:
		_fail("room")
		return
	got = 0
	_turn("getting")
	_ask(base() + str(FILES[way()]), _file() + ".part", size, func(result: int, status: int, _body: PackedByteArray) -> void:
		if result == HTTPRequest.RESULT_SUCCESS and status == 200:
			if DirAccess.rename_absolute(_file() + ".part", _file()) == OK:
				_test()
			else:
				_fail("room")
			return
		DirAccess.remove_absolute(_file() + ".part")
		if result in [HTTPRequest.RESULT_DOWNLOAD_FILE_CANT_OPEN, HTTPRequest.RESULT_DOWNLOAD_FILE_WRITE_ERROR]:
			_fail("room")
		elif status == 404 or result == HTTPRequest.RESULT_BODY_SIZE_LIMIT_EXCEEDED:
			_fail("changing")
		else:
			_fail("offline"))

func cancel() -> void:
	if state == "checking":
		_drop()
	elif state == "getting":
		_drop()
		DirAccess.remove_absolute(_file() + ".part")
	elif state == "testing":
		_stop = true
		return   # (the thread ends by itself in a moment: _process sees to the rest)
	put_by()

## The download's own address, in the browser: for a Mac, and whenever the way from inside the game is barred.
func browse() -> void:
	_open_url(address())
	_turn("web")

var opened := PackedStringArray()   # checks: what would have been opened
func _open_url(what: String) -> int:
	if test_arg("update-url") != "" and test_arg("update-open") == "":
		opened.append(what)
		return OK if test_arg("update-refuse") == "" else FAILED
	return OS.shell_open(what)

func _turn(s: String) -> void:
	state = s
	if s in ["new", "ready", "asked", "web", "failed"]:   # (for bug reports)
		Diag.note("update: %s%s, %d here, %d there" % [s, " " + why if s == "failed" else "", mine(), number])
	changed.emit()

func _fail(w: String) -> void:
	why = w
	if state == "checking" and not by_hand:   # nobody asked: silence
		Diag.note("update: no answer (%s)" % w)
		_turn("")
		return
	_turn("failed")

## One request. Redirects are followed here and not by the engine, so that each address is looked at first.
func _ask(url: String, path: String, limit: int, done: Callable, hop := 0) -> void:
	_drop()
	_done = done
	_path = path
	_limit = limit
	_hops = hop
	if hop > 5 or not good_url(url):
		_answer.call_deferred(HTTPRequest.RESULT_REQUEST_FAILED, 0, PackedByteArray())
		return
	_http = HTTPRequest.new()
	# Not in a thread: there the engine waits for every piece, and giving up (cancel, a dead connection) would freeze
	# the game until the next one came. This way up to half a megabyte a frame is taken, if it is there.
	_http.use_threads = false
	_http.max_redirects = 0
	_http.body_size_limit = limit
	_http.download_file = path
	_http.download_chunk_size = 524288 if path != "" else 65536
	add_child(_http)
	_http.request_completed.connect(_got.bind(_http))
	_still = 0
	_seen = -1
	if _http.request(url, ["accept: */*"]) != OK:
		_answer.call_deferred(HTTPRequest.RESULT_REQUEST_FAILED, 0, PackedByteArray())

func _got(result: int, status: int, headers: PackedStringArray, body: PackedByteArray, from: HTTPRequest) -> void:
	if from != _http:   # one that was given up
		return
	if status in [301, 302, 303, 307, 308]:
		for h in headers:
			if h.to_lower().begins_with("location:"):
				_ask(h.substr(9).strip_edges(), _path, _limit, _done, _hops + 1)
				return
	_answer(result, status, body)

func _answer(result: int, status: int, body: PackedByteArray) -> void:
	var f := _done
	_drop()
	if f.is_valid():
		f.call(result, status, body)

func _drop() -> void:
	_done = Callable()
	if _http != null:
		_http.cancel_request()
		_http.queue_free()
		_http = null

func _process(_dt: float) -> void:
	var now := Time.get_ticks_msec()
	var step := mini(now - _tick, 250)   # (real time, whatever speed the game runs at; an app put aside does not count)
	_tick = now
	if _http != null:
		var n := _http.get_downloaded_bytes()
		if state == "getting":
			got = clampi(n, 0, size)
		_still = _still + step if n == _seen else 0
		_seen = n
		if _still > STALL:
			_answer(HTTPRequest.RESULT_TIMEOUT, 0, PackedByteArray())
	if _thread != null and not _thread.is_alive():
		var r: String = _thread.wait_to_finish()
		_thread = null
		_tested(r)
	if way() == "exe":
		_beat -= step
		if _beat <= 0:
			_beat = BEAT
			_sign()
		if not _counted:
			_count()
	if _tidy > 0 and (_counted or way() != "exe"):
		_tidy -= step
		if _tidy <= 0:
			tidy()
	if way() != "" and (state in ["", "same"] or (state == "new" and not show_note)) and now - _looked > AGAIN:
		state = ""
		_look()

func _exit_tree() -> void:
	DirAccess.remove_absolute("%s/%d" % [OPEN, OS.get_process_id()])
	_stop = true
	if _thread != null:
		_thread.wait_to_finish()
		_thread = null

# ---------- looking it over ----------

static func _length(path: String) -> int:
	var f := FileAccess.open(path, FileAccess.READ)
	return f.get_length() if f != null else -1

## The size and the sum, and for Windows the program out of the zip: in a thread, a piece at a time, so that the
## window goes on moving and a weak computer needs no more than a few megabytes for it.
func _test() -> void:
	_stop = false
	_turn("testing")
	_thread = Thread.new()
	var file := _file()
	var info := _info.duplicate()
	var to := target() + ".new" if way() == "exe" else ""
	_thread.start(func() -> String:
		if not _right(file, info["size"], info["sha256"]):
			return "bad"
		if to == "":
			return ""
		var r := unzip(file, to, info["exe_size"], func() -> bool: return _stop)
		if r == "" and not _right(to, info["exe_size"], info["exe_sha256"]):
			r = "bad"
		if r != "" or _stop:
			DirAccess.remove_absolute(to)
		return r)

func _tested(r: String) -> void:
	if _stop:
		put_by()
		return
	if r != "":
		if r == "bad":   # never offered again; the list may be a moment behind the files, or the other way round
			DirAccess.remove_absolute(_file())
		_fail(r)
		return
	_turn("ready")
	if main.get("playing") != true and main.ui.news.at_the_title():   # nothing is interrupted there: straight on
		install()

func _right(path: String, bytes: int, sum: String) -> bool:
	return _length(path) == bytes and sha256(path, func() -> bool: return _stop) == sum

static func sha256(path: String, stop := Callable()) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	while f.get_position() < f.get_length():
		if stop.is_valid() and stop.call():
			return ""
		var b := f.get_buffer(mini(1048576, f.get_length() - f.get_position()))
		if b.is_empty():
			return ""
		h.update(b)
	return h.finish().hex_encode()

## The program out of the zip, which must hold that one file and nothing else. The engine's own ZIPReader hands a file
## over whole (130 MB in one piece); a zip entry is the same stream as a .gz without its first and last bytes, and the
## engine can unpack that bit by bit. "" when it worked, else "bad" or "room".
static func unzip(zip: String, to: String, bytes: int, stop := Callable()) -> String:
	var f := FileAccess.open(zip, FileAccess.READ)
	if f == null or f.get_length() < 100:
		return "bad"
	f.seek(f.get_length() - 22)                       # the zip's last words
	if f.get_32() != 0x06054b50:
		return "bad"
	f.seek(f.get_position() + 6)
	var count := f.get_16()
	f.get_32()
	var list := f.get_32()
	if count != 1 or list + 46 > f.get_length():
		return "bad"
	f.seek(list)                                      # its table of contents: one entry
	if f.get_32() != 0x02014b50:
		return "bad"
	f.seek(list + 10)
	var method := f.get_16()
	f.seek(list + 16)
	var crc := f.get_32()
	var packed := f.get_32()
	var whole := f.get_32()
	var name_len := f.get_16()
	f.seek(list + 42)
	var at := f.get_32()
	if f.get_buffer(name_len).get_string_from_utf8() != PROGRAM or whole != bytes or method != 8 or at + 30 > f.get_length():
		return "bad"
	f.seek(at)                                        # the entry itself
	if f.get_32() != 0x04034b50:
		return "bad"
	f.seek(at + 26)
	var skip := f.get_16()
	skip += f.get_16()
	f.seek(at + 30 + skip)
	if f.get_position() + packed > list:
		return "bad"
	var out := FileAccess.open(to, FileAccess.WRITE)
	if out == null:
		return "folder"
	var gz := StreamPeerGZIP.new()
	if gz.start_decompression(false, 1048576) != OK:
		return "bad"
	var tail := PackedByteArray([0, 0, 0, 0, 0, 0, 0, 0])
	tail.encode_u32(0, crc)
	tail.encode_u32(4, whole)
	gz.put_data(PackedByteArray([0x1f, 0x8b, 8, 0, 0, 0, 0, 0, 0, 3]))
	var left := packed
	var made := 0
	var piece := PackedByteArray()
	var ended := false
	while true:
		if stop.is_valid() and stop.call():
			return "bad"
		if piece.is_empty() and not ended:
			if left > 0:
				piece = f.get_buffer(mini(262144, left))
				if piece.is_empty():
					return "bad"
				left -= piece.size()
			else:
				piece = tail
				ended = true
		var took := 0
		if not piece.is_empty():
			var r := gz.put_partial_data(piece)
			if r[0] != OK:
				return "bad"
			took = r[1]
			piece = piece.slice(took)
		var n := gz.get_available_bytes()
		if n > 0:
			var r := gz.get_partial_data(n)
			if r[0] != OK or (r[1] as PackedByteArray).is_empty():
				return "bad"
			made += (r[1] as PackedByteArray).size()
			if made > bytes:
				return "bad"
			if not out.store_buffer(r[1]):
				return "room"
		elif took == 0:
			if not (ended and piece.is_empty()):
				return "bad"
			break
	out.flush()
	var err := out.get_error()
	out.close()
	if err != OK:
		return "room"
	return "" if made == bytes else "bad"

# ---------- putting it in place ----------

## The program that is running (a check may name a stand-in).
static func program() -> String:
	return test_arg("update-program", OS.get_executable_path())

## Can the program be replaced where it is? It must be a file of its own in a folder that can be written to, with room
## for a second one; not one that was opened from inside a zip (Windows runs that from the folder for temporary files).
static func can_replace(exe: String, bytes: int) -> bool:
	if exe == "" or not FileAccess.file_exists(program()) or (FileAccess.file_exists(exe) and FileAccess.get_read_only_attribute(exe)):
		return false
	var low := exe.replace("\\", "/").to_lower()
	if test_arg("update-program") == "" and (low.contains("/appdata/local/temp/") or low.begins_with(OS.get_temp_dir().replace("\\", "/").trim_suffix("/").to_lower() + "/")):
		return false
	var f := FileAccess.open(exe + ".new", FileAccess.WRITE)
	if f == null:
		return false
	var good := f.store_8(1)
	f.close()
	var dir := DirAccess.open(exe.get_base_dir())
	good = good and dir != null and dir.get_space_left() > bytes + 50000000
	return DirAccess.remove_absolute(exe + ".new") == OK and good

## Ready and wanted: Windows changes the programs over and starts again, Android gets its Install screen.
func install() -> void:
	if not state in ["ready", "asked"]:
		return
	if way() == "exe" and other_window():
		_fail("window")
		return
	if not _saved():
		_fail("save")
		return
	if way() == "apk":
		# Whether the player goes through with it is not told to us: a copy that has been replaced is stopped by
		# Android, so if we are still here it has not happened (state "asked").
		var file := ProjectSettings.globalize_path(_file())
		if _length(_file()) != size or not (_show_apk(file) or _open_url(file) == OK):
			_fail("install")
		else:
			_turn("asked")
		return
	_turn("starting")
	for k in 3:   # (so that the note says so: the window then stands still for a second or two)
		await get_tree().process_frame
	var r := change_over(number)
	if r != "":
		DirAccess.remove_absolute(target() + ".new")
		DirAccess.remove_absolute(target() + ".next")
		_fail(r)
		return
	closing = true
	Game.SAVE_OFF = true   # the kampung belongs to the new one now
	Diag.note("update: %d is running, %d ends" % [number, mine()])
	if test_arg("update-stay") == "":
		get_tree().quit()

## Android's Install screen for an APK in user://: an intent to view it, with the right to read this one file. The
## engine's FileProvider gives out files in user:// for this. OS.shell_open does the same but first asks the provider
## what kind of file it is, and in the 4.6.3 template that can end in an error on some phones: the export gives the
## app's other provider (androidx.startup) the same authority, and that one refuses to answer. So the kind is said here,
## and OS.shell_open is only the second way. False when it could not be done.
static func _show_apk(file: String) -> bool:
	if OS.get_name() != "Android" or not Engine.has_singleton("AndroidRuntime") or not Engine.has_singleton("JavaClassWrapper"):
		return false
	var java: Object = Engine.get_singleton("JavaClassWrapper")
	var activity = Engine.get_singleton("AndroidRuntime").getActivity()
	var File_ = java.wrap("java.io.File")
	var Provider = java.wrap("androidx.core.content.FileProvider")
	var Intent = java.wrap("android.content.Intent")
	if activity == null or File_ == null or Provider == null or Intent == null:
		return false
	var uri = Provider.getUriForFile(activity, activity.getPackageName() + ".fileprovider", File_.File(file))
	if uri == null or java.get_exception() != null:
		return false
	var intent = Intent.Intent()
	intent.setAction("android.intent.action.VIEW")
	intent.setDataAndType(uri, "application/vnd.android.package-archive")
	intent.setFlags(0x10000000 | 1)   # FLAG_ACTIVITY_NEW_TASK, FLAG_GRANT_READ_URI_PERMISSION
	activity.startActivity(intent)
	return java.get_exception() == null

## The kampung in play is written down first; true also when there is none to write.
func _saved() -> bool:
	var g: Game = main.get("game")
	if g == null or Game.SAVE_OFF or not g.settled or (g.run != null and g.run.over != ""):
		return true
	g.save_game()
	return not g._save_failed

## Windows lets a running program be renamed, though not written over. So: the old one steps aside, the new one takes
## its name and is started. All in one go, because from the first step on the game's own files are no longer where the
## engine looks for them. "" when the new one runs; otherwise everything is as it was, but for "stuck": then `stuck`
## says which file is the old program now.
static func change_over(build := 0) -> String:
	var exe := target()
	var next := exe + ".next"
	if not FileAccess.file_exists(exe + ".new"):
		return "folder"
	DirAccess.remove_absolute(next)
	if not _rename(exe + ".new", next):   # nobody holds the new one (a virus guard may): tried before the old one is touched
		return "folder"
	if OS.get_name() != "Windows":   # (the checks run on Linux, where a program must be marked as one)
		FileAccess.set_unix_permissions(next, 0x1ed)
	var had := FileAccess.file_exists(exe)
	var aside := exe + ".was"
	if is_old():
		_remember("old", {"to": build})
	else:
		aside = exe.get_base_dir().path_join(_old_name())
		if not _remember("old", {"name": aside.get_file(), "of": exe.get_file(), "to": build}):
			return "folder"
	if FileAccess.file_exists(aside) and DirAccess.remove_absolute(aside) != OK:   # (one old copy is enough; this one is still open)
		return "window"
	if had and not _rename(exe, aside):
		return "folder"
	if not _rename(next, exe):
		return _back(aside, exe, had, "folder")
	var args := PackedStringArray()
	if test_arg("update-pass") != "":
		args = PackedStringArray(test_arg("update-pass").split(" "))
	var pid := OS.create_process(exe, args)
	var runs := pid > 0
	for k in 15:   # one that Windows or a virus guard will not have is gone at once
		if not runs:
			break
		OS.delay_msec(100)
		runs = OS.is_process_running(pid)
	if not runs:
		return _back(aside, exe, had, "start")
	if is_old():
		DirAccess.remove_absolute(aside)
	return ""

## Puts the program that stepped aside back under its name, and says what went wrong: `what`, or "stuck" when even that
## could not be done in a quarter of a minute (a virus guard may look at a file for a while).
static func _back(aside: String, exe: String, had: bool, what: String) -> String:
	for k in 150:
		if FileAccess.file_exists(exe) and DirAccess.remove_absolute(exe) != OK:
			DirAccess.rename_absolute(exe, exe + ".next")
		if not had and not FileAccess.file_exists(exe):
			return what
		if had and not FileAccess.file_exists(exe) and DirAccess.rename_absolute(aside, exe) == OK:
			return what
		OS.delay_msec(100)
	stuck = program().get_file() if is_old() else aside.get_file()
	return "stuck"

## (Something may just be reading the file, a virus guard for one, or the game itself: try for two seconds.)
static func _rename(from: String, to: String) -> bool:
	for k in 20:
		if DirAccess.rename_absolute(from, to) == OK:
			return true
		OS.delay_msec(100)
	return false

## What an update leaves behind: downloads of builds that are not newer than this one, and the old program once this
## one has been opened twice. Never while another window of the game may be using them: then it is tried again later.
func tidy() -> void:
	if way() == "" or stuck != "":
		return
	if way() == "exe" and other_window():
		_tidy = 30000
		return
	if way() == "exe" and not state in ["testing", "ready", "starting"]:
		var exe := target()
		if FileAccess.file_exists(exe + ".was") and not FileAccess.file_exists(exe):   # (stopped half way)
			DirAccess.rename_absolute(exe + ".was", exe)
		for end: String in [".was", ".new", ".next"]:
			if FileAccess.file_exists(exe + end):
				DirAccess.remove_absolute(exe + end)
		var old := exe.get_base_dir().path_join(str(_recall("old", "name", "")))
		if not is_old() and str(_recall("old", "of", "")) == exe.get_file() and _starts() >= 2 and FileAccess.file_exists(old):
			DirAccess.remove_absolute(old)
	var dir := DirAccess.open(DIR)
	if dir == null or state in ["getting", "testing"]:
		return
	for f in dir.get_files():
		if f.ends_with(".part") or int(f.get_slice("-", 0)) <= mine():
			dir.remove(f)

# ---------- the old program ----------

## The old program stays in the folder under a name that opens with a double click, "Kampung Malaysia (old).exe", until
## the new one has been opened a second time and has shown its title: a new one that dies after some seconds, or is
## taken away by a virus guard, or was not yet on the disk when the power went, must not leave the player without a
## game. update.cfg remembers which file that is ([old] name, of, to), so that a file of the player's own is never
## taken for it; and how often this build has been opened ([started] number, times).

static var stuck := ""      ## the old program could not get its name back: the file it is now

static func _recall(section: String, key: String, def: Variant) -> Variant:
	var cf := ConfigFile.new()
	return cf.get_value(section, key, def) if cf.load(MEMORY) == OK else def

static func _remember(section: String, what: Dictionary) -> bool:
	var cf := ConfigFile.new()
	cf.load(MEMORY)
	for k: String in what:
		cf.set_value(section, k, what[k])
	return cf.save(MEMORY) == OK

## Is this the old program, opened again by the player?
static func is_old() -> bool:
	var n := str(_recall("old", "name", ""))
	return n != "" and n.to_lower() == program().get_file().to_lower() and _recall("old", "of", n) != n

## The program that is replaced: this one, or, when this is the old one, the one that came after it.
static func target() -> String:
	return program().get_base_dir().path_join(str(_recall("old", "of", ""))) if is_old() else program()

## "Kampung Malaysia (old).exe". A file of that name that is not ours stays: then "(old 2)" and so on.
static func _old_name() -> String:
	var me := program().get_file()
	var ours := str(_recall("old", "name", "")) if str(_recall("old", "of", "")) == me else ""
	var end := "" if me.get_extension() == "" else "." + me.get_extension()
	for k in range(1, 100):
		var n := "%s (old%s)%s" % [me.trim_suffix(end), "" if k == 1 else " %d" % k, end]
		if n == ours or not FileAccess.file_exists(program().get_base_dir().path_join(n)):
			return n
	return me + ".old"

## How often this build has been opened and has come as far as the title.
static func _starts() -> int:
	return int(_recall("started", "times", 0)) if int(_recall("started", "number", 0)) == mine() else 0

var _counted := false
func _count() -> void:
	var ui = main.get("ui") if is_instance_valid(main) else null
	if ui == null or not is_instance_valid(ui) or (ui.title == null and main.get("playing") != true):
		return
	_counted = true
	_remember("started", {"number": mine(), "times": _starts() + 1})

# ---------- a second window ----------

## Every open window of the Windows game leaves a sign of life here, a file with its process number, the folder of its
## program and the time. The engine goes on reading from the program's file for as long as the game runs, so a program
## that another window uses must not be exchanged or deleted.
const OPEN := "user://open"
const BEAT := 4000           # msec between two signs
const SILENT := 20.0         # seconds after which a window is taken for closed (or crashed)

var _beat := 0

func _sign() -> void:
	DirAccess.make_dir_recursive_absolute(OPEN)
	var f := FileAccess.open("%s/%d" % [OPEN, OS.get_process_id()], FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"folder": program().get_base_dir().to_lower(), "time": Time.get_unix_time_from_system()}))

static func other_window() -> bool:
	for f in DirAccess.get_files_at(OPEN):
		if f == str(OS.get_process_id()):
			continue
		var j := JSON.new()
		var good := j.parse(FileAccess.get_file_as_string(OPEN + "/" + f)) == OK and j.data is Dictionary
		if good and absf(Time.get_unix_time_from_system() - float(j.data.get("time", 0.0))) < SILENT:
			if str(j.data.get("folder", "")) == program().get_base_dir().to_lower():
				return true
		elif Time.get_unix_time_from_system() - FileAccess.get_modified_time(OPEN + "/" + f) > SILENT:
			DirAccess.remove_absolute(OPEN + "/" + f)
	return false
