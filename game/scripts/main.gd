extends Node3D
## Boot: builds the world, the simulation and the interface, and routes taps on the map.

var terrain: Terrain
var rig: CamRig
var sky: DaySky
var fx: Fx
var game: Game
var ui: UI
var cloud: Cloud
var updater: Updater
var _cloud_t := 0.0
var care: ScreenCare         # the picture after the phone was turned or folded, or comes back from another app
static var _cloud_tested := false

## A script of the checks (review*.gd, demo.gd, sheet.gd, stand.gd), read only when one is asked for. Never name their classes in the game's own
## scripts: whatever is named there is read at every start, all in one go, and a phone's memory has room for so much
## of it and no more (READ_MOST in tools/test_start.gd).
static var _by := {}
static func by(id: String):
	if not _by.has(id):
		_by[id] = load("res://scripts/%s.gd" % id)
	return _by[id]
var thumbs: Thumbs
var sfx: Sfx
var feel: Feel
var playing := false
var _spin := 0.0
var _bot := false
var _bot_t := 0.0
var _bot_every := 2.0
var _bot_end := 0.0
var _fps_from := 0       # speed check: when the present stretch began (usec)
var _fps_at := 0         # the frame before this one
var _fps_n := 0
var _slow := 0           # slow stretches in a row
var _auto_scale := 0
var _under := 0.0
var _healthy := 0.0
var _scale_wait := 0.0
var _retry := 12.0
var _frame_cost := 0.0
var _measure_speed := false
var _beats := false      # may the pictures be given an even beat (PaintPace)? On a computer: the phones keep their own, and a browser its

func arg(name_: String, def := "") -> String:
	if Loading.args.has(name_):   # (a check playing the part of a player's own start)
		return Loading.args[name_]
	if not Loading.args.is_empty():
		return def
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + name_ + "="):
			return a.substr(name_.length() + 3)
		if a == "--" + name_:
			return "1"
	return def

