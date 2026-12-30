class_name RoyalThings
extends RefCounted
## The things the court goes out with on a feast day (Outing): the litter with its rails and canopy (usungan), the seat on
## the elephant's back, the white umbrella of the ruler and the yellow one of the family, the steps to climb up by, the
## elephant keeper's short stick. The ruler alone sits under white, the family goes under yellow, and nobody else in the
## kampung carries either. (The birthday keeps the umbrella it always had: CourtFigs.umbrella.)

const WHITE := Color(0.96, 0.94, 0.88)
const WHITE_DEEP := Color(0.86, 0.83, 0.76)
const LACQUER := Color(0.5, 0.1, 0.09)
const VELVET := Color(0.09, 0.3, 0.26)

# The litter. y = 0 is the middle line of its two poles, +z the way it goes.
const POLE_X := 0.2                # each pole this far from the middle line
const BEAR_X := 0.262              # ... and the bearers' own middle, the pole on the shoulder that is nearer to it
const BEAR_Z := 0.56               # before and behind the middle
const FOOT := 0.225                # from the poles down to the feet it stands on
const FLOOR := 0.03                # the top of the cushion he sits on

static func pts(a: Array) -> PackedVector3Array:
	return PackedVector3Array(a)

static func white_umbrella() -> ArrayMesh:
	return CourtFigs.umbrella(WHITE, WHITE_DEEP, 0.3, 1.12, MB.SILK)

static func yellow_umbrella() -> ArrayMesh:
	return CourtFigs.umbrella(CourtFigs.YELLOW, CourtFigs.YELLOW_DEEP, 0.24, 0.86, MB.SILK)

## A turned post: a slim body with two rings, gilt at the head.
static func _post(b: MB, x: float, y: float, z: float, h: float, r: float, col: Color) -> void:
	var gold := Chars.GOLD
	b.lathe(PackedVector2Array([Vector2(r, 0), Vector2(r * 0.72, h * 0.12), Vector2(r * 1.05, h * 0.3), Vector2(r * 0.62, h * 0.55), Vector2(r * 0.9, h * 0.8), Vector2(r * 0.7, h)]), x, y, z, col, MB.WOOD, 8)
	b.sph(r * 1.15, x, y + h + r * 0.7, z, gold, MB.GOLD, Vector3(1, 1.15, 1), 8, 5)

## A low rail between two points, with little turned balusters under it.
static func _rail(b: MB, a: Vector3, c: Vector3, h: float, n: int, col: Color) -> void:
	b.tube(pts([a + Vector3(0, h, 0), c + Vector3(0, h, 0)]), 0.0095, col.lightened(0.1), MB.WOOD, 6)
	b.tube(pts([a + Vector3(0, h * 0.28, 0), c + Vector3(0, h * 0.28, 0)]), 0.006, Chars.GOLD, MB.GOLD, 5)
	for i in n:
		var p := a.lerp(c, (i + 0.5) / n)
		b.lathe(PackedVector2Array([Vector2(0.005, h * 0.28), Vector2(0.0085, h * 0.5), Vector2(0.0045, h * 0.72), Vector2(0.007, h)]), p.x, p.y, p.z, Chars.GOLD, MB.GOLD, 6)

