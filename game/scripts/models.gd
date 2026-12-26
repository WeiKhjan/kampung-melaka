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
	# bunds around a flooded field; the rice itself is a MultiMesh added by the building node
	for k in 2:
		b.box(3.0, 0.09, 0.16, 1.5, 0, 0.08 + k * 2.84, EARTH, MB.COL, Vector3.ZERO, 0.3)
		b.box(0.16, 0.09, 2.7, 0.08 + k * 2.84, 0, 1.5, EARTH, MB.COL, Vector3.ZERO, 0.3)
	b.quad(2.72, 2.72, 1.5, 0.035, 1.5, Color(0.38, 0.52, 0.5), MB.PADDY)
	# field hut (dangau)
	var hx := 2.52
	var hz := 0.46
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			b.cyl(0.02, 0.024, 0.52, hx + sx * 0.17, 0.05, hz + sz * 0.17, WD, MB.WOOD, 4)
	b.box(0.42, 0.03, 0.42, hx, 0.26, hz, WM, MB.WOOD)
	b.hip(0.62, 0.26, 0.62, hx, 0.56, hz, _th(1))
	# scarecrow
	var sx2 := 0.52
	var sz2 := 2.45
	b.cyl(0.015, 0.018, 0.55, sx2, 0.05, sz2, WD, MB.WOOD, 4)
	b.box(0.4, 0.025, 0.025, sx2, 0.42, sz2, WD, MB.WOOD)
	b.box(0.2, 0.2, 0.05, sx2, 0.28, sz2, Color(0.62, 0.36, 0.3), MB.CLOTH)
	b.sph(0.07, sx2, 0.56, sz2, Color(0.86, 0.78, 0.55), MB.WEAVE, Vector3.ONE, 6, 4)
	b.cyl(0.0, 0.14, 0.08, sx2, 0.6, sz2, Color(0.82, 0.7, 0.42), MB.WEAVE, 8)

static func _rice(b: MB) -> void:
	b.sway = 1.0
	for i in 6:
		var a := TAU * i / 6.0
		b.frond(0.3, 0.035, 0.25, cos(a) * 0.02, 0, sin(a) * 0.02, a, 1.25, Color(0.85, 0.85, 0.85), Color(1, 1, 1))
	b.sway = 0.0

static func _balak(b: MB) -> void:
	# open shed
	for sx: float in [0.3, 1.3]:
		b.cyl(0.03, 0.035, 0.7, sx, 0, 0.35, WD, MB.WOOD, 5)
		b.cyl(0.03, 0.035, 0.5, sx, 0, 1.0, WD, MB.WOOD, 5)
	b.box(1.3, 0.05, 0.95, 0.8, 0.56, 0.66, _th(0), MB.THATCH, Vector3(0.28, 0, 0))
	# log piles
	for k in 5:
		b.cyl(0.07, 0.07, 1.0, 0.3 + 0.0, 0.07 + 0.0, 0.3 + k * 0.15, WL.darkened(0.1 * (k % 2)), MB.WOOD, 7, Vector3(0, 0, PI * 0.5))
	for k in 4:
		b.cyl(0.07, 0.07, 1.0, 0.3, 0.2, 0.375 + k * 0.15, WL.darkened(0.1 * ((k + 1) % 2)), MB.WOOD, 7, Vector3(0, 0, PI * 0.5))
	for k in 3:
		b.cyl(0.07, 0.07, 1.0, 0.3, 0.33, 0.45 + k * 0.15, WL, MB.WOOD, 7, Vector3(0, 0, PI * 0.5))
	# chopping stump with axe
	b.cyl(0.12, 0.14, 0.2, 1.45, 0, 1.45, WM, MB.WOOD, 8)
	b.box(0.025, 0.3, 0.025, 1.45, 0.2, 1.45, WD, MB.WOOD, Vector3(0, 0, 0.6))
	b.box(0.1, 0.07, 0.02, 1.33, 0.4, 1.45, Color(0.6, 0.62, 0.66))
	# sawhorse and planks
	b.cyl(0.06, 0.06, 0.9, 0.2, 0.32, 1.6, WL, MB.WOOD, 7, Vector3(0, 0, PI * 0.5))
	for sx: float in [0.35, 0.9]:
		b.box(0.03, 0.34, 0.03, sx, 0, 1.52, WD, MB.WOOD, Vector3(0.3, 0, 0))
		b.box(0.03, 0.34, 0.03, sx, 0, 1.68, WD, MB.WOOD, Vector3(-0.3, 0, 0))
	for k in 4:
		b.box(0.7, 0.03, 0.14, 1.5, 0.03 * k, 0.5, WL.lightened(0.1), MB.WOOD, Vector3(0, 0.1 * k, 0))
	for k in 6:
		b.box(0.05, 0.02, 0.03, 1.2 + 0.07 * k, 0, 1.2 + 0.05 * ((k * 7) % 5), WL.lightened(0.2))

