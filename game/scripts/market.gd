class_name Market
extends RefCounted
## Custom for the places that sell. Whoever is free (no work, off shift, on holiday, the old, a parent or grandparent with
## a child) goes to the Barter Market, the shophouse, and by day to the warung and the bazaar: with an empty basket or
## something to swap, looks over what is laid out, bargains with whoever keeps it, pays, and carries what they have
## bought home for everybody to see. They are the kampung's own people, never anybody made up, and nobody is taken from
## their work: a shift that begins, an illness, the player's hand, a feast's scene or the night ends an errand at once.
## Nothing here is counted, sold or earned: goods and gold are where they always were.
##
## It also sees that a place that sells has somebody in it on a feast day (minds), and what lies in the market's trays.
## Not in the short runs (Cabaran): there only the trays are filled. Nothing of it is saved.

const SELLS: Array[String] = ["tukar", "kedai", "pasar", "warung", "ikan_bakar", "gerai_kain"]
const TILL := 0.585        # the Barter Market keeps open this long: the hour after work, before it grows dark
const LOOK := 0.5          # seconds between looks at who is wanted where
const GOING := 0.555       # nobody sets out for a market after this
const DEAL := 9.0          # a bargain (the length of "haggle" and "haggle_sell")
const PASS := 3.4          # paying, and taking what was bought
const REST := 45.0         # seconds before somebody goes shopping again
const TIMES := 4           # and how often in a day
const FAR := 26.0          # tiles; the old do not go so far
const FAR_OLD := 18.0
const BASKET: Array[String] = ["fruit", "greens", "fish", "spice", "sweets"]   # what goes home in the basket on the arm
const BUY := {
	"tukar": ["fruit", "rice", "fish", "cloth", "greens", "hen", "spice", "pot", "fruit", "fish"],
	"kedai": ["cloth", "spice", "pot", "sweets"],
	"pasar": ["fruit", "cloth", "sweets", "pot"],
	"warung": ["leaf"],
	"ikan_bakar": ["leaf"],
	"gerai_kain": [""],        # (a set of clothes, and they go home in it: ClothStall)
}
const SWAP: Array[String] = ["ikan", "ayam", "cili", "padi"]   # what somebody brings to the Barter Market to swap
## Where customers stand, in the building's own frame [x, z, facing in degrees], the best first: at the two sides of the
## counter's front and at its ends, so that the trader, the scales and the trays stay in the picture; right before the
## scales only when there is no other place left.
const SPOTS := {
	"tukar": [[0.48, 1.62, 165.0], [1.5, 1.62, 195.0], [2.03, 1.0, -90.0], [-0.03, 1.0, 90.0], [1.0, 1.72, 180.0]],
	"kedai": [[1.9, 1.45, -90.0], [1.9, 2.1, -90.0], [1.9, 0.8, -90.0]],
	"gerai_kain": ClothStall.SPOTS,
}
const KEEP_AT := {"tukar": Vector2(0.79, ModelsMarket.KEEP_Y)}   # the keeper comes along the counter (this z, standing this high) to whoever is buying

class Visit:
	var b: Game.Bld
	var u: Agents.Unit
	var k := -1                # the place at the counter; a child has none
	var place := -1            # the seat taken, at a place where one sits
	var at := Vector2.ZERO
	var face := Vector2.ZERO
	var stood := Vector3i.ZERO   # where the building stood when they set out, and which way round
	var stage := "go"          # go look wait deal pay take home (go sit home where one sits)
	var t := 0.0
	var n := 0
	var buy := ""
	var swap := ""             # the pack brought along
	var got := false           # bought: what they carry is theirs
	var gone := 0.0            # seconds for which nobody has kept the place
	var lead: Visit            # a child comes along with this one
	var beat: Life.Beat
	# at the cloth stall (ClothStall): the set, what it is made of, and whether it has been paid for
	var garb := ""
	var good := ""
	var paid := false
	var way: Array[Vector2] = []   # round behind the hanging cloths and out again

