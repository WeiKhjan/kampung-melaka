class_name ReviewCrowds
extends RefCounted
## --check=crowds (on --demo=city): a crowd lives (AnimsWait, Heed). Twenty people of the kampung before somebody who sings: no
## two neighbours in step, several ways of standing, and when somebody speaks the heads turn to them, each after a moment of
## their own, the shoulders after the heads. A wedding and its onlookers the same. At a grave everybody is still. A child takes
## a hand. And what it costs.

const STEP := 0.05
const ALIKE := 0.35        # two move in step when what they do differs by less than this share of all they do, over ten seconds (1: nothing in common)

static var _bad := 0

static func _say(ok: bool, what: String) -> void:
	if not ok:
		_bad += 1
		print("CROWDS wrong: " + what)

static func _rig(u: Agents.Unit) -> Anim.Rig:
	return u.node.get_meta(&"rig")

## Some of the kampung, set down in three rows round `at`, all with the same moment of the clock (as a scene gives it).
static func _gather(m: Node, at: Vector2, n: int) -> Array:
	var ag: Agents = m.game.agents
	var us: Array = []
	for l: Array in [ag.kin, ag.folk]:
		for u: Agents.Unit in l:
			if us.size() >= (n / 3 if l == ag.kin else n) or u.gone or u.director != null or u.ill > 0.0 or u.ride != null or u.tipsy > 0 or u.pack != "" or u.held or u.lying:
				continue
			var k := us.size()
			u.director = m
			ag._held(u)
			u.node.visible = true
			u.lift = 0.0
			u.sl = 0.0
			var row := k % 3
			u.pos = at + Vector2.from_angle(PI * 0.5 + (k / 3 - 3) * 0.36 + row * 0.12) * (1.3 + row * 0.4)
			u.path = PackedVector2Array()
			u.pi = 0
			u.vel = 0.0
			u.gy_till = -1.0
			u.fl_till = -1.0
			u.seat = ""
			u.anim = "watch"
			u.at = 5.0
			u.look = 0
			u.visit = null
			Chars.set_seat(u.node, "")
			u.node.rotation.y = atan2(at.x - u.pos.x, at.y - u.pos.y)
			_rig(u).roams = true
			us.append(u)
	return us

static func _free(m: Node, us: Array) -> void:
	for u: Agents.Unit in us:
		u.director = null
		m.game.agents._held(u)

static func _near(ag: Agents, at: Vector2) -> void:
	ag._near_at = at
	ag._near_r = 30.0
	Anim._cam_px = 300.0
	ElbowRoom._who_is_near(ag)

static func _go(m: Node, us: Array, secs: float, each := Callable()) -> void:
	var ag: Agents = m.game.agents
	for k in int(round(secs / STEP)):
		ag.clock += STEP
		for u: Agents.Unit in us:
			ag._animate(u, STEP)
		ag.heed.tick(STEP)
		if each.is_valid():
			each.call()

## How somebody is held just now.
static func _pose(u: Agents.Unit) -> PackedFloat32Array:
	var p := _rig(u).p
	var out := PackedFloat32Array()
	for j: int in [Anim.J.CHEST, Anim.J.HIPR, Anim.J.ARM_L, Anim.J.ARM_R]:
		out.append_array([p[j].x, p[j].y, p[j].z])
	out.append_array([p[Anim.J.HIPS].x * 6.0, p[Anim.J.HIPS].y * 6.0])
	return out

## What each joint does about its own middle, over the film.
static func _moves(film: Array) -> Array:
	var mid := PackedFloat32Array()
	mid.resize(14)
	for f: PackedFloat32Array in film:
		for q in 14:
			mid[q] += f[q] / film.size()
	return film.map(func(f: PackedFloat32Array) -> PackedFloat32Array:
		for q in 14:
			f[q] -= mid[q]
		return f)

