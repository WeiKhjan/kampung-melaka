class_name WaterPlay
extends Node3D
## Play in the water. Of a free afternoon (and on the morning of a feast day) villagers who live within a sensible walk
## go down to the pool under the falls or to the beach - where a place has neither, to a shallow of the river bank -
## and play there in small parties: children with a parent or a grandparent, friends, a couple, a family. Nothing is
## built for it (the little stage of planks they leap from is there of itself) and it costs nothing; those who played
## go home a little happier (joy(), counted in Game._refresh_needs).
##
## The villagers are borrowed the way a festival borrows them (Agents.Unit.director): while they are here nobody else
## moves or poses them. Everybody keeps to water they can stand in (DEPTH, by age), and a place is never where boats
## land or people work at the water (_keep_off). Nobody comes at night, in rain, a storm or a flood, during a raid,
## on the day of a funeral, or in a short run of Cabaran (whose luck is not touched: the dice here are our own).
##
## People play in their everyday dress with the cloth tucked up, as was usual: a figure is one welded mesh, and
## clothes never change before the player's eyes (Agents._change). What they took off first lies folded on the bank.
##
##   places[]            the play places of this land ("pool", "beach", "river"), found by survey()
##   spawn(kind, who)    a party, now, whatever the hour (checks and pictures)
##   offer / begin / led the walker's own "Play in the water" (Walk)
##   joy()               what it adds to the kampung's happiness just now

const HOURS := Vector2(0.34, 0.52)   # when a party may set out (DaySky.t): the afternoon, until shortly before dark
const MORNING := Vector2(0.05, 0.2)   # ...and the morning of a feast day
const DARK := 0.545                  # from then on it is night
const HOME_BY := 0.535                # everybody is on the way out of the water by then
const CAP := {"pool": 6, "beach": 8, "river": 5}        # at one place at once, on a wide screen
const CAP_TALL := {"pool": 5, "beach": 6, "river": 4}   # on an upright phone
const CAP_LOW := {"pool": 3, "beach": 4, "river": 3}    # with Saver
const REACH := 24.0            # tiles from a door to the water that are still a sensible walk
const WAY_MOST := 50.0         # ...and seconds on the paths
const STAY := Vector2(48.0, 80.0)
const GAP := Vector2(12.0, 36.0)   # seconds between two parties setting out for one place
const JOY_EACH := 0.25         # happiness for each who played and went home, fading over a day like the other pleasures
const JOY_MAX := 2.0
const PLAYED := 12.0           # seconds at the water that count as having played
const DEPTH := [0.34, 0.5, 0.5]    # how far out from the bank (Terrain.water_dist) a child, a grown-up and an old one go: the water to the waist
const SWIM := 0.6                  # a grown-up who swims a few strokes: still where they can stand
const SINK := [0.1, 0.17, 0.16]    # how deep each stands at most
const STEP := 0.6              # from one person's place on the bank to the next
const SLOTS := {"pool": Vector2i(3, 6), "beach": Vector2i(6, 9), "river": Vector2i(4, 7)}   # a place is so many of them long: at least, at most
const CAM := Vector2(0.70711, 0.70711)   # the way to the camera on the map
const ROCK_OUT := 0.5         # how far from the end of the stage a leap carries
const DECK_BACK := 0.62       # how far back on its planks the run-up begins
const FOOT := 1.04            # ...and how far behind its end one waits before its steps
const JUMPERS := 3            # so many children at a time go round and round
const LEAPS := ["tuck_jump", "pencil_jump", "star_jump", "pair_jump"]
const LOOK := [0.75, 1.1, 0.5, 1.0]    # seconds each looks down first
const RUN_UP := [0.5, 0.0, 0.5, 0.55]  # ...and runs up (straight as a pencil: from a stand at the edge)
const DEEP := [0.65, 1.0, 0.3, 0.8]    # how deep each goes, and how much water it throws up
const WIDE := [1.1, 0.8, 1.35, 1.0]
const AIR := 0.72             # seconds in the air
const WAVE_EVERY := 6.4        # the surf, as shaders/shore.gdshaderinc draws it
const WAVE_OUT := 2.7
const WAVE_IN := 0.52

## Who can take a part: k a child, a a grown-up, e an old one. What a party plays is drawn from these, the parts
## for two first (see _cast); "at": p pool, b beach, r river bank.
const PARTS := {
	"fall": {"at": "p", "who": "a"},         # under the fall, the head back (too deep for a child)
	"jump": {"at": "pr", "who": "k"},        # off the jumping stage, one after another: knees up, straight, like a star, two hand in hand
	"float": {"at": "pr", "who": "a"},       # on the back
	"hair": {"at": "pr", "who": "k"},        # washing the hair (a child: the grown-ups keep their headcloths on)
	"fill": {"at": "pr", "who": "a"},        # filling a bamboo tube
	"sit": {"at": "pbr", "who": "ae"},       # sitting with the feet in
	"watch": {"at": "pbr", "who": "e"},      # an old one on the bank, the stick across the knees
	"wave": {"at": "b", "who": "k"},         # running from the wave, and back after it
	"jumpwave": {"at": "b", "who": "ka"},    # to the waist, jumping the waves
	"heap": {"at": "b", "who": "k"},         # a heap of wet sand with a leaf flag
	"crab": {"at": "br", "who": "k"},        # after crabs and shells at the edge
	"boat": {"at": "pbr", "who": "k"},       # a coconut-husk boat with a leaf sail
	"skip": {"at": "br", "who": "ae"},       # skipping stones
	"swim": {"at": "br", "who": "a"},        # a few strokes and back
}
const PAIRS := {
	"splash": {"at": "pbr", "who": ["ka", "ka"]},   # splashing each other
	"swing": {"at": "pbr", "who": ["a", "k"]},      # a child swung through the water by the hands
	"chase": {"at": "b", "who": ["k", "k"]},        # chasing along the wet line
}
const BARE_HEAD := ["fall", "float", "swim"]   # not in a broad straw hat
const AGE := "kae"

## What is said over heads by people at play (Says: the "scene" they are in). [中文, English, Bahasa Melayu]
const WORDS := {
	"water_go": [
		["走，玩水去！", "Come, to the water!", "Jom main air!"],
		["等等我！", "Wait for me!", "Tunggu saya!"],
	],
	"water_kid": [
		["再来一次！", "Again! Again!", "Lagi! Lagi!"],
		["水好凉啊！", "Ooh, it's cold!", "Sejuknya air!"],
		["看我的！", "Watch me!", "Tengok saya!"],
		["我还不想回家！", "Not home yet, please!", "Belum nak balik!"],
	],
	"water_sea": [
		["浪来了，快跑！", "Here it comes, run!", "Ombak datang, lari!"],
		["我捡到贝壳了！", "I found a shell!", "Saya jumpa kulit siput!"],
	],
	"water_grown": [
		["这水真凉快。", "Ah, that is good and cool.", "Segarnya air ini."],
		["别走太深啊！", "Not too deep, now!", "Jangan pergi dalam!"],
		["一天的累都洗掉了。", "There goes the day's work.", "Hilang penat sehari."],
	],
	"water_old": [
		["我小时候也这么玩。", "I played just so, once.", "Dulu saya pun main begini."],
		["慢点，慢点！", "Easy now, easy!", "Perlahan-lahan!"],
		["听他们笑，真好。", "How good to hear them laugh.", "Seronok dengar mereka ketawa."],
	],
	"water_home": [
		["晒一晒就干了。", "The sun will dry us.", "Nanti kering kena matahari."],
		["明天再来！", "Let's come again!", "Nanti kita datang lagi!"],
	],
}
## The motions that are ours alone (Life.doing reads them as "playing in the water" on the player's own villager).
const MINE := ["fall_shower", "splash_at", "splash_hit", "tuck_jump", "pencil_jump", "star_jump", "pair_jump", "come_up", "swing_hold", "swing_ride", "feet_in", "wash_hair",
	"fill_tube", "bank_watch", "wave_flee", "wave_jump", "sand_dig", "crab_hunt", "husk_boat", "skip_stone", "dry_off"]

class Place:
	var kind := ""
	var at := Vector2.ZERO      # the middle of its bank, on the dry side of the water line
	var into := Vector2.ZERO    # from there into the water
	var along := Vector2.ZERO   # along the bank
	var half := 2.0
	var pts := PackedVector2Array()    # the bank, a step (STEP) apart: one for each slot
	var dirs := PackedVector2Array()   # ...and the way into the water at each
	var land := PackedVector2Array()   # ...and the nearest open ground up the bank from each: where one comes down to it and goes home from
	var rock_into := Vector2.ZERO
	var slots: Array = []       # places along the bank: who has each (Mem or null)
	var veil: Array = []        # ...and whether reeds stand before it (taken last: whoever plays there is half hidden)
	var wait := 6.0             # seconds until the next party may set out
	var rock := Vector2.INF     # pool, river: the end of the stage to jump from
	var round_ := 1.0           # ...and on which side of it one comes out again (1: to the left of the leap)
	var top := 0.2              # ...and how high its planks are
	var queue: Array = []       # who waits behind it (Mem), the first first
	var turn: Mem               # whose leap it is,
	var duo: Mem                # and who goes hand in hand with them
	var hail := 0.0             # seconds of cheering left
	var hailed := Vector2.ZERO
	var under := Vector2.INF    # pool: the place in the spray at the foot of the fall
	var way := PackedVector2Array()   # ...and the way there through the shallows, round the edge of the pool
	var things: Array[Node3D] = []
	var score := 0.0

class Mem:
	var u: Agents.Unit
	var role := ""
	var st := 0               # the step of the part (0: on the way to where it begins)
	var t := 0.0              # seconds in that step
	var k := -1               # the slot along the bank
	var a := 0.0              # ...and how far that is from the middle
	var dry := Vector2.ZERO   # their own place on the bank
	var goal := Vector2.ZERO  # where the part begins
	var mate: Mem
	var lead := false
	var here := false         # has come down to the water
	var most := 40.0          # seconds they may take to come
	var n := 0                # times round
	var fun := 0.0            # seconds of play so far
	var limit := 0.34         # how far out they may go
	var sink := 0.1
	var f := 0.0
	var away := false         # on the way out, or drying
	var gone := false         # let go
	var tempo := 1.0
	var step_t := 0.0
	var trail := PackedVector2Array()   # the way they have yet to wade before anything else (round the pool from the fall, or to it)
	var place: Place
	var leap := 0            # which of LEAPS it is
	var hit := false         # ...and whether they have met the water
	var soaked := 0.0        # seconds they still drip
	var swam := false        # was, or is, where only a swimmer goes
	var arc := Vector2.ZERO    # the swing: which way its middle points...
	var arc_at := Vector2.INF  # ...from where

class Group:
	var place: Place
	var mem: Array = []
	var t := 0.0              # seconds since the first of them came to the water (-1: nobody yet)
	var age := 0.0
	var stay := 60.0
	var going := false
	var hurry := false
	var swapped := false
	var hold := false         # pictures: they stay at what they were given to play
	var heap: Node3D

var g: Game
var main: Node
var places: Array = []        # Place
var groups: Array = []        # Group
var rng := RandomNumberGenerator.new()
var force := false            # checks and pictures: parties are sent by hand only (spawn), and stay until they are sent home
var _found := Vector2.INF
var why := {}                 # kind of place -> {why a stretch of bank would not do: how many}, from the last survey
var eager := false            # checks: everybody feels like it today
var _joy := 0.0
var _site := -2
var _land: Terrain
var _blds := -1
var _bank := {}               # kind -> the bank points of this land that might do [Vector2]
var _slow := 0.0
var _survey_t := 0.0
var _went := {}               # pid -> the day they last went
var _wt := 0.0                # the clock the surf is drawn by, near enough
var _wt_from := -1.0
var _my_leaps := 0
var _fx: Array = []           # footprints: [node, age, life]
var _sound_t := {}
var _laugh_t := 4.0
# the walker's own
var _me: Mem
var _me_place: Place
var _me_what := ""
var _me_from := Vector2.ZERO
var _me_day := -1
var _off_t := -9.0
var _off := ""
var _off_at := Vector2.INF
# for the check (tools/check.sh waterplay)
var seen := {}                # part -> seconds it was played
var came := [0, 0, 0]         # children, grown-ups and old ones who came down to the water
var homes := 0                # who went home having played
var most := {}                # kind of place -> the most there at once
var deepest := -9.0           # how far beyond their depth anybody ever was (never above 0)
var rings := 0                # splashes and ripples made
var backs := 0                # times a child splashed back at the walker

