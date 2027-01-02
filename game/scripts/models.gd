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

static var _cache := {}
static var yard_jar := true   # a house's water jar by its steps is part of its model (false: HomeWater shows it, with what is in it)
static var LV := 1   # level of the building currently being modelled
static var TURN := 0   # a burial ground: how it is turned toward the camera (Pusara), 0..3
## Fruit that ripens with the work (see Game._update_fruit) is left off a building's own mesh when SPOTS is an
## array: each fruit's place is noted there instead, and the game hangs them on as a MultiMesh.
static var SPOTS: Variant = null
static var _bare := {}

## A farm without its fruit, and where the fruit hangs: [mesh, Array of Transform3D].
static func bare(id: String, lvl: int) -> Array:
	var key := "%s:%d" % [id, lvl]
	if not _bare.has(key):
		SPOTS = []
		var m := mesh(id + "_bare", lvl, 0)
		_bare[key] = [m, SPOTS]
		SPOTS = null
	return _bare[key]

## Draws one fruit, or notes its place when the fruit is kept apart. True if it was only noted.
static func fruit_at(p: Vector3, rot := Vector3.ZERO) -> bool:
	if SPOTS == null:
		return false
	(SPOTS as Array).append(Transform3D(Basis.from_euler(rot), p))
	return true

## Roof colour by level: weathered attap, fresh golden attap, then dark ironwood shingles.
static func _th(k: int) -> Color:
	if LV >= 3:
		return Color(0.42, 0.27, 0.2) if k == 0 else Color(0.5, 0.31, 0.22)
	if LV == 2:
		return Color(0.68, 0.54, 0.32) if k == 0 else Color(0.8, 0.64, 0.38)
	return Color(0.53, 0.46, 0.34) if k == 0 else Color(0.64, 0.54, 0.37)

static func mesh(id: String, lvl := 1, variant := 0) -> ArrayMesh:
	# Placement supplies a variant for every building. Only these builders use it.
	if D.GRAVES.has(id):   # its own look, and above it the turn: the trees stand where the camera does not look from (Pusara.variant)
		variant = (variant & 1 if id == "kubur" else 0) | (variant & 12)
		TURN = Pusara.turn_in(variant)
	elif variant != 0 and id != "rumah" and id != "door_leaf" and not Later.of("models_decor").CATALOGUE.has(id):
		variant = 0
	var key := "%s:%d:%d" % [id, lvl, variant]
	var luck := hash(key)   # (the yard is planted alike with and without the jar)
	if id == "rumah" and not yard_jar:
		key += ":nojar"
	if _cache.has(key):
		return _cache[key]
	var b := MB.new()
	b.split_fire = true
	var rng := RandomNumberGenerator.new()
	rng.seed = luck if id == "rumah" or Later.of("models_decor").CATALOGUE.has(id) or variant == 0 else hash("%s:%d:0" % [id, lvl])   # stand: the bushes of a garden where its guests expect them
	LV = lvl if id != "istana" else (1 if lvl < 3 else (2 if lvl < 5 else 3))
	match id:
		"istana": _istana(b, lvl)
		"ladang", "kubur_cina", "semaian", "tukar", "wakaf", "ikan_bakar", "akademi", "wayang", "rumah_pelawat": Later.of("models_play").build(b, id, lvl)
		"padang", "sepak_raga", "sasar", "tepian": Later.of("models_sport").build(b, id, lvl)
		"ladang_bare": Later.of("models_play").build(b, "ladang", lvl)
		"kebun_bare": _kebun(b, rng)
		"fruit_chilli": b.cyl(0.013, 0.004, 0.065, 0, 0, 0, Color(1, 1, 1), MB.COL, 4)
		"fruit_pepper": _w_bar(b, Vector3.ZERO, Vector3(0, -0.085, 0), 0.017, Color(1, 1, 1), 4, 0.006, MB.COL)
		"kubur_india", "kubur_kadazan", "kubur_iban": Later.of("models_rest").build(b, id, lvl)
		"rumah": _rumah(b, lvl, variant, rng)
		"door_leaf": _door_leaf(b, lvl, variant)
		"sawah": _sawah(b)
		"balak": _balak(b)
		"tebang": _tebang(b)
		"jeti": _jeti(b)
		"pangkalan": _pangkalan(b)
		"pemburu": _pemburu(b)
		"kandang": ModelsPen.build(b, LV)
		"kandang_ways": _kandang_ways(b)   # (see there)
		"kebun": _kebun(b, rng)
		"gelanggang": _gelanggang(b)
		"menara": _menara(b)
		"gudang": _gudang(b)
		"kedai": _kedai(b)
		"pelabuhan": _pelabuhan(b)
		"perigi": _perigi(b)
		"bomba": _bomba(b)
		"pelita": _h_lamp(b, lvl)
		"kelapa": _h_kelapa(b, lvl, rng)
		"taman": _taman(b, rng)
		"jalan": _h_jalan(b, lvl)
		_ when Later.of("models_decor").CATALOGUE.has(id): Later.of("models_decor").build(b, id, lvl, variant)
		"sisi_melayu", "sisi_cina", "sisi_india", "sisi_kadazan", "sisi_iban": Later.of("models_shrine").yard(b, Later.of("models_shrine").YARDS[id])   # what stands beside a house
		"balai": ModelsHall.balai(b, lvl)
		"tabib": ModelsTown.tabib(b, lvl)
		"hospital": ModelsTown.hospital(b, lvl)
		"sekolah": ModelsTown.sekolah(b, lvl)
		"warung": ModelsTown.warung(b, lvl)
		"pasar": ModelsTown.pasar(b, lvl)
		"kubur": ModelsTown.kubur(b, lvl, variant)
		"junk": _junk(b)
		"dhow": _dhow(b)
		"lanun": _lanun_boat(b)
		"kapal_portugis", "kapal_belanda", "kapal_inggeris": _warship(b, id.trim_prefix("kapal_"))
		"rice": _rice(b)
		"plough": _plough(b)
		"kerbau_far", "kerbau_pen":   # the living buffalo seen from far off, in one piece (Kerbau)
			_buffalo(b, 0, 0, 0)
			if id == "kerbau_far":
				_w_egret(b, 0.0, 0.36, -0.06, 0.5, false, 0.75)
		"egret": _w_egret(b, 0, 0, 0, 0, false, 0.75)
		"kaamatan": ModelsBorneo.kaamatan(b, lvl)
		"lihing": ModelsBorneo.lihing(b, lvl)
		"kedai_tuak": ModelsTavern.build(b, lvl)   # tavern
		"bangsal", "busut", "wood_half", "wood_beam", "wood_wedge", "busut_billet", "busut_skirt", "busut_coal": Later.of("models_wood").build(b, id, lvl)   # the wood chain
		"pondok_serat", "tenun", "celup", "cloth_loom", "cloth_web", "cloth_beam", "cloth_wheel", "cloth_hank0", "cloth_hank1", "cloth_hank2", "cloth_hank3", \
		"cloth_hung0", "cloth_hung1", "cloth_hung2", "cloth_hung3", "cloth_hung4", "cloth_hung5", "cloth_hung6", "cloth_hung7": Later.of("models_cloth").build(b, id, lvl)   # the cloth chain
		"relau", "relau_hot", "relau_cold", "tukang_puputan", "tukang_arang": Later.of("models_metal").build(b, id, lvl)   # the metal chain
		"zirah", "zirah_cuirass", "zirah_hide0", "zirah_hide1", "zirah_hide2", "zirah_hide3", "zirah_hide4": Later.of("models_armour").build(b, id, lvl)   # the Armourer's Shed
		"pangkalan_balak": Later.of("models_moving").landing(b)   # the Log Landing (Moving)
		"gerai_kain": Later.of("models_stall").build(b, lvl)   # the cloth stall
		"gawai": ModelsBorneo.gawai(b, lvl)
		"rumah_panjang": ModelsBorneo.rumah_panjang(b, lvl)
		"rumah_panjang_feast": ModelsBorneo.rumah_panjang(b, lvl, true)   # its deck cleared for the long mat (LongMat)
		"masjid": _c_masjid(b)
		"tokong": _c_tokong(b)
		"kuil": _c_kuil(b)
		"tukang": _c_tukang(b)
		"sinseh": _c_sinseh(b)
		"chetti": _c_chetti(b)
		"lombong": _c_lombong(b)
	if lvl >= 2:
		_upgrade(b, id, lvl, rng)
	if id in ["istana", "balai", "masjid", "tokong", "kuil"]:
		Coat.polish(b)
	if Later.of("fx").SMOKE.has(id) and not b._smokes.any(func(e: Array) -> bool: return e[1] >= Smoke.HEARTH and e[2] >= 0.5):
		var k: Array = Later.of("fx").SMOKE[id]   # its kitchen: where it comes out of the roof
		var x := float(D.B[id]["w"]) * float(k[0])
		var z := float(D.B[id]["d"]) * float(k[2])
		b.smoke(x, Smoke.roof_at(b, x, z, 0.4) - 0.02, z, Smoke.HEARTH, k[3], 1.0, 1.0 if id in Later.of("fx").SEAWARD else 0.0)
	LV = 1
	var m := b.build()
	_cache[key] = m
	return m

# ---------- shared pieces ----------

## Moves the builder into a local frame at (x,y,z) turned by ry; returns the old base so that it can be put back.
## Inside a frame turned by PI/2 everything drawn facing +z faces +x in the model.
static func _h_in(b: MB, x: float, y: float, z: float, ry := 0.0) -> Transform3D:
	var old := b.base
	b.base = old * Transform3D(Basis(Vector3.UP, ry), Vector3(x, y, z))
	return old

static func _window(b: MB, x: float, y: float, z: float, w: float, h: float, face_x := false, paint := Color(-1, 0, 0)) -> void:
	# shuttered window: glowing opening, balusters, carved fanlight, sill and two open shutters
	var leaf := WM if paint.r < 0.0 else paint
	var old := _h_in(b, x, y, z, PI * 0.5 if face_x else 0.0)
	_h_card(b, w, h, 0, 0, 0.006, LAMPC, MB.GLOW, 1.0, 0.0)
	_h_card(b, w, 0.014, 0, h * 0.42, 0.013, WD, MB.WOOD)
	for k in 3:
		_h_card(b, 0.012, h * 0.42, w * (k - 1) * 0.27, 0, 0.012, WD, MB.WOOD)
	_h_card(b, w + 0.05, 0.07, 0, h + 0.02, 0.012, leaf.lerp(WL, 0.6), MB.CARVE, 1.55)
	b.box(w + 0.1, 0.022, 0.05, 0, -0.022, 0.022, WD, MB.WOOD)
	b.box(w + 0.07, 0.022, 0.036, 0, h, 0.018, WD, MB.WOOD)
	for s: float in [-1.0, 1.0]:
		_h_card(b, 0.015, h, s * (w * 0.5 - 0.006), 0, 0.013, WD, MB.WOOD)
		var frame := _h_in(b, s * w * 0.7, 0, 0.02 + w * 0.12, -s * 0.52)
		b.box(w * 0.46, h, 0.018, 0, 0, 0, leaf, MB.WOOD)
		# Recessed panels and sunlit rails on the outward face of each shutter.
		_h_card(b, w * 0.34, h * 0.8, 0, h * 0.1, 0.011, leaf.darkened(0.24), MB.WOOD, 1.0, 0.24)
		for rail in [0.1, 0.48, 0.86]:
			_h_card(b, w * 0.36, h * 0.055, 0, h * rail, 0.013, leaf.lerp(WL, 0.32), MB.WOOD, 1.0, 0.35)
		b.base = frame
	b.base = old

static func _stairs(b: MB, x: float, z: float, w: float, top: float, steps: int, tiled := true) -> void:
	# descends toward +z starting at z
	var ln := steps * 0.11
	if not tiled:
		# timber steps between two stringers
		for k in steps:
			b.box(w, 0.03, 0.1, x, top * float(steps - k) / steps - 0.03, z + 0.055 + k * 0.11, WL, MB.WOOD)
		for s: float in [-1.0, 1.0]:
			b.extrude(PackedVector2Array([Vector2(0, 0), Vector2(ln, 0), Vector2(ln, 0.06), Vector2(0, top)]), 0.03, x + s * (w * 0.5 + 0.015), 0, z, WD, MB.WOOD, Vector3(0, -PI * 0.5, 0))
			b.box(0.035, top + 0.16, 0.035, x + s * (w * 0.5 + 0.02), 0, z + 0.02, WD, MB.WOOD)
		return
	# the tiled masonry stair of a Melaka house: lime-washed treads, patterned risers, low side walls
	var pal := [[TEAL, Color(0.95, 0.85, 0.5)], [RED, LIME], [Color(0.2, 0.38, 0.66), Color(0.95, 0.85, 0.5)], [Color(0.3, 0.56, 0.32), LIME]]
	var nt := maxi(3, int(round(w / 0.058)))
	for k in steps:
		var hh := top * float(steps - k) / steps
		var rise := top / steps
		b.box(w, hh, 0.11, x, 0, z + 0.055 + k * 0.11, Color(0.94, 0.89, 0.79), MB.PLASTER, Vector3.ZERO, 0.1)
		for t in nt:
			var c: Color = pal[k % pal.size()][(t + k) % 2]
			_h_card(b, w / nt - 0.008, rise - 0.03, x - w * 0.5 + w * (t + 0.5) / nt, hh - rise + 0.008, z + 0.115 + k * 0.11, c, MB.GLAZE)
	for s: float in [-1.0, 1.0]:
		var sx := x + s * (w * 0.5 + 0.028)
		b.extrude(PackedVector2Array([Vector2(0, 0), Vector2(ln + 0.02, 0), Vector2(ln + 0.02, 0.1), Vector2(ln * 0.55, top * 0.5 + 0.08), Vector2(0, top + 0.1)]), 0.056, sx, 0, z, LIME, MB.PLASTER, Vector3(0, -PI * 0.5, 0), 0.12)
		b.box(0.085, 0.17, 0.085, sx, 0, z + ln + 0.03, LIME, MB.PLASTER, Vector3.ZERO, 0.12)
		b.cyl(0.0, 0.062, 0.055, sx, 0.17, z + ln + 0.03, ROYAL if LV >= 3 else Color(0.78, 0.4, 0.28), MB.GOLD if LV >= 3 else MB.CLAY, 6)

static func _finial(b: MB, x: float, y: float, z: float, axis_z := false, col := WD) -> void:
	# crossed gable horns (silang gunting), curling outward
	var gold := LV >= 3 and col == WD or col == ROYAL
	for s: float in [-1.0, 1.0]:
		var pts := PackedVector3Array()
		for p: Vector2 in [Vector2(-0.045, -0.07), Vector2(0.03, 0.07), Vector2(0.13, 0.2)]:
			pts.append(Vector3(x + s * p.x, y + p.y, z) if axis_z else Vector3(x, y + p.y, z + s * p.x))
		b.tube(pts, 0.019, ROYAL if gold else col, MB.GOLD if gold else MB.WOOD, 4, 0.009)

## Timber house body on stilts with a curved gable roof. Returns the eave height. Optional settings in o:
## ox / oz roof overhang along and across the ridge, paint (trim colour), dado (plank skirting), limas (hip roof),
## shift (roof pushed toward +z), and everything that _h_roof understands.
static func _house(b: MB, cx: float, cz: float, w: float, d: float, stilt: float, wall_h: float, roof_h: float, wall: Color, roof: Color, axis_z := false, lift := 0.1, wall_mat := MB.WEAVE, o := {}) -> float:
	var hw := w * 0.5
	var hd := d * 0.5
	if stilt > 0.08:
		# posts around the edge; those the camera sees stand on stone footings
		var nx := maxi(2, int(round(w / 0.5)) + 1)
		var nz := maxi(2, int(round(d / 0.5)) + 1)
		for a in nx:
			for c in nz:
				if a > 0 and a < nx - 1 and c > 0 and c < nz - 1:
					continue
				var px := cx - hw + 0.06 + (w - 0.12) * a / (nx - 1)
				var pz := cz - hd + 0.06 + (d - 0.12) * c / (nz - 1)
				b.cyl(0.03, 0.034, stilt, px, 0, pz, WD.lightened(0.08), MB.WOOD, 5)
				if stilt > 0.18 and (a == nx - 1 or c == nz - 1):
					b.box(0.1, 0.045, 0.1, px, 0, pz, Color(0.74, 0.71, 0.65), MB.STONE)
		b.box(w + 0.02, 0.04, d + 0.02, cx, stilt - 0.04, cz, WD, MB.WOOD)
	b.box(w + 0.1, 0.05, d + 0.1, cx, stilt, cz, WM.lightened(0.06), MB.WOOD)
	var y := stilt + 0.05
	b.box(w, wall_h, d, cx, y, cz, wall, wall_mat, Vector3.ZERO, 0.14)
	var dado: Color = o.get("dado", WM)
	for f in 2:
		# plank skirting below the rail on the two faces the camera sees
		var old := _h_in(b, cx + (hw if f == 1 else 0.0), y, cz + (hd if f == 0 else 0.0), PI * 0.5 * f)
		_h_card(b, w if f == 0 else d, wall_h * 0.28, 0, 0, 0.005, dado, MB.WOOD)
		b.base = old
	for p: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:
		b.box(0.05, wall_h, 0.05, cx + p.x * hw, y, cz + p.y * hd, WD, MB.WOOD)
	b.box(w + 0.03, 0.025, d + 0.03, cx, y + wall_h * 0.28, cz, WD, MB.WOOD)
	b.box(w + 0.06, 0.04, d + 0.06, cx, y + wall_h, cz, WD, MB.WOOD)
	var ry := y + wall_h + 0.03
	var ox: float = o.get("ox", 0.46)
	var oz: float = o.get("oz", 0.5)
	if o.get("limas", false):
		_h_limas(b, w + oz, roof_h, d + oz, cx, ry, cz, roof, w * 0.46, o)
	elif axis_z:
		_h_roof(b, d + ox, roof_h, w + oz, cx, ry, cz + float(o.get("shift", 0.0)), roof, true, lift, o)
	else:
		_h_roof(b, w + ox, roof_h, d + oz, cx, ry, cz, roof, false, lift, o)
	return ry

static func _door(b: MB, x: float, y: float, z: float, w: float, h: float, lit := true, paint := Color(-1, 0, 0), leaves := true) -> void:
	# framed doorway with a carved fanlight; two leaves stand open when lit, otherwise it is barred (leaves = false: the
	# leaves are hung separately and swing: see rumah_door and Game._hang_doors)
	var leaf := WM if paint.r < 0.0 else paint
	var old := _h_in(b, x, y, z)
	if lit:
		_h_card(b, w, h, 0, 0, 0.007, LAMPC, MB.GLOW, 1.0, 0.25)
		for s: float in ([-1.0, 1.0] if leaves else []):
			b.box(w * 0.42, h * 0.96, 0.018, s * (w * 0.5 + w * 0.09), 0.0, 0.02 + w * 0.18, leaf, MB.WOOD, Vector3(0, -s * 1.12, 0))
	else:
		_h_card(b, w, h, 0, 0, 0.007, leaf, MB.WOOD)
		for k in 2:
			b.box(w, 0.03, 0.02, 0, h * (0.2 + 0.5 * k), 0.018, WD, MB.WOOD)
	_h_card(b, w + 0.05, 0.075, 0, h + 0.03, 0.014, leaf.lerp(WL, 0.6), MB.CARVE, 1.48)
	b.box(w + 0.09, 0.03, 0.04, 0, h, 0.018, WD, MB.WOOD)
	b.box(w + 0.09, 0.02, 0.07, 0, 0, 0.03, WD, MB.WOOD)
	for s: float in [-1.0, 1.0]:
		b.box(0.03, h, 0.034, s * (w * 0.5 + 0.015), 0, 0.016, WD, MB.WOOD)
	b.base = old

# ---------- house kit helpers (used by the homes, shops and the palace) ----------

const LAMPC := Color(0.94, 0.52, 0.18)   # lamplight behind windows
const STONEC := Color(0.76, 0.73, 0.67)
const NOC := Color(-1, 0, 0)

## Roof material by level: attap thatch, then split-timber shingles.
static func _h_rm() -> float:
	return MB.SHINGLE if LV >= 3 else MB.THATCH

## One flat rectangle facing +z in the current frame, anchored at its bottom centre (2 triangles).
static func _h_card(b: MB, w: float, h: float, x: float, y: float, z: float, col: Color, mat := MB.COL, uvs := 1.0, shade := 0.12) -> void:
	var s := b._buf(mat)
	var i0 := s.v.size()
	var nn := (b.base.basis * Vector3(0, 0, 1)).normalized()
	var m2 := Vector2(mat, 0)
	# Window cards use pane-relative coordinates and a seed stable in model space.
	var pane := mat == MB.GLOW and col == LAMPC
	if pane:
		m2.y = 1.0 + float(hash(b.base * Vector3(x, y, z)) & 255) / 256.0
	var size := Vector2.ONE if pane else Vector2(w, h) * uvs
	for p: Vector2 in [Vector2(-0.5, 0), Vector2(0.5, 0), Vector2(0.5, 1), Vector2(-0.5, 1)]:
		s.v.append(b.base * Vector3(x + p.x * w, y + p.y * h, z))
		s.n.append(nn)
		s.c.append(b._shaded(col, 1.0 - shade * (1.0 - p.y)))
		s.uv.append(Vector2(p.x + 0.5, p.y) * size); s.uv2.append(m2)
	b._face(s, i0, i0 + 1, i0 + 2)
	b._face(s, i0, i0 + 2, i0 + 3)

## Flat triangle facing +z in the current frame: gable screens and pediments.
static func _h_tri(b: MB, w: float, h: float, x: float, y: float, z: float, col: Color, mat := MB.COL, uvs := 1.0) -> void:
	var s := b._buf(mat)
	var i0 := s.v.size()
	var nn := (b.base.basis * Vector3(0, 0, 1)).normalized()
	for p: Vector2 in [Vector2(-0.5, 0), Vector2(0.5, 0), Vector2(0, 1)]:
		s.v.append(b.base * Vector3(x + p.x * w, y + p.y * h, z))
		s.n.append(nn); s.c.append(b._shaded(col, 0.88 + 0.12 * p.y))
		s.uv.append(Vector2(p.x * w, p.y * h) * uvs); s.uv2.append(Vector2(mat, 0))
	b._face(s, i0, i0 + 1, i0 + 2)

## A board that hangs down by drop from a line of points: bargeboards and eave fretwork.
static func _h_strip(b: MB, pts: PackedVector3Array, drop: float, n: Vector3, col: Color, mat := MB.WOOD, uvs := 1.0) -> void:
	var s := b._buf(mat)
	var i0 := s.v.size()
	var nn := (b.base.basis * n).normalized()
	var m2 := Vector2(mat, 0)
	var run := 0.0
	for k in pts.size():
		if k > 0:
			run += pts[k].distance_to(pts[k - 1])
		s.v.append(b.base * pts[k]); s.v.append(b.base * (pts[k] - Vector3(0, drop, 0)))
		s.n.append(nn); s.n.append(nn)
		s.c.append(b._shaded(col, 1.0)); s.c.append(b._shaded(col, 0.85))
		s.uv.append(Vector2(run, drop) * uvs); s.uv.append(Vector2(run, 0) * uvs)
		s.uv2.append(m2); s.uv2.append(m2)
	for k in pts.size() - 1:
		var a := i0 + k * 2
		b._face(s, a, a + 1, a + 3)
		b._face(s, a, a + 3, a + 2)

## Gable roof with the full Malay dress: sagging slopes, ridge cap, bargeboards, eave fretwork, gable screen, finials.
## Settings in o: curve, flare, thick, mat, crest (number of ridge crests), trim / tmat (bargeboards), cap / cmat (ridge), gable (end wall colour),
## vent (carved screen), lit (lamplit opening in it), fret (eave fretwork), fin (finials), inset (depth of the gable end).
static func _h_roof(b: MB, w: float, h: float, d: float, x: float, y: float, z: float, col: Color, axis_z := false, lift := 0.1, o := {}) -> void:
	var curve: float = o.get("curve", 0.32)
	var flare: float = o.get("flare", 0.04)
	var thick: float = o.get("thick", 0.055)
	var mat: float = o.get("mat", _h_rm())
	var trim: Color = o.get("trim", WL if LV < 3 else Color(0.62, 0.4, 0.22))
	var tmat: float = o.get("tmat", MB.WOOD)
	var old := _h_in(b, x, y, z, PI * 0.5 if axis_z else 0.0)
	var hw := w * 0.5
	var hd := d * 0.5
	b.roof(w, h, d, 0, 0, 0, col, false, curve, lift, flare, thick, mat, true, o.get("gable", Color(0.5, 0.36, 0.23)), o.get("inset", 0.12))
	# ridge cap
	var pts := PackedVector3Array()
	for k in 7:
		var u := k / 6.0
		pts.append(Vector3(-hw + w * u, h + lift * pow(absf(u * 2.0 - 1.0), 2.2) + 0.012, 0))
	b.tube(pts, o.get("capr", 0.036), o.get("cap", col.darkened(0.28)), o.get("cmat", MB.WOOD if mat != MB.THATCH else MB.THATCH), 5, -1.0, 0.2)   # (closed at both ends: they show under the finials)
	# bargeboards
	for sx: float in [-1.0, 1.0]:
		pts = PackedVector3Array()
		for k in 9:
			var v := 1.0 - absf(k / 4.0 - 1.0)
			pts.append(Vector3(sx * (hw + 0.008), h * pow(v, 1.0 + curve) + lift * v + flare * (1.0 - v) + 0.012, (hd + 0.006) * (1.0 - k / 4.0)))
		_h_strip(b, pts, thick + 0.035, Vector3(sx, 0, 0), trim, tmat, 1.4)
		if o.get("fin", true):
			_finial(b, sx * (hw - 0.01), h + lift + 0.02, 0, false, o.get("fcol", WD))
	# little gilded crests standing along the ridge
	for k in int(o.get("crest", 0)):
		var u := (k + 1.0) / (float(o["crest"]) + 1.0)
		b.cyl(0.0, 0.022, 0.09, -hw + w * u, h + lift * pow(absf(u * 2.0 - 1.0), 2.2) + 0.03, 0, ROYAL, MB.GOLD, 4)
	# close the gable wall up to the far slope, so that no daylight shows under the overhang
	var vis := -1.0 if axis_z else 1.0
	var gx: float = vis * (hw - float(o.get("inset", 0.12)) + 0.004)
	var gc := (o.get("gable", Color(0.5, 0.36, 0.23)) as Color).darkened(0.2)
	var g0 := b.solid.v.size()
	var gn := (b.base.basis * Vector3(vis, 0, 0)).normalized()
	for k in 6:
		var a := (k - 1) / 4.0
		var p := Vector3(gx, -thick, 0) if k == 0 else Vector3(gx, h * pow(a, 1.0 + curve) + lift * a * 0.8 + flare * (1.0 - a) - thick * 0.6, -hd * (1.0 - a) * 0.97)
		b.solid.v.append(b.base * p); b.solid.n.append(gn); b.solid.c.append(b._shaded(gc, 1.0))
		b.solid.uv.append(Vector2(p.z, p.y)); b.solid.uv2.append(Vector2(MB.WOOD, 0))
	for k in 4:
		b._face(b.solid, g0, g0 + 1 + k, g0 + 2 + k)
	if o.get("fret", LV >= 2):
		pts = PackedVector3Array()
		for k in 7:
			var u := k / 6.0
			pts.append(Vector3((-hw + w * u) * 0.985, flare * pow(absf(u * 2.0 - 1.0), 2.2) - thick + 0.006, hd - 0.025))
		_h_strip(b, pts, 0.055, Vector3(0, 0, 1), trim, MB.CARVE, 1.9)
	if o.get("vent", true):
		# carved gable screen (tebar layar) on the end that faces the camera
		var side := -1.0 if axis_z else 1.0
		var ins: float = o.get("inset", 0.12)
		var o2 := _h_in(b, side * (hw - ins + 0.012), 0, 0, side * PI * 0.5)
		var vw := d * 0.42
		_h_tri(b, vw, h * 0.4, 0, h * 0.16, 0, o.get("screen", WL), MB.CARVE, 1.0)
		b.box(d * 0.62, 0.025, 0.03, 0, h * 0.13, 0.0, trim, MB.WOOD)
		if o.get("lit", false):
			# small lamplit opening in the middle of the screen
			_h_card(b, d * 0.13, h * 0.16, 0, h * 0.19, 0.008, LAMPC, MB.GLOW, 1.0, 0.0)
			_h_card(b, 0.012, h * 0.16, 0, h * 0.19, 0.014, trim, MB.WOOD)
		b.base = o2
	b.base = old

## Four sloping sides between a lower rectangle (w0 × d0) and an upper one (w1 × d1) that sits h higher.
## Roof skirts, hip roofs (d1 = 0), flared granary walls, plinths. Same curve / flare / thick meaning as MB.roof.
static func _h_loft(b: MB, w0: float, d0: float, w1: float, d1: float, h: float, x: float, y: float, z: float, col: Color, mat := MB.THATCH, curve := 0.0, flare := 0.0, thick := 0.0, dark := 0.32) -> void:
	var s := b._buf(mat)
	var nu := 6 if flare != 0.0 else 1
	var nv := 4 if curve != 0.0 else 1
	var m2 := Vector2(mat, 0)
	for side in 4:
		var out := Vector3(0, 0, 1).rotated(Vector3.UP, side * PI * 0.5)
		var al := Vector3(1, 0, 0).rotated(Vector3.UP, side * PI * 0.5)
		var l0 := (w0 if side % 2 == 0 else d0) * 0.5
		var l1 := (w1 if side % 2 == 0 else d1) * 0.5
		var r0 := (d0 if side % 2 == 0 else w0) * 0.5
		var r1 := (d1 if side % 2 == 0 else w1) * 0.5
		var sl := Vector2(r0 - r1, h).length()
		var at := func(u: float, t: float) -> Vector3:
			var e := pow(absf(u * 2.0 - 1.0), 2.2)
			return Vector3(x, y + h * pow(t, 1.0 + curve) + flare * e * (1.0 - t), z) + al * ((u * 2.0 - 1.0) * lerpf(l0, l1, t)) + out * lerpf(r0, r1, t)
		var i0 := s.v.size()
		for iu in nu + 1:
			for iv in nv + 1:
				var u := float(iu) / nu
				var t := float(iv) / nv
				var p: Vector3 = at.call(u, t)
				var dv: Vector3 = at.call(u, minf(t + 0.05, 1.0)) - at.call(u, maxf(t - 0.05, 0.0))
				var nn := al.cross(dv).normalized()
				if nn.dot(out + Vector3.UP * 0.3) < 0.0:
					nn = -nn
				s.v.append(b.base * p); s.n.append((b.base.basis * nn).normalized())
				s.c.append(b._shaded(col, 1.0 - dark * (1.0 - t)))
				s.uv.append(Vector2((u * 2.0 - 1.0) * lerpf(l0, l1, t), t * sl)); s.uv2.append(m2)
		var row := nv + 1
		for iu in nu:
			for iv in nv:
				var a := i0 + iu * row + iv
				b._face(s, a, a + row + 1, a + 1)
				b._face(s, a, a + row, a + row + 1)
		if thick > 0.0:
			var pts := PackedVector3Array()
			for iu in nu + 1:
				pts.append(at.call(float(iu) / nu, 0.0))
			if mat == MB.THATCH:
				b.fringe(pts, thick, out, col)
			else:
				_h_strip(b, pts, thick, out, col.darkened(0.45), MB.edge_mat(mat))

## Round caps along the three hips of a loft that the camera can see.
static func _h_hips(b: MB, w0: float, d0: float, w1: float, d1: float, h: float, x: float, y: float, z: float, col: Color, mat := MB.WOOD, curve := 0.0, flare := 0.0, r := 0.026) -> void:
	for c: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:
		var pts := PackedVector3Array()
		for k in 5:
			var t := k / 4.0
			pts.append(Vector3(x + c.x * lerpf(w0, w1, t) * 0.5, y + h * pow(t, 1.0 + curve) + flare * (1.0 - t) + 0.008, z + c.y * lerpf(d0, d1, t) * 0.5))
		b.tube(pts, r, col, mat, 4, -1.0, 0.2, true)

## Hip roof (bumbung limas) with sagging slopes, capped hips and an upswept eave; rl = ridge length along x.
static func _h_limas(b: MB, w: float, h: float, d: float, x: float, y: float, z: float, col: Color, rl: float, o := {}) -> void:
	var curve: float = o.get("curve", 0.28)
	var flare: float = o.get("flare", 0.05)
	var mat: float = o.get("mat", _h_rm())
	var cap: Color = o.get("cap", col.darkened(0.28))
	var cmat: float = o.get("cmat", MB.WOOD if mat != MB.THATCH else MB.THATCH)
	_h_loft(b, w, d, rl, 0.0, h, x, y, z, col, mat, curve, flare, o.get("thick", 0.055))
	_h_hips(b, w, d, rl, 0.0, h, x, y, z, cap, cmat, curve, flare, o.get("capr", 0.028))
	if rl > 0.05:
		b.tube(PackedVector3Array([Vector3(x - rl * 0.5 - 0.03, y + h + 0.03, z), Vector3(x, y + h + 0.012, z), Vector3(x + rl * 0.5 + 0.03, y + h + 0.03, z)]), 0.036, cap, cmat, 5)

## Slender gilded spire (tunjuk langit).
static func _h_spire(b: MB, x: float, y: float, z: float, s := 1.0, col := ROYAL, mat := MB.GOLD) -> void:
	b.lathe(PackedVector2Array([Vector2(0.05 * s, 0), Vector2(0.03 * s, 0.03 * s), Vector2(0.06 * s, 0.075 * s), Vector2(0.022 * s, 0.12 * s), Vector2(0.03 * s, 0.15 * s), Vector2(0.0, 0.29 * s)]), x, y, z, col, mat, 6, Vector3.ZERO, 0.1)

## Verandah railing between two points at height y: newels, top and bottom rail, pierced panel.
static func _h_rail(b: MB, x0: float, z0: float, x1: float, z1: float, y: float, h: float, col: Color, panel := NOC, step := 0.36) -> void:
	var v := Vector2(x1 - x0, z1 - z0)
	var ln := v.length()
	var old := _h_in(b, (x0 + x1) * 0.5, y, (z0 + z1) * 0.5, -atan2(v.y, v.x))
	b.box(ln, 0.026, 0.036, 0, h, 0, col, MB.WOOD)
	if panel.r >= 0.0:
		b.box(ln, h * 0.72, 0.014, 0, h * 0.18, 0, panel, MB.CARVE)
	else:
		b.box(ln, 0.02, 0.022, 0, h * 0.2, 0, col, MB.WOOD)
		var nb := maxi(2, int(round(ln / 0.075)))
		for k in nb:
			_h_card(b, 0.02, h * 0.8, -ln * 0.5 + ln * (k + 0.5) / nb, h * 0.2, 0.004, col.darkened(0.1), MB.WOOD)
	var n := maxi(1, int(round(ln / step)))
	for k in n + 1:
		b.box(0.036, h + 0.05, 0.036, -ln * 0.5 + ln * k / n, 0, 0, col.darkened(0.15), MB.WOOD)
	b.base = old

## Timber column with a base block and a bracket capital.
static func _h_col(b: MB, x: float, y: float, z: float, h: float, col: Color, r := 0.026, trim := NOC, tmat := MB.WOOD) -> void:
	var t := col.darkened(0.2) if trim.r < 0.0 else trim
	b.box(r * 3.0, r * 1.4, r * 3.0, x, y, z, t, tmat)
	b.cyl(r, r * 1.1, h, x, y, z, col, MB.WOOD if tmat == MB.GOLD else MB.WOOD, 6)
	b.box(r * 3.2, r * 1.3, r * 3.2, x, y + h - r * 1.3, z, t, tmat)

## Open bays between existing posts. A low woven wall with a timber sill, and split bamboo blinds
## rolled up under the beam. Keep the opening clear at the height of seated hands and faces.
static func _h_blinds(b: MB, x: float, y: float, z: float, w: float, h: float, bays: int, post: Color, mat: Color, side := false) -> void:
	var old := _h_in(b, x, y, z, PI * 0.5 if side else 0.0)
	var sill := minf(0.24, h * 0.3)
	b.box(w, sill, 0.026, 0, 0, 0, mat, MB.WEAVE)
	b.box(w + 0.016, 0.024, 0.046, 0, sill, 0, post, MB.WOOD)
	var span := w / bays
	for k in bays:
		var cx := (k + 0.5) * span - w * 0.5
		var drop := 0.068 + 0.024 * ((k + int(side)) % 3)
		var cy := h - drop
		var reed := mat.lerp(BAMBOO, 0.45).darkened(0.055 * (k % 2))
		b.box(span - 0.066, drop, 0.012, cx, cy, 0, reed, MB.WEAVE)
		var half := span * 0.5 - 0.03
		_w_bar(b, Vector3(cx - half, cy, 0), Vector3(cx + half, cy, 0), 0.031, reed, 8, -1.0, MB.BAMBOO)
		for s: float in [-1.0, 1.0]:
			var tie := cx + s * half * 0.68
			_w_bar(b, Vector3(tie - 0.009, cy, 0), Vector3(tie + 0.009, cy, 0), 0.035, WD, 8, -1.0, MB.ROPE)
			b.box(0.012, drop, 0.022, tie, cy, 0, WD, MB.ROPE)
	b.base = old

## Wall front in the current frame (facing +z, centred): n bays with posts, plank dado, windows, carved frieze.
## door = index of the bay that holds the door (-1 for none).
static func _h_facade(b: MB, ln: float, h: float, n: int, door: int, post: Color, panel: Color, carve: Color, paint: Color, gold := false, hung := false) -> void:
	var bw := ln / n
	var fh := 0.1
	_h_card(b, ln, h * 0.24, 0, 0, 0.005, panel, MB.WOOD)
	_h_card(b, ln, fh, 0, h - fh, 0.007, carve, MB.CARVE, 1.11)
	b.box(ln, 0.022, 0.03, 0, h * 0.24, 0.01, post, MB.WOOD)
	b.box(ln, 0.02, 0.03, 0, h - fh - 0.02, 0.01, ROYAL if gold else post, MB.GOLD if gold else MB.WOOD)
	for i in n + 1:
		b.box(0.042, h, 0.04, -ln * 0.5 + i * bw, 0, 0.012, post, MB.WOOD)
	var wh := h * 0.76 - fh - 0.155
	for i in n:
		var x := -ln * 0.5 + (i + 0.5) * bw
		if i == door:
			_door(b, x, 0, 0.004, minf(0.3, bw * 0.6), h - fh - 0.15, true, paint, not hung)   # (hung: the leaves swing, see StoreDoor)
		else:
			_window(b, x, h * 0.24 + 0.044, 0.004, minf(0.2, bw * 0.4), wh, false, paint)

## Paper lantern hanging from (x,y,z). The little lights along the market strings have shorter
## cords and no tassels. Build the whole lamp into the building, including its fittings.
static func _h_lantern(b: MB, x: float, y: float, z: float, s := 1.0, col := Color(1.0, 0.27, 0.15), short := false) -> void:
	var old := _h_in(b, x, y, z)
	b.base.basis = b.base.basis.scaled(Vector3.ONE * s)
	var start := b.mark()
	var cord := 0.034 if short else 0.055
	b.box(0.007, cord, 0.007, 0, -cord, 0, WD, MB.WOOD)
	var bottom := -cord - 0.11
	if short:
		b.lathe(PackedVector2Array([Vector2.ZERO, Vector2(0.044, 0.014), Vector2(0.059, 0.053), Vector2(0.044, 0.095), Vector2(0, 0.11)]), 0, bottom, 0, col, MB.GLOW, 7, Vector3.ZERO, 0.18, false)
	else:
		b.lathe(PackedVector2Array([Vector2(0.026, 0), Vector2(0.048, 0.014), Vector2(0.06, 0.038), Vector2(0.06, 0.072), Vector2(0.048, 0.096), Vector2(0.026, 0.11)]), 0, bottom, 0, col, MB.GLOW, 10, Vector3.ZERO, 0.18, false)
		b.lathe(PackedVector2Array([Vector2(0.032, 0), Vector2(0.027, 0.012)]), 0, -cord - 0.004, 0, ROYAL, MB.GOLD, 6, Vector3.ZERO, 0.12, false)
		b.lathe(PackedVector2Array([Vector2.ZERO, Vector2(0.027, 0.002), Vector2(0.032, 0.014)]), 0, bottom - 0.01, 0, ROYAL, MB.GOLD, 6, Vector3.ZERO, 0.18, false)
	var fringe := b.mark()
	if not short:
		b.lathe(PackedVector2Array([Vector2.ZERO, Vector2(0.014, 0.002), Vector2(0.006, 0.056)]), 0, bottom - 0.064, 0, Color(0.97, 0.53, 0.12), MB.COL, 4, Vector3.ZERO, 0.22, false)
	# Carry the whole rest arm in the existing UV channels (wind_sway). This stays exact for
	# turned and scaled houses. All but the loose silk end turn about the same knot.
	for i in range(start, b.mark()):
		var arm := b.solid.v[i] - b.base.origin
		b.solid.uv[i] = Vector2(arm.x, arm.z)
		b.solid.uv2[i].y = MB.LANTERN + arm.y
		b.solid.c[i].a = 1.0 - (0.16 * smoothstep(0.18, 0.229, -arm.y / b.base.basis.y.length()) if i >= fringe else 0.0)
	b.base = old

## Royal umbrella (payung) with one or more tiers.
static func _h_payung(b: MB, x: float, z: float, h: float, col := ROYAL, tiers := 1) -> void:
	b.cyl(0.012, 0.015, h, x, 0, z, Color(0.62, 0.2, 0.14), MB.WOOD, 5)
	b.box(0.1, 0.05, 0.1, x, 0, z, STONEC, MB.STONE)
	for k in tiers:
		var s := 1.0 - 0.3 * k
		b.lathe(PackedVector2Array([Vector2(0.215 * s, -0.045), Vector2(0.22 * s, 0.0), Vector2(0.13 * s, 0.065), Vector2(0.0, 0.1)]), x, h - 0.1 - (tiers - 1 - k) * 0.17, z, col, MB.SONGKET, 10, Vector3.ZERO, 0.2)
	b.cyl(0.0, 0.02, 0.08, x, h, z, ROYAL, MB.GOLD, 5)

## Bronze gong in a carved stand, facing +z.
static func _h_gong(b: MB, x: float, z: float, col: Color, ry := 0.0) -> void:
	var old := _h_in(b, x, 0, z, ry)
	for s: float in [-1.0, 1.0]:
		b.box(0.032, 0.46, 0.032, s * 0.17, 0, 0, col, MB.WOOD)
		b.box(0.05, 0.03, 0.2, s * 0.17, 0, 0, col.darkened(0.2), MB.WOOD)
	b.box(0.46, 0.035, 0.035, 0, 0.44, 0, col, MB.WOOD)
	b.lathe(PackedVector2Array([Vector2(0.125, 0), Vector2(0.125, 0.025), Vector2(0.05, 0.03), Vector2(0.03, 0.05)]), 0, 0.27, -0.01, ROYAL.darkened(0.08), MB.GOLD, 12, Vector3(PI * 0.5, 0, 0), 0.05)
	b.base = old

## Verandah floor on short posts, from the wall line outward.
static func _h_deck(b: MB, cx: float, cz: float, w: float, d: float, st: float, post: Color) -> void:
	b.box(w, 0.045, d, cx, st, cz, WL, MB.WOOD)
	b.box(w - 0.02, 0.05, 0.03, cx, st - 0.05, cz + d * 0.5 - 0.03, post, MB.WOOD)
	var n := maxi(2, int(round(w / 0.5)) + 1)
	for k in n:
		var px := cx - w * 0.5 + 0.05 + (w - 0.1) * k / (n - 1)
		b.cyl(0.026, 0.03, st, px, 0, cz + d * 0.5 - 0.06, post, MB.WOOD, 5)
		b.box(0.09, 0.04, 0.09, px, 0, cz + d * 0.5 - 0.06, STONEC, MB.STONE)

## Gabled entrance porch (anjung): deck, four columns, side rails and a small carved gable toward +z.
static func _h_porch(b: MB, cx: float, z0: float, w: float, d: float, st: float, h: float, rh: float, post: Color, roof: Color, trim: Color, gap: float, lvl: int) -> void:
	var fy := st + 0.05
	var hw := w * 0.5 - 0.03
	_h_deck(b, cx, z0 + d * 0.5, w, d, st, post)
	var zf := z0 + d - 0.035
	for s: float in [-1.0, 1.0]:
		_h_col(b, cx + s * hw, fy, zf, h, post, 0.021, trim)
		_h_rail(b, cx + s * hw, zf, cx + s * hw, z0 + 0.03, fy, 0.16, post, trim if lvl >= 2 else NOC, 0.4)
		if hw - gap * 0.5 > 0.08:
			_h_rail(b, cx + s * hw, zf, cx + s * gap * 0.5, zf, fy, 0.16, post, trim if lvl >= 2 else NOC, 0.4)
	b.box(w + 0.02, 0.035, 0.035, cx, fy + h, zf, post, MB.WOOD)
	_h_roof(b, d + 0.42, rh, w + 0.24, cx, fy + h + 0.03, z0 + d * 0.5 - 0.06, roof.darkened(0.05), true, 0.06, {"trim": trim, "screen": trim, "gable": post.lightened(0.15), "inset": 0.08})

## Lean-to roof falling toward +z from a wall at z0: hy is the height at the wall, drop the fall to the eave.
static func _h_lean(b: MB, cx: float, z0: float, w: float, d: float, hy: float, drop: float, col: Color, trim: Color, mat := -1.0) -> void:
	var m := _h_rm() if mat < 0.0 else mat
	var s := b._buf(m)
	var i0 := s.v.size()
	var hw := w * 0.5
	var nn := (b.base.basis * Vector3(0, d, drop)).normalized()
	var sl := Vector2(d, drop).length()
	for p: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, 0), Vector2(-1, 0)]:
		s.v.append(b.base * Vector3(cx + p.x * hw, hy - drop * p.y, z0 + d * p.y)); s.n.append(nn)
		s.c.append(b._shaded(col, 1.0 - 0.28 * p.y)); s.uv.append(Vector2(p.x * hw, (1.0 - p.y) * sl)); s.uv2.append(Vector2(m, 0))
	b._face(s, i0, i0 + 1, i0 + 2)
	b._face(s, i0, i0 + 2, i0 + 3)
	_h_strip(b, PackedVector3Array([Vector3(cx - hw, hy - drop, z0 + d), Vector3(cx + hw, hy - drop, z0 + d)]), 0.05, Vector3(0, 0, 1), col.darkened(0.45), MB.edge_mat(m))
	_h_strip(b, PackedVector3Array([Vector3(cx - hw, hy - drop - 0.045, z0 + d - 0.02), Vector3(cx + hw, hy - drop - 0.045, z0 + d - 0.02)]), 0.05, Vector3(0, 0, 1), trim, MB.CARVE, 2.0)
	for sx: float in [-1.0, 1.0]:
		_h_strip(b, PackedVector3Array([Vector3(cx + sx * (hw + 0.004), hy + 0.01, z0), Vector3(cx + sx * (hw + 0.004), hy - drop + 0.01, z0 + d)]), 0.075, Vector3(sx, 0, 0), trim, MB.WOOD)

# ---------- buildings ----------

const DOOR_W := 0.2
const DOOR_H := 0.34
const STAIR_RUN := 0.33     # how far the three steps of a house reach out from the verandah

## The front door of a family house in its own frame: x, z of the doorway (it looks toward +z), y of the floor,
## pz the edge of the verandah where the stairs begin, and the colour of its leaves. (The numbers are those of _rumah.)
static func rumah_door(lvl: int, variant: int) -> Dictionary:
	var v := variant % 3
	var paint: Color = [Color(0.16, 0.5, 0.5), Color(0.24, 0.4, 0.66), Color(0.3, 0.52, 0.27)][v]
	if lvl == 1:
		paint = Color(0.52, 0.38, 0.24)
	var at: Array = [[1.13, 1.13, 1.55], [1.41, 1.02, 1.42], [1.14, 1.14, 1.5]][v]
	return {"x": at[0], "z": at[1], "pz": at[2], "y": 0.45, "paint": paint}

## One leaf of that door, hinged at the origin and reaching toward +x when shut.
static func _door_leaf(b: MB, lvl: int, variant: int) -> void:
	var paint: Color = rumah_door(lvl, variant)["paint"]
	var w := DOOR_W * 0.5
	b.box(w, DOOR_H * 0.96, 0.016, w * 0.5, 0.0, 0.0, paint, MB.WOOD)
	for y: float in [0.06, 0.2]:
		b.box(w, 0.022, 0.022, w * 0.5, y, 0.0, paint.darkened(0.3), MB.WOOD)
	b.box(0.012, 0.03, 0.03, w - 0.014, 0.15, 0.0, Color(0.78, 0.62, 0.3), MB.GOLD if lvl > 1 else MB.WOOD)

static func _rumah(b: MB, lvl: int, variant: int, rng: RandomNumberGenerator) -> void:
	# Family house. Variants: 0 long roof with a gabled porch (anjung); 1 hip roof (limas) behind a wide verandah;
	# 2 gable front with the verandah under one great roof. Levels: attap hut, painted house with a kitchen, carved belian house.
	var v := variant % 3
	var wall: Color = [Color(0.86, 0.72, 0.47), Color(0.78, 0.62, 0.4), Color(0.88, 0.79, 0.57)][v]
	var paint: Color = [Color(0.16, 0.5, 0.5), Color(0.24, 0.4, 0.66), Color(0.3, 0.52, 0.27)][v]
	var wmat := MB.WEAVE
	if lvl == 1:
		paint = Color(0.52, 0.38, 0.24)
	elif lvl == 3:
		wall = [Color(0.78, 0.46, 0.25), Color(0.72, 0.42, 0.26), Color(0.8, 0.52, 0.28)][v]
		wmat = MB.WOOD
	var roof := _th(1) if v != 2 or lvl > 1 else _th(1).lerp(_th(0), 0.5)
	var trim := Color(0.62, 0.48, 0.32) if lvl == 1 else (Color(0.93, 0.86, 0.68) if lvl == 2 else Color(0.9, 0.68, 0.34))
	var post := WD if lvl == 1 else Color(0.36, 0.23, 0.15)
	var st := 0.4
	var fy := st + 0.05
	var wh := 0.5 + 0.03 * lvl
	var ry := fy + wh + 0.03
	var o := {"ox": 0.36, "oz": 0.4, "trim": trim, "dado": Color(0.5, 0.35, 0.22) if lvl < 3 else Color(0.56, 0.3, 0.17), "screen": trim, "gable": wall.darkened(0.2), "lit": lvl >= 2}
	var cx := 1.13
	var cz := 0.7
	var w := 1.2
	var d := 0.86
	var sx := cx      # x of the stairs
	var pz := 1.55    # front edge of the porch floor
	if v == 0:
		_house(b, cx, cz, w, d, st, wh, 0.6 + 0.04 * lvl, wall, roof, false, 0.12, wmat, o)
		var fz := cz + d * 0.5
		_door(b, cx, fy, fz, DOOR_W, DOOR_H, true, paint, false)
		for s: float in [-1.0, 1.0]:
			_window(b, cx + s * 0.43, fy + 0.17, fz, 0.17, 0.2, false, paint)
		_window(b, cx + w * 0.5, fy + 0.17, cz + 0.17, 0.17, 0.2, true, paint)
		_window(b, cx + w * 0.5, fy + 0.17, cz - 0.22, 0.17, 0.2, true, paint)
		# anjung: gabled porch at the head of the stairs
		_h_porch(b, cx, fz, 0.66, pz - fz, st, 0.5, 0.28 + 0.02 * lvl, post, roof, trim, 0.3, lvl)
	elif v == 1:
		cz = 0.64
		d = 0.76
		o["limas"] = true
		_house(b, cx, cz, w, d, st, wh + 0.06, 0.58 + 0.04 * lvl, wall, roof, false, 0.1, wmat, o)
		var fz := cz + d * 0.5
		sx = cx + 0.28
		pz = 1.42
		_door(b, sx, fy, fz, DOOR_W, DOOR_H, true, paint, false)
		_window(b, cx - 0.02, fy + 0.17, fz, 0.17, 0.2, false, paint)
		_window(b, cx - 0.36, fy + 0.17, fz, 0.17, 0.2, false, paint)
		_window(b, cx + w * 0.5, fy + 0.17, cz + 0.14, 0.17, 0.2, true, paint)
		_window(b, cx + w * 0.5, fy + 0.17, cz - 0.2, 0.17, 0.2, true, paint)
		# serambi: open verandah across the whole front under a lean-to roof
		_h_deck(b, cx, (fz + pz) * 0.5, w + 0.06, pz - fz, st, post)
		for k in 4:
			_h_col(b, cx - w * 0.5 + 0.03 + (w - 0.06) * k / 3.0, fy, pz - 0.04, 0.44, post, 0.02, trim)
		_h_rail(b, cx - w * 0.5 + 0.03, pz - 0.04, sx - 0.17, pz - 0.04, fy, 0.16, post, trim if lvl >= 2 else NOC, 0.4)
		_h_rail(b, cx + w * 0.5 - 0.03, pz - 0.04, cx + w * 0.5 - 0.03, fz, fy, 0.16, post, trim if lvl >= 2 else NOC, 0.4)
		_h_lean(b, cx, fz - 0.02, w + 0.2, pz - fz + 0.14, fy + 0.64, 0.2, roof.darkened(0.06), trim)
	else:
		cx = 1.14
		cz = 0.68
		w = 0.98
		d = 0.92
		sx = cx
		pz = 1.5
		o["ox"] = 0.68
		o["oz"] = 0.44
		o["inset"] = 0.14
		var fz := cz + d * 0.5
		# the roof runs on over the verandah, so shift it forward of the walls
		o["shift"] = 0.24
		_house(b, cx, cz, w, d, st, wh + 0.03, 0.66 + 0.04 * lvl, wall, roof, true, 0.13, wmat, o)
		_door(b, sx, fy, fz, DOOR_W, DOOR_H, true, paint, false)
		for s: float in [-1.0, 1.0]:
			_window(b, cx + s * 0.33, fy + 0.17, fz, 0.15, 0.2, false, paint)
			_window(b, cx + w * 0.5, fy + 0.17, cz + s * 0.21, 0.17, 0.2, true, paint)
		_h_deck(b, cx, (fz + pz) * 0.5, w + 0.04, pz - fz, st, post)
		for s: float in [-1.0, 1.0]:
			_h_col(b, cx + s * (w * 0.5 - 0.02), fy, pz - 0.04, wh + 0.04, post, 0.024, trim)
			_h_col(b, cx + s * 0.18, fy, pz - 0.04, wh + 0.04, post, 0.02, trim)
			_h_rail(b, cx + s * (w * 0.5 - 0.02), pz - 0.04, cx + s * 0.18, pz - 0.04, fy, 0.16, post, trim if lvl >= 2 else NOC, 0.4)
		_h_rail(b, cx + w * 0.5 - 0.02, pz - 0.04, cx + w * 0.5 - 0.02, fz, fy, 0.16, post, trim if lvl >= 2 else NOC, 0.4)
	# masonry Melaka stair; plain timber steps while the family is still poor
	_stairs(b, sx, pz, 0.26, st, 3, lvl >= 2)
	# kitchen annex (rumah dapur) with a raised smoke hole
	var kx := cx - w * 0.5 - 0.27
	if lvl >= 2:
		var kr := _house(b, kx, 0.62, 0.46, 0.64, st - 0.08, 0.38, 0.32, wall.darkened(0.08), roof.darkened(0.08), true, 0.05, wmat, {"ox": 0.26, "oz": 0.24, "trim": trim, "screen": trim, "fin": lvl >= 3, "gable": wall.darkened(0.25)})
		_window(b, kx, st + 0.1, 0.94, 0.15, 0.13, false, paint)
		b.box(0.12, 0.09, 0.2, kx, kr + 0.26, 0.55, wall.darkened(0.45), MB.WOOD)
		b.gable(0.3, 0.09, 0.24, kx, kr + 0.35, 0.55, roof, true, 0.0, _h_rm())
	else:
		Props.firewood(b, kx + 0.12, 0, 0.75, PI * 0.5)
	if lvl >= 3:
		# second roof tier with a glowing clerestory, and gilded spires
		var ty := ry + (0.3 if v != 1 else 0.36)
		var ax := v == 2
		var tz := cz + (0.24 if ax else 0.0)
		var tw := 0.5
		b.box(tw if not ax else 0.3, 0.26, 0.3 if not ax else tw, cx, ty, tz, wall.darkened(0.12), MB.WOOD)
		var old := _h_in(b, cx + (0.15 if ax else 0.0), ty + 0.17, tz + (0.0 if ax else 0.15), PI * 0.5 if ax else 0.0)
		_h_card(b, tw - 0.06, 0.075, 0, 0, 0.006, LAMPC, MB.GLOW)
		for k in 4:
			_h_card(b, 0.02, 0.075, -tw * 0.5 + tw * (k + 0.5) / 4.0, 0, 0.012, trim, MB.WOOD)
		b.base = old
		_h_roof(b, tw + 0.3, 0.3, 0.56, cx, ty + 0.25, tz, roof.lightened(0.05), ax, 0.09, {"trim": trim, "screen": trim, "vent": false, "gable": wall.darkened(0.1)})
		_h_spire(b, cx, ty + 0.56, tz, 0.8)
		_h_lantern(b, sx + 0.13, st + 0.5, pz + 0.02, 0.8)
		# paved forecourt
		b.box(0.42, 0.03, 0.12, sx, 0, 1.94, STONEC, MB.STONE)
	# ---- yard life ----
	if yard_jar:   # (in a kampung that is played, HomeWater stands the jar here and shows what is in it)
		Props.tempayan(b, sx + 0.27, 0, pz + 0.18, Color(0.5, 0.29, 0.18) if lvl < 3 else Color(0.18, 0.38, 0.5))
	var used := false
	for k in 3:
		b.cyl(0.055, 0.06, 0.018, sx + [0.02, -0.12, -0.3][k], 0, [1.94, 1.8, 1.9][k], STONEC, MB.STONE, 6)
	if lvl >= 2:
		Props.basket(b, cx - 0.1, 0, cz + 0.2, Color(0.85, 0.78, 0.5))
	Props.clothesline(b, 0.12, 1.12, 0.62, 1.42, v)
	if v == 0:
		Props.serkap(b, 1.76, 0, 1.36)
	elif v == 1:
		Props.lesung(b, 1.8, 0, 1.55)
		used = true
	else:
		Props.drying_rack(b, 1.78, 1.2, PI * 0.5)
	if lvl >= 2 and not used:
		Props.firewood(b, 1.84, 0, 0.6, PI * 0.5)
	if lvl >= 2:
		Props.jar(b, sx - 0.24, 0, pz + 0.12, Color(0.72, 0.4, 0.26))
		Props.pelita(b, 1.88, 1.86, 0.55)
	b.at(0.26, 0, 1.72, rng.randf() * 6.0, 0.72)
	Props.banana(b, rng)
	if yard_jar or v == 1:
		b.at(1.5 if v != 1 else 0.75, 0, 1.78, 0, 0.62)
	else:   # (the bush stood where the jar is poured into and looked at: it stands beyond it)
		b.at(1.86, 0, 1.6, 0, 0.62)
	var blossom: Color = [Color(0.88, 0.25, 0.2), Color(1.0, 0.73, 0.17), Color(0.94, 0.42, 0.61)][v]
	Props.bush(b, rng, blossom)
	b.reset()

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
		_w_skin(b, rows, [earth.darkened(0.1), earth.lightened(0.14), earth.darkened(0.28)], MB.EARTH, under, under, false, false)
	# still brown water over the mud (UV2.y = 1: drawn as field water, not as a pond)
	b.quad(2.72, 2.72, 1.5, Later.of("paddy").WATER_Y, 1.5, Color(0.44, 0.36, 0.2), MB.PADDY)
	for k in 4:
		b.solid.uv2[b.solid.uv2.size() - 1 - k] = Vector2(MB.PADDY, 1.0)
	_sawah_plots(b, earth)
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
		b.box(0.46, 0.018, 0.018, hx, 0.56, hz + s * 0.23, BAMBOO, MB.BAMBOO)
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
	if LV == 1:
		# bamboo spout feeding the field from the back bund
		_w_bar(b, Vector3(0.0, 0.2, 0.75), Vector3(0.36, 0.13, 0.75), 0.026, BAMBOO, 6, -1.0, MB.BAMBOO, true)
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
	b.torus(0.06, 0.012, 1.5, 0.5, 2.92, W_IRON, MB.IRON, 8, 3, Vector3(PI * 0.5, 0, 0))
	b.quad(0.36, 0.12, 1.5, 0.095, 2.95, Color(0.22, 0.37, 0.39), MB.PADDY)
	# (the plough buffalo and the egret on its back are alive: see Kerbau)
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
		b.box(0.21, 0.2, 0.21, p.x, 0, p.y, W_STONE.darkened(0.08), MB.DRESSED)
		b.box(0.25, 0.03, 0.25, p.x, 0.2, p.y, W_STONE, MB.DRESSED)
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
	b.box(0.08, 0.012, 0.66, 2.72, 0.89, wz + 0.2, Color(0.2, 0.35, 0.37), MB.PADDY, Vector3(0.1, 0, 0))
	_w_bar(b, Vector3(2.72, 0, wz + 0.45), Vector3(2.72, 0.82, wz + 0.45), 0.02, WD)
	b.tube(PackedVector3Array([Vector3(2.72, 0.872, wz + 0.53), Vector3(2.715, 0.85, wz + 0.585), Vector3(2.7, 0.74, wz + 0.635), Vector3(2.68, 0.45, wz + 0.665), Vector3(2.67, 0.05, wz + 0.675)]), 0.019, Color(0.62, 0.78, 0.82), MB.PADDY, 5)   # it bends over the lip and falls
	# little shrine to the rice spirit Semangat Padi
	b.box(0.16, 0.34, 0.16, 0.1, 0.23, 2.9, RED.darkened(0.05), MB.WOOD)
	b.box(0.09, 0.13, 0.02, 0.1, 0.33, 2.985, GLOWC, MB.GLOW, Vector3.ZERO, 0.0)
	b.box(0.02, 0.13, 0.09, 0.185, 0.33, 2.9, GLOWC, MB.GLOW, Vector3.ZERO, 0.0)
	_w_pyr(b, 0.34, 0.18, 0.34, 0.1, 0.57, 2.9, _th(1), MB.SHINGLE, 0.0, 0.4, 0.05, 0.02)
	_w_bud(b, 0.1, 0.74, 2.9, 0.8)
	_w_bud(b, hx, 1.17, hz)
	Props.banner(b, 0.1, 0.1, 1.05, ROYAL)
	Props.banner(b, 2.9, 2.9, 1.05, RED)

## The bunds between the four plots of a field, the grass path across it and the buffalo's wallow (see Paddy).
static func _sawah_plots(b: MB, earth: Color) -> void:
	var top := earth.lightened(0.2)   # trodden bare
	var paddy = Later.of("paddy")   # the game's numbers for a plot
	var z0: float = paddy.LANE_Z - paddy.LANE_W * 0.5
	var z1: float = paddy.LANE_Z + paddy.LANE_W * 0.5
	# the path, with a gap at its far end where the water runs from the back plots to the front
	b.box(2.36, 0.06, paddy.LANE_W, 1.38, 0.0, paddy.LANE_Z, earth.darkened(0.12), MB.EARTH)
	b.box(2.3, 0.014, paddy.LANE_W - 0.07, 1.38, 0.06, paddy.LANE_Z, top, MB.EARTH)
	b.box(0.12, 0.06, paddy.LANE_W, 2.73, 0.0, paddy.LANE_Z, earth.darkened(0.12), MB.EARTH)
	b.box(0.1, 0.014, paddy.LANE_W - 0.07, 2.73, 0.06, paddy.LANE_Z, top, MB.EARTH)
	# the bunds between the plots, each with its own gap
	var w: float = paddy.BUND_W
	for e: Array in [[paddy.BACK_X, paddy.IN - 0.02, 0.52], [paddy.BACK_X, 0.64, z0], [paddy.FRONT_X, z1, 2.42], [paddy.FRONT_X, 2.54, 3.0 - paddy.IN + 0.02]]:
		var len := float(e[2]) - float(e[1])
		var mid := (float(e[1]) + float(e[2])) * 0.5
		b.box(w, 0.055, len, e[0], 0.0, mid, earth.darkened(0.12), MB.EARTH)
		b.box(w - 0.06, 0.02, len - 0.02, e[0], 0.055, mid, top, MB.EARTH)
		for k in int(len / 0.2):
			_w_blades(b, float(e[0]) + 0.05 * (_w_h(k, 73) - 0.5), 0.07, float(e[1]) + 0.1 + k * 0.2, 3, 0.07 + 0.04 * _w_h(k, 74), k + 300, W_GRASS if k % 2 else Color(0.62, 0.7, 0.3))
	# the wallow: churned mud, darker and deeper than the plot
	b.cyl(0.27, 0.3, 0.004, paddy.WALLOW.x, paddy.WATER_Y + 0.002, paddy.WALLOW.y, Color(0.36, 0.27, 0.19), MB.PADDY, 11)
	for k in 5:
		var a := TAU * k / 5.0 + 0.4
		b.sph(0.05, paddy.WALLOW.x + cos(a) * 0.27, paddy.WATER_Y - 0.01, paddy.WALLOW.y + sin(a) * 0.2, earth.darkened(0.2), MB.EARTH, Vector3(1.3, 0.5, 1.0), 5, 3)

## The wooden plough the field's buffalo draws (its own origin; see Kerbau).
static func _plough(b: MB) -> void:
	b.tube(PackedVector3Array([Vector3(0, 0.3, 0.12), Vector3(0, 0.2, -0.35), Vector3(0, 0.1, -0.52), Vector3(0, 0.32, -0.7)]), 0.018, WM, MB.WOOD, 4)
	_w_bar(b, Vector3(0, 0.14, -0.5), Vector3(0, 0.0, -0.42), 0.03, W_IRON, 4, 0.01, MB.IRON)
	_w_bar(b, Vector3(-0.17, 0.41, 0.14), Vector3(0.17, 0.41, 0.14), 0.022, WD)

static func _rice(b: MB) -> void:
	# one clump: arching blades and nodding seed heads (tinted green to gold per instance)
	var buf := b.leaf
	var m2 := Vector2(MB.LEAF + 1.0, 0)   # (+1: the leaf shader leaves its colour alone, whatever the time of year: it tells the rice's growth)
	for i in 14:
		var a := TAU * i / 14.0 + 0.3 * (i % 2)
		var dir := Vector3(sin(a), 0, cos(a))
		var side := Vector3(cos(a), 0, -sin(a))
		var ear := i % 2 == 0
		var top := 0.34 if ear else 0.27
		var w := 0.013
		var pts := [dir * 0.015 - side * w, dir * 0.015 + side * w, dir * 0.075 + side * w * 1.2 + Vector3(0, top * 0.72, 0), dir * 0.075 - side * w * 1.2 + Vector3(0, top * 0.72, 0)]
		var cols := [0.62, 0.62, 0.88, 0.88]
		var tip := dir * (0.17 if ear else 0.2) + Vector3(0, top * (0.78 if ear else 0.88), 0)
		if ear:   # the seed head hangs over in a fat drop
			pts.append_array([dir * 0.13 + side * 0.026 + Vector3(0, top, 0), dir * 0.13 - side * 0.026 + Vector3(0, top, 0), tip])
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
	b.cyl(0.85, 0.9, 0.012, 0.95, 0, 1.25, Color(0.62, 0.5, 0.34), MB.EARTH, 11)
	b.cyl(0.36, 0.42, 0.016, 0.62, 0, 1.5, Color(0.88, 0.73, 0.48), MB.EARTH, 9)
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
	_w_disc(b, Vector3(1.68, 0.204, 1.42), Vector3.UP, 0.1, WL.lightened(0.14), MB.WOOD, 9)
	_w_disc(b, Vector3(1.68, 0.208, 1.42), Vector3.UP, 0.05, WL.darkened(0.06), MB.WOOD, 7)
	_w_bar(b, Vector3(1.66, 0.24, 1.42), Vector3(1.88, 0.5, 1.36), 0.014, WM)
	b.extrude(PackedVector2Array([Vector2(-0.03, 0.0), Vector2(0.035, 0.035), Vector2(0.07, -0.01), Vector2(0.0, -0.1)]), 0.026, 1.66, 0.27, 1.42, W_STEEL, MB.GOLD)
	for k in 5:
		_w_log(b, Vector3(1.78 + 0.05 * (k % 2), 0.04 + 0.06 * (k / 3), 1.6 + 0.075 * (k % 3)), Vector3(1.94, 0.04 + 0.06 * (k / 3), 1.62 + 0.075 * (k % 3)), 0.035, W_BARK.lightened(0.12), WL.lightened(0.1))
	for k in 14:
		var a := _w_h(k, 61) * TAU
		var r := 0.12 + 0.55 * _w_h(k, 62)
		b.box(0.05, 0.012, 0.025, 0.95 + cos(a) * r, 0.014, 1.45 + sin(a) * r * 0.8, WL.lightened(0.22), MB.WOOD, Vector3(0, a * 3.0, 0))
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
			_w_bar(b, Vector3(x, 0.99, 0.08), Vector3(x, 0.68, 1.12), 0.018, BAMBOO, 4, -1.0, MB.BAMBOO)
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
		_w_skin(b, [low, rows[0]], [_th(0).darkened(0.5)], MB.THATCH, Vector3(0.67, 0.7, 0), Vector3(0.67, 0.7, 0))
		b.extrude(PackedVector2Array([Vector2(-1.2, 0.0), Vector2(-1.2, -0.05), Vector2(-0.04, 0.29), Vector2(-0.04, 0.345)]), 0.02, 1.36, 0.7, 0, _th(0).darkened(0.45), MB.WOOD, Vector3(0, PI * 0.5, 0))
		_w_bar(b, Vector3(-0.04, 1.06, 0.05), Vector3(1.38, 1.06, 0.05), 0.024, WD, 5, -1.0, MB.WOOD, true)
	if LV < 3:
		_w_lantern(b, 1.3, 0.7, 1.25, 0.05, Color(1.0, 0.7, 0.3))
	if LV >= 2:
		# tool wall and an ox cart loaded with logs
		if LV == 2:
			b.box(1.16, 0.62, 0.03, 0.67, 0.1, 0.14, WM, MB.WOOD)
		for k in 3:
			_w_bar(b, Vector3(0.35 + k * 0.22, 0.4, 0.18), Vector3(0.35 + k * 0.22, 0.62, 0.18), 0.012, WL)
			b.box(0.09, 0.06, 0.015, 0.38 + k * 0.22, 0.6, 0.18, W_STEEL, MB.GOLD)
		_w_cart(b, 0.42, 1.98 - 0.16, 0.0, 0.8)
		for k in 3:
			_w_log(b, Vector3(0.12, 0.215 + (0.075 if k == 2 else 0.0), 1.77 + (k * 0.085 if k < 2 else 0.042)), Vector3(0.76, 0.215 + (0.075 if k == 2 else 0.0), 1.77 + (k * 0.085 if k < 2 else 0.042)), 0.042)
		Props.pelita(b, 1.9, 1.9, 0.6)
	if LV >= 3:
		# the sawmill: a tall open hall on braced ironwood posts over the saw pit
		for x: float in [0.1, 0.67, 1.24]:
			for z: float in [0.12, 1.14]:
				b.box(0.075, 0.05, 0.075, x, 0, z, W_STONE, MB.DRESSED)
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
		_w_bar(b, Vector3(1.74, 1.32, 0.98), Vector3(1.74, 0.86, 0.98), 0.007, W_ROPE, 3, -1.0, MB.ROPE)
		_w_log(b, Vector3(1.74, 0.8, 0.62), Vector3(1.74, 0.8, 1.32), 0.06)
		Props.banner(b, 1.93, 0.12, 1.2, Color(0.3, 0.55, 0.34))

## boats: a boat landing. The water lies toward +z. People walk straight across it to the boats, so the ground is kept free
## down the middle of each tile: an open waiting shed over the way on the left, the goods and the sign at the right edge, and
## a broad plank pier out over the water with the sampans made fast along its sides.
static func _pangkalan(b: MB) -> void:
	var plank := Color(0.62, 0.48, 0.32)
	# the waiting shed: four posts, an attap roof, a bench along the two outer sides
	for x: float in [0.09, 0.93]:
		for z: float in [0.09, 0.93]:
			_h_col(b, x, 0, z, 0.66, WD.lightened(0.08), 0.026, WL)
	for x: float in [0.09, 0.93]:
		_w_bar(b, Vector3(x, 0.64, 0.05), Vector3(x, 0.64, 0.97), 0.02, WM)
	for z: float in [0.09, 0.93]:
		_w_bar(b, Vector3(0.05, 0.66, z), Vector3(0.97, 0.66, z), 0.02, WM)
	_h_limas(b, 1.14, 0.34, 1.14, 0.51, 0.68, 0.51, _th(0), 0.3, {"flare": 0.05})
	b.box(0.13, 0.025, 0.7, 0.17, 0.15, 0.51, WL, MB.WOOD)
	for z: float in [0.22, 0.8]:
		b.box(0.1, 0.15, 0.035, 0.17, 0, z, WM, MB.WOOD)
	b.box(0.5, 0.025, 0.13, 0.52, 0.15, 0.16, WL, MB.WOOD)
	for x: float in [0.32, 0.72]:
		b.box(0.035, 0.15, 0.1, x, 0, 0.16, WM, MB.WOOD)
	_w_lantern(b, 0.51, 0.6, 0.93, 0.04, Color(1.0, 0.7, 0.3))
	# what waits to be taken across: crates, sacks, a cask and a bundle of cane at the right edge
	Props.crate(b, 1.82, 0, 0.2, 0.22)
	Props.crate(b, 1.84, 0.22, 0.22, 0.17, Color(0.56, 0.44, 0.3))
	Props.crate(b, 1.83, 0, 0.47, 0.19, Color(0.66, 0.5, 0.31))
	Props.sack(b, 1.82, 0, 0.72)
	Props.sack(b, 1.86, 0, 0.93, Color(0.72, 0.66, 0.5))
	Props.sack(b, 1.83, 0.14, 0.82, Color(0.8, 0.73, 0.56))
	Props.barrel(b, 1.84, 0, 1.16)
	for k in 4:
		_w_bar(b, Vector3(1.56 + 0.035 * k, 0.02 + 0.02 * (k % 2), 0.1), Vector3(1.6 + 0.03 * k, 0.03 + 0.02 * (k % 2), 0.72), 0.012, BAMBOO, 4, -1.0, MB.BAMBOO)
	# the sign of the landing: a painted board with a little boat on it, on two posts, and a pennant on a tall cane
	for x: float in [1.12, 1.52]:
		_w_bar(b, Vector3(x, 0, 0.07), Vector3(x, 0.62, 0.07), 0.016, WD, 5)
	b.box(0.5, 0.17, 0.022, 1.32, 0.42, 0.07, Color(0.2, 0.46, 0.5), MB.WOOD)
	b.box(0.54, 0.02, 0.03, 1.32, 0.59, 0.07, WL, MB.WOOD)
	_w_poly(b, PackedVector3Array([Vector3(1.16, 0.515, 0.084), Vector3(1.24, 0.46, 0.084), Vector3(1.4, 0.46, 0.084), Vector3(1.48, 0.515, 0.084)]), Color(0.95, 0.85, 0.5), MB.LEAF, Vector3(0, 0, 1))
	_w_bar(b, Vector3(1.32, 0.515, 0.084), Vector3(1.32, 0.57, 0.084), 0.005, Color(0.95, 0.85, 0.5), 3, -1.0, MB.COL)
	_w_bar(b, Vector3(1.93, 0, 1.36), Vector3(1.95, 1.22, 1.36), 0.014, BAMBOO, 5, 0.008, MB.BAMBOO)
	_w_poly(b, PackedVector3Array([Vector3(1.95, 1.2, 1.36), Vector3(1.95, 1.04, 1.36), Vector3(1.95, 1.1, 1.7)]), RED, MB.LEAF, Vector3(1, 0, 0))
	_w_poly(b, PackedVector3Array([Vector3(1.95, 1.02, 1.36), Vector3(1.95, 0.9, 1.36), Vector3(1.95, 0.95, 1.6)]), Color(0.95, 0.8, 0.25), MB.LEAF, Vector3(1, 0, 0))
	# trodden sand down to the water, then the pier: boards on kelong piles, a step up from the bank
	b.box(1.5, 0.05, 0.14, 1.0, 0.0, 1.26, plank.darkened(0.12), MB.WOOD, Vector3(0.0, 0.0, 0.0))
	_w_planks(b, 0.14, 1.86, 1.33, 2.93, 0.12, 13, true, plank, 0.035, 0.05)
	for s: float in [0.2, 1.0, 1.8]:
		b.box(0.05, 0.05, 1.56, s, 0.036, 2.13, WD, MB.WOOD)
	for k in 5:
		var z := 1.4 + k * 0.375
		for x: float in [0.11, 1.89]:
			_w_pile(b, x, z, -0.6, 0.12 + ([0.34, 0.1, 0.4, 0.12, 0.46][k] if x < 1.0 else [0.12, 0.38, 0.1, 0.42, 0.44][k]), 0.034, k % 2 == (0 if x < 1.0 else 1))
	_w_pile(b, 1.0, 2.94, -0.6, 0.1, 0.03)
	for x: float in [0.11, 1.89]:   # a rail along each side, as far as where the boats lie
		_w_bar(b, Vector3(x, 0.4, 1.4), Vector3(x, 0.4, 2.15), 0.014, WL, 4)
	# lamps at the head, a coil of rope, a spare pole and paddles
	_w_lantern(b, 0.11, 0.62, 2.9, 0.042, Color(1.0, 0.7, 0.3))
	_w_lantern(b, 1.89, 0.6, 2.9, 0.042, Color(1.0, 0.7, 0.3))
	_w_coil(b, 0.3, 0.125, 2.78, 0.07)
	_w_bar(b, Vector3(1.78, 0.13, 1.5), Vector3(1.74, 0.14, 2.6), 0.011, BAMBOO, 4, 0.007, MB.BAMBOO)
	_w_oar(b, Vector3(0.22, 0.13, 1.5), Vector3(0.14, 0.48, 1.42))
	# the sampans, made fast along both sides
	b.at(-0.22, -0.1, 2.5, 0.06)
	_w_boat(b, Color(0.5, 0.34, 0.22), Color(0.86, 0.72, 0.3), 0.95, 0.32)
	b.reset()
	_w_rope(b, Vector3(0.11, 0.4, 2.52), Vector3(-0.2, 0.06, 2.9), 0.05)   # (on the other side lies the boatman's boat: BoatTrips)
	for k in 5:
		_w_blades(b, [0.06, 1.95, 0.08, 1.4, 1.02][k], 0, [1.15, 1.2, 0.5, 1.12, 1.12][k], 5, 0.14, k + 140)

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
		_w_bar(b, Vector3(0.24, y, 1.0), Vector3(0.24, y, 1.94), 0.01, BAMBOO, 4, -1.0, MB.BAMBOO)
		for k in 6:
			_w_fish(b, 0.255, y, 1.13 + k * 0.135 + (0.05 if y < 0.5 else 0.0), 0.15 + 0.03 * _w_h(k, 3), [Color(0.8, 0.76, 0.66), Color(0.84, 0.69, 0.47), Color(0.72, 0.68, 0.6), Color(0.78, 0.6, 0.4)][(k + (1 if y < 0.5 else 0)) % 4], false, 0.75)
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
	# rods propped at the end of the jetty, each on a short stake
	for s: float in [0.0, 1.0]:
		_w_bar(b, Vector3(1.32 - s * 0.64, 0.24, 2.8), Vector3(1.55 - s * 1.05, 0.66, 3.2), 0.007, BAMBOO, 4, 0.003, MB.BAMBOO)
		_w_bar(b, Vector3(1.4 - s * 0.77, 0.1, 2.93), Vector3(1.4 - s * 0.77, 0.38, 2.93), 0.012, WD, 4, 0.01)
		_w_bar(b, Vector3(1.55 - s * 1.05, 0.66, 3.2), Vector3(1.58 - s * 1.1, -0.06, 3.26), 0.003, LIME, 3, -1.0, MB.COL)
	if LV < 3:
		Props.pelita(b, 0.7, 1.46, 0.62)   # stand: by the walkway, clear of whoever casts the net at the end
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
	_w_tray(b, 0.36, 0.25, 2.42 if LV < 3 else 2.5, 0.13, Color(0.86, 0.62, 0.45))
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
	# --- level 3: a roofed walkway, painted piles, a sailing perahu and bunting
	# stand: the roof keeps to the shore half, so that the people fishing at the head of the pier can be seen
	for x: float in [0.7, 1.3]:
		for z: float in [1.26, 1.8]:
			b.box(0.045, 0.66, 0.045, x, 0.23, z, RED.darkened(0.1), MB.WOOD)
			b.box(0.055, 0.03, 0.055, x, 0.78, z, ROYAL, MB.GOLD)
	b.box(0.7, 0.05, 0.04, 1.0, 0.86, 1.8, WM, MB.CARVE)
	b.box(0.04, 0.05, 0.6, 1.3, 0.86, 1.53, WM, MB.CARVE)
	_w_pyr(b, 0.96, 0.32, 0.84, 1.0, 0.9, 1.53, _th(1), MB.SHINGLE, 0.0, 0.4, 0.09)
	_w_bud(b, 1.0, 1.21, 1.53, 1.1)
	_w_lantern(b, 1.42, 0.86, 1.9, 0.05)
	_w_lantern(b, 0.58, 0.86, 1.9, 0.05)
	# furled sail and mast on the big perahu
	b.at(1.72, -0.1, 2.42, 0.12)
	_w_bar(b, Vector3(0, 0.05, 0.12), Vector3(0, 1.05, 0.08), 0.018, WD, 5, 0.012)
	b.sway = 0.15
	_w_poly(b, PackedVector3Array([Vector3(0.02, 1.0, 0.08), Vector3(0.05, 0.62, -0.1), Vector3(0.03, 0.22, -0.42), Vector3(0.02, 0.24, 0.1)]), Color(0.95, 0.86, 0.66), MB.LEAF, Vector3(1, 0, 0))
	_w_poly(b, PackedVector3Array([Vector3(0.02, 0.62, 0.3), Vector3(0.05, 0.42, 0.24), Vector3(0.02, 0.2, 0.5)]), RED, MB.LEAF, Vector3(1, 0, 0))
	b.sway = 0.0
	_w_pennant(b, 0, 1.12, 0.08, Vector3(0, 0, -1), 0.24, 0.09, RED)
	b.reset()
	_w_bunting(b, Vector3(0.24, 0.62, 1.94), Vector3(0.7, 0.86, 1.8), 4, [RED, ROYAL, TEAL], 0.08, 0.05)
	Props.crate(b, 0.25, 0.235, 2.27, 0.14)
	_w_ming(b, 0.25, 0.375, 2.27, 0.6)
	Props.banner(b, 0.12, 0.2, 1.25, TEAL)

static func _pemburu(b: MB) -> void:
	_house(b, 0.78, 0.72, 1.05, 0.85, 0.12, 0.46, 0.55, Color(0.46, 0.36, 0.26), Color(0.44, 0.4, 0.3).lerp(_th(1), 0.0 if LV == 1 else 0.7), false, 0.1, MB.WOOD)
	_door(b, 0.78, 0.17, 1.145, 0.2, 0.34)
	_window(b, 1.305, 0.3, 0.7, 0.18, 0.18, true)
	# bare earth yard, log step and fern clumps from the jungle's edge
	b.cyl(0.62, 0.68, 0.01, 1.2, 0, 1.5, Color(0.5, 0.4, 0.28), MB.EARTH, 11)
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
			_w_bar(b, Vector3(0.43, 0, 1.52), Vector3(0.43, 0.84, 1.36), 0.013, BAMBOO, 5, -1.0, MB.BAMBOO)   # blowpipe (sumpit)
			_w_bar(b, Vector3(0.43, 0.1, 1.51), Vector3(0.43, 0.16, 1.5), 0.02, RED, 5, -1.0, MB.COL)
		else:
			_w_spear(b, Vector3(p1.x, 0, 1.52), p1)
	# campfire with a pot, log seat and drying meat
	_w_fire(b, 1.32, 1.58, 0.95)
	for k in 3:
		var a := TAU * k / 3.0 + 0.9
		_w_bar(b, Vector3(1.32 + cos(a) * 0.2, 0, 1.58 + sin(a) * 0.2), Vector3(1.32, 0.52, 1.58), 0.012, WD)
	_w_bar(b, Vector3(1.32, 0.5, 1.58), Vector3(1.32, 0.33, 1.58), 0.004, W_IRON, 3, -1.0, MB.COL)
	b.lathe(PackedVector2Array([Vector2(0.03, 0), Vector2(0.075, 0.035), Vector2(0.07, 0.09), Vector2(0.08, 0.1)]), 1.32, 0.23, 1.58, W_IRON.darkened(0.3), MB.IRON, 8)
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
		b.extrude(PackedVector2Array([Vector2(-0.025, 0), Vector2(0.025, 0), Vector2(0.038, -0.1), Vector2(0, -0.15), Vector2(-0.038, -0.1)]), 0.025, 1.56 + k * 0.08, 0.41, 1.9, Color(0.68, 0.24, 0.16).darkened(0.12 * (k % 2)), MB.LEATHER)
	b.box(0.36, 0.05, 0.07, 1.72, 0.015, 1.92, Color(1.0, 0.42, 0.12), MB.FIRE)
	for k in 4:
		b.flame(1.6 + 0.08 * k, 0.055, 1.925, 0.035, 0.07 + 0.02 * (k % 2), 1, 0, 0.4 if k == 1 else 0.0)
	b.smoke(1.7, 0.06, 1.92, Smoke.HEARTH, 0.4, 0.9)
	b.at(0.24, 0, 1.78, 0.25)
	for s: float in [-1.0, 1.0]:
		_w_bar(b, Vector3(s * 0.12, 0, 0.03), Vector3(s * 0.04, 0.5, -0.03), 0.015, WD)
	b.cyl(0.165, 0.165, 0.06, 0, 0.28, -0.02, W_STRAW, MB.THATCH, 12, Vector3(PI * 0.5 - 0.12, 0, 0))
	for k in 3:
		_w_disc(b, Vector3(0, 0.285 + k * 0.0006, 0.046 + k * 0.004), Vector3(0, 0.12, 1).normalized(), 0.13 - k * 0.045, [LIME, Color(0.2, 0.4, 0.6), RED][k], MB.COL, 10)
	for k in 2:
		_w_bar(b, Vector3(0.02 - k * 0.07, 0.31 - k * 0.06, 0.05), Vector3(0.05 - k * 0.07, 0.35 - k * 0.06, 0.26), 0.006, WL, 3, -1.0, MB.WOOD)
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
## A hen (or a cock: taller comb, sickle tail): breast, folded wings, a fan of tail feathers, comb and wattles, toes.
static func _hen(b: MB, x: float, z: float, ry: float, col: Color, cock := false) -> void:
	b.at(x, 0, z, ry, 1.12 if cock else 1.0)
	var from := 0
	var dark := col.darkened(0.28)
	var horn := Color(0.93, 0.7, 0.22)
	from = b.mark()
	b.sph(0.052, 0, 0.088, -0.004, col, MB.FEATHER, Vector3(0.78, 0.82, 1.18), 7, 5)
	Coat.lay(b, from, 2.4)
	from = b.mark()
	b.sph(0.036, 0, 0.082, 0.034, col.lightened(0.12), MB.FEATHER, Vector3(0.8, 0.9, 1.0), 6, 4)        # breast
	Coat.lay(b, from, 2.4)
	for sx: float in [-1.0, 1.0]:
		from = b.mark()
		b.sph(0.04, sx * 0.034, 0.094, -0.014, dark, MB.FEATHER, Vector3(0.32, 0.62, 1.15), 6, 4)          # wing
		Coat.lay(b, from, 2.4)
		_w_poly(b, PackedVector3Array([Vector3(sx * 0.036, 0.1, -0.05), Vector3(sx * 0.03, 0.082, -0.085), Vector3(sx * 0.034, 0.068, -0.04)]), dark.darkened(0.15), MB.LEAF, Vector3(sx, 0.2, 0))
	from = b.mark()
	b.tube(PackedVector3Array([Vector3(0, 0.105, 0.03), Vector3(0, 0.135, 0.046), Vector3(0, 0.152, 0.052)]), 0.024, col.lightened(0.06), MB.FEATHER, 5, 0.017, 0.2, false)
	b.pattern(from, 2.4)
	from = b.mark()
	b.sph(0.023, 0, 0.158, 0.056, col.lightened(0.06), MB.FEATHER, Vector3(0.9, 0.95, 1.08), 6, 4)
	Coat.lay(b, from, 2.4)
	# tail: feathers fanned out behind
	for k in 5 if cock else 3:
		var f := (k - (2.0 if cock else 1.0)) * 0.35
		var tip := Vector3(sin(f) * 0.03, 0.17 + (0.05 if cock else 0.0) - absf(f) * 0.03, -0.1 - (0.03 if cock else 0.0))
		var side := Vector3(cos(f), 0, 0) * 0.012
		_w_poly(b, PackedVector3Array([Vector3(sin(f) * 0.01, 0.095, -0.045), tip.lerp(Vector3(0, 0.1, -0.05), 0.4) - side + Vector3(0, 0.012, 0), tip, tip.lerp(Vector3(0, 0.1, -0.05), 0.5) + side - Vector3(0, 0.012, 0)]),
			(Color(0.12, 0.2, 0.16) if cock else dark.darkened(0.1 + 0.08 * k)), MB.LEAF, Vector3(1, 0, 0.3))
	# comb, wattles, beak, eyes
	var ch := 0.022 if cock else 0.013
	for k in 3:
		var cz := 0.04 + k * 0.014
		_w_poly(b, PackedVector3Array([Vector3(0, 0.174, cz - 0.009), Vector3(0, 0.178 + ch * (1.0 - 0.2 * absf(k - 1.0)), cz), Vector3(0, 0.174, cz + 0.009)]), RED, MB.LEAF, Vector3(1, 0, 0))
	_w_poly(b, PackedVector3Array([Vector3(0, 0.15, 0.07), Vector3(0, 0.128 - ch * 0.4, 0.074), Vector3(0, 0.146, 0.058)]), RED, MB.LEAF, Vector3(1, 0, 0))
	_w_bar(b, Vector3(0, 0.158, 0.074), Vector3(0, 0.15, 0.1), 0.008, horn, 3, 0.001, MB.COL)
	for sx: float in [-1.0, 1.0]:
		b.sph(0.0045, sx * 0.019, 0.163, 0.064, Color(0.07, 0.05, 0.03), MB.COL, Vector3.ONE, 4, 2)
		_w_bar(b, Vector3(sx * 0.018, 0.05, 0.0), Vector3(sx * 0.018, 0.004, 0.008), 0.0045, horn, 3, -1.0, MB.COL)
		_w_poly(b, PackedVector3Array([Vector3(sx * 0.018, 0.004, -0.008), Vector3(sx * 0.018 - 0.014, 0.004, 0.03), Vector3(sx * 0.018, 0.004, 0.036), Vector3(sx * 0.018 + 0.014, 0.004, 0.03)]), horn, MB.LEAF, Vector3(0, 1, 0))
	b.reset()

## A chick: down, a head, a beak.
static func _chick(b: MB, x: float, z: float, ry: float) -> void:
	b.at(x, 0, z, ry)
	var from := 0
	var c := Color(0.98, 0.86, 0.35)
	from = b.mark()
	b.sph(0.021, 0, 0.026, 0, c, MB.FUR, Vector3(0.9, 0.95, 1.15), 5, 3)
	Coat.lay(b, from, 5.0)
	from = b.mark()
	b.sph(0.014, 0, 0.048, 0.016, c.lightened(0.1), MB.FUR, Vector3.ONE, 5, 3)
	Coat.lay(b, from, 5.0)
	_w_bar(b, Vector3(0, 0.047, 0.027), Vector3(0, 0.044, 0.04), 0.004, Color(0.95, 0.6, 0.2), 3, 0.001, MB.COL)
	for sx: float in [-1.0, 1.0]:
		b.sph(0.003, sx * 0.011, 0.052, 0.024, Color(0.07, 0.05, 0.03), MB.COL, Vector3.ONE, 4, 2)
	b.reset()


## The pen as it was laid out before it kept one buffalo only (hens, a coop, goats). It is not drawn any more: it is the
## map of where people walk in the yard (Solid.of), kept as it was so that the workers go the ways they always went and
## a seeded run plays the same game. What is seen is ModelsPen.
static func _kandang_ways(b: MB) -> void:
	b.quad(1.76, 1.76, 1.0, 0.01, 1.0, Color(0.6, 0.49, 0.34), MB.EARTH)
	b.cyl(0.42, 0.46, 0.014, 0.95, 0, 1.38, Color(0.68, 0.56, 0.39), MB.EARTH, 11)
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
	b.box(0.012, 0.13, 0.11, cx + 0.172, 0.235, cz, Color(0.2, 0.15, 0.11), MB.WOOD)
	_w_gable(b, 0.46, 0.17, 0.44, cx, 0.42, cz, 0, false, 0.0, false)
	b.box(0.34, 0.012, 0.1, cx + 0.31, 0.11, cz, WL, MB.WOOD, Vector3(0, 0, -0.68))
	for k in 4:
		b.box(0.014, 0.012, 0.1, cx + 0.22 + k * 0.065, 0.2 - k * 0.053, cz, WD, MB.WOOD, Vector3(0, 0, -0.68))
	_hen(b, 1.0, 1.3, 0.5, Color(0.82, 0.48, 0.22))
	_hen(b, 1.42 if LV == 1 else 1.12, 1.15, 2.4, Color(0.95, 0.93, 0.87))
	_hen(b, 0.85, 1.72, 4.0, Color(0.36, 0.25, 0.2), true)   # the cock
	_hen(b, 1.55 if LV == 1 else 1.08, 1.62, 1.2, Color(0.82, 0.48, 0.22))
	for k in 3:   # chicks
		_chick(b, 1.08 + k * 0.05, 1.45 + 0.05 * (k % 2), 0.6 + k * 1.3)
	_w_goat(b, 1.36, 0.8, 0.5, Color(0.93, 0.85, 0.7))
	for k in 6:
		_w_blades(b, [0.05, 1.95, 0.6, 1.5, 1.95, 0.05][k], 0, [0.6, 0.5, 1.95, 1.95, 1.4, 1.2][k], 5, 0.13, k + 160)
	if LV == 1:
		return
	# --- level 2: muddy wallow with the buffalo, egg baskets, water jar and gate posts
	b.cyl(0.36, 0.4, 0.03, 1.5, 0, 1.42, Color(0.44, 0.34, 0.24), MB.COL, 12)
	b.cyl(0.3, 0.3, 0.006, 1.5, 0.03, 1.42, Color(0.46, 0.42, 0.34), MB.PADDY, 12)
	# (the buffalo in the wallow is alive: see Kerbau)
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
	b.quad(2.92, 1.92, 1.5, 0.01, 1.0, Color(0.5, 0.39, 0.27), MB.EARTH)
	# raised beds; the paths between them (z = 0.55, 1.05, 1.55) stay clear for the pickers
	var under := Vector3(1.1, -40, 0.8)
	for r in 3:
		var z := 0.3 + r * 0.5
		var rows := [PackedVector3Array(), PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]
		for k in 6:
			var x := 0.1 + k * 0.408
			for q in 4:
				rows[q].append(Vector3(x, [0.01, 0.055, 0.055, 0.01][q], z + [-0.17, -0.09, 0.09, 0.17][q] * (1.0 + 0.16 * (_w_h(k + r * 7, q) - 0.5))))
		_w_skin(b, rows, [EARTH.darkened(0.25), Color(0.42, 0.31, 0.21), Color(0.47, 0.34, 0.23)], MB.EARTH, under, under)
		for c in 5:
			_w_vine(b, 0.28 + c * 0.42, z, 0.8 + 0.1 * rng.randf() + 0.05 * LV, rng.randi() % 500)
	# pepper drying on mats: black, red and white
	var mats := [Color(0.2, 0.15, 0.13), Color(0.78, 0.2, 0.13), Color(0.93, 0.88, 0.76)]
	for k in (2 if LV == 1 else 3):
		var mz := 0.85 + k * 0.38 if LV == 1 else 0.4 + k * 0.36
		b.box(0.52, 0.02, 0.32, 2.56, 0.05 if LV == 1 else 0.2, mz, Color(0.86, 0.73, 0.46), MB.PANDAN)
		b.box(0.4, 0.016, 0.21, 2.56, 0.07 if LV == 1 else 0.22, mz, mats[k], MB.EARTH)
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
			_w_bar(b, Vector3(p0.x, h, p0.y), Vector3(p1.x, h, p1.y), 0.011, BAMBOO, 4, -1.0, MB.BAMBOO)
		for k in 5:
			var p := p0.lerp(p1, k / 4.0)
			_w_bar(b, Vector3(p.x, 0, p.y), Vector3(p.x, 0.23, p.y), 0.015, BAMBOO.darkened(0.3), 4, -1.0, MB.BAMBOO)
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
		_w_bar(b, Vector3(0.14, 1.05, 0.3 + r * 0.5), Vector3(2.1, 1.05, 0.3 + r * 0.5), 0.015, BAMBOO, 4, -1.0, MB.BAMBOO)
	for c in 3:
		_w_bar(b, Vector3(0.28 + c * 0.84, 1.075, 0.14), Vector3(0.28 + c * 0.84, 1.075, 1.46), 0.015, BAMBOO, 4, -1.0, MB.BAMBOO)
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
		var own := RandomNumberGenerator.new()
		own.seed = 40 + k
		var top := Bodies.enter(b)
		if top:
			b.bodies.sph(0.045, 0.2 + 1.8 * u, 1.08, 0.3 + (k % 3) * 0.5, Color.WHITE, MB.LEAF, Vector3(1.2, 0.7, 1.2), 5, 3, 0.4, k)
		Green.posy(b, Vector3(0.2 + 1.8 * u, 1.085, 0.3 + (k % 3) * 0.5), Vector3.UP, 0.05, 0.03, 7, Color(0.9, 0.3, 0.55), own, Color(0.98, 0.9, 0.7), 4)
		if top:
			Bodies.leave(b)
	b.sway = 0.0
	for k in 4:
		_w_lantern(b, 0.28 + 0.42 + (k % 2) * 0.84, 1.05, 0.8 if k < 2 else 1.3, 0.04, [Color(1.0, 0.4, 0.2), Color(1.0, 0.72, 0.3)][k % 2])
	for x: float in [1.15, 1.85]:
		b.box(0.06, 0.8, 0.06, x, 0, 1.95, RED.darkened(0.1), MB.WOOD)
		b.box(0.09, 0.05, 0.09, x, 0, 1.95, W_STONE, MB.DRESSED)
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
	b.box(2.84, 0.028, 2.84, 1.5, 0, 1.5, sand, MB.EARTH, Vector3.ZERO, 0.1)
	if LV >= 3:
		for k in 2:
			_w_kerb(b, 0.02, 0.085 + k * 2.83, 2.98, 0.085 + k * 2.83, 0.0, 0.15, 0.075, 8)
			_w_kerb(b, 0.085 + k * 2.83, 0.16, 0.085 + k * 2.83, 2.84, 0.0, 0.15, 0.075, 7)
	# the fighting ring, scuffed by feet
	var ring := PackedVector2Array([Vector2(0.6, 0), Vector2(0.6, 0.012), Vector2(0.655, 0.012), Vector2(0.655, 0)])
	_w_disc(b, Vector3(1.5, 0.036, 1.78), Vector3.UP, 0.62, sand.lightened(0.14), MB.EARTH, 24)
	b.lathe(ring, 1.5, 0.03, 1.78, Color(0.55, 0.4, 0.25) if LV == 1 else (RED.darkened(0.1) if LV == 2 else ROYAL), (MB.EARTH if LV == 1 else MB.LIMEWASH) if LV < 3 else MB.GOLD, 24)
	if LV >= 2:   # court emblem in coloured sand: an eight-pointed star
		for k in 2:
			b.box(0.34, 0.004, 0.34, 1.5, 0.037 + k * 0.003, 1.78, RED.lightened(0.1) if LV == 2 else ROYAL, MB.EARTH, Vector3(0, k * PI * 0.25, 0), 0.0)
		_w_disc(b, Vector3(1.5, 0.048, 1.78), Vector3.UP, 0.12, sand.lightened(0.2), MB.EARTH, 12)
	for k in 9:
		var a := _w_h(k, 71) * TAU
		b.box(0.13, 0.003, 0.03, 1.5 + cos(a) * (0.2 + 0.3 * _w_h(k, 72)), 0.034 if k % 3 else 0.036, 1.78 + sin(a) * (0.74 + 0.2 * _w_h(k, 73)), sand.darkened(0.12), MB.EARTH, Vector3(0, a, 0))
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
				b.box(0.06, 0.025, 0.06, p.x, 0.27, p.z, ROYAL if LV >= 3 else LIME, MB.GOLD if LV >= 3 else MB.LIMEWASH)
		for h: float in [0.13, 0.23]:
			_w_bar(b, p0 + Vector3(0, h, 0), p1 + Vector3(0, h, 0), 0.014, rc.lightened(0.1), 4, -1.0, MB.WOOD)
	# gate with a small upswept roof
	for sx: float in [1.12, 1.88]:
		b.box(0.075, 0.86, 0.075, sx, 0, 2.9, RED.darkened(0.12) if LV >= 2 else WD, MB.WOOD)
		b.box(0.12, 0.06, 0.12, sx, 0, 2.9, W_STONE, MB.DRESSED)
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
		b.cyl(0.092, 0.092, 0.03, 0.42, 0.29, dz, RED, MB.COTTON, 8)
		b.sph(0.068, 0.42, 0.56, dz, W_STRAW, MB.WEAVE, Vector3.ONE, 7, 4)
		b.torus(0.062, 0.014, 0.42, 0.575, dz, RED if k == 0 else TEAL, MB.COTTON, 8, 3)
	for k in (4 if LV < 3 else 0):   # stepping stumps for balance practice
		b.cyl(0.05, 0.055, 0.08 + 0.05 * k, 0.32 + 0.07 * (k % 2), 0.03, 2.36 + k * 0.125, W_BARK.lightened(0.05), MB.WOOD, 7)
		_w_disc(b, Vector3(0.32 + 0.07 * (k % 2), 0.114 + 0.05 * k, 2.36 + k * 0.125), Vector3.UP, 0.044, WL.lightened(0.1), MB.WOOD, 7)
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
	b.cyl(0.22, 0.24, 0.05, kx, 0.03, kz, W_STONE.darkened(0.12), MB.DRESSED, 8)
	b.lathe(PackedVector2Array([Vector2(0.17, 0), Vector2(0.17, 0.05), Vector2(0.11, 0.08), Vector2(0.1, 0.2), Vector2(0.14, 0.24)]), kx, 0.08, kz, W_STONE, MB.DRESSED, 8)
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
	b.tube(PackedVector3Array([Vector3(kx, 0.33, kz), Vector3(kx + 0.012, 0.41, kz - 0.012), Vector3(kx, 0.5, kz)]), 0.03, RED, MB.COTTON, 6, 0.022)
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
				b.box(0.12 if k % 2 else 0.09, 0.085, 0.09 if k % 2 else 0.12, 0.5 + (q.x - 0.5) * (1.0 - k * 0.03), k * 0.09, q.y, W_STONE.darkened(0.06 * (k % 2)), MB.DRESSED)
		_w_kerb(b, 0.04, 0.9, 0.96, 0.9, 0.355, 0.12, 0.05, 4)
		_w_kerb(b, 0.9, 0.06, 0.9, 0.84, 0.355, 0.12, 0.05, 3)
		b.box(0.88, 0.035, 0.88, 0.49, 0.355, 0.49, Color(0.62, 0.52, 0.4), MB.PLASTER)
		b.box(0.2, 0.25, 0.02, 0.68, 0.0, 0.952, WD, MB.WOOD)
		b.torus(0.1, 0.02, 0.68, 0.25, 0.95, W_STONE, MB.DRESSED, 7, 4, Vector3(-PI * 0.5, 0, 0), PI)
	# four raking legs, ring beams and cross-bracing
	var f := func(sx: float, sz: float, y: float) -> Vector3:
		var k := lerpf(0.41 if LV < 3 else 0.36, 0.27, y / 1.44)
		return Vector3(0.5 + sx * k, y, 0.5 + sz * k)
	var y0 := lift * 1.33
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_w_bar(b, f.call(sx, sz, y0), f.call(sx, sz, 1.44), 0.034, pole, 6, 0.028)
			if LV < 3:
				b.cyl(0.05, 0.065, 0.05, 0.5 + sx * 0.41, 0, 0.5 + sz * 0.41, Color(0.6, 0.58, 0.54), MB.DRESSED, 5)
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
		b.box(0.67 if s == 0 else 0.022, 0.2, 0.022 if s == 0 else 0.67, 0.5 + s * 0.33, 1.49, 0.83 - s * 0.33, Color(0.84, 0.7, 0.44), MB.PANDAN)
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
	_w_bar(b, Vector3(0.96, 1.96, 0.5), Vector3(0.96, 1.86, 0.5), 0.005, W_ROPE, 3, -1.0, MB.ROPE)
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
	_w_bar(b, Vector3(0, -0.02, 0), Vector3(0, 0.06, 0), 0.02, W_IRON, 5, -1.0, MB.IRON)
	b.lathe(PackedVector2Array([Vector2(0.012, -0.2), Vector2(0.03, -0.17), Vector2(0.045, -0.13), Vector2(0.036, 0.0), Vector2(0.027, 0.24), Vector2(0.04, 0.27), Vector2(0.036, 0.3)]), 0, 0.09, 0, Color(0.72, 0.5, 0.2), MB.GOLD, 8, Vector3(PI * 0.5, 0, 0), 0.0)
	_w_disc(b, Vector3(0, 0.09, 0.303), Vector3(0, 0, 1), 0.024, Color(0.08, 0.07, 0.06), MB.COL, 8)
	b.reset()
	for k in 3:   # shot
		b.sph(0.032, 0.88 + 0.03 * (k % 2), 0.435 if k < 2 else 0.475, 0.5 + 0.045 * k, W_IRON.darkened(0.3), MB.IRON, Vector3.ONE, 6, 4)
	b.sway = 0.4
	b.box(0.17, 0.46, 0.012, 0.66, 0.92, 0.83, ROYAL, MB.SONGKET, Vector3(-0.08, 0, 0), 0.1)
	b.box(0.012, 0.5, 0.17, 0.83, 0.82, 0.62, RED, MB.SONGKET, Vector3(0, 0, 0.08), 0.1)
	b.sway = 0.0
	_w_lantern(b, 1.02, 1.95, 1.02, 0.045)

static func _gudang(b: MB) -> void:
	# Rice granary (rengkiang): flared walls on tall posts with rat-guards under a great thatched roof.
	var lvl := LV
	var wall: Color = Color(0.86, 0.7, 0.44) if lvl == 1 else (Color(0.8, 0.54, 0.3) if lvl == 2 else Color(0.72, 0.38, 0.22))
	var trim: Color = Color(0.58, 0.43, 0.28) if lvl == 1 else (Color(0.95, 0.86, 0.62) if lvl == 2 else Color(0.93, 0.7, 0.3))
	var post := WD if lvl == 1 else Color(0.38, 0.23, 0.15)
	_h_rengkiang(b, 1.05, 0.82, 0.96, 0.98, 0.44, 0.66, 0.7, wall, _th(1), post, trim, lvl)
	# ladder up to the grain hatch
	_h_ladder(b, 1.05, 1.33, 0.24, 0.5, 0.34, post)
	# harvest waiting to go in: sheaves, sacks, winnowing trays
	Props.sheaf(b, 0.5, 0, 1.62)
	Props.sheaf(b, 0.66, 0, 1.76)
	Props.sheaf(b, 0.36, 0, 1.8)
	for k in 3:
		Props.sack(b, 1.72, 0, 1.0 + k * 0.17)
	Props.sack(b, 1.72, 0.13, 1.09)
	Props.sack(b, 1.55, 0, 1.45, Color(0.7, 0.6, 0.42))
	Props.basket(b, 1.42, 0, 1.76, Color(0.96, 0.8, 0.36))
	Props.lesung(b, 1.74, 0, 1.72)
	Props.barrel(b, 1.84, 0, 0.62)
	if lvl == 1:
		Props.crate(b, 0.24, 0, 1.2, 0.2)
		Props.crate(b, 0.22, 0, 0.94, 0.16)
		return
	# level 2: a round bamboo bin, a paved yard edge and a lamp
	for k in 4:
		var a := TAU * k / 4.0 + 0.6
		b.cyl(0.018, 0.022, 0.2, 0.25 + cos(a) * 0.12, 0, 1.12 + sin(a) * 0.12, post, MB.WOOD, 4)
	b.cyl(0.23, 0.17, 0.38, 0.25, 0.2, 1.12, Color(0.88, 0.74, 0.46), MB.WEAVE, 10)
	for y: float in [0.3, 0.5]:
		b.torus(0.19 + (y - 0.2) * 0.16, 0.012, 0.25, y, 1.12, post, MB.BAMBOO, 10, 3)
	b.lathe(PackedVector2Array([Vector2(0.31, 0), Vector2(0.15, 0.1), Vector2(0.03, 0.27), Vector2(0.0, 0.32)]), 0.25, 0.56, 1.12, _th(1), _h_rm(), 10)
	Props.pelita(b, 0.12, 1.9, 0.55)
	Props.tempayan(b, 1.86, 0, 0.36, Color(0.5, 0.29, 0.18))
	b.box(0.5, 0.025, 0.4, 1.05, 0, 1.76, STONEC, MB.STONE)
	if lvl >= 3:
		# level 3: a loaded cart, royal banner, second lamp
		Props.cart(b, 0.62, 1.52, 0.35)
		Props.banner(b, 1.9, 0.12, 1.35, ROYAL)
		Props.pelita(b, 1.92, 1.92, 0.55)
	else:
		Props.crate(b, 0.24, 0, 0.7, 0.2)

## Granary body: posts with rat-guards, walls that lean outward, corner boards, bands and a steep roof (ridge along z).
static func _h_rengkiang(b: MB, cx: float, cz: float, w: float, d: float, st: float, wh: float, rh: float, wall: Color, roof: Color, post: Color, trim: Color, lvl: int) -> void:
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 0.0, 1.0]:
			var px := cx + sx * (w * 0.5 - 0.07)
			var pz := cz + sz * (d * 0.5 - 0.07)
			b.cyl(0.036, 0.042, st, px, 0, pz, post, MB.WOOD, 6)
			b.box(0.13, 0.05, 0.13, px, 0, pz, STONEC, MB.STONE)
			b.cyl(0.05, 0.095, 0.035, px, st - 0.1, pz, Color(0.74, 0.48, 0.3), MB.WOOD, 7)
	b.box(w + 0.1, 0.05, d + 0.1, cx, st, cz, WL, MB.WOOD)
	b.box(w + 0.04, 0.045, d + 0.04, cx, st - 0.045, cz, post, MB.WOOD)
	var y := st + 0.05
	var fl := 0.2   # how far the walls spread
	_h_loft(b, w, d, w + fl, d + fl, wh, cx, y, cz, wall, MB.WEAVE if lvl == 1 else MB.WOOD, 0.0, 0.0, 0.0, 0.14)
	# corner boards, battens and bands following the lean
	for c: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:
		b.tube(PackedVector3Array([Vector3(cx + c.x * w * 0.5, y, cz + c.y * d * 0.5), Vector3(cx + c.x * (w + fl) * 0.5, y + wh, cz + c.y * (d + fl) * 0.5)]), 0.03, post, MB.WOOD, 4)
	for t: float in [0.33, 0.7]:
		var e := fl * t + 0.025
		b.box(w + e, 0.028, d + e, cx, y + wh * t, cz, post if lvl < 3 or t < 0.5 else ROYAL, MB.WOOD if lvl < 3 or t < 0.5 else MB.GOLD)
	for f in 2:
		var ln := w if f == 0 else d
		var old := _h_in(b, cx + (w * 0.5 if f == 1 else 0.0), y, cz + (d * 0.5 if f == 0 else 0.0), PI * 0.5 * f)
		for u: float in ([-0.27, 0.27] if f == 0 else [-0.25, 0.0, 0.25]):
			b.tube(PackedVector3Array([Vector3(u * ln, 0, 0.0), Vector3(u * (ln + fl), wh, fl * 0.5)]), 0.02, post, MB.WOOD, 4, -1.0, 0.2, false)
		if lvl >= 2:
			# carved band leaning with the wall under the eave
			var s := b.solid
			var i0 := s.v.size()
			var nn := (b.base.basis * Vector3(0, -fl * 0.5, wh)).normalized()
			for p: Vector2 in [Vector2(-1, 0.74), Vector2(1, 0.74), Vector2(1, 0.93), Vector2(-1, 0.93)]:
				s.v.append(b.base * Vector3(p.x * (ln * 0.5 + fl * 0.5 * p.y - 0.01), wh * p.y, fl * 0.5 * p.y + 0.008))
				s.n.append(nn); s.c.append(b._shaded(trim, 1.0)); s.uv.append(Vector2(p.x * ln * 0.5, (p.y - 0.74) * wh)); s.uv2.append(Vector2(MB.CARVE, 0))
			b._face(s, i0, i0 + 1, i0 + 2)
			b._face(s, i0, i0 + 2, i0 + 3)
		b.base = old
	# grain hatch with a sill board, high on the front
	b.box(0.36, 0.05, 0.16, cx, y - 0.01, cz + d * 0.5 + 0.06, WL, MB.WOOD)
	var oldd := _h_in(b, 0, 0, 0.055)
	Later.of("store_door").frame(b, cx, y + 0.03, cz + d * 0.5 + 0.03, 0.26, 0.36, Later.of("store_door").paint("gudang", lvl))   # (the two leaves are hung separately and open for carriers)
	b.base = oldd
	var ry := y + wh
	b.box(w + fl + 0.05, 0.04, d + fl + 0.05, cx, ry, cz, post, MB.WOOD)
	_h_roof(b, d + fl + 0.42, rh, w + fl + 0.34, cx, ry + 0.03, cz, roof, true, 0.12, {"trim": trim, "screen": trim, "gable": wall.darkened(0.12), "inset": 0.16, "thick": 0.07, "capr": 0.045})
	if lvl >= 2:
		# loft window in the gable, lit at night
		var fz := cz + (d + fl + 0.42) * 0.5 - 0.16
		b.box(0.2, 0.17, 0.05, cx, ry + 0.09, fz + 0.01, post, MB.WOOD)
		var o2 := _h_in(b, cx, ry + 0.11, fz + 0.036)
		_h_card(b, 0.15, 0.13, 0, 0, 0.006, LAMPC, MB.GLOW)
		_h_card(b, 0.015, 0.13, 0, 0, 0.012, post, MB.WOOD)
		b.base = o2
	if lvl >= 3:
		# ventilated ridge tier
		b.box(0.26, 0.24, 0.5, cx, ry + rh * 0.62, cz, wall.darkened(0.2), MB.WOOD)
		_h_roof(b, 0.8, 0.26, 0.54, cx, ry + rh * 0.62 + 0.24, cz, roof.lightened(0.05), true, 0.08, {"trim": trim, "vent": false, "gable": wall})
		_h_spire(b, cx, ry + rh * 0.62 + 0.5, cz, 0.8)

## Leaning ladder rising to (x, top) at z0, its foot run further out toward +z.
static func _h_ladder(b: MB, x: float, z0: float, w: float, top: float, run: float, col: Color) -> void:
	for s: float in [-1.0, 1.0]:
		b.tube(PackedVector3Array([Vector3(x + s * w * 0.5, 0, z0 + run), Vector3(x + s * w * 0.5, top + 0.14, z0 - run * 0.2)]), 0.018, col, MB.WOOD, 4)
	for k in 5:
		var t := (k + 0.6) / 5.0
		b.box(w, 0.022, 0.05, x, top * t, z0 + run * (1.0 - t), WL, MB.WOOD)

static func _kedai(b: MB) -> void:
	# Baba Nyonya shophouse facing +x: upper floor carried over a five-foot way (kaki lima) on columns.
	# Level 1 limewashed with a timber upper floor; level 2 pastel stucco with parapet gables and signboard;
	# level 3 full Peranakan splendour: majolica, gilding, jack roof, moon lanterns.
	var lvl := LV
	var lime := Color(0.96, 0.91, 0.8)
	var pastel: Color = Color(0.93, 0.85, 0.68) if lvl == 1 else (Color(0.55, 0.83, 0.79) if lvl == 2 else Color(0.97, 0.66, 0.58))
	var shut: Color = Color(0.42, 0.3, 0.2) if lvl == 1 else (Color(0.16, 0.42, 0.4) if lvl == 2 else Color(0.1, 0.42, 0.44))
	var door: Color = Color(0.5, 0.34, 0.2) if lvl == 1 else (Color(0.62, 0.16, 0.12) if lvl == 2 else Color(0.66, 0.14, 0.12))
	var tile := Color(0.7, 0.38, 0.25) if lvl == 1 else Color(0.82, 0.37, 0.2)
	var colc: Color = WM if lvl == 1 else lime
	var ln := 2.56
	var zc := 1.42
	var xb := 0.16     # back wall
	var xi := 1.24     # shop front at the back of the arcade
	var xf := 1.6      # upper facade
	var y1 := 0.8      # underside of the upper floor
	var y2 := 0.88
	var ye := 1.5     # eave
	# plinth and tiled arcade floor
	b.box(xf + 0.1 - xb, 0.07, ln + 0.1, (xf + 0.1 + xb) * 0.5, 0, zc, STONEC, MB.STONE)
	var f0 := Color(0.74, 0.4, 0.28) if lvl == 1 else Color(0.9, 0.84, 0.7)
	b.box(xf + 0.06 - xi, 0.012, ln - 0.012, (xf + 0.06 + xi) * 0.5, 0.07, zc, f0, MB.CLAY, Vector3.ZERO, 0.0)
	if lvl >= 2:
		for k in 14:
			for r in 2:
				if (k + r) % 2 == 0:
					b.quad(0.17, ln / 14.0, xi + 0.13 + r * 0.17, 0.087, zc - ln * 0.5 + ln * (k + 0.5) / 14.0, Color(0.7, 0.3, 0.22) if lvl == 2 else Color(0.16, 0.42, 0.46), MB.GLAZE)
	# ground floor, floor band and upper floor
	b.box(xi - xb, y1 - 0.07, ln, (xi + xb) * 0.5, 0.07, zc, lime, MB.PLASTER, Vector3.ZERO, 0.08)
	for s: float in [-1.0, 1.0]:
		b.box(xf - xi, y1 - 0.07, 0.07, (xf + xi) * 0.5, 0.07, zc + s * (ln * 0.5 - 0.035), lime, MB.PLASTER, Vector3.ZERO, 0.08)
	b.box(xf - xb + 0.05, y2 - y1, ln + 0.05, (xf + xb) * 0.5, y1, zc, WM if lvl == 1 else lime, MB.WOOD if lvl == 1 else MB.PLASTER)
	b.box(xf - xb, ye - y2, ln, (xf + xb) * 0.5, y2, zc, Color(0.72, 0.5, 0.3) if lvl == 1 else pastel, MB.WOOD if lvl == 1 else MB.LIMEWASH, Vector3.ZERO, 0.08)
	# ---- shop front ----
	var old := _h_in(b, xi, 0.07, zc, PI * 0.5)
	var bay := ln / 3.0
	for k in 3:
		var x := (k - 1) * bay
		if k == 1:
			# main door behind a pair of low swing doors (pintu pagar)
			_h_card(b, 0.4, 0.56, x, 0, 0.007, LAMPC, MB.GLOW, 1.0, 0.2)
			for s: float in [-1.0, 1.0]:
				b.box(0.17, 0.27, 0.018, x + s * 0.1, 0.06, 0.05, door, MB.WOOD, Vector3(0, s * 0.25, 0))
				_h_card(b, 0.13, 0.11, x + s * 0.1, 0.18, 0.075, ROYAL if lvl >= 3 else WL, MB.CARVE)
				b.box(0.035, 0.6, 0.035, x + s * 0.22, 0, 0.018, door.darkened(0.2), MB.WOOD)
			b.box(0.48, 0.035, 0.04, x, 0.57, 0.018, door.darkened(0.2), MB.WOOD)
			_h_card(b, 0.44, 0.08, x, 0.61, 0.012, ROYAL if lvl >= 3 else WL, MB.CARVE, 1.4)
		else:
			# barred shop window over a counter
			_h_card(b, 0.52, 0.34, x, 0.24, 0.007, LAMPC, MB.GLOW, 1.0, 0.1)
			for q in 5:
				_h_card(b, 0.016, 0.34, x + (q - 2) * 0.1, 0.24, 0.013, door.darkened(0.25), MB.WOOD)
			b.box(0.6, 0.03, 0.12, x, 0.21, 0.05, door, MB.WOOD)
			b.box(0.6, 0.035, 0.04, x, 0.58, 0.018, door.darkened(0.2), MB.WOOD)
			for s: float in [-1.0, 1.0]:
				b.box(0.035, 0.6, 0.035, x + s * 0.28, 0, 0.018, door.darkened(0.2), MB.WOOD)
	if lvl >= 2:
		_h_tiles(b, -ln * 0.5 + 0.08, -0.72, 0.0, 0.2, 0.01, lvl)
		_h_tiles(b, -0.58 + 0.02, -0.26, 0.0, 0.2, 0.01, lvl)
		_h_tiles(b, 0.26, 0.56, 0.0, 0.2, 0.01, lvl)
	b.base = old
	# rolled bamboo blinds between the columns, stacked crates inside
	for k in 2:
		var bz := zc + (0.86 if k == 0 else -0.86)
		# stand: outside the columns, so that nobody in the arcade has them in the face
		b.box(0.014, 0.15 if k == 0 else 0.2, 0.72, xf + 0.08, y1 - (0.15 if k == 0 else 0.2), bz, Color(0.9, 0.76, 0.48), MB.PANDAN)
		b.cyl(0.024, 0.024, 0.74, xf + 0.08, y1 - (0.17 if k == 0 else 0.22), bz - 0.37, Color(0.8, 0.62, 0.36), MB.WEAVE, 6, Vector3(PI * 0.5, 0, 0))
	Props.crate(b, 1.38, 0.082, 2.52, 0.17)
	Props.crate(b, 1.38, 0.252, 2.5, 0.13, Color(0.72, 0.54, 0.34))
	Props.barrel(b, 1.38, 0.082, 2.3)
	# ---- arcade columns, upper facade ----
	old = _h_in(b, xf, 0, zc, PI * 0.5)
	for k in 4:
		var x := -ln * 0.5 + 0.05 + (ln - 0.1) * k / 3.0
		if lvl == 1:
			_h_col(b, x, 0.07, 0.02, y1 - 0.07, colc, 0.034, WD)   # stand: at the outer edge, to leave room in the arcade
		else:
			b.box(0.1, y1 - 0.07, 0.09, x, 0.07, 0.015, colc, MB.PLASTER, Vector3.ZERO, 0.08)
			b.box(0.13, 0.12, 0.12, x, 0.07, 0.015, Color(0.16, 0.42, 0.46) if lvl == 3 else shut, MB.GLAZE if lvl == 3 else MB.WOOD)
			b.box(0.14, 0.04, 0.13, x, y1 - 0.06, 0.015, ROYAL if lvl == 3 else lime, MB.GOLD if lvl == 3 else MB.LIMEWASH)
			# pilaster above
			b.box(0.08, ye - y2, 0.03, x, y2, 0.01, lime, MB.LIMEWASH, Vector3.ZERO, 0.05)
			if lvl == 3:
				_h_card(b, 0.05, 0.36, x, y2 + 0.1, 0.029, Color(0.55, 0.83, 0.79), MB.CARVE, 1.0)
	for k in 3:
		var x := (k - 1) * bay
		var yw := y2 + 0.08
		var hh := 0.35
		for q in (2 if lvl >= 2 else 1):
			var wx := x + (0.0 if lvl == 1 else (q - 0.5) * 0.36)
			var ww := 0.24 if lvl == 1 else 0.13
			_h_card(b, ww, hh, wx, yw, 0.006, LAMPC, MB.GLOW, 1.0, 0.1)
			_h_card(b, ww, 0.1, wx, yw, 0.012, lime if lvl >= 2 else WL, MB.CARVE)
			for s: float in [-1.0, 1.0]:
				# louvred shutters
				b.box(ww * 0.5, hh, 0.018, wx + s * (ww * 0.72), yw, 0.03, shut, MB.WOOD, Vector3(0, -s * 0.45, 0))
			if lvl >= 2:
				# half-moon fanlight and its stucco hood
				var pts := PackedVector2Array()
				for a in 6:
					pts.append(Vector2(cos(PI * a / 5.0) * 0.085, sin(PI * a / 5.0) * 0.075))
				b.extrude(pts, 0.03, wx, yw + hh, 0.01, lime, MB.LIMEWASH)
				pts = PackedVector2Array()
				for a in 6:
					pts.append(Vector2(cos(PI * a / 5.0) * 0.058, sin(PI * a / 5.0) * 0.05))
				b.extrude(pts, 0.012, wx, yw + hh + 0.004, 0.026, [Color(0.3, 0.7, 0.9), Color(0.98, 0.75, 0.3), Color(0.9, 0.4, 0.35)][k], MB.GLOW)
		if lvl >= 2:
			b.box(bay - 0.12, 0.022, 0.035, x, yw - 0.035, 0.014, lime, MB.LIMEWASH)
	# cornice and signboard over the arcade
	b.box(ln + 0.1, 0.045, 0.09, 0, ye - 0.03, 0.02, WD if lvl == 1 else lime, MB.WOOD if lvl == 1 else MB.LIMEWASH)
	b.box(0.72 if lvl < 3 else 1.0, 0.15, 0.03, 0, y1 - 0.06, 0.045, Color(0.16, 0.1, 0.08) if lvl < 3 else Color(0.62, 0.1, 0.09), MB.WOOD if lvl == 1 else MB.WOOD)
	if lvl == 3:
		for s: float in [-1.0, 1.0]:
			b.box(1.04, 0.018, 0.04, 0, y1 - 0.06 + (0.0 if s < 0.0 else 0.145), 0.046, ROYAL, MB.GOLD)
	for k in 4:
		_h_glyph(b, (k - 1.5) * (0.17 if lvl < 3 else 0.22), y1 - 0.035, 0.063, k, ROYAL if lvl >= 2 else LIME, MB.GOLD if lvl >= 2 else MB.COL)
	for k in 2 + (1 if lvl == 3 else 0) * 2:
		var lx: float = [-bay * 0.98, bay * 0.98, -bay * 0.62, bay * 0.62][k]
		_h_lantern(b, lx, y1 + 0.02, 0.09, 1.0 if k < 2 or lvl < 3 else 0.8)
	b.base = old
	# ---- roof ----
	var rx := (xf + xb) * 0.5 + 0.02
	_h_roof(b, ln + (0.24 if lvl == 1 else 0.02), 0.44, xf - xb + 0.22, rx, ye, zc, tile, true, 0.07 if lvl > 1 else 0.05, {"mat": MB.TILE, "trim": WD if lvl == 1 else lime, "tmat": MB.WOOD if lvl == 1 else MB.LIMEWASH, "cap": lime if lvl > 1 else tile.darkened(0.25), "cmat": MB.LIMEWASH, "capr": 0.045, "gable": lime if lvl > 1 else Color(0.62, 0.42, 0.25), "screen": WL, "vent": lvl == 1, "inset": 0.1, "fret": lvl >= 2, "fin": false, "curve": 0.25})
	if lvl >= 2:
		# parapet gables with a rounded crown at both ends, tile-capped
		for s: float in [-1.0, 1.0]:
			var pts := PackedVector2Array([Vector2(-0.83, -0.02), Vector2(0.83, -0.02), Vector2(0.81, 0.08), Vector2(0.44, 0.3)])
			for a in 5:
				pts.append(Vector2(cos(PI * (a + 0.6) / 5.2) * 0.3, 0.42 + sin(PI * (a + 0.6) / 5.2) * 0.2))
			pts.append(Vector2(-0.44, 0.3)); pts.append(Vector2(-0.81, 0.08))
			var gz := zc + s * (ln * 0.5 + 0.0)
			b.extrude(pts, 0.07, rx, ye, gz, pastel, MB.LIMEWASH, Vector3.ZERO, 0.08)
			var cap := PackedVector3Array()
			for q in range(2, pts.size()):
				cap.append(Vector3(rx + pts[q].x, ye + pts[q].y + 0.012, gz))
			b.tube(cap, 0.04, lime if lvl == 2 else tile, MB.LIMEWASH, 5, -1.0, 0.1, true)
			if s > 0.0:
				# plaster medallion
				b.cyl(0.13, 0.13, 0.02, rx, ye + 0.32, gz + 0.034, lime, MB.LIMEWASH, 12, Vector3(PI * 0.5, 0, 0), 0.0)
				b.cyl(0.09, 0.09, 0.012, rx, ye + 0.32, gz + 0.052, LAMPC if lvl == 3 else shut, MB.GLOW if lvl == 3 else MB.WOOD, 8, Vector3(PI * 0.5, 0, 0), 0.0)
	# ---- end wall toward +z ----
	old = _h_in(b, 0, 0, zc + ln * 0.5)
	_window(b, 0.56, 0.3, 0.003, 0.2, 0.26, false, shut)
	_window(b, 0.5, y2 + 0.1, 0.003, 0.19, 0.24, false, shut)
	_window(b, 1.16, y2 + 0.1, 0.003, 0.19, 0.24, false, shut)
	if lvl >= 2:
		_h_card(b, 1.36, 0.2, 0.9, 0.07, 0.006, Color(0.16, 0.42, 0.46) if lvl == 3 else shut, MB.GLAZE if lvl == 3 else MB.WOOD)
		b.box(1.44, 0.025, 0.03, 0.88, 0.27, 0.01, lime, MB.LIMEWASH)
		# striped awning over a kuih stall
		for k in 6:
			var thread := b.mark()
			b.box(0.105, 0.014, 0.27, 0.78 + k * 0.105, 0.66, 0.13, RED if k % 2 == 0 else lime, MB.COTTON, Vector3(0.5, 0, 0))
			b.pattern(thread, 0.5)   # (a large piece of coarse cloth)
		b.box(0.56, 0.2, 0.15, 1.04, 0.0, 0.16, WM, MB.WOOD)
		b.box(0.6, 0.02, 0.19, 1.04, 0.2, 0.16, lime, MB.LIMEWASH)
		for k in 6:
			b.box(0.055, 0.035, 0.05, 0.82 + k * 0.088, 0.22, 0.16 + (k % 2) * 0.04, [Color(0.4, 0.75, 0.4), Color(0.98, 0.6, 0.72), Color(0.98, 0.84, 0.36)][k % 3])
	b.base = old
	# ---- goods on display ----
	Props.jar(b, 1.52, 0.08, 0.36, Color(0.24, 0.42, 0.72))
	Props.jar(b, 1.55, 0.08, 0.52, Color(0.86, 0.9, 0.94))
	Props.spice(b, 1.8, 0, 0.42, Color(0.86, 0.3, 0.12))
	Props.spice(b, 1.8, 0, 0.62, Color(0.95, 0.72, 0.16))
	Props.spice(b, 1.8, 0, 0.82, Color(0.42, 0.26, 0.14))
	Props.cloth_bolts(b, 1.78, 0, 2.2)
	Props.basket(b, 1.76, 0, 1.86, Color(0.95, 0.55, 0.2))
	Props.plant_pot(b, 1.88, 0, 2.82, Color(0.22, 0.42, 0.7))
	if lvl >= 2:
		Props.plant_pot(b, 1.88, 0, 0.12, Color(0.22, 0.42, 0.7))
		Props.tempayan(b, 1.84, 0, 1.06, Color(0.16, 0.4, 0.42))
		Props.birdcage(b, xf + 0.13, y1 - 0.02, zc + bay * 0.5)
	if lvl >= 3:
		# jack roof over the air well, lit from below
		b.box(0.36, 0.34, 1.16, rx, ye + 0.3, zc, lime, MB.LIMEWASH)
		old = _h_in(b, rx + 0.18, ye + 0.47, zc, PI * 0.5)
		for k in 5:
			_h_card(b, 0.17, 0.12, (k - 2) * 0.22, 0, 0.006, LAMPC, MB.GLOW)
			_h_card(b, 0.17, 0.12, (k - 2) * 0.22, 0, 0.012, shut, MB.CARVE)
		b.base = old
		_h_roof(b, 1.42, 0.22, 0.64, rx, ye + 0.63, zc, tile, true, 0.09, {"mat": MB.TILE, "trim": lime, "tmat": MB.LIMEWASH, "cap": lime, "cmat": MB.LIMEWASH, "capr": 0.036, "gable": pastel, "vent": false, "fin": false, "inset": 0.08})
		for s: float in [-1.0, 1.0]:
			_h_spire(b, rx, ye + 0.92, zc + s * 0.68, 0.55)
		# curved front pediment breaking the eave, with a gilded phoenix medallion
		old = _h_in(b, xf + 0.05, ye - 0.04, zc, PI * 0.5)
		var pe := PackedVector2Array([Vector2(-0.36, 0), Vector2(0.36, 0), Vector2(0.34, 0.08), Vector2(0.2, 0.15)])
		for a in 5:
			pe.append(Vector2(cos(PI * (a + 0.5) / 5.0) * 0.14, 0.18 + sin(PI * (a + 0.5) / 5.0) * 0.1))
		pe.append(Vector2(-0.2, 0.15)); pe.append(Vector2(-0.34, 0.08))
		b.extrude(pe, 0.07, 0, 0, 0.055, pastel, MB.LIMEWASH, Vector3.ZERO, 0.05)
		var rim := PackedVector3Array()
		for q in range(2, pe.size()):
			rim.append(Vector3(pe[q].x, pe[q].y + 0.01, 0.05))
		b.tube(rim, 0.026, lime, MB.LIMEWASH, 5, -1.0, 0.1)
		b.cyl(0.072, 0.072, 0.02, 0, 0.14, 0.08, ROYAL, MB.GOLD, 10, Vector3(PI * 0.5, 0, 0), 0.0)
		for s: float in [-1.0, 1.0]:
			_h_card(b, 0.17, 0.05, s * 0.18, 0.03, 0.085, Color(0.55, 0.83, 0.79), MB.CARVE, 2.0)
		b.base = old
		# hanging scrolls beside the door, moon lanterns
		old = _h_in(b, xf, 0, zc, PI * 0.5)
		for s: float in [-1.0, 1.0]:
			b.box(0.1, 0.42, 0.012, s * bay * 0.5, 0.28, 0.028, Color(0.74, 0.12, 0.1), MB.WOOD)
			for q in 3:
				_h_glyph(b, s * bay * 0.5, 0.31 + q * 0.125, 0.037, q + 1, ROYAL, MB.GOLD, 0.8)
		b.base = old
		# great blue-and-white porcelain vases at the threshold
		for z: float in [zc - 0.24, zc + 0.3]:
			b.lathe(PackedVector2Array([Vector2(0.05, 0), Vector2(0.1, 0.12), Vector2(0.09, 0.2), Vector2(0.04, 0.26), Vector2(0.055, 0.31)]), 1.8, 0, z, Color(0.93, 0.95, 0.98), MB.GLAZE, 8)
			b.torus(0.098, 0.012, 1.8, 0.13, z, Color(0.15, 0.3, 0.68), MB.GLAZE, 8, 3)

## Row of glazed majolica tiles between x0 and x1 in the current frame.
static func _h_tiles(b: MB, x0: float, x1: float, y: float, h: float, z: float, lvl: int) -> void:
	var a := [Color(0.16, 0.48, 0.5), Color(0.96, 0.9, 0.74)] if lvl == 2 else [Color(0.14, 0.5, 0.52), Color(0.98, 0.72, 0.76), Color(0.98, 0.92, 0.7)]
	var n := maxi(2, int(round(absf(x1 - x0) / 0.1)))
	var tw := (x1 - x0) / n
	for k in n:
		for r in 2:
			_h_card(b, tw - 0.006, h * 0.5 - 0.006, x0 + tw * (k + 0.5), y + h * 0.5 * r, z, a[(k + r) % a.size()], MB.GLAZE)

## Abstract brush-stroke character for signboards, about 0.1 high.
static func _h_glyph(b: MB, x: float, y: float, z: float, k: int, col: Color, mat: float, s := 1.0) -> void:
	_h_card(b, 0.09 * s, 0.014 * s, x, y + 0.072 * s, z, col, mat)
	_h_card(b, 0.014 * s, 0.096 * s, x + [0.0, -0.02, 0.018, 0.0][k % 4] * s, y, z + 0.001, col, mat)
	_h_card(b, 0.07 * s, 0.013 * s, x, y + [0.034, 0.04, 0.02, 0.044][k % 4] * s, z + 0.002, col, mat)
	if k % 2 == 0:
		_h_card(b, 0.088 * s, 0.013 * s, x, y, z + 0.003, col, mat)
	else:
		_h_card(b, 0.013 * s, 0.05 * s, x + 0.034 * s, y, z + 0.003, col, mat)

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
		_w_bar(b, Vector3(0.36 + s * 0.15, 0.51, 1.56), Vector3(0.36 + s * 0.15, 0.32, 1.56), 0.003, W_ROPE, 3, -1.0, MB.ROPE)
		b.cyl(0.06, 0.035, 0.02, 0.36 + s * 0.15, 0.3 + s * -0.01, 1.56, ROYAL, MB.GOLD, 8)
	b.cyl(0.035, 0.045, 0.03, 0.21, 0.32, 1.56, Color(0.78, 0.4, 0.16), MB.CLAY, 6)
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
	b.cyl(0.035, 0.035, 0.03, 2.5, 1.29, 2.36, W_IRON, MB.IRON, 6)
	_w_bar(b, Vector3(2.5, 1.3, 2.36), Vector3(2.5, 0.83, 2.36), 0.007, W_ROPE, 3, -1.0, MB.ROPE)
	_w_bale(b, 2.5, 0.52, 2.36, 0.24, 0.17, 0.2, Color(0.2, 0.42, 0.6))
	for s: float in [-0.09, 0.09]:
		_w_bar(b, Vector3(2.5 + s, 0.69, 2.36), Vector3(2.5, 0.84, 2.36), 0.005, W_ROPE, 3, -1.0, MB.ROPE)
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
	b.box(0.36, 0.05, 0.4, 2.7, 0.82, 0.27, RED.darkened(0.05), MB.WOOD)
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
		b.box(0.09, 1.02, 0.09, sx, 0.14, 1.8, RED, MB.WOOD)
		b.box(0.14, 0.09, 0.14, sx, 0.14, 1.8, W_STONE.lightened(0.1), MB.DRESSED)
		b.box(0.13, 0.04, 0.13, sx, 1.02, 1.8, ROYAL, MB.GOLD)
	b.box(1.16, 0.07, 0.1, 1.5, 1.1, 1.8, RED.darkened(0.15), MB.WOOD)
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

## The fire watch: water jars under an open shed, a lookout with the alarm drum, red pails, a ladder and thatch hooks.
## The lookout grows from a climbing mast to a roofed tower, and the water travels: on a hand cart, then in a pump
## (2 x 2 tiles, door side at z = 2).
# people: they stand at 0.9, 0.95 by the jars, 0.7 and 1.15, 1.4 in the yard and 1.0, 1.9 at the gate: keep those clear.
static func _bomba(b: MB) -> void:
	var lvl := LV
	var red := Color(0.78, 0.16, 0.1)
	var post := WD if lvl < 3 else RED.darkened(0.15)
	var jar := Color(0.5, 0.29, 0.18) if lvl < 3 else Color(0.16, 0.38, 0.52)
	var fy := 0.04 if lvl >= 2 else 0.012
	if lvl == 1:
		b.box(1.9, 0.012, 1.9, 1.0, 0, 1.0, Color(0.72, 0.57, 0.39), MB.EARTH)
	else:
		b.box(1.9, 0.04, 1.9, 1.0, 0, 1.0, STONEC, MB.STONE)
		b.box(1.9, 0.05, 0.05, 1.0, 0, 0.05, STONEC.darkened(0.12), MB.STONE)
	# --- the shed over the water
	var cx := 1.26
	for x: float in [0.68, 1.84]:
		for z: float in [0.24, 1.06]:
			b.box(0.065, 0.92, 0.065, x, fy, z, post, MB.WOOD)
			b.box(0.11, 0.06, 0.11, x, fy, z, STONEC, MB.STONE)
		b.box(0.045, 0.045, 0.9, x, fy + 0.87, 0.65, post, MB.WOOD)
		# knee braces
		b.box(0.025, 0.2, 0.025, x + (0.07 if x < 1.0 else -0.07), fy + 0.71, 1.06, post, MB.WOOD, Vector3(0, 0, 0.75 if x < 1.0 else -0.75))
	for z: float in [0.24, 1.06]:
		b.box(1.24, 0.045, 0.045, cx, fy + 0.87, z, post, MB.WOOD)
	b.box(1.16, 0.62, 0.03, cx, fy, 0.24, WM if lvl == 1 else red.lerp(WM, 0.35), MB.WOOD)
	b.box(1.2, 0.035, 0.05, cx, fy + 0.62, 0.24, post, MB.WOOD)
	var trim := {"vent": lvl >= 2, "inset": 0.08}
	if lvl >= 2:
		trim["trim"] = red if lvl == 2 else ROYAL
	_h_roof(b, 1.46, 0.42, 1.14, cx, fy + 0.92, 0.65, _th(1), false, 0.06 + 0.02 * lvl, trim)
	# the water: big jars along the back, more of them with every level
	var n := 2 + lvl
	for k in n:
		Props.tempayan(b, 0.82 + 0.88 * k / float(n - 1), fy, 0.43, jar)
	Props.tempayan(b, 1.62, fy, 0.78, jar)
	if lvl >= 2:
		Props.tempayan(b, 1.36, fy, 0.72, jar.lightened(0.08))
	# pails hung on the back wall, under the painted sign of the water drop
	for k in 5:
		_bomba_pail(b, Vector3(0.84 + 0.21 * k, fy + 0.5, 0.29), red, k % 2 == 0)
	# --- pails ready for the chain of hands: a rack by the gate and a stack beside it
	for z: float in [1.36, 1.86]:
		b.box(0.035, 0.5, 0.035, 1.86, fy, z, post, MB.WOOD)
	b.box(0.035, 0.035, 0.6, 1.86, fy + 0.46, 1.61, post, MB.WOOD)
	for k in 3:
		_bomba_pail(b, Vector3(1.86, fy + 0.45, 1.45 + 0.16 * k), red, true)
	for q: Vector3 in [Vector3(1.6, 0, 1.84), Vector3(1.72, 0, 1.8), Vector3(1.66, 0.085, 1.82)]:
		b.cyl(0.055, 0.04, 0.085, q.x, fy + q.y, q.z, red if q.y > 0.0 else WM, MB.WOOD, 9)
		b.torus(0.054, 0.005, q.x, fy + q.y + 0.083, q.z, W_IRON if q.y == 0.0 else ROYAL, MB.IRON, 9, 3)
	# ladder on the eaves, thatch hooks and wet beaters leaning on the lookout
	_w_ladder(b, Vector3(1.95, 0, 0.95), Vector3(1.86, fy + 1.05, 0.78), Vector3(0, 0, 0.085), 7)
	for k in 2:
		_w_bar(b, Vector3(0.08, 0, 0.98 + 0.12 * k), Vector3(0.2, fy + 1.12, 0.6 + 0.1 * k), 0.012, Color(0.74, 0.66, 0.36), 5)
		b.box(0.08, 0.016, 0.016, 0.23, fy + 1.12, 0.6 + 0.1 * k, W_IRON, MB.IRON)
	# sand to smother what water would only spread
	b.box(0.3, 0.1, 0.2, 0.24, fy, 1.42, WM if lvl == 1 else red, MB.WOOD)
	b.sph(0.13, 0.24, fy + 0.085, 1.42, Color(0.9, 0.79, 0.55), MB.EARTH, Vector3(0.95, 0.42, 0.6), 9, 4)
	_w_bar(b, Vector3(0.3, fy + 0.11, 1.42), Vector3(0.36, fy + 0.4, 1.3), 0.009, WL)
	# --- the lookout
	var tx := 0.34
	var tz := 0.36
	var top := [1.45, 1.5, 1.72][lvl - 1] as float
	if lvl == 1:   # a mast with rungs and a little perch
		_w_bar(b, Vector3(tx, 0, tz), Vector3(tx, top + 0.34, tz), 0.034, WD, 6)
		for k in 6:
			b.cyl(0.011, 0.011, 0.24, tx - 0.12, 0.2 + 0.19 * k, tz, WL, MB.WOOD, 5, Vector3(0, 0, -PI * 0.5))
		b.cyl(0.17, 0.15, 0.03, tx, top, tz, WL, MB.WOOD, 9)
		_w_bar(b, Vector3(tx, top - 0.08, tz), Vector3(tx - 0.2, top - 0.02, tz + 0.2), 0.016, WD, 5)   # arm for the drum, clear of the roof
		_bomba_drum(b, Vector3(tx - 0.18, top - 0.01, tz + 0.18))
	else:
		var hw := 0.2
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				_w_bar(b, Vector3(tx + sx * (hw + 0.05), 0, tz + sz * (hw + 0.05)), Vector3(tx + sx * hw * 0.85, top + 0.46, tz + sz * hw * 0.85), 0.026, post, 5)
				b.box(0.1, 0.06, 0.1, tx + sx * (hw + 0.05), fy, tz + sz * (hw + 0.05), STONEC, MB.STONE)
		for y: float in [0.5, 1.0]:   # crossed ties on the two sides one sees
			var w0 := lerpf(hw + 0.05, hw * 0.85, y / (top + 0.46))
			var w1 := lerpf(hw + 0.05, hw * 0.85, (y + 0.4) / (top + 0.46))
			for q: float in [-1.0, 1.0]:
				_w_bar(b, Vector3(tx - q * w0, y, tz + w0), Vector3(tx + q * w1, y + 0.4, tz + w1), 0.012, post.lightened(0.1), 4)
				_w_bar(b, Vector3(tx + w0, y, tz - q * w0), Vector3(tx + w1, y + 0.4, tz + q * w1), 0.012, post.lightened(0.1), 4)
		b.box(0.52, 0.035, 0.52, tx, top, tz, WL, MB.WOOD)
		for sx: float in [-1.0, 1.0]:   # railing painted red
			b.box(0.024, 0.024, 0.48, tx + sx * 0.23, top + 0.17, tz, red, MB.WOOD)
			b.box(0.48, 0.024, 0.024, tx, top + 0.17, tz + sx * 0.23, red, MB.WOOD)
			for k in 4:
				b.box(0.014, 0.14, 0.014, tx + sx * 0.23, top + 0.03, tz - 0.18 + 0.12 * k, red.darkened(0.12), MB.WOOD)
				b.box(0.014, 0.14, 0.014, tx - 0.18 + 0.12 * k, top + 0.03, tz + sx * 0.23, red.darkened(0.12), MB.WOOD)
		_w_ladder(b, Vector3(tx, 0, tz + 0.36), Vector3(tx, top + 0.05, tz + 0.25), Vector3(0.075, 0, 0), 8 + lvl)
		_h_limas(b, 0.74, 0.3, 0.74, tx, top + 0.46, tz, _th(1), 0.06, {"flare": 0.05, "capr": 0.02})
		if lvl == 2:
			_bomba_drum(b, Vector3(tx + 0.04, top + 0.43, tz + 0.06))
			_w_pennant(b, tx, top + 0.98, tz, Vector3(0.6, 0, 0.8), 0.32, 0.16, red)
			_w_bar(b, Vector3(tx, top + 0.72, tz), Vector3(tx, top + 1.0, tz), 0.01, WD)
		else:   # a bronze bell with its rope
			b.lathe(PackedVector2Array([Vector2(0.082, 0), Vector2(0.076, 0.016), Vector2(0.058, 0.055), Vector2(0.05, 0.1), Vector2(0.022, 0.13), Vector2(0.003, 0.134)]), tx, top + 0.25, tz, Color(0.86, 0.64, 0.26), MB.GOLD, 12)
			b.box(0.01, 0.1, 0.01, tx, top + 0.38, tz, W_ROPE, MB.ROPE)
			b.box(0.007, 0.36, 0.007, tx, top - 0.1, tz, W_ROPE, MB.ROPE)
			_h_spire(b, tx, top + 0.76, tz, 0.72)
			_w_pennant(b, tx + 0.2, top + 0.66, tz + 0.2, Vector3(0.6, 0, 0.8), 0.32, 0.16, red)
	Props.banner(b, 0.12, 1.66, 0.98, red)
	if lvl < 2:
		return
	# --- a water cask on a hand cart; the richest crew has a pump with two brass barrels
	b.at(1.5, fy, 1.38, -PI * 0.5)
	b.box(0.46, 0.03, 0.26, 0, 0.12, 0, WM if lvl == 2 else red, MB.WOOD)
	for sz: float in [-1.0, 1.0]:
		b.cyl(0.115, 0.115, 0.024, 0, 0.002, sz * 0.155, WD if lvl == 2 else ROYAL.darkened(0.1), MB.WOOD, 12, Vector3(PI * 0.5, 0, 0))
		b.cyl(0.03, 0.03, 0.034, 0, 0.1, sz * 0.158, W_IRON, MB.IRON, 7, Vector3(PI * 0.5, 0, 0))
		_w_bar(b, Vector3(0.2, 0.14, sz * 0.09), Vector3(0.44, 0.27, sz * 0.09), 0.011, WL)
	_w_bar(b, Vector3(0.43, 0.265, -0.11), Vector3(0.43, 0.265, 0.11), 0.011, WL)
	if lvl == 2:
		b.cyl(0.12, 0.12, 0.36, -0.18, 0.27, 0, Color(0.56, 0.4, 0.25), MB.WOOD, 12, Vector3(0, 0, -PI * 0.5))
		for x: float in [-0.11, 0.11]:
			b.torus(0.121, 0.008, x, 0.27, 0, W_IRON, MB.IRON, 12, 3, Vector3(0, 0, PI * 0.5))
	else:
		b.box(0.36, 0.13, 0.22, -0.02, 0.15, 0, red, MB.WOOD)
		b.box(0.38, 0.018, 0.24, -0.02, 0.27, 0, ROYAL, MB.GOLD)
		for x: float in [-0.1, 0.06]:
			b.cyl(0.036, 0.036, 0.15, x, 0.28, 0, Color(0.86, 0.64, 0.26), MB.GOLD, 10)
			b.box(0.012, 0.09, 0.012, x, 0.42, 0, W_IRON, MB.IRON)
		_w_bar(b, Vector3(-0.27, 0.45, 0), Vector3(0.23, 0.53, 0), 0.014, WL)   # rocking beam, a handle at each end
		for e: Vector2 in [Vector2(-0.26, 0.452), Vector2(0.22, 0.528)]:
			_w_bar(b, Vector3(e.x, e.y, -0.1), Vector3(e.x, e.y, 0.1), 0.011, WD)
		b.tube(PackedVector3Array([Vector3(-0.18, 0.22, 0.1), Vector3(-0.26, 0.24, 0.13), Vector3(-0.3, 0.36, 0.11), Vector3(-0.26, 0.5, 0.06)]), 0.014, Color(0.86, 0.64, 0.26), MB.GOLD, 6)
	b.reset()

## A pail hung from p by its rope, red ones for the fire only.
static func _bomba_pail(b: MB, p: Vector3, red: Color, full: bool) -> void:
	var c := red if full else WM
	for s: float in [-1.0, 1.0]:
		_w_bar(b, p, p + Vector3(s * 0.045, -0.075, 0), 0.0035, W_ROPE, 3, -1.0, MB.ROPE)
	b.cyl(0.052, 0.038, 0.09, p.x, p.y - 0.165, p.z, c, MB.WOOD, 9)
	b.torus(0.051, 0.005, p.x, p.y - 0.077, p.z, ROYAL if full else W_IRON, MB.IRON, 9, 3)

## The slit drum that calls everybody, hung by its neck from p.
static func _bomba_drum(b: MB, p: Vector3) -> void:
	b.box(0.008, 0.07, 0.008, p.x, p.y - 0.06, p.z, W_ROPE, MB.ROPE)
	b.lathe(PackedVector2Array([Vector2(0.03, 0), Vector2(0.062, 0.03), Vector2(0.066, 0.15), Vector2(0.06, 0.27), Vector2(0.024, 0.31)]), p.x, p.y - 0.36, p.z, Color(0.5, 0.33, 0.2), MB.WOOD, 9)
	b.box(0.014, 0.19, 0.01, p.x + 0.046, p.y - 0.31, p.z + 0.046, Color(0.12, 0.09, 0.07), MB.COL, Vector3(0, PI * 0.25, 0))

## The mark of land to be cleared: a stump with an axe in it and a pennant on a pole beside it.
static func _tebang(b: MB) -> void:
	b.cyl(0.15, 0.19, 0.2, 0.42, 0, 0.56, Color(0.52, 0.38, 0.24), MB.WOOD, 9)
	b.cyl(0.13, 0.13, 0.012, 0.42, 0.2, 0.56, Color(0.84, 0.72, 0.5), MB.WOOD, 9)
	for k in 3:   # roots
		var a := k * TAU / 3.0 + 0.4
		b.box(0.08, 0.07, 0.2, 0.42 + cos(a) * 0.2, 0, 0.56 + sin(a) * 0.2, Color(0.47, 0.34, 0.21), MB.WOOD, Vector3(0, -a + PI * 0.5, 0))
	# the axe, struck into the top
	b.box(0.03, 0.44, 0.03, 0.5, 0.2, 0.52, Color(0.66, 0.5, 0.3), MB.WOOD, Vector3(0, 0, -0.62))
	b.box(0.13, 0.09, 0.022, 0.43, 0.2, 0.52, Color(0.62, 0.64, 0.68), MB.GOLD, Vector3(0, 0, -0.62))
	# the pennant
	b.cyl(0.014, 0.018, 0.86, 0.76, 0, 0.36, Color(0.72, 0.6, 0.38), MB.WOOD, 5)
	b.box(0.26, 0.15, 0.012, 0.63, 0.68, 0.36, Color(0.86, 0.2, 0.16), MB.COTTON)
	b.box(0.264, 0.03, 0.018, 0.63, 0.74, 0.36, Color(0.96, 0.92, 0.82), MB.COTTON)

static func _perigi(b: MB) -> void:
	# village well with a windlass under a little hip roof
	var lvl := LV
	var post := WD if lvl < 3 else RED.darkened(0.15)
	if lvl >= 2:
		b.cyl(0.47, 0.49, 0.035, 0.5, 0, 0.5, STONEC, MB.STONE, 12)
	# stand: a rim to the hip, low and thin enough for rope and bucket to go down inside it (see _draw_water)
	b.lathe(PackedVector2Array([Vector2(0.28, 0), Vector2(0.262, 0.1), Vector2(0.29, 0.115), Vector2(0.29, 0.15), Vector2(0.235, 0.15), Vector2(0.23, 0.1)]), 0.5, 0, 0.5, Color(0.78, 0.74, 0.67) if lvl < 3 else Color(0.74, 0.42, 0.32), MB.STONE if lvl < 3 else MB.BRICK, 12)
	b.cyl(0.232, 0.232, 0.004, 0.5, 0.105, 0.5, Color(0.16, 0.4, 0.46), MB.PADDY, 12)
	if lvl >= 3:
		# glazed tile band and gilded lip
		b.cyl(0.275, 0.275, 0.05, 0.5, 0.045, 0.5, Color(0.12, 0.44, 0.48), MB.GLAZE, 12)
		b.torus(0.288, 0.014, 0.5, 0.146, 0.5, ROYAL, MB.GOLD, 12, 3)
	for sx: float in [-1.0, 1.0]:
		b.box(0.045, 0.74, 0.045, 0.5 + sx * 0.32, 0, 0.5, post, MB.WOOD)
		b.box(0.075, 0.06, 0.075, 0.5 + sx * 0.32, 0, 0.5, STONEC, MB.STONE)
		# knee braces
		b.box(0.02, 0.17, 0.02, 0.5 + sx * 0.25, 0.58, 0.5, post, MB.WOOD, Vector3(0, 0, -sx * 0.75))
	b.cyl(0.022, 0.022, 0.72, 0.14, 0.52, 0.5, WL, MB.WOOD, 6, Vector3(0, 0, -PI * 0.5))
	b.cyl(0.042, 0.042, 0.16, 0.42, 0.52, 0.5, Color(0.84, 0.72, 0.48), MB.WEAVE, 7, Vector3(0, 0, -PI * 0.5))
	b.box(0.02, 0.11, 0.02, 0.87, 0.46, 0.5, WL, MB.WOOD)
	b.box(0.008, 0.18, 0.008, 0.5, 0.36, 0.5, WL, MB.WOOD)
	b.cyl(0.055, 0.042, 0.085, 0.5, 0.285, 0.5, WM, MB.WOOD, 7)
	var trim := Color(0.62, 0.48, 0.32) if lvl == 1 else (Color(0.93, 0.86, 0.68) if lvl == 2 else Color(0.9, 0.68, 0.34))
	b.box(0.78, 0.035, 0.04, 0.5, 0.74, 0.5, post, MB.WOOD)
	if lvl == 1:
		_h_roof(b, 0.86, 0.24, 0.6, 0.5, 0.75, 0.5, _th(1), false, 0.04, {"trim": trim, "vent": false, "inset": 0.06, "capr": 0.026})
	else:
		_h_limas(b, 0.92, 0.27, 0.68, 0.5, 0.75, 0.5, _th(1), 0.3, {"flare": 0.05, "capr": 0.02})
	# water pails and wet stones
	b.cyl(0.055, 0.042, 0.09, 0.58, 0, 0.91, WM, MB.WOOD, 7)   # (clear of whoever draws water at the left corner)  # tavern
	b.cyl(0.045, 0.045, 0.004, 0.58, 0.09, 0.91, Color(0.3, 0.55, 0.6), MB.PADDY, 7)
	Props.jar(b, 0.84, 0, 0.84, Color(0.72, 0.4, 0.26))
	# stand: the jar the bucket is tipped into, at the left hand of whoever draws
	b.lathe(PackedVector2Array([Vector2(0.036, 0), Vector2(0.062, 0.03), Vector2(0.068, 0.07), Vector2(0.046, 0.105), Vector2(0.054, 0.116), Vector2(0.044, 0.116), Vector2(0.04, 0.1)]), 0.18, 0.0 if lvl < 2 else 0.03, 0.604, Color(0.74, 0.42, 0.27), MB.CLAY, 12)
	b.cyl(0.041, 0.041, 0.002, 0.18, 0.1 if lvl < 2 else 0.13, 0.604, Color(0.45, 0.72, 0.84), MB.GLAZE, 11)
	if lvl >= 2:
		if lvl == 2:
			Props.plant_pot(b, 0.1, 0.0, 0.24, Color(0.72, 0.4, 0.28))
		Props.plant_pot(b, 0.74, 0.03, 0.9, Color(0.72, 0.4, 0.28))
	if lvl >= 3:
		_h_spire(b, 0.5, 1.02, 0.5, 0.7)
		Props.pelita(b, 0.12, 0.14, 0.5)
		_h_lantern(b, 0.86, 0.76, 0.74, 0.7)

static func _taman(b: MB, rng: RandomNumberGenerator) -> void:
	# hibiscus garden: lily pond, flower beds, cobbled ring path; then a wakaf pavilion; then a royal pleasure garden
	var lvl := LV
	var red := Color(0.9, 0.2, 0.18)
	var pink := Color(0.98, 0.58, 0.7)
	var gold := Color(1.0, 0.82, 0.26)
	# lawn and ring path
	b.cyl(0.97, 0.98, 0.018, 1.0, 0, 1.0, Color(0.33, 0.44, 0.17), MB.TURF, 26, Vector3.ZERO, 0.0)
	b.cyl(0.56, 0.58, 0.026, 1.0, 0, 1.0, Color(0.86, 0.79, 0.64), MB.STONE, 16)
	b.box(0.32, 0.027, 0.5, 1.0, 0, 1.74, Color(0.86, 0.79, 0.64), MB.STONE)
	# pond with a rounded kerb, lotus pads and carp
	b.torus(0.35, 0.05, 1.0, 0.045, 1.0, STONEC, MB.STONE if lvl < 3 else MB.PLASTER, 14, 5)
	b.cyl(0.35, 0.35, 0.004, 1.0, 0.05, 1.0, Color(0.16, 0.46, 0.52), MB.PADDY, 14)
	for k in 4:
		var a := k * 1.7 + 0.4
		var px := 1.0 + cos(a) * 0.21
		var pz := 1.0 + sin(a) * 0.21
		b.cyl(0.06, 0.06, 0.006, px, 0.056, pz, Color(0.3, 0.62, 0.32), MB.COL, 7)
		if k % 2 == 0:
			b.lathe(PackedVector2Array([Vector2(0.012, 0), Vector2(0.042, 0.03), Vector2(0.012, 0.055)]), px, 0.06, pz, pink, MB.COL, 6)
		else:
			b.sph(0.024, px + 0.09, 0.056, pz - 0.05, Color(1.0, 0.5, 0.16), MB.SCALE, Vector3(1.8, 0.35, 0.8), 5, 3)
	# hibiscus hedge around the back and sides, low beds in front
	for k in (6 if lvl == 1 else 4):
		var a: float = PI * 0.92 + k * 0.235 * PI if lvl == 1 else PI * float([0.86, 1.1, 1.92, 2.16][k])
		b.at(1.0 + cos(a) * 0.76, 0.01, 1.0 + sin(a) * 0.76, a, 0.8)
		Props.bush(b, rng, [red, pink, gold][k % 3])
	b.reset()
	for k in 12:
		var side := -1.0 if k < 6 else 1.0
		var a := PI * 0.5 + side * (0.36 + 0.13 * (k % 6))
		_h_flower(b, 1.0 + cos(a) * (0.72 + 0.1 * (k % 2)), 1.0 + sin(a) * (0.72 + 0.1 * (k % 2)), 0.1 + 0.03 * (k % 3), [red, gold, pink][k % 3])
	if lvl == 1:
		# plain timber bench
		b.box(0.16, 0.03, 0.46, 1.72, 0.14, 1.0, WL, MB.WOOD)
		for s: float in [-1.0, 1.0]:
			b.box(0.12, 0.14, 0.04, 1.72, 0, 1.0 + s * 0.17, WD, MB.WOOD)
		Props.pelita(b, 1.72, 1.62, 0.6)
		return
	# wakaf: raised resting pavilion at the back of the garden
	var trim := Color(0.93, 0.86, 0.68) if lvl == 2 else Color(0.9, 0.68, 0.34)
	var post := Color(0.38, 0.23, 0.15) if lvl == 2 else RED.darkened(0.12)
	var wx := 1.0
	var wz := 0.36
	b.box(0.8, 0.14, 0.52, wx, 0, wz, STONEC if lvl == 2 else LIME, MB.STONE if lvl == 2 else MB.PLASTER)
	b.box(0.76, 0.03, 0.48, wx, 0.14, wz, Color(0.86, 0.7, 0.44), MB.PANDAN)
	b.box(0.24, 0.07, 0.1, wx, 0, wz + 0.3, STONEC, MB.STONE)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_h_col(b, wx + sx * 0.33, 0.17, wz + sz * 0.2, 0.5, post, 0.02, trim if lvl == 2 else ROYAL, MB.WOOD if lvl == 2 else MB.GOLD)
		_h_rail(b, wx + sx * 0.33, wz + 0.2, wx + sx * 0.33, wz - 0.2, 0.17, 0.13, post, trim, 0.5)
	b.box(0.3, 0.05, 0.12, wx, 0.17, wz - 0.1, Color(0.75, 0.2, 0.3), MB.SONGKET)
	_h_limas(b, 1.02, 0.3, 0.74, wx, 0.68, wz, _th(1), 0.36, {"flare": 0.06})
	_h_strip(b, PackedVector3Array([Vector3(wx - 0.47, 0.67, wz + 0.35), Vector3(wx + 0.47, 0.67, wz + 0.35)]), 0.055, Vector3(0, 0, 1), trim, MB.CARVE, 1.9)
	_h_strip(b, PackedVector3Array([Vector3(wx + 0.49, 0.67, wz + 0.33), Vector3(wx + 0.49, 0.67, wz - 0.33)]), 0.055, Vector3(1, 0, 0), trim, MB.CARVE, 1.9)
	Props.stone_lantern(b, 1.62, 0, 1.36)
	Props.plant_pot(b, 0.78, 0.02, 1.9, Color(0.72, 0.4, 0.28))
	Props.plant_pot(b, 1.22, 0.02, 1.9, Color(0.72, 0.4, 0.28))
	if lvl >= 3:
		# second roof tier, tiered fountain, more light
		b.box(0.4, 0.14, 0.24, wx, 0.86, wz, post, MB.WOOD)
		_h_limas(b, 0.66, 0.24, 0.46, wx, 0.98, wz, _th(1).lightened(0.05), 0.2, {"flare": 0.05, "capr": 0.02})
		_h_spire(b, wx, 1.22, wz, 0.9)
		b.lathe(PackedVector2Array([Vector2(0.09, 0), Vector2(0.04, 0.06), Vector2(0.035, 0.18), Vector2(0.15, 0.22), Vector2(0.16, 0.25)]), 1.0, 0.05, 1.0, LIME, MB.DRESSED, 8)
		b.cyl(0.14, 0.14, 0.004, 1.0, 0.302, 1.0, Color(0.3, 0.62, 0.68), MB.PADDY, 8)
		b.lathe(PackedVector2Array([Vector2(0.025, 0), Vector2(0.02, 0.08), Vector2(0.075, 0.11), Vector2(0.0, 0.15)]), 1.0, 0.3, 1.0, ROYAL, MB.GOLD, 7)
		Props.stone_lantern(b, 0.38, 0, 1.36)
		for s: float in [-1.0, 1.0]:
			_h_lantern(b, wx + s * 0.36, 0.68, wz + 0.3, 0.7, Color(1.0, 0.72, 0.3))
		_h_payung(b, 1.74, 0.86, 0.95)

## A small full clump of flowers for the beds.
static func _h_flower(b: MB, x: float, z: float, h: float, col: Color) -> void:
	b.sway = 0.3
	var own := RandomNumberGenerator.new()
	own.seed = int(x * 517.0) * 31 + int(z * 517.0)
	var top := Bodies.enter(b)
	if top:
		Bodies.bed_flower(b.bodies, x, z, h)
	var root := Vector3(x, 0, z)
	Green.cushion(b, root, 0.065, h * 0.95, 26, 0.0095, Props._g("396326"), Props._g("8fb64b"), own, 0.7)
	for k in 3:
		var d := Vector3.RIGHT.rotated(Vector3.UP, k * 2.4 + x * 12.0 + z * 7.0)
		var tip := root + d * 0.036 + Vector3.UP * (h + 0.022 - 0.022 * k)
		Props.stem(b, root, tip, 0.0035)
		Green.posy(b, tip, (Vector3.UP + d * 0.5).normalized(), 0.022, 0.021, 4, col, own)
	if top:
		Bodies.leave(b)
	b.sway = 0.0

## Lamp post tile: village lamp, then twin arms on a stone base, then a gilded four-armed royal lamp.
static func _h_lamp(b: MB, lvl: int) -> void:
	if lvl == 1:
		b.box(0.17, 0.06, 0.17, 0.5, 0, 0.5, STONEC, MB.STONE)
		Props.pelita(b, 0.5, 0.5, 0.95)
		return
	var col := WD if lvl == 2 else Color(0.62, 0.17, 0.13)
	var gm := MB.WOOD if lvl == 2 else MB.GOLD
	var gc := WL if lvl == 2 else ROYAL
	b.box(0.3, 0.06, 0.3, 0.5, 0, 0.5, STONEC, MB.STONE)
	b.box(0.19, 0.1, 0.19, 0.5, 0.06, 0.5, STONEC if lvl == 2 else LIME, MB.STONE if lvl == 2 else MB.PLASTER)
	b.lathe(PackedVector2Array([Vector2(0.05, 0), Vector2(0.03, 0.08), Vector2(0.024, 0.62), Vector2(0.04, 0.68), Vector2(0.03, 0.76)]), 0.5, 0.16, 0.5, col, MB.WOOD, 6)
	b.box(0.13, 0.13, 0.13, 0.5, 0.94, 0.5, Color(1.0, 0.76, 0.38), MB.GLOW, Vector3.ZERO, 0.0)
	b.box(0.17, 0.02, 0.17, 0.5, 0.92, 0.5, gc, gm)
	for c: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:
		b.box(0.018, 0.13, 0.018, 0.5 + c.x * 0.066, 0.94, 0.5 + c.y * 0.066, col, MB.WOOD)
	_h_loft(b, 0.28, 0.28, 0.0, 0.0, 0.13, 0.5, 1.07, 0.5, _th(0) if lvl == 2 else Color(0.62, 0.17, 0.13), MB.THATCH if lvl == 2 else MB.WOOD, 0.4, 0.0, 0.015)
	_h_spire(b, 0.5, 1.17, 0.5, 0.5, gc, gm)
	for k in (2 if lvl == 2 else 4):
		var a := k * PI if lvl == 2 else k * PI * 0.5
		var c := Vector3(cos(a), 0, sin(a))
		b.tube(PackedVector3Array([Vector3(0.5, 0.74, 0.5), Vector3(0.5, 0.82, 0.5) + c * 0.12, Vector3(0.5, 0.79, 0.5) + c * 0.2]), 0.012, gc, gm, 3, -1.0, 0.2, false)
		b.box(0.075, 0.09, 0.075, 0.5 + c.x * 0.2, 0.68, 0.5 + c.z * 0.2, Color(1.0, 0.74, 0.36) if lvl == 2 else Color(1.0, 0.36, 0.2), MB.GLOW, Vector3.ZERO, 0.0)
		b.box(0.1, 0.016, 0.1, 0.5 + c.x * 0.2, 0.77, 0.5 + c.z * 0.2, gc, gm)

## Palm tile: a coconut palm that gains a stone-edged flower bed, then a resting platform, lantern and fresh coconuts.
static func _h_kelapa(b: MB, lvl: int, rng: RandomNumberGenerator) -> void:
	var px := 0.5 if lvl < 3 else 0.36
	var pz := 0.5 if lvl < 3 else 0.36
	b.at(px, 0, pz)
	Props.coconut_palm(b, rng, 2.2 + 0.3 * lvl)
	b.reset()
	for k in 3:
		b.sph(0.045, 0.74 + 0.08 * (k % 2) - 0.05 * (k / 3.0), 0.04, 0.72 + 0.09 * (k % 3) * 0.7, Color(0.5, 0.62, 0.24) if k % 2 == 0 else Color(0.5, 0.34, 0.2), MB.PEEL, Vector3(1, 1.15, 1), 5, 3)
	if lvl == 1:
		return
	# ring of edging stones around a flower bed
	for k in 6:
		var a := TAU * k / 6.0
		b.box(0.15, 0.06, 0.07, px + cos(a) * 0.24, 0, pz + sin(a) * 0.24, STONEC, MB.STONE, Vector3(0, PI * 0.5 - a, 0))
	for k in 3:
		var a := 0.1 + k * 0.72
		_h_flower(b, px + cos(a) * 0.15, pz + sin(a) * 0.15, 0.13, [Color(0.98, 0.58, 0.7), Color(1.0, 0.82, 0.26)][k % 2])
	if lvl >= 3:
		# low resting platform (pangkin) with a mat and a cushion
		b.box(0.3, 0.03, 0.4, 0.34, 0.14, 0.78, Color(0.86, 0.7, 0.44), MB.PANDAN)
		for c: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:
			b.box(0.03, 0.14, 0.03, 0.34 + c.x * 0.13, 0, 0.78 + c.y * 0.17, WD, MB.WOOD)
		b.box(0.2, 0.05, 0.1, 0.34, 0.17, 0.66, Color(0.75, 0.2, 0.3), MB.SONGKET)

## A piece of path, as seen in the build menu and under the finger while placing: loose stones on trodden earth, then
## fitted flags, then red Melaka brick inside a stone kerb. Once laid, the ground shader draws the road as one
## continuous ribbon with ragged edges (scripts/look.gd, shaders/ground.gdshader) and this mesh is hidden.
static func _h_jalan(b: MB, lvl: int) -> void:
	var earth := Color(0.55, 0.43, 0.3)
	b.cyl(0.5, 0.56, 0.014, 0.5, 0.0, 0.5, earth, MB.EARTH, 11, Vector3(0, 0.3, 0), 0.0)
	var jit := func(k: int, m: float) -> float: return fposmod(sin(k * 12.9898 + lvl) * 43758.5, 1.0) * m
	if lvl < 3:
		var n := 5 if lvl == 1 else 4
		for k in n * n:
			var gx := (k % n + 0.5) / n
			@warning_ignore("integer_division")
			var gz := (k / n + 0.5) / n
			if lvl == 1 and jit.call(k + 50, 1.0) < 0.22:
				continue
			var x: float = gx + jit.call(k, 0.09) - 0.045
			var z: float = gz + jit.call(k + 20, 0.09) - 0.045
			var r: float = (0.085 if lvl == 1 else 0.125) + jit.call(k + 40, 0.025)
			var col := Color(0.72, 0.66, 0.55) if lvl == 1 else Color(0.8, 0.74, 0.62)
			# (paving stones that touch lie a little higher or lower than each other: level, their edges would flicker)
			b.cyl(r * 0.9, r, 0.03 if lvl == 1 else 0.033 + (k * 3 % 7) * 0.0012, x, 0.0, z, col.darkened(jit.call(k + 60, 0.22)), MB.DRESSED, 5 + k % 2, Vector3(0, jit.call(k + 80, TAU), 0), 0.3)
		return
	b.box(0.84, 0.034, 0.84, 0.5, 0.0, 0.5, Color(0.72, 0.38, 0.27), MB.BRICK, Vector3.ZERO, 0.0)
	for k in 28:   # kerb
		var q := (k % 7) / 7.0 * 0.92 + 0.07
		@warning_ignore("integer_division")
		var p: Vector2 = [Vector2(q, 0.04), Vector2(0.96, q), Vector2(1.0 - q, 0.96), Vector2(0.04, 1.0 - q)][k / 7]
		b.cyl(0.055, 0.066, 0.05, p.x, 0.0, p.y, Color(0.82, 0.76, 0.64).darkened(jit.call(k, 0.2)), MB.DRESSED, 6, Vector3(0, jit.call(k + 9, 3.0), 0), 0.3)

static func _istana(b: MB, lvl: int) -> void:
	# The seat of the settlement, after the timber palace of the Melaka sultans. Five stages:
	# 1 chief's hall; 2 balai with layered eaves and a wing; 3 golden-thatched palace, twin wings, red columns;
	# 4 triple gables, two-tier wings, nobat pavilion, walled court; 5 shingled many-tiered Istana in gold and carving.
	var cx := 2.0
	var cz := 1.22
	var w: float = [2.1, 2.1, 2.16, 2.2, 2.24, 2.24][lvl]
	var d := 1.04
	var gw := 0.24          # depth of the gallery around the hall
	var st := 0.46
	var fy := st + 0.05
	var wh := 0.74
	var ry := fy + wh
	var gold := lvl >= 4
	var wall: Color = [Color.WHITE, Color(0.72, 0.52, 0.32), Color(0.7, 0.46, 0.27), Color(0.68, 0.4, 0.23), Color(0.66, 0.35, 0.2), Color(0.62, 0.27, 0.16)][lvl]
	var post: Color = Color(0.36, 0.24, 0.16) if lvl < 3 else Color(0.64, 0.17, 0.12)
	var trim: Color = [Color.WHITE, Color(0.6, 0.45, 0.29), Color(0.86, 0.7, 0.45), Color(0.95, 0.84, 0.58), Color(0.97, 0.82, 0.45), Color(0.98, 0.79, 0.36)][lvl]
	var carve: Color = trim if lvl < 5 else ROYAL
	var paint: Color = [Color.WHITE, WM, Color(0.3, 0.42, 0.3), Color(0.16, 0.48, 0.45), Color(0.14, 0.46, 0.46), Color(0.12, 0.44, 0.46)][lvl]
	var roof := _th(1)
	var ct: Color = trim if lvl < 4 else ROYAL
	var cm := MB.WOOD if lvl < 4 else MB.GOLD
	var ro := {"trim": trim, "screen": carve, "gable": wall.darkened(0.1), "fcol": ROYAL if lvl >= 3 else WD, "capr": 0.045, "lit": lvl >= 3, "cap": roof.darkened(0.28) if lvl < 5 else ROYAL, "cmat": MB.THATCH if lvl < 5 else MB.GOLD}
	var gf := cz + d * 0.5 + gw   # front edge of the gallery
	var ghw := w * 0.5 + gw

	# ---- podium: posts on footings, or a masonry plinth for the great palace ----
	if lvl >= 5:
		_h_loft(b, ghw * 2.0 + 0.1, d + gw + 0.24, ghw * 2.0, d + gw + 0.14, st - 0.05, cx, 0, cz + gw * 0.5, LIME, MB.PLASTER, 0.0, 0.0, 0.0, 0.1)
		b.box(ghw * 2.0 + 0.04, 0.05, d + gw + 0.18, cx, st - 0.05, cz + gw * 0.5, ROYAL, MB.GOLD)
		for k in 8:
			var ax := cx - ghw + 0.17 + (ghw * 2.0 - 0.34) * k / 7.0
			if absf(ax - cx) > 0.4:
				b.box(0.17, 0.22, 0.03, ax, 0.08, gf + 0.09, Color(0.3, 0.14, 0.1), MB.CARVE)
		for k in 4:
			b.box(0.03, 0.22, 0.19, cx + ghw + 0.035, 0.08, cz - 0.36 + k * 0.32, Color(0.3, 0.14, 0.1), MB.CARVE)
	else:
		for a in 7:
			_h_pile(b, cx - ghw + 0.08 + (ghw * 2.0 - 0.16) * a / 6.0, gf - 0.07, st, post)
		for a in 4:
			_h_pile(b, cx + ghw - 0.08, gf - 0.4 - a * 0.36, st, post)
			b.cyl(0.036, 0.04, st, cx - ghw + 0.4 + a * 0.7, 0, cz, post, MB.WOOD, 5)
	b.box(ghw * 2.0 + 0.06, 0.06, d + gw + 0.1, cx, st - 0.01, cz + gw * 0.5, WL, MB.WOOD)

	# ---- hall ----
	b.box(w, wh, d, cx, fy, cz, wall, MB.WOOD, Vector3.ZERO, 0.14)
	var old := _h_in(b, cx, fy, cz + d * 0.5)
	_h_facade(b, w, wh, 5, 2, post, wall.darkened(0.18), carve, paint, gold, true)
	b.base = old
	old = _h_in(b, cx + w * 0.5, fy, cz, PI * 0.5)
	_h_facade(b, d, wh, 3, -1, post, wall.darkened(0.18), carve, paint, gold)
	b.base = old

	# ---- gallery columns and balustrade ----
	for a in 7:
		if a != 3:
			_h_col(b, cx - ghw + 0.06 + (ghw * 2.0 - 0.12) * a / 6.0, fy, gf - 0.06, wh - 0.02, post, 0.026, ct, cm)
	for a in 3:
		_h_col(b, cx + ghw - 0.06, fy, gf - 0.5 - a * 0.42, wh - 0.02, post, 0.026, ct, cm)
	var panel := NOC if lvl == 1 else trim
	for s: float in [-1.0, 1.0]:
		_h_rail(b, cx + s * (ghw - 0.06), gf - 0.06, cx + s * 0.42, gf - 0.06, fy, 0.18, post, panel, 0.42)
	_h_rail(b, cx + ghw - 0.06, gf - 0.06, cx + ghw - 0.06, cz - d * 0.5, fy, 0.18, post, panel, 0.42)
	b.box(ghw * 2.0, 0.045, 0.045, cx, ry - 0.045, gf - 0.06, post, MB.WOOD)
	b.box(0.045, 0.045, d + gw, cx + ghw - 0.06, ry - 0.045, cz + gw * 0.5, post, MB.WOOD)

	# ---- roofs ----
	var top := ry
	if lvl == 1:
		_h_roof(b, w + 0.66, 0.84, d + 0.86, cx, ry, cz + 0.05, roof, false, 0.2, ro)
		_h_vent(b, cx, ry + 0.62, cz + 0.05, 0.8, 0.4, 0.2, 0.26, wall, roof, ro, trim)
	else:
		# broad skirt over the gallery, clerestory, then the high saddle roof
		var kw := w + 0.8
		var kd := d + 0.8
		_h_loft(b, kw, kd, w * 0.76, d * 0.54, 0.36, cx, ry, cz + 0.03, roof.darkened(0.06), _h_rm(), 0.25, 0.09, 0.065)
		_h_hips(b, kw, kd, w * 0.76, d * 0.54, 0.36, cx, ry, cz + 0.03, ro["cap"], ro["cmat"], 0.25, 0.09, 0.03)
		_h_fret(b, cx, ry - 0.06, cz + 0.03, kw - 0.04, kd - 0.04, 0.09, carve)
		b.box(w * 0.74, 0.3, d * 0.52, cx, ry + 0.3, cz + 0.03, wall.darkened(0.06), MB.WOOD)
		_h_clere(b, cx, ry + 0.38, cz + 0.03, w * 0.74, d * 0.52, 0.16, 7, carve, post)
		top = ry + 0.58
		var mo := ro.duplicate()
		mo["crest"] = [0, 0, 0, 0, 5, 9][lvl]
		_h_roof(b, w * 0.74 + 0.5, 0.5, d * 0.52 + 0.5, cx, top, cz + 0.03, roof, false, 0.2, mo)
	if lvl == 2:
		_h_vent(b, cx, top + 0.34, cz + 0.03, 0.62, 0.34, 0.2, 0.2, wall, roof, ro, trim)
	if lvl >= 3:
		# third tier
		var w3 := w * 0.38
		b.box(w3, 0.34, 0.32, cx, top + 0.2, cz + 0.03, wall.darkened(0.06), MB.WOOD)
		_h_clere(b, cx, top + 0.38, cz + 0.03, w3, 0.32, 0.12, 4, carve, post)
		_h_roof(b, w3 + 0.42, 0.34, 0.68, cx, top + 0.53, cz + 0.03, roof.lightened(0.04), false, 0.16, ro)
		if lvl < 5:
			_h_spire(b, cx, top + 0.88, cz + 0.03, 0.9 if lvl == 3 else 1.2)
	if lvl >= 5:
		# crowning tower with its own upswept pyramid and tall spire
		b.box(0.32, 0.3, 0.26, cx, top + 0.72, cz + 0.03, wall, MB.WOOD)
		_h_clere(b, cx, top + 0.88, cz + 0.03, 0.32, 0.26, 0.11, 2, carve, post)
		_h_limas(b, 0.66, 0.3, 0.6, cx, top + 1.0, cz + 0.03, roof.lightened(0.06), 0.06, {"flare": 0.09, "curve": 0.5, "cap": ROYAL, "cmat": MB.GOLD, "capr": 0.02})
		_h_spire(b, cx, top + 1.28, cz + 0.03, 1.5)
	if lvl >= 4:
		# the palace's signature row of front gables riding on the skirt
		for s: float in [-1.0, 1.0]:
			_h_roof(b, 0.86, 0.36, 0.56, cx + s * 0.82, ry + 0.07, cz + 0.52, roof.lightened(0.03), true, 0.12, ro)
			b.box(0.4, 0.05, 0.05, cx + s * 0.82, ry + 0.045, cz + 0.84, trim, MB.CARVE)
			if lvl >= 5:
				# upper pair of gables on the saddle roof
				_h_roof(b, 0.56, 0.27, 0.4, cx + s * 0.6, top + 0.05, cz + 0.32, roof.lightened(0.06), true, 0.1, ro)

	# ---- anjung: the ceremonial porch ----
	var pw := 0.84
	var pd := 0.54
	var pz := gf + pd * 0.5
	var ph := 0.66
	b.box(pw, 0.055, pd + 0.06, cx, st - 0.005, pz - 0.03, WL, MB.WOOD)
	if lvl >= 5:
		b.box(pw - 0.04, st - 0.01, pd, cx, 0, pz - 0.03, LIME, MB.PLASTER, Vector3.ZERO, 0.1)
	for s: float in [-1.0, 1.0]:
		if lvl < 5:
			_h_pile(b, cx + s * (pw * 0.5 - 0.06), gf + pd - 0.06, st, post)
		_h_col(b, cx + s * (pw * 0.5 - 0.05), fy, gf + pd - 0.06, ph, post, 0.034, ct, cm)
		_h_rail(b, cx + s * (pw * 0.5 - 0.05), gf + pd - 0.06, cx + s * (pw * 0.5 - 0.05), gf + 0.02, fy, 0.18, post, panel, 0.5)
	if lvl >= 3:
		b.box(pw - 0.12, 0.02, pd, cx, fy, pz, ROYAL if lvl < 5 else Color(0.7, 0.12, 0.14), MB.SONGKET)
	b.box(pw, 0.05, 0.05, cx, fy + ph, gf + pd - 0.06, post, MB.WOOD)
	_h_strip(b, PackedVector3Array([Vector3(cx - pw * 0.5, fy + ph, gf + pd - 0.03), Vector3(cx + pw * 0.5, fy + ph, gf + pd - 0.03)]), 0.09, Vector3(0, 0, 1), carve, MB.CARVE, 1.2)
	var pr := ro.duplicate()
	pr["inset"] = 0.1
	_h_roof(b, 1.24, 0.32 + 0.03 * lvl, pw + 0.36, cx, fy + ph + 0.05, gf + 0.12, roof.lightened(0.03), true, 0.12, pr)
	if lvl >= 3:
		# second porch tier with a royal crest
		var py := fy + ph + 0.05 + (0.32 + 0.03 * lvl) * 0.52
		b.box(0.34, 0.26, 0.9, cx, py, gf + 0.08, wall, MB.WOOD)
		_h_roof(b, 1.1, 0.27, 0.62, cx, py + 0.25, gf + 0.12, roof.lightened(0.06), true, 0.13, pr)
		b.cyl(0.075, 0.075, 0.02, cx, py + 0.09, gf + 0.53, ROYAL, MB.GOLD, 10, Vector3(PI * 0.5, 0, 0))
	_stairs(b, cx, gf + pd, 0.46 if lvl < 4 else 0.56, st, 4, lvl >= 2)

	# ---- wings ----
	if lvl >= 2:
		_h_wing(b, 3.5, 1.42, lvl, st - 0.07, wall, post, trim, carve, paint, roof, ro)
	if lvl >= 3:
		_h_wing(b, 0.5, 1.42, lvl, st - 0.07, wall, post, trim, carve, paint, roof, ro)

	# ---- lights under the eaves ----
	if lvl >= 3:
		for a in (4 if lvl < 5 else 6):
			var lx: float = [-0.62, 0.62, -1.02, 1.02, -0.36, 0.36][a]
			_h_lantern(b, cx + lx, ry - 0.09 if a < 4 else fy + ph - 0.02, gf + 0.1 if a < 4 else gf + pd + 0.03, 0.95, Color(1.0, 0.66, 0.26) if lvl < 5 or a > 3 else Color(1.0, 0.27, 0.15))
	_h_court(b, cx, lvl, gf + pd + 0.5, post, trim, roof)

## Post of the palace podium on its stone footing.
static func _h_pile(b: MB, x: float, z: float, st: float, col: Color) -> void:
	b.cyl(0.036, 0.042, st, x, 0, z, col, MB.WOOD, 6)
	b.box(0.13, 0.06, 0.13, x, 0, z, STONEC, MB.STONE)

## Small raised ridge tier that lets the hall breathe.
static func _h_vent(b: MB, x: float, y: float, z: float, w: float, d: float, h: float, rh: float, wall: Color, roof: Color, ro: Dictionary, trim: Color) -> void:
	b.box(w, h, d * 0.6, x, y, z, wall.darkened(0.2), MB.WOOD)
	_h_clere(b, x, y + h * 0.4, z, w, d * 0.6, h * 0.5, 4, trim, WD)
	_h_roof(b, w + 0.34, rh, d + 0.16, x, y + h, z, roof.lightened(0.04), false, 0.1, ro)

## Carved eave board under the front and right edges of a skirt roof, following its upswept corners.
static func _h_fret(b: MB, cx: float, y: float, cz: float, w: float, d: float, flare: float, col: Color) -> void:
	for f in 2:
		var ln := w if f == 0 else d
		var pts := PackedVector3Array()
		for k in 7:
			var u := k / 3.0 - 1.0
			var e := flare * pow(absf(u), 2.2)
			pts.append(Vector3(cx + u * ln * 0.5, y + e, cz + d * 0.5) if f == 0 else Vector3(cx + w * 0.5, y + e, cz + u * ln * 0.5))
		_h_strip(b, pts, 0.075, Vector3(0, 0, 1) if f == 0 else Vector3(1, 0, 0), col, MB.CARVE, 1.45)

## Band of glowing clerestory openings on the front and right faces of a w × d box.
static func _h_clere(b: MB, cx: float, y: float, cz: float, w: float, d: float, h: float, n: int, col: Color, post: Color) -> void:
	for f in 2:
		var ln := w if f == 0 else d
		var m := n if f == 0 else maxi(1, int(round(n * d / w)))
		var old := _h_in(b, cx + (w * 0.5 if f == 1 else 0.0), y, cz + (d * 0.5 if f == 0 else 0.0), PI * 0.5 * f)
		var bw := ln / m
		for k in m:
			var x := -ln * 0.5 + bw * (k + 0.5)
			_h_card(b, bw * 0.72, h, x, 0, 0.006, LAMPC, MB.GLOW, 1.0, 0.0)
			_h_card(b, 0.014, h, x - bw * 0.12, 0, 0.012, post, MB.WOOD)
			_h_card(b, 0.014, h, x + bw * 0.12, 0, 0.012, post, MB.WOOD)
		_h_card(b, ln, 0.028, 0, h, 0.012, col, MB.WOOD)
		_h_card(b, ln, 0.028, 0, -0.028, 0.012, col, MB.WOOD)
		b.base = old

## Side wing of the palace with its gable to the court; double-roofed from level 4.
static func _h_wing(b: MB, x: float, z: float, lvl: int, st: float, wall: Color, post: Color, trim: Color, carve: Color, paint: Color, roof: Color, ro: Dictionary) -> void:
	var w := 0.7
	var d := 0.94
	var h := 0.6
	var y := st + 0.05
	if lvl >= 5:
		b.box(w + 0.06, st, d + 0.06, x, 0, z, LIME, MB.PLASTER, Vector3.ZERO, 0.1)
		b.box(w + 0.1, 0.04, d + 0.1, x, st - 0.04, z, ROYAL, MB.GOLD)
	else:
		for k in 3:
			_h_pile(b, x + (k - 1) * (w * 0.5 - 0.06), z + d * 0.5 - 0.06, st, post)
			if k < 2:
				_h_pile(b, x + w * 0.5 - 0.06, z - d * 0.5 + 0.06 + k * 0.4, st, post)
	b.box(w + 0.1, 0.05, d + 0.1, x, st, z, WL, MB.WOOD)
	b.box(w, h, d, x, y, z, wall, MB.WOOD, Vector3.ZERO, 0.14)
	var old := _h_in(b, x, y, z + d * 0.5)
	_h_facade(b, w, h, 2, -1, post, wall.darkened(0.18), carve, paint, lvl >= 4)
	b.base = old
	if x > 2.0:
		old = _h_in(b, x + w * 0.5, y, z, PI * 0.5)
		_h_facade(b, d, h, 2, -1, post, wall.darkened(0.18), carve, paint, lvl >= 4)
		b.base = old
	var ry := y + h
	var wo := ro.duplicate()
	wo["inset"] = 0.12
	wo["capr"] = 0.036
	_h_roof(b, d + 0.42, 0.42, w + 0.34, x, ry + 0.02, z, roof.darkened(0.03), true, 0.12, wo)
	if lvl >= 4:
		b.box(0.3, 0.32, 0.5, x, ry + 0.2, z, wall.darkened(0.06), MB.WOOD)
		_h_clere(b, x, ry + 0.38, z, 0.3, 0.5, 0.11, 1, carve, post)
		_h_roof(b, 0.86, 0.3, 0.58, x, ry + 0.51, z, roof.lightened(0.04), true, 0.12, wo)
		if lvl >= 5:
			_h_spire(b, x, ry + 0.8, z, 1.0)

## Everything in front of the palace: path, banners, umbrellas, gong, drums, walls and gate, growing with the level.
static func _h_court(b: MB, cx: float, lvl: int, z0: float, post: Color, trim: Color, roof: Color) -> void:
	var paving := Color(0.84, 0.78, 0.66)
	if lvl == 1:
		for k in 4:
			b.cyl(0.13, 0.14, 0.02, cx + (0.05 if k % 2 == 0 else -0.06), 0, z0 + 0.1 + k * 0.27, STONEC, MB.STONE, 7)
	else:
		b.box(0.76 if lvl < 4 else 1.0, 0.025, 4.0 - z0 + 0.1, cx, 0, (4.0 + z0 - 0.1) * 0.5, paving, MB.STONE if lvl < 5 else MB.PLASTER)
		if lvl >= 5:
			# glazed inlay and the royal carpet
			for k in 8:
				for s: float in [-1.0, 1.0]:
					b.quad(0.1, 0.1, cx + s * 0.39, 0.03, z0 + 0.02 + k * 0.127, [Color(0.14, 0.46, 0.48), Color(0.8, 0.3, 0.2)][k % 2], MB.GLAZE)
			b.box(0.5, 0.034, 4.0 - z0 + 0.066, cx, 0, (4.0 + z0 - 0.054) * 0.5, Color(0.72, 0.1, 0.13), MB.SONGKET)
	if lvl >= 4:
		# paved court with a patterned brick field and lime edging
		b.box(3.7, 0.014, 1.3, cx, 0, 3.22, Color(0.8, 0.44, 0.32) if lvl == 5 else Color(0.8, 0.7, 0.54), MB.BRICK if lvl == 5 else MB.STONE)
		for s: float in [-1.0, 1.0]:
			b.box(0.04, 0.034, 1.1, cx + s * 0.52, 0, 3.4, LIME if lvl == 4 else ROYAL, MB.LIMEWASH if lvl == 4 else MB.GOLD)
	# banners and lamps by the stairs
	for s: float in [-1.0, 1.0]:
		Props.pelita(b, cx + s * (0.5 if lvl < 4 else 0.62), z0 + 0.16, 0.6)
		if lvl <= 2:
			Props.banner(b, cx + s * 0.72, 3.3, 1.2, ROYAL)
		else:
			_h_umbul(b, cx + s * 0.86, 3.62, 1.5 + 0.1 * (lvl - 3), ROYAL)
			_h_umbul(b, cx + s * 1.16, 3.62, 1.3 + 0.1 * (lvl - 3), RED)
		Props.tempayan(b, cx + s * 1.02, 0, 2.5, Color(0.5, 0.29, 0.18) if lvl < 3 else Color(0.16, 0.36, 0.62))
	_h_gong(b, 0.62 if lvl < 5 else 0.75, 2.72, post.darkened(0.1), 0.35)
	if lvl == 1:
		# village green: rice mortar, firewood, a flowering shrub's worth of jars
		Props.lesung(b, 3.3, 0, 2.7)
		Props.firewood(b, 3.68, 0, 1.6, PI * 0.5)
		Props.basket(b, 3.05, 0, 2.95, Color(0.96, 0.8, 0.36))
		Props.jar(b, 0.42, 0, 1.9, Color(0.72, 0.4, 0.26))
		Props.jar(b, 0.3, 0, 1.72, Color(0.5, 0.29, 0.18))
		Props.fence(b, 0.1, 3.88, 1.35, 3.88, 0.24, post)
		Props.fence(b, 2.65, 3.88, 3.88, 3.88, 0.24, post)
		return
	# royal umbrellas flanking the stairs
	for s: float in [-1.0, 1.0]:
		_h_payung(b, cx + s * (0.44 if lvl < 4 else 0.46), z0 - 0.12 + (0.0 if lvl < 5 else 0.5), 0.95 if lvl < 5 else 1.3, ROYAL, 1 if lvl < 4 else (2 if lvl == 4 else 3))
	if lvl == 2:
		Props.fence(b, 0.1, 3.88, 1.35, 3.88, 0.24, post)
		Props.fence(b, 2.65, 3.88, 3.88, 3.88, 0.24, post)
		Props.fence(b, 3.88, 3.88, 3.88, 2.3, 0.24, post)
		Props.lesung(b, 3.3, 0, 2.7)
		Props.firewood(b, 0.4, 0, 1.6, PI * 0.5)
		return
	# gate posts and court wall
	var lime := lvl >= 4
	for s: float in [-1.0, 1.0]:
		var gx := cx + s * 0.72
		b.box(0.17, 0.46, 0.17, gx, 0, 3.86, LIME if lime else STONEC, MB.PLASTER if lime else MB.STONE, Vector3.ZERO, 0.1)
		b.box(0.23, 0.04, 0.23, gx, 0.46, 3.86, trim, MB.LIMEWASH if lvl < 5 else MB.GOLD)
		_h_loft(b, 0.26, 0.26, 0.0, 0.0, 0.14, gx, 0.5, 3.86, roof if lvl < 5 else Color(0.7, 0.2, 0.14), _h_rm() if lvl < 5 else MB.TILE, 0.4, 0.03, 0.02)
		if lvl >= 5:
			_h_spire(b, gx, 0.62, 3.86, 0.6)
			# lamp niches in the gate posts
			_h_card(b, 0.08, 0.13, gx, 0.25, 3.95, LAMPC, MB.GLOW, 1.0, 0.0)
			b.box(0.012, 0.13, 0.08, gx + 0.084, 0.25, 3.86, LAMPC, MB.GLOW, Vector3.ZERO, 0.0)
		var ex := cx + s * 1.86
		if lime:
			_h_wall(b, gx + s * 0.09, 3.88, ex, 3.88, lvl)
		else:
			_h_rail(b, gx + s * 0.09, 3.88, ex, 3.88, 0.02, 0.24, post, trim, 0.4)
	if lime:
		_h_wall(b, 3.88, 3.9, 3.88, 2.2, lvl)
		for p: Vector2 in [Vector2(0.13, 3.87), Vector2(3.87, 3.87)]:
			b.box(0.16, 0.34, 0.16, p.x, 0, p.y, LIME, MB.PLASTER, Vector3.ZERO, 0.1)
			_h_loft(b, 0.23, 0.23, 0.0, 0.0, 0.12, p.x, 0.34, p.y, Color(0.72, 0.24, 0.16), MB.TILE, 0.4, 0.03, 0.015)
		# nobat: the royal drums under their own pavilion
		_h_nobat(b, 3.3, 3.05, lvl, post, trim, roof)
	else:
		_h_rail(b, 3.88, 3.88, 3.88, 2.2, 0.02, 0.24, post, trim, 0.4)
	for p: Vector2 in ([Vector2(1.24, 3.16), Vector2(2.7, 3.16)] if lvl >= 4 else []):
		Props.stone_lantern(b, p.x, 0, p.y)
	if lvl >= 5:
		# bronze cannon facing the gate, and clipped trees in glazed tubs
		_h_cannon(b, 0.72, 3.2, 0.35)
		for p: Vector2 in [Vector2(0.3, 2.3), Vector2(3.72, 2.32), Vector2(0.34, 3.6), Vector2(3.6, 3.66)]:
			_h_topiary(b, p.x, p.y)
	else:
		Props.plant_pot(b, 0.34, 0, 3.5, Color(0.16, 0.36, 0.62))
		Props.plant_pot(b, 3.6, 0, 3.6, Color(0.16, 0.36, 0.62))

## Low lime-washed court wall with a coping; pierced panels at the top level.
static func _h_wall(b: MB, x0: float, z0: float, x1: float, z1: float, lvl: int) -> void:
	var v := Vector2(x1 - x0, z1 - z0)
	var ln := v.length()
	var old := _h_in(b, (x0 + x1) * 0.5, 0, (z0 + z1) * 0.5, -atan2(v.y, v.x))
	b.box(ln, 0.2, 0.08, 0, 0, 0, LIME if lvl < 5 else Color(0.82, 0.42, 0.3), MB.PLASTER if lvl < 5 else MB.BRICK, Vector3.ZERO, 0.1)
	b.box(ln, 0.035, 0.12, 0, 0.2, 0, Color(0.74, 0.36, 0.24) if lvl < 5 else ROYAL, MB.CLAY if lvl < 5 else MB.GOLD)
	b.base = old

## Tall festival banner curving over at the tip (umbul-umbul).
static func _h_umbul(b: MB, x: float, z: float, h: float, col: Color) -> void:
	b.tube(PackedVector3Array([Vector3(x, 0, z), Vector3(x, h * 0.72, z), Vector3(x + 0.03, h * 0.93, z), Vector3(x + 0.14, h, z)]), 0.013, WL, MB.WOOD, 4, 0.007)
	b.box(0.09, 0.05, 0.09, x, 0, z, STONEC, MB.STONE)
	# One long cloth with two sides, sewn to the pole along one edge: it falls in folds, runs to a point, and the free edge has a hem.
	b.sway = 0.5
	var fabric := b.solid
	for side: float in [1.0, -1.0]:
		for row in 8:
			var v := row / 7.0
			for j in 4:
				var u := [0.0, 0.5, 0.86, 1.0][j] as float
				var phase := v * TAU * 1.6 + u * 1.9
				var p := Vector3(x + 0.01 + 0.13 * u, h * (0.9 - 0.62 * v) - (0.0 if row < 7 else 0.07 * (1.0 - absf(u * 2.0 - 1.0))), z + 0.011 * sin(phase) * u)
				var i := fabric.v.size()
				fabric.v.append(b.base * p)
				fabric.n.append((b.base.basis * (Vector3(-0.17 * sin(phase + 1.2) * u, 0, 1).normalized() * side)).normalized())
				fabric.c.append(Color(col.lightened(0.28) if j > 1 else col, 1.0 - b.sway * u))
				fabric.uv.append(Vector2(u * 0.13, v * h * 0.62) * 1.6)
				fabric.uv2.append(Vector2(MB.SONGKET, 0))
				if j > 0 and row > 0:
					b._face(fabric, i - 5, i - 1, i)
					b._face(fabric, i - 5, i, i - 4)
	b.sway = 0.0

## Pavilion sheltering the royal drums.
static func _h_nobat(b: MB, x: float, z: float, lvl: int, post: Color, trim: Color, roof: Color) -> void:
	b.box(0.74, 0.12, 0.66, x, 0, z, LIME, MB.PLASTER, Vector3.ZERO, 0.1)
	b.box(0.7, 0.012, 0.62, x, 0.12, z, Color(0.86, 0.7, 0.44), MB.PANDAN)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_h_col(b, x + sx * 0.31, 0.12, z + sz * 0.27, 0.5, post, 0.02, ROYAL, MB.GOLD)
	_h_limas(b, 0.98, 0.3, 0.9, x, 0.62, z, roof, 0.14, {"flare": 0.07, "capr": 0.022, "cap": roof.darkened(0.28) if lvl < 5 else ROYAL, "cmat": MB.THATCH if lvl < 5 else MB.GOLD})
	_h_fret(b, x, 0.58, z, 0.92, 0.84, 0.07, trim)
	_h_spire(b, x, 0.93, z, 0.8)
	for s: float in [-1.0, 1.0]:
		b.lathe(PackedVector2Array([Vector2(0.06, 0), Vector2(0.09, 0.08), Vector2(0.09, 0.18), Vector2(0.08, 0.2)]), x + s * 0.14, 0.13, z + 0.06, Color(0.7, 0.16, 0.12), MB.WOOD, 8)
		b.cyl(0.078, 0.078, 0.008, x + s * 0.14, 0.33, z + 0.06, Color(0.96, 0.9, 0.76), MB.LEATHER, 8)

## Little bronze cannon (lela) on a timber carriage.
static func _h_cannon(b: MB, x: float, z: float, ry: float) -> void:
	var old := _h_in(b, x, 0, z, ry)
	b.box(0.14, 0.07, 0.24, 0, 0.04, 0, WM, MB.WOOD)
	for s: float in [-1.0, 1.0]:
		b.cyl(0.055, 0.055, 0.025, s * 0.085 + 0.012, 0.055, 0.04, WD, MB.WOOD, 7, Vector3(0, 0, PI * 0.5))
	b.lathe(PackedVector2Array([Vector2(0.02, 0), Vector2(0.05, 0.03), Vector2(0.036, 0.26), Vector2(0.05, 0.31)]), 0, 0.13, -0.13, Color(0.7, 0.52, 0.24), MB.GOLD, 7, Vector3(PI * 0.5 - 0.12, 0, 0))
	b.base = old

## Clipped ornamental tree in a glazed tub.
static func _h_topiary(b: MB, x: float, z: float) -> void:
	b.cyl(0.085, 0.06, 0.12, x, 0, z, Color(0.14, 0.34, 0.62), MB.GLAZE, 7)
	b.cyl(0.014, 0.018, 0.16, x, 0.11, z, WD, MB.WOOD, 4)
	var own := RandomNumberGenerator.new()
	own.seed = int(x * 517.0) * 31 + int(z * 517.0) + 3
	var pal := [Color(0.13, 0.34, 0.17), Color(0.23, 0.5, 0.24), Color(0.42, 0.66, 0.32)]
	b.sway = 0.1
	var top := Bodies.enter(b)
	if top:
		Bodies.topiary(b.bodies, x, z)
	Props._mass(b, Vector3(x, 0.32, z), Vector3.ONE * 0.12, 20, 0.066, pal, 0.18, 0.56, own, 7)
	Props._mass(b, Vector3(x, 0.47, z), Vector3.ONE * 0.075, 11, 0.055, pal, 0.18, 0.56, own, 6)
	if top:
		Bodies.leave(b)
	b.sway = 0.0

# ---------- ships (bow toward +z) ----------

## Ship's hull lofted through stations [z, half width, keel y, rail y, deck y] from stern to bow.
## bands = [[height fraction, colour], ...] paints the planking from the waterline up.
static func _hull(b: MB, st: Array, bands: Array, rail: Color, deck: Color, rail_r := 0.022, keel_fraction := 0.42) -> void:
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
				row.append(Vector3(sx * float(s[1]) * lerpf(keel_fraction, 1.0, pow(f, 0.55)), lerpf(s[2], s[3], f), s[0]))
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

## A ship of Portugal, Holland or Britain, as it comes for a raid: a high-sterned hull with a row of gun ports, two
## masts of square sails, and its colours aloft. Portugal: the red cross on the main sail; Holland: orange, white
## and blue; Britain: the red ensign.
static func _warship(b: MB, who: String) -> void:
	var hull: Color = {"portugis": Color(0.3, 0.2, 0.14), "belanda": Color(0.25, 0.21, 0.16), "inggeris": Color(0.2, 0.18, 0.17)}[who]
	var band: Color = {"portugis": Color(0.62, 0.16, 0.14), "belanda": Color(0.2, 0.42, 0.34), "inggeris": Color(0.82, 0.66, 0.26)}[who]
	var st := [[-1.5, 0.34, 0.2, 0.92, 0.5], [-1.2, 0.42, 0.02, 0.84, 0.48], [-0.75, 0.47, -0.1, 0.6, 0.38], [-0.2, 0.49, -0.13, 0.5, 0.33], [0.4, 0.47, -0.13, 0.48, 0.32], [0.9, 0.38, -0.09, 0.52, 0.35], [1.25, 0.24, -0.01, 0.6, 0.41], [1.55, 0.06, 0.16, 0.7, 0.5]]
	_hull(b, st, [[0.3, Color(0.86, 0.82, 0.72)], [0.42, hull.darkened(0.3)], [0.7, hull], [0.84, band], [1.0, hull.lightened(0.08)]], WL, WL.darkened(0.15), 0.022)
	for s: float in [-1.0, 1.0]:   # gun ports, lids up, a muzzle in each
		for k in 4:
			var z := -0.72 + k * 0.42
			b.box(0.012, 0.085, 0.1, s * 0.475, 0.2, z, Color(0.1, 0.09, 0.09), MB.WOOD, Vector3(0, 0, s * -0.12), 0.0)
			b.tube(PackedVector3Array([Vector3(s * 0.44, 0.2, z), Vector3(s * 0.56, 0.205, z)]), 0.022, W_IRON.darkened(0.2), MB.IRON, 5)
			b.box(0.02, 0.012, 0.11, s * 0.5, 0.26, z, band.darkened(0.1), MB.WOOD, Vector3(0, 0, s * 0.5), 0.0)
	# stern castle with lit windows and a lantern, the beak and bowsprit forward
	_w_planks(b, -0.4, 0.4, -1.46, -0.78, 0.72, 6, true, WL, 0.03, 0.0)
	b.box(0.8, 0.3, 0.03, 0, 0.56, -1.5, band.darkened(0.2), MB.CARVE)
	for k in 4:
		b.box(0.11, 0.12, 0.014, -0.27 + k * 0.18, 0.6, -1.52, GLOWC, MB.GLOW, Vector3.ZERO, 0.0)
	_w_bar(b, Vector3(0, 0.74, -1.5), Vector3(0, 0.98, -1.56), 0.012, WD)
	b.sph(0.045, 0, 1.0, -1.56, GLOWC, MB.GLOW, Vector3(1, 1.3, 1), 6, 4)
	_w_bar(b, Vector3(0, 0.3, 1.4), Vector3(0, 0.62, 2.15), 0.03, WD, 5, 0.016)
	# masts, yards and sails
	var cream := Color(0.93, 0.89, 0.78)
	for m in 2:
		var z := 0.62 - m * 1.12
		var ht := 2.3 - m * 0.28
		_w_bar(b, Vector3(0, 0.2, z), Vector3(0, ht, z), 0.035, WD, 6, 0.018)
		b.base = Transform3D(Basis(Vector3.UP, 0.22), Vector3(0, 0, z)) * Transform3D(Basis.IDENTITY, Vector3(0, 0, -z))   # braced to the wind
		b.sway = 0.2
		for tier in 2:
			var y0 := 0.72 + tier * 0.74 - m * 0.06
			var y1 := y0 + (0.66 if tier == 0 else 0.5)
			var w0 := 0.62 - tier * 0.14
			var w1 := 0.5 - tier * 0.14
			_w_bar(b, Vector3(-w1 - 0.05, y1, z), Vector3(w1 + 0.05, y1, z), 0.016, WD, 4)
			var rows: Array = []
			for i in 4:
				var v := i / 3.0
				var row := PackedVector3Array()
				for j in 7:
					var u := j / 6.0
					var wd := lerpf(w1, w0, v)
					row.append(Vector3(lerpf(-wd, wd, u), lerpf(y1, y0, v), z + 0.02 + 0.17 * sin(u * PI) * sin(clampf(v + 0.12, 0.0, 1.0) * PI)))
				rows.append(row)
			_w_skin(b, rows, [cream, cream.darkened(0.06)], MB.LEAF, Vector3(0, 0, -60), Vector3(0, 0, -60))
			if who == "portugis" and tier == 0:   # the cross of the Order of Christ
				var yc := lerpf(y0, y1, 0.5)
				for q: Array in [[0.07, 0.36], [0.36, 0.07]]:
					_w_poly(b, PackedVector3Array([Vector3(-float(q[0]), yc - float(q[1]) * 0.5, z + 0.21), Vector3(float(q[0]), yc - float(q[1]) * 0.5, z + 0.21), Vector3(float(q[0]), yc + float(q[1]) * 0.5, z + 0.21), Vector3(-float(q[0]), yc + float(q[1]) * 0.5, z + 0.21)]), Color(0.78, 0.14, 0.12), MB.LEAF, Vector3(0, 0, 1))
		b.base = Transform3D.IDENTITY
		# the colours at the masthead
		var cols: Array = {"portugis": [Color(0.95, 0.93, 0.88), Color(0.78, 0.14, 0.12), Color(0.95, 0.93, 0.88)], "belanda": [Color(0.9, 0.45, 0.1), Color(0.95, 0.94, 0.9), Color(0.16, 0.26, 0.56)], "inggeris": [Color(0.78, 0.12, 0.14), Color(0.78, 0.12, 0.14), Color(0.78, 0.12, 0.14)]}[who]
		for k in 3:
			var fy := ht - 0.05 - k * 0.055
			_w_poly(b, PackedVector3Array([Vector3(0, fy, z), Vector3(0, fy, z - 0.36), Vector3(0, fy - 0.055, z - 0.36), Vector3(0, fy - 0.055, z)]), cols[k], MB.LEAF, Vector3(1, 0, 0))
		if who == "inggeris":   # the union in the corner of the ensign
			_w_poly(b, PackedVector3Array([Vector3(0.004, ht - 0.05, z), Vector3(0.004, ht - 0.05, z - 0.15), Vector3(0.004, ht - 0.13, z - 0.15), Vector3(0.004, ht - 0.13, z)]), Color(0.14, 0.2, 0.5), MB.LEAF, Vector3(1, 0, 0))
	b.sway = 0.0

static func _lanun_boat(b: MB) -> void:
	# pirate perahu: black lean hull, outriggers, a ragged tanja sail and a brass swivel gun
	var hull := Color(0.2, 0.17, 0.17)
	var st := [[-1.12, 0.05, 0.2, 0.6, 0.45], [-0.9, 0.17, 0.05, 0.44, 0.32], [-0.5, 0.27, -0.06, 0.33, 0.24], [0.0, 0.3, -0.08, 0.29, 0.2], [0.5, 0.26, -0.06, 0.31, 0.22], [0.88, 0.16, 0.04, 0.41, 0.31], [1.15, 0.03, 0.2, 0.58, 0.48]]
	_hull(b, st, [[0.42, hull.darkened(0.3)], [0.78, hull], [0.9, RED.darkened(0.15)], [1.0, hull.lightened(0.05)]], Color(0.42, 0.3, 0.2), Color(0.36, 0.27, 0.19), 0.018)
	b.tube(PackedVector3Array([Vector3(0, 0.3, 1.1), Vector3(0, 0.62, 1.2), Vector3(0, 0.78, 1.14)]), 0.028, RED.darkened(0.2), MB.WOOD, 5, 0.012)
	b.tube(PackedVector3Array([Vector3(0, 0.35, -1.08), Vector3(0, 0.72, -1.2), Vector3(0, 0.88, -1.1)]), 0.028, RED.darkened(0.2), MB.WOOD, 5, 0.012)
	_w_eyes(b, 0.2, 0.3, 0.8, 0.045, 0.4)
	for s: float in [-1.0, 1.0]:   # bamboo outriggers
		b.tube(PackedVector3Array([Vector3(s * 0.62, 0.1, -0.78), Vector3(s * 0.62, 0.04, -0.4), Vector3(s * 0.62, 0.04, 0.45), Vector3(s * 0.62, 0.11, 0.82)]), 0.03, BAMBOO.darkened(0.15), MB.BAMBOO, 5)
		for z: float in [-0.42, 0.4]:
			b.tube(PackedVector3Array([Vector3(0, 0.33, z), Vector3(s * 0.4, 0.29, z), Vector3(s * 0.62, 0.07, z)]), 0.015, WM, MB.WOOD, 4)
		for k in 3:   # raiders' shields on the rail
			_w_disc(b, Vector3(s * (0.3 - 0.015 * absf(k - 1.0)), 0.3, -0.3 + k * 0.24), Vector3(s, 0.1, 0), 0.075, [RED, Color(0.75, 0.6, 0.3), RED][k], MB.COL, 8)
			_w_disc(b, Vector3(s * (0.306 - 0.015 * absf(k - 1.0)), 0.3, -0.3 + k * 0.24), Vector3(s, 0.1, 0), 0.028, W_IRON.darkened(0.3), MB.IRON, 6)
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
	_w_bar(b, Vector3(0, 0.3, 0.78), Vector3(0, 0.46, 0.78), 0.018, W_IRON, 4, -1.0, MB.IRON)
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
	b.tube(PackedVector3Array([p0, p1]), r, col, mat, seg, r1, 0.2, caps or maxf(r1, r if r1 < 0.0 else 0.0) >= 0.02)   # (a post thick enough to look into has a top)

## Slack rope between two points.
static func _w_rope(b: MB, p0: Vector3, p1: Vector3, sag := 0.08, r := 0.007, col := W_ROPE) -> void:
	var pts := PackedVector3Array()
	for k in 5:
		var t := k / 4.0
		pts.append(p0.lerp(p1, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0))
	b.tube(pts, r, col, MB.ROPE, 3, -1.0, 0.2, false)

## Follow the four actual spans of _w_rope, including where they cross a fold in the line.
static func _w_knot(p0: Vector3, p1: Vector3, sag: float, t: float) -> Vector3:
	var a := floorf(t * 4.0) * 0.25
	var c := a + 0.25
	var dip := lerpf(a * (1.0 - a), c * (1.0 - c), (t - a) * 4.0)
	return p0.lerp(p1, t) - Vector3.UP * (4.0 * sag * dip)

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
	if (mat == MB.EARTH or mat == MB.TURF) and face == Vector3.UP:
		var box := Rect2(pts[0].x, pts[0].z, 0, 0)
		var line := PackedVector2Array()
		for p in pts:
			line.append(Vector2(p.x, p.z))
			box = box.expand(line[-1])
		if b._plot(box.size.x, box.size.y, pts[0].y, mat):   # the ground of a whole plot: with a worn edge
			b.soil(line, pts[0].y, col, mat)
			return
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
static func _w_log(b: MB, p0: Vector3, p1: Vector3, r: float, bark := W_BARK, wood := WL, both := true) -> void:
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
		_w_disc(b, p, dd, rr, wood.darkened(0.12), MB.WOOD, 7)
		_w_disc(b, p + dd * 0.004, dd, rr * 0.8, wood.lightened(0.16), MB.WOOD, 7)
		if r < 0.05:
			continue
		_w_disc(b, p + dd * 0.008, dd, rr * 0.5, wood.darkened(0.04), MB.WOOD, 6)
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
		if thick > 0.0 and mat == MB.THATCH:
			b.fringe(rows[0], thick, Vector3(0, 0, 1).rotated(Vector3.UP, s * PI * 0.5), col)
		elif thick > 0.0:
			var low := PackedVector3Array()
			for p: Vector3 in rows[0]:
				low.append(p - Vector3(0, thick, 0))
			_w_skin(b, [low, rows[0]], [col.darkened(0.5)], MB.edge_mat(mat), o, o + Vector3(0, 0.01, 0))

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

## Tuft of grass: a soft little cushion. (splay: how far its blades lean out)
static func _w_blades(b: MB, x: float, y: float, z: float, n: int, h: float, k: int, col := W_GRASS, spread := 0.05, splay := 0.8) -> void:
	var own := RandomNumberGenerator.new()
	own.seed = k * 131 + 7
	var still := b.sway
	b.sway = maxf(still, 0.5)
	var top := Bodies.enter(b)
	if top:
		Bodies.blades(b.bodies, x, y, z, n, h, k, spread)
	Green.cushion(b, Vector3(x, y, z), spread * 0.95, h * 1.08, n * 4, maxf(0.0065, h * 0.055), col.darkened(0.36), col.lightened(0.14), own, splay)
	if top:
		Bodies.leave(b)
	b.sway = still

## A fire of a few tongues, 0.25 x s high; `floor_y`: how high the ground under it lies, for its light.
static func _w_flame(b: MB, x: float, y: float, z: float, s := 1.0, floor_y := 0.014) -> void:
	b.flame(x, y - 0.01 * s, z, 0.085 * s, 0.3 * s, 4, 3 if s > 0.65 else 1, 0.62 * sqrt(s), floor_y)

## Campfire: ring of stones, crossed logs and flames.
static func _w_fire(b: MB, x: float, z: float, s := 1.0) -> void:
	b.cyl(0.15 * s, 0.15 * s, 0.012, x, 0.004, z, Color(0.24, 0.21, 0.19), MB.EARTH, 9)
	for k in 7:
		var a := TAU * k / 7.0
		b.cyl(0.028 * s, 0.048 * s, (0.05 + 0.02 * _w_h(k)) * s, x + cos(a) * 0.15 * s, 0, z + sin(a) * 0.15 * s, Color(0.6, 0.58, 0.54).darkened(0.2 * _w_h(k, 3)), MB.DRESSED, 5)
	for k in 3:
		var a := TAU * k / 3.0 + 0.4
		_w_bar(b, Vector3(x + cos(a) * 0.12 * s, 0.02, z + sin(a) * 0.12 * s), Vector3(x - cos(a) * 0.02, 0.1 * s, z - sin(a) * 0.02), 0.018 * s, W_BARK, 4, -1.0, MB.WOOD, true)
	b.flame(x, 0.02, z, 0.13 * s, 0.34 * s, 7, 5, 0.85 * s, 0.022)
	b.smoke(x + 0.02 * s, 0.03 + 0.17 * s, z, Smoke.HEARTH, 0.55 * s, 0.8)

## Fire basket on a pole.
static func _w_torch(b: MB, x: float, y: float, z: float, h := 0.6) -> void:
	_w_bar(b, Vector3(x, y, z), Vector3(x, y + h, z), 0.018, WD, 5)
	b.lathe(PackedVector2Array([Vector2(0.018, 0), Vector2(0.055, 0.03), Vector2(0.065, 0.08)]), x, y + h - 0.02, z, W_IRON, MB.IRON, 6)
	_w_flame(b, x, y + h + 0.035, z, 0.72)

## Hanging paper lantern; y is where it hangs from.
static func _w_lantern(b: MB, x: float, y: float, z: float, r := 0.05, col := Color(1.0, 0.36, 0.18)) -> void:
	_w_bar(b, Vector3(x, y, z), Vector3(x, y - 0.05, z), 0.005, WD, 3, -1.0, MB.WOOD)
	b.lathe(PackedVector2Array([Vector2(r * 0.45, 0), Vector2(r, r * 0.6), Vector2(r, r * 1.4), Vector2(r * 0.45, r * 2.0)]), x, y - 0.05 - r * 2.0, z, col, MB.GLOW, 7, Vector3.ZERO, 0.0)
	b.cyl(r * 0.4, r * 0.55, r * 0.25, x, y - 0.05, z, ROYAL, MB.GOLD, 6)
	b.cyl(0.004, r * 0.25, r * 1.1, x, y - 0.05 - r * 3.1, z, ROYAL, MB.GOLD, 4)

## Timber pile standing in the water, with a pale cut top and a rope lashing.
static func _w_pile(b: MB, x: float, z: float, y0: float, y1: float, r := 0.035, lash := false) -> void:
	b.cyl(r, r * 1.15, y1 - y0, x, y0, z, WD.lightened(0.06), MB.WOOD, 6, Vector3.ZERO, 0.5)
	_w_disc(b, Vector3(x, y1 + 0.004, z), Vector3.UP, r * 0.8, WL.lightened(0.05), MB.WOOD, 6)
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
	b.lathe(PackedVector2Array([Vector2(r, 0), Vector2(r * 0.86, r * 0.12), Vector2(r * 0.45, r * 0.24)]), x, y, z, col, MB.WOOD, 10, rot, 0.0)
	_w_disc(b, Vector3(x, y, z) + f * (r * 0.275), f, r * 0.42, ROYAL, MB.GOLD, 8)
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
		_w_bar(b, Vector3(s * r * 0.5, top, 0), Vector3(s * r * 0.5, top * 0.52 + r * 0.8, 0), 0.006, W_ROPE, 3, -1.0, MB.ROPE)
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
	b.box(0.022, h + 0.012, d + 0.012, x - w * 0.24, y, z, W_ROPE, MB.ROPE)
	b.box(0.022, h + 0.012, d + 0.012, x + w * 0.24, y, z, W_ROPE, MB.ROPE)

## Open sack heaped with spice or grain.
static func _w_opensack(b: MB, x: float, y: float, z: float, fill: Color, r := 0.085) -> void:
	b.lathe(PackedVector2Array([Vector2(r * 0.8, 0), Vector2(r * 1.05, r * 0.7), Vector2(r * 0.9, r * 1.35), Vector2(r * 1.08, r * 1.55)]), x, y, z, Color(0.82, 0.73, 0.54), MB.WEAVE, 7)
	b.cyl(0.004, r * 0.92, r * 0.6, x, y + r * 1.56, z, fill, MB.EARTH, 7)

## Round winnowing tray (nyiru) with something drying on it.
static func _w_tray(b: MB, x: float, y: float, z: float, r: float, fill: Color, tilt := 0.0) -> void:
	b.cyl(r, r * 0.88, 0.022, x, y, z, Color(0.82, 0.69, 0.44), MB.WEAVE, 10, Vector3(tilt, 0, 0))
	b.cyl(r * 0.6, r * 0.82, 0.018, x, y + 0.02, z + tilt * 0.02, fill, MB.EARTH, 9, Vector3(tilt, 0, 0))

## Conical sun hat (terendak).
static func _w_hat(b: MB, x: float, y: float, z: float, r := 0.1) -> void:
	b.cyl(0.004, r, r * 0.55, x, y, z, Color(0.88, 0.75, 0.47), MB.WEAVE, 9)

## A whole fish, s long: hanging by its tail from (x, y, z), or lying on its side with its tail at (x, y, z) and its
## nose toward +z. A rounded body, dark along the back and pale under the belly, a forked tail, fins and an eye.
## `dry` is how far it has dried in the sun (0 fresh from the net ... 1 salted and stiff): thinner, duller, browner.
const FISH_BODY := [[0.0, 0.03, 0.013], [0.16, 0.078, 0.034], [0.4, 0.128, 0.058], [0.64, 0.138, 0.062], [0.85, 0.096, 0.047], [1.0, 0.014, 0.012]]   # along the body, half its height, half its thickness
static func _w_fish(b: MB, x: float, y: float, z: float, s := 0.12, col := Color(0.7, 0.77, 0.83), flat_ := false, dry := 0.0) -> void:
	var al := Vector3(0, 0, 1) if flat_ else Vector3(0, -1, 0)            # tail to nose
	var up := Vector3(1, 0, 0) if flat_ else Vector3(0.7071, 0, -0.7071)  # belly to back
	var out := Vector3(0, 1, 0) if flat_ else Vector3(0.7071, 0, 0.7071)  # through its sides
	var thin := 1.0 - 0.45 * dry
	var o := Vector3(x, y + (0.06 * s * thin if flat_ else 0.0), z)
	var tail := 0.22 * s
	var len := 0.78 * s
	var back := col.darkened(0.38).lerp(Color(0.2, 0.26, 0.3), 0.35 * (1.0 - dry))
	var belly := col.lightened(0.5 - 0.2 * dry)
	var buf := b._buf(MB.SCALE)
	var i0 := buf.v.size()
	var seg := 6
	var fine := (0.62 + 0.2 * dry) / s   # about seven scales from back to belly, however large the fish
	for row: Array in FISH_BODY:
		for q in seg + 1:   # (from the belly round to the belly: the scales are cut there)
			var a := TAU * (float(q) / seg - 0.5)
			var h: float = row[1]
			var w: float = float(row[2]) * thin
			var pos := o + al * (tail + float(row[0]) * len) + up * (cos(a) * h * s) + out * (sin(a) * w * s)
			var nn := (up * (cos(a) / h) + out * (sin(a) / w)).normalized()
			var k := 0.5 - 0.5 * cos(a)   # 0 along the back, 1 under the belly
			var c := back.lerp(col, smoothstep(0.0, 0.4, k)).lerp(belly, smoothstep(0.45, 1.0, k))
			if float(row[0]) > 0.8:   # the head, a shade darker
				c = c.darkened(0.12)
			buf.v.append(b.base * pos); buf.n.append((b.base.basis * nn).normalized()); buf.c.append(b._shaded(c, 1.0))
			buf.uv.append(Vector2(a * 0.1, float(row[0]) * 0.78) * s * fine); buf.uv2.append(Vector2(MB.SCALE, 0))
	for r in FISH_BODY.size() - 1:
		for q in seg:
			var a0 := i0 + r * (seg + 1) + q
			b._face(buf, a0, a0 + 1, a0 + seg + 2)
			b._face(buf, a0, a0 + seg + 2, a0 + seg + 1)
	var fin := col.darkened(0.3).lerp(Color(0.45, 0.38, 0.28), 0.5 * dry)
	var at := func(t: float, h: float, side := 0.0) -> Vector3:   # a point of its outline: along the body, above its middle
		return o + al * (tail + t * len) + up * (h * s) + out * (side * s)
	# forked tail, back fin, belly fin
	_w_poly(b, PackedVector3Array([at.call(-0.13, 0.0), at.call(-0.28, -0.15), at.call(0.03, -0.028), at.call(0.03, 0.028), at.call(-0.28, 0.15)]), fin, MB.LEAF, out)
	_w_poly(b, PackedVector3Array([at.call(0.36, 0.11), at.call(0.47, 0.215), at.call(0.72, 0.12)]), fin, MB.LEAF, out)
	_w_poly(b, PackedVector3Array([at.call(0.3, -0.1), at.call(0.36, -0.17), at.call(0.5, -0.115)]), fin, MB.LEAF, out)
	for sd: float in [-1.0, 1.0]:   # gill and eye on each side
		var w := 0.05 * thin * sd
		_w_poly(b, PackedVector3Array([at.call(0.76, 0.085, w * 1.14), at.call(0.79, 0.0, w * 1.2), at.call(0.76, -0.085, w * 1.14), at.call(0.775, 0.0, w * 1.2)]), back.darkened(0.25), MB.COL, out * sd)
		_w_poly(b, PackedVector3Array([at.call(0.865, 0.062, w * 0.98), at.call(0.9, 0.04, w * 0.84), at.call(0.865, 0.018, w * 0.98), at.call(0.83, 0.04, w * 1.1)]), Color(0.08, 0.08, 0.09), MB.COL, out * sd)
	if not flat_:   # the cord through its tail
		_w_bar(b, Vector3(x, y + 0.012, z), o + al * (tail * 1.05), 0.0028, W_ROPE, 3, -1.0, MB.COL)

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
	var half := minf(s * 0.4 / p0.distance_to(p1), 0.45 / n)
	for k in n:
		var t := (k + 0.5) / n
		var left := _w_knot(p0, p1, sag, t - half)
		var right := _w_knot(p0, p1, sag, t + half)
		var face := (right - left).cross(Vector3.UP).normalized()
		var tip := (left + right) * 0.5 - Vector3.UP * s + face * (0.1 * s * sin(k * 2.4))
		var start := b.leaf.v.size()
		_w_poly(b, PackedVector3Array([left, right, tip]), cols[k % cols.size()], MB.LEAF, face)
		b.leaf.c[start].a = 1.0
		b.leaf.c[start + 1].a = 1.0
		b.leaf.c[start + 2].a = 1.0 - 3.5 * s

## Swallow-tailed pennant streaming from a pole top toward dir.
static func _w_pennant(b: MB, x: float, y: float, z: float, dir: Vector3, ln: float, h: float, col: Color, trim := ROYAL) -> void:
	var start := b.leaf.v.size()
	var o := Vector3(x, y, z)
	var f := dir.cross(Vector3.UP).normalized()
	var u := Vector3(0, h, 0)
	var wave := f * h * 0.3
	_w_poly(b, PackedVector3Array([o, o + dir * ln * 0.5 - u * 0.08 + wave, o + dir * ln * 0.5 - u * 0.86 + wave, o - u]), col, MB.LEAF, f)
	_w_poly(b, PackedVector3Array([o + dir * ln * 0.5 - u * 0.08 + wave, o + dir * ln - u * 0.05, o + dir * ln * 0.78 - u * 0.47, o + dir * ln * 0.5 - u * 0.5 + wave]), col, MB.LEAF, f)
	_w_poly(b, PackedVector3Array([o + dir * ln * 0.5 - u * 0.5 + wave, o + dir * ln * 0.78 - u * 0.47, o + dir * ln - u * 0.9, o + dir * ln * 0.5 - u * 0.86 + wave]), col, MB.LEAF, f)
	_w_poly(b, PackedVector3Array([o + f * 0.004, o + dir * ln * 0.09 + f * 0.004, o + dir * ln * 0.09 - u + f * 0.004, o - u + f * 0.004]), trim, MB.LEAF, f)
	# The hoist is lashed to the pole. The tips fly furthest.
	var axis := b.base.basis * (dir * ln)
	for k in range(start, b.leaf.v.size()):
		var along := (b.leaf.v[k] - b.base * o).dot(axis) / axis.length_squared()
		b.leaf.c[k].a = 1.0 - 0.72 * smoothstep(0.08, 1.0, along)

## White egret; pecking bends the neck to the ground.
static func _w_egret(b: MB, x: float, y: float, z: float, ry: float, peck := false, s := 1.0) -> void:
	b.at(x, y, z, ry, s)
	var from := 0
	var w := Color(0.98, 0.98, 0.95)
	for sx: float in [-0.015, 0.015]:
		_w_bar(b, Vector3(sx, 0, 0), Vector3(sx, 0.12, -0.01), 0.005, Color(0.25, 0.23, 0.2), 3, -1.0, MB.COL)
	from = b.mark()
	b.sph(0.045, 0, 0.145, -0.01, w, MB.FEATHER, Vector3(0.75, 0.8, 1.5), 6, 4)
	Coat.lay(b, from, 2.4)
	var skull := Vector3(0, 0.05, 0.14) if peck else Vector3(0, 0.285, 0.075)
	from = b.mark()
	b.sph(0.020, skull.x, skull.y, skull.z, w, MB.FEATHER, Vector3(0.87, 1, 1.13), 8, 5)
	Coat.lay(b, from, 3.8)   # (small feathers on the head and the neck)
	for side: float in [-1.0, 1.0]:
		b.sph(0.004, side * 0.016, skull.y + 0.004, skull.z + 0.006, Color(0.06, 0.045, 0.02), MB.COL, Vector3.ONE, 5, 3)
		from = b.mark()
		b.sph(0.023, side * 0.023, 0.15, -0.022, Color(0.86, 0.89, 0.92), MB.FEATHER, Vector3(0.67, 1.1, 2.5), 8, 5)
		Coat.lay(b, from, 2.4)
	if peck:
		from = b.mark()
		b.tube(PackedVector3Array([Vector3(0, 0.15, 0.04), Vector3(0, 0.17, 0.09), Vector3(0, 0.1, 0.13), Vector3(0, 0.05, 0.14)]), 0.014, w, MB.FEATHER, 4, 0.012)
		b.pattern(from, 3.8)
		_w_bar(b, Vector3(0, 0.05, 0.14), Vector3(0, 0.0, 0.16), 0.009, Color(0.95, 0.72, 0.2), 3, 0.001, MB.COL)
	else:
		from = b.mark()
		b.tube(PackedVector3Array([Vector3(0, 0.15, 0.04), Vector3(0, 0.2, 0.075), Vector3(0, 0.25, 0.05), Vector3(0, 0.285, 0.075)]), 0.014, w, MB.FEATHER, 4, 0.013)
		b.pattern(from, 3.8)
		_w_bar(b, Vector3(0, 0.285, 0.075), Vector3(0, 0.275, 0.14), 0.009, Color(0.95, 0.72, 0.2), 3, 0.001, MB.COL)
	b.reset()

## Duck paddling (y = water level).
static func _w_duck(b: MB, x: float, y: float, z: float, ry: float, col: Color, head := Color(0.12, 0.4, 0.26)) -> void:
	b.at(x, y, z, ry)
	var from := 0
	from = b.mark()
	b.sph(0.05, 0, 0.018, 0, col, MB.FEATHER, Vector3(0.8, 0.7, 1.35), 6, 4)
	Coat.lay(b, from, 2.4)
	from = b.mark()
	b.sph(0.027, 0, 0.075, 0.05, head, MB.FEATHER, Vector3.ONE, 5, 3)
	Coat.lay(b, from, 3.8)
	b.box(0.018, 0.01, 0.03, 0, 0.066, 0.083, Color(0.95, 0.66, 0.15))
	b.reset()

## Little goat: deep chest and lean rump, legs with knees and hooves, a long face with a pale muzzle, drooping ears,
## horns swept back, a beard, a bell on a cord and its tail in the air.
static func _w_goat(b: MB, x: float, z: float, ry: float, col: Color, s := 1.0) -> void:
	b.at(x, 0, z, ry, s)
	var from := 0
	var dark := col.darkened(0.3)
	var horn := Color(0.36, 0.31, 0.26)
	from = b.mark()
	b.sph(0.088, 0, 0.212, 0.05, col, MB.FUR, Vector3(0.8, 0.95, 1.0), 7, 5)                       # chest
	Coat.lay(b, from, 2.0)
	from = b.mark()
	b.sph(0.092, 0, 0.2, -0.01, col, MB.FUR, Vector3(0.84, 0.86, 1.3), 7, 5)                       # barrel
	Coat.lay(b, from, 2.0)
	from = b.mark()
	b.sph(0.08, 0, 0.212, -0.085, col.darkened(0.08), MB.FUR, Vector3(0.8, 0.88, 1.0), 7, 5)       # rump
	Coat.lay(b, from, 2.0)
	from = b.mark()
	b.sph(0.07, 0, 0.262, -0.02, dark.lerp(col, 0.45), MB.FUR, Vector3(0.62, 0.35, 1.5), 6, 4)     # the darker stripe down its back
	Coat.lay(b, from, 2.0)
	from = b.mark()
	b.tube(PackedVector3Array([Vector3(0, 0.235, 0.1), Vector3(0, 0.3, 0.15), Vector3(0, 0.345, 0.172)]), 0.046, col, MB.FUR, 6, 0.033, 0.2, false)
	b.pattern(from, 2.0, false, true)
	from = b.mark()
	b.sph(0.043, 0, 0.356, 0.182, col.lightened(0.04), MB.FUR, Vector3(0.84, 0.9, 1.05), 7, 5)     # skull
	Coat.lay(b, from, 2.0)
	from = b.mark()
	b.tube(PackedVector3Array([Vector3(0, 0.352, 0.2), Vector3(0, 0.338, 0.245), Vector3(0, 0.328, 0.272)]), 0.033, col.lightened(0.14), MB.FUR, 6, 0.019, 0.2, true)
	b.pattern(from, 2.0, false, true)
	b.sph(0.011, 0, 0.33, 0.274, Color(0.2, 0.16, 0.14), MB.COL, Vector3(1.3, 0.8, 0.7), 5, 3)     # nose
	for sx: float in [-1.0, 1.0]:
		b.sph(0.0065, sx * 0.031, 0.366, 0.205, Color(0.1, 0.07, 0.04), MB.COL, Vector3.ONE, 5, 3)
		# front leg with a knee, hind leg with a hock; dark hooves
		from = b.mark()
		b.tube(PackedVector3Array([Vector3(sx * 0.045, 0.18, 0.072), Vector3(sx * 0.045, 0.092, 0.08), Vector3(sx * 0.045, 0.02, 0.07)]), 0.021, col.darkened(0.06), MB.FUR, 5, 0.012, 0.2, false)
		b.pattern(from, 2.0)
		from = b.mark()
		b.tube(PackedVector3Array([Vector3(sx * 0.045, 0.19, -0.09), Vector3(sx * 0.045, 0.105, -0.112), Vector3(sx * 0.045, 0.02, -0.09)]), 0.026, col.darkened(0.12), MB.FUR, 5, 0.012, 0.2, false)
		b.pattern(from, 2.0)
		for hz: float in [0.07, -0.09]:
			b.cyl(0.012, 0.016, 0.022, sx * 0.045, 0, hz + 0.003, Color(0.17, 0.14, 0.12), MB.CLAY, 5)
		b.tube(PackedVector3Array([Vector3(sx * 0.018, 0.388, 0.168), Vector3(sx * 0.03, 0.432, 0.15), Vector3(sx * 0.042, 0.448, 0.112), Vector3(sx * 0.05, 0.436, 0.082)]), 0.012, horn, MB.CLAY, 4, 0.003, 0.2, true)
		_w_poly(b, PackedVector3Array([Vector3(sx * 0.03, 0.368, 0.166), Vector3(sx * 0.078, 0.36, 0.15), Vector3(sx * 0.1, 0.326, 0.156), Vector3(sx * 0.066, 0.336, 0.172)]), dark.lerp(col, 0.3), MB.LEAF, Vector3(sx * 0.3, 1, 0.5))
	_w_bar(b, Vector3(0, 0.322, 0.232), Vector3(0, 0.262, 0.226), 0.013, LIME, 4, 0.002, MB.HAIR)   # beard
	b.torus(0.036, 0.0045, 0, 0.286, 0.142, Color(0.62, 0.2, 0.16), MB.ROPE, 8, 3, Vector3(0.9, 0, 0))
	b.sph(0.012, 0, 0.243, 0.158, Color(0.86, 0.66, 0.24), MB.GOLD, Vector3(1, 1.1, 1), 5, 3)      # bell
	from = b.mark()
	b.tube(PackedVector3Array([Vector3(0, 0.25, -0.15), Vector3(0, 0.285, -0.175), Vector3(0, 0.31, -0.168)]), 0.013, dark, MB.FUR, 4, 0.005, 0.2, true)
	b.pattern(from, 2.0)
	b.reset()


## Bamboo fence with a woven infill panel and posts.
static func _w_wattle(b: MB, p0: Vector2, p1: Vector2, h := 0.24, col := BAMBOO) -> void:
	var d := p1 - p0
	var ln := d.length()
	var n := maxi(1, int(round(ln / 0.45)))
	b.box(ln, h * 0.62, 0.016, (p0.x + p1.x) * 0.5, h * 0.14, (p0.y + p1.y) * 0.5, col.darkened(0.12), MB.PANDAN, Vector3(0, -atan2(d.y, d.x), 0), 0.3)
	_w_bar(b, Vector3(p0.x, h * 0.86, p0.y), Vector3(p1.x, h * 0.86, p1.y), 0.014, col.lightened(0.08), 4, -1.0, MB.BAMBOO)
	for k in n + 1:
		var p := p0 + d * k / n
		b.cyl(0.017, 0.021, h + 0.05 + 0.03 * _w_h(k, 21), p.x, 0, p.y, col.darkened(0.25), MB.WOOD, 5)

## Small wooden river boat pointing along +z, waterline at y = 0.03.
static func _w_boat(b: MB, col := Color(0.5, 0.34, 0.22), rail := WL, ln := 1.0, wd := 0.34) -> void:
	var st := []
	for k in 13:
		var t := k / 12.0
		var e := absf(t * 2.0 - 1.0)
		st.append([(t - 0.5) * 1.35 * ln, wd * 0.5 * pow(maxf(0.0, 1.0 - pow(e, 2.6)), 0.7) + 0.012, -0.05 + 0.08 * e * e, 0.11 + 0.13 * pow(e, 2.5), 0.055 + 0.1 * pow(e, 3.0)])
	_hull(b, st, [[0.45, col.darkened(0.28)], [0.76, col], [0.86, rail.lightened(0.1)], [1.0, col.darkened(0.1)]], rail, col.darkened(0.3), 0.012)
	# End posts close the stems where the two gunwales turn up.
	for side: float in [-1.0, 1.0]:
		_w_bar(b, Vector3(0, 0.023, side * 0.675 * ln), Vector3(0, 0.263, side * 0.675 * ln), 0.015, rail, 7, 0.019, MB.WOOD, true)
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

## A leaf folded along its midrib: its stalk at p, growing along d and drooping by `drop`, sd to either side.
## `heart` rounds two lobes back past the stalk (pepper, betel, yam).
static func _w_leaf(b: MB, p: Vector3, d: Vector3, sd: Vector3, ln: float, drop: float, col: Color, heart := false) -> void:
	var tip := p + d * ln - Vector3(0, drop, 0)
	var up := (d + Vector3(0, 0.9, 0)).normalized()
	for s: float in [-1.0, 1.0]:
		var a := p.lerp(tip, -0.1 if heart else 0.18) + sd * s * (0.8 if heart else 0.62) + up * ln * 0.06
		var c := p.lerp(tip, 0.42) + sd * s + up * ln * 0.1
		_w_poly(b, PackedVector3Array([p, a, c, tip]), col if s < 0.0 else col.darkened(0.16), MB.LEAF, (up + sd.normalized() * s * 0.55).normalized())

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
		_w_leaf(b, p + Vector3(0, 0.03, 0), d, sd * 0.95, 0.09, 0.085, c, true)
	for i in 7:   # the pepper hangs in thin strings of berries: green, yellowing, then red when ripe
		var a := i * 1.9 + k * 0.7
		var p := Vector3(x + cos(a) * 0.125, 0.2 + h * 0.62 * _w_h(k + i, 6), z + sin(a) * 0.125)
		if fruit_at(p):
			continue
		var ripe: Color = [Color(0.42, 0.62, 0.2), Color(0.8, 0.22, 0.12), Color(0.55, 0.72, 0.25), Color(0.42, 0.62, 0.2), Color(0.86, 0.5, 0.16)][i % 5]
		_w_bar(b, p, p - Vector3(0, 0.11, 0), 0.0085, ripe, 4, 0.0045, MB.PEEL)
		_w_bar(b, p + Vector3(0, 0.012, 0), p, 0.0025, g.darkened(0.2), 3, -1.0, MB.COL)
	b.sway = 0.0

## Nutmeg or clove sapling: rounded crown with fruit or buds.
static func _w_spice_tree(b: MB, x: float, z: float, h: float, k: int, fruit: Color) -> void:
	_w_bar(b, Vector3(x, 0, z), Vector3(x + 0.02, h * 0.6, z), 0.035, W_BARK, 6, 0.022)
	b.sway = 0.3
	for q: Array in [[0.0, 0.62, 0.0, 0.24], [0.1, 0.5, 0.1, 0.17], [-0.12, 0.52, 0.05, 0.16], [0.02, 0.85, -0.02, 0.17]]:
		b.sph(q[3] * h * 1.3, x + float(q[0]), float(q[1]) * h + 0.06, z + float(q[2]), Color(0.26, 0.47, 0.2).lightened(0.1 * float(q[1])), MB.LEAF, Vector3(1, 0.85, 1), 7, 5, 0.3, k, 0.45)
	for i in 34:
		var a := i * 2.4
		var t := (i + 0.5) / 34.0
		var d := Vector3(cos(a), 0, sin(a))
		var p := Vector3(x, h * (0.45 + 0.62 * t), z) + d * h * (0.3 * sqrt(maxf(0.0, 1.0 - pow(absf(t * 2.0 - 0.8), 2.2) * 0.6)))
		var sd := Vector3(-sin(a), 0, cos(a)) * 0.045
		_w_leaf(b, p - d * 0.05 + Vector3(0, 0.03, 0), d, sd * 0.8, 0.13, 0.08, Color(0.3, 0.52, 0.22).lightened(0.25 * _w_h(i, k)))
	for i in 9:
		var a := i * 2.4
		var r := 0.3 * h
		b.sph(0.026, x + cos(a) * r, h * (0.5 + 0.35 * _w_h(i, k)), z + sin(a) * r, fruit, MB.PEEL, Vector3(1, 1.15, 1), 5, 3)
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
		b.box(s * 0.95 if along_x else ww, hh, ww if along_x else s * 0.95, lerpf(x0, x1, t), y, lerpf(z0, z1, t), c, MB.PLASTER if y > 0.0 else MB.DRESSED)

## Iron anchor lying on its side.
static func _w_anchor(b: MB, x: float, y: float, z: float, ry: float, s := 1.0) -> void:
	var keep := b.base
	b.base = keep * Transform3D(Basis(Vector3.UP, ry).scaled(Vector3(s, s, s)), Vector3(x, y, z))
	var c := W_IRON.darkened(0.25)
	_w_bar(b, Vector3(0, 0.03, -0.24), Vector3(0, 0.03, 0.22), 0.022, c, 5, -1.0, MB.COL, true)
	b.tube(PackedVector3Array([Vector3(-0.17, 0.03, 0.08), Vector3(-0.12, 0.03, 0.19), Vector3(0, 0.03, 0.24), Vector3(0.12, 0.03, 0.19), Vector3(0.17, 0.03, 0.08)]), 0.02, c, MB.IRON, 5)
	for sx: float in [-1.0, 1.0]:
		_w_poly(b, PackedVector3Array([Vector3(sx * 0.21, 0.04, 0.12), Vector3(sx * 0.17, 0.04, 0.01), Vector3(sx * 0.11, 0.04, 0.1)]), c, MB.LEAF, Vector3(0, 1, 0))
	_w_bar(b, Vector3(-0.12, 0.035, -0.17), Vector3(0.12, 0.035, -0.17), 0.018, WM, 5, -1.0, MB.WOOD, true)
	b.torus(0.04, 0.009, 0, 0.03, -0.28, c, MB.IRON, 8, 3)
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
		b.tube(row, 0.018 if k in [0, n] else 0.011, BAMBOO if k % n else WL, MB.BAMBOO, 3, -1.0, 0.2, false)
	b.sway = 0.0
	for k in range(0, n, 2):   # sheets gathered aft
		var p: Vector3 = f.call(1.0, float(k) / n, 0.0)
		_w_bar(b, p, Vector3(0.0, y - 0.1, z - w * 0.8), 0.004, W_ROPE, 3, -1.0, MB.ROPE)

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
			pass   # levels are built in place, see ModelsPen
		"kebun":
			pass   # levels are built in place, see _kebun
		"gelanggang":
			pass   # levels are built in place, see _gelanggang
		"menara":
			pass   # levels are built in place, see _menara
		"gudang":
			pass   # levels are built in place, see _gudang
		"kedai":
			pass   # levels are built in place, see _kedai
		"pelabuhan":
			pass   # levels are built in place, see _pelabuhan
		"perigi":
			pass   # levels are built in place, see _perigi
		"pelita":
			pass   # levels are built in place, see _h_lamp
		"kelapa":
			pass   # levels are built in place, see _h_kelapa
		"taman":
			pass   # levels are built in place, see _taman

# ---------- the communities: places of worship and trade houses ----------

const C_WHITE := Color(0.96, 0.93, 0.85)
const C_GREEN := Color(0.16, 0.5, 0.36)     # glazed roof tiles
const C_TERRA := Color(0.8, 0.37, 0.2)
const C_MARI := Color(1.0, 0.56, 0.08)      # marigold
const C_OXIDE := Color(0.66, 0.25, 0.17)    # red oxide floor
const C_BRONZE := Color(0.62, 0.46, 0.22)
const C_JOY := [Color(0.16, 0.62, 0.66), Color(0.95, 0.42, 0.5), Color(0.98, 0.74, 0.2), Color(0.3, 0.5, 0.82), Color(0.94, 0.5, 0.2), Color(0.36, 0.66, 0.36)]

## Round-headed panel facing +z in the current frame: lamplit openings, niches, doors.
static func _c_arch(b: MB, w: float, h: float, x: float, y: float, z: float, col: Color, mat := MB.COL, seg := 6) -> void:
	var s := b._buf(mat)
	var i0 := s.v.size()
	var nn := (b.base.basis * Vector3(0, 0, 1)).normalized()
	var r := w * 0.5
	var pts := PackedVector2Array([Vector2(-r, 0), Vector2(r, 0)])
	for k in seg + 1:
		var a := PI * k / seg
		pts.append(Vector2(cos(a) * r, h - r + sin(a) * r))
	for p in pts:
		s.v.append(b.base * Vector3(x + p.x, y + p.y, z)); s.n.append(nn)
		s.c.append(b._shaded(col, 0.86 + 0.14 * p.y / h)); s.uv.append(Vector2(p.x + r, p.y)); s.uv2.append(Vector2(mat, 0))
	for k in range(1, pts.size() - 1):
		b._face(s, i0, i0 + k, i0 + k + 1)

## Raised moulding round such a panel.
static func _c_archrim(b: MB, w: float, h: float, x: float, y: float, z: float, r: float, col: Color, mat := MB.COL) -> void:
	var pts := PackedVector3Array([Vector3(x + w * 0.5, y, z)])
	for k in 7:
		var a := PI * k / 6.0
		pts.append(Vector3(x + cos(a) * w * 0.5, y + h - w * 0.5 + sin(a) * w * 0.5, z))
	pts.append(Vector3(x - w * 0.5, y, z))
	b.tube(pts, r, col, mat, 4, -1.0, 0.1, false)

## Arched window with a moulding, a pierced screen in its foot and a pair of open shutters.
static func _c_archwin(b: MB, x: float, y: float, z: float, w: float, h: float, rim: Color, shut: Color, rmat := MB.COL) -> void:
	_c_arch(b, w, h, x, y, z + 0.006, LAMPC, MB.GLOW)
	_h_card(b, w, h * 0.34, x, y, z + 0.012, rim.lerp(WL, 0.4), MB.CARVE, 1.4)
	_h_card(b, 0.012, h - 0.02, x, y, z + 0.017, WD, MB.WOOD)
	_c_archrim(b, w, h, x, y, z + 0.008, 0.014, rim, rmat)
	b.box(w + 0.07, 0.022, 0.04, x, y - 0.022, z + 0.015, rim, rmat)
	if shut.r >= 0.0:
		for s: float in [-1.0, 1.0]:
			b.box(w * 0.48, h - w * 0.42, 0.014, x + s * w * 0.7, y, z + 0.03, shut, MB.WOOD, Vector3(0, -s * 0.45, 0))

## Low compound wall centred at (x, z), seen from +z (or +x when face_x).
## kind: 0 limewashed with a coping, 1 Chinese wall under a little tile roof, 2 temple wall in red and white stripes.
static func _c_wall(b: MB, x: float, z: float, ln: float, face_x: bool, h: float, kind: int, wall: Color, cap: Color, gold := false) -> void:
	var old := _h_in(b, x, 0, z, PI * 0.5 if face_x else 0.0)
	b.box(ln + 0.008, 0.06, 0.138, 0, 0, 0, STONEC, MB.DRESSED)   # (the foot stands out a little on every side)
	b.box(ln, h, 0.085, 0, 0, 0, wall, MB.PLASTER, Vector3.ZERO, 0.1)
	var n := maxi(2, int(round(ln / 0.3)))
	match kind:
		0:
			b.box(ln + 0.02, 0.03, 0.13, 0, h, 0, cap, MB.GLAZE if gold else MB.LIMEWASH)
			for k in n:   # pierced panels
				_h_card(b, ln / n - 0.1, h * 0.45, -ln * 0.5 + ln * (k + 0.5) / n, h * 0.36, 0.048, cap if not gold else ROYAL, MB.CARVE, 1.6)
		1:
			b.gable(ln + 0.03, 0.075, 0.2, 0, h, 0, cap, false, 0.0, MB.TILE, wall, true)
			b.box(ln + 0.04, 0.026, 0.035, 0, h + 0.066, 0, cap.darkened(0.25), MB.CLAY)
			_h_card(b, ln, 0.035, 0, h - 0.05, 0.048, C_WHITE if not gold else ROYAL, MB.CARVE, 2.4)
			for k in range(0, n, 2):   # fretted openings
				_h_card(b, 0.13, 0.13, -ln * 0.5 + ln * (k + 0.5) / n, h * 0.36, 0.049, C_GREEN.lightened(0.15), MB.CARVE, 1.7)
		2:
			var m := maxi(2, int(round(ln / 0.075)))
			for k in range(0, m, 2):
				_h_card(b, ln / m, h * 0.82, -ln * 0.5 + ln * (k + 0.5) / m, 0.03, 0.049, Color(0.74, 0.2, 0.14), MB.LIMEWASH)
			b.box(ln + 0.02, 0.03, 0.12, 0, h, 0, cap, MB.LIMEWASH)
			if gold:
				for k in n:   # row of lotus buds along the coping
					b.lathe(PackedVector2Array([Vector2(0.03, 0), Vector2(0.042, 0.03), Vector2(0.004, 0.075)]), -ln * 0.5 + ln * (k + 0.5) / n, h + 0.03, 0, C_JOY[k % 6], MB.LIMEWASH, 5)
	b.base = old

## Two-tone square paving over a court.
static func _c_paving(b: MB, x0: float, z0: float, x1: float, z1: float, n: int, col: Color, alt: Color, y := 0.03) -> void:
	b.box(x1 - x0, y, z1 - z0, (x0 + x1) * 0.5, 0, (z0 + z1) * 0.5, col, MB.DRESSED, Vector3.ZERO, 0.2)
	var s := (x1 - x0) / n
	var m := maxi(1, int(round((z1 - z0) / s)))
	var t := (z1 - z0) / m
	for i in n:
		for j in m:
			if (i + j) % 2 == 0:
				b.quad(s, t, x0 + s * (i + 0.5), y + 0.005, z0 + t * (j + 0.5), alt, MB.DRESSED)

## Hanging brass lamp (pelita gantung) on a chain.
static func _c_lamp(b: MB, x: float, y: float, z: float, s := 1.0) -> void:
	b.box(0.007, 0.08 * s, 0.007, x, y - 0.08 * s, z, C_BRONZE, MB.GOLD)
	b.lathe(PackedVector2Array([Vector2(0.018, 0) * s, Vector2(0.044, 0.03) * s, Vector2(0.036, 0.085) * s]), x, y - 0.17 * s, z, LAMPC, MB.GLOW, 6, Vector3.ZERO, 0.0)
	b.cyl(0.006 * s, 0.046 * s, 0.028 * s, x, y - 0.09 * s, z, ROYAL, MB.GOLD, 6)
	b.cyl(0.02 * s, 0.004, 0.03 * s, x, y - 0.198 * s, z, ROYAL, MB.GOLD, 5)

# ---- masjid ----

## Carved crown of the roof (mahkota atap): a lotus of curling leaves round a tall bud.
static func _c_mahkota(b: MB, x: float, y: float, z: float, s: float, col: Color, mat: float) -> void:
	b.lathe(PackedVector2Array([Vector2(0.095, 0) * s, Vector2(0.1, 0.035) * s, Vector2(0.05, 0.06) * s, Vector2(0.075, 0.11) * s, Vector2(0.036, 0.165) * s, Vector2(0.044, 0.19) * s, Vector2(0.018, 0.25) * s, Vector2(0.002, 0.37) * s]), x, y, z, col, mat, 8 if s > 0.7 else 6, Vector3.ZERO, 0.1)
	if s < 0.7:
		return
	for k in 4:
		var a := PI * 0.5 * k + PI * 0.25
		var d := Vector3(cos(a), 0, sin(a)) * s
		var o := Vector3(x, y, z)
		b.tube(PackedVector3Array([o + d * 0.06, o + d * 0.13 + Vector3(0, 0.03, 0) * s, o + d * 0.155 + Vector3(0, 0.1, 0) * s, o + d * 0.125 + Vector3(0, 0.13, 0) * s]), 0.019 * s, col, mat, 4, 0.007 * s)

## Square tier of the meru roof with capped, upswept hips. thin = simpler small roofs (minaret, gate, drum house).
static func _c_meru(b: MB, x: float, y: float, z: float, w0: float, w1: float, h: float, col: Color, mat: float, cap: Color, cmat: float, flare: float, trim: Color, thin := false) -> void:
	_h_loft(b, w0, w0, w1, w1, h, x, y, z, col, mat, 0.0 if thin else 0.3, flare, 0.04)
	_h_hips(b, w0, w0, w1, w1, h, x, y, z, cap, cmat, 0.0 if thin else 0.3, flare, 0.016 if thin else 0.022)
	if LV >= 2:
		if not thin:
			_h_fret(b, x, y - 0.035, z, w0 - 0.04, w0 - 0.04, flare, trim)
		for c: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:   # curled hip ends
			var p := Vector3(x + c.x * w0 * 0.5, y + flare, z + c.y * w0 * 0.5)
			var d := Vector3(c.x, 0, c.y) * (0.4 if thin else 0.7)
			b.tube(PackedVector3Array([p - d * 0.03, p + d * 0.06 + Vector3(0, 0.01, 0), p + d * 0.085 + Vector3(0, 0.055, 0)]), 0.013 if thin else 0.02, cap, cmat, 4, 0.006)

## What tells a mosque from afar: a small onion dome on a neck, a spire, and on it the crescent moon with its star
## (turned to face the way the island is looked at). y = foot of the neck.
static func _c_kubah(b: MB, x: float, y: float, z: float, s: float, col: Color, mat: float) -> void:
	b.lathe(PackedVector2Array([Vector2(0.06, 0) * s, Vector2(0.064, 0.025) * s, Vector2(0.046, 0.04) * s, Vector2(0.092, 0.075) * s, Vector2(0.106, 0.13) * s, Vector2(0.094, 0.185) * s, Vector2(0.054, 0.235) * s, Vector2(0.02, 0.27) * s, Vector2(0.011, 0.33) * s]), x, y, z, col, mat, 14 if s > 1.2 else 10, Vector3.ZERO, 0.14)
	b.sph(0.02 * s, x, y + 0.318 * s, z, ROYAL, MB.GOLD, Vector3.ONE, 6, 4)
	var r := 0.075 * s
	var cy := y + 0.33 * s + r
	var e := 0.35 * r
	var n := 12
	for k in n:   # the crescent, horns up, as a ring of small wedges
		var q := PackedVector2Array()
		for i: int in [k, k + 1]:
			var a := deg_to_rad(43.5 - 267.0 * i / n)
			q.append(Vector2(cos(a), sin(a)) * r)
		for i: int in [k + 1, k]:
			var a := deg_to_rad(25.1 - 230.2 * i / n)
			q.append(Vector2(cos(a) * r * 0.8, e + sin(a) * r * 0.8))
		b.extrude(q, 0.022 * s, x, cy, z, ROYAL, MB.GOLD, Vector3(0, PI * 0.25, 0), 0.1)
	b.sph(0.019 * s, x, cy + r * 0.42, z, ROYAL, MB.GOLD, Vector3.ONE, 6, 4)   # the star between the horns

static func _c_masjid(b: MB) -> void:
	# Old Melaka mosque: square prayer hall under a tiered pyramidal roof with a carved crown, pagoda-like minaret,
	# ablution pool (kolah), beduk drum house, arched porch and a low wall with a gateway.
	# Level 1 timber surau under two thatch tiers; level 2 masonry, three terracotta tiers, minaret;
	# level 3 glazed green tiles, gilding, carved panels, taller minaret, tiled court.
	var lvl := LV
	var roof: Color = [_th(1), C_TERRA, C_GREEN][lvl - 1]
	var rm := MB.THATCH if lvl == 1 else MB.TILE
	var cap: Color = [_th(1).darkened(0.3), C_WHITE, ROYAL][lvl - 1]
	var cmat: float = [MB.THATCH, MB.LIMEWASH, MB.GOLD][lvl - 1]
	var trim: Color = [WL, Color(0.95, 0.85, 0.62), Color(0.98, 0.83, 0.42)][lvl - 1]
	var tm := MB.GOLD if lvl == 3 else MB.LIMEWASH
	var crown: Color = [WL, C_WHITE, ROYAL][lvl - 1]
	var dome: Color = [Color(0.74, 0.6, 0.3), Color(0.93, 0.77, 0.3), ROYAL][lvl - 1]
	var post: Color = [WD, Color(0.4, 0.24, 0.14), Color(0.42, 0.2, 0.12)][lvl - 1]
	var shut := Color(0.13, 0.42, 0.34)
	var cx := 1.2
	var cz := 1.08
	var w: float = [1.34, 1.5, 1.56][lvl - 1]
	var pl: float = [0.14, 0.18, 0.24][lvl - 1]
	var wh: float = [0.5, 0.56, 0.58][lvl - 1]
	var hw := w * 0.5
	var zf := cz + hw
	# court
	if lvl == 1:
		for k in 5:
			b.cyl(0.085, 0.095, 0.02, cx + 0.06 * (1 if k % 2 == 0 else -1), 0, 2.94 - k * 0.13, STONEC.darkened(0.12 * _w_h(k, 7)), MB.DRESSED, 6)
	elif lvl == 2:
		b.box(0.56, 0.025, 2.97 - zf, cx, 0, (2.97 + zf) * 0.5, STONEC, MB.STONE)
	else:
		_c_paving(b, 0.12, zf + 0.1, 2.84, 2.84, 13, Color(0.9, 0.85, 0.74), Color(0.62, 0.74, 0.66))
	# plinth with a moulded edge
	b.box(w + 0.34, pl * 0.45, w + 0.34, cx, 0, cz, STONEC, MB.STONE if lvl == 1 else MB.PLASTER)
	b.box(w + 0.24, pl, w + 0.24, cx, 0, cz, C_WHITE if lvl >= 2 else STONEC, MB.PLASTER)
	b.box(w + 0.27, 0.024, w + 0.27, cx, pl - 0.02, cz, trim if lvl == 3 else (C_TERRA if lvl == 2 else WM), MB.LIMEWASH if lvl > 1 else MB.WOOD)
	# prayer hall
	b.box(w, wh, w, cx, pl, cz, Color(0.84, 0.7, 0.46) if lvl == 1 else C_WHITE, MB.WEAVE if lvl == 1 else MB.PLASTER, Vector3.ZERO, 0.1)
	for f in 2:
		var old := _h_in(b, cx + (hw if f == 1 else 0.0), pl, cz + (hw if f == 0 else 0.0), PI * 0.5 * f)
		if lvl == 1:
			_h_facade(b, w, wh, 3, 1 if f == 0 else -1, post, Color(0.5, 0.35, 0.22), trim, Color(0.3, 0.46, 0.34))
		else:
			_h_card(b, w, 0.13, 0, 0, 0.006, shut.lightened(0.12) if lvl == 2 else Color(0.14, 0.46, 0.44), MB.GLAZE if lvl == 3 else MB.LIMEWASH)
			_h_card(b, w, 0.1, 0, wh - 0.11, 0.007, trim, MB.CARVE, 1.11)
			b.box(w + 0.02, 0.022, 0.03, 0, 0.13, 0.012, trim, tm)
			b.box(w + 0.02, 0.022, 0.03, 0, wh - 0.135, 0.012, trim, tm)
			var n := 4 if f == 1 else 5
			for k in n:
				if f == 0 and k == 2:
					continue
				_c_archwin(b, (k - (n - 1) * 0.5) * w / n, 0.165, 0.004, 0.13, 0.235, trim, shut, tm)
			for k in n + 1:   # half columns between the bays
				b.box(0.04, wh, 0.034, -w * 0.5 + w * k / n, 0, 0.014, post if lvl == 2 else shut, MB.WOOD)
			if f == 0:
				_c_arch(b, 0.27, 0.4, 0, 0, 0.008, LAMPC, MB.GLOW)
				_c_archrim(b, 0.27, 0.4, 0, 0, 0.012, 0.02, trim, tm)
		b.base = old
	b.box(w + 0.07, 0.04, w + 0.07, cx, pl + wh, cz, post, MB.WOOD)
	# tiered roof: every step is a lamplit clerestory
	var y := pl + wh + 0.05
	var tw := w + 0.42
	var tiers := 2 if lvl == 1 else 3
	for t in tiers:
		if t == tiers - 1:
			# the last tier carries the dome on a low drum
			var top: float = 0.26 if lvl == 1 else 0.24
			var dw := tw * 0.5
			_c_meru(b, cx, y, cz, tw, dw, top, roof, rm, cap, cmat, 0.05, trim)
			b.cyl(dw * 0.4, dw * 0.44, 0.1, cx, y + top - 0.02, cz, WM if lvl == 1 else C_WHITE, MB.WOOD if lvl == 1 else MB.PLASTER, 12)
			b.cyl(dw * 0.44, dw * 0.44, 0.022, cx, y + top + 0.07, cz, trim, tm, 12)
			_c_kubah(b, cx, y + top + 0.085, cz, dw * 0.42 / 0.106, dome, tm)
			break
		var th := 0.3
		var gap := 0.19 if lvl == 1 else 0.27
		var up := tw * (0.5 if lvl == 1 else 0.58)
		_c_meru(b, cx, y, cz, tw, up, th, roof, rm, cap, cmat, 0.07, trim)
		b.box(up - 0.02, 0.2 + gap - 0.17, up - 0.02, cx, y + th - 0.02, cz, C_WHITE if lvl >= 2 else WM, MB.PLASTER if lvl >= 2 else MB.WOOD)
		for f in 2:
			var e := up * 0.5 - 0.01
			var old := _h_in(b, cx + (e if f == 1 else 0.0), y + th + 0.022, cz + (e if f == 0 else 0.0), PI * 0.5 * f)
			_h_card(b, up - 0.1, gap - 0.06, 0, 0, 0.005, LAMPC, MB.GLOW, 1.0, 0.0)
			var m := maxi(3, int(round(up / 0.13)))
			for k in m + 1:
				_h_card(b, 0.03, gap - 0.06, (up - 0.1) * (float(k) / m - 0.5), 0, 0.011, shut if lvl >= 2 else WD, MB.WOOD)
			b.base = old
		y += th + gap
		tw = up + 0.2
	# arched entrance porch
	var pz := zf + 0.4
	var pw := 0.6
	b.box(pw + 0.06, pl, pz - zf - 0.08, cx, 0, (zf + 0.12 + pz + 0.04) * 0.5, C_WHITE if lvl >= 2 else STONEC, MB.PLASTER)
	b.box(pw, 0.012, pz - zf - 0.1, cx, pl + 0.004, (zf + 0.12 + pz) * 0.5, Color(0.24, 0.52, 0.42) if lvl >= 2 else Color(0.84, 0.7, 0.46), MB.PANDAN)
	_stairs(b, cx, pz + 0.03, 0.34, pl, 2, lvl >= 2)
	var ph := 0.46 if lvl == 1 else 0.5
	for s: float in [-1.0, 1.0]:
		if lvl == 1:
			_h_col(b, cx + s * (pw * 0.5 - 0.03), pl, pz - 0.03, ph, post, 0.022)
		else:
			b.box(0.075, ph, 0.075, cx + s * (pw * 0.5 - 0.035), pl, pz - 0.03, C_WHITE, MB.PLASTER, Vector3.ZERO, 0.08)
			b.box(0.095, 0.05, 0.095, cx + s * (pw * 0.5 - 0.035), pl, pz - 0.03, shut, MB.WOOD)
			for k in 4:   # arch haunch cut from the wall
				var a0 := PI * 0.5 * k / 4.0
				var a1 := PI * 0.5 * (k + 1) / 4.0
				var r := pw * 0.5 - 0.07
				var q := PackedVector2Array([Vector2(cos(a0) * r, sin(a0) * r * 0.8), Vector2(cos(a1) * r, sin(a1) * r * 0.8), Vector2(cos(a1) * r, r * 0.8 + 0.03), Vector2(cos(a0) * r, r * 0.8 + 0.03)])
				for i in 4:
					q[i].x *= s
				b.extrude(q, 0.06, cx, pl + ph - r * 0.8 - 0.03, pz - 0.03, C_WHITE, MB.LIMEWASH, Vector3.ZERO, 0.05)
		_h_rail(b, cx + s * (pw * 0.5 - 0.03), pz - 0.05, cx + s * (pw * 0.5 - 0.03), zf + 0.02, pl, 0.15, post, trim if lvl >= 2 else NOC, 0.4)
	b.box(pw + 0.06, 0.05, 0.09, cx, pl + ph, pz - 0.03, trim if lvl == 3 else post, MB.GOLD if lvl == 3 else MB.WOOD)
	if lvl == 1:
		_h_roof(b, 0.62, 0.3, pw + 0.24, cx, pl + ph + 0.05, pz - 0.2, roof, true, 0.06, {"trim": trim, "screen": trim, "inset": 0.08})
	else:
		_c_meru(b, cx, pl + ph + 0.05, pz - 0.2, pw + 0.24, 0.04, 0.32, roof, rm, cap, cmat, 0.05, trim)
		_c_mahkota(b, cx, pl + ph + 0.34, pz - 0.2, 0.5, crown, tm)
	_c_lamp(b, cx, pl + ph, pz - 0.04, 1.0)
	# sandals left at the foot of the steps
	var sy := 0.004 if lvl == 1 else 0.028
	for k in 4:
		var sx := cx + (0.27 + 0.085 * (k / 2)) * (1.0 if k % 2 == 0 else -1.0)
		var sz := pz + 0.1 + 0.05 * _w_h(k, 3)
		for s: float in [-1.0, 1.0]:
			b.box(0.021, 0.008, 0.05, sx + s * 0.015, sy, sz, [Color(0.36, 0.24, 0.15), Color(0.2, 0.36, 0.5), Color(0.66, 0.5, 0.3), Color(0.5, 0.2, 0.18)][k], MB.LEATHER, Vector3(0, 0.25 * s + 0.4 * (_w_h(k, 9) - 0.5), 0))
	# minaret
	var mx := 2.52
	var mz := 0.44
	if lvl >= 2:
		var my := 0.1
		var ms := 0.52
		b.box(ms + 0.16, 0.1, ms + 0.16, mx, 0, mz, STONEC, MB.STONE)
		for k in lvl:
			var sh: float = [0.8, 0.52, 0.46][k]
			b.box(ms, sh, ms, mx, my, mz, C_WHITE, MB.PLASTER, Vector3.ZERO, 0.1)
			for c: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:
				b.box(0.05, sh, 0.05, mx + c.x * (ms * 0.5 - 0.012), my, mz + c.y * (ms * 0.5 - 0.012), shut if lvl == 3 else C_WHITE.darkened(0.12), MB.PLASTER)
			for f in 2:
				var old := _h_in(b, mx + (ms * 0.5 if f == 1 else 0.0), my, mz + (ms * 0.5 if f == 0 else 0.0), PI * 0.5 * f)
				if k == 0:
					_c_arch(b, 0.17, 0.36, 0, 0, 0.006, shut, MB.WOOD)
					_c_archrim(b, 0.17, 0.36, 0, 0, 0.008, 0.014, trim, tm)
					_h_card(b, 0.26, 0.17, 0, 0.44, 0.007, Color(0.14, 0.46, 0.44) if lvl == 3 else trim, MB.CARVE, 1.2)
				else:
					_c_archwin(b, 0, 0.13, 0.004, 0.15, 0.24, trim, NOC, tm)
				b.box(ms + 0.02, 0.03, 0.03, 0, sh - 0.1, 0.01, trim, tm)
				b.base = old
			my += sh
			_c_meru(b, mx, my, mz, ms + 0.24, ms - 0.1, 0.14, roof, rm, cap, cmat, 0.04, trim, true)
			my += 0.13
			ms -= 0.09
		# open call gallery under the topmost roof
		b.box(ms, 0.07, ms, mx, my - 0.02, mz, C_WHITE, MB.LIMEWASH)
		for c: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			b.box(0.04, 0.32, 0.04, mx + c.x * (ms * 0.5 - 0.02), my, mz + c.y * (ms * 0.5 - 0.02), post if lvl == 2 else shut, MB.WOOD)
		_h_rail(b, mx - ms * 0.5 + 0.02, mz + ms * 0.5 - 0.02, mx + ms * 0.5 - 0.02, mz + ms * 0.5 - 0.02, my + 0.04, 0.11, trim, trim, 0.6)
		_h_rail(b, mx + ms * 0.5 - 0.02, mz + ms * 0.5 - 0.02, mx + ms * 0.5 - 0.02, mz - ms * 0.5 + 0.02, my + 0.04, 0.11, trim, trim, 0.6)
		_c_lamp(b, mx, my + 0.34, mz, 1.1)
		_c_meru(b, mx, my + 0.32, mz, ms + 0.24, ms * 0.62, 0.15, roof, rm, cap, cmat, 0.05, trim, true)
		b.cyl(ms * 0.27, ms * 0.3, 0.06, mx, my + 0.45, mz, C_WHITE, MB.PLASTER, 10)
		_c_kubah(b, mx, my + 0.5, mz, ms * 0.3 / 0.106, dome, tm)
	else:
		# the first minaret is of timber: four leaning posts, a ladder, a railed gallery for the call under a thatch cap
		b.box(0.62, 0.06, 0.62, mx, 0, mz, STONEC, MB.STONE)
		var gy := 1.02
		for c: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			b.tube(PackedVector3Array([Vector3(mx + c.x * 0.24, 0.06, mz + c.y * 0.24), Vector3(mx + c.x * 0.17, gy, mz + c.y * 0.17)]), 0.024, post, MB.WOOD, 5)
			b.box(0.034, 0.34, 0.034, mx + c.x * 0.17, gy, mz + c.y * 0.17, post, MB.WOOD)
		for k in 2:   # ties and braces on the two sides that are seen
			var ty := 0.36 + k * 0.34
			var tr := 0.24 - 0.07 * (ty - 0.06) / (gy - 0.06)
			b.box(tr * 2.0, 0.03, 0.03, mx, ty, mz + tr, WM, MB.WOOD)
			b.box(0.03, 0.03, tr * 2.0, mx + tr, ty, mz, WM, MB.WOOD)
			var lo := ty - 0.3
			var lr := 0.24 - 0.07 * (lo - 0.06) / (gy - 0.06)
			b.tube(PackedVector3Array([Vector3(mx - lr, lo, mz + lr), Vector3(mx + tr, ty, mz + tr)]), 0.011, WM, MB.WOOD, 4)
			b.tube(PackedVector3Array([Vector3(mx + lr, lo, mz + lr), Vector3(mx + tr, ty, mz - tr)]), 0.011, WM, MB.WOOD, 4)
		for s: float in [-1.0, 1.0]:   # the ladder, up the front
			b.tube(PackedVector3Array([Vector3(mx + s * 0.06 - 0.05, 0.06, mz + 0.4), Vector3(mx + s * 0.06 - 0.05, gy + 0.03, mz + 0.2)]), 0.011, WL, MB.WOOD, 4)
		for k in 8:
			var f := (k + 0.6) / 8.6
			b.box(0.12, 0.012, 0.014, mx - 0.05, lerpf(0.06, gy + 0.03, f), lerpf(mz + 0.4, mz + 0.2, f), WL, MB.WOOD)
		b.box(0.46, 0.03, 0.46, mx, gy, mz, WM, MB.WOOD)
		_h_rail(b, mx - 0.19, mz + 0.19, mx + 0.19, mz + 0.19, gy + 0.03, 0.11, post, NOC, 0.2)
		_h_rail(b, mx + 0.19, mz + 0.19, mx + 0.19, mz - 0.19, gy + 0.03, 0.11, post, NOC, 0.2)
		_c_lamp(b, mx, gy + 0.36, mz, 0.9)
		_c_meru(b, mx, gy + 0.34, mz, 0.62, 0.26, 0.17, roof, rm, cap, cmat, 0.05, trim, true)
		_c_kubah(b, mx, gy + 0.49, mz, 1.05, dome, tm)
		_c_banana(b, 2.76, 1.1, 0.62, 1.1)
	# kolah: ablution pool with a rim to sit on and coconut-shell dippers
	var kx := 2.44
	var kz := 1.86
	var kw := 0.5 if lvl == 1 else 0.6
	var kd := 0.56 if lvl == 1 else 0.8
	var rimc: Color = [STONEC, C_WHITE, Color(0.16, 0.5, 0.5)][lvl - 1]
	b.box(kw + 0.24, 0.05, kd + 0.24, kx, 0, kz, STONEC, MB.STONE)
	for s: float in [-1.0, 1.0]:
		b.box(kw + 0.08, 0.17, 0.08, kx, 0, kz + s * kd * 0.5, rimc, MB.GLAZE if lvl == 3 else MB.PLASTER)
		b.box(0.08, 0.17, kd - 0.08, kx + s * kw * 0.5, 0, kz, rimc, MB.GLAZE if lvl == 3 else MB.PLASTER)
		if lvl >= 2:
			b.box(kw + 0.1, 0.022, 0.1, kx, 0.17, kz + s * kd * 0.5, trim, MB.LIMEWASH)
			b.box(0.1, 0.022, kd - 0.1, kx + s * kw * 0.5, 0.17, kz, trim, MB.LIMEWASH)
	b.quad(kw - 0.07, kd - 0.07, kx, 0.13, kz, Color(0.24, 0.66, 0.74), MB.GLAZE)
	b.quad(kw * 0.4, 0.02, kx - 0.06, 0.136, kz + 0.2, Color(0.62, 0.88, 0.9), MB.COL)
	b.quad(kw * 0.3, 0.018, kx + 0.08, 0.136, kz - 0.2, Color(0.62, 0.88, 0.9), MB.COL)
	for k in 2:
		b.sph(0.035, kx - kw * 0.5, 0.205 if lvl > 1 else 0.185, kz + 0.16 - 0.26 * k, Color(0.4, 0.26, 0.15), MB.PEEL, Vector3(1, 0.6, 1), 6, 3)
		b.box(0.13, 0.01, 0.012, kx - kw * 0.5 - 0.08, 0.2 if lvl > 1 else 0.18, kz + 0.16 - 0.26 * k, WL, MB.WOOD)
	if lvl == 3:   # carved fountain bowl
		b.lathe(PackedVector2Array([Vector2(0.06, 0), Vector2(0.035, 0.05), Vector2(0.04, 0.16), Vector2(0.1, 0.22), Vector2(0.105, 0.24)]), kx, 0.1, kz, C_WHITE, MB.LIMEWASH, 8)
		b.cyl(0.088, 0.088, 0.004, kx, 0.342, kz, Color(0.36, 0.76, 0.82), MB.GLAZE, 8)
	# beduk drum house
	var dx := 0.42
	var dz := 2.36
	b.box(0.62, 0.07, 0.5, dx, 0, dz, STONEC, MB.STONE)
	for c: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		b.box(0.036, 0.5, 0.036, dx + c.x * 0.24, 0.07, dz + c.y * 0.2, post, MB.WOOD)
	for s: float in [-1.0, 1.0]:
		b.box(0.04, 0.13, 0.34, dx + s * 0.12, 0.07, dz, post, MB.WOOD)
	b.lathe(PackedVector2Array([Vector2(0.12, 0), Vector2(0.145, 0.2), Vector2(0.12, 0.4)]), dx - 0.2, 0.32, dz, Color(0.62, 0.26, 0.14) if lvl > 1 else WM, MB.WOOD, 10, Vector3(0, 0, -PI * 0.5), 0.1)
	_w_disc(b, Vector3(dx + 0.206, 0.32, dz), Vector3.RIGHT, 0.112, Color(0.95, 0.88, 0.72), MB.COL, 10)
	_w_disc(b, Vector3(dx + 0.211, 0.32, dz), Vector3.RIGHT, 0.045, Color(0.78, 0.62, 0.42), MB.COL, 8)
	b.torus(0.122, 0.011, dx + 0.19, 0.32, dz, ROYAL if lvl == 3 else WD, tm, 10, 3, Vector3(0, 0, PI * 0.5))
	b.tube(PackedVector3Array([Vector3(dx + 0.27, 0.09, dz + 0.24), Vector3(dx + 0.24, 0.36, dz + 0.21)]), 0.012, WL, MB.WOOD, 4)   # mallet
	if lvl == 1:
		_h_roof(b, 0.72, 0.24, 0.62, dx, 0.57, dz, roof, false, 0.05, {"trim": trim, "vent": false})
	else:
		_c_meru(b, dx, 0.57, dz, 0.76, 0.03, 0.3, roof, rm, cap, cmat, 0.05, trim)
		_c_mahkota(b, dx, 0.84, dz, 0.45, crown, tm)
	# low wall and gateway
	if lvl == 1:
		_w_wattle(b, Vector2(0.1, 2.9), Vector2(cx - 0.32, 2.9), 0.2)
		_w_wattle(b, Vector2(cx + 0.32, 2.9), Vector2(2.9, 2.9), 0.2)
		_w_wattle(b, Vector2(2.9, 2.9), Vector2(2.9, 1.3), 0.2)
	else:
		var wc := C_TERRA if lvl == 2 else C_GREEN
		_c_wall(b, (0.1 + cx - 0.34) * 0.5, 2.9, cx - 0.44, false, 0.2, 0, C_WHITE, wc, lvl == 3)
		_c_wall(b, (2.94 + cx + 0.34) * 0.5, 2.9, 2.6 - cx, false, 0.2, 0, C_WHITE, wc, lvl == 3)
		_c_wall(b, 2.9, 1.95, 1.8, true, 0.2, 0, C_WHITE, wc, lvl == 3)
	for s: float in [-1.0, 1.0]:
		var gx := cx + s * 0.29
		if lvl == 1:
			_h_col(b, gx, 0, 2.9, 0.82, post, 0.028)
		else:
			b.box(0.13, 0.72, 0.13, gx, 0, 2.9, C_WHITE, MB.PLASTER, Vector3.ZERO, 0.1)
			b.box(0.16, 0.07, 0.16, gx, 0, 2.9, shut, MB.LIMEWASH)
			b.box(0.16, 0.03, 0.16, gx, 0.56, 2.9, trim, tm)
			_h_card(b, 0.08, 0.22, gx, 0.16, 2.97, trim, MB.CARVE, 1.3)
			_c_meru(b, gx, 0.72, 2.9, 0.24, 0.02, 0.13, roof, rm, cap, cmat, 0.03, trim, true)
			_c_mahkota(b, gx, 0.83, 2.9, 0.4, crown, tm)
	if lvl == 1:   # the gate is a carved beam only, so the porch stays in view
		b.box(0.86, 0.045, 0.06, cx, 0.82, 2.9, post, MB.WOOD)
		b.box(0.74, 0.03, 0.045, cx, 0.74, 2.9, trim, MB.WOOD)
	else:   # wrought arch between the gate piers
		var ga := PackedVector3Array()
		for k in 9:
			var a := PI * k / 8.0
			ga.append(Vector3(cx + cos(a) * 0.24, 0.66 + sin(a) * 0.17, 2.9))   # stand: high enough to walk under
		b.tube(ga, 0.018, trim, tm, 5)
		_c_lamp(b, cx, 0.83, 2.9, 0.8)
	# lamps and planting
	Props.pelita(b, 1.86, 2.62, 0.5)
	if lvl >= 2:
		Props.plant_pot(b, 0.86, 0.02, 2.7, Color(0.16, 0.5, 0.44))
		Props.plant_pot(b, 1.56, 0.02, 2.7, Color(0.16, 0.5, 0.44))
	if lvl >= 3:
		_h_topiary(b, 2.25, 2.62)
		_h_topiary(b, 2.68, 2.62)
	else:
		Props.tempayan(b, 2.6, 0, 2.5)

# ---- tokong ----

## Small rectangle facing +x (s = 1) or -x.
static func _c_card_x(b: MB, p: Vector3, w: float, h: float, s: float, col: Color) -> void:
	var old := _h_in(b, p.x, p.y, p.z, s * PI * 0.5)
	_h_card(b, w, h, 0, 0, 0, col, MB.LIMEWASH)
	b.base = old

## Tile roof of a southern Chinese hall: curved ridge with forked swallow tails, painted ridge band, porcelain
## flowers; from level 3 a pair of glazed dragons (abstract, sinuous) turned toward a pearl.
static func _c_swallow(b: MB, w: float, h: float, d: float, x: float, y: float, z: float, col: Color, rich: int, lift := 0.1) -> void:
	var gable := Color(0.95, 0.88, 0.74) if rich < 3 else Color(0.82, 0.3, 0.2)
	var rc: Color = [Color(0.72, 0.3, 0.18), Color(0.14, 0.48, 0.5), Color(0.12, 0.46, 0.52)][rich - 1]
	var tc := rc if rich < 3 else ROYAL
	var tm := MB.LIMEWASH if rich < 3 else MB.GOLD
	_h_roof(b, w, h, d, x, y, z, col, false, lift, {"mat": MB.TILE, "trim": C_WHITE if rich < 3 else ROYAL, "tmat": tm, "cap": rc, "cmat": MB.LIMEWASH, "capr": 0.03, "gable": gable, "vent": false, "fin": false, "inset": 0.07, "fret": false, "curve": 0.3, "flare": 0.05, "thick": 0.05})
	var hw := w * 0.5
	var pts := PackedVector3Array()
	var crest := PackedVector3Array()
	for k in 9:
		var u := k / 8.0
		var yy := y + h + lift * pow(absf(u * 2.0 - 1.0), 2.2)
		pts.append(Vector3(x - hw + w * u, yy + 0.1, z + 0.024))
		crest.append(Vector3(x - hw + w * u, yy + 0.105, z))
	for s: float in [1.0, -1.0]:   # the painted band, on both sides of the ridge
		_h_strip(b, pts, 0.09, Vector3(0, 0, s), C_WHITE if rich == 1 else C_JOY[2], MB.CARVE if rich > 1 else MB.LIMEWASH, 2.3)
		for k in 9:
			pts[k].z = z - 0.024
	b.tube(crest, 0.022, tc, tm, 5, -1.0, 0.1, false)
	for s: float in [-1.0, 1.0]:
		var e := Vector3(x + s * hw, y + h + lift, z)
		_c_card_x(b, e + Vector3(s * 0.002, 0.005, 0), 0.05, 0.1, s, rc)
		for q: float in [-1.0, 1.0]:   # the forked tail
			b.tube(PackedVector3Array([e + Vector3(-s * 0.05, 0.095, 0), e + Vector3(s * 0.05, 0.13, q * 0.02), e + Vector3(s * 0.12, 0.2, q * 0.045), e + Vector3(s * 0.15, 0.29, q * 0.07)]), 0.024, tc, tm, 4, 0.006, 0.1)
		# descending verge ridge with an upturned toe
		var vr := PackedVector3Array()
		for k in 5:
			var v := 1.0 - k * 0.2
			vr.append(Vector3(x + s * (hw - 0.035), y + h * pow(v, 1.3) + lift * v + 0.05 * (1.0 - v) + 0.03, z + d * 0.5 * (1.0 - v)))
		vr.append(vr[4] + Vector3(s * 0.02, 0.05, 0.035))
		b.tube(vr, 0.022, C_WHITE if rich < 3 else C_JOY[0], MB.LIMEWASH if rich < 3 else MB.GLAZE, 4, -1.0, 0.1)
	# round tile ends along the eave
	var n := int(w / 0.09)
	for k in n:
		var u := (k + 0.5) / n
		_h_card(b, 0.045, 0.04, x - hw + w * u, y - 0.045 + 0.05 * pow(absf(u * 2.0 - 1.0), 2.2), z + d * 0.5 + 0.007, ROYAL if rich > 1 else col.lightened(0.15), MB.CLAY)
	if rich >= 2:   # cut-porcelain peonies on the ridge
		for k in ([0, 1, 2, 3, 4] if rich == 2 else [0, 4]):
			var u: float = 0.12 + 0.19 * k
			b.sph(0.04, x - hw + w * u, y + h + lift * pow(absf(u * 2.0 - 1.0), 2.2) + 0.13, z, C_JOY[(int(k) + 1) % 5], MB.GLAZE, Vector3(1, 0.8, 0.7), 6, 3)
	if rich >= 3:
		var ry := y + h + 0.13
		for s: float in [-1.0, 1.0]:
			var body := PackedVector3Array()
			for k in 9:
				var t := k / 8.0
				body.append(Vector3(x + s * lerpf(0.13, minf(hw - 0.12, 0.52), t), ry + 0.05 + sin(t * 9.0 + 1.2) * 0.045 + 0.05 * (1.0 - t), z + cos(t * 9.0) * 0.012))
			b.tube(body, 0.036, Color(0.1, 0.56, 0.5), MB.GLAZE, 5, 0.007)
			b.sph(0.05, body[0].x, body[0].y + 0.014, z, Color(0.12, 0.6, 0.52), MB.GLAZE, Vector3(1.3, 0.85, 0.9), 6, 3)
			for k in 4:   # mane and dorsal flames
				var p := body[k * 2]
				b.cyl(0.0, 0.024, 0.08, p.x + s * 0.012, p.y + 0.02, z, [ROYAL, Color(0.95, 0.4, 0.2)][k % 2], MB.LIMEWASH, 4, Vector3(0, 0, -s * 0.5))
		b.sph(0.05, x, ry + 0.12, z, Color(1.0, 0.5, 0.16), MB.GLOW, Vector3.ONE, 8, 5)
		b.torus(0.066, 0.011, x, ry + 0.12, z, ROYAL, MB.GOLD, 10, 3, Vector3(PI * 0.5, 0, 0))

## Seated guardian lion of pale stone on a pedestal, facing +z; the mane is a cap of curls.
static func _c_lion(b: MB, x: float, z: float, s := 1.0, turn := 0.0) -> void:
	var old := b.base
	b.base = old * Transform3D(Basis(Vector3.UP, turn).scaled(Vector3(s, s, s)), Vector3(x, 0, z))
	var c := Color(0.8, 0.78, 0.71)
	b.box(0.19, 0.045, 0.25, 0, 0, 0, c.darkened(0.25), MB.DRESSED)
	b.box(0.15, 0.09, 0.21, 0, 0.04, 0, C_OXIDE, MB.DRESSED)
	b.box(0.18, 0.025, 0.24, 0, 0.13, 0, c, MB.DRESSED)
	b.lathe(PackedVector2Array([Vector2(0.066, 0), Vector2(0.074, 0.05), Vector2(0.052, 0.13), Vector2(0.03, 0.17)]), 0, 0.155, -0.015, c, MB.DRESSED, 7, Vector3(0.18, 0, 0), 0.35)
	b.sph(0.07, 0, 0.335, 0.022, c.darkened(0.12), MB.DRESSED, Vector3(1.05, 1, 0.85), 8, 5, 0.32, 4)
	b.sph(0.05, 0, 0.33, 0.058, c.lightened(0.05), MB.DRESSED, Vector3(1, 0.85, 0.9), 7, 4)
	b.box(0.05, 0.026, 0.03, 0, 0.302, 0.09, c, MB.DRESSED)
	_h_card(b, 0.03, 0.009, 0, 0.312, 0.107, Color(0.62, 0.24, 0.18), MB.DRESSED)
	for q: float in [-1.0, 1.0]:
		_h_card(b, 0.014, 0.013, q * 0.023, 0.342, 0.107, Color(0.16, 0.13, 0.12), MB.DRESSED)
		b.cyl(0.0, 0.018, 0.03, q * 0.05, 0.385, 0.03, c, MB.DRESSED, 4)
		b.tube(PackedVector3Array([Vector3(q * 0.045, 0.27, 0.045), Vector3(q * 0.045, 0.165, 0.07)]), 0.02, c, MB.DRESSED, 4, 0.022, 0.2, false)
		b.sph(0.027, q * 0.045, 0.168, 0.08, c, MB.DRESSED, Vector3(1, 0.6, 1.3), 5, 3)
	b.sph(0.03, 0.045, 0.19, 0.085, ROYAL, MB.GOLD, Vector3.ONE, 6, 4)
	b.torus(0.052, 0.009, 0, 0.275, 0.018, Color(0.8, 0.16, 0.12), MB.COTTON, 8, 3, Vector3(0.3, 0, 0))
	b.base = old

## Great bronze censer on three legs, with loop handles and burning joss sticks.
static func _c_urn(b: MB, x: float, y: float, z: float, s := 1.0) -> void:
	var old := b.base
	b.base = old * Transform3D(Basis.from_scale(Vector3(s, s, s)), Vector3(x, y, z))
	b.cyl(0.17, 0.18, 0.05, 0, 0, 0, STONEC, MB.DRESSED, 8)
	for k in 3:
		var a := TAU * k / 3.0 + PI * 0.5
		b.tube(PackedVector3Array([Vector3(cos(a) * 0.1, 0.15, sin(a) * 0.1), Vector3(cos(a) * 0.14, 0.1, sin(a) * 0.14), Vector3(cos(a) * 0.12, 0.05, sin(a) * 0.12)]), 0.024, C_BRONZE, MB.GOLD, 5, 0.018)
	b.lathe(PackedVector2Array([Vector2(0.05, 0.11), Vector2(0.135, 0.15), Vector2(0.155, 0.21), Vector2(0.125, 0.27), Vector2(0.15, 0.29), Vector2(0.15, 0.31)]), 0, 0, 0, C_BRONZE, MB.GOLD, 12, Vector3.ZERO, 0.25)
	b.torus(0.15, 0.01, 0, 0.21, 0, ROYAL, MB.GOLD, 12, 3)
	b.cyl(0.13, 0.13, 0.004, 0, 0.312, 0, Color(0.74, 0.69, 0.62), MB.EARTH, 10)
	for q: float in [-1.0, 1.0]:
		b.tube(PackedVector3Array([Vector3(q * 0.13, 0.27, 0), Vector3(q * 0.19, 0.3, 0), Vector3(q * 0.2, 0.38, 0), Vector3(q * 0.15, 0.4, 0)]), 0.015, C_BRONZE, MB.GOLD, 5)
	for k in 7:
		var a := k * 2.4
		var p := Vector3(cos(a), 0, sin(a)) * (0.02 + 0.011 * k)
		b.cyl(0.004, 0.004, 0.12 + 0.012 * (k % 3), p.x, 0.31, p.z, Color(0.8, 0.2, 0.14), MB.COL, 3)
		b.cyl(0.0, 0.008, 0.018, p.x, 0.43 + 0.012 * (k % 3), p.z, Color(1.0, 0.45, 0.12), MB.FIRE, 3)
	b.smoke(0.02, 0.45, 0.01, Smoke.INCENSE, 1.9, 1.0, 0.4)
	b.smoke(-0.05, 0.45, 0.02, Smoke.INCENSE, 1.3, 1.0, 0.4)
	b.smoke(0.0, 0.46, -0.05, Smoke.INCENSE, 1.6, 0.9, 0.4)
	b.base = old

## Joss-paper furnace shaped like a little six-sided pagoda.
static func _c_burner(b: MB, x: float, z: float, tiers: int, tile: Color) -> void:
	b.cyl(0.21, 0.23, 0.08, x, 0, z, STONEC, MB.DRESSED, 6)
	var y := 0.08
	var r := 0.155
	for k in tiers:
		var h := 0.3 - 0.07 * k
		var o := _h_in(b, x, y, z, PI * 0.25)   # mouth toward the viewer, between +x and +z
		b.cyl(r * 0.96, r, h, 0, 0, 0, Color(0.82, 0.36, 0.24), MB.BRICK, 6)
		b.cyl(r + 0.02, r + 0.02, 0.022, 0, h - 0.02, 0, ROYAL, MB.GOLD, 6)
		var ap := r * 0.87   # flat face of the hexagon
		if k == 0:
			_c_arch(b, 0.13, 0.17, 0, 0.03, ap + 0.004, Color(0.86, 0.24, 0.05), MB.FIRE)
			b.flame(0, 0.032, ap + 0.012, 0.06, 0.14, 3, 1, 0.45, -0.066)
			_c_archrim(b, 0.13, 0.17, 0, 0.03, ap + 0.004, 0.015, C_WHITE, MB.LIMEWASH)
		else:
			_h_card(b, 0.07, 0.08, 0, 0.05, ap + 0.004, LAMPC, MB.GLOW)
		y += h
		b.lathe(PackedVector2Array([Vector2(r + 0.085, 0.02), Vector2(r + 0.03, 0.03), Vector2(r * 0.8, 0.09), Vector2(r * 0.62, 0.13)]), 0, h - 0.01, 0, tile, MB.TILE, 6)
		for q in 6:
			var a := TAU * q / 6.0
			b.cyl(0.0, 0.014, 0.05, cos(a) * (r + 0.075), h + 0.005, sin(a) * (r + 0.075), ROYAL, MB.GOLD, 3)
		b.base = o
		y += 0.11
		r *= 0.76
	b.lathe(PackedVector2Array([Vector2(0.05, 0), Vector2(0.066, 0.035), Vector2(0.02, 0.07), Vector2(0.034, 0.1), Vector2(0.002, 0.16)]), x, y - 0.01, z, ROYAL, MB.GOLD, 7)
	b.smoke(x, y + 0.13, z, Smoke.HEARTH, 0.6, 0.9)   # paper burns fast and thin

## Round lattice window (moon window) facing +z in the current frame.
static func _c_moon(b: MB, x: float, y: float, z: float, r: float, rim: Color, bars: Color) -> void:
	_w_disc(b, Vector3(x, y, z + 0.006), Vector3(0, 0, 1), r, LAMPC, MB.GLOW, 12)
	for k in 3:
		var q := (k - 1) * r * 0.55
		var l := 2.0 * sqrt(r * r - q * q)
		_h_card(b, 0.012, l, x + q, y - l * 0.5, z + 0.012, bars, MB.WOOD)
		_h_card(b, l, 0.012, x, y + q - 0.006, z + 0.016, bars, MB.WOOD)
	b.torus(r, 0.017, x, y, z + 0.01, rim, MB.LIMEWASH, 14, 4, Vector3(PI * 0.5, 0, 0))

## Name plaque: gold strokes on a dark lacquer board in a gilt frame, leaning forward.
static func _c_plaque(b: MB, x: float, y: float, z: float, w: float, n: int, col := Color(0.1, 0.12, 0.2)) -> void:
	var old := b.base
	b.base = old * Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(x, y, z))
	b.box(w + 0.05, 0.17, 0.03, 0, 0, 0, ROYAL, MB.GOLD, Vector3.ZERO, 0.05)
	_h_card(b, w, 0.13, 0, 0.02, 0.02, col, MB.WOOD)
	for k in n:
		_h_glyph(b, (k - (n - 1) * 0.5) * w / n, 0.035, 0.025, k, ROYAL, MB.GOLD, 0.95)
	b.base = old

## Front of a Chinese hall in the current frame: red timber doors with gold studs, moon windows, tiled dado.
static func _c_hallfront(b: MB, w: float, h: float, rich: int, door := 0.34) -> void:
	var red := Color(0.74, 0.16, 0.12)
	_h_card(b, w, 0.16, 0, 0, 0.005, STONEC if rich == 1 else Color(0.14, 0.46, 0.48), MB.DRESSED if rich == 1 else MB.GLAZE)
	_h_card(b, w, 0.09, 0, h - 0.1, 0.006, C_GREEN if rich == 1 else ROYAL, MB.CARVE, 1.11)
	_h_card(b, door, h - 0.16, 0, 0, 0.011, LAMPC, MB.GLOW, 1.0, 0.2)
	for s: float in [-1.0, 1.0]:
		var old := _h_in(b, s * door * 0.5, 0, 0.02, -s * 0.85)   # door leaf standing open
		b.box(door * 0.46, h - 0.18, 0.02, s * door * 0.23, 0, 0, red, MB.WOOD)
		for k in 6:   # gilt studs
			_h_card(b, 0.018, 0.018, s * door * (0.14 + 0.18 * (k % 2)), 0.1 + 0.12 * (k >> 1), 0.014, ROYAL, MB.GOLD)
		b.base = old
		b.box(0.04, h - 0.14, 0.035, s * (door * 0.5 + 0.02), 0, 0.012, red.darkened(0.2), MB.WOOD)
		if w > door + 0.55:
			_c_moon(b, s * (door * 0.5 + (w - door) * 0.29), 0.31, 0.004, minf(0.1, (w - door) * 0.16), C_WHITE if rich < 3 else ROYAL, C_GREEN)
	b.box(door + 0.12, 0.035, 0.04, 0, h - 0.17, 0.014, red.darkened(0.2), MB.WOOD)

static func _c_tokong(b: MB) -> void:
	# Southern Hokkien temple: hall with red columns under a swallow-tail ridge, bronze censer, lions, lanterns,
	# joss-paper furnace. Level 1 a single shrine hall; level 2 adds a gate hall and courtyard walls;
	# level 3 two grand halls with split roofs, porcelain dragons and gilding.
	var lvl := LV
	var red := Color(0.76, 0.15, 0.11)
	var tile: Color = [Color(0.76, 0.4, 0.26), Color(0.84, 0.4, 0.2), Color(0.15, 0.52, 0.36)][lvl - 1]
	var wall: Color = [Color(0.93, 0.84, 0.68), Color(0.95, 0.8, 0.6), Color(0.86, 0.34, 0.24)][lvl - 1]
	var goldm := MB.GOLD if lvl >= 2 else MB.LIMEWASH
	var goldc := ROYAL if lvl >= 2 else C_GREEN
	var cx := 1.5
	var w: float = [1.5, 1.86, 2.1][lvl - 1]
	var pl: float = [0.12, 0.2, 0.28][lvl - 1]
	var h: float = [0.62, 0.7, 0.78][lvl - 1]
	var z0 := 0.2
	var zb := 0.92    # wall line of the main hall
	var zp := 1.16     # its front columns
	# court
	if lvl == 1:
		b.box(1.3, 0.03, 1.55, cx, 0, 2.15, STONEC, MB.STONE)
	else:
		_c_paving(b, 0.1, 1.3, 2.9, 2.96, 12, Color(0.86, 0.8, 0.7), Color(0.78, 0.5, 0.38) if lvl == 2 else Color(0.7, 0.36, 0.28))
	# main hall on its platform
	b.box(w + 0.2, pl, zp + 0.2 - z0, cx, 0, (z0 + zp) * 0.5, STONEC, MB.DRESSED)
	b.box(w + 0.24, 0.025, zp + 0.24 - z0, cx, pl - 0.02, (z0 + zp) * 0.5, C_WHITE, MB.DRESSED)
	b.box(w, h, zb - z0, cx, pl, (zb + z0) * 0.5, wall, MB.PLASTER if lvl < 3 else MB.BRICK, Vector3.ZERO, 0.1)
	var old := _h_in(b, cx, pl, zb)
	_c_hallfront(b, w, h, lvl, 0.4)
	b.base = old
	old = _h_in(b, cx + w * 0.5, pl, (zb + z0) * 0.5, PI * 0.5)
	_c_moon(b, 0, 0.36, 0.004, 0.13, C_WHITE if lvl < 3 else ROYAL, C_GREEN)
	_h_card(b, zb - z0, 0.13, 0, 0, 0.005, STONEC.darkened(0.1), MB.DRESSED)
	b.base = old
	for k in 4:
		var x := cx - w * 0.5 + 0.05 + (w - 0.1) * k / 3.0
		b.cyl(0.05, 0.055, 0.05, x, pl, zp, STONEC, MB.DRESSED, 8)
		b.cyl(0.032, 0.034, h - 0.05, x, pl + 0.05, zp, red, MB.WOOD, 8)
		b.box(0.09, 0.03, 0.14, x, pl + h - 0.07, zp, goldc, goldm)
		if lvl == 3:   # gilt cloud scroll winding up the column
			var sp := PackedVector3Array()
			for q in 9:
				sp.append(Vector3(x + cos(q * 0.9 + k) * 0.036, pl + 0.1 + q * 0.055, zp + sin(q * 0.9 + k) * 0.036))
			b.tube(sp, 0.01, ROYAL, MB.GOLD, 3, -1.0, 0.1, false)
	b.box(w + 0.06, 0.06, 0.06, cx, pl + h - 0.05, zp, red.darkened(0.1), MB.WOOD)
	_h_strip(b, PackedVector3Array([Vector3(cx - w * 0.5, pl + h - 0.05, zp + 0.034), Vector3(cx + w * 0.5, pl + h - 0.05, zp + 0.034)]), 0.07, Vector3(0, 0, 1), goldc.lightened(0.05), MB.CARVE, 1.7)
	b.box(w - 0.1, 0.05, zp - zb, cx, pl + h - 0.03, (zp + zb) * 0.5, red.darkened(0.25), MB.WOOD)
	_stairs(b, cx, zp + 0.1, 0.42, pl, 2, false)
	var ry := pl + h + 0.02
	var rd := zp - z0 + 0.4
	var rz := (zp + z0) * 0.5
	if lvl == 1:
		_c_swallow(b, w + 0.26, 0.4, rd, cx, ry, rz, tile, 1, 0.09)
	else:
		# lower wings, then the raised centre bay
		_c_swallow(b, w + 0.26, 0.38, rd, cx, ry, rz, tile.darkened(0.05), 2, 0.1)
		b.box(w * 0.56, 0.34, 0.6, cx, ry + 0.12, rz, wall, MB.PLASTER)
		old = _h_in(b, cx, ry + 0.33, rz + 0.3)
		_h_card(b, w * 0.5, 0.1, 0, 0, 0.005, LAMPC, MB.GLOW, 1.0, 0.0)
		for k in 7:
			_h_card(b, 0.02, 0.1, w * 0.5 * (k / 6.0 - 0.5), 0, 0.01, red, MB.COL)
		b.base = old
		_c_swallow(b, w * 0.64, 0.36, 0.86, cx, ry + 0.45, rz, tile, lvl, 0.1)
	_c_plaque(b, cx, pl + h - 0.16, zp + 0.06, 0.5 if lvl > 1 else 0.4, 4 if lvl > 1 else 3)
	for s: float in [-1.0, 1.0]:
		_h_lantern(b, cx + s * (w * 0.5 - 0.17), pl + h - 0.02, zp + 0.09, 1.1)
	if lvl == 1:
		_c_urn(b, cx, 0.03, 2.0, 0.9)
		_c_lion(b, cx - 0.52, 1.62, 0.95)
		_c_lion(b, cx + 0.52, 1.62, 0.95)
		_c_burner(b, 2.56, 1.9, 1, tile)
		for s: float in [-1.0, 1.0]:   # gate posts with lanterns
			b.box(0.1, 0.5, 0.1, cx + s * 0.62, 0, 2.82, red, MB.WOOD)
			b.box(0.15, 0.03, 0.15, cx + s * 0.62, 0.5, 2.82, STONEC, MB.DRESSED)
			b.lathe(PackedVector2Array([Vector2(0.035, 0), Vector2(0.075, 0.045), Vector2(0.075, 0.09), Vector2(0.035, 0.135)]), cx + s * 0.62, 0.53, 2.82, Color(1.0, 0.27, 0.15), MB.GLOW, 8, Vector3.ZERO, 0.1)
			b.cyl(0.0, 0.05, 0.05, cx + s * 0.62, 0.665, 2.82, ROYAL, MB.GOLD, 6)
			_w_wattle(b, Vector2(cx + s * 0.7, 2.82), Vector2(cx + s * 1.36, 2.82), 0.2, Color(0.76, 0.6, 0.36))
		Props.plant_pot(b, 0.4, 0, 1.75, Color(0.14, 0.34, 0.62))
		Props.plant_pot(b, 0.42, 0, 2.4, Color(0.72, 0.36, 0.24))
		return
	# side walls of the courtyard
	_c_wall(b, 2.84, 1.12, 1.9, true, 0.36, 1, wall, tile, lvl == 3)
	_c_wall(b, 0.16, 1.12, 1.9, true, 0.36, 1, wall, tile, lvl == 3)
	# gate hall
	var gw: float = 1.12 if lvl == 2 else 1.3
	var gz := 1.96      # its front wall
	var gh: float = 0.56 if lvl == 2 else 0.6
	b.box(gw + 0.1, 0.1, 0.62, cx, 0, gz - 0.02, STONEC, MB.PLASTER)
	b.box(gw, gh, 0.26, cx, 0.1, gz - 0.13, wall, MB.PLASTER if lvl < 3 else MB.BRICK, Vector3.ZERO, 0.1)
	old = _h_in(b, cx, 0.1, gz)
	_c_hallfront(b, gw, gh, lvl, 0.34)
	b.base = old
	for s: float in [-1.0, 1.0]:
		var x := cx + s * (gw * 0.5 - 0.04)
		b.cyl(0.045, 0.05, 0.04, x, 0.1, gz + 0.2, STONEC, MB.DRESSED, 7)
		b.cyl(0.027, 0.029, gh - 0.04, x, 0.14, gz + 0.2, red, MB.WOOD, 7)
		b.box(0.075, 0.03, 0.12, x, gh + 0.03, gz + 0.2, ROYAL, MB.GOLD)
		_h_lantern(b, cx + s * 0.34, gh + 0.07, gz + 0.26, 1.05)
	b.box(gw + 0.06, 0.05, 0.05, cx, gh + 0.06, gz + 0.2, red.darkened(0.1), MB.WOOD)
	_c_plaque(b, cx, gh - 0.02, gz + 0.26, 0.4, 3, Color(0.5, 0.08, 0.07) if lvl == 3 else Color(0.1, 0.12, 0.2))
	if lvl == 2:
		_c_swallow(b, gw + 0.26, 0.28, 0.72, cx, gh + 0.12, gz, tile, 2, 0.09)
		for s: float in [-1.0, 1.0]:
			_c_wall(b, cx + s * (gw * 0.25 + 0.68), 2.0, 1.36 - gw * 0.5, false, 0.36, 1, wall, tile)
	else:
		# flanking bays under their own lower roofs
		for s: float in [-1.0, 1.0]:
			var x := cx + s * 0.98
			b.box(0.66, 0.5, 0.3, x, 0.0, gz - 0.13, wall, MB.BRICK, Vector3.ZERO, 0.1)
			old = _h_in(b, x, 0.1, gz + 0.02)
			_h_card(b, 0.66, 0.1, 0, -0.1, 0.005, Color(0.14, 0.46, 0.48), MB.GLAZE)
			_c_moon(b, 0, 0.17, 0.004, 0.1, ROYAL, C_GREEN)
			b.base = old
			_h_roof(b, 0.78, 0.2, 0.54, x, 0.5, gz - 0.08, tile.darkened(0.05), false, 0.05, {"mat": MB.TILE, "trim": ROYAL, "tmat": MB.GOLD, "cap": Color(0.12, 0.46, 0.52), "cmat": MB.GLAZE, "gable": Color(0.82, 0.3, 0.2), "vent": false, "fin": false, "fret": false, "capr": 0.028, "inset": 0.06, "thick": 0.04})
		_c_swallow(b, gw + 0.24, 0.3, 0.74, cx, gh + 0.14, gz + 0.02, tile, 3, 0.1)
	# forecourt
	_c_urn(b, cx, 0.03, 2.66, 0.85)
	_c_lion(b, cx - 0.52, 2.5, 1.0)
	_c_lion(b, cx + 0.52, 2.5, 1.0)
	_c_burner(b, 2.58, 2.56, 2 if lvl == 2 else 3, tile)
	_h_topiary(b, 0.36, 2.4)
	Props.plant_pot(b, 0.32, 0.03, 2.72, Color(0.14, 0.34, 0.62))
	if lvl == 3:
		for s: float in [-1.0, 1.0]:   # lantern posts at the corners of the forecourt
			var x := 0.16 if s < 0.0 else 2.86
			var z := 2.88 if s < 0.0 else 2.2
			b.box(0.045, 0.72, 0.045, x, 0, z, red, MB.WOOD)
			b.box(0.2, 0.03, 0.03, x - s * 0.06, 0.7, z, ROYAL, MB.GOLD)
			_h_lantern(b, x - s * 0.13, 0.7, z, 1.1)

# ---- kuil ----

## Swag of marigold and jasmine between two points.
static func _c_garland(b: MB, p0: Vector3, p1: Vector3, sag: float, n := 8, r := 0.016) -> void:
	b.sway = 0.12
	var prev := p0
	for k in n:
		var t := (k + 1.0) / n
		var p := p0.lerp(p1, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0)
		b.tube(PackedVector3Array([prev, p]), r, C_MARI if k % 3 != 1 else Color(0.99, 0.97, 0.9), MB.ROPE, 3, -1.0, 0.2, false)
		prev = p
	b.sway = 0.0

## Fresh mango leaves strung over a doorway (thoranam).
static func _c_mango(b: MB, x0: float, x1: float, y: float, z: float, ln := 0.075) -> void:
	var n := maxi(3, int(round((x1 - x0) / 0.042)))
	b.box(x1 - x0, 0.014, 0.014, (x0 + x1) * 0.5, y, z, C_MARI, MB.ROPE)
	b.sway = 0.15
	for k in n:
		var x := x0 + (x1 - x0) * (k + 0.5) / n
		_w_poly(b, PackedVector3Array([Vector3(x - 0.013, y, z + 0.008), Vector3(x + 0.013, y, z + 0.008), Vector3(x + 0.009, y - ln * 0.6, z + 0.012), Vector3(x, y - ln, z + 0.012), Vector3(x - 0.009, y - ln * 0.6, z + 0.012)]), Color(0.3, 0.58, 0.2).lightened(0.12 * (k % 2)), MB.LEAF, Vector3(0, 0, 1))
	b.sway = 0.0

## Kolam: rice-flour drawing on the ground, a lotus of outlined petals in a ring of dots.
static func _c_kolam(b: MB, x: float, y: float, z: float, r: float, rich := 1) -> void:
	var up := Vector3.UP
	var white := Color(1.0, 0.99, 0.95)
	if rich >= 2:
		_w_disc(b, Vector3(x, y, z), up, r * 1.04, Color(0.72, 0.3, 0.2), MB.COL, 16)
	for q in (2 if rich >= 2 else 1):
		var rr := r * (1.0 - 0.36 * q)
		for k in 8:
			var a := TAU * (k + 0.5 * q) / 8.0
			var d := Vector3(cos(a), 0, sin(a))
			var s := Vector3(-sin(a), 0, cos(a))
			var o := Vector3(x, y + 0.004 + 0.008 * q, z)
			for lay in 2:
				var m := 1.0 - 0.3 * lay
				var c: Color = white if lay == 0 else (C_JOY[(k + q * 2) % 6] if rich >= 2 else Color(0.8, 0.62, 0.44))
				var mid := o + d * rr * 0.58 + up * 0.004 * lay
				_w_poly(b, PackedVector3Array([mid - d * rr * 0.4 * m, mid + s * rr * 0.19 * m, mid + d * rr * 0.4 * m, mid - s * rr * 0.19 * m]), c, MB.COL, up)
			if q == 0:
				var p := o + d.rotated(up, PI / 8.0) * r * 0.93
				_w_poly(b, PackedVector3Array([p + d * r * 0.05, p + s * r * 0.05, p - d * r * 0.05, p - s * r * 0.05]), white, MB.COL, up)
	_w_disc(b, Vector3(x, y + 0.022, z), up, r * 0.15, C_MARI, MB.COL, 8)

## Tall brass oil lamp (kuthu vilakku) with five wicks.
static func _c_vilakku(b: MB, x: float, y: float, z: float, s := 1.0) -> void:
	b.lathe(PackedVector2Array([Vector2(0.075, 0) * s, Vector2(0.07, 0.02) * s, Vector2(0.02, 0.07) * s, Vector2(0.028, 0.12) * s, Vector2(0.013, 0.16) * s, Vector2(0.013, 0.26) * s, Vector2(0.03, 0.29) * s, Vector2(0.014, 0.32) * s, Vector2(0.078, 0.37) * s, Vector2(0.02, 0.38) * s, Vector2(0.026, 0.42) * s, Vector2(0.003, 0.48) * s]), x, y, z, ROYAL, MB.GOLD, 7, Vector3.ZERO, 0.15)
	for k in 5:
		var a := TAU * k / 5.0 + 0.3
		b.flame(x + cos(a) * 0.066 * s, y + 0.372 * s, z + sin(a) * 0.066 * s, 0.02 * s, 0.075 * s, 1, 0, 0.3 * s if k == 0 else 0.0)

## Gilded water-pot finial (kalasam).
static func _c_kalasam(b: MB, x: float, y: float, z: float, s := 1.0, seg := 6) -> void:
	b.lathe(PackedVector2Array([Vector2(0.02, 0) * s, Vector2(0.042, 0.03) * s, Vector2(0.018, 0.06) * s, Vector2(0.026, 0.075) * s, Vector2(0.002, 0.13) * s]), x, y, z, ROYAL, MB.GOLD, seg, Vector3.ZERO, 0.1)

## Banana plant tied beside a doorway.
static func _c_banana(b: MB, x: float, z: float, h: float, ry := 0.0) -> void:
	b.lathe(PackedVector2Array([Vector2(0.04, 0), Vector2(0.03, h * 0.6), Vector2(0.018, h)]), x, 0, z, Color(0.6, 0.68, 0.36), MB.PEEL, 5, Vector3.ZERO, 0.4)
	b.sway = 0.5
	for k in 6:
		b.frond(h * 0.62, 0.16, 0.6, x, h - 0.03, z, ry + TAU * k / 6.0, 0.6 + 0.35 * (k % 2), Color(0.28, 0.54, 0.2), Color(0.58, 0.76, 0.3), true, 0.35)
	b.sway = 0.0

## One storey of a temple tower: painted wall with niches and pilasters on the two seen faces, a moulded cornice
## with little arched gables. y is its foot; returns the height of the next one.
static func _c_tier(b: MB, x: float, y: float, z: float, w: float, d: float, h: float, k: int, rich: int) -> float:
	var body: Color = C_JOY[k % 6]
	var alt: Color = C_JOY[(k + 2) % 6]
	b.box(w, h, d, x, y, z, body.lerp(C_WHITE, 0.2), MB.LIMEWASH, Vector3.ZERO, 0.15)
	for f in 2:
		var ln := w if f == 0 else d
		var old := _h_in(b, x + (w * 0.5 if f == 1 else 0.0), y, z + (d * 0.5 if f == 0 else 0.0), PI * 0.5 * f)
		var n := maxi(3, int(round(ln / 0.15)))
		n += 1 - n % 2
		for i in n:
			var u := (i - (n - 1) * 0.5) * ln / n
			if i == n >> 1:   # the middle opening of every storey holds a lamp
				_c_arch(b, ln / n * 0.8, h * 0.82, u, 0.012, 0.012, C_WHITE, MB.LIMEWASH, 5)
				_c_arch(b, ln / n * 0.5, h * 0.62, u, 0.012, 0.018, LAMPC, MB.GLOW, 5)
			else:   # painted niche with a rosette
				_c_arch(b, ln / n * 0.68, h * 0.72, u, 0.015, 0.008, alt if i % 2 == 0 else C_JOY[(k + 4) % 6], MB.LIMEWASH, 4)
				_w_disc(b, Vector3(u, h * 0.36, 0.014), Vector3(0, 0, 1), ln / n * 0.19, C_WHITE if rich < 3 else ROYAL, MB.LIMEWASH if rich < 3 else MB.GOLD, 6)
		for i in n + 1:
			_h_card(b, 0.022, h, (float(i) / n - 0.5) * (ln - 0.02), 0, 0.022, C_WHITE if rich < 3 else C_JOY[2], MB.LIMEWASH)
		b.base = old
	b.box(w + 0.05, 0.022, d + 0.05, x, y + h, z, C_WHITE, MB.LIMEWASH)
	b.box(w + 0.12, 0.016, d + 0.12, x, y + h + 0.022, z, C_WHITE if rich < 3 else ROYAL, MB.LIMEWASH if rich < 3 else MB.GOLD)
	b.box(w + 0.1, 0.03, d + 0.1, x, y + h + 0.038, z, C_JOY[(k + 1) % 6], MB.LIMEWASH, Vector3.ZERO, 0.2)
	var m := maxi(2, int(round(w / 0.2)))
	for i in m:
		_c_arch(b, 0.07, 0.06, x + ((i + 0.5) / m - 0.5) * w, y + h + 0.014, z + d * 0.5 + 0.06, C_JOY[(k + 3) % 6], MB.LIMEWASH, 4)
	return y + h + 0.068

## Small domed pavilions on the three seen corners.
static func _c_corner_domes(b: MB, x: float, y: float, z: float, w: float, d: float, s: float, k: int) -> void:
	for c: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:
		b.lathe(PackedVector2Array([Vector2(0.034, 0) * s, Vector2(0.034, 0.05) * s, Vector2(0.05, 0.065) * s, Vector2(0.04, 0.1) * s, Vector2(0.002, 0.14) * s]), x + c.x * w * 0.5, y, z + c.y * d * 0.5, C_JOY[(k + 5) % 6], MB.LIMEWASH, 5, Vector3.ZERO, 0.2)

## Barrel-vaulted crown of a gopuram (sala) with horseshoe gables and a row of kalasams.
static func _c_sala(b: MB, x: float, y: float, z: float, w: float, d: float, h: float, n: int, rich: int) -> void:
	var out := PackedVector2Array()
	for k in 8:
		var a := PI * k / 7.0
		out.append(Vector2(cos(a) * d * 0.5, sin(a) * h))
	b.extrude(out, w, x, y, z, C_JOY[0] if rich < 3 else Color(0.12, 0.56, 0.6), MB.LIMEWASH, Vector3(0, PI * 0.5, 0), 0.3)
	for k in 5:   # ribs
		var pts := PackedVector3Array()
		for p in out:
			pts.append(Vector3(x + (k / 4.0 - 0.5) * (w - 0.03), y + p.y + 0.003, z + p.x))
		b.tube(pts, 0.012, C_JOY[2] if rich < 3 else ROYAL, MB.LIMEWASH if rich < 3 else MB.GOLD, 3, -1.0, 0.1, false)
	var old := _h_in(b, x + w * 0.5, y, z, PI * 0.5)
	_c_arch(b, d * 0.86, h * 0.92, 0, 0, 0.012, C_JOY[1], MB.LIMEWASH)
	_c_arch(b, d * 0.55, h * 0.66, 0, 0, 0.018, C_JOY[2], MB.LIMEWASH)
	_c_arch(b, d * 0.28, h * 0.42, 0, 0, 0.024, LAMPC, MB.GLOW)
	b.base = old
	_c_arch(b, 0.17, h * 0.95, x, y, z + d * 0.5 + 0.03, C_JOY[1], MB.LIMEWASH)   # front medallion
	_c_arch(b, 0.11, h * 0.68, x, y, z + d * 0.5 + 0.036, ROYAL, MB.GOLD)
	for k in n:
		_c_kalasam(b, x + ((k + 0.5) / n - 0.5) * w * 0.92, y + h - 0.006, z, 1.0)

static func _c_kuil(b: MB) -> void:
	# South Indian temple: gopuram gate tower, pillared mandapa, domed vimana over the sanctum, brass lamps,
	# flagstaff, kolam, garlands and banana plants. The ornament is flowers, niches and colour only.
	# Level 1 modest shrine and gateway; level 2 tower of three storeys; level 3 five storeys, gilding, full colour.
	var lvl := LV
	var cx := 1.5
	var goldc: Color = [C_WHITE, C_JOY[2], ROYAL][lvl - 1]
	var goldm: float = MB.GOLD if lvl == 3 else MB.LIMEWASH
	var wall: Color = [Color(0.95, 0.88, 0.7), Color(0.98, 0.84, 0.52), Color(0.99, 0.8, 0.48)][lvl - 1]
	var fy := 0.0 if lvl == 1 else 0.03
	# court
	if lvl == 1:
		b.box(0.62, 0.025, 1.3, cx, 0, 2.3, Color(0.8, 0.62, 0.44), MB.EARTH)
		b.box(1.8, 0.02, 0.62, cx, 0, 2.66, Color(0.8, 0.62, 0.44), MB.EARTH)
	else:
		_c_paving(b, 0.1, 0.12, 2.9, 2.96, 10, Color(0.9, 0.8, 0.64), Color(0.82, 0.56, 0.42) if lvl == 2 else Color(0.8, 0.44, 0.34))
	# sanctum and vimana
	var sz := 0.52
	var sw := 0.8
	var sh: float = [0.6, 0.74, 0.8][lvl - 1]
	b.box(sw + 0.14, 0.14, sw + 0.1, cx, 0, sz, STONEC, MB.PLASTER)
	b.box(sw, sh, sw - 0.04, cx, 0.1, sz, wall, MB.PLASTER, Vector3.ZERO, 0.1)
	var old := _h_in(b, cx + sw * 0.5, 0.14, sz, PI * 0.5)
	for k in 5:   # red and white temple stripes along the plinth
		_h_card(b, 0.075, 0.2, (k - 2) * 0.15, 0, 0.005, Color(0.76, 0.2, 0.14), MB.LIMEWASH)
	# blind niche flanked by pilasters on the sanctum wall
	_c_arch(b, 0.26, sh - 0.3, 0, 0.23, 0.008, C_JOY[0], MB.LIMEWASH)
	_c_arch(b, 0.17, sh - 0.4, 0, 0.23, 0.014, LAMPC, MB.GLOW)
	_c_archrim(b, 0.26, sh - 0.3, 0, 0.23, 0.01, 0.018, goldc, goldm)
	for k in 4:
		var px: float = [-0.34, -0.19, 0.19, 0.34][k]
		b.box(0.04, sh - 0.24, 0.024, px, 0.2, 0.008, C_JOY[1] if lvl > 1 else C_WHITE, MB.LIMEWASH)
		b.box(0.065, 0.03, 0.035, px, sh - 0.08, 0.01, goldc, goldm)
	b.box(sw, 0.025, 0.03, 0, 0.2, 0.008, goldc, goldm)
	b.base = old
	var vy := 0.1 + sh
	b.box(sw + 0.1, 0.04, sw + 0.06, cx, vy, sz, C_JOY[1], MB.LIMEWASH)
	vy += 0.04
	var vw := sw - 0.14
	for k in mini(lvl, 2):
		vy = _c_tier(b, cx, vy, sz, vw, vw, 0.17, k + 1, lvl)
		_c_corner_domes(b, cx, vy, sz, vw, vw, 0.9, k)
		vw -= 0.15
	# eight-sided dome on a waisted neck
	var dr := vw * 0.5 + 0.03
	b.lathe(PackedVector2Array([Vector2(dr * 0.8, 0), Vector2(dr * 0.8, 0.06), Vector2(dr * 1.18, 0.085), Vector2(dr * 1.2, 0.12), Vector2(dr * 1.02, 0.2), Vector2(dr * 0.6, 0.275), Vector2(dr * 0.18, 0.3)]), cx, vy, sz, C_JOY[0] if lvl < 3 else ROYAL, goldm, 8, Vector3.ZERO, 0.3)
	b.torus(dr * 1.18, 0.014, cx, vy + 0.1, sz, C_JOY[1], MB.LIMEWASH, 8, 4)
	for k in 4:
		var a := PI * 0.5 * k
		b.sph(0.045, cx + cos(a) * dr * 1.08, vy + 0.15, sz + sin(a) * dr * 1.08, C_JOY[2] if lvl < 3 else C_JOY[1], MB.LIMEWASH, Vector3(1, 1.2, 1), 5, 3)
	_c_kalasam(b, cx, vy + 0.29, sz, 1.35, 7)
	# pillared hall
	var hw: float = [1.2, 1.62, 1.8][lvl - 1]
	var hz0 := 0.92
	var hz1: float = 1.55 if lvl == 1 else 1.62
	var hc := (hz0 + hz1) * 0.5
	var hd := hz1 - hz0
	var hh := 0.6
	b.box(hw + 0.14, 0.09, hd + 0.12, cx, 0, hc, STONEC, MB.PLASTER)
	b.box(hw + 0.04, 0.14, hd + 0.02, cx, 0, hc, C_OXIDE, MB.LIMEWASH)
	# polished floor with a cream border and an inlaid lotus
	b.quad(hw - 0.1, hd - 0.1, cx, 0.145, hc, Color(0.96, 0.84, 0.6), MB.LIMEWASH)
	b.quad(hw - 0.16, hd - 0.16, cx, 0.15, hc, Color(0.78, 0.34, 0.24), MB.LIMEWASH)
	for q in 3:
		_c_kolam(b, cx + (q - 1) * hw * 0.31, 0.155, hc + 0.03, 0.13, 1)
	b.box(hw, hh, 0.05, cx, 0.14, hz0 + 0.02, wall.darkened(0.08), MB.PLASTER)
	old = _h_in(b, cx, 0.14, hz0 + 0.046)
	_c_arch(b, 0.34, 0.5, 0, 0, 0.006, LAMPC, MB.GLOW)
	_c_archrim(b, 0.34, 0.5, 0, 0, 0.012, 0.022, goldc, goldm)
	b.base = old
	for k in 5:
		if k == 4:
			b.box(0.07, hh, 0.07, cx + hw * 0.5 - 0.06, 0.14, hz0 + 0.12, C_JOY[0], MB.LIMEWASH)
			break
		var x := cx - hw * 0.5 + 0.06 + (hw - 0.12) * k / 3.0
		var z := hz1 - 0.06
		var pc: Color = C_WHITE if lvl == 1 else C_JOY[[0, 1, 1, 0][k]]
		b.box(0.1, 0.09, 0.1, x, 0.14, z, goldc, goldm)
		b.cyl(0.033, 0.036, hh - 0.16, x, 0.23, z, pc, MB.LIMEWASH, 8)
		b.torus(0.036, 0.009, x, 0.42, z, goldc, goldm, 7, 3)
		b.lathe(PackedVector2Array([Vector2(0.034, 0), Vector2(0.06, 0.035), Vector2(0.075, 0.06)]), x, 0.14 + hh - 0.075, z, goldc, goldm, 6)
		if k < 3:
			_c_garland(b, Vector3(x, 0.71, z + 0.05), Vector3(x + (hw - 0.12) / 3.0, 0.71, z + 0.05), 0.09, 8)
	var ry := 0.14 + hh
	if lvl == 1:
		b.box(hw + 0.04, 0.05, hd + 0.04, cx, ry, hc, WM, MB.WOOD)
		_h_limas(b, hw + 0.3, 0.34, hd + 0.32, cx, ry + 0.04, hc, C_TERRA.darkened(0.08), 0.7, {"mat": MB.TILE, "cap": C_WHITE, "cmat": MB.LIMEWASH, "capr": 0.024})
		for s: float in [-1.0, 1.0]:
			_c_kalasam(b, cx + s * 0.33, ry + 0.4, hc, 0.8)
	else:
		b.box(hw + 0.16, 0.05, hd + 0.14, cx, ry, hc, C_JOY[1], MB.LIMEWASH, Vector3.ZERO, 0.3)
		b.box(hw + 0.08, 0.05, hd + 0.06, cx, ry + 0.05, hc, C_WHITE, MB.LIMEWASH)
		b.quad(hw - 0.06, hd - 0.06, cx, ry + 0.106, hc, Color(0.78, 0.44, 0.32), MB.BRICK)
		# painted parapet of arched niches with small domes at the corners
		for f in 2:
			var ln := hw if f == 0 else hd
			old = _h_in(b, cx + (hw * 0.5 if f == 1 else 0.0), ry + 0.1, hc + (hd * 0.5 if f == 0 else 0.0), PI * 0.5 * f)
			b.box(ln, 0.1, 0.05, 0, 0, -0.02, wall, MB.LIMEWASH)
			b.box(ln + 0.03, 0.02, 0.08, 0, 0.1, -0.02, goldc, goldm)
			var n := int(round(ln / 0.15))
			for k in n:
				_c_arch(b, 0.09, 0.085, ((k + 0.5) / n - 0.5) * ln, 0.004, 0.009, C_JOY[(k + f) % 6], MB.LIMEWASH, 4)
			b.base = old
		_c_corner_domes(b, cx, ry + 0.12, hc, hw - 0.04, hd - 0.04, 1.25, 2)
		# arched panel over the entrance
		old = _h_in(b, cx, ry + 0.1, hz1 + 0.05)
		_c_arch(b, 0.42, 0.27, 0, 0, 0.0, C_JOY[0], MB.LIMEWASH)
		_c_arch(b, 0.32, 0.21, 0, 0, 0.006, C_JOY[1], MB.LIMEWASH)
		_w_disc(b, Vector3(0, 0.1, 0.014), Vector3(0, 0, 1), 0.06, ROYAL, MB.GOLD, 8)
		_c_archrim(b, 0.42, 0.27, 0, 0, 0.0, 0.018, goldc, goldm)
		b.base = old
	for k in 2:
		b.box(0.46, 0.09 - 0.045 * k, 0.08, cx, 0, hz1 + 0.09 + 0.08 * k, STONEC, MB.PLASTER)
	# gateway
	var gz: float = 2.24 if lvl > 1 else 2.3
	var gw: float = [0.92, 1.0, 1.1][lvl - 1]
	var gd: float = [0.24, 0.44, 0.5][lvl - 1]
	var bh := 0.56
	for s: float in [-1.0, 1.0]:
		var x := cx + s * (gw * 0.5 + 0.15) * 0.5
		var jw := gw * 0.5 - 0.15
		b.box(jw + 0.06, 0.09, gd + 0.06, x, 0, gz, STONEC, MB.PLASTER)
		b.box(jw, bh, gd, x, 0.03, gz, wall, MB.PLASTER, Vector3.ZERO, 0.1)
		for k in 3:   # banded pilasters
			b.box(0.035, bh - 0.09, 0.024, x + (k - 1) * jw * 0.4, 0.1, gz + gd * 0.5 + 0.008, C_JOY[1] if lvl > 1 else Color(0.76, 0.2, 0.14), MB.LIMEWASH)
		b.box(jw + 0.045, 0.03, gd + 0.045, x, 0.3, gz, goldc, goldm)
	for f in 3:
		b.box(0.024, bh - 0.1, 0.035, cx + gw * 0.5 + 0.008, 0.1, gz + (f - 1) * gd * 0.38, C_JOY[0] if lvl > 1 else Color(0.76, 0.2, 0.14), MB.LIMEWASH)
	b.box(gw - 0.01, 0.12, gd - 0.01, cx, bh - 0.09, gz, wall, MB.PLASTER, Vector3.ZERO, 0.1)
	_h_card(b, 0.32, bh - 0.1, cx, 0.03, gz - gd * 0.3, LAMPC.darkened(0.15), MB.GLOW)   # lamplight in the passage
	b.box(gw + 0.12, 0.05, gd + 0.12, cx, 0.03 + bh, gz, C_JOY[0], MB.LIMEWASH, Vector3.ZERO, 0.3)
	b.box(gw + 0.06, 0.02, gd + 0.06, cx, 0.08 + bh, gz, goldc, goldm)
	_c_mango(b, cx - 0.16, cx + 0.16, bh - 0.08, gz + gd * 0.5 + 0.012)
	var gy := 0.1 + bh
	var nt: int = [1, 3, 5][lvl - 1]
	var tw := gw - 0.1
	var td := gd - 0.04
	for k in nt:
		gy = _c_tier(b, cx, gy, gz, tw, td, 0.2 if lvl == 1 else (0.28 if lvl == 2 else 0.29 - 0.022 * k), k, lvl)
		if k < nt - 1:
			_c_corner_domes(b, cx, gy - 0.004, gz, tw, td, 0.95 - 0.07 * k, k)
		tw *= 0.86
		td *= 0.88
	_c_sala(b, cx, gy, gz, tw * 1.08, td * 1.04, 0.2 if lvl > 1 else 0.15, nt if lvl > 1 else 3, lvl)
	# compound wall
	for s: float in [-1.0, 1.0]:
		var xa := cx + s * (gw * 0.5 + 0.02)
		var xb := cx + s * 1.4
		_c_wall(b, (xa + xb) * 0.5, gz, absf(xb - xa), false, 0.26, 2, C_WHITE, C_JOY[2] if lvl > 1 else C_WHITE, lvl == 3)
	if lvl > 1:
		_c_wall(b, 2.86, 1.18, 2.04, true, 0.26, 2, C_WHITE, C_JOY[2], lvl == 3)
	# flagstaff (kodimaram) with its three crossbars
	var fx := 2.6
	var fz := 1.5
	var fh: float = [1.0, 1.45, 1.75][lvl - 1]
	b.box(0.26, 0.07, 0.26, fx, 0, fz, STONEC, MB.PLASTER)
	b.box(0.18, 0.1, 0.18, fx, 0.07, fz, C_JOY[1] if lvl > 1 else C_WHITE, MB.LIMEWASH)
	b.cyl(0.02, 0.028, fh - 0.17, fx, 0.17, fz, WM if lvl == 1 else ROYAL, MB.WOOD if lvl == 1 else MB.GOLD, 7)
	for k in int(fh / 0.24):
		b.torus(0.03, 0.008, fx, 0.26 + k * 0.2, fz, ROYAL, MB.GOLD, 6, 3)
	for k in 3:
		b.box(0.2, 0.014, 0.03, fx + 0.1, fh - 0.03 - k * 0.05, fz, ROYAL, MB.GOLD)
	_c_kalasam(b, fx, fh, fz, 0.8)
	_w_pennant(b, fx, fh - 0.18, fz, Vector3(0.8, 0, 0.6), 0.34, 0.15, Color(0.95, 0.42, 0.1))
	# forecourt
	_c_kolam(b, cx, 0.036, 2.74, 0.2 if lvl < 3 else 0.225, lvl)
	for s: float in [-1.0, 1.0]:
		_c_vilakku(b, cx + s * 0.4, 0.03, 2.72, 0.95 if lvl > 1 else 0.8)
		_c_banana(b, cx + s * (gw * 0.5 + 0.11), gz + gd * 0.5 + 0.1, 0.6 if lvl > 1 else 0.5, s)
	_c_garland(b, Vector3(cx - gw * 0.5, 0.55, gz + gd * 0.5 + 0.05), Vector3(cx - 0.17, bh - 0.02, gz + gd * 0.5 + 0.05), 0.07, 6)
	_c_garland(b, Vector3(cx + 0.17, bh - 0.02, gz + gd * 0.5 + 0.05), Vector3(cx + gw * 0.5, 0.55, gz + gd * 0.5 + 0.05), 0.07, 6)
	# baskets of marigold, jasmine and roses, coconuts
	Props.basket(b, 2.42, fy, 2.72, C_MARI)
	Props.basket(b, 2.66, fy, 2.64, Color(0.99, 0.97, 0.9))
	Props.basket(b, 2.64, fy, 2.85, Color(0.92, 0.26, 0.4))
	for k in 3:
		b.sph(0.045, 0.42 + 0.08 * k, fy + 0.04, 2.76 + 0.05 * (k % 2), Color(0.5, 0.34, 0.2), MB.PEEL, Vector3.ONE, 6, 4)
	Props.plant_pot(b, 0.34, fy, 1.72, C_JOY[0])
	if lvl == 3:
		_h_topiary(b, 0.34, 1.35)

# ---- tukang ----

## Keris standing point up in the current frame: wavy blade in two facets, flared base, carved hilt below.
static func _c_keris(b: MB, x: float, y: float, z: float, s: float, rich := false) -> void:
	var old := b.base
	b.base = old * Transform3D(Basis.from_scale(Vector3(s, s, s)), Vector3(x, y, z))
	var g0 := Color(0.88, 0.9, 0.93)
	for k in 7:
		var y0 := 0.1 + k * 0.05
		var y1 := y0 + 0.05
		var c0 := sin(k * 1.5) * 0.013
		var c1 := sin((k + 1) * 1.5) * 0.013 if k < 6 else 0.0
		var w0 := 0.024 - 0.0022 * k
		var w1 := 0.024 - 0.0022 * (k + 1) if k < 6 else 0.0
		_w_poly(b, PackedVector3Array([Vector3(c0 - w0, y0, 0), Vector3(c0, y0, 0.006), Vector3(c1, y1, 0.006), Vector3(c1 - w1, y1, 0)]), g0, MB.GOLD, Vector3(-0.4, 0, 1))
		_w_poly(b, PackedVector3Array([Vector3(c0, y0, 0.006), Vector3(c0 + w0, y0, 0), Vector3(c1 + w1, y1, 0), Vector3(c1, y1, 0.006)]), g0.darkened(0.3), MB.GOLD, Vector3(0.4, 0, 1))
	_w_poly(b, PackedVector3Array([Vector3(-0.05, 0.11, 0.01), Vector3(-0.022, 0.085, 0.01), Vector3(0.026, 0.085, 0.01), Vector3(0.034, 0.105, 0.01), Vector3(0.0, 0.125, 0.01)]), g0.darkened(0.12), MB.GOLD, Vector3(0, 0, 1))
	b.cyl(0.016, 0.018, 0.02, 0, 0.068, 0, ROYAL, MB.GOLD, 6)
	b.tube(PackedVector3Array([Vector3(0, 0.07, 0), Vector3(0.002, 0.035, 0), Vector3(-0.012, 0.008, 0), Vector3(-0.036, 0.004, 0)]), 0.013, ROYAL if rich else Color(0.42, 0.24, 0.13), MB.GOLD if rich else MB.WOOD, 5, 0.016)
	b.base = old

static func _c_tukang(b: MB) -> void:
	# Keris smithy (pandai besi): open timber shed over a clay furnace with bamboo piston bellows, anvil, quenching
	# trough and a rack of finished blades. Level 2 adds a brick floor, grinding wheel and carved trim;
	# level 3 a shingled double roof and a display pavilion with a gilded keris.
	var lvl := LV
	var post: Color = [WD, Color(0.42, 0.26, 0.15), Color(0.5, 0.2, 0.12)][lvl - 1]
	var trim: Color = [WL, Color(0.94, 0.82, 0.56), Color(0.95, 0.7, 0.3)][lvl - 1]
	var x0 := 0.16
	var x1 := 1.5
	var z0 := 0.14
	var z1 := 1.06
	var cx := (x0 + x1) * 0.5
	var cz := (z0 + z1) * 0.5
	var fy := 0.05 if lvl == 1 else 0.09
	b.box(x1 - x0 + 0.14, fy, z1 - z0 + 0.14, cx, 0, cz, EARTH if lvl == 1 else Color(0.72, 0.4, 0.29), MB.EARTH if lvl == 1 else MB.BRICK)
	if lvl >= 2:
		b.quad(x1 - x0 + 0.06, z1 - z0 + 0.06, cx, fy + 0.005, cz, Color(0.7, 0.46, 0.34), MB.BRICK)
	b.cyl(0.5, 0.56, 0.015, 1.25, 0, 1.4, EARTH.lightened(0.12), MB.EARTH, 12)
	# posts, back wall of woven bamboo
	var ph := 0.84 + 0.03 * lvl
	for k in 3:
		for r in 2:
			_h_col(b, x0 + 0.04 + (x1 - x0 - 0.08) * k / 2.0, fy, z0 + 0.04 if r == 0 else z1 - 0.04, ph, post, 0.027, trim if lvl == 3 else NOC)
	_h_blinds(b, cx, fy, z0 + 0.04, x1 - x0 - 0.08, ph, 2, post, Color(0.8, 0.66, 0.42))
	_h_blinds(b, x0 + 0.04, fy, cz, z1 - z0 - 0.08, ph, 1, post, BAMBOO, true)
	for z: float in [z0 + 0.04, z1 - 0.04]:
		b.box(x1 - x0, 0.045, 0.045, cx, fy + ph, z, post, MB.WOOD)
	for x: float in [x0 + 0.04, x1 - 0.04]:
		b.box(0.045, 0.045, z1 - z0, x, fy + ph, cz, post, MB.WOOD)
	if lvl >= 2:
		_h_strip(b, PackedVector3Array([Vector3(x0, fy + ph, z1 - 0.012), Vector3(x1, fy + ph, z1 - 0.012)]), 0.08, Vector3(0, 0, 1), trim, MB.CARVE, 1.4)
	# roof with a raised smoke vent
	var ry := fy + ph + 0.04
	_h_roof(b, x1 - x0 + 0.3, 0.42, z1 - z0 + 0.3, cx, ry, cz, _th(1), false, 0.1, {"trim": trim, "screen": trim, "gable": Color(0.6, 0.42, 0.26)})
	b.box(0.4, 0.2, 0.2, cx + 0.12, ry + 0.3, cz, WM, MB.WOOD)
	var old := _h_in(b, cx + 0.12, ry + 0.41, cz + 0.1)
	_h_card(b, 0.36, 0.07, 0, 0, 0.005, Color(0.95, 0.4, 0.12), MB.GLOW)   # forge light in the vent
	for k in 5:
		_h_card(b, 0.016, 0.07, (k - 2) * 0.08, 0, 0.01, WD, MB.WOOD)
	b.base = old
	_h_roof(b, 0.62, 0.17, 0.44, cx + 0.12, ry + 0.5, cz, _th(1).lightened(0.05), false, 0.05, {"trim": trim, "vent": false, "fin": lvl == 3, "thick": 0.035})
	b.smoke(cx + 0.34, ry + 0.46, cz, Smoke.FURNACE, 1.0)   # out of the vent, at both its ends
	b.smoke(cx - 0.1, ry + 0.46, cz, Smoke.FURNACE, 0.7, 0.85)
	# clay furnace, mouth toward the viewer, with heaped coals
	var ux := 1.2
	var uz := 0.46
	b.lathe(PackedVector2Array([Vector2(0.22, 0), Vector2(0.21, 0.15), Vector2(0.17, 0.24), Vector2(0.175, 0.27)]), ux, fy, uz, Color(0.7, 0.42, 0.28), MB.PLASTER, 8 if lvl == 1 else 10)
	b.cyl(0.145, 0.145, 0.012, ux, fy + 0.265, uz, Color(0.95, 0.3, 0.06), MB.FIRE, 9)
	for k in 8:
		var a := k * 2.4
		b.box(0.05, 0.035, 0.045, ux + cos(a) * 0.013 * k, fy + 0.27, uz + sin(a) * 0.013 * k, Color(1.0, 0.5, 0.12) if k % 3 else Color(0.17, 0.14, 0.14), MB.FIRE if k % 3 else MB.COL, Vector3(0.2, a, 0.2))
	_w_flame(b, ux, fy + 0.28, uz, 0.7)
	old = _h_in(b, ux, fy, uz, PI * 0.25)
	_c_arch(b, 0.15, 0.13, 0, 0.02, 0.22, Color(0.9, 0.28, 0.05), MB.FIRE)
	b.flame(0, 0.022, 0.228, 0.065, 0.11, 3)
	_c_archrim(b, 0.15, 0.13, 0, 0.02, 0.216, 0.018, Color(0.55, 0.32, 0.22), MB.COL)
	b.base = old
	# red-hot blade resting on the coals
	b.box(0.03, 0.012, 0.28, ux + 0.03, fy + 0.31, uz + 0.14, Color(1.0, 0.45, 0.12), MB.FIRE, Vector3(0.06, 0.3, 0))
	# bamboo piston bellows
	for k in 2:
		var bx := 0.6 + 0.17 * k
		b.cyl(0.066, 0.07, 0.42, bx, fy, 0.36, BAMBOO, MB.BAMBOO, 8)
		for q in 2:
			b.torus(0.069, 0.009, bx, fy + 0.1 + 0.2 * q, 0.36, BAMBOO.darkened(0.3), MB.ROPE, 6, 3)
		b.cyl(0.011, 0.011, 0.24, bx, fy + 0.3 + 0.1 * k, 0.36, WL, MB.WOOD, 4)
		b.box(0.1, 0.022, 0.022, bx, fy + 0.54 + 0.1 * k, 0.36, WD, MB.WOOD)
		b.tube(PackedVector3Array([Vector3(bx, fy + 0.06, 0.38), Vector3(0.95, fy + 0.07, 0.42), Vector3(ux - 0.12, fy + 0.07, uz)]), 0.02, BAMBOO.darkened(0.1), MB.BAMBOO, 5)
	# anvil on its stump, hammer on the face
	var ax := 0.98
	var az := 0.84
	b.cyl(0.1, 0.115, 0.16, ax, fy, az, W_BARK, MB.WOOD, 8)
	b.box(0.1, 0.05, 0.09, ax, fy + 0.16, az, W_IRON.darkened(0.2), MB.IRON)
	b.box(0.2, 0.045, 0.1, ax, fy + 0.21, az, W_IRON, MB.IRON)
	b.cyl(0.0, 0.042, 0.11, ax - 0.1, fy + 0.233, az, W_IRON, MB.IRON, 6, Vector3(0, 0, PI * 0.5))
	b.box(0.06, 0.05, 0.05, ax + 0.03, fy + 0.262, az, W_IRON.darkened(0.3), MB.IRON, Vector3(0, 0.4, 0))
	b.box(0.17, 0.018, 0.02, ax + 0.1, fy + 0.28, az - 0.03, WL, MB.WOOD, Vector3(0, 0.4, 0))
	# quenching trough hollowed from a log
	b.box(0.17, 0.13, 0.38, 1.76, 0, 0.8, W_BARK.lightened(0.08), MB.WOOD)
	b.quad(0.12, 0.33, 1.76, 0.135, 0.8, Color(0.2, 0.5, 0.58), MB.GLAZE)
	b.box(0.018, 0.1, 0.2, 1.74, 0.09, 0.82, W_STEEL, MB.GOLD, Vector3(0.5, 0, 0))
	for k in 2:   # charcoal
		Props.basket(b, 1.7 + 0.1 * k, 0, 0.3 + 0.2 * k, Color(0.16, 0.14, 0.14))
	# bars of iron off the ships lean on the front post, tied with rattan: a keris is iron, and iron came from far away
	for k in 4:
		_w_bar(b, Vector3(x1 + 0.03 + 0.028 * k, 0.012, z1 + 0.2 + 0.012 * (k % 2)), Vector3(x1 - 0.03 + 0.016 * k, 0.5 + 0.03 * (k % 2), z1 + 0.01), 0.011, W_IRON.darkened(0.12 * (k % 2)), 4, -1.0, MB.IRON, true)
	b.torus(0.032, 0.006, x1 + 0.016, 0.3, z1 + 0.085, BAMBOO.lightened(0.1), MB.ROPE, 7, 3, Vector3(0.4, 0, 0))
	# rack of finished keris at the front of the yard
	var rx := 0.52
	var rz := 1.44
	for s: float in [-1.0, 1.0]:
		b.box(0.035, 0.5, 0.035, rx + s * 0.36, 0, rz, post, MB.WOOD)
		b.box(0.05, 0.03, 0.2, rx + s * 0.36, 0, rz, post, MB.WOOD)
		b.cyl(0.0, 0.026, 0.05, rx + s * 0.36, 0.5, rz, ROYAL if lvl == 3 else trim, MB.GOLD if lvl == 3 else MB.WOOD, 4)
	b.box(0.7, 0.4, 0.016, rx, 0.05, rz - 0.01, Color(0.5, 0.14, 0.13) if lvl >= 2 else WM.darkened(0.1), MB.SONGKET if lvl == 3 else MB.WOOD)
	b.box(0.74, 0.028, 0.03, rx, 0.44, rz, post, MB.WOOD)
	b.box(0.72, 0.028, 0.03, rx, 0.12, rz + 0.01, post, MB.WOOD)
	var nk: int = [3, 4, 4][lvl - 1]
	for k in nk:
		_c_keris(b, rx + (k - (nk - 1) * 0.5) * 0.66 / nk, 0.06, rz + 0.032, 0.95, lvl == 3 and k % 2 == 0)
	# the smith's own water jar
	Props.tempayan(b, 1.76, 0, 1.14, Color(0.5, 0.29, 0.18) if lvl < 3 else Color(0.18, 0.38, 0.5))
	if lvl >= 2:
		# grinding wheel in its frame
		var gx := 1.12
		var gz := 1.54
		for s: float in [-1.0, 1.0]:
			b.box(0.028, 0.22, 0.03, gx + s * 0.09, 0, gz, post, MB.WOOD)
			b.box(0.03, 0.03, 0.3, gx + s * 0.09, 0.03, gz, post, MB.WOOD)
		b.cyl(0.135, 0.135, 0.07, gx + 0.035, 0.22, gz, Color(0.74, 0.7, 0.62), MB.DRESSED, 14, Vector3(0, 0, PI * 0.5), 0.05)
		_w_disc(b, Vector3(gx + 0.041, 0.22, gz), Vector3.RIGHT, 0.135, Color(0.66, 0.62, 0.54), MB.COL, 14)
		b.tube(PackedVector3Array([Vector3(gx + 0.02, 0.22, gz), Vector3(gx + 0.15, 0.22, gz), Vector3(gx + 0.15, 0.13, gz), Vector3(gx + 0.21, 0.13, gz)]), 0.012, W_IRON, MB.IRON, 4)
		Props.pelita(b, 0.14, 1.78, 0.52)
	if lvl == 2:
		_w_chest(b, 1.66, 0, 1.6, 0.2, Color(0.5, 0.2, 0.14), 0.4)
		_h_lantern(b, 1.0, fy + ph, z1, 0.85, Color(1.0, 0.5, 0.16))
	if lvl >= 3:
		# carved pavilion with a gilded keris on a stand
		old = _h_in(b, 1.55, 0, 1.55, PI * 0.25)
		b.box(0.62, 0.08, 0.62, 0, 0, 0, C_WHITE, MB.PLASTER)
		b.box(0.6, 0.02, 0.6, 0, 0.08, 0, C_OXIDE, MB.LIMEWASH)
		for c: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			_h_col(b, c.x * 0.24, 0.1, c.y * 0.24, 0.68, post, 0.017, ROYAL, MB.GOLD)
		_h_limas(b, 0.66, 0.22, 0.66, 0, 0.79, 0, _th(1), 0.1, {"flare": 0.06, "capr": 0.018, "cap": ROYAL, "cmat": MB.GOLD})
		_h_card(b, 0.46, 0.07, 0, 0.71, 0.245, trim, MB.CARVE, 1.4)
		_h_spire(b, 0, 1.0, 0, 0.7)
		b.box(0.36, 0.4, 0.02, 0, 0.1, -0.16, Color(0.5, 0.1, 0.13), MB.SONGKET)   # songket hanging behind
		b.box(0.26, 0.09, 0.18, 0, 0.1, 0.08, Color(0.45, 0.2, 0.12), MB.WOOD)
		b.box(0.29, 0.018, 0.21, 0, 0.19, 0.08, ROYAL, MB.GOLD)
		_c_keris(b, 0, 0.2, 0.09, 0.98, true)
		b.base = old
		_h_lantern(b, 0.42, fy + ph, z1, 0.9, Color(1.0, 0.5, 0.16))
		_h_lantern(b, 1.2, fy + ph, z1, 0.9, Color(1.0, 0.5, 0.16))

# ---- sinseh ----

## Wall of little medicine drawers with paper labels and brass pulls, facing +z in the current frame.
static func _c_drawers(b: MB, x0: float, x1: float, y: float, h: float, z: float, nx: int, ny: int, wood: Color) -> void:
	b.box(x1 - x0 + 0.04, h + 0.04, 0.05, (x0 + x1) * 0.5, y - 0.02, z, wood.darkened(0.45), MB.WOOD)
	var w := (x1 - x0) / nx
	var hh := h / ny
	for i in nx:
		for j in ny:
			var c := wood.lightened(0.16 * _w_h(i * 7 + j, 31)).darkened(0.12 * _w_h(i + j * 5, 32))
			var px := x0 + w * (i + 0.5)
			var py := y + hh * j
			_h_card(b, w - 0.012, hh - 0.012, px, py + 0.006, z + 0.03, c, MB.WOOD, 1.0, 0.2)
			_h_card(b, w * 0.45, hh * 0.24, px, py + hh * 0.56, z + 0.035, Color(0.96, 0.92, 0.8), MB.COTTON)
			_h_card(b, w * 0.2, hh * 0.2, px, py + hh * 0.2, z + 0.035, ROYAL, MB.GOLD)

## Brass balance scales standing on a counter.
static func _c_scales(b: MB, x: float, y: float, z: float, s := 1.0) -> void:
	b.cyl(0.03 * s, 0.042 * s, 0.02 * s, x, y, z, ROYAL, MB.GOLD, 7)
	b.cyl(0.007 * s, 0.01 * s, 0.2 * s, x, y + 0.02 * s, z, ROYAL, MB.GOLD, 5)
	b.box(0.24 * s, 0.011 * s, 0.012 * s, x, y + 0.2 * s, z, ROYAL, MB.GOLD, Vector3(0, 0, 0.1))
	b.sph(0.014 * s, x, y + 0.222 * s, z, ROYAL, MB.GOLD, Vector3.ONE, 5, 3)
	for q: float in [-1.0, 1.0]:
		var yy := y + (0.2 + 0.012 * q) * s
		for k in 3:
			var a := TAU * k / 3.0
			_w_bar(b, Vector3(x + q * 0.11 * s, yy, z), Vector3(x + q * 0.11 * s + cos(a) * 0.04 * s, yy - 0.1 * s, z + sin(a) * 0.04 * s), 0.003 * s, C_BRONZE, 3, -1.0, MB.GOLD)
		b.cyl(0.044 * s, 0.024 * s, 0.016 * s, x + q * 0.11 * s, yy - 0.112 * s, z, ROYAL, MB.GOLD, 8)

## Ceramic apothecary jar with a lid.
static func _c_potjar(b: MB, x: float, y: float, z: float, s: float, col: Color) -> void:
	b.lathe(PackedVector2Array([Vector2(0.055, 0) * s, Vector2(0.09, 0.05) * s, Vector2(0.095, 0.13) * s, Vector2(0.06, 0.18) * s, Vector2(0.062, 0.19) * s]), x, y, z, col, MB.GLAZE, 9, Vector3.ZERO, 0.1)
	b.lathe(PackedVector2Array([Vector2(0.07, 0) * s, Vector2(0.05, 0.028) * s, Vector2(0.012, 0.036) * s, Vector2(0.016, 0.055) * s, Vector2(0.002, 0.065) * s]), x, y + 0.19 * s, z, C_OXIDE if col.r > 0.8 else col.lightened(0.2), MB.GLAZE, 8)

static func _c_sinseh(b: MB) -> void:
	# Chinese medicine hall (kedai ubat): herb drawers behind an open front, counter with scales, drying trays,
	# jars, mortar, red-and-gold signboard. Level 2 adds a drying loft and herb beds; level 3 a full upper storey
	# with a balcony, glazed roof, and a walled herb garden with a moon gate.
	var lvl := LV
	var red := Color(0.74, 0.14, 0.11)
	var wall: Color = [Color(0.93, 0.85, 0.7), Color(0.94, 0.88, 0.76), Color(0.95, 0.9, 0.8)][lvl - 1]
	var tile: Color = [Color(0.68, 0.38, 0.27), Color(0.8, 0.38, 0.22), Color(0.14, 0.47, 0.42)][lvl - 1]
	var post: Color = [Color(0.5, 0.3, 0.18), red.darkened(0.08), red][lvl - 1]
	var x0 := 0.14
	var x1 := 1.48
	var cx := (x0 + x1) * 0.5
	var w := x1 - x0
	var z0 := 0.16
	var zb := 0.98
	var zf := 1.12
	var h := 0.74
	var fy := 0.08
	b.box(w + 0.12, fy, zf - z0 + 0.12, cx, 0, (zf + z0) * 0.5, STONEC, MB.PLASTER)
	b.box(w, h, zb - z0, cx, fy, (z0 + zb) * 0.5, wall, MB.PLASTER, Vector3.ZERO, 0.1)
	for s: float in [-1.0, 1.0]:
		b.box(0.06, h, zf - zb, cx + s * (w * 0.5 - 0.03), fy, (zb + zf) * 0.5, wall, MB.PLASTER, Vector3.ZERO, 0.1)
	# open front: lamplit wall, drawers, a doorway to the back room
	var old := _h_in(b, cx, fy, zb)
	_h_card(b, w - 0.12, h - 0.04, 0, 0, 0.004, LAMPC.darkened(0.1), MB.GLOW, 1.0, 0.3)
	_c_drawers(b, -0.56, 0.24, 0.12, 0.4, 0.03, 8, 5, Color(0.66, 0.36, 0.19))
	b.box(0.86, 0.1, 0.09, -0.16, 0, 0.04, Color(0.5, 0.26, 0.14), MB.WOOD)
	for k in 5:   # jars along the top of the cabinet
		b.cyl(0.03, 0.036, 0.07, -0.5 + k * 0.17, 0.54, 0.045, [Color(0.93, 0.95, 0.98), Color(0.2, 0.4, 0.66), Color(0.5, 0.28, 0.16)][k % 3], MB.GLAZE, 6)
	for s: float in [-1.0, 1.0]:
		b.box(0.03, 0.54, 0.03, 0.42 + s * 0.12, 0, 0.02, post, MB.WOOD)
	b.sway = 0.1   # split cloth curtain in the doorway
	for s: float in [-1.0, 1.0]:
		_h_card(b, 0.105, 0.3, 0.42 + s * 0.055, 0.24, 0.02, Color(0.18, 0.32, 0.56), MB.CLOTH)
	b.sway = 0.0
	b.base = old
	for k in [0, 1, 2, 3]:
		_h_col(b, x0 + 0.03 + (w - 0.06) * k / 3.0, fy, zf - 0.01, h - 0.02, post, 0.02, ROYAL if lvl == 3 else NOC, MB.GOLD if lvl == 3 else MB.WOOD)
	b.box(w + 0.04, 0.05, 0.05, cx, fy + h - 0.04, zf - 0.01, post, MB.WOOD)
	# signboard, lanterns, scrolls
	_c_plaque(b, cx, fy + h - 0.13, zf + 0.04, 0.46 + 0.06 * lvl, 4, Color(0.62, 0.08, 0.07))
	for s: float in [-1.0, 1.0]:
		_h_lantern(b, cx + s * 0.52, fy + h - 0.02, zf + 0.06, 1.0)
		if lvl >= 2:
			b.box(0.085, 0.4, 0.014, cx + s * (w * 0.5 - 0.03), fy + 0.12, zf + 0.022, Color(0.68, 0.1, 0.08), MB.WOOD)
			for q in 3:
				_h_glyph(b, cx + s * (w * 0.5 - 0.03), fy + 0.15 + q * 0.12, zf + 0.034, q + 1, ROYAL, MB.GOLD, 0.7)
	# side wall toward +x
	old = _h_in(b, x1, fy, 0.6, PI * 0.5)
	_h_card(b, 0.9, 0.14, 0.02, 0, 0.005, STONEC.darkened(0.12), MB.DRESSED)
	_c_moon(b, 0.0, 0.4, 0.004, 0.12, post, Color(0.16, 0.4, 0.36))
	b.base = old
	var ry := fy + h + 0.02
	if lvl == 1:
		_h_roof(b, w + 0.22, 0.4, zf - z0 + 0.22, cx, ry, (zf + z0) * 0.5, tile, false, 0.07, {"mat": MB.TILE, "trim": WL, "cap": tile.darkened(0.25), "cmat": MB.LIMEWASH, "gable": Color(0.88, 0.78, 0.6), "vent": false, "fin": false, "inset": 0.09, "fret": false})
	else:
		# pent roof, then the upper storey
		var uh: float = 0.36 if lvl == 2 else 0.5
		var uz: float = 0.9 if lvl == 2 else 0.86
		b.box(w - 0.04, uh + 0.16, uz - z0, cx, ry, (z0 + uz) * 0.5, wall if lvl == 3 else Color(0.66, 0.42, 0.25), MB.PLASTER if lvl == 3 else MB.WOOD, Vector3.ZERO, 0.1)
		_h_lean(b, cx, uz - 0.02, w + 0.18, zf + 0.12 - uz, ry + 0.17, 0.14, tile, ROYAL if lvl == 3 else WL, MB.TILE)
		var uy := ry + 0.17
		old = _h_in(b, cx, uy, uz)
		if lvl == 2:
			# drying loft: open louvres hung with bunches of herbs
			_h_card(b, w - 0.16, 0.24, 0, 0.03, 0.005, LAMPC, MB.GLOW)
			for k in 7:
				b.box(0.03, 0.28, 0.03, (k / 6.0 - 0.5) * (w - 0.14), 0.01, 0.014, post, MB.WOOD)
			for k in 12:
				_w_bar(b, Vector3(-0.54 + k * 0.098, 0.27, 0.04), Vector3(-0.54 + k * 0.098, 0.12 + 0.04 * (k % 2), 0.04), 0.022, [Color(0.5, 0.62, 0.26), Color(0.8, 0.5, 0.2), Color(0.62, 0.36, 0.2)][k % 3], 4, 0.008, MB.COL)
			b.box(w - 0.08, 0.03, 0.05, 0, 0.27, 0.02, post, MB.WOOD)
		else:
			# upper room behind a balcony with a gilt-panelled rail
			for k in 4:
				var x := (k - 1.5) * 0.32
				_h_card(b, 0.2, 0.32, x, 0.07, 0.006, LAMPC, MB.GLOW)
				_h_card(b, 0.2, 0.11, x, 0.07, 0.012, red, MB.CARVE, 1.4)
				for q: float in [-1.0, 0.0, 1.0]:
					_h_card(b, 0.014, 0.32, x + q * 0.095, 0.07, 0.017, red, MB.WOOD)
			_h_card(b, w - 0.06, 0.07, 0, uh - 0.08, 0.008, ROYAL, MB.CARVE, 1.5)
			b.box(w - 0.04, 0.03, 0.16, 0, -0.03, 0.08, post, MB.WOOD)
			_h_rail(b, -w * 0.5 + 0.06, 0.14, w * 0.5 - 0.06, 0.14, 0.0, 0.14, red, ROYAL, 0.36)
			for s: float in [-1.0, 1.0]:
				_h_lantern(b, s * 0.48, uh + 0.02, 0.1, 0.9)
		b.base = old
		old = _h_in(b, x1 - 0.02, uy, (z0 + uz) * 0.5, PI * 0.5)
		_c_moon(b, 0, uh * 0.45, 0.004, 0.1, post, Color(0.16, 0.4, 0.36))
		b.base = old
		if lvl == 2:
			_h_roof(b, w + 0.2, 0.36, uz - z0 + 0.28, cx, uy + uh, (uz + z0) * 0.5, tile, false, 0.08, {"mat": MB.TILE, "trim": WL, "cap": C_WHITE, "cmat": MB.LIMEWASH, "gable": Color(0.7, 0.46, 0.28), "vent": false, "fin": false, "inset": 0.08})
		else:
			_c_swallow(b, w + 0.18, 0.36, uz - z0 + 0.36, cx, uy + uh, (uz + z0) * 0.5 + 0.03, tile, 2, 0.09)
	# counter with scales and a mortar
	b.box(0.56, 0.18, 0.15, 0.56, 0, 1.42, Color(0.56, 0.3, 0.17), MB.WOOD)
	b.box(0.6, 0.022, 0.19, 0.56, 0.18, 1.42, Color(0.4, 0.2, 0.12), MB.WOOD)
	_h_card(b, 0.46, 0.11, 0.56, 0.035, 1.5, ROYAL if lvl == 3 else WL, MB.CARVE, 1.3)
	_c_scales(b, 0.44, 0.202, 1.42, 0.95)
	for k in 3:   # paper packets tied with red string
		b.box(0.06, 0.035, 0.05, 0.64 + 0.07 * k, 0.202, 1.4 + 0.03 * (k % 2), Color(0.95, 0.9, 0.76), MB.COL, Vector3(0, 0.3 * k, 0))
		b.box(0.063, 0.04, 0.008, 0.64 + 0.07 * k, 0.202, 1.4 + 0.03 * (k % 2), red, MB.COL, Vector3(0, 0.3 * k, 0))
	b.lathe(PackedVector2Array([Vector2(0.05, 0), Vector2(0.04, 0.03), Vector2(0.065, 0.1), Vector2(0.068, 0.12)]), 1.02, 0, 1.46, STONEC, MB.DRESSED, 9)
	b.cyl(0.056, 0.056, 0.004, 1.02, 0.12, 1.46, Color(0.44, 0.52, 0.24), MB.EARTH, 8)
	_w_bar(b, Vector3(1.01, 0.11, 1.46), Vector3(1.06, 0.24, 1.42), 0.016, WL, 6, 0.02)
	# drying trays on trestles
	for k in (2 if lvl == 1 else 3):
		var tx := 0.3 + 0.31 * k
		var ty := 0.12 + 0.03 * (k % 2)
		b.box(0.26, 0.022, 0.26, tx, ty, 1.77, BAMBOO, MB.WEAVE)
		for q: float in [-1.0, 1.0]:
			b.box(0.02, ty, 0.02, tx + q * 0.11, 0, 1.87, WD, MB.WOOD)
		for q in 6:
			var a := q * 2.4
			b.box(0.055, 0.016, 0.028, tx + cos(a) * 0.012 * q, ty + 0.022, 1.77 + sin(a) * 0.012 * q, [Color(0.84, 0.56, 0.26), Color(0.42, 0.6, 0.24), Color(0.78, 0.26, 0.16)][k], MB.COL, Vector3(0, a, 0))
	# jars
	_c_potjar(b, 1.68, 0, 1.12, 1.1, Color(0.93, 0.95, 0.98))
	_c_potjar(b, 1.84, 0, 0.96, 0.9, Color(0.18, 0.42, 0.4))
	_c_potjar(b, 1.66, 0, 0.9, 1.0, Color(0.55, 0.3, 0.17))
	Props.basket(b, 1.34, 0, 1.36, Color(0.62, 0.42, 0.24))
	if lvl == 1:
		_w_blades(b, 1.72, 0, 0.34, 9, 0.18, 4, Color(0.4, 0.62, 0.28), 0.1)
		Props.plant_pot(b, 1.72, 0, 0.55, Color(0.72, 0.4, 0.28))
	else:
		# herb garden beds edged with brick
		for k in 2:
			var bz := 0.3 + 0.3 * k
			b.box(0.29, 0.06, 0.24, 1.7, 0, bz, Color(0.74, 0.42, 0.3), MB.BRICK)
			b.box(0.25, 0.012, 0.19, 1.7, 0.06, bz, Color(0.36, 0.26, 0.18), MB.EARTH)
			for q in 6:
				var hx := 1.615 + 0.085 * (q % 3)
				var hz := bz - 0.045 + 0.09 * floorf(q / 3.0)
				b.sph(0.045, hx, 0.1, hz, [Color(0.36, 0.6, 0.28), Color(0.5, 0.68, 0.3), Color(0.3, 0.5, 0.32)][(q + k) % 3], MB.LEAF, Vector3(0.9, 1.1, 0.9), 5, 3, 0.4, q)
				if q % 2 == 0:
					b.sph(0.02, hx, 0.15, hz + 0.02, [Color(0.98, 0.95, 0.9), Color(0.94, 0.4, 0.5)][k], MB.COL, Vector3.ONE, 4, 2)
	if lvl >= 3:
		# garden wall and a moon gate toward the lane
		_c_wall(b, 1.92, 0.5, 0.74, true, 0.24, 1, wall, tile, true)
		var mg := Vector3(1.62, 0.28, 1.68)
		for k in 16:   # wall round the circular opening
			var a0 := TAU * k / 16.0
			var a1 := TAU * (k + 1) / 16.0
			var o0 := Vector2(cos(a0), sin(a0)) / maxf(absf(cos(a0)), absf(sin(a0)))
			var o1 := Vector2(cos(a1), sin(a1)) / maxf(absf(cos(a1)), absf(sin(a1)))
			b.extrude(PackedVector2Array([Vector2(cos(a0), sin(a0)) * 0.21, o0 * 0.28, o1 * 0.28, Vector2(cos(a1), sin(a1)) * 0.21]), 0.08, mg.x, mg.y, mg.z, wall, MB.LIMEWASH, Vector3.ZERO, 0.05)
		b.torus(0.21, 0.018, mg.x, mg.y, mg.z + 0.042, red, MB.LIMEWASH, 16, 4, Vector3(PI * 0.5, 0, 0))
		b.box(0.6, 0.05, 0.13, mg.x, 0, mg.z, STONEC, MB.PLASTER)
		b.gable(0.68, 0.11, 0.26, mg.x, 0.56, mg.z, tile, false, 0.02, MB.TILE, wall, true)
		b.box(0.7, 0.028, 0.04, mg.x, 0.655, mg.z, ROYAL, MB.GOLD)
		_h_lantern(b, mg.x, 0.52, mg.z, 0.75)
		Props.plant_pot(b, 1.27, 0, 1.8, Color(0.14, 0.34, 0.62))

# ---- chetti ----

static func _c_chetti(b: MB) -> void:
	# Chitty merchant's house: colourful masonry with a pillared verandah (thinnai) and raised benches, painted
	# doors, mango-leaf garland, kolam at the step, and the wares of a spice and cloth trader.
	# Level 2 adds an upper floor with a balcony; level 3 parapet gables, awnings, gilding and more goods.
	var lvl := LV
	var wall: Color = [Color(0.96, 0.8, 0.5), Color(0.99, 0.76, 0.36), Color(0.98, 0.56, 0.5)][lvl - 1]
	var wall2: Color = [wall, Color(0.42, 0.74, 0.76), Color(0.99, 0.82, 0.42)][lvl - 1]
	var door := Color(0.12, 0.42, 0.66)
	var frame: Color = Color(0.95, 0.88, 0.66) if lvl < 3 else ROYAL
	var fm := MB.LIMEWASH if lvl < 3 else MB.GOLD
	var tile := Color(0.74, 0.38, 0.25) if lvl == 1 else C_TERRA
	var pc: Color = [Color(0.52, 0.32, 0.19), Color(0.13, 0.5, 0.52), Color(0.13, 0.5, 0.56)][lvl - 1]
	var x0 := 0.14
	var x1 := 1.52
	var w := x1 - x0
	var cx := (x0 + x1) * 0.5
	var z0 := 0.16
	var zb := 0.96
	var zf := 1.26
	var fy := 0.13
	var h := 0.62
	# striped plinth and the red-oxide verandah floor
	b.box(w + 0.08, fy, zf - z0 + 0.06, cx, 0, (z0 + zf) * 0.5, C_WHITE, MB.PLASTER)
	for k in 10:
		_h_card(b, w / 20.0, fy - 0.03, x0 + w * (k + 0.5) / 10.0, 0.005, zf + 0.036, Color(0.76, 0.2, 0.14), MB.LIMEWASH)
	b.box(w + 0.1, 0.02, zf - z0 + 0.08, cx, fy - 0.01, (z0 + zf) * 0.5, C_OXIDE, MB.LIMEWASH)
	b.box(w, h, zb - z0, cx, fy, (z0 + zb) * 0.5, wall, MB.PLASTER, Vector3.ZERO, 0.1)
	# front wall
	var old := _h_in(b, cx, fy + 0.01, zb)
	_h_card(b, 0.26, 0.42, 0, 0, 0.007, LAMPC, MB.GLOW, 1.0, 0.2)
	for s: float in [-1.0, 1.0]:
		b.box(0.12, 0.41, 0.018, s * 0.17, 0, 0.055, door, MB.WOOD, Vector3(0, -s * 0.95, 0))
		b.box(0.05, 0.46, 0.05, s * 0.155, 0, 0.015, frame, fm)
		_window(b, s * 0.45, 0.17, 0.004, 0.17, 0.24, false, C_JOY[5] if lvl == 1 else C_JOY[1])
	b.box(0.42, 0.05, 0.06, 0, 0.44, 0.02, frame, fm)
	_h_tri(b, 0.38, 0.1, 0, 0.49, 0.03, C_JOY[1], MB.CARVE, 1.4)
	_c_mango(b, -0.13, 0.13, 0.42, 0.045, 0.07)
	b.base = old
	# raised sitting benches either side of the door, faced with painted tiles
	for s: float in [-1.0, 1.0]:
		b.box(0.42, 0.09, 0.16, cx + s * 0.44, fy + 0.01, zb + 0.08, C_OXIDE, MB.LIMEWASH, Vector3.ZERO, 0.1)
		b.box(0.44, 0.014, 0.18, cx + s * 0.44, fy + 0.1, zb + 0.08, Color(0.9, 0.78, 0.5), MB.PANDAN)
		for k in 5:
			_h_card(b, 0.072, 0.06, cx + s * 0.44 + (k - 2) * 0.084, fy + 0.02, zb + 0.166, C_JOY[k % 3], MB.LIMEWASH)
	# verandah pillars with bulbous turned shafts
	for k in 4:
		var x := x0 + 0.06 + (w - 0.12) * k / 3.0
		b.box(0.085, 0.07, 0.085, x, fy + 0.01, zf - 0.05, STONEC if lvl == 1 else frame, fm)
		b.lathe(PackedVector2Array([Vector2(0.03, 0), Vector2(0.038, 0.06), Vector2(0.026, 0.12), Vector2(0.026, 0.33), Vector2(0.034, 0.36), Vector2(0.024, 0.39)]), x, fy + 0.08, zf - 0.05, pc, MB.WOOD if lvl == 1 else MB.LIMEWASH, 8)
		b.box(0.12, 0.035, 0.07, x, fy + 0.47, zf - 0.05, frame, fm)
		b.box(0.075, 0.05, 0.065, x, fy + 0.5, zf - 0.05, pc, MB.LIMEWASH)
		if k < 3:
			_c_garland(b, Vector3(x, fy + 0.52, zf - 0.005), Vector3(x + (w - 0.12) / 3.0, fy + 0.52, zf - 0.005), 0.06, 6, 0.013)
	b.box(w + 0.02, 0.05, 0.06, cx, fy + 0.54, zf - 0.05, WM if lvl == 1 else C_WHITE, MB.WOOD if lvl == 1 else MB.LIMEWASH)
	# side wall toward +x
	old = _h_in(b, x1, fy, (z0 + zb) * 0.5, PI * 0.5)
	_window(b, -0.18, 0.18, 0.003, 0.16, 0.24, false, door)
	_window(b, 0.2, 0.18, 0.003, 0.16, 0.24, false, door)
	_h_card(b, zb - z0, 0.1, 0, 0, 0.005, C_JOY[0] if lvl > 1 else C_OXIDE, MB.LIMEWASH)
	b.base = old
	var top := fy + h
	if lvl == 1:
		_h_lean(b, cx, zb - 0.02, w + 0.18, zf - zb + 0.13, top + 0.12, 0.17, tile, WL, MB.TILE)
		b.box(w, 0.16, zb - z0, cx, top, (z0 + zb) * 0.5, wall, MB.PLASTER)
		_h_roof(b, w + 0.22, 0.38, zb - z0 + 0.26, cx, top + 0.15, (z0 + zb) * 0.5, tile, false, 0.05, {"mat": MB.TILE, "trim": WL, "cap": tile.darkened(0.25), "cmat": MB.LIMEWASH, "gable": wall, "vent": false, "fin": false, "fret": false, "inset": 0.09})
		_c_kalasam(b, cx, top + 0.55, (z0 + zb) * 0.5, 0.8)
	else:
		# balcony slab and the upper storey
		b.box(w + 0.1, 0.05, zf - z0 + 0.04, cx, top - 0.02, (z0 + zf) * 0.5, C_WHITE, MB.LIMEWASH, Vector3.ZERO, 0.2)
		b.box(w + 0.14, 0.02, zf - z0 + 0.08, cx, top + 0.03, (z0 + zf) * 0.5, frame, fm)
		var uy := top + 0.05
		var uh := 0.52
		b.box(w, uh, zb - z0, cx, uy, (z0 + zb) * 0.5, wall2, MB.PLASTER, Vector3.ZERO, 0.06)
		old = _h_in(b, cx, uy, zb)
		for k in 3:
			var x := (k - 1) * 0.44
			_c_archwin(b, x, 0.02 if k == 1 else 0.1, 0.004, 0.17, 0.4 if k == 1 else 0.3, C_WHITE, door if lvl == 2 else C_JOY[5], MB.LIMEWASH)
		for k in 4:
			b.box(0.05, uh, 0.03, (k / 3.0 - 0.5) * (w - 0.05), 0, 0.01, C_WHITE, MB.LIMEWASH)
		_h_card(b, w, 0.07, 0, uh - 0.08, 0.008, C_JOY[1], MB.CARVE, 1.5)
		b.base = old
		old = _h_in(b, x1, uy, (z0 + zb) * 0.5, PI * 0.5)
		_c_archwin(b, -0.18, 0.1, 0.004, 0.15, 0.28, C_WHITE, door)
		_c_archwin(b, 0.2, 0.1, 0.004, 0.15, 0.28, C_WHITE, door)
		b.base = old
		var rc: Color = C_JOY[1] if lvl == 2 else ROYAL
		_h_rail(b, x0 + 0.02, zf - 0.02, x1 - 0.02, zf - 0.02, uy, 0.17, C_WHITE.darkened(0.04), rc, 0.44)
		_h_rail(b, x1 - 0.02, zf - 0.02, x1 - 0.02, zb, uy, 0.17, C_WHITE.darkened(0.04), rc, 0.44)
		var ry := uy + uh
		var mz := (z0 + zb) * 0.5
		b.box(w + 0.08, 0.04, zb - z0 + 0.08, cx, ry, mz, C_WHITE, MB.LIMEWASH)
		var ro := {"mat": MB.TILE, "trim": C_WHITE, "tmat": MB.LIMEWASH, "cap": C_WHITE, "cmat": MB.LIMEWASH, "gable": wall2, "vent": false, "fin": false, "inset": 0.09}
		if lvl == 2:
			_h_roof(b, w + 0.24, 0.36, zb - z0 + 0.28, cx, ry + 0.03, mz, tile, false, 0.06, ro)
		else:
			_h_roof(b, w + 0.02, 0.36, zb - z0 + 0.2, cx, ry + 0.03, mz, tile, false, 0.02, ro)
			# stepped parapet gables painted in bands
			for s: float in [-1.0, 1.0]:
				for k in 4:
					var pd: float = [0.985, 0.72, 0.46, 0.2][k]
					b.box(0.09, 0.13, pd, cx + s * w * 0.5, ry + 0.02 + 0.13 * k, mz, C_JOY[[0, 2, 1, 3][k]].lerp(C_WHITE, 0.15), MB.LIMEWASH, Vector3.ZERO, 0.1)
					b.box(0.11, 0.022, pd + 0.03, cx + s * w * 0.5, ry + 0.14 + 0.13 * k, mz, C_WHITE, MB.LIMEWASH)
				_c_kalasam(b, cx + s * w * 0.5, ry + 0.56, mz, 1.0)
			# front pediment with the trader's gilt sunflower
			b.box(0.5, 0.26, 0.12, cx, ry, zb + 0.06, C_JOY[1], MB.LIMEWASH)
			old = _h_in(b, cx, ry + 0.02, zb + 0.13)
			_c_arch(b, 0.52, 0.34, 0, 0, 0.0, C_JOY[1], MB.LIMEWASH, 8)
			_c_arch(b, 0.42, 0.27, 0, 0, 0.006, C_JOY[0], MB.LIMEWASH, 8)
			_w_disc(b, Vector3(0, 0.12, 0.014), Vector3(0, 0, 1), 0.085, ROYAL, MB.GOLD, 10)
			_w_disc(b, Vector3(0, 0.12, 0.02), Vector3(0, 0, 1), 0.04, Color(0.8, 0.3, 0.12), MB.COL, 8)
			_c_archrim(b, 0.52, 0.34, 0, 0, 0.0, 0.022, C_WHITE, MB.LIMEWASH)
			b.base = old
	for s: float in [-1.0, 1.0]:
		_c_lamp(b, cx + s * 0.2, fy + 0.53, zf - 0.02, 1.0)
	# front steps and kolam
	b.box(0.36, 0.07, 0.12, cx, 0, zf + 0.09, C_OXIDE, MB.LIMEWASH)
	b.box(0.46, 0.012, 0.46, cx, 0, 1.68, Color(0.72, 0.5, 0.36), MB.LIMEWASH)
	_c_kolam(b, cx, 0.016, 1.68, 0.21, lvl)
	_c_vilakku(b, cx - 0.3, 0, 1.52, 0.72)
	if lvl >= 2:
		_c_vilakku(b, cx + 0.3, 0, 1.52, 0.72)
	# wares: cloth trestle, spice sacks, scales, strongbox
	Props.cloth_bolts(b, 1.78, 0, 0.5)
	for k in (4 if lvl > 1 else 3):
		_w_opensack(b, 1.7 + 0.13 * (k % 2), 0, 0.86 + 0.16 * k, [Color(0.95, 0.66, 0.1), Color(0.84, 0.24, 0.1), Color(0.44, 0.27, 0.14), Color(0.62, 0.68, 0.28)][k], 0.078)
	b.box(0.36, 0.12, 0.2, 1.62, 0, 1.7, WM, MB.WOOD)
	b.box(0.4, 0.02, 0.24, 1.62, 0.12, 1.7, C_JOY[3] if lvl > 1 else WL, MB.CLOTH if lvl > 1 else MB.WOOD)
	_c_scales(b, 1.56, 0.14, 1.7, 0.85)
	for k in 5:   # stacked coins
		b.cyl(0.018, 0.018, 0.014 + 0.012 * (k % 3), 1.72 + 0.04 * (k % 2), 0.14, 1.64 + 0.03 * k, ROYAL, MB.GOLD, 6)
	_w_chest(b, 0.34, 0, 1.56, 0.17, Color(0.36, 0.2, 0.13), 0.35)
	if lvl >= 2:
		_w_bale(b, 0.2, 0, 1.84, 0.22, 0.12, 0.16, C_JOY[1])
		_w_bale(b, 0.21, 0.12, 1.84, 0.18, 0.1, 0.14, C_JOY[3])
	if lvl >= 3:
		# striped awning over the goods along the side
		for k in 7:
			var ac: Color = [C_WHITE, C_JOY[1], C_JOY[2]][k % 3]
			var thread := b.mark()
			b.box(0.42, 0.014, 0.15, 1.73, 0.6, 0.36 + k * 0.15, ac, MB.COTTON, Vector3(0, 0, -0.32))
			b.pattern(thread, 0.5)   # (a large piece of coarse cloth)
			_c_card_x(b, Vector3(1.93, 0.47, 0.36 + k * 0.15), 0.14, 0.07, 1.0, ac)
		for z: float in [0.32, 1.3]:
			b.box(0.028, 0.53, 0.028, 1.9, 0, z, pc, MB.WOOD)
		b.sway = 0.2   # lengths of dyed silk hung over the balcony rail
		for k in 3:
			_h_card(b, 0.16, 0.3, x0 + 0.24 + k * 0.45, top - 0.07, zf + 0.05, [C_JOY[3], C_JOY[4], Color(0.6, 0.2, 0.5)][k], MB.SONGKET if k == 2 else MB.CLOTH)
		b.sway = 0.0

# ---- lombong ----

const C_TIN := Color(0.9, 0.93, 0.97)

## Cast tin ingot (jongkong): a tapered silver block.
static func _c_ingot(b: MB, x: float, y: float, z: float, along_x: bool, s := 1.0) -> void:
	_h_loft(b, (0.13 if along_x else 0.06) * s, (0.06 if along_x else 0.13) * s, (0.1 if along_x else 0.04) * s, (0.04 if along_x else 0.1) * s, 0.04 * s, x, y, z, C_TIN, MB.GOLD, 0.0, 0.0, 0.0, 0.25)
	b.quad((0.1 if along_x else 0.04) * s, (0.04 if along_x else 0.1) * s, x, y + 0.04 * s, z, C_TIN.lightened(0.2), MB.GOLD)

## Melaka tin money: a stepped pagoda ingot (tampang).
static func _c_tampang(b: MB, x: float, y: float, z: float, s := 1.0) -> void:
	for k in 4:
		var w := (0.14 - 0.034 * k) * s
		b.box(w, 0.028 * s, w, x, y + 0.028 * s * k, z, C_TIN.lightened(0.06 * (k % 2)), MB.GOLD)
	b.cyl(0.0, 0.018 * s, 0.04 * s, x, y + 0.112 * s, z, C_TIN, MB.GOLD, 4)

## Animal-shaped tin money: 0 tortoise, 1 crocodile, 2 cockerel; it looks toward +x turned by ry.
static func _c_tinbeast(b: MB, x: float, y: float, z: float, kind: int, ry: float, s := 1.0) -> void:
	var old := b.base
	b.base = old * Transform3D(Basis(Vector3.UP, ry).scaled(Vector3(s, s, s)), Vector3(x, y, z))
	match kind:
		0:
			b.sph(0.06, 0, 0.022, 0, C_TIN, MB.GOLD, Vector3(1.15, 0.7, 0.95), 7, 4)
			b.sph(0.022, 0.078, 0.028, 0, C_TIN, MB.GOLD, Vector3(1.3, 0.9, 0.9), 5, 3)
			for c: Vector2 in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
				b.box(0.03, 0.014, 0.024, c.x * 0.045, 0, c.y * 0.052, C_TIN.darkened(0.1), MB.GOLD)
		1:
			b.tube(PackedVector3Array([Vector3(-0.15, 0.012, 0.025), Vector3(-0.09, 0.022, 0), Vector3(0, 0.03, 0), Vector3(0.06, 0.026, 0), Vector3(0.13, 0.018, 0)]), 0.027, C_TIN, MB.GOLD, 5, 0.013)
			for k in 5:
				b.cyl(0.0, 0.012, 0.024, -0.07 + 0.03 * k, 0.045, 0, C_TIN.darkened(0.08), MB.GOLD, 3)
			for c: Vector2 in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
				b.box(0.02, 0.014, 0.05, c.x * 0.045, 0, c.y * 0.035, C_TIN.darkened(0.1), MB.GOLD)
		2:
			b.cyl(0.03, 0.045, 0.02, 0, 0, 0, C_TIN.darkened(0.1), MB.GOLD, 6)
			b.sph(0.045, 0, 0.065, 0, C_TIN, MB.GOLD, Vector3(1.2, 1, 0.75), 7, 4)
			b.sph(0.022, 0.05, 0.12, 0, C_TIN, MB.GOLD, Vector3.ONE, 5, 3)
			b.cyl(0.0, 0.01, 0.026, 0.066, 0.12, 0, C_TIN.darkened(0.15), MB.GOLD, 3, Vector3(0, 0, -PI * 0.5))
			b.tube(PackedVector3Array([Vector3(-0.035, 0.07, 0), Vector3(-0.075, 0.12, 0), Vector3(-0.1, 0.09, 0)]), 0.02, C_TIN, MB.GOLD, 4, 0.006)
	b.base = old

## Pickaxe (beliung) between two points, head at p1.
static func _c_pick(b: MB, p0: Vector3, p1: Vector3) -> void:
	_w_bar(b, p0, p1, 0.011, WL, 4)
	var d := (p1 - p0).normalized()
	var s := d.cross(Vector3(1, 0.2, 1)).normalized() * 0.1
	b.tube(PackedVector3Array([p1 + s - d * 0.035, p1, p1 - s - d * 0.035]), 0.016, W_IRON, MB.IRON, 4, 0.006)

## Wooden washing pan (dulang) with dark sand and a crescent of bright ore.
static func _c_dulang(b: MB, x: float, y: float, z: float, r := 0.11) -> void:
	b.cyl(r, r * 0.45, 0.035, x, y, z, WL.darkened(0.1), MB.WOOD, 10)
	b.cyl(r * 0.8, r * 0.8, 0.004, x, y + 0.034, z, Color(0.34, 0.27, 0.2), MB.EARTH, 9)
	b.cyl(r * 0.42, r * 0.42, 0.004, x + r * 0.2, y + 0.038, z + r * 0.15, C_TIN, MB.GOLD, 7)

static func _c_lombong(b: MB) -> void:
	# Tin mine on a rocky outcrop: timbered tunnel mouth, silvery veins, washing pans, ore baskets.
	# Level 1 adit with a windlass and a lean-to; level 2 adds the palong sluice, ore cart on plank rails, a real
	# shelter; level 3 a clay smelting furnace, ingots and tampang tin money, headframe, storage shed, banners.
	var lvl := LV
	var rng := RandomNumberGenerator.new()
	rng.seed = 11   # the hill keeps its shape through every level
	var rock := Color(0.6, 0.52, 0.44)
	var post: Color = [WD.lightened(0.06), Color(0.45, 0.29, 0.17), Color(0.5, 0.25, 0.15)][lvl - 1]
	var trim: Color = [WL, Color(0.94, 0.82, 0.56), Color(0.95, 0.7, 0.3)][lvl - 1]
	# trampled ochre ground
	var yard := PackedVector3Array()
	for k in 20:
		var a := TAU * k / 20.0
		var q := pow(absf(cos(a)), 4.0) + pow(absf(sin(a)), 4.0)
		var rr := pow(q, -0.25) * (0.93 + 0.05 * _w_h(k, 71))
		yard.append(Vector3(1.0 + cos(a) * rr, 0.013, 1.0 + sin(a) * rr))
	_w_poly(b, yard, Color(0.74, 0.55, 0.36), MB.EARTH, Vector3.UP)
	# outcrop
	Props._boulder(b, 0.72, -0.05, 0.56, Vector3(0.54, 1.12, 0.46), rock, rng, 0.8, 9)
	Props._boulder(b, 0.3, -0.05, 0.72, Vector3(0.24, 0.66, 0.34), rock.darkened(0.08), rng, 0.7, 7)
	Props._boulder(b, 1.24, -0.05, 0.46, Vector3(0.34, 0.76, 0.36), rock.lightened(0.05), rng, 0.8, 8)
	Props._boulder(b, 0.36, -0.02, 1.08, Vector3(0.17, 0.26, 0.15), rock, rng, 0.4, 6)
	Props._boulder(b, 1.56, -0.02, 0.22, Vector3(0.2, 0.32, 0.17), rock.darkened(0.05), rng, 0.7, 6)
	Props._boulder(b, 0.98, 0.52, 0.74, Vector3(0.24, 0.3, 0.2), rock.lightened(0.07), rng, 0.9, 7)
	Props._boulder(b, 0.42, 0.42, 0.66, Vector3(0.24, 0.34, 0.24), rock.darkened(0.05), rng, 0.9, 7)
	Props._boulder(b, 1.46, 0.0, 0.66, Vector3(0.17, 0.42, 0.16), rock, rng, 0.5, 6)
	# veins of bright tin ore running up the rock faces: angle, height at each end
	var hill := [[Vector3(0.72, -0.05, 0.56), Vector3(0.54, 1.12, 0.46)], [Vector3(1.24, -0.05, 0.46), Vector3(0.34, 0.76, 0.36)], [Vector3(0.36, -0.02, 1.08), Vector3(0.17, 0.26, 0.15)], [Vector3(0.98, 0.52, 0.74), Vector3(0.24, 0.3, 0.2)], [Vector3(0.42, 0.42, 0.66), Vector3(0.24, 0.34, 0.24)]]
	for v: Array in [[0, 0.75, 0.5, 0.35, 0.78, 6], [0, 1.9, 0.66, 1.45, 0.8, 5], [1, 1.25, 0.45, 0.6, 0.8, 6], [1, 0.35, 0.4, 0.1, 0.72, 4], [2, 1.3, 0.35, 0.8, 0.75, 3], [3, 1.4, 0.3, 0.7, 0.8, 5], [4, 1.9, 0.25, 1.4, 0.85, 5]]:
		var o: Vector3 = hill[int(v[0])][0]
		var rd: Vector3 = hill[int(v[0])][1]
		var n: int = v[5]
		for k in n:
			var t := float(k) / (n - 1)
			var a := lerpf(v[1], v[3], t) + 0.16 * (_w_h(k, 63) - 0.5)
			var f := lerpf(v[2], v[4], t)
			var rr := lerpf(1.0, 0.71, clampf((f - 0.38) / 0.44, 0.0, 1.0))
			var p := Vector3(o.x + cos(a) * rd.x * rr, o.y + rd.y * f, o.z + sin(a) * rd.z * rr)
			for q in 3 if k % 2 == 1 else 1:   # stubby crystals half sunk in the rock, in clusters where the vein swells
				var turn := a + (q - 1) * 0.8 if k % 2 == 1 else a
				var out := Vector3(cos(turn), 0.5 + 0.35 * q, sin(turn)).normalized()
				var big := (0.034 if q == 0 else 0.025) + 0.012 * _w_h(k * 3 + q + n, 64)
				b.cyl(0.0, big, big * 1.5, p.x + 0.03 * (q - 1) * sin(a), p.y + 0.012 * q, p.z - 0.03 * (q - 1) * cos(a), C_TIN.darkened(0.16 + 0.1 * (q % 2)), MB.GOLD, 4, Quaternion(Vector3.UP, out).get_euler())
	# grass and a fern along the top
	for k in 4:
		_w_blades(b, [0.62, 0.86, 1.28, 0.26][k], [1.0, 0.98, 0.66, 0.56][k], [0.52, 0.6, 0.4, 0.66][k], 6, 0.17, k * 5, W_GRASS, 0.07)
	# adit: timber sets framing the dark tunnel, a lamp glowing inside
	var ax := 0.78
	var az := 1.12
	var aw := 0.42
	b.box(aw + 0.02, 0.56, 0.3, ax, 0, az - 0.18, Color(0.13, 0.1, 0.09), MB.COL)
	_h_card(b, aw * 0.5, 0.3, ax, 0.02, az - 0.024, Color(0.75, 0.34, 0.1), MB.GLOW, 1.0, 0.5)
	for k in 2:
		var zz := az + 0.03 - 0.11 * k
		var o := 0.03 * k
		for s: float in [-1.0, 1.0]:
			_w_bar(b, Vector3(ax + s * (aw * 0.5 + 0.05 - o), 0, zz), Vector3(ax + s * (aw * 0.5 - o), 0.56, zz), 0.036, post, 6)
		_w_log(b, Vector3(ax - aw * 0.5 - 0.12, 0.58 + o, zz), Vector3(ax + aw * 0.5 + 0.12, 0.58 + o, zz), 0.042, post, WL, false)
	b.box(aw + 0.3, 0.03, 0.26, ax, 0.64, az - 0.03, WM, MB.WOOD, Vector3(0.12, 0, 0))
	for k in 3:   # spoil and loose ore round the mouth
		Props._boulder(b, ax + [0.34, 0.42, -0.36][k], -0.01, az + [0.06, 0.16, 0.12][k], Vector3(0.07, 0.08, 0.07), rock, rng, 0.0, 5)
	# windlass over a shaft, or the headframe that replaces it
	var hx := 1.6
	var hz := 0.72
	if lvl < 3:
		b.cyl(0.17, 0.18, 0.06, hx, 0, hz, WM, MB.WOOD, 8)
		b.cyl(0.13, 0.13, 0.004, hx, 0.062, hz, Color(0.1, 0.08, 0.07), MB.COL, 8)
		for s: float in [-1.0, 1.0]:
			_w_bar(b, Vector3(hx + s * 0.2, 0, hz - 0.08), Vector3(hx + s * 0.2, 0.42, hz), 0.019, post, 5)
			_w_bar(b, Vector3(hx + s * 0.2, 0, hz + 0.08), Vector3(hx + s * 0.2, 0.42, hz), 0.019, post, 5)
		_w_bar(b, Vector3(hx - 0.24, 0.4, hz), Vector3(hx + 0.25, 0.4, hz), 0.032, WL, 7, -1.0, MB.WOOD, true)
		b.tube(PackedVector3Array([Vector3(hx + 0.25, 0.4, hz), Vector3(hx + 0.27, 0.31, hz), Vector3(hx + 0.33, 0.31, hz)]), 0.01, W_IRON, MB.IRON, 4)
		b.cyl(0.04, 0.04, 0.14, hx + 0.07, 0.4, hz, W_ROPE, MB.WEAVE, 7, Vector3(0, 0, PI * 0.5))
		_w_bar(b, Vector3(hx, 0.38, hz + 0.03), Vector3(hx, 0.2, hz + 0.03), 0.007, W_ROPE, 3, -1.0, MB.ROPE)
		b.cyl(0.055, 0.042, 0.08, hx, 0.12, hz + 0.03, WM, MB.WOOD, 7)
	else:
		# proper headframe: four raking legs, bracing, a sheave wheel and a bucket
		var tp := 1.12
		b.box(0.46, 0.06, 0.46, hx, 0, hz, WM, MB.WOOD)
		b.box(0.26, 0.004, 0.26, hx, 0.061, hz, Color(0.1, 0.08, 0.07), MB.COL)
		var legs := [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]
		for k in 4:
			var c: Vector2 = legs[k]
			var c2: Vector2 = legs[(k + 1) % 4]
			_w_bar(b, Vector3(hx + c.x * 0.24, 0, hz + c.y * 0.24), Vector3(hx + c.x * 0.1, tp, hz + c.y * 0.1), 0.024, post, 5)
			if k < 2:
				for q in 2:
					var y0 := 0.1 + 0.46 * q
					var y1 := y0 + 0.44
					var r0 := lerpf(0.24, 0.1, y0 / tp)
					var r1 := lerpf(0.24, 0.1, y1 / tp)
					_w_bar(b, Vector3(hx + c.x * r0, y0, hz + c.y * r0), Vector3(hx + c2.x * r1, y1, hz + c2.y * r1), 0.012, WL, 3)
					_w_bar(b, Vector3(hx + c.x * r1, y1, hz + c.y * r1), Vector3(hx + c2.x * r1, y1, hz + c2.y * r1), 0.014, post, 3)
		b.box(0.28, 0.035, 0.28, hx, tp, hz, post, MB.WOOD)
		b.torus(0.11, 0.016, hx, tp + 0.13, hz, W_IRON, MB.IRON, 10, 3, Vector3(0, 0, PI * 0.5))
		b.box(0.016, 0.2, 0.02, hx, tp + 0.03, hz, WD, MB.WOOD)
		_h_roof(b, 0.42, 0.17, 0.42, hx, tp + 0.24, hz, _th(1), false, 0.05, {"trim": trim, "vent": false, "fin": false, "thick": 0.035, "fret": false})
		for c: Vector2 in legs:
			b.box(0.02, 0.22, 0.02, hx + c.x * 0.12, tp + 0.03, hz + c.y * 0.12, post, MB.WOOD)
		_w_bar(b, Vector3(hx, tp + 0.02, hz + 0.02), Vector3(hx, 0.34, hz + 0.02), 0.008, W_ROPE, 3, -1.0, MB.ROPE)
		b.cyl(0.075, 0.055, 0.12, hx, 0.24, hz + 0.02, WM, MB.WOOD, 8)
		b.cyl(0.0, 0.065, 0.05, hx, 0.35, hz + 0.02, C_TIN, MB.GOLD, 6)
		_w_pennant(b, hx, tp + 0.62, hz, Vector3(0.8, 0, 0.6), 0.28, 0.13, RED)
		b.box(0.014, 0.28, 0.014, hx, tp + 0.38, hz, post, MB.WOOD)
	# washing place: a little trough of water and the dulang pans
	var tx: float = 1.42 if lvl == 1 else 1.68
	var tz: float = 1.62 if lvl == 1 else 1.66
	b.box(0.44, 0.1, 0.26, tx, 0, tz, W_BARK.lightened(0.08), MB.WOOD)
	b.quad(0.37, 0.19, tx, 0.105, tz, Color(0.32, 0.66, 0.72), MB.GLAZE)
	_c_dulang(b, tx - 0.06, 0.1, tz + 0.02, 0.1)
	_c_dulang(b, tx - 0.36, 0.014, tz + 0.12, 0.11)
	# ore baskets, tools against the rock
	for k in mini(2 + lvl, 3):
		Props.basket(b, [0.32, 0.5, 0.36, 1.18, 1.3][k], 0.01, [1.42, 1.36, 1.6, 1.24, 1.14][k], C_TIN.darkened(0.25))
		for q in 3:
			b.box(0.04, 0.035, 0.035, [0.32, 0.5, 0.36, 1.18, 1.3][k] + 0.03 * (q - 1), 0.125 + 0.015 * (q % 2), [1.42, 1.36, 1.6, 1.24, 1.14][k] + 0.02 * (q % 2), C_TIN, MB.GOLD, Vector3(0.4, q, 0.3))
	_c_pick(b, Vector3(1.1, 0, 1.2), Vector3(1.1, 0.4, 1.02))
	_c_pick(b, Vector3(0.44, 0, 1.28), Vector3(0.4, 0.4, 1.12))
	if lvl == 1:
		# lean-to shelter with a sleeping mat and a water jar
		for s: float in [-1.0, 1.0]:
			_w_bar(b, Vector3(0.36 + s * 0.24, 0, 1.92), Vector3(0.36 + s * 0.24, 0.44, 1.92), 0.018, post, 5)
			_w_bar(b, Vector3(0.36 + s * 0.24, 0, 1.68), Vector3(0.36 + s * 0.24, 0.58, 1.68), 0.018, post, 5)
		_h_lean(b, 0.36, 1.6, 0.62, 0.4, 0.62, 0.18, _th(1), WL)
		b.box(0.42, 0.03, 0.24, 0.36, 0.05, 1.8, BAMBOO, MB.PANDAN)
		Props.jar(b, 0.72, 0.01, 1.84, Color(0.5, 0.29, 0.18))
		_w_ladder(b, Vector3(1.1, 0.0, 0.94), Vector3(0.98, 0.72, 0.74), Vector3(0.07, 0, 0.03), 5)
		return
	# palong: the long sluice box running down on trestles beside the hill
	var pa := Vector3(1.86, 0.78, 0.2)
	var pb := Vector3(1.86, 0.2, 1.52)
	if lvl == 3:
		pa.x = 1.92
		pb.x = 1.92
	var pd := pb - pa
	var ang := -atan2(pd.y, pd.z)
	var pm := (pa + pb) * 0.5
	var pl := pd.length()
	var old := b.base
	b.base = old * Transform3D(Basis(Vector3.RIGHT, ang), pm)
	b.box(0.17, 0.02, pl, 0, 0, 0, WM, MB.WOOD)
	for s: float in [-1.0, 1.0]:
		b.box(0.02, 0.09, pl, s * 0.085, 0, 0, WL.darkened(0.08), MB.WOOD)
	b.quad(0.15, pl - 0.02, 0, 0.05, 0, Color(0.36, 0.7, 0.78), MB.GLAZE)
	for k in 8:   # riffles with white water spilling over them
		b.box(0.15, 0.036, 0.014, 0, 0.02, (k / 7.0 - 0.5) * (pl - 0.14), WD, MB.WOOD)
		b.quad(0.12, 0.03, 0, 0.059, (k / 7.0 - 0.5) * (pl - 0.14) + 0.03, Color(0.9, 0.97, 0.97), MB.COL)
	b.base = old
	for k in 4:
		var t := 0.06 + 0.29 * k
		var p := pa.lerp(pb, t)
		for s: float in [-1.0, 1.0]:
			_w_bar(b, Vector3(p.x + s * 0.11 - (0.06 if s > 0.0 else 0.0), 0, p.z), Vector3(p.x + s * 0.06, p.y, p.z), 0.017, post, 4)
		_w_bar(b, Vector3(p.x - 0.1, p.y * 0.45, p.z), Vector3(p.x + 0.08, p.y * 0.45, p.z), 0.012, post, 3)
	b.sway = 0.1   # water falling into the trough
	_h_card(b, 0.12, 0.16, pb.x - 0.01, 0.07, pb.z + 0.02, Color(0.82, 0.94, 0.96), MB.COL)
	b.sway = 0.0
	# ore cart on plank rails coming out of the tunnel
	for s: float in [-1.0, 1.0]:
		b.box(0.03, 0.026, 0.74, ax + s * 0.09, 0.03, az + 0.32, W_BARK.lightened(0.1), MB.WOOD)
	for k in 5:
		b.box(0.3, 0.022, 0.05, ax, 0.012, az + 0.02 + 0.15 * k, WM, MB.WOOD)
	var cz := az + 0.44
	_h_loft(b, 0.18, 0.22, 0.26, 0.32, 0.16, ax, 0.12, cz, WM, MB.WOOD)
	b.box(0.27, 0.02, 0.33, ax, 0.262, cz, W_IRON, MB.IRON)
	b.sph(0.13, ax, 0.27, cz, rock.darkened(0.15), MB.CRAG, Vector3(0.9, 0.5, 1.15), 7, 4, 0.35, 2)
	for k in 5:
		b.box(0.05, 0.045, 0.045, ax + 0.05 * (k % 3 - 1), 0.31, cz + 0.045 * (k - 2), C_TIN, MB.GOLD, Vector3(0.5, k, 0.3))
	for c: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:
		b.cyl(0.055, 0.055, 0.024, ax + c.x * 0.125 + 0.012, 0.09, cz + c.y * 0.1, W_IRON, MB.IRON, 8, Vector3(0, 0, PI * 0.5))
	# shelter: a thatched hut on posts, a store shed later on
	var sx := 0.3
	var sz := 1.66
	if lvl == 2:
		for c: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			b.box(0.035, 0.5, 0.035, sx + c.x * 0.2, 0, sz + c.y * 0.24, post, MB.WOOD)
		_h_roof(b, 0.68, 0.26, 0.6, sx, 0.5, sz, _th(1), true, 0.05, {"trim": trim, "screen": trim, "fin": false})
		b.box(0.34, 0.1, 0.24, sx, 0, sz - 0.08, WM, MB.WOOD)
		_c_dulang(b, sx, 0.1, sz - 0.06, 0.09)
		_c_lamp(b, sx, 0.5, sz + 0.24, 0.9)
		Props.pelita(b, 1.2, 1.86, 0.5)
		for k in 3:
			_c_ingot(b, 1.12 + 0.02 * k, 0.012 + 0.04 * (k >> 1), 1.62 + 0.075 * (k % 2) + 0.035 * (k >> 1), true)
		return
	# level 3: plank store with an open hatch
	b.box(0.46, 0.42, 0.5, sx, 0.04, sz, Color(0.7, 0.45, 0.27), MB.WOOD)
	b.box(0.52, 0.04, 0.56, sx, 0, sz, STONEC, MB.PLASTER)
	old = _h_in(b, sx, 0.04, sz + 0.25)
	_door(b, 0, 0, 0.004, 0.17, 0.26, true, Color(0.3, 0.42, 0.44))
	b.base = old
	_window(b, sx + 0.23, 0.2, sz, 0.14, 0.13, true, Color(0.3, 0.42, 0.44))
	_h_roof(b, 0.7, 0.28, 0.62, sx, 0.46, sz, _th(1), true, 0.06, {"trim": trim, "screen": trim, "fin": false})
	# clay smelting furnace with a stubby chimney and molten tin running into a mould
	var ux := 1.18
	var uz := 1.44
	b.lathe(PackedVector2Array([Vector2(0.17, 0), Vector2(0.175, 0.1), Vector2(0.13, 0.24), Vector2(0.075, 0.34), Vector2(0.075, 0.5), Vector2(0.092, 0.53)]), ux, 0.01, uz, Color(0.76, 0.42, 0.28), MB.PLASTER, 10)
	b.torus(0.155, 0.013, ux, 0.17, uz, W_IRON, MB.IRON, 10, 3)
	b.cyl(0.07, 0.07, 0.006, ux, 0.54, uz, Color(1.0, 0.36, 0.08), MB.FIRE, 7)
	b.flame(ux, 0.543, uz, 0.06, 0.13, 3, 2)
	old = _h_in(b, ux, 0.01, uz, PI * 0.25)
	_c_arch(b, 0.14, 0.14, 0, 0.01, 0.185, Color(0.9, 0.28, 0.05), MB.FIRE)
	b.flame(0, 0.012, 0.193, 0.06, 0.12, 3, 0, 0.45, 0.004)
	_c_archrim(b, 0.14, 0.14, 0, 0.01, 0.18, 0.018, Color(0.55, 0.32, 0.22), MB.COL)
	b.base = old
	b.smoke(ux, 0.54, uz, Smoke.FURNACE, 0.8)
	for k in 4:
		var a := k * 1.7
		b.sph(0.035, ux + 0.2 + 0.03 * cos(a), 0.02, uz + 0.17 + 0.05 * sin(a), Color(0.17, 0.14, 0.14), MB.COL, Vector3.ONE, 5, 3, 0.3, k)
	# ingots stacked crosswise, and the famous tin money on a red cloth
	for k in 9:
		var row := int(k / 3.0)
		if row % 2 == 0:
			_c_ingot(b, 0.7, 0.012 + 0.04 * row, 1.74 + 0.07 * (k % 3), true, 1.05)
		else:
			_c_ingot(b, 0.65 + 0.05 * (k % 3), 0.012 + 0.04 * row, 1.81, false, 1.05)
	b.box(0.5, 0.09, 0.2, 1.13, 0, 1.85, WM, MB.WOOD)
	b.box(0.52, 0.012, 0.22, 1.13, 0.09, 1.85, Color(0.66, 0.12, 0.13), MB.SONGKET)
	_c_tampang(b, 1.13, 0.102, 1.84, 0.95)
	_c_tinbeast(b, 0.97, 0.102, 1.86, 0, -0.9, 0.95)
	_c_tinbeast(b, 1.3, 0.102, 1.87, 2, -0.7, 0.95)
	_c_tinbeast(b, 1.44, 0.012, 1.9, 1, -0.5, 1.0)
	_h_umbul(b, 0.06, 1.9, 0.95, Color(0.2, 0.42, 0.56))
	_h_umbul(b, 1.44, 1.02, 0.85, Color(0.72, 0.16, 0.14))
