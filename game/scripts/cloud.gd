class_name Cloud
extends Node
## Cloud saves. The kampung is kept on the game's server under a 12-letter "kampung code" — no account, no
## personal data. Whoever has the code can load that kampung on another phone or browser and save over it.
## The server is the Worker in /cloud (POST /api/save, PUT and GET /api/save/<code>).
##
## A code belongs to one kampung. When this device begins another one, the code is retired (old): the cloud copy stays as it
## was and can still be loaded. The server counts the saves of a kampung (rev); a device that has not seen the
## newest one is refused ("newer") and the player chooses which to keep.

signal saved(ok: bool, code: String, err: String)       ## after push(): the code the save now lives under
signal loaded(ok: bool, data: Dictionary, err: String)  ## after pull(): the save, as game.gd wrote it
signal board_posted(ok: bool, d: Dictionary, err: String)   ## after board_post(): {id, key, score, rank, of}
signal board_listed(ok: bool, top: Array, of: int, err: String)   ## after board_top(): [{id, name, score, parts, updated, shot}]
signal board_pic(id: int, tex: Texture2D)                   ## after board_shot(): the kampung's picture (null: none)

## The server's address for the phone and desktop apps and for web builds hosted elsewhere (the Worker in /cloud).
## Empty: a browser build uses the address it was loaded from; the apps have no cloud saves.
## A browser build served by this server, by a workers.dev address or from this computer keeps talking to where it came from.
## Runs from the editor and runs with test switches never use it, so that checks cannot write to the players' server.
const HOST := "https://kampung-malaysia.aitomate.it.com"
const FILE := "user://cloud.cfg"
## Where the maker can be reached: about an entry on the scoreboard, or to have something deleted.
const CONTACT := "https://weikhjan.aitomate.it.com/#contact"
const LETTERS := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"

var code := ""          ## this kampung's code ("" until the first cloud save)
var last_sync := 0      ## unix time of the last successful save or load
var rev := 0            ## the newest cloud save this device has seen (0: not known, a code from before they were counted)
var newer := false      ## another device has saved this kampung since: nothing is sent until the player has chosen
var old: Array = []     ## codes of kampungs this device had before, newest first
var busy := false
var board_key := ""     ## the scoreboard: this kampung's entry is ours to renew with this key
var board_id := 0       ## ... and this is its number on the board (0: never posted)
var board_rank := 0
var board_score := 0
var hidden: Array = []  ## entries of the board this player does not want to see again
var _base := ""
var _http: HTTPRequest
var _what := ""
var _text := ""         # the save being sent
var _sent: Array = []   # times of the saves sent since the server last answered: one of them may have arrived
var _pulled := {}       # the code and rev of the kampung just fetched, until it is this device's own (keep)
const OLD_MAX := 5

func _ready() -> void:
	_http = HTTPRequest.new()
	_http.timeout = 20.0
	add_child(_http)
	_http.request_completed.connect(_done)
	var cf := ConfigFile.new()
	if cf.load(FILE) == OK:
		code = tidy(str(cf.get_value("cloud", "code", "")))
		last_sync = int(cf.get_value("cloud", "time", 0))
		board_key = tidy(str(cf.get_value("board", "key", "")))
		board_id = int(cf.get_value("board", "id", 0))
		board_rank = int(cf.get_value("board", "rank", 0))
		board_score = int(cf.get_value("board", "score", 0))
		hidden = cf.get_value("board", "hidden", [])
		rev = int(cf.get_value("cloud", "rev", 0))
		newer = bool(cf.get_value("cloud", "newer", false))
		old = cf.get_value("cloud", "old", [])
		_sent = cf.get_value("cloud", "sent", [])
	_base = default_server()

## Where saves go when nothing else is said (see HOST).
static func default_server() -> String:
	if OS.has_feature("web"):
		var o = JavaScriptBridge.eval("location.protocol.indexOf('http') === 0 ? location.origin : ''", true)
		var here := str(o) if o != null else ""
		return here if HOST == "" or own_server(here) else HOST
	if OS.has_feature("editor") or not OS.get_cmdline_user_args().is_empty():
		return ""
	return HOST

## True for an address that serves the save API itself: the game's server, a workers.dev address, this computer.
static func own_server(origin: String) -> bool:
	if origin == "":
		return false
	var h := origin.get_slice("://", 1).get_slice("/", 0).get_slice(":", 0).to_lower()
	return origin.trim_suffix("/") == HOST or h == "localhost" or h == "127.0.0.1" or h.ends_with(".workers.dev")

## True when there is a server to talk to.
func available() -> bool:
	return _base != ""

## For tests and for pointing the apps at a server at run time.
func set_server(url: String) -> void:
	_base = url.trim_suffix("/")

## Letters only, upper case: what the server wants. Accepts codes typed with spaces, dashes or lower case.
static func tidy(s: String) -> String:
	var out := ""
	for ch in s.to_upper():
		if LETTERS.contains(ch):
			out += ch
	return out

