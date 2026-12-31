class_name PotehiShow
extends Node3D
## The glove-puppet play of the Hungry Ghost nights (po te hi, 布袋戏), alive: puppets on hands that come up from
## below, walk with little steps, bow, talk, quarrel, dance, fight with tiny weapons, slip and fall, go off and come
## on again. No two evenings are the same: a small die of the show's own (never Luck's) puts each play together from
## episodes, and no episode follows itself. The same score leads everybody else in the scene (Stage, below): the
## puppeteers' hands are under their puppets, drum and gong fall on the steps and the blows, and the people laugh,
## point and clap at what has just happened.
## The first row of seats is left empty, for the spirits the evenings are played for.
##
## Read up in: Roots (National Heritage Board, Singapore), "Hokkien glove puppet theatre (po te hi)"; George Town World
## Heritage Inc. and Ombak Potehi (Penang) on the troupes of Penang; the seventh month's plays before temples and by
## the road. The people of the stage are folk of the old plays, without names; no god is shown and no ghost.

enum { STAND, TALK, LISTEN, BOW, ANGRY, LAUGH, STRIKE, PARRY, GUARD, FALL, SNEAK, SEARCH, SHIVER, DANCE, WIN }
const CAST := PotehiDolls.CAST
const WALK := 0.24
const RUN := 0.62
const BLOW := 0.62          # one exchange of blows, in seconds
const HIT := 0.5            # ...and how far into it the weapons meet
const LAP := 10.0           # draws nothing beyond this many of its own steps a second in Saver

## One puppet and what it is about.
class Doll:
	var id := ""
	var bones: Skeleton3D
	var x := 0.0
	var to := 0.0
	var pace := 0.24
	var up := 0.0           # 0 below the stage .. 1 on it
	var want_up := 0.0
	var turn := 0.0         # 0 looks at the people, + to their right
	var face := 0.0
	var fixed := false      # keeps looking where it looks while it moves
	var g := 0              # what it does, and since when
	var gt := 0.0
	var armed := false
	var vx := 0.0
	var ph := 0.0
	var hop := 0.0          # a leap: what is left of it
	var side := 1.0         # which way it falls
	var hem := 0.0
	var hem_v := 0.0
	var spin := 0.0
	var seed := 0.0
	var a := PackedFloat32Array()   # the pose as shown, see POSE
	var hand := -1          # who holds it: puppeteer * 2 + (0 his left hand, 1 his right)
	func does(what: int) -> void:
		g = what
		gt = 0.0
	func y() -> float:
		return a[0]

enum { P_Y, P_PITCH, P_ROLL, P_LIE, RAISE_L, OUT_L, RAISE_R, OUT_R, H_PITCH, H_YAW, H_ROLL, W_ROT, KICK_L, KICK_R, FAN_OPEN, POSE }

var dolls := {}
var boards := Node3D.new()  # the little stage, in the puppets' own measure: a hand's breadth is 0.1, the wings are at 0.43
var clock := 0.0
var score: Array = []       # [second, puppet, what, value], in order
var hits: Array = []        # [second, 0 drum / 1 gong / 2 clapper, strength], in order
var mood := ""              # what the people feel just now: "" laugh clap point cheer gasp
var mood_t := 0.0
var acts := 0               # episodes left before the bow
var done := 0               # plays played to the end
var told: Array[String] = []   # the episodes so far, for the check
var falls := 0
var blows := 0
var star := 0.0             # where the eye goes
var last := [-9.0, -9.0, -9.0]
var side_drum := 0          # which stick has the next beat
var closing := false
var sound := Callable()     # (name, gain)
var hero := "scholar"
var foe := "general"
var third := "servant"
var _end := 1.2
var _was := ""
var _lag := 0.0
var _r := RandomNumberGenerator.new()
var _target := PackedFloat32Array()   # scratch pose reused for each doll in _live
var _on := {}               # who is on the stage when the score written so far is played: name -> where

func _init(seed_ := 0) -> void:
	_target.resize(POSE)
	_r.seed = hash([seed_, "potehi"])
	boards.position = Vector3(0, PotehiDolls.FLOOR + 0.004, PotehiDolls.PLAY_Z)
	boards.scale = Vector3.ONE * PotehiDolls.BIG
	add_child(boards)
	for id: String in CAST:
		var d := Doll.new()
		d.id = id
		d.seed = CAST.find(id) * 1.7
		d.a.resize(POSE)
		d.bones = PotehiDolls.make(id)
		d.bones.visible = false
		boards.add_child(d.bones)
		dolls[id] = d

# ---------- the plays ----------

func _say(t: float, who: String, what: String, v: Variant = 0) -> void:
	score.append([t, who, what, v, score.size()])

func _beat(t: float, inst: int, much := 1.0) -> void:
	hits.append([t, inst, much])

func _pulse(t0: float, t1: float, gap: float, much := 0.5) -> void:
	var t := t0
	var k := 0
	while t < t1:
		_beat(t, 0, much if k % 4 else minf(1.0, much + 0.25))
		k += 1
		t += gap * (0.5 if k % 8 == 6 or k % 8 == 7 else 1.0)

func _go(t: float, who: String, x: float, pace := WALK) -> float:
	var far := absf(x - float(_on.get(who, x)))
	_say(t, who, "pace", pace)
	_say(t, who, "go", x)
	_on[who] = x
	return t + far / pace

func _enter(t: float, who: String, from: float, x: float, pace := WALK) -> float:
	_say(t, who, "armed", false)
	_say(t, who, "place", from * 0.43)
	_say(t, who, "up", 1.0)
	_on[who] = from * 0.43
	return _go(t + 0.15, who, x, pace) + 0.1

func _leave(t: float, who: String, to: float, pace := WALK) -> float:
	if pace < RUN:
		_say(t, who, "do", STAND)
	var e := _go(t, who, to * 0.43, pace)
	_say(e - 0.1, who, "up", 0.0)
	_on.erase(who)
	return e + 0.25

func _alone(t: float, keep: Array) -> float:
	var e := t
	for who: String in _on.keys():
		if not keep.has(who):
			e = maxf(e, _leave(t, who, 1.0 if float(_on[who]) > 0.0 else -1.0))
	return e

func _need(t: float, who: String, x: float) -> float:
	if _on.has(who):
		return _go(t, who, x) if absf(float(_on[who]) - x) > 0.02 else t
	return _enter(t, who, signf(x) if x != 0.0 else _side(), x)

