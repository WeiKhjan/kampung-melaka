class_name ModelsTemple
extends RefCounted
## Things of the road to the temple and of the walk over the embers (temple_road.gd, ember_walk.gd): the small wooden
## chariot with its wheels and ropes, the shed of coconut leaf where drink is handed out, the stone on which coconuts are
## broken and the basket for the pieces; the logs, the bed, the lumps of ember, the rake and the trough of milk.
## All in tiles; y = 0 is the ground, front +z; what is held has its grip at the origin.
## The curtains of the chariot are closed and nothing here shows a deity or writing.

const RED := Color(0.72, 0.13, 0.1)
const GOLD := Color(0.95, 0.72, 0.2)
const YELLOW := Color(1.0, 0.78, 0.1)
const MARIGOLD := Color(1.0, 0.55, 0.06)
const WHITE := Color(0.98, 0.96, 0.9)
const TEAK := Color(0.45, 0.27, 0.15)
const TIMBER := Color(0.46, 0.31, 0.19)
const BAMBOO := Color(0.74, 0.68, 0.38)
const LEAFC := Color(0.27, 0.52, 0.2)
const DRY := Color(0.7, 0.62, 0.36)
const HUSK := Color(0.42, 0.28, 0.17)

const WHEEL_R := 0.125
const WHEELS: Array[Vector3] = [Vector3(0.235, WHEEL_R, 0.2), Vector3(-0.235, WHEEL_R, 0.2), Vector3(0.235, WHEEL_R, -0.2), Vector3(-0.235, WHEEL_R, -0.2)]
const HOOK := Vector3(0.09, 0.2, 0.47)          # where a rope is made fast (the other: x mirrored)
const HALF := 0.27                              # half the width of the chariot
const DECK := 0.33
const EAVE := 0.71

const BED := Vector2(0.27, 0.98)                # half the bed of embers: across, along
const TROUGH := 1.24                            # the trough lies so far from the middle of the bed
const GATE := -1.2                              # ... and the two banana stems at the start
const LOG := 0.42

static var _cache := {}

static func mesh(id: String) -> ArrayMesh:
	if not _cache.has(id):
		var b := MB.new()
		Callable(ModelsTemple, id).call(b)
		if id in ["chariot", "wheel"]:
			b.pattern(0, 1.7)
		_cache[id] = b.build()
	return _cache[id]

static func _v(a: Array) -> PackedVector3Array:
	return PackedVector3Array(a)

static func _h(k: int, s: int) -> float:
	return Models._w_h(k, s)

static func _rod(b: MB, a: Vector3, c: Vector3, r: float, col: Color, mat := MB.WOOD, seg := 6, r1 := -1.0) -> void:
	b.tube(_v([a, c]), r, col, mat, seg, r1)

# ---------- the chariot ----------

## A curtain that hangs in folds from one post to the next, a red band at its foot. `out` is the way it faces.
static func _curtain(b: MB, p0: Vector3, p1: Vector3, h: float, out: Vector3, n := 9) -> void:
	var at := func(k: int, y: float) -> Vector3: return p0.lerp(p1, float(k) / n) + out * (0.011 if k % 2 == 0 else -0.007) * (1.2 - y / h * 0.6) + Vector3(0, y, 0)
	for k in n:
		for part: Array in [[0.0, 0.055, RED], [0.055, h, YELLOW]]:
			Models._w_poly(b, _v([at.call(k, part[1]), at.call(k + 1, part[1]), at.call(k + 1, part[0]), at.call(k, part[0])]), (part[2] as Color).darkened(0.09 * (k % 2)), MB.SILK, out + (p1 - p0).normalized() * (0.4 if k % 2 == 0 else -0.4))

