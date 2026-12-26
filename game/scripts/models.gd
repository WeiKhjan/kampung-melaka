class_name Models
extends RefCounted
## Building models. Each is built inside its tile footprint (0..w, 0..d) with its front toward +z / +x (the camera side).

const WD := Color(0.33, 0.25, 0.18)   # dark timber
const WM := Color(0.52, 0.39, 0.26)   # mid timber
const WL := Color(0.69, 0.54, 0.36)   # light timber
const BAMBOO := Color(0.8, 0.71, 0.5)
const THATCH := Color(0.6, 0.53, 0.38)
const THATCH_OLD := Color(0.5, 0.46, 0.36)
const ROYAL := Color(0.93, 0.76, 0.2)
const RED := Color(0.72, 0.2, 0.16)
const TEAL := Color(0.18, 0.56, 0.52)
const LIME := Color(0.91, 0.87, 0.78)
const GLOWC := Color(1.0, 0.72, 0.34)
const EARTH := Color(0.5, 0.39, 0.27)
const SANDC := Color(0.87, 0.79, 0.6)

static var _cache := {}
static var LV := 1   # level of the building currently being modelled

## Roof colour by level: weathered attap, fresh golden attap, then dark ironwood shingles.
static func _th(k: int) -> Color:
	if LV >= 3:
		return Color(0.38, 0.29, 0.24) if k == 0 else Color(0.43, 0.32, 0.26)
	if LV == 2:
		return Color(0.62, 0.52, 0.33) if k == 0 else Color(0.72, 0.6, 0.36)
	return Color(0.5, 0.46, 0.36) if k == 0 else Color(0.6, 0.53, 0.38)

static func mesh(id: String, lvl := 1, variant := 0) -> ArrayMesh:
	var key := "%s:%d:%d" % [id, lvl, variant]
	if _cache.has(key):
		return _cache[key]
	var b := MB.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	LV = lvl if id != "istana" else (1 if lvl < 3 else (2 if lvl < 5 else 3))
	match id:
		"istana": _istana(b, lvl)
		"rumah": _rumah(b, lvl, variant, rng)
		"sawah": _sawah(b)
		"balak": _balak(b)
		"jeti": _jeti(b)
		"pemburu": _pemburu(b)
		"kandang": _kandang(b)
		"kebun": _kebun(b, rng)
		"gelanggang": _gelanggang(b)
		"menara": _menara(b)
		"gudang": _gudang(b)
		"kedai": _kedai(b)
		"pelabuhan": _pelabuhan(b)
		"perigi": _perigi(b)
		"pelita": Props.pelita(b, 0.5, 0.5, 0.95)
		"kelapa":
			b.at(0.5 if lvl < 3 else 0.3, 0, 0.5 if lvl < 3 else 0.35)
			Props.coconut_palm(b, rng, 2.3 + 0.3 * lvl)
			b.reset()
		"taman": _taman(b, rng)
		"jalan":
			# river cobbles, then dressed flagstones with a kerb, then red Melaka laterite with a gilded kerb
			if lvl == 1:
				b.box(0.98, 0.035, 0.98, 0.5, 0.0, 0.5, Color(0.72, 0.68, 0.6), MB.STONE, Vector3.ZERO, 0.0)
			else:
				var body := Color(0.8, 0.77, 0.7) if lvl == 2 else Color(0.74, 0.4, 0.3)
				var kerb := Color(0.56, 0.52, 0.46) if lvl == 2 else Color(0.86, 0.68, 0.3)
				b.box(1.0, 0.04, 1.0, 0.5, 0.0, 0.5, kerb, MB.COL if lvl == 2 else MB.GOLD, Vector3.ZERO, 0.0)
				b.box(0.84, 0.05, 0.84, 0.5, 0.0, 0.5, body, MB.STONE if lvl == 2 else MB.TILE, Vector3.ZERO, 0.0)
				if lvl == 3:
					b.box(0.26, 0.055, 0.26, 0.5, 0.0, 0.5, Color(0.93, 0.9, 0.82), MB.COL, Vector3(0, PI * 0.25, 0), 0.0)
		"junk": _junk(b)
		"dhow": _dhow(b)
		"lanun": _lanun_boat(b)
		"rice": _rice(b)
	if lvl >= 2:
		_upgrade(b, id, lvl, rng)
	LV = 1
	var m := b.build()
	_cache[key] = m
	return m

# ---------- shared pieces ----------

static func _window(b: MB, x: float, y: float, z: float, w: float, h: float, face_x := false) -> void:
	if face_x:
		b.box(0.02, h, w, x + 0.011, y, z, GLOWC, MB.GLOW, Vector3.ZERO, 0.0)
		b.box(0.03, 0.03, w + 0.08, x + 0.012, y - 0.03, z, WD, MB.WOOD)
		b.box(0.03, 0.03, w + 0.08, x + 0.012, y + h, z, WD, MB.WOOD)
		b.box(0.03, h, 0.02, x + 0.016, y, z, WD, MB.WOOD)
		for s: float in [-1.0, 1.0]:
			b.box(0.02, h, w * 0.42, x + 0.05, y, z + s * (w * 0.5 + 0.07), WM, MB.WOOD, Vector3(0, s * 0.5, 0))
	else:
		b.box(w, h, 0.02, x, y, z + 0.011, GLOWC, MB.GLOW, Vector3.ZERO, 0.0)
		b.box(w + 0.08, 0.03, 0.03, x, y - 0.03, z + 0.012, WD, MB.WOOD)
		b.box(w + 0.08, 0.03, 0.03, x, y + h, z + 0.012, WD, MB.WOOD)
		b.box(0.02, h, 0.03, x, y, z + 0.016, WD, MB.WOOD)
		for s: float in [-1.0, 1.0]:
			b.box(w * 0.42, h, 0.02, x + s * (w * 0.5 + 0.07), y, z + 0.05, WM, MB.WOOD, Vector3(0, -s * 0.5, 0))

static func _stairs(b: MB, x: float, z: float, w: float, top: float, steps: int, tiled := true) -> void:
	# descends toward +z starting at z
	var cols := [TEAL, Color(0.9, 0.78, 0.35), RED, LIME]
	for k in steps:
		var hh := top * float(steps - k) / steps
		var c: Color = cols[k % cols.size()] if tiled else WM
		b.box(w, hh, 0.11, x, 0, z + 0.055 + k * 0.11, c, MB.COL if tiled else MB.WOOD, Vector3.ZERO, 0.35)
	for s: float in [-1.0, 1.0]:
		b.box(0.04, top + 0.12, 0.04, x + s * (w * 0.5 + 0.02), 0, z + 0.02, LIME if tiled else WD)
		b.box(0.04, 0.14, 0.04, x + s * (w * 0.5 + 0.02), 0, z + steps * 0.11, LIME if tiled else WD)

static func _finial(b: MB, x: float, y: float, z: float, axis_z := false, col := WD) -> void:
	# crossed gable sticks (silang gunting)
	var gold := LV >= 3 and col == WD
	for s: float in [-1.0, 1.0]:
		var rot := Vector3(s * 0.55, 0, 0) if not axis_z else Vector3(0, 0, s * 0.55)
		b.box(0.025, 0.3, 0.025, x, y - 0.06, z, ROYAL if gold else col, MB.GOLD if gold else MB.WOOD, rot)

## Timber house body on stilts with a thatched gable roof. Returns the eave height.
static func _house(b: MB, cx: float, cz: float, w: float, d: float, stilt: float, wall_h: float, roof_h: float, wall: Color, roof: Color, axis_z := false, lift := 0.1, wall_mat := MB.WEAVE) -> float:
	var nx := maxi(2, int(round(w / 0.5)) + 1)
	var nz := maxi(2, int(round(d / 0.5)) + 1)
	if stilt > 0.08:
		for a in nx:
			for c in nz:
				b.cyl(0.032, 0.038, stilt, cx - w * 0.5 + 0.07 + (w - 0.14) * a / (nx - 1), 0, cz - d * 0.5 + 0.07 + (d - 0.14) * c / (nz - 1), WD, MB.WOOD, 5)
	b.box(w + 0.1, 0.05, d + 0.1, cx, stilt, cz, WM, MB.WOOD)
	var y := stilt + 0.05
	b.box(w, wall_h, d, cx, y, cz, wall, wall_mat)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			b.box(0.05, wall_h, 0.05, cx + sx * w * 0.5, y, cz + sz * d * 0.5, WD, MB.WOOD)
	b.box(w + 0.06, 0.04, d + 0.06, cx, y + wall_h, cz, WD, MB.WOOD)
	b.box(w + 0.03, 0.03, d + 0.03, cx, y + wall_h * 0.3, cz, WM, MB.WOOD)
	var ry := y + wall_h + 0.03
	if axis_z:
		b.gable(d + 0.46, roof_h, w + 0.5, cx, ry, cz, roof, true, lift)
		_finial(b, cx, ry + roof_h + lift, cz + d * 0.5 + 0.2, true)
		_finial(b, cx, ry + roof_h + lift, cz - d * 0.5 - 0.2, true)
		b.box(0.05, 0.04, d + 0.3, cx, ry + roof_h - 0.02, cz, WD, MB.WOOD)
	else:
		b.gable(w + 0.46, roof_h, d + 0.5, cx, ry, cz, roof, false, lift)
		_finial(b, cx + w * 0.5 + 0.2, ry + roof_h + lift, cz, false)
		_finial(b, cx - w * 0.5 - 0.2, ry + roof_h + lift, cz, false)
		b.box(w + 0.3, 0.04, 0.05, cx, ry + roof_h - 0.02, cz, WD, MB.WOOD)
	return ry

static func _door(b: MB, x: float, y: float, z: float, w: float, h: float, lit := true) -> void:
	b.box(w, h, 0.02, x, y, z + 0.011, GLOWC.darkened(0.15) if lit else WD, MB.GLOW if lit else MB.WOOD, Vector3.ZERO, 0.0)
	b.box(w + 0.06, 0.04, 0.03, x, y + h, z + 0.014, WD, MB.WOOD)
	for s: float in [-1.0, 1.0]:
		b.box(0.03, h, 0.03, x + s * (w * 0.5 + 0.015), y, z + 0.014, WD, MB.WOOD)

# ---------- buildings ----------

static func _rumah(b: MB, lvl: int, variant: int, rng: RandomNumberGenerator) -> void:
	var walls := [Color(0.79, 0.7, 0.52), Color(0.72, 0.6, 0.41), Color(0.84, 0.79, 0.64)]
	var roofs := [_th(1), Color(0.66, 0.56, 0.37), _th(0)]
	var wall: Color = walls[variant % 3]
	var roof: Color = (roofs[variant % 3] as Color).lerp(_th(1), 0.0 if lvl == 1 else 0.85)
	var cx := 1.12
	var cz := 0.78
	var w := 1.22 + 0.06 * lvl
	var d := 0.98
	var st := 0.36
	var wh := 0.48 + 0.03 * lvl
	var ry := _house(b, cx, cz, w, d, st, wh, 0.62 + 0.05 * lvl, wall, roof, false, 0.12)
	var fy := st + 0.05
	# front: door with porch (anjung) and tiled Melaka stairs
	_door(b, cx, fy, cz + d * 0.5, 0.2, 0.34)
	_window(b, cx - 0.4, fy + 0.13, cz + d * 0.5, 0.16, 0.2)
	_window(b, cx + 0.4, fy + 0.13, cz + d * 0.5, 0.16, 0.2)
	_window(b, cx + w * 0.5, fy + 0.13, cz - 0.05, 0.2, 0.2, true)
	var pz := cz + d * 0.5 + 0.2
	b.box(0.52, 0.04, 0.42, cx, st, pz, WM, MB.WOOD)
	for sx: float in [-1.0, 1.0]:
		b.cyl(0.025, 0.03, st, cx + sx * 0.22, 0, pz + 0.17, WD, MB.WOOD, 5)
		b.box(0.035, 0.42, 0.035, cx + sx * 0.23, st + 0.04, pz + 0.17, WD, MB.WOOD)
		b.box(0.025, 0.025, 0.36, cx + sx * 0.23, st + 0.16, pz, WM, MB.WOOD)
	b.gable(0.5, 0.2, 0.6, cx, st + 0.46, pz + 0.02, roof.darkened(0.08), true, 0.03)
	_stairs(b, cx, pz + 0.21, 0.26, st, 3, true)
	# side kitchen (rumah dapur) from level 2
	if lvl >= 2:
		var kx := cx - w * 0.5 - 0.27
		_house(b, kx, cz - 0.05, 0.5, 0.7, st - 0.06, 0.36, 0.36, wall.darkened(0.08), roof.darkened(0.1), true, 0.05)
		_window(b, kx, st + 0.1, cz - 0.05 + 0.35, 0.16, 0.16)
	else:
		Props.jar(b, cx - w * 0.5 - 0.2, 0, cz + 0.1)
		Props.jar(b, cx - w * 0.5 - 0.32, 0, cz - 0.12, Color(0.38, 0.36, 0.3))
	if lvl >= 3:
		b.box(w * 0.5, 0.12, d * 0.4, cx, ry + 0.4, cz, wall.darkened(0.1), MB.WOOD)
		b.sph(0.045, cx, ry + 0.86 + 0.12, cz, ROYAL, MB.GOLD, Vector3(1, 1.5, 1), 6, 4)
		Props.pelita(b, cx + 0.45, pz + 0.5, 0.6)
	# lived-in clutter
	Props.jar(b, cx + 0.3, 0, cz - 0.2)
	Props.basket(b, cx - 0.2, 0, cz + 0.1, Color(0.85, 0.78, 0.5))
	b.at(0.28, 0, 1.62, rng.randf() * 6.0, 0.8)
	Props.banana(b, rng)
	b.reset()
	b.at(1.78, 0, 1.7, 0, 0.9)
	Props.bush(b, rng, Color(0.88, 0.25, 0.2))
	b.reset()
	# clothes line
	b.cyl(0.012, 0.014, 0.42, 0.2, 0, 0.5, WD, MB.WOOD, 4)
	b.cyl(0.012, 0.014, 0.42, 0.2, 0, 1.2, WD, MB.WOOD, 4)
	b.box(0.008, 0.008, 0.7, 0.2, 0.4, 0.85, WD)
	b.sway = 0.5
	b.box(0.01, 0.16, 0.14, 0.2, 0.24, 0.7, Color(0.75, 0.3, 0.28), MB.CLOTH, Vector3.ZERO, 0.0)
	b.box(0.01, 0.14, 0.16, 0.2, 0.26, 0.95, Color(0.3, 0.5, 0.62), MB.CLOTH, Vector3.ZERO, 0.0)
	b.sway = 0.0

static func _sawah(b: MB) -> void:
	# rounded earth bunds around a flooded field; the rice itself is a MultiMesh added by the building node
	var earth := Color(0.52, 0.39, 0.26)
	var under := Vector3(1.5, -60.0, 1.5)
	for s in 4:
		var rows := [PackedVector3Array(), PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]
		for k in 9:
			var t := k * 0.375
			var hh := 0.085 + (0.02 * _w_h(k % 8, s + 40) if LV < 3 else 0.0)
			for r in 4:
				var e := [0.0, 0.045, 0.14, 0.21][r] as float + (0.018 * (_w_h(k, s * 4 + r) - 0.5) if r > 0 and k % 8 != 0 and LV < 3 else 0.0)
				var u := clampf(t, e, 3.0 - e)
				var y: float = 0.0 if r == 0 else (hh if r < 3 else 0.0)
				var p: Vector3 = [Vector3(u, y, 3.0 - e), Vector3(3.0 - e, y, 3.0 - u), Vector3(3.0 - u, y, e), Vector3(e, y, u)][s]
				rows[r].append(p)
		_w_skin(b, rows, [earth.darkened(0.1), Color(0.5, 0.52, 0.27) if LV < 3 else earth, earth.darkened(0.28)], MB.COL, under, under, false, false)
	b.quad(2.72, 2.72, 1.5, 0.035, 1.5, Color(0.38, 0.52, 0.5), MB.PADDY)
	# grass and wild flowers along the bunds
	var tufts := 52 if LV < 3 else 13
	for k in tufts:
		var t := 0.12 + 2.76 * _w_h(k, 31)
		var o := (0.03 if _w_h(k, 32) < 0.5 else 0.175) + 0.02 * _w_h(k, 33)
		var p: Vector2 = [Vector2(t, 3.0 - o), Vector2(3.0 - o, t), Vector2(t, o), Vector2(o, t)][k % 4]
		_w_blades(b, p.x, 0.03, p.y, 4, 0.13 + 0.07 * _w_h(k, 34), k, W_GRASS if k % 3 else Color(0.6, 0.68, 0.3))
	# field hut (dangau) on stilts in the corner, with a mat, a ladder and the farmer's lunch
	var hx := 2.56
	var hz := 0.44
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			b.cyl(0.02, 0.026, 0.86, hx + sx * 0.23, 0.0, hz + sz * 0.23, WD, MB.WOOD, 5)
	_w_planks(b, hx - 0.28, hx + 0.28, hz - 0.28, hz + 0.28, 0.42, 6, false, WM)
	b.box(0.36, 0.012, 0.3, hx - 0.03, 0.424, hz - 0.03, Color(0.84, 0.72, 0.45), MB.PANDAN)
	for s: float in [-1.0, 1.0]:
		b.box(0.46, 0.018, 0.018, hx, 0.56, hz + s * 0.23, BAMBOO, MB.WOOD)
	b.box(0.018, 0.14, 0.44, hx - 0.23, 0.43, hz, Color(0.86, 0.73, 0.47), MB.PANDAN)
	_w_pyr(b, 0.82, 0.34, 0.82, hx, 0.84, hz, _th(1), _w_rm(), 0.0, 0.3, 0.04)
	_w_ladder(b, Vector3(hx, 0.02, hz + 0.45), Vector3(hx, 0.42, hz + 0.28), Vector3(0.07, 0, 0), 3)
	Props.jar(b, hx + 0.13, 0.424, hz + 0.1, Color(0.5, 0.3, 0.2))
	# scarecrow (orang-orang) in an old shirt and sun hat, with a line of rags to frighten the sparrows
	var ox := 0.62
	var oz := 2.32
	_w_bar(b, Vector3(ox, 0.03, oz), Vector3(ox, 0.72, oz), 0.017, WD)
	_w_bar(b, Vector3(ox - 0.27, 0.53, oz + 0.05), Vector3(ox + 0.27, 0.56, oz - 0.05), 0.014, WD)
	b.sway = 0.2
	b.extrude(PackedVector2Array([Vector2(-0.24, 0.17), Vector2(-0.24, 0.27), Vector2(0.24, 0.27), Vector2(0.24, 0.17), Vector2(0.12, 0.13), Vector2(0.14, -0.06), Vector2(-0.14, -0.06), Vector2(-0.12, 0.13)]), 0.09, ox, 0.32, oz, Color(0.68, 0.32, 0.27), MB.CLOTH, Vector3(0, 0.18, 0))
	b.sway = 0.0
	for s: float in [-1.0, 1.0]:
		_w_blades(b, ox + s * 0.27, 0.53, oz - s * 0.05, 4, 0.1, 80 + int(s), W_STRAW, 0.02)
	b.sph(0.075, ox, 0.67, oz, Color(0.9, 0.79, 0.54), MB.WEAVE, Vector3.ONE, 7, 5)
	_w_hat(b, ox, 0.69, oz, 0.15)
	_w_bunting(b, Vector3(ox + 0.27, 0.56, oz - 0.05), Vector3(hx - 0.23, 0.74, hz + 0.23), 9, [Color(0.86, 0.34, 0.26), Color(0.95, 0.88, 0.7), Color(0.24, 0.55, 0.55)], 0.09, 0.05)
	_w_egret(b, 0.09, 0.09, 1.25, 1.0)
	_w_egret(b, 2.45, 0.09, 2.9, 2.6, true)
	if LV == 1:
		# bamboo spout feeding the field from the back bund
		_w_bar(b, Vector3(0.0, 0.2, 0.75), Vector3(0.36, 0.13, 0.75), 0.026, BAMBOO, 6, -1.0, MB.COL, true)
		_w_bar(b, Vector3(0.35, 0.13, 0.75), Vector3(0.4, 0.03, 0.75), 0.012, Color(0.75, 0.9, 0.95), 4, 0.02, MB.COL)
		_w_bar(b, Vector3(0.14, 0, 0.7), Vector3(0.14, 0.24, 0.8), 0.012, WD)
		_w_bar(b, Vector3(0.14, 0, 0.8), Vector3(0.14, 0.24, 0.7), 0.012, WD)
		Props.basket(b, 1.62, 0.08, 2.9, Color(0.5, 0.72, 0.3))
		return
	# --- level 2: sluice gate, plough buffalo, harvested sheaves and ducks
	for sx: float in [1.28, 1.72]:
		b.box(0.055, 0.42, 0.06, sx, 0, 2.91, WD, MB.WOOD)
	b.box(0.62, 0.05, 0.07, 1.5, 0.38, 2.91, WM, MB.WOOD)
	b.box(0.38, 0.2, 0.03, 1.5, 0.08, 2.91, WL, MB.WOOD)
	b.box(0.03, 0.28, 0.035, 1.5, 0.2, 2.935, WD, MB.WOOD)
	b.torus(0.06, 0.012, 1.5, 0.5, 2.92, W_IRON, MB.COL, 8, 3, Vector3(PI * 0.5, 0, 0))
	b.quad(0.36, 0.12, 1.5, 0.095, 2.95, Color(0.6, 0.8, 0.85), MB.PADDY)
	_buffalo(b, 0.95, 0.85, 0.75)
	# wooden plough behind the buffalo, egret riding on its back
	b.at(0.95, 0, 0.85, 0.75)
	b.tube(PackedVector3Array([Vector3(0, 0.3, 0.12), Vector3(0, 0.2, -0.35), Vector3(0, 0.1, -0.52), Vector3(0, 0.32, -0.7)]), 0.018, WM, MB.WOOD, 4)
	_w_bar(b, Vector3(0, 0.14, -0.5), Vector3(0, 0.0, -0.42), 0.03, W_IRON, 4, 0.01, MB.COL)
	_w_bar(b, Vector3(-0.17, 0.41, 0.14), Vector3(0.17, 0.41, 0.14), 0.022, WD)
	b.reset()
	_w_egret(b, 0.9, 0.36, 0.79, 0.9, false, 0.75)
	for k in 5:   # sheaves stacked on the front bund
		var x := 0.95 - (k % 3) * 0.14 + (0.07 if k > 2 else 0.0)
		b.cyl(0.05, 0.035, 0.09, x, 0.08 + (0.11 if k > 2 else 0.0), 2.9, W_STRAW, MB.THATCH, 6)
		b.cyl(0.075, 0.03, 0.08, x, 0.17 + (0.11 if k > 2 else 0.0), 2.9, W_STRAW.lightened(0.1), MB.THATCH, 6)
	_w_duck(b, 1.75, 0.035, 0.32, 1.2, Color(0.72, 0.64, 0.52))
	_w_duck(b, 1.98, 0.035, 0.4, 1.6, Color(0.93, 0.9, 0.82), Color(0.93, 0.9, 0.82))
	if LV == 2:
		return
	# --- level 3: dressed stone copings, a water wheel, lamps, a spirit shrine and banners
	_w_kerb(b, 0.2, 0.1, 2.8, 0.1, 0.075, 0.17, 0.055, 7)
	_w_kerb(b, 0.1, 0.2, 0.1, 2.8, 0.075, 0.17, 0.055, 7)
	_w_kerb(b, 2.9, 0.2, 2.9, 2.8, 0.075, 0.17, 0.055, 7)
	_w_kerb(b, 0.2, 2.9, 1.25, 2.9, 0.075, 0.17, 0.055, 3)
	_w_kerb(b, 1.75, 2.9, 2.8, 2.9, 0.075, 0.17, 0.055, 3)
	for p: Vector2 in [Vector2(0.1, 0.1), Vector2(2.9, 0.1), Vector2(2.9, 2.9), Vector2(0.1, 2.9)]:
		b.box(0.21, 0.2, 0.21, p.x, 0, p.y, W_STONE.darkened(0.08), MB.PLASTER)
		b.box(0.25, 0.03, 0.25, p.x, 0.2, p.y, W_STONE, MB.COL)
	# water wheel with bamboo scoops, lifting water into a wooden trough
	var wy := 0.5
	var wz := 1.62
	for sx: float in [2.83, 2.96]:
		b.torus(0.42, 0.018, sx, wy, wz, WM, MB.WOOD, 14, 4, Vector3(0, 0, PI * 0.5))
	for k in 5:
		var o := Vector3(0, cos(PI * k / 5.0), sin(PI * k / 5.0)) * 0.43
		_w_bar(b, Vector3(2.96, wy, wz) - o, Vector3(2.96, wy, wz) + o, 0.013, WD)
	for k in 10:
		var a := TAU * k / 10.0
		b.box(0.17, 0.02, 0.11, 2.895, wy + cos(a) * 0.43, wz + sin(a) * 0.43, WL, MB.WOOD, Vector3(a, 0, 0))
	_w_bar(b, Vector3(2.74, wy, wz), Vector3(3.02, wy, wz), 0.035, WD, 6, -1.0, MB.WOOD, true)
	for sz: float in [-0.2, 0.2]:
		_w_bar(b, Vector3(3.0, 0.0, wz + sz), Vector3(3.0, wy, wz), 0.022, WD)
		_w_bar(b, Vector3(2.76, 0.0, wz + sz), Vector3(2.76, wy, wz), 0.022, WD)
	b.box(0.13, 0.05, 0.7, 2.72, 0.84, wz + 0.2, WM, MB.WOOD, Vector3(0.1, 0, 0))
	b.box(0.08, 0.012, 0.66, 2.72, 0.89, wz + 0.2, Color(0.6, 0.82, 0.88), MB.PADDY, Vector3(0.1, 0, 0))
	_w_bar(b, Vector3(2.72, 0, wz + 0.45), Vector3(2.72, 0.82, wz + 0.45), 0.02, WD)
	_w_bar(b, Vector3(2.72, 0.84, wz + 0.56), Vector3(2.66, 0.05, wz + 0.66), 0.018, Color(0.75, 0.9, 0.95), 4, 0.03, MB.COL)
	# little shrine to the rice spirit Semangat Padi
	b.box(0.16, 0.34, 0.16, 0.1, 0.23, 2.9, RED.darkened(0.05), MB.WOOD)
	b.box(0.09, 0.13, 0.02, 0.1, 0.33, 2.985, GLOWC, MB.GLOW, Vector3.ZERO, 0.0)
	b.box(0.02, 0.13, 0.09, 0.185, 0.33, 2.9, GLOWC, MB.GLOW, Vector3.ZERO, 0.0)
	_w_pyr(b, 0.34, 0.18, 0.34, 0.1, 0.57, 2.9, _th(1), MB.SHINGLE, 0.0, 0.4, 0.05, 0.02)
	_w_bud(b, 0.1, 0.74, 2.9, 0.8)
	_w_bud(b, hx, 1.17, hz)
	Props.banner(b, 0.1, 0.1, 1.05, ROYAL)
	Props.banner(b, 2.9, 2.9, 1.05, RED)

