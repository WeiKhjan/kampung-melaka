extends SceneTree
## The short runs (Cabaran): their tables, their rules, and that a run and the player's own kampung never harm each
## other. Boots the real game again and again.
##   XDG_DATA_HOME="$(mktemp -d)" godot --headless --path game --audio-driver Dummy --script ../tools/test_cabaran.gd
## It writes and deletes save files, so it stops unless user:// is empty.
## The build also has the auto-player play every challenge to its end (see .github/workflows/build.yml).

const KINDS := ["build", "pop", "stat", "istana", "troops", "seri", "have", "sig", "comm", "happy"]
const RUN_FILE := "user://run.json"
var failures := 0
var main: Node

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		failures += 1

func _boot() -> void:
	await process_frame
	if main != null:
		main.queue_free()
		await process_frame
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	while main.ui == null or main.moments == null or main.rig.target.x == 0.0:
		await process_frame
	await process_frame

## What Main.go_run and Main.go_home do, without their restart of the scene (which this script does itself).
func _go_run(which: String) -> void:
	if main.playing:
		main.game.save_game()
	SaveFile.slot = "run"
	if which != "":
		SaveFile.clear()
		Cabaran.pending = which
	await _boot()

func _go_home() -> void:
	if main.playing:
		main.game.save_game()
	SaveFile.slot = ""
	Cabaran.pending = ""
	await _boot()

func _steps(n: int, dt := 0.5) -> void:
	for k in n:
		main.game._step(dt)

func _run() -> void:
	if SaveFile.exists() or FileAccess.file_exists(Piala.PATH) or FileAccess.file_exists(RUN_FILE):
		print("user:// is not empty: run with XDG_DATA_HOME set to a new folder")
		quit(2)
		return
	print("the tables")
	_tables()
	print("a run beside the kampung")
	await _beside()
	print("winning, losing and what it opens")
	await _medals()
	print("a new kampung after another")
	await _anew()
	print("Cabaran checks finished with %d failures" % failures)
	quit(1 if failures > 0 else 0)

# ---------- every challenge is whole ----------

func _tables() -> void:
	var trophies := {}
	for c: String in Cabaran.ORDER:
		var def: Dictionary = Cabaran.ALL[c]
		var bad: PackedStringArray = []
		if int(def["site"]) < 0 or int(def["site"]) >= Terrain.SITES.size():
			bad.append("no such place")
		var tr := str(def["trophy"])
		if not Piala.is_trophy(tr) or int(ModelsDecor.CATALOGUE.get(tr, {}).get("variants", 0)) != 3 or trophies.has(tr):
			bad.append("trophy %s" % tr)
		trophies[tr] = true
		var m := Cabaran.times(c)
		if not (float(m[0]) > 300.0 and float(m[0]) < float(m[1]) and float(m[1]) < float(m[2]) and float(m[2]) <= 3.0 * DaySky.DAY_LEN):
			bad.append("medal times %s" % str(m))   # (after day 3 the first festival would take people from their work)
		for q: Array in def["tasks"]:
			if not KINDS.has(q[0]):
				bad.append("kind %s" % q[0])
			if q[0] == "build" and (not D.B.has(q[1]) or int(D.B[q[1]].get("unlock", 1)) > 3):
				bad.append("building %s" % q[1])
			for r: String in q[3]:
				if not D.RES.has(r):
					bad.append("reward %s" % r)
		for lang in 3:
			L.lang = lang
			for key: String in ["cab_" + c, "cab_%s_twist" % c, "b_" + tr]:
				if L.t(key) == key:
					bad.append("no words for %s" % key)
			var run := Cabaran.make(c)
			for q: Array in run.tasks:
				var text := Cabaran.task_text(q)
				if text.begins_with("cab_") or text.contains("%"):
					bad.append("task reads '%s'" % text)
		_check(bad.is_empty(), "%s is whole%s" % [c, "" if bad.is_empty() else ": " + ", ".join(bad)])
	L.lang = 1
	_check(Piala.is_trophy(Cabaran.GRAND) and not trophies.has(Cabaran.GRAND) and L.t("b_" + Cabaran.GRAND) != "b_" + Cabaran.GRAND, "the prize for all five is a trophy of its own")
	var run := Cabaran.make("rimba")
	var m := Cabaran.times("rimba")
	_check(run.medal_at(float(m[0])) == 3 and run.medal_at(float(m[0]) + 1.0) == 2 and run.medal_at(float(m[1]) + 1.0) == 1 and run.medal_at(float(m[2]) + 1.0) == 0, "gold, silver, bronze and too late by the clock")
	_check(Cabaran.clock(725.0) == "12:05" and Cabaran.clock(0.0) == "0:00", "the clock reads 12:05")