var g: Game
var visits: Array[Visit] = []
var came := 0                  # for the checks: how many came, bought something, and got home with it
var bought := 0
var home := 0
var off := false               # checks: nobody sets out by themselves
var _of := {}                  # Unit -> Visit
var _deal := {}                # Bld -> the Visit whose turn it is
var _next := {}                # Bld -> seconds until the next may set out
var _last := {}                # pid -> [day, how often, the clock when they were home again]
var _keep := {}                # Bld -> who keeps it although their people are at a feast
var _tried := {}               # Bld -> the clock when a stand-in was last looked for
var _opened := {}              # Bld -> the day on which its keeper has uncovered the goods
var _laid := {}                # Bld -> [the mesh instance, how much lies there]
var _t := 0.0
var _clock := 0.0
var _rng := RandomNumberGenerator.new()   # its own dice, which nobody else's luck depends on (not Luck.dice: that is numbered)

func _init(game: Game) -> void:
	g = game
	if Luck.fixed:
		_rng.seed = hash([Luck._seed, "market"])
	else:
		_rng.randomize()

func clear() -> void:
	for v in visits:
		if is_instance_valid(v.u.node) and v.u.beat == v.beat:
			v.u.beat = null
	visits.clear()
	for d: Dictionary in [_of, _deal, _next, _last, _keep, _tried, _opened, _laid]:
		d.clear()
	came = 0
	bought = 0
	home = 0

# ---------- the day ----------

func tick(dt: float) -> void:
	_clock += dt
	_t -= dt
	if _t > 0.0:
		return
	_t = LOOK
	var run := g.run != null
	if not run:
		_let_go()
		_well()
		_mind()
	for b in g.blds:
		if not SELLS.has(b.id) or b.mesh == null or g.works.is_site(b):
			continue
		if b.id == "tukar":
			_lay(b)
		if not run and not off:
			_call(b)

## Is this place selling just now: its hours, somebody at the counter, nothing befallen it?
func open(b: Game.Bld) -> bool:
	return b.woe == "" and g.on_shift(b) and (b.manned > 0 or b.active > 0)

## Weather in which nobody stands about at a counter, or trouble.
func _wild() -> bool:
	return g.haz.storm > 0.0 or g.haz.level > 0.0 or g.agents.has_foe()

## How many customers a place would like at this hour.
func want(b: Game.Bld) -> int:
	var t: float = g.sky.t
	if b.id == ClothStall.ID:
		return 0 if _wild() or not open(b) else g.stall.want(b)
	if _wild() or not open(b) or (t > GOING and t < D.WAKE_AT) or (b.id != "tukar" and g.phase() != "work"):
		return 0
	if g.sky.raining:
		return 1 if b.id == "tukar" else 0
	var n := 1
	var feast: bool = g.fest != null and not g.fest.today.is_empty()
	if b.id == "tukar":
		n = 1 if g.pop < 14 else (2 if g.pop < 60 else 4)   # (some of them still on the way)
		if feast or t > 0.42:
			n += 1
	elif g.pop >= 60 or (feast and g.pop >= 30):
		n = 2
	if Prefs.low:
		n = mini(n, 2)
	return mini(n, maxi(1, g.pop / 6))

## Those whose errand has been ended by something else: their places are free again.
func _let_go() -> void:
	for v in visits.duplicate():
		if not (v.u.state in ["mk_go", "mk_at", "mk_home"]) or v.u.gone or not is_instance_valid(v.u.node):
			_end(v)
		elif v.stage != "home" and v.stood != Vector3i(v.b.i, v.b.j, v.b.turn):
			_go_home(v)   # (the player has moved the building or turned it round)

func _end(v: Visit) -> void:
	visits.erase(v)
	_of.erase(v.u)
	if v.b.id == ClothStall.ID:
		g.stall.left(v)
	if _deal.get(v.b) == v:
		_deal.erase(v.b)
	if v.place >= 0 and v.u.visit == v.b:
		g.agents._leave_place(v.u)
	if v.u.beat == v.beat:
		v.u.beat = null

func at(b: Game.Bld) -> int:   # customers standing or sitting there now
	var n := 0
	for v in visits:
		n += int(v.b == b and v.u.state == "mk_at" and v.lead == null)
	return n

func of(u: Agents.Unit) -> Visit:
	return _of.get(u)

