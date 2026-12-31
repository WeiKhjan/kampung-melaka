class_name SiteMap
extends Control
## The sea chart on which a place to settle is chosen: Peninsular Malaysia on the left, Sarawak and Sabah on Borneo
## on the right, the South China Sea between them, and a pin for every place.
##
## Everything is drawn here from the outlines at the end of this file; no picture is loaded. The chart is drawn once
## for a size (the sea and land on one layer, the pins on another), so pointing at a pin redraws only the pins.
##
## The owner calls `setup()` with the ids and names of the places, sets `sel` (the chosen place) and listens to
## `picked` (a pin or its name was pressed) and `hovered` (the mouse is over another pin; -1 for none). A press
## also counts as pointing, so that a finger, which cannot hover, gets the same answer as a mouse.
## Positions are (longitude E, latitude N), drawn equirectangular: this near the equator a degree is a degree.

signal picked(k: int)
signal hovered(k: int)
signal laid_out               # the chart took a new size: the pins have moved

const WEST := 98.7          # the chart always shows these longitudes...
const EAST := 120.1
const MID := 4.15           # ...around this latitude, and as much north and south as its shape allows:
const ASPECT_MAX := 2.78    # at its widest 7.7 degrees of latitude (the whole country and little else),
const ASPECT_MIN := 1.9     # at its tallest 11.3 (the outlines end just beyond that)

## Where each place is (Terrain.SITES ids). A place not listed here is set out in a row on the open sea.
const AT := {
	"melaka": Vector2(102.25, 2.19), "kinabalu": Vector2(116.56, 6.08), "langkawi": Vector2(99.80, 6.35), "negara": Vector2(102.40, 4.45),
	"rajang": Vector2(112.20, 2.20), "niah": Vector2(113.78, 3.81), "kinabatangan": Vector2(118.20, 5.50),
	"cameron": Vector2(101.38, 4.47), "redang": Vector2(103.01, 5.78), "chini": Vector2(102.92, 3.43), "bujang": Vector2(100.42, 5.74),
	"bengoh": Vector2(110.20, 1.22),
}
## The side of its pin a name is written on when there is room (r, l, t, b), chosen so that neighbours keep apart.
const SIDE := {"melaka": "r", "kinabalu": "l", "langkawi": "r", "negara": "r", "rajang": "b", "niah": "l", "kinabatangan": "b",
	"cameron": "b", "redang": "r", "chini": "r", "bujang": "b", "bengoh": "r"}
## The names on the chart: key, kind (0 a part of Malaysia, 1 a sea, 2 a neighbour), turn in degrees, then the places
## to write it, of which the first that is clear of the pins is used. Neighbours are left out on a small chart.
const NAMES := [
	["map_pen", 0, 0.0, [[102.25, 2.98], [102.0, 5.35], [101.75, 3.7], [103.05, 2.75]]],
	["map_swk", 0, 0.0, [[113.85, 2.9], [113.7, 2.55], [114.4, 3.3]]],
	["map_sbh", 0, 0.0, [[117.0, 5.12], [116.75, 4.72], [117.4, 4.75], [118.6, 7.0]]],
	["map_sea", 1, 0.0, [[107.4, 5.75], [107.4, 6.6]]],
	["map_selat", 1, 52.0, [[100.2, 3.55]]],
	["map_sumatra", 2, 0.0, [[101.0, 0.75]]],
	["map_kalimantan", 2, 0.0, [[114.2, 0.65]]],
	["map_brunei", 2, 0.0, [[114.35, 5.42]]],
]
const ROSE := Vector2(106.45, 1.9)   # the compass rose, on open water south of the Natuna islands

const C_SEA := Color("e6d5a8")    # bare vellum
const C_SHOAL := Color("5f9a97")  # the wash along the coasts
const C_LAND := Color("f6ebc6")
const C_NEAR := Color("dcc994")
const C_COAST := Color("5a3b24")
const C_RIVER := Color("5e939a")
const C_INK := Color("3b2416")
const C_PAPER := Color("f7ead0")
const C_TEAK := Color("6b4226")
const C_MAROON := Color("8c2b22")
const C_GOLD := Color("e6b33c")
## What the pilots drew besides: the ranges (lon, lat, size), the forest, the ships (lon, lat, size, heading), the monster,
## and the scale of leagues. Each is left out where a name, a place or a coast is in its way.
const HILLS := [[101.25, 5.55, 1.0], [101.42, 5.05, 1.15], [101.55, 4.55, 1.0], [101.72, 4.05, 1.1], [101.9, 3.55, 0.9], [102.6, 5.0, 0.8],
	[112.5, 1.32, 0.9], [113.3, 1.5, 1.0], [114.2, 2.0, 1.05], [114.95, 2.75, 1.0], [115.4, 3.55, 1.1], [115.75, 4.3, 0.9], [116.15, 5.45, 1.0], [116.9, 5.75, 0.9]]
const TREES := [[102.95, 3.55], [103.25, 3.95], [103.4, 2.15], [102.85, 2.55], [101.0, 4.85], [102.75, 5.6], [111.6, 2.0], [112.6, 2.75], [113.1, 3.25], [114.6, 3.9],
	[117.3, 4.75], [116.9, 4.55], [117.9, 4.75], [117.35, 6.2]]
const SHIPS := [[110.6, 6.3, 1.0, -1.0], [105.3, 3.9, 0.8, 1.0], [111.3, 4.2, 0.75, -1.0], [119.2, 7.4, 0.75, -1.0]]
const SERPENT := Vector2(119.1, 2.6)
const SCALE := Vector2(105.6, 7.0)
const HIT := 30.0           # a pin answers this far from its middle: a finger's width
const ROOMY := 45.0         # pixels to a degree from which the chart counts as roomy (a wide screen)
const POLE := 0.9           # the staff stands this far west of the spot, in pin radii...
const FLAG_W := 2.8         # ...and its flag is this long (and half as high: the state flags are 2 : 1)

var font: Font
var sel := 0:
	set(v):
		if v != sel:
			sel = v
			if _pins != null:
				_pins.queue_redraw()
var hov := -1:
	set(v):
		if v != hov:
			hov = v
			if _pins != null:
				_pins.queue_redraw()

var _ids: PackedStringArray = []
var _names: PackedStringArray = []
var _ll: PackedVector2Array = []      # the places in degrees
var _pt: PackedVector2Array = []      # ...and on the chart
var _lab: Array[Rect2] = []           # where each name is written
var _sea: Control
var _pins: Control
var _k := 1.0                         # pixels to a degree
var _north := 8.0                     # the latitude of the top edge
var _r := 9.0                         # the radius of a pin's head
var _fs := 15                         # the size of the names by the pins
var _land_px: Array[PackedVector2Array] = []
var _near_px: Array[PackedVector2Array] = []
var _texts: Array = []                # [text, middle, size, colour, turn] for each name on the chart
var _wide: FontVariation
var _boxes: Array[StyleBoxFlat] = []
var _fl := 1.0                        # how much larger than FLAG_W the flags are on this chart (see _fit)
var _t := 0.0                         # moves the cloth of the flags
var _due := 0.0

static var _land: Array[PackedVector2Array] = []
static var _near: Array[PackedVector2Array] = []
static var _lines: Array[PackedVector2Array] = []    # the rivers, then the line between Sarawak and Sabah
static var _waves: PackedVector2Array = []

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_sea = Control.new()
	_sea.clip_contents = true
	_sea.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sea.draw.connect(_draw_chart)
	add_child(_sea)
	_pins = Control.new()
	_pins.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pins.draw.connect(_draw_pins)
	_pins.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS   # the flags are drawn far smaller than they are kept
	add_child(_pins)
	for k in 3:   # the plate under a name: plain, pointed at, chosen
		var sb := StyleBoxFlat.new()
		sb.bg_color = [Color("f1e2b8", 0.95), Color("fbf1d2"), Color("fff0c4")][k]
		sb.border_color = [Color(C_INK, 0.8), C_MAROON, C_GOLD.darkened(0.2)][k]
		sb.set_border_width_all([1, 2, 2][k])
		sb.set_corner_radius_all(2)
		sb.anti_aliasing = true
		if k == 2:
			sb.shadow_color = Color(0, 0, 0, 0.3)
			sb.shadow_size = 3
		_boxes.append(sb)
	_prepare()

## The places to show: their ids (to find them on the chart), their names, and the font to write with.
func setup(ids: PackedStringArray, names: PackedStringArray, f: Font) -> void:
	_ids = ids
	_names = names
	font = f if f != null else ThemeDB.fallback_font
	_wide = FontVariation.new()
	_wide.base_font = font
	_ll.clear()
	var lost := 0
	for id in _ids:
		if AT.has(id):
			_ll.append(AT[id])
		else:
			_ll.append(Vector2(105.3 + 1.45 * (lost % 4), 7.0 - 0.9 * (lost / 4)))
			lost += 1
	_fit()

## The chart itself inside this control, which may be wider or taller than a chart can be.
func chart() -> Rect2:
	return Rect2(_sea.position, _sea.size)

## Pin `k` together with its name, in global coordinates: what a card popping out beside it must not cover.
func pin_rect(k: int) -> Rect2:
	if k < 0 or k >= _lab.size():
		return Rect2(global_position + size * 0.5, Vector2.ZERO)
	var r := _body(k, 1.35).merge(_lab[k])
	return Rect2(r.position + _pins.global_position, r.size)

