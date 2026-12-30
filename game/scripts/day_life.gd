class_name DayLife
extends Node3D
## The hour of the day, told by what people do. Five scenes a day, each on top of everything that goes on anyhow:
##   first light   one kitchen after another smokes (DayLamps); the cocks crow from a fence or a ridge; the old and the
##                 children come out one by one: a stretch, the face washed at the jar, the yard swept, the hens fed
##   noon          in the fields, at the mine and in the woodcutters' camp a few of each crew at a time sit down in the
##                 shade with a meal in a leaf, a drink and a nap under the hat; the old sit on their verandahs; the
##                 buffalo lies in its wallow (Kerbau asks noon())
##   dusk          somebody comes to each door with a light, a lamplighter goes from one lamp of the paths to the next
##                 (DayLamps shows which are lit)
##   evening       a fire near the homes, first of all at a Campfire: an elder tells a story with both hands, they lean
##                 in, laugh, a child falls asleep on a lap; the last few stay by the embers
##   night         one of them takes a torch and goes round
## (The afternoon is Kin's, WaterPlay's, BoatTrips', Market's and Sports': games, water, boats, the market.)
##
## It is there to be looked at. Nothing of it is a need, a task or a number, and nothing of it is in the save: who loads
## a game in the middle of a scene finds people going on with their day, and the scene begins again if it is its hour.
## What the kampung makes does not change: whoever rests at noon counts as at work, as in any pause between two things to
## do (the rest of the crew keeps the work going, and a load that must go is carried by them); a woodcutter's rest is
## made up for at the next logs. Everybody else in a scene is off duty.
## People are borrowed the way a festival borrows them (Agents.Unit.director). Rain, a storm, a feast, a funeral, a raid
## and the tiger come first: every scene is given up at once.
## Off in the short runs (Cabaran). Its dice are its own: the kampung's luck is not touched.

const DAWN := [0.955, 0.045]     # first light: the first come out, the last begin
const NOON := [0.198, 0.28]     # the first sit down, the last
const PORCH := [0.19, 0.27]
const LAMPS := [0.484, 0.558]    # somebody sets out with a light
const FIRE := [0.516, 0.578]     # a fire is lit: not before, not after
const TALE_ON := 14.0            # seconds after the fire is lit at which the story begins, whoever is still on the way
const KIDS_HOME := 0.59          # the children are taken home (Kin.ALL_IN)
const ALL_HOME := 0.609          # everybody goes, a little before bedtime (D.SLEEP_AT)...
const LAST_OWL := 0.664          # ...but a few stay by the embers so long
const EMBERS_OUT := 0.7
const WATCH := [0.632, 0.72]     # the round of the watch
const OWLS := 3
const OPEN := ["sawah", "kebun", "ladang", "lombong"]   # work under the open sky
const BACK_BY := 0.353          # by then whoever rested at noon is at work again: a rest there is no more time for is not begun
const REACH := 5                 # tiles from the plot to the shade
const REST_SECS := 32.4         # what they do in the shade takes so long at the most (_sit_down)
const BREAK := 15.0              # a woodcutter's rest, seconds
## Where a tree or a wall stands from a place that lies in its shade when the sun is high (it stands in the west of the map), and how much less good each is.
const SHADES := {Vector2i(-1, 0): 0.0, Vector2i(-1, 1): 1.0, Vector2i(-1, -1): 1.2, Vector2i(0, -1): 2.0}
const RING := 0.74               # from the fire to those round it

## What is said over their heads (Says: the "scene" they are in). [中文, English, Bahasa Melayu]
const WORDS := {
	"day_dawn": [
		["天亮了，伸个懒腰。", "Morning. One good stretch first.", "Dah siang. Menggeliat dulu."],
		["水真凉，人都醒了！", "Cold water! Now I am awake.", "Sejuknya air! Terus segar."],
		["听，公鸡又叫了。", "Listen, the cock again.", "Dengar, ayam berkokok lagi."],
	],
	"day_noon": [
		["日头正高，歇一会儿。", "The sun is right overhead. A little rest.", "Matahari tegak. Rehat sekejap."],
		["叶子包的饭最香。", "Nothing beats rice from a leaf.", "Nasi bungkus daun memang sedap."],
		["帽子一盖，眯一下。", "Hat over the face, eyes shut.", "Tutup muka dengan topi, lelap sekejap."],
		["树下好凉快。", "It is cool under this tree.", "Redup betul bawah pokok ini."],
	],
	"day_lamp": [
		["点上灯，家就暖了。", "With the lamp lit, it feels like home.", "Pasang pelita, rumah terasa hangat."],
		["一盏一盏，慢慢来。", "One lamp, then the next.", "Satu demi satu pelita."],
		["小心风，别吹灭了。", "Mind the wind, little flame.", "Jaga angin, jangan padam."],
	],
	"day_tale": [
		["从前，有一只聪明的鼠鹿……", "Once there was a clever mousedeer...", "Pada zaman dahulu, ada seekor kancil..."],
		["嘘……它来了！", "Hush... here it comes!", "Syy... dia datang!"],
		["有这么大！", "It was as big as this!", "Besarnya macam ini!"],
	],
	"day_hear": [
		["后来呢？后来呢？", "And then? And then?", "Lepas itu? Lepas itu?"],
		["再讲一个！", "Tell another one!", "Cerita satu lagi!"],
		["这个故事我爷爷也讲过。", "My grandfather told this one too.", "Datuk saya pun pernah cerita."],
	],
	"day_lap": [
		["嘘，睡着了。", "Hush, fast asleep.", "Syy, dah tidur."],
	],
	"day_owl": [
		["火还红着，再坐一会儿。", "The embers are still red. A little longer.", "Bara masih merah. Duduk sekejap lagi."],
	],
	"day_watch": [
		["巡一圈，大家安心睡。", "Once round, so that all sleep well.", "Ronda sekali, semua tidur lena."],
	],
}

class Step:
	var at := Vector2.ZERO
	var look := Vector2.INF      # what they turn to (INF: to whoever looks on)
	var beat: Life.Beat
	var secs := 4.0
	var on: Callable             # what comes of it, `mark` seconds in
	var mark := 1.4
	var via := PackedVector2Array()   # the last of the way there, exactly so (up the steps of a house)

class Mem:
	var u: Agents.Unit
	var steps: Array[Step] = []
	var i := 0
	var t := 0.0
	var here := false
	var most := 30.0
	var told := false
	var gone := false
	var walk := "walk"
	var role := ""
	var porch: Game.Bld          # on whose verandah
	var last := -1               # the step that takes them away again

class Scene:
	var kind := ""
	var home: Game.Bld
	var mem: Array[Mem] = []
	var age := 0.0
	var mid := Vector2.ZERO
	var going := false
	# the fire
	var called: Array = []       # who is still to set out for it: [who, the step, the part]
	var at: Game.Bld             # the Campfire it is told at (null: a fire of its own)
	var things: Node3D
	var flame: MeshInstance3D
	var embers: CPUParticles3D
	var light: OmniLight3D
	var burn := 0.0
	var lit := -1.0              # seconds since it was lit
	var tale := -1.0             # seconds of the story
	var asleep := false

## Somebody of a crew, resting.
class Rest:
	var u: Agents.Unit
	var b: Game.Bld
	var spot := Vector2.ZERO
	var look := Vector2.ZERO
	var path := PackedVector2Array()
	var st := 0                  # 0 on the way there, 1 resting, 2 on the way back
	var t := 0.0
	var i := 0
	var beats: Array = []
	var lift := 0.0
	var perch := 0.0

## A cock on a fence or a ridge.
class Cock:
	var node: Node3D
	var t := 0.0
	var yaw := 0.0

static var off := false      # a review with the hours as they were before (--dayrhythm=off)

var _mist: MeshInstance3D
var _hunt := {}        # the search for the ground of a fire, while it lasts
var _sought := 0       # how many of them have been looked for this evening
var _mist_sig := 0
static var prof := [0, 0, 0, 0, 0]   # reviews: the longest step of the lamps, of the planning and of the people, all of them together, how many (microseconds)
static var show := false     # reviews and checks: the cocks and the like though nobody looks on

