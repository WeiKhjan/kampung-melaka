class_name Walk
extends CanvasLayer
## Watching one villager, and walking about as one. A tap on somebody brings up a small card: who they are and what they are
## doing. "Follow" takes the camera to them and stays with them through their day; "Walk" hands them over to the player's thumb
## (or WASD / arrows): no tasks, only a stroll — greet people, sit down, eat, join in, stroke the cat, lend a hand where people
## are at work, and leave whenever one likes.

const CLOSE := 3.6           # how close the view goes
const REACH := 1.15          # how near somebody must be to be greeted
const ZONE := 0.55           # the part of the screen (from the left) in which a thumb steers
const R := 58.0              # radius of the stick
const BRUSH := 0.42               # nearer than this somebody is in the way
const TOP := 1.2             # walking speed with the stick right out

## More places to sit than the evening's visitors use: [building, x, z, height, facing (degrees), seat].
const SEATS := [["jeti", 0.7, 1.65, 0.23, -90.0, "legs"], ["taman", 1.0, 1.72, 0.0, 0.0, "floor"], ["taman", 0.65, 1.45, 0.026, 142.0, "floor"]]

var g: Game
var a: Agents
var rig: CamRig
var ui: UI
var main: Node
var who: Agents.Unit
var zoom_to := CLOSE         # how close the view goes to whoever is followed (further off, the way there is the long move)
var mode := ""               # "" nobody, "card" just tapped, "follow", "walk"
var act := ""                # while walking: "" on foot, sit, eat, join, pet
var act_t := 0.0
var root: Control
var card: PanelContainer
var acts: ActRow             # what one can do here, each deed in a place of its own
var stick: Control
var word: Label              # what they are doing
var say: Label               # what they are saying (Talk)
var shy := false             # a photograph is being taken: the card keeps out of it
var talk_layer: Control      # a few words over the heads of people greeting or chatting, when the view is close
var bubbles         # ...and who puts them there (what is said: Says)
var doing             # small pictures over heads: what somebody has just begun to do
var _key := ""
var _acts_key := ""
var _acts_act := ""          # what was being done when they were last laid out
var _held := 0.0             # the player has moved the view: wait a little before going back
var _glide := false
var _tour_progress := 0.0
var _tour_from := Vector3.ZERO
var _tour_focus := Vector3.ZERO
var _tour_zoom := 0.0
var _tour_distance := 0.0
var _joy := -1               # finger on the stick (-2 = mouse)
var _joy_at := Vector2.ZERO
var _joy_v := Vector2.ZERO
var _fingers := {}
var _pinch := 0.0
var _seat: Array = []
var _cat: Kin.Pet
var _job: Game.Bld           # the workplace where a hand is being lent
var _job_slot := 0           # the place in their own routine to go back to
var _job_t := 0.0            # seconds worked there since the last word of thanks
const HELP_NEAR := 1.0       # how near the door of a workplace counts as being there
const HELP := 1.0            # how much of a worker somebody lending a hand is
const HELP_THANKS := 12.0    # seconds of work between the little signs that it counts
var _way := Vector2.ZERO
var boat            # the sampan, and being out on the water in it
var meet               # the panel of a talk, or of what there is to do at a building
var eyes                       # (EyeWalk) the same walk seen out of the walker's own eyes
var view            # the nearer, lower view of a walk; view.closer(point) and view.back() are there for others
var _deed := {}              # what is being done (Deeds) ...
var _deed_b: Game.Bld        # ...and where
var _begun := false          # it is under way: they are at the place for it, and what it takes has been taken
var _deed_to: Array = []     # the place for it: [where, height, facing, seat]
var _crew: Agents.Unit       # the one of the building we are going over to, for a talk
var _errand_here := false    # it is the errand's business, not a deed of the building
var real := 0.016            # this frame in the player's own seconds, whatever the speed of the game
var play               # the deed in hand is one played with one's own hands (the kite, the congkak board)
const PLACE_NEAR := 0.75     # how near the edge of a building counts as being there
const DEED_WALK := 7.0       # seconds after which whoever has not got to the place for a deed does it where they stand
var err_box: PanelContainer  # what the errand in hand asks for next
var _err_key := ""
var _spot_b: Game.Bld
var _place_t := 0.0
var _word_w := 0.0           # how wide the longest of what they have been doing was
var _cross := true           # the crossroads of whoever is walked as lies open on the card (false: put by for now)
var find_box: PanelContainer # the line that is out, and what has just been caught or picked up (Finds)
var _find := {}              # the last catch or find, as Finds.take gives it
var _find_t := 0.0           # seconds it stays up
var _find_key := ""
var _cue := Vector3.ZERO     # what the fishing animation is to show: a bite, the pull, the catch held up
var _pick := -1              # the spot whose thing is being picked up
var _pick_t := 0.0
const FIND_SHOW := 4.5       # seconds a find stays on the screen (a new kind, with its page: twice that)

func setup(game: Game, cam: CamRig, u: UI, m: Node) -> void:
	g = game
	a = game.agents
	g.dying.connect(func(x: Agents.Unit) -> void:   # whoever is walked as, followed or looked at has died
		if who == x:
			close())
	rig = cam
	ui = u
	main = m
	layer = 4
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var th := Theme.new()
	if ui.font:
		th.default_font = ui.font
	root.theme = th
	add_child(root)
	stick = Control.new()
	stick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stick.set_anchors_preset(Control.PRESET_FULL_RECT)
	stick.draw.connect(_draw_stick)
	root.add_child(stick)
	talk_layer = Control.new()
	talk_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	talk_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(talk_layer)
	bubbles = Bubbles.new(self)
	doing = Doing.new(self)
	card = PanelContainer.new()
	root.add_child(card)
	acts = ActRow.new()
	root.add_child(acts)
	card.visible = false
	meet = Meet.new(self)
	boat = Boating.new(self)
	view = WalkCam.new(self)
	eyes = EyeWalk.new(self)
	err_box = PanelContainer.new()
	err_box.visible = false
	err_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(err_box)
	find_box = PanelContainer.new()
	find_box.visible = false
	find_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(find_box)
	rig.dragged.connect(func() -> void:
		_held = 3.5
		_tour_progress = 0.0
		come_back(true))
	rig.touched.connect(come_back)
	rig.tapped.connect(func(_at: Vector2) -> void: come_back())
	a.lead = _drive
	g.court.walk = self
	a.seen = func(u: Agents.Unit, d: Vector2) -> Vector2: return Front.face(self, u, d)

# ---------- whom ----------

func open(u: Agents.Unit) -> void:
	if mode == "walk":
		return
	if u != who:
		_word_w = 0.0
	who = u
	if mode != "follow":
		mode = "card"
	else:
		_glide = true
	_held = 0.0
	a.starred = u
	_key = ""

func follow() -> void:
	if mode == "walk":   # (sitting back while walking one of them: they are let go of first, a game in hand is put away)
		leave()
	mode = "follow"
	_glide = true
	_tour_progress = 0.0
	_held = 0.0
	_key = ""
	if ui.sheet.visible:
		ui.close_sheet()

func can_walk(u: Agents.Unit) -> bool:
	if g.court.is_sultan(u):   # the Sultan, on his birthday (Court)
		return g.court.can_take()
	return (u.role == "villager" or u.role == "kin") and u.ill <= 0.0 and u.director == null and u.ride == null   # (ride: being taken across in the landing boat; busy until they are ashore)

func walk() -> void:
	var u := who
	if u == null or not can_walk(u):
		return
	mode = "walk"
	_glide = true
	_key = ""
	_acts_key = "-"
	acts.clear()
	_word_w = 0.0
	act = ""
	if ui.sheet.visible:
		ui.close_sheet()
	ui.bar.visible = false
	if g.court.is_sultan(u):   # he does none of a villager's things: no errand, no line in the water, nobody's own
		g.court.take()
		return
	a.take(u)
	u.led = true
	_cross = true
	_find_t = 0.0
	g.finds.show(true)
	if g.bonds.my_unit() == null:
		become(u)
	boat.greet()
	if not UI.fingers and not Prefs.told_keys and not (ui.tutor != null and ui.tutor.on):   # (the guide shows the keys itself)
		Prefs.told_keys = true
		Prefs.save_all()
		ui.toast(L.t("walk_keys"), 0)

## The first villager one walks as is the player's own from then on, until another is chosen.
func become(u: Agents.Unit) -> void:
	if g.bonds.can_be_me(u) and not g.bonds.is_me(u):
		g.bonds.become(u)
		_key = ""
		ui.toast("★ " + L.t("me_new", [a.name_of(u)]), 2)

## Out for a walk as the player's own villager, from wherever the camera is.
func as_me() -> void:
	var u = g.bonds.my_unit()
	if u == null:
		var best := 1e9
		for m in a.folk:
			var d := Vector2(rig.target.x, rig.target.z).distance_to(m.pos)
			if can_walk(m) and m.node.visible and d < best:
				best = d
				u = m
		if u == null:
			return
	if not can_walk(u):
		ui.toast(L.t("me_ill" if u.ill > 0.0 else "me_busy", [a.name_of(u)]), 1)
		open(u)
		return
	open(u)
	walk()

## The villager goes back to what they were about, from where they stand.
func leave() -> void:
	var u := who
	_out = -1.0
	meet.shut()
	if mode == "walk" and g.court.is_sultan(u):
		g.court.let_go()   # (he walks back to the Palace with his people)
	if u != null and u.led:
		g.stall.let_go()   # (whatever was going on at its counter: what is paid for is theirs)
		_rise()
		boat.quit(u)
		u.led = false
		u.state = "idle"
		u.timer = 0.4
		u.pause = 0.0
		u.vel = 0.0
	elif boat.on or (u != null and mode == "walk"):   # (called away: Agents._held has let go of them already)
		_put_away()
		boat.quit(u)
	_joy = -1
	_joy_v = Vector2.ZERO
	_fingers.clear()   # (they are lifted when nobody is listening: the next walk would wait for them)
	g.finds.show(false)
	if mode == "walk":
		mode = "follow"
		ui.bar.visible = ui.placing.is_empty() and not ui.sheet.visible
	_key = ""

func close() -> void:
	leave()
	who = null
	mode = ""
	stick.queue_redraw()   # (straight from a walk, when the one walked has died: _process stops here, so the stick would stay
	ui.quest_box.visible = true   # on the screen and the task would not come back)
	a.starred = null
	_key = ""

func busy() -> bool:
	return mode == "walk"

## Whoever was walked is no longer there (left the kampung, taken away): what was in hand goes with them,
## a game above all, whose board would otherwise stay on the screen.
func _put_away() -> void:
	if play != null:
		play.stop()
		play = null
	_deed = {}
	_crew = null
	_deed_b = null
	_deed_to = []
	_errand_here = false
	_job = null
	_seat = []
	_pick = -1
	if act == "fish":
		g.finds.stop()
		_cue = Vector3.ZERO
		if who != null and is_instance_valid(who.node):
			Chars.set_cue(who.node, _cue)
	if _cat != null:
		_cat.held = false
		_cat = null
	act = ""
	act_t = 0.0
	_acts_key = "-"

