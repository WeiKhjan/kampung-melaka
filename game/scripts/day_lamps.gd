class_name DayLamps
extends RefCounted
## Which lamps of the kampung are lit just now, and which kitchens smoke: one house after another and not all at once.
##
## How bright a lamp is at an hour is the sky's business, as it always was (DaySky: night_glow). Here is only whether
## that house's lamps are lit yet. Two small pictures of the land carry it to the drawing, so that no house needs a
## material of its own and nothing is drawn that was not drawn before:
##   lit_tex    four dots to a tile. R: are the lamps of the building that stands here lit (0..1); G: how much its
##              kitchen (or its incense, its furnace) smokes. Read by the windows and lanterns, the glow in the air before them and the smoke
##   dusk_tex   one dot to a tile: how much of the lamplight that lies here at night is there already
## Both are white wherever nothing has been painted: a short run and a review with the scenes off look as they always did.
##
## Lamps are out from the afternoon on. People light them (DayLife); one that nobody has come to by its own hour (due)
## is lit from inside. Nothing of it is saved: who loads a game at dusk finds lit what is due by then.

const PX := 4                 # dots to a tile
const FADE := 1.5             # seconds from the match to the full light
const OUT := [0.40, 0.44]     # the lamps go out between these two, unseen: nothing glows at that hour
const FIRST := 0.482          # the first lamp may be lit...
const DUE := [0.512, 0.562]   # ...and each is lit by an hour of its own between these two, whoever has or has not come
const LATE := ["warung", "gerai", "ikan_bakar", "kedai_tuak"]   # they cook by lamplight as well
const SMOKE := 0.95           # how thick the smoke of a kitchen is at its fullest (Fx)
# a kitchen's day: the fire is kindled at an hour of the house's own, smokes well while it catches, and smoulders on
const MORNING := [0.952, 0.062]   # the first, and how long after it the last
const EVENING := [0.452, 0.05]
const FULL := 0.062           # how long it smokes well
const EMBERS := 0.17          # what is left of it by day

static var lit_tex: ImageTexture
static var dusk_tex: ImageTexture
static var _lit_im: Image
static var _dusk_im: Image

var g: Game
var on := false
var glow := {}         # uid -> [now, to]: how far its lamps are lit
var at := {}           # uid -> the hour of the day it was lit this evening (checks)
var _turn := {}        # uid -> its turn of an evening, 0 the first, 1 the last (one after another, in no order that shows)
var _smoke := {}       # uid -> what is painted
var _burns := {}       # uid -> true: only incense; false: a kitchen, a furnace. Those that smoke
var _feast := false    # a feast is kept today: more is cooked, more incense burnt
var _feast_day := -1
var _sig := 0
var _t := 0.0
var _all := PackedFloat32Array()    # lamplight on each tile with every lamp lit...
var _now := PackedFloat32Array()    # ...and as it is
var _dirty := false
var _out := {}         # those put out already
var _dark := false     # the lamps are out for the evening to come
var paints := 0

static func _make() -> void:
	if lit_tex != null:
		return
	_lit_im = Image.create(Terrain.N * PX, Terrain.N * PX, false, Image.FORMAT_RG8)
	_dusk_im = Image.create(Terrain.N, Terrain.N, false, Image.FORMAT_R8)
	_lit_im.fill(Color.WHITE)
	_dusk_im.fill(Color.WHITE)
	lit_tex = ImageTexture.create_from_image(_lit_im)
	dusk_tex = ImageTexture.create_from_image(_dusk_im)

## Hands the two pictures to a material.
static func bind(m: ShaderMaterial) -> void:
	_make()
	m.set_shader_parameter("lit_map", lit_tex)
	m.set_shader_parameter("dusk_map", dusk_tex)
	m.set_shader_parameter("map_size", float(Terrain.N))

func _init(game: Game) -> void:
	g = game
	_make()
	_white()

## Everything lit, every kitchen as it always was.
func _white() -> void:
	_lit_im.fill(Color.WHITE)
	_dusk_im.fill(Color.WHITE)
	lit_tex.update(_lit_im)
	dusk_tex.update(_dusk_im)
	glow.clear()
	_smoke.clear()
	at.clear()
	_sig = 0
	_dark = false

func clear() -> void:
	_white()

## A number of this building's own, the same every day of a kampung (0..1).
static func own(b: Game.Bld, k: int) -> float:
	return float(posmod(hash(Vector3i(b.i * 7 + b.uid * 31, b.j, k)), 1000)) / 1000.0

static func glows(b: Game.Bld) -> bool:
	return b.id != "jalan" and _lamp(b) > 0.0 and (Game.glow_of(b.id) > 0.0 or not D.flat(b.id))