## The pin alone, and its name alone, in global coordinates.
func pin_body(k: int) -> Rect2:
	if k < 0 or k >= _pt.size():
		return Rect2(global_position + size * 0.5, Vector2.ZERO)
	var r := _body(k, 1.35)
	return Rect2(r.position + _pins.global_position, r.size)

func pin_label(k: int) -> Rect2:
	if k < 0 or k >= _lab.size():
		return Rect2(global_position + size * 0.5, Vector2.ZERO)
	return Rect2(_lab[k].position + _pins.global_position, _lab[k].size)

## The middle of the pin's head, in global coordinates.
func pin_at(k: int) -> Vector2:
	if k < 0 or k >= _pt.size():
		return global_position + size * 0.5
	return _pins.global_position + _pt[k] - Vector2(0, _r * 1.7)

## True when the open sea lies east of place `k` (the peninsula), false when it lies west (Borneo).
func sea_east(k: int) -> bool:
	return k >= 0 and k < _ll.size() and _ll[k].x < 108.5

## The flags wave a little, a dozen times a second: only the layer of the pins is drawn again. With the Saver setting
## they hang still.
func _process(dt: float) -> void:
	if Prefs.low or _pins == null:
		return
	_due += dt
	if _due >= 0.08:
		_t += _due
		_due = 0.0
		_pins.queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_fit()
	elif what == NOTIFICATION_MOUSE_EXIT:
		_hover(-1)

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion:
		_hover(_hit(ev.position))
	elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed:
		# a finger has no hover: its tap both points at the place and chooses it
		var k := _hit(ev.position)
		if k >= 0:
			_hover(k)
			accept_event()
			picked.emit(k)

func _hover(k: int) -> void:
	if k == hov:
		return
	hov = k
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if k >= 0 else Control.CURSOR_ARROW
	hovered.emit(k)

## The place at `at` (in this control): the pin right under it, or the one whose name is, otherwise the nearest
## pin within a finger's reach. Two pins closer than that each keep the half nearer to them.
func _hit(at: Vector2) -> int:
	var p := at - _sea.position
	var best := -1
	var best_d := HIT
	for k in _pt.size():
		var d := p.distance_to(_pt[k] - Vector2(0, _r * 1.3))
		if d < best_d:
			best_d = d
			best = k
	if best_d > _r * 1.6:
		for k in _lab.size():
			if _lab[k].grow_individual(3.0, 8.0, 3.0, 8.0).has_point(p):
				return k
	return best

# ---------- laying out ----------

func _p(ll: Vector2) -> Vector2:
	return Vector2((ll.x - WEST) * _k, (_north - ll.y) * _k)

func _fit() -> void:
	if size.x < 16.0 or size.y < 16.0 or font == null:
		return
	var a := clampf(size.x / size.y, ASPECT_MIN, ASPECT_MAX)
	var c := Vector2(minf(size.x, size.y * a), 0.0)
	c.y = c.x / a
	c = c.floor()
	_sea.position = ((size - c) * 0.5).floor()
	_sea.size = c
	_pins.position = _sea.position
	_pins.size = c
	_k = c.x / (EAST - WEST)
	_north = MID + c.y / _k * 0.5
	_r = clampf(_k * 0.17, 8.0, 10.5)
	_fs = 14 if _k < 45.0 else 16
	# the flags as large as the chart has room for: half as large again on a wide one, so that a crest reads as a crest
	_fl = 1.5 if _k >= ROOMY else 1.12
	_land_px = _to_px(_land)
	_near_px = _to_px(_near)
	_pt.clear()
	for ll in _ll:
		_pt.append(_p(ll).round())
	_place_labels()
	_place_names()
	_sea.queue_redraw()
	_pins.queue_redraw()
	laid_out.emit()

func _to_px(rings: Array[PackedVector2Array]) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for r in rings:
		var q := PackedVector2Array()
		q.resize(r.size())
		for i in r.size():
			q[i] = _p(r[i])
		out.append(q)
	return out

## A pin's whole shape: its point is on the place, its head above. `grow` is 1 for a plain pin.
func _body(k: int, grow := 1.0) -> Rect2:
	var r := _r * grow
	var up := 1.5 + 1.4 * _fl
	return Rect2(_pt[k].x - r, _pt[k].y - r * up, r * (1.0 + FLAG_W * _fl - POLE), r * up + 2.0)

func _label_at(k: int, side: String, sz: Vector2) -> Vector2:
	var r := _r * 1.35
	var p := _pt[k]
	match side:
		"l": return Vector2(p.x - r - 4.0 - sz.x, p.y - r * 1.7 - sz.y * 0.5)
		"t": return Vector2(p.x - sz.x * 0.5, p.y - r * (1.5 + 1.4 * _fl) - 4.0 - sz.y)
		"b": return Vector2(p.x - sz.x * 0.5, p.y + 5.0)
	return Vector2(p.x + r * (FLAG_W * _fl - POLE) + 4.0, p.y - r * 1.7 - sz.y * 0.5)

## How much larger than the others a pin is drawn: the chosen one and the one pointed at stand out, where the chart has
## the room for it. On a small chart the flags stand too close; there the gold ring and the name mark the chosen place.
func _grow(k: int) -> float:
	if _k < ROOMY:
		return 1.0
	return 1.35 if k == sel else (1.15 if k == hov else 1.0)

## The cloth of a pin's flag with room for its waving, and the foot of the pin (its ring and the staff under the cloth).
func _cloth(k: int, grow := 1.0) -> Rect2:
	var r := _r * grow
	return Rect2(_pt[k].x - r * POLE - 1.0, _pt[k].y - r * (1.35 + 1.4 * _fl), r * FLAG_W * _fl + 2.0, r * (FLAG_W * _fl * 0.5 + 0.3))

func _foot(k: int, grow := 1.0) -> Rect2:
	var r := _r * grow
	return Rect2(_pt[k].x - r, _pt[k].y - r * 2.4, r * 1.6, r * 2.4 + 2.0)

## Each name goes on the side its place asks for, unless that would cover a pin or a name already written. Where the
## pins stand too close for that (the peninsula on a small chart), a name may be set on the foot of its own staff, like a
## plate under the flag; the cloth of a flag is the last thing a name is written over.
func _place_labels() -> void:
	_lab.clear()
	var n := _pt.size()
	var room := Rect2(Vector2.ZERO, _sea.size).grow(-7.0)
	# (on a roomy chart a flag is larger, and so higher on its staff, while its place is the chosen one: a name keeps
	# clear of both)
	var big := 1.35 if _k >= ROOMY else 1.0
	for k in n:
		var sz := Vector2(font.get_string_size(_names[k], HORIZONTAL_ALIGNMENT_LEFT, -1, _fs).x + 14.0, font.get_height(_fs) + 4.0).ceil()
		var want := str(SIDE.get(_ids[k], "r" if _ll[k].x < 108.5 else "l"))
		var sides: Array[String] = [want]
		for s: String in ["r", "l", "b", "t"]:
			if s != want:
				sides.append(s)
		# each side, and beside it the same side moved a little along the pin; then the foot of the staff
		var spots: Array = []
		for i in sides.size():
			var at := _label_at(k, sides[i], sz)
			var along := Vector2(0, sz.y * 0.8) if sides[i] == "r" or sides[i] == "l" else Vector2(sz.x * 0.35, 0)
			spots.append([at, float(i)])
			spots.append([at + along, i + 0.4])
			spots.append([at - along, i + 0.5])
		for i in 15:   # (three rows of five, from under the cloth downwards)
			spots.append([Vector2(_pt[k].x - sz.x * (0.1 + 0.2 * (i % 5)), _pt[k].y - _r * 1.05 + (i / 5) * sz.y * 0.5), 4.0 + 0.1 * i])
		var best := Rect2()
		var best_bad := INF
		for spot: Array in spots:
			var at: Vector2 = spot[0]
			var to := at.clamp(room.position, (room.end - sz).max(room.position))
			var r := Rect2(to.round(), sz)
			var bad := float(spot[1]) + at.distance_to(to) * 0.05
			for j in n:
				if _cloth(j).merge(_cloth(j, big)).intersects(r):
					bad += 100.0
				elif _foot(j, 1.35).intersects(r):
					bad += 3.0 if j == k else 12.0
				if j < _lab.size() and _lab[j].grow(2.0).intersects(r):
					bad += 60.0
			if bad < best_bad:
				best_bad = bad
				best = r
		if best_bad >= 60.0:
			# even so it would lie on a flag or on another name: the nearest clear spot farther off, tied to its place by a fine line
			var mid := _pt[k] - Vector2(0, _r * 1.7)
			var near := INF
			for gy in range(-7, 8):
				for gx in range(-9, 10):
					var r := Rect2((mid - sz * 0.5 + Vector2(gx * sz.x * 0.4, gy * (sz.y + 3.0))).round(), sz)
					var d := r.get_center().distance_to(mid)
					if d >= near or not room.encloses(r):
						continue
					var clear := true
					for j in n:
						if _cloth(j).merge(_cloth(j, big)).intersects(r) or _foot(j, 1.1).intersects(r) or (j < _lab.size() and _lab[j].grow(1.0).intersects(r)):
							clear = false
							break
						if j != k and _body(j, 1.1).grow(9.0).intersects(r):
							d += 70.0   # right beside another place it would be read as that one's name
					if clear and d < near:
						near = d
						best = r
		_lab.append(best)

