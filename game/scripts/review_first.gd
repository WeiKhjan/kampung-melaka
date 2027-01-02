class_name ReviewFirst
extends RefCounted
## --check=first, with --loading=1 --stumble --warm and a folder of its own that is empty: the first start after an install, as on a phone.
## Whatever is drawn for the first time stops the picture (Warm). So it is all drawn once behind the loading screen; and then a town is
## played through what is new in the first minutes: a house is placed, somebody tapped on and followed, a house looked into, dusk,
## night, rain, a storm, the world out of somebody's own eyes at all these hours, the eve of a festival and its day. The engine writes every program that it has made into its store at once:
## what changes there meanwhile was not made ready. Needs a screen, a virtual one will do.
## And the figures of those who come next, which Ahead makes in pieces, are the same as those made in one go.

const LATE := 2   # so many may be forgotten. (Before there was Warm.once it was fifty and more)

var m: Node
var g: Game
var bad := PackedStringArray()
var _was := {}
var late := 0
var _drawn := 0

static func check(main: Node) -> void:
	var r := ReviewFirst.new()
	r.m = main
	r.g = main.game
	await r._all()
	for b: String in r.bad:
		print("bad: ", b)
	print("FIRST %s" % ("all well" if r.bad.is_empty() else "%d things wrong" % r.bad.size()))

func _ok(yes: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if yes else "FAIL", what])
	if not yes:
		bad.append(what)

func _wait(secs: float) -> void:
	for k in int(secs * 60.0):
		await _picture(k)

## (a software renderer takes half a second for a picture: every tenth is enough, nothing new is gone again so soon)
func _picture(k: int) -> void:
	RenderingServer.render_loop_enabled = k % 10 == 0   # (checks are played without drawing; here it is the drawing that matters)
	_drawn += int(k % 10 == 0)
	await m.get_tree().process_frame

## Every file of the engine's store and how large it is.
static func _store(dir := Stumble.CACHE) -> Dictionary:
	var out := {}
	if DirAccess.dir_exists_absolute(dir):
		for d in DirAccess.get_directories_at(dir):
			out.merge(_store(dir + "/" + d))
		for f in DirAccess.get_files_at(dir):
			out[dir + "/" + f] = FileAccess.get_size(dir + "/" + f)
	return out

## How many shaders were drawn in a way they had not been drawn in, since the last time it was asked.
func _count(what: String) -> int:
	var now := _store()
	var n := 0
	for f: String in now:
		if _was.get(f, -1) != now[f]:
			n += 1
			print("FIRST late: ", f.trim_prefix(Stumble.CACHE).get_slice("/", 1), " ", f.get_file().left(12))
	_was = now
	late += n
	print("FIRST %s: %d not made ready" % [what, n])
	return n

## Somebody is walked with the world seen out of their own eyes, looking to all sides at each of these hours. Everything in that picture
## lies behind a closed veil until it is drawn: of what it needs, nothing may be missing.
func _eyes(what: String, hours: Array) -> void:
	var who := _somebody(false)
	_ok(who != null, "there is somebody to walk")
	if who == null:
		return
	Prefs.told_eyes = true
	ReviewEyes.begin(m, who)
	for k in 40:
		if not (Eyes.on and m.walk.eyes.step == ""):
			await _wait(0.1)
	_ok(Eyes.on, "one looks out of their eyes")
	for h: float in hours:
		if h >= 0.0:
			m.sky.t = h
		for k in 4:
			ReviewEyes.look(m, 90.0 * k, -4.0)
			await _wait(0.4)
	var n := _count(what)
	_ok(n == 0, "%s: %d not made ready, none may be" % [what, n])
	var odd := ReviewEyes._plants_odd(m)
	_ok(odd == "", "and every plant stands there once: %s" % odd)
	m.walk.close()
	Prefs.eyes = false
	await _wait(1.0)

