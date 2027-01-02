class_name HomeWater
extends RefCounted
## Every household uses water. A house has a water jar (a tempayan) by its steps; the people who live there use it up,
## and when it runs low one of them who is free walks to the nearest water with the household's carrying vessel, fills
## it and pours it into the jar. Nothing harsh comes of an empty jar: the home is "short of water" and the kampung a
## little less happy, until the next fill. On a short run (Cabaran) none of this is in force: no jars, no use.
##
## THE NUMBERS (a day is DaySky.DAY_LEN = 720 s, 53 % of it work; a Well makes 12 every 10 s while its keeper is at it)
##   USE    5 water for each person living in the house, each day
##   TRIP   40 in one walk, the household's vessel full: two buckets of 20 at the Well.
##          A house of four uses 20 a day: a trip every second day. Six: 30, three trips in four days. A full house of
##          nine or a longhouse goes daily or more often (a longhouse may have two people out).
##   the jar holds three days for a full house (and never less than two loads and a half, 100: a load has to fit
##          when it is wanted, in every house); a trip is wanted from two days down: two evenings to go in, and a
##          third to spare. (From a day and a half down a household whose people were out, or came home too late, on
##          two evenings running had an empty jar on the second afternoon, though there was water at the Well.)
##   ONE WELL, measured in the check (review_homewater.gd, _supply: one Well, the five workshops fully manned). Kept all
##   day it makes 200 to 250 a day as a rule, and 150 was seen with its keeper often away: of a shift of 382 s (458 of
##   water, if it were all work) some 160 to 175 go on drawing, the rest on the walks to the stores and back. The
##   workshops take 45 to 65 a day as they really work (133 if none ever stood: warung 47, lihing 35, kedai 21,
##   sinseh 17, tukang 13). That leaves about 150 for homes: 30 people.
##     28 people use 140: with the workshops about 200. Enough: no home goes short (over a dozen runs of
##     different luck the emptiest jar had 0.81 to 0.93 of a day at its lowest, and once 0.25), and the jars hold more
##     after five days than before.
##     60 people use 300: with the workshops 360, half as much again as one Well gives. Homes go short from the
##     second to the fourth day; the workshops do not. A second Well is wanted from about 30 people, a third from about 80.
##
## WHERE THE WATER COMES FROM: the nearest of
##   - a Well with water lying at it (its pile, SiteStock): taken straight from there, counted as a "short" load;
##   - a store or the Palace, out of the town's stores, by the usual carrying job (and the store's door scene).
## SHARING: the workshops come first. Homes never take the stores' last KEEP (30); and while the stores hold less than
## that and a workshop that uses water is manned, they leave one keeper's load (LEAVE, 24) lying at each Well for
## the stores. So that the Wells can serve homes as well, a Well in the kampung works on while there is room in its
## own pile (it used to stop when the stores held 200), and what lies there is carried to the stores only while they
## hold less than that 200 (SiteStock.load_of, Game.idle_reason). On a short run both are as they were.
##
## WHO GOES, AND WHEN: somebody of the household who has nothing to do (Agents._leisure, an elder in Kin._elder): not
## at work, not ill, not a child. Workers go after work; those without work and the old go in the morning or the late
## afternoon. The old go to a Well only, the nearest that has water: a store is for those who carry for the town too.
## A home with less than a day left (SOON) does not wait until one of them has nothing to do: as soon as one is off work
## they go, before they stroll or go out for the evening (_call). Nobody sets out who could not be back before their
## work begins or by bedtime (LATE: half a minute's grace), so a day's work yields what it did. The one exception, and
## the reason why no jar runs dry while there is water to be had: a home whose jar would not last until the evening
## sends one of its people at first light, before they go to work (never the Well's keeper).
## At most MAX_OUT (4) are on the road at once, one more for every 25 people above the first 25, never more than 8:
## a walk with the drawing takes 50 to 90 s and the free evening 86, so that is about how many loads an evening
## brings; 25 people need three to four a day. (With 3 it was enough by a hair.) The last place is kept for a
## home that has nearly none; none set out in the rain, and none are about during a scene of a feast day, a funeral,
## a raid or with a tiger near: whoever is, stops, and what they carry is counted into their jar.
##
## A TRIP, as it is seen (stages, kept in Unit.wt):
##   HOME   to their own steps, for the vessel standing by the jar
##   OUT    with it to the Well (state "haul": the vessel is a pack like any load, Cargo looks "buyung" / "buluh")
##   WAIT   somebody else is drawing: the vessel set down, a word with whoever else waits
##   STEP   their turn: round the pile to the rim on the Well's open side (RIM); the keeper lets the rope be and has a
##          word with them (Life.IDLE "guest")
##   DRAW   AnimsHomeWater "water_draw", twice: each bucket tipped takes up to BUCKET from the Well's pile
##   BACK   home with it, heavy now
##   POUR   "water_pour" into the house jar: then the jar has it. Now and then "water_feet" after (FEET).
##   STORE  instead of HOME..DRAW when a store is nearer: the usual walk to its door, and out with a filled vessel.
## The house jar is ONE mesh on the house's own node (as SiteStock's pile is): it is the jar the house's model had by
## its steps (Models.yard_jar), with five levels: the lid on when it is full, off and the water seen lower and lower
## below that; beside it the carrying vessels that are not out. It stands at the edge of the plot that looks towards the
## camera, and whoever pours stands a step outside that edge, so that they are seen whichever way the house stands (spot).
##
## Old saves have no "homewater": every jar is filled, and a kampung without a Well is told once and given GRACE days
## before any home counts as short. A new kampung has the same days from its founding.
##
## Review seams: `hold` (nobody sets out), `place` (a scene of a trip set up for a picture), `pass_time`.
## Look at it:  --check=homewater   --homewater=<days in every jar>   --homewater=<draw|wait|out|back|pour|feet>[:<vessel>]

