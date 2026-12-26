class_name DaySky
extends Node3D
## Day and night, weather and the post-processing layer.

const DAY_LEN := 300.0   # seconds for a full day
var t := 0.36            # 0 dawn, 0.25 noon, 0.5 dusk, 0.75 midnight
var night := 0.0         # 0..1, drives lamps and windows
var raining := false
var rain_left := 0.0
var next_rain := 150.0
var sun: DirectionalLight3D
var env: Environment
var post_mat: ShaderMaterial
var post_layer: CanvasLayer
var rain: CPUParticles3D
var flies: CPUParticles3D
var cam: Camera3D
var speed := 1.0

# time, sun colour, sun energy, ambient colour, ambient energy, background, night
const KEYS := [
	[0.00, Color(1.0, 0.72, 0.5), 0.6, Color(0.62, 0.6, 0.78), 0.42, Color(0.17, 0.15, 0.2), 0.45],
	[0.08, Color(1.0, 0.9, 0.74), 0.88, Color(0.66, 0.74, 0.86), 0.54, Color(0.13, 0.19, 0.22), 0.0],
	[0.25, Color(1.0, 0.97, 0.9), 0.92, Color(0.7, 0.8, 0.9), 0.56, Color(0.13, 0.2, 0.24), 0.0],
	[0.42, Color(1.0, 0.86, 0.66), 0.9, Color(0.7, 0.74, 0.84), 0.54, Color(0.14, 0.19, 0.22), 0.0],
	[0.52, Color(1.0, 0.6, 0.36), 0.8, Color(0.68, 0.58, 0.72), 0.42, Color(0.18, 0.13, 0.16), 0.35],
	[0.6, Color(0.75, 0.5, 0.6), 0.4, Color(0.5, 0.5, 0.74), 0.5, Color(0.07, 0.07, 0.13), 0.85],
	[0.68, Color(0.62, 0.72, 1.0), 0.46, Color(0.46, 0.52, 0.78), 0.56, Color(0.03, 0.045, 0.09), 1.0],
	[0.92, Color(0.62, 0.72, 1.0), 0.46, Color(0.46, 0.52, 0.78), 0.56, Color(0.03, 0.045, 0.09), 1.0],
	[1.00, Color(1.0, 0.72, 0.5), 0.6, Color(0.62, 0.6, 0.78), 0.42, Color(0.17, 0.15, 0.2), 0.45],
]

func setup(camera: Camera3D) -> void:
	cam = camera
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 140.0
	sun.shadow_bias = 0.06
	sun.shadow_normal_bias = 1.2
	sun.shadow_blur = 1.4
	add_child(sun)
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 2.2
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.15
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.04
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
	cr.material = post_mat
	layer.add_child(cr)
	add_child(layer)
	_make_rain()
	_make_flies()
	apply(0.0)

func _make_rain() -> void:
	rain = CPUParticles3D.new()
	rain.amount = 420
	rain.lifetime = 0.9
	rain.emitting = false
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(16, 0.5, 16)
	rain.direction = Vector3(0.12, -1, 0.05)
	rain.spread = 2.0
	rain.gravity = Vector3.ZERO
	rain.initial_velocity_min = 15.0
	rain.initial_velocity_max = 18.0
	var m := BoxMesh.new()
	m.size = Vector3(0.012, 0.5, 0.012)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_color = Color(0.8, 0.9, 1.0, 0.4)
	m.material = sm
	rain.mesh = m
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rain)

func _make_flies() -> void:
	flies = CPUParticles3D.new()
	flies.amount = 60
	flies.lifetime = 5.0
	flies.emitting = false
	flies.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	flies.emission_box_extents = Vector3(14, 0.5, 14)
	flies.position = Vector3(16, 0.7, 16)
	flies.direction = Vector3(1, 0.2, 0)
	flies.spread = 180.0
	flies.gravity = Vector3.ZERO
	flies.initial_velocity_min = 0.1
	flies.initial_velocity_max = 0.35
	var m := SphereMesh.new()
	m.radius = 0.028
	m.height = 0.056
	m.radial_segments = 6
	m.rings = 3
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_color = Color(2.2, 2.6, 0.8)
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
	var dim := 0.72 if raining else 1.0
	sun.light_color = (a[1] as Color).lerp(b[1], f)
	sun.light_energy = lerpf(a[2], b[2], f) * dim
	env.ambient_light_color = (a[3] as Color).lerp(b[3], f)
	env.ambient_light_energy = lerpf(a[4], b[4], f)
	var bg := (a[5] as Color).lerp(b[5], f)
	env.background_color = (bg * (0.8 if raining else 1.0)).srgb_to_linear()
	night = lerpf(a[6], b[6], f)
	RenderingServer.global_shader_parameter_set("night_glow", clampf(night + (0.25 if raining else 0.0), 0.0, 1.0))
	RenderingServer.global_shader_parameter_set("wind_power", 1.0 if raining else 0.3)
	# the sun swings across the back-left so shadows fall toward the viewer's right
	var day := t < 0.6
	var ang := (t / 0.6) if day else ((t - 0.6) / 0.4)
	var elev := deg_to_rad(lerpf(34.0, 62.0, sin(ang * PI)))
	var az := deg_to_rad(lerpf(-115.0, -20.0, ang) if day else lerpf(-150.0, -60.0, ang))
	sun.rotation = Vector3(-elev, az, 0)
	env.glow_intensity = lerpf(0.35, 0.95, night)
	# weather
	if dt > 0.0:
		if raining:
			rain_left -= dt
			if rain_left <= 0.0:
				raining = false
				next_rain = randf_range(180.0, 420.0)
		else:
			next_rain -= dt
			if next_rain <= 0.0:
				raining = true
				rain_left = randf_range(35.0, 70.0)
	rain.emitting = raining
	flies.emitting = night > 0.75 and not raining
	if cam:
		var fwd := -cam.global_transform.basis.z
		var hit := cam.global_position + fwd * (cam.global_position.y / maxf(0.01, -fwd.y))
		rain.position = Vector3(hit.x, 9.0, hit.z)
