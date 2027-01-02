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
	_outfits()
	_blinks()
	_elephant()
	_rail()
	_paddles()
	_potehi()
	_paper()
	_porters()
	_duets()
	_kitchen()
	_rake()
	await process_frame   # (the camera of sitting back stands in the tree, which is up from here on)
	for hz in [30, 60, 120]:
		_sit(hz)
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
	_big_window()
	_beat()

## A window of very many points may be painted coarser than an ordinary one, a small chip begins there, and where the points are not what
## takes the time the picture is sharp again.
func _big_window() -> void:
	_check(PaintPace.steps(1920.0 * 1200.0) == PaintPace.USUAL, "An ordinary window keeps its three sizes")
	var many := PaintPace.steps(2880.0 * 1704.0)
	_check(many.size() == 5 and many[0] == 1.0 and many[-1] >= PaintPace.LEAST and many[-1] < 0.66, "A window of five million points may be painted at less: %s" % [many])
	for k in range(1, many.size()):
		_check(many[k] < many[k - 1] and many[k] > many[k - 1] - 0.14, "...in small steps: %s" % [many])
	for chip: Array in [["Intel(R) Iris(R) Xe Graphics", true], ["ANGLE (Intel, Intel(R) UHD Graphics 620 Direct3D11 vs_5_0 ps_5_0)", true], ["AMD Radeon(TM) Graphics", true],
			["Intel(R) Arc(TM) A770 Graphics", false], ["AMD Radeon RX 6600", false], ["NVIDIA GeForce RTX 3050/PCIe/SSE2", false], ["Adreno (TM) 619", false], ["Apple M2", false]]:
		_check(PaintPace.modest(chip[0]) == chip[1], "%s: a small chip? %s" % chip)
		_check(PaintPace.first(1280.0 * 720.0, chip[0]) == 0, "An ordinary window begins at its full size, whatever the chip")
	_check(PaintPace.first(2880.0 * 1704.0, "Intel(R) Iris(R) Xe Graphics") == 4 and PaintPace.first(2880.0 * 1704.0, "NVIDIA GeForce RTX 3050") == 0, "Only a small chip begins coarser, and only in a big window")
	for by_points: bool in [true, false]:   # what takes the time: the points, or something else
		var main := preload("res://scripts/main.gd").new()
		main._scales = many
		var changes := 0
		var late := 0
		for i in 40 * 100:   # a minute and a half of it
			var was: int = main._auto_scale
			main._scale_step((0.018 + 0.030 * many[was] * many[was]) if by_points else 0.045, 60.0)
			if main._auto_scale != was:
				changes += 1
				late = i
		_check(main._auto_scale == (4 if by_points else 0), "Painted %s" % ("coarser where that helps" if by_points else "in full where coarser brings nothing"))
		_check(changes <= 5 and late < 1200, "...and then it stays: %d changes, the last at picture %d" % [changes, late])
		main.free()