static func open(game: Game) -> WaterPlay:
	var w := WaterPlay.new()
	w.name = "WaterPlay"
	w.g = game
	w.rng.seed = 20241
	game.add_child(w)
	return w

func joy() -> float:
	return _joy

## The sets of WORDS somebody of a party speaks from just now ([] = they are not of one).
func words(u: Agents.Unit) -> Array:
	for gr: Group in groups:
		for m: Mem in gr.mem:
			if m.u != u or m.gone:
				continue
			if not m.here:
				return ["water_go"]
			if m.away:
				return ["water_home"]
			if u.age == 0:
				return ["water_kid", "water_sea"] if gr.place.kind == "beach" and m.role != "back" else ["water_kid"]
			return ["water_old" if u.age == 2 else "water_grown"]
	return []

## Whatever they carry (a stick, a basket, a hoe) is laid by while they are in the water, and taken up again on land.
func _hands(m: Mem) -> void:
	var bare := _wd(m.u.pos) < 0.1 and m.u.anim != "fill_tube"
	if bare != m.u.wet:
		m.u.wet = bare
		m.u.worn = ""   # (Agents._dress sees to it, now and at every change of what they do)

# ---------- when ----------

## Why nobody plays in the water just now ("" = they may). Asked a few times a minute, and by the walker.
func shut() -> String:
	if g.run != null:
		return "run"
	if g.sky.raining or g.sky.heavy or g.sky.rain_strength > 0.2:   # (while it rains, and after it for as long as the sea is rough)
		return "rain"
	if g.haz != null and (g.haz.storm > 0.0 or g.haz.level > 0.0):
		return "storm"
	if g.agents.has_foe():
		return "raid"
	if g.fest != null and g.fest.events != null and (g.fest.events.burial != null or (str(g.fest.events.now.get("kind", "")) == "funeral" and int(g.fest.events.now.get("day", -1)) == g.day)):
		return "funeral"
	if g.sky.is_night() or g.phase() == "sleep" or (g.sky.t >= DARK and g.sky.t < D.WAKE_AT):
		return "night"
	return ""

## May a party set out at this hour? (The morning only on a feast day.)
func hour_ok() -> bool:
	var t: float = g.sky.t
	if t >= HOURS.x and t < HOURS.y:
		return true
	return t >= MORNING.x and t < MORNING.y and g.fest != null and not g.fest.today.is_empty()

func cap(kind: String) -> int:
	if Prefs.low:
		return int(CAP_LOW[kind])
	var vs := get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(1280, 720)
	return int((CAP_TALL if vs.x < vs.y else CAP)[kind])

func count(pl: Place) -> int:
	var n := 0
	for gr: Group in groups:
		if gr.place == pl:
			for m: Mem in gr.mem:
				n += int(not m.gone)
	return n

# ---------- the places ----------

static func _wd(p: Vector2) -> float:
	return Terrain.water_dist(p.x, p.y)

## The way up the bank at a point: towards dry land.
static func _up(p: Vector2) -> Vector2:
	var e := 0.08
	var v := Vector2(_wd(p + Vector2(e, 0)) - _wd(p - Vector2(e, 0)), _wd(p + Vector2(0, e)) - _wd(p - Vector2(0, e)))
	return v.normalized() if v.length_squared() > 1e-8 else Vector2.ZERO

## The point near p that lies d from the water's edge (negative: so far out in the water).
static func _snap(p: Vector2, d: float) -> Vector2:
	for k in 6:
		var w := _wd(p)
		if absf(w - d) < 0.008:
			break
		p += _up(p) * (d - w)
	return p

## Where the fall strikes its pool.
static func fall_foot() -> Vector2:
	if Terrain.fall_at().x < 0.0:
		return Vector2.INF
	return Terrain._out(8.42, 6.78) if Terrain.site_id == 1 else Terrain._out(6.32, 6.32)

## The bank points of this land, looked for once: every tile's width of water's edge, by the kind of water.
func _banks() -> void:
	_bank = {"pool": [], "beach": [], "river": []}
	var fall := Terrain.fall_at()
	var pool_r: float = float(Terrain._pools[0][2]) if fall.x > 0.0 and not Terrain._pools.is_empty() else 0.0
	var done := {}
	for j in Terrain.N:
		for i in Terrain.N:
			var p := Vector2(i + 0.5, j + 0.5)
			var w := _wd(p)
			if w < -0.3 or w > 1.0:
				continue
			p = _snap(p, 0.12)
			var key := Vector2i(floori(p.x * 1.6), floori(p.y * 1.6))
			if done.has(key) or absf(_wd(p) - 0.12) > 0.03 or p.x < 1.5 or p.y < 1.5 or p.x > Terrain.N - 1.5 or p.y > Terrain.N - 1.5:
				continue
			done[key] = true
			var sea := Terrain.sea_w(p.x, p.y, 0.12)
			if fall.x > 0.0 and p.distance_to(fall) < pool_r + 0.6:
				(_bank["pool"] as Array).append(p)
			elif sea > 0.7:
				(_bank["beach"] as Array).append(p)
			elif sea < 0.2 and (fall.x < 0.0 or p.distance_to(fall) > pool_r + 2.0):
				(_bank["river"] as Array).append(p)

## Looks for the play places of this land as it is built on now: a pool under falls, a beach with surf, and where
## there is neither, a shallow of the river bank. Each lies where most homes are near and nothing at the water is in the way.
func survey() -> void:
	if _site != Terrain.site_id or _land != g.terrain:
		_site = Terrain.site_id
		_land = g.terrain
		_banks()
	_blds = g.blds.size()
	var keep: Array = []
	for pl: Place in places:
		if count(pl) > 0:
			keep.append(pl)
		else:
			_clear_place(pl)
	places = keep
	var doors := PackedVector2Array()
	var had := {}
	for l: Array in [g.agents.folk, g.agents.kin]:
		for u: Agents.Unit in l:
			if u.home != null and not had.has(u.home):
				had[u.home] = true
				doors.append(g.door(u.home))
	if doors.is_empty():
		return
	var off := _keep_off()
	why = {}
	var kinds: Array = []
	if Terrain.fall_at().x > 0.0:
		kinds.append("pool")
	if Terrain.sea_beach():
		kinds.append("beach")
	if kinds.is_empty():
		kinds.append("river")
	for kind: String in kinds:
		if place_of(kind) != null:
			continue
		# the stretches of bank with most homes near first: the first of them that will do is the place
		var order: Array = []
		for c: Vector2 in _bank[kind]:
			var s := 0.0
			for d in doors:
				s += maxf(0.0, 1.0 - d.distance_to(c) / REACH)
			if s > 0.0:
				order.append([s, c])
		order.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) > float(y[0]))
		var tried := 0
		var good := 0
		var best: Place = null
		for e: Array in order:
			var pl := _front(kind, e[1], off)
			tried += 1
			if pl != null:
				var hid := 0.0
				for k in pl.pts.size():
					pl.veil.append(_veiled(_snap(pl.pts[k], -0.3)))
					hid += float(pl.veil[k]) / pl.pts.size()
				pl.score = float(e[0]) * (1.0 - 0.6 * hid)   # (nearly as near, and people are seen there: better)
				good += 1
				if best == null or pl.score > best.score:
					best = pl
				if hid == 0.0 or good >= 8:
					break
			if tried >= 60:   # (a land built up to every bank: not today)
				break
		if best != null:
			_fit_out(best)
			places.append(best)

## What a place keeps clear of: [point, radius]. Where boats land and fishers work, the ferries, the bridges, the
## visitors' landing and their bathing places, the rapids, and whatever stands in the water.
func _keep_off() -> Array:
	var off: Array = []
	for b in g.blds:
		var def: Dictionary = D.B.get(b.id, {})
		if def.get("water", false) or b.id in ["jeti", "pelabuhan", "pangkalan", "tepian", "pangkalan_balak"]:
			var r := b.cut if b.cut.has_area() else Rect2(b.i, b.j, b.w(), b.d())
			off.append([r.get_center(), 2.4 + 0.5 * maxf(r.size.x, r.size.y)])
	for t: Vector2i in g.terrain.ferry:
		off.append([Vector2(t.x + 0.5, t.y + 0.5), 2.5])
	for t: Vector2i in g.terrain.bridge:
		off.append([Vector2(t.x + 0.5, t.y + 0.5), 1.8])
	for s: Vector3 in g.terrain.snags:
		off.append([Vector2(s.x, s.y), s.z + 0.3])
	for r: Vector3 in Terrain.rapids():
		off.append([Vector2(r.x, r.y), 1.6])
	if g.tours != null and not g.tours.route.is_empty():
		var rt: Dictionary = g.tours.route
		for key: String in ["gate", "boat"]:
			if rt.has(key):
				off.append([Tours._v(rt[key]), 3.0])
		for s: Dictionary in rt.get("stops", []):
			for a: Dictionary in s.get("acts", []):
				if a.has("to"):   # (where a visitor stands to look: villagers may play beside them, not on the spot)
					off.append([Tours._v(a["to"]), 0.45])
				for q: Array in a.get("lap", []):
					if q.size() == 2:
						off.append([Tours._v(q), 1.2])
	return off

## Open ground one can stand on: grass, sand or a clearing, nothing built on it or hard by it, not up a slope.
func _dry_ok(p: Vector2) -> bool:
	var tl := g.terrain.tile(floori(p.x), floori(p.y))
	if not (tl == Terrain.GRASS or tl == Terrain.SAND or tl == Terrain.CLEARED):
		return false
	for o: Vector2 in [Vector2.ZERO, Vector2(0.3, 0), Vector2(-0.3, 0), Vector2(0, 0.3), Vector2(0, -0.3)]:
		var t := Vector2i(floori(p.x + o.x), floori(p.y + o.y))
		var b: Game.Bld = g.occ.get(t)
		if (b != null and (b.id != "jalan" or o == Vector2.ZERO)) or (o == Vector2.ZERO and g.grid.is_point_solid(t)):   # (beside a path, not on it)
			return false
	return g.terrain.height(p.x, p.y) < 0.2

func _wet_ok(p: Vector2) -> bool:
	var t := Vector2i(floori(p.x), floori(p.y))
	return _wd(p) < -0.2 and not g.occ.has(t) and not g.terrain.bridge.has(t) and not g.terrain.ferry.has(t)

## Would this point of the bank do for somebody's place? ("" = yes, or why not.) `into`: the way into the water there.
func _slot_ok(kind: String, c: Vector2, off: Array) -> String:
	var w := _snap(c, -0.3)
	if w.distance_to(c) > 0.7:
		return "the bank bends away"
	# the nearest open ground up the bank (the water's own tile is nobody's to walk on, though its edge is dry)
	var d := Vector2.INF
	for k in 6:
		var q := _snap(c, 0.3 + 0.15 * k)
		if q.distance_to(c) > 1.3:
			break
		if _dry_ok(q):
			d = q
			break
	if d == Vector2.INF or g.terrain.height(c.x, c.y) > 0.2:
		return "no firm open ground"
	_found = d
	if not _wet_ok(w):
		return "no open water"
	if kind == "beach" and (g.terrain.tile(floori(d.x), floori(d.y)) != Terrain.SAND or Terrain.sea_w(w.x, w.y, -0.3) < 0.7):
		return "not the sea's sand"
	for e: Array in off:
		if (e[0] as Vector2).distance_to(w) < float(e[1]) or (e[0] as Vector2).distance_to(d) < float(e[1]) - 0.6:
			return "something at the water is too near"
	# a boulder, a bush or a tree between the water there and the camera: whoever played behind it would not be seen
	for e: Array in g.terrain.bars(w + CAM * 0.8, 1.0):
		var to := (e[0] as Vector2) - w
		var near := to.dot(CAM)
		if near > 0.15 and near < 1.7 and absf(to.dot(Vector2(CAM.y, -CAM.x))) < float(e[1]) + 0.22:
			return "something stands before it"
	return ""

