class_name Kin
extends RefCounted
## The rest of the household: children and old people. They belong to a house where villagers live, wear what their family
## wears, and are there to be watched: they hold no job, eat nothing from the stores and are not part of the population count.
## Children play, sit in on the school and are called home at dusk; the old sit by the door, chat, mind small things and see
## to the lamps. Also the village cats and the hens in the yards.

const MOST := 24            # never more than this many...
const SHARE := 0.35         # ...or than this share of the villagers
const HENS := 7
const CATS := 3
const ALL_IN := 0.605       # everyone is indoors by then
const CALL := 0.565         # children are called home

## A few people doing one thing together: each walks to a place of their own; when all are there it starts, on the shared clock.
class Scene:
	var what := ""
	var who: Array = []
	var at := PackedVector2Array()
	var beats: Array = []
	var mid := Vector2.ZERO
	var on := false
	var secs := 30.0
	var dir := 1.0

var a: Agents
var scenes: Array[Scene] = []
var pets: Array[Pet] = []
var _of := {}               # unit -> scene
var _pet_t := 0.0
var _lamps := {}            # lamp building -> day it was last seen to
var saved: Array = []       # from the save: [comm, fem, variant, name, age, household, home index]

class Pet:
	var node: Node3D
	var cat := false
	var pos := Vector2.ZERO
	var home := Vector2.ZERO
	var to := Vector2.ZERO
	var speed := 0.0
	var timer := 0.0
	var at := 0.0
	var after: Agents.Unit   # whom the cat is following (they carry fish)
	var held := false        # being petted
	var nap := 0.0           # a cat: seconds left of a nap beside the step
	var long := 0.0          # ...and of the stretch after it
	var tag: Agents.Unit     # whom it trails a little way, for no reason at all
	var tag_t := 0.0
	var nap_at := Vector2.INF   # ...the place beside the step it is walking to for its nap
	var look := 9.0          # where its head turns while it sits: to whoever walks by (9: nowhere)
	var did := {}            # what it has been seen to do (checks)

func _init(agents: Agents) -> void:
	a = agents
	_cat_rng.seed = 5381

func clear() -> void:
	scenes.clear()
	_of.clear()
	for p in pets:
		p.node.queue_free()
	pets.clear()

# ---------- who there is ----------

## Children and elders to match the houses: child, elder, child, a round at a time, in the oldest houses first.
func sync() -> void:
	var living := {}
	for u in a.folk:
		if u.home != null:
			if not living.has(u.home):
				living[u.home] = []
			(living[u.home] as Array).append(u)
	var most := mini(MOST, int(ceil(a.folk.size() * SHARE)))
	var want: Array = []
	for k in 3:
		for b in a.g.blds:
			if want.size() < most and living.has(b) and (living[b] as Array).size() > k * 2 and not a.g.hayat.still(b, [0, 2, 0][k]):
				want.append([b, [0, 2, 0][k]])
	var have := a.kin.duplicate()
	for w: Array in want:
		var found: Agents.Unit = null
		for u: Agents.Unit in have:
			if u.home == w[0] and u.age == w[1]:
				found = u
				break
		if found != null:
			have.erase(found)
			w.append(true)
	for w: Array in want:
		if w.size() > 2:
			continue
		var home: Game.Bld = w[0]
		var parent: Agents.Unit = (living[home] as Array)[0]
		var mover: Agents.Unit = null   # the family has moved house
		for u: Agents.Unit in have:
			if u.age == w[1] and u.comm == parent.comm:
				mover = u
				break
		if mover != null:
			have.erase(mover)
			mover.home = home
			continue
		_make(home, w[1], parent)
	for u: Agents.Unit in have:
		_leave_scene(u)
		if u.led:
			continue
		u.gone = true
		a.kin.erase(u)
		u.node.queue_free()

