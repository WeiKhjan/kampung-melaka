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

## How fast the check plays: at 60 frames a second one frame is then just one step of the game, the longest it takes.
const PACE := 11.9

## Lets the game run to hour `to` at `pace` times its speed, looking at everybody twice a second.
static func _until(m: Node, to: float, s: Seen, pace := PACE) -> void:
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
			_look(g, a, s, 0.5 - next)   # (the time since the last look: a frame is long at this pace)
			next = 0.5
		if fposmod(g.sky.t - from, 1.0) >= fposmod(to - from, 1.0):
			break
	Engine.time_scale = 1.0

## Lets the game run until `done` holds, `secs` of its seconds at most, and says whether it does. What people do hangs on
## their day, which is never twice the same: nothing here may count on somebody being somewhere at a given minute.
static func _wait(m: Node, secs: float, done: Callable, s := Seen.new()) -> bool:
	var g: Game = m.game
	var was: float = g.sky.t
	var next := 0.0
	var left := secs
	Engine.time_scale = PACE
	while left > 0.0 and not done.call():
		await m.get_tree().process_frame
		Engine.time_scale = PACE
		var dt: float = fposmod(g.sky.t - was, 1.0) * DaySky.DAY_LEN
		was = g.sky.t
		left -= dt
		next -= dt
		if next <= 0.0:
			_look(g, g.agents, s, 0.5 - next)
			next = 0.5
	Engine.time_scale = 1.0
	return done.call()

## The stall is kept, and two old people of the kampung are out for a walk close by with time on their hands and nothing
## done yet today: whether they go to it is for the game to do.
static func _ready_for_custom(m: Node, st: Game.Bld) -> bool:
	var g: Game = m.game
	var a := g.agents
	if not await _wait(m, 90.0, func() -> bool: return g.selling.open(st)):
		return false
	g.selling._last.clear()
	g.selling._next.clear()
	var d := g.door(st)
	var n := 0
	for u in a.kin:
		if n < 2 and u.age == 2 and u.home != null and not u.gone and u.ill <= 0.0 and u.director == null and not u.led and not u.held and g.selling.of(u) == null and u.gr <= 0.0 and u.rite == "":
			a.kith._leave_scene(u)
			u.pos = a.clear_spot(d + Vector2(4.0 if n == 0 else -4.0, 2.0))
			u.path.clear()
			u.pi = 0
			u.node.visible = true
			u.walking = false
			u.lift = 0.0
			u.state = "idle"
			u.timer = 6.0
			n += 1
	return true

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
	g.haz.next_in = 9999   # (at dawn the game may plan a storm for the morning: here only the one the check makes)
	g.haz.level = 0.0
	g._sick_t = -1.0e6   # (nor does anybody fall ill: a trader in the sick-bed keeps no market)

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
	st = g.find("tukar")   # (the town has been read again since)
	if only in ["", "feasts"]:
		await _feasts(m, st)
	if only in ["", "weather"]:
		await _weather(m, st)
	if only in ["", "saved"]:
		await _saved(m)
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
	_begin(g, _benches(g))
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
	# two more such days from the same stores and the same benches: nobody goes shopping, and people do. (The first day
	# is not weighed: a town that has only just been set down gets into its stride in it.) Both begin with the same
	# kampung, read from the same save, and the same luck: a day is weighed against itself, not against the day before,
	# which had other people ill and found everybody somewhere else.
	g.settled = true
	var text := g.save_text()
	var got: Array[float] = []
	for off: bool in [true, false]:
		seed(7)   # (where people stand when a game is loaded is luck too)
		g._unload()
		_ok(g._load_from(JSON.parse_string(text)), "the kampung is read again")
		await m.get_tree().process_frame
		g.selling.off = off
		_begin(g, _benches(g))
		var from := _made(g)
		await _until(m, 0.5, Seen.new())
		got.append(_made(g) - from)
	_ok(got[0] > 0.0 and absf(got[1] - got[0]) <= got[0] * 0.06, "what the kampung makes is the same: %.0f without, %.0f with (%+.1f%%)" % [got[0], got[1], (got[1] - got[0]) / maxf(1.0, got[0]) * 100.0])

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
	for u in g.agents.folk:   # (the clock has jumped a night: the traders are on the spot, wherever they live and the last feast had them)
		if u.work == st and u.director == null:
			u.pos = g.door(st)
			u.path = PackedVector2Array()
			u.pi = 0
	var hrs: Array = Festival.entry(id)["off"]
	var s := Seen.new()
	await _until(m, 0.03, s)
	for u in g.agents.folk:   # (a trader who lives at the other end of the town is still on the way, or fetches the water for the house first: they are there now)
		if u.work == st and u.wt != HomeWater.NONE and u.director == null:
			g.agents._drop_load(u)   # (the water goes into its jar)
			u.state = "to_work"
		if u.work == st and u.state == "to_work":
			u.pos = g.door(st)
			u.path.clear()
			u.pi = 0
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
	var there := func() -> bool: return g.selling.at(st) > 0
	_day(g, 0.2)
	await _ready_for_custom(m, st)
	await _wait(m, 60.0, there)
	g.sky.raining = true
	g.sky.rain_left = 9999.0
	var s := Seen.new()
	await _until(m, g.sky.t + 0.05, s)
	print("MARKET in the rain (%s): %d at most, %.0f%%" % [g.sky.raining, int(s.most.get("tukar", 0)), _pct(s, "tukar")])
	_ok(int(s.most.get("tukar", 0)) in [1, 2, 3, 4], "a shower: a few under the roof")
	g.haz.storm = 30.0
	await _until(m, g.sky.t + 0.015, Seen.new(), 4.0)
	_ok(g.selling.at(st) == 0, "a storm: nobody at the counter (storm %.0f)" % g.haz.storm)
	_dry(g)
	await _ready_for_custom(m, st)
	_ok(await _wait(m, 60.0, there), "after it they come again")
	# nobody keeps it
	g.sky.t = 0.25   # (time enough for the rest before the evening)
	st.workers = 0
	st.off = true   # (as when the player sends the trader away)
	g.recompute(false)
	await _wait(m, 29.0, func() -> bool: return g.selling.at(st) == 0 and int(g.selling._laid[st][1]) == 0)
	_ok(g.selling.at(st) == 0 and int(g.selling._laid[st][1]) == 0, "no keeper: no customers, and a cloth over the goods")
	# (somebody without work who is not out with a party just now)
	await _wait(m, 60.0, func() -> bool: return g.agents.folk.any(func(u: Agents.Unit) -> bool: return u.work == null and u.ill <= 0.0 and u.director == null and not u.led))
	st.off = false
	g.recompute(false)
	print("MARKET hands free %d, the market has %d" % [g.free_pop, st.workers])
	if st.workers == 0:   # (everybody at work: somebody is taken from the mine, as a player would)
		var from := g.find("lombong")
		from.workers -= 1
		g.recompute(false)
	_ok(st.workers >= 1, "somebody without work is given the market by itself")
	_ok(await _ready_for_custom(m, st) and await _wait(m, 60.0, there), "and customers come")
	# the night, from a little before the market shuts, with whoever is there then
	g.sky.t = 0.575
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
	await _ready_for_custom(m, g.find("tukar"))
	await _wait(m, 60.0, func() -> bool: return g.selling.visits.any(func(v: Market.Visit) -> bool: return v.u.state == "mk_go"))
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
	var st := g.find("tukar")
	var s := Seen.new()
	var again: bool = await _ready_for_custom(m, st) and await _wait(m, 60.0, func() -> bool: return g.selling.at(st) > 0, s)
	_ok(again and s.wrong.is_empty(), "and customers come again")

