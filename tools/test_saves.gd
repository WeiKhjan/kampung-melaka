extends SceneTree
## A kampung must not get lost: damaged files, full disks, starting over, two devices on one code, and going from
## one of the player's kampungs to another (Shelf).
## Boots the real game again and again, against the Worker in cloud/ running on this computer.
##   node cloud/test/server.mjs 8799 &
##   XDG_DATA_HOME="$(mktemp -d)" godot --headless --path game --script ../tools/test_saves.gd
## It writes and deletes the save file, so it stops unless user:// is empty.

var SERVER := "http://127.0.0.1:" + (OS.get_environment("SAVES_PORT") if OS.get_environment("SAVES_PORT") != "" else "8799")   # (another port: when something else has that one)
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
	for p: String in [SaveFile.PATH, SaveFile.BACKUP, SaveFile.FRESH, SaveFile.ASIDE, SaveFile.ASIDE_BACKUP, CODE_FILE, "user://run.json", "user://run.bak.json", "user://run.damaged.json", "user://run.damaged.bak.json"]:
		if FileAccess.file_exists(p):
			DirAccess.open("user://").remove(p)
	for id: String in Shelf.ids():
		Shelf.remove(id)
	var kept := DirAccess.open(Shelf.DIR)
	if kept != null:
		for f: String in kept.get_files():
			kept.remove(f)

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
	if SaveFile.exists() or FileAccess.file_exists(CODE_FILE) or Shelf.count() > 0:
		push_error("user:// is not empty: set XDG_DATA_HOME to an empty folder")
		quit(1)
		return
	for part: Callable in [_files, _half_way, _no_room, _cloud, _on_the_way, _run_damaged, _paused, _shelf, _asked]:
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
	main.game.train_t = 11.0   # (a warrior who is paid for is learning just now)
	main.game.save_game()
	var good := _text(SaveFile.PATH)
	var before := _text(SaveFile.BACKUP)
	_check(good != before and int(JSON.parse_string(before)["res"]["emas"]) == 1111, "the save before is kept as the backup")
	await _boot()
	_check(main.game.settled and _gold() >= 2222 and SaveFile.trouble == "", "loads as before")
	_check(main.game.train_t > 5.0 and main.game.train_t <= 11.0, "whoever was training for a warrior goes on with it")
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
	var main_rev: int = main.cloud.rev
	# a new kampung
	_found(9.0)
	var waits: Array = Shelf.list()
	_check(main.cloud.code == "" and main.cloud.old == [second], "a new kampung has no code yet")
	_check(waits.size() == 1 and waits[0]["code"] == first and waits[0]["rev"] == main_rev, "the one before waits with its code")
	_check(not SaveFile.exists(), "...and no backup of it in the new one's place to come back by mistake")
	_wipe()
	return true

