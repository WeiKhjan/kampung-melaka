class_name EyeSky
extends RefCounted
## Light, air and sky for the picture out of somebody's own eyes (Eyes). DaySky has worked out the hour and the weather and would now lay
## them for the flat view from above; here they are laid for a real lens instead: a sky with an horizon (sky_dome.gdshader), a haze that
## begins some tiles off and has taken everything before the land ends, the sun's shadows round about the one who looks. All that is laid
## here is laid anew in every picture by either of the two, but for what rest() gives back.

const CLEAR := 5.0            # tiles without any haze
const CURVE := 1.55           # how long it stays thin after that
const SCATTER := 0.11         # how much of the sun's light the haze takes, toward it
## ...and so little of it always, in the usual view too, where nobody can see it. The engine has one set of programs for air that takes none
## of the sun's light (up to 0.001) and another for air that does: with nothing in the usual view, every surface in the picture needed a
## program of its own in the moment somebody first looked out of their eyes, twenty-nine of them in one picture.
const LEAST := 0.0012
const DAY := Color(0.33, 0.56, 0.82)
const DAY_MID := Color(0.54, 0.74, 0.90)
const DAY_HAZE := Color(0.76, 0.86, 0.90)
const MORNING_HAZE := Color(0.95, 0.84, 0.74)
const EVENING_HAZE := Color(0.98, 0.78, 0.60)
const MORNING_MID := Color(0.80, 0.80, 0.85)
const EVENING_MID := Color(0.80, 0.70, 0.74)
const LOW_TOP := Color(0.42, 0.54, 0.76)
const NIGHT := Color(0.085, 0.14, 0.29)
const NIGHT_MID := Color(0.13, 0.205, 0.37)
const NIGHT_HAZE := Color(0.16, 0.24, 0.38)

var sky: DaySky
var dome: MeshInstance3D
var mat: ShaderMaterial
var _hills_of := -1

func _init(s: DaySky) -> void:
	sky = s
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/sky_dome.gdshader")
	mat.render_priority = -10
	mat.set_shader_parameter("noise_tex", sky.cloud_noise)
	var q := QuadMesh.new()
	q.material = mat
	dome = MeshInstance3D.new()
	dome.name = "SkyDome"
	dome.mesh = q
	dome.layers = DaySky.LAYER
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dome.visible = false
	sky.cam.add_child(dome)

## Back to the view from above.
func rest() -> void:
	dome.visible = false
	sky.backdrop.visible = true
	sky.env.fog_sun_scatter = LEAST
	sky.sun.directional_shadow_fade_start = 1.0

static func _mix(a: Color, b: Color, k: float) -> Color:
	return a.lerp(b, clampf(k, 0.0, 1.0))