func _make(home: Game.Bld, age: int, parent: Agents.Unit) -> void:
	var fem := a._people % 2 == 0
	var variant := (a._people / 2) % 3
	var nm := -1
	var pid := 0
	var pin := false
	var garb := ""
	var idx := a.g.blds.find(home)
	var comm: String = parent.comm
	# (the one the save kept for this house: of the community of whoever is listed first in it; in a house of two
	# communities that may be another than last time, and they are the same person all the same)
	for strict: bool in [true, false]:
		for e: Array in saved:
			if int(e[6]) == idx and int(e[4]) == age and (e[0] == parent.comm or (not strict and D.COMM_INFO.has(e[0]))):
				comm = e[0]
				fem = bool(e[1])
				variant = int(e[2])
				nm = int(e[3])
				pid = int(e[7]) if e.size() > 7 else 0
				pin = e.size() > 8 and bool(e[8])
				garb = str(e[9]) if e.size() > 9 and Outfits.has(str(e[9])) else ""   # (older saves stop before it)
				saved.erase(e)
				break
		if pid > 0 or nm >= 0:
			break
	var u := a._unit(D.COMM_INFO[comm]["f" if fem else "m"], "kin", a.g.door(home), variant, false, age)
	u.comm = comm
	u.fem = fem
	u.age = age
	u.home = home
	u.hh = parent.hh
	u.nm = nm if nm >= 0 else a.fresh_name(u)
	u.pid = pid if pid > 0 else a.new_pid()
	u.pin = pin
	u.speed = 1.0 if age == 0 else 0.55
	u.state = "sleep"
	u.node.visible = false
	if garb != "" and age > 0:
		a.give_garb(u, garb, true)   # (indoors: nobody sees them dress)
	a.kin.append(u)

func to_save() -> Array:
	var out: Array = []
	for u in a.kin:
		out.append([u.comm, u.fem, u.variant, u.nm, u.age, u.hh, a.g.blds.find(u.home), u.pid, u.pin, u.garb])
	return out

# ---------- the day ----------

func tick(dt: float) -> void:
	var t := a.g.sky.t
	var up := t < ALL_IN or t > 0.94
	for u in a.kin:
		if u.led or a._held(u):
			continue
		u.timer -= dt
		if u.gr > 0.0:
			a._greeting(u, dt)
			continue
		if u.wt != 0 and a.g.homewater.drive(u, dt):   # an elder out for the household's water (HomeWater)
			continue
		if not up or u.home == null:
			_to_bed(u, dt)
		else:
			_live(u, dt, t)
	for s: Scene in scenes.duplicate():
		_run(s, dt)
	_pets(dt)

func _to_bed(u: Agents.Unit, dt: float) -> void:
	if u.state == "sleep":
		return
	if u.state != "home":
		_leave_scene(u)
		u.state = "home"
		u.lift = 0.0
		if u.home == null:
			u.state = "sleep"
			u.node.visible = false
			return
		a.go(u, a.g.door(u.home))
	u.anim = "run" if u.age == 0 else "walk"
	u.speed = 1.3 if u.age == 0 else 0.6
	if a.step(u, dt):
		u.state = "sleep"
		u.node.visible = false

func _live(u: Agents.Unit, dt: float, t: float) -> void:
	match u.state:
		"sleep":
			# the old are up first; children sleep in a little
			var rise := (0.945 + a.frac(u, 1) * 0.02 if u.age == 2 else 0.985 + a.frac(u, 1) * 0.04)
			if t > 0.9 and t < rise:
				return
			if t < 0.2 and rise > 1.0 and t < rise - 1.0:
				return
			u.pos = a.g.door(u.home)
			u.node.visible = true
			u.state = "idle"
			u.timer = 0.3
			if u.age == 2 and (t > 0.9 or t < 0.05):
				_alone(u, Life.MORNING[u.serial % Life.MORNING.size()], 2.0)
		"idle":
			u.anim = "idle"
			if u.timer <= 0.0:
				if a.g.sky.raining:
					a.shelter(u)
				elif u.age == 0:
					_child(u, t)
				else:
					_elder(u, t)
		"go":
			u.anim = ("child_skip" if u.serial % 2 == 0 else "walk") if u.age == 0 else "walk"
			if a.step(u, dt):
				u.state = "there"
		"there":
			u.anim = "idle"
			var s: Scene = _of.get(u)
			if s == null:
				u.state = "idle"
				u.timer = 0.5
		"shelter":
			a._sheltering(u, dt)
		"mk_go", "mk_at", "mk_home":   # at market, there or back
			a.g.selling.step(u, dt)
		"play", "tag", "school":
			if not _of.has(u):
				u.state = "idle"
				u.timer = 0.4
		_:
			u.state = "idle"
			u.timer = 0.5

