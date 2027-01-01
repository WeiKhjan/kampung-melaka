class_name Programme
extends RefCounted
## Sitting back: the director. While the player only watches, it puts one picture after another on the screen, as a
## quiet programme does: now the whole kampung from afar, now a workshop, now a knot of people, now one of them, now
## somebody on their way (what there is: Shots). Its rules:
##   * never two pictures of a kind running, and near, middle and far take turns;
##   * a picture stays 10 to 25 seconds and moves gently inside itself: a slow push in or out, a drift along;
##   * a change is a glide where the next picture is near, and a soft dip through the dark where it is far: never a jump;
##   * people are shown as the camera at an event shows them (EventCam): in the free part of the screen, and whatever
##     stands before them see-through. From afar nothing needs that;
##   * the same place is not shown again within a few minutes while there is anything else;
##   * a special event (Moments) takes the picture at once, whatever was on.
## It runs on the player's own clock, throws its own dice (the kampung's luck is not touched) and changes nothing in the
## kampung. Saver mode: longer pictures that stand still, a glide where it can, a shorter dip.
## For others: Moments.touring says whether it is on; Moments.special tells of something rare being shown.

const STAY := {"wide": [13.0, 19.0], "place": [12.0, 18.0], "group": [14.0, 22.0], "person": [10.0, 15.0], "journey": [12.0, 18.0], "event": [16.0, 23.0]}
const LEAST := 10.0          # seconds: no picture is shorter, unless an event takes it...
const MOST := 24.0           # ...and none longer
const AGAIN := 180.0         # seconds before a place is shown again
const SAME := 3.0            # tiles: so near each other two pictures show one place
const GLIDE := 8.0           # tiles: a change no further than this is a glide
const GLIDE_LOW := 14.0      # ...in Saver mode
const DIP := [0.7, 0.25, 0.9]        # seconds: into the dark, in it, out of it
const DIP_LOW := [0.35, 0.1, 0.45]
const CALM := 1.1            # the pace of the camera on its way to a new picture (CamRig.calm)...
const SETTLE := 4.0          # ...for so many seconds; after that it keeps up with whoever walks
const PUSH := 0.05           # how much nearer or further a picture grows while it is up
const DRIFT := 0.13          # tiles a second the view from afar drifts along
const NEARBY := 2.0          # how much more a picture counts that can be glided to
const EDGE := 0.8            # how much of the way to the corners of a view from afar must lie within the land
const EVENT_REST := 45.0     # seconds after an event has taken the picture in which the next one waits its turn

var m: Node
var g: Game
var rig: CamRig
var ui
var eye: EventCam
var shots: Shots
var on := false
var now: Shots.Shot          # the picture that is up
var t := 0.0                 # seconds it has been
var stay := 0.0              # ...and is meant to be
var held := false            # "stay here": no change until it is let go
var clock := 0.0             # seconds of sitting back, all told
var line := ""               # the words at the bottom
var log: Array = []          # what has been shown (review): one dictionary a picture
var _rng := RandomNumberGenerator.new()
var _phase := ""             # "" | "out" | "dark" | "in": the dip between two pictures far apart
var _pt := 0.0
var _dim := 0.0               # how dark the dip is just now, 0..1
var _next: Shots.Shot
var _shown: Array = []       # [key, where (Vector2), when, from afar]
var _far_at := [-999.0, -999.0, -999.0]   # when a picture so near, so far was last up
var _kind_at := {}
var _p := Vector3.ZERO       # where what is shown is, as far as is known
var _lost := 0.0             # seconds it has been out of sight
var _line_t := 0.0
var _note_t := 0.0           # seconds a word about "stay here" still lies over the line
var _drift := Vector3.ZERO
var _push := 1.0
var _again := 0.0
var _where := Callable()     # an event: where it is
var _event_at := -999.0      # when an event last took the picture
var _later: Array = []       # [where, zoom]: an event that came soon after another: its turn is after the next picture

func _init(main: Node, cam: EventCam) -> void:
	m = main
	g = main.game
	rig = main.rig
	ui = main.ui
	eye = cam
	shots = Shots.new(g)
	if Luck.fixed:   # the same programme for the same luck, and the kampung's own dice are left alone
		_rng.seed = hash([Luck._seed, "sit back"])
	else:
		_rng.randomize()

# ---------- on and off ----------

func begin() -> void:
	on = true
	now = null
	held = false
	line = ""
	_phase = ""
	_dim = 0.0
	_next = null
	_later = []
	ui.tour_dip(0.0)

