class_name ReviewWood
extends RefCounted
## Review and check of the wood chain: hewn timber and charcoal, the Carpenters' Shed and the Charcoal Mound.
##   --wood=<step>[,<pieces>]   for a picture: both staffed in full and kept at that step of a batch (split dress, stack tend
##                              draw; "run": left to work), with that many pieces lying on their piles
##   --check=wood               the rules (what is paid, what is offered, what is known), the two workshops at work, what
##                              lies and moves there, an old save, and a Cabaran run in which none of it exists

static var _bad := 0
static var _held := {}      # building -> [from, to]: the part of a batch it is kept in (pose)
static var _piles := {}   # building -> the units that lie on its pile in a posed picture

static func _ok(good: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if good else "FAIL", what])
	if not good:
		_bad += 1

## The part of a batch a step takes: [from, to].
static func span(id: String, step: String) -> Array:
	var from := 0.0
	for s: Array in Life.STAGES.get(id, []):
		if s[1] == step:
			return [from, float(s[0])]
		from = float(s[0])
	return []

## All its places filled, with hands taken from elsewhere if nobody is free; its own stock full of what it works with.
static func staff(g: Game, b: Game.Bld) -> void:
	while b.workers < b.slots:
		if g.free_pop <= 0:
			var from: Game.Bld = null
			for o in g.blds:
				if o != b and o.workers > 0 and D.B[o.id].get("chain", "") != "wood" and (from == null or o.workers > from.workers):
					from = o
			if from == null:
				break
			g.assign(from, -1)
		if g.assign(b, 1) != "":
			break
	for r: String in g.wants(b):
		b.stock[r] = g.stock_cap(b, r)

## One of them, standing at once (no building site), at that level.
static func built(g: Game, id: String, at: Vector2i, lvl := 1) -> Game.Bld:
	var b := g.place(id, at.x, at.y, true)
	if b != null and g.works.is_site(b):
		g.works._drop(g.works.job_of(b))
		g._stand(b, false)
	for k in lvl - 1:
		g._raise(b)
	return b

static func pose(m: Node, how: String) -> void:
	var g: Game = m.game
	var step := how.get_slice(",", 0)
	g.sky.raining = false
	g.sky.next_rain = 99999.0
	if step == "card":   # --wood=card,<building>,<beams in the stores>: its build card as it reads with beams at hand
		g.res["tarah"] = float(how.get_slice(",", 2))
		g.res["kayu"] = maxf(float(g.res["kayu"]), 300.0)
		g.changed.emit()
		if how.get_slice(",", 3) == "menu":   # (the build menu, where every card shows its price)
			m.ui.build_cat = str(D.B[how.get_slice(",", 1)]["cat"])
			m.ui.open_build()
		else:
			m.ui.about.open(how.get_slice(",", 1))
		return
	var levels := {"bangsal": 1, "busut": 1}
	for id: String in ["bangsal", "busut"]:   # the one that was not placed stands beside the one that was, at the same level
		var b := g.find(id)
		if b != null:
			levels["bangsal"] = b.lvl
			levels["busut"] = b.lvl
	for id: String in ["bangsal", "busut"]:
		var b := g.find(id)
		if b == null:
			var o := g.find("bangsal" if id == "busut" else "busut")
			for at: Vector2i in ([Vector2i(o.i + 3, o.j), Vector2i(o.i - 3, o.j), Vector2i(o.i, o.j + 3), Vector2i(o.i, o.j - 3)] if o != null else []):
				if g.can_place(id, at.x, at.y) == "":
					b = built(g, id, at, levels[id])
					break
		if b == null:
			continue
		staff(g, b)
		if how.contains(",") and step != "info":
			_piles[b] = g.piles.unit(b) * int(how.get_slice(",", 1))
			b.stock[g.piles.good(b)] = float(_piles[b])
			g.piles.show(b, true)
		var want := step
		if span(id, want).is_empty():   # (a step of the other building: this one at the step that goes with it)
			want = {"split": "tend", "dress": "tend", "stack": "split", "tend": "dress", "draw": "dress"}.get(step, "")
		if not span(id, want).is_empty():
			_held[b] = span(id, want)
			b.prog = float(_held[b][0]) + 0.02
	if step == "info":   # --wood=info,<building>[,starved]: its own panel with the chain line (and, starved, what it waits for)
		var b := g.find(how.get_slice(",", 1))
		if b != null and how.get_slice(",", 2) == "starved":
			m.get_tree().process_frame.connect(func() -> void: Chain.starve(g, b, ["kayu"]))
		if b != null:
			m.ui.open_info(b)
		return
	if not _held.is_empty():
		m.get_tree().process_frame.connect(func() -> void:
			for b: Game.Bld in _held:
				var s: Array = _held[b]
				b.stock["kayu"] = g.stock_cap(b, "kayu")
				if _piles.has(b) and absf(g.stock_of(b) - float(_piles[b])) > 0.01:   # (the pile stays as asked, whatever is made and fetched)
					b.stock[g.piles.good(b)] = float(_piles[b])
					g.piles.show(b, true)
				if b.prog >= float(s[1]) - 0.012 or b.prog < float(s[0]) + 0.012:
					b.prog = float(s[0]) + 0.015)

## The kampung runs for `secs` of its own time (fast), `each` called on every frame with the time that frame took.
static func _run(m: Node, secs: float, each := Callable(), pace := 6.0) -> void:
	var t := 0.0
	Engine.time_scale = pace
	while t < secs:
		var dt: float = await Review._frame(m)
		t += dt
		if each.is_valid():
			each.call(dt)
	Engine.time_scale = 1.0

static func _same(a: Dictionary, b: Dictionary) -> bool:
	if a.size() != b.size():
		return false
	for k: String in a:
		if not b.has(k) or absf(float(a[k]) - float(b[k])) > 0.001:
			return false
	return true

## What a routine's beat of that animation says: [x, z, facing in degrees]; empty if there is none.
static func _beat(id: String, slot: int, anim: String) -> Array:
	Life.raw = true
	var l := Life.work(id, 1, slot)
	Life.raw = false
	for q: Life.Beat in l:
		if q.anim == anim:
			return [q.x, q.z, fposmod(rad_to_deg(q.face), 360.0)]
	return []