## The names of the lands and seas: each at the first of its places that no pin or pin's name covers.
func _place_names() -> void:
	_texts.clear()
	var small := _k < 45.0
	_wide.set_spacing(TextServer.SPACING_GLYPH, 1 if small else 2)   # on a small chart the peninsula is no wider than its name
	for nm: Array in NAMES:
		var kind := int(nm[1])
		if kind == 2 and small:
			continue
		var text := L.t(str(nm[0]))
		var px := int(round(clampf(_k * [0.29, 0.34, 0.22][kind], [11.0, 12.0, 11.0][kind], [17.0, 20.0, 13.0][kind])))
		var col: Color = [Color(C_MAROON, 0.8), Color(C_INK, 0.62), Color(C_COAST, 0.5)][kind]   # (the pilots wrote what mattered in red)
		var sz := _wide.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
		var spots: Array = nm[3]
		var at := _p(Vector2(spots[0][0], spots[0][1]))
		for s: Array in spots:
			var c := _p(Vector2(s[0], s[1]))
			var r := Rect2(c - sz * 0.5, sz).grow(2.0)
			var free := true
			for k in _lab.size():
				if _lab[k].intersects(r) or _body(k, 1.35).intersects(r):
					free = false
					break
			if free:
				at = c
				break
		_texts.append([text, at, px, col, deg_to_rad(float(nm[2]))])

# ---------- drawing ----------

## The chart itself, drawn the way the pilots of the fifteenth century drew theirs: bare vellum for the sea, crossed by the
## rhumb lines of a ring of wind roses (the eight winds in black, the half-winds in green, the quarter-winds in red), the coasts
## inked and washed with colour, hills and trees for the country inland, ships and a monster on the open water.
func _draw_chart() -> void:
	var s := _sea.size
	var c := _sea
	var u := _k / 58.0   # 1 on a wide screen, about a half on a phone held upright
	var rng := RandomNumberGenerator.new()
	rng.seed = 1405   # (the year the treasure fleet first sailed: the same stains every time)
	c.draw_rect(Rect2(Vector2.ZERO, s), C_SEA)
	# the skin: darker and lighter patches, a few stains
	for i in 90:
		var at := Vector2(rng.randf() * s.x, rng.randf() * s.y)
		c.draw_circle(at, rng.randf_range(0.5, 2.4) * _k, Color(0.5, 0.33, 0.12, rng.randf_range(0.012, 0.03)), true, -1.0, true)
	for i in 30:
		var at := Vector2(rng.randf() * s.x, rng.randf() * s.y)
		c.draw_circle(at, rng.randf_range(0.6, 2.0) * _k, Color(1.0, 0.96, 0.82, rng.randf_range(0.03, 0.06)), true, -1.0, true)
	for i in 5:
		var at := Vector2(rng.randf() * s.x, rng.randf() * s.y)
		var r := rng.randf_range(0.35, 0.9) * _k
		c.draw_arc(at, r, 0.0, TAU, 40, Color(0.42, 0.26, 0.1, 0.07), maxf(1.5, 0.06 * _k), true)
		c.draw_circle(at, r, Color(0.42, 0.26, 0.1, 0.025), true, -1.0, true)
	# the rhumb lines: from the great rose, and from sixteen more on a ring about it
	var rose := _p(ROSE)
	var far := s.x + s.y
	var ring := _k * 5.6
	var winds: Array[Color] = [Color(C_INK, 0.3), Color("a3362a", 0.2), Color("3f7446", 0.25), Color("a3362a", 0.2)]
	for i in 32:
		c.draw_line(rose, rose + Vector2.from_angle(TAU * i / 32.0 - PI * 0.5) * far, winds[i % 4], 1.0, true)
	var nodes := PackedVector2Array()
	for n in 16:
		var node := rose + Vector2.from_angle(TAU * n / 16.0 - PI * 0.5) * ring
		nodes.append(node)
		for i in 16:
			var col := winds[(i * 2) % 4]
			c.draw_line(node, node + Vector2.from_angle(TAU * i / 16.0 - PI * 0.5) * far, Color(col, col.a * 0.5), 1.0, true)
	c.draw_arc(rose, ring, 0.0, TAU, 96, Color(C_INK, 0.1), 1.0, true)
	# a wash of sea colour along every coast, and little strokes for the swell
	for w: float in [30.0, 19.0, 10.0, 5.0]:
		for set_: Array[PackedVector2Array] in [_near_px, _land_px]:
			for r in set_:
				c.draw_polyline(_closed(r), Color(C_SHOAL, 0.11), maxf(2.0, w * u), true)
	for at in _waves:
		var p := _p(at)
		var a := 4.5 * maxf(u, 0.7)
		c.draw_polyline(PackedVector2Array([p + Vector2(-a * 1.6, 0), p + Vector2(-a * 0.8, -a * 0.45), p, p + Vector2(a * 0.8, -a * 0.45), p + Vector2(a * 1.6, 0)]),
			Color(C_RIVER.darkened(0.25), 0.3), 1.0, true)
	# the neighbours, plain; then Malaysia, lighter and outlined in colour
	for r in _near_px:
		if r.size() >= 3:
			c.draw_colored_polygon(r, C_NEAR)
		c.draw_polyline(_closed(r), Color(C_COAST, 0.5), 1.0, true)
	for r in _land_px:
		if r.size() >= 3:
			c.draw_colored_polygon(r, C_LAND)
	for r in _land_px:
		if r.size() > 8:
			c.draw_polyline(_closed(r), Color("b8862c", 0.3), maxf(3.0, 6.5 * u), true)
	# the country inland: the ranges as rows of little hills, the forest as trees
	if _k > 30.0:
		for h: Array in HILLS:
			_draw_hill(_p(Vector2(h[0], h[1])), float(h[2]) * maxf(u, 0.62) * 9.0)
		for t: Array in TREES:
			_draw_tree(_p(Vector2(t[0], t[1])), maxf(u, 0.62) * 4.2)
	for i in _lines.size():
		var q := PackedVector2Array()
		for ll in _lines[i]:
			q.append(_p(ll))
		if i < _lines.size() - 1:
			c.draw_polyline(q, C_RIVER, maxf(1.2, 1.8 * u), true)
		else:   # Sarawak | Sabah
			for j in q.size() - 1:
				c.draw_dashed_line(q[j], q[j + 1], Color(C_MAROON, 0.6), 1.3, maxf(2.0, 4.0 * u), true)
	for r in _land_px:   # (an islet gets a fine line, or it would be all line)
		c.draw_polyline(_closed(r), C_COAST, maxf(1.2, 1.7 * u) if r.size() > 8 else 1.0, true)
	for t: Array in _texts:
		var sz := _wide.get_string_size(t[0], HORIZONTAL_ALIGNMENT_LEFT, -1, t[2])
		c.draw_set_transform(t[1], t[4])
		c.draw_string(_wide, Vector2(-sz.x * 0.5, -sz.y * 0.5 + _wide.get_ascent(t[2])), t[0], HORIZONTAL_ALIGNMENT_LEFT, -1, t[2], t[3])
		c.draw_set_transform(Vector2.ZERO)
	# small roses where the ring crosses open water, and the great one
	var small := 0
	for n: int in [2, 13, 5, 10, 15, 7]:
		var node := nodes[n]
		if small >= 3 or not Rect2(Vector2.ZERO, s).grow(-_k * 0.9).has_point(node) or not _open_sea(node, _k * 0.75):
			continue
		_draw_rose(node, _k * 0.34, false)
		small += 1
	_draw_rose(rose, _k * 0.74, true)
	# what sails the sea, and what lives in it
	if _k > 30.0:
		for e: Array in SHIPS:
			var at := _p(Vector2(e[0], e[1]))
			if _open_sea(at, _k * 0.8):
				_draw_junk(at, float(e[2]) * maxf(u, 0.62) * 23.0, float(e[3]))
		var sp := _p(SERPENT)
		if _open_sea(sp, _k * 0.6) and Rect2(Vector2.ZERO, s).grow(-_k * 0.8).has_point(sp):
			_draw_serpent(sp, maxf(u, 0.62) * 12.0)
		_draw_scale(_p(SCALE), _k)
	# the sheet was folded in four: the creases show
	for v: bool in [true, false]:
		var a0 := Vector2(roundf(s.x * 0.5), 0) if v else Vector2(0, roundf(s.y * 0.5))
		var a1 := Vector2(roundf(s.x * 0.5), s.y) if v else Vector2(s.x, roundf(s.y * 0.5))
		var o := Vector2(1.5, 0) if v else Vector2(0, 1.5)
		c.draw_line(a0, a1, Color(0.35, 0.22, 0.08, 0.1), 2.0)
		c.draw_line(a0 + o, a1 + o, Color(1.0, 0.97, 0.86, 0.22), 1.0)
	# the skin darkens towards its edges, unevenly
	var e := s.y * 0.2
	var dark := Color(0.34, 0.2, 0.06, 0.34)
	var none := Color(0.34, 0.2, 0.06, 0.0)
	var o: Array[Vector2] = [Vector2.ZERO, Vector2(s.x, 0), s, Vector2(0, s.y)]
	var n: Array[Vector2] = [Vector2(e, e), Vector2(s.x - e, e), s - Vector2(e, e), Vector2(e, s.y - e)]
	for i in 4:
		var j := (i + 1) % 4
		c.draw_polygon(PackedVector2Array([o[i], o[j], n[j], n[i]]), PackedColorArray([dark, dark, none, none]))
	for i in 46:
		var t := rng.randf()
		var side := i % 4
		var at := Vector2(t * s.x, 0.0 if side == 0 else s.y) if side % 2 == 0 else Vector2(0.0 if side == 1 else s.x, t * s.y)
		c.draw_circle(at, rng.randf_range(0.4, 1.3) * _k, Color(0.3, 0.17, 0.05, rng.randf_range(0.03, 0.08)), true, -1.0, true)
	# the border: a band to a degree, red and pale by turns, between two inked lines
	var b := clampf(roundf(_k * 0.1), 4.0, 7.0)
	var d0 := int(floor(WEST))
	for i in range(d0, int(ceil(EAST)) + 1):
		var x0 := _p(Vector2(i, 0)).x
		var col := C_MAROON.darkened(0.1) if i % 2 == 0 else C_PAPER
		c.draw_rect(Rect2(x0, 0, _k, b), col)
		c.draw_rect(Rect2(x0, s.y - b, _k, b), col)
	for i in range(int(floor(_north - s.y / _k)), int(ceil(_north)) + 1):
		var y0 := _p(Vector2(0, i + 1)).y
		var col := C_MAROON.darkened(0.1) if i % 2 == 0 else C_PAPER
		c.draw_rect(Rect2(0, y0, b, _k), col)
		c.draw_rect(Rect2(s.x - b, y0, b, _k), col)
	c.draw_rect(Rect2(b, b, s.x - b * 2.0, s.y - b * 2.0).grow(0.5), Color(C_INK, 0.85), false, 1.0)
	c.draw_rect(Rect2(b, b, s.x - b * 2.0, s.y - b * 2.0).grow(-3.5), Color(C_INK, 0.4), false, 1.0)
	for k in 4:   # a gold stud in every corner
		var at := Vector2(b + 3.0 if k % 2 == 0 else s.x - b - 3.0, b + 3.0 if k < 2 else s.y - b - 3.0)
		c.draw_circle(at, 3.5, C_GOLD.darkened(0.1), true, -1.0, true)
		c.draw_arc(at, 3.5, 0.0, TAU, 12, C_INK, 1.0, true)

