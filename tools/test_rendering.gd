extends SceneTree
## godot --headless --path game --script ../tools/test_rendering.gd -- --fresh --seed=835
## Check visibility and asset loading without depending on GPU timings.

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1

func _run() -> void:
	RenderingServer.render_loop_enabled = false
	_check_plants()
	_check_maps()
	var main := load("res://main.tscn").instantiate() as Node
	root.add_child(main)
	while main.ui == null or main.moments == null:
		await process_frame
	if main.arg("compare") != "" and DisplayServer.get_name() != "headless":
		await _check_views(main)
	await _check_pentas(main)
	_check_cards(main.ui)
	await _check_light(main)
	# Closing a village mid-conversation must release both partners even
	# when the game clock is paused and their animation cannot finish.
	var people: Agents = main.game.agents
	var pair := people.folk.slice(0, 2)
	if pair.size() == 2:
		pair[0].mate = pair[1]
		pair[1].mate = pair[0]
	main.queue_free()
	await process_frame
	await process_frame
	for u in pair:
		_check(u.mate == null, "Conversation survived village teardown")
	print("Rendering checks finished with %d failures" % failures)
	quit(1 if failures > 0 else 0)

func _check_pentas(main: Node) -> void:
	var g: Game = main.game
	var ui: UI = main.ui
	var b := Game.Bld.new()
	b.id = "pentas_kecil"
	b.node = Node3D.new()
	g.add_child(b.node)
	b.node.rotation.y = PI
	g.blds.push_front(b)
	var last := g.fest.today
	var hour := g.sky.t
	g.sky.t = 0.32
	for id: String in Pentas.CAST:
		g.fest.today = Festival.entry(id)
		g.fest._stage_call()
		var act := g.fest.pentas
		_check(is_instance_valid(act) and act.programme == id, "Wrong programme for " + id)
		g.fest._stage_call()
		_check(g.fest.pentas == act, "Festival restarted a duet mid-step")
	g.sky.t = 0.73
	g.fest._stage_call()
	_check(g.fest.pentas == null, "Players stayed past the final show")
	g.fest.today = last
	g.sky.t = hour
	var speed := ui.speed
	var enabled := ui.rig.enabled
	var visible := g.agents.visible
	if ui.title != null:
		ui._leave_title()
	ui.open_info(b)
	_check(main.outline.chosen() == b, "Stage selection missing before playback")
	ui._playbill(b)
	_check(ui._card_box.get_child_count() == Pentas.CAST.size() + 1, "Missing stage choices")
	var kind := ui.sheet_kind
	var sel: Game.Bld = ui.sel
	var title := ui.title
	ui.title = null
	ui.sheet_kind = "info"
	ui.sel = b
	_check(main.outline.chosen() == b, "The chosen stage has no line round it")
	(ui._card_box.get_child(1) as Button).pressed.emit()
	var show := ui.rig.front_row
	_check(is_instance_valid(show) and show.watching and not ui.rig.enabled, "Stage view did not open")
	if is_instance_valid(show):
		_check(main.outline.chosen() == null, "Selection line visible in the front row")
		_check(not g.agents.visible and show.is_visible_in_tree(), "Passers-by must stay clear of the close-up")
		ui.rig.refresh()
		_check(ui.rig.cam.global_basis.z.z < -0.9, "Camera missed a turned stage")
		g.fest._stage_call()
		_check(g.fest.pentas == show, "Calendar interrupted a requested performance")
		_check(main.outline.chosen() == null, "The line of the chosen stage runs through the close-up")
	ui.title = title
	ui.sheet_kind = kind
	ui.sel = sel
	ui.close_card()
	await process_frame
	_check(main.outline.chosen() == b, "Stage selection did not return after playback")
	ui.close_sheet()
	g.blds.erase(b)
	b.node.queue_free()
	await process_frame
	_check(ui.rig.front_row == null and ui.speed == speed and ui.rig.enabled == enabled, "Stage view did not release camera or clock")
	_check(g.agents.visible == visible, "Villagers stayed hidden after leaving the close-up")