## Pairs of neighbours among them, and how far apart the two are in what they do: [pairs in step, pairs, the most alike].
static func _in_step(us: Array, films: Dictionary) -> Array:
	var does := {}
	for u: Agents.Unit in us:
		does[u] = _moves(films[u])
	var same := 0
	var pairs := 0
	var least := 9.0
	for i in us.size():
		for j in range(i + 1, us.size()):
			if us[i].pos.distance_to(us[j].pos) > 0.75:
				continue
			var a: Array = does[us[i]]
			var b: Array = does[us[j]]
			var d := 0.0
			var all := 0.0001
			for k in a.size():
				for q in 14:
					d += absf(a[k][q] - b[k][q])
					all += absf(a[k][q]) + absf(b[k][q])
			d /= all
			pairs += 1
			least = minf(least, d)
			same += int(d < ALIKE)
			if d < ALIKE and _rig(us[i]).seed != 0:
				print("CROWDS   in step: %s %s and %s %s, by %.2f, moving %.2f" % [us[i].anim, AnimsWait.NAMES[_rig(us[i]).w_on], us[j].anim, AnimsWait.NAMES[_rig(us[j]).w_on], d, all / a.size()])
	return [same, pairs, least]

static func _film(us: Array, films: Dictionary) -> void:
	for u: Agents.Unit in us:
		if not films.has(u):
			films[u] = []
		films[u].append(_pose(u))

## Where the face points, and the shoulders, against the way to `v`.
static func _off(u: Agents.Unit, v: Agents.Unit, bone: int) -> float:
	var r := _rig(u)
	var f: Vector3 = (u.node.basis * r.skel.get_bone_global_pose(bone).basis).z
	var d := v.pos - u.pos
	return absf(angle_difference(atan2(f.x, f.z), atan2(d.x, d.y)))

static func check(m: Node) -> void:
	_bad = 0
	var g: Game = m.game
	var ag: Agents = g.agents
	var was := Agents.HEADLESS
	Agents.HEADLESS = false
	ReviewFeet.still(m)
	g.sky.t = 0.3
	g.sky.raining = false
	g.sky.next_rain = 9999.0
	g.fest.stop_all(true)
	var at := ReviewFeet.open(m, Vector2(m.rig.target.x, m.rig.target.z), 1.8)
	Anim.photo = Vector4(at.x, 0, at.y, 500)
	_feast(m, at)
	_wedding(m)
	_grave(m)
	_hand(m, at)
	_cost(m, at)
	Agents.HEADLESS = was
	Anim.photo = Vector4.ZERO
	print("CROWDS all well" if _bad == 0 else "CROWDS %d wrong" % _bad)

