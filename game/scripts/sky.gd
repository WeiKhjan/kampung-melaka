class_name DaySky
extends Node3D
## Day and night, weather and the post-processing layer.

signal thunder(pan: float, gain: float)

const DAY_LEN := D.DAY_LEN   # seconds for a full day (12 minutes at normal speed)
const LAYER := 1 << 19   # the backdrop's own: it hangs on the player's camera, and another one must not see it (AlbumEye)
const NIGHT_CALM := 0.5  # how fast a dry spell runs out after dark, against...
const DAY_RAIN := 1.15   # ...by day
const DRYING := 130.0    # seconds of sun until all is dry again after a good shower
const DRIZZLE := 0.24
const SHOWER := 0.65
const STORM := 1.0
var t := 0.36            # 0 dawn, 0.25 noon, 0.5 dusk, 0.75 midnight
var night := 0.0         # 0..1, drives lamps and windows
var raining := false     # the crop bonus, umbrellas and shelter follow the same shower
var rain_strength := 0.0
var overcast := 0.0
var wind_power := 0.3   # seasonal wind plus gusts, shared by foliage, rain and cloud shadows
var _peak := SHOWER
var _weather_rng := Luck.dice()
var _gust_time := 0.0
var _lightning_in := 0.0
var _flash := 0.0
var _thunder_in := 0.0
var _pan := 0.0
var _distance := 0.0
var rain_left := 0.0
var next_rain := 150.0
var rain_gap := 1.0   # the season: how long the dry spells are, times the usual (Story.RAIN_GAP: the north-east monsoon is wet)
var wind := 0.3       # the season: how hard the wind blows on a dry day (Story.WIND)
var months := Vector2.ZERO   # the year's look (Year): x 0..1 the wet months, y 0..1 the dry ones; (0, 0) = as it always was
var sun: DirectionalLight3D
var env: Environment
var post_mat: ShaderMaterial
var post_layer: CanvasLayer
var rain: MultiMeshInstance3D
var _rain_mat: ShaderMaterial
var _fall_phase := 0.0
var flies: CPUParticles3D
var cam: Camera3D
var lamps := false       # any lamplight at all: the pools of it on the ground are drawn only then
var speed := 1.0
var heavy := false       # the long rain of a storm (Hazard): a darker sky
var soaked := 0.0        # 0..1, what the earth, the thatch and the timber have drunk: as `wet`, but it dries over minutes, faster in the sun (show only)
var wet := 0.0           # 0..1, soaked surfaces: rises in rain, dries slowly afterwards

# time, sun colour, sun energy, ambient colour, ambient energy, background, night
# Ambient is the colour of every shadow: cool by day, violet at the ends of the day, deep blue at night.
# (the sun and moon hand over at 0.0 and 0.6: both are faded out there, see apply)
const KEYS := [
	[0.00, Color(1.0, 0.72, 0.5), 1.05, Color(0.7, 0.68, 0.92), 1.0, Color(0.68, 0.55, 0.55), 0.4],
	[0.05, Color(1.0, 0.82, 0.58), 1.75, Color(0.64, 0.69, 0.93), 0.98, Color(0.85, 0.79, 0.72), 0.06],
	[0.13, Color(1.0, 0.86, 0.62), 1.5, Color(0.62, 0.71, 0.93), 0.92, Color(0.68, 0.74, 0.72), 0.0],
	[0.25, Color(1.0, 0.91, 0.75), 1.34, Color(0.62, 0.74, 0.92), 0.98, Color(0.46, 0.6, 0.62), 0.0],
	[0.36, Color(1.0, 0.86, 0.63), 1.38, Color(0.62, 0.71, 0.92), 0.92, Color(0.54, 0.64, 0.64), 0.0],
	[0.44, Color(1.0, 0.79, 0.53), 1.4, Color(0.61, 0.66, 0.94), 0.8, Color(0.75, 0.67, 0.59), 0.08],
	[0.50, Color(1.0, 0.71, 0.48), 1.24, Color(0.56, 0.6, 0.96), 0.86, Color(0.61, 0.48, 0.52), 0.34],
	[0.55, Color(1.0, 0.6, 0.5), 0.85, Color(0.52, 0.54, 0.95), 0.84, Color(0.37, 0.26, 0.38), 0.66],
	[0.60, Color(0.8, 0.55, 0.72), 0.5, Color(0.47, 0.51, 0.94), 0.92, Color(0.17, 0.15, 0.31), 0.9],
	[0.68, Color(0.56, 0.72, 1.0), 0.78, Color(0.4, 0.53, 0.95), 0.98, Color(0.07, 0.11, 0.22), 1.0],
	[0.92, Color(0.56, 0.72, 1.0), 0.78, Color(0.4, 0.53, 0.95), 0.98, Color(0.07, 0.11, 0.22), 1.0],
	[1.00, Color(1.0, 0.72, 0.5), 1.05, Color(0.7, 0.68, 0.92), 1.0, Color(0.68, 0.55, 0.55), 0.4],
]