const USE := 5.0            # water for each person living in the house, each day
const TRIP := 40.0          # one walk: the household's vessel full
const BUCKET := 20.0        # one haul at the Well (two fill the vessel)
const DAYS := 3.0           # the jar holds so many days for a full house ...
const JAR_LEAST := 100.0    # ... and never less than two loads and a half
const LOW_DAYS := 2.0       # a trip is wanted from here down (and once a whole load fits)
const KEEP := 30.0          # the stores' last water is the workshops'
const LEAVE := 24.0         # and so is one keeper's load at each Well, while the stores hold less than KEEP
const GRACE := 7
const DIP := 4.0           # happiness, when every home is short; in proportion to the people in short homes
const MAX_OUT := 4          # on the road at once ...
const MORE_EACH := 25      # ... and one more for every so many people above the first 25 ...
const MOST_OUT := 8        # ... but never more than this
const LATE := 30.0         # seconds after bedtime by which the last of them is home
const SOON := 1.0          # days of water: a home with less is seen to before anything else of an evening (_call), and
                           # the last free place on the road is kept for it
const FLAT := 0.635         # a head no higher than this has room for a pot (Anim.Rig.head_top)
const NAME := "HomeJar"
const BAMBOO := ["kadazan", "iban"]

enum { NONE, HOME, OUT, WAIT, STEP, DRAW, BACK, POUR, FEET, STORE }

class Trip:
	var u: Agents.Unit
	var home: Game.Bld
	var src: Game.Bld
	var t := 0.0        # seconds in this stage
	var n := 0          # buckets tipped
	var kind := 0       # 0 a pot on the head (or in the arms: way), 1 two pots on a pole, 2 bamboo tubes over the shoulder
	var since := 0.0    # when they came to the Well: who came first draws first

var g: Game
var trips := {}         # unit -> Trip
var grace := 0          # no home counts as short before this day
var told := {}          # notices given: "first", "well"
var most := 0           # the most that were ever out at once (checks)
var fetched := 0.0      # water poured into house jars since the kampung began (checks)
var dry_time := 0.0     # home-seconds that homes were short, and
var worst := 0          # the most of them at once (the auto-player's report)
var ended := ""         # why the last trip that was broken off ended (checks)
var _t := 0.0
var _owed := 0.0        # seconds gone by that the households' use has not been taken for yet
var _short := 0
var _dry := 0
var _least := 99.0      # the days of water of the home that has least
var _bamboo := {}       # home uid -> its people carry bamboo
static var _meshes := {}
static var hold := false   # review: nobody sets out
static var used := true   # households use water in the game that is being played (Chain names them as users of it)

func _init(game: Game) -> void:
	g = game

## A new kampung: nothing is out, and nobody is short for the first days.
func clear() -> void:
	used = on()
	trips.clear()
	told.clear()
	_owed = 0.0
	grace = GRACE + 1
	most = 0
	fetched = 0.0
	dry_time = 0.0
	worst = 0
	_short = 0
	_dry = 0

func on() -> bool:
	return g.run == null

func is_home(b: Game.Bld) -> bool:
	return b != null and D.B[b.id].has("pop") and not g.works.is_site(b)

# ---------- the jar ----------

func jar(b: Game.Bld) -> float:
	return float(b.stock.get("air", 0.0))

func room(b: Game.Bld) -> float:
	return maxf(JAR_LEAST, g.beds(b) * USE * DAYS)

## What the household uses in a day.
func use(b: Game.Bld) -> float:
	return b.res * USE

## How many days the jar will last (99: nobody lives there).
func days(b: Game.Bld) -> float:
	return jar(b) / use(b) if b.res > 0 else 99.0

func fill(b: Game.Bld, n := 1e9) -> float:
	var got := clampf(room(b) - jar(b), 0.0, n)
	b.stock["air"] = jar(b) + got
	_show(b)
	return got

## Is this home without water (and are the days of grace over)?
func short(b: Game.Bld) -> bool:
	return on() and is_home(b) and b.res > 0 and jar(b) < 0.5 and g.day >= grace

func shorts() -> int:
	return _short

## What an empty jar costs the kampung's happiness: at most DIP, by the share of the people who live in short homes.
func dip() -> float:
	return DIP * minf(1.0, float(_dry) / maxf(1.0, float(g.pop))) if on() and _short > 0 else 0.0

## So much time has gone by: every household has used its share. (Review: also for a night that is passed over.)
func pass_time(secs: float) -> void:
	var per := USE * secs / DaySky.DAY_LEN
	for b in g.blds:
		if b.res > 0 and b.stock.has("air") and D.B[b.id].has("pop"):
			b.stock["air"] = maxf(0.0, float(b.stock["air"]) - b.res * per)

## A house that has no jar yet (it has just been built) gets a full one.
func built(b: Game.Bld) -> void:
	if on() and is_home(b) and not b.stock.has("air"):
		b.stock["air"] = room(b)

func tick(dt: float) -> void:
	if not on():
		return
	_owed += dt   # (used up half a second at a time, so that a kampung that has just been read stands in the save as it was read)
	if _owed >= 0.5:
		pass_time(_owed)
		_owed = 0.0
	_t -= dt
	if _t > 0.0:
		return
	_t = 0.5
	var hush := quiet()
	for u: Agents.Unit in trips.keys():
		var tr: Trip = trips[u]
		if hush or u.dead or u.gone or not is_instance_valid(u.node) or u.wt == NONE:
			ended = ("the kampung is at something together (%s)" % ("a foe" if g.agents.has_foe() else ("a tiger" if g.tiger_cd >= 0.0 else "a scene"))) if hush else "gone"
			stop(tr)
	most = maxi(most, trips.size())
	_short = 0
	_dry = 0
	_least = 99.0
	_bamboo.clear()
	for u in g.agents.folk:
		if u.home != null and u.comm in BAMBOO:
			_bamboo[u.home.uid] = true
		if u.wt == NONE and u.loot > 0.0 and u.cargo == "air" and u.pack_own and not u.led and not u.held and u.home != null and is_home(u.home) and not hush:
			_carry_on(u)   # the player has let them go with a full vessel: they take it home themselves
	var low := false
	var bare: Array[Game.Bld] = []   # homes with less than a day left and nobody on the way
	for b in g.blds:
		if not is_home(b):
			continue
		built(b)   # (a house that has just been finished begins with a full jar)
		_show(b)
		if short(b):
			_short += 1
			_dry += b.res
			dry_time += 0.5
		low = low or (b.res > 0 and days(b) < LOW_DAYS)
		if b.res > 0 and out_of(b) == 0:
			_least = minf(_least, days(b))
			if days(b) < SOON and wants(b):
				bare.append(b)
	worst = maxi(worst, _short)
	if not bare.is_empty() and not hold and not hush and g.phase() != "sleep":
		bare.sort_custom(func(p: Game.Bld, q: Game.Bld) -> bool: return days(p) < days(q))
		for b in bare:
			if trips.size() >= cap():
				break
			_call(b)
	if low and not told.has("well") and not _any_source():
		told["well"] = true
		g.toast.emit(L.t("water_well"), 0)