func _ready() -> void:
	get_tree().auto_accept_quit = false
	Prefs.load_all()
	if Prefs.sideways:
		TurnNote.apply()
	Desk.start()
	_measure_speed = DisplayServer.get_name() != "headless" and arg("shot") == "" and arg("bench") == ""
	_beats = _measure_speed and OS.has_feature("pc") and arg("check") == ""
	_turns_ok = _measure_speed and arg("check") == "" and Luck.steady == 0.0
	Turns.reset()
	Ahead.reset()
	Turns.force = int(arg("turns", "0"))   # checks: --turns=N: whoever is out of sight waits N pictures for their turn (Turns)
	Diag.note("start, %s, window %s" % [RenderingServer.get_video_adapter_name(), get_window().size])
	if arg("lang") != "":
		L.lang = int(arg("lang"))
	# the loading screen (Loading): up already when the game starts or starts again; nothing of the game moves under
	# it until the kampung is whole, and a frame is drawn between the pieces of the work
	Loading.lang = L.lang
	var paced := arg("sheet") == "" and arg("customs") == "" and arg("icon") == "" and arg("bake") == "" and Loading.cover(get_tree(), "boot", "")
	if paced:
		process_mode = Node.PROCESS_MODE_DISABLED
		get_viewport().disable_3d = true   # under the cover only the cover is drawn: the pictures in between cost next to nothing
		await Loading.step("land")
	if Stumble.on:   # on a phone every shader is handed to the graphics driver here, one after the other (Stumble)
		if Stumble.gentle and not Prefs.low:
			Prefs.low = true   # (Saver; it can be turned off again in Settings)
			Prefs.save_all()
		for id in Stumble.shaders():
			Stumble.ready_shader(id)
			await Loading.step("land")
		Stumble.step("land")
	MB.init_materials()
	if arg("sheet") != "" or arg("customs") != "":   # (--customs=<id>: a custom between two people as a film strip)
		await _sheet()
		return
	# the land comes first: the place in the save (or --site=N), so the saved buildings find their ground
	Game.SAVE_OFF = arg("fresh") != ""
	SaveFile.take_from_page()
	if arg("seed") != "":   # checks: the same luck every time
		Luck.begin(int(arg("seed")))
	Piala.load_all()
	if arg("run") != "":   # checks and the auto-player: --run=<challenge> begins that short run
		SaveFile.slot = "run"
		Cabaran.pending = arg("run")
	if SaveFile.slot == "run" and Cabaran.pending == "" and not SaveFile.exists():
		SaveFile.slot = ""   # no run to go back into: the player's own kampung
	# the jungle of a new kampung: not for a save from before it, nor for the ready-made towns of the checks,
	# nor for a short run (those are timed for open country)
	Terrain.wild_on = (arg("wild") == "1") if arg("wild") != "" else (Game.saved_wild() and arg("demo") == "" and arg("placed") == "" and SaveFile.slot != "run")
	var run_site := Cabaran.site_of(Cabaran.pending) if Cabaran.pending != "" else -1
	Terrain.use_site(run_site if run_site >= 0 else (int(arg("site")) if arg("site") != "" else Game.saved_site()))
	terrain = Terrain.new()
	add_child(terrain)
	if not terrain.whole:
		await terrain.built
	await Loading.step("village")
	Stumble.step("village")
	rig = CamRig.new()
	add_child(rig)
	sky = DaySky.new()
	add_child(sky)
	sky.setup(rig.cam)
	terrain.sun = sky.sun
	sfx = Sfx.new()
	sfx.sky = sky
	sfx.rig = rig   # sounds follow what the camera looks at and how close it is
	add_child(sfx)
	thumbs = Thumbs.new()
	add_child(thumbs)
	if arg("icon") != "":
		await thumbs.render_icon(arg("icon"))
		get_tree().quit()
		return
	if arg("bake") in ["thumbs", "cards"]:   # build step: the interface's pictures, drawn once and shipped (Thumbs.bake)
		# The land in the window is not drawn meanwhile: every page waits four pictures of it, and without a graphics
		# card each of those took seconds. And the day stands still: every picture in the same afternoon light, however
		# long the drawing takes (the windows of a picture drawn after dusk were lit, and the wind was that of its hour).
		get_viewport().disable_3d = true
		set_process(false)
		var good: bool = arg("bake") == "cards" or await thumbs.bake()
		good = await Later.of("card_pics").bake(thumbs, arg("only")) and good   # and the large ones of the book (CardPics)
		get_tree().quit(0 if good else 1)
		return
	await thumbs.build()
	if paced:
		await _warm()
	game = Game.new()
	sfx.game = game   # each building has its own voice when zoomed in
	add_child(game)
	game.setup(terrain, sky)
	_hear_page()
	if SaveFile.slot == "run" and game.run == null and arg("run") == "":   # the run could not be read. Not a new kampung in the run's files: home
		SaveFile.slot = ""
		Game.SAVE_OFF = true
		set_process(false)
		_reload.call_deferred()
		return
	game.agents.rig = rig   # who is close to the camera gets sounds and glances
	game.agents.sfx = sfx
	await Loading.step("paint")
	Stumble.step("paint")
	fx = Fx.new()
	add_child(fx)
	fx.setup(rig, sky, game, terrain)
	if game.run == null:   # the small animals: not in a short run, as the rest of village life
		small = SmallLife.new()
		add_child(small)
		small.setup(terrain, game, rig, sky, self)
	year = Year.new()   # the land turns with the kampung's year: wet green, dry gold, flowers before a feast
	add_child(year)
	year.setup(game, sky, terrain, arg("year"))   # review: --year=wet,dry,bloom (0..1 each) holds it there
	if arg("edges") != "":   # review: --edges=0 as on Android, without the smoothing of edges
		ScreenCare.bare_edges = arg("edges") == "0"
	care = ScreenCare.new(self)
	add_child(care)
	cloud = Cloud.new()
	add_child(cloud)
	if arg("cloud") != "":   # tests: point cloud saves at a local server
		cloud.set_server(arg("cloud"))
	if not game.settled and not Game.SAVE_OFF and SaveFile.slot == "":   # no kampung could be read here: a new one must not be sent over the cloud copy
		cloud.retire()
	if game.settled and not Game.SAVE_OFF and SaveFile.slot == "" and Shelf.count() > 0:
		var there := Shelf.tidy(game.kid, game.saved_at)   # (left from being stopped half way to this kampung)
		if cloud.code == "" and not there.is_empty():
			cloud.resume(there)
	if game.settled:
		game.album.sweep()   # (pictures no album knows of any more)
	updater = Updater.of(self)   # a newer version of the game, for installed copies
	await Loading.step("paint")
	ui = UI.new()
	add_child(ui)
	ui.setup(game, rig, thumbs, self)
	await Loading.step("paint")
	walk = Walk.new()
	add_child(walk)
	walk.setup(game, rig, ui, self)
	outline = Outline.new()
	add_child(outline)
	outline.setup(ui, walk)
	moments = Moments.new()
	moments.setup(self)
	# the automatic player and pictures set their own speed and want the camera left alone (--moments=1: on all the same)
	moments.on = arg("moments") != "" or (arg("bot") == "" and arg("shot") == "" and arg("speed") == "" and arg("check") == "")
	album = AlbumWatch.new(self)   # pictures of what is special, taken by itself (--album: on in checks and for pictures all the same)
	album.on = arg("album") != "" or (arg("bot") == "" and arg("shot") == "" and arg("speed") == "" and arg("check") == "")
	rig.tapped.connect(_on_tap)
	rig.land = func(x: float, z: float) -> float: return terrain._look_h(x, z)
	rig.stand_on(terrain)
	feel = Feel.new()   # what is built or gathered gives a little: a bounce, dust, a sound, a buzz
	add_child(feel)
	feel.setup(self)
	apply_quality()
	rig.enabled = false
	rig.zoom = Terrain.N * 0.75
	rig.target = Vector3(Terrain.N * 0.5, 0, Terrain.N * 0.46)
	if arg("t") != "":
		sky.t = float(arg("t"))
		sky.speed = 0.0
	if arg("demo") != "":
		by("demo").run(self, arg("demo"))
	if game.run != null and (arg("bot") != "" or arg("shot") != ""):
		game.run.briefed = true   # checks: nobody to read it to
	if paced:
		process_mode = Node.PROCESS_MODE_INHERIT   # the kampung is whole
	if arg("play") != "" or arg("demo") != "" or arg("bot") != "" or game.run != null:
		start_play()
	else:
		ui.show_title()
		ui.show_trouble()
	if paced and Stumble.on:   # on a phone the land is drawn for the first time piece by piece, each written down
		await FirstLight.draw(self)
	Stumble.step("light")
	if paced:
		get_viewport().disable_3d = false   # the land is drawn for the first time, once, still under the cover: the one long piece that cannot be cut
		if Warm.wanted():   # in a browser: whatever is drawn later is drawn once now
			await Warm.up(self, get_viewport().get_camera_3d(), terrain)
		elif Warm.owed():   # in an app the same, a little at a time, in the first start of a build
			await Warm.once(self, get_viewport().get_camera_3d(), terrain)
		Loading.done()
	_stood()
	for placed: String in arg("placed").split(",", false):   # stand: --placed=balak,jeti: there at once and paid for, on a good plot, with whoever is free
		var id := placed.get_slice("@", 0)   # (review: --placed=rumah_pelawat@2: at that level)
		var at: Vector2i = by("demo").spot(game, id)
		if arg("spot") != "" and game.can_place(id, int(arg("spot").split(",")[0]), int(arg("spot").split(",")[1])) == "":   # review: --spot=i,j: there
			at = Vector2i(int(arg("spot").split(",")[0]), int(arg("spot").split(",")[1]))
		var b := game.place(id, at.x, at.y)
		if game.works.is_site(b):
			game.works._drop(game.works.job_of(b))
			game._stand(b, false)
		for k in (int(placed.get_slice("@", 1)) - 1 if placed.contains("@") else 0):
			game._raise(b)
		print("BUILT %s at %d,%d with %d hands, %d free" % [id, b.i, b.j, b.workers, game.free_pop])
	if arg("repave").begins_with("chart"):   # review: --repave=chart[:up]: the planner's lanes for this town, as letters
		by("review_repave").show(self, arg("repave"))
		get_tree().quit()
		return
	if arg("stock") != "":   # review: --stock=<pieces>: that many batches lying at every maker
		by("review_stock").pose(self, arg("stock"))
	if arg("homewater") != "":   # review: --homewater=<days>[,<wells kept>]: so much water in every house jar
		by("review_homewater").pose(self, arg("homewater"))
	if arg("paddy") != "":   # review: --paddy=<point of the batch>[,<level>]: the paddy fields held so, for a picture
		by("review_paddy").pose(self, arg("paddy"))
	if arg("pen") != "":   # review: --pen=<level>[,<what the buffalo does>]: the pens so, for a picture
		by("review_pen").pose(self, arg("pen"))
	if arg("wood") != "":   # review: --wood=<step>[,<pieces>]: the Carpenters' Shed and the Charcoal Mound staffed and kept at that step of a batch
		by("review_wood").pose(self, arg("wood"))
	if arg("cloth") != "":   # review: --cloth=<step>[,<pieces>]: the three houses of the cloth-makers side by side, staffed and kept at that step of a batch
		by("review_cloth").pose(self, arg("cloth"))
	if arg("boat") != "":   # review: --boat=<people>[,<state>[,<landing>]]: a party sent to a landing's boat, the camera on it
		by("review_boat").pose(self, arg("boat"))
	if arg("stall") != "":   # review: --stall=<step>[,<plain>,<dyed>,<fine>]: the cloth stall with a customer held at that step (ReviewDress)
		by("review_dress").pose(self, arg("stall"))
	if arg("lighters") != "":   # review: --lighters=<from>[,<camera on>[,<merchant>]]: a trading ship at anchor and the boats that serve her
		by("review_rivers").pose(self, arg("lighters"))
	if arg("marketraft") != "":
		by("review_rivers").pose_raft(self)
	if arg("metal") != "":   # review: --metal=<step>[,<pieces>]: the Smelting House staffed and kept at that step of a batch, the smithy with charcoal
		by("review_metal").pose(self, arg("metal"))
	if arg("armour") != "":   # review: --armour=<scene>[,<sets>[,<coats>]]: the Armourer's Shed at work, a fitting, the watch, a fight in armour, for a picture
		by("review_armour").pose(self, arg("armour"))
	if arg("album") != "" and arg("check") == "":   # review: --album=try|...: pictures for the album, taken and put into --out (ReviewAlbum)
		by("review_album").pose(self, arg("album"))
	if arg("backdrop") != "":   # the scenes behind the loading screen, filmed: tools/make_loading_film.sh (ReviewBackdrop)
		by("review_backdrop").pose(self, arg("backdrop"))
		return
	if arg("moving") != "" and arg("moving") != "0":   # review: --moving=<scene>: a sledge, a raft, two with a pole ... set going, for a picture (ReviewMoving)
		by("review_moving").pose(self, arg("moving"))
	if arg("grill") != "":   # review: --grill=<level>[,<side of the water>[,<beat>[,<share>]]]: the Seaside Grill at work, for a picture
		by("review_grill").pose(self, arg("grill"))
	if arg("water") != "":   # review: --water=<place>:<parts>[:<ages>]: a party at play in the water, for a picture (ReviewWater)
		by("review_water").pose(self, arg("water"))
	if arg("carry") != "":   # review: --carry=store,<level>,<carriers>[,<good>]: carriers on their way to the granary's hatch
		by("review_carry").pose(self, arg("carry"))
	if arg("hall") != "":   # review: --hall=<palace level>[,<turns of the Great Hall>]: the halls so, for a picture of their flags
		by("review_hall").pose(self, arg("hall"))
	if arg("zoom") != "":
		rig.zoom = float(arg("zoom"))
	if arg("at") == "foe" and game.agents.foe_at() != Vector3.INF:   # review: the camera on a raid's landing place
		rig.target = game.agents.foe_at() + Vector3(float(arg("dx", "0")), 0, 0.6 + float(arg("dz", "0")))
		rig._has_goal = false
	elif arg("at") != "" and not arg("at").contains(","):   # review: the camera on a building, by its id
		var b := game.find(arg("at"))
		if b != null:
			rig.target = b.center() + Vector3(float(arg("dx", "0")), 0, float(arg("dz", "0")))
			rig._has_goal = false
	elif arg("at") != "":
		var p := arg("at").split(",")
		rig.target = Vector3(float(p[0]), 0, float(p[1]))
		rig._has_goal = false
	if arg("pins") != "":   # review: --pins=x,z,label;x,z,label (or --pins=grid): numbered labels standing on the land
		var pins: Array = []
		if arg("pins") == "grid":
			for j in range(4, Terrain.N, 8):
				for i in range(4, Terrain.N, 8):
					pins.append([float(i), float(j), "%d,%d" % [i, j]])
		else:
			for e: String in arg("pins").split(";", false):
				var q := e.split(",")
				pins.append([float(q[0]), float(q[1]), q[2] if q.size() > 2 else "?"])
		for e: Array in pins:
			var l := Label3D.new()
			l.text = str(e[2])
			l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			l.no_depth_test = true
			l.fixed_size = true
			l.pixel_size = 0.0011 if arg("pins") == "grid" else 0.0018
			l.font_size = 32 if arg("pins") == "grid" else 64
			l.outline_size = 14 if arg("pins") == "grid" else 36
			l.modulate = Color(1, 0.95, 0.5) if arg("pins") == "grid" else Color(1, 1, 1)
			l.outline_modulate = Color(0.2, 0.08, 0.02) if arg("pins") == "grid" else Color(0.75, 0.12, 0.08)
			l.render_priority = 100   # over the water, which is drawn late
			l.outline_render_priority = 99
			l.position = Vector3(e[0], maxf(terrain.height(e[0], e[1]), 0.0) + 0.6, e[1])
			add_child(l)
	if arg("smooth") != "":   # checks: --smooth=1 poses at the smooth rate whatever the device does, --smooth=0 never
		Anim.force_smooth = int(arg("smooth"))
	if arg("fw") != "":   # review: festival fireworks over the town
		by("sheet").fireworks(self, arg("fw"), rig.target)
	if arg("speed") != "":
		Engine.time_scale = float(arg("speed"))
	if arg("bot") != "":
		_bot = true
		_bot_every = float(arg("pace", "2"))   # --pace=30: a player who looks in only every half minute
		if arg("shot") == "":
			RenderingServer.render_loop_enabled = false   # checks only: no need to draw
	if arg("shot") != "":
		# Capture mode for checks: skip drawing while the simulation runs, then draw a few frames and save.
		RenderingServer.render_loop_enabled = false
		await get_tree().create_timer(float(arg("wait", "1.0")), true, false, true).timeout
		if arg("until") != "":   # stand: --until=chop: only once the one followed does that (no pictures are drawn until then)
			RenderingServer.render_loop_enabled = false
			for k in 40000:
				await get_tree().process_frame
				_follow_now()
				if _followed != null and _followed.anim in arg("until").split(",") and (_followed.vel < 0.1 or _followed.anim.begins_with("carry")):
					print("WHEN %s after %.0f s, day %d" % [_followed.anim, Time.get_ticks_msec() * 0.001, game.day])
					break
			RenderingServer.render_loop_enabled = true
			await get_tree().create_timer(float(arg("then", "1.0")), true, false, true).timeout
		if arg("cloudtest") != "" and not _cloud_tested:   # checks: "push", or "pull:<code>" (restarts from that save)
			_cloud_tested = true
			if arg("cloudtest") == "push":
				cloud.push(game.save_game())
				print("CLOUD push ", await cloud.saved)
			else:
				cloud.pull(arg("cloudtest").get_slice(":", 1))
				var got: Array = await cloud.loaded
				print("CLOUD pull ok=", got[0], " err=", got[2])
				if got[0]:
					print("CLOUD kept ", adopt_save(JSON.stringify(got[1])))
					return
		if arg("ui") == "cloud":
			ui.open_cloud()
		elif arg("ui") != "":
			by("demo").open(self, arg("ui"))
			await get_tree().create_timer(float(arg("after", "0.3")), true, false, true).timeout   # --after=20: so long after it began
			if arg("scroll") != "":   # --scroll=9999: the panel scrolled so far
				ui.sheet_scroll.scroll_vertical = int(arg("scroll"))
		if arg("build") != "":   # site
			await by("review").build(self, arg("build"))
		if arg("noui") != "":
			ui.visible = false
			walk.visible = false
		if arg("audit") != "" or arg("plan") != "":
			by("review").audit(self)
			get_tree().quit()
			return
		if arg("check") == "fields":
			await by("review").check_fields(self)
			get_tree().quit()
			return
		if arg("check") == "save":
			await by("review").check_save(self)
			get_tree().quit()
			return
		if arg("check") == "staff":
			await by("review").check_staff(self)
			get_tree().quit()
			return
		if arg("check") == "site":   # site
			await by("review").check_site(self)
			get_tree().quit()
			return
		if arg("check") == "director":
			await by("review").check_director(self)
			get_tree().quit()
			return
		if arg("check") == "watch":
			await by("review").check_watch(self)
			get_tree().quit()
			return
		if arg("check") == "moments":
			await by("review").check_moments(self)
			get_tree().quit()
			return
		if arg("check") == "hazard":
			await by("review").check_hazard(self)
			get_tree().quit()
			return
		if arg("check") == "board":
			await by("review").check_board(self)
			get_tree().quit()
			return
		if arg("check") == "spirit":
			await by("review").check_spirit(self)
			get_tree().quit()
			return
		if arg("check") == "ways":   # whoever is walked is always seen, and nothing stands in anybody (ReviewWays)
			await by("review_ways").check(self)
			get_tree().quit()
			return
		if arg("check") == "guns":
			await by("review").check_guns(self)
			get_tree().quit()
			return
		if arg("check") == "hunt":
			await by("review").check_hunt(self)
			get_tree().quit()
			return
		if arg("check") == "land":
			await by("review").check_land(self)
			get_tree().quit()
			return
		if arg("check") == "planner":
			await by("review").check_planner(self)
			get_tree().quit()
			return
		if arg("check") == "academy":
			await by("review").check_academy(self)
			get_tree().quit()
			return
		if arg("check") == "variety":
			await by("review").check_variety(self)
			get_tree().quit()
			return
		if arg("check") == "fight":
			await by("review").check_fight(self)
			get_tree().quit()
			return
		if arg("check") == "wounded":
			await by("review_wounded").check(self)
			get_tree().quit()
			return
		if arg("wayang") != "":   # review: --wayang=near / usual with --shot=: a film strip of the shadow play
			await by("review_wayang").strip(self, arg("wayang"), arg("shot"))
			get_tree().quit()
			return
		if arg("check") == "wayang":
			await by("review").check_wayang(self)
			get_tree().quit()
			return
		if arg("check") == "shore":
			await by("review").check_shore(self)
			get_tree().quit()
			return
		if arg("check") == "barter":
			await by("review").check_market(self)
			get_tree().quit()
			return
		if arg("check") == "crops":
			await by("review").check_crops(self)
			get_tree().quit()
			return
		if arg("check") == "nursery":
			await by("review").check_nursery(self)
			get_tree().quit()
			return
		if arg("check") == "when":
			await by("review").check_when(self)
			get_tree().quit()
			return
		if arg("check") == "rest":
			await by("review").check_rest(self)
			get_tree().quit()
			return
		if arg("check") == "night":
			await by("review").check_night(self)
			get_tree().quit()
			return
		if arg("check") == "crowd":
			await by("review").check_crowd(self)
			get_tree().quit()
			return
		if arg("check") == "music":
			await by("review").check_music(self)
			get_tree().quit()
			return
		if arg("check") == "school":
			await by("review").check_school(self)
			get_tree().quit()
			return
		if arg("check") == "door":
			await by("review").check_door(self)
			get_tree().quit()
			return
		if arg("check") == "deeds":
			await by("review").check_deeds(self)
			get_tree().quit()
			return
		if arg("check") == "fell":
			await by("review").check_fell(self)
			get_tree().quit()
			return
		if arg("check") == "life":
			await by("review").check_life(self)
			get_tree().quit()
			return
		if arg("check") == "fate":
			await by("review").check_fate(self)
			get_tree().quit()
			return
		if arg("check") == "eventcam":
			await by("review").check_eventcam(self)
			get_tree().quit()
			return
		if arg("check") == "kisah":
			await by("review").check_kisah(self)
			get_tree().quit()
			return
		if arg("check") == "sail":
			await by("review").check_sail(self)
			get_tree().quit()
			return
		if arg("check") == "finds":
			await by("review").check_finds(self)
			get_tree().quit()
			return
		if arg("check") == "yards":
			await by("review").check_yards(self)
			get_tree().quit()
			return
		if arg("check") == "games":
			await by("review").check_games(self)
			get_tree().quit()
			return
		if arg("check") == "update":
			await by("review_update").check(self)
			get_tree().quit()
			return
		if arg("check") == "feel":
			await by("review").check_feel(self)
			get_tree().quit()
			return
		if arg("check") == "panels":
			await by("review").check_panels(self)
			get_tree().quit()
			return
		if arg("check") == "flags":
			await by("review").check_flags(self)
			get_tree().quit()
			return
		if arg("check") == "paddy":
			await by("review_paddy").check(self)
			get_tree().quit()
			return
		if arg("check") == "pen":
			await by("review_pen").check(self)
			get_tree().quit()
			return
		if arg("check") == "hallflag":
			await by("review_hall").check(self)
			get_tree().quit()
			return
		if arg("check") == "carry":
			await by("review_carry").check(self)
			get_tree().quit()
			return
		if arg("check") == "stock":
			await by("review_stock").check(self)
			get_tree().quit()
			return
		if arg("check") in ["homewater", "onewell"]:   # every household's water jar (HomeWater); how many people one Well serves
			await by("review_homewater").check(self, arg("check") == "onewell")
			get_tree().quit()
			return
		if arg("check") == "wood":
			await by("review_wood").check(self)
			get_tree().quit()
			return
		if arg("check") == "cloth":
			await by("review_cloth").check(self)
			get_tree().quit()
			return
		if arg("check") == "metal":
			await by("review_metal").check(self)
			get_tree().quit()
			return
		if arg("check") == "armour":
			await by("review_armour").check(self)
			get_tree().quit()
			return
		if arg("check") == "moving":
			await by("review_moving").check(self)
			get_tree().quit()
			return
		if arg("check") == "outline":
			await by("review_outline").check(self)
			get_tree().quit()
			return
		if arg("check") == "waves":
			await by("review").check_waves(self)
			get_tree().quit()
			return
		if arg("check") == "view":
			await by("review").check_view(self)
			get_tree().quit()
			return
		if arg("check") == "front":
			await by("review").check_front(self)
			get_tree().quit()
			return
		if arg("check") == "loading":
			await by("review").check_loading(self)
			get_tree().quit()
			return
		if arg("check") == "notes":
			await by("review").check_notes(self)
			get_tree().quit()
			return
		if arg("check") == "calendar":
			await by("review_calendar").check(self)
			get_tree().quit()
			return
		if arg("check") == "year":
			await by("review_year").check(self)
			get_tree().quit()
			return
		if arg("check") == "repave":
			await by("review_repave").check(self)
			get_tree().quit()
			return
		if arg("check") == "guide":
			await by("review_guide").check(self)
			get_tree().quit()
			return
		if arg("check") == "resident":   # the guide to living here as a villager (ReviewResident)
			await by("review_resident").check(self)
			get_tree().quit()
			return
		if arg("check") == "picbook":
			await by("review_picbook").check(self)
			get_tree().quit()
			return
		if arg("check") == "buildcard":
			await by("review_card").check(self)
			get_tree().quit()
			return
		if arg("check") == "goodslist":
			await by("review_goods").check(self)
			get_tree().quit()
			return
		if arg("check") == "shops":
			await by("review_shops").check(self)
			get_tree().quit()
			return
		if arg("check") == "talk":
			await by("review_talk").check(self)
			get_tree().quit()
			return
		if arg("check") == "help":
			await by("review").check_help(self)
			get_tree().quit()
			return
		if arg("check") == "glimmer":
			await by("review").check_glimmer(self)
			get_tree().quit()
			return
		if arg("check") == "customs":
			await by("review_customs").check(self)
			get_tree().quit()
			return
		if arg("check") == "market":
			await by("review_market").check(self)
			get_tree().quit()
			return
		if arg("check") == "sultan":
			await by("review_sultan").check(self)
			get_tree().quit()
			return
		if arg("check") == "boattrip":   # the boatman's boat at the landings (ReviewBoat)
			await by("review_boat").check(self)
			get_tree().quit()
			return
		if arg("check") == "rivers":   # longboats on the rivers of Borneo, lighters at the Harbour (ReviewRivers)
			await by("review_rivers").check(self)
			get_tree().quit()
			return
		if arg("check") == "raya":   # the last nights of Ramadan, the morning of Raya, the shares of Haji (ReviewRaya)
			await by("review_raya").check(self)
			get_tree().quit()
			return
		if arg("check") == "crowds":   # nobody in step, and heads that turn to whoever speaks (ReviewCrowds)
			await by("review_crowds").check(self)
			get_tree().quit()
			return
		if arg("check") == "feet":   # planted feet that stay put, the soft shade under everybody (ReviewFeet)
			await by("review_feet").check(self)
			get_tree().quit()
			return
		if arg("check") == "close":   # heads, hats and faces that stay out of one another, benches, the edges of the icons (ReviewClose)
			await by("review_close").check(self)
			get_tree().quit()
			return
		if arg("check") == "taboh":   # the day of Gawai: the four players, guests at the ladder, one dancer at a time (ReviewTaboh)
			await by("review_taboh").check(self)
			get_tree().quit()
			return
		if arg("sultan") != "":   # review: the Sultan's Birthday treat under the camera, for a picture
			by("review_sultan").stage(self, arg("sultan"))
		if arg("court") != "":   # review: --court=<gajah|litter>:<part of the outing>[:<seconds into it>[:<hour>]]: the court out on a feast day, for a picture
			by("review_court").stage(self, arg("court"))
		if arg("check") == "court":
			await by("review_court").check(self)
			get_tree().quit()
			return
		if arg("titi") != "":   # review: people on a bamboo bridge, for a picture (ReviewMountains)
			await by("review_mountains").pose(self, arg("titi"))
		if arg("check") == "mountains":   # the land of mountains, gorges and bamboo bridges (ReviewMountains)
			await by("review_mountains").check(self)
			get_tree().quit()
			return
		if arg("check") == "templeroad":   # Thaipusam and Theemithi (ReviewTemple)
			await by("review_temple").check(self)
			get_tree().quit()
			return
		if arg("stage") != "":   # review: a custom played under the camera, for a picture
			by("review_customs").stage(self, arg("stage"))
		if arg("check") == "hands":
			await by("review_hands").check(self)
			get_tree().quit()
			return
		if arg("check") == "turn":   # the phone is turned or folded (ReviewTurn)
			await by("review_turn").check(self)
			get_tree().quit()
			return
		if arg("check") == "homescreen":   # a phone's browser: the game on the home screen (ReviewHome)
			await by("review_home").check(self)
			get_tree().quit()
			return
		if arg("check") == "begin":
			await by("review_begin").check(self)
			get_tree().quit()
			return
		if arg("check") == "feast":
			await by("review_feast").check(self)
			get_tree().quit()
			return
		if arg("check") == "burial":
			await by("review_burial").check(self)
			get_tree().quit()
			return
		if arg("check") == "garb":
			await by("review_garb").check(self)
			get_tree().quit()
			return
		if arg("check") == "dress":   # the cloth stall (ClothStall)
			await by("review_dress").check(self)
			get_tree().quit()
			return
		if arg("check") == "waterplay":
			await by("review_water").check(self)
			get_tree().quit()
			return
		if arg("check") == "sport":
			await by("review_sport").check(self)
			get_tree().quit()
			return
		if arg("check") == "rites":
			await by("review").check_rites(self)
			get_tree().quit()
			return
		if arg("check") == "threads":
			if arg("days") != "":
				await by("review").watch_threads(self, int(arg("days")))
			else:
				await by("review").check_threads(self)
			get_tree().quit()
			return
		if arg("check") == "tavern":
			await by("review").check_tavern(self)
			get_tree().quit()
			return
		if arg("check") == "stand":   # stand
			if arg("days") != "":
				await by("stand").town(self, float(arg("days")))
			else:
				by("stand").houses(self)
			get_tree().quit()
			return
		if arg("check") == "hands":
			await by("review").check_hands(self)
			get_tree().quit()
			return
		if arg("check") == "sound":
			await by("review").check_sound(self)
			get_tree().quit()
			return
		if arg("check") == "smalllife":
			await by("review_small").check(self)
			get_tree().quit()
			return
		if arg("small") != "":   # review: one kind of small animal out and under the camera, for a picture or a strip
			await by("review_small").stage(self, arg("small"))
		if arg("check") == "dayrhythm":   # the hours of the day (ReviewDay)
			await by("review_day").check(self)
			get_tree().quit()
			return
		if arg("dayhours") != "":   # review: the same place at several hours of the day (ReviewDay.hours)
			await by("review_day").hours(self, arg("dayhours"), arg("shot") if arg("shot") != "-" else "")
			get_tree().quit()
			return
		if arg("check") in ["sitback", "sitnight"]:   # the first and the second half of it
			await by("review_sitback").check(self, arg("check") == "sitnight")
			get_tree().quit()
			return
		if arg("check") == "album":
			await by("review_album").check(self)
			get_tree().quit()
			return
		if arg("check") == "thrift":   # people taking turns where the scripts are too slow (ReviewThrift)
			await by("review_thrift").check(self)
			get_tree().quit()
			return
		if arg("check") == "photo":   # the soft background of photographs (ReviewPhoto)
			await by("review_photo").check(self)
			get_tree().quit()
			return
		if arg("check") == "eyes":   # the walk seen out of the walker's own eyes (ReviewEyes)
			await by("review_eyes").check(self)
			get_tree().quit()
			return
		if arg("check") == "lumber":   # a Lumber Camp fells from the nearest tree to the farthest (ReviewLumber)
			await by("review_lumber").check(self)
			get_tree().quit()
			return
		if arg("check") == "firewatch":   # the fire watch saves every roof, however far off (ReviewFire)
			await by("review_fire").check(self)
			get_tree().quit()
			return
		if arg("check") == "golden":   # the low sun, its path on the water, the clouds in it (ReviewGolden)
			await by("review_golden").check(self)
			get_tree().quit()
			return
		if arg("check") == "first":   # nothing is drawn for the first time in the middle of the game (ReviewFirst)
			await by("review_first").check(self)
			get_tree().quit()
			return
		if arg("check") == "wet":   # grass, water and wet feet, the sea across the edge, drying after rain (ReviewWet)
			await by("review_wet").check(self)
			get_tree().quit()
			return
		if arg("check") == "sight":   # nothing stands in the way of the view (ReviewView)
			await by("review_view").check(self)
			get_tree().quit()
			return
		if arg("check") == "keeps":   # what one reaches for stays where it is, what one is told can be read (ReviewKeeps)
			await by("review_keeps").check(self)
			get_tree().quit()
			return
		if arg("check") == "around":   # the view is turned round, and back (ReviewTurnview)
			await by("review_turnview").check(self)
			get_tree().quit()
			return
		if arg("photo") != "":   # review: --photo=person|place|feast|album-...: a photograph sharp and with its soft background
			await by("review_photo").pair(self, arg("photo"), arg("shot"))
			get_tree().quit()
			return
		if arg("sitback") != "":   # review: one frame of every picture of a programme of sitting back, side by side
			await by("review_sitback").strip(self, arg("shot"))
			get_tree().quit()
			return
		if arg("talk") != "":   # review: the words of the people in the picture held over their heads, in each language
			await by("review_talk").pose(self, arg("talk"))
			return
		if arg("doing") != "":   # review: waits until so many of the small pictures over heads are up, then the picture
			await by("review_doing").pose(self, arg("doing"))
			return
		if arg("bench") != "":
			await by("review").bench(self, float(arg("bench")))
			if arg("weigh") != "":
				by("review").weigh(self)
			get_tree().quit()
			return
		if arg("repave") != "":   # review: --repave=sheet|ask|lift|up|lanes|plan|after[:moved]: rearranging the town, for a picture
			await by("review_repave").pose(self, arg("repave"))
		RenderingServer.render_loop_enabled = true
		for k in 5:
			await RenderingServer.frame_post_draw
		if arg("layout") != "":
			await by("review").layout(self, arg("layout"))
			get_tree().quit()
			return
		if arg("mfilm") != "":   # review: the sledge, the raft ... in a named state, as frames side by side (ReviewMoving.film)
			await by("review_moving").film(self, arg("mfilm"), arg("shot"))
			get_tree().quit()
			return
		if arg("wstrip") != "":   # review: frames of the play in the water side by side (ReviewWater.strip)
			await by("review_water").strip(self, arg("wstrip"), arg("shot"))
			get_tree().quit()
			return
		if arg("hallstrip") != "":   # review: three moments of a hall's flag side by side (ReviewHall.strip)
			await by("review_hall").strip(self, arg("hallstrip"))
			get_tree().quit()
			return
		if arg("sultan") == "strip":   # review: the wave of bows as he walks by, nine moments in one picture
			await by("review_sultan").strip(self, arg("shot"))
			get_tree().quit()
			return
		if arg("close") != "":   # review: people from close by: a funeral, the pails at a fire, a landing (ReviewClose)
			await by("review_close").picture(self, arg("close"))
			get_tree().quit()
			return
		if arg("ground") != "":   # review: people who stand and walk on that ground (ReviewFeet)
			await by("review_feet").ground(self, arg("ground"))
			get_tree().quit()
			return
		if arg("feet") != "":   # review: somebody who sets off, turns and stops, as a strip (ReviewFeet)
			await by("review_feet").strip(self, arg("feet"))
			get_tree().quit()
			return
		if arg("mat") != "":   # review: the night of the long mat, moment by moment (ReviewMat)
			await by("review_mat").strip(self, arg("mat"), arg("shot"))
			get_tree().quit()
			return
		if arg("courtstrip") != "":   # review: --courtstrip=<pictures>:<seconds between them>[:<turn of the view>]: a strip of what --court has set going
			await by("review_court").strip(self, arg("courtstrip"), arg("shot"))
			get_tree().quit()
			return
		if arg("tamil") != "":   # review: the stories of the Tamil mornings, moment by moment (ReviewTamil)
			await by("review_tamil").strip(self, arg("tamil"), arg("shot"))
			get_tree().quit()
			return
		if arg("hands") != "":   # review: the weddings and a child's first days, moment by moment (ReviewHands)
			await by("review_hands").strip(self, arg("hands"), arg("shot"))
			get_tree().quit()
			return
		if arg("begin") != "":   # review: the small beginnings, moment by moment (ReviewBegin)
			await by("review_begin").strip(self, arg("begin"), arg("shot"))
			get_tree().quit()
			return
		if arg("rice") != "":   # review: Kaamatan, moment by moment (ReviewRice)
			await by("review_rice").strip(self, arg("rice"), arg("shot"))
			get_tree().quit()
			return
		if arg("raya") != "":   # review: the stories of the last nights, of Raya and Haji, moment by moment (ReviewRaya)
			await by("review_raya").strip(self, arg("raya"), arg("shot"))
			get_tree().quit()
			return
		if arg("temple") != "":   # review: the road to the temple and the walk over the embers (ReviewTemple)
			await by("review_temple").strip(self, arg("temple"), arg("shot"))
			get_tree().quit()
			return
		if arg("outline") != "":
			await by("review_outline").pictures(self, arg("outline"))
			get_tree().quit()
			return
		if arg("ways") != "":   # review: the same, on the screen (ReviewWays)
			await by("review_ways").look(self, arg("ways"))
			get_tree().quit()
			return
		if arg("sight") != "":   # review: what stands in the way of the view (ReviewSight)
			await by("review_sight").pictures(self, arg("sight"))
			get_tree().quit()
			return
		if arg("thumb") != "":   # review: the compass on a phone, at rest, held and let go (ReviewTurnview)
			await by("review_turnview").thumb(self, arg("thumb"))
			get_tree().quit()
			return
		if arg("around") != "":   # review: places from all sides, the view turned round (ReviewTurnview)
			await by("review_turnview").pictures(self, arg("around"))
			get_tree().quit()
			return
		if arg("eyes") != "":   # review: pictures out of the eyes of somebody who walks (ReviewEyes)
			await by("review_eyes").film(self, arg("eyes"))
			get_tree().quit()
			return
		if arg("golden") != "":   # review: the same place some pictures long, a moment apart (ReviewGolden)
			await by("review_golden").film(self, arg("golden"))
		if arg("wet") != "":   # review: grass, water and wet ground at an hour and in a weather (ReviewWet)
			await by("review_wet").pictures(self, arg("wet"))
			get_tree().quit()
			return
		if arg("film") != "":
			await by("review").film(self, arg("film"))
			get_tree().quit()
			return
		if arg("survey") != "":
			await by("review").survey(self, arg("survey"))
			get_tree().quit()
			return
		_follow_now()
		get_viewport().get_texture().get_image().save_png(arg("shot"))
		# --frames=N --every=S: a film strip of the same view (shot_1.png ...), optionally --follow=<building id> a worker
		for k in int(arg("frames", "0")):
			RenderingServer.render_loop_enabled = false
			await get_tree().create_timer(float(arg("every", "0.5")), true, false, true).timeout
			_follow_now()
			RenderingServer.render_loop_enabled = true
			for q in 3:
				await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(arg("shot").replace(".png", "_%d.png" % (k + 1)))
		print("STATE ", by("demo").state(self))
		get_tree().quit()

