class_name ModelsBoats
extends RefCounted
## The longboat of the Borneo rivers (BoatTrips), and what goes with the lighters at the Harbour (Lighters): the broad
## boat, its oars, and the bales, jars, chests and goods it carries. Each mesh
## is built in code once and shared. All boats point along +z; the water lies at y 0 of a boat afloat.

const DUG := Color(0.4, 0.27, 0.17)       # a trunk hollowed out, darkened by oil and water
const PALE := Color(0.66, 0.49, 0.3)      # the plank sewn on along each side
const CANE := Color(0.8, 0.64, 0.38)
const MAT := Color(0.84, 0.73, 0.46)
const ROPE := Color(0.72, 0.58, 0.36)

static var _meshes := {}

# ---------- the longboat ----------

const LONG := 3.0            # from end to end
const LONG_W := 0.265         # half as wide as this in the middle
## Where they sit, two and two: [z of the thwart], from the bow: two pairs before the passengers, one behind them.
const PAIRS := [1.0, 0.64, -0.6]
const PAIR_X := 0.148
const PAIR_Z := 0.035         # ...the one on the left so much before the thwart, the one on the right behind it
const PADDLER_Y := -0.062
const KEEL_FRACTION := 0.8   # broad under the thwarts, where the paddlers sit two abreast

static func _long_at(t: float) -> Array:   # t 0 (stern) .. 1 (bow): [half width, keel, rail, floor]
	var e := absf(t * 2.0 - 1.0)
	var lift := 0.24 if t > 0.5 else 0.19
	return [LONG_W * pow(maxf(0.0, 1.0 - pow(e, 5.6)), 0.62) + 0.016, -0.075 + 0.17 * pow(e, 11.0), 0.095 + lift * pow(e, 4.6), -0.035 + 0.23 * pow(e, 5.0)]

## Footing at a thwart. The forward pair tuck their feet in where the floor rises and narrows.
## Sent once when the paddler takes a seat, in the same frame as the animation.
static func footing(z: float) -> Vector3:
	var heel := _long_at((z + 0.06) / LONG + 0.5)
	var toes := _long_at((z + 0.12) / LONG + 0.5)
	return Vector3(maxf(0.018, 0.262 - float(toes[0])), float(heel[3]) - PADDLER_Y, -atan((toes[3] - heel[3]) / 0.06))