## The answer to a save comes after the player has left that kampung for a new one; and the game stopped half way there.
func _on_the_way() -> bool:
	print("a kampung left while it is on its way to the cloud")
	await _boot()
	_found(1111.0)
	_check((await _push())[0], "the first has a code")
	var first: String = main.cloud.code
	main.cloud.push(main.game.save_game())
	_found(5.0)   # (no answer yet)
	while main.cloud.busy:
		await process_frame
	_check(main.cloud.code == "", "the new kampung does not take the code of the old one")
	_check((await _push())[0] and main.cloud.code != first and int((await _there(first))["res"]["emas"]) >= 1111, "...nor its place in the cloud")
	_check(main.open_kampung(Shelf.list()[0]["id"]), "back to the first")
	await _again()
	_check(main.cloud.code == first and (await _push())[0] and not main.cloud.newer, "whose own save is not taken for another device's")
	# the very first save of a kampung, and the same
	_wipe()
	await _boot()
	_found(1111.0)
	main.cloud.push(main.game.save_game())
	_found(5.0)
	while main.cloud.busy:
		await process_frame
	_check(main.cloud.code == "", "a code that comes too late is not given to the new kampung")
	# stopped on the way to a new kampung: the old one is among the others with its code, and still in its file
	_wipe()
	await _boot()
	_found(1111.0)
	_check((await _push())[0], "a kampung with a code")
	first = main.cloud.code
	_check(main.put_away() != "" and main.cloud.code == "", "put among the others")
	await _boot()
	_check(main.game.settled and _gold() >= 1111 and Shelf.count() == 0, "stopped there: it is loaded, once")
	_check(main.cloud.code == first and main.cloud.rev == 1, "...and has its code still")
	# one from the cloud, and the one that is here cannot be kept: nothing may be lost
	var there := JSON.stringify(await _there(first)).replace(main.game.kid, "another")
	_put(Shelf.DIR + "x", "")
	DirAccess.open("user://").remove("kampungs")
	DirAccess.open("user://").rename("kampungsx", "kampungs")   # a file in the way of the folder
	var here: String = main.game.kid
	_check(not main.adopt_save(there) and SaveFile.newest()["kid"] == here and main.cloud.code == first and not Game.SAVE_OFF, "no room to keep the one that is here: it is not replaced")
	DirAccess.open("user://").remove("kampungs")
	_wipe()
	return true

## A short run whose save is damaged must not leave the player in between: the own kampung is there, under its code.
func _run_damaged() -> bool:
	print("a short run that cannot be read (script errors are expected here)")
	Game.SAVE_OFF = false
	await _boot()
	_found(1111.0)
	_check((await _push())[0], "a kampung with a code")
	var code: String = main.cloud.code
	var kid: String = main.game.kid
	main.go_run("rimba")
	await _again()
	_check(main.game.run != null and SaveFile.slot == "run", "a short run")
	main.game.save_game()
	var d: Dictionary = SaveFile.newest()
	(d["blds"] as Array).append(["rumah", 1, null, [], 0, 0])
	main.go_home()
	await _again()
	_check(main.game.kid == kid and SaveFile.slot == "", "back home")
	for p: String in ["user://run.json", "user://run.bak.json"]:
		_put(p, JSON.stringify(d))
	main.go_run("")
	await _again()
	for k in 30:
		await process_frame
	if current_scene != main:
		await _again()
	_check(SaveFile.slot == "" and main.game.settled and main.game.kid == kid and main.game.run == null, "it cannot be read: the own kampung is back")
	_check(main.cloud.code == code and Cabaran.unfinished() == "", "...with its code, and the run is gone")
	_wipe()
	return true

## Twenty seconds go by (all but the last one skipped).
func _twenty() -> void:
	main.game._save_t = 19.5
	var from := Time.get_ticks_msec()
	while Time.get_ticks_msec() - from < 1500:
		await process_frame

## The player stops the clock and goes on building: that is kept too.
func _paused() -> bool:
	print("building with the clock stopped")
	await _boot()
	_found(1111.0)
	main.game.save_game()
	main.ui.set_speed(0)
	main.game.res["emas"] = 3333.0
	await _twenty()
	_check(int(SaveFile.newest()["res"]["emas"]) == 3333, "saved after 20 seconds, though the kampung stands still")
	var was := _text(SaveFile.PATH)
	await _twenty()
	_check(_text(SaveFile.PATH) == was, "nothing touched since: nothing is written again")
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.position = Vector2(-50, -50)
	tap.pressed = true
	root.push_input(tap)
	main.game.res["emas"] = 4444.0
	await _twenty()
	_check(int(SaveFile.newest()["res"]["emas"]) == 4444, "saved again after a tap")
	was = _text(SaveFile.PATH)
	main.ui.set_speed(1)
	Loading.busy = true
	await _twenty()
	_check(_text(SaveFile.PATH) == was, "never while a kampung is being put together")
	_look_away()
	_check(_text(SaveFile.PATH) == was, "...nor when the player looks away meanwhile")
	Loading.busy = false
	await process_frame   # (the save that was due)
	was = _text(SaveFile.PATH)
	main.game.res["emas"] = 5555.0
	main.playing = false
	_look_away()
	_check(_text(SaveFile.PATH) == was, "...nor from the title")
	main.playing = true
	await process_frame   # (only then is it looked at again)
	_look_away()
	_check(int(SaveFile.newest()["res"]["emas"]) == 5555 and _text(SaveFile.BACKUP) == was, "the player looks away: saved, and once however often it is said")
	var kept := SaveFile.newest()   # what a browser's page kept, against the save there is
	_check(SaveFile.worth_taking(JSON.stringify(kept)), "a kampung the page kept is taken when it is as new as the save")
	kept["time"] = float(kept["time"]) - 30.0
	_check(not SaveFile.worth_taking(JSON.stringify(kept)) and not SaveFile.worth_taking("") and not SaveFile.worth_taking("{\"v\": 2"), "...and not when it is older, or not whole")
	main.ui.set_speed(1)
	_wipe()
	return true

