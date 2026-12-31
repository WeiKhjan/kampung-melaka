class_name Demo
extends RefCounted
## Scripted set-ups used only for automated checks and screenshots (`-- --demo=town --shot=out.png`).

## (Not the goods of the workshops: a ready-made town has none until its own workshops make them, so that what it
## pays and is offered stays what it was.)
static func rich(g: Game, n := 9000.0) -> void:
	for r: String in D.RES:
		if not D.WORKSHOP_GOODS.has(r):
			g.res[r] = n
	g.cap = 99999

static func build(g: Game, id: String, i: int, j: int, lvl := 1, exact := false) -> Game.Bld:
	if exact:
		return _build_at(g, id, i, j, lvl)
	# the lists below are written for the river mouth with its palace at (15, 8): they move with the palace, and
	# where that tile is taken or cannot be built on, to the nearest free ground
	# and they spread out from it by SPREAD, so that the town uses the room the larger land gives
	var o: Array = Terrain.site()["istana"]
	i = int(o[0]) + roundi((i - 15) * SPREAD)
	j = int(o[1]) + roundi((j - 8) * SPREAD)
	if Terrain.site_id > 0 or g.can_place(id, i, j) != "":
		var t := near(g, id, i, j)
		i = t.x
		j = t.y
	return _build_at(g, id, i, j, lvl)

static func _build_at(g: Game, id: String, i: int, j: int, lvl: int) -> Game.Bld:
	var why := g.can_place(id, i, j)
	if why != "":
		push_error("demo: cannot place %s at %d,%d: %s" % [id, i, j, why])
		return null
	var b := g.place(id, i, j, true)
	while b.lvl < lvl:
		b.lvl += 1
	g._make_node(b)
	return b

const SPREAD := 1.5   # how far apart the listed buildings stand, compared with the 32-tile land they were written for
static var gap := 1      # free tiles kept round a building when `airy` (the demo towns ask for two)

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

## boats: joins the pieces of a land of many rivers: time and again the two free spots for a landing that lie closest across
## the water, one on land people can already get to and one on the largest piece they cannot. Returns how many were built.
static func landings(g: Game, most: int, free := true) -> int:
	var n := Terrain.N
	var built := 0
	for turn in 6:
		if g.piers.size() + 2 > most:
			break
		# the pieces of land that cannot be reached yet, and their sizes
		var piece := {}
		var sizes: Array[int] = []
		for j in n:
			for i in n:
				var t := Vector2i(i, j)
				if piece.has(t) or g.reachable(i, j) or not g.terrain.buildable(i, j):
					continue
				var todo: Array[Vector2i] = [t]
				piece[t] = sizes.size()
				var count := 0
				while not todo.is_empty():
					var p: Vector2i = todo.pop_back()
					count += 1
					for d: Vector2i in Game.SIDES:
						var q := p + d
						if not piece.has(q) and g.terrain.walkable(q.x, q.y) and not g.reachable(q.x, q.y):
							piece[q] = sizes.size()
							todo.append(q)
				sizes.append(count)
		var big := -1
		for k in sizes.size():
			if sizes[k] >= 24 and (big < 0 or sizes[k] > sizes[big]):
				big = k
		if big < 0:
			break
		var here: Array[Vector2i] = []
		var there: Array[Vector2i] = []
		var was := g.loading
		g.loading = true   # (the far bank may be looked at too)
		for j in n:
			for i in n:
				if g.can_place("pangkalan", i, j) != "":
					continue
				if g.reachable(i, j):
					here.append(Vector2i(i, j))
				elif piece.get(Vector2i(i, j), -1) == big:
					there.append(Vector2i(i, j))
		g.loading = was
		var best: Array[Vector2i] = []
		var bd := 1e9
		for a in here:
			var near := 0.0   # rather from a landing that is there already
			for b in g.piers:
				if absi(b.i - a.x) + absi(b.j - a.y) < 3:
					near = 99.0
			for c in there:
				var d := float((a - c).length_squared()) + near
				if d < bd and (a - c).length_squared() > 8:
					bd = d
					best = [a, c]
		if best.is_empty():
			break
		for t in best:
			if g.can_place("pangkalan", t.x, t.y) == "" and (free or g.can_build("pangkalan") == ""):
				g.place("pangkalan", t.x, t.y, free)
				built += 1
		g.recompute()
	return built

static func run(m: Node, kind: String) -> void:
	var g: Game = m.game
	g.loading = true
	var lv := 1
	if kind == "town":
		lv = 2
	elif kind in ["city", "raid", "tiger", "ship"]:
		lv = 3
	rich(g, 600.0 if kind == "start" else 9000.0)
	g.res["air"] = 60.0   # tavern: so that the wells have work
	if kind != "start":
		var ist := g.find("istana")
		ist.lvl = 2 if kind == "town" else 5
		g._make_node(ist)
		g.pop = 14 if kind == "town" else 40
		if Terrain.boats():   # boats: a landing on every piece of land worth having, before anything is built there
			landings(g, 5 if kind == "town" else 8)
		for e: Array in [["rumah", 20, 12], ["rumah", 23, 9], ["rumah", 23, 12], ["sawah", 11, 9], ["sawah", 11, 13], ["balak", 12, 6], ["pemburu", 20, 6], ["gudang", 26, 9],
				["perigi", 14, 12], ["kandang", 26, 12], ["kebun", 19, 15], ["gelanggang", 23, 15], ["menara", 27, 16], ["kedai", 15, 16], ["taman", 18, 13], ["pelita", 19, 12], ["pelita", 14, 14], ["kelapa", 22, 14]]:
			build(g, e[0], e[1], e[2], lv)
		_shore_demo(g, kind, lv)   # every site: the shore is found, not assumed
		var ms := spot(g, "lombong")
		if ms.x >= 0:
			build(g, "lombong", ms.x, ms.y, lv)
		# the life of the town: a small one has the first few, a city everything
		var town := ["ladang", "warung", "tabib", "sekolah", D.COMM_INFO[g.founder()]["faith"]]
		if kind != "town":
			town = ["balai", "pasar", "warung", "ladang", "hospital", "tabib", "sekolah", "masjid", "tokong", "kuil", "kaamatan", "gawai", "kubur", "kubur_cina", "rumah_panjang",
				"tukang", "sinseh", "lihing", "chetti"]
		town.insert(2, "kedai_tuak")   # tavern
		if kind != "town":
			town.insert(3, "perigi")
		airy = m.arg("airy") != "0"   # a lane and a strip of garden round each of them, as long as such ground is left
		gap = 2
		for id: String in town:
			put(g, id, lv)
		g.troops = 3 if kind == "town" else 6
		for r: String in D.WORKSHOP_GOODS:   # a town that has stood for years saw its first beam long ago (Firsts), should the
			g.firsts.seen[r] = true            # workshops be placed in it (--placed=bangsal,busut): no note in the middle of a picture
		g.firsts.seen["relau"] = true
		for w: String in Firsts.MOVES:       # ... and its first sledge and its first raft
			g.firsts.seen[w] = true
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
		airy = false
		gap = 1
	g.loading = false
	g.recompute()
	if kind != "start":
		# shelves and larders full, so that the shops are at work from the first moment
		for b in g.blds:
			var w := g.wants(b)
			for r: String in w:
				b.stock[r] = float(w[r])
			if b.id == "warung":
				b.stock["makanan"] = g.batch(b) * 1.5
		if m.arg("lack") != "":   # --lack=rempah: none of that anywhere, to see a shop standing idle
			g.res[m.arg("lack")] = 0.0
			for b in g.blds:
				b.stock.erase(m.arg("lack"))
	g._unlock_heroes()
	g.troops = mini(g.troops, g.troop_cap)
	g.auto_staff()
	g.recompute()
	for k in int(m.arg("sick", "0")):   # --sick=5: five villagers take ill, to see the infirmary at work
		g.agents.fall_ill()
	match kind:
		"raid":
			g.agents.spawn_raid(6, m.arg("who"))   # --who=portugis|belanda|inggeris|lanun
			g.alert.emit(true)
		"tiger":
			g.agents.spawn_tiger()
			g.alert.emit(true)
		"ship":
			g.ship_cd = 0.5