## A screen that shows sixty, a graphics chip that takes 25 to 32 thousandths of a second for a picture, and one picture waiting to be shown,
## as the drivers have it: how often a picture stays longer or shorter than the one before, as they come and when they are held to a beat.
func _beat() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	var limit := Engine.max_fps
	Engine.max_fps = 0
	PaintPace.let_go()
	var at := 0.0          # when the picture was begun...
	var due := 0.0         # ...and the soonest the next may be
	var chip := 0.0        # when the chip is done with it
	var seen: Array[float] = [0.0, 0.0]
	var from := -1
	for i in 2400:
		chip = maxf(at + 0.004, chip) + dice.randf_range(0.025, 0.032)
		seen.append(maxf(ceilf(chip * 60.0 - 0.0001) / 60.0, seen[-1] + 1.0 / 60.0))
		var next := maxf(at + 0.004, seen[-2])
		if Engine.max_fps > 0:
			due = maxf(due + 1.0 / Engine.max_fps, next)
			next = due
		else:
			due = next
		PaintPace.judge(next - at, 60.0, true)
		at = next
		if PaintPace.at > 0.0 and from < 0:
			from = i
	_check(from > 60 and from < 600, "Between two steps of the screen a beat is taken up after a while: at picture %d" % from)
	_check(is_equal_approx(PaintPace.at, 30.0) and is_equal_approx(Anim.wanted_fps(), 30.0), "...of 30, and the others want no more: %.1f" % PaintPace.at)
	var before := _limps(seen, 2, from)
	var after := _limps(seen, from + 10, 2300)
	_check(before > 0.45 and after < 0.3, "Of a hundred pictures %.0f limped, with the beat %.0f" % [before * 100.0, after * 100.0])
	for i in 200:
		PaintPace.judge(0.05, 60.0, true)
	_check(PaintPace.at == 0.0 and Engine.max_fps == int(ProjectSettings.get_setting("application/run/max_fps", 0)), "A beat that cannot be held is given up, and the limit with it")
	for rate: float in [24.0, 38.0, 50.0, 60.0]:   # too slow for one, or quick enough without
		PaintPace.let_go()
		for i in int(rate) * 20:
			PaintPace.judge(1.0 / rate, 60.0, true)
		_check(PaintPace.at == 0.0, "No beat at %.0f pictures a second" % rate)
	for i in 800:
		PaintPace.judge(1.0 / 34.0, 60.0, false)
	_check(PaintPace.at == 0.0, "No beat while the picture can still be made lighter")
	PaintPace.let_go()
	Engine.max_fps = limit

func _limps(seen: Array[float], a: int, b: int) -> float:
	var n := 0
	for i in range(a + 2, b):
		n += int(absf((seen[i] - seen[i - 1]) - (seen[i - 1] - seen[i - 2])) > 0.005)
	return float(n) / (b - a - 2)

## The walk's long move to somebody far off, which it makes whenever it keeps further off than Walk.CLOSE (5.0 was
## the old tour's distance; sitting back itself now goes by the director's glide: _sit below).
func _tour(hz: int) -> void:
	var walk := Walk.new()
	walk.rig = CamRig.new()
	walk.rig.target = Vector3(6, 0, 8)
	walk.zoom_to = 5.0
	_check(walk.zoom_to != Walk.CLOSE, "The long move is for a view further off than the close one")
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

## Sitting back: the glide from one picture to the next that is near (Programme: as far as GLIDE tiles, at the calm
## pace for SETTLE seconds and at the camera's usual one after). It never goes past the place or the zoom it is making
## for, it is there after the same time at every refresh rate, and it ends at rest on both.
func _sit(hz: int) -> void:
	var rig := CamRig.new()
	root.add_child(rig)
	var from := Vector3(20, 0, 30)
	var dest := from + Vector3(Programme.GLIDE, 0, 0)
	var zoom := EventCam.NEAREST
	rig.target = from
	rig.zoom = 9.5
	rig.calm = Programme.CALM
	rig.glide(dest, zoom)
	# (what is left of the way after the calm seconds, at the usual pace of 2.2, down to the 0.002 at which the camera is there)
	var left := Programme.GLIDE * exp(-Programme.CALM * Programme.SETTLE)
	var due := Programme.SETTLE + log(left / 0.002) / 2.2
	var there := -1.0
	for i in 12 * hz:
		if i >= int(Programme.SETTLE * hz):
			rig.calm = 0.0
		var last := rig.target.x
		var wide := rig.zoom
		rig._process(1.0 / hz)
		_check(rig.target.x >= last and rig.target.x <= dest.x, "Sitting back glided past its picture")
		_check(rig.zoom <= wide and rig.zoom >= zoom, "Sitting back zoomed past its picture")
		if not rig._has_goal:
			there = float(i + 1) / hz
			break
	_check(absf(there - due) <= 1.01 / hz, "Sitting back's glide depends on refresh rate (%.3f s at %d Hz, %.3f due)" % [there, hz, due])
	_check(rig.target.is_equal_approx(dest) and rig.zoom == zoom and rig._zoom_goal < 0.0, "Sitting back's glide should end at rest on its picture")
	root.remove_child(rig)
	rig.free()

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

