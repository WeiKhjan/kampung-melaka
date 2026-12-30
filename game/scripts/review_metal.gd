class_name ReviewMetal
extends RefCounted
## Review and check of the metal chain: tin ore, the Smelting House, charcoal at the Keris Smithy.
##   --metal=<step>[,<pieces>]   for a picture: a Smelting House staffed in full and kept at that step of a batch (blow,
##                               pour; "run": left to work; "tin": nobody there, so the mine casts its own tin), the
##                               smithy given charcoal, with that many pieces on the piles of house and mine;
##                               --lvl=<1..3>: the house's level
##   --metal=info,<building>[,starved]   its own panel with the chain line (starved: the house without charcoal)
##   --metal=card,<building>     its card
##   --check=metal               the rules, the house at work, what lies and moves there, the smithy with and without
##                               charcoal, an old save, and a Cabaran run in which none of it exists

static var _bad := 0
static var _held := {}
static var _piles := {}

static func _ok(good: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if good else "FAIL", what])
	if not good:
		_bad += 1

## The house and the smithy never short of what they work with (whatever the carriers are doing).
static func feed(g: Game, b: Game.Bld, coal := true) -> void:
	if b.id == "relau":
		var m := D.level_mult(b.lvl)
		b.stock["bijih"] = 12.0 * m
		if coal:
			b.stock["arang"] = 4.0 * m
		else:
			b.stock.erase("arang")
		return
	for r: String in D.B[b.id].get("in", {}):
		b.stock[r] = g.stock_cap(b, r)
	if coal:
		b.stock["arang"] = maxf(g.stock_cap(b, "arang"), 12.0)   # (as much as there is room for, so that nobody leaves the bellows to fetch more)
	else:
		b.stock.erase("arang")

static func pose(m: Node, how: String) -> void:
	var g: Game = m.game
	var step := how.get_slice(",", 0)
	g.sky.raining = false
	g.sky.next_rain = 99999.0
	if step == "card":
		m.ui.about.open(how.get_slice(",", 1))
		return
	var house := g.find("relau")
	if house == null:
		var at := Demo.spot(g, "relau")
		house = ReviewWood.built(g, "relau", at, clampi(int(m.arg("lvl", "1")), 1, 3))
	if house == null:
		return
	g.res["arang"] = maxf(float(g.res.get("arang", 0.0)), 30.0)
	if step == "tin":
		while house.workers > 0:
			g.assign(house, -1)
	else:
		ReviewWood.staff(g, house)
		feed(g, house, how.get_slice(",", 2) != "starved")
	var smith := g.find("tukang")
	var mine := g.find("lombong")
	if smith != null:
		ReviewWood.staff(g, smith)
		feed(g, smith, step != "tin")
		smith.prog = 0.0
	if mine != null:
		ReviewWood.staff(g, mine)
	if how.contains(",") and step != "info":
		for b: Game.Bld in [house, mine]:
			if b != null:
				_piles[b] = int(how.get_slice(",", 1))
	if not ReviewWood.span("relau", step).is_empty():
		_held[house] = ReviewWood.span("relau", step)
		house.prog = float(_held[house][0]) + 0.02
	var frames := [0]
	m.get_tree().process_frame.connect(func() -> void:   # (they are at their work at once: a picture need not wait for the walk)
		frames[0] += 1
		if frames[0] == 20:
			for b: Game.Bld in [house, smith, mine]:
				if b != null:
					_call(g, b))
	if step == "info":
		var b := g.find(how.get_slice(",", 1))
		if b != null:
			if how.get_slice(",", 2) == "starved":
				m.get_tree().process_frame.connect(func() -> void:
					g.res["arang"] = 0.0
					house.stock.erase("arang")
					house.prog = 0.0
					if smith != null:
						smith.stock.erase("arang"))
			m.ui.open_info(b)
		return
	m.get_tree().process_frame.connect(func() -> void:
		if step != "tin":
			feed(g, house)
		if smith != null and step != "tin":
			feed(g, smith)
		for b: Game.Bld in _piles:
			var want := g.piles.unit(b) * int(_piles[b])
			if absf(g.stock_of(b) - want) > 0.01:
				b.stock[g.piles.good(b)] = want
				g.piles.show(b, true)
		for b: Game.Bld in _held:
			var s: Array = _held[b]
			if b.prog >= float(s[1]) - 0.012 or b.prog < float(s[0]) + 0.012:
				b.prog = float(s[0]) + 0.015)

static func _beat(id: String, slot: int, anim: String, better := false) -> Array:
	Life.raw = true
	var l := Life.work(id, 1, slot, better)
	Life.raw = false
	for q: Life.Beat in l:
		if q.anim == anim:
			return [q.x, q.z, fposmod(rad_to_deg(q.face), 360.0), q.y]
	return []

static func _at(beat: Array, p: Vector3, face := -1.0) -> bool:
	return beat.size() == 4 and absf(float(beat[0]) - p.x) < 0.025 and absf(float(beat[1]) - p.z) < 0.025 and (face < 0.0 or absf(angle_difference(deg_to_rad(float(beat[2])), deg_to_rad(face))) < 0.06)

static func _near(a: Vector3, b: Vector3, by := 0.03) -> bool:
	return Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z)) < by

static func _calm(g: Game) -> void:
	g.sky.raining = false
	g.sky.next_rain = 99999.0
	g.sky.t = 0.22
	g.sky.speed = 0.0