## Put a building on the free ground nearest the palace (used for the newer buildings on every site).
static func put(g: Game, id: String, lvl := 1) -> Game.Bld:
	var s := spot(g, id)
	if s.x < 0:
		push_error("demo: no room for %s" % id)
		return null
	var b := g.place(id, s.x, s.y, true)
	while b.lvl < lvl:
		b.lvl += 1
	g._make_node(b)
	return b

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
	if what == "market":
		ui.open_market()
		return
	if what == "build":
		ui.open_build()
		return
	if what == "kisah":   # the page of the story that waits; --pick=<chapter 1-6>, --pick=<n>b: answered the second way so far, --pick=end
		var pk: String = m.arg("pick", "1")
		g.kisah.jump(Kisah.N - 1 if pk == "end" else int(pk) - 1, 1 if pk.ends_with("b") else 0)
		if pk == "end":
			g.kisah.pick(0)
			g.kisah._finish(func() -> Vector3: return Vector3.INF)
		ui.kui.open()
		return
	if what == "kisah_read":   # a chapter of the story read again once all is told; --pick=<chapter 1-6>
		g.kisah.jump(Kisah.N - 1, 0)
		g.kisah.pick(0)
		g.kisah._finish(func() -> Vector3: return Vector3.INF)
		ui.kui.reread(int(m.arg("pick", "6")) - 1)
		return
	if what == "kisah_book":
		g.kisah.jump(3, 0)
		ui.book.open("log")
		return
	if what == "kampungs":   # the player's kampungs (Shelf), with two made-up ones that wait; --pick=sure: Delete pressed once on the first; --pick=title: as the title page shows them
		var box: Container = ui.sheet_body
		if m.arg("pick") == "title":
			ui.show_kampungs()
			box = ui.title.find_children("*", "ScrollContainer", true, false)[0].get_child(0)
		else:
			ui.open_kampungs()
		ui._kp_armed = "demo1" if m.arg("pick") == "sure" else ""
		var now := Time.get_unix_time_from_system()
		var at := box.get_child_count() - 1   # before the button for a new one
		for e: Dictionary in [{"id": "demo2", "name": "", "site": 6, "day": 7, "pop": 14, "time": now - 9 * 86400.0, "bad": false, "code": ""},
				{"id": "demo1", "name": "Kampung Bunga Raya", "site": 1, "day": 48, "pop": 86, "time": now - 2 * 86400.0, "bad": false, "code": ""}]:
			var r: Control = ui._kampung_row(e, func() -> void: pass)
			box.add_child(r)
			box.move_child(r, at)
		return
	if what == "stores":   # the stores; --pick=padi: with the tip of that kind of goods (--taps=2: tapped twice); --shop=keris,tuak: these as the goods of the second part, --shop=keris,tuak:open unfolded
		if m.arg("shop") != "":
			ui.shop_goods = Array(m.arg("shop").get_slice(":", 0).split(","))
			ui.shop_open = m.arg("shop").ends_with(":open")
		ui.open_stores()
		if ui.store_taps.has(m.arg("pick")):
			for k in maxi(1, int(m.arg("taps", "1"))):
				(ui.store_taps[m.arg("pick")] as Callable).call()
		return
	if what == "clear":   # the clear-land tool at the edge of the glade, with a patch of jungle marked already
		var ist := g.find("istana")
		var c := Vector2(ist.i + 9.0, ist.j + 6.0)
		var cand: Array = []
		for j in range(ist.j - 6, ist.j + 18):
			for i in range(ist.i, ist.i + 20):
				if g.terrain.can_open(i, j):
					cand.append(Vector2i(i, j))
		cand.sort_custom(func(p: Vector2i, q: Vector2i) -> bool: return Vector2(p).distance_squared_to(c) < Vector2(q).distance_squared_to(c))
		for t: Vector2i in cand.slice(0, 26):
			g.mark_land(t)
		for t: Vector2i in cand.slice(0, 9):
			g.open_land(t)
		ui.start_place("tebang")
		var want := int(m.arg("slide", "0"))   # --slide=5: a slide over some trees, with everything a finger does
		if want > 0:
			await _rest(m)
			var way: Dictionary = ui.lay.path(m.rig.ground_at(ui.lay.land().get_center()))
			if not way.is_empty():
				_pull(m, way["at"], way["to"])
			print("CLEAR %d strokes, %d marked" % [ui.lay.strokes.size(), g.marked.size()])
		return
	if what.begins_with("planner"):   # "planner", or "planner:grid" with that plan drawn on the land
		ui.open_planner()
		for pl: Dictionary in ui.plan_list:
			if pl["id"] == what.get_slice(":", 1):
				ui.plan_sel = pl["id"]
				ui._plan_preview(pl["tiles"])
				ui.open_planner(true)
		return
	if what.begins_with("update:"):   # the note about a new version: --ui=update:new:exe (state and system; --pick=settings: the row there)
		ReviewUpdate.pose(m, what.get_slice(":", 1), what.get_slice(":", 2), m.arg("pick"))
		return
	if what == "studies":
		g.studies["almanac"] = 1.0
		g.studies["physic"] = 0.4
		g.study_now = "physic"
		ui.open_studies()
		return
	if what.begins_with("info:"):   # a building's own sheet; "info:<id>:tap" then taps its first worker's face
		var ib: Game.Bld = g.find(what.get_slice(":", 1))
		if what.get_slice(":", 2) == "no":   # "info:tukang:no:timah,air": with none of these to be had (use --speed=0)
			Chain.starve(g, ib, Array(what.get_slice(":", 3).split(",")))
		ui.open_info(ib)
		print("INFO %s at %d,%d workers %d/%d" % [ib.id, ib.i, ib.j, ib.workers, ib.slots])
		if what.get_slice(":", 2) == "tap":
			await ui.get_tree().create_timer(maxf(0.2, float(what.get_slice(":", 3))), true, false, true).timeout   # "info:<id>:tap:<secs>" waits first
			var f: Control = ui.crew_row.get_child(0).get_child(0)
			var u: Variant = f.get_meta("u") if f.has_meta("u") else null
			print("FACE key=%s worker=%s" % [f.get_meta("key"), "none" if u == null else "%s at %s" % [u.kind, str(u.pos)]])
			if u != null:
				m.walk.open(u)
				m.walk.follow()
				await ui.get_tree().create_timer(2.5, true, false, true).timeout
				print("FOLLOW mode=%s view=%s worker=%s lift=%.2f state=%s anim=%s" % [m.walk.mode, str(Vector2(m.rig.target.x, m.rig.target.z)), str(u.pos), u.lift, u.state, u.anim])
	elif what.begins_with("place:"):
		ui.start_place(what.get_slice(":", 1))
		if what.get_slice_count(":") > 2:   # "place:sawah:26,8": pointed at that spot
			var at := what.get_slice(":", 2).split(",")
			ui.placing["i"] = int(at[0])
			ui.placing["j"] = int(at[1])
			ui._update_ghost()
	elif what.begins_with("about:"):   # what a building is for, over the build menu; "about:<id>:<n>" with n timber in the stores
		if what.get_slice_count(":") > 2:
			g.res["kayu"] = float(what.get_slice(":", 2))
		ui.build_cat = D.B[what.get_slice(":", 1)]["cat"]
		ui.open_build()
		ui.about.open(what.get_slice(":", 1))
	elif what.begins_with("cabaran"):   # the short runs: "cabaran" the cards, "cabaran:won" some medals first; in a run "cabaran:brief", ":tasks", ":end", ":late"
		var how := what.get_slice(":", 1)
		if how == "won" or how == "trophies":
			Piala.medals = {"pelabuhan": 3, "gunung": 1, "pulau": 2}
			Piala.best = {"pelabuhan": 1012.0, "gunung": 1840.0, "pulau": 1490.0}
		if how == "trophies":
			ui.build_cat = "decor"
			ui.build_grp = "trophy"
			ui.open_build()
		elif g.run == null:
			ui.rui.show_picker(ui.show_title)
		elif how == "brief":
			g.run.briefed = false
			ui.show_brief()
		elif how == "tasks":
			ui.quest_open = true
			ui._dirty = true
		elif how == "end" or how == "late":
			if how == "end":
				g.quest = g.run.tasks.size()
			else:
				g.run.t = float(Cabaran.times(g.run.id)[2])
			g._step(0.1)
	else:
		match what:
			"build": ui.open_build()
			"heroes": ui.open_heroes()
			"trade": ui.open_trade()
			"settings": ui.open_settings()
			"licences": About.open(ui)
			"cloud": ui.open_cloud()   # (with --cloud=<server>)
			"cloud_ask":   # the one question whether to keep the kampung safe (with --cloud=<server>)
				Prefs.told_code = false
				g.day = maxi(g.day, CodeNote.DAY)
				CodeNote._played = CodeNote.SETTLE
				CodeNote.posed = true
			"cloud_code":   # as it looks once the server has handed out a code
				m.cloud.code = "KMPG7H2QXR4T"
				ui.open_cloud()
			"log":   # the record for bug reports, after a pretended trip to another app and back
				ui.main._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
				ui.main._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
				for k in 40:
					await ui.get_tree().process_frame
				ui.open_log()
			"title": ui.show_title()
			"sites": ui.show_sites(ui.show_title)
			"town": ui.open_town()
			"stores": ui.open_stores()
			"orders", "orderchip":   # tools
				for k in 3:
					g.orders.ask()
				if what == "orders":
					ui.open_orders()
			"feast", "year": ui.fui.open(what)  # fest
			"fest_card":   # a day of the calendar; --pick=<feast>, or <wedding|birth|funeral>:<community>
				ui.fui.open_year()
				FestCard.open(ui.fui, m.arg("pick", "raya").get_slice(":", 0), m.arg("pick").get_slice(":", 1) if ":" in m.arg("pick") else "")
			"contract": ui.open_contract()
			"glyphs": ui.open_glyphs()
			"smoke": print("SMOKE ", ui.smoke())
			"icons": ui.open_icons()
			"hidden": ui.set_hidden(true)
			"card":   # moments: somebody's card, after a little while of being watched (--moments=1)
				for u: Agents.Unit in g.agents.folk:
					if u.work != null and u.home != null and u.node.visible and u.diary.size() >= 2:
						u.pin = true
						m.walk.open(u)
						m.rig.focus(Vector3(u.pos.x, 0, u.pos.y), 7.0)
						break
			"cross", "vow", "road", "crosscard":   # life: walking as somebody at a crossroads, or with a promise in hand; their page in the book; their card when tapped
				var hy = g.hayat
				for u: Agents.Unit in g.agents.folk:
					if u.work == null or not u.node.visible or u.wed > 0 or not hy.offer(u, "y_heart"):
						continue
					if what == "crosscard":
						m.walk.open(u)
						m.rig.focus(Vector3(u.pos.x, 0, u.pos.y), 7.0)
					elif what == "road":
						hy.choose(u, "court")
						hy.drop(u)
						hy.offer(u, "y_trade")
						hy.choose(u, "land")
						hy.did(u, "work", g.find("sawah"), 60.0)
						hy.offer(u, "y_neighbour")
						ui.book.open_life(u)
					else:
						m.walk.open(u)
						m.walk.walk()
						if what == "vow":
							hy.choose(u, "court")
							hy.did(u, "greet", g.agents.by_pid(int(hy.now(u)["to"])))
					break
			"memorial", "passed":   # life: somebody with a road behind them dies; their life as it is told, or the word of it for a favourite
				var hy = g.hayat
				for u: Agents.Unit in g.agents.folk:
					if u.work == null or u.fem:
						continue
					for v: Agents.Unit in g.agents.folk:   # (nobody is married yet on the first day)
						if u.wed <= 0 and v.wed <= 0 and v.fem and v.comm == u.comm:
							u.wed = v.pid
							v.wed = u.pid
					if g.agents.by_pid(u.wed) == null or not hy.offer(u, "w_home"):
						continue
					hy.choose(u, "together")
					hy.did(u, "greet", g.agents.by_pid(u.wed))
					hy._cool = {}
					hy.did(u, "greet", g.agents.by_pid(u.wed))
					hy.did(u, "sit")
					hy.offer(u, "y_neighbour")
					hy.choose(u, "help")
					hy.drop(u)
					hy.life(u)["tags"]["trade:land"] = 2
					hy.mile(u, "job", ["b:sawah"])
					hy.life(u)["born"] = g.day - 67 * Hayat.YEAR_DAYS
					u.pin = true
					m.rig.focus(Vector3(u.pos.x, 0, u.pos.y), 7.0)
					if what == "memorial":
						hy.die(u, "age")
						ui.book.open_memorial(hy.gone[-1])
					else:
						g.story.quiet = false   # (a still picture: the chronicle would be catching up for ever, and nothing told)
						hy.die(u, "tiger")
					break
			"lack":   # moments: the workshops run out of what they need, and stay so
				m.get_tree().process_frame.connect(func() -> void:
					for b in g.blds:
						for r: String in D.B[b.id].get("in", {}):
							b.stock[r] = 0.0
							g.res[r] = 0.0
							b.prog = 0.0)
				for b in g.blds:
					if b.id in ["kedai", "tukang", "lihing", "sinseh"]:
						m.rig.focus(b.center(), 8.0)
						break
				g.spot.emit(L.t("ev_wedding_t", [L.t("c_melayu")]), 2, func() -> Vector3: return g.find("istana").center())
			"talk", "place", "errand", "me":   # role play: a talk, what there is to do at a building (--pick=<id>), an errand, one's own page
				var pu: Agents.Unit = null
				for u in g.agents.folk:
					if u.node.visible and m.walk.can_walk(u) and u.age == 1 and u.work != null:
						pu = u
						break
				m.walk.open(pu)
				m.walk.walk()
				for u in g.agents.folk:   # some friends already
					if u.pid % 4 == 0:
						g.bonds.add(u, 10.0 + u.pid % 60)
				if what == "place" or what == "errand":
					var pb := g.find(m.arg("pick") if m.arg("pick") != "" else "kopitiam")
					if pb == null:
						pb = g.find("istana")
					pu.pos = g.door(pb)
					pu.lift = 0.0
				if what == "place":
					await ui.get_tree().create_timer(0.5, true, false, true).timeout
					m.walk._do("place")
				elif what == "errand":
					for u in g.agents.folk:
						var e = g.bonds.offer(u)
						if not e.is_empty() and e["kind"] == "look":
							g.bonds.accept(e)
							break
				elif what == "talk":
					for u in g.agents.folk:
						if u != pu and u.node.visible and not u.lying and u.director == null and u.home != pu.home:
							pu.pos = u.pos + Vector2(0.45, 0.1)
							m.walk.meet.open_talk(u)
							m.walk.meet._tone(Parley.tone_of(u))
							break
				else:
					m.walk.close()
					ui.book.open_me()
			"boat", "sailing", "bridge":   # on the water (Boating): at the berth, under sail on the sea, poling under a bridge
				var su: Agents.Unit = null
				for u in g.agents.folk:
					if u.node.visible and m.walk.can_walk(u) and u.age == 1:
						su = u
						break
				var bt: Boating = m.walk.boat
				bt.lay()
				m.walk.open(su)
				m.walk.walk()
				su.pos = bt.bank(bt.pos)
				su.lift = 0.0
				if what != "boat":
					bt.board()
					bt._hop = 0.0
					var to := Vector2(Terrain.N * 0.5, Terrain.SEA_Z + 3.0)
					if what == "bridge" and not g.terrain._decks.is_empty():
						var e: Array = g.terrain._decks[0]
						to = Vector2(Terrain.river_x(float(e[2])), float(e[2]) + float(m.arg("off") if m.arg("off") != "" else "1.6"))
					for r in 40:   # the nearest water to it with room for the boat
						var q := bt._fit(to + Vector2.from_angle(r * 2.4) * r * 0.12, 0.4)
						if q != Vector2.INF:
							bt.pos = q
							break
					bt.yaw = 0.2 if what == "bridge" else 1.1
					bt.sail = what == "sailing"
					bt.up = 1.0 if bt.sail else 0.0
					m.rig.focus(Vector3(bt.pos.x, 0, bt.pos.y), 6.4 if bt.sail else 4.6)
					if m.arg("off") == "":   # under way
						m.walk._joy = -2
						m.walk._joy_v = Vector2(0.75, 0.3) if bt.sail else Vector2(-0.5, 0.8)
						for k in 60:   # (some way already, with a wake behind it)
							m.walk._drive(su, 0.05)
							bt.frame(0.05)
			"fishing", "catch", "ground", "book_finds":   # catching and finding (Finds): a bite on the line (--pick=sea, river or pond), a catch, a thing on the ground, the book
				var fi = g.finds
				var fu: Agents.Unit = null
				for u in g.agents.folk:
					if u.node.visible and m.walk.can_walk(u) and u.age == 1:
						fu = u
						break
				if m.arg("pick").begins_with("sheet"):   # every picture ("sheet2": from the thirtieth on)
					ui._open("book", "Finds", "book")
					var fl := ui.flow(4, 4)
					fl.custom_minimum_size = Vector2(ui._sheet_w() - 24.0, 0)
					ui.sheet_body.add_child(fl)
					for n in range(30 if m.arg("pick") == "sheet2" else 0, Finds.KINDS.size()):
						fl.add_child(ui.pic("fd_" + str(Finds.KINDS[n]["id"]), 66))
					return
				if what == "book_finds":
					var n := 0
					for k: Dictionary in Finds.KINDS:
						n += 1
						if n % 3 != 0:
							fi.take(fu, str(k["id"]), int(k["size"][0]) + n if k.has("size") else 0)
					ui.book.open("finds")
					return
				m.walk.open(fu)
				m.walk.walk()
				if what == "ground":
					fi.scatter()
					for i in fi.spots.size():
						if fi.there(i) and (m.arg("pick") == "" or fi.ground(fi.spots[i]["p"]) == m.arg("pick")):
							fu.pos = (fi.spots[i]["p"] as Vector2) + Vector2(0.4, -0.4)
							fu.lift = 0.0
							break
					m.rig.focus(Vector3(fu.pos.x, 0, fu.pos.y), 4.2)
					return
				var want: String = m.arg("pick") if m.arg("pick") != "" else "river"
				var mid := g.find("istana").center()
				var best := Vector2.INF
				for j in range(2, Terrain.N - 2):
					for i in range(2, Terrain.N - 2):
						var q := Vector2(i + 0.5, j + 0.5)
						if m.walk.stand(q, 0.0) < -0.5 or g.occ.has(Vector2i(i, j)) or g.terrain.tile(i, j) != Terrain.GRASS and g.terrain.tile(i, j) != Terrain.SAND:
							continue
						var wa = fi.water_at(q, Vector2.DOWN)
						if not wa.is_empty() and wa["kind"] == want and (best == Vector2.INF or q.distance_to(Vector2(mid.x, mid.z)) < best.distance_to(Vector2(mid.x, mid.z))):
							best = q
				if best == Vector2.INF:
					return
				fu.pos = best
				fu.lift = 0.0
				m.walk._do("cast")
				m.rig.focus(Vector3(fu.pos.x, 0, fu.pos.y), 4.2)
				var at: Vector2 = fi.line["at"]
				fu.node.rotation.y = g.agents.yaw(at - fu.pos)
				fu.anim = "angle"
				var id := ""
				for k: Dictionary in Finds.KINDS:
					if (k["at"] as Array).has(want) and (id == "" or int(k["rare"]) == 1):
						id = str(k["id"])
				if what == "catch":
					fi.line["id"] = id
					fi.line["size"] = int(Finds.kind(id)["size"][1]) - 3
					fi.line["phase"] = "bite"
					fi.line["pulls"] = 9
					m.walk._pull(fu)
					Chars.set_cue(fu.node, Vector3(0, 0, 1))
				else:
					fi.line["id"] = id
					fi.line["phase"] = "bite"
					fi.line["till"] = 1e9
					m.walk._acts_key = "-"
					Chars.set_cue(fu.node, Vector3(1, 0, 0))
			"flying", "sowing":   # the deeds played by hand (Play): the kite up among the flowers (--pick=<stick x>,<stick y> leads it), a round of congkak under way (--pick=<taps>)
				var id := "wau" if what == "flying" else "congkak"
				var pb := Review._game_place(g, id)
				var pu: Agents.Unit = null
				for u in g.agents.folk:
					if u.node.visible and m.walk.can_walk(u) and u.age == 1:
						pu = u
						break
				if pb == null or pu == null:
					return
				g.sky.raining = false
				g.sky.next_rain = 9999.0
				m.walk.open(pu)
				m.walk.walk()
				pu.pos = Vector2(pb.center().x + 0.2, pb.center().z + 0.75)
				pu.lift = 0.0
				pu.gy_till = -1.0
				g.agents._place(pu)
				m.walk.do_deed(pb, Deeds.of(id)[0])
				for k in 200:
					if m.walk.play != null:
						break
					m.walk._drive(pu, 0.05)
				if m.walk.play is PlayWau:
					var lead: String = m.arg("pick")
					if lead != "":
						m.walk.auto = Vector2(float(lead.get_slice(",", 0)), float(lead.get_slice(",", 1)))
						m.walk._joy_v = m.walk.auto
					for k in 120:
						m.rig.refresh()
						m.walk._drive(pu, 0.05)
				elif m.walk.play is PlayCongkak:
					var pc := m.walk.play as PlayCongkak
					for n in int(m.arg("pick", "2")):
						for k in 400:
							if pc.turn == 0 and pc.hand == 0:
								break
							m.walk._drive(pu, 0.05)
						for i: int in pc.open(0):
							if pc.good(i, 0) or i == pc.open(0)[-1]:
								pc.tap(i)
								break
					for k in 400:
						if pc.turn == 0 and pc.hand == 0:
							break
						m.walk._drive(pu, 0.05)
					if str(m.arg("pick")).ends_with("t"):   # --pick=<taps>t: on until seeds have been taken, then the other side in the middle of sowing
						var took := false
						for n in 40:
							if took or pc.done:
								break
							for i: int in pc.open(0):
								if pc.good(i, 0) or i == pc.open(0)[-1]:
									pc.tap(i)
									break
							for k in 400:
								took = took or pc._msg == "take"
								if (pc.turn == 0 and pc.hand == 0) or (took and pc.turn == 1 and pc.hand > 1):
									break
								m.walk._drive(pu, 0.05)
						pc._t = 999.0   # (held there for the picture)
			"help":   # walk mode: the player's villager lends a hand at a workplace (--pick=<building id>, the paddy field if none)
				var id: String = m.arg("pick") if m.arg("pick") != "" else "sawah"
				var hb := g.find(id)
				var hu: Agents.Unit = null
				for u in g.agents.folk:
					if u.work != hb and u.node.visible and m.walk.can_walk(u) and u.age == 1 and (hu == null or u.pos.distance_to(g.door(hb)) < hu.pos.distance_to(g.door(hb))):
						hu = u
				if hb != null and hu != null:
					m.walk.open(hu)
					m.walk.walk()
					hu.pos = g.door(hb)
					hu.lift = 0.0
					print("HELP near ", m.walk._near_work().id if m.walk._near_work() != null else "nothing")
					m.walk._do("work")
			"door":   # a family comes home at nightfall: up the steps, the door opened, in, and the door shut (--t=0.95: they come out)
				var house: Game.Bld = null
				var most := 0
				for hb2 in g.blds:
					if hb2.id == "rumah":
						var n := 0
						for u in g.agents.folk:
							if u.home == hb2:
								n += 1
						if n > most or (n == most and house != null and hb2.center().distance_to(g.find("istana").center()) < house.center().distance_to(g.find("istana").center())):
							most = n
							house = hb2
				if house != null:
					var out: bool = m.arg("pick") == "out"
					g.sky.t = 0.9 if out else 0.64
					g.sky.speed = 1.0 if out else 0.0
					var k := 0
					for u in g.agents.folk:
						if u.home == house:
							if out:
								u.state = "sleep"
								u.node.visible = false
								u.pos = g.door(house)
							else:
								g.agents._leave_place(u)
								u.state = "idle"
								u.node.visible = true
								u.lift = 0.0
								u.pos = g.door(house) + Vector2(0.5 * k - 0.4, 1.3 + 0.3 * k)
							k += 1
					if out:
						g.sky.t = D.WAKE_AT - 0.004
					print("DOOR house at ", house.i, ",", house.j, " lvl ", house.lvl, " variant ", house.variant, " with ", most, " people")
					m.rig.focus(house.center() + Vector3(0.4, 0, 0.6), float(m.arg("zoom")) if m.arg("zoom") != "" else 3.6)
			"gaze":   # the lights on the water at dusk, and a few of the kampung come down to the bank to look (Glimmer)
				g.sky.t = 0.58
				g.sky.speed = 1.0
				g.sky.raining = false
				g.sky.next_rain = 9999.0
				g.glim.paint()
				var at: Vector2 = g.glim.best()
				var near: Array = g.agents.folk.filter(func(u: Agents.Unit) -> bool: return u.node.visible and u.ill <= 0.0)
				near.sort_custom(func(x: Agents.Unit, y: Agents.Unit) -> bool: return x.pos.distance_to(at) < y.pos.distance_to(at))
				for u: Agents.Unit in near.slice(0, 6):
					u.state = "idle"
					u.work = null
					u.pos = at + Vector2(randf_range(-1.5, 1.5), randf_range(-1.5, 1.5)) - Glimmer.toward() * 2.0
					g.agents._to_water(u)
				m.rig.focus(Vector3(at.x + 1.2, 0, at.y + 1.2), float(m.arg("zoom")) if m.arg("zoom") != "" else 6.0)
			"flood", "evac", "evac2":   # hazard: the long rain at its highest (evac: with houses by the water, so the sampans
				# come out; evac2: and a fire watch at hand)
				var first: Game.Bld = null
				if what != "flood":
					first = low_houses(g, 3)
					if what == "evac2" and first != null:
						put_near(g, "bomba", Vector2i(first.i, first.j), int(m.arg("lvl")) if m.arg("lvl") != "" else 1)
				g.haz.begin(0, 1.0)
				g.haz.rained = Hazard.RISE_AFTER + 1.0
				g.haz.level = 0.97
				g.haz._show()
				g.haz._wet()
				var wet_b: Game.Bld = first
				for b in g.blds:
					if wet_b != null and wet_b.woe == "flood":
						break
					if b.woe == "flood" or (wet_b == null and b.silt > 0.0):
						wet_b = b
				if first != null:
					wet_b = first
				m.rig.focus(wet_b.center() if wet_b != null else Vector3(Terrain.river_x(30.0), 0, 30.0), float(m.arg("zoom")) if m.arg("zoom") != "" else 9.0)
			"fire", "fire2", "bomba":   # hazard: lightning has found a roof (fire2: with the fire watch at hand; bomba: only the watch)
				var roofs: Array[Game.Bld] = []
				for b in g.blds:
					if b.id == (m.arg("roof") if m.arg("roof") != "" else "rumah") and g.haz.can_burn(b):   # (--roof=menara: another kind of house)
						roofs.append(b)
				var heart := g.find("istana").center()
				roofs.sort_custom(func(x: Game.Bld, y: Game.Bld) -> bool: return x.center().distance_to(heart) < y.center().distance_to(heart))
				var roof: Game.Bld = roofs[mini(int(m.arg("pick")) if m.arg("pick") != "" else 0, roofs.size() - 1)] if not roofs.is_empty() else null   # --pick=N: the Nth from the palace
				var watch: Game.Bld = null
				if what != "fire" and roof != null:
					watch = put_near(g, "bomba", Vector2i(roof.i, roof.j), int(m.arg("lvl")) if m.arg("lvl") != "" else 1)
				if what == "bomba":
					m.rig.focus(watch.center() if watch != null else roof.center(), 5.0)
				elif roof != null:
					g.sky.raining = m.arg("dry") == ""   # (--dry=1: without the rain)
					g.sky.rain_left = 600.0
					g.sky.heavy = g.sky.raining and m.arg("heavy") != ""
					g.haz.strike(roof)
					if m.arg("bars") != "":   # --bars=1: with the film bars the camera brings along in play
						ui.letterbox(60.0)
					if m.arg("out") != "":   # --out=1: straight to the scorched roof
						g.haz.fires[0].left = 0.5
						g.res["kayu"] = 0.0
					m.rig.focus(roof.center(), float(m.arg("zoom")) if m.arg("zoom") != "" else 6.0)
			"tour":   # moments: sitting back
				ui.set_hidden(true)
				m.moments.start_tour()
			"quest":
				ui.quest_open = true
				ui._dirty = true
			"claim":
				g.quest_ok = true
				ui._dirty = true
			"offline":
				g.offline_gain = {"padi": 420, "kayu": 310, "emas": 96, "ikan": 75}
				ui.show_offline()
			"welcome":   # back after an afternoon away: the stores, and what happened meanwhile
				g.offline_gain = {"padi": 420, "kayu": 310, "emas": 96, "ikan": 75}
				g.story.away = 3.0 * 3600.0 + 25.0 * 60.0
				g.story.news = [["news_new", [2]], ["news_gift", [g.story.good_title("porcelain")]], ["news_tale", [Cards.title("kancil", L.lang)]]]
				ui.show_offline()
			"book", "book_cards", "book_goods", "book_miles":
				_story(g)
				ui.book.open(what.get_slice("_", 1) if what.contains("_") else "log")
			"life", "person":   # a villager's page / the card that a tap on somebody brings up, with what they say
				_story(g)
				var who: Agents.Unit = null
				for u in g.agents.folk:
					if u.node.visible and (who == null or (u.wed > 0 and who.wed == 0)):
						who = u
				if who != null:
					m.walk.open(who)
					if what == "life":
						ui.book.open_life(who)
			"name": ui.book.pick_name()
			"grow":   # checks: a child born here comes of age as the person it was born as, with its name and its mother
				var st = g.story
				var c := g.founder()
				st.wedding(c, "")
				var born: Array = [g.day - Events.GROWN, c]
				born.append_array(st.birth(c, ""))
				var before = g.agents.folk.size()
				g.pop_cap = maxi(g.pop_cap, g.pop + 1)
				var ok: bool = g.fest.events._join(born)
				var kid: Agents.Unit = null
				for u in g.agents.folk:
					if u.kid == int(born[4]) and u.kid != 0 and u.nm == int(born[3]) and u.fem == bool(born[2]):
						kid = u
				var mum = g.agents.by_pid(int(born[4]))
				print("GROW joined=%s folk %d -> %d child=%s since=%d mother=%s  | %s | %s" % [ok, before, g.agents.folk.size(), g.agents.name_of(kid) if kid != null else "-", kid.since if kid != null else -9,
					g.agents.name_of(mum) if mum != null else "-", st.text(st.log[-2]), st.text(st.log[-1])])
				if kid != null:
					ui.book.open_life(kid)
			"photo":
				ui.set_hidden(true)
				await ui.book.photo()
				print("PHOTO ", g.story.photos)
			"toasts":
				ui.toast(L.t("built", [L.t("b_rumah")]), 0)
				ui.toast(L.t("food_low"), 1)
				ui.toast(L.t("quest_done"), 2)
	if what == "paint":
		# slide a path over free ground, as a player would
		ui.start_place("jalan")
		await _rest(m)
		var before := g.count("jalan")
		var way: Dictionary = ui.lay.path(m.rig.ground_at(ui.lay.land().get_center()))
		if not way.is_empty():
			_pull(m, way["at"], way["to"])
		print("PAINT paths %d -> %d" % [before, g.count("jalan")])
	if what.begins_with("build:"):
		ui.build_cat = what.substr(6)
		ui.open_build()
	if what.begins_with("decor"):   # tools: a little garden of joined pieces round the view; "decor:<group>" opens that shelf
		decorate(m)
		if ":" in what:
			ui.build_cat = "decor"
			ui.build_grp = what.get_slice(":", 1)
			ui.open_build()
	if what.begins_with("look:"):   # tools: placing look:<id>:<variant>:<turns>
		ui.last_look[what.get_slice(":", 1)] = int(what.get_slice(":", 2))
		ui.start_place(what.get_slice(":", 1))
		for k in int(what.get_slice(":", 3)):
			ui.turn_ghost()
	if what == "ground":   # tools: moves and turns everything that can be, then looks whether the ground, the roads and the crews still agree
		decorate(m)
		var roads := g.count("jalan")
		var gate := g.find("pintu_gerbang")
		var over := g.under.size()
		var crews := {}
		for b in g.blds:
			crews[b.uid] = b.workers
		var moved := 0
		var turned := 0
		for b in g.blds.duplicate():
			if b.id == "istana":
				continue
			var t: Vector2i = ui._nearest_ok(b.id, b.i + 3, b.j + 2, b, b.turn)
			if g.can_place(b.id, t.x, t.y, b, b.turn) == "":
				g.move(b, t.x, t.y, b.turn)
				moved += 1
			for k in 3:
				if Game.can_turn(b.id) and g.turn(b):
					turned += 1
		var bad := 0
		var seen := {}
		for b in g.blds:
			for q in b.w() * b.d():
				var t := Vector2i(b.i + q % b.w(), b.j + q / b.w())
				if g.under.get(t) == b:
					continue
				if seen.has(t) or g.occ.get(t) != b:
					bad += 1
					print("GROUND wrong at ", t, " ", b.id)
				seen[t] = true
			if crews.get(b.uid, b.workers) != b.workers:
				print("GROUND crew of ", b.id, " was ", crews[b.uid], " is ", b.workers)
		for t: Vector2i in g.occ:
			if not seen.has(t):
				bad += 1
				print("GROUND ghost at ", t, " ", g.occ[t].id)
		if gate != null:
			g.demolish(gate)
		print("GROUND moved %d turned %d wrong %d, roads %d -> %d, gates over roads %d -> %d" % [moved, turned, bad, roads, g.count("jalan"), over, g.under.size()])
	if what in ["keep", "kept"]:   # tools: lays out decorations, turns, moves, orders and saves; "kept" (a new process, no --demo) prints what was loaded
		if what == "keep":
			decorate(m)
			for id: String in ["kedai", "tukang", "kandang", "rumah"]:
				var tb := g.find(id)
				if tb != null:
					print("TURN ", id, " ", g.turn(tb))
			for k in 3:
				g.orders.ask()
			g.set_peace(false)
			g.settled = true
			g.save_game()
		var ls: Array = []
		for b in g.blds:
			ls.append("%s %d %d,%d v%d t%d" % [b.id, b.lvl, b.i, b.j, b.variant, b.turn])
		for t: Vector2i in g.under:
			ls.append("under %s %s" % [str(t), g.under[t].id])
		ls.sort()
		print("KEPT n=%d peace=%s orders=%s beauty=%.1f hash=%d" % [ls.size(), g.peace, JSON.stringify(g.orders.to_save()), g.beauty, hash("\n".join(ls))])
		for q: String in ls:
			print("KEPT  ", q)
	if what.begins_with("turnall"):   # tools: every building that can be turned is turned (turnall:<times>); later prints who is at their post
		for b in g.blds.duplicate():
			var ok := 0
			for k in maxi(1, int(what.get_slice(":", 1))) if ":" in what else 1:
				ok += 1 if g.turn(b) else 0
			if ok == 0 and Game.can_turn(b.id):
				print("TURN no room for ", b.id)
		m.get_tree().create_timer(float(m.arg("settle", "60"))).timeout.connect(func() -> void:
			var solid_doors := 0
			for b in g.blds:
				var t = g.agents._tile(g.door(b))
				if g.grid.is_point_solid(t):
					solid_doors += 1
					print("TURN door shut: ", b.id, " ", b.turn)
				if b.slots > 0:
					var inside := 0
					for u in g.agents.folk:
						if u.work == b and u.state == "work" and Rect2(b.i, b.j, b.w(), b.d()).grow(0.7).has_point(u.pos):
							inside += 1
					print("TURN %s heading %d workers %d at post %d inside %d reason '%s'" % [b.id, b.turn, b.workers, b.active, inside, b.idle_reason])
			print("TURN doors shut: ", solid_doors))
	if what.begins_with("drag:"):   # tools: drag:<id> lays a row of it, as a finger would
		_drag(m, what.substr(5))
	if what.begins_with("turn:") and g.find(what.get_slice(":", 1)) == null:
		print("TURN there is no ", what.get_slice(":", 1))
	elif what.begins_with("turn:"):   # tools: turn:<id>:<times> turns a building where it stands, then its panel
		var tb := g.find(what.get_slice(":", 1))
		for k in int(what.get_slice(":", 2)):
			print("TURN ", what, " ", g.turn(tb), " at ", tb.i, ",", tb.j, " heading ", tb.turn, " door ", g.door(tb))
		m.rig.focus(tb.center())
		if what.get_slice_count(":") > 3:
			ui.open_info(tb)
	if what.begins_with("story:"):   # tools: the culture card of a building
		ui.open_info(g.find(what.substr(6)))
		ui.open_culture(g.find(what.substr(6)))
	if what == "tutplay":   # tools: does what each hint asks, one after the other, and prints how the hints go on
		ui.tutor = Tutor.new(ui, true)
		ui.tutor.step = 0
		var said := func(when: String) -> void:
			print("TUT %s: step %d '%s' on=%s saved=%d" % [when, ui.tutor.step, ui.tutor._key, ui.tutor.on, Prefs.tutor])
		var acts: Array = [["start", func() -> void: pass], ["build open", func() -> void: ui.open_build()], ["paddy chosen", func() -> void: ui.start_place("sawah")],
			["paddy placed", func() -> void: ui.confirm_place()], ["placing ended", func() -> void: ui.cancel_place()], ["reward taken", func() -> void: g.claim_quest()],
			["house built", func() -> void:
				ui.start_place("rumah")
				ui.confirm_place()
				ui.cancel_place()], ["field opened", func() -> void: ui.open_info(g.find("sawah"))], ["read a while", func() -> void: pass], ["closed", func() -> void: ui.close_sheet()],
			["path laid", func() -> void:
				ui.start_place("jalan")
				ui.confirm_place()
				ui.cancel_place()], ["faster", func() -> void: ui.speed_btn.pressed.emit()], ["villager", func() -> void: m.walk.open(g.agents.folk[0])], ["end", func() -> void: pass]]
		for e: Array in acts:
			(e[1] as Callable).call()
			await m.get_tree().create_timer(4.5, true, false, true).timeout
			said.call(e[0])
	if what.begins_with("tut:"):   # tools: one of the first guide's steps, by its number in Tutor.STEPS
		ui.tutor = Tutor.new(ui, true)
		ui.tutor.step = int(what.get_slice(":", 1))
		ui.tutor._rest = 0.0
		if what.get_slice_count(":") > 2:
			open(m, what.get_slice(":", 2) + (":" + what.get_slice(":", 3) if what.get_slice_count(":") > 3 else ""))
	if what.begins_with("card:"):   # the description card of a building
		ui.open_info(g.find(what.substr(5)))
		ui._info_card(g.find(what.substr(5)))
	if what.begins_with("toasts:"):   # "three": as many as may come at once in a town; "long": the longest hint there is; with "walk" as a villager, with "feast" on a feast day
		ui.notes.clear()
		if "slow" in what:   # for a film strip
			ui.notes.quick = 0.25
		if "feast" in what:
			g.day += maxi(0, int(g.fest.next_after(g.day)[1]))
		if "walk" in what:
			for u in g.agents.folk:
				if m.walk.can_walk(u) and u.age == 1 and u.node.visible:
					m.walk.open(u)
					m.walk.walk()
					break
		var hall := func() -> Vector3: return g.find("istana").center()
		if "long" in what:
			g.toast.emit(L.t("boats_hint"), 1)
		else:
			g.toast.emit(L.t("tale_new", [Cards.title("zheng_he", L.lang)]), 0)
			g.spot.emit("★ " + L.t("hm_chose", ["Munan", (Hayat.CHOICES[0]["opts"][0]["t"] as Array)[L.lang]]), 2, hall)
			g.spot.emit(L.t("hy_spot", ["Dara", (Hayat.CHOICES[0]["t"] as Array)[L.lang]]), 2, hall)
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