var g: Game
var main: Node
var lamps: DayLamps
var rng := RandomNumberGenerator.new()
var scenes: Array[Scene] = []
var hold := ""               # reviews and checks: only this kind of scene
var _rest := {}              # Unit -> Rest
var _rested := {}            # pid -> day
var _owed := {}              # pid -> seconds a woodcutter still makes up for
var _nap := {}               # Unit -> seconds of rest by the logs that are left
var _done := {}              # what has been this day: "dawn:uid" ...
var _claim := {}             # uid of a building whose lamp somebody is on the way to
var _shade := {}             # building -> its spots
var _shade_sig := -1
var _ground := {}            # the open ground for a fire: number -> Vector2
var _cocks: Array[Cock] = []
var _slow := 0.0
var _clock := 0.0
var _day := -1
# for the check and the reviews
var tally := {"dawn": 0, "rest": 0, "rest_secs": 0.0, "rest_paid": 0.0, "porch": 0, "lamp": 0, "path_lamp": 0, "fire": 0, "tale": 0.0, "lap": 0, "watch": 0, "owed": 0.0, "lost": 0}
var why := ""

static func open(game: Game) -> DayLife:
	var d := DayLife.new()
	d.name = "DayLife"
	d.g = game
	d.lamps = DayLamps.new(game)
	d.rng.seed = 60961
	for a: String in OS.get_cmdline_user_args():
		if a == "--dayrhythm=off":
			off = true
	game.add_child(d)
	return d

func on() -> bool:
	return not off and g.run == null

## Why no scene may be on just now ("" = nothing in the way). What is bigger comes first.
func shut() -> String:
	if not on():
		return "off"
	if g.sky.raining or g.sky.heavy or g.sky.rain_strength > 0.2:
		return "rain"
	if g.haz != null and (g.haz.storm > 0.0 or g.haz.level > 0.0):
		return "storm"
	if g.agents.has_foe():
		return "raid"
	if g.tiger_cd >= 0.0:
		return "tiger"
	if g.fest != null:
		if g.fest.events != null and (g.fest.events.burial != null or (str(g.fest.events.now.get("kind", "")) == "funeral" and int(g.fest.events.now.get("day", -1)) == g.day)):
			return "funeral"
		if not g.fest.today.is_empty() and not g.fest.acts.is_empty():
			return "feast"
	return ""

static func between(t: float, h: Array) -> bool:
	return t >= float(h[0]) and t <= float(h[1]) if float(h[0]) < float(h[1]) else t >= float(h[0]) or t <= float(h[1])

## The hour at which the buffalo goes down into its wallow and lies there (Kerbau).
func noon() -> bool:
	return on() and g.sky.t > 0.2 and g.sky.t < 0.3

func few() -> bool:
	return Prefs.low

# ---------- the step ----------

func tick(dt: float) -> void:
	if g == null or g.loading:
		return
	if main == null:
		main = g.get_parent()
	var t0 := Time.get_ticks_usec()
	lamps.tick(dt, on())
	var t1 := Time.get_ticks_usec()
	_clock += dt
	_slow -= dt
	if _slow <= 0.0:
		_slow = 1.0
		why = shut()
		_plan()
		_haze()
	_scout()
	var t2 := Time.get_ticks_usec()
	_people(dt)
	var t3 := Time.get_ticks_usec()
	prof[0] = maxi(prof[0], t1 - t0)
	prof[1] = maxi(prof[1], t2 - t1)
	prof[2] = maxi(prof[2], t3 - t2)
	prof[3] += t3 - t0
	prof[4] += 1

## The low mist of first light among the homes: one drawing of soft puffs for all of them (Fx's own, with its material,
## so Saver is without it), a little higher every moment until it is gone.
func _haze() -> void:
	var due := on() and g.sky.dawn > 0.02
	if not due or main == null or main.fx == null:
		if _mist != null and is_instance_valid(_mist):
			_mist.visible = false
		return
	if _mist == null or not is_instance_valid(_mist):
		_mist = MeshInstance3D.new()
		_mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		main.fx.add_child(_mist)
		_mist_sig = 0
	var homes: Array = g.blds.filter(func(b: Game.Bld) -> bool: return b.id == "rumah" or b.id == "rumah_panjang" or b.id == "balai")
	var sig := homes.size()
	for b: Game.Bld in homes:
		sig = (sig * 31 + b.i * 41 + b.j * 1291) & 0xffffffff
	if sig != _mist_sig:
		_mist_sig = sig
		var pos := PackedVector3Array()
		var sz := PackedFloat32Array()
		for b: Game.Bld in homes.slice(0, 18):
			for k in 3:
				var a := TAU * (k / 3.0 + DayLamps.own(b, 11))
				var c := Vector2(b.i + b.w() * 0.5, b.j + b.d() * 0.5) + Vector2.from_angle(a) * (b.w() * 0.5 + 0.7)
				pos.append(Vector3(c.x, 0.26, c.y))
				sz.append(0.9 + 0.5 * DayLamps.own(b, 12 + k))
		_mist.mesh = null if pos.is_empty() else Fx._puffs(pos, sz, Fx._mist, AABB(Vector3(-4, -1, -4), Vector3(Terrain.N + 8, 5, Terrain.N + 8)))
	_mist.visible = true
	_mist.position.y = 0.5 * clampf(((g.sky.t if g.sky.t < 0.5 else g.sky.t - 1.0) + 0.02) / 0.12, 0.0, 1.0)

func _people(dt: float) -> void:
	for sc: Scene in scenes.duplicate():
		if not sc.called.is_empty():
			var e: Array = sc.called.pop_front()
			if not sc.going and why == "" and at_ease(e[0]):
				_join(sc, e[0], [e[1]], "walk", e[2])
		_run(sc, dt)
	for u: Agents.Unit in _rest.keys():   # called away in the middle of it: a load to share, a foe, the evening
		var r: Rest = _rest[u]
		if u.gone or not is_instance_valid(u.node) or u.state != "work" or u.work != r.b or u.director != null or u.led:
			_rest.erase(u)
			if not u.gone and is_instance_valid(u.node):
				u.perch_y = 0.0 if u.state != "work" else u.perch_y
	for u: Agents.Unit in _nap.keys():
		_nap[u] = float(_nap[u]) - dt
		if float(_nap[u]) <= 0.0 or u.state != "log" or why != "":
			_nap.erase(u)
	_crow(dt)

## Everything is given up: another kampung, a short run.
func clear() -> void:
	for sc: Scene in scenes:
		for m: Mem in sc.mem:
			m.gone = true
		if is_instance_valid(sc.things):
			sc.things.queue_free()
	scenes.clear()
	for c: Cock in _cocks:
		c.node.queue_free()
	_cocks.clear()
	for d: Dictionary in [_rest, _rested, _owed, _nap, _done, _claim, _shade, _ground]:
		d.clear()
	_hunt = {}
	_sought = 0
	_shade_sig = -1
	_day = -1
	lamps.clear()

func _plan() -> void:
	if not on():
		if not scenes.is_empty() or not _rest.is_empty():
			_stop_all()
		return
	var t := g.sky.t
	if _day != g.day and t > 0.9 or (_day != g.day and _day < 0):
		_day = g.day
	if t > 0.72 and t < 0.94 and not _done.is_empty():
		_done.clear()
		_claim.clear()
		_ground.clear()
		_hunt = {}
		_sought = 0
	if why != "":
		_stop_all()
		return
	var sig := g.blds.size()
	for b in g.blds:
		sig = (sig * 31 + b.uid * 7 + b.i * 41 + b.j * 1291) & 0xffffffff
	if sig != _shade_sig:
		_shade_sig = sig
		_shade.clear()
		_ground.clear()
	if hold != "" and hold != "all":
		match hold:
			"dawn": if between(t, DAWN): _plan_dawn()
			"noon": if between(t, NOON): _plan_noon()
			"lamps": if between(t, LAMPS): _plan_lamps()
			"fire": if between(t, FIRE): _plan_fire()
		return
	if between(t, DAWN):
		_plan_dawn()
	if t > 0.165 and t < NOON[1]:
		_plan_noon()
	if between(t, PORCH):
		_plan_porch()
	if between(t, LAMPS):
		_plan_lamps()
	if between(t, FIRE):
		_plan_fire()
	if between(t, WATCH):
		_plan_watch()

## Something bigger is on: everybody gets up and goes, at once.
func _stop_all() -> void:
	for sc: Scene in scenes:
		if sc.kind == "watch" and why == "":
			continue
		sc.going = true
	for u: Agents.Unit in _rest:
		var r: Rest = _rest[u]
		if r.st < 2:
			_back(r)