static func _rice(b: MB) -> void:
	# one clump: arching blades and nodding seed heads (tinted green to gold per instance)
	var buf := b.leaf
	var m2 := Vector2(MB.LEAF, 0)
	for i in 10:
		var a := TAU * i / 10.0 + 0.3 * (i % 2)
		var dir := Vector3(sin(a), 0, cos(a))
		var side := Vector3(cos(a), 0, -sin(a))
		var ear := i % 2 == 0
		var top := 0.34 if ear else 0.27
		var w := 0.008
		var pts := [dir * 0.015 - side * w, dir * 0.015 + side * w, dir * 0.075 + side * w * 1.2 + Vector3(0, top * 0.72, 0), dir * 0.075 - side * w * 1.2 + Vector3(0, top * 0.72, 0)]
		var cols := [0.62, 0.62, 0.88, 0.88]
		var tip := dir * (0.17 if ear else 0.2) + Vector3(0, top * (0.78 if ear else 0.88), 0)
		if ear:   # the seed head hangs over in a fat drop
			pts.append_array([dir * 0.13 + side * 0.017 + Vector3(0, top, 0), dir * 0.13 - side * 0.017 + Vector3(0, top, 0), tip])
			cols.append_array([1.0, 1.0, 0.95])
		else:
			pts.append(tip)
			cols.append(1.0)
		var i0 := buf.v.size()
		for k in pts.size():
			var p: Vector3 = pts[k]
			buf.v.append(p); buf.n.append((Vector3.UP + dir * 0.5).normalized())
			buf.c.append(Color(cols[k], cols[k], cols[k], 1.0 - clampf(p.y * 3.0, 0.0, 1.0)))
			buf.uv.append(Vector2(0, p.y)); buf.uv2.append(m2)
		b._face(buf, i0, i0 + 1, i0 + 2); b._face(buf, i0, i0 + 2, i0 + 3)
		if ear:
			b._face(buf, i0 + 3, i0 + 2, i0 + 4); b._face(buf, i0 + 3, i0 + 4, i0 + 5); b._face(buf, i0 + 5, i0 + 4, i0 + 6)
		else:
			b._face(buf, i0 + 3, i0 + 2, i0 + 4)

static func _balak(b: MB) -> void:
	# trampled yard with sawdust
	b.cyl(0.85, 0.9, 0.012, 0.95, 0, 1.25, Color(0.62, 0.5, 0.34), MB.COL, 11)
	b.cyl(0.36, 0.42, 0.016, 0.62, 0, 1.5, Color(0.88, 0.73, 0.48), MB.COL, 9)
	# pyramid of felled logs, cut ends toward the viewer, held by stakes
	for row in 3:
		for k in 4 - row:
			var x := 1.44 + k * 0.15 + row * 0.075
			var j := _w_h(row * 5 + k, 51) * 0.12
			_w_log(b, Vector3(x, 0.075 + row * 0.128, 0.1 + j * 0.5), Vector3(x, 0.075 + row * 0.128, 1.02 + j), 0.076 - 0.008 * _w_h(k, 52), W_BARK.lightened(0.1 * _w_h(k + row, 53)))
	for z: float in [0.3, 0.85]:
		_w_bar(b, Vector3(1.34, 0, z), Vector3(1.3, 0.34, z), 0.018, WD)
		_w_bar(b, Vector3(1.98, 0, z), Vector3(2.0, 0.28, z), 0.018, WD)
	# two-man saw biting through a log on trestles
	for x: float in [0.32, 0.86]:
		for s: float in [-1.0, 1.0]:
			_w_bar(b, Vector3(x, 0, 1.5 + s * 0.17), Vector3(x, 0.42, 1.5 - s * 0.08), 0.02, WD)
		_w_bar(b, Vector3(x, 0.14, 1.39), Vector3(x, 0.14, 1.61), 0.013, WD)
	_w_log(b, Vector3(0.1, 0.37, 1.5), Vector3(1.12, 0.37, 1.5), 0.085, W_BARK.lightened(0.08))
	_w_poly(b, PackedVector3Array([Vector3(0.6, 0.4, 1.16), Vector3(0.6, 0.47, 1.16), Vector3(0.6, 0.5, 1.5), Vector3(0.6, 0.47, 1.84), Vector3(0.6, 0.4, 1.84), Vector3(0.6, 0.36, 1.5)]), W_STEEL, MB.LEAF, Vector3(1, 0, 0))
	for z: float in [1.15, 1.85]:
		_w_bar(b, Vector3(0.6, 0.4, z), Vector3(0.6, 0.6, z), 0.016, WL)
	# chopping stump with an axe, split billets and chips
	b.lathe(PackedVector2Array([Vector2(0.17, 0), Vector2(0.125, 0.07), Vector2(0.115, 0.2)]), 1.68, 0, 1.42, W_BARK, MB.WOOD, 9)
	_w_disc(b, Vector3(1.68, 0.204, 1.42), Vector3.UP, 0.1, WL.lightened(0.14), MB.COL, 9)
	_w_disc(b, Vector3(1.68, 0.208, 1.42), Vector3.UP, 0.05, WL.darkened(0.06), MB.COL, 7)
	_w_bar(b, Vector3(1.66, 0.24, 1.42), Vector3(1.88, 0.5, 1.36), 0.014, WM)
	b.extrude(PackedVector2Array([Vector2(-0.03, 0.0), Vector2(0.035, 0.035), Vector2(0.07, -0.01), Vector2(0.0, -0.1)]), 0.026, 1.66, 0.27, 1.42, W_STEEL, MB.COL)
	for k in 5:
		_w_log(b, Vector3(1.78 + 0.05 * (k % 2), 0.04 + 0.06 * (k / 3), 1.6 + 0.075 * (k % 3)), Vector3(1.94, 0.04 + 0.06 * (k / 3), 1.62 + 0.075 * (k % 3)), 0.035, W_BARK.lightened(0.12), WL.lightened(0.1))
	for k in 14:
		var a := _w_h(k, 61) * TAU
		var r := 0.12 + 0.55 * _w_h(k, 62)
		b.box(0.05, 0.012, 0.025, 0.95 + cos(a) * r, 0.014, 1.45 + sin(a) * r * 0.8, WL.lightened(0.22), MB.COL, Vector3(0, a * 3.0, 0))
	for k in 5:
		_w_blades(b, [0.08, 1.93, 1.2, 0.1, 1.95][k], 0, [1.15, 1.25, 1.95, 1.93, 1.9][k], 5, 0.14, k + 90)
	# sawn planks drying on stickers under the shed
	var px := 0.66
	var pz := 0.62
	for k in 4 + LV:
		if k % 2 == 0:
			for s: float in [-0.35, 0.35]:
				b.box(0.03, 0.02, 0.42, px + s, 0.045 * k, pz, WD, MB.WOOD)
		_w_planks(b, px - 0.46, px + 0.46, pz - 0.2, pz + 0.2, 0.045 * k + 0.045, 3, true, WL.lightened(0.1), 0.024, 0.09)
	if LV < 3:
		# lean-to shed: forked posts, bamboo rafters and an attap roof
		for x: float in [0.12, 0.68, 1.22]:
			b.cyl(0.026, 0.032, 0.98, x, 0, 0.16, WD, MB.WOOD, 5)
			b.cyl(0.026, 0.032, 0.72, x, 0, 1.02, WD, MB.WOOD, 5)
			_w_bar(b, Vector3(x, 0.99, 0.08), Vector3(x, 0.68, 1.12), 0.018, BAMBOO)
		_w_bar(b, Vector3(0.04, 0.73, 1.02), Vector3(1.3, 0.73, 1.02), 0.022, WM)
		_w_bar(b, Vector3(0.04, 0.97, 0.16), Vector3(1.3, 0.97, 0.16), 0.022, WM)
		var under := Vector3(0.67, -40, 0.6)
		var rows := []
		for r in 4:   # drooping attap in three overlapping courses
			var t := r / 3.0
			var row := PackedVector3Array()
			for k in 6:
				row.append(Vector3(-0.02 + 1.38 * k / 5.0, 0.7 + 0.35 * pow(t, 0.9) - 0.02 * _w_h(k, r), 1.2 - 1.16 * t))
			rows.append(row)
		_w_skin(b, rows, [_th(0).darkened(0.12), _th(0), _th(1)], MB.THATCH, under, under)
		var low := PackedVector3Array()
		for p: Vector3 in rows[0]:
			low.append(p - Vector3(0, 0.05, 0))
		_w_skin(b, [low, rows[0]], [_th(0).darkened(0.5)], MB.COL, Vector3(0.67, 0.7, 0), Vector3(0.67, 0.7, 0))
		b.extrude(PackedVector2Array([Vector2(-1.2, 0.0), Vector2(-1.2, -0.05), Vector2(-0.04, 0.29), Vector2(-0.04, 0.345)]), 0.02, 1.36, 0.7, 0, _th(0).darkened(0.45), MB.COL, Vector3(0, PI * 0.5, 0))
		_w_bar(b, Vector3(-0.04, 1.06, 0.05), Vector3(1.38, 1.06, 0.05), 0.024, WD, 5, -1.0, MB.WOOD, true)
	if LV < 3:
		_w_lantern(b, 1.3, 0.7, 1.25, 0.05, Color(1.0, 0.7, 0.3))
	if LV >= 2:
		# tool wall and an ox cart loaded with logs
		if LV == 2:
			b.box(1.16, 0.62, 0.03, 0.67, 0.1, 0.14, WM, MB.WOOD)
		for k in 3:
			_w_bar(b, Vector3(0.35 + k * 0.22, 0.4, 0.18), Vector3(0.35 + k * 0.22, 0.62, 0.18), 0.012, WL)
			b.box(0.09, 0.06, 0.015, 0.38 + k * 0.22, 0.6, 0.18, W_STEEL)
		_w_cart(b, 0.42, 1.98 - 0.16, 0.0, 0.8)
		for k in 3:
			_w_log(b, Vector3(0.12, 0.215 + (0.075 if k == 2 else 0.0), 1.77 + (k * 0.085 if k < 2 else 0.042)), Vector3(0.76, 0.215 + (0.075 if k == 2 else 0.0), 1.77 + (k * 0.085 if k < 2 else 0.042)), 0.042)
		Props.pelita(b, 1.9, 1.9, 0.6)
	if LV >= 3:
		# the sawmill: a tall open hall on braced ironwood posts over the saw pit
		for x: float in [0.1, 0.67, 1.24]:
			for z: float in [0.12, 1.14]:
				b.box(0.075, 0.05, 0.075, x, 0, z, W_STONE)
				b.box(0.055, 0.98, 0.055, x, 0.04, z, WD, MB.WOOD)
			b.box(0.045, 0.05, 1.16, x, 0.9, 0.63, WM, MB.WOOD)
		for z: float in [0.12, 1.14]:
			b.box(1.3, 0.055, 0.05, 0.67, 0.96, z, WM, MB.WOOD)
			for s: float in [-1.0, 1.0]:
				_w_bar(b, Vector3(0.67 + s * 0.57, 0.68, z), Vector3(0.67 + s * 0.34, 0.96, z), 0.017, WM)
				_w_bar(b, Vector3(0.67, 0.68, z), Vector3(0.67 + s * 0.22, 0.96, z), 0.017, WM)
		b.box(1.2, 0.5, 0.03, 0.67, 0.06, 0.1, WM, MB.WOOD)
		_w_gable(b, 1.62, 0.5, 1.36, 0.67, 0.98, 0.63, 1, false, 0.12)
		# raised smoke vent with its own little roof
		b.box(0.62, 0.12, 0.3, 0.67, 1.38, 0.63, WM.darkened(0.1), MB.WOOD)
		_w_gable(b, 0.86, 0.2, 0.52, 0.67, 1.48, 0.63, 0, false, 0.06, false)
		_w_bud(b, 0.67, 1.67, 0.63, 0.9)
		b.box(1.4, 0.05, 0.02, 0.67, 0.935, 1.18, ROYAL.darkened(0.1), MB.GOLD)
		# upright frame saw ripping a baulk
		for x: float in [0.46, 0.86]:
			b.box(0.035, 0.66, 0.035, x, 0.2, 0.98, RED.darkened(0.25), MB.WOOD)
		b.box(0.46, 0.035, 0.04, 0.66, 0.84, 0.98, RED.darkened(0.25), MB.WOOD)
		b.box(0.06, 0.6, 0.012, 0.66, 0.24, 0.985, W_STEEL, MB.GOLD)
		_w_lantern(b, 0.12, 0.9, 1.2, 0.045, Color(1.0, 0.7, 0.3))
		# crane lifting a log
		_w_bar(b, Vector3(1.3, 0, 1.2), Vector3(1.3, 1.2, 1.2), 0.03, WD, 6, 0.022)
		_w_bar(b, Vector3(1.3, 0.8, 1.2), Vector3(1.74, 1.32, 0.98), 0.02, WM)
		_w_rope(b, Vector3(1.3, 1.18, 1.2), Vector3(1.74, 1.32, 0.98), 0.0)
		_w_bar(b, Vector3(1.74, 1.32, 0.98), Vector3(1.74, 0.86, 0.98), 0.007, W_ROPE, 3, -1.0, MB.COL)
		_w_log(b, Vector3(1.74, 0.8, 0.62), Vector3(1.74, 0.8, 1.32), 0.06)
		Props.banner(b, 1.93, 0.12, 1.2, Color(0.3, 0.55, 0.34))

static func _jeti(b: MB) -> void:
	# fisherman's hut on the shore; the water lies toward +z
	_house(b, 0.85, 0.62, 1.0, 0.72, 0.3, 0.42, 0.46, Color(0.7, 0.6, 0.44), _th(0), false, 0.08, MB.WOOD)
	_door(b, 0.85, 0.35, 0.98, 0.18, 0.3)
	_window(b, 1.35, 0.46, 0.6, 0.18, 0.16, true)
	# plank walkway out over the water on kelong piles
	_w_planks(b, 0.65, 1.35, 1.0, 2.9, 0.23, 15, true, Color(0.6, 0.46, 0.31), 0.035, 0.07)
	for s: float in [0.72, 1.28]:
		b.box(0.045, 0.05, 1.9, s, 0.145, 1.95, WD, MB.WOOD)
	for k in 5:
		var z := 1.12 + k * 0.42
		_w_pile(b, 0.66, z, -0.6, 0.23 + [0.2, 0.05, 0.28, 0.08, 0.34][k], 0.034, k % 2 == 0)
		_w_pile(b, 1.36, z, -0.6, 0.23 + [0.04, 0.26, 0.06, 0.24, 0.3][k], 0.034, k % 2 == 1)
		if k < 4:
			_w_bar(b, Vector3(1.37, -0.25, z), Vector3(1.37, 0.12, z + 0.42), 0.014, WD)
	# salted fish drying on a rack
	for z: float in [1.08, 1.86]:
		for s: float in [-1.0, 1.0]:
			_w_bar(b, Vector3(0.24 + s * 0.13, 0, z), Vector3(0.24 - s * 0.03, 0.62, z), 0.014, WD)
	for y: float in [0.36, 0.58]:
		_w_bar(b, Vector3(0.24, y, 1.0), Vector3(0.24, y, 1.94), 0.01, BAMBOO, 4, -1.0, MB.COL)
		for k in 6:
			_w_fish(b, 0.255, y, 1.13 + k * 0.135 + (0.05 if y < 0.5 else 0.0), 0.15 + 0.03 * _w_h(k, 3), [Color(0.72, 0.79, 0.85), Color(0.88, 0.66, 0.5), Color(0.6, 0.72, 0.78)][k % 3])
	# net drying on poles beside the hut
	for z: float in [1.2, 1.92]:
		_w_bar(b, Vector3(1.78, 0, z), Vector3(1.78, 0.74, z), 0.017, WD, 5)
	_w_net(b, Vector3(1.78, 0.72, 1.18), Vector3(1.78, 0.72, 1.94), 0.52, Vector3(0.1, 0, 0))
	for k in 4:
		_w_disc(b, Vector3(1.875, 0.17, 1.25 + k * 0.2), Vector3(1, 0, 0), 0.026, Color(0.9, 0.45, 0.25), MB.LEAF, 6)
	# lobster pots, a full basket, a tray of sprats, oars against the wall and a rope coil
	for k in 2:
		b.lathe(PackedVector2Array([Vector2(0.1, 0), Vector2(0.11, 0.1), Vector2(0.085, 0.16), Vector2(0.03, 0.18)]), 1.64 + k * 0.16, 0, 0.5 + k * 0.26, Color(0.75, 0.6, 0.37), MB.WEAVE, 8)
	Props.basket(b, 0.76, 0.24, 1.78, Color(0.68, 0.77, 0.84))
	for k in 3:
		_w_fish(b, 0.73 + k * 0.03, 0.36, 1.72 + k * 0.03, 0.1, Color(0.78, 0.85, 0.9), true)
	_w_tray(b, 1.62, 0.03, 0.98, 0.14, Color(0.8, 0.82, 0.8))
	_w_oar(b, Vector3(1.42, 0.0, 0.92), Vector3(1.4, 0.62, 0.86))
	_w_oar(b, Vector3(1.48, 0.0, 0.84), Vector3(1.4, 0.58, 0.74))
	_w_coil(b, 1.22, 0.235, 2.72, 0.07)
	# rods propped at the end of the jetty
	for s: float in [0.0, 1.0]:
		_w_bar(b, Vector3(1.32 - s * 0.64, 0.24, 2.8), Vector3(1.55 - s * 1.05, 0.66, 3.2), 0.01, BAMBOO, 3, 0.004, MB.COL)
		_w_bar(b, Vector3(1.55 - s * 1.05, 0.66, 3.2), Vector3(1.58 - s * 1.1, -0.06, 3.26), 0.003, LIME, 3, -1.0, MB.COL)
	Props.pelita(b, 1.3, 2.84, 0.62)
	b.at(1.72, -0.1, 2.42, 0.12)
	_w_boat(b)
	_w_oar(b, Vector3(-0.05, 0.12, 0.35), Vector3(0.09, 0.12, -0.4))
	b.reset()
	_w_rope(b, Vector3(1.38, 0.35, 2.8), Vector3(1.72, 0.12, 3.0), 0.06)
	for k in 4:
		_w_blades(b, [0.1, 1.9, 0.12, 1.92][k], 0, [0.3, 0.25, 0.9, 1.05][k], 5, 0.15, k + 120)
	if LV == 1:
		return
	# --- level 2: a cross-deck at the head, a second boat, more fish and lamps
	_w_planks(b, 0.16, 0.65, 2.2, 2.9, 0.23, 6, true, Color(0.6, 0.46, 0.31), 0.035, 0.05)
	for p: Vector2 in [Vector2(0.2, 2.25), Vector2(0.2, 2.86), Vector2(0.42, 2.88)]:
		_w_pile(b, p.x, p.y, -0.6, 0.36, 0.034, true)
	b.at(0.12, -0.1, 1.95, -0.16)
	_w_boat(b, Color(0.24, 0.5, 0.52), Color(0.93, 0.8, 0.45), 0.85, 0.3)
	b.reset()
	_w_tray(b, 0.36, 0.25, 2.42, 0.13, Color(0.86, 0.62, 0.45))
	Props.basket(b, 0.34, 0.235, 2.72, Color(0.9, 0.5, 0.35))
	Props.barrel(b, 1.68, 0, 0.24)
	# fish-shaped shop sign over the door
	b.box(0.36, 0.13, 0.02, 0.85, 0.72, 1.06, Color(0.2, 0.5, 0.55), MB.WOOD)
	_w_poly(b, PackedVector3Array([Vector3(0.72, 0.79, 1.075), Vector3(0.8, 0.83, 1.075), Vector3(0.9, 0.785, 1.075), Vector3(0.96, 0.83, 1.075), Vector3(0.96, 0.75, 1.075), Vector3(0.9, 0.785, 1.075), Vector3(0.8, 0.75, 1.075)]), Color(0.95, 0.85, 0.5), MB.LEAF, Vector3(0, 0, 1))
	_w_lantern(b, 0.3, 0.68, 1.12, 0.045, Color(1.0, 0.7, 0.3))
	_w_lantern(b, 1.42, 0.7, 1.12, 0.045, Color(1.0, 0.7, 0.3))
	if LV == 2:
		Props.pelita(b, 0.22, 2.84, 0.62)
		return
	# --- level 3: a roofed landing stage, painted piles, a sailing perahu and bunting
	for x: float in [0.7, 1.3]:
		for z: float in [2.12, 2.82]:
			b.box(0.045, 0.66, 0.045, x, 0.23, z, RED.darkened(0.1), MB.WOOD)
			b.box(0.055, 0.03, 0.055, x, 0.78, z, ROYAL, MB.GOLD)
	b.box(0.7, 0.05, 0.04, 1.0, 0.86, 2.82, WM, MB.CARVE)
	b.box(0.04, 0.05, 0.76, 1.3, 0.86, 2.47, WM, MB.CARVE)
	_w_pyr(b, 1.0, 0.34, 1.06, 1.0, 0.9, 2.47, _th(1), MB.SHINGLE, 0.0, 0.4, 0.09)
	_w_bud(b, 1.0, 1.23, 2.47, 1.1)
	_w_lantern(b, 1.42, 0.86, 2.94, 0.05)
	_w_lantern(b, 0.58, 0.86, 2.94, 0.05)
	# furled sail and mast on the big perahu
	b.at(1.72, -0.1, 2.42, 0.12)
	_w_bar(b, Vector3(0, 0.05, 0.12), Vector3(0, 1.05, 0.08), 0.018, WD, 5, 0.012)
	b.sway = 0.15
	_w_poly(b, PackedVector3Array([Vector3(0.02, 1.0, 0.08), Vector3(0.05, 0.62, -0.1), Vector3(0.03, 0.22, -0.42), Vector3(0.02, 0.24, 0.1)]), Color(0.95, 0.86, 0.66), MB.LEAF, Vector3(1, 0, 0))
	_w_poly(b, PackedVector3Array([Vector3(0.02, 0.62, 0.3), Vector3(0.05, 0.42, 0.24), Vector3(0.02, 0.2, 0.5)]), RED, MB.LEAF, Vector3(1, 0, 0))
	b.sway = 0.0
	_w_pennant(b, 0, 1.12, 0.08, Vector3(0, 0, -1), 0.24, 0.09, RED)
	b.reset()
	_w_bunting(b, Vector3(0.24, 0.62, 1.94), Vector3(0.7, 0.86, 2.82), 5, [RED, ROYAL, TEAL], 0.08, 0.05)
	Props.crate(b, 0.52, 0.235, 2.7, 0.16)
	_w_ming(b, 0.5, 0.235, 2.42, 0.7)
	Props.banner(b, 0.12, 0.2, 1.25, TEAL)

static func _pemburu(b: MB) -> void:
	_house(b, 0.78, 0.72, 1.05, 0.85, 0.12, 0.46, 0.55, Color(0.46, 0.36, 0.26), Color(0.44, 0.4, 0.3).lerp(_th(1), 0.0 if LV == 1 else 0.7), false, 0.1, MB.WOOD)
	_door(b, 0.78, 0.17, 1.145, 0.2, 0.34)
	_window(b, 1.305, 0.3, 0.7, 0.18, 0.18, true)
	# bare earth yard, log step and fern clumps from the jungle's edge
	b.cyl(0.62, 0.68, 0.01, 1.2, 0, 1.5, Color(0.5, 0.4, 0.28), MB.COL, 11)
	_w_log(b, Vector3(0.6, 0.05, 1.26), Vector3(0.96, 0.05, 1.26), 0.055)
	for k in 8:
		_w_blades(b, [0.08, 0.1, 1.55, 1.92, 0.14, 1.93, 1.9, 0.62][k], 0, [0.3, 1.0, 0.2, 0.5, 1.92, 1.25, 1.93, 1.95][k], 6, 0.2, k + 140, Color(0.32, 0.54, 0.24), 0.06)
	# stag's antlers on a board hung from the eave over the door
	b.box(0.17, 0.15, 0.02, 0.78, 0.5, 1.43, WM, MB.WOOD)
	b.sph(0.045, 0.78, 0.6, 1.46, LIME, MB.COL, Vector3(0.8, 1.2, 0.6), 6, 4)
	for s: float in [-1.0, 1.0]:
		b.tube(PackedVector3Array([Vector3(0.78 + s * 0.02, 0.64, 1.46), Vector3(0.78 + s * 0.13, 0.7, 1.48), Vector3(0.78 + s * 0.2, 0.8, 1.48), Vector3(0.78 + s * 0.17, 0.92, 1.49)]), 0.018, LIME, MB.COL, 4, 0.005)
		for q: Array in [[0.12, 0.7, 0.11, 0.82], [0.19, 0.78, 0.28, 0.85]]:
			_w_bar(b, Vector3(0.78 + s * float(q[0]), q[1], 1.48), Vector3(0.78 + s * float(q[2]), q[3], 1.49), 0.012, LIME, 3, 0.003, MB.COL)
	# deer hide laced onto a frame
	var fx := 1.68
	for s: float in [-1.0, 1.0]:
		_w_bar(b, Vector3(fx + s * 0.25, 0, 0.98), Vector3(fx + s * 0.25, 0.74, 0.86), 0.017, WD, 5)
	for y: float in [0.1, 0.68]:
		_w_bar(b, Vector3(fx - 0.3, y, 0.98 - y * 0.16), Vector3(fx + 0.3, y, 0.98 - y * 0.16), 0.014, WM)
	_w_pelt(b, Vector3(fx, 0.39, 0.93), 0.24, Color(0.78, 0.56, 0.32), false)
	# rack of spears and blowpipes
	for x: float in [0.1, 0.5]:
		_w_bar(b, Vector3(x, 0, 1.42), Vector3(x, 0.5, 1.42), 0.017, WD)
	for y: float in [0.24, 0.47]:
		_w_bar(b, Vector3(0.06, y, 1.43), Vector3(0.54, y, 1.43), 0.012, WM)
	for k in 4:
		var p1 := Vector3(0.17 + k * 0.085, 0.72 + 0.05 * (k % 2), 1.38)
		if k == 3:
			_w_bar(b, Vector3(0.43, 0, 1.52), Vector3(0.43, 0.84, 1.36), 0.013, BAMBOO, 5, -1.0, MB.COL)   # blowpipe (sumpit)
			_w_bar(b, Vector3(0.43, 0.1, 1.51), Vector3(0.43, 0.16, 1.5), 0.02, RED, 5, -1.0, MB.COL)
		else:
			_w_spear(b, Vector3(p1.x, 0, 1.52), p1)
	# campfire with a pot, log seat and drying meat
	_w_fire(b, 1.32, 1.58, 0.95)
	for k in 3:
		var a := TAU * k / 3.0 + 0.9
		_w_bar(b, Vector3(1.32 + cos(a) * 0.2, 0, 1.58 + sin(a) * 0.2), Vector3(1.32, 0.52, 1.58), 0.012, WD)
	_w_bar(b, Vector3(1.32, 0.5, 1.58), Vector3(1.32, 0.33, 1.58), 0.004, W_IRON, 3, -1.0, MB.COL)
	b.lathe(PackedVector2Array([Vector2(0.03, 0), Vector2(0.075, 0.035), Vector2(0.07, 0.09), Vector2(0.08, 0.1)]), 1.32, 0.23, 1.58, W_IRON.darkened(0.3), MB.COL, 8)
	_w_log(b, Vector3(0.78, 0.055, 1.74), Vector3(1.06, 0.055, 1.86), 0.055)
	# bamboo cage trap with a jungle fowl inside
	b.box(0.26, 0.02, 0.2, 1.76, 0, 1.62, WM, MB.WOOD)
	b.box(0.27, 0.02, 0.21, 1.76, 0.19, 1.62, Color(0.86, 0.73, 0.47), MB.PANDAN)
	for k in 5:
		_w_bar(b, Vector3(1.64 + k * 0.06, 0.02, 1.715), Vector3(1.64 + k * 0.06, 0.19, 1.715), 0.007, BAMBOO, 3, -1.0, MB.COL)
		_w_bar(b, Vector3(1.885, 0.02, 1.53 + k * 0.045), Vector3(1.885, 0.19, 1.53 + k * 0.045), 0.007, BAMBOO, 3, -1.0, MB.COL)
	b.sph(0.05, 1.76, 0.075, 1.62, Color(0.75, 0.32, 0.14), MB.COL, Vector3(1.3, 0.85, 0.8), 6, 4)
	b.sph(0.024, 1.83, 0.13, 1.63, Color(0.9, 0.6, 0.2), MB.COL, Vector3.ONE, 5, 3)
	if LV == 1:
		return
	# --- level 2: smoking rack, archery butt, trophy skulls and lanterns
	for p: Vector2 in [Vector2(1.52, 1.86), Vector2(1.92, 1.86), Vector2(1.52, 1.98), Vector2(1.92, 1.98)]:
		_w_bar(b, Vector3(p.x, 0, p.y), Vector3(p.x, 0.42, p.y - 0.02), 0.014, WD)
	_w_bar(b, Vector3(1.48, 0.42, 1.9), Vector3(1.96, 0.42, 1.9), 0.013, WM)
	for k in 5:
		b.extrude(PackedVector2Array([Vector2(-0.025, 0), Vector2(0.025, 0), Vector2(0.038, -0.1), Vector2(0, -0.15), Vector2(-0.038, -0.1)]), 0.025, 1.56 + k * 0.08, 0.41, 1.9, Color(0.68, 0.24, 0.16).darkened(0.12 * (k % 2)), MB.COL)
	b.box(0.36, 0.05, 0.07, 1.72, 0.015, 1.92, Color(1.0, 0.42, 0.12), MB.FIRE)
	b.at(0.24, 0, 1.78, 0.25)
	for s: float in [-1.0, 1.0]:
		_w_bar(b, Vector3(s * 0.12, 0, 0.03), Vector3(s * 0.04, 0.5, -0.03), 0.015, WD)
	b.cyl(0.165, 0.165, 0.06, 0, 0.28, -0.02, W_STRAW, MB.THATCH, 12, Vector3(PI * 0.5 - 0.12, 0, 0))
	for k in 3:
		_w_disc(b, Vector3(0, 0.285 + k * 0.0006, 0.046 + k * 0.004), Vector3(0, 0.12, 1).normalized(), 0.13 - k * 0.045, [LIME, Color(0.2, 0.4, 0.6), RED][k], MB.COL, 10)
	for k in 2:
		_w_bar(b, Vector3(0.02 - k * 0.07, 0.31 - k * 0.06, 0.05), Vector3(0.05 - k * 0.07, 0.35 - k * 0.06, 0.26), 0.006, WL, 3, -1.0, MB.COL)
	b.reset()
	for k in 2:   # boar skulls on the door posts
		b.sph(0.038, 0.42 + k * 0.72, 0.55, 1.43, LIME, MB.COL, Vector3(0.9, 1.3, 0.7), 6, 4)
		for s: float in [-1.0, 1.0]:
			_w_bar(b, Vector3(0.42 + k * 0.72 + s * 0.02, 0.52, 1.45), Vector3(0.42 + k * 0.72 + s * 0.045, 0.56, 1.47), 0.008, LIME.lightened(0.3), 3, 0.002, MB.COL)
	_w_lantern(b, 1.44, 0.68, 1.32, 0.045, Color(1.0, 0.66, 0.28))
	_w_lantern(b, 0.14, 0.68, 1.32, 0.045, Color(1.0, 0.66, 0.28))
	if LV == 2:
		return
	# --- level 3: a jungle lookout, a tiger skin, a war drum and carved boards
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			b.cyl(0.02, 0.028, 1.72, 1.7 + sx * 0.18, 0, 0.32 + sz * 0.18, Color(0.55, 0.44, 0.28), MB.WOOD, 5)
	for y: float in [0.1, 0.6]:
		_w_bar(b, Vector3(1.52, y, 0.51), Vector3(1.88, y + 0.45, 0.51), 0.013, WM)
		_w_bar(b, Vector3(1.88, y, 0.51), Vector3(1.52, y + 0.45, 0.51), 0.013, WM)
		_w_bar(b, Vector3(1.89, y, 0.5), Vector3(1.89, y + 0.45, 0.14), 0.013, WM)
	_w_planks(b, 1.44, 1.96, 0.06, 0.58, 1.2, 5, true, WM)
	for s in 2:
		b.box(0.48 if s == 0 else 0.018, 0.2, 0.018 if s == 0 else 0.48, 1.7 + (0.0 if s == 0 else 0.23), 1.21, 0.32 + (0.23 if s == 0 else 0.0), Color(0.86, 0.73, 0.47), MB.PANDAN)
	_w_pyr(b, 0.74, 0.32, 0.74, 1.7, 1.68, 0.32, _th(1), MB.SHINGLE, 0.0, 0.35, 0.06)
	_w_bud(b, 1.7, 1.99, 0.32)
	_w_ladder(b, Vector3(1.99, 0.0, 0.34), Vector3(1.95, 1.22, 0.32), Vector3(0, 0, 0.06), 7)
	b.at(1.33, 0.36, 0.26, PI * 0.5)
	_w_pelt(b, Vector3(0, 0.1, 0.02), 0.2, Color(0.93, 0.56, 0.17), true)
	b.reset()
	_w_drum(b, 0.28, 0.0, 1.24, 0.1, 0.24, RED.darkened(0.15))
	b.box(1.05, 0.045, 0.02, 0.78, 0.565, 1.2, ROYAL.darkened(0.08), MB.GOLD)
	_w_bunting(b, Vector3(0.12, 0.62, 1.42), Vector3(0.12, 0.3, 1.95), 3, [LIME, W_STRAW], 0.05, 0.03)
	Props.banner(b, 0.12, 0.15, 1.35, RED)