## The code as shown to the player: ABCD-EFGH-JKLM.
static func pretty(s: String) -> String:
	var c := tidy(s)
	return "%s-%s-%s" % [c.substr(0, 4), c.substr(4, 4), c.substr(8, 4)] if c.length() == 12 else c

## Sends the save (the JSON text game.gd writes). The first time, the server hands out this kampung's code.
## over: the player wants this one kept, whatever another device has saved.
func push(text: String, over := false) -> void:
	if busy or not available():
		saved.emit.call_deferred(false, code, "busy" if busy else "no_server")   # deferred, so callers can always await the answer
		return
	_what = "push"
	_text = text
	if code == "":
		_send(_base + "/api/save", HTTPClient.METHOD_POST, text)
		return
	_sent.append(stamp(text))
	_sent = _sent.slice(-20)
	_store()
	_send(_base + "/api/save/" + code + ("?rev=%d" % rev if rev > 0 and not over else ""), HTTPClient.METHOD_PUT, text)

## When a save was made: tells the saves of a kampung apart.
static func stamp(text: String) -> float:
	var d = JSON.parse_string(text)
	return float(d.get("time", 0.0)) if typeof(d) == TYPE_DICTIONARY else 0.0

## Fetches the kampung saved under a code. The code becomes this device's own once the kampung is in place here (keep).
func pull(from: String) -> void:
	var c := tidy(from)
	if busy or not available() or c.length() != 12:
		loaded.emit.call_deferred(false, {}, "busy" if busy else ("no_server" if not available() else "bad_code"))
		return
	_what = "pull:" + c
	_send(_base + "/api/save/" + c, HTTPClient.METHOD_GET, "")

## This device leaves the kampung its code belongs to: nothing more is sent there. The code is remembered in old.
func retire() -> void:
	_let_go()
	if code == "":
		return
	old.erase(code)
	old.push_front(code)
	old = old.slice(0, OLD_MAX)
	code = ""
	rev = 0
	newer = false
	_sent = []
	_store()

## A save on its way belongs to the kampung that is being left: its answer (a code, a number) must not be taken for the
## next one's. Whether it arrived is found out when that kampung is saved again (_sent goes along with it).
func _let_go() -> void:
	if not busy or _what != "push":
		return
	_http.cancel_request()
	busy = false
	saved.emit(false, code, "left")   # (whoever waits for the answer has it now, before anything else is sent)

## What this device knows of its kampung's place in the cloud: [code, rev, newer, saves sent without an answer]. It goes
## wherever the kampung goes (Shelf).
func mine() -> Array:
	return [code, rev, newer, _sent.duplicate()]

## The code goes away with a kampung that is put among the player's others (Shelf): what mine() says of it. Unlike
## retire() it is not listed with the old ones, for the kampung itself is still on this device.
func leave() -> Array:
	_let_go()
	var was := mine()
	code = ""
	rev = 0
	newer = false
	_sent = []
	_store()
	return was

## A kampung that was deleted here is still in the cloud under this code, and is listed with the old ones.
func remember(c: String) -> void:
	c = tidy(c)
	if c.length() != 12 or c == code:
		return
	old.erase(c)
	old.push_front(c)
	old = old.slice(0, OLD_MAX)
	_store()

## Takes a code up again: after retire() or leave(), when the other kampung could not be put in place, or for a
## kampung that comes back from among the others.
func resume(was: Array) -> void:
	code = was[0]
	rev = was[1]
	newer = was[2]
	_sent = (was[3] as Array).duplicate() if was.size() > 3 else []
	old.erase(code)
	_store()

## The kampung just fetched is now the one on this device.
func keep() -> void:
	if _pulled.is_empty():
		return
	code = _pulled["code"]
	rev = _pulled["rev"]
	_pulled = {}
	old.erase(code)
	_synced()

func _send(url: String, method: int, body: String) -> void:
	busy = true
	var err := _http.request(url, ["content-type: application/json"], method, body)
	if err != OK:
		busy = false
		_fail.call_deferred("offline")

func _fail(err: String) -> void:
	if _what == "push":
		saved.emit(false, code, err)
	else:
		loaded.emit(false, {}, err)

