class_name GuestRow
extends RefCounted
## GUESTS COME ONE AT A TIME: a queue of people, of whom each goes up in turn, does a small act with their own hand, is
## given something, and goes away with it. For a couple on their dais, a bride the evening before, a cradle, a mother,
## an elder on a feast day: wherever everybody has their own moment and nobody is in a crowd.
##
##   class Dais extends GuestRow.Visits:                # a Staged.Tale that has rows (it may have several, one after the other)
##       func build() -> void:
##           rows = [GuestRow.new(self, {
##               "who": ["g0", "g1", "g2"],            # roles of the story, the first first
##               "start": 40.0, "each": 12.0,          # the second at which the first steps up, and the seconds for each
##               "wait": [Vector2(2.6, 3.7), ...],     # where they stand in line, the next one's place first
##               "at": Vector2(2.0, 3.1), "to": Vector2(2.0, 2.4),   # where they do it, and what they face (places in the yard)
##               "acts": [[0.5, Vector3(2.3, 0.2, 3.0)], [1.6, Vector3(1.9, 0.4, 2.5), 1.0], ...],
##                                                     # the way of the right hand: [second, point, how much it shakes]
##               "do": 6.0,                            # seconds the act takes
##               "gift": "hd_egg_flower", "giver": "aunt", "from": Vector3(2.9, 0.2, 3.0),   # what they are given, by whom, out of what
##               "off": [Vector2(...), ...]})]         # where each stands afterwards, with it in the hand
##       func play(c, dt) -> void:                      # (called by stage)
##           set your things by rows[0].done(c)        # 2.4: two have been, the third is at it
## The rest are options: "walk" (seconds allowed for going up, 2.4), "seat" (they kneel or sit for it: "kneel"), "lift" (the
## height of the floor there), "off_lift", "holds" (the item in the hand while they act), "brings" ([second, item]: carried up and
## let go of at that second of the act), "takes" ([second, item]: picked up at that second), "hosts" (roles who look at
## whoever is before them), "rest" (what they do afterwards when there is no gift), "greet" (a bow at the end of the act: true).
##
## Nothing here asks who has come before the first is due: whoever is missing (a small kampung, Saver) is passed over, and
## the row closes up, so nobody waits for a guest who is not there. Everything follows from the second alone, as in
## every Tale: jump(c) and loading in the middle give the same picture. done(c), turn(c) and now(c) say how far it is.

const PASS := 1.15     # seconds from the end of the act until the gift changes hands
const TAKE := 2.3      # ...and until they go

var tale: Staged.Tale
var o := {}
var who: Array[String] = []     # those who really come, once settled
var start := 0.0
var each := 10.0
var walk := 2.4
var time := 5.0
var settled := false
var _passed := {}
var _held := {}

func _init(t: Staged.Tale, how: Dictionary) -> void:
	tale = t
	o = how
	start = how["start"]
	each = how["each"]
	walk = how.get("walk", 2.4)
	time = how.get("do", 5.0)
	who.assign(how["who"])
	_write()

## Called once, when it is known who has come: the row closes up over those who have not.
func settle() -> void:
	if settled:
		return
	settled = true
	var all := who.duplicate()
	who = who.filter(func(r: String) -> bool: return tale.part(r) != null)
	if who.size() != all.size():
		for r: String in all:
			tale.score[r] = (tale.score.get(r, []) as Array).filter(func(b: Array) -> bool: return not b.has("row"))
		_write()

## The second at which number k steps up.
func at(k: int) -> float:
	return start + each * k

func last() -> float:
	return at(who.size() - 1) + walk + time + TAKE

## How many have been: 2.4 = two, and the third has done a little less than half.
func done(c: float) -> float:
	var n := 0.0
	for k in who.size():
		n += clampf((c - at(k) - walk) / time, 0.0, 1.0)
	return n

## Whose turn it is (-1: nobody's), and how many seconds of the act are over.
func turn(c: float) -> int:
	for k in who.size():
		if c >= at(k) and c < at(k) + walk + time + TAKE:
			return k
	return -1

