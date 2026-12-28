class_name ReviewStock
extends RefCounted
## Review and check of the goods lying at the work sites (SiteStock).
##   --stock=<pieces>   every maker's pile set to that many pieces, for a picture
##   --check=stock      the piles against the stock, why each load went, a day's totals, move, raise, pull down, save

static var _bad := 0

static func _ok(good: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if good else "FAIL", what])
	if not good:
		_bad += 1

## Review: `n` batches lying at every maker (--stock=3), or 0..6 in turn over the makers (--stock=mix).
static func pose(m: Node, how: String) -> void:
	var g: Game = m.game
	var k := 0
	for b in g.blds:
		if not SiteStock.has_pile(b.id):
			continue
		var n := (k * 5 + 2) % 7 if how == "mix" else int(how)
		k += 1
		b.stock[g.out_res(b)] = g.batch(b) * n
		g.piles.show(b)

## The kampung runs for `secs` of its own time (fast), `each` called on every frame.
static func _run(m: Node, secs: float, each := Callable()) -> void:
	var t := 0.0
	Engine.time_scale = 6.0
	while t < secs:
		t += await Review._frame(m)
		if each.is_valid() and each.call():
			break
	Engine.time_scale = 1.0

static func _makers(g: Game) -> Array:
	var l: Array = []
	for b in g.blds:
		if SiteStock.has_pile(b.id):
			l.append(b)
	return l

## Daylight, dry, everybody well, and plenty of everything in the stores (so that nothing asks).
static func _calm(g: Game, share := 0.6) -> void:
	g.sky.raining = false
	g.sky.next_rain = 99999.0
	g.sky.t = 0.3
	for r: String in g.res:
		if r != "emas":
			g.res[r] = g.cap * share

static func _loads(g: Game, from: int, why: String, r := "") -> Array:
	var l: Array = []
	for k in range(from, g.piles.log.size()):
		var e: Array = g.piles.log[k]
		if e[2] == why and (r == "" or e[1] == r):
			l.append(e)
	return l

## The pile is the stock, at every maker, every level, every number of pieces, turned any way: one mesh of one
## surface on the building's own node, on its own plot, off the door and the paths.
static func _seen(m: Node) -> void:
	var g: Game = m.game
	var kinds := {}
	var worst := 0.0
	var tris := 0
	for b: Game.Bld in _makers(g):
		if kinds.has(b.id):
			continue
		kinds[b.id] = true
		var lvl0 := b.lvl
		var r := g.out_res(b)
		var had: float = g.stock_of(b)
		for lvl in range(1, D.max_lvl(b.id) + 1):
			b.lvl = lvl
			g._make_node(b)
			_ok(SiteStock.of(b) == null, "%s %d: a new node has no pile until the stock is looked at" % [b.id, lvl]) if lvl == 1 else null
			for n in range(0, SiteStock.PILE + 1):
				b.stock[r] = g.batch(b) * n
				if n == 0:
					b.stock.erase(r)
				g.piles.show(b)
				var mi := SiteStock.of(b)
				var good := (mi == null and n == 0) or (mi != null and int(mi.get_meta("n")) == n and (mi.mesh == null) == (n == 0))
				if good and n > 0:
					good = mi.mesh.get_surface_count() == 1 and mi.get_parent() == b.node
					tris = maxi(tris, mi.mesh.surface_get_array_index_len(0) / 3)
					# on the plot (in the model's own frame), a little over its edge at the most
					var box: AABB = mi.transform * mi.mesh.get_aabb()
					var pl := b.plan()
					var over := maxf(maxf(-box.position.x, -box.position.z), maxf(box.end.x - pl.x, box.end.z - pl.y))
					worst = maxf(worst, over)
					if over > 0.16:
						good = false
						print("    %s %d: %d pieces reach %.2f over the plot" % [b.id, lvl, n, over])
				if not good:
					_ok(false, "%s level %d: %d batches in stock, pile %s" % [b.id, lvl, n, "missing" if mi == null else "of %d, %d surfaces" % [int(mi.get_meta("n")), mi.mesh.get_surface_count() if mi.mesh != null else 0]])
					break
		# the same mesh again for the same number: nothing is built twice
		var m3 := SiteStock.mesh(Cargo.look(r, b.id), 3, SiteStock.row(b.id))
		_ok(m3 == SiteStock.mesh(Cargo.look(r, b.id), 3, SiteStock.row(b.id)), "%s: three pieces are one mesh, made once" % b.id)
		# turned every way it can be: the pile goes round with it, and never lies on the door or a path
		b.lvl = lvl0
		g._make_node(b)
		b.stock[r] = g.batch(b) * SiteStock.PILE
		var turns := 0
		for q in 4:
			g.piles.show(b)
			var mi := SiteStock.of(b)
			if mi == null:
				_ok(false, "%s turned %d: no pile" % [b.id, b.turn])
				break
			var at: Vector3 = b.node.transform * mi.position
			var d := g.door(b)
			var tile := Vector2i(floori(at.x), floori(at.z))
			var own: bool = g.occ.get(tile) == b
			var free := Vector2(at.x, at.z).distance_to(d) > 0.45 and g.road_at(tile) == null
			if not (own and free):
				_ok(false, "%s turned %d: the pile at %.2f,%.2f is %s (door %.2f,%.2f)" % [b.id, b.turn, at.x, at.z, "off its plot" if not own else "in the way", d.x, d.y])
			if not g.turn(b):
				break
			turns += 1
		print("    %s: levels 1..%d, 0..%d pieces, %d turns" % [b.id, D.max_lvl(b.id), SiteStock.PILE, turns])
		if had > 0.0:
			b.stock[r] = had
		else:
			b.stock.erase(r)
		g.piles.show(b)
	_ok(kinds.size() >= 9, "%d kinds of maker seen: %s" % [kinds.size(), " ".join(kinds.keys())])
	print("    a pile reaches at most %.2f over its plot; the biggest is %d triangles" % [worst, tris])