static func _closed(r: PackedVector2Array) -> PackedVector2Array:
	var q := r.duplicate()
	if q.size() > 0:
		q.append(q[0])
	return q

## Is there nothing but water for so far round a point of the chart (no land, no name written, no place marked)?
func _open_sea(at: Vector2, clear: float) -> bool:
	for set_: Array[PackedVector2Array] in [_near_px, _land_px]:
		for r in set_:
			for k in 8:
				if r.size() >= 3 and Geometry2D.is_point_in_polygon(at + Vector2.from_angle(TAU * k / 8.0) * clear, r):
					return false
			for v in r:
				if v.distance_squared_to(at) < clear * clear:
					return false
	var box := Rect2(at - Vector2(clear, clear), Vector2(clear, clear) * 2.0)
	for k in _lab.size():
		if _lab[k].intersects(box) or _body(k, 1.35).intersects(box):
			return false
	for t: Array in _texts:
		var sz := _wide.get_string_size(t[0], HORIZONTAL_ALIGNMENT_LEFT, -1, t[2])
		if Rect2(t[1] - sz * 0.5, sz).intersects(box):
			return false
	return true

## A wind rose. The great one has thirty-two points in gold, sea-green and red inside a ring of degrees, with a lily for the
## north; a small one eight plain points.
func _draw_rose(at: Vector2, r: float, great: bool) -> void:
	var c := _sea
	if great:
		c.draw_circle(at, r * 1.02, Color(C_PAPER, 0.75), true, -1.0, true)
		c.draw_arc(at, r * 1.02, 0.0, TAU, 64, C_COAST, 1.2, true)
		c.draw_arc(at, r * 0.9, 0.0, TAU, 64, Color(C_COAST, 0.7), 1.0, true)
		for i in 32:
			var d := Vector2.from_angle(TAU * i / 32.0)
			c.draw_line(at + d * r * 0.9, at + d * r * 1.02, Color(C_COAST, 0.8), 1.0, true)
		c.draw_arc(at, r * 0.96, 0.0, TAU, 64, Color(C_MAROON, 0.35), maxf(1.0, r * 0.05), true)
	# [how many, turned by, how long, how broad, ink]: the shortest points first, the four winds last
	var rows: Array = [[4, PI * 0.25, 0.62, 0.16, C_COAST], [4, 0.0, 1.0, 0.22, C_COAST]]
	if great:
		rows = [[16, TAU / 32.0, 0.5, 0.06, Color("a3362a")], [8, TAU / 16.0, 0.64, 0.1, Color("3f7446")], [4, PI * 0.25, 0.74, 0.15, Color("2f6f78")], [4, 0.0, 0.88, 0.19, C_COAST]]
	for row: Array in rows:
		var count := int(row[0])
		var last := float(row[1]) == 0.0
		for i in count:
			var ang := TAU * i / float(count) - PI * 0.5 + float(row[1])
			var tip := at + Vector2.from_angle(ang) * r * float(row[2])
			var b1 := at + Vector2.from_angle(ang + PI * 0.25) * r * float(row[3])
			var b2 := at + Vector2.from_angle(ang - PI * 0.25) * r * float(row[3])
			var here: Color = C_MAROON if (last and i == 0) else row[4]
			c.draw_colored_polygon(PackedVector2Array([at, tip, b1]), here)
			c.draw_colored_polygon(PackedVector2Array([at, tip, b2]), C_GOLD.lightened(0.25) if great and last else C_PAPER)
			c.draw_polyline(PackedVector2Array([b1, tip, b2]), here.darkened(0.2), 1.0, true)
	c.draw_circle(at, maxf(1.5, r * 0.08), C_GOLD if great else C_COAST, true, -1.0, true)
	c.draw_arc(at, maxf(1.5, r * 0.08), 0.0, TAU, 16, C_COAST, 1.0, true)
	if great:   # the lily of the north, above the ring
		var top := at + Vector2(0, -r * 1.06)
		var m := r * 0.2
		c.draw_colored_polygon(PackedVector2Array([top + Vector2(0, -m * 1.5), top + Vector2(m * 0.32, -m * 0.5), top + Vector2(0, 0), top + Vector2(-m * 0.32, -m * 0.5)]), C_MAROON)
		for sx: float in [-1.0, 1.0]:
			c.draw_polyline(PackedVector2Array([top + Vector2(0, -m * 0.25), top + Vector2(sx * m * 0.55, -m * 0.6), top + Vector2(sx * m * 0.7, -m * 1.05), top + Vector2(sx * m * 0.45, -m * 0.9)]),
				C_MAROON, maxf(1.2, m * 0.16), true)
		c.draw_line(top + Vector2(-m * 0.5, -m * 0.2), top + Vector2(m * 0.5, -m * 0.2), C_COAST, maxf(1.0, m * 0.14), true)

## A hill as the old charts draw it: a hump in ink, shaded on its eastern side.
func _draw_hill(at: Vector2, m: float) -> void:
	var c := _sea
	var peak := at + Vector2(-m * 0.1, -m)
	var hump := PackedVector2Array([at + Vector2(-m, 0), at + Vector2(-m * 0.62, -m * 0.5), peak, at + Vector2(m * 0.5, -m * 0.42), at + Vector2(m * 0.95, 0)])
	c.draw_colored_polygon(hump, Color("e3cf98"))
	c.draw_colored_polygon(PackedVector2Array([peak, at + Vector2(m * 0.5, -m * 0.42), at + Vector2(m * 0.95, 0), at + Vector2(m * 0.1, 0)]), Color("b99a5c", 0.75))
	c.draw_polyline(hump, C_COAST, 1.1, true)
	for k in 3:
		var from := peak.lerp(at + Vector2(m * 0.95, 0), 0.25 + 0.25 * k)
		c.draw_line(from, from + Vector2(-m * 0.22, m * 0.3), Color(C_COAST, 0.6), 1.0, true)

## A tree: a round crown in green on a short stem.
func _draw_tree(at: Vector2, m: float) -> void:
	var c := _sea
	c.draw_line(at, at + Vector2(0, -m * 0.9), C_COAST, 1.0, true)
	c.draw_circle(at + Vector2(0, -m * 1.5), m * 0.8, Color("6f8a45", 0.8), true, -1.0, true)
	c.draw_arc(at + Vector2(0, -m * 1.5), m * 0.8, PI * 0.1, PI * 1.9, 10, Color(C_COAST, 0.7), 1.0, true)

