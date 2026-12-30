class_name ClothStall
extends RefCounted
## The cloth stall (gerai_kain): where the cloth of the kampung becomes the clothes of its people.
##
## It keeps a small stock of its own: plain and dyed cloth, which are carried there like any good, and fine cloth, which
## lies nowhere else. With a Harbour and a ship in, the keeper walks to the jetty with two bolts of dyed cloth and comes
## home with one of fine. Nothing is asked of the player for that.
##
## After work (and by day whoever has nothing to do) grown people come and buy a set of clothes: one length of cloth, one
## set of their own community (Outfits), the dyed and the fine cloth first, and the gold goes to the treasury. They are the market's customers: Market
## finds them, sends them and takes them home; what is said and done at this counter is here (serve). They step behind
## the hanging cloths to put it on, so nobody sees them change, wind on the headcloth outside and turn round once.
## They keep it, but a plain one is changed for a better when there is dyed cloth again. Before the feast of their own people they come for a new one.
##
## How many are well dressed gives the kampung a little happiness (joy: 0 to D.DRESSED_HAPPY, never less than nothing).
## A kampung without a stall hears nothing of all this. Off in the short runs (Cabaran). In the save there are only the
## stock (with the building) and what everybody owns and since when (with the people).

const ID := "gerai_kain"
## Where customers wait, in the building's own frame [x, z, facing]: along the counter and a step behind, all on the
## stall's own ground, so that the path before it stays free however many come.
const SPOTS := [[1.3, 1.44, 180.0], [1.68, 1.46, 190.0], [1.12, 1.82, 180.0], [1.5, 1.84, 185.0], [1.86, 1.82, 200.0]]
const SERVED := Vector2(0.9, 1.4)      # whoever's turn it is
const KEEPER := Vector2(0.9, 0.68)     # and the keeper across the counter from them
const NOOK := Vector2(0.3, 0.44)       # behind the hanging cloths
const ASIDE := Vector2(0.1, 0.94)      # round their edge
const OUTSIDE: Array[Vector2] = [Vector2(0.36, 1.36), Vector2(0.62, 1.82)]   # where they wind on the headcloth and turn round
const QUAY := Vector2(1.5, 2.55)       # on the jetty, in the Harbour's plan (ClothScene.QUAY)

const AFTER: Array[String] = ["away", "in", "out", "tie", "show"]   # served: their place at the counter is free
const LAST := 0.578        # nobody sets out for the stall after this
const UNROLL := 3.4        # seconds: the length thrown open ...
const MEASURE := 4.8       # ... measured along the forearm, three times ...
const OFFER := 3.4         # ... and the folded headcloth held out on both palms
const BEHIND := 3.6        # out of sight
const TIE := 4.6
const SHOW := 5.2
const NEW_AFTER := 6       # days a set is worn before another of the same sort is bought for a feast
const FRESH := 60.0        # seconds for which passers-by have something nice to say about it
const NEAR := 1.35         # tiles: so close they pass
const SHIP_LAST := 70.0    # seconds into a ship's stay after which nobody sets off for her (ClothScene.LAST_CALL)

var g: Game
var days := {}                      # pid -> [set, the day it was bought] (in the save)
var mine: Market.Visit             # the player's own villager at the counter (walk mode)
var praise: Array = []             # [who says it, the one in new clothes, seconds left]
var praised := 0                   # for the checks: how often somebody has said something nice
var swaps := 0                     # ... and how many bolts of fine cloth have been brought home
var _fresh := {}                   # Unit -> the clock until which their clothes are new
var _behind := {}                  # Bld -> the Visit that is behind the hanging cloths
var _away := {}                    # Bld -> the keeper on the way to a ship or home from her
var _worn := {}                    # set -> how many in the kampung own it
var _clock := 0.0
var _t := 0.0

func _init(game: Game) -> void:
	g = game

func clear() -> void:
	mine = null
	praise.clear()
	praised = 0
	swaps = 0
	for d: Dictionary in [days, _fresh, _behind, _away, _worn]:
		d.clear()