func _call(b: Game.Bld) -> void:
	_next[b] = float(_next.get(b, 0.0)) - LOOK
	if float(_next[b]) > 0.0:
		return
	var n := want(b)
	if n <= 0:
		return
	var here := 0
	var all := 0
	var first := 0   # customers of the market, there or on the way: it is served before the shops
	for v in visits:
		if v.lead == null and v.stage != "home":
			all += 1
			first += int(v.b.id == "tukar")
			here += int(v.b == b and not (v.stage in ["pay", "take", "chat"] or v.stage in ClothStall.AFTER))   # (whoever is about to leave makes room for the next)
	if here >= n or all >= mini(4 if Prefs.low else 10, maxi(2, g.pop / 6)):
		return
	if first == 0 and b.id != "tukar" and b.id != ClothStall.ID and here > 0 and _market_waits():
		return
	var u := _whom(b)
	if u == null:
		_next[b] = 3.0
		return
	if _send(u, b):
		_next[b] = _rng.randf_range(2.0, 7.0) if here > 0 else 1.0
	else:
		_next[b] = 4.0

func _market_waits() -> bool:
	var b := g.find("tukar")
	return b != null and want(b) > 0

## Somebody free to go: the nearer the likelier, and first of all those who have not been today.
func _whom(b: Game.Bld) -> Agents.Unit:
	var c := Vector2(b.i + b.w() * 0.5, b.j + b.d() * 0.5)
	var a := g.agents
	var idle := 0
	var out := 0
	for u in a.folk:
		if u.work == null:
			idle += 1
			out += int(_of.has(u))
	var stall := b.id == ClothStall.ID
	var best: Agents.Unit = null
	var bs := 1e9
	for l: Array[Agents.Unit] in [a.folk, a.kin]:
		for u in l:
			if not at_hand(u) or (u.age == 0) or (u.role == "villager" and u.work == null and out * 2 >= idle and idle > 1):
				continue
			if stall and g.stall.wish(u, b) == "":
				continue
			var d := u.pos.distance_to(c)
			if d > (FAR_OLD if u.age == 2 else FAR) * (0.5 if g.sky.raining else 1.0):
				continue
			var was: Array = _last.get(u.pid, [0, 0, -1e9])
			if _clock - float(was[2]) < REST or (int(was[0]) == g.day and int(was[1]) >= TIMES):
				continue
			var s := d + (float(was[1]) * 9.0 if int(was[0]) == g.day else 0.0) + _rng.randf() * 6.0
			if s < bs:
				bs = s
				best = u
	return best

## May this one be called to an errand? Nobody at work or about to be, ill, asleep, spoken for or led by the player.
func at_hand(u: Agents.Unit) -> bool:
	if u.gone or u.home == null or u.ill > 0.0 or u.led or u.held or u.director != null or not u.node.visible or u.rite != "" or u.gr > 0.0 \
			or u.pack != "" or u.cargo != "" or u.visit != null or u.tipsy > 0 or _of.has(u) or g.bonds.is_me(u) or g.court.minds(u):
		return false
	var a := g.agents
	if u.role == "kin":
		if u.state == "idle":
			return a.kith._free(u)
		var s: Kin.Scene = a.kith._of.get(u)
		return s != null and s.what == "alone" and u.state == "play"
	return u.role == "villager" and u.mate == null and u.state in ["idle", "stroll", "rest"] and a._at_leisure(u) \
		and (u.work == null or a.on_holiday(u) or not D.in_shift(u.work.id, fposmod(g.sky.t + 0.11, 1.0)))

# ---------- an errand ----------

func _send(u: Agents.Unit, b: Game.Bld) -> bool:
	var v := Visit.new()
	v.b = b
	v.u = u
	var l: Array = BUY[b.id]
	v.buy = l[_rng.randi() % l.size()]
	if SPOTS.has(b.id):
		if not _stand(v):
			return false
		if b.id == "tukar" and not BASKET.has(v.buy) and _rng.randf() < 0.55:
			var r := SWAP[_rng.randi() % SWAP.size()]
			if not (r == "ayam" and v.buy == "hen") and not (r == "padi" and v.buy == "rice"):
				v.swap = Cargo.pack(r, 0, 0)
	elif not _sit(v):
		return false
	_begin(v)
	came += 1
	if u.age > 0 and v.k >= 0 and v.b.id != ClothStall.ID and _rng.randf() < 0.4:   # a child of the house comes along
		for m in g.agents.kin:
			if m.age == 0 and m.home == u.home and m.pos.distance_squared_to(u.pos) < 49.0 and at_hand(m):
				var w := Visit.new()
				w.b = b
				w.u = m
				w.lead = v
				var back := -v.face.normalized()
				w.at = g.agents.clear_spot(v.at + back * 0.2 + Vector2(-back.y, back.x) * 0.3 * (1.0 if v.k % 2 == 0 else -1.0))
				w.face = v.face
				_begin(w)
				break
	return true

