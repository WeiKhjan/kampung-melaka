class_name ReviewArmour
extends RefCounted
## Review and check of the warriors' armour: the Armourer's Shed, armour day, the watch and the fight in armour.
##   --armour=<scene>[,<sets worn>[,<coats>]]   for a picture:
##       scrape, lace, fit   a shed (--lvl=<1..3>) staffed and kept at that step of a batch; "run": left to work
##       day        a set is ready and a warrior is fitted at the shed; "tie": held at the tying
##       wear       nothing but the warriors, so many in hide armour and in coats
##       watch      two of them at the palace door, the others walking home past it
##       fight      warriors and foes face to face beside the arena (--foe=tiger: the tiger)
##       ship       the trade panel on a day with a coat among the goods
##       card       the arena's own panel;  about: the shed's card
##   --check=armour   the rules, the shed at work, who wears what, the blow that is taken, the ship's coat, saves old and
##                    new, armour day from first step to last, and a kampung without any of it

static var _bad := 0

static func _ok(good: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if good else "FAIL", what])
	if not good:
		_bad += 1

static func _calm(g: Game) -> void:
	g.sky.raining = false
	g.sky.next_rain = 99999.0

## A shed on a good plot, staffed, with all it works with.
static func _shed(g: Game, lvl := 1) -> Game.Bld:
	var b := g.find("zirah")
	if b == null:
		b = ReviewWood.built(g, "zirah", Demo.spot(g, "zirah"), lvl)
	if b != null:
		ReviewWood.staff(g, b)
		ReviewMetal._call(g, b)
	return b

static func _feed(g: Game, b: Game.Bld) -> void:
	for r: String in D.B["zirah"]["in"]:
		b.stock[r] = g.stock_cap(b, r)

## So many sets worn and so many coats, on `men` warriors.
static func _dress(g: Game, sets: int, coats: int, men := 0) -> void:
	if men > 0:
		var gel := g.find("gelanggang")
		while gel != null and gel.lvl < 3:
			g._raise(gel)
		g.troops = men
	g.armour.fit = null
	g.armour.worn = sets
	g.armour.coats = coats
	g.recompute()
	g.agents.sync()

