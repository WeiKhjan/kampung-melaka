class_name Fx
extends Node3D
## Ambient life: cloud shadows, birds, butterflies, dawn mist, pollen, kitchen smoke, rain splashes, upgrade sparkle.
## Purely decorative: reads the sky and the building list, never writes to the game. Off in low quality.
## Nearly everything is animated in vertex shaders, so the per-frame script cost is a handful of uniform updates.

# the kitchens: where their smoke comes out, as a share of the building's width / (height) / depth, and how big it is
const SMOKE := {
	"rumah": [0.36, 0.72, 0.3, 0.8],
	"istana": [0.22, 0.6, 0.2, 1.1],
	"kedai": [0.4, 0.86, 0.22, 0.8],
	"pemburu": [0.6, 0.35, 0.8, 0.7],
	"warung": [0.6, 0.5, 0.45, 0.9],
	"gerai": [0.5, 0.45, 0.6, 0.7],
	"unggun": [0.5, 0.3, 0.5, 0.8],
	"rumah_panjang": [0.3, 0.8, 0.4, 0.9],
	"balai": [0.2, 0.6, 0.25, 0.9],
	"tukang": [0.6, 0.6, 0.4, 0.9],
	"lihing": [0.5, 0.5, 0.5, 0.8],
	"ikan_bakar": [0.08, 0.5, 1.22, 0.55],   # (it goes up behind the cooks as the camera sees them, never before their faces)
}
const SEAWARD := ["ikan_bakar"]   # their smoke is taken out over the water by the breeze off the land, away from cook and guests
const FLOCKS := 2
const BUTTERFLIES := 30
const SPLASHES := 90
const FLY_SPOTS := 420                  # places where a firefly may light up

const CROSSING := Terrain.N * 1.06      # half the length of a flock's flight

var rig: CamRig
var sky: DaySky
var game: Game
var low := false
var _scan := 0.0
var _flocks: Array[Node3D] = []
var _from: Array[Vector3] = []
var _to: Array[Vector3] = []
var _go: Array[float] = []             # progress of each crossing; below 0 = still away
var _wing: ShaderMaterial              # birds
var _flutter: ShaderMaterial           # butterflies
var _butterflies: MultiMeshInstance3D
var _flutter_at := PackedVector3Array()   # where each of them loops
var _splash: ShaderMaterial
var _rings: MultiMeshInstance3D
static var _mist: ShaderMaterial
static var _field: ArrayMesh            # the bank of mist that lies on a paddy
var _leaves: CPUParticles3D
var _dry_leaves: CPUParticles3D
var _banks: MeshInstance3D              # mist along this site's river and shore
var _shafts: MeshInstance3D
var _sunbeams: ShaderMaterial
var _site := -1
var _pollen: CPUParticles3D
var _cloud_at := Vector2(3.7, 1.2)
var _rng := RandomNumberGenerator.new()

static var _star_mat: StandardMaterial3D

func setup(rig_: CamRig, sky_: DaySky, game_: Game, terrain: Terrain) -> void:
	rig = rig_
	sky = sky_
	game = game_
	_rng.seed = 1511
	_make_birds()
	_make_butterflies(terrain)
	_sunbeams = ShaderMaterial.new()
	_sunbeams.shader = load("res://shaders/fx_sunbeams.gdshader")
	_sunbeams.set_shader_parameter("noise_tex", sky.cloud_noise)
	_shafts = MeshInstance3D.new()
	_shafts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shafts)
	_make_mist()
	_make_leaves()
	_place_flies(terrain)
	_make_pollen()
	_make_splashes()
	set_low(low)

func set_low(v: bool) -> void:
	low = v
	visible = not v
	if v:
		if _mist != null:
			_mist.set_shader_parameter("amount", 0.0)   # paddies are children of buildings
		if _pollen:
			_pollen.emitting = false
		if _leaves:
			_leaves.emitting = false
			_dry_leaves.emitting = false
		if sky:
			sky.post_mat.set_shader_parameter("cloud", 0.0)
			sky.show_clouds(_cloud_at, false)

