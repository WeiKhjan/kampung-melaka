class_name Demo
extends RefCounted
## Scripted set-ups used only for automated checks and screenshots (`-- --demo=town --shot=out.png`).

static func rich(g: Game, n := 9000.0) -> void:
	for r: String in D.RES:
		g.res[r] = n
	g.cap = 99999

static func build(g: Game, id: String, i: int, j: int, lvl := 1) -> Game.Bld:
	# the lists below are written for the river mouth: elsewhere they move with the palace, to the nearest free ground
	if Terrain.site_id > 0:
		var o: Array = Terrain.site()["istana"]
		var t := near(g, id, i + int(o[0]) - 15, j + int(o[1]) - 8)
		i = t.x
		j = t.y
	var why := g.can_place(id, i, j)
	if why != "":
		push_error("demo: cannot place %s at %d,%d: %s" % [id, i, j, why])
		return null
	var b := g.place(id, i, j, true)
	while b.lvl < lvl:
		b.lvl += 1
	g._make_node(b)
	return b

## Free spot for a building closest to (i, j).
static func near(g: Game, id: String, i: int, j: int) -> Vector2i:
	var best := Vector2i(i, j)
	var bd := 99999
	for jj in Terrain.N:
		for ii in Terrain.N:
			var d := (ii - i) * (ii - i) + (jj - j) * (jj - j)
			if d < bd and g.can_place(id, ii, jj) == "":
				bd = d
				best = Vector2i(ii, jj)
	return best

static func run(m: Node, kind: String) -> void:
	var g: Game = m.game
	g.loading = true
	var lv := 1
	if kind == "town":
		lv = 2
	elif kind in ["city", "raid", "tiger", "ship"]:
		lv = 3
	rich(g, 600.0 if kind == "start" else 9000.0)
	if kind != "start":
		var ist := g.find("istana")
		ist.lvl = 2 if kind == "town" else 5
		g._make_node(ist)
		g.pop = 14 if kind == "town" else 40
		for e: Array in [["rumah", 20, 12], ["rumah", 23, 9], ["rumah", 23, 12], ["sawah", 11, 9], ["sawah", 11, 13], ["balak", 12, 6], ["pemburu", 20, 6], ["gudang", 26, 9],
				["perigi", 14, 12], ["kandang", 26, 12], ["kebun", 19, 15], ["gelanggang", 23, 15], ["menara", 27, 16], ["kedai", 15, 16], ["taman", 18, 13], ["pelita", 19, 12], ["pelita", 14, 14], ["kelapa", 22, 14]]:
			build(g, e[0], e[1], e[2], lv)
		for k in 4:
			build(g, "jalan", 14 + k, 15)
		if Terrain.site_id > 0:
			_shore_demo(g, kind, lv)
		else:
			_shore_demo_0(g, kind, lv)
		g.troops = 3 if kind == "town" else 6
	g.loading = false
	g.recompute()
	g._unlock_heroes()
	g.troops = mini(g.troops, g.troop_cap)
	g.recompute()
	match kind:
		"raid":
			g.agents.spawn_raid(5)
			g.alert.emit(true)
		"tiger":
			g.agents.spawn_tiger()
			g.alert.emit(true)
		"ship":
			g.ship_cd = 0.5

static func _shore_demo_0(g: Game, kind: String, lv: int) -> void:
	var jx := -1
	for i in range(9, 30):
		if g.can_place("jeti", i, 18) == "":
			jx = i
			break
	for j in range(8, 26):
		for i in range(2, 30):
			if jx < 0 and g.can_place("jeti", i, j) == "":
				build(g, "jeti", i, j, lv)
				jx = i
	if kind != "town":
		for i in range(15, 28):
			if g.can_place("pelabuhan", i, 24) == "":
				build(g, "pelabuhan", i, 24, lv)
				break
		for e: Array in [["rumah", 26, 19], ["rumah", 23, 19], ["rumah", 20, 19], ["kedai", 16, 20], ["menara", 13, 21], ["taman", 23, 22]]:
			if g.can_place(e[0], e[1], e[2]) == "":
				build(g, e[0], e[1], e[2], lv)

## Jetty, harbour and the later houses on the other sites.
static func _shore_demo(g: Game, kind: String, lv: int) -> void:
	build(g, "jeti", 4, 16, lv)
	if kind != "town":
		build(g, "pelabuhan", 20, 24, lv)
		for e: Array in [["rumah", 26, 19], ["rumah", 23, 19], ["rumah", 20, 19], ["kedai", 16, 20], ["menara", 13, 21], ["taman", 23, 22]]:
			build(g, e[0], e[1], e[2], lv)

static func open(m: Node, what: String) -> void:
	var ui: UI = m.ui
	var g: Game = m.game
	if what.begins_with("info:"):
		ui.open_info(g.find(what.substr(5)))
	elif what.begins_with("place:"):
		ui.start_place(what.substr(6))
	else:
		match what:
			"build": ui.open_build()
			"heroes": ui.open_heroes()
			"trade": ui.open_trade()
			"settings": ui.open_settings()
			"title": ui.show_title()
			"sites": ui.show_sites(ui.show_title)
	if what.begins_with("build:"):
		ui.build_cat = what.substr(6)
		ui.open_build()

static func state(m: Node) -> String:
	var g: Game = m.game
	var r: PackedStringArray = []
	for k: String in D.RES:
		r.append("%s=%d" % [k, int(g.res[k])])
	return "day=%d pop=%d/%d free=%d troops=%d/%d quest=%d seri=%d blds=%d folk=%d beasts=%d foes=%d stats=%s %s" % [g.day, g.pop, g.pop_cap, g.free_pop, g.troops, g.troop_cap, g.quest, g.seri,
		g.blds.size(), g.agents.folk.size(), g.agents.beasts.size(), g.agents.foes.size(), str(g.stats), " ".join(r)]

