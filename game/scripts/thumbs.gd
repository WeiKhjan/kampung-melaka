class_name Thumbs
extends Node
## Renders every building (at each level), hero and resource icon once into two atlases, so the UI matches the 3D world.

var tex := {}
var _jobs: Array = []

func _icon_mesh(key: String) -> Mesh:
	var b := MB.new()
	match key:
		"padi":
			b.sph(0.3, 0, 0.26, 0, Color(0.82, 0.72, 0.5), MB.CLOTH, Vector3(1, 0.9, 0.85), 10, 6)
			for i in 9:
				b.frond(0.55, 0.07, 0.5, 0, 0.45, 0, TAU * i / 9.0, 1.0, Color(0.9, 0.75, 0.25), Color(0.98, 0.88, 0.4))
			b.cyl(0.13, 0.13, 0.05, 0, 0.44, 0, Color(0.6, 0.2, 0.15), MB.COL, 8)
		"ikan":
			b.sph(0.3, 0, 0.35, 0, Color(0.55, 0.72, 0.85), MB.COL, Vector3(1.45, 0.72, 0.42), 12, 7)
			b.sph(0.22, 0.05, 0.3, 0, Color(0.92, 0.95, 0.97), MB.COL, Vector3(1.4, 0.55, 0.44), 10, 5)
			b.box(0.2, 0.34, 0.03, -0.5, 0.18, 0, Color(0.4, 0.58, 0.75), MB.COL, Vector3(0, 0, 0.0))
			b.box(0.2, 0.12, 0.03, -0.05, 0.54, 0, Color(0.4, 0.58, 0.75))
			b.sph(0.04, 0.3, 0.4, 0.11, Color(0.08, 0.08, 0.1), MB.COL, Vector3.ONE, 6, 4)
		"daging":
			b.sph(0.27, 0.08, 0.42, 0, Color(0.72, 0.36, 0.2), MB.COL, Vector3(1.25, 0.95, 0.85), 10, 6)
			b.cyl(0.05, 0.05, 0.42, -0.42, 0.18, 0, Color(0.96, 0.94, 0.88), MB.COL, 7, Vector3(0, 0, -0.9))
			b.sph(0.085, -0.46, 0.2, 0, Color(0.96, 0.94, 0.88), MB.COL, Vector3.ONE, 7, 5)
		"kayu":
			for k in 3:
				b.cyl(0.14, 0.14, 0.8, -0.4, 0.14, -0.15 + k * 0.29 - 0.14, Color(0.6, 0.45, 0.3), MB.WOOD, 9, Vector3(0, 0, -PI * 0.5))
				b.cyl(0.11, 0.11, 0.01, 0.4, 0.14 - 0.0, -0.29 + k * 0.29, Color(0.85, 0.72, 0.5), MB.COL, 9, Vector3(0, 0, -PI * 0.5))
			for k in 2:
				b.cyl(0.14, 0.14, 0.8, -0.4, 0.39, -0.145 + k * 0.29, Color(0.55, 0.4, 0.26), MB.WOOD, 9, Vector3(0, 0, -PI * 0.5))
		"rempah":
			b.cyl(0.36, 0.26, 0.26, 0, 0, 0, Color(0.72, 0.58, 0.36), MB.WEAVE, 12)
			b.sph(0.33, 0, 0.26, 0, Color(0.16, 0.12, 0.1), MB.COL, Vector3(1, 0.35, 1), 10, 5)
			for k in 3:
				b.cyl(0.0, 0.07, 0.4, -0.12 + k * 0.12, 0.3, 0.05, Color(0.85, 0.15, 0.1), MB.COL, 7, Vector3(0.9, k * 0.8, 0.3))
		"timah":
			# a stack of tin ingots, the top one cast as a tortoise in the old "animal money" manner
			var tin := Color(0.66, 0.7, 0.76)
			for k in 3:
				b.box(0.34, 0.11, 0.2, -0.34 + k * 0.36 - 0.02, 0.0, -0.1, tin.darkened(0.06 * k), MB.GOLD)
			for k in 2:
				b.box(0.34, 0.11, 0.2, -0.17 + k * 0.36 - 0.02, 0.115, -0.1, tin.lightened(0.05), MB.GOLD)
			b.sph(0.17, 0.0, 0.3, 0.0, tin.lightened(0.12), MB.GOLD, Vector3(1.15, 0.6, 0.9), 10, 6)
			b.sph(0.06, 0.2, 0.3, 0.0, tin.lightened(0.12), MB.GOLD, Vector3.ONE, 7, 5)
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					b.sph(0.045, sx * 0.11, 0.25, sz * 0.12, tin, MB.GOLD, Vector3.ONE, 6, 4)
		"emas":
			for k in 4:
				b.cyl(0.3, 0.3, 0.085, (k % 2) * 0.05, k * 0.1, 0, Color(0.98, 0.8, 0.25), MB.GOLD, 16)
			b.cyl(0.3, 0.3, 0.085, 0.42, 0, 0.25, Color(0.98, 0.8, 0.25), MB.GOLD, 16)
		"seri":
			for k in 5:
				var a := TAU * k / 5.0
				b.sph(0.22, cos(a) * 0.24, 0.3, sin(a) * 0.24, Color(0.9, 0.16, 0.2), MB.COL, Vector3(1, 0.35, 0.8), 8, 5)
			b.cyl(0.03, 0.05, 0.36, 0, 0.3, 0, Color(0.98, 0.85, 0.3), MB.COL, 6)
			b.sph(0.07, 0, 0.68, 0, Color(1.0, 0.9, 0.3), MB.COL, Vector3.ONE, 6, 4)
			b.frond(0.5, 0.3, 0.3, 0, 0.1, 0, 0.6, 0.3, Color(0.25, 0.55, 0.25), Color(0.4, 0.7, 0.3), true)
		"hit":
			b.box(0.1, 0.7, 0.1, 0, 0, 0, Color(0.9, 0.9, 0.95), MB.GOLD, Vector3(0, 0, 0.6))
	return b.build()