func _process(dt: float) -> void:
	if sky == null:
		return
	_scan -= dt
	if _scan <= 0.0:
		_scan = 0.5
		_tend()
	_breathe()
	if low:
		return
	var day := 1.0 - sky.night
	var wet := sky.wet
	# cloud shadows: tell the post pass which patch of ground the screen shows
	_cloud_at -= Vector2(0.012, -0.005) * dt * (0.7 + sky.wind_power)
	var o := rig.ground_at(Vector2.ZERO)
	var s := rig.vp_size()
	var ex := rig.ground_at(Vector2(s.x, 0)) - o
	var ey := rig.ground_at(Vector2(0, s.y)) - o
	var pm := sky.post_mat
	pm.set_shader_parameter("gnd_o", Vector2(o.x, o.z))
	pm.set_shader_parameter("gnd_x", Vector2(ex.x, ex.z))
	pm.set_shader_parameter("gnd_y", Vector2(ey.x, ey.z))
	pm.set_shader_parameter("cloud_at", _cloud_at)
	sky.show_clouds(_cloud_at, true)   # (the same clouds, seen in the water)
	pm.set_shader_parameter("cloud", 0.0 if Eyes.on else smoothstep(0.35, 0.9, day) * (1.0 - sky.overcast) * (0.72 + sky.noon * 0.24) * (1.0 - 0.5 * sky.golden))   # (the light of a golden hour is short enough)
	var lit := _light()
	# The same warm rim catches the river banks and the gaps in the canopy.
	var mist_light := sky.env.fog_light_color.lerp(lit, 0.65).lightened(0.16 * day)
	_mist.set_shader_parameter("tint", Vector3(mist_light.r, mist_light.g, mist_light.b))
	var mist := maxf(sky.dawn * (0.61 - 0.33 * sky.rain_strength), wet * 0.21)
	mist = maxf(mist, float(Terrain.site().get("mist", 0.0)) * (0.8 + 0.12 * sin(sky.t * TAU * 3.0)) * (1.0 - 0.4 * sky.noon))   # (the highlands: at every hour, least at noon)
	mist = maxf(mist, 0.17 * sky.months.x * (1.0 - 0.45 * sky.noon))   # the wet months (Year): a little of it hangs about all day
	_mist.set_shader_parameter("amount", mist * lerpf(0.30, 0.82, smoothstep(3.0, 17.0, rig.zoom)))
	_banks.visible = mist > 0.004
	if Game._pool_material != null:   # what hangs in the air holds the light of the lamps (pool.gdshader)
		Game._pool_material.set_shader_parameter("damp", clampf(maxf(sky.rain_strength * 1.3, maxf(mist * 1.4, 0.12)), 0.0, 1.0))
	var light := (0.4 * sky.dawn + 0.2 * sky.gold * (1.0 - sky.dawn) + 0.18 * sky.noon) * (1.0 - sky.overcast)
	light *= smoothstep(0.3, 1.0, sky.sun.light_energy) * (1.0 - smoothstep(21.0, 38.0, rig.zoom))
	_shafts.visible = light > 0.005
	if _shafts.visible:
		_sunbeams.set_shader_parameter("to_sun", sky.sun.global_basis.z)
		_sunbeams.set_shader_parameter("light", Vector3(lit.r, lit.g, lit.b) * light)
	var c := rig.target
	# Skip the ground texture lookups when dry or too far away to see individual rings.
	var rings := roundi(SPLASHES * sky.rain_strength * (1.0 - smoothstep(16.0, 30.0, rig.zoom)))
	_rings.visible = rings > 0
	if _rings.visible:
		_rings.multimesh.visible_instance_count = rings
		_splash.set_shader_parameter("centre", Vector2(c.x, c.z))
		_splash.set_shader_parameter("reach", clampf(rig.zoom * 0.95, 3.5, 13.0))
	var fair := day > 0.6 and not sky.raining and wet < 0.3
	_flutter.set_shader_parameter("size", move_toward(float(_flutter.get_shader_parameter("size")), 1.0 if fair else 0.0, dt * 0.5))
	_pollen.emitting = fair
	_pollen.position = Vector3(c.x, 1.3, c.z)
	_leaves.emitting = day > 0.3
	_dry_leaves.emitting = day > 0.3 and sky.months.y > 0.4   # the dry months shed more (Year); those in the air drift down and are not followed
	_dry_leaves.position = _leaves.position
	_leaves.position = Vector3(c.x - 1.5, 2.6, c.z)
	_fly(dt, fair)
	_bat_flight(dt)

## The colour of the hour, as smoke and mist take it.
func _light() -> Color:
	var lit := sky.env.ambient_light_color.lerp(sky.sun.light_color, 0.62).lerp(Color.WHITE, 0.25)
	return lit * lerpf(1.0, 0.42, sky.night)

## All smoke and steam (Smoke): how much of it there is at this hour and in this weather, and the light it has. On Saver it
## goes on, thinner.
func _breathe() -> void:
	var m := Smoke.material()
	var much := DayLamps.SMOKE   # one kitchen after another, and hardly any by night (DayLamps)
	if game.day_life == null or not game.day_life.lamps.on:
		# hearths are lit for breakfast and supper, and smoulder in between
		much = lerpf(0.45, 0.9, DayLamps.meal(sky.t))
	m.set_shader_parameter("amount", much * (1.0 - sky.wet * 0.35) * (0.75 if low else 1.0))
	m.set_shader_parameter("tall", 1.0 + 0.4 * sky.dawn)   # (cool air: it stands taller)
	var lit := _light()
	var dim := maxf(0.95, 0.36 / maxf(lit.get_luminance(), 0.05))   # (never darker than smoke against a night sky: one still sees it rise)
	m.set_shader_parameter("tint", Vector3(lit.r, lit.g, lit.b) * dim)