## tools: the view is at rest where it was going, and the bar has its place.
static func _rest(m: Node) -> void:
	await m.get_tree().process_frame
	await m.get_tree().process_frame
	if m.rig._has_goal:
		m.rig.target = m.rig._goal
		m.rig._has_goal = false
	m.rig.refresh()

## tools: a finger slides from here to there.
static func _pull(m: Node, a: Vector2, b: Vector2) -> void:
	for k in 14:
		var ev: InputEvent
		if k in [0, 13]:
			ev = InputEventMouseButton.new()
			ev.button_index = MOUSE_BUTTON_LEFT
			ev.pressed = k == 0
		else:
			ev = InputEventMouseMotion.new()
		ev.position = a.lerp(b, clampf(k / 12.0, 0.0, 1.0))
		m.ui._unhandled_input(ev)

## tools: a finger drags a row of six pieces.
static func _drag(m: Node, id: String) -> void:
	var ui: UI = m.ui
	ui.start_place(id)
	var before: int = m.game.count(id)
	var t0 := Vector2i(ui.placing["i"], ui.placing["j"])
	for k in 15:
		var ev: InputEvent
		if k in [0, 14]:
			ev = InputEventMouseButton.new()
			ev.button_index = MOUSE_BUTTON_LEFT
			ev.pressed = k == 0
		else:
			ev = InputEventMouseMotion.new()
		ev.position = m.rig.screen_of(Vector3(t0.x + 0.5 + clampf((k - 1) * 0.5, 0.0, 6.0), 0.0, t0.y + 0.5))
		ui._unhandled_input(ev)
	print("DRAG %s from %s: %d -> %d" % [id, str(t0), before, m.game.count(id)])

