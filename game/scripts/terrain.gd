class_name Terrain
extends Node3D
## The diorama itself: a 32x32 tile block with a river, the Straits shore, a waterfall hill and jungle.

const N := 32
const GRASS := 0
const SAND := 1
const WATER := 2
const JUNGLE := 3
const ROCK := 4
const SEA_Z := 27.0
const WATER_Y := -0.07
const RES := 3          # ground vertices per tile
const CHUNK := 8        # tiles per ground chunk (keeps the per-mesh light count low)
const BRIDGE_ROWS := [13, 21]

var tiles := PackedByteArray()
var bridge := {}                      # Vector2i -> true (walkable water tiles)
var tufts := {}                       # tile index -> Array of [MultiMesh, instance index]
var _noise := FastNoiseLite.new()
var soft_tex: GradientTexture2D

static func river_x(z: float) -> float:
	return 7.4 + 1.1 * sin((z - 6.5) * 0.42) + 0.35 * sin(z * 1.1)

static func hill(x: float, z: float) -> float:
	var hd := Vector2(x - 2.4, z - 2.4).length()
	return 3.7 * smoothstep(5.5, 2.4, hd) + 0.5 * smoothstep(3.0, 0.5, hd)

## Signed distance to open water; negative inside the river, pond or sea.
static func water_dist(x: float, z: float) -> float:
	var d := 99.0
	if z > 6.2:
		d = absf(x - river_x(z)) - 0.95 - 0.7 * smoothstep(23.0, 27.5, z)
	d = minf(d, Vector2(x - 7.1, z - 6.7).length() - 1.45)
	d = minf(d, SEA_Z + 0.25 * sin(x * 0.55) - z)
	return d

func height(x: float, z: float) -> float:
	var wd := water_dist(x, z)
	var h: float
	if wd < 0.0:
		h = -0.55 * smoothstep(0.0, 0.9, -wd)
	else:
		h = 0.0
	h += hill(x, z) * (1.0 + 0.16 * _noise.get_noise_2d(x * 9.0, z * 9.0))
	return h

## Height agents stand at (bridges lift them over the water).
func walk_y(x: float, z: float) -> float:
	if bridge.has(Vector2i(int(floor(x)), int(floor(z)))):
		return 0.13
	return maxf(height(x, z), WATER_Y - 0.12)

func tile(i: int, j: int) -> int:
	if i < 0 or j < 0 or i >= N or j >= N:
		return ROCK
	return tiles[j * N + i]

func buildable(i: int, j: int) -> bool:
	var t := tile(i, j)
	return (t == GRASS or t == SAND) and not bridge.has(Vector2i(i, j))

func walkable(i: int, j: int) -> bool:
	var t := tile(i, j)
	return t == GRASS or t == SAND or t == JUNGLE or bridge.has(Vector2i(i, j))

func near_water(i: int, j: int, w: int, d: int) -> Vector2i:
	# returns the direction (unit vector) to adjacent water for a footprint, or ZERO
	for dir: Vector2i in [Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1)]:
		var cnt := 0
		var total := w if dir.y != 0 else d
		for k in total:
			var ti := (i + k) if dir.y != 0 else (i - 1 if dir.x < 0 else i + w)
			var tj := (j - 1 if dir.y < 0 else j + d) if dir.y != 0 else (j + k)
			if tile(ti, tj) == WATER and not bridge.has(Vector2i(ti, tj)):
				cnt += 1
		if cnt * 2 >= total:
			return dir
	return Vector2i.ZERO

func _init() -> void:
	_noise.seed = 7
	_noise.frequency = 0.08
	tiles.resize(N * N)
	for j in N:
		for i in N:
			var x := i + 0.5
			var z := j + 0.5
			var t := GRASS
			if water_dist(x, z) < 0.12:
				t = WATER
			elif hill(x, z) > 0.3:
				t = ROCK
			elif z > SEA_Z - 2.4:
				t = SAND
			elif x < river_x(z) - 1.0 or z < 5.6:
				t = JUNGLE
			tiles[j * N + i] = t
	for j: int in BRIDGE_ROWS:
		for i in N:
			if tile(i, j) == WATER:
				bridge[Vector2i(i, j)] = true
	soft_tex = GradientTexture2D.new()
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.4, Color(1, 1, 1, 0.5))
	soft_tex.gradient = g
	soft_tex.fill = GradientTexture2D.FILL_RADIAL
	soft_tex.fill_from = Vector2(0.5, 0.5)
	soft_tex.fill_to = Vector2(1.0, 0.5)
	soft_tex.width = 64
	soft_tex.height = 64

