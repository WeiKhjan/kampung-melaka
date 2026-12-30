class_name Flight
extends RefCounted
## Flight meshes face +Z in units of half wingspan. All parts share one surface.
## UV2.x is the distance from the hinge, UV2.y its fraction of the half span.
enum Species { EGRET, HORNBILL, KITE, BUTTERFLY, DOVE, MUNIA, KINGFISHER, BAT, SWALLOW }
# The small birds of the village and the water (SmallLife), in the kite's shape: back, head, flight feathers, bill, how long the bill, how long the tail
const LOOKS := {
	Species.DOVE: ["9c8676", "b9aaa6", "5b4c44", "6a5a55", 0.07, 0.62],
	Species.MUNIA: ["94502a", "f0e8da", "6a3a1c", "9fb4c8", 0.06, 0.4],
	Species.KINGFISHER: ["2f8fd0", "c9682c", "1f6fb4", "d8382c", 0.3, 0.3],
	Species.BAT: ["3a2c2c", "3a2c2c", "2a2024", "3a2c2c", 0.03, 0.12],
	Species.SWALLOW: ["1c2a66", "8a3b24", "141c44", "1a1a1a", 0.05, 0.8],
}

static func _point(b: MB, p: Vector3, n: Vector3, c: Color, wing: bool) -> void:
	var f := b.solid
	f.v.append(p)
	f.n.append(n.normalized())
	f.c.append(c)
	f.uv.append(Vector2.ZERO)
	f.uv2.append(Vector2(absf(p.x), absf(p.x)) if wing else Vector2.ZERO)

## A cambered, round-ended feather. Also used for the two lobes of a butterfly wing.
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

static func _wing(b: MB, s: float, cover: Color, flight: Color, horn: bool) -> void:
	var f := b.solid
	# Span, leading and trailing edge, lift at each station.
	var profile := [Vector4(0.04, 0.145, -0.19, 0.048), Vector4(0.28, 0.17, -0.235, 0.085),
		Vector4(0.52, 0.218, -0.235, 0.098), Vector4(0.69, 0.187, -0.20, 0.083),
		Vector4(0.82, 0.109, -0.127, 0.054), Vector4(0.91, 0.036, -0.052, 0.035)]
	for i in profile.size():
		var row: Vector4 = profile[i]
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
		_fan(b, root, end, 0.060 + 0.027 * t, flight, Props._g("fff9ea") if horn else flight.darkened(0.14))

static func _bird(b: MB, species: int) -> void:
	var horn := species == Species.HORNBILL
	var egret := species == Species.EGRET
	var white := Props._g("faf7ed")
	var ink := Props._g("23222b")
	var back := white if egret else (ink if horn else Props._g("b55d32"))
	var head := ink if horn else white
	var flight := Props._g("d9e2e5") if egret else (Props._g("343540") if horn else Props._g("502f24"))
	var gold := Props._g("f5ad30")
	var look: Array = LOOKS.get(species, [])
	if not look.is_empty():
		back = Props._g(look[0])
		head = Props._g(look[1])
		flight = Props._g(look[2])
		gold = Props._g(look[3])
	b.sph(0.118, 0, 0, -0.01, back, MB.COL, Vector3(1, 0.93, 2.32), 12, 7)
	# Folded egret neck, white kite bib or full hornbill throat.
	var skull := Vector3(0, 0.081, 0.36 if egret else 0.30)
	b.sph(0.098, 0, 0.005, 0.178, head, MB.COL, Vector3(0.88, 1.02, 1.4), 10, 6)
	if egret:
		b.tube(PackedVector3Array([Vector3(0, 0, 0.23), Vector3(0, 0.076, 0.195), Vector3(0, 0.085, 0.26), skull]), 0.060, white, MB.COL, 8, 0.037)
	b.sph(0.082 if horn else 0.069, 0, skull.y, skull.z, head, MB.COL, Vector3(0.94, 1, 1.16), 10, 6)
	var bill := skull + Vector3(0, -0.01, 0.055)
	if horn:
		b.tube(PackedVector3Array([bill, bill + Vector3(0, 0.01, 0.11), bill + Vector3(0, -0.01, 0.20), bill + Vector3(0, -0.068, 0.265)]), 0.062, gold, MB.COL, 9, 0.007)
		b.tube(PackedVector3Array([bill + Vector3(0, 0.065, 0), bill + Vector3(0, 0.076, 0.088), bill + Vector3(0, 0.116, 0.142)]), 0.041, Props._g("ed5722"), MB.COL, 8, 0.018)
	else:
		var reach := 0.225 if egret else (0.086 if look.is_empty() else float(look[4]))
		b.tube(PackedVector3Array([bill, bill + Vector3(0, 0, reach * 0.65), bill + Vector3(0, -0.033, reach)]), 0.022 if egret else 0.032, gold, MB.COL, 7, 0.003)
	for s: float in [-1.0, 1.0]:
		var x := s * (0.071 if horn else 0.059)
		if look.is_empty():
			b.sph(0.017, x, skull.y + 0.012, skull.z + 0.026, gold, MB.COL, Vector3.ONE, 7, 4)
		b.sph(0.012, x + s * 0.009, skull.y + 0.012, skull.z + 0.028, Props._g("18141a"), MB.COL, Vector3.ONE, 6, 4)
		if egret:
			b.tube(PackedVector3Array([Vector3(s * 0.044, -0.065, -0.13), Vector3(s * 0.039, -0.095, -0.36), Vector3(s * 0.04, -0.1, -0.62)]), 0.012, ink, MB.COL, 5, 0.006)
		_wing(b, s, back, flight, horn)
	for i in 7:
		var t := (i - 3) / 3.0
		var length := 0.39 if egret else (0.71 if horn else (0.55 if look.is_empty() else float(look[5])))
		var end := Vector3(t * (0.085 if egret else 0.146), 0.015 - t * t * 0.027, -length + 0.047 * t * t)
		_fan(b, Vector3(t * 0.026, 0, -0.12), end, 0.052, white if horn else back, white if horn else flight, false)

static func mesh(species: int, span: float, mat: Material) -> ArrayMesh:
	var b := MB.new()
	if species == Species.BUTTERFLY:
		b.sph(0.053, 0, 0, 0, Color(0.12, 0.09, 0.07), MB.COL, Vector3(1, 1, 6), 6, 4)
		for s: float in [-1.0, 1.0]:
			_fan(b, Vector3.ZERO, Vector3(s * 0.69, 0, -0.52), 0.32, Color.WHITE, Color(0.38, 0.26, 0.21))
			_fan(b, Vector3(0, 0.025, -0.12), Vector3(s * 0.96, 0.025, 0.55), 0.35, Color.WHITE, Color(0.18, 0.15, 0.2))
	else:
		_bird(b, species)
	for i in b.solid.v.size():
		b.solid.v[i] *= span
		b.solid.uv2[i].x *= span
	var result := b.build()
	result.surface_set_material(0, mat)
	return result
