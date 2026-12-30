class_name JossFire
extends Node3D
## The burning of joss paper before the houses at dusk on the Hungry Ghost feast (烧金纸): a ring of bricks on swept
## ground or an iron basin, real tongues of flame, and the sheets that are given to it one by one. Each sheet leaves the
## hand that held it, flutters in, catches at a corner, curls, blackens and is gone; scraps of it go up glowing in the
## draught and drift off as ash (shaders/blaze.gdshader, shaders/burning_sheet.gdshader). By night it lights the faces
## round it. The household's joss sticks stand in the ground beside it.
##
## The fire is for show only: Hazard knows nothing of it and it can catch nothing. The grass under it is swept away for
## the evening, it keeps clear of paths and houses (Festival.yards), somebody always has a stick to it, in the rain an
## umbrella is held over it, and the children are kept back. No ghost, no god, nothing to be afraid of.
##
## Read up in: Roots (National Heritage Board, Singapore), "Zhongyuan Festival" (offerings and joss paper burnt by the
## roadside, for one's own dead and for those whom nobody remembers); Penang Global Tourism, "Hungry Ghost Festival".
## Paper of the time: rough bamboo paper with a square of tin or gold-coloured foil; no printed notes.

const FLY := 0.55           # seconds from the hand to the embers
const BURN := 2.5           # and until nothing is left
const SHEETS := 8
const STICKS := 6
const RAIN_LOW := 0.55      # how high it burns under the umbrella
const RING := 0.135         # radius of the ring

static var _shader_f: Shader
static var _shader_s: Shader
static var _flames := {}
static var _sheet: ArrayMesh
static var _meshes := {}
static var _plain: ShaderMaterial

var heat := 0.0             # how it burns just now, and how it should
var want := 0.0
var flare := 0.0
var fed := 0                # sheets given to it, and those that have burnt away (also for the check)
var burnt := 0
var planted := 0
var rain := 0.0
var night := 0.0
var leaving := -1.0         # >= 0: the people have gone, it burns down by itself
var swept: Array[Vector2i] = []
var g: Game
var sheets: Array = []      # [seconds, from, to, turn, number, silver]
var _mat: ShaderMaterial
var _smoke: ShaderMaterial
var _thread: MeshInstance3D
var _papers: MultiMesh
var _joss: MultiMesh
var _light: OmniLight3D
var _t := 0.0
var _r := RandomNumberGenerator.new()

# ---------- what it is made of ----------

## The flames as one mesh: `n` tongues within `wide`, up to `tall` high, with sparks and scraps of ash.
static func flames(n: int, wide: float, tall: float, sparks := 0, scraps := 0) -> ArrayMesh:
	var key := "%d %.3f %.3f %d %d" % [n, wide, tall, sparks, scraps]
	if _flames.has(key):
		return _flames[key]
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	for k in n + sparks + scraps:
		var kind := 0.0 if k < n else (1.0 if k < n + sparks else 2.0)
		var at := Vector3.ZERO
		var size := Vector2(0.0075, 0.0075) if kind == 1.0 else Vector2(0.017, 0.013)
		if kind == 0.0:
			var a := k * 2.4
			var r := wide * 0.62 * sqrt(k / float(maxi(n - 1, 1)))
			at = Vector3(cos(a) * r, 0, sin(a) * r)
			var big := 1.0 - 0.5 * r / maxf(wide, 0.001)
			size = Vector2(wide * (0.62 if n > 2 else 0.9) * big, tall * 0.5 * big)
		var i0 := v.size()
		for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			v.append(at)
			uv.append(c)
			uv2.append(Vector2(fposmod(k * 0.618 + 0.13, 1.0), kind))
			col.append(Color(size.x, size.y, 0.0))
		idx.append_array([i0, i0 + 1, i0 + 2, i0, i0 + 2, i0 + 3])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.surface_set_material(0, plain())
	var up := maxf(tall * 1.8, 1.5 if scraps > 0 else (0.9 if sparks > 0 else 0.0))
	m.custom_aabb = AABB(Vector3(-wide - 0.3, -0.05, -wide - 0.3), Vector3(wide * 2.0 + 0.6, up + 0.1, wide * 2.0 + 0.6))
	_flames[key] = m
	return m

