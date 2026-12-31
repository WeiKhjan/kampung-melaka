class_name TutorWalk
extends RefCounted
## The second course of the guide (Tutor): how to live here as one of the villagers. It comes once, at a calm moment
## of the day after the Palace has reached level 2: tap somebody, "Walk" on their card, the stick (or the keys), up to
## somebody for a word, to a building for what it offers, back to the whole kampung, and the button by which this
## villager is found again. The hand, the box and the manners are Tutor's: nothing is blocked, each step goes on when
## it has been done or after a while, what has been done already is left out, one cross ends it for good, and the
## settings bring it back. A kampung whose Palace had grown before there was this guide is only offered it, quietly.
##
## Kept: Game.guide_me with the kampung ("wait", a step, "done"), Prefs.tutor_me with the device (-1: seen).
## Which way somebody is and what is near is only looked up: no luck is drawn, nobody is moved.

const STEPS: Array[String] = ["me_tap", "me_walk", "me_move", "me_greet", "me_place", "me_back", "me_mine"]
const AFOOT := ["me_move", "me_greet", "me_place"]   # these are done while walking
const CALM := 5.0            # seconds of quiet before it begins, or offers itself
const LIMIT := {"me_tap": 60.0, "me_walk": 60.0, "me_move": 30.0, "me_greet": 90.0, "me_place": 120.0, "me_back": 45.0, "me_mine": 14.0}   # shown so long before it goes on by itself
const PATIENCE := {"me_tap": 40.0, "me_walk": 20.0, "me_move": 15.0, "me_greet": 12.0, "me_place": 14.0, "me_back": 60.0, "me_mine": 4.0}    # ...and so long with nothing to show
const FAR := 16.0            # nobody and nothing further off than this is walked to
const NOT_THESE := ["trade", "about", "crew", "dress", "serve"]   # deeds that open a page, a talk or the purse: not the first one to point at
const FACE := 0.35           # where on a villager the finger goes

var t:                       # the Tutor (which holds this one: a circle of two would never be let go of)
	get: return _of.get_ref()
var _of: WeakRef
var g: Game
var ui: UI
var all := false             # asked for: nothing is left out
var before := false          # the player had walked as somebody, and come back, before it began
var _told := false           # it has withdrawn for this time
var _calm := 0.0
var _look := 0.0
var _begun := false
var _who: Agents.Unit        # whom the hand points at, or whom to walk to
var _b: Game.Bld
var _seek := 0.0
var _way := Vector2.INF      # the next corner on the way there
var _brought := false
var _was := Vector2.INF
var _gone := 0.0             # how far the player has walked since the step began
var _said := false           # a talk has been opened
var _did := 0.0              # seconds they have been doing something at a place
var _rest := 0.0

func _init(tutor) -> void:
	_of = weakref(tutor)
	g = tutor.g
	ui = tutor.ui

func take_over(was: TutorWalk) -> void:
	all = was.all
	before = was.before
	_told = was._told
	_begun = was._begun
	_said = was._said

func walk():
	return ui.main.get("walk")

# ---------- when it comes ----------

## While no course is on: is it time for this one, or for its offer?
func wait(dt: float) -> void:
	_look -= dt
	if _look > 0.0:
		return
	_look = 0.5
	if _told or g.guide_me == "done" or t._offer_t > 0.0 or g.run != null or walk() == null or not t.allowed() or g.istana_lvl() < 2:
		return
	if not calm():
		_calm = 0.0
		return
	_calm += _look
	if _calm < CALM:
		return
	_calm = 0.0
	before = _been()
	if before and _known("me_greet") and _known("me_place"):   # they live here already
		g.guide_me = "done"
	elif g.guide_me == "wait" and Prefs.tutor_me >= 0:
		t.start(0, true)
		begin(false)
	elif g.guide_me == "wait" or Prefs.tutor_me >= 0:
		t.second = true
		t._offer_t = t.OFFER
	else:
		g.guide_me = "done"   # (this device knows it, and the Palace is no news)

## Nothing is going on: the level's own celebration is over, nothing is open or asked, no feast has the screen, it is
## a dry day, and there is somebody about to walk as.
func calm() -> bool:
	return what_is_on() == ""