func _outfits() -> void:
	var people := Agents.new()
	people.g = Game.new()
	var thumbs := Thumbs.new()
	var keys := thumbs.all_keys()
	for comm: String in D.COMM:
		for sex: String in ["m", "f"]:
			var kind: String = D.COMM_INFO[comm][sex]
			var count := VillageDress.count(kind)
			_check(count >= 5 and VillageDress.count(kind, 0) == 3 and VillageDress.count(kind, 2) == 3, "Unexpected age range for " + kind)
			var seen := {}
			for i in count:
				var u := Agents.Unit.new()
				u.kind = kind
				u.comm = comm
				u.fem = sex == "f"
				people._serial += 1
				u.variant = people._fresh_look(comm, u.fem)
				people.folk.append(u)
				_check(Walk.face_key(u) in keys, "Missing portrait " + Walk.face_key(u))
				var mesh: Mesh = Chars._meshes(kind, u.variant).mesh
				_check(not seen.has(mesh) and mesh.get_surface_count() == 1, "Repeated or split outfit for " + kind)
				seen[mesh] = true
				var n := Chars.make(kind, u.variant)
				Chars.set_seed(n, 0)
				Chars.set_seat(n, "floor")
				Chars.pose_lod(n, "eat", 0.1, 0)
				var rig: Anim.Rig = n.get_meta(&"rig")
				if u.variant >= 3 and comm == "cina":
					_check(rig.ids[0] == "rice_sticks" and rig.ids[1] == "rice_bowl" and rig.ids[7] == "", "Bowl and chopsticks missing")
					_check(rig.nodes[1].position.y > 0.13, "Bowl below the tabletop")
				else:
					_check(rig.ids[7] == "leaf_rice", "Lost banana-leaf meal for " + kind)
				Chars.set_seat(n, "")
				Chars.pose_lod(n, "walk", 1.1, 0)
				_check("rice_sticks" not in rig.ids and "rice_bowl" not in rig.ids, "Meal carried into next pose")
				n.free()
	people.remember({"folk": people.to_save()})
	for u in people.folk:
		var saved: Array = people.saved_folk[u.comm].pop_front()
		_check(saved[0] == u.fem and saved[1] == u.variant, "Outfit changed in save for " + u.kind)
	people.g.free()
	people.free()
	thumbs.free()

## Start late in the village clock. Plating and serving must each run once from their own start.
func _kitchen() -> void:
	var cook := Chars.make("petani_f", 1)
	var rig: Anim.Rig = cook.get_meta(&"rig")
	for lod in 2:
		var start := 19.8 + lod * 28.0
		Chars.pose_lod(cook, "grill_plate", start, lod)
		_check(rig.ids[0] == "grill_clamp" and rig.ids[1] == "leaf_bare", "The cook must start with the fish on the bamboo")
		Chars.pose_lod(cook, "grill_plate", start + 2.29, lod)
		var before := rig.nodes[0].transform * (Vector3.UP * AnimsGrill.FISH_AT)
		Chars.pose_lod(cook, "grill_plate", start + 2.31, lod)
		var after := rig.nodes[1].transform * (AnimsGrill.LEAF_OFFSET + Vector3.UP * 0.014)
		_check(before.distance_to(after) < 0.004, "Fish jumped at release by %.4f" % before.distance_to(after))
		_check(rig.ids[0] == "grill_clamp0" and rig.ids[1] == "leaf_plated", "The fish must change hands at release")
		Chars.pose_lod(cook, "grill_plate", start + 5.03, lod)
		_check(rig.ids[1] == "leaf_plated", "Fish returned to the fire before the cook could leave")
		Chars.pose_lod(cook, "grill_serve", start + 9.0, lod)
		Chars.pose_lod(cook, "grill_serve", start + 15.1, lod)
		_check(rig.ids[7] == "leaf_fish" and rig.nodes[7].position.is_equal_approx(Vector3(0, 0.152, 0.275)), "Dish left the table after serving")
	cook.free()

