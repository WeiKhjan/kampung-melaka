class_name ModelsRest
extends RefCounted
## The resting grounds of the Indian, Kadazan and Iban communities (3 x 3 each, three levels), beside the Muslim
## burial ground and the Chinese cemetery of ModelsTown. Metres = tiles; y = 0 is the ground, the gate is at
## (1.5, 0, 2.95) and the path runs from it toward -z; families stand on the path, facing -z.
##   kubur_india    a Hindu cremation ground: a stone platform under a roof, a standing lamp at its head, niches
##                  where a lamp is lit for each of the departed (the ashes go to the water), a tree to sit under
##   kubur_kadazan  burial jars under little roofs, and a standing stone raised to the forebears
##   kubur_iban     a pendam in a clearing of the forest: the huts (sungkup) over the graves, with their jars

const STONE := Color(0.72, 0.7, 0.66)
const SAND := Color(0.78, 0.68, 0.5)
const MARI := Color(1.0, 0.58, 0.05)
const WHITE := Color(0.95, 0.93, 0.87)

static func build(b: MB, id: String, lvl: int) -> void:
	match id:
		"kubur_india": india(b, lvl)
		"kubur_kadazan": kadazan(b, lvl)
		"kubur_iban": iban(b, lvl)
	b.at()

static func _tuft(b: MB, n: int, seed_: int, keep := 0.36) -> void:
	for k in n:
		var gx := 0.2 + 2.6 * Models._w_h(k, seed_)
		var gz := 0.35 + 2.4 * Models._w_h(k, seed_ + 1)
		if absf(gx - 1.5) > keep:
			ModelsTown._plant(b, "wildflower" if k % 3 == 0 else "grass_tuft", gx, 0, gz, 0.8, k + seed_)