var walk: Walk
var outline: Outline          # the line round what is chosen
var moments: Moments
var album: AlbumWatch
var year: Year
var small: SmallLife          # doves, egrets, a kingfisher ...: the small animals (null in a short run)
var _followed: Agents.Unit
## Review: keeps the camera on one villager — the first who works at the building id given by --follow (or "any").
func _follow_now() -> void:
	var want := arg("follow")
	if want == "":
		return
	if want == "carrier":   # site: whoever is carrying or building just now (--nth=1: the second of them)
		var c = game.works.crew()
		if not c.is_empty():
			_followed = c[mini(int(arg("nth", "0")), c.size() - 1)]
	elif want == "water":   # whoever is out for the household's water (--nth=1: the second of them)
		var out: Array = game.homewater.trips.keys()
		if not out.is_empty() and (_followed == null or not out.has(_followed)):
			_followed = out[mini(int(arg("nth", "0")), out.size() - 1)]
	elif want == "foe":   # a raider or the tiger, once it is in a fight
		if _followed == null or not is_instance_valid(_followed.node) or _followed.dead or not _followed.fighter:
			for u: Agents.Unit in game.agents.foes:
				if _followed == null or not is_instance_valid(_followed.node) or _followed.dead or u.fighter:
					_followed = u
				if u.fighter:
					break
	elif _followed == null or not is_instance_valid(_followed.node):
		var skip := int(arg("nth", "0"))
		for u: Agents.Unit in game.agents.heroes if want == "hero" else (game.agents.kin if want == "child" or want == "elder" else game.agents.folk):
			if u.node.visible and (want == "any" or want == "hero" or (want == "child" and u.age == 0) or (want == "elder" and u.age == 2) or (u.work != null and u.work.id == want)):
				_followed = u
				skip -= 1
				if skip < 0:
					break
	if _followed != null:
		var at := _followed.node.global_position
		rig.target = Vector3(at.x, 0, at.z)
		rig._has_goal = false

