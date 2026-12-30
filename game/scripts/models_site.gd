class_name ModelsSite
extends RefCounted
## What is to be seen of a building before it stands: pegged-out ground, a bamboo frame that grows, materials in a pile; and the
## bamboo scaffold against a building that is being raised. See Works.

const BAMBOO := Color(0.80, 0.70, 0.38)
const GREEN := Color(0.62, 0.66, 0.34)
const CORD := Color(0.93, 0.86, 0.68)
const TIMBER := Color(0.62, 0.43, 0.26)
const EARTH := Color(0.55, 0.40, 0.26)

# places without a roof: low posts and rails only
const OPEN := ["sawah", "ladang", "kebun", "kandang", "kubur", "kubur_cina", "kubur_india", "kubur_kadazan", "kubur_iban", "gelanggang", "perigi", "lombong", "jeti", "pangkalan", "padang", "sepak_raga", "sasar", "tepian"]

static var _cache := {}

static func _kept(key: String, make: Callable) -> ArrayMesh:
	if not _cache.has(key):
		if _cache.size() > 120:
			_cache.clear()
		_cache[key] = make.call()
	return _cache[key]

## Fields have nothing to put a scaffold against.
static func scaffolds(id: String) -> bool:
	return not (id in ["sawah", "ladang", "kebun", "kandang", "kubur", "kubur_cina", "kubur_india", "kubur_kadazan", "kubur_iban", "gelanggang"])

static func _pole(b: MB, p: Vector3, q: Vector3, r := 0.022, col := BAMBOO) -> void:
	b.tube(PackedVector3Array([p, q]), r, col, MB.COL, 6, r * 0.85, 0.15)
	var n := int((q - p).length() / 0.26)
	for k in range(1, n + 1):   # the joints of the cane
		var c := p.lerp(q, (k - 0.4) / n)
		var d := (q - p).normalized() * 0.008
		b.tube(PackedVector3Array([c - d, c + d]), r * 1.18, col.darkened(0.22), MB.COL, 6)

static func _tie(b: MB, at: Vector3) -> void:
	b.sph(0.034, at.x, at.y, at.z, CORD, MB.ROPE, Vector3(1, 0.8, 1), 6, 4)

## Bare trodden earth with pegs and a cord round it.
static func ground(plan: Vector2) -> ArrayMesh:
	return _kept("g%s" % plan, func() -> ArrayMesh:
		var b := MB.new()
		var w := plan.x
		var d := plan.y
		var rng := RandomNumberGenerator.new()
		rng.seed = int(w * 7 + d)
		var nx := int(ceil(w / 0.42))
		var nz := int(ceil(d / 0.42))
		for k in nx * nz:   # trodden patches that run into one another; grass is left at the rim
			var r := rng.randf_range(0.27, 0.36)
			var x := clampf(((k * 7 % (nx * nz)) % nx + rng.randf_range(0.2, 0.8)) / nx * w, r * 0.98, w - r * 0.98)
			var z := clampf(((k * 7 % (nx * nz)) / nx + rng.randf_range(0.2, 0.8)) / nz * d, r * 0.98, d - r * 0.98)
			b.cyl(r * 0.92, r, 0.010 + 0.0012 * (k % 9), x, 0.0, z, EARTH.lerp(EARTH.darkened(0.22), rng.randf()), MB.EARTH, 11, Vector3(0, rng.randf() * TAU, 0), 0.05)
		for k in int(w * d * 5.0):   # chips and clods
			b.box(0.055, 0.014, 0.024, rng.randf_range(0.2, w - 0.2), 0.018, rng.randf_range(0.2, d - 0.2), (Color(0.9, 0.74, 0.48) if k % 2 == 0 else EARTH.darkened(0.3)), MB.COL, Vector3(0, rng.randf() * TAU, 0))
		var c := [Vector3(0.07, 0, 0.07), Vector3(w - 0.07, 0, 0.07), Vector3(w - 0.07, 0, d - 0.07), Vector3(0.07, 0, d - 0.07)]
		for k in 4:
			var p: Vector3 = c[k]
			var q: Vector3 = c[(k + 1) % 4]
			b.cyl(0.018, 0.024, 0.24, p.x, 0, p.z, TIMBER.lightened(0.18), MB.WOOD, 6)
			b.tube(PackedVector3Array([p + Vector3(0, 0.17, 0), (p + q) * 0.5 + Vector3(0, 0.145, 0), q + Vector3(0, 0.17, 0)]), 0.009, CORD, MB.ROPE, 4)
		return b.build())