## Nothing is carried unless something asks; each reason happens, and then it is a proper load.
static func _asks(m: Node) -> void:
	var g: Game = m.game
	_calm(g)
	_ok(g.piles.on(), "the pulling is in force in the kampung")
	for b: Game.Bld in _makers(g):
		b.stock[g.out_res(b)] = g.batch(b) * (2 if g.out_res(b) != "emas" else 0)
		b.prog = 0.0
	var from := g.piles.log.size()
	await _run(m, 14.0)
	var went := 0
	for k in range(from, g.piles.log.size()):
		var e: Array = g.piles.log[k]
		if e[1] != "emas" and e[2] != "short":
			went += 1
			print("    carried without need: ", e)
	_ok(went == 0, "two batches lying everywhere, plenty in the stores: nothing is carried (%d loads)" % went)
	_ok(not g.piles.carried.has("none") and not g.piles.carried.has("push"), "no load without a reason: %s" % str(g.piles.carried))
	# c. the pile nearly full
	_calm(g)
	for b: Game.Bld in _makers(g):
		if g.out_res(b) != "emas":
			b.stock[g.out_res(b)] = g.batch(b) * SiteStock.NEAR
	from = g.piles.log.size()
	await _run(m, 30.0, func() -> bool: return _loads(g, from, "full").size() >= 6)
	var full := _loads(g, from, "full")
	var small := 0
	for e: Array in full:
		if e[3] < SiteStock.LOAD - 0.05:
			small += 1
	_ok(full.size() >= 6 and small == 0, "nearly full: %d loads went, each of %d batches (%d smaller)" % [full.size(), SiteStock.LOAD, small])
	# b. the stores are low
	_calm(g)
	var field: Game.Bld = null
	for b: Game.Bld in _makers(g):
		b.stock[g.out_res(b)] = g.batch(b) if g.out_res(b) != "emas" else 0.0
		if b.id == "sawah" and b.workers > 0 and field == null:
			field = b
	from = g.piles.log.size()
	await _run(m, 10.0)
	_ok(_loads(g, from, "store", "padi").is_empty() and _loads(g, from, "full", "padi").is_empty(), "one batch of rice at every field, plenty in the stores: it waits")
	g.res["padi"] = 0.0
	from = g.piles.log.size()
	await _run(m, 40.0, func() -> bool: return _loads(g, from, "store", "padi").size() >= 2)
	_ok(_loads(g, from, "store", "padi").size() >= 2, "the stores run out of rice: %d loads set off for them" % _loads(g, from, "store", "padi").size())
	await _run(m, 40.0, func() -> bool: return float(g.res["padi"]) >= 20.0)
	_ok(float(g.res["padi"]) >= 20.0, "and the rice arrives: %d in the stores" % int(g.res["padi"]))
	# a. a workshop short of an ingredient: straight from the maker's pile
	_calm(g)
	var shop: Game.Bld = null
	for b: Game.Bld in g.blds:
		if D.B[b.id].get("in", {}).has("rempah") and b.workers > 0 and b.from != null:
			shop = b
			break
	if shop == null:
		_ok(false, "no workshop that uses spice in the test city")
	else:
		g.res["rempah"] = 0.0
		shop.stock.erase("rempah")
		shop.fetch_t = 0.0
		for b: Game.Bld in _makers(g):
			if g.out_res(b) == "rempah":
				b.stock["rempah"] = g.batch(b) * 3
				while b.workers > 0:   # (the gardeners are sent home, so that only the workshop comes for it)
					g.assign(b, -1)
		from = g.piles.log.size()
		await _run(m, 60.0, func() -> bool: return g.stock_of(shop, "rempah") >= 1.0)
		_ok(not _loads(g, from, "short", "rempah").is_empty() and g.stock_of(shop, "rempah") >= 1.0,
			"%s short of spice, none in the stores: %d loads straight from the garden's pile, %d now in the workshop" % [shop.id, _loads(g, from, "short", "rempah").size(), int(g.stock_of(shop, "rempah"))])
		for b: Game.Bld in _makers(g):
			if g.out_res(b) == "rempah":
				while b.workers < b.slots and g.assign(b, 1) == "":
					pass
	# c. the player taps "bring it in", on the panel
	_calm(g)
	var jetty: Game.Bld = null
	for b: Game.Bld in _makers(g):
		if g.out_res(b) != "emas":
			b.stock[g.out_res(b)] = g.batch(b)
			b.prog = 0.0
		if b.id == "jeti" and b.workers > 0 and jetty == null:
			jetty = b
	if jetty == null:
		_ok(false, "no jetty at work in the test city")
		return
	m.ui.open_info(jetty)
	await Review._frame(m)
	var btn: Button = null
	for c: Node in m.ui.sheet_body.get_children():
		if c is Button and c.has_meta("key") and c.get_meta("key") == "bring_in":
			btn = c
	_ok(btn != null and not btn.disabled and btn.size.y >= 44.0 and btn.text == L.t("bring_in"), "the jetty's panel has a \"%s\" button, big enough for a thumb" % L.t("bring_in"))
	var rows: Array = m.ui.rows_for(jetty)
	var bar := false
	for r: Dictionary in rows:
		if r.get("icon", "") == "ikan" and m.ui.frac_of(str(r.get("text", ""))) >= 0.0 and r.get("tip", "") == "tip_stock":
			bar = true
	_ok(bar, "and its stock as a bar with the fish beside it")
	from = g.piles.log.size()
	if btn != null:
		btn.pressed.emit()
	await _run(m, 30.0, func() -> bool: return not _loads(g, from, "asked").is_empty())
	var asked := _loads(g, from, "asked")
	_ok(asked.size() == 1 and int(asked[0][0]) == jetty.uid, "tapped: the catch is taken up (%d load%s)" % [asked.size(), "" if asked.size() == 1 else "s"])
	await Review._frame(m)
	m.ui.close_sheet() if m.ui.has_method("close_sheet") else null