## One step back, as Escape and the Back button of a phone ask for: what is said is put away, a game in hand
## ends (with its kind word), then the villager is let go of, then the card closes. False: nothing was open.
func back() -> bool:
	if mode == "" or ui.title != null:
		return false
	if meet.on():
		meet.shut()
	elif mode == "walk" and play != null and who != null:
		_do("done")
	elif mode == "walk" and eyes.back():
		pass
	elif mode == "walk":
		leave()
	else:
		close()
	return true

# ---------- a look at something else ----------

const VISIT := 12.0          # seconds the view stays with what the player asked to see; with a raid, until that is over
const AFTER := 3.5           # ...and so long after it is over
var _out := -1.0             # for how long the view has been away from whoever is walked (-1: it is with them)
var _out_where := Callable()
var _out_zoom := 6.5
var _out_end := 0.0          # since when it has been over
var _out_spin := 0.0         # how the view was turned before

## Is the view at something the player has asked to see, while the one walked stands and waits?
func out() -> bool:
	return _out >= 0.0

## Off to see something (UI.go_see) in the middle of a walk, as at any event (EventCam), and then back again: when it is over, after a
## while, or as soon as the player steers, drags or taps. False: not now, there is a game in hand.
func look_out(where: Callable, zoom: float) -> bool:
	if mode != "walk" or who == null or play != null:
		return false
	meet.shut()
	if not out():
		_out_spin = Eyes.was if Eyes.on else rig.heading()
	_out = 0.0
	_out_end = 0.0
	_out_where = where
	_out_zoom = zoom
	rig.with_one = false
	if not Eyes.on:   # (else when they are shut: the usual view goes)
		ui.main.moments.eye.go(where, zoom)
	return true

## The view is with the one walked again. `held`: the player is dragging it, and it waits as ever for them to have done.
func come_back(held := false) -> void:
	if not out():
		return
	_out = -1.0
	ui.main.moments.eye.let_go()
	_glide = true
	if not held:
		_held = 0.0
		if absf(angle_difference(rig.heading(), _out_spin)) > 0.01 and not Eyes.on:
			rig.round_to(_out_spin)

func _visit(dt: float) -> void:
	if not out() or Eyes.on:
		return
	_out += dt
	var eye: EventCam = ui.main.moments.eye
	var p: Vector3 = _out_where.call() if _out_where.is_valid() else Vector3.INF
	if stick_moved() or play != null or meet.on():
		come_back()
	elif p == Vector3.INF:   # over: what is left of it
		_out_end += dt
		if _out_end > AFTER:
			come_back()
	elif _out > VISIT and not a.has_foe():
		come_back()
	elif not eye.on:   # (the next of the raiders: the one it was with has fallen)
		eye.go(_out_where, _out_zoom)

# ---------- every frame ----------

func _process(dt_: float) -> void:
	rig.keys = mode != "walk"
	var dt := dt_ / Engine.time_scale if Engine.time_scale > 0.0 else 0.016
	if dt > 0.1:
		dt = 0.1
	real = dt
	if who != null and (who.gone or not is_instance_valid(who.node)):
		_put_away()
		who = null
		if mode != "":
			close()
	if mode == "walk" and who.director != null:   # a festival has asked for them
		leave()
	_visit(dt)
	rig.with_one = mode == "walk" and not out() or (mode == "follow" and _held <= 0.0)
	if _glide:
		rig._wheel = -1.0
	_duck(dt)
	_chatter(dt)
	boat.frame(dt)
	view.frame(dt)
	eyes.frame(dt)
	if OPEN_ROOF:
		_open_up(dt)
	if mode == "":
		card.visible = false
		acts.visible = false
		err_box.visible = false
		find_box.visible = false
		return
	if ui.title != null:
		close()
		return
	Solid.work()
	_held = maxf(0.0, _held - dt)
	if mode != "card" and _held <= 0.0 and not out():
		var at := who.node.position
		rig._has_goal = false
		var goal := Vector3(at.x, 0, at.z)
		if _glide and zoom_to != CLOSE:
			_tour_move(goal, dt)
		else:
			rig.target = rig.target.lerp(goal, 1.0 - exp(-dt * (3.0 if _glide else 5.0)))
			if _glide:
				var z = view.zoom() if mode == "walk" else zoom_to
				rig.zoom = lerpf(rig.zoom, z, 1.0 - exp(-dt * 2.4))
				if absf(rig.zoom - z) < 0.05:
					_glide = false
	_draw_card()
	_place()
	if mode == "walk":
		ui.bar.visible = false
		ui.quest_box.visible = false
		_keys()
		meet.tick(dt)
		_actions()
		_errand_line()
		_find_line(dt)
		if act == "":   # (a child standing by people at work is watching them)
			g.hayat.near(who, dt_)
			g.finds.startle(who, clampf(_joy_v.length(), 0.0, 1.0) if who.vel > 0.3 else 0.0)
	else:
		ui.quest_box.visible = true
		acts.visible = false
		err_box.visible = false
		find_box.visible = false
	stick.queue_redraw()

## Sitting back: ease away from the last villager, rise above intervening roofs on
## a long trip, then settle into the same soft tracking as ordinary follow.
func _tour_move(goal: Vector3, dt: float) -> void:
	if _tour_progress == 0.0:
		_tour_from = rig.target
		_tour_zoom = rig.zoom
		_tour_distance = _tour_from.distance_to(goal)
		_tour_focus = goal
	var span := maxf(_tour_distance, absf(_tour_zoom - zoom_to))
	var duration := clampf(1.65 + 0.095 * span, 1.65, 4.8)
	_tour_progress = minf(1.0, _tour_progress + dt / duration)
	var t := smoothstep(0.0, 1.0, _tour_progress)
	var rise := clampf((_tour_distance - 3.0) * 0.4 - maxf(0.0, _tour_zoom - zoom_to) * 0.5, 0.0, 9.0)
	_tour_focus = _tour_focus.lerp(goal, 1.0 - exp(-dt * 5.0))
	rig.target = _tour_from.lerp(_tour_focus, t)
	rig.zoom = lerpf(_tour_zoom, zoom_to, t) + rise * 4.0 * t * (1.0 - t)
	if _tour_progress >= 1.0:
		_glide = false

func _place() -> void:
	var s := root.get_viewport_rect().size
	card.reset_size()
	var left := stick_home().x + R + 14.0   # (the thumb's place)
	acts.columns = clampi(int((s.x - left - 14.0 - ui._side.y + ActRow.GAP) / (ActRow.W + ActRow.GAP)), 2, ActRow.MOST)
	acts.seat(Vector2(s.x - 14.0 - ui._side.y, s.y - 16.0 - ui._inset_b))
	var y := s.y - card.size.y - 10.0 - ui._inset_b
	if mode != "walk" and ui.bar.visible:
		y = ui.bar.position.y - card.size.y - 8.0
	card.position = Vector2((s.x - card.size.x) * 0.5, y)
	if mode == "walk" and s.x < s.y * 1.2:   # out of the way of the thumbs: at the top on a narrow screen
		card.position = Vector2((s.x - card.size.x) * 0.5, ui._top_bottom + 8.0)
	if meet.on() and s.x > s.y * 1.2:   # beside the panel, not under it
		card.position.x = clampf(meet.box.position.x - card.size.x - 8.0, 8.0, card.position.x)
	elif mode == "walk" and not g.hayat.now(who).is_empty():   # their crossroads or their promise is on it: to the side, not in front of whoever is walking
		card.position = Vector2(s.x - card.size.x - 14.0 - ui._side.y, ui._top_bottom + 8.0)
	elif mode == "walk" and s.x >= s.y * 1.2:   # between the thumb's place and the place of all one could do, or if it is too wide for that, out of the way at the top: not by how many buttons there are just now, or its own would move with them
		var end := s.x - 14.0 - ui._side.y - acts.columns * (ActRow.W + ActRow.GAP)
		if card.size.x <= end - left:
			card.position.x = clampf(card.position.x, left, end - card.size.x)
		else:
			card.position = Vector2(s.x - card.size.x - 14.0 - ui._side.y, ui._top_bottom + 8.0)
	card.visible = not ui.hidden and not shy and ui.placing.is_empty() and (mode == "walk" or not ui.sheet.visible)

## Portrait, name, community and what they are doing; on the card also where they work and live, with whom, and what
## they have been doing today; then what one can do.
func _draw_card() -> void:
	var u := who
	if g.court.mine(u):   # the Sultan and his people have a card of their own
		g.court.card(self)
		return
	if g.outing.mine(u):   # so have the ruler and those who go with them on a feast day (Outing)
		g.outing.wave.card(self)
		return
	var full := mode == "card"
	if full and Luck.ms() > _about_at:
		_about_at = Luck.ms() + 500
		_about = about(u)
	var key := "%s|%d|%d|%s|%s|%s|%s|%s" % [mode, u.serial, L.lang, u.kind + ":" + u.togs, can_walk(u), u.pin, g.bonds.is_me(u), str(_about) if full else ""]
	if mode == "walk":
		key += "|%s|%s|%s|%s" % [g.hayat.key(u), _cross, _where(g.hayat.other(u)), meet.on()]
	if key != _key:
		_key = key
		for c in card.get_children():
			c.queue_free()
			card.remove_child(c)
		var slim := not full
		card.add_theme_stylebox_override("panel", ui.sbox(Color(UI.PAPER, 0.96), UI.R_PANEL, UI.TEAK, 3, 7 if slim else 10))
		var col := ui.vbox(6)
		card.add_child(col)
		var h := ui.hbox(9)
		col.add_child(h)
		say = null
		if mode != "walk" and speaks(u):   # what they have to say, under their name
			say = ui.lbl("", 16 if slim else 17, UI.TEAK, true)
			say.custom_minimum_size = Vector2(250, 0)
			col.add_child(say)
		h.add_child(ui.pic(face_key(u), 44 if slim else 62, true))
		var v := ui.vbox(0)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(v)
		var top := ui.hbox(6)
		v.add_child(top)
		top.add_child(ui.icon("c_" + u.comm, 20))
		top.add_child(ui.lbl(a.name_of(u), 19 if slim else 22, UI.MAROON))
		word = ui.lbl("", 16 if slim else 18, UI.INK)
		word.custom_minimum_size = Vector2(112, 0)
		v.add_child(word)
		var pin := func() -> void:
			u.pin = not u.pin
			main.sfx.play("good" if u.pin else "tap")
		if slim:
			if mode != "walk" and can_walk(u):
				h.add_child(ui.ibtn("walk", walk, 1, L.t("walk_as")))
			if mode != "walk" and has_life(u):
				h.add_child(ui.ibtn("star", pin, 2 if u.pin else 1))
			if mode != "walk" and has_life(u):
				h.add_child(ui.ibtn("book", func() -> void: ui.book.open_life(u), 1))
			if mode == "walk" and g.bonds.is_me(u):
				h.add_child(ui.ibtn("hero", ui.book.open_me, 1))
			if mode == "walk":
				h.add_child(ui.ibtn("back", leave, 1, L.t("walk_leave")))
				if not meet.on():   # (a talk comes first: their crossroads can wait)
					_life_rows(col, u)
			else:
				h.add_child(ui.ibtn("close", close, 1))
		else:
			var x := ui.ibtn("close", close, 1)
			x.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			h.add_child(x)
			var wide := minf(330.0, root.get_viewport_rect().size.x - 60.0)
			for e: Array in _about:
				var r := ui.hbox(6)
				col.add_child(r)
				r.add_child(ui.icon(e[0], 18))
				var what := ui.lbl(L.soft(e[1]), 15, UI.TEAK)
				if ui.text_w(e[1], 15) > wide - 26.0:   # (whom they live with can be a long line: it goes on below)
					what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
					what.custom_minimum_size = Vector2(wide - 26.0, 0)
				r.add_child(what)
			var row := ui.hbox(6)
			col.add_child(row)
			var l: Array = [ui.ibtn("eye", follow, 2, L.t("follow"))]
			if can_walk(u):
				l.append(ui.ibtn("walk", walk, 1, L.t("walk_as")))
			if has_life(u):
				l.append(ui.ibtn("star", pin, 2 if u.pin else 1, L.t("card_pin")))
			for b: Button in l:
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row.add_child(b)
			if has_life(u):   # their page in the kampung's book
				row.add_child(ui.ibtn("book", func() -> void: ui.book.open_life(u), 1))
	var now := L.t(Life.doing(u)) if act != "deed" or _errand_here else Deeds.title(_deed)
	if word.text != now:
		word.text = now
		_word_w = maxf(_word_w, ceilf(ui.text_w(now, 16 if mode != "card" else 18)))
		if mode != "card":   # (the buttons beside it do not move with every word)
			word.custom_minimum_size.x = maxf(112.0, _word_w)
	if say != null and is_instance_valid(say):
		var asleep := u.anim == "sleep" or not u.node.visible
		var line := "" if asleep else "“%s”" % Talk.line(g, u, int(Luck.ms() / 9000.0))
		if say.text != line:
			say.text = line
			say.visible = line != ""