## A place at the counter that nobody has, with room to stand on this ground.
func _stand(v: Visit) -> bool:
	var a := g.agents
	var taken := {}
	for w in visits:
		if w.b == v.b and w.k >= 0 and w.stage != "home":
			taken[w.k] = true
	var l: Array = SPOTS[v.b.id]
	for k in l.size():
		if taken.has(k):
			continue
		var p := a._world(v.b, l[k][0], l[k][1])
		var in_plot := Rect2(Vector2.ZERO, v.b.plan()).has_point(Vector2(l[k][0], l[k][1]))
		if not in_plot and not a._room_at(p, 2):
			continue
		v.k = k
		v.at = p
		v.face = a._dir(v.b, deg_to_rad(l[k][2]))
		return true
	return false

## A seat or a place before the stalls, of those kept for the evening's guests (see Agents._spots).
func _sit(v: Visit) -> bool:
	var a := g.agents
	var k := a._free_spot(v.b)
	if k < 0:
		return false
	a._claim(v.u, v.b, k)
	var s: Array = a._spots(v.b)[k]
	v.place = k
	v.at = a._world(v.b, s[0], s[1])
	v.face = a._dir(v.b, s[3])
	return true

func _begin(v: Visit) -> void:
	var u := v.u
	var a := g.agents
	if u.role == "kin":
		a.kith._leave_scene(u)
	u.mate = null
	u.lift = 0.0
	u.seat = ""
	u.state = "mk_go"
	u.walking = false
	u.speed = _pace(u)
	if v.lead != null:
		u.speed = v.lead.u.speed
	a.go(u, g.door(v.b))
	if v.b.id == "pasar":
		u.path.append(a._world(v.b, Agents.PASAR_GATE.x, Agents.PASAR_GATE.y))
		u.path.append_array(a._aisles(v.b, Agents.PASAR_GATE, a._local(v.b, v.at)))
	else:
		u.path.append_array(a.indoors(v.b, u.path[u.path.size() - 1], v.at))
	visits.append(v)
	_of[u] = v
	v.stood = Vector3i(v.b.i, v.b.j, v.b.turn)
	_hold(v)

func _pace(u: Agents.Unit) -> float:
	return 0.55 if u.age == 2 and u.role == "kin" else D.WALK

## What is in their hands: the basket on the arm, what they bring to swap, what they have bought.
func _hold(v: Visit, anim := "idle", secs := 4.0, more := "") -> void:
	var line := "%s %.1f" % [anim, secs]
	if v.lead == null and not more.contains("both="):
		if v.got:
			line += _goods(v)
		elif v.swap != "":
			line += " both=" + Cargo.item(v.swap)
		elif BASKET.has(v.buy):
			line += " l=mk_empty"
	v.beat = Life.chore([line + more], 0)
	v.u.beat = v.beat
	v.u.walking = false

func _goods(v: Visit) -> String:
	if v.buy == "":
		return ""   # (they wear it)
	if BASKET.has(v.buy):
		return " l=mk_" + v.buy
	match v.buy:
		"rice":
			return (" head=" if v.u.fem and v.u.age == 1 else " both=") + Cargo.item(_pack(v))
		"hen":
			return " both=" + Cargo.item(_pack(v))
	return " both=mk_" + v.buy

func _pack(v: Visit) -> String:
	return Cargo.pack("ayam", 0, 0) if v.buy == "hen" else Cargo.pack("padi", 1 if v.u.fem and v.u.age == 1 else 0, 0)

