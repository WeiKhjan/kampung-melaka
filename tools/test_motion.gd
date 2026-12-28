extends SceneTree
## godot --headless --path game --script ../tools/test_motion.gd
## Synthetic frame intervals test scheduling, not the GPU speed of a particular device.

var failures := 0

func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _initialize() -> void:
	MB.init_materials()
	_pacing()
	for hz in [30, 60, 120]:
		_tour(hz)
	for kind: String in Chars.ANIMALS:
		var reference := _gait(kind, 60)
		for hz in [30, 90, 120]:
			var angle := _gait(kind, hz)
			_check(absf(angle_difference(angle, reference)) < 0.001, "%s stride depends on refresh rate at %d Hz" % [kind, hz])
	_props()
	print("Motion and asset checks finished with %d failures" % failures)
	quit(1 if failures else 0)

func _pacing() -> void:
	var main := preload("res://scripts/main.gd").new()
	Anim._want = 60.0
	Prefs.low = false
	for i in 240:
		Anim.judge(1.0 / 60.0)
		main._scale_step(1.0 / 60.0, 60.0)
	Anim._pose_intervals(Anim._gap)
	_check(Anim.smooth and Anim._every[0] == 1, "Visible work should run every frame at 60 Hz")
	Anim._pose_intervals(1.0 / 120.0)
	_check(Anim._every[0] == 2, "Medium-size figures should reach 60 poses/s at 120 Hz")
	main._scale_step(0.12, 60.0)
	_check(main._auto_scale == 0, "One slow frame should not resize the viewport")
	for i in 320:
		main._scale_step(1.0 / 40.0, 60.0)
		Anim.judge(1.0 / 40.0)
	_check(not Anim.smooth and main._auto_scale == 2, "Sustained overload should reduce cost")
	for i in 3000:
		main._scale_step(1.0 / 60.0, 60.0)
	_check(main._auto_scale == 0, "Stable delivery should restore native scale")
	main.free()

func _tour(hz: int) -> void:
	var walk := Walk.new()
	walk.rig = CamRig.new()
	walk.rig.target = Vector3(6, 0, 8)
	walk.zoom_to = Moments.TOUR_ZOOM
	walk.rig.zoom = walk.zoom_to
	walk._glide = true
	var dest := Vector3(26, 0, 8)
	var widest := walk.rig.zoom
	for i in 5 * hz:
		var last := walk.rig.target.x
		walk._tour_move(dest, 1.0 / hz)
		widest = maxf(widest, walk.rig.zoom)
		_check(walk.rig.target.x >= last and walk.rig.target.x <= dest.x, "Tour overshot a villager")
		if not walk._glide:
			_check(absf(float(i + 1) / hz - 3.55) <= 1.01 / hz, "Tour timing depends on refresh rate")
			break
	_check(widest > 10.0 and walk.rig.target.is_equal_approx(dest) and walk.rig.zoom == walk.zoom_to and not walk._glide, "Tour should pull out then settle")
	walk.rig.free()
	walk.free()

func _gait(kind: String, hz: int) -> float:
	var n := Chars.make_animal(kind)
	var beast: Chars.Beast = n.get_meta("beast")
	Chars.pose_animal(n, 0.0, 300.0)
	var peak := 0.0
	for i in 3 * hz:
		var prev := beast.phase
		var speed := 1.1 if i < hz else (2.7 if i < 2 * hz else 0.0)
		Chars.pose_animal(n, speed, 300.0 + float(i + 1) / hz)
		peak = maxf(peak, absf(angle_difference(prev, beast.phase)))
	_check(peak <= 22.01 / hz, "%s skipped a stride during a speed change" % kind)
	var end := beast.phase
	n.free()
	return end

func _props() -> void:
	var b := MB.new()
	Props.sampan(b)
	Props.tempayan(b, 1, 0, 1)
	Props.basket(b, 2, 0, 1, Color.ORANGE)
	Props.jar(b, 3, 0, 1)
	Props.sack(b, 4, 0, 1)
	Props.barrel(b, 5, 0, 1)
	Props.spice(b, 6, 0, 1, Color.RED)
	Props.banner(b, 7, 1, 1, Color.RED)
	var mesh := b.build()
	for i in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(i)
		var vertices: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for v in vertices:
			_check(v.is_finite(), "Non-finite prop vertex")
		for idx in a[Mesh.ARRAY_INDEX]:
			_check(idx >= 0 and idx < vertices.size(), "Bad prop index")
	var berth := Transform3D(Basis(Vector3.UP, 0.42), Vector3(5, -0.1, 13.6))
	for i in 600:
		var pose := Terrain.moored_pose(i / 60.0, berth)
		_check(pose.origin.distance_to(berth.origin) < 0.017 and pose.basis.is_conformal(), "Drifting or deformed boat")