## The stuff of a fire that nobody leads: it burns as it is (a brazier, a hearth).
static func plain() -> ShaderMaterial:
	if _plain == null:
		_plain = blaze()
	return _plain

static func blaze() -> ShaderMaterial:
	if _shader_f == null:
		_shader_f = load("res://shaders/blaze.gdshader")
	var m := ShaderMaterial.new()
	m.shader = _shader_f
	return m

## A model with living flames instead of modelled ones: the fire goes into the same mesh as a surface of its own, each
## of `at` as [place, wide, tall]. (One thing more to draw, and no node to look after.)
static func alight(m: ArrayMesh, at: Array) -> ArrayMesh:
	for e: Array in at:
		var f := flames(int(e[3]) if e.size() > 3 else 5, e[1], e[2])
		var arr := f.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		for k in v.size():
			v[k] += e[0] as Vector3
		arr[Mesh.ARRAY_VERTEX] = v
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		m.surface_set_material(m.get_surface_count() - 1, plain())
	var box := AABB()
	for e: Array in at:
		var b := AABB((e[0] as Vector3) - Vector3(1, 0, 1) * float(e[1]) * 1.5, Vector3(float(e[1]) * 3.0, float(e[2]) * 1.8, float(e[1]) * 3.0))
		box = b if box.size == Vector3.ZERO else box.merge(b)
	m.custom_aabb = m.get_aabb().merge(box)
	return m

## Models of the feasts whose fire is a living one: [place, wide, tall, tongues].
const LIVE := {
	"ghost_table": [[Vector3(-0.13, 0.352, -0.08), 0.016, 0.06, 1], [Vector3(0.13, 0.352, -0.08), 0.016, 0.06, 1]],
	"ponggal": [[Vector3(0, 0.016, 0), 0.15, 0.17, 7]],
	"lemang": [[Vector3(-0.3, 0.02, -0.02), 0.1, 0.17, 4], [Vector3(-0.1, 0.02, 0.0), 0.09, 0.14, 4], [Vector3(0.1, 0.02, -0.03), 0.1, 0.18, 4], [Vector3(0.3, 0.02, -0.01), 0.09, 0.15, 4]],
	"fire_pit": [[Vector3(-0.14, 0.035, -0.7), 0.07, 0.12, 3], [Vector3(0.12, 0.035, -0.32), 0.07, 0.1, 3], [Vector3(-0.08, 0.035, 0.1), 0.07, 0.13, 3], [Vector3(0.17, 0.035, 0.46), 0.07, 0.11, 3], [Vector3(-0.16, 0.035, 0.84), 0.07, 0.12, 3]],
}

static func lit(id: String, m: ArrayMesh) -> ArrayMesh:
	return alight(m, LIVE[id]) if LIVE.has(id) else m

static func sheet_mesh() -> ArrayMesh:
	if _sheet == null:
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		var uv := PackedVector2Array()
		var idx := PackedInt32Array()
		const K := 6
		for j in K:
			for i in K:
				var q := Vector2(i, j) / (K - 1.0)
				v.append(Vector3((q.x - 0.5) * 0.074, 0, (q.y - 0.5) * 0.09))
				n.append(Vector3.UP)
				uv.append(q)
				if i < K - 1 and j < K - 1:
					var a := j * K + i
					idx.append_array([a, a + 1, a + K + 1, a, a + K + 1, a + K])
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_INDEX] = idx
		_sheet = ArrayMesh.new()
		_sheet.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		if _shader_s == null:
			_shader_s = load("res://shaders/burning_sheet.gdshader")
		var m := ShaderMaterial.new()
		m.shader = _shader_s
		_sheet.surface_set_material(0, m)
	return _sheet

const PAPER := Color(0.93, 0.82, 0.55)
const FOIL := [Color(0.98, 0.74, 0.22), Color(0.82, 0.85, 0.89)]

## One sheet laid flat, its foil up; `half` folds it once.
static func _leaf(b: MB, at: Vector3, turn: float, silver: int, half := false, thick := 0.003) -> void:
	var d := 0.09 * (0.5 if half else 1.0)
	b.box(0.074, thick, d, at.x, at.y, at.z, PAPER.darkened(0.03 * (silver + int(half))), MB.COTTON, Vector3(0, turn, 0), 0.05)
	if not half:
		b.box(0.037, 0.0012, 0.042, at.x, at.y + thick, at.z, FOIL[silver], MB.GOLD, Vector3(0, turn, 0), 0.0)

