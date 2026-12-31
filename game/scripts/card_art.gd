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

static func file(key: String) -> String:
	return DIR + key.replace(":", "_") + ".webp"