func _free(u: Agents.Unit) -> bool:
	return u.state == "idle" and not u.led and u.director == null and u.node.visible and not _of.has(u)

func _mates(u: Agents.Unit, age: int, n: int, r := 9.0) -> Array:
	var out: Array = []
	for m in a.kin:
		if m != u and m.age == age and _free(m) and m.pos.distance_squared_to(u.pos) < r * r:
			out.append(m)
			if out.size() >= n:
				break
	return out

func _child(u: Agents.Unit, t: float) -> void:
	if t > CALL and t < 0.9:
		_alone(u, "look_up 5 f45", 0.8)
		return
	if _watch(u):
		return
	if t > 0.06 and t < 0.42 and _school(u):
		return
	var base := a.g.door(u.home)
	var near := _mates(u, 0, 3)
	var c := a.open_near(base if near.is_empty() else ((near[0] as Agents.Unit).pos + u.pos) * 0.5, 4.0)
	if c == Vector2.INF:
		u.timer = 4.0
		return
	var r := randf()
	if near.size() >= 1 and r < 0.8:
		var two: Array = [u, near[0]]
		if r < 0.28 and not (Gorge.on and Gorge.dist(c.x, c.y) < 1.6):   # (nobody plays tag at the edge of a gorge)
			var all: Array = [u]
			all.append_array(near)
			_begin("tag", all, c, [], [], randf_range(22.0, 34.0))
		elif r < 0.45:
			_begin("congkak", two, c, [Vector2(-0.186, 0), Vector2(0.186, 0)], ["congkak 60 f90 clk=1", "congkak_b 60 f-90 clk=1"], 48.0)
		elif r < 0.62:
			_begin("sepak", two, c, [Vector2(-0.341, 0.0), Vector2(0.341, 0.0)], ["sepak 40 f90 clk=1", "sepak_b 40 f-90 clk=1"], 26.0)
		elif near.size() >= 2 and r < 0.7:
			var three: Array = [u, near[0], near[1]]
			_begin("hide", three, c, [Vector2.ZERO, Vector2(1.0, 0.5), Vector2(-0.4, 1.1)], ["hide_count 22 f200", "squat 22 f30", "squat 22 f80"], 22.0)
		else:
			_begin("talk", two, c, [Vector2(-0.17, 0), Vector2(0.17, 0)], ["talk 20 f90", "laugh 20 f-90"], 14.0)
		return
	match int(r * 60.0) % 6:
		0: _begin("kite", [u], c, [Vector2.ZERO], ["kite 36 f225"], 36.0)
		1: _begin("top", [u], c, [Vector2.ZERO], ["gasing 33 f50"], 33.0)
		2: _begin("stones", [u], c, [Vector2.ZERO], ["batu_seremban 25 f45 seat=floor"], 25.0)
		3: _begin("rope", [u], c, [Vector2.ZERO], ["skip_rope 18 f45"], 18.0)
		4: _begin("marbles", [u], c, [Vector2.ZERO], ["marbles 24 f45"], 24.0)
		5: _begin("cat", [u], c, [Vector2.ZERO], ["cat_play 27 f45"], 27.0)

const BY_DOOR := ["doze 16 prop2=stool_low f45", "sit_bench 16 prop2=stool_low f45", "ketupat_weave 24 seat=floor f45", "drink 8.4 f50", "look_up 5 f45", "feed 9 f50", "net_mend 18 seat=floor f50", "sweep 9.6 f60", "swat_sit 20 prop2=stool_low f45"]

