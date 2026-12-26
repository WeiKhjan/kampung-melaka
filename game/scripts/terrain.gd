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
const SLAB_Y := -3.4      # underside of the cut slab

var tiles := PackedByteArray()
var bridge := {}                      # Vector2i -> true (walkable water tiles)
var tufts := {}                       # tile index -> Array of [MultiMesh, instance index, transform]
var _noise := FastNoiseLite.new()
var soft_tex: GradientTexture2D
var _noise_tex: ImageTexture           # shared by the ground, water and waterfall shaders
var _bridge_ends: Array[Vector2] = []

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
				if tile(i - 1, j) != WATER:
					_bridge_ends.append(Vector2(i - 0.2, j + 0.5))
				if tile(i + 1, j) != WATER:
					_bridge_ends.append(Vector2(i + 1.2, j + 0.5))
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
	_noise_tex = _make_noise()
	_build_ground()
	_build_water()
	_build_fall()
	_build_cliff()
	_build_bridges()
	_build_plants()
	_build_landmarks()
	_build_slab_dressing()

# ---------- shared look ----------

## One small tiling texture feeds the ground, water and waterfall shaders:
## R soft noise, G distance to the edge of a pebble-like cell, B / A slope of R.
func _make_noise() -> ImageTexture:
	var n := 256
	var soft := FastNoiseLite.new()
	soft.seed = 11
	soft.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	soft.frequency = 0.022
	soft.fractal_octaves = 4
	var cell := FastNoiseLite.new()
	cell.seed = 5
	cell.noise_type = FastNoiseLite.TYPE_CELLULAR
	cell.frequency = 0.05
	cell.fractal_type = FastNoiseLite.FRACTAL_NONE
	cell.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	var a := soft.get_seamless_image(n, n).get_data()
	var c := cell.get_seamless_image(n, n).get_data()
	var out := PackedByteArray()
	out.resize(n * n * 4)
	for y in n:
		var row := y * n
		var below := ((y + 1) % n) * n
		for x in n:
			var i := row + x
			var h := a[i]
			var o := i * 4
			out[o] = h
			out[o + 1] = c[i]
			out[o + 2] = clampi(128 + (a[row + (x + 1) % n] - h) * 9, 0, 255)
			out[o + 3] = clampi(128 + (a[below + x] - h) * 9, 0, 255)
	var img := Image.create_from_data(n, n, false, Image.FORMAT_RGBA8, out)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _shader(path: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	m.set_shader_parameter("noise_tex", _noise_tex)
	return m

## Where the cascade runs: s = distance along the hill's front diagonal, w = offset to the right of it.
static func _fall_pt(s: float, w: float, y: float) -> Vector3:
	return Vector3(s + w * 0.7071, y, s - w * 0.7071)

## Height of the ground as drawn: height() plus gentle modelling that never lifts buildable land.
func _look_h(x: float, z: float) -> float:
	var h := height(x, z)
	var wd := water_dist(x, z)
	var hl := hill(x, z)
	var n := _noise.get_noise_2d(x * 5.0 + 90.0, z * 5.0)
	if wd > 0.3 and hl < 0.05:
		var j := smoothstep(0.85, 1.0, _jungle_w(x, z))   # mounds only inside the forest
		h += lerpf(-0.012 * (1.0 + n), 0.045 * maxf(n, -0.2), j) * smoothstep(0.3, 0.7, wd)
	elif wd < -0.3:
		h += 0.09 * n * smoothstep(-0.3, -0.8, wd)
	if hl > 0.02:
		# the stream has cut a notch into the hill; the cliff boulders sit in it
		var s := (x + z) * 0.5
		var w := absf(x - z) * 0.7071
		var cut := lerpf(3.55, -0.5, clampf((s - 4.1) / 1.6, 0.0, 1.0))
		h = lerpf(h, minf(h, cut), smoothstep(1.35, 0.6, w) * smoothstep(3.0, 3.4, s))
	return h

func _jungle_w(x: float, z: float) -> float:
	var j := smoothstep(0.4, -0.6, x - (river_x(z) - 1.0)) if z > 5.6 else 1.0
	return maxf(j, smoothstep(6.4, 5.0, z))

## Weights of (grass, sand, jungle floor) and the zone colour under them.
func _ground_zone(x: float, z: float, wd: float) -> Array:
	var n := _noise.get_noise_2d(x * 3.0, z * 3.0) * 0.5 + 0.5
	var n2 := _noise.get_noise_2d(x * 11.0 + 40.0, z * 11.0) * 0.5 + 0.5
	var c := Props._g("638a4a").lerp(Props._g("7c9f56"), n).lerp(Props._g("a0a45c"), n2 * 0.3)
	var grass := 1.0
	var jungle := _jungle_w(x, z)
	c = c.lerp(Props._g("4a6b30").lerp(Props._g("6b8038"), n2), jungle * 0.92)
	# trodden earth fanning out from the bridge ends
	for p: Vector2 in _bridge_ends:
		var q := Vector2(x, z) - p
		var t := smoothstep(2.3, 0.3, Vector2(q.x * 0.72, q.y * 1.5).length() + (n2 - 0.5) * 1.1)
		c = c.lerp(Props._g("b08f5e"), t * 0.85)
		grass -= t * 0.8
	var beach := smoothstep(SEA_Z - 3.1 + n * 0.9, SEA_Z - 2.0, z)
	c = c.lerp(Props._g("ecd6a4").lerp(Props._g("dcc188"), n2), beach)
	# river banks: grass thins into earth
	var bank := smoothstep(0.62 + (n2 - 0.5) * 0.5, 0.08, wd) * (1.0 - beach)
	c = c.lerp(Props._g("9b7f55"), bank * 0.95)
	if wd < 0.0:
		var bed := Props._g("c9b482").lerp(Props._g("7c8f6c"), smoothstep(0.0, 1.2, -wd))
		c = c.lerp(bed, smoothstep(0.0, 0.35, -wd))
	var hl := hill(x, z)
	if hl > 0.05:
		var rockc := Props._g("83796a").lerp(Props._g("6a6256"), n2).lerp(Props._g("5d7a3a"), smoothstep(0.4, 0.7, n) * 0.8)
		var k := smoothstep(0.05, 0.6, hl)
		c = c.lerp(rockc, k)
		grass -= k * 0.8
	grass = clampf(minf(grass, 1.0 - bank), 0.0, 1.0) * (1.0 - beach)
	return [c, grass, beach, jungle * (1.0 - beach)]

func _build_ground() -> void:
	var mat := _shader("res://shaders/ground.gdshader")
	var step := 1.0 / RES
	# sample the height field once; normals come from its neighbours
	var gn := N * RES + 1
	var hs := PackedFloat32Array()
	hs.resize(gn * gn)
	for b in gn:
		for a in gn:
			hs[b * gn + a] = _look_h(a * step, b * step)
	for cz in range(0, N, CHUNK):
		for cx in range(0, N, CHUNK):
			var v := PackedVector3Array()
			var nn := PackedVector3Array()
			var cc := PackedColorArray()
			var uv := PackedVector2Array()
			var uv2 := PackedVector2Array()
			var idx := PackedInt32Array()
			var cnt := CHUNK * RES + 1
			for b in cnt:
				for a in cnt:
					var ga := cx * RES + a
					var gb := cz * RES + b
					var x := ga * step
					var z := gb * step
					v.append(Vector3(x, hs[gb * gn + ga], z))
					var a0 := maxi(ga - 1, 0)
					var a1 := mini(ga + 1, gn - 1)
					var b0 := maxi(gb - 1, 0)
					var b1 := mini(gb + 1, gn - 1)
					nn.append(Vector3((hs[gb * gn + a0] - hs[gb * gn + a1]) / (a1 - a0), step, (hs[b0 * gn + ga] - hs[b1 * gn + ga]) / (b1 - b0)).normalized())
					var wd := water_dist(x, z)
					var zone := _ground_zone(x, z, wd)
					cc.append(zone[0])
					uv.append(Vector2(zone[1], zone[2]))
					uv2.append(Vector2(wd, zone[3]))
			for b in cnt - 1:
				for a in cnt - 1:
					var i0 := b * cnt + a
					idx.append(i0); idx.append(i0 + 1); idx.append(i0 + cnt + 1)
					idx.append(i0); idx.append(i0 + cnt + 1); idx.append(i0 + cnt)
			# cut sides of the diorama block (the shader paints the soil strata)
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
					p0.y = _look_h(p0.x, p0.z)
					p1.y = _look_h(p1.x, p1.z)
					var i0 := v.size()
					v.append(p0); v.append(p1); v.append(Vector3(p1.x, SLAB_Y, p1.z)); v.append(Vector3(p0.x, SLAB_Y, p0.z))
					for k in 4:
						nn.append(out); cc.append(Color(0.3, 0.2, 0.1, 0.0)); uv.append(Vector2.ZERO); uv2.append(Vector2(9, 0))
					if dir.cross(Vector3.DOWN).dot(out) < 0.0:
						idx.append(i0); idx.append(i0 + 1); idx.append(i0 + 2); idx.append(i0); idx.append(i0 + 2); idx.append(i0 + 3)
					else:
						idx.append(i0); idx.append(i0 + 2); idx.append(i0 + 1); idx.append(i0); idx.append(i0 + 3); idx.append(i0 + 2)
			var mi := MeshInstance3D.new()
			mi.mesh = _array_mesh(v, nn, cc, uv, uv2, idx, mat)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			add_child(mi)

func _array_mesh(v: PackedVector3Array, nn: PackedVector3Array, cc: PackedColorArray, uv: PackedVector2Array, uv2: PackedVector2Array, idx: PackedInt32Array, mat: Material) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nn
	arr[Mesh.ARRAY_COLOR] = cc
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh.surface_set_material(0, mat)
	return mesh

func _build_water() -> void:
	var v := PackedVector3Array()
	var nn := PackedVector3Array()
	var cc := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()
	var res := 3
	var cnt := N * res + 1
	var at := PackedInt32Array()   # vertex index per grid point, only where there is water nearby
	at.resize(cnt * cnt)
	at.fill(-1)
	var wd := PackedFloat32Array()
	wd.resize(cnt * cnt)
	for b in cnt:
		for a in cnt:
			wd[b * cnt + a] = water_dist(float(a) / res, float(b) / res)
	for b in cnt - 1:
		for a in cnt - 1:
			var g0 := b * cnt + a
			var quad := [g0, g0 + 1, g0 + cnt + 1, g0 + cnt]
			if minf(minf(wd[g0], wd[g0 + 1]), minf(wd[g0 + cnt], wd[g0 + cnt + 1])) > 0.0:
				continue
			for g: int in quad:
				if at[g] < 0:
					at[g] = v.size()
					var x := float(g % cnt) / res
					@warning_ignore("integer_division")
					var z := float(g / cnt) / res
					v.append(Vector3(x, WATER_Y, z))
					nn.append(Vector3.UP)
					var churn := smoothstep(1.5, 0.1, Vector2(x - 6.25, z - 6.25).length())
					cc.append(Color(clampf(-wd[g] / 0.8 + 0.12, 0.0, 1.0), smoothstep(SEA_Z + 0.6, SEA_Z - 2.2, z), churn, 1.0))
					uv.append(Vector2(wd[g], 1.0))
					uv2.append(Vector2(x - river_x(maxf(z, 6.5)), z))
			idx.append(at[quad[0]]); idx.append(at[quad[1]]); idx.append(at[quad[2]])
			idx.append(at[quad[0]]); idx.append(at[quad[2]]); idx.append(at[quad[3]])
	# glassy cut faces where the sea meets the block edge
	for e: Array in [[Vector3(0, 0, N), Vector3(1, 0, 0), Vector3(0, 0, 1)], [Vector3(0, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)], [Vector3(N, 0, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)]]:
		var o: Vector3 = e[0]
		var dir: Vector3 = e[1]
		var out: Vector3 = e[2]
		for a in N * res:
			var p0 := o + dir * (float(a) / res)
			var p1 := o + dir * (float(a + 1) / res)
			var h0 := _look_h(p0.x, p0.z)
			var h1 := _look_h(p1.x, p1.z)
			if h0 > WATER_Y and h1 > WATER_Y:
				continue
			var lift := out * 0.006
			var i0 := v.size()
			v.append(Vector3(p0.x, WATER_Y, p0.z) + lift); v.append(Vector3(p1.x, WATER_Y, p1.z) + lift)
			v.append(Vector3(p1.x, minf(h1, WATER_Y) - 0.02, p1.z) + lift); v.append(Vector3(p0.x, minf(h0, WATER_Y) - 0.02, p0.z) + lift)
			for k in 4:
				nn.append(out); cc.append(Color(1, 0, 0, 0)); uv.append(Vector2(-1.0, 1.0 if k < 2 else 0.0)); uv2.append(Vector2.ZERO)
			if dir.cross(Vector3.DOWN).dot(out) < 0.0:
				idx.append(i0); idx.append(i0 + 1); idx.append(i0 + 2); idx.append(i0); idx.append(i0 + 2); idx.append(i0 + 3)
			else:
				idx.append(i0); idx.append(i0 + 2); idx.append(i0 + 1); idx.append(i0); idx.append(i0 + 3); idx.append(i0 + 2)
	var mi := MeshInstance3D.new()
	mi.mesh = _array_mesh(v, nn, cc, uv, uv2, idx, _shader("res://shaders/water.gdshader"))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

# ---------- waterfall ----------

## A ribbon of falling water. Each path entry is [s, y, half width, foam]; off = sideways offset.
func _sheet(st: Dictionary, path: Array, off: float) -> void:
	var cols := 5
	var ln := _r01(off * 7.0 + 0.3) * 3.0
	var i0: int = (st["v"] as PackedVector3Array).size()
	for k in path.size():
		var e: Array = path[k]
		if k > 0:
			ln += Vector2(e[0], e[1]).distance_to(Vector2(path[k - 1][0], path[k - 1][1]))
		for c in cols:
			var u := float(c) / (cols - 1)
			var bulge := sin(u * PI) * 0.16 * float(e[2])   # rounder in the middle
			st["v"].append(_fall_pt(float(e[0]) + bulge, off + (u * 2.0 - 1.0) * float(e[2]), float(e[1]) + bulge * 0.4))
			st["n"].append(Vector3(0.6, 0.5, 0.6))
			st["c"].append(Color(e[3], _r01(off), 0.0, 0.25 if k == path.size() - 1 else 1.0))
			st["uv"].append(Vector2(u, ln))
			st["uv2"].append(Vector2.ZERO)
	for k in path.size() - 1:
		for c in cols - 1:
			var a := i0 + k * cols + c
			for q: int in [a, a + 1, a + cols + 1, a, a + cols + 1, a + cols]:
				st["i"].append(q)

static func _r01(x: float) -> float:
	return fposmod(sin(x * 12.9898) * 43758.5453, 1.0)

func _foam_disc(x: float, z: float, size: Vector2, mode: int, y := WATER_Y + 0.02) -> void:
	var m := _shader("res://shaders/fall.gdshader")
	m.set_shader_parameter("mode", mode)
	m.render_priority = 1
	var q := PlaneMesh.new()
	q.size = size
	q.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.position = Vector3(x, y, z)
	mi.rotation.y = -PI * 0.25
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _build_fall() -> void:
	var st := {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "uv": PackedVector2Array(), "uv2": PackedVector2Array(), "i": PackedInt32Array()}
	# one stream leaping from ledge to ledge: s, y, half width, foam
	_sheet(st, [[2.9, 4.03, 0.2, 0.0], [3.5, 3.98, 0.24, 0.0], [4.1, 3.93, 0.27, 0.0], [4.4, 3.85, 0.29, 0.05], [4.6, 3.6, 0.31, 0.1], [4.72, 3.2, 0.33, 0.25],
		[4.8, 2.75, 0.37, 0.6], [4.9, 2.48, 0.46, 1.0], [5.06, 2.42, 0.5, 0.7], [5.24, 2.34, 0.5, 0.15], [5.38, 2.05, 0.48, 0.1], [5.45, 1.7, 0.48, 0.4],
		[5.5, 1.42, 0.54, 1.0], [5.64, 1.32, 0.6, 0.8], [5.82, 1.24, 0.62, 0.2], [5.96, 0.95, 0.6, 0.1], [6.04, 0.5, 0.62, 0.35], [6.1, 0.1, 0.68, 0.9], [6.18, -0.1, 0.74, 1.0]], 0.0)
	var mat := _shader("res://shaders/fall.gdshader")
	mat.render_priority = 2
	var mi := MeshInstance3D.new()
	mi.mesh = _array_mesh(st["v"], st["n"], st["c"], st["uv"], st["uv2"], st["i"], mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_foam_disc(6.32, 6.32, Vector2(2.1, 1.35), 1)
	# spray at each landing
	for e: Array in [[_fall_pt(6.2, 0.0, 0.1), 14, 0.42, 1.0], [_fall_pt(5.6, 0.0, 1.45), 6, 0.3, 0.6], [_fall_pt(5.0, 0.0, 2.6), 6, 0.25, 0.6]]:
		_spray(e[0], e[1], e[2], e[3])

func _spray(at: Vector3, amount: int, radius: float, size: float) -> void:
	var p := CPUParticles3D.new()
	p.position = at
	p.amount = amount
	p.lifetime = 2.2
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = radius
	p.direction = Vector3.UP
	p.spread = 40.0
	p.gravity = Vector3(0, 0.05, 0)
	p.initial_velocity_min = 0.15
	p.initial_velocity_max = 0.4
	p.scale_amount_min = 0.7 * size
	p.scale_amount_max = 1.5 * size
	var qm := QuadMesh.new()
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_texture = soft_tex
	sm.albedo_color = Color(0.9, 0.97, 1.0, 0.24)
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.vertex_color_use_as_albedo = true
	sm.render_priority = 3
	qm.material = sm
	p.mesh = qm
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 0.0))
	gr.add_point(0.25, Color(1, 1, 1, 1))
	gr.set_color(gr.get_point_count() - 1, Color(1, 1, 1, 0))
	p.color_ramp = gr
	add_child(p)

