extends SceneTree
## One minute of the game's own sound at one view of the big demo town, for when nobody can listen. The engine's
## movie writer mixes the sound of every picture into the film; tools/sound_views.sh runs the six views, cuts the
## minute out of each film and draws its loudness and its spectrum (tools/audio/check.py view).
##   xvfb-run -a godot --path game --rendering-driver opengl3 --audio-driver Dummy --resolution 160x120 --fixed-fps 20 \
##       --write-movie OUT.avi --script ../tools/sound_views.gd -- --fresh --demo=city --steady=20 --seed=1 --view=beach_day
## Views: beach_day, river_night, market_noon, forest_afternoon, rain_evening, far_dawn.
## The film's last MINUTE seconds are the view (the kampung is built and the sound settles before that).

const FPS := 20          # pictures to the second (the same as --fixed-fps and --steady in tools/sound_views.sh)
const SETTLE := 14.0     # seconds before the minute: the beds and the music come in, the people take their places
const MINUTE := 60.0

func _initialize() -> void:
	_run.call_deferred()

func _arg(name_: String, def := "") -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--" + name_ + "="):
			return a.substr(name_.length() + 3)
	return def

## The middle of a building of that kind (the first there is of the kinds named), or of the kampung.
func _at(g: Game, ids: Array) -> Vector3:
	for id: String in ids:
		var b: Game.Bld = g.find(id)
		if b != null:
			return b.center()
	return Vector3(Terrain.N * 0.5, 0.0, Terrain.N * 0.46)

## The view stays where it is put: whatever the game last asked the camera to glide to is forgotten.
func _hold(rig: CamRig, where: Vector3, zoom: float) -> void:
	rig.set("_has_goal", false)
	rig.set("_zoom_goal", -1.0)
	rig.target = where
	rig.zoom = zoom
	rig.aim = Vector3.ZERO
	rig.tight = 1.0

## With --watch=1: every second, at once and unbuffered, how much the engine holds (to find what grows).
func _watch(k: int) -> void:
	if _arg("watch") != "" and k % FPS == 0:
		printerr("WATCH %3d s: %.0f MB, %d objects, %d nodes, %d orphans" % [k / FPS, OS.get_static_memory_usage() / 1048576.0,
				Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)])

func _run() -> void:
	var view := _arg("view", "beach_day")
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	while main.ui == null or main.moments == null or main.rig.target.x == 0.0 or not main.playing:
		await process_frame
	var g: Game = main.game
	var sky: DaySky = main.sky
	var rig: CamRig = main.rig
	var sfx: Sfx = main.sfx
	main.moments.on = false          # the camera stays where it is put
	Prefs.sound = true
	Prefs.music = true
	Prefs.low = false
	Prefs.vol_sound = 1.0
	Prefs.vol_music = 1.0
	if not sfx.started:
		sfx.start()
	sfx.apply()
	RenderingServer.render_loop_enabled = false   # only the sound is wanted
	var mid := Terrain.N * 0.5
	var wood := Vector3(mid, 0.0, 3.0)
	var deepest := 0.0
	for j in Terrain.N:
		for i in Terrain.N:
			var d := Terrain.forest(i + 0.5, j + 0.5, true)
			if d > deepest:
				deepest = d
				wood = Vector3(i + 0.5, 0.0, j + 0.5)
	var t := 0.25
	var rain := 0.0
	var zoom := 6.0
	var where := Vector3(mid, 0.0, Terrain.SEA_Z - 0.8)
	match view:
		"beach_day":
			t = 0.2
		"river_night":
			t = 0.75
			var z := maxf(20.0 * Terrain.K, float(Terrain.site()["z0"]) + 8.0 * Terrain.K)
			where = Vector3(Terrain.river_x(z) + float(Terrain.site()["half"]) + 0.5, 0.0, z)
		"market_noon":
			t = 0.25
			zoom = 5.0
			where = _at(g, ["tukar", "kedai", "pasar", "gerai"])
		"forest_afternoon":
			t = 0.34
			where = wood
		"rain_evening":
			t = 0.47
			rain = 1.0
			zoom = 7.0
			where = _at(g, ["rumah", "istana"])
		"far_dawn":
			t = 0.985
			zoom = Terrain.N * 0.9
			where = Vector3(mid, 0.0, Terrain.N * 0.46)
		_:
			print("bad: there is no view ", view)
			quit(1)
			return
	sky.t = t
	sky.speed = 0.0                  # the hour is held, so that the minute is all of one kind
	if rain > 0.0:
		sky.raining = true
		sky.rain_left = 600.0
		sky.set("_peak", DaySky.STORM)
		sky.rain_strength = rain
		sky.overcast = 1.0
		sky.set("_lightning_in", SETTLE + 6.0)
	_hold(rig, where, zoom)
	print("VIEW %s: at %.1f, %.1f, zoom %.1f, hour %.2f, rain %.1f, place %s" % [view, where.x, where.z, zoom, t, rain, Terrain.site()["id"]])
	for k in int(SETTLE * FPS):
		await process_frame
		_hold(rig, where, zoom)      # (the game's own opening look at the kampung is not wanted)
		_watch(k - int(SETTLE * FPS))
	var most := 0
	sfx.heard.clear()
	sfx.tracing = true
	for k in int(MINUTE * FPS):
		await process_frame
		_hold(rig, where, zoom)      # (nobody moves it)
		_watch(k)
		var m := sfx.mix()
		most = maxi(most, int(m["voices"]))
		if k % (10 * FPS) == 0:
			var beds: Dictionary = m["beds"]
			var names: Array = beds.keys()
			names.sort_custom(func(a: String, b: String) -> bool: return float(beds[a]) > float(beds[b]))
			var line := ""
			for n: String in names:
				if float(beds[n]) > 0.003:
					line += "%s %.2f  " % [n.trim_prefix("amb_"), beds[n]]
			print("VIEW %s %2d s: %s| music %s | %d buildings heard, %d one-shots sounding" % [view, k / FPS, line, m["music"], sfx.voices().size(), m["shots"]])
	var count := {}
	for e: Array in sfx.heard:
		count[e[0]] = int(count.get(e[0], 0)) + 1
	var names := count.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return int(count[a]) > int(count[b]) or (int(count[a]) == int(count[b]) and a < b))
	var shots := ""
	for n: String in names:
		shots += "%s x%d  " % [n, count[n]]
	print("VIEW %s one-shots in the minute: %d: %s" % [view, sfx.heard.size(), shots])
	var heard := ""
	for v: Dictionary in sfx.voices():
		heard += "%s %.2f  " % [v["id"], v["gain"]]
	print("VIEW %s buildings heard at the end: %s" % [view, heard if heard != "" else "none"])
	print("VIEW %s done: hour %.2f, at most %d voices at once, a bed or track began at no more than %.4f" % [view, sky.t, most, float(sfx.mix()["start"])])
	quit(0)