## A rake comes upright as a hand leaves the shaft. Check the tip even when a frame skips the halfway pose.
func _rake() -> void:
	var worker := Chars.make("petani", 1)
	Chars.set_seed(worker, 0)
	var rig: Anim.Rig = worker.get_meta(&"rig")
	var tip := Vector3.ZERO
	var step := 0.0
	for i in 385:
		var t := i / 60.0
		Chars.pose_lod(worker, "draw_charcoal", t, 0)
		var at := rig.nodes[0].transform * Vector3(0, 0.3, 0)
		if i > 0:
			step = maxf(step, tip.distance_to(at))
		tip = at
	_check(step < 0.075, "Rake tip jumped %.3f in one frame" % step)
	worker.free()


func _blinks() -> void:
	for age in 3:
		var n := Chars.make("cina_f", 0, age)
		var rig: Anim.Rig = n.get_meta(&"rig")
		var sk := rig.skel
		_check(sk.get_bone_count() == Anim.B.COUNT, "Shared skeleton is missing a facial joint")
		# A small step across contact must swap the two strokes even when
		# it is smaller than the tolerance for updating a bone.
		for closed: float in [0.0, 0.5, 0.835, 0.845, 1.0, 0.845, 0.835, 0.0]:
			rig.p[Anim.J.FACE].x = closed
			Anim._face(rig, rig.p, 0.0, false)
			var eye := sk.get_bone_pose_scale(Anim.B.EYES)
			var lash := sk.get_bone_pose_scale(Anim.B.LID)
			_check((eye.z > 0.9) != (lash.z > 0.9), "Blink drew two sets of lashes or neither")
			_check((lash.z > 0.9) == (closed >= 0.84), "Blink stuck across contact")
			if closed == 0.0:
				_check(eye.is_equal_approx(Vector3.ONE), "Blink did not reopen")
			if closed == 0.5:
				_check(eye.y > 0.25 and eye.y < 0.75, "Blink skipped the half-open pose")
		n.free()

func _elephant() -> void:
	var e := Elephant.new()
	for low in [false, true]:
		e.t = 2.42
		e.pose(0.0, low)
		_check(e.skel.get_bone_pose_scale(Elephant.EYES).y < 0.1, "Elephant blink never closed")
		e.t = 2.8
		e.pose(0.0, low)
		_check(e.skel.get_bone_pose_scale(Elephant.EYES).is_equal_approx(Vector3.ONE), "Elephant blink did not reopen")
	e.root.free()

func _rail() -> void:
	var b := MB.new()
	ModelsStall.length(b, 2, 0)
	var top := 0
	var hem := 0
	for i in b.solid.v.size():
		var y := b.solid.v[i].y
		if y >= -0.02:
			top += 1
			_check(is_equal_approx(b.solid.c[i].a, 1.0), "Wind pulls the silk away from the rail")
		elif y < -0.41:
			hem += 1
			_check(b.solid.c[i].a < 0.7, "Wind cannot move the silk hem")
	_check(top > 0 and hem > 0, "Missing hanging silk")

func _potehi() -> void:
	var play := PotehiShow.new(44)
	for id: String in PotehiDolls.CAST:
		var sk: Skeleton3D = play.dolls[id].bones
		var mi := sk.get_child(0) as MeshInstance3D
		_check(mi.skin.get_bind_count() == sk.get_bone_count(), "wrong skin on " + id)
		_check(mi.mesh == PotehiDolls.mesh(id) and mi.mesh.get_surface_count() == 1, id + " needs one shared mesh")
	var lady: PotehiShow.Doll = play.dolls.lady
	var fan := lady.bones
	var spread := false
	var folded := false
	var flared := false
	var settled := false
	play.begin("dance", "lady")
	for i in 240:
		play.tick(1.0 / 30.0)
		if not lady.armed:
			continue
		play._show(lady)   # headless skips the draw
		var angle := fan.get_bone_pose_rotation(PotehiDolls.BONES).get_angle()
		spread = spread or angle < 0.12
		folded = folded or (spread and angle > 0.72 and lady.spin != 0.0)
		var fullness := fan.get_bone_pose_scale(PotehiDolls.HEM).x
		flared = flared or fullness > 1.4
		settled = settled or (flared and lady.spin == 0.0 and fullness < 1.1)
	_check(spread and folded and settled, "fan must open, fold into a turn and let the robe settle")
	play.free()

