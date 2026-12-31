extends SceneTree
## godot --headless --path game --script ../tools/test_models.gd
## Exercise the procedural catalogue without loading a town or changing a save.

var failures := 0
var counts := {}
var triangles := {}
var unique := {}
var unique_triangles := 0

func _initialize() -> void:
	MB.init_materials()
	Anim.ready()
	_check_round_ends()
	_check_wildlife()
	for id: String in D.B:
		if D.is_decor(id):
			var info: Dictionary = ModelsDecor.CATALOGUE[id]
			var heaviest := 0
			for variant in int(info.variants):
				for mask in (16 if D.joins(id) else 1):
					var v := ModelsDecor.pack(variant, mask)
					var piece := Models.mesh(id, 1, v)
					_check("decor", "%s/%d" % [id, v], piece)
					if mask == 0 and piece != null:
						heaviest = maxi(heaviest, Sheet.tris(piece))
			if heaviest != int(info.tris):
				push_error("%s has up to %d triangles standing alone, the catalogue says %d" % [id, heaviest, info.tris])
				failures += 1
			continue
		for level in range(1, D.max_lvl(id) + 1):
			var base := Models.mesh(id, level)
			if Game.glow_of(id) > 0.0:
				_check_lights(id, base)
			for variant in 3:
				var model := Models.mesh(id, level, variant)
				_check("building", "%s@%d#%d" % [id, level, variant], model)
				var distinct := (id == "rumah" and variant != 0) or (id == "kubur" and variant == 1)
				if (model != base) != distinct:
					push_error("Unexpected mesh sharing for %s@%d#%d" % [id, level, variant])
					failures += 1
				if D.GRAVES.has(id) and variant == 0:   # a burial ground is drawn once more for each way it can be turned
					var turned := [base]
					for turn in [1, 2, 3]:
						var t := Models.mesh(id, level, Pusara.variant(id, turn))
						_check("building", "%s@%d turned %d" % [id, level, turn], t)
						if turned.has(t):
							push_error("A burial ground turned %d is not drawn for itself: %s@%d" % [turn, id, level])
							failures += 1
						turned.append(t)
				if id == "rumah":
					var door := Models.mesh("door_leaf", level, variant)
					_check("door", "%d#%d" % [level, variant], door)
					if variant and door == Models.mesh("door_leaf", level):
						push_error("Lost door variant %d#%d" % [level, variant])
						failures += 1
	for id: String in ["dhow", "junk", "lanun", "rice", "sisi_melayu", "sisi_cina", "sisi_india", "sisi_kadazan", "sisi_iban"]:
		_check("model", id, Models.mesh(id))
	for id: String in Chars.COSTUMES:
		for age in 3:
			for v in VillageDress.count(id, age):
				var data := Chars._meshes(id, v, age)
				_check("villager", "%s/%d/%d" % [id, v, age], data.mesh, true)
	for id: String in Chars.ANIMALS:
		var beast := Chars.make_animal(id)
		Chars.pose_animal(beast, 1.0, 0.3)
		_check_parts("animal part", id, beast)
	for k in Cat.COATS.size():
		var cat := Cat.make(k)
		Cat.pose(cat, 0.4, 1.0)
		_check_parts("cat part", str(k), cat)
	for k in LionDance.LOOK.size():
		var lion := LionDance.make(k)
		lion.play("dance")
		lion.advance(0.12)
		_check_parts("lion dance", str(k), lion)
	var wing := ShaderMaterial.new()
	wing.shader = load("res://shaders/fx_wing.gdshader")
	for species: int in Flight.Species.values():
		_check("flight", str(species), Flight.mesh(species, 0.4, wing))
	_check_site()
	for id: String in Anim.ITEMS:
		_check("item", id, Anim.item(id))
	for source: GDScript in [ModelsFest, ModelsStage, ModelsRaya, ModelsTemple, Props]:
		for method: Dictionary in source.get_script_method_list():
			var id := String(method.name)
			if id.begins_with("_") or method.args.is_empty() or method.args[0].name != &"b":
				continue
			var required: int = method.args.size() - method.default_args.size()
			if source == Props and required == 2 and method.args[1].name == &"rng":
				for detail in [1, 3]:
					Props.lean = detail
					var rng := RandomNumberGenerator.new()
					rng.seed = 7
					var plant := MB.new()
					Callable(source, id).call(plant, rng)
					_check("scenery" if detail == 1 else "distant scenery", id, plant.build())
				Props.lean = 1
			elif required == 1:
				var b := MB.new()
				Callable(source, id).call(b)
				_check("prop", id, b.build())
	var rocks := MB.new()
	var rock_rng := RandomNumberGenerator.new()
	rock_rng.seed = 7
	Props.pinnacles(rocks, rock_rng, Rect2(0, 0, 6, 6), 12, func(_x, _z): return 0.0)
	_check("landmark", "pinnacles", rocks.build())
	for fest: String in ModelsFest.FESTS + ["founding", "lantern"]:
		_check("festival decor", fest, ModelsStage.decor_mesh(fest, 3.0, 2.0))
	var checked := 0
	for group: String in counts:
		checked += counts[group]
		print(group, " meshes ", counts[group], ", triangles ", triangles[group])
	print("Checked ", checked, ". Unique meshes ", unique.size(), ", triangles ", unique_triangles, ", failures ", failures)
	quit(1 if failures else 0)

