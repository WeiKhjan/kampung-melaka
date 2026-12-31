class_name ModelsMat
extends RefCounted
## Things of the night of the long mat (long_mat.gd): the mats and the rolls they come from, the basket of greed with
## what the families throw in, the seven plates with their food, the small cup, the gong with its pole and its cover,
## the little ranyai. All in tiles; y = 0 is the floor, front +z; what is held has its grip at the origin.

const MAT := Color(0.8, 0.62, 0.36)
const MAT_B := Color(0.72, 0.52, 0.28)
const DYE := Color(0.5, 0.12, 0.09)       # morinda red
const DARK := Color(0.17, 0.12, 0.11)
const CANE := Color(0.72, 0.52, 0.28)
const CREAM := Color(0.95, 0.88, 0.72)
const YELLOW := Color(0.95, 0.72, 0.18)
const BRONZE := Color(0.82, 0.58, 0.24)
const COCO := Color(0.36, 0.23, 0.15)

const WIDE := 0.6              # the mats, across the gallery
const GONG_R := 0.115
const GONG_CORD := 0.05        # from the pole or the beam down to the edge of the gong
## what is laid on the plates, round after round: white, yellow, green, red-brown
const FOOD: Array[Color] = [Color(0.98, 0.96, 0.9), Color(0.97, 0.74, 0.16), Color(0.46, 0.62, 0.24), Color(0.55, 0.24, 0.13)]
const EGG := Color(1.0, 0.95, 0.87)
const JUNK: Array[String] = ["junk_basket", "junk_gourd", "junk_hat", "junk_rag", "junk_mat"]

static var _cache := {}

static func mesh(id: String) -> ArrayMesh:
	if not _cache.has(id):
		var b := MB.new()
		var p := id.split(":")
		if p.size() > 1:
			Callable(ModelsMat, p[0]).call(b, int(p[1]))
		else:
			Callable(ModelsMat, id).call(b)
		_cache[id] = b.build()
	return _cache[id]

static func _v(a: Array) -> PackedVector3Array:
	return PackedVector3Array(a)

static func _rod(b: MB, a: Vector3, c: Vector3, r: float, col: Color, mat := MB.WOOD, seg := 6, r1 := -1.0) -> void:
	b.tube(_v([a, c]), r, col, mat, seg, r1)

static func _flat(b: MB, x0: float, x1: float, z0: float, z1: float, y: float, col: Color, mat := MB.PANDAN) -> void:
	Models._w_poly(b, _v([Vector3(x0, y, z0), Vector3(x0, y, z1), Vector3(x1, y, z1), Vector3(x1, y, z0)]), col, mat, Vector3.UP)

static func _gem(b: MB, x: float, z: float, w: float, d: float, y: float, col: Color, mat := MB.PANDAN) -> void:
	Models._w_poly(b, _v([Vector3(x - w, y, z), Vector3(x, y, z + d), Vector3(x + w, y, z), Vector3(x, y, z - d)]), col, mat, Vector3.UP)

# ---------- the mat ----------

## One mat of the road, from x = 0 to 1 (it is drawn out along x as it is unrolled), dyed borders and a row of diamonds.
static func strip(b: MB) -> void:
	var h := WIDE * 0.5
	b.box(1.0, 0.009, WIDE, 0.5, 0, 0, DYE.lerp(MAT_B, 0.25), MB.PANDAN)
	_flat(b, 0.0, 1.0, -h + 0.03, h - 0.03, 0.0096, MAT)
	for s: float in [-1.0, 1.0]:
		_flat(b, 0.0, 1.0, s * (h - 0.066) - 0.007, s * (h - 0.066) + 0.007, 0.0102, DARK)
		_flat(b, 0.0, 1.0, s * (h - 0.09) - 0.005, s * (h - 0.09) + 0.005, 0.0102, DYE)
	for k in 6:
		var x := (k + 0.5) / 6.0
		_gem(b, x, 0.0, 0.07, 0.1, 0.0102, DYE.lerp(MAT_B, 0.2))
		_gem(b, x, 0.0, 0.045, 0.066, 0.0108, MAT)
		_gem(b, x, 0.0, 0.02, 0.03, 0.0114, DARK)
		for s: float in [-1.0, 1.0]:
			_gem(b, x + 1.0 / 12.0 - (1.0 / 6.0 if k == 5 else 0.0) * 0.0, s * 0.135, 0.03 if k < 5 else 0.018, 0.034, 0.0102, DYE.lerp(MAT_B, 0.35))
	for x: float in [0.012, 0.988]:
		_flat(b, x - 0.012, x + 0.012, -h + 0.03, h - 0.03, 0.0104, DARK.lerp(MAT_B, 0.3))

