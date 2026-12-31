class_name Negeri
extends RefCounted
## The state of today's Malaysia in which each place to settle lies, and that state's flag.
##
## No state had its flag in the fifteenth century; they are here so that a player knows at a glance which part of the
## country a place belongs to. The flags are the real ones and must stay exactly so: they are small pictures
## (assets/flags, 256 x 128, made from correct drawings and kept as they are: their importer is "keep"), never
## redrawn in code, and whoever shows one keeps its shape 2 : 1, its hoist on the left, its own colours, and writes
## nothing over it.
##
## `of()` is a place's state, `label()` its name as written beside the flag, `flag()` the picture, `patch()` the
## flag as a little control for a card or a row, and `cloth()` draws it flying from a staff (the pins of SiteMap).

const STATES: PackedStringArray = ["melaka", "sabah", "kedah", "pahang", "sarawak", "terengganu"]
## Terrain.SITES id -> state (Taman Negara reaches into three states; its heart, Kuala Tahan, is in Pahang).
const OF := {"melaka": "melaka", "kinabalu": "sabah", "kinabatangan": "sabah", "langkawi": "kedah", "bujang": "kedah",
	"negara": "pahang", "cameron": "pahang", "chini": "pahang", "rajang": "sarawak", "niah": "sarawak", "redang": "terengganu", "bengoh": "sarawak"}
const C_INK := Color("3b2416")

static var _flags := {}   # state -> its picture (six small ones: they stay)

## The state a place is in, "" for a place nobody has put on the list yet.
static func of(site: String) -> String:
	return str(OF.get(site, ""))

## The state's name alone.
static func name_of(state: String) -> String:
	return L.t("negeri_" + state)

## What is written beside the flag on a place's card. Where the place is already called after its state (Kuala Melaka),
## the bare name would only say it twice: there it reads "State of Melaka".
static func label(site: String) -> String:
	var state := of(site)
	if state == "":
		return ""
	var nm := name_of(state)
	return L.t("negeri_full", [nm]) if L.t("s_" + site).contains(nm) else nm

## The flag of a state (not of a place), or null. With mipmaps: it is shown much smaller than it is kept.
static func flag(state: String) -> Texture2D:
	if _flags.has(state):
		return _flags[state]
	var path := "res://assets/flags/%s.webp" % state
	var img := Image.new()
	if not FileAccess.file_exists(path) or img.load_webp_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
		return null
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_flags[state] = tex
	return tex

## The flag of the state a place is in, `h` high and twice as wide, as a patch sewn on paper: whole, flat, with a fine
## inked edge so that a white field does not run into the page. Null for a place without a state.
static func patch(site: String, h: float) -> Control:
	var tex := flag(of(site))
	if tex == null:
		return null
	var c := Control.new()
	c.custom_minimum_size = Vector2(h * 2.0, h)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	c.set_meta("flag", of(site))
	c.draw.connect(func() -> void:
		var r := Rect2(Vector2.ZERO, Vector2(h * 2.0, h))
		c.draw_rect(Rect2(r.position + Vector2(1.0, 2.0), r.size), Color(0, 0, 0, 0.18))
		c.draw_texture_rect(tex, r, false)
		c.draw_rect(r.grow(0.5), Color(C_INK, 0.7), false, 1.0))
	return c

## Draws a flag as cloth flying to the right of a staff: `at` is its top corner at the hoist, `w` by `h` its size.
## `t` moves the folds (keep it still and the cloth hangs still), `ph` sets one flag apart from the next. The cloth only
## ripples up and down a little and is shaded in its folds; it is never turned, cut or tinted.
static func cloth(c: CanvasItem, tex: Texture2D, at: Vector2, w: float, h: float, t := 0.0, ph := 0.0, edge := Color(C_INK, 0.75)) -> void:
	if tex == null:
		return
	const COLS := 6
	var top := PackedVector2Array()
	var low := PackedVector2Array()
	var tone := PackedColorArray()
	for i in COLS + 1:
		var u := float(i) / COLS
		var a := t * 2.6 + ph - u * 5.2
		var dy := sin(a) * h * 0.085 * u
		top.append(at + Vector2(u * w, dy))
		low.append(at + Vector2(u * w, dy + h))
		var v := 1.0 - 0.13 * u * (0.5 + 0.5 * cos(a))   # the far side of a fold is in a little shade
		tone.append(Color(v, v, v))
	var shadow := PackedVector2Array()
	for i in COLS + 1:
		shadow.append(top[i] + Vector2(1.5, 2.0))
	for i in COLS + 1:
		shadow.append(low[COLS - i] + Vector2(1.5, 2.0))
	c.draw_colored_polygon(shadow, Color(0, 0, 0, 0.2))
	for i in COLS:
		var u0 := float(i) / COLS
		var u1 := float(i + 1) / COLS
		c.draw_polygon(PackedVector2Array([top[i], top[i + 1], low[i + 1], low[i]]), PackedColorArray([tone[i], tone[i + 1], tone[i + 1], tone[i]]),
			PackedVector2Array([Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, 1), Vector2(u0, 1)]), tex)
	var rim := top.duplicate()
	for i in COLS + 1:
		rim.append(low[COLS - i])
	rim.append(top[0])
	c.draw_polyline(rim, edge, 1.0, true)
