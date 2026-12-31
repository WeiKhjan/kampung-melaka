class_name SmallArt
extends RefCounted
## The small animals of SmallLife, built in code like everything else: one mesh to a pose, shared by all of a kind
## (they are drawn as MultiMeshes). Every animal looks towards +z and stands on y = 0; sizes are in tiles and a little
## larger than life, so that they can be made out beside the people.

static var _made := {}
static var _wing: ShaderMaterial
static var _ring: StandardMaterial3D
static var _glow: StandardMaterial3D

## The mesh of a pose, e.g. mesh("dove"), mesh("egret_peck"). Made once.
static func mesh(id: String) -> Mesh:
	if _made.has(id):
		return _made[id]
	var b := MB.new()
	var m: Mesh = null
	match id:
		"dove": _dove(b)
		"dove_fly": m = Flight.mesh(Flight.Species.DOVE, 0.11, wing())
		"egret": _wader(b, false, Color(0.98, 0.98, 0.95), Color(0.87, 0.9, 0.93), Color(0.95, 0.72, 0.2), Color(0.25, 0.23, 0.2), 0.8)
		"egret_peck": _wader(b, true, Color(0.98, 0.98, 0.95), Color(0.87, 0.9, 0.93), Color(0.95, 0.72, 0.2), Color(0.25, 0.23, 0.2), 0.8)
		"egret_fly": m = Flight.mesh(Flight.Species.EGRET, 0.2, wing())
		"kingfisher": _kingfisher(b, false)
		"kingfisher_fish": _kingfisher(b, true)
		"kingfisher_fly": m = Flight.mesh(Flight.Species.KINGFISHER, 0.075, wing())
		"stake": _stake(b)
		"fish": Models._w_fish(b, 0, 0, -0.055, 0.11, Color(0.72, 0.78, 0.82), true)   # (on its side, along z: SmallLife turns it upright)
		"hen": _hen(b)
		"chick": _chick(b)
		"duck_swim": _duck(b, false)
		"duck_stand": _duck(b, true)
		"munia": _percher(b, 1.25, Color(0.58, 0.29, 0.13), Color(0.64, 0.34, 0.16), Color(0.95, 0.92, 0.86), Color(0.72, 0.8, 0.9), 0.011, 0.03, Color(0.5, 0.25, 0.11), 1.15)   # pipit uban: chestnut, with a white head
		"munia_fly": m = Flight.mesh(Flight.Species.MUNIA, 0.085, wing())
		"dragonfly_red": m = _dragonfly(b, Color(0.86, 0.16, 0.12))
		"dragonfly_blue": m = _dragonfly(b, Color(0.18, 0.52, 0.9))
		"macaque_sit": _macaque(b, true)
		"macaque_walk": _macaque(b, false)
		"squirrel": _squirrel(b)
		"mousedeer": _mousedeer(b)
		"otter_swim": _otter(b, true)
		"otter_land": _otter(b, false)
		"monitor": _monitor(b)
		"crab": _crab(b)
		"mudskipper": _mudskipper(b, false)
		"mudskipper_fin": _mudskipper(b, true)
		"turtle": _turtle(b)
		"heron": _wader(b, false, Color(0.63, 0.67, 0.74), Color(0.42, 0.47, 0.56), Color(0.93, 0.74, 0.25), Color(0.55, 0.5, 0.36), 0.95, Color(0.93, 0.93, 0.92))
		"heron_strike": _wader(b, true, Color(0.63, 0.67, 0.74), Color(0.42, 0.47, 0.56), Color(0.93, 0.74, 0.25), Color(0.55, 0.5, 0.36), 0.95, Color(0.93, 0.93, 0.92))
		"heron_fly": m = Flight.mesh(Flight.Species.HERON, 0.24, wing())
		"bat": m = Flight.mesh(Flight.Species.BAT, 0.14, wing())
		"swallow": _percher(b, 1.15, Color(0.12, 0.17, 0.42), Color(0.95, 0.93, 0.88), Color(0.1, 0.13, 0.34), Color(0.12, 0.1, 0.1), 0.008, 0.075, Color(0.09, 0.12, 0.3), 1.0, true)
		"swallow_fly": m = Flight.mesh(Flight.Species.SWALLOW, 0.085, wing())
		"hornbill_fly": m = Flight.mesh(Flight.Species.HORNBILL, 0.46, wing())
		"ring": m = _ring_mesh()
		"glow": m = _glow_mesh()
	if m == null:
		m = b.build()
	_made[id] = m
	return m

## What beats the wings of everything that flies here (the shader of the birds of Fx): each instance brings its own
## phase and pace in its custom data.
static func wing() -> ShaderMaterial:
	if _wing == null:
		_wing = ShaderMaterial.new()
		_wing.shader = load("res://shaders/fx_wing.gdshader")
	return _wing

## A ball of the animal in its coat, which lies from the nose (+z) to the tail; k: how fine it is, more on small ones.
static func _coat(b: MB, kind: float, k: float, r: float, x: float, y: float, z: float, col: Color, by := Vector3.ONE, seg := 8, rings := 5) -> void:
	var from := b.mark()
	b.sph(r, x, y, z, col, kind, by, seg, rings)
	Coat.lay(b, from, k)

# ---------- birds ----------