func _side() -> float:
	return -1.0 if _r.randf() < 0.5 else 1.0

func _feel(t: float, how: String) -> void:
	_say(t, "", "mood", how)

func _compose() -> void:
	var t := clock + 0.2
	score.clear()
	hits.clear()
	if closing:
		t = _bow(t)
		_end = 1e9
		return
	if acts <= 0:
		if not told.is_empty():
			t = _bow(t) + 3.0
			done += 1
		acts = _r.randi_range(4, 6)
		hero = ["scholar", "lady", "general", "scholar"][_r.randi() % 4]
		foe = ["general", "scholar", "tiger"][_r.randi() % 3]
		while foe == hero:
			foe = ["general", "scholar", "tiger"][_r.randi() % 3]
		third = "servant"
		_was = ""
		_beat(t, 1, 1.0)   # the gong calls the people
		_beat(t + 0.9, 1, 0.7)
		_pulse(t + 1.4, t + 2.6, 0.2, 0.5)
		t = _ep_enter(t + 2.2, hero)
	else:
		acts -= 1
		var bag := ["quarrel", "fall", "greet", "tiger", "chase"]
		if hero in ["scholar", "general"] and foe in ["scholar", "general"]:
			bag.append_array(["duel", "duel"])
		if hero == "lady" or _r.randf() < 0.35:
			bag.append("dance")
		var ep: String = bag[_r.randi() % bag.size()]
		while ep == _was or (told.size() > 1 and ep == told[-2]):
			ep = bag[_r.randi() % bag.size()]
		_was = ep
		told.append(ep)
		t = _episode(ep, t)
	_end = t + 0.35
	_order()

func _order() -> void:
	score.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0] or (p[0] == q[0] and p[4] < q[4]))   # (what is said for the same moment keeps its order)
	hits.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])

func _episode(ep: String, t: float) -> float:
	match ep:
		"quarrel": return _ep_quarrel(t, hero, third)
		"fall": return _ep_fall(t, third)
		"greet": return _ep_greet(t, hero, third if foe == "tiger" else foe)
		"tiger": return _ep_tiger(t, third if _r.randf() < 0.7 else hero)
		"chase": return _ep_chase(t, third, foe)
		"duel": return _ep_duel(t, hero, foe)
		"dance": return _ep_dance(t, "lady")
	return t

## This episode now, whatever was going on (for checks and pictures).
func begin(ep: String, a := "", b := "") -> void:
	hero = a if a != "" else hero
	foe = b if b != "" else foe
	score.clear()
	hits.clear()
	_on.clear()
	for d: Doll in dolls.values():
		if d.want_up > 0.0:
			_on[d.id] = d.x
	told.append(ep)
	_was = ep
	_end = _episode(ep, clock + 0.2) + 0.35
	_order()

## On from the wings, a round of the stage, a bow to the empty seats in front, and who he is.
func _ep_enter(t: float, who: String) -> float:
	var s := _side()
	var e := _enter(t, who, s, -s * 0.14)
	_pulse(t, e, 0.36)
	e = _go(e + 0.1, who, 0.0)
	_say(e, who, "face", 0.0)
	_say(e + 0.2, who, "do", BOW)
	_beat(e + 0.55, 1, 0.6)
	_feel(e + 1.7, "clap")
	_say(e + 2.3, who, "do", TALK)
	_pulse(e + 2.4, e + 4.4, 0.72, 0.35)
	_say(e + 4.6, who, "do", STAND)
	return e + 4.8

func _ep_greet(t: float, a: String, b: String) -> float:
	var s := _side()
	t = _alone(t, [a, b])
	var e := maxf(_need(t, a, -s * 0.14), _need(t + 0.5, b, s * 0.14))
	_pulse(t, e, 0.4)
	for w: Array in [[a, s], [b, -s]]:
		_say(e, w[0], "face", w[1])
		_say(e + 0.25, w[0], "do", BOW)
	_beat(e + 0.6, 1, 0.6)
	_beat(e + 1.6, 1, 0.5)
	e += 2.4
	for k in _r.randi_range(2, 4):
		var me := a if k % 2 == 0 else b
		var n := _r.randf_range(1.3, 2.3)
		_say(e, me, "do", TALK)
		_say(e, b if me == a else a, "do", LISTEN)
		_pulse(e, e + n - 0.2, 0.6, 0.35)
		e += n
	if _r.randf() < 0.6:
		_say(e, a, "do", LAUGH)
		_say(e + 0.15, b, "do", LAUGH)
		_feel(e + 0.4, "laugh")
		e += 1.7
	return e

func _ep_quarrel(t: float, a: String, b: String) -> float:
	var s := _side()
	t = _alone(t, [a, b])
	var e := maxf(_need(t, a, -s * 0.17), _need(t + 0.3, b, s * 0.17))
	_say(e, a, "face", s)
	_say(e, b, "face", -s)
	_pulse(t, e, 0.4)
	var gap := 0.17
	for k in _r.randi_range(4, 7):
		var me := a if k % 2 == 0 else b
		var you := b if k % 2 == 0 else a
		var n := _r.randf_range(0.75, 1.5)
		gap = maxf(0.095, gap - 0.016)
		_say(e, me, "keep", true)
		_say(e, me, "do", ANGRY)
		_say(e, you, "do", LISTEN if _r.randf() < 0.6 else SHIVER)
		_go(e, me, (-s if me == a else s) * gap)
		_beat(e + 0.1, 2, 0.8)
		_pulse(e + 0.35, e + n - 0.1, 0.24, 0.5)
		e += n
	_say(e, a, "do", ANGRY)
	_say(e, b, "do", ANGRY)
	_pulse(e, e + 1.3, 0.16, 0.7)
	_feel(e + 0.5, "laugh")
	e += 1.4
	_beat(e, 1, 0.9)
	# in a huff: back to back, arms down, and a look over the shoulder
	_say(e, a, "do", STAND)
	_say(e, b, "do", STAND)
	_say(e, a, "face", -s)
	_say(e, b, "face", s)
	_say(e + 1.1, a if _r.randf() < 0.5 else b, "do", SEARCH)
	_say(e + 2.2, a, "keep", false)
	_say(e + 2.2, b, "keep", false)
	return e + 2.3