func _elder(u: Agents.Unit, t: float) -> void:
	if a.g.homewater.send(u):   # the house jar is low
		return
	if (t < 0.49 or t > 0.6) and _watch(u):
		return
	# towards evening: somebody sees to the lamps, the rest call the children in
	if t > 0.49 and t < 0.6:
		var l := _next_lamp(u)
		if l != null:
			_lamps[l] = a.g.day
			_begin("lamp", [u], a.g.door(l), [Vector2.ZERO], ["lamp_up 7 f%d" % int(rad_to_deg(_toward(a.g.door(l), l)))], 7.0)
			return
		if t > CALL - 0.02:
			_begin("call", [u], a.g.door(u.home), [Vector2.ZERO], ["call_in 9 f45"], 9.0)
			return
	var c := a.open_near(a.g.door(u.home), 1.6)
	if c == Vector2.INF:
		c = a.g.door(u.home)
	var old := _mates(u, 2, 1, 11.0)
	if not old.is_empty() and randf() < 0.6:
		if randf() < 0.3:
			_begin("congkak", [u, old[0]], c, [Vector2(-0.3, 0), Vector2(0.3, 0)], ["congkak 60 f90 clk=1", "congkak_b 60 f-90 clk=1"], 60.0)
		else:
			_begin("chat", [u, old[0]], c, [Vector2(-0.2, 0.04), Vector2(0.2, 0)], ["@talk 60 f70 prop2=stool_low seat=stool", "@talk 60 f-30 prop2=stool_low seat=stool"], randf_range(26.0, 44.0))
		return
	_alone(u, BY_DOOR[(u.serial + int(a.clock * 0.07)) % BY_DOOR.size()], 1.6)

func _toward(p: Vector2, b: Game.Bld) -> float:
	var d := Vector2(b.i + b.w() * 0.5, b.j + b.d() * 0.5) - p
	return atan2(d.x, d.y)

func _next_lamp(u: Agents.Unit) -> Game.Bld:
	if a.g.day_life.on():   # (somebody goes round with a light: DayLife)
		return null
	var best: Game.Bld = null
	var bd := 14.0
	for b in a.g.blds:
		if b.id != "pelita" or int(_lamps.get(b, -1)) == a.g.day:
			continue
		var d := u.pos.distance_to(Vector2(b.i + 0.5, b.j + 0.5))
		if d < bd:
			bd = d
			best = b
	return best

func _alone(u: Agents.Unit, line: String, r: float) -> void:
	var c := a.open_near(a.g.door(u.home), r) if u.home != null else u.pos
	if c == Vector2.INF:
		c = a.g.door(u.home)
	_begin("alone", [u], c, [Vector2.ZERO], [line], float(line.get_slice(" ", 1)))

# ---------- onlookers ----------

## A celebration close by: run over and watch (Crowd finds the place). Old people come too, at their own pace.
func _watch(u: Agents.Unit) -> bool:
	var w: Array = a.crowd.for_child(u)
	if w.is_empty():
		return false
	var s := Scene.new()
	s.what = "watch"
	s.who = [u]
	s.at = PackedVector2Array([w[0]])
	var f := int(rad_to_deg(float(w[1])))
	var sh := a.crowd.show(u.look)
	s.beats = [Life.chore(["%s 60 f%d" % ["idle" if sh != null and sh.solemn else "watch", f]], 0)]   # (what they do as they watch: see _run)
	s.secs = randf_range(18.0, 30.0)
	s.mid = w[0]
	_send(s, Vector2.INF)
	return true

func watching(u: Agents.Unit) -> bool:
	return _of.has(u) and (_of[u] as Scene).what == "watch"

# ---------- school ----------

const PUPIL := [Vector2(0.89, 1.38), Vector2(1.23, 1.38), Vector2(1.57, 1.38), Vector2(0.89, 1.7), Vector2(1.23, 1.7), Vector2(1.57, 1.7)]   # stand: behind their book-rests
var _desks := {}

