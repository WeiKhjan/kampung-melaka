class_name Crowd
extends RefCounted
## Onlookers: whoever is free and near a celebration goes over and stands round it to watch; a procession that
## passes makes them stop, turn and wave. They stand at the sides and behind, never between the scene and the
## camera, and at a scene of mourning they only stand still. Nothing here changes the scene itself.

const SCAN := 0.6          # seconds between two looks at what is going on
const FAR := 7.0           # tiles from which a villager comes over to a scene that stays in its place
const PASS := 3.4          # and at which a passing procession makes them stop
const ROOM := 7            # villagers round one scene
const KIDS := 4            # and children and old people
const STAY := [16.0, 30.0]
const GAP := 0.36          # between two onlookers in a Cabaran, where everything stays as it was
const FREE := 0.5          # ...and otherwise: a head and a hat are wide, and somebody may want to come through
const SOLEMN := ["mourn", "mourn_w", "grave_pray", "bier_lead", "bier_carry_l", "bier_carry_r", "grave_tend"]

class Show:
	var id := 0                 # the act (instance id)
	var c := Vector2.ZERO
	var r := 0.0
	var moving := false
	var solemn := false
	var marks := PackedVector2Array()   # where its own people stand
	var seats := PackedVector2Array()   # places taken by onlookers
	var n := 0
	var kids := 0

var a: Agents
var shows: Array[Show] = []
var _t := 0.0
var came := 0               # how many have come over so far (for the checks)

func _init(agents: Agents) -> void:
	a = agents

func tick(dt: float) -> void:
	_t -= dt
	if _t > 0.0:
		return
	_t = SCAN
	var old := {}
	for s in shows:
		old[s.id] = s
	shows.clear()
	var f: Festival = a.g.fest
	if f == null:
		return
	for act: Festival.Act in f.acts:
		if act.over or act.has_meta("alone"):   # (nobody goes and stands round those who listen for a bird)
			continue
		var still := PackedVector2Array()
		var march := PackedVector2Array()
		var solemn := false
		for p: Festival.Part in act.parts:
			if p.u == null or p.u.gone or not p.u.node.visible or p.inside:
				continue
			if p.mode == Festival.AT:
				still.append(p.u.pos)
			elif p.mode == Festival.MARCH:
				march.append(p.u.pos)
			solemn = solemn or p.anim in SOLEMN or p.walk in SOLEMN
		var pts := march if march.size() >= 3 else still
		if pts.size() < 2:
			continue
		var s: Show = old.get(act.get_instance_id())
		if s == null:
			s = Show.new()
			s.id = act.get_instance_id()
		var c := Vector2.ZERO
		for q in pts:
			c += q
		c /= pts.size()
		var r := 0.0
		for q in pts:
			r = maxf(r, q.distance_to(c))
		s.moving = march.size() >= 3
		if not s.moving and s.c.distance_to(c) > 0.8:
			s.seats.clear()      # it has moved on: the places round it are new
		s.c = c
		s.r = minf(r, 3.2)
		s.solemn = solemn
		s.marks = pts
		s.n = 0
		s.kids = 0
		shows.append(s)
	for l: Array in [a.folk, a.kin]:
		for u: Agents.Unit in l:
			if u.look != 0 and (u.state == "look" or u.state == "look_go" or (l == a.kin and a.kith.watching(u))):
				for s in shows:
					if s.id == u.look:
						if u.age == 0:
							s.kids += 1
						else:
							s.n += 1

func show(id: int) -> Show:
	for s in shows:
		if s.id == id:
			return s
	return null

## A scene worth going to from where `u` is, that they have not watched yet. null if there is none.
func near(u: Agents.Unit) -> Show:
	var best: Show = null
	var bd := 1e9
	for s in shows:
		if s.id == u.saw or (s.kids >= KIDS if u.age == 0 else s.n >= ROOM):
			continue
		var d := u.pos.distance_to(s.c) - s.r
		if d < (PASS if s.moving else FAR) and d < bd:
			bd = d
			best = s
	return best

