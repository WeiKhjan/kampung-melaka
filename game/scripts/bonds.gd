class_name Bonds
extends RefCounted
## The player's own villager, and what grows up around them: whom they know and how well, the errands they run, the places they
## have spent time at, and what good it does the kampung. Rules and saving only; Meet shows it, Walk plays it.
##
## An errand is a Dictionary:  {"kind", "from": pid, "to": pid, "b": building id, "r": good, "n": how many, "gift": which thing, "step": 0|1}
##   carry   take a small thing from `from` to `to`
##   look    look in at a building of the sort `b`, then tell `from` how things are
##   fetch   collect n of `r` at a building of the sort `b` (from the stores), then bring it to `from`
## Any building with deeds (deeds.gd) can be the goal of one, so new buildings take part by themselves.

const LEVELS := [0, 8, 25, 50, 80]    # points from which somebody is an acquaintance, a friend, a good friend, like family
const TALK := 1.0                     # points for a talk, once a day...
const TALK_LIKED := 3.0               # ...and for one in the tone they like
const GIFT := 3.0
const GIFT_LIKED := 7.0
const ERRAND := 12.0
const ERRAND_GOLD := [8, 18]
const WARMTH := 3.0                   # points for each step of warmth in their road through life (Hayat)
const FAVOUR_DAYS := 4                # days between two little presents from a good friend
const JOY_MAX := 4.0                  # the most happiness the player's villager can give the kampung; it fades over a day
const ERRAND_JOY := 0.8
const GIFTS := ["makanan", "ikan", "rempah", "padi", "cili", "ubat"]
const THINGS := 5                     # texts "thing0".. in lang.gd: what is carried from one to another

var g: Game
var me := 0                 # pid of the player's own villager (0 = none chosen yet)
var pts := {}               # "<own pid>/<their pid>" -> points: each villager the player has made their own keeps their own friends
var talked := {}            # likewise -> the day of the last talk that counted
var given := {}             # ...of the last present to them
var favour := {}            # ...of the last present from them
var asked := {}             # ...of the last errand they gave
var places := {}            # building id -> how many times something was done there
var errand := {}
var runs := 0               # errands done
var _today := {}            # "<building uid>:<deed>" -> true: has counted today
var _day := -1
var _joy := 0.0

func _init(game: Game) -> void:
	g = game

func clear() -> void:
	me = 0
	for d: Dictionary in [pts, talked, given, favour, asked, places, errand, _today]:
		d.clear()
	runs = 0
	_day = -1
	_joy = 0.0

func to_save() -> Dictionary:
	return {"me": me, "pts": pts, "talked": talked, "given": given, "favour": favour, "asked": asked, "places": places, "errand": errand, "runs": runs, "joy": snappedf(_joy, 0.01)}

func load_from(d) -> void:
	clear()
	if typeof(d) != TYPE_DICTIONARY:
		return
	me = int(d.get("me", 0))
	runs = int(d.get("runs", 0))
	_joy = clampf(float(d.get("joy", 0.0)), 0.0, JOY_MAX)
	for e: Array in [["talked", talked], ["given", given], ["favour", favour], ["asked", asked]]:
		_read(d.get(e[0]), e[1])
	_read(d.get("places"), places)
	for k: String in places.keys():
		if not D.B.has(k):
			places.erase(k)
	if typeof(d.get("pts")) == TYPE_DICTIONARY:
		for k: String in d["pts"]:
			pts[k] = clampf(float(d["pts"][k]), 0.0, 100.0)
	var e = d.get("errand")
	if typeof(e) == TYPE_DICTIONARY and e.get("kind", "") in ["carry", "look", "fetch"]:
		var ok: bool = e.has("from") and (e["kind"] == "carry" and e.has("to") or D.B.has(e.get("b", "")))
		if e["kind"] == "fetch":
			ok = ok and D.RES.has(e.get("r", ""))
		if ok:
			errand = {"kind": e["kind"], "from": int(e["from"]), "to": int(e.get("to", 0)), "b": str(e.get("b", "")), "r": str(e.get("r", "")),
				"n": int(e.get("n", 0)), "gift": posmod(int(e.get("gift", 0)), THINGS), "step": clampi(int(e.get("step", 0)), 0, 1)}

static func _read(from, to: Dictionary) -> void:
	if typeof(from) == TYPE_DICTIONARY:
		for k: String in from:
			to[k] = int(from[k])

func tick(dt: float) -> void:
	_joy = maxf(0.0, _joy - JOY_MAX * dt / DaySky.DAY_LEN)
	if _day != g.day:
		_day = g.day
		_today.clear()

func joy() -> float:
	return _joy

