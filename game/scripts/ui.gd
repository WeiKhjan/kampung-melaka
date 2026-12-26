class_name UI
extends CanvasLayer
## Everything on screen that is not the 3D world. Built in code so it reflows for portrait and landscape.

const INK := Color("3b2416")
const PAPER := Color("f7ead0")
const PAPER2 := Color("ecd9b0")
const TEAK := Color("6b4226")
const MAROON := Color("8c2b22")
const GOLD := Color("e6b33c")
const JADE := Color("2f7d5f")
const RED := Color("c63a2b")

var g: Game
var rig: CamRig
var thumbs: Thumbs
var main: Node

var root: Control
var top: PanelContainer
var chips := {}
var era_lbl: Label
var quest_box: PanelContainer
var quest_lbl: Label
var quest_prog: Label
var quest_btn: Button
var bar: HBoxContainer
var trade_btn: Button
var sheet: PanelContainer
var sheet_body: VBoxContainer
var sheet_kind := ""
var sheet_title: Label
var updaters: Array[Callable] = []
var sel: Game.Bld
var sel_lvl := 0
var build_cat := "basic"
var toasts: VBoxContainer
var floats: Control
var overlay: Control
var alert_frame: Panel
var title: Control
var place_bar: PanelContainer
var place_lbl: Label
var place_ok: Button
var placing := {}
var ghost: Node3D
var ghost_pivot: Node3D
var ghost_tile: MeshInstance3D
var _dirty := true
var _floaters: Array = []
var _reset_armed := false
var font: Font
var _alert := false
var _vp := Vector2.ZERO
var food_lbl: Label
var idle_box: PanelContainer
var _tick := 0.0
var _paint := 0                        # painting a road: 0 no, 1 pressed on the lit tile, 2 dragging
var _paint_from := Vector2.ZERO
var _paint_last := Vector2i(-99, -99)
var _paint_warned := false
var _fallback := {}

# ---------- small builders ----------

func sbox(bg: Color, radius := 14, border := Color(0, 0, 0, 0), bw := 0, pad := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_content_margin_all(pad)
	s.anti_aliasing = true
	return s

func lbl(text: String, size := 22, col := INK, wrap := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

func btn(text: String, cb: Callable, kind := 0, size := 22) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", size)
	var base: Color = [MAROON, TEAK, JADE, RED][kind]
	b.add_theme_stylebox_override("normal", sbox(base, 12, base.darkened(0.35), 2, 10))
	b.add_theme_stylebox_override("hover", sbox(base.lightened(0.08), 12, base.darkened(0.35), 2, 10))
	b.add_theme_stylebox_override("pressed", sbox(base.darkened(0.18), 12, base.darkened(0.45), 2, 10))
	b.add_theme_stylebox_override("disabled", sbox(Color(0.55, 0.5, 0.45), 12, Color(0.4, 0.36, 0.32), 2, 10))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, Color("fff3d6"))
	b.add_theme_color_override("font_disabled_color", Color(0.85, 0.82, 0.78))
	b.custom_minimum_size = Vector2(0, 48)
	b.pressed.connect(func() -> void:
		main.sfx.play("tap")
		cb.call())
	return b

func icon(key: String, px := 30) -> TextureRect:
	var t := TextureRect.new()
	t.texture = thumbs.get_tex(key)
	if t.texture == null:
		t.texture = _fallback_icon(key)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(px, px)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

## A plain stand-in for an icon the atlas does not have (tin, until its model is added to thumbs.gd).
func _fallback_icon(key: String) -> Texture2D:
	if _fallback.has(key):
		return _fallback[key]
	var n := 48
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	# (tin is grey; any other resource without a thumbnail gets the same slab in a colour derived from its name)
	var body := Color(0.63, 0.67, 0.73) if key == "timah" else Color.from_hsv(float(key.hash() % 360) / 360.0, 0.45, 0.78)
	# an ingot: a slab with slanted ends, lit top and dark rim
	for y in range(15, 37):
		var k := (y - 15) / 21.0
		var x0 := int(lerpf(13.0, 5.0, k))
		var x1 := int(lerpf(34.0, 42.0, k))
		for x in range(x0, x1 + 1):
			var c := body.lightened(0.3) if y < 22 else body
			if x == x0 or x == x1 or y == 15 or y == 36:
				c = body.darkened(0.45)
			img.set_pixel(x, y, c)
	for x in range(16, 26):
		img.set_pixel(x, 18, Color(1, 1, 1, 0.9))
	var tex := ImageTexture.create_from_image(img)
	_fallback[key] = tex
	return tex

func hbox(sep := 6) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return h

func vbox(sep := 6) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v

func num(v: float) -> String:
	var n := int(floor(v))
	if n >= 100000:
		return "%.0fk" % (n / 1000.0)
	if n >= 10000:
		return "%.1fk" % (n / 1000.0)
	return str(n)

## A row of resource amounts; turns red where the player is short.
func cost_row(cost: Dictionary, check := true, size := 19) -> HBoxContainer:
	var h := hbox(8)
	for k: String in cost:
		var c := hbox(2)
		c.add_child(icon(k, size + 7))
		var l := lbl(str(int(cost[k])), size)
		c.add_child(l)
		h.add_child(c)
		if check:
			var need := float(cost[k])
			updaters.append(func() -> void:
				if is_instance_valid(l):
					l.add_theme_color_override("font_color", INK if float(g.res.get(k, 0.0)) >= need else RED))
	return h

# ---------- construction ----------

func setup(game: Game, cam: CamRig, th: Thumbs, m: Node) -> void:
	g = game
	rig = cam
	thumbs = th
	main = m
	layer = 5
	if ResourceLoader.exists("res://assets/fonts/ui.ttf"):
		font = load("res://assets/fonts/ui.ttf")
	g.changed.connect(func() -> void: _dirty = true)
	g.toast.connect(toast)
	g.floater.connect(_on_floater)
	g.ship_changed.connect(func() -> void:
		_dirty = true
		if sheet_kind == "trade":
			open_trade())
	g.alert.connect(func(on: bool) -> void:
		_alert = on
		main.sfx.play("alarm" if on else "win"))
	g.sound.connect(func(n: String, at: Vector3) -> void:
		# only what happens on screen is heard
		if title == null and Rect2(Vector2.ZERO, _vp).has_point(rig.screen_of(at)):
			main.sfx.play(n))
	g.celebrate.connect(func() -> void:
		main.sfx.play("win")
		_popup(L.t("era5"), L.t("win")))
	rebuild()

## Game speed: 0 paused, 1 to 3 times. The whole world (clock, villagers, animation) follows Engine.time_scale;
## the automatic player and screenshots set their own speed and are left alone.
var speed := 1
var _last_speed := 1
var pause_btn: Button
var speed_btn: Button

func set_speed(n: int) -> void:
	speed = clampi(n, 0, 3)
	if speed > 0:
		_last_speed = speed
	if main == null or main.get("_bot") != true:
		Engine.time_scale = float(speed)
	if pause_btn:
		pause_btn.text = "▶" if speed == 0 else "II"
	if speed_btn:
		speed_btn.text = "%d×" % _last_speed
		speed_btn.modulate = Color(1, 1, 1, 0.55) if speed == 0 else Color.WHITE

func rebuild() -> void:
	if root:
		root.queue_free()
	updaters.clear()
	chips.clear()
	sheet_kind = ""
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var th := Theme.new()
	if font:
		th.default_font = font
	th.default_font_size = 22
	root.theme = th
	add_child(root)

	overlay = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.draw.connect(_draw_overlay)
	root.add_child(overlay)
	floats = Control.new()
	floats.set_anchors_preset(Control.PRESET_FULL_RECT)
	floats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(floats)
	_floaters.clear()

	alert_frame = Panel.new()
	alert_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	alert_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var af := sbox(Color(0, 0, 0, 0), 0, Color(0.9, 0.15, 0.1, 0.8), 10, 0)
	alert_frame.add_theme_stylebox_override("panel", af)
	alert_frame.visible = false
	root.add_child(alert_frame)

	# top bar
	top = PanelContainer.new()
	top.add_theme_stylebox_override("panel", sbox(Color(PAPER, 0.94), 16, TEAK, 3, 8))
	root.add_child(top)
	var tv := vbox(2)
	top.add_child(tv)
	var trow := hbox(6)
	tv.add_child(trow)
	era_lbl = lbl("", 20, MAROON)
	era_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	trow.add_child(era_lbl)
	food_lbl = lbl("", 18, JADE)
	trow.add_child(food_lbl)
	pause_btn = btn("II", func() -> void: set_speed(0 if speed > 0 else maxi(1, _last_speed)), 1, 20)
	pause_btn.custom_minimum_size = Vector2(44, 40)
	trow.add_child(pause_btn)
	speed_btn = btn("1×", func() -> void: set_speed(maxi(1, _last_speed) % 3 + 1), 1, 20)
	speed_btn.custom_minimum_size = Vector2(52, 40)
	trow.add_child(speed_btn)
	set_speed(speed)
	var gear := btn("☰", open_settings, 1, 22)
	gear.custom_minimum_size = Vector2(46, 40)
	trow.add_child(gear)
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 12)
	flow.add_theme_constant_override("v_separation", 2)
	flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tv.add_child(flow)
	for k: String in ["pop"] + D.RES + ["seri"]:   # every resource in data.gd gets a chip
		var c := hbox(3)
		c.add_child(icon(k, 32))
		var l := lbl("0", 21)
		l.custom_minimum_size = Vector2(58 if k != "pop" else 60, 0)
		c.add_child(l)
		flow.add_child(c)
		chips[k] = l
		if k == "pop":
			# villagers with no job, right beside the head count: "3 idle"
			idle_box = PanelContainer.new()
			idle_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
			idle_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var il := lbl("", 17, Color("fff6e0"))
			idle_box.add_child(il)
			c.add_child(idle_box)
			chips["idle"] = il

	# quest tracker
	quest_box = PanelContainer.new()
	quest_box.add_theme_stylebox_override("panel", sbox(Color(INK, 0.82), 14, GOLD, 2, 10))
	root.add_child(quest_box)
	var qh := hbox(10)
	quest_box.add_child(qh)
	var qv := vbox(0)
	qv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	qh.add_child(qv)
	quest_prog = lbl("", 16, GOLD)
	qv.add_child(quest_prog)
	quest_lbl = lbl("", 20, Color("fff3d6"), true)
	qv.add_child(quest_lbl)
	quest_btn = btn(L.t("claim"), func() -> void:
		g.claim_quest()
		main.sfx.play("coin"), 2, 20)
	quest_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	qh.add_child(quest_btn)

	# toasts
	toasts = vbox(6)
	toasts.alignment = BoxContainer.ALIGNMENT_BEGIN
	root.add_child(toasts)

	# bottom bar
	bar = hbox(12)
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(bar)
	for e: Array in [["build", open_build, 0], ["heroes", open_heroes, 1], ["trade", open_trade, 1]]:
		var b := btn(L.t(e[0]), e[1], e[2], 26)
		b.custom_minimum_size = Vector2(150, 64)
		bar.add_child(b)
		if e[0] == "trade":
			trade_btn = b

	# sheet
	sheet = PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", sbox(PAPER, 18, TEAK, 4, 14))
	sheet.visible = false
	root.add_child(sheet)
	var sv := vbox(8)
	sheet.add_child(sv)
	var head := hbox(8)
	sv.add_child(head)
	sheet_title = lbl("", 26, MAROON)
	sheet_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sheet_title)
	var x := btn("×", close_sheet, 1, 22)
	x.custom_minimum_size = Vector2(48, 44)
	head.add_child(x)
	sheet_body = vbox(8)
	sv.add_child(sheet_body)

	# placement bar
	place_bar = PanelContainer.new()
	place_bar.add_theme_stylebox_override("panel", sbox(PAPER, 18, TEAK, 4, 12))
	place_bar.visible = false
	root.add_child(place_bar)
	var pv := vbox(8)
	place_bar.add_child(pv)
	place_lbl = lbl("", 20, INK, true)
	place_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pv.add_child(place_lbl)
	var ph := hbox(12)
	ph.alignment = BoxContainer.ALIGNMENT_CENTER
	pv.add_child(ph)
	var pc := btn(L.t("cancel"), cancel_place, 1, 24)
	pc.custom_minimum_size = Vector2(150, 56)
	ph.add_child(pc)
	place_ok = btn(L.t("confirm"), confirm_place, 2, 24)
	place_ok.custom_minimum_size = Vector2(190, 56)
	ph.add_child(place_ok)

	_vp = Vector2.ZERO
	_dirty = true
	_layout()