## A place to stand and watch from: round the scene, at the sides and behind it as the camera sees it, on open
## ground, clear of the performers and of one another. INF if there is none.
func place(s: Show, u: Agents.Unit) -> Vector2:
	var f: Festival = a.g.fest
	var best := Vector2.INF
	var bs := 1e9
	var old := a.g.run != null
	var gap := GAP if old else FREE
	var poles: Array = [] if old else Posts.of_feast(f, s.c, s.r + 2.4)
	for ring in 2 if old else 4:
		var rr := s.r + 0.62 + ring * (0.42 if old else 0.52)
		var steps := int(clampf(TAU * rr / 0.3, 12.0, 48.0))
		for k in steps:
			var ang := TAU * k / steps + ring * 0.11
			var d := Vector2(cos(ang), sin(ang))
			var front := (d.x + d.y) * 0.70710678     # 1 = straight toward the camera
			if front > 0.35:
				continue
			var p := s.c + d * rr
			if not f.free_at(p) or a.g.occ.has(a._tile(p)) or not a.g.terrain.walkable(floori(p.x), floori(p.y)):
				continue
			var ok := true
			for q in s.marks:
				ok = ok and q.distance_to(p) > (0.45 if old else FREE)
			for q in s.seats:
				ok = ok and q.distance_to(p) > gap
			if not old and ok:   # nor among those of the next scene, nor in a shrub or a pole
				for o in shows:
					if o != s and o.c.distance_to(p) < o.r + 3.0:
						for q in o.marks:
							ok = ok and q.distance_to(p) > FREE
						for q in o.seats:
							ok = ok and q.distance_to(p) > FREE
				for e: Array in poles:
					ok = ok and p.distance_to(e[0]) > float(e[1]) + 0.2
				ok = ok and a.g.terrain.clear_at(p, 0.14)
			if not ok or a.g.terrain.by_laid(p, 0.05):
				continue
			var score := u.pos.distance_to(p) * 0.25 + ring * 0.5 + maxf(0.0, front + 0.2) * 1.2 + f.hidden(floori(p.x), floori(p.y)) * 2.0 + (2.5 if a.g.terrain.over_laid(u.pos, p) else 0.0)
			if score < bs:
				bs = score
				best = p
	return best

## Send a villager at leisure over to a scene. True if they went (or stopped to watch a procession pass).
func call_over(u: Agents.Unit) -> bool:
	var s := near(u)
	if s == null:
		return false
	if s.moving:
		u.look = s.id
		u.state = "look"
		u.timer = 20.0
		u.path = PackedVector2Array()
		s.n += 1
		came += 1
		return true
	var p := place(s, u)
	if p == Vector2.INF:
		return false
	s.seats.append(p)
	s.n += 1
	u.look = s.id
	u.mate = null
	u.state = "look_go"
	u.speed = D.WALK * 1.15
	a.go(u, p, true)
	came += 1
	return true

## The two states of an onlooker (from Agents._idler).
func step(u: Agents.Unit, dt: float) -> void:
	var s := show(u.look)
	if s == null or (s.moving and u.pos.distance_to(s.c) > PASS + s.r + 1.2):
		leave(u)
		return
	if u.state == "look_go":
		u.anim = "walk"
		if s.moving:
			u.state = "look"
			u.timer = 20.0
		elif a.step(u, dt):
			u.state = "look"
			u.timer = randf_range(STAY[0], STAY[1])
			u.t0 = u.at
		return
	a._face(u, s.c - u.pos, dt)
	u.anim = "idle" if s.solemn else react(u)
	if u.timer <= 0.0:
		leave(u)

## What an onlooker does: mostly watches, and now and then claps, laughs or waves, each in their own time.
func react(u: Agents.Unit) -> String:
	var k := int((u.at + u.serial * 3.7) / 4.0)
	match (k * 7 + u.serial) % 9:
		1, 5: return "clap"
		3: return "laugh"
		7: return "wave"
	return "watch"

func leave(u: Agents.Unit) -> void:
	u.saw = u.look
	u.look = 0
	u.state = "idle"
	u.timer = randf_range(0.5, 2.5)
	u.speed = D.WALK

## For a child with nothing to do: a place to watch from and the way to face there, or an empty array.
func for_child(u: Agents.Unit) -> Array:
	var s := near(u)
	if s == null or s.moving or (s.solemn and u.age == 0):
		return []
	var p := place(s, u)
	if p == Vector2.INF:
		return []
	s.seats.append(p)
	s.kids += 1
	u.look = s.id
	u.saw = s.id
	came += 1
	return [p, a.yaw(s.c - p)]