## The same rolled up: radius 1, lying along z, to be scaled.
static func roll(b: MB) -> void:
	b.cyl(1.0, 1.0, WIDE, 0, 0, -WIDE * 0.5, MAT_B, MB.PANDAN, 14, Vector3(PI * 0.5, 0, 0), 0.1)
	for s: float in [-1.0, 1.0]:
		var z := s * WIDE * 0.5
		b.cyl(1.02, 1.02, 0.03, 0, 0, z - 0.015 - s * 0.016, DYE.lerp(MAT_B, 0.25), MB.PANDAN, 14, Vector3(PI * 0.5, 0, 0), 0.0)
		for k in 3:   # the turns of the mat, seen from the end
			Models._w_disc(b, Vector3(0, 0, z + s * (0.002 + 0.001 * k)), Vector3(0, 0, s), [0.98, 0.7, 0.42][k], [MAT, MAT_B.darkened(0.25), MAT][k], MB.PANDAN, 14)
		Models._w_disc(b, Vector3(0, 0, z + s * 0.005), Vector3(0, 0, s), 0.18, DARK, MB.COL, 8)

# ---------- the basket of greed ----------

static func chapan(b: MB) -> void:   # wide, flat-bottomed, open; its middle at the origin
	b.lathe(PackedVector2Array([Vector2(0.001, 0.006), Vector2(0.1, 0.004), Vector2(0.115, 0.03), Vector2(0.142, 0.125), Vector2(0.135, 0.125), Vector2(0.106, 0.034), Vector2(0.095, 0.014), Vector2(0.001, 0.014)]), 0, 0, 0, CANE, MB.WEAVE, 14)
	b.torus(0.139, 0.0085, 0, 0.126, 0, DYE.lerp(CANE, 0.3), MB.ROPE, 16, 4)
	b.torus(0.126, 0.005, 0, 0.066, 0, CANE.darkened(0.3), MB.ROPE, 16, 3)
	for s: float in [-1.0, 1.0]:   # eyes for the cord
		b.torus(0.016, 0.0045, 0.14, 0.108, s * 0.045, CANE.darkened(0.25), MB.ROPE, 8, 3)

## A cord of length 1 up along y, to be stretched from hand to basket.
static func cord(b: MB) -> void:
	b.cyl(0.0048, 0.0048, 1.0, 0, 0, 0, CANE.darkened(0.2), MB.ROPE, 5)

static func junk_basket(b: MB) -> void:   # its bottom is out and one side is gone
	b.lathe(PackedVector2Array([Vector2(0.034, 0.0), Vector2(0.05, 0.035), Vector2(0.056, 0.08), Vector2(0.052, 0.08), Vector2(0.046, 0.036), Vector2(0.031, 0.002)]), 0, -0.04, 0, CANE.darkened(0.3), MB.WEAVE, 9)
	for k in 5:
		var a := 0.4 + k * 0.32
		_rod(b, Vector3(cos(a) * 0.054, 0.035, sin(a) * 0.054), Vector3(cos(a + 0.15) * (0.075 + 0.01 * (k % 2)), 0.062 + 0.008 * (k % 3), sin(a + 0.15) * 0.075), 0.003, CANE.darkened(0.15), MB.BAMBOO, 3)