## On the card of whoever the player walks as: the crossroads they stand at, with the ways open to them, or the
## promise they are keeping, with what is still to do and how long there is. See Hayat.
func _life_rows(col: VBoxContainer, u: Agents.Unit) -> void:
	var hy = g.hayat
	var nw = hy.now(u)
	if nw.is_empty():
		return
	var wide := minf(310.0, root.get_viewport_rect().size.x - 50.0)
	if str(nw["opt"]) == "":
		if not _cross:
			col.add_child(ui.ibtn("quest", func() -> void:
				_cross = true
				_key = "", 2, L.t("hy_cross"), 22))
			return
		var t := ui.lbl(hy.title(u), 19, UI.MAROON, true)
		t.custom_minimum_size = Vector2(wide, 0)
		col.add_child(t)
		col.add_child(ui.lbl(hy.about(u), 15, UI.INK, true))
		for o: Dictionary in hy.options(u):
			var b := ui.btn(L.soft(hy.way(u, o)), _choose.bind(str(o["id"])), 2, 17)
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.custom_minimum_size = Vector2(wide, UI.TOUCH)
			col.add_child(b)
			var ask = hy.asks(u, o)
			if ask != "":
				col.add_child(ui.lbl(ask, 13, UI.TEAK, true))
		col.add_child(ui.btn(L.t("hy_later"), func() -> void:
			_cross = false
			_key = "", 1, 15))
		return
	var head := ui.lbl(L.t("hy_vowed", [hy.way(u)]), 16, UI.MAROON, true)
	head.custom_minimum_size = Vector2(wide, 0)
	col.add_child(head)
	for e: Array in hy.tasks(u):
		var r := ui.hbox(6)
		col.add_child(r)
		r.add_child(ui.icon("check" if int(e[1]) >= int(e[2]) else "clock", 18))
		r.add_child(ui.lbl_two("%s  %d/%d" % [e[0], e[1], e[2]], 15, UI.INK, wide - 26.0))
	if hy.by_self(u):
		col.add_child(ui.lbl_clip(L.t("hy_self"), 13, UI.TEAK, wide))
	var whom := _where(hy.other(u))
	if whom != "":   # where to find the one it is about
		var r := ui.hbox(6)
		col.add_child(r)
		r.add_child(ui.icon("people", 18))
		r.add_child(ui.lbl_clip(whom, 14, UI.TEAK, wide - 26.0))
	var foot := ui.hbox(8)
	col.add_child(foot)
	var left := ui.lbl(hy.left(u), 14, UI.TEAK)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(left)
	var x := ui.btn(L.t("hy_drop"), func() -> void:
		hy.drop(u)
		_key = "", 1, 15)
	x.custom_minimum_size = Vector2(0, UI.TOUCH)
	foot.add_child(x)

## Where somebody is to be found just now: "Kesuma · Working · Paddy Field".
func _where(m: Agents.Unit) -> String:
	if m == null or m.gone or not is_instance_valid(m.node):
		return ""
	var b: Game.Bld = g.occ.get(Vector2i(int(m.pos.x), int(m.pos.y)))
	if b != null and (b.id == "jalan" or D.B[b.id].get("cat", "") == "decor" or ModelsDecor.CATALOGUE.has(b.id)):   # (a path or a flower bed is no address)
		b = null
	if not m.node.visible and m.home != null:
		b = m.home
	elif b == null and m.work != null and g.blds.has(m.work) and m.pos.distance_to(g.door(m.work)) < 2.5:
		b = m.work
	var s := "%s · %s" % [a.name_of(m), L.t(Life.doing(m))]
	return s + " · " + L.t("b_" + b.id) if b != null and g.blds.has(b) else s

func _choose(opt: String) -> void:
	if who != null and g.hayat.choose(who, opt):
		_key = ""

# ---------- words over heads ----------

## People who greet one another, sit talking or think aloud at their work say something one can read, when the view
## is near enough: words that fit the moment (Says), put over their heads by Bubbles.
func _chatter(dt: float) -> void:
	bubbles.frame(dt)
	doing.frame(dt)

## People with something to say (not the cat).
static func speaks(u: Agents.Unit) -> bool:
	return u.role in ["villager", "kin", "hero", "pendekar"]

## People whose life the kampung remembers: villagers, their children and their elders.
static func has_life(u: Agents.Unit) -> bool:
	return u.role == "villager" or u.role == "kin"

var _about: Array = []
var _about_at := 0

## What the card says about somebody beyond their name: [[picture, line], ...] — their work, their house and who shares
## it, and the last things they were seen doing (Moments keeps everybody's diary).
func about(u: Agents.Unit) -> Array:
	var out: Array = []
	var thread: Array = g.hayat.thread(u)   # the crossroads they stand at, or what they have taken on
	if not thread.is_empty():
		out.append(thread)
	if has_life(u) and u.pid > 0:
		out.append(["sun", L.t("hy_age", [g.hayat.years(u)])])
	if u.state == "recover" and (u.role == "pendekar" or u.role == "hero"):   # wounded: in a bed, or waiting for one and why (Wounded)
		out.append(Wounded.about(g, u))
	if g.sports.medal(u) != "":   # a garland won on Sports Day
		out.append(["star", g.sports.medal(u)])
	if u.role == "villager":
		out.append(["worker", L.t("b_" + u.work.id) if u.work != null and g.blds.has(u.work) else L.t("card_no_work")])
	if u.garb != "" and (u.role == "villager" or u.role == "kin"):   # the outfit set they own: on, or waiting at home for the end of work
		var own := Outfits.name_of(u.garb)
		if g.stall.since(u) > 0:   # (bought at the cloth stall: what sort, and when)
			own = L.t("garb_bought", [L.t("garb_set_%d" % Outfits.grade(u.garb)), g.stall.since(u)])
		out.append(["garb", L.t("garb_on" if a.in_garb(u) else "garb_later", [own])])
	if u.role == "villager" or u.role == "kin":
		if u.home != null and g.blds.has(u.home):
			var names: PackedStringArray = []
			for l: Array in [a.folk, a.kin]:
				for o: Agents.Unit in l:
					if o != u and o.home == u.home and not o.gone and names.size() < 3:
						names.append(a.name_of(o))
			out.append(["home", L.t("b_" + u.home.id) if names.is_empty() else L.t("card_with", [L.t("b_" + u.home.id), ", ".join(names)])])
		elif u.role == "villager":
			out.append(["home", L.t("card_no_home")])
	var doing := Life.doing(u)
	var n := 0
	for k in range(u.diary.size() - 1, -1, -1):
		var e: Array = u.diary[k]
		if (k == u.diary.size() - 1 and e[1] == doing) or n >= 3:
			continue
		n += 1
		var part := Moments.part_of(float(e[0]))
		out.append(["moon" if part == "pt_evening" or part == "pt_night" else "sun", "%s · %s" % [L.t(part), L.t(e[1])]])
	return out

static func face_key(u: Agents.Unit) -> String:
	# Age and work clothes can have fewer variations than the saved adult look.
	return Chars.face_key(u.kind, u.variant, u.age, u.togs, D.COMM_INFO[u.comm]["f" if u.fem else "m"] if (u.role == "villager" or u.role == "kin") and D.COMM_INFO.has(u.comm) else "")

# ---------- nothing in the way ----------

## Whatever stands between the camera and the one we are with goes for as long as it does (Sight, SeeThrough).
func _duck(dt: float) -> void:
	# (whoever is walked at every distance one can walk at, WalkCam.FAR and all: from there a crown covers the whole of them)
	var on := (mode == "walk" or (mode == "follow" and rig.zoom < 9.0)) and who != null and who.node.visible and not Eyes.on and not out()
	var reach := clampf(rig.zoom * 0.34, 0.9, 1.8) * lerpf(1.0, rig.tight * 0.85, rig.walk)   # (walking, the picture is nearer: less will do)
	_see_r = lerpf(_see_r, reach if on else 0.0, 1.0 - exp(-dt * 8.0))
	if not on and _see_r < 0.03:
		_see_r = 0.0
	if on:
		_see_p = who.node.global_position + Vector3(0, 0.3, 0)
	sight.frame(dt, rig, on, _see_p, [[who.pos, who.node.global_position.y]] if on else [], _see_r,
		not Eyes.on and (mode == "" or out()) and ui.title == null and ui.placing.is_empty() and not shy)   # (from here on it may be an event's: EventCam)
	if through == null:
		through = SeeThrough.new(g, rig, sight)
	through.frame(dt, ui.sel)

## Does a building on this plot, so tall, stand before somebody at p0?
static func _hides(r: Rect2, top: float, p0: Vector2, y0: float, dir: Vector2, rise: float, reach: float) -> bool:
	if r.grow(reach).has_point(p0):
		return true
	var side := Vector2(-dir.y, dir.x)
	for q in 5:
		var s := _enter(r, p0 + side * (q - 2) * 0.5 * (reach + 0.2), dir)
		if s >= 0.0 and y0 + s * rise < top + reach:
			return true
	return false

var _see_r := 0.0
var _see_p := Vector3.ZERO
var sight := Sight.new()     # who is to be seen: shared with the camera at an event
var through: SeeThrough      # and what steps aside for them

## How far along a ray a plot is met (-1: never).
static func _enter(r: Rect2, p: Vector2, d: Vector2) -> float:
	var t0 := 0.0
	var t1 := 8.0
	for k in 2:
		var lo := (r.position[k] - p[k]) / d[k]
		var hi := (r.end[k] - p[k]) / d[k]
		t0 = maxf(t0, minf(lo, hi))
		t1 = minf(t1, maxf(lo, hi))
	return t0 if t0 < t1 else -1.0