func _all() -> void:
	m._measure_speed = false   # (a software renderer would be taken for a slow phone, and Saver has programs of its own)
	Prefs.by_hand = true
	Prefs.sound = false
	m.get_viewport().scaling_3d_scale = 0.25   # (sixteen times less to paint, and the same programs for it)
	RenderingServer.directional_shadow_atlas_set_size(256, true)   # (and as much less for the shadows)
	m.get_viewport().positional_shadow_atlas_size = 256
	var drawn := Engine.get_frames_drawn()
	_ok(Warm.made >= 60, "%d kinds were drawn behind the loading screen, in %d ms" % [Warm.made, Warm.ms])
	var up := 0
	var numbers := 0
	for k in Warm.told.size():
		numbers += int(Warm.told[k][1] > 0)
		up += int(k > 0 and Warm.told[k - 1][1] >= 0 and (Warm.told[k][1] > Warm.told[k - 1][1] or Warm.told[k][1] < 0))
	_ok(up == 0 and (numbers > 0 or Warm.ms < 12000), "it said how long it still takes, and never more than before: %s" % [Warm.told.map(func(e: Array) -> String: return "%.0f s: %d" % [e[0] / 1000.0, e[1]])])
	_ok(not Warm.owed(), "and the next start does not do it again")
	_ok(Stumble.cold == "" and not Stumble.gentle and Stumble.ladder() == "", "nothing else is changed by it")
	_was = _store()
	_ok(_was.size() > 30, "%d files in the engine's store" % _was.size())
	await _wait(1.0)
	_count("the kampung")
	m.ui.open_build()
	await _wait(0.5)
	m.by("demo").rich(g)
	var what := ""
	for id: String in D.B:
		var at: Vector2i = m.by("demo").spot(g, id)
		if D.B[id]["cat"] != "decor" and int(D.B[id]["w"]) > 1 and g.can_build(id) == "" and g.can_place(id, at.x, at.y) == "":
			what = id
			m.rig.target = Vector3(at.x, 0.0, at.y)
			m.ui.start_place(id)
			m.ui.placing["i"] = at.x
			m.ui.placing["j"] = at.y
			m.ui._update_ghost()
			break
	await _wait(0.5)
	var n: int = g.blds.size() + g.works.jobs.size()
	var why := "nothing in hand" if m.ui.placing.is_empty() else "%s %s" % [g.can_place(what, m.ui.placing["i"], m.ui.placing["j"]), g.can_build(what)]
	m.ui.confirm_place()
	_ok(g.blds.size() + g.works.jobs.size() > n, "a building is placed: %s %s" % [what, why])
	await _wait(1.5)
	m.ui.cancel_place()
	m.ui.close_sheet()
	_count("a building is placed")
	var who := _somebody(false)
	_ok(who != null, "there is somebody to tap on")
	if who != null:
		m.rig.target = who.node.global_position
		m.rig.zoom = 9.0
		m.walk.open(who)
		await _wait(0.7)
		m.walk.follow()
		await _wait(2.0)
		m.walk.close()
	m.ui.open_info(g.find("istana"))
	await _wait(0.5)
	m.ui.close_sheet()
	_count("somebody tapped on and followed, the Palace chosen")
	who = _somebody(true)
	_ok(who != null, "there is somebody at work in a house")
	if who != null:
		m.walk.open(who)
		m.walk.follow()
		await _wait(2.5)
		m.walk.close()
	_count("a house looked into")
	await _eyes("the world out of one's own eyes", [0.2])
	var home: Game.Bld = g.find("istana")
	m.rig.target = Vector3(home.i + 2.0, 0.0, home.j + 2.0)   # (the middle of the town, where the lamps are)
	m.rig.zoom = 24.0
	await _wait(0.5)
	await _pass(0.42, 0.52, 1.5)
	_count("the golden hour")
	await _pass(0.52, 0.72, 2.5)
	_count("dusk")
	await _pass(0.72, 0.99, 2.0)
	_count("night and morning")
	m.sky._peak = m.sky.STORM
	m.sky.next_rain = 0.0
	await _wait(3.0)
	m.sky.heavy = true
	await _wait(3.0)
	_count("rain and a storm")
	await _eyes("one's own eyes in the rain", [-1.0])
	m.sky.heavy = false
	m.sky.rain_left = 0.0
	await _wait(3.0)
	_count("after the rain")
	m.sky.speed = 0.0
	await _eyes("one's own eyes in the evening and at night", [0.5, 0.56, 0.62, 0.8])
	m.sky.speed = 1.0
	g.fest.forced = "raya:eve"
	g.fest._day = -1
	await _pass(0.45, 0.6, 4.0)
	g.fest.forced = "raya"
	g.fest._day = -1
	m.sky.t = 0.02
	await _wait(3.0)
	for k in 40:   # (a busy machine needs longer)
		if g.fest.acts.is_empty():
			await _wait(1.0)
	_ok(not g.fest.acts.is_empty(), "the festival has begun")
	if not g.fest.acts.is_empty():
		m.rig.target = g.fest.scene_at()
		m.rig.zoom = 7.0
	await _wait(3.0)
	m.rig.zoom = 44.0
	await _wait(1.0)
	_count("a festival, its eve and its day")
	drawn = Engine.get_frames_drawn() - drawn
	_ok(drawn > 150 and drawn >= _drawn - 5, "%d pictures were really drawn" % drawn)   # (without them nothing is counted)
	_ok(late <= LATE, "%d shaders drawn in a way that was not made ready, %d may be" % [late, LATE])
	await _other_quality()
	_figures()