## Compare the same instant with and without culling. No simulation tick,
## camera change, or shader time passes between the two draws.
func _check_views(main: Node) -> void:
	main.rig.enabled = false
	main.rig._has_goal = false
	main.moments.on = false
	main.ui.visible = false
	main.walk.visible = false
	main.sky.speed = 0.0
	for frame in 36:
		await process_frame
	var views := [
		["square", 28, 24, 12, 0.25], ["close", 27, 24, 4, 0.09], ["lamp", 28, 25, 17, 0.72],
		["river", 16, 23, 9, 0.16], ["island", 29, 29, 76, 0.52]]
	if main.arg("demo") == "start":
		views = [
			["glade", 30, 20, 11.5, 0.08], ["jungle", 16, 13, 6, 0.25],
			["start", 31, 27, 27, 0.32], ["vista", 29, 29, 76, 0.2]]
	for view: Array in views:
		main.rig.target = Vector3(view[1], 0, view[2])
		main.rig.zoom = view[3]
		main.rig.refresh()
		main.sky.t = view[4]
		for frame in 4:
			await process_frame
		RenderingServer.force_draw(true, 0)
		RenderingServer.force_draw(true, 0)
		var pixels := root.get_texture().get_image().get_data()
		var draws := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		var prim := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		main.terrain.sun = null  # keep actual lighting, submit all plants
		RenderingServer.force_draw(true, 0)
		_check(pixels == root.get_texture().get_image().get_data(), "Culling changed pixels in " + view[0])
		main.terrain.sun = main.sky.sun
		print("%s  %d draws  %d primitives" % [view[0], draws, prim])
	main.ui.visible = true

func _check_plants() -> void:
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.0
	cam.position = Vector3(10, 0, 10)
	root.add_child(cam)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, -90, 0)
	sun.shadow_enabled = true
	root.add_child(sun)
	var mm := MultiMesh.new()
	mm.mesh = BoxMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var xs := [Transform3D(Basis.IDENTITY, Vector3(4, 6, 0)),
		Transform3D(Basis.IDENTITY, Vector3(10, 0, 0)),
		Transform3D(Basis.IDENTITY, Vector3(30, 0, 0))]
	var colors := [Color.RED, Color.GREEN, Color.BLUE]
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i])
		mm.set_instance_color(i, colors[i])
	var plants := preload("res://scripts/plant_batches.gd").new()
	plants.add(mm, null, xs.duplicate(), colors)
	plants.update(cam, sun, -1.0)
	_check(mm.visible_instance_count == 2, "Keep a tree outside the frame that casts a shadow into it")
	sun.shadow_enabled = false
	plants.update(cam, sun, -1.0)
	_check(mm.visible_instance_count == 1, "Only the middle tree is in the frame")
	var cleared := Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), xs[1].origin)
	plants.move(mm, 1, cleared)
	_check(mm.visible_instance_count == 0, "Clear the visible tree after a slot swap")
	cam.position.x = 30
	plants.update(cam, sun, -1.0)
	_check(plants.plant_transform(mm, 1) == cleared, "Picking a cleared tree ignores its former GPU slot")
	plants.move(mm, 1, xs[1])
	_check(plants.plant_transform(mm, 1) == xs[1], "An off-screen mark follows regrowth")
	_check(mm.visible_instance_count == 1, "Regrowth outside the frame stays hidden")
	cam.position.x = 10
	plants.update(cam, sun, -1.0)
	_check(mm.visible_instance_count == 1, "Panning back restores the tree")
	if DisplayServer.get_name() != "headless":
		_check(mm.get_instance_transform(0).is_equal_approx(xs[1]), "Restore the right transform")
		_check(mm.get_instance_color(0).is_equal_approx(colors[1]), "Restore the right tint")
	plants.update(cam, null, -1.0)
	_check(mm.visible_instance_count == 3, "A view without a sun keeps all plants")
	cam.free()
	sun.free()

func _check_maps() -> void:
	var look := Look.new()
	var game := Game.new()
	var road := Game.Bld.new()
	road.id = "jalan"
	road.lvl = 2
	game.blds.append(road)
	look._paint_buildings(game)
	look._paint_land()
	var initial := look._last_land
	look._heat[1] = 1.0
	look._paint_land()
	_check(look._last_land[4] > 0, "Footsteps appear on open land")
	look._heat[1] = 0.0
	look._paint_land()
	_check(look._last_land == initial, "Faded footprints leave no permanent wear")
	look.set_canopy(1, 2.0)
	look._paint_land()
	_check(look._last_land[6] > 0 and look._levels[0] == 2, "Tree cover changes independently of roads")
	game.blds.clear()
	look._paint_buildings(game)
	_check(look._levels[0] == 0, "Removing the last road clears the map")
	look.free()
	game.free()