## The body of it, without the wheels: three steps of carved wood, four turned posts, curtains drawn on all four sides,
## a roof in three steps with a brass pot at the top. A small one, for a small village.
static func chariot(b: MB) -> void:
	for z: float in [-0.2, 0.2]:
		_rod(b, Vector3(-0.25, WHEEL_R, z), Vector3(0.25, WHEEL_R, z), 0.017, TEAK.darkened(0.3), MB.WOOD, 7)
	for x: float in [-0.15, 0.15]:   # the two beams, longer in front: the ropes are made fast there
		b.box(0.04, 0.04, 0.86, x, 0.15, 0.03, TEAK.darkened(0.15), MB.POLISH)
	b.box(0.38, 0.036, 0.04, 0, 0.17, 0.43, TEAK, MB.POLISH)
	for s: float in [-1.0, 1.0]:
		b.torus(0.021, 0.006, s * HOOK.x, HOOK.y, HOOK.z - 0.015, Color(0.4, 0.38, 0.37), MB.IRON, 10, 5)
	b.box(0.36, 0.05, 0.62, 0, 0.19, 0, TEAK, MB.CARVE)
	b.box(0.42, 0.035, 0.68, 0, 0.24, 0, RED, MB.LACQUER)
	b.box(0.38, 0.036, 0.62, 0, 0.275, 0, TEAK.lightened(0.08), MB.CARVE)
	b.box(0.46, 0.02, 0.7, 0, DECK - 0.02, 0, GOLD, MB.GOLD)
	for k in 11:   # a row of lotus leaves carved under the deck, in front and behind
		for s: float in [-1.0, 1.0]:
			b.sph(0.017, -0.2 + 0.04 * k, 0.257, s * 0.338, GOLD if k % 2 else RED, MB.LACQUER, Vector3(1.0, 1.0, 0.5), 6, 4)
	for k in 15:
		for s: float in [-1.0, 1.0]:
			b.sph(0.017, s * 0.208, 0.257, -0.3 + 0.043 * k, GOLD if k % 2 else RED, MB.LACQUER, Vector3(0.5, 1.0, 1.0), 6, 4)
	var hx := 0.165
	var hz := 0.255
	for x: float in [-hx, hx]:
		for z: float in [-hz, hz]:
			b.lathe(PackedVector2Array([Vector2(0.026, 0), Vector2(0.026, 0.02), Vector2(0.015, 0.032), Vector2(0.019, 0.1), Vector2(0.013, 0.15), Vector2(0.019, 0.2), Vector2(0.013, 0.25), Vector2(0.018, 0.33), Vector2(0.027, 0.36), Vector2(0.027, 0.375)]), x, DECK, z, GOLD, MB.GOLD, 9)
	var h := EAVE - DECK - 0.02
	var ix := hx - 0.012
	var iz := hz - 0.014
	_curtain(b, Vector3(-ix, DECK + 0.004, iz), Vector3(ix, DECK + 0.004, iz), h, Vector3(0, 0, 1))
	_curtain(b, Vector3(ix, DECK + 0.004, -iz), Vector3(-ix, DECK + 0.004, -iz), h, Vector3(0, 0, -1))
	_curtain(b, Vector3(ix, DECK + 0.004, iz), Vector3(ix, DECK + 0.004, -iz), h, Vector3(1, 0, 0), 13)
	_curtain(b, Vector3(-ix, DECK + 0.004, -iz), Vector3(-ix, DECK + 0.004, iz), h, Vector3(-1, 0, 0), 13)
	# the roof
	b.box(0.46, 0.03, 0.66, 0, EAVE - 0.01, 0, RED, MB.LACQUER)
	b.box(0.49, 0.014, 0.69, 0, EAVE + 0.018, 0, GOLD, MB.GOLD)
	var y := EAVE + 0.032
	for e: Array in [[0.37, 0.54, 0.07], [0.27, 0.4, 0.062], [0.18, 0.26, 0.055]]:
		b.box(e[0], e[2], e[1], 0, y, 0, TEAK.lightened(0.05), MB.CARVE)
		y += e[2]
		b.box(float(e[0]) + 0.04, 0.012, float(e[1]) + 0.04, 0, y, 0, GOLD, MB.GOLD)
		for x: float in [-0.5, 0.5]:
			for z: float in [-0.5, 0.5]:
				b.lathe(PackedVector2Array([Vector2(0.012, 0), Vector2(0.018, 0.012), Vector2(0.007, 0.026), Vector2(0.001, 0.045)]), x * float(e[0]), y + 0.012, z * float(e[1]), GOLD, MB.GOLD, 6)
		y += 0.012
	b.lathe(PackedVector2Array([Vector2(0.1, 0), Vector2(0.104, 0.02), Vector2(0.075, 0.055), Vector2(0.03, 0.075), Vector2(0.001, 0.078)]), 0, y, 0, RED, MB.LACQUER, 14)
	b.lathe(PackedVector2Array([Vector2(0.02, 0), Vector2(0.03, 0.015), Vector2(0.034, 0.03), Vector2(0.014, 0.046), Vector2(0.02, 0.055), Vector2(0.009, 0.064), Vector2(0.005, 0.09), Vector2(0.001, 0.105)]), 0, y + 0.07, 0, GOLD, MB.GOLD, 12)
	# garlands from post to post, two in front that hang down, a string of mango leaves
	b.sway = 0.2
	for s: float in [-1.0, 1.0]:
		ModelsFest._garland(b, ModelsFest._swag(Vector3(-0.22, EAVE - 0.012, s * 0.34), Vector3(0.0, EAVE - 0.012, s * 0.34), 0.055, 5), 0.017, MARIGOLD, YELLOW, 5)
		ModelsFest._garland(b, ModelsFest._swag(Vector3(0.0, EAVE - 0.012, s * 0.34), Vector3(0.22, EAVE - 0.012, s * 0.34), 0.055, 5), 0.017, MARIGOLD, YELLOW, 5)
		for k in 3:
			ModelsFest._garland(b, ModelsFest._swag(Vector3(s * 0.235, EAVE - 0.012, -0.33 + 0.22 * k), Vector3(s * 0.235, EAVE - 0.012, -0.11 + 0.22 * k), 0.055, 5), 0.017, WHITE, MARIGOLD, 5)
		ModelsFest._garland(b, _v([Vector3(s * 0.195, EAVE - 0.02, 0.29), Vector3(s * 0.2, EAVE - 0.12, 0.295), Vector3(s * 0.195, EAVE - 0.22, 0.29), Vector3(s * 0.2, EAVE - 0.3, 0.292)]), 0.015, WHITE, YELLOW, 5)
		for k in 3:   # young banana leaves at the front corners
			b.frond(0.26, 0.075, 0.7, s * 0.21, DECK, 0.315, (0.5 + 0.5 * k) * s, 1.15, LEAFC, Color(0.55, 0.72, 0.28), true, 0.3)
	b.sway = 0.0
	# a brass oil lamp at the front of the deck
	b.lathe(PackedVector2Array([Vector2(0.03, 0), Vector2(0.026, 0.008), Vector2(0.008, 0.016), Vector2(0.008, 0.05), Vector2(0.032, 0.062), Vector2(0.03, 0.066), Vector2(0.001, 0.06)]), 0, DECK, 0.31, GOLD, MB.GOLD, 10)
	b.cyl(0.0, 0.011, 0.05, 0, DECK + 0.064, 0.31, Later.of("staged").FLAME, MB.FIRE, 5)