const SLOW_FPS := 24.0
var _scales := PaintPace.USUAL     # the sizes the land may be painted at here...
var _points := 0.0            # ...in a window of so many points
var _pic := 0.0               # seconds a picture, smoothed...
var _pic_top := 0.0           # ...and what it was before the land was painted coarser (0: that has been looked at)
var _in_vain := 0.0           # seconds for which that is not tried again: it had brought nothing

func _fit_scales() -> void:
	var size := Vector2(get_window().size)
	_points = size.x * size.y
	_scales = PaintPace.steps(_points)
	_auto_scale = PaintPace.first(_points, RenderingServer.get_video_adapter_name()) if _measure_speed else 0
	_pic_top = 0.0
	_in_vain = 0.0

## Keep shadows, materials, post-processing and native UI.
## Step down after sustained overruns, then probe upward less often after a
## failed recovery. This setting belongs to the current session, never the save.
func _scale_step(seconds: float, target: float) -> bool:
	if seconds <= 0.0 or seconds > 0.25:
		_under = 0.0
		_healthy = 0.0
		_frame_cost = 0.0
		_pic = 0.0
		return false
	_pic = seconds if _pic == 0.0 else lerpf(_pic, seconds, 1.0 - exp(-seconds * 3.0))
	_in_vain = maxf(0.0, _in_vain - seconds)
	var cost := minf(seconds * target, 2.0)
	_frame_cost = cost if _frame_cost == 0.0 else lerpf(_frame_cost, cost, 1.0 - exp(-seconds * 3.0))
	_scale_wait = maxf(0.0, _scale_wait - seconds)
	if _scale_wait > 0.0:
		return false
	_under = _under + seconds if _frame_cost > 1.1 else 0.0
	_healthy = _healthy + seconds if _frame_cost < 1.035 else 0.0
	if _under > 1.8 and _auto_scale < _scales.size() - 1 and _in_vain <= 0.0:
		if _auto_scale == 0:
			_pic_top = _pic
		_auto_scale += 1
	elif _under > 1.8 and _pic_top > 0.0 and _auto_scale > 0 and _pic > _pic_top * 0.95:   # all the way down, and no quicker for it: it is not the points
		_auto_scale = 0
		_pic_top = 0.0
		_in_vain = 240.0
	elif _healthy > _retry and _auto_scale > 0 and PaintPace.at <= 0.0:
		_auto_scale -= 1
		_retry = minf(96.0, _retry * 2.0)
	else:
		if _auto_scale == 0 and _healthy > 30.0:
			_retry = 12.0
		return false
	_scale_wait = 3.0
	_healthy = 0.0
	_under = 0.0
	return true