static func _jeti(b: MB) -> void:
	# water lies toward +z
	_house(b, 0.85, 0.62, 1.0, 0.72, 0.3, 0.42, 0.46, Color(0.7, 0.6, 0.44), _th(0), false, 0.08, MB.WOOD)
	_door(b, 0.85, 0.35, 0.98, 0.18, 0.3)
	_window(b, 1.35, 0.46, 0.6, 0.18, 0.16, true)
	# deck out over the water
	b.box(0.7, 0.05, 2.0, 1.0, 0.16, 1.9, WM, MB.WOOD)
	for k in 5:
		for sx: float in [-0.32, 0.32]:
			b.cyl(0.03, 0.035, 0.95, 1.0 + sx, -0.6, 1.0 + k * 0.45, WD, MB.WOOD, 5)
	b.box(0.5, 0.05, 0.5, 1.0, 0.16, 1.05, WM, MB.WOOD)
	# drying rack with fish
	b.cyl(0.015, 0.015, 0.45, 0.2, 0, 1.2, WD, MB.WOOD, 4)
	b.cyl(0.015, 0.015, 0.45, 0.2, 0, 1.8, WD, MB.WOOD, 4)
	b.box(0.015, 0.015, 0.62, 0.2, 0.43, 1.5, WD)
	for k in 5:
		b.box(0.012, 0.12, 0.045, 0.2, 0.3, 1.26 + k * 0.12, Color(0.72, 0.76, 0.8))
	Props.basket(b, 1.2, 0.21, 1.3, Color(0.66, 0.74, 0.8))
	Props.basket(b, 0.82, 0.21, 1.6, Color(0.66, 0.74, 0.8))
	Props.pelita(b, 1.3, 2.8, 0.55)
	b.at(1.62, -0.1, 2.3, 0.25)
	Props.sampan(b)
	b.reset()

static func _pemburu(b: MB) -> void:
	_house(b, 0.78, 0.72, 1.05, 0.85, 0.12, 0.46, 0.55, Color(0.46, 0.36, 0.26), Color(0.44, 0.4, 0.3), false, 0.1, MB.WOOD)
	_door(b, 0.78, 0.17, 1.145, 0.2, 0.34)
	_window(b, 1.305, 0.3, 0.7, 0.18, 0.18, true)
	_stairs(b, 0.78, 1.2, 0.26, 0.14, 1, false)
	# antlers above the door
	for s: float in [-1.0, 1.0]:
		b.cyl(0.01, 0.016, 0.2, 0.78 + s * 0.05, 0.6, 1.16, LIME, MB.COL, 4, Vector3(0.2, 0, -s * 0.7))
		b.cyl(0.006, 0.012, 0.1, 0.78 + s * 0.14, 0.7, 1.17, LIME, MB.COL, 4, Vector3(0, 0, s * 0.2))
	# hide stretched on a frame
	for sx: float in [1.45, 1.9]:
		b.cyl(0.015, 0.018, 0.6, sx, 0, 1.0, WD, MB.WOOD, 4, Vector3(0.12, 0, 0))
	b.box(0.5, 0.015, 0.02, 1.675, 0.52, 0.94, WD)
	b.box(0.36, 0.34, 0.015, 1.675, 0.14, 0.97, Color(0.76, 0.58, 0.36), MB.CLOTH, Vector3(0.12, 0, 0))
	# spear rack
	for k in 4:
		b.cyl(0.008, 0.01, 0.75, 0.16 + k * 0.07, 0, 1.3, WL, MB.WOOD, 4, Vector3(-0.2, 0, 0))
		b.cyl(0.0, 0.014, 0.07, 0.16 + k * 0.07, 0.72, 1.15, Color(0.7, 0.72, 0.76), MB.COL, 4, Vector3(-0.2, 0, 0))
	b.box(0.34, 0.02, 0.02, 0.26, 0.38, 1.22, WD)
	# campfire
	for k in 6:
		var a := TAU * k / 6.0
		b.sph(0.045, 1.25 + cos(a) * 0.13, 0.03, 1.62 + sin(a) * 0.13, Color(0.55, 0.53, 0.5), MB.COL, Vector3(1, 0.7, 1), 5, 3)
	b.cyl(0.0, 0.07, 0.2, 1.25, 0.02, 1.62, Color(1.0, 0.55, 0.15), MB.FIRE, 6)
	b.cyl(0.0, 0.04, 0.12, 1.28, 0.02, 1.6, Color(1.0, 0.85, 0.3), MB.FIRE, 5)
	b.cyl(0.03, 0.03, 0.3, 0.9, 0.03, 1.72, WM, MB.WOOD, 6, Vector3(0, 0.4, PI * 0.5))

static func _hen(b: MB, x: float, z: float, ry: float, col: Color) -> void:
	b.at(x, 0, z, ry)
	b.sph(0.05, 0, 0.07, 0, col, MB.COL, Vector3(0.8, 0.8, 1.15), 6, 4)
	b.sph(0.028, 0, 0.13, 0.05, col, MB.COL, Vector3.ONE, 5, 3)
	b.box(0.012, 0.025, 0.02, 0, 0.15, 0.05, RED)
	b.cyl(0.0, 0.008, 0.025, 0, 0.125, 0.085, Color(0.9, 0.7, 0.2), MB.COL, 4, Vector3(PI * 0.5, 0, 0))
	b.reset()