## How they walk with that, and how they stand.
func _gait(v: Visit, a: String) -> String:
	if v.lead != null:
		return "child_skip" if a == "walk" and v.u.serial % 2 == 0 else a
	if v.got and v.buy in ["rice", "hen"]:
		return Cargo.anim(a, _pack(v))
	if v.swap != "" and not v.got:
		return Cargo.anim(a, v.swap)
	if v.got and v.buy != "" and not BASKET.has(v.buy):
		return Cargo.anim(a, Cargo.pack("padi", 0, 0))   # (in both arms, like a small load)
	return "rain_walk" if a == "walk" and g.sky.raining else a

## Every step of somebody on an errand (from Agents._idler and Kin._live).
func step(u: Agents.Unit, dt: float) -> void:
	var v: Visit = _of.get(u)
	if v == null:
		u.state = "idle"
		u.timer = 0.4
		u.beat = null
		return
	if v.stage != "home":
		var shut := not g.blds.has(v.b) or not open(v.b)
		v.gone = v.gone + dt if shut else 0.0
		if v.lead != null and (not visits.has(v.lead) or v.lead.stage == "home"):
			_go_home(v)
			return
		if _wild() or v.gone > (0.0 if not g.blds.has(v.b) or not g.on_shift(v.b) else 9.0):
			_go_home(v)   # shut for the night, or nobody has kept it for a while
			return
	if v.b.id == ClothStall.ID and v.stage != "go" and v.stage != "home":
		g.stall.serve(v, dt)
		return
	match v.stage:
		"go":
			u.anim = _gait(v, "walk")
			if g.agents.step(u, dt):
				u.state = "mk_at"
				v.stage = "look" if v.place < 0 else "sit"
				v.t = 0.0
				if v.place >= 0:
					u.lift = g.agents._spots(v.b)[v.place][2]
		"look":
			_look(v, dt)
		"wait":
			_wait(v, dt)
		"deal", "pay", "take", "chat":
			_trade(v, dt)
		"sit":
			_table(v, dt)
		"home":
			_homeward(v, dt)

func _turn(v: Visit, dt: float) -> void:
	g.agents._face(v.u, v.face, dt)

## Along the goods: a look, a finger, one picked up and smelled.
func _look(v: Visit, dt: float) -> void:
	_turn(v, dt)
	v.t -= dt
	if v.t <= 0.0:
		v.n += 1
		if v.lead != null:
			v.t = 3.0 + (v.u.serial % 3) * 0.6
			_hold(v, ["point", "watch", "idle", "talk"][(v.n + v.u.serial) % 4], v.t)
		elif v.n > 3:
			v.stage = "wait"
			v.t = 0.0
			return
		elif v.n == 2 and v.swap == "" and BASKET.has(v.buy) and v.buy != "fish":
			v.t = 5.4
			_hold(v, "mk_pick", v.t)
		else:
			v.t = 7.0 if v.n != 2 else 3.0
			_hold(v, "mk_browse" if v.n != 2 else "point", v.t)
	v.u.anim = v.beat.anim if v.swap == "" else _gait(v, "idle")

## Until the keeper has time for them.
func _wait(v: Visit, dt: float) -> void:
	_turn(v, dt)
	v.t -= dt
	var k := keeper(v.b, v.at)
	if k != null and not k.walking and not _deal.has(v.b):
		_deal[v.b] = v
		v.stage = "deal"
		v.t = -1.0       # (they come along the counter first)
		v.n = 0
		_answer(v, k, "haggle_sell", DEAL + 0.6, " clk=1")
		return
	if v.t <= 0.0:
		v.n += 1
		v.t = 3.2
		_hold(v, ["listen", "mk_browse", "talk"][v.n % 3], v.t)
		if v.n > 9:      # (nobody ever has time: another day)
			_go_home(v)
			return
	v.u.anim = v.beat.anim if v.swap == "" else _gait(v, "idle")

## Whoever keeps the place and is nearest to that end of the counter.
func keeper(b: Game.Bld, near: Vector2) -> Agents.Unit:
	var best: Agents.Unit = null
	for u in g.agents.folk:
		if u.work == b and u.state == "work" and (best == null or u.pos.distance_squared_to(near) < best.pos.distance_squared_to(near)):
			best = u
	return best