## A long low dugout, its two ends drawn up; one plank sewn along each side with rattan. Plain oiled wood.
static func longboat() -> ArrayMesh:
	if _meshes.has("longboat"):
		return _meshes["longboat"]
	var b := MB.new()
	var st := []
	var port := PackedVector3Array()
	var starboard := PackedVector3Array()
	for k in 21:
		var t := k / 20.0
		var a := _long_at(t)
		var z := (t - 0.5) * LONG
		st.append([z, a[0], a[1], a[2], a[3]])
		port.append(Vector3(a[0] * KEEL_FRACTION, a[1], z))
		starboard.append(Vector3(-a[0] * KEEL_FRACTION, a[1], z))
	Models._hull(b, st, [[0.5, DUG.darkened(0.25)], [0.72, DUG], [0.76, ROPE.darkened(0.3)], [1.0, PALE]], PALE.lightened(0.1), DUG.lightened(0.06), 0.011, KEEL_FRACTION)
	# The upturned ends show the underside as the boat rocks.
	Models._w_skin(b, [port, starboard], [DUG.darkened(0.28)], MB.WOOD, Vector3.UP * 40.0, Vector3.UP * 40.0)
	# the two ends: a blunt block left standing on the trunk, bound with rattan
	for s: float in [-1.0, 1.0]:
		var top: float = _long_at(1.0 if s > 0.0 else 0.0)[2]
		var z := s * LONG * 0.5
		b.tube(PackedVector3Array([Vector3(0, 0.06, z - s * 0.03), Vector3(0, top - 0.02, z), Vector3(0, top + 0.055, z + s * 0.035)]), 0.022, DUG.lightened(0.04), MB.WOOD, 7, 0.017)
		for k in 3:
			b.torus(0.024, 0.006, 0, top - 0.045 + k * 0.013, z + s * 0.002, ROPE, MB.ROPE, 8, 3)
	# the lashings of the plank
	for s: float in [-1.0, 1.0]:
		for k in 11:
			var t := 0.14 + 0.72 * k / 10.0
			var a := _long_at(t)
			var y: float = lerpf(a[1], a[2], 0.74)
			var x: float = s * a[0] * lerpf(KEEL_FRACTION, 1.0, pow(0.74, 0.55))
			b.box(0.008, 0.034, 0.012, x + s * 0.003, y - 0.017, (t - 0.5) * LONG, ROPE.lightened(0.08), MB.ROPE, Vector3(0, 0, -s * 0.2))
	# the thwarts of the paddlers, the mat of the passengers, the steersman's boards
	for z: float in PAIRS:
		var w: float = _long_at(z / LONG + 0.5)[0]
		b.box(w * 1.9, 0.016, 0.085, 0, 0.052, z - 0.012, PALE.darkened(0.06), MB.WOOD)
	b.box(0.45, 0.01, 0.84, 0, -0.033, 0.01, MAT, MB.PANDAN)
	for z: float in [-0.4, 0.42]:
		b.box(0.456, 0.015, 0.026, 0, -0.035, z, MAT.darkened(0.3), MB.PANDAN)
	b.box(0.34, 0.014, 0.26, 0, -0.012, -1.0, PALE, MB.WOOD)
	# what lies about: a coil of rattan in the bow, a covered basket behind the steersman, a lantern on a cane
	b.torus(0.05, 0.011, 0, 0.03, 1.22, ROPE, MB.ROPE, 9, 4)
	b.torus(0.044, 0.01, 0.004, 0.047, 1.22, ROPE.lightened(0.08), MB.ROPE, 9, 4)
	Models._w_bar(b, Vector3(0.0, 0.05, 1.3), Vector3(0.0, 0.42, 1.34), 0.008, CANE, 5, -1.0, MB.BAMBOO)
	Models._w_bar(b, Vector3(0.0, 0.42, 1.34), Vector3(0.0, 0.42, 1.42), 0.006, CANE, 4, -1.0, MB.BAMBOO)
	Models._w_lantern(b, 0.0, 0.42, 1.42, 0.03, Color(1.0, 0.72, 0.3))
	b.lathe(PackedVector2Array([Vector2(0.045, 0), Vector2(0.06, 0.03), Vector2(0.055, 0.07), Vector2(0.0, 0.1)]), 0, 0.03, -1.24, CANE, MB.WEAVE, 9)
	_meshes["longboat"] = b.build()
	return _meshes["longboat"]

# ---------- the lighter ----------

const LIGHTER := 2.06
const LIGHTER_W := 0.41
const FLOOR := 0.045        # (above the water even with a load)
const THOLES := [0.72, 0.3]        # where the two pairs of rowers sit
const ROW_X := 0.2

static func _broad_at(t: float) -> Array:
	var e := absf(t * 2.0 - 1.0)
	return [LIGHTER_W * pow(maxf(0.0, 1.0 - pow(e, 4.0)), 0.5) * (1.0 if t < 0.5 else 1.0 - 0.1 * (t - 0.5) * 2.0) + 0.03, -0.1 + 0.16 * pow(e, 3.6), 0.185 + 0.11 * pow(e, 3.0), FLOOR + 0.09 * pow(e, 5.0)]