## All through the game, since a kampung that ran well when it was small may not once it is a town: when two stretches of
## six seconds in a row run slowly on fine graphics, switch to the smooth setting. Never once the player has chosen for themselves:
## then the land may be painted a little coarser, and the pictures be given an even beat (PaintPace), but all that is in it stays.
func _speed_check() -> void:
	if not _measure_speed or Prefs.low or not playing or _bot or Loading.busy:
		_fps_from = 0
		PaintPace.let_go()
		return
	var now := Time.get_ticks_usec()   # real time: the game's own runs at 1x, 2x, 3x or not at all
	var gap := now - _fps_at
	_fps_at = now
	if _fps_from == 0 or gap > 3000000:   # just begun, or back from another app
		_fps_from = now
		_fps_n = 0
		_slow = 0
		return
	if not Stumble.off.has("bloom"):   # (off: this phone keeps its own size)
		var size := get_window().size
		if size.x * size.y > 0 and absf(size.x * size.y - _points) > _points * 0.15:   # another window than it was
			_fit_scales()
			get_viewport().scaling_3d_scale = _scales[_auto_scale]
		if _scale_step(gap * 0.000001, Anim.wanted_fps()):
			get_viewport().scaling_3d_scale = _scales[_auto_scale]
	var spent := _auto_scale == _scales.size() - 1 or _in_vain > 0.0
	if _beats:
		PaintPace.judge(gap * 0.000001, DisplayServer.screen_get_refresh_rate(), spent)
	if Prefs.by_hand:
		_fps_from = now
		_fps_n = 0
		_slow = 0
		return
	_fps_n += 1
	var secs := (now - _fps_from) / 1000000.0
	if secs < 6.0:
		return
	_slow = _slow + 1 if _fps_n / secs < SLOW_FPS and spent else 0
	_fps_from = now
	_fps_n = 0
	if _slow < 2:
		return
	if await QualityTurn.to(self, true):
		ui.notes.news(L.t("auto_low"), 0)

