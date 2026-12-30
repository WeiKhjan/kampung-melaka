class_name RayaDay
extends RefCounted
## The day of Hari Raya and the day of Hari Raya Haji as stories on the staged tool (see raya_nights.gd, whose helpers
## they share): pardon asked in its order, the old first, before anybody eats; the shares of Haji counted out in rows on
## a mat, carried off in six directions and taken at a door with both hands; the pan of soup for everybody.
##
## At Haji nothing of the slaughter is shown: no beast, no blade, only the shares already cut. No Hindu neighbour is
## given beef: their doors are left out by name, and at the soup there is a leaf of vegetables for them.

const MALAY := ["melayu"]

# ---------- Raya: pardon first, then the table ----------

const SEAT := Vector2(1.74, 2.96)         # the grandfather
const SEAT2 := Vector2(1.97, 3.37)        # the grandmother beside him
const WAY := Vector2(0.86, -0.5)          # from them to whoever kneels before them
const NEAR_ := 0.36
const TABLE := Vector2(0.9, 2.82)
const OFF := Vector2(0.18, 3.74)          # the brother who stands apart
const WRONG := 31.0                       # the smallest goes to the wrong one
const TURNED := 37.5
const BROTHERS := 51.0
const RISE := 65.0

class Pardon extends RayaNights.Kampung:
	func _init() -> void:
		super._init()
		length = 78.0
		patience = 9.0
		ends = 0.2
	func build() -> void:
		var at := v.at(1.45, 3.0)
		mid = Vector3(at.x, 0, at.y)
		thing(ModelsRaya.mesh("mat_big"), 2.0, 3.02, 0.55)
		thing(ModelsFest.mesh("feast_raya"), RayaDay.TABLE.x, RayaDay.TABLE.y)
	func stage(c: float, _dt: float) -> void:
		once("small", RayaDay.TURNED, func() -> void: cry("laugh", 0.35))
		once("up", RayaDay.RISE, func() -> void: cry("chatter", 0.5))
		once("cups", RayaDay.RISE + 6.0, func() -> void: cry("plates", 0.4))
		if Agents.HEADLESS:
			return
		# the hand on the bowed back: where that back is, for whoever gives it
		for e: Array in [["grandpa", ["father", "big", "small"]], ["gran", ["mother", "mid"]]]:
			var g := part(e[0])
			if g == null or g.anim != "ry_pardon":
				continue
			for r: String in e[1]:
				var p := part(r)
				if p != null and p.anim == "ry_ask":
					var q := g.u.node.transform.affine_inverse() * p.u.node.position
					(g.u.node.get_meta(&"rig") as Anim.Rig).cue.y = q.x
					(g.u.node.get_meta(&"rig") as Anim.Rig).cue.z = q.z
		var u := part("uncle")
		if u != null and u.anim == "ry_apart":
			(u.u.node.get_meta(&"rig") as Anim.Rig).cue.y = 1.0

