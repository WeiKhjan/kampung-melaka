class_name VillageDress
extends RefCounted
## Extra adult looks. Keys 0–2 still address the original meshes in saved villages.
## Each row is a top, lower garment, accent and head style. Accessories are welded
## into the skinned mesh at build time, including the cloth and hair that swing.
const LOOKS := {
	"petani": [["146d70", "44334c", "e39932", "scribe"], ["984539", "324f63", "e9cb92", "boatman"]],
	"petani_f": [["724171", "286860", "ffc85c", "weaver"], ["197e79", "983d45", "ffc2a2", "garden"]],
	"cina": [["ebe2c8", "e0cc9f", "324e71", "porter"], ["244966", "374050", "78aba7", "tea"], ["b46c39", "526178", "aa4430", "stevedore"]],
	"cina_f": [["34787d", "702e42", "ffc167", "needle"], ["cd5949", "264c65", "92d8b9", "porcelain"]],
	"india": [["763d66", "bd3f3d", "e9a34a", "dyer"], ["1c6c75", "255571", "e58035", "spice"]],
	"india_f": [["bd413c", "343b82", "f5bd49", "indigo"], ["4f2466", "218274", "f7b941", "jasmine"]],
	"kadazan": [["252531", "202632", "dd6240", "pepper"], ["1e2d38", "252336", "a93831", "siga"]],
	"kadazan_f": [["312035", "252135", "df4649", "harvest"], ["162938", "25212c", "23b698", "orchid"]],
	"iban": [["263548", "963826", "ffb955", "river"], ["883329", "263851", "f3ce8d", "rattan"]],
	"iban_f": [["312042", "8d3527", "eda745", "shuttle"], ["632e3a", "203459", "54bbac", "beads"]],
}

static func count(kind: String, age := 1) -> int:
	var base := 3 if Chars.COSTUMES[kind].top.size() > 1 else 1
	return base + LOOKS[kind].size() if age == 1 and LOOKS.has(kind) else base

static func porter(style: String) -> bool:
	return style == "porter" or style == "stevedore"

static func _blossom(h: MB, at: Vector3, col: Color, r: float) -> void:
	for k in 5:
		var a := TAU * k / 5.0
		var p := at + Vector3(cos(a), sin(a), 0.0) * r
		Chars._ball(h, r * 0.88, p.x, p.y, p.z, col, MB.COL, Vector3(1, 1, 0.62), 6, 3)
	Chars._ball(h, r * 0.69, at.x, at.y, at.z + r * 0.52, Chars.GOLD, MB.GOLD, Vector3.ONE, 6, 3)

static func _plait(h: MB, x: float, y: float, z: float, tie: Color) -> void:
	var pts: Array = []
	var radii: Array = []
	var cols: Array = []
	for k in 10:
		var end := k >= 8
		pts.append(Vector3(x + (0.004 if k % 2 == 0 else -0.004), y - 0.024 * k, z - 0.006 * sin(k * 0.38)))
		radii.append(0.021 - k * 0.0009 if not end else (0.016 if k == 8 else 0.005))
		cols.append(tie if end else Chars.HAIR.lightened(0.055 * (k % 2)))
	Chars._tail(h, Anim.B.SOFT_H, pts, radii, cols, MB.HAIR, 6)

## Radial slats, bound rim and a double-walled shade. The two porters in the
## supplied print have different crowns, one very shallow and one pointed.
static func _shade(h: MB, radius: float, rise: float, edge: Color, straw: Color) -> void:
	Chars._turn(h, Vector3(0, 0.206, -0.009), Vector3(-0.075, 0, -0.055))
	var first := h.solid.v.size()
	h.lathe(PackedVector2Array([Vector2(0.112, 0.026), Vector2(radius, -0.008), Vector2(radius, 0.003)]), 0, 0, 0, straw.darkened(0.36), MB.WEAVE, 18)
	h.lathe(PackedVector2Array([Vector2(radius, 0.002), Vector2(radius * 0.65, rise * 0.39), Vector2(0.046, rise - 0.01), Vector2(0.001, rise)]), 0, 0, 0, straw, MB.PANDAN, 18)
	Chars._fine(h, first, 1.65)
	h.torus(radius, 0.007, 0, -0.001, 0, edge, MB.COTTON, 18, 4)
	for k in 9:
		var a := TAU * k / 9.0
		var r := Vector3(cos(a), 0, sin(a))
		h.tube(PackedVector3Array([r * (radius - 0.004) + Vector3.UP * 0.006, r * (radius * 0.65) + Vector3.UP * (rise * 0.39 + 0.003), r * 0.037 + Vector3.UP * (rise - 0.005)]), 0.0025, straw.darkened(0.34), MB.ROPE, 3, -1.0, 0.1, false)
	h.cyl(0.018, 0.039, 0.015, 0, rise - 0.006, 0, edge, MB.COTTON, 9)
	h.reset()