func now(c: float) -> float:
	var k := turn(c)
	return c - at(k) - walk if k >= 0 else -1.0

func _face(a: Vector2, b: Vector2) -> float:
	return atan2(b.x - a.x, b.y - a.y)

## Puts everybody's beats into the score of the story.
func _write() -> void:
	var line: Array = o["wait"]
	var up: Vector2 = o["at"]
	var to: Vector2 = o["to"]
	var gift: String = o.get("gift", "")
	for k in who.size():
		var r := who[k]
		var list: Array = tale.score.get(r, [])
		var mine: Array = []
		for q in range(mini(k, line.size() - 1), -1, -1):   # up the line, one place for each who goes, one after the other
			var j := k - q
			var t := maxf(start - 6.0, 0.0) if j == 0 else at(j - 1) + 0.7 + 0.35 * q
			var more := {"to": line[q], "a": _face(line[q], to), "look": Vector3(to.x, 0.45, to.y)}
			_bring(more)
			mine.append([t, "hd_queue", more, "row"])
		var act := {"to": up, "a": _face(up, to), "seat": o.get("seat", "")}
		if o.has("lift"):
			act["lift"] = o["lift"]
		if o.has("holds"):
			act["it"] = {"r": o["holds"]}
		_bring(act)
		mine.append([at(k), "hd_act", act, "row"])
		var places: Array = o["off"]
		var off: Vector2 = places[k % places.size()]
		var after := {"to": off, "a": _face(off, to)}
		if o.has("off_lift"):
			after["lift"] = o["off_lift"]
		if gift != "":
			after["it"] = {"r": gift}
		elif o.has("takes"):
			after["it"] = {"r": o["takes"][1]}
		mine.append([at(k) + walk + time + (TAKE if gift != "" else 0.3), "hd_gift" if after.has("it") else str(o.get("rest", "watch")), after, "row"])
		if not list.is_empty() and mine.size() > 0:   # (what the story has for them before and after the row stays)
			var a := float(mine[0][0])
			var b := float(o.get("till", 1e9))
			list = list.filter(func(e: Array) -> bool: return float(e[0]) < a - 0.01 or float(e[0]) >= b)
		list.append_array(mine)
		list.sort_custom(func(e: Array, f: Array) -> bool: return float(e[0]) < float(f[0]))
		tale.score[r] = list

func _bring(more: Dictionary) -> void:
	if o.has("brings"):
		more["it"] = {"r": o["brings"][1]}

func _slot(p: Festival.Part, item: String) -> void:
	if str(p.items.get("r", "")) == item:
		return
	Chars.set_item(p.u.node, "r", item if item != "" else "none")
	p.items["r"] = item if item != "" else "none"

## The point of the hand's way at a second of the act: [point, how much on it, how much it shakes].
func hand(s: float) -> Array:
	var way: Array = o["acts"]
	if s <= float(way[0][0]):
		var w := smoothstep(float(way[0][0]) - 0.7, float(way[0][0]), s)
		return [way[0][1], w, 0.0]
	for q in way.size() - 1:
		var a: Array = way[q]
		var b: Array = way[q + 1]
		if s < float(b[0]):
			var stay := lerpf(float(a[0]), float(b[0]), 0.45)
			var u := smoothstep(stay, float(b[0]), s)
			var at_ := (a[1] as Vector3).lerp(b[1], u) + Vector3(0, 0.035 * sin(PI * u), 0)
			return [at_, 1.0, float(a[2]) * (1.0 - u) if a.size() > 2 else 0.0]
	var e: Array = way[-1]
	var out := float(e[0]) + 0.7
	return [e[1], 1.0 - smoothstep(out, out + 0.6, s), (float(e[2]) if e.size() > 2 else 0.0) * (1.0 - smoothstep(out - 0.3, out, s))]