## Since which day somebody has had the set they own (0: it was not bought here).
func since(u: Agents.Unit) -> int:
	var e: Array = days.get(u.pid, [])
	return int(e[1]) if e.size() == 2 and str(e[0]) == u.garb else 0

func to_save() -> Dictionary:
	var out := {}
	for u in grown():
		if since(u) > 0:
			out[str(u.pid)] = days[u.pid]
	return out

func load_from(v: Variant) -> void:
	days.clear()
	if typeof(v) == TYPE_DICTIONARY:
		for k: String in v:
			var e: Variant = v[k]
			if k.is_valid_int() and typeof(e) == TYPE_ARRAY and (e as Array).size() == 2 and Outfits.has(str(e[0])):
				days[int(k)] = [str(e[0]), int(e[1])]

func on() -> bool:
	return g.run == null

# ---------- who would like what ----------

## Those who dress at the stall: the grown and the old of the kampung. No heroes, no clergy, no visitors, no children.
static func buys(u: Agents.Unit) -> bool:
	return not u.gone and ((u.role == "villager" and u.age > 0) or (u.role == "kin" and u.age == 2))

func grown() -> Array[Agents.Unit]:
	var out: Array[Agents.Unit] = []
	for l: Array[Agents.Unit] in [g.agents.folk, g.agents.kin]:
		for u in l:
			if buys(u):
				out.append(u)
	return out

## Lengths of the cloth for this grade that nobody is being shown just now.
func spare(b: Game.Bld, grade: int) -> int:
	var r := D.STALL_GOODS[grade]
	return int(g.stock_of(b, r)) - int(on_counter(b) == r)

func lengths(b: Game.Bld) -> int:
	return spare(b, 0) + spare(b, 1) + spare(b, 2)

## The cloth that lies open on the counter and is not paid for yet ("" = none).
func on_counter(b: Game.Bld) -> String:
	var v: Market.Visit = mine if mine != null and mine.b == b else g.selling._deal.get(b)
	return v.good if v != null and not v.paid and v.stage in ["unroll", "measure", "offer"] else ""

## Is tomorrow the great feast of this person's own people? Then everybody of theirs wants to look their best.
func eve(u: Agents.Unit) -> bool:
	var e := _eve()
	return not e.is_empty() and (e["comm"] as Array)[0] == u.comm

func _eve() -> Dictionary:
	if g.fest == null:
		return {}
	var e: Dictionary = g.fest.eve_of()
	return e if not e.is_empty() and e.get("major", false) and (e["comm"] as Array).size() == 1 else {}

func _count() -> void:
	_worn.clear()
	for u in grown():
		if u.garb != "":
			_worn[u.garb] = int(_worn.get(u.garb, 0)) + 1

## The set they would take home today ("" = they are not in need of one): of their own people, of the cloth that is there.
## Dyed and fine cloth go first, and of the two whichever the fewest wear, so that the street is a mixed one. Undyed cloth
## is for those who go about as plainly today (Outfits.as_plain): nobody gives up a handsomer dress for it. Whoever has
## a set keeps it, but for two things: a plain one is changed for a dyed or a fine one as soon as there is one, and on
## the eve of their feast people take a new one as good or better.
func wish(u: Agents.Unit, b: Game.Bld) -> String:
	if not on() or not buys(u):
		return ""
	var has_ := Outfits.grade(u.garb)   # (-1: none yet)
	var feast := has_ >= 0 and eve(u)
	if has_ > 0 and not feast:
		return ""
	if has_ == 0 and not feast and (since(u) >= g.day or g.bonds.is_me(u)):   # (not on the same day; and what the player chose for their own villager stays)
		return ""
	var best := ""
	var few := 1 << 20
	for grade in range(2, maxi(0, has_ - 1), -1):   # (of two that are worn equally often the better)
		if spare(b, grade) <= 0 or (grade == has_ and _lately(u)):
			continue
		var s := Outfits.id(u.comm, u.fem, grade)
		if Outfits.has(s) and int(_worn.get(s, 0)) < few:
			few = int(_worn.get(s, 0))
			best = s
	if best == "" and spare(b, 0) > 0 and ((has_ < 0 and Outfits.as_plain(g.agents._own_kind(u), u.variant, u.age)) or (feast and has_ == 0 and not _lately(u))):
		best = Outfits.id(u.comm, u.fem, 0)
	return best

