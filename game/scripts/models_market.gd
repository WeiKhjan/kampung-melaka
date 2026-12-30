class_name ModelsMarket
## The Barter Market, 2 x 2: a stall open on every side under a high thatched roof, so that whoever keeps it, the scales
## and the goods can be seen from wherever the camera looks. What always stands there (sacks, jars, pots, cloth, the hens
## in their coops) is the building itself; what is fresh every morning (fish, fruit, greens) lies in the slanting trays
## before the counter and on it, grows less as the day goes on, and is under a cloth at night (day_mesh, put there by Market).
##
## people: the trader stands on the boards behind the counter at z 0.79 (x 0.7..1.3), KEEP_Y high, and faces +z; customers come to z 1.6 (Market.SPOTS).

const WOOD := Color(0.5, 0.35, 0.22)
const DARK := Color(0.4, 0.27, 0.17)
const BAMBOO := Color(0.78, 0.7, 0.42)
const RED := Color(0.78, 0.2, 0.15)
const CREAM := Color(0.95, 0.9, 0.78)
const EAVE := 1.17          # how high the roof begins: over the heads and out of the camera's way
const TOP := 0.31           # the top of the counter: as high as the hips of whoever keeps it
const KEEP_Y := 0.1         # the boards the keeper stands on
const PAN := TOP + 0.085    # where the pans of the scales hang
const TRAYS := [0.6, 0.86, 1.14, 1.4]   # the slanting trays before the counter
const FULL := 3             # how much lies there in the morning: 3, 2, 1 as the day goes on