## What it waits for ("": nothing).
func what_is_on() -> String:
	var m := ui.main
	var w = walk()
	if away_now():
		return "something has the screen"
	if ui.covered() or not ui.placing.is_empty() or ui.lay.on:
		return "something is open"
	if g.sky.night > 0.3 or g.sky.raining:
		return "night or rain"
	if ui.rig._has_goal:
		return "the view is moving"
	if ui.notes.cur != null and ui.notes.cur.big:
		return "a great piece of news"
	if m.moments != null and (m.moments.eye.on or not m.moments._todo.is_empty()):
		return "the camera is at an event"
	if m.moments != null and m.moments._touch < 2.0:
		return "the player looks about"
	for act: Festival.Act in g.fest.acts:
		if act.key == "main" or act.key == "show":
			return "a feast"
	if w.mode == "walk":
		return "" if w.act == "" and not w.meet.on() and not w.boat.on else "the walker is at something"
	if w.mode != "":
		return "somebody is followed"
	return "" if g.agents.folk.any(func(u: Agents.Unit) -> bool: return _fit(u)) else "nobody is about"

## Something else has the screen.
func away_now() -> bool:
	var m := ui.main
	if ui.title != null or ui.hidden or not m.playing or ui.card_open() or ui.rui.modal_open() or ui.pop_kind != "" or Loading.up() or ui._alert:
		return true
	return m.moments != null and m.moments.touring or not ui._bars.is_empty() and ui._bars[0].visible or away()

## ...in walk mode: a game in hand, the boat, a photograph; or it is the Sultan who walks.
func away() -> bool:
	var w = walk()
	return w == null or ui.speed <= 0 or w.play != null or w.boat.on or w.shy or (w.who != null and g.court.is_sultan(w.who))

## Somebody who can be walked as, awake and to be seen.
func _fit(u: Agents.Unit) -> bool:
	return not u.gone and u.node.visible and u.anim != "sleep" and not u.lying and walk().can_walk(u)

func begin(whole: bool) -> void:
	all = whole
	before = _been()
	_begun = true

func _been() -> bool:
	return g.bonds.my_unit() != null and walk() != null and walk().mode != "walk"

## Done some time before this guide came: it need not be shown.
func _known(s: String) -> bool:
	if all:
		return false
	match s:
		"me_move", "me_back": return before
		"me_greet": return not g.bonds.talked.is_empty()
		"me_place": return not g.bonds.places.is_empty() or float(g.stats.get("helped", 0.0)) > 0.0
	return false

func enter() -> void:
	_who = null
	_b = null
	_seek = 0.0
	_way = Vector2.INF
	_brought = false
	_was = Vector2.INF
	_gone = 0.0
	_said = false
	_did = 0.0
	_rest = 0.0

# ---------- the steps ----------

func done(s: String) -> bool:
	var w = walk()
	if _known(s):
		return true
	match s:
		"me_tap": return w.mode == "walk" or (w.mode != "" and w.can_walk(w.who)) or (ui.sheet.visible and ui.sheet_kind == "me")
		"me_walk": return w.mode == "walk"
		"me_move": return _gone > 0.9
		"me_greet": return _said and (not w.meet.on() or w.meet.mine != "")
		"me_place": return _did > 0.6
		"me_back": return w.mode == ""
		"me_mine": return not before and (w.mode != "" or (ui.sheet.visible and ui.sheet_kind == "me"))
	return false

func tick(dt: float) -> void:
	var s: String = t.name_now()
	var w = walk()
	if w == null:
		return
	if not _begun:   # (the kampung has just been read: whoever was walked as goes their own way again)
		begin(false)
		if s in AFOOT and w.mode != "walk":
			t._to(0)
			return
	if s in AFOOT and not _known(s):
		if w.mode != "walk":   # they have been let go of, or called away: then the way back is known too
			t._to(STEPS.find("me_mine" if w.mode == "" else "me_back"))
			return
		if _was != Vector2.INF and w.stick_moved():
			_gone += minf(_was.distance_to(w.who.pos), 0.5)
		_was = w.who.pos
		_said = _said or w.meet.kind == "talk"
		_did += dt if w.act != "" and w.act != "pick" and not (w.act == "deed" and w._crew != null) else 0.0
	if s == "me_walk" and w.mode == "" and not ui.sheet.visible:   # the card was shut again
		t._to(0)
		t._t = 20.0   # (not for ever)
		return
	if done(s):
		t._next()
		return
	t._rest -= dt
	if t._rest > 0.0:
		return
	var h := hint(s, dt)
	if not t._there(h):
		h = {}
	if h.is_empty():
		t._idle += dt
		if t._idle > float(PATIENCE[s]):
			_late(s)
			return
	else:
		t._idle = 0.0
		t._t += dt
		if t._t > (4.0 if s == "me_mine" and before else float(LIMIT[s])):
			_late(s)
			return
	t._put(h, dt)