## A small bird sitting: the back, the breast, the head, the bill and the tail; folded wings, two feet.
static func _percher(b: MB, s: float, back: Color, breast: Color, head: Color, bill: Color, bill_len: float, tail: float, wingc: Color, big_head := 1.0, forked := false) -> void:
	b.grain = 5.0
	_coat(b, MB.FEATHER, 5.0, 0.03 * s, 0, 0.04 * s, 0, back, Vector3(0.92, 0.86, 1.45), 9, 6)
	_coat(b, MB.FEATHER, 5.0, 0.025 * s, 0, 0.037 * s, 0.016 * s, breast, Vector3(0.9, 0.9, 1.05), 8, 5)
	var hy := 0.07 * s
	var hz := 0.033 * s
	_coat(b, MB.FEATHER, 5.0, 0.0165 * s * big_head, 0, hy, hz, head, Vector3(0.95, 0.95, 1.08), 8, 5)
	Models._w_bar(b, Vector3(0, hy - 0.002 * s, hz + 0.012 * s * big_head), Vector3(0, hy - 0.006 * s, hz + (0.012 * big_head + bill_len) * s), 0.0048 * s * big_head, bill, 4, 0.0012 * s, MB.COL)
	for sx: float in [-1.0, 1.0]:
		b.sph(0.0038 * s, sx * 0.0125 * s * big_head, hy + 0.003 * s, hz + 0.008 * s * big_head, Color(0.05, 0.04, 0.04), MB.COL, Vector3.ONE, 5, 3)
		_coat(b, MB.FEATHER, 5.0, 0.021 * s, sx * 0.021 * s, 0.043 * s, -0.008 * s, wingc, Vector3(0.45, 0.78, 1.65), 7, 5)
		Models._w_bar(b, Vector3(sx * 0.009 * s, 0.0, 0.004 * s), Vector3(sx * 0.009 * s, 0.02 * s, 0.0), 0.0028 * s, Color(0.72, 0.42, 0.4), 3, -1.0, MB.COL)
	var from := b.mark()
	if forked:
		for side: float in [-1.0, 1.0]:
			var tip := Vector3(side * 0.021, 0.03, -0.03 - tail)
			b.tube(PackedVector3Array([Vector3(0, 0.04, -0.03) * s, tip * s]), 0.013 * s, wingc, MB.FEATHER, 5, 0.002 * s)
	else:
		b.tube(PackedVector3Array([Vector3(0, 0.04 * s, -0.03 * s), Vector3(0, 0.034 * s, (-0.03 - tail * 0.5) * s), Vector3(0, 0.03 * s, (-0.03 - tail) * s)]), 0.013 * s, wingc.darkened(0.15), MB.FEATHER, 5, 0.007 * s)
	b.pattern(from, 1.0, false, true)

## Tekukur, the spotted dove of every kampung: brown back, rosy breast, grey head, and the black collar with its white spots.
static func _dove(b: MB) -> void:
	b.grain = 5.0
	const S := 1.5
	_percher(b, S, Color(0.56, 0.45, 0.38), Color(0.8, 0.63, 0.6), Color(0.72, 0.7, 0.73), Color(0.3, 0.25, 0.25), 0.012, 0.06, Color(0.47, 0.37, 0.31))
	_coat(b, MB.FEATHER, 5.0, 0.0165 * S, 0, 0.058 * S, 0.022 * S, Color(0.1, 0.09, 0.1), Vector3(1.05, 0.5, 0.95), 8, 4)
	for k in 5:
		var a := (k - 2) * 0.55
		b.sph(0.0029 * S, sin(a) * 0.0165 * S, 0.0585 * S, (0.022 - cos(a) * 0.0155) * S, Color(0.96, 0.95, 0.92), MB.COL, Vector3.ONE, 4, 3)

## Raja udang: a big head on a small body, a long red bill, blue above and orange below, a white throat.
static func _kingfisher(b: MB, fish: bool) -> void:
	b.grain = 5.0
	_percher(b, 1.15, Color(0.16, 0.5, 0.85), Color(0.9, 0.5, 0.18), Color(0.14, 0.44, 0.8), Color(0.86, 0.2, 0.16), 0.034, 0.022, Color(0.1, 0.36, 0.72), 1.3)
	var white := Color(0.97, 0.96, 0.92)
	_coat(b, MB.FEATHER, 7.0, 0.014, 0, 0.063, 0.051, white, Vector3(1.1, 0.86, 0.8), 7, 4)
	for sx: float in [-1.0, 1.0]:
		_coat(b, MB.FEATHER, 7.0, 0.008, sx * 0.02, 0.074, 0.035, white, Vector3(0.55, 0.85, 1.6), 6, 4)
		b.sph(0.0016, sx * 0.021, 0.0865, 0.051, white, MB.COL, Vector3.ONE, 4, 3)
		Models._w_bar(b, Vector3(sx * 0.01, 0.002, 0), Vector3(sx * 0.014, 0.001, 0.019), 0.003, Color(0.84, 0.33, 0.16), 4, 0.0015, MB.COL)
	if fish:
		b.sph(0.011, 0.0, 0.07, 0.092, Color(0.82, 0.87, 0.92), MB.COL, Vector3(2.3, 0.75, 0.5), 7, 4)   # a small silver fish held crosswise
		var root := Vector3(-0.019, 0.07, 0.092)
		var fork := root - Vector3.RIGHT * 0.012
		for side: float in [-1.0, 1.0]:
			b.sph(0.002, 0.017, 0.072, 0.092 + side * 0.004, Color(0.11, 0.14, 0.18), MB.COL, Vector3.ONE, 4, 3)
			for tip: float in [-1.0, 1.0]:
				var fin := fork + Vector3(-0.006, tip * 0.011, 0)
				Models._w_poly(b, PackedVector3Array([root, fin, fork]), Color(0.36, 0.56, 0.63), MB.COL, Vector3.BACK * side)