func _lately(u: Agents.Unit) -> bool:
	return since(u) > 0 and g.day - since(u) < NEW_AFTER

## How many own a set of each grade: [plain, good, fine].
func grades() -> Array[int]:
	var out: Array[int] = [0, 0, 0]
	for u in grown():
		if u.garb != "":
			out[Outfits.grade(u.garb)] += 1
	return out

## How many customers the stall would like at this hour (Market.want).
func want(b: Game.Bld) -> int:
	var t: float = g.sky.t
	if not on() or t > LAST or t >= D.WAKE_AT or g.selling.keeper(b, Vector2.ZERO) == null:
		return 0
	var n := 1
	if g.sky.raining:
		n = 1
	elif not _eve().is_empty() and t > 0.3:
		n = SPOTS.size()   # the busiest place in the kampung
	elif t >= D.WORK_END - 0.02:
		n = 3
	if Prefs.low:
		n = mini(n, 3)
	return mini(n, lengths(b))

# ---------- the player's own villager (walk mode) ----------

## The sets somebody may choose from: one of every sort of cloth that lies here, of their own people.
## [set, grade, gold, is it theirs already]
func offers(b: Game.Bld, u: Agents.Unit) -> Array:
	var out: Array = []
	if not on() or not buys(u):
		return out
	for grade in 3:
		var s := Outfits.id(u.comm, u.fem, grade)
		if Outfits.built(s) and spare(b, grade) > 0:
			out.append([s, grade, D.STALL_GOLD[grade], u.garb == s])
	return out

func may_choose(b: Game.Bld, u: Agents.Unit) -> bool:
	return u != null and on() and buys(u) and mine == null and Deeds.holds(g, b, u, "work") and not offers(b, u).is_empty()

## The player has picked one: they stand at the counter as any customer does, and the rest is the same (serve).
func begin(b: Game.Bld, u: Agents.Unit, s: String) -> bool:
	if not may_choose(b, u) or spare(b, Outfits.grade(s)) <= 0:
		return false
	var v := Market.Visit.new()
	v.u = u
	v.b = b
	v.garb = s
	v.k = 0
	v.stage = "look"
	v.t = 0.0
	v.at = g.agents._world(b, SERVED.x, SERVED.y)
	v.face = g.agents._dir(b, PI)
	mine = v
	g.selling._hold(v)
	return true

## Every step of it; false: it is over (Walk).
func lead(u: Agents.Unit, dt: float) -> bool:
	if mine == null or mine.u != u or not g.blds.has(mine.b) or mine.b.woe != "":
		return false
	serve(mine, dt)
	if mine == null or mine.stage == "home":
		return false
	u.node.visible = mine.stage != "in"
	return true

## May they walk away from it now? Yes, but for the moment between paying and coming out in the new clothes.
func rise() -> bool:
	if mine == null:
		return true
	if mine.stage in ["offer", "away", "in", "out"] and g.blds.has(mine.b):
		return false
	let_go()
	return true

## Nobody plays them any more, or they walk off: nothing is taken for what was only looked at.
func let_go() -> void:
	if mine == null:
		return
	var v := mine
	mine = null
	v.u.beat = null
	left(v)

## The visit is over: home, or, for the player's own, wherever the player goes.
func _done(v: Market.Visit) -> void:
	if v == mine:
		v.stage = "home"
	else:
		g.selling._go_home(v)

# ---------- what it does for the kampung ----------

## 0..1: how well dressed the grown people are.
func share() -> float:
	var n := 0
	var sum := 0.0
	for u in grown():
		n += 1
		if u.garb != "":
			sum += D.DRESSED_WORTH[Outfits.grade(u.garb)]
	return sum / n if n > 0 else 0.0

func joy() -> float:
	return D.DRESSED_HAPPY * share() if on() else 0.0