## Sit in on a lesson when the teacher is at the board and a mat is free.
func _school(u: Agents.Unit) -> bool:
	if a.on_holiday(u):
		return false
	for b in a.g.blds:
		if b.id != "sekolah" or not b.staffed() or u.pos.distance_to(Vector2(b.i, b.j)) > 16.0:
			continue
		for k in PUPIL.size():
			var key := b.uid * 10 + k
			var had: Agents.Unit = _desks.get(key)
			if had != null and _of.has(had) and (_of[had] as Scene).what == "school" and not had.gone:
				continue
			_desks[key] = u
			var s := Scene.new()
			s.what = "school"
			s.who = [u]
			s.at = PackedVector2Array([a._world(b, PUPIL[k].x, PUPIL[k].y)])
			s.beats = [Life.chore(["study 60 f%d seat=floor" % int(rad_to_deg(a.yaw(a._dir(b, -PI * 0.5 + 0.35))))], 0)]
			s.secs = randf_range(70.0, 110.0)
			s.mid = Vector2(b.i, b.j)
			_send(s, a.g.door(b))
			return true
	return false

## How many children sit at the lesson in a school just now (not those still on their way).
func pupils(b: Game.Bld) -> int:
	var n := 0
	for k in PUPIL.size():
		var u: Agents.Unit = _desks.get(b.uid * 10 + k)
		if u != null and _of.has(u) and (_of[u] as Scene).what == "school" and not u.gone and u.pos.distance_to(a._world(b, PUPIL[k].x, PUPIL[k].y)) < 0.25:
			n += 1
	return n

# ---------- scenes ----------

func _begin(what: String, who: Array, c: Vector2, at: Array, lines: Array, secs: float) -> void:
	var s := Scene.new()
	s.what = what
	s.who = who
	s.mid = c
	s.secs = secs
	s.dir = 1.0 if randf() < 0.5 else -1.0
	for k in who.size():
		if what == "tag":
			s.at.append(c + Vector2(sin(k * 1.4), cos(k * 1.4)) * 0.6)
			s.beats.append(null)
		else:
			s.at.append(a.apart(who[k], c + at[k], s.at))   # stand
			var line: String = lines[k]
			s.beats.append(Life.chore([line.trim_prefix("@")], 0))
	_send(s, Vector2.INF)

func _send(s: Scene, by: Vector2) -> void:
	scenes.append(s)
	for k in s.who.size():
		var u: Agents.Unit = s.who[k]
		_of[u] = s
		u.state = "go"
		u.beat = null
		u.lift = 0.0
		u.speed = 0.95 if u.age == 0 else 0.55
		if by != Vector2.INF:
			a.go(u, by)
			var b: Game.Bld = a.g.occ.get(a._tile(s.at[k]))   # stand
			if b != null:
				u.path.append_array(a.indoors(b, by, s.at[k]))
			else:
				u.path.append(s.at[k])
		else:
			a.go(u, s.at[k])

func _leave_scene(u: Agents.Unit) -> void:
	var s: Scene = _of.get(u)
	if s != null:
		_end(s)

func _end(s: Scene) -> void:
	scenes.erase(s)
	for u: Agents.Unit in s.who:
		_of.erase(u)
		u.beat = null
		u.clocked = false
		u.lift = 0.0
		if not u.led and u.state != "sleep" and u.state != "home":
			u.state = "idle"
			u.timer = randf_range(0.6, 2.4)

