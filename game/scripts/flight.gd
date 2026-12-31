class_name Flight
extends RefCounted
## Flight meshes face +Z in units of half wingspan. All parts share one surface.
## UV2.x is the distance from the hinge, UV2.y its fraction of the half span.
enum Species { EGRET, HORNBILL, KITE, BUTTERFLY, DOVE, MUNIA, KINGFISHER, BAT, SWALLOW, HERON }
# The small birds of the village and the water (SmallLife), in flight: back, head, flight feathers, bill, how long the bill, how long the tail
const LOOKS := {
	Species.DOVE: ["9c8676", "b9aaa6", "5b4c44", "6a5a55", 0.07, 0.62],
	Species.MUNIA: ["94502a", "f0e8da", "6a3a1c", "9fb4c8", 0.06, 0.4],
	Species.KINGFISHER: ["2f8fd0", "277bcc", "1f6fb4", "d8382c", 0.3, 0.3],
	Species.SWALLOW: ["1c2a66", "192157", "141c44", "1a1a1a", 0.05, 0.8],
}

static func _point(b: MB, p: Vector3, n: Vector3, c: Color, wing: bool) -> void:
	var f := b.solid
	f.v.append(p)
	f.n.append(n.normalized())
	f.c.append(c)
	f.uv.append(Vector2.ZERO)
	f.uv2.append(Vector2(absf(p.x), absf(p.x)) if wing else Vector2.ZERO)

## A cambered, round-ended feather.
static func _fan(b: MB, root: Vector3, end: Vector3, width: float, c: Color, tip: Color, wing := true) -> void:
	var d := end - root
	var side := Vector3(d.z, 0, -d.x).normalized()
	var f := b.solid
	var j := f.v.size()
	_point(b, root + d * 0.55 + Vector3.UP * width * 0.14, Vector3.UP, c, wing)
	for i in 12:
		var a := i * TAU / 12.0
		var t := 0.5 - 0.5 * cos(a)
		var u := sin(a) * (0.58 + 0.78 * t)
		var p := root + d * t + side * width * u
		var shade := c.lerp(tip, smoothstep(0.38, 0.92, t)).darkened(0.12 * absf(u))
		_point(b, p, Vector3.UP + side * u * 0.32, shade, wing)
	for i in 12:
		b._face(f, j, j + i + 1, j + (i + 1) % 12 + 1)

static func _wing(b: MB, s: float, cover: Color, flight: Color, species: int) -> void:
	var horn := species == Species.HORNBILL
	var swallow := species == Species.SWALLOW
	var f := b.solid
	# Span, leading and trailing edge, lift at each station.
	var profile := [Vector4(0.04, 0.145, -0.19, 0.048), Vector4(0.28, 0.17, -0.235, 0.085),
		Vector4(0.52, 0.218, -0.235, 0.098), Vector4(0.69, 0.187, -0.20, 0.083),
		Vector4(0.82, 0.109, -0.127, 0.054), Vector4(0.91, 0.036, -0.052, 0.035)]
	for i in profile.size():
		var row: Vector4 = profile[i]
		if swallow:
			# Narrow, swept wings tapering to a point beyond the wrist.
			var sweep := smoothstep(0.28, 1.0, row.x)
			row.y -= 0.25 * sweep
			row.z = lerpf(row.z, -0.24, sweep)
		var j := f.v.size()
		for k in 5:
			var t := k / 4.0
			var z := lerpf(row.y, row.z, t)
			var p := Vector3(s * row.x, row.w + 0.046 * sin(t * PI), z)
			var c := cover.lerp(flight, smoothstep(0.43, 0.92, t + row.x * 0.23))
			if horn and k == 4:
				c = Props._g("eee9dc")
			_point(b, p, Vector3(s * (row.x - 0.4) * 0.35, 1, 0.43 * cos(t * PI)), c, true)
			if i > 0 and k > 0:
				var q := j + k
				b._face(f, q - 6, q - 1, q)
				b._face(f, q - 6, q, q - 5)
	# Fan out the primaries from the wrist, overlapping the rear of the wing.
	for k in 8:
		var t := k / 7.0
		var root := Vector3(s * (0.66 - 0.38 * t), 0.096, 0.123 - 0.182 * t)
		var end := Vector3(s * (1.0 - 0.59 * t * t), 0.036 - t * 0.052, 0.038 - 0.36 * sin(t * 1.87))
		if swallow:
			root.z -= 0.1 * (1.0 - t)
			end = Vector3(s * (1.0 - 0.6 * t), 0.036 - 0.052 * t, -0.26 - 0.035 * sin(t * PI))
		_fan(b, root, end, 0.042 + 0.032 * t if swallow else 0.060 + 0.027 * t, flight, Props._g("fff9ea") if horn else flight.darkened(0.14))