## Egret or heron on its long legs: upright with the neck in an S, or bent down with the bill at the ground.
static func _wader(b: MB, peck: bool, body: Color, wingc: Color, bill: Color, leg: Color, s: float, neck := Color(-1, 0, 0)) -> void:
	b.grain = 3.6
	b.at(0, 0, 0, 0, s)
	var w := body if neck.r < 0.0 else neck
	for sx: float in [-0.015, 0.015]:
		Models._w_bar(b, Vector3(sx, 0, 0), Vector3(sx, 0.12, -0.01), 0.005, leg, 3, -1.0, MB.COL)
	_coat(b, MB.FEATHER, 3.6, 0.045, 0, 0.145, -0.01, body, Vector3(0.75, 0.8, 1.5), 7, 5)
	var skull := Vector3(0, 0.05, 0.14) if peck else Vector3(0, 0.285, 0.075)
	_coat(b, MB.FEATHER, 3.6, 0.020, skull.x, skull.y, skull.z, w, Vector3(0.87, 1, 1.13), 8, 5)
	if neck.r >= 0.0:   # a heron: the black line over the eye, running out into a plume
		b.tube(PackedVector3Array([skull + Vector3(0, 0.012, 0.012), skull + Vector3(0, 0.014, -0.018), skull + Vector3(0, 0.0, -0.05)]), 0.008, Color(0.1, 0.1, 0.13), MB.COL, 4, 0.002)
	for side: float in [-1.0, 1.0]:
		b.sph(0.004, side * 0.016, skull.y + 0.004, skull.z + 0.006, Color(0.06, 0.045, 0.02), MB.COL, Vector3.ONE, 5, 3)
		_coat(b, MB.FEATHER, 3.6, 0.023, side * 0.023, 0.15, -0.022, wingc, Vector3(0.67, 1.1, 2.5), 8, 5)
	if peck:
		b.tube(PackedVector3Array([Vector3(0, 0.15, 0.04), Vector3(0, 0.17, 0.09), Vector3(0, 0.1, 0.13), Vector3(0, 0.05, 0.14)]), 0.014, w, MB.FEATHER, 5, 0.012)
		Models._w_bar(b, Vector3(0, 0.05, 0.14), Vector3(0, 0.0, 0.16), 0.009, bill, 3, 0.001, MB.COL)
	else:
		b.tube(PackedVector3Array([Vector3(0, 0.15, 0.04), Vector3(0, 0.2, 0.075), Vector3(0, 0.25, 0.05), Vector3(0, 0.285, 0.075)]), 0.014, w, MB.FEATHER, 5, 0.013)
		Models._w_bar(b, Vector3(0, 0.285, 0.075), Vector3(0, 0.275, 0.14), 0.009, bill, 3, 0.001, MB.COL)
	b.reset()

# ---------- the yard and the pond ----------

## A kampung hen: brown, a red comb and wattle, the tail up.
static func _hen(b: MB) -> void:
	b.grain = 4.0
	var c := Color(0.6, 0.36, 0.18)
	for sx: float in [-0.016, 0.016]:
		Models._w_bar(b, Vector3(sx, 0, 0.004), Vector3(sx, 0.045, 0), 0.004, Color(0.86, 0.66, 0.2), 3, -1.0, MB.COL)
	_coat(b, MB.FEATHER, 4.0, 0.042, 0, 0.075, 0, c, Vector3(0.85, 0.9, 1.25), 9, 6)
	_coat(b, MB.FEATHER, 4.0, 0.03, 0, 0.066, 0.02, c.lightened(0.12), Vector3(0.9, 0.9, 1.0), 8, 5)
	b.tube(PackedVector3Array([Vector3(0, 0.085, 0.03), Vector3(0, 0.115, 0.05), Vector3(0, 0.135, 0.056)]), 0.02, c.darkened(0.08), MB.FEATHER, 6, 0.016)
	_coat(b, MB.FEATHER, 4.0, 0.018, 0, 0.14, 0.058, c.darkened(0.05), Vector3(0.9, 1, 1.05), 7, 5)
	b.sph(0.009, 0, 0.158, 0.058, Color(0.86, 0.14, 0.12), MB.COL, Vector3(0.45, 1.0, 1.5), 5, 3)   # comb
	b.sph(0.006, 0, 0.127, 0.071, Color(0.86, 0.14, 0.12), MB.COL, Vector3(0.6, 1.2, 0.7), 5, 3)    # wattle
	Models._w_bar(b, Vector3(0, 0.14, 0.072), Vector3(0, 0.136, 0.09), 0.006, Color(0.9, 0.72, 0.25), 4, 0.001, MB.COL)
	for sx: float in [-1.0, 1.0]:
		b.sph(0.0035, sx * 0.014, 0.144, 0.066, Color(0.05, 0.04, 0.04), MB.COL, Vector3.ONE, 4, 3)
		_coat(b, MB.FEATHER, 4.0, 0.03, sx * 0.03, 0.08, -0.008, c.darkened(0.15), Vector3(0.4, 0.75, 1.3), 7, 5)
	for k in 3:   # tail feathers
		var from := b.mark()
		b.tube(PackedVector3Array([Vector3((k - 1) * 0.012, 0.09, -0.04), Vector3((k - 1) * 0.02, 0.135, -0.07), Vector3((k - 1) * 0.024, 0.155, -0.064)]), 0.012, c.darkened(0.25 + 0.05 * k), MB.FEATHER, 4, 0.004)
		b.pattern(from, 1.0, false, true)

## A chick: a yellow ball with a head, a beak and two feet.
static func _chick(b: MB) -> void:
	b.grain = 5.0
	var y := Color(0.98, 0.84, 0.3)
	_coat(b, MB.FUR, 5.0, 0.02, 0, 0.026, 0, y, Vector3(0.95, 0.95, 1.15), 7, 5)
	_coat(b, MB.FUR, 5.0, 0.013, 0, 0.046, 0.014, y.lightened(0.1), Vector3.ONE, 6, 4)
	Models._w_bar(b, Vector3(0, 0.045, 0.025), Vector3(0, 0.043, 0.035), 0.004, Color(0.92, 0.55, 0.15), 3, 0.001, MB.COL)
	for sx: float in [-1.0, 1.0]:
		b.sph(0.0026, sx * 0.009, 0.049, 0.022, Color(0.05, 0.04, 0.04), MB.COL, Vector3.ONE, 4, 3)
		Models._w_bar(b, Vector3(sx * 0.007, 0, 0.003), Vector3(sx * 0.007, 0.012, 0), 0.0025, Color(0.92, 0.6, 0.2), 3, -1.0, MB.COL)

