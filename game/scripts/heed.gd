class_name Heed
extends RefCounted
## Whom people look at. Whoever stands about near the camera, looks on or listens (AnimsWait.LOOSE) turns the head, and a little
## later the shoulders, to what happens there: to somebody who says something (Bubbles), to a roof on fire or a tiger, to those
## who dance, cook, sell or are wed before them; each after a moment of their own, and now and then to the neighbour and back.
## Beside the dead and at prayer they keep still instead, heads bowed (Rig.hush). A small child takes the hand of a grown-up who
## stands beside it. Whoever a scene tells where to look (Chars.look) is left alone.
##
## Only in the picture, and only near enough for a face to be made out: looked at five times a second, for the same people as
## ElbowRoom. No dice, and nobody is told anything of it who decides what people do.

const EVERY := 0.2
const TALL := 36.0          # pixels: nobody smaller is posed with a gaze (Anim.pose)
const HEAR := 3.2           # tiles from which one turns to whoever speaks
const SIDE := 2.1           # and how far round, radians: not to what is behind one's back
const LOOK := 3.6           # tiles to somebody who does something worth looking at
const SEE := 9.0            # to a fire
const PRAY := ["masjid", "tokong", "kuil"]
const HAND := [0.16, 0.5]   # tiles between a child and the grown-up whose hand it takes

## What somebody has in mind.
class Mind extends RefCounted:
	var r: Anim.Rig
	var next := 0.0            # when they look elsewhere
	var to: Agents.Unit        # somebody...
	var at := Vector3.INF      # ...or a place; INF: nothing in particular
	var word := 0              # the last thing said that they have turned to
	var due := false           # ...or are about to
	var n := 0
	var stamp := 0
	var act                    # the scene they are in or look on at

var a: Agents
var words: Array = []       # [who speaks, until when, its number]
var minds := {}             # Unit -> Mind
var _said := 0
var _t := 0.0
var _stamp := 0
var _scenes := {}           # Unit -> the act they are in
var _slow := 0.0
var cost := 0               # microseconds (for the check)

func _init(agents: Agents) -> void:
	a = agents

## Somebody says something that can be read over their head for so many seconds.
func word(u: Agents.Unit, secs: float) -> void:
	_said += 1
	words.append([u, a.clock + secs, _said])

func tick(dt: float) -> void:
	_t -= dt
	if _t > 0.0:
		return
	_t = EVERY
	var t0 := Time.get_ticks_usec()
	_stamp += 1
	words = words.filter(func(w: Array) -> bool: return float(w[1]) > a.clock and not (w[0] as Agents.Unit).gone)
	AnimsWait.day = a.g.sky.t > 0.04 and a.g.sky.t < 0.42 and not a.g.sky.raining
	var near: Array = ElbowRoom._who if Anim._cam_px * 0.55 >= TALL else []
	_slow -= EVERY
	if _slow <= 0.0 and not near.is_empty():
		_slow = 1.0
		_scenes.clear()
		if a.g.fest != null:
			for act: Festival.Act in a.g.fest.acts:
				if not act.over:
					for p: Festival.Part in act.parts:
						_scenes[p.u] = act
	var doing: Array = []      # those who do something to be looked at
	var idle: Array = []
	for u: Agents.Unit in near:
		if not is_instance_valid(u.node):
			continue
		var r: Anim.Rig = u.node.get_meta(&"rig")
		if r.loose == 1 or r.loose == 2:
			idle.append(u)
		elif not r.lying and (r.stride <= 0.0 or _scenes.has(u)):
			doing.append(u)
	for u: Agents.Unit in idle:
		var r: Anim.Rig = u.node.get_meta(&"rig")
		var m: Mind = minds.get(u)
		if m == null:
			m = Mind.new()
			m.r = r
			m.next = a.clock + a.frac(u, 11) * 0.8
			minds[u] = m
		m.stamp = _stamp
		r.hush = _still(u, m)
		if r.look_on and r.look_by == 1:   # (a scene has them look somewhere)
			m.next = a.clock + 0.6
			continue
		for w: Array in words:
			if int(w[2]) > m.word and w[0] != u and _hears(u, w[0]):
				m.word = w[2]
				m.due = true
				m.next = minf(m.next, a.clock + (0.1 + 0.9 * a.frac(u, int(w[2]))))
		if a.clock >= m.next:
			_choose(u, m, doing, idle)
		_turn(u, m)
	_hands(idle)
	if minds.size() > idle.size():
		for u: Agents.Unit in minds.keys():
			if (minds[u] as Mind).stamp != _stamp:
				_let_go(u)
	cost = Time.get_ticks_usec() - t0

## Beside the dead, and at the prayers.
func _still(u: Agents.Unit, m: Mind) -> bool:
	m.act = _scenes.get(u)
	for s in a.crowd.shows:
		if s.id == u.look and u.look != 0 and m.act == null:
			m.act = instance_from_id(s.id)
		if s.solemn and (u.look == s.id or (m.act != null and m.act.get_instance_id() == s.id) or u.pos.distance_squared_to(s.c) < (s.r + 1.3) * (s.r + 1.3)):
			return true
	return u.state == "ev_at" and u.visit != null and u.visit.id in PRAY

## The way to it, from the way they stand.
static func _off(u: Agents.Unit, at: Vector2) -> float:
	var d := at - u.pos
	return absf(angle_difference(u.node.rotation.y, atan2(d.x, d.y)))

func _hears(u: Agents.Unit, v: Agents.Unit) -> bool:
	return is_instance_valid(v.node) and u.pos.distance_squared_to(v.pos) < HEAR * HEAR and _off(u, v.pos) < SIDE

