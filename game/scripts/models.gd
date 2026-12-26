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
		return Color(0.42, 0.27, 0.2) if k == 0 else Color(0.5, 0.31, 0.22)
	if LV == 2:
		return Color(0.7, 0.55, 0.31) if k == 0 else Color(0.84, 0.66, 0.35)
	return Color(0.53, 0.46, 0.34) if k == 0 else Color(0.64, 0.54, 0.37)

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
		"pelita": _h_lamp(b, lvl)
		"kelapa": _h_kelapa(b, lvl, rng)
		"taman": _taman(b, rng)
		"jalan": _h_jalan(b, lvl)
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
		b.box(w * 0.46, h, 0.018, s * (w * 0.5 + w * 0.2), 0.0, 0.02 + w * 0.12, leaf, MB.WOOD, Vector3(0, -s * 0.52, 0))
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
		b.cyl(0.0, 0.062, 0.055, sx, 0.17, z + ln + 0.03, ROYAL if LV >= 3 else Color(0.78, 0.4, 0.28), MB.GOLD if LV >= 3 else MB.COL, 6)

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

static func _door(b: MB, x: float, y: float, z: float, w: float, h: float, lit := true, paint := Color(-1, 0, 0)) -> void:
	# framed doorway with a carved fanlight; two leaves stand open when lit, otherwise it is barred
	var leaf := WM if paint.r < 0.0 else paint
	var old := _h_in(b, x, y, z)
	if lit:
		_h_card(b, w, h, 0, 0, 0.007, LAMPC, MB.GLOW, 1.0, 0.25)
		for s: float in [-1.0, 1.0]:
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
	for p: Vector2 in [Vector2(-0.5, 0), Vector2(0.5, 0), Vector2(0.5, 1), Vector2(-0.5, 1)]:
		s.v.append(b.base * Vector3(x + p.x * w, y + p.y * h, z))
		s.n.append(nn)
		s.c.append(b._shaded(col, 1.0 - shade * (1.0 - p.y)))
		s.uv.append(Vector2((p.x + 0.5) * w, p.y * h) * uvs); s.uv2.append(m2)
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
	b.tube(pts, o.get("capr", 0.036), o.get("cap", col.darkened(0.28)), o.get("cmat", MB.WOOD if mat != MB.THATCH else MB.THATCH), 5, -1.0, 0.2, false)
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
			_h_strip(b, pts, thick, out, col.darkened(0.45), MB.COL)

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
	b.cyl(r, r * 1.1, h, x, y, z, col, MB.COL if tmat == MB.GOLD else MB.WOOD, 6)
	b.box(r * 3.2, r * 1.3, r * 3.2, x, y + h - r * 1.3, z, t, tmat)

## Wall front in the current frame (facing +z, centred): n bays with posts, plank dado, windows, carved frieze.
## door = index of the bay that holds the door (-1 for none).
static func _h_facade(b: MB, ln: float, h: float, n: int, door: int, post: Color, panel: Color, carve: Color, paint: Color, gold := false) -> void:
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
			_door(b, x, 0, 0.004, minf(0.3, bw * 0.6), h - fh - 0.15, true, paint)
		else:
			_window(b, x, h * 0.24 + 0.044, 0.004, minf(0.2, bw * 0.4), wh, false, paint)