static func tukar(b: MB, lvl: int) -> void:
	b.quad(1.94, 1.94, 1.0, 0.01, 1.0, Color(0.57, 0.47, 0.36), MB.EARTH)
	b.box(1.66, 0.07, 1.06, 1.0, 0.0, 0.72, WOOD.lightened(0.08), MB.WOOD)
	for x: float in [0.22, 1.78]:
		b.cyl(0.026, 0.032, EAVE + 0.04, x, 0.0, 0.24, DARK, MB.WOOD, 6)
		b.cyl(0.026, 0.032, EAVE + 0.04, x, 0.0, 1.21, DARK, MB.WOOD, 6)
		b.tube(PackedVector3Array([Vector3(x, EAVE - 0.2, 1.21), Vector3(x, EAVE - 0.01, 1.42)]), 0.013, DARK, MB.WOOD, 5)
	b.roof(1.92, 0.36, 1.46, 1.0, EAVE, 0.79, Models._th(1), false, 0.3, 0.05, 0.04, 0.04, MB.THATCH)
	# red and cream along the eaves, short enough to see everybody under it
	for k in 9:
		var x := 0.2 + k * 0.2
		b.sway = 0.25
		b.box(0.196, 0.075, 0.01, x, EAVE - 0.075, 1.5, RED if k % 2 == 0 else CREAM, MB.COTTON)
	b.sway = 0.0
	# the counter with a runner of batik, and the scales (dacing): a post, a beam and two pans
	b.box(1.1, TOP - 0.09, 0.26, 1.0, 0.07, 1.08, WOOD, MB.WOOD)
	b.box(1.18, 0.02, 0.32, 1.0, TOP - 0.02, 1.08, WOOD.lightened(0.15), MB.WOOD)
	b.box(1.1, KEEP_Y - 0.07, 0.27, 1.0, 0.07, 0.775, WOOD.lightened(0.05), MB.WOOD)   # boards to stand on
	b.box(0.3, 0.006, 0.324, 1.0, TOP, 1.08, Color(0.16, 0.36, 0.5), MB.CLOTH)
	var brass := Color(0.84, 0.66, 0.26)
	b.cyl(0.03, 0.036, 0.014, 1.0, TOP + 0.004, 1.04, brass, MB.GOLD, 10)
	b.cyl(0.008, 0.012, 0.2, 1.0, TOP, 1.04, brass, MB.GOLD, 6)
	b.box(0.3, 0.012, 0.012, 1.0, TOP + 0.19, 1.04, brass, MB.GOLD, Vector3(0, 0, 0.08))
	for s: float in [-1.0, 1.0]:
		b.cyl(0.003, 0.003, 0.1, 1.0 + s * 0.14, PAN + 0.01 + s * 0.012, 1.04, DARK, MB.ROPE, 3)
		b.cyl(0.055, 0.036, 0.014, 1.0 + s * 0.14, PAN + s * 0.012, 1.04, brass, MB.GOLD, 10)
	b.sph(0.032, 0.86, PAN, 1.04, Color(0.95, 0.92, 0.82), MB.COL, Vector3(1, 0.6, 1), 7, 4)   # rice in one pan
	for k in 3:   # tin ingots, and the takings in a coconut shell
		b.box(0.08, 0.026, 0.04, 1.52, TOP + k * 0.026, 1.0 + 0.012 * k, Color(0.72, 0.74, 0.78), MB.GOLD)
	b.lathe(PackedVector2Array([Vector2(0.014, 0), Vector2(0.034, 0.014), Vector2(0.038, 0.03), Vector2(0.03, 0.026)]), 1.4, TOP, 0.98, Color(0.38, 0.25, 0.16), MB.WOOD, 9)
	b.cyl(0.028, 0.028, 0.006, 1.4, TOP + 0.018, 0.98, Color(0.95, 0.78, 0.25), MB.GOLD, 9)
	# the four trays leaning on the counter's front; what is in them is the day's (day_mesh)
	for x: float in TRAYS:
		_tray(b, x)
	# on the ground at the left: open sacks of rice and spice; at the right: pots and jars, and hens in a coop
	Props.spice(b, 0.2, 0.01, 1.42, Color(0.95, 0.91, 0.8))
	Props.spice(b, 0.17, 0.01, 1.64, Color(0.86, 0.55, 0.12))
	Props.jar(b, 1.82, 0.01, 1.42, Color(0.66, 0.36, 0.22))
	Props.jar(b, 1.68, 0.01, 1.36, Color(0.5, 0.3, 0.2))
	_coop(b, 1.79, 1.7, 0)
	# behind: more of everything
	for k in 3:
		b.sph(0.1, 0.36 + (k % 2) * 0.17, 0.07 + 0.07 * float(k / 2) + 0.06, 0.4 + 0.05 * k, Color(0.82, 0.74, 0.56).darkened(0.06 * k), MB.PANDAN, Vector3(1.0, 0.75, 0.85), 8, 5, 0.1, k)
	Props.basket(b, 0.82, 0.07, 0.36, Color(0.86, 0.13, 0.09))
	Props.basket(b, 1.04, 0.07, 0.32, Color(0.34, 0.6, 0.22))
	Props.tempayan(b, 1.58, 0.07, 0.4)
	if lvl >= 2:   # a table of cloth at the right-hand end, strings of chillies and onions, lanterns under the eaves
		b.box(0.2, 0.26, 0.5, 1.66, 0.07, 0.8, WOOD, MB.WOOD)
		var pal := [Color(0.72, 0.16, 0.24), Color(0.17, 0.4, 0.58), Color(0.9, 0.68, 0.24), Color(0.24, 0.52, 0.38), Color(0.5, 0.24, 0.5)]
		for k in 5:
			b.cyl(0.032, 0.032, 0.17, 1.575, 0.362, 0.62 + k * 0.088, pal[k], MB.COTTON, 8, Vector3(0, 0, -PI * 0.5), 0.1)
		b.box(0.012, 0.17, 0.2, 1.768, 0.15, 0.74, pal[0], MB.SONGKET)
		b.box(0.012, 0.13, 0.14, 1.768, 0.19, 0.95, pal[1], MB.COTTON)
		for q: Array in [[0.44, Color(0.86, 0.13, 0.09)], [1.56, Color(0.8, 0.62, 0.42)]]:
			b.cyl(0.002, 0.002, 0.08, q[0], EAVE - 0.1, 1.28, DARK, MB.ROPE, 3)
			for k in 7:
				b.sph(0.022, float(q[0]) + 0.014 * (k % 2) - 0.007, EAVE - 0.11 - k * 0.024, 1.28 + 0.01 * ((k * 2) % 3 - 1), q[1], MB.PEEL, Vector3(1, 1.2, 1), 5, 3)
		for x: float in [0.3, 1.7]:
			b.cyl(0.002, 0.002, 0.08, x, EAVE - 0.14, 1.4, DARK, MB.ROPE, 3)
			b.sph(0.045, x, EAVE - 0.18, 1.4, Color(0.9, 0.25, 0.15), MB.COTTON, Vector3(1, 1.15, 1), 8, 5)
		Props.basket(b, 0.36, 0.01, 1.86, Color(0.93, 0.68, 0.2))
	if lvl >= 3:   # a carved signboard over the eaves, a chest for the takings, a second coop, porcelain on the shelf
		b.box(0.84, 0.15, 0.03, 1.0, EAVE + 0.07, 1.5, Color(0.35, 0.16, 0.12), MB.WOOD, Vector3(-0.12, 0, 0))
		b.box(0.72, 0.085, 0.012, 1.0, EAVE + 0.105, 1.518, Color(0.9, 0.74, 0.3), MB.GOLD, Vector3(-0.12, 0, 0))
		var red := Color(0.42, 0.12, 0.1)   # the scales carved on it, between two flowers
		b.box(0.16, 0.009, 0.006, 1.0, EAVE + 0.168, 1.518, red, MB.WOOD)
		b.box(0.01, 0.062, 0.006, 1.0, EAVE + 0.118, 1.524, red, MB.WOOD)
		for s: float in [-1.0, 1.0]:
			b.box(0.005, 0.03, 0.006, 1.0 + s * 0.07, EAVE + 0.14, 1.521, red, MB.WOOD)
			b.box(0.055, 0.012, 0.006, 1.0 + s * 0.07, EAVE + 0.13, 1.523, red, MB.WOOD)
			for k in 5:
				var q := k * TAU / 5.0
				b.sph(0.014, 1.0 + s * 0.24 + cos(q) * 0.02, EAVE + 0.147 + sin(q) * 0.02, 1.522, red, MB.COL, Vector3(1, 1, 0.35), 6, 4)
		b.box(0.26, 0.14, 0.17, 0.42, 0.07, 0.8, Color(0.36, 0.22, 0.14), MB.WOOD)
		b.box(0.27, 0.02, 0.05, 0.42, 0.16, 0.8, Color(0.9, 0.72, 0.3), MB.GOLD)
		_coop(b, 0.2, 1.88, 1)
		b.box(0.62, 0.02, 0.16, 1.14, 0.5, 0.2, WOOD.lightened(0.1), MB.WOOD)
		for x: float in [0.86, 1.42]:
			b.box(0.03, 0.44, 0.14, x, 0.07, 0.2, WOOD, MB.WOOD)
		for k in 4:
			b.lathe(PackedVector2Array([Vector2(0.02, 0), Vector2(0.045, 0.03), Vector2(0.03, 0.075), Vector2(0.018, 0.09), Vector2(0.026, 0.105)]), 0.94 + k * 0.135, 0.52, 0.2, [Color(0.9, 0.93, 0.95), Color(0.3, 0.45, 0.68), Color(0.55, 0.72, 0.62), Color(0.9, 0.93, 0.95)][k], MB.GLAZE, 10)