## Nobody fetches water while the kampung is in danger, or at a scene of a feast day or a funeral. (A wedding, a
## chapter of the kampung's story or an evening's show can take half a day somewhere in the kampung: those keep
## nobody from the Well.)
func quiet() -> bool:
	if g.agents.has_foe() or g.tiger_cd >= 0.0:
		return true
	if g.fest == null or g.fest.acts.is_empty():
		return false
	return not g.fest.today.is_empty() or (g.fest.events != null and g.fest.events.now.get("kind", "") == "funeral")

## The jar of this home will not last another day: whoever of the household is off work, strolling or on the way out for
## the evening (nobody who has arrived somewhere, or is with somebody) goes for water first.
## At first light, if it would not last until the evening, also one who is about to go to work.
func _call(home: Game.Bld) -> void:
	var a = g.agents
	var dawn: bool = (g.sky.t >= D.WAKE_AT or g.sky.t < 0.1) and days(home) < fposmod(D.WORK_END - g.sky.t, 1.0) + 0.1
	for early: bool in ([false, true] if dawn else [false]):
		for u in a.folk:
			if u.home != home or u.mate != null or u.gr > 0.0 or u.rite != "" or u.pack != "" or u.cargo != "":
				continue
			if early:
				if u.work == null or u.work.id in ["perigi", "pemburu"] or not (u.state in ["idle", "chore", "to_work"]) or a._at_leisure(u):
					continue
			elif not (u.state in ["idle", "stroll", "ev_walk"]) or not a._at_leisure(u) or (u.work != null and g.on_shift(u.work) and not a.on_holiday(u)):
				continue   # (the evening is not free for everybody: the keepers of a food stall, a tavern or the night market are at work then)
			if send(u, true):
				return

func _any_source() -> bool:
	if float(g.res.get("air", 0.0)) > KEEP + 1.0:
		return true
	for b in g.blds:
		if b.id == "perigi" and b.workers > 0 and not g.works.is_site(b):
			return true
	return false

# ---------- the places ----------

## Where the jar stands: [in the house's own frame (tiles from the corner of its plan, as its model is built), how far
## its things are turned about it, whether whoever pours stands outside the plot]. Just inside the edge of the plot that
## looks towards the camera, so that whoever pours stands before the house, a step outside it, three-quarters to whoever
## looks on, and never behind or under the house: at the front, to the right of the steps (the longhouse's: to the left
## of its ladder); by the back wall where the player has turned the front away. Where somebody else's plot, a tree or
## water comes right up to that edge: by the steps, inside the yard, turned so as to be seen from the side.
const EDGE := 0.08          # the jar's middle from the edge of the plot: whoever pours stands just outside
const YAWS := [112.5, -22.5]   # which way they look, before an edge that looks along the map's +z, along its +x (degrees)

func spot(b: Game.Bld) -> Array:
	var pl := b.plan()
	var away: bool = b.turn == 2 or b.turn == 3
	var along: float = _steps(b).x
	if away:
		along = 1.5 if b.id == "rumah" else pl.x - 0.35
	var j := Vector2(along, EDGE if away else pl.y - EDGE)
	var turned := deg_to_rad(YAWS[b.turn % 2] - AnimsHomeWater.STAND_TURN) - b.rot
	var t := Vector2i((_stand(b, j, turned)).floor())
	if t.x >= 0 and t.y >= 0 and t.x < Terrain.N and t.y < Terrain.N and not g.grid.is_point_solid(t) and (g.occ.get(t) == null or (g.occ[t] as Game.Bld).id == "jalan"):
		return [j, turned, true]
	j = _steps(b)
	return [j, _side_on(b), false]

func jar_at(b: Game.Bld) -> Vector2:
	return spot(b)[0]

func jar_turn(b: Game.Bld) -> float:
	return spot(b)[1]

## By the steps, inside the yard.
func _steps(b: Game.Bld) -> Vector2:
	if b.id == "rumah":   # at the right of the steps, far enough from them for somebody to stand between
		var dd := Models.rumah_door(b.lvl, b.variant)
		# (and clear, as the camera looks, of the lamp post at the corner of the yard)
		var off: Vector2 = [Vector2(0.42, 0.2), Vector2(0.2, 0.42), Vector2(0.42, 0.26)][b.variant % 3]
		return Vector2(float(dd["x"]) + off.x, float(dd["pz"]) + off.y)
	if b.id == "rumah_panjang":   # at the left of the foot of the ladder
		return Vector2([2.75, 3.42, 3.44][clampi(b.lvl, 1, 3) - 1] - 0.62, 1.72)
	var pl := b.plan()
	return Vector2(pl.x * 0.5 - 0.4, pl.y - 0.15)

const LOOKS_FROM := Vector2(0.707, 0.707)   # on the ground, towards the camera (Cam.DIR)

## The jar's things (and the place of whoever pours with them) turned about the jar, from the foot of the steps round
## its open side, until whoever pours is seen in profile, a little of the face to whoever looks on. In the house's frame.
func _side_on(b: Game.Bld) -> float:
	var best := 0.0
	var least := 9.0
	for k in 7:
		var th := deg_to_rad(22.5 * k)
		var off := absf(g.agents._dir(b, deg_to_rad(AnimsHomeWater.STAND_TURN) + th).dot(LOOKS_FROM) - 0.4) + 0.01 * k
		if off < least:
			least = off
			best = th
	return best

func _stand(b: Game.Bld, j: Vector2, turned: float) -> Vector2:
	var s := AnimsHomeWater.STAND.rotated(-turned)   # (about the y axis: x' = x cos + z sin)
	return g.agents._world(b, j.x + s.x, j.y + s.y)