## Itik kampung: white, an orange bill, afloat (y = 0 is the water) or on its orange feet.
static func _duck(b: MB, stand: bool) -> void:
	b.grain = 3.6
	var w := Color(0.95, 0.93, 0.86)
	var up := 0.045 if stand else 0.0
	_coat(b, MB.FEATHER, 3.6, 0.05, 0, 0.018 + up, 0, w, Vector3(0.8, 0.72, 1.35), 8, 5)
	b.tube(PackedVector3Array([Vector3(0, 0.03 + up, 0.04), Vector3(0, 0.062 + up, 0.05), Vector3(0, 0.08 + up, 0.052)]), 0.017, w, MB.FEATHER, 6, 0.014)
	_coat(b, MB.FEATHER, 3.6, 0.024, 0, 0.088 + up, 0.054, w, Vector3(0.9, 0.95, 1.05), 7, 5)
	b.box(0.02, 0.009, 0.034, 0, 0.078 + up, 0.086, Color(0.95, 0.62, 0.14))
	var from := b.mark()
	b.tube(PackedVector3Array([Vector3(0, 0.035 + up, -0.055), Vector3(0, 0.05 + up, -0.078)]), 0.016, w.darkened(0.06), MB.FEATHER, 5, 0.005)   # the tail, cocked
	b.pattern(from, 1.0, false, true)
	for sx: float in [-1.0, 1.0]:
		b.sph(0.0035, sx * 0.019, 0.094 + up, 0.066, Color(0.05, 0.04, 0.04), MB.COL, Vector3.ONE, 4, 3)
		_coat(b, MB.FEATHER, 3.6, 0.032, sx * 0.034, 0.026 + up, -0.008, w.darkened(0.08), Vector3(0.4, 0.6, 1.35), 7, 5)
		if stand:
			Models._w_bar(b, Vector3(sx * 0.018, 0.004, 0.0), Vector3(sx * 0.018, 0.04, -0.004), 0.005, Color(0.95, 0.6, 0.14), 3, -1.0, MB.COL)
			b.box(0.022, 0.004, 0.03, sx * 0.018, 0.0, 0.012, Color(0.95, 0.6, 0.14))

## Pepatung. Two pairs of wings work out of phase, even while hovering above the water.
static func _dragonfly(b: MB, c: Color) -> ArrayMesh:
	Models._w_bar(b, Vector3(0, 0, 0.02), Vector3(0, 0, -0.085), 0.006, c, 5, 0.003, MB.COL, true)
	b.sph(0.011, 0, 0.002, 0.022, c.darkened(0.15), MB.COL, Vector3(1, 1, 1.4), 6, 4)
	for sx: float in [-1.0, 1.0]:
		b.sph(0.0075, sx * 0.007, 0.004, 0.038, Color(0.2, 0.34, 0.3), MB.COL, Vector3.ONE, 5, 3)
	# Negative UV2.x selects hover in fx_wing. UV2.y is zero on the body and
	# the phase of each wing pair elsewhere. Keep the existing swarm and its seed.
	b.solid.uv2.fill(Vector2(-1, 0))
	for side: float in [-1.0, 1.0]:
		for k in 2:
			var start := b.solid.v.size()
			var root := Vector3(0, 0.005, 0.023 - k * 0.009)
			var tip := Vector3(side * (0.085 - k * 0.006), 0.005, 0.038 - k * 0.06)
			Flight._fan(b, root, tip, 0.009 + 0.003 * k, Color(0.78, 0.89, 0.91), Color(0.42, 0.6, 0.64))
			for i in range(start, b.solid.v.size()):
				b.solid.uv2[i] = Vector2(-1, 1.0 + k * 1.85)
	var mesh := b.build()
	mesh.surface_set_material(0, wing())
	return mesh

# ---------- the forest's edge ----------

## Kera, the long-tailed macaque: grey-brown, a pale face with a dark crest, a tail as long as itself. Sitting up with
## a fruit in its hands, or on all fours.
static func _macaque(b: MB, sit: bool) -> void:
	b.grain = 3.0
	var fur := Color(0.5, 0.44, 0.36)
	var pale := Color(0.82, 0.76, 0.66)
	var face := Color(0.84, 0.66, 0.58)
	if sit:
		_coat(b, MB.FUR, 3.0, 0.058, 0, 0.075, -0.01, fur, Vector3(0.95, 1.2, 0.95), 9, 6)                 # body, upright
		_coat(b, MB.FUR, 3.0, 0.044, 0, 0.07, 0.022, pale, Vector3(0.8, 1.15, 0.6), 8, 5)                    # belly
		var head := Vector3(0, 0.168, 0.012)
		_macaque_head(b, head, fur, face)
		for sx: float in [-1.0, 1.0]:
			_coat(b, MB.FUR, 3.0, 0.03, sx * 0.05, 0.03, 0.03, fur, Vector3(0.7, 0.6, 1.5), 7, 4)             # folded legs
			Models._w_bar(b, Vector3(sx * 0.05, 0.115, 0.0), Vector3(sx * 0.035, 0.075, 0.06), 0.014, fur, 5, 0.012, MB.FUR)   # arms forward
			Models._w_bar(b, Vector3(sx * 0.035, 0.075, 0.06), Vector3(sx * 0.008, 0.1, 0.075), 0.011, fur.lightened(0.08), 5, 0.009, MB.FUR)
		b.sph(0.016, 0, 0.105, 0.082, Color(0.93, 0.74, 0.16), MB.COL, Vector3(1.0, 1.0, 1.0), 6, 4)   # a fruit
		b.tube(PackedVector3Array([Vector3(0, 0.03, -0.055), Vector3(0.03, 0.012, -0.13), Vector3(0.09, 0.01, -0.17), Vector3(0.15, 0.022, -0.15)]), 0.012, fur.darkened(0.1), MB.FUR, 5, 0.006)
	else:
		_coat(b, MB.FUR, 3.0, 0.05, 0, 0.115, 0, fur, Vector3(0.85, 0.85, 1.75), 9, 6)                      # body, level
		_coat(b, MB.FUR, 3.0, 0.036, 0, 0.1, 0.01, pale, Vector3(0.75, 0.6, 1.6), 7, 4)
		_macaque_head(b, Vector3(0, 0.165, 0.1), fur, face)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				Models._w_bar(b, Vector3(sx * 0.03, 0.105, sz * 0.058), Vector3(sx * 0.034, 0.0, sz * 0.066 + 0.008), 0.014, fur, 5, 0.01, MB.FUR)
		b.tube(PackedVector3Array([Vector3(0, 0.125, -0.08), Vector3(0, 0.175, -0.14), Vector3(0, 0.16, -0.21), Vector3(0, 0.1, -0.25)]), 0.012, fur.darkened(0.1), MB.FUR, 5, 0.006)