static func _hen(b: MB, x: float, z: float, ry: float, col: Color) -> void:
	b.at(x, 0, z, ry)
	b.sph(0.052, 0, 0.078, 0, col, MB.COL, Vector3(0.8, 0.85, 1.15), 6, 4)
	b.sph(0.027, 0, 0.14, 0.05, col.lightened(0.05), MB.COL, Vector3.ONE, 5, 3)
	b.box(0.01, 0.03, 0.03, 0, 0.158, 0.045, RED)
	_w_poly(b, PackedVector3Array([Vector3(0, 0.08, -0.03), Vector3(0, 0.135, -0.05), Vector3(0, 0.145, -0.095), Vector3(0, 0.08, -0.08)]), col.darkened(0.3), MB.LEAF, Vector3(1, 0, 0))
	_w_bar(b, Vector3(0, 0.138, 0.072), Vector3(0, 0.132, 0.098), 0.009, Color(0.95, 0.72, 0.2), 3, 0.001, MB.COL)
	for s: float in [-0.018, 0.018]:
		_w_bar(b, Vector3(s, 0, 0.005), Vector3(s, 0.05, 0), 0.005, Color(0.9, 0.65, 0.2), 3, -1.0, MB.COL)
	b.reset()

static func _kandang(b: MB) -> void:
	b.quad(1.76, 1.76, 1.0, 0.01, 1.0, Color(0.6, 0.49, 0.34))
	b.cyl(0.42, 0.46, 0.014, 0.95, 0, 1.38, Color(0.68, 0.56, 0.39), MB.COL, 11)
	# woven bamboo fence with a gate gap at the front
	var fc := Color(0.86, 0.74, 0.48) if LV < 3 else Color(0.66, 0.43, 0.26)
	_w_wattle(b, Vector2(0.1, 0.1), Vector2(1.9, 0.1), 0.26, fc)
	_w_wattle(b, Vector2(0.1, 0.1), Vector2(0.1, 1.9), 0.26, fc)
	_w_wattle(b, Vector2(1.9, 0.1), Vector2(1.9, 1.9), 0.26, fc)
	_w_wattle(b, Vector2(0.1, 1.9), Vector2(0.72, 1.9), 0.26, fc)
	_w_wattle(b, Vector2(1.28, 1.9), Vector2(1.9, 1.9), 0.26, fc)
	# byre: open front, woven back wall, straw bed
	var top := 0.0 if LV < 3 else 0.16
	for x: float in [0.22, 1.12]:
		b.cyl(0.026, 0.032, 0.66 + top, x, 0, 0.24, WD, MB.WOOD, 5)
		b.cyl(0.026, 0.032, 0.6 + top, x, 0, 0.86, WD, MB.WOOD, 5)
	b.box(0.9, 0.5, 0.025, 0.67, 0.02, 0.22, Color(0.72, 0.6, 0.4), MB.PANDAN)
	b.box(0.025, 0.3, 0.6, 0.2, 0.02, 0.55, Color(0.72, 0.6, 0.4), MB.PANDAN)
	_w_bar(b, Vector3(0.14, 0.61 + top, 0.86), Vector3(1.2, 0.61 + top, 0.86), 0.02, WM)
	_w_gable(b, 1.22, 0.36 + top * 0.6, 0.98, 0.67, 0.6 + top, 0.54, 1, false, 0.04 + top * 0.5, LV >= 2)
	_w_lantern(b, 1.18, 0.6 + top, 1.07, 0.045, Color(1.0, 0.7, 0.3))
	b.sph(0.26, 0.6, 0.02, 0.55, W_STRAW, MB.THATCH, Vector3(1.4, 0.4, 0.9), 9, 4, 0.25, 4)
	# haystack round a pole
	b.lathe(PackedVector2Array([Vector2(0.17, 0), Vector2(0.2, 0.12), Vector2(0.15, 0.3), Vector2(0.03, 0.48)]), 1.66, 0, 0.32, W_STRAW, MB.THATCH, 9, Vector3.ZERO, 0.35)
	_w_bar(b, Vector3(1.66, 0.44, 0.32), Vector3(1.66, 0.62, 0.32), 0.014, WD)
	# hollowed-log trough
	b.extrude(PackedVector2Array([Vector2(-0.09, 0.12), Vector2(-0.05, 0), Vector2(0.05, 0), Vector2(0.09, 0.12)]), 0.46, 1.72, 0.03, 0.9, WM, MB.WOOD)
	b.box(0.13, 0.01, 0.4, 1.72, 0.152, 0.9, Color(0.62, 0.7, 0.32), MB.THATCH)
	# hen coop on stilts with a little ramp
	var cx := 0.38
	var cz := 1.52
	for sx: float in [-0.13, 0.13]:
		for sz: float in [-0.12, 0.12]:
			_w_bar(b, Vector3(cx + sx, 0, cz + sz), Vector3(cx + sx, 0.24, cz + sz), 0.014, WD)
	b.box(0.34, 0.2, 0.3, cx, 0.22, cz, Color(0.78, 0.64, 0.42), MB.PANDAN)
	b.box(0.36, 0.02, 0.32, cx, 0.21, cz, WD, MB.WOOD)
	b.box(0.012, 0.13, 0.11, cx + 0.172, 0.235, cz, Color(0.2, 0.15, 0.11))
	_w_gable(b, 0.46, 0.17, 0.44, cx, 0.42, cz, 0, false, 0.0, false)
	b.box(0.34, 0.012, 0.1, cx + 0.31, 0.11, cz, WL, MB.WOOD, Vector3(0, 0, -0.68))
	for k in 4:
		b.box(0.014, 0.012, 0.1, cx + 0.22 + k * 0.065, 0.2 - k * 0.053, cz, WD, MB.COL, Vector3(0, 0, -0.68))
	_hen(b, 1.0, 1.3, 0.5, Color(0.82, 0.48, 0.22))
	_hen(b, 1.42 if LV == 1 else 1.12, 1.15, 2.4, Color(0.95, 0.93, 0.87))
	_hen(b, 0.85, 1.72, 4.0, Color(0.36, 0.25, 0.2))
	_hen(b, 1.55 if LV == 1 else 1.08, 1.62, 1.2, Color(0.82, 0.48, 0.22))
	for k in 3:   # chicks
		b.sph(0.022, 1.08 + k * 0.05, 0.03, 1.45 + 0.05 * (k % 2), Color(0.98, 0.86, 0.35), MB.COL, Vector3(0.9, 1, 1.1), 5, 3)
	_w_goat(b, 1.36, 0.8, 0.5, Color(0.93, 0.85, 0.7))
	for k in 6:
		_w_blades(b, [0.05, 1.95, 0.6, 1.5, 1.95, 0.05][k], 0, [0.6, 0.5, 1.95, 1.95, 1.4, 1.2][k], 5, 0.13, k + 160)
	if LV == 1:
		return
	# --- level 2: muddy wallow with the buffalo, egg baskets, water jar and gate posts
	b.cyl(0.36, 0.4, 0.03, 1.5, 0, 1.42, Color(0.44, 0.34, 0.24), MB.COL, 12)
	b.cyl(0.3, 0.3, 0.006, 1.5, 0.03, 1.42, Color(0.46, 0.42, 0.34), MB.PADDY, 12)
	_buffalo(b, 1.5, 1.38, 0.5)
	_w_goat(b, 0.92, 0.98, -0.5, Color(0.42, 0.3, 0.22), 0.8)
	for s: float in [0.72, 1.28]:
		b.cyl(0.03, 0.036, 0.78, s, 0, 1.9, WD, MB.WOOD, 6)
	b.box(0.78, 0.045, 0.06, 1.0, 0.74, 1.9, WM, MB.WOOD)
	for s: float in [-1.0, 1.0]:   # buffalo horns over the gate
		b.tube(PackedVector3Array([Vector3(1.0 + s * 0.02, 0.8, 1.93), Vector3(1.0 + s * 0.12, 0.81, 1.93), Vector3(1.0 + s * 0.17, 0.9, 1.93)]), 0.02, Color(0.3, 0.27, 0.25), MB.COL, 4, 0.004)
	if LV == 2:
		_w_lantern(b, 1.16, 0.74, 1.94, 0.045, Color(1.0, 0.7, 0.3))
	Props.jar(b, 1.32, 0, 0.3 if LV == 2 else 0.5, Color(0.4, 0.3, 0.24))
	Props.basket(b, 0.2, 0, 1.08, Color(0.97, 0.93, 0.85))
	if LV == 2:
		return
	# --- level 3: lantern gate, hay loft, dovecote, milk jars and prize ribbons
	_w_gable(b, 0.98, 0.18, 0.36, 1.0, 0.79, 1.9, 0, false, 0.05, false)
	_w_bud(b, 1.0, 0.96, 1.9, 0.8)
	_w_lantern(b, 0.86, 0.74, 1.94, 0.04)
	_w_lantern(b, 1.14, 0.74, 1.94, 0.04)
	b.box(0.92, 0.12, 0.6, 0.67, 0.52, 0.52, W_STRAW, MB.THATCH)
	b.box(1.0, 0.035, 0.02, 0.67, 0.72, 0.89, ROYAL.darkened(0.08), MB.GOLD)
	var dx := 1.38
	var dz := 0.24
	_w_bar(b, Vector3(dx, 0, dz), Vector3(dx, 0.86, dz), 0.026, WD, 6)
	b.box(0.24, 0.22, 0.24, dx, 0.86, dz, Color(0.93, 0.87, 0.74), MB.PLASTER)
	b.box(0.29, 0.02, 0.29, dx, 0.85, dz, WD, MB.WOOD)
	for s in 2:
		b.box(0.07 if s == 0 else 0.012, 0.1, 0.012 if s == 0 else 0.07, dx + s * 0.122, 0.92, dz + 0.122 - s * 0.122, Color(0.2, 0.15, 0.12))
	_w_pyr(b, 0.42, 0.24, 0.42, dx, 1.08, dz, _th(1), MB.SHINGLE, 0.0, 0.3, 0.03, 0.02)
	_w_bud(b, dx, 1.31, dz, 0.7)
	for p: Vector3 in [Vector3(dx + 0.1, 0.9, dz + 0.16), Vector3(dx + 0.17, 0.9, dz - 0.02), Vector3(0.75, 1.2, 0.62)]:   # doves
		b.sph(0.032, p.x, p.y, p.z, Color(0.95, 0.95, 0.97), MB.COL, Vector3(0.8, 0.8, 1.3), 5, 4)
		b.sph(0.017, p.x, p.y + 0.03, p.z + 0.03, Color(0.95, 0.95, 0.97), MB.COL, Vector3.ONE, 4, 3)
	_hen(b, 0.62, 1.12, 1.0, Color(0.95, 0.93, 0.87))
	_w_bunting(b, Vector3(0.72, 0.72, 1.9), Vector3(0.38, 0.6, 1.6), 4, [RED, ROYAL, TEAL], 0.07, 0.05)
	Props.banner(b, 0.12, 0.12, 1.2, Color(0.85, 0.5, 0.2))

static func _kebun(b: MB, rng: RandomNumberGenerator) -> void:
	b.quad(2.92, 1.92, 1.5, 0.01, 1.0, Color(0.5, 0.39, 0.27))
	# raised beds; the paths between them (z = 0.55, 1.05, 1.55) stay clear for the pickers
	var under := Vector3(1.1, -40, 0.8)
	for r in 3:
		var z := 0.3 + r * 0.5
		var rows := [PackedVector3Array(), PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]
		for k in 6:
			var x := 0.1 + k * 0.408
			for q in 4:
				rows[q].append(Vector3(x, [0.01, 0.055, 0.055, 0.01][q], z + [-0.17, -0.09, 0.09, 0.17][q] * (1.0 + 0.16 * (_w_h(k + r * 7, q) - 0.5))))
		_w_skin(b, rows, [EARTH.darkened(0.25), Color(0.42, 0.31, 0.21), Color(0.47, 0.34, 0.23)], MB.COL, under, under)
		for c in 5:
			_w_vine(b, 0.28 + c * 0.42, z, 0.8 + 0.1 * rng.randf() + 0.05 * LV, rng.randi() % 500)
	# pepper drying on mats: black, red and white
	var mats := [Color(0.2, 0.15, 0.13), Color(0.78, 0.2, 0.13), Color(0.93, 0.88, 0.76)]
	for k in (2 if LV == 1 else 3):
		var mz := 0.85 + k * 0.38 if LV == 1 else 0.4 + k * 0.36
		b.box(0.52, 0.02, 0.32, 2.56, 0.05 if LV == 1 else 0.2, mz, Color(0.86, 0.73, 0.46), MB.PANDAN)
		b.box(0.4, 0.016, 0.21, 2.56, 0.07 if LV == 1 else 0.22, mz, mats[k], MB.COL)
		for s: float in [-0.2, 0.2]:
			for q: float in [-0.11, 0.11]:
				_w_bar(b, Vector3(2.56 + s, 0, mz + q), Vector3(2.56 + s, 0.05 if LV == 1 else 0.2, mz + q), 0.014, WD, 3)
	# harvest baskets and sacks by the gate
	Props.basket(b, 2.34, 0, 1.7, Color(0.8, 0.22, 0.14))
	_w_opensack(b, 2.6, 0, 1.64, Color(0.22, 0.17, 0.14))
	_w_opensack(b, 2.79, 0, 1.72, Color(0.8, 0.45, 0.16), 0.075)
	_w_hat(b, 2.45, 0.0, 1.8, 0.09)
	# low bamboo fence along the front and side
	for q: Array in [[0.06, 1.95, 1.15, 1.95], [1.85, 1.95, 2.94, 1.95], [2.95, 0.06, 2.95, 1.95]]:
		var p0 := Vector2(q[0], q[1])
		var p1 := Vector2(q[2], q[3])
		for h: float in [0.08, 0.17]:
			_w_bar(b, Vector3(p0.x, h, p0.y), Vector3(p1.x, h, p1.y), 0.011, BAMBOO, 4, -1.0, MB.COL)
		for k in 5:
			var p := p0.lerp(p1, k / 4.0)
			_w_bar(b, Vector3(p.x, 0, p.y), Vector3(p.x, 0.23, p.y), 0.015, BAMBOO.darkened(0.3), 4)
	for k in 5:   # lemongrass and turmeric along the path
		_w_blades(b, 0.2 + k * 0.2, 0, 1.8, 8, 0.24, k + 170, Color(0.55, 0.68, 0.3), 0.06)
	if LV == 1:
		_w_spice_tree(b, 2.56, 0.34, 0.85, 3, Color(0.95, 0.78, 0.35))   # nutmeg sapling
		return
	# --- level 2: drying shed over the trays, clove tree, lamps
	for x: float in [2.24, 2.88]:
		b.cyl(0.022, 0.028, 0.74, x, 0, 0.16, WD, MB.WOOD, 5)
		b.cyl(0.022, 0.028, 0.74, x, 0, 1.36, WD, MB.WOOD, 5)
	for x: float in [2.24, 2.88]:
		b.box(0.04, 0.04, 1.3, x, 0.7, 0.76, WM, MB.WOOD)
	_w_gable(b, 1.5, 0.32 if LV == 2 else 0.4, 0.92, 2.56, 0.73, 0.76, 1, true, 0.07)
	_w_lantern(b, 2.56, 0.74, 1.46, 0.045, Color(1.0, 0.7, 0.3))
	_w_bar(b, Vector3(2.24, 0.6, 1.36), Vector3(2.88, 0.6, 1.36), 0.012, WM)
	for k in 4:   # bunches of herbs hung to dry
		b.cyl(0.035, 0.01, 0.13, 2.32 + k * 0.13 + (0.05 if k > 1 else 0.0), 0.46, 1.36, [Color(0.4, 0.5, 0.2), Color(0.72, 0.25, 0.15), Color(0.62, 0.5, 0.2), Color(0.4, 0.5, 0.2)][k], MB.THATCH, 5)
	Props.pelita(b, 0.08, 1.86, 0.55)
	_w_opensack(b, 2.0, 0, 1.8, Color(0.93, 0.88, 0.76), 0.07)
	_w_bar(b, Vector3(2.2, 0.0, 1.62), Vector3(2.24, 0.72, 1.4), 0.012, WL)   # rake and hoe against the post
	b.box(0.14, 0.02, 0.02, 2.24, 0.71, 1.41, WD, MB.WOOD)
	if LV == 2:
		return
	# --- level 3: bamboo arbour over the vines, gilded gate, spice merchant's corner
	for r in 3:
		_w_bar(b, Vector3(0.14, 1.05, 0.3 + r * 0.5), Vector3(2.1, 1.05, 0.3 + r * 0.5), 0.015, BAMBOO, 4, -1.0, MB.COL)
	for c in 3:
		_w_bar(b, Vector3(0.28 + c * 0.84, 1.075, 0.14), Vector3(0.28 + c * 0.84, 1.075, 1.46), 0.015, BAMBOO, 4, -1.0, MB.COL)
	b.sway = 0.25
	for k in 60:   # creepers spreading over the arbour
		var on_row := k % 2 == 0
		var u := _w_h(k, 101)
		var p := Vector3(0.16 + 1.94 * u, 1.05, 0.3 + (k / 2 % 3) * 0.5) if on_row else Vector3(0.28 + (k / 2 % 3) * 0.84, 1.07, 0.16 + 1.3 * u)
		var a := _w_h(k, 102) * TAU
		var d := Vector3(cos(a), 0, sin(a)) * 0.075
		var sd := Vector3(-sin(a), 0, cos(a)) * 0.05
		var drop := Vector3(0, 0.1 * _w_h(k, 103), 0)
		_w_poly(b, PackedVector3Array([p + Vector3(0, 0.03, 0), p + d + sd - drop * 0.4, p + d * 1.9 - drop, p + d - sd - drop * 0.4]), Color(0.36, 0.56, 0.22).lightened(0.25 * _w_h(k, 104)), MB.LEAF, Vector3.UP)
	for k in 8:   # bougainvillea clusters
		var u := _w_h(k, 105)
		b.sph(0.045, 0.2 + 1.8 * u, 1.08, 0.3 + (k % 3) * 0.5, Color(0.9, 0.3, 0.55), MB.LEAF, Vector3(1.2, 0.7, 1.2), 5, 3, 0.4, k)
	b.sway = 0.0
	for k in 4:
		_w_lantern(b, 0.28 + 0.42 + (k % 2) * 0.84, 1.05, 0.8 if k < 2 else 1.3, 0.04, [Color(1.0, 0.4, 0.2), Color(1.0, 0.72, 0.3)][k % 2])
	for x: float in [1.15, 1.85]:
		b.box(0.06, 0.8, 0.06, x, 0, 1.95, RED.darkened(0.1), MB.WOOD)
		b.box(0.09, 0.05, 0.09, x, 0, 1.95, W_STONE)
	b.box(0.86, 0.07, 0.05, 1.5, 0.74, 1.95, WM, MB.CARVE)
	_w_gable(b, 1.05, 0.18, 0.36, 1.5, 0.82, 1.95, 0, false, 0.07, false)
	_w_bud(b, 1.5, 0.98, 1.95, 0.8)
	_w_bud(b, 2.56, 1.14, 0.76)
	_w_ming(b, 2.08, 0, 1.82, 0.75)
	_w_chest(b, 2.12, 0, 0.12, 0.14)
	Props.banner(b, 2.92, 0.1, 1.2, Color(0.3, 0.6, 0.35))
	Props.banner(b, 0.08, 0.1, 1.25, ROYAL)