## Where whoever pours (or takes the vessel up) stands, on the map; and which way they look.
func pour_at(b: Game.Bld) -> Vector2:
	var p := spot(b)
	return _stand(b, p[0], p[1])

func pour_dir(b: Game.Bld) -> Vector2:
	return g.agents._dir(b, deg_to_rad(AnimsHomeWater.STAND_TURN) + jar_turn(b))

## Where somebody of a household draws: at the rim on the Well's open side, as far from the shaft as its keeper
## stands and turned to it as the keeper is, so that the keeper's own motions fit (the rope, the bucket, the vessel
## at the left hand). The keeper's place is in front, behind the pile of filled jars; here the one who draws is seen
## from the side, clear of the pile and of the roof, with the vessel on the near side of them.
const RIM := Vector2(0.83, 0.13)
const RIM_TURN := -41.0
const CORNER := Vector2(1.04, 0.94)   # round the pile, not through it

func draw_at(b: Game.Bld) -> Vector2:
	return g.agents._world(b, RIM.x, RIM.y)

func draw_dir(b: Game.Bld) -> Vector2:
	return g.agents._dir(b, deg_to_rad(RIM_TURN))

## Where the k-th of those who wait stands: before the Well, clear of its pile.
func wait_at(b: Game.Bld, k: int) -> Vector2:
	return g.agents._world(b, [0.8, 1.14, 0.44][k % 3], [1.24, 1.42, 1.46][k % 3])

## The last steps to the rim (and the first from it).
func _to_rim(tr: Trip) -> void:
	tr.u.path = PackedVector2Array([g.agents._world(tr.src, CORNER.x, CORNER.y), draw_at(tr.src)])
	tr.u.pi = 0

# ---------- who goes ----------

## How many may be on the road at once.
func cap() -> int:
	@warning_ignore("integer_division")
	return clampi(MAX_OUT + (g.pop - 25) / MORE_EACH, MAX_OUT, MOST_OUT)

func out_of(b: Game.Bld) -> int:
	var n := 0
	for tr: Trip in trips.values():
		if tr.home == b:
			n += 1
	return n

## Does this home want a trip now?
func wants(b: Game.Bld) -> bool:
	if not is_home(b) or b.res <= 0 or b.woe != "" or not b.stock.has("air"):   # (no jar at all yet: it gets a full one at the next look)
		return false
	return jar(b) + out_of(b) * TRIP <= minf(LOW_DAYS * use(b), room(b) - TRIP) and out_of(b) < (2 if b.res >= 10 else 1)

## Water that may be taken at `b` for a home now (what others are on their way for is not counted twice).
func spare(b: Game.Bld, but: Trip = null) -> float:
	if b == null or not g.blds.has(b) or g.works.is_site(b) or b.woe != "":
		return 0.0
	var n := 0.0
	if D.is_store(b.id):
		n = float(g.res.get("air", 0.0)) - KEEP
	elif b.id == "perigi":
		n = g.stock_of(b, "air") - (LEAVE if float(g.res.get("air", 0.0)) < KEEP and g.thirsty() > 0 else 0.0)
	else:
		return 0.0
	for tr: Trip in trips.values():
		if tr != but and tr.u.wt != BACK and tr.u.wt != POUR and tr.u.wt != FEET and tr.src != null and (tr.src == b or (D.is_store(b.id) and D.is_store(tr.src.id))):
			n -= TRIP - tr.u.loot
	return n

## The nearest place with water for this home (null: none); for the old only a Well.
func source(home: Game.Bld, old := false) -> Game.Bld:
	var here := g.door(home)
	var best: Game.Bld = null
	var bd := 1e9
	for b in g.blds:
		if (b.id != "perigi" and (old or not D.is_store(b.id))) or spare(b) < BUCKET:
			continue
		var d := here.distance_to(g.door(b)) + (1.5 if b.id != "perigi" else 0.0)   # (of two as near, the Well)
		if d < bd:
			bd = d
			best = b
	return best

## Is this one free to go? (`called`: also while still on the way to somewhere for the evening.)
func _free(u: Agents.Unit, called := false) -> bool:
	return u.wt == NONE and u.ill <= 0.0 and not u.led and not u.held and u.director == null and u.ride == null and u.loot <= 0.0 and (u.visit == null or (called and u.state == "ev_walk")) \
		and u.tipsy == 0 and u.node.visible and not u.dead and not u.gone and ((u.role == "villager" and u.age == 1) or (u.role == "kin" and u.age == 2))

## Seconds until the sky's clock reads `at`.
func _until(at: float) -> float:
	return fposmod(at - g.sky.t, 1.0) * DaySky.DAY_LEN

## Somebody with nothing to do asks (or is called, _call): shall I go for water? True: they are on their way.
func send(u: Agents.Unit, called := false) -> bool:
	if hold or not on() or u.home == null or not _free(u, called) or not wants(u.home) or trips.size() >= cap():
		return false
	if g.sky.raining or g.phase() == "sleep" or quiet():
		return false
	var home := u.home
	if trips.size() >= cap() - 1 and days(home) > SOON and _least < SOON:
		return false   # the last place on the road: for a home that has nearly none
	var t: float = g.sky.t
	var dry := jar(home) < 0.5
	# those with the whole day before them go in the morning or the late afternoon (at once when the jar is empty)
	if (u.work == null or u.role == "kin") and not dry and not (t >= D.WAKE_AT or t < 0.2 or (t >= 0.36 and t < 0.6)):
		return false
	var src := source(home, u.role == "kin")
	if src == null:
		return false
	# never at the cost of work or sleep: there and back before their own work begins, and before bedtime
	var a = g.agents
	var far := u.pos.distance_to(g.door(home)) * (0.4 if D.is_store(src.id) else 1.0) + 2.0 * g.door(home).distance_to(g.door(src))
	var stick: bool = u.age == 2 and (u.node.get_meta(&"rig") as Anim.Rig).stick != ""   # (who walks with a stick takes longer)
	var est := far / (D.WALK * (0.8 if u.age == 2 else 1.0) * (Agents.STICK_PACE if stick else 1.0)) + 32.0
	if u.work != null and not a.on_holiday(u) and _until(float(D.shift(u.work.id)[0])) < est:
		return false
	if (_until(Kin.ALL_IN) < est) if u.role == "kin" else (_until(D.SLEEP_AT) + LATE < est):
		return false
	var tr := Trip.new()
	tr.u = u
	tr.home = home
	tr.src = src
	tr.kind = 2 if _bamboo.has(home.uid) else (0 if u.fem else 1)
	trips[u] = tr
	most = maxi(most, trips.size())
	a._leave_place(u)   # (the place kept for them for the evening is free again)
	u.mate = null
	u.beat = null
	u.lift = 0.0
	u.speed = D.WALK * (0.8 if u.age == 2 else 1.0)
	if D.is_store(src.id):
		u.wt = STORE
		if not a.job(u, src, home, "air", TRIP):
			_end(tr)
			return false
	else:
		u.wt = HOME
		u.state = "water"
		_go_in(u, home, pour_at(home))
	if not told.has("first"):
		told["first"] = true
		g.spot.emit(L.t("water_first", [a.name_of(u)]), 0, func() -> Vector3:
			return Vector3(u.pos.x, 0.0, u.pos.y) if trips.has(u) else Vector3.INF)
	return true