static func pardon(f: Festival, v: Festival.Venue = null) -> Festival.Act:
	var hs := RayaNights.yards(f)
	if v == null and hs.is_empty():
		return null
	var a := Pardon.new()
	a.f = f
	a.v = v if v != null else hs[0]
	a.solid = [[TABLE, 0.62]]
	a.keep = [[Vector2(2.1, 3.1), 0.7]]
	a.tufts = RayaNights.YARD
	var to := RayaNights.toward
	var k1 := SEAT + WAY * NEAR_
	var k2 := SEAT2 + WAY * NEAR_
	var ga: float = atan2(WAY.x, WAY.y)
	var ka := ga + PI
	var h1 := RayaNights.v3(SEAT + WAY * NEAR_ * 0.52, 0.16)
	var h2 := RayaNights.v3(SEAT2 + WAY * NEAR_ * 0.52, 0.16)
	var low := Prefs.low
	a.marks = [RayaNights.who("grandpa", SEAT, k1, "sit_floor", {"fem": 0, "old": true, "must": true}), RayaNights.who("gran", SEAT2, k2, "sit_floor", {"fem": 1, "old": true, "must": true}),
		RayaNights.who("father", k1, SEAT, "tm_wait", {"fem": 0, "must": true}), RayaNights.who("mother", k2, SEAT2, "tm_wait", {"fem": 1, "must": true}),
		RayaNights.who("uncle", OFF, OFF + Vector2(-1, 0.4), "ry_apart", {"fem": 0}),
		RayaNights.who("big", Vector2(1.5, 2.26), SEAT, "tm_wait", {"who": "kid", "fem": 1}), RayaNights.who("small", Vector2(0.94, 2.16), SEAT, "tm_wait", {"who": "kid", "fem": 0})]
	if not low:
		a.marks.append(RayaNights.who("mid", Vector2(1.22, 2.2), SEAT, "tm_wait", {"who": "kid"}))
	var see := {"look": RayaNights.v3(SEAT, 0.3), "k": 0.1}
	var seat := {"seat": "floor", "a": ga}
	# the couple turn to one another where they knelt
	var c1 := k1 + Vector2(0.06, 0.05)
	var c2 := c1 + (k2 - k1).normalized() * 0.36
	var hands := RayaNights.v3((c1 + c2) * 0.5, 0.16)
	var by1 := Vector2(1.62, 2.16)
	var by2 := Vector2(2.42, 2.42)
	var meet := OFF + Vector2(0.3, 0.0)
	var small_ := RayaNights.v3(SEAT + WAY * NEAR_ * 0.62, 0.13)
	var round_ := [[Vector2(0.52, 2.2), 0.0], [Vector2(1.0, 2.2), 0.0], [Vector2(0.12, 2.62), PI * 0.5], [Vector2(0.12, 3.04), PI * 0.5], [Vector2(1.68, 2.56), -PI * 0.5], [Vector2(0.44, 3.46), PI], [Vector2(0.88, 3.46), PI], [Vector2(1.36, 2.24), 0.0]]
	var sit := func(k: int, late: float) -> Array: return [RISE + late, "ry_table", {"to": round_[k][0], "a": round_[k][1]}]
	a.score = {
		"grandpa": [[0.0, "sit_floor", seat], [3.0, "ry_pardon", {"aim": h1}], [12.4, "sit_floor", seat], [21.0, "ry_pardon", {"aim": h1}], [30.4, "sit_floor", seat], [43.4, "ry_pardon", {"aim": small_}], [52.6, "ry_give_sitting", {"aim": RayaNights.v3(SEAT + WAY * NEAR_ * 0.7, 0.17), "it": {"r": "ry_coin"}, "drop": 1.5}], [56.0, "sit_floor", seat], sit.call(4, 0.8)],
		"gran": [[0.0, "sit_floor", seat], [3.4, "ry_pardon", {"aim": h2}], [12.8, "ry_tears"], [19.0, "sit_floor", seat], [23.0, "ry_pardon", {"aim": h2}], [32.4, "sit_floor", seat], sit.call(7, 1.6)] if not low else [[0.0, "sit_floor", seat], [3.4, "ry_pardon", {"aim": h2}], [12.8, "ry_tears"], [19.0, "sit_floor", seat], sit.call(7, 1.6)],
		"father": [[0.0, "ry_ask", {"to": k1, "a": ka}], [3.0, "ry_ask", {"aim": h1}], [12.4, "ry_two", {"to": c1, "a": to.call(c1, c2), "aim": hands}], [19.4, "tm_wait", {"to": by1, "a": to.call(by1, SEAT), "look": see["look"], "k": 0.1}], [BROTHERS - 8.0, "tm_wait", {"to": meet + Vector2(0.5, 0.02), "a": -PI * 0.5}], [BROTHERS, "ry_hand_out", {"to": meet + Vector2(0.14, 0.0), "a": -PI * 0.5}], [BROTHERS + 4.6, "embrace"], sit.call(5, 0.0)],
		"mother": [[0.0, "ry_ask", {"to": k2, "a": ka}], [3.4, "ry_ask", {"aim": h2}], [12.8, "ry_two", {"to": c2, "a": to.call(c2, c1), "aim": hands}], [19.4, "tm_wait", {"to": by2, "a": to.call(by2, SEAT2), "look": see["look"], "k": 0.1}], [56.0, "clap"], [60.0, "talk"], sit.call(1, 0.4)],
		"uncle": [[0.0, "ry_apart", {"a": -1.9}], [WRONG + 1.4, "tm_wait", {"a": PI * 0.5 + 0.2, "k": 0.4}], [TURNED - 0.5, "laugh"], [TURNED + 4.0, "ry_apart", {"a": -1.9}], [BROTHERS + 2.0, "ry_hand_out", {"a": PI * 0.5}], [BROTHERS + 4.6, "embrace"], sit.call(3, 0.3)],
		"big": [[0.0, "tm_wait", see], [19.8, "ry_ask", {"to": k1, "a": ka}], [21.2, "ry_ask", {"aim": h1}], [30.6, "tm_wait", {"to": Vector2(1.5, 2.26), "a": to.call(Vector2(1.5, 2.26), SEAT)}], [TURNED - 4.4, "ry_turn_round", {"to": OFF + Vector2(0.86, -0.02), "a": -PI * 0.5, "aim": RayaNights.v3(OFF + Vector2(0.52, 0.0), 0.2)}], [TURNED + 3.0, "tm_wait", {"to": Vector2(1.5, 2.26), "a": to.call(Vector2(1.5, 2.26), SEAT), "look": see["look"], "k": 0.4}], sit.call(0, 0.6)],
		"mid": [[0.0, "tm_wait", see], [21.6, "ry_ask", {"to": k2, "a": ka}], [23.2, "ry_ask", {"aim": h2}], [32.6, "tm_wait", {"to": by2 + Vector2(-0.34, -0.12), "a": to.call(by2, SEAT2), "look": see["look"], "k": 0.4}], sit.call(2, 0.8)],
		# the smallest has seen how it is done, but not with whom
		"small": [[0.0, "tm_wait", see], [WRONG, "ry_small_ask", {"to": OFF + Vector2(0.52, 0.0), "a": -PI * 0.5, "aim": RayaNights.v3(OFF + Vector2(0.24, 0.0), 0.2)}], [TURNED - 0.6, "tm_wait", {"a": PI * 0.5, "k": 0.5}], [TURNED + 2.0, "ry_ask", {"to": k1 - WAY * 0.06, "a": ka, "speed": 1.25}], [43.4, "ry_ask", {"aim": small_}],
			[52.0, "tm_hands", {"aim": RayaNights.v3(SEAT + WAY * NEAR_ * 0.7, 0.17)}], [55.6, "ry_look_coin", {"a": 0.7}], [60.5, "tm_bite", {"it": {"r": "ry_cake"}}], sit.call(6, 1.2)]}
	return a