var _open_b: Game.Bld        # the building we are in, with its roof off
var _open_y := 0.0
const OPEN_ROOF := false   # the window in the roof shows whoever is indoors; lifting the whole roof off is kept for comparison
var _open_t := 0.0

## Inside a building, behind a wall or under a roof: the upper part of the house comes off for as long as that is so.
func _open_up(dt: float) -> void:
	var u := who
	var b: Game.Bld = null
	if (mode == "follow" or mode == "walk") and u != null and u.node.visible and rig.zoom < 9.0:
		b = g.occ.get(a._tile(u.pos))
		if b != null and (b.id == "jalan" or b.id == "sawah" or b.mesh == null):
			b = null
	if b != null:
		var l := local(b, u.pos)
		var d := rig.dir()
		var f := local(b, u.pos + Vector2(d.x, d.z)) - l
		if Solid.hides(Solid.seen(b), l.x, l.y, u.sl, Vector3(f.x, d.y, f.y)):
			_open_t = 0.8
			var y := snappedf(u.lift + 0.3, 0.1)
			if b != _open_b or absf(y - _open_y) > 0.05:
				var m := Solid.low(b, y)
				if m != null:
					_shut()
					_open_b = b
					_open_y = y
					b.mesh.mesh = m
		elif b == _open_b:
			_open_t -= dt
			if _open_t <= 0.0:
				_shut()
	if _open_b != null and b != _open_b:
		_shut()

func _shut() -> void:
	if _open_b != null and _open_b.mesh != null and is_instance_valid(_open_b.mesh):
		_open_b.mesh.mesh = Models.mesh(_open_b.id, _open_b.lvl, _open_b.variant)
	_open_b = null

# ---------- on foot ----------

## Called by Agents once per step for the villager in hand.
## carry: what the walker has in hand is seen as on anybody: the goods fetched for somebody (Bonds: a "fetch" errand
## on its way back), in the arms, on the head or on the shoulder, while they are on their feet.
func _tote(u: Agents.Unit) -> void:
	var e = g.bonds.errand
	var pk := ""
	if act == "" and not boat.on and not e.is_empty() and e["kind"] == "fetch" and int(e["step"]) == 1 and g.bonds.is_me(u) and Cargo.USUAL.has(e["r"]):
		pk = Cargo.take(e["r"], "gudang", float(e["n"]), u.fem, u.serial)
	if pk == "" and (act == "" or u.walking) and not boat.on:
		pk = g.homewater.tote(u)   # the household's vessel, filled at the Well, on its way to the house jar
		if pk != "":
			u.bear = Cargo.bear(pk)
	if pk != u.pack:
		u.pack = pk
		u.pack_own = pk != ""

var _slid := 1.0                 # which side they last went round something by
var _push_t := 0.0               # seconds they have hardly got on
var _held_way := Vector2.ZERO    # the way that is shut
var _poles: Array = []           # what the feasts have set up near them (Posts)...
var _poles_t := 0.0              # ...looked up again in so long

func _drive(u: Agents.Unit, dt: float) -> void:
	u.state = "led"
	u.node.visible = true
	u.foe = null
	_tote(u)
	if u.gr > 0.0:
		a._greeting(u, dt)
		return
	var v := _joy_v
	var way := CamRig.flat(Vector2(v.x + v.y, v.y - v.x) * 0.70711)   # right on the screen is (+x, -z), down is (+x, +z), as the view has been turned
	if act != "":
		if way.length() > 0.35 and act_t > 0.5 and play == null and act != "ride" and (act != "water" or g.water.let_go(self)):   # (a game in hand is not walked away from by a slip of the thumb, nor a boat on the water; out of the water one wades)
			_rise()
		else:
			if boat.on:
				boat.step(u, Vector2.ZERO, dt)
			_acting(u, dt)
			return
	if boat.on:
		boat.step(u, way, dt)
		return
	var want := clampf(way.length(), 0.0, 1.0)
	var goal := (0.45 + 0.55 * want) * TOP * want if want > 0.12 else 0.0
	if u.age != 1:
		goal *= 0.8 if u.age == 2 else 0.9
	goal *= sqrt(g.speed_at(u.pos)) * Court.pace(u)   # (the Sultan walks in state)
	if u.tipsy > 0:
		goal *= Agents.TIPSY_PACE   # tavern
	u.vel = move_toward(u.vel, goal, dt * (3.4 if goal > u.vel else 5.5))
	if want > 0.12:
		_way = way.normalized()
	if u.vel < 0.02:
		u.anim = "idle"
		_push_t = 0.0
		_held_way = Vector2.ZERO
		return
	a._face(u, _way, dt)
	if _held_way != Vector2.ZERO:   # something is in the way and there is no way along it: they stand, until the stick points elsewhere or the way is free
		if _way.dot(_held_way) > 0.95 and _room(u.pos + _way * 0.05, _way, u.lift) < -0.5:
			u.vel = 0.03
			u.anim = "idle"
			return
		_held_way = Vector2.ZERO
		_push_t = 0.0
	var was := u.pos
	var off := absf(angle_difference(u.node.rotation.y, a.yaw(_way)))
	var mv := u.vel * dt * clampf(1.4 - off, 0.15, 1.0)
	var y := u.lift
	var done := false
	var here := stand(u.pos, y) >= -0.5
	_poles_t -= dt
	if _poles_t <= 0.0:
		_poles_t = 0.25
		_poles = Posts.of_feast(g.fest, u.pos, 1.2) if g.fest != null else []
	var among := _among(u)
	mv *= among.z
	var on := (_way + Vector2(among.x, among.y)).normalized()
	# First with some room to spare: round the poles of a feast, and through somebody's own eyes an arm's length from a wall, along it. Only
	# where there is no such way, a narrow one: no gate and no lane is ever shut by that.
	for spare: bool in [true, false]:
		if not spare and Eyes.on and here and stand(u.pos + _way * 0.45, y) < -0.5:
			break   # (right before a wall: it need not fill the picture)
		for turn: float in ([0.0, 0.5, -0.5, 1.0, -1.0, 1.45, -1.45] if _slid >= 0.0 else [0.0, -0.5, 0.5, -1.0, 1.0, -1.45, 1.45]):   # (on along the side they slide already, not to and fro)
			var d := on.rotated(turn)
			var q := u.pos + d * mv * (maxf(0.6, cos(turn * 0.8)) if Eyes.on else cos(turn * 0.8))
			if spare and not _clear_of_poles(u.pos, q):
				continue
			var f := _room(q, d, y, 0.2 if spare and Eyes.on else 0.09)
			if f > -0.5 or (not here and _tile_ok(q)):
				u.pos = q
				if f > -0.5:
					u.lift = f
				done = true
				if turn != 0.0:
					_slid = turn
				break
		if done:
			break
	if not done:
		u.vel = 0.0
	# do they get anywhere? (a slow leaning along a wall counts for a while, so that one comes round a crate)
	_push_t = maxf(0.0, _push_t - dt * 2.0) if (u.pos - was).dot(_way) > mv * 0.3 else _push_t + dt * ((0.35 if Eyes.on else 1.0) if done else 4.0)
	if _push_t > 1.1:
		_held_way = _way
	if u.tipsy > 0 and done:   # tavern: the ground sways a little
		_way = _way.rotated(sin(a.clock * 2.3) * dt * 0.9)
	u.anim = "walk" if u.vel > 0.55 and done else ("stroll" if done else "idle")

## People in the way: one goes slower among them and a little to the side, where there is more room, and they make way as far as
## they can (ElbowRoom). Nobody ever stands so that there is no way past them. (x, y: to which side; z: how fast.)
func _among(u: Agents.Unit) -> Vector3:
	var out := Vector2.ZERO
	var slow := 1.0
	var side := _way.orthogonal()
	for o: Agents.Unit in ElbowRoom._who:
		if o == u or o.gone or not is_instance_valid(o.node) or not o.node.visible or absf(o.sl - u.lift) > 0.2:
			continue
		var d := o.pos + o.sep - u.pos
		var l := d.length()
		var by := o.pos.distance_to(u.pos)   # (also of those who have stepped aside already: a crowd is felt)
		if minf(l, by) > BRUSH or l < 0.01:
			continue
		if by > 0.01:
			slow = minf(slow, lerpf(1.0, lerpf(0.4, 1.0, clampf((by - 0.14) / (BRUSH - 0.14), 0.0, 1.0)), clampf((o.pos - u.pos).dot(_way) / by + 0.5, 0.0, 1.0)))
		var ahead := d.dot(_way) / l
		if l > BRUSH or ahead < 0.1:
			continue
		out -= side * signf(d.dot(side) if absf(d.dot(side)) > 0.01 else 0.5) * (BRUSH - l) * 2.2 * ahead
	out = out.limit_length(0.8)
	return Vector3(out.x, out.y, slow)

func _clear_of_poles(from: Vector2, to: Vector2) -> bool:
	for e: Array in _poles:
		var l := to.distance_to(e[0])
		if l < float(e[1]) + 0.13 and l < from.distance_to(e[0]):
			return false
	return true

func _tile_ok(q: Vector2) -> bool:
	var t := a._tile(q)
	return q.x > 0.4 and q.y > 0.4 and q.x < Terrain.N - 0.4 and q.y < Terrain.N - 0.4 and (g.terrain.walkable(t.x, t.y) or g.occ.has(t))

## The floor one step on, if the whole body fits there.
func _room(q: Vector2, d: Vector2, y: float, before := 0.09) -> float:
	var f := stand(q, y)
	if f < -0.5:
		return f
	var s := Vector2(-d.y, d.x) * 0.075
	for e: Vector2 in [d * before, s, -s]:
		if stand(q + e, maxf(y, f)) < -0.5:
			return -1.0
	return f

## Height of the ground or floor at a point for feet at height y; -1 where nobody can stand.
func stand(q: Vector2, y: float) -> float:
	if q.x < 0.4 or q.y < 0.4 or q.x > Terrain.N - 0.4 or q.y > Terrain.N - 0.4:
		return -1.0
	var t := a._tile(q)
	var b: Game.Bld = g.occ.get(t)
	if b == null and g.terrain.bridge.has(t):   # between the rails (the height of the planks is the ground's: Terrain.walk_y)
		if Gorge.on:
			return Gorge.stand(q)
		return 0.0 if absf(q.y - t.y - 0.5) < 0.36 or Terrain.water_dist(q.x, q.y) > 0.1 else -1.0
	if b == null and g.terrain.tile(t.x, t.y) == Terrain.WATER:   # the far end of a pier
		b = a.pier_at(q)   # stand
		if b == null:
			return -1.0
	if b == null or b.id == "jalan" or b.id == "sawah":
		if not g.terrain.walkable(t.x, t.y):
			return -1.0
		if g.terrain.has_trunk(t.x, t.y) and a._trunk(t).distance_to(q) < 0.16:   # stand
			return -1.0
		return 0.0
	var l := local(b, q)
	var wet := g.terrain.tile(t.x, t.y) == Terrain.WATER
	var up := Solid.STEP
	if b.id == "jeti" or b.id == "pelabuhan":
		up = 0.3
	elif b.id.begins_with("kubur"):
		up = 0.05   # nobody steps on a grave
	return Solid.floor_at(Solid.seen(b), l.x, l.y, y, up, wet)