func dressed() -> int:
	var n := 0
	for u in grown():
		n += int(u.garb != "")
	return n

## What the panel of the building says: the lengths that lie there, and how many are dressed.
func rows(b: Game.Bld) -> Array:
	var out: Array = []
	for grade in 3:
		var r := D.STALL_GOODS[grade]
		if grade == 2 and g.stock_of(b, r) < 1.0 and g.find("pelabuhan") == null:
			continue
		out.append(g._row(r, "%d/%d" % [int(g.stock_of(b, r)), room(b, r)], "", "tip_stall" if grade < 2 else "tip_kain_halus"))
	out.append(g._row("garb", "%d/%d" % [dressed(), grown().size()], "", "tip_dressed"))
	return out

func room(b: Game.Bld, r: String) -> int:
	return D.FINE_ROOM if r == "kain_halus" else int(g.stock_cap(b, r))

## One length sold (or `gift`: given to somebody who has just grown up). They own the set from now on; it is put on where
## nobody sees it.
func sell(b: Game.Bld, u: Agents.Unit, s: String, gift := false, at: Variant = null) -> bool:
	var grade := Outfits.grade(s)
	if g.stock_take(b, D.STALL_GOODS[grade], 1.0) < 1.0:
		return false
	if not gift:
		g.add("emas", D.STALL_GOLD[grade], at)
		b.sold += D.STALL_GOLD[grade]
	if u != null:
		if u.garb == "":
			g.stats["dressed"] = int(g.stats.get("dressed", 0)) + 1
		u.garb = s
		days[u.pid] = [s, g.day]
		u.garb_t = 40.0
	_count()
	return true

## Somebody of the house has grown up: their first set, if there is a stall with cloth. [the set] for the row that
## brings them in (Hayat._grow_up), or nothing.
func first_set(u: Agents.Unit) -> Array:
	var b := g.find(ID)
	if not on() or b == null or g.works.is_site(b):
		return []
	_count()
	var best := ""
	var few := 1 << 20
	for grade: int in [1, 2, 0]:   # (dyed or fine, whichever is worn less; a plain one only if there is nothing else: it is a present)
		var s := Outfits.id(u.comm, u.fem, grade)
		if spare(b, grade) > 0 and int(_worn.get(s, 0)) < few and (grade > 0 or best == ""):
			few = int(_worn.get(s, 0))
			best = s
	if best == "" or not sell(b, null, best, true):
		return []
	g.stats["dressed"] = int(g.stats.get("dressed", 0)) + 1
	days[u.pid] = [best, g.day]
	return [best]

## The words that fit what somebody is doing here just now, or in the street in new clothes ("" = nothing of the stall's).
func words(u: Agents.Unit) -> String:
	if not on():
		return ""
	for e: Array in praise:
		if e[0] == u:
			return "sell_praise"
		if e[1] == u:
			return "buy_praised"
	if u.work != null and u.work.id == ID and u.state == "work":
		match u.anim:
			"st_unroll", "st_measure", "st_offer": return "sell_stall_" + u.anim.trim_prefix("st_")
		return "sell_gerai_kain" if g.selling._deal.has(u.work) else ""
	var v: Market.Visit = mine if mine != null and mine.u == u else g.selling.of(u)
	if v == null or v.b.id != ID or v.stage in ["go", "in"]:
		return ""
	match v.stage:
		"offer", "away": return "buy_stall_take"
		"out", "tie", "show": return "buy_stall_show"
		"home": return "buy_stall_home" if v.got else ""
	return "buy_gerai_kain"

# ---------- every step ----------

func tick(dt: float) -> void:
	if not on():
		return
	_clock += dt
	_praising(dt)
	_t -= dt
	if _t > 0.0:
		return
	_t = 0.5
	_count()
	for b: Game.Bld in _away.keys():
		var k: Agents.Unit = _away[b]
		if not g.blds.has(b) or k.gone or not k.state.begins_with("thread_"):
			_away.erase(b)
	var b := g.find(ID)
	if b != null and b.mesh != null and not g.works.is_site(b):
		_own(b)
	if not _fresh.is_empty():
		_passing()