## Red paper lantern hanging from (x, y, z).
static func _h_lantern(b: MB, x: float, y: float, z: float, s := 1.0, col := Color(1.0, 0.27, 0.15)) -> void:
	b.sway = 0.25
	b.box(0.008, 0.06 * s, 0.008, x, y - 0.06 * s, z, WD)
	b.lathe(PackedVector2Array([Vector2(0.026 * s, 0), Vector2(0.058 * s, 0.035 * s), Vector2(0.058 * s, 0.07 * s), Vector2(0.026 * s, 0.105 * s)]), x, y - 0.165 * s, z, col, MB.GLOW, 7, Vector3.ZERO, 0.1)
	b.cyl(0.03 * s, 0.03 * s, 0.014 * s, x, y - 0.064 * s, z, ROYAL, MB.GOLD, 5)
	b.box(0.014 * s, 0.05 * s, 0.014 * s, x, y - 0.215 * s, z, ROYAL, MB.GOLD)
	b.sway = 0.0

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
	_h_strip(b, PackedVector3Array([Vector3(cx - hw, hy - drop, z0 + d), Vector3(cx + hw, hy - drop, z0 + d)]), 0.05, Vector3(0, 0, 1), col.darkened(0.45), MB.COL)
	_h_strip(b, PackedVector3Array([Vector3(cx - hw, hy - drop - 0.045, z0 + d - 0.02), Vector3(cx + hw, hy - drop - 0.045, z0 + d - 0.02)]), 0.05, Vector3(0, 0, 1), trim, MB.CARVE, 2.0)
	for sx: float in [-1.0, 1.0]:
		_h_strip(b, PackedVector3Array([Vector3(cx + sx * (hw + 0.004), hy + 0.01, z0), Vector3(cx + sx * (hw + 0.004), hy - drop + 0.01, z0 + d)]), 0.075, Vector3(sx, 0, 0), trim, MB.WOOD)