## Do reeds stand between somebody in the water at p and the camera?
func _veiled(p: Vector2) -> bool:
	for j in range(floori(p.y) - 1, floori(p.y) + 3):
		for i in range(floori(p.x) - 1, floori(p.x) + 3):
			for e: Array in g.terrain.tufts.get(j * Terrain.N + i, []):
				if not (str(g.terrain._names.get(e[0], "")) in ["reeds", "pandan"]):
					continue
				var o: Vector3 = (e[2] as Transform3D).origin
				var to := Vector2(o.x, o.z) - p
				if to.dot(CAM) > -0.05 and to.dot(CAM) < 1.0 and absf(to.dot(Vector2(CAM.y, -CAM.x))) < 0.22:
					return true
	return false

## A place with c in the middle: the bank followed both ways from there, a step at a time, for as long as it is good
## ground with open shallow water before it. Null if that is too short a stretch to play at.
func _front(kind: String, c: Vector2, off: Array) -> Place:
	var bad := _slot_ok(kind, c, off)
	if bad != "":
		return _no(kind, bad)
	var most: int = SLOTS[kind].y
	var pts: Array = [c]
	var land: Array = [_found]
	for side: float in [1.0, -1.0]:
		var p := c
		var went := Vector2.ZERO
		for k in most - 1:
			var into := -_up(p)
			var along := Vector2(-into.y, into.x) * side
			if went != Vector2.ZERO and along.dot(went) < 0.5:
				break   # (round a corner)
			var q := _snap(p + along * STEP, 0.12)
			if q.distance_to(p) < STEP * 0.6 or q.distance_to(p) > STEP * 1.4 or _slot_ok(kind, q, off) != "":
				break
			went = (q - p).normalized()
			p = q
			if side > 0.0:
				pts.append(q)
				land.append(_found)
			else:
				pts.push_front(q)
				land.push_front(_found)
	if pts.size() < int(SLOTS[kind].x):
		return _no(kind, "too short a stretch")
	while pts.size() > most:   # the middle of it
		if pts.find(c) > pts.size() / 2:
			pts.pop_front()
			land.pop_front()
		else:
			pts.pop_back()
			land.pop_back()
	var pl := Place.new()
	pl.kind = kind
	for k in pts.size():
		pl.pts.append(pts[k])
		pl.dirs.append(-_up(pts[k]))
		pl.land.append(land[k])
	pl.half = (pts.size() - 1) * STEP * 0.5
	pl.at = bank(pl, 0.0)
	pl.into = inward(pl, 0.0)
	pl.along = (pl.pts[pl.pts.size() - 1] - pl.pts[0]).normalized()
	pl.slots.resize(pts.size())
	pl.wait = rng.randf_range(3.0, 10.0)
	return pl

func _no(kind: String, reason: String) -> Place:
	if not why.has(kind):
		why[kind] = {}
	why[kind][reason] = int(why[kind].get(reason, 0)) + 1
	return null

## How far along the bank from the middle of a place its k-th slot lies.
func slot_a(pl: Place, k: int) -> float:
	return (k - (pl.slots.size() - 1) * 0.5) * STEP

## The point of a place's bank that lies `a` along it from the middle (the bank may bend), just on the dry side.
func bank(pl: Place, a: float) -> Vector2:
	var f := clampf(a / STEP + (pl.pts.size() - 1) * 0.5, -1.0, pl.pts.size())
	var k := clampi(floori(f), 0, pl.pts.size() - 2)
	return pl.pts[k].lerp(pl.pts[k + 1], f - k)

## The way into the water there.
func inward(pl: Place, a: float) -> Vector2:
	var f := clampf(a / STEP + (pl.pts.size() - 1) * 0.5, 0.0, pl.pts.size() - 1.0)
	var k := clampi(floori(f), 0, pl.pts.size() - 2)
	return pl.dirs[k].lerp(pl.dirs[k + 1], f - k).normalized()

## The open ground behind the bank there.
func land_at(pl: Place, a: float) -> Vector2:
	return pl.land[clampi(roundi(a / STEP + (pl.pts.size() - 1) * 0.5), 0, pl.pts.size() - 1)]

## Where along a place's bank a point lies (INF: not at this place at all).
func along_of(pl: Place, p: Vector2, within := 1.2) -> float:
	var best := INF
	var bd := within
	for k in pl.pts.size():
		var d := p.distance_to(pl.pts[k])
		if d < bd:
			bd = d
			best = slot_a(pl, k)
	return best

func _fit_out(pl: Place) -> void:
	Splash.of(g)   # (there before the first leap)
	if pl.kind == "beach":
		return
	# the stage to jump from: at the end of the bank that is nearer the fall
	var foot := fall_foot() if pl.kind == "pool" else pl.at
	var n := pl.pts.size()
	var first := pl.pts[0].distance_to(foot) < pl.pts[n - 1].distance_to(foot)
	var least := INF
	for e: int in [0, n - 1]:
		var out := (pl.pts[e] - pl.pts[1 if e == 0 else n - 2]).normalized()
		for q: int in [0, 1, 2, 3, 4, 5, -1, -2, -3]:   # (...and nothing grows over it or before it: the leap is there to be seen)
			var p := _snap(pl.pts[e] + out * (0.5 + 0.2 * q), 0.1)
			var cost := 0.3 * absf(q) + (0.0 if (e == 0) == first else 0.8)
			for bar: Array in g.terrain.bars(p + CAM * 0.4, 1.0):
				var to := (bar[0] as Vector2) - p
				var wide := float(bar[1]) + 0.28
				if to.length() < wide or (to.dot(CAM) > 0.0 and to.dot(CAM) < 1.0 and absf(to.dot(Vector2(CAM.y, -CAM.x))) < wide):
					cost += 4.0
			var leap := -_up(p) * ROCK_OUT
			var side := Vector2(CAM.y, -CAM.x) * 0.16   # (a clump is broad: seen past it on both sides)
			for at: Vector2 in [p, p + leap - side, p + leap + side]:
				if _veiled(at):
					cost += 1.5
			for back: float in [0.4, 0.8, FOOT, FOOT + 0.3]:   # (room for its steps and for those who wait)
				if not _dry_ok(p + _up(p) * back):
					cost += 0.8
			if _wd(_snap(p + leap, -0.32)) > -0.25:
				cost += 3.0
			for s: Vector2 in pl.pts:   # (and not where the others play)
				cost += 3.0 * maxf(0.0, 0.5 - s.distance_to(p))
			if cost < least:
				least = cost
				pl.rock = p
	if pl.kind == "river" and least > 2.0:   # (a river bank does without one where it would be in the way)
		pl.rock = Vector2.INF
		return
	pl.rock_into = -_up(pl.rock)
	var left := Vector2(pl.rock_into.y, -pl.rock_into.x)
	pl.round_ = 1.0 if (pl.at - pl.rock).dot(left) > 0.0 else -1.0
	pl.top = -0.03 + AnimsWater.STAGE_TOP
	for back: float in [0.0, 0.35, 0.7]:
		var q := pl.rock - pl.rock_into * back
		pl.top = maxf(pl.top, g.terrain.height(q.x, q.y) + (0.16 if back == 0.0 else 0.09))
	var rock := MeshInstance3D.new()
	rock.mesh = AnimsWater.thing("stage")
	rock.position = Vector3(pl.rock.x, pl.top - AnimsWater.STAGE_TOP, pl.rock.y)
	rock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if Prefs.low else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	rock.rotation.y = atan2(pl.rock_into.x, pl.rock_into.y)
	add_child(rock)
	pl.things.append(rock)
	if pl.kind != "pool":
		return
	# in the spray: the nearest place to the foot of the fall where a grown-up stands to the waist, on the side one comes from
	var best := 9.0
	for q in 80:
		var p := foot + Vector2.from_angle(q * TAU / 16.0) * (0.5 + 0.22 * (q / 16))
		var w := _wd(p)
		if w > -0.3 or w < -0.47 or (p - foot).dot(CAM) < -0.15 or Terrain.WATER_Y - maxf(g.terrain.height(p.x, p.y), g.terrain._look_h(p.x, p.y)) < 0.12:   # (water as it is drawn there, not a ledge of the fall)
			continue
		var d := p.distance_to(foot + CAM * 0.5) + 0.1 * p.distance_to(pl.at)   # (before the falling water, not beside it)
		var clear := true
		for s: Vector3 in g.terrain.snags:
			clear = clear and Vector2(s.x, s.y).distance_to(p) > s.z + 0.25
		if clear and d < best:
			best = d
			pl.under = p
	if pl.under == Vector2.INF:
		return
	# the way there keeps to the shallows round the edge of the pool, whichever way round is shorter and open
	var from := _snap(pl.pts[0] if first else pl.pts[n - 1], -0.3)
	var found := PackedVector2Array()
	for side: float in [1.0, -1.0]:
		var way := PackedVector2Array([from])
		var p := from
		var ok := false
		for k in 70:
			var up := _up(p)
			var q := _snap(p + Vector2(-up.y, up.x) * side * 0.25, -0.3)
			if q.distance_to(p) < 0.1 or q.distance_to(p) > 0.5:
				break
			var open := true
			for sn: Vector3 in g.terrain.snags:
				open = open and Vector2(sn.x, sn.y).distance_to(q) > sn.z + 0.12
			if not open:
				break
			p = q
			way.append(q)
			if q.distance_to(pl.under) < 0.4:
				ok = true
				break
		if ok and (found.is_empty() or way.size() < found.size()):
			found = way
	if found.is_empty() or found.size() > 40:
		pl.under = Vector2.INF   # (no way round: nobody stands under this fall)
	else:
		pl.way = found

func _clear_place(pl: Place) -> void:
	for n in pl.things:
		if is_instance_valid(n):
			n.queue_free()
	pl.things.clear()

func place_of(kind: String) -> Place:
	for pl: Place in places:
		if pl.kind == kind:
			return pl
	return null

# ---------- the day ----------

func _process(dt: float) -> void:
	if main == null and g != null:
		main = g.get_parent()
	# the clock the surf is drawn by (TIME in shaders/shore.gdshaderinc): it began with the engine and goes at the game's pace
	if _wt_from < 0.0:
		_wt_from = 0.0
		_wt = Luck.ms() / 1000.0
	_wt = fmod(_wt + dt, 3600.0)
	if g == null or g.loading or main == null or not main.get("playing"):
		return
	tick(minf(dt, 0.25))

## One step: called every picture (or by a check, with the clock in its own hand).
func tick(dt: float) -> void:
	if not is_processing():
		_wt += dt   # (a check has the clock in its own hand)
	_joy = maxf(0.0, _joy - JOY_MAX * dt / DaySky.DAY_LEN)
	_slow -= dt
	if _slow <= 0.0:
		_slow = 1.0
		_plan()
	for gr: Group in groups.duplicate():
		_run(gr, dt)
	_fx_tick(dt)
	for k: String in _sound_t.keys():
		_sound_t[k] = float(_sound_t[k]) - dt

## Once a second: are the places still the places, may somebody set out, must everybody go home?
func _plan() -> void:
	var why := shut()
	if why == "run":
		if not groups.is_empty() or not places.is_empty():
			clear()
		return
	if _site != Terrain.site_id or _land != g.terrain:
		clear()
	_survey_t -= 1.0
	var open := why == "" and (hour_ok() or force)
	if (open or not places.is_empty()) and (places.is_empty() or _blds != g.blds.size()) and _survey_t <= 0.0:
		_survey_t = 15.0
		survey()
	for gr: Group in groups:
		if not gr.going and (why != "" or (not gr.hold and g.sky.t > HOME_BY and g.sky.t < D.WAKE_AT)):
			gr.going = true
			gr.hurry = why != ""
	if not open or force:
		return
	for pl: Place in places:
		pl.wait -= 1.0
		if pl.wait > 0.0:
			continue
		pl.wait = rng.randf_range(GAP.x, GAP.y)
		var room := cap(pl.kind) - count(pl)
		if room >= 1:
			var who := _party(pl, room)
			if not who.is_empty():
				_begin(pl, who)

