class_name ReviewMarket
extends RefCounted
## --check=market (on --demo=city --placed=tukar@2): custom for the places that sell (Market).
##   a working day   people come to the Barter Market, look, bargain, pay and carry something home; how much of the day
##                   there is somebody at the counter, there and at the shophouse, the warung and the bazaar; no crowd;
##   who they are    at every look: kampung people who are free, never on shift, ill, led, in a scene or the player's own;
##   feasts          of one community, and of everybody: a keeper in good clothes, no sign on the roof, customers; no
##                   scene of the feast goes without somebody because of it;
##   weather, night  a shower: somebody under the roof; a storm, the night, no keeper: nobody at the counter, and the
##                   goods under a cloth;
##   the save        a kampung saved with customers about loads, and goes on; nothing of an errand is in it;
##   what is made    a day with customers and a day without bring the stores the same, within what two days differ by.
## --market=share prints only the working day (with any --demo and --placed), to measure it.

static var bad: PackedStringArray = []

static func _ok(yes: bool, what: String) -> void:
	print("MARKET %s %s" % ["ok  " if yes else "BAD ", what])
	if not yes:
		bad.append(what)

## What has been seen over a stretch of time.
class Seen:
	var secs := 0.0
	var share := {}      # id -> seconds with at least one customer standing there
	var open := {}       # id -> seconds with a keeper at the counter
	var most := {}       # id -> the most customers at once
	var full := {}       # id -> all of them, second by second
	var wrong := {}      # who should not have been there: why -> how often
	var elders := 0
	var kids := 0
	var loads := {}      # what was carried home
	var folk := {}

## Lets the game run to hour `to` at `pace` times its speed, looking at everybody twice a second.
static func _until(m: Node, to: float, s: Seen, pace := 8.0) -> void:
	var g: Game = m.game
	var a := g.agents
	Engine.time_scale = pace
	var next := 0.0
	var from: float = g.sky.t
	var was := from
	while true:
		await m.get_tree().process_frame
		Engine.time_scale = pace   # (at night the game turns it up by itself)
		var dt: float = fposmod(g.sky.t - was, 1.0) * DaySky.DAY_LEN
		was = g.sky.t
		next -= dt
		s.secs += dt
		if next <= 0.0:
			next = 0.5
			_look(g, a, s, 0.5)
		if fposmod(g.sky.t - from, 1.0) >= fposmod(to - from, 1.0):
			break
	Engine.time_scale = 1.0

static func _look(g: Game, a: Agents, s: Seen, dt: float) -> void:
	for b in g.blds:
		if Market.SELLS.has(b.id):
			var n := g.selling.at(b)
			if g.selling.open(b):
				s.open[b.id] = float(s.open.get(b.id, 0.0)) + dt
				if n > 0:
					s.share[b.id] = float(s.share.get(b.id, 0.0)) + dt
				s.full[b.id] = float(s.full.get(b.id, 0.0)) + n * dt
			s.most[b.id] = maxi(int(s.most.get(b.id, 0)), n)
	for v in g.selling.visits:
		var u := v.u
		if not (u.state in ["mk_go", "mk_at", "mk_home"]):
			continue   # (called away this very moment: Market lets go of them at its next look)
		var why := ""
		if u.role != "villager" and u.role != "kin":
			why = "not of the kampung"
		elif u.role == "villager" and u.work != null and g.on_shift(u.work) and not a.on_holiday(u):
			why = "on shift"
		elif u.ill > 0.0:
			why = "ill"
		elif u.director != null or u.led or g.bonds.is_me(u):
			why = "spoken for"
		elif g.phase() == "sleep" and u.state == "mk_at":
			why = "at night"
		if why != "":
			s.wrong[why] = int(s.wrong.get(why, 0)) + 1
		s.folk[u.pid] = true
		if v.stage == "home" and v.got and v.beat != null:
			s.loads[v.buy] = true

static func _pct(s: Seen, id: String) -> float:
	return 100.0 * float(s.share.get(id, 0.0)) / maxf(1.0, float(s.open.get(id, 0.0)))

