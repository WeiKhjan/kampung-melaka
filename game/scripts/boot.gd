extends Node
## The first scene: nothing but the loading screen, put up at once, while the game itself (main.tscn and, through it,
## every script there is) is read on a thread. Reading it takes longer than building the land; done here it took
## place before the first picture, behind the engine's still splash.
## Only Loading and what looks after a start that fell over (Stumble, StumbleCard) are named here: any other class of the game would
## have to be read before this could start.
## Checks, pictures and the automatic player (Loading.wanted) go straight on to main.tscn, as they always did.

const MAIN := "res://main.tscn"

func _ready() -> void:
	Stumble.begin()
	if Stumble.gentle:
		var asked := Stumble.at != "report"   # (asking the phone is not what brought it down)
		Stumble.step("report")
		var card := StumbleCard.new(Stumble.report(asked))
		add_child(card)
		if "--stumble" not in OS.get_cmdline_user_args():   # (checks: nobody there to tap)
			await card.gone
		card.queue_free()
	Stumble.step("read")
	if not Loading.cover(get_tree(), "boot", ""):
		get_tree().change_scene_to_file.call_deferred(MAIN)
		return
	await get_tree().process_frame   # the screen is on the glass: now the long part
	var t0 := Time.get_ticks_msec()
	var fps := Engine.max_fps
	Engine.max_fps = 12              # the kite can do with that, and the reading gets the rest of the machine
	# On a phone it is read right here as well, in one go: the picture stands still for a few seconds.
	# All scripts know each other, so the engine holds the parsed text of every one of them at once: some two million little
	# blocks of one size (448 bytes). Android's allocator (scudo) has 256 MB for each size, then fills those of the larger sizes, and
	# at about 2.4 million it gives up ("internal map failure", signal 6): build 274 had 2.5 million and closed itself on this screen.
	# So what only the checks need is not read here (main.gd, by), the drawing does not name the game (later.gd), and
	# tools/test_start.gd watches over how much there is.
	# (a browser without threads reads it right here, in one go: the page's own moving cover is still up then, shell.html)
	if Stumble.on or Stumble.gentle or ResourceLoader.load_threaded_request(MAIN) != OK:
		for k in 3:   # (the words are on the glass before the picture stands still)
			await get_tree().process_frame
		var here := load(MAIN) as PackedScene
		Engine.max_fps = fps
		printerr("DIAG %s boot: first picture after %d ms, scripts read in one go in %d ms, %d MB at the most" % [Time.get_time_string_from_system(), t0, Time.get_ticks_msec() - t0, OS.get_static_memory_peak_usage() >> 20])
		Stumble.step("game")
		get_tree().change_scene_to_packed(here)
		return
	while ResourceLoader.load_threaded_get_status(MAIN) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
	var scene := ResourceLoader.load_threaded_get(MAIN) as PackedScene
	Engine.max_fps = fps
	printerr("DIAG %s boot: first picture after %d ms, scripts read in %d ms" % [Time.get_time_string_from_system(), t0, Time.get_ticks_msec() - t0])
	Stumble.step("game")
	if scene == null:
		get_tree().change_scene_to_file(MAIN)
	else:
		get_tree().change_scene_to_packed(scene)