## Nobody has done it: on to the next, or, where nothing can follow, away for this time. It offers itself again when the
## kampung is next opened.
func _late(s: String) -> void:
	if s != "me_tap" and s != "me_walk":
		t._next()
		return
	t._clear()
	t.on = false
	g.guide_me = ""
	_told = true

func _name(u: Agents.Unit) -> String:
	return g.agents.name_of(u)

## A button by the word on it.
static func _button(in_: Node, word: String) -> Button:
	for b: Button in in_.find_children("*", "Button", true, false):
		if b.text == word and b.is_visible_in_tree() and not b.is_queued_for_deletion():
			return b
	return null

func hint(s: String, dt: float) -> Dictionary:
	var w = walk()
	var open := ui.sheet.visible
	_seek -= dt
	match s:
		"me_tap":
			if open or not ui.placing.is_empty():
				return {}
			var own = g.bonds.my_unit()
			if own != null and w.can_walk(own) and ui.me_box.is_visible_in_tree():
				return t._tap(ui.me_box, L.t("res_own", [_name(own)]))
			return _somebody()
		"me_walk":
			var b := _button(ui.sheet if open else w.card, L.t("walk_as"))
			return t._tap(b, L.t("res_walk", [L.t("walk_as")])) if b != null else {}
		"me_move":
			if w.meet.on():
				return {}
			if t.touch:
				return {"key": "res_stick", "kind": "stick", "at": w.stick_home(), "asks": ""}
			var at := _feet(w.who) + Vector2(-190.0, 20.0)
			return {"key": "res_keys", "kind": "keys", "at": Vector2(maxf(at.x, 96.0), at.y), "asks": ""}
		"me_greet":
			if w.meet.kind == "talk":
				var b := _button(w.meet.box, L.t("say_kind"))
				return t._tap(b, "res_say") if b != null else {}
			var b := _button(w.acts, L.t("act_greet"))
			if b != null:
				return t._tap(b, L.t("res_greet", [L.t("act_greet")]))
			return _lead_to_person() if w.act == "" and not w.meet.on() else {}
		"me_place":
			return _place(dt)
		"me_back":
			if w.mode != "walk":
				var x := w.card.find_children("*", "Button", true, false) as Array
				return t._tap(x[x.size() - 1], "res_close") if not x.is_empty() and not open else {}
			_rest += dt
			if _rest < (8.0 if w.act == "work" else 30.0) and w.act != "" or w.meet.on() and _rest < 4.0:   # (what they are at comes first)
				return {}
			var b := _button(w.card, L.t("walk_leave"))
			return t._tap(b, L.t("res_back", [L.t("walk_leave")])) if b != null else {}
		"me_mine":
			if before:
				return {"key": "res_end", "kind": "", "at": Rect2(t._land().get_center() - Vector2(0, 90), Vector2.ZERO), "asks": ""}
			var own = g.bonds.my_unit()
			if own == null or open or not ui.placing.is_empty() or not ui.me_box.is_visible_in_tree():
				return {}
			if not _brought:   # up again, to see the kampung
				_brought = true
				if ui.rig.zoom < 9.0:
					ui.rig.glide(ui.rig.target, 11.0)
			return t._tap(ui.me_box, L.t("res_mine", [_name(own)]))
	return {}

func _feet(u: Agents.Unit) -> Vector2:
	return ui.rig.screen_of(u.node.global_position + Vector3(0, FACE, 0))

# ---------- whom to tap ----------

## Somebody in sight who is near the middle and whom a tap really finds; nobody there: once, the view goes to somebody.
func _somebody() -> Dictionary:
	if ui.rig._has_goal or ui.rig._zoom_goal > 0.0:
		return {}
	if _who != null and (_who.gone or not _tappable(_who)):
		_who = null
	if _who == null and _seek <= 0.0:
		_seek = 0.4
		var mid: Vector2 = t._land().get_center()
		var least := 1e9
		var near: Agents.Unit = null
		var nd := 1e9
		for u: Agents.Unit in g.agents.folk:
			if not _fit(u):
				continue
			var d := _feet(u).distance_to(mid) + (120.0 if u.vel > 0.1 or u.walking else 0.0)   # (somebody standing is easier to tap)
			if d < nd:
				nd = d
				near = u
			if d < least and _tappable(u):
				least = d
				_who = u
		if _who == null and near != null and (not _brought or ui.rig.zoom > 14.0):
			_brought = true
			ui.rig.glide(near.node.global_position, clampf(ui.rig.zoom, 7.0, 10.0))
			return {}
	if _who == null:
		return {}
	var h: Dictionary = t._tap(_feet(_who), "res_tap")
	h["ring"] = 30.0
	return h