func end() -> void:
	if not on:
		return
	on = false
	_close()
	now = null
	_next = null
	_phase = ""
	held = false
	_dim = 0.0
	eye.let_go()
	rig.calm = 0.0
	if m.walk.mode != "walk":
		rig.tight = 1.0
	ui.tour_dip(0.0)

## "Stay here": the picture that is up is held until this is asked again; a word says so for a moment.
func hold(yes: bool) -> void:
	if not on or held == yes:
		return
	held = yes
	# A scheduled cut may already be fading out. Bring the current picture
	# back while it is still up. Special events keep their priority.
	if held and now != null and _phase == "out" and _next.kind != "event":
		_phase = "in"
		_next = null
	_note_t = 1.8
	ui.tour_caption(L.t("tv_stay" if yes else "tv_go"))

func tick(dt: float) -> void:
	if not on:
		return
	clock += dt
	if _phase != "":
		_dipping(dt)
	if now == null:
		if _phase == "":
			_change()
		return
	t += dt
	(log[-1] as Dictionary)["secs"] = t
	_keep(dt)
	_line_t -= dt
	_note_t -= dt
	if _line_t <= 0.0 and _note_t <= 0.0:
		_line_t = 0.5
		_say()
	if held or _phase == "out" or _phase == "dark":
		return
	if t >= stay or (_lost > 1.5 and t >= LEAST):
		_change()

# ---------- what is up ----------

## Where what is shown is now; and whether it can still be seen.
func _keep(dt: float) -> void:
	var s := now
	var there := true
	match s.kind:
		"wide":
			pass
		"place":
			there = g.blds.has(s.b)
		"event":
			var p: Vector3 = _where.call() if _where.is_valid() else Vector3.INF
			there = p != Vector3.INF
			if there:
				_p = p
		"group":
			if s.act != null:
				there = g.fest != null and g.fest.acts.has(s.act) and not s.act.over and s.act.where() != Vector3.ZERO
				if there:
					_p = s.act.where()
			else:
				var c := Vector2.ZERO
				var n := 0
				for u: Agents.Unit in s.who:
					if Shots.seen(u) and u.pos.distance_to(Vector2(_p.x, _p.z)) < Shots.SPREAD * 1.5:
						c += u.pos
						n += 1
				there = n >= 2
				if there:
					_p = Vector3(c.x / n, 0, c.y / n)
		_:   # one of them, or something that walks
			if s.thing != null:
				there = is_instance_valid(s.thing) and s.thing.is_visible_in_tree()
				if there:
					_p = Vector3(s.thing.global_position.x, 0, s.thing.global_position.z)
			else:
				var u: Agents.Unit = s.who[0]
				there = Shots.seen(u)
				if there:
					_p = Shots.flat(u)
	_lost = 0.0 if there else _lost + dt
	if t > SETTLE:
		rig.calm = 0.0
	var k := clampf(t / maxf(stay, 1.0), 0.0, 1.0)
	var grow := 1.0
	if not Prefs.low and s.kind != "journey" and s.kind != "event":
		grow = 1.0 + PUSH * _push * (1.0 - 2.0 * smoothstep(0.0, 1.0, k))
	if s.kind == "wide":
		if not held:
			rig.glide(s.at + _drift * (t - stay * 0.5), s.zoom * grow)
		return
	rig.tight = lerpf(rig.tight, grow, 1.0 - exp(-dt * 1.2))
	if not eye.on and there and _phase != "out":   # (it lets go when what it shows leaps away: once more, from where that is now)
		_again -= dt
		if _again <= 0.0:
			_again = 1.0
			eye.go(_place, s.zoom, _floor(s), _cast(s))

func _place() -> Vector3:
	return _p

## Whom the camera is to frame: the people the picture is about (a place: whoever is about it, as the camera finds them).
static func _cast(s: Shots.Shot) -> Array:
	return s.who if s.kind in ["person", "group", "journey"] and s.act == null else []

static func _floor(s: Shots.Shot) -> float:
	return s.zoom if s.kind == "group" or s.kind == "journey" else 0.0

func _say() -> void:
	var w := str(now.words.call()) if now.words.is_valid() else ""
	if w != "":
		line = w
		if str((log[-1] as Dictionary)["line"]) == "":
			(log[-1] as Dictionary)["line"] = w
	if _phase != "out" and _phase != "dark":
		ui.tour_caption(line)

