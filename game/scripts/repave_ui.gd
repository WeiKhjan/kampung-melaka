class_name RepaveUI
extends RefCounted
## What the player sees of rearranging the town (Repave): the part "Rearrange the town" at the head of the town
## planner's sheet, the sheet that asks before every road is taken up, the small chip that stays on screen while the
## roads are up, and the line that says "tap a building to move it" while buildings are being moved one after another.

var ui: UI
var g: Game
var chip: PanelContainer         # "Roads are up: 84 kept · Repave": a tap opens the planner
var band: PanelContainer         # "Tap a building to move it  [Done]"
var moving := false              # the player moves buildings, one tap each, until Done
var shown := {}                  # the plan on show on the land (Repave.plan()); {}: none
var _aim := false                # the view is still to be moved so that the plan on show is seen beside the sheet
var _aim_at := Rect2()          # ...where the sheet lay at the last look, and for how many looks it has lain there
var _aim_n := 0
var _chip_key := ""
var _band_lang := -1

func _init(u: UI) -> void:
	ui = u
	g = u.g
	chip = PanelContainer.new()
	chip.visible = false
	ui.hud.add_child(chip)
	ui.hud.move_child(chip, ui.quest_box.get_index())
	ui.tappable(chip, func() -> void:
		ui.main.sfx.play("tap")
		ui.open_planner())
	band = PanelContainer.new()
	band.visible = false
	ui.hud.add_child(band)
	ui.hud.move_child(band, ui.quest_box.get_index())

static func t(key: String, args: Array = []) -> String:
	return Repave.T.t(key, args)

# ---------- the chip and the band ----------

## Called with every look at the figures (UI._refresh) and whenever the screen is laid out anew.
func layout() -> void:
	var playing: bool = ui.playing_now() and (ui.main.get("walk") == null or ui.main.walk.mode == "")
	if moving and (ui.sheet.visible or not playing):
		moving = false   # (the player went on to something else)
	var free: bool = playing and ui.placing.is_empty()
	_band(free and moving)
	_chip(free and not moving and g.repave.up())
	if _aim:
		var sh := Rect2(ui.sheet.position, ui.sheet.size)
		if not ui.sheet.visible or shown.is_empty():
			_aim = false
		elif sh != _aim_at:
			_aim_at = sh   # (a sheet just opened takes some frames to find its size)
			_aim_n = 0
		elif _aim_n < 8:
			_aim_n += 1
		else:
			_aim = false
			_see(shown["tiles"])

## Where the two sit: at the left, just above the bottom bar on a phone held upright, beside it on a wide screen.
func _spot(size: Vector2) -> Vector2:
	var left: float = 8.0 + ui._side.x
	var bar_at: Vector2 = ui.bar.position
	if bar_at.x >= left + size.x + 10.0:
		return Vector2(left, ui._vp.y - size.y - 8.0 - ui._inset_b)
	return Vector2(left, bar_at.y - size.y - 6.0)

func _chip(on: bool) -> void:
	if not on:
		chip.visible = false
		return
	var key := "%d|%d" % [g.repave.kept(), L.lang]
	if key != _chip_key:
		_chip_key = key
		for c in chip.get_children():
			chip.remove_child(c)
			c.queue_free()
		chip.add_theme_stylebox_override("panel", ui.sbox(Color(UI.INK, 0.84), UI.R_BTN, UI.GOLD, 2, 7))
		chip.custom_minimum_size = Vector2(0, UI.TOUCH)
		var h := ui.hbox(6)
		chip.add_child(h)
		h.add_child(ui.icon("road", 24, true))
		h.add_child(ui.lbl(t("rp_chip", [g.repave.kept()]), 16, UI.CREAM))
		var go := PanelContainer.new()
		go.add_theme_stylebox_override("panel", ui.sbox(UI.JADE, UI.R_CHIP, UI.JADE.darkened(0.35), 1, 5))
		go.mouse_filter = Control.MOUSE_FILTER_IGNORE
		go.add_child(ui.lbl(t("rp_chip_go"), 16, UI.CREAM))
		h.add_child(go)
	chip.reset_size()
	chip.position = _spot(chip.size)
	# never over a sheet: the build menu and, on a phone, every sheet lie along the bottom
	chip.visible = not (ui.sheet.visible and Rect2(ui.sheet.position, ui.sheet.size).intersects(Rect2(chip.position, chip.size)))

