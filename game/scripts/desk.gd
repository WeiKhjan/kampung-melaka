class_name Desk
extends RefCounted
## What only a computer needs (Windows, Mac, Linux, a Steam Deck): the whole screen on and off, with a tile in Settings,
## F11 or Alt+Enter, and a way to leave the game when no window frame is there to close. Phones and browsers have their own ways.

const T := {
	"full": ["全屏", "Full screen", "Skrin penuh"],
	"quit": ["保存并退出", "Save and quit", "Simpan dan keluar"],
}

static func here() -> bool:
	return OS.has_feature("pc") and not OS.has_feature("web")

## When the game starts: as the player left it. Checks and pictures keep the size they ask for.
static func start() -> void:
	if here() and Prefs.full and OS.get_cmdline_user_args().is_empty():
		_show(true)

static func toggle() -> void:
	Prefs.full = not Prefs.full
	Prefs.save_all()
	_show(Prefs.full)

static func _show(on: bool) -> void:
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_MAXIMIZED)

## F11, or Alt and Enter. True when it was one of them.
static func key(ev: InputEvent) -> bool:
	if not here() or not ev is InputEventKey or not ev.pressed or ev.echo:
		return false
	if ev.keycode != KEY_F11 and not (ev.alt_pressed and ev.keycode in [KEY_ENTER, KEY_KP_ENTER]):
		return false
	toggle()
	return true

static func tiles(ui: UI, grid: Container) -> void:
	if not here():
		return
	grid.add_child(ui._tile("eye", T["full"][L.lang], L.t("on") if Prefs.full else L.t("off"), 2 if Prefs.full else 1, func() -> void:
		toggle()
		ui.open_settings()))
	grid.add_child(ui._tile("back", T["quit"][L.lang], "", 1, func() -> void:
		ui.main._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)))   # (the same way as the window's own cross)