## A broad open boat of planks, blunt at both ends: benches forward, the hold aft of them, boards for the steersman.
## v 0 or 1: the colour of its upper strake.
static func lighter(v := 0) -> ArrayMesh:
	var key := "lighter%d" % (v % 2)
	if _meshes.has(key):
		return _meshes[key]
	var b := MB.new()
	var hull := Color(0.47, 0.33, 0.21) if v % 2 == 0 else Color(0.42, 0.29, 0.2)
	var strake: Color = [Color(0.62, 0.27, 0.18), Color(0.26, 0.44, 0.42)][v % 2]
	var rail := Color(0.72, 0.56, 0.36)
	var st := []
	for k in 17:
		var t := k / 16.0
		var a := _broad_at(t)
		st.append([(t - 0.5) * LIGHTER, a[0], a[1], a[2], a[3]])
	Models._hull(b, st, [[0.4, hull.darkened(0.35)], [0.6, hull.darkened(0.08)], [0.62, hull.darkened(0.35)], [0.8, hull.lightened(0.05)], [1.0, strake]], rail, hull.lightened(0.12), 0.018)
	for s: float in [-1.0, 1.0]:   # stem and stern post
		var top: float = _broad_at(1.0)[2]
		b.tube(PackedVector3Array([Vector3(0, 0.0, s * (LIGHTER * 0.5 - 0.03)), Vector3(0, top + 0.05, s * (LIGHTER * 0.5 + 0.02))]), 0.026, hull.darkened(0.2), MB.WOOD, 7, 0.022)
	# ribs in the hold, benches, the tholes with their loops of rope
	for z: float in [-0.62, -0.38, -0.12, 0.1]:
		var w: float = _broad_at(z / LIGHTER + 0.5)[0]
		for s: float in [-1.0, 1.0]:
			b.box(0.022, 0.17, 0.03, s * (w - 0.045), FLOOR, z, hull.darkened(0.15), MB.WOOD, Vector3(0, 0, -s * 0.1))
	for z: float in THOLES:
		var w: float = _broad_at(z / LIGHTER + 0.5)[0]
		b.box(w * 1.9, 0.02, 0.1, 0, 0.092, z + 0.006, rail.darkened(0.1), MB.WOOD)
		for s: float in [-1.0, 1.0]:
			var tz := z - AnimsBoats.THOLE.z
			var tx := s * (ROW_X - AnimsBoats.THOLE.x)
			b.cyl(0.009, 0.011, 0.07, tx, 0.175, tz + 0.024, rail.darkened(0.25), MB.WOOD, 6)
			b.cyl(0.009, 0.011, 0.07, tx, 0.175, tz - 0.024, rail.darkened(0.25), MB.WOOD, 6)
			b.torus(0.02, 0.005, tx, 0.212, tz, ROPE, MB.ROPE, 8, 3)
	# the hold: a floor of split bamboo; aft the steersman's boards; fenders of rope along the sides
	b.box(0.62, 0.012, 0.72, 0, FLOOR, -0.32, CANE.darkened(0.12), MB.BAMBOO)
	b.box(0.5, 0.018, 0.22, 0, FLOOR + 0.012, -0.8, rail, MB.WOOD)
	for s: float in [-1.0, 1.0]:
		for z: float in [-0.5, 0.05]:
			var w: float = _broad_at(z / LIGHTER + 0.5)[0]
			b.sph(0.034, s * (w + 0.02), 0.1, z, ROPE.darkened(0.15), MB.ROPE, Vector3(0.75, 1.5, 0.75), 7, 5)
			Models._w_bar(b, Vector3(s * (w + 0.018), 0.14, z), Vector3(s * w, 0.2, z), 0.005, ROPE, 4, -1.0, MB.ROPE)
	b.torus(0.06, 0.013, 0.16, FLOOR + 0.04, 0.96, ROPE, MB.ROPE, 9, 4)
	# a lantern on a cane at the stern
	Models._w_bar(b, Vector3(0.2, 0.2, -0.96), Vector3(0.2, 0.62, -1.0), 0.009, CANE, 5, -1.0, MB.BAMBOO)
	Models._w_bar(b, Vector3(0.2, 0.62, -1.0), Vector3(0.2, 0.62, -1.09), 0.006, CANE, 4, -1.0, MB.BAMBOO)
	Models._w_lantern(b, 0.2, 0.62, -1.09, 0.034, Color(1.0, 0.72, 0.3))
	_meshes[key] = b.build()
	return _meshes[key]