static func _tell(s: Seen, g: Game, what: String) -> void:
	for id in Market.SELLS:
		if s.open.has(id):
			print("MARKET %s, %d people, %s: a customer there %.0f%% of the %.0f s it was open, %.1f at a time, %d at most" % [what, g.pop, id, _pct(s, id), s.open[id], float(s.full.get(id, 0.0)) / maxf(1.0, s.open[id]), s.most.get(id, 0)])

static func _dry(g: Game) -> void:
	g.sky.raining = false
	g.sky.next_rain = 99999.0
	g.haz.storm = 0.0
	g.haz.storm_at = -1.0
	g.haz.level = 0.0

static func _day(g: Game, t: float, feast := "") -> void:
	g.fest.stop_all()
	g.selling.clear()   # (nobody stands at a counter while the clock jumps over a night)
	g.fest.forced = feast
	g.fest._day = -1
	if feast == "":
		g.fest.year_off = _plain(g.fest, g.day)
	g.sky.t = t
	_dry(g)
	g.fest._direct()

## The turn of the year in which nothing is kept on this day nor the next.
static func _plain(f: Festival, day: int) -> int:
	for k in Festival.YEAR:
		f.year_off = k
		if f.on_day(day).is_empty() and f.on_day(day + 1).is_empty():
			return k
	return 0

static func _keeper(g: Game, b: Game.Bld) -> Agents.Unit:
	for u in g.agents.folk:
		if u.work == b and u.state == "work":
			return u
	return null

static func check(m: Node) -> void:
	var g: Game = m.game
	bad = []
	g.peace = true
	g.settled = true
	m.ui.set_speed(1)
	var st := g.find("tukar")
	if st == null:
		_ok(false, "there is a Barter Market")
		print("MARKET 1 wrong")
		return
	_ok(st.workers >= 1, "it has its trader")
	if m.arg("market") == "share":
		await _share(m)
		return
	var only: String = m.arg("market")   # (--market=feasts: that part alone, for whoever works on it)
	if only in ["", "day"]:
		await _working_day(m, st)
	if only in ["", "feasts"]:
		await _feasts(m, st)
	if only in ["", "weather"]:
		await _weather(m, st)
	if only in ["", "saved"]:
		await _saved(m)
	if only in ["", "made"]:
		await _made(m)
	for s in bad:
		print("bad: ", s)
	print("MARKET all well" if bad.is_empty() else "MARKET %d wrong" % bad.size())

static func _share(m: Node) -> void:
	var g: Game = m.game
	_day(g, 0.985)
	var s := Seen.new()
	await _until(m, 0.5, s)
	_tell(s, g, "working day")
	var e := Seen.new()
	await _until(m, 0.6, e)
	_tell(e, g, "the hour after work")
	print("MARKET came %d, bought %d, carried home %d, by %d different people; what: %s; wrong: %s" % [g.selling.came, g.selling.bought, g.selling.home, s.folk.size(), s.loads.keys(), s.wrong])

static func _working_day(m: Node, st: Game.Bld) -> void:
	var g: Game = m.game
	_day(g, 0.985)
	var s := Seen.new()
	await _until(m, 0.5, s)
	_tell(s, g, "working day")
	print("MARKET came %d, bought %d, carried home %d, by %d different people; what: %s" % [g.selling.came, g.selling.bought, g.selling.home, s.folk.size(), s.loads.keys()])
	_ok(s.wrong.is_empty(), "everybody who came was free to come %s" % ("" if s.wrong.is_empty() else str(s.wrong)))
	_ok(float(s.open.get("tukar", 0.0)) > 300.0, "the trader is at the counter all day (%.0f s)" % float(s.open.get("tukar", 0.0)))
	_ok(_pct(s, "tukar") >= 75.0, "seldom empty: a customer there %.0f%% of the day" % _pct(s, "tukar"))
	_ok(int(s.most.get("tukar", 0)) <= 5, "never a crowd: %d at most" % int(s.most.get("tukar", 0)))
	_ok(_pct(s, "kedai") >= 40.0, "the shophouse has custom too: %.0f%%" % _pct(s, "kedai"))
	_ok(g.selling.bought >= 8 and g.selling.home >= 6, "they buy, and carry it home")
	_ok(s.loads.size() >= 4, "many sorts of things")
	var e := Seen.new()
	var laid := int((g.selling._laid.get(st, [null, -1]) as Array)[1])
	_ok(laid == 1, "less lies in the trays towards evening (%d of 3)" % laid)
	await _until(m, 0.58, e)
	_tell(e, g, "the hour after work")
	_ok(e.wrong.is_empty(), "nobody who should not be there after work either")
	_ok(int(e.most.get("tukar", 0)) >= 2, "the market is busy after work: %d at once" % int(e.most.get("tukar", 0)))

