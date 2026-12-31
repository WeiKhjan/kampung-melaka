class_name ReviewTurnview
extends RefCounted
## The view turned all the way round (CamRig.spin). (Command line only.)
## --around=<what>[:<zoom>];<what>... with --shot: each place from eight sides (or --sides=N), side by side on one sheet:
##   <building id>, x|z, all (the whole land), person (a villager, followed), event (whatever feast the day has)

static func _wait(m: Node, secs: float) -> void:
	await m.get_tree().create_timer(secs, true, false, true).timeout

static func pictures(m: Node, which: String) -> void:
	var rig: CamRig = m.rig
	var g: Game = m.game
	m.moments.on = false
	var n := int(m.arg("sides", "8"))
	var from := int(m.arg("side", "0"))
	m.ui.close_sheet()
	for what: String in which.split(";", false):
		var name_ := what.get_slice(":", 0)
		var z := float(what.get_slice(":", 1)) if what.contains(":") else 6.0
		var p := Vector3(Terrain.N * 0.5, 0, Terrain.N * 0.5)
		if name_ == "all":
			z = rig.far_end()
		elif name_.contains("|"):
			p = Vector3(float(name_.get_slice("|", 0)), 0, float(name_.get_slice("|", 1)))
		elif name_ == "event":
			for x: Festival.Act in g.fest.acts:
				if x.where() != Vector3.ZERO:
					p = x.where()
					m.moments.eye.go(func() -> Vector3: return p, z)
					break
		elif name_ == "person":
			for u: Agents.Unit in g.agents.folk:
				if u.node.visible and u.work != null and u.anim != "idle":
					m.walk.open(u)
					m.walk.follow()
					break
		else:
			var b := g.find(name_)
			if b == null:
				print("AROUND no ", name_)
				continue
			p = b.center()
		var sheet: Image = null
		for k in n:
			CamRig.spin = wrapf(TAU * ((k + from) % 8 if n <= 8 else k) / maxf(8.0, n), -PI, PI)
			if not name_ in ["event", "person"]:
				rig._has_goal = false
				rig._zoom_goal = -1.0
				rig.target = Vector3(p.x, 0, p.z)
				rig.zoom = z
			RenderingServer.render_loop_enabled = false
			await _wait(m, 0.8 if k > 0 else 1.6)
			RenderingServer.render_loop_enabled = true
			for q in 3:
				await RenderingServer.frame_post_draw
			var img: Image = m.get_viewport().get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			if n > 1:
				img.resize(img.get_width() * int(m.arg("size", "60")) / 100, img.get_height() * int(m.arg("size", "60")) / 100, Image.INTERPOLATE_LANCZOS)
			var cols := mini(n, 4 if img.get_width() < img.get_height() else 2)
			if sheet == null:
				sheet = Image.create_empty(img.get_width() * cols, img.get_height() * ceili(float(n) / cols), false, Image.FORMAT_RGB8)
			@warning_ignore("integer_division")
			sheet.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(k % cols * img.get_width(), k / cols * img.get_height()))
		sheet.save_png(m.arg("shot").replace(".png", "_%s.png" % name_.replace("|", "_")))
		CamRig.spin = 0.0
		if m.walk.mode != "":
			m.walk.close()
		print("AROUND ", name_)