## A point of the map in a building's own frame.
func local(b: Game.Bld, q: Vector2) -> Vector2:
	var half := Vector2(b.w() * 0.5, b.d() * 0.5)
	var o := q - Vector2(b.i, b.j) - half
	var cs := cos(b.rot)
	var sn := sin(b.rot)
	var l := Vector2(o.x * cs - o.y * sn, o.x * sn + o.y * cs)   # tools: a turned building keeps its own plan
	return b.plan() * 0.5 + (Vector2(-l.x, l.y) if b.flip else l)

# ---------- things to do ----------

func _acting(u: Agents.Unit, dt: float) -> void:
	act_t += dt
	if act != "work" and not u.walking:   # (at work they walk between the places of the routine)
		u.vel = 0.0
	if _seat.size() > 0:
		var to: Vector2 = _seat[0]
		u.pos = u.pos.move_toward(to, dt * 0.8)
		a._face(u, _seat[2], dt)
		if u.pos.distance_to(to) > 0.04:
			u.anim = "stroll"
			return
		u.lift = _seat[1]
		u.seat = _seat[3]
	match act:
		"sit":
			u.anim = "merry" if u.tipsy > 0 and _at_tavern() else ["idle", "look_up", "idle", "listen" if _near_person() != null else "idle"][int(act_t / 6.0) % 4]
		"eat":
			u.anim = "eat"
			if act_t > 14.0:
				act = "sit"
				act_t = 1.0
		"tuak":   # tavern
			u.anim = "drink" if int(act_t / 6.0) % 2 == 0 else "tuak_toast"
			if act_t > 6.0:
				u.tipsy = maxi(u.tipsy, u.cups)
			if act_t > 15.0:
				u.hold = ""
				act = "sit"
				act_t = 1.0
				_acts_key = "-"
		"join":
			u.song = true
			u.anim = "dance_free"
		"work":   # lending a hand: the routine of the place, as one of its workers would do it
			var b := _job
			if b == null or not g.blds.has(b) or b.woe != "" or g.works.is_site(b):
				_rise()
				return
			a._play(u, b, dt)
			b.active += 1
			b.eff += a._pace(u) * HELP
			_job_t += dt
			if not u.walking and u.beat != null:   # hands on the work, not on the way to it
				g.hayat.did(u, "work", b, dt)
			if _job_t >= HELP_THANKS:
				_job_t = 0.0
				g.stats["helped"] = float(g.stats.get("helped", 0.0)) + HELP_THANKS
				ui._on_floater(u.node.position + Vector3(0, 0.75, 0), "", (D.B[b.id].get("out", {"heart": 1}) as Dictionary).keys()[0])
		"pet":
			u.anim = "cat_play"
			if act_t > 9.2:
				_rise()
		"fish":
			_fish_on(u, dt)
		"pick":
			u.anim = "squat"
			_pick_t += dt
			if _pick_t > 0.8:
				var got = g.finds.pick(u, _pick)
				_rise()
				if not got.is_empty():
					_found(got)
		"deed":
			_deed_on(u, dt)
		"fell", "twigs":   # Clear Land by hand: one round, one tree (Felling)
			g.felling.led(self, u, dt)
		"water":   # play in the water (WaterPlay)
			g.water.led(self, u, dt)
		"ride":   # a passenger in the landing boat (BoatTrips)
			g.boats.led(self, u, dt)
		"dress":   # at the counter of the cloth stall (ClothStall)
			if not g.stall.lead(u, dt):
				_rise()

## Up again, on one's own feet.
func _rise() -> void:
	var u := who
	if u == null:
		return
	if act == "ride" and not g.boats.rise(self):   # (out on the water: the boatman turns for the pier first)
		return
	if act == "dress" and not g.stall.rise():   # (behind the hanging cloths, half dressed: a moment)
		return
	var y := u.lift
	if u.visit != null:
		a._leave_place(u)
	u.seat = ""
	u.song = false
	if _job != null:   # tools down
		_job = null
		u.slot = _job_slot
		u.beat = null
		u.beats = []
		u.why = "-"
		u.walking = false
		u.path = PackedVector2Array()
		u.pi = 0
		u.hold = ""
		u.face = Vector2.ZERO
		y = u.lift
	if play != null:
		play.stop()
		play = null
	if not _deed.is_empty():
		if _deed.get("do", "") in ["draw", "pour"] and is_instance_valid(u.node):
			Chars.set_cue(u.node, Vector3.ZERO)
		_deed = {}
		_crew = null
		_deed_b = null
		_deed_to = []
		_errand_here = false
		u.walking = false
		u.path = PackedVector2Array()
		u.pi = 0
		u.hold = ""
	u.lift = y
	if act == "water":
		g.water.rose(self)
	if act == "fish":
		g.finds.stop()
		_cue = Vector3.ZERO
		Chars.set_cue(u.node, _cue)
		if _find.is_empty() or _find_t <= 0.0:
			_find_key = ""
	act = ""
	act_t = 0.0
	_seat = []
	_pick = -1
	if _cat != null:
		_cat.held = false
		_cat = null
	_acts_key = "-"

# ---------- what a building offers (Deeds) ----------

func stick_moved() -> bool:
	return _joy_v.length() > 0.35

## The building at hand: the one we stand in, or the nearest whose edge or door is within reach and that has something to do.
func near_place() -> Game.Bld:
	if who == null:
		return null
	var now := Luck.ms() / 1000.0
	if now < _place_t and (_spot_b == null or g.blds.has(_spot_b)):
		return _spot_b
	_place_t = now + 0.15
	var p := who.pos
	var best := PLACE_NEAR
	var was := _spot_b
	_spot_b = null
	for b in g.blds:
		if absf(b.i + b.w() * 0.5 - p.x) > 5.0 or absf(b.j + b.d() * 0.5 - p.y) > 5.0 or not Deeds.any(b.id) or g.works.is_site(b) or b.woe != "":
			continue
		var q := Vector2(clampf(p.x, b.i, b.i + b.w()), clampf(p.y, b.j, b.j + b.d()))
		var d := q.distance_to(p)
		if not D.is_decor(b.id) and g.door(b).distance_to(p) < 0.6:
			d = minf(d, -0.01)   # at its door a building comes before the field or the neighbour's plot one stands on
		if D.B[b.id]["cat"] == "decor" and d > 0.0:
			d += 0.2   # a lamp by the door is not what one came for
		if b == was:
			d -= 0.1   # no flickering between two neighbours
		if d < best:
			best = d
			_spot_b = b
	return _spot_b

func do_deed(b: Game.Bld, d: Dictionary) -> void:
	if who == null or act != "" or not g.blds.has(b):
		return
	var no := Deeds.why_not(g, b, who, d)
	if no != "":   # it has changed since the list was drawn
		meet.open_place(b, L.t("cant_" + no))
		return
	if d.get("do", "") == "dress":   # the sets of the cloth stall, to choose from
		meet.open_place(b)
		return
	if d.get("do", "") == "crew":   # over to whoever works there
		_crew = Deeds.crew(g, b, who)
		_crew.gr = 1.0
		_crew.gm = who
	_begin_deed(b, d, false)
	if _crew != null:
		var off := (who.pos - _crew.pos).normalized() * 0.42
		var to := _crew.pos + (off if off.length() > 0.1 else Vector2(0.42, 0.0))
		_deed_to = [to, _crew.lift, _crew.pos - to, ""]
		who.path = a.indoors(b, who.pos, to, true)
		who.pi = 0
		who.speed = D.WALK * 0.8
		who.walking = true

## One of the sets on offer at the cloth stall: from here on it goes as it does for everybody (ClothStall.lead).
func choose_set(b: Game.Bld, set_: String) -> void:
	if who == null or act != "" or not g.stall.begin(b, who, set_):
		return
	meet.shut()
	_seat = []
	act = "dress"
	act_t = 0.0
	_acts_key = "-"

const ERRAND_DEED := {"id": "errand", "anim": "talk", "secs": 5.0}

func do_errand(b: Game.Bld) -> void:
	if who != null and act == "" and g.bonds.wants_here(b):
		_begin_deed(b, ERRAND_DEED, true)

func _begin_deed(b: Game.Bld, d: Dictionary, errand: bool) -> void:
	var u := who
	meet.shut()
	_deed = d
	_deed_b = b
	_begun = false
	_errand_here = errand
	_deed_to = _deed_place(u, b, d)
	if _deed_to.is_empty():   # at its front, where it can be seen
		_deed_to = Front.place(self, b, u, d)
	_seat = []
	act = "deed"
	act_t = 0.0
	u.cups = 0
	u.path = PackedVector2Array()
	u.pi = 0
	u.walking = false
	if not _deed_to.is_empty() and u.pos.distance_to(_deed_to[0]) > 0.06:
		u.path = a.indoors(b, u.pos, _deed_to[0], true)
		u.speed = D.WALK * (0.8 if u.pos.distance_to(_deed_to[0]) <= Front.NEAR else 1.0)   # (some way round the house, to the water jar: at their usual pace)
		u.walking = true
	if b.id == "kandang" and not errand:
		PenBeast.invite(b, u, d.get("anim", ""))   # the pen's buffalo comes to whoever lends a hand with it
	_acts_key = "-"

## Where a deed is done: at a free guest's place of its sort, at a point of the plan, or ([]) just here.
func _deed_place(u: Agents.Unit, b: Game.Bld, d: Dictionary) -> Array:
	if d.has("spot"):
		var l := a._spots(b)
		if b.guests.size() != l.size():
			b.guests.resize(l.size())
		var near := 1e9
		var pick := -1
		for k in l.size():
			var q := a._world(b, l[k][0], l[k][1])
			if l[k][5] == d["spot"] and a._guest(b, k) == null and q.distance_to(u.pos) < near:
				near = q.distance_to(u.pos)
				pick = k
		if pick >= 0:
			a._claim(u, b, pick)
			var s: Array = l[pick]
			return [a._world(b, s[0], s[1]), float(s[2]), a._dir(b, s[3]), s[4]]
	elif d.get("do", "") == "pour":   # by their own house jar
		return [g.homewater.pour_at(b), 0.0, g.homewater.pour_dir(b), ""]
	elif d.has("at"):
		var p: Array = d["at"]
		var q := a._world(b, p[0], p[1])
		var y := stand(q, u.lift)
		if y > -0.5:
			var mid := Vector2(b.center().x, b.center().z)
			return [q, y, a._dir(b, deg_to_rad(p[2])) if p.size() > 2 else mid - q, ""]
	return []