static func _kandang(b: MB) -> void:
	Props.fence(b, 0.12, 0.12, 1.88, 0.12)
	Props.fence(b, 0.12, 0.12, 0.12, 1.88)
	Props.fence(b, 1.88, 0.12, 1.88, 1.88)
	Props.fence(b, 0.12, 1.88, 0.8, 1.88)
	Props.fence(b, 1.25, 1.88, 1.88, 1.88)
	b.quad(1.7, 1.7, 1.0, 0.012, 1.0, Color(0.6, 0.5, 0.36))
	for sx: float in [0.3, 1.1]:
		b.cyl(0.025, 0.03, 0.55, sx, 0, 0.3, WD, MB.WOOD, 5)
		b.cyl(0.025, 0.03, 0.4, sx, 0, 0.85, WD, MB.WOOD, 5)
	b.box(1.05, 0.05, 0.8, 0.7, 0.44, 0.57, _th(1), MB.THATCH, Vector3(0.26, 0, 0))
	b.sph(0.2, 0.55, 0.08, 0.5, Color(0.86, 0.74, 0.4), MB.THATCH, Vector3(1.2, 0.6, 1), 7, 4, 0.3, 4)
	b.box(0.5, 0.07, 0.14, 1.45, 0, 0.45, WM, MB.WOOD)
	b.box(0.44, 0.02, 0.09, 1.45, 0.06, 0.45, Color(0.3, 0.45, 0.55))
	_hen(b, 1.0, 1.3, 0.5, Color(0.8, 0.5, 0.25))
	_hen(b, 1.4, 1.1, 2.4, Color(0.92, 0.9, 0.84))
	_hen(b, 0.6, 1.5, 4.0, Color(0.35, 0.25, 0.2))
	_hen(b, 1.5, 1.55, 1.2, Color(0.8, 0.5, 0.25))
	# a goat
	b.at(0.75, 0, 1.05, 0.9)
	b.sph(0.11, 0, 0.2, 0, Color(0.9, 0.87, 0.8), MB.COL, Vector3(0.8, 0.8, 1.4), 7, 4)
	b.sph(0.06, 0, 0.3, 0.17, Color(0.86, 0.82, 0.74), MB.COL, Vector3(0.85, 0.9, 1.2), 6, 4)
	for sx: float in [-0.05, 0.05]:
		for sz: float in [-0.09, 0.09]:
			b.cyl(0.015, 0.015, 0.14, sx, 0, sz, Color(0.8, 0.76, 0.7), MB.COL, 4)
		b.cyl(0.004, 0.012, 0.06, sx * 0.6, 0.34, 0.15, WD, MB.COL, 4, Vector3(-0.4, 0, 0))
	b.reset()

static func _kebun(b: MB, rng: RandomNumberGenerator) -> void:
	b.quad(2.9, 1.9, 1.5, 0.012, 1.0, Color(0.48, 0.38, 0.27))
	for r in 3:
		for c in 5:
			var x := 0.3 + c * 0.42
			var z := 0.3 + r * 0.5
			b.cyl(0.015, 0.02, 0.75, x, 0, z, WD, MB.WOOD, 4)
			b.sway = 0.25
			b.cyl(0.07, 0.1, 0.62, x, 0.04, z, Color.from_hsv(rng.randf_range(0.27, 0.33), 0.6, rng.randf_range(0.36, 0.5)), MB.LEAF, 6)
			b.sway = 0.0
			for k in 4:
				var a := rng.randf() * TAU
				b.sph(0.022, x + cos(a) * 0.09, 0.15 + rng.randf() * 0.42, z + sin(a) * 0.09, RED if rng.randf() < 0.6 else Color(0.5, 0.75, 0.3), MB.COL, Vector3.ONE, 4, 3)
	# drying mats with pepper and clove
	b.quad(0.5, 0.4, 2.55, 0.02, 0.4, Color(0.78, 0.68, 0.46), MB.WEAVE)
	b.quad(0.4, 0.3, 2.55, 0.025, 0.4, Color(0.2, 0.16, 0.14))
	b.quad(0.5, 0.4, 2.55, 0.02, 0.95, Color(0.78, 0.68, 0.46), MB.WEAVE)
	b.quad(0.4, 0.3, 2.55, 0.025, 0.95, Color(0.7, 0.2, 0.14))
	Props.basket(b, 2.4, 0, 1.5, RED)
	Props.basket(b, 2.65, 0, 1.6, Color(0.25, 0.2, 0.16))
	Props.sack(b, 2.7, 0, 1.35)
	Props.fence(b, 0.08, 1.92, 2.92, 1.92, 0.2)