var _turns_ok := false
var _pic_at := 0         # the picture before this one (usec)...
var _pic_people := 0     # ...and what Agents.prof stood at

## Whether those nobody sees are thought through less often (Turns): only in a player's own kampung on a screen.
func _judge_turns() -> void:
	var now := Time.get_ticks_usec()
	var gap := now - _pic_at
	_pic_at = now
	var people := Agents.prof - _pic_people
	_pic_people = Agents.prof
	Turns.allowed = _turns_ok and playing and not _bot and game.run == null
	Turns.judge(gap * 0.000001, people * 0.000001, Anim.wanted_fps(), Prefs.low)
	if Ahead.wanted():
		Ahead.tick(game, minf(gap * 0.000001, 0.2))

## Art review mode: models in rows under the real light, no world and no interface.
func _sheet() -> void:
	rig = CamRig.new()
	rig.enabled = false
	add_child(rig)
	sky = DaySky.new()
	add_child(sky)
	sky.setup(rig.cam)
	sky.t = float(arg("t", "0.3"))
	sky.speed = 0.0
	var vs := get_viewport().get_visible_rect().size
	var fit: Array = by("review_customs").strip(self, arg("customs"), vs.x / vs.y) if arg("customs") != "" else by("sheet").build(self, arg("sheet"), vs.x / vs.y)
	rig.set_process(false)
	rig.target = fit[0]
	rig.zoom = float(arg("zoom")) if arg("zoom") != "" else float(fit[1])
	if arg("at") != "":
		var p := arg("at").split(",")
		rig.target = Vector3(float(p[0]), 0, float(p[1]))
	rig.refresh()
	get_viewport().msaa_3d = Viewport.MSAA_4X
	set_process(false)
	for k in 6:
		sky.apply(0.016)
		await RenderingServer.frame_post_draw
	if arg("shot") != "":
		get_viewport().get_texture().get_image().save_png(arg("shot"))
		for k in int(arg("frames", "0")):   # --frames=N --every=S: a film strip of it, as in the village
			await get_tree().create_timer(float(arg("every", "0.5")), true, false, true).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(arg("shot").replace(".png", "_%d.png" % (k + 1)))
	get_tree().quit()

## Settle a new kampung at place n: swap the land if it is another one, then start from nothing. The kampung that was
## played until now is kept among the player's others (Shelf). False when it could not be kept: it then plays on.
func found(n: int) -> bool:
	var was := Shelf.title({"name": game.story.name, "site": Terrain.site_id}) if game.settled else ""
	var kept := put_away()
	if kept == "":
		ui.toast(L.t("kp_full", [Shelf.ROOM]) if Shelf.full() else L.t("save_failed"), 1)
		return false
	var paced := false
	if n != Terrain.site_id or not Terrain.wild_on:
		paced = Loading.cover(get_tree(), "enter", L.t("s_" + str(Terrain.SITES[n]["id"])))
		if paced:   # the new land is laid out behind the loading screen, with a frame between its pieces
			process_mode = Node.PROCESS_MODE_DISABLED
			get_viewport().disable_3d = true   # (under the cover only the cover is drawn)
			await Loading.step("land")
		Terrain.wild_on = arg("wild") != "0" and arg("demo") == "" and arg("placed") == ""   # a new kampung begins in the jungle
		Terrain.use_site(n)
		var old := terrain
		old.visible = not paced
		terrain = Terrain.new()
		terrain.sun = sky.sun
		add_child(terrain)
		if not terrain.whole:
			await terrain.built
		game.terrain = terrain   # game, agents and ui all look the land up here
		year.terrain = terrain   # ...and the flowers before a feast are set out on it
		rig.stand_on(terrain)   # ...and the turned view looks over its hills, not the old one's
		old.queue_free()
		await Loading.step("village")
	else:
		terrain.set_cleared([])
		for d in terrain.deposits:
			terrain.set_deposit_used(d.x, d.y, false)
	var left := cloud.code
	cloud.retire()   # the new kampung gets a code of its own; the cloud keeps the old one
	game.reset_game()
	ui.notes.clear()   # (what the last kampung still had to say)
	start_play()
	ui.tutor.begin()   # the first guide, or the offer of it
	if paced:
		process_mode = Node.PROCESS_MODE_INHERIT
		get_viewport().disable_3d = false
		if Warm.wanted():
			await Warm.up(self, get_viewport().get_camera_3d(), terrain)
		Loading.done()
	if left != "":
		ui.notes.news(L.t("cloud_left", [Cloud.pretty(left)]), 0)
	if kept != "none":
		ui.notes.news(L.t("kp_kept", [was]), 0)
	if Terrain.boats():   # boats: how one gets about in a land of many rivers
		ui.notes.news(L.t("boats_hint"), 1)
	return true

# ---------- the player's kampungs (Shelf) ----------

## True when the player's own kampung is the one loaded and it is being saved (not a short run, not a check).
func _own() -> bool:
	return game.settled and not Game.SAVE_OFF and SaveFile.slot == ""

## The kampung being played goes among the others, and its cloud code with it. Its name there, "none" when there is
## no kampung to keep, "" when it could not be kept (no room on the shelf or on the device): nothing has changed then.
func put_away() -> String:
	if not _own():
		return "none"
	if Shelf.full():
		return ""
	var id := Shelf.put(game.save_game(), cloud.mine())
	if id != "":
		cloud.leave()
	return id

## The game starts again from the save on this device; `then` "play": straight into the kampung, past the title.
func _restart(then := "", name_ := "") -> void:
	RunUI.after = then
	Game.SAVE_OFF = true          # nothing may write the kampung that was played over the file while we restart
	Engine.time_scale = 1.0
	_reload(name_)

