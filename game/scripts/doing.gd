class_name Doing
extends RefCounted
## What people are DOING, shown over their heads in pictures: a small pill with the good they carry, an arrow and
## the building it is going to; the product of the work they have just begun; a hammer and the building they are
## raising; a shield while they defend, an eye on watch. So the player sees at a glance what somebody is about,
## without the whole screen filling up:
##   - a pill comes up when somebody STARTS a task or takes up a load, and fades after two seconds
##   - a few at once (four on an upright phone, eight on a wide screen, half that in Saver mode), those nearest the
##     middle of the view first; the same person is not announced again for a while, the same errand not for longer
##   - when the player has come close to watch (NEAR), what somebody is still at is told again now and then, one
##     person at a time and a good second apart: otherwise somebody already at work would never say so
##   - none from far above, none on people in a feast's scenes, near a funeral, or while the camera holds a moment
##   - never on somebody who has a speech bubble: the pill is smaller and darker than one, and gives way to it
##   - never under the chips and bars of the game, where it would show through as a smudge
##   - whoever is selected, followed or walked as shows theirs for as long as it lasts
##   - Settings has a switch for it (Prefs.doing)
## Nothing is looked at every frame: a few people in turn, four times a second, are asked what they are at (task()),
## and only a change is acted on. One pool of pills is used again and again. No random number is drawn and nothing
## in the kampung is touched, so a short run plays out the same with or without them.

const LOOK := 0.25           # seconds between two looks at the next few people
const ROUND := 1.5           # everybody has been looked at once in about this long
const SHOW := 2.2            # seconds a pill stays
const ZOOM := 16.0           # from farther above than this there are none
const SCENE := 5.0           # tiles round a scene of a feast or a household within which there are none
const CAP_TALL := 4          # at once on an upright screen
const CAP_WIDE := 8          # ...and on a wide one
const REST := 8.0            # seconds before the same person is announced again
const AGAIN := 60.0          # ...and before the same errand of theirs is
const PX := 22               # the size of a picture on a wide screen
const PX_TALL := 28          # ...and on an upright one, where the whole picture is drawn smaller
const NEAR := 8.5            # the player has come this close: people already at something tell it again now and then
const REMIND := 16.0         # ...each of them so many seconds apart
const PACE := 1.2            # ...and the kampung as a whole one at a time, so far apart: two of these at once at the most

# Work that makes nothing one could show: a sign for it (otherwise the place's own picture).
const SIGN := {"hospital": "health", "tabib": "health", "sekolah": "book", "akademi": "book", "pasar": "trade", "chetti": "trade", "tukar": "trade",
	"kedai_tuak": "tuak", "bomba": "fire", "menara": "eye", "wayang": "music", "rumah_pelawat": "bed", "pemburu": "target"}
const NEW_AT_ONCE := 2       # pills that may come up at one look
const APART := Vector2(88, 36)   # the room a pill wants to itself in the picture: no other one there, no speech bubble

class Pill:
	var box: PanelContainer
	var pics: Array[TextureRect] = []
	var word: Label
	var u: Agents.Unit
	var id := ""
	var left := 0.0
	var all := 0.0
	var steady := false

var w: Walk
var g: Game
var layer: Control
var pool: Array[Pill] = []
var shown := 0               # how many have come up (for the checks)
var begun := 0               # how many times somebody was seen to begin something (for the checks)
var again := 0               # how many were told again, the view near (for the checks)
var why := {}                # ...and why no pill came up for it: reason -> times (for the checks)
var seen: Array = []         # the last of them: [serial, task id] (for the checks)
var _ids := {}               # serial -> the task they were at when last looked at
var _told := {}              # serial -> [task id, when]
var _next := 0
var _reminded := 0.0         # when somebody was last told again
var _t := 0.0

func _init(walk: Walk) -> void:
	w = walk
	g = walk.g
	layer = Control.new()
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	w.root.add_child(layer)
	w.root.move_child(layer, w.talk_layer.get_index())   # (under the speech bubbles)

# ---------- what somebody is doing ----------

