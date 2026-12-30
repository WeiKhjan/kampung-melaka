class_name ReviewCloth
extends RefCounted
## Review and check of the cloth chain: fibre, plain cloth and dyed cloth; the Fibre Shelter, the Weaving House and the
## Dye Yard.
##   --cloth=<step>[,<pieces>]   for a picture: the three side by side, staffed in full and kept at that step of a batch
##                               (peel beat, yarn weave, stir lift hang; "run": left to work), with that many pieces on
##                               their piles; a third word "ship": a Harbour's thread on the rail, "fetch": and a weaver
##                               on the way back from the jetty with more
##   --cloth=info,<building>[,starved]   its own panel with the chain line
##   --cloth=card,<building>             its build card
##   --check=cloth               the rules, the three at work, the thread from the ships, an old save, the hours away,
##                               and a Cabaran run in which none of it exists

const ALL := ["pondok_serat", "tenun", "celup"]
## Which step the others are at, when a picture asks for a step of one.
const WITH := {"peel": ["peel", "yarn", "stir"], "beat": ["beat", "weave", "lift"], "yarn": ["peel", "yarn", "stir"], "weave": ["beat", "weave", "hang"],
	"stir": ["peel", "weave", "stir"], "lift": ["beat", "weave", "lift"], "hang": ["peel", "weave", "hang"]}

static var _bad := 0
static var _held := {}      # building -> [from, to]: the part of a batch it is kept in (pose)
static var _piles := {}     # building -> the units that lie on its pile in a posed picture

static func _ok(good: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if good else "FAIL", what])
	if not good:
		_bad += 1

## All its places filled, with hands taken from elsewhere if nobody is free; its own stock full of what it works with.
static func staff(g: Game, b: Game.Bld) -> void:
	while b.workers < b.slots:
		if g.free_pop <= 0:
			var from: Game.Bld = null
			for o in g.blds:
				if o.workers > 0 and D.B[o.id].get("chain", "") != "cloth" and (from == null or o.workers > from.workers):
					from = o
			if from == null:
				break
			g.assign(from, -1)
		if g.assign(b, 1) != "":
			break
	for r: String in g.wants(b):
		b.stock[r] = g.stock_cap(b, r)