## The keeper turns to a customer: a beat put in between two of their own routine.
func _answer(v: Visit, k: Agents.Unit, anim: String, secs: float, more := "") -> void:
	var a := g.agents
	var to := a._local(v.b, v.at)
	var from := a._local(v.b, k.pos)
	var line := "%s %.1f" % [anim, secs]
	if KEEP_AT.has(v.b.id):
		var keep: Vector2 = KEEP_AT[v.b.id]
		from = Vector2(snappedf(clampf(to.x, 0.72, 1.28), 0.02), keep.x)
		line += " %.2f,%.2f,%.2f" % [from.x, from.y, keep.y]
	line += " f%d" % (roundi(rad_to_deg(atan2(to.x - from.x, to.y - from.y)) / 5.0) * 5)
	a._start_beat(k, v.b, Life.chore([line + more], 0))

func _trade(v: Visit, dt: float) -> void:
	_turn(v, dt)
	var u := v.u
	var k := keeper(v.b, v.at)
	if v.t < 0.0 and v.stage == "deal":   # the keeper is still coming along
		v.t -= dt
		u.anim = "listen" if v.swap == "" else _gait(v, "idle")
		if (k != null and not k.walking) or v.t < -7.0:
			v.t = DEAL
			_hold(v, "haggle" if v.swap == "" else "talk", DEAL, " clk=1")
		return
	v.t -= dt
	match v.stage:
		"deal":
			u.anim = v.beat.anim if v.swap == "" else _gait(v, "idle")
			if v.t <= 0.0:
				v.stage = "pay"
				v.t = PASS
				_hold(v, "mk_pay" if v.swap == "" else "mk_give", PASS)
				if k != null and not k.walking:
					_answer(v, k, "mk_take", PASS)
		"pay":
			u.anim = v.beat.anim
			if v.swap != "" and v.t < PASS * 0.5:   # out of their hands, into the keeper's
				if k != null and not k.walking:
					_answer(v, k, "mk_take", PASS * 0.5, " both=" + Cargo.item(v.swap))
				v.swap = ""
				_hold(v, "mk_give", PASS * 0.5)
			if v.t <= 0.0:
				v.swap = ""
				v.stage = "take"
				v.t = PASS
				_hold(v, "mk_take", PASS)
				if k != null and not k.walking:
					_answer(v, k, "mk_give", PASS * 0.5, " both=" + _parcel(v))
		"take":
			u.anim = v.beat.anim
			if not v.got and v.t < PASS * 0.5:
				v.got = true
				bought += 1
				if v.buy == "rice" and u.fem and u.age == 1:
					_hold(v, Cargo.anim("lift_up", _pack(v)), PASS * 0.5)
				else:
					_hold(v, "mk_take", PASS * 0.5)
			if v.t <= 0.0:
				_deal.erase(v.b)
				if at(v.b) <= 1 and v.b.id != "warung":   # nobody is waiting: a word about the family before they go
					v.stage = "chat"
					v.n = 0
					v.t = _rng.randf_range(9.0, 16.0)
					_hold(v, "talk", v.t)
					if k != null and not k.walking:
						_answer(v, k, "listen", 5.0)
					return
				if k != null and not k.walking:
					_answer(v, k, "wave", 3.2)
				_go_home(v)
		"chat":
			u.anim = v.beat.anim if BASKET.has(v.buy) else _gait(v, "idle")
			if v.t <= 0.0:
				if at(v.b) <= 1 and v.n < 2 and k != null:   # (still nobody: there is always more to tell)
					v.n += 1
					v.t = _rng.randf_range(8.0, 13.0)
					_hold(v, "listen" if v.n == 1 else "talk", v.t)
					if not k.walking:
						_answer(v, k, "talk" if v.n == 1 else "laugh", 5.0)
					return
				if k != null and not k.walking:
					_answer(v, k, "wave", 3.2)
				_go_home(v)

func _parcel(v: Visit) -> String:   # what the keeper holds out over the counter
	if BASKET.has(v.buy):
		return "mk_leaf"
	if v.buy in ["rice", "hen"]:
		return Cargo.item(Cargo.pack("ayam" if v.buy == "hen" else "padi", 0, 0))
	return "mk_" + v.buy

