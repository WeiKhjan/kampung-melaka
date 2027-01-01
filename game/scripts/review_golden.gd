class_name ReviewGolden
extends RefCounted
## The golden hours and the sky in the water, looked at on the screen. (Command line only.)
##
## Film:   --golden=<x>|<z>:<zoom>:<hour>[:<pictures>[:<seconds between them>[:<turned by, degrees>]]] with --shot=out.png: out_0.png, out_1.png ...
## Check:  --check=golden: the sun low and warm at both ends of the day and at no other time, no jump in light or shadow, nothing of it in
##         rain; its path on the water, toward the sun and nowhere else; the clouds in the water, none in Saver, none where a house is
##         mirrored, going with the sky and not with the water. Every two pictures it compares are of the same instant.

static var _bad := 0

static func _ok(what: String, ok: bool, more := "") -> void:
	print("GOLDEN %s %s%s" % ["ok  " if ok else "BAD ", what, "" if more == "" else ": " + more])
	_bad += int(not ok)

static func _wait(m: Node, secs: float) -> void:
	await ReviewWet._wait(m, secs)

## One picture, `step` seconds of the water after the one before.
static func _draw(m: Node, step := 0.0) -> Image:
	RenderingServer.force_draw(true, step)
	var img: Image = m.get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGBF)
	return img

static func film(m: Node, spec: String) -> void:
	var q := spec.split(":")
	m.moments.on = false
	m.ui.close_sheet()
	m.ui.visible = m.arg("noui") == ""
	if m.game.terrain.outland != null:
		m.game.terrain.outland.finish()
	ReviewWet.hold(m.game, float(q[2]), 0.0, 0.0)
	ReviewWet.aim(m, Vector2(float(q[0].get_slice("|", 0)), float(q[0].get_slice("|", 1))), float(q[1]), float(q[5]) if q.size() > 5 else 0.0)
	await _wait(m, 1.0)
	var step := float(q[4]) if q.size() > 4 else 1.0
	for k in int(q[3]) if q.size() > 3 else 4:
		for part in 10:   # (everything else goes on meanwhile)
			m.fx._process(step * 0.1)
			m.sky.apply(step * 0.1)
			RenderingServer.force_draw(part == 9, step * 0.1)
		var img: Image = m.get_viewport().get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		img.save_png(m.arg("shot").replace(".png", "_%d.png" % k))
	CamRig.spin = 0.0

static func check(m: Node) -> void:
	m.moments.on = false
	m.ui.close_sheet()
	m.ui.visible = false
	m.game.peace = true
	_bad = 0
	_day(m)
	_path(m)
	await _water(m)
	CamRig.spin = 0.0
	print("GOLDEN all well" if _bad == 0 else "GOLDEN %d wrong" % _bad)

# ---------- the light ----------

static func _at(sky: DaySky, t: float) -> Dictionary:
	sky.t = t
	sky.apply(0.0)
	var to := sky.sun.global_basis.z
	var c := sky.sun.light_color
	var a := sky.env.ambient_light_color
	return {"to": to, "high": rad_to_deg(asin(to.y)), "warm": c.r - c.b, "cool": a.b - a.r, "light": sky.sun.light_energy, "shade": sky.env.ambient_light_energy, "golden": sky.golden}