const SUN_LOW := 22.0        # height of the sun at sunrise and sunset, degrees (lower, and the shadows of the far trees cover the village)
const SUN_HIGH := 63.0       # short shadows under the midday sun
# The haze on the far side of the view. Up to the middle of the picture there is none, and at its upper edge a quarter of these
# (in rain half): the colours of the day stay fresh. What is thick is not this but the banks that drift over the low places (Fx).
const HAZE_DAY := 0.11       # at noon a little less still
const HAZE_DAWN := 0.30       # ... around sunrise
const HAZE_DUSK := 0.20      # ... around sunset
const HAZE_NIGHT := 0.16
const HAZE_RAIN := 0.34
const HAZE_FAR := 1.7        # all of it is there so far beyond the middle of the picture, in halves of its height
const HAZE_CURVE := 3.0      # how long it keeps away from the middle...
const HAZE_CURVE_RAIN := 1.7 # ...and in rain
const RAIN_DROPS := 1000     # a third of that in the Saver setting
const FIREFLIES := 150
const BLUR_CLOSE := 2.1      # tilt-shift when watching one villager
const BLUR_MAP := 1.35       # ... at the default zoom; it fades out by the whole-island view

var _low := -1

var backdrop: MeshInstance3D
var cloud_noise: ImageTexture
static var noise: ImageTexture        # the same, for what has no sky at hand (Smoke)
var _back_mat: ShaderMaterial
var through                  # (EyeSky) light and air for the picture out of somebody's own eyes
var dawn := 0.0              # 0..1 how much this is the misty hour after sunrise (Fx reads it)
var gold := 0.0              # 0..1 low golden sun, morning or evening
var noon := 0.0              # clear light at the top of the sun's arc
var golden := 0.0            # 0..1 the golden hour as one sees it: `gold` under an open sky (none of it in rain, nor while sun and moon change places)
var cloud_light := Color(1.12, 1.16, 1.2)   # the clouds at this hour, as water and glaze show them
var sky_clouds := Vector4.ZERO              # (show_clouds)
var sun_path := Vector4.ZERO                # (_lay_path)

const SUN_MORNING := Color(1.0, 0.83, 0.58)    # pale gold...
const SUN_EVENING := Color(1.0, 0.66, 0.34)    # ...and amber
const PATH_MORNING := Color(1.5, 1.08, 0.6)     # the light it throws on the water (linear)
const PATH_EVENING := Color(1.6, 0.86, 0.3)
const CLOUD_MORNING := Color(1.0, 0.80, 0.68)
const CLOUD_EVENING := Color(1.1, 0.62, 0.48)  # (amber first...
const CLOUD_LATE := Color(1.05, 0.44, 0.52)    # ...then rose)