static func _lamp(b: Game.Bld) -> float:
	var decor := ModelsDecor.CATALOGUE.has(b.id)
	return Look.LAMP.get(b.id, minf(1.0, float(ModelsDecor.CATALOGUE[b.id].get("glow", 0.0)) * 0.6) if decor else 0.5)

## By this hour its lamps are lit, whoever has come.
func due(b: Game.Bld) -> float:
	return lerpf(DUE[0], DUE[1], float(_turn.get(b.uid, 1.0)))

## Are this building's lamps lit (or being lit)?
func lit(b: Game.Bld) -> bool:
	return not glow.has(b.uid) or float(glow[b.uid][1]) > 0.5

## Somebody has put a light to them.
func light(b: Game.Bld) -> void:
	if glow.has(b.uid) and float(glow[b.uid][1]) < 0.5:
		glow[b.uid][1] = 1.0
		at[b.uid] = g.sky.t

func tick(dt: float, runs: bool) -> void:
	if not runs:
		if on:
			on = false
			_white()
		return
	on = true
	_t -= dt
	if _t > 0.0:
		return
	var step := 0.12 - _t
	_t = 0.12
	var t := g.sky.t
	if _feast_day != g.day:
		_feast_day = g.day
		_feast = g.fest != null and not g.fest.on_day(g.day).is_empty()
	var sig := g.blds.size()
	for b in g.blds:
		sig = (sig * 31 + b.uid * 7 + b.i * 41 + b.j * 1291 + b.lvl) & 0xffffffff
	if sig != _sig:
		_sig = sig
		_survey()
	# out for the evening to come, a few at a time (nothing glows at that hour, so nobody sees them go out); whoever comes
	# later in the evening finds lit what is due by then
	if t > OUT[0] and t < DUE[1] and not _dark:
		_dark = true
		at.clear()
		_out = {}
		if t >= OUT[1]:
			for b in g.blds:
				if glow.has(b.uid):
					glow[b.uid] = [1.0, 1.0] if t > FIRST and due(b) < t else [0.0, 0.0]
			_sig = 0   # all of it is painted anew at the next look
	elif _dark and (t > 0.62 or t < 0.3):
		_dark = false
	var going := _dark and t < OUT[1] + 0.004
	var changed := false
	for b in g.blds:
		var e: Array = glow.get(b.uid, [])
		if not e.is_empty():
			if going and not _out.has(b.uid) and (float(_turn.get(b.uid, 0.0)) <= (t - OUT[0]) / (OUT[1] - OUT[0])):
				_out[b.uid] = true
				_shed(b, -float(e[0]))
				e[0] = 0.0
				e[1] = 0.0
				_paint(b)
				changed = true
			if _dark and t + 0.06 * g.sky.rain_strength >= due(b) and float(e[1]) < 0.5:
				light(b)
			var was: float = e[0]
			if was != float(e[1]):
				e[0] = move_toward(was, e[1], step / FADE)
				_shed(b, float(e[0]) - was)
				_paint(b)
				changed = true
		if _burns.has(b.uid):
			var h := hearth(b, t)
			if absf(h - float(_smoke.get(b.uid, -1.0))) > 0.02 or (h == 0.0 and float(_smoke.get(b.uid, 1.0)) != 0.0):
				_smoke[b.uid] = h
				_paint(b)
				changed = true
	if changed or _dirty:
		if _dirty:
			for k in _all.size():
				_dot(k)
		_dirty = false
		lit_tex.update(_lit_im)
		dusk_tex.update(_dusk_im)

## How near it is to a meal (0..1): fires are made up for breakfast and supper.
static func meal(t: float) -> float:
	return maxf(1.0 - smoothstep(0.03, 0.12, minf(absf(t - 0.04), 1.0 - t)), 1.0 - smoothstep(0.03, 0.14, absf(t - 0.52)))

## How much this kitchen smokes at an hour (a share of SMOKE). The homes one after another; whatever cooks or burns
## for a living all day, more at meals and on a feast day, next to nothing by night; incense by hours of its own.
func hearth(b: Game.Bld, t: float) -> float:
	if b.id != "rumah" and b.id != "rumah_panjang":
		var night := smoothstep(0.6, 0.68, t) * (1.0 - smoothstep(0.93, 0.98, t))
		var more := 0.25 if _feast else 0.0
		if _burns.get(b.uid, false):   # incense: most of it morning and evening, a stick or two through the night
			return minf(1.0, lerpf(lerpf(0.85, 1.0, meal(t)), 0.8, night) + more)
		return minf(1.0, lerpf(lerpf(0.8, 1.0, meal(t)), 0.6 if b.id in LATE else 0.15, night) + more)
	if b.res <= 0:
		return 0.0
	var a := (t if t > 0.5 else t + 1.0) - (float(MORNING[0]) + float(MORNING[1]) * own(b, 1))
	var e := t - (float(EVENING[0]) + float(EVENING[1]) * own(b, 2))
	if t > 0.9 or t < 0.3:
		return smoothstep(0.0, 0.008, a) * lerpf(1.0, EMBERS, smoothstep(FULL, FULL + 0.05, a))
	if t < EVENING[0]:
		return EMBERS
	return lerpf(EMBERS, 0.85, smoothstep(0.0, 0.008, e)) * (1.0 - smoothstep(FULL, FULL + 0.07, e))

