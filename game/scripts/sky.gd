class_name DaySky
extends Node3D
## Day and night, weather and the post-processing layer.

const DAY_LEN := 720.0   # seconds for a full day (12 minutes at normal speed)
var t := 0.36            # 0 dawn, 0.25 noon, 0.5 dusk, 0.75 midnight
var night := 0.0         # 0..1, drives lamps and windows
var raining := false
var rain_left := 0.0
var next_rain := 150.0
var rain_gap := 1.0   # the season: how long the dry spells are, times the usual (Story.RAIN_GAP: the north-east monsoon is wet)
var wind := 0.3       # the season: how hard the wind blows on a dry day (Story.WIND)
var sun: DirectionalLight3D
var env: Environment
var post_mat: ShaderMaterial
var post_layer: CanvasLayer
var rain: CPUParticles3D
var flies: CPUParticles3D
var cam: Camera3D
var lamps := false       # any lamplight at all: the pools of it on the ground are drawn only then
var speed := 1.0
var heavy := false       # the long rain of a storm (Hazard): a darker sky
var flash := 0.0         # lightning: 1 at the stroke, gone in a quarter of a second
var _flash_at := 0
var _storm := 0.0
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

const SUN_LOW := 20.0        # height of the sun at sunrise and sunset, degrees
const SUN_HIGH := 52.0       # ... and at noon: never overhead, so noon keeps its shadows
const HAZE_DAY := 0.2        # aerial haze on the far side of the view at noon
const HAZE_DAWN := 0.42       # ... around sunrise
const HAZE_DUSK := 0.34      # ... around sunset
const HAZE_NIGHT := 0.3
const HAZE_RAIN := 0.5
const RAIN_DROPS := 1000     # a third of that in the Saver setting
const FIREFLIES := 150
const BLUR_CLOSE := 2.1      # tilt-shift when watching one villager
const BLUR_MAP := 1.35       # ... at the default zoom; it fades out by the whole-island view

var _low := -1

var backdrop: MeshInstance3D
var _back_mat: ShaderMaterial
var dawn := 0.0              # 0..1 how much this is the misty hour after sunrise (Fx reads it)
var gold := 0.0              # 0..1 low golden sun, morning or evening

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
	env.fog_depth_begin = 88.0       # the point the camera looks at is 90 away
	env.fog_depth_end = 112.0
	env.fog_depth_curve = 1.0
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
	_make_rain()
	_make_flies()
	if "--rain" in OS.get_cmdline_user_args():   # review renders: start in a steady downpour
		raining = true
		rain_left = 1.0e9
		wet = 1.0
	apply(0.0)

## The orthographic camera sits 90 units away, so a default shadow range wastes most of the shadow map on empty air.
## Clip the view to the slab that holds the island at this zoom: shadows come out several times sharper.
func _fit_shadows() -> void:
	var half := minf(snappedf(cam.size * 0.66, 2.0) + 12.0, Terrain.N * 1.2 + 12.0)   # no deeper than the island itself
	cam.near = 90.0 - half
	cam.far = 90.0 + half       # with an orthographic camera the shadow range follows the clip planes
	sun.directional_shadow_max_distance = cam.far
	var vs := cam.get_viewport().get_visible_rect().size
	backdrop.position = Vector3(0, 0, -(cam.far - 0.5))
	backdrop.scale = Vector3(cam.size * vs.x / maxf(1.0, vs.y), cam.size, 1.0) * 1.02
	_back_mat.set_shader_parameter("span", cam.size)
	_back_mat.set_shader_parameter("shift", Vector2(cam.global_position.x - cam.global_position.z, 0.0) * 0.004)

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
	_back_mat.set_shader_parameter("noise_tex", ImageTexture.create_from_image(im))
	var q := QuadMesh.new()
	q.material = _back_mat
	backdrop = MeshInstance3D.new()
	backdrop.mesh = q
	backdrop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cam.add_child(backdrop)

func _make_rain() -> void:
	rain = CPUParticles3D.new()
	rain.amount = RAIN_DROPS
	rain.lifetime = 0.9
	rain.emitting = false
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(15, 1.5, 15)
	rain.direction = Vector3(0.2, -1, 0.02)
	rain.spread = 2.0
	rain.gravity = Vector3.ZERO
	rain.initial_velocity_min = 15.0
	rain.initial_velocity_max = 18.0
	var m := BoxMesh.new()
	m.size = Vector3(0.014, 0.95, 0.014)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_color = Color(0.86, 0.93, 1.0, 0.42)
	sm.disable_fog = true
	m.material = sm
	rain.mesh = m
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rain)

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
	m.size = Vector2(0.17, 0.17)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_color = Color(1.9, 2.1, 0.7)
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.disable_fog = true
	var tg := Gradient.new()
	tg.set_color(0, Color(1, 1, 1, 1))
	tg.add_point(0.16, Color(1, 1, 1, 0.9))
	tg.add_point(0.3, Color(1, 1, 1, 0.22))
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