func _run(s: Scene, dt: float) -> void:
	if a.g.sky.raining and s.what != "school" and s.what != "lamp":
		_end(s)
		return
	if not s.on:
		var all := true
		for k in s.who.size():
			var u: Agents.Unit = s.who[k]
			if u.led or u.gone:
				_end(s)
				return
			if u.state != "there":
				all = false
			elif s.beats[k] != null:
				var f: float = (s.beats[k] as Life.Beat).face
				a._face(u, Vector2(sin(f), cos(f)), dt)
		if not all:
			return
		s.on = true
		for k in s.who.size():
			var u: Agents.Unit = s.who[k]
			u.beat = s.beats[k]
			u.walking = false
			u.state = "tag" if s.what == "tag" else ("school" if s.what == "school" else "play")
	s.secs -= dt
	for k in s.who.size():
		var u: Agents.Unit = s.who[k]
		if u.led or u.gone or not (u.state in ["tag", "play", "school"]):
			_end(s)
			return
		if s.what == "tag":
			_tag(s, u, k, dt)
			continue
		var b: Life.Beat = s.beats[k]
		u.anim = b.anim
		if s.what == "watch" and b.anim == "watch":
			# children clap, laugh and wave by turns, each in their own time; the old look on and clap now and then
			var turn := int((u.at + u.serial * 3.7) / 3.0) + u.serial
			if u.age == 0:
				u.anim = ["watch", "clap", "watch", "laugh", "watch", "wave"][turn % 6]
			elif turn % 5 == 2:
				u.anim = "clap"
		elif s.what == "chat" or s.what == "talk":
			u.anim = a.said(int(s.mid.x * 31.0 + s.mid.y * 17.0), k)
		elif s.what == "school":
			u.lift = 0.29
			# the lesson goes round: reading, reciting all together, listening, a question (a hand or two go up),
			# reciting, and reading again, when one nods off and another whispers
			var turn := int(a.clock / 8.0) % 6
			var me := (u.serial + int(a.clock / 48.0)) % 6
			u.anim = ["study", "pupil_recite", "listen", "study", "pupil_recite", "study"][turn]
			if turn == 3 and me % 3 == 0:
				u.anim = "pupil_hand"
			elif turn == 5 and me == 1:
				u.anim = "pupil_doze"
			elif (turn == 5 and me == 2) or (turn == 0 and me == 4):
				u.anim = "pupil_whisper"
		elif s.what == "hide" and s.secs < 8.0:
			u.anim = "laugh"
		if s.what == "hide" and k == 0 and s.secs < 8.0:
			a._face(u, s.at[1] - u.pos, dt)
		else:
			a._face(u, Vector2(sin(b.face), cos(b.face)), dt)
	if s.secs <= 0.0:
		_end(s)

## Round and round after one another; the last one is "it" and stretches out a hand.
func _tag(s: Scene, u: Agents.Unit, k: int, dt: float) -> void:
	var th := a.clock * 1.55 * s.dir - k * 0.95 * s.dir
	var r := 0.62 + 0.16 * sin(th * 1.7 + s.mid.x) + 0.05 * k
	var goal := a.clear_spot(s.mid + Vector2(sin(th), cos(th)) * r, 2, 7)   # stand
	var d := goal - u.pos
	var mv := minf(d.length(), 1.5 * dt)
	if Gorge.on and Gorge.dist(u.pos.x + d.x, u.pos.y + d.y) < 0.2:   # (never over the edge)
		mv = 0.0
	if d.length_squared() > 0.00001:
		u.pos += d.normalized() * mv
		a._face(u, d, dt)
	u.vel = mv / maxf(dt, 0.001)
	u.anim = "tag" if k == s.who.size() - 1 and s.who.size() > 1 else "run"

# ---------- cats and hens ----------