# ---------- the trip ----------

## How somebody bears the household's vessel (the ways of Cargo: 1 on the head, 2 a pole, 3 the shoulder). The one pot
## goes on the head, but in both arms (0) where the hair is dressed high, or a comb or a peaked hat is in the way.
static func way(u: Agents.Unit, kind: int) -> int:
	if kind != 0:
		return kind + 1
	return 1 if (u.node.get_meta(&"rig") as Anim.Rig).head_top <= FLAT else 0

const CUE := [3, 0, 1, 2]   # the way of bearing it, as AnimsHomeWater is told it (cue.z)

func pack_of(tr: Trip, full: bool) -> String:
	return Cargo.pack("buluh" if tr.kind == 2 else "buyung", way(tr.u, tr.kind), 2 if full else 0)

## The vessel in hand (a pack, as any load is), on the way to `to`.
func _bear(tr: Trip, full: bool, from: Game.Bld, to: Game.Bld) -> void:
	var u := tr.u
	u.state = "haul"
	u.cargo = "air"
	u.src = from
	u.dst = to
	u.pack = pack_of(tr, full)
	u.pack_own = false
	u.bear = Cargo.bear(u.pack)
	u.beat = null
	u.walking = false
	u.lift = 0.0
	_uncue(u)

## To the jar of a house: straight to it where it is reached from outside the plot, else the way to the door and the last
## steps from there.
func _go_in(u: Agents.Unit, b: Game.Bld, at: Vector2) -> void:
	if spot(b)[2]:
		var d := Vector2i(g.door(b).floor())
		var t := Vector2i(at.floor())
		if t == d or not g.grid.is_point_solid(d) and not g.grid.get_id_path(d, t).is_empty():
			g.agents.go(u, at, true)
			return
	g.agents.go(u, g.door(b))
	u.path.append(at)

## Once arrived, the vessel is set down before anything else (true while that is being done).
func _setting(tr: Trip) -> bool:
	var u := tr.u
	if u.pack == "":
		return false
	if tr.t < Cargo.DOWN_LEN:
		u.anim = "set_down"
		return true
	u.pack = ""
	u.at = 0.0
	tr.t = 0.0
	return false

func _cue(tr: Trip, y := 0.0) -> void:
	if is_instance_valid(tr.u.node):
		Chars.set_cue(tr.u.node, Vector3(tr.kind, y, CUE[way(tr.u, tr.kind)]))

## The things of the water are out of hand: their figure is told no more of them.
func _uncue(u: Agents.Unit) -> void:
	if is_instance_valid(u.node):
		Chars.set_cue(u.node, Vector3.ZERO)

## The eyes stay on the rope and the water, whoever goes by.
func _eyes(u: Agents.Unit) -> void:
	u.glance = g.agents.clock + 1.0
	Chars.look(u.node, null)

## One step of a carrying leg; true when they have arrived.
func _haul(u: Agents.Unit, dt: float) -> bool:
	if u.pause > 0.0:   # bending down for it
		u.pause -= dt
		u.anim = "lift_up"
		return false
	u.anim = u.bear
	return g.agents.step(u, dt)

## Is it this one's turn at the rim?
func _turn(tr: Trip) -> bool:
	for o: Trip in trips.values():
		if o == tr or o.src != tr.src:
			continue
		if o.u.wt == STEP or o.u.wt == DRAW or (o.u.wt == WAIT and o.since < tr.since):
			return false
	return true

## Is somebody of a household drawing at this Well, or stepping up to? (Then its keeper lets the rope be and has a word
## with them: one bucket in the shaft at a time.)
func drawing(b: Game.Bld) -> bool:
	if trips.is_empty():
		return false
	for tr: Trip in trips.values():
		if tr.src == b and (tr.u.wt == STEP or tr.u.wt == DRAW):
			return true
	return false

## How many wait at this Well, or are drawing.
func at_well(b: Game.Bld) -> int:
	var n := 0
	for tr: Trip in trips.values():
		if tr.src == b and (tr.u.wt == STEP or tr.u.wt == DRAW or tr.u.wt == WAIT):
			n += 1
	return n