## A wheel that turns about x: a wooden ring with eight spokes, one of them painted.
static func wheel(b: MB) -> void:
	b.cyl(WHEEL_R, WHEEL_R, 0.034, 0, 0, 0, TEAK.darkened(0.22), MB.WOOD, 22, Vector3(0, 0, PI * 0.5))
	for s: float in [-1.0, 1.0]:
		b.torus(WHEEL_R - 0.014, 0.011, s * 0.014, 0, 0, RED, MB.LACQUER, 22, 5, Vector3(0, 0, PI * 0.5))
		b.cyl(0.026, 0.03, 0.02, s * 0.02, 0, 0, GOLD, MB.GOLD, 10, Vector3(0, 0, -s * PI * 0.5))
		for k in 8:
			var a := TAU * k / 8.0
			_rod(b, Vector3(s * 0.02, cos(a) * 0.024, sin(a) * 0.024), Vector3(s * 0.02, cos(a) * 0.102, sin(a) * 0.102), 0.0075, GOLD if k % 2 else WHITE, MB.LACQUER, 5)

static func rope(b: MB) -> void:   # a length of one along +z, to be stretched from hand to hand
	b.cyl(0.0095, 0.0095, 1.0, 0, 0, 0, Color(0.8, 0.68, 0.44), MB.ROPE, 6, Vector3(PI * 0.5, 0, 0))