static func pose(m: Node, how: String) -> void:
	var g: Game = m.game
	var a := g.agents
	var p := how.split(",")
	var step := p[0]
	var sets := int(p[1]) if p.size() > 1 else 0
	var coats := int(p[2]) if p.size() > 2 else 0
	_calm(g)
	if step == "about":
		m.ui.about.open("zirah")
		return
	g.firsts.seen[Armour.SET] = true
	if sets + coats > 0:
		_dress(g, sets, coats, maxi(g.troops, sets + coats))
	match step:
		"scrape", "lace", "fit", "run", "day", "tie":
			var b := _shed(g, clampi(int(m.arg("lvl", "1")), 1, 3))
			if b == null:
				return
			_feed(g, b)
			var s := ReviewWood.span("zirah", step)
			if not s.is_empty():
				b.prog = float(s[0]) + 0.02
			if step in ["day", "tie"]:
				g.res[Armour.SET] = 1.0
				for u in a.guards:
					u.pos = g.door(b) + Vector2(1.6, 1.0)
			m.get_tree().process_frame.connect(func() -> void:
				_feed(g, b)
				if not s.is_empty() and (b.prog >= float(s[1]) - 0.012 or b.prog < float(s[0]) + 0.012):
					b.prog = float(s[0]) + 0.015
				var f := g.armour.fit
				if step == "tie" and f != null and f.step == 3:
					f.t = minf(f.t, ArmourScene.TIE * 0.5)
					if f.who != null:
						f.who.bt = maxf(f.who.bt, 3.0))
		"watch":
			var gate := g.door(g.find("istana"))
			for k in a.guards.size():
				var u := a.guards[k]
				u.pos = gate + (Vector2(-0.45 if k == 0 else 0.45, 0.0) if k < 2 else Vector2(0.4 + 0.85 * k, 1.3 + 0.3 * (k % 2)))
				u.path = PackedVector2Array()
				u.pi = 0
				u.state = "watch" if k < 2 else "return"
				u.timer = 60.0
				if k >= 2:
					a.go(u, u.pos - Vector2(7.0, 0.0))   # (their backs to the camera: the shield is slung there)
			m.get_tree().process_frame.connect(func() -> void:   # (the way to the door clear of people, for the picture)
				for u in a.folk:
					if u.pos.distance_to(gate) < 4.5:
						u.pos += (u.pos - gate).normalized() * 5.0)
		"card":
			m.ui.open_info(g.find("gelanggang"))
		"ship":
			while not Armour.rare(g.day):
				g.day += 1
			g.ship = {"kind": "junk", "docked": true, "deals": g.make_deals("junk"), "t": 60.0}
			m.ui.open_trade()
		"fight":
			var gel := g.find("gelanggang")
			var at := g.door(gel) + Vector2(float(m.arg("fx", "0.4")), float(m.arg("fz", "1.6")))
			var foes: Array[Agents.Unit] = []
			if m.arg("foe") == "tiger":
				a.spawn_tiger()
				foes.append(a.foes[a.foes.size() - 1])
			else:
				for k in 4:
					var f := a._unit("lanun", "lanun", at, k % 3)
					f.hp = 400.0
					f.hp_max = 400.0
					f.atk = 3.0
					f.state = "advance"
					a.foes.append(f)
					foes.append(f)
			for k in foes.size():
				foes[k].pos = at + Vector2(1.2 * k - 1.2, 0.9)
				foes[k].hp = 900.0
				foes[k].hp_max = 900.0
			for k in a.guards.size():
				a.guards[k].pos = at + Vector2(0.8 * k - 1.6, 0.0)
				a.guards[k].path = PackedVector2Array()
				a.guards[k].pi = 0
			if m.arg("spent") != "":   # (--spent=1.5: so long after it began the blow comes that the armour takes)
				await m.get_tree().create_timer(float(m.arg("spent"))).timeout
				for u: Agents.Unit in a.guards.duplicate():
					a._die(u)

static func _slot(u: Agents.Unit, slot: String) -> String:
	var r: Anim.Rig = u.node.get_meta(&"rig")
	var k := Anim.SLOTS.find(slot)
	return r.fixed[k] if r.fixed[k] != "" else r.ids[k]   # (nobody is posed without a screen: then what they were given)

## A fit warrior in what they have on, dressed and posed as the game does it.
static func _show(a: Agents, u: Agents.Unit) -> void:
	ArmourScene.hold(a, u)
	Chars.pose(u.node, u.anim, 0.5)

static func _well(g: Game) -> void:
	for u in g.agents.guards:
		u.hurt = 0
		u.hp = u.hp_max
		if u.state == "recover":
			u.state = "idle"
		if u.rest != null:
			Wounded._end(g.agents, u)
		u.foe = null

## Everything of it taken off and out of the stores.
static func _none(g: Game) -> void:
	g.armour.clear()
	g.res[Armour.SET] = 0.0
	for b in g.blds:
		b.stock.erase(Armour.SET)
	for u in g.agents.folk:
		if u.cargo == Armour.SET:
			u.loot = 0.0
	g.agents.sync()

## How much stronger this warrior is than one in cloth would be (keris, heroes and the Gawai ground count for all alike).
static func _times(a: Agents, u: Agents.Unit) -> float:
	for o in a.guards:
		if o.gear == 0:
			return u.atk / o.atk
	return 0.0

static func _is(x: float, y: float) -> bool:
	return absf(x - y) < 0.001

static func _gears(a: Agents) -> Array:
	return a.guards.map(func(u: Agents.Unit) -> int: return u.gear)