## Lightning: the whole sky lights up for a moment.
func bolt(power := 1.0) -> void:
	flash = power
	_flash_at = Time.get_ticks_msec()

func is_night() -> bool:
	return night > 0.6

func apply(dt: float) -> void:
	t = fposmod(t + dt * speed / DAY_LEN, 1.0)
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
	var gloom := smoothstep(0.0, 0.6, wet) if raining else smoothstep(0.75, 1.0, wet)   # overcast sky
	_storm = move_toward(_storm, 1.0 if heavy and raining else 0.0, dt / 5.0)
	var dim := lerpf(1.0, 0.34, gloom) * lerpf(1.0, 0.8, _storm)
	sun.light_color = (a[1] as Color).lerp(b[1], f)
	# fade the light out while sun and moon swap sides, so shadows never jump
	var swap := smoothstep(0.0, 0.03, minf(absf(t - 0.6), minf(t, 1.0 - t)))
	sun.light_energy = lerpf(a[2], b[2], f) * dim * lerpf(0.12, 1.0, swap)
	env.ambient_light_color = (a[3] as Color).lerp(b[3], f)
	env.ambient_light_energy = lerpf(a[4], b[4], f) * lerpf(1.18, 1.0, swap) * lerpf(1.0, 1.62, gloom)
	env.ambient_light_color = env.ambient_light_color.lerp(Color(0.62, 0.7, 0.8), gloom * 0.5 * (1.0 - night))
	if flash > 0.0:
		var now := Time.get_ticks_msec()
		flash = maxf(0.0, flash - (now - _flash_at) * 0.004)
		_flash_at = now
		env.ambient_light_energy += flash * 2.6
		env.ambient_light_color = env.ambient_light_color.lerp(Color(0.9, 0.93, 1.0), flash)
	# the hour's air: one colour shared by the haze, the backdrop and the mist
	dawn = 1.0 - smoothstep(0.03, 0.13, minf(absf(t - 0.03), absf(t - 1.03)))
	gold = maxf(1.0 - smoothstep(0.03, 0.12, absf(t - 0.06)), 1.0 - smoothstep(0.04, 0.12, absf(t - 0.46)))
	var air := (a[5] as Color).lerp(b[5], f)
	air = air.lerp(Color(0.42, 0.49, 0.52) * lerpf(1.0, 0.3, night), gloom * 0.75)
	env.background_color = air
	env.fog_light_color = air
	env.fog_light_energy = 1.0
	var hz := lerpf(HAZE_DAY, HAZE_DUSK, 1.0 - smoothstep(0.04, 0.16, absf(t - 0.5)))
	hz = lerpf(hz, HAZE_DAWN, dawn)
	hz = lerpf(hz, HAZE_NIGHT, night * (1.0 - dawn))
	env.fog_density = lerpf(hz, HAZE_RAIN, gloom)
	env.fog_height = lerpf(-0.6, 0.45, dawn)
	env.fog_height_density = lerpf(0.16, 0.3, dawn)
	var lin := air.srgb_to_linear()
	_back_mat.set_shader_parameter("top", Vector3(air.r, air.g, air.b) * 0.95)
	_back_mat.set_shader_parameter("low", Vector3(lin.r, lin.g, lin.b).lerp(Vector3(air.r, air.g, air.b), 0.3))
	var pc := air.lerp(sun.light_color, 0.4 * (1.0 - night)).lightened(0.12 * (1.0 - night * 0.7))
	_back_mat.set_shader_parameter("puff", Vector3(pc.r, pc.g, pc.b))
	_back_mat.set_shader_parameter("cover", lerpf(0.5, 0.75, maxf(dawn, gloom)))
	var glow := clampf(night + (0.25 if raining else 0.0), 0.0, 1.0)
	RenderingServer.global_shader_parameter_set("night_glow", glow)
	if lamps != (glow > 0.0):
		lamps = glow > 0.0
		if is_inside_tree():
			get_tree().call_group("lamp_pools", "set_visible", lamps)
	RenderingServer.global_shader_parameter_set("wind_power", 1.0 if raining else wind)
	# the sun swings across the back-left so shadows fall toward the viewer's right
	var day := t < 0.6
	var ang := (t / 0.6) if day else ((t - 0.6) / 0.4)
	var elev := deg_to_rad(lerpf(SUN_LOW, SUN_HIGH, pow(sin(ang * PI), 0.8)) if day else lerpf(30.0, 56.0, sin(ang * PI)))
	var az := deg_to_rad(lerpf(-115.0, -20.0, ang) if day else lerpf(-150.0, -60.0, ang))
	sun.rotation = Vector3(-elev, az, 0)
	env.glow_enabled = not Prefs.low or night > 0.2   # Saver: bloom only when there are lamps to bloom
	env.glow_intensity = lerpf(lerpf(0.4, 0.55, gold), 1.0, night)
	# grade (post.gdshader). The Saver setting has no post pass: the environment carries a plain version of it.
	var fresh := 0.0 if raining else smoothstep(0.0, 0.5, wet)   # washed and glowing after a shower
	env.adjustment_saturation = lerpf(0.9, 1.04, fresh) if Prefs.low else 1.0
	env.adjustment_contrast = 1.05 if Prefs.low else 1.0
	env.adjustment_brightness = 1.04 if Prefs.low else 1.0
	post_mat.set_shader_parameter("night", night)
	post_mat.set_shader_parameter("gloom", gloom)
	post_mat.set_shader_parameter("fresh", fresh)
	post_mat.set_shader_parameter("gold", gold * (1.0 - gloom))
	post_mat.set_shader_parameter("haze_col", sun.light_color.lerp(air, 0.4))
	wet = move_toward(wet, 1.0 if raining else 0.0, dt / (8.0 if raining else 40.0))
	RenderingServer.global_shader_parameter_set("wetness", wet)
	# weather
	if dt > 0.0:
		if raining:
			rain_left -= dt
			if rain_left <= 0.0:
				raining = false
				heavy = false
				next_rain = randf_range(180.0, 420.0) * rain_gap
		else:
			next_rain -= dt
			if next_rain <= 0.0:
				raining = true
				rain_left = randf_range(35.0, 70.0)
	rain.emitting = raining
	flies.emitting = night > 0.75 and not raining
	if _low != int(Prefs.low):
		_low = int(Prefs.low)
		RenderingServer.global_shader_parameter_set("fine_detail", 0.0 if Prefs.low else 1.0)
		@warning_ignore("integer_division")
		rain.amount = RAIN_DROPS / 3 if Prefs.low else RAIN_DROPS
		@warning_ignore("integer_division")
		flies.amount = FIREFLIES / 3 if Prefs.low else FIREFLIES
	if cam:
		_fit_shadows()
		var vs := cam.get_viewport().get_visible_rect().size
		var zoom := cam.size / maxf(1.0, vs.y / maxf(1.0, vs.x))
		# (the two lens settings below only act in the trailer's post_film.gdshader; the game's pass has no blurred bands)
		post_mat.set_shader_parameter("blur", lerpf(BLUR_CLOSE, BLUR_MAP, smoothstep(5.0, 13.0, zoom)) * (1.0 - smoothstep(16.0, Terrain.N * 0.8, zoom)))
		post_mat.set_shader_parameter("band", lerpf(0.2, 0.27, smoothstep(5.0, 13.0, zoom)))
		env.fog_depth_end = lerpf(112.0, 90.0 + Terrain.N * 0.72, smoothstep(16.0, CamRig.ZOOM_MAX, zoom))   # the far corner is further away than it used to be
		env.fog_height_density *= lerpf(0.4, 1.0, smoothstep(3.0, 9.0, zoom))   # keep faces clear when watching one villager
		env.fog_height_density *= lerpf(1.0, 0.22, smoothstep(22.0, 44.0, zoom))   # the whole island: the slab and its stand are solid, not half lost in fog
		env.ambient_light_energy *= 1.0 + 0.32 * night * (1.0 - smoothstep(4.0, 10.0, zoom))   # faces can be read by moonlight when one is close
		rain.emission_box_extents = Vector3(1, 0.1, 1) * clampf(cam.size * 0.62, 7.0, Terrain.N * 0.53)
		rain.emission_box_extents.y = 1.5
		rain.scale_amount_min = clampf(zoom / 13.0, 0.35, 1.0)
		rain.scale_amount_max = rain.scale_amount_min
		var fwd := -cam.global_transform.basis.z
		var hit := cam.global_position + fwd * (cam.global_position.y / maxf(0.01, -fwd.y))
		rain.position = Vector3(hit.x, 9.0, hit.z)