func _survey() -> void:
	var n := Terrain.N
	_all.resize(n * n)
	_now.resize(n * n)
	_all.fill(0.0)
	_now.fill(0.0)
	_lit_im.fill(Color.WHITE)
	var had := glow
	glow = {}
	for b in g.blds:
		if glows(b):
			glow[b.uid] = had.get(b.uid, [1.0, 1.0] if not _dark or g.sky.t > FIRST or g.sky.t < OUT[1] else [0.0, 0.0])
			_shed(b, 1.0, true)
			_shed(b, glow[b.uid][0])
	var row: Array = g.blds.filter(func(b: Game.Bld) -> bool: return glow.has(b.uid))
	row.sort_custom(func(x: Game.Bld, y: Game.Bld) -> bool: return own(x, 3) < own(y, 3))
	_turn.clear()
	for k in row.size():
		_turn[row[k].uid] = float(k) / maxf(1.0, row.size() - 1.0)
	_burns.clear()
	for b in g.blds:
		var model: Mesh = b.mesh.mesh if b.mesh != null else null
		if Fx.SMOKE.has(b.id) or model != null and model.has_meta(&"smoke"):
			_burns[b.uid] = not Fx.SMOKE.has(b.id) and Smoke.prays(model)
		if glow.has(b.uid) or _burns.has(b.uid):
			_smoke[b.uid] = hearth(b, g.sky.t) if _burns.has(b.uid) else 0.0
			_fill(b)
	_dirty = true

## This building's part of the lamplight round about (the same as Look._paint_buildings lays there).
func _shed(b: Game.Bld, k: float, whole := false) -> void:
	var lamp := _lamp(b) * k
	var n := Terrain.N
	for j in range(maxi(b.j - 2, 0), mini(b.j + b.d() + 2, n)):
		for i in range(maxi(b.i - 2, 0), mini(b.i + b.w() + 2, n)):
			var dx := maxi(maxi(b.i - i, i - b.i - b.w() + 1), 0)
			var dy := maxi(maxi(b.j - j, j - b.j - b.d() + 1), 0)
			var add := lamp * float(Look.LAMP_FALLOFF[maxi(dx, dy)]) * (0.7 if dx > 0 and dy > 0 else 1.0)
			if whole:
				_all[j * n + i] += add
			else:
				_now[j * n + i] += add
				if not _dirty:
					_dot(j * n + i)

func _dot(k: int) -> void:
	var v := 1.0 if _all[k] < 0.001 else clampf(_now[k] / _all[k], 0.0, 1.0)
	_dusk_im.set_pixel(k % Terrain.N, k / Terrain.N, Color(v, v, v))

func _colour(b: Game.Bld) -> Color:
	return Color(float(glow[b.uid][0]) if glow.has(b.uid) else 1.0, float(_smoke.get(b.uid, 1.0)), 0.0)

func _fill(b: Game.Bld) -> void:
	_lit_im.fill_rect(Rect2i(b.i * PX, b.j * PX, b.w() * PX, b.d() * PX), _colour(b))

## The building and a dot beyond its plot all round (lanterns hang over the edge), but never over a neighbour's.
func _paint(b: Game.Bld) -> void:
	paints += 1
	_lit_im.fill_rect(Rect2i(b.i * PX - 1, b.j * PX - 1, b.w() * PX + 2, b.d() * PX + 2), _colour(b))
	var seen := {b: true}
	for i in range(b.i - 1, b.i + b.w() + 1):
		for j: int in [b.j - 1, b.j + b.d()]:
			_again(Vector2i(i, j), seen)
	for j in range(b.j, b.j + b.d()):
		for i: int in [b.i - 1, b.i + b.w()]:
			_again(Vector2i(i, j), seen)

func _again(t: Vector2i, seen: Dictionary) -> void:
	var o: Game.Bld = g.occ.get(t)
	if o != null and not seen.has(o) and o.id != "jalan":
		seen[o] = true
		_fill(o)