# ---------- buildings ----------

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
		_door(b, cx, fy, fz, 0.2, 0.34, true, paint)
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
		_door(b, sx, fy, fz, 0.2, 0.34, true, paint)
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
		_door(b, sx, fy, fz, 0.2, 0.34, true, paint)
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
	b.at(1.5 if v != 1 else 0.75, 0, 1.78, 0, 0.62)
	Props.bush(b, rng, Color(0.88, 0.25, 0.2))
	b.reset()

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
		b.torus(0.19 + (y - 0.2) * 0.16, 0.012, 0.25, y, 1.12, post, MB.COL, 10, 3)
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
			b.cyl(0.05, 0.095, 0.035, px, st - 0.1, pz, Color(0.74, 0.48, 0.3), MB.COL, 7)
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
	_door(b, cx, y + 0.03, cz + d * 0.5 + 0.03, 0.26, 0.36, false, Color(0.55, 0.38, 0.22) if lvl == 1 else (Color(0.2, 0.46, 0.42) if lvl == 2 else Color(0.62, 0.16, 0.12)))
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
	b.box(xf + 0.06 - xi, 0.012, ln, (xf + 0.06 + xi) * 0.5, 0.07, zc, f0, MB.COL, Vector3.ZERO, 0.0)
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
	b.box(xf - xb, ye - y2, ln, (xf + xb) * 0.5, y2, zc, Color(0.72, 0.5, 0.3) if lvl == 1 else pastel, MB.WOOD if lvl == 1 else MB.COL, Vector3.ZERO, 0.08)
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
		b.box(0.014, 0.15 if k == 0 else 0.24, 0.72, xf - 0.02, y1 - (0.15 if k == 0 else 0.24), bz, Color(0.9, 0.76, 0.48), MB.PANDAN)
		b.cyl(0.024, 0.024, 0.74, xf - 0.02, y1 - (0.17 if k == 0 else 0.26), bz - 0.37, Color(0.8, 0.62, 0.36), MB.WEAVE, 6, Vector3(PI * 0.5, 0, 0))
	Props.crate(b, 1.38, 0.082, 2.52, 0.17)
	Props.crate(b, 1.38, 0.252, 2.5, 0.13, Color(0.72, 0.54, 0.34))
	Props.barrel(b, 1.38, 0.082, 2.3)
	# ---- arcade columns, upper facade ----
	old = _h_in(b, xf, 0, zc, PI * 0.5)
	for k in 4:
		var x := -ln * 0.5 + 0.05 + (ln - 0.1) * k / 3.0
		if lvl == 1:
			_h_col(b, x, 0.07, -0.02, y1 - 0.07, colc, 0.034, WD)
		else:
			b.box(0.1, y1 - 0.07, 0.09, x, 0.07, -0.03, colc, MB.PLASTER, Vector3.ZERO, 0.08)
			b.box(0.13, 0.12, 0.12, x, 0.07, -0.03, Color(0.16, 0.42, 0.46) if lvl == 3 else shut, MB.GLAZE if lvl == 3 else MB.COL)
			b.box(0.14, 0.04, 0.13, x, y1 - 0.06, -0.03, ROYAL if lvl == 3 else lime, MB.GOLD if lvl == 3 else MB.COL)
			# pilaster above
			b.box(0.08, ye - y2, 0.03, x, y2, 0.01, lime, MB.COL, Vector3.ZERO, 0.05)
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
				b.extrude(pts, 0.03, wx, yw + hh, 0.01, lime, MB.COL)
				pts = PackedVector2Array()
				for a in 6:
					pts.append(Vector2(cos(PI * a / 5.0) * 0.058, sin(PI * a / 5.0) * 0.05))
				b.extrude(pts, 0.012, wx, yw + hh + 0.004, 0.026, [Color(0.3, 0.7, 0.9), Color(0.98, 0.75, 0.3), Color(0.9, 0.4, 0.35)][k], MB.GLOW)
		if lvl >= 2:
			b.box(bay - 0.12, 0.022, 0.035, x, yw - 0.035, 0.014, lime, MB.COL)
	# cornice and signboard over the arcade
	b.box(ln + 0.1, 0.045, 0.09, 0, ye - 0.03, 0.02, WD if lvl == 1 else lime, MB.WOOD if lvl == 1 else MB.COL)
	b.box(0.72 if lvl < 3 else 1.0, 0.15, 0.03, 0, y1 - 0.06, 0.045, Color(0.16, 0.1, 0.08) if lvl < 3 else Color(0.62, 0.1, 0.09), MB.WOOD if lvl == 1 else MB.COL)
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
	_h_roof(b, ln + (0.24 if lvl == 1 else 0.02), 0.44, xf - xb + 0.22, rx, ye, zc, tile, true, 0.07 if lvl > 1 else 0.05, {"mat": MB.TILE, "trim": WD if lvl == 1 else lime, "tmat": MB.WOOD if lvl == 1 else MB.COL, "cap": lime if lvl > 1 else tile.darkened(0.25), "cmat": MB.COL, "capr": 0.045, "gable": lime if lvl > 1 else Color(0.62, 0.42, 0.25), "screen": WL, "vent": lvl == 1, "inset": 0.1, "fret": lvl >= 2, "fin": false, "curve": 0.25})
	if lvl >= 2:
		# parapet gables with a rounded crown at both ends, tile-capped
		for s: float in [-1.0, 1.0]:
			var pts := PackedVector2Array([Vector2(-0.83, -0.02), Vector2(0.83, -0.02), Vector2(0.81, 0.08), Vector2(0.44, 0.3)])
			for a in 5:
				pts.append(Vector2(cos(PI * (a + 0.6) / 5.2) * 0.3, 0.42 + sin(PI * (a + 0.6) / 5.2) * 0.2))
			pts.append(Vector2(-0.44, 0.3)); pts.append(Vector2(-0.81, 0.08))
			var gz := zc + s * (ln * 0.5 + 0.0)
			b.extrude(pts, 0.07, rx, ye, gz, pastel, MB.COL, Vector3.ZERO, 0.08)
			var cap := PackedVector3Array()
			for q in range(2, pts.size()):
				cap.append(Vector3(rx + pts[q].x, ye + pts[q].y + 0.012, gz))
			b.tube(cap, 0.04, lime if lvl == 2 else tile, MB.COL, 5, -1.0, 0.1, true)
			if s > 0.0:
				# plaster medallion
				b.cyl(0.13, 0.13, 0.02, rx, ye + 0.32, gz + 0.034, lime, MB.COL, 12, Vector3(PI * 0.5, 0, 0), 0.0)
				b.cyl(0.09, 0.09, 0.012, rx, ye + 0.32, gz + 0.052, LAMPC if lvl == 3 else shut, MB.GLOW if lvl == 3 else MB.COL, 8, Vector3(PI * 0.5, 0, 0), 0.0)
	# ---- end wall toward +z ----
	old = _h_in(b, 0, 0, zc + ln * 0.5)
	_window(b, 0.56, 0.3, 0.003, 0.2, 0.26, false, shut)
	_window(b, 0.5, y2 + 0.1, 0.003, 0.19, 0.24, false, shut)
	_window(b, 1.16, y2 + 0.1, 0.003, 0.19, 0.24, false, shut)
	if lvl >= 2:
		_h_card(b, 1.36, 0.2, 0.9, 0.07, 0.006, Color(0.16, 0.42, 0.46) if lvl == 3 else shut, MB.GLAZE if lvl == 3 else MB.COL)
		b.box(1.44, 0.025, 0.03, 0.88, 0.27, 0.01, lime, MB.COL)
		# striped awning over a kuih stall
		for k in 6:
			b.box(0.105, 0.014, 0.27, 0.78 + k * 0.105, 0.66, 0.13, RED if k % 2 == 0 else lime, MB.COL, Vector3(0.5, 0, 0))
		b.box(0.56, 0.2, 0.15, 1.04, 0.0, 0.16, WM, MB.WOOD)
		b.box(0.6, 0.02, 0.19, 1.04, 0.2, 0.16, lime, MB.COL)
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
		b.box(0.36, 0.34, 1.16, rx, ye + 0.3, zc, lime, MB.COL)
		old = _h_in(b, rx + 0.18, ye + 0.47, zc, PI * 0.5)
		for k in 5:
			_h_card(b, 0.17, 0.12, (k - 2) * 0.22, 0, 0.006, LAMPC, MB.GLOW)
			_h_card(b, 0.17, 0.12, (k - 2) * 0.22, 0, 0.012, shut, MB.CARVE)
		b.base = old
		_h_roof(b, 1.42, 0.22, 0.64, rx, ye + 0.63, zc, tile, true, 0.09, {"mat": MB.TILE, "trim": lime, "tmat": MB.COL, "cap": lime, "cmat": MB.COL, "capr": 0.036, "gable": pastel, "vent": false, "fin": false, "inset": 0.08})
		for s: float in [-1.0, 1.0]:
			_h_spire(b, rx, ye + 0.92, zc + s * 0.68, 0.55)
		# curved front pediment breaking the eave, with a gilded phoenix medallion
		old = _h_in(b, xf + 0.05, ye - 0.04, zc, PI * 0.5)
		var pe := PackedVector2Array([Vector2(-0.36, 0), Vector2(0.36, 0), Vector2(0.34, 0.08), Vector2(0.2, 0.15)])
		for a in 5:
			pe.append(Vector2(cos(PI * (a + 0.5) / 5.0) * 0.14, 0.18 + sin(PI * (a + 0.5) / 5.0) * 0.1))
		pe.append(Vector2(-0.2, 0.15)); pe.append(Vector2(-0.34, 0.08))
		b.extrude(pe, 0.06, 0, 0, 0.05, pastel, MB.COL, Vector3.ZERO, 0.05)
		var rim := PackedVector3Array()
		for q in range(2, pe.size()):
			rim.append(Vector3(pe[q].x, pe[q].y + 0.01, 0.05))
		b.tube(rim, 0.026, lime, MB.COL, 5, -1.0, 0.1)
		b.cyl(0.072, 0.072, 0.02, 0, 0.14, 0.08, ROYAL, MB.GOLD, 10, Vector3(PI * 0.5, 0, 0), 0.0)
		for s: float in [-1.0, 1.0]:
			_h_card(b, 0.17, 0.05, s * 0.18, 0.03, 0.085, Color(0.55, 0.83, 0.79), MB.CARVE, 2.0)
		b.base = old
		# hanging scrolls beside the door, moon lanterns
		old = _h_in(b, xf, 0, zc, PI * 0.5)
		for s: float in [-1.0, 1.0]:
			b.box(0.1, 0.42, 0.012, s * bay * 0.5, 0.28, 0.028, Color(0.74, 0.12, 0.1), MB.COL)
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
	# village well with a windlass under a little hip roof
	var lvl := LV
	var post := WD if lvl < 3 else RED.darkened(0.15)
	if lvl >= 2:
		b.cyl(0.47, 0.49, 0.035, 0.5, 0, 0.5, STONEC, MB.STONE, 12)
	b.lathe(PackedVector2Array([Vector2(0.29, 0), Vector2(0.265, 0.2), Vector2(0.3, 0.22), Vector2(0.3, 0.27), Vector2(0.21, 0.27), Vector2(0.2, 0.2)]), 0.5, 0, 0.5, Color(0.78, 0.74, 0.67) if lvl < 3 else Color(0.74, 0.42, 0.32), MB.STONE if lvl < 3 else MB.BRICK, 12)
	b.cyl(0.205, 0.205, 0.004, 0.5, 0.215, 0.5, Color(0.16, 0.4, 0.46), MB.PADDY, 12)
	if lvl >= 3:
		# glazed tile band and gilded lip
		b.cyl(0.285, 0.285, 0.07, 0.5, 0.1, 0.5, Color(0.12, 0.44, 0.48), MB.GLAZE, 12)
		b.torus(0.3, 0.014, 0.5, 0.265, 0.5, ROYAL, MB.GOLD, 12, 3)
	for sx: float in [-1.0, 1.0]:
		b.box(0.045, 0.74, 0.045, 0.5 + sx * 0.32, 0, 0.5, post, MB.WOOD)
		b.box(0.075, 0.06, 0.075, 0.5 + sx * 0.32, 0, 0.5, STONEC, MB.STONE)
		# knee braces
		b.box(0.02, 0.17, 0.02, 0.5 + sx * 0.25, 0.58, 0.5, post, MB.WOOD, Vector3(0, 0, -sx * 0.75))
	b.cyl(0.022, 0.022, 0.72, 0.14, 0.52, 0.5, WL, MB.WOOD, 6, Vector3(0, 0, -PI * 0.5))
	b.cyl(0.042, 0.042, 0.16, 0.42, 0.52, 0.5, Color(0.84, 0.72, 0.48), MB.WEAVE, 7, Vector3(0, 0, -PI * 0.5))
	b.box(0.02, 0.11, 0.02, 0.87, 0.46, 0.5, WL, MB.WOOD)
	b.box(0.008, 0.18, 0.008, 0.5, 0.36, 0.5, WL)
	b.cyl(0.055, 0.042, 0.085, 0.5, 0.285, 0.5, WM, MB.WOOD, 7)
	var trim := Color(0.62, 0.48, 0.32) if lvl == 1 else (Color(0.93, 0.86, 0.68) if lvl == 2 else Color(0.9, 0.68, 0.34))
	b.box(0.78, 0.035, 0.04, 0.5, 0.74, 0.5, post, MB.WOOD)
	if lvl == 1:
		_h_roof(b, 0.86, 0.24, 0.6, 0.5, 0.75, 0.5, _th(1), false, 0.04, {"trim": trim, "vent": false, "inset": 0.06, "capr": 0.026})
	else:
		_h_limas(b, 0.92, 0.27, 0.68, 0.5, 0.75, 0.5, _th(1), 0.3, {"flare": 0.05, "capr": 0.02})
	# water pails and wet stones
	b.cyl(0.055, 0.042, 0.09, 0.22, 0, 0.86, WM, MB.WOOD, 7)
	b.cyl(0.045, 0.045, 0.004, 0.22, 0.09, 0.86, Color(0.3, 0.55, 0.6), MB.PADDY, 7)
	Props.jar(b, 0.84, 0, 0.84, Color(0.72, 0.4, 0.26))
	if lvl >= 2:
		if lvl == 2:
			Props.plant_pot(b, 0.12, 0.0, 0.5, Color(0.72, 0.4, 0.28))
		Props.plant_pot(b, 0.62, 0.03, 0.9, Color(0.72, 0.4, 0.28))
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
	b.cyl(0.97, 0.98, 0.018, 1.0, 0, 1.0, Color(0.45, 0.66, 0.3), MB.COL, 18, Vector3.ZERO, 0.0)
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
			b.sph(0.024, px + 0.09, 0.056, pz - 0.05, Color(1.0, 0.5, 0.16), MB.COL, Vector3(1.8, 0.35, 0.8), 5, 3)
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
		b.lathe(PackedVector2Array([Vector2(0.09, 0), Vector2(0.04, 0.06), Vector2(0.035, 0.18), Vector2(0.15, 0.22), Vector2(0.16, 0.25)]), 1.0, 0.05, 1.0, LIME, MB.PLASTER, 8)
		b.cyl(0.14, 0.14, 0.004, 1.0, 0.302, 1.0, Color(0.3, 0.62, 0.68), MB.PADDY, 8)
		b.lathe(PackedVector2Array([Vector2(0.025, 0), Vector2(0.02, 0.08), Vector2(0.075, 0.11), Vector2(0.0, 0.15)]), 1.0, 0.3, 1.0, ROYAL, MB.GOLD, 7)
		Props.stone_lantern(b, 0.38, 0, 1.36)
		for s: float in [-1.0, 1.0]:
			_h_lantern(b, wx + s * 0.36, 0.68, wz + 0.3, 0.7, Color(1.0, 0.72, 0.3))
		_h_payung(b, 1.74, 0.86, 0.95)