## Where the bottom of a tray lies and how it leans.
static func _lean(b: MB, x: float) -> Transform3D:
	return b.base * Transform3D(Basis(Vector3.RIGHT, 0.62), Vector3(x, 0.2, 1.31))

static func _tray(b: MB, x: float) -> void:
	var old := b.base
	for s: float in [-0.1, 0.1]:
		b.box(0.016, 0.13, 0.016, x + s, 0.0, 1.4, DARK, MB.WOOD)
	b.base = _lean(b, x)
	b.box(0.245, 0.012, 0.25, 0, 0, 0, Color(0.72, 0.57, 0.34), MB.WEAVE)
	for s: float in [-1.0, 1.0]:
		b.box(0.012, 0.037, 0.25, s * 0.118, 0.003, 0, WOOD, MB.WOOD)
		b.box(0.245, 0.037, 0.012, 0, 0.003, s * 0.121, WOOD, MB.WOOD)
	b.base = old

## A bell of split bamboo with a hen inside, seen through it, and one that has got out from under.
static func _coop(b: MB, x: float, z: float, k: int) -> void:
	var cane := Color(0.82, 0.66, 0.4)
	for h: Array in [[0.012, 0.118], [0.075, 0.112], [0.13, 0.085]]:
		b.torus(h[1], 0.006, x, h[0], z, cane, MB.BAMBOO, 14, 4)
	for q in 11:
		var a := q * TAU / 11.0
		var d := Vector3(cos(a), 0, sin(a))
		b.tube(PackedVector3Array([Vector3(x, 0.01, z) + d * 0.118, Vector3(x, 0.08, z) + d * 0.111, Vector3(x, 0.14, z) + d * 0.078, Vector3(x, 0.175, z) + d * 0.022]), 0.0045, cane.darkened(0.12 * (q % 2)), MB.BAMBOO, 4)
	b.torus(0.026, 0.008, x, 0.178, z, cane.darkened(0.2), MB.ROPE, 9, 4)
	_hen(b, x, z, 0.7 + k, Color(0.72, 0.34, 0.14) if k == 0 else Color(0.93, 0.9, 0.84))

