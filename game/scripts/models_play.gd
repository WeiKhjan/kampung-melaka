class_name ModelsPlay
## Models that belong to the gameplay stage: the chilli farm, and the second menu entry of the burial ground.
## Called from the dispatcher in models.gd (one line); everything is built with the shared mesh builder.

const EARTH := Color(0.5, 0.39, 0.27)
const BED := Color(0.42, 0.31, 0.21)
const BAMBOO := Color(0.78, 0.7, 0.42)
const LEAFC := Color(0.25, 0.52, 0.2)
const CHILLI := Color(0.86, 0.13, 0.09)

static func build(b: MB, id: String, lvl: int) -> void:
	match id:
		"ladang": ladang(b, lvl)
		"kubur_cina": ModelsTown.kubur(b, lvl, 1)
		"semaian": semaian(b, lvl)
		"tukar": tukar(b, lvl)

## One young tree in its bag of earth (or straight in a bed when bag is false), h tall.
static func _sapling(b: MB, x: float, y: float, z: float, h: float, seed_: int, bag := true) -> void:
	if bag:
		b.cyl(0.03, 0.036, 0.06, x, y, z, Color(0.2, 0.19, 0.18), MB.COL, 6)
		b.cyl(0.028, 0.028, 0.006, x, y + 0.058, z, BED.darkened(0.15), MB.COL, 6)
		y += 0.05
	b.cyl(0.006, 0.01, h, x, y, z, Color(0.4, 0.3, 0.18), MB.COL, 4)
	var g := Color(0.17, 0.46, 0.13).lightened(0.05 * float(seed_ % 3))
	b.sph(0.026 + h * 0.15, x, y + h * 0.8, z, g, MB.COL, Vector3(1.0, 0.75, 1.0), 6, 4, 0.3, seed_)
	if h > 0.14:
		b.sph(0.02 + h * 0.11, x + 0.015, y + h * 1.06, z - 0.01, g.lightened(0.1), MB.COL, Vector3(0.9, 0.9, 0.9), 6, 3, 0.3, seed_ + 3)

