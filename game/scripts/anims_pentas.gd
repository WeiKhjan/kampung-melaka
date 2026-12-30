class_name AnimsPentas
extends RefCounted
## Short original duets for the small stage. Each score is eight counts.
## The player on the left initiates the exchange. The other answers, then
## they meet on the last phrase. Both sample one clock, even at low LOD.
const J := Anim.J
const L := Anim.L
const R := Anim.R
const ROOT := Anim.ROOT
const GOLD := Color(1.0, 0.72, 0.23)
const RUBY := Color(0.85, 0.065, 0.075)
const PAPER_CENTER := Vector3(0, -0.114, 0)
const WICK_BASE := Vector3(0, 0.042, 0.058)

static func install() -> void:
	Anim.register_item("joget_silk", _silk, "l")
	Anim.register_item("paper_light", _lantern, "prop")
	Anim.register_item("silk_tassel", _tassel, "prop2")
	Anim.register_item("clay_diya", _lamp, "prop")
	Anim.register_item("diya_wick", _wick, "prop2")
	Anim.register("pentas_raya", {"fn": _joget, "len": 6.4, "face": "happy", "items": {"l": "joget_silk"}})
	Anim.register("pentas_cny", {"fn": _lights, "len": 8.0, "face": "happy", "items": {"prop": "paper_light", "prop2": "silk_tassel"}})
	Anim.register("pentas_deepavali", {"fn": _diya, "len": 9.6, "face": "happy", "items": {"prop": "clay_diya", "prop2": "diya_wick"}})
	Anim.register("pentas_kaamatan", {"fn": _wings, "len": 8.8, "face": "happy"})
	Anim.register("pentas_gawai", {"fn": _ngajat, "len": 7.2, "face": "happy"})

# A corner caught between the fingers, opening into pleats and a double gold hem.
static func _silk() -> ArrayMesh:
	var b := MB.new()
	for j in 4:
		for i in 6:
			var pts := PackedVector3Array()
			for corner: Vector2i in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.ONE, Vector2i.DOWN]:
				var k := i + corner.x
				var h: float = [0.0, 0.56, 0.81, 0.88, 1.0][j + corner.y]
				var edge := (k - 3.0) / 3.0
				pts.append(Vector3(edge * (0.01 + h * 0.063), -h * (0.146 - absf(edge) * 0.037), h * (0.015 * (k % 2) - 0.008) + 0.017 * sin(h * TAU)))
			var n := (pts[2] - pts[0]).cross(pts[1] - pts[0]).normalized()
			var trim := j == 2 or i == 0 or i == 5
			for face: Vector3 in [n, -n]:
				Models._w_poly(b, pts, GOLD if trim else RUBY, MB.GOLD if trim else MB.SONGKET, face)
	return b.build()

# The lower tassel swings independently of the paper ribs.
static func _lantern() -> ArrayMesh:
	var b := MB.new()
	b.tube(PackedVector3Array([Vector3(-0.024, -0.056, 0), Vector3(0, 0.012, 0), Vector3(0.024, -0.056, 0)]), 0.0038, GOLD, MB.GOLD)
	# Amber light through the paper, fading to lacquer red at the caps.
	var first := b.solid.v.size()
	b.sph(0.077, 0, PAPER_CENTER.y, 0, RUBY, MB.GLOW, Vector3(1, 0.82, 1), 16, 8)
	for i in range(first, b.solid.v.size()):
		var d := absf(b.solid.v[i].y - PAPER_CENTER.y)
		b.solid.c[i] = Color("e92c12").lerp(Color("8d0714"), smoothstep(0.0, 0.062, d))
	for i in 8:
		var d := Vector3(cos(i * PI / 4), 0, sin(i * PI / 4))
		var rib := PackedVector3Array()
		for j in 9:
			var a := (j - 4) * 0.3
			rib.append(PAPER_CENTER + d * (0.077 * cos(a)) + Vector3.UP * (0.063 * sin(a)))
		b.tube(rib, 0.0025, GOLD, MB.GOLD, 4)
	for y: float in [-0.18, -0.061]:
		b.cyl(0.035, 0.035, 0.013, 0, y, 0, GOLD, MB.GOLD, 12)
	b.sph(0.011, 0, -0.186, 0, GOLD, MB.GOLD)
	return b.build()