func _layout() -> void:
	var s := root.get_viewport_rect().size
	_vp = s
	# keep clear of notches and rounded corners
	var inset_t := 0.0
	var inset_b := 0.0
	if OS.has_feature("mobile"):
		var safe := DisplayServer.get_display_safe_area()
		var win := DisplayServer.window_get_size()
		if win.y > 0 and safe.size.y > 0:
			var k := s.y / float(win.y)
			inset_t = maxf(0.0, safe.position.y * k)
			inset_b = maxf(0.0, (win.y - safe.end.y) * k)
	var m := 10.0
	var wide := s.x > s.y
	top.position = Vector2(m, m + inset_t)
	top.size = Vector2(s.x - m * 2, 0)
	top.reset_size()
	top.size.x = s.x - m * 2
	var qw := minf(430.0, s.x - m * 2)
	quest_box.custom_minimum_size = Vector2(qw, 0)
	quest_box.reset_size()
	quest_box.size.x = qw
	var ty := top.position.y + top.size.y + 8
	quest_box.position = Vector2(m, ty)
	toasts.size = Vector2(minf(520.0, s.x - 24), 0)
	toasts.position = Vector2((s.x - toasts.size.x) * 0.5 if wide else m + 2, ty + (0.0 if wide and s.x > 1100 else quest_box.size.y + 8))
	if wide and s.x > 1100:
		toasts.position.x = maxf(toasts.position.x, quest_box.position.x + qw + 12)
	bar.size = Vector2(s.x, 64)
	bar.position = Vector2(0, s.y - 64 - m - inset_b)
	var sw := minf(760.0, s.x - m * 2)
	for p: PanelContainer in [sheet, place_bar]:
		p.custom_minimum_size = Vector2(sw, 0)
		p.reset_size()
		p.size.x = sw
		p.position = Vector2((s.x - sw) * 0.5, s.y - p.size.y - m - inset_b)
	if title:
		title.size = s
		if picking and (s.x > s.y) != _pick_wide:
			_draw_sites()

func _process(dt: float) -> void:
	_layout()
	if _dirty:
		_dirty = false
		_refresh()
	var now_ms := Time.get_ticks_msec()
	if now_ms - _tick > 400.0:
		_tick = now_ms
		_dirty = true   # dusk, dawn and people on the move change what the panels say
	if sheet.visible or place_bar.visible:
		for p: PanelContainer in [sheet, place_bar]:
			if p.visible:
				p.reset_size()
				p.size.x = p.custom_minimum_size.x
				p.position.y = _vp.y - p.size.y - 10.0 - (_vp.y - 74.0 - bar.position.y)
	# floating numbers
	for f: Dictionary in _floaters.duplicate():
		f["t"] = float(f["t"]) + dt
		var t: float = f["t"]
		var n: Control = f["node"]
		if t > 1.5:
			n.queue_free()
			_floaters.erase(f)
			continue
		var p := rig.screen_of(f["pos"])
		n.position = p + Vector2(-n.size.x * 0.5, -30.0 - t * 46.0)
		n.modulate.a = clampf((1.5 - t) * 2.5, 0.0, 1.0)
	alert_frame.visible = _alert
	if _alert:
		alert_frame.modulate.a = 0.45 + 0.4 * sin(Time.get_ticks_msec() * 0.006)
	overlay.queue_redraw()
	if not placing.is_empty() and ghost:
		ghost.position.y = 0.06 + 0.04 * sin(Time.get_ticks_msec() * 0.005)