static func _hen(b: MB, x: float, z: float, turn: float, col: Color) -> void:
	var old := b.base
	b.base = old * Transform3D(Basis(Vector3.UP, turn), Vector3(x, 0, z))
	b.sph(0.042, 0, 0.055, 0, col, MB.COL, Vector3(0.85, 0.85, 1.2), 7, 5)
	b.sph(0.03, 0, 0.082, -0.048, col.darkened(0.25), MB.COL, Vector3(0.5, 1.1, 0.8), 6, 4)
	b.sph(0.023, 0, 0.1, 0.04, col.lightened(0.08), MB.COL, Vector3.ONE, 6, 4)
	b.sph(0.01, 0, 0.123, 0.04, Color(0.85, 0.12, 0.1), MB.COL, Vector3(0.5, 1, 1.3), 5, 3)
	b.cyl(0.0, 0.007, 0.018, 0, 0.098, 0.06, Color(0.95, 0.7, 0.2), MB.COL, 5, Vector3(PI * 0.5, 0, 0))
	b.base = old

# ---------- what changes in the day ----------

const DAY := [   # what is in the four trays: [below, two on top, how big one is]
	[Color(0.96, 0.59, 0.17), Color(1.0, 0.71, 0.24), Color(0.86, 0.36, 0.16), 0.026],    # mangoes
	[Color(0.3, 0.54, 0.2), Color(0.44, 0.68, 0.28), Color(0.7, 0.82, 0.42), 0.032],       # greens
	[Color(0.62, 0.14, 0.24), Color(0.78, 0.2, 0.26), Color(0.5, 0.12, 0.26), 0.02],       # rambutans
	[Color(1.0, 0.76, 0.24), Color(1.0, 0.82, 0.32), Color(0.84, 0.74, 0.28), 0.024],       # bananas
]
static var _day := {}