## A little ship of foil, folded (元宝).
static func _ingot(b: MB, at: Vector3, turn: float, silver: int, s := 1.0) -> void:
	var was := b.base
	b.base = was * Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * s), at)
	b.lathe(PackedVector2Array([Vector2(0.006, 0), Vector2(0.017, 0.006), Vector2(0.021, 0.017), Vector2(0.014, 0.015), Vector2(0.001, 0.014)]), 0, 0, 0, FOIL[silver], MB.GOLD, 8)
	for sx: float in [-1.0, 1.0]:
		b.box(0.016, 0.005, 0.016, sx * 0.023, 0.014, 0, FOIL[silver], MB.GOLD, Vector3(0, 0, sx * 0.7), 0.05)
	b.sph(0.009, 0, 0.017, 0, FOIL[silver].lightened(0.1), MB.GOLD, Vector3(1.1, 0.8, 1), 7, 4)
	b.base = was

static func thing(id: String) -> ArrayMesh:
	if _meshes.has(id):
		return _meshes[id]
	var b := MB.new()
	match id:
		"ring", "basin":
			if id == "ring":   # bricks set in a round on the bare earth
				b.lathe(PackedVector2Array([Vector2(0.27, 0.001), Vector2(0.2, 0.006), Vector2(0.001, 0.007)]), 0, 0, 0, Color(0.4, 0.31, 0.22), MB.EARTH, 18)
				for k in 11:
					var a := TAU * k / 11.0
					b.box(0.068, 0.036, 0.036, cos(a) * RING, 0.003, sin(a) * RING, Color(0.62, 0.32, 0.22).lerp(Color(0.45, 0.25, 0.19), fposmod(k * 0.37, 1.0)), MB.CLAY, Vector3(0, -a + PI * 0.5 + 0.06 * sin(k * 3.0), 0))
			else:   # an old iron pan on three stones
				b.lathe(PackedVector2Array([Vector2(0.26, 0.001), Vector2(0.2, 0.006), Vector2(0.001, 0.007)]), 0, 0, 0, Color(0.4, 0.31, 0.22), MB.EARTH, 18)
				for k in 3:
					var a := TAU * k / 3.0 + 0.5
					b.sph(0.032, cos(a) * 0.1, 0.014, sin(a) * 0.1, Color(0.5, 0.48, 0.45), MB.STONE, Vector3(1.1, 0.75, 1), 8, 5, 0.2, k)
				b.lathe(PackedVector2Array([Vector2(0.06, 0.028), Vector2(0.115, 0.038), Vector2(0.148, 0.068), Vector2(0.152, 0.07), Vector2(0.142, 0.068), Vector2(0.105, 0.044), Vector2(0.001, 0.04)]), 0, 0, 0, Color(0.2, 0.185, 0.18), MB.IRON, 18)
			var y := 0.008 if id == "ring" else 0.042
			b.sph(0.1, 0, y, 0, Color(0.3, 0.285, 0.275), MB.EARTH, Vector3(1.05, 0.24, 1.05), 14, 5, 0.12, 3)   # ash
			for k in 12:
				var a := k * 2.4
				var r := 0.026 * sqrt(float(k))
				var up := y + 0.024 * (1.0 - r / 0.11)
				b.box(0.036, 0.004, 0.03, cos(a) * r, up, sin(a) * r, [Color(0.09, 0.08, 0.08), Color(0.24, 0.22, 0.21)][k % 2], MB.EARTH, Vector3(0.4 * sin(k * 1.7), a, 0.4 * cos(k * 2.3)))
				if k % 2 == 0:
					b.sph(0.0125, cos(a + 0.6) * r * 0.9, up + 0.002, sin(a + 0.6) * r * 0.9, Color(1.0, 0.33, 0.06), MB.GLOW, Vector3(1.3, 0.5, 1), 6, 3)
		"paper_piles":   # what is still to be given: bundles of paper tied with straw, a basket of folded ships
			for q: Array in [[0.0, 0.0, 9, 0], [0.095, 0.018, 7, 1], [0.03, 0.105, 5, 0]]:
				for k in int(q[2]):
					_leaf(b, Vector3(q[0] + 0.002 * sin(k * 2.1), 0.002 + k * 0.0052, q[1]), 0.12 * sin(k * 1.9 + q[0] * 40.0), q[3], false, 0.005)
				if q[3] == 1:
					b.box(0.078, 0.003, 0.007, q[0], 0.002 + int(q[2]) * 0.0052, q[1] + 0.03, Color(0.78, 0.18, 0.12), MB.ROPE, Vector3(0, 0.1, 0))
		"ship_basket":
			b.lathe(PackedVector2Array([Vector2(0.06, 0), Vector2(0.086, 0.028), Vector2(0.094, 0.06), Vector2(0.088, 0.06), Vector2(0.07, 0.022), Vector2(0.001, 0.018)]), 0, 0, 0, Color(0.78, 0.62, 0.38), MB.WEAVE, 14)
			b.torus(0.091, 0.006, 0, 0.06, 0, Color(0.62, 0.46, 0.26), MB.ROPE, 14, 4)
			for k in 15:
				var a := k * 2.4
				var r := 0.0175 * sqrt(float(k))
				_ingot(b, Vector3(cos(a) * r, 0.05 + 0.02 * (1.0 - r / 0.07), sin(a) * r), a, k % 3 / 2)
		"sheet", "sheet_s":   # between finger and thumb by its upper edge, the foil toward the fire
			var s := int(id == "sheet_s")
			b.box(0.074, 0.09, 0.003, 0, -0.078, 0.012, PAPER, MB.COTTON, Vector3(0.12, 0, 0), 0.05)
			for q: float in [-1.0, 1.0]:
				b.box(0.037, 0.042, 0.0012, 0, -0.053, 0.0115 + q * 0.0021, FOIL[s], MB.GOLD, Vector3(0.12, 0, 0), 0.0)
		"wad":   # what the left hand holds ready
			for k in 6:
				_leaf(b, Vector3(-0.012 + 0.002 * sin(k * 2.0), 0.004 + k * 0.0042, 0.02), 0.1 * sin(k * 1.7), 0, false, 0.004)
		"flat":
			_leaf(b, Vector3.ZERO, 0.0, 0)
		"half":
			_leaf(b, Vector3.ZERO, 0.0, 0, true, 0.006)
			b.box(0.037, 0.0012, 0.02, 0, 0.006, 0, FOIL[0], MB.GOLD, Vector3.ZERO, 0.0)
		"ship":
			_ingot(b, Vector3.ZERO, 0.0, 0, 1.15)
		"poker":   # a peeled stick, its end burnt black
			b.tube(PackedVector3Array([Vector3(0, -0.1, 0), Vector3(0.003, 0.1, 0.002), Vector3(-0.002, 0.27, 0)]), 0.0068, Color(0.62, 0.46, 0.28), MB.WOOD, 6, 0.0056)
			b.tube(PackedVector3Array([Vector3(-0.002, 0.27, 0), Vector3(0, 0.335, 0)]), 0.0058, Color(0.1, 0.085, 0.08), MB.WOOD, 6, 0.0035)
			b.sph(0.0052, 0, 0.336, 0, Color(1.0, 0.36, 0.08), MB.GLOW, Vector3.ONE, 6, 4)
		"sticks":   # three joss sticks standing in the ground
			b.lathe(PackedVector2Array([Vector2(0.02, 0.0), Vector2(0.012, 0.008), Vector2(0.001, 0.01)]), 0, 0, 0, Color(0.46, 0.36, 0.26), MB.EARTH, 8)
			for k in 3:
				var a := TAU * k / 3.0
				var top := Vector3(cos(a) * 0.016, 0.125 - 0.008 * k, sin(a) * 0.016)
				b.tube(PackedVector3Array([Vector3(cos(a) * 0.004, 0, sin(a) * 0.004), top * Vector3(0.6, 0.45, 0.6)]), 0.0024, Color(0.72, 0.16, 0.12), MB.BAMBOO, 4)
				b.tube(PackedVector3Array([top * Vector3(0.6, 0.45, 0.6), top]), 0.0034, Color(0.6, 0.42, 0.24), MB.EARTH, 5)
				b.sph(0.0052, top.x, top.y, top.z, Color(1.0, 0.36, 0.08), MB.GLOW, Vector3.ONE, 6, 4)
	b.pattern(0, 1.6)
	_meshes[id] = b.build()
	return _meshes[id]