static func pose(m: Node, how: String) -> void:
	var g: Game = m.game
	var w := how.split(",")
	var step := w[0]
	g.sky.raining = false
	g.sky.next_rain = 99999.0
	if step == "card":
		m.ui.about.open(w[1])
		return
	var lvl := 1
	for q in w:
		if q.begins_with("l") and q.length() == 2:   # "l2": all three at that level
			lvl = int(q.right(1))
	# a street of cloth-makers: the three side by side, on the nearest free ground to the palace
	var home: Vector3 = g.find("istana").center() if g.find("istana") != null else Vector3(Terrain.N * 0.5, 0, Terrain.N * 0.5)
	var best := Vector2i(-1, -1)
	var far := 1e9
	for i0 in range(2, Terrain.N - 8):
		for j0 in range(2, Terrain.N - 4):
			var d := Vector2(i0 + 3 - home.x, j0 + 1 - home.z).length()
			if d < far and d > 5.0 and g.can_place(ALL[0], i0, j0) == "" and g.can_place(ALL[1], i0 + 2, j0) == "" and g.can_place(ALL[2], i0 + 4, j0) == "" \
				and g.can_place(ALL[1], i0 + 2, j0 + 2) == "" and g.can_place(ALL[1], i0 + 4, j0 + 2) == "":
				far = d
				best = Vector2i(i0, j0)
	if best.x >= 0:
		for b in g.blds.duplicate():   # (nothing stands before them in the picture)
			if b.i + b.w() > best.x - 2 and b.i < best.x + 11 and b.j >= best.y + 2 and b.j < best.y + 8 and b.id != "istana":
				g.demolish(b)
		for k in 3:
			if g.find(ALL[k]) == null:
				ReviewWood.built(g, ALL[k], best + Vector2i(k * 2, 0), lvl)
		print("CLOTH street at %s" % best)
	if not w.has("low"):   # (plenty in the stores: nobody is called away to carry)
		for r: String in ["serat", "kain", "kain_celup"]:
			g.res[r] = g.cap * 0.7
	for id: String in ALL:
		var b := g.find(id)
		if b == null:
			continue
		staff(g, b)
		if w.size() > 1 and w[1].is_valid_int():
			_piles[b] = g.piles.unit(b) * int(w[1])
			b.stock[g.piles.good(b)] = float(_piles[b])
			g.piles.show(b, true)
		if WITH.has(step):
			_held[b] = ReviewWood.span(id, WITH[step][ALL.find(id)])
			b.prog = float(_held[b][0]) + 0.02
	if w.has("ship") or w.has("fetch"):   # a ship lies at the jetty
		for b in g.blds:
			if b.id == "tenun":
				ClothScene.hanks_home(b)
				if w.has("ship"):
					b.node.set_meta(&"thread_of", g.ship)
		if w.has("fetch") and g.find("pelabuhan") != null:
			g.ship_cd = 0.0
			g._ship_tick(0.01)
			g.ship["t"] = 20.0
			g.ship["docked"] = true
			g.agents.ship_t = 9.0
	if step == "info":
		var b := g.find(w[1])
		if w.size() > 2 and w[2] == "starved":
			var need: Array = (D.B[w[1]].get("in", {}) as Dictionary).keys()
			m.get_tree().process_frame.connect(func() -> void: Chain.starve(g, b, need))
		m.ui.open_info(b)
		return
	# (While it waits for the picture nothing is drawn, which takes most of the time without a graphics card. It counts in
	# frames of the capture's own --fixed-fps 20, and the last three seconds are drawn, so shadows and shaders are there.)
	var blind := int((float(m.arg("wait", "1.0")) - 3.0) * 20.0) if m.arg("shot") != "" and m.arg("steady") == "20" else 0
	if blind > 0:
		RenderingServer.render_loop_enabled = false
	var frames := [0]
	m.get_tree().process_frame.connect(func() -> void:
		frames[0] += 1
		if blind > 0 and frames[0] == blind:
			RenderingServer.render_loop_enabled = true
		if frames[0] < 200:   # they are at their doors at once
			for u in g.agents.folk:
				if u.work != null and u.work.id in ALL and u.state in ["to_work", "idle"] and u.pos.distance_to(g.door(u.work)) > 2.5:
					u.pos = g.door(u.work)
					u.state = "to_work"
					u.path = PackedVector2Array()
		for id: String in ALL:
			var b := g.find(id)
			if b == null:
				continue
			for r: String in g.wants(b):
				b.stock[r] = g.stock_cap(b, r)
			if _piles.has(b) and absf(g.stock_of(b) - float(_piles[b])) > 0.01:   # (the pile stays as asked, whatever is made and fetched)
				b.stock[g.piles.good(b)] = float(_piles[b])
				g.piles.show(b, true)
			if _held.has(b):
				var s: Array = _held[b]
				if b.prog >= float(s[1]) - 0.012 or b.prog < float(s[0]) + 0.012:
					b.prog = float(s[0]) + 0.015)

## Somebody who has a routine there does it at these places: [building, slot, motion, where, facing].
const SPOTS := [["pondok_serat", 0, "peel_bark", ModelsCloth.AT_PEEL, 90.0], ["pondok_serat", 0, "beat_bark", ModelsCloth.AT_BEAT, 0.0],
	["pondok_serat", 1, "comb_fibre", ModelsCloth.AT_COMB, 0.0], ["tenun", 0, "weave_strap", ModelsCloth.AT_WEAVE, 90.0],
	["tenun", 1, "spin_wheel", ModelsCloth.AT_SPIN, ModelsCloth.SPIN_FACE], ["tenun", 0, "twist_yarn", ModelsCloth.AT_TWIST, 45.0]]
const MOTIONS := {"pondok_serat": ["peel_bark", "beat_bark", "comb_fibre"], "tenun": ["twist_yarn", "spin_wheel", "weave_strap"], "celup": ["stir_dye", "lift_dye", "hang_dyed"]}

static func _still(g: Game) -> void:
	g.sky.raining = false
	g.sky.next_rain = 99999.0
	g.sky.t = 0.22
	g.sky.speed = 0.0

static func _off_ground(g: Game, id: String) -> void:
	while g.find(id) != null:
		g.demolish(g.find(id))