## tools: a fenced garden with a gate, a path, an archway over a road and one of every other piece, on free ground near the view.
static func decorate(m: Node) -> void:
	var g: Game = m.game
	var at := Vector2i(-1, -1)
	var bd := 1e9
	for j in range(1, Terrain.N - 9):
		for i in range(1, Terrain.N - 9):
			var ok := true
			for q in 81:
				ok = ok and g.can_place("pokok", i + q % 9, j + q / 9) == ""
			var d: float = Vector2(i + 4.5, j + 4.5).distance_to(Vector2(m.rig.target.x, m.rig.target.z))
			if ok and d < bd:
				bd = d
				at = Vector2i(i, j)
	if at.x < 0:
		print("DECOR no room")
		return
	var put_ := func(id: String, x: int, y: int, v := 0, t := 0) -> void:
		if g.can_place(id, at.x + x, at.y + y, null, t) == "":
			g.place(id, at.x + x, at.y + y, true, v, t)
	for k in 9:
		put_.call("pagar", k, 0, 0)
		put_.call("pagar", 0, k, 1)
		if k != 4:
			put_.call("pagar", k, 8, 3)
			put_.call("pagar", 8, k, 2)
	put_.call("gate", 4, 8, 1)
	for k in range(4, 8):
		put_.call("laluan", 4, k, 2)
	for k in range(4, 9):
		put_.call("jalan", k, 4)
	put_.call("pintu_gerbang", 7, 4, 1, 1)
	put_.call("taman_batu", 1, 1)
	put_.call("kereta_lembu", 3, 1, 0, 1)
	put_.call("perahu", 4, 1)
	var rest: Array = ["bunga", "pokok", "lampu", "bangku", "kolam", "pasu", "tugu_keris", "singa_batu", "kolam_rangoli", "wau", "unggun", "gerai", "tugu_kancil"]
	for y in [6, 3, 2, 7, 5]:
		for x in [1, 2, 3, 5, 6, 7]:
			if not rest.is_empty() and not g.occ.has(at + Vector2i(x, y)):
				put_.call(rest.pop_front(), x, y, (x + y) % 2)
	m.rig.target = Vector3(at.x + 4.5, 0, at.y + 4.5)
	m.rig._has_goal = false
	print("DECOR at %s pieces %d beauty %.1f fun %.2f" % [str(at), g.blds.size(), g.beauty, float(g.needs["fun"])])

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
	var cm: PackedStringArray = []
	for c: String in D.COMM:
		if int(g.comm.get(c, 0)) > 0:
			cm.append("%s:%d" % [c, int(g.comm[c])])
	var nd: PackedStringArray = []
	for n: String in D.NEEDS:
		nd.append("%s:%.2f" % [n, float(g.needs.get(n, 0.0))])
	var open_land := 0   # tiles still free to build on
	for j in Terrain.N:
		for i in Terrain.N:
			if g.terrain.buildable(i, j) and not g.occ.has(Vector2i(i, j)):
				open_land += 1
	var tail := " comm=%s happy=%d needs=%s harmony=%d sick=%d armed=%d/%d land=%d" % [",".join(cm), int(g.happy), ",".join(nd), g.harmony, g.sick, g.armed, g.troops, open_land]
	var none: PackedStringArray = []   # the kinds of building this kampung does not have (yet)
	for id: String in D.ORDER:
		if g.count(id) == 0 and not D.B[id].has("grp"):   # (the decorations are a matter of taste)
			none.append(id)
	tail += " unbuilt=%s" % ("-" if none.is_empty() else ",".join(none))
	if m.arg("where") != "":   # where everything stands, for aiming the camera
		var w: PackedStringArray = []
		for b in g.blds:
			if b.id != "jalan" and b.id != "rumah" and D.B[b.id]["cat"] != "decor":
				w.append("%s@%d,%d" % [b.id, b.i, b.j])
		print("WHERE ", " ".join(w))
		var e: PackedStringArray = []
		for b in g.blds:
			if g.agents.places(b) > 0:
				e.append("%s %d/%d (at post %d/%d)" % [b.id, g.agents.guests(b), g.agents.places(b), b.active, b.workers])
		var st := {}
		for u in g.agents.folk:
			st[u.state] = int(st.get(u.state, 0)) + 1
		print("PLACES t=%.3f  %s  states=%s" % [g.sky.t, ", ".join(e), str(st)])
		for u in g.agents.folk:
			if u.visit != null and u.visit.id == m.arg("where"):
				print("  guest %s %s place %d pos %.2f,%.2f (local %.2f,%.2f) path %d/%d timer %.1f got %s" % [u.comm, u.state, u.place, u.pos.x, u.pos.y, u.pos.x - u.visit.i, u.pos.y - u.visit.j, u.pi, u.path.size(), u.timer, u.got])
	if m.arg("rows") != "":   # the interface contract, as text
		print("TOWN ", g.town_rows())
		for b in g.blds:
			if b.id != "jalan" and (m.arg("rows") == "all" or b.id == m.arg("rows")):
				print("ROWS ", b.id, " lv", b.lvl, " status=", g.status_row(b), " info=", g.info_rows(b))
	return "day=%d pop=%d/%d idle=%d jobs=%d/%d at_post=%d homeless=%d troops=%d/%d quest=%d seri=%d blds=%d roads=%d cleared=%d folk=%d beasts=%d foes=%d food_days=%.1f stats=%s %s" % [g.day, g.pop, g.pop_cap, g.free_pop,
		jobs, slots, at_post, g.homeless, g.troops, g.troop_cap, g.quest, g.seri, g.blds.size(), g.count("jalan"), g.cleared.size(), g.agents.folk.size(), g.agents.beasts.size(), g.agents.foes.size(),
		g.food_days(), str(g.stats), " ".join(r)] + tail