# ---------- people ----------

func _me(u: Agents.Unit) -> bool:
	return g.bonds != null and g.bonds.is_me(u)

## Is this one free just now?
func at_ease(u: Agents.Unit) -> bool:
	if u == null or u.gone or u.dead or u.led or u.director != null or u.held or u.ill > 0.0 or u.lying or u.fighter or u.tipsy > 0 or u.home == null or _me(u):
		return false
	if not is_instance_valid(u.node) or not u.node.visible or u.gr > 0.0 or u.rite != "" or u.mate != null or u.afloat or u.aboard or u.pack != "" or u.cargo != "" or u.loot > 0.0 or u.ride != null or u.wt != 0:
		return false
	if g.homewater.on() and u.age != 0 and g.homewater.is_home(u.home) and (g.homewater.wants(u.home) or g.homewater.days(u.home) < 1.2):
		return false   # (their jar is to be filled: that comes first, or somebody would have to who has work to go to)
	if u.role == "kin":
		return u.state in ["idle", "go", "there", "play", "tag"]
	return u.role == "villager" and g.agents._at_leisure(u) and u.visit == null and u.state in ["idle", "stroll", "chat", "rest", "gaze_go", "look_go"] and not g.selling.minds(u)

func _free_near(p: Vector2, r: float, who: Callable = Callable()) -> Array:
	var out: Array = []
	for l: Array in [g.agents.kin, g.agents.folk]:
		for u: Agents.Unit in l:
			var d := u.pos.distance_to(p)
			if d < r and at_ease(u) and (not who.is_valid() or who.call(u)):
				out.append([d, u])
	out.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]))
	return out

func _homes() -> Array:
	return g.blds.filter(func(b: Game.Bld) -> bool: return b.res > 0 and D.B[b.id].has("pop") and b.id != "istana" and b.woe == "" and not g.works.is_site(b))

static func _beat(line: String) -> Life.Beat:
	return Life.chore([line], 0)

func _step(at: Vector2, line: String, look := Vector2.INF) -> Step:
	var s := Step.new()
	s.at = at
	s.look = look
	s.beat = _beat(line)
	s.secs = s.beat.secs
	return s

func _join(sc: Scene, u: Agents.Unit, steps: Array, walk := "walk", role := "") -> Mem:
	var m := Mem.new()
	m.u = u
	m.walk = walk
	m.role = role
	for s: Step in steps:
		m.steps.append(s)
	u.director = self
	g.agents._held(u)
	u.node.visible = true
	u.lift = 0.0
	u.state = "led"
	u.seat = ""
	u.hold = ""
	u.speed = D.WALK * (1.1 if u.age == 0 else (0.85 if u.age == 2 else 1.0))
	sc.mem.append(m)
	_set_off(m)
	return m

## On to the place of the present step.
func _set_off(m: Mem) -> void:
	var s := m.steps[m.i]
	var u := m.u
	m.t = 0.0
	m.told = false
	u.beat = null
	if u.pos.distance_to(s.at) < 0.06:
		_there(m)
		return
	m.here = false
	if s.via.is_empty():
		walk_to(u, s.at)
	elif m.porch != null and u.lift > 0.0:   # (from the verandah down)
		u.path = s.via.duplicate()
		u.path.append(s.at)
		u.pi = 0
	else:
		walk_to(u, s.via[0])
		u.path.append_array(s.via.slice(1))
		u.path.append(s.at)
	var far := 0.0
	var p := u.pos
	for q in u.path:
		far += p.distance_to(q)
		p = q
	m.most = 10.0 + 2.6 * far / maxf(0.1, u.speed)

## Agents.go with a die of our own.
func walk_to(u: Agents.Unit, p: Vector2) -> void:
	g.agents.show_dice = rng
	g.agents.go(u, p, true)
	g.agents.show_dice = null

func _there(m: Mem) -> void:
	m.here = true
	m.t = 0.0
	m.u.vel = 0.0
	m.u.at = 0.0
	m.u.beat = m.steps[m.i].beat

func _ours(m: Mem) -> bool:
	return m.u != null and not m.u.gone and is_instance_valid(m.u.node) and m.u.director == self and m.u.ill <= 0.0

func _drop(sc: Scene, m: Mem) -> void:
	if m.gone:
		return
	m.gone = true
	var u := m.u
	if u == null or not is_instance_valid(u.node) or u.director != self:
		return
	if m.porch != null and u.lift > 0.0 and g.blds.has(m.porch):   # (in a hurry: at the foot of the steps)
		u.pos = g.agents._door_way(m.porch)[0]
	u.lift = 0.0
	u.beat = null
	u.state = "idle"
	u.director = null   # (Agents._held puts them back into their day)
	if sc.kind == "lamps":
		for s: Step in m.steps:
			_claim.erase(s.get_meta("b", 0) if s.has_meta("b") else 0)

func _run(sc: Scene, dt: float) -> void:
	sc.age += dt
	if sc.kind == "fire":
		_burn(sc, dt)
	var left := 0
	for m: Mem in sc.mem:
		if m.gone:
			continue
		if not _ours(m):
			_drop(sc, m)
			continue
		var u := m.u
		u.state = "led"
		if sc.going:
			if m.last >= 0 and why == "":
				if m.i != m.last:
					m.i = m.last
					_set_off(m)
			else:
				_drop(sc, m)
				continue
		left += 1
		m.t += dt
		if not m.here:
			u.anim = m.walk if u.age != 0 or m.walk != "walk" else ("child_skip" if u.serial % 2 == 0 else "walk")
			var done := g.agents.step(u, dt)
			if m.porch != null:
				u.lift = g.agents._door_lift(m.porch, u.pos) if g.agents.has_door(m.porch) else 0.0
			if done:
				_there(m)
			elif m.t > m.most:   # something is in the way: never mind
				tally["lost"] += 1
				_drop(sc, m)
				continue
		if m.here:
			var s := m.steps[m.i]
			g.agents._face(u, (s.look - u.pos) if s.look != Vector2.INF else Vector2(0.6, 1.0), dt)
			if u.beat == null:
				u.beat = s.beat
			u.anim = u.beat.anim
			if s.on.is_valid() and not m.told and m.t >= s.mark:
				m.told = true
				s.on.call()
			if m.t >= s.secs:
				m.i += 1
				if m.i >= m.steps.size():
					_drop(sc, m)
					continue
				_set_off(m)
		g.agents._animate(u, dt)
	if left == 0 and sc.kind != "fire":
		scenes.erase(sc)

func scene_of(u: Agents.Unit) -> Scene:
	for sc: Scene in scenes:
		for m: Mem in sc.mem:
			if m.u == u and not m.gone:
				return sc
	return null

## What this one may be heard to say (Says): the scene they are in.
func words(u: Agents.Unit) -> Array:
	if _rest.has(u) or _nap.has(u):
		return ["day_noon"]
	if u.director != self:
		return []
	for sc: Scene in scenes:
		for m: Mem in sc.mem:
			if m.u == u and not m.gone:
				match sc.kind:
					"dawn": return ["day_dawn"]
					"porch": return ["day_noon"]
					"lamps": return ["day_lamp"]
					"watch": return ["day_watch"]
					"fire":
						if m.role == "teller":
							return ["day_tale"]
						if m.role == "lap" or m.role == "sleeper":
							return ["day_lap"] if m.role == "lap" else []
						return ["day_owl"] if g.sky.t > ALL_HOME else ["day_hear"]
	return []

## What somebody in one of the scenes is at, as the bubbles and the line under the picture say it (Life.doing).
func doing(u: Agents.Unit) -> String:
	var sc := scene_of(u)
	if sc == null:
		return "do_look"
	match sc.kind:
		"lamps":
			return "do_lamp"
		"watch":
			return "do_round"
		"fire":
			if u.walking or u.beat == null:
				return "do_walk"
			if g.sky.t > ALL_HOME:
				return "do_embers"
	if u.beat == null:
		return "do_walk"
	return Life.DOING.get(u.anim, "do_rest")

# ---------- places ----------