func _paper() -> void:
	var fire := JossFire.new(null, "ring", 1, Vector3.ZERO)
	var headless := Agents.HEADLESS
	Agents.HEADLESS = false   # exercise the MultiMesh updates with the dummy renderer
	_check(fire._papers.visible_instance_count == 0, "paper visible before the first offering")
	fire.feed(Vector3.UP)
	fire.tick(0.25)
	fire.feed(Vector3.UP, true)
	fire.tick(0.01)
	_check(fire._papers.visible_instance_count == 2, "lost a sheet when another was offered")
	fire.tick(JossFire.FLY + JossFire.BURN - 0.1)
	_check(fire._papers.visible_instance_count == 1, "second sheet lost when the first burned away")
	fire.tick(0.25)
	_check(fire._papers.visible_instance_count == 0 and fire.burnt == 2, "spent offerings still being drawn")
	Agents.HEADLESS = headless
	fire.free()

func _paddles() -> void:
	# A glance at the riverbank must leave both grips on the same stroke.
	var r := Anim.Rig.new()
	for left in [false, true]:
		var side := 1.0 if left else -1.0
		var z := float(ModelsBoats.PAIRS[0]) + side * ModelsBoats.PAIR_Z
		r.cue = ModelsBoats.footing(z)
		var a := PackedVector3Array()
		a.resize(Anim.J.COUNT)
		var b := a.duplicate()
		r.seed = 5
		AnimsBoats._long(a, r, 0.82 * AnimsBoats.STROKE, 0.0, left, 1.0)
		r.seed = 6
		AnimsBoats._long(b, r, 0.82 * AnimsBoats.STROKE, 0.0, left, 1.0)
		_check(absf(a[Anim.J.HEAD].y - b[Anim.J.HEAD].y) > 0.2, "Paddlers turned together")
		for j in [Anim.J.TGT_R, Anim.J.TGT_L, Anim.J.ITEM_R, Anim.J.ITEM_L]:
			_check(a[j].is_equal_approx(b[j]), "Looking aside moved the paddle")
		for foot in [Anim.J.FOOT_L, Anim.J.FOOT_R]:
			var sole := a[foot] + Vector3(side * ModelsBoats.PAIR_X, ModelsBoats.PADDLER_Y, z)
			sole.x += Anim.P_THIGH.x if foot == Anim.J.FOOT_L else -Anim.P_THIGH.x
			var hull := ModelsBoats._long_at(sole.z / ModelsBoats.LONG + 0.5)
			_check(absf(sole.y - hull[3]) < 0.003 and absf(sole.x) + 0.04 < hull[0], "Paddler's foot outside the bow")