static func _macaque_head(b: MB, head: Vector3, fur: Color, face: Color) -> void:
	b.grain = 3.0
	_coat(b, MB.FUR, 3.0, 0.04, head.x, head.y, head.z, fur, Vector3(1.0, 0.95, 0.95), 9, 6)
	b.sph(0.027, head.x, head.y - 0.006, head.z + 0.022, face, MB.COL, Vector3(0.95, 0.95, 0.8), 8, 5)
	b.sph(0.016, head.x, head.y - 0.016, head.z + 0.04, face.lightened(0.1), MB.COL, Vector3(1.05, 0.8, 0.9), 6, 4)   # muzzle
	_coat(b, MB.FUR, 3.0, 0.016, head.x, head.y + 0.034, head.z - 0.004, fur.darkened(0.3), Vector3(0.7, 0.7, 1.1), 6, 4)      # crest
	for sx: float in [-1.0, 1.0]:
		b.sph(0.0045, head.x + sx * 0.013, head.y + 0.002, head.z + 0.042, Color(0.08, 0.05, 0.04), MB.COL, Vector3.ONE, 4, 3)
		b.sph(0.01, head.x + sx * 0.038, head.y + 0.004, head.z, face.darkened(0.1), MB.COL, Vector3(0.5, 1, 0.8), 5, 3)

## Tupai: small, brown above and orange below with a cream and a black stripe along the side; the tail a bush as long as the body.
static func _squirrel(b: MB) -> void:
	b.grain = 4.0
	var c := Color(0.64, 0.43, 0.22)   # (a warm brown that stands out from the bark)
	_coat(b, MB.FUR, 4.0, 0.03, 0, 0.03, 0, c, Vector3(0.8, 0.75, 1.7), 8, 5)
	_coat(b, MB.FUR, 4.0, 0.022, 0, 0.022, 0.0, Color(0.85, 0.5, 0.22), Vector3(0.78, 0.6, 1.65), 7, 4)
	for sx: float in [-1.0, 1.0]:
		_coat(b, MB.FUR, 4.0, 0.012, sx * 0.02, 0.03, 0.0, Color(0.93, 0.88, 0.72), Vector3(0.3, 0.3, 3.2), 6, 3)
		_coat(b, MB.FUR, 4.0, 0.01, sx * 0.023, 0.022, 0.0, Color(0.12, 0.1, 0.08), Vector3(0.3, 0.3, 3.2), 6, 3)
		b.sph(0.006, sx * 0.012, 0.062, 0.05, c, MB.COL, Vector3(0.6, 1.2, 0.6), 4, 3)   # ears
		b.sph(0.0035, sx * 0.014, 0.048, 0.07, Color(0.05, 0.04, 0.04), MB.COL, Vector3.ONE, 4, 3)
		Models._w_bar(b, Vector3(sx * 0.016, 0.02, 0.035), Vector3(sx * 0.028, 0.0, 0.055), 0.006, c, 4, 0.004, MB.FUR)
		Models._w_bar(b, Vector3(sx * 0.018, 0.02, -0.03), Vector3(sx * 0.03, 0.0, -0.045), 0.007, c, 4, 0.004, MB.FUR)
	_coat(b, MB.FUR, 4.0, 0.02, 0, 0.044, 0.058, c, Vector3(0.85, 0.85, 1.15), 7, 5)
	b.tube(PackedVector3Array([Vector3(0, 0.03, -0.045), Vector3(0, 0.05, -0.09), Vector3(0, 0.09, -0.12), Vector3(0, 0.125, -0.105)]), 0.014, c.lightened(0.12), MB.FUR, 6, 0.034)   # a bushy tail

## Pelanduk, the mousedeer: no bigger than a cat, a round back that is highest over the hind legs, legs like pencils,
## a pointed face, white lines down the throat.
static func _mousedeer(b: MB) -> void:
	b.grain = 3.0
	var c := Color(0.62, 0.4, 0.2)
	_coat(b, MB.FUR, 3.0, 0.055, 0, 0.125, -0.02, c, Vector3(0.8, 0.95, 1.5), 9, 6)
	_coat(b, MB.FUR, 3.0, 0.045, 0, 0.11, 0.035, c, Vector3(0.78, 0.85, 1.2), 8, 5)
	_coat(b, MB.FUR, 3.0, 0.04, 0, 0.095, 0.0, Color(0.95, 0.92, 0.85), Vector3(0.7, 0.6, 1.7), 7, 4)
	var from := b.mark()
	b.tube(PackedVector3Array([Vector3(0, 0.125, 0.07), Vector3(0, 0.16, 0.1), Vector3(0, 0.178, 0.115)]), 0.024, c, MB.FUR, 6, 0.02)
	b.pattern(from, 1.0, false, true)
	_coat(b, MB.FUR, 3.0, 0.026, 0, 0.186, 0.125, c, Vector3(0.85, 0.9, 1.25), 8, 5)
	Models._w_bar(b, Vector3(0, 0.182, 0.14), Vector3(0, 0.172, 0.178), 0.014, c.lightened(0.08), 5, 0.006, MB.FUR)
	b.sph(0.005, 0, 0.172, 0.18, Color(0.1, 0.07, 0.06), MB.COL, Vector3.ONE, 4, 3)
	for sx: float in [-1.0, 1.0]:
		b.sph(0.0055, sx * 0.02, 0.194, 0.138, Color(0.06, 0.04, 0.04), MB.COL, Vector3.ONE, 5, 3)
		_coat(b, MB.FUR, 3.0, 0.012, sx * 0.022, 0.21, 0.112, c.darkened(0.1), Vector3(0.5, 1.25, 0.8), 5, 3)
		Models._w_bar(b, Vector3(sx * 0.012, 0.165, 0.11), Vector3(sx * 0.016, 0.115, 0.075), 0.005, Color(0.96, 0.94, 0.88), 3, -1.0, MB.FUR)
		Models._w_bar(b, Vector3(sx * 0.024, 0.1, 0.055), Vector3(sx * 0.024, 0.0, 0.06), 0.0065, c.darkened(0.2), 4, 0.004, MB.FUR)
		Models._w_bar(b, Vector3(sx * 0.03, 0.11, -0.055), Vector3(sx * 0.028, 0.0, -0.045), 0.0075, c.darkened(0.2), 4, 0.004, MB.FUR)
	_coat(b, MB.FUR, 3.0, 0.01, 0, 0.13, -0.1, Color(0.96, 0.94, 0.88), Vector3(0.8, 1.0, 0.8), 5, 3)