static func _feast(m: Node, at: Vector2) -> void:
	var ag: Agents = m.game.agents
	var us := _gather(m, at, 21)
	var singer: Agents.Unit = us.pop_back()
	singer.pos = at
	singer.anim = "sing"
	singer.node.rotation.y = 0.0
	_say(us.size() == 20, "only %d people for a crowd" % us.size())
	var all := us + [singer]
	_go(m, all, 0.1)
	# as it would be without any of it: everybody with no way of their own
	var seeds: Array = us.map(func(u: Agents.Unit) -> int: return _rig(u).seed)
	for u: Agents.Unit in us:
		_rig(u).seed = 0
	var films := {}
	_go(m, all, 10.0, func() -> void: _film(us, films))
	var plain := _in_step(us, films)
	for k in us.size():
		_rig(us[k]).seed = seeds[k]
	_near(ag, at)
	_go(m, all, 2.0)
	films = {}
	var ways := {}
	var note := func() -> void:
		_film(us, films)
		for u: Agents.Unit in us:
			ways[AnimsWait.NAMES[_rig(u).w_on]] = int(ways.get(AnimsWait.NAMES[_rig(u).w_on], 0)) + 1
	_go(m, all, 10.0, note)
	var now := _in_step(us, films)
	var at_once := {}
	for u: Agents.Unit in us:
		at_once[_rig(u).w_on] = int(at_once.get(_rig(u).w_on, 0)) + 1
	print("CROWDS feast: 20 people, %d pairs of neighbours, %d in step (the two most alike differ by %.2f of what they do, wanted over %.2f); without it %d of %d in step" % [now[1], now[0], now[2], ALIKE, plain[0], plain[1]])
	_say(now[1] >= 15 and now[0] == 0, "neighbours in step")
	_say(plain[0] * 2 > plain[1], "the measure does not know a crowd in step when it sees one")
	# a minute: all the ways of standing, and how often they change
	var changes := [0]
	var last := {}
	var most := [0]
	_go(m, all, 60.0, func() -> void:
		var here := {}
		for u: Agents.Unit in us:
			var w := _rig(u).w_on
			here[w] = true
			ways[AnimsWait.NAMES[w]] = int(ways.get(AnimsWait.NAMES[w], 0)) + 1
			if last.has(u) and last[u] != w:
				changes[0] += 1
			last[u] = w
		most[0] = maxi(most[0], here.size()))
	print("CROWDS feast: %d ways of standing at once, in a minute %s; each stands differently every %.0f s" % [at_once.size(), ways.keys(), 60.0 * us.size() / maxf(1.0, changes[0])])
	_say(at_once.size() >= 4 and ways.size() >= 6, "they all stand the same way")
	_say(changes[0] >= 40 and changes[0] <= 240, "they change too seldom or too often")
	# most look at the singer
	var seen := [0, 0]
	_go(m, all, 10.0, func() -> void:
		for u: Agents.Unit in us:
			seen[0] += int(_off(u, singer, Anim.B.HEAD) < 0.5)
			seen[1] += 1)
	print("CROWDS feast: a face is turned to the singer %.0f%% of the time" % [100.0 * seen[0] / seen[1]])
	_say(seen[0] * 100 > seen[1] * 55 and seen[0] * 100 < seen[1] * 99, "nobody listens, or nobody ever looks at a neighbour")
	# one of the crowd, at the end of a row, says something
	var who: Agents.Unit = us[0]
	for u: Agents.Unit in us:
		if u.age == 1 and u.pos.x > who.pos.x:
			who = u
	var can: Array = us.filter(func(u: Agents.Unit) -> bool: return u != who and ag.heed._hears(u, who) and Heed._off(u, who.pos) < 1.5)
	var before := can.filter(func(u: Agents.Unit) -> bool: return _off(u, who, Anim.B.HEAD) < 0.45).size()
	_speak(m, who, 5.0)
	var when := {}
	var body := {}
	var t := [0.0]
	var then := [0]
	_go(m, all, 3.0, func() -> void:
		t[0] += STEP
		for u: Agents.Unit in can:
			if not when.has(u) and _off(u, who, Anim.B.HEAD) < 0.45:
				when[u] = t[0]
			if not body.has(u) and _rig(u).look_by == 3 and ag.heed.minds[u].to == who and absf(_rig(u).sh) > 0.12:
				body[u] = t[0]
		if absf(t[0] - 2.0) < STEP * 0.5:
			then[0] = can.filter(func(u: Agents.Unit) -> bool: return _off(u, who, Anim.B.HEAD) < 0.45).size())
	var times: Array = when.values()
	times.sort()
	var lag := 0.0
	var n := 0
	for u: Agents.Unit in body:
		if when.has(u):
			lag += body[u] - when[u]
			n += 1
	print("CROWDS word: %d could hear it, %d looked that way before, %d two seconds later; the heads were there after %.1f to %.1f s, the shoulders on the way %.1f s after (%d)" % [can.size(), before, then[0], times[0] if not times.is_empty() else -1.0, times[-1] if not times.is_empty() else -1.0, lag / maxi(1, n), n])
	_say(can.size() >= 8 and then[0] * 10 >= can.size() * 7, "they do not turn to whoever speaks")
	_say(times.size() > 4 and times[times.size() * 3 / 4] - times[times.size() / 4] > 0.15, "all heads turn at once")
	_go(m, all, 8.0)
	var back := can.filter(func(u: Agents.Unit) -> bool: return _off(u, singer, Anim.B.HEAD) < 0.5).size()
	print("CROWDS word: a few seconds after it %d of %d look at the singer again" % [back, can.size()])
	_say(back * 2 >= can.size(), "they do not turn back")
	_free(m, all)

