class_name ModelsTavern
extends RefCounted
## The rice-wine tavern of the port: a small timber house with its jars on show, a counter in the open where the keeper pours, and
## low tables with stools out in front. Footprint 3 x 2, front toward +z. Three levels: attap, a better house with an awning and
## lanterns, and a brick-floored one with glazed jars and a still. Its sign is TavernSign (it has words on it).

const WD := Models.WD
const WM := Models.WM
const WL := Models.WL
const RED := Models.RED
const ROYAL := Models.ROYAL
const BAMBOO := Models.BAMBOO
const CLAY := Color(0.62, 0.33, 0.2)
const JARB := Color(0.42, 0.22, 0.12)
const CUPC := Color(0.66, 0.7, 0.34)

## Where the stools stand round a table (radians, 0 = toward the front), by level: most of them so that one sees who sits there.
const ROUND := [[-3.5, -2.3, -1.1], [-3.5, -2.3, -1.1], [-3.45, -2.35, -1.25, 0.6]]
const ROUND_R := 0.3

static func tables(lvl: int) -> Array[Vector2]:
	if lvl == 1:
		return [Vector2(0.56, 1.5), Vector2(1.62, 1.5)]
	return [Vector2(0.52, 1.5), Vector2(1.48, 1.52), Vector2(2.44, 1.56)]