## Called for whoever is on a trip (Agents._villager, Kin.tick) before anything else is thought of. False: the trip is
## over, they are their own again.
func drive(u: Agents.Unit, dt: float) -> bool:
	var tr: Trip = trips.get(u)
	if tr == null:
		u.wt = NONE
		return false
	var a = g.agents
	var want: String = "pickup" if u.wt == STORE else ("haul" if u.wt == OUT or u.wt == STEP or u.wt == BACK else "water")
	var gone: bool = u.wt != BACK and u.wt != POUR and u.wt != FEET and (tr.src == null or not g.blds.has(tr.src) or tr.src.woe != "")
	if u.state != want or u.home != tr.home or not g.blds.has(tr.home) or u.ill > 0.0 or gone:
		ended = "stage %d: state '%s' for '%s'%s" % [u.wt, u.state, want, ", the source gone" if gone else ""]
		stop(tr)   # called away, moved house, the Well gone: no more of it
		return false
	tr.t += dt
	match u.wt:
		STORE:
			u.anim = "walk"
			if a.step(u, dt):
				var got := g.pickup(tr.src, "air", clampf(spare(tr.src, tr), 0.0, TRIP))
				if got <= 0.0:
					ended = "nothing left at the store"
					stop(tr)
					return false
				a._carry(u, tr.src, "air", got, tr.home)
				u.pack = pack_of(tr, true)
				u.bear = Cargo.bear(u.pack)
				_go_in(u, tr.home, pour_at(tr.home))
				u.wt = BACK
		HOME:
			u.anim = "walk"
			if a.step(u, dt):
				a._face(u, pour_dir(tr.home), 1.0)
				u.wt = OUT
				u.pause = Cargo.UP_LEN
				_bear(tr, false, tr.home, tr.src)
				a.go(u, a.apart(u, wait_at(tr.src, at_well(tr.src))))
				_show(tr.home)
		OUT:
			if _haul(u, dt):
				tr.since = a.clock
				if _turn(tr):
					u.wt = STEP
					_to_rim(tr)
				else:
					u.wt = WAIT
					u.state = "water"
					tr.t = 0.0
					_cue(tr)
		WAIT:
			if _setting(tr):
				return true
			u.anim = "water_wait"
			var to := g.door(tr.src) - u.pos
			for o: Trip in trips.values():
				if o != tr and o.src == tr.src and o.u.wt == WAIT:
					to = o.u.pos - u.pos   # a word with whoever else waits
			a._face(u, to, dt)
			if _turn(tr) and tr.t > 1.0:
				u.wt = STEP
				u.pause = Cargo.UP_LEN
				_bear(tr, false, tr.home, tr.src)
				_to_rim(tr)
		STEP:
			if _haul(u, dt):
				u.wt = DRAW
				u.state = "water"
				tr.t = 0.0
				tr.n = 0
				_cue(tr, 0.03 if tr.src.lvl >= 2 else 0.0)
		DRAW:
			a._face(u, draw_dir(tr.src), dt * 2.0)
			if _setting(tr):
				return true
			u.anim = "water_draw"
			_eyes(u)
			if tr.t >= tr.n * 8.4 + 6.4:   # the bucket is tipped: that much leaves the Well
				tr.n += 1
				var got := g.stock_take(tr.src, "air", clampf(spare(tr.src, tr) + (TRIP - u.loot), 0.0, minf(BUCKET, TRIP - u.loot)))
				g.piles.took(tr.src, "air", got, "short")
				u.loot += got
			elif tr.n > 0 and tr.t >= tr.n * 8.4 - 0.4 and (u.loot >= TRIP - 0.5 or tr.n >= 3):   # the bucket has gone back down
				if u.loot <= 0.0:
					ended = "the Well was dry"
					stop(tr)
					return false
				u.wt = BACK
				u.pause = Cargo.UP_LEN
				_bear(tr, true, tr.src, tr.home)
				_go_in(u, tr.home, pour_at(tr.home))
				u.path.insert(0, a._world(tr.src, CORNER.x, CORNER.y))
		BACK:
			if _haul(u, dt):
				if u.pos.distance_to(pour_at(tr.home)) > 0.4:   # the jar has been moved meanwhile: round to where it is now
					_go_in(u, tr.home, pour_at(tr.home))
					return true
				u.wt = POUR
				u.state = "water"
				u.pack = ""
				u.at = 0.0
				tr.t = 0.0
				_cue(tr)
				_show(tr.home)
		POUR:
			u.anim = "water_pour"
			_eyes(u)
			a._face(u, pour_dir(tr.home), dt * 3.0)
			if u.loot > 0.0 and tr.t >= AnimsHomeWater.POUR_AT:
				_into(tr)
			if tr.t >= AnimsHomeWater.POUR_LEN:
				if (u.serial + g.day) % 3 == 0 and jar(tr.home) > 4.0 and not Prefs.low:
					u.wt = FEET
					u.at = 0.0
					tr.t = 0.0
					_show(tr.home)
				else:
					_end(tr)
		FEET:
			u.anim = "water_feet"
			if tr.t >= AnimsHomeWater.FEET_LEN:
				_end(tr)
	return true

## What is carried goes into the house jar (what does not fit is not lost: it goes to the stores).
func _into(tr: Trip) -> void:
	var u := tr.u
	var n := u.loot
	u.loot = 0.0
	if n <= 0.0:
		return
	var put := 0.0
	if g.blds.has(tr.home):
		put = fill(tr.home, n)
		fetched += put
		if tr.src != null and not D.is_store(tr.src.id):
			g.piles.laid(tr.src, tr.home, "air", put)
	if n - put > 0.01:
		# (what came out of a store goes back into it: that is nothing brought home)
		g.deliver(tr.src if tr.src != null and g.blds.has(tr.src) and not D.is_store(tr.src.id) else null, "air", n - put, Vector3(u.pos.x, 1.0, u.pos.y))
	g.changed.emit()

## The trip ends here, whatever stage it was at: what is in hand is counted into the jar.
func stop(tr: Trip) -> void:
	_into(tr)
	_end(tr)

## Agents._drop_load asks before it puts a load down: water for the house goes into its jar.
func let_go(u: Agents.Unit) -> void:
	var tr: Trip = trips.get(u)
	u.wt = NONE
	if tr != null:
		_uncue(u)
		_into(tr)
		trips.erase(u)
		if g.blds.has(tr.home):
			_show(tr.home)

func _end(tr: Trip) -> void:
	var u := tr.u
	trips.erase(u)
	var mine: bool = u.wt != NONE and u.state in ["water", "haul", "pickup"] and not u.led and not u.held
	u.wt = NONE
	_uncue(u)
	if mine:
		u.state = "idle"
		u.timer = randf_range(0.8, 2.5)
		u.pause = 0.0
		u.pack = ""
		u.cargo = ""
		u.src = null
		u.dst = null
		u.want = 0.0
		u.speed = D.WALK
		u.path = PackedVector2Array()
		u.pi = 0
	elif u.pack.begins_with("buyung/") or u.pack.begins_with("buluh/"):   # (called away in the middle of it: what they
		u.pack = ""                                                     # do next is not ours to say, but the vessel is home)
		u.cargo = ""
		u.src = null
		u.dst = null
		u.pause = 0.0
	if g.blds.has(tr.home):
		_show(tr.home)

