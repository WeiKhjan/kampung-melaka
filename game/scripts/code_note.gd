class_name CodeNote
extends RefCounted
## Once, when a kampung is a few days old and is kept on this device only: a small card above the bottom bar asks whether
## the player would like a kampung code for it (Cloud). It comes in a calm moment like the note about a new version
## (UpdateNote, whose place it takes when that one is not there), goes away by itself, and never comes again on this device.
## Nothing is sent to the server unless the player presses the button.

const T := {
	"head": ["想把这座甘榜收好吗？", "Keep this kampung safe?", "Simpan kampung ini dengan selamat?"],
	"text": ["它现在只存在这台设备里。拿一个免费的甘榜码，它也会存到云端，换了或丢了设备都能找回来。",
		"For now it is only on this device. With a free code it is saved to the cloud too, and you can get it back if you change or lose the device.",
		"Buat masa ini ia hanya ada pada peranti ini. Dengan satu kod percuma, ia disimpan ke awan juga dan boleh didapatkan semula jika peranti bertukar atau hilang."],
	"no": ["先不用", "Not now", "Bukan sekarang"],
	"where": ["以后想要，到「设置 → 云存档」就有。", "It is always there under Settings → Cloud save.", "Ia sentiasa ada di Tetapan → Simpanan awan."],
}
const DAY := 3               # not before this day of the kampung: about half an hour of play
const SETTLE := 60.0         # nor in the first minute after the game was opened
const PATIENCE := 45.0       # seconds it stays up when nobody touches it

static var _played := 0.0    # (these two outlive the interface, which is made anew when the screen turns)
static var _shown := 0.0
static var posed := false    # (for pictures: a demo town, which is never saved, may be asked too)

var ui: UI
var box: PanelContainer

static func t(key: String) -> String:
	return (T[key] as Array)[L.lang]

func _init(u: UI) -> void:
	ui = u

## This kampung has no code and could have one, and the player was never asked.
func due() -> bool:
	var c: Cloud = ui.main.cloud
	return not Prefs.told_code and c != null and c.available() and c.code == "" and not c.busy and ui.title == null \
		and ui.g.day >= DAY and ui.g.run == null and (not Game.SAVE_OFF or posed)

func tick(real: float) -> void:
	if Prefs.told_code and box == null:
		return
	if ui.main.playing:
		_played += real
	var on = _played >= SETTLE and due() and ui.news.calm() and ui.turn_note.box == null and not ui.home_note.up() and not (ui.news._box != null and ui.news._box.visible)
	if on and box == null:
		_make()
	if box == null:
		return
	box.visible = on
	if on:
		var w := minf(600.0 if ui._vp.y > ui._vp.x else 460.0, ui._vp.x - 16.0)
		box.custom_minimum_size = Vector2(w, 0)
		box.reset_size()
		box.position = Vector2((ui._vp.x - w) * 0.5, ui.bar.position.y - box.size.y - 10.0)
		_shown += real
		if _shown > PATIENCE:
			done()

## Asked, once and for all.
func done() -> void:
	Prefs.told_code = true
	Prefs.save_all()
	if box != null:
		box.visible = false
		box.queue_free()
		box = null

func _make() -> void:
	box = PanelContainer.new()
	box.add_theme_stylebox_override("panel", ui.sbox(UI.PAPER, UI.R_PANEL, UI.GOLD.darkened(0.15), 3, 12))
	ui.hud.add_child(box)
	ui.hud.move_child(box, ui.sheet.get_index())   # under the panels
	var more := 3 if ui._vp.y > ui._vp.x else 0   # (upright the same letters come out smaller on a phone)
	var v := ui.vbox(6)
	box.add_child(v)
	var h := ui.hbox(UI.GAP)
	v.add_child(h)
	h.add_child(ui.icon("save", 28))
	h.add_child(ui.lbl(t("head"), 20 + more, UI.MAROON, true))
	v.add_child(ui.lbl(t("text"), 16 + more, UI.INK, true))
	var f := ui.flow(UI.GAP, 6)
	(f as FlowContainer).alignment = FlowContainer.ALIGNMENT_END
	v.add_child(f)
	for e: Array in [["yes", ui.ibtn("save", yes, 2, L.t("cloud_get"), 24)], ["no", ui.btn(t("no"), no, 1, 19)]]:
		var b: Button = e[1]
		b.add_theme_font_size_override("font_size", 19 + more)
		b.custom_minimum_size = Vector2(110.0, UI.TOUCH + 4.0 + more * 3.0)
		b.set_meta("does", e[0])
		f.add_child(b)

## The code at once, on the page where it can be copied and where it can be found again later.
func yes() -> void:
	done()
	ui.open_cloud("", true)

func no() -> void:
	done()
	ui.notes.answer(t("where"))