## Boulders stacked into a stepped cliff around the cascade, with ferns and creepers spilling over the ledges.
func _build_cliff() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var b := MB.new()
	var stone := Props._g("a89c86")
	var wet := Props._g("767168")
	var put := func(s: float, w: float, top: float, rad: Vector3, col: Color, moss: float, seg := 8) -> void:
		var p := _fall_pt(s, w, 0.0)
		b.at(p.x, 0, p.z, PI * 0.25)   # local x runs across the fall, z towards the viewer
		Props._boulder(b, 0, top - rad.y, 0, rad, col, rng, moss, seg)
	# the three walls behind the water and the ledges between them
	for e: Array in [[4.2, 3.86, 1.9, 0.5], [4.75, 2.38, 1.5, 0.52], [5.38, 1.24, 1.6, 0.5]]:
		put.call(e[0], 0.0, e[1], Vector3(0.62, e[2], e[3]), wet, 0.0)
	# shoulders stepping down either side
	for side: float in [-1.0, 1.0]:
		for e: Array in [
				[3.75, 0.85, 4.35, 0.62, 1.3], [4.3, 1.0, 4.05, 0.55, 2.2], [4.72, 0.92, 3.2, 0.46, 1.9], [4.95, 1.25, 2.75, 0.5, 2.0],
				[5.2, 0.9, 2.05, 0.36, 1.6], [5.5, 1.35, 1.7, 0.5, 1.8], [5.72, 0.98, 1.12, 0.36, 1.4], [5.95, 1.45, 0.75, 0.42, 1.0], [6.05, 1.02, 0.34, 0.28, 0.7],
				[4.6, 1.75, 3.0, 0.62, 2.4], [5.1, 2.05, 1.95, 0.55, 1.9]]:
			var near := smoothstep(1.35, 0.85, e[1])
			put.call(e[0] + rng.randf_range(-0.07, 0.07), side * (e[1] + rng.randf_range(-0.08, 0.1)), e[2] + rng.randf_range(-0.16, 0.16), Vector3(e[3] * rng.randf_range(0.9, 1.15), e[4], e[3]), stone.lerp(wet, near * 0.75), 0.85)
	# rocks in the plunge pool
	for e: Array in [[6.35, -0.86, 0.1, 0.2], [6.55, 1.02, 0.06, 0.24], [6.25, 0.72, 0.04, 0.15]]:
		put.call(e[0], e[1], e[2], Vector3(e[3] * 1.2, 0.4, e[3]), wet, 0.35, 7)
	# crags round the rest of the hill
	for k in 34:
		var a := lerpf(-1.05, 2.62, (k + rng.randf()) / 34.0)
		var r: float = [2.35, 3.0, 3.5][k % 3] + rng.randf_range(-0.2, 0.2)
		var x := 2.4 + cos(a) * r
		var z := 2.4 + sin(a) * r
		if x < 0.5 or z < 0.5 or absf(x - z) * 0.7071 < 2.2:
			continue
		var s := rng.randf_range(0.34, 0.62)
		b.at(x, 0, z, rng.randf() * TAU)
		Props._boulder(b, 0, height(x, z) - s * 0.9, 0, Vector3(s * 1.1, s * rng.randf_range(1.4, 2.2), s), stone.darkened(rng.randf() * 0.15), rng, 0.85)
	# creepers hanging over the lips of the ledges
	b.reset()
	b.sway = 0.5
	for e: Array in [[4.72, -0.72, 3.95, 1.0], [4.72, 0.78, 3.95, 1.15], [5.42, -1.0, 2.55, 0.9], [5.4, 0.92, 2.35, 0.75], [5.16, 1.6, 3.0, 1.0], [5.2, -1.75, 2.95, 1.0], [5.95, -1.4, 1.6, 0.7], [5.98, 1.45, 1.55, 0.7]]:
		for k in 7:
			var p := _fall_pt(e[0] + rng.randf_range(-0.06, 0.08), e[1] + rng.randf_range(-0.26, 0.26), e[2] + rng.randf_range(-0.08, 0.05))
			var ln: float = float(e[3]) * rng.randf_range(0.45, 1.0)
			var acc := Vector3(0.7071, 0, -0.7071)
			Props._leaf(b, p, p + Vector3(0.05, -ln, 0.05), acc * 0.03, Vector3(0.5, 0.6, 0.5), Props._g("7fa844"), Props._g("4f7a30"), 0.25)
			for q in 3:
				var o := p + Vector3(0.03, -ln * (0.2 + 0.27 * q), 0.03)
				Props._leaf(b, o, o + acc * (0.1 if (q + k) % 2 else -0.1) + Vector3(0.05, -0.08, 0.05), Vector3(0.02, 0.035, 0.02), Vector3(0.5, 0.7, 0.5), Props._g("5d8a36"), Props._g("a3c456"), 0.5)
	b.reset()
	for e: Array in [[4.5, -1.15, 3.95, 0.9], [4.55, 1.2, 3.9, 1.0], [5.05, 1.05, 2.75, 0.7], [5.3, -1.25, 2.35, 0.8], [5.72, 1.4, 1.55, 0.8], [5.95, -1.6, 0.75, 0.8], [6.2, 1.5, 0.35, 0.8], [6.2, -1.28, 0.2, 0.7]]:
		var p := _fall_pt(e[0], e[1], e[2])
		b.at(p.x, p.y, p.z, rng.randf() * TAU, e[3])
		Props.fern(b, rng)
	b.reset()
	add_child(b.instance())