func cheer(n: float) -> void:
	_joy = minf(JOY_MAX, _joy + n)

# ---------- the player's own villager ----------

func my_unit() -> Agents.Unit:
	return g.agents.by_pid(me) if g.agents != null else null

func is_me(u: Agents.Unit) -> bool:
	return u != null and me > 0 and u.pid == me

func can_be_me(u: Agents.Unit) -> bool:
	return u != null and u.role == "villager" and u.pid > 0 and not u.gone

## From now on this villager is the player's own. Whom the last one knew stays with them, and is there again should the player go back.
func become(u: Agents.Unit) -> void:
	if not can_be_me(u) or u.pid == me:
		return
	drop()
	me = u.pid

func _key(u: Agents.Unit) -> String:
	return "%d/%d" % [me, u.pid]

# ---------- friends ----------

func points(u: Agents.Unit) -> float:
	return clampf(maxf(float(pts.get(_key(u), 0.0)), _kin(u)), 0.0, 100.0)

## Family does not start as strangers.
func _kin(u: Agents.Unit) -> float:
	var m := my_unit()
	if m == null or u.pid <= 0:
		return 0.0
	if u.wed == me or u.kid == me or m.kid == u.pid:
		return LEVELS[4]
	if g.hayat.vow_of(m) == u.pid:
		return LEVELS[3]
	var warm = WARMTH * g.hayat.warmth(m, u)   # one steps into a life midway: whom they were close to already
	return maxf(warm, float(LEVELS[2]) if m.home != null and u.home == m.home else 0.0)

static func level_of(p: float) -> int:
	var l := 0
	for k in LEVELS.size():
		if p >= LEVELS[k]:
			l = k
	return l

func level(u: Agents.Unit) -> int:
	return level_of(points(u))

## Somebody the player's villager can get to know: a person of the kampung, and not themselves.
func can_know(u: Agents.Unit) -> bool:
	return u != null and u.pid > 0 and u.pid != me and Later.of("walk").has_life(u)

## More (or fewer) points with somebody. Returns true if they are now closer than before.
func add(u: Agents.Unit, n: float) -> bool:
	if not can_know(u) or my_unit() == null:
		return false
	var was := level(u)
	pts[_key(u)] = clampf(points(u) + n, 0.0, 100.0)
	if level(u) <= was:
		return false
	g.hayat.warm(my_unit(), u, 1)   # their road through life knows of it too
	if level(u) >= 3 and g.story != null:
		g.story.once("friend:" + _key(u), "friend", [Story.who(my_unit()), Story.who(u)])
	return true

## A promise kept or broken (Hayat) is felt by whoever it was about.
func felt(who: Agents.Unit, to: Agents.Unit, n: int) -> void:
	if is_me(who) and to != null and n != 0:
		add(to, n * WARMTH)

## How many friends the player has made for them (for the milestones; family and old friends come by themselves).
func friends() -> int:
	var n := 0
	for k: String in pts:
		if int(k.get_slice("/", 0)) == me and float(pts[k]) >= LEVELS[2] and g.agents.by_pid(int(k.get_slice("/", 1))) != null:
			n += 1
	return n

## Everybody the player's villager has got to know, dearest first.
func circle() -> Array:
	var out: Array = []
	for l: Array[Agents.Unit] in [g.agents.folk, g.agents.kin]:
		for u: Agents.Unit in l:
			if can_know(u) and level(u) > 0:
				out.append(u)
	out.sort_custom(func(a: Agents.Unit, b: Agents.Unit) -> bool: return points(a) > points(b))
	return out

func _fresh(book: Dictionary, u: Agents.Unit, today: int, gap := 1) -> bool:
	var k := _key(u)
	return not book.has(k) or today - int(book[k]) >= gap

## A talk in one of the three tones. Returns {"liked", "closer", "counts"}.
func talk(u: Agents.Unit, tone: String) -> Dictionary:
	var liked := Parley.tone_of(u) == tone
	var counts := can_know(u) and _fresh(talked, u, g.day)
	var closer := false
	if counts:
		talked[_key(u)] = g.day
		closer = add(u, TALK_LIKED if liked else TALK)
	return {"liked": liked, "closer": closer, "counts": counts}

func can_give(u: Agents.Unit) -> bool:
	return can_know(u) and _fresh(given, u, g.day)

## What somebody likes best to be given: always the same for one person.
static func likes(u: Agents.Unit) -> String:
	return "makanan" if Talk.trait_of(u) == "foodie" and u.age == 1 else GIFTS[posmod(u.pid * 7 + 3, GIFTS.size())]