func setup(camera: Camera3D) -> void:
	cam = camera
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 140.0
	sun.directional_shadow_fade_start = 1.0   # the range is fitted to the view in _fit_shadows
	sun.shadow_bias = 0.05
	sun.shadow_normal_bias = 1.6
	sun.shadow_blur = 1.25
	for q: String in OS.get_cmdline_user_args():   # review: --shadowmap=2048 is what phones get (project setting size.mobile)
		if q.begins_with("--shadowmap="):
			RenderingServer.directional_shadow_atlas_set_size(int(q.get_slice("=", 1)), true)
		elif q.begins_with("--nbias="):
			sun.shadow_normal_bias = float(q.get_slice("=", 1))
		elif q.begins_with("--sbias="):
			sun.shadow_bias = float(q.get_slice("=", 1))
	add_child(sun)
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 3.0
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.adjustment_enabled = true
	# air: haze that thickens away from the viewer, and a low layer that hugs the ground and hides the foot of the slab
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_sun_scatter = EyeSky.LEAST
	env.fog_depth_begin = 88.0       # the point the camera looks at is 90 away
	env.fog_depth_end = 112.0
	env.fog_depth_curve = HAZE_CURVE
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	# post layer under the UI
	var layer := CanvasLayer.new()
	post_layer = layer
	layer.layer = 0
	var cr := ColorRect.new()
	cr.set_anchors_preset(Control.PRESET_FULL_RECT)
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	post_mat = ShaderMaterial.new()
	post_mat.shader = load("res://shaders/post.gdshader")
	post_mat.set_shader_parameter("map_size", float(Terrain.N))
	cr.material = post_mat
	layer.add_child(cr)
	add_child(layer)
	_make_backdrop()
	through = Later.of("eye_sky").new(self)
	_make_rain()
	_make_flies()
	# Pin a weather state for review renders. Keep the simulation's random stream independent.
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--seed="):
			_weather_rng.seed = int(arg.get_slice("=", 1))
		elif arg in ["--drizzle", "--rain", "--storm"]:
			_peak = {"--drizzle": DRIZZLE, "--rain": SHOWER, "--storm": STORM}[arg]
			raining = true
			rain_left = 1.0e9
			rain_strength = _peak
			overcast = sqrt(_peak)
	if not raining:
		_choose_shower()
	else:
		wet = minf(1.0, rain_strength * 1.6)
		soaked = wet
	_lightning_in = _weather_rng.randf_range(1.5, 3.5)
	apply(0.0)

## The orthographic camera sits 90 units away, so a default shadow range wastes most of the shadow map on empty air.
## Clip the view to the slab that holds the island at this zoom: shadows come out several times sharper.
func _fit_shadows() -> void:
	var half := minf(snappedf(cam.size * 0.66, 2.0) + 12.0, Terrain.N * 1.2 + 12.0)   # no deeper than the island itself
	cam.near = 90.0 - half
	if CamRig.reach > half:   # (the view is turned round, and a hill stands before it: it must not be cut open)
		cam.near = 90.0 - minf(ceilf(CamRig.reach / 4.0) * 4.0, 84.0)
	cam.far = 90.0 + half       # with an orthographic camera the shadow range follows the clip planes
	if CamRig.depth > half:     # (and from up there one sees farther)
		cam.far = 90.0 + ceilf(CamRig.depth / 4.0) * 4.0
	sun.directional_shadow_max_distance = cam.far
	var vs := cam.get_viewport().get_visible_rect().size
	backdrop.position = Vector3(0, 0, -(cam.far - 0.5))
	backdrop.scale = Vector3(cam.size * vs.x / maxf(1.0, vs.y), cam.size, 1.0) * 1.02
	_back_mat.set_shader_parameter("span", cam.size)
	_back_mat.set_shader_parameter("veil", CamRig.turnedness())
	_back_mat.set_shader_parameter("shift", Vector2(cam.global_position.dot(CamRig.out(Vector3(1, 0, -1))), 0.0) * 0.004)

func _make_backdrop() -> void:
	_back_mat = ShaderMaterial.new()
	_back_mat.shader = load("res://shaders/backdrop.gdshader")
	_back_mat.render_priority = -10
	var fn := FastNoiseLite.new()
	fn.seed = 3
	fn.frequency = 0.03
	fn.fractal_octaves = 3
	var im := fn.get_seamless_image(128, 128)
	im.generate_mipmaps()
	cloud_noise = ImageTexture.create_from_image(im)
	noise = cloud_noise
	if Smoke.mat != null:
		Smoke.mat.set_shader_parameter("noise_tex", noise)
	_back_mat.set_shader_parameter("noise_tex", cloud_noise)
	var q := QuadMesh.new()
	q.material = _back_mat
	backdrop = MeshInstance3D.new()
	backdrop.mesh = q
	backdrop.layers = LAYER
	backdrop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cam.add_child(backdrop)

func _make_rain() -> void:
	_rain_mat = ShaderMaterial.new()
	_rain_mat.shader = load("res://shaders/fx_rain.gdshader")
	_rain_mat.render_priority = 2
	var drop := QuadMesh.new()
	drop.material = _rain_mat
	rain = MultiMeshInstance3D.new()
	rain.multimesh = MultiMesh.new()
	rain.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	rain.multimesh.mesh = drop
	rain.multimesh.instance_count = RAIN_DROPS
	rain.custom_aabb = AABB(Vector3.ZERO, Vector3(Terrain.N, 9, Terrain.N))
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rain.layers = LAYER   # (it falls where the player looks)
	add_child(rain)

