class_name TavernSign
extends Node3D
## The board over the tavern: NON-HALAL, in the language of the game, large enough to read from the usual height, and in the two
## other languages below. It stands on the ridge and looks at the camera whichever way the house is turned.

const PX := 0.01

var _big: Label3D
var _small: Label3D
var _lang := -1
var _turned := 0.0                  # how the house stands

static var _font: Font
static var _mesh := {}

static func make(lvl: int, turned := 0.0) -> TavernSign:
	var s := TavernSign.new()
	s.position = Vector3(1.4, 1.3 + 0.07 * lvl, 0.5)
	s._turned = turned
	s.rotation.y = PI * 0.25 - turned + CamRig.spin
	var mi := MeshInstance3D.new()
	mi.mesh = board(lvl)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # (it would darken its own roof)
	s.add_child(mi)
	s._big = _label(s, 33, 0.385)
	s._small = _label(s, 13, 0.165)
	s._say()
	return s

static func board(lvl: int) -> ArrayMesh:
	if _mesh.has(lvl):
		return _mesh[lvl]
	var b := MB.new()
	var edge: Color = [Models.WL, Color(0.95, 0.72, 0.3), Models.ROYAL][lvl - 1]
	var mat := MB.WOOD if lvl == 1 else MB.GOLD
	for x: float in [-0.55, 0.55]:
		b.box(0.05, 0.42, 0.05, x, -0.3, -0.05, Models.WD, MB.WOOD)
	b.box(2.0, 0.5, 0.05, 0, 0.06, 0, Color(0.5, 0.09, 0.08), MB.COL, Vector3.ZERO, 0.0)
	for y: float in [0.03, 0.54]:
		b.box(2.08, 0.045, 0.08, 0, y, 0, edge, mat)
	for x: float in [-1.02, 1.02]:
		b.box(0.045, 0.55, 0.08, x, 0.03, 0, edge, mat)
		Models._h_lantern(b, x, 0.03, 0.02, 0.9)
	_mesh[lvl] = b.build()
	return _mesh[lvl]

static func _label(s: Node3D, size: int, y: float) -> Label3D:
	if _font == null and ResourceLoader.exists("res://assets/fonts/ui.ttf"):
		_font = load("res://assets/fonts/ui.ttf")
	var l := Label3D.new()
	l.font = _font
	l.font_size = size * 4   # drawn large and shrunk, so that it stays sharp close up
	l.pixel_size = PX * 0.25
	l.outline_size = size / 5
	l.outline_modulate = Color(1.0, 0.93, 0.7)
	l.modulate = Color(1.0, 0.93, 0.7)
	l.position = Vector3(0, y, 0.032)
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	l.double_sided = false
	s.add_child(l)
	return l

## The board goes with the roof. Its lettering is drawn separately from the timber.
func lettering(alpha: float) -> void:
	for label: Label3D in [_big, _small]:
		label.modulate.a = alpha
		label.outline_modulate.a = alpha

func _process(_dt: float) -> void:
	if _lang != L.lang:
		_say()
	# from far off the board grows a little, so that the words can still be read
	rotation.y = PI * 0.25 - _turned + (Eyes.was if Eyes.on else CamRig.spin)   # (a board does not turn with somebody's head)
	var c := get_viewport().get_camera_3d()
	if c != null and c.projection == Camera3D.PROJECTION_ORTHOGONAL:
		var px := get_viewport().get_visible_rect().size.y / maxf(1.0, c.size)
		scale = Vector3.ONE * clampf(60.0 / px, 1.0, 1.55)

func _say() -> void:
	_lang = L.lang
	var w: Array = L.T["non_halal"]
	_big.text = str(w[_lang]).to_upper()
	_big.font_size = 132 if _big.text.length() <= 9 else 114
	var other: Array[String] = []
	for k in 3:
		if k != _lang:
			other.append(str(w[k]).to_upper())
	_small.text = "  ·  ".join(other)