## A ship lies at the jetty, just come in (a new one: every ship is asked for thread once).
static func _ship_in(g: Game) -> void:
	g.ship = {}
	g.ship_cd = 0.0
	g._ship_tick(0.01)
	if not g.ship.is_empty():
		g.ship["t"] = 12.0
		g.ship["docked"] = true

static func check(m: Node) -> void:
	_bad = 0
	var g: Game = m.game
	var a := g.agents
	var was_lang := L.lang
	_still(g)
	for id: String in ALL:
		_off_ground(g, id)
	for u in a.folk:
		if u.cargo in ["serat", "kain", "kain_celup"]:
			u.loot = 0.0
	for r: String in ["serat", "kain", "kain_celup"]:
		g.res[r] = 0.0
	await ReviewWood._run(m, 0.5, Callable(), 1.0)

	print("CLOTH 1. three goods, known only once they are real")
	_ok(D.WORKSHOP_GOODS.has("serat") and D.WORKSHOP_GOODS.has("kain") and D.WORKSHOP_GOODS.has("kain_celup") and not D.RES.has("benang") and not D.RES.has("kain_halus"), "fibre, plain cloth and dyed cloth are workshop goods; thread is none")
	var named := true
	for lang in 3:
		L.lang = lang
		for r: String in ["serat", "kain", "kain_celup"]:
			named = named and L.t(r) != r and L.t("tip_" + r) != "tip_" + r and Thumbs.ICONS.has(r)
		for id: String in ALL:
			named = named and L.t("b_" + id) != "b_" + id and Cards.CARDS.has(id) and BuildCard.FOR.has(id)
	L.lang = was_lang
	_ok(named, "goods and workshops are named and explained in three languages, with icons, build cards and cards of the old days")
	_ok(is_equal_approx(float(D.PRICE["serat"]), 0.7) and is_equal_approx(float(D.PRICE["kain"]), 5.0) and is_equal_approx(float(D.PRICE["kain_celup"]), 7.5), "priced 0.7, 5.0 and 7.5")
	var ps: Dictionary = D.B["pondok_serat"]
	var tn: Dictionary = D.B["tenun"]
	var cl: Dictionary = D.B["celup"]
	_ok(ps["cost"] == {"kayu": 25} and ps["unlock"] == 2 and ps["workers"] == 2 and ps["w"] == 2 and ps["d"] == 2 and not ps.has("in") and ps["out"] == {"serat": 6} and ps["cycle"] == 24.0, "Fibre Shelter: 25 logs, Palace 2, two hands, 6 fibre in 24 s, nothing taken in")
	_ok(tn["cost"] == {"kayu": 70, "emas": 40} and tn["unlock"] == 2 and tn["workers"] == 2 and tn["in"] == {"serat": 6} and tn["out"] == {"kain": 2} and tn["cycle"] == 30.0, "Weaving House: 70 logs and 40 gold, Palace 2, 6 fibre to 2 cloths in 30 s")
	_ok(cl["cost"] == {"kayu": 60, "emas": 50} and cl["unlock"] == 3 and cl["workers"] == 2 and cl["in"] == {"kain": 2, "kayu": 1, "air": 2} and cl["out"] == {"kain_celup": 2} and cl["cycle"] == 24.0, "Dye Yard: 60 logs and 50 gold, Palace 3, 2 cloths, a log and 2 water to 2 dyed in 24 s")
	_ok(not g.good_known("serat") and not g.good_known("kain") and not g.good_known("kain_celup") and g.market_get("kain", "padi", 10.0) == 0 and g.market_get("padi", "kain_celup", 100.0) == 0, "with none of the three standing no cloth is known, and the market knows none")
	var named_early := 0
	for k in 40:
		for kind: String in ["junk", "dhow"]:
			for d: Dictionary in g.make_deals(kind):
				for r: String in ["serat", "kain", "kain_celup"]:
					named_early += 1 if (d["give"] as Dictionary).has(r) or (d["get"] as Dictionary).has(r) else 0
	_ok(named_early == 0, "and no ship asks for any (80 ships)")

	print("CLOTH 2. an old save")
	var n_blds := g.blds.size()
	var saved: Dictionary = JSON.parse_string(g.save_text())
	for r: String in ["serat", "kain", "kain_celup"]:
		(saved["res"] as Dictionary).erase(r)
	saved.erase("firsts")
	_ok(await _reload(m, saved) and g.blds.size() == n_blds, "a save from before the cloth chain loads: %d buildings" % g.blds.size())
	_ok(float(g.res.get("serat", -1.0)) == 0.0 and float(g.res.get("kain", -1.0)) == 0.0 and float(g.res.get("kain_celup", -1.0)) == 0.0 and not g.good_known("kain"), "with none of the three goods, none known")
	a = g.agents

	print("CLOTH 3. built, and from fibre to dyed cloth")
	for r: String in g.res:
		if not D.WORKSHOP_GOODS.has(r):
			g.res[r] = maxf(float(g.res[r]), 600.0)
	var bs := {}
	var built := true
	for id: String in ALL:
		var at := Demo.spot(g, id)
		var logs := float(g.res["kayu"])
		built = built and g.can_build(id) == "" and g.can_place(id, at.x, at.y) == ""
		var b := g.place(id, at.x, at.y)
		built = built and b != null and is_equal_approx(logs - float(g.res["kayu"]), float(D.cost(id, 0)["kayu"]))
		if b == null:
			break
		if g.works.is_site(b):
			g.works._drop(g.works.job_of(b))
			g._stand(b, false)
		bs[id] = b
	_ok(built and bs.size() == 3, "all three can be built here and cost what the plan says")
	if bs.size() < 3:
		print("CLOTH failed: %d" % _bad)
		return
	_ok(g.good_known("serat") and g.good_known("kain") and g.good_known("kain_celup"), "with them the three goods are known")
	var harbour := g.find("pelabuhan")
	_ok(harbour != null, "a Harbour stands in this town")
	var shelter: Game.Bld = bs["pondok_serat"]
	var house: Game.Bld = bs["tenun"]
	var yard: Game.Bld = bs["celup"]
	for id: String in ALL:
		staff(g, bs[id])
	_ok(shelter.workers == 2 and house.workers == 2 and yard.workers == 2, "two hands each")
	await ReviewWood._run(m, 1.0)
	_at_doors(g)
	var notes: Array = []
	var on_spot := func(text: String, _k: int, _w: Callable) -> void: notes.append(text)
	g.spot.connect(on_spot)
	g.firsts.clear()
	_ship_in(g)
	house.node.set_meta(&"hanks", ClothScene.HANK_LOW)
	var t := await _measure(m, bs, 200.0)
	g.spot.disconnect(on_spot)
	for id: String in ALL:
		_rates(g, bs[id], t[bs[id]], {"pondok_serat": 6.0, "tenun": 3.0, "celup": 2.0}[id], 200.0)
	# (what is heard is played with the drawn figure, and nothing is drawn here: so the table of strokes is looked at)
	var sounds := true
	for id: String in MOTIONS:
		for an: String in MOTIONS[id]:
			var l: Array = Life.SOUND.get(an, [])
			sounds = sounds and not l.is_empty() and l.all(func(e: Array) -> bool: return Sfx.SOUNDS.has(e[1]))
	_ok(sounds, "each of the nine motions has its sounds, every one of them known")
	var on_stroke := true
	for n in 4:   # (AnimsCloth._beat: four blows of 0.8 s in 3.2 s, down in the middle of each)
		on_stroke = on_stroke and Life.SOUND["beat_bark"][n][1] == "pound" and is_equal_approx(float(Life.SOUND["beat_bark"][n][0]), (n * 0.8 + 0.4) / 3.2)
	var knocks: Array = Life.SOUND["weave_strap"].filter(func(e: Array) -> bool: return e[1] == "loom").map(func(e: Array) -> float: return fposmod(float(e[0]) * 8.0, 4.0))
	_ok(on_stroke and knocks.size() == 4 and absf(knocks[0] - 0.62) < 0.03 and absf(knocks[1] - 1.25) < 0.03 and absf(knocks[2] - 0.62) < 0.03 and absf(knocks[3] - 1.25) < 0.03, "the mallet thumps on the bark four times a round, the loom beats when the stick comes down (%s s)" % str(knocks))
	_ok(notes.count(L.t("first_kain_celup")) == 1 and g.firsts.seen.has("kain_celup") and not g.firsts.seen.has("serat") and not g.firsts.seen.has("kain"), "one note of the first dyed cloth, none of fibre or plain cloth")
	var kept: Dictionary = JSON.parse_string(g.save_text())
	_ok((kept.get("firsts", []) as Array).has("kain_celup"), "and the save keeps it, so it is told once")

	print("CLOTH 4. bright thread from the ships")
	var f: Dictionary = t["fetch"]
	_ok(ClothScene.hanks_of(g, house) >= ClothScene.HANK_LOW, "with a Harbour, ship thread hangs on the rail (%d hanks)" % ClothScene.hanks_of(g, house))
	_ok((f["states"] as Dictionary).size() == 4 and float(f["quay"]) < 1.0, "a weaver walked to the jetty and stood %.1f tiles from the hanks on the quay (%s)" % [float(f["quay"]), str((f["states"] as Dictionary).keys())])
	_ok(f["pack"] and int(f["most"]) == ModelsCloth.HANKS, "came home with hanks in both arms, and the rail was full again (%d)" % int(f["most"]))
	_ok(int(f["trips"]) >= 1 and int(f["trips"]) <= (f["ships"] as Array).size(), "one walk for a ship, not more (%d for %d ships)" % [int(f["trips"]), (f["ships"] as Array).size()])
	_ok(not D.WORKSHOP_GOODS.has("hanks") and not g.res.has("hanks"), "the thread is no good of the stores: nothing to buy, count or set")
	# sent elsewhere on the way: the errand is dropped, nobody is stuck
	_ship_in(g)
	var gone: Agents.Unit = null
	var w := 0.0
	while w < 40.0 and gone == null:
		w += await _fed(m, bs)
		for u in a.folk:
			if u.work == house and u.state.begins_with("thread"):
				gone = u
	_ok(gone != null, "another ship, another walk")
	if gone != null:
		var n0 := house.workers
		g.assign(house, -1)
		g.assign(house, -1)
		await ReviewWood._run(m, 6.0)
		var stuck := 0
		for u in a.folk:
			stuck += 1 if u.state.begins_with("thread") and u.work != house else 0
		_ok(n0 == 2 and house.workers == 0 and stuck == 0, "all hands taken away meanwhile: nobody goes on with an errand of a house they left")
		staff(g, house)

	var asked := {}   # (ships buy what the stores are fullest of, by its worth: so the stores are filled with cloth)
	var res0: Dictionary = g.res.duplicate()
	for r: String in g.res:
		g.res[r] = 500.0 if r in ["kain", "kain_celup"] else 20.0
	for k in 60:
		for kind: String in ["junk", "dhow"]:
			for q: Dictionary in g.make_deals(kind):
				for r: String in ["serat", "kain", "kain_celup"]:
					if (q["give"] as Dictionary).has(r) or (q["get"] as Dictionary).has(r):
						asked[r] = int(asked.get(r, 0)) + 1
	_ok(asked.has("kain") and asked.has("kain_celup"), "ships buy cloth once it is woven here and the stores are full of it (120 ships: %s)" % str(asked))
	g.res = res0

	print("CLOTH 5. without a Harbour")
	_off_ground(g, "pelabuhan")
	g.recompute()
	house.prog = 0.0
	await ReviewWood._run(m, 0.5)
	_at_doors(g)
	_ok(ClothScene.hanks_of(g, house) == 0, "no ship thread on the rail")
	var t2 := await _measure(m, bs, 130.0)
	_rates(g, house, t2[house], 2.0, 130.0)
	_ok((t2["fetch"]["states"] as Dictionary).is_empty(), "and nobody walks to a jetty that is not there")

	print("CLOTH 6. what lies and hangs there follows the batch")
	var d := ClothScene.parts(house)
	var lens: Array = []
	for p: float in [0.0, 0.3, 0.6, 0.95]:
		house.prog = p
		ClothScene.update(g, house, 0.0)
		lens.append(snappedf((d["web"] as MeshInstance3D).transform.basis.z.length(), 0.001))
	_ok(lens[0] < lens[1] and lens[1] < lens[2] and lens[2] < lens[3] and lens[3] <= ModelsCloth.WEB_MAX + 0.001, "the cloth on the loom grows: %s" % str(lens))
	d = ClothScene.parts(yard)
	d["at"] = []
	d["t"] = 99.0
	var hung: Array = []
	for p: float in [0.0, 0.1, 0.21, 0.5, 0.75, 0.98]:
		yard.prog = p
		ClothScene.update(g, yard, 0.0)
		hung.append((d["hung"] as Array).filter(func(c: MeshInstance3D) -> bool: return c.visible).size())
	d["t"] = 0.0
	_ok(hung[0] == 8 and hung[1] < 8 and hung[2] == 0 and hung[3] > 0 and hung[4] > hung[3] and hung[5] == 8, "the lines are emptied and fill with colour: %s cloths" % str(hung))
	_ok(Life.STAGES["tenun"][0][0] == ClothScene.S_YARN and Life.STAGES["celup"][0][0] == ClothScene.S_STIR and Life.STAGES["celup"][1][0] == ClothScene.S_LIFT, "the routines change step where the scene does")
	var yellow := 0
	for k in 8:
		var gold := 0
		for i in 12:
			for j in 12:
				var c := ModelsCloth.pattern(k, (i + 0.5) / 12.0, (j + 0.5) / 12.0)
				gold += 1 if c.h > 0.11 and c.h < 0.19 and c.s > 0.5 and c.v > 0.6 else 0
		yellow += 1 if gold > 72 else 0
	_ok(yellow == 0, "none of the eight cloths is a yellow one")
	var there := true
	for s: Array in SPOTS:
		there = there and ReviewWood._at(ReviewWood._beat(s[0], s[1], s[2]), (s[3] as Vector3).x, (s[3] as Vector3).z, fposmod(float(s[4]), 360.0))
	_ok(there, "peeler, beater, comber, weaver, spinner and twister sit where the model has their log, block, loom, wheel and mat")
	var jars := true
	for q: Array in [[0, 0], [1, 1]]:
		var bt := ReviewWood._beat("celup", q[0], "stir_dye")
		jars = jars and ReviewWood._at(bt, ModelsCloth.JARS[q[1]].x, ModelsCloth.JARS[q[1]].z - ModelsCloth.REACH, 0.0)
	_ok(jars and ReviewWood._at(ReviewWood._beat("celup", 0, "lift_dye"), ModelsCloth.VAT.x, ModelsCloth.VAT.z - ModelsCloth.REACH, 0.0), "the stirrers and the lifter stand an arm's length behind their jars")

	print("CLOTH 7. piles and loads")
	for id: String in ALL:
		var b: Game.Bld = bs[id]
		var r := g.piles.good(b)
		b.stock[r] = g.piles.unit(b) * 3.0
		g.piles.show(b, true)
		var pile := SiteStock.of(b)
		_ok(pile != null and pile.mesh != null and int(pile.get_meta("n")) == 3 and str(pile.get_meta("lk")) == r, "%s: three batches lie on its pile as three pieces of %s" % [id, r])
		var ld: ArrayMesh = Anim.item(Cargo.item(Cargo.pack(r, Cargo.way(r, false, 0), 1)))
		_ok(ld != null and ld.get_aabb().size.length() > 0.1 and Cargo.GOODS.has(r), "  and it is carried as itself (%s)" % Cargo.WAYS[Cargo.way(r, false, 0)])

	print("CLOTH 8. sold, never at a profit from the market")
	if g.market() == null:   # (this town has none: one is placed)
		g.res["kayu"] = 500.0
		g.res["emas"] = 500.0
		var at := Demo.spot(g, "tukar")
		var mk := g.place("tukar", at.x, at.y, true)
		if mk != null and g.works.is_site(mk):
			g.works._drop(g.works.job_of(mk))
			g._stand(mk, false)
	g.cap = maxi(g.cap, 3000)
	var worst := 0.0
	for x: String in D.MARKET:
		for y: String in ["serat", "kain", "kain_celup"]:
			if x == y:
				continue
			g.res[x] = 1000.0
			g.res[y] = 1000.0
			worst = maxf(worst, g.market_get(y, x, float(g.market_get(x, y, 500.0))) / 500.0)
			worst = maxf(worst, g.market_get(x, y, float(g.market_get(y, x, 500.0))) / 500.0)
	_ok(g.market() != null and worst > 0.0 and worst < 1.0, "every swap there and back with the three goods loses something: at most %.0f %% comes back" % (worst * 100.0))
	_ok(g.market_get("kain", "emas", 100.0) > 0 and g.market_get("kain", "emas", 100.0) <= 100.0 * float(D.PRICE["kain"]), "and the market never pays more for cloth than a ship")

	print("CLOTH 9. the auto-player's hands, and while the player is away")
	var put_up := true
	for id: String in Demo.FIRST_CLOTH:
		_off_ground(g, id)
		for r: String in ["kayu", "emas"]:
			g.res[r] = 1000.0
		put_up = put_up and Demo.try_build(g, id)
		for j in g.works.jobs.duplicate():   # (the builders are on their way: it stands at once)
			if j.b.id == id:
				g.works._drop(j)
				g._stand(j.b, false)
		bs[id] = g.find(id)
	_ok(put_up and Demo.FIRST_CLOTH == (["pondok_serat", "tenun", "celup"] as Array[String]) and bs.values().all(func(b: Game.Bld) -> bool: return b != null), "the auto-player finds room for all three, and builds them in the order in which they feed each other")
	for id: String in ALL:
		while bs[id].workers > 0:
			g.assign(bs[id], -1)
	Demo.plan_jobs(g, {})
	_ok(bs.values().all(func(b: Game.Bld) -> bool: return b.workers > 0), "and sends hands to each (%s)" % str(bs.values().map(func(b: Game.Bld) -> int: return b.workers)))
	for id: String in ALL:
		staff(g, bs[id])
	g.res["serat"] = 10.0
	g.res["kain"] = 5.0
	g.res["kain_celup"] = 5.0
	var away: Dictionary = JSON.parse_string(g.save_text())
	away["time"] = Luck.date() - 7200.0
	var back := await _reload(m, away)
	a = g.agents
	_ok(back and float(g.offline_gain.get("serat", 0.0)) > 0.0 and not g.offline_gain.has("kain") and not g.offline_gain.has("kain_celup"), "two hours away: fibre was gathered (+%d), no cloth woven or dyed (%s)" % [int(g.offline_gain.get("serat", 0.0)), str(g.offline_gain.keys())])
	_ok(g.find("tenun") != null and g.find("celup") != null and g.find("pondok_serat") != null, "the three stand in the save")
	g.offline_gain = {}

	print("CLOTH 10. in a short run none of it exists")
	var was_run := g.run
	g.run = Cabaran.new()
	var none := true
	for id: String in ALL:
		none = none and not g.offered(id) and g.can_build(id) != ""
	_ok(none and ClothScene.hanks_of(g, g.find("tenun")) == 0 and not ClothScene.sets_off(a, a.folk[0], g.find("tenun")), "none of the three is offered or can be built, and nobody fetches thread")
	g.run = was_run
	_ok(g.offered("tenun") and g.offered("celup") and g.offered("pondok_serat"), "back in one's own kampung they are all there again")

	L.lang = was_lang
	g.sky.speed = 1.0
	print("CLOTH all well" if _bad == 0 else "CLOTH failed: %d" % _bad)

