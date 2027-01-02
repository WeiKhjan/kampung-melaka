class_name Compass
extends Control
## A small compass at the right edge: its needle shows where the top of the usual view lies. A thumb on it turns the view
## (CamRig.spin) for as long as it stays down, wherever it goes on the screen: as if it took the land by the rim at that edge,
## down and to the left with the clock, up and to the right against it. One tap on it, and a turned view glides back by the
## shorter way; at the usual angle one tap is a calm quarter turn, and the next tap brings it back.
## Where there are fingers it is always there, smaller and fainter at the usual angle, and stands where the right thumb lies. For a
## mouse it is there only while the view is turned, under the chips of that edge. Beside an open sheet, never over anything else;
## with the interface hidden only while the view is turned.
## Also the one line, said once on a device, that the view can be turned at all.

const TIP := {
	"touch": ["拇指按住指南针滑一滑，画面就跟着转。点一下，转回原来的方向。", "Slide a thumb on the compass to turn the view. One tap turns it back.", "Luncurkan ibu jari pada kompas untuk memusing pandangan. Ketik sekali untuk kembali seperti biasa."],
	"mouse": ["按住鼠标中键拖动，或按 Q 和 E，画面就会转。点一下指南针，转回原来的方向。", "Drag with the middle button, or press Q and E, to turn the view. One click on the compass turns it back.", "Seret dengan butang tengah, atau tekan Q dan E, untuk memusing pandangan. Klik kompas untuk kembali seperti biasa."],
}
const LOOKS := 4             # so often the player has come nearer or gone farther by hand before it is said
const HALF := 170.0          # half a turn: so far goes the thumb (in points, CamRig.point)
const SLIP := 9.0            # ...and less than this is only a tremble: a tap stays a tap
const QUICK := 600           # (msec) a finger that rested on it for longer did not mean the quarter turn
const QUIET := 0.78          # so much of it is there at the usual angle...
const SMALL := 0.76          # ...and so large it is drawn (the thumb finds as much of it as ever)
const LARGE := 1.3           # held
const UP := 0.36             # the thumb lies so far up the screen...
const UP_MOST := 250.0       # ...but no farther than this from the lower edge (points)
const INSET := 14.0          # so far from the edge of the screen: there the phone has its own slide, the way back (points)
const NOBODY := -99
const MOUSE := -2

static var touch := DisplayServer.is_touchscreen_available()   # there are fingers (or there has been one)

var ui: UI
var held := NOBODY           # the finger that is on it, or MOUSE
var _a := 0.0                # how much of it is there
var _big := SMALL            # how large it is drawn
var _grip := 0.0             # how much of the arrows is there
var _looks := 0
var _from := Vector2.ZERO    # where the finger came down
var _at := Vector2.ZERO      # where it was last
var _since := 0
var _slid := false           # it has gone farther than a tremble
var _way := Vector2.ZERO     # the way it has been going lately (points)
var _across := false         # ...rather sideways than up or down
var _drawn := []

func _init(u: UI) -> void:
	ui = u
	name = "Compass"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_meta("tap", true)
	tooltip_text = L.t("tip_north")
	ui.rig.touched.connect(_looked)
	ui.rig.turned.connect(_known)

func _looked() -> void:
	_looks += 1
	if _looks < LOOKS or (Prefs.told_thumb if touch else Prefs.told_turn) or not ui.playing_now() or ui.hidden or ui.covered() or ui.main.walk.mode != "" or not ui.placing.is_empty() or (ui.tutor != null and ui.tutor.on) or ui.main.moments == null or not ui.main.moments.on:
		return
	_known(touch)
	ui.notes.news(TIP["touch" if touch else "mouse"][L.lang], 0)

## Whoever has turned it need not be told. (Two fingers have, but do not know yet that one thumb is enough: `thumb`.)
func _known(thumb := false) -> void:
	if not Prefs.told_turn or thumb and not Prefs.told_thumb:
		Prefs.told_turn = true
		Prefs.told_thumb = Prefs.told_thumb or thumb
		Prefs.save_all()