# ---------- the kampung is not touched ----------

func _beside() -> void:
	await _boot()
	_check(main.game.run == null and main.ui.title != null, "the game begins with the title, in the player's own kampung")
	var modes := 0
	for b in main.ui.title.find_children("*", "Button", true, false):
		if b.has_meta("mode"):
			modes += 1
	_check(modes == 2, "the title offers the two ways to play")
	main.found(0)
	main.game.res["emas"] = 777.0
	_check(main.game.rule("eat") == 1.0 and main.game.santai and main.game.calm(), "at home nothing is hurried: usual appetite, easy-going, no tigers without guards")
	var trophy := str(Cabaran.ALL["rimba"]["trophy"])
	_check(main.game.can_build(trophy) == Piala.locked(trophy) and Piala.locked(trophy) != "", "a trophy cannot be built before it is won")

	await _go_run("rimba")
	var home := FileAccess.get_file_as_string(SaveFile.PATH)   # (as it was saved on the way out)
	var g: Game = main.game
	_check(g.run != null and g.run.id == "rimba" and Terrain.site_id == Cabaran.site_of("rimba"), "the run begins at its own place")
	_check(main.playing and main.ui.title == null and main.ui.rui.modal_open(), "straight into it, with what it asks on the screen")
	_check(int(g.res["kayu"]) == int(Cabaran.KIT["kayu"]) and not g.santai and not g.peace and not g.calm(), "fuller stores, nobody easy-going, tigers do not wait")
	_check(is_equal_approx(g.rule("eat"), 1.25) and is_equal_approx(g.rule("grow"), 2.0) and is_equal_approx(g.rule("tiger", 0.1), 1.0), "the run's rules are in force")
	_check(g.can_build(trophy) != "", "trophies are not put up in a run")
	_steps(6)
	_check(g.run.t == 0.0, "the clock waits until the player has read it")
	g.run.briefed = true
	_steps(6)
	_check(is_equal_approx(g.run.t, 3.0), "then it runs")
	# a task that is met is paid at once, and the next one that is met already is passed with it
	# (the first two of this run: a hunter's lodge, then a lumber camp, which pays 60 timber)
	var at := Demo.spot(g, "balak")
	g.place("balak", at.x, at.y, true)
	_steps(3)
	_check(g.quest == 0, "a later task that is met does not pass before its turn")
	var wood := float(g.res["kayu"])
	at = Demo.spot(g, "pemburu")
	g.place("pemburu", at.x, at.y, true)
	_steps(3)
	_check(g.quest == 2 and float(g.res["kayu"]) >= wood + 60.0, "tasks are paid without being claimed, two at once when both are met")
	g.save_game()
	_check(FileAccess.file_exists(RUN_FILE) and FileAccess.get_file_as_string(SaveFile.PATH) == home, "the run saves to its own file; the kampung's is as it was")
	var t := g.run.t

	await _boot()   # the game was closed in the middle of the run, and is opened from its save
	g = main.game
	_check(g.run != null and g.run.id == "rimba" and is_equal_approx(g.run.t, snappedf(t, 0.1)) and g.quest == 2 and g.run.briefed, "a run that was left is gone back into where it stopped")
	_check(not main.ui.rui.modal_open(), "and is not explained a second time")
	_check(Cabaran.unfinished() == "rimba", "the title knows of it")

	await _go_home()
	_check(main.game.run == null and int(main.game.res["emas"]) == 777 and Terrain.site_id == 0, "home again: the kampung is as it was left")
	_check(Cabaran.unfinished() == "rimba", "and the run still waits")

# ---------- medals ----------