static func _tassel() -> ArrayMesh:
	var b := MB.new()
	b.cyl(0.007, 0.015, 0.042, 0, -0.049, 0, RUBY, MB.CLOTH)
	b.cyl(0.009, 0.01, 0.008, 0, -0.017, 0, GOLD, MB.GOLD)
	return b.build()

static func _lamp() -> ArrayMesh:
	var b := MB.new()
	b.lathe(PackedVector2Array([Vector2(0.03, 0), Vector2(0.057, 0.019), Vector2(0.063, 0.036), Vector2(0.054, 0.036), Vector2(0.036, 0.02)]), 0, 0, 0, Color(0.72, 0.24, 0.09), MB.CLAY, 14)
	b.torus(0.061, 0.004, 0, 0.036, 0, GOLD, MB.GOLD)
	b.cyl(0.055, 0.05, 0.005, 0, 0.024, 0, Color(0.94, 0.49, 0.07), MB.GLAZE, 14)
	for i in 12:
		var a := i * TAU / 12
		b.sph(0.006, sin(a) * 0.056, 0.021, cos(a) * 0.056, GOLD, MB.GOLD, Vector3.ONE, 5, 3)
	b.tube(PackedVector3Array([Vector3(0, 0.027, 0.025), Vector3(0, 0.045, 0.058)]), 0.006, Color(0.37, 0.16, 0.05), MB.CLAY)
	return b.build()

static func _wick() -> ArrayMesh:
	var b := MB.new()
	b.lathe(PackedVector2Array([Vector2(0.009, 0), Vector2(0.019, 0.015), Vector2(0.013, 0.036), Vector2(0, 0.065)]), 0, 0, 0, Color(1, 0.56, 0.08), MB.FIRE, 9)
	b.sph(0.011, 0, 0.018, 0.011, Color(1, 0.95, 0.55), MB.FIRE, Vector3(1, 1.6, 1), 7, 4)
	return b.build()

# The partner answers the nod, then catches the lead's eye at the handover.
static func _greeting(p: PackedVector3Array, r: Anim.Rig, c: float) -> void:
	var lag := r.cue.x * 0.48
	var meet := Anim.hill(c, 0.03 + lag, 0.51 + lag, 1.45, 2.25)
	var nod := Anim.hill(c - lag, 0.52, 0.77, 0.82, 1.15)
	var glance := Anim.hill(c - lag * 0.55, 3.13, 3.62, 3.87, 4.39)
	var bow := c - 0.09 * r.cue.x
	var finish := Anim.hill(bow, 6.61, 7.13, 7.31, 7.87)
	p[J.CHEST].x += nod * 0.07 + finish * 0.12
	p[J.HEAD] += Vector3(nod * 0.14 + finish * 0.15 - glance * 0.065, meet * 0.62 + glance * 0.36, -meet * 0.08 + glance * 0.09)
	p[J.FACE].x = maxf(Anim.hill(c - lag, 0.67, 0.76, 0.83, 0.98), Anim.hill(bow, 7.0, 7.12, 7.31, 7.47))
	p[J.FACE].z += 0.35 * meet + 0.42 * glance
	p[J.EXPR].y = 1.0
	if r.cue.x > 0.5:
		Anim.mirror(p)

# Shift the weight to the planted foot before the other one comes up.
static func _step(p: PackedVector3Array, x: float, height: float, tap: float, dip: float) -> void:
	p[J.HIPS] = Vector3(0.023 * x, -dip, 0)
	for side in 2:
		var lift := smoothstep(0.22, 0.97, -x if side == L else x)
		Anim.foot(p, side, Vector3(0, height * lift, tap * lift), (0.17 if tap < 0.02 else -0.23) * lift, 0.15, 0.1)

