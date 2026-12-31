class_name ModelsTaboh
extends RefCounted
## The instruments of the Iban taboh (see Taboh), the belikan, and what goes with the dance: the cloth over a dancer's
## arms, the rice parcel off the ranyai. All in tiles; y = 0 is the floor for what stands, the grip for what is held.
## The players bring their instruments with them (AnimsTaboh registers these as held things), so the numbers here are
## the places their hands go to.

const BRONZE := ModelsMat.BRONZE
const CANE := ModelsMat.CANE
const DYE := ModelsMat.DYE
const BED := Color(0.42, 0.26, 0.16)

# the row of eight: gong 1 (the deepest) at the player's left hand (+x), its boss so high over the floor
const PITCH := 0.061
const BOSS := 0.113
# the two that hang: radius, how high their middle is, how far to the player's right
const GREAT_R := 0.128
const GREAT_Y := 0.19
const GREAT_X := 0.262
const MIDDLE_R := 0.096
const MIDDLE_Y := 0.185
const MIDDLE_X := 0.228
const BEAM := 0.345            # the bar they hang from
const DRUM_LONG := 0.2
const DRUM_R := 0.05

static var _cache := {}

static func mesh(id: String) -> ArrayMesh:
	if not _cache.has(id):
		var b := MB.new()
		Callable(ModelsTaboh, id).call(b)
		_cache[id] = b.build()
	return _cache[id]

static func _rod(b: MB, a: Vector3, c: Vector3, r: float, col: Color, mat := MB.WOOD, seg := 6, r1 := -1.0) -> void:
	b.tube(PackedVector3Array([a, c]), r, col, mat, seg, r1)

## Where gong n (1..8, and between two of them) lies along the row.
static func row_x(n: float) -> float:
	return (4.5 - n) * PITCH

## The engkerumong: eight small bossed gongs, each a little smaller than the one before, on two cords in a wooden bed.
static func row(b: MB) -> void:
	var half := 4.5 * PITCH
	for s: float in [-1.0, 1.0]:
		b.box(half * 2.0 + 0.02, 0.03, 0.014, 0, 0.045, s * 0.052, BED, MB.WOOD)
		b.box(0.016, 0.075, 0.125, s * half, 0.0, 0, BED.darkened(0.15), MB.WOOD)
		b.box(0.022, 0.014, 0.14, s * half, 0.073, 0, ModelsBorneo.RED, MB.WOOD)
		_rod(b, Vector3(-half, 0.079, s * 0.02), Vector3(half, 0.079, s * 0.02), 0.0032, CANE, MB.ROPE, 4)
	for k in 7:   # carved teeth along the front board
		ModelsBorneo._dia(b, (k - 3) * 0.075, 0.06, 0.0605, 0.05, 0.02, ModelsBorneo.CREAM if k % 2 == 0 else ModelsBorneo.YELLOW, MB.LIMEWASH)
	for k in 8:
		var r := 0.0292 - 0.0011 * k
		b.lathe(PackedVector2Array([Vector2(r * 0.86, -0.014), Vector2(r, 0.0), Vector2(r * 0.95, 0.006), Vector2(r * 0.5, 0.009), Vector2(r * 0.4, 0.016), Vector2(0.001, 0.019)]), row_x(k + 1), BOSS - 0.019, 0, BRONZE.lightened(0.05 * (k % 2)), MB.GOLD, 12, Vector3.ZERO, 0.08)

## Two posts and a bar, its middle over the origin.
static func _posts(b: MB, w: float) -> void:
	for s: float in [-1.0, 1.0]:
		_rod(b, Vector3(s * w, 0, 0), Vector3(s * w, BEAM + 0.02, 0), 0.0105, BED, MB.WOOD, 6, 0.009)
		b.box(0.026, 0.018, 0.13, s * w, 0, 0, BED.darkened(0.15), MB.WOOD)
		b.torus(0.0125, 0.0036, s * w, BEAM, 0, DYE, MB.ROPE, 8, 3, Vector3(0, 0, PI * 0.5))
	_rod(b, Vector3(-w - 0.035, BEAM + 0.004, 0), Vector3(w + 0.035, BEAM + 0.004, 0), 0.0095, Color(0.7, 0.58, 0.32), MB.BAMBOO, 7)

static func great_frame(b: MB) -> void:
	_posts(b, GREAT_R + 0.03)

static func middle_frame(b: MB) -> void:
	_posts(b, MIDDLE_R + 0.026)