func _refresh() -> void:
	chips["pop"].text = "%d/%d" % [g.pop, g.pop_cap]
	chips["pop"].add_theme_color_override("font_color", RED if g.homeless > 0 else INK)
	chips["idle"].text = L.t("idle_n", [g.free_pop])
	var isb := sbox(JADE if g.free_pop > 0 else Color(0.6, 0.55, 0.48), 9, Color(0, 0, 0, 0), 0, 2)
	isb.content_margin_left = 7
	isb.content_margin_right = 7
	idle_box.add_theme_stylebox_override("panel", isb)
	var fd := g.food_days()
	if g.hungry:
		food_lbl.text = L.t("food_out")
	elif fd >= 99.0:
		food_lbl.text = L.t("food_ok")
	else:
		food_lbl.text = L.t("food_days", ["%.1f" % fd if fd < 9.95 else "9+"])
	food_lbl.add_theme_color_override("font_color", RED if (g.hungry or fd < 0.5) else (Color("a8700c") if fd < 1.5 else JADE))
	for k: String in D.RES:
		var l: Label = chips[k]
		l.text = num(g.res[k])
		l.add_theme_color_override("font_color", RED if (k != "emas" and float(g.res[k]) >= g.cap - 0.5) else INK)
	chips["seri"].text = str(g.seri)
	era_lbl.text = "%s · %s · %s%s" % [site_name(), L.t("era%d" % g.istana_lvl()), L.t("day", [g.day]), ("  ☂" if g.sky.raining else "")]
	if g.quest < D.QUESTS.size():
		var q: Array = D.QUESTS[g.quest]
		var p := g.quest_progress()
		quest_lbl.text = L.t(q[0])
		quest_prog.text = "%s %d/%d   ·   %d/%d" % [L.t("quest"), g.quest + 1, D.QUESTS.size(), p[0], p[1]]
		quest_btn.visible = g.quest_ok
	else:
		quest_lbl.text = L.t("all_done")
		quest_prog.text = "★"
		quest_btn.visible = false
	trade_btn.visible = g.find("pelabuhan") != null
	trade_btn.text = L.t("trade") + (" ●" if (not g.ship.is_empty() and g.ship.get("docked", false)) else "")
	if sheet_kind == "info" and sel != null:
		if not g.blds.has(sel):
			close_sheet()
		elif sel.lvl != sel_lvl:
			open_info(sel)
	for u in updaters:
		u.call()

# ---------- toasts, floaters, overlay ----------

func toast(text: String, kind := 0) -> void:
	if toasts.get_child_count() >= 4:
		toasts.get_child(0).queue_free()
	var p := PanelContainer.new()
	var col: Color = [Color(INK, 0.86), Color(RED, 0.92), Color(JADE, 0.92)][kind]
	p.add_theme_stylebox_override("panel", sbox(col, 12, Color(1, 1, 1, 0.25), 1, 8))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := lbl(text, 20, Color("fff6e0"), true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	toasts.add_child(p)
	if kind == 1:
		main.sfx.play("warn")
	elif kind == 2:
		main.sfx.play("good")
	var tw := p.create_tween()
	tw.tween_interval(3.6)
	tw.tween_property(p, "modulate:a", 0.0, 0.5)
	tw.tween_callback(p.queue_free)

func _on_floater(pos: Vector3, text: String, kind: String) -> void:
	if _floaters.size() > 24 or title != null:
		return
	var h := hbox(2)
	if kind != "hit" and kind != "zz":
		h.add_child(icon(kind, 30))
	var l := lbl(text, 24 if kind != "hit" else 20, Color("fff3c4") if kind != "hit" else Color("ff8a70"))
	if kind == "zz":
		l.add_theme_font_size_override("font_size", 19)
		l.add_theme_color_override("font_color", Color("cfe0ff"))
	l.add_theme_color_override("font_outline_color", Color(0.15, 0.08, 0.03))
	l.add_theme_constant_override("outline_size", 7)
	h.add_child(l)
	floats.add_child(h)
	_floaters.append({"node": h, "pos": pos, "t": 0.0})
	if kind != "hit" and kind != "zz":
		main.sfx.play("pop")

## Round marker over a work site: 0 nobody works here, 1 stock waiting for pickup, 2 a place is free and someone is idle.
func _badge(p: Vector2, kind: int) -> void:
	var col: Color = [RED, Color("c9861a"), JADE][kind]
	var r := 15.0 if kind < 2 else 11.0
	overlay.draw_circle(p + Vector2(0, 2), r + 2.0, Color(0.1, 0.06, 0.04, 0.45))
	overlay.draw_circle(p, r + 2.0, col)
	overlay.draw_circle(p, r, PAPER)
	match kind:
		0:   # a villager, struck out
			overlay.draw_circle(p + Vector2(0, -5), 4.0, col)
			overlay.draw_colored_polygon(PackedVector2Array([p + Vector2(-7, 9), p + Vector2(-5, 1), p + Vector2(5, 1), p + Vector2(7, 9)]), col)
			overlay.draw_line(p + Vector2(-9, 9), p + Vector2(9, -9), col.darkened(0.25), 3.0, true)
		1:   # a crate
			overlay.draw_rect(Rect2(p + Vector2(-8, -6), Vector2(16, 13)), col)
			overlay.draw_line(p + Vector2(-8, -1), p + Vector2(8, -1), PAPER, 2.0)
			overlay.draw_line(p + Vector2(0, -6), p + Vector2(0, 7), PAPER, 2.0)
		2:   # plus
			overlay.draw_rect(Rect2(p + Vector2(-6, -1.5), Vector2(12, 3)), col)
			overlay.draw_rect(Rect2(p + Vector2(-1.5, -6), Vector2(3, 12)), col)

func _draw_overlay() -> void:
	if title != null:
		return
	var ag := g.agents
	var now := Time.get_ticks_msec() * 0.001
	# work sites that need the player's attention
	for b in g.blds:
		if b.slots <= 0:
			continue
		var kind := -1
		if b.idle_reason == "no_worker" or b.idle_reason == "no_tree":
			kind = 0
		elif b.idle_reason == "stock_full" or b.idle_reason == "no_input":
			kind = 1   # (when it is the stores that are full, the red figures in the top bar already say so)
		elif g.free_pop > 0 and b.workers < b.slots:
			kind = 2
		if kind >= 0:
			var p := rig.screen_of(b.center() + Vector3(0, 1.25 if b.id != "sawah" else 0.7, 0))
			_badge(p + Vector2(0, -3.0 * absf(sin(now * 2.2 + b.uid))), kind)
	# tin deposits light up while a mine is being placed
	if not placing.is_empty() and placing["id"] == "lombong":
		for d: Vector2i in g.terrain.deposits:
			if g.ore_ok(d.x, d.y, placing["move"]):
				var c := rig.screen_of(Vector3(d.x + 1.0, 0.3, d.y + 1.0)) + Vector2(0, -22 - 4 * sin(now * 4.0))
				overlay.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -12), c + Vector2(10, 0), c + Vector2(0, 12), c + Vector2(-10, 0)]), Color(0.8, 0.86, 0.95))
				overlay.draw_polyline(PackedVector2Array([c + Vector2(0, -12), c + Vector2(10, 0), c + Vector2(0, 12), c + Vector2(-10, 0), c + Vector2(0, -12)]), Color(0.2, 0.25, 0.35), 2.0, true)
	for f in ag.foes:
		var p := rig.screen_of(Vector3(f.pos.x, 1.1, f.pos.y))
		_bar(p, f.hp / f.hp_max, Color(0.9, 0.2, 0.15))
		var q := p + Vector2(0, -26 - 5 * sin(now * 6.0))
		overlay.draw_colored_polygon(PackedVector2Array([q + Vector2(-13, -20), q + Vector2(13, -20), q + Vector2(0, 2)]), Color(0.95, 0.75, 0.1) if f.marked else Color(0.9, 0.18, 0.12))
		overlay.draw_polyline(PackedVector2Array([q + Vector2(-13, -20), q + Vector2(13, -20), q + Vector2(0, 2), q + Vector2(-13, -20)]), Color(0.2, 0.05, 0.02), 2.0, true)
	if not ag.foes.is_empty():
		for d in ag.guards:
			if d.hp < d.hp_max:
				_bar(rig.screen_of(Vector3(d.pos.x, 0.95, d.pos.y)), d.hp / d.hp_max, Color(0.3, 0.8, 0.4))
		for d in ag.heroes:
			if d.hp < d.hp_max:
				_bar(rig.screen_of(Vector3(d.pos.x, 0.95, d.pos.y)), d.hp / d.hp_max, Color(0.3, 0.8, 0.4))
	for a in ag.beasts:
		if a.marked and not a.dead:
			var p := rig.screen_of(Vector3(a.pos.x, 0.3, a.pos.y))
			overlay.draw_arc(p, 22.0 + 3.0 * sin(now * 5.0), 0, TAU, 24, Color(0.95, 0.3, 0.2), 3.0, true)
			_bar(p + Vector2(0, -30), a.hp / a.hp_max, Color(0.9, 0.5, 0.2))
	if ag.kancil:
		var p := rig.screen_of(Vector3(ag.kancil.pos.x, 0.9, ag.kancil.pos.y)) + Vector2(0, -8 * absf(sin(now * 4.0)))
		var pts := PackedVector2Array()
		for k in 10:
			var r := 15.0 if k % 2 == 0 else 6.5
			pts.append(p + Vector2(sin(k * TAU / 10.0), -cos(k * TAU / 10.0)) * r)
		overlay.draw_colored_polygon(pts, Color(1.0, 0.85, 0.25))
		pts.append(pts[0])
		overlay.draw_polyline(pts, Color(0.45, 0.25, 0.02), 2.0, true)
	if sel != null and sheet_kind == "info" and g.blds.has(sel):
		var c := [Vector3(sel.i, 0.02, sel.j), Vector3(sel.i + sel.w(), 0.02, sel.j), Vector3(sel.i + sel.w(), 0.02, sel.j + sel.d()), Vector3(sel.i, 0.02, sel.j + sel.d())]
		var pts := PackedVector2Array()
		for v: Vector3 in c:
			pts.append(rig.screen_of(v))
		pts.append(pts[0])
		overlay.draw_polyline(pts, Color(1.0, 0.9, 0.4, 0.7 + 0.3 * sin(now * 5.0)), 3.0, true)