## An oar with its thole at the origin: the blade along +x, the handle along -x, the flat of the blade facing z.
static func oar() -> ArrayMesh:
	if _meshes.has("oar"):
		return _meshes["oar"]
	var b := MB.new()
	var wood := Color(0.74, 0.55, 0.33)
	b.tube(PackedVector3Array([Vector3(-AnimsBoats.INBOARD, 0, 0), Vector3(-0.12, 0, 0)]), 0.0115, wood.lightened(0.05), MB.WOOD, 7, 0.0125)
	b.tube(PackedVector3Array([Vector3(-0.12, 0, 0), Vector3(AnimsBoats.OUTBOARD - 0.16, 0, 0)]), 0.0135, wood, MB.WOOD, 7, 0.011)
	b.torus(0.0135, 0.005, 0, 0, 0, ROPE, MB.LEATHER, 7, 3, Vector3(0, 0, PI * 0.5))
	# A broad, round-ended blade, with the spine of the shaft running into it.
	var end := AnimsBoats.OUTBOARD
	b.extrude(PackedVector2Array([Vector2(-0.2, -0.009), Vector2(-0.144, -0.027), Vector2(-0.034, -0.036),
		Vector2(-0.008, -0.027), Vector2(0, 0), Vector2(-0.008, 0.027), Vector2(-0.034, 0.036),
		Vector2(-0.144, 0.027), Vector2(-0.2, 0.009)]), 0.013, end, 0, 0, wood.lightened(0.1), MB.WOOD)
	b.tube(PackedVector3Array([Vector3(end - 0.17, 0, 0), Vector3(end - 0.056, 0, 0)]), 0.011, wood, MB.WOOD, 6, 0.006)
	_meshes["oar"] = b.build()
	return _meshes["oar"]

## The bamboo raft of the market evenings (MarketRaft): ten long poles lashed side by side, their thin ends bent up at the
## nose, three cross poles, and amidships a floor of split bamboo a hand above the water for the goods. The origin is at
## the water's face, the nose toward +z.
const RAFT := 2.5
const RAFT_DECK := 0.1          # the floor amidships
const RAFT_TOP := 0.045         # the top of the poles
## A single tapered culm with raised joints. Bend the rings together with the pole so none can
## slip below the rising bow. A pale cut lip surrounds the darker hollow at either end.
static func _culm(b: MB, k: int, x: float, ln: float, col: Color) -> void:
	var first := b.solid.v.size()
	var profile := PackedVector2Array([Vector2(0.042, -ln)])
	for q in 6:
		var z := -ln + 0.18 + 0.33 * q + 0.05 * (k % 3)
		var r := lerpf(0.042, 0.03, (z + ln) / (2.0 * ln))
		profile.append(Vector2(r, z - 0.009))
		profile.append(Vector2(r + 0.003, z))
		profile.append(Vector2(r, z + 0.01))
	profile.append(Vector2(0.031, ln - 0.14))
	profile.append(Vector2(0.03, ln))
	b.lathe(profile, x, 0, 0, col, MB.BAMBOO, 8, Vector3(PI * 0.5, 0, 0), 0.08, false)
	for side: float in [-1.0, 1.0]:
		var radius := 0.03 if side > 0 else 0.042
		var at := Vector3(x, 0, ln * side)
		var along := Vector3(0, 0, side)
		Models._w_disc(b, at + along * 0.001, along, radius, CANE.lightened(0.22), MB.COL, 8)
		Models._w_disc(b, at + along * 0.002, along, radius * 0.7, col.darkened(0.7), MB.COL, 8)
	for i in range(first, b.solid.v.size()):
		var p := b.solid.v[i]
		var bend := clampf((p.z - 0.48) / (ln - 0.48), 0.0, 1.0)
		b.solid.v[i] += Vector3(-x * 0.05, 0.12, 0) * bend * bend
		if b.solid.uv2[i].x == MB.BAMBOO:
			var norm := b.solid.n[i]
			norm.z -= (0.24 * norm.y - 0.1 * x * norm.x) * bend / (ln - 0.48)
			b.solid.n[i] = norm.normalized()
			if (i - first) / 9 % 3 == 2 and absf(p.z) < ln - 0.15:
				b.solid.c[i] = b.solid.c[i].darkened(0.28)