func _ready() -> void:
	_build_ground()
	_build_water()
	_build_fall()
	_build_bridges()
	_build_plants()

func _ground_color(x: float, z: float, h: float, wd: float) -> Color:
	var n := _noise.get_noise_2d(x * 3.0, z * 3.0) * 0.5 + 0.5
	var n2 := _noise.get_noise_2d(x * 11.0 + 40.0, z * 11.0) * 0.5 + 0.5
	var c := MB.C("54863f").lerp(MB.C("689645"), n).lerp(MB.C("82a152"), n2 * 0.3)
	var jungle := smoothstep(0.4, -0.6, x - (river_x(z) - 1.0)) if z > 5.6 else 1.0
	jungle = maxf(jungle, smoothstep(6.4, 5.0, z))
	c = c.lerp(MB.C("4f7636").lerp(MB.C("5f8040"), n2), jungle * 0.85)
	var beach := smoothstep(SEA_Z - 3.0 + n * 0.8, SEA_Z - 1.9, z)
	c = c.lerp(MB.C("e2cf9c").lerp(MB.C("d2b87e"), n2), beach)
	c = c.lerp(MB.C("b09a6a"), smoothstep(0.5, 0.05, wd) * 0.9)
	if wd < 0.0:
		c = MB.C("9c8a60").lerp(MB.C("3d5a52"), smoothstep(0.0, 0.7, -wd))
	var hl := hill(x, z)
	if hl > 0.05:
		var rockc := MB.C("857d70").lerp(MB.C("6a6258"), n2).lerp(MB.C("5f7a44"), smoothstep(0.45, 0.8, n) * 0.7)
		c = c.lerp(rockc, smoothstep(0.1, 0.7, hl))
	return c

func _build_ground() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/ground.gdshader")
	var step := 1.0 / RES
	for cz in range(0, N, CHUNK):
		for cx in range(0, N, CHUNK):
			var v := PackedVector3Array()
			var nn := PackedVector3Array()
			var cc := PackedColorArray()
			var idx := PackedInt32Array()
			var cnt := CHUNK * RES + 1
			for b in cnt:
				for a in cnt:
					var x := cx + a * step
					var z := cz + b * step
					var h := height(x, z)
					v.append(Vector3(x, h, z))
					var e := 0.12
					nn.append(Vector3(height(x - e, z) - height(x + e, z), 2.0 * e, height(x, z - e) - height(x, z + e)).normalized())
					cc.append(_ground_color(x, z, h, water_dist(x, z)))
			for b in cnt - 1:
				for a in cnt - 1:
					var i0 := b * cnt + a
					idx.append(i0); idx.append(i0 + 1); idx.append(i0 + cnt + 1)
					idx.append(i0); idx.append(i0 + cnt + 1); idx.append(i0 + cnt)
			# cut sides of the diorama block
			var edges: Array = []
			if cz == 0: edges.append([Vector3(cx, 0, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)])
			if cz + CHUNK == N: edges.append([Vector3(cx, 0, N), Vector3(1, 0, 0), Vector3(0, 0, 1)])
			if cx == 0: edges.append([Vector3(0, 0, cz), Vector3(0, 0, 1), Vector3(-1, 0, 0)])
			if cx + CHUNK == N: edges.append([Vector3(N, 0, cz), Vector3(0, 0, 1), Vector3(1, 0, 0)])
			for e: Array in edges:
				var o: Vector3 = e[0]
				var dir: Vector3 = e[1]
				var out: Vector3 = e[2]
				for a in CHUNK * RES:
					var p0 := o + dir * (a * step)
					var p1 := o + dir * ((a + 1) * step)
					p0.y = height(p0.x, p0.z)
					p1.y = height(p1.x, p1.z)
					var i0 := v.size()
					v.append(p0); v.append(p1); v.append(Vector3(p1.x, -3.4, p1.z)); v.append(Vector3(p0.x, -3.4, p0.z))
					var top := Color(0.36, 0.28, 0.19, 0.0)
					var bot := Color(0.5, 0.38, 0.26, 0.0)
					cc.append(top); cc.append(top); cc.append(bot); cc.append(bot)
					for k in 4: nn.append(out)
					if dir.cross(Vector3.DOWN).dot(out) < 0.0:
						idx.append(i0); idx.append(i0 + 1); idx.append(i0 + 2); idx.append(i0); idx.append(i0 + 2); idx.append(i0 + 3)
					else:
						idx.append(i0); idx.append(i0 + 2); idx.append(i0 + 1); idx.append(i0); idx.append(i0 + 3); idx.append(i0 + 2)
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = v
			arr[Mesh.ARRAY_NORMAL] = nn
			arr[Mesh.ARRAY_COLOR] = cc
			arr[Mesh.ARRAY_INDEX] = idx
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			mesh.surface_set_material(0, mat)
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			add_child(mi)