## The litter: a railed bench between two long lacquered poles, a carved back, and over it, on four thin posts, a small
## canopy of yellow silk with a scalloped hem. Open on every side: the kampung sees who sits there. (The bier of a
## funeral is long, closed and undyed: nobody can take the one for the other.)
static func litter() -> ArrayMesh:
	var b := MB.new()
	b.grain = 1.6
	var gold := Chars.GOLD
	var wood := LACQUER
	for s: float in [-1.0, 1.0]:
		var x := s * POLE_X
		b.tube(pts([Vector3(x, 0, -0.78), Vector3(x, 0, 0.78)]), 0.0165, wood.lightened(0.05), MB.LACQUER, 9)
		for z: float in [-1.0, 1.0]:   # gilt ends like a bud
			b.lathe(PackedVector2Array([Vector2(0.0175, 0), Vector2(0.022, 0.014), Vector2(0.0125, 0.03), Vector2(0.02, 0.05), Vector2(0.002, 0.082)]), x, 0, z * 0.775, gold, MB.GOLD, 9, Vector3(PI * 0.5 * z, 0, 0))
			b.cyl(0.021, 0.021, 0.075, x, 0, z * BEAR_Z - 0.0375 * z, VELVET, MB.SILK, 9, Vector3(PI * 0.5 * z, 0, 0))   # padded where it lies on a shoulder
		b.box(0.022, 0.045, 0.52, s * 0.178, -0.052, 0, wood, MB.LACQUER)
		b.box(0.006, 0.026, 0.46, s * 0.1905, -0.043, 0, gold, MB.CARVE)
	for z: float in [-1.0, 1.0]:
		b.box(0.36, 0.045, 0.022, 0, -0.052, z * 0.25, wood, MB.LACQUER)
		b.box(0.3, 0.026, 0.006, 0, -0.043, z * 0.2625, gold, MB.CARVE)
		for s: float in [-1.0, 1.0]:   # its four feet
			b.lathe(PackedVector2Array([Vector2(0.012, 0), Vector2(0.021, 0.018), Vector2(0.013, 0.05), Vector2(0.019, 0.11), Vector2(0.016, FOOT - 0.045)]), s * 0.165, -FOOT, z * 0.235, wood, MB.LACQUER, 9)
			b.sph(0.016, s * 0.165, -FOOT + 0.014, z * 0.235, gold, MB.GOLD, Vector3(1.2, 0.8, 1.2), 8, 5)
	b.box(0.36, 0.014, 0.5, 0, -0.018, 0, wood.lightened(0.1), MB.WOOD)
	b.box(0.33, 0.004, 0.44, 0, -0.004, 0, Color(0.86, 0.72, 0.4), MB.PANDAN)
	# the cushion, dark, so that a ruler in yellow is seen to sit on it
	b.box(0.27, 0.032, 0.28, 0, -0.002, -0.03, VELVET, MB.SILK)
	b.box(0.276, 0.007, 0.286, 0, 0.01, -0.03, gold, MB.GOLD)
	for s: float in [-1.0, 1.0]:
		b.cyl(0.026, 0.026, 0.2, s * 0.142, 0.042, 0.07, VELVET.lightened(0.07), MB.SILK, 10, Vector3(-PI * 0.5, 0, 0))
		b.cyl(0.0275, 0.0275, 0.012, s * 0.142, 0.042, 0.068, gold, MB.GOLD, 10, Vector3(-PI * 0.5, 0, 0))
	# rails at the sides and, low, in front; a carved back behind him
	for s: float in [-1.0, 1.0]:
		_rail(b, Vector3(s * 0.172, 0, -0.235), Vector3(s * 0.172, 0, 0.235), 0.1, 7, wood)
	for s: float in [-1.0, 1.0]:   # (open in the middle, where he sits down and gets up)
		_rail(b, Vector3(s * 0.172, 0, 0.238), Vector3(s * 0.112, 0, 0.238), 0.075, 1, wood)
		_post(b, s * 0.112, -0.004, 0.238, 0.082, 0.0095, wood)
	var back := PackedVector2Array([Vector2(-0.165, 0), Vector2(0.165, 0), Vector2(0.172, 0.13), Vector2(0.1, 0.18), Vector2(0, 0.225), Vector2(-0.1, 0.18), Vector2(-0.172, 0.13)])
	var field := PackedVector2Array()
	for q in back:
		field.append(Vector2(q.x * 0.84, 0.014 + q.y * 0.84))
	b.extrude(back, 0.018, 0, -0.004, -0.24, gold, MB.GOLD)
	b.extrude(field, 0.025, 0, -0.004, -0.24, Color(0.62, 0.11, 0.12), MB.CARVE)
	# the canopy
	var top := 0.70   # (clear of the crest of the headcloth)
	for s: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			b.tube(pts([Vector3(s * 0.172, -0.01, z * 0.238), Vector3(s * 0.172, top + 0.012, z * 0.238)]), 0.0072, gold, MB.GOLD, 7)
			b.sph(0.0125, s * 0.172, 0.13, z * 0.238, wood, MB.LACQUER, Vector3(1, 1.4, 1), 8, 5)
	_canopy(b, top)
	return b.build()