## The frame: a few posts to begin with, more with every load, and rails, rafters and lattice while it is being built.
static func frame(plan: Vector2, id: String, share: float, stage: int) -> ArrayMesh:
	var low := id in OPEN
	var step := (0 if share < 0.01 else (1 if share < 0.99 else 2)) + stage
	return _kept("f%s%s%d" % [plan, low, step], func() -> ArrayMesh:
		var b := MB.new()
		var w := plan.x
		var d := plan.y
		var m := 0.2 if minf(w, d) > 1.0 else 0.16
		var h := 0.42 if low else (0.95 if minf(w, d) > 1.0 else 1.15)
		var nx := maxi(1, int(round((w - 2.0 * m) / 0.95)))
		var nz := maxi(1, int(round((d - 2.0 * m) / 0.95)))
		var at := func(i: int, k: int, y: float) -> Vector3:
			return Vector3(m + (w - 2.0 * m) * i / nx, y, m + (d - 2.0 * m) * k / nz)
		for i in nx + 1:
			for k in nz + 1:
				if i > 0 and i < nx and k > 0 and k < nz:
					continue
				# the back wall first, the sides with the first load, the front with the last
				var first := 0 if k == 0 and (i == 0 or i == nx) else (1 if k == 0 or i == 0 else 2)
				if step >= first:
					var tall := h * (1.0 if step > 0 or low else 0.62)
					_pole(b, at.call(i, k, 0.0), at.call(i, k, tall), 0.026, BAMBOO if (i + k) % 2 == 0 else GREEN)
		if step >= 1:   # a rail along the back
			_pole(b, at.call(0, 0, h * 0.55) + Vector3(-0.08, 0, 0), at.call(nx, 0, h * 0.55) + Vector3(0.08, 0, 0), 0.018)
			_tie(b, at.call(0, 0, h * 0.55))
			_tie(b, at.call(nx, 0, h * 0.55))
		if step >= 3:   # the ring beam
			for e: Array in [[0, 0, nx, 0], [nx, 0, nx, nz], [nx, nz, 0, nz], [0, nz, 0, 0]]:
				var p: Vector3 = at.call(e[0], e[1], h)
				var q: Vector3 = at.call(e[2], e[3], h)
				var o := (q - p).normalized() * 0.09
				_pole(b, p - o, q + o, 0.021)
				_tie(b, p)
		if step >= 4 and not low:   # rafters and ridge
			var rise := minf(d, 2.6) * 0.34
			for i in nx + 1:
				var top := Vector3(m + (w - 2.0 * m) * i / nx, h + rise, d * 0.5)
				_pole(b, at.call(i, 0, h) + Vector3(0, -0.05, -0.1), top, 0.018)
				_pole(b, at.call(i, nz, h) + Vector3(0, -0.05, 0.1), top, 0.018)
			_pole(b, Vector3(m - 0.12, h + rise, d * 0.5), Vector3(w - m + 0.12, h + rise, d * 0.5), 0.022)
		if step >= 5:   # wattle between the posts
			for e: Array in [[0, 0, nx, 0], [0, nz, 0, 0]]:
				var p: Vector3 = at.call(e[0], e[1], 0.0)
				var q: Vector3 = at.call(e[2], e[3], 0.0)
				var c := (p + q) * 0.5
				b.box(p.distance_to(q), h * 0.5, 0.02, c.x, 0.06, c.z, Color(0.83, 0.7, 0.46), MB.WEAVE, Vector3(0, atan2(-(q - p).z, (q - p).x), 0))
		return b.build())

## A bamboo fence round the whole plot of a building that is being raised: posts, two rails and a brace in every other
## bay, with a way in on the side of the door (side 0 = -z, 1 = +x, 2 = +z, 3 = -x; from..to along that side).
static func fence(w: float, d: float, side: int, from: float, to: float) -> ArrayMesh:
	return _kept("f%.1f %.1f %d %.2f %.2f" % [w, d, side, from, to], func() -> ArrayMesh:
		var b := MB.new()
		var e := 0.035
		var c := [Vector3(e, 0, e), Vector3(w - e, 0, e), Vector3(w - e, 0, d - e), Vector3(e, 0, d - e)]
		for k in 4:
			var p: Vector3 = c[k]
			var q: Vector3 = c[(k + 1) % 4]
			var ln := p.distance_to(q)
			if k != side or to - from < 0.1:
				_run(b, p, q, k)
				continue
			if from > 0.3:
				_run(b, p, p.lerp(q, from / ln), k)
			if to < ln - 0.3:
				_run(b, p.lerp(q, to / ln), q, k)
		return b.build())

static func _run(b: MB, p: Vector3, q: Vector3, k: int) -> void:
	var n := maxi(1, int(ceil(p.distance_to(q) / 0.42)))
	var up := Vector3(0, 1, 0)
	for i in n + 1:
		var at := p.lerp(q, float(i) / n)
		_pole(b, at, at + up * (0.43 + 0.03 * ((i + k) % 2)), 0.022, BAMBOO if (i + k) % 3 else GREEN)
		if i == 0 or i == n:
			_tie(b, at + up * 0.33)
	var o := (q - p).normalized() * 0.05
	_pole(b, p - o + up * 0.33, q + o + up * 0.33, 0.016)
	_pole(b, p - o + up * 0.16, q + o + up * 0.16, 0.016)
	for i in n:
		if (i + k) % 2 == 0:
			_pole(b, p.lerp(q, float(i) / n) + up * 0.06, p.lerp(q, float(i + 1) / n) + up * 0.38, 0.012, GREEN)