static func build(b: MB, lvl: int) -> void:
	# people: the keeper stands in the open behind the counter at (2.4, 0.012, 0.62) facing +z, and goes round the tables by the
	# lane at z 1.02. Guests: see tables() and ROUND.
	var post: Color = [WD, Color(0.42, 0.25, 0.15), Color(0.5, 0.17, 0.12)][lvl - 1]
	var trim: Color = [WL, Color(0.95, 0.82, 0.5), Color(0.95, 0.72, 0.3)][lvl - 1]
	ModelsTown._pad(b, 0.05, 0.08, 2.95, 1.95, 0.022, [Color(0.62, 0.48, 0.33), Color(0.68, 0.53, 0.37), Color(0.74, 0.44, 0.32)][lvl - 1], MB.BRICK if lvl == 3 else MB.EARTH)
	# --- the house: a plank floor on a kerb, wall behind and at the side, open to the yard
	var hb := 0.9 + 0.04 * lvl
	b.box(1.92, 0.05, 0.78, 1.04, 0.01, 0.5, EARTHC if lvl == 1 else Color(0.8, 0.5, 0.36), MB.EARTH if lvl == 1 else MB.BRICK)
	for x: float in [0.12, 1.04, 1.96]:
		b.cyl(0.024, 0.028, hb, x, 0.05, 0.15, post, MB.WOOD, 5)
		Models._h_col(b, x, 0.05, 0.86, hb, post, 0.024, trim)
	for z: float in [0.15, 0.86]:
		b.box(1.92, 0.045, 0.045, 1.04, 0.03 + hb, z, post, MB.WOOD)
	var wall := MB.WEAVE if lvl == 1 else MB.WOOD
	var wc: Color = [BAMBOO, Color(0.62, 0.42, 0.26), Color(0.56, 0.3, 0.2)][lvl - 1]
	b.box(1.84, hb - 0.05, 0.025, 1.04, 0.05, 0.15, wc, wall)
	b.box(0.025, hb - 0.1, 0.68, 0.12, 0.05, 0.5, wc, wall)
	b.box(0.025, 0.42, 0.62, 1.96, 0.05, 0.5, wc, wall)
	Models._h_roof(b, 2.16, 0.4 + 0.03 * lvl, 1.02, 1.04, 0.05 + hb, 0.5, Models._th(1), false, 0.1, ModelsTown._ro(trim, lvl))
	# jars on their shelf along the back wall, and the big ones along the front, one beside the other
	b.box(1.7, 0.028, 0.2, 1.04, 0.46, 0.27, WM, MB.WOOD)
	for k in 7:
		ModelsBorneo._tajau(b, 0.3 + k * 0.245, 0.488, 0.27, 0.72, [JARB, Color(0.52, 0.31, 0.13), Color(0.31, 0.34, 0.2)][k % 3], [1, 2, 3][k % 3])
	var big := [JARB, Color(0.33, 0.2, 0.13), Color(0.5, 0.29, 0.13), Color(0.3, 0.35, 0.22)]
	for k in 4 + lvl:
		var x := lerpf(0.32, 1.76, k / (3.0 + lvl))
		var fine := lvl == 3 and k % 2 == 1
		ModelsBorneo._tajau(b, x, 0.06, 0.74, 1.12, Color(0.93, 0.94, 0.95) if fine else big[k % 4], 1, lvl >= 2 and k % 2 == 0)
	# --- the counter in the open, with what is wanted on it
	b.box(1.0, 0.27, 0.2, 2.4, 0.012, 0.88, wc if lvl > 1 else WM, MB.WOOD)
	for k in 5:
		b.box(0.025, 0.27, 0.012, 1.96 + k * 0.22, 0.012, 0.985, post, MB.WOOD)
	b.box(1.08, 0.03, 0.27, 2.4, 0.28, 0.88, WL if lvl < 3 else Color(0.66, 0.36, 0.2), MB.WOOD)
	if lvl >= 2:
		b.box(1.09, 0.03, 0.012, 2.4, 0.25, 1.02, trim, MB.GOLD if lvl == 3 else MB.LIMEWASH)
	ModelsBorneo._tajau(b, 2.02, 0.31, 0.86, 0.6, JARB, 0)
	ModelsBorneo._tajau(b, 2.8, 0.31, 0.84, 0.66, Color(0.31, 0.34, 0.2), 1)
	for k in 4 + lvl:   # bamboo cups in a row
		_cup(b, 2.2 + k * 0.065, 0.31, 0.92 + 0.03 * (k % 2))
	b.cyl(0.05, 0.035, 0.03, 2.62, 0.31, 0.96, CLAY, MB.CLAY, 8)   # a bowl of peanuts
	b.cyl(0.04, 0.04, 0.012, 2.62, 0.336, 0.96, Color(0.86, 0.64, 0.38), MB.COL, 7)
	# behind the keeper: a rack of jars; at the third level the copper still for arak, on its stove
	b.box(0.86, 0.025, 0.2, 2.46, 0.16, 0.24, BAMBOO.darkened(0.12), MB.BAMBOO)
	for s: float in [-0.38, 0.38]:
		b.box(0.03, 0.18, 0.18, 2.46 + s, 0.0, 0.24, post, MB.WOOD)
	for k in (4 if lvl < 3 else 2):
		ModelsBorneo._tajau(b, 2.16 + k * 0.2, 0.185, 0.24, 0.8, big[(k + 1) % 4], [2, 3, 1, 2][k])
	if lvl == 3:
		b.cyl(0.1, 0.12, 0.2, 2.7, 0.012, 0.3, CLAY, MB.BRICK, 9)
		Models._h_card(b, 0.1, 0.09, 2.7, 0.03, 0.425, Color(1.0, 0.46, 0.12), MB.FIRE, 1.0, 0.0)
		b.smoke(2.66, 0.2, 0.38, Smoke.STEAM, 0.7, 0.8)
		b.lathe(PackedVector2Array([Vector2(0.07, 0), Vector2(0.115, 0.06), Vector2(0.1, 0.13), Vector2(0.05, 0.18), Vector2(0.03, 0.27), Vector2(0.0, 0.28)]), 2.7, 0.21, 0.3, Color(0.8, 0.46, 0.24), MB.GOLD, 10)
		b.tube(PackedVector3Array([Vector3(2.7, 0.46, 0.3), Vector3(2.8, 0.45, 0.33), Vector3(2.88, 0.3, 0.38), Vector3(2.88, 0.2, 0.4)]), 0.016, Color(0.8, 0.46, 0.24), MB.GOLD, 5, 0.01)
		ModelsBorneo._tajau(b, 2.88, 0.012, 0.42, 0.55, JARB, 0)
	# --- lamps under the eave, the awning, lanterns over the yard
	for k in 1 + lvl:
		var x := lerpf(0.36, 1.72, k / float(lvl))
		if lvl == 1:
			ModelsTown._oil(b, x, 0.05 + hb, 0.92, 1.2)
		else:
			Models._h_lantern(b, x, 0.05 + hb, 0.94, 0.95)
	if lvl >= 2:
		ModelsTown._sail(b, 0.06, 2.02, 0.92, 1.2, 0.02 + hb, 0.84, 9, RED if lvl == 2 else Color(0.62, 0.13, 0.14), Color(0.98, 0.88, 0.64), 0.02)
	var poles: Array[Vector2] = [Vector2(0.09, 1.88), Vector2(2.93, 1.14)]
	if lvl == 1:
		ModelsTown._lamp(b, 1.1, 1.86, 0.5)
		ModelsTown._lamp(b, 2.84, 1.3, 0.5)
	else:
		for p in poles:
			b.cyl(0.016, 0.022, 1.04, p.x, 0, p.y, post, MB.WOOD, 5)
			b.box(0.05, 0.03, 0.05, p.x, 1.03, p.y, ROYAL, MB.GOLD)
		var a := Vector3(0.09, 1.02, 1.88)
		var c := Vector3(2.93, 1.02, 1.14)
		Models._w_rope(b, a, c, 0.12)
		for k in 2 + lvl:
			var t := (k + 0.5) / (2.0 + lvl)
			var p := a.lerp(c, t)
			Models._h_lantern(b, p.x, p.y - 0.12 * 4.0 * t * (1.0 - t), p.z, 0.8, Color(1.0, 0.27, 0.15) if k % 2 == 0 else Color(1.0, 0.62, 0.2))
	# --- tables and stools
	var l := tables(lvl)
	for k in l.size():
		var t := l[k]
		if lvl == 1:   # a round of timber on a stump
			b.cyl(0.07, 0.09, 0.15, t.x, 0.012, t.y, WD, MB.WOOD, 7)
		else:
			for q in 3:
				var a := TAU * q / 3.0 + 0.4
				b.box(0.025, 0.16, 0.025, t.x + sin(a) * 0.09, 0.012, t.y + cos(a) * 0.09, post, MB.WOOD)
		b.cyl(0.155, 0.15, 0.024, t.x, 0.16, t.y, WL if lvl < 3 else Color(0.66, 0.36, 0.2), MB.WOOD, 12)
		ModelsBorneo._tajau(b, t.x + 0.02, 0.184, t.y - 0.02, 0.4, big[k % 4], 0)
		for a: float in ROUND[lvl - 1]:
			_cup(b, t.x + sin(a + 0.35) * 0.11, 0.184, t.y + cos(a + 0.35) * 0.11)
			ModelsTown._stool(b, t.x + sin(a) * ROUND_R, t.y + cos(a) * ROUND_R, 0.13, [WM, RED, Color(0.2, 0.42, 0.42)][(k + int(a * 3.0 + 12.0)) % 3] if lvl > 1 else WM)
		b.cyl(0.035, 0.024, 0.016, t.x - 0.03, 0.184, t.y + 0.085, CLAY.lightened(0.15), MB.CLAY, 7)
		ModelsTown._pelita(b, t.x + 0.075, 0.184, t.y + 0.03, 0.9)
	Props.tempayan(b, 0.2, 0.012, 1.08, Color(0.24, 0.4, 0.5) if lvl == 3 else Color(0.5, 0.29, 0.18))

const EARTHC := Models.EARTH

static func _cup(b: MB, x: float, y: float, z: float) -> void:
	b.cyl(0.018, 0.017, 0.042, x, y, z, CUPC, MB.BAMBOO, 6)
	b.cyl(0.014, 0.014, 0.002, x, y + 0.041, z, Color(0.97, 0.94, 0.84), MB.COL, 6)