# ---------- bridges ----------

## Timber bridges: cross planks on two beams, posts with caps, handrails, X braces, lanterns.
## The upper one carries a small thatched shelter (wakaf).
func _build_bridges() -> void:
	var wood := Props._g("a98256")
	var dark := Props._g("6e4f34")
	for row in BRIDGE_ROWS.size():
		var j: int = BRIDGE_ROWS[row]
		var b := MB.new()
		var rng := RandomNumberGenerator.new()
		rng.seed = 60 + j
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
		# deck height: a short ramp at each end, a slight arch between
		var deck := func(x: float) -> float:
			var e := minf(x - x0, x1 - x)
			return 0.015 + 0.09 * smoothstep(0.0, 0.5, e) + 0.03 * sin(clampf((x - x0) / ln, 0.0, 1.0) * PI)
		var n := int(round(ln / 0.135))
		for k in n:
			var x := x0 + ln * (k + 0.5) / n
			var tilt := atan2(deck.call(x + 0.06) - deck.call(x - 0.06), 0.12)
			b.box(ln / n * 0.9, 0.035, 0.82 + rng.randf_range(0.0, 0.05), x, deck.call(x) - 0.018, z + rng.randf_range(-0.012, 0.012), wood.darkened(rng.randf_range(0.0, 0.25)), MB.COL, Vector3(0, 0, tilt), 0.3)
		var np := 5
		for s: float in [-0.4, 0.4]:
			var beam := PackedVector3Array()
			var rail := PackedVector3Array()
			for k in np:
				var x := x0 + 0.06 + (ln - 0.12) * k / (np - 1)
				var y: float = deck.call(x)
				beam.append(Vector3(x, y - 0.06, z + s * 0.86))
				rail.append(Vector3(x, y + 0.31, z + s))
				b.box(0.05, 0.4, 0.05, x, y - 0.04, z + s, dark, MB.COL)
				b.hip(0.085, 0.04, 0.085, x, y + 0.36, z + s, dark.lightened(0.15), 0.0, false, MB.COL)
			b.tube(beam, 0.04, dark, MB.COL, 4, -1.0, 0.3)
			b.tube(rail, 0.02, wood.lightened(0.08), MB.COL, 4, -1.0, 0.3)
			for k in np - 1:
				var p0 := rail[k]
				var p1 := rail[k + 1]
				b.tube(PackedVector3Array([p0 + Vector3(0, -0.04, 0), p1 + Vector3(0, -0.27, 0)]), 0.011, wood, MB.COL, 3, -1.0, 0.3, false)
				b.tube(PackedVector3Array([p0 + Vector3(0, -0.27, 0), p1 + Vector3(0, -0.04, 0)]), 0.011, wood, MB.COL, 3, -1.0, 0.3, false)
			# piles standing in the river
			for px: float in [x0 + ln * 0.3, x0 + ln * 0.7]:
				b.cyl(0.042, 0.055, 0.78, px, -0.65, z + s * 0.92, dark.darkened(0.15), MB.COL, 6)
			# lanterns on the end posts
			for px: float in [x0 + 0.06, x1 - 0.06]:
				if (s > 0.0) == (px > x0 + 1.0):
					_bridge_lantern(b, px, deck.call(px) + 0.38, z + s, dark)
		for px: float in [x0 + ln * 0.3, x0 + ln * 0.7]:
			b.box(0.05, 0.05, 0.86, px, -0.02, z, dark, MB.COL)
		if row == 0:
			# little thatched shelter over the middle of the span
			var cx := (x0 + x1) * 0.5
			for sx: float in [-0.42, 0.42]:
				for s: float in [-0.4, 0.4]:
					b.cyl(0.022, 0.028, 0.95, cx + sx, 0.08, z + s, dark, MB.COL, 5)
				b.box(0.035, 0.04, 0.9, cx + sx, 0.98, z, dark, MB.COL)
			for s: float in [-0.4, 0.4]:
				b.box(0.95, 0.04, 0.035, cx, 0.98, z + s, dark, MB.COL)
			b.roof(1.24, 0.4, 1.16, cx, 0.99, z, MB.C("a08a5a"), false, 0.4, 0.12, 0.05, 0.045)
			b.box(1.1, 0.03, 0.05, cx, 1.375, z, dark, MB.COL)
			for sx: float in [-0.62, 0.62]:   # crossed finials (silang gunting)
				for s: float in [-1.0, 1.0]:
					b.box(0.025, 0.24, 0.03, cx + sx, 1.45, z, dark, MB.COL, Vector3(s * 0.5, 0, 0))
			_bridge_lantern(b, cx + 0.42, 0.72, z + 0.46, dark)
		add_child(b.instance())