## Whoever keeps the stall wears what it sells: they take a set for themselves, and pay for it, when nobody is looking.
func _own(b: Game.Bld) -> void:
	for u in g.agents.folk:
		if u.work == b and u.garb == "" and not u.node.visible and not u.led and lengths(b) > 1:
			var s := wish(u, b)
			if s != "" and sell(b, u, s):
				g.agents._change(u, true)

# ---------- at the counter ----------

func _k(v: Market.Visit) -> Agents.Unit:
	var k := g.selling.keeper(v.b, v.at)
	return k if k != null and not _away.has(v.b) else null

## Something the keeper does at the counter, put in between two beats of their own.
func _ask(v: Market.Visit, k: Agents.Unit, anim: String, secs: float, more := "", face := 0) -> void:
	g.agents._start_beat(k, v.b, Life.chore(["%s %.1f %.2f,%.2f f%d%s" % [anim, secs, KEEPER.x, KEEPER.y, face, more]], 0))
	k.bt = secs + 0.4   # (no luck in it: the two of them keep together)

func _put(v: Market.Visit, anim: String, secs: float, more := "") -> void:
	g.selling._hold(v, anim, secs, more)
	v.t = secs

## The things in people's hands are of the colours of the set that is being sold.
func _item(v: Market.Visit, what: String) -> String:
	return AnimsStall.item(what, v.garb, v.u.variant)

## Walks them along points of the stall's own frame.
func _along(v: Market.Visit, pts: Array[Vector2]) -> void:
	var way := PackedVector2Array()
	for p in pts:
		way.append(g.agents._world(v.b, p.x, p.y))
	v.u.path = way
	v.u.pi = 0

func _walk(v: Market.Visit, dt: float) -> bool:
	v.u.anim = Cargo.anim("walk", Cargo.pack("padi", 0, 0)) if v.beat != null and v.beat.both != "" else "walk"
	return g.agents.step(v.u, dt)

