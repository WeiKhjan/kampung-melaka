class_name Moments
extends RefCounted
## Things to watch, and the time to watch them in. Four small jobs, none of which changes what the kampung makes or eats:
##   * the camera goes by itself to what is special: a feast's scenes, a wedding, a birth, a funeral, a tiger, pirates
##     (Prefs.auto_cam). It waits while the player is busy with something, and gives up if they stay busy. How near it
##     comes, and how it stays with the people there, is EventCam's affair;
##   * sitting back: with the interface hidden, the camera drifts from one villager to the next, to whoever is doing
##     the most interesting thing just now (see `score`), and names them in a line at the bottom;
##   * the hours in which the whole kampung is asleep go by D.NIGHT_PACE times faster (Prefs.quick_night);
##   * every villager's diary: the last few things they were seen doing, for their card (Walk).
## Everything here runs on the clock of the player, not of the game.

const QUIET := 2.5          # seconds after the player's last touch of the map before the camera moves by itself
const WAIT := 20.0          # how long a scene waits for that before it is let go
const EVENT_ZOOM := 6.5     # how close the camera goes to a scene where nobody is yet (once they are: EventCam)...
const DRAMA_ZOOM := 7.2     # ...and to a fire or a flood
const FOE_ZOOM := 9.0       # ...and to trouble that is still on its way
const TOUR_STAY := [14.0, 22.0]   # seconds with one villager when sitting back
const TOUR_ZOOM := 5.0
const DIARY := 6            # entries kept
const DULL := ["do_look", "do_to_work", "do_work", "do_home", "do_walk", "do_carry"]   # not worth a line in the diary
const NIGHT_FROM := 0.7     # the taverns have shut (their shift ends at 0.68) and the last guests are home
const NIGHT_TO := 0.015     # so long before D.WAKE_AT the night is over

var main: Node
var g: Game
var a: Agents
var rig: CamRig
var ui: UI
var walk: Walk
var eye: EventCam           # the camera beside the people of a scene
var touring := false
var pace := 1.0             # how fast the night is going by just now (1 = as always)
var went := 0               # how often the camera has gone somewhere by itself (review)
var on := true              # off for the automatic player and for pictures, which set their own speed
var _touch := 99.0          # seconds since the player last moved the view
var _acts := {}             # festival scenes already shown
var _todo: Array = []       # [where (Callable), zoom, seconds waited]: the scene the camera is about to go to
var _stay := 0.0
var _recent: Array = []     # serials of the last few villagers the tour was with
var _tour_at := Callable()  # a scene has begun while sitting back: whom to go to next
var _diary_t := 0.0
var _cap_t := 0.0

func setup(m: Node) -> void:
	main = m
	g = m.game
	a = g.agents
	rig = m.rig
	ui = m.ui
	walk = m.walk
	eye = EventCam.new(m)
	rig.dragged.connect(func() -> void:
		_touch = 0.0
		ui.letterbox_off())
	rig.touched.connect(func() -> void: _touch = 0.0)
	rig.tapped.connect(func(_p: Vector2) -> void: _touch = 0.0)
	g.spot.connect(func(_text: String, kind: int, where: Callable) -> void:
		if kind % Notes.OWN == 1:   # a warning: trouble
			_want(where, FOE_ZOOM))
	g.firsts.glance.connect(func(where: Callable) -> void: _want(where, EVENT_ZOOM))   # the first beam, the first charcoal
	g.drama.connect(func(where: Callable, secs: float) -> void:
		# everybody's moment: in close, and the picture is framed like a film for as long as it lasts
		_want(where, DRAMA_ZOOM)
		if on and Prefs.auto_cam and not busy():
			ui.letterbox(secs))

func tick(dt: float) -> void:
	_touch += dt
	if not main.playing or ui.title != null:
		_set_pace(1.0)
		_todo = []
		eye.let_go()
		if touring:
			stop_tour()
		return
	_night(dt)
	_diary_t -= dt
	if _diary_t <= 0.0:
		_diary_t = 1.5
		_write()
	_scenes()
	_go(dt)
	eye.tick(dt)
	if touring:
		_tour(dt)

# ---------- the camera goes where something is happening ----------

## A new scene of a feast or of a household's day: the camera wants to be there.
func _scenes() -> void:
	var f: Festival = g.fest
	if f == null:
		return
	for act: Festival.Act in f.acts:
		if _acts.has(act) or (act.key != "main" and act.key != "show" and act.key != Nights.KEY):
			continue
		_acts[act] = true
		if act.key == "main" or _todo.is_empty():
			_want(func() -> Vector3: return act.where() if f.acts.has(act) and act.where() != Vector3.ZERO else Vector3.INF, EVENT_ZOOM)
	if _acts.size() > 40:
		for k: Variant in _acts.keys():
			if not f.acts.has(k):
				_acts.erase(k)

func _want(where: Callable, zoom: float) -> void:
	if not on or not Prefs.auto_cam:
		return
	_todo = [where, zoom, 0.0]
	if touring:   # the drifting camera takes it from here; should trouble end the sitting back, the scene is still wanted
		_tour_at = where
		_stay = 0.0

## Is the player in the middle of something the camera should not pull them out of?
func busy() -> bool:
	return not ui.placing.is_empty() or ui.sheet.visible or walk.mode != "" or _touch < QUIET