## A bout with the little weapons, blow for blow, until one of them sits down; and a bow to each other after it.
func _ep_duel(t: float, a: String, b: String) -> float:
	var s := _side()
	t = _alone(t, [a, b])
	var e := maxf(_need(t, a, -s * 0.2), _need(t + 0.2, b, s * 0.2))
	_pulse(t, e, 0.3, 0.6)
	for w: Array in [[a, s], [b, -s]]:
		_say(e, w[0], "face", w[1])
		_say(e, w[0], "keep", true)
		_say(e + 0.2, w[0], "armed", true)
		_say(e + 0.2, w[0], "do", GUARD)
	_beat(e + 0.2, 1, 1.0)
	_feel(e + 0.3, "point")
	e += 1.2
	var mid := 0.0
	var n := _r.randi_range(6, 11)
	for k in n:
		if k > 0 and k % 4 == 0:   # they leap past each other and turn
			s = -s
			_say(e, a, "hop", 1.0)
			_say(e + 0.12, b, "hop", 0.75)
			_go(e, a, mid - s * 0.17, 0.7)
			_go(e, b, mid + s * 0.17, 0.7)
			_say(e + 0.2, a, "face", s)
			_say(e + 0.2, b, "face", -s)
			_beat(e + 0.45, 1, 0.7)
			_pulse(e, e + 0.6, 0.12, 0.6)
			e += 0.75
		var hit := a if (k + int(_r.randf() < 0.25)) % 2 == 0 else b
		var other := b if hit == a else a
		mid = clampf(mid + (s if hit == a else -s) * 0.025, -0.12, 0.12)
		_go(e, a, mid - s * 0.135, 0.5)
		_go(e, b, mid + s * 0.135, 0.5)
		_say(e, hit, "do", STRIKE)
		_say(e, other, "do", PARRY)
		_say(e + BLOW * HIT, "", "blow")
		_beat(e + BLOW * HIT, 2, 1.0)
		_beat(e + BLOW * 0.08, 0, 0.6)
		_beat(e + BLOW * 0.78, 0, 0.4)
		e += BLOW * (1.0 if _r.randf() < 0.7 else 1.35)
	var won := a if _r.randf() < 0.5 else b
	var lost := b if won == a else a
	var ls := s if lost == b else -s
	_say(e, won, "do", STRIKE)
	_say(e, lost, "do", PARRY)
	_say(e + BLOW * HIT, "", "blow")
	_beat(e + BLOW * HIT, 2, 1.0)
	_say(e + BLOW * HIT + 0.06, lost, "side", ls)
	_say(e + BLOW * HIT + 0.06, lost, "do", FALL)
	_say(e + BLOW * HIT + 0.06, lost, "armed", false)
	_beat(e + BLOW * HIT + 0.34, 1, 1.0)
	_feel(e + BLOW * HIT + 0.5, "cheer")
	_say(e + BLOW + 0.3, won, "do", WIN)
	_pulse(e + 1.1, e + 2.2, 0.14, 0.7)
	e += 3.6
	_say(e, won, "armed", false)
	for w: String in [a, b]:
		_say(e, w, "do", STAND)
		_say(e + 0.3, w, "do", BOW)
		_say(e + 0.3, w, "keep", false)
	_beat(e + 0.7, 1, 0.5)
	_feel(e + 1.2, "clap")
	return e + 2.4

## The tiger behind him, whom everybody sees but he.
func _ep_tiger(t: float, who: String) -> float:
	var s := _side()
	t = _alone(t, [who])
	var e := _need(t, who, 0.0)
	_say(e, who, "face", s * 0.7)
	_say(e, who, "do", SEARCH)
	for k in _r.randi_range(2, 3):
		_say(e + 0.3, "tiger", "armed", false)
		_say(e + 0.3, "tiger", "place", -s * 0.36)
		_say(e + 0.3, "tiger", "face", s)
		_say(e + 0.3, "tiger", "keep", true)
		_say(e + 0.3, "tiger", "do", SNEAK)
		_say(e + 0.35, "tiger", "up", 1.0)
		_on["tiger"] = -s * 0.36
		_feel(e + 0.9, "point")
		_go(e + 0.9, "tiger", -s * 0.15, 0.14)
		_pulse(e + 0.6, e + 2.4, 0.44, 0.3)
		e += 2.6
		_say(e, who, "face", -s * 0.8)   # he turns: nobody there
		_say(e - 0.12, "tiger", "up", 0.0)
		_beat(e, 2, 0.7)
		_say(e + 0.1, who, "do", STAND)
		_feel(e + 0.4, "laugh")
		e += 1.2
		s = -s
		_say(e, who, "do", SEARCH)
	_say(e + 0.2, "tiger", "place", -s * 0.17)
	_say(e + 0.2, "tiger", "face", s)
	_say(e + 0.2, "tiger", "do", STAND)
	_say(e + 0.25, "tiger", "up", 1.0)
	_on["tiger"] = -s * 0.17
	_say(e + 1.1, who, "face", -s)
	e += 1.5   # face to face
	_say(e, who, "do", SHIVER)
	_say(e, who, "hop", 1.0)
	_say(e, "tiger", "do", SHIVER)
	_say(e + 0.05, "tiger", "hop", 0.8)
	_beat(e, 1, 1.0)
	_feel(e + 0.1, "laugh")
	_pulse(e + 0.2, e + 1.2, 0.13, 0.7)
	e += 1.2
	_say(e, "tiger", "keep", false)
	return _run(e, who, "tiger", s)

func _ep_chase(t: float, who: String, after: String) -> float:
	var s := _side()
	t = _alone(t, [who, after])
	var e := maxf(_need(t, who, s * 0.08), _need(t + 0.4, after, -s * 0.2))
	_say(e, who, "face", -s)
	_say(e, after, "face", s)
	if after != "tiger":
		_say(e + 0.1, after, "armed", true)
	_say(e + 0.1, after, "do", ANGRY)
	_say(e + 0.5, who, "do", SHIVER)
	_pulse(e, e + 1.2, 0.2, 0.6)
	return _run(e + 1.3, who, after, s)

