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
		"wakaf": wakaf(b, lvl)
		"ikan_bakar": ikan_bakar(b, lvl)
		"wayang": wayang(b, lvl)
		"akademi": akademi(b, lvl)
		"rumah_pelawat": rumah_pelawat(b, lvl)

## One young tree in its bag of earth (or straight in a bed when bag is false), h tall.
static func _sapling(b: MB, x: float, y: float, z: float, h: float, seed_: int, bag := true) -> void:
	if bag:
		var fine := b.mark()
		b.cyl(0.03, 0.036, 0.06, x, y, z, Color(0.56, 0.44, 0.29), MB.SACK, 6)   # (sacking; earlier it looked like a bag of our time)
		b.pattern(fine, 3.0)
		b.cyl(0.028, 0.028, 0.006, x, y + 0.058, z, BED.darkened(0.15), MB.EARTH, 6)
		y += 0.05
	b.cyl(0.006, 0.01, h, x, y, z, Color(0.4, 0.3, 0.18), MB.WOOD, 4)
	var g := Color(0.17, 0.46, 0.13).lightened(0.05 * float(seed_ % 3))
	b.sph(0.026 + h * 0.15, x, y + h * 0.8, z, g, MB.TURF, Vector3(1.0, 0.75, 1.0), 6, 4, 0.3, seed_)
	if h > 0.14:
		b.sph(0.02 + h * 0.11, x + 0.015, y + h * 1.06, z - 0.01, g.lightened(0.1), MB.TURF, Vector3(0.9, 0.9, 0.9), 6, 3, 0.3, seed_ + 3)