# ---------- one fire ----------

func _init(game: Game, kind: String, number: int, sticks_at: Vector3) -> void:
	g = game
	_r.seed = hash([number, "joss"])
	_put(thing(kind))
	_papers = _many(sheet_mesh(), SHEETS, true)
	_joss = _many(thing("sticks"), STICKS, false)
	for k in STICKS:
		_joss.set_instance_transform(k, Transform3D(Basis(Vector3.UP, k * 1.9), sticks_at + Vector3(stick_x(k), 0, 0.012 * sin(k * 2.6))))
	_joss.visible_instance_count = 0
	_mat = blaze()
	_mat.set_shader_parameter("heat", 0.0)
	var f := _put(flames(9, 0.125, 0.27, 4 if Prefs.low else 12, 3 if Prefs.low else 9))
	f.position.y = 0.024 if kind == "ring" else 0.05
	f.material_override = _mat
	_smoke = Smoke.material().duplicate()   # (the smoke of every hearth, but it follows this fire)
	_smoke.set_shader_parameter("amount", 0.0)
	_put(Smoke.mesh([[Vector3(0.0, 0.2, 0.0), Smoke.HEARTH, 0.8, 1.0], [Vector3(0.05, 0.16, -0.03), Smoke.HEARTH, 0.55, 0.7]], false, _smoke))
	_thread = _put(Smoke.mesh([[sticks_at + Vector3(0.0, 0.13, 0.0), Smoke.INCENSE, 0.6, 1.0]], false, _smoke))   # and a thread from the joss sticks
	_thread.visible = false
	if Prefs.low:
		return
	if Agents.HEADLESS:
		return
	_light = OmniLight3D.new()
	_light.shadow_enabled = false
	_light.omni_attenuation = 1.1
	_light.light_color = Color(1.0, 0.58, 0.24)
	_light.omni_range = 1.9
	_light.light_energy = 0.0
	_light.position = Vector3(0, 0.3, 0)
	add_child(_light)