func _bridge_lantern(b: MB, x: float, y: float, z: float, frame: Color) -> void:
	b.box(0.13, 0.02, 0.13, x, y, z, frame)
	b.cyl(0.07, 0.05, 0.13, x, y + 0.02, z, MB.C("ffbe5c"), MB.GLOW, 6, Vector3.ZERO, 0.0)
	b.hip(0.2, 0.08, 0.2, x, y + 0.15, z, frame, 0.0, false, MB.COL)

# ---------- plants ----------

func _multi(mesh: Mesh, xforms: Array, shadows := true, tints: Array = []) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not tints.is_empty()
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for k in xforms.size():
		mm.set_instance_transform(k, xforms[k])
		if not tints.is_empty():
			mm.set_instance_color(k, tints[k])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

## Kinds of scattered plant: how many different meshes to grow and whether they cast shadows.
const KINDS := {
	"rain": [3, true], "rain2": [2, true], "tall": [2, true], "palm": [2, true], "banana": [2, true], "bamboo": [2, true],
	"nipah": [1, true], "fern": [2, false], "bush": [2, true], "flower": [3, true], "pandan": [1, false], "rock": [3, true],
	"reeds": [2, false], "lotus": [2, false], "shells": [1, false], "driftwood": [1, true], "wild": [3, false], "tuft": [3, false],
}