# ---------- the water ----------

## Memerang, the smooth otter: long and low, a thick tail, a broad pale muzzle. Swimming, only the head, the line of
## the back and the tail break the water (y = 0); on land it goes on four short legs.
static func _otter(b: MB, swim: bool) -> void:
	b.grain = 3.0
	var c := Color(0.36, 0.27, 0.2)
	var pale := Color(0.8, 0.72, 0.62)
	var y := 0.0 if swim else 0.05   # (swimming: the back awash, the head well up)
	_coat(b, MB.FUR, 3.0, 0.045, 0, y, 0, c, Vector3(0.8, 0.62, 2.3), 9, 6)
	b.tube(PackedVector3Array([Vector3(0, y, -0.068), Vector3(0, y - 0.005, -0.17), Vector3(0, y - (0.012 if swim else 0.03), -0.25)]), 0.02, c, MB.FUR, 6, 0.004)
	var head := Vector3(0, y + (0.042 if swim else 0.03), 0.1)
	if swim:   # the neck up out of the water, pale underneath
		var from := b.mark()
		Models._w_bar(b, Vector3(0, y + 0.004, 0.06), Vector3(0, head.y - 0.004, 0.092), 0.026, c, 6, 0.024, MB.FUR)
		b.pattern(from, 1.0, false, true)
		_coat(b, MB.FUR, 3.0, 0.02, 0, y + 0.02, 0.092, pale, Vector3(1.0, 1.1, 0.7), 6, 4)
	_coat(b, MB.FUR, 3.0, 0.034, head.x, head.y, head.z, c, Vector3(1.0, 0.82, 1.15), 8, 5)
	_coat(b, MB.FUR, 3.0, 0.02, 0, head.y - 0.008, head.z + 0.024, pale, Vector3(1.15, 0.7, 0.9), 7, 4)
	b.sph(0.006, 0, head.y - 0.002, head.z + 0.041, Color(0.1, 0.07, 0.06), MB.COL, Vector3.ONE, 4, 3)
	if not swim:
		_coat(b, MB.FUR, 3.0, 0.03, 0, 0.04, 0.03, pale, Vector3(0.6, 0.5, 1.6), 6, 4)
	for sx: float in [-1.0, 1.0]:
		b.sph(0.005, sx * 0.019, head.y + 0.012, head.z + 0.025, Color(0.05, 0.04, 0.04), MB.GLAZE, Vector3.ONE, 5, 3)
		for k: float in [-1.0, 1.0]:
			var p := head + Vector3(sx * 0.013, -0.008, 0.036)
			Models._w_bar(b, p, p + Vector3(sx * 0.024, 0.006 * k, -0.004), 0.0012, pale, 3, 0.00035, MB.COL)
		b.sph(0.007, sx * 0.028, head.y + 0.014, head.z - 0.008, c.darkened(0.1), MB.COL, Vector3(0.6, 1, 1), 4, 3)
		if not swim:
			for sz: float in [-1.0, 1.0]:
				var paw := Vector3(sx * 0.034, 0.007, sz * 0.062 + 0.012)
				Models._w_bar(b, Vector3(sx * 0.018, 0.05, sz * 0.052), paw, 0.016, c.darkened(0.1), 5, 0.009, MB.FUR)
				b.sph(0.01, paw.x, paw.y, paw.z + 0.006, c.darkened(0.25), MB.FUR, Vector3(1.12, 0.75, 1.64), 5, 3)

## Biawak, the water monitor: a long flat lizard with a tail longer than its body, splayed legs, a narrow head; dark,
## with rows of pale spots.
static func _monitor(b: MB) -> void:
	b.grain = 3.6
	var c := Color(0.3, 0.3, 0.24)
	var spot := Color(0.78, 0.74, 0.46)
	var from := b.mark()
	b.tube(PackedVector3Array([Vector3(0, 0.03, 0.2), Vector3(0, 0.034, 0.13), Vector3(0, 0.036, 0.04), Vector3(0, 0.034, -0.05), Vector3(0.012, 0.026, -0.16), Vector3(-0.012, 0.018, -0.27), Vector3(0.02, 0.012, -0.38)]), 0.016, c, MB.SCALE, 7, 0.004)
	b.pattern(from, 1.0, false, true)
	_coat(b, MB.SCALE, 3.6, 0.038, 0, 0.036, 0.04, c, Vector3(0.95, 0.55, 2.3), 8, 5)
	_coat(b, MB.SCALE, 3.6, 0.02, 0, 0.034, 0.2, c, Vector3(0.8, 0.6, 1.9), 7, 4)
	Models._w_bar(b, Vector3(0, 0.03, 0.235), Vector3(0, 0.027, 0.275), 0.0025, Color(0.5, 0.2, 0.45), 3, 0.001, MB.COL)   # the tongue
	for k in 6:
		for sx: float in [-1.0, 1.0]:
			b.sph(0.0075, sx * 0.016, 0.055 - 0.003 * absf(k - 2.0), 0.115 - k * 0.033, spot, MB.COL, Vector3(1, 0.35, 0.8), 4, 3)
	for k in 4:
		b.sph(0.007, 0.0, 0.034 - k * 0.003, -0.13 - k * 0.055, spot, MB.COL, Vector3(1.5, 0.5, 0.8), 4, 3)
	for sx: float in [-1.0, 1.0]:
		b.sph(0.004, sx * 0.012, 0.045, 0.21, Color(0.05, 0.04, 0.04), MB.COL, Vector3.ONE, 4, 3)
		Models._w_bar(b, Vector3(sx * 0.025, 0.03, 0.105), Vector3(sx * 0.07, 0.018, 0.13), 0.011, c, 4, 0.008, MB.SCALE)
		Models._w_bar(b, Vector3(sx * 0.07, 0.018, 0.13), Vector3(sx * 0.085, 0.0, 0.155), 0.008, c, 4, 0.006, MB.SCALE)
		Models._w_bar(b, Vector3(sx * 0.028, 0.03, -0.03), Vector3(sx * 0.075, 0.018, -0.05), 0.012, c, 4, 0.008, MB.SCALE)
		Models._w_bar(b, Vector3(sx * 0.075, 0.018, -0.05), Vector3(sx * 0.09, 0.0, -0.03), 0.008, c, 4, 0.006, MB.SCALE)