# ---------- a simple auto-player, to check that the game can be played from the first hut to the last quest ----------

static var bot_t := 0.0
static var bot_log: PackedStringArray = []
static var bot_rr := 0
static var bot_goal := ""   # the building the current quest asks for
static var bot_q := -1
static var bot_since := 0.0
# Breathing room: every building gets a free tile all round where such a spot exists. The demo towns always ask for
# it; the bot only where land is plentiful (AIRY_LAND buildable tiles: more than any 32-tile map has), because on a
# small map the whole quest list only fits when the town is packed. `--airy=1` / `--airy=0` force it for a check.
const AIRY_LAND := 700
static var airy := false
static var bot_ready := false

## The free site nearest to a point (by default the palace front; lumber camps look for the nearest trees).
static func spot(g: Game, id: String, near := Vector2(-1, -1)) -> Vector2i:
	# with room to spare: a free tile all round the building (a lane or a strip of garden between neighbours)
	if airy:
		var s := _spot(g, id, near, -1)
		if s.x >= 0:
			return s
	# otherwise by the town plan (rows, lanes and streets), then without the streets, then anywhere it fits
	for tight in 3:
		var s := _spot(g, id, near, tight)
		if s.x >= 0:
			return s
	return Vector2i(-1, -1)

static func _spot(g: Game, id: String, near: Vector2, tight: int) -> Vector2i:
	if plots.has(id) and not planning and g.can_place(id, plots[id].x, plots[id].y) == "":
		return plots[id]   # the plot kept for it
	var ist := g.find("istana")
	var sz := D.size(id)
	var best := Vector2i(-1, -1)
	var bd := 99999.0
	var margin := 0 if (D.B[id]["cat"] == "decor" or id == "jalan" or D.B[id].get("ore", false) or tight == 2) else (gap if tight < 0 else 1)
	var grid: bool = margin > 0 and tight >= 0 and not D.B[id].get("water", false) and not D.B[id].get("ore", false) and not D.B[id].get("fell", false)
	var home := Vector2(ist.i + 2, ist.j + 4)
	if near.x < 0.0:
		near = home
		if D.B[id].get("fell", false):
			near = nearest_wood(g, home)
	# Land is short, so the town is packed: buildings side by side in rows, a lane before and behind every row, and
	# a street left open every seventh column so that people can get from lane to lane.
	for j in Terrain.N:
		for i in Terrain.N:
			if g.can_place(id, i, j) != "":
				continue
			if not D.B[id].get("sea", false) and j + sz.y > int(Terrain.SEA_Z) - 4 and g.count("pelabuhan") == 0:
				continue   # keep the beach free for the harbour
			if grid and tight == 0 and (i % 7 == 0 or i % 7 + sz.x > 7):
				continue
			var clear := true
			for dj in range(-margin, sz.y + margin):
				for di in range(0 if grid else -margin, sz.x + (0 if grid else margin)):
					var t := Vector2i(i + di, j + dj)
					var o: Game.Bld = g.occ.get(t, null)
					if (o != null and o.id != "jalan") or (held.has(t) and held[t] != id and not D.B[id].get("fell", false)):   # (a lumber camp goes where the trees are; the plots make way)
						clear = false
					if planning and o != null and di >= 0 and di < sz.x and dj >= 0 and dj < sz.y:
						clear = false   # a plot is not marked out over a path either
			if not clear:
				continue
			var d := Vector2(i + sz.x * 0.5, j + sz.y * 0.5).distance_to(near) + 0.15 * Vector2(i + sz.x * 0.5, j + sz.y * 0.5).distance_to(home)
			if planning:   # the plots lie in a ring round the palace, leaving the ground next to it for the first farms and houses
				d = absf(Vector2(i + sz.x * 0.5, j + sz.y * 0.5).distance_to(home) - 6.0)
			if d < bd:
				bd = d
				best = Vector2i(i, j)
	return best