func _bar(p: Vector2, f: float, col: Color) -> void:
	overlay.draw_rect(Rect2(p + Vector2(-22, -4), Vector2(44, 8)), Color(0.1, 0.06, 0.04, 0.85))
	overlay.draw_rect(Rect2(p + Vector2(-20, -2), Vector2(40 * clampf(f, 0.0, 1.0), 4)), col)

# ---------- sheets ----------

func _open(kind: String, title_text: String) -> void:
	cancel_place()
	for c in sheet_body.get_children():
		c.queue_free()
	updaters.clear()
	sheet_kind = kind
	sheet_title.text = title_text
	sheet.visible = true
	bar.visible = false
	_dirty = true

func close_sheet() -> void:
	sheet.visible = false
	sheet_kind = ""
	sel = null
	updaters.clear()
	bar.visible = placing.is_empty()
	_reset_armed = false

func open_build() -> void:
	_open("build", L.t("build"))
	var tabs := hbox(6)
	sheet_body.add_child(tabs)
	for cat: String in D.CATS:
		var b := btn(L.t("cat_" + cat), func() -> void:
			build_cat = cat
			open_build(), 0 if cat == build_cat else 1, 20)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 44)
		tabs.add_child(b)
	var sc := ScrollContainer.new()
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(0, 236)
	sheet_body.add_child(sc)
	var row := hbox(10)
	sc.add_child(row)
	for id: String in D.ORDER:
		var def: Dictionary = D.B[id]
		if def["cat"] != build_cat:
			continue
		var card := Button.new()
		card.focus_mode = Control.FOCUS_NONE
		card.custom_minimum_size = Vector2(168, 222)
		card.add_theme_stylebox_override("normal", sbox(PAPER2, 14, TEAK, 2, 6))
		card.add_theme_stylebox_override("hover", sbox(PAPER2.lightened(0.1), 14, TEAK, 2, 6))
		card.add_theme_stylebox_override("pressed", sbox(PAPER2.darkened(0.1), 14, MAROON, 3, 6))
		row.add_child(card)
		var v := vbox(2)
		v.set_anchors_preset(Control.PRESET_FULL_RECT)
		v.offset_left = 6
		v.offset_right = -6
		v.offset_top = 4
		v.offset_bottom = -4
		card.add_child(v)
		var th := icon(id + "1", 108)
		v.add_child(th)
		var nm := lbl(L.t("b_" + id), 19, INK)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.clip_text = true
		nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		v.add_child(nm)
		var cr := cost_row(D.cost(id, 0), true, 17)
		cr.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_child(cr)
		var sub := lbl("", 15, TEAK)
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub.clip_text = true
		v.add_child(sub)
		updaters.append(func() -> void:
			if not is_instance_valid(card):
				return
			var ist := g.istana_lvl()
			var locked := int(def.get("unlock", 1)) > ist
			var lim := D.limit(id, ist)
			if locked:
				sub.text = L.t("need_istana", [def["unlock"]])
			elif lim < 99:
				sub.text = "%d/%d" % [g.count(id), lim]
			else:
				sub.text = "×%d" % g.count(id)
			th.modulate = Color(0.35, 0.35, 0.4) if locked else Color.WHITE
			card.modulate = Color(1, 1, 1, 1.0 if g.can_build(id) == "" else 0.62))
		card.pressed.connect(func() -> void:
			var why := g.can_build(id)
			if why != "":
				toast(why, 1)
				return
			main.sfx.play("tap")
			start_place(id))

## Facts about a building at a level. With `b` they are its live figures; without, what a full crew would do.
func stat_lines(id: String, lvl: int, b: Game.Bld = null) -> String:
	var def: Dictionary = D.B[id]
	var out: PackedStringArray = []
	if def.has("pop"):
		out.append(L.t("s_pop", [def["pop"][lvl]]))
		if b != null:
			out.append(L.t("residents", [b.res, g.beds(b)]))
	if def.has("store"):
		out.append(L.t("s_store", [def["store"][lvl]]))
		out.append(L.t("s_drop"))
	if def.has("troops"):
		out.append(L.t("s_troops", [def["troops"][lvl]]))
	if def.has("seri") and int(def["seri"]) > 0:
		out.append(L.t("s_seri", [int(def["seri"]) * lvl]))
	var r := ""
	for k: String in def.get("out", {}):
		r = k
	if r != "":
		var n := D.slots(id, lvl)
		var ins := ""
		if def.has("in"):
			var parts: PackedStringArray = []
			for k: String in def["in"]:
				parts.append("%s %d" % [L.t(k), int(def["in"][k])])
			ins = "  (− " + ", ".join(parts) + ")"
		if b == null:
			if def.has("cycle"):
				var per := float(def["out"][r]) * 60.0 / float(def["cycle"]) * D.level_mult(lvl)
				out.append("%s: %s %d / %s%s" % [L.t("output"), L.t(r), int(round(per)), L.t("per_min"), ins])
			else:
				out.append(L.t("s_fell", [int(round(float(def["out"][r]) * D.per_worker(id, lvl))), int(D.CHOP_RANGE)]))
			out.append(L.t("w_slots", [n]))
		else:
			# what the crew makes while at work, and what of it reaches storage once the carrying is counted
			# (a lumber camp has no output of its own: its timber is whatever the cutters carry back)
			if def.has("cycle"):
				var line := "%s: %s %d / %s%s" % [L.t("output"), L.t(r), int(round(float(g.rate(b).get(r, 0.0)))), L.t("per_min"), ins]
				if g.phase() != "work" and b.workers > 0:
					line += "  · " + L.t("asleep" if g.phase() == "sleep" else "evening")
				out.append(line)
			var to := L.t("b_" + b.drop.id) if b.drop != null else "?"
			var arr := "%s: %s %d / %s  (%s → %s)" % [L.t("arrives"), L.t(r), int(round(g.arrives(b))), L.t("per_min"), L.t("trip", [int(round(b.trip))]), to]
			if not def.has("cycle") and g.phase() != "work" and b.workers > 0:
				arr += "  · " + L.t("asleep" if g.phase() == "sleep" else "evening")
			out.append(arr)
			if def.has("cycle"):
				out.append(L.t("stock", [int(g.stock_of(b)), int(round(g.stock_cap(b)))]))
			else:
				out.append(L.t("s_fell", [int(round(g.batch(b))), int(D.CHOP_RANGE)]))
			if b.del_avg >= 0.0 and b.workers > 0:
				out.append(L.t("day_avg", ["%.1f" % b.del_avg]))
	match id:
		"istana":
			out.append(L.t("s_tax", ["%.1f" % (g.tax_rate() if b != null else g.pop * 0.55 * (0.6 + 0.4 * lvl))]))
			out.append(L.t("era%d" % lvl))
			if b != null:
				out.append(L.t("s_drop"))
				if g.homeless > 0:
					out.append(L.t("homeless_n", [g.homeless]))
		"perigi": out.append(L.t("s_boost", [5 + 5 * lvl]))
		"menara": out.append(L.t("s_menara", [4 + lvl, 5 + 4 * lvl]))
		"pemburu":
			out.append(L.t("s_hunt", [b.workers if b != null else D.slots(id, lvl)]) + "  ×%.1f" % D.per_worker(id, lvl))
			if b != null and b.del_avg >= 0.0:
				out.append(L.t("day_avg", ["%.1f" % b.del_avg]))
			if b == null:
				out.append(L.t("w_slots", [D.slots(id, lvl)]))
		"pelabuhan": out.append(L.t("s_ship", [2 + lvl]))
		"jalan": out.append(L.t("s_road", ["%.1f" % float(D.ROAD_SPEED[lvl])]))
	return "\n".join(out)