static func bamboo_raft() -> ArrayMesh:
	if _meshes.has("bamboo_raft"):
		return _meshes["bamboo_raft"]
	var b := MB.new()
	var green := Color(0.62, 0.63, 0.32)
	for k in 10:
		var x := (k - 4.5) * 0.082
		var ln := RAFT * 0.5 - 0.05 * ((k * 7) % 4)
		var col := green.lerp(CANE, 0.25 + 0.2 * ((k * 3) % 4)).darkened(0.05 * (k % 2))
		_culm(b, k, x, ln, col)
	for z: float in [-0.92, -0.16, 0.66]:
		b.tube(PackedVector3Array([Vector3(-0.44, 0.052, z), Vector3(0.44, 0.052, z)]), 0.02, CANE.darkened(0.12), MB.BAMBOO, 7)
		# Crossed rattan ties over the transverse poles and down between the culms.
		for k in 10:
			var x := (k - 4.5) * 0.082
			for side: float in [-1.0, 1.0]:
				var dx := side * 0.039
				b.tube(PackedVector3Array([Vector3(x - dx, 0.003, z - 0.038), Vector3(x - dx, 0.056, z - 0.026),
					Vector3(x, 0.075, z), Vector3(x + dx, 0.056, z + 0.026), Vector3(x + dx, 0.003, z + 0.038)]),
					0.0055, ROPE.darkened(0.29 + side * 0.07), MB.ROPE, 4, -1.0, 0.16, false)
	for s: float in [-1.0, 1.0]:   # the floor for the goods, on two bearers
		b.tube(PackedVector3Array([Vector3(s * 0.24, 0.066, -0.62), Vector3(s * 0.24, 0.066, 0.24)]), 0.022, CANE.darkened(0.2), MB.BAMBOO, 6)
	for k in 9:
		b.box(0.66, 0.012, 0.088, 0, RAFT_DECK - 0.012, -0.57 + 0.095 * k, CANE.darkened(0.04 + 0.05 * (k % 3)), MB.BAMBOO)
	# A coil on the raised bow, its loose end running back to the binding.
	var rope := PackedVector3Array()
	for k in 28:
		var a := k * TAU / 10.0
		var r := 0.028 + 0.00165 * k
		rope.append(Vector3(-0.23 + r * cos(a), 0.077 + r * sin(a) * 0.2, 0.86 + r * sin(a)))
	rope.append(Vector3(-0.215, 0.067, 0.73))
	rope.append(Vector3(-0.19, 0.076, 0.655))
	b.tube(rope, 0.009, ROPE, MB.ROPE, 5)
	# a lantern on a cane at the stern: they come down in the evening
	Models._w_bar(b, Vector3(0.33, 0.03, -1.02), Vector3(0.33, 0.62, -1.05), 0.01, CANE, 5, -1.0, MB.BAMBOO)
	Models._w_bar(b, Vector3(0.33, 0.62, -1.05), Vector3(0.33, 0.62, -1.15), 0.007, CANE, 4, -1.0, MB.BAMBOO)
	Models._w_lantern(b, 0.33, 0.62, -1.15, 0.036, Color(1.0, 0.72, 0.3))
	_meshes["bamboo_raft"] = b.build()
	return _meshes["bamboo_raft"]

# ---------- what is carried ----------