# Joget. Two heel taps, a reply, then a shared flourish. The hem trails the wrist.
static func _joget(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var c := r.ph * 8.0
	var a := c * PI * 2.0
	var turn := c - 1.38 * r.cue.x
	var wave := Anim.hill(turn, 1.2, 1.92, 2.45, 3.1) + Anim.hill(c, 4.6, 5.15, 6.1, 6.85)
	var step := sin(a * 0.5) * Anim.hill(c, 0.7, 1.4, 6.1, 6.98)
	_step(p, step, 0.022, 0.052, 0.012 - 0.007 * absf(step))
	p[J.HIPR] = Vector3(0, step * 0.14, step * 0.055)
	p[J.CHEST] = Vector3(0.01, -step * 0.24, -step * 0.14)
	p[J.HEAD] = Vector3(-wave * 0.05, wave * 0.21, step * 0.14)
	var flick := sin(a - 0.6) * wave
	Anim.hand(p, L, Vector3(0.164 + 0.066 * wave, 0.246 + 0.117 * wave + flick * 0.047, 0.105 - wave * 0.045), Anim.CHEST, 0.28)
	Anim.hand(p, R, Vector3(-0.13 + 0.092 * wave, 0.19 + 0.069 * wave, 0.059 + 0.05 * wave), Anim.CHEST, 0.48)
	p[J.HND_L] = Vector3(flick * 0.52, 0, wave * 0.5)
	p[J.ITEM_L] = Vector3(-0.12 + flick * 0.28, -0.22 * cos(a) * wave, 0.18 + wave * (0.51 + 0.84 * sin(a - 1.32)))
	_greeting(p, r, c)

# Paper lanterns. One rises, the other answers. Both swing out on the last lift.
static func _lights(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var c := r.ph * 8.0
	var a := c * PI
	var turn := c - r.cue.x * 1.35
	var lift := Anim.hill(turn, 1.15, 2.02, 2.26, 3.15) + Anim.hill(c, 4.55, 5.42, 6.0, 6.92)
	var arc := Anim.hill(c, 0.8, 1.9, 6.05, 7.0)
	var swing := sin(a - 0.85) * arc
	var x := sin(a) * arc
	_step(p, x, 0.016, 0.03, 0.009)
	p[J.CHEST] = Vector3(-lift * 0.04, 0.08 * swing, -x * 0.11)
	p[J.HEAD] = Vector3(0.12 - lift * 0.22, 0.22 * arc, x * 0.09)
	var grip := Vector3(0.174 + 0.024 * arc + x * 0.024, 0.295 + lift * 0.116, 0.106 - lift * 0.054)
	Anim.hand(p, L, grip, ROOT, 0.23)
	Anim.hand(p, R, Vector3(-0.09 - 0.119 * lift, 0.214 + 0.069 * lift, 0.084), Anim.CHEST, 0.27)
	p[J.PROP_P] = grip
	p[J.PROP_R] = Vector3(-0.12, 0, 0.07 - 0.32 * swing)
	p[J.PROP2_P] = grip + Basis.from_euler(p[J.PROP_R]) * Vector3(0, -0.186, 0)
	p[J.PROP2_R].z = 0.07 - 0.62 * sin(a - 1.41) * arc
	_greeting(p, r, c)

# Deepavali. Keep the two palms under the rim and the oil level through the bow.
# Only the wick's flame tilts and stretches as the lamp changes direction.
static func _diya(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var c := r.ph * 8.0
	var a := c * PI * 0.5
	var turn := c - r.cue.x * 0.84
	var offer := Anim.hill(turn, 1.2, 2.36, 2.7, 3.62) + Anim.hill(c, 4.7, 5.75, 6.29, 7.1)
	var arc := sin(a) * Anim.hill(c, 0.9, 2.0, 6.0, 7.1)
	_step(p, arc * 0.8, 0.009, 0.017, 0.011 + 0.006 * cos(a))
	p[J.CHEST] = Vector3(0.036 * offer, -0.08 * arc, 0.04 * arc)
	p[J.HEAD] = Vector3(0.06 + 0.12 * offer, -0.22 * arc, 0.07 * arc)
	var tray := Vector3(-0.032 * arc, 0.192 + 0.048 * offer - 0.006 * cos(a), 0.125 + 0.029 * offer)
	for side in 2:
		Anim.hand(p, side, tray + Vector3(0.047 if side == L else -0.047, 0, 0), ROOT, 0.32)
	Anim.palm(p, Anim.BOTH, Vector3(-0.16, 0, 0))
	p[J.PROP_P] = tray
	p[J.PROP2_P] = tray + WICK_BASE
	p[J.PROP2_R].z = -arc * 0.17 + 0.09 * sin(13 * a)
	p[J.PROP2_S].y = 1.0 + 0.13 * sin(9 * a) + 0.06 * sin(17 * a)
	_greeting(p, r, c)

# Sumazau. Small gliding steps under a long wing beat. Shoulders move
# first, then elbows and finally wrists. Slower, smaller waves at the crest.
static func _wings(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var c := r.ph * 8.0
	var a := c * PI
	var wave := a - r.cue.x * 0.74
	var open := Anim.hill(c - r.cue.x * 0.45, 1.0, 2.62, 5.84, 6.93)
	var float_up := Anim.hill(c, 2.7, 3.85, 4.55, 5.75)
	var sway := sin(a * 0.5) * open
	var x := sin(a * 1.5) * (0.6 + 0.38 * open)
	_step(p, x, 0.011, 0.008, 0.009 + 0.004 * cos(3 * a))
	p[J.HIPR] = Vector3(0, 0.09 * sway, 0.04 * x)
	p[J.CHEST] = Vector3(-0.065 * float_up, -0.27 * sway, -0.13 * sway)
	p[J.HEAD] = Vector3(-0.06 * float_up, 0.33 * sway, 0.1 * sway)
	for side in 2:
		var s := 1.0 if side == L else -1.0
		var beat := sin(wave - s * 0.45) * (1.0 - float_up * 0.6)
		var y := 0.174 + open * (0.123 + 0.062 * float_up + 0.057 * beat)
		Anim.hand(p, side, Vector3(s * (0.126 + open * 0.139), y, 0.071 - 0.048 * open), Anim.CHEST, 0.13)
		Anim.palm(p, side, Vector3(0.16 * beat, 0, s * open * (0.8 * sin(wave - 1.32 - s * 0.45) - 0.12)))
	_greeting(p, r, c)

# Ngajat. A grounded preparation and a quick spring, answered with a
# measured turn of the wrists. Both settle on the same downbeat.
static func _ngajat(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var c := r.ph * 8.0
	var a := c * PI
	var turn := c - r.cue.x * 1.56
	var lead := Anim.hill(turn, 0.96, 1.67, 2.32, 2.99) + Anim.hill(c, 4.65, 5.26, 6.12, 6.85)
	var x := sin(a) * Anim.hill(c, 0.6, 1.34, 6.28, 7.08)
	# Both springs use the same ballistic arc. Let the knees take the
	# landing first, then the shoulders and wrists follow through.
	var beat := c - (1.8 if c < 4.0 else 5.52)
	var coil := Anim.hill(beat, -0.55, -0.17, -0.14, 0.0) if not r.female else 0.0
	var flight := clampf(beat / 0.52, 0.0, 1.0) if not r.female else 0.0
	var leap := 4.0 * flight * (1.0 - flight)
	var land := Anim.hill(beat, 0.52, 0.63, 0.66, 0.98) if not r.female else 0.0
	var settle := Anim.hill(beat, 0.58, 0.74, 0.76, 1.09)
	_step(p, x, 0.024 if r.female else 0.046, 0.033, 0.017 + 0.024 * coil - 0.079 * leap + 0.019 * land)
	p[J.FOOT_L].y += leap * 0.094
	p[J.FOOT_R].y += leap * 0.063
	p[J.HIPR] = Vector3(0, 0.13 * x, 0.045 * x)
	p[J.CHEST] = Vector3(coil * 0.22 - leap * 0.13 + settle * 0.09, -0.18 * x, -0.13 * x)
	p[J.HEAD] = Vector3(-leap * 0.09 + land * 0.07, 0.24 * lead, 0.09 * x)
	for side in 2:
		var s := 1.0 if side == L else -1.0
		var roll := a - s * PI * 0.5
		var y := 0.248 + 0.053 * lead + 0.086 * s * sin(a * 0.5) + 0.046 * leap
		Anim.hand(p, side, Vector3(s * (0.166 + 0.063 * lead), y, 0.084 - 0.04 * lead), Anim.CHEST, 0.32)
		Anim.palm(p, side, Vector3(0.72 * cos(roll), 0.39 * sin(roll), s * (0.45 + 0.55 * sin(roll) - settle * 0.29)))
	_greeting(p, r, c)