## Open ground to sit on: no path, no plot, no water, nothing in the way, and one can get there.
func sits(p: Vector2) -> bool:
	var t := Vector2i(floori(p.x), floori(p.y))
	if t.x < 1 or t.y < 1 or t.x >= Terrain.N - 1 or t.y >= Terrain.N - 1 or g.occ.has(t) or g.grid.is_point_solid(t):
		return false
	var k := g.terrain.tile(t.x, t.y)
	if not (k == Terrain.GRASS or k == Terrain.SAND or k == Terrain.CLEARED) or g.terrain.bridge.has(t) or g.terrain.ferry.has(t):
		return false
	for q: Vector2 in [Vector2(0.32, 0), Vector2(-0.32, 0), Vector2(0, 0.32), Vector2(0, -0.32)]:   # (the paving of a path spreads a little over its edge)
		var o: Game.Bld = g.occ.get(Vector2i((p + q).floor()))
		if o != null and o.id == "jalan":
			return false
	return Terrain.water_dist(p.x, p.y) > 0.4 and g.reachable(t.x, t.y) and g.agents._room_at(p)

## A place of one's own in a yard.
func _yard(p: Vector2, r: float, apart: Array) -> Vector2:
	for k in 24:
		var q := p + Vector2(rng.randf_range(-r, r), rng.randf_range(-0.3 * r, r))
		if not sits(q):
			continue
		var ok := true
		for o: Vector2 in apart:
			ok = ok and o.distance_to(q) > 0.5
		if ok:
			return q
	return Vector2.INF

# ---------- first light ----------

func _plan_dawn() -> void:
	if _cocks.is_empty() and not _done.has("cocks"):
		_done["cocks"] = true
		_perch()
	var now := g.sky.t if g.sky.t > 0.5 else g.sky.t + 1.0
	var n := scenes.reduce(func(s: int, x: Scene) -> int: return s + int(x.kind == "dawn"), 0) as int
	for b: Game.Bld in _homes():
		if n >= (4 if few() else 9):
			return
		if _done.has("dawn%d" % b.uid) or now < float(DayLamps.MORNING[0]) + 0.008 + (float(DayLamps.MORNING[1]) + 0.012) * DayLamps.own(b, 1):   # (the smoke is up already)
			continue
		var who := _free_near(g.door(b), 5.0, func(u: Agents.Unit) -> bool: return u.home == b and u.work == null)   # (whoever has work goes to it, as ever)
		if who.is_empty():
			continue
		_done["dawn%d" % b.uid] = true
		var sc := Scene.new()
		sc.kind = "dawn"
		sc.home = b
		sc.mid = g.door(b)
		var taken: Array = []
		for k in mini(2, who.size()):
			var u: Agents.Unit = who[k][1]
			var steps: Array = []
			var y := _yard(sc.mid, 1.3, taken)
			if y == Vector2.INF:
				continue
			taken.append(y)
			steps.append(_step(y, "yawn_stretch 6"))
			if k == 0 and g.homewater.on() and g.homewater.is_home(b) and g.homewater.out_of(b) == 0:
				var j: Vector2 = g.homewater.pour_at(b)
				steps.append(_step(j, "jar_wash 6", j + g.homewater.pour_dir(b)))
			var z := _yard(sc.mid, 1.7, taken)
			if z != Vector2.INF:
				taken.append(z)
				steps.append(_step(z, ("feed 9" if u.age == 0 or k == 1 else "sweep 9.6")))
			_join(sc, u, steps)
			tally["dawn"] += 1
		if not sc.mem.is_empty():
			scenes.append(sc)
			n += 1

## Two or three cocks: on a fence where there is one, else on the ridge of a house, well apart.
func _perch() -> void:
	if Agents.HEADLESS and not show:
		return
	var at: Array = []
	for b in g.blds:
		if b.id == "pagar" and at.size() < 60:
			at.append([DayLamps.own(b, 6), b])
	for b: Game.Bld in _homes():
		if b.id == "rumah":
			at.append([1.0 + DayLamps.own(b, 6), b])
	at.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]))
	var had: Array = []
	for e: Array in at:
		if _cocks.size() >= (1 if few() else 3):
			return
		var b: Game.Bld = e[1]
		if b.mesh == null or b.mesh.mesh == null or b.node == null:
			continue
		var c := b.center()
		var p := Vector2(c.x, c.z)
		if had.any(func(q: Vector2) -> bool: return q.distance_to(p) < 7.0):
			continue
		had.append(p)
		var k := Cock.new()
		k.node = Node3D.new()
		var mi := MeshInstance3D.new()
		mi.mesh = _mesh("cock")
		k.node.add_child(mi)
		k.node.scale = Vector3.ONE * 1.5
		add_child(k.node)
		k.node.global_position = b.node.global_transform * _top(b.mesh.mesh)
		k.yaw = rng.randf_range(0.2, 1.4)
		k.node.rotation.y = k.yaw
		k.t = 1.0 + 2.6 * _cocks.size()
		_cocks.append(k)

## The highest place of a mesh that a bird can stand on: on the ridge towards whoever looks on, or on a rail.
static func _top(m: Mesh) -> Vector3:
	var v: PackedVector3Array = m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var c := m.get_aabb().get_center()
	var best := Vector3(c.x, 0, c.z)
	var most := -1.0
	for p in v:
		var s := p.y - 0.25 * absf(p.x - c.x) - 0.25 * absf(p.z - c.z)
		if s > most:
			most = s
			best = p
	return best

func _crow(dt: float) -> void:
	if _cocks.is_empty():
		return
	var late := not between(g.sky.t, [0.94, 0.075]) or not on()
	for c: Cock in _cocks.duplicate():
		if late:
			c.node.queue_free()
			_cocks.erase(c)
			continue
		c.t += dt
		var r := fposmod(c.t, 8.5)
		var up := smoothstep(0.0, 0.35, r) * (1.0 - smoothstep(1.7, 2.1, r))       # crowing
		var flap := smoothstep(6.6, 6.8, r) * (1.0 - smoothstep(7.4, 7.6, r))        # a turn, with a beat of the wings
		if r < dt:
			_sound("rooster", Vector2(c.node.position.x, c.node.position.z), 0.7)
			c.yaw = rng.randf_range(-0.2, 1.8)
		c.node.rotation = Vector3(-0.5 * up + 0.05 * sin(r * 22.0) * up, lerp_angle(c.node.rotation.y, c.yaw, minf(1.0, dt * 4.0) * flap), 0)
		c.node.scale = Vector3(1.0 + 0.35 * absf(sin(r * 20.0)) * flap, 1.0 + 0.16 * up, 1.0) * 1.5

func _sound(n: String, p: Vector2, gain: float) -> void:
	if main == null or Agents.HEADLESS:
		return
	var sfx = main.get("sfx")
	if sfx != null and sfx.has_method("play_at"):
		sfx.play_at(n, Vector3(p.x, 0.3, p.y), gain)

# ---------- noon ----------

## A few of a crew at a time.
func _plan_noon() -> void:
	var by := {}
	for u in g.agents.folk:
		if u.work != null and u.state == "work" and u.work.id in OPEN:
			u.rested = g.day   # (their rest is this one, not the short one at the place of work)
			if not by.has(u.work):
				by[u.work] = []
			by[u.work].append(u)
	for b: Game.Bld in by:
		if not _shade.has(b.uid):   # (one place a second is looked over, well before noon)
			shade(b)
			return
	if g.sky.t < NOON[0]:
		return
	for b: Game.Bld in by:
		var crew: Array = by[b]
		var most := ceili(crew.size() * 0.5)
		var used: Array = []
		for u: Agents.Unit in crew:
			if _rest.has(u):
				used.append((_rest[u] as Rest).spot)
		if used.size() >= most:
			continue
		var spots: Array = shade(b)
		for u: Agents.Unit in crew:
			if used.size() >= most:
				break
			if _rest.has(u) or int(_rested.get(u.pid, -1)) == g.day or u.walking or u.led or u.director != null or _me(u) or u.pack != "" or u.mate != null or u.gr > 0.0 or u.rite != "":
				continue
			if b.node != null and b.node.has_meta("kerbau") and (b.node.get_meta("kerbau") as Kerbau).driver == u:
				continue
			for s: Array in spots:
				if not used.has(s[0]):
					used.append(s[0])
					_sit_down(u, b, s)
					break
	# a woodcutter's: by the logs, where they are (log_secs)