## All that is said when the window or the page is left, with no frame in between.
func _look_away() -> void:
	for what: int in [Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT, Node.NOTIFICATION_APPLICATION_FOCUS_OUT, Node.NOTIFICATION_APPLICATION_PAUSED]:
		main.notification(what)

## After the game has started itself again (it does on the way to another kampung): the new scene, ready.
func _again() -> void:
	var was := main
	while current_scene == null or not is_instance_valid(current_scene) or current_scene == was:
		await process_frame
	main = current_scene
	while main.ui == null or main.moments == null or main.rig.target.x == 0.0:
		await process_frame
	main.cloud.set_server(SERVER)
	await process_frame
	await process_frame   # (the title goes on into the kampung)

## The button of the list of kampungs that does `what` ("new", "open:<id>", "del:<id>"), below `at`.
func _kp(at: Node, what: String) -> Button:
	var walk: Array = [at]
	while not walk.is_empty():
		var c: Node = walk.pop_back()
		walk.append_array(c.get_children())
		if c is Button and c.has_meta("kp") and c.get_meta("kp") == what and not c.is_queued_for_deletion():
			return c
	return null

## The player's kampungs: a new one keeps the old, each can be gone back to, each can be deleted.
func _shelf() -> bool:
	print("the player's kampungs")
	await _boot()
	_wipe()   # (the game that was just closed wrote its settings once more on the way out)
	await _boot()
	_check(Shelf.count() == 0 and not main.game.settled, "none to begin with")
	_found(1111.0)
	main.game.story.name = "Seri A"
	var a_kid: String = main.game.kid
	_check((await _push())[0], "the first has a code")
	var a_code: String = main.cloud.code
	# a new one
	_check(main.found(1), "a new kampung is begun in another place")
	main.game.res["emas"] = 2222.0
	var b_kid: String = main.game.kid
	var l: Array = Shelf.list()
	_check(l.size() == 1 and l[0]["name"] == "Seri A" and l[0]["site"] == 0 and l[0]["kid"] == a_kid and l[0]["pop"] > 0, "the one before waits, with its name and place")
	_check(l[0]["code"] == a_code and main.cloud.code == "" and not main.cloud.old.has(a_code), "its code went with it")
	_check(Terrain.site_id == 1 and b_kid != a_kid and b_kid != "" and main.game.settled, "the new one is another kampung")
	_check((await _push())[0] and main.cloud.code != a_code, "it gets a code of its own")
	var b_code: String = main.cloud.code
	# and back
	_check(main.open_kampung(l[0]["id"]), "going over to the first")
	await _again()
	_check(main.game.settled and _gold() >= 1111 and _gold() < 2222 and Terrain.site_id == 0 and main.game.kid == a_kid and main.game.story.name == "Seri A", "it is as it was left")
	_check(main.cloud.code == a_code and main.cloud.rev == 1 and main.playing, "under its own code, and being played")
	l = Shelf.list()
	_check(l.size() == 1 and l[0]["kid"] == b_kid and l[0]["site"] == 1 and l[0]["code"] == b_code, "the second waits in its place")
	var b_id: String = l[0]["id"]
	# stopped half way: the kampung being played is also still among the others
	main.game.save_game()
	var copy := Shelf.put(_text(SaveFile.PATH))
	var later: Dictionary = JSON.parse_string(_text(SaveFile.PATH))
	later["time"] = float(later["time"]) + 600.0
	var newer := Shelf.put(JSON.stringify(later))
	_check(copy != "" and newer != "" and Shelf.count() == 3, "(two copies of it put there)")
	await _boot()
	_check(Shelf.entry(copy).is_empty() and Shelf.count() == 2, "a copy of the kampung being played is cleared away")
	_check(not Shelf.entry(newer).is_empty(), "...but not one that is newer")
	_check(main.drop_kampung(newer) and Shelf.count() == 1 and main.cloud.old.is_empty(), "deleting one without a code")
	# it cannot be written
	DirAccess.open("user://").make_dir("kampung.new.json")
	_check(not main.open_kampung(b_id) and Shelf.count() == 1 and main.cloud.code == a_code and not Game.SAVE_OFF and main.game.kid == a_kid, "no room on the device: everything stays as it was")
	DirAccess.open("user://").remove("kampung.new.json")
	# files that cannot be read
	_put(Shelf.DIR + "/broken.json", "{")
	var cut: Dictionary = JSON.parse_string(_text(Shelf.DIR + "/" + b_id + ".json"))
	cut["save"] = (cut["save"] as String).left(200)
	_put(Shelf.DIR + "/cut.json", JSON.stringify(cut))
	l = Shelf.list()
	_check(l.size() == 3 and l.filter(func(e: Dictionary) -> bool: return e["bad"]).size() == 1, "a damaged file is listed as one")
	_check(not main.open_kampung("broken") and not main.open_kampung("cut") and not main.open_kampung("nothing") and main.game.kid == a_kid and Shelf.count() == 3, "what cannot be read is not gone over to")
	_check(main.drop_kampung("broken") and main.drop_kampung("cut") and Shelf.count() == 1, "...and can be deleted")
	# deleting one that waits
	_check(main.drop_kampung(b_id) and Shelf.count() == 0 and main.cloud.old == [b_code] and main.cloud.code == a_code, "deleted: gone here, its code among the old ones")
	_check(not main.drop_kampung(b_id), "...once")
	# one from the cloud keeps the one that is here
	_check(main.found(2), "a third")
	var c_kid: String = main.game.kid
	main.cloud.pull(b_code)
	var r: Array = await main.cloud.loaded
	_check(r[0] and main.adopt_save(JSON.stringify(r[1])), "the second is fetched from the cloud")
	await _again()
	l = Shelf.list()
	_check(main.game.kid == b_kid and main.cloud.code == b_code and Terrain.site_id == 1, "it is the one being played")
	_check(l.size() == 2 and l[0]["kid"] == c_kid and l[1]["kid"] == a_kid, "the third was kept, the last played first")
	main.cloud.pull(b_code)
	r = await main.cloud.loaded
	_check(r[0] and main.adopt_save(JSON.stringify(r[1])), "fetched once more")
	await _again()
	_check(Shelf.count() == 2 and main.game.kid == b_kid and main.cloud.code == b_code, "the same kampung is not kept beside itself")
	# an older copy of the kampung being played: the panel says that the one here is kept, so it is
	main.game.day += 3
	main.game.res["emas"] = 8888.0
	main.cloud.pull(b_code)
	r = await main.cloud.loaded
	_check(r[0] and main.adopt_save(JSON.stringify(r[1])), "an older copy of it is fetched")
	await _again()
	l = Shelf.list()
	_check(main.game.kid == b_kid and _gold() < 8888 and main.cloud.code == b_code and l.size() == 3, "it is played, and the newer one is kept")
	_check(int(JSON.parse_string(Shelf.entry(l[0]["id"])["save"])["res"]["emas"]) == 8888 and l[0]["code"] == "" and l[0]["kid"] != b_kid, "...as a kampung of its own, so that it is not cleared away as a copy")
	Shelf.remove(l[0]["id"])
	# deleting the one being played
	main.drop_current()
	await _again()
	_check(main.game.settled and main.game.kid == c_kid and Shelf.count() == 1 and main.cloud.code == "" and main.cloud.old[0] == b_code, "deleted: the one played last takes its place")
	main.drop_current()
	await _again()
	_check(main.game.kid == a_kid and Shelf.count() == 0 and main.cloud.code == a_code and _gold() >= 1111, "and then the first")
	main.drop_current()
	await _again()
	_check(not main.game.settled and not SaveFile.exists() and Shelf.count() == 0 and main.cloud.code == "" and main.cloud.old[0] == a_code, "the last one deleted: nothing left, a new player again")
	# room
	_found(5.0)
	var mine: String = main.game.kid
	var one: Dictionary = JSON.parse_string(main.game.save_game())
	for k in Shelf.ROOM:
		one["kid"] = "k%d" % k
		one["time"] = 1000.0 + k
		Shelf.put(JSON.stringify(one))
	_check(Shelf.full() and not main.found(1) and main.game.kid == mine and Terrain.site_id == 0 and SaveFile.exists(), "no room for another: the present one plays on")
	main.ui.open_kampungs()
	_check(_kp(main.ui.sheet_body, "new") != null and _kp(main.ui.sheet_body, "new").disabled, "the list says so")
	var last: String = Shelf.list()[-1]["id"]
	_kp(main.ui.sheet_body, "del:" + last).pressed.emit()
	_check(Shelf.count() == Shelf.ROOM and _kp(main.ui.sheet_body, "open:" + last) == null, "Delete asks first")
	_kp(main.ui.sheet_body, "del:" + last).pressed.emit()
	_check(Shelf.count() == Shelf.ROOM - 1 and Shelf.entry(last).is_empty() and not _kp(main.ui.sheet_body, "new").disabled, "pressed again: deleted, and there is room")
	_kp(main.ui.sheet_body, "del:now").pressed.emit()
	_check(SaveFile.exists() and main.game.kid == mine, "the one being played: asked first too")
	main.ui.close_sheet()
	main.ui.open_kampungs()
	var first: String = Shelf.list()[0]["id"]
	_kp(main.ui.sheet_body, "open:" + first).pressed.emit()
	await _again()
	_check(main.game.kid == "k%d" % (Shelf.ROOM - 1) and Shelf.count() == Shelf.ROOM - 1 and Shelf.list()[0]["kid"] == mine, "Play goes over to it")
	main.ui.open_kampungs()
	_kp(main.ui.sheet_body, "new").pressed.emit()
	_check(main.ui.picking and main.game.kid == "k%d" % (Shelf.ROOM - 1) and Shelf.count() == Shelf.ROOM - 1, "a new one: first the choice of places, nothing is moved yet")
	# none loaded, but some wait: the title offers them
	for p: String in [SaveFile.PATH, SaveFile.BACKUP]:
		DirAccess.open("user://").remove(p.get_file())
	await _boot()
	main.ui.show_title()
	var cozy: Button = null
	for b: Node in main.ui.title.find_children("*", "Button", true, false):
		if b.has_meta("mode") and b.get_meta("mode") == "mode_cozy":
			cozy = b
	cozy.pressed.emit()
	_check(not main.game.settled and not main.ui.picking and _kp(main.ui.title, "open:" + Shelf.list()[0]["id"]) != null and _kp(main.ui.title, "new") != null, "the title lists them")
	_kp(main.ui.title, "open:" + Shelf.list()[0]["id"]).pressed.emit()
	await _again()
	_check(main.game.settled and main.game.kid == mine and Shelf.count() == Shelf.ROOM - 2, "and one is gone back to")
	_wipe()
	return true