func _go(dt: float) -> void:
	if _todo.is_empty():
		return
	_todo[2] = float(_todo[2]) + dt
	if float(_todo[2]) > WAIT:
		_todo = []
		return
	if touring or busy() or float(_todo[2]) < 0.6:   # (a breath, so that the scene has taken its place)
		return
	var where: Callable = _todo[0]
	var z := float(_todo[1])
	_todo = []
	if where.call() == Vector3.INF:
		return
	went += 1
	eye.go(where, z)

# ---------- sitting back ----------

func start_tour() -> void:
	if touring:
		return
	touring = true
	if walk.mode == "walk":   # whoever was walked goes their own way again, a game in hand is put away
		walk.leave()
	_stay = 0.0
	_tour_at = Callable()
	walk.zoom_to = TOUR_ZOOM
	ui.tour_changed()

func stop_tour() -> void:
	if not touring:
		return
	touring = false
	walk.zoom_to = Walk.CLOSE
	if walk.mode == "follow":
		walk.close()
	ui.tour_changed()

## How much there is to see in what somebody is doing just now.
func score(u: Agents.Unit) -> float:
	if u.gone or u.ill > 0.0 or not is_instance_valid(u.node) or not u.node.visible:
		return -1.0
	var s := 1.0
	if u.director != null:
		s = 6.0          # in a scene of a feast
	elif u.song or u.clocked:
		s = 5.0          # doing something together with others
	elif u.visit != null and u.seat != "":
		s = 4.0          # at table of an evening
	elif u.state == "chat":
		s = 3.0
	elif u.beat != null and not u.walking and u.beat.anim != "idle":
		s = 3.0 if u.work != null else 3.5   # at their work; children at play and the old at their chores
	elif u.cargo != "":
		s = 1.5
	if _recent.has(u.serial):
		s -= 4.0
	return s + randf() * 2.0

func _next() -> Agents.Unit:
	var best: Agents.Unit = null
	var top := -99.0
	var near := Vector3.INF
	if _tour_at.is_valid():
		near = _tour_at.call()
		_tour_at = Callable()
	for l: Array in [a.folk, a.kin, a.guards]:
		for u: Agents.Unit in l:
			var s := score(u)
			if s < 0.0:
				continue
			if near != Vector3.INF:   # a scene has begun: whoever is in it, or else nearest to it
				s = (20.0 if u.director != null else 0.0) - u.pos.distance_to(Vector2(near.x, near.z))
			if s > top:
				top = s
				best = u
	return best

func _tour(dt: float) -> void:
	if not ui.hidden:
		stop_tour()
		return
	_stay -= dt
	var u := walk.who
	if _stay <= 0.0 or u == null or walk.mode != "follow" or (not u.node.visible and _stay < 8.0):
		var n := _next()
		_stay = randf_range(TOUR_STAY[0], TOUR_STAY[1])
		if n != null and n != u:
			_recent.append(n.serial)
			if _recent.size() > 6:
				_recent.pop_front()
			walk.zoom_to = TOUR_ZOOM
			walk.open(n)
			walk.follow()
		elif n == null and walk.mode == "follow":   # nobody about (the dead of night): the view rests on the palace
			walk.close()
			var ist := g.find("istana")
			if not g.glim.spots.is_empty() and not g.sky.raining:   # the lights on the water
				var w: Vector2 = g.glim.best()
				rig.glide(Vector3(w.x, 0, w.y) + Vector3(1.5, 0, 1.5), 9.0)
			elif ist != null:
				rig.glide(ist.center(), 12.0)
	_cap_t -= dt
	if _cap_t <= 0.0:
		_cap_t = 0.3
		u = walk.who
		ui.tour_caption("%s · %s" % [a.name_of(u), L.t(Life.doing(u))] if u != null and walk.mode == "follow" else "")

# ---------- the night goes by ----------

## Is the whole kampung asleep, with nothing going on that anybody would want to see?
func asleep() -> bool:
	var t: float = g.sky.t
	if t < NIGHT_FROM or t > D.WAKE_AT - NIGHT_TO:
		return false
	if a.has_foe() or g.tiger_cd >= 0.0 or (g.fest != null and not g.fest.acts.is_empty()):
		return false
	return ui.placing.is_empty() and (walk.mode == "" or touring)

func _night(dt: float) -> void:
	var want := 1.0
	if on and (Prefs.quick_night or g.run != null) and ui.speed > 0 and asleep():
		want = D.NIGHT_PACE
		if not Prefs.told_night and pace > 1.0:
			Prefs.told_night = true
			Prefs.save_all()
			ui.notes.news(L.t("night_quick"), 0)
	_set_pace(move_toward(pace, want, dt * 4.0))

func _set_pace(p: float) -> void:
	if p == pace:
		return
	pace = p
	ui.set_pace(p)

# ---------- diaries ----------

## The part of the day an hour of the sky's clock falls in (a lang.gd key).
static func part_of(t: float) -> String:
	if t >= D.WAKE_AT - 0.01 or t < 0.04:
		return "pt_dawn"
	if t < 0.22:
		return "pt_morning"
	if t < 0.36:
		return "pt_noon"
	if t < D.WORK_END:
		return "pt_afternoon"
	if t < D.SLEEP_AT + 0.03:
		return "pt_evening"
	return "pt_night"

func _write() -> void:
	var t: float = g.sky.t
	for l: Array in [a.folk, a.kin]:
		for u: Agents.Unit in l:
			if u.gone or u.led:
				continue
			var k := Life.doing(u)
			if DULL.has(k) or (not u.diary.is_empty() and (u.diary[-1] as Array)[1] == k):
				continue
			u.diary.append([t, k])
			if u.diary.size() > DIARY:
				u.diary.pop_front()