func apply(dt: float) -> void:
	var s := sky
	var cam := s.cam
	var env := s.env
	dome.visible = true
	s.backdrop.visible = false
	_round_the_horizon()
	var early := s.t < 0.25
	var gloom := s.overcast
	var night := s.night
	var low := s.golden
	# --- the colours of the sky at this hour
	var air := env.fog_light_color           # (DaySky's air: it knows the year, the rain and the lightning)
	var dark := smoothstep(0.25, 1.0, night)
	var top := _mix(DAY, LOW_TOP, maxf(low, s.gold * 0.8))
	var mid := _mix(DAY_MID, MORNING_MID if early else EVENING_MID, maxf(low, s.gold * 0.7))
	var rim := _mix(DAY_HAZE, MORNING_HAZE if early else EVENING_HAZE, maxf(low, s.gold * 0.8))
	top = _mix(top, NIGHT, dark)
	mid = _mix(mid, NIGHT_MID, dark)
	rim = _mix(rim, NIGHT_HAZE, dark)
	rim = _mix(rim, air, 0.3 + 0.55 * night * (1.0 - dark))     # (between day and dark the air has the colours of the dusk)
	mid = _mix(mid, air, 0.15 + 0.35 * night * (1.0 - dark))
	var grey := _mix(Color(0.60, 0.66, 0.70), Color(0.40, 0.47, 0.53), smoothstep(0.62, 1.0, s.rain_strength)) * lerpf(1.0, 0.2, night)
	grey.a = 1.0
	rim = _mix(rim, grey, gloom * 0.92)
	mid = _mix(mid, grey * 0.97, gloom * 0.92)
	top = _mix(top, grey * 0.86, gloom * 0.9)
	rim = _mix(rim, Color(0.74, 0.82, 1.0), s._flash * 0.4)
	# --- the haze: the land is lost in the colour of the sky behind it
	var far := Eyes.reach()
	env.background_color = rim
	env.fog_light_color = rim
	env.fog_light_energy = 1.0
	env.fog_density = 0.95
	env.fog_depth_begin = lerpf(CLEAR, 1.5, maxf(gloom, s.dawn * 0.5))
	env.fog_depth_end = far * lerpf(lerpf(0.94, 0.8, s.dawn), 0.62, gloom)
	env.fog_depth_curve = lerpf(CURVE, 1.15, gloom)
	env.fog_height_density = 0.0
	env.fog_sun_scatter = maxf(LEAST, SCATTER * (1.0 - gloom) * (1.0 - night))
	var key := s.sun.global_basis.z
	var shine := s.sun.light_color.srgb_to_linear() * s.sun.light_energy
	_give("haze", rim)
	mat.set_shader_parameter("glow", Vector3(shine.r, shine.g, shine.b) * env.fog_sun_scatter)
	_give("middle", mid)
	_give("zenith", top)
	_give("hill", _mix(Color(0.30, 0.46, 0.50), Color(0.03, 0.05, 0.11), dark))
	var lit := s.cloud_light.lerp(Color(1.0, 0.84, 0.74), 0.55 * low) * 0.86   # (they stand all over the sky here: softer than what water shows of them)
	lit = Color(minf(lit.r, 1.0), minf(lit.g, 1.0), minf(lit.b, 1.0))
	var under := _mix(_mix(Color(0.72, 0.79, 0.87), Color(0.70, 0.62, 0.72), low), mid, 0.3)
	lit = _mix(_mix(lit, mid.lightened(0.07), dark), rim, maxf(gloom * 0.85, low * 0.3))
	under = _mix(_mix(under, _mix(top, mid, 0.5), dark), rim * 0.9, maxf(gloom * 0.8, low * 0.25))
	_give("cloud_lit", lit)
	_give("cloud_dark", under)
	mat.set_shader_parameter("to_sun", key)
	var open := (1.0 - smoothstep(0.0, 0.5, gloom)) * smoothstep(0.0, 0.03, minf(absf(s.t - 0.6), minf(s.t, 1.0 - s.t)))
	var by_day := open if s.t < 0.6 else 0.0
	var sc := s.sun.light_color.srgb_to_linear()
	mat.set_shader_parameter("sun_light", Vector3(sc.r, sc.g, sc.b) * by_day * lerpf(1.0, 0.25, night))
	mat.set_shader_parameter("moon", (open if s.t >= 0.6 else 0.0))
	mat.set_shader_parameter("stars", smoothstep(0.55, 1.0, night) * (1.0 - gloom))
	mat.set_shader_parameter("drift", Vector3(s.sky_clouds.x, s.sky_clouds.y, lerpf(0.5, 1.05, gloom)))
	mat.set_shader_parameter("flash", s._flash)
	# water and wet ground mirror this sky, and the low sun lies on them where it stands (water.gdshader asks the eye itself)
	RenderingServer.global_shader_parameter_set("sky_reflection", Vector3(rim.r, rim.g, rim.b))
	var c := DaySky.PATH_MORNING if early else DaySky.PATH_EVENING
	s.sun_path = Vector4(c.r * low, c.g * low, c.b * low, 0.0)
	RenderingServer.global_shader_parameter_set("sun_path", s.sun_path)
	# --- the lens
	var vs := cam.get_viewport().get_visible_rect().size
	dome.position = Vector3(0, 0, -(cam.far - 0.5))
	dome.scale = Vector3(Eyes.tx, Eyes.ty, 1.0) * 2.1 * cam.far
	s.sun.directional_shadow_max_distance = Eyes.shade()
	s.sun.directional_shadow_fade_start = 0.7
	env.ambient_light_energy *= lerpf(1.12, 1.25, night)      # (under hats and eaves, as the usual view has it close by)
	# --- the last pass over the picture (post.gdshader): no cloud shadows laid flat over it, and the beams only toward the sun
	var post := s.post_mat
	var p := cam.global_basis.inverse() * key
	post.set_shader_parameter("to_sun", Vector2(p.x, -p.y).normalized())
	post.set_shader_parameter("gold", low)
	post.set_shader_parameter("cloud", 0.0)
	post.set_shader_parameter("sharpen", 0.0 if OS.has_feature("mobile") or OS.has_feature("web") else 0.1)
	post.set_shader_parameter("blur", 0.0)
	_rain(dt, vs)

## (The renderer takes the colour of the haze as it is, without making it linear first; the sky has to do as the haze does.)
func _give(what: String, c: Color) -> void:
	mat.set_shader_parameter(what, Vector3(c.r, c.g, c.b))

## Rain falls round about the one who looks, and a little before them.
func _rain(dt: float, vs: Vector2) -> void:
	sky._draw_rain(dt, 3.0)
	if not sky.rain.visible:
		return
	var at := Eyes.at + Vector3(Eyes.way.x, 0, Eyes.way.z) * 3.2
	sky._rain_mat.set_shader_parameter("centre", Vector2(at.x, at.z))
	sky._rain_mat.set_shader_parameter("span", 11.0)
	sky._rain_mat.set_shader_parameter("zoom", 1.1 * minf(vs.x, vs.y) / 720.0)

## Where hills stand at the horizon, and where the sea lies open: once for every land.
func _round_the_horizon() -> void:
	if _hills_of == Terrain.site_id:
		return
	_hills_of = Terrain.site_id
	var n := 64
	var high := PackedFloat32Array()
	for k in n:
		var a := TAU * k / n
		var land := 0.0
		for r: float in [36.0, 42.0, 48.0]:
			var p := Vector2(sin(a), cos(a)) * r + Vector2.ONE * Terrain.N * 0.5
			land += 1.0 if Terrain.water_dist(p.x, p.y) > 0.0 else 0.0
		high.append(1.0 if land > 1.5 else 0.0)
	var im := Image.create(n, 1, false, Image.FORMAT_R8)
	for k in n:
		var sum := 0.0
		for q in range(-2, 3):
			sum += high[posmod(k + q, n)] * 0.2
		im.set_pixel(k, 0, Color(sum * sum, 0, 0))
	mat.set_shader_parameter("hills", ImageTexture.create_from_image(im))