## Ketam angin, the ghost crab: a square sand-coloured shell, eyes on stalks, one claw larger than the other, legs to both sides.
static func _crab(b: MB) -> void:
	var c := Color(0.88, 0.8, 0.62)
	b.sph(0.032, 0, 0.03, 0, c, MB.COL, Vector3(1.25, 0.55, 1.0), 8, 5)
	b.sph(0.024, 0, 0.026, 0.008, c.lightened(0.12), MB.COL, Vector3(1.2, 0.5, 1.0), 7, 4)
	for sx: float in [-1.0, 1.0]:
		Models._w_bar(b, Vector3(sx * 0.014, 0.04, 0.022), Vector3(sx * 0.016, 0.066, 0.026), 0.003, c.darkened(0.2), 3, -1.0, MB.COL)
		b.sph(0.0055, sx * 0.016, 0.068, 0.026, Color(0.08, 0.06, 0.05), MB.COL, Vector3.ONE, 5, 3)
		var big := 1.35 if sx > 0.0 else 0.85
		Models._w_bar(b, Vector3(sx * 0.03, 0.028, 0.02), Vector3(sx * 0.05, 0.03, 0.05), 0.007 * big, c, 4, 0.006 * big, MB.COL)
		b.sph(0.012 * big, sx * 0.046, 0.032, 0.062, Color(0.96, 0.9, 0.78), MB.COL, Vector3(0.8, 0.7, 1.4), 6, 4)
		for k in 3:
			var z := 0.008 - k * 0.016
			Models._w_bar(b, Vector3(sx * 0.034, 0.03, z), Vector3(sx * 0.064, 0.04, z - 0.006), 0.0045, c.darkened(0.1), 3, 0.003, MB.COL)
			Models._w_bar(b, Vector3(sx * 0.064, 0.04, z - 0.006), Vector3(sx * 0.08, 0.0, z - 0.012), 0.003, c.darkened(0.1), 3, 0.0015, MB.COL)

## Ikan belacak, the mudskipper: a fish that sits on the mud propped on its front fins, both eyes on top of its head;
## with the sail of its back fin up, or down.
static func _mudskipper(b: MB, fin: bool) -> void:
	b.grain = 5.0
	var c := Color(0.5, 0.44, 0.34)
	var from := b.mark()
	b.tube(PackedVector3Array([Vector3(0, 0.034, 0.05), Vector3(0, 0.03, 0.01), Vector3(0, 0.02, -0.05), Vector3(0, 0.012, -0.09)]), 0.018, c, MB.SCALE, 6, 0.004)
	b.pattern(from, 1.0, false, true)
	_coat(b, MB.SCALE, 5.0, 0.02, 0, 0.036, 0.052, c, Vector3(1.0, 0.85, 1.2), 7, 5)
	_coat(b, MB.SCALE, 5.0, 0.014, 0, 0.026, 0.05, Color(0.8, 0.76, 0.66), Vector3(1.0, 0.6, 1.2), 6, 4)
	for sx: float in [-1.0, 1.0]:
		b.sph(0.0085, sx * 0.009, 0.056, 0.058, c.lightened(0.15), MB.COL, Vector3.ONE, 5, 4)
		b.sph(0.004, sx * 0.011, 0.06, 0.063, Color(0.05, 0.04, 0.04), MB.COL, Vector3.ONE, 4, 3)
		b.box(0.03, 0.003, 0.018, sx * 0.024, 0.008, 0.03, c.darkened(0.15), MB.COL, Vector3(0, sx * 0.5, sx * 0.4))
	b.box(0.004, 0.012, 0.03, 0, 0.02, -0.105, c.darkened(0.1))
	if fin:
		b.extrude(PackedVector2Array([Vector2(-0.03, 0.0), Vector2(-0.022, 0.05), Vector2(0.0, 0.06), Vector2(0.03, 0.03), Vector2(0.036, 0.0)]), 0.003, 0, 0.044, -0.01, Color(0.3, 0.5, 0.72), MB.COL, Vector3(0, PI * 0.5, 0))
	else:
		b.box(0.003, 0.008, 0.06, 0, 0.044, -0.012, Color(0.3, 0.45, 0.62))

## One shield of the carapace. Neighbours share the same edge on the dome, with a pale seam
## between their raised centres. Positions in plan are fractions of the half width and length.
static func _scute(b: MB, rim: PackedVector2Array, col: Color) -> void:
	var mid := Vector2.ZERO
	for p in rim:
		mid += p
	mid /= rim.size()
	var start := b.solid.v.size()
	var n := rim.size()
	for i in 2 * n + 1:
		var p := rim[i % n].lerp(mid, 0.0 if i < n else (0.11 if i < 2 * n else 1.0))
		var rise := 0.054 * (1.0 - p.length_squared()) + (0.0 if i < n else 0.004)
		b.solid.v.append(Vector3(0.12 * p.x, 0.032 + rise, 0.154 * p.y))
		b.solid.n.append(Vector3(0.9 * p.x, 1, 0.7 * p.y).normalized())
		b.solid.c.append(Color(0.79, 0.7, 0.41) if i < n else (col if i == 2 * n else col.darkened(0.2)))
		b.solid.uv.append(p * 0.2)
		b.solid.uv2.append(Vector2(MB.LEATHER, 0))
	for i in n:
		var a := start + i
		var d := start + (i + 1) % n
		b._face(b.solid, a, d, a + n)
		b._face(b.solid, a + n, d, d + n)
		b._face(b.solid, a + n, d + n, start + 2 * n)