## Tree nursery, 2 x 2. Seedling trays under a shade roof at the back, two beds of young trees that get taller
## row by row, and bagged saplings by the gate ready to be carried out to the clearings.
# people: paths at z 0.92 (shade house, face -z), z 1.31 (between the beds) and z 1.76 (front); the bagged saplings
# stand along x 1.6..1.85; the gate is the gap in the front fence at x 0.85..1.2.
static func semaian(b: MB, lvl: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 311 + lvl
	b.quad(1.92, 1.92, 1.0, 0.01, 1.0, EARTH.lightened(0.06))
	# the shade house: bamboo posts, a lean-to roof of palm leaf (attap from level 2), split-bamboo benches with trays
	var x0 := 0.14
	var x1 := 1.3 if lvl < 3 else 1.4
	for x: float in [x0, (x0 + x1) * 0.5, x1]:
		b.cyl(0.02, 0.022, 0.54, x, 0, 0.14, BAMBOO.darkened(0.12), MB.COL, 5)
		b.cyl(0.02, 0.022, 0.4, x, 0, 0.72, BAMBOO.darkened(0.12), MB.COL, 5)
	var mid := (x0 + x1) * 0.5
	b.box(x1 - x0 + 0.12, 0.025, 0.72, mid, 0.465, 0.43, (Color(0.5, 0.47, 0.25) if lvl == 1 else Models._th(1)), MB.THATCH, Vector3(0.24, 0, 0))
	for k in 5:   # slats that let a little sun through
		b.box(x1 - x0 + 0.16, 0.012, 0.02, mid, 0.495 - (k - 2) * 0.034, 0.43 + (k - 2) * 0.14, BAMBOO.darkened(0.2), MB.COL, Vector3(0.24, 0, 0))
	b.box(x1 - x0 - 0.1, 0.02, 0.36, mid, 0.2, 0.42, BAMBOO, MB.COL)
	for x: float in [x0 + 0.1, x1 - 0.1]:
		for z: float in [0.27, 0.57]:
			b.cyl(0.012, 0.012, 0.2, x, 0, z, BAMBOO.darkened(0.25), MB.COL, 4)
	var trays := int((x1 - x0 - 0.16) / 0.27)
	for k in trays:
		var tx := x0 + 0.2 + k * 0.27
		b.box(0.22, 0.03, 0.3, tx, 0.21, 0.42, Color(0.36, 0.26, 0.17), MB.WOOD)
		b.box(0.19, 0.012, 0.27, tx, 0.236, 0.42, BED.darkened(0.2), MB.COL)
		for i in 3:
			for j in 4:   # seedlings just through the earth
				b.sph(0.016 + 0.004 * ((i + j + k) % 3), tx - 0.06 + i * 0.06, 0.25, 0.31 + j * 0.07, Color(0.3, 0.6, 0.2), MB.COL, Vector3(1, 0.8, 1), 5, 3)
	# two raised beds: the young trees stand in rows, taller toward the gate side
	for r in 2:
		var z := 1.12 + r * 0.4
		b.box(1.2, 0.05, 0.24, 0.74, 0.008, z, BED, MB.COL)
		b.box(1.14, 0.02, 0.18, 0.74, 0.05, z, BED.darkened(0.18), MB.COL)
		for k in 7:
			var h := (0.07 + 0.022 * k + 0.05 * r) * rng.randf_range(0.9, 1.1)
			for s: float in [-0.045, 0.045]:
				_sapling(b, 0.2 + k * 0.18, 0.062, z + s, h, k + r * 7, false)
	# bagged saplings ready to go, more of them with each level; the carrying basket, a watering jar, a hoe
	for k in 4 + lvl * 3:
		_sapling(b, 1.62 + (k % 3) * 0.1, 0.0, 0.92 + float(k / 3) * 0.11 + (k % 3) * 0.02, 0.2 + 0.05 * rng.randf(), k)
	Props.basket(b, 1.44, 0.0, 1.76, LEAFC.lightened(0.15))
	Props.tempayan(b, 0.22, 0.0, 1.78)
	b.cyl(0.008, 0.008, 0.5, 1.84, 0.0, 1.72, Color(0.52, 0.38, 0.22), MB.COL, 4, Vector3(0.25, 0, 0.1))
	b.box(0.09, 0.012, 0.07, 1.85, 0.02, 1.8, Color(0.4, 0.4, 0.42), MB.COL, Vector3(0.6, 0, 0))
	if lvl >= 2:   # a young shade tree in the corner, grown from the nursery's own seed
		ModelsTown._tree(b, 1.72, 0, 0.4, 0.7 + 0.2 * (lvl - 2), 0.3 + 0.06 * (lvl - 2), 57, 0.2, 14, 3)
	# bamboo fence: back, both sides and the front, with a gap for the gate
	for q: Array in [[0.05, 0.05, 1.95, 0.05], [1.95, 0.05, 1.95, 1.95], [0.05, 0.05, 0.05, 1.95], [0.05, 1.95, 0.85, 1.95], [1.2, 1.95, 1.95, 1.95]]:
		var p0 := Vector3(q[0], 0, q[1])
		var p1 := Vector3(q[2], 0, q[3])
		for h: float in [0.08, 0.17]:
			b.tube(PackedVector3Array([p0 + Vector3(0, h, 0), p1 + Vector3(0, h, 0)]), 0.01, BAMBOO, MB.COL, 4)
		var n := int(ceil(p0.distance_to(p1) / 0.24))
		for k in n + 1:
			var p := p0.lerp(p1, float(k) / n)
			b.cyl(0.011, 0.012, 0.22, p.x, 0, p.z, BAMBOO.darkened(0.1), MB.COL, 4)

## Chilli farm, 2 x 2. Three raised beds of chilli bushes with clear paths between them for the pickers.
# people: pickers walk the paths z 0.62 / 1.02 / 1.42 (x 0.2..1.5) and face -z to the bed behind; drying mats at
# x 1.74; the gate is the gap in the front fence at x 0.85..1.2.
static func ladang(b: MB, lvl: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77 + lvl
	b.quad(1.92, 1.92, 1.0, 0.01, 1.0, EARTH)
	for r in 3:
		var z := 0.38 + r * 0.42
		b.box(1.4, 0.05, 0.25, 0.82, 0.008, z, BED, MB.COL)
		b.box(1.34, 0.02, 0.19, 0.82, 0.05, z, BED.darkened(0.18), MB.COL)
		for k in 6:
			var x := 0.2 + k * 0.248 + rng.randf_range(-0.02, 0.02)
			var h := (0.07 + 0.02 * lvl) * rng.randf_range(0.85, 1.15)
			b.cyl(0.008, 0.012, h, x, 0.06, z, Color(0.36, 0.3, 0.16), MB.COL, 4)
			if lvl >= 2:   # each bush tied to a bamboo stake
				b.cyl(0.006, 0.007, h + 0.16, x + 0.04, 0.06, z - 0.03, BAMBOO, MB.COL, 4)
			# a low spreading bush, hung all round with chillies
			b.sph(0.1, x, 0.06 + h, z, LEAFC.lightened(0.1 * rng.randf()), MB.COL, Vector3(1.0, 0.55, 0.95), 7, 4, 0.3, k + r * 9)
			b.sph(0.065, x + 0.02, 0.06 + h + 0.045, z - 0.01, LEAFC.lightened(0.18), MB.COL, Vector3(1.0, 0.6, 1.0), 6, 3, 0.3, k + r * 5)
			for c in 5 + lvl:   # red, a few still green
				var a := c * TAU / (5.0 + lvl) + rng.randf() * 0.6
				var rr := rng.randf_range(0.075, 0.105)
				var col := CHILLI if rng.randf() > 0.2 else Color(0.55, 0.75, 0.2)
				var cy := 0.045 + h * rng.randf_range(0.3, 0.9)
				if Models.fruit_at(Vector3(x + cos(a) * rr, cy, z + sin(a) * rr), Vector3(0.3 * sin(a), 0, -0.3 * cos(a))):
					continue
				b.cyl(0.013, 0.004, 0.065, x + cos(a) * rr, cy, z + sin(a) * rr, col, MB.COL, 4, Vector3(0.3 * sin(a), 0, -0.3 * cos(a)))
	# chillies drying in the sun on pandan mats (on a bamboo rack from level 2)
	var my := 0.014 if lvl == 1 else 0.2
	for k in 1 + lvl:
		var mz := 0.42 + k * (0.4 if lvl < 3 else 0.3)
		b.box(0.3, 0.014, 0.26, 1.74, my, mz, Color(0.86, 0.73, 0.46), MB.PANDAN)
		b.box(0.24, 0.016, 0.2, 1.74, my + 0.012, mz, CHILLI.darkened(0.1 * (k % 2)), MB.COL)
		if lvl >= 2:
			for sx: float in [-0.13, 0.13]:
				for sz: float in [-0.11, 0.11]:
					b.cyl(0.009, 0.009, my, 1.74 + sx, 0.0, mz + sz, BAMBOO.darkened(0.25), MB.COL, 4)
	# baskets of the day's picking by the gate, a watering jar
	Props.basket(b, 1.42, 0.0, 1.72, CHILLI)
	Props.basket(b, 1.66, 0.0, 1.76, Color(0.5, 0.72, 0.2))
	Props.tempayan(b, 0.2, 0.0, 1.7)
	# bamboo fence: back, right side and the front, with a gap for the gate
	for q: Array in [[0.05, 0.06, 1.95, 0.06], [1.95, 0.06, 1.95, 1.95], [0.05, 1.95, 0.85, 1.95], [1.2, 1.95, 1.95, 1.95]]:
		var p0 := Vector3(q[0], 0, q[1])
		var p1 := Vector3(q[2], 0, q[3])
		for h: float in [0.08, 0.17]:
			b.tube(PackedVector3Array([p0 + Vector3(0, h, 0), p1 + Vector3(0, h, 0)]), 0.01, BAMBOO, MB.COL, 4)
		var n := maxi(2, int(p0.distance_to(p1) / 0.38) + 1)
		for k in n + 1:
			var p := p0.lerp(p1, k / float(n))
			b.cyl(0.013, 0.015, 0.23, p.x, 0.0, p.z, BAMBOO.darkened(0.3), MB.COL, 4)
	if lvl == 1:
		return
	# --- level 2: gate posts with a string of drying chillies
	for x: float in [0.85, 1.2]:
		b.cyl(0.018, 0.022, 0.62, x, 0.0, 1.95, Color(0.45, 0.3, 0.18), MB.WOOD, 5)
	b.box(0.44, 0.03, 0.04, 1.025, 0.6, 1.95, Color(0.45, 0.3, 0.18), MB.WOOD)
	for k in 7:
		b.cyl(0.005, 0.012, 0.055, 0.9 + k * 0.042, 0.53 - 0.02 * sin(k * 0.52), 1.95, CHILLI, MB.COL, 4)
	if lvl == 2:
		return
	# --- level 3: a field hut on stilts in the back corner, thatched, with a scarecrow's rattle line
	for x: float in [1.52, 1.9]:
		for z: float in [0.12, 0.36]:
			b.cyl(0.014, 0.016, 0.62, x, 0.0, z, Color(0.45, 0.3, 0.18), MB.WOOD, 4)
	b.box(0.46, 0.03, 0.32, 1.71, 0.3, 0.24, BAMBOO, MB.WEAVE)
	b.gable(0.6, 0.2, 0.44, 1.71, 0.62, 0.24, Color(0.72, 0.6, 0.36))
	b.tube(PackedVector3Array([Vector3(1.52, 0.6, 0.36), Vector3(0.8, 0.5, 0.9), Vector3(0.08, 0.45, 1.5)]), 0.004, Color(0.6, 0.5, 0.3), MB.COL, 3)
	b.cyl(0.012, 0.012, 0.5, 0.08, 0.0, 1.5, BAMBOO.darkened(0.3), MB.COL, 4)
	for k in 3:
		b.box(0.04, 0.05, 0.006, 0.5 + k * 0.3, 0.46 + 0.02 * k, 1.12 - k * 0.22, [Color(0.9, 0.3, 0.2), Color(0.95, 0.85, 0.4), Color(0.3, 0.5, 0.75)][k], MB.CLOTH)

## Barter market, 2 x 2. An open stall on a plank floor: the counter with its scales along the front, and something
## of everything the kampung makes stacked round it, to be had for gold or for goods.
# people: the trader stands behind the counter at z 0.84 (x 0.6..1.4) and faces +z; customers come to z 1.45.
static func tukar(b: MB, lvl: int) -> void:
	var wood := Color(0.5, 0.35, 0.22)
	b.quad(1.92, 1.92, 1.0, 0.01, 1.0, EARTH.lightened(0.14))
	b.box(1.66, 0.07, 1.06, 1.0, 0.0, 0.72, wood.lightened(0.08), MB.WOOD)
	for x: float in [0.22, 1.78]:
		b.cyl(0.028, 0.032, 1.02, x, 0.0, 0.24, wood.darkened(0.2), MB.WOOD, 6)
		b.cyl(0.028, 0.032, 0.9, x, 0.0, 1.2, wood.darkened(0.2), MB.WOOD, 6)
	b.roof(1.86, 0.36, 1.3, 1.0, 0.9, 0.72, Models._th(1), false, 0.3, 0.05, 0.04, 0.04, MB.THATCH)
	# the awning over the customers: stripes of red and cream
	for k in 8:
		var x := 0.3 + k * 0.2
		b.box(0.2, 0.014, 0.5, x, 0.76, 1.46, (Color(0.78, 0.2, 0.15) if k % 2 == 0 else Color(0.95, 0.9, 0.78)), MB.COL, Vector3(-0.3, 0, 0))
	for x: float in [0.22, 1.78]:
		b.cyl(0.014, 0.014, 0.72, x, 0.0, 1.7, BAMBOO.darkened(0.15), MB.COL, 5)
	# the counter, a cloth over it, and the scales (dacing): a post, a beam and two pans
	b.box(1.2, 0.3, 0.26, 1.0, 0.07, 1.1, wood, MB.WOOD)
	b.box(1.26, 0.02, 0.3, 1.0, 0.37, 1.1, wood.lightened(0.15), MB.WOOD)
	b.box(0.5, 0.012, 0.31, 0.72, 0.39, 1.1, Color(0.2, 0.42, 0.5), MB.COL)
	b.cyl(0.012, 0.016, 0.26, 1.0, 0.39, 1.1, Color(0.75, 0.6, 0.25), MB.COL, 5)
	b.box(0.36, 0.012, 0.012, 1.0, 0.64, 1.1, Color(0.75, 0.6, 0.25), MB.COL, Vector3(0, 0, 0.08))
	for s: float in [-1.0, 1.0]:
		b.cyl(0.003, 0.003, 0.13, 1.0 + s * 0.17, 0.5 + s * 0.014, 1.1, Color(0.3, 0.26, 0.2), MB.COL, 3)
		b.cyl(0.06, 0.04, 0.014, 1.0 + s * 0.17, 0.49 + s * 0.014, 1.1, Color(0.8, 0.66, 0.3), MB.COL, 8)
	b.sph(0.03, 0.83, 0.515, 1.1, Color(0.95, 0.92, 0.8), MB.COL, Vector3(1, 0.6, 1), 6, 4)   # rice in one pan
	for k in 3:   # tin ingots and a little pile of coins on the counter
		b.box(0.09, 0.03, 0.045, 1.36, 0.39 + k * 0.03, 1.08 + 0.01 * k, Color(0.72, 0.74, 0.78), MB.COL)
		b.cyl(0.022, 0.022, 0.008, 1.5, 0.39 + k * 0.009, 1.14, Color(0.95, 0.78, 0.25), MB.COL, 7)
	# sacks of rice, baskets of fish, chilli and spice, a jar of rice wine
	for k in 3:
		b.sph(0.1, 0.36 + (k % 2) * 0.17, 0.07 + 0.07 * float(k / 2) + 0.06, 0.4 + 0.08 * k, Color(0.82, 0.74, 0.56).darkened(0.06 * k), MB.COL, Vector3(1.0, 0.75, 0.85), 7, 5, 0.12, k)
	Props.basket(b, 0.72, 0.07, 0.38, Color(0.7, 0.78, 0.85))
	Props.basket(b, 0.95, 0.07, 0.34, CHILLI)
	Props.basket(b, 1.18, 0.07, 0.38, Color(0.3, 0.2, 0.14))
	Props.tempayan(b, 1.58, 0.07, 0.42)
	# outside: a stack of logs and bundles of firewood
	for row in 2:
		for k in 3 - row:
			b.cyl(0.055, 0.055, 0.5, 0.2 + k * 0.115 + row * 0.058, 0.055 + row * 0.1, 1.62, Color(0.4, 0.28, 0.18), MB.WOOD, 7, Vector3(PI * 0.5, 0, 0))
	if lvl >= 2:   # a second table of cloth and medicine, lanterns under the eaves
		b.box(0.5, 0.26, 0.26, 1.5, 0.07, 0.7, wood, MB.WOOD)
		for k in 3:
			b.box(0.13, 0.03, 0.2, 1.36 + k * 0.14, 0.33, 0.7, [Color(0.75, 0.25, 0.3), Color(0.25, 0.45, 0.6), Color(0.9, 0.75, 0.3)][k], MB.COL)
		for x: float in [0.5, 1.5]:
			b.cyl(0.002, 0.002, 0.1, x, 0.78, 1.26, Color(0.2, 0.2, 0.2), MB.COL, 3)
			b.sph(0.045, x, 0.74, 1.26, Color(0.9, 0.25, 0.15), MB.COL, Vector3(1, 1.15, 1), 7, 5)
	if lvl >= 3:   # a carved signboard and a chest for the takings
		b.box(0.9, 0.16, 0.03, 1.0, 0.9, 1.24, Color(0.35, 0.16, 0.12), MB.WOOD)
		b.box(0.78, 0.09, 0.012, 1.0, 0.935, 1.262, Color(0.9, 0.74, 0.3), MB.COL)
		b.box(0.26, 0.14, 0.17, 0.42, 0.07, 0.86, Color(0.36, 0.22, 0.14), MB.WOOD)
		b.box(0.22, 0.02, 0.13, 0.42, 0.21, 0.86, Color(0.95, 0.78, 0.25), MB.COL)
