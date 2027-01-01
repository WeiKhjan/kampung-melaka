class_name Moments
extends RefCounted
## Things to watch, and the time to watch them in. Four small jobs, none of which changes what the kampung makes or eats:
##   * the camera goes by itself to what is special: a feast's scenes, a wedding, a birth, a funeral, a tiger, pirates
##     (Prefs.auto_cam). It waits while the player is busy with something, and gives up if they stay busy. How near it
##     comes, and how it stays with the people there, is EventCam's affair;
##   * sitting back: with the interface hidden, a quiet programme of pictures of the kampung goes by, with a line of
##     words at the bottom (the director: Programme; what there is to see: Shots). The eye button on the main screen
##     begins it, and it begins by itself when nothing has been touched for a few minutes (Prefs.sit_back), unless
##     something is open that waits for the player. Any touch gives the screen back at once, as it was, and the
##     view too, unless that touch moves the view;
##   * the hours in which the whole kampung is asleep go by D.NIGHT_PACE times faster (Prefs.quick_night);
##   * every villager's diary: the last few things they were seen doing, for their card (Walk).
## Everything here runs on the clock of the player, not of the game.

const QUIET := 2.5          # seconds after the player's last touch of the map before the camera moves by itself
const REST := 4.0           # seconds the camera is left alone after one event before the court of a feast day may call it
const WAIT := 20.0          # how long a scene waits for that before it is let go
const EVENT_ZOOM := 6.5     # how close the camera goes to a scene where nobody is yet (once they are: EventCam)...
const DRAMA_ZOOM := 7.2     # ...and to a fire or a flood
const FOE_ZOOM := 9.0       # ...and to trouble that is still on its way
const SIT_AFTER := 180.0    # seconds without a touch before sitting back begins by itself
const SIT_FADE := 1.2       # ...and the interface takes this long to fade
const DIARY := 6            # entries kept
const DULL := ["do_look", "do_to_work", "do_work", "do_home", "do_walk", "do_carry"]   # not worth a line in the diary
const NIGHT_FROM := 0.7     # the taverns have shut (their shift ends at 0.68) and the last guests are home
const NIGHT_TO := 0.015     # so long before D.WAKE_AT the night is over

var main: Node
var g: Game
var a: Agents
var rig: CamRig
var ui
var walk
var eye: EventCam           # the camera beside the people of a scene
var show: Programme         # the director of sitting back
var touring := false        # sitting back is on (others may read this)
## Sitting back shows something that is not seen every day: `what` ("feast", "custom", "event", "boat", "plough"), the
## line of words under it, and where it is. (For an album of such moments.)
signal special(what: String, line: String, at: Vector3)
var idle := 0.0             # seconds since the player last touched anything at all
var by_itself := false      # the sitting back that is on began by itself
var _home: Array = []       # the player's own view when it began: [where, how near]
var _back := false          # a finger that ended it is still down: lifted without having moved the view, the view goes home
var _moved := false         # ...it has moved the view
var _eat := -9              # the frame in which a press ended it (a phone tells of one touch twice: both are that press)
var _tap_ms := -99999       # ...and when: the tap that comes of that press does nothing else
var pace := 1.0             # how fast the night is going by just now (1 = as always)
var went := 0               # how often the camera has gone somewhere by itself (review)
var on := true              # off for the automatic player and for pictures, which set their own speed
var _touch := 99.0          # seconds since the player last moved the view
var _acts := {}             # festival scenes already shown
var _todo: Array = []       # [where (Callable), zoom, seconds waited]: the scene the camera is about to go to
var _diary_t := 0.0
var _still := 99.0          # seconds since the camera was last at an event