# ---------- a simple auto-player, to check that the game can be played from the first hut to the last quest ----------

static var bot_t := 0.0
static var bot_log: PackedStringArray = []

static func spot(g: Game, id: String) -> Vector2i:
	var ist := g.find("istana")
	var sz := D.size(id)
	var best := Vector2i(-1, -1)
	var bd := 99999.0
	var margin := 0 if D.B[id]["cat"] == "decor" else 1
	for j in Terrain.N:
		for i in Terrain.N:
			if g.can_place(id, i, j) != "":
				continue
			if not D.B[id].get("sea", false) and j + sz.y > 23:
				continue   # keep the beach free for the harbour
			var clear := true
			for dj in range(-margin, sz.y + margin):
				for di in range(-margin, sz.x + margin):
					if g.occ.has(Vector2i(i + di, j + dj)):
						clear = false
			if not clear:
				continue
			var d := Vector2(i + sz.x * 0.5, j + sz.y * 0.5).distance_to(Vector2(ist.i + 2, ist.j + 4))
			if d < bd:
				bd = d
				best = Vector2i(i, j)
	return best

static func try_build(g: Game, id: String) -> bool:
	if g.can_build(id) != "":
		return false
	var s := spot(g, id)
	if s.x < 0:
		return false
	g.place(id, s.x, s.y)
	return true

static func bot(m: Node, dt: float) -> void:
	var g: Game = m.game
	bot_t += dt
	if g.quest_ok:
		bot_log.append("%5ds  day %d  done %s  pop %d  emas %d" % [int(bot_t), g.day, g.quest_id(), g.pop, int(g.res["emas"])])
		print(bot_log[bot_log.size() - 1])
		g.claim_quest()
	var q := g.quest_id()
	var kind: String = (D.QUESTS[g.quest] as Array)[1] if q != "" else ""
	var argq = (D.QUESTS[g.quest] as Array)[2] if q != "" else ""
	# what the current goal costs: nothing else may dip into it
	var ist := g.find("istana")
	var goal := {}
	if kind == "istana":
		goal = D.cost("istana", ist.lvl)
	elif kind == "build" and g.count(argq) == 0:
		goal = D.cost(argq, 0)
	# a goal that does not fit in the stores yet means: more granaries first
	var short := false
	for k: String in goal:
		if k != "emas" and float(goal[k]) > g.cap:
			short = true
	if short:
		goal = {}
		if not try_build(g, "gudang"):
			for b in g.blds:
				if b.id == "gudang" and g.upgrade_reason(b) == "":
					g.upgrade(b)
					break
	var spare := func(c: Dictionary) -> bool:
		for k: String in c:
			if float(g.res[k]) < float(c[k]) + float(goal.get(k, 0)):
				return false
		return true
	# keep everyone fed and housed
	var per_min := 0.0
	for b in g.blds:
		var r := g.rate(b)
		for k: String in D.FOOD:
			per_min += float(r.get(k, 0.0))
	if per_min < g.pop * D.EAT * 1.25 + 2.0:
		if not try_build(g, "sawah"):
			if not try_build(g, "jeti"):
				try_build(g, "kandang")
	var pop_goal := int((D.ISTANA[mini(ist.lvl + 1, 5)] as Dictionary).get("pop", 0)) + 6
	if g.pop >= g.pop_cap - 1 and (g.pop < pop_goal or g.free_pop == 0) and spare.call(D.cost("rumah", 0)):
		try_build(g, "rumah")
	if g.free_pop >= 2:
		var caps := {"balak": 4, "sawah": 4, "kebun": 3, "jeti": 2, "kedai": 2, "kandang": 2}
		for id: String in caps:
			if g.count(id) < int(caps[id]) and (id == "balak" or spare.call(D.cost(id, 0))) and try_build(g, id):
				break
	match kind:
		"build":
			if not try_build(g, argq) and int(bot_t) % 120 < 2:
				print("  bot: cannot build %s yet: %s spot=%s" % [argq, g.can_build(argq), str(spot(g, argq))])
		"troops", "stat":
			if kind == "troops" or argq in ["tigers", "raids"]:
				var gel := g.find("gelanggang")
				if gel == null:
					try_build(g, "gelanggang")
				elif g.troops >= g.troop_cap and g.upgrade_reason(gel) == "":
					g.upgrade(gel)
				g.train()
		"herolvl":
			g.hero_up("timah")
		"seri":
			for id: String in ["taman", "pelita", "kelapa"]:
				if try_build(g, id):
					break
	if kind == "stat" and argq == "trades" or not g.ship.is_empty():
		if not g.ship.is_empty() and g.ship.get("docked", false):
			for k in (g.ship["deals"] as Array).size():
				if not (g.ship["deals"] as Array)[k]["give"].has("emas"):
					g.do_deal(k)
	# upgrades: the palace first, then whatever leaves the goal affordable (lumber camps before the rest)
	if g.upgrade_reason(ist) == "":
		g.upgrade(ist)
	var order: Array = g.blds.duplicate()
	order.sort_custom(func(a: Game.Bld, b: Game.Bld) -> bool: return (a.id == "balak") and (b.id != "balak"))
	for b: Game.Bld in order:
		if b.id == "istana" or g.upgrade_reason(b) != "":
			continue
		if b.id == "rumah" and g.pop < g.pop_cap - 1:
			continue
		if (kind == "stat" and argq == "upgrades") or spare.call(D.cost(b.id, b.lvl)):
			g.upgrade(b)
			break
	if g.troops < g.troop_cap and float(g.res["emas"]) > 400:
		g.train()
	if g.agents.kancil:
		g.agents.catch_kancil()