## A junk of the treasure fleet under three matting sails, a pennant at the main. `m` is half its length, `dir` 1 sailing
## east or -1 sailing west.
func _draw_junk(at: Vector2, m: float, dir: float) -> void:
	var c := _sea
	var q := func(x: float, y: float) -> Vector2: return at + Vector2(x * dir, y) * m
	for k in 3:   # the water it rides
		var y := 0.24 + 0.1 * k
		var x0 := -1.25 + 0.3 * k
		var wave := PackedVector2Array()
		for i in 9:
			wave.append(q.call(x0 + i * (2.4 - 0.5 * k) / 8.0, y + (0.035 if i % 2 == 0 else -0.035)))
		c.draw_polyline(wave, Color(C_RIVER.darkened(0.3), 0.55), 1.0, true)
	for mast: Array in [[-0.5, 0.95], [0.08, 1.38], [0.62, 0.82]]:
		var x: float = mast[0]
		var h: float = mast[1]
		c.draw_line(q.call(x, -0.1), q.call(x, -0.16 - h), C_COAST, maxf(1.0, m * 0.035), true)
		var w := h * 0.6
		var top := -0.12 - h * 0.94
		var foot := -0.12 - h * 0.14
		var sail := PackedVector2Array([q.call(x - w * 0.42, top + h * 0.1), q.call(x + w * 0.58, top), q.call(x + w * 0.66, foot), q.call(x - w * 0.48, foot - h * 0.02)])
		c.draw_colored_polygon(sail, Color("c9673c"))
		for k in 5:   # the bamboo battens
			var t := (k + 0.5) / 5.0
			c.draw_line(sail[0].lerp(sail[3], t), sail[1].lerp(sail[2], t), Color("7a3220"), 1.0, true)
		c.draw_polyline(_closed(sail), C_COAST, 1.0, true)
	c.draw_colored_polygon(PackedVector2Array([q.call(0.08, -1.54), q.call(-0.4, -1.47), q.call(0.08, -1.4)]), C_MAROON)
	var hull := PackedVector2Array([q.call(-1.02, -0.44), q.call(-0.64, -0.36), q.call(-0.56, -0.1), q.call(0.6, -0.1), q.call(1.04, -0.32), q.call(0.8, 0.17), q.call(-0.7, 0.17), q.call(-0.88, 0.0)])
	if dir < 0.0:
		hull.reverse()
	c.draw_colored_polygon(hull, Color("8a5a34"))
	c.draw_polyline(PackedVector2Array([q.call(-0.86, -0.02), q.call(-0.5, 0.03), q.call(0.6, 0.03), q.call(0.92, -0.12)]), Color("d9b45c"), maxf(1.0, m * 0.05), true)
	c.draw_polyline(_closed(hull), C_COAST, 1.2, true)
	c.draw_circle(q.call(0.84, -0.06), maxf(1.0, m * 0.05), C_PAPER, true, -1.0, true)   # the eye at the bow, to find the way

## A sea serpent: three coils out of the water, a head with a crest, a forked tail.
func _draw_serpent(at: Vector2, m: float) -> void:
	var c := _sea
	var green := Color("5b7a52")
	for k in 3:
		var mid := at + Vector2((k - 1) * m * 1.5, 0)
		var r := m * (0.62 - 0.08 * k)
		c.draw_arc(mid, r, PI, TAU, 14, green, maxf(2.0, m * 0.3), true)
		c.draw_arc(mid, r + maxf(1.0, m * 0.15), PI, TAU, 14, C_COAST, 1.0, true)
		c.draw_arc(mid, r - maxf(1.0, m * 0.15), PI, TAU, 14, C_COAST, 1.0, true)
		for i in 4:
			var d := Vector2.from_angle(PI + PI * (i + 0.5) / 4.0)
			c.draw_line(mid + d * (r + m * 0.15), mid + d * (r + m * 0.34), Color(C_MAROON, 0.9), 1.0, true)
		c.draw_line(mid + Vector2(-r - m * 0.3, m * 0.05), mid + Vector2(r + m * 0.3, m * 0.05), Color(C_RIVER.darkened(0.3), 0.6), 1.0, true)
	var neck := at + Vector2(-m * 2.55, 0)
	c.draw_polyline(PackedVector2Array([neck + Vector2(0, m * 0.05), neck + Vector2(-m * 0.1, -m * 0.6), neck + Vector2(-m * 0.45, -m * 0.95)]), green, maxf(2.0, m * 0.3), true)
	var head := neck + Vector2(-m * 0.5, -m)
	c.draw_colored_polygon(PackedVector2Array([head + Vector2(m * 0.3, -m * 0.16), head + Vector2(-m * 0.55, -m * 0.02), head + Vector2(-m * 0.5, m * 0.14), head + Vector2(m * 0.25, m * 0.22)]), green)
	c.draw_polyline(PackedVector2Array([head + Vector2(m * 0.3, -m * 0.16), head + Vector2(-m * 0.55, -m * 0.02), head + Vector2(-m * 0.5, m * 0.14), head + Vector2(m * 0.25, m * 0.22)]), C_COAST, 1.0, true)
	c.draw_line(head + Vector2(-m * 0.55, m * 0.06), head + Vector2(-m * 0.85, m * 0.0), C_MAROON, 1.0, true)
	c.draw_circle(head + Vector2(-m * 0.05, 0.0), maxf(1.0, m * 0.06), C_PAPER, true, -1.0, true)
	var tail := at + Vector2(m * 2.3, 0)
	c.draw_polyline(PackedVector2Array([tail, tail + Vector2(m * 0.25, -m * 0.4), tail + Vector2(m * 0.6, -m * 0.5)]), green, maxf(1.5, m * 0.2), true)
	c.draw_line(tail + Vector2(m * 0.6, -m * 0.5), tail + Vector2(m * 0.85, -m * 0.75), green, maxf(1.0, m * 0.12), true)
	c.draw_line(tail + Vector2(m * 0.6, -m * 0.5), tail + Vector2(m * 0.9, -m * 0.4), green, maxf(1.0, m * 0.12), true)

## The scale of leagues: a bar in red and pale by turns, with a pair of dividers standing on it.
func _draw_scale(at: Vector2, deg: float) -> void:
	var c := _sea
	var ln := deg * 3.0
	if not _open_sea(at + Vector2(ln * 0.5, -deg * 0.3), deg * 0.9) or not _open_sea(at + Vector2(ln * 0.15, -deg * 0.3), deg * 0.6) or not _open_sea(at + Vector2(ln * 0.85, -deg * 0.3), deg * 0.6):
		return
	var h := maxf(3.0, deg * 0.09)
	for k in 6:
		c.draw_rect(Rect2(at.x + ln * k / 6.0, at.y, ln / 6.0, h), C_MAROON.darkened(0.1) if k % 2 == 0 else C_PAPER)
	c.draw_rect(Rect2(at.x, at.y, ln, h).grow(0.5), C_COAST, false, 1.0)
	for k in 7:
		c.draw_line(Vector2(at.x + ln * k / 6.0, at.y - h * 0.9), Vector2(at.x + ln * k / 6.0, at.y), C_COAST, 1.0, true)
	var hinge := at + Vector2(ln * 0.5, -deg * 0.78)
	for sx: float in [-1.0, 1.0]:
		var foot := at + Vector2(ln * 0.5 + sx * ln / 6.0, -h * 0.9)
		c.draw_line(hinge, foot, C_COAST, maxf(1.5, deg * 0.045), true)
		c.draw_line(hinge.lerp(foot, 0.25), hinge.lerp(foot, 0.8), C_GOLD.darkened(0.15), maxf(1.0, deg * 0.02), true)
	c.draw_circle(hinge, maxf(2.0, deg * 0.06), C_GOLD.darkened(0.1), true, -1.0, true)
	c.draw_arc(hinge, maxf(2.0, deg * 0.06), 0.0, TAU, 12, C_COAST, 1.0, true)
	c.draw_line(hinge, hinge + Vector2(0, -deg * 0.14), C_COAST, maxf(1.5, deg * 0.045), true)

func _draw_pins() -> void:
	var s := _pins.size
	var c := _pins
	# the frame, over the edge of the sheet: dark wood with a gold fillet
	var fr := StyleBoxFlat.new()
	fr.draw_center = false
	fr.border_color = C_TEAK.darkened(0.4)
	fr.set_border_width_all(6)
	fr.set_corner_radius_all(4)
	fr.anti_aliasing = true
	fr.shadow_color = Color(0, 0, 0, 0.4)
	fr.shadow_size = 7
	c.draw_style_box(fr, Rect2(Vector2.ZERO, s).grow(4.0))
	c.draw_rect(Rect2(Vector2.ZERO, s).grow(1.0), Color(C_GOLD.darkened(0.2), 0.8), false, 1.0)
	if _pt.is_empty():
		return
	# from north to south, so that a banner stands in front of the one behind it; the chosen one last
	var order: Array = range(_pt.size())
	order.sort_custom(func(a: int, b: int) -> bool:
		var ra := 2 if a == sel else (1 if a == hov else 0)
		var rb := 2 if b == sel else (1 if b == hov else 0)
		return _pt[a].y < _pt[b].y if ra == rb else ra < rb)
	for k in _pt.size():   # a name that had to be written away from its place is tied to it
		var r := _lab[k]
		if not r.grow(7.0).intersects(_body(k)):
			var to := _pt[k] - Vector2(0, _r * 0.2)
			var from := to.clamp(r.position, r.end)
			c.draw_line(from, to, Color(C_PAPER, 0.7), 3.5, true)
			c.draw_line(from, to, Color(C_INK, 0.85), 1.3, true)
	for k: int in order:
		_draw_pin(k)
	for k: int in order:
		var on := 2 if k == sel else (1 if k == hov else 0)
		var r := _lab[k]
		c.draw_style_box(_boxes[on], r)
		var asc := font.get_ascent(_fs)
		c.draw_string(font, Vector2(r.position.x + 7.0, r.position.y + (r.size.y - font.get_height(_fs)) * 0.5 + asc), _names[k], HORIZONTAL_ALIGNMENT_LEFT, -1, _fs,
			C_INK if on == 0 else C_MAROON)