func _process(dt_: float) -> void:
	var dt := minf(dt_ / Engine.time_scale, 0.1) if Engine.time_scale > 0.0 else 0.016
	var can: bool = not Eyes.on and ui.playing_now() and not (ui.main.moments != null and ui.main.moments.touring) and not ui.main.walk.shy
	if held != NOBODY and not can:
		_let_go(false)
	var round_ := absf(CamRig.spin) > 0.02 or held != NOBODY
	var want := 0.0
	if can and (round_ or _at_rest()):
		want = 1.0 if round_ else QUIET
	if want <= 0.0 and _a <= 0.0 or ui.main.walk.shy:   # (nor on a photograph)
		visible = false
		return
	_a = move_toward(_a, want, dt * 4.0)
	var k := 1.0 - exp(-dt * 12.0)
	_big = lerpf(_big, LARGE if held != NOBODY else 1.0 if round_ else SMALL, k)
	_grip = lerpf(_grip, 1.0 if held != NOBODY else 0.0, k)
	if held == NOBODY:   # (under a thumb it stays where it is)
		place()
	modulate.a = _a * (0.6 if ui.hidden and held == NOBODY else 1.0)
	var now := [CamRig.spin, snappedf(_big, 0.005), snappedf(_grip, 0.02), size.x]
	if now != _drawn:
		_drawn = now
		queue_redraw()

## At the usual angle it is there for fingers, in the ordinary view. Not where nothing but the land is to be seen, beside a sheet or a
## talk, while something is played with one's own hands, or while a finger marks trees and draws paths.
func _at_rest() -> bool:
	var w = ui.main.walk
	return touch and not ui.hidden and not ui.sitting_down() and not ui.covered() and not ui.lay.on and not w.meet.on() and w.play == null

## So large that a thumb finds it on any screen: some 46 points, whatever the interface is scaled by.
func side() -> float:
	return clampf(46.0 * ui.rig.point(), 48.0, 104.0)

func place() -> void:
	var s := side()
	var p := ui.rig.point()
	size = Vector2(s, s)
	var x := ui._vp.x - 8.0 - ui._side.y - s
	var top := ui._top_bottom + 6.0
	var low := ui._vp.y - ui._inset_b - 6.0 - s
	var y := top
	var w = ui.main.walk
	var sheet := ui.sheet.get_global_rect() if ui.sheet.visible else Rect2()
	if touch:
		x = ui._vp.x - maxf(INSET * p, ui._side.y + 4.0 * p) - s
		y = clampf(ui._vp.y - minf(ui._vp.y * UP, UP_MOST * p) - s * 0.5, top, maxf(top, low))
	if sheet.has_area() and ui._wide and sheet.position.x > ui._vp.x * 0.4:
		x = minf(x, sheet.position.x - 8.0 - s)
	var over := _others()
	if sheet.has_area():
		over.append(sheet)
	# up from there to the first place that is free, or else down
	var to := _free_from(Vector2(x, y), s, over, -1.0, top, low) if touch else -1.0
	if to < 0.0:
		to = _free_from(Vector2(x, y), s, over, 1.0, top, low)
	position = Vector2(x, maxf(to, top))
	visible = to >= 0.0

## Whatever else stands on the screen: the chips, bars and cards of the game, and those of whoever is walked.
func _others() -> Array[Rect2]:
	var w = ui.main.walk
	var all: Array = [ui.watch_box, ui.danger.btn if ui.danger != null else null, w.card, w.err_box, w.find_box, w.acts, w.meet.box, w.play.get("box") if w.play != null else null, ui.notes.pill]
	for c in ui.hud.get_children():
		all.append(c)
		if c == ui.toasts:
			all.append_array(c.get_children())
	var out: Array[Rect2] = []
	for c: Variant in all:
		if is_instance_valid(c) and (c is PanelContainer or c is BoxContainer or c is GridContainer or c is ActRow or c is Button) and c != ui.toasts and c.is_visible_in_tree() and c.modulate.a > 0.05:
			out.append(c.get_global_rect())
	return out

## How high it can stand there, going up (-1) or down (1) past whatever is in the way; -1: nowhere.
func _free_from(at: Vector2, s: float, over: Array[Rect2], way: float, top: float, low: float) -> float:
	var y := at.y
	for turn in over.size() + 1:
		if y < top - 0.5 or y > low + 0.5:
			return -1.0
		var hit := Rect2()
		for r in over:
			if r.grow(5.0).intersects(Rect2(at.x, y, s, s)):
				hit = r
				break
		if not hit.has_area():
			return y
		y = hit.end.y + 6.0 if way > 0.0 else hit.position.y - 6.0 - s
	return -1.0

# ---------- the thumb ----------