# ---------- the next one ----------

func _lately(s: Shots.Shot) -> float:
	var p := Vector2(s.at.x, s.at.z)
	var worst := -1.0
	for e: Array in _shown:
		var age := clock - float(e[2])
		if age < AGAIN and (e[0] == s.key or (not e[3] and s.kind != "wide" and (e[1] as Vector2).distance_to(p) < SAME)):
			worst = maxf(worst, AGAIN - age)
	return worst

func _choose(c: Array[Shots.Shot]) -> Shots.Shot:
	var pool: Array[Shots.Shot] = []
	for s in c:
		if now == null or (s.kind != now.kind and s.far != now.far):
			pool.append(s)
	if pool.is_empty():   # (hardly anything about: at least not the same kind again)
		for s in c:
			if s.kind != now.kind:
				pool.append(s)
	if pool.is_empty():
		pool = c
	var best: Shots.Shot = null
	var top := -1e9
	for s in pool:
		var v := s.score + _rng.randf() * 2.0
		v += minf(3.0, (clock - float(_far_at[s.far])) / 40.0)                    # what has not been seen for a while...
		v += minf(2.0, (clock - float(_kind_at.get(s.kind, -999.0))) / 60.0)
		var seen := _lately(s)
		if seen >= 0.0:
			v -= 100.0 + seen   # ...and not where it has just been, while there is anything else
		elif now != null and _near(s):
			v += NEARBY   # a glide is the calmer change: what is near counts for a little more
		if now == null:   # the first: near where the player was looking, so that it begins with a glide
			v -= rig.target.distance_to(s.at) * (0.5 if s.kind != "wide" else 0.0)
		if v > top:
			top = v
			best = s
	return best

func _change() -> void:
	if not _later.is_empty() and (now == null or now.kind != "event"):   # the event that waited: now, if it is still on
		var w := _later
		_later = []
		if (w[0] as Callable).call() != Vector3.INF:
			_take(w[0], float(w[1]))
			return
	var best := _choose(shots.find())
	if best == null:
		stay = t + 4.0
		return
	_go_to(best)

## Near enough, and from much the same height, to glide there?
func _near(s: Shots.Shot) -> bool:
	return rig.target.distance_to(s.at) <= (GLIDE_LOW if Prefs.low else GLIDE) and maxf(rig.zoom / s.zoom, s.zoom / rig.zoom) < 2.8

func _go_to(s: Shots.Shot) -> void:
	if _near(s):
		if _phase == "out":   # (the picture was going dark for another, far off: that one is not wanted any more)
			_phase = "in"
			_next = null
		_start(s, "glide" if now != null else "first")
	else:
		_next = s
		_phase = "out"

func _dipping(dt: float) -> void:
	var d: Array = DIP_LOW if Prefs.low else DIP
	match _phase:
		"out":
			_dim = move_toward(_dim, 1.0, dt / float(d[0]))
			if _dim >= 1.0:
				_phase = "dark"
				_pt = 0.0
				var s := _next
				_next = null
				eye.let_go()
				rig.target = s.at
				rig.zoom = s.zoom if s.kind != "person" else (EventCam.NEAREST if rig.vp_size().x > rig.vp_size().y else EventCam.NEAREST_TALL)
				rig._has_goal = false
				rig._zoom_goal = -1.0
				_start(s, "dip")
				rig.tight = 1.0 + (PUSH * _push if not Prefs.low and s.kind != "journey" and s.kind != "event" else 0.0)
				ui.tour_caption(line)
		"dark":
			_pt += dt
			if _pt >= float(d[1]):
				_phase = "in"
		"in":
			_dim = move_toward(_dim, 0.0, dt / float(d[2]))
			if _dim <= 0.0:
				_phase = ""
	ui.tour_dip(smoothstep(0.0, 1.0, _dim))

func _close() -> void:
	if now != null and not log.is_empty():
		(log[-1] as Dictionary)["secs"] = t