## The fresh goods: `left` 3 in the morning .. 1 towards evening, 0 = put away for the night, a cloth over it all.
static func day_mesh(left: int) -> ArrayMesh:
	if not _day.has(left):
		var b := MB.new()
		if left <= 0:
			_covered(b)
		else:
			_fresh(b, left)
		_day[left] = b.build()
	return _day[left]

static func _fresh(b: MB, left: int) -> void:
	var old := b.base
	for t in TRAYS.size():
		var c: Array = DAY[t]
		var s: float = c[3]
		b.base = old
		b.base = _lean(b, TRAYS[t])
		var rows: int = [0, 2, 3, 4][left]     # (sold from the top edge down)
		for row in rows:
			var z := 0.088 - row * 0.053
			var n := 5 if t != 3 else 4
			for k in n:
				if left < FULL and row == rows - 1 and (k + t) % 2 == 0:
					continue
				var x := (k - (n - 1) * 0.5) * 0.044 + 0.008 * (row % 2)
				if t == 3:   # hands of bananas
					b.tube(PackedVector3Array([Vector3(x * 1.15, 0.016, z + 0.03), Vector3(x * 1.2, 0.034, z), Vector3(x, 0.024, z - 0.03)]), 0.0125, c[(k + row) % 3], MB.PEEL, 5, 0.009)
				else:
					b.sph(s, x, 0.016 + s * 0.6, z, c[(k + row * 2) % 3], MB.PEEL, Vector3(1, 0.85, 1.12), 6, 4, 0.3 if t == 1 else 0.05, k + row)
	b.base = old
	# the catch on a banana leaf at the left end of the counter, a heap of limes and a pumpkin at the right
	b.box(0.3, 0.006, 0.2, 0.64, TOP, 1.08, Color(0.28, 0.54, 0.22), MB.PEEL, Vector3(0, 0.08, 0))
	b.box(0.3, 0.004, 0.012, 0.64, TOP + 0.005, 1.08, Color(0.6, 0.74, 0.4), MB.PEEL, Vector3(0, 0.08, 0))
	for k in left * 2:
		Models._w_fish(b, 0.53 + k * 0.045, TOP + 0.008, 0.99 + 0.012 * (k % 2), 0.17, Color(0.74, 0.82, 0.88) if k % 3 != 1 else Color(0.9, 0.56, 0.44), true)
	for k in [0, 3, 6, 10][left]:
		var row: int = 0 if k < 6 else (1 if k < 9 else 2)
		var a: float = k * TAU / (6.0 if row == 0 else 3.0)
		var r: float = [0.05, 0.028, 0.0][row]
		b.sph(0.024, 1.47 + cos(a) * r, TOP + 0.022 + row * 0.034, 1.145 + sin(a) * r, Color(0.55, 0.74, 0.22).lightened(0.08 * (k % 2)), MB.PEEL, Vector3.ONE, 6, 4)

## Put away: a cloth over the counter and one over the trays, tucked in at the corners.
static func _covered(b: MB) -> void:
	var blue := Color(0.2, 0.36, 0.46)
	b.box(1.2, 0.05, 0.34, 1.0, TOP, 1.08, blue, MB.COTTON)
	for k in 5:   # what lies under it shows as lumps
		b.sph(0.085, 0.56 + k * 0.22, TOP + 0.045, 1.08, blue.lightened(0.03 * (k % 2)), MB.COTTON, Vector3(1.25, 0.6 if k != 2 else 0.4, 1.3), 9, 5)
	var old := b.base
	b.base = old * Transform3D(Basis(Vector3.RIGHT, 0.62), Vector3(1.0, 0.232, 1.32))
	b.box(1.1, 0.03, 0.29, 0, 0, 0, Color(0.72, 0.6, 0.4), MB.PANDAN)
	b.base = old
	for x: float in [0.5, 1.5]:
		b.box(0.02, 0.12, 0.35, x + (0.1 if x > 1.0 else -0.1), TOP - 0.1, 1.08, blue.darkened(0.12), MB.COTTON)
