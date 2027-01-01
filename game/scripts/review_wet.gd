class_name ReviewWet
extends RefCounted
## Grass, water and wet feet, looked at on the screen. (Command line only.)
##
## Pictures:  --wet=<name>:<x>|<z>:<zoom>:<hour>[:<rain>[:<wet>[:<turned by, degrees>[:<seconds let go by>]]]];...  with --shot=out.png:
##            one picture of each place, out_<name>.png. rain 0..1 falls now, wet 0..1 is how soaked everything is (after rain: 0:1)

static func _wait(m: Node, secs: float) -> void:
	await m.get_tree().create_timer(secs, true, false, true).timeout

## The weather and the hour held so.
static func hold(g: Game, t: float, rain: float, wet: float) -> void:
	g.sky.t = t
	g.sky.speed = 0.0
	g.sky.heavy = false
	g.sky._peak = maxf(rain, 0.01)
	g.sky.raining = rain > 0.0
	g.sky.rain_left = 1.0e9
	g.sky.next_rain = 1.0e9
	g.sky.rain_strength = rain
	g.sky.overcast = sqrt(rain)
	g.sky.wet = maxf(wet, minf(1.0, rain * 1.6))
	if "soaked" in g.sky:
		g.sky.set("soaked", g.sky.wet)

static func aim(m: Node, p: Vector2, zoom: float, turn := 0.0) -> void:
	var rig: CamRig = m.rig
	CamRig.spin = deg_to_rad(turn)
	rig._has_goal = false
	rig._zoom_goal = -1.0
	rig.target = Vector3(p.x, 0, p.y)
	rig.zoom = zoom

static func pictures(m: Node, spec: String) -> void:
	var g: Game = m.game
	m.moments.on = false
	m.ui.close_sheet()
	m.ui.visible = m.arg("noui") == ""
	g.peace = true
	if g.terrain.outland != null:
		g.terrain.outland.finish()
	for e: String in spec.split(";", false):
		var q := e.split(":")
		var at := Vector2(float(q[1].get_slice("|", 0)), float(q[1].get_slice("|", 1)))
		var rain := float(q[4]) if q.size() > 4 else 0.0
		var wet := float(q[5]) if q.size() > 5 else 0.0
		hold(g, float(q[3]), rain, wet)
		aim(m, at, float(q[2]), float(q[6]) if q.size() > 6 else 0.0)
		RenderingServer.render_loop_enabled = false
		await _wait(m, float(q[7]) if q.size() > 7 else 1.0)
		hold(g, float(q[3]), rain, wet)
		await m.get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		for k in 3:
			await RenderingServer.frame_post_draw
		var t0 := Time.get_ticks_usec()
		for k in 3:
			await RenderingServer.frame_post_draw
		var img: Image = m.get_viewport().get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		img.save_png(m.arg("shot").replace(".png", "_%s.png" % q[0]))
		print("WETPIC %s %.0f ms, %d draw calls, %d thousand triangles" % [q[0], (Time.get_ticks_usec() - t0) / 3000.0,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
	CamRig.spin = 0.0