static func check(m: Node) -> void:
	_bad = 0
	var g: Game = m.game
	var a := g.agents
	var am := g.armour
	var was_lang := L.lang
	_calm(g)
	g.peace = true
	g.sky.t = 0.22
	g.sky.speed = 0.0
	g.fest.stop_all(true)
	g.fest.today = {}

	print("ARMOUR 1. the good, the shed, the words")
	var def: Dictionary = D.B["zirah"]
	_ok(D.RES[D.RES.size() - 1] == Armour.SET and D.WORKSHOP_GOODS[D.WORKSHOP_GOODS.size() - 1] == Armour.SET and int(D.PRICE[Armour.SET]) == 22 and not D.RES.has(Armour.COAT), "hide armour is the last of the goods, a workshop good, and fetches 22; the coat is no good of the stores")
	_ok(def["cost"] == {"kayu": 80, "emas": 60} and int(def["unlock"]) == 3 and int(def["workers"]) == 2 and int(def["w"]) == 2 and int(def["d"]) == 2, "the Armourer's Shed: 80 logs and 60 gold, from Palace 3, two workers, 2 x 2")
	_ok(def["in"] == {"timah": 2, "kain": 1, "tarah": 1} and def["out"] == {Armour.SET: 1} and float(def["cycle"]) == 40.0, "2 tin, 1 plain cloth and 1 hewn timber make 1 set in 40 s")
	var named := true
	for key: String in ["baju_kulit", "tip_baju_kulit", "baju_laut", "b_zirah", "d_zirah", "first_baju_kulit", "q_zirah", "tip_worn", "tip_coats", "coat_deal", "coat_bought", "do_scrape_hide", "do_lace", "do_fit", "do_tie_armour", "do_fitted"]:
		for lang in 3:
			L.lang = lang
			named = named and L.t(key) != key and L.t(key) != ""
	L.lang = was_lang
	_ok(named and Thumbs.ICONS.has(Armour.SET) and Thumbs.ICONS.has(Armour.COAT) and Cards.CARDS.has("zirah") and BuildCard.FOR.has("zirah"), "everything is said in three languages; both have an icon, the shed its card of the old days")

	print("ARMOUR 2. a kampung without armour, and an old save")
	while g.find("zirah") != null:
		g.demolish(g.find("zirah"))
	_none(g)
	g.armed = 0
	g.res["keris"] = 0.0
	for b in g.blds:
		b.stock.erase("keris")
	for u in a.folk:
		if u.cargo == "keris":
			u.loot = 0.0
	g.troops = 0
	_dress(g, 0, 0, 5)
	var n := a.guards.size()
	var bare := a.guards[0].atk
	var guard0 := 0.0
	_ok(n == 5 and _gears(a).max() == 0 and not g.good_known(Armour.SET) and am.rows().is_empty() and g.info_rows(g.find("gelanggang")).all(func(r: Dictionary) -> bool: return r["icon"] != Armour.SET), "%d warriors in cloth; hide armour is not known and the arena does not speak of it" % n)
	var plain: Dictionary = JSON.parse_string(g.save_text())
	_ok(not plain.has("worn") and not plain.has("coats"), "nothing of it stands in the save")
	for u in a.guards:
		_show(a, u)
	_ok(a.guards.all(func(u: Agents.Unit) -> bool: return u.kind == "pendekar" and not u.node.has_meta(ArmourScene.GEAR) and _slot(u, "l") == "" and _slot(u, "back") == ""), "they look as they always did, with nothing on the arm or the back")
	(plain["res"] as Dictionary).erase(Armour.SET)
	await _load(m, plain)
	a = g.agents
	_ok(a.guards.size() == n and _gears(a).max() == 0 and am.worn == 0 and am.coats == 0 and float(g.res.get(Armour.SET, -1.0)) == 0.0 and a.guards.all(func(u: Agents.Unit) -> bool: return _is(u.atk, a.guards[0].atk)), "a save from before armour loads: %d warriors in cloth, one as strong as another (%.2f, and %.2f before)" % [a.guards.size(), a.guards[0].atk, bare])
	plain["worn"] = "many"
	plain["coats"] = 40
	await _load(m, plain)
	a = g.agents
	_ok(am.worn == 0 and am.coats == D.COATS_MOST, "nonsense in a save is read as what there can be (sets %d, coats %d)" % [am.worn, am.coats])
	_none(g)
	guard0 = g.defence()

	print("ARMOUR 3. what it is worth")
	_dress(g, 2, 1)
	_ok(_gears(a) == [2, 1, 1, 0, 0], "2 sets and 1 coat on five warriors: the best goes to the first in line (%s)" % str(_gears(a)))
	_ok(_is(_times(a, a.guards[0]), 1.5) and _is(_times(a, a.guards[1]), 1.25), "half more strength in a coat, a quarter more in hide armour: %.2f and %.2f to %.2f" % [a.guards[0].atk, a.guards[1].atk, a.guards[4].atk])
	var guard3 := g.defence()
	g.troops += 1
	var one := g.defence() - guard3   # what one more warrior would count here
	g.troops -= 1
	_ok(_is(guard3 - guard0, 0.75 * one), "in the defence each of the three counts a quarter of a warrior more: %.2f to %.2f, a warrior is %.2f" % [guard3, guard0, one])
	am._give(a.guards[3], 1)
	_ok(_is(_times(a, a.guards[3]), 1.25), "one who puts it on has that strength at once")
	am._give(a.guards[3], 0)
	a.sync()
	_ok(_is(_times(a, a.guards[1]), 1.25) and _is(_times(a, a.guards[3]), 1.0), "and counting again changes nothing")
	a.spawn_tiger()
	var tiger: Agents.Unit = a.foes[a.foes.size() - 1]
	_ok(is_equal_approx(tiger.hp, 70.0 + 30.0 * g.istana_lvl()) and is_equal_approx(tiger.atk, 8.0 + 2.0 * g.istana_lvl()), "a tiger is exactly as strong as ever (%.0f, %.0f)" % [tiger.hp, tiger.atk])
	a.foes.erase(tiger)
	tiger.node.queue_free()

	print("ARMOUR 4. how it is worn and borne")
	var u0 := a.guards[0]
	var u1 := a.guards[1]
	for u: Agents.Unit in [u0, u1]:
		u.path = PackedVector2Array()
		u.pi = 0
		u.state = "watch"
		u.anim = "idle"
		_show(a, u)
	_ok(u0.kind == "pendekar_zirah" and u1.kind == "pendekar_kulit" and a.guards[4].kind == "pendekar", "coat, hide armour and cloth: %s, %s, %s" % [u0.kind, u1.kind, a.guards[4].kind])
	_ok(u0.anim == "watch_shield" and _slot(u0, "l") == "utar" and _slot(u0, "r") == "lembing_panjang" and _slot(u1, "l") == "perisai" and _slot(u1, "r") == "spear" and _slot(u1, "back") == "", "on watch: the shield on the left arm, a spear grounded, the long lance with the coat")
	for u: Agents.Unit in [u0, u1]:
		u.state = "return"
		u.anim = "walk"
		_show(a, u)
	_ok(_slot(u0, "l") == "" and _slot(u0, "back") == "utar_back" and _slot(u1, "l") == "" and _slot(u1, "back") == "perisai_back", "on the way: slung on the back")
	for u: Agents.Unit in [u0, u1]:
		u.state = "fight"
		u.anim = "guard"
		_show(a, u)
	_ok(_slot(u0, "l") == "utar" and _slot(u1, "l") == "perisai" and _slot(u1, "back") == "", "in a fight: on the arm")
	var skins := true
	for v in 3:
		for kind: String in Armour.KINDS:
			skins = skins and Chars.COSTUMES[kind]["top"][v] == Chars.COSTUMES["pendekar"]["top"][v] and kind.length() % 3 == "pendekar".length() % 3
	_ok(skins, "the same person in the same colour whatever they wear")
	u1.fighter = true
	u1.parry = 0.3
	a._animate(u1, 0.01)
	_ok(u1.anim == "parry_shield", "a blow met is taken on the shield")
	u1.parry = 0.0
	u1.fighter = false
	var stage := Vector2(u0.pos)
	var part: Festival.Part = g.fest.cast("@pendekar", ["melayu"], stage)
	_ok(part != null and part.u != null and part.u.kind == "pendekar" and part.u.gear == 0 and not a.guards.has(part.u), "a warrior of a feast is a figure of its own, in cloth")
	if part != null and part.u != null and is_instance_valid(part.u.node):
		part.u.node.queue_free()

	print("ARMOUR 5. the blow that would have wounded")
	_well(g)
	_none(g)
	_dress(g, 1, 0)
	u0 = a.guards[0]
	u1 = a.guards[1]
	var kids := a.get_child_count()
	a._die(u0)
	_ok(u0.state != "recover" and not u0.dead and u0.gear == 0 and am.worn == 0 and u0.hp >= u0.hp_max * 0.49 and _is(_times(a, u0), 1.0) and _is(u0.atk, u1.atk) and a.wounded() == 0, "in hide armour: nobody is wounded, the set is used up, the warrior fights on in cloth (%.0f of %.0f)" % [u0.hp, u0.hp_max])
	_ok(a.get_child_count() == kids + 1, "and the spent cuirass falls to the ground")
	_show(a, u0)
	_ok(u0.kind == "pendekar" and _slot(u0, "l") == "" and _slot(u0, "back") == "", "seen in cloth again, without a shield")
	a._die(u0)
	_ok(u0.state == "recover" and a.wounded() == 1, "the next such blow wounds, as it always did")
	a._die(u1)
	_ok(u1.state == "recover" and a.wounded() == 2, "one in cloth is wounded at once")
	_well(g)
	_none(g)
	_dress(g, 0, 1)
	u0 = a.guards[0]
	a._die(u0)
	var first := u0.state != "recover" and u0.gear == 2 and am.coats == 1
	a._die(u0)
	_ok(first and u0.state == "recover" and u0.gear == 2 and am.coats == 1, "a coat turns one such blow in a fight; the second wounds, and the coat is kept")
	ArmourScene.hold(a, u0)
	_ok(u0.kind == "pendekar" and _slot(u0, "l") == "" and _slot(u0, "back") in ["", "sling"], "the wounded wait and are tended in cloth, the armour put by")
	_well(g)
	u0.state = "return"
	u0.anim = "walk"
	_show(a, u0)
	am.tick(0.5)
	_ok(u0.kind == "pendekar_zirah" and not u0.turned, "well again, they wear it again, and it will turn a blow in the next fight")
	_none(g)

	print("ARMOUR 6. a coat from across the sea")
	var ist := g.find("istana")
	var lvl0 := ist.lvl
	var day0 := g.day
	var days := 0
	for d in 400:
		days += int(Armour.rare(d))
	_ok(days > 60 and days < 140, "on %d days of 400 a ship may have one" % days)
	var free_day := 1
	var coat_day := 1
	while Armour.rare(free_day):
		free_day += 1
	while not Armour.rare(coat_day):
		coat_day += 1
	g.day = coat_day
	ist.lvl = 3
	seed(5)
	var without := g.make_deals("junk")
	ist.lvl = maxi(lvl0, 4)
	seed(5)
	var with := g.make_deals("junk")
	var coat := with.filter(func(d: Dictionary) -> bool: return d["get"].has(Armour.COAT))
	_ok(coat.size() == 1 and coat[0]["give"] == {"emas": 90} and without.filter(func(d: Dictionary) -> bool: return d["get"].has(Armour.COAT)).is_empty(), "from Palace 4, never before: one coat for 90 gold, the last line of the list")
	_ok(str(with.slice(0, with.size() - 1)) == str(without), "the other deals are what they would have been (the dice are not asked)")
	g.day = free_day
	_ok(g.make_deals("junk").filter(func(d: Dictionary) -> bool: return d["get"].has(Armour.COAT)).is_empty(), "most days there is none")
	g.day = coat_day
	var ship_was := g.ship
	var bought := 0
	for k in 5:
		g.res["emas"] = 500.0
		var deals := g.make_deals("junk")
		if not deals[deals.size() - 1]["get"].has(Armour.COAT):
			break
		g.ship = {"kind": "junk", "docked": true, "deals": deals}
		var gold := float(g.res["emas"])
		if g.do_deal(deals.size() - 1) and is_equal_approx(gold - float(g.res["emas"]), 90.0):
			bought += 1
	g.ship = ship_was
	_ok(bought == 3 and am.coats == 3 and _gears(a) == [2, 2, 2, 0, 0], "bought and worn at once, three at most (%s)" % str(_gears(a)))
	g.day = day0
	ist.lvl = lvl0

	print("ARMOUR 7. the arena's card, the save")
	g.troops = 5
	am.worn = 1
	g.recompute()
	a.sync()
	var rows := am.rows()
	_ok(rows.size() == 2 and rows[0]["icon"] == Armour.SET and rows[1]["icon"] == Armour.COAT and _gears(a) == [2, 2, 2, 1, 0], "the arena says how many wear hide armour and how many a coat")
	var kept: Dictionary = JSON.parse_string(g.save_text())
	_ok(int(kept.get("worn", 0)) == 1 and int(kept.get("coats", 0)) == 3, "the save keeps the counts")
	await _load(m, kept)
	a = g.agents
	_ok(am.worn == 1 and am.coats == 3 and _gears(a) == [2, 2, 2, 1, 0] and _is(_times(a, a.guards[3]), 1.25), "and they are read back onto the same warriors (%s)" % str(_gears(a)))
	am.worn = 2
	g.troops = 4
	g._fit_comm()
	_ok(am.worn == 1 and float(g.res[Armour.SET]) >= 1.0, "fewer warriors than sets: what nobody wears goes back to the stores")
	_none(g)

	print("ARMOUR 8. the shed at work")
	g.troops = 0
	_dress(g, 0, 0, 5)
	g.res["tarah"] = 0.0   # (or beams would pay for some of the logs)
	g.res["kayu"] = 400.0
	g.res["emas"] = 500.0
	var at := Demo.spot(g, "zirah")
	var can := g.can_build("zirah")
	var kayu0 := float(g.res["kayu"])
	var shed := g.place("zirah", at.x, at.y)
	_ok(can == "" and shed != null and is_equal_approx(kayu0 - float(g.res["kayu"]), 80.0) and is_equal_approx(500.0 - float(g.res["emas"]), 60.0), "it can be built here (Palace %d) and costs 80 logs and 60 gold" % g.istana_lvl())
	if shed == null:
		print("ARMOUR failed: no shed")
		return
	if g.works.is_site(shed):
		g.works._drop(g.works.job_of(shed))
		g._stand(shed, false)
	_ok(g.good_known(Armour.SET) and am.rows().size() == 1, "it stands: hide armour is a known good, and the arena counts it")
	await ReviewWood._run(m, 1.0)
	_shed(g)
	shed.stock.clear()
	for r: String in def["in"]:
		shed.stock[r] = float(def["in"][r]) * 2.0   # (for two sets, and no more)
		g.res[r] = 0.0
	g.firsts.clear()
	g.stats[Firsts.SETS] = 0.0
	var notes: Array = []
	var on_spot := func(text: String, _k: int, _w: Callable) -> void: notes.append(text)
	g.spot.connect(on_spot)
	var heard := {}
	var on_sound := func(name: String, _p: Vector3) -> void: heard[name] = int(heard.get(name, 0)) + 1
	g.sound.connect(on_sound)
	var t := {"anims": {}, "with": 0.0, "off": 0.0, "work": 0.0, "wraps": 0, "last": shed.prog, "looks": {}, "same": 0.0, "used": {}, "had": shed.stock.duplicate()}
	var each := func(dt: float) -> void:
		var step := Life.stage("zirah", shed.prog)
		g.res[Armour.SET] = 0.0   # (nobody is fitted yet: first the work alone is looked at)
		for r: String in def["in"]:   # what a batch takes (what a carrier brings meanwhile is not counted against it)
			var now := float(shed.stock.get(r, 0.0))
			t["used"][r] = float(t["used"].get(r, 0.0)) + maxf(0.0, float(t["had"].get(r, 0.0)) - now)
			t["had"][r] = now
		if shed.eff > 0.0 and shed.idle_reason == "":
			t["work"] += dt
		if shed.prog < float(t["last"]) - 0.5:
			t["wraps"] = int(t["wraps"]) + 1
		t["last"] = shed.prog
		(t["looks"] as Dictionary)[int(ArmourScene.parts(shed)["look"])] = true
		var spots: Array = []
		for u in a.folk:
			if u.work == shed and u.state == "work" and not u.walking and u.beat != null and u.why == "":
				(t["anims"] as Dictionary)[u.beat.anim] = true
				if u.beat.at != "":
					t["with" if u.beat.at == step else "off"] += dt
					spots.append(u.pos)   # (not whoever eats a bite at noon where they are)
		if spots.size() == 2 and (spots[0] as Vector2).distance_to(spots[1]) < 0.3:
			t["same"] += dt
	var secs := 0.0
	while int(t["wraps"]) < 2 and secs < 240.0:
		await ReviewWood._run(m, 10.0, each)
		secs += 10.0
	var made := int(float(g.stats.get(Firsts.SETS, 0.0)))
	var used: Dictionary = t["used"]
	print("  in %.0f s: %d sets from %s, %.0f s of work each; beats %s; looks of the hide %s" % [secs, made, str(used), float(t["work"]) / maxf(1.0, made), str((t["anims"] as Dictionary).keys()), str((t["looks"] as Dictionary).keys())])
	var took := roundi(float(used.get("kain", 0.0)))   # (a third may have been begun)
	_ok(made == 2 and took in [2, 3] and _is(used["timah"], 2.0 * took) and _is(used["tarah"], took), "two sets were made, of 2 tin, 1 cloth and 1 timber each (%d batches begun)" % took)
	_ok(["scrape_hide", "lace_plates", "fit_cuirass"].all(func(k: String) -> bool: return (t["anims"] as Dictionary).has(k)), "the hide was scraped, the plates laced on, the cuirass fitted")
	_ok(float(t["with"]) > 20.0 and float(t["off"]) < 0.1 * float(t["with"]) and float(t["same"]) < 3.0, "each at its step of the batch (%.0f s with it, %.1f s not), and the two never in one place (%.1f s)" % [float(t["with"]), float(t["off"]), float(t["same"])])
	_ok((t["looks"] as Dictionary).size() == ArmourScene.HIDES, "the hide on the frame grew pale in %d looks" % (t["looks"] as Dictionary).size())
	_ok(notes.count(L.t("first_baju_kulit")) == 1 and g.firsts.seen.has(Armour.SET), "one note of the first set, and only one")
	g.res[Armour.SET] = float(def["enough"])
	_feed(g, shed)
	shed.prog = 0.0
	_ok(g.idle_reason(shed) == "enough", "with %d sets in the stores it stops: no cloth and tin for nothing" % int(def["enough"]))
	g.res[Armour.SET] = 0.0
	_ok(g.idle_reason(shed) != "enough", "and it goes on when they are used")
	_ok(_beats_fit(), "whoever scrapes, laces and fits stands where the frame, the mat and the post are")

	print("ARMOUR 9. armour day")
	_well(g)
	for b in g.blds:
		b.stock.erase(Armour.SET)
	for u in a.folk:
		if u.cargo == Armour.SET:
			u.loot = 0.0
	g.res[Armour.SET] = 1.0
	_feed(g, shed)
	var day := {"steps": {}, "guard": {}, "smith": {}, "near": 99.0, "state": {}, "back": false, "t": 0.0, "at_give": 99.0}
	var who := a.guards[0]
	who.pos = g.door(shed) + Vector2(2.0, 1.5)
	who.state = "idle"
	who.path = PackedVector2Array()
	who.pi = 0
	who.gr = 0.0
	var watch := func(dt: float) -> void:
		day["t"] += dt
		shed.prog = 0.1   # (no other set is finished meanwhile)
		var f := am.fit
		if f != null:
			who = f.u
			(day["steps"] as Dictionary)[f.step] = true
			(day["guard"] as Dictionary)[f.u.anim] = true
			if f.who != null:
				(day["smith"] as Dictionary)[f.who.anim] = true
				if f.step >= 2:
					day["near"] = minf(float(day["near"]), f.who.pos.distance_to(f.u.pos))
		elif who.gear == 1 and _slot(who, "back") == "perisai_back" and who.anim == "walk":
			day["back"] = true
	secs = 0.0
	while not day["back"] and secs < 150.0:
		await ReviewWood._run(m, 2.0, watch, 3.0)
		secs += 2.0
	print("  %.0f s; steps %s; the warrior %s; the armourer %s, %.2f from them" % [secs, str((day["steps"] as Dictionary).keys()), str((day["guard"] as Dictionary).keys()), str((day["smith"] as Dictionary).keys()), float(day["near"])])
	_ok((day["steps"] as Dictionary).size() == 4 and (day["guard"] as Dictionary).has("walk") and (day["guard"] as Dictionary).has("be_fitted"), "a set in the stores: a warrior walks to the shed, waits by the post and is fitted")
	_ok((day["smith"] as Dictionary).has("offer_cuirass") and (day["smith"] as Dictionary).has("tie_armour") and float(day["near"]) < 0.4, "the armourer holds the cuirass out and ties the laces")
	_ok(who.gear == 1 and who.kind == "pendekar_kulit" and am.worn == 1 and float(g.res[Armour.SET]) == 0.0 and day["back"], "and the warrior walks back wearing it, the shield slung")
	# raiders in sight: no walk to the shed
	g.res[Armour.SET] = 1.0
	var foe := a._unit("lanun", "lanun", Vector2(4, 4), 0)
	a.foes.append(foe)
	am.tick(0.5)
	_ok(am.worn == 2 and am.fit == null and float(g.res[Armour.SET]) == 0.0, "with raiders in sight the next set is simply put on")
	a.foes.erase(foe)
	foe.node.queue_free()
	g.res[Armour.SET] = 1.0
	while shed.workers > 0:
		g.assign(shed, -1)
	am.tick(0.5)
	_ok(am.worn == 3 and am.fit == null, "and with nobody at a shed as well")

	print("ARMOUR 10. not in a short run")
	var was_run := g.run
	g.run = Cabaran.new()
	g.res[Armour.SET] = 1.0
	am.tick(0.5)
	g.day = coat_day
	_ok(not g.offered("zirah") and g.can_build("zirah") != "" and am.count() == 0 and am.rows().is_empty() and am.worn == 3 and not am.takes_blow(a, a.guards[0]) and g.make_deals("junk").all(func(d: Dictionary) -> bool: return not d["get"].has(Armour.COAT)), "no shed, no coat, nothing worn, no blow taken")
	a.sync()
	_ok(_gears(a).max() == 0, "the warriors of a short run are in cloth and as strong as ever")
	g.run = was_run
	g.day = day0
	g.spot.disconnect(on_spot)
	g.sound.disconnect(on_sound)
	L.lang = was_lang
	print("ARMOUR all well" if _bad == 0 else "ARMOUR failed: %d" % _bad)

static func _beats_fit() -> bool:
	var ok := true
	for slot in 2:
		for e: Array in [["scrape_hide", ModelsArmour.SCRAPE_AT, ModelsArmour.SCRAPE_F], ["lace_plates", ModelsArmour.LACE_AT, 45.0], ["fit_cuirass", ModelsArmour.FIT_AT, 90.0]]:
			var q := ReviewMetal._beat("zirah", slot, e[0])
			if not q.is_empty():
				ok = ok and ReviewMetal._at(q, e[1], e[2])
			elif slot == 0:
				ok = false
	return ok and is_equal_approx(Life.STAGES["zirah"][0][0], ArmourScene.S_SCRAPE) and is_equal_approx(Life.STAGES["zirah"][1][0], ArmourScene.S_LACE)

## The kampung closed and opened again from this save.
static func _load(m: Node, d: Dictionary) -> void:
	var g: Game = m.game
	var off := Game.SAVE_OFF
	Game.SAVE_OFF = false
	SaveFile.write(JSON.stringify(d))
	g._unload()
	g.load_game()
	Game.SAVE_OFF = off
	_calm(g)
	g.peace = true
	g.sky.speed = 0.0
	await ReviewWood._run(m, 0.5, Callable(), 1.0)