static func _gelanggang(b: MB) -> void:
	# sand training ground with a low fence
	b.box(2.8, 0.05, 2.8, 1.5, 0, 1.5, SANDC, MB.COL, Vector3.ZERO, 0.1)
	b.cyl(0.62, 0.62, 0.012, 1.5, 0.05, 1.75, Color(0.8, 0.7, 0.5), MB.COL, 20)
	b.cyl(0.5, 0.5, 0.012, 1.5, 0.055, 1.75, SANDC.lightened(0.1), MB.COL, 20)
	Props.fence(b, 0.1, 0.1, 0.1, 2.9, 0.24, RED.darkened(0.2))
	Props.fence(b, 2.9, 0.1, 2.9, 2.9, 0.24, RED.darkened(0.2))
	Props.fence(b, 0.1, 2.9, 1.15, 2.9, 0.24, RED.darkened(0.2))
	Props.fence(b, 1.85, 2.9, 2.9, 2.9, 0.24, RED.darkened(0.2))
	# gate
	for sx: float in [1.15, 1.85]:
		b.box(0.07, 0.75, 0.07, sx, 0, 2.9, RED.darkened(0.1), MB.WOOD)
	b.box(0.9, 0.05, 0.1, 1.5, 0.7, 2.9, WD, MB.WOOD)
	b.gable(1.0, 0.2, 0.36, 1.5, 0.75, 2.9, _th(0), false, 0.08)
	# pavilion (balai) at the back
	var ry := _house(b, 1.5, 0.62, 1.9, 0.7, 0.2, 0.42, 0.5, Color(0.5, 0.36, 0.25), _th(1), false, 0.14, MB.WOOD)
	_door(b, 1.5, 0.25, 0.97, 0.3, 0.34)
	_window(b, 0.95, 0.36, 0.97, 0.2, 0.18)
	_window(b, 2.05, 0.36, 0.97, 0.2, 0.18)
	b.box(1.9, 0.04, 0.16, 1.5, 0.2, 1.06, WM, MB.WOOD)
	_stairs(b, 1.5, 1.14, 0.4, 0.2, 2, false)
	b.box(2.0, 0.04, 0.04, 1.5, ry - 0.06, 0.98, ROYAL, MB.GOLD)
	# weapon rack, dummies, drums
	for k in 4:
		b.cyl(0.008, 0.01, 0.7, 2.62, 0.05, 1.3 + k * 0.1, WL, MB.WOOD, 4, Vector3(0, 0, 0.18))
		b.cyl(0.0, 0.016, 0.08, 2.5, 0.73, 1.3 + k * 0.1, Color(0.75, 0.77, 0.8), MB.COL, 4, Vector3(0, 0, 0.18))
	b.box(0.03, 0.03, 0.5, 2.58, 0.4, 1.45, WD, MB.WOOD)
	for dz: float in [1.35, 2.25]:
		b.cyl(0.03, 0.035, 0.5, 0.45, 0.05, dz, WM, MB.WOOD, 5)
		b.box(0.34, 0.035, 0.035, 0.45, 0.4, dz, WM, MB.WOOD)
		b.sph(0.08, 0.45, 0.6, dz, Color(0.85, 0.75, 0.5), MB.WEAVE, Vector3.ONE, 6, 4)
		b.cyl(0.07, 0.06, 0.2, 0.45, 0.22, dz, Color(0.85, 0.75, 0.5), MB.WEAVE, 6)
	for dx: float in [2.3, 2.55]:
		b.cyl(0.085, 0.07, 0.2, dx, 0.05, 2.45, RED.darkened(0.15), MB.WOOD, 8)
		b.cyl(0.08, 0.08, 0.012, dx, 0.25, 2.45, LIME, MB.COL, 8)
	Props.banner(b, 0.12, 2.9, 1.15, RED)
	Props.banner(b, 2.88, 2.9, 1.15, ROYAL)
	Props.pelita(b, 0.95, 2.72, 0.5)
	Props.pelita(b, 2.05, 2.72, 0.5)

static func _menara(b: MB) -> void:
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			b.cyl(0.028, 0.035, 1.5, 0.5 + sx * 0.3, 0, 0.5 + sz * 0.3, Color(0.66, 0.6, 0.38), MB.WOOD, 5, Vector3(sz * 0.1, 0, -sx * 0.1))
	for y: float in [0.45, 0.95]:
		b.box(0.6, 0.025, 0.025, 0.5, y, 0.5 + 0.26, WD, MB.WOOD)
		b.box(0.025, 0.025, 0.6, 0.5 + 0.26, y, 0.5, WD, MB.WOOD)
	b.box(0.62, 0.04, 0.62, 0.5, 1.42, 0.5, WM, MB.WOOD)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			b.box(0.03, 0.5, 0.03, 0.5 + sx * 0.27, 1.46, 0.5 + sz * 0.27, WD, MB.WOOD)
	b.box(0.6, 0.025, 0.025, 0.5, 1.66, 0.77, WM, MB.WOOD)
	b.box(0.025, 0.025, 0.6, 0.77, 1.66, 0.5, WM, MB.WOOD)
	b.hip(0.86, 0.32, 0.86, 0.5, 1.96, 0.5, _th(1))
	b.box(0.03, 1.5, 0.03, 0.34, 0, 0.9, WL, MB.WOOD, Vector3(-0.2, 0, 0))
	b.box(0.03, 1.5, 0.03, 0.52, 0, 0.9, WL, MB.WOOD, Vector3(-0.2, 0, 0))
	for k in 7:
		b.box(0.2, 0.02, 0.02, 0.43, 0.15 + k * 0.19, 0.87 - k * 0.039, WL, MB.WOOD)
	b.cyl(0.012, 0.012, 0.25, 0.8, 1.46, 0.8, WD, MB.WOOD, 4)
	b.cyl(0.0, 0.04, 0.12, 0.8, 1.7, 0.8, Color(1.0, 0.6, 0.2), MB.FIRE, 5)
	Props.banner(b, 0.2, 0.2, 2.45, RED)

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
	# sea lies toward +z
	b.box(2.9, 0.14, 1.7, 1.5, 0, 0.9, Color(0.7, 0.67, 0.62), MB.STONE)
	var ry := _house(b, 1.05, 0.68, 1.5, 0.85, 0.14, 0.5, 0.5, Color(0.56, 0.42, 0.3), _th(1), false, 0.16, MB.WOOD)
	b.hip(2.3, 0.2, 1.6, 1.05, ry - 0.06, 0.68, _th(1).darkened(0.1), 1.4)
	_door(b, 1.05, 0.19, 1.105, 0.3, 0.38)
	_window(b, 0.55, 0.3, 1.105, 0.2, 0.2)
	_window(b, 1.55, 0.3, 1.105, 0.2, 0.2)
	_window(b, 1.8, 0.3, 0.68, 0.2, 0.2, true)
	b.box(1.5, 0.04, 0.04, 1.05, ry - 0.08, 1.12, ROYAL, MB.GOLD)
	# pier
	b.box(0.85, 0.06, 3.0, 1.5, 0.1, 3.1, WM, MB.WOOD)
	for k in 7:
		for sx: float in [-0.4, 0.4]:
			b.cyl(0.04, 0.045, 1.1, 1.5 + sx, -0.75, 1.75 + k * 0.45, WD, MB.WOOD, 5)
	for k in 3:
		b.cyl(0.05, 0.055, 0.3, 1.1, 0.16, 2.2 + k * 1.0, WD, MB.WOOD, 6)
		b.cyl(0.05, 0.055, 0.3, 1.9, 0.16, 2.2 + k * 1.0, WD, MB.WOOD, 6)
	Props.pelita(b, 1.12, 4.5, 0.62)
	Props.pelita(b, 1.88, 4.5, 0.62)
	b.at(0, 0.14, 0)
	# cargo
	Props.crate(b, 2.3, 0, 0.4, 0.26)
	Props.crate(b, 2.6, 0, 0.45, 0.22, Color(0.55, 0.42, 0.28))
	Props.crate(b, 2.4, 0.26, 0.42, 0.2)
	Props.barrel(b, 2.3, 0, 0.9)
	Props.barrel(b, 2.5, 0, 1.05)
	Props.barrel(b, 2.7, 0, 0.88)
	for k in 4:
		Props.sack(b, 2.2 + k * 0.17, 0, 1.45)
	Props.sack(b, 2.37, 0.13, 1.45)
	Props.jar(b, 0.2, 0, 1.4, Color(0.3, 0.4, 0.6))
	Props.jar(b, 0.4, 0, 1.5, Color(0.8, 0.8, 0.82))
	Props.basket(b, 0.25, 0, 1.15, RED)
	b.reset()
	Props.banner(b, 0.2, 1.65, 1.5, ROYAL)
	Props.banner(b, 2.8, 1.65, 1.5, RED)
	# hoist
	b.cyl(0.03, 0.04, 1.1, 2.3, 0.14, 1.62, WD, MB.WOOD, 5)
	b.box(0.03, 0.03, 0.9, 2.3, 1.2, 1.95, WD, MB.WOOD, Vector3(0.25, 0, 0))
	b.cyl(0.004, 0.004, 0.5, 2.3, 0.6, 2.35, WD, MB.COL, 3)
	Props.crate(b, 2.3, 0.42, 2.35, 0.18)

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