## What there is to give: the goods in the stores, at most three, their favourite among them once one knows them well enough.
func presents(u: Agents.Unit) -> Array:
	var out: Array = []
	if level(u) >= 1 and float(g.res[likes(u)]) >= 1.0:
		out.append(likes(u))
	for k in GIFTS.size():
		var r: String = GIFTS[(k + u.pid + g.day) % GIFTS.size()]
		if out.size() < 3 and not out.has(r) and float(g.res[r]) >= 1.0:
			out.append(r)
	return out

func give(u: Agents.Unit, r: String) -> Dictionary:
	if not can_give(u) or not g.afford({r: 1}):
		return {}
	g.pay({r: 1})
	given[_key(u)] = g.day
	var liked := likes(u) == r
	return {"liked": liked, "closer": add(u, GIFT_LIKED if liked else GIFT)}

## A good friend has put something by: {good: how much}, now and then. Empty if not today.
func take_favour(u: Agents.Unit) -> Dictionary:
	if not can_know(u) or level(u) < 3 or u.age == 0 or not _fresh(favour, u, g.day, FAVOUR_DAYS):
		return {}
	favour[_key(u)] = g.day
	var r := "makanan"
	if u.work != null and g.out_res(u.work) in GIFTS:
		r = g.out_res(u.work)
	var n := 4 + 2 * level(u)
	g.add(r, n, u.node.position + Vector3(0, 0.9, 0))
	return {r: n}

# ---------- errands ----------

## Something this person would like done today, or {} (they have none, or the player's villager has one in hand already).
func offer(u: Agents.Unit) -> Dictionary:
	var m := my_unit()
	if m == null or not can_know(u) or not errand.is_empty() or not _fresh(asked, u, g.day):
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d/%d/%d" % [u.pid, g.day, me])   # the same answer however often one asks
	var kinds := ["carry", "look", "fetch"]
	var from := rng.randi() % 3
	for k in 3:
		var e := {"kind": kinds[(from + k) % 3], "from": u.pid, "to": 0, "b": "", "r": "", "n": 0, "gift": rng.randi() % THINGS, "step": 0}
		match e["kind"]:
			"carry":
				var l: Array = []
				for f: Array[Agents.Unit] in [g.agents.folk, g.agents.kin]:
					for o: Agents.Unit in f:
						if o != u and can_know(o) and o.ill <= 0.0 and o.home != u.home:
							l.append(o.pid)
				if l.is_empty():
					continue
				e["to"] = l[rng.randi() % l.size()]
			"look":
				var l := goals(m, u)
				if l.is_empty():
					continue
				e["b"] = l[rng.randi() % l.size()]
			"fetch":
				var l: Array = []
				for r: String in GIFTS + ["air", "kayu"]:
					if float(g.res[r]) >= 6.0 and _shop_of(r) != "":
						l.append(r)
				if l.is_empty():
					continue
				e["r"] = l[rng.randi() % l.size()]
				e["n"] = rng.randi_range(1, 3)
				e["b"] = _shop_of(e["r"])
		return e
	return {}

## The sorts of building somebody can be sent to: whatever stands here and has something to do, no decorations, and
## nobody is sent to a wine house whose people do not drink.
func goals(m: Agents.Unit, u: Agents.Unit) -> Array:
	var out: Array = []
	for b in g.blds:
		if out.has(b.id) or D.B[b.id]["cat"] == "decor" or D.B[b.id].has("pop") or g.works.is_site(b) or not Deeds.any(b.id):
			continue
		if D.may_work(m.comm, b.id) and D.may_work(u.comm, b.id):
			out.append(b.id)
	return out

## Where a good is to be had: at a place that makes it, else at a store.
func _shop_of(r: String) -> String:
	for b in g.blds:
		if (D.B[b.id].get("out", {}) as Dictionary).has(r) and not g.works.is_site(b):
			return b.id
	return "gudang" if g.find("gudang") != null else ("istana" if g.find("istana") != null else "")

func accept(e: Dictionary) -> void:
	errand = e.duplicate()
	asked["%d/%d" % [me, int(e["from"])]] = g.day

## The errand is given up. What had been fetched for it goes back to the stores.
func drop() -> void:
	if errand.get("kind", "") == "fetch" and int(errand["step"]) == 1:
		g.add(errand["r"], int(errand["n"]))
	errand = {}

## True if whoever or whatever it was about is gone: it is then forgotten.
func lapse() -> bool:
	if errand.is_empty():
		return false
	var lost := g.agents.by_pid(int(errand["from"])) == null or my_unit() == null
	if errand["kind"] == "carry":
		lost = lost or g.agents.by_pid(int(errand["to"])) == null
	elif int(errand["step"]) == 0:
		lost = lost or _goal_b() == null
	if lost:
		drop()
	return lost

