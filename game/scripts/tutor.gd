class_name Tutor
extends RefCounted
## The first minutes: one short bubble at a time, pointing at what to touch next. It never blocks anything, goes on by itself when
## the thing is done (or after a while), and a tap on its cross puts an end to all of them. Shown once per device (Prefs.tutor).
## The task chip says what to do; these only say where.

const LONG := 40.0          # seconds a hint waits for the player before it gives up
const SHORT := 12.0         # ...for the ones that only point something out

var ui: UI
var g: Game
var on := false
var step := 0
var _t := 0.0               # seconds the present hint has been on screen
var _rest := 1.5            # a breath between two
var _key := ""
var _box: PanelContainer
var _ring: Control
var _at := Rect2()
var _spotted := false       # pointing into the kampung, not at a button
var _clock := 0.0

func _init(u: UI, test := false) -> void:
	ui = u
	g = u.g
	step = maxi(0, Prefs.tutor)
	on = Prefs.tutor >= 0 and g.quest <= 4 and not Game.SAVE_OFF and g.run == null
	for a in OS.get_cmdline_user_args():   # not for the automatic player, the test towns or pictures
		if a.begins_with("--bot") or a.begins_with("--demo") or a.begins_with("--shot") or a.begins_with("--play"):
			on = false
	if test:
		on = true

func stop() -> void:
	on = false
	_clear()
	Prefs.tutor = -1
	Prefs.save_all()

func _clear() -> void:
	if _box != null and is_instance_valid(_box):
		_box.queue_free()
	if _ring != null and is_instance_valid(_ring):
		_ring.queue_free()
	_box = null
	_ring = null
	_key = ""

func _next() -> void:
	step += 1
	_t = 0.0
	_rest = 1.2
	_clear()
	Prefs.tutor = step if step < 7 else -1
	Prefs.save_all()
	if step >= 7:
		on = false

# ---------- the steps ----------

## Is the present step behind us?
func _done() -> bool:
	match step:
		0: return g.count("sawah") > 0
		1: return g.quest > 0
		2: return g.count("rumah") > 1
		3: return ui.sheet_kind == "info" and ui.sel != null and ui.sel.slots > 0 and _key == "tut_crew" and _t > 6.0
		4: return g.count("jalan") > 0
		5: return ui.speed != 1
		6: return ui.main.walk != null and ui.main.walk.mode != ""
	return true

## What to point at now: [a control, a rectangle on the screen or null for nothing just now, the text's key].
func _hint() -> Array:
	var building := ui.sheet_kind == "build" and ui.sheet.visible
	match step:
		0, 2, 4:
			var id: String = {0: "sawah", 2: "rumah", 4: "jalan"}[step]
			if not ui.placing.is_empty():
				return [ui.place_ok, "tut_ok"] if step == 0 and ui.placing["id"] == id else []
			if building:
				for c in ui.sheet_body.find_children("*", "PanelContainer", true, false):
					if c.has_meta("build") and c.get_meta("build") == id:
						return [c, "tut_pick"]
				return [ui.food_tab, "tut_food"] if step == 0 and ui.food_tab != null else []
			if not ui.sheet.visible:
				return [ui.bar.get_child(0), {0: "tut_build", 2: "tut_house", 4: "tut_road"}[step]]
		1:
			if g.quest_ok and not ui.sheet.visible:
				return [ui.quest_box, "tut_claim"]
		3:
			if ui.sheet_kind == "info" and ui.sel != null and ui.sel.slots > 0 and ui.crew_row != null:
				return [ui.crew_row, "tut_crew"]
			if not ui.sheet.visible and ui.placing.is_empty():
				var b := g.find("sawah")
				if b != null:
					return [_spot(ui.rig.screen_of(b.center()), 46.0), "tut_work"]
		5:
			if not ui.sheet.visible:
				return [ui.speed_btn, "tut_speed"]
		6:
			if not ui.sheet.visible and ui.placing.is_empty():
				var mid := ui._vp * 0.5
				var best := Vector2.INF
				for u in g.agents.folk:
					if u.node.visible:
						var p := ui.rig.screen_of(Vector3(u.pos.x, 0.35, u.pos.y))
						if p.distance_to(mid) < best.distance_to(mid):
							best = p
				if best != Vector2.INF and Rect2(Vector2(40, 140), ui._vp - Vector2(80, 260)).has_point(best):
					return [_spot(best, 26.0), "tut_walk"]
	return []