## The white tail of a rhinoceros hornbill has one dark bar across all the feathers.
static func _banded_tail(b: MB, t: float, white: Color, ink: Color) -> void:
	var f := b.solid
	for row: Vector2 in [Vector2(0.15, 0.025), Vector2(0.44, 0.043), Vector2(0.46, 0.045), Vector2(0.565, 0.046), Vector2(0.58, 0.046), Vector2(0.68, 0.041), Vector2(0.71, 0.018)]:
		var a := f.v.size()
		var col := ink if row.x >= 0.46 and row.x < 0.58 else white
		var u := (row.x - 0.15) / 0.56
		var p := Vector3(t * lerpf(0.024, 0.156, u), 0.018 * u - 0.03 * t * t, -row.x + 0.047 * t * t * u)
		for side: float in [-1.0, 1.0]:
			_point(b, p + Vector3.RIGHT * row.y * side, Vector3(t * 0.2, 1, 0), col.darkened(0.08 * absf(t)), false)
		if row.x > 0.15:
			b._face(f, a - 2, a - 1, a)
			b._face(f, a, a - 1, a + 1)

## A bat's membrane stretches from the thumb at the wrist to the long fingers and back foot.
## UV.x tells the wing shader how much of the outer sail to draw in on the upstroke.
static func _membrane(b: MB, s: float) -> void:
	var wrist := Vector3(0.46, 0.105, 0.255)
	var tips := [Vector3(0.055, 0.025, 0.14), Vector3(1.0, 0.002, 0.04), Vector3(0.74, -0.025, -0.19),
		Vector3(0.49, -0.05, -0.31), Vector3(0.24, -0.055, -0.33), Vector3(0.045, -0.05, -0.255), Vector3(0.055, 0.025, 0.14)]
	var f := b.solid
	var bone := Props._g("392535")
	var skin := Props._g("965950")
	for panel in tips.size() - 1:
		var a: Vector3 = tips[panel]
		var c: Vector3 = tips[panel + 1]
		var start := f.v.size()
		_point(b, Vector3(wrist.x * s, wrist.y, wrist.z), Vector3.UP, bone, true)
		for k in 5:
			var u := k / 4.0
			var arch := sin(PI * u)
			var edge := a.lerp(c, u)
			if panel == 0:
				edge.z += 0.12 * arch
			elif panel < 5:
				edge = edge.lerp(wrist, 0.15 * arch)
			for v: float in [0.52, 1.0]:
				var p := wrist.lerp(edge, v)
				p.y += 0.036 * arch * sin(v * PI)
				p.x *= s
				var col := bone.lerp(skin, arch * (0.98 - 0.38 * v))
				_point(b, p, Vector3(0.26 * s * cos(PI * u), 1, 0.18 - v * 0.32), col, true)
				f.uv[-1] = Vector2(smoothstep(0.46, 1.0, absf(p.x)), 0)
			if k > 0:
				var j := f.v.size() - 2
				b._face(f, start, j - 2, j)
				b._face(f, j - 2, j - 1, j)
				b._face(f, j, j - 1, j + 1)

static func _bat(b: MB) -> void:
	var fur := Props._g("543538")
	var dark := Props._g("271e2b")
	b.sph(0.099, 0, 0, -0.025, fur, MB.COL, Vector3(0.9, 0.88, 2.4), 9, 5)
	b.sph(0.09, 0, 0.025, 0.16, fur, MB.COL, Vector3(1, 0.95, 1.08), 8, 5)
	b.sph(0.045, 0, 0, 0.23, dark, MB.COL, Vector3(1, 0.75, 0.8), 6, 4)
	for s: float in [-1.0, 1.0]:
		b.tube(PackedVector3Array([Vector3(s * 0.044, 0.061, 0.14), Vector3(s * 0.095, 0.169, 0.144)]), 0.043, fur, MB.COL, 6, 0.005)
		b.sph(0.011, s * 0.058, 0.042, 0.23, dark, MB.COL, Vector3.ONE, 5, 3)
		_membrane(b, s)