static func _at(beat: Array, x: float, z: float, face := -1.0) -> bool:
	return beat.size() == 3 and absf(float(beat[0]) - x) < 0.025 and absf(float(beat[1]) - z) < 0.025 and (face < 0.0 or absf(angle_difference(deg_to_rad(float(beat[2])), deg_to_rad(face))) < 0.06)

static func check(m: Node) -> void:
	_bad = 0
	var g: Game = m.game
	var a := g.agents
	var was_lang := L.lang
	g.sky.raining = false
	g.sky.next_rain = 99999.0
	g.sky.t = 0.22
	g.sky.speed = 0.0
	# the big town has the two workshops: first a kampung without them, as every kampung was
	var had := 0
	for id: String in Demo.FIRST_WOOD + Demo.FIRST_CLOTH + Demo.FIRST_METAL + Demo.FIRST_ARMOUR:   # (the Smelting House too: it burns charcoal)
		while g.find(id) != null:
			had += 1
			g.demolish(g.find(id))
	for k in 2:
		for u in a.folk:
			if u.cargo in D.WORKSHOP_GOODS:
				u.loot = 0.0   # (a load on its way is not delivered)
		g.res["tarah"] = 0.0
		g.res["arang"] = 0.0
		await _run(m, 0.5, Callable(), 1.0)
	print("WOOD (the town's own %d workshops of the wood chain are taken down first)" % had)
	var res0: Dictionary = g.res.duplicate()

	print("WOOD 1. two goods, known only once they are real")
	_ok(D.WORKSHOP_GOODS.slice(0, 2) == (["tarah", "arang"] as Array[String]) and D.RES.slice(D.RES.size() - D.WORKSHOP_GOODS.size(), D.RES.size() - D.WORKSHOP_GOODS.size() + 2) == ["tarah", "arang"],
		"tarah and arang are the first of the workshop goods, which stand at the end of the goods")
	var named := true
	for r: String in D.WORKSHOP_GOODS:
		for lang in 3:
			L.lang = lang
			named = named and L.t(r) != r and L.t("tip_" + r) != "tip_" + r and L.t(r) != ""
	L.lang = 1
	_ok(named and L.t("tarah") == "Beams", "named and explained in three languages (Beams, beside Timber)")
	L.lang = was_lang
	_ok(is_equal_approx(float(D.PRICE["tarah"]), 1.0) and is_equal_approx(float(D.PRICE["arang"]), 1.2) and Thumbs.ICONS.has("tarah") and Thumbs.ICONS.has("arang"), "priced 1.0 and 1.2, each with its icon")
	_ok(g.find("bangsal") == null and g.find("busut") == null and float(g.res["tarah"]) == 0.0 and float(g.res["arang"]) == 0.0, "this town has neither workshop and none of their goods")
	_ok(not g.good_known("tarah") and not g.good_known("arang") and g.good_known("kayu"), "so neither good is known yet")
	var offered := 0
	if g.find("pelabuhan") != null:
		for k in 30:
			for kind: String in ["junk", "dhow"]:
				for d: Dictionary in g.make_deals(kind):
					for r: String in D.WORKSHOP_GOODS:
						if (d["give"] as Dictionary).has(r) or (d["get"] as Dictionary).has(r):
							offered += 1
	_ok(offered == 0, "60 ships' bargains: none names an unknown good")
	var asks := true
	for q: Array in D.ORDERS:
		if D.WORKSHOP_GOODS.has(q[1]):
			asks = asks and (D.B[q[3]]["out"] as Dictionary).has(q[1])   # (Orders.ask: only while that building stands)
	var chetti := D.B["chetti"]["sell"] as Dictionary
	_ok(asks and not chetti.has("tarah") and not chetti.has("arang"), "orders ask for them only where their workshop stands; the Chitty House does not deal in them")
	_ok(g.market_get("tarah", "padi", 10.0) == 0 and g.market_get("padi", "arang", 10.0) == 0 and _same(g.res, res0), "the barter market neither takes nor gives an unknown good")

	print("WOOD 2. an old save, and a batch under way")
	var n_blds := g.blds.size()
	var save_off := Game.SAVE_OFF
	var plain_save: Dictionary = JSON.parse_string(g.save_text())
	var begun: Game.Bld = g.find("tukang") if g.find("tukang") != null else g.find("lihing")
	if begun != null:
		var was := [begun.prog, begun.better]
		begun.prog = 0.3
		begun.better = true
		var with: Dictionary = JSON.parse_string(g.save_text())
		_ok(not plain_save.has("better") and with.get("better") == [[float(begun.i), float(begun.j)]], "a workshop in the middle of a batch begun the better way is named in the save, and nothing is added without one: %s" % str(with.get("better")))
		var at_mid := Vector2i(begun.i, begun.j)
		var kind := begun.id
		Game.SAVE_OFF = false
		var wrote_mid := SaveFile.write(JSON.stringify(with))
		g._unload()
		var loaded_mid := g.load_game()
		Game.SAVE_OFF = save_off
		begun = g.occ.get(at_mid)
		var others := 0
		for b in g.blds:
			others += 1 if b.better and b != begun else 0
		_ok(wrote_mid and loaded_mid and begun != null and begun.id == kind and begun.better and is_equal_approx(begun.prog, 0.3) and others == 0, "and after loading it goes on that way (%s at %.2f of its batch), no other does" % [kind, begun.prog if begun != null else -1.0])
		if begun != null:
			begun.prog = was[0]
			begun.better = was[1]
	var saved: Dictionary = JSON.parse_string(g.save_text())
	(saved["res"] as Dictionary).erase("tarah")
	(saved["res"] as Dictionary).erase("arang")
	saved.erase("firsts")
	saved.erase("better")
	(saved["stats"] as Dictionary).erase(Firsts.STAT)
	Game.SAVE_OFF = false
	var wrote := SaveFile.write(JSON.stringify(saved))
	g._unload()
	var loaded := g.load_game()
	Game.SAVE_OFF = save_off
	_ok(wrote and loaded and g.blds.size() == n_blds, "a save from before the wood chain loads: %d buildings" % g.blds.size())
	_ok(float(g.res.get("tarah", -1.0)) == 0.0 and float(g.res.get("arang", -1.0)) == 0.0 and not g.good_known("tarah") and g.firsts.seen.is_empty(), "with none of the new goods, nothing known, no first of its kind seen")
	_ok(is_same(g.bill({"kayu": 60}), g.bill({"kayu": 60})) or _same(g.bill({"kayu": 60}), {"kayu": 60}), "and pays what it always paid: 60 logs for 60 logs")
	g.sky.raining = false
	g.sky.next_rain = 99999.0
	g.sky.t = 0.22
	g.sky.speed = 0.0
	await _run(m, 2.0)
	a = g.agents

	print("WOOD 3. the builders: a beam pays for two logs, 20 beams are kept back")
	g.res["kayu"] = 500.0
	var cost := {"kayu": 60}
	_ok(is_same(g.bill(cost), cost), "no beams: the cost itself")
	_ok(Chain.plain(g, cost).is_empty(), "and nothing is said of beams in a kampung that never met one")
	g.res["tarah"] = 20.0
	_ok(is_same(g.bill(cost), cost), "20 beams: all kept back, the cost itself")
	var calm: PackedStringArray = []
	for lang in 3:
		L.lang = lang
		calm.append(Chain.plain(g, cost).get("say", ""))
	L.lang = 1
	_ok(Chain.plain(g, cost).get("marks") == ["tarah"] and calm[1] == "No beams to spare: paid in timber alone" and not calm.has("") and Chain.plain(g, {"padi": 30}).is_empty(),
		"beams are known and none can be spared: a price that asks timber says so calmly (%s)" % " | ".join(calm))
	L.lang = was_lang
	g.res["tarah"] = 25.0
	_ok(_same(g.bill(cost), {"tarah": 5, "kayu": 50}), "25 beams: 5 beams and 50 logs for 60 logs  %s" % str(g.bill(cost)))
	_ok(Chain.plain(g, cost).is_empty(), "some beams go into it: the price says it all, no word is added")
	g.res["tarah"] = 50.0
	_ok(_same(g.bill(cost), {"tarah": 30}), "50 beams: 30 beams and no log  %s" % str(g.bill(cost)))
	g.res["tarah"] = 100.0
	_ok(_same(g.bill({"kayu": 15}), {"tarah": 7, "kayu": 1}) and _same(g.bill({"kayu": 2}), {"tarah": 1}) and _same(g.bill({"kayu": 1}), {"kayu": 1}),
		"never rounded against the player: 15 logs = 7 beams + 1 log, a road's 2 logs = 1 beam, 1 log = 1 log")
	_ok(_same(g.bill({"kayu": 40, "padi": 10, "emas": 5}), {"tarah": 20, "padi": 10, "emas": 5}), "the other goods of a cost are left as they are")
	var fair := true
	for k in 400:
		var c := 1 + (k * 37) % 190
		g.res["tarah"] = float((k * 53) % 140)
		var bl := g.bill({"kayu": c})
		var beams := int(bl.get("tarah", 0))
		fair = fair and beams * 2 + int(bl.get("kayu", 0)) == c and beams <= maxi(0, int(g.res["tarah"]) - 20)
	_ok(fair, "400 costs and stocks: beams x 2 + logs is exactly the cost, and never a beam of the 20")
	# paying for real: a new building, an upgrade
	g.res["tarah"] = 50.0
	g.res["kayu"] = 500.0
	for r: String in g.res:
		if r != "emas" and not D.WORKSHOP_GOODS.has(r):
			g.res[r] = maxf(float(g.res[r]), 400.0)
	var at := Demo.spot(g, "bangsal")
	_ok(g.can_build("bangsal") == "" and g.can_place("bangsal", at.x, at.y) == "", "the Carpenters' Shed can be built here (Palace %d)" % g.istana_lvl())
	var shown := g.bill(D.cost("bangsal", 0))
	var shed := g.place("bangsal", at.x, at.y)
	_ok(_same(shown, {"tarah": 30}) and float(g.res["tarah"]) == 20.0 and float(g.res["kayu"]) == 500.0, "its 60 logs were shown as 30 beams, and 30 beams were taken (beams left %d, logs %d)" % [int(g.res["tarah"]), int(g.res["kayu"])])
	if g.works.is_site(shed):
		g.works._drop(g.works.job_of(shed))
		g._stand(shed, false)
	at = Demo.spot(g, "busut")
	shown = g.bill(D.cost("busut", 0))
	var mound := g.place("busut", at.x, at.y)
	_ok(is_same(shown, D.cost("busut", 0)) and float(g.res["tarah"]) == 20.0 and float(g.res["kayu"]) == 460.0, "the Charcoal Mound: only the 20 kept beams are left, so 40 logs were shown and taken")
	if g.works.is_site(mound):
		g.works._drop(g.works.job_of(mound))
		g._stand(mound, false)
	_ok(g.good_known("tarah") and g.good_known("arang"), "with the workshops standing both goods are known")
	g.res["tarah"] = 26.0
	var up := D.cost("bangsal", 1)
	shown = g.bill(up)
	var k0 := float(g.res["kayu"])
	var raised := g.upgrade(shed)
	if g.works.job_of(shed) != null:   # (the builders are on their way: done at once)
		g.works._drop(g.works.job_of(shed))
		g._raise(shed)
	_ok(raised and int(shown.get("tarah", 0)) == 6 and float(g.res["tarah"]) == 20.0 and is_equal_approx(k0 - float(g.res["kayu"]), float(up["kayu"]) - 12.0), "an upgrade asking %d logs took 6 beams and %d logs, as shown" % [int(up["kayu"]), int(k0 - float(g.res["kayu"]))])

	print("WOOD 4. the better ways of later workshops (tried here with stand-ins)")
	var smith := g.find("tukang")
	if smith != null and (D.B["tukang"]["in"] as Dictionary).has("kayu"):
		var plain: Dictionary = D.B["tukang"]
		g.ways.table = {"tukang": {"swap": {"kayu": ["arang", 2.0 / 3.0]}, "cycle": float(plain["cycle"]) * 0.75}, "lombong": {"needs": "relau_stand_in", "out": {"timah": 11}}}
		smith.prog = 0.0
		smith.stock.erase("arang")
		_ok(is_same(g.recipe(smith), plain) and not g.ways.better(smith) and g.ways.lacking(smith) == (["arang"] as Array[String]), "a smithy without charcoal works as it always did, and says charcoal is what the better way lacks")
		_ok(g.wants(smith).has("arang") and g.wants(smith).has("kayu"), "the carriers are asked for charcoal as well as for logs")
		# its card (Chain): charcoal may stand in for the timber, and a calm word while there is none
		for r: String in plain["in"]:
			g.stock_put(smith, r, 99.0)
		smith.workers = maxi(smith.workers, 1)
		smith.idle_reason = g.idle_reason(smith)
		var needs: Array = Chain.steps("tukang", g)[0]
		L.lang = 1
		var slow := Chain.lack(g, smith)
		_ok(needs.find("/arang") == needs.find("kayu") + 1 and slow.get("marks") == ["arang"] and slow.get("say") == "No charcoal: working with timber, slower",
			"its card shows charcoal beside the timber it may stand in for, and says: '%s'" % slow.get("say", ""))
		L.lang = was_lang
		smith.stock["arang"] = 10.0
		var way := g.recipe(smith)
		_ok(g.ways.better(smith) and (way["in"] as Dictionary).has("arang") and not (way["in"] as Dictionary).has("kayu") and is_equal_approx(float(way["in"]["arang"]), float(plain["in"]["kayu"]) * 2.0 / 3.0)
			and float(way["cycle"]) < float(plain["cycle"]) and g.ways.lacking(smith).is_empty() and Chain.lack(g, smith).is_empty(), "with charcoal at hand (the card says nothing more): %s charcoal in place of %s logs, a batch in %.1f s for %.1f s" % [str(way["in"]["arang"]), str(plain["in"]["kayu"]), float(way["cycle"]), float(plain["cycle"])])
		smith.prog = 0.3
		smith.better = false
		_ok(is_same(g.recipe(smith), plain), "a batch begun the usual way is finished the usual way")
		smith.prog = 0.0
		var mine := g.find("lombong")
		if mine != null:
			_ok(is_same(g.recipe(mine), D.B["lombong"]) and g.ways.lacking(mine) == (["relau_stand_in"] as Array[String]), "a mine works as it always did while the building its better way needs does not stand")
		smith.stock.erase("arang")
		g.ways.table = D.BETTER
		var now: Array = Chain.steps("tukang", g)[0]
		_ok(now.find("/arang") == now.find("kayu") + 1 and Chain.lack(g, smith).get("marks") == ["arang"] and float(g.recipe(smith)["cycle"]) == float(plain["cycle"]) and float(D.BETTER["tukang"]["cycle"]) * 1.5 == float(plain["cycle"]),
			"as the game is now (the metal chain) that is the smithy's own way: charcoal beside the timber on its card, a third faster with it, as ever without")
	else:
		print("  (no smithy in this town)")

	print("WOOD 5. the two workshops at work")
	shed = g.find("bangsal")
	mound = g.find("busut")
	while shed.lvl > 1:   # (the upgrade above: back to a first shed, so that the rates are the plan's)
		shed.lvl -= 1
		g.recompute(false)
	shed.slots = D.slots("bangsal", shed.lvl)
	shed.workers = mini(shed.workers, shed.slots)
	g.res["tarah"] = 0.0
	g.res["arang"] = 0.0
	staff(g, shed)
	staff(g, mound)
	_ok(shed.workers == 2 and mound.workers == 2 and shed.slots == 2 and mound.slots == 2, "two hands each")
	await _run(m, 1.0)
	for u in a.folk:   # (at their door at once: the town is large)
		if u.work == shed or u.work == mound:
			u.pos = g.door(u.work)
	var heard := {}
	var on_sound := func(name: String, _p: Vector3) -> void: heard[name] = int(heard.get(name, 0)) + 1
	g.sound.connect(on_sound)
	var notes: Array = []
	var on_spot := func(text: String, _k: int, _w: Callable) -> void: notes.append(text)
	g.spot.connect(on_spot)
	g.firsts.clear()
	var tally := {shed: {"wraps": 0, "work": 0.0, "last": shed.prog, "anims": {}, "with": 0.0, "off": 0.0, "made": 0.0 },
		mound: {"wraps": 0, "work": 0.0, "last": mound.prog, "anims": {}, "with": 0.0, "off": 0.0, "made": 0.0 }}
	var logs0 := float(g.res["kayu"]) + g.stock_of(shed, "kayu") + g.stock_of(mound, "kayu")
	var smoke_ok := [0, 0]
	var each := func(dt: float) -> void:
		for b: Game.Bld in tally:
			var t: Dictionary = tally[b]
			if b.prog < float(t["last"]) - 0.5:
				t["wraps"] = int(t["wraps"]) + 1
			t["last"] = b.prog
			t["per"] = maxf(float(t.get("per", 0.0)), g.batch(b))
			if b.prog > 0.0 and b.eff > 0.0:
				t["work"] = float(t["work"]) + dt * b.eff / b.slots * g.work_mult()
			var step := Life.stage(b.id, b.prog)
			for u in a.folk:
				if u.work == b and u.state == "work" and not u.walking and u.beat != null and u.why == "":
					(t["anims"] as Dictionary)[u.beat.anim] = true
					if u.beat.at != "":
						t["with" if u.beat.at == step else "off"] = float(t["with" if u.beat.at == step else "off"]) + dt
			g.stock_put(b, "kayu", 99.0)   # (never short of logs, whatever the carriers are doing)
		var d := WoodScene.parts(mound)
		if d.has("smoke_mat") and mound.eff > 0.0:
			smoke_ok[0 if WoodScene.burning(mound.prog) else 1] += 1 if (WoodScene.smoke_of(g, mound) > 0.6) == WoodScene.burning(mound.prog) else 0
	var made0: Dictionary = g.piles.made.duplicate()
	var secs := 150.0
	await _run(m, secs, each)
	tally[shed]["made"] = float(g.piles.made.get("tarah", 0.0)) - float(made0.get("tarah", 0.0))
	tally[mound]["made"] = float(g.piles.made.get("arang", 0.0)) - float(made0.get("arang", 0.0))
	g.sound.disconnect(on_sound)
	g.spot.disconnect(on_spot)
	for b: Game.Bld in [shed, mound]:
		var t: Dictionary = tally[b]
		var def: Dictionary = D.B[b.id]
		var out: String = (def["out"] as Dictionary).keys()[0]
		var plan := secs / float(def["cycle"])
		var per := g.batch(b)
		print("  %s: %d batches in %.0f s (the plan at full work: %.1f; by the hands that were there: %.1f); %.0f %s made, %.1f a batch" % [b.id, int(t["wraps"]), secs, plan, float(t["work"]) / float(def["cycle"]), float(t["made"]), out, per])
		_ok(absf(float(t["wraps"]) - float(t["work"]) / float(def["cycle"])) <= 1.01, "%s: a batch every %.0f s of work" % [b.id, float(def["cycle"])])
		_ok(float(t["wraps"]) >= plan * 0.6 and float(t["wraps"]) <= plan * 1.3 * g.work_mult(), "%s: at the plan's rate (within its tolerance)" % b.id)
		var least := int(t["wraps"]) * float(def["out"][out])   # (what stands near a workshop makes its batches bigger: Bld.boost)
		_ok(float(t["made"]) >= least - 0.01 and float(t["made"]) <= int(t["wraps"]) * float(t["per"]) + 0.01 and absf(per - float(def["out"][out]) * g.bonus(b)) < 0.01,
			"%s: %s %s a batch, times what its neighbours add (x%.1f here)" % [b.id, str(def["out"][out]), out, g.bonus(b)])
		var want: Array = ["split_log", "adze_dress", "peg_joint"] if b.id == "bangsal" else ["stack_billets", "tend_mound", "draw_charcoal"]
		var seen := 0
		for an: String in want:
			seen += 1 if (t["anims"] as Dictionary).has(an) else 0
		_ok(seen == 3, "%s: the workers went through %s  (seen: %s)" % [b.id, str(want), str((t["anims"] as Dictionary).keys())])
		_ok(float(t["with"]) > 20.0 and float(t["off"]) < 0.05 * float(t["with"]), "%s: what they do is the step the batch is at (%.0f s with it, %.1f s not)" % [b.id, float(t["with"]), float(t["off"])])
	_ok(float(g.res["tarah"]) + g.stock_of(shed) > 0.0 and float(g.res["arang"]) + g.stock_of(mound) > 0.0, "beams and charcoal lie at the workshops or in the stores (%d + %d, %d + %d)" % [int(g.stock_of(shed)), int(g.res["tarah"]), int(g.stock_of(mound)), int(g.res["arang"])])
	_ok(int(heard.get("wood_crack", 0)) >= int(tally[shed]["wraps"]) - 1 and int(heard.get("wood_crack", 0)) > 0 and int(heard.get("quench", 0)) > 0, "the log's crack was heard %d times, the hiss of the quenching %d times" % [int(heard.get("wood_crack", 0)), int(heard.get("quench", 0))])
	if not Prefs.low:
		_ok(smoke_ok[0] > 100 and smoke_ok[1] > 100, "the mound smokes thick while a batch burns and is tended, thin otherwise")

	print("WOOD 6. what lies there follows the batch")
	var d := WoodScene.parts(shed)
	var gaps: Array = []
	for p: float in [0.0, 0.08, 0.2, 0.33, 0.47]:
		gaps.append(WoodScene.gap_at(p))
	_ok(gaps[0] == 0.0 and gaps[1] > 0.0 and gaps[2] > gaps[1] and gaps[3] > gaps[2] and gaps[4] > gaps[3] and gaps[4] <= WoodScene.GAP, "the log opens a little more with every round: %s" % str(gaps))
	shed.prog = 0.3
	WoodScene.update(g, shed, 0.0)
	var h0: MeshInstance3D = d["half0"]
	var h1: MeshInstance3D = d["half1"]
	var w0: MeshInstance3D = d["wedge0"]
	var up_in := absf(h0.transform.basis.y.y) < 0.4 and h0.position.distance_to(h1.position) < 0.1 and w0.position.y > 0.05
	var wy := w0.position.y
	shed.prog = 0.45
	WoodScene.update(g, shed, 0.0)
	_ok(up_in and w0.position.y < wy, "while it is split the halves stand together and the wedges sink")
	shed.prog = 0.7
	WoodScene.update(g, shed, 0.0)
	_ok(h0.transform.basis.y.y > 0.99 and h1.transform.basis.y.y > 0.99 and absf(absf(h0.position.z - h1.position.z) - 2.0 * ModelsWood.LOG_APART) < 0.01 and w0.position.y < 0.04, "then they lie apart, split faces up, the wedges on the ground")
	shed.prog = 0.9
	WoodScene.update(g, shed, 0.0)
	_ok(h1.mesh == Models.mesh("wood_beam") and h0.mesh == Models.mesh("wood_half"), "and the near half is a squared timber before the batch ends")
	shed.prog = 0.0
	WoodScene.update(g, shed, 0.0)
	_ok(h1.mesh == Models.mesh("wood_half") and absf(h0.transform.basis.y.y) < 0.01, "a new log lies there for the next batch")
	d = WoodScene.parts(mound)
	var ring: MultiMeshInstance3D = d["ring"]
	var counts: Array = []
	for p: float in [0.0, 0.05, 0.12, 0.24, 0.5, 0.9]:
		mound.prog = p
		WoodScene.update(g, mound, 0.0)
		counts.append(ring.multimesh.visible_instance_count)
	_ok(counts[0] == 0 and counts[1] > 0 and counts[2] > counts[1] and counts[3] == ModelsWood.BILLETS and counts[4] == 0 and counts[5] == 0, "billets are stood round the mound one after another, then covered: %s" % str(counts))
	mound.prog = 0.5
	WoodScene.update(g, mound, 0.0)
	var mid := (d["skirt"] as MeshInstance3D).visible and not (d["coal"] as MeshInstance3D).visible and WoodScene.burning(0.5)
	mound.prog = 0.85
	WoodScene.update(g, mound, 0.0)
	_ok(mid and (d["coal"] as MeshInstance3D).visible and not WoodScene.burning(0.85), "fresh earth over them while it burns; charcoal before the mouth when it is drawn")
	mound.prog = 0.0
	WoodScene.update(g, mound, 0.0)
	var fits := Life.STAGES["bangsal"][0][0] == WoodScene.CRACK and Life.STAGES["busut"][0][0] == WoodScene.S_STACK and Life.STAGES["busut"][1][0] == WoodScene.S_TEND
	_ok(fits, "the routines change step where the scene does")
	# the tool meets the work: the places of the routines are the places of the models
	var lg := ModelsWood.LOG
	_ok(_at(_beat("bangsal", 0, "split_log"), lg.x, lg.z - AnimsWood.LOG_Z, 0.0), "the splitter stands behind the log, the maul's reach from the wedges")
	_ok(_at(_beat("bangsal", 0, "adze_dress"), lg.x - ModelsWood.LOG_LEN * 0.5 - 0.07, lg.z - ModelsWood.LOG_APART, 90.0), "the adze comes down on the near half, along it")
	_ok(_at(_beat("bangsal", 1, "adze_dress"), ModelsWood.BEAM2.x - 0.31 - 0.07, ModelsWood.BEAM2.z, 90.0) and _at(_beat("bangsal", 1, "peg_joint"), ModelsWood.FRAME.x, ModelsWood.FRAME.z - 0.2, 0.0), "the workmate at the second timber, and behind the frame's joint")
	var sa := ModelsWood.beside(ModelsWood.STACK_A, 0.32)
	var sb := ModelsWood.beside(ModelsWood.STACK_B, 0.32)
	_ok(_at(_beat("busut", 0, "stack_billets"), sa.x, sa.z, sa.y) and _at(_beat("busut", 1, "stack_billets"), sb.x, sb.z, sb.y), "the stackers face the mound on either side of its mouth, an arm's length from the ring of billets")
	var ta := ModelsWood.beside(ModelsWood.HOLE_A, 0.27)
	var tb := ModelsWood.beside(ModelsWood.HOLE_B, 0.27)
	_ok(_at(_beat("busut", 0, "tend_mound"), ta.x, ta.z, ta.y) and _at(_beat("busut", 1, "tend_mound"), tb.x, tb.z, tb.y), "the tenders stand before the two air holes that the pole opens, apart from each other")
	var tc := ModelsWood.beside(ModelsWood.HOLE_C, 0.27)
	_ok(_at(_beat("busut", 2, "tend_mound"), tc.x, tc.z, tc.y), "a third pair of hands has a hole of its own")
	var apart := true   # on the screen (the camera looks along x + z): no two of a step's workers behind one another
	for pair: Array in [[sa, sb], [ta, tb], [ta, tc], [tb, tc]]:
		apart = apart and absf(((pair[0] as Vector3).x - (pair[0] as Vector3).z) - ((pair[1] as Vector3).x - (pair[1] as Vector3).z)) > 0.4
	_ok(apart, "and nobody stands in front of a workmate as the camera sees them")
	var ap := WoodScene.apron()
	_ok(_at(_beat("busut", 0, "draw_charcoal"), ap.x - AnimsWood.HEAP_Z, ap.z, 90.0), "the raker stands the rake's reach from the charcoal before the mouth")
	# Saver: no smoke of its own
	var low := Prefs.low
	Prefs.low = true
	mound.node.get_meta(WoodScene.NAME)["root"].free()
	mound.node.remove_meta(WoodScene.NAME)
	_ok(not WoodScene.parts(mound).has("smoke"), "on Saver the mound has no smoke")
	Prefs.low = low
	mound.node.get_meta(WoodScene.NAME)["root"].free()
	mound.node.remove_meta(WoodScene.NAME)

	print("WOOD 7. piles and loads")
	var beams6 := SiteStock.mesh("bangsal", "tarah", 6).get_aabb()
	var beams2 := SiteStock.mesh("bangsal", "tarah", 2).get_aabb()
	_ok(SiteStock.style("bangsal") == "beams" and beams6.size.y > beams2.size.y * 2.5 and beams6.size.x > 0.45 and beams6.size.z > 0.45 and beams6.size.x < 0.75, "beams are stacked crosswise, two to a layer (six: %.2f x %.2f, %.2f high)" % [beams6.size.x, beams6.size.z, beams6.size.y])
	var coal6 := SiteStock.mesh("busut", "arang", 6).get_aabb()
	_ok(SiteStock.row("busut") == 1 and coal6.size.x < 0.5 and coal6.size.z > 1.4 and coal6.size.y < 0.45, "charcoal stands in baskets, in a row (six: %.2f wide, %.2f long)" % [coal6.size.x, coal6.size.z])
	for b: Game.Bld in [shed, mound]:
		b.stock[g.piles.good(b)] = g.piles.unit(b) * 3.0
		g.piles.show(b, true)
		var pile := SiteStock.of(b)
		_ok(pile != null and pile.mesh != null and int(pile.get_meta("n")) == 3 and str(pile.get_meta("lk")) == g.piles.good(b), "%s: three batches lie on its pile as three pieces of %s" % [b.id, g.piles.good(b)])
	var beam := Cargo.pack("tarah", Cargo.way("tarah", false, 0), 1)
	var coal := Cargo.pack("arang", Cargo.way("arang", false, 0), 1)
	var bm: ArrayMesh = Anim.item(Cargo.item(beam))
	var cm: ArrayMesh = Anim.item(Cargo.item(coal))
	_ok(Cargo.WAYS[Cargo.way_of(beam)] == "shoulder" and bm != null and bm.get_aabb().size.z > 0.3 and bm.get_aabb().size.z <= 0.62 and bm.get_aabb().size.x < 0.2,
		"a beam is carried on the shoulder, fore and aft: %.2f long, so it stays within the carrier's own length of path" % bm.get_aabb().size.z)
	_ok(Cargo.WAYS[Cargo.way_of(coal)] != "shoulder" and cm != null and cm.get_aabb().size.length() > 0.1, "charcoal is carried in a basket (%s)" % Cargo.WAYS[Cargo.way_of(coal)])
	_ok(not g.haz.can_burn(mound) and Hazard.NO_FIRE.has("busut") and not Hazard.NO_FIRE.has("bangsal"), "a mound is a fire that is watched: it cannot catch fire (the shed can)")

	print("WOOD 8. lending a hand")
	var w: Walk = m.walk
	for b: Game.Bld in [shed, mound]:
		var u: Agents.Unit = null
		for c in a.folk:
			if c.work != b and c.work != null and c.node.visible and w.can_walk(c) and c.age == 1 and c.state == "work" and D.B[c.work.id].get("chain", "") != "wood":
				u = c
				break
		if u == null:
			_ok(false, "somebody to take in hand")
			break
		w.open(u)
		w.walk()
		u.pos = g.door(b)
		u.lift = 0.0
		await Review._frame(m)
		var near := w._near_work()
		w._do("work")
		var did := {}
		var t := 0.0
		while t < 30.0:
			t += await Review._frame(m)
			if not u.walking and u.beat != null:
				did[u.anim] = true
		var ours := 0
		for an: String in did:
			ours += 1 if AnimsWood.ITEMS.size() > 0 and an in ["split_log", "adze_dress", "peg_joint", "stack_billets", "tend_mound", "draw_charcoal", "sweep", "water_plants"] else 0
		_ok(near == b and w.act == "work" and ours > 0, "%s: a villager in hand joins the work (%s)" % [b.id, str(did.keys())])
		w.auto = Vector2(0.0, 1.0)
		t = 0.0
		while t < 1.5:
			t += await Review._frame(m)
		w.auto = Vector2.INF
		w.close()

	print("WOOD 9. first of its kind, and the quest")
	await _firsts(m, shed, mound, notes)

	print("WOOD 10. on the cards and in the stores (Chain)")
	await _cards(m, shed, mound)

	print("WOOD 11. in a short run none of it exists")
	g.res["kayu"] = 500.0
	g.res["tarah"] = 80.0
	var was_run := g.run
	g.run = Cabaran.new()
	_ok(not g.offered("bangsal") and not g.offered("busut") and g.offered("rumah") and g.can_build("bangsal") != "" and g.can_build("busut") != "", "neither workshop is offered or can be built")
	_ok(not g.ways.on() and is_same(g.bill(cost), cost) and g.ways.of("build").is_empty(), "a cost is paid in logs whatever lies in the stores")
	var in_run := true
	for id: String in D.B:
		if D.B[id].has("chain"):
			in_run = in_run and not g.offered(id)
	for id: String in Demo.FIRST_WOOD:
		in_run = in_run and D.B[id].has("chain")
	_ok(in_run, "every workshop of a product chain is left out, and the auto-player's list holds nothing else")
	g.run = was_run
	_ok(g.offered("bangsal") and _same(g.bill(cost), {"tarah": 30}), "back in one's own kampung it is all there again")

	L.lang = was_lang
	g.sky.speed = 1.0
	print("WOOD all well" if _bad == 0 else "WOOD failed: %d" % _bad)