func _done(result: int, status: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	busy = false
	if result != HTTPRequest.RESULT_SUCCESS:
		_fail("offline")
		return
	var d = JSON.parse_string(body.get_string_from_utf8())
	if typeof(d) != TYPE_DICTIONARY:
		_fail("server")
		return
	if status < 200 or status >= 300:
		var e := str(d.get("error", "server"))
		if _what == "push" and e == "newer":
			var made = d.get("time")
			for t in _sent:
				if made is float and absf(float(t) - made) < 0.0005:   # our own save: it arrived, the answer did not
					rev = int(d.get("rev", 0))
					push(_text)
					return
			newer = true
			_store()
		if _what == "push" and e == "no_such_code":   # the server no longer knows our code: start afresh next time
			code = ""
			rev = 0
			_sent = []
			_store()
		_fail(e)
		return
	if _what == "push":
		code = tidy(str(d.get("code", code)))
		rev = int(d.get("rev", 0))
		newer = false
		_sent = []
		_synced()
		saved.emit(true, code, "")
	else:
		var data = d.get("data", null)
		if not SaveFile.sound(data):
			_fail("server")
			return
		_pulled = {"code": _what.substr(5), "rev": int(d.get("rev", 0))}
		loaded.emit(true, data, "")

func _synced() -> void:
	last_sync = int(Time.get_unix_time_from_system())
	_store()

func _store() -> void:
	var cf := ConfigFile.new()
	cf.set_value("cloud", "code", code)
	cf.set_value("cloud", "time", last_sync)
	cf.set_value("board", "key", board_key)
	cf.set_value("board", "id", board_id)
	cf.set_value("board", "rank", board_rank)
	cf.set_value("board", "score", board_score)
	cf.set_value("board", "hidden", hidden)
	cf.set_value("cloud", "rev", rev)
	cf.set_value("cloud", "newer", newer)
	cf.set_value("cloud", "old", old)
	cf.set_value("cloud", "sent", _sent)
	cf.save(FILE)

# ---------- the scoreboard ----------
# Every kampung that was posted, across all players: its name, its score with the breakdown, and a picture.
# No account: the server hands this device a key with the first post, and with it the entry can be renewed.

## One request of its own (the board does not wait for a save in progress). done(ok, status, body).
func _ask(url: String, method: int, body: String, done: Callable) -> void:
	var h := HTTPRequest.new()
	h.timeout = 25.0
	add_child(h)
	h.request_completed.connect(func(result: int, status: int, _hd: PackedStringArray, bytes: PackedByteArray) -> void:
		h.queue_free()
		done.call(result == HTTPRequest.RESULT_SUCCESS and status >= 200 and status < 300, status, bytes))
	if h.request(url, ["content-type: application/json"], method, body) != OK:
		h.queue_free()
		done.call_deferred(false, 0, PackedByteArray())

static func _err(bytes: PackedByteArray, status: int) -> String:
	var d = JSON.parse_string(bytes.get_string_from_utf8()) if not bytes.is_empty() else null
	return str(d.get("error", "server")) if typeof(d) == TYPE_DICTIONARY else ("offline" if status == 0 else "server")

## Posts this kampung (or renews its entry): the name, the score breakdown {row: [value, points]} and a small JPEG.
func board_post(name: String, parts: Dictionary, jpg: PackedByteArray) -> void:
	if not available():
		board_posted.emit.call_deferred(false, {}, "no_server")
		return
	var body := {"name": name, "parts": parts}
	if board_key != "":
		body["key"] = board_key
	if not jpg.is_empty():
		body["shot"] = Marshalls.raw_to_base64(jpg)
	_ask(_base + "/api/board", HTTPClient.METHOD_POST, JSON.stringify(body), func(ok: bool, status: int, bytes: PackedByteArray) -> void:
		var d = JSON.parse_string(bytes.get_string_from_utf8()) if ok else null
		if typeof(d) != TYPE_DICTIONARY:
			board_posted.emit(false, {}, _err(bytes, status))
			return
		board_key = str(d.get("key", board_key))
		board_id = int(d.get("id", 0))
		board_rank = int(d.get("rank", 0))
		board_score = int(d.get("score", 0))
		_store()
		board_posted.emit(true, d, ""))

## The player does not want to see this one again (on this device).
func hide_entry(id: int) -> void:
	if id > 0 and not hidden.has(id):
		hidden.append(id)
		hidden = hidden.slice(-200)
		_store()

func board_top(n := 50) -> void:
	if not available():
		board_listed.emit.call_deferred(false, [], 0, "no_server")
		return
	_ask(_base + "/api/board?n=%d" % n, HTTPClient.METHOD_GET, "", func(ok: bool, status: int, bytes: PackedByteArray) -> void:
		var d = JSON.parse_string(bytes.get_string_from_utf8()) if ok else null
		if typeof(d) != TYPE_DICTIONARY or typeof(d.get("top")) != TYPE_ARRAY:
			board_listed.emit(false, [], 0, _err(bytes, status))
			return
		board_listed.emit(true, d["top"], int(d.get("of", 0)), ""))

func board_shot(id: int) -> void:
	if not available():
		board_pic.emit.call_deferred(id, null)
		return
	_ask(_base + "/api/board/%d/shot" % id, HTTPClient.METHOD_GET, "", func(ok: bool, _status: int, bytes: PackedByteArray) -> void:
		var img := Image.new()
		if not ok or img.load_jpg_from_buffer(bytes) != OK:
			board_pic.emit(id, null)
			return
		board_pic.emit(id, ImageTexture.create_from_image(img)))
