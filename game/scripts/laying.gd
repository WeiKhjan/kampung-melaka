class_name Laying
extends RefCounted
## What a finger does on the land while something is in hand.
##
##   Clear Land       a tap marks a tree or takes its mark off; pressing on any tree and sliding marks every tree the finger
##                    passes (beginning on a marked one: takes the marks off, for the whole slide)
##   road, fence...   a tap lays one, a slide lays a line (D.paints)
##   a building       a press on the building itself takes hold of it and moves it about; a tap elsewhere puts it there (UI.place_tap)
##
## A slide that begins where nothing can be marked or laid moves the camera, as everywhere else; two fingers always move
## and zoom, and what the first of them had touched just before is taken back. Near the edge of the land in sight the
## view creeps along under the finger.
##
## Marking and laying have a bar of their own (make): what is in hand, one short live line, Undo for the last tap or
## slide, and "Done". Nothing there asks for a yes or a no. What was laid and is undone gives back exactly what was paid.
##
## The first time on this device such a tool is opened, a hand slides over the land once or twice and goes at the first
## touch (Prefs.told_trees, told_lay). The first guide (Tutor) shows the same slide, found here (path()).

const MOVED := 9.0           # pixels a finger may tremble and still tap (as CamRig has it)
const INSTANT := 450         # msec: a second finger that comes down so soon means a pinch, and what the first one did is taken back
const BRIEF := 36.0          # ...or while the first one has hardly moved, however long it took
const EDGE := 64.0           # so near the edge of the land in sight the view begins to creep
const CREEP := 230.0         # pixels a second at the very edge
const NOTE := 2.2            # seconds a word about what cannot be done stands in the line
const SHOWN := GuideHand.SLIDE * 2.0 - 0.5   # seconds the hand slides, the first time
const SIGNS := 90            # at most so many small axes are drawn over marked trees

enum { FREE, PRESSED, SLIDING, HOLD, DRAGGING, DEAD }

var ui: UI
var g: Game
var on := false              # a tool that marks or lays is in hand
var tool := false            # ...and it is the one that marks trees
var strokes: Array = []      # taps and slides since it was taken up: {"on": [tiles marked], "off": {tile: blows left}, "laid": [[building, paid]]}
var bar: Container           # the bar's own lines
var done_btn: Button
var undo_btn: Button
var _pic: TextureRect
var _name: Label
var _line: Label
var _price: HBoxContainer
var _price_key := ""
var _state := FREE
var _fingers := {}
var _from := Vector2.ZERO
var _at := Vector2.ZERO      # where the finger is now
var _far := 0.0              # how far it has gone
var _t0 := 0
var _tile := Vector2i(-1, -1)
var _erase := false
var _cur := {}               # the stroke being made
var _inside := false         # the finger has been clear of the edge since it came down
var _off := Vector2.ZERO     # a building held: from its corner to the finger, on the ground
var _stirred := false        # something was marked or laid since it was last shown
var _refused := false        # a word that it cannot be paid has been said in this stroke
var _pop_ms := -1000
var _note := ""
var _note_t := 0.0
var _look_t := 0.0
var _was := 0
var _new := {}               # tile -> when it was marked: its sign springs up
static var _sign: Glyphs.Shape
static var _sign_fine := 0.0

func _init(u: UI) -> void:
	ui = u
	g = u.g

# ---------- the bar ----------

