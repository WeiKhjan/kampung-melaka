class_name Compass
extends Control
## A small compass at the right edge, there only while the view is turned (CamRig.spin): its needle shows where the top of
## the usual view lies. One tap, and the view glides back by the shorter way, and the compass goes. It stands under the
## chips of that edge and beside an open sheet; with the interface hidden it is there too, fainter.
## Also the one line, said once on a device, that the view can be turned at all.

const TIP := {
	"touch": ["两根手指一拧，画面就跟着转。点一下指南针，转回原来的方向。", "Twist two fingers to turn the view. One tap on the compass turns it back.", "Pusing dua jari untuk memusing pandangan. Ketik kompas untuk kembali seperti biasa."],
	"mouse": ["按住鼠标中键拖动，或按 Q 和 E，画面就会转。点一下指南针，转回原来的方向。", "Drag with the middle button, or press Q and E, to turn the view. One click on the compass turns it back.", "Seret dengan butang tengah, atau tekan Q dan E, untuk memusing pandangan. Klik kompas untuk kembali seperti biasa."],
}
const LOOKS := 4             # so often the player has come nearer or gone farther by hand before it is said

var ui: UI
var _a := 0.0                # how much of it is there
var _looks := 0

func _init(u: UI) -> void:
	ui = u
	name = "Compass"
	visible = false
	ui.tappable(self, func() -> void: ui.rig.home())
	ui.rig.touched.connect(_looked)
	ui.rig.turned.connect(_known)

func _looked() -> void:
	_looks += 1
	if _looks < LOOKS or Prefs.told_turn or not ui.playing_now() or ui.hidden or ui.covered() or ui.main.walk.mode != "" or not ui.placing.is_empty() or (ui.tutor != null and ui.tutor.on) or ui.main.moments == null or not ui.main.moments.on:
		return
	_known()
	ui.notes.news(TIP["touch" if DisplayServer.is_touchscreen_available() else "mouse"][L.lang], 0)

## Whoever has turned it need not be told.
func _known() -> void:
	if not Prefs.told_turn:
		Prefs.told_turn = true
		Prefs.save_all()

func _process(dt_: float) -> void:
	var dt := minf(dt_ / Engine.time_scale, 0.1) if Engine.time_scale > 0.0 else 0.016
	var on: bool = absf(CamRig.spin) > 0.02 and not Eyes.on and ui.playing_now() and not (ui.main.moments != null and ui.main.moments.touring)
	if not on and _a <= 0.0 or ui.main.walk.shy:   # (nor on a photograph)
		visible = false
		return
	_a = move_toward(_a, 1.0 if on else 0.0, dt * 4.0)
	place()
	queue_redraw()

## So large that a thumb finds it on any screen: 44 of its own points, whatever the interface is scaled by.
func side() -> float:
	var w := Vector2(DisplayServer.window_get_size()) / maxf(1.0, DisplayServer.screen_get_scale())
	if DisplayServer.get_name() == "headless":
		w = Vector2(ui.root.get_window().size)
	return clampf(46.0 * minf(ui._vp.x, ui._vp.y) / maxf(1.0, minf(w.x, w.y)), 48.0, 92.0)

func place() -> void:
	var s := side()
	size = Vector2(s, s)
	var x := ui._vp.x - 8.0 - ui._side.y - s
	var y := ui._top_bottom + 6.0
	var w = ui.main.walk
	var sheet := ui.sheet.get_global_rect() if ui.sheet.visible else Rect2()
	if sheet.has_area() and ui._wide and sheet.position.x > ui._vp.x * 0.4:
		x = sheet.position.x - 8.0 - s
	var over: Array[Control] = [ui.watch_box, ui.quest_box, ui.order_box, ui.me_box, ui.kui.chip, ui.fui.box, w.card, w.err_box, w.find_box]
	for turn in 2:
		for c in over:
			if c != null and is_instance_valid(c) and c.is_visible_in_tree() and c.get_global_rect().grow(5.0).intersects(Rect2(x, y, s, s)):
				y = c.get_global_rect().end.y + 6.0
	position = Vector2(x, y)
	var here := Rect2(position, size)
	var no := (sheet.has_area() and sheet.intersects(here)) or y + s > ui._vp.y - ui._inset_b
	for c: Control in [ui.bar, ui.place_bar, w.acts, w.meet.box]:
		no = no or (c != null and c.is_visible_in_tree() and c.get_global_rect().intersects(here))
	visible = not no
	modulate.a = _a * (0.6 if ui.hidden else 1.0)

func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.5 - 4.0
	draw_circle(c, r, Color(UI.INK, 0.84), true, -1.0, true)
	draw_arc(c, r - 1.0, 0.0, TAU, 40, UI.GOLD, 2.4, true)
	draw_set_transform(c, CamRig.spin, Vector2.ONE)
	for k in 8:
		var v := Vector2.from_angle(TAU * k / 8.0)
		draw_line(v * r * 0.78, v * r * (0.86 if k % 2 else 0.9), Color(UI.CREAM, 0.55 if k % 2 else 0.9), 1.6, true)
	var l := r * 0.7
	var w := r * 0.24
	draw_colored_polygon(PackedVector2Array([Vector2(0, -l), Vector2(w, 0), Vector2(-w, 0)]), Color("d8503c"))
	draw_colored_polygon(PackedVector2Array([Vector2(0, l), Vector2(-w, 0), Vector2(w, 0)]), UI.CREAM)
	draw_circle(Vector2.ZERO, w * 0.42, UI.INK, true, -1.0, true)