static func stick_x(k: int) -> float:
	return [0.0, 0.05, -0.05, 0.1, -0.1, 0.15][k % STICKS]

func _put(m: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

func _many(m: Mesh, n: int, custom: bool) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = custom
	mm.mesh = m
	mm.instance_count = n
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-1.6, -0.1, -0.8), Vector3(2.4, 1.0, 1.6))
	add_child(mi)
	for k in n if custom else 0:
		mm.set_instance_transform(k, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.0001), Vector3.ZERO))
		mm.set_instance_custom_data(k, Color(0, 0, 0, 0))
	return mm

## A sheet leaves a hand (`from` in the world) for the embers.
func feed(from: Vector3, silver := false) -> void:
	if sheets.size() >= SHEETS:
		sheets.pop_front()
		burnt += 1
	fed += 1
	var a := _r.randf() * TAU
	var r := _r.randf_range(0.0, 0.055)
	sheets.append([0.0, to_local(from) if is_inside_tree() else from - position, Vector3(cos(a) * r, 0.062 + _r.randf() * 0.02, sin(a) * r), _r.randf() * TAU, _r.randf(), silver])

## Joss sticks are set into the ground.
func plant() -> void:
	planted += 1
	_joss.visible_instance_count = mini(planted, STICKS)

## A stick goes through the embers: sparks.
func stir(much: float) -> void:
	flare = maxf(flare, much)