static func _reload(m: Node, d: Dictionary) -> bool:
	var g: Game = m.game
	var off := Game.SAVE_OFF
	Game.SAVE_OFF = false
	var ok := SaveFile.write(JSON.stringify(d))
	g._unload()
	ok = g.load_game() and ok
	Game.SAVE_OFF = off
	_still(g)
	await ReviewWood._run(m, 1.0)
	return ok

static func _at_doors(g: Game) -> void:
	for u in g.agents.folk:   # (at their door at once: the town is large)
		if u.work != null and u.work.id in ALL:
			u.pos = g.door(u.work)

## One frame, with what the workshops work with always at hand, whatever the carriers are doing.
static func _fed(m: Node, bs: Dictionary) -> float:
	Engine.time_scale = 6.0
	var dt: float = await Review._frame(m)
	Engine.time_scale = 1.0
	_feed(m.game, bs)
	return dt

static func _feed(g: Game, bs: Dictionary) -> void:
	for id: String in bs:
		for r: String in g.wants(bs[id]):
			g.stock_put(bs[id], r, 99.0)

## The three at work for `secs`: batches, hours worked, what was made, who did what, and the walk to the jetty.
static func _measure(m: Node, bs: Dictionary, secs: float) -> Dictionary:
	var g: Game = m.game
	var out := {"fetch": {"states": {}, "quay": 99.0, "pack": false, "most": 0, "trips": 0, "was": "", "ships": []}}
	var made0: Dictionary = g.piles.made.duplicate()
	for id: String in bs:
		out[bs[id]] = {"wraps": 0, "work": 0.0, "last": (bs[id] as Game.Bld).prog, "anims": {}, "with": 0.0, "off": 0.0, "per": 0.0}
	var each := func(dt: float) -> void:
		_feed(g, bs)
		for id: String in bs:
			var b: Game.Bld = bs[id]
			var t: Dictionary = out[b]
			if b.prog < float(t["last"]) - 0.5:
				t["wraps"] = int(t["wraps"]) + 1
			t["last"] = b.prog
			t["per"] = maxf(float(t["per"]), g.batch(b))
			if b.prog > 0.0 and b.eff > 0.0:
				t["work"] = float(t["work"]) + dt * b.eff / b.slots * g.work_mult()
			var step := Life.stage(b.id, b.prog)
			for u in g.agents.folk:
				if u.work == b and u.state == "work" and not u.walking and u.beat != null and u.why == "":
					(t["anims"] as Dictionary)[u.beat.anim] = true
					if u.beat.at != "":
						t["with" if u.beat.at == step else "off"] = float(t["with" if u.beat.at == step else "off"]) + dt
		var house: Game.Bld = bs["tenun"]
		var f: Dictionary = out["fetch"]
		var pel := g.find("pelabuhan")
		var now := ""
		for u in g.agents.folk:
			if u.work == house and u.state.begins_with("thread"):
				now = u.state
				(f["states"] as Dictionary)[u.state] = true
				if pel != null:
					f["quay"] = minf(float(f["quay"]), u.pos.distance_to(g.agents._world(pel, ClothScene.QUAY.x, ClothScene.QUAY.y)))
				if u.state == "thread_home" and u.pack != "" and u.pack.begins_with("hanks/"):
					f["pack"] = true
		if g.ship.get("docked", false) and not (f["ships"] as Array).any(func(o: Dictionary) -> bool: return is_same(o, g.ship)):
			(f["ships"] as Array).append(g.ship)
		if now != "" and f["was"] == "":
			f["trips"] = int(f["trips"]) + 1
		f["was"] = now
		f["most"] = maxi(int(f["most"]), ClothScene.hanks_of(g, house))
	await ReviewWood._run(m, secs, each)
	for id: String in bs:
		var r: String = (D.B[id]["out"] as Dictionary).keys()[0]
		out[bs[id]]["made"] = float(g.piles.made.get(r, 0.0)) - float(made0.get(r, 0.0))
	return out