## A gong hung from the origin by two cords, its face to +z: c how far down its middle is, deep how thick its rim.
static func _hung(b: MB, r: float, c: float, deep: float, boss: float) -> void:
	for s: float in [-1.0, 1.0]:
		_rod(b, Vector3(s * r * 0.3, 0.006, 0), Vector3(s * r * 0.5, -c + r * 0.84, 0), 0.0038, DYE, MB.ROPE, 5)
	b.lathe(PackedVector2Array([Vector2(r * 0.9, -deep), Vector2(r, 0.0), Vector2(r * 0.95, 0.012), Vector2(r * 0.7, 0.014), Vector2(r * 0.64, 0.02), Vector2(r * 0.36, 0.02), Vector2(r * 0.28, boss - 0.008), Vector2(0.002, boss)]), 0, -c, 0, BRONZE.darkened(0.12) if deep > 0.04 else BRONZE, MB.GOLD, 20, Vector3(PI * 0.5, 0, 0), 0.05)
	Models._w_disc(b, Vector3(0, -c, -deep + 0.002), Vector3(0, 0, -1), r * 0.88, BRONZE.darkened(0.5), MB.GOLD, 18)
	b.torus(r * 0.7, 0.0026, 0, -c, 0.0165, BRONZE.darkened(0.4), MB.GOLD, 18, 3, Vector3(PI * 0.5, 0, 0))

static func great(b: MB) -> void:   # the tawak: thick and deep, with a high boss
	_hung(b, GREAT_R, BEAM - GREAT_Y, 0.07, 0.054)

static func middle(b: MB) -> void:   # the bebendai: flatter and lighter
	_hung(b, MIDDLE_R, BEAM - MIDDLE_Y, 0.03, 0.044)

## The dumbak: a barrel of wood with a skin at either end, laced; it lies along x, its middle at the origin.
static func drum(b: MB) -> void:
	var h := DRUM_LONG * 0.5
	b.lathe(PackedVector2Array([Vector2(DRUM_R * 0.84, 0.0), Vector2(DRUM_R * 0.98, h * 0.6), Vector2(DRUM_R, h), Vector2(DRUM_R * 0.94, h * 1.4), Vector2(DRUM_R * 0.74, h * 2.0)]), -h, 0, 0, Color(0.55, 0.3, 0.17), MB.WOOD, 14, Vector3(0, 0, -PI * 0.5), 0.05)
	for s: float in [-1.0, 1.0]:
		var r := DRUM_R * (0.74 if s > 0.0 else 0.84)
		b.torus(r + 0.001, 0.0052, s * h, 0, 0, CANE, MB.ROPE, 14, 4, Vector3(0, 0, PI * 0.5))
		Models._w_disc(b, Vector3(s * (h + 0.003), 0, 0), Vector3(s, 0, 0), r, Color(0.94, 0.87, 0.7), MB.LEATHER, 14)
	for k in 9:
		var a := TAU * k / 9.0
		var a2 := a + TAU / 18.0
		_rod(b, Vector3(-h, cos(a) * DRUM_R * 0.86, sin(a) * DRUM_R * 0.86), Vector3(0, cos(a2) * DRUM_R * 1.03, sin(a2) * DRUM_R * 1.03), 0.0022, CANE.lightened(0.15), MB.ROPE, 3)
		_rod(b, Vector3(0, cos(a2) * DRUM_R * 1.03, sin(a2) * DRUM_R * 1.03), Vector3(h, cos(a) * DRUM_R * 0.77, sin(a) * DRUM_R * 0.77), 0.0022, CANE.lightened(0.15), MB.ROPE, 3)

## One of the two sticks of the engkerumong: soft wood, thicker at the end that strikes.
static func stick(b: MB) -> void:
	_rod(b, Vector3(0, -0.022, 0), Vector3(0, 0.075, 0), 0.0055, Color(0.8, 0.64, 0.4), MB.WOOD, 6)
	_rod(b, Vector3(0, 0.07, 0), Vector3(0, 0.1, 0), 0.0092, Color(0.86, 0.72, 0.48), MB.WOOD, 7)

## The mallet of a hung gong, its head wound with cloth.
static func mallet(b: MB) -> void:
	_rod(b, Vector3(0, -0.02, 0), Vector3(0, 0.09, 0), 0.0065, BED.lightened(0.1), MB.WOOD, 6)
	b.sph(0.0205, 0, 0.1, 0, ModelsBorneo.CREAM, MB.COTTON, Vector3(1, 0.9, 1), 9, 6, 0.1, 4)
	b.torus(0.0185, 0.003, 0, 0.1, 0, DYE, MB.ROPE, 10, 3)

