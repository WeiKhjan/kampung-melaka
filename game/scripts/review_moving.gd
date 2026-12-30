class_name ReviewMoving
extends RefCounted
## Review and check of moving goods (Moving): richer carrying on people, the buffalo sledge, the Log Landing and its raft.
##   --moving=<scene>   for pictures, best with --demo=city:
##        chart           the land as letters and what Moving makes of it (nothing is drawn)
##        sledge:<good>   a far site with a full pile of padi | kayu | tarah | arang and a Livestock Pen of the second
##                        level beside it: its sledge sets out at once
##        raft            a Log Landing upriver with thirty logs and a Lumber Camp beside it
##        sling           the Carpenters' Shed with a full pile: two carry beams with one pole
##        back            Kadazan-Dusun and Iban villagers with rice and charcoal on the back
##        sampan          somebody with a load on a ferry lane (a place with boats: --site=6)
##   --mfilm=<state>[+<seconds>]:<frames>x<seconds between>x<cell>[x<columns>]   with --shot: the game runs until what the
##                        scene is about is in that state (sledge: call exit put_to out load haul unload home take_off
##                        in; raft: lash push float moor break carry; sling: lift walk down; back: carry; sampan:
##                        afloat), then so many frames of it side by side; one frame is the whole screen
##   --check=moving     all of it, as a player meets it

static var _bad := 0
static var _subject := Callable()   # where what a scene is about is just now (Vector3)
static var _phase := Callable()     # ... and the name of what it is doing
static var _tend := Callable()      # what a scene keeps in order while the film waits (a full pile, say)

static func _ok(good: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if good else "FAIL", what])
	if not good:
		_bad += 1

## What people have in their arms that a save lays down at this building.
static func _held(g: Game, b: Game.Bld, r: String) -> float:
	return float((g.agents.hands_for_save().get(b, {}) as Dictionary).get(r, 0.0))

static var _frames := 0
static var _since := 0

## (For whoever runs the checks on a busy machine: how long each part took. tools/check.sh leaves TIMING lines out when it compares two runs.)
static func _timing(what: String) -> void:
	var now := Time.get_ticks_msec()
	print("TIMING moving %s: %d frames in %.0f s (%.0f ms each; Moving itself %.2f ms each)" % [what, _frames, (now - _since) / 1000.0, float(now - _since) / maxi(1, _frames), Moving.spent_us / 1000.0 / maxi(1, _frames)])
	_frames = 0
	_since = now
	Moving.spent_us = 0

const PACE := 12.0   # a fifth of a second of the game to a picture: one step of the game each

static func _run(m: Node, secs: float, each := Callable(), pace := PACE) -> void:
	var t := 0.0
	Engine.time_scale = pace
	while t < secs:
		var dt: float = await Review._frame(m)
		_frames += 1
		t += dt
		if each.is_valid():
			each.call(dt)
	Engine.time_scale = 1.0

## Runs until `done` says so (or `most` seconds of the game have gone by); true if it did.
static func _until(m: Node, most: float, done: Callable, pace := PACE, each := Callable()) -> bool:
	var t := 0.0
	Engine.time_scale = pace
	while t < most and not done.call():
		var dt: float = await Review._frame(m)
		_frames += 1
		t += dt
		if each.is_valid():
			each.call(dt)
	Engine.time_scale = 1.0
	return done.call()

static func _calm(g: Game) -> void:
	g.sky.raining = false
	g.sky.next_rain = 99999.0

## This sledge fetches from this one site only (what it does for one field is what is looked at; the town has many).
static func _only(g: Game, s: Sledge, site: Game.Bld) -> void:
	for b in g.blds:
		if b != site:
			s.bad[b.uid] = 1.0e12

static func _sledge_of(g: Game, pen: Game.Bld) -> Sledge:
	for s in g.moving.sledges:
		if s.pen == pen:
			return s
	return null

static func _tip(rows: Array, tip: String) -> bool:
	for r: Dictionary in rows:
		if r.get("tip", "") == tip:
			return true
	return false

## The walk in seconds from the door a building would have on the tile (i, j) to the store that is quickest to reach,
## and whether that way keeps to the land: [seconds, by land].
static func _walk_from(g: Game, id: String, i: int, j: int) -> Array:
	var sz := D.size(id)
	var door := Vector2(i + sz.x * 0.5, j + sz.y + 0.45)
	var st := g.drop_for(door, "padi")
	if st == null:
		return [0.0, false]
	return [g.path_time(door, g.door(st)), not g.moving._crosses(door, g.door(st))]

## A free plot for the building `id` whose walk to the stores takes between `lo` and `hi` seconds, with room for a
## Livestock Pen beside it (one tile between them): [the building's tile, the pen's tile], or nothing.
static func _far_plot(g: Game, id: String, lo: float, hi: float) -> Array:
	var sz := D.size(id)
	var home := g.find("istana").center()
	var best: Array = []
	var bd := 1e9
	for j in range(2, Terrain.N - 5, 2):
		for i in range(2, Terrain.N - 8, 2):
			var crow := Vector2(i + sz.x * 0.5 - home.x, j + sz.y * 0.5 - home.z).length()
			if crow < lo * 0.5 or crow > hi * 1.2 or g.can_place(id, i, j) != "":
				continue
			var pen := Vector2i(i + sz.x + 1, j)
			if g.can_place("kandang", pen.x, pen.y) != "" or g.can_place("jalan", i + sz.x, j) != "" or g.can_place("jalan", i + sz.x, j + 2) != "" or g.can_place("jalan", pen.x, pen.y + 2) != "":
				continue
			if D.B[id].get("fell", false) and _trunks(g, i + 1, j + 1) < 4:
				continue
			var w := _walk_from(g, id, i, j)
			if float(w[0]) < lo or float(w[0]) > hi or not w[1]:
				continue
			var d := absf(float(w[0]) - (lo + hi) * 0.5)
			if d < bd:
				bd = d
				best = [Vector2i(i, j), pen]
	return best

## Where a Log Landing would be worth most: on the river bank, a raft from there coming clearly nearer the stores,
## and (with `trees`) standing trees in reach of a Lumber Camp beside it. [the landing's tile, the camp's tile (or -1, -1), its plan].
static func _raft_plot(g: Game, trees: bool) -> Array:
	var mv := g.moving
	var best: Array = []
	var bs := -1e9
	for j in range(1, Terrain.N - 2):
		for i in range(1, Terrain.N - 2):
			if not mv.landing_ok(i, j) or g.can_place(Moving.LANDING, i, j) != "":
				continue
			var camp := Vector2i(-1, -1)
			var wood := 0
			for dj in range(-4, 4):
				for di in range(-4, 4):
					var c := Vector2i(i + di, j + dj)
					if (absi(di) > 1 or absi(dj) > 1) and (di < -1 or di > 1 or dj < -1 or dj > 1) and g.can_place("balak", c.x, c.y) == "" and not Rect2i(c, Vector2i(2, 2)).has_point(Vector2i(i, j)):
						var n := _trunks(g, c.x + 1, c.y + 1)
						if n > wood or camp.x < 0:
							wood = n
							camp = c
			if trees and wood < 6:
				continue
			var pl := mv._plan(i, j, Vector2(i + 0.5, j + 0.5))
			if not pl.get("ok", false):
				continue
			var gain := g.path_time(Vector2(i + 0.5, j + 0.5), g.door(g.drop_for(Vector2(i + 0.5, j + 0.5), "kayu"))) - float(pl["walk"])
			var sc := gain + minf(wood, 12) * 0.5
			if sc > bs:
				bs = sc
				best = [Vector2i(i, j), camp, pl]
	return best

static func _trunks(g: Game, i: int, j: int) -> int:
	var n := 0
	var far := int(D.CHOP_RANGE) - 2
	for dj in range(-far, far + 1):
		for di in range(-far, far + 1):
			if Vector2(di, dj).length() <= far and g.terrain.has_trunk(i + di, j + dj):
				n += 1
	return n

## The land as letters, and what Moving makes of it.
static func chart(g: Game) -> void:
	var mv := g.moving
	g.recompute()
	mv._sync()
	print("MOVING chart: site %d (%s), river %s, boats %s, lanes %d tiles, bridges %d" % [Terrain.site_id, Terrain.site().get("id", "?"), Moving.river_map(), Terrain.boats(), g.terrain.ferry.size(), g.terrain.bridge.size()])
	var marks := {"istana": "I", "gudang": "G", "kandang": "K", "sawah": "s", "balak": "b", "jalan": ":", "pangkalan": "P", "jeti": "j", "pelabuhan": "H", Moving.LANDING: "L", "bangsal": "c", "busut": "m"}
	for j in Terrain.N:
		var line := ""
		for i in Terrain.N:
			var t := Vector2i(i, j)
			var o: Game.Bld = g.occ.get(t, null)
			if o != null:
				line += str(marks.get(o.id, "#"))
			elif g.terrain.ferry.has(t):
				line += "=" if int(g.terrain.ferry[t]) == 1 else "p"
			elif g.terrain.bridge.has(t):
				line += "B"
			elif g.terrain.tile(i, j) == Terrain.WATER:
				line += "~" if Terrain.river_dist(i + 0.5, j + 0.5) < 0.25 else "w"
			elif g.terrain.has_trunk(i, j):
				line += "T"
			elif mv.landing_ok(i, j) and g.can_place(Moving.LANDING, i, j) == "":
				line += "l"
			else:
				line += "." if g.terrain.walkable(i, j) else "^"
		print("%2d %s" % [j, line])
	for b in g.blds:
		if SiteStock.has_pile(b.id) and b.drop != null:
			print("  %-10s at %2d,%2d lvl %d: walk %4.1f s, far %s, by lane %s, sledge %s, share %.2f" % [b.id, b.i, b.j, b.lvl, b.trip, mv.far_raw(b), mv.by_lane(b), mv.served.has(b.uid), mv.haul_share(b)])
	for s in mv.sledges:
		print("  sledge of the pen at %d,%d (level %d, %d workers): %s, alive %s, gate free %s" % [s.pen.i, s.pen.j, s.pen.lvl, s.pen.workers, s.name_of(), s.alive(), s._gate_free()])
	var comms := {}
	for u in g.agents.folk:
		comms[u.comm] = int(comms.get(u.comm, 0)) + 1
	print("  people: ", comms)
	for trees: bool in [true, false]:
		var rp := _raft_plot(g, trees)
		if rp.is_empty():
			print("  a Log Landing (%s): nowhere" % ("with trees" if trees else "anywhere"))
		else:
			var pl: Dictionary = rp[2]
			print("  a Log Landing (%s): at %s, camp at %s (%d trunks), raft to the water at %s, bank %s, %d points, then %.0f s to %s" % ["with trees" if trees else "anywhere", rp[0], rp[1],
				_trunks(g, (rp[1] as Vector2i).x + 1, (rp[1] as Vector2i).y + 1), pl["moor"], pl["land"], (pl["route"] as PackedVector2Array).size(), pl["walk"], (pl["store"] as Game.Bld).id])
	for id: String in ["sawah", "balak", "bangsal", "busut"]:
		print("  a far plot for %s: %s" % [id, _far_plot(g, id, 12.0, 22.0)])