func _grow(kname: String, variant: int, b: MB, rng: RandomNumberGenerator) -> void:
	match kname:
		"rain": Props.rain_tree(b, rng, 2.7 + variant * 0.35, [0.0, -0.02, 0.025][variant])
		"rain2": Props.rain_tree(b, rng, 2.0 + variant * 0.3, [-0.045, 0.02][variant])
		"tall": Props.tall_tree(b, rng, 4.5 + variant * 0.7)
		"palm": Props.coconut_palm(b, rng, 2.6 + variant * 0.6)
		"banana": Props.banana(b, rng)
		"bamboo": Props.bamboo(b, rng)
		"nipah": Props.nipah(b, rng)
		"fern": Props.fern(b, rng)
		"bush": Props.bush(b, rng)
		"flower": Props.bush(b, rng, [Props._g("ea4335"), Props._g("f7cf3c"), Props._g("f58fb4")][variant])
		"pandan": Props.pandan(b, rng)
		"rock": Props.rock(b, rng, 0.2 + variant * 0.07)
		"reeds": Props.reeds(b, rng)
		"lotus": Props.lotus(b, rng)
		"shells": Props.shells(b, rng)
		"driftwood": Props.driftwood(b, rng)
		"wild": Props.wildflower(b, rng, [Props._g("fff6e0"), Props._g("f9d34a"), Props._g("e79ad0")][variant])
		"tuft": Props.grass_tuft(b, rng)