## The lines of the bar for what is marked or laid (UI builds the rest of the placing bar).
func make(into: VBoxContainer) -> void:
	var row := ui.hbox(UI.GAP)
	bar = row if ui._wide else ui.vbox(8)
	bar.visible = false
	into.add_child(bar)
	if not ui._wide:
		bar.add_child(row)
	_pic = ui.icon("none", 52 if ui._wide else 68)
	row.add_child(_pic)
	var v := ui.vbox(0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(v)
	var head := ui.hbox(10)
	v.add_child(head)
	_name = ui.lbl("", 20 if ui._wide else 24, UI.MAROON)
	head.add_child(_name)
	_price = ui.hbox(4)
	head.add_child(_price)
	_line = ui.lbl("", 20 if ui._wide else 27, UI.INK, true)
	_line.custom_minimum_size = Vector2(clampf(ui.root.get_viewport_rect().size.x - 400.0, 230.0, 330.0) if ui._wide else 0.0, 0)
	v.add_child(_line)
	undo_btn = ui.ibtn("undo", undo, 1, L.t("undo"), 24 if ui._wide else 30)
	undo_btn.add_theme_font_size_override("font_size", 19 if ui._wide else 23)
	undo_btn.custom_minimum_size = Vector2(60, 58 if ui._wide else 68)
	undo_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(undo_btn)
	done_btn = ui.btn(L.t("done"), ui.cancel_place, 2, 26 if ui._wide else 32)
	done_btn.custom_minimum_size = Vector2(200, 58 if ui._wide else 82)   # (an upright phone draws all this at half the size)
	done_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(done_btn)

func begin() -> void:
	on = D.paints(ui.placing["id"]) and ui.placing["move"] == null
	tool = on and D.tool(ui.placing["id"])
	_reset()
	strokes.clear()
	_new.clear()
	_note_t = 0.0
	_lit = -1
	bar.visible = on
	ui.rig.two_move = on
	if not on:
		return
	bar.custom_minimum_size.x = 0.0 if ui._wide else minf(ui._vp.x - 40.0, 680.0)
	_pic.texture = ui.thumbs.get_now(str(ui.placing["id"]) + "1")
	_name.text = L.t("b_" + str(ui.placing["id"]))
	_price_key = "?"
	if tool:
		g.terrain.bold_marks(true)
	refresh()
	_greet()

## The tool is put away, whatever way: what is marked stays marked, what is laid stays laid.
func end() -> void:
	if not on:
		_reset()
		return
	_finish()
	_reset()
	_bye()
	on = false
	ui.rig.two_move = false
	if tool:
		tool = false
		g.settle_marks()
		g.terrain.bold_marks(false)
	strokes.clear()
	bar.visible = false

func _reset() -> void:
	_state = FREE
	_cur = {}
	_fingers.clear()

## Has the player marked or laid something since the tool was taken up?
func did() -> bool:
	return most() > 0

## ...how much of it in one go, at most.
func most() -> int:
	var n := 0
	for s: Dictionary in strokes + ([_cur] if not _cur.is_empty() else []):
		n = maxi(n, (s["on"] as Array).size() + (s["laid"] as Array).size())
	return n

func refresh() -> void:
	if not on:
		return
	undo_btn.disabled = strokes.is_empty()
	undo_btn.modulate.a = 0.0 if strokes.is_empty() else 1.0   # (there is something to undo, or there is no such button)
	var red := _note_t > 0.0
	if red:
		_line.text = _note
	elif tool:
		_line.text = L.t("mark_n", [g.marked.size()]) if not g.marked.is_empty() else L.t("mark_how")
	else:
		var n := 0
		for s: Dictionary in strokes:
			n += (s["laid"] as Array).size()
		_line.text = L.t("lay_n", [n]) if n > 0 else L.t("lay_how")
	_line.add_theme_color_override("font_color", UI.RED if red else UI.INK)
	var cost := {} if tool else g.price(ui.placing["id"])
	var key := str(cost) + str(ui.placing["id"])
	if key != _price_key:
		_price_key = key
		for c in _price.get_children():
			_price.remove_child(c)
			c.queue_free()
		for r: String in cost:
			_price.add_child(ui.icon(r, 24 if ui._wide else 30))
			_price.add_child(ui.lbl(str(int(cost[r])), 18 if ui._wide else 23, UI.INK))
		if cost.is_empty() and not tool:   # (paving is kept: the next path is laid out of it)
			_price.add_child(ui.lbl(Repave.T.t("rp_free"), 18 if ui._wide else 23, UI.JADE))

func _say(text: String) -> void:
	_note = text
	_note_t = NOTE
	refresh()

# ---------- fingers and the mouse ----------

## Every finger that comes down or goes up, also over the bar (UI._input).
func saw(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch and not ev.pressed:
		_fingers.erase(ev.index)
	if _hand != null and (ev is InputEventScreenTouch or ev is InputEventMouseButton) and ev.pressed:
		_bye()

## A touch or a movement on the land. True: it was for the thing in hand, and the camera is not to have it.
func input(ev: InputEvent) -> bool:
	if ui.placing.is_empty():
		_state = FREE
		return false
	if ev is InputEventScreenTouch:   # (the camera counts the fingers too)
		if ev.pressed:
			_fingers[ev.index] = true
			if _fingers.size() >= 2:
				_second()
		return false
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed:
			return _down(ev.position)
		if _state == FREE:
			return false
		_up(ev.position)
		return true
	if ev is InputEventMouseMotion and _state != FREE:
		_move(ev.position)
		return true
	return false

func _down(sp: Vector2) -> bool:
	_state = FREE
	_cur = {}
	if _fingers.size() >= 2:
		return false
	if not on:
		if not _on_ghost(sp):
			return false
		_state = HOLD
		var p := ui.rig.ground_at(sp)
		_off = Vector2(p.x - int(ui.placing["i"]), p.z - int(ui.placing["j"]))
	else:
		var t := pick(sp)
		if not takes(t):
			return false   # open ground, water, a house: the camera moves (and a tap comes back through tap())
		_state = PRESSED
		_tile = t
		_erase = tool and g.marked.has(t)
	_from = sp
	_at = sp
	_far = 0.0
	_t0 = Luck.ms()
	_inside = false
	_refused = false
	return true

func _move(sp: Vector2) -> void:
	_far = maxf(_far, sp.distance_to(_from))
	if _state == PRESSED and _far > MOVED:
		_state = SLIDING
		_cur = _fresh()
		_do(_tile)
		_stirred = true
	elif _state == HOLD and _far > MOVED:
		_state = DRAGGING
	if _state == SLIDING:
		_slide(sp)
	elif _state == DRAGGING:
		_drag(sp)
	_at = sp

func _up(sp: Vector2) -> void:
	var was := _state
	_state = FREE
	match was:
		PRESSED:
			tap(_from)
		SLIDING:
			_finish()
		HOLD:
			ui.place_tap(sp)

## A second finger: the player wants to look, not to mark.
func _second() -> void:
	if _state == SLIDING:
		if Luck.ms() - _t0 < INSTANT or _far < BRIEF:
			_take_back(_cur)
			_cur = {}
			refresh()
		else:
			_finish()
	if _state != FREE:
		_state = DEAD   # (until it is lifted)

## A tap: marks one, takes one mark off, or lays one.
func tap(sp: Vector2) -> void:
	at(pick(sp))

func at(t: Vector2i) -> void:
	_cur = _fresh()
	_refused = false
	_erase = tool and g.marked.has(t)
	if tool and not g.can_mark(t):
		_say(L.t("mark_no"))
	elif not tool and g.can_place(ui.placing["id"], t.x, t.y) != "":
		_say(L.t(g.can_place(ui.placing["id"], t.x, t.y)))
	else:
		_do(t)
	_finish()

## The tile meant: for the clearing tool the one whose tree is under the finger (a tall tree is pressed on its crown, which
## hangs over the tiles behind it), else the ground there.
func pick(sp: Vector2) -> Vector2i:
	if tool:
		var ray: Array = ui.rig.ray_at(sp)
		var t := g.terrain.tree_under(ray[0], ray[1], g.can_mark)
		if t.x >= 0:
			return t
	var p := ui.rig.ground_at(sp)
	return Vector2i(clampi(int(floor(p.x)), 0, Terrain.N - 1), clampi(int(floor(p.z)), 0, Terrain.N - 1))

## Does a slide that begins here mark or lay, or move the camera? (Felled ground looks open: there it is the camera's.)
func takes(t: Vector2i) -> bool:
	if tool:
		return g.marked.has(t) or (g.can_mark(t) and not g.terrain.is_cleared(t.x, t.y))
	return g.can_place(ui.placing["id"], t.x, t.y) == "" and g.can_build(ui.placing["id"]) == ""

# ---------- marking and laying ----------

func _fresh() -> Dictionary:
	return {"on": [], "off": {}, "laid": []}

## From where the finger was to where it is, without a gap however fast it went.
func _slide(sp: Vector2) -> void:
	var by := maxf(5.0, _tile_px() * 0.08) if tool else maxf(10.0, _tile_px() * 0.45)   # (of a crown behind others only a little may show)
	var n := clampi(int(ceil(_at.distance_to(sp) / by)), 1, 40 if tool else 14)
	for k in range(1, n + 1):
		var t := pick(_at.lerp(sp, float(k) / n))
		while t != _tile:
			var d := t - _tile
			if tool:
				_tile += Vector2i(signi(d.x), signi(d.y))
			elif absi(d.x) >= absi(d.y):   # (a road is laid edge to edge)
				_tile.x += signi(d.x)
			else:
				_tile.y += signi(d.y)
			_do(_tile)
	if _stirred:
		_stirred = false
		if tool:
			g._show_marks()
		refresh()

func _tile_px() -> float:
	return ui.rig.vp_size().y / maxf(ui.rig.cam.size, 0.1)

## Marks this tile, takes its mark off or lays one piece on it, and notes it in the stroke.
func _do(t: Vector2i) -> void:
	ui.placing["i"] = t.x
	ui.placing["j"] = t.y
	if tool:
		if _erase:
			var hp := int(g.tree_hp.get(t, -1))
			if g.unmark_land(t, true):
				_cur["off"][t] = hp
				_stirred = true
				_pop()
		elif g.mark_land(t, true):
			(_cur["on"] as Array).append(t)
			_new[t] = Luck.ms()
			_stirred = true
			_pop()
		return
	var id: String = ui.placing["id"]
	if g.can_place(id, t.x, t.y) != "":
		return
	var why := g.can_build(id)
	if why != "":
		if not _refused:
			_refused = true
			_say(why)
		return
	var had := g.res.duplicate()
	var kept = id == "jalan" and g.repave.from_stock(t)   # (paving taken up and kept: it costs nothing, and Undo puts it back there)
	if kept and not _cur.has("kept"):
		_cur["kept"] = g.repave.remember()
	var b := g.place(id, t.x, t.y, false, ui.placing["look"])
	var paid := {}
	for r: String in had:
		if float(g.res[r]) < float(had[r]):
			paid[r] = float(had[r]) - float(g.res[r])
	(_cur["laid"] as Array).append([b, paid, b.lvl if kept else 0])
	_stirred = true
	ui.main.feel.placed(b)

func _pop() -> void:
	if Luck.ms() - _pop_ms > 70:
		_pop_ms = Luck.ms()
		ui.main.sfx.play("pop")

## The finger is lifted: the stroke is one thing to undo.
func _finish() -> void:
	var s := _cur
	_cur = {}
	if s.is_empty() or (s["on"].is_empty() and s["off"].is_empty() and s["laid"].is_empty()):
		refresh()
		return
	strokes.append(s)
	if tool:
		g._show_marks()
		if not s["on"].is_empty() and not ui._mark_warned and g.marks_reach()[1] > 0:   # once a session: nobody could come for it
			ui._mark_warned = true
			ui.toast(L.t("mark_far" if g.count("balak") > 0 else "mark_camp"), 1)
	refresh()

func undo() -> void:
	if strokes.is_empty():
		return
	_take_back(strokes.pop_back())
	_note_t = 0.0
	refresh()

func _take_back(s: Dictionary) -> void:
	if s.is_empty():
		return
	for t: Vector2i in s["on"]:   # (what has been felled meanwhile stays meadow)
		g.unmark_land(t, true)
	for t: Vector2i in s["off"]:
		if g.mark_land(t, true) and int(s["off"][t]) > 0:
			g.tree_hp[t] = int(s["off"][t])
	g.take_back(s["laid"], s.get("kept", {}))
	if tool:
		g._show_marks()

# ---------- a building in hand ----------

## Is the building in hand under the finger: its plot, or its walls that rise above it on the screen?
func _on_ghost(sp: Vector2) -> bool:
	var sz := Game.size_of(ui.placing["id"], ui.placing["turn"])
	var r := Rect2(ui.placing["i"], ui.placing["j"], sz.x, sz.y).grow(0.35)
	var p := ui.rig.ground_at(sp)
	var up := ui.rig.dir() / ui.rig.dir().y
	for h: float in [0.0, 0.5, 1.0]:
		if r.has_point(Vector2(p.x + up.x * h, p.z + up.z * h)):
			return true
	return false

func _drag(sp: Vector2) -> void:
	var p := ui.rig.ground_at(sp)
	var sz := Game.size_of(ui.placing["id"], ui.placing["turn"])
	var i := clampi(int(round(p.x - _off.x)), 0, Terrain.N - sz.x)
	var j := clampi(int(round(p.z - _off.y)), 0, Terrain.N - sz.y)
	if i != int(ui.placing["i"]) or j != int(ui.placing["j"]):
		ui.placing["i"] = i
		ui.placing["j"] = j
		ui._update_ghost()

# ---------- every picture ----------

func tick() -> void:
	var now := Luck.ms()   # (the time on the wall: a finger marks while the kampung is paused, too)
	var dt := clampf((now - _was) * 0.001, 0.0, 0.1)
	_was = now
	if ui.placing.is_empty():
		return
	if _state == SLIDING or _state == DRAGGING:
		_creep(dt)
	if not on:
		return
	if _hand != null:
		_show(dt)
	if _note_t > 0.0:
		_note_t -= dt
		if _note_t <= 0.0:
			refresh()
	_look_t -= dt
	if _look_t <= 0.0:   # the woodcutters are at it meanwhile, and goods come in
		_look_t = 0.4
		refresh()

## The finger is near the edge of the land in sight: the view creeps along, and what comes under the finger is taken too.
func _creep(dt: float) -> void:
	var land := land()
	var push := Vector2(maxf(0.0, _at.x - land.end.x + EDGE) - maxf(0.0, land.position.x + EDGE - _at.x),
		maxf(0.0, _at.y - land.end.y + EDGE) - maxf(0.0, land.position.y + EDGE - _at.y)) / EDGE
	if push == Vector2.ZERO:
		_inside = true
		return
	if not _inside and _far < 60.0:   # (it began at the edge: not until it really moves)
		return
	ui.rig._pan(-push.limit_length(1.0) * CREEP * dt)
	ui.rig.refresh()
	if _state == SLIDING:
		_slide(_at)
	else:
		_drag(_at)

## The part of the screen where the land shows.
func land() -> Rect2:
	var top := ui._top_bottom
	var low := ui.place_bar.global_position.y
	if low < ui._vp.y * 0.5:   # (the bar has only just come: it finds its place with the next picture)
		low = ui._vp.y * 0.8
	return Rect2(0.0, top, ui._vp.x, maxf(low - top, 120.0))

## Small signs over the marked trees while the tool is in hand (UI's overlay): they tell at a glance, by night too.
func draw(on_: Control) -> void:
	if not tool:
		return
	if _sign == null or _sign_fine != Glyphs.fine():
		_sign_fine = Glyphs.fine()
		var p := Glyphs.Pen.new()
		p.d(0, 2, 15.0, Color(0.1, 0.06, 0.04, 0.45))
		p.d(0, 0, 15.0, Color("8a4a08"))
		p.d(0, 0, 13.0, Color("ffb43a"))
		p.l(-5, 8, 2.5, -5.5, Color("4a2f1c"), 3.0)
		p.f([-1.6, -4.4, 1.8, -8.4, 8.0, -4.8, 7.4, 1.4, 1.8, -0.8], Color("4a2f1c"))
		_sign = p.out
	var room := Rect2(Vector2.ZERO, ui._vp).grow(20.0)
	var now := Luck.ms()
	var n := 0
	for t: Vector2i in g.marked:
		var at_ := ui.rig.screen_of(g.terrain.crown_top(t)) + Vector2(0, 22.0)
		if not room.has_point(at_) or g.felling.is_falling(t) or _aside(t):
			continue
		n += 1
		if n > SIGNS:
			break
		var q := 1.0
		if _new.has(t):
			q = minf((now - int(_new[t])) / 260.0, 1.0)
			q = q + 0.45 * sin(q * PI)
			if now - int(_new[t]) > 400:
				_new.erase(t)
		q *= 1.0 if ui._wide else 1.45
		on_.draw_set_transform(at_, 0.0, Vector2(q, q))
		_sign.draw(on_.get_canvas_item(), Vector2.ZERO)
	on_.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## Undergrowth beside a marked tree goes without a sign of its own (it is tinted all the same): so many crowd each other.
func _aside(t: Vector2i) -> bool:
	if g.terrain.has_trunk(t.x, t.y):
		return false
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if g.marked.has(t + d) and g.terrain.has_trunk(t.x + d.x, t.y + d.y):
			return true
	return false

# ---------- the hand that shows it ----------

var _hand: GuideHand
var _hand_t := 0.0
var _way := {}
var _lit := -1

## The first time on this device: the hand slides over the land, if nobody else is showing it.
func _greet() -> void:
	if (Prefs.told_trees if tool else Prefs.told_lay) or ui.main == null:
		return
	if ui.main.arg("hint") == "" and not ui.tutor.allowed():   # (never in checks, pictures and runs unless asked for)
		return
	if ui.tutor.on and ui.tutor.name_now() == ("clear" if tool else "jalan"):
		return   # (the guide shows it itself)
	_hand = GuideHand.new()
	_hand.visible = false
	ui.bubble_layer.add_child(_hand)
	_hand_t = 0.0
	_way = {}

func _show(dt: float) -> void:
	_hand_t += dt
	if ui.rig._has_goal or ui.tutor.away():
		return
	if _way.is_empty() or not fits(_way):
		if not _way.is_empty() and _hand_t > 1.0:   # (the woodcutters have been there: shown enough)
			_bye()
			return
		_way = path(ui.rig.ground_at(land().get_center()))
		if _way.is_empty():
			if _hand_t > 6.0:   # (nothing in sight to show it on)
				_bye()
			return
		_hand.fresh()
		_hand_t = 0.0
		told()
	_hand.visible = true
	aim(_hand, _way)
	_hand.tick(dt)
	light(_hand, _way)
	if _hand_t > SHOWN:
		_bye()

func _bye() -> void:
	if _hand != null and is_instance_valid(_hand):
		_hand.queue_free()
		light(null, {})
	_hand = null

## This device has been shown it.
func told() -> void:
	if tool and not Prefs.told_trees:
		Prefs.told_trees = true
		Prefs.save_all()
	elif not tool and not Prefs.told_lay:
		Prefs.told_lay = true
		Prefs.save_all()

## The hand goes along this way.
func aim(hand: GuideHand, way: Dictionary) -> void:
	if hand.kind != "slide":
		hand.fresh()
	hand.kind = "slide"
	hand.at = way["at"]
	hand.to = way["to"]
	hand.box = Rect2()
	hand.tiles = way.get("ground", [])

## The trees it has passed light up, one after another (hand null: none). Only shown: nothing is marked.
func light(hand: GuideHand, way: Dictionary) -> void:
	var list: Array = []
	if hand != null and tool:
		var q := hand.along()
		for e: Array in way["tiles"]:
			if q >= float(e[0]):
				list.append(e[1])
	if list.size() != maxi(_lit, 0) or (hand == null and _lit > 0):
		_lit = list.size()
		g.terrain.show_lit(list)

## Has the view changed since this way was found?
func moved(way: Dictionary) -> bool:
	return ui.rig.target.distance_to(way["view"]) > 0.05 or absf(ui.rig.zoom - float(way["zoom"])) > 0.02 or way["vp"] != ui._vp or absf(ui.rig.stance() - float(way["spin"])) > 0.01

## Is the way still there: the view as it was, and nothing on it taken?
func fits(way: Dictionary) -> bool:
	if moved(way):
		return false
	for e: Array in way["tiles"]:
		if not takes(e[1]) or g.marked.has(e[1]):
			return false
	return true

## A way for the finger to slide, in sight, near `p`: over four or five trees (`reach`: the first of them one the
## woodcutters can get to from there), or along free ground. {"at", "to", "tiles": [[how far along, tile]], ...} or {}.
func path(p: Vector3, reach := -1.0) -> Dictionary:
	var room := land().grow(-EDGE - 6.0)   # (clear of where the view would creep)
	room.position.y += 40.0   # (the task and the words stand there)
	room.size.y -= 40.0
	var way := _over_trees(p, room, reach) if tool else _over_ground(p, room)
	if not way.is_empty():
		way["view"] = ui.rig.target
		way["zoom"] = ui.rig.zoom
		way["vp"] = ui._vp
		way["spin"] = ui.rig.stance()
	return way

func _over_trees(p: Vector3, room: Rect2, reach: float) -> Dictionary:
	var c := Vector2(p.x, p.z)
	var from: Array = []
	var r := 13
	for j in range(maxi(0, int(c.y) - r), mini(Terrain.N, int(c.y) + r)):
		for i in range(maxi(0, int(c.x) - r), mini(Terrain.N, int(c.x) + r)):
			var t := Vector2i(i, j)
			if not g.terrain.has_trunk(i, j) or not g.can_mark(t) or g.marked.has(t):
				continue
			var far := c.distance_to(Vector2(i + 0.5, j + 0.5))
			if reach > 0.0 and (far > reach or g.tree_stand(t, 0).x < 0):
				continue
			if room.has_point(ui.rig.screen_of(Vector3(i + 0.5, 1.1, j + 0.5))):
				from.append([far, t])
	from.sort()
	var long := minf(room.size.x * 0.62, _tile_px() * 6.5)
	var best := {}
	var most_ := 0
	for e: Array in from.slice(0, 5):
		var a := ui.rig.screen_of(Vector3(e[1].x + 0.5, 1.1, e[1].y + 0.5))
		for v: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0.9, -0.42), Vector2(-0.9, -0.42), Vector2(0.9, 0.42), Vector2(-0.9, 0.42)]:
			var b := a + v * long
			if not room.has_point(b):
				continue
			var tiles: Array = []
			var seen := {}
			var gap := 0
			for k in 10:
				var t := pick(a.lerp(b, k / 9.0))
				if not g.terrain.has_trunk(t.x, t.y) or not g.can_mark(t) or g.marked.has(t):
					gap += 1
					if k == 0:
						break
				elif not seen.has(t):
					seen[t] = true
					tiles.append([k / 9.0, t])
			if gap <= 1 and tiles.size() > most_:
				most_ = tiles.size()
				best = {"at": a, "to": b, "tiles": tiles}
			if most_ >= 4:
				return best
	return best if most_ >= 3 else {}