## A whole day: what is made lies there or is taken up, what is taken up arrives; nobody stands idle for want of room.
static func _day(m: Node) -> void:
	var g: Game = m.game
	g.cap = maxi(g.cap, 20000)   # (nothing may be turned away at the stores' door: every unit is followed)
	_calm(g, 0.35)
	for u: Agents.Unit in g.agents.folk:
		if u.loot > 0.0:
			g.agents._drop_load(u)
	var goods := ["padi", "ikan", "rempah", "timah", "cili", "air"]
	var lie0 := {}
	var made0 := {}
	var taken0 := {}
	var got0 := {}
	var dir0 := {}
	for r: String in goods:
		lie0[r] = g.piles.lying(r)
		made0[r] = float(g.piles.made.get(r, 0.0))
		taken0[r] = float(g.piles.taken.get(r, 0.0))
		got0[r] = float(g.piles.home.get(r, 0.0))
		dir0[r] = float(g.piles.direct.get(r, 0.0))
	var from := g.piles.log.size()
	var stuck := {}
	var most := 0
	var day0 := g.day
	var t := [0.0]
	var seen := [0]
	await _run(m, DaySky.DAY_LEN * 1.02, func() -> bool:
		var now := 0
		g.cap = maxi(g.cap, 20000)   # (the room is counted afresh whenever something is built)
		for b: Game.Bld in g.blds:
			if SiteStock.has_pile(b.id) and b.workers > 0 and b.idle_reason == "stock_full":
				stuck[b.uid] = float(stuck.get(b.uid, 0.0)) + m.get_process_delta_time()
			if SiteStock.has_pile(b.id) and g.piles.pieces(b) > 0:
				now += 1
		seen[0] = maxi(seen[0], now)
		return false)
	var worst := 0.0
	for k: int in stuck:
		worst = maxf(worst, float(stuck[k]))
	_ok(g.day > day0, "a day has gone by (day %d)" % g.day)
	_ok(worst < 20.0, "no site stood still for want of room for more than %.0f s in the day" % worst)
	for r: String in goods:
		var made := float(g.piles.made.get(r, 0.0)) - float(made0[r])
		var taken := float(g.piles.taken.get(r, 0.0)) - float(taken0[r])
		var got := float(g.piles.home.get(r, 0.0)) - float(got0[r])
		var straight := float(g.piles.direct.get(r, 0.0)) - float(dir0[r])
		var hand := 0.0
		for u: Agents.Unit in g.agents.folk:
			if u.loot > 0.0 and u.cargo == r and u.src != null and SiteStock.has_pile(u.src.id) and g.out_res(u.src) == r:
				hand += u.loot
		var lie: float = g.piles.lying(r) - float(lie0[r])
		_ok(absf(made - lie - taken) < 0.5 and absf(taken - got - hand - straight) < 0.5, "%s: made %d = lying %+d + taken up %d;  taken up %d = in the stores %d + in hand %d + straight to a workshop %d" % [r, int(round(made)), int(round(lie)), int(round(taken)), int(round(taken)), int(round(got)), int(round(hand)), int(round(straight))])
	var why := {}
	for k in range(from, g.piles.log.size()):
		why[g.piles.log[k][2]] = int(why.get(g.piles.log[k][2], 0)) + 1
	_ok(not why.has("none") and not why.has("push"), "every load of the day had its reason: %s" % str(why))
	_ok(seen[0] >= 5, "goods were seen lying at %d sites at once" % seen[0])