func setup(m: Node) -> void:
	main = m
	g = m.game
	a = g.agents
	rig = m.rig
	ui = m.ui
	walk = m.walk
	eye = EventCam.new(m)
	show = Programme.new(m, eye)
	rig.dragged.connect(func() -> void:
		_touch = 0.0
		_moved = true
		ui.letterbox_off())
	rig.touched.connect(func() -> void:
		_touch = 0.0
		_moved = true)
	rig.tapped.connect(func(_p: Vector2) -> void: _touch = 0.0)
	g.spot.connect(func(_text: String, kind: int, where: Callable) -> void:
		if kind % Later.of("notes").OWN == 1:   # a warning: trouble
			_want(where, FOE_ZOOM))
	g.firsts.glance.connect(func(where: Callable) -> void: _want(where, EVENT_ZOOM))   # the first beam, the first charcoal
	g.drama.connect(func(where: Callable, secs: float) -> void:
		# everybody's moment: in close, and the picture is framed like a film for as long as it lasts
		_want(where, DRAMA_ZOOM)
		if on and Prefs.auto_cam and not busy():
			ui.letterbox(secs))

func tick(dt: float) -> void:
	_touch += dt
	idle += dt
	if not main.playing or ui.title != null:
		_set_pace(1.0)
		_todo = []
		eye.let_go()
		idle = 0.0
		if touring:
			stop_tour()
		return
	if not touring and idle >= SIT_AFTER and may_sit():
		if not ui.sitting_down():
			ui.sit_back(true)
	elif ui.sitting_down():
		ui.sit_up()
	_night(dt)
	_diary_t -= dt
	if _diary_t <= 0.0:
		_diary_t = 1.5
		_write()
	_still = 0.0 if eye.on else _still + dt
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
		if touring and act.key != "main":   # an evening's small scenes: the director finds those as it finds any group (Shots)
			continue
		if act.key == "main" or _todo.is_empty():
			_want(func() -> Vector3: return act.where() if f.acts.has(act) and act.where() != Vector3.ZERO else Vector3.INF, EVENT_ZOOM)
	if _todo.is_empty() and (touring or _still > REST) and g.outing.calls():   # the ruler sets out, or the elephant goes to bathe (it takes the camera from nothing else)
		var st = g.outing.st
		_want(func() -> Vector3: return g.outing.where() if g.outing.on_show() and (st == "wash") == (g.outing.st == "wash") else Vector3.INF, EVENT_ZOOM)
	if _acts.size() > 40:
		for k: Variant in _acts.keys():
			if not f.acts.has(k):
				_acts.erase(k)

func _want(where: Callable, zoom: float) -> void:
	if not on or not Prefs.auto_cam:
		return
	_todo = [where, zoom, 0.0]
	if touring:   # the director takes it from here; should trouble end the sitting back, the scene is still wanted
		show.event(where, zoom)
		if zoom != FOE_ZOOM:
			_todo = []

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
	var p: Vector3 = where.call()
	if p == Vector3.INF:
		return
	var act: Festival.Act = null
	if g.fest != null:
		for x: Festival.Act in g.fest.acts:
			if x.where() != Vector3.ZERO and x.where().distance_to(p) < EventCam.SAME and (act == null or x.parts.size() > act.parts.size()):
				act = x
	if eye.left(p, act, EventCam.BESIDE if z == EVENT_ZOOM else 2.0):   # (the player was there and has gone: that is that. Trouble next door is another matter)
		return
	went += 1
	eye.go(where, z)

# ---------- sitting back ----------

## May sitting back begin by itself now? Never where the player is in the middle of something, or was asked something.
func may_sit() -> bool:
	if not on or not Prefs.sit_back or g.run != null or not main.playing or ui.title != null or ui.hidden or not ui.visible:
		return false
	if not ui.placing.is_empty() or ui.sheet.visible or ui.pop_kind != "" or ui.card_open() or ui.rui.modal_open():
		return false
	if walk.mode != "" or (ui.tutor != null and ui.tutor.on) or ui.speed <= 0 or a.has_foe() or ui._alert:
		return false
	return not Loading.busy

func start_tour(itself := false) -> void:
	if touring:
		return
	touring = true
	by_itself = itself
	_home = [rig.target, rig.zoom, CamRig.spin]
	_back = false
	if walk.mode != "":   # whoever was walked goes their own way again, a game in hand is put away, a card is shut
		walk.close()
	show.begin()
	ui.tour_changed()