static func _gelanggang(b: MB) -> void:
	# level 1: beaten earth inside a bamboo rail; 2: raked sand; 3: raised sand court with a dressed stone kerb
	var sand := Color(0.76, 0.62, 0.42) if LV == 1 else Color(0.84, 0.72, 0.51)
	b.box(2.84, 0.03, 2.84, 1.5, 0, 1.5, sand, MB.COL, Vector3.ZERO, 0.1)
	if LV >= 3:
		for k in 2:
			_w_kerb(b, 0.02, 0.085 + k * 2.83, 2.98, 0.085 + k * 2.83, 0.0, 0.15, 0.075, 8)
			_w_kerb(b, 0.085 + k * 2.83, 0.16, 0.085 + k * 2.83, 2.84, 0.0, 0.15, 0.075, 7)
	# the fighting ring, scuffed by feet
	var ring := PackedVector2Array([Vector2(0.6, 0), Vector2(0.6, 0.012), Vector2(0.655, 0.012), Vector2(0.655, 0)])
	_w_disc(b, Vector3(1.5, 0.036, 1.78), Vector3.UP, 0.62, sand.lightened(0.14), MB.COL, 24)
	b.lathe(ring, 1.5, 0.03, 1.78, Color(0.55, 0.4, 0.25) if LV == 1 else (RED.darkened(0.1) if LV == 2 else ROYAL), MB.COL if LV < 3 else MB.GOLD, 24)
	if LV >= 2:   # court emblem in coloured sand: an eight-pointed star
		for k in 2:
			b.box(0.34, 0.004, 0.34, 1.5, 0.037 + k * 0.003, 1.78, RED.lightened(0.1) if LV == 2 else ROYAL, MB.COL, Vector3(0, k * PI * 0.25, 0), 0.0)
		_w_disc(b, Vector3(1.5, 0.048, 1.78), Vector3.UP, 0.12, sand.lightened(0.2), MB.COL, 12)
	for k in 9:
		var a := _w_h(k, 71) * TAU
		b.box(0.13, 0.003, 0.03, 1.5 + cos(a) * (0.2 + 0.3 * _w_h(k, 72)), 0.034 if k % 3 else 0.036, 1.78 + sin(a) * (0.74 + 0.2 * _w_h(k, 73)), sand.darkened(0.12), MB.COL, Vector3(0, a, 0))
	# low rail with an opening at the gate
	var rc := BAMBOO.darkened(0.1) if LV == 1 else RED.darkened(0.12)
	for q: Array in [[0.1, 0.1, 0.1, 2.9], [2.9, 0.1, 2.9, 2.9], [0.1, 2.9, 1.12, 2.9], [1.88, 2.9, 2.9, 2.9]]:
		var p0 := Vector3(q[0], 0, q[1])
		var p1 := Vector3(q[2], 0, q[3])
		var n := 6 if p0.distance_to(p1) > 2.0 else 3
		for k in n + 1:
			var p := p0.lerp(p1, float(k) / n)
			b.box(0.045, 0.27, 0.045, p.x, 0, p.z, rc.darkened(0.15), MB.WOOD)
			if LV >= 2:
				b.box(0.06, 0.025, 0.06, p.x, 0.27, p.z, ROYAL if LV >= 3 else LIME, MB.GOLD if LV >= 3 else MB.COL)
		for h: float in [0.13, 0.23]:
			_w_bar(b, p0 + Vector3(0, h, 0), p1 + Vector3(0, h, 0), 0.014, rc.lightened(0.1), 4, -1.0, MB.WOOD)
	# gate with a small upswept roof
	for sx: float in [1.12, 1.88]:
		b.box(0.075, 0.86, 0.075, sx, 0, 2.9, RED.darkened(0.12) if LV >= 2 else WD, MB.WOOD)
		b.box(0.12, 0.06, 0.12, sx, 0, 2.9, W_STONE)
		_w_bar(b, Vector3(sx, 0.62, 2.9), Vector3(sx + (0.17 if sx < 1.5 else -0.17), 0.8, 2.9), 0.016, WM)
	b.box(0.98, 0.055, 0.07, 1.5, 0.8, 2.9, WD, MB.WOOD)
	b.box(0.66, 0.09, 0.03, 1.5, 0.7, 2.9, WM, MB.CARVE)
	_w_gable(b, 1.22, 0.22, 0.42, 1.5, 0.87, 2.9, 0, false, 0.1)
	# pavilion (balai) for the guru at the back
	var ry := _house(b, 1.5, 0.62, 1.9, 0.7, 0.2, 0.42, 0.5, Color(0.5, 0.36, 0.25), _th(1), false, 0.14, MB.WOOD)
	_door(b, 1.5, 0.25, 0.97, 0.3, 0.34)
	_window(b, 0.95, 0.36, 0.97, 0.2, 0.18)
	_window(b, 2.05, 0.36, 0.97, 0.2, 0.18)
	b.box(1.9, 0.04, 0.2, 1.5, 0.2, 1.08, WM, MB.WOOD)
	for k in 5:
		if k != 2:
			b.cyl(0.018, 0.022, ry - 0.2, 0.58 + k * 0.46, 0.2, 1.15, WD if LV < 3 else RED.darkened(0.15), MB.WOOD, 5)
	_stairs(b, 1.5, 1.18, 0.4, 0.2, 2, false)
	b.box(2.0, 0.045, 0.03, 1.5, ry - 0.075, 1.17, WM if LV == 1 else ROYAL, MB.CARVE if LV == 1 else MB.GOLD)
	# training posts and straw men
	for k in 2:
		var dz := 1.5 + k * 0.72
		_w_bar(b, Vector3(0.42, 0.03, dz), Vector3(0.42, 0.56, dz), 0.028, WM, 6)
		_w_bar(b, Vector3(0.24, 0.42, dz + 0.02), Vector3(0.6, 0.42, dz - 0.02), 0.02, WM, 5, -1.0, MB.WOOD, true)
		b.lathe(PackedVector2Array([Vector2(0.06, 0), Vector2(0.09, 0.1), Vector2(0.085, 0.24), Vector2(0.04, 0.28)]), 0.42, 0.2, dz, W_STRAW.darkened(0.08), MB.THATCH, 8)
		b.cyl(0.092, 0.092, 0.03, 0.42, 0.29, dz, RED, MB.COL, 8)
		b.sph(0.068, 0.42, 0.56, dz, W_STRAW, MB.WEAVE, Vector3.ONE, 7, 4)
		b.torus(0.062, 0.014, 0.42, 0.575, dz, RED if k == 0 else TEAL, MB.COL, 8, 3)
	for k in (4 if LV < 3 else 0):   # stepping stumps for balance practice
		b.cyl(0.05, 0.055, 0.08 + 0.05 * k, 0.32 + 0.07 * (k % 2), 0.03, 2.36 + k * 0.125, W_BARK.lightened(0.05), MB.WOOD, 7)
		_w_disc(b, Vector3(0.32 + 0.07 * (k % 2), 0.114 + 0.05 * k, 2.36 + k * 0.125), Vector3.UP, 0.044, WL.lightened(0.1), MB.COL, 7)
	# weapons rack: spears, shields and a parang
	for z: float in [1.32, 2.0]:
		_w_bar(b, Vector3(2.66, 0.03, z), Vector3(2.66, 0.55, z), 0.021, WD, 5)
		b.box(0.22, 0.03, 0.05, 2.64, 0.03, z, WD, MB.WOOD)
	for y: float in [0.24, 0.5]:
		_w_bar(b, Vector3(2.65, y, 1.26), Vector3(2.65, y, 2.06), 0.014, WM)
	for k in 6:
		var z := 1.37 + k * 0.115
		_w_spear(b, Vector3(2.56, 0.03, z), Vector3(2.68, 0.82 + 0.05 * (k % 2), z), 0.12, k % 2 == 0)
	_w_shield(b, 2.72, 0.24, 1.5, 0.13, RED, true)
	_w_shield(b, 2.72, 0.24, 1.83, 0.13, TEAL if LV < 3 else Color(0.2, 0.3, 0.6), true)
	# drums (gendang and rebana) beside the ring
	_w_drum(b, 2.42, 0.03, 2.62, 0.1, 0.26)
	_w_drum(b, 2.64, 0.03, 2.5, 0.08, 0.2, TEAL.darkened(0.1))
	b.lathe(PackedVector2Array([Vector2(0.06, 0), Vector2(0.11, 0.05), Vector2(0.115, 0.085)]), 2.64, 0.05, 2.72, WM, MB.WOOD, 9, Vector3(0.5, 0, 0))
	_w_disc(b, Vector3(2.64, 0.128, 2.762), Vector3(0, 0.878, 0.479), 0.105, LIME, MB.COL, 9)
	Props.jar(b, 2.72, 0.03, 1.12)
	Props.banner(b, 0.12, 2.9, 1.2, RED)
	Props.banner(b, 2.88, 2.9, 1.2, ROYAL)
	Props.pelita(b, 0.92, 2.76, 0.52)
	Props.pelita(b, 2.08, 2.76, 0.52)
	if LV == 1:
		return
	# --- level 2: gong, shields on the pavilion, torches, bench for the elders
	_w_gong(b, 0.4, 1.02, 0.14, 0.35, 0.03)
	for k in 2:
		_w_shield(b, 1.23 + k * 0.54, 0.45, 0.99, 0.085, RED if k == 0 else TEAL)
	_w_torch(b, 0.16, 0.0, 0.17, 0.72)
	_w_torch(b, 2.84, 0.0, 0.17, 0.72)
	_w_torch(b, 1.02, 0.03, 1.32, 0.4)
	_w_torch(b, 1.98, 0.03, 1.32, 0.4)
	if LV == 2:
		b.box(0.42, 0.03, 0.13, 0.82, 0.13, 2.74, WL, MB.WOOD)
		for s: float in [-0.16, 0.16]:
			b.box(0.03, 0.12, 0.11, 0.82 + s, 0.02, 2.74, WD, MB.WOOD)
	if LV == 2:
		return
	# --- level 3: second roof tier, royal umbrellas, keris monument, gilded standards
	b.box(1.1, 0.2, 0.42, 1.5, ry + 0.34, 0.62, WM, MB.CARVE)
	b.box(1.16, 0.03, 0.48, 1.5, ry + 0.52, 0.62, ROYAL, MB.GOLD)
	_w_gable(b, 1.56, 0.42, 0.9, 1.5, ry + 0.54, 0.62, 1, false, 0.2)
	_w_bud(b, 1.5, ry + 0.95, 0.62, 1.4)
	for s: float in [-1.0, 1.0]:   # tiered yellow umbrellas (payung) of rank
		var ux := 1.5 + s * 0.33
		_w_bar(b, Vector3(ux, 0.24, 1.3), Vector3(ux, 1.0, 1.3), 0.012, ROYAL, 5, -1.0, MB.GOLD)
		for k in 2:
			b.lathe(PackedVector2Array([Vector2(0.17 - k * 0.06, 0), Vector2(0.172 - k * 0.06, 0.03), Vector2(0.09 - k * 0.03, 0.07), Vector2(0.004, 0.09)]), ux, 0.76 + k * 0.14, 1.3, ROYAL, MB.SONGKET, 9)
		_w_bud(b, ux, 0.98, 1.3, 0.6)
	# the great keris on its plinth
	var kx := 0.44
	var kz := 2.58
	b.cyl(0.22, 0.24, 0.05, kx, 0.03, kz, W_STONE.darkened(0.12), MB.COL, 8)
	b.lathe(PackedVector2Array([Vector2(0.17, 0), Vector2(0.17, 0.05), Vector2(0.11, 0.08), Vector2(0.1, 0.2), Vector2(0.14, 0.24)]), kx, 0.08, kz, W_STONE, MB.COL, 8)
	b.cyl(0.145, 0.145, 0.02, kx, 0.315, kz, ROYAL, MB.GOLD, 8)
	var blade := PackedVector3Array()
	var back := PackedVector3Array()
	for k in 10:   # wavy blade
		var t := k / 9.0
		var o := sin(t * 14.0) * 0.022 * (1.0 - t * 0.5)
		var w := 0.055 * (1.0 - t) + 0.002
		blade.append(Vector3(kx + (o + w) * 0.72, 0.52 + t * 0.52, kz - (o + w) * 0.72))
		back.append(Vector3(kx + (o - w) * 0.72, 0.52 + t * 0.52, kz - (o - w) * 0.72))
	_w_skin(b, [blade, back], [Color(0.93, 0.92, 0.9)], MB.LEAF, Vector3(-50, 0, -50), Vector3(-50, 0, -50))
	b.box(0.24, 0.04, 0.05, kx, 0.49, kz, ROYAL, MB.GOLD, Vector3(0, PI * 0.25, 0))
	b.tube(PackedVector3Array([Vector3(kx, 0.33, kz), Vector3(kx + 0.012, 0.41, kz - 0.012), Vector3(kx, 0.5, kz)]), 0.03, RED, MB.COL, 6, 0.022)
	for q: Array in [[0.12, 1.5, ROYAL], [2.88, 1.5, RED], [0.12, 0.62, RED], [2.88, 0.62, ROYAL]]:   # gilded standards
		_w_bar(b, Vector3(q[0], 0, q[1]), Vector3(q[0], 1.42, q[1]), 0.018, RED.darkened(0.2), 5)
		_w_bud(b, q[0], 1.41, q[1], 0.9)
		_w_pennant(b, q[0], 1.36, q[1], Vector3(0.35, 0, 0.94).normalized(), 0.42, 0.2, q[2], RED if q[2] == ROYAL else ROYAL)
	_w_lantern(b, 1.3, 0.72, 2.95, 0.045)
	_w_lantern(b, 1.7, 0.72, 2.95, 0.045)

static func _menara(b: MB) -> void:
	var lift := 0.0 if LV < 3 else 0.3
	var pole := Color(0.6, 0.48, 0.3) if LV < 3 else Color(0.4, 0.29, 0.21)
	if LV >= 3:
		# battered stone base with a dressed cap, a door and a stair block
		b.extrude(PackedVector2Array([Vector2(-0.47, 0), Vector2(0.47, 0), Vector2(0.42, 0.36), Vector2(-0.42, 0.36)]), 0.88, 0.5, 0, 0.5, Color(0.7, 0.38, 0.27), MB.BRICK)
		for k in 4:   # corner quoins
			for q: Vector2 in [Vector2(0.935, 0.92), Vector2(0.065, 0.92), Vector2(0.935, 0.08)]:
				b.box(0.12 if k % 2 else 0.09, 0.085, 0.09 if k % 2 else 0.12, 0.5 + (q.x - 0.5) * (1.0 - k * 0.03), k * 0.09, q.y, W_STONE.darkened(0.06 * (k % 2)), MB.COL)
		_w_kerb(b, 0.04, 0.9, 0.96, 0.9, 0.355, 0.12, 0.05, 4)
		_w_kerb(b, 0.9, 0.06, 0.9, 0.84, 0.355, 0.12, 0.05, 3)
		b.box(0.88, 0.035, 0.88, 0.49, 0.355, 0.49, Color(0.62, 0.52, 0.4), MB.PLASTER)
		b.box(0.2, 0.25, 0.02, 0.68, 0.0, 0.952, WD, MB.WOOD)
		b.torus(0.1, 0.02, 0.68, 0.25, 0.95, W_STONE, MB.COL, 7, 4, Vector3(-PI * 0.5, 0, 0), PI)
	# four raking legs, ring beams and cross-bracing
	var f := func(sx: float, sz: float, y: float) -> Vector3:
		var k := lerpf(0.41 if LV < 3 else 0.36, 0.27, y / 1.44)
		return Vector3(0.5 + sx * k, y, 0.5 + sz * k)
	var y0 := lift * 1.33
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_w_bar(b, f.call(sx, sz, y0), f.call(sx, sz, 1.44), 0.034, pole, 6, 0.028)
			if LV < 3:
				b.cyl(0.05, 0.065, 0.05, 0.5 + sx * 0.41, 0, 0.5 + sz * 0.41, Color(0.6, 0.58, 0.54), MB.COL, 5)
	var ys := [0.12, 0.72, 1.36] if LV < 3 else [0.46, 0.9, 1.36]
	for k in 3:
		var y: float = ys[k]
		_w_bar(b, f.call(-1.0, 1.0, y), f.call(1.0, 1.0, y), 0.017, WD)
		_w_bar(b, f.call(1.0, -1.0, y), f.call(1.0, 1.0, y), 0.017, WD)
		if k < 2:
			var y1: float = ys[k + 1]
			_w_bar(b, f.call(1.0, -1.0, y), f.call(1.0, 1.0, y1), 0.015, WM)
			_w_bar(b, f.call(1.0, 1.0, y), f.call(1.0, -1.0, y1), 0.015, WM)
			_w_bar(b, f.call(-1.0, 1.0, y), f.call(1.0, 1.0, y1), 0.015, WM)
			for sq: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1)]:   # rope lashings
				var p: Vector3 = f.call(sq.x, sq.y, y1)
				b.cyl(0.042, 0.042, 0.05, p.x, y1 - 0.025, p.z, W_ROPE, MB.WEAVE, 5)
	_w_ladder(b, Vector3(0.34, 0.0 if LV < 3 else 0.38, 0.97 if LV < 3 else 0.9), Vector3(0.36, 1.5, 0.8), Vector3(0.075, 0, 0), 8 if LV < 3 else 6)
	# lookout: plank floor, woven parapet, corner posts
	_w_planks(b, 0.13, 0.87, 0.13, 0.87, 1.47, 5, false, WM, 0.045)
	for s in 2:
		b.box(0.68 if s == 0 else 0.022, 0.2, 0.022 if s == 0 else 0.68, 0.5 + s * 0.33, 1.49, 0.83 - s * 0.33, Color(0.84, 0.7, 0.44), MB.PANDAN)
		b.box(0.72 if s == 0 else 0.04, 0.03, 0.04 if s == 0 else 0.72, 0.5 + s * 0.33, 1.69, 0.83 - s * 0.33, WD, MB.WOOD)
	b.box(0.66, 0.2, 0.02, 0.5, 1.49, 0.17, Color(0.7, 0.58, 0.38), MB.PANDAN)
	b.box(0.02, 0.2, 0.66, 0.17, 1.49, 0.5, Color(0.7, 0.58, 0.38), MB.PANDAN)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			b.box(0.035, 0.56, 0.035, 0.5 + sx * 0.32, 1.46, 0.5 + sz * 0.32, WD, MB.WOOD)
	if LV < 3:
		_w_pyr(b, 0.98, 0.42, 0.98, 0.5, 1.98, 0.5, _th(1), MB.THATCH, 0.0, 0.3, 0.05)
		_w_bar(b, Vector3(0.44, 2.3, 0.5), Vector3(0.58, 2.52, 0.5), 0.012, WD)
		_w_bar(b, Vector3(0.56, 2.3, 0.5), Vector3(0.42, 2.52, 0.5), 0.012, WD)
	# alarm drum (kentung) slung under the eave, quiver of arrows, a signal brazier
	_w_bar(b, Vector3(0.96, 1.96, 0.5), Vector3(0.96, 1.86, 0.5), 0.005, W_ROPE, 3, -1.0, MB.COL)
	b.cyl(0.035, 0.035, 0.2, 0.96, 1.66, 0.5, WM, MB.WOOD, 7)
	b.box(0.012, 0.13, 0.016, 0.993, 1.69, 0.515, Color(0.12, 0.08, 0.06))
	b.cyl(0.045, 0.035, 0.18, 0.3, 1.6, 0.87, RED.darkened(0.1), MB.CLOTH, 6)
	for k in 4:
		_w_bar(b, Vector3(0.28 + k * 0.014, 1.75, 0.87), Vector3(0.24 + k * 0.035, 1.89, 0.88), 0.008, LIME if k % 2 else RED, 3, 0.012, MB.COL)
	if LV < 3:
		_w_lantern(b, 0.94, 1.96, 0.94, 0.05, Color(1.0, 0.7, 0.3))
	_w_pennant(b, 0.17, 2.12, 0.86, Vector3(0.35, 0, 0.94).normalized(), 0.34, 0.17, RED)
	_w_bar(b, Vector3(0.17, 1.46, 0.86), Vector3(0.17, 2.14, 0.86), 0.012, WD)
	if LV < 3:   # watchman's things at the foot
		Props.jar(b, 0.66, 0, 0.42)
		Props.basket(b, 0.42, 0, 0.5, Color(0.86, 0.6, 0.3))
		_w_shield(b, 0.84, 0.13, 0.7, 0.13, RED, true)
	for k in 2:
		_w_blades(b, [0.06, 0.95, 0.94, 0.3][k], 0, [0.95, 0.95, 0.3, 0.97][k], 5, 0.15, k + 200)
	if LV == 1:
		return
	# --- level 2: shields along the parapet, second brazier, stakes round the foot
	for k in 2:
		_w_shield(b, 0.42 + k * 0.24, 1.59, 0.846, 0.088, RED if k == 0 else TEAL)
		_w_shield(b, 0.846, 1.59, 0.62 - k * 0.24, 0.088, TEAL if k == 0 else RED, true)
	_w_torch(b, 0.86, 1.68, 0.17, 0.14)
	if LV == 2:
		for k in 7:   # sharpened palisade
			var on_x := k < 3
			var p := Vector3(0.6 + k * 0.13, 0, 0.965) if on_x else Vector3(0.965, 0, 0.84 - (k - 3) * 0.19)
			_w_bar(b, p, p + Vector3(0.03 if not on_x else 0.0, 0.3 + 0.04 * (k % 2), 0.03 if on_x else 0.0), 0.028, WL, 5, 0.004)
		_w_lantern(b, 0.5, 1.94, 0.94, 0.04)
		return
	# --- level 3: swivel gun, two-tier shingled roof, gilding and long banners
	_w_pyr(b, 1.12, 0.3, 1.12, 0.5, 1.96, 0.5, _th(1), MB.SHINGLE, 0.0, 0.3, 0.09)
	b.box(0.44, 0.2, 0.44, 0.5, 2.12, 0.5, RED.darkened(0.1), MB.WOOD)
	b.box(0.47, 0.03, 0.47, 0.5, 2.29, 0.5, ROYAL, MB.GOLD)
	for s in 2:
		b.box(0.2 if s == 0 else 0.012, 0.08, 0.012 if s == 0 else 0.2, 0.5 + s * 0.224, 2.2, 0.724 - s * 0.224, GLOWC, MB.GLOW, Vector3.ZERO, 0.0)
	_w_pyr(b, 0.76, 0.36, 0.76, 0.5, 2.31, 0.5, _th(1), MB.SHINGLE, 0.0, 0.5, 0.08)
	_w_bud(b, 0.5, 2.65, 0.5, 1.3)
	# lela: bronze swivel gun on the parapet, aimed over the bay
	b.at(0.68, 0.45, 0.8, 0.12, 1.15)
	_w_bar(b, Vector3(0, -0.02, 0), Vector3(0, 0.06, 0), 0.02, W_IRON, 5, -1.0, MB.COL)
	b.lathe(PackedVector2Array([Vector2(0.012, -0.2), Vector2(0.03, -0.17), Vector2(0.045, -0.13), Vector2(0.036, 0.0), Vector2(0.027, 0.24), Vector2(0.04, 0.27), Vector2(0.036, 0.3)]), 0, 0.09, 0, Color(0.72, 0.5, 0.2), MB.GOLD, 8, Vector3(PI * 0.5, 0, 0), 0.0)
	_w_disc(b, Vector3(0, 0.09, 0.303), Vector3(0, 0, 1), 0.024, Color(0.08, 0.07, 0.06), MB.COL, 8)
	b.reset()
	for k in 3:   # shot
		b.sph(0.032, 0.88 + 0.03 * (k % 2), 0.435 if k < 2 else 0.475, 0.5 + 0.045 * k, W_IRON.darkened(0.3), MB.COL, Vector3.ONE, 6, 4)
	b.sway = 0.4
	b.box(0.17, 0.46, 0.012, 0.66, 0.92, 0.83, ROYAL, MB.SONGKET, Vector3(-0.08, 0, 0), 0.1)
	b.box(0.012, 0.5, 0.17, 0.83, 0.82, 0.62, RED, MB.SONGKET, Vector3(0, 0, 0.08), 0.1)
	b.sway = 0.0
	_w_lantern(b, 1.02, 1.95, 1.02, 0.045)

static func _gudang(b: MB) -> void:
	# rice barn on stilts
	var ry := _house(b, 0.92, 0.82, 1.3, 1.05, 0.3, 0.62, 0.7, Color(0.6, 0.47, 0.32), _th(1), true, 0.1, MB.WOOD)
	_door(b, 0.92, 0.35, 1.345, 0.34, 0.44, false)
	b.box(0.03, 0.44, 0.02, 0.92, 0.35, 1.36, WL, MB.WOOD)
	b.box(0.4, 0.03, 0.9, 0.92, 0.0, 1.8, WM, MB.WOOD, Vector3(-0.36, 0, 0))
	_window(b, 1.57, 0.6, 0.82, 0.16, 0.14, true)
	for k in 3:
		Props.sack(b, 1.72, 0, 0.5 + k * 0.2)
	Props.sack(b, 1.72, 0.14, 0.6)
	Props.barrel(b, 1.75, 0, 1.3)
	Props.barrel(b, 1.6, 0, 1.52)
	Props.crate(b, 0.22, 0, 1.6, 0.22)
	Props.crate(b, 0.25, 0.22, 1.6, 0.16)
	Props.crate(b, 0.2, 0, 1.3, 0.18)
	Props.basket(b, 1.45, 0, 1.78, Color(0.9, 0.82, 0.5))

static func _kedai(b: MB) -> void:
	# Baba Nyonya shophouse: facade along z, facing +x
	var plaster := Color(0.93, 0.88, 0.76)
	var pastel := Color(0.62, 0.82, 0.78)
	var tile := Color(0.74, 0.34, 0.2)
	b.box(1.2, 0.06, 2.8, 0.85, 0, 1.5, Color(0.62, 0.6, 0.56), MB.STONE)
	b.box(1.1, 0.62, 2.6, 0.8, 0.06, 1.5, plaster)
	b.box(1.12, 0.12, 2.62, 0.8, 0.06, 1.5, TEAL, MB.CLOTH)
	b.box(1.1, 0.5, 2.6, 0.8, 0.68, 1.5, pastel)
	b.box(1.16, 0.04, 2.66, 0.8, 0.66, 1.5, LIME)
	b.box(1.16, 0.04, 2.66, 0.8, 1.18, 1.5, LIME)
	# main roof (ridge along z) in clay tile with upswept ends
	b.gable(2.9, 0.5, 1.5, 0.8, 1.22, 1.5, tile, true, 0.14, MB.TILE, plaster)
	b.box(0.08, 0.07, 2.9, 0.8, 1.7, 1.5, LIME)
	for s: float in [-1.0, 1.0]:
		b.box(0.08, 0.16, 0.12, 0.8, 1.72, 1.5 + s * 1.45, LIME, MB.COL, Vector3(s * -0.5, 0, 0))
	# five-foot way: lean-to tiled porch roof on red columns
	b.box(0.62, 0.04, 2.7, 1.62, 0.7, 1.5, tile, MB.TILE, Vector3(0, 0, -0.32))
	for k in 4:
		b.cyl(0.035, 0.04, 0.6, 1.86, 0.06, 0.3 + k * 0.8, RED, MB.COL, 7)
		b.box(0.1, 0.04, 0.1, 1.86, 0.06, 0.3 + k * 0.8, LIME)
	b.box(0.7, 0.05, 2.8, 1.62, 0.02, 1.5, Color(0.7, 0.42, 0.3), MB.TILE)
	# doors, windows, sign
	for k in 3:
		var z := 0.62 + k * 0.88
		b.box(0.02, 0.44, 0.4, 1.36, 0.1, z, GLOWC, MB.GLOW, Vector3.ZERO, 0.0)
		b.box(0.03, 0.44, 0.04, 1.37, 0.1, z - 0.22, RED.darkened(0.25), MB.WOOD)
		b.box(0.03, 0.44, 0.04, 1.37, 0.1, z + 0.22, RED.darkened(0.25), MB.WOOD)
		b.box(0.03, 0.05, 0.5, 1.37, 0.54, z, RED.darkened(0.25), MB.WOOD)
		# upper shuttered windows
		b.box(0.02, 0.26, 0.24, 1.36, 0.8, z, GLOWC, MB.GLOW, Vector3.ZERO, 0.0)
		for s: float in [-1.0, 1.0]:
			b.box(0.02, 0.26, 0.11, 1.385, 0.8, z + s * 0.18, Color(0.2, 0.45, 0.36), MB.WOOD, Vector3(0, s * 0.45, 0))
		# red lanterns
		b.cyl(0.004, 0.004, 0.1, 1.84, 0.56, z + 0.42, WD, MB.COL, 3)
		b.sph(0.06, 1.84, 0.5, z + 0.42, Color(1.0, 0.25, 0.15), MB.GLOW, Vector3(1, 1.15, 1), 7, 5)
		b.cyl(0.03, 0.03, 0.015, 1.84, 0.555, z + 0.42, ROYAL, MB.GOLD, 6)
	b.box(0.03, 0.14, 0.6, 1.38, 0.57, 1.5, Color(0.12, 0.1, 0.1))
	b.box(0.035, 0.08, 0.5, 1.385, 0.6, 1.5, ROYAL, MB.GOLD)
	# side wall facing +z: round window
	b.cyl(0.13, 0.13, 0.02, 0.8, 0.86, 2.81, GLOWC, MB.GLOW, 12, Vector3(PI * 0.5, 0, 0), 0.0)
	b.cyl(0.16, 0.16, 0.015, 0.8, 0.86, 2.805, LIME, MB.COL, 12, Vector3(PI * 0.5, 0, 0), 0.0)
	_window(b, 0.8, 0.22, 2.8, 0.22, 0.24)
	# goods on the porch: jars, spice baskets, batik bolts, kuih tray
	Props.jar(b, 1.62, 0.07, 0.25, Color(0.3, 0.4, 0.55))
	Props.jar(b, 1.75, 0.07, 1.08, Color(0.42, 0.26, 0.18))
	Props.basket(b, 1.6, 0.07, 1.92, RED)
	Props.basket(b, 1.75, 0.07, 2.08, Color(0.85, 0.65, 0.2))
	for k in 4:
		b.cyl(0.035, 0.035, 0.3, 1.58, 0.1 + 0.0, 2.5 + k * 0.075, [Color(0.75, 0.2, 0.3), Color(0.2, 0.4, 0.7), Color(0.9, 0.7, 0.2), Color(0.25, 0.6, 0.5)][k], MB.CLOTH, 6, Vector3(0, 0, PI * 0.5))
	b.box(0.3, 0.2, 0.2, 1.62, 0.07, 1.5, WM, MB.WOOD)
	b.box(0.34, 0.02, 0.24, 1.62, 0.27, 1.5, LIME)
	for k in 6:
		b.box(0.04, 0.03, 0.04, 1.52 + (k % 3) * 0.1, 0.29, 1.45 + (k / 3) * 0.1, [Color(0.5, 0.8, 0.4), Color(0.95, 0.6, 0.7), Color(0.95, 0.85, 0.4)][k % 3])
	# potted plants
	b.cyl(0.07, 0.05, 0.1, 1.9, 0.0, 2.9, Color(0.3, 0.42, 0.6), MB.COL, 7)
	b.sph(0.12, 1.9, 0.2, 2.9, Color(0.3, 0.55, 0.3), MB.COL, Vector3.ONE, 6, 4, 0.4, 2)

