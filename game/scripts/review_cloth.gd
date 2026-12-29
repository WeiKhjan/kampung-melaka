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
	if step == "info":
		var b := g.find(w[1])
		if w.size() > 2 and w[2] == "starved":
			var need: Array = (D.B[w[1]].get("in", {}) as Dictionary).keys()
			m.get_tree().process_frame.connect(func() -> void: Chain.starve(g, b, need))
		m.ui.open_info(b)
		return
	var frames := [0]
	m.get_tree().process_frame.connect(func() -> void:
		frames[0] += 1
		if frames[0] == 5:   # they are at their doors at once
			for u in g.agents.folk:
				if u.work != null and u.work.id in ALL:
					u.pos = g.door(u.work)
					u.state = "to_work"
		if frames[0] % 200 == 0:
			for u in g.agents.folk:
				if u.work != null and u.work.id in ALL:
					print("AT %s slot %d %s %s at %s, why '%s', beat %s, prog %.2f" % [u.work.id, u.slot, u.state, u.anim, u.pos, u.why, u.beat.anim if u.beat != null else "-", u.work.prog])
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

static func check(m: Node) -> void:
	_bad = 0
	print("CLOTH")
	await Review._frame(m)