## Two lifts of bamboo with a ladder, standing against a wall (at z = 0; the open side is +z).
static func scaffold(top: float, share: float, stage: int) -> ArrayMesh:
	var step := mini(3, int(share * 2.0) + stage)
	return _kept("s%.1f%d" % [top, step], func() -> ArrayMesh:
		var b := MB.new()
		var w := 0.34
		var y1 := top * 0.5
		for x: float in [-w, w]:
			_pole(b, Vector3(x, 0, 0.0), Vector3(x, top + 0.12, -0.02), 0.022, BAMBOO)
			_pole(b, Vector3(x, 0, 0.24), Vector3(x, (top + 0.05) if step >= 1 else y1 + 0.1, 0.2), 0.022, GREEN)
		var ys: Array[float] = [y1]
		if step >= 1:
			ys.append(top)
		for y in ys:
			for z: float in [0.0, 0.22]:
				_pole(b, Vector3(-w - 0.08, y, z), Vector3(w + 0.08, y, z), 0.017)
			for x: float in [-w, w]:
				_tie(b, Vector3(x, y, 0.0))
				_tie(b, Vector3(x, y, 0.22))
			for k in 3:   # split cane to stand on
				b.box(w * 2.0 + 0.1, 0.014, 0.055, 0, y + 0.018, 0.045 + k * 0.066, BAMBOO.lightened(0.08 * k), MB.BAMBOO)
		_pole(b, Vector3(-w, 0.05, 0.23), Vector3(w, y1, 0.23), 0.014, GREEN)
		if step >= 2:
			_pole(b, Vector3(w, y1, 0.22), Vector3(-w, top, 0.21), 0.014, GREEN)
		return b.build())

## What has been carried here: logs in a pile, sacks of rice, baskets of the rest.
static func stack(goods: Array) -> ArrayMesh:
	return _kept("m" + ",".join(PackedStringArray(goods)), func() -> ArrayMesh:
		var b := MB.new()
		var logs := goods.count("kayu") * 3
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		var row := 4
		var y := 0.045
		var left := logs
		while left > 0:
			var n := mini(row, left)
			for k in n:
				var z := (k - (n - 1) * 0.5) * 0.094
				var ln := 0.52 + rng.randf() * 0.1
				var col := Color(0.80, 0.58, 0.36).darkened(rng.randf() * 0.16)
				var start := Vector3(-ln * 0.5 + rng.randf_range(-0.03, 0.03), y, z)
				Models._w_log(b, start, start + Vector3.RIGHT * ln, 0.047, col, Models.WL, true)
			left -= n
			row = maxi(1, row - 1)
			y += 0.078
		var beams := goods.count("tarah") * 3   # hewn timber: pale and square, laid crosswise on the logs or on two bearers
		if beams > 0 and logs == 0:
			for z: float in [-0.12, 0.12]:
				b.box(0.07, 0.05, 0.07, -0.2, 0.0, z, Color(0.5, 0.36, 0.22), MB.WOOD)
				b.box(0.07, 0.05, 0.07, 0.2, 0.0, z, Color(0.5, 0.36, 0.22), MB.WOOD)
			y = 0.05
		y -= 0.03 if logs > 0 else 0.0
		var tier := 0
		while beams > 0:
			var n := mini(3, beams)
			for q in n:
				var c := Color(0.9, 0.74, 0.5).darkened(rng.randf() * 0.1)
				var off := (q - (n - 1) * 0.5) * 0.11
				if tier % 2 == 0:
					b.box(0.56 + rng.randf() * 0.06, 0.062, 0.085, 0.0, y, off, c, MB.WOOD)
				else:
					b.box(0.085, 0.062, 0.34, off * 1.6, y, 0.0, c, MB.WOOD)
			beams -= n
			tier += 1
			y += 0.064
		var k := 0
		for r: String in goods:
			if r == "kayu" or r == "tarah":
				continue
			var x := -0.18 + (k % 3) * 0.18
			var z := (0.3 if logs > 0 else 0.0) + (k / 3) * 0.14
			if r == "padi":
				Props.sack(b, x, 0, z)
				Props.sack(b, x + 0.05, 0.1, z - 0.03, Color(0.84, 0.76, 0.56))
			else:
				Props.basket(b, x, 0, z, {"rempah": Color(0.72, 0.2, 0.12), "timah": Color(0.74, 0.77, 0.82), "emas": Color(0.98, 0.8, 0.25)}.get(r, Color(0.85, 0.75, 0.5)))
			k += 1
		return b.build())
