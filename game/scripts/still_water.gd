class_name StillWater
extends RefCounted
## 水中倒影 — the bank really seen in calm water: houses, trees, boats, lamps, and whoever stands there.
##
## Nothing is drawn twice for it. The view of this game is flat and level, so that whatever a spot of water shows is on
## the screen already, straight above that spot; water.gdshader finds it there (the part between #ifdef MIRROR). For
## that the renderer has to hand it a copy of the picture so far, which costs a little even where no water shows it:
## so the water has two shaders, and wears the one with the mirror only while there is water in the picture and the view
## is near enough for it to be made out. In the Saver setting it never does.

const FAR := 30.0          # zoomed out beyond this the water is too small to show anything
const LOOK := 0.2          # seconds between looks at whether there is water in the picture
const ACROSS := 9          # so many places of the screen are asked, each way

static var _plain: Shader
static var _clear: Shader

var on := false
var _t := 0.0

## The shader of the water with the mirror in it: the same text, so the two can never part.
static func clear_shader() -> Shader:
	if _clear == null:
		_plain = load("res://shaders/water.gdshader")
		_clear = Shader.new()
		_clear.code = _plain.code.replace("shader_type spatial;", "shader_type spatial;\n#define MIRROR").replace("#include \"", "#include \"res://shaders/")
	return _clear

func tick(land: Terrain, cam: Camera3D, zoom: float, dt: float) -> void:
	_t -= dt
	if _t > 0.0 or land.water_mat == null:
		return
	_t = LOOK
	var want := not Prefs.low and zoom < FAR and cam.projection == Camera3D.PROJECTION_ORTHOGONAL and in_picture(land, cam)
	if want != on:
		on = want
		land.water_mat.shader = clear_shader() if on else _plain

## Is there water in the picture? (Asked at a few places of the screen; a corner of a pond may be missed, until one comes nearer.)
static func in_picture(land: Terrain, cam: Camera3D) -> bool:
	var size := cam.get_viewport().get_visible_rect().size
	var down := -cam.global_basis.z
	if down.y > -0.05:
		return false
	for y in ACROSS:
		for x in ACROSS:
			var from := cam.project_ray_origin(size * Vector2((x + 0.5) / ACROSS, (y + 0.5) / ACROSS))
			var at := from + down * (from.y / -down.y)
			if at.z >= Terrain.SEA_Z and at.z < Terrain.N and at.x > 0.0 and at.x < Terrain.N or land.tile(floori(at.x), floori(at.z)) == Terrain.WATER:
				return true
	return false