## Is this a picture the game has: a good, a building, or a glyph?
static func pic_ok(key: String) -> bool:
	return key in Thumbs.ICONS or D.B.has(key) or Glyphs.has(key)

## The picture for the work of a place: its sign, else what it makes, else the place itself.
static func made(id: String) -> String:
	if SIGN.has(id):
		return SIGN[id]
	var out: Dictionary = D.B[id].get("out", {})
	return str(out.keys()[0]) if not out.is_empty() else id

static func _pic(b: Game.Bld) -> String:   # a building's picture
	return b.id if b != null else ""

## The task somebody is at: [id, [picture, ...], word] or [] when there is nothing to tell. A picture is the id of
## a good or of a building, or the name of a glyph ("right" is the arrow); `word` a key of the language table, for
## the little that pictures cannot say. The id is the same for as long as the task is.
static func task(g: Game, u: Agents.Unit) -> Array:
	if u.gone or u.dead or not is_instance_valid(u.node) or not u.node.visible or u.ill > 0.0:
		return []
	if g.court.minds(u):   # (the Sultan is here: their work is not what they are about just now)
		return []
	if u.director != null:
		if u.director != g.works:   # (in a feast's scene, with a party of visitors: their own business)
			return []
		for j: Works.Job in g.works.jobs:   # raising a building: materials first, then the hammer
			for h: Works.Hand in j.crew:
				if h.u == u:
					if h.phase in ["lift", "bring"] and h.r != "":
						return ["site:%s:%s" % [j.b.id, h.r], [h.r, "right", _pic(j.b)], ""]
					return ["site:" + j.b.id, ["build", _pic(j.b)], ""]
		return []
	if u.state == "advance" or u.state == "fight":
		return ["defend", ["shield"], ""] if u.role in ["pendekar", "hero", "villager"] else []
	if u.role == "pendekar":
		match u.state:
			"watch":
				return ["watch", ["eye"], ""]
			"drill":
				return ["drill", ["keris"], ""]
			"fit":   # armour day at the shed
				return ["fit", ["baju_kulit"], ""]
		return []
	if u.wt != 0:   # fetching water for their own house (HomeWater): anybody of the household, the old too
		return g.homewater.task(u)
	if u.role != "villager":
		return []
	var b := u.work
	match u.state:
		"haul", "bring":
			if u.cargo != "":
				var to := u.dst
				return ["carry:%s:%s" % [u.cargo, _pic(to)], [u.cargo, "right", _pic(to)] if to != null else [u.cargo], ""]
		"pickup":
			if u.cargo != "" and u.dst != null:
				return ["fetch:%s:%s" % [u.cargo, _pic(u.dst)], ["walk", u.cargo], ""]
		"fetch", "butcher", "hunt":
			return ["hunt", ["target", "daging"], ""]
		"thread_go", "thread_quay":   # a weaver on the way to a ship for thread
			return ["thread", ["walk", "pelabuhan"], ""]
		"thread_off", "thread_home":
			return ["thread:home", ["walk", _pic(b)], ""]
		"to_tree", "chop":
			return ["fell", ["tree", "kayu"], ""]
		"to_plant", "planting":
			return ["plant", ["plus", "tree"], ""]
		"work":
			if b == null or not g.blds.has(b) or b.woe != "" or b.idle_reason in ["no_input", "stock_full", "store_full", "no_tree"]:
				return []   # (standing idle: the workshop's own bubble says what it waits for)
			return ["work:" + b.id, [g.out_res(b) if MetalScene.AT.has(b.id) else made(b.id)], ""]   # (a mine: tin, or ore for the Smelting House)
		"to_work", "work_walk":
			if b != null:
				return ["go:" + b.id, ["walk", _pic(b)], ""]
		"home":
			return ["home", ["walk", "home"], ""]
		"ev_walk":
			if u.visit != null:
				return ["out:" + u.visit.id, ["walk", _pic(u.visit)], ""]
		"ill_go":
			return ["heal", ["walk", "health"], ""]
		"mk_go":
			if g.selling.of(u) != null:
				return ["shop:" + g.selling.of(u).b.id, ["walk", _pic(g.selling.of(u).b)], ""]
	return []

