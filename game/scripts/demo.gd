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
		var ms := spot(g, "lombong")
		if ms.x >= 0:
			build(g, "lombong", ms.x, ms.y, lv)
		g.troops = 3 if kind == "town" else 6
		# paths from every work site to where its goods go
		g.recompute()
		for b in g.blds.duplicate():
			if b.drop != null:
				lay_road(g, g.door(b), g.door(b.drop), 99, true)
		# enough homes and people to staff every work site, with a few villagers left idle
		var need := g.troops + 3
		for b in g.blds:
			need += D.slots(b.id, b.lvl) if D.B.get(b.id, {}).has("workers") else 0
		for k in 12:
			g.recompute()
			if g.pop_cap >= need:
				break
			var hs := spot(g, "rumah")
			if hs.x < 0:
				break
			build(g, "rumah", hs.x, hs.y, lv)
		g.pop = mini(need, g.pop_cap)
	g.loading = false
	g.recompute()
	g._unlock_heroes()
	g.troops = mini(g.troops, g.troop_cap)
	g.auto_staff()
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
			"town": ui.open_town()
			"stores": ui.open_stores()
			"contract": ui.open_contract()
			"glyphs": ui.open_glyphs()
			"smoke": print("SMOKE ", ui.smoke())
			"icons": ui.open_icons()
			"hidden": ui.set_hidden(true)
			"quest":
				ui.quest_open = true
				ui._dirty = true
			"claim":
				g.quest_ok = true
				ui._dirty = true
			"offline":
				g.offline_gain = {"padi": 420, "kayu": 310, "emas": 96, "ikan": 75}
				ui.show_offline()
			"toasts":
				ui.toast(L.t("built", [L.t("b_rumah")]), 0)
				ui.toast(L.t("food_low"), 1)
				ui.toast(L.t("quest_done"), 2)
	if what == "paint":
		# drag a path with the pointer, as a player would: press on the lit tile, drag six tiles along, let go
		ui.start_place("jalan")
		var before := g.count("jalan")
		var t0 := Vector2i(ui.placing["i"], ui.placing["j"])
		var a: Vector2 = m.rig.screen_of(Vector3(t0.x + 0.5, 0.0, t0.y + 0.5))
		var b: Vector2 = m.rig.screen_of(Vector3(t0.x + 6.5, 0.0, t0.y + 0.5))
		var down := InputEventMouseButton.new()
		down.button_index = MOUSE_BUTTON_LEFT
		down.pressed = true
		down.position = a
		ui._unhandled_input(down)
		for k in 13:
			var mv := InputEventMouseMotion.new()
			mv.position = a.lerp(b, k / 12.0)
			ui._unhandled_input(mv)
		var up := InputEventMouseButton.new()
		up.button_index = MOUSE_BUTTON_LEFT
		up.pressed = false
		up.position = b
		ui._unhandled_input(up)
		print("PAINT from %s: paths %d -> %d" % [str(t0), before, g.count("jalan")])
	if what.begins_with("build:"):
		ui.build_cat = what.substr(6)
		ui.open_build()
	if what.begins_with("card:"):   # the description card of a building
		ui.open_info(g.find(what.substr(5)))
		ui._info_card(g.find(what.substr(5)))
	if what.begins_with("tip:"):    # a building's panel with the tip of its first chip showing
		ui.open_info(g.find(what.substr(4)))
		ui.demo_tip()
	if what.begins_with("contract:"):   # the real panels, fed by sample rows in the agreed shape
		ui.use_sample_rows()
		open(m, what.substr(9))
	if what.begins_with("click:"):   # real presses at "x,y;x,y;...", through the same path as a finger or the mouse
		var k := 0
		for xy: String in what.substr(6).split(";"):
			var at := Vector2(float(xy.get_slice(",", 0)), float(xy.get_slice(",", 1)))
			for down: bool in [true, false]:
				var ev := InputEventMouseButton.new()
				ev.button_index = MOUSE_BUTTON_LEFT
				ev.pressed = down
				ev.position = at
				ev.global_position = at
				m.get_tree().create_timer(0.01 + 0.05 * k, true, false, true).timeout.connect(func() -> void: Input.parse_input_event(ev))
				k += 1
	if what.begins_with("flip:"):   # open something, then turn the screen: the layout must follow
		open(m, what.substr(5))
		var sz: Vector2i = m.get_window().size
		m.get_tree().create_timer(0.1).timeout.connect(func() -> void: m.get_window().size = Vector2i(sz.y, sz.x))
	if m.arg("lazy") == "":
		ui.thumbs.flush()   # screenshots do not wait for pictures to be drawn in the background (--lazy=1: they do)