## Round and round: off at one side and on again at the other, until the runner turns the tables.
func _run(e: float, who: String, after: String, s: float) -> float:
	for w: String in [who, after]:
		_say(e, w, "do", SHIVER)
	var t0 := e
	for k in _r.randi_range(2, 3):
		var a := _leave(e, who, s, RUN)
		_leave(e + 0.32, after, s, RUN)
		_enter(a + 0.5, who, -s, s * 0.2, RUN)
		_say(a + 0.5, who, "do", SHIVER)
		_enter(a + 0.95, after, -s, -s * 0.1, RUN)
		_say(a + 0.95, after, "do", SHIVER)
		e = a + 1.75
	_pulse(t0, e, 0.13, 0.75)
	_feel(t0 + 1.0, "laugh")
	if _r.randf() < 0.55:   # ...slips
		var f := after if _r.randf() < 0.6 else who
		_say(e, f, "side", s)
		_say(e, f, "do", FALL)
		_beat(e + 0.28, 1, 1.0)
		_feel(e + 0.4, "laugh")
		_say(e, who if f == after else after, "do", LAUGH)
		_say(e, who if f == after else after, "face", -s if f == after else s)
		e += 3.0
	_say(e, after, "armed", false)
	return _leave(e, after, -s, WALK * 1.5)

## He comes along with his nose in the air, slips, lies there with his legs going, gets up and looks who has seen it.
func _ep_fall(t: float, who: String) -> float:
	var s := _side()
	t = _alone(t, [who])
	var e := _need(t, who, -s * 0.22)
	_say(e, who, "do", TALK)
	e = _go(e + 0.9, who, s * 0.12, WALK * 0.9)
	_pulse(t, e, 0.38)
	_say(e, who, "side", -s)
	_say(e, who, "do", FALL)
	_beat(e + 0.28, 1, 1.0)
	_beat(e + 0.3, 2, 1.0)
	_feel(e + 0.4, "laugh")
	_pulse(e + 0.7, e + 1.9, 0.15, 0.6)
	e += 3.0
	_say(e, who, "face", 0.0)
	_say(e, who, "do", SEARCH)
	_say(e + 2.0, who, "do", BOW)
	_feel(e + 2.6, "clap")
	_beat(e + 2.5, 1, 0.5)
	return e + 4.0

func _ep_dance(t: float, who: String) -> float:
	t = _alone(t, [who])
	var e := _need(t, who, -0.18)
	_say(e, who, "armed", true)
	_say(e, who, "do", DANCE)
	_say(e, who, "keep", true)
	_say(e, who, "face", 0.0)
	var t0 := e
	for k in _r.randi_range(3, 5):
		var x: float = [0.2, -0.2][k % 2] * _r.randf_range(0.6, 1.0)
		_say(e, who, "face", signf(x) * 0.4)
		e = _go(e, who, x, 0.17) + 0.15
		_say(e - 0.3, who, "spin", signf(x))
		_beat(e, 1, 0.45)
		e += 0.5
	_pulse(t0, e, 0.32, 0.45)
	_go(e, who, 0.0)
	_say(e + 0.9, who, "do", BOW)
	_say(e + 0.9, who, "face", 0.0)
	_say(e + 1.2, who, "keep", false)
	_feel(e + 1.6, "clap")
	_say(e + 3.0, who, "armed", false)
	return e + 3.1

## All of them in a row, two bows, and down.
func _bow(t: float) -> float:
	var l: Array = [hero, third, foe]
	if l[2] == l[0]:
		l.pop_back()
	var e := t
	for w: String in l:
		_say(t, w, "do", STAND)
		_say(t, w, "armed", false)
		_say(t, w, "keep", false)
	for k in l.size():
		e = maxf(e, _need(t + k * 0.35, l[k], -0.2 + k * 0.2))
	for w: String in l:
		_say(e + 0.1, w, "face", 0.0)
		_say(e + 0.4, w, "do", BOW)
	_beat(e + 0.8, 1, 0.9)
	_beat(e + 1.8, 1, 0.9)
	_pulse(e + 2.0, e + 3.6, 0.14, 0.6)
	_feel(e + 0.8, "cheer")
	_feel(e + 2.4, "clap")
	for k in l.size():
		_say(e + 3.0 + k * 0.25, l[k], "up", 0.0)
	_on.clear()
	return e + 4.0

# ---------- what happens ----------

func tick(dt: float) -> void:
	dt = minf(dt, 0.1)
	clock += dt
	if mood_t > 0.0:
		mood_t -= dt
		if mood_t <= 0.0:
			mood = ""
	while not score.is_empty() and float(score[0][0]) <= clock:
		_happen(score.pop_front())
	while not hits.is_empty() and float(hits[0][0]) <= clock:
		var h: Array = hits.pop_front()
		last[h[1]] = clock
		if h[1] == 0:
			side_drum = 1 - side_drum
		if sound.is_valid():
			sound.call(["hand_drum", "gong_small", "clapper"][h[1]], float(h[2]) * [0.4, 0.5, 0.45][h[1]])
	if clock >= _end and score.is_empty():
		_compose()
	_lag += dt
	var draw := not Prefs.low or _lag >= 1.0 / LAP
	var sx := 0.0
	var sw := 0.0
	for id: String in dolls:
		var d: Doll = dolls[id]
		_live(d, dt)
		if d.up > 0.5:
			var w := 3.0 if d.g in [TALK, ANGRY, FALL, STRIKE, SNEAK, DANCE, WIN] else 1.0
			sx += d.x * w
			sw += w
		if draw and not Agents.HEADLESS:
			_show(d)
	if draw:
		_lag = 0.0
	star = lerpf(star, sx / sw if sw > 0.0 else 0.0, minf(1.0, dt * 4.0))

func _happen(e: Array) -> void:
	if e[1] == "":
		if e[2] == "mood":
			mood = e[3]
			mood_t = {"laugh": 2.6, "clap": 2.2, "cheer": 2.4, "point": 2.0}.get(mood, 1.5)
		elif e[2] == "blow":
			blows += 1
		return
	var d: Doll = dolls[e[1]]
	match e[2]:
		"place":
			d.x = e[3]
			d.to = d.x
			d.turn = 0.0
			d.fixed = false
			d.face = 0.0
			d.does(STAND)
		"up": d.want_up = e[3]
		"pace": d.pace = e[3]
		"go": d.to = e[3]
		"face": d.face = e[3]
		"keep": d.fixed = e[3]
		"armed": d.armed = e[3]
		"side": d.side = e[3]
		"hop": d.hop = e[3]
		"spin": d.spin += TAU * float(e[3])
		"do":
			d.does(e[3])
			falls += int(e[3] == FALL)