static func rope_tail(b: MB) -> void:   # what hangs down from the last hand
	b.tube(_v([Vector3(0, 0, 0), Vector3(0, -0.012, 0.05), Vector3(0, -0.07, 0.075), Vector3(0, -0.13, 0.07)]), 0.0095, Color(0.8, 0.68, 0.44), MB.ROPE, 6)
	b.sph(0.015, 0, -0.135, 0.07, Color(0.74, 0.6, 0.38), MB.ROPE, Vector3(1, 1.4, 1), 6, 4)

# ---------- at the side of the road ----------

## The shed for those who walk: bamboo posts, a roof of plaited coconut leaf, a counter with cups of coconut shell, two
## jars, a string of mango leaves. Open towards +z.
static func shed(b: MB) -> void:
	for x: float in [-0.48, 0.48]:
		b.cyl(0.018, 0.021, 0.8, x, 0, 0.2, BAMBOO, MB.BAMBOO, 7)
		b.cyl(0.018, 0.021, 0.94, x, 0, -0.24, BAMBOO.darkened(0.08), MB.BAMBOO, 7)
		_rod(b, Vector3(x, 0.79, 0.3), Vector3(x, 0.955, -0.32), 0.013, BAMBOO.darkened(0.15), MB.BAMBOO, 6)
	for e: Array in [[0.805, 0.2], [0.93, -0.24]]:
		_rod(b, Vector3(-0.55, e[0], e[1]), Vector3(0.55, e[0], e[1]), 0.013, BAMBOO.darkened(0.1), MB.BAMBOO, 6)
	for k in 5:   # the plaited leaves lie over one another from the front edge up
		var t := k / 4.0
		b.box(1.16 - 0.03 * (k % 2), 0.012, 0.19, 0, lerpf(0.808, 0.962, t), lerpf(0.29, -0.3, t), DRY.lerp(LEAFC, 0.55 - 0.12 * (k % 2)), MB.PANDAN, Vector3(0.2, 0, 0.008 * (k % 3 - 1)))
	b.sway = 0.15
	for k in 13:   # the ends of the leaflets hang over the edge
		ModelsFest._blade(b, Vector3(-0.54 + 0.09 * k, 0.792, 0.385), Vector3(0.01 * sin(k * 2.0), -0.085 - 0.02 * (k % 3), 0.02), Vector3(1, 0, 0), 0.036, DRY.lerp(LEAFC, 0.3 + 0.2 * (k % 3)))
	b.sway = 0.0
	ModelsTamil.mango_string(b, Vector3(-0.46, 0.765, 0.215), Vector3(0.46, 0.765, 0.215), 9)
	# the counter
	for x: float in [-0.34, 0.34]:
		for z: float in [0.03, 0.15]:
			b.cyl(0.011, 0.012, 0.23, x, 0, z, BAMBOO.darkened(0.12), MB.BAMBOO, 6)
	b.box(0.78, 0.016, 0.19, 0, 0.23, 0.09, BAMBOO, MB.BAMBOO)
	for k in 6:
		_shell_cup(b, -0.32 + 0.085 * k + (0.13 if k > 2 else 0.0), COUNTER, 0.05 + 0.07 * (k % 2), k != 4)
	Props.tempayan(b, -0.26, 0, -0.14, Color(0.56, 0.32, 0.2), MB.CLAY)
	Props.tempayan(b, 0.03, 0, -0.17, Color(0.5, 0.29, 0.18), MB.CLAY)
	for k in 7:   # green nuts and limes for the drink
		b.sph(0.045, 0.27 + 0.075 * (k % 3) - 0.02 * int(k / 3.0), 0.036 + 0.055 * int(k / 3.0), -0.16 + 0.05 * (k % 2), Color(0.42, 0.6, 0.24).darkened(0.06 * (k % 3)), MB.PEEL, Vector3(1, 1.1, 1), 8, 6)