## The houses that are open already while the first one is still at its pardon, and then that one too.
static func open(f: Festival, first: bool) -> Festival.Act:
	var c := MALAY
	var a := FestActs.open_houses(f, c, "feast_raya", 1 if first else 3, 7, FestActs.elder_pairs(c, 0 if first else 2))
	if first or not a is FestActs.Many:
		return a if first else null
	var m := a as FestActs.Many
	m.list.remove_at(0)
	return m if not m.list.is_empty() else null

static func plan(f: Festival) -> Array:
	var c := MALAY
	return [[-0.03, 0.045, func() -> Festival.Act: return FestActs.worship(f, "melayu"), "main"],
		[0.045, 0.088, func() -> Festival.Act: return FestActs.embraces(f), "main"],
		[0.085, 0.198, func() -> Festival.Act: return pardon(f), "main"],
		[0.1, 0.19, func() -> Festival.Act: return FestActs.graves(f, "raya"), "graves"],
		[0.12, 0.46, func() -> Festival.Act: return open(f, false), "show"],
		[0.198, 0.46, func() -> Festival.Act: return open(f, true), "main"],
		[0.24, 0.44, func() -> Festival.Act: return FestActs.play(f, c), "play"],
		[0.46, 0.64, func() -> Festival.Act: return FestActs.table(f, f.hall(), ["feast_raya", "feast_raya"], c, 16), "main"],
		[0.505, 0.64, func() -> Festival.Act: return FestActs.spill(f, c), "spill"],
		[0.47, 0.64, func() -> Festival.Act: return FestActs.scene(f, f.hall(), c, FestActs.band(f.hall(), ["rebana_sit", "flute", "rebana_sit"])), "band"],
		[0.5, 0.62, func() -> Festival.Act: return children(f, 6), "kids"],
		[0.53, 0.61, func() -> Festival.Act: return FestActs.sky_show(f, "raya"), "fw"]]