## The same for the villager the player walks as: lending a hand and clearing land are said in a word too.
static func mine(g: Game, u: Agents.Unit, act: String, job: Game.Bld) -> Array:
	if act == "work" and job != null and g.blds.has(job):
		return ["help:" + job.id, ["heart", _pic(job)], "do_help"]
	if act == "fell" or act == "twigs":
		return ["clear", ["tree", "kayu"], "do_clear"]
	if u.pack != "" and u.cargo != "":
		if u.cargo == "air" and u.dst != null and u.dst == u.home:   # drawn at the Well for their own jar
			return ["carry:air:" + u.dst.id, ["air", "right", u.dst.id], ""]
		return ["carry:%s:" % u.cargo, [u.cargo], ""]
	return task(g, u)

# ---------- the pills ----------

func cap() -> int:
	return cap_for(w.root.get_viewport_rect().size, Prefs.low)

static func cap_for(s: Vector2, saver: bool) -> int:
	var n := CAP_TALL if s.x < s.y else CAP_WIDE
	return maxi(n / 2, 1) if saver else n

## May pills come up at this moment at all?
func allowed() -> bool:
	return Prefs.doing and w.talk_layer.visible and w.rig.zoom <= ZOOM and _free_view()

## Those showing now: [[unit, task id, steady], ...] (for the checks).
func showing() -> Array:
	var out: Array = []
	for p in pool:
		if p.u != null:
			out.append([p.u, p.id, p.steady])
	return out

func clear() -> void:
	for p in pool:
		_free(p)

func _free(p: Pill) -> void:
	p.u = null
	p.id = ""
	p.steady = false
	p.box.visible = false

func _of(u: Agents.Unit) -> Pill:
	for p in pool:
		if p.u == u:
			return p
	return null

func _make() -> Pill:
	var ui := w.ui
	var p := Pill.new()
	p.box = PanelContainer.new()
	p.box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb: StyleBoxFlat = ui.sbox(Color(UI.PAPER, 0.93), 14, Color(UI.TEAK, 0.8), 1, 2)   # (paper, as the goods' pictures are drawn for)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.shadow_color = Color(0, 0, 0, 0.25)
	sb.shadow_size = 2
	p.box.add_theme_stylebox_override("panel", sb)
	var row := ui.hbox(1)
	p.box.add_child(row)
	for k in 3:
		var t := TextureRect.new()
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(t)
		p.pics.append(t)
	p.word = ui.lbl("", 13, UI.INK)
	row.add_child(p.word)
	p.box.visible = false
	layer.add_child(p.box)
	pool.append(p)
	return p

func _px() -> int:
	var s := w.root.get_viewport_rect().size
	return PX_TALL if s.x < s.y else PX

func _dress(p: Pill, t: Array) -> void:
	var pics: Array = t[1]
	var base := _px()
	for k in p.pics.size():
		var r := p.pics[k]
		var key := str(pics[k]) if k < pics.size() else ""
		r.visible = key != ""
		if key == "":
			continue
		if not pic_ok(key):   # (a good that has no picture yet: a load is a load)
			key = "box"
		var px := base - 8 if key == "right" or key == "plus" else (base - 4 if key == "walk" else (base + 4 if D.B.has(key) else base))
		r.texture = w.ui.tex_of(key, base + 4)
		r.custom_minimum_size = Vector2(px, px)
	p.word.add_theme_font_size_override("font_size", 13 if base == PX else 16)
	p.word.text = L.t(str(t[2])) if str(t[2]) != "" else ""
	p.word.visible = p.word.text != ""
	p.id = t[0]
	p.box.reset_size()

func _place(p: Pill, s: Vector2) -> void:   # over their head, inside the picture
	var at := w.rig.screen_of(p.u.node.position + Vector3(0, 1.08 if p.id == "defend" else 0.74, 0))   # (a fighter's strength is shown over their head: above that)
	p.box.reset_size()
	p.box.position = Vector2(clampf(at.x - p.box.size.x * 0.5, 2.0, s.x - p.box.size.x - 2.0), at.y - p.box.size.y)