## Every workshop as it stands: how far its work has come and what lies there.
static func _benches(g: Game) -> Dictionary:
	var out := {}
	for b in g.blds:
		out[b] = [b.prog, b.stock.duplicate(), b.better]
	return out

## The beginning of a day whose work is weighed: the stores with room for whatever is made and nothing lacking, every
## workshop as in `was`, and nothing brought yet (the game counts anew only when a night is over, which the clock may
## have jumped).
static func _begin(g: Game, was: Dictionary) -> void:
	for r: String in g.res:
		g.res[r] = 1000.0
	for b: Game.Bld in was:
		b.prog = was[b][0]
		b.stock = (was[b][1] as Dictionary).duplicate()
		b.better = was[b][2]
		b.del_day = 0.0
	_day(g, 0.985)

## What has been made since dawn, in gold's worth: carried into the stores, on somebody's shoulder, or lying ready at the
## workshop still. (Eating, building and ships do not blur it, nor who happens to be on the way when the day is over.)
static func _made(g: Game) -> float:
	var sum := 0.0
	for b in g.blds:
		var r := g.out_res(b)
		if b.id != "pemburu" and r != "":
			sum += (b.del_day + float(b.stock.get(r, 0.0))) * float(D.PRICE.get(r, 1.0))
	for u in g.agents.folk:
		if u.loot > 0.0 and u.work != null and u.work.id != "pemburu" and u.cargo != "":
			sum += u.loot * float(D.PRICE.get(u.cargo, 1.0))
	return sum