## The standing trees with the shortest walk to a store: a careful player puts the lumber camp there.
static func nearest_wood(g: Game, home: Vector2) -> Vector2:
	var doors: Array[Vector2] = []
	for b in g.blds:
		if D.is_store(b.id):
			doors.append(g.door(b))
	var all: Array = []
	for j in Terrain.N:
		for i in Terrain.N:
			var st := g.tree_stand(Vector2i(i, j), 0) if g.is_tree(i, j) else Vector2i(-1, -1)
			if st.x >= 0:
				var c := Vector2(st.x + 0.5, st.y + 0.5)
				var d := 99999.0
				for q in doors:
					d = minf(d, c.distance_to(q))
				all.append([d, c])
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var best := home
	var bt := 99999.0
	# The straight line picks thirty, each from another stand of trees (the nearest thirty may all be on the far
	# bank of a river); the walk decides between them.
	var picked: Array[Vector2] = []
	for e: Array in all:
		var c: Vector2 = e[1]
		var fresh := true
		for q in picked:
			if q.distance_squared_to(c) < 16.0:
				fresh = false
				break
		if not fresh:
			continue
		picked.append(c)
		for q in doors:
			var t := g.path_time(c, q)
			if t < bt:
				bt = t
				best = c
		if picked.size() >= 30:
			break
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
		if held.has(t):
			continue
		if g.can_place("jalan", t.x, t.y) == "" and (free or g.can_build("jalan") == ""):
			g.place("jalan", t.x, t.y, free)
			n += 1
	return n

## True while the larder is too bare for newcomers to move into the beds that stand empty (Game: a newcomer needs
## half a day of food in the stores). Until it fills, more hands grow food and nothing that eats rice is opened.
static func lean(g: Game) -> bool:
	return g.pop < g.pop_cap and g.food() < 1.25 * maxf(15.0, g.pop * D.EAT * g.rule("eat") * D.GROW_FOOD_DAYS * DaySky.DAY_LEN / 60.0)

## Deploy the villagers the way a careful player would: enough hands on food to feed everyone with a margin,
## then woodcutters, miners when tin is wanted, the spice garden and the shop, and whoever is left back on food.
static func plan_jobs(g: Game, goal: Dictionary) -> void:
	var avail := maxi(0, g.pop - g.troops)
	var give := {}
	var est := {"sawah": 15.0, "pemburu": 11.0, "jeti": 11.0, "kandang": 10.0}   # food a day-and-night per worker
	var need := g.pop * D.EAT * g.rule("eat") * 1.35 + 3.0
	if g.food() > g.cap * 2.2:
		need *= 0.5   # the stores are nearly full
	elif lean(g):
		need *= 1.6   # the larder is bare, and beds stand empty for it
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
	if goal.has("padi") and float(g.res["padi"]) < float(goal["padi"]) + 40.0:
		rest.erase("sawah")
		rest.push_front("sawah")   # rice for the goal: the paddies come first (the warung and the brewer use rice too)
	if lean(g):   # a bare larder keeps newcomers away: whoever is left over grows food before anything else
		for id: String in ["kandang", "jeti", "sawah"]:
			rest.erase(id)
			rest.push_front(id)
	var saving := goal.has("rempah") and float(g.res["rempah"]) < float(goal["rempah"])   # spice for the goal: the shop that uses it up waits
	if saving:
		rest.erase("kedai")
		rest.erase("kebun")
		rest.push_front("kebun")
	# one pair of hands first at each of the shops and services, so that every one of them is open
	var first := ["balak", "perigi", "ladang", "warung", "tabib", "sekolah", "lombong", "tukang", "kebun", "sinseh", "lihing", "hospital", "pasar", "kedai", "chetti", "kedai_tuak"]
	if saving:
		first.erase("kedai")
		first.erase("sinseh")
	first.append_array(FIRST_WOOD)   # (they stand only in one's own kampung)
	first.append_array(FIRST_CLOTH)
	first.append_array(FIRST_METAL)
	first.append_array(FIRST_ARMOUR)
	first.append_array(FIRST_STALL)
	for id: String in first:
		for b in g.blds:
			if id == "perigi" and (float(g.res["air"]) >= 100.0 or g.count("warung") + g.count("lihing") + g.count("sinseh") + g.count("tukang") + g.count("kedai") == 0):
				continue   # tavern: nobody needs the water just now
			if b.id == id and avail > 0 and int(give.get(b, 0)) < mini(1, b.slots):
				give[b] = 1
				avail -= 1
	# then full crews where the quest is won, and (in a town) where the people are looked after: half a crew serves half as many
	var care: Array[String] = []
	if g.quest_id() == "q_meal":
		care.append("warung")
	elif g.quest_id() == "q_keris":
		care.append_array(["tukang", "lombong"])
	if g.pop >= 45:
		care.append_array(["hospital", "sekolah", "tabib", "warung", "sinseh"])
	care.append_array(rest)
	rest = care
	rest.append_array(["warung", "ladang", "tukang", "sekolah", "hospital", "pasar", "tabib", "sinseh", "lihing", "chetti"])
	rest.append_array(FIRST_WOOD)
	rest.append_array(FIRST_CLOTH)
	rest.append_array(FIRST_METAL)
	rest.append_array(FIRST_ARMOUR)
	rest.append_array(FIRST_STALL)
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
			if g.assign(b, 1) != "":
				break   # (a brewery where nobody drinks takes no hands: they stay free for the next)

static var log_next := 0.0
static var bot_us := 0   # microseconds the bot itself has taken

## True when a sale leaves the spice, tin and wood that the next palace will ask for.
static func spare_later(g: Game, ist: Game.Bld, give: Dictionary) -> bool:
	var next: Dictionary = D.cost("istana", ist.lvl)
	for k: String in give:
		if next.has(k) and float(g.res[k]) - float(give[k]) < float(next[k]):
			return false
	return true

## One line of figures about the kampung: where the quests stand, people, stores, hands, and what the wood went into.
static func figures(g: Game) -> String:
	var hands := {}
	var wood := {}
	var need := 0
	for b in g.blds:
		if b.workers > 0:
			hands[b.id] = int(hands.get(b.id, 0)) + b.workers
		for l in b.lvl:
			if b.id != "istana" or l > 0:
				var k := int(D.cost(b.id, l).get("kayu", 0))
				wood[b.id] = int(wood.get(b.id, 0)) + k
				need += k
	var st: PackedStringArray = []
	for r: String in D.RES:
		st.append("%s=%d" % [r, int(g.res[r])])
	var today := {"kayu": 0.0, "food": 0.0}   # brought in since dawn
	for b in g.blds:
		if b.id == "balak":
			today["kayu"] += b.del_day
		elif b.id == "pemburu" or g.out_res(b) in D.FOOD:
			today["food"] += b.del_day
	st.append("got_wood=%d got_food=%d" % [int(today["kayu"]), int(today["food"])])
	return "LOG wall=%d bot=%d t=%d day=%d q=%d pop=%d/%d idle=%d happy=%d ist=%d sick=%d cap=%d blds=%d food=%d %s wood_in=%d wood=%s hands=%s needs=%s" % [Time.get_ticks_msec() / 1000, bot_us / 1000000, int(bot_t), g.day, g.quest, g.pop, g.pop_cap, g.free_pop, int(g.happy),
		g.istana_lvl(), g.sick, g.cap, g.blds.size(), int(g.food()), " ".join(st), need + int(g.res["kayu"]), str(wood).replace(" ", ""), str(hands).replace(" ", ""), str(g.needs).replace(" ", "")]

## Raise happiness the way a player would: look at the lowest need and build, staff or upgrade what answers it.
static func cheer(g: Game) -> void:
	var order: Array = D.NEEDS.duplicate()
	order.sort_custom(func(a: String, b: String) -> bool: return float(g.needs.get(a, 0.0)) < float(g.needs.get(b, 0.0)))
	var faiths: Array[String] = []
	for c: String in D.COMM:
		if int(g.comm.get(c, 0)) > 0:
			faiths.append(D.COMM_INFO[c]["faith"])
	faiths.append("kubur")
	var answer := {"food": ["ladang", "warung", "kandang", "jeti"], "health": ["tabib", "hospital", "sinseh"], "faith": faiths, "learn": ["sekolah"],
		"fun": ["balai", "pasar", "warung", "lihing", "kedai_tuak", "taman"], "safety": ["gelanggang", "tukang", "menara"]}
	for n: String in order:
		if float(g.needs.get(n, 0.0)) > 0.9:
			break
		for id: String in answer[n]:   # one of each, then better ones, then more of them
			if g.count(id) == 0 and try_build(g, id):
				return
		for b in g.blds:
			if b.id in answer[n] and g.upgrade_reason(b) == "":
				g.upgrade(b)
				return
		for id: String in answer[n]:
			if id != "ladang" and g.count(id) < 3 and try_build(g, id):
				return
		if n == "safety" and g.troops < g.troop_cap:
			g.train()
			return

# The buildings the second chapter asks for. The map is small and soon full, so the bot does what a careful player
# does: it marks out a plot for each of them on the first day and builds nothing else there (paths included).
# (The first chapter's own one-of-a-kind buildings are in the list too, so that the second chapter's plots do not crowd them out.)
const KEEP_ROOM := ["balai", "gelanggang", "pasar", "hospital", "masjid", "tokong", "kuil", "kaamatan", "gawai", "kebun", "kedai", "sekolah",
	"gudang", "ladang", "warung", "tabib", "tukang", "lihing", "rumah_panjang", "sinseh", "chetti", "kubur", "kubur_cina"]
# The plots of KEEP_LATER may be taken by the FIRST_NEEDS when they find no other ground (farms and houses come
# first on a small map); the plots of the rest only by the building the current quest asks for.
const KEEP_LATER := ["hospital", "lihing", "rumah_panjang", "sinseh", "chetti", "kubur", "kubur_cina"]
const FIRST_NEEDS := ["sawah", "rumah", "jeti", "kandang", "pemburu", "balak", "kebun", "lombong", "kedai", "gudang", "pelabuhan", "gelanggang"]
static var plots := {}      # building id -> the tile kept for it
static var held := {}       # tile -> the building id it is kept for
static var planning := false
static var plan_t := -100.0

static func _unhold(id: String) -> void:
	plots.erase(id)
	for t: Vector2i in held.keys():
		if held[t] == id:
			held.erase(t)

## Mark out (or mark out again, if something got in the way) a plot for every building in KEEP_ROOM not yet built.
static func plan(g: Game) -> void:
	for id: String in KEEP_ROOM:
		if g.count(id) > 0:
			_unhold(id)
			continue
		if plots.has(id) and g.can_place(id, plots[id].x, plots[id].y) == "":
			continue
		_unhold(id)
		planning = true
		var s := spot(g, id)
		planning = false
		if s.x < 0:
			continue
		plots[id] = s
		var sz := D.size(id)
		for dj in sz.y:
			for di in sz.x:
				held[Vector2i(s.x + di, s.y + dj)] = id

## Review: a building set down, finished and staffed, on the free ground nearest to a tile.
## Houses on ground the flood will cover (review and checks). Returns the first of them.
static func low_houses(g: Game, n: int) -> Game.Bld:
	var lows = g.haz._lows()
	var first: Game.Bld = null
	var got := 0
	for j in range(2, Terrain.N - 2, 2):
		for i in range(2, Terrain.N - 2, 2):
			var low: float = lows[j * Terrain.N + i]
			if got < n and low > 0.4 and low < 1.3 and g.can_place("rumah", i, j) == "" and (first == null or Vector2(i - first.i, j - first.j).length() < 9.0):
				var h := g.place("rumah", i, j, true)
				if h != null:
					got += 1
					first = h if first == null else first
	g.recompute()
	return first