func _spot(p: Vector2, r: float) -> Rect2:
	return Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0)

func tick(dt: float) -> void:
	if not on or ui.title != null or ui.hidden or not ui.main.playing or ui.card_open() or ui.rui.modal_open() or ui.pop_kind != "":   # (what it points at lies under a page: it waits)
		if _box != null:
			_clear()
		return
	_clock += dt
	if _done():
		_next()
		return
	_rest -= dt
	if _rest > 0.0:
		return
	var h := _hint()
	if h.is_empty() or h[0] == null or (h[0] is Control and not (is_instance_valid(h[0]) and (h[0] as Control).is_visible_in_tree())):
		_clear()
		return
	if h[1] != _key or _box == null or not is_instance_valid(_box):
		if h[1] != _key:
			_t = 0.0
		_clear()
		_show(h[1])
	_spotted = h[0] is Rect2
	_at = (h[0] as Control).get_global_rect() if h[0] is Control else h[0]
	_t += dt
	if _t > (LONG if step < 3 else SHORT) and not (step == 3 and _key == "tut_crew"):
		_next()
		return
	_lay()

func _show(key: String) -> void:
	_key = key
	_ring = Control.new()
	_ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.draw.connect(_draw)
	ui.bubble_layer.add_child(_ring)
	_box = PanelContainer.new()
	var sb := ui.sbox(Color(UI.JADE.darkened(0.3), 0.97), UI.R_BTN, UI.GOLD, 2, 0)
	sb.content_margin_left = 12.0
	_box.add_theme_stylebox_override("panel", sb)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hb := ui.hbox(4)
	_box.add_child(hb)
	var text := L.t(key)
	var w := minf(ui.text_w(text, 18) + 4.0, minf(300.0, ui._vp.x - 90.0))
	var l := ui.lbl(text, 18, UI.CREAM, true)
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
	ui.bubble_layer.add_child(_box)

func _lay() -> void:
	_box.reset_size()
	var sz := _box.size
	var x := clampf(_at.get_center().x - sz.x * 0.5, 8.0, ui._vp.x - sz.x - 8.0)
	var y := _at.position.y - sz.y - 18.0
	if y < 8.0 or _at.end.y < 160.0 or (_spotted and y < ui._top_bottom + 60.0):   # a spot in the kampung: clear of the task chip
		y = _at.end.y + 18.0
	_box.position = Vector2(x, y + sin(_clock * 3.0) * 2.0)
	_ring.queue_redraw()

## A pointer from the bubble to the thing, and a quiet ring round it.
func _draw() -> void:
	if _box == null or not is_instance_valid(_box):
		return
	var up := _box.position.y > _at.position.y
	var tip := Vector2(clampf(_at.get_center().x, _box.position.x + 18.0, _box.position.x + _box.size.x - 18.0), _at.end.y + 6.0 if up else _at.position.y - 6.0)
	var base := _box.position.y + 2.0 if up else _box.position.y + _box.size.y - 2.0
	_ring.draw_colored_polygon(PackedVector2Array([tip, Vector2(tip.x - 9.0, base), Vector2(tip.x + 9.0, base)]), UI.GOLD)
	var r := _at.grow(3.0 + 2.0 * sin(_clock * 4.0))
	var s := ui.sbox(Color(0, 0, 0, 0), UI.R_BTN + 2, Color(UI.GOLD, 0.7 + 0.3 * sin(_clock * 4.0)), 3, 0)
	s.draw_center = false
	_ring.draw_style_box(s, r)
