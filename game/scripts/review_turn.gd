class_name ReviewTurn
extends RefCounted
## --check=turn (needs a screen, a virtual one will do): a phone that is turned, folded, or comes back from another app
## (ScreenCare). Everything is made afresh once when the size stands still, the settings are afterwards as they were, the
## picture is a picture, and noise is found out and mended.

static func check(m: Node) -> void:
	var bad := PackedStringArray()
	var ok := func(good: bool, what: String) -> void:
		print("  %s  %s" % ["ok  " if good else "FAIL", what])
		if not good:
			bad.append(what)
	var care: ScreenCare = m.care
	var win: Window = m.get_window()
	var tree: SceneTree = m.get_tree()
	var was := [ScreenCare.handheld, ScreenCare.bare_edges, Prefs.low, win.size]
	m._measure_speed = false   # (this machine draws slowly: the picture is not to be made coarser meanwhile)
	var frames := func(secs: float) -> void:
		var end := Luck.ms() + int(secs * 1000.0)
		while Luck.ms() < end:
			await tree.process_frame
	# what tells noise from a picture
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var img := Image.create(320, 240, false, Image.FORMAT_RGB8)
	for y in 240:
		for x in 320:
			img.set_pixel(x, y, Color(rng.randf(), rng.randf(), rng.randf()))
	var loud := ScreenCare.noise(img)
	ok.call(loud > ScreenCare.NOISE * 1.5, "noise reads as noise: %.3f" % loud)
	# a computer whose window is drawn to another size: nothing
	ScreenCare.handheld = false
	var n := care.made
	win.size = Vector2i(500, 400)
	await frames.call(1.5)
	ok.call(care.made == n, "nothing is made afresh on a computer")
	# a phone
	ScreenCare.handheld = true
	for low: bool in [false, true]:
		Prefs.low = low
		for bare: bool in [true, false]:
			ScreenCare.bare_edges = bare
			m.apply_quality()
			var vp := m.get_viewport()
			var want := [vp.msaa_3d, vp.scaling_3d_scale, m.sky.post_layer.visible, vp.transparent_bg]
			ok.call((vp.msaa_3d == Viewport.MSAA_DISABLED) == (low or bare), "edges: Saver %s, Android %s" % [low, bare])
			n = care.made
			for size: Vector2i in [Vector2i(640, 360), Vector2i(420, 420), Vector2i(360, 640)]:   # (unfolding: more than one size at once)
				win.size = size
				await frames.call(0.12)
			await frames.call(1.4)
			ok.call(care.made == n + 1, "made afresh once when it stands still: %d" % (care.made - n))
			ok.call([vp.msaa_3d, vp.scaling_3d_scale, m.sky.post_layer.visible, vp.transparent_bg] == want, "then all is as it was: %s" % [want])
			RenderingServer.render_loop_enabled = true   # (checks are played without drawing; only what is looked at is drawn)
			for k in 4:
				await tree.process_frame
			RenderingServer.render_loop_enabled = false
			var pic: Image = vp.get_texture().get_image()
			var calm := ScreenCare.noise(pic)
			ok.call(pic.get_size() == win.size and calm > 0.004 and calm < ScreenCare.NOISE * 0.6, "the picture is a picture: %s, %.3f" % [pic.get_size(), calm])
	# back from another app
	n = care.made
	m._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	m._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	await frames.call(1.4)
	ok.call(care.made == n + 1, "back from another app: made afresh once")
	# noise over everything: found out, mended twice, and then left alone
	var layer := CanvasLayer.new()
	layer.layer = 120
	var over := TextureRect.new()
	over.texture = ImageTexture.create_from_image(img)
	over.stretch_mode = TextureRect.STRETCH_TILE
	over.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	over.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(over)
	m.add_child(layer)
	n = care.made
	m.get_viewport().disable_3d = true
	RenderingServer.render_loop_enabled = true
	win.size = Vector2i(640, 640)
	await frames.call(4.0)
	ok.call(care.made == n + 1 + ScreenCare.AGAIN, "noise: tried again %d times and no more" % (care.made - n - 1))
	RenderingServer.render_loop_enabled = false
	m.get_viewport().disable_3d = false
	layer.queue_free()
	await _hint(m, ok, frames)
	ScreenCare.handheld = was[0]
	ScreenCare.bare_edges = was[1]
	Prefs.low = was[2]
	m.apply_quality()
	win.size = was[3]
	await frames.call(0.3)
	print("TURN all well" if bad.is_empty() else "bad: TURN " + "; ".join(bad))

