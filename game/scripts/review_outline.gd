class_name ReviewOutline
extends RefCounted
## The line round what is chosen (Outline). (Command line only.)
## --check=outline: chosen and let go of as a player does it, with a finger: the line is on the right thing or gone.
## --outline=<what>,<what>... with --shot: one picture of each: a building's id, "@N" after it for a level, "site", or
##   "who" (somebody with a load, "whocard": only tapped),
##   "marks" (a building chosen beside trees marked for clearing) or "move" (one being moved in among trees), "/<zoom>" for the distance, "+low" with Saver on, "+glow"
##   while it still glows. --timing=<rounds> besides: the time of a frame with the line
##   and without it, turn about, so that a busy machine is as busy for the one as for the other.

static var _bad := 0

static func _fail(s: String) -> void:
	print("bad: ", s)
	_bad += 1

static func _wait(m: Node, secs: float) -> void:
	await m.get_tree().create_timer(secs, true, false, true).timeout

static func _frames(m: Node, n := 3) -> void:
	for k in n:
		await m.get_tree().process_frame

static func _shut(m: Node) -> void:
	m.walk.close()
	m.ui.cancel_place()
	m.ui.close_sheet()

static func tris_of(n: GeometryInstance3D) -> int:
	var many := 1
	var mesh: Mesh = null
	if n is MultiMeshInstance3D:
		var mm := (n as MultiMeshInstance3D).multimesh
		mesh = mm.mesh
		many = mm.instance_count if mm.visible_instance_count < 0 else mm.visible_instance_count
	else:
		mesh = (n as MeshInstance3D).mesh
	var k := 0
	if mesh is ArrayMesh:
		for s in mesh.get_surface_count():
			k += maxi((mesh as ArrayMesh).surface_get_array_index_len(s), 0) / 3
	return k * many

## Somebody out of doors, with a load if anybody has one, and with room round them.
static func _somebody(m: Node) -> Agents.Unit:
	var best: Agents.Unit = null
	var top := -1.0
	for u: Agents.Unit in m.game.agents.folk:
		if not u.node.is_visible_in_tree():
			continue
		var room := 3.0
		for o: Agents.Unit in m.game.agents.folk:
			if o != u and o.node.visible:
				room = minf(room, o.pos.distance_to(u.pos))
		var s := room + (4.0 if u.cargo != "" else 0.0)
		if s > top:
			top = s
			best = u
	return best

static func pictures(m: Node, list: String) -> void:
	var g: Game = m.game
	var rounds := int(m.arg("timing", "0"))
	for what: String in list.split(",", false):
		var id := what.get_slice("/", 0).get_slice("+", 0)
		var zoom := float(what.get_slice("/", 1).get_slice("+", 0)) if what.contains("/") else 9.0
		_shut(m)
		var low := what.contains("+low")
		if Prefs.low != low:
			Prefs.low = low
			m.apply_quality()
		await _wait(m, 0.2)
		m.rig._has_goal = false
		if id == "move" or id == "marks":
			await _by_the_trees(m, id == "move")
		elif id.begins_with("who"):
			var u := _somebody(m)
			m.walk.open(u)
			if id != "whocard":
				m.walk.zoom_to = zoom
				m.walk.follow()
				m.walk._glide = false
			m.rig.target = Vector3(u.pos.x, 0, u.pos.y)
		else:
			var b: Game.Bld = g.works.jobs[0].b if id == "site" else g.find(id.get_slice("@", 0))
			if b == null:
				print("bad: no ", id)
				continue
			for k in int(id.get_slice("@", 1)) - b.lvl if id.contains("@") else 0:
				g._raise(b)
			m.ui.open_info(b)
			await _wait(m, 0.5)
			m.rig._has_goal = false
			m.rig.target = b.center() + Vector3(float(m.arg("dx", "0")), 0, float(m.arg("dz", "0")))
		m.rig.zoom = zoom
		if what.contains("+glow"):
			await _frames(m, 4)
			m.outline.set_process(false)
			m.outline._shine(0.8)
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
		else:
			await _wait(m, 0.6)
			while m.outline._for != null and m.outline._age <= Outline.GLOW:
				await m.get_tree().process_frame
			for k in 2:
				await RenderingServer.frame_post_draw
		var tris := 0
		for n: GeometryInstance3D in m.outline.on:
			tris += tris_of(n)
		print("OUTLINE %s: %d nodes, %d triangles, %s" % [what, m.outline.on.size(), tris, m.outline._style])
		m.get_viewport().get_texture().get_image().save_png(m.arg("shot").replace(".png", "_%s.png" % what.replace("/", "-").replace("+", "-").replace("@", "-")))
		m.outline.set_process(true)
		if rounds > 0:
			await _timing(m, what, rounds)
	_shut(m)