static func _pelabuhan(b: MB) -> void:
	# the quay; the sea lies toward +z. Level 1: timber on rubble, 2: cobbled stone, 3: dressed stone with a brick border
	if LV == 1:
		b.box(2.8, 0.09, 1.62, 1.5, 0, 0.9, Color(0.6, 0.56, 0.5), MB.STONE)
		_w_planks(b, 0.06, 2.94, 0.06, 1.75, 0.14, 13, true, Color(0.58, 0.45, 0.31), 0.045, 0.06)
	else:
		b.box(2.9, 0.14, 1.7, 1.5, 0, 0.9, W_STONE.darkened(0.06), MB.STONE)
		if LV == 3:
			for z: float in [1.68, 0.12]:
				b.box(2.94, 0.156, 0.16, 1.5, 0, z, Color(0.68, 0.36, 0.26), MB.BRICK)
			b.box(0.16, 0.156, 1.44, 2.88, 0, 0.9, Color(0.68, 0.36, 0.26), MB.BRICK)
	for k in 7:   # fender piles along the front
		_w_pile(b, 0.12 + k * 0.46, 1.78, -0.3, 0.2, 0.04)
	# customs house of the Shahbandar (harbour master)
	var ry := _house(b, 1.05, 0.68, 1.5, 0.85, 0.14, 0.5, 0.5, Color(0.56, 0.42, 0.3), _th(1), false, 0.16, MB.WOOD)
	_w_pyr(b, 2.2, 0.2, 1.62, 1.05, ry - 0.09, 0.68, _th(1).darkened(0.1), _w_rm(), 1.4, 0.1, 0.05)
	_door(b, 1.05, 0.19, 1.105, 0.3, 0.38)
	_window(b, 0.55, 0.3, 1.105, 0.2, 0.2)
	_window(b, 1.55, 0.3, 1.105, 0.2, 0.2)
	_window(b, 1.8, 0.3, 0.68, 0.2, 0.2, true)
	for k in 4:   # veranda posts carrying the skirt roof
		b.cyl(0.02, 0.026, ry - 0.2, 0.16 + k * 0.6 - (0.02 if k == 3 else 0.0), 0.14, 1.4, WD if LV < 3 else RED.darkened(0.12), MB.WOOD, 6)
	b.box(1.86, 0.05, 0.035, 1.04, ry - 0.11, 1.4, WM if LV == 1 else ROYAL, MB.CARVE if LV == 1 else MB.GOLD)
	b.box(0.5, 0.12, 0.02, 1.05, 0.64, 1.125, RED.darkened(0.2), MB.WOOD)
	b.box(0.4, 0.06, 0.008, 1.05, 0.67, 1.139, ROYAL, MB.GOLD)
	# weigh-scale for the customs dues
	_w_bar(b, Vector3(0.36, 0.14, 1.56), Vector3(0.36, 0.52, 1.56), 0.014, WD, 5)
	_w_bar(b, Vector3(0.2, 0.52, 1.56), Vector3(0.52, 0.5, 1.56), 0.01, ROYAL, 4, -1.0, MB.GOLD)
	for s: float in [-1.0, 1.0]:
		_w_bar(b, Vector3(0.36 + s * 0.15, 0.51, 1.56), Vector3(0.36 + s * 0.15, 0.32, 1.56), 0.003, W_ROPE, 3, -1.0, MB.COL)
		b.cyl(0.06, 0.035, 0.02, 0.36 + s * 0.15, 0.3 + s * -0.01, 1.56, ROYAL, MB.GOLD, 8)
	b.cyl(0.035, 0.045, 0.03, 0.21, 0.32, 1.56, Color(0.78, 0.4, 0.16), MB.COL, 6)
	# pier on piles
	_w_planks(b, 1.08, 1.92, 1.72, 4.6, 0.17, 23, true, Color(0.58, 0.45, 0.31), 0.04, 0.06)
	for s: float in [1.2, 1.8]:
		b.box(0.06, 0.07, 2.84, s, 0.06, 3.17, WD, MB.WOOD)
	for k in 7:
		var z := 1.95 + k * 0.43
		for s: float in [-1.0, 1.0]:
			_w_pile(b, 1.5 + s * 0.42, z, -0.75, 0.17 + (0.2 if k % 2 == 0 else 0.02), 0.042, k % 2 == 0)
		if k < 6:
			_w_bar(b, Vector3(1.92, -0.3, z), Vector3(1.92, 0.08, z + 0.43), 0.016, WD)
	for z: float in [2.55, 3.4, 4.3]:   # mooring ropes along the seaward side
		_w_coil(b, 1.78, 0.175, z, 0.075)
	_w_rope(b, Vector3(1.92, 0.3, 1.95), Vector3(1.92, 0.3, 2.81), 0.08, 0.009)
	_w_rope(b, Vector3(1.92, 0.3, 2.81), Vector3(1.92, 0.3, 3.67), 0.08, 0.009)
	Props.pelita(b, 1.14, 4.5, 0.66)
	Props.pelita(b, 1.86, 4.5, 0.66)
	# derrick swinging a bale of cloth ashore
	_w_bar(b, Vector3(2.3, 0.14, 1.62), Vector3(2.3, 1.42, 1.62), 0.042, WD, 6, 0.028)
	_w_bar(b, Vector3(2.3, 0.5, 1.62), Vector3(2.5, 1.36, 2.36), 0.024, WM, 5)
	_w_rope(b, Vector3(2.3, 1.4, 1.62), Vector3(2.5, 1.36, 2.36), 0.02, 0.008)
	_w_rope(b, Vector3(2.3, 1.4, 1.62), Vector3(2.75, 0.16, 1.4), 0.02, 0.007)
	b.cyl(0.035, 0.035, 0.03, 2.5, 1.29, 2.36, W_IRON, MB.COL, 6)
	_w_bar(b, Vector3(2.5, 1.3, 2.36), Vector3(2.5, 0.83, 2.36), 0.007, W_ROPE, 3, -1.0, MB.COL)
	_w_bale(b, 2.5, 0.52, 2.36, 0.24, 0.17, 0.2, Color(0.2, 0.42, 0.6))
	for s: float in [-0.09, 0.09]:
		_w_bar(b, Vector3(2.5 + s, 0.69, 2.36), Vector3(2.5, 0.84, 2.36), 0.005, W_ROPE, 3, -1.0, MB.COL)
	_w_bar(b, Vector3(2.22, 0.42, 1.62), Vector3(2.38, 0.42, 1.62), 0.05, WM, 7, -1.0, MB.WOOD, true)
	# cargo: bales, chests, open spice sacks, barrels and Ming jars
	b.at(0, 0.14, 0)
	_w_bale(b, 2.3, 0, 0.62, 0.3, 0.17, 0.24, Color(0.72, 0.24, 0.2))
	_w_bale(b, 2.3, 0.18, 0.62, 0.26, 0.14, 0.22, Color(0.85, 0.6, 0.2))
	_w_bale(b, 2.62, 0, 0.6, 0.26, 0.17, 0.24, Color(0.2, 0.5, 0.46))
	Props.crate(b, 2.36, 0, 0.96, 0.22)
	_w_chest(b, 2.7, 0, 0.96, 0.19)
	Props.barrel(b, 2.2, 0, 1.2)
	Props.barrel(b, 2.8, 0, 1.24)
	for k in 4:
		_w_opensack(b, 2.12 + k * 0.19 + (0.24 if k > 1 else 0.0), 0, 1.44 - (0.02 if k > 1 else 0.0), [Color(0.2, 0.15, 0.13), Color(0.85, 0.48, 0.12), Color(0.78, 0.2, 0.13), Color(0.93, 0.8, 0.4)][k], 0.08)
	_w_ming(b, 0.72, 0, 1.52, 0.95)
	_w_ming(b, 0.92, 0, 1.6, 0.8)
	Props.jar(b, 1.95, 0, 0.3, Color(0.5, 0.3, 0.2))
	b.reset()
	# skiff drawn up on the beach, anchor and drying net
	b.at(0.5, 0.0, 2.5, 0.28)
	_w_boat(b, Color(0.42, 0.28, 0.19), Color(0.75, 0.3, 0.2), 0.95)
	_w_oar(b, Vector3(0.02, 0.12, 0.4), Vector3(-0.06, 0.12, -0.35))
	b.reset()
	_w_anchor(b, 2.5, 0.02, 2.75, 0.6)
	_w_coil(b, 2.74, 0.02, 2.5, 0.1)
	Props.banner(b, 0.12, 1.72, 1.5, ROYAL)
	Props.banner(b, 2.88, 1.72, 1.5, RED)
	if LV == 1:
		return
	# --- level 2: harbour light, lantern-lit pier, cloth rolls and more cargo
	b.extrude(PackedVector2Array([Vector2(-0.2, 0), Vector2(0.2, 0), Vector2(0.15, 1.2), Vector2(-0.15, 1.2)]), 0.34, 2.7, 0.14, 0.27, Color(0.93, 0.89, 0.8), MB.PLASTER)
	b.box(0.44, 0.12, 0.44, 2.7, 0.14, 0.27, W_STONE, MB.STONE)
	b.box(0.36, 0.05, 0.4, 2.7, 0.82, 0.27, RED.darkened(0.05), MB.COL)
	b.box(0.44, 0.05, 0.44, 2.7, 1.34, 0.27, WD, MB.WOOD)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			b.box(0.028, 0.3, 0.028, 2.7 + sx * 0.17, 1.39, 0.27 + sz * 0.17, WD, MB.WOOD)
	b.box(0.2, 0.2, 0.2, 2.7, 1.41, 0.27, Color(1.0, 0.75, 0.35), MB.GLOW, Vector3.ZERO, 0.0)
	_w_flame(b, 2.7, 1.6, 0.27, 0.6)
	_w_pyr(b, 0.56, 0.26, 0.56, 2.7, 1.69, 0.27, _th(1), _w_rm(), 0.0, 0.4, 0.05)
	_w_bud(b, 2.7, 1.94, 0.27)
	b.box(0.12, 0.24, 0.015, 2.7, 0.27, 0.476, WD, MB.WOOD)
	for z: float in [2.38, 3.24, 4.1]:
		_w_bar(b, Vector3(1.08, 0.17, z), Vector3(1.08, 0.86, z), 0.018, WD, 5)
		_w_bar(b, Vector3(1.08, 0.84, z), Vector3(1.24, 0.84, z), 0.012, WD)
		_w_lantern(b, 1.23, 0.84, z, 0.048)
	b.at(0, 0.14, 0)
	for k in 3:   # rolls of Gujarati cloth
		b.tube(PackedVector3Array([Vector3(1.5, 0.045 + (0.075 if k == 2 else 0.0), 1.52 + k * 0.085 - (0.128 if k == 2 else 0.0)), Vector3(1.86, 0.045 + (0.075 if k == 2 else 0.0), 1.52 + k * 0.085 - (0.128 if k == 2 else 0.0))]), 0.044, [RED, Color(0.2, 0.35, 0.65), Color(0.86, 0.6, 0.2)][k], MB.SONGKET, 7)
	b.reset()
	_w_lantern(b, 0.16, ry - 0.1, 1.44, 0.045)
	_w_lantern(b, 1.95, ry - 0.1, 1.44, 0.045)
	if LV == 2:
		return
	# --- level 3: upper storey, gilded sea gate, T-head pier with flags, chests of treasure
	b.box(0.9, 0.26, 0.5, 1.05, ry + 0.34, 0.68, Color(0.93, 0.89, 0.8), MB.PLASTER)
	for k in 2:
		b.box(0.18, 0.12, 0.014, 0.82 + k * 0.46, ry + 0.42, 0.935, GLOWC, MB.GLOW, Vector3.ZERO, 0.0)
		b.box(0.22, 0.02, 0.03, 0.82 + k * 0.46, ry + 0.4, 0.94, WD, MB.WOOD)
	b.box(0.98, 0.035, 0.58, 1.05, ry + 0.58, 0.68, ROYAL, MB.GOLD)
	_w_gable(b, 1.4, 0.4, 0.96, 1.05, ry + 0.61, 0.68, 1, false, 0.18)
	_w_bud(b, 1.05, ry + 1.0, 0.68, 1.4)
	for sx: float in [1.05, 1.95]:
		b.box(0.09, 1.02, 0.09, sx, 0.14, 1.8, RED, MB.COL)
		b.box(0.14, 0.09, 0.14, sx, 0.14, 1.8, W_STONE.lightened(0.1))
		b.box(0.13, 0.04, 0.13, sx, 1.02, 1.8, ROYAL, MB.GOLD)
	b.box(1.16, 0.07, 0.1, 1.5, 1.1, 1.8, RED.darkened(0.15), MB.COL)
	b.box(0.74, 0.13, 0.03, 1.5, 0.94, 1.81, ROYAL.darkened(0.05), MB.CARVE)
	b.roof(1.42, 0.24, 0.52, 1.5, 1.16, 1.8, Color(0.74, 0.34, 0.2), false, 0.3, 0.16, 0.06, 0.04, MB.TILE)
	for s: float in [-1.0, 0.0, 1.0]:
		_w_bud(b, 1.5 + s * 0.62, 1.39 + absf(s) * 0.11, 1.8, 0.8)
	_w_lantern(b, 1.3, 0.94, 1.86, 0.05)
	_w_lantern(b, 1.7, 0.94, 1.86, 0.05)
	_w_planks(b, 0.5, 1.08, 4.0, 4.6, 0.17, 5, true, Color(0.58, 0.45, 0.31), 0.04, 0.03)
	_w_planks(b, 1.92, 2.5, 4.0, 4.6, 0.17, 5, true, Color(0.58, 0.45, 0.31), 0.04, 0.03)
	for q: Vector2 in [Vector2(0.54, 4.04), Vector2(0.54, 4.56), Vector2(2.46, 4.04), Vector2(2.46, 4.56)]:
		_w_pile(b, q.x, q.y, -0.75, 0.32, 0.042, true)
		_w_bar(b, Vector3(q.x, 0.2, q.y), Vector3(q.x, 1.0, q.y), 0.015, WD, 5)
		_w_bud(b, q.x, 0.99, q.y, 0.7)
		_w_pennant(b, q.x, 0.97, q.y, Vector3(0.3, 0, 0.95).normalized(), 0.36, 0.17, RED if q.x < 1.0 else ROYAL, ROYAL if q.x < 1.0 else RED)
	_w_chest(b, 2.2, 0.175, 4.22, 0.17, Color(0.42, 0.16, 0.12))
	_w_ming(b, 0.78, 0.175, 4.2, 0.8)
	_w_bale(b, 2.22, 0.175, 4.46, 0.2, 0.12, 0.15, RED, MB.SONGKET)

static func _perigi(b: MB) -> void:
	b.cyl(0.27, 0.3, 0.26, 0.5, 0, 0.5, Color(0.72, 0.7, 0.66), MB.STONE, 12)
	b.cyl(0.2, 0.2, 0.005, 0.5, 0.262, 0.5, Color(0.12, 0.25, 0.3), MB.PADDY, 12)
	for sx: float in [-1.0, 1.0]:
		b.box(0.04, 0.7, 0.04, 0.5 + sx * 0.3, 0, 0.5, WD, MB.WOOD)
	b.cyl(0.02, 0.02, 0.6, 0.2, 0.58, 0.5, WM, MB.WOOD, 5, Vector3(0, 0, -PI * 0.5))
	b.cyl(0.004, 0.004, 0.22, 0.5, 0.36, 0.5, WD, MB.COL, 3)
	b.cyl(0.05, 0.04, 0.08, 0.5, 0.3, 0.5, WM, MB.WOOD, 6)
	b.hip(0.86, 0.26, 0.6, 0.5, 0.7, 0.5, _th(1), 0.3)

static func _taman(b: MB, rng: RandomNumberGenerator) -> void:
	for k in 9:
		var a := TAU * k / 9.0
		b.at(1.0 + cos(a) * 0.68, 0, 1.0 + sin(a) * 0.68, a, 0.9)
		Props.bush(b, rng, [Color(0.88, 0.2, 0.2), Color(0.95, 0.6, 0.7), Color(0.98, 0.85, 0.3)][k % 3])
	b.reset()
	b.cyl(0.36, 0.4, 0.07, 1.0, 0, 1.0, Color(0.7, 0.68, 0.63), MB.STONE, 12)
	b.cyl(0.3, 0.3, 0.005, 1.0, 0.07, 1.0, Color(0.14, 0.3, 0.34), MB.PADDY, 12)
	b.sph(0.06, 1.05, 0.085, 0.95, Color(0.3, 0.6, 0.3), MB.COL, Vector3(1, 0.1, 1), 6, 3)
	b.sph(0.03, 1.05, 0.1, 0.95, Color(0.98, 0.7, 0.8), MB.COL, Vector3.ONE, 5, 3)
	b.box(0.5, 0.03, 0.16, 1.0, 0.14, 1.8, WM, MB.WOOD)
	b.box(0.04, 0.14, 0.14, 0.8, 0, 1.8, WD, MB.WOOD)
	b.box(0.04, 0.14, 0.14, 1.2, 0, 1.8, WD, MB.WOOD)
	Props.pelita(b, 1.75, 1.75, 0.6)

static func _istana(b: MB, lvl: int) -> void:
	# The seat of the settlement: a village hall that grows into the Sultan's timber palace.
	var wall := Color(0.47, 0.33, 0.22)
	var roof := Color(0.56, 0.5, 0.36)
	var cx := 2.0
	var cz := 1.55
	var w := 2.1 + 0.12 * lvl
	var d := 1.35
	var st := 0.42
	var wh := 0.62
	var fy := st + 0.05
	# main hall with a broad lower roof skirt and steep upper roof
	var nx := 6
	for a in nx:
		for c in 4:
			b.cyl(0.04, 0.048, st, cx - w * 0.5 + 0.08 + (w - 0.16) * a / (nx - 1), 0, cz - d * 0.5 + 0.08 + (d - 0.16) * c / 3.0, WD, MB.WOOD, 6)
	b.box(w + 0.5, 0.06, d + 0.5, cx, st, cz, WM, MB.WOOD)
	b.box(w, wh, d, cx, fy, cz, wall, MB.WOOD)
	b.box(w + 0.04, 0.08, d + 0.04, cx, fy + wh * 0.42, cz, ROYAL.darkened(0.25) if lvl >= 3 else WL, MB.GOLD if lvl >= 3 else MB.WOOD)
	# verandah rail
	for sx: float in [-1.0, 1.0]:
		Props.fence(b, cx + sx * (w * 0.5 + 0.22), cz - d * 0.5 - 0.2, cx + sx * (w * 0.5 + 0.22), cz + d * 0.5 + 0.22, 0.2, WL)
	b.at(0, st + 0.05, 0)
	Props.fence(b, cx - w * 0.5 - 0.22, cz + d * 0.5 + 0.22, cx - 0.35, cz + d * 0.5 + 0.22, 0.2, WL)
	Props.fence(b, cx + 0.35, cz + d * 0.5 + 0.22, cx + w * 0.5 + 0.22, cz + d * 0.5 + 0.22, 0.2, WL)
	b.reset()
	for k in 5:
		var wx := cx - w * 0.5 + w * (k + 0.5) / 5.0
		if k != 2:
			_window(b, wx, fy + 0.2, cz + d * 0.5, 0.18, 0.26)
	_door(b, cx, fy, cz + d * 0.5, 0.34, 0.5)
	for k in 3:
		_window(b, cx + w * 0.5, fy + 0.2, cz - d * 0.5 + d * (k + 0.5) / 3.0, 0.18, 0.26, true)
	var ry := fy + wh
	b.hip(w + 0.9, 0.42, d + 0.9, cx, ry, cz, roof, w * 0.75)
	b.box(w * 0.72, 0.18, d * 0.6, cx, ry + 0.34, cz, wall.lightened(0.06), MB.WOOD)
	for k in 4:
		b.box(0.16, 0.1, 0.02, cx - w * 0.27 + k * w * 0.18, ry + 0.38, cz + d * 0.3 + 0.005, GLOWC, MB.GLOW, Vector3.ZERO, 0.0)
	b.gable(w * 0.72 + 0.5, 0.62, d * 0.6 + 0.46, cx, ry + 0.52, cz, roof.lightened(0.04), false, 0.2)
	_finial(b, cx + w * 0.36 + 0.22, ry + 1.34, cz, false, ROYAL if lvl >= 3 else WD)
	_finial(b, cx - w * 0.36 - 0.22, ry + 1.34, cz, false, ROYAL if lvl >= 3 else WD)
	if lvl >= 3:
		# third tier
		b.box(w * 0.3, 0.14, d * 0.3, cx, ry + 1.0, cz, wall.lightened(0.06), MB.WOOD)
		b.gable(w * 0.3 + 0.4, 0.4, d * 0.3 + 0.4, cx, ry + 1.12, cz, roof.lightened(0.08), false, 0.14)
		b.sph(0.06, cx, ry + 1.62, cz, ROYAL, MB.GOLD, Vector3(1, 1.6, 1), 7, 5)
		b.cyl(0.0, 0.03, 0.16, cx, ry + 1.68, cz, ROYAL, MB.GOLD, 6)
	# grand porch and stairs
	var pz := cz + d * 0.5 + 0.48
	b.box(0.8, 0.05, 0.6, cx, st, pz, WM, MB.WOOD)
	for sx: float in [-1.0, 1.0]:
		b.cyl(0.035, 0.04, st, cx + sx * 0.34, 0, pz + 0.24, WD, MB.WOOD, 6)
		b.box(0.05, 0.6, 0.05, cx + sx * 0.35, st + 0.05, pz + 0.24, RED.darkened(0.15) if lvl >= 2 else WD, MB.WOOD)
	b.gable(0.86, 0.3, 0.95, cx, st + 0.65, pz + 0.05, roof, true, 0.08)
	_finial(b, cx, st + 1.03, pz + 0.5, true, ROYAL if lvl >= 3 else WD)
	_stairs(b, cx, pz + 0.3, 0.5, st, 4, true)
	# wings
	if lvl >= 2:
		var ry2 := _house(b, 3.42, 1.2, 0.72, 0.95, st - 0.08, 0.46, 0.44, wall.lightened(0.04), roof, true, 0.1, MB.WOOD)
		_window(b, 3.42, st + 0.17, 1.675, 0.18, 0.2)
		_window(b, 3.78, st + 0.17, 1.2, 0.2, 0.2, true)
	if lvl >= 4:
		_house(b, 0.58, 1.2, 0.72, 0.95, st - 0.08, 0.46, 0.44, wall.lightened(0.04), roof, true, 0.1, MB.WOOD)
		_window(b, 0.58, st + 0.17, 1.675, 0.18, 0.2)
	# banners, lamps and court furniture
	Props.banner(b, cx - 0.62, 3.55, 1.5, ROYAL)
	Props.banner(b, cx + 0.62, 3.55, 1.5, ROYAL)
	Props.pelita(b, cx - 0.42, 3.75, 0.62)
	Props.pelita(b, cx + 0.42, 3.75, 0.62)
	if lvl >= 2:
		Props.banner(b, 0.25, 3.7, 1.3, RED)
		Props.banner(b, 3.75, 3.7, 1.3, RED)
	if lvl >= 3:
		# palisade corners and gate posts
		for px: float in [0.12, 3.88]:
			b.box(0.12, 0.5, 0.12, px, 0, 3.88, LIME, MB.STONE)
			b.hip(0.2, 0.1, 0.2, px, 0.5, 3.88, RED, 0.0, false, MB.TILE)
		Props.fence(b, 0.12, 3.88, 1.3, 3.88, 0.24, RED.darkened(0.2))
		Props.fence(b, 2.7, 3.88, 3.88, 3.88, 0.24, RED.darkened(0.2))
	if lvl >= 4:
		# royal drums (nobat) pavilion
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				b.cyl(0.025, 0.03, 0.55, 3.35 + sx * 0.25, 0, 3.0 + sz * 0.25, RED.darkened(0.1), MB.WOOD, 5)
		b.hip(0.86, 0.3, 0.86, 3.35, 0.55, 3.0, roof)
		b.cyl(0.1, 0.085, 0.22, 3.35, 0, 3.0, RED, MB.WOOD, 8)
		b.cyl(0.095, 0.095, 0.012, 3.35, 0.22, 3.0, LIME, MB.COL, 8)
	if lvl >= 5:
		for px: float in [0.6, 3.4]:
			b.cyl(0.05, 0.06, 0.5, px, 0, 3.3, LIME, MB.STONE, 8)
			b.sph(0.09, px, 0.58, 3.3, ROYAL, MB.GOLD, Vector3.ONE, 8, 5)
		b.sph(0.05, cx, ry + 1.86, cz, ROYAL, MB.GOLD, Vector3.ONE, 6, 4)
	Props.jar(b, cx - 1.0, 0, 2.9, Color(0.3, 0.4, 0.6))
	Props.jar(b, cx + 1.05, 0, 2.95, Color(0.3, 0.4, 0.6))

# ---------- ships (bow toward +z) ----------

## Ship's hull lofted through stations [z, half width, keel y, rail y, deck y] from stern to bow.
## bands = [[height fraction, colour], ...] paints the planking from the waterline up.
static func _hull(b: MB, st: Array, bands: Array, rail: Color, deck: Color, rail_r := 0.022) -> void:
	var fr := [0.0]
	var cols := []
	for q: Array in bands:
		fr.append(q[0])
		cols.append(q[1])
	var axis0 := Vector3(0, 0.3, float(st[0][0]))
	var axis1 := Vector3(0, 0.3, float(st[st.size() - 1][0]))
	var ends := [PackedVector3Array(), PackedVector3Array()]
	var left := PackedVector3Array()
	var right := PackedVector3Array()
	for sx: float in [1.0, -1.0]:
		var rows := []
		for f: float in fr:
			var row := PackedVector3Array()
			for s: Array in st:
				row.append(Vector3(sx * float(s[1]) * lerpf(0.42, 1.0, pow(f, 0.55)), lerpf(s[2], s[3], f), s[0]))
			rows.append(row)
		_w_skin(b, rows, cols, MB.WOOD, axis0, axis1)
		var top := PackedVector3Array()
		var foot := PackedVector3Array()
		for s: Array in st:
			top.append(Vector3(sx * maxf(0.0, float(s[1]) - 0.004), s[3], s[0]))
			foot.append(Vector3(sx * maxf(0.0, float(s[1]) - 0.025), s[4], s[0]))
		_w_skin(b, [foot, top], [deck.darkened(0.15)], MB.WOOD, axis0, axis1, true)   # inside of the bulwark
		b.tube(rows[rows.size() - 1], rail_r, rail, MB.WOOD, 4, -1.0, 0.2, false)
		for q in rows.size():
			var kk := q if sx > 0.0 else rows.size() - 1 - q
			ends[0].append((rows[kk] as PackedVector3Array)[0])
			ends[1].append((rows[kk] as PackedVector3Array)[st.size() - 1])
		if sx > 0.0:
			right = foot
		else:
			left = foot
	var under := Vector3(0, -40, 0)
	_w_skin(b, [left, right], [deck], MB.WOOD, under, under)
	for e in 2:
		if float(st[0 if e == 0 else st.size() - 1][1]) > 0.03:
			_w_poly(b, ends[e], (cols[cols.size() - 1] as Color).darkened(0.08), MB.WOOD, Vector3(0, 0, -1.0 if e == 0 else 1.0))

