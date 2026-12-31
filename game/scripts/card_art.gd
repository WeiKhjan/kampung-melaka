class_name CardArt
extends RefCounted
## Where the interface gets the large pictures of the book (CardPics draws them when the app is built). Small and read
## with the rest of the interface; the models behind the pictures are asked for only when a game runs without a bake.
##
##   CardArt.rect(ui, key, side)    a square picture that loads itself while it can be seen, and lets go when it cannot
##
## Each is a file of its own, read when it comes into view, one to a frame, at the size it is shown at, and forgotten with
## the last tile that shows it: the start of the game and its memory do not know of them.

const DIR := "res://baked/cards/"
const GOODS := ["porcelain", "silk", "lacquer", "fan", "cloth", "beads", "pelikat", "lamp", "rosewater", "incense"]
const TALES := ["durian", "syukur", "nakhoda", "pelaut", "lakon", "pikat", "wayang", "lipur", "silat", "wau"]

## (webp inside. Not called so: the engine would make a texture of its own of every .webp it finds, and pack that too)
static func file(key: String) -> String:
	return DIR + key.replace(":", "_") + ".pic"

## A picture of the book: square, `side` wide (0: as wide as it is given). `shade`: only its soft shadow.
static func rect(ui: UI, key: String, side := 0.0, shade := false) -> CardPic:
	var p := CardPic.new()
	p.ui = ui
	p.key = key
	p.path = file(key)
	p.custom_minimum_size = Vector2(side, side)
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if shade:
		p.self_modulate = Color(0, 0, 0, 0.2)
	return p