## Looks after the buildings: gives new ones their smoke, and puts out the fires of those that stand idle.
func _tend() -> void:
	if _site != Terrain.site_id:   # a new kampung in another place: its own river, its own fireflies
		_make_mist()
		game.terrain.look.bind(_splash)
		_splash.set_shader_parameter("gorge_map", Gorge.mask(game.terrain))
		_place_flies(game.terrain)
		_place_butterflies(game.terrain)
	for b in game.blds:
		if b.node == null or not is_instance_valid(b.node):
			continue
		if not b.node.has_meta("fx"):
			if low and b.id == "sawah":   # (no mist on Saver)
				continue
			b.node.set_meta("fx", true)
			attach(b.id, b.mesh.mesh if b.mesh != null else null, b.node)
		_fire(b)

# why the fires of a workplace are out: nobody to tend them, nothing to cook or forge, nowhere to put more, shut, under water
const COLD := ["no_worker", "no_input", "store_full", "enough", "closed", "flood", "mend", "scorch"]

## A workplace with nothing to do lets its fire go out: stove mouths and embers turn to cold charcoal, flames and
## smoke are gone (MB.mat_cold over the fire surface of its mesh). It is lit again as soon as there is work.
func _fire(b: Game.Bld) -> void:
	if b.mesh == null or not is_instance_valid(b.mesh) or b.mesh.mesh == null:
		return
	var out := b.idle_reason in COLD
	for k in b.mesh.mesh.get_surface_count():   # looked at every time: an upgrade or a look inside brings another mesh
		var made := b.mesh.mesh.surface_get_material(k)
		var want: Material = null
		if out:
			want = MB.mat_cold if made == MB.mat_fire else (Flames.cold() if made == Flames.lit() else null)
		var has := b.mesh.get_surface_override_material(k)
		if has != want and (has == null or has == MB.mat_cold or has == Flames.cold()):
			b.mesh.set_surface_override_material(k, want)
	if b.node.has_meta("smoke"):
		var smoke: Variant = b.node.get_meta("smoke")
		if is_instance_valid(smoke):
			(smoke as Node3D).visible = not out

## Hangs the ambient effects of a building (all its smoke in one piece: Smoke) on its node, whose origin is the footprint corner.
static func attach(building_id: String, model: Mesh, node: Node3D) -> void:
	if building_id == "sawah" and _mist != null:
		var fog := MeshInstance3D.new()
		if _field == null:
			_field = _puffs(PackedVector3Array([Vector3(0.5, 0.3, 0.8), Vector3(1.7, 0.36, 0.5), Vector3(1.1, 0.32, 1.7), Vector3(2.4, 0.34, 2.1)]), PackedFloat32Array([0.8, 0.95, 1.05, 0.85]), _mist, AABB(Vector3(-1.5, -0.5, -1.5), Vector3(6, 2.5, 6)))
		fog.mesh = _field
		fog.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(fog)
	var smoke := Smoke.hang(node, model)
	if smoke != null:
		node.set_meta("smoke", smoke)

## A ring of little gold stars drifting up, for upgrades (Feel). `at` is relative to `node`.
static func sparkle(node: Node3D, at: Vector3, width: float) -> void:
	if Prefs.low:
		return
	var p := CPUParticles3D.new()
	p.amount = 22
	p.one_shot = true
	p.explosiveness = 0.7
	p.lifetime = 1.5
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = width * 0.62
	p.emission_ring_inner_radius = width * 0.45
	p.emission_ring_height = 0.2
	p.direction = Vector3.UP
	p.spread = 12.0
	p.gravity = Vector3(0, 0.4, 0)
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 1.7
	p.angular_velocity_min = -160.0
	p.angular_velocity_max = 160.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	var cv := Curve.new()
	cv.add_point(Vector2(0, 0))
	cv.add_point(Vector2(0.2, 1))
	cv.add_point(Vector2(1, 0))
	p.scale_amount_curve = cv
	p.mesh = _star()
	p.position = at + Vector3(0, 0.15, 0)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = true
	node.add_child(p)
	p.finished.connect(p.queue_free)

## The sparks of a blow, thrown the way it went (heavy: more of them, and farther).
static func hit(node: Node3D, at: Vector3, dir: Vector3, heavy: bool, col: Color) -> void:
	if Prefs.low or Agents.HEADLESS:
		return
	var p := CPUParticles3D.new()
	p.amount = 12 if heavy else 6
	p.one_shot = true
	p.explosiveness = 1.0
	p.lifetime = 0.34 if heavy else 0.26
	p.direction = dir.normalized()
	p.spread = 38.0
	p.gravity = Vector3(0, -3.2, 0)
	p.initial_velocity_min = 0.7
	p.initial_velocity_max = 2.1 if heavy else 1.5
	p.scale_amount_min = 0.3
	p.scale_amount_max = 0.75 if heavy else 0.55
	var cv := Curve.new()
	cv.add_point(Vector2(0, 1))
	cv.add_point(Vector2(1, 0))
	p.scale_amount_curve = cv
	p.mesh = _star()
	p.color = col
	p.position = at
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = true
	node.add_child(p)
	p.finished.connect(p.queue_free)