func _build_plants() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20
	var lists := {}   # kind -> variant -> [transform, tint, tile the plant has to clear for (or -1)]
	for kname: String in KINDS:
		lists[kname] = []
		for k in int(KINDS[kname][0]):
			(lists[kname] as Array).append([])
	var put := func(kname: String, x: float, z: float, s: float, y := NAN) -> void:
		x = clampf(x, 0.4, N - 0.4)   # nothing pokes through the cut faces
		z = clampf(z, 0.4, N - 0.4)
		if is_nan(y):
			y = _look_h(x, z) - 0.015
		var vi := rng.randi() % int(KINDS[kname][0])
		var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.9, 1.15), s)), Vector3(x, y, z))
		var k := rng.randf_range(0.86, 1.14)
		var warm := rng.randf_range(-0.09, 0.12)
		var tile_i := int(floor(x))
		var tile_j := int(floor(z))
		((lists[kname] as Array)[vi] as Array).append([xf, Color(k * (1.0 + warm), k, k * (1.0 - warm)), tile_j * N + tile_i if buildable(tile_i, tile_j) else -1])
	for j in N:
		for i in N:
			var x := i + 0.5
			var z := j + 0.5
			var wd := water_dist(x, z)
			match tile(i, j):
				JUNGLE:
					# how deep into the forest this tile is, from the clearing or river edge
					var deep := (5.6 - z) if z < 5.6 and x > 7.0 else (river_x(z) - 1.0 - x if z > 5.6 else 3.0)
					var r := rng.randf()
					var kname := ""
					var s := rng.randf_range(0.88, 1.15)
					if deep < 1.0:      # forest edge: low, leafy, flowering
						if r < 0.16: kname = "rain2"
						elif r < 0.34: kname = "banana"
						elif r < 0.42: kname = "bamboo"
						elif r < 0.5: kname = "palm"
					elif deep < 2.4:    # mid layer
						if r < 0.34: kname = "rain2"
						elif r < 0.54: kname = "rain"
						elif r < 0.62: kname = "bamboo"
						elif r < 0.7: kname = "palm"
						elif r < 0.78: kname = "banana"
					else:               # deep forest: big crowns with emergents above
						if r < 0.36: kname = "rain"
						elif r < 0.62: kname = "tall"
						elif r < 0.7: kname = "rain2"
						elif r < 0.77: kname = "palm"
						s += 0.08
					# keep the view down to the waterfall and plunge pool open
					if x + z < 17.5 and absf(x - z) < 3.0 and kname != "":
						kname = "" if absf(x - z) < 2.2 else "banana"
					if kname != "":
						put.call(kname, x + rng.randf_range(-0.3, 0.3), z + rng.randf_range(-0.3, 0.3), s)
					for k in (2 if deep < 1.6 else 1):
						var u := rng.randf()
						var low := "fern" if u < 0.42 else ("bush" if u < 0.6 else ("pandan" if u < 0.72 else ("rock" if u < 0.82 else "flower")))
						if low == "flower" and deep > 1.6:
							low = "fern"
						put.call(low, i + rng.randf(), j + rng.randf(), rng.randf_range(0.85, 1.4))
				ROCK:
					var hl := hill(x, z)
					var front := absf(x - z) < 3.0 and x + z > 6.0
					if not front and rng.randf() < 0.62:
						put.call(["rain2", "rain", "tall", "bamboo"][rng.randi() % 4] if hl < 3.4 else "rain2", x, z, rng.randf_range(0.7, 0.95))
					if not front or rng.randf() < 0.4:
						put.call(["fern", "bush"][rng.randi() % 2], i + rng.randf(), j + rng.randf(), rng.randf_range(0.8, 1.2))
				SAND:
					if rng.randf() < 0.13:
						put.call("palm", x + rng.randf_range(-0.2, 0.2), z + rng.randf_range(-0.25, 0.1), rng.randf_range(0.9, 1.12))
					var u := rng.randf()
					if u < 0.1:
						put.call("rock", i + rng.randf_range(0.2, 0.8), j + rng.randf_range(0.2, 0.8), rng.randf_range(0.5, 1.0))
					elif u < 0.26:
						put.call("shells", i + rng.randf_range(0.2, 0.8), j + rng.randf_range(0.2, 0.8), rng.randf_range(0.9, 1.3))
					elif u < 0.31:
						put.call("driftwood", x, z, rng.randf_range(0.7, 0.9))
					elif u < 0.4 and z < SEA_Z - 1.4:
						put.call("pandan", i + rng.randf_range(0.3, 0.7), j + rng.randf_range(0.3, 0.7), rng.randf_range(0.8, 1.2))
				GRASS:
					if wd < 1.3 and rng.randf() < 0.35:
						put.call(["flower", "fern", "rock", "bush"][rng.randi() % 4], i + rng.randf_range(0.2, 0.8), j + rng.randf_range(0.2, 0.8), rng.randf_range(0.75, 1.15))
	# life along the river: boulders with foam collars, reeds, lotus in the slack water
	var collars: Array = []
	for p: Vector3 in [Vector3(5.95, 7.62, 1.5), Vector3(5.72, 7.95, 0.9), Vector3(8.35, 7.75, 1.1)]:   # corner stones where the pool narrows
		put.call("rock", p.x, p.y, p.z)
	for k in 34:
		var z := rng.randf_range(7.8, 26.0)
		var x := river_x(z) + rng.randf_range(-1.4, 1.4)
		var wd := water_dist(x, z)
		if absf(wd + 0.15) < 0.42 and not _on_bridge(z):
			var s := rng.randf_range(0.7, 1.5)
			put.call("rock", x, z, s, WATER_Y - 0.05 if wd < -0.15 else NAN)
			if wd < -0.22:
				collars.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, 1, s)), Vector3(x, WATER_Y + 0.014, z)))
	for k in 58:
		var z := rng.randf_range(6.0, 26.4)
		var side := -1.0 if rng.randf() < 0.62 else 1.0
		var x := river_x(z) + side * (0.92 + 0.7 * smoothstep(23.0, 27.5, z)) + rng.randf_range(-0.12, 0.1) * side
		if absf(water_dist(x, z) + 0.05) < 0.16 and not _on_bridge(z):
			put.call("reeds", x, z, rng.randf_range(0.7, 1.15), WATER_Y - 0.02)
	for p: Vector3 in [Vector3(8.1, 6.35, 1.0), Vector3(7.95, 7.55, 0.85), Vector3(6.2, 7.6, 0.9), Vector3(7.85, 10.6, 0.8), Vector3(6.75, 16.1, 0.95), Vector3(5.75, 18.9, 0.85), Vector3(7.25, 23.3, 0.9), Vector3(8.6, 24.6, 0.8)]:
		put.call("lotus", p.x, p.y, p.z, WATER_Y + 0.004)
	# nipah palms crowd the muddy west bank near the river mouth
	for p: Vector2 in [Vector2(5.6, 22.6), Vector2(5.5, 23.7), Vector2(5.9, 24.5)]:
		put.call("nipah", p.x, p.y, rng.randf_range(0.9, 1.15), -0.08)
	# grass tufts and wild flowers, gathered in drifts across the open ground
	for j in N:
		for i in N:
			if tile(i, j) != GRASS:
				continue
			for k in 4:
				var x := i + rng.randf_range(0.04, 0.96)
				var z := j + rng.randf_range(0.04, 0.96)
				var drift := _noise.get_noise_2d(x * 4.0 + 300.0, z * 4.0) * 0.5 + 0.5
				var bank := smoothstep(1.6, 0.5, water_dist(x, z)) * 0.3
				if water_dist(x, z) > 0.3 and rng.randf() < smoothstep(0.38, 0.72, drift) * 0.6 + 0.06 + bank:
					put.call("tuft", x, z, rng.randf_range(0.8, 1.45))
			var bloom := _noise.get_noise_2d(i * 6.0 - 200.0, j * 6.0) * 0.5 + 0.5
			if rng.randf() < smoothstep(0.5, 0.75, bloom) * 0.55:
				put.call("wild", i + rng.randf_range(0.1, 0.9), j + rng.randf_range(0.1, 0.9), rng.randf_range(0.9, 1.3))
	for kname: String in KINDS:
		for vi in int(KINDS[kname][0]):
			var l: Array = (lists[kname] as Array)[vi]
			if l.is_empty():
				continue
			var b := MB.new()
			_grow(kname, vi, b, rng)
			var xs: Array = []
			var tints: Array = []
			for e: Array in l:
				xs.append(e[0])
				tints.append(e[1])
			var mi := _multi(b.build(), xs, KINDS[kname][1], tints)
			# plants on buildable land are remembered per tile so that buildings can clear them
			for k in l.size():
				var key: int = l[k][2]
				if key < 0:
					continue
				if not tufts.has(key):
					tufts[key] = []
				(tufts[key] as Array).append([mi.multimesh, k, xs[k]])
	if not collars.is_empty():
		var q := PlaneMesh.new()
		q.size = Vector2(1.05, 1.05)
		var m := _shader("res://shaders/fall.gdshader")
		m.set_shader_parameter("mode", 2)
		m.render_priority = 1
		q.material = m
		_multi(q, collars, false)

