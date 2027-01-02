extends Node
## The first scene: nothing but the loading screen, put up at once, while the game itself (main.tscn and, through it,
## every script there is) is read on a thread. Reading it takes longer than building the land; done here it took
## place before the first picture, behind the engine's still splash.
## Only Loading, Later and what looks after a start that fell over (Stumble, StumbleCard) are named here: any other class of the game would
## have to be read before this could start.
## Checks, pictures and the automatic player (Loading.wanted) go straight on to main.tscn, as they always did.

const MAIN := "res://main.tscn"

func _ready() -> void:
	Stumble.begin()
	Stumble.listen(get_tree().root)
	if Stumble.card:
		var asked := Stumble.at != "report" and not Stumble.deaf   # (asking the phone is not what brought it down)
		Stumble.step("report")
		var card := StumbleCard.new(Stumble.report(asked))
		add_child(card)
		Stumble.step("card")   # (whoever closes it here has read it)
		if "--stumble" not in OS.get_cmdline_user_args():   # (checks: nobody there to tap)
			await card.gone
		card.queue_free()
	Stumble.step("read")
	Loading.gentle = Stumble.gentle
	if not Loading.cover(get_tree(), "boot", ""):
		get_tree().change_scene_to_file.call_deferred(MAIN)
		return
	await get_tree().process_frame   # the screen is on the glass: now the long part
	var t0 := Time.get_ticks_msec()
	var fps := Engine.max_fps
	if not Loading.coming():
		Engine.max_fps = 12          # that will do for a picture that stands still, and the reading gets the rest of the machine
	# The scripts are read in parts (Later.PARTS), and main.tscn with what is left last of all. Read in one go they all know each other,
	# and the engine holds the parsed text of every one of them at once: some two million little blocks of one size (448
	# bytes). Android's allocator (scudo) has 256 MB for each size, then fills those of the larger sizes, and at about 2.4 million
	# it gives up ("internal map failure", signal 6): build 274 had 2.5 million and closed itself on this screen.
	# later.gd says how the parts are kept apart; tools/test_start.gd watches over how much there is.
	# On a phone each part is read right here, without a second thread; the picture moves on between two of them, and more of them are read (Later.BEFORE).
	# (a browser without threads reads it right here as well: the page's own moving cover is still up then, shell.html)
	var here := Stumble.on or Stumble.gentle
	if here:
		Loading.reading(0)
		for k in 3:
			await get_tree().process_frame
		while Loading.coming():   # (the words are on the glass, and whole, and so is the first scene, before the picture stands still)
			await get_tree().process_frame
	var drawn := Time.get_ticks_msec()
	var took := PackedStringArray()   # how long each part was: on a phone the picture stands still for that long
	var parts: Array[String] = Later.PARTS.duplicate()
	if here:
		parts = Later.BEFORE + Later.PARTS
	for id: String in parts + ([""] as Array[String]):
		var from := Time.get_ticks_msec()
		var path := MAIN if id == "" else "res://scripts/%s.gd" % id
		if not here and ResourceLoader.load_threaded_request(path) == OK:
			while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				if Time.get_ticks_msec() - drawn > (0 if Loading.coming() else 80):
					await get_tree().process_frame
					drawn = Time.get_ticks_msec()
					if not Loading.coming():
						Engine.max_fps = 12
				else:
					OS.delay_msec(1)
			ResourceLoader.load_threaded_get(path)
		if id != "":
			Later.of(id)
			took.append("%s %d" % [id, Time.get_ticks_msec() - from])
			if here:
				Loading.reading(Later.DONE[id])
			if Time.get_ticks_msec() - drawn > 80:
				await get_tree().process_frame
				drawn = Time.get_ticks_msec()
	var last := Time.get_ticks_msec()
	var scene := load(MAIN) as PackedScene
	took.append("the game %d" % (Time.get_ticks_msec() - last))
	Later.whole = true
	Engine.max_fps = fps
	printerr("DIAG %s boot: first picture after %d ms, scripts read in %d parts%s in %d ms (%s), %d MB at the most, %d MB now" % [Time.get_time_string_from_system(), t0, parts.size() + 1, " right here" if here else "", Time.get_ticks_msec() - t0, ", ".join(took), OS.get_static_memory_peak_usage() >> 20, OS.get_static_memory_usage() >> 20])
	Stumble.step("game")
	if scene == null:
		get_tree().change_scene_to_file(MAIN)
	else:
		get_tree().change_scene_to_packed(scene)
