class_name TurnNote
extends RefCounted
## A phone held upright shows a narrow piece of the kampung: a small card suggests turning it, with a little phone that turns.
## It lies at the foot of the title, or above the bottom bar in a calm moment of play; nothing waits for it. It goes when the
## phone is turned, when it is tapped away, or by itself, comes once per start and three times in all.
## In the app one button turns the picture there and then, even where the phone's own rotation is locked, and it stays so
## (Prefs.sideways, a tile in the settings). A browser has no such button: it says what to do if nothing turns.

const T := {
	"head": ["把手机横过来玩吧", "Try turning your phone sideways", "Cuba pusingkan telefon melintang"],
	"app": ["这样能看到更宽的甘榜。以后可以在设置里改回来。", "You see much more of the kampung that way. You can change it back in Settings.",
		"Lebih banyak kampung dapat dilihat. Boleh ditukar semula di Tetapan."],
	"web": ["这样能看到更宽的甘榜。画面没有跟着转的话，请关掉手机的旋转锁定。",
		"You see much more of the kampung that way. If the picture does not turn with it, switch off your phone's rotation lock.",
		"Lebih banyak kampung dapat dilihat. Jika gambar tidak ikut berpusing, matikan kunci putaran telefon."],
	"turn": ["帮我横过来", "Turn it for me", "Pusingkan"],
	"no": ["继续竖着", "Stay upright", "Kekal menegak"],
	"ok": ["知道了", "OK", "OK"],
	"tile": ["一直横着", "Always sideways", "Sentiasa melintang"],
}
const TIMES := 3             # so often in all
const PATIENCE := 16.0       # seconds it stays up in play
const SETTLE := 8.0          # not in the first seconds of play

static var web := OS.has_feature("web_android") or OS.has_feature("web_ios")   # (checks set it)
static var asked := -1       # the last thing the phone was told (checks)
static var _closed := false  # (these outlive the interface, which is made anew when the screen turns)
static var _up := false
static var _shown := 0.0
static var _played := 0.0

var ui: UI
var box: PanelContainer

static func t(key: String) -> String:
	return (T[key] as Array)[L.lang]

func _init(u: UI) -> void:
	ui = u

## The app on a phone or a tablet: it can turn its picture itself.
static func app() -> bool:
	return ScreenCare.handheld

## As the player wants it: sideways whichever way the phone is held, or as it is held.
static func apply() -> void:
	if not app():
		return
	asked = DisplayServer.SCREEN_SENSOR_LANDSCAPE if Prefs.sideways else DisplayServer.SCREEN_SENSOR
	if OS.has_feature("mobile"):
		DisplayServer.screen_set_orientation(asked)

static func set_sideways(on: bool) -> void:
	Prefs.sideways = on
	Prefs.save_all()
	apply()

## Upright beyond doubt: a folding phone lying open is nearly square, and gains nothing.
func upright() -> bool:
	return ui._vp.y > ui._vp.x * 1.2

func due() -> bool:
	if _closed or not (app() or web) or not upright() or Loading.busy or ui.news._card_up() or ui.home_note.up():   # (Loading: the home screen has its say first)
		return false
	if ui.title != null:
		return not ui.picking and not ui.cab_picking and not ui.listing and not (is_instance_valid(ui.news._title) and ui.news._title.visible)
	return _played >= SETTLE and ui.news.calm() and not (ui.news._box != null and ui.news._box.visible) and ui.code_note.box == null

func tick(real: float) -> void:
	if _closed and box == null:
		return
	if ui.main.playing:
		_played += real
	if _up and not upright():   # it has been turned
		done()
		return
	if not _up and Prefs.told_side >= TIMES:
		return
	var on := due()
	var home: Control = ui.title if ui.title != null else ui.hud
	if box != null and (not is_instance_valid(box) or box.is_queued_for_deletion() or box.get_parent() != home):
		_drop()
	if on and box == null:
		_make(home)
	if box == null:
		return
	box.visible = on
	if not on:
		return
	if not _up:
		_up = true
		Prefs.told_side += 1
		Prefs.save_all()
	box.custom_minimum_size = Vector2(minf(660.0, ui._vp.x - 24.0), 0)
	box.reset_size()
	var low := ui._vp.y - ui._inset_b - 14.0 if ui.title != null else ui.bar.position.y - 10.0
	box.position = Vector2((ui._vp.x - box.size.x) * 0.5, low - box.size.y)
	if ui.title == null:
		_shown += real
		if _shown > PATIENCE:
			done()

