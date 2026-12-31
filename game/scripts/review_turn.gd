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
	ScreenCare.handheld = was[0]
	ScreenCare.bare_edges = was[1]
	Prefs.low = was[2]
	m.apply_quality()
	win.size = was[3]
	await frames.call(0.3)
	print("TURN all well" if bad.is_empty() else "bad: TURN " + "; ".join(bad))