## A big town at the end of its day: one draw call a building at the most, and a look at them all costs next to nothing.
static func _calls(m: Node) -> void:
	var g: Game = m.game
	# a big town: one draw call a building at the most, and nothing rebuilt while the stock stands
	var n := 0
	var calls := 0
	var tris := 0
	for b: Game.Bld in _makers(g):
		var mi := SiteStock.of(b)
		if mi != null and mi.mesh != null:
			n += 1
			calls += mi.mesh.get_surface_count()
			tris += mi.mesh.surface_get_array_index_len(0) / 3
	var us := Time.get_ticks_usec()
	for k in 100:
		g.piles._t = 0.0
		g.piles.tick(0.0)
	us = Time.get_ticks_usec() - us
	_ok(calls <= n, "%d piles in the test city, %d draw calls, %d triangles; a look at all %d makers costs %.3f ms" % [n, calls, tris, _makers(g).size(), us / 100000.0])


## Moved, raised, pulled down, saved and loaded: the stock stays what it was and the pile with it.
static func _kept(m: Node) -> void:
	var g: Game = m.game
	_calm(g)
	var b: Game.Bld = null
	for o: Game.Bld in _makers(g):
		if o.id == "kebun":
			b = o
	if b == null:
		_ok(false, "no spice garden in the test city")
		return
	var r := g.out_res(b)
	b.stock[r] = g.batch(b) * 3
	g.piles.show(b)
	var n0: float = g.stock_of(b)
	var to := Demo.spot(g, b.id)
	_ok(g.move(b, to.x, to.y), "the garden is moved to %d,%d" % [to.x, to.y])
	g.piles.show(b)
	var mi := SiteStock.of(b)
	_ok(absf(g.stock_of(b) - n0) < g.batch(b) + 0.01 and mi != null and mi.get_parent() == b.node and int(mi.get_meta("n")) == g.piles.pieces(b), "its goods and its pile went with it (%d pieces)" % g.piles.pieces(b))
	b.lvl = 1
	g._make_node(b)
	b.stock[r] = g.batch(b) * 3
	var per := g.batch(b)
	g._raise(b)
	g.piles.show(b)
	mi = SiteStock.of(b)
	_ok(absf(g.stock_of(b) - per * 3) < 0.01 and mi != null and int(mi.get_meta("n")) == g.piles.pieces(b) and g.piles.pieces(b) >= 1, "raised to level %d: the same %d units lie there, now %d pieces" % [b.lvl, int(g.stock_of(b)), g.piles.pieces(b)])
	# saved and loaded: as it was; and a save from before (three batches at the most) as it was
	Game.SAVE_OFF = false
	var want := {}
	for o: Game.Bld in _makers(g):
		o.stock[g.out_res(o)] = g.batch(o) * (1 + (o.i + o.j) % 3)
		want[Vector2i(o.i, o.j)] = g.stock_of(o)
	var total := 0.0
	for r2: String in g.res:
		total += float(g.res[r2])
	g.save_game()
	for o in g.blds:
		if o.node:
			o.node.queue_free()
	g.blds.clear()
	g.occ.clear()
	g.agents.clear_all()
	g.agents.folk.clear()
	_ok(g.load_game(), "saved and loaded")
	var same := 0
	var total2 := 0.0
	for r2: String in g.res:
		total2 += float(g.res[r2])
	for o: Game.Bld in _makers(g):
		g.piles.show(o)
		if absf(g.stock_of(o) - float(want.get(Vector2i(o.i, o.j), -1.0))) < 0.01 and SiteStock.of(o) != null and int(SiteStock.of(o).get_meta("n")) == g.piles.pieces(o):
			same += 1
	_ok(same == want.size() and absf(total - total2) < 1.0, "%d of %d sites hold what they held, with their piles; the stores hold what they held" % [same, want.size()])
	Game.SAVE_OFF = true
	# pulled down: what lay there is salvaged into the stores, once, and the pile goes with the building
	b = null
	for o: Game.Bld in _makers(g):
		if o.id == "kebun":
			b = o
	g.res[r] = 100.0
	b.stock[r] = 30.0
	g.piles.show(b)
	var node := b.node
	g.demolish(b)
	await Review._frame(m)
	await Review._frame(m)
	_ok(absf(float(g.res[r]) - 130.0) < 0.01 and not is_instance_valid(node), "pulled down: its 30 units of spice are in the stores (%d), the pile is gone with it" % int(g.res[r]))