static func _card_note(ui: UI) -> String:   # the calm word under the price on the card that is open ("" if none is shown)
	for c: Node in ui._card_box.find_children("*", "HBoxContainer", true, false):
		if c.has_meta("plain") and (c as Control).visible:
			return (c.get_child(1) as Label).text
	return ""

## The chain line of the two workshops, what a starved one says, the two goods in the stores and on their own tips,
## and the calm word under a price.
static func _cards(m: Node, shed: Game.Bld, mound: Game.Bld) -> void:
	var g: Game = m.game
	var ui: UI = m.ui
	var was_lang := L.lang
	for b: Game.Bld in [shed, mound]:
		var out: String = (D.B[b.id]["out"] as Dictionary).keys()[0]
		var said: PackedStringArray = []
		for lang in 3:
			L.lang = lang
			said.append(Chain.text(b.id, g))
		L.lang = 1
		var st := Chain.steps(b.id, g)
		_ok(st.size() == 3 and st[0] == ["kayu"] and st[1] == [out] and not (st[2] as Array).is_empty() and not Chain.OWN.has(b.id), "%s, worked out from data.gd like every other:  %s" % [b.id, "  |  ".join(said)])
		var stock0: Dictionary = b.stock.duplicate()
		var prog0 := b.prog
		Chain.starve(g, b, ["kayu"])
		var no := Chain.lack(g, b)
		_ok(no.get("marks") == ["kayu"] and no.get("say") == Chain.t("wait", ["timber"]), "  with no timber anywhere its card marks the timber and says: '%s'" % no.get("say", ""))
		g.res["kayu"] = 500.0
		b.stock = stock0
		g.stock_put(b, "kayu", 99.0)
		b.prog = prog0
		b.idle_reason = g.idle_reason(b)
		_ok(Chain.lack(g, b).is_empty(), "  fed again, it says nothing")
	_ok((Chain.steps("bangsal", g)[2] as Array)[0] == "cheaper" and Chain.better(null, "build") == {"kayu": "tarah"} and Chain.users("tarah")[1] == ["zirah"] and Chain.users("arang")[1] == ["tukang", "relau"],
		"beams are for the builders (\"%s\") and of the workshops only the Armourer's Shed asks for them; charcoal is named for the smithy, whose better way burns it, and for the Smelting House" % Chain.word("cheaper"))
	# in the stores: the second part, and the tips
	g.res["tarah"] = 12.0
	g.res["arang"] = 8.0
	ui.shop_open = false
	if ui.pop_kind == "stores":
		ui.close_pop()
	ui.open_stores()
	for k in 3:
		await m.get_tree().process_frame
	var head := ReviewGoods._head(ui)
	_ok(head != null and ui.shop_known() == ["tarah", "arang"] and not ReviewGoods._lists(ui).has("tarah"), "the stores have their second part, folded: Workshop goods")
	if head != null:
		ui._press(head)
		for k in 3:
			await m.get_tree().process_frame
		_ok(ReviewGoods._lists(ui).has("tarah") and ReviewGoods._lists(ui).has("arang"), "a tap unfolds it: beams and charcoal, each with its cell")
	ui.close_pop()
	ui.shop_open = false
	var tips: PackedStringArray = []
	var told := true
	for r: String in ["tarah", "arang"]:
		for lang in 3:
			L.lang = lang
			var tip := Chain._tip(ui, r)
			told = told and tip.contains(L.t("b_" + D.makers(r)[0])) and tip.contains(Chain.word(Chain.uses(r)[0]))
			if lang == 1:
				tips.append(tip.replace("\n", " / "))
	L.lang = was_lang
	_ok(told, "a tap on either says who makes it and what it is used for, in three languages:  %s" % "  |  ".join(tips))
	# the card of a house: the calm word under its price
	L.lang = 1
	g.res["tarah"] = 12.0
	ui.about.open("rumah")
	for k in 3:
		await m.get_tree().process_frame
	var word := _card_note(ui)
	g.res["tarah"] = 60.0
	for k in 20:
		await m.get_tree().process_frame
	var gone := _card_note(ui)
	ui.close_card()
	_ok(word == "No beams to spare: paid in timber alone" and gone == "", "a house's card with 12 beams in the stores says '%s' under the price; with 60 it says nothing, the price shows the beams" % word)
	L.lang = was_lang