## Why a work site is (or is not) producing, in one line: [text, colour].
func work_status(b: Game.Bld) -> Array:
	var amber := Color("a8700c")
	match b.idle_reason:
		"no_worker": return [L.t("w_zero"), RED]
		"no_tree": return [L.t("no_tree"), RED]
		"store_full": return [L.t("store_full_w"), RED]
		"stock_full": return [L.t("stock_full"), amber]
		"asleep": return [L.t("w_asleep"), TEAK]
		"evening": return [L.t("w_evening"), TEAK]
		"no_input":
			var parts: PackedStringArray = []
			for k: String in D.B[b.id]["in"]:
				parts.append(L.t(k))
			return [L.t("w_input", [", ".join(parts)]), RED]
	match b.hint:
		"hungry": return [L.t("w_hungry"), RED]
		"far": return [L.t("far"), amber]
		"no_road": return [L.t("no_road"), TEAK]
	return [L.t("w_working"), JADE]

## The worker row of a work site: who is deployed, big − and + buttons, and why it is or is not producing.
func _worker_row(b: Game.Bld) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sbox(PAPER2, 12, JADE.darkened(0.1), 2, 8))
	sheet_body.add_child(p)
	var v := vbox(2)
	p.add_child(v)
	var h := hbox(8)
	v.add_child(h)
	var pips := hbox(0)
	h.add_child(pips)
	var faces: Array[TextureRect] = []
	for k in b.slots:
		var f := icon("pop", 42)
		pips.add_child(f)
		faces.append(f)
	var cnt := lbl("", 24, INK)
	cnt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(cnt)
	var minus := btn("−", func() -> void: g.assign(b, -1), 1, 32)
	minus.custom_minimum_size = Vector2(68, 54)
	h.add_child(minus)
	var plus := btn("+", func() -> void:
		var why := g.assign(b, 1)
		if why != "":
			toast(why, 1), 2, 32)
	plus.custom_minimum_size = Vector2(68, 54)
	h.add_child(plus)
	var st := lbl("", 17, TEAK, true)
	v.add_child(st)
	updaters.append(func() -> void:
		if not is_instance_valid(st) or not g.blds.has(b):
			return
		for k in faces.size():
			faces[k].modulate = Color.WHITE if k < b.workers else Color(0.2, 0.16, 0.14, 0.3)
		cnt.text = "%s  %d / %d" % [L.t("workers"), b.workers, b.slots]
		minus.disabled = b.workers <= 0
		plus.disabled = b.workers >= b.slots or g.free_pop <= 0
		var ws := work_status(b)
		var txt: String = ws[0]
		if b.workers < b.slots and g.free_pop <= 0:
			txt += "\n" + L.t("w_none")
		st.text = txt
		st.add_theme_color_override("font_color", ws[1]))