## Is this villager free to go and play just now?
func at_ease(u: Agents.Unit) -> bool:
	if u == null or u.gone or u.dead or u.led or u.director != null or u.held or u.ill > 0.0 or u.lying or u.fighter or u.tipsy > 0 or u.home == null:
		return false
	if not is_instance_valid(u.node) or not u.node.visible or u.gr > 0.0 or u.rite != "" or u.mate != null or u.afloat or u.aboard or u.pack != "" or u.cargo != "" or u.loot > 0.0:
		return false
	if u.togs != "" and int((Outfits.SETS.get(u.togs, {}) as Dictionary).get("grade", 0)) >= 2:
		return false   # nobody goes into the water in their silk
	if u.role == "kin":   # a child at some game of their own, an old one out and about: they can leave that for the water
		return u.state in ["idle", "go", "there", "play", "tag"] and (g.sky.t < Kin.CALL - 0.02 or g.sky.t > 0.9)
	if u.role != "villager":
		return false
	return g.agents._at_leisure(u) and u.visit == null and u.state in ["idle", "stroll"]

## Does this one feel like it today? Each person only now and then, and never twice a day.
func _keen(u: Agents.Unit) -> bool:
	if int(_went.get(u.pid, -1)) == g.day:
		return false
	if eager:
		return true
	return posmod(hash(u.pid * 7919 + g.day * 104729), 10) < (6 if u.age == 0 else 4)

func _near(u: Agents.Unit, pl: Place) -> bool:
	return g.door(u.home).distance_to(pl.at) < REACH and u.pos.distance_to(pl.at) < REACH

func _way_ok(u: Agents.Unit, to: Vector2) -> bool:
	var t := g.path_time(u.pos, to)
	return t < WAY_MOST and (absf(t - u.pos.distance_to(to) / D.WALK * 2.0) > 0.001 or u.pos.distance_to(to) < 1.5)

## A small party for a place: somebody who feels like it, and with them those of their house, a friend, a spouse.
func _party(pl: Place, room: int) -> Array:
	var pool: Array = []
	for l: Array in [g.agents.kin, g.agents.folk]:
		for u: Agents.Unit in l:
			if at_ease(u) and _near(u, pl):
				pool.append(u)
	var keen: Array = []
	for u: Agents.Unit in pool:
		if _keen(u):
			keen.append(u)
	if keen.is_empty():
		return []
	var first: Agents.Unit = keen[rng.randi() % keen.size()]
	if not _way_ok(first, pl.at):
		_went[first.pid] = g.day   # (they cannot get there: not asked again today)
		return []
	var who: Array = [first]
	var size := mini(room, 2 + int(rng.randf() < 0.55) + int(rng.randf() < 0.3))
	# a child goes with a grown-up of the house if one is free; a grown-up takes spouse and child; then friends
	var order: Array = []
	for u: Agents.Unit in pool:
		if u == first or int(_went.get(u.pid, -1)) == g.day:
			continue
		var s := u.pos.distance_to(first.pos) * 0.1
		if u.home == first.home:
			s -= 6.0 if (u.age == 0) != (first.age == 0) else 3.0
		if first.wed != 0 and u.pid == first.wed:
			s -= 8.0
		if u.age == first.age:
			s -= 1.0 if first.age == 0 else 0.3
		if u.home != first.home and u.pos.distance_to(first.pos) > 9.0:
			continue
		order.append([s + rng.randf() * 0.5, u])
	order.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]))
	for e: Array in order:
		if who.size() >= size:
			break
		who.append(e[1])
	if who.size() == 1 and not eager and rng.randf() < 0.5:
		return []   # nobody to go with: another day
	return who

## Sends a party to a place now (checks and pictures): `who` are taken whatever they were doing, as far as they are free.
func spawn(kind: String, who: Array, parts: Array = [], hold := false) -> Group:
	if place_of(kind) == null:
		survey()
	var pl := place_of(kind)
	if pl == null:
		return null
	var ok: Array = []
	for u: Agents.Unit in who:
		if u != null and u.director == null and not u.gone and u.ill <= 0.0 and is_instance_valid(u.node):
			ok.append(u)
	if ok.is_empty():
		return null
	var gr := _begin(pl, ok, parts)
	gr.hold = hold
	return gr

func _begin(pl: Place, who: Array, parts: Array = []) -> Group:
	var gr := Group.new()
	gr.place = pl
	gr.stay = rng.randf_range(STAY.x, STAY.y)
	gr.t = -1.0
	for u: Agents.Unit in who:
		var m := Mem.new()
		m.u = u
		m.place = pl
		m.limit = DEPTH[u.age]
		m.sink = SINK[u.age]
		m.tempo = (u.node.get_meta(&"rig") as Anim.Rig).tempo if u.node.has_meta(&"rig") else 1.0
		u.director = self
		g.agents._held(u)   # (their load to the stores, their seat free, out of the scene they were in)
		u.node.visible = true
		u.lift = 0.0
		u.state = "led"
		u.seat = ""
		u.hold = ""
		u.speed = D.WALK * (1.15 if u.age == 0 else (0.85 if u.age == 2 else 1.0))
		_went[u.pid] = g.day
		gr.mem.append(m)
	_cast(gr, parts)
	for m: Mem in gr.mem:
		g.agents.go(m.u, m.dry)
		m.most = 14.0 + 1.6 * g.path_time(m.u.pos, m.dry)
	groups.append(gr)
	most[pl.kind] = maxi(int(most.get(pl.kind, 0)), count(pl))
	return gr

## Hands out the parts: those for two first where the party has the people for them, then one each for the rest,
## whatever was played least so far (so that a watcher sees something else each time).
func _cast(gr: Group, parts: Array = []) -> void:
	var pl := gr.place
	var code: String = pl.kind.substr(0, 1)
	for m: Mem in gr.mem:
		_free_slot(pl, m)
		m.role = ""
		m.mate = null
		m.lead = false
		m.st = 0
		m.t = 0.0
		m.n = 0
		if not m.gone:   # (whoever has left was tidied as they went, and may be no more: a child of a house that was taken down)
			Chars.set_cue(m.u.node, Vector3.ZERO)
	var left: Array = []
	for m: Mem in gr.mem:
		if not m.gone and not m.away:
			left.append(m)
	if not parts.is_empty():   # as asked for
		var k := 0
		while k < parts.size() and not left.is_empty():
			var r: String = parts[k]
			if PAIRS.has(r) and left.size() >= 2:
				_pair(gr, r, left[0], left[1])
				left.remove_at(0)
				left.remove_at(0)
			else:
				_solo(gr, r if PARTS.has(r) else "sit", left[0])
				left.remove_at(0)
			k += 1
	else:
		# the stage and the fall first: they are what a pool is for, and take up none of its bank
		for m: Mem in left.duplicate():
			if m.u.age == 0 and pl.rock != Vector2.INF and _jumpers(pl) < JUMPERS and rng.randf() < 0.7:
				_solo(gr, "jump", m)
				left.erase(m)
			elif m.u.age == 1 and pl.under != Vector2.INF and not brim(m.u) and not _taken(gr, "fall") and rng.randf() < 0.6:
				_solo(gr, "fall", m)
				left.erase(m)
		var names: Array = PAIRS.keys()
		names.sort_custom(func(x: String, y: String) -> bool: return float(seen.get(x, 0.0)) < float(seen.get(y, 0.0)))
		for r: String in names:
			var def: Dictionary = PAIRS[r]
			if not (def["at"] as String).contains(code) or left.size() < 2 or rng.randf() < 0.25:
				continue
			var one: Mem = null
			var two: Mem = null
			for m: Mem in left:
				if one == null and (def["who"][0] as String).contains(AGE[m.u.age]):
					one = m
			for m: Mem in left:
				if m != one and two == null and (def["who"][1] as String).contains(AGE[m.u.age]):
					two = m
			if one == null or two == null or (r == "chase" and _run_of(pl, 4) < 0):
				continue
			_pair(gr, r, one, two)
			left.erase(one)
			left.erase(two)
	for m: Mem in left:
		var best := "sit"
		var low := 1e9
		for r: String in PARTS:
			var def: Dictionary = PARTS[r]
			if not (def["at"] as String).contains(code) or not (def["who"] as String).contains(AGE[m.u.age]):
				continue
			if (r == "fall" and (pl.under == Vector2.INF or _taken(gr, r))) or (r == "jump" and (pl.rock == Vector2.INF or _jumpers(pl) >= JUMPERS)) or (r in BARE_HEAD and brim(m.u)):
				continue
			var s := float(seen.get(r, 0.0)) + rng.randf() * 6.0 + (30.0 if _taken(gr, r) and r != "wave" else 0.0)
			if s < low:
				low = s
				best = r
		_solo(gr, best, m)
	for m: Mem in gr.mem:
		if not m.gone and not m.away:
			_place_part(gr, m)

## Has this one a broad straw hat on? (A figure is one mesh and hats do not come off: they do not go under the water in it.)
static func brim(u: Agents.Unit) -> bool:
	var rig: Anim.Rig = u.node.get_meta(&"rig")
	if rig.age == 0:
		return false
	var garb := Outfits.figure(rig.dress_g, rig.kind)
	if garb != "" or rig.dress_w != "":   # (no set has a broad brim, but for the woman who washes tin)
		return garb == "" and rig.kind == "pelombong"
	var v := posmod(rig.dress_v, VillageDress.count(rig.kind, rig.age))
	if v >= 3:
		return str(VillageDress.LOOKS[rig.kind][v - 3][3]) in ["porter", "stevedore", "garden", "pepper", "harvest"]
	return str((Chars.COSTUMES[rig.kind] as Dictionary)["hat"]) in ["terendak", "brim"] or str((Chars.COSTUMES[rig.kind] as Dictionary).get("folk", "")) == "miner"

func _taken(gr: Group, r: String) -> bool:
	for o: Group in groups + [gr]:
		if o.place == gr.place:
			for m: Mem in o.mem:
				if m.role == r and not m.gone:
					return true
	return false

func _jumpers(pl: Place) -> int:
	var n := 0
	for o: Group in groups:
		if o.place == pl:
			for m: Mem in o.mem:
				n += int(m.role == "jump" and not m.gone and not m.away)
	return n

func _solo(gr: Group, r: String, m: Mem) -> void:
	m.role = r
	if r == "jump" or r == "fall":
		m.k = 0
		m.a = 0.0
	else:
		_take_slot(gr.place, m, 1)

func _pair(gr: Group, r: String, one: Mem, two: Mem) -> void:
	one.role = r
	two.role = r if r != "swing" else "swung"
	one.mate = two
	two.mate = one
	one.lead = true
	if r == "chase":
		var k := _run_of(gr.place, 4)
		one.k = k
		two.k = k + 1
		for q in 4:
			gr.place.slots[k + q] = one if q != 1 else two
	else:
		_take_slot(gr.place, one, 2)
		two.k = one.k + 1
		if two.k < gr.place.slots.size():
			gr.place.slots[two.k] = two
	one.a = slot_a(gr.place, one.k)
	two.a = slot_a(gr.place, two.k)

## The first of n free slots side by side (-1: none).
func _run_of(pl: Place, n: int) -> int:
	for k in pl.slots.size() - n + 1:
		var ok := true
		for q in n:
			ok = ok and pl.slots[k + q] == null
		if ok:
			return k
	return -1

func _take_slot(pl: Place, m: Mem, n: int) -> void:
	# from the middle outwards; those who only sit and watch keep to the ends, out of the way and out of the picture
	var aside := m.role == "watch" or m.role == "sit"
	var best := -1
	var bd := 1e9
	for k in pl.slots.size() - n + 1:
		var ok := true
		for q in n:
			ok = ok and pl.slots[k + q] == null
		var d := absf(slot_a(pl, k) + 0.3 * (n - 1)) * (-1.0 if aside else 1.0)
		for q in n:
			d += 3.0 if k + q < pl.veil.size() and pl.veil[k + q] else 0.0
			if pl.rock != Vector2.INF:   # (not where the leapers come down: that is for the leapers themselves)
				d += maxf(0.0, 0.7 - pl.pts[k + q].distance_to(pl.rock)) * (-9.0 if m.role == "jump" else 9.0)
		if ok and d < bd:
			bd = d
			best = k
	if best < 0:
		best = rng.randi() % pl.slots.size()   # (crowded: they stand a little close)
	else:
		pl.slots[best] = m
	m.k = best
	m.a = slot_a(pl, best)