static func junk_gourd(b: MB) -> void:   # a drinking gourd with a crack right round
	b.lathe(PackedVector2Array([Vector2(0.001, -0.05), Vector2(0.034, -0.044), Vector2(0.05, -0.012), Vector2(0.036, 0.018), Vector2(0.017, 0.04), Vector2(0.015, 0.075), Vector2(0.001, 0.078)]), 0, 0, 0, Color(0.72, 0.5, 0.24), MB.PEEL, 10)
	b.tube(_v([Vector3(-0.03, 0.02, 0.026), Vector3(-0.012, 0.0, 0.049), Vector3(0.008, 0.008, 0.049), Vector3(0.02, -0.018, 0.045), Vector3(0.038, -0.026, 0.026)]), 0.004, DARK, MB.COL, 3)

static func junk_hat(b: MB) -> void:   # a sun hat with a bite out of its brim
	b.lathe(PackedVector2Array([Vector2(0.105, -0.014), Vector2(0.06, 0.012), Vector2(0.004, 0.04)]), 0, 0, 0, Color(0.72, 0.6, 0.34), MB.PALM, 11)
	b.lathe(PackedVector2Array([Vector2(0.004, 0.036), Vector2(0.06, 0.008), Vector2(0.105, -0.018)]), 0, 0, 0, Color(0.5, 0.38, 0.22), MB.PALM, 11)
	Models._w_poly(b, _v([Vector3(0.05, 0.02, 0.03), Vector3(0.09, 0.002, 0.056), Vector3(0.106, -0.006, 0.02), Vector3(0.062, 0.016, 0.004)]), DARK, MB.COL, Vector3(0.4, 0.9, 0.2))
	for k in 4:
		_rod(b, Vector3(0.09, -0.008, 0.04 - k * 0.018), Vector3(0.122, -0.02 - 0.005 * (k % 2), 0.05 - k * 0.022), 0.0026, Color(0.62, 0.5, 0.28), MB.PALM, 3)

static func junk_rag(b: MB) -> void:   # an old cloth, crumpled, two ends hanging
	b.sph(0.042, 0, 0, 0, Color(0.42, 0.46, 0.5), MB.COTTON, Vector3(1.2, 0.75, 1.0), 9, 6, 0.35, 3)
	b.sph(0.03, 0.035, 0.012, 0.016, Color(0.48, 0.52, 0.55), MB.COTTON, Vector3(1.1, 0.8, 1.0), 8, 5, 0.4, 7)
	Models._h_card(b, 0.05, 0.075, -0.026, -0.085, 0.03, Color(0.4, 0.44, 0.48), MB.COTTON)
	Models._h_card(b, 0.036, 0.055, 0.03, -0.062, 0.034, Color(0.46, 0.5, 0.53), MB.COTTON)

static func junk_mat(b: MB) -> void:   # the end of a mat, frayed
	b.cyl(0.026, 0.026, 0.15, 0, 0, -0.075, Color(0.6, 0.47, 0.29), MB.PANDAN, 9, Vector3(PI * 0.5, 0, 0))
	for k in 6:
		_rod(b, Vector3(cos(k * 1.05) * 0.02, sin(k * 1.05) * 0.02, 0.072), Vector3(cos(k * 1.05) * 0.036, sin(k * 1.05) * 0.03 - 0.008, 0.1 + 0.008 * (k % 3)), 0.003, Color(0.68, 0.54, 0.33), MB.PANDAN, 3)

## The good pot that somebody nearly gives away.
static func good_pot(b: MB) -> void:
	b.lathe(PackedVector2Array([Vector2(0.001, -0.055), Vector2(0.034, -0.052), Vector2(0.063, -0.016), Vector2(0.058, 0.02), Vector2(0.036, 0.04), Vector2(0.044, 0.058), Vector2(0.036, 0.058), Vector2(0.028, 0.04), Vector2(0.001, 0.036)]), 0, 0, 0, Color(0.66, 0.33, 0.2), MB.CLAY, 14)
	b.torus(0.0575, 0.0035, 0, 0.012, 0, Color(0.36, 0.18, 0.12), MB.CLAY, 14, 3)

# ---------- the seven plates ----------