func _tappable(u: Agents.Unit) -> bool:
	var p := _feet(u)
	if not _fit(u) or not t._land().grow(-20.0).has_point(p) or ui.rig.zoom > 14.0:
		return false
	for c: Control in [ui.me_box, ui.order_box, ui.quest_box, ui.notes.pill]:
		if c != null and is_instance_valid(c) and c.is_visible_in_tree() and c.get_global_rect().grow(8.0).has_point(p):
			return false
	return g.agents.pick_person(p, ui.rig) == u

# ---------- the way there ----------

func _lead_to_person() -> Dictionary:
	var w = walk()
	if _who != null and (_who.gone or not _company(_who) or _who.pos.distance_to(w.who.pos) > FAR):
		_who = null
	if _who == null and _seek <= 0.0:
		var bd := FAR
		for l: Array[Agents.Unit] in g.agents._everyone:
			for u: Agents.Unit in l:
				var d := u.pos.distance_to(w.who.pos) + (2.0 if u.walking else 0.0)
				if d < bd and _company(u) and not _next_step(u.pos).is_empty():
					bd = d
					_who = u
		_seek = 0.8
		_way = Vector2.INF
	return _trail(_who.pos, _feet(_who), L.t("res_to", [_name(_who)])) if _who != null else {}

## Good for a word: a villager, one of the children or elders (people one can become friends with), awake and out of doors.
func _company(u: Agents.Unit) -> bool:
	if u == walk().who or u.gone or not u.node.visible or u.lying or u.gr > 0.0 or u.anim == "sleep" or u.director != null or not Walk.has_life(u):
		return false
	var b: Game.Bld = g.occ.get(Vector2i(int(u.pos.x), int(u.pos.y)))
	return b == null or D.flat(b.id) or b.id in ["jalan", "sawah"]

func _place(dt: float) -> Dictionary:
	var w = walk()
	if w.meet.kind == "talk":   # the word at the step before is not cut short
		_rest += dt
		var x := w.meet.box.find_children("*", "Button", true, false) as Array
		return t._tap(x[0], "res_shut") if _rest > 6.0 and not x.is_empty() else {}
	if w.act != "":
		return {}
	if w.meet.kind == "place":
		var d := _deed(w.meet.b)
		if d.is_empty():
			return {}
		for b: Button in w.meet.box.find_children("*", "Button", true, false):
			if b.text.begins_with(Deeds.title(d)):
				return t._tap(b, "res_deed")
		return {}
	var here: Game.Bld = w.near_place()
	if here != null and not _deed(here).is_empty():
		var b := _button(w.acts, L.t("act_place"))
		if b != null:
			return t._tap(b, L.t("res_look", [L.t("act_place")]))
	if _b != null and not g.blds.has(_b):
		_b = null
	if _b == null and _seek <= 0.0:
		var bd := FAR
		for b in g.blds:
			var c := g.door(b)
			var d := c.distance_to(w.who.pos)
			if D.is_decor(b.id) or b.id == "jalan" or not Deeds.any(b.id) or g.works.is_site(b) or b.woe != "" or d >= bd or _deed(b).is_empty() or _next_step(c).is_empty():
				continue
			bd = d
			_b = b
		_seek = 0.8
		_way = Vector2.INF
	if _b == null:
		return {}
	var door := g.door(_b)
	return _trail(door, ui.rig.screen_of(Vector3(door.x, 0.3, door.y)), L.t("res_go", [L.t("b_" + _b.id)]))

## The first thing to do there that can be done now and is not only a page to read.
func _deed(b: Game.Bld) -> Dictionary:
	for e: Array in Deeds.menu(g, b, walk().who):
		if e[1] == "" and not e[0].has("play") and not e[0].has("pay") and not (e[0].get("do", "") in NOT_THESE):
			return e[0]
	return {}