## Tree nursery, 2 x 2. Seedling trays under a shade roof at the back, two beds of young trees that get taller
## row by row, and bagged saplings by the gate ready to be carried out to the clearings.
# people: paths at z 0.92 (shade house, face -z), z 1.31 (between the beds) and z 1.76 (front); the bagged saplings
# stand along x 1.6..1.85; the gate is the gap in the front fence at x 0.85..1.2.
static func semaian(b: MB, lvl: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 311 + lvl
	b.quad(1.92, 1.92, 1.0, 0.01, 1.0, EARTH.lightened(0.06), MB.EARTH)
	# the shade house: bamboo posts, a lean-to roof of palm leaf (attap from level 2), split-bamboo benches with trays
	var x0 := 0.14
	var x1 := 1.3 if lvl < 3 else 1.4
	for x: float in [x0, (x0 + x1) * 0.5, x1]:
		b.cyl(0.02, 0.022, 0.54, x, 0, 0.14, BAMBOO.darkened(0.12), MB.BAMBOO, 5)
		b.cyl(0.02, 0.022, 0.4, x, 0, 0.72, BAMBOO.darkened(0.12), MB.BAMBOO, 5)
	var mid := (x0 + x1) * 0.5
	b.box(x1 - x0 + 0.12, 0.025, 0.72, mid, 0.465, 0.43, (Color(0.5, 0.47, 0.25) if lvl == 1 else Models._th(1)), MB.THATCH, Vector3(0.24, 0, 0))
	for k in 5:   # slats that let a little sun through
		b.box(x1 - x0 + 0.16, 0.012, 0.02, mid, 0.495 - (k - 2) * 0.034, 0.43 + (k - 2) * 0.14, BAMBOO.darkened(0.2), MB.BAMBOO, Vector3(0.24, 0, 0))
	b.box(x1 - x0 - 0.1, 0.02, 0.36, mid, 0.2, 0.42, BAMBOO, MB.BAMBOO)
	for x: float in [x0 + 0.1, x1 - 0.1]:
		for z: float in [0.27, 0.57]:
			b.cyl(0.012, 0.012, 0.2, x, 0, z, BAMBOO.darkened(0.25), MB.BAMBOO, 4)
	var trays := int((x1 - x0 - 0.16) / 0.27)
	for k in trays:
		var tx := x0 + 0.2 + k * 0.27
		b.box(0.22, 0.03, 0.3, tx, 0.21, 0.42, Color(0.36, 0.26, 0.17), MB.WOOD)
		b.box(0.19, 0.012, 0.27, tx, 0.236, 0.42, BED.darkened(0.2), MB.EARTH)
		for i in 3:
			for j in 4:   # seedlings just through the earth
				b.sph(0.016 + 0.004 * ((i + j + k) % 3), tx - 0.06 + i * 0.06, 0.25, 0.31 + j * 0.07, Color(0.3, 0.6, 0.2), MB.TURF, Vector3(1, 0.8, 1), 5, 3)
	# two raised beds: the young trees stand in rows, taller toward the gate side
	for r in 2:
		var z := 1.12 + r * 0.4
		b.box(1.2, 0.05, 0.24, 0.74, 0.008, z, BED, MB.EARTH)
		b.box(1.14, 0.02, 0.18, 0.74, 0.05, z, BED.darkened(0.18), MB.EARTH)
		for k in 7:
			var h := (0.07 + 0.022 * k + 0.05 * r) * rng.randf_range(0.9, 1.1)
			for s: float in [-0.045, 0.045]:
				_sapling(b, 0.2 + k * 0.18, 0.062, z + s, h, k + r * 7, false)
	# bagged saplings ready to go, more of them with each level; the carrying basket, a watering jar, a hoe
	for k in 4 + lvl * 3:
		_sapling(b, 1.62 + (k % 3) * 0.1, 0.0, 0.92 + float(k / 3) * 0.11 + (k % 3) * 0.02, 0.2 + 0.05 * rng.randf(), k)
	Props.basket(b, 1.44, 0.0, 1.76, LEAFC.lightened(0.15))
	Props.tempayan(b, 0.22, 0.0, 1.78)
	b.cyl(0.008, 0.008, 0.5, 1.84, 0.0, 1.72, Color(0.52, 0.38, 0.22), MB.WOOD, 4, Vector3(0.25, 0, 0.1))
	b.box(0.09, 0.012, 0.07, 1.85, 0.02, 1.8, Color(0.4, 0.4, 0.42), MB.IRON, Vector3(0.6, 0, 0))
	if lvl >= 2:   # a young shade tree in the corner, grown from the nursery's own seed
		ModelsTown._tree(b, 1.72, 0, 0.4, 0.7 + 0.2 * (lvl - 2), 0.3 + 0.06 * (lvl - 2), 57, 0.2, 14, 3)
	# bamboo fence: back, both sides and the front, with a gap for the gate
	for q: Array in [[0.05, 0.05, 1.95, 0.05], [1.95, 0.05, 1.95, 1.95], [0.05, 0.05, 0.05, 1.95], [0.05, 1.95, 0.85, 1.95], [1.2, 1.95, 1.95, 1.95]]:
		var p0 := Vector3(q[0], 0, q[1])
		var p1 := Vector3(q[2], 0, q[3])
		for h: float in [0.08, 0.17]:
			b.tube(PackedVector3Array([p0 + Vector3(0, h, 0), p1 + Vector3(0, h, 0)]), 0.01, BAMBOO, MB.BAMBOO, 4)
		var n := int(ceil(p0.distance_to(p1) / 0.24))
		for k in n + 1:
			var p := p0.lerp(p1, float(k) / n)
			b.cyl(0.011, 0.012, 0.22, p.x, 0, p.z, BAMBOO.darkened(0.1), MB.BAMBOO, 4)

## A chilli plant: a leafy crown on a short stem, with the fruit hanging red (a few still green) from under the leaves.
static func _chilli_bush(b: MB, p: Vector3, h: float, fruit: int, rng: RandomNumberGenerator) -> void:
	var tint := rng.randf() * 0.1
	b.sph(0.066, p.x, p.y + h + 0.012, p.z, LEAFC.darkened(0.38), MB.TURF, Vector3(1.0, 0.7, 1.0), 6, 3, 0.2, 3)
	b.sway = 0.18
	var ph := rng.randf() * TAU
	for k in 15:   # three rounds of leaves: drooping, spreading, upright
		var ring := k / 5
		var a := ph + TAU * (k % 5) / 5.0 + ring * 0.62 + rng.randf_range(-0.15, 0.15)
		var d := Vector3(cos(a), 0, sin(a))
		var o: Vector3 = p + Vector3(0, h + [0.0, 0.03, 0.055][ring], 0) + d * [0.03, 0.028, 0.008][ring]
		var tip: Vector3 = o + d * [0.1, 0.085, 0.045][ring] * rng.randf_range(0.88, 1.12) + Vector3(0, [-0.03, 0.022, 0.075][ring], 0)
		var side: Vector3 = Vector3(-d.z, 0, d.x) * [0.034, 0.032, 0.024][ring]
		Props._leaf(b, o, tip, side, (Vector3.UP + d * 0.45).normalized(), LEAFC.darkened(0.12).lightened(tint), LEAFC.lightened([0.06, 0.16, 0.3][ring] + tint), 0.45)
	b.sway = 0.0
	for c in fruit:
		var a := ph + 0.3 + c * TAU / float(fruit) + rng.randf_range(-0.2, 0.2)
		var rr := rng.randf_range(0.07, 0.088)
		var col := CHILLI if rng.randf() > 0.2 else Color(0.55, 0.75, 0.2)
		var y := p.y + h - rng.randf_range(0.055, 0.075) + (0.045 if c % 3 == 0 else 0.0)
		if Models.fruit_at(Vector3(p.x + cos(a) * rr, y - 0.062, p.z + sin(a) * rr), Vector3(0.25 * sin(a), 0, -0.25 * cos(a))):
			continue   # (kept apart: it ripens with the work)
		b.cyl(0.003, 0.0125, 0.062, p.x + cos(a) * rr, y, p.z + sin(a) * rr, col, MB.PEEL, 5, Vector3(PI + 0.25 * sin(a), 0, -0.25 * cos(a)))

## Chilli farm, 2 x 2. Three raised beds of chilli bushes with clear paths between them for the pickers.
# people: pickers walk the paths z 0.62 / 1.02 / 1.42 (x 0.2..1.5) and face -z to the bed behind; drying mats at
# x 1.74; the gate is the gap in the front fence at x 0.85..1.2.
static func ladang(b: MB, lvl: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77 + lvl
	b.quad(1.92, 1.92, 1.0, 0.01, 1.0, EARTH, MB.EARTH)
	for r in 3:
		var z := 0.38 + r * 0.42
		b.box(1.4, 0.05, 0.25, 0.82, 0.008, z, BED, MB.EARTH)
		b.box(1.34, 0.02, 0.19, 0.82, 0.05, z, BED.darkened(0.18), MB.EARTH)
		for k in 6:
			var x := 0.2 + k * 0.248 + rng.randf_range(-0.02, 0.02)
			var h := (0.07 + 0.02 * lvl) * rng.randf_range(0.85, 1.15)
			b.cyl(0.008, 0.012, h, x, 0.06, z, Color(0.36, 0.3, 0.16), MB.WOOD, 4)
			if lvl >= 2:   # each bush tied to a bamboo stake
				b.cyl(0.006, 0.007, h + 0.16, x + 0.04, 0.06, z - 0.03, BAMBOO, MB.BAMBOO, 4)
			_chilli_bush(b, Vector3(x, 0.05, z), h, 5 + lvl, rng)
	# chillies drying in the sun on pandan mats (on a bamboo rack from level 2)
	var my := 0.014 if lvl == 1 else 0.2
	for k in 1 + lvl:
		var mz := 0.42 + k * (0.4 if lvl < 3 else 0.3)
		b.box(0.3, 0.014, 0.26, 1.74, my, mz, Color(0.86, 0.73, 0.46), MB.PANDAN)
		b.box(0.24, 0.016, 0.2, 1.74, my + 0.012, mz, CHILLI.darkened(0.1 * (k % 2)), MB.PEEL)
		if lvl >= 2:
			for sx: float in [-0.13, 0.13]:
				for sz: float in [-0.11, 0.11]:
					b.cyl(0.009, 0.009, my, 1.74 + sx, 0.0, mz + sz, BAMBOO.darkened(0.25), MB.BAMBOO, 4)
	# baskets of the day's picking by the gate, a watering jar
	Props.basket(b, 1.42, 0.0, 1.72, CHILLI)
	Props.basket(b, 1.66, 0.0, 1.76, Color(0.5, 0.72, 0.2))
	Props.tempayan(b, 0.2, 0.0, 1.7)
	# bamboo fence: back, right side and the front, with a gap for the gate
	for q: Array in [[0.05, 0.06, 1.95, 0.06], [1.95, 0.06, 1.95, 1.95], [0.05, 1.95, 0.85, 1.95], [1.2, 1.95, 1.95, 1.95]]:
		var p0 := Vector3(q[0], 0, q[1])
		var p1 := Vector3(q[2], 0, q[3])
		for h: float in [0.08, 0.17]:
			b.tube(PackedVector3Array([p0 + Vector3(0, h, 0), p1 + Vector3(0, h, 0)]), 0.01, BAMBOO, MB.BAMBOO, 4)
		var n := maxi(2, int(p0.distance_to(p1) / 0.38) + 1)
		for k in n + 1:
			var p := p0.lerp(p1, k / float(n))
			b.cyl(0.013, 0.015, 0.23, p.x, 0.0, p.z, BAMBOO.darkened(0.3), MB.BAMBOO, 4)
	if lvl == 1:
		return
	# --- level 2: gate posts with a string of drying chillies
	for x: float in [0.85, 1.2]:
		b.cyl(0.018, 0.022, 0.62, x, 0.0, 1.95, Color(0.45, 0.3, 0.18), MB.WOOD, 5)
	b.box(0.44, 0.03, 0.04, 1.025, 0.6, 1.95, Color(0.45, 0.3, 0.18), MB.WOOD)
	for k in 7:
		b.cyl(0.005, 0.012, 0.055, 0.9 + k * 0.042, 0.53 - 0.02 * sin(k * 0.52), 1.95, CHILLI, MB.PEEL, 4)
	if lvl == 2:
		return
	# --- level 3: a field hut on stilts in the back corner, thatched, with a scarecrow's rattle line
	for x: float in [1.52, 1.9]:
		for z: float in [0.12, 0.36]:
			b.cyl(0.014, 0.016, 0.62, x, 0.0, z, Color(0.45, 0.3, 0.18), MB.WOOD, 4)
	b.box(0.46, 0.03, 0.32, 1.71, 0.3, 0.24, BAMBOO, MB.WEAVE)
	b.roof(0.62, 0.24, 0.56, 1.69, 0.6, 0.25, Color(0.72, 0.6, 0.36), false, 0.25, 0.04, 0.03, 0.045, MB.THATCH, true, Color(0.62, 0.5, 0.3), 0.06)
	b.tube(PackedVector3Array([Vector3(1.37, 0.885, 0.25), Vector3(1.69, 0.852, 0.25), Vector3(2.01, 0.885, 0.25)]), 0.026, Color(0.5, 0.4, 0.24), MB.THATCH, 5)
	for z: float in [0.12, 0.36]:   # a rail to lean on
		b.box(0.4, 0.014, 0.014, 1.71, 0.42, z, BAMBOO.darkened(0.2), MB.BAMBOO)
	b.tube(PackedVector3Array([Vector3(1.52, 0.6, 0.36), Vector3(0.8, 0.5, 0.9), Vector3(0.08, 0.45, 1.5)]), 0.004, Color(0.6, 0.5, 0.3), MB.ROPE, 3)
	b.cyl(0.012, 0.012, 0.5, 0.08, 0.0, 1.5, BAMBOO.darkened(0.3), MB.BAMBOO, 4)
	for k in 3:
		b.box(0.04, 0.05, 0.006, 0.5 + k * 0.3, 0.46 + 0.02 * k, 1.12 - k * 0.22, [Color(0.9, 0.3, 0.2), Color(0.95, 0.85, 0.4), Color(0.3, 0.5, 0.75)][k], MB.COTTON)

## Barter market, 2 x 2. An open stall on a plank floor: the counter with its scales along the front, and something
## of everything the kampung makes stacked round it, to be had for gold or for goods.
# people: the trader stands behind the counter at z 0.84 (x 0.6..1.4) and faces +z; customers come to z 1.45.
static func tukar(b: MB, lvl: int) -> void:
	var wood := Color(0.5, 0.35, 0.22)
	b.quad(1.92, 1.92, 1.0, 0.01, 1.0, EARTH.lightened(0.14), MB.EARTH)
	b.box(1.66, 0.07, 1.06, 1.0, 0.0, 0.72, wood.lightened(0.08), MB.WOOD)
	for x: float in [0.22, 1.78]:
		b.cyl(0.028, 0.032, 1.02, x, 0.0, 0.24, wood.darkened(0.2), MB.WOOD, 6)
		b.cyl(0.028, 0.032, 0.9, x, 0.0, 1.2, wood.darkened(0.2), MB.WOOD, 6)
	b.roof(1.86, 0.36, 1.3, 1.0, 0.9, 0.72, Models._th(1), false, 0.3, 0.05, 0.04, 0.04, MB.THATCH)
	# the awning over the customers: stripes of red and cream
	for k in 8:
		var x := 0.3 + k * 0.2
		b.box(0.2, 0.014, 0.5, x, 0.76, 1.46, (Color(0.78, 0.2, 0.15) if k % 2 == 0 else Color(0.95, 0.9, 0.78)), MB.COTTON, Vector3(-0.3, 0, 0))
	for x: float in [0.22, 1.78]:
		b.cyl(0.014, 0.014, 0.72, x, 0.0, 1.7, BAMBOO.darkened(0.15), MB.BAMBOO, 5)
	# the counter, a cloth over it, and the scales (dacing): a post, a beam and two pans
	b.box(1.2, 0.3, 0.26, 1.0, 0.07, 1.1, wood, MB.WOOD)
	b.box(1.26, 0.02, 0.3, 1.0, 0.37, 1.1, wood.lightened(0.15), MB.WOOD)
	b.box(0.5, 0.012, 0.31, 0.72, 0.39, 1.1, Color(0.2, 0.42, 0.5), MB.CHECK)
	b.cyl(0.012, 0.016, 0.26, 1.0, 0.39, 1.1, Color(0.75, 0.6, 0.25), MB.GOLD, 5)
	b.box(0.36, 0.012, 0.012, 1.0, 0.64, 1.1, Color(0.75, 0.6, 0.25), MB.GOLD, Vector3(0, 0, 0.08))
	for s: float in [-1.0, 1.0]:
		b.cyl(0.003, 0.003, 0.13, 1.0 + s * 0.17, 0.5 + s * 0.014, 1.1, Color(0.3, 0.26, 0.2), MB.ROPE, 3)
		b.cyl(0.06, 0.04, 0.014, 1.0 + s * 0.17, 0.49 + s * 0.014, 1.1, Color(0.8, 0.66, 0.3), MB.GOLD, 8)
	b.sph(0.03, 0.83, 0.515, 1.1, Color(0.95, 0.92, 0.8), MB.EARTH, Vector3(1, 0.6, 1), 6, 4)   # rice in one pan
	for k in 3:   # tin ingots and a little pile of coins on the counter
		b.box(0.09, 0.03, 0.045, 1.36, 0.39 + k * 0.03, 1.08 + 0.01 * k, Color(0.72, 0.74, 0.78), MB.GOLD)
		b.cyl(0.022, 0.022, 0.008, 1.5, 0.39 + k * 0.009, 1.14, Color(0.95, 0.78, 0.25), MB.GOLD, 7)
	# sacks of rice, baskets of fish, chilli and spice, a jar of rice wine
	for k in 3:
		var fine := b.mark()
		b.sph(0.1, 0.36 + (k % 2) * 0.17, 0.07 + 0.07 * float(k / 2) + 0.06, 0.4 + 0.08 * k, Color(0.82, 0.74, 0.56).darkened(0.06 * k), MB.SACK, Vector3(1.0, 0.75, 0.85), 7, 5, 0.12, k)
		b.pattern(fine, 1.8)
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
			var fine2 := b.mark()
			b.box(0.13, 0.03, 0.2, 1.36 + k * 0.14, 0.33, 0.7, [Color(0.75, 0.25, 0.3), Color(0.25, 0.45, 0.6), Color(0.9, 0.75, 0.3)][k], [MB.CHECK, MB.STRIPE, MB.SILK][k])
			b.pattern(fine2, 1.6)
		for x: float in [0.5, 1.5]:
			b.cyl(0.002, 0.002, 0.1, x, 0.78, 1.26, Color(0.2, 0.2, 0.2), MB.ROPE, 3)
			b.sph(0.045, x, 0.74, 1.26, Color(0.9, 0.25, 0.15), MB.SILK, Vector3(1, 1.15, 1), 7, 5)
	if lvl >= 3:   # a carved signboard and a chest for the takings
		b.box(0.9, 0.16, 0.03, 1.0, 0.9, 1.24, Color(0.35, 0.16, 0.12), MB.WOOD)
		b.box(0.78, 0.09, 0.012, 1.0, 0.935, 1.262, Color(0.9, 0.74, 0.3), MB.WOOD)
		b.box(0.26, 0.14, 0.17, 0.42, 0.07, 0.86, Color(0.36, 0.22, 0.14), MB.WOOD)
		b.box(0.22, 0.02, 0.13, 0.42, 0.21, 0.86, Color(0.95, 0.78, 0.25), MB.GOLD)

const DECK := 0.265                                          # where feet stand on a deck over the water
const GRILL_TABLES := [Vector2(1.45, 1.42), Vector2(1.45, 2.32)]   # seaside grill: its low tables
const GRILL_PIT := [Rect2(0.5, 1.8, 0.24, 1.08), Rect2(0.5, 1.8, 0.24, 1.08), Rect2(0.5, 1.72, 0.24, 1.18)]   # ... and its charcoal pit by level, at the sea end of the deck, in the open

## The deck both seaside places stand on: planks on kelong piles from the shore (z = z0) out over the water (+z),
## with a rail along both sides. From `low` outward the rail on the -x side is only knee-high.
static func _deck(b: MB, x0: float, x1: float, z0: float, z1: float, rail := true, low := 99.0) -> void:
	Models._w_planks(b, x0, x1, z0, z1, 0.23, int((z1 - z0) / 0.125), true, Color(0.6, 0.46, 0.31), 0.035, 0.05)
	for s: float in [x0 + 0.07, x1 - 0.07]:
		b.box(0.045, 0.05, z1 - z0, s, 0.145, (z0 + z1) * 0.5, Models.WD, MB.WOOD)
	var n := int((z1 - z0) / 0.45) + 1
	for k in n:
		var z := z0 + 0.12 + k * (z1 - z0 - 0.2) / maxf(1.0, n - 1.0)
		Models._w_pile(b, x0 + 0.02, z, -0.6, 0.23 + ((0.42 if z < low else 0.22) if rail else 0.06), 0.032, k % 2 == 0)
		Models._w_pile(b, x1 - 0.02, z, -0.6, 0.23 + (0.42 if rail else 0.06), 0.032, k % 2 == 1)
	if rail:
		for x: float in [x0 + 0.02, x1 - 0.02]:
			for h: float in [0.42, 0.58]:
				var end := minf(z1 - 0.08, low) if x < 1.0 and h > 0.5 else z1 - 0.08
				Models._w_bar(b, Vector3(x, h, z0 + 0.12), Vector3(x, h, end), 0.013, Models.WD)

## A paper lantern on a string between two points.
static func _lantern(b: MB, x: float, y: float, z: float, col := Color(0.92, 0.3, 0.16)) -> void:
	b.cyl(0.002, 0.002, 0.07, x, y, z, Color(0.2, 0.2, 0.2), MB.ROPE, 3)
	b.sph(0.042, x, y - 0.035, z, col, MB.GLOW, Vector3(1, 1.2, 1), 7, 5)

## Seaside pavilion, 2 x 2 on the shore with its deck out over the water (+z). A wakaf: four posts and a roof at the
## end of the deck, benches under it, room at the rail for a line in the water.
# people: benches at x 0.5 / 1.5 (z 2.0..2.45) facing each other; anglers at the end (z 2.8); the shore end is open.
static func wakaf(b: MB, lvl: int) -> void:
	b.quad(1.92, 0.95, 1.0, 0.01, 0.5, Color(0.86, 0.78, 0.56), MB.EARTH)   # sand
	for k in 5:
		Models._w_blades(b, [0.14, 0.3, 1.72, 1.86, 1.6][k], 0, [0.3, 0.72, 0.25, 0.6, 0.8][k], 5, 0.16, k + 20)
	_deck(b, 0.28, 1.72, 0.82, 2.95)
	# steps up from the sand
	b.box(0.6, 0.1, 0.16, 1.0, 0.0, 0.76, Color(0.56, 0.42, 0.28), MB.WOOD)
	b.box(0.6, 0.18, 0.12, 1.0, 0.0, 0.88, Color(0.56, 0.42, 0.28), MB.WOOD)
	# the wakaf
	var post := Color(0.42, 0.28, 0.18) if lvl < 3 else Color(0.5, 0.2, 0.14)
	for x: float in [0.36, 1.64]:
		for z: float in [1.82, 2.86]:
			b.cyl(0.03, 0.034, 0.86, x, 0.23, z, post, MB.WOOD, 6)
	Models._w_pyr(b, 1.62, 0.5, 1.4, 1.0, 1.08, 2.34, Models._th(1), Models._w_rm(), 0.0, 0.3, 0.05)
	b.cyl(0.012, 0.03, 0.14, 1.0, 1.56, 2.34, post.darkened(0.2), MB.WOOD, 5)
	for x: float in [0.5, 1.5]:   # benches along both sides
		b.box(0.2, 0.03, 0.74, x, 0.38, 2.22, Color(0.62, 0.47, 0.3), MB.WOOD)
		for z: float in [1.92, 2.52]:
			b.box(0.16, 0.12, 0.04, x, 0.265, z, post, MB.WOOD)
	# a lamp by the steps, a creel and two rods at the far rail
	ModelsTown._pelita(b, 0.3, 0.0, 0.62, 0.9)
	Props.basket(b, 1.5, 0.265, 2.82, Color(0.72, 0.79, 0.85))
	for x: float in [0.44, 1.56]:
		Models._w_bar(b, Vector3(x, 0.27, 2.86), Vector3(x + (0.1 if x < 1.0 else -0.1), 1.0, 3.15), 0.006, BAMBOO.darkened(0.2), 4, 0.003, MB.BAMBOO)
	if lvl >= 2:   # lanterns under the eaves, pots of flowers at the steps
		for x: float in [0.44, 1.56]:
			for z: float in [1.9, 2.78]:
				_lantern(b, x, 1.0, z)
		for x: float in [0.56, 1.44]:
			ModelsTown._pot(b, x, 0.0, 0.62, 0.8, Color(0.3, 0.45, 0.62))
	if lvl >= 3:   # a string of lanterns all the way down the deck, and a bench on the sand
		for x: float in [0.3, 1.7]:
			Models._w_bar(b, Vector3(x, 0.65, 0.96), Vector3(x, 0.95, 0.96), 0.012, post)
			Models._w_bar(b, Vector3(x, 0.94, 0.96), Vector3(x + (0.06 if x < 1.0 else -0.06), 1.0, 1.82), 0.003, Color(0.2, 0.2, 0.2), 3, -1.0, MB.ROPE)
			for k in 3:
				_lantern(b, x + (0.015 if x < 1.0 else -0.015) * (k + 1), 0.95 + 0.012 * k, 1.14 + k * 0.22, [Color(0.92, 0.3, 0.16), Color(0.95, 0.75, 0.25)][k % 2])
		ModelsTown._bench(b, 1.56, 0.0, 0.4, 0.5, 0.18, 0.16)

## Seaside grill, 2 x 2 on the shore with its deck out over the water (+z). The charcoal pit stands in the open at the sea
## end of the deck, along its -x side; the guests sit on mats round low tables along the other, under strings of lanterns.
## The roof on the sand shelters the jar, the baskets, the serving table and a bench.
# people: the cooks behind the pit at x 0.34 (z 1.8..2.76) face +x, so that nothing stands between them and the camera, which
# always looks from the +x side: where the water lies the other way the whole grill is built mirrored (Game.Bld.flip).
# The tables are GRILL_TABLES, four mats round each; the way to them is round the shore end of the pit to (1.14, 1.72..2.02), between the two.
const WAYANG_FLOOR := 0.3      # the stage the dalang sits on
const WAYANG_SCREEN_Z := 1.02   # the screen, facing the mats

## The floor under somebody at the shadow-play stage, at a place of its plan: the boards behind the screen, the step
## up to them at the side, the earth everywhere else. (Whoever walks to a place behind the screen or away from it
## treads on these, Agents._boards: nobody wades through the stage.)
static func wayang_floor(q: Vector2) -> float:
	if q.x > 0.35 and q.x < 2.65 and q.y > 0.11 and q.y < 1.05:
		return WAYANG_FLOOR
	if q.x >= 2.65 and q.x < 2.95 and q.y > 0.36 and q.y < 0.84:
		return WAYANG_FLOOR * 0.5
	return 0.0

## Where the audience of the shadow play sits: rows of six mats, one row more with each level. [x, z]
static func wayang_seats(lvl: int) -> Array:
	var l: Array = []
	for r in 1 + lvl:
		for k in 6:
			l.append(Vector2(0.42 + k * 0.432 + (0.1 if r % 2 == 1 else 0.0), 1.56 + r * 0.42))
	return l

static func _grown(pts: Array, k: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Vector2 in pts:
		out.append(p * k)
	return out

## Shadow-play stage (wayang kulit). A thatched hut on short posts at the back of the plot, open to the front,
## where the white screen (kelir) is stretched in its frame: the lamp hangs behind it, so by night the screen glows
## and the puppets play on it (WayangShow: the model has only the plain cloth). The dalang sits behind the screen at
## x 1.5, z 0.66, the drummer at x 2.3, z 0.52, both up on the boards (WAYANG_FLOOR); a step leads up at the side. The mats of the audience lie before it (wayang_seats).
static func wayang(b: MB, lvl: int) -> void:
	var wood := Color(0.42, 0.29, 0.18)
	var fl := WAYANG_FLOOR
	b.quad(2.8, 1.72, 1.5, 0.008, 2.1, Color(0.8, 0.68, 0.46), MB.EARTH)   # trodden earth under the mats
	# the stage: a floor of split bamboo on short posts, a low wall behind, the roof on four posts
	for x: float in [0.42, 2.58]:
		for z: float in [0.16, 1.0]:
			b.cyl(0.03, 0.036, 1.5 if z < 0.5 else 1.72, x, 0.0, z, wood.darkened(0.2), MB.WOOD, 6)
	for x: float in [0.9, 1.5, 2.1]:
		b.cyl(0.028, 0.032, fl, x, 0.0, 0.2, wood.darkened(0.25), MB.WOOD, 5)
		b.cyl(0.028, 0.032, fl, x, 0.0, 0.96, wood.darkened(0.25), MB.WOOD, 5)
	b.box(2.3, 0.04, 0.94, 1.5, fl - 0.04, 0.58, Color(0.74, 0.62, 0.38), MB.PANDAN)
	b.box(2.2, 0.5, 0.03, 1.5, fl, 0.14, Color(0.66, 0.54, 0.34), MB.PANDAN)
	b.box(2.56, 0.04, 1.3, 1.5, 1.6, 0.56, Models._th(lvl), MB.THATCH, Vector3(-0.2, 0, 0))
	b.box(2.6, 0.05, 0.06, 1.5, 1.74, 1.18, wood.darkened(0.3), MB.WOOD)
	# the screen in its frame, the lamp behind it
	var z := WAYANG_SCREEN_Z
	var w := 1.7 + 0.1 * lvl
	var y0 := fl + 0.12
	var y1 := y0 + 0.92
	var fine_cloth := b.mark()
	b.box(w, y1 - y0, 0.012, 1.5, y0, z, Color(0.8, 0.74, 0.62), MB.COTTON, Vector3.ZERO, 0.0)   # the cloth: dark until the play lights it (WayangShow)
	b.pattern(fine_cloth, 2.2)
	b.box(w + 0.1, 0.045, 0.05, 1.5, y1, z, wood.darkened(0.15), MB.CARVE if lvl >= 3 else MB.WOOD)
	b.box(w + 0.1, 0.045, 0.05, 1.5, y0 - 0.045, z, wood.darkened(0.15), MB.WOOD)
	for s: float in [-1.0, 1.0]:
		b.box(0.045, y1 - y0 + 0.09, 0.05, 1.5 + s * (w * 0.5 + 0.03), y0 - 0.045, z, wood.darkened(0.15), MB.WOOD)
	b.cyl(0.05, 0.05, w, 1.5 - w * 0.5, y0 - 0.11, z - 0.06, Color(0.62, 0.7, 0.36), MB.PEEL, 7, Vector3(0, 0, -PI * 0.5))   # the banana trunk the puppets are stuck in
	b.sph(0.05, 1.5, y0 + 0.62, z - 0.34, Color(1.0, 0.8, 0.4), MB.GLOW, Vector3(1, 1.2, 1), 6, 4)
	Models._w_bar(b, Vector3(1.5, 1.6, z - 0.34), Vector3(1.5, y0 + 0.68, z - 0.34), 0.004, Color(0.2, 0.2, 0.2), 3, -1.0, MB.ROPE)
	# the puppets that are not in the play, stuck in the banana trunk at either end; the play itself is WayangShow
	for k in 5:
		var s := -1.0 if k % 2 == 0 else 1.0
		ModelsTale._puppet(b, [2, 0, 1, 0, 1][k], z - 0.075 - 0.012 * (k / 2), [0.72, 0.9, 0.9, 0.8, 0.8][k], 1.5 + s * (w * 0.5 - 0.1 - 0.13 * (k / 2)), y0 - 0.04, -s)
	# a step up to the boards at the side, for the dalang and his drummer
	b.box(0.28, WAYANG_FLOOR * 0.5, 0.44, 2.8, 0.0, 0.6, wood, MB.WOOD)
	# the gamelan beside the dalang: a hanging gong, a row of small pot gongs, a drum
	Models._w_bar(b, Vector3(0.62, fl, 0.36), Vector3(0.62, fl + 0.62, 0.36), 0.014, wood.darkened(0.2))
	Models._w_bar(b, Vector3(0.98, fl, 0.36), Vector3(0.98, fl + 0.62, 0.36), 0.014, wood.darkened(0.2))
	Models._w_bar(b, Vector3(0.58, fl + 0.6, 0.36), Vector3(1.02, fl + 0.6, 0.36), 0.014, wood.darkened(0.2))
	Models._w_disc(b, Vector3(0.8, fl + 0.36, 0.37), Vector3(0, 0, 1), 0.15, Color(0.72, 0.56, 0.22), MB.GOLD, 10)
	Models._w_disc(b, Vector3(0.8, fl + 0.36, 0.376), Vector3(0, 0, 1), 0.045, Color(0.86, 0.7, 0.3), MB.GOLD, 8)
	for k in 4:
		b.cyl(0.035, 0.05, 0.05, 1.08 + k * 0.105, fl + 0.06, 0.34, Color(0.72, 0.56, 0.22), MB.GOLD, 7)
	b.box(0.46, 0.06, 0.14, 1.24, fl, 0.34, wood, MB.WOOD)
	# the mats of the audience, an oil lamp on a post at each side of them
	var seats := wayang_seats(lvl)
	for k in seats.size():
		var p: Vector2 = seats[k]
		b.box(0.36, 0.008, 0.34, p.x, 0.012, p.y, [Color(0.82, 0.7, 0.42), Color(0.7, 0.3, 0.24), Color(0.36, 0.56, 0.4)][(k + k / 6) % 3], MB.PANDAN)
	for x: float in [0.12, 2.88]:
		Models._w_bar(b, Vector3(x, 0.0, 1.5), Vector3(x, 0.7, 1.5), 0.014, wood.darkened(0.2))
		_lantern(b, x, 0.74, 1.5, Color(0.95, 0.75, 0.25))
		if lvl >= 2:
			Models._w_bar(b, Vector3(x, 0.0, 2.75), Vector3(x, 0.7, 2.75), 0.014, wood.darkened(0.2))
			_lantern(b, x, 0.74, 2.75, Color(0.92, 0.3, 0.16))
	if lvl >= 3:   # a carved board over the screen, and pennants at the corners of the roof
		b.box(1.3, 0.16, 0.03, 1.5, y1 + 0.06, z + 0.02, Color(0.62, 0.16, 0.14), MB.CARVE)
		for x: float in [0.3, 2.7]:
			Models._w_bar(b, Vector3(x, 1.5, 1.14), Vector3(x, 2.1, 1.14), 0.008, wood.darkened(0.2))
			Models._w_poly(b, PackedVector3Array([Vector3(x, 2.1, 1.14), Vector3(x, 1.86, 1.14), Vector3(x + 0.24, 1.98, 1.14)]), Color(0.86, 0.2, 0.16), MB.LEAF, Vector3(0, 0, 1))

static func ikan_bakar(b: MB, lvl: int) -> void:
	var wood := Color(0.46, 0.32, 0.2)
	b.quad(1.92, 0.95, 1.0, 0.01, 0.5, Color(0.86, 0.78, 0.56), MB.EARTH)
	_deck(b, 0.12, 1.88, 0.92, 2.95, true, 1.72 if lvl < 3 else 1.62)
	b.box(0.56, 0.1, 0.16, 0.78, 0.0, 0.76, Color(0.56, 0.42, 0.28), MB.WOOD)   # steps up from the sand
	b.box(0.56, 0.18, 0.12, 0.78, 0.0, 0.88, Color(0.56, 0.42, 0.28), MB.WOOD)
	# the stall: four posts and a lean-to roof over the stores
	for x: float in [0.3, 1.7]:
		b.cyl(0.026, 0.03, 1.1, x, 0.0, 0.12, wood.darkened(0.2), MB.WOOD, 6)
		b.cyl(0.026, 0.03, 0.96, x, 0.0, 0.72, wood.darkened(0.2), MB.WOOD, 6)
	b.box(1.66, 0.03, 0.8, 1.0, 1.0, 0.42, Models._th(1), MB.THATCH, Vector3(0.22, 0, 0))
	_grill_pit(b, lvl)
	# under the roof: the serving table (a board, limes and chillies, a bowl of sambal, banana leaves), baskets, a jar, a bench
	b.box(0.5, 0.3, 0.3, 0.52, 0.0, 0.3, wood, MB.WOOD)
	b.box(0.3, 0.012, 0.2, 0.46, 0.3, 0.3, Color(0.3, 0.55, 0.22), MB.WEAVE)
	b.cyl(0.045, 0.03, 0.03, 0.66, 0.3, 0.26, Color(0.7, 0.16, 0.1), MB.CLAY, 7)
	ModelsTown._bench(b, 1.16, 0.0, 0.24, 0.5, 0.18, 0.16)
	Props.basket(b, 1.54, 0.0, 0.26, Color(0.72, 0.79, 0.85))
	Props.tempayan(b, 1.66, 0.0, 0.5)
	# low tables on the deck, a mat on each of four sides, a plate of fish and cups
	for t: Vector2 in GRILL_TABLES:
		b.cyl(0.2, 0.2, 0.02, t.x, 0.365, t.y, wood.lightened(0.12), MB.WOOD, 10)
		b.cyl(0.03, 0.04, 0.1, t.x, 0.265, t.y, wood.darkened(0.15), MB.WOOD, 6)
		b.cyl(0.09, 0.07, 0.01, t.x, 0.386, t.y, Color(0.3, 0.55, 0.22), MB.PEEL, 8)
		Models._w_fish(b, t.x, 0.4, t.y, 0.13, Color(0.74, 0.55, 0.34), true)
		for a: float in [0.0, PI * 0.5, PI, -PI * 0.5]:
			b.box(0.2, 0.008, 0.2, t.x + sin(a) * 0.3, 0.266, t.y + cos(a) * 0.3, [Color(0.82, 0.7, 0.42), Color(0.7, 0.3, 0.24)][int(absf(a) > 1.0)], MB.PANDAN)
	# lanterns on a line down both sides of the deck: more of them at each level
	for x: float in [0.14, 1.86]:
		Models._w_bar(b, Vector3(x, 0.65, 1.04), Vector3(x, 0.98, 1.04), 0.012, wood.darkened(0.2))
		Models._w_bar(b, Vector3(x, 0.45, 2.86), Vector3(x, 0.98, 2.86), 0.012, wood.darkened(0.2))
		Models._w_bar(b, Vector3(x, 0.97, 1.04), Vector3(x, 0.97, 2.86), 0.003, Color(0.2, 0.2, 0.2), 3, -1.0, MB.ROPE)
		for k in 2 + lvl * 2:
			_lantern(b, x, 0.97, 1.2 + k * 1.5 / (1.0 + lvl * 2.0), [Color(0.92, 0.3, 0.16), Color(0.95, 0.75, 0.25), Color(0.3, 0.6, 0.55)][k % 3])
	if lvl >= 2:   # a signboard of a fish, and a line across the front
		Models._w_fish(b, 1.0, 1.12, 0.84, 0.3, Color(0.9, 0.72, 0.3))
	if lvl >= 3:
		for k in 5:
			_lantern(b, 0.4 + k * 0.3, 0.92, 0.82, [Color(0.95, 0.75, 0.25), Color(0.92, 0.3, 0.16)][k % 2])

## The charcoal pit: a long trough on short legs, of clay at first and of dressed stone later, standing on a tray of sand so
## that the deck does not burn. Sticks lie across it, and on them the fish in their split-bamboo clamps, handles to the cook.
static func _grill_pit(b: MB, lvl: int) -> void:
	var r: Rect2 = GRILL_PIT[lvl - 1]
	var y := DECK - 0.005
	var c := r.get_center()
	var clay: Color = [Color(0.66, 0.4, 0.27), Color(0.6, 0.56, 0.5), Color(0.66, 0.62, 0.56)][lvl - 1]
	var mat := MB.PLASTER if lvl == 1 else MB.STONE
	b.box(r.size.x + 0.1, 0.018, r.size.y + 0.1, c.x, y, c.y, Color(0.8, 0.72, 0.54), MB.EARTH)
	for z: float in [r.position.y + 0.1, c.y, r.end.y - 0.1]:
		b.box(r.size.x - 0.04, 0.06, 0.08, c.x, y + 0.012, z, clay.darkened(0.2), mat)
	b.box(r.size.x, 0.03, r.size.y, c.x, y + 0.068, c.y, clay.darkened(0.08), mat)
	for s: float in [-1.0, 1.0]:
		b.box(0.032, 0.07, r.size.y, c.x + s * (r.size.x * 0.5 - 0.016), y + 0.096, c.y, clay, mat)
		b.box(r.size.x - 0.06, 0.07, 0.032, c.x, y + 0.096, c.y + s * (r.size.y * 0.5 - 0.016), clay, mat)
	b.box(r.size.x - 0.06, 0.02, r.size.y - 0.06, c.x, y + 0.098, c.y, Color(0.85, 0.2, 0.06), MB.FIRE)
	var n := int(r.size.y * 37.0)
	for k in n:   # the coals: they glow while somebody cooks, and lie dark when the grill is shut
		var q := Vector2(fposmod(k * 0.618, 1.0), (k + 0.5) / n)
		# Charred, ashy tops interrupt the bed of glowing embers.
		var ash := k % 5 in [0, 2, 3]
		var col := Color(0.22, 0.18, 0.16).lightened(0.065 * (k % 4)) if ash else Color(1.0, 0.26 + 0.06 * (k % 3), 0.06)
		b.sph(0.022 + 0.005 * (k % 3), r.position.x + 0.055 + q.x * (r.size.x - 0.11), y + 0.122, r.position.y + 0.05 + q.y * (r.size.y - 0.1), col, MB.STONE if ash else MB.FIRE, Vector3(1.28, 0.7, 1.2), 5, 3, 0.3, k)
	for x: float in [c.x - 0.075, c.x + 0.075]:
		Models._w_bar(b, Vector3(x, y + 0.17, r.position.y), Vector3(x, y + 0.17, r.end.y), 0.006, Color(0.3, 0.27, 0.24), 4, -1.0, MB.IRON)
	# the fish; where the cooks stand there is room for the one each of them has in hand (AnimsGrill)
	for z: float in ([1.94, 2.06, 2.47, 2.58] if lvl == 1 else ([2.12, 2.24, 2.47, 2.58] if lvl == 2 else [1.91, 2.01, 2.23, 2.33, 2.55, 2.65])):
		var was := b.base
		b.base = was * Transform3D(Basis(Vector3(0, 0, 1), -PI * 0.5) * Basis(Vector3.UP, PI * 0.5), Vector3(c.x - 0.13, y + 0.186, z))
		AnimsGrill.clamp_(b)
		b.base = was


# ---------- the academy: a hall of books, a reading verandah, and a tower to watch the stars from ----------

## people: two scholars read on the verandah at (0.75, 0.35, 1.62) and (1.45, 0.35, 1.62), facing the yard; a third
## stands at the chart table in the yard (2.15, 0, 2.3). Entrance: steps at x 1.1, z 2.0..2.3.
static func akademi(b: MB, lvl: int) -> void:
	var post := ModelsTown._post(lvl)
	var trim: Color = [Color(0.7, 0.55, 0.34), Color(0.95, 0.86, 0.62), Color(0.93, 0.74, 0.34)][lvl - 1]
	var paint: Color = [Color(0.3, 0.36, 0.5), Color(0.2, 0.34, 0.56), Color(0.16, 0.3, 0.52)][lvl - 1]
	var wall: Color = [Color(0.86, 0.74, 0.5), Color(0.93, 0.9, 0.82), Color(0.95, 0.93, 0.86)][lvl - 1]
	var wmat := MB.WEAVE if lvl == 1 else MB.PLASTER
	var roof := Models._th(1)
	var st := 0.3
	var fy := st + 0.05
	var wh := 0.6 + 0.04 * lvl
	var brass := Color(0.86, 0.68, 0.28)
	# swept yard
	ModelsTown._pad(b, 0.08, 2.0, 2.92, 2.94, 0.015, Color(0.72, 0.6, 0.42) if lvl < 3 else Color(0.8, 0.74, 0.62), MB.EARTH if lvl < 3 else MB.STONE)
	# the hall of books
	Models._house(b, 1.1, 0.72, 1.8, 0.9, st, wh, 0.6 + 0.05 * lvl, wall, roof, false, 0.13, wmat, ModelsTown._ro(trim, lvl, {"ox": 0.3, "oz": 0.34, "dado": paint.darkened(0.1)}))
	Models._door(b, 1.1, fy, 1.17, 0.24, 0.4, true, paint)
	for x: float in [0.5, 1.7]:
		Models._window(b, x, fy + 0.2, 1.17, 0.2, 0.22, false, paint)
	# the reading verandah, its back half under a lean roof
	Models._h_deck(b, 1.1, 1.6, 1.9, 0.8, st, post)
	for k in 4:
		Models._h_col(b, 0.2 + 0.6 * k, fy, 1.52, 0.52, post, 0.022, trim)
	Models._h_lean(b, 1.1, 1.15, 2.0, 0.46, fy + 0.7, 0.14, roof.darkened(0.06), trim)
	Models._h_rail(b, 0.17, 1.98, 0.9, 1.98, fy, 0.13, post, trim if lvl >= 2 else Models.NOC, 0.36)
	Models._h_rail(b, 1.3, 1.98, 2.03, 1.98, fy, 0.13, post, trim if lvl >= 2 else Models.NOC, 0.36)
	Models._stairs(b, 1.1, 2.01, 0.32, st, 3, lvl >= 2)
	for x: float in [0.75, 1.45]:   # the scholars' mats and book-rests
		ModelsTown._mat(b, x, fy, 1.62, 0.3, 0.32, paint if x < 1.0 else Color(0.62, 0.22, 0.18))
		ModelsTown._rehal(b, x, fy + 0.01, 1.79)
	# the shelf of manuscripts against the wall, and scrolls in a jar
	var old := Models._h_in(b, 1.76, fy, 1.26, 0.0)
	ModelsTown._shelf(b, 0.42, 2 + mini(lvl, 2), 4, post, 0.13)
	b.base = old
	ModelsTown._pot(b, 0.3, fy, 1.3, 1.5, Color(0.3, 0.42, 0.5))
	for k in 3:
		b.cyl(0.011, 0.011, 0.16, 0.285 + 0.018 * k, fy + 0.09, 1.3 + 0.012 * (k % 2), Color(0.93, 0.88, 0.72), MB.COTTON, 5, Vector3(0.12 * (k - 1), 0, 0.1 * (k - 1)))
	ModelsTown._oil(b, 1.1, fy + 0.56, 1.5, 0.95)
	# the star tower: a room at level 1, a storey more with each level, and on its flat top the armillary sphere
	var tx := 2.5
	var tz := 0.68
	var tw := 0.62
	var ty := 0.0
	b.box(tw + 0.14, 0.1, tw + 0.14, tx, 0, tz, Models.STONEC, MB.STONE)
	ty = 0.1
	for k in lvl:
		var sh: float = [0.66, 0.5, 0.44][k]
		b.box(tw, sh, tw, tx, ty, tz, wall if lvl > 1 else Color(0.8, 0.68, 0.46), wmat, Vector3.ZERO, 0.1)
		for c: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:
			b.box(0.045, sh, 0.045, tx + c.x * (tw * 0.5 - 0.01), ty, tz + c.y * (tw * 0.5 - 0.01), post, MB.WOOD)
		old = Models._h_in(b, tx, ty, tz + tw * 0.5, 0.0)
		if k == 0:
			b.box(0.17, 0.32, 0.012, 0, 0, 0.004, paint, MB.WOOD)
		else:
			b.box(0.13, 0.17, 0.012, 0, 0.14, 0.004, Color(0.16, 0.14, 0.12), MB.COL)
			b.box(0.16, 0.02, 0.02, 0, 0.12, 0.008, trim, MB.WOOD)
		b.base = old
		ty += sh
		b.box(tw + 0.1, 0.035, tw + 0.1, tx, ty, tz, post, MB.WOOD)
		ty += 0.035
		tw -= 0.06
	Models._h_rail(b, tx - tw * 0.5 - 0.02, tz + tw * 0.5 + 0.02, tx + tw * 0.5 + 0.02, tz + tw * 0.5 + 0.02, ty, 0.1, post, Models.NOC, 0.2)
	Models._h_rail(b, tx + tw * 0.5 + 0.02, tz + tw * 0.5 + 0.02, tx + tw * 0.5 + 0.02, tz - tw * 0.5 - 0.02, ty, 0.1, post, Models.NOC, 0.2)
	b.cyl(0.035, 0.05, 0.12, tx, ty, tz, Models.STONEC, MB.STONE, 8)   # its stand
	var ay := ty + 0.27
	b.tube(PackedVector3Array([Vector3(tx, ty + 0.12, tz), Vector3(tx, ay - 0.13, tz)]), 0.01, brass, MB.GOLD, 5)
	b.torus(0.13, 0.009, tx, ay, tz, brass, MB.GOLD, 16, 5, Vector3(PI * 0.5, 0, 0))
	b.torus(0.13, 0.009, tx, ay, tz, brass, MB.GOLD, 16, 5, Vector3(PI * 0.5, PI * 0.5, 0))
	b.torus(0.125, 0.008, tx, ay, tz, brass.lightened(0.1), MB.GOLD, 16, 5, Vector3(0.41, 0, 0))
	b.torus(0.09, 0.007, tx, ay, tz, brass, MB.GOLD, 14, 4, Vector3(PI * 0.5 - 0.41, 0.6, 0))
	b.sph(0.03, tx, ay - 0.03, tz, Color(0.3, 0.5, 0.62), MB.GLAZE, Vector3.ONE, 8, 5)
	if lvl >= 2:   # a far-seeing tube on a stand, pointed at the sky
		b.cyl(0.012, 0.018, 0.2, tx - 0.17, ty, tz + 0.17, post, MB.WOOD, 5)
		b.tube(PackedVector3Array([Vector3(tx - 0.24, ty + 0.16, tz + 0.2), Vector3(tx - 0.08, ty + 0.3, tz + 0.12)]), 0.02, brass, MB.GOLD, 6, 0.014)
	# the yard: the chart table, the sundial, a globe of the heavens (level 3), a lamp, a tree for shade
	b.box(0.5, 0.03, 0.34, 2.15, 0.2, 2.56, Models.WM, MB.WOOD)
	for c: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		b.box(0.03, 0.2, 0.03, 2.15 + c.x * 0.22, 0, 2.56 + c.y * 0.14, post, MB.WOOD)
	b.box(0.4, 0.004, 0.26, 2.15, 0.231, 2.56, Color(0.92, 0.86, 0.68), MB.COTTON, Vector3(0, 0.08, 0))
	for k in 4:   # coast and courses on the chart
		b.box(0.26 - 0.05 * k, 0.002, 0.008, 2.13 + 0.02 * k, 0.236, 2.48 + 0.045 * k, Color(0.3, 0.42, 0.6) if k % 2 == 0 else Color(0.6, 0.28, 0.2), MB.COTTON, Vector3(0, 0.08 + 0.25 * k, 0))
	b.cyl(0.02, 0.02, 0.012, 2.33, 0.232, 2.47, brass, MB.GOLD, 8)   # a compass
	b.cyl(0.09, 0.11, 0.26, 0.5, 0.015, 2.5, Models.STONEC, MB.STONE, 8)   # the sundial
	b.cyl(0.13, 0.13, 0.02, 0.5, 0.275, 2.5, Color(0.9, 0.88, 0.8), MB.STONE, 12)
	b.tube(PackedVector3Array([Vector3(0.5, 0.295, 2.5), Vector3(0.5, 0.39, 2.43)]), 0.008, brass, MB.GOLD, 4, 0.003)
	if lvl == 3:
		b.cyl(0.05, 0.07, 0.2, 1.62, 0.015, 2.62, Models.WM, MB.WOOD, 8)
		b.sph(0.1, 1.62, 0.21, 2.62, Color(0.2, 0.3, 0.5), MB.GLAZE, Vector3.ONE, 12, 8)
		b.torus(0.105, 0.007, 1.62, 0.31, 2.62, brass, MB.GOLD, 14, 4, Vector3(0.41, 0, 0))
	ModelsTown._lamp(b, 0.82, 2.2, 0.5)
	ModelsTown._plant(b, "pandan", 2.78, 0.02, 2.2, 0.4, 5)
	if lvl >= 2:
		ModelsTown._pot(b, 1.42, 0.015, 2.2, 1.4, Color(0.3, 0.44, 0.52))

const LODGE_FLOOR := 0.35     # the verandah the guides sit on
## The Visitors' Lodge, 3 x 3: a rest house on posts with the guests' room behind and a wide verandah in front, where
## the guides have their table with the map of the place; a welcome arch with the lodge's pennants over the way in,
## a board with the sights painted on it, the walking staffs in their rack, and a table of young coconuts in the yard
## (the evening fire is lit before the lodge, where there is room for all). Level 2 adds the sleeping loft (guests stay the night) and lanterns; level 3 a look-out on the roof.
# people: the guides at the table on the verandah (x 0.6 / 1.5, z 1.62); the way in under the arch at x 1.5.
static func rumah_pelawat(b: MB, lvl: int) -> void:
	var post := ModelsTown._post(lvl)
	var trim: Color = [Color(0.72, 0.56, 0.32), Color(0.95, 0.86, 0.6), Color(0.94, 0.76, 0.34)][lvl - 1]
	var paint: Color = [Color(0.2, 0.46, 0.44), Color(0.14, 0.44, 0.44), Color(0.1, 0.4, 0.42)][lvl - 1]
	var wall: Color = [Color(0.84, 0.72, 0.48), Color(0.9, 0.84, 0.68), Color(0.94, 0.9, 0.8)][lvl - 1]
	var wmat := MB.WEAVE if lvl < 3 else MB.PLASTER
	var roof := Models._th(1)
	var st := 0.3
	var fy := st + 0.05
	var wh := 0.56 + 0.05 * lvl
	var gold := Color(0.82, 0.65, 0.16)
	var red := Color(0.72, 0.25, 0.17)
	# the swept yard
	ModelsTown._pad(b, 0.08, 2.0, 2.92, 2.94, 0.015, Color(0.74, 0.62, 0.44) if lvl < 3 else Color(0.8, 0.75, 0.64), MB.EARTH if lvl < 3 else MB.STONE)
	# the guests' room
	Models._house(b, 1.5, 0.74, 2.5, 0.94, st, wh, 0.62 + 0.07 * lvl, wall, roof, false, 0.13, wmat, ModelsTown._ro(trim, lvl, {"ox": 0.3, "oz": 0.34, "dado": paint.darkened(0.1)}))
	Models._door(b, 1.5, fy, 1.21, 0.26, 0.4, true, paint)
	for x: float in [0.62, 2.38]:
		Models._window(b, x, fy + 0.2, 1.21, 0.22, 0.22, false, paint)
	if lvl >= 2:   # the sleeping loft: a dormer in the roof with its shutters open
		var ly := fy + wh + 0.2
		b.box(0.5, 0.26, 0.3, 1.5, ly, 1.02, wall, wmat, Vector3.ZERO, 0.1)
		b.roof(0.66, 0.2, 0.46, 1.5, ly + 0.26, 1.02, roof.darkened(0.05), true, 0.3, 0.05, 0.03, 0.04)
		b.box(0.2, 0.15, 0.012, 1.5, ly + 0.05, 1.175, Color(0.16, 0.14, 0.12), MB.COL)
		for sx: float in [-1.0, 1.0]:
			b.box(0.09, 0.15, 0.012, 1.5 + sx * 0.15, ly + 0.05, 1.19, paint, MB.WOOD, Vector3(0, sx * 0.5, 0))
	# the verandah, under a lean roof
	Models._h_deck(b, 1.5, 1.62, 2.6, 0.8, st, post)
	for k in 5:
		Models._h_col(b, 0.24 + 0.63 * k, fy, 1.96, 0.52, post, 0.022, trim)
	Models._h_lean(b, 1.5, 1.19, 2.72, 0.86, fy + 0.72, 0.16, roof.darkened(0.06), trim)
	Models._h_rail(b, 0.2, 2.0, 1.28, 2.0, fy, 0.13, post, trim if lvl >= 2 else Models.NOC, 0.36)
	Models._h_rail(b, 1.72, 2.0, 2.8, 2.0, fy, 0.13, post, trim if lvl >= 2 else Models.NOC, 0.36)
	Models._stairs(b, 1.5, 2.03, 0.36, st, 3, lvl >= 2)
	# the guides' table with the map spread on it, and their mats
	b.box(0.5, 0.02, 0.3, 1.05, fy + 0.11, 1.62, Models.WM, MB.WOOD)
	for c: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		b.box(0.025, 0.11, 0.025, 1.05 + c.x * 0.22, fy, 1.62 + c.y * 0.12, post, MB.WOOD)
	b.box(0.4, 0.004, 0.24, 1.05, fy + 0.131, 1.62, Color(0.93, 0.87, 0.7), MB.COTTON, Vector3(0, 0.06, 0))
	b.box(0.16, 0.003, 0.1, 1.0, fy + 0.134, 1.6, Color(0.42, 0.62, 0.38), MB.COTTON, Vector3(0, 0.3, 0))    # the land
	b.box(0.1, 0.003, 0.03, 1.14, fy + 0.134, 1.66, Color(0.4, 0.62, 0.78), MB.COTTON, Vector3(0, -0.5, 0))   # the river
	for x: float in [0.62, 1.48]:
		ModelsTown._mat(b, x, fy, 1.62, 0.26, 0.3, paint if x < 1.0 else red)
	# the guests' end of the verandah: mats, a water jar and cups, a hammock at the higher levels
	for x: float in [2.05, 2.5]:
		ModelsTown._mat(b, x, fy, 1.62, 0.3, 0.44, Color(0.8, 0.7, 0.42))
	ModelsTown._pot(b, 2.72, fy, 1.34, 1.3, Color(0.36, 0.3, 0.24))
	ModelsTown._oil(b, 1.5, fy + 0.58, 1.9, 0.95)
	# the staffs and flags in their rack by the stair
	b.box(0.2, 0.02, 0.05, 0.42, fy + 0.2, 1.3, post, MB.WOOD)
	for k in 4:
		b.cyl(0.006, 0.007, 0.36, 0.34 + 0.05 * k, fy, 1.3, Models.WM.lightened(0.1 * (k % 2)), MB.WOOD, 4, Vector3(0.06 * (k - 1.5), 0, 0))
	b.box(0.09, 0.05, 0.004, 0.39, fy + 0.31, 1.3, gold, MB.SILK)
	b.box(0.09, 0.05, 0.004, 0.49, fy + 0.3, 1.3, red, MB.SILK)
	# the welcome arch over the way in: two posts, a carved beam, the pennants, a lantern each side from level 2
	for sx: float in [-1.0, 1.0]:
		b.cyl(0.028, 0.034, 0.74, 1.5 + sx * 0.42, 0.0, 2.84, post, MB.WOOD, 6)
		b.box(0.07, 0.04, 0.07, 1.5 + sx * 0.42, 0.0, 2.84, Models.STONEC, MB.STONE)
		if lvl >= 2:
			_lantern(b, 1.5 + sx * 0.3, 0.7, 2.84, Color(0.95, 0.72, 0.3))
	b.box(1.04, 0.06, 0.05, 1.5, 0.72, 2.84, post, MB.WOOD)
	b.roof(1.16, 0.12, 0.2, 1.5, 0.78, 2.84, roof.darkened(0.08), false, 0.3, 0.04, 0.03, 0.03)
	b.box(0.5, 0.11, 0.014, 1.5, 0.585, 2.845, paint, MB.WOOD)
	b.box(0.44, 0.02, 0.016, 1.5, 0.66, 2.848, gold, MB.WOOD)
	for k in 5:   # the name of the place, as five brush strokes
		b.box(0.05, 0.035, 0.018, 1.34 + 0.08 * k, 0.61, 2.85, Color(0.95, 0.9, 0.78), MB.WOOD, Vector3(0, 0, 0.3 * (k % 2) - 0.15))
	for k in 7:
		b.box(0.05, 0.07, 0.004, 1.11 + 0.13 * k, 0.635 - 0.015 * absf(k - 3.0), 2.875, gold if k % 2 == 0 else red, MB.SILK, Vector3(0, 0, 0.12 * (k - 3)))
	# the board with the sights of the place painted on it
	for sx: float in [-1.0, 1.0]:
		b.cyl(0.016, 0.02, 0.5, 0.52 + sx * 0.24, 0.0, 2.52, post, MB.WOOD, 5)
	b.box(0.56, 0.34, 0.02, 0.52, 0.2, 2.52, Color(0.93, 0.88, 0.72), MB.COTTON)
	b.box(0.62, 0.03, 0.06, 0.52, 0.54, 2.52, post, MB.WOOD)
	b.box(0.3, 0.14, 0.004, 0.5, 0.24, 2.532, Color(0.44, 0.64, 0.4), MB.COTTON)
	b.box(0.34, 0.03, 0.004, 0.52, 0.3, 2.534, Color(0.42, 0.64, 0.8), MB.COTTON, Vector3(0, 0, 0.5))
	for e: Array in [[0.36, 0.44], [0.5, 0.3], [0.64, 0.42], [0.7, 0.28], [0.34, 0.27]]:   # the stops, each a red dot
		b.sph(0.014, e[0], e[1], 2.535, red, MB.COL, Vector3(1, 1, 0.3), 6, 3)
	# the welcome table in the yard: young coconuts for whoever comes in off the boat, and logs to sit on
	b.box(0.44, 0.03, 0.3, 2.3, 0.17, 2.5, Models.WM, MB.WOOD)
	for c: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		b.box(0.03, 0.17, 0.03, 2.3 + c.x * 0.19, 0, 2.5 + c.y * 0.12, post, MB.WOOD)
	for e: Array in [[2.18, 2.46, 0], [2.3, 2.55, 1], [2.42, 2.47, 2]]:
		b.sph(0.05, e[0], 0.2, e[1], Color(0.36, 0.6, 0.24).lightened(0.06 * e[2]), MB.PEEL, Vector3(1, 1.1, 1), 7, 5)
		b.cyl(0.004, 0.004, 0.06, e[0] + 0.01, 0.28, e[1], Color(0.9, 0.84, 0.6), MB.ROPE, 3, Vector3(0.3, 0, 0.2))
	for e: Array in [[2.72, 2.44, 0.3], [1.96, 2.72, -0.5]]:
		b.cyl(0.05, 0.05, 0.34, e[0], 0.05, e[1], Models.WM.darkened(0.15), MB.WOOD, 7, Vector3(PI * 0.5, e[2], 0))
	if lvl >= 2:   # a hammock slung between two verandah posts
		b.tube(PackedVector3Array([Vector3(2.13, fy + 0.34, 1.96), Vector3(2.3, fy + 0.2, 1.93), Vector3(2.5, fy + 0.17, 1.93), Vector3(2.76, fy + 0.34, 1.96)]), 0.03, Color(0.86, 0.8, 0.62), MB.WEAVE, 5, 0.03, 0.3)
	if lvl >= 3:   # the look-out on the ridge, with the lodge's long banner over it
		var ty := fy + wh + 0.62 + 0.21
		b.box(0.5, 0.03, 0.44, 2.3, ty - 0.2, 0.74, post, MB.WOOD)
		for c: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			b.cyl(0.014, 0.016, 0.3, 2.3 + c.x * 0.22, ty - 0.18, 0.74 + c.y * 0.19, post, MB.WOOD, 5)
		b.roof(0.66, 0.2, 0.6, 2.3, ty + 0.12, 0.74, roof.darkened(0.04), false, 0.3, 0.05, 0.03, 0.04)
		b.cyl(0.01, 0.014, 0.62, 2.3, ty + 0.2, 0.74, post, MB.WOOD, 5)
		b.box(0.26, 0.09, 0.006, 2.44, ty + 0.7, 0.74, gold, MB.SILK)
		b.box(0.26, 0.03, 0.007, 2.44, ty + 0.76, 0.74, red, MB.SILK)
	else:
		b.cyl(0.01, 0.014, 0.9, 2.86, 0.0, 2.08, post, MB.WOOD, 5)
		b.box(0.2, 0.08, 0.006, 2.75, 0.8, 2.08, gold, MB.SILK)
		b.box(0.2, 0.026, 0.007, 2.75, 0.855, 2.08, red, MB.SILK)