func open_info(b: Game.Bld) -> void:
	_open("info", "%s  ·  %s" % [L.t("b_" + b.id), L.t("lv", [b.lvl])])
	sel = b
	sel_lvl = b.lvl
	var row := hbox(12)
	sheet_body.add_child(row)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", sbox(PAPER2, 12, TEAK, 2, 2))
	frame.add_child(icon("%s%d" % [b.id, b.lvl], 116))
	frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(frame)
	var v := vbox(4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(v)
	v.add_child(lbl(L.t("d_" + b.id), 18, TEAK, true))
	var st := lbl("", 19, INK, true)
	v.add_child(st)
	updaters.append(func() -> void:
		if is_instance_valid(st) and g.blds.has(b):
			st.text = stat_lines(b.id, b.lvl, b))
	if b.slots > 0:
		_worker_row(b)
	if b.id == "rumah" or b.id == "gudang":
		# houses: why nobody is moving in; granaries: no path leads here
		var hint := lbl("", 17, TEAK, true)
		sheet_body.add_child(hint)
		updaters.append(func() -> void:
			if not is_instance_valid(hint) or not g.blds.has(b):
				return
			var txt := ""
			if b.id == "gudang":
				txt = "" if b.road else L.t("no_road")
			elif g.homeless > 0:
				txt = L.t("homeless_n", [g.homeless])
			elif b.res < g.beds(b):
				txt = L.t("home_wait")
			hint.text = txt
			hint.visible = txt != ""
			hint.add_theme_color_override("font_color", RED if g.homeless > 0 and b.id == "rumah" else TEAK))
	if b.id == "jalan" and b.lvl < D.max_lvl("jalan"):
		var lv := b.lvl
		var all := btn("", func() -> void:
			if g.upgrade_roads(lv) > 0:
				main.sfx.play("build")
			else:
				toast(g.upgrade_reason(b), 1), 2, 20)
		sheet_body.add_child(all)
		updaters.append(func() -> void:
			if not is_instance_valid(all) or not g.blds.has(b):
				return
			var n := 0
			for o in g.blds:
				if o.id == "jalan" and o.lvl == lv:
					n += 1
			all.text = L.t("up_roads", [n, L.t("lv", [lv + 1])]))
	if b.id == "gelanggang":
		var tr := hbox(10)
		sheet_body.add_child(tr)
		tr.add_child(icon("troops", 44))
		var tl := lbl("", 20, INK)
		tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tr.add_child(tl)
		var tc := hbox(4)
		tr.add_child(tc)
		var tb := btn(L.t("train"), func() -> void:
			var why := g.train()
			if why != "":
				toast(why, 1)
			else:
				main.sfx.play("build"), 0, 20)
		tr.add_child(tb)
		var last := [-1]
		updaters.append(func() -> void:
			if not is_instance_valid(tl):
				return
			tl.text = "%s %d/%d%s" % [L.t("troops"), g.troops, g.troop_cap, ("  " + L.t("training")) if g.train_t >= 0.0 else ""]
			if last[0] != g.troops:
				last[0] = g.troops
				for c in tc.get_children():
					c.queue_free()
				var cr := cost_row(g.train_cost(), false, 17)
				tc.add_child(cr))
	if b.id == "pelabuhan":
		sheet_body.add_child(btn(L.t("trade"), open_trade, 2, 22))
	# upgrade
	var up := PanelContainer.new()
	up.add_theme_stylebox_override("panel", sbox(PAPER2, 12, GOLD.darkened(0.2), 2, 8))
	sheet_body.add_child(up)
	var uh := hbox(10)
	up.add_child(uh)
	if b.lvl < D.max_lvl(b.id):
		uh.add_child(icon("%s%d" % [b.id, b.lvl + 1], 84))
		var uv := vbox(2)
		uv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		uh.add_child(uv)
		uv.add_child(lbl("%s → %s" % [L.t("upgrade"), L.t("lv", [b.lvl + 1])], 20, MAROON))
		uv.add_child(lbl(stat_lines(b.id, b.lvl + 1), 16, TEAK, true))
		uv.add_child(cost_row(D.cost(b.id, b.lvl), true, 18))
		var why := lbl("", 16, RED, true)
		uv.add_child(why)
		var ub := btn(L.t("upgrade"), func() -> void:
			if g.upgrade(b):
				main.sfx.play("build")
				main.puff(b), 2, 22)
		ub.custom_minimum_size = Vector2(120, 60)
		ub.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		uh.add_child(ub)
		updaters.append(func() -> void:
			if not is_instance_valid(ub) or not g.blds.has(b):
				return
			var r := g.upgrade_reason(b)
			ub.disabled = r != ""
			why.text = r
			why.visible = r != "")
	else:
		var ml := lbl("★ " + L.t("max"), 20, MAROON)
		uh.add_child(ml)
	if b.id != "istana":
		var acts := hbox(10)
		sheet_body.add_child(acts)
		var mv := btn(L.t("move"), func() -> void: start_move(b), 1, 20)
		mv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		acts.add_child(mv)
		var armed := [false]
		var dm: Button
		dm = btn(L.t("demolish"), func() -> void:
			if not armed[0]:
				armed[0] = true
				dm.text = L.t("demolish") + " ?"
				return
			close_sheet()
			g.demolish(b), 3, 20)
		dm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		acts.add_child(dm)

func open_heroes() -> void:
	_open("heroes", L.t("heroes"))
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(0, minf(470.0, _vp.y * 0.52))
	sheet_body.add_child(sc)
	var list := vbox(8)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(list)
	for h: String in D.HERO_ORDER:
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", sbox(PAPER2, 12, TEAK, 2, 6))
		list.add_child(p)
		var row := hbox(10)
		p.add_child(row)
		var pic := icon("hero_" + h, 84)
		row.add_child(pic)
		var v := vbox(0)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(v)
		var nm := lbl("", 21, MAROON)
		v.add_child(nm)
		v.add_child(lbl(L.t("ht_" + h), 16, TEAK))
		var bl := lbl("", 18, INK, true)
		v.add_child(bl)
		var right := vbox(2)
		right.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(right)
		var cbox := hbox(0)
		cbox.alignment = BoxContainer.ALIGNMENT_CENTER
		right.add_child(cbox)
		var ub := btn(L.t("lvl_up"), func() -> void:
			if g.hero_up(h):
				main.sfx.play("good")
			else:
				toast(L.t("not_enough"), 1), 2, 19)
		ub.custom_minimum_size = Vector2(118, 46)
		right.add_child(ub)
		var last := [-1]
		updaters.append(func() -> void:
			if not is_instance_valid(nm):
				return
			var lv := g.hero_lvl(h)
			var per := int(D.HEROES[h]["per"])
			nm.text = L.t("h_" + h) + ("   " + L.t("lv", [lv]) if lv > 0 else "")
			pic.modulate = Color.WHITE if lv > 0 else Color(0.2, 0.2, 0.25, 0.8)
			bl.text = L.t("hb_" + h, [lv * per]) if lv > 0 else L.t("hu_" + h)
			ub.visible = lv > 0 and lv < D.HERO_MAX
			if lv > 0:
				ub.disabled = not g.afford(D.hero_cost(lv))
			if last[0] != lv:
				last[0] = lv
				for c in cbox.get_children():
					c.queue_free()
				if lv > 0 and lv < D.HERO_MAX:
					cbox.add_child(cost_row(D.hero_cost(lv), false, 17)))

func open_trade() -> void:
	_open("trade", L.t("trade"))
	if g.ship.is_empty() or not g.ship.get("docked", false):
		sheet_body.add_child(lbl(L.t("no_ship"), 21, TEAK, true))
		return
	var kind: String = g.ship["kind"]
	var hd := hbox(10)
	sheet_body.add_child(hd)
	hd.add_child(icon(kind + "1", 96))
	var hl := lbl(L.t("ship_" + kind), 22, INK, true)
	hd.add_child(hl)
	var deals: Array = g.ship["deals"]
	for k in deals.size():
		var deal: Dictionary = deals[k]
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", sbox(PAPER2, 12, TEAK, 2, 8))
		sheet_body.add_child(p)
		var row := hbox(10)
		p.add_child(row)
		row.add_child(cost_row(deal["give"], true, 21))
		var ar := lbl("→", 26, MAROON)
		ar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.add_child(ar)
		row.add_child(cost_row(deal["get"], false, 21))
		var db: Button
		db = btn(L.t("deal"), func() -> void:
			if g.do_deal(k):
				main.sfx.play("coin")
			else:
				toast(L.t("not_enough"), 1), 2, 20)
		db.custom_minimum_size = Vector2(110, 48)
		row.add_child(db)
		updaters.append(func() -> void:
			if not is_instance_valid(db):
				return
			db.disabled = deal["done"] or not g.afford(deal["give"])
			db.text = L.t("sold_out") if deal["done"] else L.t("deal"))

func open_settings() -> void:
	_open("settings", L.t("settings"))
	var pl := lbl("%s: %s — %s" % [L.t("site"), site_name(), L.t("s_%s_kind" % Terrain.site()["id"])], 20, TEAK, true)
	sheet_body.add_child(pl)
	var rows: Array = [
		[L.t("lang"), L.NAMES[L.lang], func() -> void:
			L.lang = (L.lang + 1) % 3
			Prefs.save_all()
			rebuild()
			open_settings()],
		[L.t("sound"), L.t("on") if Prefs.sound else L.t("off"), func() -> void:
			Prefs.sound = not Prefs.sound
			Prefs.save_all()
			open_settings()],
		[L.t("music"), L.t("on") if Prefs.music else L.t("off"), func() -> void:
			Prefs.music = not Prefs.music
			Prefs.save_all()
			main.sfx.apply()
			open_settings()],
		[L.t("quality"), L.t("low") if Prefs.low else L.t("high"), func() -> void:
			Prefs.low = not Prefs.low
			Prefs.save_all()
			main.apply_quality()
			open_settings()],
	]
	for r: Array in rows:
		var h := hbox(10)
		sheet_body.add_child(h)
		var l := lbl(r[0], 22, INK)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		var b := btn(r[1], r[2], 1, 21)
		b.custom_minimum_size = Vector2(220, 50)
		h.add_child(b)
	var rb: Button
	var hold: Array = [null]   # a lambda keeps the value it sees when made, so the button goes in a box
	rb = btn(L.t("reset"), func() -> void:
		if not _reset_armed:
			_reset_armed = true
			hold[0].text = L.t("reset_confirm")
			return
		_reset_armed = false
		close_sheet()
		show_sites(_leave_title), 3, 19)   # the old save goes only once a new place is settled
	hold[0] = rb
	sheet_body.add_child(rb)
	var cr := lbl("Kampung Malaysia v%s · Godot Engine · LXGW WenKai (OFL)" % ProjectSettings.get_setting("application/config/version"), 14, TEAK, true)
	cr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sheet_body.add_child(cr)

func _popup(head: String, body: String, gains: Dictionary = {}) -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.03, 0.02, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(cc)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sbox(PAPER, 20, GOLD.darkened(0.15), 5, 22))
	p.custom_minimum_size = Vector2(minf(520.0, _vp.x - 40), 0)
	cc.add_child(p)
	var v := vbox(12)
	p.add_child(v)
	var hl := lbl(head, 32, MAROON)
	hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(hl)
	if body != "":
		var bl := lbl(body, 21, INK, true)
		bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(bl)
	if not gains.is_empty():
		var fl := HFlowContainer.new()
		fl.alignment = FlowContainer.ALIGNMENT_CENTER
		fl.add_theme_constant_override("h_separation", 18)
		v.add_child(fl)
		for k: String in gains:
			var c := hbox(3)
			c.add_child(icon(k, 36))
			c.add_child(lbl(("+%d" if int(gains[k]) >= 0 else "%d") % int(gains[k]), 24, JADE if int(gains[k]) >= 0 else RED))
			fl.add_child(c)
	v.add_child(btn(L.t("done"), dim.queue_free, 0, 24))