func _band(on: bool) -> void:
	if not on:
		band.visible = false
		return
	if _band_lang != L.lang:
		_band_lang = L.lang
		for c in band.get_children():
			band.remove_child(c)
			c.queue_free()
		band.add_theme_stylebox_override("panel", ui.sbox(UI.PAPER, UI.R_BTN, UI.TEAK, 2, 6))
		var h := ui.hbox(8)
		band.add_child(h)
		h.add_child(ui.icon("move", 26))
		var l := ui.lbl(t("rp_move_hint"), 17, UI.INK)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(l)
		h.add_child(ui.btn(t("rp_move_done"), func() -> void:
			moving = false
			layout(), 2, 17))
	band.reset_size()
	band.position = _spot(band.size)
	band.visible = true

## From the sheet: the player moves buildings, one tap each, with the game's own move tool.
func start_moving() -> void:
	ui.close_sheet()
	moving = true
	layout()

## A building was tapped (main): while buildings are being moved it is picked up at once. True: it was.
func pick(b: Game.Bld) -> bool:
	if not moving or b == null or b.id == "istana" or b.node == null or g.works.is_site(b):
		return false
	ui.start_move(b)
	layout()
	return true

# ---------- the sheets ----------

## The part at the head of the planner's sheet.
func part(body: Container) -> void:
	var rp = g.repave
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", ui.sbox(Color("f3e2b8"), UI.R_BTN, Color(UI.MAROON, 0.75), 2, 8))
	body.add_child(p)
	var col := ui.vbox(UI.GAP)
	p.add_child(col)
	var head := ui.hbox(6)
	col.add_child(head)
	head.add_child(ui.icon("map", 24))
	head.add_child(ui.lbl(t("rp_title"), 20, UI.MAROON))
	if shown.is_empty():   # (with a plan on show the sheet is short: the land is what is looked at)
		col.add_child(ui.lbl(t("rp_intro"), 15, Color(UI.TEAK, 0.9), true))
	# the two big ones
	var two := ui.hbox(UI.GAP)
	col.add_child(two)
	var loose = rp.loose().size()
	var take := ui.ibtn("up", ask, 1, t("rp_take"), 24)
	take.disabled = loose == 0
	var pave := ui.ibtn("road", show_plan, 2, t("rp_repave"), 24)
	for b: Button in [take, pave]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = UI.TOUCH + 12.0
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", 17)
		two.add_child(b)
	# the plan on show
	if not shown.is_empty():
		var tiles: Array = shown["tiles"]
		var box := PanelContainer.new()
		box.add_theme_stylebox_override("panel", ui.sbox(Color("fff1c9"), UI.R_BTN, Color(UI.TEAK, 0.9), 2, 8))
		col.add_child(box)
		var pc := ui.vbox(4)
		box.add_child(pc)
		if tiles.is_empty():
			pc.add_child(ui.lbl(L.t("plan_nothing") if int(shown["all"]) == 0 else L.t("limit"), 16, Color("3d7a3a") if int(shown["all"]) == 0 else UI.RED, true))
		else:
			pc.add_child(ui.lbl(t("rp_sum", [tiles.size(), int(shown["free"]), tiles.size() - int(shown["free"])]), 16, UI.INK, true))
			pc.add_child(ui.lbl(t("rp_links", [int(shown["linked"]), int(shown["doors"])]), 15, Color(UI.TEAK, 0.9), true))
			if int(shown["cut"]) > 0:
				var apart := int(shown["apart"])
				if apart > 0:
					pc.add_child(ui.lbl(t("rp_apart", [apart]), 15, Color(UI.TEAK, 0.9), true))
				if int(shown["cut"]) > apart:
					pc.add_child(ui.lbl(L.t("plan_cut", [int(shown["cut"]) - apart]), 15, Color("b4532a"), true))
			if shown["short"]:
				pc.add_child(ui.lbl(L.t("plan_short", [int(shown["all"]), tiles.size()]), 15, Color("b4532a"), true))
			var left: Array = shown["left"]
			if left[1] + left[2] + left[3] > 0:
				pc.add_child(ui.lbl(t("rp_left", [left[1] + left[2] + left[3]]), 15, Color(UI.TEAK, 0.9), true))
			if int(shown["free"]) > 0 and (rp.stock[2] > 0 or rp.stock[3] > 0):
				pc.add_child(ui.lbl(t("rp_trunk"), 15, Color(UI.TEAK, 0.9), true))
			var rw := ui.hbox(UI.GAP)
			pc.add_child(rw)
			var cost: Dictionary = rp.cost_for(tiles.size())
			var paid := 0
			for r: String in cost:
				paid += int(cost[r])
			if paid > 0:
				var cr := ui.cost_row(cost, true, 19)
				cr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				rw.add_child(cr)
			else:
				var fr := ui.chip(UI.row("ok", t("rp_free"), "good"), 17, true)
				fr.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_BEGIN
				rw.add_child(fr)
			var go := ui.btn(t("rp_lay"), func() -> void:
				var why = rp.lay_plan(shown)
				if why != "":
					ui.toast(why, 1)
					return
				shown = {}
				ui.plan_list = []
				ui.plan_sel = ""
				ui.close_sheet(), 2, 18)
			go.custom_minimum_size = Vector2(UI.TOUCH * 2.0, UI.TOUCH)
			go.disabled = not g.afford(cost)
			rw.add_child(go)
	# what is kept, and what else can be done with it
	if rp.up():
		var st := ui.flow(6, 6)
		col.add_child(st)
		st.add_child(ui.chip(UI.row("box", "%s %d" % [t("rp_stock"), rp.kept()], "good"), 16, true))
		for lv in [3, 2, 1]:
			if rp.stock[lv] > 0:
				st.add_child(ui.chip({"icon": "jalan%d" % lv, "text": "×%d" % rp.stock[lv], "tone": "", "tip": ""}, 16, true))
	var acts := ui.flow(UI.GAP, UI.GAP)
	col.add_child(acts)
	if rp.up() and rp.can_put_back():
		var back := ui.ibtn("back", func() -> void:
			shown = {}
			ui._plan_preview([])
			if rp.put_back() > 0:
				ui.main.sfx.play("build")
			ui.plan_list = []
			ui.open_planner(), 1, t("rp_back"), 22)
		acts.add_child(back)
	acts.add_child(ui.ibtn("move", start_moving, 1, t("rp_move"), 22))
	if rp.up():
		var worth: Dictionary = rp.worth()
		var words := t("rp_return")
		for r: String in worth:
			words += "  +%d %s" % [int(worth[r]), L.t(r)]
		var armed: Array = [false, null]
		var ret := ui.ibtn("box", func() -> void:
			if not armed[0]:
				armed[0] = true
				(armed[1] as Button).text = L.t("sure")
				ui.set_glyph(armed[1], "check", 22)
				return
			shown = {}
			ui._plan_preview([])
			rp.give_back()
			ui.plan_list = []
			ui.open_planner(), 1, words, 22)
		armed[1] = ret
		acts.add_child(ret)
	for b in acts.get_children():
		(b as Button).add_theme_font_size_override("font_size", 16)
	if rp.up() and rp.can_put_back():
		col.add_child(ui.lbl(t("rp_back_tip"), 14, Color(UI.TEAK, 0.85), true))