func _start(s: Shots.Shot, how: String) -> void:
	_close()
	now = s
	t = 0.0
	var span: Array = STAY[s.kind]
	stay = minf(_rng.randf_range(span[0], span[1]) * (1.25 if Prefs.low else 1.0), MOST)
	_lost = 0.0
	_again = 0.0
	_p = s.at
	_push = -_push
	_shown.append([s.key, Vector2(s.at.x, s.at.z), clock, s.kind == "wide"])
	while not _shown.is_empty() and clock - float((_shown[0] as Array)[2]) > AGAIN:
		_shown.pop_front()
	_far_at[s.far] = clock
	_kind_at[s.kind] = clock
	rig.calm = CALM
	rig.home()
	line = str(s.words.call()) if s.words.is_valid() else ""
	_line_t = 0.5
	log.append({"kind": s.kind, "far": s.far, "key": s.key, "at": s.at, "t0": clock, "secs": 0.0, "line": line, "tag": s.tag, "why": s.why, "rare": s.rare, "how": how, "cut": false})
	if log.size() > 400:
		log.pop_front()
	if s.kind == "wide":
		eye.let_go()
		s.at = _inside(s.at, s.zoom)
		var right := Vector3(1, 0, -1).normalized()
		_drift = Vector3.ZERO if Prefs.low else right * DRIFT * (1.0 if _rng.randf() < 0.5 else -1.0)
		if how == "dip":
			rig.target = s.at - _drift * stay * 0.5
		rig.glide(s.at - _drift * stay * 0.5, s.zoom)
	else:
		eye.go(_place, s.zoom, _floor(s), _cast(s))
	if how != "dip":
		ui.tour_caption(line)
	if s.rare != "":
		m.moments.special.emit(s.rare, line, s.at)

## A view from afar keeps within the land: where its middle may lie, so that the edge of the world stays out of the picture.
func _inside(p: Vector3, zoom: float) -> Vector3:
	var v := rig.vp_size()
	var size := zoom * maxf(1.0, v.y / maxf(1.0, v.x))                 # (as CamRig.refresh has it)
	var down := size * 0.5 / CamRig.DIR.normalized().y                 # so far the ground runs to the lower edge of the picture...
	var side := size * 0.5 * v.x / maxf(1.0, v.y)                      # ...and to its sides
	var need := (down + side) / sqrt(2.0) * EDGE
	if need * 2.0 >= Terrain.N:
		return p
	return Vector3(clampf(p.x, need, Terrain.N - need), 0, clampf(p.z, need, Terrain.N - need))

# ---------- an event ----------

## Something special has begun (Moments): the picture goes there at once. Where one scene follows hard on another, as
## in the evening, the next waits for one other picture, so that it is not one cut after another; trouble never waits.
func event(where: Callable, zoom: float) -> void:
	if not on or where.call() == Vector3.INF:
		return
	if zoom <= Moments.EVENT_ZOOM and clock - _event_at < EVENT_REST:
		_later = [where, zoom]
		return
	_take(where, zoom)

## The player asks for it (DangerSign): there at once, and it is held to no turn.
func look(where: Callable) -> void:
	if on and where.call() != Vector3.INF:
		_later = []
		_take(where, Moments.DRAMA_ZOOM)

func _take(where: Callable, zoom: float) -> void:
	var p: Vector3 = where.call()
	if now != null and not log.is_empty() and (t < stay or held):
		(log[-1] as Dictionary)["cut"] = true
	var s := Shots.Shot.new()
	s.kind = "event"
	s.far = Shots.MIDDLE
	s.at = Vector3(clampf(p.x, 2.0, Terrain.N - 2.0), 0, clampf(p.z, 2.0, Terrain.N - 2.0))
	s.zoom = zoom
	s.key = "event %d" % log.size()
	s.why = "something special"
	s.rare = "event"
	s.words = _event_line
	_where = where
	_event_at = clock
	held = false
	_go_to(s)

## The words for an event: what those whom the camera has found there are doing, or the place and the hour.
func _event_line() -> String:
	for f in g.haz.fires:   # (a fire is what the picture is about, whoever stands there)
		if g.blds.has(f.b) and f.b.center().distance_to(_p) < 3.0:
			return shots.fire_line(f.b)
	if g.haz.evac != null and g.haz.evac.where().distance_to(_p) < 3.0:
		return L.t("tv_evac")
	var who: Array = []
	for u in eye.who:
		if Shots.seen(u):
			who.append(u)
	var said := shots._group_line(who, "do_watch") if not who.is_empty() else ""
	if said != "" and not shots.dull_line(who):
		return said
	var b: Game.Bld = g.occ.get(Vector2i(int(_p.x), int(_p.z)))
	if b != null and L.T.has("b_" + b.id) and not Shots.NOT_A_PLACE.has(b.id):
		return shots._at(b)
	return said if said != "" else shots.day_line()