## A short run keeps the old way: a batch at once, three batches of room.
static func _short_run(m: Node) -> void:
	var g: Game = m.game
	var b: Game.Bld = _makers(g)[0]
	var was := SiteStock.off
	SiteStock.off = true   # (as g.run != null does: see SiteStock.on)
	b.stock[g.out_res(b)] = g.batch(b)
	_ok(not g.piles.on() and absf(g.stock_cap(b) - g.batch(b) * D.STOCK_BATCHES) < 0.01 and absf(g.load_of(b) - g.batch(b)) < 0.01 and g.piles.source(b, "padi", 5.0) == b.from,
		"with the pulling off (a short run): %d batches of room, one batch carried as soon as it is made, ingredients from the store" % D.STOCK_BATCHES)
	SiteStock.off = was
	_ok(absf(g.stock_cap(b) - g.batch(b) * SiteStock.PILE) < 0.01, "in the kampung: %d batches of room" % SiteStock.PILE)

static func check(m: Node) -> void:
	_bad = 0
	Prefs.sound = false
	print("stock: what is seen")
	_seen(m)
	print("stock: what asks")
	await _asks(m)
	print("stock: a day")
	await _day(m)
	_calls(m)
	print("stock: kept")
	await _kept(m)
	_short_run(m)
	print("STOCK all well" if _bad == 0 else "STOCK failed: %d" % _bad)