static func _hull(b: MB, ln: float, wd: float, h: float, col: Color) -> void:
	b.box(wd, h, ln * 0.62, 0, 0, 0, col, MB.WOOD)
	b.box(wd * 0.78, h, ln * 0.26, 0, 0.03, ln * 0.4, col.darkened(0.06), MB.WOOD, Vector3(-0.22, 0, 0))
	b.box(wd * 0.86, h * 1.25, ln * 0.2, 0, 0.02, -ln * 0.38, col.darkened(0.06), MB.WOOD, Vector3(0.16, 0, 0))
	b.box(wd * 0.9, 0.03, ln * 0.6, 0, h, 0, col.lightened(0.18), MB.WOOD)

static func _junk(b: MB) -> void:
	# Ming treasure ship
	var hull := Color(0.45, 0.28, 0.2)
	_hull(b, 3.4, 0.95, 0.42, hull)
	b.box(1.0, 0.08, 2.2, 0, 0.36, 0, RED.darkened(0.1), MB.WOOD)
	b.box(0.9, 0.36, 0.8, 0, 0.45, -1.15, hull.lightened(0.08), MB.WOOD)
	b.gable(1.0, 0.2, 0.98, 0, 0.83, -1.15, Color(0.3, 0.4, 0.42), true, 0.06, MB.TILE)
	b.box(0.02, 0.14, 0.3, 0.46, 0.55, -1.15, GLOWC, MB.GLOW, Vector3.ZERO, 0.0)
	b.box(0.02, 0.14, 0.3, -0.46, 0.55, -1.15, GLOWC, MB.GLOW, Vector3.ZERO, 0.0)
	var masts := [[-0.45, 1.9, 1.0], [0.55, 2.4, 1.25], [1.3, 1.5, 0.8]]
	for m: Array in masts:
		var mz: float = m[0]
		var mh: float = m[1]
		var sw: float = m[2]
		b.cyl(0.03, 0.045, mh, 0, 0.42, mz, WD, MB.WOOD, 6)
		b.sway = 0.25
		for k in 6:
			b.box(sw, mh * 0.115, 0.03, 0, 0.62 + k * mh * 0.13, mz + 0.05, Color(0.78, 0.22, 0.15).lightened(0.05 * (k % 2)), MB.CLOTH, Vector3(0, 0.25, 0), 0.1)
			b.box(sw + 0.04, 0.02, 0.035, 0, 0.62 + k * mh * 0.13, mz + 0.05, WL, MB.WOOD, Vector3(0, 0.25, 0))
		b.box(0.02, 0.1, 0.2, 0, 0.42 + mh, mz - 0.1, ROYAL, MB.CLOTH)
		b.sway = 0.0
	b.sph(0.05, 0.3, 0.62, 1.55, Color(1.0, 0.3, 0.2), MB.GLOW, Vector3(1, 1.2, 1), 6, 4)
	b.sph(0.05, -0.3, 0.62, 1.55, Color(1.0, 0.3, 0.2), MB.GLOW, Vector3(1, 1.2, 1), 6, 4)
	Props.crate(b, 0.2, 0.44, 0.1, 0.2)
	Props.barrel(b, -0.25, 0.44, 0.3)