## A low puff of dust where something heavy comes down.
static func dust(node: Node3D, at: Vector3, n: int) -> void:
	if Prefs.low or Agents.HEADLESS:
		return
	if _dust_mesh == null:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.billboard_keep_scale = true
		m.vertex_color_use_as_albedo = true
		m.albedo_color = Color(0.74, 0.66, 0.52, 0.5)
		var q := SphereMesh.new()
		q.radius = 0.05
		q.height = 0.07
		q.radial_segments = 6
		q.rings = 3
		q.material = m
		_dust_mesh = q
	if n <= 0:
		return
	var p := CPUParticles3D.new()
	p.amount = n
	p.one_shot = true
	p.explosiveness = 0.9
	p.lifetime = 0.8
	p.direction = Vector3.UP
	p.spread = 80.0
	p.flatness = 0.7
	p.gravity = Vector3(0, 0.12, 0)
	p.initial_velocity_min = 0.25
	p.initial_velocity_max = 0.6
	p.damping_min = 1.2
	p.damping_max = 1.8
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.5
	var cv := Curve.new()
	cv.add_point(Vector2(0, 0.5))
	cv.add_point(Vector2(0.3, 1))
	cv.add_point(Vector2(1, 0))
	p.scale_amount_curve = cv
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 1))
	gr.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = gr
	p.mesh = _dust_mesh
	p.position = at
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = true
	node.add_child(p)
	p.finished.connect(p.queue_free)

static var _dust_mesh: SphereMesh

## tavern: what comes up at the roadside (see Agents._tipsy_stop). Small, quick, and gone.
static func sick(node: Node3D, at: Vector3, dir: Vector3) -> void:
	if Prefs.low or Agents.HEADLESS:
		return
	dust(node, at, 0)   # (makes the shared mesh)
	var p := CPUParticles3D.new()
	p.amount = 9
	p.one_shot = true
	p.explosiveness = 0.75
	p.lifetime = 0.45
	p.direction = dir.normalized()
	p.spread = 16.0
	p.gravity = Vector3(0, -3.0, 0)
	p.initial_velocity_min = 0.35
	p.initial_velocity_max = 0.75
	p.scale_amount_min = 0.25
	p.scale_amount_max = 0.5
	p.color = Color(0.86, 0.8, 0.45, 0.95)
	p.mesh = _dust_mesh
	p.position = at
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = true
	node.add_child(p)
	p.finished.connect(p.queue_free)

## Powder smoke: a white burst along `dir` that hangs and drifts (a musket: size 1; a ship's gun: 4), and the flash.
static func gunsmoke(node: Node3D, at: Vector3, dir: Vector3, size: float) -> void:
	if Prefs.low or Agents.HEADLESS:
		return
	dust(node, at, 0)   # (makes the shared mesh)
	var p := CPUParticles3D.new()
	p.amount = 10 if size < 2.0 else 22
	p.one_shot = true
	p.explosiveness = 0.92
	p.lifetime = 1.5 if size < 2.0 else 2.6
	p.direction = dir.normalized()
	p.spread = 20.0
	p.gravity = Vector3(0.12, 0.22, 0.0)
	p.damping_min = 1.6
	p.damping_max = 2.6
	p.initial_velocity_min = 0.5 * sqrt(size)
	p.initial_velocity_max = 1.7 * sqrt(size)
	p.scale_amount_min = 0.8 * size
	p.scale_amount_max = 1.9 * size
	var cv := Curve.new()
	cv.add_point(Vector2(0, 0.35))
	cv.add_point(Vector2(0.25, 1.0))
	cv.add_point(Vector2(1, 0.0))
	p.scale_amount_curve = cv
	p.color = Color(0.93, 0.92, 0.9, 0.8)
	p.mesh = _dust_mesh
	p.position = at
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = true
	node.add_child(p)
	p.finished.connect(p.queue_free)
	hit(node, at, dir, size >= 2.0, Color(1.0, 0.82, 0.4))

# ---------- shared meshes ----------

static func _star() -> ArrayMesh:
	if _star_mat == null:
		_star_mat = StandardMaterial3D.new()
		_star_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_star_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_star_mat.billboard_keep_scale = true
		_star_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_star_mat.albedo_color = Color(1.0, 0.86, 0.42)
	# four-pointed star
	var v := PackedVector3Array()
	for k in 8:
		var r0 := 0.09 if k % 2 == 0 else 0.022
		var r1 := 0.022 if k % 2 == 0 else 0.09
		v.append(Vector3.ZERO)
		v.append(Vector3(sin(TAU * k / 8.0) * r0, cos(TAU * k / 8.0) * r0, 0))
		v.append(Vector3(sin(TAU * (k + 1) / 8.0) * r1, cos(TAU * (k + 1) / 8.0) * r1, 0))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.surface_set_material(0, _star_mat)
	return m

