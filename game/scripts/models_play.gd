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
				b.cyl(0.013, 0.004, 0.065, x + cos(a) * rr, 0.045 + h * rng.randf_range(0.3, 0.9), z + sin(a) * rr, col, MB.COL, 4, Vector3(0.3 * sin(a), 0, -0.3 * cos(a)))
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