# ---------- scenes for pictures ----------

static var _sl: Sledge
static var _rf: LogRaft
static var _who: Array = []

static func pose(m: Node, how: String) -> void:
	var g: Game = m.game
	var mv := g.moving
	_calm(g)
	var scene := how.get_slice(":", 0)
	var what := how.get_slice(":", 1) if how.contains(":") else ""
	if scene == "chart":
		chart(g)
		m.get_tree().quit()
		return
	for r: String in ["padi", "kayu"]:
		g.res[r] = minf(float(g.res[r]), g.cap * 0.5)   # (room in the stores)
	if scene == "soak":
		await soak(m, float(what) if what != "" else 900.0)
		m.get_tree().quit()
		return
	var at := Vector3.ZERO
	match scene:
		"sledge":
			var good := what if what != "" else "padi"
			var id: String = {"padi": "sawah", "kayu": "balak", "tarah": "bangsal", "arang": "busut"}.get(good, "sawah")
			for b in g.blds.duplicate():   # (the town's own pen: out of the picture)
				if b.id == "kandang":
					g.demolish(b)
			var plot := _far_plot(g, id, float(m.arg("mfar", "12")), float(m.arg("mfar", "12")) + 10.0)
			if plot.is_empty():
				print("MOVING no far plot for ", id)
				return
			var site := ReviewWood.built(g, id, plot[0], 1)
			var pen := ReviewWood.built(g, "kandang", plot[1], int(m.arg("mlvl", "2")))
			ReviewWood.staff(g, site)
			ReviewWood.staff(g, pen)
			g.recompute()
			if m.arg("mroad") != "":   # --mroad=2: a road of that level all the way
				Demo.lay_road(g, g.door(site), g.door(site.drop), 99, true)
				for b in g.blds:
					if b.id == "jalan":
						b.lvl = int(m.arg("mroad"))
						g._make_node(b)
				g.recompute()
			site.stock[good] = g.piles.unit(site) * SiteStock.PILE
			g.piles.show(site)
			mv._sync()
			_sl = _sledge_of(g, pen)
			if _sl == null:
				print("MOVING the pen has no sledge")
				return
			_sl.rest = 0.5
			_only(g, _sl, site)
			_tend = func() -> void:   # (a full pile lies there until the sledge has come for it)
				if is_instance_valid(_sl) and _sl.state <= Sledge.OUT and g.blds.has(site):
					site.stock[good] = g.piles.unit(site) * SiteStock.PILE
			_sl.homes = int(m.arg("mhomes", "0"))   # (an even number: the driver rides home on the empty sledge)
			_phase = func() -> String: return _sl.name_of() if is_instance_valid(_sl) else "gone"
			_subject = func() -> Vector3:
				if not is_instance_valid(_sl) or _sl.state < Sledge.EXIT:
					return pen.center()
				var c := (_sl.P + _sl.S) * 0.5
				if _sl.state == Sledge.LOAD and _sl.src != null:
					c = c.lerp(g.door(_sl.src), 0.35)
				elif _sl.state == Sledge.UNLOAD and _sl.dst != null:
					c = c.lerp(g.door(_sl.dst), 0.35)
				return Vector3(c.x, 0, c.y)
			at = pen.center()
			print("MOVING scene: %s at %s, the pen at %s, %.0f s from the stores" % [id, plot[0], plot[1], site.trip])
			if m.arg("mwhy") != "":   # --mwhy=<seconds>: what the sledge says of itself meanwhile, and no picture
				var said := ""
				var t := 0.0
				Engine.time_scale = 6.0
				while t < float(m.arg("mwhy")):
					t += await Review._frame(m)
					var now := _sl.why_not(site)
					if now != said:
						said = now
						print("MOVING   %5.1f s: %s" % [t, said])
				m.get_tree().quit()
				return
		"raft":
			var rp := _raft_plot(g, true)
			if rp.is_empty():
				print("MOVING no place for a Log Landing")
				return
			var landing := ReviewWood.built(g, Moving.LANDING, rp[0])
			g.recompute()
			mv._sync()
			var camp: Game.Bld = null
			for b in g.blds:
				if b.id == "balak" and mv._camp(b)[0] == landing:
					camp = b
			if camp == null and (rp[1] as Vector2i).x >= 0:
				camp = ReviewWood.built(g, "balak", rp[1])
			if camp != null:
				ReviewWood.staff(g, camp)
			if m.arg("mclear") != "":   # (for the picture only: what stands between the landing and the eye is taken away)
				var lc := landing.center()
				for b: Game.Bld in g.blds.duplicate():
					var d := b.center() - lc
					if b != landing and b != camp and d.x + d.z > 0.5 and d.x + d.z < 14.0 and absf(d.x - d.z) < 6.0:
						g.demolish(b)
			g.recompute()
			g.stock_put(landing, "kayu", float(m.arg("mlogs", "30")))
			mv._sync()
			_rf = mv.rafts[0] if not mv.rafts.is_empty() else null
			_phase = func() -> String:
				if _rf == null and not mv.rafts.is_empty():
					_rf = mv.rafts[0]
				return _rf.name_of() if _rf != null and is_instance_valid(_rf) and not _rf.done else ("none" if _rf == null else "done")
			_subject = func() -> Vector3:
				if _rf == null or not is_instance_valid(_rf) or _rf.state <= LogRaft.LASH:
					return landing.center() + Vector3(0, 0, 0.3)
				if _rf.state >= LogRaft.BREAK:
					return Vector3(_rf.P.x + (_rf.land.x - _rf.P.x) * 0.35, 0, _rf.P.y + (_rf.land.y - _rf.P.y) * 0.35)
				return Vector3(_rf.P.x, 0, _rf.P.y)
			at = landing.center()
			print("MOVING scene: a Log Landing at %s, %s logs, the camp at %s" % [rp[0], g.stock_of(landing, "kayu"), [camp.i, camp.j] if camp != null else "none"])
		"sling":
			var shed := g.find("bangsal")
			if m.arg("mfar") != "":   # --mfar=8: a shed of its own so many seconds out, so that the way has a corner in it
				var fp := _far_plot(g, "bangsal", float(m.arg("mfar")), float(m.arg("mfar")) + 8.0)
				if not fp.is_empty():
					shed = ReviewWood.built(g, "bangsal", fp[0], 1)
			if shed == null:
				var sp := Demo.spot(g, "bangsal")
				shed = ReviewWood.built(g, "bangsal", sp)
			ReviewWood.staff(g, shed)
			g.recompute()
			shed.stock["tarah"] = g.piles.unit(shed) * SiteStock.PILE
			g.piles.show(shed)
			_tend = func() -> void:   # (a full pile of beams as soon as both of its people stand at their work)
				g.res["tarah"] = minf(float(g.res["tarah"]), g.cap * 0.3)
				if not mv.pairs.is_empty():
					return
				var n := 0
				for u in g.agents.folk:
					n += int(u.work == shed and u.state == "work")
				if n >= 2 and g.stock_of(shed, "tarah") < g.piles.unit(shed) * SiteStock.PILE - 0.01:
					shed.stock["tarah"] = g.piles.unit(shed) * SiteStock.PILE
					g.piles.show(shed)
			_phase = func() -> String: return "none" if mv.pairs.is_empty() else ["wait", "lift", "walk", "down"][clampi(mv.pairs[0].stage, 0, 3)]
			_subject = func() -> Vector3:
				if mv.pairs.is_empty():
					return shed.center()
				var c := (mv.pairs[0].lead.pos + mv.pairs[0].rear.pos) * 0.5
				return Vector3(c.x, 0, c.y)
			at = shed.center()
			print("MOVING scene: the Carpenters' Shed at %d,%d, %.0f s from the stores" % [shed.i, shed.j, shed.trip])
		"back":
			var good := what if what != "" else "padi"
			var from := g.find("sawah") if good == "padi" else g.find("kebun")
			var store := g.find("istana")
			var start := g.door(store) + Vector2(float(m.arg("mdx", "-5")), float(m.arg("mdz", "1.5")))
			if m.arg("mfar") != "":   # --mfar=10: they set out from open ground so far out
				var fp := _far_plot(g, "sawah", float(m.arg("mfar")), float(m.arg("mfar")) + 8.0)
				if not fp.is_empty():
					start = Vector2(fp[0].x + 1.0, fp[0].y + 1.0)
			_who = _carriers(g, [["kadazan", true], ["iban", false], ["kadazan", false], ["iban", true]])
			for k in _who.size():
				var u: Agents.Unit = _who[k]
				g.agents.take(u)
				u.pos = start + Vector2(-0.95 * k, 0.3 * (k % 2))
				g.agents._carry(u, from, good, g.batch(from) * 0.6 if from != null else 10.0, store)
				u.pause = 0.0
			_phase = func() -> String: return "carry" if not _who.is_empty() and (_who[0] as Agents.Unit).state == "haul" and (_who[0] as Agents.Unit).pause <= 0.0 else "none"
			_subject = func() -> Vector3:
				var c := Vector2.ZERO
				for u: Agents.Unit in _who:
					c += u.pos / _who.size()
				return Vector3(c.x, 0, c.y)
			at = Vector3(start.x, 0, start.y)
			print("MOVING scene: %d with %s on the back" % [_who.size(), good])
		"sampan":
			g.recompute()
			var site: Game.Bld = null
			for b in g.blds:
				if SiteStock.has_pile(b.id) and b.workers > 0 and mv.by_lane(b):
					var better := site == null or (Moving.RIDES.has(g.piles.good(b)) and not Moving.RIDES.has(g.piles.good(site)))
					if better or (Moving.RIDES.has(g.piles.good(b)) == Moving.RIDES.has(g.piles.good(site)) and b.trip < site.trip):
						site = b
			if site == null:
				print("MOVING nothing here is carried across a lane (lanes: %d tiles)" % g.terrain.ferry.size())
				return
			_tend = func() -> void:   # (a full pile and room in the stores, so that its people set out with a load)
				var r := g.piles.good(site)
				if r != "emas":
					g.res[r] = minf(float(g.res[r]), g.cap * 0.3)
				if g.stock_of(site, r) < g.piles.unit(site) * (SiteStock.PILE - 1.0):
					site.stock[r] = g.piles.unit(site) * SiteStock.PILE
					g.piles.show(site)
			_tend.call()
			_phase = func() -> String:
				for u in g.agents.folk:
					if u.afloat and u.state == "haul" and u.loot > 0.0 and u.src == site:
						return "afloat"
				return "none"
			_subject = func() -> Vector3:
				for u in g.agents.folk:
					if u.afloat and u.state == "haul" and u.loot > 0.0 and u.src == site:
						return Vector3(u.pos.x, 0, u.pos.y)
				return site.center()
			at = site.center()
			print("MOVING scene: %s at %d,%d sends its goods across the water" % [site.id, site.i, site.j])
	m.rig.target = at
	m.rig.zoom = float(m.arg("zoom", "6"))
	m.rig._has_goal = false
	m.rig.refresh()