## Penyu agar, the green turtle: a broad olive shell with a paler rim, four flippers, the front ones long; a blunt head.
static func _turtle(b: MB) -> void:
	b.grain = 1.4
	var shell := Color(0.36, 0.42, 0.26)
	var skin := Color(0.56, 0.58, 0.4)
	_coat(b, MB.LEATHER, 1.4, 0.135, 0, 0.022, 0, Color(0.66, 0.59, 0.37), Vector3(0.93, 0.2, 1.17), 12, 5)
	# Five central shields and four on each side, staggered along the spine.
	var waist := PackedVector2Array([Vector2(0.12, -0.98), Vector2(0.21, -0.64), Vector2(0.25, -0.21),
		Vector2(0.25, 0.21), Vector2(0.21, 0.64), Vector2(0.12, 0.98)])
	var tip := PackedVector2Array([Vector2(0.34, -0.94), Vector2(0.4, -0.43), Vector2(0.42, 0),
		Vector2(0.4, 0.43), Vector2(0.34, 0.94)])
	var across := Vector2(-1, 1)
	for k in 5:
		var a := waist[k]
		var d := waist[k + 1]
		_scute(b, PackedVector2Array([a, tip[k], d, d * across, tip[k] * across, a * across]), shell.darkened(0.1 * (k % 2)))
	for sx: float in [-1.0, 1.0]:
		var side := Vector2(sx, 1)
		for k in 4:
			var rim := PackedVector2Array([tip[k] * side, waist[k + 1] * side, tip[k + 1] * side])
			for j in 3:
				if (k == 0 and j == 2) or (k == 3 and j == 0):
					continue   # the first and last central shields meet the rim
				var a := (k - 1.0 - j * 0.5) * 0.61
				rim.append(Vector2(sx * cos(a), sin(a)))
			_scute(b, rim, shell.lerp(Color(0.56, 0.39, 0.21), 0.22 + 0.24 * (k % 2)))
		# Sweep each paddle back from the shoulder to a tapered tip.
		var first := b.solid.v.size()
		_coat(b, MB.LEATHER, 1.4, 0.05, sx * 0.152, 0.011, 0.09, skin, Vector3(1.79, 0.22, 0.68), 10, 5)
		for i in range(first, b.solid.v.size()):
			var u := (sx * b.solid.v[i].x - 0.063) / 0.179
			b.solid.v[i].z -= 0.073 * u * u
			b.solid.n[i].x += sx * 0.816 * u * b.solid.n[i].z
			b.solid.n[i] = b.solid.n[i].normalized()
			b.solid.c[i] = b.solid.c[i].darkened(0.32 * u)
		_coat(b, MB.LEATHER, 1.4, 0.036, sx * 0.087, 0.008, -0.129, skin, Vector3(0.8, 0.22, 1.1), 6, 4)               # hind flipper
		b.sph(0.006, sx * 0.024, 0.05, 0.205, Color(0.05, 0.04, 0.04), MB.GLAZE, Vector3.ONE, 5, 3)
	b.tube(PackedVector3Array([Vector3(0, 0.03, 0.13), Vector3(0, 0.036, 0.175)]), 0.028, skin, MB.LEATHER, 6, 0.026)
	_coat(b, MB.LEATHER, 1.4, 0.034, 0, 0.04, 0.195, skin.darkened(0.08), Vector3(0.85, 0.75, 1.1), 8, 5)
	b.sph(0.012, 0, 0.022, -0.16, skin, MB.COL, Vector3(0.7, 0.5, 1.5), 4, 3)

## The kingfisher's post: a dead branch stuck in the shallows, leaning a little, with a stub to sit on. y = 0 is the water.
static func _stake(b: MB) -> void:
	var grey := Color(0.5, 0.43, 0.36)
	Models._w_bar(b, Vector3(0.02, -0.3, 0), Vector3(-0.015, 0.44, 0.01), 0.022, grey, 6, 0.013)
	Models._w_bar(b, Vector3(-0.012, 0.36, 0.008), Vector3(0.09, 0.47, 0.03), 0.011, grey.darkened(0.1), 5, 0.006)
	Models._w_bar(b, Vector3(-0.004, 0.2, 0.0), Vector3(-0.07, 0.27, -0.03), 0.009, grey.darkened(0.1), 4, 0.004)

## Where a bird sits on the stake (in the stake's own frame).
const STAKE_TOP := Vector3(-0.015, 0.44, 0.01)

# ---------- on the water, in the dark ----------

## A ring on the water where a fish has risen: a flat square with a soft circle on it; each ring's size and strength
## come with its instance (scale and the colour's alpha).
static func _ring_mesh() -> Mesh:
	if _ring == null:
		_ring = StandardMaterial3D.new()
		_ring.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ring.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_ring.vertex_color_use_as_albedo = true
		_ring.cull_mode = BaseMaterial3D.CULL_DISABLED
		_ring.disable_receive_shadows = true
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 0))   # a dark line and a bright one beside it, as a ripple is: seen on bright water and on dark
		g.add_point(0.5, Color(0.1, 0.25, 0.4, 0.0))
		g.add_point(0.66, Color(0.1, 0.25, 0.4, 0.6))
		g.add_point(0.76, Color(1, 1, 1, 0.35))
		g.add_point(0.87, Color(1, 1, 1, 1.0))
		g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
		var tex := GradientTexture2D.new()
		tex.gradient = g
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		tex.width = 64
		tex.height = 64
		_ring.albedo_texture = tex
	var q := PlaneMesh.new()
	q.size = Vector2.ONE
	q.material = _ring
	return q

## The material of the fireflies that flash together: SmallLife turns its light up and down, for all of them at once.
static func glow() -> StandardMaterial3D:
	if _glow == null:
		_glow = StandardMaterial3D.new()
		_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_glow.billboard_keep_scale = true
		_glow.disable_fog = true
		_glow.vertex_color_use_as_albedo = true
		_glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glow.albedo_color = Color(1.9, 2.1, 0.7)
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.add_point(0.16, Color(1, 1, 1, 0.9))
		g.add_point(0.3, Color(1, 1, 1, 0.22))
		g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
		var tex := GradientTexture2D.new()
		tex.gradient = g
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		tex.width = 32
		tex.height = 32
		_glow.albedo_texture = tex
	return _glow

static func _glow_mesh() -> Mesh:
	var q := QuadMesh.new()
	q.size = Vector2(0.15, 0.15)
	q.material = glow()
	return q