## The belikan, the lute of the Iban: a slim body hollowed out of one piece with a long neck and three strings, where
## the sape of the peoples upriver is broad like a boat. Body to the player's right (-x), strings to +z.
static func belikan(b: MB) -> void:
	var line := PackedVector2Array([Vector2(-0.17, -0.012), Vector2(-0.155, -0.026), Vector2(-0.07, -0.027), Vector2(-0.02, -0.012), Vector2(0.21, -0.0085), Vector2(0.21, 0.0085), Vector2(-0.02, 0.012), Vector2(-0.07, 0.027), Vector2(-0.155, 0.026), Vector2(-0.17, 0.012)])
	b.extrude(line, 0.032, 0, 0, 0, Color(0.5, 0.29, 0.16), MB.WOOD)
	b.tube(PackedVector3Array([Vector3(0.205, 0, 0), Vector3(0.24, 0.008, -0.004), Vector3(0.262, 0.026, -0.006), Vector3(0.256, 0.042, -0.004)]), 0.009, BED.darkened(0.3), MB.WOOD, 5, 0.004)
	for k in 3:
		_rod(b, Vector3(-0.14, (k - 1) * 0.007, 0.0195), Vector3(0.205, (k - 1) * 0.0042, 0.0185), 0.0012, Color(0.96, 0.94, 0.86), MB.ROPE, 3)
		_rod(b, Vector3(0.198 + 0.012 * k, -0.019, 0.004), Vector3(0.198 + 0.012 * k, 0.019, 0.004), 0.0032, BED.darkened(0.3), MB.WOOD, 4)
	b.box(0.009, 0.03, 0.006, -0.14, -0.015, 0.018, BED.darkened(0.4), MB.WOOD)
	for s: float in [-1.0, 1.0]:
		ModelsBorneo._dia(b, -0.1, s * 0.017, 0.0168, 0.05, 0.012, ModelsBorneo.YELLOW, MB.LIMEWASH)

## A pua laid over both arms of a dancer who holds them out: hung from wrist to wrist, lowest in the middle.
static func shawl(b: MB) -> void:
	var n := 14
	var wide := 0.31
	b.sway = 0.1
	for q in 5:   # border, ground with figures, border
		var y0: float = [0.0, 0.014, 0.024, 0.104, 0.116][q]
		var y1: float = [0.014, 0.024, 0.104, 0.116, 0.13][q]
		var col: Color = [ModelsBorneo.BLACK, ModelsBorneo.YELLOW, ModelsBorneo.DEEP, ModelsBorneo.YELLOW, ModelsBorneo.BLACK][q]
		for k in n:
			var pts := PackedVector3Array()
			for e: Vector2 in [Vector2(k, y0), Vector2(k + 1, y0), Vector2(k + 1, y1), Vector2(k, y1)]:
				var u := e.x / n * 2.0 - 1.0
				pts.append(Vector3(u * wide * 0.5, -0.045 * (1.0 - u * u) - e.y * (1.0 - 0.18 * u * u), 0.012 * sin(e.x * 1.9) + 0.02 * (1.0 - u * u)))
			for back in 2:
				Models._w_poly(b, pts, col, MB.CLOTH if q == 2 else MB.COTTON, Vector3(0, 0, 1 if back == 0 else -1))
	for k in 5:
		var u := (k - 2) / 2.4
		ModelsBorneo._dia(b, u * wide * 0.5, -0.045 * (1.0 - u * u) - 0.064, 0.036 - 0.018 * u * u, 0.05, 0.062, ModelsBorneo.CREAM, MB.COTTON)
		ModelsBorneo._dia(b, u * wide * 0.5, -0.045 * (1.0 - u * u) - 0.064, 0.039 - 0.018 * u * u, 0.026, 0.034, ModelsBorneo.RED, MB.COTTON)
	b.sway = 0.0

## A parcel of rice in palm leaf with a loop of cord, as it hangs from the ranyai.
static func parcel(b: MB) -> void:
	b.box(0.036, 0.034, 0.036, 0, -0.017, 0, Color(0.55, 0.68, 0.28), MB.PANDAN)
	for a: float in [0.0, PI * 0.5]:
		b.box(0.0385, 0.006, 0.0385, 0, -0.003, 0, Color(0.85, 0.78, 0.3), MB.PANDAN, Vector3(0, a, 0))
	b.box(0.006, 0.037, 0.0385, 0, -0.0185, 0, Color(0.85, 0.78, 0.3), MB.PANDAN)
	b.torus(0.011, 0.0018, 0, 0.026, 0, CANE, MB.ROPE, 8, 3, Vector3(PI * 0.5, 0, 0))

## A small mat to sit on.
static func seat(b: MB) -> void:
	b.box(0.27, 0.007, 0.25, 0, 0, 0, DYE.lerp(ModelsMat.MAT_B, 0.3), MB.PANDAN)
	ModelsMat._flat(b, -0.118, 0.118, -0.108, 0.108, 0.0076, ModelsMat.MAT)
	ModelsMat._gem(b, 0.0, 0.0, 0.08, 0.075, 0.0082, DYE.lerp(ModelsMat.MAT_B, 0.2))
	ModelsMat._gem(b, 0.0, 0.0, 0.045, 0.042, 0.0088, ModelsMat.MAT)

## A pua hung from a bamboo under the eaves, over those who walk along the gallery: from the origin down.
static func hanging(b: MB) -> void:
	b.cyl(0.0085, 0.0085, 0.4, -0.2, 0, 0, Color(0.7, 0.58, 0.32), MB.BAMBOO, 6, Vector3(0, 0, -PI * 0.5))
	ModelsBorneo._pua(b, 0.32, 0.25, 0, -0.004, 0.0, 1)
	for s: float in [-1.0, 1.0]:
		_rod(b, Vector3(s * 0.17, 0, 0), Vector3(s * 0.17, 0.12, 0), 0.0025, CANE, MB.ROPE, 3)
