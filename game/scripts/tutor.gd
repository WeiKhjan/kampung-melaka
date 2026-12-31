class_name Tutor
extends RefCounted
## The first guide of a new kampung: a hand (GuideHand) shows what to do over the living screen, with a few words beside it.
## First how to look around (drag, pinch or wheel, tap), then the lumber camp beside the trees, a piece of land cleared,
## and the first steps after that. It never blocks anything: every tap goes to the game, each step goes on when the
## player has done it (or after a while), a step that cannot be done here is left out, and a tap on its cross ends it
## for good. It asks only for what the task chip asks for. Where it stands is kept with the kampung (Game.guide);
## whether this device has finished or dismissed it in Prefs.tutor: then a new kampung only offers it, quietly.
## There is a second course with the same hand and the same box: how to live here as one of the villagers, once the
## Palace has reached level 2. Its steps and when they are over are TutorWalk's (`me`); the showing is all here.

const STEPS: Array[String] = ["look", "zoom", "tap", "balak", "fell", "clear", "sawah", "rumah", "jalan", "speed", "walk", "end"]
const FIRST := {"balak": "tut_build", "tebang": "tut_clear", "sawah": "tut_paddy", "rumah": "tut_house", "jalan": "tut_road"}
const SHOW := 7.0           # seconds a gesture is shown before the guide goes on by itself
const LONG := 45.0          # ...a step of building waits for the player
const SHORT := 14.0         # ...the ones that only point something out
const WAIT := 150.0         # ...nothing can be shown (something else is asked for, a panel is open) before the step is left out
const OFFER := 12.0         # seconds the offer stays

static var touch := DisplayServer.is_touchscreen_available()   # what the player really has: fingers, or a mouse with a wheel

var ui: UI
var g: Game
var on := false
var step := 0
var me: TutorWalk           # the second course...
var second := false         # ...and that it is the one being shown (or offered)
var hand: GuideHand
var hint := {}              # what is being shown: "key", "kind", "at", and "asks": what it asks the player for ("" nothing)
var _t := 0.0               # seconds the present step has been shown
var _idle := 0.0            # ...and has had nothing to show
var _rest := 1.5            # a breath between two
var _key := ""
var _box: PanelContainer
var _at := Rect2()
var _clock := 0.0
var _cam := Vector3.ZERO    # where the camera stood when the step began (x, z, zoom)
var _open0 := -1            # land opened / tiles felled when the step began
var _felled0 := {}
var _cheer := ""            # a word of joy before the next step, and where
var _cheer_t := 0.0
var _cheer_at := Vector3.INF
var _claim_t := 0.0
var _claim_q := -1
var _spot := Vector2i(-1, -1)   # the plot or tree being shown
var _spot_t := 0.0
var _first := Vector2i(-99, -99)   # where the game put the marker itself
var _brought := false
var _stands := false
var _mark_t := 0.0            # seconds since the tree was marked
var _card: Control              # the card and the shelf of the build menu last pointed at
var _tab: Control
var _misses := 0
var _way := {}                 # where the hand slides (Laying.path)
var _way_t := 0.0
var _way_lit := false
var _once := 0.0               # seconds the slide has been shown to somebody who tapped
var _cleared_once := false   # land was opened while the woodcutters were being watched: that lesson is learnt
var _busy: Array[Rect2] = []    # what the bubble must not lie on
var _busy_t := 0.0
var _goal := Vector2.INF
var _offer: Button
var _offer_t := 0.0

func _init(u: UI, test := false) -> void:
	ui = u
	g = u.g
	me = TutorWalk.new(self)
	step = maxi(0, STEPS.find(g.guide))
	on = g.guide != "" and Prefs.tutor >= 0 and allowed()
	if not on and g.guide == "" and g.settled and g.quest <= 3 and Prefs.tutor >= 0 and allowed():   # a young kampung from before the guide
		step = STEPS.find("balak")
		on = true
		g.guide = STEPS[step]
	if not on and TutorWalk.STEPS.has(g.guide_me) and allowed():   # the second one was under way
		second = true
		step = TutorWalk.STEPS.find(g.guide_me)
		on = true
	if test:
		on = true
	_enter()

## The steps of the course that is on.
func steps() -> Array[String]:
	return TutorWalk.STEPS if second else STEPS

## Where it stands is kept with the kampung; "": it is over.
func _keep(at: String) -> void:
	if second:
		g.guide_me = at if at != "" else "done"
	else:
		g.guide = at

## Over, whether it was gone through or put away: this device has seen it.
func _seen() -> void:
	if second:
		Prefs.tutor_me = -1
	else:
		Prefs.tutor = -1
	Prefs.save_all()
	_keep("")

## The interface has been built anew (the screen was turned, another language): the one there was goes on in this one.
func take_over(was) -> void:
	_offer_t = was._offer_t   # (an offer still up is up again after a turn of the screen)
	if was.on or not on:
		second = was.second
	if was.on and second:
		step = was.step
		on = true
		_enter()
	me.take_over(was.me)