func _centre_far(u: Agents.Unit) -> float:   # how far from the middle of the view
	return w.rig.screen_of(u.node.position).distance_to(w.root.get_viewport_rect().size * 0.5)

## Puts a pill over somebody for a while; false if there is no room for one (too many nearer the middle).
func put(u: Agents.Unit, t: Array, steady := false) -> bool:
	var p := _of(u)
	if p == null:
		var live := 0
		var far: Pill = null
		for q in pool:
			if q.u == null:
				p = q
			elif not q.steady:
				live += 1
				if far == null or _centre_far(q.u) > _centre_far(far.u):
					far = q
		if not steady and live >= cap():
			if far == null or _centre_far(u) >= _centre_far(far.u):
				return false
			p = far   # (somebody nearer the middle takes its place)
		elif p == null:
			p = _make()
	p.u = u
	p.steady = steady
	p.all = SHOW
	p.left = SHOW
	_dress(p, t)
	p.box.modulate.a = 0.0
	p.box.visible = true
	_place(p, w.root.get_viewport_rect().size)   # (at once: whoever is looked at next has to know where it is)
	if not steady:
		shown += 1
		seen.append([u.serial, t[0]])
		if seen.size() > 60:
			seen.pop_front()
	return true

func frame(dt: float) -> void:
	var s := w.root.get_viewport_rect().size
	for p in pool:
		if p.u == null:
			continue
		var u := p.u
		if not p.steady:
			p.left -= dt
		if p.left <= 0.0 or u.gone or not is_instance_valid(u.node) or not u.node.visible or (not p.steady and w.bubbles.has(u)) or g.court.minds(u):
			_free(p)
			continue
		_place(p, s)
		var a := 1.0 if p.steady else clampf(minf(p.left / 0.4, (p.all - p.left) / 0.15), 0.0, 1.0)
		p.box.modulate.a = 0.0 if p.steady and w.bubbles.has(u) else a   # (a speech bubble has the place)
	_t -= dt
	if _t > 0.0:
		return
	_t = LOOK * (2.0 if Prefs.low else 1.0)
	var on := allowed()
	layer.visible = Prefs.doing and w.talk_layer.visible
	for p in pool:   # (the view has gone up or moved it under a chip, or somebody near has begun to speak there)
		if p.u != null and not p.steady and (not on or _spoken_over(p) or w.ui.under_chips(Rect2(p.box.position, p.box.size))):
			_free(p)
	_look(on, s)
	_steady()

## The next few people in turn: has what they are at changed?
func _look(on: bool, s: Vector2) -> void:
	var a := w.a
	var lists: Array = [a.folk, a.guards, a.heroes]
	var total := a.folk.size() + a.guards.size() + a.heroes.size()
	if total == 0:
		return
	var now := Luck.ms() / 1000.0
	var fresh := 0
	var mine := _mine()
	var near := w.rig.zoom <= NEAR
	var live := 0
	for p in pool:
		live += int(p.u != null and not p.steady)
	for k in clampi(ceili(total * LOOK / ROUND), 4, 40):
		_next = (_next + 1) % total
		var i := _next
		var u: Agents.Unit = null
		for l: Array in lists:
			if i < l.size():
				u = l[i]
				break
			i -= l.size()
		var t := task(g, u)
		var id := str(t[0]) if not t.is_empty() else ""
		var same := not _ids.has(u.serial) or str(_ids[u.serial]) == id
		_ids[u.serial] = id
		if id == "":
			continue
		var told: Array = _told.get(u.serial, [])
		if same:   # nothing new; with the view near, what they are still at is told again now and then
			if on and near and fresh == 0 and now - _reminded >= PACE and live < maxi(cap() / 2, 1) and not mine.has(u) and _of(u) == null \
					and (told.is_empty() or now - float(told[1]) >= REMIND) and may(u, s) and put(u, t):
				fresh += 1
				live += 1
				again += 1
				_reminded = now
				_told[u.serial] = [id, now]
			continue
		begun += 1
		var no := ""
		if not on:
			no = "view"
		elif fresh >= NEW_AT_ONCE:
			no = "two at a look"
		elif mine.has(u):
			no = "steady"
		elif not told.is_empty() and (now - float(told[1]) < REST or (str(told[0]) == id and now - float(told[1]) < AGAIN)):
			no = "told lately"
		elif not may(u, s):
			no = "outside, speaking or at a scene"
		elif not put(u, t):
			no = "cap"
		if no != "":
			why[no] = int(why.get(no, 0)) + 1
			continue
		fresh += 1
		_told[u.serial] = [id, now]
	if _ids.size() > 800:
		_ids.clear()
	if _told.size() > 800:
		_told.clear()