## By day at the warung, the grill and the bazaar: a bite, a word with whoever sits beside, and something to take home.
func _table(v: Visit, dt: float) -> void:
	var u := v.u
	_turn(v, dt)
	v.t -= dt
	var s: Array = g.agents._spots(v.b)[v.place]
	var eats: bool = s[5] == "eat"
	if v.t <= 0.0:
		v.n += 1
		if v.n > (4 if eats else 5):
			v.got = true
			bought += 1
			_go_home(v)
			return
		v.t = 9.0 if eats else 4.5
		var what: String = ["talk", "eat", "eat", "eat"][v.n % 4] if eats else ["mk_browse", "point", "haggle", "talk"][v.n % 4]
		if not eats and s[5] != "shop" and what in ["mk_browse", "haggle"]:
			what = "listen"
		_hold(v, what, v.t, (" seat=" + str(s[4])) if s[4] != "" else "")
	u.anim = v.beat.anim

# ---------- and home with it ----------

func _go_home(v: Visit) -> void:
	var u := v.u
	var a := g.agents
	if _deal.get(v.b) == v:
		_deal.erase(v.b)
	if v.b.id == ClothStall.ID:
		g.stall.left(v)
	if v.place >= 0:
		a._leave_place(u)
	v.stage = "home"
	v.t = 1.1
	u.state = "mk_home"
	u.lift = 0.0
	u.speed = _pace(u) if v.lead == null else _pace(v.lead.u)
	_hold(v)
	var here := a._local(v.b, u.pos)
	if u.home == null or not g.blds.has(u.home):
		_done(v)
		return
	if v.b.id == "pasar" and g.blds.has(v.b) and Rect2(Vector2.ZERO, v.b.plan()).has_point(here):
		var way := a._aisles(v.b, here, Agents.PASAR_GATE)
		var from := u.pos
		u.pos = way[way.size() - 1]
		a.go(u, a.apart(u, g.door(u.home)))
		u.pos = from
		way.append_array(u.path)
		u.path = way
	else:
		a.go(u, a.apart(u, g.door(u.home)))

func _homeward(v: Visit, dt: float) -> void:
	var u := v.u
	if u.pi < u.path.size():
		u.anim = _gait(v, "walk")
		if not g.agents.step(u, dt):
			return
	# before their own door: it is put down inside
	v.t -= dt
	u.anim = _gait(v, "set_down") if v.got and v.lead == null and v.buy != "" else "idle"
	if v.got and g.agents.has_door(u.home):
		g.agents.hold_door(u.home, 0.8)
	if v.t <= 0.0:
		if v.got:
			home += 1
		_done(v)

func _done(v: Visit) -> void:
	var u := v.u
	var was: Array = _last.get(u.pid, [0, 0, 0.0])
	_last[u.pid] = [g.day, (int(was[1]) if int(was[0]) == g.day else 0) + 1, _clock]
	_end(v)
	u.state = "idle"
	u.timer = _rng.randf_range(0.5, 2.0)
	u.speed = _pace(u) if u.age > 0 else 1.0
	u.lift = 0.0

# ---------- the keeper on a feast day ----------

## Does this one keep a place that sells although their community has the day off? (Agents.on_holiday, Festival.)
func minds(u: Agents.Unit) -> bool:
	return u.work != null and _keep.get(u.work) == u

## A market is not a field: people need it most on the day of a feast. For a feast of one community somebody of another
## who has no work stands in; where there is nobody, and on the days of everybody, one of the crew stays, in their good
## clothes. No scene goes short for it: the calendar takes the keeper too where it has nobody else (Festival.cast).
func _mind() -> void:
	for b: Game.Bld in _keep.keys():
		if not g.blds.has(b):
			_keep.erase(b)
	var f := g.fest
	if f == null or f.today.is_empty() or g.pop < 8:
		_keep.clear()
		return
	var h := f.hour()
	var hrs: Array = f.today["off"]
	if h < float(hrs[0]) or h >= float(hrs[1]):
		_keep.clear()
		return
	var crew := {}
	for u in g.agents.folk:
		if u.work != null and SELLS.has(u.work.id):
			if not crew.has(u.work):
				crew[u.work] = []
			(crew[u.work] as Array).append(u)
	for b: Game.Bld in crew:   # (see _well for the other days)
		var stay: Agents.Unit = null
		var had: Agents.Unit = _keep.get(b)
		var open_ := false
		for u: Agents.Unit in crew[b]:
			open_ = open_ or not f.off_work(u)
			if u.ill > 0.0 or u.led or f.events.mourns(u):
				continue
			if stay == null or (stay.director != null and u.director == null) or (u == had and (u.director == null or stay.director != null)):
				stay = u   # (and while the calendar has the one, another of the crew)
		if open_:
			_keep.erase(b)
			continue
		if (f.today["comm"] as Array).size() == 1 and _clock - float(_tried.get(b, -1e9)) > 8.0:
			_tried[b] = _clock
			if _stand_in(b, crew[b][0], true):
				_keep.erase(b)
				continue
		if stay != null:
			_keep[b] = stay
		else:
			_keep.erase(b)