## Children between the lamps in the yards, with small torches of dry palm leaf and lanterns (no sparklers: they were
## not known yet).
static func children(f: Festival, n: int) -> Festival.Act:
	var hs := RayaNights.yards(f)
	var list: Array = []
	for k in mini(3, hs.size()):
		var v := hs[hs.size() - 1 - k]
		var l: Array = []
		for q in ceili(n / 3.0):
			var x := v.w * 0.5 - 0.5 + q * 0.5
			var z := v.d + 0.8 + (q % 2) * 0.3
			l.append(FestActs.m(x, z, 0.6 - q * 1.2, "ry_count" if q == 0 else "torch_look", {"who": "kid", "own": true, "next": [["ry_count", 6.0], ["point", 3.0], ["laugh", 4.0]] if q == 0 else [["torch_look", 6.0], ["talk", 4.0]]}))
		list.append(FestActs.scene(f, v, MALAY, l))
	return FestActs.many(list)

# ---------- Haji: the shares ----------

const ROWS := 12
const LAY0 := 4.0           # the second at which the first of them begins to fold
const LOAD := 29.0          # the baskets are taken up
const ROUND2 := 66.0        # and the same once more, for the rest of the kampung

class Shares extends RayaNights.Kampung:
	var rows: Staged.Pile
	var heap: Array = []
	var origin := Vector2.ZERO
	var doors: Array = []       # [place of whoever opens, place of whoever brings], six
	func _init() -> void:
		super._init()
		length = 118.0
		patience = 12.0
		ends = 0.215
	func at(x: float, z: float) -> Vector2:
		return origin + Vector2(x, z)
	static func slot(k: int) -> Vector2:
		@warning_ignore("integer_division")
		return Vector2(-0.51 + 0.34 * (k % 4), 0.31 + 0.1 * (k / 4))
	func build() -> void:
		var o := v.at(origin.x, origin.y)
		mid = Vector3(o.x, 0, o.y)
		thing(ModelsRaya.mesh("mat_long"), origin.x, origin.y)
		thing(ModelsRaya.mesh("mat_long"), origin.x, origin.y + 0.42)
		var a: Array = []
		for k in RayaDay.ROWS:
			var q := slot(k)
			a.append([ModelsRaya.mesh("parcel"), Transform3D(Basis(Vector3.UP, 0.14 * sin(k * 2.3)), Vector3(q.x, 0.02, q.y))])
		rows = put(Staged.Pile.new(a), origin.x, origin.y)
		rows.fall = 0.02
		heap = [thing(ModelsRaya.mesh("scale_tray"), origin.x + 0.98, origin.y + 0.34), thing(ModelsRaya.mesh("share"), origin.x + 0.98, origin.y + 0.02), thing(ModelsRaya.mesh("share_small"), origin.x + 1.2, origin.y + 0.16)]
	## So many lie in the rows: one after another from the four who fold, and gone again as the baskets are filled.
	static func count(c: float) -> float:
		var n := 0.0
		for q in 2:
			var from := RayaDay.LAY0 if q == 0 else RayaDay.ROUND2
			if c < from:
				break
			n = 0.0
			for k in RayaDay.ROWS:
				@warning_ignore("integer_division")
				n += clampf((c - from - 0.9 * (k % 4) - AnimsRaya.FOLD * (k / 4) - 4.0) / 0.1, 0.0, 1.0)
			var off := RayaDay.LOAD + (0.0 if q == 0 else RayaDay.ROUND2 - RayaDay.LAY0)
			for k in 6:
				n -= 2.0 * smoothstep(off + 1.5 + k * 0.7, off + 1.7 + k * 0.7, c)
		return maxf(n, 0.0)
	func stage(c: float, _dt: float) -> void:
		if not is_instance_valid(rows):
			return
		rows.set_count(count(c))
		for q in 2:
			once("go%d" % q, RayaDay.LOAD + 3.0 + q * (RayaDay.ROUND2 - RayaDay.LAY0), func() -> void: cry("chatter", 0.4))
		heap[0].visible = c < RayaDay.ROUND2 + 14.0
		if Agents.HEADLESS:
			return
		var from := RayaDay.LAY0 if c < RayaDay.ROUND2 - 2.0 else RayaDay.ROUND2
		for k in 4:
			var r := "fold%d" % k
			var p := part(r)
			if p == null or p.anim != "ry_fold" or p.mode != Festival.AT:
				continue
			var u := c - from - 0.9 * k
			var row := clampi(int(u / AnimsRaya.FOLD), 0, 2)
			var q := slot(k + 4 * row)
			aim(r, world(origin.x + q.x, 0.02, origin.y + q.y), maxf(u, 0.0))

