class_name StillWater
extends RefCounted
## 水中倒影 — the bank really seen in calm water: houses, trees, boats, lamps, and whoever stands there.
##
## Nothing is drawn twice for it. The view of this game is flat and level, so that whatever a spot of water shows is on
## the screen already, straight above that spot; water.gdshader finds it there (the part between #ifdef MIRROR). For
## that the renderer has to hand it a copy of the picture so far, which costs a little even where no water shows it:
## so the water has two shaders, and wears the one with the mirror only while there is enough water in the picture and the
## view is near enough for it to be made out. In the Saver setting it never does; and it is the first thing to go when a
## device is too slow for the full picture (Main._scale_step makes the picture coarser then): after the second time for good.

const FAR := 30.0          # zoomed out beyond this the water is too small to show anything
const LOOK := 0.2          # seconds between looks at whether there is water in the picture
const ACROSS := 9          # so many places of the screen are asked, each way
const ENOUGH := 8          # of those 81 over water: worth it...
const TOO_LITTLE := 5      # ...and no longer worth it
const FADE := 0.6          # seconds in which it comes and goes
const TRIES := 2

static var _plain: Shader
static var _clear: Shader

var on := false            # wanted just now
var clear := 0.0           # how much of it is there (0: the water wears the plain shader)
var _t := 0.0
var _slow := 0             # so often the device was too slow for it

## The shader of the water with the mirror in it: the same text, so the two can never part.
static func clear_shader() -> Shader:
	if _clear == null:
		_plain = load("res://shaders/water.gdshader")
		_clear = Shader.new()
		_clear.code = _plain.code.replace("shader_type spatial;", "shader_type spatial;\n#define MIRROR").replace("#include \"", "#include \"res://shaders/")
	return _clear

func tick(land: Terrain, cam: Camera3D, zoom: float, dt: float) -> void:
	if land.water_mat == null:
		return
	_t -= dt
	if _t <= 0.0:
		_t = LOOK
		var coarse := not Prefs.low and cam.get_viewport().scaling_3d_scale < 1.0
		if coarse and on:
			_slow += 1
		on = not Prefs.low and not coarse and _slow < TRIES and zoom < FAR and cam.projection == Camera3D.PROJECTION_ORTHOGONAL \
			and water_seen(land, cam) >= (TOO_LITTLE if on else ENOUGH)
	var want := 1.0 if on else 0.0
	if clear == want:
		return
	if clear == 0.0:
		land.water_mat.shader = clear_shader()
	clear = move_toward(clear, want, dt / FADE)
	land.water_mat.set_shader_parameter("clear", clear)
	if clear == 0.0:
		land.water_mat.shader = _plain

## At how many of the places asked there is water in the picture. (A corner of a pond may be missed, until one comes nearer.)
static func water_seen(land: Terrain, cam: Camera3D) -> int:
	var size := cam.get_viewport().get_visible_rect().size
	var down := -cam.global_basis.z
	var n := 0
	if down.y > -0.05:
		return n
	for y in ACROSS:
		for x in ACROSS:
			var from := cam.project_ray_origin(size * Vector2((x + 0.5) / ACROSS, (y + 0.5) / ACROSS))
			var at := from + down * (from.y / -down.y)
			if at.z >= Terrain.SEA_Z and at.z < Terrain.N and at.x > 0.0 and at.x < Terrain.N or land.tile(floori(at.x), floori(at.z)) == Terrain.WATER:
				n += 1
	return n