## Saver chosen in the settings, and Fine again: the programs of the other quality are made behind the loading screen, a few at a time and with a
## picture in between, the clicks meanwhile go nowhere, and of what is seen then next to nothing is made late.
func _other_quality() -> void:
	RenderingServer.render_loop_enabled = true
	m.ui.open_settings()
	await m.get_tree().process_frame
	_count("the settings")
	var before := QualityTurn.turns
	_press_quality()
	_ok(Loading.up() and Loading.busy, "at the click the loading screen comes up")
	var eaten := Loading.eaten
	var longest := 0
	var at := Time.get_ticks_msec()
	var pictures := 0
	while Loading.busy:
		if pictures % 4 == 2:   # somebody clicks and clicks
			_press_quality()
			for down: bool in [true, false]:
				var ev := InputEventMouseButton.new()
				ev.button_index = MOUSE_BUTTON_LEFT
				ev.pressed = down
				ev.position = m.get_viewport().get_visible_rect().get_center()
				m.get_viewport().push_input(ev)
		await m.get_tree().process_frame
		pictures += 1
		longest = maxi(longest, Time.get_ticks_msec() - at)
		at = Time.get_ticks_msec()
	_ok(Prefs.low and Prefs.by_hand and QualityTurn.turns == before + 1, "one turn to Saver, whatever was clicked meanwhile")
	_ok(pictures > 20 and Loading.eaten > eaten, "%d pictures of the kite meanwhile, the longest wait for one %d ms, %d clicks swallowed" % [pictures, longest, Loading.eaten - eaten])
	_ok(Warm.made > 30 and pictures * Warm.AT_ONCE >= Warm.made, "the work is in pieces, a picture after every handful: %d kinds in %d ms" % [Warm.made, Warm.ms])
	_count("made ready for Saver")
	late = 0
	while Loading.up():
		await m.get_tree().process_frame
	m.ui.close_sheet()
	for z: float in [44.0, 16.0, 7.0]:
		m.rig.zoom = z
		await _wait(0.7)
	await _pass(0.42, 0.72, 2.0)
	_count("the town in Saver")
	_ok(late <= LATE, "%d shaders drawn in Saver in a way that was not made ready, %d may be" % [late, LATE])
	m.ui.open_settings()
	await m.get_tree().process_frame
	_press_quality()
	_ok(not Loading.up() and not Prefs.low and QualityTurn.turns == before + 1, "and back again at once: that is all there")
	m.ui.close_sheet()

func _press_quality() -> void:
	for b: Button in m.ui.sheet_body.find_children("*", "Button", true, false):
		if b.text.begins_with(L.t("quality") + "\n"):
			b.pressed.emit()
			return

func _pass(from: float, to: float, secs: float) -> void:
	m.sky.speed = 0.0
	for k in int(secs * 60.0) + 1:
		m.sky.t = lerpf(from, to, k / (secs * 60.0))
		await _picture(k)
	m.sky.speed = 1.0

func _somebody(at_work: bool) -> Agents.Unit:
	for u: Agents.Unit in g.agents.folk:
		if u.node.visible and not u.gone and (not at_work or (u.work != null and u.work.id in ["sekolah", "tabib", "warung", "besi", "tukang", "balai", "gudang"])):
			return u
	return null

## Each look of a grown-up, a child and an old person: in pieces, with another figure made in the middle, and in one go.
func _figures() -> void:
	var other := 0
	var n := 0
	var longest := 0
	for c: String in ["cina", "india", "melayu", "kadazan", "iban"]:
		for k: String in ["m", "f"]:
			for age in 3:
				var kind: String = D.COMM_INFO[c][k]
				var key := "%s:0:%d" % [kind, age]
				var had: Variant = Chars._cache.get(key)
				Chars._cache.erase(key)
				var pace := Chars.Pace.new()
				Chars.begin(pace, kind, 0, age)
				var steps := 1
				while not pace.over and steps < 20:
					if steps == 2:
						var aside: Variant = Chars._cache.get("petani:1:1")
						Chars._cache.erase("petani:1:1")
						Chars._meshes("petani", 1, 1)
						if aside != null:
							Chars._cache["petani:1:1"] = aside
					pace.go.emit()
					steps += 1
				longest = maxi(longest, steps)
				var a: Dictionary = Chars._cache.get(key, {})
				Chars._cache.erase(key)
				var b: Dictionary = Chars._meshes(kind, 0, age)
				n += 1
				if a.is_empty() or (a["mesh"] as Mesh).surface_get_arrays(0) != (b["mesh"] as Mesh).surface_get_arrays(0):
					other += 1
				if had != null:
					Chars._cache[key] = had
	_ok(other == 0 and longest == 6, "%d figures made in %d pieces, %d of them other than in one go" % [n, longest, other])