static func state(m: Node) -> String:
	var g: Game = m.game
	var r: PackedStringArray = []
	for k: String in D.RES:
		r.append("%s=%d" % [k, int(g.res[k])])
	var jobs := 0
	var slots := 0
	var at_post := 0
	for b in g.blds:
		jobs += b.workers
		slots += b.slots
		at_post += b.active
	if m.arg("sites") != "":
		for b in g.blds:
			if b.slots > 0:
				print("  site %-8s lv%d at %d,%d  workers %d/%d at_post %d  stock %d  today %d  avg/min %.1f  est/min %.1f  trip %.1fs eff %.2f  road %s%s" % [b.id, b.lvl, b.i, b.j, b.workers, b.slots, b.active,
					int(g.stock_of(b)), int(b.del_day), b.del_avg, g.arrives(b) * D.DAY_FRAC * 0.95, b.trip, g.haul_eff(b) if g.out_res(b) != "" else 0.0, str(b.road), "  NO TREES" if b.no_tree else ""])
	return "day=%d pop=%d/%d idle=%d jobs=%d/%d at_post=%d homeless=%d troops=%d/%d quest=%d seri=%d blds=%d roads=%d cleared=%d folk=%d beasts=%d foes=%d food_days=%.1f stats=%s %s" % [g.day, g.pop, g.pop_cap, g.free_pop,
		jobs, slots, at_post, g.homeless, g.troops, g.troop_cap, g.quest, g.seri, g.blds.size(), g.count("jalan"), g.cleared.size(), g.agents.folk.size(), g.agents.beasts.size(), g.agents.foes.size(),
		g.food_days(), str(g.stats), " ".join(r)]

# ---------- a simple auto-player, to check that the game can be played from the first hut to the last quest ----------

static var bot_t := 0.0
static var bot_log: PackedStringArray = []
static var bot_rr := 0

## The free site nearest to a point (by default the palace front; lumber camps look for the nearest trees).
static func spot(g: Game, id: String, near := Vector2(-1, -1)) -> Vector2i:
	var ist := g.find("istana")
	var sz := D.size(id)
	var best := Vector2i(-1, -1)
	var bd := 99999.0
	var margin := 0 if (D.B[id]["cat"] == "decor" or id == "jalan") else 1
	var home := Vector2(ist.i + 2, ist.j + 4)
	if near.x < 0.0:
		near = home
		if D.B[id].get("fell", false):
			# beside the standing trees closest to the palace
			var td := 99999.0
			for j in Terrain.N:
				for i in Terrain.N:
					if g.is_tree(i, j) and g.tree_stand(Vector2i(i, j), 0).x >= 0:
						var d := Vector2(i + 0.5, j + 0.5).distance_to(home)
						if d < td:
							td = d
							near = Vector2(i + 0.5, j + 0.5)
	for j in Terrain.N:
		for i in Terrain.N:
			if g.can_place(id, i, j) != "":
				continue
			if not D.B[id].get("sea", false) and j + sz.y > 23:
				continue   # keep the beach free for the harbour
			var clear := true
			for dj in range(-margin, sz.y + margin):
				for di in range(-margin, sz.x + margin):
					var o: Game.Bld = g.occ.get(Vector2i(i + di, j + dj), null)
					if o != null and o.id != "jalan":
						clear = false
			if not clear:
				continue
			var d := Vector2(i + sz.x * 0.5, j + sz.y * 0.5).distance_to(near) + 0.15 * Vector2(i + sz.x * 0.5, j + sz.y * 0.5).distance_to(home)
			if d < bd:
				bd = d
				best = Vector2i(i, j)
	return best

## Pave the way villagers would walk from a to b (at most `budget` new tiles). Returns how many were laid.
static func lay_road(g: Game, a: Vector2, b: Vector2, budget: int, free := false) -> int:
	var ta := Vector2i(int(floor(a.x)), int(floor(a.y)))
	var tb := Vector2i(int(floor(b.x)), int(floor(b.y)))
	if g.grid.is_point_solid(ta) or g.grid.is_point_solid(tb):
		return 0
	var n := 0
	for p: Vector2 in g.grid.get_point_path(ta, tb):
		var t := Vector2i(int(floor(p.x)), int(floor(p.y)))
		if n >= budget:
			break
		if g.can_place("jalan", t.x, t.y) == "" and (free or g.can_build("jalan") == ""):
			g.place("jalan", t.x, t.y, free)
			n += 1
	return n

## Deploy the villagers the way a careful player would: enough hands on food to feed everyone with a margin,
## then woodcutters, miners when tin is wanted, the spice garden and the shop, and whoever is left back on food.
static func plan_jobs(g: Game, goal: Dictionary) -> void:
	var avail := maxi(0, g.pop - g.troops)
	var give := {}
	var est := {"sawah": 15.0, "pemburu": 11.0, "jeti": 11.0, "kandang": 10.0}   # food a day-and-night per worker
	var need := g.pop * D.EAT * 1.35 + 3.0
	if g.food() > g.cap * 2.2:
		need *= 0.5   # the stores are nearly full
	var got := 0.0
	for b in g.blds:
		if b.id == "pemburu" and avail > 0:   # a hunter at every lodge, whatever else happens
			give[b] = 1
			avail -= 1
			got += float(est["pemburu"]) * D.per_worker(b.id, b.lvl)
	for id: String in ["sawah", "pemburu", "jeti", "kandang"]:
		for b in g.blds:
			if b.id != id:
				continue
			while avail > 0 and got < need and int(give.get(b, 0)) < b.slots:
				give[b] = int(give.get(b, 0)) + 1
				avail -= 1
				got += float(est[id]) * D.per_worker(b.id, b.lvl)
	var rest := ["balak", "kebun", "lombong", "kedai", "sawah", "jeti", "kandang", "pemburu"]
	if goal.has("timah") and float(g.res["timah"]) < float(goal["timah"]) + 40.0:
		rest = ["lombong", "balak", "kebun", "kedai", "sawah", "jeti", "kandang", "pemburu"]
	for id: String in rest:
		for b in g.blds:
			if b.id != id:
				continue
			while avail > 0 and int(give.get(b, 0)) < b.slots:
				give[b] = int(give.get(b, 0)) + 1
				avail -= 1
	for b in g.blds:   # first free the hands, then place them
		while b.workers > int(give.get(b, 0)):
			g.assign(b, -1)
	for b in g.blds:
		while b.workers < int(give.get(b, 0)) and g.free_pop > 0:
			g.assign(b, 1)