## Quads for fx_smoke: all corners at the puff origin, spread out by the shader.
static func _puffs(at: PackedVector3Array, sizes: PackedFloat32Array, mat: Material, box: AABB) -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()
	for k in at.size():
		var i0 := v.size()
		for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			v.append(at[k])
			uv.append(c)
			uv2.append(Vector2(fposmod(k * 0.618, 1.0), sizes[k]))
		idx.append_array([i0, i0 + 1, i0 + 2, i0, i0 + 2, i0 + 3])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.surface_set_material(0, mat)
	m.custom_aabb = box
	return m

static func _swarm(mesh: Mesh, n: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = n
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	return mi

# ---------- the residents ----------

## A skein of white egrets and a pair of hornbills, each crossing the island now and then.
func _make_birds() -> void:
	_wing = ShaderMaterial.new()
	_wing.shader = load("res://shaders/fx_wing.gdshader")
	for f in FLOCKS:
		var egret := f == 0
		var mesh := Flight.mesh(Flight.Species.EGRET if egret else Flight.Species.HORNBILL, 0.4 if egret else 0.46, _wing)
		var n := 6 if egret else 2
		var mi := _swarm(mesh, n)
		for k in n:
			# V formation, the leader in front
			var rank := (k + 1) >> 1
			var side := -1.0 if k % 2 == 0 else 1.0
			var p := Vector3(side * rank * 0.75, _rng.randf_range(-0.12, 0.12), -rank * 0.7 + _rng.randf_range(-0.12, 0.12))
			mi.multimesh.set_instance_transform(k, Transform3D(Basis.IDENTITY, p))
			mi.multimesh.set_instance_color(k, Color.WHITE)
			mi.multimesh.set_instance_custom_data(k, Color(_rng.randf(), (0.63 if egret else 0.51) + k * 0.009, 0.0, 0.88))
		mi.custom_aabb = AABB(Vector3(-4, -1, -4), Vector3(8, 2, 8))
		mi.visible = false
		add_child(mi)
		_flocks.append(mi)
		_from.append(Vector3.ZERO)
		_to.append(Vector3.ZERO)
		_go.append(-6.0 - 22.0 * f)

func _fly(dt: float, fair: bool) -> void:
	for f in FLOCKS:
		if f == 1 and Later.of("small_life").live != null:   # the hornbills are SmallLife's there (on the Borneo places only, and with a name)
			_flocks[f].visible = false
			continue
		if _go[f] < 0.0:
			_go[f] += dt
			if _go[f] >= 0.0:
				if not fair:
					_go[f] = -8.0
					continue
				# from one side of the island to the other, passing near what the player is looking at
				var a := _rng.randf_range(0.0, TAU)
				var dir := Vector3(cos(a), 0, sin(a))
				var h := 5.2 + f * 0.8
				var lift := h / CamRig.DIR.y   # shift towards the camera so that they cross the middle of the screen
				var eye := CamRig.out(Vector3(lift, 0, lift))
				var mid := rig.target + Vector3(eye.x + _rng.randf_range(-2.5, 2.5), h, eye.z + _rng.randf_range(-2.5, 2.5))
				_from[f] = mid - dir * CROSSING
				_to[f] = mid + dir * CROSSING
				_go[f] = 0.0
				_flocks[f].visible = true
				_flocks[f].position = _from[f]
		else:
			_go[f] += dt / (CROSSING * 0.88)
			var k := _go[f]
			var p := _from[f].lerp(_to[f], k)
			# Fly a shallow S, keeping the bill tangent to the path.
			var dir := (_to[f] - _from[f]).normalized()
			var side := Vector3(dir.z, 0, -dir.x)
			var bend := k * TAU * 2.0
			var tangent := dir + side * (0.14 * cos(bend))
			_flocks[f].position = p + side * (CROSSING * 0.14 / TAU * sin(bend)) + Vector3.UP * sin(k * 14.0) * 0.35
			_flocks[f].rotation = Vector3(-0.045 * cos(k * 14.0), atan2(tangent.x, tangent.z), 0.13 * sin(bend))
			if k >= 1.0:
				_go[f] = -_rng.randf_range(25.0, 70.0)
				_flocks[f].visible = false

# ---------- the bats of Gua Niah ----------

const BATS := 60
const BAT_FLIGHT := 34.0   # seconds the ribbon of them takes to pass
var _bats: MultiMeshInstance3D
var _bat_t := -1.0         # how far this evening's flight has got (0..1); -1 before it, 2 after it

## At dusk the bats leave the Great Cave: a long wavering ribbon of them out of its mouth, over the meadow and away to sea.
## (Only at Gua Niah; not in the rain.)
func _bat_flight(dt: float) -> void:
	if Terrain.site_id != 5:
		if _bats != null:
			_bats.visible = false
		return
	if _bats == null:
		_bats = _swarm(Flight.mesh(Flight.Species.BAT, 0.17, _wing), BATS)
		for k in BATS:
			_bats.multimesh.set_instance_transform(k, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO))
			_bats.multimesh.set_instance_color(k, Color(0.52, 0.48, 0.56))
			_bats.multimesh.set_instance_custom_data(k, Color(_rng.randf(), 1.05 + 0.2 * _rng.randf(), 0.0, 0.1))   # quick beats, hardly a glide
		_bats.custom_aabb = AABB(Vector3(-20, 0, -5), Vector3(70, 20, 80))
		_bats.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_bats)
	var evening := sky.t > 0.44 and sky.t < 0.6
	if _bat_t < 0.0:
		if evening and not sky.raining:
			_bat_t = 0.0
	elif _bat_t >= 1.0:
		_bats.visible = false
		if not evening:
			_bat_t = -1.0
		return
	if _bat_t < 0.0:
		_bats.visible = false
		return
	_bat_t += dt / BAT_FLIGHT
	_bats.visible = true
	var m: Array = Terrain.MOUTHS[0]
	const K := Terrain.K
	var from := Vector3(m[0], float(m[2]) * 0.45, float(m[4]) - 1.6 * K)        # inside the mouth, under its arch
	var over := Vector3(float(m[0]) - 2.0 * K, float(m[2]) + 1.2, float(m[4]) + 9.0 * K)   # up over the meadow
	var away := Vector3(float(m[0]) - 20.0 * K, 9.5 * K, Terrain.N + 14.0)          # and out over the sea
	for k in BATS:
		var q := _bat_t * 1.6 - 0.6 * k / float(BATS)   # each sets off a little after the one before
		if q <= 0.0 or q >= 1.0:
			_bats.multimesh.set_instance_transform(k, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), from))
			continue
		var h := float(hash(k * 31 + 5) % 1000) / 1000.0
		var p := _bat_path(from, over, away, q, h)
		var ahead := _bat_path(from, over, away, q + 0.004, h) - p
		var grow := smoothstep(0.0, 0.04, q) * smoothstep(1.0, 0.93, q)
		_bats.multimesh.set_instance_transform(k, Transform3D(Basis.looking_at(-ahead.normalized(), Vector3.UP).scaled(Vector3.ONE * grow), p))