static func india(b: MB, lvl: int) -> void:
	b.quad(2.9, 2.9, 1.5, 0.008, 1.5, Color(0.5, 0.62, 0.34))
	var pc := SAND if lvl < 3 else Color(0.74, 0.7, 0.63)
	var pm := MB.COL if lvl < 3 else MB.STONE
	b.box(0.5, 0.014, 1.55, 1.5, 0.006, 2.18, pc, pm)
	b.box(1.9, 0.013, 0.5, 1.5, 0.006, 1.6, pc, pm)
	# the platform, on its plinth, under a roof on four pillars
	b.box(1.34, 0.12, 0.98, 1.5, 0, 0.8, STONE, MB.STONE)
	b.box(0.62, 0.06, 0.16, 1.5, 0, 1.37, STONE.darkened(0.06), MB.STONE)
	b.box(0.4, 0.07, 0.76, 1.5, 0.12, 0.78, STONE.darkened(0.14), MB.STONE)
	var pil: Color = [ModelsTown.WD, WHITE, WHITE][lvl - 1]
	for x: float in [0.93, 2.07]:
		for z: float in [0.4, 1.2]:
			b.cyl(0.034, 0.04, 0.6, x, 0.12, z, pil, MB.WOOD if lvl == 1 else MB.PLASTER, 8)
			if lvl >= 2:
				b.box(0.11, 0.03, 0.11, x, 0.69, z, pil, MB.PLASTER)
				b.cyl(0.042, 0.042, 0.05, x, 0.2, z, Color(0.8, 0.2, 0.16), MB.COL, 8)
	if lvl == 1:
		b.roof(1.55, 0.36, 1.2, 1.5, 0.72, 0.8, Models._th(1), false, 0.3, 0.05, 0.04, 0.04, MB.THATCH)
	else:
		b.box(1.36, 0.06, 1.02, 1.5, 0.72, 0.8, WHITE, MB.PLASTER)
		for k in 7:   # the red and white bands of a temple wall, on the cornice
			b.box(0.1, 0.062, 1.03, 0.9 + k * 0.2, 0.72, 0.8, Color(0.8, 0.2, 0.16), MB.COL)
		b.roof(1.6, 0.3, 1.24, 1.5, 0.78, 0.8, ModelsTown.TILEC, false, 0.25, 0.04, 0.05, 0.04, MB.TILE, true, WHITE, 0.05)
		if lvl == 3:
			for x: float in [1.1, 1.5, 1.9]:   # brass finials along the ridge
				b.lathe(PackedVector2Array([Vector2(0.03, 0), Vector2(0.045, 0.03), Vector2(0.02, 0.07), Vector2(0.03, 0.09), Vector2(0.0, 0.15)]), x, 1.06, 0.8, ModelsTown.BRASS, MB.GOLD, 8)
	# the standing lamp at the head of the platform
	b.lathe(PackedVector2Array([Vector2(0.06, 0), Vector2(0.02, 0.03), Vector2(0.014, 0.2), Vector2(0.03, 0.23), Vector2(0.014, 0.26), Vector2(0.05, 0.3), Vector2(0.0, 0.31)]), 1.5, 0.12, 0.3, ModelsTown.BRASS, MB.GOLD, 9)
	ModelsFest._diya(b, 1.5, 0.43, 0.3, 1.3)
	# a lamp for each of the departed, along the wall
	var niches: Array = [[0.34, 1.34], [0.34, 2.14]]
	if lvl >= 2:
		niches.append_array([[0.34, 1.74], [0.34, 2.54]])
	if lvl >= 3:
		niches.append_array([[2.66, 2.1], [2.66, 2.5]])
	for q: Array in niches:
		b.at(q[0], 0.0, q[1], PI * 0.5 if float(q[0]) < 1.5 else -PI * 0.5, 0.9)
		ModelsStage.grave(b, 2)
	b.at()
	# the tree, with a round seat about its foot, and the tulasi in its planter
	b.cyl(0.34, 0.36, 0.1, 2.5, 0, 0.6, WHITE if lvl > 1 else STONE, MB.PLASTER if lvl > 1 else MB.STONE, 12)
	ModelsTown._tree(b, 2.5, 0.08, 0.6, 1.35 + 0.1 * lvl, 0.5, 31, 0.29, 30, 5)
	b.box(0.17, 0.2, 0.17, 2.56, 0, 1.52, WHITE if lvl > 1 else STONE, MB.PLASTER)
	b.box(0.21, 0.03, 0.21, 2.56, 0.2, 1.52, Color(0.8, 0.2, 0.16) if lvl > 1 else STONE.darkened(0.1), MB.COL)
	ModelsTown._plant(b, "wildflower", 2.56, 0.22, 1.52, 0.7, 5)
	# water for the rites, and the pots
	Props.tempayan(b, 2.02, 0, 2.7, Color(0.5, 0.3, 0.2))
	for k in 3:
		ModelsTown._pot(b, 2.3 + k * 0.13, 0.0, 2.74 - 0.04 * (k % 2), 1.2, Color(0.66, 0.36, 0.22), MB.COL)
	ModelsTown._petals(b, 1.25, 1.45, 1.75, 2.7, 0.022, 6 + lvl * 3, MARI, 3)
	ModelsTown._petals(b, 1.32, 0.45, 1.68, 1.1, 0.2, 5, Color(1.0, 0.84, 0.15), 8)
	_tuft(b, 4 + lvl * 2, 71, 0.5)
	if lvl == 1:
		for q: Array in [[0.08, 0.08, 0.08, 2.92], [0.08, 0.08, 2.92, 0.08], [2.92, 0.08, 2.92, 2.92], [0.08, 2.92, 1.18, 2.92], [1.82, 2.92, 2.92, 2.92]]:
			ModelsTown._low_fence(b, q[0], q[1], q[2], q[3])
		return
	for q: Array in [[0.07, 0.07, 0.07, 2.93], [0.07, 0.07, 2.93, 0.07], [2.93, 0.07, 2.93, 2.93], [0.07, 2.93, 1.16, 2.93], [1.84, 2.93, 2.93, 2.93]]:
		ModelsTown._wall(b, q[0], q[1], q[2], q[3], 0.18, Color(0.8, 0.2, 0.16))
	var gh := 0.56 if lvl == 2 else 0.84
	for x: float in [1.18, 1.82]:
		b.box(0.13, gh, 0.13, x, 0, 2.93, WHITE, MB.PLASTER, Vector3.ZERO, 0.08)
		b.box(0.17, 0.035, 0.17, x, gh, 2.93, Color(0.8, 0.2, 0.16), MB.COL)
		ModelsFest._diya(b, x, gh + 0.035, 2.93, 1.1)
	if lvl == 2:
		return
	b.box(0.82, 0.07, 0.11, 1.5, gh - 0.02, 2.93, WHITE, MB.PLASTER)
	for k in 9:   # a garland of marigolds across the gateway
		var gx := 1.22 + k * 0.07
		b.sph(0.024, gx, gh - 0.05 - 0.05 * sin(PI * k / 8.0), 2.99, MARI if k % 2 == 0 else Color(1.0, 0.84, 0.15), MB.COL, Vector3.ONE, 6, 4)
	ModelsTown._pelita(b, 0.95, 0.0, 2.2, 1.3)
	ModelsTown._pelita(b, 2.05, 0.0, 2.2, 1.3)
	ModelsTown._bench(b, 2.5, 0.0, 1.05, 0.5, 0.17, 0.14)