## Before anything gets it: is there a finger, and is it for the compass? What only passes over it, a hand that drags the land or one
## of two that pinch, goes on to the land.
func _input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		touch = true
	var passing: bool = ev is InputEventScreenDrag and ev.index != held or ev is InputEventMouseMotion and ev.button_mask != 0 and held == NOBODY
	if passing:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	elif ev is InputEventScreenTouch or ev is InputEventMouse:
		mouse_filter = Control.MOUSE_FILTER_STOP

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		if ev.pressed:
			_hold(ev.index, global_position + ev.position)
		elif ev.index == held:
			_let_go(not ev.canceled)
	elif ev is InputEventScreenDrag:
		if ev.index == held:
			_slide(global_position + ev.position)
	elif ev.device == InputEvent.DEVICE_ID_EMULATION:   # (the same finger, told a second time as a mouse)
		pass
	elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed:
			_hold(MOUSE, global_position + ev.position)
		elif held == MOUSE:
			_let_go(true)
	elif ev is InputEventMouseMotion and held == MOUSE:
		_slide(global_position + ev.position)

func _hold(finger: int, at: Vector2) -> void:
	if held != NOBODY:   # (a second finger on it changes nothing)
		return
	held = finger
	ui.rig.by_rim = true
	_from = at
	_at = at
	_since = Luck.ms()
	_slid = false

func _slide(at: Vector2) -> void:
	var p := ui.rig.point()
	if not _slid:
		_way = (at - _from) / p
		if _way.length() < SLIP:
			return
		_slid = true   # (from here on, not from where it came down: nothing jumps)
		_across = absf(_way.x) > absf(_way.y)
		_at = _from + (at - _from).normalized() * SLIP * p
	var by := (at - _at) / p
	_at = at
	# sideways or up and down, whichever the thumb does: slantwise the one must not undo the other
	_way = _way * exp(-by.length() / 14.0) + by
	if absf(_way.y if _across else _way.x) > 1.5 * absf(_way.x if _across else _way.y):
		_across = not _across
	var go := -by.x if _across else by.y
	if go != 0.0:
		ui.rig.turn_by(go * PI / HALF)
		_known(held != MOUSE)

## Lifted. `tap`: if it never slid, it was a tap.
func _let_go(tap: bool) -> void:
	held = NOBODY
	ui.rig.by_rim = false
	if _slid:
		ui.rig._settle()
	elif tap and (CamRig.spin != 0.0 or Luck.ms() - _since < QUICK):
		ui.main.sfx.play("tap")
		if CamRig.spin != 0.0:
			ui.rig.home()
		else:
			ui.rig.quarter()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_EXIT_TREE] and held != NOBODY:   # (the finger is lifted where nobody hears it)
		_let_go(false)

# ---------- how it looks ----------

func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.5 - 4.0
	draw_set_transform(c, 0.0, Vector2(_big, _big))
	draw_circle(Vector2.ZERO, r, Color(UI.INK, 0.84), true, -1.0, true)
	draw_arc(Vector2.ZERO, r - 1.0, 0.0, TAU, 40, UI.GOLD, 2.4, true)
	draw_set_transform(c, CamRig.spin, Vector2(_big, _big))
	for k in 8:
		var v := Vector2.from_angle(TAU * k / 8.0)
		draw_line(v * r * 0.78, v * r * (0.86 if k % 2 else 0.9), Color(UI.CREAM, 0.55 if k % 2 else 0.9), 1.6, true)
	var l := r * 0.7
	var w := r * 0.24
	draw_colored_polygon(PackedVector2Array([Vector2(0, -l), Vector2(w, 0), Vector2(-w, 0)]), Color("d8503c"))
	draw_colored_polygon(PackedVector2Array([Vector2(0, l), Vector2(-w, 0), Vector2(w, 0)]), UI.CREAM)
	draw_circle(Vector2.ZERO, w * 0.42, UI.INK, true, -1.0, true)
	if _grip > 0.03:
		_arrows(c, r * _big + 11.0)

## Held: an arrow to either side, round the top of the dial, where the thumb does not hide it.
func _arrows(c: Vector2, r: float) -> void:
	var t := size.x / 84.0
	var long := 15.0 * t / r
	for side_: float in [-1.0, 1.0]:
		draw_set_transform(c, 0.0, Vector2(side_, 1.0))
		for e: Array in [[Color(UI.INK, 0.84 * _grip), 2.2 * t], [Color(UI.CREAM, _grip), 0.0]]:   # (a dark edge: it is read on any ground)
			var more: float = e[1]
			var tip := Vector2.from_angle(HEAD) * r
			var foot := Vector2.from_angle(HEAD - long)
			var way := (tip - foot * r).normalized()
			draw_arc(Vector2.ZERO, r, -1.3 - more / r, HEAD - long * 0.8, 20, e[0], 5.0 * t + more * 2.0, true)
			draw_colored_polygon(PackedVector2Array([tip + way * more * 1.8, foot * (r + 9.0 * t + more * 1.3) - way * more, foot * (r - 9.0 * t - more * 1.3) - way * more]), e[0])

const HEAD := -0.3           # (the angle at which their points are)