static func _day(m: Node) -> void:
	var sky: DaySky = m.game.sky
	ReviewWet.hold(m.game, 0.27, 0.0, 0.0)
	var noon := _at(sky, 0.27)
	var ends := [["morning", _at(sky, 0.06)], ["evening", _at(sky, 0.46)]]
	_ok("noon is no golden hour", noon.golden == 0.0 and noon.high > 58.0, "the sun %.0f degrees high, its light %.2f warmer than blue" % [noon.high, noon.warm])
	for e: Array in ends:
		var d: Dictionary = e[1]
		_ok("the %s is golden" % e[0], d.golden > 0.95 and d.high > 18.0 and d.high < 33.0 and d.warm > noon.warm + 0.08 and d.cool > noon.cool + 0.04,
			"%.0f degrees high, %.2f warmer than blue, the shade %.2f cooler than red (at noon %.2f and %.2f)" % [d.high, d.warm, d.cool, noon.warm, noon.cool])
	_ok("evening and morning differ", ends[1][1].warm > ends[0][1].warm + 0.1, "%.2f and %.2f" % [ends[1][1].warm, ends[0][1].warm])
	# no jump from one moment to the next (400 of them in a day, 1.8 seconds each)
	var turn := 0.0
	var turn_at := 0.0
	var leap := 0.0
	var leap_at := 0.0
	var was := _at(sky, 0.0)
	var golden := 0.0
	for k in range(1, 401):
		var now := _at(sky, k / 400.0)
		golden += now.golden / 400.0
		if now.light > 0.3 or was.light > 0.3:   # (where sun and moon change places there is next to none)
			var by := rad_to_deg((was.to as Vector3).angle_to(now.to))
			if by > turn:
				turn = by
				turn_at = k / 400.0
		var l := maxf(absf(now.light - was.light), absf(now.shade - was.shade))
		if l > leap:
			leap = l
			leap_at = k / 400.0
		was = now
	_ok("the light comes and goes softly", turn < 1.5 and leap < 0.25, "the sun goes %.2f degrees at most in 1.8 seconds (at %.3f), the light changes by %.3f (at %.3f); %.0f %% of the day is golden" % [turn, turn_at, leap, leap_at, golden * 100.0])
	# the weather takes the gold and moves no shadow
	for e: Array in [["morning", 0.06], ["evening", 0.46]]:
		var dry := _at(sky, e[1])
		var moved := 0.0
		for rain: float in [0.24, 0.65, 1.0]:
			ReviewWet.hold(m.game, e[1], rain, 0.0)
			var wet := _at(sky, e[1])
			moved = maxf(moved, rad_to_deg((dry.to as Vector3).angle_to(wet.to)))
			if wet.golden > 0.0 or sky.sun_path.x > 0.0 or wet.warm > 0.3:
				moved = INF
		_ok("no gold in the rain of the %s, and the shadows lie as they did" % e[0], moved < 0.1, "they moved by %.2f degrees" % moved)
		ReviewWet.hold(m.game, 0.27, 0.0, 0.0)

# ---------- the path of the sun ----------

static func _path(m: Node) -> void:
	var sky: DaySky = m.game.sky
	for e: Array in [["morning", 0.06], ["evening", 0.46]]:
		ReviewWet.hold(m.game, e[1], 0.0, 0.0)
		var wrong := 0
		var seen := 0
		for k in 36:
			CamRig.spin = deg_to_rad(k * 10.0 - 180.0)
			m.rig.refresh()
			sky.apply(0.0)
			var back := sky.cam.global_basis.z
			var key := sky.sun.global_basis.z
			var ahead := Vector2(-back.x, -back.z).normalized().dot(Vector2(key.x, key.z).normalized())
			var side := sky.cam.global_basis.x.dot(key)
			seen += int(sky.sun_path.x > 0.1)
			if sky.sun_path.x > 0.5 and ahead < 0.0 or sky.sun_path.x < 0.5 and ahead > 0.4 or ahead < -0.45 and sky.sun_path.x > 0.0 \
					or sky.sun_path.x > 0.1 and (absf(sky.sun_path.w) > 0.75 or sky.sun_path.w * side < -0.001):
				wrong += 1
		CamRig.spin = 0.0
		m.rig.refresh()
		sky.apply(0.0)
		_ok("the %s's path lies toward the sun from every side" % e[0], wrong == 0 and seen > 12 and seen < 26 and sky.sun_path.x > 0.8, "in %d of 36 turns of the view, %d wrong; in the usual view %.2f strong, at %.2f of the picture" % [seen, wrong, sky.sun_path.x, sky.sun_path.w])

# ---------- what the water shows ----------