## The plan's rate, `each` a batch, and every beat of the workshop played at the step of the batch it belongs to.
static func _rates(g: Game, b: Game.Bld, t: Dictionary, each: float, secs: float) -> void:
	var cyc := float(D.B[b.id]["cycle"])
	var plan := secs / cyc
	var n := int(t["wraps"])
	print("  %s: %d batches in %.0f s (the plan at full work %.1f, by the hands that were there %.1f), %.1f made" % [b.id, n, secs, plan, float(t["work"]) / cyc, float(t["made"])])
	_ok(absf(n - float(t["work"]) / cyc) <= 1.01 and n >= plan * 0.6 and n <= plan * 1.3 * g.work_mult(), "%s: a batch every %.0f s of work, at the plan's rate (within its tolerance)" % [b.id, cyc])
	_ok(float(t["made"]) >= n * each - 0.01 and float(t["made"]) <= n * float(t["per"]) + 0.01 and is_equal_approx(g.batch(b), each * g.bonus(b)), "%s: %.0f a batch, times what stands near it (x%.2f here)" % [b.id, each, g.bonus(b)])
	var seen: Array = (MOTIONS[b.id] as Array).filter(func(x: String) -> bool: return (t["anims"] as Dictionary).has(x))
	_ok(seen.size() == 3, "%s: every beat was played: %s" % [b.id, str((t["anims"] as Dictionary).keys())])
	_ok(float(t["with"]) > 15.0 and float(t["off"]) < 0.05 * float(t["with"]), "%s: what they do is the step the batch is at (%.0f s with it, %.1f s not)" % [b.id, float(t["with"]), float(t["off"])])
