class_name Models
extends RefCounted
## Building models: mesh() gives each of them, and here are the pieces they share (roofs, doors, ropes, lanterns, animals ...). The
## buildings stand in models_kampung.gd and the other models_*.gd. Each is built inside its tile footprint (0..w, 0..d) with its front toward +z / +x (the camera side).

const WD := Color(0.33, 0.25, 0.18)   # dark timber
const WM := Color(0.52, 0.39, 0.26)   # mid timber
const WL := Color(0.69, 0.54, 0.36)   # light timber
const BAMBOO := Color(0.8, 0.71, 0.5)
const THATCH_OLD := Color(0.5, 0.46, 0.36)
const ROYAL := Color(0.93, 0.76, 0.2)
const RED := Color(0.72, 0.2, 0.16)
const TEAL := Color(0.18, 0.56, 0.52)
const LIME := Color(0.91, 0.87, 0.78)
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
	elif variant != 0 and id != "rumah" and id != "door_leaf" and not DecorList.CATALOGUE.has(id):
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
	rng.seed = luck if id == "rumah" or DecorList.CATALOGUE.has(id) or variant == 0 else hash("%s:%d:0" % [id, lvl])   # stand: the bushes of a garden where its guests expect them
	LV = lvl if id != "istana" else (1 if lvl < 3 else (2 if lvl < 5 else 3))
	match id:
		"ladang", "kubur_cina", "semaian", "tukar", "wakaf", "ikan_bakar", "akademi", "wayang", "rumah_pelawat": Later.of("models_play").build(b, id, lvl)
		"padang", "sepak_raga", "sasar", "tepian": Later.of("models_sport").build(b, id, lvl)
		"ladang_bare": Later.of("models_play").build(b, "ladang", lvl)
		"fruit_chilli": b.cyl(0.013, 0.004, 0.065, 0, 0, 0, Color(1, 1, 1), MB.COL, 4)
		"fruit_pepper": _w_bar(b, Vector3.ZERO, Vector3(0, -0.085, 0), 0.017, Color(1, 1, 1), 4, 0.006, MB.COL)
		"kubur_india", "kubur_kadazan", "kubur_iban": Later.of("models_rest").build(b, id, lvl)
		"kandang": ModelsPen.build(b, LV)
		_ when DecorList.CATALOGUE.has(id): Later.of("models_decor").build(b, id, lvl, variant)
		"sisi_melayu", "sisi_cina", "sisi_india", "sisi_kadazan", "sisi_iban": Later.of("models_shrine").yard(b, Later.of("models_shrine").YARDS[id])   # what stands beside a house
		"balai": ModelsHall.balai(b, lvl)
		"tabib": ModelsTown.tabib(b, lvl)
		"hospital": ModelsTown.hospital(b, lvl)
		"sekolah": ModelsTown.sekolah(b, lvl)
		"warung": ModelsTown.warung(b, lvl)
		"pasar": ModelsTown.pasar(b, lvl)
		"kubur": ModelsTown.kubur(b, lvl, variant)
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
		_: Later.of("models_kampung").build(b, id, lvl, variant, rng)   # all the others: homes, farms, workshops, ships, places of worship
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

## Verandah floor on short posts, from the wall line outward.
static func _h_deck(b: MB, cx: float, cz: float, w: float, d: float, st: float, post: Color) -> void:
	b.box(w, 0.045, d, cx, st, cz, WL, MB.WOOD)
	b.box(w - 0.02, 0.05, 0.03, cx, st - 0.05, cz + d * 0.5 - 0.03, post, MB.WOOD)
	var n := maxi(2, int(round(w / 0.5)) + 1)
	for k in n:
		var px := cx - w * 0.5 + 0.05 + (w - 0.1) * k / (n - 1)
		b.cyl(0.026, 0.03, st, px, 0, cz + d * 0.5 - 0.06, post, MB.WOOD, 5)
		b.box(0.09, 0.04, 0.09, px, 0, cz + d * 0.5 - 0.06, STONEC, MB.STONE)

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

## Abstract brush-stroke character for signboards, about 0.1 high.
static func _h_glyph(b: MB, x: float, y: float, z: float, k: int, col: Color, mat: float, s := 1.0) -> void:
	_h_card(b, 0.09 * s, 0.014 * s, x, y + 0.072 * s, z, col, mat)
	_h_card(b, 0.014 * s, 0.096 * s, x + [0.0, -0.02, 0.018, 0.0][k % 4] * s, y, z + 0.001, col, mat)
	_h_card(b, 0.07 * s, 0.013 * s, x, y + [0.034, 0.04, 0.02, 0.044][k % 4] * s, z + 0.002, col, mat)
	if k % 2 == 0:
		_h_card(b, 0.088 * s, 0.013 * s, x, y, z + 0.003, col, mat)
	else:
		_h_card(b, 0.013 * s, 0.05 * s, x + 0.034 * s, y, z + 0.003, col, mat)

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

# ---------- the communities: places of worship and trade houses ----------

const C_WHITE := Color(0.96, 0.93, 0.85)
const C_MARI := Color(1.0, 0.56, 0.08)      # marigold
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

# ---- tokong ----

## Name plaque: gold strokes on a dark lacquer board in a gilt frame, leaning forward.
static func _c_plaque(b: MB, x: float, y: float, z: float, w: float, n: int, col := Color(0.1, 0.12, 0.2)) -> void:
	var old := b.base
	b.base = old * Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(x, y, z))
	b.box(w + 0.05, 0.17, 0.03, 0, 0, 0, ROYAL, MB.GOLD, Vector3.ZERO, 0.05)
	_h_card(b, w, 0.13, 0, 0.02, 0.02, col, MB.WOOD)
	for k in n:
		_h_glyph(b, (k - (n - 1) * 0.5) * w / n, 0.035, 0.025, k, ROYAL, MB.GOLD, 0.95)
	b.base = old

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

# ---- lombong ----

const C_TIN := Color(0.9, 0.93, 0.97)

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