## Turn with the individual bat's weaving path, including its changes in height.
static func _bat_path(from: Vector3, over: Vector3, away: Vector3, q: float, h: float) -> Vector3:
	var sway := Vector3(sin(q * 23.0 + h * 40.0) * (0.3 + 1.1 * q), cos(q * 31.0 + h * 17.0) * (0.2 + 0.5 * q), sin(q * 17.0 + h * 9.0) * 0.5)
	return from.lerp(over, q).lerp(over.lerp(away, q), q) + sway * smoothstep(0.0, 0.12, q)

## Butterflies loop round patches of grass near the forest edge and the river.
func _make_butterflies(terrain: Terrain) -> void:
	_flutter = ShaderMaterial.new()
	_flutter.shader = load("res://shaders/fx_wing.gdshader")
	_flutter.set_shader_parameter("size", 0.0)
	_butterflies = _swarm(Flight.mesh(Flight.Species.BUTTERFLY, 0.11, _flutter), BUTTERFLIES)
	_butterflies.custom_aabb = AABB(Vector3.ZERO, Vector3(Terrain.N, 6, Terrain.N))
	_butterflies.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_butterflies)
	_place_butterflies(terrain)

## Again when the kampung is founded in another place: the grass is somewhere else there, and at another height.
func _place_butterflies(terrain: Terrain) -> void:
	var cols := [Color(1.0, 0.82, 0.25), Color(0.35, 0.62, 1.0), Color(1.0, 0.52, 0.2), Color(0.97, 0.95, 0.9), Color(0.95, 0.45, 0.65)]
	var mi := _butterflies
	_flutter_at.clear()
	var k := 0
	var guard := 0
	while k < BUTTERFLIES and guard < 1200:
		guard += 1
		var x := _rng.randf_range(4.0, Terrain.N - 2.0)
		var z := _rng.randf_range(6.0, Terrain.SEA_Z - 1.0)
		if terrain.tile(int(x), int(z)) != Terrain.GRASS and guard < 1000:
			continue
		var y := terrain.height(x, z) + _rng.randf_range(0.55, 1.0)
		mi.multimesh.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * _rng.randf_range(0.85, 1.25)), Vector3(x, y, z)))
		_flutter_at.append(Vector3(x, y, z))
		mi.multimesh.set_instance_color(k, cols[k % cols.size()])
		mi.multimesh.set_instance_custom_data(k, Color(_rng.randf(), _rng.randf_range(0.7, 1.0), _rng.randf_range(0.1, 0.22), 0.4))
		k += 1