func _free_slot(pl: Place, m: Mem) -> void:
	for k in pl.slots.size():
		if pl.slots[k] == m:
			pl.slots[k] = null
	m.k = -1

## Where somebody's part begins, and their own place on the bank.
func _place_part(gr: Group, m: Mem) -> void:
	var pl := gr.place
	var base := bank(pl, m.a)
	var into := inward(pl, m.a)
	var kid := m.u.age == 0
	if m.dry == Vector2.ZERO:
		m.dry = land_at(pl, m.a) + Vector2(-into.y, into.x) * (0.12 if m.u.serial % 2 == 0 else -0.12)
	var d := 0.0
	match m.role:
		"fall": m.goal = pl.under
		"jump": m.goal = _waits(pl, pl.queue.size())
		"float": d = -0.48
		"hair": d = -0.33
		"fill": d = -0.14
		"sit": d = -0.1 if pl.kind != "beach" else -0.04   # (the water of a pool is drawn from a little way out on its bed)
		"watch": d = 0.4
		"wave": d = 0.06
		"jumpwave": d = -0.33 if kid else -0.48
		"heap": d = 0.24
		"crab": d = 0.07
		"boat": d = -0.27 if pl.kind != "beach" else -0.33   # (the edge of the sea is clear as glass: further out it shows)
		"skip": d = 0.1
		"swim": d = -0.5
		"splash": d = -0.33 if kid else -0.48
		"swing": d = -0.495
		"swung": d = -0.1
		"chase": d = -0.2
	if m.role != "fall" and m.role != "jump":
		m.goal = _snap(base, d)
	if m.role == "watch":
		m.goal = _snap(land_at(pl, m.a), maxf(0.5, _wd(land_at(pl, m.a))))
	if m.role == "splash" and m.mate != null:   # the two stand face to face, not a slot apart
		var mid := (m.a + m.mate.a) * 0.5
		m.goal = _snap(bank(pl, mid + (0.34 if m.a > m.mate.a else -0.34)), d)
	if m.role == "swung" and m.mate != null:
		m.goal = _snap(bank(pl, m.mate.a), -0.495) - inward(pl, m.mate.a) * 0.26

# ---------- a party at the water ----------

func _ours(m: Mem) -> bool:
	return not m.gone and m.u != null and not m.u.gone and is_instance_valid(m.u.node) and m.u.director == self and m.u.ill <= 0.0

func _run(gr: Group, dt: float) -> void:
	var pl := gr.place
	gr.age += dt
	var left := 0
	for m: Mem in gr.mem:
		if m.gone:
			continue
		if not _ours(m):
			_drop(gr, m, false)
			continue
		left += 1
		var u := m.u
		u.state = "led"
		m.t += dt
		if not m.here:
			u.anim = ("child_skip" if u.serial % 2 == 0 else "walk") if u.age == 0 else "walk"
			if gr.going:
				_drop(gr, m, false)
				continue
			if g.agents.step(u, dt) or m.t > m.most:
				if u.pos.distance_to(m.dry) > 2.5:   # never got there: home again
					_drop(gr, m, false)
					continue
				m.here = true
				m.t = 0.0
				came[u.age] += 1
				if gr.t < 0.0:
					gr.t = 0.0
					_heap(gr, m.dry)
		elif gr.going and not m.away and not _aloft(pl, m):
			m.away = true
			m.st = 0
			m.t = 0.0
			_part_end(m)
		elif not m.trail.is_empty():
			if _move(m, m.trail[0], 1.2 if gr.hurry else 0.8, dt):
				m.trail.remove_at(0)
		elif m.away:
			_leave(gr, m, dt)
		else:
			_play(gr, m, dt)
			m.fun += dt
			seen[m.role] = float(seen.get(m.role, 0.0)) + dt
		if m.gone:
			continue
		if m.role == "swim":
			m.swam = true
		elif m.swam and -_wd(u.pos) <= m.limit:
			m.swam = false   # (back from the swim to where the others stand)
		deepest = maxf(deepest, -_wd(u.pos) - (SWIM if m.swam else m.limit))
		u.at = m.t / m.tempo - dt
		if m.here:
			_hands(m)
		g.agents._animate(u, dt)
	if gr.t >= 0.0:
		gr.t += dt
		if not gr.swapped and gr.t > gr.stay * 0.5 and not gr.going and not gr.hold and not gr.mem.any(func(m: Mem) -> bool: return _aloft(pl, m)):
			gr.swapped = true
			for m: Mem in gr.mem:
				if not m.gone:
					_part_end(m)
			_cast(gr)
		if gr.t > gr.stay and not gr.hold:
			gr.going = true
	_noise(gr, dt)
	if left == 0:
		if is_instance_valid(gr.heap):
			gr.heap.queue_free()
		groups.erase(gr)

## Lets one of a party go: home a little happier if they played (`well`), or simply back into their day.
func _drop(gr: Group, m: Mem, well: bool) -> void:
	if m.gone:
		return
	m.gone = true
	_free_slot(gr.place, m)
	if m.mate != null:
		var o := m.mate
		m.mate = null
		o.mate = null
		if not o.gone and not o.away:   # the other of the two finds something to do alone
			_part_end(o)
			_free_slot(gr.place, o)
			_solo(gr, "sit" if o.u.age != 0 else ("boat" if gr.place.kind != "beach" else "wave"), o)
			o.st = 0
			o.t = 0.0
			_place_part(gr, o)
	var u := m.u
	if u == null or not is_instance_valid(u.node):
		return
	Chars.set_cue(u.node, Vector3.ZERO)
	Chars.set_mood(u.node, "")
	if u.wet:
		u.wet = false
		u.worn = ""
	if u.director != self:
		return
	if _wd(u.pos) < 0.1:   # nobody is left standing in the water
		u.pos = m.dry if m.dry != Vector2.ZERO else _snap(u.pos, 0.3)
	u.lift = 0.0
	u.sl = 0.0
	u.gy_till = -1.0
	u.state = "idle"
	u.director = null   # (Agents._held puts them back into their day)
	if well and m.fun >= PLAYED:
		_joy = minf(JOY_MAX, _joy + JOY_EACH)
		homes += 1
		if g.hayat != null:
			g.hayat.did(u, "sit")

func _leave(gr: Group, m: Mem, dt: float) -> void:
	var u := m.u
	match m.st:
		0:
			_sink(m)
			if m.t > 60.0:   # (never: something is in the way)
				_drop(gr, m, true)
				return
			if _move(m, m.dry, 1.3 if gr.hurry else 0.5, dt, "wade", "run" if gr.hurry else "walk"):
				m.st = 1
				m.t = 0.0
				u.lift = 0.0
				u.sl = 0.0
		1:
			_turn(u, CamRig.toward(), dt)
			u.anim = "dry_off"
			u.vel = 0.0
			if m.t > (0.2 if gr.hurry else 5.0):
				_drop(gr, m, true)

## Clears away what a part left on the figure.
func _part_end(m: Mem) -> void:
	var u := m.u
	if m.role == "fall" and m.n == 1 and m.place != null:   # back round the pool the way they came, from as far as they got
		m.trail = m.place.way.slice(0, m.place.way.size() - m.trail.size())
		m.trail.reverse()
		m.n = 2
	Chars.set_cue(u.node, Vector3.ZERO)
	Chars.set_mood(u.node, "")
	if u.lift > 0.0:   # down off the stage
		u.lift = 0.0
		u.sl = 0.0

func _heap(gr: Group, at: Vector2) -> void:
	if Agents.HEADLESS:
		return
	var p := _snap(at, _wd(at) + 0.25) + gr.place.along * 0.3
	var n := MeshInstance3D.new()
	n.mesh = AnimsWater.thing("clothes")
	n.position = Vector3(p.x, maxf(g.terrain.height(p.x, p.y), 0.0) + 0.004, p.y)
	n.rotation.y = rng.randf() * TAU
	add_child(n)
	gr.heap = n

# ---------- moving ----------

func _turn(u: Agents.Unit, d: Vector2, dt: float) -> void:
	if d.length_squared() > 0.0001:
		u.node.rotation.y = lerp_angle(u.node.rotation.y, atan2(d.x, d.y), minf(1.0, dt * 9.0))

## Feet on the bed of the water as far down as this one stands (`deep`), and on the ground on land.
func _sink(m: Mem) -> void:
	var u := m.u
	if _wd(u.pos) >= 0.0:
		u.lift = 0.0
		return
	_high(u, _foot_y(m))

## Where their feet are in the water: on its bed, but no deeper than to the waist.
func _foot_y(m: Mem) -> float:
	var bed := Terrain.WATER_Y - g.terrain.height(m.u.pos.x, m.u.pos.y)
	return Terrain.WATER_Y - clampf(bed, 0.0, m.sink)

## Their feet at a height, whatever is under them.
func _high(u: Agents.Unit, y: float) -> void:
	u.gy_till = -1.0
	u.lift = y - g.agents.ground_y(u.pos)
	u.sl = u.lift

## A step towards a point, wading where it is wet and never beyond their depth. True once there.
func _move(m: Mem, to: Vector2, pace: float, dt: float, wet := "wade", dry := "walk", out := -1.0) -> bool:
	var u := m.u
	var left := to - u.pos
	var far := left.length()
	if far < 0.03:
		u.vel = 0.0
		return true
	var limit := m.limit if out < 0.0 else out
	var q := u.pos + left / far * minf(far, pace * dt)
	var w := _wd(q)
	if w < -limit:
		q += _up(q) * (-limit - w)
	var in_water := w < -0.05
	if in_water and wet == "wade":
		q = u.pos + (q - u.pos) * 0.62   # (water to the knees slows anybody)
	u.pos = q
	u.vel = pace
	u.anim = wet if in_water else dry
	_turn(u, left, dt)
	_sink(m)
	if in_water:
		m.step_t -= dt
		if m.step_t <= 0.0:
			m.step_t = 0.42
			ring(q, 0.45)
	elif _wd(q) < 0.5 and g.terrain.tile(floori(q.x), floori(q.y)) == Terrain.SAND:
		m.step_t -= dt
		if m.step_t <= 0.0:
			m.step_t = 0.2 if pace > 1.0 else 0.3
			footprint(q, u.node.rotation.y, m.n + int(m.t * 5.0))
	return false

# ---------- the parts ----------