static func _junk(b: MB) -> void:
	# Ming treasure-fleet junk: flat bow, high painted stern castle, battened red lug sails
	var hull := Color(0.46, 0.27, 0.18)
	var teal := Color(0.16, 0.42, 0.42)
	var st := [[-1.75, 0.36, 0.1, 0.9, 0.5], [-1.4, 0.44, 0.0, 0.76, 0.46], [-1.0, 0.49, -0.08, 0.62, 0.42], [-0.5, 0.51, -0.12, 0.52, 0.4], [0.0, 0.52, -0.12, 0.48, 0.38], [0.5, 0.51, -0.12, 0.48, 0.38], [0.95, 0.46, -0.09, 0.53, 0.4], [1.35, 0.36, 0.0, 0.62, 0.45], [1.68, 0.24, 0.16, 0.74, 0.54]]
	_hull(b, st, [[0.3, hull.darkened(0.35)], [0.52, hull], [0.6, Color(0.93, 0.88, 0.76)], [0.84, RED.darkened(0.12)], [0.92, ROYAL], [1.0, teal]], WL, WM, 0.026)
	# bow boards with the dragon face, eyes and anchor
	_w_eyes(b, 0.375, 0.42, 1.4, 0.075, 0.35)
	b.box(0.34, 0.2, 0.02, 0, 0.42, 1.68, RED, MB.CARVE, Vector3(-0.35, 0, 0))
	_w_disc(b, Vector3(0, 0.6, 1.71), Vector3(0, -0.2, 1).normalized(), 0.075, ROYAL, MB.GOLD, 10)
	b.box(0.62, 0.04, 0.06, 0, 0.74, 1.66, ROYAL, MB.GOLD)
	_w_bar(b, Vector3(0.33, 0.68, 1.4), Vector3(0.45, 0.3, 1.36), 0.018, W_IRON, 5, -1.0, MB.COL)
	_w_bar(b, Vector3(0.43, 0.3, 1.24), Vector3(0.45, 0.3, 1.48), 0.016, W_IRON, 5, 0.006, MB.COL)
	# row of cabin ports, lit at night, and mooring wales
	for k in 6:
		for s: float in [-1.0, 1.0]:
			b.box(0.014, 0.075, 0.1, s * 0.508, 0.275, -0.85 + k * 0.29, GLOWC, MB.GLOW, Vector3(0, 0, s * -0.1), 0.0)
	# stern castle: two decks of cabins with tiled roofs, galleries and a painted transom
	b.box(0.76, 0.36, 0.86, 0, 0.46, -1.24, hull.lightened(0.1), MB.WOOD)
	b.box(0.92, 0.035, 1.0, 0, 0.82, -1.26, WM, MB.WOOD)
	b.box(0.93, 0.03, 1.02, 0, 0.8, -1.26, ROYAL, MB.GOLD)
	b.box(0.6, 0.3, 0.6, 0, 0.855, -1.34, RED.darkened(0.08), MB.WOOD)
	b.roof(0.96, 0.24, 0.86, 0, 1.15, -1.34, teal, true, 0.35, 0.1, 0.06, 0.035, MB.TILE, true, RED.darkened(0.2), 0.08)
	b.box(0.045, 0.045, 0.8, 0, 1.375, -1.34, ROYAL, MB.GOLD)
	for s: float in [-1.0, 1.0]:
		_w_bud(b, 0, 1.47, -1.34 + s * 0.45, 0.8)
		for k in 2:
			b.box(0.014, 0.14, 0.15, s * 0.385, 0.56, -1.42 + k * 0.32, GLOWC, MB.GLOW, Vector3.ZERO, 0.0)
			b.box(0.014, 0.13, 0.13, s * 0.305, 0.93, -1.48 + k * 0.28, GLOWC, MB.GLOW, Vector3.ZERO, 0.0)
		for k in 6:   # gallery balustrade
			_w_bar(b, Vector3(s * 0.44, 0.85, -1.74 + k * 0.19), Vector3(s * 0.44, 0.98, -1.74 + k * 0.19), 0.011, RED, 4, -1.0, MB.COL)
		_w_bar(b, Vector3(s * 0.44, 0.98, -1.76), Vector3(s * 0.44, 0.98, -0.77), 0.014, ROYAL, 4, -1.0, MB.GOLD)
		b.box(0.012, 0.045, 0.86, s * 0.386, 0.75, -1.24, ROYAL, MB.CARVE)
	for k in 5:
		_w_bar(b, Vector3(-0.44 + k * 0.22, 0.85, -0.78), Vector3(-0.44 + k * 0.22, 0.98, -0.78), 0.011, RED, 4, -1.0, MB.COL)
		_w_bar(b, Vector3(-0.44 + k * 0.22, 0.85, -1.75), Vector3(-0.44 + k * 0.22, 0.98, -1.75), 0.011, RED, 4, -1.0, MB.COL)
	for z: float in [-0.78, -1.75]:
		_w_bar(b, Vector3(-0.44, 0.98, z), Vector3(0.44, 0.98, z), 0.014, ROYAL, 4, -1.0, MB.GOLD)
	b.box(0.17, 0.26, 0.014, 0, 0.47, -0.8, RED.darkened(0.25), MB.WOOD)
	b.box(0.6, 0.24, 0.02, 0, 0.5, -1.765, RED, MB.CARVE)   # carved transom with a sun disc
	_w_disc(b, Vector3(0, 0.62, -1.782), Vector3(0, 0, -1), 0.1, ROYAL, MB.GOLD, 12)
	for s: float in [-0.2, 0.2]:
		b.box(0.1, 0.11, 0.014, s, 0.57, -1.782, GLOWC, MB.GLOW, Vector3.ZERO, 0.0)
	b.extrude(PackedVector2Array([Vector2(-0.16, -0.15), Vector2(0.06, -0.15), Vector2(0.03, 0.42), Vector2(-0.06, 0.42)]), 0.035, 0, 0.0, -1.8, hull.darkened(0.3), MB.WOOD, Vector3(0, -PI * 0.5, 0))
	for s: float in [-1.0, 1.0]:   # great stern lanterns
		_w_bar(b, Vector3(s * 0.34, 0.95, -1.76), Vector3(s * 0.36, 1.22, -1.86), 0.014, ROYAL, 4, -1.0, MB.GOLD)
		_w_lantern(b, s * 0.36, 1.23, -1.87, 0.055, Color(1.0, 0.34, 0.18))
	# masts and sails
	for m: Array in [[1.2, 1.55, 0.62, 0.95, 5, -0.12], [0.36, 2.5, 1.12, 1.6, 7, 0.0], [-0.62, 1.95, 0.72, 1.08, 5, 0.03]]:
		var mz: float = m[0]
		var mh: float = m[1]
		_w_bar(b, Vector3(0, 0.38, mz), Vector3(0, 0.38 + mh, mz - float(m[5]) * mh), 0.045, WD, 7, 0.024)
		_w_lug(b, mz - float(m[5]) * 0.6, 0.72 if mh > 2.0 else 0.95 if mz < 0.0 else 0.8, m[2], m[3], 0.2, m[4], Color(0.8, 0.26, 0.16))
		_w_bud(b, 0, 0.37 + mh, mz - float(m[5]) * mh, 0.8)
		_w_pennant(b, 0, 0.36 + mh, mz - float(m[5]) * mh, Vector3(0.1, 0, -1).normalized(), 0.42 if mh > 2.0 else 0.28, 0.13, ROYAL, RED)
	for s: float in [-1.0, 1.0]:
		_w_bar(b, Vector3(s * 0.5, 0.5, 0.62), Vector3(0, 2.6, 0.36), 0.005, W_ROPE, 3, -1.0, MB.COL)
		_w_bar(b, Vector3(s * 0.5, 0.5, 0.05), Vector3(0, 2.6, 0.36), 0.005, W_ROPE, 3, -1.0, MB.COL)
	for s: float in [-1.0, 1.0]:   # red balustrade along the waist, gilt rosettes on the sheer strake
		for k in 7:
			var z := -0.58 + k * 0.2
			_w_bar(b, Vector3(s * 0.5, 0.46, z), Vector3(s * 0.5, 0.63, z), 0.011, RED, 4, -1.0, MB.COL)
		_w_bar(b, Vector3(s * 0.5, 0.63, -0.6), Vector3(s * 0.5, 0.63, 0.64), 0.014, ROYAL, 4, -1.0, MB.GOLD)
	# deck cargo
	b.box(0.4, 0.05, 0.3, 0, 0.385, 0.76, WM, MB.WOOD)
	b.box(0.34, 0.02, 0.24, 0, 0.435, 0.76, BAMBOO, MB.WEAVE)
	_w_chest(b, 0.3, 0.385, 0.42, 0.14, Color(0.5, 0.2, 0.14), PI * 0.5)
	_w_bale(b, 0.3, 0.385, 0.08, 0.2, 0.13, 0.18, Color(0.2, 0.42, 0.62), MB.SONGKET)
	_w_ming(b, 0.34, 0.385, -0.2, 0.75)
	_w_ming(b, 0.18, 0.385, -0.28, 0.65)
	Props.barrel(b, -0.3, 0.385, 0.3)
	_w_coil(b, 0.0, 0.47, 1.36, 0.07)
	for s: float in [-1.0, 1.0]:
		_w_lantern(b, s * 0.34, 0.98, 1.5, 0.042)
		_w_bar(b, Vector3(s * 0.28, 0.68, 1.52), Vector3(s * 0.34, 0.98, 1.5), 0.01, WD)

static func _dhow(b: MB) -> void:
	# Gujarati trading dhow: raked bow, carved stern, one great lateen sail
	var hull := Color(0.55, 0.36, 0.21)
	var st := [[-1.4, 0.3, 0.1, 0.72, 0.42], [-1.1, 0.37, -0.02, 0.6, 0.4], [-0.7, 0.42, -0.1, 0.48, 0.34], [-0.2, 0.44, -0.12, 0.4, 0.3], [0.3, 0.42, -0.12, 0.38, 0.29], [0.75, 0.34, -0.09, 0.43, 0.32], [1.1, 0.21, -0.02, 0.52, 0.39], [1.4, 0.07, 0.14, 0.66, 0.54], [1.55, 0.02, 0.32, 0.76, 0.68]]
	_hull(b, st, [[0.34, Color(0.88, 0.84, 0.74)], [0.42, hull.darkened(0.3)], [0.74, hull], [0.86, Color(0.2, 0.5, 0.52)], [1.0, hull.lightened(0.08)]], WL, WL.darkened(0.12), 0.022)
	# stem post with a gilded scroll, bowsprit
	b.tube(PackedVector3Array([Vector3(0, 0.02, 1.36), Vector3(0, 0.45, 1.53), Vector3(0, 0.84, 1.64), Vector3(0, 0.92, 1.58)]), 0.03, WD, MB.WOOD, 5, 0.02)
	b.sph(0.035, 0, 0.9, 1.56, ROYAL, MB.GOLD, Vector3.ONE, 6, 4)
	# rosettes and arched windows along the carved poop
	for s: float in [-1.0, 1.0]:
		for k in 3:
			b.box(0.014, 0.1, 0.08, s * (0.395 - 0.025 * k), 0.43, -0.93 - k * 0.17, GLOWC, MB.GLOW, Vector3(0, s * 0.14, s * -0.15), 0.0)
		for k in 5:
			var i := k + 2.0
			var sp: Array = st[k + 2]
			_w_disc(b, Vector3(s * (float(sp[1]) * 0.965 + 0.012), lerpf(sp[2], sp[3], 0.8), sp[0]), Vector3(s, 0.1, 0.02 * i).normalized(), 0.03, ROYAL, MB.GOLD, 6)
	b.box(0.56, 0.28, 0.02, 0, 0.4, -1.415, Color(0.2, 0.5, 0.52), MB.CARVE)
	for k in 3:
		b.box(0.1, 0.13, 0.012, -0.17 + k * 0.17, 0.47, -1.43, GLOWC, MB.GLOW, Vector3.ZERO, 0.0)
	b.extrude(PackedVector2Array([Vector2(-0.32, 0), Vector2(0.32, 0), Vector2(0.2, 0.1), Vector2(0, 0.15), Vector2(-0.2, 0.1)]), 0.035, 0, 0.7, -1.41, ROYAL.darkened(0.05), MB.GOLD)
	b.extrude(PackedVector2Array([Vector2(-0.15, -0.15), Vector2(0.05, -0.15), Vector2(0.02, 0.4), Vector2(-0.05, 0.4)]), 0.03, 0, 0.0, -1.44, hull.darkened(0.4), MB.WOOD, Vector3(0, -PI * 0.5, 0))
	# poop deck with an awning for the nakhoda
	_w_planks(b, -0.33, 0.33, -1.36, -0.72, 0.56, 6, true, WL, 0.03, 0.0)
	for x: float in [-0.3, 0.3]:
		for z: float in [-1.3, -0.8]:
			_w_bar(b, Vector3(x, 0.55, z), Vector3(x, 1.0, z), 0.014, WD)
	b.sway = 0.12
	var under := Vector3(0, -40, -1)
	var aw := []
	for k in 5:
		var t := k / 4.0
		var h := 1.0 + 0.09 * sin(t * PI)
		aw.append(PackedVector3Array([Vector3(-0.38 + 0.76 * t, h, -1.4), Vector3(-0.38 + 0.76 * t, h - 0.025, -1.05), Vector3(-0.38 + 0.76 * t, h, -0.72)]))
	_w_skin(b, aw, [RED, Color(0.95, 0.88, 0.7), RED, Color(0.95, 0.88, 0.7)], MB.LEAF, under, under)
	b.sway = 0.0
	_w_lantern(b, 0.3, 1.0, -0.74, 0.045, Color(1.0, 0.7, 0.3))
	_w_lantern(b, 0.0, 0.98, -1.44, 0.05, Color(1.0, 0.7, 0.3))
	b.box(0.34, 0.012, 0.26, 0.05, 0.565, -1.05, Color(0.62, 0.14, 0.2), MB.SONGKET)
	# raked mast, long yard and lateen sail
	var foot := Vector3(0, 0.28, 0.2)
	var head := Vector3(0, 2.1, 0.5)
	_w_bar(b, foot, head, 0.045, WD, 7, 0.026)
	var ya := Vector3(0.05, 0.74, 1.5)
	var yb := Vector3(0.05, 2.86, -0.62)
	var clew := Vector3(0.12, 0.78, -0.78)
	b.tube(PackedVector3Array([ya + Vector3(0, -0.06, 0.06), ya.lerp(yb, 0.5) + Vector3(0.02, 0.04, 0.03), yb + Vector3(0, 0.05, -0.05)]), 0.024, WL, MB.WOOD, 5, 0.014)
	b.sway = 0.18
	var rows := []
	for k in 9:
		var v := k / 8.0
		var row := PackedVector3Array()
		for j in 7:
			var u := 0.04 + 0.96 * j / 6.0
			var p := ya.lerp(yb, u).lerp(ya.lerp(clew, u), v)
			p += Vector3(1, 0, -0.25).normalized() * sin(v * PI) * (0.08 + 0.2 * sin(u * PI * 0.8))
			row.append(p)
		rows.append(row)
	var cream := Color(0.95, 0.89, 0.74)
	_w_skin(b, rows, [cream, cream.darkened(0.05), RED.lightened(0.08), cream, cream.darkened(0.05), RED.lightened(0.08), cream, cream.darkened(0.05)], MB.LEAF, Vector3(-60, 0, 0), Vector3(-60, 0, 0))
	b.sway = 0.0
	_w_bar(b, clew, Vector3(0.2, 0.6, -1.25), 0.006, W_ROPE, 3, -1.0, MB.COL)
	for s: float in [-1.0, 1.0]:
		_w_bar(b, Vector3(s * 0.42, 0.4, 0.0), head - Vector3(0, 0.08, 0), 0.006, W_ROPE, 3, -1.0, MB.COL)
		_w_bar(b, Vector3(s * 0.42, 0.4, -0.3), head - Vector3(0, 0.08, 0), 0.006, W_ROPE, 3, -1.0, MB.COL)
	_w_bud(b, 0, 2.09, 0.5, 0.7)
	_w_pennant(b, 0.05, 2.93, -0.68, Vector3(0.1, 0, -1).normalized(), 0.42, 0.13, Color(0.2, 0.55, 0.4))
	# small mizzen
	_w_bar(b, Vector3(0, 0.56, -0.95), Vector3(0, 1.62, -0.9), 0.024, WD, 6, 0.014)
	b.sway = 0.15
	var ma := Vector3(0.03, 1.1, -0.42)
	var mb := Vector3(0.03, 1.98, -1.32)
	b.tube(PackedVector3Array([ma, mb]), 0.014, WL, MB.WOOD, 4)
	_w_skin(b, [PackedVector3Array([ma, ma.lerp(mb, 0.5), mb]), PackedVector3Array([ma, Vector3(0.12, 1.3, -0.95), Vector3(0.1, 1.55, -1.42)]), PackedVector3Array([ma, Vector3(0.09, 1.1, -0.95), Vector3(0.04, 1.12, -1.48)])], [cream, RED.lightened(0.08)], MB.LEAF, Vector3(-60, 0, 0), Vector3(-60, 0, 0))
	b.sway = 0.0
	# cargo amidships: sacks, jars, cloth and date baskets
	_w_opensack(b, 0.2, 0.3, 0.5, Color(0.85, 0.48, 0.12), 0.075)
	_w_opensack(b, 0.02, 0.31, 0.62, Color(0.45, 0.24, 0.15), 0.075)
	_w_opensack(b, 0.22, 0.31, 0.7, Color(0.92, 0.78, 0.36), 0.065)
	_w_bale(b, 0.18, 0.3, -0.06, 0.26, 0.14, 0.2, Color(0.66, 0.18, 0.22), MB.SONGKET)
	_w_bale(b, 0.18, 0.3, -0.34, 0.26, 0.13, 0.2, Color(0.2, 0.36, 0.62), MB.SONGKET)
	_w_bale(b, 0.16, 0.45, -0.2, 0.22, 0.11, 0.18, Color(0.9, 0.68, 0.25), MB.SONGKET)
	Props.jar(b, -0.2, 0.3, 0.1, Color(0.66, 0.4, 0.26))
	Props.jar(b, -0.24, 0.3, -0.12, Color(0.55, 0.34, 0.22))
	_w_coil(b, 0, 0.4, 1.06, 0.06)

static func _lanun_boat(b: MB) -> void:
	# pirate perahu: black lean hull, outriggers, a ragged tanja sail and a brass swivel gun
	var hull := Color(0.2, 0.17, 0.17)
	var st := [[-1.12, 0.05, 0.2, 0.6, 0.45], [-0.9, 0.17, 0.05, 0.44, 0.32], [-0.5, 0.27, -0.06, 0.33, 0.24], [0.0, 0.3, -0.08, 0.29, 0.2], [0.5, 0.26, -0.06, 0.31, 0.22], [0.88, 0.16, 0.04, 0.41, 0.31], [1.15, 0.03, 0.2, 0.58, 0.48]]
	_hull(b, st, [[0.42, hull.darkened(0.3)], [0.78, hull], [0.9, RED.darkened(0.15)], [1.0, hull.lightened(0.05)]], Color(0.42, 0.3, 0.2), Color(0.36, 0.27, 0.19), 0.018)
	b.tube(PackedVector3Array([Vector3(0, 0.3, 1.1), Vector3(0, 0.62, 1.2), Vector3(0, 0.78, 1.14)]), 0.028, RED.darkened(0.2), MB.WOOD, 5, 0.012)
	b.tube(PackedVector3Array([Vector3(0, 0.35, -1.08), Vector3(0, 0.72, -1.2), Vector3(0, 0.88, -1.1)]), 0.028, RED.darkened(0.2), MB.WOOD, 5, 0.012)
	_w_eyes(b, 0.2, 0.3, 0.8, 0.045, 0.4)
	for s: float in [-1.0, 1.0]:   # bamboo outriggers
		b.tube(PackedVector3Array([Vector3(s * 0.62, 0.1, -0.78), Vector3(s * 0.62, 0.04, -0.4), Vector3(s * 0.62, 0.04, 0.45), Vector3(s * 0.62, 0.11, 0.82)]), 0.03, BAMBOO.darkened(0.15), MB.COL, 5)
		for z: float in [-0.42, 0.4]:
			b.tube(PackedVector3Array([Vector3(0, 0.33, z), Vector3(s * 0.4, 0.29, z), Vector3(s * 0.62, 0.07, z)]), 0.015, WM, MB.WOOD, 4)
		for k in 3:   # raiders' shields on the rail
			_w_disc(b, Vector3(s * (0.3 - 0.015 * absf(k - 1.0)), 0.3, -0.3 + k * 0.24), Vector3(s, 0.1, 0), 0.075, [RED, Color(0.75, 0.6, 0.3), RED][k], MB.COL, 8)
			_w_disc(b, Vector3(s * (0.306 - 0.015 * absf(k - 1.0)), 0.3, -0.3 + k * 0.24), Vector3(s, 0.1, 0), 0.028, W_IRON.darkened(0.3), MB.COL, 6)
		for k in 3:   # oars
			_w_bar(b, Vector3(s * 0.2, 0.34, -0.62 + k * 0.24), Vector3(s * 0.78, -0.05, -0.8 + k * 0.24), 0.01, WM, 4)
	# tripod mast and tattered sail
	_w_bar(b, Vector3(0.0, 0.2, 0.18), Vector3(0, 1.62, 0.1), 0.03, WD, 6, 0.018)
	b.base = Transform3D(Basis(Vector3.UP, 0.85), Vector3(0, 0, 0.1)) * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.1))   # sail swung to the wind
	b.sway = 0.25
	var top := PackedVector3Array()
	var mid := PackedVector3Array()
	var low := PackedVector3Array()
	for j in 9:
		var u := j / 8.0
		var z := 0.62 - 1.16 * u
		var bel := 0.05 + 0.16 * sin(u * PI)
		top.append(Vector3(0.05, 1.28 + 0.34 * u, z * 0.92))
		mid.append(Vector3(0.05 + bel, 0.92 + 0.2 * u, z))
		low.append(Vector3(0.05 + bel * 0.7, 0.55 + 0.1 * u + [0.0, 0.12, 0.02, 0.2, 0.04, 0.0, 0.16, 0.05, 0.13][j], z))
	var dark := Color(0.23, 0.18, 0.2)
	_w_skin(b, [top, mid, low], [dark, dark.lightened(0.05)], MB.LEAF, Vector3(-60, 0, 0), Vector3(-60, 0, 0))
	# sewn patch and crossed white parang mark
	_w_poly(b, PackedVector3Array([Vector3(0.2, 1.24, -0.24), Vector3(0.2, 1.28, -0.38), Vector3(0.235, 1.12, -0.4), Vector3(0.235, 1.09, -0.26)]), Color(0.5, 0.3, 0.22), MB.LEAF, Vector3(1, 0.2, 0))
	for s: float in [-1.0, 1.0]:
		var hilt := Vector3(0.262, 0.92, 0.12 + s * 0.17)
		var tip := Vector3(0.262, 1.24, 0.12 - s * 0.16)
		var w := Vector3(0, 0.022, s * 0.022)
		_w_poly(b, PackedVector3Array([hilt.lerp(tip, 0.2) - w * 0.5, hilt.lerp(tip, 0.2) + w * 0.5, hilt.lerp(tip, 0.75) + w * 1.3, tip, hilt.lerp(tip, 0.75) - w * 0.4]), LIME, MB.LEAF, Vector3(1, 0, 0))
		_w_poly(b, PackedVector3Array([hilt - w * 0.6, hilt + w * 0.6, hilt.lerp(tip, 0.18) + w * 0.6, hilt.lerp(tip, 0.18) - w * 0.6]), RED, MB.LEAF, Vector3(1, 0, 0))
	_w_bar(b, Vector3(0.05, 1.26, 0.64), Vector3(0.05, 1.64, -0.56), 0.017, WM, 4)
	b.reset()
	_w_pennant(b, 0, 1.72, 0.1, Vector3(0.1, 0, -1).normalized(), 0.34, 0.12, RED, Color(0.12, 0.1, 0.1))
	_w_bar(b, Vector3(0, 1.58, 0.1), Vector3(0, 1.74, 0.1), 0.012, WD)
	# brass gun in the bow, plunder amidships, a stern lamp
	b.lathe(PackedVector2Array([Vector2(0.012, -0.13), Vector2(0.036, -0.1), Vector2(0.03, 0.0), Vector2(0.023, 0.18), Vector2(0.032, 0.21)]), 0, 0.46, 0.8, Color(0.74, 0.52, 0.22), MB.GOLD, 7, Vector3(PI * 0.5, 0, 0), 0.0)
	_w_bar(b, Vector3(0, 0.3, 0.78), Vector3(0, 0.46, 0.78), 0.018, W_IRON, 4, -1.0, MB.COL)
	_w_chest(b, 0.05, 0.22, -0.32, 0.13, Color(0.42, 0.16, 0.12), PI * 0.5)
	Props.sack(b, -0.1, 0.2, -0.05)
	_w_lantern(b, 0, 0.92, -1.06, 0.04)

static func _buffalo(b: MB, x: float, z: float, ry: float) -> void:
	b.at(x, 0, z, ry)
	var c := Color(0.36, 0.33, 0.35)
	b.sph(0.15, 0, 0.26, -0.02, c, MB.COL, Vector3(0.86, 0.8, 1.45), 9, 6)
	b.sph(0.1, 0, 0.33, 0.1, c, MB.COL, Vector3(0.95, 0.7, 1.1), 7, 4)
	_w_bar(b, Vector3(0, 0.3, 0.14), Vector3(0, 0.32, 0.28), 0.085, c, 6, 0.062, MB.COL)
	b.sph(0.072, 0, 0.325, 0.31, c.lightened(0.04), MB.COL, Vector3(0.9, 0.9, 1.3), 7, 5)
	b.sph(0.045, 0, 0.29, 0.385, c.lightened(0.18), MB.COL, Vector3(1, 0.75, 0.75), 6, 4)
	for s: float in [-1.0, 1.0]:
		b.tube(PackedVector3Array([Vector3(s * 0.04, 0.375, 0.27), Vector3(s * 0.13, 0.39, 0.23), Vector3(s * 0.19, 0.42, 0.15), Vector3(s * 0.17, 0.45, 0.06)]), 0.02, Color(0.6, 0.54, 0.47), MB.COL, 5, 0.004)
		_w_poly(b, PackedVector3Array([Vector3(s * 0.06, 0.35, 0.27), Vector3(s * 0.12, 0.35, 0.24), Vector3(s * 0.14, 0.32, 0.25), Vector3(s * 0.07, 0.32, 0.28)]), c.darkened(0.15), MB.LEAF, Vector3(0, 0.5, 1))
		b.box(0.012, 0.016, 0.018, s * 0.06, 0.34, 0.345, Color(0.06, 0.05, 0.05))
		for sz: float in [-0.14, 0.12]:
			b.cyl(0.036, 0.024, 0.18, s * 0.075, 0, sz, c.darkened(0.18), MB.COL, 5)
	_w_bar(b, Vector3(0, 0.32, -0.23), Vector3(0.02, 0.12, -0.27), 0.012, c.darkened(0.2), 4, 0.018, MB.COL)
	b.reset()

# ---------- workshop kit: small pieces shared by the farms, workshops, harbour and ships ----------

const W_IRON := Color(0.36, 0.38, 0.42)
const W_STEEL := Color(0.82, 0.8, 0.76)
const W_ROPE := Color(0.74, 0.63, 0.42)
const W_STRAW := Color(0.9, 0.76, 0.4)
const W_STONE := Color(0.76, 0.73, 0.67)
const W_BARK := Color(0.42, 0.31, 0.22)
const W_GRASS := Color(0.45, 0.62, 0.27)