func _check_cards(ui: UI) -> void:
	ui.show_sites(Callable())
	var pics: Array[TextureRect] = []
	for card in ui._cards:
		var pic := card.get_child(0).get_child(0) as TextureRect
		_check(pic != null, "Missing settlement picture")
		if pic == null:
			return
		pics.append(pic)
	_check(pics.size() == Terrain.SITES.size(), "One picture per site")
	for i in pics.size():
		_check((pics[i].texture != null) == (i == ui._shown), "Decode only the first visible picture")
	for i in pics.size():
		ui._site_map.hovered.emit(i)
		_check(pics[i].texture != null, "Missing picture on hover at site %d" % i)
	ui.rui.show_picker(Callable())
	for id: String in Cabaran.ORDER:
		var card: Control = ui.rui._cards[id]
		var pic := card.get_child(0).get_child(0) as TextureRect
		_check(pic != null and pic.texture != null, "Missing picture for challenge %s" % id)

## The costly light is drawn only where it shows: the mirror in the water (StillWater), one draw for the shadows of all
## people (CrowdShade), the light of the lamps in damp air (pool.gdshader).
func _check_light(main: Node) -> void:
	var land: Terrain = main.game.terrain
	var was: Array = [main.rig.target, main.rig.zoom, main.rig.enabled, Prefs.low]
	main.rig.enabled = false
	main.rig._has_goal = false
	main.set_process(false)   # (behind the title the view drifts about)
	Prefs.low = false
	var river := Vector3(Terrain.river_x(24.0), 0, 24.0)
	var dry := Vector3.INF
	for x in range(20, 40):
		var wet := false
		for dz in range(-6, 7):
			for dx in range(-6, 7):
				wet = wet or land.tile(x + dx, 24 + dz) == Terrain.WATER
		if not wet:
			dry = Vector3(x, 0, 24)
			break
	_check(dry != Vector3.INF, "No dry ground to look at")
	for look: Array in [["the river", river, 6.0, false, true], ["dry ground", dry, 3.0, false, false], ["the river from high up", river, 60.0, false, false],
			["the river again", river, 9.0, false, true], ["the river on Saver", river, 6.0, true, false]]:
		main.rig.target = look[1]
		main.rig.zoom = look[2]
		main.rig.refresh()
		Prefs.low = look[3]
		for frame in 900:
			await process_frame
			if land.still.on == look[4] and ("#define MIRROR" in land.water_mat.shader.code) == look[4] and frame > 30:
				break
		_check(land.still.on == look[4], "The mirror in the water at %s: %s (water at %d of 81 places)" % [look[0], land.still.on, StillWater.water_seen(land, main.rig.cam)])
		_check(("#define MIRROR" in land.water_mat.shader.code) == look[4], "The water wears the wrong shader at " + str(look[0]))
	main.rig.target = was[0]
	main.rig.zoom = was[1]
	main.rig.enabled = was[2]
	Prefs.low = was[3]
	main.set_process(true)
	main.rig.refresh()
	# the shadows: whoever is about has one, in the right place, and their own ball is switched off until they leave
	var people: Agents = main.game.agents
	var all := CrowdShade.new(people)
	people.add_child(all)
	all._process(0.0)
	var about: Array[Agents.Unit] = []
	for l: Array[Agents.Unit] in people._everyone:
		for u: Agents.Unit in l:
			if not u.gone and u.node.is_visible_in_tree():
				about.append(u)
	_check(about.size() > 0 and all.multimesh.visible_instance_count == about.size(), "%d shadows for %d people" % [all.multimesh.visible_instance_count, about.size()])
	for k in about.size():
		var ball: MeshInstance3D = about[k].node.get_meta(&"shade")
		_check(not ball.visible and ball.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY, "A shadow is drawn twice")
		_check(all._of == people and ball.global_position.distance_to(about[k].node.global_position) < 0.4, "A shadow stands away from its owner")
	if not about.is_empty():
		var one := about[0]
		var ball: MeshInstance3D = one.node.get_meta(&"shade")
		one.gone = true
		all._process(0.0)
		_check(ball.visible, "Whoever leaves the kampung loses their shadow")
		one.gone = false
	all.free()
	for u in about:
		(u.node.get_meta(&"shade") as MeshInstance3D).visible = true