func _choose(u: Agents.Unit, m: Mind, doing: Array, idle: Array) -> void:
	m.n += 1
	m.due = false
	m.to = null
	m.at = Vector3.INF
	var dice := m.r.rnd(m.n + 600)
	# somebody speaks: the nearest of them, until a little after they have done
	var bd := 1e9
	for w: Array in words:
		var d := u.pos.distance_squared_to((w[0] as Agents.Unit).pos)
		if w[0] != u and d < bd and _hears(u, w[0]):
			bd = d
			m.to = w[0]
			m.next = float(w[1]) + 0.2 + 1.3 * dice
			if dice > 0.75 and float(w[1]) - a.clock > 2.4 and not m.r.hush:   # (and a look at the neighbour in between)
				m.next = a.clock + 1.6 + dice
	if m.to != null:
		return
	for f in a.g.haz.fires:
		if a.g.blds.has(f.b):
			var c := Vector2(f.b.i + f.b.w() * 0.5, f.b.j + f.b.d() * 0.5)
			if c.distance_squared_to(u.pos) < SEE * SEE and _off(u, c) < SIDE:
				m.at = Vector3(c.x, 1.0, c.y)
				m.next = a.clock + 4.0 + 5.0 * dice
				return
	for f in a.foes:
		if not f.dead and f.pos.distance_squared_to(u.pos) < 36.0 and _off(u, f.pos) < SIDE:
			m.to = f
			m.next = a.clock + 2.0 + 2.0 * dice
			return
	# now and then the one beside them
	if dice < 0.24 and not m.r.hush:
		for v: Agents.Unit in idle:
			if v != u and v.pos.distance_squared_to(u.pos) < 1.2 and _off(u, v.pos) < 1.8 and u.pos.distance_squared_to(v.pos) < bd:
				bd = u.pos.distance_squared_to(v.pos)
				m.to = v
		if m.to != null:
			m.next = a.clock + 0.9 + 3.0 * dice
			return
	# whoever does something before them: in a scene any of those in it, else only what is quite near
	var far := LOOK if m.act != null or u.visit != null else 1.6
	var best := 1e9
	for v: Agents.Unit in doing:
		if v == u or (m.act != null and _scenes.get(v) != m.act):
			continue
		var d := v.pos.distance_to(u.pos)
		if d < far and d > 0.1:
			var off := _off(u, v.pos)
			var s := d * 0.6 + off + 1.2 * m.r.rnd(m.n * 13 + v.serial % 97)
			if off < 1.5 and s < best:
				best = s
				m.to = v
	if m.to == null and m.act != null:
		for s in a.crowd.shows:
			if s.id == m.act.get_instance_id() and u.pos.distance_squared_to(s.c) > 0.1 and _off(u, s.c) < 1.5:
				m.at = Vector3(s.c.x, 0.1 if m.r.hush else 0.36, s.c.y)
	if m.to != null or m.at != Vector3.INF:
		m.next = a.clock + 3.5 + 4.5 * dice
	else:   # nothing: the eyes wander (Agents._look_about)
		m.next = a.clock + 1.5 + 3.0 * dice

func _turn(u: Agents.Unit, m: Mind) -> void:
	var at := m.at
	if m.to != null:
		if m.to.gone or not is_instance_valid(m.to.node) or not m.to.node.visible:
			m.to = null
			m.next = a.clock
			return
		at = m.to.node.position + Vector3(0, 0.44 * m.to.node.scale.y, 0)
	if at == Vector3.INF:
		if m.r.look_by == 3:
			m.r.look_on = false
			m.r.look_by = 0
		return
	m.r.look_on = true
	m.r.look_by = 3
	m.r.look_at = at

## A child that stands beside a grown-up of its own people takes their hand.
func _hands(idle: Array) -> void:
	for u: Agents.Unit in idle:
		minds[u].r.clasp_on = false
	for k: Agents.Unit in idle:
		var r: Anim.Rig = minds[k].r
		if r.age != 0 or r.loose != 1 or r.sit >= 0 or k.vel > 0.05:
			continue
		var bd: float = HAND[1] * HAND[1]
		var with: Agents.Unit = null
		for v: Agents.Unit in idle:
			var q: Anim.Rig = minds[v].r
			var d := v.pos.distance_squared_to(k.pos)
			if q.age == 0 or q.loose != 1 or q.sit >= 0 or q.clasp_on or v.comm != k.comm or d > bd or d < HAND[0] * HAND[0] or v.vel > 0.05:
				continue
			# side by side, not one behind the other
			if absf(_off(k, v.pos) - PI * 0.5) < 0.8 and absf(_off(v, k.pos) - PI * 0.5) < 0.8:
				bd = d
				with = v
		if with == null:
			continue
		var pk := k.node.position
		var pv := with.node.position
		var mid := pk.lerp(pv, 0.45)
		mid.y = pk.y + 0.155
		for e: Agents.Unit in [k, with]:
			var q: Anim.Rig = minds[e].r
			var at := e.node.transform.affine_inverse() * mid
			if q.clasp_w > 0.0 and q.clasp_side == (Anim.L if at.x > 0.0 else Anim.R):
				q.clasp = q.clasp.lerp(at, 0.5)
			else:
				q.clasp = at
				q.clasp_side = Anim.L if at.x > 0.0 else Anim.R
			q.clasp_on = q.ids[1 - q.clasp_side] == ""
		if not r.clasp_on or not minds[with].r.clasp_on:
			r.clasp_on = false
			minds[with].r.clasp_on = false

func _let_go(u: Agents.Unit) -> void:
	var r: Anim.Rig = (minds[u] as Mind).r
	if r.look_by == 3:
		r.look_on = false
		r.look_by = 0
	r.clasp_on = false
	minds.erase(u)