func _play(gr: Group, m: Mem, dt: float) -> void:
	var pl := gr.place
	var u := m.u
	var into := inward(pl, m.a)
	var along := Vector2(-into.y, into.x)
	if m.mate != null and not m.mate.here:   # waiting on the bank for the other of the two
		u.anim = "wave" if int(m.t / 3.0) % 2 == 0 else "idle"
		_turn(u, m.mate.u.pos - u.pos, dt)
		m.t = minf(m.t, 20.0)
		return
	if m.st == 0:
		if m.role == "chase" or m.role == "wave":
			m.st = 1
			m.t = 0.0
			return
		if m.role == "fall" and m.n == 0:   # round the edge of the pool first
			m.n = 1
			m.trail = pl.way.duplicate()
			return
		if _move(m, m.goal, 0.55, dt) or m.t > 18.0:
			if u.pos.distance_to(m.goal) > 0.6 and m.role == "fall":   # could not get round to the fall
				_part_end(m)
				_free_slot(pl, m)
				_solo(gr, "sit", m)
				_place_part(gr, m)
				m.t = 0.0
				return
			if m.mate != null and (m.mate.st == 0 and m.mate.role != "chase"):
				u.anim = "idle"
				_turn(u, m.mate.u.pos - u.pos, dt)
				m.t = minf(m.t, 17.0)
				if m.mate.t < 17.0:
					return
			m.st = 1
			m.t = 0.0
			if m.mate != null and m.mate.st == 0:
				m.mate.st = 1
				m.mate.t = 0.0
		return
	u.vel = 0.0
	match m.role:
		"fall":
			_sink(m)
			_turn(u, CamRig.toward(), dt)
			u.anim = "fall_shower"
			if _every(m, dt, 0.45):
				ring(u.pos + Vector2.from_angle(m.t * 2.4) * 0.12, 0.5)
			if _every(m, dt, 0.42, 0.2):   # it breaks on the head and the shoulders
				var k := int(m.t / 0.42) % 3
				ring(u.pos + Vector2(CAM.y, -CAM.x) * (0.0 if k == 0 else (0.1 if k == 1 else -0.1)), 0.4 if k == 0 else 0.25, true, 0.34 if k == 0 else 0.2)
		"jump":
			_jump(pl, m, dt)
		"float":
			u.pos = _snap(bank(pl, m.a + 0.14 * sin(m.t * 0.35)), -0.48)
			_turn(u, along * (1.0 if m.k % 2 == 0 else -1.0), dt)
			u.anim = "float_back"
			_high(u, Terrain.WATER_Y - 0.058)
			if _every(m, dt, 2.2):
				ring(u.pos, 0.9)
		"hair":
			_sink(m)
			_turn(u, CAM - into * 0.4, dt)
			u.anim = "wash_hair"
			if _at(m, dt, 7.0, 1.9) or _at(m, dt, 7.0, 0.7):
				ring(u.pos + _fwd(u) * 0.12, 0.6)
				_sound("water_plop", u.pos, 0.35)
		"fill":
			_sink(m)
			_turn(u, into, dt)
			u.anim = "fill_tube"
			if _at(m, dt, 7.0, 1.2) or _at(m, dt, 7.0, 2.4):
				ring(u.pos + into * 0.2, 0.4)
		"sit":
			_turn(u, into, dt)
			u.lift = 0.0
			u.anim = "feet_in"
			if _every(m, dt, 1.2):
				ring(u.pos + into * 0.2, 0.4)
		"watch":
			_turn(u, into + along * (0.3 if m.a < 0.0 else -0.3), dt)
			u.anim = "bank_watch"
		"heap":
			_turn(u, CAM * 0.6 + into, dt)
			u.anim = "sand_dig"
		"crab":
			_turn(u, along * (1.0 if m.k % 2 == 0 else -1.0) + into * 0.5, dt)
			_sink(m)
			u.anim = "crab_hunt"
			if pl.kind != "beach" and (_at(m, dt, 7.0, 2.05) or _at(m, dt, 7.0, 4.2)):   # (on the beach the pounce is on wet sand)
				ring(u.pos + _fwd(u) * 0.18, 0.4, _wd(u.pos + _fwd(u) * 0.18) < 0.0)
		"boat":
			_sink(m)
			var off := (along * (1.0 if along.dot(CAM) > 0.0 else -1.0) + into * 0.5).normalized()   # (side on: the boat sails out beside them, not behind)
			_turn(u, off, dt)
			u.anim = "husk_boat"
			Chars.set_cue(u.node, Vector3(0, (Terrain.WATER_Y - u.node.position.y) / u.node.scale.y, 0))
			if _at(m, dt, 8.0, 1.8) or _at(m, dt, 8.0, 6.6):
				ring(u.pos + off * 0.25, 0.35)
		"skip":
			_turn(u, into, dt)
			u.anim = "skip_stone"
			if _at(m, dt, 3.6, 1.62):
				for k in 4:
					ring(u.pos + into * (1.0 + 0.62 * k - 0.07 * k * k), 0.55 - 0.08 * k, k == 0, 0.0, 0.16 * k)
				_sound("water_plop", u.pos + into * 1.2, 0.4)
		"swim":
			_swim(pl, m, dt)
		"wave":
			_wave(pl, m, dt)
		"jumpwave":
			_jumpwave(pl, m, dt)
		"splash":
			_splash(m, dt)
		"swing":
			_swing(pl, m, dt)
		"swung":
			pass   # (led by the grown-up)
		"back":
			_back(gr, m, dt)
		"chase":
			if m.lead:
				_chase(pl, m, dt)

func _fwd(u: Agents.Unit) -> Vector2:
	return Vector2(sin(u.node.rotation.y), cos(u.node.rotation.y))

## True once every `every` seconds of a part (from `at` seconds in).
func _every(m: Mem, dt: float, every: float, at := 0.0) -> bool:
	return m.t >= at and floorf((m.t - at) / every) != floorf((m.t - at - dt) / every)

## True at `at` seconds into each cycle of `len` seconds.
func _at(m: Mem, dt: float, ln: float, at: float) -> bool:
	return m.t >= at and floorf((m.t - at) / ln) != floorf((m.t - at - dt) / ln)

## Where one waits behind the stage: the first at the foot of its steps, the others after them.
func _waits(pl: Place, k: int) -> Vector2:
	var side := Vector2(pl.rock_into.y, -pl.rock_into.x) * pl.round_
	return pl.rock - pl.rock_into * (FOOT + 0.05 * mini(k, 1) + 0.2 * k) + side * 0.09 * k

## On the stage or in the air: nobody is called home, or to something else, from there.
func _aloft(pl: Place, m: Mem) -> bool:
	return m.role == "jump" and m.here and (pl.turn == m or pl.duo == m) and m.st >= 1 and m.st <= 3

func _jumping(m: Mem) -> bool:
	return m != null and not m.gone and is_instance_valid(m.u) and is_instance_valid(m.u.node) and (m == _me or (m.role == "jump" and not m.away))

## Whose turn it is. The next goes up when the one before has come up and is out of the way; every few leaps two go together.
func _next_turn(pl: Place) -> void:
	pl.queue = pl.queue.filter(func(m: Mem) -> bool: return _jumping(m) and m.st == 1)
	if pl.duo != null and (not _jumping(pl.duo) or pl.duo.st > 3):
		pl.duo = null
	if pl.turn != null and _jumping(pl.turn) and (pl.turn.st < 4 or (pl.turn.st == 4 and pl.turn.t < 1.3)):
		return
	pl.turn = null
	if pl.duo != null and pl.duo.st < 4:   # (the other of the two was called away: they finish alone)
		pl.turn = pl.duo
		pl.duo = null
		return
	if pl.queue.is_empty() or (pl.queue[0] as Mem).u.pos.distance_to(_waits(pl, 0)) > 0.12:
		return
	var m: Mem = pl.queue[0]
	var two := m.n % 2 == 1 and pl.queue.size() > 1 and (pl.queue[1] as Mem).u.pos.distance_to(_waits(pl, 1)) < 0.2
	if m.n % 2 == 1 and not two and _jumpers(pl) > 1 and m.t < 8.0:   # (waits for the friend to come round)
		return
	pl.queue.pop_front()
	pl.turn = m
	m.leap = (m.n + m.u.serial) % 3
	if two:
		pl.duo = pl.queue.pop_front()
		pl.duo.leap = 3
		m.leap = 3
		pl.duo.t = 0.0
	m.t = 0.0

## Off the stage: a wait behind it, cheering those before; up its steps, a look down, the run-up and the leap (LEAPS); under, up again
## laughing and dripping; then out beside it and round once more.
func _jump(pl: Place, m: Mem, dt: float) -> void:
	var u := m.u
	var into := pl.rock_into
	var side := Vector2(into.y, -into.x)
	_next_turn(pl)
	if pl.duo == m and pl.turn != null and pl.turn.st <= 3 and m.st <= 3:   # hand in hand: one step for both
		m.st = pl.turn.st
		m.t = pl.turn.t
	var mine := pl.turn == m or pl.duo == m
	var both := mine and pl.duo != null and m.leap == 3
	if m.leap == 3 and mine and not both and m.st < 3:   # (left alone after all)
		m.leap = 0
	var off := side * ((0.095 if pl.turn == m else -0.095) if both else 0.0)
	var land := _snap(pl.rock + into * ROCK_OUT + off, -0.32)   # (in water to a child's waist)
	match m.st:
		1:
			if not mine:   # in the queue
				if not pl.queue.has(m):
					pl.queue.append(m)
				var k := pl.queue.find(m)
				if _move(m, _waits(pl, k), 0.5, dt):
					_turn(u, into if pl.hail <= 0.0 else pl.hailed - u.pos, dt)
					u.anim = ("cheer" if k % 2 == 0 else "clap") if pl.hail > 0.0 else ("idle" if k > 0 or fmod(m.t, 5.0) < 3.2 else "wave")
				pl.hail = maxf(0.0, pl.hail - dt / maxf(1.0, pl.queue.size()))
				_drip(m, dt, 0.0)
				return
			# up the steps
			var f := minf(m.t / 0.75, 1.0)
			var from := _waits(pl, 0) + off
			u.pos = from.lerp(pl.rock - into * DECK_BACK + off, f)
			u.anim = "walk"
			u.vel = 0.6
			_turn(u, into, dt)
			_high(u, lerpf(g.agents.ground_y(from), pl.top, smoothstep(0.12, 0.8, f)))
			_drip(m, dt, pl.top)
			if f >= 1.0:
				m.st = 2
				m.t = 0.0
		2:   # a look down, the run-up, or a crouch at the edge
			var look: float = LOOK[m.leap]
			var run: float = RUN_UP[m.leap]
			var back := pl.rock - into * DECK_BACK + off
			var edge := pl.rock - into * 0.04 + off
			_turn(u, into, dt)
			u.vel = 0.0
			if run <= 0.0:   # walks to the end, and stands
				var f := clampf((m.t - 0.1) / 0.55, 0.0, 1.0)
				u.pos = back.lerp(edge, f)
				u.anim = "walk" if f < 1.0 else LEAPS[m.leap]
				u.vel = 0.7 if f < 1.0 else 0.0
				Chars.set_cue(u.node, Vector3(0.1 * smoothstep(0.7, look, m.t), 0, 0))
			elif m.t < look:
				u.pos = back
				u.anim = "wave" if m.leap != 0 or m.n % 2 == 0 else "cheer"
			else:
				u.pos = back.lerp(edge, minf((m.t - look) / run, 1.0))
				u.anim = "run"
				u.vel = DECK_BACK / run
				if _at(m, dt, 60.0, look + 0.05):
					_sound("children_laugh", u.pos, 0.5)
			_high(u, pl.top)
			if m.t >= look + run:
				m.st = 3
				m.t = 0.0
				m.hit = false
		3:   # in the air
			var f := minf(m.t / AIR, 1.0)
			u.pos = (pl.rock - into * 0.04 + off).lerp(land, f)
			u.anim = LEAPS[m.leap]
			Chars.set_cue(u.node, Vector3(0.1 + 0.9 * f, (1.0 if off.dot(side) < 0.0 else -1.0) if both else 0.0, 0))
			var y := lerpf(pl.top, Terrain.WATER_Y - 0.15, f * f) + 0.25 * sin(f * PI)
			_high(u, y)
			if not m.hit and f > 0.5 and y + (0.09 if m.leap == 0 else 0.03) * u.node.scale.y <= Terrain.WATER_Y:   # the feet, or what is lowest, touch the water
				_plunge(pl, m, into)
			if f >= 1.0:
				if not m.hit:
					_plunge(pl, m, into)
				m.st = 4
				m.t = 0.0
				m.n += 1
		4:   # under for a moment, and up
			u.anim = "come_up"
			Chars.set_cue(u.node, Vector3.ZERO)
			_turn(u, CamRig.toward(), dt)
			_high(u, lerpf(Terrain.WATER_Y - 0.15, _foot_y(m), smoothstep(0.0, 0.4, m.t)))
			if _at(m, dt, 60.0, 0.2):   # the head breaks through, and the water runs off
				ring(u.pos, 0.9)
				m.soaked = 7.0
				_run_off(u, Terrain.WATER_Y)
			if _at(m, dt, 60.0, 0.95):
				_run_off(u, Terrain.WATER_Y)
			if _every(m, dt, 0.6, 0.4):
				ring(u.pos, 0.8)
			if m.t > (2.3 if m.leap != 3 or off.dot(side) >= 0.0 else 2.7):
				m.st = 5
				m.t = 0.0
				var way := side * pl.round_ * 0.42
				if m != _me:
					m.trail = PackedVector2Array([pl.rock + into * 0.28 + way, pl.rock - into * 0.35 + way, pl.rock - into * 0.95 + way])
		5:   # out, and behind the others again
			m.st = 1
			m.t = 0.0