func _build_water() -> void:
	var v := PackedVector3Array()
	var nn := PackedVector3Array()
	var cc := PackedColorArray()
	var idx := PackedInt32Array()
	var res := 2
	var cnt := N * res + 1
	var wd := PackedFloat32Array()
	wd.resize(cnt * cnt)
	for b in cnt:
		for a in cnt:
			var x := float(a) / res
			var z := float(b) / res
			var d := water_dist(x, z)
			wd[b * cnt + a] = d
			v.append(Vector3(x, WATER_Y, z))
			nn.append(Vector3.UP)
			cc.append(Color(clampf(-d / 0.8 + 0.12, 0.0, 1.0), smoothstep(SEA_Z - 0.5, SEA_Z - 2.5, z), 0))
	for b in cnt - 1:
		for a in cnt - 1:
			var i0 := b * cnt + a
			if minf(minf(wd[i0], wd[i0 + 1]), minf(wd[i0 + cnt], wd[i0 + cnt + 1])) < 0.2:
				idx.append(i0); idx.append(i0 + 1); idx.append(i0 + cnt + 1)
				idx.append(i0); idx.append(i0 + cnt + 1); idx.append(i0 + cnt)
	# glassy cut faces where the sea meets the block edge
	for e: Array in [[Vector3(0, 0, N), Vector3(1, 0, 0), Vector3(0, 0, 1)], [Vector3(0, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)], [Vector3(N, 0, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)]]:
		var o: Vector3 = e[0]
		var dir: Vector3 = e[1]
		var out: Vector3 = e[2]
		for a in N * res:
			var p0 := o + dir * (float(a) / res)
			var p1 := o + dir * (float(a + 1) / res)
			var h0 := height(p0.x, p0.z)
			var h1 := height(p1.x, p1.z)
			if h0 > WATER_Y and h1 > WATER_Y:
				continue
			var i0 := v.size()
			v.append(Vector3(p0.x, WATER_Y, p0.z)); v.append(Vector3(p1.x, WATER_Y, p1.z))
			v.append(Vector3(p1.x, minf(h1, WATER_Y), p1.z)); v.append(Vector3(p0.x, minf(h0, WATER_Y), p0.z))
			for k in 4:
				nn.append(out); cc.append(Color(1, 0, 0))
			if dir.cross(Vector3.DOWN).dot(out) < 0.0:
				idx.append(i0); idx.append(i0 + 1); idx.append(i0 + 2); idx.append(i0); idx.append(i0 + 2); idx.append(i0 + 3)
			else:
				idx.append(i0); idx.append(i0 + 2); idx.append(i0 + 1); idx.append(i0); idx.append(i0 + 3); idx.append(i0 + 2)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nn
	arr[Mesh.ARRAY_COLOR] = cc
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/water.gdshader")
	mesh.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _build_fall() -> void:
	# a cascade running down the hill's front face into the pond
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var cc := PackedColorArray()
	var idx := PackedInt32Array()
	var side := Vector3(1, 0, -1).normalized()
	var n := 16
	var ln := 0.0
	var prev := Vector3.ZERO
	for k in n + 1:
		var t := float(k) / n
		var s := lerpf(3.3, 6.1, t)
		var p := Vector3(s, height(s, s) + 0.07, s)
		if k > 0:
			ln += (p - prev).length()
		prev = p
		var w := lerpf(0.28, 0.5, t)
		var i0 := v.size()
		v.append(p - side * w); v.append(p + side * w)
		uv.append(Vector2(0, ln)); uv.append(Vector2(1, ln))
		var fade := smoothstep(0.0, 0.1, t)
		cc.append(Color(fade, fade, fade)); cc.append(Color(fade, fade, fade))
		if k < n:
			idx.append(i0); idx.append(i0 + 1); idx.append(i0 + 3); idx.append(i0); idx.append(i0 + 3); idx.append(i0 + 2)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_COLOR] = cc
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/fall.gdshader")
	mesh.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	# spray where it lands
	var p := CPUParticles3D.new()
	p.position = Vector3(6.2, 0.1, 6.2)
	p.amount = 14
	p.lifetime = 2.2
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.35
	p.direction = Vector3.UP
	p.spread = 40.0
	p.gravity = Vector3(0, 0.05, 0)
	p.initial_velocity_min = 0.15
	p.initial_velocity_max = 0.4
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.5
	var qm := QuadMesh.new()
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_texture = soft_tex
	sm.albedo_color = Color(0.9, 0.97, 1.0, 0.35)
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.vertex_color_use_as_albedo = true
	qm.material = sm
	p.mesh = qm
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 0.0))
	gr.add_point(0.25, Color(1, 1, 1, 1))
	gr.set_color(gr.get_point_count() - 1, Color(1, 1, 1, 0))
	p.color_ramp = gr
	add_child(p)