## A piece of freight standing on its foot, about 0.2 wide: "bale" (0 to 3: whose cloth), "ming" (jars of porcelain in
## straw), "chest", "basket" (food for the ship), or a good of the kampung as people carry it.
## (`arms`: as it lies in the arms of somebody, for the slot "both" of a figure.)
static func piece(id: String, arms := false) -> ArrayMesh:
	var key := "piece:" + id + ("*" if arms else "")
	if _meshes.has(key):
		return _meshes[key]
	var b := MB.new()
	var foot := Vector3(0, -0.05, 0.03) if arms else Vector3.ZERO
	b.at(foot.x, foot.y, foot.z)
	var kind := id.get_slice(":", 0)
	var v := int(id.get_slice(":", 1)) if id.contains(":") else 0
	match kind:
		"bale":
			var col: Color = [Color(0.72, 0.24, 0.2), Color(0.22, 0.4, 0.6), Color(0.84, 0.6, 0.24), Color(0.2, 0.48, 0.43)][v % 4]
			b.box(0.23, 0.15, 0.18, 0, 0, 0, MAT.darkened(0.1), MB.SACK)
			b.box(0.236, 0.05, 0.186, 0, 0.055, 0, col, MB.COTTON)
			for x: float in [-0.07, 0.07]:
				b.box(0.016, 0.158, 0.188, x, -0.002, 0, ROPE.darkened(0.1), MB.ROPE)
			b.box(0.24, 0.158, 0.014, 0, -0.002, 0, ROPE.darkened(0.1), MB.ROPE)
		"ming":   # two jars standing in a crate, straw between them
			b.box(0.23, 0.07, 0.15, 0, 0, 0, Color(0.62, 0.46, 0.29), MB.WOOD)
			b.box(0.2, 0.02, 0.12, 0, 0.066, 0, Color(0.85, 0.72, 0.4), MB.THATCH)
			for x: float in [-0.054, 0.054]:
				Models._w_ming(b, x, 0.02, 0, 0.56)
		"chest":
			Models._w_chest(b, 0, 0, 0, 0.17, Color(0.46, 0.2, 0.13))
		"jar":   # a stout brown storage jar, a cloth tied over its mouth
			b.lathe(PackedVector2Array([Vector2(0.05, 0), Vector2(0.088, 0.06), Vector2(0.1, 0.12), Vector2(0.074, 0.178), Vector2(0.05, 0.19), Vector2(0.056, 0.205)]), 0, 0, 0, [Color(0.4, 0.24, 0.14), Color(0.33, 0.3, 0.2)][v % 2], MB.GLAZE, 13)
			b.lathe(PackedVector2Array([Vector2(0.066, 0.186), Vector2(0.06, 0.212), Vector2(0.0, 0.222)]), 0, 0, 0, Color(0.88, 0.82, 0.68), MB.COTTON, 11)
			b.torus(0.06, 0.006, 0, 0.196, 0, ROPE.darkened(0.15), MB.ROPE, 11, 4)
			b.torus(0.1, 0.005, 0, 0.124, 0, Color(0.5, 0.32, 0.18), MB.GLAZE, 13, 3)
		"basket":   # fruit, greens and a gourd for the ship
			b.lathe(PackedVector2Array([Vector2(0.07, 0), Vector2(0.1, 0.05), Vector2(0.098, 0.1)]), 0, 0, 0, CANE, MB.WEAVE, 11)
			b.torus(0.098, 0.008, 0, 0.1, 0, CANE.darkened(0.25), MB.ROPE, 11, 4)
			for k in 6:
				var a := TAU * k / 6.0
				var p := Vector3(cos(a) * 0.056, 0.116 + 0.007 * (k % 2), sin(a) * 0.056)
				var scale_: Vector3 = [Vector3(0.87, 1.17, 0.9), Vector3(0.93, 1, 0.85), Vector3(1, 0.86, 1)][k % 3]
				b.sph(0.031, p.x, p.y, p.z, [Color(0.94, 0.66, 0.18), Color(0.46, 0.62, 0.22), Color(0.86, 0.36, 0.2)][k % 3], MB.PEEL, scale_, 7, 5)
				var top := p + Vector3.UP * (0.03 * scale_.y)
				var tip := top + Vector3(0.037 * sin(a), 0.009, -0.037 * cos(a))
				var edge := Vector3(0.009 * cos(a), 0, 0.009 * sin(a))
				Models._w_poly(b, PackedVector3Array([top, top.lerp(tip, 0.45) + edge, tip, top.lerp(tip, 0.45) - edge]), Color(0.24, 0.47, 0.13), MB.COL, Vector3.UP)
			b.lathe(PackedVector2Array([Vector2(0.017, 0.106), Vector2(0.038, 0.129), Vector2(0.032, 0.149), Vector2(0.015, 0.167), Vector2(0.009, 0.179)]), 0, 0, 0, Color(0.63, 0.74, 0.34), MB.PEEL, 8)
		_:
			var lean := Props.lean
			Props.lean = 2
			Cargo._core(b, Transform3D(Basis().scaled(Vector3.ONE * 1.35), foot), Cargo.look(kind, "gudang"), 1)
			Props.lean = lean
	_meshes[key] = ModelsMoving._built(b)
	return _meshes[key]

## How high such a piece stands (another one on top of it stands there).
static func high(id: String) -> float:
	return clampf(piece(id).get_aabb().end.y, 0.06, 0.3)

## The name under which somebody holds such a piece in both arms (Chars.set_item, slot "both").
static func held(id: String) -> String:
	var name := "lh:" + id
	if not Anim.ITEMS.has(name):
		Anim.register_item(name, piece.bind(id, true), "both")
	return name