static func _feasts(m: Node, st: Game.Bld) -> void:
	var g: Game = m.game
	# of the trader's own community: somebody of another stands in, or the trader stays
	var k := _any(g, st)
	if k == null:
		_ok(false, "the market has a trader to keep the feast")
		return
	var id: String = {"melayu": "raya", "cina": "cny", "india": "deepavali", "kadazan": "kaamatan", "iban": "gawai"}[k.comm]
	await _feast(m, st, id)
	# and of everybody
	for all: String in ["sultan", "founding"]:
		await _feast(m, st, all)
	_day(g, g.sky.t)

static func _any(g: Game, b: Game.Bld) -> Agents.Unit:
	for u in g.agents.folk:
		if u.work == b:
			return u
	return null

static func _feast(m: Node, st: Game.Bld, id: String) -> void:
	var g: Game = m.game
	var f := g.fest
	_day(g, 0.96, id)
	var hrs: Array = Festival.entry(id)["off"]
	var s := Seen.new()
	await _until(m, 0.03, s)
	var shut := 0
	var looks := 0
	var here := 0
	var plain := 0
	var others := 0
	var to := minf(float(hrs[1]) - 0.004, 0.3)
	while g.sky.t < to:
		await _until(m, minf(to, g.sky.t + 0.006), s)
		looks += 1
		shut += int(f.shut(st) or st.idle_reason == "holiday")
		var k := _keeper(g, st)
		here += int(k != null)
		if k != null and (f.today["comm"] as Array).has(k.comm) and g.agents._work_clothes(k):
			plain += 1
		var well := g.find("lombong")
		others += int(well != null and f.shut(well))
	var k2 := _any(g, st)
	print("MARKET %s: kept by %s (%s), at the counter at %d of %d looks, shut at %d; the mine shut at %d" % [id, k2.comm if k2 != null else "nobody", "stands in" if k2 != null and not (f.today["comm"] as Array).has(k2.comm) else "stays", here, looks, shut, others])
	_tell(s, g, id)
	_ok(looks > 0 and here * 10 >= looks * 9, "%s: somebody keeps the market" % id)
	_ok(shut * 10 <= looks, "%s: no sign on its roof while it is kept" % id)
	_ok(plain == 0, "%s: in their good clothes" % id)
	_ok(_pct(s, "tukar") >= 60.0, "%s: with customers %.0f%% of the time" % [id, _pct(s, "tukar")])
	_ok(s.wrong.is_empty(), "%s: everybody who came was free to come %s" % [id, "" if s.wrong.is_empty() else str(s.wrong)])
	if Festival.entry(id)["comm"].size() > 1:
		_ok(others == looks, "%s: field and mine rest as they always did" % id)