func _build_bridges() -> void:
	var b := MB.new()
	var wood := MB.C("8a6844")
	for j: int in BRIDGE_ROWS:
		var i0 := N
		var i1 := 0
		for i in N:
			if bridge.has(Vector2i(i, j)):
				i0 = mini(i0, i)
				i1 = maxi(i1, i)
		var x0 := i0 - 0.45
		var x1 := i1 + 1.45
		var z := j + 0.5
		var ln := x1 - x0
		var n := 9
		for k in n:
			var t0 := float(k) / n
			var t1 := float(k + 1) / n
			var y0 := 0.02 + sin(t0 * PI) * 0.16
			var y1 := 0.02 + sin(t1 * PI) * 0.16
			var ang := atan2(y1 - y0, ln / n)
			b.box(ln / n * 1.06, 0.045, 0.78, x0 + ln * (t0 + t1) * 0.5, (y0 + y1) * 0.5, z, wood.darkened(0.08 * (k % 2)), MB.WOOD, Vector3(0, 0, ang))
			for s: float in [-0.39, 0.39]:
				b.cyl(0.022, 0.026, 0.3, x0 + ln * t0, y0, z + s, wood.darkened(0.25), MB.WOOD, 5)
				b.box(ln / n * 1.05, 0.03, 0.03, x0 + ln * (t0 + t1) * 0.5, (y0 + y1) * 0.5 + 0.26, z + s, wood.darkened(0.15), MB.WOOD, Vector3(0, 0, ang))
		for s: float in [-0.39, 0.39]:
			b.cyl(0.022, 0.026, 0.3, x1, 0.02, z + s, wood.darkened(0.25), MB.WOOD, 5)
			for px: float in [x0 + ln * 0.33, x0 + ln * 0.66]:
				b.cyl(0.035, 0.04, 0.7, px, -0.55, z + s * 0.9, wood.darkened(0.35), MB.WOOD, 5)
		Props.pelita(b, x0 - 0.1, z - 0.55, 0.6)
		Props.pelita(b, x1 + 0.1, z + 0.55, 0.6)
	add_child(b.instance())

func _multi(mesh: Mesh, xforms: Array, shadows := true) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for k in xforms.size():
		mm.set_instance_transform(k, xforms[k])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