## By how much two pictures differ at each spot of a coarse grid (0..1, brightness).
static func _apart(a: Image, b: Image) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for y in range(2, a.get_height() - 2, 4):
		for x in range(2, a.get_width() - 2, 4):
			var s := 0.0
			for o: Vector2i in [Vector2i(0, 0), Vector2i(2, 0), Vector2i(0, 2), Vector2i(2, 2)]:
				s += absf(a.get_pixel(x - o.x, y - o.y).get_luminance() - b.get_pixel(x - o.x, y - o.y).get_luminance())
			out.append(s * 0.25)
	return out

static func _mean(a: PackedFloat32Array) -> float:
	var s := 0.0
	for v in a:
		s += v
	return s / maxf(1.0, a.size())

static func _sky(v: Vector4) -> void:
	RenderingServer.global_shader_parameter_set("sky_clouds", v)

## The view held over a place, the weather and the hour too, and everything about it built.
static func _stand(m: Node, p: Vector2, zoom: float, hour: float) -> void:
	ReviewWet.hold(m.game, hour, 0.0, 0.0)
	ReviewWet.aim(m, p, zoom)
	await _wait(m, 1.5)
	ReviewWet.hold(m.game, hour, 0.0, 0.0)
	m.rig.refresh()
	m.sky.apply(0.0)
	RenderingServer.render_loop_enabled = true
	for k in 8:   # (the mirror comes softly: StillWater)
		await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	m.sky.apply(0.0)