## All its places filled (ReviewWood.staff), a house with ore for two batches and no more: what lies there counts as
## ore lying about (D.ORE_AHEAD).
static func _staff(g: Game, b: Game.Bld) -> void:
	ReviewWood.staff(g, b)
	if b.id == "relau":
		b.stock.clear()
		feed(g, b)

## Everybody who works there stands at its door.
static func _call(g: Game, b: Game.Bld) -> void:
	for u in g.agents.folk:
		if u.work == b:
			u.pos = g.door(b)

static func _empty(g: Game, b: Game.Bld) -> void:
	while b.workers > 0:
		if g.assign(b, -1) != "":
			break

static func check(m: Node) -> void:
	_bad = 0
	var g: Game = m.game
	var a := g.agents
	var was_lang := L.lang
	_calm(g)
	for id: String in Demo.FIRST_WOOD + Demo.FIRST_CLOTH + Demo.FIRST_METAL + Demo.FIRST_ARMOUR:   # first a kampung without any of the chains' workshops, as every kampung was
		while g.find(id) != null:
			g.demolish(g.find(id))
	for r: String in D.WORKSHOP_GOODS:
		g.res[r] = 0.0
		for b in g.blds:
			b.stock.erase(r)
	for u in a.folk:
		if u.cargo in D.WORKSHOP_GOODS:
			u.loot = 0.0
	await ReviewWood._run(m, 0.5, Callable(), 1.0)
	var mine := g.find("lombong")
	var smith := g.find("tukang")
	if mine == null or smith == null:
		print("METAL failed: this town has no mine or no smithy")
		return
	var mine_def: Dictionary = D.B["lombong"]
	var smith_def: Dictionary = D.B["tukang"]

	print("METAL 1. tin ore and the Smelting House")
	_ok(D.WORKSHOP_GOODS.has("bijih") and D.RES[D.RES.find(Armour.SET) - 1] == "bijih" and not D.PRICE.has("bijih") and not (D.B["chetti"]["sell"] as Dictionary).has("bijih"), "ore is a workshop good, the last of the goods but hide armour, and is not traded: no price, not with the Chitty merchant")
	var named := true
	for key: String in ["bijih", "tip_bijih", "b_relau", "d_relau", "first_relau", "q_timah", "do_blow", "do_pour", "do_stack"]:
		for lang in 3:
			L.lang = lang
			named = named and L.t(key) != key and L.t(key) != ""
	L.lang = 1
	_ok(named and L.t("bijih") == "Tin ore" and L.t("b_relau") == "Smelting House" and Thumbs.ICONS.has("bijih"), "named in three languages (Tin ore, Smelting House), with an icon")
	L.lang = was_lang
	var def: Dictionary = D.B["relau"]
	_ok(def["cost"] == {"kayu": 90, "emas": 60} and int(def["unlock"]) == 3 and int(def["workers"]) == 2 and int(def["w"]) == 2 and int(def["d"]) == 2 and def["chain"] == "metal",
		"the house: 90 logs and 60 gold, from Palace 3, two workers, 2 x 2")
	_ok(def["in"] == {"bijih": 6, "arang": 1} and def["out"] == {"timah": 6} and float(def["cycle"]) == 12.0, "6 ore and 1 charcoal make 6 tin in 12 s")
	var ore_way: Dictionary = D.BETTER["lombong"]
	_ok(mine_def["out"] == {"timah": 7} and float(mine_def["cycle"]) == 22.0 and ore_way["out"] == {"bijih": 11} and ore_way["manned"] == "relau", "the mine: 7 tin a batch as ever, or 11 ore while a house is at work")
	var alone := 7.0 / float(mine_def["cycle"])
	var with := 6.0 / float(def["cycle"])
	_ok(is_equal_approx(11.0 / float(mine_def["cycle"]), with) and with / alone > 1.45 and with / alone < 1.65, "one house smelts just what one mine sends, and that is %.2f times the tin of the mine alone (about half as much again)" % (with / alone))
	_ok(not g.good_known("bijih") and not g.good_known("arang") and float(g.res["bijih"]) == 0.0, "this town has no house, no ore, no charcoal: neither good is known")
	_ok(g.built("pelabuhan") > 0 and not D.WORKSHOP_GOODS.any(g.good_known) and Chain._from.get("kain") == ["tenun"] and Chain._from.get("bijih") == ["relau"],
		"nor any other workshop good: cloth is met with at a Weaving House (the Harbour here only makes it more), ore at a Smelting House")

	print("METAL 2. a kampung without the new buildings works as it did, and an old save")
	_ok(is_same(g.recipe(mine), mine_def) and g.out_res(mine) == "timah" and not g.ways.open_at("lombong") and not MetalScene.other(g, mine), "the mine alone: its own recipe, tin")
	_ok(is_equal_approx(g.batch(mine), 7.0 * D.level_mult(mine.lvl) * g.bonus(mine)) or g.batch(mine) >= 7.0, "a batch is its 7 tin (times its level and neighbours: %.1f here)" % g.batch(mine))
	_ok(is_same(g.recipe(smith), smith_def) and not g.wants(smith).has("arang") and not g.ways.open_at("tukang") and g.ways.lacking(smith).is_empty() and Chain.lack(g, smith).get("marks", []) != ["arang"],
		"the smithy: its own recipe, and charcoal that nobody has met is neither asked for nor spoken of")
	_ok(Chain.steps("lombong", g) == Chain.steps("lombong") and not (Chain.steps("tukang", g)[0] as Array).has("/arang") and (Chain.steps("lombong", g)[0] as Array) == ["timah"], "their cards read as they did: %s" % Chain.text("lombong", g))
	_staff(g, mine)
	await ReviewWood._run(m, 1.0)
	_call(g, mine)
	mine.stock.clear()
	var made0: Dictionary = g.piles.made.duplicate()
	mine.prog = 0.9
	await ReviewWood._run(m, 20.0)
	_ok(float(g.piles.made.get("timah", 0.0)) > float(made0.get("timah", 0.0)) and float(g.piles.made.get("bijih", 0.0)) == float(made0.get("bijih", 0.0)), "it casts tin and no ore (%d tin in a few seconds)" % int(float(g.piles.made.get("timah", 0.0)) - float(made0.get("timah", 0.0))))
	var n_blds := g.blds.size()
	var save_off := Game.SAVE_OFF
	var saved: Dictionary = JSON.parse_string(g.save_text())
	(saved["res"] as Dictionary).erase("bijih")
	saved.erase("firsts")
	saved.erase("better")
	(saved["stats"] as Dictionary).erase(Firsts.CAST)
	Game.SAVE_OFF = false
	var wrote := SaveFile.write(JSON.stringify(saved))
	g._unload()
	var loaded := g.load_game()
	Game.SAVE_OFF = save_off
	_calm(g)
	a = g.agents
	mine = g.find("lombong")
	smith = g.find("tukang")
	_ok(wrote and loaded and g.blds.size() == n_blds and mine != null and smith != null, "a save from before the metal chain loads: %d buildings" % g.blds.size())
	_ok(float(g.res.get("bijih", -1.0)) == 0.0 and not g.good_known("bijih") and not g.firsts.seen.has("relau") and is_same(g.recipe(mine), mine_def) and is_same(g.recipe(smith), smith_def),
		"with no ore, nothing known, and mine and smithy on their own recipes")
	await ReviewWood._run(m, 2.0)

	print("METAL 3. a Smelting House at work: ore flows")
	for r: String in g.res:
		if r != "emas" and not D.WORKSHOP_GOODS.has(r):
			g.res[r] = maxf(float(g.res[r]), 400.0)
	g.res["emas"] = maxf(float(g.res["emas"]), 500.0)
	var at := Demo.spot(g, "relau")
	_ok(g.can_build("relau") == "" and g.can_place("relau", at.x, at.y) == "", "it can be built here (Palace %d)" % g.istana_lvl())
	var kayu0 := float(g.res["kayu"])
	var emas0 := float(g.res["emas"])
	var house := g.place("relau", at.x, at.y)
	_ok(house != null and is_equal_approx(kayu0 - float(g.res["kayu"]), 90.0) and is_equal_approx(emas0 - float(g.res["emas"]), 60.0), "and costs 90 logs and 60 gold")
	if g.works.is_site(house):
		g.works._drop(g.works.job_of(house))
		g._stand(house, false)
	_empty(g, house)
	_ok(g.good_known("bijih") and not g.ways.manned("relau") and is_same(g.recipe(mine), mine_def), "it stands, ore is a known good; with nobody in it the mine still casts tin")
	var mine_lvl := mine.lvl
	mine.lvl = house.lvl   # (a mine and a house of one level: what one sends the other can smelt)
	g.recompute(false)
	_staff(g, house)
	_staff(g, mine)
	house.stock.erase("bijih")   # (the ore has to come from the mine)
	_ok(house.workers == 2 and house.slots == 2 and g.ways.manned("relau") and g.ways.open_at("lombong") and g.out_res(mine) == "bijih" and MetalScene.other(g, mine), "staffed: the mine sends ore at once")
	_ok(is_equal_approx(g.batch(mine) / 11.0, D.level_mult(mine.lvl) * g.bonus(mine)) and float(g.recipe(mine)["cycle"]) == 22.0, "11 ore a batch in the same 22 s (%.1f here)" % g.batch(mine))
	_ok(not g.haz.can_burn(mine) and g.haz.can_burn(house) == g.haz.can_burn(smith), "the house may catch fire as the smithy may")
	await ReviewWood._run(m, 1.0)
	_call(g, mine)
	_call(g, house)
	g.res["arang"] = 60.0
	g.firsts.clear()
	g.stats[Firsts.CAST] = 0.0
	var notes: Array = []
	var on_spot := func(text: String, _k: int, _w: Callable) -> void: notes.append(text)
	g.spot.connect(on_spot)
	var heard := {}
	var on_sound := func(name: String, _p: Vector3) -> void: heard[name] = int(heard.get(name, 0)) + 1
	g.sound.connect(on_sound)
	made0 = g.piles.made.duplicate()
	var t := {"wraps": 0, "last": house.prog, "anims": {}, "with": 0.0, "off": 0.0, "tin_mode": 0.0, "ore_mode": 0.0, "most": 0.0, "busy": 0.0, "short": 0.0, "away": 0.0}
	var each := func(dt: float) -> void:
		if house.prog < float(t["last"]) - 0.5:
			t["wraps"] = int(t["wraps"]) + 1
		t["last"] = house.prog
		t["ore_mode" if g.out_res(mine) == "bijih" else "tin_mode"] += dt
		t["most"] = maxf(float(t["most"]), g.ways.about("bijih"))
		t["short" if house.idle_reason == "no_input" else "busy" if house.eff > 0.0 else "away"] += dt
		var step := Life.stage("relau", house.prog)
		for u in a.folk:
			if u.work == house and u.state == "work" and not u.walking and u.beat != null and u.why == "":
				(t["anims"] as Dictionary)[u.beat.anim] = true
				if u.beat.at != "":
					t["with" if u.beat.at == step else "off"] += dt
		house.stock["arang"] = 4.0   # (charcoal never short; the ORE comes from the mine, by the carriers)
	var secs := 180.0
	await ReviewWood._run(m, secs, each)
	var ore := float(g.piles.made.get("bijih", 0.0)) - float(made0.get("bijih", 0.0))
	var cast := float(g.stats.get(Firsts.CAST, 0.0))
	print("  in %.0f s: %.0f ore mined, %.0f tin cast at the house in %d batches; the mine sent ore for %.0f s and cast tin for %.0f s; at most %.0f ore lay about" % [secs, ore, cast, int(t["wraps"]), float(t["ore_mode"]), float(t["tin_mode"]), float(t["most"])])
	print("  the house worked %.0f s, waited %.0f s for ore, had nobody there %.0f s" % [float(t["busy"]), float(t["short"]), float(t["away"])])
	_ok(ore >= 22.0 and int(t["wraps"]) >= 2 and cast >= 12.0, "ore was mined, carried to the house and smelted")
	var alone_tin := ore / 11.0 * 7.0
	var coming := g.ways.about("bijih") + (6.0 if house.prog > 0.0 else 0.0)   # what is still to be cast: lying about, in the furnace, on the carriers' poles
	for u in a.folk:
		if u.cargo == "bijih":
			coming += u.loot
	_ok(float(t["tin_mode"]) == 0.0 and absf(cast + coming - ore) < 1.01 and cast + coming > 1.45 * alone_tin,
		"of that ore %.0f is tin and %.0f is on its way to be: nothing is lost, and the same batches would have been %.0f tin at the mine alone (%.2f times as much)" % [cast, coming, alone_tin, (cast + coming) / maxf(alone_tin, 1.0)])
	_ok(cast <= ore + 0.01 and float(t["most"]) < D.ORE_AHEAD + 11.0 * D.level_mult(mine.lvl) * g.bonus(mine) + 0.01, "a block from every ore and no more; never much more than %d ore lying about" % int(D.ORE_AHEAD))
	var want: Array = ["blow_bellows", "pour_tin", "stack_tin", "pan"]
	var seen := 0
	for an: String in want:
		seen += 1 if (t["anims"] as Dictionary).has(an) else 0
	_ok(seen == want.size(), "the workers went through %s  (seen: %s)" % [str(want), str((t["anims"] as Dictionary).keys())])
	_ok(float(t["with"]) > 15.0 and float(t["off"]) < 0.05 * float(t["with"]), "what they do is the step the batch is at (%.0f s with it, %.1f s not)" % [float(t["with"]), float(t["off"])])
	_ok(int(heard.get("ember_hiss", 0)) >= 2, "the tin was heard hissing into the moulds (%d times)" % int(heard.get("ember_hiss", 0)))
	var strokes: Array = Life.SOUND.get("blow_bellows", [])
	var on_stroke := strokes.size() == 2
	for e: Array in strokes:
		on_stroke = on_stroke and e[1] == "bellows" and AnimsMetal.breath(float(e[0])) > 0.9
	_ok(on_stroke and AnimsMetal.breath(0.25) < 0.1 and AnimsMetal.breath(0.75) < 0.1 and AnimsMetal.stroke(0.25) > 0.9 and AnimsMetal.stroke(0.75) < -0.9,
		"the bellows sound twice a round, as each plunger goes down, and the fire is brightest then (%.2f, %.2f) and sinks between (%.2f)" % [AnimsMetal.breath(float(strokes[0][0])), AnimsMetal.breath(float(strokes[1][0])), AnimsMetal.breath(0.25)])
	g.sound.disconnect(on_sound)
	mine.lvl = mine_lvl
	g.recompute(false)
	_staff(g, mine)
	g.spot.disconnect(on_spot)

	print("METAL 4. first block, and the task")
	_ok(notes.count(L.t("first_relau")) == 1 and g.firsts.seen.has("relau") and not g.firsts.seen.has("bijih"), "after all those batches: one note of the first block of tin, none for the ore")
	var kept: Dictionary = JSON.parse_string(g.save_text())
	_ok(typeof(kept.get("firsts")) == TYPE_ARRAY and (kept["firsts"] as Array).has("relau"), "the save keeps it: %s" % str(kept.get("firsts")))
	g.firsts.load_from(["relau", "bijih", "no_such", 3])
	_ok(g.firsts.seen.has("relau"), "and it is read back")
	var looks: Array = []
	var on_glance := func(where: Callable) -> void: looks.append(where)
	g.firsts.glance.connect(on_glance)
	g.firsts.made(house, "timah", 6.0)
	var none := looks.is_empty()
	g.firsts.clear()
	g.firsts.made(mine, "timah", 7.0)
	var still_none := looks.is_empty() and g.firsts.seen.is_empty()
	g.firsts.made(mine, "bijih", 11.0)
	still_none = still_none and looks.is_empty()
	g.firsts.made(house, "timah", 6.0)
	_ok(none and still_none and looks.size() == 1 and ((looks[0] as Callable).call() as Vector3).distance_to(house.center()) < 0.01, "another block: nothing; tin or ore from the mine: nothing; the first block of a kampung: the camera is asked to the house, once")
	g.firsts.glance.disconnect(on_glance)
	var q: Array = D.QUESTS[D.QUESTS.size() - 3]   # (after it only the tasks of the armour and of the cloth stall)
	var at_q := g.quest
	g.quest = D.QUESTS.size() - 3
	var prog := g.quest_progress()
	g.quest = at_q
	_ok(q[0] == "q_timah" and D.QUESTS[D.QUESTS.size() - 2][0] == "q_zirah" and D.QUESTS[D.QUESTS.size() - 1][0] == "q_dress" and prog == [1, 1] and float((q[4] as Dictionary).get("emas", 0)) <= 50.0 and (q[4] as Dictionary).size() == 1, "the task \"%s\" comes after all the others but the armour's and the cloth stall's, is done by the first block, and gives %s" % [L.t("q_timah"), str(q[4])])
	_ok(g._quest_from({"quest": 99, "qid": ""}) == D.QUESTS.size() and g._quest_from({"quest": 3, "qid": "q_tarah"}) == D.QUESTS.size() - 4, "a kampung that had done every task stays done; one at the task before it stays there")

	print("METAL 5. no charcoal: the house waits, the mine goes back to tin")
	g.res["arang"] = 0.0
	g.res["bijih"] = 0.0
	for b in g.blds:
		b.stock.erase("arang")
		b.stock.erase("bijih")
	house.prog = 0.0
	house.stock.clear()
	house.stock["bijih"] = 12.0
	house.idle_reason = g.idle_reason(house)
	var say: PackedStringArray = []
	for lang in 3:
		L.lang = lang
		say.append(Chain.lack(g, house).get("say", ""))
	L.lang = 1
	_ok(house.idle_reason == "no_input" and Chain.lack(g, house).get("marks") == ["arang"] and say[1] == "No charcoal: waiting" and not say.has(""), "ore but no charcoal: it waits (%s), and its card says so calmly (%s)" % [house.idle_reason, " | ".join(say)])
	L.lang = was_lang
	_ok(g.out_res(mine) == "bijih", "the mine still sends ore for a while (%d lying about)" % int(g.ways.about("bijih")))
	g.res["bijih"] = D.ORE_AHEAD - 12.0
	_ok(is_same(g.recipe(mine), mine_def) and g.out_res(mine) == "timah" and not MetalScene.other(g, mine), "with %d ore lying unsmelted it casts its own tin again: nobody is left without tin" % int(g.ways.about("bijih")))
	made0 = g.piles.made.duplicate()
	mine.stock.clear()
	_call(g, mine)
	mine.prog = 0.9
	await ReviewWood._run(m, 30.0)
	_ok(float(g.piles.made.get("timah", 0.0)) > float(made0.get("timah", 0.0)) and float(g.piles.made.get("bijih", 0.0)) == float(made0.get("bijih", 0.0)) and house.prog == 0.0, "30 s like that: the mine made tin (%d), the house stood still, nothing broke" % int(float(g.piles.made.get("timah", 0.0)) - float(made0.get("timah", 0.0))))
	g.res["arang"] = 40.0
	house.stock["arang"] = 4.0
	house.idle_reason = g.idle_reason(house)
	_ok(house.idle_reason == "" and Chain.lack(g, house).is_empty(), "charcoal again: it works, and says nothing (%s)" % house.idle_reason)

	print("METAL 6. the house empty, alight or gone: tin at once; the ore that lies about is smelted later")
	g.res["bijih"] = 0.0
	house.stock["bijih"] = 6.0
	mine.stock.clear()
	mine.stock["bijih"] = 11.0
	g.piles.show(mine, true)
	var pile := SiteStock.of(mine)
	_ok(g.out_res(mine) == "bijih" and pile != null and str(pile.get_meta("lk")) == "bijih", "while it sends ore, baskets of ore lie on the mine's pile")
	_empty(g, house)
	_ok(house.workers == 0 and is_same(g.recipe(mine), mine_def) and g.out_res(mine) == "timah", "nobody at the house: the mine casts tin")
	var ore0 := float(g.res["bijih"])
	await ReviewWood._run(m, 1.0, Callable(), 1.0)
	for k in 60:   # (one of the miners may have it on the pole already: until they have brought it in)
		if not a.folk.any(func(u: Agents.Unit) -> bool: return u.loot > 0.0 and u.cargo == "bijih"):
			break
		await ReviewWood._run(m, 1.0, Callable(), 1.0)
	pile = SiteStock.of(mine)
	_ok(not mine.stock.has("bijih") and float(g.res["bijih"]) >= ore0 + 11.0 - 0.01 and (pile == null or str(pile.get_meta("lk")) == "timah"), "the ore that lay at the mine is brought into the stores (%d there), its pile is tin again" % int(g.res["bijih"]))
	_staff(g, house)
	_ok(g.out_res(mine) == "bijih", "hands again: ore")
	house.woe = "fire"
	var burning := g.out_res(mine) == "timah"
	house.woe = ""
	_ok(burning and g.out_res(mine) == "bijih", "the house alight: tin; put out: ore")
	var lying := float(g.res["bijih"])
	var spot := Vector2i(house.i, house.j)
	g.demolish(house)
	_ok(g.find("relau") == null and is_same(g.recipe(mine), mine_def) and float(g.res["bijih"]) >= lying and g.good_known("bijih"), "the house taken down: tin; the %d ore in the stores stay there" % int(lying))
	house = ReviewWood.built(g, "relau", spot)
	if house == null:
		house = ReviewWood.built(g, "relau", Demo.spot(g, "relau"))
	_staff(g, house)
	_call(g, house)
	house.stock.clear()
	house.stock["arang"] = 4.0
	_ok(g.wants(house).has("bijih") and g.available(house, "bijih") >= 6.0, "a new house asks the carriers for that ore")

	print("METAL 7. the smithy: a third faster with charcoal, unchanged without")
	smith.prog = 0.0
	smith.stock.erase("arang")
	g.res["arang"] = 0.0
	g.res["arang"] = 1.0   # (charcoal is known, there is next to none)
	_ok(is_same(g.recipe(smith), smith_def) and not g.ways.better(smith) and g.ways.lacking(smith) == (["arang"] as Array[String]) and not MetalScene.other(g, smith), "known but not at hand: it works as it always did (5 tin, 3 logs, 1 water, 30 s)")
	_ok(g.wants(smith).has("arang") and g.wants(smith).has("kayu"), "the carriers are asked for charcoal as well as for logs")
	for r: String in smith_def["in"]:
		g.stock_put(smith, r, 99.0)
	smith.workers = maxi(smith.workers, 1)
	smith.idle_reason = g.idle_reason(smith)
	L.lang = 1
	var slow := Chain.lack(g, smith)
	var needs: Array = Chain.steps("tukang", g)[0]
	_ok(needs.find("/arang") == needs.find("kayu") + 1 and slow.get("marks") == ["arang"] and slow.get("say") == "No charcoal: working with timber, slower", "its card shows charcoal beside the timber, and says: '%s'" % slow.get("say", ""))
	L.lang = was_lang
	smith.stock["arang"] = 12.0
	var way := g.recipe(smith)
	_ok(g.ways.better(smith) and is_equal_approx(float(way["in"]["arang"]), 2.0) and not (way["in"] as Dictionary).has("kayu") and float(way["in"]["timah"]) == 5.0 and float(way["in"]["air"]) == 1.0 and way["out"] == smith_def["out"],
		"with charcoal at hand: 2 charcoal in place of 3 logs, the rest as it was")
	_ok(is_equal_approx(float(way["cycle"]), 20.0) and is_equal_approx(float(smith_def["cycle"]) / float(way["cycle"]), 1.5) and Chain.lack(g, smith).is_empty() and MetalScene.other(g, smith), "a keris in 20 s for 30: half as many again in the same time, a third less time each; the card says nothing more")
	smith.prog = 0.3
	smith.better = false
	_ok(is_same(g.recipe(smith), smith_def), "a batch begun with logs is finished with logs")
	smith.better = true
	smith.stock.erase("arang")
	_ok(not is_same(g.recipe(smith), smith_def), "one begun with charcoal is finished that way")
	smith.prog = 0.0
	smith.better = false

	print("METAL 8. what lies there and what is carried")
	var hot: Array = []
	var cold: Array = []
	for p: float in [0.0, 0.1, 0.3, 0.5, 0.56, 0.7, 0.85, 0.99]:
		hot.append(MetalScene.hot_at(p))
		cold.append(MetalScene.cold_at(p, true))
	_ok(hot == [0, 0, 0, 0, 1, 3, 5, 6] and cold[0] == 6 and cold[1] < 6 and cold[2] < cold[1] and cold[3] == 0 and cold[7] == 0 and MetalScene.cold_at(0.0, false) == 0,
		"the last pour's blocks are knocked out one by one while the fire is blown (%s), then the moulds fill one by one (%s)" % [str(cold), str(hot)])
	_ok(Life.STAGES["relau"][0][0] == MetalScene.S_POUR, "the routines change step where the scene does")
	var d := MetalScene.parts(house)
	g.firsts.seen["relau"] = true
	house.prog = 0.7
	MetalScene.update(g, house, 0.0)
	var mid := (d["hot"] as MultiMesh).visible_instance_count == 3 and (d["cold"] as MultiMesh).visible_instance_count == 0
	house.prog = 0.2
	MetalScene.update(g, house, 0.0)
	_ok(mid and (d["hot"] as MultiMesh).visible_instance_count == 0 and (d["cold"] as MultiMesh).visible_instance_count == MetalScene.cold_at(0.2, true), "and so they lie in the house's own moulds")
	house.prog = 0.0
	_ok(d.has("halo") != Prefs.low, "a warm light over the pour (none on Saver)")
	var low := Prefs.low
	Prefs.low = true
	(d["root"] as Node).free()
	house.node.remove_meta(MetalScene.NAME)
	_ok(not MetalScene.parts(house).has("halo"), "on Saver: no light")
	Prefs.low = low
	(MetalScene.parts(house)["root"] as Node).free()
	house.node.remove_meta(MetalScene.NAME)
	var sd := MetalScene.parts(smith)
	smith.stock["arang"] = 12.0
	MetalScene.update(g, smith, 0.0)
	var shown: bool = (sd["root"] as Node3D).visible
	smith.stock.erase("arang")
	MetalScene.update(g, smith, 0.0)
	_ok(shown and not (sd["root"] as Node3D).visible, "the smithy's twin bellows and its basket of charcoal stand there while it burns charcoal, and only then")
	# the places of the routines are the places of the models
	var furn := ModelsMetal.SEAT + Vector3(sin(deg_to_rad(ModelsMetal.SEAT_F)), 0, cos(deg_to_rad(ModelsMetal.SEAT_F))) * ModelsMetal.FIRE_Z
	_ok(_at(_beat("relau", 0, "blow_bellows"), ModelsMetal.SEAT, ModelsMetal.SEAT_F) and is_equal_approx(float(_beat("relau", 0, "blow_bellows")[3]), ModelsMetal.LIFT) and _near(furn, ModelsMetal.FURN, 0.02),
		"the blower sits on the high seat, and the fire the bellows blow is the furnace")
	var basin := ModelsMetal.seen(ModelsMetal.POUR_AT, 90.0, ModelsMetal.BASIN)
	var fits := _near(basin, AnimsMetal.BASIN, 0.035)
	for k in 3:
		fits = fits and _near(ModelsMetal.seen(ModelsMetal.POUR_AT, 90.0, ModelsMetal.mould_at(k)), Vector3(AnimsMetal.POUR_X[k], 0, AnimsMetal.POUR_Z), 0.02)
	_ok(_at(_beat("relau", 0, "pour_tin"), ModelsMetal.POUR_AT, 90.0) and fits, "the pourer has the basin at the left hand and the moulds before the feet, where the ladle goes")
	var kn := true
	for k in 2:
		kn = kn and _near(ModelsMetal.seen(ModelsMetal.KNOCK_AT, 90.0, ModelsMetal.mould_at(1 + k)), Vector3(AnimsMetal.KNOCK_X[1 - k], 0, AnimsMetal.KNOCK_Z), 0.02)
	_ok(_at(_beat("relau", 1, "stack_tin"), ModelsMetal.KNOCK_AT, 90.0) and kn and _near(ModelsMetal.seen(ModelsMetal.KNOCK_AT, 90.0, ModelsMetal.BOARD), AnimsMetal.BOARD, 0.02), "whoever knocks the blocks out has the moulds before the knees and the board at the left hand")
	var tr := ModelsMetal.seen(ModelsMetal.WASH_AT, 270.0, ModelsMetal.TROUGH)
	var tr2 := ModelsMetal.seen(ModelsMetal.WASH_AT2, 270.0, ModelsMetal.TROUGH)
	_ok(_at(_beat("relau", 1, "pan"), ModelsMetal.WASH_AT, 270.0) and _at(_beat("relau", 2, "pan"), ModelsMetal.WASH_AT2, 270.0) and absf(tr.z - 0.21) < 0.02 and absf(tr2.z - 0.21) < 0.02 and absf(tr.x) < ModelsMetal.TROUGH_LEN * 0.5 - 0.1 and absf(tr2.x) < ModelsMetal.TROUGH_LEN * 0.5 - 0.1,
		"the washers squat at the trough, the water before their feet")
	var side := true   # on the screen (the camera looks along x + z): blower, trunks and furnace side by side, the pourer clear of the furnace
	side = side and (ModelsMetal.FURN.x - ModelsMetal.FURN.z) - (ModelsMetal.SEAT.x - ModelsMetal.SEAT.z) > 0.45
	side = side and absf((ModelsMetal.KNOCK_AT.x - ModelsMetal.KNOCK_AT.z) - (ModelsMetal.FURN.x - ModelsMetal.FURN.z)) > 0.4
	side = side and absf((ModelsMetal.POUR_AT.x - ModelsMetal.POUR_AT.z) - (ModelsMetal.FURN.x - ModelsMetal.FURN.z)) > 0.4
	_ok(side, "as the camera sees them the blower sits beside the furnace, not behind it, and nobody stands before the fire")
	_ok(_at(_beat("tukang", 1, "blow_bellows", true), ModelsMetal.SMITH_SEAT, ModelsMetal.SMITH_F) and _beat("tukang", 1, "blow_bellows").is_empty() and _beat("tukang", 0, "forge", true).size() == 4,
		"at the smithy with charcoal a helper sits at the twin bellows while the smith forges; without, nobody does")
	_ok(_beat("lombong", 3, "cast_tin", true).is_empty() and _beat("lombong", 3, "smelt", true).is_empty() and _beat("lombong", 3, "cast_tin").size() == 4 and _beat("lombong", 0, "mine", true).size() == 4, "a mine that sends ore casts nothing: its fourth hand sorts and loads ore")
	# piles and loads
	var ore_load := Cargo.pack("bijih", Cargo.way("bijih", false, 0), 1)
	var om: ArrayMesh = Anim.item(Cargo.item(ore_load))
	var tin_load := Cargo.pack(Cargo.look("timah", "relau"), Cargo.way("timah", false, 0), 1)
	var tm: ArrayMesh = Anim.item(Cargo.item(tin_load))
	var plain_tin: ArrayMesh = Anim.item(Cargo.item(Cargo.pack(Cargo.look("timah", "lombong"), Cargo.way("timah", false, 0), 1)))
	_ok(Cargo.look("bijih", "lombong") == "bijih" and om != null and om.get_aabb().size.length() > 0.1 and Cargo.WAYS[Cargo.way_of(ore_load)] == "pole", "ore is carried in a pair of baskets on a pole")
	_ok(Cargo.look("timah", "relau") == "timah_ikat" and Cargo.look("timah", "lombong") == "timah" and tm != null and plain_tin != null and tm != plain_tin and tm.get_aabb().size.length() > 0.08, "tin from the house goes as bundles of ten blocks tied with rattan; the mine's own tin as it always did")
	house.stock["timah"] = g.piles.unit(house) * 3.0
	g.piles.show(house, true)
	pile = SiteStock.of(house)
	_ok(pile != null and int(pile.get_meta("n")) == 3 and str(pile.get_meta("lk")) == "timah_ikat" and is_equal_approx(SiteStock.spot("relau")[0], ModelsMetal.PILE.x) and is_equal_approx(SiteStock.spot("relau")[1], ModelsMetal.PILE.z), "three batches lie at the house as three bundles, beside the board where they are tied")
	house.stock.erase("timah")
	g.piles.show(house, true)

	print("METAL 9. the helper at the smithy's bellows")
	_staff(g, smith)
	await ReviewWood._run(m, 1.0)
	_call(g, smith)
	g.res["arang"] = 40.0
	var did := {}
	var blew := [0.0]
	var each2 := func(dt: float) -> void:
		feed(g, smith)
		g.res["keris"] = 0.0   # (never "enough" of them)
		smith.stock.erase("keris")
		for u in a.folk:
			if u.work == smith and u.state == "work" and not u.walking and u.beat != null and u.why == "":
				did[u.beat.anim] = true
				if u.beat.anim == "blow_bellows":
					blew[0] += dt
	for k in 6:   # (they take their rests and carry the keris off between: half a minute at a time until both were seen)
		await ReviewWood._run(m, 30.0, each2)
		if did.has("forge") and blew[0] > 5.0:
			break
	_ok(smith.workers >= 2 and did.has("blow_bellows") and did.has("forge") and not did.has("smelt") and blew[0] > 5.0, "with charcoal: forging, and %.0f s at the twin bellows (seen: %s)" % [blew[0], str(did.keys())])
	did.clear()
	blew[0] = 0.0
	g.res["arang"] = 0.0
	for u in a.folk:
		if u.cargo == "arang":
			u.loot = 0.0   # (nobody is still on the way with some)
	var each3 := func(_dt: float) -> void:
		feed(g, smith, false)
		g.res["keris"] = 0.0
		smith.stock.erase("keris")
		for u in a.folk:
			if u.work == smith and u.state == "work" and not u.walking and u.beat != null and u.why == "":
				did[u.beat.anim] = true
	smith.prog = 0.0
	smith.better = false
	await ReviewWood._run(m, 1.0, each3)   # (they leave the bellows)
	did.clear()
	for k in 6:   # (a minute at the least, and on until the smith has come round to the forge; the bellows stand still all that time)
		await ReviewWood._run(m, 30.0, each3)
		if k > 0 and did.has("forge"):
			break
	_ok(did.has("forge") and not did.has("blow_bellows"), "without: as it always was (seen: %s)" % str(did.keys()))

	print("METAL 10. on the cards (Chain)")
	g.res["arang"] = 40.0
	g.res["bijih"] = 0.0
	feed(g, house)
	var lines: PackedStringArray = []
	for lang in 3:
		L.lang = lang
		lines.append(Chain.text("relau", g))
	L.lang = 1
	var st := Chain.steps("relau", g)
	_ok(st.size() == 3 and st[0] == ["bijih", "arang"] and st[1] == ["timah"] and not Chain.OWN.has("relau"), "the house, worked out from data.gd like every other:  %s" % "  |  ".join(lines))
	st = Chain.steps("lombong", g)
	_ok(g.out_res(mine) == "bijih" and st.size() == 4 and st[0] == ["bijih"] and st[1] == ["b:relau"] and st[2] == ["timah"], "the mine while it sends ore:  %s" % Chain.text("lombong", g))
	_ok(Chain.users("arang")[0] == ["tukang", "relau"] and Chain.users("bijih")[1] == ["relau"] and D.makers("bijih") == ["lombong"], "charcoal is for the smithy and the house, ore is made at the mine for the house")
	var tip_ok := true
	for lang in 3:
		L.lang = lang
		var tip := Chain._tip(m.ui, "bijih")
		tip_ok = tip_ok and tip.contains(L.t("b_lombong")) and tip.contains(L.t("b_relau"))
	L.lang = 1
	_ok(tip_ok, "a tap on ore says who makes it and who uses it, in three languages:  %s" % Chain._tip(m.ui, "bijih").replace("\n", " / "))
	_ok(Cards.CARDS.has("relau") and BuildCard.FOR.has("relau"), "the house has its card of the old days and says what it is for")
	L.lang = was_lang

	print("METAL 11. in a short run none of it exists")
	smith.stock["arang"] = 12.0
	smith.prog = 0.0
	var was_run := g.run
	g.run = Cabaran.new()
	_ok(not g.offered("relau") and g.can_build("relau") != "" and g.offered("lombong"), "the house is not offered and cannot be built")
	_ok(not g.ways.on() and is_same(g.recipe(mine), mine_def) and g.out_res(mine) == "timah" and is_same(g.recipe(smith), smith_def) and not g.wants(smith).has("arang") and not MetalScene.other(g, smith) and not MetalScene.other(g, mine),
		"mine and smithy work by their own recipes whatever stands and lies there")
	_ok(Chain.steps("lombong", g) == Chain.steps("lombong") and not (Chain.steps("tukang", g)[0] as Array).has("/arang"), "and their cards read as they always did")
	g.run = was_run
	_ok(g.offered("relau") and g.out_res(mine) == "bijih" and g.ways.better(smith), "back in one's own kampung it is all there again")
	smith.stock.erase("arang")

	L.lang = was_lang
	g.sky.speed = 1.0
	print("METAL all well" if _bad == 0 else "METAL failed: %d" % _bad)