func _build_plants() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20
	var kinds := ["rain", "rain2", "tall", "palm", "banana", "bamboo", "fern", "bush", "flower", "rock", "tuft"]
	var meshes := {}
	var lists := {}
	for kname: String in kinds:
		meshes[kname] = []
		lists[kname] = []
		for variant in 3:
			var b := MB.new()
			match kname:
				"rain": Props.rain_tree(b, rng, rng.randf_range(2.6, 3.4))
				"rain2": Props.rain_tree(b, rng, rng.randf_range(2.0, 2.6), -0.04)
				"tall": Props.tall_tree(b, rng, rng.randf_range(4.2, 5.4))
				"palm": Props.coconut_palm(b, rng, rng.randf_range(2.6, 3.4))
				"banana": Props.banana(b, rng)
				"bamboo": Props.bamboo(b, rng)
				"fern": Props.fern(b, rng)
				"bush": Props.bush(b, rng)
				"flower": Props.bush(b, rng, [MB.C("e0483c"), MB.C("f2d24a"), MB.C("f08ab0")][variant])
				"rock": Props.rock(b, rng, rng.randf_range(0.18, 0.34))
				"tuft": Props.grass_tuft(b, rng)
			(meshes[kname] as Array).append(b.build())
			(lists[kname] as Array).append([])
	var put := func(kname: String, x: float, z: float, s: float) -> void:
		var vi := rng.randi() % 3
		var y := height(x, z)
		var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.9, 1.15), s)), Vector3(x, y - 0.02, z))
		((lists[kname] as Array)[vi] as Array).append(xf)
	for j in N:
		for i in N:
			var t := tile(i, j)
			var x := i + 0.5
			var z := j + 0.5
			if t == JUNGLE:
				var edge := (z > 4.4 and x > river_x(z)) or (x > river_x(z) - 2.0 and z > 5.6)
				if rng.randf() < (0.6 if edge else 0.92):
					var r := rng.randf()
					var kname := "rain" if r < 0.36 else ("rain2" if r < 0.52 else ("tall" if r < 0.7 else ("palm" if r < 0.78 else ("banana" if r < 0.88 else "bamboo"))))
					if edge and kname == "tall":
						kname = "banana"
					put.call(kname, x + rng.randf_range(-0.3, 0.3), z + rng.randf_range(-0.3, 0.3), rng.randf_range(0.85, 1.2))
				for k in 2:
					put.call(["fern", "bush", "fern", "rock"][rng.randi() % 4], i + rng.randf(), j + rng.randf(), rng.randf_range(0.8, 1.3))
			elif t == ROCK:
				var hl := hill(x, z)
				if rng.randf() < 0.75:
					put.call("rock", i + rng.randf(), j + rng.randf(), rng.randf_range(2.0, 4.2))
				if hl < 3.0 and rng.randf() < 0.45 and absf(x - z) > 1.2:
					put.call(["rain2", "bamboo", "fern", "banana"][rng.randi() % 4], i + rng.randf(), j + rng.randf(), rng.randf_range(0.8, 1.1))
			elif t == SAND:
				if rng.randf() < 0.1:
					put.call("palm", x + rng.randf_range(-0.3, 0.3), z + rng.randf_range(-0.3, 0.2), rng.randf_range(0.9, 1.15))
				if rng.randf() < 0.12:
					put.call("rock", i + rng.randf(), j + rng.randf(), rng.randf_range(0.5, 1.0))
			elif t == GRASS:
				var wd := water_dist(x, z)
				if wd < 1.3 and rng.randf() < 0.35:
					put.call(["flower", "fern", "rock", "bush"][rng.randi() % 4], i + rng.randf(), j + rng.randf(), rng.randf_range(0.7, 1.1))
	# river stones
	for k in 26:
		var z := rng.randf_range(7.5, 26.0)
		var x := river_x(z) + rng.randf_range(-1.3, 1.3)
		if absf(water_dist(x, z)) < 0.35:
			put.call("rock", x, z, rng.randf_range(0.7, 1.5))
	for kname: String in kinds:
		if kname == "tuft":
			continue
		for vi in 3:
			var l: Array = (lists[kname] as Array)[vi]
			if not l.is_empty():
				_multi((meshes[kname] as Array)[vi], l, kname != "fern")
	# grass tufts on open ground; remembered per tile so buildings can clear them
	for vi in 3:
		var l: Array = []
		var owners: Array = []
		for j in N:
			for i in N:
				if tile(i, j) != GRASS:
					continue
				for k in 2:
					if rng.randf() < 0.2:
						var x := i + rng.randf()
						var z := j + rng.randf()
						var s := rng.randf_range(0.8, 1.5)
						l.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s)), Vector3(x, height(x, z), z)))
						owners.append(j * N + i)
		var mi := _multi((meshes["tuft"] as Array)[vi], l, false)
		for k in owners.size():
			var key: int = owners[k]
			if not tufts.has(key):
				tufts[key] = []
			(tufts[key] as Array).append([mi.multimesh, k, l[k]])

## Hide or restore the grass tufts on a tile (used when something is built or removed there).
func set_tufts(i: int, j: int, on: bool) -> void:
	var key := j * N + i
	if not tufts.has(key):
		return
	for e: Array in tufts[key]:
		var mm: MultiMesh = e[0]
		var xf: Transform3D = e[2]
		mm.set_instance_transform(e[1], xf if on else Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), xf.origin))