func _pets(dt: float) -> void:
	if Agents.HEADLESS or a.rig == null:
		return
	_pet_t -= dt
	if _pet_t <= 0.0:
		_pet_t = 6.0
		_stock()
	var far := a.rig.zoom > 17.0
	var night := a.g.sky.is_night()
	for p in pets:
		p.node.visible = not far and not p.held and (p.cat or not night)
		if not p.node.visible:
			continue
		p.timer -= dt
		p.at += dt
		if p.cat and (p.after == null or p.after.state != "haul" or p.after.cargo != "ikan"):
			p.after = null
		if p.after != null:
			p.to = p.after.pos - Vector2(sin(p.after.node.rotation.y), cos(p.after.node.rotation.y)) * 0.45
			p.speed = 1.0 if p.pos.distance_to(p.to) > 0.12 else 0.0
			p.nap = 0.0
			p.tag = null
		elif p.cat and _cat_ways(p, dt):
			pass   # asleep, stretching or trailing somebody
		elif p.timer <= 0.0:
			p.timer = randf_range(3.0, 9.0)
			var q := p.home + Vector2(randf_range(-0.9, 0.9), randf_range(-0.9, 0.9))
			if _ground(q):
				p.to = q
				p.speed = 0.45 if p.cat else 0.4
			if p.cat:
				for u in a.folk:
					if u.state == "haul" and u.cargo == "ikan" and u.pos.distance_squared_to(p.pos) < 9.0:
						p.after = u
		if not p.cat and p.speed < 1.0:   # hens scatter from under people's feet
			for u in a._crowd:
				if u.vel > 0.05 and u.pos.distance_squared_to(p.pos) < 0.16:
					var away := p.pos + (p.pos - u.pos).normalized().rotated(randf_range(-0.6, 0.6)) * 0.8
					if _ground(away):
						p.to = away
						p.speed = 1.6
						if a.sfx != null and randf() < 0.3:
							a.sfx.play_at("hens", p.node.position, 0.5)
		var d := p.to - p.pos
		var going := 0.0
		if p.speed > 0.0 and d.length() > 0.03:
			var step := d.normalized() * minf(d.length(), p.speed * dt)
			if _ground(p.pos + step):
				p.pos += step
				going = p.speed
				p.node.rotation.y = lerp_angle(p.node.rotation.y, atan2(d.x, d.y), minf(1.0, dt * 8.0))
			else:
				p.to = p.pos
		else:
			p.speed = 0.0
		p.node.position = Vector3(p.pos.x, a.ground_y(p.pos), p.pos.y)
		if p.cat:
			Cat.pose(p.node, going, p.at, 1 if p.nap > 0.0 else (2 if p.long > 0.0 else 0), p.look)
		else:
			Chars.pose_animal(p.node, going, p.at)

var _cat_rng := RandomNumberGenerator.new()   # the cats' own dice (the kampung's luck is not theirs to throw)

## What a cat does besides sitting and going after fish: a nap curled up beside the step in the heat of the day and at
## night, a long stretch when it wakes, a few steps after somebody who walks by, a look at whoever passes. Asleep, it
## gets up and out of the way when somebody all but steps on it. True while it is busy with one of these.
func _cat_ways(p: Pet, dt: float) -> bool:
	var who := _walker_near(p.pos, 1.2)
	p.look = 9.0
	if p.nap_at != Vector2.INF:   # on its way to the place beside the step
		if p.speed > 0.0 and p.pos.distance_to(p.nap_at) > 0.05:
			return false
		p.nap_at = Vector2.INF
		p.nap = _cat_rng.randf_range(18.0, 45.0)
		p.did["nap"] = int(p.did.get("nap", 0)) + 1
	if p.nap > 0.0:
		p.nap -= dt
		p.speed = 0.0
		if who != null and who.pos.distance_squared_to(p.pos) < 0.09:   # under somebody's feet: up and aside
			p.nap = 0.0
			var away := p.pos + (p.pos - who.pos).normalized().rotated(0.5) * 0.5
			if _ground(away):
				p.to = away
				p.speed = 0.9
			p.did["aside"] = int(p.did.get("aside", 0)) + 1
			return false
		if p.nap <= 0.0:
			p.long = 1.8
		return true
	if p.long > 0.0:
		p.long -= dt
		p.speed = 0.0
		if p.long <= 0.0:
			p.did["stretch"] = int(p.did.get("stretch", 0)) + 1
		return true
	if p.tag != null:
		p.tag_t -= dt
		var u := p.tag
		if p.tag_t <= 0.0 or u.gone or u.dead or u.node == null or not is_instance_valid(u.node) or not u.node.visible or u.pos.distance_to(p.home) > 4.5 or u.pos.distance_to(p.pos) > 2.5:
			p.tag = null
			p.to = p.home   # enough: back to its own door
			p.speed = 0.5
			p.timer = 6.0
			return false
		p.to = u.pos - Vector2(sin(u.node.rotation.y), cos(u.node.rotation.y)) * 0.5
		p.speed = 0.85 if p.pos.distance_to(p.to) > 0.15 else 0.0
		return true
	if who != null and p.speed <= 0.0:
		var d := who.pos - p.pos
		p.look = wrapf(atan2(d.x, d.y) - p.node.rotation.y, -PI, PI)
	if p.timer > 0.0 or p.speed > 0.0:
		return false
	var t: float = a.g.sky.t
	var r := _cat_rng.randf()
	if r < (0.45 if (t > 0.17 and t < 0.38) or t > 0.6 else 0.12) and p.pos.distance_to(p.home) < 1.0 and (who == null or who.pos.distance_to(p.pos) > 0.5):
		for side: float in [0.4, -0.4]:   # beside the step, not on it: people go in and out there
			var q := p.home + Vector2(side, 0.12)
			if _ground(q):
				p.nap_at = q
				p.to = q
				p.speed = 0.45
				p.timer = 9.0
				return false
		return false
	if r > 0.75 and who != null and who.vel > 0.3 and who.director == null and t < 0.56:
		p.tag = who
		p.tag_t = _cat_rng.randf_range(4.0, 8.0)
		p.did["trail"] = int(p.did.get("trail", 0)) + 1
		return true
	return false