## A standing stone, a little rough, a little leaning.
static func _menhir(b: MB, x: float, z: float, h: float, seed_: int) -> void:
	b.sph(h * 0.5, x, h * 0.42, z, Color(0.6, 0.6, 0.57), MB.COL, Vector3(0.42, 1.0, 0.3), 7, 5, 0.035, seed_)
	b.sph(0.1, x, 0.0, z, Color(0.4, 0.52, 0.3), MB.COL, Vector3(1.5, 0.3, 1.3), 7, 3)

static func kadazan(b: MB, lvl: int) -> void:
	b.quad(2.9, 2.9, 1.5, 0.008, 1.5, Color(0.44, 0.62, 0.32))
	var pc := Color(0.66, 0.54, 0.38) if lvl < 3 else Color(0.68, 0.66, 0.6)
	b.box(0.46, 0.014, 2.3, 1.5, 0.006, 1.8, pc, MB.COL if lvl < 3 else MB.STONE)
	# the jars, each under its little roof
	var jars: Array = [[0.62, 1.25, 0.2], [2.38, 1.3, -0.2], [0.6, 2.2, 0.15]]
	if lvl >= 2:
		jars.append_array([[2.4, 2.2, -0.15], [2.05, 0.72, -0.3]])
	if lvl >= 3:
		jars.append_array([[0.62, 1.72, 0.1], [2.38, 1.76, -0.1]])
	for q: Array in jars:
		b.at(q[0], 0.0, q[1], q[2], 0.82)
		ModelsStage.grave(b, 3)
	b.at()
	# the standing stones of the forebears, at the head of the path
	_menhir(b, 1.5, 0.42, 0.62 + 0.06 * lvl, 3)
	if lvl >= 2:
		_menhir(b, 1.22, 0.5, 0.4, 5)
	if lvl >= 3:
		_menhir(b, 1.8, 0.48, 0.48, 7)
	b.box(0.3, 0.05, 0.2, 1.5, 0.0, 0.78, Color(0.6, 0.6, 0.57), MB.STONE)   # where the rice wine and the betel are set down
	ModelsTown._pot(b, 1.43, 0.05, 0.78, 0.9, Color(0.42, 0.26, 0.16))
	b.cyl(0.03, 0.02, 0.025, 1.58, 0.05, 0.78, Color(0.85, 0.8, 0.6), MB.COL, 7)
	ModelsTown._tree(b, 2.62, 0, 0.36, 1.5, 0.55, 41, 0.3, 32, 5)
	if lvl == 1:
		ModelsTown._tree(b, 0.42, 0, 0.42, 1.15, 0.42, 42, 0.26, 24, 4)
	ModelsTown._petals(b, 1.3, 0.9, 1.7, 2.7, 0.022, 5 + lvl * 2, Color(1.0, 0.95, 0.8), 2)
	_tuft(b, 6 + lvl * 2, 81)
	# bamboo fence and the gate
	for q: Array in [[0.08, 0.08, 0.08, 2.92], [0.08, 0.08, 2.92, 0.08], [2.92, 0.08, 2.92, 2.92], [0.08, 2.92, 1.18, 2.92], [1.82, 2.92, 2.92, 2.92]]:
		ModelsTown._low_fence(b, q[0], q[1], q[2], q[3])
	var gh := 0.5 + 0.14 * lvl
	for x: float in [1.18, 1.82]:
		b.cyl(0.03, 0.036, gh, x, 0, 2.92, ModelsTown.BAMBOO, MB.COL, 7)
	b.cyl(0.024, 0.024, 0.84, 1.5, gh - 0.06, 2.92, ModelsTown.BAMBOO, MB.COL, 7, Vector3(0, 0, PI * 0.5))
	for k in 5:   # strips of young palm leaf hung from the bar
		b.box(0.018, 0.14, 0.004, 1.26 + k * 0.12, gh - 0.21, 2.92, Color(0.84, 0.82, 0.5), MB.COL)
	if lvl == 1:
		return
	# --- level 2: a hut to rest in, out of the sun
	var r := ModelsTown._hall(b, 0.22, 0.22, 0.95, 0.74, 0.16, 0.4, ModelsTown._post(lvl), ModelsTown.BAMBOO, 0.5)
	b.roof(0.98, 0.3, 0.8, 0.585, r, 0.48, Models._th(1), false, 0.3, 0.05, 0.04, 0.04, MB.THATCH)
	ModelsTown._mat(b, 0.585, 0.17, 0.48, 0.5, 0.36, ModelsTown.LEAFG)
	if lvl == 2:
		return
	# --- level 3: lamps by the path, a gong to call the family together, flowers
	ModelsTown._pelita(b, 1.12, 0.0, 1.6, 1.3)
	ModelsTown._pelita(b, 1.88, 0.0, 1.6, 1.3)
	for x: float in [0.2, 0.44]:
		b.cyl(0.02, 0.024, 0.52, x, 0, 2.62, ModelsTown.WD, MB.WOOD, 6)
	b.cyl(0.016, 0.016, 0.3, 0.32, 0.5, 2.62, ModelsTown.WD, MB.WOOD, 6, Vector3(0, 0, PI * 0.5))
	b.cyl(0.1, 0.1, 0.03, 0.32, 0.26, 2.62, ModelsTown.BRASS, MB.GOLD, 12, Vector3(PI * 0.5, 0, 0))
	b.sph(0.03, 0.32, 0.34, 2.64, ModelsTown.BRASS.lightened(0.1), MB.GOLD, Vector3.ONE, 7, 5)
	for k in 6:
		ModelsTown._plant(b, "wildflower", 0.3 + k * 0.14, 0, 2.84, 0.8, 90 + k)