## Place mist and shafts once per site. Both use the same batched quads as kitchen smoke.
func _make_mist() -> void:
	_site = Terrain.site_id
	if _banks != null:
		_banks.queue_free()
	if _mist == null:
		_mist = ShaderMaterial.new()
		_mist.shader = load("res://shaders/fx_smoke.gdshader")
	_mist.set_shader_parameter("noise_tex", sky.cloud_noise)
	_mist.set_shader_parameter("rise", 0.25)
	_mist.set_shader_parameter("speed", 0.035)
	_mist.set_shader_parameter("drift", 1.6)
	var at := PackedVector3Array()
	var sz := PackedFloat32Array()
	var openings := PackedVector3Array()
	var widths := PackedFloat32Array()
	# Sample the forest's edge, including the small groves out in the town.
	for z in range(3, int(Terrain.SEA_Z), 4):
		for x in range(3, Terrain.N - 2, 4):
			var edge := Terrain.forest(x, z)
			if edge < -2.0 or edge > 0.5:
				continue
			var foot := Vector3(x, maxf(0.0, game.terrain.height(x, z)), z)
			openings.append(foot)
			widths.append(_rng.randf_range(0.75, 1.4))
			at.append(foot + Vector3.UP * _rng.randf_range(0.48, 1.05))
			sz.append(_rng.randf_range(1.3, 1.85))
	var bounds := AABB(Vector3(-6, -1, -6), Vector3(Terrain.N + 12, 12, Terrain.N + 12))
	if Gorge.on:
		bounds = bounds.expand(Vector3(0, -8, 0))
	_shafts.mesh = _puffs(openings, widths, _sunbeams, bounds)
	for pool: Array in Terrain.site()["pools"]:
		for k in 4:
			var offset := Vector2.from_angle(k * TAU / 4.0) * float(pool[2]) * 0.68
			at.append(Vector3(pool[0] + offset.x, 0.42, pool[1] + offset.y))
			sz.append(_rng.randf_range(1.0, 1.5))
	if Terrain.site().has("river"):
		var z0 := maxf(float(Terrain.site()["z0"]) + 0.6, 5.0)
		var n := int((Terrain.SEA_Z - z0) / 1.05)
		for k in n:
			var z := z0 + k * 1.05
			var x := Terrain.river_x(z)
			at.append(Vector3(x + _rng.randf_range(-0.8, 0.8), 0.35, z))
			sz.append(_rng.randf_range(0.8, 1.4))
	if Gorge.on:   # cloud lying in the deep valleys, below the villages
		for e: Vector3 in Gorge.along(1.5):
			at.append(e + Vector3(_rng.randf_range(-0.8, 0.8), -_rng.randf_range(1.3, 3.0), _rng.randf_range(-0.8, 0.8)))
			sz.append(_rng.randf_range(1.5, 2.3))
	elif Terrain.site().has("mist"):   # banks of it round the feet of the hills and in the folds between them; the tops stand clear
		for z in range(2, int(Terrain.SEA_Z), 3):
			for x in range(2, Terrain.N - 1, 3):
				var px := x + _rng.randf_range(-1.2, 1.2)
				var pz := z + _rng.randf_range(-1.2, 1.2)
				var h := maxf(0.0, game.terrain.height(px, pz))
				var over := 0.0                     # how high the hills about it rise over it
				for way: Vector2 in [Vector2(3, 0), Vector2(-3, 0), Vector2(0, 3), Vector2(0, -3)]:
					over = maxf(over, game.terrain.height(px + way.x, pz + way.y) - h)
				if _rng.randf() > (0.95 if over > 0.9 else 0.14):
					continue
				at.append(Vector3(px, h + _rng.randf_range(0.3, 0.8), pz))
				sz.append(_rng.randf_range(1.5, 2.5))
	for k in int(Terrain.N / 4.0) * 3:   # and beyond the edge of the land, where it is thickest
		var along := (k % int(Terrain.N / 4.0)) * 4.0 + _rng.randf_range(0.0, 4.0)
		var off := _rng.randf_range(0.5, 5.0)
		@warning_ignore("integer_division")
		var side := k / int(Terrain.N / 4.0)
		var p: Vector3 = [Vector3(-off, 0, along), Vector3(along, 0, -off), Vector3(Terrain.N + off, 0, along)][side]
		p.y = maxf(0.0, game.terrain.height(clampf(p.x, 0.5, Terrain.N - 0.5), clampf(p.z, 0.5, Terrain.N - 0.5))) * 0.8 + 0.6
		at.append(p)
		sz.append(_rng.randf_range(2.0, 3.0))
	for k in int(Terrain.N / 2.25):   # and along the shore
		at.append(Vector3(1.5 + k * 2.2, 0.3, Terrain.SEA_Z + _rng.randf_range(-0.4, 1.6)))
		sz.append(_rng.randf_range(0.9, 1.6))
	var mi := MeshInstance3D.new()
	mi.mesh = _puffs(at, sz, _mist, bounds)
	_banks = mi
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