## The nearest building the errand leads to.
func _goal_b() -> Game.Bld:
	var m := my_unit()
	var best: Game.Bld = null
	for b in g.blds:
		if b.id == errand["b"] and not g.works.is_site(b):
			if best == null or (m != null and g.door(b).distance_to(m.pos) < g.door(best).distance_to(m.pos)):
				best = b
	return best

## Whom the errand leads to next (null: to a building).
func goal_person() -> Agents.Unit:
	if errand.is_empty():
		return null
	if errand["kind"] == "carry":
		return g.agents.by_pid(int(errand["to"]))
	return g.agents.by_pid(int(errand["from"])) if int(errand["step"]) == 1 else null

## Which building the errand leads to next (null: to a person).
func goal_building() -> Game.Bld:
	if errand.is_empty() or errand["kind"] == "carry" or int(errand["step"]) == 1:
		return null
	return _goal_b()

## Where to go now, on the map (INF: nowhere).
func goal_at() -> Vector2:
	var u := goal_person()
	if u != null:
		if u.node.visible:
			return u.pos
		return g.door(u.home) if u.home != null else u.pos
	var b := goal_building()
	return Vector2(b.center().x, b.center().z) if b != null else Vector2.INF

## Can this building be ticked off now?
func wants_here(b: Game.Bld) -> bool:
	return not errand.is_empty() and errand["kind"] != "carry" and int(errand["step"]) == 0 and errand["b"] == b.id

## The errand's business at the building is done. False if the stores have not got what is wanted.
func do_here(b: Game.Bld) -> bool:
	if not wants_here(b):
		return false
	if errand["kind"] == "fetch":
		var need := {errand["r"]: int(errand["n"])}
		if not g.afford(need):
			return false
		g.pay(need)
	errand["step"] = 1
	return true

## Is this the person the errand ends with?
func ends_with(u: Agents.Unit) -> bool:
	return u != null and goal_person() == u

## Done: thanks all round. Returns {"gold", "closer"}.
func finish(u: Agents.Unit) -> Dictionary:
	if not ends_with(u):
		return {}
	var gold := randi_range(ERRAND_GOLD[0], ERRAND_GOLD[1])
	var from = g.agents.by_pid(int(errand["from"]))
	errand = {}
	runs += 1
	g.stats["errands"] = int(g.stats.get("errands", 0)) + 1
	var closer := add(u, ERRAND)
	if from != null and from != u:
		add(from, ERRAND)
	cheer(ERRAND_JOY)
	g.add("emas", gold, u.node.position + Vector3(0, 0.9, 0))
	g.changed.emit()
	return {"gold": gold, "closer": closer}

# ---------- deeds ----------

## Something has been done at a building. Whatever it gives is given once a day for each building. Returns
## {"get": {good: amount}, "card": id or "", "short": true if what it costs is not there after all}.
func did(b: Game.Bld, d: Dictionary, u: Agents.Unit) -> Dictionary:
	var out := {"get": {}, "card": "", "short": false}
	if d.has("pay"):
		if not g.afford(d["pay"]):
			out["short"] = true
			return out
		g.pay(d["pay"])
	if is_me(u):
		places[b.id] = int(places.get(b.id, 0)) + 1
	var key := "%d:%s" % [b.uid, d["id"]]
	if not _today.has(key):
		_today[key] = true
		cheer(float(d.get("joy", 0.0)))
		for r: String in d.get("get", {}):
			var n := g.add(r, float(d["get"][r]), u.node.position + Vector3(0, 0.9, 0))
			if n > 0.0:
				out["get"][r] = int(n)
		if d.get("card", "") == "tale" and not _today.has("tale") and g.story != null:   # one page a day, wherever it is told
			var id = g.story._tale()
			if id != "":
				_today["tale"] = true
				g.story.find(id, "")
				out["card"] = id
	g.changed.emit()
	return out

## An elder's tale: a page for the book, once a day. "" if there is none (left).
func tale() -> String:
	if _today.has("tale") or g.story == null:
		return ""
	var id = g.story._tale()
	if id != "":
		_today["tale"] = true
		g.story.find(id, "")
	return id

## How many sorts of building one can spend time at here, and how many the player's villager has: [been, all].
func seen_places() -> Array:
	var all := {}
	for b in g.blds:
		if D.B[b.id]["cat"] != "decor" and Deeds.any(b.id):
			all[b.id] = true
	var n := 0
	for id: String in all:
		n += 1 if places.has(id) else 0
	return [n, all.size()]