func tick(dt: float) -> void:
	_t += dt
	var ease_to := want * lerpf(1.0, RAIN_LOW, clampf(rain * 1.6, 0.0, 1.0))
	if leaving >= 0.0:
		leaving += dt
		ease_to = 0.0
	heat = move_toward(heat, ease_to, dt * (0.22 if ease_to > heat else 0.12))
	flare = move_toward(flare, 0.0, dt * 0.9)
	for k in range(sheets.size() - 1, -1, -1):
		var e: Array = sheets[k]
		var was := float(e[0])
		e[0] = was + dt
		if was < FLY + 0.35 and e[0] >= FLY + 0.35:
			flare = 1.0
		if e[0] >= FLY + BURN:
			sheets.remove_at(k)
			burnt += 1
	if Agents.HEADLESS:
		return
	for k in SHEETS:
		if k >= sheets.size():
			_papers.set_instance_transform(k, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.0001), Vector3.ZERO))
			continue
		var e: Array = sheets[k]
		var c := minf(float(e[0]) / FLY, 1.0)
		var p: Vector3 = (e[1] as Vector3).lerp(e[2], c * c * (1.4 - 0.4 * c))
		p.y += sin(c * PI) * 0.035
		p.x += sin(c * 7.0 + float(e[4]) * 9.0) * 0.014 * (1.0 - c)
		var on := clampf((float(e[0]) - FLY - 0.05) / (BURN - 0.1), 0.0, 1.0)
		var tilt := Vector3(lerpf(1.25, 0.28 * sin(float(e[4]) * 20.0), c), float(e[3]) * c, lerpf(0.0, 0.3 * cos(float(e[4]) * 31.0), c) + sin(c * 9.0) * 0.5 * (1.0 - c))
		p.y += on * on * 0.018
		_papers.set_instance_transform(k, Transform3D(Basis.from_euler(tilt), p))
		_papers.set_instance_custom_data(k, Color(on, e[4], 1.0 if e[5] else 0.0, 0.0))
	_mat.set_shader_parameter("heat", heat)
	_mat.set_shader_parameter("flare", flare * minf(1.0, heat * 2.0))
	_mat.set_shader_parameter("loose", 1.0 - 0.7 * clampf(rain * 2.0, 0.0, 1.0))
	if _smoke != null:
		_thread.visible = _joss.visible_instance_count > 0
		_smoke.set_shader_parameter("amount", (0.75 + 0.35 * flare) * minf(1.0, heat * 1.5 + (0.35 if leaving >= 0.0 and leaving < 14.0 else 0.0)) * (0.75 if Prefs.low else 1.0))
		var tint: Variant = Smoke.mat.get_shader_parameter("tint") if Smoke.mat != null else null   # the light of the hour (Fx)
		if tint != null:
			_smoke.set_shader_parameter("tint", tint)
	if _light != null:
		var beat := 0.86 + 0.09 * sin(_t * 9.0) + 0.07 * sin(_t * 23.0 + 1.3)
		_light.light_energy = heat * (0.35 + 1.5 * night) * beat * (1.0 + flare * 0.55)
		_light.position = Vector3(sin(_t * 7.0) * 0.02, 0.3 + flare * 0.05, cos(_t * 8.3) * 0.02)

func _process(dt: float) -> void:   # (left alone: nobody else moves it any more)
	if leaving < 0.0:
		return
	tick(dt)
	if leaving > 22.0:
		PotehiShow.regrow(g, swept)
		queue_free()

# ---------- the household round it ----------

const FIRE := Vector2(1.55, 3.3)     # in the coordinates of a yard (Festival.yards: free ground x -0.5..2.5, z 2..4)
const TABLE := Vector2(0.2, 2.6)
const PRAY := Vector2(-0.12, 2.98)
const SEAT := Vector2(0.82, 3.52)    # who folds
const AWAY := 0.35                   # from the middle of the fire to whoever feeds it