func _medals() -> void:
	await _go_run("")
	var g: Game = main.game
	var trophy := str(g.run.def["trophy"])
	g.quest = g.run.tasks.size()
	_steps(2)
	_check(g.run.over == "won" and g.run.medal == 3 and Piala.medal_of("rimba") == 3, "the last task in good time is gold")
	_check(main.ui.rui.modal_open() and Engine.time_scale == 0.0, "the world stops for the result")
	_check(not FileAccess.file_exists(RUN_FILE) and g.save_game() == "" and Cabaran.unfinished() == "", "a run that is over cannot be gone back into")
	_check(bool(g.run.fresh["medal"]) and g.run.fresh["trophy"] == trophy and Piala.looks(trophy) == 3, "it opens its trophy with all three looks")
	_check(Piala.looks(Cabaran.GRAND) == 0, "the prize for all five is still to be won")

	await _go_home()
	g = main.game
	_check(g.can_build(trophy) == "", "the trophy can be put up at home")
	_check(g.can_build(str(Cabaran.ALL["pulau"]["trophy"])) != "", "another one cannot")
	var at := Demo.spot(g, trophy)
	var b := g.place(trophy, at.x, at.y, false, 2)
	_check(b != null and g.stands(b) and g.can_build(trophy) != "", "one of it stands, and only one")
	var text := g.save_game()
	_check((JSON.parse_string(text) as Dictionary).get("piala", {}).get("medals", {}).get("rimba", 0) == 3, "the medals go into the kampung's save")
	DirAccess.open("user://").remove(Piala.PATH.get_file())
	await _boot()   # another device: only the kampung came along
	_check(Piala.medal_of("rimba") == 3 and main.game.find(trophy) != null, "and come back out of it on a device that had none")

	# too late: nothing is won, nothing is lost
	await _go_run("pulau")
	g = main.game
	g.run.briefed = true
	g.run.t = float(Cabaran.times("pulau")[2]) - 0.4
	_steps(2)
	_check(g.run.over == "lost" and g.run.medal == 0 and Piala.medal_of("pulau") == 0 and Piala.medal_of("rimba") == 3, "after the bronze time the run is lost, and no medal is taken away")
	# silver, then a slower bronze: the better medal and the faster time stay
	await _go_run("pulau")
	g = main.game
	g.run.briefed = true
	g.run.t = float(Cabaran.times("pulau")[0]) + 5.0
	g.quest = g.run.tasks.size()
	_steps(1)
	var silver := g.run.t
	_check(g.run.medal == 2 and Piala.looks(str(g.run.def["trophy"])) == 2, "silver opens two looks")
	await _go_run("pulau")
	g = main.game
	g.run.briefed = true
	g.run.t = float(Cabaran.times("pulau")[1]) + 5.0
	g.quest = g.run.tasks.size()
	_steps(1)
	_check(g.run.medal == 1 and Piala.medal_of("pulau") == 2 and is_equal_approx(float(Piala.best["pulau"]), snappedf(silver, 0.1)) and not bool(g.run.fresh["medal"]), "a worse run afterwards changes nothing")
	# all five
	for c: String in Cabaran.ORDER:
		Piala.record(c, 1, 2000.0)
	_check(Piala.looks(Cabaran.GRAND) == 1, "bronze in all five opens the champions' pavilion")
	for c: String in Cabaran.ORDER:
		Piala.record(c, 3, 900.0)
	_check(Piala.looks(Cabaran.GRAND) == 3, "gold in all five gives it its third look")
	Engine.time_scale = 1.0

# ---------- a new kampung in a game that is running ----------

## Nothing of the kampung before it comes along: not its flood, its scholars, its tigers, its night or its flowers.
func _anew() -> void:
	await _go_home()
	if not main.playing:
		main.start_play()
	var g: Game = main.game
	var study: String = D.STUDIES.keys()[0]
	g.day = 60
	g.studies = {study: 1.0}
	g.study_now = D.STUDIES.keys()[1]
	g.haz.begin(0, 1.0)
	g.haz.level = 0.9
	g.haz.next_in = 1
	g.tiger_cd = 5.0
	g.raid_cd = 3.0
	g.spirit_day = 61
	g.meal_share = 0.9
	g._tax_acc = 90.0
	g.was_night = true
	g.plan_q = [Vector2i(30, 30)] as Array[Vector2i]
	main.found(1 if Terrain.site_id != 1 else 0)
	_check(g.day == 1 and g.study(study) == 0.0 and g.study_now == "", "the scholars begin again")
	_check(g.haz.storm <= 0.0 and g.haz.level <= 0.0 and g.haz.next_in < 0 and not g.sky.heavy, "no storm and no flood is left over")
	_check(g.tiger_cd < 0.0 and g.raid_cd > 100.0, "no tiger or pirate is still on the way")
	_check(g.spirit_day < 1 and g.meal_share == 0.0 and g._tax_acc == 0.0, "neither good spirits nor taxes are handed on")
	_check(g.plan_q.is_empty(), "no road of the other's is laid here")
	_check(main.year.terrain == g.terrain, "flowers are set out on the new land")
	_steps(2)
	_check(g.day == 1, "its first day is day 1, also when it was night in the other")