## May a pill come up over this person now? Not over somebody who is speaking, who is outside the picture, near a
## funeral, in a house in mourning or among the graves, or where a scene is being played.
func may(u: Agents.Unit, s: Vector2) -> bool:
	if w.bubbles.has(u) or (Eyes.on and u.node.position.distance_squared_to(Eyes.at) > 36.0):
		return false
	var at := w.rig.screen_of(u.node.position + Vector3(0, 0.74, 0))
	if at.x < 20.0 or at.x > s.x - 20.0 or at.y < w.ui._top_bottom + 30.0 or at.y > s.y - 110.0:
		return false
	var room := APART * (float(_px()) / PX)
	var r := Rect2(at.x - room.x * 0.5, at.y - room.y, room.x, room.y)
	if _taken(r, u) or w.ui.under_chips(r):   # (one beside another says no more than one; under a chip of the game it cannot be read)
		return false
	return Says.hush(g, u) == "" and not _at_scene(u)

func _spoken_over(p: Pill) -> bool:
	var r := Rect2(p.box.position, p.box.size)
	for e: Array in w.bubbles.says:
		if Rect2((e[1] as Control).position, (e[1] as Control).size).intersects(r):
			return true
	return false

## Is there a pill or a speech bubble already in this part of the picture (somebody else's)?
func _taken(r: Rect2, but: Agents.Unit) -> bool:
	for p in pool:
		if p.u != null and p.u != but and Rect2(p.box.position, p.box.size).intersects(r):
			return true
	for e: Array in w.bubbles.says:
		if e[0] != but and Rect2((e[1] as Control).position, (e[1] as Control).size).grow(4.0).intersects(r):
			return true
	return false

## Is a scene being played close to them? (The stage, the feast's tables, a wedding: people are looking there.)
func _at_scene(u: Agents.Unit) -> bool:
	if g.fest == null:
		return false
	for a: Festival.Act in g.fest.acts:
		if a.over:
			continue
		var at := a.where()
		if Vector2(at.x, at.z).distance_to(u.pos) < SCENE:
			return true
	return false

func _mine() -> Array:   # whoever is selected, followed or walked as
	var out: Array = []
	if w.who != null and w.mode != "":
		out.append(w.who)
	if w.a.starred != null and not out.has(w.a.starred):
		out.append(w.a.starred)
	return out

## Whoever is selected, followed or walked as shows what they are at for as long as it lasts.
func _steady() -> void:
	var mine := _mine()
	var show := Prefs.doing and w.talk_layer.visible and _free_view()
	for p in pool:
		if p.u != null and p.steady and (not show or not mine.has(p.u)):
			_free(p)
	if not show:
		return
	for u: Agents.Unit in mine:
		if Eyes.on and u == w.who:   # (nothing stands over one's own head)
			if _of(u) != null:
				_free(_of(u))
			continue
		var me := u == w.who and w.mode == "walk"
		var t := Doing.mine(g, u, w.act if me else "", w._job if me else null)
		var p := _of(u)
		if t.is_empty():
			if p != null:
				_free(p)
			continue
		if p == null or p.id != str(t[0]) or not p.steady:
			put(u, t, true)

func _free_view() -> bool:   # the camera is not holding a moment (beside the people of a scene, or between the dark bars)
	var mo: Variant = w.main.get("moments")
	if mo != null and mo.eye != null and mo.eye.on:
		return false
	return w.ui._bars.is_empty() or w.ui._bars[0].size.y < 2.0