## A place is marked the way the charts mark a port: a red ring on the spot, and a flag flying from a teak staff above
## it. The flag is that of the state the place is in today (Negeri), as a small piece of cloth; the chosen place's is
## larger and stands in a gold ring.
func _draw_pin(k: int) -> void:
	var c := _pins
	var p := _pt[k]
	var chosen := k == sel
	var r := _r * _grow(k)
	# its shadow on the chart, and a gold ring round the chosen place
	c.draw_set_transform(p, 0.0, Vector2(1.0, 0.5))
	c.draw_circle(Vector2.ZERO, r * 0.8, Color(0, 0, 0, 0.25), true, -1.0, true)
	if chosen:
		c.draw_arc(Vector2.ZERO, r * 1.55, 0.0, TAU, 32, C_GOLD, 2.5, true)
		c.draw_arc(Vector2.ZERO, r * 1.55 + 2.0, 0.0, TAU, 32, Color(C_COAST, 0.55), 1.0, true)
	c.draw_set_transform(Vector2.ZERO)
	c.draw_circle(p, r * 0.36, C_PAPER, true, -1.0, true)
	c.draw_arc(p, r * 0.36, 0.0, TAU, 16, C_MAROON, maxf(1.5, r * 0.16), true)
	c.draw_circle(p, r * 0.12, C_MAROON, true, -1.0, true)
	var x := p.x - r * POLE
	var top := p.y - r * (1.35 + 1.4 * _fl)   # (the foot of the cloth stays where it is: a larger flag has a taller staff)
	var tex := Negeri.flag(Negeri.of(_ids[k]))
	if tex != null:   # the cloth first: the staff stands before its hoist
		Negeri.cloth(c, tex, Vector2(x, top + r * 0.16), r * FLAG_W * _fl, r * FLAG_W * _fl * 0.5, _t, k * 1.7)
	else:   # a place without a state keeps the old red banner
		var w := r * 1.75
		var h := r * 1.2
		var flag := PackedVector2Array([Vector2(x, top + r * 0.14), Vector2(x + w, top + r * 0.2), Vector2(x + w * 0.72, top + r * 0.14 + h * 0.5), Vector2(x + w, top + h + r * 0.06), Vector2(x, top + h + r * 0.14)])
		c.draw_colored_polygon(flag, C_MAROON)
		flag.append(flag[0])
		c.draw_polyline(flag, C_PAPER, 1.6, true)
	c.draw_line(Vector2(x, p.y - r * 0.1), Vector2(x, top), C_TEAK.darkened(0.25), maxf(2.0, r * 0.22), true)
	c.draw_circle(Vector2(x, top), maxf(1.8, r * 0.2), C_GOLD if chosen else C_GOLD.darkened(0.15), true, -1.0, true)
	c.draw_arc(Vector2(x, top), maxf(1.8, r * 0.2), 0.0, TAU, 10, Color(C_COAST, 0.8), 1.0, true)

# ---------- the outlines ----------

## Turns the lists of numbers below into points once, and scatters the wave marks over the open water.
static func _prepare() -> void:
	if not _land.is_empty():
		return
	_land = _rings(LAND)
	_near = _rings(NEAR)
	_lines = _rings(RIVERS)
	_lines.append_array(_rings(STATE))
	var boxes: Array[Rect2] = []
	var all: Array[PackedVector2Array] = []
	all.append_array(_land)
	all.append_array(_near)
	for r in all:
		var b := Rect2(r[0], Vector2.ZERO)
		for v in r:
			b = b.expand(v)
		boxes.append(b.grow(0.6))
	var j := 0
	var lat := -1.75
	while lat < 10.2:
		var i := 0
		var lon := WEST + 0.5 + (0.75 if j % 2 == 1 else 0.0)
		while lon < EAST - 0.3:
			var h := hash(i * 73 + j * 151 + 7)
			var at := Vector2(lon + (float(h & 255) / 255.0 - 0.5) * 0.8, lat + (float((h >> 8) & 255) / 255.0 - 0.5) * 0.5)
			var wet := (h >> 16) % 5 != 0 and at.distance_to(ROSE) > 1.3   # and not every spot has one
			for q in all.size():
				if not wet:
					break
				if not boxes[q].has_point(at):
					continue
				for off: Vector2 in [Vector2.ZERO, Vector2(0.5, 0), Vector2(-0.5, 0), Vector2(0, 0.38), Vector2(0, -0.38), Vector2(0.35, 0.27), Vector2(-0.35, 0.27), Vector2(0.35, -0.27), Vector2(-0.35, -0.27)]:
					if Geometry2D.is_point_in_polygon(at + off, all[q]):
						wet = false
						break
			if wet:
				_waves.append(at)
			lon += 1.5
			i += 1
		lat += 1.05
		j += 1

static func _rings(lists: Array) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for l: Array in lists:
		var r := PackedVector2Array()
		for i in range(0, l.size() - 1, 2):
			r.append(Vector2(l[i], l[i + 1]))
		out.append(r)
	return out