class Yard extends FestActs.Scene:
	var fire: JossFire
	var number := 0
	var _beat := {}              # part -> [clock, period, sheets given, pause]
	func start(snap: bool) -> void:
		var at := v.at(FIRE.x, FIRE.y)
		mid = Vector3(at.x, 0, at.y)
		var pray := v.at(PRAY.x, PRAY.y + AnimsGhost.PLANT.z) - at
		fire = JossFire.new(f.g, "basin" if number == 1 else "ring", f.g.day * 7 + number, Vector3(pray.x, 0, pray.y))
		fire.swept = PotehiShow.sweep(f.g, [at, at + Vector2(0.45, 0), at - Vector2(0.45, 0), at + Vector2(0, 0.45), at - Vector2(0, 0.45), v.at(PRAY.x, PRAY.y + 0.2)])
		fire.position = Vector3(at.x, f.g.terrain.walk_y(at.x, at.y), at.y)
		fire.set_process(false)
		f.add_child(fire)
		super.start(snap)
	func _fill() -> void:
		JossFire.ours(f, v, todo)
		super._fill()
		JossFire.ours_no_more(todo)
	func _seat(p: Festival.Part, k: Dictionary) -> void:
		super._seat(p, k)
		p.u.path = JossFire.round_about(p.u.pos, p.u.path, [[v.at(FIRE.x, FIRE.y), 0.3], [v.at(TABLE.x - 0.24, TABLE.y), 0.34], [v.at(TABLE.x + 0.24, TABLE.y), 0.34]])
	func tick(dt: float) -> void:
		super.tick(dt)
		if not is_instance_valid(fire):
			return
		fire.rain = f.g.sky.rain_strength
		fire.night = f.g.sky.night
		var wet := fire.rain > 0.12
		var there := false
		for p in parts:
			if p.mode != Festival.AT or not is_instance_valid(p.u.node):
				continue
			if not _beat.has(p):
				var n := _beat.size()
				_beat[p] = [n * 1.35, {"joss_feed": 3.5 + 0.45 * (n % 3), "joss_fold": 6.5, "joss_pray": 13.0, "joss_stir": 9.0}.get(p.anim, 11.0), 0, 0.0]
			var e: Array = _beat[p]
			if float(e[3]) > 0.0:
				e[3] = float(e[3]) - dt
				continue
			var was := fposmod(float(e[0]), float(e[1])) / float(e[1])
			e[0] = float(e[0]) + dt
			var c := fposmod(float(e[0]), float(e[1])) / float(e[1])
			var silver := int(e[2]) % 3 == 2
			match p.anim:
				"joss_feed":
					there = true
					if was < AnimsGhost.RELEASE and c >= AnimsGhost.RELEASE and fire.heat > 0.12:
						e[2] = int(e[2]) + 1
						fire.feed(p.u.node.transform * AnimsGhost.FEED, silver)
				"joss_pray":
					if was < AnimsGhost.SET and c >= AnimsGhost.SET:
						fire.plant()
				"joss_stir", "joss_cover":
					there = true
					p.anim = "joss_cover" if wet else "joss_stir"
					if p.anim == "joss_stir" and (was < 0.3 and c >= 0.3 or was < 0.5 and c >= 0.5):
						fire.stir(0.55)
				"joss_child", "joss_guard":
					c = fposmod(t, 11.0) / 11.0   # (the two of them together)
			if not Agents.HEADLESS:
				Chars.set_cue(p.u.node, Vector3(c, 1.0, float(silver) if p.anim == "joss_feed" else JossFire.stick_x(fire.planted)))
				if p.anim in ["joss_child", "joss_regard", "joss_guard"]:
					Chars.look(p.u.node, fire.position + Vector3(0, 0.22 + 0.2 * sin(t * 0.6), 0))
		fire.want = 1.0 if there else 0.0
		fire.tick(dt)
	func closing() -> void:
		if is_instance_valid(fire):   # it burns down on its own
			fire.leaving = 0.0
			fire.set_process(true)

## Who does the household's part: villagers of the Chinese community in its own dress, not in the clothes of a trade (a
## hunter's headband and quiver would be taken for another people's). Where none is free, family on a visit ("kin", of
## the same community, a few at most); where they are too few as well the place stays empty and the family is smaller.
static func ours(f: Festival, v: Festival.Venue, todo: Array) -> void:
	var taken := {}
	for k: Dictionary in todo:
		if k.get("who", "own") != "own" or k.has("u"):
			continue
		var best: Agents.Unit = null
		var bd := 1e9
		for u: Agents.Unit in f.g.agents.folk:
			if u.comm != "cina" or not u.kind.begins_with("cina") or taken.has(u) or not f.at_leisure(u) or (int(k.get("fem", -1)) >= 0 and u.fem != (int(k["fem"]) == 1)):
				continue
			var d: float = u.pos.distance_to(v.at(k["x"], k["z"])) + (0.0 if u.node.visible else 3.0)
			if d < bd:
				bd = d
				best = u
		k["ours"] = true
		if best != null:
			k["u"] = best
			taken[best] = true
		else:
			k["who"] = "kin"

static func ours_no_more(todo: Array) -> void:   # (whoever has not been found is looked for afresh the next time)
	for k: Dictionary in todo:
		if k.has("ours"):
			k["who"] = "own"
			k.erase("u")