static func _bird(b: MB, species: int) -> void:
	var horn := species == Species.HORNBILL
	var heron := species == Species.HERON
	var wader := heron or species == Species.EGRET
	var white := Props._g("faf7ed")
	var ink := Props._g("23222b")
	var back := white if wader else (ink if horn else Props._g("b55d32"))
	var head := ink if horn else white
	var flight := Props._g("d9e2e5") if wader else (Props._g("343540") if horn else Props._g("502f24"))
	var gold := Props._g("f5ad30")
	if heron:
		back = Color(0.63, 0.67, 0.74)
		flight = Color(0.35, 0.4, 0.49)
		head = Color(0.93, 0.93, 0.92)
		gold = Color(0.93, 0.74, 0.25)
	var look: Array = LOOKS.get(species, [])
	if not look.is_empty():
		back = Props._g(look[0])
		head = Props._g(look[1])
		flight = Props._g(look[2])
		gold = Props._g(look[3])
	b.sph(0.118, 0, 0, -0.01, back, MB.COL, Vector3(1, 0.93, 2.32), 12, 7)
	# Match the throat and crown to the perched birds.
	var skull := Vector3(0, 0.081, 0.36 if wader else 0.30)
	var king := species == Species.KINGFISHER
	var swallow := species == Species.SWALLOW
	var bib := Props._g("e17a2c") if king else (white if swallow else head)
	b.sph(0.098, 0, -0.018 if king or swallow else 0.005, 0.178, bib, MB.COL, Vector3(0.88, 1.02, 1.4), 10, 6)
	if king or swallow:
		b.sph(0.046, 0, 0.02, 0.315, white if king else Props._g("b84d2c"), MB.COL, Vector3(1.15, 1.0, 1.24), 4, 4)
	if wader:
		b.tube(PackedVector3Array([Vector3(0, 0, 0.23), Vector3(0, 0.076, 0.195), Vector3(0, 0.085, 0.26), skull]), 0.060, white, MB.COL, 8, 0.037)
	b.sph(0.082 if horn or king else 0.069, 0, skull.y, skull.z, head, MB.COL, Vector3(0.94, 1, 1.16), 10, 6)
	if heron:
		b.tube(PackedVector3Array([skull + Vector3(0, 0.048, 0.04), skull + Vector3(0, 0.07, -0.015), skull + Vector3(0, 0.02, -0.19)]), 0.026, ink, MB.COL, 5, 0.003)
	var bill := skull + Vector3(0, -0.01, 0.055)
	if horn:
		b.tube(PackedVector3Array([bill, bill + Vector3(0, 0.01, 0.11), bill + Vector3(0, -0.01, 0.20), bill + Vector3(0, -0.068, 0.265)]), 0.062, gold, MB.COL, 9, 0.007)
		b.tube(PackedVector3Array([bill + Vector3(0, 0.065, 0), bill + Vector3(0, 0.076, 0.088), bill + Vector3(0, 0.116, 0.142)]), 0.041, Props._g("ed5722"), MB.COL, 8, 0.018)
	else:
		var reach := 0.225 if wader else (0.086 if look.is_empty() else float(look[4]))
		b.tube(PackedVector3Array([bill, bill + Vector3(0, 0, reach * 0.65), bill + Vector3(0, -0.033, reach)]), 0.022 if wader else 0.032, gold, MB.COL, 7, 0.003)
	for s: float in [-1.0, 1.0]:
		var x := s * (0.071 if horn or king else 0.059)
		if king:
			b.sph(0.028, s * 0.071, 0.055, 0.256, white, MB.COL, Vector3(0.55, 0.87, 1.42), 4, 4)
		if look.is_empty():
			b.sph(0.017, x, skull.y + 0.012, skull.z + 0.026, gold, MB.COL, Vector3.ONE, 7, 4)
		b.sph(0.012, x + s * 0.009, skull.y + 0.012, skull.z + 0.028, Props._g("18141a"), MB.COL, Vector3.ONE, 6, 4)
		if wader:
			b.tube(PackedVector3Array([Vector3(s * 0.044, -0.065, -0.13), Vector3(s * 0.039, -0.095, -0.36), Vector3(s * 0.04, -0.1, -0.62)]), 0.012, ink, MB.COL, 5, 0.006)
		_wing(b, s, back, flight, species)
	for i in 7:
		var t := (i - 3) / 3.0
		if horn:
			_banded_tail(b, t, white, ink)
			continue
		if swallow:
			var end := Vector3(0.195 * t, -0.016 * t * t, -lerpf(0.39, float(look[5]), pow(absf(t), 4.0)))
			_fan(b, Vector3(t * 0.03, 0, -0.12), end, 0.042, back, flight, false)
			continue
		var length := 0.39 if wader else (0.55 if look.is_empty() else float(look[5]))
		var end := Vector3(t * (0.085 if wader else 0.146), 0.015 - t * t * 0.027, -length + 0.047 * t * t)
		_fan(b, Vector3(t * 0.026, 0, -0.12), end, 0.052, back, flight, false)