## Scale and centre a model so that it exactly fills its cell as the camera sees it.
func _fit(key: String, mi: MeshInstance3D, fill: float, min_span := 1.2) -> Array:
	var basis := Basis.looking_at(-CamRig.DIR.normalized(), Vector3.UP)
	var bb := mi.mesh.get_aabb()
	var lo := Vector2(1e9, 1e9)
	var hi := Vector2(-1e9, -1e9)
	for k in 8:
		var c := bb.position + bb.size * Vector3(k & 1, (k >> 1) & 1, (k >> 2) & 1)
		var q := Vector2(c.dot(basis.x), c.dot(basis.y))
		lo = lo.min(q)
		hi = hi.max(q)
	var mid := (lo + hi) * 0.5
	var s := fill / maxf(maxf(hi.x - lo.x, hi.y - lo.y), min_span)
	return [key, mi, s, -(basis.x * mid.x + basis.y * mid.y)]

func _points(n: Node, xf: Transform3D, out: PackedVector3Array) -> void:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		var bb := (n as MeshInstance3D).mesh.get_aabb()
		for k in 8:
			out.append(xf * (bb.position + bb.size * Vector3(k & 1, (k >> 1) & 1, (k >> 2) & 1)))
	for ch in n.get_children():
		if ch is Node3D:
			_points(ch, xf * (ch as Node3D).transform, out)

## Like _fit, for a posed figure made of several parts: turned to face the camera and filling its cell.
func _fit_node(key: String, node: Node3D, fill: float) -> Array:
	node.rotation.y = PI * 0.25
	var cam := Basis.looking_at(-CamRig.DIR.normalized(), Vector3.UP)
	var pts := PackedVector3Array()
	_points(node, Transform3D(Basis(Vector3.UP, node.rotation.y), Vector3.ZERO), pts)
	var lo := Vector2(1e9, 1e9)
	var hi := Vector2(-1e9, -1e9)
	for p in pts:
		var q := Vector2(p.dot(cam.x), p.dot(cam.y))
		lo = lo.min(q)
		hi = hi.max(q)
	var mid := (lo + hi) * 0.5
	var s := fill / maxf(maxf(hi.x - lo.x, hi.y - lo.y), 0.1)
	return [key, node, s, -(cam.x * mid.x + cam.y * mid.y)]

func _viewport(px: int, cells: int, items: Array) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = Vector2i(px, px)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = float(cells)
	cam.near = 1.0
	cam.far = 200.0
	vp.add_child(cam)
	cam.position = CamRig.DIR.normalized() * 60.0
	cam.look_at(Vector3.ZERO, Vector3.UP)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.8, 0.9)
	env.ambient_light_energy = 0.75
	cam.environment = env
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-48.0), deg_to_rad(-70.0), 0)
	sun.light_energy = 0.95
	sun.light_color = Color(1.0, 0.95, 0.85)
	vp.add_child(sun)
	var right := cam.global_transform.basis.x
	var up := cam.global_transform.basis.y
	for k in items.size():
		var it: Array = items[k]
		var col := k % cells
		var row := k / cells
		var holder := Node3D.new()
		vp.add_child(holder)
		holder.position = right * (col + 0.5 - cells * 0.5) + up * (cells * 0.5 - row - 0.5)
		var node: Node3D = it[1]
		holder.add_child(node)
		var s: float = it[2]
		node.scale = Vector3(s, s, s)
		node.position = (it[3] as Vector3) * s
		var cell := float(px) / cells
		var at := AtlasTexture.new()
		at.region = Rect2(col * cell, row * cell, cell, cell)
		tex[it[0]] = at
	return vp