## A way that goes round things: where a leg of it would pass through one, a corner is put in beside it.
static func round_about(from: Vector2, path: PackedVector2Array, things: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	var a := from
	for b in path:
		for e: Array in things:
			var o: Vector2 = e[0]
			var r: float = e[1]
			var n := Geometry2D.get_closest_point_to_segment(o, a, b)
			if n.distance_to(o) < r and b.distance_to(o) > r * 0.9 and a.distance_to(o) > r * 0.9 and a.distance_to(b) > 0.05:
				var side := (b - a).normalized().orthogonal()
				if side.dot(n - o) < 0.0:
					side = -side
				var w := o + side * (r + 0.12)
				out.append(w)
				a = w
		out.append(b)
		a = b
	return out

static func toward(x: float, z: float) -> float:
	return atan2(FIRE.x - x, FIRE.y - z)

## The households that burn paper this evening, each before its own house. Only those whose custom it is take part; a
## neighbour may stand by.
static func yards(f: Festival) -> Festival.Act:
	var list: Array = []
	var hs: Array[Festival.Venue] = f.yards(["cina"]).duplicate()
	var hid := func(v: Festival.Venue) -> float:   # (the largest circle where it is best seen: no roof before the fire)
		var s := 0.0
		for q: Vector2 in [Vector2.ZERO, Vector2(-1, 0), Vector2(0, -1)]:
			var p := v.at(FIRE.x + q.x, FIRE.y + q.y)
			s += f.hidden(floori(p.x), floori(p.y)) * (2.0 if q == Vector2.ZERO else 1.0)
		return s
	hs.sort_custom(func(a: Festival.Venue, b: Festival.Venue) -> bool: return hid.call(a) < hid.call(b))
	for k in mini(2 if Prefs.low else 3, hs.size()):
		if k > 0 and hid.call(hs[k]) > 1.0:
			break   # (behind a tower nobody would see it)
		var l: Array = []
		var a := Vector2(FIRE.x - AWAY, FIRE.y)
		l.append(FestActs.m(a.x, a.y, toward(a.x, a.y), "joss_feed", {"who": "own"}))
		var s := FIRE + Vector2(0.29, -0.31)
		l.append(FestActs.m(s.x, s.y, toward(s.x, s.y), "joss_stir", {"who": "own", "fem": 0 if k == 0 else -1}))
		if k == 0:
			l.append(FestActs.m(FIRE.x - 0.02, FIRE.y - AWAY, 0.05, "joss_feed", {"who": "kin", "seat": "stool"}))
		if k != 2:
			l.append(FestActs.m(PRAY.x, PRAY.y, 0.0, "joss_pray", {"who": "own"}))
			var w := Vector2(2.3, 2.72)
			var turn := toward(w.x, w.y)
			l.append(FestActs.m(w.x, w.y, turn, "joss_guard", {"who": "kin" if k == 0 else "own", "grp": "c", "own": true}))
			l.append(FestActs.m(w.x + cos(turn) * 0.19 + sin(turn) * 0.03, w.y - sin(turn) * 0.19 + cos(turn) * 0.03, turn, "joss_child", {"who": "kid", "grp": "c", "own": true}))
		if k != 1:
			l.append(FestActs.m(SEAT.x, SEAT.y, 0.55, "joss_fold", {"who": "own", "fem": 1}))
		if k == 0 and not Prefs.low:
			l.append(FestActs.m(-0.42, 3.55, FestActs.RIGHT * 0.95, "joss_regard", {"who": "guest", "own": true}))
		var things: Array = [[ModelsStage.mesh("ghost_table"), TABLE.x, TABLE.y, 0.0]]
		if k == 0:
			things.append([FestActs.stool(), FIRE.x - 0.02, FIRE.y - AWAY, 0.0])
		if k != 1:
			var q := Basis(Vector3.UP, 0.55)
			var pile := q * AnimsGhost.PILE
			var basket := q * AnimsGhost.BASKET
			things.append([thing("paper_piles"), SEAT.x + pile.x, SEAT.y + pile.z, 0.55])
			things.append([thing("ship_basket"), SEAT.x + basket.x, SEAT.y + basket.z, 0.0])
		var y := Yard.new()
		y.f = f
		y.v = hs[k]
		y.comms = ["cina"]
		y.marks = l
		y.things = things
		y.number = k
		list.append(y)
	return FestActs.many(list)