static func put_near(g: Game, id: String, at: Vector2i, lvl := 1) -> Game.Bld:
	var best := Vector2i(-1, -1)
	var bd := 1e9
	for j in Terrain.N:
		for i in Terrain.N:
			var d := Vector2(i - at.x, j - at.y).length()
			if d < bd and d > 2.5 and g.can_place(id, i, j) == "":
				bd = d
				best = Vector2i(i, j)
	if best.x < 0:
		return null
	var b := g.place(id, best.x, best.y, true)
	if b != null:
		if lvl > 1:
			b.lvl = lvl
			g._make_node(b)
		g.recompute()
		b.workers = mini(1, b.slots)
	return b

## The workshops of the product chains that the auto-player builds and staffs in its own kampung, and the timber it
## wants in the stores before it starts on a charcoal mound (the shed it builds as soon as it may).
## (They are not part of the ready-made towns of --demo: four more pairs of hands there are four more villagers, and
## every check that looks for somebody in particular in that town would meet other people.)
const FIRST_WOOD: Array[String] = ["bangsal", "busut"]
const FIRST_CLOTH: Array[String] = ["pondok_serat", "tenun", "celup"]   # (in this order: each works with what the one before it makes)
const FIRST_METAL: Array[String] = ["relau"]   # (after the mound: it burns charcoal)
const FIRST_ARMOUR: Array[String] = ["zirah"]   # (last: it needs tin, cloth and beams, and warriors to wear what it makes)
const FIRST_STALL: Array[String] = ["gerai_kain"]   # (after the loom: somebody has to sell what it makes)
const WOOD_SPARE := 150.0

static func try_build(g: Game, id: String, near := Vector2(-1, -1)) -> bool:
	if g.works.pending(id) > 0:
		return true   # site: one is on its way
	if g.can_build(id) != "":
		return false
	var s := spot(g, id, near)
	if s.x < 0 and not planning and (id == bot_goal or id in FIRST_NEEDS):
		# nowhere left: it takes a plot kept for something that can wait
		var sz := D.size(id)
		var from: Array = KEEP_LATER.duplicate()
		from.reverse()
		if id == bot_goal:
			from.append_array(plots.keys())
		for other: String in from:
			if other != id and plots.has(other) and D.size(other).x >= sz.x and D.size(other).y >= sz.y and g.can_place(id, plots[other].x, plots[other].y) == "":
				s = plots[other]
				_unhold(other)
				break
	if s.x < 0:
		return false
	g.place(id, s.x, s.y)
	return true

static var mark_t := 0.0
## Marks the n tiles of jungle nearest the palace for clearing, as a player short of room would.
static func more_land(g: Game, n: int) -> void:
	var ist := g.find("istana")
	var c := Vector2(ist.i + 2.0, ist.j + 3.0)
	var cand: Array = []
	var camps: Array = []
	for b in g.blds:
		if D.B[b.id].get("fell", false):
			camps.append(Vector2(b.i + 1.0, b.j + 1.0))
	for j in Terrain.N:
		for i in Terrain.N:
			if not g.terrain.can_open(i, j) or g.marked.has(Vector2i(i, j)):
				continue
			for at: Vector2 in camps:   # where the woodcutters are at hand
				if at.distance_to(Vector2(i + 0.5, j + 0.5)) < D.CHOP_RANGE:
					cand.append(Vector2i(i, j))
					break
	cand.sort_custom(func(p: Vector2i, q: Vector2i) -> bool: return Vector2(p.x + 0.5, p.y + 0.5).distance_squared_to(c) < Vector2(q.x + 0.5, q.y + 0.5).distance_squared_to(c))
	for t: Vector2i in cand.slice(0, n):
		g.mark_land(t)
static var _boat_day := -1