## They are in: the water goes up and away before them, as high as they are heavy, and those who wait cheer.
func _plunge(pl: Place, m: Mem, into: Vector2) -> void:
	m.hit = true
	rings += 1
	Splash.of(g).leap(m.u.pos, into * 0.8, float(WIDE[m.leap]) * (1.0 if m.u.age == 0 else 1.7), DEEP[m.leap])
	_sound("splash_leap", m.u.pos, 0.6)   # the splash of a leap
	pl.hail = 1.6
	pl.hailed = m.u.pos

func _run_off(u: Agents.Unit, floor_y: float) -> void:
	var at := u.node.position + Vector3(0, 0.58 * u.node.scale.y, 0)
	Splash.of(g).run_off(at, maxf(at.y - floor_y, 0.05), 1.0 if u.age == 0 else 1.4)

## Still dripping, and their feet leave wet marks on the planks.
func _drip(m: Mem, dt: float, planks: float) -> void:
	if m.soaked <= 0.0:
		return
	var was := m.soaked
	m.soaked -= dt
	if floorf(was / 2.2) != floorf(m.soaked / 2.2):
		_run_off(m.u, maxf(planks, g.terrain.height(m.u.pos.x, m.u.pos.y)))
	if planks > 0.0 and floorf(was / 0.22) != floorf(m.soaked / 0.22):
		footprint(m.u.pos, m.u.node.rotation.y, int(was / 0.22), planks)

## A few strokes along the shore and back, in water a grown-up can stand in; then a breather.
func _swim(pl: Place, m: Mem, dt: float) -> void:
	var u := m.u
	var a0 := m.a
	var a1 := clampf(m.a + (1.7 if m.a < 0.0 else -1.7), -pl.half - 0.4, pl.half + 0.4)
	match m.st:
		1, 2:
			var to := _snap(bank(pl, a1 if m.st == 1 else a0), -0.55)
			if _move(m, to, 0.4, dt, "swim", "walk", SWIM) or m.t > 12.0:
				m.st += 1
				m.t = 0.0
				ring(u.pos, 0.9, true)
			else:
				_high(u, Terrain.WATER_Y - 0.03)
				if _every(m, dt, 0.5):
					ring(u.pos - _fwd(u) * 0.2, 0.7)
		3:
			_sink(m)
			_turn(u, CamRig.toward(), dt)
			u.anim = "come_up" if m.t < 2.6 else "idle"
			if m.t > 6.0:
				m.st = 1
				m.t = 0.0

## How far the surf has got at a point of the shore: [u, reach]: u 0..1 through one wave (it reaches the water line
## at WAVE_IN and has run back by 1), and how far up the sand this one comes.
func surf(p: Vector2) -> Vector2:
	var ph := _wt / WAVE_EVERY + 0.33 * sin(p.x * 0.13 + p.y * 0.05) + 0.27 * sin(p.y * 0.11 - p.x * 0.07 + 2.0) + 0.085 * sin(_wt * 0.37) + 0.055 * sin(_wt * 0.23 + 1.0)
	var n := floorf(ph)
	var a := 0.5 + 0.5 * sin(n * 2.399 + p.x * 0.29 + p.y * 0.23)
	var b := 0.5 + 0.5 * sin(n * 4.1 + p.x * 0.11 - p.y * 0.17 + 1.3)
	var strength := (0.5 + 0.5 * a) * lerpf(0.4, 1.0, smoothstep(0.12, 0.55, b))
	return Vector2(ph - n, (0.16 + 0.6 * float(Terrain.site().get("waves", 0.0))) * strength)

## Down at the line daring the wave, away up the sand before it, a jump of glee at the top, and back down after it.
func _wave(pl: Place, m: Mem, dt: float) -> void:
	var u := m.u
	var into := inward(pl, m.a)
	var base := bank(pl, m.a)
	var s := surf(base)
	var up := _snap(base, maxf(s.y, 0.28) + 0.3)
	var down := _snap(base, -0.16)
	if s.x > 0.4 and s.x < 0.68:   # here it comes
		if _move(m, up, 1.35, dt, "wave_flee", "wave_flee"):
			_turn(u, into, dt)
			u.anim = "cheer"
		if m.f < 0.5:
			m.f = 1.0
			_sound("children_laugh", u.pos, 0.45)
	elif s.x >= 0.68 and s.x < 0.84:   # and there it goes
		u.vel = 0.0
		_turn(u, into, dt)
		u.anim = "cheer" if u.pos.distance_to(up) < 0.25 else "laugh"
	else:
		m.f = 0.0
		if _move(m, down, 0.85, dt, "child_skip", "child_skip"):
			_turn(u, into, dt)
			u.anim = "wave" if s.x < 0.2 or s.x > 0.84 else "cheer"
			if _every(m, dt, 0.5):
				ring(u.pos, 0.4)
	_sink(m)

## To the waist in the surf: up over each wave as it comes.
func _jumpwave(pl: Place, m: Mem, dt: float) -> void:
	var u := m.u
	var into := inward(pl, m.a)
	var s := surf(u.pos)
	var at := WAVE_IN * (1.0 + _wd(u.pos) / WAVE_OUT)   # when the swell line is where they stand
	var c := clampf((s.x - at + 0.07) / 0.15, 0.0, 1.0)
	if c >= 1.0:
		c = 0.0
	_turn(u, into * 0.7 + CAM * 0.5, dt)
	u.anim = "wave_jump"
	Chars.set_cue(u.node, Vector3(c, 0, 0))
	_high(u, _foot_y(m) + (0.075 * sin(clampf((c - 0.2) / 0.75, 0.0, 1.0) * PI) if c > 0.2 else 0.0))
	if c > 0.0 and m.f == 0.0:
		m.f = 1.0
	if c == 0.0 and m.f == 1.0:
		m.f = 0.0
		m.n += 1
		ring(u.pos, 1.0, true)
		_sound("net_splash", u.pos, 0.35)

## Two face to face: one throws a double handful, the other gets it; then the other way round.
func _splash(m: Mem, dt: float) -> void:
	var u := m.u
	var o := m.mate
	if o == null:
		u.anim = "splash_at"
		_sink(m)
		return
	_sink(m)
	_turn(u, o.u.pos - u.pos, dt)
	var mine := (int(m.t / 1.7) % 2 == 0) == m.lead   # whose throw it is
	var c := fmod(m.t, 1.7)
	if mine:
		u.anim = "splash_at"
		if _at(m, dt, 1.7, 1.7 * AnimsWater.THROW):   # up out of the water with it
			ring(u.pos + _fwd(u) * 0.2, 0.7, true)
			jet(u, o.u)
			_sound("net_splash", u.pos, 0.4)
		if _at(m, dt, 1.7, 1.05):
			ring(o.u.pos + (u.pos - o.u.pos).normalized() * 0.1, 0.9, true, o.sink + 0.18, 0.0, (o.u.pos - u.pos).normalized() * 0.4)
			ring(o.u.pos + (u.pos - o.u.pos) * 0.3, 0.7)
	else:
		u.anim = "splash_hit" if c > 0.62 or m.t < 1.7 else "splash_at"
		if c > 0.62:
			u.at = (floorf(m.t / 1.7) * 1.7 + c - 0.62) / m.tempo - dt
	if _every(m, dt, 0.85, 0.3 if m.lead else 0.7):
		ring(u.pos, 0.6)
	if m.lead and _every(m, dt, 5.1, 1.0):
		_sound("children_laugh" if u.age == 0 or o.u.age == 0 else "laugh", u.pos, 0.45)

## The grown-up turns on the spot with the child held by both hands; the child goes round through the water, to and fro.
func _swing(pl: Place, m: Mem, dt: float) -> void:
	var u := m.u
	var into := inward(pl, m.a)
	var o := m.mate
	if o == null:
		u.anim = "idle"
		return
	var c := o.u
	_sink(m)
	var s := fmod(m.t, 13.0)
	var rest := s > 9.6   # three swings, and a breath
	var w := TAU / 3.2
	var ease := smoothstep(0.0, 1.0, s)
	var th := SWING_WIDE * sin(s * w) * ease
	var sp := cos(s * w) * ease
	if m.arc == Vector2.ZERO or m.arc_at.distance_to(u.pos) > 0.03:
		m.arc = _arc(u.pos, -into, SWING_FAR)
		m.arc_at = u.pos
	var back := m.arc
	if rest:
		u.anim = "laugh"
		c.anim = "cheer"
		_turn(u, c.pos - u.pos, dt)
		_turn(c, u.pos - c.pos, dt)
		Chars.set_cue(c.node, Vector3.ZERO)
		c.pos = c.pos.move_toward(u.pos + back * 0.3, dt * 0.4)
		_sink(o)
		o.t = m.t
		return
	var dir := back.rotated(th)
	var hs: float = u.node.scale.y
	var cs: float = c.node.scale.y
	var far := SWING_FAR
	c.pos = u.pos + dir * far
	u.node.rotation.y = atan2(dir.x, dir.y)
	c.node.rotation.y = atan2(-dir.x, -dir.y)
	u.anim = "swing_hold"
	c.anim = "swing_ride"
	var lift := 0.5 + 0.5 * absf(sp)
	Chars.set_cue(u.node, Vector3(sp, lift, 0))
	var cy := Terrain.WATER_Y - 0.05 * cs
	_high(c, cy)
	var hand_y := u.node.position.y + (0.13 + 0.07 * lift) * hs
	Chars.set_cue(c.node, Vector3(sp, (hand_y - cy) / cs, (far - 0.17 * hs) / cs))
	o.t = m.t
	if absf(sp) > 0.45 and _every(m, dt, 0.28):
		ring(c.pos - dir * 0.1, 0.6, absf(sp) > 0.85)
	if _every(m, dt, 6.4, 1.6):
		_sound("children_laugh", c.pos, 0.5)

const SWING_FAR := 0.335
const SWING_WIDE := 0.95

## Which way the middle of a swing points so that the child stays over water it could stand in all the way round,
## on the side of the grown-up that the camera sees if there is a choice.
static func _arc(from: Vector2, first: Vector2, far: float) -> Vector2:
	var best := first
	var least := INF
	for k in 16:
		var d := first.rotated(TAU * k / 16.0)
		var cost := 0.12 * (1.0 - d.dot(CAM)) + (0.0 if k == 0 else 0.02)
		for q in 7:
			var wd := _wd(from + d.rotated(SWING_WIDE * (q - 3) / 3.0) * far)
			cost += maxf(wd + 0.14, 0.0) * 30.0 + maxf(-0.33 - wd, 0.0) * 30.0
		if cost < least:
			least = cost
			best = d
	return best

## Along the wet line, one after the other; at each end they turn, and whoever was caught up with is now ahead.
func _chase(pl: Place, m: Mem, dt: float) -> void:
	var o := m.mate
	if o == null:
		return
	var from := slot_a(pl, m.k) - 0.2
	var to := from + 2.2
	var ln := to - from
	var s := fmod(m.t * 1.25, ln * 2.0)   # tiles run so far, to and fro
	var fwd := s < ln
	var a := from + (s if fwd else ln * 2.0 - s)
	var sg := 1.0 if fwd else -1.0
	var p0 := _snap(bank(pl, a), -0.22)
	var p1 := _snap(bank(pl, clampf(a - sg * 0.42, from, to)), -0.18 + 0.12 * sin(m.t * 1.7))
	var along := (bank(pl, a + 0.2) - bank(pl, a - 0.2)).normalized()
	for e: Array in [[m, p0, "wave_flee"], [o, p1, "run"]]:
		var q: Mem = e[0]
		var d: Vector2 = (e[1] as Vector2) - q.u.pos
		if d.length() > 0.5 and q.t > 1.5 and q.st == 1:
			q.u.pos = e[1]   # (never: they keep up)
		q.st = 2 if d.length() < 0.5 else 1
		if q.st == 1:
			_move(q, e[1], 1.6, dt, "run", "run")
		else:
			q.u.pos = e[1]
			q.u.anim = e[2]
			q.u.vel = 1.25
			_turn(q.u, along * sg, dt)
			_sink(q)
		q.step_t -= dt
		if q.step_t <= 0.0 and q.st == 2:
			q.step_t = 0.22
			if _wd(q.u.pos) < 0.0:
				ring(q.u.pos, 0.45, true)
			else:
				footprint(q.u.pos, q.u.node.rotation.y, int(q.t * 5.0))
	o.t = m.t
	if _every(m, dt, 4.5, 0.8):
		_sound("children_laugh", m.u.pos, 0.5)