## Every step of somebody at the stall, from the first look to the last turn (Market.step).
func serve(v: Market.Visit, dt: float) -> void:
	var u := v.u
	var m := g.selling
	var k := _k(v)
	v.t -= dt
	if v.stage in ["look", "wait", "unroll", "measure", "offer"]:
		m._turn(v, dt)
	if not v.paid and k == null and v.stage in ["unroll", "measure"]:   # (called away in the middle of it: the cloth goes back)
		m._deal.erase(v.b)
		v.stage = "wait"
		v.t = 0.0
	match v.stage:
		"look", "wait":
			if v.t <= 0.0:
				v.n += 1
				if v.n > 12:   # nobody has time today
					_done(v)
					return
				_put(v, ["mk_browse", "point", "listen", "talk"][(v.n - 1) % 4], 4.0 if v.n % 4 == 1 else 2.8)
				if v.n > 1:
					v.stage = "wait"
			u.anim = v.beat.anim
			if k != null and not k.walking and not m._deal.has(v.b) and (v == mine or (mine == null and (v.stage == "wait" or v.t < 1.6) and _next(v.b) == v)):
				_call_over(v, k)
		"step":
			if v.way.is_empty():
				u.anim = v.beat.anim
				m._turn(v, dt)
			elif _walk(v, dt):
				v.way.clear()
				v.at = g.agents._world(v.b, SERVED.x, SERVED.y)
				v.face = g.agents._dir(v.b, PI)
				_put(v, "listen", 6.0)
			if v.way.is_empty() and k != null and not k.walking:
				v.stage = "unroll"
				_put(v, "listen", UNROLL)
				_ask(v, k, "st_unroll", UNROLL, " prop=%s prop2=%s" % [_item(v, "len"), _item(v, "bolt")])
			elif v.way.is_empty() and v.t <= 0.0:   # (the keeper has gone off)
				m._deal.erase(v.b)
				v.stage = "wait"
		"unroll":
			u.anim = v.beat.anim
			if v.t < UNROLL - 1.6 and u.anim == "listen":
				g.selling._hold(v, "mk_browse", UNROLL)
			if v.t <= 0.0:
				v.stage = "measure"
				_put(v, "listen", MEASURE)
				_ask(v, k, "st_measure", MEASURE, " prop=%s prop2=%s" % [_item(v, "strip"), _item(v, "heap")])
		"measure":
			if v.t < Market.PASS and v.beat.anim == "listen":
				m._hold(v, "mk_pay", Market.PASS)
			u.anim = v.beat.anim
			if not v.paid and v.t < Market.PASS - 1.9:   # the coins are in the keeper's hand
				v.paid = sell(v.b, u, v.garb, false, v.b.center() + Vector3(0, 0.95, 0))
				if not v.paid:
					_done(v)
					return
				m.bought += 1
			if v.t <= 0.0:
				v.stage = "offer"
				_put(v, "mk_take", OFFER)
				if k != null:
					_ask(v, k, "st_offer", OFFER, " both=" + _item(v, "hat"))
		"offer":
			u.anim = v.beat.anim
			if not v.got and v.t < OFFER * 0.5:   # out of the one pair of hands and into the other
				v.got = true
				m._hold(v, "mk_take", OFFER, " both=" + _item(v, "hat"))
				if k != null and not k.walking:
					_ask(v, k, "st_offer", OFFER * 0.5, " both=none")
			if v.t <= 0.0 and not _occupied(v.b):
				_behind[v.b] = v
				if m._deal.get(v.b) == v:
					m._deal.erase(v.b)
				v.k = -1
				v.stage = "away"
				_along(v, [Vector2(0.3, 1.22), ASIDE, Vector2(0.14, 0.5), NOOK])
		"away":
			if _walk(v, dt):
				v.stage = "in"
				v.t = BEHIND
				u.node.visible = false
				_put_on(u)
		"in":
			u.anim = "idle"
			if v.t <= 0.0:
				u.node.visible = true
				v.stage = "out"
				m._hold(v)
				var full := _taken(v, OUTSIDE[0])
				_along(v, [Vector2(0.14, 0.5), ASIDE, Vector2(0.1, 1.5) if full else Vector2(0.24, 1.18), OUTSIDE[1 if full else 0]])
		"out":
			if _walk(v, dt):
				if _behind.get(v.b) == v:
					_behind.erase(v.b)
				v.stage = "tie"
				v.face = Vector2(1, 1)   # (to whoever is watching)
				_put(v, "st_tie", TIE, " prop=%s prop2=%s" % [_item(v, "tail"), _item(v, "tail")])
				g.firsts.moved("dress", func() -> Vector3: return u.node.position if is_instance_valid(u.node) else Vector3.INF)
		"tie":
			m._turn(v, dt)
			u.anim = "st_tie"
			if v.t <= 0.0:
				v.stage = "show"
				_put(v, "st_show", SHOW)
		"show":
			u.anim = "st_show"
			if v.t <= 0.0:
				g.floater.emit(u.node.position + Vector3(0, 0.85, 0), "", "heart")
				_fresh[u] = _clock + FRESH
				_done(v)

## They have it on when they come out from behind the cloths, whatever the hour asks of their trade: a fisherwoman who
## buys at noon goes back into working dress later, where nobody sees it (Agents._wardrobe).
func _put_on(u: Agents.Unit) -> void:
	var own := g.agents._own_kind(u)
	if Outfits.figure(u.garb, own) != "":
		g.agents._reskin(u, own, u.garb)

## Whose turn it is: those at the counter in the order in which they came.
func _next(b: Game.Bld) -> Market.Visit:
	for v in g.selling.visits:
		if v.b == b and v.u.state == "mk_at" and v.stage in ["look", "wait"]:
			return v
	return null

## Is somebody behind the hanging cloths? (Whoever was called away from there is there no more.)
func _occupied(b: Game.Bld) -> bool:
	var w: Market.Visit = _behind.get(b)
	if w != null and w != mine and g.selling.of(w.u) != w:
		_behind.erase(b)
		w = null
	return w != null