## The first beam and the first charcoal: one notice each and a glance of the camera, once for a kampung, kept in the save.
## `notes`: what was announced while the two workshops worked (many batches each).
static func _firsts(m: Node, shed: Game.Bld, mound: Game.Bld, notes: Array) -> void:
	var g: Game = m.game
	var mo: Moments = m.moments
	_ok(notes.count(L.t("first_tarah")) == 1 and notes.count(L.t("first_arang")) == 1, "after all those batches: one note of the first beam, one of the first charcoal")
	_ok(g.firsts.seen.has("tarah") and g.firsts.seen.has("arang") and float(g.stats.get(Firsts.STAT, 0)) >= 3.0, "both are remembered, and the beams hewn are counted (%d)" % int(g.stats.get(Firsts.STAT, 0)))
	var kept: Dictionary = JSON.parse_string(g.save_text())
	_ok(typeof(kept.get("firsts")) == TYPE_ARRAY and (kept["firsts"] as Array).has("tarah") and (kept["firsts"] as Array).has("arang"), "the save keeps them: %s" % str(kept.get("firsts")))
	g.firsts.load_from(["tarah", "no_such_good", 7])
	_ok(g.firsts.seen.size() == 1 and g.firsts.seen.has("tarah"), "and they are read back (whatever else stands there is left out)")
	# the camera: wanted once, and it goes when the player lets it and is not busy
	var was_on := mo.on
	var was_auto := Prefs.auto_cam
	mo.on = true
	Prefs.auto_cam = true
	mo.eye.let_go()
	mo._todo = []
	var looks: Array = []
	var on_glance := func(where: Callable) -> void: looks.append(where)
	g.firsts.glance.connect(on_glance)
	var heard: Array = []
	var on_spot := func(text: String, kind: int, _w: Callable) -> void: heard.append([text, kind])
	g.spot.connect(on_spot)
	g.firsts.made(shed, "tarah", 3.0)   # (known already)
	_ok(looks.is_empty() and heard.is_empty() and mo._todo.is_empty(), "another beam: no note, the camera stays")
	g.firsts.made(mound, "arang", 4.0)
	var to_mound: bool = looks.size() == 1 and ((looks[0] as Callable).call() as Vector3).distance_to(mound.center()) < 0.01
	_ok(to_mound and heard.size() == 1 and heard[0][0] == L.t("first_arang") and int(heard[0][1]) == 2 and mo._todo.size() == 3, "the first charcoal: one good-news note, and the camera is asked to the mound")
	var went := mo.went
	var t := 0.0
	while t < 8.0 and mo.went == went:
		mo._touch = 99.0
		t += await Review._frame(m)
	var there := mo.went == went + 1 and mo.eye.on
	t = 0.0
	while t < 1.5:
		t += await Review._frame(m)
	_ok(there and Vector2(mo.eye.centre.x, mo.eye.centre.z).distance_to(Vector2(mound.center().x, mound.center().z)) < 3.0, "it goes there in the close-up of an event (EventCam), %.1f tiles from the mound's middle" % Vector2(mo.eye.centre.x, mo.eye.centre.z).distance_to(Vector2(mound.center().x, mound.center().z)))
	mo.eye.let_go()
	Prefs.auto_cam = false
	g.firsts.clear()
	g.firsts.made(shed, "tarah", 3.0)
	_ok(heard.size() == 2 and mo._todo.is_empty(), "with the camera kept in one's own hands (settings) there is the note and nothing more")
	# never in a short run
	g.firsts.clear()
	var hewn := float(g.stats.get(Firsts.STAT, 0))
	var was_run := g.run
	g.run = Cabaran.new()
	g.firsts.made(shed, "tarah", 3.0)
	g.run = was_run
	_ok(heard.size() == 2 and g.firsts.seen.is_empty() and float(g.stats.get(Firsts.STAT, 0)) == hewn, "in a short run nothing of it")
	g.firsts.glance.disconnect(on_glance)
	g.spot.disconnect(on_spot)
	g.firsts.load_from(kept["firsts"])
	mo.on = was_on
	Prefs.auto_cam = was_auto
	# the task: last of all, so nothing waits for it
	var q: Array = D.QUESTS[D.QUESTS.size() - 4]   # (after it only the tasks of the metal chain, the armour and the cloth stall)
	var named := true
	var was_lang := L.lang
	for lang in 3:
		L.lang = lang
		named = named and L.t("q_tarah") != "q_tarah" and L.t("first_tarah") != "first_tarah" and L.t("first_arang") != "first_arang"
	L.lang = was_lang
	var at_q := g.quest
	g.quest = D.QUESTS.size() - 4
	var prog := g.quest_progress()
	g.quest = at_q
	_ok(q[0] == "q_tarah" and D.QUESTS[D.QUESTS.size() - 1][0] == "q_dress" and D.QUESTS[D.QUESTS.size() - 2][0] == "q_zirah" and D.QUESTS[D.QUESTS.size() - 3][0] == "q_timah" and D.QUESTS[D.QUESTS.size() - 5][0] == "q_fest30" and named and prog == [1, 1] and float((q[4] as Dictionary).get("emas", 0)) <= 50.0 and (q[4] as Dictionary).size() == 1, "the task \"%s\" comes after all the others of the kampung (only the chains' tasks follow), is done by the first beam, and gives %s" % [L.t("q_tarah"), str(q[4])])
	_ok(g._quest_from({"quest": 99, "qid": ""}) == D.QUESTS.size() and g._quest_from({"quest": 3, "qid": "q_fest30"}) == D.QUESTS.size() - 5, "a kampung that had done every task stays done; one in the middle stays where it was")
