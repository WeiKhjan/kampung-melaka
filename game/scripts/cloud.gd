class_name Cloud
extends Node
## Cloud saves. The kampung is kept on the game's server under a 12-letter "kampung code" — no account, no
## personal data. Whoever has the code can load that kampung on another phone or browser and save over it.
## The server is the Worker in /cloud (POST /api/save, PUT and GET /api/save/<code>).

signal saved(ok: bool, code: String, err: String)       ## after push(): the code the save now lives under
signal loaded(ok: bool, data: Dictionary, err: String)  ## after pull(): the save, as game.gd wrote it

## The server's address for the phone and desktop apps and for web builds hosted elsewhere (the Worker in /cloud).
## Empty: a browser build uses the address it was loaded from; the apps have no cloud saves.
## A browser build served by this server, by a workers.dev address or from this computer keeps talking to where it came from.
## Runs from the editor and runs with test switches never use it, so that checks cannot write to the players' server.
const HOST := "https://kampung-malaysia.aitomate.it.com"
const FILE := "user://cloud.cfg"
const LETTERS := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"

var code := ""          ## this kampung's code ("" until the first cloud save)
var last_sync := 0      ## unix time of the last successful save or load
var busy := false
var _base := ""
var _http: HTTPRequest
var _what := ""

func _ready() -> void:
	_http = HTTPRequest.new()
	_http.timeout = 20.0
	add_child(_http)
	_http.request_completed.connect(_done)
	var cf := ConfigFile.new()
	if cf.load(FILE) == OK:
		code = tidy(str(cf.get_value("cloud", "code", "")))
		last_sync = int(cf.get_value("cloud", "time", 0))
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

static func valid(s: String) -> bool:
	return tidy(s).length() == 12

## The code as shown to the player: ABCD-EFGH-JKLM.
static func pretty(s: String) -> String:
	var c := tidy(s)
	return "%s-%s-%s" % [c.substr(0, 4), c.substr(4, 4), c.substr(8, 4)] if c.length() == 12 else c

## Sends the save (the JSON text game.gd writes). The first time, the server hands out this kampung's code.
func push(text: String) -> void:
	if busy or not available():
		saved.emit.call_deferred(false, code, "busy" if busy else "no_server")   # deferred, so callers can always await the answer
		return
	_what = "push"
	var url := _base + "/api/save" + ("/" + code if code != "" else "")
	_send(url, HTTPClient.METHOD_PUT if code != "" else HTTPClient.METHOD_POST, text)

## Fetches the kampung saved under a code. On success that code becomes this device's code.
func pull(from: String) -> void:
	var c := tidy(from)
	if busy or not available() or c.length() != 12:
		loaded.emit.call_deferred(false, {}, "busy" if busy else ("no_server" if not available() else "bad_code"))
		return
	_what = "pull:" + c
	_send(_base + "/api/save/" + c, HTTPClient.METHOD_GET, "")

## Forgets the code on this device (the save stays on the server).
func forget() -> void:
	code = ""
	_remember()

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
		if _what == "push" and e == "no_such_code":   # the server no longer knows our code: start afresh next time
			code = ""
			_remember()
		_fail(e)
		return
	if _what == "push":
		code = tidy(str(d.get("code", code)))
		_remember()
		saved.emit(true, code, "")
	else:
		var data = d.get("data", null)
		if typeof(data) != TYPE_DICTIONARY:
			_fail("server")
			return
		code = _what.substr(5)
		_remember()
		loaded.emit(true, data, "")

func _remember() -> void:
	last_sync = int(Time.get_unix_time_from_system())
	var cf := ConfigFile.new()
	cf.set_value("cloud", "code", code)
	cf.set_value("cloud", "time", last_sync)
	cf.save(FILE)