func stop_tour() -> void:
	if not touring:
		return
	touring = false
	idle = 0.0
	show.end()
	ui.tour_changed()

func _tour(dt: float) -> void:
	if not ui.hidden:
		stop_tour()
		return
	if walk.mode != "" or a.has_foe():   # somebody has been chosen all the same; or trouble has come, which wants the player:
		give_back(false)                   # the interface is theirs again, and the camera goes where it is wanted
		return
	show.tick(dt)

## Back to playing: the interface is there again, whole, and (`home`) the view is where the player left it.
func give_back(home := true) -> void:
	if not touring:
		return
	var was := by_itself
	ui.set_hidden(false)   # (ends the programme)
	if home:
		go_home()
	if was and not Prefs.told_sit:   # the first time it came by itself: how to have it at will, and where to switch it off
		Prefs.told_sit = true
		Prefs.save_all()
		ui.notes.news(L.t("sit_tip"), 0)

## The view goes back to where the player had it, unless the camera is wanted elsewhere just now.
func go_home() -> void:
	if _home.is_empty() or not _todo.is_empty() or ui._alert:
		return
	rig.target = _home[0]
	rig.zoom = float(_home[1])
	rig.face(float(_home[2]))
	rig._has_goal = false
	rig._zoom_goal = -1.0
	rig._wheel = -1.0
	_home = []

## Every touch, click, key and turn of the wheel, before anything else gets it (Main._input).
func heard(ev: InputEvent) -> void:
	var finger: bool = (ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT) or ev is InputEventScreenTouch
	var press: bool = (ev is InputEventMouseButton or ev is InputEventScreenTouch or ev is InputEventKey or ev is InputEventJoypadButton) and ev.is_pressed() and not ev.is_echo()
	var moves: bool = ev is InputEventMagnifyGesture or ev is InputEventPanGesture
	if press or moves or ev is InputEventMouseMotion or ev is InputEventScreenDrag:
		idle = 0.0
		ui.sit_up()
	if finger and not ev.is_pressed():
		if _back and not _moved:
			go_home()
		elif _back:
			_tap_ms = -99999   # (it became a drag: the next tap is a tap)
		_back = false
		return
	if not (press or moves):
		return
	if not touring:
		if ev is InputEventKey and press and KEY_ESCAPE in [ev.physical_keycode, ev.keycode]:   # Esc, whatever else it shuts: the view is the player's
			_touch = 0.0
			eye.by_hand()
		if finger and Engine.get_process_frames() - _eat <= 1:   # the same press, told a second time: for the map alone, too
			main.get_viewport().set_input_as_handled()
			rig._unhandled_input(ev)
		return
	if finger and ui.on_watch(ev.position):   # one of the few buttons: that is what it does
		return
	_eat = Engine.get_process_frames()
	_tap_ms = Luck.ms()
	if finger:   # the interface is back at once; the press itself goes to the map alone, so that it can become a drag
		_back = true
		_moved = false
		give_back(false)
		main.get_viewport().set_input_as_handled()
		rig._unhandled_input(ev)
	elif moves or (ev is InputEventMouseButton and ev.button_index >= MOUSE_BUTTON_WHEEL_UP and ev.button_index <= MOUSE_BUTTON_WHEEL_RIGHT) \
			or (ev is InputEventKey and ev.physical_keycode in VIEW_KEYS):
		give_back(false)   # a wheel, a pinch, the keys that move the map: the view is the player's from where it is
	else:
		give_back(true)
		main.get_viewport().set_input_as_handled()

const VIEW_KEYS := [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_A, KEY_D, KEY_W, KEY_S, KEY_EQUAL, KEY_MINUS, KEY_KP_ADD, KEY_KP_SUBTRACT]

## The tap that gave the screen back is not also a tap on the map (Main._on_tap asks).
func tap_spent() -> bool:
	var yes := Luck.ms() - _tap_ms < 700
	_tap_ms = -99999
	return yes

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