## Somebody on their feet within r of a point (null: nobody).
func _walker_near(at: Vector2, r: float) -> Agents.Unit:
	var best: Agents.Unit = null
	var bd := r * r
	for u in a._crowd:
		var d := u.pos.distance_squared_to(at)
		if d < bd and not u.lying:
			bd = d
			best = u
	return best

func _ground(q: Vector2) -> bool:
	return not a.g.grid.is_point_solid(a._tile(q)) and a.g.terrain.bars(q, 0.05).is_empty()   # stand

## Keep a few hens about the houses and a cat or two by the jetty, the warung or somebody's door. (None at the Livestock
## Pen: its yard is the buffalo's alone.)
func _stock() -> void:
	var yards: Array[Vector2] = []
	var sills: Array[Vector2] = []
	for b in a.g.blds:
		if b.id in ["rumah", "rumah_panjang"]:
			yards.append(a.g.door(b))
		if b.id == "jeti":
			sills.push_front(a.g.door(b))   # (the first cat is the jetty's: it waits there for the boats)
		elif b.id in ["warung", "rumah", "kedai"]:
			sills.append(a.g.door(b))
	var hens := 0
	var cats := 0
	for p in pets:
		if p.cat:
			cats += 1
		else:
			hens += 1
	while hens < mini(HENS, yards.size() * 2):
		_pet(yards[(hens / 2 * 3) % yards.size()], false)
		hens += 1
	while cats < mini(CATS, (sills.size() + 1) / 2):
		_pet(sills[(cats * 2) % sills.size()], true)
		cats += 1

func _pet(at: Vector2, cat: bool) -> void:
	var p := Pet.new()
	p.cat = cat
	p.home = at
	p.pos = at + Vector2(randf_range(-0.3, 0.3), randf_range(-0.2, 0.3))
	if not _ground(p.pos):
		p.pos = at
	p.to = p.pos
	p.node = Cat.make(pets.size()) if cat else Chars.make_animal("ayam")
	p.node.rotation.y = randf() * TAU
	if not cat:
		p.node.scale = Vector3.ONE * 0.9
	a.add_child(p.node)
	pets.append(p)

func cat_near(at: Vector2, r: float) -> Pet:
	for p in pets:
		if p.cat and not p.held and p.pos.distance_to(at) < r:
			return p
	return null