## Words over somebody's head, the way the game puts them there.
static func _speak(m: Node, u: Agents.Unit, secs: float) -> void:
	var h: Heed = m.game.agents.heed
	var had := h._said
	m.walk.bubbles.say(u, "...", secs)
	_say(h._said == had + 1, "words over a head are not heard")

static func _wedding(m: Node) -> void:
	var g: Game = m.game
	var f: Festival = g.fest
	f.stop_all(true)
	f.events.now = {"kind": "wedding", "comm": "melayu", "home": "", "day": g.day}
	g.sky.t = 0.47
	f.snap_for = 3
	var a: Festival.Act = f.events.wedding()
	f.run(a, "main")
	ReviewClose.run(m, 0.2)
	var at: Vector2 = a.parts[a.parts.size() / 2].u.pos
	m.rig.target = Vector3(at.x, 0, at.y)
	m.rig.zoom = 3.4
	m.rig._has_goal = false
	Anim._cam_px = 300.0
	ReviewClose.run(m, 14.0)
	var us: Array = []
	for u: Agents.Unit in ElbowRoom._who:
		if u.pos.distance_to(at) < 4.0 and _rig(u).loose > 0:
			us.append(u)
	var films := {}
	var moved := {}
	var loose := {}
	ReviewClose.run(m, 10.0, func() -> void:
		_film(us, films)
		for u: Agents.Unit in us:
			if _rig(u).loose == 0 or not u.node.visible:   # (called away, or begun something else)
				loose[u] = true)
	us = us.filter(func(u: Agents.Unit) -> bool: return not loose.has(u))
	var s := _in_step(us, films)
	var ways := {}
	for u: Agents.Unit in us:
		ways[u.anim + " " + AnimsWait.NAMES[_rig(u).w_on] if _rig(u).loose == 1 else u.anim] = true
	print("CROWDS wedding: %d who wait or look on, %d pairs of neighbours, %d in step (the two most alike differ by %.2f); %s" % [us.size(), s[1], s[0], s[2], ways.keys()])
	_say(us.size() >= 4 and s[0] == 0, "guests in step")
	f.stop_all(true)

static func _grave(m: Node) -> void:
	var g: Game = m.game
	var l := ReviewClose.stage(m, "rite-melayu")
	_say(not l.is_empty(), "no funeral")
	if l.is_empty():
		return
	m.rig.target = Vector3(l[1].x, 0, l[1].y)
	m.rig.zoom = 3.4
	m.rig._has_goal = false
	Anim._cam_px = 300.0
	ReviewClose.run(m, 12.0)
	var us: Array = ElbowRoom._who.filter(func(u: Agents.Unit) -> bool: return u.pos.distance_to(l[1]) < 2.6 and _rig(u).loose == 1 and u.vel < 0.05 and u.node.visible)
	var lively := 0
	var quiet := 0
	var most := 0.0
	var films := {}
	ReviewClose.run(m, 8.0, func() -> void: _film(us, films))
	var ways := {}
	us = us.filter(func(u: Agents.Unit) -> bool: return _rig(u).loose == 1)   # (the rest have begun to do something: the earth, the prayer)
	for u: Agents.Unit in us:
		var r := _rig(u)
		quiet += int(r.hush)
		lively += int(r.w_on in [AnimsWait.HOP, AnimsWait.SWING, AnimsWait.SHADE, AnimsWait.FAN, AnimsWait.HIP, AnimsWait.FOLD])
		ways[AnimsWait.NAMES[r.w_on]] = true
		var d := 0.0
		for k in range(1, films[u].size()):
			for q in 14:
				d += absf(films[u][k][q] - films[u][k - 1][q])
		most = maxf(most, d / (films[u].size() - 1) / 14.0 / STEP)
	print("CROWDS grave: %d stand there, %d of them quiet, %d hop, fan or shade their eyes; they stand %s and move by %.3f rad a second at most" % [us.size(), quiet, lively, ways.keys(), most])
	for u: Agents.Unit in us:
		if not _rig(u).hush:
			print("CROWDS   not quiet: %s, %s %s, %.1f from it" % [u.role, u.state, u.anim, u.pos.distance_to(l[1])])
	_say(us.size() >= 4 and quiet == us.size() and lively == 0 and most < 0.12, "not still at a grave")
	g.fest.stop_all(true)