## Repeatable pseudo-random number 0..1 (these models take no rng).
static func _w_h(k: int, s := 0) -> float:
	var v := sin(float(k) * 12.9898 + float(s) * 78.233 + 4.1) * 43758.5453
	return v - floorf(v)

## Roof material by level: attap thatch, then ironwood shingles.
static func _w_rm() -> float:
	return MB.SHINGLE if LV >= 3 else MB.THATCH

## Straight round bar between two points: struts, poles, ropes, handles.
static func _w_bar(b: MB, p0: Vector3, p1: Vector3, r: float, col: Color, seg := 4, r1 := -1.0, mat := MB.WOOD, caps := false) -> void:
	b.tube(PackedVector3Array([p0, p1]), r, col, mat, seg, r1, 0.2, caps)

## Slack rope between two points.
static func _w_rope(b: MB, p0: Vector3, p1: Vector3, sag := 0.08, r := 0.007, col := W_ROPE) -> void:
	var pts := PackedVector3Array()
	for k in 5:
		var t := k / 4.0
		pts.append(p0.lerp(p1, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0))
	b.tube(pts, r, col, MB.COL, 3, -1.0, 0.2, false)

## Smooth skin over rows of points (all rows the same length). One colour per band, or one per row for a gradient.
## The surface faces away from the segment a..c (towards it when inward).
static func _w_skin(b: MB, rows: Array, cols: Array, mat: float, a: Vector3, c: Vector3, inward := false, smooth := true) -> void:
	var buf := b._buf(mat)
	var m2 := Vector2(mat, 0)
	var n := (rows[0] as PackedVector3Array).size()
	var vrun := 0.0
	var per_row := cols.size() == rows.size()
	for k in rows.size() - 1:
		var i0 := buf.v.size()
		var r0: PackedVector3Array = rows[k]
		var r1: PackedVector3Array = rows[k + 1]
		var dl := r0[n >> 1].distance_to(r1[n >> 1])
		for e in 2:
			var row := r0 if e == 0 else r1
			var lo: PackedVector3Array = rows[maxi(k + e - 1, 0)] if smooth else r0
			var hi: PackedVector3Array = rows[mini(k + e + 1, rows.size() - 1)] if smooth else r1
			var run := 0.0
			var cc := b._shaded(cols[k + e] if per_row else cols[k % cols.size()], 1.0)
			for j in n:
				var p := row[j]
				if j > 0:
					run += p.distance_to(row[j - 1])
				var nn := (row[mini(j + 1, n - 1)] - row[maxi(j - 1, 0)]).cross(hi[j] - lo[j])
				if nn.length_squared() < 0.0000000001:
					nn = p - Geometry3D.get_closest_point_to_segment(p, a, c)
				if nn.dot(p - Geometry3D.get_closest_point_to_segment(p, a, c)) < 0.0:
					nn = -nn
				if inward:
					nn = -nn
				buf.v.append(b.base * p); buf.n.append((b.base.basis * nn).normalized())
				buf.c.append(cc); buf.uv.append(Vector2(run, vrun + e * dl)); buf.uv2.append(m2)
		for j in n - 1:
			b._face(buf, i0 + j, i0 + j + n + 1, i0 + j + 1)
			b._face(buf, i0 + j, i0 + j + n, i0 + j + n + 1)
		vrun += dl

## Flat convex polygon facing `face`. With MB.LEAF it is visible from both sides (cloth, hides, blades).
static func _w_poly(b: MB, pts: PackedVector3Array, col: Color, mat: float, face: Vector3) -> void:
	var buf := b._buf(mat)
	var i0 := buf.v.size()
	var nn := (b.base.basis * face).normalized()
	for p in pts:
		buf.v.append(b.base * p); buf.n.append(nn); buf.c.append(b._shaded(col, 1.0))
		var uv := Vector2(p.x, p.z)
		if absf(face.x) > absf(face.y) and absf(face.x) >= absf(face.z):
			uv = Vector2(p.z, p.y)
		elif absf(face.z) > absf(face.y):
			uv = Vector2(p.x, p.y)
		buf.uv.append(uv); buf.uv2.append(Vector2(mat, 0))
	for k in range(1, pts.size() - 1):
		b._face(buf, i0, i0 + k, i0 + k + 1)

## Round disc facing dir.
static func _w_disc(b: MB, p: Vector3, dir: Vector3, r: float, col: Color, mat := MB.COL, seg := 8) -> void:
	var u := dir.cross(Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := dir.cross(u).normalized()
	var pts := PackedVector3Array()
	for s in seg:
		var a := TAU * s / seg
		pts.append(p + (u * cos(a) + v * sin(a)) * r)
	_w_poly(b, pts, col, mat, dir)

## A felled log with bark and pale, ringed end grain.
static func _w_log(b: MB, p0: Vector3, p1: Vector3, r: float, bark := W_BARK, wood := WL, both := false) -> void:
	var d := (p1 - p0).normalized()
	var u := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := d.cross(u).normalized()
	var rows := []
	for s in 8:
		var a := TAU * s / 7.0
		var o := (u * cos(a) + v * sin(a)) * r
		rows.append(PackedVector3Array([p0 + o, p1 + o * 0.94]))
	_w_skin(b, rows, [bark], MB.WOOD, p0, p1)
	for e in (2 if both else 1):
		var p := p1 if e == 0 else p0
		var dd := d if e == 0 else -d
		var rr := r * (0.94 if e == 0 else 1.0)
		_w_disc(b, p, dd, rr, wood.darkened(0.12), MB.COL, 7)
		_w_disc(b, p + dd * 0.004, dd, rr * 0.8, wood.lightened(0.16), MB.COL, 7)
		_w_disc(b, p + dd * 0.008, dd, rr * 0.5, wood.darkened(0.04), MB.COL, 6)
		_w_disc(b, p + dd * 0.012, dd, rr * 0.34, wood.lightened(0.12), MB.COL, 6)

## Curved hipped roof (rl = ridge length along x; 0 gives a pyramid) with flared corners and a thick eave.
static func _w_pyr(b: MB, w: float, h: float, d: float, x: float, y: float, z: float, col: Color, mat := MB.THATCH, rl := 0.0, curve := 0.35, flare := 0.05, thick := 0.035) -> void:
	var hw := w * 0.5
	var hd := d * 0.5
	var r := maxf(rl * 0.5, 0.012)
	var rz := 0.012
	var e := [Vector3(-hw, 0, hd), Vector3(hw, 0, hd), Vector3(hw, 0, -hd), Vector3(-hw, 0, -hd)]
	var t := [Vector3(-r, h, rz), Vector3(r, h, rz), Vector3(r, h, -rz), Vector3(-r, h, -rz)]
	var o := Vector3(x, y, z)
	var under := Vector3(x, y - 40.0, z)
	for s in 4:
		var rows := []
		for iv in 4:
			var v := iv / 3.0
			var row := PackedVector3Array()
			for iu in 5:
				var u := iu / 4.0
				var p: Vector3 = (e[s] as Vector3).lerp(e[(s + 1) % 4], u).lerp((t[s] as Vector3).lerp(t[(s + 1) % 4], u), v)
				p.y = h * pow(v, 1.0 + curve) + flare * pow(absf(u * 2.0 - 1.0), 2.0) * (1.0 - v)
				row.append(o + p)
			rows.append(row)
		_w_skin(b, rows, [col.darkened(0.32), col.darkened(0.2), col.darkened(0.08), col], mat, under, under)
		if thick > 0.0:
			var low := PackedVector3Array()
			for p: Vector3 in rows[0]:
				low.append(p - Vector3(0, thick, 0))
			_w_skin(b, [low, rows[0]], [col.darkened(0.5)], MB.COL, o, o + Vector3(0, 0.01, 0))

## Level-coloured gable roof with a ridge pole and crossed gable sticks.
static func _w_gable(b: MB, w: float, h: float, d: float, x: float, y: float, z: float, k := 1, axis_z := false, lift := 0.08, fin := true) -> void:
	b.roof(w, h, d, x, y, z, _th(k), axis_z, 0.3, lift, lift * 0.4, 0.045, _w_rm(), true, WM.darkened(0.1), 0.08)
	if axis_z:
		b.box(0.05, 0.035, w * 0.7, x, y + h - 0.012, z, WD, MB.WOOD)
	else:
		b.box(w * 0.7, 0.035, 0.05, x, y + h - 0.012, z, WD, MB.WOOD)
	if fin:
		for s: float in [-1.0, 1.0]:
			if axis_z:
				_finial(b, x, y + h + lift, z + s * (w * 0.5 - 0.03), true)
			else:
				_finial(b, x + s * (w * 0.5 - 0.03), y + h + lift, z, false)

## Gilded bud on top of a roof or post.
static func _w_bud(b: MB, x: float, y: float, z: float, s := 1.0) -> void:
	b.lathe(PackedVector2Array([Vector2(0.028, 0) * s, Vector2(0.036, 0.03) * s, Vector2(0.014, 0.055) * s, Vector2(0.024, 0.08) * s, Vector2(0.003, 0.15) * s]), x, y, z, ROYAL, MB.GOLD, 6)

## Tuft of grass: n single-triangle blades.
static func _w_blades(b: MB, x: float, y: float, z: float, n: int, h: float, k: int, col := W_GRASS, spread := 0.05) -> void:
	var buf := b.leaf
	for i in n:
		var a := TAU * _w_h(k * 7 + i, 1)
		var o := Vector3(x + (_w_h(k + i * 3, 2) - 0.5) * 2.0 * spread, y, z + (_w_h(k + i * 5, 3) - 0.5) * 2.0 * spread)
		var side := Vector3(cos(a), 0, sin(a)) * h * 0.16
		var tip := o + Vector3(-sin(a) * h * 0.45, h * (0.7 + 0.5 * _w_h(k + i, 4)), cos(a) * h * 0.45)
		var i0 := buf.v.size()
		var c0 := col.darkened(0.25)
		var c1 := col.lightened(0.22 * _w_h(k + i, 5))
		for q in 3:
			buf.v.append(b.base * ([o - side, o + side, tip][q] as Vector3))
			buf.n.append(Vector3(0, 1, 0)); buf.uv.append(Vector2(0, q * 0.5)); buf.uv2.append(Vector2(MB.LEAF, 0))
			buf.c.append(Color(c0.r, c0.g, c0.b, 1.0) if q < 2 else Color(c1.r, c1.g, c1.b, 0.3))
		b._face(buf, i0, i0 + 1, i0 + 2)

## Flames: two nested teardrops.
static func _w_flame(b: MB, x: float, y: float, z: float, s := 1.0) -> void:
	b.lathe(PackedVector2Array([Vector2(0.045, 0) * s, Vector2(0.065, 0.05) * s, Vector2(0.032, 0.14) * s, Vector2(0.002, 0.23) * s]), x, y, z, Color(1.0, 0.45, 0.1), MB.FIRE, 5)
	b.lathe(PackedVector2Array([Vector2(0.03, 0) * s, Vector2(0.045, 0.05) * s, Vector2(0.002, 0.15) * s]), x + 0.03 * s, y, z + 0.03 * s, Color(1.0, 0.8, 0.25), MB.FIRE, 5)

## Campfire: ring of stones, crossed logs and flames.
static func _w_fire(b: MB, x: float, z: float, s := 1.0) -> void:
	b.cyl(0.15 * s, 0.15 * s, 0.012, x, 0.004, z, Color(0.24, 0.21, 0.19), MB.COL, 9)
	for k in 7:
		var a := TAU * k / 7.0
		b.cyl(0.028 * s, 0.048 * s, (0.05 + 0.02 * _w_h(k)) * s, x + cos(a) * 0.15 * s, 0, z + sin(a) * 0.15 * s, Color(0.6, 0.58, 0.54).darkened(0.2 * _w_h(k, 3)), MB.COL, 5)
	for k in 3:
		var a := TAU * k / 3.0 + 0.4
		_w_bar(b, Vector3(x + cos(a) * 0.12 * s, 0.02, z + sin(a) * 0.12 * s), Vector3(x - cos(a) * 0.02, 0.1 * s, z - sin(a) * 0.02), 0.018 * s, W_BARK, 4, -1.0, MB.WOOD, true)
	_w_flame(b, x, 0.03, z, s)

## Fire basket on a pole.
static func _w_torch(b: MB, x: float, y: float, z: float, h := 0.6) -> void:
	_w_bar(b, Vector3(x, y, z), Vector3(x, y + h, z), 0.018, WD, 5)
	b.lathe(PackedVector2Array([Vector2(0.018, 0), Vector2(0.055, 0.03), Vector2(0.065, 0.08)]), x, y + h - 0.02, z, W_IRON, MB.COL, 6)
	_w_flame(b, x, y + h + 0.035, z, 0.72)

## Hanging paper lantern; y is where it hangs from.
static func _w_lantern(b: MB, x: float, y: float, z: float, r := 0.05, col := Color(1.0, 0.36, 0.18)) -> void:
	_w_bar(b, Vector3(x, y, z), Vector3(x, y - 0.05, z), 0.005, WD, 3, -1.0, MB.COL)
	b.lathe(PackedVector2Array([Vector2(r * 0.45, 0), Vector2(r, r * 0.6), Vector2(r, r * 1.4), Vector2(r * 0.45, r * 2.0)]), x, y - 0.05 - r * 2.0, z, col, MB.GLOW, 7, Vector3.ZERO, 0.0)
	b.cyl(r * 0.4, r * 0.55, r * 0.25, x, y - 0.05, z, ROYAL, MB.GOLD, 6)
	b.cyl(0.004, r * 0.25, r * 1.1, x, y - 0.05 - r * 3.1, z, ROYAL, MB.COL, 4)

## Timber pile standing in the water, with a pale cut top and a rope lashing.
static func _w_pile(b: MB, x: float, z: float, y0: float, y1: float, r := 0.035, lash := false) -> void:
	b.cyl(r, r * 1.15, y1 - y0, x, y0, z, WD.lightened(0.06), MB.WOOD, 6, Vector3.ZERO, 0.5)
	_w_disc(b, Vector3(x, y1 + 0.004, z), Vector3.UP, r * 0.8, WL.lightened(0.05), MB.COL, 6)
	if lash:
		b.cyl(r * 1.3, r * 1.3, 0.05, x, y1 - 0.09, z, W_ROPE, MB.WEAVE, 6)

## Boards laid side by side: a deck with gaps, uneven ends and mixed timber. across_x: boards run along x.
static func _w_planks(b: MB, x0: float, x1: float, z0: float, z1: float, y: float, n: int, across_x := true, col := WM, th := 0.035, ragged := 0.03) -> void:
	for k in n:
		var c := col.lightened(0.16 * _w_h(k, 11)).darkened(0.14 * _w_h(k, 12))
		var j := (_w_h(k, 13) - 0.5) * ragged
		if across_x:
			var s := (z1 - z0) / n
			b.box(x1 - x0 + j, th, s * 0.9, (x0 + x1) * 0.5 + j * 0.6, y - th + 0.004 * _w_h(k, 14), z0 + s * (k + 0.5), c, MB.WOOD, Vector3.ZERO, 0.3)
		else:
			var s := (x1 - x0) / n
			b.box(s * 0.9, th, z1 - z0 + j, x0 + s * (k + 0.5), y - th + 0.004 * _w_h(k, 14), (z0 + z1) * 0.5 + j * 0.6, c, MB.WOOD, Vector3.ZERO, 0.3)

## Ladder between two points with n rungs; side = half-width direction.
static func _w_ladder(b: MB, p0: Vector3, p1: Vector3, side: Vector3, n: int, col := WL) -> void:
	for s: float in [-1.0, 1.0]:
		_w_bar(b, p0 + side * s, p1 + side * s, 0.013, col)
	for k in n:
		var p := p0.lerp(p1, (k + 0.6) / n)
		_w_bar(b, p - side * 1.15, p + side * 1.15, 0.01, col.darkened(0.1), 3)

## Coil of rope.
static func _w_coil(b: MB, x: float, y: float, z: float, r := 0.08) -> void:
	b.torus(r, 0.017, x, y + 0.015, z, W_ROPE, MB.WEAVE, 8, 4)
	b.torus(r * 0.88, 0.016, x + 0.006, y + 0.042, z, W_ROPE.lightened(0.08), MB.WEAVE, 8, 4)

## Spear with a steel leaf blade and a red tassel.
static func _w_spear(b: MB, p0: Vector3, p1: Vector3, blade := 0.11, tassel := true) -> void:
	_w_bar(b, p0, p1, 0.009, WL, 4)
	var d := (p1 - p0).normalized()
	var s := d.cross(Vector3(1, 0, -1)).normalized() * 0.022
	s = d.cross(s).normalized() * 0.022
	_w_poly(b, PackedVector3Array([p1, p1 + d * blade * 0.4 + s, p1 + d * blade, p1 + d * blade * 0.4 - s]), W_STEEL, MB.LEAF, Vector3(1, 0.3, 1))
	if tassel:
		_w_bar(b, p1 - d * 0.045, p1, 0.024, RED, 4, 0.006, MB.COL)

## Round war shield (perisai) with a gilded boss, facing +z or +x.
static func _w_shield(b: MB, x: float, y: float, z: float, r: float, col: Color, face_x := false) -> void:
	var rot := Vector3(0, 0, -PI * 0.5) if face_x else Vector3(PI * 0.5, 0, 0)
	var f := Vector3(1, 0, 0) if face_x else Vector3(0, 0, 1)
	b.lathe(PackedVector2Array([Vector2(r, 0), Vector2(r * 0.86, r * 0.12), Vector2(r * 0.45, r * 0.24)]), x, y, z, col, MB.COL, 10, rot, 0.0)
	_w_disc(b, Vector3(x, y, z) + f * (r * 0.245), f, r * 0.42, ROYAL, MB.GOLD, 8)
	b.torus(r * 0.93, r * 0.07, x + f.x * r * 0.05, y, z + f.z * r * 0.05, ROYAL.darkened(0.12), MB.GOLD, 8, 3, rot)

## Barrel drum with a pale skin and gold hoops, standing upright.
static func _w_drum(b: MB, x: float, y: float, z: float, r: float, h: float, col := RED, rot := Vector3.ZERO) -> void:
	b.lathe(PackedVector2Array([Vector2(r * 0.8, 0), Vector2(r * 1.05, h * 0.5), Vector2(r * 0.92, h)]), x, y, z, col, MB.WOOD, 9, rot)
	var up := Basis.from_euler(rot) * Vector3.UP
	_w_disc(b, Vector3(x, y, z) + up * (h + 0.004), up, r * 0.82, LIME, MB.COL, 9)
	var p := Vector3(x, y, z) + up * h * 0.84
	b.cyl(r * 1.0, r * 1.02, h * 0.1, p.x, p.y, p.z, ROYAL, MB.GOLD, 9, rot)

## Bronze gong in a carved stand; the disc faces +z (or +x).
static func _w_gong(b: MB, x: float, z: float, r := 0.14, ry := 0.0, y := 0.0) -> void:
	var keep := b.base
	b.base = keep * Transform3D(Basis(Vector3.UP, ry), Vector3(x, y, z))
	var top := r * 2.9
	for s: float in [-1.0, 1.0]:
		b.box(0.035, top, 0.035, s * r * 1.45, 0, 0, RED.darkened(0.15), MB.WOOD)
		b.box(0.05, 0.035, 0.18, s * r * 1.45, 0, 0, WD, MB.WOOD)
		b.box(0.05, 0.03, 0.05, s * r * 1.45, top + 0.02, 0, ROYAL, MB.GOLD)
	b.tube(PackedVector3Array([Vector3(-r * 1.95, top + 0.06, 0), Vector3(-r * 1.2, top, 0), Vector3(r * 1.2, top, 0), Vector3(r * 1.95, top + 0.06, 0)]), 0.021, RED.darkened(0.1), MB.WOOD, 4)
	b.lathe(PackedVector2Array([Vector2(r, 0), Vector2(r, 0.035), Vector2(r * 0.86, 0.045), Vector2(r * 0.32, 0.045), Vector2(r * 0.2, 0.075)]), 0, top * 0.52, -0.02, ROYAL.darkened(0.12), MB.GOLD, 12, Vector3(PI * 0.5, 0, 0), 0.0)
	for s: float in [-1.0, 1.0]:
		_w_bar(b, Vector3(s * r * 0.5, top, 0), Vector3(s * r * 0.5, top * 0.52 + r * 0.8, 0), 0.006, W_ROPE, 3)
	b.base = keep

## Spoked wheel; the axle runs along x or z.
static func _w_wheel(b: MB, x: float, y: float, z: float, r: float, spokes := 3, axle_x := false, col := WD) -> void:
	var rot := Vector3(0, 0, PI * 0.5) if axle_x else Vector3(PI * 0.5, 0, 0)
	b.torus(r * 0.9, r * 0.13, x, y, z, col, MB.WOOD, 12, 4, rot)
	for k in spokes:
		var a := PI * k / spokes + 0.3
		var o := (Vector3(0, cos(a), sin(a)) if axle_x else Vector3(cos(a), sin(a), 0)) * r * 0.86
		_w_bar(b, Vector3(x, y, z) - o, Vector3(x, y, z) + o, r * 0.075, WM, 4)
	var h := (Vector3(1, 0, 0) if axle_x else Vector3(0, 0, 1)) * r * 0.2
	_w_bar(b, Vector3(x, y, z) - h, Vector3(x, y, z) + h, r * 0.2, WM, 5, -1.0, MB.WOOD, true)

## Two-wheeled ox cart. Local frame: the shafts point along +x.
static func _w_cart(b: MB, x: float, z: float, ry: float, s := 1.0) -> void:
	b.at(x, 0, z, ry, s)
	b.box(0.62, 0.03, 0.32, 0, 0.17, 0, WM, MB.WOOD)
	for sz: float in [-1.0, 1.0]:
		b.box(0.62, 0.025, 0.02, 0, 0.27, sz * 0.15, WL, MB.WOOD)
		for k in 3:
			_w_bar(b, Vector3(-0.27 + k * 0.27, 0.2, sz * 0.15), Vector3(-0.27 + k * 0.27, 0.28, sz * 0.155), 0.011, WD)
		_w_wheel(b, -0.04, 0.16, sz * 0.21, 0.16)
		_w_bar(b, Vector3(0.25, 0.18, sz * 0.12), Vector3(0.72, 0.1, sz * 0.09), 0.014, WM)
	_w_bar(b, Vector3(0.7, 0.11, -0.15), Vector3(0.7, 0.11, 0.15), 0.017, WD)
	b.reset()

## Iron-bound treasure chest with a rounded lid, opening toward +z.
static func _w_chest(b: MB, x: float, y: float, z: float, s := 0.22, col := Color(0.5, 0.2, 0.14), ry := 0.0) -> void:
	var keep := b.base
	b.base = keep * Transform3D(Basis(Vector3.UP, ry), Vector3(x, y, z))
	b.box(s * 1.35, s * 0.55, s * 0.85, 0, 0, 0, col, MB.WOOD)
	b.extrude(PackedVector2Array([Vector2(-0.425, 0) * s, Vector2(0.425, 0) * s, Vector2(0.34, 0.24) * s, Vector2(0, 0.34) * s, Vector2(-0.34, 0.24) * s]), s * 1.35, 0, s * 0.55, 0, col.lightened(0.06), MB.WOOD, Vector3(0, PI * 0.5, 0))
	for k: float in [-0.4, 0.4]:
		b.box(s * 0.13, s * 0.57, s * 0.9, k * s, 0, 0, ROYAL, MB.GOLD)
	b.box(s * 0.2, s * 0.2, 0.02, 0, s * 0.42, s * 0.43, ROYAL, MB.GOLD)
	b.base = keep

## Roped bale of cloth.
static func _w_bale(b: MB, x: float, y: float, z: float, w: float, h: float, d: float, col: Color, mat := MB.CLOTH) -> void:
	b.box(w, h, d, x, y, z, col, mat)
	b.box(0.022, h + 0.012, d + 0.012, x - w * 0.24, y, z, W_ROPE, MB.COL)
	b.box(0.022, h + 0.012, d + 0.012, x + w * 0.24, y, z, W_ROPE, MB.COL)

## Open sack heaped with spice or grain.
static func _w_opensack(b: MB, x: float, y: float, z: float, fill: Color, r := 0.085) -> void:
	b.lathe(PackedVector2Array([Vector2(r * 0.8, 0), Vector2(r * 1.05, r * 0.7), Vector2(r * 0.9, r * 1.35), Vector2(r * 1.08, r * 1.55)]), x, y, z, Color(0.82, 0.73, 0.54), MB.WEAVE, 7)
	b.cyl(0.004, r * 0.92, r * 0.6, x, y + r * 1.56, z, fill, MB.COL, 7)

## Round winnowing tray (nyiru) with something drying on it.
static func _w_tray(b: MB, x: float, y: float, z: float, r: float, fill: Color, tilt := 0.0) -> void:
	b.cyl(r, r * 0.88, 0.022, x, y, z, Color(0.82, 0.69, 0.44), MB.WEAVE, 10, Vector3(tilt, 0, 0))
	b.cyl(r * 0.6, r * 0.82, 0.018, x, y + 0.02, z + tilt * 0.02, fill, MB.COL, 9, Vector3(tilt, 0, 0))

## Conical sun hat (terendak).
static func _w_hat(b: MB, x: float, y: float, z: float, r := 0.1) -> void:
	b.cyl(0.004, r, r * 0.55, x, y, z, Color(0.88, 0.75, 0.47), MB.WEAVE, 9)

## A fish hanging by its tail (or lying flat).
static func _w_fish(b: MB, x: float, y: float, z: float, s := 0.12, col := Color(0.7, 0.77, 0.83), flat_ := false) -> void:
	var pts := PackedVector3Array()
	for q: Vector2 in [Vector2(-0.16, 0), Vector2(0.16, 0), Vector2(0.05, -0.2), Vector2(0.2, -0.55), Vector2(0, -1.0), Vector2(-0.2, -0.55), Vector2(-0.05, -0.2)]:
		pts.append(Vector3(x + q.x * s * 0.7, y, z - q.y * s) if flat_ else Vector3(x + q.x * s * 0.7, y + q.y * s, z - q.x * s * 0.7))
	_w_poly(b, pts, col, MB.LEAF, Vector3(0, 1, 0) if flat_ else Vector3(1, 0, 1))

## Fishing net of thin cords hung between two top corners, sagging and drifting.
static func _w_net(b: MB, p0: Vector3, p1: Vector3, drop: float, out: Vector3, nx := 9, ny := 5, col := Color(0.5, 0.62, 0.56)) -> void:
	b.sway = 0.35
	var f := func(u: float, v: float) -> Vector3:
		return p0.lerp(p1, u) + Vector3(0, -0.16 * drop * 4.0 * u * (1.0 - u) - v * drop, 0) + out * v * v
	var fn := (p1 - p0).cross(Vector3.UP).normalized()
	var al := (p1 - p0).normalized() * 0.005
	for i in nx + 1:
		var u := float(i) / nx
		for k in 2:
			var a: Vector3 = f.call(u, k * 0.5)
			var c: Vector3 = f.call(u, k * 0.5 + 0.5)
			_w_poly(b, PackedVector3Array([a - al, a + al, c + al, c - al]), col, MB.LEAF, fn)
	for j in ny + 1:
		var v := float(j) / ny
		for k in 4:
			var a: Vector3 = f.call(k / 4.0, v)
			var c: Vector3 = f.call((k + 1) / 4.0, v)
			var up := Vector3(0, 0.005 if j > 0 else 0.012, 0)
			_w_poly(b, PackedVector3Array([a - up, a + up, c + up, c - up]), col, MB.LEAF, fn)
	b.sway = 0.0

## String of small pennants between two points.
static func _w_bunting(b: MB, p0: Vector3, p1: Vector3, n: int, cols: Array, s := 0.09, sag := 0.1) -> void:
	_w_rope(b, p0, p1, sag, 0.005, W_ROPE)
	b.sway = 0.5
	var d := (p1 - p0).normalized() * s * 0.4
	for k in n:
		var t := (k + 0.5) / n
		var p := p0.lerp(p1, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0)
		_w_poly(b, PackedVector3Array([p - d, p + d, p - Vector3(0, s, 0)]), cols[k % cols.size()], MB.LEAF, d.cross(Vector3.UP).normalized())
	b.sway = 0.0

## Swallow-tailed pennant streaming from a pole top toward dir.
static func _w_pennant(b: MB, x: float, y: float, z: float, dir: Vector3, ln: float, h: float, col: Color, trim := ROYAL) -> void:
	b.sway = 0.7
	var o := Vector3(x, y, z)
	var f := dir.cross(Vector3.UP).normalized()
	var u := Vector3(0, h, 0)
	var wave := f * h * 0.3
	_w_poly(b, PackedVector3Array([o, o + dir * ln * 0.5 - u * 0.08 + wave, o + dir * ln * 0.5 - u * 0.86 + wave, o - u]), col, MB.LEAF, f)
	_w_poly(b, PackedVector3Array([o + dir * ln * 0.5 - u * 0.08 + wave, o + dir * ln - u * 0.05, o + dir * ln * 0.78 - u * 0.47, o + dir * ln * 0.5 - u * 0.5 + wave]), col, MB.LEAF, f)
	_w_poly(b, PackedVector3Array([o + dir * ln * 0.5 - u * 0.5 + wave, o + dir * ln * 0.78 - u * 0.47, o + dir * ln - u * 0.9, o + dir * ln * 0.5 - u * 0.86 + wave]), col, MB.LEAF, f)
	_w_poly(b, PackedVector3Array([o + f * 0.004, o + dir * ln * 0.09 + f * 0.004, o + dir * ln * 0.09 - u + f * 0.004, o - u + f * 0.004]), trim, MB.LEAF, f)
	b.sway = 0.0

## White egret; pecking bends the neck to the ground.
static func _w_egret(b: MB, x: float, y: float, z: float, ry: float, peck := false, s := 1.0) -> void:
	b.at(x, y, z, ry, s)
	var w := Color(0.98, 0.98, 0.95)
	for sx: float in [-0.015, 0.015]:
		_w_bar(b, Vector3(sx, 0, 0), Vector3(sx, 0.12, -0.01), 0.005, Color(0.25, 0.23, 0.2), 3, -1.0, MB.COL)
	b.sph(0.045, 0, 0.145, -0.01, w, MB.COL, Vector3(0.75, 0.8, 1.5), 6, 4)
	if peck:
		b.tube(PackedVector3Array([Vector3(0, 0.15, 0.04), Vector3(0, 0.17, 0.09), Vector3(0, 0.1, 0.13), Vector3(0, 0.05, 0.14)]), 0.014, w, MB.COL, 4, 0.012)
		_w_bar(b, Vector3(0, 0.05, 0.14), Vector3(0, 0.0, 0.16), 0.009, Color(0.95, 0.72, 0.2), 3, 0.001, MB.COL)
	else:
		b.tube(PackedVector3Array([Vector3(0, 0.15, 0.04), Vector3(0, 0.2, 0.075), Vector3(0, 0.25, 0.05), Vector3(0, 0.285, 0.075)]), 0.014, w, MB.COL, 4, 0.013)
		_w_bar(b, Vector3(0, 0.285, 0.075), Vector3(0, 0.275, 0.14), 0.009, Color(0.95, 0.72, 0.2), 3, 0.001, MB.COL)
	b.reset()

## Duck paddling (y = water level).
static func _w_duck(b: MB, x: float, y: float, z: float, ry: float, col: Color, head := Color(0.12, 0.4, 0.26)) -> void:
	b.at(x, y, z, ry)
	b.sph(0.05, 0, 0.018, 0, col, MB.COL, Vector3(0.8, 0.7, 1.35), 6, 4)
	b.sph(0.027, 0, 0.075, 0.05, head, MB.COL, Vector3.ONE, 5, 3)
	b.box(0.018, 0.01, 0.03, 0, 0.066, 0.083, Color(0.95, 0.66, 0.15))
	b.reset()

## Little goat with horns and a beard.
static func _w_goat(b: MB, x: float, z: float, ry: float, col: Color, s := 1.0) -> void:
	b.at(x, 0, z, ry, s)
	b.sph(0.095, 0, 0.2, -0.01, col, MB.COL, Vector3(0.8, 0.82, 1.45), 7, 4)
	_w_bar(b, Vector3(0, 0.22, 0.09), Vector3(0, 0.31, 0.15), 0.045, col, 5, 0.035, MB.COL)
	b.sph(0.045, 0, 0.32, 0.185, col.lightened(0.05), MB.COL, Vector3(0.85, 0.85, 1.35), 6, 4)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-0.085, 0.075]:
			_w_bar(b, Vector3(sx * 0.045, 0, sz), Vector3(sx * 0.045, 0.15, sz), 0.012, col.darkened(0.25), 4, 0.018, MB.COL)
		_w_bar(b, Vector3(sx * 0.018, 0.35, 0.165), Vector3(sx * 0.035, 0.42, 0.115), 0.011, WD, 4, 0.003, MB.COL)
		_w_poly(b, PackedVector3Array([Vector3(sx * 0.03, 0.34, 0.16), Vector3(sx * 0.09, 0.325, 0.15), Vector3(sx * 0.035, 0.31, 0.17)]), col.darkened(0.12), MB.LEAF, Vector3(0, 1, 0.4))
	_w_bar(b, Vector3(0, 0.29, 0.22), Vector3(0, 0.24, 0.22), 0.012, LIME, 3, 0.002, MB.COL)
	_w_bar(b, Vector3(0, 0.25, -0.13), Vector3(0, 0.29, -0.17), 0.012, col.darkened(0.1), 3, 0.004, MB.COL)
	b.reset()