func _deed_on(u: Agents.Unit, dt: float) -> void:
	var b := _deed_b
	if b == null or not g.blds.has(b) or b.woe != "":
		_rise()
		return
	if _crew != null:
		if _crew.gone or not _crew.node.visible or _crew.director != null:
			_rise()
			return
		_crew.gr = 1.0   # they wait
		if act_t > DEED_WALK or u.pos.distance_to(_crew.pos) < 0.5:
			u.walking = false
	if u.walking:
		u.anim = "walk"
		if a.step(u, dt) or act_t > DEED_WALK:
			u.walking = false
			u.vel = 0.0
			if u.pos.distance_to(_deed_to[0]) < 0.1:
				u.lift = _deed_to[1]
			act_t = 0.0
		return
	if _crew != null:
		var c := _crew
		_rise()
		if c.pos.distance_to(u.pos) < Meet.FAR:
			a.greet(u, c, 2.6)
			g.hayat.did(u, "greet", c)
			meet.open_talk(c)
		return
	if not _begun:   # it begins (once: the clock stands still while the game is paused)
		_begun = true
		if _deed.get("do", "") == "serve":
			var got := g.serve(u.visit, u.comm, u.node.position + Vector3(0, 1, 0)) if u.visit != null else ""
			if got == "":
				_rise()
				meet.open_place(b, L.t("cant_serve"))
				return
			if got == "tuak":
				u.cups += 1
				u.hold = "tuak_cup"
				u.tipsy = maxi(u.tipsy, u.cups)
		if _deed.has("sound"):
			main.sfx.play_at(_deed["sound"], u.node.position, 0.7)
		if _deed.get("do", "") in ["draw", "pour"]:   # which vessel is theirs (AnimsHomeWater)
			Chars.set_cue(u.node, Vector3(g.homewater.kind_of(u), 0.03 if b.id == "perigi" and b.lvl >= 2 else 0.0, HomeWater.CUE[HomeWater.way(u, g.homewater.kind_of(u))]))
			u.at = 0.0
		if _deed.has("play") and play == null:   # one that is played, not watched
			play = Play.make(_deed["play"])
			play.begin(self, b)
			_acts_key = "-"
	var to := Vector2(b.center().x, b.center().z) - u.pos
	if not _deed_to.is_empty():
		to = _deed_to[2]
	if play != null:   # on the player's own time: the same at any speed of the game, and while it is paused
		var own := dt / Engine.time_scale if Engine.time_scale > 0.0 else real
		act_t += own - dt
		play.step(u, own)
		if play.facing != Vector2.ZERO:
			to = play.facing
	if to.length() > 0.05:
		a._face(u, to, dt)
	u.seat = _deed.get("seat", _deed_to[3] if not _deed_to.is_empty() else "")
	u.anim = _deed["anim"] if b.id != "kandang" else PenBeast.shown(u, b, _deed["anim"])   # with its buffalo, if it is there
	if act_t >= float(_deed.get("secs", 8.0)) or (play != null and play.over):
		_deed_done(u, b)

func _deed_done(u: Agents.Unit, b: Game.Bld) -> void:
	var d := _deed
	var errand := _errand_here
	var sat := u.seat != ""
	var told = play.end(u) if play != null else ""   # a game: its own last word
	_rise()
	if errand:
		var ok = g.bonds.do_here(b)
		meet.open_place(b, L.t("err_ok") + " " + Parley.todo(g) if ok else L.t("cant_pay"))
		main.sfx.play("good" if ok else "warn")
		return
	var r = g.bonds.did(b, d, u)
	if r["short"]:
		meet.open_place(b, L.t("cant_pay"))
		return
	if d.get("do", "") == "serve":   # it counts toward what they have promised (Hayat), as sitting down anywhere does
		g.hayat.did(u, "eat")
	if sat:
		g.hayat.did(u, "sit")
	var text := ""
	if not (d["say"] as Array).is_empty():
		text = (d["say"][randi() % (d["say"] as Array).size()] as Array)[L.lang]
	if told != "":
		text = told
	meet.open_place(b, text, r["get"], r["card"])
	if float(d.get("joy", 0.0)) > 0.0:
		ui._on_floater(u.node.position + Vector3(0, 0.75, 0), "", "smile")
	match d.get("do", ""):
		"draw": g.homewater.drawn(u, b)
		"pour": g.homewater.poured(u)
		"trade": ui.open_trade()
		"about": meet.show_page(b.id)

# ---------- the errand in hand ----------

## What to do next, in a line at the top, and how far it is.
func _errand_line() -> void:
	var bo = g.bonds
	if bo.lapse():
		ui.notes.news(L.t("err_lost"), 0)
	err_box.visible = bo.is_me(who) and not bo.errand.is_empty() and not ui.hidden and not shy
	if not err_box.visible:
		return
	var far := int(round(bo.goal_at().distance_to(who.pos))) if bo.goal_at() != Vector2.INF else 0
	var to = bo.goal_person()
	var text := Parley.todo(g) + " · " + L.t("err_far", [far])
	if to != null and not to.node.visible:
		text += " · " + L.t("err_asleep")
	var s := root.get_viewport_rect().size
	var tall := s.x < s.y * 1.2
	var key := "%s|%d" % [text, int(s.x)]
	if key != _err_key:
		_err_key = key
		for c in err_box.get_children():
			err_box.remove_child(c)
			c.queue_free()
		err_box.add_theme_stylebox_override("panel", ui.sbox(Color(UI.INK, 0.84), UI.R_BTN, UI.GOLD, 2, 7))
		var h := ui.hbox(6)
		err_box.add_child(h)
		h.add_child(ui.icon("quest", 24, true))
		var wd := minf(ui.text_w(text, 17) + 4.0, minf(420.0, s.x - 70.0))
		var lb := ui.lbl(text, 17, UI.CREAM, true)
		lb.custom_minimum_size = Vector2(wd, 0)
		h.add_child(lb)
	err_box.reset_size()
	err_box.position = Vector2((s.x - err_box.size.x) * 0.5, card.position.y + card.size.y + 6.0) if tall else Vector2(8.0 + ui._side.x, ui._top_bottom + 6.0)

## An arrow over the one the errand leads to, or at the edge of the screen, pointing their way.
func _draw_goal() -> void:
	var bo = g.bonds
	var ours = boat.hint()   # where the boat lies
	if ours != Vector2.INF:
		_arrow(ours, 0.7, Color(0.45, 0.8, 0.95))
	if who == null or not bo.is_me(who) or bo.errand.is_empty():
		return
	var at = bo.goal_at()
	if at == Vector2.INF:
		return
	_arrow(at, 0.95 if bo.goal_person() != null else 1.7, UI.GOLD)

func _arrow(at: Vector2, high: float, tint: Color) -> void:
	var s := root.get_viewport_rect().size
	var p := rig.screen_of(Vector3(at.x, g.terrain.walk_y(at.x, at.y) + high, at.y))
	var safe := Rect2(Vector2(34, ui._top_bottom + 60.0), s - Vector2(68, ui._top_bottom + 60.0 + 130.0))
	var dir := Vector2.DOWN
	if safe.has_point(p):
		p.y += sin(Luck.ms() * 0.005) * 5.0
	else:
		var mid := safe.get_center()
		dir = (p - mid).normalized()
		var k := minf(safe.size.x * 0.5 / maxf(absf(dir.x), 0.001), safe.size.y * 0.5 / maxf(absf(dir.y), 0.001))
		p = mid + dir * k
	var side := Vector2(-dir.y, dir.x)
	var tri := PackedVector2Array([p + dir * 14.0, p - dir * 10.0 + side * 13.0, p - dir * 10.0 - side * 13.0])
	stick.draw_colored_polygon(tri, tint)
	tri.append(tri[0])
	stick.draw_polyline(tri, Color(0.3, 0.18, 0.08), 2.5, true)

var _greets: Agents.Unit     # who was the nearest a moment ago
const STILL := 0.15          # somebody else has to be so much nearer before the word goes to them

## Whom the button of a talk is about: the nearest, and it does not go to and fro between two who stand equally near.
func _whom() -> Agents.Unit:
	var m := _near_person()
	if m != null and _greets != null and m != _greets and _may_greet(_greets) and _greets.pos.distance_to(who.pos) < minf(REACH, m.pos.distance_to(who.pos) + STILL):
		return _greets
	_greets = m
	return m

func _may_greet(m: Agents.Unit) -> bool:
	return m != who and not m.gone and is_instance_valid(m.node) and m.node.visible and not m.lying and m.gr <= 0.0 and m.role != "lanun" and m.director == null

func _near_person() -> Agents.Unit:
	var best: Agents.Unit = null
	var bd := REACH * REACH
	for l: Array[Agents.Unit] in a._everyone:
		for m: Agents.Unit in l:
			if not _may_greet(m):
				continue
			var q := m.pos.distance_squared_to(who.pos)
			if q < bd:
				bd = q
				best = m
	return best

## The nearest free seat: [place, height, direction, how one sits, building, spot or -1, eating place].
func _near_seat() -> Array:
	var best: Array = []
	var bd := 1.0
	for b in g.blds:
		if who.pos.distance_squared_to(Vector2(b.i + b.w() * 0.5, b.j + b.d() * 0.5)) > 12.0:
			continue
		if D.B[b.id].has("pour") and not D.COMM_INFO[who.comm]["tuak"]:
			continue   # tavern: no seat (and so no cup) for those who do not drink
		var l := a._spots(b)
		for k in l.size():
			var s: Array = l[k]
			if s[4] == "":
				continue
			var p := a._world(b, s[0], s[1])
			var d := p.distance_to(who.pos)
			if d < bd and a._guest(b, k) == null:
				bd = d
				best = [p, s[2], a._dir(b, s[3]), s[4], b, k, s[5] == "eat"]
		for s: Array in SEATS:
			if s[0] == b.id:
				var p := a._world(b, s[1], s[2])
				var d := p.distance_to(who.pos)
				if d < bd:
					bd = d
					best = [p, s[3], a._dir(b, deg_to_rad(s[4])), s[5], b, -1, false]
	return best

## Is there music, a dance or a procession to join close by? A later festival stage only has to add to `happenings`.
func _near_fun() -> bool:
	for b in g.blds:
		if b.id == "balai" and a.music(b) and who.pos.distance_to(a._world(b, 2.0, 2.8)) < 2.4:
			return true
	for h: Dictionary in a.happenings:
		if who.pos.distance_to(h["at"]) < float(h.get("r", 2.0)):
			return true
	return false

## A workplace right here where an extra pair of hands is welcome: one that makes something, is whole and built, and
## (for the brewery) whose work the villager's own people take part in. Children only play.
func _near_work() -> Game.Bld:
	var u := who
	if u == null or u.age == 0 or u.tipsy > 0:
		return null
	var b: Game.Bld = g.occ.get(Vector2i(int(u.pos.x), int(u.pos.y)))
	if b == null or not can_help(b, u):
		b = a.pier_at(u.pos)
	if b == null or not can_help(b, u):
		b = null
		var near := HELP_NEAR
		for c in g.blds:
			if can_help(c, u) and g.door(c).distance_to(u.pos) < near:
				near = g.door(c).distance_to(u.pos)
				b = c
	return b

func can_help(b: Game.Bld, u: Agents.Unit) -> bool:
	var def: Dictionary = D.B[b.id]
	if not Life.WORK.has(b.id) or b.woe != "" or g.works.is_site(b) or not D.may_work(u.comm, b.id):
		return false
	# a place that makes nothing (a school, an infirmary, a bazaar) is glad of a hand while it is open; hunters and lookouts have their own ways
	return def.has("out") or (def.has("workers") and not def.has("watch") and b.id != "pemburu" and D.in_shift(b.id, g.sky.t))