static func _band(h: MB, hl: Chars.Loft, col: Color, thread: Color) -> void:
	hl.shell(h, 0, TAU, hl.uy(0.172), hl.uy(0.212), 0.021, 18, 2, col, MB.CLOTH)
	for k in 11:
		var a := Chars.FRONT + (k - 5) * 0.224
		hl.dot(h, hl.uy(0.193, a), a, 0.013, 0.012, thread, 0.024, 4)
		hl.dot(h, hl.uy(0.193, a), a, 0.005, 0.005, col, 0.025, 4)

static func head(h: MB, hl: Chars.Loft, style: String, top: Color, cloth: Color, skin: Color, girl: bool) -> void:
	var hair := Chars.HAIR
	Chars._ears(h, skin, girl)
	if porter(style) or style == "tea":
		# The later references inform the tied hair and broad hats. Keep the
		# village's full hairline and cloth-bound knot for Sultanate-era Melaka.
		Chars._hair(h, hl, 0.195, 0.048, hair, 0.013, porter(style), true)
		if porter(style):
			var flat := style == "stevedore"
			_plait(h, 0, 0.161, -0.16, cloth)
			_shade(h, 0.246 if flat else 0.22, 0.087 if flat else 0.153, cloth, Chars.CANE.lightened(0.1) if flat else Chars.CANE)
		else:
			Chars._strands(h, hl, 0.224, 0.016)
			Chars._ball(h, 0.065, 0, 0.262, -0.094, hair, MB.HAIR, Vector3(1.1, 0.88, 1))
			h.torus(0.053, 0.01, 0, 0.248, -0.085, cloth, MB.CLOTH, 12, 4, Vector3(-0.42, 0, 0))
			Chars._tail(h, Anim.B.SOFT_H, [Vector3(0, 0.245, -0.141), Vector3(0.018, 0.177, -0.175), Vector3(0.02, 0.079, -0.166)], [0.011, 0.015, 0.01], cloth, MB.CLOTH, 5)
		return
	Chars._hair(h, hl, 0.18, 0.036 if girl else 0.055, hair, 0.013, style in ["garden", "pepper", "harvest", "dyer", "scribe", "boatman", "siga"], girl)
	match style:
		"siga":
			hl.shell(h, 0, TAU, hl.uy(0.17), 1.0, 0.022, 16, 4, cloth, MB.CLOTH)
			_band(h, hl, cloth.darkened(0.15), Chars.GOLD)
			for side: float in [-1, 1]:
				Chars._fold(h, Vector3(side * 0.07, 0.217, 0.061), Vector3(-0.23, side * 0.3, -side * 0.66), 0.081, 0.142, -0.045, cloth, MB.CLOTH, Chars.GOLD)
		"scribe", "boatman":
			var peak := style != "boatman"
			Chars._wrap(h, hl, top if style == "scribe" else cloth, 2, (Chars._tm if style == "scribe" else Chars._cm))
			if peak:
				Chars._fold(h, Vector3(-0.03, 0.242, 0.095), Vector3(-0.12, 0.22, 0.51), 0.09, 0.126, -0.03, cloth, MB.SONGKET, Chars.GOLD)
			else:
				Chars._tail(h, Anim.B.SOFT_H, [Vector3(-0.126, 0.2, -0.084), Vector3(-0.158, 0.139, -0.097), Vector3(-0.17, 0.054, -0.089)], [0.026, 0.03, 0.016], [cloth, cloth, top], MB.CLOTH, 6)
			Chars._ball(h, 0.029, -0.115, 0.215, 0.103, cloth, MB.CLOTH)
		"garden", "pepper", "harvest":
			_shade(h, 0.211 if girl else 0.23, 0.116 if style == "pepper" else 0.093, cloth, Chars.CANE.lerp(top, 0.14))
			if girl:
				_blossom(h, Vector3(-0.153, 0.2, 0.134), Chars.JASMINE if style == "garden" else cloth, 0.019)
		"dyer", "spice":
			if style == "dyer":
				Chars._wrap(h, hl, cloth, 3, Chars._cm)
				h.torus(0.152, 0.009, 0, 0.219, -0.006, top, MB.CLOTH, 14, 4, Vector3(-0.16, 0.1, 0.21))
				Chars._fold(h, Vector3(0.108, 0.212, 0.062), Vector3(0.18, 0.3, -0.48), 0.036, 0.081, -0.025, cloth, MB.CLOTH, top)
			else:
				Chars._ball(h, 0.055, 0, 0.225, -0.123, hair, MB.HAIR)
				hl.shell(h, 0, TAU, hl.uy(0.176), hl.uy(0.2), 0.019, 16, 1, Chars.JASMINE)
				Chars._ball(h, 0.023, 0.145, 0.192, 0.05, Chars.JASMINE)
		"river", "rattan":
			_band(h, hl, cloth, top if style == "river" else Chars.SILVER)
			if style == "river":
				Chars._ball(h, 0.047, 0, 0.273, -0.06, hair, MB.HAIR)
				h.torus(0.041, 0.008, 0, 0.279, -0.06, cloth, Chars._cm, 10, 3)
			else:
				Chars._tail(h, Anim.B.SOFT_H, [Vector3(0, 0.178, -0.14), Vector3(0, 0.095, -0.151), Vector3(0, 0.026, -0.134)], [0.057, 0.055, 0.027], hair, MB.HAIR, 8)
		"porcelain", "needle":
			var pair := style == "porcelain"
			for s in ([-1.0, 1.0] if pair else [0.0]):
				var x := float(s) * 0.112
				Chars._ball(h, 0.056 if pair else 0.073, x, 0.243 if pair else 0.27, -0.058, hair, MB.HAIR, Vector3(1, 1.08, 0.96))
				h.torus(0.039 if pair else 0.055, 0.008, x, 0.227 if pair else 0.255, -0.052, cloth, MB.CLOTH, 10, 4)
			_blossom(h, Vector3(-0.12, 0.218, 0.065), cloth, 0.022)
			h.tube(PackedVector3Array([Vector3(-0.16, 0.263, 0.042), Vector3(0.071, 0.213, -0.021)]), 0.005, Chars.GOLD, MB.GOLD, 5)
			Chars._ball(h, 0.016, -0.163, 0.267, 0.042, MB.C("76cbab"), MB.GLAZE)
		_:
			var high := style in ["orchid", "weaver", "shuttle", "indigo"]
			if high:
				Chars._ball(h, 0.067, 0, 0.261, -0.081, hair, MB.HAIR, Vector3(1.22, 1, 1))
				h.torus(0.059, 0.01, 0, 0.251, -0.075, cloth, MB.CLOTH, 12, 4)
			else:
				_plait(h, 0.045, 0.147, -0.155, cloth)
			if style == "jasmine":
				for k in 7:
					var a := (k - 3) * 0.39
					Chars._ball(h, 0.015, -0.142, 0.136 + sin(a) * 0.084, -0.051 + cos(a) * 0.095, Chars.JASMINE, MB.COL, Vector3.ONE, 6, 3)
			if style == "indigo":
				h.tube(PackedVector3Array([Vector3(0, 0.199, 0.134), Vector3(0, 0.236, 0.114), Vector3(0, 0.27, 0.074)]), 0.005, cloth, MB.GOLD, 5)
				Chars._ball(h, 0.014, 0, 0.19, 0.144, cloth, MB.GOLD)
			if style in ["shuttle", "beads"]:
				_band(h, hl, top, cloth)
			if style == "beads":
				for side: float in [-1, 1]:
					for k in 6:
						Chars._ball(h, 0.011, side * 0.158, 0.168 - k * 0.022, 0.074, [cloth, Chars.JASMINE, Chars.GOLD][k % 3], Chars._cm, Vector3.ONE, 6, 3)
			_blossom(h, Vector3(-0.125, 0.204 if high else 0.154, 0.085), cloth, 0.021)
			if style in ["orchid", "jasmine", "beads"]:
				_blossom(h, Vector3(-0.148, 0.17 if high else 0.124, 0.065), Chars.JASMINE, 0.013)