static func try_build(g: Game, id: String, near := Vector2(-1, -1)) -> bool:
	if g.can_build(id) != "":
		return false
	var s := spot(g, id, near)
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
	if m.arg("trace") != "" and bot_t < float(m.arg("trace")):
		var parts: PackedStringArray = []
		for u in g.agents.folk:
			parts.append("%s:%s%s" % [u.work.id if u.work != null else "-", u.state, "*" if u.loot > 0.0 else ""])
		var sites: PackedStringArray = []
		for b in g.blds:
			if b.slots > 0:
				sites.append("%s a%d p%.2f s%d" % [b.id, b.active, b.prog, int(g.stock_of(b))])
		print("%4d t=%.2f | %s | %s" % [int(bot_t), g.sky.t, " ".join(parts), ", ".join(sites)])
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
	# tin for the goal has to be dug: make sure a mine is working on it
	if goal.has("timah") and float(g.res["timah"]) < float(goal["timah"]):
		try_build(g, "lombong")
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
	# deploy the villagers
	var hungry_soon := g.food_net() < g.pop * D.EAT * 0.25 + 2.0   # less than a quarter to spare
	plan_jobs(g, goal)
	# keep everyone fed and housed
	if hungry_soon:
		if not try_build(g, "sawah"):
			if not try_build(g, "jeti"):
				try_build(g, "kandang")
	# a lumber camp with no trees left in reach moves to where the jungle still stands
	for b in g.blds:
		if b.id == "balak" and b.no_tree:
			var s := spot(g, "balak")
			if s.x >= 0:
				g.move(b, s.x, s.y)
			break
	# storage near the work: a granary beside whichever site loses most of its day to walking
	if g.count("gudang") < D.limit("gudang", ist.lvl) and spare.call(D.cost("gudang", 0)):
		var worst: Game.Bld = null
		for b in g.blds:
			if b.workers > 0 and g.out_res(b) != "" and g.out_res(b) != "emas" and g.haul_eff(b) < 0.72 and (worst == null or g.haul_eff(b) < g.haul_eff(worst)):
				worst = b
		if worst != null:
			try_build(g, "gudang", Vector2(worst.i + 1.0, worst.j + 1.0))
	# paths from the work sites to their drop-off, a few tiles at a time
	if spare.call({"kayu": 30}) and g.can_build("jalan") == "":
		var sites: Array[Game.Bld] = []
		for b in g.blds:
			if b.drop != null and b.workers > 0:
				sites.append(b)
		if not sites.is_empty():
			bot_rr = (bot_rr + 1) % sites.size()
			var b := sites[bot_rr]
			lay_road(g, g.door(b), g.door(b.drop), 4)
	if ist.lvl >= 3 and float(g.res["emas"]) > 600.0 + float(goal.get("emas", 0)):
		g.upgrade_roads(1)
	if ist.lvl >= 4 and float(g.res["emas"]) > 1500.0 + float(goal.get("emas", 0)):
		g.upgrade_roads(2)
	var pop_goal := int((D.ISTANA[mini(ist.lvl + 1, 5)] as Dictionary).get("pop", 0)) + 6
	if g.pop >= g.pop_cap - 1 and (g.pop < pop_goal or g.free_pop == 0) and spare.call(D.cost("rumah", 0)):
		try_build(g, "rumah")
	if g.free_pop >= 2:
		var caps := {"balak": 4, "sawah": 4, "kebun": 3, "jeti": 2, "kedai": 2, "kandang": 2, "lombong": 2}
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
				var give: Dictionary = (g.ship["deals"] as Array)[k]["give"]
				if not give.has("emas") and spare.call(give):   # never sell what the goal needs
					g.do_deal(k)
	# upgrades: the palace first, then whatever leaves the goal affordable (lumber camps before the rest)
	if g.upgrade_reason(ist) == "":
		g.upgrade(ist)
	var order: Array = g.blds.duplicate()
	order.sort_custom(func(a: Game.Bld, b: Game.Bld) -> bool: return (a.id == "balak") and (b.id != "balak"))
	for b: Game.Bld in order:
		if b.id == "istana" or b.id == "jalan" or g.upgrade_reason(b) != "":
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