func _sit_down(u: Agents.Unit, b: Game.Bld, s: Array) -> void:
	var r := Rest.new()
	r.u = u
	r.b = b
	r.spot = s[0]
	r.look = s[1]
	r.lift = u.lift
	r.perch = u.perch_y
	var from := u.pos
	walk_to(u, r.spot)
	r.path = u.path.duplicate()
	r.path.insert(0, from)
	var far := 0.0
	for k in range(1, r.path.size()):
		far += r.path[k].distance_to(r.path[k - 1])
	var there := far / (D.WALK * 0.8 * u.gait * Agents.EASE * (Agents.STICK_PACE if u.age == 2 else 1.0)) + 1.0
	if far > 10.0 or g.sky.t + (2.0 * there + REST_SECS) / DaySky.DAY_LEN > BACK_BY:   # (a long way round: not worth it for a short rest; or too late for it)
		u.path = PackedVector2Array()
		return
	u.path = PackedVector2Array()
	u.pi = 0
	var n := posmod(u.serial + g.day, 3)
	r.beats = [_beat("leaf_meal 13.2"), _beat("leaf_drink 4.2"), _beat(("hat_doze 15" if WaterPlay.brim(u) else "hat_nap 15") if n != 1 else "leaf_drink 8.4")]
	if n == 2:
		r.beats.remove_at(1)
	_rested[u.pid] = g.day
	_rest[u] = r
	tally["rest"] += 1
	u.path = r.path.slice(1)
	u.beat = r.beats[0]
	u.walking = true
	u.speed = D.WALK * 0.8

func _back(r: Rest) -> void:
	r.st = 2
	r.t = 0.0
	r.u.path = r.path.duplicate()
	r.u.path.reverse()
	if r.u.pos.distance_to(r.spot) > 0.1:   # (turned round on the way)
		while r.u.path.size() > 1 and r.u.path[0].distance_to(r.path[0]) > r.u.pos.distance_to(r.path[0]):
			r.u.path.remove_at(0)
	r.u.pi = 0
	r.u.beat = _beat("idle 1")
	r.u.walking = true
	r.u.speed = D.WALK * (0.8 if why == "" else 1.4)

## Agents._worker, after somebody has been counted as at work: are they resting in the shade just now?
func rest(u: Agents.Unit, _b: Game.Bld, dt: float) -> bool:
	if not _rest.has(u):
		return false
	var r: Rest = _rest[u]
	r.t += dt
	tally["rest_secs"] += dt
	tally["rest_paid"] += dt   # (their share of the work was counted for this step: Agents._worker)
	u.lift = 0.0
	u.perch_y = 0.0
	match r.st:
		0, 2:
			u.walking = true
			u.anim = "walk"
			if g.agents.step(u, dt) or r.t > 40.0:
				u.walking = false
				if r.st == 2:   # back at the place they got up from: on with the work
					u.perch_y = r.perch
					u.lift = r.lift
					u.bt = 0.0
					_rest.erase(u)
					return false
				if u.pos.distance_to(r.spot) > 0.3:   # something was in the way: never mind
					_back(r)
					return true
				r.st = 1
				r.t = 0.0
				u.at = 0.0
		1:
			u.vel = 0.0
			u.walking = false
			u.beat = r.beats[r.i]
			u.anim = u.beat.anim
			g.agents._face(u, r.look - u.pos, dt)
			if r.t > u.beat.secs:
				r.t = 0.0
				r.i += 1
				if r.i >= r.beats.size():
					_back(r)
				else:
					u.at = 0.0
	return true

## A load that is ready is carried by those of the crew who are at it, as long as there is one.
func spared(u: Agents.Unit, b: Game.Bld) -> bool:
	if not _rest.has(u):
		return false
	for m in g.agents.folk:
		if m.work == b and m != u and m.state == "work" and not _rest.has(m):
			return true
	return false

## How long a woodcutter is at this log: at noon, once, with a rest beside it; the time is made up for at the next ones.
func log_secs(u: Agents.Unit, _b: Game.Bld, secs: float) -> float:
	if not on():
		return secs
	if between(g.sky.t, NOON) and int(_rested.get(u.pid, -1)) != g.day and why == "" and not _me(u):
		_rested[u.pid] = g.day
		_owed[u.pid] = float(_owed.get(u.pid, 0.0)) + BREAK
		_nap[u] = BREAK
		tally["rest"] += 1
		tally["owed"] += BREAK
		return secs + BREAK
	var owed := float(_owed.get(u.pid, 0.0))
	if owed > 0.0:
		var back := minf(owed, secs * 0.8)
		_owed[u.pid] = owed - back
		tally["owed"] -= back
		return secs - back
	return secs

func by_logs(u: Agents.Unit, anim: String) -> String:
	if not _nap.has(u):
		return anim
	return "leaf_meal" if float(_nap[u]) > 4.4 else "leaf_drink"

func resting() -> Array:
	return _rest.keys()

## Where the crew of this place can sit in the shade: [[spot, what they look at] ...], the best first. On the near side of
## a tree or a wall (the sun stands behind them, and there they are seen), off the path, not in anybody's plot.
func shade(b: Game.Bld) -> Array:
	if _shade.has(b.uid):
		return _shade[b.uid]
	var tiles: Array = []
	var found: Array = []
	for j in range(maxi(b.j - REACH, 1), mini(b.j + b.d() + REACH, Terrain.N - 1)):
		for i in range(maxi(b.i - REACH, 1), mini(b.i + b.w() + REACH, Terrain.N - 1)):
			var c := Vector2(i + 0.5, j + 0.5)
			if g.occ.has(Vector2i(i, j)):
				continue
			var by := Vector2.INF
			var s := 9.0
			for q: Vector2i in SHADES:
				var at := Vector2i(i, j) + q
				var o: Game.Bld = g.occ.get(at)
				var tree: bool = g.is_tree(at.x, at.y) or (o != null and o.id in ["pokok", "pokok_hujan", "kelapa"])
				var wall: bool = not tree and o != null and o != b and g.is_solid(at) and o.mesh != null and o.mesh.mesh != null and o.mesh.mesh.get_aabb().end.y > 0.9
				var k := (0.0 if tree else 0.8) + float(SHADES[q])
				if (tree or wall) and k < s:
					s = k
					by = Vector2(at.x + 0.5, at.y + 0.5)
			if by == Vector2.INF:
				continue
			var d := maxf(0.0, maxf(b.i - c.x, c.x - b.i - b.w())) + maxf(0.0, maxf(b.j - c.y, c.y - b.j - b.d()))
			tiles.append([s + d * 0.8, c, by])
	tiles.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]))
	for e: Array in tiles:
		if found.size() >= 20:   # (enough to choose from)
			break
		var c: Vector2 = e[1]
		var h := -1.0
		for y: float in [-0.23, 0.23]:   # room for two side by side
			var p := c + Vector2(-0.2, y)
			if sits(p):
				h = g.fest.hidden(int(c.x), int(c.y)) if h < 0.0 else h
				found.append([float(e[0]) + h * 2.2, p, e[2]])
	found.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]))
	var taken: Array = []
	for id: int in _shade:
		for e: Array in _shade[id]:
			taken.append(e[0])
	var out: Array = []
	while out.size() < 4 and not found.is_empty():   # the best that is left, better still beside somebody (company from the next field too)
		var best := -1
		var least := 1e9
		for k in found.size():
			var near := 9.0
			for q: Vector2 in taken:
				near = minf(near, q.distance_to(found[k][1]))
			var v := float(found[k][0]) - (2.2 if near < 0.8 else 0.0)
			if near > 0.4 and v < least:
				least = v
				best = k
		if best < 0:
			break
		var e: Array = found[best]
		var p: Vector2 = e[1]
		found.remove_at(best)
		taken.append(p)
		out.append([p, p + Vector2(1.0, 0.55)])   # the back to the tree
	_shade[b.uid] = out
	return out

## The old on their verandahs, out of the sun.
func _plan_porch() -> void:
	var n := scenes.reduce(func(s: int, x: Scene) -> int: return s + int(x.kind == "porch"), 0) as int
	for u: Agents.Unit in g.agents.kin:
		if n >= (3 if few() else 7):
			return
		if u.age != 2 or not at_ease(u) or _done.has("porch%d" % u.pid) or not g.agents.has_door(u.home) or _done.has("porchat%d" % u.home.uid):
			continue
		_done["porch%d" % u.pid] = true
		_done["porchat%d" % u.home.uid] = true
		var w := g.agents._door_way(u.home)
		var sc := Scene.new()
		sc.kind = "porch"
		sc.home = u.home
		sc.mid = w[1]
		var side := (w[1] - w[0]).orthogonal().normalized() * (0.24 if DayLamps.own(u.home, 7) < 0.5 else -0.24)
		var s := _step(w[1].lerp(w[2], 0.35) + side, "%s %.1f seat=floor" % [["doze", "swat_sit", "sit_floor"][posmod(u.serial, 3)], 30.0 + 14.0 * rng.randf()], w[0] + side)
		s.via = PackedVector2Array([w[0], w[1]])
		var down := _step(w[0], "yawn_stretch 3")
		down.via = PackedVector2Array([w[1]])
		var m := _join(sc, u, [s, down])
		m.porch = u.home
		m.last = 1
		scenes.append(sc)
		tally["porch"] += 1
		n += 1