# Coasts and borders, as longitude, latitude, longitude, latitude... Simplified from Natural Earth 1:10m
# (naturalearthdata.com, public domain): Malaysia; then its neighbours within the chart (Sumatra, southern Thailand,
# Kalimantan, Brunei, Singapore, the Riau and Natuna islands, the tips of Vietnam, Palawan and Sulawesi), cut off
# just outside the frame; the Sabah-Sarawak boundary; and the Baram, Rajang, Pahang and Perak rivers. The last
# river, the Kinabatangan, is not in that data and is drawn by hand.
const LAND := [
	[117.57, 4.16, 117.44, 4.19, 117.22, 4.35, 117.16, 4.33, 116.8, 4.33, 116.71, 4.37, 116.58, 4.33, 116.53, 4.4, 116.49, 4.32, 116.39, 4.29,
		116.31, 4.38, 116.13, 4.38, 116.02, 4.27, 115.84, 4.39, 115.82, 4.28, 115.65, 4.17, 115.62, 4.04, 115.54, 3.9, 115.59, 3.86, 115.55, 3.61,
		115.6, 3.44, 115.52, 3.36, 115.48, 3.21, 115.52, 3.16, 115.46, 3.03, 115.31, 2.99, 115.24, 3.04, 115.07, 2.83, 115.06, 2.61, 115.16, 2.59,
		115.21, 2.51, 115.13, 2.48, 114.92, 2.3, 114.78, 2.25, 114.75, 2.15, 114.78, 2.04, 114.85, 2.02, 114.83, 1.9, 114.67, 1.82, 114.67, 1.69,
		114.5, 1.44, 114.4, 1.5, 114.16, 1.42, 114.05, 1.47, 113.91, 1.44, 113.81, 1.34, 113.65, 1.23, 113.5, 1.31, 113.4, 1.29, 113.32, 1.35,
		113.09, 1.43, 112.96, 1.42, 113.02, 1.54, 112.85, 1.58, 112.77, 1.55, 112.47, 1.57, 112.18, 1.45, 112.18, 1.37, 112.1, 1.15, 111.91, 1.11,
		111.82, 1.01, 111.66, 1.03, 111.54, 1, 111.35, 1.01, 111.2, 1.08, 110.85, 1, 110.78, 0.91, 110.55, 0.85, 110.42, 0.91, 110.35, 0.99,
		110.26, 0.99, 110.17, 1.17, 110.09, 1.19, 109.98, 1.29, 109.93, 1.38, 109.84, 1.4, 109.64, 1.64, 109.64, 1.78, 109.55, 1.81, 109.53, 1.89,
		109.65, 2.08, 109.65, 1.94, 109.73, 1.84, 109.89, 1.76, 109.93, 1.69, 110.25, 1.71, 110.29, 1.67, 110.34, 1.8, 110.37, 1.72, 110.52, 1.72,
		110.47, 1.62, 110.6, 1.6, 110.73, 1.55, 110.84, 1.57, 110.97, 1.5, 111.15, 1.37, 111.01, 1.56, 111.04, 1.68, 111.14, 1.68, 111.1, 1.77,
		111.21, 2.07, 111.27, 2.15, 111.18, 2.15, 111.21, 2.39, 111.25, 2.44, 111.37, 2.34, 111.45, 2.37, 111.4, 2.48, 111.52, 2.49, 111.42, 2.54,
		111.44, 2.68, 111.67, 2.84, 112.01, 2.89, 112.73, 3.07, 113.01, 3.16, 113.07, 3.28, 113.28, 3.48, 113.43, 3.75, 113.74, 4, 113.95, 4.27,
		114, 4.6, 114.25, 4.48, 114.28, 4.26, 114.42, 4.26, 114.48, 4.14, 114.59, 4.02, 114.67, 4.04, 114.77, 4.13, 114.82, 4.26, 114.78, 4.28,
		114.85, 4.42, 114.78, 4.5, 114.75, 4.74, 114.95, 4.82, 114.98, 4.89, 115.03, 4.82, 115.04, 4.62, 115.11, 4.38, 115.32, 4.31, 115.36, 4.33,
		115.27, 4.47, 115.27, 4.64, 115.21, 4.83, 115.15, 4.91, 115.2, 4.95, 115.36, 4.9, 115.56, 5.07, 115.61, 5.21, 115.49, 5.22, 115.36, 5.32,
		115.4, 5.42, 115.55, 5.54, 115.59, 5.62, 115.67, 5.53, 115.85, 5.56, 115.92, 5.75, 116.05, 5.84, 116.14, 6.07, 116.11, 6.13, 116.29, 6.28,
		116.35, 6.38, 116.5, 6.5, 116.65, 6.72, 116.67, 6.88, 116.78, 7.03, 116.83, 6.97, 116.86, 6.82, 116.78, 6.63, 116.82, 6.58, 116.97, 6.71,
		117.06, 6.85, 117.03, 6.91, 117.14, 7, 117.26, 6.94, 117.23, 6.84, 117.31, 6.63, 117.44, 6.55, 117.53, 6.62, 117.56, 6.54, 117.64, 6.52,
		117.74, 6.39, 117.72, 6.25, 117.6, 6.2, 117.67, 5.99, 117.49, 5.89, 117.77, 5.91, 117.88, 5.95, 118.02, 6.06, 118.13, 5.86, 118.06, 5.81,
		117.91, 5.78, 117.96, 5.69, 118.13, 5.69, 118.16, 5.79, 118.26, 5.83, 118.41, 5.8, 118.59, 5.68, 118.74, 5.55, 118.92, 5.45, 118.95, 5.39,
		119.01, 5.44, 119.09, 5.41, 119.2, 5.44, 119.27, 5.36, 119.27, 5.2, 119.16, 5.11, 118.68, 4.94, 118.58, 4.97, 118.51, 4.93, 118.36, 5.04,
		118.22, 4.97, 118.14, 4.88, 118.22, 4.76, 118.33, 4.65, 118.49, 4.58, 118.65, 4.44, 118.54, 4.36, 118.14, 4.3, 118, 4.23, 117.89, 4.26,
		117.73, 4.35, 117.67, 4.43, 117.61, 4.38, 117.65, 4.28],
	[100.13, 6.44, 100.17, 6.57, 100.17, 6.7, 100.28, 6.69, 100.32, 6.58, 100.39, 6.52, 100.65, 6.45, 100.71, 6.49, 100.81, 6.41, 100.82, 6.26,
		100.97, 6.27, 101.08, 6.25, 101.05, 6.13, 101.09, 6.09, 101.07, 5.92, 101.02, 5.9, 100.97, 5.78, 101.11, 5.64, 101.23, 5.7, 101.25, 5.79,
		101.53, 5.91, 101.63, 5.86, 101.65, 5.78, 101.8, 5.74, 101.91, 5.86, 101.96, 6.01, 102.06, 6.09, 102.07, 6.26, 102.16, 6.2, 102.2, 6.23,
		102.38, 6.13, 102.5, 5.9, 102.7, 5.71, 102.88, 5.57, 102.96, 5.54, 103.12, 5.38, 103.45, 4.8, 103.47, 4.55, 103.45, 4.49, 103.49, 4.34,
		103.45, 4.18, 103.4, 4.12, 103.44, 3.98, 103.34, 3.76, 103.4, 3.6, 103.48, 3.51, 103.43, 3.37, 103.46, 3.2, 103.43, 2.96, 103.47, 2.85,
		103.64, 2.67, 103.77, 2.62, 103.84, 2.46, 103.95, 2.34, 103.97, 2.21, 104.12, 1.95, 104.14, 1.85, 104.2, 1.8, 104.26, 1.64, 104.29, 1.45,
		104.28, 1.37, 104.11, 1.38, 104.01, 1.55, 103.97, 1.42, 103.84, 1.48, 103.68, 1.44, 103.52, 1.27, 103.45, 1.36, 103.37, 1.54, 103.04, 1.72,
		102.93, 1.75, 102.8, 1.86, 102.72, 1.85, 102.49, 2.09, 102.19, 2.22, 101.93, 2.42, 101.87, 2.39, 101.78, 2.58, 101.54, 2.66, 101.4, 2.82,
		101.29, 2.85, 101.28, 2.91, 101.37, 3, 101.3, 3.27, 101.11, 3.47, 101.04, 3.62, 100.81, 3.79, 100.85, 3.85, 100.72, 3.87, 100.72, 3.99,
		100.8, 3.99, 100.78, 4.09, 100.63, 4.16, 100.57, 4.32, 100.63, 4.53, 100.6, 4.57, 100.58, 4.85, 100.45, 4.91, 100.36, 5.08, 100.41, 5.13,
		100.43, 5.3, 100.39, 5.38, 100.34, 5.67, 100.38, 5.81, 100.35, 6.01, 100.25, 6.22, 100.17, 6.29],
	[117.28, 7.31, 117.25, 7.18, 117.15, 7.17, 117.07, 7.1, 117.06, 7.27, 117.16, 7.34],
	[99.92, 6.33, 99.81, 6.32, 99.73, 6.26, 99.72, 6.35, 99.65, 6.44, 99.79, 6.42, 99.85, 6.47],
	[111.37, 2.36, 111.31, 2.45, 111.32, 2.78, 111.38, 2.7, 111.38, 2.52, 111.41, 2.39],
	[100.34, 5.42, 100.29, 5.26, 100.2, 5.3, 100.19, 5.46],
	[117.64, 4.22, 117.7, 4.27, 117.91, 4.16, 117.7, 4.16],
	[118.6, 4.64, 118.57, 4.6, 118.35, 4.67, 118.48, 4.69],
	[104.16, 2.71, 104.13, 2.79, 104.19, 2.89, 104.22, 2.79],
	[117.02, 7.29, 116.89, 7.23, 116.9, 7.29, 117, 7.36],
	[115.26, 5.32, 115.16, 5.25, 115.24, 5.39],
	[117.51, 6.67, 117.35, 6.65, 117.44, 6.7],
]
const NEAR := [
	[109.65, 2.08, 109.53, 1.89, 109.55, 1.81, 109.64, 1.78, 109.64, 1.64, 109.84, 1.4, 109.93, 1.38, 109.98, 1.29, 110.09, 1.19, 110.17, 1.17,
		110.26, 0.99, 110.35, 0.99, 110.42, 0.91, 110.55, 0.85, 110.78, 0.91, 110.85, 1, 111.2, 1.08, 111.35, 1.01, 111.54, 1, 111.66, 1.03,
		111.82, 1.01, 111.91, 1.11, 112.1, 1.15, 112.18, 1.37, 112.18, 1.45, 112.47, 1.57, 112.77, 1.55, 112.85, 1.58, 113.02, 1.54, 112.96, 1.42,
		113.09, 1.43, 113.32, 1.35, 113.4, 1.29, 113.5, 1.31, 113.65, 1.23, 113.81, 1.34, 113.91, 1.44, 114.05, 1.47, 114.16, 1.42, 114.4, 1.5,
		114.5, 1.44, 114.67, 1.69, 114.67, 1.82, 114.83, 1.9, 114.85, 2.02, 114.78, 2.04, 114.75, 2.15, 114.78, 2.25, 114.92, 2.3, 115.13, 2.48,
		115.21, 2.51, 115.16, 2.59, 115.06, 2.61, 115.07, 2.83, 115.24, 3.04, 115.31, 2.99, 115.46, 3.03, 115.52, 3.16, 115.48, 3.21, 115.52, 3.36,
		115.6, 3.44, 115.55, 3.61, 115.59, 3.86, 115.54, 3.9, 115.62, 4.04, 115.65, 4.17, 115.82, 4.28, 115.84, 4.39, 116.02, 4.27, 116.13, 4.38,
		116.31, 4.38, 116.39, 4.29, 116.49, 4.32, 116.53, 4.4, 116.58, 4.33, 116.71, 4.37, 116.8, 4.33, 117.16, 4.33, 117.22, 4.35, 117.44, 4.19,
		117.57, 4.16, 117.37, 4.17, 117.4, 4.1, 117.83, 3.7, 117.55, 3.66, 117.47, 3.79, 117.52, 3.63, 117.09, 3.65, 117.45, 3.43, 117.35, 3.18,
		117.62, 3.09, 117.56, 2.98, 117.69, 2.97, 117.54, 2.93, 117.74, 2.9, 117.63, 2.81, 117.78, 2.76, 118.09, 2.26, 117.9, 2.05, 117.74, 2.04,
		119, 0.96, 118.8, 0.8, 118.57, 0.8, 118.07, 0.93, 117.9, 1.08, 118.03, 0.86, 117.81, 0.81, 117.47, 0.11, 117.44, -0.53, 117.6, -0.42,
		117.54, -0.69, 117.62, -0.79, 117.34, -0.9, 117.28, -0.81, 117.02, -1.2, 116.82, -1.26, 116.72, -1.12, 116.76, -1.37, 116.22, -1.79,
		116.38, -1.77, 116.46, -2, 110.11, -2, 109.9, -1.83, 110.07, -1.43, 109.92, -1.1, 109.49, -0.85, 109.27, -0.85, 109.26, -0.67, 109.47, -0.74,
		109.17, -0.56, 109.05, -0.25, 109.22, -0.24, 109.16, 0.03, 109.3, 0.01, 108.92, 0.34, 108.86, 0.83, 108.98, 1, 108.93, 1.18, 109.35, 1.81,
		109.34, 1.94],
	[104.6, -2, 100.88, -2, 100.57, -1.33, 100.41, -1.26, 100.3, -0.82, 99.81, -0.29, 99.75, -0.03, 99.14, 0.27, 98.75, 1.54, 98.82, 1.68,
		98.3, 2.04, 98.3, 4.09, 99.75, 3.18, 99.98, 2.95, 99.95, 2.7, 100.05, 2.73, 100.13, 2.53, 100.2, 2.71, 100.38, 2.36, 100.9, 1.89,
		100.81, 2.25, 101.05, 2.29, 101.3, 2.05, 101.43, 1.71, 101.78, 1.64, 102.12, 1.39, 102.19, 1.07, 102.46, 0.77, 102.88, 0.73, 103.06, 0.56,
		103.07, 0.44, 102.72, 0.26, 103.36, 0.54, 103.65, 0.35, 103.79, -0.01, 103.59, -0.01, 103.41, -0.22, 103.59, -0.42, 103.35, -0.7,
		103.84, -1.03, 104.38, -1.03, 104.54, -1.76, 104.48, -1.88, 104.64, -1.92],
	[99.69, 6.88, 99.75, 7.13, 99.61, 7.14, 99.51, 7.38, 99.47, 7.28, 99.34, 7.38, 99.27, 7.62, 99.12, 7.77, 99.03, 7.72, 99.06, 7.86,
		98.91, 8.05, 98.75, 8.07, 98.66, 8.38, 98.45, 8.33, 98.39, 8.14, 98.3, 8.21, 98.3, 8.93, 98.51, 9.84, 98.73, 10.3, 99.16, 10.3, 99.24, 10.21,
		99.14, 9.79, 99.32, 9.39, 99.26, 9.23, 99.85, 9.29, 99.96, 8.64, 100.27, 8.32, 100.57, 7.23, 100.44, 7.29, 100.31, 7.76, 100.14, 7.7,
		100.3, 7.34, 101, 6.86, 101.35, 6.88, 101.32, 6.95, 101.57, 6.83, 102.07, 6.26, 102.06, 6.09, 101.96, 6.01, 101.91, 5.86, 101.8, 5.74,
		101.65, 5.78, 101.63, 5.86, 101.53, 5.91, 101.25, 5.79, 101.23, 5.7, 101.11, 5.64, 100.97, 5.78, 101.02, 5.9, 101.07, 5.92, 101.09, 6.09,
		101.05, 6.13, 101.08, 6.25, 100.97, 6.27, 100.82, 6.26, 100.81, 6.41, 100.71, 6.49, 100.65, 6.45, 100.39, 6.52, 100.32, 6.58, 100.28, 6.69,
		100.17, 6.7, 100.17, 6.57, 100.13, 6.44],
	[104.54, 10.3, 106.45, 10.3, 106.8, 10.16, 106.64, 9.97, 106.37, 10.16, 106.7, 9.9, 106.61, 9.82, 106.14, 10.23, 106.58, 9.65, 106.4, 9.54,
		105.84, 9.98, 106.2, 9.54, 106.19, 9.37, 105.54, 9.13, 105.1, 8.63, 104.86, 8.57, 104.75, 8.59, 104.91, 8.69, 104.92, 8.81, 104.77, 8.82,
		104.84, 9.56, 104.89, 9.85, 105.09, 10, 104.8, 10.21, 104.61, 10.15],
	[120.6, 0.82, 120.6, 0.53, 120.27, 0.38, 120, -0.21, 120.09, -0.66, 120.24, -0.89, 120.5, -0.98, 120.6, -1.26, 120.6, -2, 119.22, -2,
		119.34, -1.97, 119.37, -1.83, 119.33, -1.21, 119.73, -0.63, 119.85, -0.87, 119.79, -0.11, 119.64, -0.05, 119.68, 0.03, 119.83, -0.09,
		119.89, 0.07, 119.79, 0.24, 120.28, 0.99, 120.35, 0.86],
	[118.99, 10.3, 119.33, 10.3, 119.2, 10.06, 118.75, 9.89, 118.78, 9.73, 118.5, 9.31, 118.13, 9.13, 118.01, 8.89, 117.2, 8.33, 117.29, 8.64,
		117.66, 9.06, 118.13, 9.34],
	[114, 4.6, 114.53, 4.69, 115.06, 5.05, 114.98, 4.89, 114.95, 4.82, 114.75, 4.74, 114.78, 4.5, 114.85, 4.42, 114.78, 4.28, 114.82, 4.26,
		114.77, 4.13, 114.67, 4.04, 114.59, 4.02, 114.48, 4.14, 114.42, 4.26, 114.28, 4.26, 114.25, 4.48],
	[106.16, -2, 105.13, -2, 105.38, -1.82, 105.35, -1.65, 105.46, -1.56, 105.59, -1.53, 105.65, -1.71, 105.81, -1.79, 105.72, -1.52,
		105.88, -1.49, 106.05, -1.59],
	[99.25, -1.77, 98.88, -1.68, 98.59, -1.2, 98.66, -0.96, 98.88, -0.91, 99.27, -1.6],
	[108.41, 3.87, 108.32, 3.68, 108.17, 3.65, 108.09, 3.7, 108.25, 3.81, 108.06, 3.86, 107.98, 4.01, 108.22, 4.24],
	[103.05, 0.78, 103.01, 0.69, 102.85, 0.8, 102.56, 0.78, 102.41, 0.87, 102.5, 0.97, 102.56, 1.13],
	[115.03, 4.82, 115.15, 4.91, 115.21, 4.83, 115.27, 4.64, 115.27, 4.47, 115.36, 4.33, 115.32, 4.31, 115.11, 4.38, 115.04, 4.62],
	[101.78, 1.95, 101.58, 1.71, 101.39, 1.93, 101.44, 2.06, 101.68, 2.11],
	[105.01, -0.28, 104.54, -0.27, 104.44, -0.18, 104.52, -0.09, 104.62, -0],
	[102.45, 1.1, 102.46, 0.96, 102.33, 0.96, 102.24, 1.22, 102.22, 1.41, 102.29, 1.4, 102.47, 1.24],
	[104.65, 0.92, 104.48, 0.86, 104.45, 1.06, 104.25, 1.02, 104.4, 1.2, 104.59, 1.22],
	[102.51, 1.28, 102.06, 1.51, 102.01, 1.62, 102.49, 1.49],
	[104.59, -0.45, 104.51, -0.61, 104.36, -0.66, 104.34, -0.54, 104.26, -0.48, 104.32, -0.36, 104.47, -0.33],
	[109.78, -1.13, 109.48, -1.3, 109.45, -1, 109.76, -1.03],
	[103.17, 0.88, 102.65, 1.01, 102.8, 1.16],
	[98.3, 7.77, 98.3, 8.19, 98.44, 8.07, 98.44, 7.89],
	[104, 1.38, 103.84, 1.27, 103.65, 1.31, 103.8, 1.45],
	[117.09, 7.87, 117, 7.82, 116.95, 7.93, 116.96, 8.06, 117.08, 8.07],
	[120.25, 5.25, 120.23, 5.13, 120.12, 5.22, 119.83, 5.05, 120.2, 5.35],
	[100.08, 9.55, 99.95, 9.42, 99.93, 9.57],
]
const STATE := [
	[115.64, 4.15, 115.67, 4.32, 115.59, 4.39, 115.56, 4.57, 115.66, 4.82, 115.64, 4.94, 115.42, 4.96],
]
const RIVERS := [
	[115.47, 3.45, 115.37, 3.33, 115.39, 3.25, 115.18, 3.17, 114.96, 3, 114.84, 2.98, 114.79, 3.33, 114.69, 3.37, 114.61, 3.34, 114.56, 3.44,
		114.43, 3.5, 114.41, 3.78, 114.46, 3.91, 114.43, 4.01, 114.29, 4.11, 114.33, 4.17, 114.27, 4.44, 114, 4.6],
	[111.68, 2.29, 111.62, 2.17, 111.57, 2.2, 111.51, 2.15, 111.47, 2.18, 111.45, 2.14, 111.38, 2.16],
	[113.8, 2.71, 113.66, 2.54, 113.08, 2.26, 113.15, 2.21, 113.07, 2.19, 113.06, 2.06, 112.99, 2.02, 112.37, 2.03, 112.17, 2.08, 112.1, 2.14,
		111.97, 2.14, 111.81, 2.29, 111.8, 2.23, 111.68, 2.29],
	[102.79, 4.44, 102.5, 4.52, 102.39, 4.36, 102.32, 4.1, 102.34, 3.99, 102.42, 3.95, 102.42, 3.8, 102.37, 3.72, 102.43, 3.64, 102.4, 3.58,
		102.45, 3.33, 102.52, 3.33, 102.65, 3.52, 103.05, 3.45, 103.25, 3.54, 103.45, 3.5],
	[101.68, 5.7, 101.62, 5.83, 101.43, 5.8, 101.35, 5.44, 101.25, 5.35, 101.18, 5.37, 101.16, 5.28, 100.98, 5.03, 100.89, 4.34, 100.93, 4.18,
		101.02, 4.07, 100.95, 3.94, 100.87, 3.98, 100.87, 4.02],
	[118.38, 5.63, 118.29, 5.51, 118.2, 5.49, 117.95, 5.41, 117.82, 5.47, 117.6, 5.33, 117.45, 5.22, 117.2, 5.3, 116.97, 5.27, 116.75, 5.1],
]