const COUNTER := 0.247

static func _shell_cup(b: MB, x: float, y: float, z: float, full := true) -> void:
	b.lathe(PackedVector2Array([Vector2(0.01, 0.0), Vector2(0.022, 0.009), Vector2(0.028, 0.026), Vector2(0.025, 0.026), Vector2(0.001, 0.014)]), x, y, z, HUSK, MB.POLISH, 10)
	if full:
		b.cyl(0.0225, 0.0225, 0.002, x, y + 0.019, z, Color(0.93, 0.86, 0.62), MB.GLAZE, 9)

static func cup(b: MB) -> void:   # half a coconut shell with a cool drink in it, held at its middle
	_shell_cup(b, 0, -0.012, 0)

static func stone(b: MB) -> void:   # low and broad: the nuts are broken on it
	b.sph(0.13, 0, 0.012, 0, Color(0.6, 0.58, 0.54), MB.CRAG, Vector3(1.15, 0.42, 1.0), 12, 6, 0.16, 3)

const STONE_TOP := 0.062

## Half a coconut, the white flesh upward.
static func half(b: MB) -> void:
	b.lathe(PackedVector2Array([Vector2(0.001, -0.032), Vector2(0.022, -0.026), Vector2(0.036, -0.008), Vector2(0.039, 0.008), Vector2(0.034, 0.009)]), 0, 0.03, 0, HUSK, MB.SACK, 10)
	b.lathe(PackedVector2Array([Vector2(0.034, 0.009), Vector2(0.027, 0.006), Vector2(0.018, -0.008), Vector2(0.001, -0.014)]), 0, 0.03, 0, WHITE, MB.PEEL, 10)

static func chip(b: MB) -> void:   # a splinter of it
	b.sph(0.02, 0, 0.008, 0, WHITE, MB.PEEL, Vector3(1.2, 0.4, 0.8), 6, 4, 0.2, 5)
	b.sph(0.02, 0.002, 0.004, 0.002, HUSK, MB.SACK, Vector3(1.25, 0.3, 0.85), 6, 4, 0.2, 5)

static func basket(b: MB) -> void:
	b.lathe(PackedVector2Array([Vector2(0.09, 0.0), Vector2(0.115, 0.03), Vector2(0.14, 0.1), Vector2(0.132, 0.1), Vector2(0.105, 0.03), Vector2(0.001, 0.014)]), 0, 0, 0, Color(0.74, 0.57, 0.33), MB.WEAVE, 16)
	b.torus(0.137, 0.008, 0, 0.1, 0, Color(0.56, 0.4, 0.22), MB.ROPE, 16, 5)

static func puddle(b: MB) -> void:   # wet ground, of radius 1
	b.lathe(PackedVector2Array([Vector2(1.0, 0.001), Vector2(0.7, 0.0025), Vector2(0.001, 0.003)]), 0, 0, 0, Color(0.33, 0.25, 0.18), MB.EARTH, 16)
	b.cyl(0.42, 0.42, 0.001, 0.12, 0.003, -0.1, Color(0.5, 0.52, 0.5), MB.GLAZE, 12)

# ---------- the walk over the embers ----------