func _taken(v: Market.Visit, p: Vector2) -> bool:
	var at := g.agents._world(v.b, p.x, p.y)
	var l: Array[Market.Visit] = g.selling.visits.duplicate()
	if mine != null:
		l.append(mine)
	for w in l:
		if w != v and w.b == v.b and w.stage in ["out", "tie", "show"] and w.u.pos.distance_to(at) < 0.3:
			return true
	return false

func _call_over(v: Market.Visit, k: Agents.Unit) -> void:
	if v != mine:
		v.garb = wish(v.u, v.b)
	if v.garb == "" or spare(v.b, Outfits.grade(v.garb)) <= 0:   # (the last length has just gone)
		_done(v)
		return
	v.good = D.STALL_GOODS[Outfits.grade(v.garb)]
	g.selling._deal[v.b] = v
	v.stage = "step"
	v.way = [SERVED]
	g.selling._hold(v)
	v.u.speed = D.WALK
	v.u.path = g.agents.indoors(v.b, v.u.pos, g.agents._world(v.b, SERVED.x, SERVED.y))
	v.u.pi = 0
	_ask(v, k, "wave", 2.4, "", 20)

## A visit has ended, in whatever way (Market._end, Market._go_home). What was only shown was never taken from the
## stock, and what is paid for is theirs: if they are called away before they have it on, they dress at home.
func left(v: Market.Visit) -> void:
	if _behind.get(v.b) == v:
		_behind.erase(v.b)
	if g.selling._deal.get(v.b) == v:
		g.selling._deal.erase(v.b)
	if v.stage == "in" and is_instance_valid(v.u.node) and v.u.state != "sleep":
		v.u.node.visible = true
	if v.paid:
		v.u.garb_t = minf(v.u.garb_t, 0.4)

# ---------- fine cloth, from the ships ----------

## Is the keeper kept from everything else just now: on the way to the jetty from here on, or with somebody to serve?
func keeps(u: Agents.Unit, b: Game.Bld) -> bool:
	if not on():
		return false
	if g.selling._deal.has(b) or _next(b) != null or (mine != null and mine.b == b):
		return true
	return _sets_off(u, b)

## Once for every ship, by day, with two bolts of dyed cloth to give for one of fine.
func _sets_off(u: Agents.Unit, b: Game.Bld) -> bool:
	if g.ship.is_empty() or not g.ship.get("docked", false) or float(g.ship["t"]) > SHIP_LAST or u.walking or b.node == null or not is_instance_valid(b.node):
		return false
	if g.phase() != "work" or g.sky.t > D.WORK_END - 0.04 or spare(b, 1) < D.FINE_FOR or int(g.stock_of(b, "kain_halus")) >= D.FINE_ROOM:
		return false
	if b.node.has_meta(&"thread_of") and is_same(b.node.get_meta(&"thread_of"), g.ship):
		return false
	var pel := g.find("pelabuhan")
	if pel == null:
		return false
	b.node.set_meta(&"thread_of", g.ship)
	_away[b] = u
	u.state = "thread_go"
	u.beat = null
	u.walking = false
	u.lift = 0.0
	u.speed = D.WALK
	u.pause = 0.9
	_bear(u, Cargo.pack("kain_celup", 0, 0))
	g.agents.go(u, g.door(pel))
	return true

func _bear(u: Agents.Unit, pack: String) -> void:
	u.pack = pack
	u.pack_own = false
	u.bear = Cargo.bear(pack)