func show_offline() -> void:
	if not g.offline_gain.is_empty():
		_popup(L.t("offline"), "", g.offline_gain)
		g.offline_gain = {}

# ---------- title ----------

func _new_title() -> void:
	if title != null and is_instance_valid(title):
		title.queue_free()
	picking = false
	title = Control.new()
	title.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(title)
	for n: Control in [top, quest_box, bar, toasts]:
		n.visible = false

func _leave_title() -> void:
	if title != null:
		title.queue_free()
		title = null
	picking = false
	for n: Control in [top, quest_box, bar, toasts]:
		n.visible = true

func show_title() -> void:
	_new_title()
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.06, 0.04, 0.03, 0.34)
	title.add_child(shade)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	title.add_child(cc)
	var v := vbox(14)
	v.custom_minimum_size = Vector2(minf(600.0, root.get_viewport_rect().size.x - 40), 0)
	cc.add_child(v)
	var t1 := lbl(L.t("title"), 84 if L.lang == 0 else 68, Color("ffe9a8"))
	t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t1.add_theme_color_override("font_outline_color", Color("4a1810"))
	t1.add_theme_constant_override("outline_size", 18)
	t1.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
	t1.add_theme_constant_override("shadow_offset_y", 6)
	v.add_child(t1)
	var t2 := lbl(L.t("subtitle"), 24, Color("fff6e0"), true)
	t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t2.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.02))
	t2.add_theme_constant_override("outline_size", 8)
	v.add_child(t2)
	if not Prefs.seen_intro:
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", sbox(Color(PAPER, 0.93), 16, TEAK, 3, 14))
		v.add_child(p)
		p.add_child(lbl("%s\n%s\n%s" % [L.t("intro1"), L.t("intro2"), L.t("intro3")], 19, INK, true))
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 6)
	v.add_child(sp)
	var play := btn(L.t("start"), func() -> void:
		Prefs.seen_intro = true
		Prefs.save_all()
		if not g.settled:
			show_sites(show_title)
			return
		_leave_title()
		main.start_play(), 0, 32)
	play.custom_minimum_size = Vector2(280, 76)
	play.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(play)
	# one button per language, so the English and Malay versions are one tap away
	var langs := hbox(8)
	langs.alignment = BoxContainer.ALIGNMENT_CENTER
	langs.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for k in L.NAMES.size():
		var lg := btn(L.NAMES[k], func() -> void:
			L.lang = k
			Prefs.save_all()
			rebuild()
			show_title(), 0 if k == L.lang else 1, 19)
		lg.custom_minimum_size = Vector2(150 if k < 2 else 190, 46)
		langs.add_child(lg)
	v.add_child(langs)

# ---------- choosing a place ----------

const MOD_ICON := {"balak": "kayu", "pemburu": "daging", "sawah": "padi", "jeti": "ikan", "trade": "emas"}
var picking := false
var _pick_wide := true
var _pick := 0
var _pick_back: Callable
var _cards: Array[PanelContainer] = []

static func site_name() -> String:
	return L.t("s_" + str(Terrain.site()["id"]))

## The five places as cards: a row in landscape, a list in portrait. `back` runs when the player changes their mind.
func show_sites(back: Callable) -> void:
	_pick = Terrain.site_id
	_pick_back = back
	_draw_sites()

func _draw_sites() -> void:
	_new_title()
	picking = true
	var vs := root.get_viewport_rect().size
	_pick_wide = vs.x > vs.y
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.05, 0.035, 0.03, 0.72)
	title.add_child(shade)
	var pad := MarginContainer.new()
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 16)
	pad.add_theme_constant_override("margin_top", int(top.position.y) + 8)   # below a notch
	title.add_child(pad)
	var v := vbox(12)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	pad.add_child(v)
	var hl := lbl(L.t("sites_title"), 36, Color("ffe9a8"))
	hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hl.add_theme_color_override("font_outline_color", Color("4a1810"))
	hl.add_theme_constant_override("outline_size", 12)
	v.add_child(hl)
	var scroll := ScrollContainer.new()
	scroll.scroll_deadzone = 14
	var n := Terrain.SITES.size()
	var gap := 12
	var cards: BoxContainer
	var card := Vector2.ZERO
	if _pick_wide:
		# all five side by side when they fit, otherwise the row scrolls
		card = Vector2(clampf((vs.x - 32.0 - gap * (n - 1)) / n, 228.0, 300.0), minf(500.0, vs.y - 200.0))
		cards = hbox(gap)
		cards.alignment = BoxContainer.ALIGNMENT_CENTER
		scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.custom_minimum_size = Vector2(0, card.y)
	else:
		card = Vector2(vs.x - 32.0, clampf((vs.y - 220.0 - gap * (n - 1)) / n, 176.0, 215.0))
		cards = vbox(gap)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.custom_minimum_size = Vector2(0, minf(card.y * n + gap * (n - 1), vs.y - 200.0))
	cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(scroll)
	scroll.add_child(cards)
	_cards.clear()
	for k in n:
		var c := _site_card(k, card)
		cards.add_child(c)
		_cards.append(c)
	var row := hbox(14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	var bb := btn(L.t("back"), func() -> void: _pick_back.call(), 1, 24)
	bb.custom_minimum_size = Vector2(170, 64)
	row.add_child(bb)
	var ok := btn(L.t("settle"), func() -> void:
		_leave_title()
		main.found(_pick)
		_dirty = true, 2, 28)
	ok.custom_minimum_size = Vector2(300, 64)
	row.add_child(ok)
	_mark_card()

func _site_card(k: int, sz: Vector2) -> PanelContainer:
	var s: Dictionary = Terrain.SITES[k]
	var id := str(s["id"])
	var p := PanelContainer.new()
	p.custom_minimum_size = sz
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	p.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
			if ev.pressed:
				p.set_meta("at", ev.global_position)
			elif p.has_meta("at") and (ev.global_position as Vector2).distance_to(p.get_meta("at")) < 16.0 and _pick != k:   # a tap, not a swipe
				_pick = k
				main.sfx.play("tap")
				_mark_card())
	var box: BoxContainer = vbox(6) if _pick_wide else hbox(12)
	p.add_child(box)
	var pic := TextureRect.new()
	pic.texture = load("res://assets/sites/%s.webp" % id)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.custom_minimum_size = Vector2(0, roundf((sz.x - 16.0) * 0.86)) if _pick_wide else Vector2(roundf(sz.x * 0.4), 0)
	pic.clip_contents = true
	box.add_child(pic)
	var v := vbox(3)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if not _pick_wide:
		v.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(v)
	v.add_child(lbl(L.t("s_" + id), 23, MAROON, true))
	v.add_child(lbl(L.t("s_%s_kind" % id), 16, JADE))
	v.add_child(lbl(L.t("s_%s_text" % id), 17, INK, true))
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL if _pick_wide else Control.SIZE_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(fill)
	var fl := HFlowContainer.new()
	fl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fl.add_theme_constant_override("h_separation", 10)
	fl.add_theme_constant_override("v_separation", 0)
	v.add_child(fl)
	var mods: Dictionary = s["mods"]
	if mods.is_empty():
		fl.add_child(lbl("★ " + L.t("mod_even"), 17, JADE))
	for m: String in mods:
		var c := hbox(2)
		c.add_child(icon(MOD_ICON[m], 24))
		c.add_child(lbl("%s %+d%%" % [L.t("mod_" + m), int(round(float(mods[m]) * 100.0))], 16, JADE if float(mods[m]) > 0.0 else RED))
		fl.add_child(c)
	if float(s["tiger"]) > 0.7:
		fl.add_child(lbl("! " + L.t("mod_tiger"), 16, RED))
	return p