## The planner works out the lanes for the town as it stands and draws them on the land.
func show_plan() -> void:
	shown = g.repave.plan()
	var tiles: Array = shown["tiles"]
	ui.plan_sel = ""
	ui._plan_preview(tiles)
	ui.open_planner(true)
	_aim = not tiles.is_empty()
	_aim_at = Rect2()

const PATH_PX := 16.0   # a path is at least this wide when a plan is shown whole: on a phone a large town runs over the edge rather than be too small to read

## The view goes out, and to the side, so that the whole plan lies in what the sheet leaves free of the screen.
func _see(tiles: Array) -> void:
	var vp := ui._vp
	var sh := Rect2(ui.sheet.position, ui.sheet.size)
	var free := Rect2(0, ui._top_bottom, vp.x, sh.position.y - ui._top_bottom)
	if sh.size.x < vp.x * 0.7:
		free = Rect2(0, ui._top_bottom, sh.position.x, vp.y - ui._top_bottom)
	free = free.grow(-10.0)
	if free.size.x < 60.0 or free.size.y < 60.0:
		return
	ui.rig.home()
	# the plan as it lies on the screen, in the land's own measure: across, and down (the camera looks from the corner)
	var tilt := CamRig.DIR.normalized().y
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for t: Vector2i in tiles:
		var p := Vector2(t.x - t.y, (t.x + t.y + 1.0) * tilt) * sqrt(0.5)
		lo = lo.min(p)
		hi = hi.max(p)
	lo -= Vector2.ONE
	hi += Vector2.ONE
	var per := maxf((hi.x - lo.x) / free.size.x, (hi.y - lo.y) / free.size.y)   # land to a pixel
	per = minf(per, sqrt(2.0) / PATH_PX)
	var tall := maxf(1.0, vp.y / maxf(1.0, vp.x))
	var zoom := clampf(per * vp.y / tall, CamRig.FAR, CamRig.ZOOM_MAX)
	per = zoom * tall / vp.y
	var at := (lo + hi) * 0.5 - (free.get_center() - vp * 0.5) * per
	var down := at.y / tilt
	var to := Vector3(down + at.x, 0, down - at.x) * sqrt(0.5)
	ui.rig.glide(to.clamp(Vector3(2, 0, 2), Vector3(Terrain.N - 2.0, 0, Terrain.N - 2.0)), zoom)   # (no farther than the view can go)