## Not again before the game is started the next time.
func done() -> void:
	_closed = true
	_up = false
	_drop()

func _drop() -> void:
	if box != null and is_instance_valid(box):
		box.visible = false
		box.queue_free()
	box = null

func turn() -> void:
	done()
	set_sideways(true)

func stay() -> void:
	Prefs.told_side = TIMES
	Prefs.save_all()
	done()

func _make(home: Control) -> void:
	box = PanelContainer.new()
	box.add_theme_stylebox_override("panel", ui.sbox(UI.PAPER, UI.R_PANEL, UI.GOLD.darkened(0.15), 3, 14))
	home.add_child(box)
	if home == ui.hud:
		ui.hud.move_child(box, ui.sheet.get_index())   # under the panels
	var v := ui.vbox(8)
	box.add_child(v)
	var h := ui.hbox(14)
	v.add_child(h)
	h.add_child(Turning.new())
	var words := ui.vbox(4)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(words)
	words.add_child(ui.lbl(t("head"), 27, UI.MAROON, true))
	words.add_child(ui.lbl(t("app" if app() else "web"), 21, UI.INK, true))
	var f := ui.flow(UI.GAP, 6)
	(f as FlowContainer).alignment = FlowContainer.ALIGNMENT_END
	v.add_child(f)
	var acts := [["turn", turn, 2], ["no", stay, 1]] if app() else [["ok", done, 2]]
	for e: Array in acts:
		var b: Button = ui.btn(t(e[0]), e[1], e[2], 22)
		b.custom_minimum_size = Vector2(150.0, UI.TOUCH + 14.0)
		b.set_meta("does", e[0])
		f.add_child(b)

## A phone that is turned, and how much more of the kampung it shows then.
class Turning extends Control:
	const SHORT := 46.0
	const LONG := 86.0
	const ROUND := 3.6   # seconds: upright, turning, sideways, back again
	var _t := 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(LONG + 10.0, LONG + 10.0)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(dt: float) -> void:
		_t = fposmod(_t + minf(dt / maxf(Engine.time_scale, 0.01), 0.1), ROUND)
		queue_redraw()

	func _draw() -> void:
		var k := smoothstep(0.5, 1.2, _t) * (1.0 - smoothstep(3.0, 3.6, _t))   # 0 upright .. 1 sideways
		var c := size * 0.5
		draw_set_transform(c, k * PI * 0.5)
		var frame := StyleBoxFlat.new()
		frame.bg_color = UI.INK
		frame.set_corner_radius_all(9)
		draw_style_box(frame, Rect2(-SHORT * 0.5, -LONG * 0.5, SHORT, LONG))
		draw_rect(Rect2(-SHORT * 0.5 + 4.0, -LONG * 0.5 + 8.0, SHORT - 8.0, LONG - 16.0), Color("a9d8e6"))
		draw_set_transform(c)
		# the picture stays upright, whichever way the phone is held
		for side in 2:
			var a := clampf(1.0 - k * 2.6, 0.0, 1.0) if side == 0 else clampf((k - 0.6) * 2.5, 0.0, 1.0)
			if a <= 0.0:
				continue
			var r := Rect2(-SHORT * 0.5 + 4.0, -LONG * 0.5 + 8.0, SHORT - 8.0, LONG - 16.0) if side == 0 else Rect2(-LONG * 0.5 + 8.0, -SHORT * 0.5 + 4.0, LONG - 16.0, SHORT - 8.0)
			var ground := r.end.y - (22.0 if side == 0 else 13.0)
			draw_rect(Rect2(r.position.x, ground, r.size.x, r.end.y - ground), Color(UI.JADE, a))
			for x: float in ([0.0] if side == 0 else [-23.0, 0.0, 23.0]):
				draw_rect(Rect2(x - 6.0, ground - 7.0, 12.0, 9.0), Color(Color("a8713f"), a))
				draw_colored_polygon(PackedVector2Array([Vector2(x - 10.0, ground - 6.0), Vector2(x, ground - 16.0), Vector2(x + 10.0, ground - 6.0)]), Color(UI.MAROON, a))
