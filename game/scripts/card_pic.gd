class_name CardPic
extends TextureRect
## One picture of the culture book on the screen (CardArt.rect makes them): it reads itself when it comes into view and lets
## go when it leaves it.

static var _turn := -1          # the frame in which one was read last
static var _drawing := false    # ...and one is being drawn, where there is no bake
static var _drawn := {}         # what was drawn so: key -> Image (the last few)
static var there := 0           # how many are held at this moment (checks)

var ui: UI
var key := ""
var path := ""                 # its file (CardArt.file)
var _held := false

func _drop() -> void:
	texture = null
	if _held:
		_held = false
		there -= 1

func _hold(img: Image) -> void:
	var px := int(ceilf(size.x * get_viewport().get_screen_transform().get_scale().x * get_global_transform_with_canvas().get_scale().x))
	if px < img.get_width():
		img = img.duplicate() if _drawn.has(key) else img
		img.resize(maxi(px, 16), maxi(px, 16), Image.INTERPOLATE_TRILINEAR)
	texture = ImageTexture.create_from_image(img)
	_held = true
	there += 1

func _exit_tree() -> void:
	_drop()

## Can it be seen: on the screen, and not slid out of the lists it lies in?

func seen() -> bool:
	if not is_visible_in_tree() or size.x < 2.0:
		return false
	var r := get_global_rect().grow(24.0)
	if not r.intersects(get_viewport_rect()):
		return false
	var up := get_parent()
	while up is Control:
		if up is ScrollContainer and not r.intersects((up as Control).get_global_rect()):
			return false
		up = up.get_parent()
	return true

func _process(_dt: float) -> void:
	if _held != seen():
		if _held:
			_drop()
		elif _turn != Engine.get_process_frames():
			_turn = Engine.get_process_frames()
			_read()

func _read() -> void:
	if FileAccess.file_exists(path):
		var img := Image.new()
		if img.load_webp_from_buffer(FileAccess.get_file_as_bytes(path)) == OK:
			_hold(img)
		return
	if _drawn.has(key):
		_hold(_drawn[key])
	elif not _drawing and DisplayServer.get_name() != "headless":   # a game run without a bake: drawn now
		_drawing = true
		var k := key
		var img: Image = await Later.of("card_pics").draw(ui.thumbs, k)
		_drawing = false
		if img != null:
			if _drawn.size() > 24:
				_drawn.erase(_drawn.keys()[0])
			_drawn[k] = img