func _on_bridge(z: float) -> bool:
	for j: int in BRIDGE_ROWS:
		if z > j - 0.35 and z < j + 1.35:
			return true
	return false

## One-off natural curiosities, all baked into a single mesh; none stand on buildable ground.
func _build_landmarks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var b := MB.new()
	var place := func(what: String, x: float, z: float, s: float, ry := 0.0, y := NAN) -> void:
		b.at(x, _look_h(x, z) if is_nan(y) else y, z, ry, s)
		Callable(Props, what).call(b, rng)
	place.call("shrine_stone", 17.5, 4.9, 1.15, PI * 0.25)
	place.call("termite_mound", 23.4, 5.0, 1.0, 0.6)
	place.call("mushroom_log", 13.2, 5.15, 1.0, 0.5)
	place.call("mushroom_log", 4.9, 16.4, 0.9, -0.9)
	place.call("rafflesia", 27.6, 5.05, 1.0)
	place.call("rafflesia", 4.75, 11.4, 0.95)
	for p: Vector3 in [Vector3(6.3, 25.0, 1.0), Vector3(5.6, 25.9, 1.15), Vector3(6.5, 26.0, 0.8)]:
		place.call("mangrove", p.x, p.y, p.z, rng.randf() * TAU, -0.16)
	for p: Vector3 in [Vector3(13.5, 27.75, 0.8), Vector3(19.2, 28.0, 0.9), Vector3(26.3, 27.7, 0.8), Vector3(2.2, 27.9, 0.8)]:
		place.call("coral", p.x, p.y, p.z, rng.randf() * TAU)
	b.reset()
	# skerries off the beach
	for p: Array in [[23.4, 29.6, 0.42], [23.95, 29.95, 0.26], [22.95, 30.1, 0.2], [9.6, 30.3, 0.34], [10.1, 30.0, 0.2], [30.4, 28.3, 0.3]]:
		var s: float = p[2]
		Props._boulder(b, p[0], -0.5, p[1], Vector3(s, 0.5 + s * 0.75, s), Props._g("857c6d"), rng, 0.45, 8)
		_foam_disc(p[0], p[1], Vector2(s, s) * 3.5, 2, WATER_Y + 0.045)
	add_child(b.instance())