static func _empty(u: Agents.Unit) -> bool:
	var r := _rig(u)
	return r.stick == "" and r.own == "" and r.ids[0] == "" and r.ids[1] == "" and r.ids[2] == ""

static func _hand(m: Node, at: Vector2) -> void:
	var ag: Agents = m.game.agents
	var us := _gather(m, at, 21)
	for u: Agents.Unit in us:
		u.anim = "idle"
	_go(m, us, 0.2)
	# a child, and a grown-up of its people whose hands are empty (with a basket or a stick in it there is no hand to take); a
	# man if there is one, since a woman may take out her fan at any moment, and lets go for it
	var pair: Array = []
	for any: bool in [false, true]:
		for u: Agents.Unit in us:
			for v: Agents.Unit in us:
				if pair.is_empty() and u.age == 0 and v.age > 0 and v.comm == u.comm and _empty(u) and _empty(v) and (any or (v.age == 1 and not v.fem)):
					pair = [u, v]
	_free(m, us.filter(func(u: Agents.Unit) -> bool: return not pair.has(u)))
	for k in pair.size():
		pair[k].pos = at + Vector2(0.3 * k, 0)
		pair[k].node.rotation.y = 0.0
		pair[k].anim = "idle"
		_rig(pair[k]).tidy = true
	for u: Agents.Unit in us:
		if not pair.has(u):
			u.pos = at + Vector2(-9, 0)
	_go(m, pair, 0.2)
	_near(ag, at)
	_go(m, pair, 3.0)
	var hands: Array = []
	for u: Agents.Unit in pair:
		var r := _rig(u)
		hands.append(u.node.transform * r.skel.get_bone_global_pose([Anim.B.HAND_L, Anim.B.HAND_R][r.clasp_side]).origin)
	var gap := 9.0
	if hands.size() == 2:
		gap = hands[0].distance_to(hands[1])
	print("CROWDS hand in hand: a child beside a grown-up, their hands %.3f apart" % gap)
	_say(gap < 0.07, "the child finds no hand")
	_free(m, pair)

static func _cost(m: Node, at: Vector2) -> void:
	var ag: Agents = m.game.agents
	var us := _gather(m, at, 20)
	_go(m, us, 0.2)
	_near(ag, at)
	_go(m, us, 1.0)
	var seeds: Array = us.map(func(u: Agents.Unit) -> int: return _rig(u).seed)
	var took := [1e9, 1e9, 1e9]
	for turn in 9:   # (the best of nine: what else this machine does falls away)
		for how in 2:
			for k in us.size():
				_rig(us[k]).seed = seeds[k] if how == 0 else 0
			var t0 := Time.get_ticks_usec()
			for k in 100:
				ag.clock += STEP
				for u: Agents.Unit in us:
					ag._animate(u, STEP)
			took[how] = minf(took[how], (Time.get_ticks_usec() - t0) / 100.0 / us.size())
		for k in us.size():
			_rig(us[k]).seed = seeds[k]
		for k in 8:
			ag.heed.tick(Heed.EVERY)
			took[2] = minf(took[2], ag.heed.cost)
	print("CROWDS cost: posing one of them %.0f microseconds, %.0f the way it was; whom %d people look at, five times a second, %.0f together" % [took[0], took[1], ag.heed.minds.size(), took[2]])
	_say(took[0] < took[1] * 1.6, "the stances cost too much")
	_free(m, us)