func _mark_card() -> void:
	for k in _cards.size():
		var on := k == _pick
		_cards[k].add_theme_stylebox_override("panel", sbox(PAPER if on else PAPER2, 16, GOLD if on else TEAK, 6 if on else 3, 8))
		_cards[k].modulate = Color.WHITE if on else Color(0.9, 0.88, 0.86)

# ---------- placing and moving ----------

func _make_ghost(id: String, lvl: int, variant: int) -> void:
	_free_ghost()
	var sz := D.size(id)
	ghost = Node3D.new()
	ghost_pivot = Node3D.new()
	ghost_pivot.position = Vector3(sz.x * 0.5, 0, sz.y * 0.5)
	ghost.add_child(ghost_pivot)
	var mi := MeshInstance3D.new()
	mi.mesh = Models.mesh(id, lvl, variant)
	mi.position = Vector3(-sz.x * 0.5, 0, -sz.y * 0.5)
	ghost_pivot.add_child(mi)
	ghost_tile = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(sz.x, sz.y)
	ghost_tile.mesh = pm
	ghost_tile.position = Vector3(sz.x * 0.5, 0.0, sz.y * 0.5)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.no_depth_test = true
	ghost_tile.material_override = sm
	ghost_tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ghost.add_child(ghost_tile)
	g.add_child(ghost)

func _free_ghost() -> void:
	if ghost:
		ghost.queue_free()
		ghost = null

func _nearest_ok(id: String, i0: int, j0: int, ignore: Game.Bld) -> Vector2i:
	var best := Vector2i(i0, j0)
	var bd := 99999
	for j in Terrain.N:
		for i in Terrain.N:
			var d := (i - i0) * (i - i0) + (j - j0) * (j - j0)
			if d < bd and g.can_place(id, i, j, ignore) == "":
				bd = d
				best = Vector2i(i, j)
	return best

func start_place(id: String) -> void:
	close_sheet()
	var c := rig.ground_at(_vp * Vector2(0.5, 0.42))
	var sz := D.size(id)
	var t := _nearest_ok(id, int(round(c.x - sz.x * 0.5)), int(round(c.z - sz.y * 0.5)), null)
	placing = {"id": id, "i": t.x, "j": t.y, "move": null}
	_make_ghost(id, 1, g.next_uid % 3)
	_begin_place()

func start_move(b: Game.Bld) -> void:
	close_sheet()
	placing = {"id": b.id, "i": b.i, "j": b.j, "move": b}
	_make_ghost(b.id, b.lvl, b.variant)
	b.node.visible = false
	_begin_place()

func _begin_place() -> void:
	bar.visible = false
	place_bar.visible = true
	_update_ghost()
	rig.focus(Vector3(placing["i"] + 1.0, 0, placing["j"] + 2.0))

func _update_ghost() -> void:
	var id: String = placing["id"]
	var i: int = placing["i"]
	var j: int = placing["j"]
	ghost.position = Vector3(i, 0.06, j)
	var why := g.can_place(id, i, j, placing["move"])
	var sm: StandardMaterial3D = ghost_tile.material_override
	sm.albedo_color = Color(0.35, 0.95, 0.45, 0.45) if why == "" else Color(1.0, 0.25, 0.2, 0.5)
	if D.B[id].get("water", false):
		var sz := D.size(id)
		var dir := g.terrain.near_water(i, j, sz.x, sz.y)
		ghost_pivot.rotation.y = atan2(float(dir.x), float(dir.y)) if dir != Vector2i.ZERO else 0.0
	place_ok.disabled = why != ""
	var hint := "paint_hint" if id == "jalan" and placing["move"] == null else "place_hint"
	place_lbl.text = "%s — %s" % [L.t("b_" + id), L.t(hint) if why == "" else L.t(why)]
	place_lbl.add_theme_color_override("font_color", INK if why == "" else RED)

func place_tap(sp: Vector2) -> void:
	var p := rig.ground_at(sp)
	var sz := D.size(placing["id"])
	placing["i"] = clampi(int(round(p.x - sz.x * 0.5)), 0, Terrain.N - sz.x)
	placing["j"] = clampi(int(round(p.z - sz.y * 0.5)), 0, Terrain.N - sz.y)
	_update_ghost()

func confirm_place() -> void:
	if placing.is_empty():
		return
	var id: String = placing["id"]
	var mv: Game.Bld = placing["move"]
	if mv != null:
		if g.move(mv, placing["i"], placing["j"]):
			main.sfx.play("build")
			main.puff(mv)
			cancel_place()
		return
	if g.can_place(id, placing["i"], placing["j"]) != "":
		return
	var why := g.can_build(id)
	if why != "":
		toast(why, 1)
		cancel_place()
		return
	var b := g.place(id, placing["i"], placing["j"])
	main.sfx.play("build")
	main.puff(b)
	# paths and decorations can be laid one after another
	if (D.B[id]["cat"] == "decor" or id == "jalan") and g.can_build(id) == "":
		var t := _nearest_ok(id, b.i + 1, b.j, null)
		placing["i"] = t.x
		placing["j"] = t.y
		_update_ghost()
	else:
		cancel_place()

# ---------- painting roads ----------
# While a path is being placed, pressing on the lit tile (or right beside it) and dragging lays a line of path
# tiles; a drag that starts anywhere else still moves the camera.

func _tile_at(sp: Vector2) -> Vector2i:
	var p := rig.ground_at(sp)
	return Vector2i(clampi(int(floor(p.x)), 0, Terrain.N - 1), clampi(int(floor(p.z)), 0, Terrain.N - 1))

func _unhandled_input(ev: InputEvent) -> void:
	if placing.is_empty() or placing["id"] != "jalan" or placing["move"] != null:
		_paint = 0
		return
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed:
			var t := _tile_at(ev.position)
			if absi(t.x - int(placing["i"])) <= 1 and absi(t.y - int(placing["j"])) <= 1:
				_paint = 1
				_paint_from = ev.position
				_paint_warned = false
				get_viewport().set_input_as_handled()
		elif _paint > 0:
			var was := _paint
			_paint = 0
			get_viewport().set_input_as_handled()
			if was == 1:
				place_tap(ev.position)   # a plain tap still just moves the marker
			elif g.can_place("jalan", placing["i"], placing["j"]) != "":
				var t := _nearest_ok("jalan", placing["i"], placing["j"], null)
				placing["i"] = t.x
				placing["j"] = t.y
				_update_ghost()
	elif ev is InputEventMouseMotion and _paint > 0:
		get_viewport().set_input_as_handled()
		if _paint == 1 and ev.position.distance_to(_paint_from) > 9.0:
			_paint = 2
			_paint_last = Vector2i(placing["i"], placing["j"])
			_paint_tile(_paint_last)
		if _paint == 2:
			var t := _tile_at(ev.position)
			while t != _paint_last:   # tile by tile, so a fast drag leaves no gaps
				var d := t - _paint_last
				if absi(d.x) >= absi(d.y):
					_paint_last.x += signi(d.x)
				else:
					_paint_last.y += signi(d.y)
				_paint_tile(_paint_last)

func _paint_tile(t: Vector2i) -> void:
	placing["i"] = t.x
	placing["j"] = t.y
	if g.can_place("jalan", t.x, t.y) == "":
		var why := g.can_build("jalan")
		if why == "":
			var b := g.place("jalan", t.x, t.y)
			main.sfx.play("build")
			main.puff(b)
		elif not _paint_warned:
			_paint_warned = true
			toast(why, 1)
	_update_ghost()

func cancel_place() -> void:
	if placing.is_empty():
		return
	var mv: Game.Bld = placing["move"]
	if mv != null and mv.node:
		mv.node.visible = true
	placing = {}
	_free_ghost()
	place_bar.visible = false
	bar.visible = not sheet.visible