## Little arrows from whoever is walked toward `to`, round what stands in the way, and a ring where it leads if that is in sight.
func _trail(to: Vector2, sp: Vector2, words: String) -> Dictionary:
	var w = walk()
	if _seek <= 0.0 or _way == Vector2.INF:
		_seek = 0.4
		var n := _next_step(to)
		_way = n[0] if not n.is_empty() else to
	var fig := _figure(w.who)
	var ground: Vector3 = w.who.node.global_position
	var at := ui.rig.screen_of(ground)
	var d := ui.rig.screen_of(Vector3(_way.x, ground.y, _way.y)) - at
	if d.length() < 8.0:
		d = sp - at
	var out := fig.size.x * 0.5 + 10.0 + (fig.size.y * 0.75 if d.y < 0.0 else 8.0) * absf(d.normalized().y)   # (not on the figure itself)
	at += d.normalized() * out
	var h := {"key": words, "kind": "way", "at": at, "to": at + d.normalized() * clampf(d.length() - out, 60.0, 130.0), "asks": ""}
	if t._land().has_point(sp):
		h["goal"] = sp
	return h

## The furthest corner of the way to a point that can be walked to straight from here: [corner]; []: there is no way.
func _next_step(to: Vector2) -> Array:
	var from: Vector2 = walk().who.pos
	var a := _tile(from)
	var b := _tile(to)
	if a == b:
		return [to]
	var shut: Array[Vector2i] = []
	for c: Vector2i in [a, b]:   # (as Game.path_time: the two ends may lie on a plot)
		if g.grid.is_point_solid(c):
			shut.append(c)
			g.grid.set_point_solid(c, false)
	var pts := g.grid.get_point_path(a, b)
	for c: Vector2i in shut:
		g.grid.set_point_solid(c, true)
	if pts.is_empty():
		return []
	pts[pts.size() - 1] = to
	var best := pts[mini(1, pts.size() - 1)]
	for k in range(1, mini(pts.size(), 9)):
		if not _clear(from, pts[k]):
			break
		best = pts[k]
	return [best]

func _tile(p: Vector2) -> Vector2i:
	return Vector2i(clampi(int(floor(p.x)), 0, Terrain.N - 1), clampi(int(floor(p.y)), 0, Terrain.N - 1))

func _clear(from: Vector2, to: Vector2) -> bool:
	var n := ceili(from.distance_to(to) / 0.2)
	for k in range(1, n):
		if walk().stand(from.lerp(to, k / float(n)), walk().who.lift) < -0.5:
			return false
	return true

# ---------- where the words may stand ----------

## In walk mode the card, the buttons and the panel are Walk's own; and nobody's face is covered.
func busy() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var w = walk()
	if w == null or w.mode == "":
		return out
	var meant: Control = t.hint["at"] if t.hint.get("at") is Control else null
	for c: Control in [w.card, w.meet.box, w.err_box, w.find_box]:
		if c.is_visible_in_tree():
			out.append(c.get_global_rect())
	for c: Control in w.acts.get_children():
		if c.is_visible_in_tree() and c != meant:
			out.append(c.get_global_rect())
	if w.mode == "walk":
		if not w.meet.on() and t.touch:
			out.append(Rect2(w.stick_home(), Vector2.ZERO).grow(Walk.R))
		for u: Agents.Unit in [w.who, w.meet.m]:
			if u != null and is_instance_valid(u.node):
				out.append(_figure(u))
	return out

## Where somebody stands on the screen, head to foot.
func _figure(u: Agents.Unit) -> Rect2:
	var p := u.node.global_position
	var foot := ui.rig.screen_of(p)
	var head := ui.rig.screen_of(p + Vector3.UP * (0.72 if u.age > 0 else 0.5))
	var wide := (foot.y - head.y) * 0.6
	return Rect2(head.x - wide * 0.5, head.y, wide, foot.y - head.y)

## Heights the words may stand at besides the usual ones: over the panel or the buttons, by the card.
func heights(high: float) -> Array[float]:
	var out: Array[float] = []
	var w = walk()
	if w != null and w.mode != "":
		if w.meet.on():
			out.append(w.meet.box.position.y - high - 10.0)
		if w.acts.visible and w.acts.get_child_count() > 0:
			out.append(w.acts.position.y - high - 10.0)
		if w.card.position.y - high - 10.0 > ui._top_bottom:
			out.append(w.card.position.y - high - 10.0)
		out.append(w.card.position.y + w.card.size.y + 10.0)
	return out