## The walk to the jetty and home. The stock changes when they are back: whoever is called away on the road has lost nothing.
func errand(u: Agents.Unit, b: Game.Bld, dt: float) -> void:
	var a := g.agents
	b.active += 1
	var pel := g.find("pelabuhan")
	if pel == null and u.state != "thread_home":
		u.state = "to_work"
		a.go(u, g.door(b))
		return
	if u.pause > 0.0:
		u.pause -= dt
		if u.state == "thread_off" and u.pause > 0.9:   # the two bolts laid down before the trader ...
			u.anim = "set_down"
			return
		if u.state == "thread_off" and not u.pack.begins_with("kain_halus"):
			_bear(u, Cargo.pack("kain_halus", 0, 0))      # ... and the bright one taken up
		u.anim = "lift_up"
		return
	u.anim = u.bear
	if not a.step(u, dt):
		return
	match u.state:
		"thread_go":
			u.state = "thread_quay"
			u.path = a.indoors(pel, u.pos, a._world(pel, QUAY.x, QUAY.y))
			u.pi = 0
		"thread_quay":
			u.state = "thread_off"
			u.pause = 1.8
			u.path = a.indoors(pel, u.pos, g.door(pel))
			u.pi = 0
		"thread_off":
			u.state = "thread_home"
			a.go(u, g.door(b))
		"thread_home":
			if g.stock_of(b, "kain_celup") >= D.FINE_FOR and g.stock_of(b, "kain_halus") < D.FINE_ROOM:
				g.stock_take(b, "kain_celup", D.FINE_FOR)
				b.stock["kain_halus"] = g.stock_of(b, "kain_halus") + 1.0
				swaps += 1
			_away.erase(b)
			u.state = "idle"
			u.pause = 0.5
			u.timer = 0.5

# ---------- what lies and hangs there ----------

## How much of a good is seen at the stall: not what lies on the counter or is on its way to the ship.
func seen(b: Game.Bld, grade: int) -> int:
	var n := spare(b, grade)
	if grade == 1 and _away.has(b):
		n -= D.FINE_FOR
	return clampi(n, 0, ModelsStall.MOST[grade])

## Once every step (ClothScene.update): the piles and the hanging lengths are as many as there are.
func show(b: Game.Bld) -> void:
	if b.node == null or not is_instance_valid(b.node):
		return
	if not b.node.has_meta(&"stall"):
		var l: Array[MeshInstance3D] = []
		for grade in 3:
			var mi := MeshInstance3D.new()
			mi.name = "Cloth%d" % grade
			b.node.add_child(mi)
			mi.set_meta(&"n", -1)
			l.append(mi)
		b.node.set_meta(&"stall", l)
	var l: Array[MeshInstance3D] = b.node.get_meta(&"stall")
	for grade in 3:
		var n := seen(b, grade)
		if int(l[grade].get_meta(&"n")) != n:
			l[grade].set_meta(&"n", n)
			l[grade].mesh = ModelsStall.stock(grade, n)

# ---------- a word about it ----------

## Somebody in new clothes meets a neighbour who has a moment: the two stop, and the neighbour says something nice. Once.
func _passing() -> void:
	var a := g.agents
	for u: Agents.Unit in _fresh.keys():
		if u.gone or float(_fresh[u]) < _clock:
			_fresh.erase(u)
			continue
		if not u.node.visible or u.gr > 0.0 or u.led or u.director != null or not (u.state in ["mk_home", "idle", "stroll", "rest"]):
			continue
		for l: Array[Agents.Unit] in [a.folk, a.kin]:
			for m in l:
				if m == u or m.age == 0 or m.gr > 0.0 or m.led or m.held or m.director != null or not m.node.visible or m.ill > 0.0 or m.rite != "" or m.pack != "" or m.mate != null \
						or m.pos.distance_squared_to(u.pos) > NEAR * NEAR or not (m.state in ["idle", "stroll", "rest", "ev_walk", "mk_home"]) or (m.role == "villager" and not a._at_leisure(m)):
					continue
				_fresh.erase(u)
				praised += 1
				praise.append([m, u, 3.4])
				for e: Array in [[m, u, "talk"], [u, m, "listen"]]:
					var x: Agents.Unit = e[0]
					x.gr = 3.4
					x.gm = e[1]
					x.chat = e[2]
					x.at = 0.0
				return

func _praising(dt: float) -> void:
	for e: Array in praise.duplicate():
		e[2] = float(e[2]) - dt
		var u: Agents.Unit = e[1]
		if float(e[2]) < 1.5 and u.chat == "listen":   # (pleased)
			u.chat = "laugh"
		if float(e[2]) <= 0.0:
			for x: Agents.Unit in [e[0], e[1]]:
				x.chat = ""
			praise.erase(e)
