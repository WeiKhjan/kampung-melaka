class_name ScreenCare
extends Node
## The game's picture on a phone that is turned, folded, or comes back from another app. On the owner's folding phone
## the screen was then nothing but noise until the game was closed. No machine here shows it, so this is care taken and not a
## proven cure; what is done, and what the picture looked like afterwards, goes into the log (Diag).
##
## - Edges: on Android the engine smooths them (MSAA) in a way that leaves graphics memory behind with every frame as soon as
##   bloom or colour correction is on (godot issue 126228), and we have both. After a while there is none left for the new surfaces
##   that a turned screen needs. So Android does without; its pixels are small. (edges)
## - When the size of the screen has changed and stands still again, or the player is back from another app, every surface is thrown away
##   and made afresh, and for a few frames nothing reads the picture so far. (remake)
## - A little later the game looks at its own picture. If that is noise, the surfaces are made again, twice at most. (look)

const STILL := 0.35           # seconds the size must have stood still: folding a phone changes it several times
const SETTLED := 0.6          # seconds after that until the picture is looked at
const AGAIN := 2              # so often it is mended if it is noise
const NOISE := 0.16           # neighbouring pixels of a picture differ far less than this on average, those of noise more

static var handheld := OS.has_feature("android") or OS.has_feature("ios")   # (checks set it)
static var bare_edges := OS.has_feature("android")

var main: Node
var made := 0                 # so often all of it was made afresh
var busy := false
var _still := -1.0            # how long the size has stood still since it changed; -1: nothing to do
var _look := -1.0
var _tries := 0
var _ms := 0

## What smooths the edges of the view, for a setting that would like `want`.
static func edges(want: Viewport.MSAA) -> Viewport.MSAA:
	return Viewport.MSAA_DISABLED if bare_edges else want

func _init(m: Node) -> void:
	main = m
	name = "ScreenCare"
	process_mode = Node.PROCESS_MODE_ALWAYS

func _ready() -> void:
	_ms = Luck.ms()
	get_window().size_changed.connect(changed)

func changed() -> void:
	if handheld:
		_still = 0.0
		_look = -1.0

## Back from another app.
func back() -> void:
	_tries = 0
	remake()
	_look = 0.0

func _process(_dt: float) -> void:
	var ms := Luck.ms()
	var dt := minf((ms - _ms) * 0.001, 0.25)   # by the clock on the wall: the speed of the game does not matter
	_ms = ms
	if _still >= 0.0 and not busy and not Loading.busy:
		_still += dt
		if _still >= STILL:
			_still = -1.0
			_tries = 0
			Diag.note("turned, window %s" % [get_window().size])
			remake()
			_look = 0.0
	elif _look >= 0.0 and not busy and not Loading.busy:
		_look += dt
		if _look >= SETTLED:
			_look = -1.0
			look()

func remake() -> void:
	if busy or main.sky == null:
		return
	busy = true
	made += 1
	var vp := get_viewport()
	var fine := vp.scaling_3d_scale
	main.sky.post_layer.visible = false   # (the screen pass reads the picture so far)
	vp.transparent_bg = true              # another kind of surface for the picture itself...
	vp.scaling_3d_scale = fine * 0.9      # ...and other ones for what is drawn into it
	for k in 3:
		await get_tree().process_frame
	vp.transparent_bg = false
	if is_equal_approx(vp.scaling_3d_scale, fine * 0.9):   # (unless the settings were changed meanwhile)
		vp.scaling_3d_scale = fine
	await get_tree().process_frame
	main.sky.post_layer.visible = not Prefs.low and not Stumble.off.has("finish")
	busy = false

## The game's own picture, for the log; noise is mended. If this reads as a proper picture while the phone shows noise, the
## fault lies between the game's picture and the screen; if there is none, the phone has thrown the game's graphics away.
func look() -> void:
	var img := get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		Diag.note("picture: none")
		return
	var n := noise(img)
	Diag.note("picture %dx%d, window %s, noise %.3f, fps %d, graphics memory %d MB" % [img.get_width(), img.get_height(), get_window().size, n,
		int(Engine.get_frames_per_second()), int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0)])
	if n > NOISE and _tries < AGAIN:
		_tries += 1
		remake()
		_look = 0.0

## How much neighbouring pixels differ, 0..1, over places spread evenly across the picture.
static func noise(img: Image) -> float:
	var w := img.get_width()
	var h := img.get_height()
	if w < 4 or h < 4:
		return 0.0
	var sum := 0.0
	const ACROSS := 40
	for y in ACROSS:
		for x in ACROSS:
			var px := int((x + 0.5) / ACROSS * (w - 1))
			var py := int((y + 0.5) / ACROSS * (h - 1))
			var a := img.get_pixel(px, py)
			for b: Color in [img.get_pixel(px + 1, py), img.get_pixel(px, py + 1)]:
				sum += (absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b)) / 3.0
	return sum / (ACROSS * ACROSS * 2.0)