## The slab as a museum piece: stones and roots showing in the cut faces, and a rosewood stand with a brass line.
func _build_slab_dressing() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var b := MB.new()
	for k in 44:
		var on_x := k % 2 == 0
		var u := rng.randf_range(0.5, N - 0.5)
		var y := rng.randf_range(-3.1, -0.9)
		var s := rng.randf_range(0.08, 0.26)
		var col := Props._g("8d8272").lerp(Props._g("6b665f"), rng.randf()).lerp(Props._g("a06a48"), rng.randf() * 0.4)
		b.at(N if on_x else u, y, u if on_x else N)
		Props._boulder(b, 0, 0, 0, Vector3(s * 0.35 if on_x else s * 1.3, s * 1.3, s * 1.3 if on_x else s * 0.35), col, rng, 0.0, 6)
	b.reset()
	# roots reaching down through the soil under grass and jungle
	for k in 26:
		var z := rng.randf_range(0.2, 6.5) if k < 15 else rng.randf_range(6.5, 25.0)
		var ln := rng.randf_range(0.6, 1.7) if k < 15 else rng.randf_range(0.25, 0.6)
		var pts := PackedVector3Array()
		var drift := rng.randf_range(-0.35, 0.35)
		for q in 5:
			var t := q / 4.0
			pts.append(Vector3(N + 0.012 + 0.03 * sin(t * 7.0 + k), -0.08 - ln * t, z + drift * t + sin(t * 6.0 + k) * 0.08))
		b.tube(pts, rng.randf_range(0.03, 0.06) if k < 15 else 0.022, Props._g("8a6a48").darkened(rng.randf() * 0.25), MB.COL, 4, 0.006, 0.4, false)
		if k < 15:
			b.tube(PackedVector3Array([pts[2], pts[2] + Vector3(0.01, -0.22, 0.2 * signf(drift)), pts[2] + Vector3(0, -0.4, 0.26 * signf(drift))]), 0.018, Props._g("8a6a48"), MB.COL, 3, 0.005, 0.4, false)
	# a forgotten blue-and-white jar and some coins, waiting for an archaeologist
	b.lathe(PackedVector2Array([Vector2(0.1, 0), Vector2(0.2, 0.14), Vector2(0.19, 0.28), Vector2(0.08, 0.38), Vector2(0.11, 0.44)]), N - 0.05, -1.5, 14.6, Props._g("4f7fc0"), MB.GLAZE, 10, Vector3(0.5, 0, -0.3))
	b.torus(0.197, 0.012, N - 0.01, -1.3, 14.72, Props._g("eef2ee"), MB.GLAZE, 12, 4, Vector3(0.5, 0, -0.3))
	for k in 4:
		b.cyl(0.045, 0.045, 0.014, N + 0.012, -1.62 - 0.03 * (k % 2), 14.95 + k * 0.1, Props._g("e0b040"), MB.GOLD, 7, Vector3(0.3, 0, -1.3))
	# stand
	var rose := Props._g("4a3024")
	var c := N * 0.5
	b.box(N + 1.0, 0.2, N + 1.0, c, SLAB_Y - 0.2, c, rose.lightened(0.06), MB.COL)
	b.box(N + 0.9, 0.08, N + 0.9, c, SLAB_Y - 0.28, c, Props._g("e0ac48"), MB.GOLD)
	b.box(N + 1.3, 0.32, N + 1.3, c, SLAB_Y - 0.6, c, rose, MB.COL)
	add_child(b.instance())

## Hide or restore the grass tufts on a tile (used when something is built or removed there).
func set_tufts(i: int, j: int, on: bool) -> void:
	var key := j * N + i
	if not tufts.has(key):
		return
	for e: Array in tufts[key]:
		var mm: MultiMesh = e[0]
		var xf: Transform3D = e[2]
		mm.set_instance_transform(e[1], xf if on else Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), xf.origin))