## Single tall bloom with two leaves for flower beds.
static func _h_flower(b: MB, x: float, z: float, h: float, col: Color) -> void:
	b.sway = 0.3
	b.sph(0.07, x, 0.05, z, Color(0.28, 0.52, 0.24), MB.COL, Vector3(1, 0.9, 1), 5, 3)
	b.sph(0.042, x, h + 0.02, z, col, MB.COL, Vector3(1, 0.6, 1), 5, 3)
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
	_h_loft(b, 0.28, 0.28, 0.0, 0.0, 0.13, 0.5, 1.07, 0.5, _th(0) if lvl == 2 else Color(0.62, 0.17, 0.13), MB.COL, 0.4, 0.0, 0.015)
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
		b.sph(0.045, 0.74 + 0.08 * (k % 2) - 0.05 * (k / 3.0), 0.04, 0.72 + 0.09 * (k % 3) * 0.7, Color(0.5, 0.62, 0.24) if k % 2 == 0 else Color(0.5, 0.34, 0.2), MB.COL, Vector3(1, 1.15, 1), 5, 3)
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

## Path tile: trodden cobbles, then dressed flagstones between kerbs, then red Melaka brick with gilded inlay.
static func _h_jalan(b: MB, lvl: int) -> void:
	if lvl == 1:
		b.box(0.98, 0.022, 0.98, 0.5, 0.0, 0.5, Color(0.7, 0.63, 0.5), MB.STONE, Vector3.ZERO, 0.0)
		for p: Array in [[0.2, 0.24, 0.13], [0.52, 0.16, 0.1], [0.8, 0.3, 0.14], [0.36, 0.55, 0.14], [0.7, 0.64, 0.13], [0.2, 0.83, 0.12], [0.52, 0.87, 0.1]]:
			b.cyl(p[2] * 0.86, p[2], 0.04, p[0], 0.0, p[1], Color(0.82, 0.78, 0.7).darkened(0.07 * (int(float(p[0]) * 10.0) % 3)), MB.COL, 5, Vector3(0, float(p[0]) * 5.0, 0), 0.3)
		return
	var kerb := Color(0.6, 0.56, 0.5) if lvl == 2 else Color(0.9, 0.7, 0.32)
	b.box(1.0, 0.03, 1.0, 0.5, 0.0, 0.5, kerb, MB.COL if lvl == 2 else MB.GOLD, Vector3.ZERO, 0.0)
	if lvl == 2:
		# irregular dressed flags
		for r: Array in [[0.26, 0.2, 0.44, 0.32], [0.74, 0.27, 0.44, 0.46], [0.26, 0.53, 0.44, 0.28], [0.17, 0.83, 0.26, 0.26], [0.42, 0.83, 0.18, 0.26], [0.74, 0.74, 0.44, 0.42]]:
			b.box(r[2], 0.045, r[3], r[0], 0.0, r[1], Color(0.84, 0.8, 0.72).darkened(0.05 * (int(float(r[1]) * 20.0) % 3)), MB.STONE, Vector3.ZERO, 0.0)
	else:
		b.box(0.88, 0.044, 0.88, 0.5, 0.0, 0.5, Color(0.78, 0.4, 0.3), MB.BRICK, Vector3.ZERO, 0.0)
		b.box(0.42, 0.05, 0.42, 0.5, 0.0, 0.5, Color(0.95, 0.9, 0.78), MB.COL, Vector3(0, PI * 0.25, 0), 0.0)
		b.box(0.3, 0.055, 0.3, 0.5, 0.0, 0.5, Color(0.14, 0.46, 0.48), MB.GLAZE, Vector3(0, PI * 0.25, 0), 0.0)
		b.box(0.13, 0.06, 0.13, 0.5, 0.0, 0.5, Color(0.95, 0.76, 0.34), MB.GOLD, Vector3.ZERO, 0.0)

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
	_h_facade(b, w, wh, 5, 2, post, wall.darkened(0.18), carve, paint, gold)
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
			b.box(0.5, 0.034, 4.0 - z0 + 0.06, cx, 0, (4.0 + z0 - 0.06) * 0.5, Color(0.72, 0.1, 0.13), MB.SONGKET)
	if lvl >= 4:
		# paved court with a patterned brick field and lime edging
		b.box(3.7, 0.014, 1.3, cx, 0, 3.22, Color(0.8, 0.44, 0.32) if lvl == 5 else Color(0.8, 0.7, 0.54), MB.BRICK if lvl == 5 else MB.STONE)
		for s: float in [-1.0, 1.0]:
			b.box(0.04, 0.034, 1.1, cx + s * 0.52, 0, 3.4, LIME if lvl == 4 else ROYAL, MB.COL if lvl == 4 else MB.GOLD)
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
		b.box(0.23, 0.04, 0.23, gx, 0.46, 3.86, trim, MB.COL if lvl < 5 else MB.GOLD)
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
	b.box(ln, 0.035, 0.12, 0, 0.2, 0, Color(0.74, 0.36, 0.24) if lvl < 5 else ROYAL, MB.COL if lvl < 5 else MB.GOLD)
	b.base = old