## A small roof of yellow silk: four curved faces to a gilt bud, a hem in scallops, a tassel at each corner.
static func _canopy(b: MB, y0: float) -> void:
	var gold := Chars.GOLD
	var yel := CourtFigs.YELLOW
	var deep := CourtFigs.YELLOW_DEEP
	var hx := 0.225
	var hz := 0.29
	var prof := [[1.0, 0.0], [0.82, 0.016], [0.6, 0.036], [0.36, 0.066], [0.14, 0.098], [0.03, 0.11]]   # (how wide, how high): swept like a palace roof
	var ring := func(k: int, c: int) -> Vector3:
		var q: Array = prof[k]
		var sx: float = [1.0, 1.0, -1.0, -1.0][c % 4]
		var sz: float = [1.0, -1.0, -1.0, 1.0][c % 4]
		return Vector3(sx * hx * float(q[0]), y0 + float(q[1]) + (0.012 if k == 0 else 0.0), sz * hz * float(q[0]))
	for c in 4:
		var out: Vector3 = [Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT, Vector3.BACK][c]
		for k in prof.size() - 1:
			var quad := pts([ring.call(k, c), ring.call(k, c + 1), ring.call(k + 1, c + 1), ring.call(k + 1, c)])
			var nn := (quad[1] - quad[0]).cross(quad[3] - quad[0]).normalized()
			nn = nn if nn.y > 0.0 else -nn
			var silk := yel.lerp(deep, 0.85 if k == 0 or k == 4 else 0.12 * (k % 2))
			Models._w_poly(b, quad, silk, MB.SONGKET if k == 0 else MB.SILK, nn)
			if k < 3:
				Models._w_poly(b, quad, deep.darkened(0.2), MB.COL, -nn)
		# One continuous cord along each ridge and each scalloped edge.
		var ridge := PackedVector3Array()
		for k in prof.size():
			ridge.append(ring.call(k, c))
		b.tube(ridge, 0.0052, gold, MB.GOLD, 5)
		# the hem: scallops of silk with a gold edge
		var a: Vector3 = ring.call(0, c)
		var d: Vector3 = ring.call(0, c + 1)
		var n := 6 if c % 2 == 0 else 5
		b.tube(pts([a, d]), 0.006, gold, MB.GOLD, 5)
		var hem := PackedVector3Array()
		for i in n:
			var last := Vector3.ZERO
			for j in 5:
				var u := (i + j / 4.0) / n
				var p := a.lerp(d, u) + out * 0.003
				var low := p - Vector3(0, 0.03 + 0.026 * sin(PI * j / 4.0), 0)
				if j > 0:
					var pp := a.lerp(d, (i + (j - 1) / 4.0) / n) + out * 0.003
					var q := pts([pp, p, low, last])
					Models._w_poly(b, q, yel.lerp(deep, 0.35), MB.SILK, out)
					Models._w_poly(b, q, deep.darkened(0.15), MB.SILK, -out)
				if j > 0 or i == 0:
					hem.append(low)
				if j == 2:
					var mid := p + out * 0.001 - Vector3.UP * 0.027
					var side := (d - a).normalized() * 0.011
					var up := Vector3.UP * 0.016
					Models._w_poly(b, pts([mid + up, mid + side, mid - up, mid - side]), LACQUER, MB.SILK, out)
				last = low
		b.tube(hem, 0.0036, gold, MB.GOLD, 4)
		var first := b.solid.v.size()
		b.lathe(PackedVector2Array([Vector2(0.002, -0.084), Vector2(0.014, -0.079), Vector2(0.006, -0.035), Vector2(0.004, 0)]), a.x, a.y - 0.004, a.z, Color(0.76, 0.14, 0.14), MB.HAIR, 7)
		for v in range(first, b.solid.v.size()):
			b.solid.c[v].a = 1.0 - 0.2 * smoothstep(0.015, 0.08, a.y - b.solid.v[v].y)
		b.sph(0.0085, a.x, a.y - 0.004, a.z, gold, MB.GOLD, Vector3.ONE, 7, 5)
	b.lathe(PackedVector2Array([Vector2(0.016, 0.104), Vector2(0.021, 0.119), Vector2(0.01, 0.133), Vector2(0.015, 0.149), Vector2(0.002, 0.184)]), 0, y0, 0, gold, MB.GOLD, 9)

# The seat on the elephant. y = 0 is the top of its back, +z the way it goes.
const BENCH := 0.068                 # the top of the cushion