## How it moves and what its limbs do, from what it is about.
func _live(d: Doll, dt: float) -> void:
	d.gt += dt
	d.up = move_toward(d.up, d.want_up, dt * 2.6)
	var gap := d.to - d.x
	var v := clampf(gap * 9.0, -d.pace, d.pace) if absf(gap) > 0.002 else 0.0
	d.vx = lerpf(d.vx, v, minf(1.0, dt * 14.0))
	d.x += d.vx * dt
	var going := clampf(absf(d.vx) / 0.12, 0.0, 1.0)
	d.ph += dt * (3.0 + absf(d.vx) * 15.0) * going
	var look := d.face * 1.0
	if not d.fixed and going > 0.4:
		look = signf(d.vx) * 1.05
	look = maxf(look, -0.62)   # (those before it see them from their right: never wholly from behind)
	var was := d.turn
	d.turn = lerpf(d.turn, look, minf(1.0, dt * 9.0))
	if d.spin != 0.0:
		d.spin = move_toward(d.spin, 0.0, dt * 8.5)
	# the robe swings after it
	var pull := clampf(-d.vx * 1.5 - (d.turn - was) / maxf(dt, 0.001) * 0.05, -0.8, 0.8)
	d.hem_v += ((pull - d.hem) * 130.0 - d.hem_v * 9.0) * dt
	d.hem = clampf(d.hem + d.hem_v * dt, -0.8, 0.8)
	d.hop = maxf(0.0, d.hop - dt * 2.4)
	var t := clock + d.seed
	var g := d.gt
	var step := sin(d.ph * PI)
	var q := _target
	q[P_Y] = absf(step) * 0.016 * going
	q[P_PITCH] = sin(t * 1.3) * 0.03 + 0.1 * going
	q[P_ROLL] = step * 0.09 * going
	q[P_LIE] = 0.0
	q[RAISE_L] = 0.4 + step * 0.4 * going + sin(t * 1.1) * 0.06
	q[OUT_L] = 0.24
	q[RAISE_R] = 0.4 - step * 0.4 * going + sin(t * 1.24) * 0.06
	q[OUT_R] = 0.24
	q[H_PITCH] = sin(t * 1.7) * 0.05
	q[H_YAW] = sin(t * 0.7) * 0.18
	q[H_ROLL] = sin(t * 0.9) * 0.05
	q[W_ROT] = 0.0
	q[KICK_L] = maxf(0.0, step) * 0.9 * going
	q[KICK_R] = maxf(0.0, -step) * 0.9 * going
	q[FAN_OPEN] = 0.0
	var quick := 15.0
	match d.g:
		TALK:
			var e := 0.55 + 0.45 * sin(g * 2.3 + d.seed)
			q[RAISE_R] = 1.15 + sin(g * 6.4) * 0.5 * e
			q[OUT_R] = 0.35 + 0.25 * e
			q[RAISE_L] = 0.75 + sin(g * 3.1 + 1.0) * 0.45
			q[H_PITCH] = sin(g * 8.6) * 0.13 * e
			q[H_ROLL] = sin(g * 2.9) * 0.14
			q[P_PITCH] = 0.08 + sin(g * 3.2) * 0.07
		LISTEN:
			q[H_ROLL] = 0.17
			q[H_PITCH] = Anim.bump(fposmod(g, 1.5), 0.6, 0.95) * 0.35
			q[RAISE_L] = 0.9
			q[RAISE_R] = 0.9
			q[OUT_L] = -0.35
			q[OUT_R] = -0.35
		BOW:
			var k := pow(sin(clampf(g / 0.95, 0.0, 1.0) * PI), 2.0) + (pow(sin(clampf((g - 1.05) / 0.95, 0.0, 1.0) * PI), 2.0) if g > 1.05 else 0.0)
			q[P_PITCH] = 0.05 + k * 0.85
			q[H_PITCH] = k * 0.35
			q[RAISE_L] = 1.35
			q[RAISE_R] = 1.35
			q[OUT_L] = -0.5
			q[OUT_R] = -0.5
		ANGRY:
			q[P_ROLL] = sin(g * 19.0) * 0.06
			q[P_Y] += absf(sin(g * 8.5)) * 0.022
			q[P_PITCH] = 0.17 + sin(g * 8.5) * 0.08
			q[RAISE_R] = 1.6 + sin(g * 11.0) * 0.32
			q[RAISE_L] = 2.45 + sin(g * 13.0) * 0.3
			q[H_PITCH] = sin(g * 17.0) * 0.1
			q[KICK_L] = maxf(0.0, sin(g * 8.5)) * 0.7
		LAUGH:
			q[P_PITCH] = -0.2 + sin(g * 12.0) * 0.06
			q[P_Y] += absf(sin(g * 12.0)) * 0.014
			q[RAISE_L] = 1.0
			q[RAISE_R] = 1.0
			q[OUT_L] = -0.45
			q[OUT_R] = -0.45
			q[H_PITCH] = -0.28 + sin(g * 12.0) * 0.08
		STRIKE:
			var c := g / BLOW
			var wind := Anim.hill(c, 0.0, 0.26, 0.3, HIT)
			var cut := Anim.hill(c, 0.32, HIT, 0.66, 1.0)
			q[RAISE_R] = 1.2 + wind * 1.5 + cut * 0.12
			q[W_ROT] = wind * 0.9 - cut * 0.75
			q[P_PITCH] = -wind * 0.2 + cut * 0.3
			q[P_Y] += Anim.bump(c, 0.2, 0.55) * 0.03
			q[RAISE_L] = 0.8 + wind * 0.8
			q[OUT_L] = 0.7
			q[KICK_R] = cut * 0.8
			quick = 30.0
		PARRY:
			var c := g / BLOW
			var meet := Anim.hill(c, 0.2, HIT - 0.04, 0.6, 0.95)
			q[RAISE_R] = 1.15 + meet * 0.35
			q[W_ROT] = -0.15 - meet * 0.35
			q[P_PITCH] = 0.06 - Anim.hill(c, HIT, 0.62, 0.7, 1.0) * 0.34
			q[P_ROLL] = Anim.bump(c, HIT, 0.9) * 0.1
			q[RAISE_L] = 1.1
			q[OUT_L] = 0.8
			quick = 30.0
		GUARD:
			q[RAISE_R] = 1.3 + sin(g * 3.0) * 0.12
			q[W_ROT] = -0.3 + sin(g * 2.3) * 0.2
			q[RAISE_L] = 1.7
			q[OUT_L] = 0.5
			q[P_Y] += absf(sin(g * 5.0)) * 0.008
		FALL:
			var down := smoothstep(0.0, 0.26, g) * (1.0 - smoothstep(2.05, 2.75, g))
			var bounce := Anim.bump(g, 0.28, 0.46) * 0.16
			q[P_LIE] = (down - bounce) * 1.42
			q[P_Y] = Anim.bump(g, 0.0, 0.24) * 0.05 - down * 0.03
			q[RAISE_L] = 0.4 + down * (2.2 + sin(g * 13.0) * 0.45)
			q[RAISE_R] = 0.4 + down * (2.2 - sin(g * 13.0) * 0.45)
			q[OUT_L] = 0.8 * down
			q[OUT_R] = 0.8 * down
			var kick := down * (1.0 - smoothstep(1.6, 2.0, g))
			q[KICK_L] = (0.6 + sin(g * 15.0) * 0.9) * kick
			q[KICK_R] = (0.6 - sin(g * 15.0) * 0.9) * kick
			q[H_ROLL] = sin(g * 7.0) * 0.15 * down
			q[H_PITCH] = -Anim.hill(g, 2.7, 2.8, 2.9, 3.0) * 0.2
			quick = 24.0
		SNEAK:
			q[P_Y] -= 0.055 - absf(sin(g * 3.2)) * 0.018
			q[P_PITCH] = 0.32
			q[RAISE_L] = 1.55 + sin(g * 3.2) * 0.35
			q[RAISE_R] = 1.55 - sin(g * 3.2) * 0.35
			q[H_PITCH] = -0.3
			q[H_YAW] = sin(g * 1.9) * 0.5
		SEARCH:
			q[RAISE_R] = 2.25
			q[OUT_R] = -0.35
			q[H_YAW] = sin(g * 1.9) * 0.85
			q[P_PITCH] = 0.12
			q[P_ROLL] = sin(g * 1.9) * 0.1
		SHIVER:
			q[P_ROLL] += sin(g * 27.0) * 0.045
			q[RAISE_L] = 2.0 + sin(g * 23.0) * 0.12
			q[RAISE_R] = 2.0 + sin(g * 21.0) * 0.12
			q[OUT_L] = 0.4
			q[OUT_R] = 0.4
			q[H_ROLL] = sin(g * 25.0) * 0.05
		DANCE:
			q[RAISE_R] = 1.75 + sin(g * 2.5) * 0.75
			q[OUT_R] = 0.55 + cos(g * 2.5) * 0.35
			q[RAISE_L] = 1.3 - sin(g * 2.5) * 0.85
			q[OUT_L] = 0.7 - cos(g * 2.5) * 0.3
			# Lead the wrist with the gaze, gather the fan in the turn, then unfurl it.
			var flourish := smoothstep(-0.85, 0.35, sin(g * 2.5 - 0.6))
			var gather := Anim.hill(absf(d.spin) / TAU, 0.0, 0.28, 0.7, 1.0)
			q[FAN_OPEN] = smoothstep(0.0, 0.42, g) * lerpf(0.26, 1.0, flourish) * (1.0 - gather)
			q[W_ROT] = sin(g * 5.0 - 0.45) * 0.25 + sin(g * 9.0) * 0.1
			q[H_YAW] = -sin(g * 2.5 + 0.48) * 0.32
			q[H_PITCH] = 0.08 - sin(g * 2.5 + 0.32) * 0.18
			q[P_ROLL] = sin(g * 1.25) * 0.15
			q[H_ROLL] = -sin(g * 1.25) * 0.2
			q[P_Y] += absf(sin(g * 2.5)) * 0.01
		WIN:
			q[RAISE_R] = 2.75 + sin(g * 5.0) * 0.12
			q[W_ROT] = 0.5
			q[RAISE_L] = 1.9
			q[OUT_L] = 0.8
			q[P_Y] += absf(sin(g * 5.0)) * 0.026
			q[H_PITCH] = -0.18
	if d.hop > 0.0:
		q[P_Y] += sin((1.0 - d.hop) * PI) * 0.11
	var rise := d.up * d.up * (3.0 - 2.0 * d.up)
	var k := 1.0 - exp(-dt * quick)
	for j in POSE:
		d.a[j] = lerpf(d.a[j], q[j], k)
	d.bones.position.x = d.x
	d.bones.position.y = (rise - 1.0) * 0.4
	d.bones.visible = d.up > 0.03