## What lies round the bed: swept ground, a kerb of stones, garlands between yellow posts, two banana stems where the
## walk begins (-z).
static func pit(b: MB) -> void:
	ModelsBorneo._ground(b, -0.5, -1.36, 0.5, 1.5, Color(0.5, 0.4, 0.3))
	var burnt := PackedVector3Array()   # the bed itself, dark from other years
	for k in 16:
		var c := Vector2(cos(TAU * k / 16.0), sin(TAU * k / 16.0))
		c /= pow(pow(absf(c.x), 7.0) + pow(absf(c.y), 7.0), 1.0 / 7.0)
		burnt.append(Vector3(c.x * (BED.x + 0.03), 0.0235, c.y * (BED.y + 0.03)))
	Models._w_poly(b, burnt, Color(0.3, 0.23, 0.18), MB.EARTH, Vector3.UP)
	for k in 26:
		var t := (k % 13 + 0.5) / 13.0
		var s := -1.0 if k < 13 else 1.0
		b.cyl(0.046, 0.072, 0.055 + 0.022 * _h(k, 5), s * (BED.x + 0.07 + 0.012 * _h(k, 6)), 0.0, (t - 0.5) * 2.04, Color(0.62, 0.6, 0.57).darkened(0.2 * _h(k, 8)), MB.DRESSED, 6, Vector3(0, k, 0))
	for s: float in [-1.0, 1.0]:
		for k in 4:
			var z := -0.96 + k * 0.64
			b.cyl(0.013, 0.017, 0.24, s * 0.44, 0, z, YELLOW, MB.LACQUER, 6)
			b.sph(0.022, s * 0.44, 0.25, z, RED, MB.LACQUER, Vector3.ONE, 7, 4)
			if k < 3:
				ModelsFest._garland(b, ModelsFest._swag(Vector3(s * 0.44, 0.225, z), Vector3(s * 0.44, 0.225, z + 0.64), 0.085, 5), 0.018, MARIGOLD, YELLOW if k % 2 else WHITE, 5)
		ModelsFest._bar(b, Vector3(s * 0.4, 0, GATE), Vector3(s * 0.4, 0.98, GATE), 0.036, Color(0.6, 0.7, 0.34), MB.PEEL, 7, 0.02)
		b.sway = 0.2
		for k in 4:
			b.frond(0.34, 0.11, 0.8, s * 0.4, 0.95, GATE, TAU * k / 4.0 + 0.4, 0.95, LEAFC, Color(0.55, 0.72, 0.28), true, 0.3)
		b.sway = 0.0
	b.sway = 0.15
	ModelsFest._garland(b, ModelsFest._swag(Vector3(-0.4, 1.0, GATE), Vector3(0.4, 1.0, GATE), 0.05, 8), 0.019, MARIGOLD, YELLOW, 5)
	b.sway = 0.0

## The trough for the feet, let a little into the ground: its middle is the origin.
static func trough(b: MB) -> void:
	for s: float in [-1.0, 1.0]:
		b.box(0.64, 0.05, 0.03, 0, 0, s * 0.16, TIMBER, MB.WOOD)
		b.box(0.03, 0.05, 0.3, s * 0.305, 0, 0, TIMBER.darkened(0.1), MB.WOOD)
	b.box(0.6, 0.008, 0.3, 0, 0, 0, TIMBER.darkened(0.3), MB.WOOD)

static func trough_milk(b: MB) -> void:
	b.box(0.58, 0.003, 0.29, 0, 0, 0, WHITE, MB.LIMEWASH)
	for k in 7:
		ModelsFest._disc(b, -0.24 + 0.08 * k, 0.0045, 0.09 * sin(k * 2.3), 0.017, MARIGOLD if k % 2 else Color(0.95, 0.3, 0.4), MB.PEEL, 7)

## A piece of split wood as long as a forearm and a bit: along x, held at its middle.
static func log_(b: MB) -> void:
	b.cyl(0.031, 0.034, LOG, -LOG * 0.5, 0, 0, TIMBER, MB.BARK, 8, Vector3(0, 0, -PI * 0.5))
	for s: float in [-1.0, 1.0]:
		b.cyl(0.028, 0.028, 0.003, s * (LOG * 0.5 + 0.0005), 0, 0, Color(0.8, 0.62, 0.4), MB.BARK, 8, Vector3(0, 0, -s * PI * 0.5))

const LAYERS := 5
const PER := 3