## A building at the edge of the forest: chosen, with the trees round it marked for clearing, or being moved in among them.
static func _by_the_trees(m: Node, move: bool) -> void:
	var g: Game = m.game
	var best: Game.Bld = null
	var trees: Array = []
	for b in g.blds:
		if b.id == "istana" or b.id == "jalan" or D.is_decor(b.id) or D.B[b.id].get("ore", false) or D.B[b.id].get("water", false):
			continue
		var near: Array = []
		for j in range(b.j - 3, b.j + b.d() + 3):
			for i in range(b.i - 3, b.i + b.w() + 3):
				if i >= 0 and j >= 0 and i < Terrain.N and j < Terrain.N and g.terrain.can_open(i, j) and not g.terrain.tile_plants(j * Terrain.N + i).is_empty():
					near.append(Vector2i(i, j))
		if near.size() > trees.size():
			best = b
			trees = near
	if best == null:
		print("bad: no building stands by the trees")
		return
	if move:
		m.ui.start_move(best)
		m.ui.placing["i"] = trees[0].x
		m.ui.placing["j"] = trees[0].y
		m.ui._update_ghost()
	else:
		g.terrain.show_marks(trees)
		g.terrain.bold_marks(true)
		m.ui.open_info(best)
	await _wait(m, 0.5)
	m.rig._has_goal = false
	m.rig.target = best.center()

static func _timing(m: Node, what: String, rounds: int) -> void:
	var ms: Array = [[], []]
	var info: Array = [[0, 0], [0, 0]]
	var line: Outline = m.outline
	line.set_process(false)
	var pace := Engine.time_scale
	Engine.time_scale = 0.0   # (nobody walks in or out of the picture meanwhile)
	for r in rounds * 2:
		var with := r % 2 == 1
		for n in line.on:
			if is_instance_valid(n):
				line._lay(n, Outline._chain(line._style)[0] if with else null)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var t := Time.get_ticks_usec()
		await RenderingServer.frame_post_draw
		(ms[int(with)] as Array).append((Time.get_ticks_usec() - t) / 1000.0)
		info[int(with)] = [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)]
	line.set_process(true)
	Engine.time_scale = pace
	for k in 2:
		var a: Array = ms[k]
		a.sort()
		print("TIMING %s %s: frame %.1f ms (middle of %d; best %.1f), %d draws, %d triangles" % [what, ["without", "with"][k], a[a.size() / 2], a.size(), a[0], info[k][0], info[k][1]])

# ---------- the check ----------

## Everything in the world that wears the line.
static func _worn(m: Node) -> Array:
	return m.get_tree().root.find_children("*", "GeometryInstance3D", true, false).filter(func(n: GeometryInstance3D) -> bool:
		var mat := n.material_overlay if n.material_overlay != null else n.material_override
		for style: String in Outline._chains:
			if (Outline._chains[style] as Array).has(mat):
				return not n.is_queued_for_deletion()
		return false)

## After a few frames: is the line on this node's own things and on nothing else (null: on nothing at all)?
static func _on(m: Node, root: Node3D, what: String) -> bool:
	await _frames(m)
	var worn := _worn(m)
	var ok := worn.is_empty() if root == null else not worn.is_empty()
	for n: Node in worn:
		ok = ok and root != null and (root == n or root.is_ancestor_of(n))
	if not ok:
		_fail("%s: the line is on %s" % [what, worn])
	return ok

static func _tap(m: Node, at: Vector3) -> void:
	m._on_tap(m.rig.screen_of(at))

## Nothing built within three tiles.
static func _bare(m: Node, p: Vector2) -> bool:
	for j in range(-3, 4):
		for i in range(-3, 4):
			if m.game.occ.has(Vector2i(p.floor()) + Vector2i(i, j)):
				return false
	return true

static func _put(m: Node, u: Agents.Unit, p: Vector2) -> void:
	u.pos = p
	u.node.position = Vector3(p.x, 0, p.y)
	m.rig.target = Vector3(p.x, 0, p.y)
	await _frames(m, 2)