# ---------- lamps ----------

func _door_of(b: Game.Bld) -> Vector2:
	return g.agents.clear_spot(g.door(b))

## Where to stand to light a lamp of the paths.
func _by_lamp(b: Game.Bld) -> Vector2:
	var c := Vector2(b.i + b.w() * 0.5, b.j + b.d() * 0.5)
	for q: Vector2 in [Vector2(0.45, 0.55), Vector2(-0.45, 0.55), Vector2(0.62, 0), Vector2(0, 0.62), Vector2(-0.62, 0), Vector2(0, -0.62)]:
		var p := c + q * Vector2(b.w(), b.d())
		var t := Vector2i(floori(p.x), floori(p.y))
		if not g.is_solid(t) and g.terrain.walkable(t.x, t.y) and g.reachable(t.x, t.y) and g.agents._room_at(p):
			return p
	return Vector2.INF

static func path_lamp(b: Game.Bld) -> bool:
	return (b.id == "pelita" or ModelsDecor.CATALOGUE.has(b.id)) and b.id != "unggun" and DayLamps.glows(b)

func _plan_lamps() -> void:
	var out := 0
	var keepers := 0
	for sc: Scene in scenes:
		if sc.kind == "lamps":
			out += 1
			keepers += int(sc.home == null)
	# the lamps of the paths: a lamplighter for every eight or so
	var posts: Array = g.blds.filter(func(b: Game.Bld) -> bool: return path_lamp(b) and not lamps.lit(b) and not _claim.has(b.uid))
	if not posts.is_empty() and keepers < (1 if few() else 3) and g.sky.t < 0.54:
		_send_lamplighter(posts)
	# the homes and all the other houses: somebody of the house, or whoever is about
	var left: Array = g.blds.filter(func(b: Game.Bld) -> bool: return not path_lamp(b) and b.id != "unggun" and D.B[b.id].get("cat", "") != "" and not lamps.lit(b) and not _claim.has(b.uid))
	left.sort_custom(func(x: Game.Bld, y: Game.Bld) -> bool: return lamps.due(x) < lamps.due(y))
	var sent := 0
	var most := clampi(lamps.glow.size() / 5, 1, 3 if few() else 8)
	for b: Game.Bld in left:
		if out - keepers >= most or sent >= 1:   # (the next one a second later)
			return
		if g.sky.t < lamps.due(b) - 0.036:   # (not all at the same moment)
			continue
		var who := _free_near(g.door(b), 11.0, func(u: Agents.Unit) -> bool: return u.age != 0)
		if who.is_empty():
			continue
		var u: Agents.Unit = who[0][1]
		for e: Array in who:
			if (e[1] as Agents.Unit).home == b:
				u = e[1]
				break
		var sc := Scene.new()
		sc.kind = "lamps"
		sc.home = b
		sc.mid = g.door(b)
		var steps: Array = [_light_step(b, _door_of(b), Vector2(b.i + b.w() * 0.5, b.j + b.d() * 0.5))]
		var from := sc.mid
		for k in 3:   # and next door, where nobody is about
			var near: Game.Bld = null
			var bd := 6.0
			for o: Game.Bld in left:
				if o != b and not _claim.has(o.uid) and g.door(o).distance_to(from) < bd:
					bd = g.door(o).distance_to(from)
					near = o
			if near == null or not _free_near(g.door(near), 2.5, func(v: Agents.Unit) -> bool: return v != u and v.age != 0).is_empty():
				break
			steps.append(_light_step(near, _door_of(near), Vector2(near.i + near.w() * 0.5, near.j + near.d() * 0.5)))
			from = g.door(near)
		_join(sc, u, steps, "lamp_walk")
		scenes.append(sc)
		out += 1
		sent += 1

func _light_step(b: Game.Bld, at: Vector2, look: Vector2) -> Step:
	_claim[b.uid] = true
	var s := _step(at, "lamp_light 3.2", look)
	s.set_meta("b", b.uid)
	s.on = func() -> void:
		if g.blds.has(b) and not lamps.lit(b):
			lamps.light(b)
			tally["path_lamp" if path_lamp(b) else "lamp"] += 1
	return s

func _send_lamplighter(posts: Array) -> void:
	var first: Game.Bld = posts[0]
	for b: Game.Bld in posts:
		if lamps.due(b) < lamps.due(first):
			first = b
	var c := first.center()
	var who := _free_near(Vector2(c.x, c.z), 16.0, func(u: Agents.Unit) -> bool: return u.age != 0)
	if who.is_empty():
		return
	var steps: Array = []
	var from: Vector2 = Vector2(c.x, c.z)
	var left := posts.duplicate()
	while steps.size() < 8 and not left.is_empty():
		var near: Game.Bld = null
		var bd := 14.0
		for b: Game.Bld in left:
			var d := from.distance_to(Vector2(b.i + 0.5, b.j + 0.5))
			if d < bd:
				bd = d
				near = b
		if near == null:
			break
		left.erase(near)
		var p := _by_lamp(near)
		if p == Vector2.INF:
			continue
		steps.append(_light_step(near, p, Vector2(near.i + near.w() * 0.5, near.j + near.d() * 0.5)))
		from = p
	if steps.is_empty():
		return
	var sc := Scene.new()
	sc.kind = "lamps"
	sc.mid = from
	var m := _join(sc, who[0][1], steps, "lamp_walk", "keeper")
	m.u.speed *= 1.25
	scenes.append(sc)

# ---------- the fire ----------

func _fires() -> int:
	return 0 if g.pop < 3 else (2 if g.pop >= 45 and not few() else 1)

func _plan_fire() -> void:
	for k in _fires():
		if _done.has("fire%d" % k) or (k == 1 and g.sky.t < float(FIRE[0]) + 0.008):
			continue
		_light_fire(k)

## The middle of the homes: the first fire is there, the second by the homes furthest from the first.
func _fire_near(k: int) -> Vector2:
	var hs := _homes()
	if hs.is_empty():
		return Vector2.INF
	var mid := Vector2.ZERO
	for b: Game.Bld in hs:
		mid += g.door(b) / hs.size()
	if k == 0:
		var best := mid
		var bd := 1e9
		for b: Game.Bld in hs:   # (by a home, not in a field between them)
			if g.door(b).distance_to(mid) < bd:
				bd = g.door(b).distance_to(mid)
				best = g.door(b)
		return best
	var first: Vector2 = _ground.get(0, mid)
	var far := mid
	var most := 0.0
	for b: Game.Bld in hs:
		var d := g.door(b).distance_to(first)
		var near := 0
		for o: Game.Bld in hs:
			near += int(g.door(o).distance_to(g.door(b)) < 6.0)
		if d > 9.0 and near + d * 0.05 > most:
			most = near + d * 0.05
			far = g.door(b)
	return far if most > 0.0 else Vector2.INF

## The way the k-th place round the fire lies from it: the storyteller first, on the far side, facing whoever looks on; the near side stays open. (A little to the left of the middle: the smoke goes up beside them.)
static func seat_at(k: int) -> Vector2:
	const TURN := [-0.3, 0.32, -0.92, 0.94, -1.52, 1.56, -2.12, 2.16, -2.7]
	return Vector2.from_angle(-PI * 0.75 + float(TURN[k])) * RING

## How much of a ring round a fire is behind the crowns of the forest for somebody looking on from close by: the camera
## comes down as it comes near, and a tall tree covers what is as far as seven tiles behind it.
func _behind_trees(c: Vector2) -> float:
	var h := 0.0
	for k in range(1, 8):
		for side: float in [-1.0, 0.0, 1.0]:
			var t := Vector2i((c + Vector2(k + side * 0.7, k - side * 0.7)).floor())
			if g.terrain.tile(t.x, t.y) == Terrain.JUNGLE or g.is_tree(t.x, t.y):
				h += 0.5 * (1.0 - (k - 1) / 7.0)
	return h