func _do(what: String) -> void:
	var u := who
	match what:
		"greet":
			var m := _whom()
			if m != null:
				a.greet(u, m, 2.6)
				g.hayat.did(u, "greet", m)
				Chars.set_mood(m.node, "happy")
				meet.open_talk(m)
		"place":
			var at := near_place()
			if at != null:
				meet.open_place(at)
		"sit":
			var s := _near_seat()
			if not s.is_empty():
				if int(s[5]) >= 0:
					a._claim(u, s[4], s[5])
				_seat = s
				act = "sit"
				act_t = 0.0
				u.cups = 0
				g.hayat.did(u, "sit")
		"eat":
			if u.visit != null and g.serve(u.visit, u.comm, u.node.position + Vector3(0, 1, 0)) != "":
				act = "eat"
				act_t = 0.0
				g.hayat.did(u, "eat")
		"tuak":   # tavern
			if _at_tavern() and g.serve(u.visit, u.comm, u.node.position + Vector3(0, 1, 0)) != "":
				u.cups += 1
				u.hold = "tuak_cup"
				act = "tuak"
				act_t = 0.0
		"stand", "stop":
			_rise()
		"done":   # enough of the game: it ends well whenever it ends
			if play != null and _deed_b != null:
				_deed_done(u, _deed_b)
		"boat":
			meet.shut()
			boat.board()
		"ride":   # into the landing boat as a passenger
			meet.shut()
			g.boats.begin(self)
		"ashore":
			_rise()
		"land":
			boat.land()
		"sail", "pole":
			boat.toggle_sail()
		"work":
			var b := _near_work()
			if b != null:
				meet.shut()
				_job = b
				_job_slot = u.slot
				_job_t = 0.0
				_seat = []
				u.slot = b.active   # beside whoever is there already
				u.bout += 1
				u.seat = ""
				u.hold = ""
				u.face = Vector2.ZERO
				a._routine(u, b, "")
				var q := u.beat
				if q.here:
					u.perch_y = q.y
				u.path = a.indoors(b, u.pos, a._world(b, q.x, q.z) if not q.here else a._spot_of(b, u), true)
				u.pi = 0
				u.walking = u.path.size() > 0
				u.speed = D.WALK
				act = "work"
				act_t = 0.0
		"join":
			act = "join"
			act_t = 0.0
			g.hayat.did(u, "join")
			a._face(u, Vector2(0.7, 0.7), 0.3)
		"cast":
			var w = g.finds.water_at(u.pos, _way)
			if not w.is_empty():
				g.finds.cast(w)
				_seat = []
				_cue = Vector3.ZERO
				_find_t = 0.0
				act = "fish"
				act_t = 0.0
				var at: Vector2 = w["at"]
				g.sound.emit("water_plop", Vector3(at.x, 0, at.y))
		"pull":
			_pull(u)
		"pick":
			var i = g.finds.near(u.pos)
			if i >= 0:
				var p: Vector2 = g.finds.spots[i]["p"]
				var d := p - u.pos
				var back := p - d.normalized() * 0.2 if d.length() > 0.2 else u.pos
				_seat = [back, u.lift, d, ""] if stand(back, u.lift) >= 0.0 else []
				_pick = i
				_pick_t = 0.0
				act = "pick"
				act_t = 0.0
		"pet":
			_cat = a.kith.cat_near(u.pos, 0.8)
			if _cat != null:
				_cat.held = true
				_seat = []
				var back := _cat.pos + Vector2(-0.17, -0.17)   # on the far side of the cat, so that it can be seen
				if stand(back, u.lift) >= 0.0:
					_seat = [back, u.lift, _cat.pos - back, ""]
				else:
					u.node.rotation.y = a.yaw(_cat.pos - u.pos)
				act = "pet"
				act_t = 0.0
				g.hayat.did(u, "pet")
		"fell", "twigs":
			g.felling.begin(self, what)
		"water":
			g.water.begin(self)
		"eyes", "eyes_out":
			eyes.toggle()
	_acts_key = "-"

## Sitting at a tavern, as somebody who drinks; and is there a cup to be had?  # tavern
func _at_tavern() -> bool:
	return who != null and who.visit != null and D.B[who.visit.id].has("pour") and D.COMM_INFO[who.comm]["tuak"]

func u_can_drink() -> bool:
	return _at_tavern() and who.age > 0 and who.tipsy < D.CUPS_MAX and who.visit.staffed() and g.stock_of(who.visit, "tuak") >= 1.0

func _actions() -> void:
	if g.court.is_sultan(who):   # alms, a blessing, the seat: no work for him
		g.court.buttons(self)
		return
	if act != _acts_act:
		_acts_act = act
		acts.turn()
	var l: Array = []
	var whom: Agents.Unit = null   # whom one would talk to
	var here: Game.Bld = near_place() if act == "" and not boat.on else null   # asked once: the answer may change between two askings
	var fd := -1       # the thing on the ground at hand
	var bite := false  # something is on the line
	if meet.on():
		pass
	elif act == "" and boat.on:
		if boat._hop <= 0.0:
			if not g.finds.water_at(who.pos, _way).is_empty() and who.vel < 0.6:
				l.append(["cast", "ikan"])
			l.append(["pole" if boat.sail else "sail", "boat"])
			if boat.can_land():
				l.append(["land", "walk"])
	elif act == "":
		whom = _whom()
		if whom != null:
			l.append(["greet", "chat"])
		if here != null:
			l.append(["place", "home"])
		if not _near_seat().is_empty():
			l.append(["sit", "sit"])
		if a.kith.cat_near(who.pos, 0.8) != null:
			l.append(["pet", "cat"])
		if _near_fun():
			l.append(["join", "fun"])
		if _near_work() != null:
			l.append(["work", "worker"])
		fd = g.finds.near(who.pos)
		if fd >= 0:
			l.push_front(["pick", "gift"])
		if not g.finds.water_at(who.pos, _way).is_empty():
			l.append(["cast", "ikan"])
		if boat.can_board():
			l.append(["boat", "boat"])
		if g.boats.offer(self):   # the landing boat is in, or nearly: Ride
			l.append(["ride", "sit"])
		var cut = g.felling.offer(self)   # jungle at hand: Clear Land (a child gathers sticks)
		if cut != "":
			l.append([cut, "kayu"])
		if g.water.offer(self) != "":   # at the pool, on the beach: Play in the water
			l.append(["water", "fun"])
	elif act == "deed" and play != null:
		if play.button and not who.walking:
			l.append(["done", "up"])
	elif act == "ride":
		l.append(["ashore", "walk"])
	elif act == "work" or act == "deed" or act == "fell" or act == "water" or act == "dress":
		l.append(["stop", "up"])
	elif act == "fish":
		bite = str(g.finds.line.get("phase", "")) == "bite"
		l.append(["pull", "ikan"])
		l.append(["stand", "up"])
	elif act == "pick" or act == "twigs":
		pass
	else:
		if act == "sit" and _seat.size() > 6 and _seat[6] and (_seat[4] as Game.Bld).staffed() and (g.stock_of(_seat[4], "makanan") >= 1.0 or float(g.res["makanan"]) >= 1.0):
			l.append(["eat", "food"])
		if act == "sit" and u_can_drink():   # tavern
			l.append(["tuak", "tuak"])   # (the glyph is a cup)
		if act != "pet":
			l.append(["stand", "up"])
	if eyes.offered():
		l.append(["eyes_out" if Eyes.on else "eyes", "view"])
	var key := str(l) + str(L.lang) + ("%d %d" % [here.get_instance_id(), here.lvl] if here != null else "") + (str(whom.serial) if whom != null else "") + (str(g.finds.spots[fd]["id"]) if fd >= 0 else "") + ("!" if bite else "")
	acts.visible = not ui.hidden and not out()
	if key == _acts_key:
		return
	_acts_key = key
	var deeds: Array = []
	for e: Array in l:
		var about := ""      # what it is about: another one of these, and the button is another one
		var look := str(L.lang)
		match e[0]:
			"greet":
				about = str(whom.serial)
			"place":
				about = str(here.get_instance_id())
				look += "%s%d" % [here.id, here.lvl]
			"pick":
				about = str(g.finds.spots[fd]["id"])
			"eyes", "eyes_out":
				about = e[0]
			"pull":
				look += "!" if bite else ""
			"done":
				look += play.bye
		deeds.append([e[0], look + about, about, _act_button.bind(e, here, fd, bite, whom)])
	acts.offer(deeds)

func _act_button(e: Array, here: Game.Bld, fd: int, bite: bool, whom: Agents.Unit) -> Button:
	var b := ui.ibtn(e[1], _do.bind(e[0]), (1 if e[0] in ["stand", "eyes", "eyes_out"] else 2) if not (bite and e[0] == "pull") else 3, L.t(play.bye if e[0] == "done" else "act_" + e[0]), 34, true)
	if e[0] == "greet":
		_name_on(b, a.name_of(whom))
	elif e[0] == "pick":   # the thing's own picture
		b.icon = ui.tex_of("fd_" + str(g.finds.spots[fd]["id"]), 34, true)
	elif e[0] == "cast" or e[0] == "pull":
		b.icon = ui.tex_of("fd_kembung", 34, true)
	elif e[0] == "boat" or e[0] == "sail" or e[0] == "pole" or e[0] == "ride":
		b.icon = ui.tex_of("perahu~0", 34, true)
	if e[0] == "place":   # the building's own picture
		var at := here
		b.icon = ui.tex_of("%s%d" % [at.id, at.lvl] if not D.is_decor(at.id) else "%s~%d" % [at.id, at.variant & 15], 34, true)
	return b

## Whom one would talk to, small below the word. A long name is cut: the button never grows.
func _name_on(b: Button, name_: String) -> void:
	b.icon = Glyphs.tex("chat", 26, UI.CREAM)
	b.add_theme_constant_override("icon_max_width", 26)
	for st: String in ["normal", "hover", "pressed", "disabled"]:
		var sb: StyleBoxFlat = b.get_theme_stylebox(st).duplicate()
		sb.content_margin_top = 6.0
		sb.content_margin_bottom = 24.0
		b.add_theme_stylebox_override(st, sb)
	var n := ui.lbl(name_, 15, Color(UI.CREAM, 0.85))
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.clip_text = true
	n.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	n.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	n.offset_left = 5.0
	n.offset_right = -5.0
	n.offset_top = -27.0
	n.offset_bottom = -5.0
	b.add_child(n)

# ---------- a line in the water, and things on the ground (Finds) ----------