## Not in a short run, not for the automatic player, the test towns or pictures.
func allowed() -> bool:
	if Game.SAVE_OFF or g.run != null or ui.main == null or not ui.main.has_method("arg"):
		return false
	for a: String in ["bot", "demo", "shot", "play", "check"]:
		if ui.main.arg(a) != "":
			return false
	return true

## A new kampung has just been founded (Main.found): the guide, or only the offer of it where it was seen before.
func begin() -> void:
	_clear()
	_drop_offer()
	on = false
	second = false
	g.guide_me = ""   # (the second course comes with this kampung's own Palace)
	if not allowed():
		return
	if Prefs.tutor >= 0:
		start()
	else:
		_offer_t = OFFER

## From the beginning (the offer, or the line in the settings).
func again() -> void:
	Prefs.tutor = 0
	Prefs.save_all()
	_drop_offer()
	start()

func start(at := 0, second_ := false) -> void:
	_clear()
	if on and second and not second_:
		_keep("")
	on = true
	second = second_
	step = at
	_rest = 1.0
	_keep(steps()[step])
	_enter()

## The second course from its beginning (its offer, or its line in the settings): all of it, whatever has been done before.
func again_me() -> void:
	Prefs.tutor_me = 0
	Prefs.save_all()
	_drop_offer()
	if on and not second:   # (the first one gives way)
		g.guide = ""
	start(0, true)
	me.begin(true)

## The cross: over, for good.
func stop() -> void:
	on = false
	_clear()
	_drop_offer()
	_seen()