static func _water(m: Node) -> void:
	var g: Game = m.game
	var sky: DaySky = g.sky
	# --- the sea by day: clouds, and how they go. (The same instant each time: nothing in the game goes on between two calls of _draw)
	var sea := Vector2(Terrain.N * 0.5, ReviewWet._waterline(Terrain.N * 0.5) + 7.0)
	await _stand(m, sea, 12.0, 0.27)
	var full := Vector4(3.7, 1.2, 0.56, 1.0)
	var none := Vector4(3.7, 1.2, 0.56, 0.0)
	_sky(none)
	var bare := _draw(m)
	_sky(full)
	var clouds := _apart(_draw(m), bare)
	var much := clouds.duplicate()
	much.sort()
	var top: float = much[int(much.size() * 0.97)]
	_ok("the sky is in the sea by day", _mean(clouds) > 0.004 and top > 0.03 and top < 0.3, "the clouds change the picture by %.3f, where they are brightest by %.3f" % [_mean(clouds), top])
	_ok("the game says how the sky stands", sky.sky_clouds.w > 0.9 and sky.cloud_light.get_luminance() > 1.0, "%s" % sky.sky_clouds)
	# the sky goes to the right: so do they, as far as it goes
	var wide := ceili((bare.get_width() - 4) / 4.0)
	var right := sky.cam.global_basis.x
	for far: float in [0.1, -0.1]:
		_sky(full - Vector4(right.x * far, right.z * far, 0.0, 0.0))   # (the noise is asked at a place that goes the other way)
		var later := _apart(_draw(m), bare)
		var best := _best(clouds, later, wide)
		# one unit of the sky is half the width of the picture, less what goes with the land (sky_over)
		var due := far * 0.8235 * 0.5 * wide / (1.0 + 0.016 * sky.cam.size * 0.5 * bare.get_width() / bare.get_height())
		_ok("they go as the sky goes", absf(best - due) < 2.5 and absf(due) > 5.0, "%d spots of %d to the right, %.1f expected" % [best, wide, due])
	# the view slides over the water: they stay where they were in the picture, the water does not
	_sky(none)
	var target: Vector3 = m.rig.target
	m.rig.target = target + right * 1.5
	m.rig.refresh()
	var slid := _draw(m)
	_sky(full)
	var after := _apart(_draw(m), slid)
	var stay := _best(clouds, after, wide)
	var paint := 1.5 / (sky.cam.size * bare.get_width() / bare.get_height()) * wide
	_ok("they do not stick to the water", absf(stay) < paint * 0.45, "the land went by %.1f spots, they by %d" % [paint, -stay])
	m.rig.target = target
	m.rig.refresh()
	# --- Saver has none of it
	Prefs.low = true
	sky.apply(0.0)
	_sky(none)
	bare = _draw(m)
	_sky(full)
	var saver := _mean(_apart(_draw(m), bare))
	Prefs.low = false
	sky.apply(0.0)
	_ok("none of it on Saver", saver == 0.0, "%.5f" % saver)
	m.fx.set_low(true)
	_ok("...and the game does not ask for it there", sky.sky_clouds.w == 0.0)
	m.fx.set_low(false)
	# --- the low sun on the sea: bright where its path lies, nothing of it at the other side, and no flicker
	await _stand(m, sea, 12.0, 0.46)
	var path := sky.sun_path
	RenderingServer.global_shader_parameter_set("sun_path", Vector4(0, 0, 0, path.w))
	bare = _draw(m)
	RenderingServer.global_shader_parameter_set("sun_path", path)
	var lit := _apart(_draw(m), bare)
	var on := Vector2.ZERO
	var off := Vector2.ZERO
	@warning_ignore("integer_division")
	for k in lit.size():
		var x := (k % wide + 0.5) / wide * 2.0 - 1.0
		if k / wide < lit.size() / wide / 2:   # (the lower half of the picture is all sea)
			continue
		if absf(x - path.w) < 0.15:
			on += Vector2(lit[k], 1.0)
		elif absf(x - path.w) > 0.8:
			off += Vector2(lit[k], 1.0)
	_ok("the low sun lies on the sea", on.x / on.y > 0.06 and off.x / off.y < on.x / on.y * 0.1, "%.3f in its path, %.4f beside it" % [on.x / on.y, off.x / off.y])
	var steady := []
	var was := _draw(m)
	var moved := INF
	for k in 8:
		var now := _draw(m, 0.1)
		moved = minf(moved, _mean(_apart(now, was)))
		was = now
		RenderingServer.global_shader_parameter_set("sun_path", Vector4(0, 0, 0, path.w))
		steady.append(_mean(_apart(now, _draw(m))))
		RenderingServer.global_shader_parameter_set("sun_path", path)
	_ok("it glitters and does not flicker", moved > 0.002 and steady.max() < steady.min() * 1.12, "all of it together between %.5f and %.5f within a second, the picture changes by %.4f each tenth of it" % [steady.min(), steady.max(), moved])
	# --- where a house or a tree is mirrored, no cloud
	var at := Vector2(Terrain.river_x(24.0), 24.0)
	await _stand(m, at, 7.0, 0.27)
	var water: ShaderMaterial = g.terrain.water_mat
	var all := Vector4(3.7, 1.2, 3.0, 1.0)   # (the whole sky one cloud, so that every spot of the water can be asked)
	_sky(none)
	var mirrored := _draw(m)
	_sky(all)
	var under := _apart(_draw(m), mirrored)
	water.set_shader_parameter("clear", 0.0)
	_sky(none)
	var empty := _draw(m)
	var houses := _apart(mirrored, empty)
	_sky(all)
	var open := _apart(_draw(m), empty)
	water.set_shader_parameter("clear", 1.0)
	var sum := Vector3.ZERO
	for k in houses.size():
		if houses[k] > 0.04 and open[k] > 0.03:   # the mirror shows something there, and without it there would be cloud
			sum += Vector3(under[k], open[k], 1.0)
	_ok("none where the bank is mirrored", sum.z > 15.0 and sum.x < sum.y * 0.6, "%d such spots: %.3f of cloud there, %.3f without the mirror" % [int(sum.z), sum.x / maxf(1.0, sum.z), sum.y / maxf(1.0, sum.z)])
	m.sky.apply(0.0)

## How far the pattern of one grid has to be moved to the right to lie on that of the other, in spots.
static func _best(a: PackedFloat32Array, b: PackedFloat32Array, wide: int) -> int:
	var best := 0
	var least := INF
	@warning_ignore("integer_division")
	var tall := a.size() / wide
	for by in range(-16, 17):
		var s := 0.0
		for y in range(tall / 2, tall, 2):   # (the lower half of the picture is all sea)
			for x in range(16, wide - 16):
				s += absf(a[y * wide + x] - b[y * wide + x + by])
		if s < least:
			least = s
			best = by
	return best