## Laughter over the place now and then, and the lap of the water where people stand in it.
func _noise(gr: Group, dt: float) -> void:
	if gr.t < 0.0 or gr.going:
		return
	_laugh_t -= dt
	if _laugh_t <= 0.0:
		_laugh_t = rng.randf_range(5.0, 11.0)
		var kids := false
		for m: Mem in gr.mem:
			kids = kids or (not m.gone and m.here and m.u.age == 0)
		_sound("children_laugh" if kids else ("laugh" if rng.randf() < 0.5 else "water_plop"), gr.place.at + gr.place.into * 0.3, 0.4)

func _sound(n: String, p: Vector2, gain: float) -> void:
	if float(_sound_t.get(n, 0.0)) > 0.0 or main == null or Agents.HEADLESS:
		return
	_sound_t[n] = 0.5
	var sfx = main.get("sfx")
	if sfx != null and sfx.has_method("play_at"):
		sfx.play_at(n, Vector3(p.x, 0.1, p.y), gain)   # (placed: soft, and not heard from far away)

# ---------- the water answers ----------

## A ripple on the water at p, or with `crown` a handful thrown up there; `up` above the water it bursts on somebody; after `wait` seconds.
func ring(p: Vector2, size := 1.0, crown := false, up := 0.0, wait := 0.0, way := Vector2.ZERO) -> void:
	rings += 1
	if _wd(p) > 0.05 and up <= 0.0:
		return
	if up > 0.0:
		if crown:
			Splash.of(g).hit(Vector3(p.x, Terrain.WATER_Y + up, p.y), way, size * 0.6, wait)
	elif crown:
		Splash.of(g).hand(p, way, size * 0.55, wait)
	else:
		Splash.of(g).ripple(p, size * 0.6, wait)

## A double handful of water thrown at somebody (null: straight ahead): from the hands in a widening arc to their chest.
func jet(from: Agents.Unit, at: Agents.Unit) -> void:
	rings += 1
	var a := from.node.position + Vector3(0, 0.36 * from.node.scale.y, 0)
	var fwd := _fwd(from)
	a += Vector3(fwd.x, 0, fwd.y) * 0.16
	Splash.of(g).throw(a, at.node.position + Vector3(0, 0.3 * at.node.scale.y, 0) if at != null else a + Vector3(fwd.x * 0.5, -0.2, fwd.y * 0.5))

## A wet footprint on the sand, drying away.
func footprint(p: Vector2, yaw: float, k: int, planks := 0.0) -> void:
	if Agents.HEADLESS or Prefs.low or _fx.size() >= 60:
		return
	var n := MeshInstance3D.new()
	n.mesh = AnimsWater.thing("print")
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var side := Vector2(cos(yaw), -sin(yaw)) * (0.03 if k % 2 == 0 else -0.03)
	n.position = Vector3(p.x + side.x, maxf(maxf(g.terrain.height(p.x, p.y), Terrain.WATER_Y), planks) + 0.006, p.y + side.y)
	n.rotation.y = yaw
	add_child(n)
	_fx.append([n, 0.0, 7.0])

func _fx_tick(dt: float) -> void:
	for q in range(_fx.size() - 1, -1, -1):
		var e: Array = _fx[q]
		e[1] = float(e[1]) + dt
		var n: GeometryInstance3D = e[0]
		var w := float(e[1]) / float(e[2])
		if w >= 1.0 or not is_instance_valid(n):
			if is_instance_valid(n):
				n.queue_free()
			_fx.remove_at(q)
			continue
		if w < 0.0:
			continue
		var s := 1.0 - smoothstep(0.35, 1.0, w)
		n.scale = Vector3(s, 1.0, s)

# ---------- the walker's own ----------

## By the end of the stage, or right behind it where one waits.
func _by_stage(pl: Place, p: Vector2, more: float) -> bool:
	if pl.rock == Vector2.INF:
		return false
	var off := p - pl.rock
	var back := -off.dot(pl.rock_into)
	return off.length() < 0.7 + more or (back > 0.0 and back < FOOT + 0.4 + more and absf(off.dot(pl.rock_into.orthogonal())) < 0.24 + more)

## "water" where the player's villager stands at a play place by day, in fair weather; "" anywhere else.
func offer(w) -> String:
	var u = w.who
	if u == null:
		return ""
	if _wt - _off_t < 0.5 and u.pos.distance_squared_to(_off_at) < 0.01:
		return _off
	_off_t = _wt
	_off_at = u.pos
	_off = ""
	if absf(u.lift) > 0.02 or u.visit != null or u.role == "extra" or shut() != "" or _wd(u.pos) > 0.9:
		return ""
	if places.is_empty() and _survey_t <= 0.0:
		_survey_t = 15.0
		survey()
	for pl: Place in places:
		if along_of(pl, u.pos) != INF or _by_stage(pl, u.pos, 0.3):
			_off = "water"
	return _off

## The walker goes in: a leap off the stage where it is at hand, running from the wave on a beach, a splash anywhere.
func begin(w) -> void:
	var u = w.who
	if u == null or offer(w) == "":
		return
	for pl: Place in places:
		if along_of(pl, u.pos) != INF or _by_stage(pl, u.pos, 0.3):
			_me_place = pl
	var pl := _me_place
	_me = Mem.new()
	_me.u = u
	_me.limit = DEPTH[u.age]
	_me.sink = SINK[u.age]
	_me.tempo = (u.node.get_meta(&"rig") as Anim.Rig).tempo
	_me.dry = u.pos
	_me.a = along_of(pl, u.pos, 9.0)
	_me_from = u.pos
	_me_what = "splash"
	if _by_stage(pl, u.pos, 0.0) and u.age < 2:
		_me_what = "jump"
	elif pl.kind == "beach" and u.age == 0:
		_me_what = "wave"
	_me.goal = _snap(u.pos, -0.32 if u.age == 0 else -0.46) if _me_what == "splash" else _waits(pl, pl.queue.size())
	_me.n = _my_leaps   # (each of their leaps another way)
	_my_leaps += int(_me_what == "jump")
	_me.st = 0
	w.act = "water"
	w.act_t = 0.0
	if g.hayat != null:
		g.hayat.did(u, "sit")
	if _me_day != g.day:
		_me_day = g.day
		g.bonds.cheer(0.2)

## The player has moved the stick: out of the water first. True once they are on dry land and may walk off.
func let_go(_w) -> bool:
	if _me == null:
		return true
	if _wd(_me.u.pos) > 0.1 and absf(_me.u.lift) < 0.01:
		_me_end()
		return true
	if _me_what == "jump" and _me.st >= 1 and _me.st <= 3 and (_me_place.turn == _me or _me_place.duo == _me):
		return false   # (on the stage, or in the air)
	_me.st = 9
	return false

## The walker is on their own feet again (Walk._rise), however that came about: never left standing in the water.
func rose(w) -> void:
	if _me != null and _me.u == w.who and (_wd(_me.u.pos) < 0.1 or absf(_me.u.lift) > 0.01):
		_me.u.pos = _me_from
	_me_end()

func _me_end() -> void:
	if _me != null and is_instance_valid(_me.u.node):
		Chars.set_cue(_me.u.node, Vector3.ZERO)
		if _me.u.wet:
			_me.u.wet = false
			_me.u.worn = ""
		_me.u.lift = 0.0
		_me.u.sl = 0.0
	_me = null

## Every step while the walker plays (Walk._acting).
func led(w, u: Agents.Unit, dt: float) -> void:
	var m := _me
	var pl := _me_place
	if m == null or m.u != u or pl == null or shut() != "":
		w._rise()
		return
	m.t += dt
	u.at = m.t / m.tempo - dt
	_hands(m)
	if m.st == 9:   # enough: out again
		if _move(m, _me_from, 0.7, dt):
			_me_end()
			w._rise()
		return
	if _me_what == "jump":
		if m.st == 0:
			if _move(m, m.goal, 0.8, dt) or m.t > 6.0:
				m.st = 1
				m.t = 0.0
		elif m.st == 5:
			m.st = 9
		else:
			_jump(pl, m, dt)
			if m.st == 4:
				_answer(m, dt)
	elif _me_what == "wave":
		_wave(pl, m, dt)
		if m.t > 16.0:
			m.st = 9
	else:
		if m.st == 0:
			if _move(m, m.goal, 0.6, dt) or m.t > 6.0:
				m.st = 1
				m.t = 0.0
		else:
			_sink(m)
			u.vel = 0.0
			var kid := _answer(m, dt)
			_turn(u, (kid.u.pos - u.pos) if kid != null else CamRig.toward(), dt)   # at the child who splashes back, or to the camera
			u.anim = "splash_at"
			if _at(m, dt, 1.7, 1.7 * AnimsWater.THROW):
				jet(u, kid.u if kid != null else null)
				ring(u.pos + _fwd(u) * 0.2, 0.7, true)
				_sound("net_splash", u.pos, 0.5)
			if _at(m, dt, 1.7, 1.05):
				var at := kid.u.pos if kid != null else u.pos + _fwd(u) * 0.45
				ring(at, 1.0, true, 0.1 if kid != null else 0.0)
				ring(u.pos + _fwd(u) * 0.3, 0.7)
			if m.t > 6.8:
				m.st = 9

## A child playing near the walker splashes back at them. Returns that child (null: there is none near).
func _answer(me: Mem, dt: float) -> Mem:
	var best: Mem = null
	var bd := 1.7
	for gr: Group in groups:
		if gr.going:
			continue
		for m: Mem in gr.mem:
			if m.gone or not m.here or m.away or m.u.age != 0 or (m.mate != null and m.role != "back") or m.role == "jump" or _wd(m.u.pos) > 0.1:
				continue
			var d := m.u.pos.distance_to(me.u.pos)
			if d < bd:
				bd = d
				best = m
	if best == null or me.t < 1.0:
		return best
	# they leave what they were at for as long as the walker splashes
	var u := best.u
	if best.role != "back":
		best.f = 0.0
		_part_end(best)
		best.role = "back"
		best.st = 1
		best.t = 0.0
		backs += 1
	best.n = int(_wt * 10.0)
	_turn(u, me.u.pos - u.pos, dt)
	return best

func _back(gr: Group, m: Mem, dt: float) -> void:
	var u := m.u
	_sink(m)
	u.anim = "splash_at"
	var near := _me != null and _me.u.pos.distance_to(u.pos) < 2.2
	if near:
		_turn(u, _me.u.pos - u.pos, dt)
		if _at(m, dt, 1.7, 1.7 * AnimsWater.THROW):
			jet(u, _me.u)
			ring(u.pos + _fwd(u) * 0.2, 0.7, true)
		if _at(m, dt, 1.7, 1.05):
			ring(_me.u.pos, 0.9, true, 0.15)
			_sound("children_laugh", u.pos, 0.5)
	if not near and m.t > 1.7:   # the walker has gone: back to their own play
		_free_slot(gr.place, m)
		_solo(gr, "boat" if gr.place.kind != "beach" else "wave", m)
		m.st = 0
		m.t = 0.0
		_place_part(gr, m)

# ---------- putting away ----------

## Everybody let go and everything taken away (another kampung, or a short run).
func clear() -> void:
	for gr: Group in groups:
		for m: Mem in gr.mem:
			_drop(gr, m, false)
		if is_instance_valid(gr.heap):
			gr.heap.queue_free()
	groups.clear()
	for pl: Place in places:
		_clear_place(pl)
	places.clear()
	for e: Array in _fx:
		if is_instance_valid(e[0]):
			(e[0] as Node).queue_free()
	_fx.clear()
	_me = null
	_site = -2
	_survey_t = 0.0