func _over_ground(p: Vector3, room: Rect2) -> Dictionary:
	var id: String = ui.placing["id"]
	var ci := int(p.x)
	var cj := int(p.z)
	var n := 5
	var best := {}
	var least := 1e9
	for j in range(maxi(0, cj - 11), mini(Terrain.N, cj + 12)):
		for i in range(maxi(0, ci - 11), mini(Terrain.N, ci + 12)):
			for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
				var last := Vector2i(i, j) + d * (n - 1)
				var a := ui.rig.screen_of(Vector3(i + 0.5, 0.05, j + 0.5))
				var b := ui.rig.screen_of(Vector3(last.x + 0.5, 0.05, last.y + 0.5))
				if not room.has_point(a) or not room.has_point(b):
					continue
				var far := Vector2(i + d.x * 2 + 0.5 - p.x, j + d.y * 2 + 0.5 - p.z).length()
				for o: Vector2i in [Vector2i(i, j) - d, last + d]:   # (rather on from a road that is there)
					if g.road_at(o) != null:
						far -= 2.5
				if far >= least:
					continue
				var free := true
				for k in n:
					free = free and g.can_place(id, i + d.x * k, j + d.y * k) == ""
				if not free:
					continue
				least = far
				if b.x < a.x:   # (from left to right)
					var x := a
					a = b
					b = x
				best = {"at": a, "to": b, "tiles": [], "ground": []}
				for k in n:
					var t := Vector2i(i, j) + d * k
					var mid := ui.rig.screen_of(Vector3(t.x + 0.5, 0.05, t.y + 0.5))
					var q := maxf(0.0, (mid.distance_to(a) / a.distance_to(b)) - 0.1)
					var cs := PackedVector2Array()
					for o: Vector2 in [Vector2(0.04, 0.04), Vector2(0.96, 0.04), Vector2(0.96, 0.96), Vector2(0.04, 0.96)]:
						cs.append(ui.rig.screen_of(Vector3(t.x + o.x, 0.05, t.y + o.y)))
					best["tiles"].append([q, t])
					best["ground"].append([q, cs])
	return best