static func _dhow(b: MB) -> void:
	# Gujarati / Arab trading dhow with a lateen sail
	var hull := Color(0.55, 0.4, 0.26)
	_hull(b, 2.8, 0.8, 0.36, hull)
	b.box(0.7, 0.24, 0.6, 0, 0.38, -0.95, hull.lightened(0.1), MB.WOOD)
	b.cyl(0.03, 0.04, 1.7, 0, 0.36, 0.25, WD, MB.WOOD, 6, Vector3(0.12, 0, 0))
	b.sway = 0.25
	for k in 7:
		var t := float(k) / 7.0
		b.box(0.03, 0.2, 1.9 * (1.0 - t * 0.85), 0.03, 0.7 + k * 0.2, 0.25 - t * 0.6, LIME.darkened(0.04 * (k % 2)), MB.CLOTH, Vector3(0.5, 0, 0), 0.05)
	b.sway = 0.0
	b.box(0.03, 0.03, 2.3, 0, 1.3, 0.1, WL, MB.WOOD, Vector3(0.62, 0, 0))
	Props.sack(b, 0.15, 0.38, 0.5)
	Props.sack(b, -0.15, 0.38, 0.6)
	Props.jar(b, 0.0, 0.38, -0.3)

static func _lanun_boat(b: MB) -> void:
	var hull := Color(0.22, 0.2, 0.2)
	_hull(b, 2.2, 0.6, 0.28, hull)
	b.cyl(0.025, 0.035, 1.3, 0, 0.28, 0.1, WD, MB.WOOD, 5)
	b.sway = 0.3
	b.box(0.03, 0.8, 0.9, 0.02, 0.6, 0.1, Color(0.16, 0.14, 0.16), MB.CLOTH, Vector3(0, 0.2, 0), 0.1)
	b.box(0.02, 0.12, 0.26, 0, 1.5, 0.0, RED, MB.CLOTH)
	b.sway = 0.0

# ---------- upgrades: every level adds to the building's look ----------

static func _buffalo(b: MB, x: float, z: float, ry: float) -> void:
	b.at(x, 0, z, ry)
	var c := Color(0.3, 0.28, 0.3)
	b.sph(0.15, 0, 0.26, 0, c, MB.COL, Vector3(0.85, 0.8, 1.5), 8, 5)
	b.sph(0.085, 0, 0.3, 0.26, c, MB.COL, Vector3(0.9, 0.85, 1.25), 7, 4)
	for s: float in [-1.0, 1.0]:
		b.cyl(0.006, 0.02, 0.16, s * 0.05, 0.36, 0.22, Color(0.75, 0.72, 0.66), MB.COL, 5, Vector3(-0.5, 0, -s * 1.15))
		for sz: float in [-0.13, 0.13]:
			b.cyl(0.024, 0.02, 0.16, s * 0.07, 0, sz, c.darkened(0.15), MB.COL, 5)
	b.reset()