static func plate(b: MB) -> void:   # a small brass dish on a foot
	b.lathe(PackedVector2Array([Vector2(0.024, 0.0), Vector2(0.02, 0.008), Vector2(0.036, 0.012), Vector2(0.046, 0.021), Vector2(0.043, 0.022), Vector2(0.033, 0.0155), Vector2(0.001, 0.014)]), 0, 0, 0, BRONZE.lightened(0.06), MB.GOLD, 14)

## A pinch of food: white here, its colour comes with the place (MultiMesh).
static func pinch(b: MB) -> void:
	b.sph(0.0135, 0, 0.004, 0, Color.WHITE, MB.EARTH, Vector3(1.0, 0.72, 1.0), 7, 4, 0.12, 5)

static func pua(b: MB) -> void:   # the cloth under them, lying: 0.42 wide (x), 0.52 along z
	var old := b.base
	b.base = old * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.0, -0.26))
	ModelsBorneo._pua(b, 0.42, 0.52, 0, 0, 0.0035, 0)
	b.base = old

static func food_bowl(b: MB, k: int) -> void:   # half a coconut shell, brim full; k 0..3 the food, 4 the eggs
	b.lathe(PackedVector2Array([Vector2(0.001, -0.022), Vector2(0.021, -0.017), Vector2(0.034, 0.0), Vector2(0.037, 0.016), Vector2(0.033, 0.016), Vector2(0.028, 0.004), Vector2(0.001, 0.002)]), 0, 0, 0, COCO, MB.PEEL, 12)
	if k < 4:
		b.sph(0.031, 0, 0.012, 0, FOOD[k], MB.EARTH, Vector3(1.0, 0.45, 1.0), 10, 5, 0.12, k)
	else:
		for q in 5:
			b.sph(0.0125, cos(q * 1.257) * 0.016, 0.017 + 0.003 * (q % 2), sin(q * 1.257) * 0.016, EGG, MB.LIMEWASH, Vector3(0.85, 1.0, 0.85), 7, 5)

# ---------- the cup, the gong, the tree ----------

static func cup(b: MB) -> void:   # small, of bamboo; what is in it hardly shows
	b.lathe(PackedVector2Array([Vector2(0.001, -0.017), Vector2(0.0165, -0.017), Vector2(0.0175, 0.019), Vector2(0.0145, 0.019), Vector2(0.014, 0.01)]), 0, 0, 0, Color(0.74, 0.72, 0.4), MB.BAMBOO, 11)
	b.torus(0.0176, 0.0026, 0, -0.004, 0, DYE, MB.ROPE, 11, 3)
	b.cyl(0.014, 0.014, 0.002, 0, 0.0095, 0, Color(0.95, 0.92, 0.82), MB.GLAZE, 11)

static func water(b: MB) -> void:   # half a gourd of water, for the children
	b.lathe(PackedVector2Array([Vector2(0.001, -0.02), Vector2(0.02, -0.014), Vector2(0.029, 0.004), Vector2(0.027, 0.012), Vector2(0.024, 0.006), Vector2(0.001, 0.003)]), 0, 0, 0, Color(0.86, 0.68, 0.34), MB.PEEL, 11)
	b.cyl(0.0245, 0.0245, 0.002, 0, 0.005, 0, Color(0.62, 0.78, 0.84), MB.GLAZE, 11)

## The gong, hung by its cord from the origin; its face to +z.
static func gong(b: MB) -> void:
	var c := -GONG_CORD - GONG_R
	for s: float in [-1.0, 1.0]:
		_rod(b, Vector3(0, 0, 0), Vector3(s * 0.062, c + GONG_R * 0.84, 0), 0.0045, DYE, MB.ROPE, 5)
	b.lathe(PackedVector2Array([Vector2(GONG_R * 0.93, -0.032), Vector2(GONG_R, 0.0), Vector2(GONG_R * 0.95, 0.012), Vector2(GONG_R * 0.7, 0.014), Vector2(GONG_R * 0.66, 0.02), Vector2(GONG_R * 0.34, 0.02), Vector2(GONG_R * 0.27, 0.041), Vector2(0.002, 0.048)]), 0, c, 0, BRONZE, MB.GOLD, 20, Vector3(PI * 0.5, 0, 0), 0.05)
	Models._w_disc(b, Vector3(0, c, -0.03), Vector3(0, 0, -1), GONG_R * 0.92, BRONZE.darkened(0.45), MB.GOLD, 18)
	b.torus(GONG_R * 0.7, 0.0028, 0, c, 0.0165, BRONZE.darkened(0.35), MB.GOLD, 18, 3, Vector3(PI * 0.5, 0, 0))