static func ground(f: Festival) -> Array:   # [yard, x, z] before the mosque, or the nearest open ground
	var b := f.g.find("masjid")
	var v := f.of(b) if b != null else f.hall()
	var x := v.w * 0.5
	var z := v.d + 0.75
	var ok := b != null
	for q: Vector2 in [Vector2(0, 0), Vector2(-0.9, 0), Vector2(1.1, 0), Vector2(0, 0.7)]:
		var p := v.at(x + q.x, z + q.y)
		ok = ok and f.free_at(p) and f.hidden(floori(p.x), floori(p.y)) < 1.3
	if ok:
		return [v, x, z]
	return [f.open_ground(3, 3, FestActs.gate(f, "masjid"), "share"), 1.4, 1.2]

## Six doors for the shares: first somebody old who lives alone, or with the fewest others; never a Hindu house.
static func doors(f: Festival, near: Vector2) -> Array[Game.Bld]:
	var n := {}
	var old := {}
	var out: Array[Game.Bld] = []
	for u: Agents.Unit in f.g.agents.folk:
		if u.home == null or not f.g.blds.has(u.home) or u.home.id == "istana":
			continue
		if u.comm == "india":
			n[u.home] = 99
		else:
			n[u.home] = int(n.get(u.home, 0)) + 1
			if u.age == 2:
				old[u.home] = true
	for b: Game.Bld in n:
		if int(n[b]) < 90:
			out.append(b)
	var worth := func(b: Game.Bld) -> float: return float(n[b]) * 2.0 - (1.5 if old.has(b) else 0.0) + f.g.door(b).distance_to(near) * 0.25
	out.sort_custom(func(a: Game.Bld, b: Game.Bld) -> bool: return worth.call(a) < worth.call(b) if worth.call(a) != worth.call(b) else a.uid < b.uid)
	return out