## What the player has in their hands (UI._input).
func saw(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch or ev is InputEventMagnifyGesture:
		touch = true
	elif ev is InputEventMouseButton and ev.button_index >= MOUSE_BUTTON_WHEEL_UP and ev.button_index <= MOUSE_BUTTON_WHEEL_DOWN:
		touch = false
	elif ev is InputEventKey and ev.pressed and ev.physical_keycode in [KEY_W, KEY_A, KEY_S, KEY_D]:
		touch = false

func _clear() -> void:
	if _box != null and is_instance_valid(_box):
		_box.queue_free()
	if hand != null and is_instance_valid(hand):
		hand.queue_free()
	_box = null
	if _way_lit:
		_way_lit = false
		ui.lay.light(null, {})
	hand = null
	_key = ""
	hint = {}
	_goal = Vector2.INF

func _enter() -> void:
	_t = 0.0
	_idle = 0.0
	_cheer = ""
	_spot = Vector2i(-1, -1)
	_first = Vector2i(-99, -99)
	_brought = false
	_stands = false
	_mark_t = 0.0
	_misses = 0
	_once = 0.0
	_way = {}
	_way_t = 0.0
	_open0 = int(g.stats.get("opened", 0))
	_felled0 = g.cleared.duplicate()
	if ui.rig != null:
		_cam = Vector3(ui.rig.target.x, ui.rig.target.z, ui.rig.zoom)
	if second:
		me.enter()

func _next() -> void:
	_to(step + 1)

func _to(at: int) -> void:
	step = at
	_rest = 1.0
	_clear()
	_enter()
	if step >= steps().size():
		on = false
		_seen()
	else:
		_keep(steps()[step])

func name_now() -> String:
	return steps()[step] if on and step < steps().size() else ""

# ---------- the steps ----------

## What the task chip asks to be built or cleared just now ("": nothing of that kind).
func chip_wants() -> String:
	if g.run != null or g.quest >= g.tasks().size() or g.quest_ok:
		return ""
	var q := g.quest_def()
	if q[1] == "build":
		return q[2]
	return "tebang" if q[0] == "q_buka" else ""

## ...and it is on its way already: placed and being built, or marked for the woodcutters.
func chip_coming() -> bool:
	var q := g.quest_def() if g.quest < g.tasks().size() else []
	if q.is_empty() or g.quest_ok:
		return false
	return (q[1] == "build" and g.count(q[2]) >= int(q[3])) or (q[0] == "q_buka" and not g.marked.is_empty())

## The lumber camp, standing or still being built.
func _camp() -> Game.Bld:
	var b := g.find("balak")
	if b == null:
		for j in g.works.jobs:
			if j.b.id == "balak":
				return j.b
	return b

## Is the present step behind us?
func _done() -> bool:
	match STEPS[step]:
		"look": return Vector2(ui.rig.target.x - _cam.x, ui.rig.target.z - _cam.y).length() > 0.7
		"zoom": return absf(ui.rig.zoom / maxf(_cam.z, 0.1) - 1.0) > 0.04
		"tap": return (ui.sheet.visible and ui.sheet_kind == "info") or ui.main.walk.mode != ""
		"balak": return g.count("balak") > 0
		"fell": return _camp() == null
		"clear": return _cleared_once
		"sawah": return g.count("sawah") > 0
		"rumah": return g.count("rumah") > 1
		"jalan": return g.count("jalan") > 0 and not ui.lay.on   # ("Done" belongs to it)
		"speed": return ui.speed != 1
		"walk": return ui.main.walk.mode == "follow" or ui.main.walk.mode == "walk"
	return false

## It cannot be done in this kampung now: left out quietly.
func _cannot() -> bool:
	var s := STEPS[step]
	if s == "clear":
		return _camp() == null
	if FIRST.has(s) and ui.placing.is_empty():
		return g.can_build(s) != ""
	return false

func _say(key: String, at: Vector3, secs := 3.5) -> void:
	_cheer = key
	_cheer_t = secs
	_cheer_at = at

func _mid(t: Vector2i) -> Vector3:
	return Vector3(t.x + 0.5, 0.6, t.y + 0.5)

func _ring_at(p: Vector3, r: float, key: String) -> Dictionary:
	var sp := ui.rig.screen_of(p)
	if not _land().grow(-10.0).has_point(sp):
		return {}
	return {"key": key, "kind": "", "at": Rect2(sp - Vector2(r, r), Vector2(r, r) * 2.0), "round": true, "asks": ""}

## The part of the screen where the land shows: under the strip at the top, over the buttons at the bottom.
func _land() -> Rect2:
	var top := ui._top_bottom + 62.0
	var low := (ui.place_bar.global_position.y if ui.place_bar.visible else ui.bar.global_position.y) - 12.0
	if low < top + 80.0:
		low = ui._vp.y - 90.0
	return Rect2(12.0, top, ui._vp.x - 24.0, maxf(low - top, 60.0))

func _tap(c: Variant, key: String, asks := "") -> Dictionary:
	return {"key": key, "kind": "tap", "at": c, "asks": asks}

## What to show now; {} for nothing just now.
func _hint() -> Dictionary:
	var open := ui.sheet.visible
	var placing := not ui.placing.is_empty()
	var s := STEPS[step]
	if ui.lay.on and s != "clear" and not (s == "jalan" and g.count("jalan") == 0):   # paths and marks go on one after another:
		return _tap(ui.lay.done_btn, "tut_close") if step > STEPS.find("clear" if ui.lay.tool else "jalan") or ui.lay.did() else {}   # when that is over, the bar is put away
	if g.quest_ok and g.run == null and g.quest < g.tasks().size():   # the chip has something to hand over: that first, and nothing beside it
		if open or placing or _claim_t > 20.0:
			return {}
		var btn: Control = ui.quest_box
		for c in ui.quest_box.find_children("*", "Button", true, false):
			if not c.is_queued_for_deletion():
				btn = c
		return _tap(btn, "tut_claim", "claim")
	match s:
		"look":
			if open or placing:
				return {}
			var r := _land()
			var c := r.get_center()
			var w := minf(r.size.x * 0.17, 110.0)
			return {"key": "tut_look", "kind": "drag", "at": c + Vector2(w, 12.0), "to": c + Vector2(-w, -12.0), "asks": ""}
		"zoom":
			if open or placing:
				return {}
			return {"key": "tut_pinch" if touch else "tut_wheel", "kind": "pinch" if touch else "wheel", "at": _land().get_center() + Vector2(0, 10), "asks": ""}
		"tap":
			if open or placing:
				return {}
			var sp := Vector2.INF   # the building nearest the middle, else a villager
			var mid := _land().get_center()
			for b in g.blds:
				if D.paints(b.id) or D.is_decor(b.id):
					continue
				var p := ui.rig.screen_of(b.center() + Vector3(0, 0.6, 0))
				if _land().grow(-40.0).has_point(p) and p.distance_to(mid) < sp.distance_to(mid):
					sp = p
			if sp == Vector2.INF:
				sp = _villager()
			return _tap(sp, "tut_tap") if sp != Vector2.INF else {}
		"balak", "sawah", "rumah", "jalan":
			return _build(s)
		"fell":
			var b := _camp()
			if b == null or open or placing or _t > 7.0:
				return {}
			return _ring_at(b.center() + Vector3(0, 0.5, 0), 44.0, "tut_fell" if g.built("balak") > 0 else "tut_site")
		"clear":
			if int(g.stats.get("opened", 0)) > _open0 or g.built("balak") == 0:   # (the woodcutters come when their camp stands)
				return {}
			if ui.lay.tool:
				if not ui.lay.did():
					return _place("tebang")
				if ui.lay.most() == 1 and _once < GuideHand.SLIDE:   # a tap will do: but it is worth seeing once that a slide does more
					var h := _slide("tut_many")
					if not h.is_empty() or _misses == 0:
						return h
				return _tap(ui.lay.done_btn, "tut_done")
			var marked := _marked()
			if marked.x < 0:
				return _build("tebang")
			if _mark_t < 5.0 and not open:   # the tool is put away: what happens to it now
				var h := _ring_at(_mid(marked) + Vector3(0, 0.6, 0), 34.0, "tut_marked")
				if not h.is_empty():
					return h
			return {}
		"speed":
			if not open and not placing and chip_wants() == "":
				return _tap(ui.speed_btn, "tut_speed", "speed")
		"walk":
			if not open and not placing and chip_wants() == "":
				var sp := _villager()
				return _tap(sp, "tut_walk", "walk") if sp != Vector2.INF else {}
		"end":
			if not open and not placing:
				return {"key": "tut_end", "kind": "", "at": Rect2(_land().get_center() - Vector2(0, 30), Vector2.ZERO), "asks": ""}
	return {}

## A tree the player has marked and that still stands.
func _marked() -> Vector2i:
	for t: Vector2i in g.marked:
		return t
	return Vector2i(-1, -1)

## The hand slides over the trees or along the ground, and what it passes lights up; {} if nothing in sight will do.
func _slide(key: String) -> Dictionary:
	if ui.rig._has_goal or ui.rig._zoom_goal > 0.0:
		return {}
	if not _way.is_empty() and not ui.lay.fits(_way):
		_way_t = 12.0 if ui.lay.moved(_way) else 0.0   # (the player looks round: not until the view rests)
		_way = {}
	if _way.is_empty():
		_way_t -= 1.0
		if _way_t > 0.0:   # (looked for at most every thirty pictures)
			return {}
		_way_t = 30.0
		var camp := _camp()
		if not ui.lay.tool:
			_way = ui.lay.path(ui.rig.ground_at(_land().get_center()))
		elif camp != null:
			_way = ui.lay.path(camp.center(), D.CHOP_RANGE)
		if _way.is_empty():
			_misses += 1
			return {}
		_misses = 0
	ui.lay.told()
	return {"key": key, "kind": "slide", "at": _way["at"], "to": _way["to"], "asks": ui.placing["id"]}

func _villager() -> Vector2:
	var mid := _land().get_center()
	var best := Vector2.INF
	for u in g.agents.folk:
		if u.node.visible:
			var p := ui.rig.screen_of(u.node.global_position + Vector3(0, 0.35, 0))   # (where they are seen, and where a tap finds them: the figure of somebody who walks comes a little after u.pos)
			if p.distance_to(mid) < best.distance_to(mid):
				best = p
	return best if best != Vector2.INF and _land().grow(-16.0).has_point(best) else Vector2.INF

## The way to a building (or the clearing tool): the Build button, its shelf, its card, the spot, the tick.
func _build(id: String) -> Dictionary:
	var want := chip_wants()
	if want != "" and want != id:
		return {}   # the chip asks for something else: the guide keeps quiet
	if not ui.placing.is_empty():
		if ui.placing["id"] != id or ui.placing["move"] != null:
			return {}
		return _place(id)
	if ui.sheet.visible:
		if ui.sheet_kind != "build":
			return {}
		var cards: Array = [_card] if _card != null and is_instance_valid(_card) and _card.is_visible_in_tree() and _card.get_meta("build", "") == id else ui.sheet_body.find_children("*", "PanelContainer", true, false)
		for c: Node in cards:   # (looked for once: the card found is kept while it is there)
			if c.has_meta("build") and c.get_meta("build") == id and not c.is_queued_for_deletion():
				_card = c
				var sc := c.get_parent().get_parent() as ScrollContainer
				if sc != null and not sc.get_global_rect().grow(4.0).encloses((c as Control).get_global_rect()):
					_misses += 1
					if _misses > 4 and sc.is_inside_tree() and (c as Control).size.x > 1.0:
						sc.ensure_control_visible(c)   # (further down the shelf: it is brought into view)
					return {}
				_misses = 0
				return _tap(c, "tut_pick", id)
		var cat: String = D.B[id]["cat"]
		var tabs: Array = [_tab] if _tab != null and is_instance_valid(_tab) and _tab.is_visible_in_tree() and _tab.get_meta("cat", "") == cat else ui.sheet.find_children("*", "Button", true, false)
		for b: Node in tabs:
			if b.has_meta("cat") and b.get_meta("cat") == cat and not b.is_queued_for_deletion():
				_tab = b
				return _tap(b, L.t("tut_tab", [L.t("cat_" + cat)]), id)
		return {}
	if id == "tebang" and ui.quest_tool() and ui.quest_box.is_visible_in_tree():
		return _tap(ui.quest_box, FIRST[id], id)   # the task itself opens the tool
	return _tap(ui.bar.get_child(0), FIRST[id], id)

## While it is being placed: a good spot on the land, then "Build here". For trees and roads the sliding hand.
func _place(id: String) -> Dictionary:
	if ui.lay.on:
		var h := _slide("tut_slide" if ui.lay.tool else "tut_lay")
		if not h.is_empty() or not ui.lay.tool or _misses == 0:
			return h
		if not _brought and _camp() != null:   # no trees in sight to slide over: once, the view goes where the woodcutters are
			_brought = true
			_misses = 0
			_way_t = 0.0
			ui.rig.glide(_camp().center(), clampf(ui.rig.zoom, 10.0, 13.0))
			return {}
	var here := Vector2i(ui.placing["i"], ui.placing["j"])
	if _first.x < -90:
		_first = here
	var fine: bool = g.can_place(id, here.x, here.y, null, ui.placing["turn"]) == ""
	if id != "balak" and id != "tebang":
		return _tap(ui.place_ok, "tut_ok", id) if fine else {}
	if id == "tebang":
		fine = false   # (one tap on the tree shown does it)
	if fine and (here == _spot or here != _first):   # on the spot shown, or on one the player chose
		return _tap(ui.place_ok, "tut_tick", id)
	var good := _spot.x >= 0 and _land().grow(-8.0).has_point(_screen(id, _spot))
	if good:
		good = (g.can_mark(_spot) and not g.marked.has(_spot)) if id == "tebang" else g.can_place(id, _spot.x, _spot.y) == ""
	if not good:
		_spot_t -= 1.0
		_spot = Vector2i(-1, -1)
		if _spot_t <= 0.0 and not ui.rig._has_goal:   # (looked for at most every thirty pictures)
			_spot_t = 30.0
			_spot = _tree() if id == "tebang" else _plot()
			if _spot.x < 0:
				_misses += 1
		if _spot.x < 0:
			if not _brought and _misses > 0:   # nothing fit in sight: once, the view goes where there is (as the game's own does when placing begins)
				_brought = true
				_misses = 0
				var to := _camp().center() if id == "tebang" and _camp() != null else Vector3(here.x + 1.0, 0, here.y + 1.0)
				ui.rig.glide(to, clampf(ui.rig.zoom, 10.0, 13.0))
			return _tap(ui.place_ok, "tut_tick", id) if fine and _brought and _misses > 0 else {}
	var sp := _screen(id, _spot)
	var h := _tap(sp, "tut_tree" if id == "tebang" else "tut_spot", id)
	if id == "balak":
		var cs := PackedVector2Array()
		for d: Vector2 in [Vector2(0, 0), Vector2(2, 0), Vector2(2, 2), Vector2(0, 2)]:
			cs.append(ui.rig.screen_of(Vector3(_spot.x + d.x, 0.05, _spot.y + d.y)))
		h["plot"] = cs
	else:
		h["ring"] = 30.0
	return h

## Where a tap puts the marker on that plot, or picks that tree.
func _screen(id: String, t: Vector2i) -> Vector2:
	if id == "tebang":
		return ui.rig.screen_of(_tree_p)
	return ui.rig.screen_of(Vector3(t.x + 1.0, 0.0, t.y + 1.0))

## A plot for the lumber camp that is truly allowed, in sight, and has trees at hand: the one with the nearest trees.
func _plot() -> Vector2i:
	var land := _land().grow(-34.0)
	var best := Vector2i(-1, -1)
	var bd := 1e9
	var mid := ui.rig.ground_at(land.get_center())
	var ist := g.find("istana")
	var home := Vector2(ist.i + 2.0, ist.j + 2.0) if ist != null else Vector2(mid.x, mid.z)
	for j in range(maxi(0, int(mid.z) - 14), mini(Terrain.N - 1, int(mid.z) + 14)):
		for i in range(maxi(0, int(mid.x) - 14), mini(Terrain.N - 1, int(mid.x) + 14)):
			if g.can_place("balak", i, j) != "" or not land.has_point(_screen("balak", Vector2i(i, j))):
				continue
			var near := 99.0
			for dj in range(-4, 6):
				for di in range(-4, 6):
					if g.terrain.has_trunk(i + di, j + dj):
						near = minf(near, Vector2(di - 0.5, dj - 0.5).length())
			if near > 6.0:
				continue
			var d := near * 3.0 + Vector2(i + 1.0 - mid.x, j + 1.0 - mid.z).length() * 0.3 + Vector2(i + 1.0 - home.x, j + 1.0 - home.y).length() * 0.5   # (not far from the palace either)
			if d < bd:
				bd = d
				best = Vector2i(i, j)
	return best

var _tree_p := Vector3.ZERO   # the point of its crown the finger goes to
## A tree for the first clearing: one the woodcutters can reach, in sight, that a tap really picks.
func _tree() -> Vector2i:
	var camp := _camp()
	if camp == null:
		return Vector2i(-1, -1)
	var land := _land().grow(-30.0)
	var c := Vector2(camp.i + 1.0, camp.j + 1.0)
	var cand: Array[Vector2i] = []
	var r := int(D.CHOP_RANGE)
	for j in range(camp.j - r, camp.j + r + 2):
		for i in range(camp.i - r, camp.i + r + 2):
			var t := Vector2i(i, j)
			if g.terrain.has_trunk(i, j) and g.can_mark(t) and not g.marked.has(t) and g.tree_stand(t, 0).x >= 0:
				cand.append(t)
	cand.sort_custom(func(p: Vector2i, q: Vector2i) -> bool: return Vector2(p.x + 0.5, p.y + 0.5).distance_squared_to(c) < Vector2(q.x + 0.5, q.y + 0.5).distance_squared_to(c))
	var tries := 0
	for t: Vector2i in cand:
		for h: float in [1.1, 0.5, 1.8]:
			var p := Vector3(t.x + 0.5, h, t.y + 0.5)
			var sp := ui.rig.screen_of(p)
			if not land.has_point(sp):
				continue
			tries += 1
			var got = ui.lay.pick(sp)   # (a tree in front of it may be the one a tap there picks: then that one, if it will do)
			if got == t or cand.has(got):
				_tree_p = p
				return got
		if tries > 36:
			break
	return Vector2i(-1, -1)

# ---------- showing it ----------

## Something lies over the land, or the kampung is busy with something of its own: the guide steps aside.
func away() -> bool:
	var m := ui.main
	if ui.title != null or ui.hidden or not m.playing or ui.card_open() or ui.rui.modal_open() or ui.pop_kind != "" or Loading.up() or ui._alert:
		return true
	if m.get("moments") != null and m.moments != null and m.moments.touring:
		return true
	if not ui._bars.is_empty() and ui._bars[0].visible:   # a feast or a great moment has the screen
		return true
	if second:
		return me.away()
	var s := name_now()
	return m.walk != null and m.walk.mode != "" and s != "tap" and s != "walk"

func tick(dt: float) -> void:
	if _offer_t > 0.0 or _offer != null:
		_tick_offer(dt)
	if not on:
		me.wait(dt)
		return
	if step >= steps().size():
		_next()
		return
	if away():
		if _box != null or hand != null:
			_clear()
		return
	_clock += dt
	if second:
		me.tick(dt)
		return
	if ui.rig._has_goal or ui.rig._zoom_goal > 0.0 or _rest > 0.0:   # the view is being moved by the game: that is not the player's doing
		_cam = Vector3(ui.rig.target.x, ui.rig.target.z, ui.rig.zoom)
	if _cheer != "":   # a moment to enjoy what has just happened
		_cheer_t -= dt
		var h := {} if ui.sheet.visible else _ring_at(_cheer_at, 34.0, _cheer)
		if _cheer_t <= 0.0:
			_cheer = ""
			_next()
			return
		_put(h, dt)
		return
	var s := STEPS[step]
	if s == "fell" or s == "clear":   # what the woodcutters have done meanwhile
		if int(g.stats.get("opened", 0)) > _open0:
			var at := _mid(_spot) if _spot.x >= 0 else ui.rig.ground_at(_land().get_center())
			_cleared_once = true
			_open0 = int(g.stats.get("opened", 0))
			_say("tut_free", at)
			return
		if s == "clear" and _marked().x >= 0:
			_spot = _marked()
			_mark_t += dt if ui.placing.is_empty() else 0.0
			_once += dt if _key == "tut_many" else 0.0
		if s == "fell" and g.cleared.size() > _felled0.size():
			for t: Vector2i in g.cleared:
				if not _felled0.has(t):
					_say("tut_timber", _mid(t))
					return
	if _done() or _cannot():
		_next()
		return
	_rest -= dt
	if _rest > 0.0:
		return
	var h := _hint()
	if not _there(h):
		h = {}
	if h.get("asks", "") == "claim":
		if _claim_q != g.quest:
			_claim_q = g.quest
			_claim_t = 0.0
		_claim_t += dt
	elif h.is_empty():
		_idle += dt
		var want := chip_wants()
		var patience := 8.0 if s in ["look", "zoom", "tap", "end"] else (WAIT * 2.0 if chip_coming() or want == "" or want == s or (s == "clear" and want == "tebang") else 20.0)
		if _idle > (WAIT * 2.0 if g.quest_ok else patience):
			_next()
			return
	else:
		_idle = 0.0
		_t += dt
		var limit := SHOW if s in ["look", "zoom", "tap"] else (SHORT if s in ["speed", "walk"] else (3.5 if s == "end" else (LONG * 2.0 if s in ["balak", "clear"] else LONG)))
		if _t > limit and not (s == "clear" and (_marked().x >= 0 or ui.lay.tool)):   # (with the tool in hand it is shown until it is done)
			_next()
			return
	if s == "clear" and _marked().x >= 0:   # marked: the woodcutters are given their time
		_t += dt if h.is_empty() else 0.0
		if _t > WAIT:
			_next()
			return
	if s == "fell":
		if g.built("balak") > 0 and not _stands:   # the camp stands: now the woodcutters set out
			_stands = true
			_t = 0.0
		_t += dt if h.is_empty() else 0.0
		if _t > (12.0 if _stands else WAIT):
			_next()
			return
	_put(h, dt)

## A button that is pointed at must still be there.
static func _there(h: Dictionary) -> bool:
	return h.is_empty() or typeof(h["at"]) != TYPE_OBJECT or (is_instance_valid(h["at"]) and (h["at"] as Control).is_visible_in_tree() and (h["at"] as Control).size.x > 1.0)

## Shows a hint (or nothing): the words, the hand, what is ringed.
func _put(h: Dictionary, dt: float) -> void:
	hint = h
	if h.is_empty():
		if _box != null or hand != null:
			_clear()
		return
	var key: String = h["key"]
	if key != _key or _box == null or not is_instance_valid(_box):
		_clear()
		hint = h
		_show(key)
	var at: Variant = h["at"]
	var spot := Vector2.ZERO
	if at is Control:
		_at = (at as Control).get_global_rect()
		spot = _at.get_center()
		spot.y += _at.size.y * (-0.2 if spot.y > ui._vp.y - 84.0 else 0.15)   # (the finger leaves the button's word to be read)
	elif at is Rect2:
		_at = at
		spot = _at.get_center()
	else:
		spot = at
		var r: float = h.get("ring", 0.0)
		_at = Rect2(spot - Vector2(r, r), Vector2(r, r) * 2.0)
	if hand.kind != h["kind"] or (h["kind"] == "slide" and hand.at.distance_to(spot) > 1.0):
		hand.fresh()
	hand.kind = h["kind"]
	hand.at = spot
	hand.to = h.get("to", spot)
	hand.box = _at if (at is Control or h.has("round") or h.has("ring")) else Rect2()
	hand.round_spot = not (at is Control)
	hand.plot = h.get("plot", PackedVector2Array())
	hand.goal = h.get("goal", Vector2.INF)
	hand.tiles = _way.get("ground", []) if h["kind"] == "slide" else []
	hand.tick(dt)
	if h["kind"] == "slide":
		_way_lit = true
		ui.lay.light(hand, _way)
	elif _way_lit:
		_way_lit = false
		ui.lay.light(null, {})
	_lay(dt)

func _show(key: String) -> void:
	_key = key
	hand = GuideHand.new()
	ui.bubble_layer.add_child(hand)
	_box = PanelContainer.new()
	var sb := ui.sbox(Color(UI.JADE.darkened(0.3), 0.97), UI.R_BTN, UI.GOLD, 2, 0)
	sb.content_margin_left = 12.0
	_box.add_theme_stylebox_override("panel", sb)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hb := ui.hbox(4)
	_box.add_child(hb)
	var text := L.t(key) if L.T.has(key) else key
	var w := minf(ui.text_w(text, 20) + 4.0, minf(320.0, ui._vp.x - 90.0))
	var l := ui.lbl(text, 20, UI.CREAM, true)
	l.custom_minimum_size = Vector2(w, 0)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(l)
	var x := Button.new()
	x.flat = true
	x.focus_mode = Control.FOCUS_NONE
	x.icon = Glyphs.tex("close", 16, UI.CREAM)
	x.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	x.custom_minimum_size = Vector2(UI.TOUCH, UI.TOUCH)
	x.pressed.connect(stop)
	hb.add_child(x)
	_box.modulate.a = 0.0
	ui.bubble_layer.add_child(_box)
	_busy_t = 0.0

## Everything that can be pressed, but the thing meant: the words must not lie on any of it.
func _note_busy() -> void:
	_busy.clear()
	var meant: Control = hint["at"] if hint.get("at") is Control else null
	for n in ui.root.find_children("*", "BaseButton", true, false):
		var c := n as Control
		if not c.is_visible_in_tree() or c.is_queued_for_deletion() or (_box != null and _box.is_ancestor_of(c)) or c == _offer:
			continue
		if meant != null and (c == meant or meant.is_ancestor_of(c) or c.is_ancestor_of(meant)):
			continue
		_busy.append(c.get_global_rect())
	if ui.sheet.visible:   # (its cards are pressed too: the words stand over the land)
		_busy.append(ui.sheet.get_global_rect())
	for c: Control in [ui.quest_box, ui.top, ui.pill2, ui.order_box, ui.me_box, ui.notes.pill]:
		if c != null and is_instance_valid(c) and c.is_visible_in_tree() and c != meant and not (meant != null and c.is_ancestor_of(meant)):
			_busy.append(c.get_global_rect())
	if second:
		_busy.append_array(me.busy())

func _lay(dt: float) -> void:
	_box.reset_size()
	var sz := _box.size
	_busy_t -= dt
	if _busy_t <= 0.0:
		_busy_t = 0.5
		_note_busy()
	# the room the hand needs beside what it points at
	var keep := _at.grow(6.0)
	if hand.kind == "tap":
		keep = keep.merge(Rect2(hand.at + (Vector2(-40, -100) if hand.at.y > ui._vp.y - 84.0 else Vector2(-30, -10)), Vector2(90, 116)))
	elif hand.kind == "drag" or hand.kind == "slide":
		keep = Rect2(hand.at, Vector2.ZERO).expand(hand.to).grow_individual(36, 16, 62, 104)
	elif hand.kind == "pinch":
		keep = Rect2(hand.at - Vector2(110, 190), Vector2(220, 380))
	elif hand.kind == "wheel":
		keep = Rect2(hand.at - Vector2(34, 70), Vector2(68, 116))
	elif hand.kind == "stick":
		keep = Rect2(hand.at - Vector2(66, 66), Vector2(172, 160))
	elif hand.kind == "keys":
		keep = Rect2(hand.at - Vector2(76, 56), Vector2(152, 112))
	elif hand.kind == "way":   # neither on whoever walks nor on the way before them
		keep = Rect2(hand.at - Vector2(34, 60), Vector2(68, 84)).merge(Rect2(hand.to, Vector2.ZERO).grow(26))
		if hand.goal != Vector2.INF:
			keep = keep.merge(Rect2(hand.goal, Vector2.ZERO).grow(40))
	var x := clampf(_at.get_center().x - sz.x * 0.5, 8.0, ui._vp.x - sz.x - 8.0)
	var ys: Array[float] = [keep.position.y - sz.y - 10.0, keep.end.y + 10.0]
	if ui.sheet.visible:
		ys.append(ui.sheet.global_position.y - sz.y - 10.0)
	if second:
		ys.append_array(me.heights(sz.y))
	ys.append_array([ui._top_bottom + 8.0, ui._top_bottom + 70.0, ui._vp.y * 0.5 - sz.y * 0.5, ui._vp.y * 0.3, ui._vp.y * 0.66])
	var best := Vector2(x, ys[0])
	var least := 1e12
	for y: float in ys:
		for dx: float in [0.0, -60.0, 60.0, -130.0, 130.0]:
			var p := Vector2(clampf(x + dx, 8.0, ui._vp.x - sz.x - 8.0), y)
			if p.y < 8.0 or p.y > ui._vp.y - sz.y - 8.0:
				continue
			var r := Rect2(p, sz).grow(3.0)
			var cost := 0.0
			for b: Rect2 in _busy:
				if b.intersects(r):
					cost += b.intersection(r).get_area() + 400.0
			if keep.intersects(r):
				cost += keep.intersection(r).get_area() * 0.5 + 200.0
			if _goal != Vector2.INF and p.distance_to(_goal) < 2.0:
				cost -= 150.0   # (it stays where it is unless somewhere else is clearly better)
			if cost < least - 0.5:
				least = cost
				best = p
		if least <= 0.0:
			break
	if _goal == Vector2.INF:
		_box.position = best
	_goal = best
	_box.position = _box.position.lerp(_goal, 1.0 - exp(-dt * 12.0))
	if _box.position.distance_to(_goal) < 0.5:
		_box.position = _goal
	_box.modulate.a = minf(1.0, _box.modulate.a + dt * 5.0)

# ---------- the offer ----------

func _drop_offer() -> void:
	if _offer != null and is_instance_valid(_offer):
		_offer.queue_free()
	_offer = null
	_offer_t = 0.0

## Where it was seen before: one small button over the land that goes away by itself.
func _tick_offer(dt: float) -> void:
	if on or ui.title != null or not ui.main.playing or Loading.up():
		return
	if ui.covered() or not ui.placing.is_empty() or ui.hidden or ui.main.walk.mode != "":
		if _offer != null and is_instance_valid(_offer):
			_offer.visible = false
		return
	if _offer == null or not is_instance_valid(_offer):
		_offer = ui.ibtn("walk" if second else "quest", again_me if second else again, 2, L.t("res_offer" if second else "tut_offer"), 22)
		_offer.custom_minimum_size = Vector2(0, UI.TOUCH)
		_offer.modulate.a = 0.0
		ui.bubble_layer.add_child(_offer)
	_offer.visible = true
	_offer_t -= dt
	_offer.reset_size()
	_offer.position = Vector2((ui._vp.x - _offer.size.x) * 0.5, ui.bar.global_position.y - _offer.size.y - 14.0)
	_offer.modulate.a = clampf(minf((OFFER - _offer_t) * 3.0, _offer_t * 2.0), 0.0, 1.0)
	if _offer_t <= 0.0:
		_drop_offer()
		if second:   # (offered once in a kampung; the settings have it always)
			_keep("")