static func pole(b: MB) -> void:   # along x, 0.62 long, its middle at the origin
	b.cyl(0.0125, 0.0125, 0.62, -0.31, 0, 0, Color(0.7, 0.58, 0.32), MB.BAMBOO, 7, Vector3(0, 0, -PI * 0.5))

static func frame(b: MB) -> void:   # two forked posts and a bar: the gong hangs from its middle, 0.44 up
	for s: float in [-1.0, 1.0]:
		_rod(b, Vector3(s * 0.17, 0, 0), Vector3(s * 0.165, 0.46, 0), 0.012, ModelsBorneo.BELIAN, MB.WOOD, 6, 0.01)
		b.box(0.03, 0.02, 0.15, s * 0.17, 0, 0, ModelsBorneo.BELIAN, MB.WOOD)
		b.torus(0.014, 0.004, s * 0.165, 0.442, 0, DYE, MB.ROPE, 8, 3, Vector3(0, 0, PI * 0.5))
	_rod(b, Vector3(-0.215, 0.447, 0), Vector3(0.215, 0.447, 0), 0.011, Color(0.7, 0.58, 0.32), MB.BAMBOO, 7)

static func cover(b: MB) -> void:   # the cloth that is laid over the gong when the feast is over: from the origin down
	var y := 0.02
	for s: float in [-1.0, 1.0]:
		var old := Models._h_in(b, 0, 0, s * 0.052, 0.0 if s > 0.0 else PI)
		ModelsBorneo._pua(b, 0.27, 0.31, 0, y, 0.0, 1)
		b.base = old
	b.box(0.27, 0.012, 0.106, 0, y - 0.008, 0, ModelsBorneo.DEEP, MB.CLOTH)
	for s: float in [-1.0, 1.0]:
		b.box(0.006, 0.24, 0.09, s * 0.133, y - 0.25, 0, ModelsBorneo.DEEP.darkened(0.12), MB.COTTON)

static func folded(b: MB) -> void:   # a pua folded small, borne on both forearms
	b.box(0.17, 0.018, 0.1, 0, 0, 0.0, ModelsBorneo.DEEP, MB.CLOTH)
	b.box(0.166, 0.017, 0.096, 0, 0.018, 0.002, Color(0.52, 0.13, 0.09), MB.CLOTH)
	for s: float in [-1.0, 1.0]:
		b.box(0.014, 0.037, 0.102, s * 0.07, 0, 0.001, ModelsBorneo.CREAM, MB.COTTON)
	for q in 3:
		_gem(b, (q - 1) * 0.04, 0.0, 0.016, 0.03, 0.0362, ModelsBorneo.CREAM if q != 1 else YELLOW, MB.COTTON)