## The line is out: the wait, the bite, the pull.
func _fish_on(u: Agents.Unit, dt: float) -> void:
	var fi = g.finds
	if not fi.fishing():
		_rise()
		return
	var at: Vector2 = fi.line["at"]
	a._face(u, at - u.pos, dt)
	u.anim = "angle"
	var here := Vector3(at.x, 0.0, at.y)
	match fi.step(dt):
		"bite":
			g.sound.emit("water_plop", here)
			g.floater.emit(u.node.position + Vector3(0, 0.95, 0), "!", "hit")
			Feel.buzz(40)
			_acts_key = "-"
		"tug":
			g.sound.emit("water_plop", here)
			g.floater.emit(u.node.position + Vector3(0, 0.95, 0), "!", "hit")
			_acts_key = "-"
		"away":
			_find = {"away": true}
			_find_t = 2.2
			_acts_key = "-"
		"recast":
			g.sound.emit("water_plop", here)
	var ph := str(fi.line.get("phase", ""))
	var want := Vector3(1.0 if ph == "bite" else 0.0, 1.0 if ph == "fight" else 0.0, 1.0 if ph == "show" else 0.0)
	_cue = _cue.move_toward(want, dt * 5.0)
	Chars.set_cue(u.node, _cue)

func _pull(u: Agents.Unit) -> void:
	match g.finds.pull(u):
		"early":
			_find = {"early": true}
			_find_t = 1.6
		"pulled":
			_cue.y = 1.0
			g.sound.emit("pick", u.node.position)
		"caught":
			_cue = Vector3(0, 1, 0)
			_found(g.finds.line["res"])
	_acts_key = "-"

## Something has come to hand: the sound of it, and its card.
func _found(res: Dictionary) -> void:
	_find = res
	_find_t = FIND_SHOW * (2.0 if bool(res.get("new", false)) else 1.0)
	_find_key = ""
	g.sound.emit("good" if bool(res.get("new", false)) or bool(res.get("record", false)) else "pick", who.node.position)

## Over the head of whoever is walking: how the line is doing, or what has just been caught or found.
func _find_line(dt: float) -> void:
	_find_t = maxf(0.0, _find_t - dt)
	var fi = g.finds
	var res := _find if _find_t > 0.0 else {}
	var ph := str(fi.line.get("phase", "")) if act == "fish" else ""
	var text := ""
	if res.has("id"):
		pass
	elif res.has("away"):
		text = L.t("fd_away")
	elif res.has("early"):
		text = L.t("fd_early")
	elif ph == "bite":
		text = L.t("fd_pull")
	elif ph == "fight":
		text = L.t("fd_fight")
	elif ph == "wait":
		text = L.t("fd_none_here" if fi.line.has("none") else "fd_wait_" + str(fi.line["kind"]))
	find_box.visible = (res.has("id") or text != "") and not ui.hidden and not shy and not meet.on()
	if not find_box.visible:
		return
	var s := root.get_viewport_rect().size
	var key := "%s|%s|%d|%d" % [str(res.get("id", "")) + str(res.get("n", 0)), text, L.lang, int(s.x)]
	if key != _find_key:
		_find_key = key
		for c in find_box.get_children():
			find_box.remove_child(c)
			c.queue_free()
		if res.has("id"):
			find_box.add_theme_stylebox_override("panel", ui.sbox(UI.PAPER, UI.R_BTN, UI.GOLD if bool(res.get("new", false)) else Color(UI.TEAK, 0.7), 3, 10))
			find_box.add_child(find_card(res, minf(360.0, s.x - 60.0)))
		else:
			var hot := ph == "bite" and not res.has("away") and not res.has("early")
			find_box.add_theme_stylebox_override("panel", ui.sbox(Color(UI.RED if hot else UI.INK, 0.9 if hot else 0.8), UI.R_BTN, UI.GOLD, 2, 8))
			var h := ui.hbox(6)
			find_box.add_child(h)
			h.add_child(ui.icon("fd_kembung", 26, true))
			h.add_child(ui.lbl(text, 22 if hot else 17, UI.CREAM))
	find_box.reset_size()
	var y := s.y * 0.5 - 130.0 - find_box.size.y
	var top := ui._top_bottom + 8.0
	if s.x < s.y * 1.2:
		top = maxf(top, (err_box.position.y + err_box.size.y if err_box.visible else card.position.y + card.size.y) + 6.0)
	find_box.position = Vector2((s.x - find_box.size.x) * 0.5, maxf(top, y))

## The card of a catch or a find: its picture, its name, how long it is, what the stores got; for the first of a
## kind also what people here say of it.
func find_card(res: Dictionary, w: float) -> Control:
	var k := Finds.kind(str(res["id"]))
	var first := bool(res.get("new", false))
	var h := ui.hbox(10)
	h.add_child(ui.pic("fd_" + str(k["id"]), 60))
	var v := ui.vbox(2)
	v.custom_minimum_size = Vector2(w - 90.0, 0)
	h.add_child(v)
	var top := ui.hbox(6)
	v.add_child(top)
	top.add_child(ui.lbl(Finds.tx(k["n"]), 21, UI.INK))
	if first:
		top.add_child(ui.chip(UI.row("star", L.t("fd_new"), "good"), UI.F_S))
	var bits: PackedStringArray = []
	if int(res.get("size", 0)) > 0:
		bits.append(L.t("fd_size", [int(res["size"])]) + (" · " + L.t("fd_record") if bool(res.get("record", false)) else ""))
	for r: String in res.get("get", {}):
		bits.append("+%d %s" % [int(res["get"][r]), L.t(r)])
	if not first and int(res.get("n", 0)) > 1:
		bits.append(L.t("fd_count", [int(res["n"])]))
	if not bits.is_empty():
		v.add_child(ui.lbl(" · ".join(bits), 16, UI.TEAK, true))
	if first:
		v.add_child(ui.lbl(Finds.tx(k["d"]), 16, UI.INK, true))
		v.add_child(ui.lbl(L.t("fd_book", [g.finds.found(), Finds.total()]), 14, UI.TEAK))
	return h

# ---------- hands ----------

func _keys() -> void:
	if _joy != -1:
		return
	var v := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP): v.y -= 1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN): v.y += 1
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT): v.x -= 1
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT): v.x += 1
	_joy_v = v.limit_length(1.0) if auto == Vector2.INF else auto

var auto := Vector2.INF      # tests: the stick held at this place

func _stick_to(p: Vector2) -> void:
	var d := p - _joy_at
	if d.length() > R * 1.35:   # the base comes along with a thumb that wanders off
		_joy_at = p - d.limit_length(R * 1.35)
	_joy_v = (d / R).limit_length(1.0)

## A second finger on a button while the first one steers: buttons themselves only answer the first finger.
func _input(ev: InputEvent) -> void:
	if mode != "walk" or ui.covered():   # (a page lies over them)
		return
	if ev is InputEventScreenTouch and ev.pressed and ev.index > 0:
		for box: Control in [acts, card, meet.box]:
			var l: Array[Node] = box.find_children("*", "Button", true, false)
			for b: Button in l:
				if b.is_visible_in_tree() and not b.disabled and b.get_global_rect().grow(6.0).has_point(ev.position):
					if not ActRow.young(b):
						b.pressed.emit()
					get_viewport().set_input_as_handled()
					return

func _unhandled_input(ev: InputEvent) -> void:
	if mode == "" or ui.title != null:
		return
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if mode == "walk" and not ui.covered() and (ev.physical_keycode == KEY_E or ev.physical_keycode == KEY_SPACE) and acts.get_child_count() > (1 if eyes.offered() else 0):   # (the eye, the last of them, has a key of its own)
			if not ActRow.young(acts.get_child(0)):
				(acts.get_child(0) as Button).pressed.emit()
			get_viewport().set_input_as_handled()
		elif mode == "walk" and not ui.covered() and ev.physical_keycode == KEY_V:
			eyes.toggle()
			get_viewport().set_input_as_handled()
		elif mode == "walk" and ev.physical_keycode == KEY_HOME:
			rig.home()
		return
	if mode != "walk":
		if ev is InputEventMagnifyGesture or (ev is InputEventMouseButton and (ev.button_index == MOUSE_BUTTON_WHEEL_UP or ev.button_index == MOUSE_BUTTON_WHEEL_DOWN)):
			_glide = false
		elif ev is InputEventScreenDrag and ev.index > 0:
			_glide = false
		return
	if eyes.input(ev):
		get_viewport().set_input_as_handled()
		return
	var w := root.get_viewport_rect().size.x
	if ev is InputEventScreenTouch:
		if ev.pressed:
			_fingers[ev.index] = ev.position
			if _joy == -1 and ev.position.x < w * ZONE:
				_joy = ev.index
				_joy_at = ev.position
				_joy_v = Vector2.ZERO
			if _fingers.size() == 2:
				var k := _fingers.values()
				_pinch = (k[0] as Vector2).distance_to(k[1])
				rig.twist(k[0], k[1], true)
				if _joy_v.length() < 0.35:   # two fingers put down together: a pinch, not a walk
					_joy = -1
					_joy_v = Vector2.ZERO
		else:
			_fingers.erase(ev.index)
			rig.untwist()
			if ev.index == _joy:
				_joy = -1
				_joy_v = Vector2.ZERO
	elif ev is InputEventScreenDrag:
		_fingers[ev.index] = ev.position
		if ev.index == _joy:
			_stick_to(ev.position)
		elif _fingers.size() == 2 and _joy == -1:
			var k := _fingers.values()
			var d := (k[0] as Vector2).distance_to(k[1])
			if d > 1.0 and _pinch > 1.0:
				if (play != null and play.own_view) or not rig.twist(k[0], k[1], false):   # (they pinch or they turn, never both)
					rig._zoom_by(_pinch / d)
				_glide = false
				view.pinched()
			_pinch = d
	elif (play == null or not play.own_view) and rig.swing(ev):
		pass
	elif rig.gesture(ev, false):   # wheel or pinch: the zoom is the player's again
		_glide = false
		view.pinched()
	elif ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_LEFT and ev.device != InputEvent.DEVICE_ID_EMULATION:
			if ev.pressed and ev.position.x < w * ZONE:
				_joy = -2
				_joy_at = ev.position
				_joy_v = Vector2.ZERO
			elif not ev.pressed and _joy == -2:
				_joy = -1
				_joy_v = Vector2.ZERO
	elif ev is InputEventMouseMotion:
		if _joy == -2:
			_stick_to(ev.position)
	else:
		return
	get_viewport().set_input_as_handled()

## Where the stick waits for a thumb.
func stick_home() -> Vector2:
	var s := root.get_viewport_rect().size
	return Vector2(R + 34.0 + ui._side.x, s.y - R - 40.0 - ui._inset_b)

func stick_shown() -> bool:
	if meet.on() or (play != null and not play.stick):
		return false
	return UI.fingers or _joy != -1   # (a mouse and keys need none; it is there as soon as a finger touches the glass, or the mouse leads)

func _draw_stick() -> void:
	if mode != "walk" or ui.hidden:
		return
	_draw_goal()
	if not stick_shown():
		return
	var at := _joy_at if _joy != -1 else stick_home()
	var k := 1.0 if _joy != -1 else 0.55
	stick.draw_circle(at, R, Color(0.2, 0.12, 0.06, 0.28 * k), true, -1.0, true)
	stick.draw_arc(at, R, 0.0, TAU, 48, Color(1.0, 0.95, 0.84, 0.7 * k), 3.0, true)
	stick.draw_circle(at + _joy_v * R, 24.0, Color(1.0, 0.95, 0.84, 0.85 * k), true, -1.0, true)
	stick.draw_arc(at + _joy_v * R, 24.0, 0.0, TAU, 32, Color(0.42, 0.26, 0.15, 0.8 * k), 2.5, true)