## Where the logs lie when they are stacked, crosswise in layers: up is y, the middle of the stack the origin.
static func stack(k: int) -> Transform3D:
	@warning_ignore("integer_division")
	var l := k / PER
	var q := (k % PER - 1) * 0.14
	var y := 0.035 + 0.062 * l
	var t := 0.05 * sin(k * 2.3)
	return Transform3D(Basis(Vector3.UP, t), Vector3(0.01 * sin(k * 1.7), y, q)) if l % 2 == 0 else Transform3D(Basis(Vector3.UP, PI * 0.5 + t), Vector3(q, y, 0.01 * sin(k * 1.7)))

static func stacked(b: MB) -> void:   # all of it as one, for the fire
	for k in LAYERS * PER:
		b.base = stack(k)
		log_(b)
	b.base = Transform3D.IDENTITY

static func ember(b: MB) -> void:   # one lump that glows; white, coloured by whoever sets it
	b.sph(0.04, 0, 0.0, 0, Color(1.0, 1.0, 1.0), MB.GLOW, Vector3(1.25, 0.6, 1.0), 6, 4, 0.35, 2)

static func char_(b: MB) -> void:   # ... and one that is black
	b.sph(0.04, 0, 0.0, 0, Color(0.15, 0.125, 0.12), MB.EARTH, Vector3(1.25, 0.6, 1.0), 6, 4, 0.35, 4)

static func glow_bed(b: MB) -> void:   # the light under them: a flat round of radius 1
	b.cyl(1.0, 1.0, 0.002, 0, 0, 0, Color(0.5, 0.08, 0.015), MB.GLOW, 20)

static func rake(b: MB) -> void:   # the head at the origin, the long handle one unit along +z (stretched to its length)
	_rod(b, Vector3.ZERO, Vector3(0, 0, 1.0), 0.0125, BAMBOO, MB.BAMBOO, 7)

static func rake_head(b: MB) -> void:
	b.box(0.2, 0.045, 0.02, 0, -0.012, 0, Color(0.42, 0.38, 0.36), MB.IRON)
	b.cyl(0.018, 0.018, 0.05, 0, 0.01, 0.0, Color(0.4, 0.36, 0.34), MB.IRON, 7, Vector3(PI * 0.5, 0, 0))

## The pot of flowers the priest bears on his head: brass, a tall cone of blossoms, neem leaves and a lime at the top.
static func flower_pot(b: MB) -> void:
	b.torus(0.045, 0.012, 0, 0.008, 0, YELLOW, MB.SONGKET, 10, 5)
	b.lathe(PackedVector2Array([Vector2(0.034, 0.008), Vector2(0.07, 0.042), Vector2(0.072, 0.066), Vector2(0.04, 0.098), Vector2(0.05, 0.108)]), 0, 0, 0, GOLD, MB.GOLD, 12)
	for l in 6:
		var r := 0.062 - 0.0095 * l
		var n := 11 - l
		for k in n:
			var a := TAU * k / n + 0.3 * l
			b.sph(0.0175, cos(a) * r, 0.118 + 0.026 * l, sin(a) * r, [MARIGOLD, WHITE, YELLOW, Color(0.92, 0.2, 0.28)][(l + (k % 2) * (l % 2)) % 4], MB.FEATHER, Vector3.ONE, 6, 4, 0.2, k)
	b.cyl(0.02, 0.055, 0.14, 0, 0.11, 0, LEAFC, MB.LEAF, 8)
	b.sph(0.017, 0, 0.279, 0, Color(0.8, 0.85, 0.2), MB.PEEL, Vector3(1, 1.15, 1), 8, 6)
	for k in 5:
		var a := TAU * k / 5.0
		ModelsFest._blade(b, Vector3(cos(a) * 0.05, 0.112, sin(a) * 0.05), Vector3(cos(a) * 0.045, -0.03, sin(a) * 0.045), Vector3(-sin(a), 0, cos(a)), 0.022, LEAFC, Vector3(cos(a), 0.5, sin(a)))