func _draw_rain(dt: float, zoom: float) -> void:
	rain.visible = rain_strength > 0.005
	if not rain.visible:
		return
	var budget := RAIN_DROPS * (0.33 if Prefs.low else 1.0)
	rain.multimesh.visible_instance_count = roundi(budget * sqrt(rain_strength))
	var span := minf(Terrain.N, 10.0 + zoom * 1.6)
	var forward := -cam.global_transform.basis.z
	var middle := cam.global_position + forward * ((cam.global_position.y - 3.5) / -forward.y)
	var margin := Vector2.ONE * (span * 0.5)
	var centre := Vector2(middle.x, middle.z).clamp(margin, Vector2.ONE * Terrain.N - margin)
	# Integrate speed so a change in intensity doesn't teleport every drop.
	_fall_phase = fposmod(_fall_phase + dt * lerpf(0.75, 2.0, rain_strength), 512.0)
	_rain_mat.set_shader_parameter("centre", centre)
	_rain_mat.set_shader_parameter("span", span)
	_rain_mat.set_shader_parameter("phase", _fall_phase)
	_rain_mat.set_shader_parameter("zoom", zoom)
	_rain_mat.set_shader_parameter("flash", _flash)

func _choose_shower() -> void:
	var chance := _weather_rng.randf()
	if chance < 0.35:
		_peak = DRIZZLE
	elif chance < 0.75:
		_peak = SHOWER
	else:
		_peak = STORM

func _advance_weather(dt: float) -> void:
	if raining:
		rain_left -= dt
		if rain_left <= 0.0:
			raining = false
			heavy = false
			next_rain = _weather_rng.randf_range(180.0, 420.0) * rain_gap
			_choose_shower()
	else:
		# Nights are mostly still (the lights lie on the river then): a dry spell runs out half as fast after dark,
		# and a little faster by day so that the fields get nearly the rain they did.
		next_rain -= dt * (NIGHT_CALM if night > 0.6 else DAY_RAIN)
		if next_rain <= 0.0:
			raining = true
			rain_left = _weather_rng.randf_range(35.0, 70.0)
			_lightning_in = _weather_rng.randf_range(1.5, 3.5)
	# Cloud builds before the first drops. A squall trails off into drizzle, leaving wet roads.
	var peak := STORM if heavy else _peak
	var cloud_target := sqrt(peak) if raining or next_rain < 14.0 else 0.0
	overcast = move_toward(overcast, cloud_target, dt / 13.0)
	var target := peak * smoothstep(0.0, 10.0, rain_left) if raining else 0.0
	rain_strength = move_toward(rain_strength, target, dt * maxf(peak, rain_strength) / 7.0)
	var saturation := minf(1.0, rain_strength * 1.6)
	wet = move_toward(wet, saturation, dt / (10.0 if saturation > wet else 40.0))
	soaked = maxf(wet, move_toward(soaked, 0.0, dt / (DRYING * lerpf(1.0, 1.8, maxf(night, overcast)))))
	_gust_time = fposmod(_gust_time + dt, TAU * 10.0)
	var gust := 0.17 * sin(_gust_time * 0.8) + 0.09 * sin(_gust_time * 2.1)
	wind_power = wind + overcast * 0.12 + rain_strength * (0.68 + gust)
	_advance_thunder(dt / maxf(Engine.time_scale, 0.01))

## A single pulse of sheet lightning, followed by a softer, later rumble for distant strikes.
## Keep the delay and spacing in real seconds even at triple game speed.
func _advance_thunder(dt: float) -> void:
	_flash = move_toward(_flash, 0.0, dt * 1.65)
	if _thunder_in > 0.0:
		_thunder_in -= dt
		if _thunder_in <= 0.0:
			thunder.emit(_pan, lerpf(0.82, 0.4, _distance))
	if heavy or rain_strength < 0.8:   # Hazard times its own distant lightning and roof strikes
		return
	_lightning_in -= dt
	if _lightning_in <= 0.0:
		distant_bolt(_weather_rng.randf())
		_lightning_in = _weather_rng.randf_range(11.0, 21.0)

func distant_bolt(distance: float) -> void:
	if _thunder_in > 0.0 or _flash > 0.0:
		return
	_distance = distance
	_pan = _weather_rng.randf_range(-0.7, 0.7)
	_flash = lerpf(1.0, 0.48, distance)
	_thunder_in = lerpf(1.0, 3.8, distance)