## Loading: the shapes of the people and buildings in the save that is about to be read are made ahead, a few at a
## time with a picture drawn in between. Reading the save then finds them made (Chars and Models keep every shape
## they have built) and is short. Nothing of the kampung itself is touched here, and a save that cannot be read is left to Game.
func _warm() -> void:
	if Game.SAVE_OFF or not SaveFile.exists():
		return
	var d := SaveFile.newest()
	var seen := {}
	var t := Time.get_ticks_msec()
	var ids: Array[String] = []   # the buildings in the order the game will have them (Game._load_from)
	for e: Variant in (d.get("blds") if typeof(d.get("blds")) == TYPE_ARRAY else []):
		if typeof(e) == TYPE_ARRAY and (e as Array).size() > 0 and typeof(e[0]) == TYPE_STRING and D.B.has(e[0]):
			ids.append(e[0])
	# the people, as the save remembers them: [community, woman, outfit index, name, household, where they
	# work, ...] (Agents.remember), in their own dress and in that of their work (Agents._kind)
	for e: Variant in (d.get("folk") if typeof(d.get("folk")) == TYPE_ARRAY else []):
		if typeof(e) != TYPE_ARRAY or (e as Array).size() < 3 or typeof(e[0]) != TYPE_STRING or not D.COMM_INFO.has(e[0]) or not _num(e[1]) or not _num(e[2]):
			continue
		var kind: String = D.COMM_INFO[e[0]]["f" if bool(e[1]) else "m"]
		var at := int(e[5]) if (e as Array).size() > 5 and _num(e[5]) else -1
		match ids[at] if at >= 0 and at < ids.size() else "":
			"jeti": kind = "nelayan"
			"pemburu": kind = "pemburu"
			"lombong": kind = "pelombong"
			"kedai":
				if e[0] == "cina":
					kind = "nyonya" if bool(e[1]) else "baba"
		var own: String = D.COMM_INFO[e[0]]["f" if bool(e[1]) else "m"]
		var garb := str(e[12]) if (e as Array).size() > 12 and typeof(e[12]) == TYPE_STRING and kind == own else ""   # an outfit set (Outfits)
		var key := "%s:%d:%s:%s" % [kind, int(e[2]), own, garb]
		if seen.has(key) or not Chars.COSTUMES.has(kind):
			continue
		seen[key] = true
		Chars._meshes(kind, int(e[2]), 1, garb, own)
		if Time.get_ticks_msec() - t > 50:
			await Loading.step("village")
			t = Time.get_ticks_msec()
	var list: Variant = d.get("blds")
	if typeof(list) != TYPE_ARRAY:
		return
	for e: Variant in list:
		if typeof(e) != TYPE_ARRAY or (e as Array).size() < 5 or typeof(e[0]) != TYPE_STRING or not D.B.has(e[0]) or not _num(e[1]) or not _num(e[4]):
			continue
		if int(e[1]) < 1 or int(e[1]) > D.max_lvl(e[0]):
			continue
		var key := "%s:%d:%d" % [e[0], int(e[1]), int(e[4])]
		if seen.has(key):
			continue
		seen[key] = true
		Models.mesh(e[0], 1, int(e[4]))            # (every building is first put down as it is when new...
		Models.mesh(e[0], int(e[1]), int(e[4]))    # ...and then raised to what it has become)
		if D.FRUIT.has(e[0]):
			Models.bare(e[0], 1)
			Models.bare(e[0], int(e[1]))
		if Time.get_ticks_msec() - t > 50:
			await Loading.step("village")
			t = Time.get_ticks_msec()

static func _num(v: Variant) -> bool:
	return typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT or typeof(v) == TYPE_BOOL

## Everything is built again from what is on this device, behind the loading screen (Loading) where there is one:
## it is on the glass before the long work begins, and it lives through the change of scene. `name_`: what it says
## is being opened (nothing: the game's own name).
func _reload(name_ := "") -> void:
	PaintPace.let_go()   # (Boot keeps the limit it finds)
	if Loading.cover(get_tree(), "enter", name_ if name_ != "" else L.t("title")):
		process_mode = Node.PROCESS_MODE_DISABLED   # the kampung that is left stands still
		await get_tree().process_frame
	get_tree().reload_current_scene()

## Goes over to another of the player's kampungs: the present one is put among the others, the chosen one takes its
## place, and the game starts again from it. False when that could not be done: everything is then as it was.
func open_kampung(id: String) -> bool:
	var e := Shelf.entry(id)
	if e.is_empty() or Shelf.parse(e["save"]).is_empty() or SaveFile.slot != "" or Game.SAVE_OFF:
		return false
	var mine := cloud.mine()
	var kept := "none"
	if _own():   # (one goes and one comes: no room is needed)
		kept = Shelf.put(game.save_game(), mine)
		if kept == "":
			return false
	mine = cloud.leave()
	if not SaveFile.replace(e["save"]):
		if kept != "none":
			Shelf.remove(kept)
		cloud.resume(mine)
		return false
	cloud.resume(Shelf.in_cloud(e))   # (first the code: stopped in between, the copy left on the shelf is cleared away)
	Shelf.remove(id)
	_restart("play", Shelf.title(e))
	return true

## Deletes one of the kampungs that wait. What it had in the cloud stays there, under its code.
func drop_kampung(id: String) -> bool:
	var e := Shelf.entry(id)
	if not Shelf.remove(id):
		return false
	if not e.is_empty():
		cloud.remember(e["code"])
		Album.forget(e["kid"], game.kid)   # its pictures go with it
	return true

## Deletes the kampung being played. The one played last among the others takes its place; when there is none, the
## game starts again at the choice of places.
func drop_current() -> void:
	if SaveFile.slot != "" or Game.SAVE_OFF:
		return
	cloud.retire()
	Game.SAVE_OFF = true   # from here on nothing writes it back
	Album.forget(game.kid)
	for l: Dictionary in Shelf.list():
		var e := Shelf.entry(l["id"])
		if e.is_empty() or Shelf.parse(e["save"]).is_empty() or not SaveFile.replace(e["save"]):
			continue
		cloud.resume(Shelf.in_cloud(e))
		Shelf.remove(e["id"])
		_restart("play", Shelf.title(e))
		return
	SaveFile.clear()
	_restart()

func start_play() -> void:
	playing = true
	game.settled = true
	rig.enabled = true
	sfx.start()
	var ist := game.find("istana")
	var view: Array = Terrain.site()["view"]
	rig.zoom = view[2]
	rig.focus(ist.center() + Vector3(view[0], 0, view[1]))
	if game.run != null:
		ui.show_brief()
	else:
		ui.show_offline()

## Leaves the player's kampung for a short run: a new one of the challenge `which`, or with "" the one that was left
## unfinished. The game starts again from the run's own save (Cabaran).
func go_run(which: String) -> void:
	if playing:
		game.save_game()
	SaveFile.slot = "run"
	if which != "":
		SaveFile.clear()
		Cabaran.pending = which
	Game.SAVE_OFF = true   # nothing more is written on the way out
	Engine.time_scale = 1.0
	_reload(Cabaran.title(which if which != "" else Cabaran.unfinished()))

## The kampung has been on the screen for a moment: this start is a good one (Stumble).
func _stood() -> void:
	if not Stumble.on:
		return
	while Loading.up():
		await get_tree().process_frame
	for k in 20:
		await get_tree().process_frame
	Stumble.whole()
	Diag.note("start whole, fps limit %d%s" % [Engine.max_fps, (", " + Stumble.ladder() if Stumble.ladder() != "" else "")])
	if "--stumble" in OS.get_cmdline_user_args() and arg("shot") == "":
		get_tree().quit()

## Back to the player's own kampung (a run that is not over waits where it was left).
func go_home() -> void:
	if playing:
		game.save_game()
	SaveFile.slot = ""
	Cabaran.pending = ""
	Game.SAVE_OFF = true
	Engine.time_scale = 1.0
	_reload()

func apply_quality() -> void:
	var low := Prefs.low
	PaintPace.let_go()
	QualityTurn.seen(Prefs.low)
	_fit_scales()
	_scale_wait = 3.0
	_under = 0.0
	_healthy = 0.0
	_frame_cost = 0.0
	_retry = 12.0
	var no := Stumble.off   # (what this phone falls over: empty everywhere else)
	sky.sun.shadow_enabled = not low and not no.has("shadows")
	sky.post_layer.visible = not low and not no.has("finish")
	sky.env.fog_enabled = not no.has("fog")
	fx.set_low(low)
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED if low or no.has("bloom") else ScreenCare.edges(Viewport.MSAA_2X)
	get_viewport().scaling_3d_scale = 0.5 if no.has("size") else (1.0 if no.has("bloom") else (0.75 if low else _scales[_auto_scale]))