## Motes of pollen catching the sun, only around where the camera looks.
func _make_pollen() -> void:
	_pollen = CPUParticles3D.new()
	_pollen.amount = 36
	_pollen.lifetime = 7.0
	_pollen.preprocess = 5.0
	_pollen.emitting = false
	_pollen.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_pollen.emission_box_extents = Vector3(9, 1.0, 9)
	_pollen.direction = Vector3(1, 0.25, -0.5)
	_pollen.spread = 50.0
	_pollen.gravity = Vector3.ZERO
	_pollen.initial_velocity_min = 0.08
	_pollen.initial_velocity_max = 0.3
	_pollen.scale_amount_min = 0.5
	_pollen.scale_amount_max = 1.2
	var q := QuadMesh.new()
	q.size = Vector2(0.05, 0.05)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(1.0, 0.95, 0.72, 0.6)
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 16
	tex.height = 16
	m.albedo_texture = tex
	q.material = m
	_pollen.mesh = q
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 0))
	gr.add_point(0.3, Color.WHITE)
	gr.add_point(0.6, Color(1, 1, 1, 0.5))
	gr.set_color(gr.get_point_count() - 1, Color(1, 1, 1, 0))
	_pollen.color_ramp = gr
	_pollen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_pollen)

## Leaves and petals coming down on the breeze, a handful at a time, only around where the camera looks.
func _make_leaves() -> void:
	_leaves = CPUParticles3D.new()
	_leaves.amount = 16
	_leaves.lifetime = 9.0
	_leaves.preprocess = 6.0
	_leaves.emitting = false
	_leaves.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_leaves.emission_box_extents = Vector3(9, 1.2, 9)
	_leaves.direction = Vector3(1, -0.55, -0.35)
	_leaves.spread = 22.0
	_leaves.gravity = Vector3(0, -0.02, 0)
	_leaves.initial_velocity_min = 0.25
	_leaves.initial_velocity_max = 0.5
	_leaves.angular_velocity_min = -90.0
	_leaves.angular_velocity_max = 90.0
	_leaves.scale_amount_min = 0.7
	_leaves.scale_amount_max = 1.3
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-0.055, 0, 0), Vector3(0, 0.022, 0), Vector3(0.055, 0, 0), Vector3(-0.055, 0, 0), Vector3(0.055, 0, 0), Vector3(0, -0.022, 0)])
	arr[Mesh.ARRAY_COLOR] = PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color(0.75, 0.75, 0.75), Color(0.75, 0.75, 0.75), Color(0.75, 0.75, 0.75)])
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	am.surface_set_material(0, m)
	_leaves.mesh = am
	var g := Gradient.new()
	g.set_color(0, Color(0.62, 0.6, 0.2))
	g.add_point(0.35, Color(0.78, 0.55, 0.2))
	g.add_point(0.6, Color(0.42, 0.52, 0.2))
	g.add_point(0.8, Color(0.93, 0.66, 0.7))
	g.set_color(g.get_point_count() - 1, Color(0.96, 0.9, 0.8))
	_leaves.color_initial_ramp = g
	_leaves.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_leaves)
	# as many again, and half as many more, for the dry months
	_dry_leaves = _leaves.duplicate() as CPUParticles3D
	_dry_leaves.amount = 24
	_dry_leaves.preprocess = 0.0
	add_child(_dry_leaves)

## Fireflies keep to the water's edge and the skirts of the forest.
func _place_flies(terrain: Terrain) -> void:
	var at := PackedVector3Array()
	var guard := 0
	while at.size() < FLY_SPOTS and guard < 20000:
		guard += 1
		var x := _rng.randf_range(1.0, Terrain.N - 1.0)
		var z := _rng.randf_range(2.0, Terrain.SEA_Z + 0.5)
		var wd := Terrain.water_dist(x, z)
		var fd := Terrain.forest(x, z)
		if (absf(wd) < 0.8 and z < Terrain.SEA_Z - 1.0) or absf(fd) < 1.2 or (wd > 0.0 and _rng.randf() < 0.03):
			at.append(Vector3(x, maxf(terrain.height(x, z), 0.0) + _rng.randf_range(0.2, 1.1), z))
	sky.flies.position = Vector3.ZERO
	sky.flies.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	sky.flies.emission_points = at

## Rings on the ground where the rain lands.
func _make_splashes() -> void:
	_splash = ShaderMaterial.new()
	_splash.shader = load("res://shaders/fx_splash.gdshader")
	game.terrain.look.bind(_splash)
	_splash.set_shader_parameter("gorge_map", Gorge.mask(game.terrain))
	var q := PlaneMesh.new()
	q.size = Vector2.ONE
	q.material = _splash
	_rings = _swarm(q, SPLASHES)
	_rings.custom_aabb = AABB(Vector3.ZERO, Vector3(Terrain.N, 1, Terrain.N))
	_rings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rings.visible = false
	add_child(_rings)