static func shares(f: Festival) -> Festival.Act:
	var g := ground(f)
	var a := Shares.new()
	a.f = f
	a.v = g[0]
	a.origin = Vector2(g[1], g[2])
	var low := Prefs.low
	a.solid = [[a.at(-0.45, 0.2), 0.42], [a.at(0.35, 0.2), 0.42]]
	a.keep = [[a.at(0.3, 1.0), 0.6]]
	var six := doors(f, a.v.at(a.origin.x, a.origin.y))
	a.marks = []
	for k in 4:
		if low and k == 3:
			continue
		var p := a.at(-0.51 + 0.34 * k, 0.0)
		a.marks.append(RayaNights.who("fold%d" % k, p, p + Vector2(0, 1), "ry_fold", {"fem": 1 if k % 2 == 1 else 0, "must": true}))
	var eldest := a.at(1.02, -0.3)
	a.marks.append(RayaNights.who("eldest", eldest, a.at(1.0, 0.4), "ry_even", {"old": true, "fem": 0, "must": true}))
	var even := {"a": -0.1, "aim": RayaNights.v3(a.at(0.98, 0.02), 0.03), "at2": a.at(1.2, 0.16)}
	a.score["eldest"] = [[0.0, "ry_even", even], [27.5, "sit_floor", {"a": -0.4}], [ROUND2 - 6.0, "ry_even", even], [ROUND2 + 24.0, "sit_floor", {"a": -0.4}]]
	for k in 2 if low else 3:
		var p := a.at(-1.0, 0.24 + 0.36 * k) if k < 2 else a.at(0.95, 0.86)
		a.marks.append(RayaNights.who("young%d" % k, p, a.at(0, 0.3), "tm_wait", {"fem": [0, 1, 0][k]}))
	# who carries to which door: the young ones first, then those who have folded
	var bear := ["young0", "young1", "fold0", "young2", "fold1", "fold2"]
	for r: String in ["fold0", "fold1", "fold2", "fold3"]:
		var k := int(r.substr(4))
		a.score[r] = [[0.0, "ry_fold", {"to": a.at(-0.51 + 0.34 * k, 0.0), "a": 0.0}], [LAY0 + AnimsRaya.FOLD * 3.0 + 1.0 * k + 0.6, "sit_floor"], [ROUND2 - 1.0, "ry_fold", {"to": a.at(-0.51 + 0.34 * k, 0.0), "a": 0.0}], [ROUND2 + AnimsRaya.FOLD * 3.0 + 1.0 * k + 0.6, "sit_floor"]]
	for k in 3:
		var p := a.at(-1.0, 0.24 + 0.36 * k) if k < 2 else a.at(0.95, 0.86)
		a.score["young%d" % k] = [[0.0, "tm_wait", {"to": p, "a": RayaNights.toward(p, a.at(0, 0.3)), "k": 0.2}]]
	for q in 2:
		var t := LOAD + q * (ROUND2 - LAY0)
		for k in 6:
			var r: String = bear[k]
			var n := k + 6 * q
			if six.is_empty() or (n >= six.size() and k > 2):
				continue
			var b: Game.Bld = six[n % six.size()]
			var door := f._local(a.v, f.g.door(b))
			var out := f.of(b)
			var mid_ := f._local(a.v, out.at(out.w * 0.5, out.d * 0.5))
			var way := (mid_ - door).normalized()
			var stand := door - way * 0.36
			var from := a.at([-0.75, -0.42, -0.1, 0.22, 0.5, 0.72][k], 0.92)
			var l: Array = a.score[r]
			var at_ := l.size()
			for z in l.size():
				if float(l[z][0]) > t + k * 0.7:
					at_ = z
					break
			l.insert(at_, [t + k * 0.7, "tm_dab", {"to": from, "a": PI, "aim": RayaNights.v3(a.at(from.x - a.origin.x, 0.5), 0.06)}])
			l.insert(at_ + 1, [t + 3.4 + k * 0.7, "tm_offer", {"to": stand, "a": RayaNights.toward(stand, door), "it": {"both": "ry_basket_full"}, "walk": "carry", "speed": 1.05, "aim": RayaNights.v3(stand + way * 0.2, 0.26), "drop": 1.5}])
			if k == 0 and q == 0:   # the door that comes first: somebody old, alone
				a.marks.append(RayaNights.who("alone", door, stand, "sit_bench", {"old": true, "fem": 1}))
				var d := door.distance_to(from) * 1.35 / 1.05
				a.score["alone"] = [[0.0, "wait", {"to": door, "a": RayaNights.toward(door, stand)}], [t + 3.4 + d, "ry_receive", {"aim": RayaNights.v3(door - way * 0.16, 0.26)}], [t + 12.0 + d, "wave"], [t + 18.0 + d, "wait"]]
				a.doors = [door, stand]
	return a

# ---------- Haji: the soup ----------

const KAWAH := Vector2(1.2, 2.62)
const GUESTS := [["melayu", 0], ["cina", 1], ["india", 1], ["kadazan", 0], ["iban", 0]]
const DISH := 7.0           # from one guest to the next

class Soup extends RayaNights.Kampung:
	var pan: RayaNights.Kawah
	var fire: Staged.Fire
	func _init() -> void:
		super._init()
		length = 88.0
		patience = 12.0
		ends = 0.34
	func build() -> void:
		var k := RayaDay.KAWAH
		mid = Vector3(v.at(k.x + 0.1, k.y + 0.4).x, 0, v.at(k.x + 0.1, k.y + 0.4).y)
		thing(ModelsRaya.mesh("stones"), k.x, k.y)
		fire = put(Staged.Fire.new(0.17, 0.1, ModelsRaya.mesh("kawah_wood"), 8, 0.016, 0.1), k.x, k.y)
		pan = put(RayaNights.Kawah.new(), k.x, k.y)
		thing(ModelsRaya.mesh("mat_long"), 0.92, 3.42)
	func stage(c: float, dt: float) -> void:
		if not is_instance_valid(pan):
			return
		fire.rain = f.g.sky.rain_strength
		fire.night = f.g.sky.night
		fire.burn(0.7, 0.6, 0.7, 0.8, dt)
		pan.set_to(1.0 - 0.5 * smoothstep(6.0, 60.0, c), 96.0 + 0.3 * fposmod(c, 40.0), 0.45, 0.9, c * 0.8)
		if dt > 0.0 and int(c / 9.0) != int((c - dt) / 9.0):
			cry("cup", 0.3)