func _check_round_ends() -> void:
	var b := MB.new()
	b.sph(0.01, 0, 0, 0, Color.WHITE, MB.COL, Vector3.ONE, 4, 4)
	b.lathe(PackedVector2Array([Vector2.ZERO, Vector2(0.1, 0.1), Vector2(0, 0.2)]), 0, 0, 0, Color.WHITE, MB.COL, 4, Vector3.ZERO, 0.25, false)
	var f := b.solid
	# Both primitives keep their UV seam and pole vertices for painting.
	if f.v.size() != 25 + 15 or f.idx.size() != (24 + 8) * 3:
		push_error("Unexpected smooth sphere or closed lathe topology")
		failures += 1
	for i in range(0, f.idx.size(), 3):
		var p := f.v[f.idx[i]]
		if (f.v[f.idx[i + 1]] - p).cross(f.v[f.idx[i + 2]] - p).length_squared() < 1e-16:
			push_error("Zero-area triangle at a smooth pole")
			failures += 1
			break
	var rough := MB.new()
	rough.sph(0.01, 0, 0, 0, Color.WHITE, MB.COL, Vector3.ONE, 4, 4, 0.4)
	if rough.solid.idx.size() != 32 * 3:
		push_error("Rough poles need both triangles when their heights differ")
		failures += 1

func _check_wildlife() -> void:
	var bat := SmallArt.mesh("bat").surface_get_arrays(0)
	var sides := {}
	for i in bat[Mesh.ARRAY_VERTEX].size():
		if bat[Mesh.ARRAY_TEX_UV2][i].x > 0.0 and bat[Mesh.ARRAY_TEX_UV][i].x > 0.0:
			sides[signf(bat[Mesh.ARRAY_VERTEX][i].x)] = true
	if not sides.has(-1.0) or not sides.has(1.0):
		push_error("Both bat wingtips need a fold weight")
		failures += 1
	for id: String in ["swallow", "swallow_fly"]:
		var mesh := SmallArt.mesh(id)
		var cutoff := mesh.get_aabb().position.z * 0.85
		sides.clear()
		for p: Vector3 in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if p.z < cutoff:
				sides[signf(p.x) if absf(p.x) > 0.005 else 0.0] = true
		if not sides.has(-1.0) or not sides.has(1.0) or sides.has(0.0):
			push_error("Missing forked tail on " + id)
			failures += 1
	for id: String in ["dragonfly_blue", "dragonfly_red"]:
		var mesh := SmallArt.mesh(id)
		var phases := {}
		for uv: Vector2 in mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]:
			if uv.x < 0.0:
				phases[uv.y] = true
		if mesh.surface_get_material(0) != SmallArt.wing() or not phases.has(0.0) or phases.size() != 3:
			push_error("Expected a still body and two wing phases on " + id)
			failures += 1
	var heron := SmallArt.mesh("heron_fly").surface_get_arrays(0)
	var egret := SmallArt.mesh("egret_fly").surface_get_arrays(0)
	if heron[Mesh.ARRAY_COLOR] == egret[Mesh.ARRAY_COLOR]:
		push_error("A flying grey heron needs its own plumage")
		failures += 1

func _check_lights(id: String, model: ArrayMesh) -> void:
	var lights: Array = model.get_meta(&"lights", [])
	if id in ["rumah", "pelita"] and lights.is_empty():
		push_error("Missing lamps on " + id)
		failures += 1
	for light: Array in lights:
		if not model.get_aabb().grow(0.001).has_point(light[0]) or light[1] <= 0.0:
			push_error("Invalid lamp bounds on " + id)
			failures += 1
	var plan := Vector2(D.B[id].w, D.B[id].d)
	var pool := Game._pool_mesh(model, plan, Game.glow_of(id))
	_check("lamplight", id, pool)
	if pool.surface_get_array_index_len(0) != (1 + lights.size()) * 6 or pool != Game._pool_mesh(model, plan, Game.glow_of(id)):
		push_error("Expected one shared ground and halo mesh on " + id)
		failures += 1

func _check_parts(group: String, id: String, root_node: Node3D) -> void:
	var parts := root_node.find_children("*", "MeshInstance3D", true, false)
	if parts.is_empty():
		push_error("Missing parts on %s %s" % [group, id])
		failures += 1
	for part: MeshInstance3D in parts:
		_check(group, id, part.mesh)
	root_node.free()

func _check_site() -> void:
	for id: String in ["rumah", "sawah"]:
		var plan := Vector2(D.B[id].w, D.B[id].d)
		_check("construction", id, ModelsSite.ground(plan))
		for side in 4:
			_check("construction", id, ModelsSite.fence(plan.x, plan.y, side, 0.4, 1.3))
		for stage in 4:
			_check("construction", id, ModelsSite.frame(plan, id, 0.5, stage))
			_check("construction", id, ModelsSite.scaffold(1.3, 0.5, stage))
	_check("construction", "materials", ModelsSite.stack(["kayu", "padi", "timah", "rempah", "emas"]))

func _check(group: String, id: String, mesh: ArrayMesh, rigged := false) -> void:
	if mesh == null or mesh.get_surface_count() == 0 or not mesh.get_aabb().is_finite():
		push_error("Missing or invalid %s %s" % [group, id])
		failures += 1
		return
	var total := 0
	for index in mesh.get_surface_count():
		var n := mesh.surface_get_array_index_len(index)
		if n <= 0 or n % 3 != 0 or mesh.surface_get_material(index) == null:
			push_error("Invalid surface on %s %s" % [group, id])
			failures += 1
		if rigged and (mesh.surface_get_format(index) & Mesh.ARRAY_FORMAT_BONES) == 0:
			push_error("Missing skeleton on " + id)
			failures += 1
		total += int(n / 3)
	if not unique.has(mesh):
		unique[mesh] = true
		unique_triangles += total
	counts[group] = counts.get(group, 0) + 1
	triangles[group] = triangles.get(group, 0) + total