func _process(dt: float) -> void:
	_cloud_tick(dt)
	sky.apply(dt)
	_speed_check()
	if game != null:
		_judge_turns()
	if game != null and playing:
		game.glim.follow(minf(dt / Engine.time_scale, 0.1) if Engine.time_scale > 0.0 else 0.016)
	if moments != null:
		moments.tick(minf(dt / Engine.time_scale, 0.1) if Engine.time_scale > 0.0 else 0.016)
	if album != null:
		album.tick(minf(dt / Engine.time_scale, 0.1) if Engine.time_scale > 0.0 else 0.016)
	if _bot:
		_bot_t += dt
		_bot_end += dt
		if _bot_t > _bot_every:
			var us := Time.get_ticks_usec()
			by("demo").bot(self, _bot_t)   # (the time that has really passed, or its clock runs slow)
			_bot_t = 0.0
			by("demo").bot_us += Time.get_ticks_usec() - us
		if game.run != null and game.run.over != "" and arg("shot") == "":   # checks: a short run ends the auto-player's game
			print("SITE ", game.piles.report())
			print("RUN %s %s medal=%d t=%d day=%d tasks=%d/%d pop=%d" % [game.run.id, game.run.over, game.run.medal, int(game.run.t), game.day, game.quest, game.run.tasks.size(), game.pop])
			_bot = false
			get_tree().quit()
			return
		if _bot_end > float(arg("bot")) and arg("shot") == "":
			print("SITE ", game.piles.report())
			print("STATE ", by("demo").state(self))
			if game.homewater.on():
				print("HOMES ", game.homewater.report())
			print("STORY ", by("demo").tale(self))
			_bot = false
			get_tree().quit()
	if not playing and ui != null and ui.title != null:
		_spin += dt
		rig.target = Vector3(Terrain.N * 0.5 + sin(_spin * 0.08) * 4.0, 0, Terrain.N * 0.46 + cos(_spin * 0.1) * 3.0)

func _on_tap(sp: Vector2) -> void:
	if not playing:
		return
	if moments != null and moments.tap_spent():   # the tap that ended sitting back: the screen is back, and that is all
		return
	if not ui.placing.is_empty():
		ui.place_tap(sp)
		return
	var hit = game.agents.pick(sp, rig)
	if not hit.is_empty():
		var u: Agents.Unit = hit[1]
		match hit[0]:
			"kancil":
				sfx.play("coin")
				game.agents.catch_kancil()
			"foe":
				if game.agents.rally(u):
					sfx.play("alarm")
				else:
					ui.toast(L.t("need_troops"), 1)
			"beast":
				var ok := false
				for b in game.blds:
					if b.id == "pemburu" and b.workers > 0:
						ok = true
				if ok or game.hero_lvl("jaafar") > 0:
					game.agents.mark(u)
					sfx.play("tap")
					ui.toast(L.t("marked"), 0)
				else:
					ui.toast(L.t("need_hunter"), 1)
		return
	var bt: BoatTrips.Boat = game.boats.pick(sp, rig) if walk.mode == "" else null   # the landing boat: who is aboard, where it is going
	if bt != null and not ui.sheet.visible and (bt.state != "moor" or game.agents.pick_person(sp, rig) == null):
		sfx.play("tap")
		var c: Array = game.boats.card(bt)
		Later.of("card_view").show_page(ui, {"icon": "perahu", "name": c[0], "line": c[1], "body": "", "extra": c[2]})
		return
	var man = game.agents.pick_person(sp, rig)
	if small != null and not ui.sheet.visible and small.tap(sp, man):   # an animal (and nobody nearer to the finger): its name in a small line
		sfx.play("tap")
		return
	if man != null and not ui.sheet.visible:
		sfx.play("tap")
		if walk.bubbles.why.hurry(man):   # (they are in the middle of explaining something: the next line at once)
			return
		walk.open(man)
		return
	if walk.mode != "":
		walk.close()
		return
	var p := rig.ground_at(sp)
	var t := Vector2i(int(floor(p.x)), int(floor(p.z)))
	var b: Game.Bld = game.occ.get(t, null)
	if b == null:
		# tall buildings cover the tiles behind them: try where the tap would hit at roof height
		var p2 := p + rig.dir() * (0.9 / rig.dir().y)
		var t2 := Vector2i(int(floor(p2.x)), int(floor(p2.z)))
		var b2: Game.Bld = game.occ.get(t2, null)
		if b2 != null and b2.id not in ["jalan", "sawah", "taman"] and not D.is_decor(b2.id):   # tools: decorations are low
			b = b2
	if b != null:
		sfx.play("tap")
		if not ui.pui.pick(b):   # (while the town is being rearranged a tap picks the building up)
			ui.open_info(b)
	elif ui.sheet.visible:
		ui.close_sheet()

## Back on a phone and Escape on a computer: one step a press. What lies on top first, then a game in hand, the villager
## walked or watched. False: nothing was open (Back then leaves the game, Escape does nothing).
func _step_back() -> bool:
	return (ui != null and ui.step_back()) or (walk != null and walk.back())

## Everything the player does, before anybody else hears of it: sitting back ends at any touch (Moments).
func _input(ev: InputEvent) -> void:
	if moments != null and game != null and not Loading.busy:
		moments.heard(ev)

func _unhandled_key_input(ev: InputEvent) -> void:
	if Desk.key(ev):
		get_viewport().set_input_as_handled()
		return
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode == KEY_ESCAPE and game != null and not Loading.busy:
		if _step_back():
			get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if game == null or Loading.busy:   # a kampung half put together: Back does nothing, closing saves nothing
		if what == NOTIFICATION_WM_CLOSE_REQUEST and Loading.busy:
			get_tree().quit()
		return
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if what == NOTIFICATION_WM_GO_BACK_REQUEST and _step_back():
			return
		game.save_game()
		get_tree().quit()
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_save_leaving()
		if what == NOTIFICATION_APPLICATION_PAUSED:
			Diag.note("paused, window %s" % [get_window().size])
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		Diag.note("resumed, window %s" % [get_window().size])
		if care != null:
			care.back()

## The player looks away: the kampung is saved, once. A browser says it up to three times when its page is left (focus
## gone, hidden, left) with no frame in between, so nothing can have changed since the first.
var _away_frame := -1
var _away_text := ""   # what was written then ("": nothing)
func _save_leaving() -> void:
	if _away_frame == Engine.get_process_frames():
		return
	_away_frame = Engine.get_process_frames()
	_away_text = game.save_game() if playing and game != null and not Loading.busy else ""

## In a browser the page says when it is left: hidden (also when a phone goes to another app), reloaded or closed.
var _page_told: JavaScriptObject   # kept alive for the page
func _hear_page() -> void:
	if not SaveFile.in_page():
		return
	_page_told = JavaScriptBridge.create_callback(_page_left)
	JavaScriptBridge.get_interface("document").addEventListener("visibilitychange", _page_told)
	JavaScriptBridge.get_interface("window").addEventListener("pagehide", _page_told)

func _page_left(args: Array) -> void:
	SaveFile.page_left = str(args[0].type) == "pagehide" or str(JavaScriptBridge.get_interface("document").visibilityState) == "hidden"
	if not SaveFile.page_left:
		return   # (it came back)
	_save_leaving()
	if _away_text != "":
		SaveFile.leave_in_page(_away_text)
		_away_text = ""

func _exit_tree() -> void:
	if _page_told != null:   # (the game starts again: the page must not call one that is gone)
		JavaScriptBridge.get_interface("document").removeEventListener("visibilitychange", _page_told)
		JavaScriptBridge.get_interface("window").removeEventListener("pagehide", _page_told)
		_page_told = null

## A kampung fetched from the cloud takes the place of the one on this device; the game then starts again from it.
## The one on this device is kept among the player's others, unless it is the same kampung and no further on, or
## there is no room among them (the player is told so beforehand). False when either of the two could not be written: the
## old kampung then plays on, under its own code.
func adopt_save(text: String) -> bool:
	var mine := cloud.mine()
	var d := Shelf.parse(text)
	var same: bool = d.is_empty() or str(d.get("kid", "")) == game.kid or (cloud.code != "" and str(cloud._pulled.get("code", "")) == cloud.code)
	var kept := "" if same else put_away()
	if kept == "" and not same and not Shelf.full():
		return false
	if kept == "" or kept == "none":
		kept = ""
		if same and not cloud.newer and _own() and not d.is_empty() and not Shelf.full() and (game.day > int(d.get("day", 1)) or game.blds.size() > (d["blds"] as Array).size()):
			var here := Shelf.parse(game.save_game())   # an older copy of this kampung: the one here is kept as another, without a code
			here["kid"] = Shelf.new_id()
			kept = Shelf.put(JSON.stringify(here))
			if kept == "":
				return false
			Album.copy(game.kid, here["kid"])
		cloud.retire()   # before the file changes: stopped in between, a kampung without a code harms nothing in the cloud
	if not SaveFile.replace(text):
		if kept != "":
			Shelf.remove(kept)
		cloud.resume(mine)
		return false
	cloud.keep()
	Game.SAVE_OFF = true          # nothing may write the old kampung over the new file while we restart
	Engine.time_scale = 1.0
	_reload(Shelf.place(d) if d.has("site") else "")
	return true

## With a kampung code, the cloud copy is refreshed every few minutes of play.
func _cloud_tick(dt: float) -> void:
	if cloud == null or cloud.code == "" or cloud.newer or not cloud.available() or not playing or Game.SAVE_OFF or game.run != null:
		return
	_cloud_t += dt / maxf(Engine.time_scale, 0.01)
	if _cloud_t > 300.0 and not cloud.busy:
		_cloud_t = 0.0
		cloud.push(game.save_game())
		var r: Array = await cloud.saved
		if r[2] == "newer":
			ui.notes.news(L.t("cloud_newer"), 1)