## The one question whether a kampung should have a code (CodeNote): when it comes, what each answer does, never twice.
func _asked() -> bool:
	print("asked once whether to keep the kampung safe")
	Prefs.told_code = false
	await _boot()
	_found(1111.0)
	await process_frame
	main.set_process(false)   # (from here on the check says when time passes)
	main.playing = true
	main.ui.rebuild()   # (without the title page, as after choosing a place)
	main.ui.tutor.on = false
	var up := func() -> bool:
		var note: CodeNote = main.ui.code_note   # (made anew with the interface)
		note.tick(0.05)
		return note.box != null and note.box.visible
	CodeNote._played = 0.0
	CodeNote._shown = 0.0
	main.game.day = CodeNote.DAY
	_check(main.ui.news.calm() and not up.call(), "not in the first minute")
	CodeNote._played = CodeNote.SETTLE
	main.game.day = CodeNote.DAY - 1
	_check(not up.call(), "not in a kampung only just begun")
	main.game.day = CodeNote.DAY
	main.cloud.set_server("")
	_check(not up.call(), "not where there is no cloud")
	main.cloud.set_server(SERVER)
	main.cloud.code = "ABCDEFGHJKLM"
	_check(not up.call(), "not when it has a code")
	main.cloud.code = ""
	_check(up.call(), "then it asks")
	main.ui.open_settings()
	_check(not up.call(), "not over a page that is open")
	main.ui.close_sheet()
	_check(up.call(), "and is there again afterwards")
	for lang in 3:
		L.lang = lang
		for size: Vector2i in [Vector2i(390, 844), Vector2i(844, 390), Vector2i(1280, 720)]:
			root.size = size
			main.ui.rebuild()
			main.ui.tutor.on = false
			for k in 4:
				await process_frame
				up.call()
			var box: Control = main.ui.code_note.box
			var r: Rect2 = box.get_global_rect()
			var fits := Rect2(Vector2.ZERO, main.ui._vp).encloses(r) and not r.intersects(main.ui.bar.get_global_rect()) and not r.intersects(main.ui.top.get_global_rect())
			for c: Node in box.find_children("*", "Control", true, false):
				fits = fits and r.grow(0.5).encloses((c as Control).get_global_rect())
			_check(up.call() and fits, "all of it is on the screen, language %d, %s: %s" % [lang, size, r])
	L.lang = 1
	_press(main.ui.code_note, "no")
	_check(main.ui.code_note.box == null and not up.call() and Prefs.told_code and main.cloud.code == "", "Not now: gone, and nothing was sent")
	Prefs.told_code = false
	Prefs.load_all()
	_check(Prefs.told_code, "that is remembered")
	Prefs.told_code = false
	up.call()
	CodeNote._shown = CodeNote.PATIENCE
	_check(not up.call() and Prefs.told_code, "left alone it goes by itself, for good")
	Prefs.told_code = false
	CodeNote._shown = 0.0
	up.call()
	_press(main.ui.code_note, "yes")
	_check(main.ui.sheet.visible and main.cloud.busy, "Get my code: the page is open and it is on its way")
	var r: Array = await main.cloud.saved
	await process_frame
	var words := ""
	for l: Node in main.ui.sheet_body.find_children("*", "Label", true, false):
		words += l.text + "|"
	_check(r[0] and main.cloud.code.length() == 12 and Cloud.pretty(main.cloud.code) in words, "the code stands there")
	_check(int((await _there(main.cloud.code))["res"]["emas"]) == _gold(), "and the kampung is in the cloud")
	main.ui.close_sheet()
	_check(not up.call() and Prefs.told_code, "never again")
	main.set_process(true)
	_wipe()
	return true

func _press(note: CodeNote, does: String) -> void:
	for b: Node in note.box.find_children("*", "Button", true, false):
		if b.get_meta("does") == does:
			b.pressed.emit()
			return
	_check(false, "a button '%s'" % does)