## The post of a gate or a memorial, banded with the diamonds of Iban weaving.
static func _carved(b: MB, x: float, z: float, h: float, r: float) -> void:
	b.cyl(r * 0.85, r, h, x, 0, z, Color(0.36, 0.22, 0.14), MB.WOOD, 8)
	for k in int(h / 0.16):
		b.cyl(r * 1.08, r * 1.08, 0.022, x, 0.1 + k * 0.16, z, [Color(0.8, 0.16, 0.12), Color(0.95, 0.92, 0.85), Color(0.12, 0.1, 0.1)][k % 3], MB.COL, 8)

static func iban(b: MB, lvl: int) -> void:
	b.quad(2.9, 2.9, 1.5, 0.008, 1.5, Color(0.36, 0.52, 0.28))
	b.box(0.44, 0.014, 2.2, 1.5, 0.006, 1.85, Color(0.52, 0.42, 0.3))
	# the huts over the graves, each with its jar
	var huts: Array = [[0.62, 1.3, 0.15], [2.36, 1.42, -0.2], [0.66, 2.25, 0.1]]
	if lvl >= 2:
		huts.append_array([[2.38, 2.3, -0.1], [1.05, 0.62, 0.25]])
	if lvl >= 3:
		huts.append_array([[1.98, 0.66, -0.25], [0.3, 1.78, 0.2]])
	for k in huts.size():
		var q: Array = huts[k]
		b.at(q[0], 0.0, q[1], q[2], 0.8)
		ModelsStage.grave(b, 4)
		b.at()
		if lvl >= 2 or k == 0:
			ModelsTown._pot(b, float(q[0]) + 0.26, 0.0, float(q[1]) + 0.2, 1.5 + 0.3 * (k % 2), [Color(0.3, 0.2, 0.14), Color(0.2, 0.3, 0.28), Color(0.44, 0.24, 0.14)][k % 3])
	# the forest stands close behind
	ModelsTown._tree(b, 0.36, 0, 0.36, 1.75, 0.55, 51, 0.31, 34, 5)
	ModelsTown._tree(b, 2.6, 0, 0.34, 1.5, 0.5, 52, 0.33, 30, 5)
	ModelsTown._tree(b, 1.5, 0, 0.16, 1.2, 0.4, 53, 0.29, 22, 4)
	for k in 5 + lvl:
		ModelsTown._plant(b, "pandan", 0.2 + 2.6 * Models._w_h(k, 91), 0, 0.2 + 0.5 * Models._w_h(k, 92), 0.45, 60 + k)
	ModelsTown._petals(b, 0.2, 0.9, 2.8, 2.8, 0.02, 10 + lvl * 4, Color(0.55, 0.4, 0.22), 4)   # fallen leaves
	_tuft(b, 5 + lvl * 2, 95)
	# a fence of poles, and the gate
	for q: Array in [[0.08, 0.08, 0.08, 2.92], [2.92, 0.08, 2.92, 2.92], [0.08, 2.92, 1.18, 2.92], [1.82, 2.92, 2.92, 2.92]]:
		ModelsTown._low_fence(b, q[0], q[1], q[2], q[3])
	if lvl == 1:
		for x: float in [1.2, 1.8]:
			b.cyl(0.03, 0.036, 0.5, x, 0, 2.92, Color(0.4, 0.26, 0.16), MB.WOOD, 7)
		return
	# --- level 2: carved gate posts and a bar hung with a woven cloth
	var gh := 0.7 if lvl == 2 else 0.92
	_carved(b, 1.18, 2.92, gh, 0.04)
	_carved(b, 1.82, 2.92, gh, 0.04)
	b.box(0.84, 0.045, 0.06, 1.5, gh - 0.08, 2.92, Color(0.36, 0.22, 0.14), MB.WOOD)
	b.box(0.36, 0.16, 0.008, 1.5, gh - 0.25, 2.92, Color(0.55, 0.14, 0.1), MB.SONGKET)
	if lvl == 2:
		return
	# --- level 3: a tall carved post for the remembered, a shelf for the offerings, lamps
	_carved(b, 1.5, 0.52, 1.15, 0.055)
	b.sph(0.07, 1.5, 1.2, 0.52, Color(0.95, 0.92, 0.85), MB.COL, Vector3(0.7, 1.0, 1.6), 8, 5)   # the carved head of the post
	b.box(0.34, 0.03, 0.2, 1.5, 0.3, 0.74, Color(0.46, 0.31, 0.19), MB.WOOD)
	for x: float in [1.36, 1.64]:
		b.cyl(0.014, 0.014, 0.3, x, 0, 0.74, Color(0.46, 0.31, 0.19), MB.WOOD, 5)
	ModelsTown._pot(b, 1.44, 0.33, 0.74, 0.8, Color(0.3, 0.2, 0.14))
	b.cyl(0.035, 0.025, 0.02, 1.58, 0.33, 0.74, Color(0.8, 0.7, 0.4), MB.COL, 7)
	ModelsTown._pelita(b, 1.12, 0.0, 1.7, 1.3)
	ModelsTown._pelita(b, 1.88, 0.0, 1.7, 1.3)