static func check(m: Node) -> void:
	var g: Game = m.game
	var ui: UI = m.ui
	var walk: Walk = m.walk
	_shut(m)
	await _on(m, null, "nothing chosen")
	# the numbers in the stencil and the order of drawing: apart from those of the trees that are picked out
	var code := FileAccess.get_file_as_string("res://shaders/chosen_line.gdshaderinc")
	var mine := code.get_slice("compare_not_equal, ", 1).get_slice(";", 0).to_int()
	if mine <= 2:
		_fail("the line shares a number in the stencil with the picked trees")
	var mat: ShaderMaterial = Outline._chain("full")[0]
	var passes := 0
	while mat != null:
		passes += 1
		if mat.render_priority <= 7:
			_fail("the line is drawn among the picked trees' own")
		mat = mat.next_pass as ShaderMaterial
	# a building, by a tap: what is modelled wears it, the shade and the light on the ground do not
	m.rig._has_goal = false
	m.rig.zoom = 9.0
	var ist := g.find("istana")
	m.rig.target = ist.center()
	await _frames(m)
	_tap(m, ist.center())
	if ui.sel != ist:   # (somebody was standing just there)
		walk.close()
		ui.open_info(ist)
	await _on(m, ist.node, "the palace")
	if m.outline.worn(ist.mesh) == null:
		_fail("the palace itself has no line")
	var fl := HallFlag.of(ist)
	if fl != null:
		var st: Material = m.outline.worn(fl.get_node("Staff"))
		var cl: Material = m.outline.worn(fl.get_node("Cloth"))
		if st == null or cl == null or st == cl:
			_fail("the flag and its staff are not in the line")
	for n: Node in ist.node.get_children():
		if n is MeshInstance3D and (n as MeshInstance3D).mesh is PlaneMesh and (n as MeshInstance3D).material_overlay != null:
			_fail("the shade on the ground is in the line")
	for n: GeometryInstance3D in m.outline.on:
		if n.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and n.material_overlay != null:
			_fail("the passes of the line go into the shadow map as well")
	print("OUTLINE the palace: %d things in the line, %d passes, number %d" % [m.outline.on.size(), passes, mine])
	# another one, with doors
	var house := g.find("rumah")
	ui.open_info(house)
	await _on(m, house.node, "a house after the palace")
	for leaf: MeshInstance3D in house.leaves:
		if m.outline.worn(leaf) == null:
			_fail("a door that swings is not in the line")
	# raised a level while its panel is open: a new node
	var was := house.node
	if house.lvl < D.max_lvl("rumah"):
		g._raise(house)
		if house.node == was:
			_fail("(the check) the house was not made anew")
		await _on(m, house.node, "a house raised a level")
	# Saver, there and back
	var low := Prefs.low
	Prefs.low = not low
	await _wait(m, Outline.LOOK * 1.5)
	if m.outline.worn(house.mesh) != Outline._chain("full" if low else "plain")[0]:
		_fail("the line does not follow the Saver setting")
	Prefs.low = low
	await _wait(m, Outline.LOOK * 1.5)
	# moved: the frame on the ground and the trees in the way have that to themselves
	ui.start_move(house)
	await _on(m, null, "a house being moved")
	if ui.ghost == null or not ui.ghost_tile.visible:
		_fail("no frame on the ground while a house is moved")
	var wood: Array = []
	for key: int in g.terrain.tufts:
		if not g.terrain.tile_plants(key).is_empty():
			@warning_ignore("integer_division")
			wood.append(Vector2i(key % Terrain.N, key / Terrain.N))
			break
	g.terrain.show_in_way(wood, Color(1.0, 0.3, 0.25))
	if g.terrain.picked_count("hover") == 0:
		_fail("the trees in the way are not picked out")
	ui.cancel_place()
	await _on(m, null, "the move given up")
	# turned where it stands, then chosen again
	ui.open_info(house)
	g.move(house, house.i, house.j, (house.turn + 1) % 4)
	await _on(m, house.node, "a house turned round")
	# hidden interface, photograph
	walk.shy = true
	await _on(m, null, "a photograph")
	walk.shy = false
	await _on(m, house.node, "after the photograph")
	# struck by fire (what burns there is not modelled), then pulled down under the open panel
	if not g.haz.strike(house):
		print("OUTLINE (no fire could be lit)")
	await _on(m, house.node, "a house on fire")
	g.demolish(house)
	await _on(m, null, "a house pulled down")
	ui.close_sheet()
	# a building still being built
	var at := Demo.spot(g, "balak")
	var site := g.place("balak", at.x, at.y)
	if g.works.is_site(site):
		ui.open_info(site)
		await _frames(m)
		if m.outline._for != site:
			_fail("a building not finished yet is not the one chosen")
		g.works._drop(g.works.job_of(site))
		g._stand(site, false)
		await _on(m, site.node, "a building just finished, its panel open")
	ui.close_sheet()
	await _on(m, null, "the panel closed")
	# somebody
	var u := _somebody(m)
	m.rig.target = Vector3(u.pos.x, 0, u.pos.y)
	await _frames(m)
	walk.open(u)
	await _on(m, u.node, "a villager's card")
	walk.follow()
	await _on(m, u.node, "a villager followed")
	Chars.set_item(u.node, "head", "load_padi")
	for k in 12:
		await _frames(m, 1)
		Chars.pose(u.node, u.anim, k * 0.05)
	await _frames(m, 1)
	var rig: Anim.Rig = u.node.get_meta("rig")
	var load_: MeshInstance3D = rig.nodes[Anim.SLOTS.find("head")]
	if load_ == null or load_.material_overlay == null:
		_fail("what a villager carries is not in the line")
	for n: Node in u.node.get_children():
		if n is MeshInstance3D and (n as MeshInstance3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY and (n as MeshInstance3D).material_overlay != null:
			_fail("the stand-in for a villager's shadow is in the line")
	Chars.set_item(u.node, "head", "")
	u.node.visible = false   # (indoors: the figure is not drawn, and so its line is not)
	for n: Node3D in _worn(m):
		if n.is_visible_in_tree():
			_fail("a line without its villager")
	u.node.visible = true
	if walk.can_walk(u):
		walk.walk()
		var was_at := u.pos
		var open := Vector2.INF
		var wood_at := Vector2.INF
		for p: Vector2 in ReviewWays.places(m):   # in the open there is none...
			var near := ReviewWays._before(m, p)
			if open == Vector2.INF and near.is_empty() and _bare(m, p):
				await _put(m, u, p)
				await _wait(m, Outline.BAR + Outline.LOOK * 2.0)
				if m.outline._bar_t <= 0.0:
					open = p
			elif wood_at == Vector2.INF and near.any(func(e: Array) -> bool: return e[1] < 1.2 and e[2] < 0.3 and e[4] < 1.2):
				wood_at = p
			if open != Vector2.INF and wood_at != Vector2.INF:
				break
		await _put(m, u, open)
		await _wait(m, Outline.BAR + Outline.LOOK * 2.0)
		await _on(m, null, "a villager walked by the player in the open")
		await _put(m, u, wood_at)   # ...and with something before them it is there, but to be seen only where they are covered
		await _wait(m, Outline.LOOK * 2.0)
		await _on(m, u.node, "a villager walked by the player behind something")
		var pass_: ShaderMaterial = (Outline._chain("walked_plain" if Prefs.low else "walked")[0] as ShaderMaterial).next_pass
		if not m.outline.on.is_empty() and m.outline.worn(m.outline.on[0]).next_pass != pass_:
			_fail("whoever is walked wears the line of somebody chosen")
		while pass_ != null:
			if not pass_.shader.code.contains("depth_test_inverted"):
				_fail("the line of whoever is walked is seen where nothing covers them")
			pass_ = pass_.next_pass
		print("OUTLINE walked: none at %s, behind something at %s" % [open, wood_at])
		await _put(m, u, was_at)
		walk.leave()
		await _on(m, u.node, "let go of, and followed again")
	ui.set_hidden(true)
	await _on(m, null, "the interface put away")
	ui.set_hidden(false)
	walk.open(u)
	await _on(m, u.node, "the same villager again")
	# from one to another, straight on
	var v: Agents.Unit = null
	for o: Agents.Unit in g.agents.folk:
		if o != u and o.node.visible:
			v = o
			break
	walk.open(v)
	await _on(m, v.node, "another villager")
	g.dying.emit(v)
	await _on(m, null, "a villager who has died")
	walk.open(u)
	await _frames(m)
	walk.close()
	await _on(m, null, "the card closed")
	if m.outline.on.size() > 0 or m.outline._for != null or not m.outline._twins.is_empty():
		_fail("something is kept when nothing is chosen")
	print("OUTLINE %s" % ("all well" if _bad == 0 else "%d things wrong" % _bad))