## --moving=soak:<seconds>: the town as it is, with a Log Landing and a camp where they are worth most (if the place has
## a river), left to itself for so long; what the sledges and rafts did meanwhile, and whether anything went wrong:
## goods lost, a vehicle long in one state, a raft going upstream, somebody drawn inside a sledge on the move.
static func soak(m: Node, secs: float) -> void:
	var g: Game = m.game
	var mv := g.moving
	Sledge.ROOM_ALWAYS = true
	g.sky.t = 0.99
	var rp := _raft_plot(g, true) if Moving.river_map() else []
	if not rp.is_empty():
		ReviewWood.built(g, Moving.LANDING, rp[0])
		if (rp[1] as Vector2i).x >= 0:
			ReviewWood.staff(g, ReviewWood.built(g, "balak", rp[1]))
		g.recompute()
	mv._sync()
	print("MOVING soak on %s: %d villagers, %d sledges, a river: %s, a Log Landing: %s" % [Terrain.site().get("id", "?"), g.agents.folk.size(), mv.sledges.size(), Moving.river_map(), rp.slice(0, 2)])
	var seen := {"long": 0.0, "what": "", "near": 9.0, "rafts": 0, "sl_states": {}, "t": 0.0, "next": 120.0, "solid": 0, "loads": {}}
	var each := func(dt: float) -> void:
		seen["t"] = float(seen["t"]) + dt
		for r: String in ["padi", "kayu", "tarah", "arang"]:
			g.res[r] = minf(float(g.res[r]), g.cap * 0.6)   # (room in the stores, so that there is work for them)
		for s in mv.sledges:
			(seen["sl_states"] as Dictionary)[s.name_of()] = true
			if s.state != Sledge.PARKED:
				if s.t > float(seen["long"]):
					seen["long"] = s.t
					seen["what"] = "a sledge in \"%s\"" % s.name_of()
				if s.aboard > 0.0:
					(seen["loads"] as Dictionary)[s.r] = true
				if s.state in [Sledge.OUT, Sledge.HAUL, Sledge.HOME]:
					if g.grid.is_point_solid(Sledge._tile(s.P)):
						seen["solid"] = int(seen["solid"]) + 1
					if s.vel > 0.05:
						mv.give_room(s)
						var hv := Sledge._vec(s.H)
						var sv := Sledge._vec(s.SH)
						for u in g.agents.folk:
							if u == s.driver or not u.node.visible or absf(u.pos.x - s.P.x) > 1.5 or absf(u.pos.y - s.P.y) > 1.5:
								continue
							var p := Vector2(u.node.position.x, u.node.position.z)
							seen["near"] = minf(float(seen["near"]), minf(_dist_seg(p, s.P - hv * 0.3, s.P + hv * 0.42), _dist_seg(p, s.S - sv * Sledge.HALF, s.S + sv * Sledge.HALF)))
		seen["rafts"] = maxi(int(seen["rafts"]), mv.rafts.size())
		for f in mv.rafts:
			if f.t > float(seen["long"]):
				seen["long"] = f.t
				seen["what"] = "a raft in \"%s\"" % f.name_of()
		if float(seen["t"]) >= float(seen["next"]):
			seen["next"] = float(seen["next"]) + 120.0
			var line := ""
			for s in mv.sledges:
				line += " [%s: %d loads, %.0f brought, %.2f lost]" % [s.name_of(), s.trips, s.carried, s.lost]
			print("MOVING   %4.0f s: sledges%s; rafts sent %d, landed %d, on the river %d, %.0f logs at the landings" % [float(seen["t"]), line, mv.rafts_sent, int(mv.landed["rafts"]), mv.rafts.size(), mv.logs_waiting()])
	await _run(m, secs, each, PACE)
	var trips := 0
	var carried := 0.0
	var lost := 0.0
	for s in mv.sledges:
		trips += s.trips
		carried += s.carried
		lost += s.lost
	var fine: bool = lost < 0.001 and float(mv.landed["lost"]) < 0.001 and float(mv.landed["upstream"]) == 0.0 and float(seen["long"]) < 320.0 and int(seen["solid"]) == 0 and float(seen["near"]) > 0.12
	print("MOVING soak, %.0f s: %d sledge loads (%s) brought %.0f, lost %.2f; %d rafts sent, %d landed with %.0f logs, %.1f tiles upstream, %.2f lost; at most %d rafts at once" % [float(seen["t"]), trips, (seen["loads"] as Dictionary).keys(), carried, lost, mv.rafts_sent, int(mv.landed["rafts"]), float(mv.landed["brought"]), float(mv.landed["upstream"]), float(mv.landed["lost"]), int(seen["rafts"])])
	print("MOVING soak: the longest anything was in one state: %.0f s (%s); a buffalo on built ground: %d times; the nearest anybody was drawn to a sledge on the move: %.2f tiles" % [float(seen["long"]), seen["what"], int(seen["solid"]), float(seen["near"])])
	print("MOVING soak %s" % ("all well" if fine else "NOT well"))

## Grown villagers of these communities with their hands free: [[community, a woman?], ...].
static func _carriers(g: Game, want: Array) -> Array:
	var out: Array = []
	for w: Array in want:
		for u in g.agents.folk:
			if u.comm == w[0] and u.fem == w[1] and u.age == 1 and u.role == "villager" and u.director == null and not u.led and u.ill <= 0.0 and u.loot <= 0.0 and not out.has(u) and u.node.visible:
				out.append(u)
				break
	return out

static func _aim(m: Node) -> void:
	if not _subject.is_valid():
		return
	var p: Vector3 = _subject.call()
	if p == Vector3.INF:
		return
	m.rig.target = p + Vector3(float(m.arg("dx", "0")), 0, float(m.arg("dz", "0")))
	m.rig._has_goal = false
	m.rig.refresh()

## The game runs (nothing drawn) until what the scene is about is in the state named, then frames of it.
static func film(m: Node, spec: String, path: String) -> void:
	var g: Game = m.game
	var when := spec.get_slice(":", 0)
	var bits := spec.get_slice(":", 1).split("x")
	var n := maxi(1, int(bits[0]))
	var every := float(bits[1]) if bits.size() > 1 else 0.3
	var cell := int(bits[2]) if bits.size() > 2 else 300
	var cols := int(bits[3]) if bits.size() > 3 else n
	var delay := float(when.get_slice("+", 1)) if when.contains("+") else 0.0
	var names := when.get_slice("+", 0).split("|")
	if not _phase.is_valid():
		print("MOVING film: no scene")
		return
	RenderingServer.render_loop_enabled = false
	var pace := float(m.arg("mpace", "5"))
	var waited := 0.0
	Engine.time_scale = pace
	while waited < 600.0 and not names.has(str(_phase.call())):
		waited += await Review._frame(m)
		if _tend.is_valid():
			_tend.call()
	print("MOVING film: %s after %.0f s" % [_phase.call(), waited])
	var t := 0.0
	Engine.time_scale = minf(pace, 2.0)
	while t < delay:
		t += await Review._frame(m)
	var vp := m.get_viewport()
	var out: Image = null
	for k in n:
		if k > 0:
			RenderingServer.render_loop_enabled = false
			Engine.time_scale = 1.0
			t = 0.0
			while t < every:
				t += await Review._frame(m)
		Engine.time_scale = 0.02   # (drawing takes its time on a slow machine: the kampung waits)
		_aim(m)
		RenderingServer.render_loop_enabled = true
		for q in 3:
			await RenderingServer.frame_post_draw
		var im := vp.get_texture().get_image()
		print("MOVING   frame %d: %s%s" % [k + 1, _phase.call(), _says()])
		if n == 1:
			im.save_png(path)
		else:
			im.convert(Image.FORMAT_RGB8)
			if out == null:
				out = Image.create_empty(cell * cols, cell * ((n + cols - 1) / cols), false, Image.FORMAT_RGB8)
			out.blit_rect(im, Rect2i((im.get_width() - cell) / 2, (im.get_height() - cell) / 2, cell, cell), Vector2i((k % cols) * cell, (k / cols) * cell))
	if out != null:
		out.save_png(path)
	Engine.time_scale = 1.0
	print("MOVING film ", path)

static func _says() -> String:
	if _sl != null and is_instance_valid(_sl):
		return ", step %d, %.1f s, aboard %.0f, driver %s%s, pace %.2f" % [_sl.step, _sl.st, _sl.aboard, _sl.driver.anim if _sl.driver != null else "-", " (riding)" if _sl.riding else "", _sl.vel]
	if _rf != null and is_instance_valid(_rf):
		return ", step %d, %.1f s, %0.f logs aboard, %.0f on the bank, raftsman %s" % [_rf.step, _rf.st, _rf.n, _rf.bank, _rf.man.anim if _rf.man != null else "-"]
	return ""

# ---------- the check ----------

## What a site has brought into the stores in so many seconds, beginning with an empty pile.
static var _took := 0.0   # how long the last _brought looked

static func _brought(m: Node, site: Game.Bld, secs: float, each := Callable(), pace := PACE, pile := 3.0, stop := Callable()) -> float:
	var g: Game = m.game
	g.res[g.piles.good(site)] = minf(float(g.res[g.piles.good(site)]), g.cap * 0.5)
	site.stock[g.piles.good(site)] = g.piles.unit(site) * pile   # (as in the middle of a day: three batches lie there)
	site.prog = 0.0
	site.del_day = 0.0
	for u in g.agents.folk:   # its people at their work
		if u.work == site and u.director == null:
			u.loot = 0.0
			u.pack = ""
			u.pos = g.door(site)
			u.state = "idle"
			u.timer = 0.0
	var sum := {"all": 0.0, "last": 0.0, "t": 0.0}
	var good := g.piles.good(site)
	var tally := func(dt: float) -> void:   # (what is brought in is counted from dawn: a new day begins at nought)
		sum["t"] = float(sum["t"]) + dt
		g.res[good] = minf(float(g.res[good]), g.cap * 0.5)   # (the stores have room all the while)
		if site.del_day > float(sum["last"]):
			sum["all"] = float(sum["all"]) + site.del_day - float(sum["last"])
		sum["last"] = site.del_day
		if each.is_valid():
			each.call(dt)
	await _until(m, secs, stop if stop.is_valid() else (func() -> bool: return false), pace, tally)
	_took = float(sum["t"])
	return float(sum["all"])

const WINDOW := 600.0   # seconds a field is watched on foot, and then with the sledge
const QUICK := 12.0     # ... one step of the game to a picture meanwhile (the buffalo in its yard goes by pictures)

static func _dist_seg(p: Vector2, a: Vector2, c: Vector2) -> float:
	var ac := c - a
	var k := clampf((p - a).dot(ac) / maxf(ac.length_squared(), 0.0001), 0.0, 1.0)
	return p.distance_to(a + ac * k)