## A roof strike has its own immediate, positional thunder in Hazard.
func bolt(power := 1.0) -> void:
	_flash = power
	_pan = 0.0
	_thunder_in = 0.0

func _make_flies() -> void:
	flies = CPUParticles3D.new()
	flies.amount = FIREFLIES
	flies.lifetime = 5.0
	flies.emitting = false
	flies.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	flies.emission_box_extents = Vector3(Terrain.N * 0.44, 0.5, Terrain.N * 0.44)
	flies.position = Vector3(Terrain.N * 0.5, 0.7, Terrain.N * 0.5)   # Fx gives them their real places
	flies.direction = Vector3(1, 0.2, 0)
	flies.spread = 180.0
	flies.gravity = Vector3.ZERO
	flies.initial_velocity_min = 0.1
	flies.initial_velocity_max = 0.35
	var m := QuadMesh.new()
	m.size = Vector2(0.13, 0.13)   # (a spark in a faint halo: with a broad bright heart one before somebody's chest looked like a brooch that shone)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_color = Color(1.5, 2.1, 0.55)
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.disable_fog = true
	var tg := Gradient.new()
	tg.set_color(0, Color(1, 1, 1, 1))
	tg.add_point(0.07, Color(1, 1, 1, 0.9))
	tg.add_point(0.18, Color(1, 1, 1, 0.16))
	tg.set_color(tg.get_point_count() - 1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = tg
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 32
	tex.height = 32
	sm.albedo_texture = tex
	sm.vertex_color_use_as_albedo = true
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material = sm
	flies.mesh = m
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 0))
	gr.add_point(0.2, Color(1, 1, 1, 1))
	gr.add_point(0.5, Color(1, 1, 1, 0.15))
	gr.add_point(0.75, Color(1, 1, 1, 1))
	gr.set_color(gr.get_point_count() - 1, Color(1, 1, 1, 0))
	flies.color_ramp = gr
	flies.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flies)

## How high the sun stands at that hour of the day, in degrees: quickly up in the morning, and the whole golden hour long down by
## the land's edge, so that the shadows are long then. It knows the hour alone: no cloud and no rain moves a shadow.
static func sun_height(hour: float) -> float:
	return lerpf(SUN_LOW, SUN_HIGH, smoothstep(0.02, 0.24, hour) * (1.0 - smoothstep(0.29, 0.52, hour)))

## Where the low sun's path lies on the water (sun_streak in water_look.gdshaderinc). This view has no one point it looks from, so every
## spot of the water mirrors the same piece of the sky, and the sun would be on all of it or on none. The path is laid as an eye would see
## it that stands before the picture: toward the sun, the farther aside the more the sun stands aside, and none with the sun behind it.
func _lay_path(key: Vector3) -> void:
	sun_path = Vector4.ZERO
	if cam != null:
		var back := cam.global_basis.z
		var aside := Vector2(-back.x, -back.z).angle_to(Vector2(key.x, key.z))   # (0: the sun stands straight ahead)
		var much := golden * (1.0 - smoothstep(1.3, 1.62, absf(aside)))   # (nothing of it once the sun stands behind)
		var c := PATH_MORNING if t < 0.25 else PATH_EVENING
		sun_path = Vector4(c.r * much, c.g * much, c.b * much, clampf(aside * 0.45, -0.72, 0.72))
	RenderingServer.global_shader_parameter_set("sun_path", sun_path)

## The clouds that water and glaze show (sky_seen.gdshaderinc), drifted so far (Fx).
func show_clouds(at: Vector2, on: bool) -> void:
	var much := lerpf(1.0, 0.15, night * (1.0 - golden)) * lerpf(1.0, 0.6, overcast) if on else 0.0
	sky_clouds = Vector4(at.x, at.y, lerpf(0.54, 1.0, overcast), much)
	RenderingServer.global_shader_parameter_set("sky_clouds", sky_clouds)

func is_night() -> bool:
	return night > 0.6