static func bot(m: Node, dt: float) -> void:
	var g: Game = m.game
	bot_t += dt
	if not bot_ready:
		bot_ready = true
		var land := 0
		for j in Terrain.N:
			for i in Terrain.N:
				if g.terrain.buildable(i, j):
					land += 1
		if m.arg("t") == "":
			g.sky.t = 0.06   # a new kampung begins in the morning, as it does for a player (Game.reset_game)
		airy = land >= AIRY_LAND if m.arg("airy") == "" else m.arg("airy") == "1"
	if m.arg("log") != "" and bot_t >= log_next:   # --log=<secs>: a line of figures every so often, for comparing settings
		var dry := 0   # tavern: shops with hands but without water, out of all of them that are open
		var shops := 0
		var hands := 0
		for b in g.blds:
			if b.id == "perigi":
				hands += b.workers
			if b.workers > 0 and D.B[b.id].get("in", {}).has("air"):
				shops += 1
				if "air" in g.missing(b):
					dry += 1
		print("  water %d  wells %d  drawers %d  shops %d  dry %d" % [int(g.res["air"]), g.count("perigi"), hands, shops, dry])
		log_next += float(m.arg("log"))
		print(figures(g))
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
	if Terrain.wild_on and bot_t - mark_t > 30.0 and g.count("balak") > 0 and g.marked.size() < 8:
		mark_t = bot_t
		more_land(g, 14)   # a player in the jungle keeps a little land being cleared ahead of the building
	var q := g.quest_id()
	if q == "q_buka" and g.count("balak") > 0 and g.marked.is_empty() and bot_t - mark_t > 5.0:   # the task of clearing a first piece of land
		mark_t = bot_t
		more_land(g, 3)
	var kind: String = (g.tasks()[g.quest] as Array)[1] if q != "" else ""
	var argq = (g.tasks()[g.quest] as Array)[2] if q != "" else ""
	bot_goal = argq if kind == "build" else ""
	if bot_t - plan_t > 20.0:
		plan_t = bot_t
		plan(g)
	if g.quest != bot_q:
		if g.run != null and g.quest > 0:   # a short run pays its tasks by itself: note when each was passed
			print("%5ds  day %d  task %d/%d %s  pop %d  emas %d" % [int(g.run.t), g.day, g.quest, g.tasks().size(), str((g.tasks()[g.quest - 1] as Array).slice(1, 4)), g.pop, int(g.res["emas"])])
		bot_q = g.quest
		bot_since = bot_t
	elif bot_t - bot_since > (150.0 if g.run != null else 300.0) and int(bot_t) % (150 if g.run != null else 300) < 2 and q != "":
		var why := ""
		if kind == "faith":
			for c: String in D.COMM:
				var f: String = D.COMM_INFO[c]["faith"]
				if g.count(f) == 0:
					why += " %s:%s/%s" % [f, g.can_build(f), str(spot(g, f))]
		if kind == "troops":
			var gel := g.find("gelanggang")
			why += " cap %d cost %s timah %d keris %d gel %s" % [g.troop_cap, str(g.train_cost()), int(g.res["timah"]), int(g.res["keris"]), "-" if gel == null else g.upgrade_reason(gel)]
		if kind == "happy":
			why += " needs %s" % str(g.needs)
		if kind == "istana":
			var sw := 0
			for b in g.blds:
				if b.id == "sawah":
					sw += b.workers
			why += " cost %s padi %d kayu %d emas %d sawah %d (%d hands) food_net %.1f" % [str(D.cost("istana", g.istana_lvl())), int(g.res["padi"]), int(g.res["kayu"]), int(g.res["emas"]), g.count("sawah"), sw, g.food_net()]
		var hands := {}
		for b in g.blds:
			if b.workers > 0:
				hands[b.id] = int(hands.get(b.id, 0)) + b.workers
		why += " | food %d (net %.1f a day%s) kayu %d emas %d hands %s" % [int(g.food()), g.food_net(), ", lean" if lean(g) else "", int(g.res["kayu"]), int(g.res["emas"]), str(hands)]
		print("  bot: %ds on %s %s  pop %d/%d free %d happy %d%s" % [int(bot_t - bot_since), q, str(g.quest_progress()), g.pop, g.pop_cap, g.free_pop, int(g.happy), why])
	# what the current goal costs: nothing else may dip into it
	var ist := g.find("istana")
	var goal := {}
	if kind == "istana" and g.works.busy(ist):
		pass   # site: paid for, and on its way
	elif kind == "istana":
		goal = D.cost("istana", ist.lvl)
	elif kind == "build" and g.count(argq) == 0:
		goal = D.cost(argq, 0)
	elif kind == "troops" and g.find("gelanggang") != null:   # a bigger guard: the training ground's next level, or the next warrior
		goal = D.cost("gelanggang", g.find("gelanggang").lvl) if g.troops >= g.troop_cap and g.find("gelanggang").lvl < 3 else g.train_cost()
	elif kind == "faith":
		for c: String in D.COMM:
			var f: String = D.COMM_INFO[c]["faith"]
			if g.count(f) == 0 and (goal.is_empty() or c == g.founder()):
				goal = D.cost(f, 0)
	elif kind == "have":   # so much in the stores: it is saved, not spent
		goal = {argq: float((g.tasks()[g.quest] as Array)[3])}
	elif kind == "stat" and argq == "upgrades":   # the cheapest thing that can be made better
		for b in g.blds:
			if b.id != "istana" and b.lvl < mini(ist.lvl, D.max_lvl(b.id)) and (goal.is_empty() or float(D.cost(b.id, b.lvl).get("kayu", 0)) < float(goal.get("kayu", 0))):
				goal = D.cost(b.id, b.lvl)
	# a goal that does not fit in the stores yet means: more granaries first
	var short := false
	for k: String in goal:
		if k != "emas" and float(goal[k]) > g.cap:
			short = true
	# tin for the goal has to be dug: make sure a mine is working on it
	if goal.has("timah") and float(g.res["timah"]) < float(goal["timah"]):
		if not try_build(g, "lombong") and g.count("lombong") == 0 and g.can_build("lombong") == L.t("not_enough"):
			goal = D.cost("lombong", 0)   # (and nothing else may spend what the mine will cost)
	if short:
		goal = D.cost("gudang", 0) if g.count("gudang") < D.limit("gudang", ist.lvl) else {}   # (and save up for it)
		if not try_build(g, "gudang"):
			for b in g.blds:
				if b.id == "gudang" and b.lvl < mini(ist.lvl, D.MAX_LVL):
					if g.upgrade_reason(b) == "":
						g.upgrade(b)
					elif goal.is_empty():
						goal = D.cost("gudang", b.lvl)
					break
	# spice for the goal: a second and third garden, and bigger ones, are worth their wood
	elif goal.has("rempah") and float(g.res["rempah"]) < float(goal["rempah"]):
		if g.count("kebun") >= (3 if float(goal["rempah"]) > 300.0 else 2) or not try_build(g, "kebun"):
			for b in g.blds:
				if b.id == "kebun" and g.upgrade_reason(b) == "":
					g.upgrade(b)
					break
	var spare := func(c: Dictionary) -> bool:
		for k: String in c:   # (a few logs always stay in the stores for the smith)
			if float(g.res[k]) < float(c[k]) + float(goal.get(k, 0)) + (40.0 if k == "kayu" and ist.lvl >= 4 else 0.0):
				return false
		return true
	# deploy the villagers
	var hungry_soon := g.food_net() < g.pop * D.EAT * g.rule("eat") * 0.25 + 2.0   # less than a quarter to spare
	plan_jobs(g, goal)
	# boats: in a land of many rivers, a pair of landings to the next piece of land whenever there are logs to spare
	if Terrain.boats() and g.day != _boat_day and float(g.res["kayu"]) > 140.0 and g.works.pending("pangkalan") == 0:
		_boat_day = g.day
		landings(g, D.limit("pangkalan", ist.lvl), false)
	# keep everyone fed and housed
	var bare := lean(g)
	if bare and not hungry_soon:   # every field and boat has its full crew, and still the larder does not fill: one more field
		hungry_soon = true
		for b in g.blds:
			if b.id in ["sawah", "jeti", "kandang"] and b.workers < b.slots:
				hungry_soon = false
				break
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
		var camp := g.find("balak")
		if camp != null and camp.trip > 7.0 and camp.tree.x >= 0:   # wood first: everything is built of it
			var st := g.tree_stand(camp.tree, 0)
			if try_build(g, "gudang", Vector2(st.x + 0.5, st.y + 0.5)):
				return
		for b in g.blds:
			if b.workers > 0 and g.out_res(b) != "" and g.out_res(b) != "emas" and g.haul_eff(b) < 0.72 and (worst == null or g.haul_eff(b) < g.haul_eff(worst)):
				worst = b
		if worst != null:
			try_build(g, "gudang", Vector2(worst.i + 1.0, worst.j + 1.0))
	# paths from the work sites to their drop-off, a few tiles at a time
	if spare.call({"kayu": 30 if ist.lvl >= 3 else 70}) and g.can_build("jalan") == "":
		var sites: Array[Game.Bld] = []
		for b in g.blds:
			if b.drop != null and b.workers > 0:
				sites.append(b)
		if not sites.is_empty():
			bot_rr = (bot_rr + 1) % sites.size()
			var b := sites[bot_rr]
			lay_road(g, g.door(b), g.door(b.drop), 4)
	if ist.lvl >= 3 and spare.call({"emas": 600, "kayu": 400}):   # better paths only when wood is no longer short
		g.upgrade_roads(1)
	if ist.lvl >= 4 and spare.call({"emas": 1500, "kayu": 700}):
		g.upgrade_roads(2)
	var pop_goal := int((D.ISTANA[mini(ist.lvl + 1, 5)] as Dictionary).get("pop", 0)) + 6
	var beds = g.pop_cap + g.works.beds()   # site
	var hamlet := int(m.arg("hamlet", "999"))   # --hamlet=20: no more houses once there are this many beds (checks on a small village)
	if g.pop >= beds - 1 and beds < hamlet and (g.pop < pop_goal or (g.free_pop == 0 and g.pop < 70)) and (g.pop < pop_goal or spare.call(D.cost("rumah", 0))):   # (homes for the next palace's people are part of the goal)
		if not try_build(g, "rumah") and g.pop < pop_goal:   # no room for another house: a bigger one
			for b in g.blds:
				if b.id == "rumah" and g.upgrade_reason(b) == "":
					g.upgrade(b)
					break
	if g.free_pop >= 2:
		var caps := {"balak": 3, "sawah": 3, "kebun": 2, "jeti": 2, "kedai": 2, "kandang": 2, "lombong": 2}
		for id: String in caps:
			if g.count(id) < int(caps[id]) and (id == "balak" or spare.call(D.cost(id, 0))) and try_build(g, id):
				break
	# the life of the town: one of each of the newer buildings when goods and hands can be spared
	var c2 := kind in ["sig", "comm", "faith", "happy"] or q in ["q_ladang", "q_meal", "q_tabib", "q_sekolah", "q_keris", "q_balai", "q_pasar"] or q in ["q_fest", ""]
	# (the big ones as soon as they can be had, while there is still a stretch of open ground for them)
	var wish: Array[String] = ["balai", "ladang", "warung", "tabib", D.COMM_INFO[g.founder()]["faith"], "sekolah", "pasar", "hospital", "tukang", "lihing"]
	if c2:
		wish.append_array(["sinseh", "kubur", "chetti", "kubur_cina", "menara", "bomba", "taman", "perigi", "pelita", "kelapa"])
		if g.count("gawai") > 0 or int(g.comm.get("iban", 0)) > 0:
			wish.append("rumah_panjang")   # (a longhouse once the Iban are welcome: its beds are how they come to a full kampung)
		for c: String in D.COMM:
			if int(g.comm.get(c, 0)) > 0:
				wish.append(D.COMM_INFO[c]["faith"])
	if float(g.res["air"]) < 12.0 and (g.count("perigi") == 0 or g.thirsty() > 5):   # tavern: water for the shops
		try_build(g, "perigi")
	if c2 and g.count("lihing") > 0 and g.hosts() >= 4:
		wish.append("kedai_tuak")
	if c2 and g.run == null:   # somewhere to play, last of all (not in a short run, whose goods are counted)
		wish.append_array(["sepak_raga", "padang"])
	if g.run == null:   # the workshops of the wood chain (never in a short run): the shed as soon as it may stand, since
		wish.push_front("bangsal")   # a beam does the work of two logs; the mound once timber can be spared for it
		if float(g.res["kayu"]) >= WOOD_SPARE:
			wish.append("busut")
		if g.count("bangsal") > 0:   # then the cloth chain, one after another: fibre, the loom, the dye jars (each when its price can be spared)
			for id: String in FIRST_CLOTH:
				if g.count(id) == 0:
					wish.append(id)
					break
		if g.count("busut") > 0 and g.count("lombong") > 0:   # the metal chain: a Smelting House once there is a mine to send ore and a mound to fire it
			wish.append_array(FIRST_METAL)
		if g.troops > 0 and g.count("tenun") > 0 and g.count("bangsal") > 0 and g.count("lombong") > 0:   # hide armour once there are warriors, and cloth, beams and tin for it
			wish.append_array(FIRST_ARMOUR)
		if g.count("tenun") > 0:   # the cloth stall, where what is woven is worn
			wish.append_array(FIRST_STALL)
		if float(g.res["kayu"]) >= WOOD_SPARE:
			g.moving.bot_landing()   # ... and a Log Landing on the river, where a camp's walk is long (Moving)
	if g.pop >= 12 and not hungry_soon and not bare:
		for id: String in wish:
			# (in the second chapter a new shop need not wait for idle hands: plan_jobs gives every shop its first pair)
			if id == "perigi" and g.find("sawah") != null:   # a well waters the fields beside it
				var fd := g.find("sawah")
				if g.count(id) == 0 and spare.call(D.cost(id, 0)) and try_build(g, id, Vector2(fd.i + 1.5, fd.j + 1.5)):
					break
			if g.count(id) == 0 and (D.slots(id, 1) == 0 or g.free_pop >= 1 or c2) and spare.call(D.cost(id, 0)) and try_build(g, id):
				break
	match kind:
		"sig":
			for id: String in ["warung", "lihing", "tukang", "kedai", "sinseh"]:
				if D.B[id]["comm"] != g.founder() and try_build(g, id):
					break
		"comm":   # a community comes once something of its own stands; and newcomers need somewhere to live
			if g.welcome().size() < int(g.quest_def()[3]):
				for id: String in ["warung", "lihing", "tukang", "rumah_panjang", "kedai", "sinseh"]:
					if not (str(D.B[id].get("comm", "")) in g.welcome()) and try_build(g, id):
						break
			if g.pop >= g.pop_cap - 1 and not try_build(g, "rumah") and not try_build(g, "rumah_panjang"):
				for b in g.blds:
					if D.B[b.id].has("pop") and g.upgrade_reason(b) == "":
						g.upgrade(b)
						break
		"faith":
			var mine: String = D.COMM_INFO[g.founder()]["faith"]
			bot_goal = mine
			if g.count(mine) > 0 or not try_build(g, mine):
				for c: String in D.COMM:
					bot_goal = D.COMM_INFO[c]["faith"]
					if g.count(bot_goal) == 0 and try_build(g, bot_goal):
						break
			bot_goal = ""
		"happy", "":
			cheer(g)
		"build":
			if not try_build(g, argq) and int(bot_t) % 120 < 2:
				print("  bot: cannot build %s yet: %s spot=%s" % [argq, g.can_build(argq), str(spot(g, argq))])
		"troops", "stat":
			if argq == "fests":
				cheer(g)
			if argq == "meals":
				for id: String in ["ladang", "warung"]:
					if g.count(id) == 0:
						try_build(g, id)
			elif argq == "keris":
				if g.count("tukang") == 0:
					try_build(g, "tukang")
				if g.count("lombong") == 0:
					try_build(g, "lombong")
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
				var get_: Dictionary = (g.ship["deals"] as Array)[k]["get"]
				if get_.has(Armour.COAT):   # a coat for a warrior, when the gold is not wanted for anything else
					if spare.call(give) and spare_later(g, ist, give):
						g.do_deal(k)
				elif give.has("emas"):   # buy wood or rice when there is gold to spare and room for it
					for r: String in get_:
						if spare.call(give) and float(g.res[r]) + float(get_[r]) < g.cap * 0.7:
							g.do_deal(k)
				elif spare.call(give) and spare_later(g, ist, give):   # never sell what the goal or the next palace needs
					g.do_deal(k)
	for o: Dictionary in g.orders.open.duplicate():
		if spare.call({o["r"]: o["n"]}) and spare_later(g, ist, {o["r"]: o["n"]}):
			g.orders.fill(o)
	# upgrades: the palace first, then whatever leaves the goal affordable (lumber camps before the rest)
	if g.upgrade_reason(ist) == "" and (kind != "have" or spare.call(D.cost("istana", ist.lvl))):
		g.upgrade(ist)
	var order: Array = g.blds.duplicate()
	order.sort_custom(func(a: Game.Bld, b: Game.Bld) -> bool: return (a.id == "balak") and (b.id != "balak"))
	for b: Game.Bld in order:
		if b.id == "istana" or b.id == "jalan" or g.upgrade_reason(b) != "":
			continue
		if D.B[b.id].has("pop") and (g.pop < beds - 1 or g.pop >= 84 or beds >= hamlet):
			continue   # (a kampung of eighty-odd is plenty: more people only need more of everything)
		if (kind == "stat" and argq == "upgrades") or spare.call(D.cost(b.id, b.lvl)):
			g.upgrade(b)
			break
	if g.troops < g.troop_cap and float(g.res["emas"]) > 400:
		g.train()
	if g.agents.kancil:
		g.agents.catch_kancil()


## A kampung with some history, for the pictures of the book: what a few weeks of play would have written down.
static func _story(g: Game) -> void:
	var st = g.story
	st.quiet = true
	st._scan()
	st.quiet = false
	st.marks["season"] = true
	if g.agents.folk.size() >= 2:
		st.wedding(g.founder(), "")
		st.birth(g.founder(), "")
	st.note("fest", ["f:raya"])
	st.note("ship", ["s:ming"])
	st.goods["porcelain"] = maxi(1, g.day - 2)
	st.goods["cloth"] = g.day
	st.note("gift", ["s:gujarat", "t:cloth"])
	st.note("pop", [20])
	st.note("mile", ["m:pop:25"])
	st.done["pop25"] = g.day
	for id in Cards.ids("legend"):
		st.find(id, "")
	if g.fest != null:   # a few of the tales of the kampung, as if they had been seen
		for e: Array in [["durian", 5, 2], ["wayang", 8, 3], ["pikat", 11, 1], ["lakon", 12, 4], ["silat", 14, 1]]:
			g.fest.threads.seen[e[0]] = [maxi(1, g.day - 20 + int(e[1])), e[2]]
	st.fresh = 3

## The kampung's memory in a line, and its chronicle in full, for the automated run's log.
static func tale(m: Node) -> String:
	var g: Game = m.game
	var st = g.story
	var married := 0
	var born := 0
	for u in g.agents.folk:
		married += 1 if u.wed > 0 else 0
		born += 1 if u.kid != 0 else 0
	var out := "day=%d season=%s fruit=%s cards=%d/%d goods=%d miles=%d married=%d born_here=%d santai=%s fresh=%d\n" % [g.day, st.season(), st.fruit(), st.seen.size(), st.cards_total(), st.goods.size(), st.done.size(), married, born, g.santai, st.fresh]
	var was := L.lang
	L.lang = 1
	for e: Array in st.log:
		out += "  %3d  %s\n" % [int(e[0]), st.text(e)]
	L.lang = was
	return out