func _show(d: Doll) -> void:
	if not d.bones.visible:
		return
	var a := d.a
	var s := d.bones
	var turn := absf(d.spin) / TAU
	var yaw := Quaternion(Vector3.UP, d.turn + signf(d.spin) * TAU * smoothstep(0.0, 1.0, turn))
	var body := Quaternion(Vector3.BACK, a[P_LIE] * -d.side) * yaw * Quaternion.from_euler(Vector3(a[P_PITCH], 0, a[P_ROLL]))
	s.set_bone_pose_rotation(PotehiDolls.BODY, body)
	s.set_bone_pose_position(PotehiDolls.BODY, (PotehiDolls.AT[0] as Vector3) + Vector3(0, a[P_Y], 0))
	s.set_bone_pose_rotation(PotehiDolls.HEAD, Quaternion.from_euler(Vector3(a[H_PITCH], a[H_YAW], a[H_ROLL])))
	var left := Quaternion(Vector3.RIGHT, -a[RAISE_L]) * Quaternion(Vector3.BACK, a[OUT_L])
	var right := Quaternion(Vector3.RIGHT, -a[RAISE_R]) * Quaternion(Vector3.BACK, -a[OUT_R])
	s.set_bone_pose_rotation(PotehiDolls.ARM_L, left)
	s.set_bone_pose_rotation(PotehiDolls.ARM_R, right)
	s.set_bone_pose_rotation(PotehiDolls.HEM, yaw.inverse() * Quaternion(Vector3.BACK, d.hem) * yaw)
	var full := 1.0 + Anim.hill(turn, 0.0, 0.33, 0.5, 1.0) * 0.45 + absf(d.hem) * 0.15
	s.set_bone_pose_scale(PotehiDolls.HEM, Vector3(full, 1, full))
	s.set_bone_pose_rotation(PotehiDolls.FOOT_L, Quaternion(Vector3.RIGHT, -a[KICK_L]))
	s.set_bone_pose_rotation(PotehiDolls.FOOT_R, Quaternion(Vector3.RIGHT, -a[KICK_R]))
	s.set_bone_pose_rotation(PotehiDolls.HELD, Quaternion(Vector3.RIGHT, -a[W_ROT]))
	s.set_bone_pose_scale(PotehiDolls.HELD, Vector3.ONE if d.armed else Vector3.ONE * 0.001)

	if d.id == "lady":
		# The white silk falls from the cuff even when the hand is lifted above the head.
		for i in 2:
			var down := (body * (left if i == 0 else right)).inverse() * Vector3.DOWN
			var hanging := Quaternion.IDENTITY.slerp(Quaternion(Vector3.DOWN, down), 0.76)
			s.set_bone_pose_rotation(PotehiDolls.BONES + PotehiDolls.FAN_RIBS + i, hanging)
		if not d.armed:
			return
		var close := 0.89 * (1.0 - a[FAN_OPEN])
		for k in PotehiDolls.FAN_RIBS:
			s.set_bone_pose_rotation(PotehiDolls.BONES + k, Quaternion(PotehiDolls.FAN_FRAME.z, PotehiDolls.rib_angle(k) * close))
	elif d.id == "tiger":
		var flick := sin(clock * 3.0 + d.ph * 0.6) * 0.48 + 0.14 * sin(clock * 7.0)
		s.set_bone_pose_rotation(PotehiDolls.BONES, Quaternion(Vector3.UP, flick))

