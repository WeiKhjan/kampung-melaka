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
	_check_cards(main.ui)
	main.queue_free()
	await process_frame
	await process_frame
	print("Rendering checks finished with %d failures" % failures)
	quit(1 if failures > 0 else 0)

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