## A low bench on two padded bows that lie either side of the backbone, rails round it, and a carved back.
static func howdah(b: MB) -> void:
	var gold := Chars.GOLD
	var wood := LACQUER
	for z: float in [-0.135, 0.135]:   # the bows
		var q: Array = []
		for i in 13:
			var a := lerpf(-1.05, 1.05, i / 12.0)
			q.append(Vector3(sin(a) * 0.245, cos(a) * 0.29 - 0.275, z))
		b.tube(pts(q), 0.019, wood, MB.LACQUER, 8)
		for i in [0, 12]:
			var p: Vector3 = q[i]
			b.sph(0.024, p.x, p.y, p.z, gold, MB.GOLD, Vector3.ONE, 8, 6)
	for s: float in [-1.0, 1.0]:       # rolled mats under it, so that nothing rests on the bone
		b.cyl(0.036, 0.036, 0.4, s * 0.108, -0.028, 0.2, Color(0.72, 0.58, 0.34), MB.SACK, 10, Vector3(-PI * 0.5, 0, 0))
	b.box(0.35, 0.022, 0.42, 0, 0.012, 0, wood, MB.LACQUER)
	for s: float in [-1.0, 1.0]:
		b.box(0.006, 0.02, 0.4, s * 0.1765, 0.013, 0, gold, MB.CARVE)
	b.box(0.33, 0.02, 0.006, 0, 0.013, 0.2115, gold, MB.CARVE)
	b.box(0.33, 0.02, 0.006, 0, 0.013, -0.2115, gold, MB.CARVE)
	b.box(0.27, 0.034, 0.27, 0, 0.034, 0.02, VELVET, MB.SILK)
	b.box(0.276, 0.007, 0.276, 0, 0.047, 0.02, gold, MB.GOLD)
	for s: float in [-1.0, 1.0]:
		var open := s > 0.0   # (on its left, where the steps are set, one can get in)
		_rail(b, Vector3(s * 0.165, 0.034, -0.195), Vector3(s * 0.165, 0.034, -0.045 if open else 0.195), 0.095, 3 if open else 6, wood)
		_post(b, s * 0.165, 0.03, 0.198, 0.108, 0.012, wood)
		if open:
			_post(b, s * 0.165, 0.03, -0.04, 0.108, 0.011, wood)
	_rail(b, Vector3(-0.165, 0.034, 0.198), Vector3(0.165, 0.034, 0.198), 0.066, 5, wood)
	var back := PackedVector2Array([Vector2(-0.165, 0), Vector2(0.165, 0), Vector2(0.175, 0.13), Vector2(0.1, 0.18), Vector2(0, 0.22), Vector2(-0.1, 0.18), Vector2(-0.175, 0.13)])
	var field := PackedVector2Array()
	for q in back:
		field.append(Vector2(q.x * 0.84, 0.014 + q.y * 0.84))
	b.extrude(back, 0.018, 0, 0.03, -0.198, gold, MB.GOLD)
	b.extrude(field, 0.025, 0, 0.03, -0.198, Color(0.62, 0.11, 0.12), MB.CARVE)

## The steps by which the ruler climbs up to the seat while the elephant kneels: four broad treads, a rail of cane on
## one side. Climbed along +z; the foot is at the origin.
const STEPS := 4
const STEP_UP := 0.165
const STEP_ON := 0.085

## On somebody's shoulder it is folded flat, and hangs from it by one of its sides.
static func steps_carried() -> ArrayMesh:
	var b := MB.new()
	b.grain = 1.6
	var wood := Color(0.52, 0.3, 0.16)
	for k in 2:
		var y := 0.02 - 0.2 * k
		b.tube(pts([Vector3(-0.035, y, -0.36), Vector3(-0.035, y, 0.34)]), 0.0125, wood.darkened(0.12), MB.WOOD, 7)
		b.box(0.02, 0.022, 0.64, -0.06, y - 0.011, -0.01, wood, MB.WOOD)
	for k in STEPS:
		var z := -0.27 + 0.175 * k
		b.box(0.018, 0.18, STEP_ON, -0.042, -0.17, z, wood.lightened(0.1), MB.WOOD)
		b.box(0.004, 0.12, STEP_ON - 0.014, -0.0535, -0.14, z, Color(0.66, 0.14, 0.15), MB.SILK)
	return b.build()

static func steps() -> ArrayMesh:
	var b := MB.new()
	b.grain = 1.6
	var wood := Color(0.52, 0.3, 0.16)
	for k in STEPS:
		var y := STEP_UP * (k + 1)
		var z := STEP_ON * (k + 0.5)
		b.box(0.26, 0.018, STEP_ON + 0.012, 0, y - 0.018, z, wood.lightened(0.1), MB.WOOD)
		b.box(0.16, 0.004, STEP_ON - 0.004, 0, y, z, Color(0.66, 0.14, 0.15), MB.SILK)
		for s: float in [-1.0, 1.0]:
			b.box(0.022, y - 0.018, 0.022, s * 0.112, 0, z, wood, MB.WOOD)
	for s: float in [-1.0, 1.0]:
		b.tube(pts([Vector3(s * 0.112, 0.05, 0.0), Vector3(s * 0.112, STEP_UP * STEPS - 0.03, STEP_ON * STEPS)]), 0.011, wood.darkened(0.12), MB.WOOD, 7)
	return b.build()

## The keeper's stick (kusa): a short staff of cane with a small blunt hook, only shown to the elephant.
static func stick() -> ArrayMesh:
	var b := MB.new()
	b.grain = 2.0
	b.tube(pts([Vector3(0, -0.05, 0), Vector3(0, 0.24, 0)]), 0.0075, Color(0.72, 0.52, 0.28), MB.BAMBOO, 7)
	b.tube(pts([Vector3(0, 0.205, 0), Vector3(0, 0.222, 0.018), Vector3(0, 0.215, 0.036), Vector3(0, 0.2, 0.04)]), 0.0055, Chars.GOLD, MB.GOLD, 6)
	b.torus(0.0085, 0.0035, 0, 0.198, 0, Chars.GOLD, MB.GOLD, 8, 4)
	return b.build()