func build() -> void:
	# buildings, at every level
	var big: Array = []
	var ids: Array = ["istana"]
	ids.append_array(D.ORDER)
	ids.append_array(["junk", "dhow"])
	for id: String in ids:
		var maxl := D.max_lvl(id) if D.B.has(id) else 1
		var w := float(D.B[id]["w"]) if D.B.has(id) else 1.0
		var d := float(D.B[id]["d"]) if D.B.has(id) else 1.0
		for lv in range(1, maxl + 1):
			var mi := MeshInstance3D.new()
			mi.mesh = Models.mesh(id, lv, 0)
			big.append(_fit("%s%d" % [id, lv], mi, 0.9))
	var vp1 := _viewport(2048, 8, big)
	# small icons and portraits
	var small: Array = []
	for key: String in ["padi", "ikan", "daging", "kayu", "rempah", "timah", "emas", "seri", "hit"]:
		var mi := MeshInstance3D.new()
		mi.mesh = _icon_mesh(key)
		small.append(_fit(key, mi, 0.84, 0.1))
	var pops := Chars.make("petani", 0)
	Chars.pose(pops, "idle", 0.0)
	small.append(_fit_node("pop", pops, 0.84))
	var pk := Chars.make("pendekar", 0)
	Chars.pose(pk, "silat", 0.3)
	small.append(_fit_node("troops", pk, 0.84))
	for h: String in D.HERO_ORDER:
		var c := Chars.make(D.HEROES[h]["kind"], 0)
		Chars.pose(c, "idle", 0.0)
		small.append(_fit_node("hero_" + h, c, 0.88))
	var vp2 := _viewport(1024, 6, small)
	if DisplayServer.get_name() == "headless":
		return   # nothing is drawn without a screen (automated checks)
	for k in 3:
		await RenderingServer.frame_post_draw
	for pair in [[vp1, big], [vp2, small]]:
		var vp: SubViewport = pair[0]
		var img := vp.get_texture().get_image()
		img.generate_mipmaps()
		var it := ImageTexture.create_from_image(img)
		for e: Array in pair[1]:
			(tex[e[0]] as AtlasTexture).atlas = it
		vp.queue_free()

func get_tex(key: String) -> Texture2D:
	return tex.get(key, null)

## Renders the picture used for the app icon (run with `-- --icon=/path/out.png`; tools/make_icons.py finishes it).
func render_icon(path: String) -> void:
	var holder := Node3D.new()
	var b := MB.new()
	b.cyl(2.5, 2.2, 0.5, 0, -0.5, 0, MB.C("6f9a45"), MB.COL, 40)
	b.cyl(2.2, 1.6, 0.7, 0, -1.2, 0, MB.C("8a6844"), MB.COL, 40)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	b.at(-1.55, 0, 0.5, 0.4, 0.8)
	Props.coconut_palm(b, rng, 3.3)
	b.at(1.5, 0, -1.2, 2.0, 0.62)
	Props.coconut_palm(b, rng, 3.0)
	b.at(2.0, 0, 0.1, 0, 1.1)
	Props.bush(b, rng, MB.C("e0483c"))
	b.at(-0.9, 0, 1.75, 0, 1.0)
	Props.bush(b, rng, MB.C("f2d24a"))
	b.at(0.3, 0, 1.45, 0, 1.3)
	Props.pelita(b, 0, 0)
	b.reset()
	holder.add_child(b.instance(true))
	var house := MeshInstance3D.new()
	house.mesh = Models.mesh("rumah", 2, 1)
	house.scale = Vector3.ONE * 1.25
	house.position = Vector3(-1.25, 0, -1.45)
	holder.add_child(house)
	var hero := Chars.make("pendekar", 0)
	Chars.pose(hero, "silat", 0.3)
	hero.scale *= 2.3
	hero.position = Vector3(1.0, 0, 0.75)
	hero.rotation.y = 0.9
	holder.add_child(hero)
	RenderingServer.global_shader_parameter_set("night_glow", 0.55)
	var vp := _viewport(1024, 1, [["app", holder, 0.168, Vector3(0, -1.15, 0)]])
	for k in 4:
		await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(path)