## The card that suggests turning a phone that is held upright (TurnNote).
static func _hint(m: Node, ok: Callable, frames: Callable) -> void:
	var win: Window = m.get_window()
	var ui: UI = m.ui
	var was := [L.lang, Prefs.told_side, Prefs.sideways, ui.tutor.on, TurnNote.web]
	var fresh := func(told: int) -> void:   # the game started anew
		TurnNote._closed = false
		TurnNote._up = false
		TurnNote._shown = 0.0
		TurnNote._played = TurnNote.SETTLE
		Prefs.told_side = told
	var there := func() -> bool:
		return ui.turn_note.box != null and is_instance_valid(ui.turn_note.box) and ui.turn_note.box.is_visible_in_tree()
	var press := func(does: String) -> bool:
		for b: Button in ui.turn_note.box.find_children("*", "Button", true, false):
			if b.get_meta("does", "") == does:
				b.pressed.emit()
				return true
		return false
	ui.close_sheet()
	ui.tutor.on = false
	TurnNote.web = false
	for on_title: bool in [false, true]:
		var where := "at the title" if on_title else "in play"
		var show := func() -> void:
			if on_title:
				Prefs.seen_intro = false   # (the longest title there is)
				ui.show_title()
			elif ui.title != null:
				ui._leave_title()
			await frames.call(0.5)
		win.size = Vector2i(360, 640)
		await frames.call(0.5)
		ScreenCare.handheld = false
		fresh.call(0)
		await show.call()
		ok.call(not there.call(), where + ": nothing on a computer, however narrow its window")
		ScreenCare.handheld = true
		for lang in 3:
			for size: Vector2i in [Vector2i(360, 640), Vector2i(390, 844)]:
				L.lang = lang
				win.size = size
				fresh.call(0)
				ui.rebuild()
				await show.call()
				var good: bool = there.call()
				var r: Rect2 = ui.turn_note.box.get_global_rect() if good else Rect2()
				var hit := PackedStringArray()
				for b: Button in ui.root.find_children("*", "Button", true, false):
					if b.is_visible_in_tree() and not ui.turn_note.box.is_ancestor_of(b) and b.get_global_rect().intersects(r):
						hit.append(b.text)
				ok.call(good and Rect2(Vector2.ZERO, ui._vp).encloses(r) and hit.is_empty(), "%s, %s, language %d: the card lies in the picture and on no button %s %s %s" % [where, size, lang, r, ui._vp, hit])
		ok.call(Prefs.told_side == 1, where + ": counted once")
		win.size = Vector2i(640, 360)
		await frames.call(0.6)
		ok.call(not there.call(), where + ": turned, and it is gone")
		win.size = Vector2i(360, 640)
		await frames.call(0.6)
		ok.call(not there.call(), where + ": upright again: not a second time")
		fresh.call(TurnNote.TIMES)
		await show.call()
		ok.call(not there.call(), "%s: after %d times never again" % [where, TurnNote.TIMES])
		fresh.call(0)
		await show.call()
		ok.call(there.call() and press.call("no") and not there.call() and Prefs.told_side == TurnNote.TIMES and not Prefs.sideways, where + ": 'stay upright' is an answer")
		fresh.call(0)
		await show.call()
		ok.call(there.call() and press.call("turn") and Prefs.sideways and TurnNote.asked == DisplayServer.SCREEN_SENSOR_LANDSCAPE, where + ": one tap turns it, and it stays so")
		TurnNote.set_sideways(false)
		ok.call(TurnNote.asked == DisplayServer.SCREEN_SENSOR, where + ": and back, as the phone is held")
		ScreenCare.handheld = false
		TurnNote.web = true
		fresh.call(0)
		await show.call()
		ok.call(there.call() and press.call("ok") and not there.call() and not Prefs.sideways, where + ": in a browser it only says so")
		TurnNote.web = false
		ScreenCare.handheld = true
	ui._leave_title()
	fresh.call(0)
	await frames.call(0.3)
	TurnNote._shown = TurnNote.PATIENCE
	await frames.call(0.3)
	ok.call(not there.call(), "in play it goes by itself")
	ui.open_settings()
	var tiles := ui.sheet.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == TurnNote.t("tile")) or b.text.contains(TurnNote.t("tile")))
	ok.call(tiles.size() == 1, "the settings have it on a phone (%d)" % tiles.size())
	ui.close_sheet()
	L.lang = was[0]
	Prefs.told_side = was[1]
	Prefs.sideways = was[2]
	ui.tutor.on = was[3]
	TurnNote.web = was[4]
	Prefs.save_all()
	ui.rebuild()