## For whoever beats time: how far the arm is raised for the next stroke, how fresh the last one is, which hand.
func lead(inst: int) -> Vector3:
	var next := 9.0
	for h: Array in hits:
		if h[1] == inst:
			next = float(h[0]) - clock
			break
	var lift := smoothstep(0.0, 0.08, next) * (1.0 - smoothstep(0.16, 0.4, next))
	var on := maxf(1.0 - smoothstep(0.0, 0.05, next), 1.0 - smoothstep(0.02, 0.12, clock - float(last[inst])))
	return Vector3(lift, on, side_drum)

# ---------- everybody else in it ----------

const BOOTH := Vector2(1.5, 0.62)        # in the coordinates of the venue
const SEATS := 5

## The scene: the booth, those behind it, those beside it, and those before it.
class Stage extends FestActs.Scene:
	var show: PotehiShow
	var lamp: OmniLight3D
	var _feel := ""
	var _react := {}            # part -> [seconds until, what, seconds of it]
	var _swept: Array[Vector2i] = []
	func start(snap: bool) -> void:
		var at := v.at(BOOTH.x, BOOTH.y)
		mid = Vector3(v.at(1.5, 1.35).x, 0, v.at(1.5, 1.35).y)
		show = PotehiShow.new(f.g.day * 131 + int(v.o.x) * 7 + int(v.o.y))
		show.position = Vector3(at.x, f.g.terrain.walk_y(at.x, at.y), at.y)
		show.rotation.y = v.rot
		show.sound = func(n: String, gain: float) -> void: f.sound(n, mid, gain)
		f.add_child(show)
		props.append(show)
		_swept = PotehiShow.sweep(f.g, [v.at(0.8, 0.4), v.at(1.5, 0.4), v.at(2.2, 0.4), v.at(0.8, 1.0), v.at(1.5, 1.0), v.at(2.2, 1.0), v.at(0.5, 2.4), v.at(1.5, 2.4), v.at(2.5, 2.4)])
		super.start(snap)
		if not Prefs.low and not Agents.HEADLESS:
			lamp = OmniLight3D.new()
			lamp.shadow_enabled = false
			lamp.omni_attenuation = 1.0
			lamp.light_color = Color(1.0, 0.72, 0.4)
			lamp.omni_range = 1.7
			lamp.light_energy = 0.0
			lamp.position = Vector3(0, 0.98, 0.52)
			show.add_child(lamp)
	func _fill() -> void:
		JossFire.ours(f, v, todo.filter(func(k: Dictionary) -> bool: return k["anim"] in ["ph_hands", "ph_drum", "ph_gong"]))   # (anybody may watch)
		super._fill()
		JossFire.ours_no_more(todo)
	func closing() -> void:
		PotehiShow.regrow(f.g, _swept)
	func _seat(p: Festival.Part, k: Dictionary) -> void:
		super._seat(p, k)
		if k["anim"] == "ph_hands" and not p.u.path.is_empty():   # in at the open side, not through the front
			var s := -1.0 if float(k["x"]) < BOOTH.x else 1.0
			p.u.path.insert(p.u.path.size() - 1, v.at(BOOTH.x + s * 0.98, BOOTH.y + 0.3))
			p.u.path.insert(p.u.path.size() - 1, v.at(BOOTH.x + s * 0.98, BOOTH.y + PotehiDolls.PIT_Z))
	func tick(dt: float) -> void:
		super.tick(dt)
		if show == null or not is_instance_valid(show):
			return
		show.tick(dt)
		if lamp != null:
			lamp.light_energy = f.g.sky.night * 1.15 * (0.94 + 0.06 * sin(t * 9.0) + 0.04 * sin(t * 23.0))
		_hands(dt)
		if show.mood != _feel:
			_feel = show.mood
			if _feel == "laugh":
				f.sound("laugh", mid, 0.5)
			elif _feel in ["clap", "cheer"]:
				f.sound("clap", mid, 0.5)
			if _feel != "":
				_stir()
		var eye := show.to_global(Vector3(show.star * PotehiDolls.BIG, 0.76, PotehiDolls.PLAY_Z))
		var wet := f.g.sky.rain_strength > 0.15
		for p in parts:
			if p.mode != Festival.AT or not is_instance_valid(p.u.node):
				continue
			var a: String = p.anim
			if a in ["ph_drum", "ph_gong"]:
				if not Agents.HEADLESS:
					Chars.set_cue(p.u.node, show.lead(0 if a == "ph_drum" else 1))
				continue
			if a == "ph_hands":
				continue
			if not Agents.HEADLESS:
				Chars.look(p.u.node, eye)
			var rest := "ph_shade" if wet and p.seat != "" and p.u.serial % 2 == 0 else "ph_watch"
			if _react.has(p):
				var e: Array = _react[p]
				e[0] -= dt
				if e[0] <= 0.0:
					e[2] -= dt
					p.anim = e[1] if rest != "ph_shade" else rest
					if e[2] <= 0.0:
						_react.erase(p)
						p.anim = rest
			else:
				p.anim = rest
	## One after another, not all in the same breath; and not all of them.
	func _stir() -> void:
		for q in parts.size():
			var p := parts[q]
			if p.anim in ["ph_hands", "ph_drum", "ph_gong"] or p.mode != Festival.AT:
				continue
			var h := fposmod(sin(q * 12.9 + show.clock) * 437.5, 1.0)
			if h < 0.82 or _feel == "cheer":
				var how: String = _feel
				if _feel == "point" and h < 0.4:
					continue
				if _feel == "cheer" and p.u.node != null and h < 0.55:
					how = "clap"
				_react[p] = [h * 0.7, how, show.mood_t - 0.3 + h * 0.5]
	## Each puppet that is up is on somebody's hand: the hand is under its robe and goes where it goes.
	func _hands(dt: float) -> void:
		var big := PotehiDolls.BIG
		var men: Array[Festival.Part] = []
		for p in parts:
			if p.anim == "ph_hands":
				men.append(p)
		for d: Doll in show.dolls.values():
			if d.up <= 0.0 and d.want_up <= 0.0:
				d.hand = -1
			elif d.hand < 0 or d.hand / 2 >= men.size():
				var best := 9.0
				d.hand = -1
				for n in men.size() * 2:
					var taken := false
					for o: Doll in show.dolls.values():
						taken = taken or (o != d and o.hand == n)
					if taken:
						continue
					var w := _home(n / 2, men.size()) + (0.07 if n % 2 == 0 else -0.07)
					if absf(w - d.x * big) < best:
						best = absf(w - d.x * big)
						d.hand = n
		for n in men.size():
			var p := men[n]
			var on: Array[Doll] = [null, null]
			var to := 0.0
			var c := 0
			for d: Doll in show.dolls.values():
				if d.hand >= 0 and d.hand / 2 == n:
					on[d.hand % 2] = d
					to += d.x * big - (0.05 if d.hand % 2 == 0 else -0.05)
					c += 1
			if p.mode != Festival.AT:
				continue
			var home := _home(n, men.size())
			var x := float(p.u.node.get_meta(&"ph_x", home))
			var want := clampf(to / c, -0.46, 0.46) if c > 0 else home
			if men.size() > 1 and on[0] == null and on[1] == null:   # out of the other's way
				want = home * 1.5
			var was := x
			x = move_toward(x, want, dt * 0.62)
			p.u.node.set_meta(&"ph_x", x)
			p.goal = v.at(BOOTH.x + x, BOOTH.y + PotehiDolls.PIT_Z)
			p.u.pos = p.goal
			if Agents.HEADLESS:
				continue
			var r: Anim.Rig = p.u.node.get_meta(&"rig")
			var yl := PotehiDolls.FLOOR + (on[0].bones.position.y + 0.03 + on[0].y()) * big if on[0] != null else 0.0
			var yr := PotehiDolls.FLOOR + (on[1].bones.position.y + 0.03 + on[1].y()) * big if on[1] != null else 0.0
			r.cue = Vector3(on[0].x * big - x if on[0] != null else 9.0, on[1].x * big - x if on[1] != null else 9.0, clampf((x - was) / maxf(dt, 0.001), -1.0, 1.0))
			r.cue2 = Vector3(yl - PotehiDolls.PLANK, yr - PotehiDolls.PLANK, PotehiDolls.PLAY_Z - PotehiDolls.PIT_Z)
	func _home(n: int, of: int) -> float:
		return 0.0 if of < 2 else (-0.21 if n == 0 else 0.21)