## One pan of soup for whoever comes, of every people; the first bowls go to the guests. Whoever eats no beef gets a leaf
## of rice and vegetables of their own.
static func soup(f: Festival) -> Festival.Act:
	var a := Soup.new()
	a.f = f
	var o := f.open_ground(3, 3, FestActs.gate(f, "masjid"), "soup")
	a.v = Festival.Venue.new()   # (counted as a yard is: z 2 .. 4 is the open ground)
	a.v.w = o.w
	a.v.d = o.d
	a.v.o = o.o + Vector2(0.2, -1.5)
	a.solid = [[KAWAH, 0.32], [Vector2(0.6, 3.42), 0.25], [Vector2(1.3, 3.42), 0.25]]
	var cook := KAWAH + Vector2(-0.02, -0.42)
	var maid := KAWAH + Vector2(0.44, -0.1)
	a.marks = [RayaNights.who("cook", cook, KAWAH, "tm_stir", {"fem": 0, "must": true}), RayaNights.who("maid", maid, KAWAH, "tm_wait", {"fem": 1, "must": true})]
	var cl: Array = [[0.0, "tm_stir", {"aim": RayaNights.v3(KAWAH, 0.13)}]]
	var ml: Array = [[0.0, "tm_wait", {"a": RayaNights.toward(maid, KAWAH)}]]
	var n := 4 if Prefs.low else 5
	for k in n:
		var e: Array = GUESTS[k]
		var seat := Vector2(0.28 + 0.34 * k, 3.3)
		var r := "g%d" % k
		var t := 4.0 + k * DISH
		var veg: bool = e[0] == "india"
		a.marks.append(RayaNights.who(r, seat, KAWAH, "sit_floor", {"who": "own" if k == 0 else "any", "comm": [e[0]], "fem": e[1]} if k > 0 else {"fem": 0, "old": true}))
		cl.append([t, "ry_scoop", {"aim": RayaNights.v3(KAWAH, 0.13), "at2": KAWAH + Vector2(0.24, -0.12)}] if not veg else [t, "tm_stir", {"aim": RayaNights.v3(KAWAH, 0.13)}])
		cl.append([t + 3.0, "tm_stir", {"aim": RayaNights.v3(KAWAH, 0.13)}])
		var by := seat + Vector2(0.17, -0.34)
		var item := {"both": "ry_greens"} if veg else {"r": "ry_bowl"}
		ml.append([t + 2.4, "tm_offer" if veg else "tm_dab", {"to": by, "a": RayaNights.toward(by, seat), "aim": RayaNights.v3(seat + Vector2(0.03, -0.12), 0.19), "it": item, "drop": 1.7, "walk": "carry", "speed": 1.0}])
		ml.append([t + 6.0, "tm_wait", {"to": maid, "a": RayaNights.toward(maid, KAWAH)}])
		a.score[r] = [[0.0, "sit_floor", {"a": -0.25 + 0.12 * k, "seat": "floor"}], [t + 5.6, "ry_sip", {"it": {"r": "ry_bowl"}}] if not veg else [t + 5.6, "ry_leaf_meal", {"it": {"prop": "ry_greens"}}], [t + 44.0, "talk", {"seat": "floor"}]]
	cl.append([4.0 + n * DISH, "talk"])
	cl.append([4.0 + n * DISH + 10.0, "tm_stir", {"aim": RayaNights.v3(KAWAH, 0.13)}])
	ml.append([4.0 + n * DISH + 2.0, "talk"])
	a.score["cook"] = cl
	a.score["maid"] = ml
	return a

static func haji_plan(f: Festival) -> Array:
	return [[-0.03, 0.045, func() -> Festival.Act: return FestActs.worship(f, "melayu"), "main"],
		[0.05, 0.215, func() -> Festival.Act: return shares(f), "main"],
		[0.215, 0.345, func() -> Festival.Act: return soup(f), "main"]]