static func _weather(m: Node, st: Game.Bld) -> void:
	var g: Game = m.game
	_day(g, 0.2)
	var s := Seen.new()
	await _until(m, 0.25, s)
	g.sky.raining = true
	g.sky.rain_left = 9999.0
	s = Seen.new()
	await _until(m, 0.3, s)
	print("MARKET in the rain (%s): %d at most, %.0f%%" % [g.sky.raining, int(s.most.get("tukar", 0)), _pct(s, "tukar")])
	_ok(int(s.most.get("tukar", 0)) <= 4, "a shower: a few under the roof")
	g.haz.storm = 30.0
	await _until(m, 0.315, Seen.new(), 4.0)
	_ok(g.selling.at(st) == 0, "a storm: nobody at the counter (storm %.0f)" % g.haz.storm)
	_dry(g)
	# nobody keeps it
	await _until(m, 0.36, Seen.new())
	_ok(g.selling.at(st) > 0, "after it they come again")
	st.workers = 0
	st.off = true   # (as when the player sends the trader away)
	g.recompute(false)
	await _until(m, 0.4, Seen.new())
	_ok(g.selling.at(st) == 0 and int(g.selling._laid[st][1]) == 0, "no keeper: no customers, and a cloth over the goods")
	st.off = false
	g.recompute(false)
	print("MARKET hands free %d, the market has %d" % [g.free_pop, st.workers])
	if st.workers == 0:   # (everybody at work: somebody is taken from the mine, as a player would)
		var from := g.find("lombong")
		from.workers -= 1
		g.recompute(false)
	_ok(st.workers >= 1, "somebody without work is given the market by itself")
	s = Seen.new()
	await _until(m, 0.48, s)
	_ok(int(s.most.get("tukar", 0)) > 0, "and customers come")
	# the night
	await _until(m, 0.625, Seen.new())
	var n := 0
	s = Seen.new()
	await _until(m, 0.7, s)
	for id: String in ["tukar", "kedai"]:
		n += int(s.most.get(id, 0))
	_ok(n == 0 and int(g.selling._laid[st][1]) == 0, "at night nobody stands there and the goods are covered")

static func _saved(m: Node) -> void:
	var g: Game = m.game
	_day(g, 0.2)
	await _until(m, 0.24, Seen.new())
	var about := g.selling.visits.size()
	var off_ := Game.SAVE_OFF
	Game.SAVE_OFF = false
	g.settled = true
	var text := g.save_game()
	_ok(about > 0 and text != "" and not text.contains("mk_"), "saved with %d on an errand; nothing of it is in the save" % about)
	var pop := g.pop
	g.works.clear()   # (as when the game starts)
	for b in g.blds.duplicate():
		if b.node != null:
			b.node.queue_free()
	g.blds.clear()
	g.occ.clear()
	g.agents.clear_all()
	g.agents.folk.clear()
	_ok(g.load_game(), "it loads")
	Game.SAVE_OFF = off_
	_ok(g.pop == pop and g.selling.visits.is_empty(), "the same people, everybody free")
	_day(g, 0.2)
	var s := Seen.new()
	await _until(m, 0.3, s)
	_ok(int(s.most.get("tukar", 0)) > 0 and s.wrong.is_empty(), "and customers come again")

## The same day three times over from the same stores: with customers, without, and with them again (so that a kampung
## that is still getting into its stride does not count for the one or the other).
static func _made(m: Node) -> void:
	var g: Game = m.game
	var got: Array = []
	for k in (4 if m.arg("market") == "made" else 3):   # (by itself: the first day only fills the benches)
		g.selling.clear()
		g.selling.off = k == (2 if m.arg("market") == "made" else 1)
		for r: String in g.res:
			g.res[r] = 1000.0   # (room for whatever is made)
		_day(g, 0.985)
		var from := _brought(g)
		await _until(m, 0.5, Seen.new(), 12.0)
		got.append(_brought(g) - from)
		print("MARKET a day %s customers: %.0f into the stores" % ["without" if g.selling.off else "with", got[-1]])
	g.selling.off = false
	var a := float(got[-2])
	var b := (float(got[-1]) + float(got[-3])) * 0.5
	_ok(absf(a - b) <= a * 0.06, "what the kampung makes is the same: %.0f without, %.0f with (%+.1f%%)" % [a, b, (b - a) / maxf(1.0, a) * 100.0])

## What has been carried into the stores, in gold's worth (eating, building and ships do not blur it).
static func _brought(g: Game) -> float:
	var sum := 0.0
	for b in g.blds:
		if b.id != "pemburu":
			sum += b.del_day * float(D.PRICE.get(g.out_res(b), 1.0))
	return sum