static func play(f: Festival, v: Festival.Venue) -> Festival.Act:
	var own := FestActs
	var l: Array = []
	var y := PotehiDolls.PLANK
	l.append(own.m(BOOTH.x - 0.21, BOOTH.y + PotehiDolls.PIT_Z, 0.0, "ph_hands", {"y": y}))
	l.append(own.m(0.28, 1.12, FestActs.RIGHT * 0.35, "ph_drum", {"seat": "stool", "own": true}))
	l.append(own.m(2.62, 1.12, -FestActs.RIGHT * 0.35, "ph_gong", {"own": true}))
	l.append(own.m(BOOTH.x + 0.21, BOOTH.y + PotehiDolls.PIT_Z, 0.0, "ph_hands", {"y": y}))
	# the second row sits, the third stands, children at the ends where they see past the seats; the first is empty
	var rows: Array = []
	for q in SEATS:
		rows.append(own.m(_seat_x(q), 2.72, FestActs.BACK, "ph_watch", {"who": ["own", "guest", "own", "own", "any"][q], "seat": "stool", "own": true}))
	rows.insert(2, own.m(0.18, 2.5, FestActs.BACK - 0.45, "ph_watch", {"who": "kid", "own": true}))
	rows.insert(4, own.m(2.86, 2.46, FestActs.BACK + 0.45, "ph_watch", {"who": "kid", "own": true}))
	for q in 3:
		rows.append(own.m(0.62 + q * 0.62, 3.26 + 0.07 * (q % 2), FestActs.BACK, "ph_watch", {"who": ["guest", "own", "any"][q], "own": true}))
	l.append_array(rows if not Prefs.low else rows.slice(0, 7))
	var drum := Vector2(0.28 + sin(FestActs.RIGHT * 0.35) * 0.205, 1.12 + cos(FestActs.RIGHT * 0.35) * 0.205)
	var things: Array = [[ModelsStage.mesh("puppet_booth"), BOOTH.x, BOOTH.y, 0.0], [FestActs.stool(), 0.28, 1.12, FestActs.RIGHT * 0.35], [ModelsStage.mesh("potehi_drum"), drum.x, drum.y, 0.0]]
	for q in SEATS:
		things.append([FestActs.stool(), _seat_x(q), 2.12, 0.0])
		things.append([FestActs.stool(), _seat_x(q), 2.72, 0.0])
	var a := Stage.new()
	a.f = f
	a.v = v
	a.comms = ["cina"]
	a.marks = l
	a.things = things
	return a

## The grass is swept from the ground where something is set up for the evening, and comes back after it.
static func sweep(g: Game, at: Array) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for p: Vector2 in at:
		var t := Vector2i(floori(p.x), floori(p.y))
		if not out.has(t) and not g.occ.has(t):
			g.terrain.set_tufts(t.x, t.y, false)
			out.append(t)
	return out

static func regrow(g: Game, tiles: Array[Vector2i]) -> void:
	for t in tiles:
		if not g.occ.has(t):
			g.terrain.set_tufts(t.x, t.y, true)
	tiles.clear()

static func _seat_x(q: int) -> float:
	return 0.5 + q * 0.5