## Review (--homewater=draw and the like, ReviewHomeWater.stage): somebody is put into the middle of a trip, at the place where
## that stage of it is done.
func place(u: Agents.Unit, src: Game.Bld, kind: int, stage: int, k := 0) -> Trip:
	var a = g.agents
	var tr := Trip.new()
	tr.u = u
	tr.home = u.home
	tr.src = src
	tr.kind = kind
	trips[u] = tr
	a._leave_place(u)
	u.mate = null
	u.beat = null
	u.lift = 0.0
	u.gr = 0.0
	u.pause = 0.0
	u.loot = 0.0
	u.path = PackedVector2Array()
	u.pi = 0
	u.walking = false
	u.speed = D.WALK
	u.node.visible = true
	u.state = "water"
	u.pack = ""
	u.at = 0.0
	u.wt = stage
	tr.t = Cargo.DOWN_LEN + 0.1
	match stage:
		DRAW:
			u.pos = draw_at(src)
			a._face(u, draw_dir(src), 9.0)
			_cue(tr, 0.03 if src.lvl >= 2 else 0.0)
		WAIT:
			u.pos = wait_at(src, k)
			tr.since = a.clock + k
			_cue(tr)
		OUT, BACK:
			var from := g.door(tr.home if stage == OUT else src)
			var to := g.door(src if stage == OUT else tr.home)
			u.pos = a.apart(u, from.lerp(to, 0.25 + 0.2 * k))
			u.loot = TRIP if stage == BACK else 0.0
			_bear(tr, stage == BACK, tr.home if stage == OUT else src, src if stage == OUT else tr.home)
			if stage == OUT:
				a.go(u, a.apart(u, wait_at(src, at_well(src))))
			else:
				_go_in(u, tr.home, pour_at(tr.home))
		POUR, FEET:
			u.pos = pour_at(tr.home)
			a._face(u, pour_dir(tr.home), 9.0)
			u.loot = TRIP if stage == POUR else 0.0
			tr.t = 0.0
			_cue(tr)
	u.node.position = Vector3(u.pos.x, u.node.position.y, u.pos.y)
	_show(tr.home)
	return tr

# ---------- the player's own villager (Walk) ----------

## May the one who is walked draw water here for their own home? (A Well with water, a home with room in its jar.)
func may_draw(u: Agents.Unit, b: Game.Bld) -> bool:
	return on() and b != null and b.id == "perigi" and u.home != null and is_home(u.home) and u.loot <= 0.0 \
		and room(u.home) - jar(u.home) >= BUCKET and spare(b) >= BUCKET

## ...and pour it out at home?
func may_pour(u: Agents.Unit, b: Game.Bld) -> bool:
	return on() and b != null and b == u.home and u.cargo == "air" and u.loot > 0.0 and u.pack_own

## The walked villager has drawn: the water is in their vessel (and gone from the Well).
func drawn(u: Agents.Unit, b: Game.Bld) -> void:
	var got := g.stock_take(b, "air", clampf(spare(b), 0.0, TRIP))
	if got <= 0.0:
		return
	g.piles.took(b, "air", got, "short")
	u.loot = got
	u.cargo = "air"
	u.src = b
	u.dst = u.home
	u.pack = tote(u)
	u.pack_own = true
	u.bear = Cargo.bear(u.pack)
	_show(u.home)

## ...and has poured it into their own jar.
func poured(u: Agents.Unit) -> void:
	var tr := Trip.new()
	tr.u = u
	tr.home = u.home
	tr.src = u.src
	_into(tr)
	u.cargo = ""
	u.pack = ""
	u.pack_own = false
	u.src = null
	u.dst = null
	if u.home != null:
		_show(u.home)

func _carry_on(u: Agents.Unit) -> void:
	var tr := Trip.new()
	tr.u = u
	tr.home = u.home
	tr.src = u.src if u.src != null and g.blds.has(u.src) else null
	tr.kind = kind_of(u)
	trips[u] = tr
	u.wt = BACK
	u.pause = 0.0
	u.speed = D.WALK
	_bear(tr, true, tr.src, tr.home)
	_go_in(u, tr.home, pour_at(tr.home))

## The vessel kind of somebody, for the animations' cue.
func kind_of(u: Agents.Unit) -> int:
	return 2 if u.comm in BAMBOO else (0 if u.fem else 1)

# ---------- what is seen at the house ----------

static func of(b: Game.Bld) -> MeshInstance3D:
	return b.node.get_node_or_null(NAME) as MeshInstance3D if b != null and b.node != null and is_instance_valid(b.node) else null

## How full the jar looks: 0 dry .. 4 full, the lid on.
func level(b: Game.Bld) -> int:
	var f := jar(b) / room(b)
	return 4 if f > 0.8 else (3 if f > 0.5 else (2 if f > 0.25 else (1 if jar(b) >= 0.5 else 0)))

## Brings the jar by the steps into line with what is in it, and with which vessels are out.
func _show(b: Game.Bld) -> void:
	if not on() or b.node == null or not is_instance_valid(b.node) or not is_home(b):
		return   # (on a short run the jar is part of the house's model, full, as it always was: Game._make_node)
	var mi := of(b)
	if mi == null:
		mi = MeshInstance3D.new()
		mi.name = NAME
		mi.set_meta("key", "")
		b.node.add_child(mi)
	var at := spot(b)   # (it is moved if the house is turned, or somebody builds right before it)
	mi.position = Vector3(at[0].x, 0.0, at[0].y)
	mi.rotation.y = at[1]
	var bamboo: bool = _bamboo.has(b.uid)
	var pots := 1 if bamboo else 2
	var pole := not bamboo
	var lvl := level(b)
	var glaze := 1 if b.id == "rumah" and b.lvl >= 3 else 0
	var from := 0
	for tr: Trip in trips.values():
		if tr.home == b and (tr.u.wt == POUR or tr.u.wt == FEET):
			lvl = mini(lvl, 3)   # (somebody is at the jar: its lid is off)
		if tr.home != b or tr.u.wt == STORE or tr.u.wt == HOME or tr.u.wt == FEET:
			continue
		if tr.kind == 1:
			pots -= 1 if tr.u.wt == POUR else 2
			pole = pole and tr.u.wt == POUR
			from = 1 if tr.u.wt == POUR else from
		else:
			pots -= 1
	if g.agents != null:
		for u: Agents.Unit in g.agents.folk:   # the player's own villager, out with the household's vessel
			if u.home == b and u.led and u.pack_own and u.cargo == "air" and u.loot > 0.0:
				pots -= 2 if kind_of(u) == 1 else 1
				pole = pole and kind_of(u) != 1
	pots = maxi(pots, 0)
	var key := "%d/%d/%d/%d/%d/%d" % [lvl, pots, int(bamboo), int(pole), glaze, from]
	if str(mi.get_meta("key")) == key:
		return
	mi.set_meta("key", key)
	if not _meshes.has(key):
		var mb := MB.new()
		var lean: int = Later.of("props").lean
		Later.of("props").lean = 2
		AnimsHomeWater.jar(mb, lvl, pots, bamboo, pole, Color(0.18, 0.38, 0.5) if glaze == 1 else Color(0.5, 0.29, 0.18), from)
		Later.of("props").lean = lean
		_meshes[key] = mb.build()
	mi.mesh = _meshes[key]