## Tall festival banner curving over at the tip (umbul-umbul).
static func _h_umbul(b: MB, x: float, z: float, h: float, col: Color) -> void:
	b.tube(PackedVector3Array([Vector3(x, 0, z), Vector3(x, h * 0.72, z), Vector3(x + 0.03, h * 0.93, z), Vector3(x + 0.14, h, z)]), 0.013, WL, MB.WOOD, 4, 0.007)
	b.box(0.09, 0.05, 0.09, x, 0, z, STONEC, MB.STONE)
	b.sway = 0.5
	b.box(0.13, h * 0.62, 0.012, x + 0.075, h * 0.28, z, col, MB.SONGKET, Vector3.ZERO, 0.1)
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
		b.lathe(PackedVector2Array([Vector2(0.06, 0), Vector2(0.09, 0.08), Vector2(0.09, 0.18), Vector2(0.08, 0.2)]), x + s * 0.14, 0.13, z + 0.06, Color(0.7, 0.16, 0.12), MB.COL, 8)
		b.cyl(0.078, 0.078, 0.008, x + s * 0.14, 0.33, z + 0.06, Color(0.96, 0.9, 0.76), MB.COL, 8)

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
	b.sph(0.12, x, 0.32, z, Color(0.24, 0.5, 0.24), MB.COL, Vector3.ONE, 7, 5, 0.2, 3)
	b.sph(0.075, x, 0.47, z, Color(0.3, 0.58, 0.27), MB.COL, Vector3.ONE, 6, 4, 0.2, 5)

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
			pass   # levels are built in place, see _gudang
		"kedai":
			pass   # levels are built in place, see _kedai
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
			pass   # levels are built in place, see _perigi
		"pelita":
			pass   # levels are built in place, see _h_lamp
		"kelapa":
			pass   # levels are built in place, see _h_kelapa
		"taman":
			pass   # levels are built in place, see _taman