## Ground for a fire near a place: [middle, the Campfire there or null], [] if there is none.
func fire_ground(k: int) -> Array:
	var used: Vector2 = _ground.get(1 - k, Vector2.INF)
	for b in g.blds:
		if b.id == "unggun" and b.woe == "" and not g.works.is_site(b):
			var c := Vector2(b.i + 0.5, b.j + 0.5)
			if c.distance_to(used) < 4.0:
				continue
			var free := 0
			for q in 7:
				free += int(sits(c + seat_at(q)))
			if free >= 5 and sits(c + seat_at(0)):
				_ground[k] = c
				return [c, b]
	if _ground.has(k) and _fits(_ground[k]):
		return [_ground[k], null]
	if _hunt.is_empty() or int(_hunt.k) != k:
		_seek(k)
	_search(100000)
	return [_ground[k], null] if _ground.has(k) else []

## Is a ring of people free to sit round here: no plot, no path, nobody's wall?
func _fits(c: Vector2) -> bool:
	for y in range(-1, 2):
		for x in range(-1, 2):
			if g.occ.has(Vector2i(c.floor()) + Vector2i(x, y)):
				return false
	if not sits(c):
		return false
	for q in 9:
		if not sits(c + seat_at(q)):
			return false
	return true

## The search for the ground of the k-th fire: every tile about, the nearest first...
func _seek(k: int) -> void:
	var used: Vector2 = _ground.get(1 - k, Vector2.INF)
	_ground.erase(k)
	var row: Array = []
	_hunt = {"k": k, "row": row, "at": 0, "s": 14.0, "best": Vector2.INF}
	var near := _fire_near(k)
	if near == Vector2.INF:
		return
	var o := Vector2i(near.floor())
	for j in range(maxi(o.y - 11, 2), mini(o.y + 12, Terrain.N - 2)):
		for i in range(maxi(o.x - 11, 2), mini(o.x + 12, Terrain.N - 2)):
			var c := Vector2(i + 0.5, j + 0.5)
			var d := c.distance_to(near) + 0.15 * absf(c.distance_to(near) - 3.0)
			if d < 14.0 and c.distance_to(used) >= 8.0 and not g.occ.has(Vector2i(i, j)):
				row.append([d, c])
	row.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]))

## ...and so many of them looked at now, until none that is left can be better.
func _search(n: int) -> void:
	var row: Array = _hunt.row
	var at: int = _hunt.at
	while n > 0 and at < row.size() and float(row[at][0]) < float(_hunt.s):
		var d: float = row[at][0]
		var c: Vector2 = row[at][1]
		at += 1
		n -= 1
		if _fits(c):
			d += g.fest.hidden(int(c.x), int(c.y)) * 5.0 + _behind_trees(c) * 4.0
			if d < float(_hunt.s):
				_hunt.s = d
				_hunt.best = c
	_hunt.at = at
	if at >= row.size() or float(row[at][0]) >= float(_hunt.s):
		if _hunt.best != Vector2.INF:
			_ground[int(_hunt.k)] = _hunt.best
		_sought = int(_hunt.k) + 1
		_hunt = {}

## Before dusk, a few tiles at each step, so that the fire of the evening costs no moment of its own.
func _scout() -> void:
	if not _hunt.is_empty():
		_search(6)
	elif g.sky.t > 0.46 and g.sky.t < float(FIRE[0]) and _sought < _fires() and on() and why == "":
		_seek(_sought)

func _light_fire(k: int) -> void:
	var gr := fire_ground(k)
	if gr.is_empty():
		_done["fire%d" % k] = true
		return
	var mid: Vector2 = gr[0]
	var pool := _free_near(mid, 18.0)
	if pool.size() < 3 and g.sky.t < 0.56:
		return   # (not enough of them free yet)
	if pool.size() < 2:
		return
	_done["fire%d" % k] = true
	var want := 3 if g.pop < 14 else (5 if g.pop < 30 or few() else 9)
	# who tells: the oldest who is about; then the children, then the grown-ups, the nearest first
	var old: Array = pool.filter(func(e: Array) -> bool: return (e[1] as Agents.Unit).age == 2)
	var kids: Array = pool.filter(func(e: Array) -> bool: return (e[1] as Agents.Unit).age == 0)
	var grown: Array = pool.filter(func(e: Array) -> bool: return (e[1] as Agents.Unit).age == 1)
	var who: Array = []
	who.append((old if not old.is_empty() else (grown if not grown.is_empty() else pool))[0][1])
	var rest_: Array = []
	for q in maxi(kids.size(), grown.size()):   # child, grown-up, child ...
		if q < kids.size():
			rest_.append(kids[q][1])
		if q < grown.size():
			rest_.append(grown[q][1])
	for e: Array in old:
		rest_.append(e[1])
	for u: Agents.Unit in rest_:
		if who.size() < want and not who.has(u):
			who.append(u)
	var sc := Scene.new()
	sc.kind = "fire"
	sc.mid = mid
	sc.at = gr[1]
	# a child who will be asleep before the end: beside somebody grown
	var sleeper: Agents.Unit = null
	var lap: Agents.Unit = null
	if who.size() >= 4:
		for q in range(1, who.size()):
			var u: Agents.Unit = who[q]
			if u.age == 0 and sleeper == null:
				sleeper = u
		if sleeper != null:
			for q in range(1, who.size()):
				var u: Agents.Unit = who[q]
				if u.age != 0 and (lap == null or (u.home == sleeper.home and lap.home != sleeper.home)):
					lap = u
	var order: Array = who.filter(func(u: Agents.Unit) -> bool: return u != sleeper and u != lap)
	if lap != null and sleeper != null:   # beside the storyteller, on the far side, where they are seen
		order.insert(1, lap)
		order.insert(mini(3, order.size()), sleeper)
	for q in order.size():
		var u: Agents.Unit = order[q]
		var role := "teller" if q == 0 else ("lap" if u == lap and sleeper != null else ("sleeper" if u == sleeper and lap != null else "ear"))
		var p := mid + seat_at(q)
		if not sits(p):
			continue
		var s := _step(p, ("tale_tell 9999 clk=1" if q == 0 else "tale_hear 9999 clk=1"), mid)
		if q == 0:
			_join(sc, u, [s], "walk", role)
		else:   # (called one after another, so no single step finds the way for all of them)
			sc.called.append([u, s, role])
	_build_fire(sc)
	scenes.append(sc)
	tally["fire"] += 1

func _build_fire(sc: Scene) -> void:
	var y := g.terrain.walk_y(sc.mid.x, sc.mid.y)
	sc.things = Node3D.new()
	sc.things.position = Vector3(sc.mid.x, y, sc.mid.y)
	add_child(sc.things)
	if sc.at == null:
		_put(sc.things, _mesh("bed"))
		sc.flame = _put(sc.things, _mesh("flames"))
		sc.flame.scale = Vector3.ONE * 0.01
		if not few():
			var smoke := _put(sc.things, Fx._smoke_column())
			smoke.position.y = 0.45
			smoke.scale = Vector3.ONE * 0.36
	if few() or Agents.HEADLESS:
		return
	sc.light = OmniLight3D.new()
	sc.light.shadow_enabled = false
	sc.light.omni_attenuation = 0.9
	sc.light.light_color = Color(1.0, 0.6, 0.27)
	sc.light.light_energy = 0.0
	sc.light.omni_range = 4.2
	sc.light.position.y = 0.42
	sc.things.add_child(sc.light)
	var p := CPUParticles3D.new()   # sparks
	p.amount = 12
	p.lifetime = 2.2
	p.mesh = _mesh("spark")
	p.direction = Vector3.UP
	p.spread = 16.0
	p.gravity = Vector3(0.05, 0.12, 0.0)
	p.initial_velocity_min = 0.25
	p.initial_velocity_max = 0.55
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.07
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	p.position.y = 0.16
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = false
	sc.embers = p
	sc.things.add_child(p)