## Bamboo fence with a woven infill panel and posts.
static func _w_wattle(b: MB, p0: Vector2, p1: Vector2, h := 0.24, col := BAMBOO) -> void:
	var d := p1 - p0
	var ln := d.length()
	var n := maxi(1, int(round(ln / 0.45)))
	b.box(ln, h * 0.62, 0.016, (p0.x + p1.x) * 0.5, h * 0.14, (p0.y + p1.y) * 0.5, col.darkened(0.12), MB.PANDAN, Vector3(0, -atan2(d.y, d.x), 0), 0.3)
	_w_bar(b, Vector3(p0.x, h * 0.86, p0.y), Vector3(p1.x, h * 0.86, p1.y), 0.014, col.lightened(0.08), 4, -1.0, MB.COL)
	for k in n + 1:
		var p := p0 + d * k / n
		b.cyl(0.017, 0.021, h + 0.05 + 0.03 * _w_h(k, 21), p.x, 0, p.y, col.darkened(0.25), MB.WOOD, 5)

## Small wooden river boat pointing along +z, waterline at y = 0.03.
static func _w_boat(b: MB, col := Color(0.5, 0.34, 0.22), rail := WL, ln := 1.0, wd := 0.34) -> void:
	var st := []
	for k in 7:
		var t := k / 6.0
		var e := absf(t * 2.0 - 1.0)
		st.append([(t - 0.5) * 1.35 * ln, wd * 0.5 * pow(maxf(0.0, 1.0 - pow(e, 2.6)), 0.7) + 0.012, -0.05 + 0.08 * e * e, 0.11 + 0.13 * pow(e, 2.5), 0.055 + 0.1 * pow(e, 3.0)])
	_hull(b, st, [[0.62, col.darkened(0.15)], [1.0, col]], rail, col.darkened(0.3), 0.012)
	for z: float in [-0.26, 0.02, 0.28]:
		b.box(wd * 0.9, 0.018, 0.07, 0, 0.085, z * ln, rail, MB.WOOD)

## Paddle or oar.
static func _w_oar(b: MB, p0: Vector3, p1: Vector3) -> void:
	_w_bar(b, p0, p1, 0.01, WL, 4)
	var d := (p1 - p0).normalized()
	var s := d.cross(Vector3(1, 1, 1)).normalized() * 0.03
	_w_poly(b, PackedVector3Array([p1 - s * 0.4, p1 + s * 0.4, p1 + d * 0.06 + s, p1 + d * 0.17 + s * 0.8, p1 + d * 0.17 - s * 0.8, p1 + d * 0.06 - s]), WL.lightened(0.05), MB.LEAF, Vector3(1, 1, 1))

## Blue-and-white Ming jar.
static func _w_ming(b: MB, x: float, y: float, z: float, s := 1.0) -> void:
	b.lathe(PackedVector2Array([Vector2(0.045, 0) * s, Vector2(0.085, 0.06) * s, Vector2(0.092, 0.13) * s, Vector2(0.04, 0.2) * s, Vector2(0.05, 0.235) * s]), x, y, z, Color(0.93, 0.95, 0.98), MB.GLAZE, 9, Vector3.ZERO, 0.1)
	b.cyl(0.0935 * s, 0.09 * s, 0.045 * s, x, y + 0.08 * s, z, Color(0.16, 0.32, 0.72), MB.GLAZE, 9)
	b.cyl(0.054 * s, 0.054 * s, 0.018 * s, x, y + 0.19 * s, z, Color(0.16, 0.32, 0.72), MB.GLAZE, 7)

## Animal hide stretched flat (facing +z), laced at the edges; striped = tiger skin with a head.
static func _w_pelt(b: MB, c: Vector3, s: float, col: Color, striped: bool) -> void:
	var out: Array[Vector2] = [Vector2(0.18, 1.0), Vector2(0.4, 0.78), Vector2(0.95, 0.95), Vector2(0.98, 0.7), Vector2(0.62, 0.4), Vector2(0.58, -0.35), Vector2(0.95, -0.72), Vector2(0.82, -0.95), Vector2(0.4, -0.72), Vector2(0.08, -1.1)]
	var tilt := Vector3(0, 1, -0.16).normalized()
	for lay in 2:
		var k := 1.0 if lay == 0 else 0.72
		var pts := PackedVector3Array([c + Vector3(0, 0, lay * 0.006)])
		for sx: float in [1.0, -1.0]:
			for i in out.size():
				var q := out[i] if sx > 0.0 else out[out.size() - 1 - i]
				pts.append(c + Vector3(q.x * sx * s * k, 0, lay * 0.006) + tilt * q.y * s * k)
		pts.append(pts[1])
		_w_poly(b, pts, col.darkened(0.22) if lay == 0 else col.lightened(0.12), MB.LEAF, Vector3(0, 0.16, 1))
	if striped:
		b.sph(s * 0.24, c.x, c.y + s * 1.05, c.z + 0.02, col, MB.COL, Vector3(1, 0.85, 0.7), 6, 4)
		for k in 5:
			var y := (0.62 - k * 0.3) * s
			for sx: float in [-1.0, 1.0]:
				_w_poly(b, PackedVector3Array([c + tilt * y + Vector3(sx * 0.12 * s, 0, 0.013), c + tilt * (y + 0.06 * s) + Vector3(sx * 0.6 * s, 0, 0.013), c + tilt * (y - 0.07 * s) + Vector3(sx * 0.6 * s, 0, 0.013)]), Color(0.13, 0.09, 0.07), MB.LEAF, Vector3(0, 0, 1))
	else:
		for k in 8:   # lacing to the frame
			var a := TAU * (k + 0.5) / 8.0
			var d := Vector3(cos(a), 0, 0) + tilt * sin(a)
			_w_bar(b, c + d * s * 0.9, c + d * s * 1.22, 0.004, W_ROPE, 3, -1.0, MB.COL)

## Pepper vine climbing a pole: heart-shaped leaves all round and hanging strings of peppercorns.
static func _w_vine(b: MB, x: float, z: float, h: float, k: int) -> void:
	_w_bar(b, Vector3(x, 0, z), Vector3(x, h + 0.08, z), 0.016, WD, 4)
	var g := Color.from_hsv(0.27 + 0.06 * _w_h(k, 1), 0.62, 0.36 + 0.08 * _w_h(k, 2))
	b.sway = 0.2
	b.cyl(0.05, 0.085, h * 0.86, x, 0.05, z, g.darkened(0.12), MB.LEAF, 5)
	var n := 22
	for i in n:
		var t := (i + 0.5) / n
		var a := i * 2.4 + k
		var r := 0.075 + 0.035 * (1.0 - t) + 0.02 * _w_h(k + i, 3)
		var d := Vector3(cos(a), 0, sin(a))
		var sd := Vector3(-sin(a), 0, cos(a)) * 0.052
		var p := Vector3(x, 0.1 + t * (h - 0.06), z) + d * r * 0.75
		var c := g.lightened(0.26 * _w_h(k + i, 4)).lerp(Color(0.62, 0.74, 0.3), 0.3 * t)
		_w_poly(b, PackedVector3Array([p + Vector3(0, 0.035, 0), p + d * 0.035 + sd, p + d * 0.075 - Vector3(0, 0.075, 0), p + d * 0.035 - sd]), c, MB.LEAF, (d + Vector3(0, 0.8, 0)).normalized())
	for i in 5:
		var a := i * 1.9 + k * 0.7
		var p := Vector3(x + cos(a) * 0.125, 0.2 + h * 0.62 * _w_h(k + i, 6), z + sin(a) * 0.125)
		_w_bar(b, p, p - Vector3(0, 0.085, 0), 0.017, [Color(0.86, 0.2, 0.12), Color(0.55, 0.72, 0.25), Color(0.86, 0.2, 0.12)][i % 3], 4, 0.006, MB.COL)
	b.sway = 0.0

## Nutmeg or clove sapling: rounded crown with fruit or buds.
static func _w_spice_tree(b: MB, x: float, z: float, h: float, k: int, fruit: Color) -> void:
	_w_bar(b, Vector3(x, 0, z), Vector3(x + 0.02, h * 0.6, z), 0.035, W_BARK, 6, 0.022)
	b.sway = 0.3
	for q: Array in [[0.0, 0.62, 0.0, 0.24], [0.1, 0.5, 0.1, 0.17], [-0.12, 0.52, 0.05, 0.16], [0.02, 0.85, -0.02, 0.17]]:
		b.sph(q[3] * h * 1.3, x + float(q[0]), float(q[1]) * h + 0.06, z + float(q[2]), Color(0.26, 0.47, 0.2).lightened(0.1 * float(q[1])), MB.COL, Vector3(1, 0.85, 1), 7, 5, 0.3, k, 0.45)
	for i in 34:
		var a := i * 2.4
		var t := (i + 0.5) / 34.0
		var d := Vector3(cos(a), 0, sin(a))
		var p := Vector3(x, h * (0.45 + 0.62 * t), z) + d * h * (0.3 * sqrt(maxf(0.0, 1.0 - pow(absf(t * 2.0 - 0.8), 2.2) * 0.6)))
		var sd := Vector3(-sin(a), 0, cos(a)) * 0.045
		_w_poly(b, PackedVector3Array([p - d * 0.05 + Vector3(0, 0.03, 0), p + sd, p + d * 0.08 - Vector3(0, 0.05, 0), p - sd]), Color(0.3, 0.52, 0.22).lightened(0.25 * _w_h(i, k)), MB.LEAF, (d + Vector3(0, 0.9, 0)).normalized())
	for i in 9:
		var a := i * 2.4
		var r := 0.3 * h
		b.sph(0.026, x + cos(a) * r, h * (0.5 + 0.35 * _w_h(i, k)), z + sin(a) * r, fruit, MB.COL, Vector3(1, 1.15, 1), 5, 3)
	b.sway = 0.0

## Row of dressed stone slabs along a line: kerbs and copings.
static func _w_kerb(b: MB, x0: float, z0: float, x1: float, z1: float, y: float, w: float, h: float, n: int) -> void:
	var along_x := absf(x1 - x0) > absf(z1 - z0)
	var s := maxf(absf(x1 - x0), absf(z1 - z0)) / n
	for k in n:
		var t := (k + 0.5) / n
		var c := W_STONE.lightened(0.1 * _w_h(k + n, 91)).darkened(0.2 * _w_h(k + n, 92))
		var ww := w * (0.94 + 0.12 * _w_h(k, 93))
		var hh := h * (0.92 + 0.16 * _w_h(k, 94))
		b.box(s * 0.95 if along_x else ww, hh, ww if along_x else s * 0.95, lerpf(x0, x1, t), y, lerpf(z0, z1, t), c, MB.PLASTER if y > 0.0 else MB.COL)

## Iron anchor lying on its side.
static func _w_anchor(b: MB, x: float, y: float, z: float, ry: float, s := 1.0) -> void:
	var keep := b.base
	b.base = keep * Transform3D(Basis(Vector3.UP, ry).scaled(Vector3(s, s, s)), Vector3(x, y, z))
	var c := W_IRON.darkened(0.25)
	_w_bar(b, Vector3(0, 0.03, -0.24), Vector3(0, 0.03, 0.22), 0.022, c, 5, -1.0, MB.COL, true)
	b.tube(PackedVector3Array([Vector3(-0.17, 0.03, 0.08), Vector3(-0.12, 0.03, 0.19), Vector3(0, 0.03, 0.24), Vector3(0.12, 0.03, 0.19), Vector3(0.17, 0.03, 0.08)]), 0.02, c, MB.COL, 5)
	for sx: float in [-1.0, 1.0]:
		_w_poly(b, PackedVector3Array([Vector3(sx * 0.21, 0.04, 0.12), Vector3(sx * 0.17, 0.04, 0.01), Vector3(sx * 0.11, 0.04, 0.1)]), c, MB.LEAF, Vector3(0, 1, 0))
	_w_bar(b, Vector3(-0.12, 0.035, -0.17), Vector3(0.12, 0.035, -0.17), 0.018, WM, 5, -1.0, MB.WOOD, true)
	b.torus(0.04, 0.009, 0, 0.03, -0.28, c, MB.COL, 8, 3)
	b.base = keep

## Battened lug sail of a junk: cloth panels bellying between bamboo battens. z = mast; the sail runs fore and aft.
static func _w_lug(b: MB, z: float, y: float, w: float, h: float, yaw: float, n: int, col: Color) -> void:
	var f := func(u: float, v: float, off: float) -> Vector3:
		var al := (0.3 - u) * w * (1.0 - 0.3 * v * v)
		var bel := sin(u * PI) * w * 0.07 + 0.05 + off
		return Vector3(cos(yaw) * bel + sin(yaw) * al, y + v * h + u * h * 0.16 * v, z + cos(yaw) * al - sin(yaw) * bel)
	b.sway = 0.18
	var rows := []
	var cols := []
	for k in n * 2 + 1:
		var row := PackedVector3Array()
		for j in 5:
			row.append(f.call(j / 4.0, k / (n * 2.0), 0.03 if k % 2 == 1 else 0.0))
		rows.append(row)
		cols.append(col.darkened(0.1 * (1 - k % 2)).lightened(0.05 * _w_h(k, 81)))
	_w_skin(b, rows, cols, MB.LEAF, Vector3(-60, 0, 0), Vector3(-60, 0, 0))
	for k in n + 1:
		var row := PackedVector3Array()
		for j in 3:
			row.append(f.call(j / 2.0, float(k) / n, 0.012))
		b.tube(row, 0.018 if k in [0, n] else 0.011, BAMBOO if k % n else WL, MB.COL, 3, -1.0, 0.2, false)
	b.sway = 0.0
	for k in range(0, n, 2):   # sheets gathered aft
		var p: Vector3 = f.call(1.0, float(k) / n, 0.0)
		_w_bar(b, p, Vector3(0.0, y - 0.1, z - w * 0.8), 0.004, W_ROPE, 3, -1.0, MB.COL)

## Painted eye on a ship's bow (both sides).
static func _w_eyes(b: MB, x: float, y: float, z: float, r: float, turn: float) -> void:
	for s: float in [-1.0, 1.0]:
		var d := Vector3(s, 0.12, turn).normalized()
		_w_disc(b, Vector3(s * x, y, z), d, r * 1.25, RED, MB.COL, 9)
		_w_disc(b, Vector3(s * x, y, z) + d * 0.006, d, r, Color(0.97, 0.96, 0.92), MB.COL, 9)
		_w_disc(b, Vector3(s * x, y, z) + d * 0.012, d, r * 0.55, Color(0.08, 0.07, 0.08), MB.COL, 8)

# ---------- upgrades: every level adds to the building's look ----------

static func _upgrade(b: MB, id: String, lvl: int, rng: RandomNumberGenerator) -> void:
	var stone := Color(0.74, 0.72, 0.67)
	match id:
		"sawah":
			pass   # levels are built in place, see _sawah
		"balak":
			pass   # levels are built in place, see _balak
		"jeti":
			pass   # levels are built in place, see _jeti
		"pemburu":
			pass   # levels are built in place, see _pemburu
		"kandang":
			pass   # levels are built in place, see _kandang
		"kebun":
			pass   # levels are built in place, see _kebun
		"gelanggang":
			pass   # levels are built in place, see _gelanggang
		"menara":
			pass   # levels are built in place, see _menara
		"gudang":
			# a round rice bin beside the barn
			for k in 4:
				var a := TAU * k / 4.0
				b.cyl(0.02, 0.024, 0.2, 0.25 + cos(a) * 0.13, 0, 0.45 + sin(a) * 0.13, WD, MB.WOOD, 4)
			b.cyl(0.2, 0.17, 0.42, 0.25, 0.2, 0.45, Color(0.8, 0.7, 0.48), MB.WEAVE, 10)
			b.cyl(0.0, 0.28, 0.24, 0.25, 0.62, 0.45, _th(1), MB.THATCH, 10)
			Props.pelita(b, 0.5, 1.9, 0.55)
			if lvl >= 3:
				b.box(1.34, 0.06, 1.09, 0.92, 0.62, 0.82, ROYAL.darkened(0.2), MB.GOLD)
				for k in 4:
					Props.sack(b, 0.2 + (k % 2) * 0.18, 0.0 + (k / 2) * 0.13, 1.05)
				Props.pelita(b, 1.35, 1.9, 0.55)
				b.box(0.4, 0.05, 0.26, 1.5, 0.13, 1.72, WM, MB.WOOD)
				for sx: float in [1.36, 1.64]:
					b.cyl(0.09, 0.09, 0.03, sx, 0.09, 1.87, WD, MB.WOOD, 10, Vector3(PI * 0.5, 0, 0))
				Props.banner(b, 1.9, 0.12, 1.2, ROYAL)
		"kedai":
			# striped awning on the end wall, more lanterns and plants
			for k in 5:
				b.box(0.2, 0.02, 0.3, 0.4 + k * 0.2, 0.6, 2.95, RED if k % 2 == 0 else LIME, MB.CLOTH, Vector3(0.45, 0, 0))
			for k in 4:
				b.sph(0.045, 0.3 + k * 0.33, 1.08, 2.84, Color(1.0, 0.25, 0.15), MB.GLOW, Vector3(1, 1.15, 1), 6, 4)
			b.cyl(0.07, 0.05, 0.1, 1.9, 0.0, 0.1, Color(0.3, 0.42, 0.6), MB.COL, 7)
			b.sph(0.12, 1.9, 0.2, 0.1, Color(0.3, 0.55, 0.3), MB.COL, Vector3.ONE, 6, 4, 0.4, 5)
			if lvl >= 3:
				for s: float in [-1.0, 0.0, 1.0]:
					b.sph(0.06 if s == 0.0 else 0.045, 0.8, 1.8, 1.5 + s * 0.9, ROYAL, MB.GOLD, Vector3(1, 1.3, 1), 7, 5)
				for z: float in [1.1, 1.9]:
					b.box(0.03, 0.4, 0.09, 1.9, 0.16, z, RED, MB.COL)
					b.box(0.035, 0.32, 0.04, 1.905, 0.2, z, ROYAL, MB.GOLD)
				for z: float in [0.25, 2.75]:
					b.sph(0.1, 1.95, 0.14, z + (0.3 if z < 1.0 else -0.3), Color(0.92, 0.94, 0.98), MB.COL, Vector3(1, 1.3, 1), 8, 5)
					b.sph(0.1, 1.95, 0.14, z + (0.3 if z < 1.0 else -0.3), Color(0.2, 0.35, 0.7), MB.COL, Vector3(1.02, 0.5, 1.02), 8, 5)
				b.box(1.14, 0.05, 2.64, 0.8, 0.9, 1.5, ROYAL.darkened(0.15), MB.GOLD)
		"pelabuhan":
			pass   # levels are built in place, see _pelabuhan
		"perigi":
			b.cyl(0.46, 0.48, 0.03, 0.5, 0, 0.5, stone, MB.STONE, 14)
			for s: float in [-1.0, 1.0]:
				b.cyl(0.05, 0.04, 0.08, 0.5 + s * 0.36, 0.03, 0.82, Color(0.62, 0.36, 0.26), MB.COL, 7)
				b.sph(0.07, 0.5 + s * 0.36, 0.16, 0.82, Color(0.88, 0.25, 0.2), MB.COL, Vector3.ONE, 6, 4, 0.4, 3)
			if lvl >= 3:
				b.cyl(0.275, 0.275, 0.04, 0.5, 0.2, 0.5, ROYAL.darkened(0.15), MB.GOLD, 12)
				b.sph(0.04, 0.5, 1.0, 0.5, ROYAL, MB.GOLD, Vector3(1, 1.5, 1), 6, 4)
				Props.pelita(b, 0.12, 0.12, 0.5)
		"pelita":
			b.box(0.24, 0.08, 0.24, 0.5, 0, 0.5, stone, MB.STONE)
			b.box(0.36, 0.02, 0.02, 0.5, 0.78, 0.5, WD, MB.WOOD)
			for s: float in [-1.0, 1.0]:
				b.box(0.08, 0.1, 0.08, 0.5 + s * 0.18, 0.66, 0.5, Color(1.0, 0.75, 0.38), MB.GLOW, Vector3.ZERO, 0.0)
			if lvl >= 3:
				b.sph(0.04, 0.5, 1.2, 0.5, ROYAL, MB.GOLD, Vector3(1, 1.5, 1), 6, 4)
				b.box(0.02, 0.02, 0.36, 0.5, 0.78, 0.5, WD, MB.WOOD)
				for s: float in [-1.0, 1.0]:
					b.box(0.08, 0.1, 0.08, 0.5, 0.66, 0.5 + s * 0.18, Color(1.0, 0.4, 0.25), MB.GLOW, Vector3.ZERO, 0.0)
		"kelapa":
			b.at(0.75, 0, 0.75, 0, 0.9)
			Props.bush(b, rng, Color(0.95, 0.6, 0.7))
			b.reset()
			if lvl >= 3:
				b.at(0.72, 0, 0.7, 2.0)
				Props.coconut_palm(b, rng, 2.4)
				b.reset()
				b.sway = 0.3
				b.box(0.36, 0.02, 0.2, 0.5, 0.36, 0.52, Color(0.85, 0.3, 0.3), MB.CLOTH, Vector3(0, 0.75, 0))
				b.sway = 0.0
		"taman":
			# resting pavilion (wakaf) over the bench
			for sx: float in [0.7, 1.3]:
				for sz: float in [1.66, 1.94]:
					b.box(0.03, 0.5, 0.03, sx, 0, sz, WD, MB.WOOD)
			b.hip(0.9, 0.24, 0.56, 1.0, 0.5, 1.8, _th(1), 0.4)
			if lvl >= 3:
				b.cyl(0.06, 0.1, 0.3, 1.0, 0.07, 1.0, stone, MB.STONE, 8)
				b.cyl(0.16, 0.08, 0.05, 1.0, 0.37, 1.0, stone, MB.STONE, 10)
				b.sph(0.04, 1.0, 0.46, 1.0, ROYAL, MB.GOLD, Vector3.ONE, 6, 4)
				Props.pelita(b, 0.25, 0.25, 0.6)
				Props.pelita(b, 0.25, 1.75, 0.6)
				Props.pelita(b, 1.75, 0.25, 0.6)