## Back-carried tools leave both hands available for work and meals. Fit each
## to the chest bone so it follows the torso when the resident sits or bends.
static func gear(b: MB, style: String, top: Color, cloth: Color) -> void:
	var start := b.solid.v.size()
	var ink := Chars.INK
	var cane := Chars.CANE
	var wood := Chars.TIMBER
	if style in ["pepper", "harvest", "rattan", "garden"]:
		var tall := style in ["pepper", "rattan"]
		var r := 0.063 if tall else 0.07
		var y := 0.256 if tall else 0.218
		var z := -0.136
		var first := b.solid.v.size()
		b.lathe(PackedVector2Array([Vector2(0.03, 0.093), Vector2(0.046, 0.106), Vector2(r, y), Vector2(r - 0.01, y + 0.003), Vector2(0.015, y - 0.027)]), 0, 0, z, cane, MB.WEAVE, 10)
		Chars._fine(b, first, 2.4)
		for k in 3:
			b.torus(lerpf(0.046, r, k * 0.5), 0.005, 0, lerpf(0.109, y, k * 0.5), z, cloth if k == 1 else wood, MB.ROPE, 10, 3)
		for k in 5:
			var x := (k - 2) * 0.02
			var p := Vector3(x * 1.45, y + 0.04 + 0.012 * (k % 2), z - 0.024)
			if style == "rattan" or style == "harvest":
				b.tube(PackedVector3Array([Vector3(x, y - 0.025, z), p]), 0.005, cane, MB.BAMBOO, 4)
				Chars._ball(b, 0.012, p.x, p.y, p.z, MB.C("e4a438") if style == "harvest" else wood, MB.COL, Vector3(0.83, 2.3, 0.81), 6, 3)
			else:
				Chars._ball(b, 0.022, x, y, z - 0.018 * (k % 2), MB.C("428154"), MB.COL, Vector3(1, 1.5, 0.75), 6, 3)
				Chars._ball(b, 0.014, x, p.y - 0.02, z - 0.025, cloth if style == "garden" else MB.C("b63827"), MB.COL, Vector3.ONE, 5, 3)
		for side: float in [-1, 1]:
			b.tube(PackedVector3Array([Vector3(side * 0.044, y, z), Vector3(side * 0.061, 0.308, 0), Vector3(side * 0.066, 0.225, 0.057), Vector3(side * 0.092, 0.155, -0.005), Vector3(side * 0.039, 0.11, z)]), 0.007, wood, MB.LEATHER, 4)
	elif style in ["scribe", "weaver", "shuttle", "needle", "spice", "dyer"]:
		var paper := style == "scribe"
		var col := wood if paper else top.darkened(0.26)
		b.box(0.136, 0.104, 0.058, 0, 0.126, -0.102, col, MB.LEATHER if paper else MB.COTTON)
		b.box(0.143, 0.047, 0.009, 0, 0.188, -0.135, cloth, MB.CLOTH)
		b.box(0.024, 0.026, 0.01, 0, 0.179, -0.141, Chars.GOLD, MB.GOLD)
		for k in 2:
			var x := -0.034 + 0.06 * k
			var col2 := Chars.JASMINE if paper else (cloth if k == 1 else MB.C("46afae"))
			if style == "spice":
				b.cyl(0.018, 0.022, 0.038, x, 0.23, -0.101, MB.C("945634"), MB.GLAZE, 7)
				b.cyl(0.014, 0.014, 0.014, x, 0.268, -0.101, cane, MB.COL, 7)
			else:
				var ht := 0.056 - k * 0.018
				b.cyl(0.021, 0.021, ht, x, 0.23, -0.101, col2, MB.COL if paper else MB.ROPE, 8)
				b.cyl(0.009, 0.009, 0.01, x, 0.23 + ht, -0.101, ink if paper else wood, MB.COL, 6)
		b.tube(PackedVector3Array([Vector3(-0.055, 0.205, -0.11), Vector3(-0.068, 0.303, 0), Vector3(-0.047, 0.274, 0.065), Vector3(0.026, 0.227, 0.091), Vector3(0.084, 0.174, 0.057), Vector3(0.062, 0.146, -0.105)]), 0.009, col, MB.LEATHER if paper else MB.COTTON, 5)
	elif style in ["boatman", "river"]:
		# A coil of line on the shoulder, lashed at the top.
		for k in 3:
			b.torus(0.067 - k * 0.013, 0.0075, 0.038, 0.19, -0.101, cane, MB.ROPE, 12, 4, Vector3(PI * 0.5, 0.12, 0))
		b.box(0.025, 0.044, 0.031, 0.038, 0.222, -0.102, cloth, MB.CLOTH)
		b.tube(PackedVector3Array([Vector3(0.04, 0.239, -0.105), Vector3(0.059, 0.303, 0), Vector3(0.062, 0.241, 0.077), Vector3(0.09, 0.164, 0.021)]), 0.008, cane, MB.ROPE, 5)
	if b.solid.v.size() > start:
		Chars._rigid(b, start, Anim.B.CHEST)