func _put(to: Node3D, m: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	to.add_child(mi)
	return mi

## The fire of an evening, from the first flame to the last ember, and what those round it do with it.
func _burn(sc: Scene, dt: float) -> void:
	var t := g.sky.t
	var here := 0
	var all := 0
	for m: Mem in sc.mem:
		if not m.gone:
			all += 1
			here += int(m.here)
	if sc.lit < 0.0 and here > 0:
		sc.lit = 0.0
		_sound("ember_hiss", sc.mid, 0.4)
	elif sc.lit >= 0.0:
		sc.lit += dt
	if sc.tale < 0.0 and sc.lit > 3.0 and (here == all or sc.lit > TALE_ON):
		sc.tale = 0.0
	elif sc.tale >= 0.0:
		sc.tale += dt
		tally["tale"] += dt
	var want := 0.0
	if sc.lit >= 0.0 and not sc.going:
		want = 1.0 if t < 0.605 else lerpf(1.0, 0.16, smoothstep(0.605, 0.65, t))
		if t > EMBERS_OUT or t < 0.4 or (all == 0 and t < 0.6):
			want = 0.0
	sc.burn = move_toward(sc.burn, want, dt * (0.4 if want > 0.0 else 0.7))
	var beat := 0.88 + 0.08 * sin(_clock * 9.0) + 0.06 * sin(_clock * 23.0 + 1.3)
	if is_instance_valid(sc.flame):
		sc.flame.scale = Vector3(0.45 + 0.55 * sc.burn, maxf(0.01, sc.burn * (0.9 + 0.1 * beat)), 0.45 + 0.55 * sc.burn) if sc.burn > 0.01 else Vector3.ONE * 0.01
		sc.flame.visible = sc.burn > 0.01
	if is_instance_valid(sc.light):
		sc.light.light_energy = 2.7 * sc.burn * beat
	if is_instance_valid(sc.embers):
		sc.embers.emitting = sc.burn > 0.05
	# the story and those who listen: who does what just now
	var round_ := fposmod(sc.tale, 31.0)
	for m: Mem in sc.mem:
		if m.gone or not m.here or not _ours(m):
			continue
		var line := ""
		if t > ALL_HOME:   # by the embers
			line = ["listen 9999 seat=floor", "sit_floor 9999", "talk 9999 seat=floor"][(m.u.serial + int(sc.age / 9.0)) % 3]
		elif sc.tale < 0.0:
			line = "fan_fire 9999" if m == sc.mem[0] and sc.lit < 6.0 and sc.at == null else "sit_floor 9999"
		elif m.role == "teller":
			line = "tale_tell 9999 clk=1" if round_ < 24.0 else ("tale_laugh 9999" if round_ < 27.0 else "leaf_drink 9999")
		elif m.role == "sleeper" and t > 0.565:
			line = "lap_sleep 9999"
		elif m.role == "lap" and t > 0.565:
			line = "lap_hold 9999"
		else:
			line = "tale_hear 9999 clk=1" if round_ < 24.0 else ("tale_laugh 9999" if round_ < 28.0 else "listen 9999 seat=floor")
		var b := _beat(line)
		if m.u.beat != b:
			m.u.beat = b
			m.u.at = 0.0
			if m.role == "sleeper" and line.begins_with("lap_sleep"):
				_lay(sc, m)
	if t > KIDS_HOME:
		for m: Mem in sc.mem:
			if not m.gone and (m.u.age == 0 or m.role == "lap"):
				_drop(sc, m)
	if t > ALL_HOME and t < 0.9:
		var owls := 0
		for m: Mem in sc.mem:
			if m.gone:
				continue
			owls += 1
			if owls > OWLS or t > LAST_OWL or m.u.age == 2 or not m.here:
				_drop(sc, m)
				owls -= 1
	if sc.going or t > EMBERS_OUT or t < 0.4 or (all == 0 and sc.lit < 0.0):
		if sc.burn <= 0.01 or not is_instance_valid(sc.things):
			for m: Mem in sc.mem:
				_drop(sc, m)
			if is_instance_valid(sc.things):
				sc.things.queue_free()
			scenes.erase(sc)

## The head on the lap beside them.
func _lay(sc: Scene, m: Mem) -> void:
	for o: Mem in sc.mem:
		if o.role == "lap" and not o.gone and o.here:
			var f := (sc.mid - o.u.pos).normalized()
			var away := (m.u.pos - o.u.pos).normalized()
			away = (away - f * away.dot(f)).normalized()
			var p := o.u.pos + f * 0.07 + away * 0.12
			m.u.pos = p
			m.steps[m.i].at = p
			m.steps[m.i].look = p + away * 4.0
			m.u.node.rotation.y = atan2(away.x, away.y)
			if not sc.asleep:
				sc.asleep = true
				tally["lap"] += 1
			return

# ---------- the watch ----------

## The last of those by the fire takes a torch and goes round the homes. (Not on a night whose watch goes its own round: Nights.)
func _plan_watch() -> void:
	if _done.has("watch") or g.pop < 6 or (g.fest != null and g.fest.nights != null and g.fest.nights.tonight.has("ronda")):
		return
	for sc: Scene in scenes:
		if sc.kind != "fire":
			continue
		for m: Mem in sc.mem:
			if m.gone or m.u.age != 1 or not _ours(m):
				continue
			_done["watch"] = true
			var u := m.u
			m.gone = true
			var stops: Array = []
			var left := _homes()
			var from := u.pos
			var far := 0.0
			while stops.size() < 6 and not left.is_empty() and far < 26.0:
				var near: Game.Bld = null
				var bd := 13.0
				for b: Game.Bld in left:
					var d := g.door(b).distance_to(from)
					if d < bd:
						bd = d
						near = b
				if near == null:
					break
				left.erase(near)
				if bd < 2.2 and not stops.is_empty():
					continue
				far += bd
				from = g.door(near)
				var s := _step(_door_of(near), "torch_look 3.4")
				var at := from
				s.on = func() -> void: _sound("clapper", at, 0.4)
				stops.append(s)
			if stops.is_empty():
				u.director = null
				return
			var w := Scene.new()
			w.kind = "watch"
			w.mid = from
			u.director = null
			g.agents._held(u)
			_join(w, u, stops, "torch_walk", "watch")
			scenes.append(w)
			tally["watch"] += 1
			return

# ---------- things ----------

static var _meshes := {}

static func _mesh(id: String) -> Mesh:
	if _meshes.has(id):
		return _meshes[id]
	var b := MB.new()
	match id:
		"cock":
			Models._hen(b, 0, 0, 0.0, Color(0.72, 0.3, 0.12), true)
		"bed":   # a ring of stones, three logs burnt at the middle, ash and embers
			b.cyl(0.21, 0.24, 0.012, 0, 0.0, 0, Color(0.3, 0.27, 0.24), MB.EARTH, 14)
			for k in 9:
				var a := k * TAU / 9.0
				b.sph(0.036, cos(a) * 0.175, 0.016, sin(a) * 0.175, Color(0.45, 0.43, 0.41).lightened(0.08 * (k % 3)), MB.DRESSED, Vector3(1.2, 0.8, 1.0), 6, 4, 0.3, k)
			for k in 4:
				var a := k * TAU / 4.0 + 0.4
				b.tube(PackedVector3Array([Vector3(cos(a) * 0.15, 0.02, sin(a) * 0.15), Vector3(cos(a) * 0.01, 0.1, sin(a) * 0.01)]), 0.018, Color(0.26, 0.17, 0.11), MB.BARK, 6)
			b.sph(0.075, 0, 0.014, 0, Color(1.0, 0.36, 0.08), MB.GLOW, Vector3(1.2, 0.28, 1.2), 9, 4)
		"flames":
			b.cyl(0.0, 0.075, 0.26, 0, 0.03, 0, Color(1.0, 0.5, 0.12), MB.FIRE, 8)
			b.cyl(0.0, 0.045, 0.19, 0.045, 0.04, 0.02, Color(1.0, 0.62, 0.18), MB.FIRE, 7, Vector3(0, 0, -0.18))
			b.cyl(0.0, 0.04, 0.17, -0.045, 0.04, -0.01, Color(1.0, 0.56, 0.16), MB.FIRE, 7, Vector3(0.1, 0, 0.2))
			b.cyl(0.0, 0.04, 0.16, 0.0, 0.05, 0.02, Color(1.0, 0.88, 0.45), MB.GLOW, 6)
		"spark":
			var q := QuadMesh.new()
			q.size = Vector2(0.016, 0.016)
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
			m.albedo_color = Color(1.0, 0.62, 0.22)
			q.material = m
			_meshes[id] = q
			return q
	_meshes[id] = b.build()
	return _meshes[id]
