extends SceneTree
## A kampung must not get lost: damaged files, full disks, starting over, two devices on one code.
## Boots the real game again and again, against the Worker in cloud/ running on this computer.
##   node cloud/test/server.mjs 8799 &
##   XDG_DATA_HOME="$(mktemp -d)" godot --headless --path game --script ../tools/test_saves.gd
## It writes and deletes the save file, so it stops unless user:// is empty.

const SERVER := "http://127.0.0.1:8799"
const CODE_FILE := "user://cloud.cfg"
var failures := 0
var main: Node

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		failures += 1

func _boot() -> void:
	await process_frame   # (out of the answer of a request, if that is where this runs)
	if main != null:
		main.queue_free()
		await process_frame
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	while main.ui == null or main.moments == null or main.rig.target.x == 0.0:
		await process_frame
	main.cloud.set_server(SERVER)
	await process_frame

func _put(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()

func _text(path: String) -> String:
	return FileAccess.get_file_as_string(path)

func _wipe() -> void:
	for p: String in [SaveFile.PATH, SaveFile.BACKUP, SaveFile.FRESH, SaveFile.ASIDE, SaveFile.ASIDE_BACKUP, CODE_FILE]:
		if FileAccess.file_exists(p):
			DirAccess.open("user://").remove(p)

func _push(over := false) -> Array:
	main.cloud.push(main.game.save_game(), over)
	return await main.cloud.saved

## What the server has for a code.
func _there(code: String) -> Dictionary:
	return JSON.parse_string(await _ask("/api/save/" + code))["data"]

func _ask(path: String) -> String:
	var h := HTTPRequest.new()
	root.add_child(h)
	h.request(SERVER + path)
	var r: Array = await h.request_completed
	h.queue_free()
	return (r[3] as PackedByteArray).get_string_from_utf8()

## A kampung of its own look: gold tells it from another.
func _found(gold: float) -> void:
	main.found(0)
	main.game.res["emas"] = gold

func _gold() -> int:
	return int(main.game.res["emas"])

func _run() -> void:
	if SaveFile.exists() or FileAccess.file_exists(CODE_FILE):
		push_error("user:// is not empty: set XDG_DATA_HOME to an empty folder")
		quit(1)
		return
	for part: Callable in [_files, _half_way, _no_room, _cloud]:
		var whole = await part.call()
		_check(whole == true, "every check of this part was made")   # a script error would leave it early, without a word
	print("Save checks finished with %d failures" % failures)
	quit(1 if failures else 0)

func _files() -> bool:
	print("damaged files")
	await _boot()
	_check(not main.game.settled and SaveFile.trouble == "", "a new player: nothing to load, no alarm")
	_found(1111.0)
	main.game.save_game()
	main.game.res["emas"] = 2222.0
	main.game.save_game()
	var good := _text(SaveFile.PATH)
	var before := _text(SaveFile.BACKUP)
	_check(good != before and int(JSON.parse_string(before)["res"]["emas"]) == 1111, "the save before is kept as the backup")
	await _boot()
	_check(main.game.settled and _gold() >= 2222 and SaveFile.trouble == "", "loads as before")
	var d: Dictionary = JSON.parse_string(good)
	d.erase("heroes")
	for bad: Array in [["cut short", good.left(good.length() / 2)], ["empty", ""], ["a part missing", JSON.stringify(d)]]:
		_wipe()
		_put(SaveFile.PATH, bad[1])
		_put(SaveFile.BACKUP, before)
		await _boot()
		_check(main.game.settled and _gold() >= 1111 and _gold() < 2222 and SaveFile.trouble == "backup", "%s: the backup is loaded" % bad[0])
		_check(_text(SaveFile.ASIDE) == bad[1], "%s: the damaged file is put aside" % bad[0])
		main.game.save_game()
		_check(SaveFile.sound(SaveFile.read(SaveFile.PATH)) and _text(SaveFile.BACKUP) == before, "%s: saves go on, the good backup stays" % bad[0])
	_wipe()
	_put(SaveFile.BACKUP, before)
	await _boot()
	_check(main.game.settled and SaveFile.trouble == "", "stopped between the two renames: the backup, without alarm")
	_wipe()
	_put(SaveFile.PATH, "{")
	await _boot()
	_check(not main.game.settled and SaveFile.trouble == "damaged" and _text(SaveFile.ASIDE) == "{", "nothing to fall back on: says so, keeps the file")
	_wipe()
	return true

## Damage that only shows while loading.
func _half_way() -> bool:
	print("a save that stops half way (script errors are expected here)")
	await _boot()
	_found(1111.0)
	main.game.save_game()
	var good := _text(SaveFile.PATH)
	var d: Dictionary = JSON.parse_string(good)
	(d["blds"] as Array).append(["rumah", 1, null, [], 0, 0])
	_wipe()
	_put(SaveFile.PATH, JSON.stringify(d))
	_put(SaveFile.BACKUP, good)
	await _boot()
	_check(main.game.settled and SaveFile.trouble == "backup" and main.game.blds.size() == 2 and not main.game.loading, "the backup is loaded, nothing stands twice")
	_wipe()
	_put(SaveFile.PATH, JSON.stringify(d))
	await _boot()
	_check(not main.game.settled and SaveFile.trouble == "damaged" and main.game.blds.size() == 2 and not main.game.loading, "without a backup: a clean new land")
	_wipe()
	return true

func _no_room() -> bool:
	print("a save that cannot be written")
	await _boot()
	_found(1111.0)
	main.game.save_game()
	var good := _text(SaveFile.PATH)
	DirAccess.open("user://").make_dir("kampung.new.json")   # a folder in the way: the new file cannot be opened
	var said: Array = []
	main.game.toast.connect(func(t: String, _k: int) -> void: said.append(t))
	main.game.res["emas"] = 2222.0
	main.game.save_game()
	main.game.save_game()
	_check(_text(SaveFile.PATH) == good, "the old save is untouched")
	_check(said.count(L.t("save_failed")) == 1, "the player is told, once")
	DirAccess.open("user://").remove("kampung.new.json")
	main.game.save_game()
	_check(_text(SaveFile.PATH) != good, "saves again when it can")
	_wipe()
	return true

func _cloud() -> bool:
	print("cloud")
	await _boot()
	_found(1111.0)
	_check((await _push())[0] and main.cloud.code != "" and main.cloud.rev == 1, "a code for the first save")
	var first: String = main.cloud.code
	_check((await _push())[0] and main.cloud.rev == 2, "saved again")
	# the answer gets lost on the way
	await _ask("/test/lose")
	_check((await _push())[2] == "offline", "an answer that got lost")
	main.game.res["emas"] = 1212.0
	var r: Array = await _push()
	_check(r[0] and not main.cloud.newer and main.cloud.rev == 4, "...is not taken for another device")
	_check(int((await _there(first))["res"]["emas"]) == 1212, "...and the newest save is there")
	# damaged file, no backup
	_put(SaveFile.PATH, "{")
	DirAccess.open("user://").remove(SaveFile.BACKUP.get_file())
	await _boot()
	_check(main.cloud.code == "" and main.cloud.old == [first], "damaged: the code is retired")
	_found(5.0)
	r = await _push()
	_check(r[0] and main.cloud.code != first and int((await _there(first))["res"]["emas"]) == 1212, "the new kampung does not touch the old one in the cloud")
	var second: String = main.cloud.code
	# back to the old one
	main.cloud.pull(first)
	r = await main.cloud.loaded
	_check(r[0] and main.cloud.code == second, "fetched, not yet this device's own")
	var got := JSON.stringify(r[1])
	DirAccess.open("user://").make_dir("kampung.new.json")
	_check(not main.adopt_save(got) and main.cloud.code == second and not Game.SAVE_OFF, "it cannot be written: this kampung keeps its code")
	DirAccess.open("user://").remove("kampung.new.json")
	_put(SaveFile.PATH, got)   # (as adopt_save leaves things, without its restart of the scene)
	_put(SaveFile.BACKUP, got)
	main.cloud.retire()
	main.cloud.keep()
	await _boot()
	_check(main.game.settled and _gold() >= 1212 and main.cloud.code == first and main.cloud.old == [second] and main.cloud.rev == 4, "the old kampung is back under its own code")
	# another device saves the same kampung
	var other := Cloud.new()
	root.add_child(other)
	other.set_server(SERVER)
	other.pull(first)
	r = await other.loaded
	other.code = first
	other.rev = 4
	(r[1] as Dictionary)["res"]["emas"] = 7777.0
	r[1]["time"] = float(r[1]["time"]) + 60.0
	other.push(JSON.stringify(r[1]))
	_check((await other.saved)[0], "another device saves")
	other.queue_free()
	main.cloud._store()   # (both write the same settings file here)
	r = await _push()
	_check(not r[0] and r[2] == "newer" and main.cloud.newer, "this device is refused")
	_check(int((await _there(first))["res"]["emas"]) == 7777, "the other device's kampung is untouched")
	await _boot()
	_check(main.cloud.newer, "still so after a restart")
	main.playing = true
	var asked: int = JSON.parse_string(await _ask("/test/log")).size()
	main._cloud_t = 1000.0
	main._cloud_tick(1.0)
	_check(JSON.parse_string(await _ask("/test/log")).size() == asked and not main.cloud.busy, "nothing is sent by itself")
	r = await _push(true)
	_check(r[0] and not main.cloud.newer and int((await _there(first))["res"]["emas"]) < 7777, "the player keeps this one")
	# starting over
	_found(9.0)
	_check(main.cloud.code == "" and main.cloud.old == [first, second], "starting over leaves the old kampung in the cloud")
	_check(not SaveFile.exists(), "...and no backup of it here to come back by mistake")
	_wipe()
	return true