static func check(m: Node) -> void:
	_bad = 0
	_frames = 0
	_since = Time.get_ticks_msec()
	var g: Game = m.game
	var a := g.agents
	var mv := g.moving
	var was_lang := L.lang
	var was_off := Moving.off
	Moving.off = false
	_calm(g)
	g.sky.t = 0.3
	g.sky.speed = 0.0
	Sledge.ROOM_ALWAYS = true
	for r: String in D.RES:
		if not D.WORKSHOP_GOODS.has(r):
			g.res[r] = minf(float(g.res[r]), g.cap * 0.5)   # room in the stores, and nothing short
	await _run(m, 1.0, Callable(), 1.0)
	print("MOVING the big town on %s: %d villagers, %d buildings, stores for %d" % [Terrain.site().get("id", "?"), a.folk.size(), g.blds.size(), g.cap])

	print("MOVING 1. what rides how, and what it is called")
	_ok(Moving.rides("padi", "back") and Moving.rides("padi", "sledge") and Moving.rides("kayu", "sledge") and Moving.rides("kayu", "raft") and Moving.rides("tarah", "sling") and Moving.rides("tarah", "sledge")
		and Moving.rides("arang", "back") and Moving.rides("arang", "sledge") and not Moving.rides("padi", "sling") and not Moving.rides("ikan", "back") and not Moving.rides("emas", "sledge"),
		"one table says it: rice and charcoal on the back and the sledge, logs on sledge and raft, beams in the sling and on the sledge")
	var named := true
	for lang in 3:
		L.lang = lang
		for k: String in ["b_pangkalan_balak", "d_pangkalan_balak", "need_river", "first_sledge", "first_raft", "mv_sledge_at2", "tip_sledge_at2", "mv_sledge_rest", "mv_sledge_out", "mv_sledge_in", "mv_sledge_none",
				"tip_sledge", "tip_stack", "mv_raft_way", "tip_raft", "mv_no_raft", "tip_no_raft"]:
			named = named and L.t(k) != k and L.t(k) != ""
		named = named and BuildCard.purpose(Moving.LANDING).length() > 4 and Chain.text(Moving.LANDING).contains("→")
	L.lang = 1
	_ok(named and L.t("b_pangkalan_balak") == "Log Landing", "the Log Landing, the notes and the chips are worded in three languages: %s" % Chain.text(Moving.LANDING))
	L.lang = was_lang
	var def: Dictionary = D.B[Moving.LANDING]
	# It was the 106th in the order of building, right after the Smelting House, when it was made. New buildings go to the
	# end of that order; in the table they may stand anywhere, but whatever is older than the landing stands before it.
	var nth := D.ORDER.find(Moving.LANDING)
	var keys: Array = D.B.keys()
	var older: Array = ["istana"] + D.ORDER.slice(0, 105)
	var before: bool = nth == 105 and D.ORDER[nth - 1] == "relau" and older.all(func(id: String) -> bool: return keys.has(id) and keys.find(id) < keys.find(Moving.LANDING))
	_ok(D.cost(Moving.LANDING, 0) == {"kayu": 30} and D.slots(Moving.LANDING, 1) == 0 and def.get("water", false) and D.max_lvl(Moving.LANDING) == 1 and before,
		"it costs 30 logs, has no workers and one level, stands by the water, and comes after all %d buildings that are older in both lists (since then: %s)" % [older.size(), ", ".join(D.ORDER.slice(nth + 1))])
	_ok(Moving.MAX_SLEDGES == 4 and Moving.MAX_RAFTS == 2 and Sledge.BATCHES == 6 and int(LogRaft.LOGS) == 30 and Moving.SLING_BATCHES == 4 and Moving.LANE_BATCHES == 4 and Moving.SLEDGE_LEVEL == 2,
		"four sledges and two rafts at most; a sledge takes 6 batches, a raft 30 logs, two with a pole 4 batches, a loaded sampan 4")

	_timing("before 2")
	print("MOVING 2. carrying on people")
	# the shoulder pole changes shoulders
	var doll := Chars.make("petani", 0)
	m.add_child(doll)
	doll.position = Vector3(-50, 0, -50)
	var rig: Anim.Rig = doll.get_meta(&"rig")
	Chars.set_seed(doll, 7)
	var sides := 0
	var last := 1.0
	var between := 0.0
	var lo := 1.0
	for k in 800:
		Chars.pose_lod(doll, "carry_pole", k * 0.05, 0)
		lo = minf(lo, rig.pole)
		if absf(rig.pole) >= 0.999 and rig.pole != last:
			sides += 1
			last = rig.pole
		elif absf(rig.pole) < 0.999:
			between += 0.05
	Chars.set_seed(doll, 0)
	rig.pole = 1.0
	var still := true
	for k in 400:
		Chars.pose_lod(doll, "carry_pole", 40.0 + k * 0.05, 0)
		still = still and rig.pole == 1.0
	doll.queue_free()
	_ok(sides >= 3 and lo == -1.0 and between / maxf(sides, 1) < 1.5 and still, "the pole goes over to the other shoulder on the way: %d times in 40 seconds, %.1f s each (a figure on a review sheet keeps its side)" % [sides, between / maxf(sides, 1)])
	# back baskets
	var backs := true
	for sr in 12:
		for fem: bool in [true, false]:
			for r: String in ["padi", "arang", "cili", "rempah"]:
				backs = backs and Cargo.way(Cargo.look(r), fem, sr, false, "kadazan") == 4 and Cargo.way(Cargo.look(r), fem, sr, false, "iban") == 5
				for c: String in ["melayu", "cina", "india", ""]:
					backs = backs and Cargo.way(Cargo.look(r), fem, sr, false, c) <= 2
			for c: String in ["kadazan", "iban"]:
				backs = backs and Cargo.way("kayu", fem, sr, false, c) == 3 and Cargo.way("ikan", fem, sr, false, c) <= 2 and Cargo.way("air", fem, sr, false, c) == 1
	_ok(backs and Cargo.BEAR[4] == "carry_back" and Cargo.BEAR[5] == "carry_back" and Cargo.SLOT[4] == "back", "rice, charcoal, chillies and spice go on the back with Kadazan-Dusun (a cone, a brow band) and Iban (a basket, shoulder straps); with nobody else, and no timber, fish or water")
	var farm0 := g.find("sawah")
	var four := _carriers(g, [["kadazan", true], ["iban", false], ["melayu", true], ["cina", false]])
	var worn := four.size() == 4 and farm0 != null
	var said: PackedStringArray = []
	if worn:
		for k in 4:
			var u: Agents.Unit = four[k]
			a.take(u)
			a._carry(u, farm0, "padi", 20.0, g.find("istana"))
			a._dress(u)
			var on_back: String = (u.node.get_meta(&"rig") as Anim.Rig).fixed[Anim.SLOTS.find("back")]
			said.append("%s %s" % [u.comm, Cargo.WAYS[Cargo.way_of(u.pack)]])
			if k < 2:
				worn = worn and Cargo.way_of(u.pack) == [4, 5][k] and u.bear == "carry_back" and on_back == Cargo.item(u.pack) and Cargo.anim("carry", u.pack) in ["carry_back", Cargo.BIG[4]]
			else:
				worn = worn and Cargo.way_of(u.pack) <= 2 and u.bear != "carry_back" and on_back != Cargo.item(u.pack)
			u.loot = 0.0   # (a load for the picture only)
			u.pack = ""
			u.state = "idle"
	_ok(worn, "in the kampung: %s" % ", ".join(said))
	# two with one pole
	var shed := g.find("bangsal")
	if shed == null:
		shed = ReviewWood.built(g, "bangsal", Demo.spot(g, "bangsal"))
	ReviewWood.staff(g, shed)
	g.recompute()
	g.res["tarah"] = 0.0
	var beam := g.piles.unit(shed)
	shed.stock.erase("tarah")
	for u in a.folk:
		if u.work == shed:
			u.pos = g.door(shed)
			u.state = "idle"
			u.timer = 0.0
	var both := func() -> bool:
		var n := 0
		for u in a.folk:
			n += int(u.work == shed and u.state == "work")
		return n >= 2
	await _until(m, 60.0, both)
	shed.stock["tarah"] = beam * SiteStock.PILE
	var slings0 := mv.slings
	var pair: Array = [null]
	var seen := {"rear": false, "apart": 0.0, "n": 0, "lost": false}
	var paired := await _until(m, 20.0, func() -> bool: return mv.slings > slings0, 3.0)
	if paired:
		pair[0] = mv.pairs[mv.pairs.size() - 1]
	var pr: Moving.Pair = pair[0]
	_ok(paired and pr != null and pr.lead.work == shed and pr.rear.work == shed and is_equal_approx(pr.n, beam * Moving.SLING_BATCHES) and pr.lead.bear == "carry_pair" and pr.rear.state == "pair",
		"a full pile of beams at the Carpenters' Shed, two of its people free: they take %s beams with one pole (one alone takes %s)" % [pr.n if pr != null else 0.0, beam * SiteStock.LOAD])
	if pr != null:
		var t0 := float(g.res["tarah"])
		var arrived := await _until(m, 240.0, func() -> bool: return not mv.pairs.has(pr), 6.0, func(_dt: float) -> void:
			if pr.stage == 2 and mv.pairs.has(pr):
				seen["n"] = int(seen["n"]) + 1
				seen["apart"] = maxf(float(seen["apart"]), absf(pr.lead.pos.distance_to(pr.rear.pos) - Moving.SLING_GAP))
				seen["rear"] = seen["rear"] or pr.rear.anim == "carry_pair")
		_ok(arrived and float(g.res["tarah"]) - t0 >= pr.n - 0.01 and seen["rear"] and float(seen["apart"]) < 0.3 and int(seen["n"]) > 10,
			"they walk to the stores one behind the other (never more than %.2f off their pole's length) and set down all %s beams there" % [seen["apart"], float(g.res["tarah"]) - t0])
	# ... and one alone as ever
	while shed.workers > 1:
		g.assign(shed, -1)
	shed.stock.erase("tarah")
	await _run(m, 3.0)
	shed.stock["tarah"] = beam * SiteStock.PILE
	var slings1 := mv.slings
	var lone: Array = [null]
	await _until(m, 120.0, func() -> bool:
		for u in a.folk:
			if u.work == shed and u.state == "haul" and u.loot > 0.0:
				lone[0] = u
				return true
		return false)
	var lu: Agents.Unit = lone[0]
	_ok(lu != null and mv.slings == slings1 and is_equal_approx(lu.loot, beam * SiteStock.LOAD) and lu.bear != "carry_pair", "with one worker there, nobody else is pressed to the pole: one carries %s beams on the shoulder" % (lu.loot if lu != null else 0.0))
	shed.stock.erase("tarah")
	# the loaded sampan
	var lane_site := farm0
	if lane_site != null:
		var plain := g.arrives(lane_site)
		var eff0 := g.haul_eff(lane_site)
		var had_lanes := g.terrain.ferry.duplicate()
		if g.terrain.ferry.is_empty():
			g.terrain.ferry[Vector2i(-9, -9)] = 1   # (this place has no lanes: one far out at sea, so that the question is asked at all)
		mv._lane[lane_site.uid] = true              # ... and the farm's way is taken to cross it
		var unit := g.piles.unit(lane_site)
		var keep: Dictionary = lane_site.stock.duplicate()
		lane_site.stock["padi"] = unit * SiteStock.PILE
		var big := g.piles.load_of(lane_site)
		var u2: Agents.Unit = _carriers(g, [["melayu", false]])[0]
		a.take(u2)
		a._carry(u2, lane_site, "padi", big, g.find("istana"))
		var boat := mv.sampan("ferry_boat", u2)
		u2.afloat = true
		a._dress(u2)
		var rg: Anim.Rig = u2.node.get_meta(&"rig")
		var in_boat: bool = rg.fixed[Anim.SLOTS.find("prop")] == boat and rg.fixed[Anim.SLOTS.find(Cargo.slot(u2.pack))] != Cargo.item(u2.pack)
		var made := ModelsMoving.sampan(Cargo.look("padi", lane_site.id))
		u2.afloat = false
		u2.loot = 0.0
		u2.pack = ""
		u2.state = "idle"
		var empty := mv.sampan("ferry_boat", u2)
		_ok(is_equal_approx(big, unit * Moving.LANE_BATCHES) and boat.begins_with("ferry_boat/") and in_boat and made != null and made.get_surface_count() > 0 and empty == "ferry_boat",
			"a load that crosses a ferry lane is %d batches (%s rice) and lies in the sampan's bows (%s); who crosses with empty hands sits in the plain one" % [Moving.LANE_BATCHES, big, boat])
		_ok(g.arrives(lane_site) > plain * 1.05 and g.haul_eff(lane_site) > eff0, "and the farm's card counts the bigger loads: %.0f a minute reach the stores instead of %.0f" % [g.arrives(lane_site), plain])
		lane_site.stock = keep
		g.terrain.ferry = had_lanes
		mv._lane.clear()

	_timing("before 3")
	print("MOVING 3. the buffalo sledge")
	for b in g.blds.duplicate():   # the town's own pen is taken down first: the one beside the far farm is the one looked at
		if b.id == "kandang":
			g.demolish(b)
	mv._sync()
	var plot := _far_plot(g, "sawah", 12.0, 22.0)
	_ok(not plot.is_empty() and mv.sledges.is_empty(), "a plot for a rice field far from the stores, with room for a Livestock Pen beside it: %s" % [plot])
	if plot.is_empty():
		print("MOVING %d wrong" % _bad)
		return
	var farm := ReviewWood.built(g, "sawah", plot[0])
	ReviewWood.staff(g, farm)
	g.recompute()
	var unit := g.piles.unit(farm)
	Moving.off = true
	var window := float(m.arg("mwindow", str(WINDOW)))   # (--mwindow=<seconds>: a shorter look, for whoever is finding a fault)
	var foot := await _brought(m, farm, window, Callable(), 48.0)   # (nothing to look at: four steps of the game to a picture)
	Moving.off = false
	_timing("on foot")
	_ok(g.is_far(farm) and _tip(g.info_rows(farm), "tip_walk") and foot > 0.0, "the field is %.0f s from the stores: \"too far\", says its card; on foot its two farmers bring in %.0f rice in %.0f s (%.0f a minute)" % [farm.trip, foot, window, foot / window * 60.0])
	var pen := ReviewWood.built(g, "kandang", plot[1], 1)
	ReviewWood.staff(g, pen)
	g.recompute()
	mv._sync()
	_ok(_sledge_of(g, pen) == null and g.is_far(farm) and _tip(g.info_rows(pen), "tip_sledge_at2"), "a Livestock Pen of the first level beside it has no sledge, and its card says from which level it has")
	g._raise(pen)
	ReviewWood.staff(g, pen)
	g.recompute()
	mv._sync()
	var s := _sledge_of(g, pen)
	if s != null:
		s.rest = 99.0
	await _run(m, 0.6)   # (a card says what the last step of the game found)
	var silent: bool = s != null and mv.served.get(farm.uid) == s and not g.is_far(farm) and not _tip(g.info_rows(farm), "tip_walk") and g.status_row(farm).get("tip", "") != "far" and _tip(g.info_rows(pen), "tip_sledge")
	_ok(silent, "raised to the second level it has one, and the field's \"too far\" falls silent%s" % ("" if silent else ": %s" % [[s != null, mv.served.get(farm.uid) == s, g.is_far(farm), _tip(g.info_rows(farm), "tip_walk"), g.status_row(farm).get("tip", ""), _tip(g.info_rows(pen), "tip_sledge")]]))
	if s == null:
		print("MOVING %d wrong" % _bad)
		return
	_only(g, s, farm)
	g.firsts.seen.erase("sledge")
	var notes: Array = []
	var looks: Array = []
	var on_spot := func(text: String, _k: int, _w: Callable) -> void: notes.append(text)
	var on_glance := func(where: Callable) -> void: looks.append(where)
	g.spot.connect(on_spot)
	g.firsts.glance.connect(on_glance)
	var w := {"states": {}, "full": 0.0, "fast": 0.0, "grass": 0.0, "on_grass": 0.0, "solid": 0, "two": 0, "door": 9.0, "lifts_up": 0, "lifts_down": 0, "rode": false, "led": false, "low": false, "pen_eff": 0.0, "pen_n": 0, "row": 0, "why": {}, "clock": 0.0, "just_in": false, "last": 0}
	var beast := PenBeast.of(pen)
	var by: Array = [null]      # somebody who is stood in its way, once, when it first hauls
	var near := {"d": 9.0, "stood": false, "past": false, "t": 0.0}
	var watch := func(dt: float) -> void:
		var st: Dictionary = w["states"]
		if by[0] == null and s.state == Sledge.HAUL and s.vel > 0.2 and s.left > 4.0:
			for u in a.folk:
				if u.director == null and not u.led and u.age == 1 and u.role == "villager" and u.loot <= 0.0 and u != s.driver and u.node.visible and u.state in ["idle", "work"] and u.work != farm and u.work != pen:
					by[0] = u
					break
			if by[0] != null:
				var u: Agents.Unit = by[0]
				u.director = m
				var k := s.ri
				var ahead := s.P
				var need := 1.3
				while k < s.route.size() and need > 0.0:
					var seg := s.route[k].distance_to(ahead)
					if seg >= need:
						ahead = ahead.lerp(s.route[k], need / seg)
						need = 0.0
					else:
						need -= seg
						ahead = s.route[k]
						k += 1
				var sv0 := Sledge._vec(s.SH)
				if ahead.distance_to(s.P) < 1.1 or _dist_seg(ahead, s.S - sv0 * Sledge.HALF, s.S + sv0 * Sledge.HALF) < 1.2:
					u.director = null   # (it is turning just here: a little later)
					by[0] = null
				else:
					u.pos = ahead
					u.vel = 0.0
					Engine.time_scale = 2.0   # (looked at closely)
		elif by[0] != null and (by[0] as Agents.Unit).director == m:
			var u: Agents.Unit = by[0]
			near["t"] = float(near["t"]) + dt
			a._place(u)
			mv.give_room(s)
			var p := Vector2(u.node.position.x, u.node.position.z)
			var hv := Sledge._vec(s.H)
			var sv := Sledge._vec(s.SH)
			var dn := minf(_dist_seg(p, s.P - hv * 0.3, s.P + hv * 0.42), _dist_seg(p, s.S - sv * Sledge.HALF, s.S + sv * Sledge.HALF))
			if dn < float(near["d"]):
				near["d"] = dn
				near["at"] = [float(near["t"]), s.name_of(), s.P, s.S, p, u.pos, s.vel, u.node.visible, mv._shoved.get(u, []), a.folk.has(u), u.held, hv, sv]
			near["stood"] = near["stood"] or (s.vel < 0.02 and s.P.distance_to(u.pos) < 1.0)
			near["past"] = (u.pos - s.S).dot(sv) < -0.9
			if near["past"] or float(near["t"]) > 30.0 or s.state != Sledge.HAUL:
				u.director = null
				Engine.time_scale = QUICK
		st[s.name_of()] = true
		w["clock"] = float(w["clock"]) + dt
		w["just_in"] = int(w["last"]) == Sledge.UNLOAD and s.state != Sledge.UNLOAD   # (a load has just gone into the stores)
		w["last"] = s.state
		if s.state == Sledge.PARKED:
			(w["why"] as Dictionary)[s.why_not(farm)] = true
		w["full"] = maxf(float(w["full"]), s.aboard / maxf(s.q, 0.001))
		w["row"] = maxi(int(w["row"]), s.runs)
		if s.state in [Sledge.OUT, Sledge.HAUL, Sledge.HOME]:
			w["fast"] = maxf(float(w["fast"]), s.vel)
			w["on_grass"] = float(w["on_grass"]) + dt if g.road_at(Sledge._tile(s.P)) == null else 0.0
			if float(w["on_grass"]) > 2.0:   # (well out on the grass: it has had time to slow down)
				w["grass"] = maxf(float(w["grass"]), s.vel)
			if g.grid.is_point_solid(Sledge._tile(s.P)):
				w["solid"] = int(w["solid"]) + 1
				if not w.has("solid_at"):
					var ob: Game.Bld = g.occ.get(Sledge._tile(s.P))
					w["solid_at"] = [s.name_of(), s.P, ob.id if ob != null else "-", s.left, s.stop]
			w["rode"] = w["rode"] or (s.riding and s.driver != null and s.driver.anim == "sledge_ride")
			w["led"] = w["led"] or (s.driver != null and s.driver.anim == "sledge_lead")
		if s.state in [Sledge.LOAD, Sledge.UNLOAD]:
			for d: Vector2 in [g.door(s.src), g.door(s.dst)]:
				w["door"] = minf(float(w["door"]), minf(d.distance_to(s.P), d.distance_to(s.S)))
			if s.state == Sledge.LOAD:
				w["lifts_up"] = maxi(int(w["lifts_up"]), s.lifts)
			else:
				w["lifts_down"] = maxi(int(w["lifts_down"]), s.lifts)
		var away := PenBeast.of(pen) != null and PenBeast.of(pen).is_away()
		if away != (s.state >= Sledge.EXIT and s.state <= Sledge.TAKE_OFF) and s.state != Sledge.IN:
			w["two"] = int(w["two"]) + 1   # (the pen's animal in its yard AND before the sledge, or in neither place)
		if s.state != Sledge.PARKED and g.phase() == "work":
			w["pen_eff"] = float(w["pen_eff"]) + pen.eff
			w["pen_n"] = int(w["pen_n"]) + 1
	s.rest = 1.0
	# (the sledge brings its rice in by the load: it is watched until a load has gone in, so that whole trips are counted)
	var sledged := await _brought(m, farm, window * 1.5, watch, QUICK, 3.0, func() -> bool: return float(w["clock"]) >= window * 0.8 and bool(w["just_in"]))
	var took := _took
	var foot_rate := foot / window * 60.0
	var sledge_rate := sledged / maxf(took, 1.0) * 60.0
	Engine.time_scale = 1.0
	if by[0] != null and (by[0] as Agents.Unit).director == m:
		(by[0] as Agents.Unit).director = null
	_timing("by sledge")
	var st: Dictionary = w["states"]
	var all_states := true
	for nm: String in Sledge.NAMES:
		all_states = all_states and st.has(nm)
	_ok(sledge_rate > foot_rate * 1.05 and s.trips >= 2 and s.carried > 0.0 and int(w["row"]) <= Sledge.RUNS, "with the sledge %.0f rice a minute reach the stores instead of %.0f on foot (%.0f rice in %.0f s: %d loads, %.0f rice, by sledge, the rest on the farmers' shoulders)%s" % [sledge_rate, foot_rate, sledged, took, s.trips, s.carried, "" if s.trips >= 2 else " (while it stood at home: %s)" % [(w["why"] as Dictionary).keys()]])
	_ok(all_states and beast != null and int(w["two"]) == 0, "the pen's own buffalo is called to the yoke, put to the sledge, goes out, is loaded, hauls, is unloaded, comes home and is let into its yard again; it is never in two places")
	var walk_pace := D.WALK * Agents.EASE
	_ok(float(w["grass"]) > walk_pace * 0.4 and float(w["grass"]) <= walk_pace * Sledge.PACE_GRASS + 0.01 and float(w["fast"]) <= walk_pace + 0.01 and Sledge.PACE_GRASS < Sledge.PACE_PATH and is_equal_approx(Sledge.PACE_PATH, 0.67) and Sledge.PACE_ROAD == 1.0,
		"over grass it plods at %.2f of a walker's pace (%.2f on a path, a walker's pace only on a good road; the most it went here: %.2f)" % [float(w["grass"]) / walk_pace, Sledge.PACE_PATH, float(w["fast"]) / walk_pace])
	_ok(int(w["solid"]) == 0 and float(w["door"]) >= 0.6, "it goes round every building, and where it stands to load and unload neither it nor the buffalo is nearer a door than %.2f tiles%s" % [float(w["door"]), "" if int(w["solid"]) == 0 else " (%d times on a tile that is built on, first: %s)" % [int(w["solid"]), w["solid_at"]]])
	_ok(w["led"] and (w["rode"] or s.homes == 0), "the driver walks at the buffalo's shoulder%s" % (", and rode the empty sledge home once" if w["rode"] else ""))
	_ok(notes.count(L.t("first_sledge")) == 1 and looks.size() == 1 and g.firsts.seen.has("sledge"), "the first trip was told once, with one glance at it (%d trips since)" % s.trips)
	_ok(int(w["pen_n"]) > 0 and float(w["pen_eff"]) / maxi(1, int(w["pen_n"])) >= 0.5, "the driver is one of the pen's own workers and still counts as at work there: the pen makes what it made")
	_ok(s.lost < 0.001, "nothing was lost on the way")
	_ok(near["stood"] and near["past"] and float(near["d"]) > 0.17, "somebody standing in its way: it waits, then goes on slowly while they are seen to step aside; nobody is drawn inside the buffalo or the sledge (never nearer than %.2f)%s" % [float(near["d"]), "" if near["stood"] and near["past"] and float(near["d"]) > 0.17 else " %s" % [near]])
	if m.arg("mstop") == "3":   # (--mstop=3: only as far as this, for whoever is finding a fault)
		print("MOVING stopped here, %d wrong so far" % _bad)
		return

	_timing("before 4")
	print("MOVING 4. taken away in the middle of a trip, and saved in the middle of one")
	s.pace_mul = 3.0   # (hurried from here on: what it does was looked at above)
	unit = g.piles.unit(farm)
	var row := {"most": 0, "full": 0.0}
	var fill := func(_dt: float) -> void:   # (a full pile lies waiting at the field whenever the sledge is not on its way in)
		g.res["padi"] = minf(float(g.res["padi"]), g.cap * 0.5)
		for q in g.moving.sledges:
			row["most"] = maxi(int(row["most"]), q.runs)
			row["full"] = maxf(float(row["full"]), q.aboard / maxf(q.q, 0.001))
			if q.state != Sledge.HAUL:
				q.rest = minf(q.rest, 1.0)
				farm.stock["padi"] = maxf(g.stock_of(farm, "padi"), unit * SiteStock.PILE)
	if s.state >= Sledge.HOME:   # (on its way home from the trips before: those are not the ones looked at)
		await _until(m, 120.0, func() -> bool: return s.state < Sledge.HOME, PACE)
	var on_again := await _until(m, 300.0, func() -> bool: return s.runs == Sledge.RUNS and s.state == Sledge.HOME, PACE, fill)
	_ok(on_again and int(row["most"]) == Sledge.RUNS, "more lies waiting when it has unloaded: it goes straight back for it, %d loads in a row; then the buffalo goes home for its rest" % int(row["most"]))
	_ok(is_equal_approx(float(row["full"]), Sledge.BATCHES) and s.last_up == 3 and s.last_down == 3, "a full sledge is %.0f batches (%.0f rice): %d lifts onto it at the pile, %d off it at the store" % [float(row["full"]), float(row["full"]) * s.q, s.last_up, s.last_down])
	var loaded := await _until(m, 300.0, func() -> bool: return s.state == Sledge.HAUL and s.src == farm and s.aboard >= unit * 2.0 and s.left > 3.0, PACE, fill)
	var on_board := s.aboard
	farm.stock["padi"] = unit   # (one batch lies there: there is room on the pile for more)
	var pile0 := g.stock_of(farm, "padi")
	var rice0 := float(g.res["padi"])
	var driver := s.driver
	var armful := _held(g, farm, "padi")   # (what people carry counts as lying there too: Agents.hands_for_save)
	var js: Dictionary = JSON.parse_string(g.save_text())
	var in_save := -1.0
	for e: Array in js["blds"]:
		if e[0] == "sawah" and int(e[2]) == farm.i and int(e[3]) == farm.j:
			in_save = float((e[8] as Dictionary).get("padi", 0.0))
	_ok(loaded and on_board > 0.0 and is_equal_approx(in_save, pile0 + on_board + armful), "a sledge with %.0f rice on board: in a save they lie on the field's pile (%.0f there, %.0f in people's arms, %.0f in the save)" % [on_board, pile0, armful, in_save])
	var back := floorf(float(D.cost("kandang", 0).get("padi", 0.0)) * 0.5)   # (what pulling a pen down gives back)
	g.demolish(pen)
	mv._sync()
	var pile1 := g.stock_of(farm, "padi")
	var rice1 := float(g.res["padi"])
	var all_back: bool = not mv.sledges.has(s) and s.lost < 0.001 and absf(pile1 + rice1 - (pile0 + rice0 + on_board + back)) < 0.01 and pile1 > pile0
	_ok(all_back, "the pen is pulled down under way: the sledge is gone at once and the rice is back (%.0f on the pile again, %.0f into the stores)%s" % [pile1 - pile0, rice1 - rice0 - back, "" if all_back else " %s" % [[mv.sledges.has(s), s.lost, on_board, pile0, pile1, rice0, rice1, back]]])
	await _run(m, 1.0, Callable(), 1.0)
	_ok(driver != null and driver.director == null and driver.state != "led" and not driver.held, "its driver is a villager like any other again")
	var by_hand := await _brought(m, farm, 60.0, Callable(), PACE, SiteStock.NEAR)
	_ok(by_hand > 0.0 and not mv.holds(farm) and g.is_far(farm), "and nothing waits for a sledge that is not there: the farmers carry as ever (%.0f rice in a minute), and the card says \"too far\" again" % by_hand)
	# moved
	pen = ReviewWood.built(g, "kandang", plot[1], 2)
	ReviewWood.staff(g, pen)
	g.recompute()
	mv._sync()
	s = _sledge_of(g, pen)
	if s != null:
		s.rest = 1.0
		s.pace_mul = 3.0
		_only(g, s, farm)
	var again := false
	if s != null:
		var s2 := s
		again = await _until(m, 300.0, func() -> bool: return s2.state == Sledge.HAUL and s2.src == farm and s2.aboard > 0.0 and s2.left > 3.0, PACE, fill)
	if again:
		var b0 := s.aboard
		var p0 := g.stock_of(farm, "padi")
		var r0 := float(g.res["padi"])
		var to := Vector2i(-1, -1)
		for dj in range(-6, 7):
			for di in range(-6, 7):
				if to.x < 0 and (absi(di) > 2 or absi(dj) > 2) and g.can_place("kandang", pen.i + di, pen.j + dj, pen) == "":
					to = Vector2i(pen.i + di, pen.j + dj)
		var went := to.x >= 0 and g.move(pen, to.x, to.y)
		mv.tick(0.0)
		var ended: bool = went and s.state == Sledge.PARKED and s.aboard == 0.0 and s.lost < 0.001 and absf(g.stock_of(farm, "padi") + float(g.res["padi"]) - (p0 + r0 + b0)) < 0.01 and PenBeast.of(pen) != null and not PenBeast.of(pen).is_away()
		for k in 12:   # (if its new gate opens onto something, on to another place: what follows wants a sledge that can set out)
			if s._gate_free():
				break
			var again_to := Vector2i(-1, -1)
			for dj in range(-8, 9):
				for di in range(-8, 9):
					if again_to.x < 0 and (absi(di) > 2 + k or absi(dj) > 2 + k) and g.can_place("kandang", pen.i + di, pen.j + dj, pen) == "":
						again_to = Vector2i(pen.i + di, pen.j + dj)
			if again_to.x < 0 or not g.move(pen, again_to.x, again_to.y):
				break
			mv.tick(0.0)
		_ok(ended, "the pen is moved under way (to %s): the trip ends, the %.0f rice lie on their pile again, the buffalo stands in its new yard%s" % [to, b0, "" if ended else " %s" % [[went, s.name_of(), s.aboard, s.lost, g.stock_of(farm, "padi"), p0, float(g.res["padi"]), r0, PenBeast.of(pen) != null]]])
	else:
		_ok(false, "a second sledge trip with a load (to move the pen under way)")
	# when the player asks for the pile, and when the sledge is busy
	if s != null:
		s.cancel()
		mv._sync()
		mv._share()
		farm.stock["padi"] = unit * 3.0
		s.rest = 0.0
		var held := mv.holds(farm)
		var asked := g.piles.ask(farm)
		var at_once: bool = held and asked and not mv.holds(farm) and g.load_of(farm) > 0.0
		_ok(at_once, "three batches lie at the field and the sledge is free to come: the farmers leave them to it; a tap on \"bring it in\" and they carry at once%s" % ("" if at_once else " %s" % [[held, asked, mv.holds(farm), g.load_of(farm), s.why_not(farm), mv.served.get(farm.uid) == s, g.piles.wanted("padi")]]))
		g.piles._asked.erase(farm.uid)
		farm.stock["padi"] = unit * (SiteStock.PILE - 1)
		_ok(not mv.holds(farm) and g.load_of(farm) > 0.0, "with five batches on the pile they do not wait for it either")
		farm.stock["padi"] = unit * 3.0
		g.hungry = true
		var when_hungry := mv.holds(farm)
		g.hungry = false
		s.state = Sledge.HAUL   # (as if under way with another site's load)
		s.src = g.find("istana")
		var when_busy := mv.holds(farm)
		s.state = Sledge.PARKED
		s.src = null
		_ok(not when_hungry and not when_busy, "nor when the kampung is hungry, nor while the sledge is busy elsewhere")

	_timing("before 5")
	print("MOVING 5. four sledges")
	var pens: Array = [pen]
	for k in 4:
		var sp := Demo.spot(g, "kandang")
		if sp.x >= 0:
			var more := ReviewWood.built(g, "kandang", sp, 2)
			ReviewWood.staff(g, more)
			pens.append(more)
	g.recompute()
	mv._sync()
	var lastp: Game.Bld = pens[pens.size() - 1]
	_ok(pens.size() == 5 and mv.sledges.size() == 4 and _sledge_of(g, lastp) == null and _tip(g.info_rows(lastp), "tip_sledge"), "five pens of the second level: four sledges, and the fifth pen's card says the kampung has its four")
	for k in range(pens.size() - 1, 0, -1):
		g.demolish(pens[k])
	g.recompute()
	mv._sync()
	_ok(mv.sledges.size() == 1, "four of them pulled down again: one sledge")

	_timing("before 6")
	print("MOVING 6. the Log Landing and the raft")
	g.res["kayu"] = g.cap * 0.4
	var rp := _raft_plot(g, true)
	_ok(Moving.river_map() and g.offered(Moving.LANDING) and g.can_build(Moving.LANDING) == "" and not rp.is_empty(), "this place has a river: the Log Landing is in the menu, and there is a bank for it upriver: %s" % [rp.slice(0, 1)])
	if rp.is_empty():
		print("MOVING %d wrong" % _bad)
		return
	var pond := Vector2i(-1, -1)
	var dry := Vector2i(-1, -1)
	for j in range(2, Terrain.N - 2):
		for i in range(2, Terrain.N - 2):
			if g.occ.has(Vector2i(i, j)) or not g.terrain.walkable(i, j):
				continue
			var why := g.can_place(Moving.LANDING, i, j)
			if pond.x < 0 and why == "need_river":
				pond = Vector2i(i, j)
			if dry.x < 0 and why == "need_water":
				dry = Vector2i(i, j)
	_ok(pond.x >= 0 and dry.x >= 0 and g.terrain.near_water(pond.x, pond.y, 1, 1) != Vector2i.ZERO, "it has to stand on the river's own bank: not by a pond or the sea (%s), not on dry land (%s)" % [pond, dry])
	var camp: Game.Bld = g.find("balak")
	var far_before := camp != null and mv.far_raw(camp)
	var at: Vector2i = rp[0]
	var landing := ReviewWood.built(g, Moving.LANDING, at)
	g.recompute()
	mv._sync()
	if (rp[1] as Vector2i).x >= 0:   # a camp of its own beside it (the town's camp is a long walk from this bank)
		camp = ReviewWood.built(g, "balak", rp[1])
		g.recompute()
		mv._sync()
	ReviewWood.staff(g, camp)
	g.recompute()
	var pl := mv.plan(landing)
	var route: PackedVector2Array = pl.get("route", PackedVector2Array())
	var down := route.size() >= 2
	var wet := true
	for k in range(1, route.size()):
		down = down and route[k].y >= route[k - 1].y - 0.0001
	for p: Vector2 in route:
		wet = wet and g.terrain.tile(int(floor(p.x)), int(floor(p.y))) == Terrain.WATER
	_ok(landing != null and landing.slots == 0 and pl.get("ok", false) and down and wet and (pl["moor"] as Vector2).y - (at.y + 0.5) >= Moving.MOOR_MIN and mv.landing_for(camp, "kayu", camp.drop) == landing,
		"a Log Landing at %s: a raft from there goes %d tiles down the river, never up it, to the bank at %s, %.0f s from the stores; the Lumber Camp at %d,%d (%.0f s from the stores) stacks its logs there"
		% [at, int((pl["moor"] as Vector2).y) - at.y, pl.get("land"), pl.get("walk", 0.0), camp.i, camp.j, camp.trip])
	await _run(m, 0.6)
	var counted: bool = _tip(g.info_rows(landing), "tip_stack") and not g.is_far(camp)
	_ok(counted, "its card counts the logs stacked there; the camp is not \"too far\"%s%s" % [" any more" if far_before else "", "" if counted else ": %s" % [[_tip(g.info_rows(landing), "tip_stack"), g.is_far(camp), camp.trip, mv._camp(camp)[1], mv.served.has(camp.uid), g.info_rows(landing)]]])
	g.firsts.seen.erase("raft")
	notes.clear()
	looks.clear()
	var sent0 := mv.rafts_sent
	var r := {"early": false, "most": 0.0}
	var first_load := await _until(m, 400.0, func() -> bool: return g.stock_of(landing, "kayu") >= 10.0)
	_ok(first_load and mv.rafts_sent == sent0, "the woodcutters lay their logs at the landing instead of walking to the stores (%.0f there)" % g.stock_of(landing, "kayu"))
	landing.stock["kayu"] = maxf(g.stock_of(landing, "kayu"), LogRaft.LOGS - 10.0)   # (twenty lie there: their next load makes thirty)
	r["most"] = g.stock_of(landing, "kayu")   # (counted from here: two loads may come in one after the other)
	var formed := await _until(m, 900.0, func() -> bool: return mv.rafts_sent > sent0, PACE, func(_dt: float) -> void:
		if mv.rafts_sent == sent0:
			r["most"] = maxf(float(r["most"]), g.stock_of(landing, "kayu")))
	var f: LogRaft = mv.rafts[mv.rafts.size() - 1] if formed and not mv.rafts.is_empty() else null
	_ok(f != null and float(r["most"]) >= LogRaft.LOGS - 10.0 and f.man != null and f.man.work != null and f.man.work.id == "balak", "at thirty logs a raft is begun, and one of the woodcutters is its raftsman")
	if f == null:
		print("MOVING %d wrong" % _bad)
		return
	var man := f.man
	var box: Array = [f]   # (when it has landed the raft is no more: what it did is in Moving.landed)
	var was: Dictionary = mv.landed.duplicate()
	var kayu0 := float(g.res["kayu"])
	var fr := {"states": {}, "dry": 0, "anims": {}, "held": false, "logs": 0.0, "save": -1.0}
	var blocker: Agents.Unit = null
	var follow := func(_dt: float) -> void:
		if not is_instance_valid(box[0]):
			return
		var q: LogRaft = box[0]
		(fr["states"] as Dictionary)[q.name_of()] = true
		fr["logs"] = maxf(float(fr["logs"]), q.n)
		if q.man != null:
			(fr["anims"] as Dictionary)[q.man.anim] = true
		if q.state == LogRaft.FLOAT and g.terrain.tile(int(floor(q.P.x)), int(floor(q.P.y))) != Terrain.WATER:
			fr["dry"] = int(fr["dry"]) + 1
	await _until(m, 120.0, func() -> bool: return f.state == LogRaft.FLOAT and f.floated > 1.5, 6.0, follow)
	# in a save the logs lie at the landing
	var logs_held := _held(g, landing, "kayu")
	var js2: Dictionary = JSON.parse_string(g.save_text())
	for e: Array in js2["blds"]:
		if e[0] == Moving.LANDING and int(e[2]) == landing.i and int(e[3]) == landing.j:
			fr["save"] = float((e[8] as Dictionary).get("kayu", 0.0))
	_ok(f.state == LogRaft.FLOAT and is_equal_approx(float(fr["save"]), g.stock_of(landing, "kayu") + f.cargo() + logs_held) and f.cargo() == LogRaft.LOGS, "the raft is on the river with %.0f logs; in a save they lie at the landing (with %.0f there and %.0f in people's arms %.0f)" % [f.cargo(), g.stock_of(landing, "kayu"), logs_held, float(fr["save"])])
	# a sampan crossing right ahead
	for u in a.folk:
		if u.director == null and not u.led and u.age == 1 and u.role == "villager" and u.loot <= 0.0 and u != man and u.node.visible and u.state in ["idle", "work"]:
			blocker = u
			break
	if blocker != null and f.state == LogRaft.FLOAT:
		blocker.director = m
		await _run(m, 0.2, Callable(), 1.0)
		blocker.pos = f.P + LogRaft._vec(f.H) * 1.3
		blocker.afloat = true
		var stopped := await _until(m, 12.0, func() -> bool: return f.vel < 0.03, 3.0, func(dt: float) -> void:
			follow.call(dt)
			blocker.pos = f.P + LogRaft._vec(f.H) * 1.0)
		var waiting := f.man != null and f.man.anim == "raft_wait"
		blocker.afloat = false
		blocker.director = null
		var went_on := await _until(m, 12.0, func() -> bool: return f.vel > 0.3 or f.state != LogRaft.FLOAT, 3.0, follow)
		_ok(stopped and waiting and went_on, "a sampan crossing right before it: the raftsman holds the raft back on his pole until it is past, then goes on")
	f = null
	var landed := await _until(m, 400.0, func() -> bool: return int(mv.landed["rafts"]) > int(was["rafts"]), PACE, follow)
	var floated := float(mv.landed["floated"]) - float(was["floated"])
	var brought := float(mv.landed["brought"]) - float(was["brought"])
	var sts: Dictionary = fr["states"]
	_ok(landed and sts.has("lash") and sts.has("push") and sts.has("float") and sts.has("moor") and sts.has("break") and sts.has("carry"), "it was lashed, pushed off, floated down, moored, broken up and carried in")
	_ok(float(mv.landed["upstream"]) == 0.0 and int(fr["dry"]) == 0 and floated > 3.0, "%.1f tiles on the water, none of them upstream, never over land" % floated)
	_ok(is_equal_approx(brought, LogRaft.LOGS) and float(mv.landed["lost"]) == 0.0 and float(g.res["kayu"]) - kayu0 >= LogRaft.LOGS - 10.01, "all %.0f logs reached the stores" % brought)
	var an: Dictionary = fr["anims"]
	_ok(an.has("raft_lash") and an.has("raft_push") and (an.has("pole_boat") or an.has("raft_fend")) and an.has("carry_log"), "the raftsman tied it, pushed off, poled and fended, and carried the logs in on his shoulder: %s" % [an.keys()])
	await _run(m, 15.0)
	_ok(man.director == null and man.work != null and man.work.id == "balak" and man.state != "led" and a.folk.has(man), "and is a woodcutter of his camp again (%s)" % man.state)
	_ok(notes.count(L.t("first_raft")) == 1 and looks.size() == 1, "the first raft was told once, with one glance at it")
	var asked: Callable = looks[0] if looks.size() == 1 else Callable()
	_ok(asked.is_valid() and asked.call() == Vector3.INF, "the raft is gone, and whoever asks its notice where it is gets an answer from somebody who is still there: nowhere")
	# two rafts at most; under a bridge; a landing below the stores
	var spot2 := Vector2i(-1, -1)
	var spot3 := Vector2i(-1, -1)
	var under := false
	var store2: Game.Bld = null
	var bridge_row := -1
	for t: Vector2i in g.terrain.bridge:
		if Terrain.river_dist(t.x + 0.5, t.y + 0.5) < 0.25 and t.y > at.y + 6 and (bridge_row < 0 or t.y < bridge_row):
			bridge_row = t.y
	if bridge_row > 0:   # a granary below the first bridge, so that a raft is worth its while to go under it
		var gs := Demo.spot(g, "gudang", Vector2((pl["land"] as Vector2).x + 1.0, bridge_row + 5.0))
		if gs.x >= 0:
			store2 = ReviewWood.built(g, "gudang", gs)
			g.recompute()
	for j in range(at.y + 2, Terrain.N - 8):
		for i in range(1, Terrain.N - 2):
			if not mv.landing_ok(i, j) or g.can_place(Moving.LANDING, i, j) != "":
				continue
			var p2 := mv._plan(i, j, Vector2(i + 0.5, j + 0.5))
			if not p2.get("ok", false):
				continue
			var goes_under := false
			for q: Vector2 in (p2["route"] as PackedVector2Array):
				goes_under = goes_under or g.terrain.bridge.has(Vector2i(int(floor(q.x)), int(floor(q.y))))
			if goes_under and not under:
				spot2 = Vector2i(i, j)
				under = true
			elif spot3.x < 0 and Vector2i(i, j) != spot2 and (spot2.x < 0 or absi(j - spot2.y) > 1 or absi(i - spot2.x) > 1):
				spot3 = Vector2i(i, j)
			if spot2.x < 0 and spot3.x >= 0 and j > at.y + 12:
				spot2 = spot3
				spot3 = Vector2i(-1, -1)
	var l2: Game.Bld = ReviewWood.built(g, Moving.LANDING, spot2) if spot2.x >= 0 else null
	var l3: Game.Bld = ReviewWood.built(g, Moving.LANDING, spot3) if spot3.x >= 0 else null
	g.recompute()
	_ok(l2 != null and l3 != null and under, "two more landings farther down (%s, %s); from one of them the raft goes under a bridge to a granary below it" % [spot2, spot3])
	if l2 != null and l3 != null:
		await _until(m, 400.0, func() -> bool: return mv.rafts.is_empty(), PACE, func(_dt: float) -> void:
			for q in mv.rafts:
				q.pace_mul = 3.0)   # (a raft the woodcutters have begun meanwhile: it lands first)
		for l: Game.Bld in [landing, l2, l3]:
			l.stock["kayu"] = LogRaft.LOGS
		var lim := {"most": 0, "ducked": false, "up": 0.0, "lost": 0.0, "brought": 0.0, "dry": 0, "stuck": 0.0, "third": -1}
		var sent1 := mv.rafts_sent
		was = mv.landed.duplicate()
		var all_in := await _until(m, 1500.0, func() -> bool: return mv.rafts_sent >= sent1 + 3 and int(mv.landed["rafts"]) >= int(was["rafts"]) + 3 and mv.rafts.is_empty(), PACE, func(_dt: float) -> void:
			lim["most"] = maxi(int(lim["most"]), mv.rafts.size())
			if int(lim["third"]) < 0 and mv.rafts_sent >= sent1 + 3:
				lim["third"] = int(mv.landed["rafts"]) - int(was["rafts"])   # (how many had landed when the third was begun)
			for q in mv.rafts:
				q.pace_mul = 3.0
				if q.state == LogRaft.FLOAT:
					if g.terrain.bridge.has(Sledge._tile(q.P)):
						lim["ducked"] = lim["ducked"] or (q.man != null and q.man.anim == "raft_duck")
					if g.terrain.tile(int(floor(q.P.x)), int(floor(q.P.y))) != Terrain.WATER:
						lim["dry"] = int(lim["dry"]) + 1)
		lim["up"] = float(mv.landed["upstream"])
		lim["lost"] = float(mv.landed["lost"])
		lim["brought"] = float(mv.landed["brought"]) - float(was["brought"])
		_ok(all_in and int(lim["most"]) == Moving.MAX_RAFTS and int(lim["third"]) >= 1, "thirty logs at each of three landings: never more than two rafts on the river, the third is lashed when one has landed%s" % ("" if all_in and int(lim["most"]) == Moving.MAX_RAFTS and int(lim["third"]) >= 1 else " %s" % [[all_in, lim, mv.rafts_sent - sent1, mv.rafts.size()]]))
		_ok(float(lim["up"]) == 0.0 and float(lim["lost"]) == 0.0 and float(lim["brought"]) >= LogRaft.LOGS * 3.0 - 0.01 and int(lim["dry"]) == 0, "all three came down the river (never up it) and their logs into the stores: %.0f" % float(lim["brought"]))
		_ok(lim["ducked"] or not under, "under the bridge the raftsman goes down on his heels with the pole laid flat")
	# a landing below every store: no raft from there
	var low := Vector2i(-1, -1)
	for j in range(Terrain.N - 3, at.y, -1):
		for i in range(1, Terrain.N - 2):
			if low.x < 0 and mv.landing_ok(i, j) and g.can_place(Moving.LANDING, i, j) == "" and not mv._plan(i, j, Vector2(i + 0.5, j + 0.5)).get("ok", false):
				low = Vector2i(i, j)
	if low.x >= 0:
		var l4 := ReviewWood.built(g, Moving.LANDING, low)
		g.recompute()
		mv._sync()
		l4.stock["kayu"] = 10.0
		var low_raft := {"any": false}
		var k0 := float(g.res["kayu"])
		var carried := await _until(m, 120.0, func() -> bool: return g.stock_of(l4, "kayu") < 0.5, PACE, func(_dt: float) -> void:
			for q in mv.rafts:
				low_raft["any"] = low_raft["any"] or q.landing == l4)
		_ok(not mv.plan(l4).get("ok", false) and _tip(g.info_rows(l4), "tip_no_raft") and mv.landing_for(camp, "kayu", camp.drop) != l4 and carried and not low_raft["any"],
			"a landing down at %s, below every store: no raft goes from there (its card says why), no camp stacks there, and the 10 logs put there are carried in on foot (%+.0f in the stores)" % [low, float(g.res["kayu"]) - k0])
	else:
		_ok(true, "(every bank of this river lies above a store)")

	_timing("before 7")
	print("MOVING 7. an old save, and a short run")
	var stuck := 0
	for q in mv.sledges:
		stuck += int(q.state != Sledge.PARKED and q.t > 320.0)
	for q in mv.rafts:
		stuck += int(q.t > 320.0)
	_ok(stuck == 0 and mv.rafts.size() <= Moving.MAX_RAFTS and mv.pairs.size() <= 1, "nothing is stuck: no sledge and no raft long in one state")
	var n_blds := g.blds.size()
	var n_land := g.count(Moving.LANDING)
	var n_pens := 0
	for b in g.blds:
		n_pens += int(b.id == "kandang" and b.lvl >= 2)
	var old: Dictionary = JSON.parse_string(g.save_text())
	var kept: Array = []
	for e: Array in old["blds"]:
		if e[0] != Moving.LANDING:
			kept.append(e)
	old["blds"] = kept
	var fs: Array = old.get("firsts", [])
	fs.erase("sledge")
	fs.erase("raft")
	if fs.is_empty():
		old.erase("firsts")
	else:
		old["firsts"] = fs
	var save_off := Game.SAVE_OFF
	Game.SAVE_OFF = false
	var wrote := SaveFile.write(JSON.stringify(old))
	g._unload()
	var read := g.load_game()
	Game.SAVE_OFF = save_off
	mv = g.moving
	a = g.agents
	_calm(g)
	g.sky.t = 0.3
	g.sky.speed = 0.0
	await _run(m, 3.0, Callable(), 1.0)
	_ok(wrote and read and g.blds.size() == n_blds - n_land and g.count(Moving.LANDING) == 0 and mv.rafts.is_empty(), "a save from before all this loads: %d buildings, no landing, no raft" % g.blds.size())
	var parked := true
	for q in mv.sledges:
		parked = parked and q.state == Sledge.PARKED and q.aboard == 0.0 and q.driver == null
	_ok(mv.sledges.size() == mini(n_pens, Moving.MAX_SLEDGES) and n_pens > 0 and parked and not g.firsts.seen.has("sledge"), "its Livestock Pens of the second level have their sledges, each at home by its fence; the first trip is still to be told")
	# a short run: none of it
	var site: Game.Bld = g.find("sawah")
	var was_run := g.run
	var far_plain := mv.far_raw(site)
	g.run = Cabaran.new()
	mv._sync()
	var kd := _carriers(g, [["kadazan", true]])
	var plain_way := true
	if not kd.is_empty():
		var u3: Agents.Unit = kd[0]
		a.take(u3)
		a._carry(u3, site, "padi", 20.0, g.find("istana"))
		plain_way = Cargo.way_of(u3.pack) <= 2
		u3.loot = 0.0
		u3.pack = ""
		u3.state = "idle"
	g.terrain.ferry[Vector2i(-9, -9)] = 1
	mv._lane[site.uid] = true
	var in_run := not mv.on() and mv.sledges.is_empty() and not g.offered(Moving.LANDING) and mv.batches(site, 2) == 2 and mv.haul_share(site) == 1.0 and g.is_far(site) == far_plain and not mv.holds(site) \
		and mv.sampan("ferry_boat", kd[0] if not kd.is_empty() else a.folk[0]) == "ferry_boat" and plain_way and mv.rows(site).is_empty() and mv.landing_for(site, "kayu", site.drop) == site.drop
	g.terrain.ferry.erase(Vector2i(-9, -9))
	mv._lane.clear()
	g.firsts.seen.erase("sledge")
	g.firsts.moved("sledge", func() -> Vector3: return Vector3.ZERO)
	in_run = in_run and not g.firsts.seen.has("sledge")
	g.run = was_run
	_ok(in_run, "in a short run there is none of it: no sledge, no Log Landing in the menu, loads of two batches, no back baskets, no loaded sampan, no notes")
	mv._sync()
	_ok(mv.sledges.size() == mini(n_pens, Moving.MAX_SLEDGES), "back in one's own kampung the sledges stand by their pens again")
	if g.spot.is_connected(on_spot):
		g.spot.disconnect(on_spot)
	if g.firsts.glance.is_connected(on_glance):
		g.firsts.glance.disconnect(on_glance)
	Sledge.ROOM_ALWAYS = false
	Moving.off = was_off
	L.lang = was_lang
	_timing("the end")
	print("MOVING all well" if _bad == 0 else "MOVING %d wrong" % _bad)