## A scalloped border and a row of small windows. The light panels take the
## instance colour of each butterfly, so all five colours share a single mesh.
static func _butterfly_wing(b: MB, side: float, front: bool, ink: Color) -> void:
	const N := 16
	var root := Vector3(0, 0.028, -0.1) if front else Vector3.ZERO
	var d := Vector3(0.96, 0, 0.64) if front else Vector3(0.69, 0, -0.55)
	d.x *= side
	var across := Vector3(d.z, 0, -d.x).normalized() * side * (0.35 if front else 0.32)
	var center := root + d * 0.5
	var f := b.solid
	var j := f.v.size()
	_point(b, center + Vector3.UP * 0.046, Vector3.UP, Color.WHITE, true)
	for i in N:
		var a := TAU * i / N
		var ray := d * (-0.5 * cos(a)) + across * sin(a) * (0.95 - 0.32 * cos(a))
		var n := Vector3.UP + ray * 0.55
		var panel := Color.WHITE if i % 2 else Color(0.7, 0.58, 0.46)
		_point(b, center + ray * 0.68 + Vector3.UP * 0.028, n, panel, true)
		_point(b, center + ray * 0.8 + Vector3.UP * 0.018, n, ink, true)
		_point(b, center + ray * (0.94 if i % 2 else 1.0), n, ink, true)
	for i in N:
		var a := j + 1 + i * 3
		var c := j + 1 + ((i + 1) % N) * 3
		b._face(f, j, a, c)
		b._face(f, a, a + 1, c)
		b._face(f, c, a + 1, c + 1)
		b._face(f, a + 1, a + 2, c + 1)
		if i >= 4 and i < 12 and i % 2 == 0:
			var dot := f.v.size()
			_point(b, (f.v[a + 2] + f.v[c + 1] + f.v[c + 2]) / 3.0, Vector3.UP, Color.WHITE, true)
			b._face(f, a + 2, c + 2, dot)
			b._face(f, c + 2, c + 1, dot)
			b._face(f, c + 1, a + 2, dot)
		else:
			b._face(f, a + 2, c + 2, c + 1)

static func mesh(species: int, span: float, mat: Material) -> ArrayMesh:
	var b := MB.new()
	if species == Species.BUTTERFLY:
		var ink := Props._g("382b30")
		b.sph(0.053, 0, 0, 0, ink, MB.COL, Vector3(1, 1, 6), 4, 5)
		for s: float in [-1.0, 1.0]:
			b.tube(PackedVector3Array([Vector3(0, 0, 0.24), Vector3(s * 0.125, 0.08, 0.47)]), 0.009, ink, MB.COL, 3, 0.006, 0.2, false)
			_butterfly_wing(b, s, false, ink)
			_butterfly_wing(b, s, true, ink)
	elif species == Species.BAT:
		_bat(b)
	else:
		_bird(b, species)
	for i in b.solid.v.size():
		b.solid.v[i] *= span
		b.solid.uv2[i].x *= span
	var result := b.build()
	result.surface_set_material(0, mat)
	return result