func _world(p: Vector3) -> Vector3:
	return tale.world(p.x, p.y, p.z)

## Leads hands, eyes and gifts for second c (GuestRow.Visits does it after stage()).
func lead(c: float) -> void:
	var k := turn(c)
	var p: Festival.Part = tale.part(who[k]) if k >= 0 else null
	if p != null:
		for h: String in o.get("hosts", []):
			var q := tale.part(h)
			if q != null:
				Chars.look(q.u.node, p.u.node.position + Vector3(0, 0.36, 0))
	var g := tale.part(str(o.get("giver", "")))
	var gift: String = o.get("gift", "")
	if g != null and k >= 0 and gift != "" and g.anim == "hd_act" and g.mode == Festival.AT:
		_give(c - at(k) - walk - time, p, g, gift)
	elif g != null and g.anim == "hd_act" and g.mode == Festival.AT:
		tale.aim(o["giver"], _world(o["from"]), 0.0)
	if p == null or p.anim != "hd_act" or p.mode != Festival.AT:
		return
	var s := c - at(k) - walk
	var here := smoothstep(0.0, 0.5, maxf(tale.since(who[k], "hd_act"), 0.0))
	if s < time or gift == "":
		var e := hand(s)
		var bow := Anim.hill(s, time - 1.1, time - 0.6, time - 0.3, time) if o.get("greet", false) else 0.0
		tale.aim(who[k], _world(e[0]), float(e[1]) * here * (1.0 - bow), e[2])
		Chars.look(p.u.node, _world(e[0]) if float(e[1]) > 0.3 else tale.world((o["to"] as Vector2).x, 0.42, (o["to"] as Vector2).y))
		if o.has("brings"):
			_slot(p, str(o["brings"][1]) if s < float(o["brings"][0]) else "")
		if o.has("takes"):
			_slot(p, str(o["takes"][1]) if s >= float(o["takes"][0]) else str(o.get("holds", "")))

## From the giver's hand into theirs, over the point between the two.
func _give(s: float, p: Festival.Part, g: Festival.Part, gift: String) -> void:
	var from := _world(o["from"])
	if p == null or p.mode != Festival.AT:
		tale.aim(o["giver"], from, 0.0)
		return
	var h := 0.27 if p.seat == "" else 0.2
	var meet := Staged.between(p.u.node, g.u.node, h)
	var fetch := smoothstep(-1.6, -0.8, s)
	var out := smoothstep(-0.5, PASS - 0.25, s)
	var back := smoothstep(PASS + 0.15, PASS + 0.9, s)
	_slot(g, gift if s > -0.75 and s < PASS else "")
	tale.aim(o["giver"], from.lerp(meet, out), fetch * (1.0 - back))
	Chars.look(g.u.node, p.u.node.position + Vector3(0, 0.38, 0))
	if s >= 0.0:
		_slot(p, gift if s >= PASS else "")
		tale.aim(_role(p), meet, smoothstep(0.1, PASS - 0.2, s) * (1.0 - smoothstep(PASS + 0.1, PASS + 0.8, s)))
		Chars.look(p.u.node, g.u.node.position + Vector3(0, 0.38, 0))

func _role(p: Festival.Part) -> String:
	for r: String in who:
		if tale.part(r) == p:
			return r
	return ""

## A story with rows of guests in it: settles them when its people are known, and leads them after stage().
class Visits extends Staged.Tale:
	var rows: Array[GuestRow] = []
	func play(_c: float, _dt: float) -> void: pass     # what a subclass sets for a second of the story
	func _settle() -> void:
		for r in rows:
			r.settle()
	func jump(c: float) -> void:
		_settle()
		super.jump(c)
	func tick(dt: float) -> void:
		if clock < 0.0 and _ready and delay <= dt:   # (it is about to begin: whoever is not here now is not waited for)
			_settle()
		super.tick(dt)
	func stage(c: float, dt: float) -> void:
		play(c, dt)
		for r in rows:
			r.lead(c)