static func ranyai(b: MB) -> void:   # the little tree the first dance goes round
	var h := 0.56
	b.lathe(PackedVector2Array([Vector2(0.001, 0.0), Vector2(0.04, 0.0), Vector2(0.056, 0.03), Vector2(0.05, 0.07), Vector2(0.034, 0.086), Vector2(0.038, 0.096), Vector2(0.001, 0.09)]), 0, 0, 0, ModelsBorneo.EARTHJ, MB.GLAZE, 12)
	_rod(b, Vector3(0, 0.08, 0), Vector3(0, h, 0), 0.0095, Color(0.62, 0.66, 0.34), MB.BAMBOO, 6, 0.006)
	for t in 2:
		var y := h * (0.9 - 0.27 * t)
		var r := 0.062 + 0.035 * t
		b.torus(r, 0.0055, 0, y, 0, [ModelsBorneo.RED, YELLOW][t], MB.ROPE, 14, 3)
		for q in 2:
			var d := Vector3(r, 0, 0) if q == 0 else Vector3(0, 0, r)
			_rod(b, Vector3(0, y, 0) - d, Vector3(0, y, 0) + d, 0.0035, Models.WM, MB.WOOD, 4)
		b.sway = 0.25
		var n := 6 + t * 2
		for k in n:
			var a := TAU * k / n + t * 0.5
			var p := Vector3(cos(a) * r, y, sin(a) * r)
			_rod(b, p, p - Vector3(0, 0.03, 0), 0.0016, CREAM, MB.ROPE, 3)
			match k % 3:
				0:
					var old := Models._h_in(b, p.x, p.y, p.z, PI * 0.25)
					Models._h_card(b, 0.034, 0.085, 0, -0.095, 0, ModelsBorneo.DEEP, MB.CLOTH)
					Models._h_card(b, 0.034, 0.012, 0, -0.07, 0.003, ModelsBorneo.CREAM, MB.COTTON)
					Models._h_card(b, 0.034, 0.01, 0, -0.095, 0.003, YELLOW, MB.COTTON)
					b.base = old
				1:
					b.box(0.026, 0.026, 0.026, p.x, p.y - 0.056, p.z, Color(0.55, 0.68, 0.28), MB.PANDAN, Vector3(0, a, 0))
				_:
					b.sph(0.0155, p.x, p.y - 0.044, p.z, [YELLOW, ModelsBorneo.RED][(k + t) % 2], MB.PEEL, Vector3(1, 1.15, 1), 7, 5)
		b.sway = 0.0
	b.sway = 0.35
	for k in 7:
		b.frond(0.13, 0.032, 0.45, 0, h, 0, TAU * k / 7.0, 0.8, Color(0.45, 0.62, 0.25), Color(0.85, 0.78, 0.3))
	b.sway = 0.0

# ---------- the fire of the harvest evening (HarvestFire) ----------

static func pyre(b: MB) -> void:   # split wood laid like a tent over a cross of thicker pieces
	for k in 9:
		var a := TAU * k / 9.0 + 0.1 * sin(k * 2.3)
		_rod(b, Vector3(cos(a) * 0.2, 0.0, sin(a) * 0.2), Vector3(-cos(a) * 0.02, 0.24 + 0.02 * (k % 3), -sin(a) * 0.02), 0.017, Color(0.4, 0.27, 0.18).darkened(0.1 * (k % 3)), MB.WOOD, 6, 0.012)

static func woodpile(b: MB) -> void:   # what is still to be burnt
	for row in 3:
		for k in 4 - row:
			var x := (k - (3 - row) * 0.5) * 0.062
			_rod(b, Vector3(x, 0.03 + row * 0.052, -0.15 + 0.012 * ((k + row) % 3)), Vector3(x + 0.004, 0.03 + row * 0.052, 0.15), 0.028, Color(0.46, 0.32, 0.21).darkened(0.07 * ((k + row) % 3)), MB.WOOD, 7, 0.026)

static func billet(b: MB) -> void:   # one log, held across the body
	_rod(b, Vector3(-0.12, 0, 0), Vector3(0.12, 0.004, 0), 0.024, Color(0.46, 0.32, 0.21), MB.WOOD, 7, 0.021)

static func brand(b: MB) -> void:   # a stick alight at one end
	_rod(b, Vector3(-0.09, 0, 0), Vector3(0.1, 0.0, 0.03), 0.011, Color(0.36, 0.24, 0.16), MB.WOOD, 6, 0.013)
	b.sph(0.017, 0.105, 0.002, 0.032, Color(1.0, 0.45, 0.08), MB.GLOW, Vector3.ONE, 7, 4)
	b.cyl(0.0, 0.018, 0.07, 0.105, 0.0, 0.032, Later.of("staged").FLAME, MB.FIRE, 6)