## The trader of the Barter Market is ill, or away with a party or a building's crew: somebody without work keeps it (and
## stays; the other finds something else to do).
func _well() -> void:
	var b := g.find("tukar")
	if b == null or b.workers <= 0 or not g.on_shift(b):
		return
	var away: Agents.Unit = null
	for u in g.agents.folk:
		if u.work == b:
			if u.ill <= 0.0 and u.director == null:
				return
			away = u
	if away != null:
		_stand_in(b, away)

## Could this one change places with `u` for good? One of several at a workshop that has nothing to do just now (its
## store full, or waiting for something), or that makes nothing: so nothing is made the less.
func _spare(q: Agents.Unit, u: Agents.Unit) -> bool:
	var b := q.work
	return b.workers > 1 and not SELLS.has(b.id) and (b.idle_reason != "" or not D.B[b.id].has("out")) and b.pref.is_empty() and D.may_work(u.comm, b.id) \
		and q.cargo == "" and q.pack == "" and q.state in ["work", "idle", "stroll", "rest", "to_work"] and not D.B[b.id].has("watch") and u.ill <= 0.0

## Somebody of another community, without work or with none to do, takes the place over: they change over as
## Agents._dedicate does it.
func _stand_in(b: Game.Bld, u: Agents.Unit, feast := false) -> bool:
	var a := g.agents
	var best: Agents.Unit = null
	for q in a.folk:
		if (q.work != null and not (feast and _spare(q, u))) or q.ill > 0.0 or q.led or q.director != null or g.bonds.is_me(q) or g.fest.off_work(q) or not D.may_work(q.comm, b.id):
			continue
		if not b.pref.is_empty() and not b.pref.has(q.comm):
			continue
		if best == null or (q.work == null and best.work != null) or ((q.work == null) == (best.work == null) and q.pos.distance_squared_to(u.pos) < best.pos.distance_squared_to(u.pos)):
			best = q
	if best == null or g.bonds.is_me(u):
		return false
	var theirs := best.work
	if _of.has(best):
		_end(_of[best])
	var slot := u.slot
	var other := best.slot
	if u.director == null:
		a._quit(u)
	if theirs != null:   # (they change places: the workshop has as many hands as before)
		a._quit(best)
		a._hire(u, theirs)
		u.slot = other
	else:
		u.work = null
	a._hire(best, b)
	best.slot = slot
	for q: Agents.Unit in [u, best]:
		if q.garb == "":
			a._reskin(q, a._kind(q))
		else:
			a._change(q)
	return true

# ---------- what lies in the trays ----------

func _lay(b: Game.Bld) -> void:
	if b.manned > 0 and g.on_shift(b):
		_opened[b] = g.day
	var left := 0
	if _opened.get(b, -1) == g.day and g.on_shift(b) and b.woe == "" and b.workers > 0:
		var h: float = g.sky.t if g.sky.t < D.WAKE_AT - 0.001 else g.sky.t - 1.0
		left = 3 if h < 0.2 else (2 if h < 0.4 else 1)
	var was: Array = _laid.get(b, [])
	if not was.is_empty() and is_instance_valid(was[0]) and (was[0] as Node).get_parent() == b.node and int(was[1]) == left:
		return
	var mi: MeshInstance3D = was[0] if not was.is_empty() and is_instance_valid(was[0]) and (was[0] as Node).get_parent() == b.node else null
	if mi == null:
		mi = MeshInstance3D.new()
		b.node.add_child(mi)
	mi.mesh = ModelsMarket.day_mesh(left)
	_laid[b] = [mi, left]