func apply(dt: float) -> void:
	t = fposmod(t + dt * speed / DAY_LEN, 1.0)
	_advance_weather(dt)
	var a: Array = KEYS[0]
	var b: Array = KEYS[1]
	for k in KEYS.size() - 1:
		if t >= (KEYS[k][0] as float) and t <= (KEYS[k + 1][0] as float):
			a = KEYS[k]
			b = KEYS[k + 1]
			break
	var f := inverse_lerp(a[0], b[0], t) as float
	f = f * f * (3.0 - 2.0 * f)
	night = lerpf(a[6], b[6], f)
	var gloom := overcast
	var squall := smoothstep(0.62, 1.0, rain_strength)
	noon = (1.0 - smoothstep(0.025, 0.15, absf(t - 0.27))) * (1.0 - gloom)
	# Haze diffuses the high sun. Keep detail in limewash and pale straw at midday.
	var dim := lerpf(1.0, 0.18, gloom) - 0.045 * noon
	sun.light_color = (a[1] as Color).lerp(b[1], f).lerp(Color(0.79, 0.86, 1.0), gloom * 0.75)
	# fade the light out while sun and moon swap sides, so shadows never jump
	var swap := smoothstep(0.0, 0.03, minf(absf(t - 0.6), minf(t, 1.0 - t)))
	sun.light_energy = lerpf(a[2], b[2], f) * dim * lerpf(0.12, 1.0, swap) + _flash * 0.7
	env.ambient_light_color = (a[3] as Color).lerp(b[3], f)
	env.ambient_light_energy = lerpf(a[4], b[4], f) * lerpf(1.18, 1.0, swap) * (1.0 + 0.46 * gloom - 0.38 * squall + 0.42 * gloom * night) + 0.55 * _flash   # (rain at night has no moon: the clouds give a little back)
	env.ambient_light_color = env.ambient_light_color.lerp(Color(0.65, 0.73, 0.81), gloom * 0.72 * (1.0 - night))
	env.ambient_light_color = env.ambient_light_color.lerp(Color(0.76, 0.85, 1.0), _flash * 0.55)
	# the hour's air: one colour shared by the haze, the backdrop and the mist
	dawn = 1.0 - smoothstep(0.03, 0.13, minf(absf(t - 0.03), absf(t - 1.03)))
	env.ambient_light_energy *= 1.0 + 0.2 * dawn * (1.0 - gloom)   # (it was the grey veil that lit the shadows of the morning; now the air itself does)
	gold = maxf(1.0 - smoothstep(0.03, 0.12, absf(t - 0.06)), 1.0 - smoothstep(0.04, 0.12, absf(t - 0.46)))
	# Amber sunlight, skylight in the shade. Cloud cover cools both and closes the contrast.
	var low_sun := gold * smoothstep(0.0, 0.05, minf(absf(t - 0.6), minf(t, 1.0 - t))) * (1.0 - smoothstep(0.0, 0.48, gloom))   # (slower than the swap: it is a strong light that comes; and gone before the first drop falls)
	golden = low_sun
	var early := t < 0.25
	sun.light_color = sun.light_color.lerp(SUN_MORNING if early else SUN_EVENING, low_sun * 0.74)
	sun.light_energy = lerpf(sun.light_energy, 2.1 if early else 2.35, low_sun * (1.0 - _flash))   # (it falls flat on the land, and full on the walls that face it)
	env.ambient_light_color = env.ambient_light_color.lerp(Color(0.64, 0.74, 0.81), (0.52 - 0.16 * noon) * (1.0 - night) * (1.0 - gloom) * (1.0 - low_sun))
	env.ambient_light_color = env.ambient_light_color.lerp(Color(0.62, 0.70, 1.0) if early else Color(0.64, 0.67, 1.0), low_sun * 0.6)   # the shade is the blue of the sky: warm and cool stand against each other
	env.ambient_light_energy *= 1.0 + 0.34 * low_sun   # (and as much of it lies in the shade now, there must be something to see in there)
	var air := (a[5] as Color).lerp(b[5], f)
	air = air.lerp(Color(0.57, 0.75, 0.84), 0.46 * (1.0 - night) * (1.0 - gold))
	air = air.lerp(Color(1.0, 0.63, 0.47).lerp(Color(1.0, 0.85, 0.72), dawn), low_sun * (0.35 + 0.25 * dawn))   # (rose at dawn, amber in the evening)
	air = air.lerp(Color(0.46, 0.55, 0.61) * lerpf(1.0, 0.32, night), gloom)
	air = air.lerp(Color(0.24, 0.32, 0.41) * lerpf(1.0, 0.4, night), squall)
	air = air.lerp(Color(0.74, 0.82, 1.0), _flash * 0.46)
	# the year (Year): a hazy golden light in the dry months, soft cool air in the wet ones. By day and under an open sky.
	var open_day := (1.0 - night) * (1.0 - gloom)
	sun.light_color = sun.light_color.lerp(Color(1.0, 0.76, 0.46), 0.2 * months.y * open_day).lerp(Color(0.84, 0.93, 1.0), 0.14 * months.x * open_day)
	env.ambient_light_color = env.ambient_light_color.lerp(Color(0.8, 0.74, 0.6), 0.16 * months.y * open_day)
	air = air.lerp(Color(0.95, 0.84, 0.62), 0.2 * months.y * open_day).lerp(Color(0.6, 0.72, 0.76), 0.16 * months.x * open_day)
	env.background_color = air
	env.fog_light_color = air
	env.fog_light_energy = 1.0
	var hz := lerpf(HAZE_DAY, HAZE_DUSK, 1.0 - smoothstep(0.04, 0.16, absf(t - 0.5)))
	hz = lerpf(hz, HAZE_DAWN, dawn)
	hz = lerpf(hz, HAZE_NIGHT, night * (1.0 - dawn))
	env.fog_density = lerpf(hz - 0.04 * noon, HAZE_RAIN, gloom)
	env.fog_height = lerpf(-0.6, -0.3, dawn)   # (below the meadows: it fills the deep valleys and lies on no lawn)
	env.fog_height_density = lerpf(0.16, 0.3, dawn)
	env.fog_density += 0.04 * months.x + 0.03 * months.y   # damp air, dusty air
	var hung: float = float(Terrain.site().get("mist", 0.0))   # a place where the cloud never quite lifts
	if hung > 0.0:
		env.fog_density = maxf(env.fog_density, lerpf(env.fog_density, HAZE_DAWN + 0.04, hung * (1.0 - 0.5 * noon)))
	var lin := air.srgb_to_linear()
	RenderingServer.global_shader_parameter_set("sky_reflection", Vector3(air.r, air.g, air.b))
	_back_mat.set_shader_parameter("top", Vector3(air.r, air.g, air.b) * 0.95)
	_back_mat.set_shader_parameter("low", Vector3(lin.r, lin.g, lin.b).lerp(Vector3(air.r, air.g, air.b), 0.3))
	var pc := air.lerp(sun.light_color, 0.4 * (1.0 - night) * (1.0 - gloom)).lightened(0.12 * (1.0 - night * 0.7))
	_back_mat.set_shader_parameter("puff", Vector3(pc.r, pc.g, pc.b))
	_back_mat.set_shader_parameter("cover", lerpf(0.5, 0.75, maxf(dawn, gloom)))
	_back_mat.set_shader_parameter("gold", low_sun)
	_back_mat.set_shader_parameter("starlight", smoothstep(0.6, 1.0, night) * (1.0 - gloom))
	_back_mat.set_shader_parameter("storm", squall)
	_back_mat.set_shader_parameter("lightning", Vector2(_pan, _flash))
	var glow := clampf(night + 0.32 * rain_strength, 0.0, 1.0)
	RenderingServer.global_shader_parameter_set("night_glow", glow)
	if lamps != (glow > 0.0):
		lamps = glow > 0.0
		if is_inside_tree():
			get_tree().call_group("lamp_pools", "set_visible", lamps)
	RenderingServer.global_shader_parameter_set("wind_power", wind_power)
	RenderingServer.global_shader_parameter_set("precipitation", rain_strength)
	# the sun swings across the back-left so shadows fall toward the viewer's right
	var day := t < 0.6
	var ang := (t / 0.6) if day else ((t - 0.6) / 0.4)
	var elev := deg_to_rad(sun_height(t) if day else lerpf(30.0, 56.0, sin(ang * PI)))
	var az := deg_to_rad(lerpf(-118.0, -46.0, ang) if day else lerpf(-150.0, -60.0, ang))
	sun.rotation = Vector3(-elev, az, 0)
	# The water, leaves and rim light share the actual direction and visibility of the sun.
	var key := sun.global_basis.z
	var strength := (1.0 - gloom) * swap * (1.0 - night) if day else 0.0
	RenderingServer.global_shader_parameter_set("sun_key", Vector4(key.x, key.y, key.z, strength))
	cloud_light = Color(1.12, 1.16, 1.2).lerp(CLOUD_MORNING if early else CLOUD_EVENING.lerp(CLOUD_LATE, smoothstep(0.45, 0.53, t)), low_sun)
	cloud_light = cloud_light.lerp(Color(0.44, 0.49, 0.54), gloom) * lerpf(1.0, 0.3, night * (1.0 - low_sun))
	RenderingServer.global_shader_parameter_set("cloud_light", Vector4(cloud_light.r, cloud_light.g, cloud_light.b, low_sun))
	_lay_path(key)
	env.glow_enabled = (not Prefs.low or night > 0.2) and not Stumble.off.has("bloom")   # Saver: bloom only when there are lamps to bloom
	env.glow_hdr_threshold = lerpf(0.97 - 0.05 * low_sun, 0.84, night)   # flames and lamps, not white walls and pale roofs
	env.glow_intensity = lerpf(lerpf(0.36, 0.5, low_sun), 1.05, night)
	# grade (post.gdshader). The Saver setting has no post pass: the environment carries a plain version of it.
	var bare := Prefs.low or Stumble.off.has("finish")
	var fresh := smoothstep(0.0, 0.5, wet) * (1.0 - gloom)   # washed and glowing after a shower
	fresh = maxf(fresh, 0.5 * months.x * (1.0 - gloom))       # the wet months keep some of that all day
	env.adjustment_saturation = lerpf(0.9, 1.04, fresh) if bare else 1.0
	env.adjustment_contrast = 1.05 if bare else 1.0
	env.adjustment_brightness = 1.04 if bare else 1.0
	post_mat.set_shader_parameter("night", night)
	post_mat.set_shader_parameter("gloom", gloom)
	post_mat.set_shader_parameter("fresh", fresh)
	post_mat.set_shader_parameter("gold", low_sun)
	post_mat.set_shader_parameter("noon", noon)
	post_mat.set_shader_parameter("haze_col", sun.light_color.lerp(air, 0.4))
	RenderingServer.global_shader_parameter_set("wetness", wet)
	RenderingServer.global_shader_parameter_set("soaked", soaked)
	flies.emitting = night > 0.75 and not raining
	if _low != int(Prefs.low):
		_low = int(Prefs.low)
		RenderingServer.global_shader_parameter_set("fine_detail", 0.0 if Prefs.low else 1.0)
		@warning_ignore("integer_division")
		flies.amount = FIREFLIES / 3 if Prefs.low else FIREFLIES
	if cam and Eyes.on:
		through.apply(dt)
	elif cam:
		var projected := cam.global_basis.inverse() * key
		post_mat.set_shader_parameter("to_sun", Vector2(projected.x, -projected.y).normalized())
		_fit_shadows()
		var vs := cam.get_viewport().get_visible_rect().size
		var zoom := cam.size / maxf(1.0, vs.y / maxf(1.0, vs.x))
		var close := 1.0 - smoothstep(4.0, 13.0, zoom)
		var wide := smoothstep(20.0, CamRig.ZOOM_MAX, zoom)
		# Keep faces and shaded porches readable, then bring back a little air over the island.
		env.ambient_light_energy *= 1.0 + close * lerpf(0.17, 0.25, night)
		env.fog_density *= 1.0 + wide * 0.12
		post_mat.set_shader_parameter("sharpen", 0.0 if OS.has_feature("mobile") or OS.has_feature("web") else lerpf(0.14, 0.04, wide))
		# (the two lens settings below only act in the trailer's post_film.gdshader; the game's pass has no blurred bands)
		post_mat.set_shader_parameter("blur", lerpf(BLUR_CLOSE, BLUR_MAP, smoothstep(5.0, 13.0, zoom)) * (1.0 - smoothstep(16.0, Terrain.N * 0.8, zoom)))
		post_mat.set_shader_parameter("band", lerpf(0.2, 0.27, smoothstep(5.0, 13.0, zoom)))
		# Fit the depth haze to the visible ground behind the subject. At street level the
		# old fixed range put even the furthest visible house inside the clear foreground.
		var run := cam.size * 0.5 / maxf(0.001, tan(-cam.rotation.x))
		env.fog_depth_begin = 90.0 - minf(0.5, run * 0.02)
		env.fog_depth_end = 90.0 + clampf(run * HAZE_FAR, 5.0, Terrain.N * 0.95)
		env.fog_depth_curve = lerpf(HAZE_CURVE, HAZE_CURVE_RAIN, gloom)   # (rain takes the distance first)
		env.fog_height_density *= lerpf(0.4, 1.0, smoothstep(3.0, 9.0, zoom))   # keep faces clear when watching one villager
		env.fog_height_density *= lerpf(1.0, 0.7 if Gorge.on else 0.22, smoothstep(22.0, 44.0, zoom))   # the whole island: the slab and its stand are solid, not half lost in fog
		_draw_rain(dt, zoom)