static func _upgrade(b: MB, id: String, lvl: int, rng: RandomNumberGenerator) -> void:
	var stone := Color(0.74, 0.72, 0.67)
	match id:
		"sawah":
			# sluice gate and a buffalo; then stone-capped bunds, a water wheel and banners
			for sx: float in [1.3, 1.7]:
				b.box(0.05, 0.3, 0.05, sx, 0, 2.92, WD, MB.WOOD)
			b.box(0.5, 0.05, 0.06, 1.5, 0.28, 2.92, WD, MB.WOOD)
			b.box(0.34, 0.16, 0.03, 1.5, 0.06, 2.92, WL, MB.WOOD)
			_buffalo(b, 0.75, 0.75, 0.7)
			if lvl >= 3:
				for k in 2:
					b.box(3.0, 0.03, 0.2, 1.5, 0.09, 0.08 + k * 2.84, stone, MB.STONE)
					b.box(0.2, 0.03, 2.66, 0.08 + k * 2.84, 0.09, 1.5, stone, MB.STONE)
				b.cyl(0.36, 0.36, 0.07, 2.95, 0.44, 1.5, WM, MB.WOOD, 12, Vector3(0, 0, PI * 0.5))
				for k in 6:
					b.box(0.09, 0.03, 0.72, 2.95, 0.425, 1.5, WD, MB.WOOD, Vector3(k * PI / 6.0, 0, 0))
				for sz: float in [1.25, 1.75]:
					b.box(0.05, 0.5, 0.05, 2.95, 0, sz, WD, MB.WOOD)
				Props.banner(b, 0.1, 0.1, 1.0, ROYAL)
				Props.banner(b, 2.9, 2.9, 1.0, RED)
				Props.pelita(b, 0.1, 2.9, 0.55)
		"balak":
			b.box(1.3, 0.5, 0.04, 0.8, 0, 0.2, WM, MB.WOOD)
			for k in 3:
				b.cyl(0.065, 0.065, 0.6, 1.5, 0.065, 0.75 + k * 0.14, WL.darkened(0.08 * (k % 2)), MB.WOOD, 7, Vector3(0, 0, PI * 0.5))
			Props.pelita(b, 1.85, 0.2, 0.6)
			if lvl >= 3:
				b.gable(1.5, 0.3, 1.15, 0.8, 0.74, 0.66, _th(1), false, 0.06)
				# pit saw frame and a timber cart
				for sx: float in [0.75, 1.25]:
					b.box(0.04, 0.7, 0.04, sx, 0, 1.2, WD, MB.WOOD)
				b.box(0.6, 0.04, 0.04, 1.0, 0.68, 1.2, WD, MB.WOOD)
				b.box(0.02, 0.5, 0.07, 1.0, 0.16, 1.2, Color(0.72, 0.74, 0.78), MB.GOLD)
				b.box(0.5, 0.05, 0.3, 1.0, 0.14, 1.78, WM, MB.WOOD)
				for sx: float in [0.82, 1.18]:
					b.cyl(0.1, 0.1, 0.03, sx, 0.1, 1.95, WD, MB.WOOD, 10, Vector3(PI * 0.5, 0, 0))
				b.cyl(0.05, 0.05, 0.45, 0.78, 0.24, 1.78, WL, MB.WOOD, 7, Vector3(0, 0, PI * 0.5))
		"jeti":
			b.at(0.42, -0.1, 2.45, -0.3)
			Props.sampan(b, Color(0.4, 0.3, 0.22))
			b.reset()
			# net drying between poles
			for sz: float in [1.25, 1.9]:
				b.cyl(0.015, 0.015, 0.55, 1.82, 0, sz, WD, MB.WOOD, 4)
			b.box(0.012, 0.3, 0.62, 1.82, 0.22, 1.575, Color(0.62, 0.66, 0.6), MB.WEAVE)
			Props.pelita(b, 0.7, 2.8, 0.55)
			if lvl >= 3:
				for sx: float in [-0.3, 0.3]:
					for sz: float in [2.3, 2.8]:
						b.box(0.035, 0.5, 0.035, 1.0 + sx, 0.21, sz, RED.darkened(0.15), MB.WOOD)
				b.hip(0.9, 0.26, 0.8, 1.0, 0.71, 2.55, _th(1))
				b.sph(0.035, 1.0, 1.0, 2.55, ROYAL, MB.GOLD, Vector3(1, 1.4, 1), 6, 4)
				for k in 3:
					b.cyl(0.07, 0.09, 0.2, 1.72, 0.0 + 0.0, 0.3 + k * 0.2, Color(0.75, 0.64, 0.4), MB.WEAVE, 7)
				Props.banner(b, 0.12, 0.2, 1.2, TEAL)
		"pemburu":
			for k in 3:
				b.sph(0.04, 0.5 + k * 0.28, 0.72, 1.16, LIME, MB.COL, Vector3(1, 1.1, 0.7), 6, 4)
			b.cyl(0.14, 0.14, 0.04, 0.3, 0.26, 1.82, Color(0.85, 0.75, 0.5), MB.WEAVE, 10, Vector3(PI * 0.5 - 0.2, 0, 0))
			b.cyl(0.06, 0.06, 0.045, 0.3, 0.26, 1.83, RED, MB.COL, 8, Vector3(PI * 0.5 - 0.2, 0, 0))
			b.box(0.03, 0.3, 0.03, 0.3, 0, 1.76, WD, MB.WOOD)
			if lvl >= 3:
				# lookout platform and a tiger pelt on the wall
				for sx: float in [-0.18, 0.18]:
					for sz: float in [-0.18, 0.18]:
						b.cyl(0.02, 0.025, 1.0, 1.72 + sx, 0, 0.3 + sz, Color(0.62, 0.56, 0.36), MB.WOOD, 4)
				b.box(0.46, 0.03, 0.46, 1.72, 1.0, 0.3, WM, MB.WOOD)
				b.hip(0.6, 0.22, 0.6, 1.72, 1.36, 0.3, _th(1))
				for sx: float in [-0.2, 0.2]:
					b.box(0.02, 0.36, 0.02, 1.72 + sx, 1.0, 0.5, WD, MB.WOOD)
				b.box(0.02, 0.26, 0.4, 1.32, 0.26, 0.42, Color(0.88, 0.52, 0.16), MB.CLOTH)
				for k in 4:
					b.box(0.024, 0.24, 0.03, 1.32, 0.27, 0.27 + k * 0.1, Color(0.14, 0.1, 0.08))
				Props.banner(b, 0.12, 0.15, 1.25, RED)
		"kandang":
			_buffalo(b, 1.45, 1.45, 2.6)
			b.sph(0.16, 0.35, 0.07, 0.55, Color(0.86, 0.74, 0.4), MB.THATCH, Vector3(1.1, 0.7, 1), 7, 4, 0.3, 9)
			Props.jar(b, 1.7, 0, 0.75, Color(0.4, 0.3, 0.24))
			if lvl >= 3:
				b.gable(1.25, 0.32, 1.0, 0.7, 0.62, 0.57, _th(1), false, 0.06)
				Props.pelita(b, 0.74, 1.95, 0.5)
				Props.pelita(b, 1.3, 1.95, 0.5)
				Props.basket(b, 1.7, 0, 0.3, Color(0.96, 0.93, 0.85))
				Props.basket(b, 1.5, 0, 0.25, Color(0.96, 0.93, 0.85))
				_hen(b, 0.4, 1.2, 1.0, Color(0.92, 0.9, 0.84))
		"kebun":
			# drying shed over the mats
			for sx: float in [2.28, 2.84]:
				b.cyl(0.02, 0.024, 0.6, sx, 0, 0.18, WD, MB.WOOD, 4)
				b.cyl(0.02, 0.024, 0.45, sx, 0, 1.2, WD, MB.WOOD, 4)
			b.box(0.75, 0.04, 1.2, 2.56, 0.5, 0.69, _th(1), MB.THATCH, Vector3(0.14, 0, 0))
			if lvl >= 3:
				for r in 3:
					b.box(1.9, 0.025, 0.025, 1.14, 0.75, 0.3 + r * 0.5, WL, MB.WOOD)
				for c in 5:
					b.box(0.025, 0.025, 1.05, 0.3 + c * 0.42, 0.77, 0.8, WL, MB.WOOD)
				for k in 5:
					Props.basket(b, 0.3 + k * 0.42, 0, 1.72, RED if k % 2 == 0 else Color(0.2, 0.16, 0.14))
				Props.pelita(b, 0.1, 0.1, 0.6)
				Props.pelita(b, 2.9, 1.9, 0.6)
				Props.banner(b, 2.92, 0.08, 1.1, Color(0.3, 0.6, 0.35))
		"gelanggang":
			for p: Vector2 in [Vector2(0.14, 0.14), Vector2(2.86, 0.14)]:
				Props.pelita(b, p.x, p.y, 0.6)
			b.cyl(0.64, 0.64, 0.008, 1.5, 0.062, 1.75, ROYAL, MB.GOLD, 24)
			b.cyl(0.6, 0.6, 0.01, 1.5, 0.063, 1.75, SANDC.lightened(0.1), MB.COL, 24)
			# gong
			for sx: float in [0.32, 0.68]:
				b.box(0.03, 0.5, 0.03, sx, 0.05, 0.9, RED.darkened(0.2), MB.WOOD)
			b.box(0.42, 0.03, 0.03, 0.5, 0.53, 0.9, RED.darkened(0.2), MB.WOOD)
			b.cyl(0.13, 0.13, 0.02, 0.5, 0.33, 0.9, ROYAL.darkened(0.1), MB.GOLD, 12, Vector3(PI * 0.5, 0, 0))
			if lvl >= 3:
				b.box(1.0, 0.14, 0.4, 1.5, 1.08, 0.62, Color(0.5, 0.36, 0.25), MB.WOOD)
				b.gable(1.4, 0.36, 0.8, 1.5, 1.2, 0.62, _th(1), false, 0.14)
				b.sph(0.045, 1.5, 1.72, 0.62, ROYAL, MB.GOLD, Vector3(1, 1.6, 1), 6, 4)
				Props.banner(b, 0.12, 1.5, 1.3, ROYAL)
				Props.banner(b, 2.88, 1.5, 1.3, RED)
				# keris monument
				b.box(0.22, 0.14, 0.22, 2.5, 0.05, 0.9, stone, MB.STONE)
				b.box(0.03, 0.34, 0.012, 2.5, 0.19, 0.9, Color(0.85, 0.87, 0.92), MB.GOLD, Vector3(0, 0, 0.12))
				b.box(0.1, 0.03, 0.03, 2.5, 0.19, 0.9, ROYAL, MB.GOLD)
		"menara":
			for k in 3:
				b.cyl(0.07, 0.07, 0.015, 0.25 + k * 0.25, 1.56, 0.79, RED if k % 2 == 0 else ROYAL, MB.COL, 8, Vector3(PI * 0.5, 0, 0))
				b.cyl(0.07, 0.07, 0.015, 0.79, 1.56, 0.25 + k * 0.25, ROYAL if k % 2 == 0 else RED, MB.COL, 8, Vector3(0, 0, PI * 0.5))
			b.cyl(0.012, 0.012, 0.25, 0.2, 1.46, 0.8, WD, MB.WOOD, 4)
			b.cyl(0.0, 0.04, 0.12, 0.2, 1.7, 0.8, Color(1.0, 0.6, 0.2), MB.FIRE, 5)
			if lvl >= 3:
				b.box(0.82, 0.3, 0.82, 0.5, 0, 0.5, stone, MB.STONE)
				b.sph(0.04, 0.5, 2.3, 0.5, ROYAL, MB.GOLD, Vector3(1, 1.5, 1), 6, 4)
				b.cyl(0.05, 0.07, 0.09, 0.5, 1.82, 0.5, ROYAL.darkened(0.1), MB.GOLD, 7)
				Props.banner(b, 0.82, 0.2, 2.6, ROYAL)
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
			# beacon tower
			b.box(0.34, 1.3, 0.34, 2.72, 0.14, 0.22, stone, MB.STONE)
			b.box(0.44, 0.05, 0.44, 2.72, 1.44, 0.22, WD, MB.WOOD)
			b.cyl(0.0, 0.1, 0.24, 2.72, 1.5, 0.22, Color(1.0, 0.6, 0.2), MB.FIRE, 6)
			for k in 3:
				Props.crate(b, 0.25 + k * 0.24, 0.14, 1.52, 0.2, Color(0.6, 0.45, 0.3).darkened(0.08 * k))
			if lvl >= 3:
				for sx: float in [1.05, 1.95]:
					b.box(0.08, 0.9, 0.08, sx, 0.14, 1.78, RED, MB.COL)
				b.box(1.1, 0.07, 0.12, 1.5, 0.98, 1.78, RED.darkened(0.15), MB.COL)
				b.gable(1.3, 0.2, 0.4, 1.5, 1.05, 1.78, Color(0.74, 0.34, 0.2), false, 0.1, MB.TILE)
				b.box(0.5, 0.1, 0.02, 1.5, 0.84, 1.8, ROYAL, MB.GOLD)
				for k in 3:
					Props.banner(b, 1.08, 2.6 + k * 0.7, 0.9, ROYAL if k % 2 == 0 else RED)
				b.box(0.8, 0.14, 0.45, 1.05, 1.42, 0.68, Color(0.56, 0.42, 0.3), MB.WOOD)
				b.gable(1.2, 0.34, 0.8, 1.05, 1.54, 0.68, _th(1), false, 0.14)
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