## Before every road is taken up: how many, what is kept, and that life goes on.
func ask() -> void:
	var rp = g.repave
	var n = rp.count_loose()
	var all = n[1] + n[2] + n[3]
	ui._open("repave_ask", t("rp_take"), "road")
	if all == 0:
		ui.sheet_body.add_child(ui.lbl(t("rp_none"), 18, UI.TEAK, true))
		return
	ui.sheet_body.add_child(ui.lbl(t("rp_ask", [all]), 20, UI.MAROON, true))
	var st := ui.flow(6, 6)
	ui.sheet_body.add_child(st)
	for lv in [3, 2, 1]:
		if n[lv] > 0:
			st.add_child(ui.chip({"icon": "jalan%d" % lv, "text": "%s ×%d" % [t("rp_lvl", [lv]), n[lv]], "tone": "", "tip": ""}, 17, true))
	ui.sheet_body.add_child(ui.lbl(t("rp_ask_keep"), 16, UI.INK, true))
	ui.sheet_body.add_child(ui.lbl(t("rp_ask_life"), 16, UI.INK, true))
	var under = g.count("jalan") - all
	if under > 0:
		ui.sheet_body.add_child(ui.lbl(t("rp_ask_gate", [under]), 15, Color(UI.TEAK, 0.9), true))
	var rw := ui.hbox(UI.GAP)
	ui.sheet_body.add_child(rw)
	var no := ui.ibtn("back", func() -> void: ui.open_planner(), 1, L.t("back"), 22)
	no.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rw.add_child(no)
	var yes := ui.ibtn("up", func() -> void:
		shown = {}
		ui.plan_list = []
		ui.close_sheet()
		var ist := g.find("istana")
		if ist != null:
			ui.rig.focus(ist.center())
		g.repave.take_up(), 2, t("rp_do"), 24)
	yes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rw.add_child(yes)