# ---------- what is told ----------

## The row of a home's card: how much is in the jar and how long it will last. (Nothing on a short run.)
func row(b: Game.Bld) -> Dictionary:
	if not on() or not is_home(b):
		return {}
	var d := days(b)
	var txt := "%d/%d" % [int(roundf(jar(b))), int(room(b))]
	if b.res > 0:
		txt += " · " + (L.t("water_days", [("%.1f" % d).trim_suffix(".0")]) if d >= 0.05 else L.t("water_none"))
	return g._row("air", txt, "warn" if short(b) else "", "tip_water_jar", [("%.1f" % USE).trim_suffix(".0"), int(TRIP)])

## Homes on the Well's card and the goods card: "3 homes short of water" ("" when none is).
func short_line() -> String:
	return L.t("water_short_n", [_short]) if on() and _short > 0 else ""

## What the goods card of water adds: who uses it, and whether homes are short.
func note() -> String:
	if not on():
		return ""
	return "\n" + Later.of("chain")._all_of(Later.of("chain").uses("air")) + ("\n" + short_line() if _short > 0 else "")

## What the player's own villager shows in hand: the household's vessel, filled at the Well ("" none).
func tote(u: Agents.Unit) -> String:
	return Cargo.pack("buluh" if kind_of(u) == 2 else "buyung", way(u, kind_of(u)), 2) if u.cargo == "air" and u.loot > 0.0 and u.wt == NONE and on() else ""

## What somebody on a trip is doing, as the small pill over their head tells it (Doing.task): first on foot to the
## Well (or the store), the water while it is drawn, then the water, an arrow and the house it is for.
func task(u: Agents.Unit) -> Array:
	var tr: Trip = trips.get(u)
	if tr == null:
		return []
	match u.wt:
		STORE:
			return ["water:go", ["walk", "air"], ""]
		HOME, OUT:
			return ["water:go", ["walk", tr.src.id], ""] if tr.src != null else []
		STEP, DRAW:
			return ["water:draw", ["air"], ""]
		BACK, POUR:
			return ["water:home", ["air", "right", tr.home.id], ""]
	return []

## ...and the set of lines they would speak from about it (Says.doing; "" = not out for water).
func saying(u: Agents.Unit) -> String:
	match u.wt:
		STORE, HOME, OUT:
			return "fetch_go"
		WAIT:
			return "fetch_wait"
		STEP, DRAW:
			return "fetch_draw"
		BACK:
			return "fetch_home"
		POUR, FEET:
			return "fetch_pour"
	return "fetch_home" if u.cargo == "air" and u.home != null and u.dst == u.home else ""   # (the player's own villager)

## How the households have fared for water, in a line (the auto-player's log).
func report() -> String:
	var have := 0.0
	var all := 0.0
	var homes := 0
	for b in g.blds:
		if is_home(b) and b.res > 0:
			homes += 1
			have += jar(b)
			all += room(b)
	var keepers := 0
	var lying := 0.0
	for b in g.blds:
		if b.id == "perigi":
			keepers += b.workers
			lying += g.stock_of(b, "air")
	return "%d homes, %d Wells with %d keepers (water at them %d, in the stores %d), the jars %d %% full, %d loads fetched, the most out at once %d; short now %d, at the worst %d, %.0f home-minutes in all; happiness %.1f lower for it" % [homes, g.count("perigi"), keepers, int(lying), int(g.res.get("air", 0.0)), int(100.0 * have / maxf(1.0, all)), int(fetched / TRIP), most, _short, worst, dry_time / 60.0, dip()]

# ---------- the save ----------

func save() -> Dictionary:
	var dry: Array = []   # (a building's stock is written only where there is some: an empty jar is named here)
	for b in g.blds:
		if is_home(b) and jar(b) < 0.01:
			dry.append([b.i, b.j])
	return {"grace": grace, "told": told.keys(), "fetched": snappedf(fetched, 0.1), "dry": dry}

## From a save. One written before households used water has nothing to give: every jar is filled, and a kampung
## without a Well is told so, with days of grace before any home counts as short.
func load_from(d: Variant) -> void:
	used = on()
	trips.clear()
	told.clear()
	_owed = 0.0
	most = 0
	_short = 0
	_dry = 0
	if not on():
		return
	if d is Dictionary:
		grace = int(d.get("grace", 0))
		fetched = float(d.get("fetched", 0.0))
		for k: Variant in d.get("told", []):
			told[str(k)] = true
		for e: Variant in d.get("dry", []):
			var at: Game.Bld = g.occ.get(Vector2i(int(e[0]), int(e[1]))) if e is Array and e.size() == 2 else null
			if at != null and is_home(at) and not at.stock.has("air"):
				at.stock["air"] = 0.0
		for b in g.blds:
			built(b)
		return
	fetched = 0.0
	grace = 0
	for b in g.blds:
		if is_home(b):
			fill(b)
	if g.count("perigi") == 0:
		grace = g.day + GRACE
		told["well"] = true
		g.toast.emit(L.t("water_well"), 0)