func _porters() -> void:
	var people := Agents.new()
	var old := Agents.HEADLESS
	Agents.HEADLESS = false
	var wharf := Game.Bld.new()
	wharf.id = "pelabuhan"
	wharf.i = 8
	wharf.j = 12
	wharf.rot = PI * 0.5
	people.ship_arrive("junk", wharf)
	people._ship(9.1)
	var pair := people._crew
	_check(pair != null and pair.porters.size() == 2, "Missing harbour workers")
	if pair:
		var point := people._world(wharf, DockCrew.PIER.x, DockCrew.SEA)
		var base := pair.transform * pair.pole.position
		_check(absf(base.x - point.x) < 0.001, "Crew missed the rotated pier")
		for frame in 330:
			pair.advance(frame / 30.0, (frame / 37) % 3)
			var lowest := (pair.crate.transform * pair.crate.mesh.get_aabb()).position.y
			_check(pair.pole.position.y + lowest > DockCrew.PIER.y, "Crate hit the pier")
			_check(pair.pole.position.x < DockCrew.PIER.x - 0.09, "Pole crossed through the crew")
			for n in pair.porters:
				var rig: Anim.Rig = n.get_meta(&"rig")
				var right := cos(n.rotation.y) >= 0
				var hand := rig.skel.get_bone_global_pose(Anim.B.HAND_R if right else Anim.B.HAND_L)
				var palm := n.transform * (hand * Vector3(-Anim.GRIP.x if right else Anim.GRIP.x, Anim.GRIP.y, Anim.GRIP.z))
				var grip := palm - pair.pole.position
				_check(Vector2(grip.x, grip.y).length() < 0.005 and absf(grip.z) < 0.54, "Hand left the pole")
	people.ship_leave()
	_check(people._crew == null, "Crew still on the pier after departure")
	Agents.HEADLESS = old
	people.free()

func _duets() -> void:
	for id: String in Pentas.CAST:
		var pair := Pentas.new()
		pair.setup(id)
		_check(pair._contacts == null and pair.find_children("*", "OmniLight3D", true, false).is_empty(), "Close-up effects active in the village")
		pair.begin_closeup()
		_check(pair._contacts.instance_count == 6, "Missing stage contact shadows")
		var lamps := pair.find_children("*", "OmniLight3D", true, false)
		_check(lamps.size() == (3 if id in ["cny", "deepavali"] else 1), "Wrong lights for " + id)
		var length: float = Anim.ANIMS[pair.dance]["len"]
		var worst := 0.0
		var lift := 0.0
		for k in 240:
			pair.advance(length * k / 240.0)
			for i in 2:
				var rig: Anim.Rig = pair.players[i].get_meta(&"rig")
				var p := rig.p
				_check(is_equal_approx(rig.ph, k / 240.0), id + " lost the beat")
				lift = maxf(lift, p[Anim.J.FOOT_L].y)
				if id == "cny":
					# The two grips face each other. The tassels must clear the stage.
					worst = maxf(worst, rig.grip[i].distance_to(p[Anim.J.PROP_P]))
					_check(p[Anim.J.PROP2_P].y > 0.05, "Lantern tassel went through the deck")
				if id == "deepavali":
					for hand in 2:
						var rim := p[Anim.J.PROP_P] + Vector3(0.047 if hand == 0 else -0.047, 0, 0)
						worst = maxf(worst, rig.grip[hand].distance_to(rim))
				if id == "raya":
					_check(rig.ids[1 - i] == "joget_silk", "Handkerchief on the wrong wrist")
		_check(lift > 0.003, id + " has no footwork")
		_check(worst < 0.01, "%s prop slipped out of the hands by %.3f" % [id, worst])
		if id == "gawai":
			var lead: Anim.Rig = pair.players[0].get_meta(&"rig")
			for takeoff: float in [1.8, 5.52]:
				pair.advance((takeoff + 0.26) * length / 8)
				_check(minf(lead.p[Anim.J.FOOT_L].y, lead.p[Anim.J.FOOT_R].y) > 0.05, "Ngajat spring did not leave the floor")
				pair.advance((takeoff + 0.64) * length / 8)
				_check(is_zero_approx(minf(lead.p[Anim.J.FOOT_L].y, lead.p[Anim.J.FOOT_R].y)) and lead.p[Anim.J.HIPS].y < -0.03, "Ngajat landing missed the downbeat")
		pair.free()
	Prefs.low = true
	var saver := Pentas.new()
	saver.setup("cny")
	saver.begin_closeup()
	_check(saver.find_children("*", "OmniLight3D", true, false).is_empty(), "Extra lights active in Saver")
	saver.free()
	Prefs.low = false
