class_name CourtFigs
extends RefCounted
## The Sultan and his retinue as figures, and the things of state they carry (Court). Each is ONE welded figure like
## every other (Chars._meshes makes the face, arms and legs; this file the dress and the headcloth), in the way the
## outfit sets are built (Outfits).
##
## The dress follows what was written down of Melaka between 1433 and about 1518, as the outfit sets do
## (docs/VILLAGERS.md): an unsewn wrap and a close jacket for everybody, a tied headcloth for a Malay man, and rank
## shown in the cloth, not the cut. So the ruler wears a coat of gold-worked silk to the thigh over a silk wrap, a
## sash with the keris in it, and a tall headcloth folded to two points. He alone is in YELLOW: it was the ruler's
## colour and the game keeps it from everybody else. No songkok, no crown, no uniform: all of those came later.
## His people wear no yellow: two heralds in dark red and green with a spear of state and the betel box, and the
## bearer of the state umbrella in plain white.

const YELLOW := Color(0.97, 0.76, 0.1)       # the ruler's cloth
const YELLOW_DEEP := Color(0.86, 0.6, 0.06)
const RUBY := Color(0.8, 0.1, 0.16)

## The costumes themselves are two lines of Chars.COSTUMES ("court": which of the builders below). bentara: 0 the
## herald with the spear, 1 the herald with the betel box, 2 the bearer of the umbrella.
static func is_court(kind: String) -> bool:
	return Chars.COSTUMES.has(kind) and (Chars.COSTUMES[kind] as Dictionary).has("court")

static func _coat() -> Chars.Loft:
	return Chars.Loft.new([[0.116, 0, 0.109, 0.098], [0.13, 0, 0.106, 0.095], [0.15, 0.001, 0.099, 0.087], [0.178, 0.002, 0.093, 0.081], [0.21, 0.003, 0.085, 0.074], [0.25, 0.002, 0.088, 0.068], [0.283, 0, 0.078, 0.058], [0.305, -0.002, 0.05, 0.044], [0.325, -0.003, 0.036, 0.035]])

static func _torso() -> Chars.Loft:
	return Chars.Loft.new([[0.135, 0, 0.09, 0.077], [0.165, 0.002, 0.092, 0.08], [0.21, 0.003, 0.084, 0.073], [0.25, 0.002, 0.088, 0.068], [0.283, 0, 0.078, 0.058], [0.305, -0.002, 0.05, 0.044], [0.325, -0.003, 0.036, 0.035]])

## The two ends of a sash, hanging at the left hip.
static func _sash_ends(b: MB, col: Color, tip: Color, mat: float, long: float) -> void:
	var x := -0.064
	Chars._tail(b, Anim.B.SOFT_F, [Vector3(x, 0.19, 0.064), Vector3(x - 0.016, 0.19 - long * 0.55, 0.09), Vector3(x - 0.012, 0.19 - long, 0.094)], [0.009, 0.018, 0.012], [col, col, tip], mat, 5)
	Chars._tail(b, Anim.B.SOFT_F, [Vector3(x, 0.19, 0.064), Vector3(x + 0.006, 0.19 - long * 0.45, 0.098), Vector3(x + 0.012, 0.19 - long * 0.8, 0.106)], [0.009, 0.016, 0.01], [col.darkened(0.1), col.darkened(0.1), tip], mat, 5)

static func body(b: MB, cs: Dictionary, variant: int, top: Color, bot: Color, cloth: Color, _skin: Color) -> void:
	if cs["court"] == "sultan":
		_sultan(b, top, bot, cloth)
	elif cs["court"] == "kerabat":   # one of the ruler's family: the same cut in other colours
		_sultan(b, top, bot, cloth, top.lerp(Chars.GOLD, 0.35))
	else:
		_bentara(b, variant % 3, top, bot, cloth)

## The ruler: a silk wrap to the calf with a gold hem and its head panel, the yellow coat to the thigh worked with
## gold thread, a chain of gold on the breast, the broad sash with its buckle and the keris in it.
static func _sultan(b: MB, top: Color, bot: Color, cloth: Color, trim := YELLOW_DEEP) -> void:
	var gold := Chars.GOLD
	var sl := Chars._skirt(b, bot, MB.SONGKET, 0.046, 0.097)
	Chars._belt(b, sl, 0.05, 0.062, gold, 0.004, MB.GOLD)
	Chars._belt(b, sl, 0.068, 0.072, gold.lightened(0.2), 0.004, MB.GOLD)
	sl.line(b, sl.uy(0.094, Chars.FRONT), Chars.FRONT + 0.34, [Vector2(0.0, -0.02), Vector2(0.0, 0.0), Vector2(0.0, 0.022)], 0.04, bot.lerp(gold, 0.6), 0.005, 1.0, MB.SONGKET)
	var cl := _coat()
	cl.us = 2.0
	cl.skin(b, 13, 7, top, MB.SONGKET)
	Chars._belt(b, cl, 0.117, 0.129, gold, 0.004, MB.GOLD)
	cl.shell(b, 0.0, TAU, cl.uy(0.297), cl.uy(0.313), 0.007, 12, 1, gold, MB.GOLD)
	Chars._placket(b, cl, 0.13, 0.3, trim, 0.016, gold.lightened(0.35), 3)
	# the chain of office: three rows of gold on the breast, a red stone in the middle
	for k in 3:
		Chars._beads(b, cl, 0.288 - k * 0.004, 0.028 + k * 0.016, [gold, gold.lightened(0.25)], 9 + k * 2, 0.0068, 0.0065, MB.GOLD)
	var bp := cl.at(cl.uy(0.236, Chars.FRONT), Chars.FRONT)
	Chars._ball(b, 0.0125, 0, bp.y, bp.z + 0.008, gold, MB.GOLD, Vector3(1, 1.2, 0.5), 7, 4)
	Chars._ball(b, 0.007, 0, bp.y, bp.z + 0.014, RUBY, MB.GLAZE, Vector3(1, 1.2, 0.6), 6, 4)
	# the sash, its gold ends at the hip, the buckle and the keris
	Chars._belt(b, cl, 0.166, 0.2, cloth, 0.012, MB.SONGKET)
	Chars._belt(b, cl, 0.166, 0.171, gold, 0.014, MB.GOLD)
	Chars._belt(b, cl, 0.195, 0.2, gold, 0.014, MB.GOLD)
	_sash_ends(b, cloth, gold, MB.SONGKET, 0.082)
	Chars._ball(b, 0.024, 0, 0.184, 0.097, gold, MB.GOLD, Vector3(1.35, 0.95, 0.35), 8, 4)
	Chars._ball(b, 0.009, 0, 0.184, 0.105, RUBY, MB.GLAZE, Vector3(1.2, 1, 0.5), 6, 4)
	Chars._sheathed_keris(b, true)

## His people: a dark striped wrap, the short close jacket and a sash. The bearer of the umbrella is in plain white.
static func _bentara(b: MB, v: int, top: Color, bot: Color, cloth: Color) -> void:
	var t := _torso()
	var plain := v == 2
	var sl := Chars._skirt(b, bot, Chars._bm, 0.046, 0.096)
	Chars._belt(b, sl, 0.05, 0.058, bot.lightened(0.45), 0.004, Chars._bm)
	if not plain:
		for k in 9:   # fine stripes
			var a := Chars.FRONT + (k - 4) * 0.3
			sl.line(b, sl.uy(0.1, a), a, [Vector2(0, -0.042), Vector2(0, 0), Vector2(0, 0.042)], 0.0042, bot.lerp(cloth, 0.7) if k % 2 == 0 else bot.lightened(0.45), 0.0036, 0.5)
	sl.line(b, sl.uy(0.095, Chars.FRONT), Chars.FRONT + 0.3, [Vector2(0.012, -0.05), Vector2(0.004, -0.015), Vector2(0, 0.02), Vector2(0, 0.045)], 0.006, bot.darkened(0.25), 0.0042, 0.8)
	t.skin(b, 12, 6, top, Chars._tm)
	t.shell(b, 0.0, TAU, 0.0, t.uy(0.176), 0.012, 12, 1, top, Chars._tm, 0.006)
	var trim := top.lightened(0.42) if not plain else top.darkened(0.18)
	Chars._belt(b, t, 0.134, 0.143, trim, 0.0195, MB.COTTON)
	t.shell(b, 0.0, TAU, t.uy(0.297), t.uy(0.312), 0.007, 12, 1, trim, MB.COTTON)
	Chars._placket(b, t, 0.196, 0.3, trim, 0.012, top.darkened(0.4) if plain else Chars.BRASS, 2)
	Chars._belt(b, t, 0.15, 0.178, cloth, 0.0135, MB.CLOTH)
	_sash_ends(b, cloth, cloth.darkened(0.25), MB.COTTON, 0.078)

static func head(h: MB, hl: Chars.Loft, cs: Dictionary, variant: int, _top: Color, cloth: Color, skin: Color) -> void:
	Chars._ears(h, skin)
	Chars._hair(h, hl, 0.172, 0.045, Chars._hc, 0.012, true)
	if cs["court"] == "sultan" or variant % 3 == 0:   # a moustache; the ruler a small beard at the chin as well
		var um := hl.uy(0.058, Chars.FRONT)
		for s: float in [-1.0, 1.0]:
			hl.line(h, um, Chars.FRONT, [Vector2(s * 0.002, 0.0145), Vector2(s * 0.018, 0.0135), Vector2(s * 0.036, 0.002)], 0.0125, Chars._hc, 0.006, 0.35, MB.HAIR)
		if cs["court"] == "sultan":
			Chars._limb(h, [Vector3(0, 0.042, 0.112), Vector3(0, 0.025, 0.116), Vector3(0, 0.004, 0.115)], [0.012, 0.014, 0.002], Chars._hc, MB.HAIR, 5)
	if cs["court"] == "sultan":
		# the tall headcloth of the ruler: yellow silk wound round the brow and folded up to two points, the higher
		# over the left brow, edged with gold; the knot behind, a jewel at the front
		var gold := Chars.GOLD
		var tc := YELLOW
		var brim := func(a: float) -> float: return hl.uy(0.166 + 0.014 * Chars._facing(a) + 0.008 * sin(a), a)
		hl.shell(h, 0.0, TAU, brim, 1.0, 0.019, 14, 3, YELLOW_DEEP, MB.SILK, 0.004)
		hl.shell(h, 0.0, TAU, brim, func(a: float) -> float: return float(brim.call(a)) + 0.082, 0.03, 14, 1, tc, MB.SONGKET, 0.002)
		hl.shell(h, 0.0, TAU, brim, func(a: float) -> float: return float(brim.call(a)) + 0.024, 0.036, 14, 1, gold, MB.GOLD)
		Chars._fold(h, Vector3(0.05, 0.198, 0.06), Vector3(-0.24, 0.35, -0.36), 0.112, 0.272, -0.05, tc, MB.SONGKET, gold)
		Chars._fold(h, Vector3(-0.052, 0.198, 0.088), Vector3(-0.3, -0.25, 0.16), 0.094, 0.2, -0.034, tc.lightened(0.1), MB.SONGKET, gold)
		Chars._fold(h, Vector3(0.02, 0.202, 0.01), Vector3(-0.3, 0.2, -0.3), 0.094, 0.21, -0.03, YELLOW_DEEP, MB.SONGKET, gold)
		Chars._tail(h, Anim.B.SOFT_H, [Vector3(0.0, 0.18, -0.15), Vector3(0.03, 0.13, -0.185), Vector3(0.04, 0.07, -0.18)], [0.012, 0.025, 0.007], tc, MB.COTTON, 5)
		Chars._tail(h, Anim.B.SOFT_H, [Vector3(0.0, 0.18, -0.15), Vector3(-0.03, 0.14, -0.18), Vector3(-0.046, 0.094, -0.175)], [0.012, 0.021, 0.006], YELLOW_DEEP, MB.SILK, 5)
		var bp := hl.at(hl.uy(0.192, Chars.FRONT), Chars.FRONT)
		Chars._ball(h, 0.022, 0, bp.y, bp.z + 0.033, gold, MB.GOLD, Vector3(1, 1.25, 0.5), 8, 4)
		Chars._ball(h, 0.012, 0, bp.y, bp.z + 0.043, RUBY, MB.GLAZE, Vector3(1, 1.25, 0.6), 6, 4)
		return
	if variant % 3 == 2:
		# the bearer: a square of plain cotton rolled round the brow and tied behind
		var rim := func(a: float) -> float: return hl.uy(lerpf(0.13, 0.176, smoothstep(0.2, 0.8, Chars._facing(a))), a)
		hl.shell(h, 0.0, TAU, rim, 1.0, 0.0165, 20, 5, cloth, Chars._cm, 0.003)
		h.torus(0.146, 0.0235, 0, 0.181, -0.006, cloth.darkened(0.07), Chars._cm, 14, 5, Vector3(0.16, 0, 0.0))
		Chars._ball(h, 0.03, 0.05, 0.146, -0.156, cloth.darkened(0.04), Chars._cm, Vector3.ONE, 6, 4)
		Chars._tail(h, Anim.B.SOFT_H, [Vector3(0.05, 0.144, -0.16), Vector3(0.09, 0.1, -0.182), Vector3(0.096, 0.056, -0.176)], [0.011, 0.023, 0.005], cloth, Chars._cm, 5)
		return
	# a herald: a dyed headcloth wound flat and folded up to one point over the left brow
	var edge := cloth.lerp(Chars.JASMINE, 0.6)
	var brim2 := func(a: float) -> float: return hl.uy(0.166 + 0.012 * Chars._facing(a), a)
	hl.shell(h, 0.0, TAU, brim2, 1.0, 0.019, 16, 4, cloth.darkened(0.14), Chars._cm, 0.003)
	hl.shell(h, 0.0, TAU, brim2, func(a: float) -> float: return float(brim2.call(a)) + 0.068, 0.0275, 16, 1, cloth, MB.CLOTH, 0.002)
	hl.shell(h, 0.0, TAU, brim2, func(a: float) -> float: return float(brim2.call(a)) + 0.013, 0.031, 16, 1, edge, MB.COTTON)
	Chars._fold(h, Vector3(-0.05, 0.195, 0.086), Vector3(-0.3, -0.25, 0.14), 0.098, 0.168, -0.036, cloth, MB.CLOTH, edge)
	Chars._ball(h, 0.026, 0.03, 0.18, -0.152, cloth, Chars._cm, Vector3.ONE, 6, 4)
	Chars._tail(h, Anim.B.SOFT_H, [Vector3(0.03, 0.18, -0.154), Vector3(0.062, 0.132, -0.182), Vector3(0.066, 0.082, -0.176)], [0.012, 0.023, 0.006], cloth, Chars._cm, 5)
	Chars._tail(h, Anim.B.SOFT_H, [Vector3(0.03, 0.18, -0.154), Vector3(0.012, 0.14, -0.184), Vector3(0.0, 0.106, -0.18)], [0.012, 0.019, 0.005], edge.darkened(0.1), MB.COTTON, 5)

# ---------- the things of state ----------

const UMBRELLA_UP := 0.86      # from the grip to the middle of the canopy, along the staff
const UMBRELLA_R := 0.27       # how wide the canopy is

static func _pts(l: Array) -> PackedVector3Array:
	return PackedVector3Array(l)

## The state umbrella (payung ubur-ubur): a long red staff, a wide yellow canopy with a hanging border of gold and
## tassels, a gold finial. The grip is at the origin, the staff along +y.
## (up: how long the staff is above the grip; lined: what the inside and the tassels are made of.)
static func umbrella(cloth := YELLOW, deep := YELLOW_DEEP, r := UMBRELLA_R, up := UMBRELLA_UP, lined := MB.COL) -> ArrayMesh:
	var b := MB.new()
	var gold := Chars.GOLD
	b.tube(_pts([Vector3(0, -0.2, 0), Vector3(0, up + 0.1, 0)]), 0.0095, Color(0.62, 0.16, 0.12), MB.GLAZE, 6)
	for y: float in [-0.19, 0.06, 0.3, 0.56]:
		b.torus(0.0105, 0.004, 0, y, 0, gold, MB.GOLD, 7, 3)
	var y0 := up
	# Shallow flutes between the sewn panels. Keep the rim on the same spokes as the scallops below.
	var panels := 12
	var start := b.solid.v.size()
	b.lathe(PackedVector2Array([Vector2(r, 0.0), Vector2(r * 0.93, 0.034), Vector2(r * 0.6, 0.094), Vector2(r * 0.2, 0.13), Vector2(0.004, 0.14)]), 0, y0, 0, cloth, MB.SONGKET, panels * 2, Vector3.ZERO, 0.25, false)
	for i in range(start, b.solid.v.size()):
		if (i - start) % (panels * 2 + 1) % 2 == 1:
			var h := b.solid.v[i].y - y0
			b.solid.v[i].y += 0.012 * sin(PI * h / 0.14)
		else:
			b.solid.c[i] = b.solid.c[i].darkened(0.12)
	b.lathe(PackedVector2Array([Vector2(0.004, 0.126), Vector2(r * 0.2, 0.116), Vector2(r * 0.6, 0.08), Vector2(r * 0.93, 0.022), Vector2(r, 0.0)]), 0, y0, 0, deep.darkened(0.12), lined, panels * 2, Vector3.ZERO, 0.25, false)
	b.torus(r + 0.002, 0.006, 0, y0 + 0.002, 0, gold, MB.GOLD, panels * 2, 4)
	# Two-sided hanging cloth with a gold hem. A tassel hangs from the low point of each scallop.
	for k in panels:
		var a := TAU * (k + 0.5) / panels
		var radial := Vector3(cos(a), 0, sin(a))
		var tip := radial * (r + 0.003) + Vector3.UP * (y0 - 0.064)
		for j in range(-2, 2):
			var u := a + j * PI / (panels * 2)
			var v := a + (j + 1) * PI / (panels * 2)
			var l := Vector3(cos(u) * (r + 0.003), y0, sin(u) * (r + 0.003))
			var h := Vector3(cos(v) * (r + 0.003), y0, sin(v) * (r + 0.003))
			var lo := l - Vector3.UP * (0.057 - 0.006 * j * j)
			var hi := h - Vector3.UP * (0.057 - 0.006 * (j + 1) * (j + 1))
			Models._w_poly(b, _pts([l, h, hi, lo]), deep, MB.SONGKET, radial)
			Models._w_poly(b, _pts([l, h, hi, lo]), deep.darkened(0.23), lined, -radial)
			Models._w_poly(b, _pts([lo, hi, hi - Vector3.UP * 0.008, lo - Vector3.UP * 0.008]), gold, MB.GOLD, radial)
		b.sph(0.009, tip.x, tip.y, tip.z, gold, MB.GOLD, Vector3.ONE, 5, 3)
		start = b.solid.v.size()
		b.lathe(PackedVector2Array([Vector2(0.001, -0.048), Vector2(0.011, -0.046), Vector2(0.006, -0.018), Vector2(0.003, 0)]), tip.x, tip.y, tip.z, RUBY if k % 2 else gold, lined, 5)
		for i in range(start, b.solid.v.size()):
			b.solid.c[i].a = 1.0 - 0.22 * smoothstep(0.007, 0.048, tip.y - b.solid.v[i].y)
	for k in panels:   # the ribs, seen from below
		var a := TAU * k / panels
		b.tube(_pts([Vector3(0, y0 + 0.118, 0), Vector3(cos(a) * r * 0.6, y0 + 0.08, sin(a) * r * 0.6), Vector3(cos(a) * r * 0.97, y0 + 0.004, sin(a) * r * 0.97)]), 0.0035, Color(0.52, 0.36, 0.21), MB.COL, 3)
	b.lathe(PackedVector2Array([Vector2(0.022, 0.136), Vector2(0.026, 0.15), Vector2(0.012, 0.166), Vector2(0.018, 0.186), Vector2(0.003, 0.226)]), 0, y0, 0, gold, MB.GOLD, 8)
	return b.build()

## The spear of state (tombak berambu): a long shaft bound with gold, a tuft of red hair under the blade.
static func spear() -> ArrayMesh:
	var b := MB.new()
	var gold := Chars.GOLD
	b.tube(_pts([Vector3(0, -0.2, 0), Vector3(0, 0.62, 0)]), 0.0088, Chars.TIMBER.darkened(0.25), MB.WOOD, 6)
	for y: float in [-0.19, 0.1, 0.38]:
		b.torus(0.0098, 0.004, 0, y, 0, gold, MB.GOLD, 7, 3)
	Chars._limb(b, [Vector3(0, 0.515, 0), Vector3(0, 0.555, 0), Vector3(0, 0.6, 0)], [0.03, 0.026, 0.011], Color(0.8, 0.14, 0.12), MB.HAIR, 8)
	b.torus(0.012, 0.0055, 0, 0.606, 0, gold, MB.GOLD, 7, 4)
	Chars.Loft.new([[0.606, 0, 0.007, 0.007], [0.64, 0, 0.007, 0.024], [0.69, 0, 0.005, 0.018], [0.752, 0, 0.0009, 0.0009]]).skin(b, 4, 4, Chars.STEEL.lightened(0.1), MB.GOLD)
	return b.build()

## A few gold coins in the open hand.
static func coins() -> ArrayMesh:
	var b := MB.new()
	for k in 3:
		b.cyl(0.0125, 0.0125, 0.0045, -0.008 + k * 0.009, -0.004 + k * 0.0048, 0.012 + (k % 2) * 0.01, Chars.GOLD if k != 1 else Chars.GOLD.lightened(0.2), MB.GOLD, 8, Vector3(0.2 * k, 0, 0.12 * (k - 1)))
	return b.build()

## The seat of state (peterana): a low carved dais with a mat, a broad cushion with a bolster at either hand, and a
## carved gilt back behind him. (The cushion is dark, so that a ruler in yellow is seen to SIT on it; the back is low
## enough for the umbrella's staff to pass over: see AnimsCourt.GRIP and TILT.)
static func seat() -> ArrayMesh:
	var b := MB.new()
	var wood := Color(0.46, 0.25, 0.13)
	var gold := Chars.GOLD
	b.box(0.92, 0.07, 0.8, 0, 0, 0, wood, MB.WOOD)
	b.box(0.96, 0.022, 0.84, 0, 0.07, 0, wood.lightened(0.12), MB.WOOD)
	b.box(0.93, 0.03, 0.02, 0, 0.022, 0.4, gold, MB.CARVE)
	for s: float in [-1.0, 1.0]:
		b.box(0.02, 0.03, 0.78, s * 0.46, 0.022, 0, gold, MB.CARVE)
		for z: float in [-0.36, 0.36]:
			b.box(0.07, 0.012, 0.07, s * 0.43, -0.004, z, wood.darkened(0.2), MB.WOOD)
	b.box(0.84, 0.008, 0.72, 0, 0.092, 0, Color(0.76, 0.14, 0.14), MB.PANDAN)
	var velvet := Color(0.08, 0.3, 0.27)
	b.box(0.54, 0.045, 0.5, 0, 0.1, -0.02, velvet, MB.CLOTH)
	b.box(0.56, 0.012, 0.52, 0, 0.098, -0.02, gold, MB.GOLD)
	for s: float in [-1.0, 1.0]:
		b.cyl(0.042, 0.042, 0.3, s * 0.236, 0.186, 0.13, velvet.lightened(0.08), MB.CLOTH, 10, Vector3(-PI * 0.5, 0, 0))   # the bolsters
		for z: float in [0.132, -0.158]:
			b.cyl(0.044, 0.044, 0.014, s * 0.236, 0.186, z, gold, MB.GOLD, 10, Vector3(-PI * 0.5, 0, 0))
		# Bound ends and a gathered rosette facing the audience.
		for z: float in [0.096, -0.134]:
			b.torus(0.042, 0.003, s * 0.236, 0.186, z, gold, MB.GOLD, 10, 3, Vector3(PI * 0.5, 0, 0))
		b.sph(0.033, s * 0.236, 0.186, 0.133, velvet, MB.CLOTH, Vector3(1, 1, 0.32), 10, 5)
		b.sph(0.011, s * 0.236, 0.186, 0.143, gold, MB.GOLD, Vector3.ONE, 6, 4)
	# the back: a carved board that rises to a point, gold round a red field
	var back := PackedVector2Array([Vector2(-0.23, 0), Vector2(0.23, 0), Vector2(0.27, 0.16), Vector2(0.17, 0.235), Vector2(0, 0.3), Vector2(-0.17, 0.235), Vector2(-0.27, 0.16)])
	var field := PackedVector2Array()
	for q in back:
		field.append(Vector2(q.x * 0.84, 0.02 + q.y * 0.84))
	b.extrude(back, 0.026, 0, 0.09, -0.25, gold, MB.GOLD)
	b.extrude(field, 0.034, 0, 0.09, -0.25, Color(0.6, 0.09, 0.12), MB.CARVE)
	b.sph(0.022, 0, 0.4, -0.25, gold, MB.GOLD, Vector3(0.8, 1.4, 0.8), 6, 5)
	return b.build()

## The Sultan's blessing on a place of work: a slim post by the door with a long yellow pennant and a knot of red.
static func pennant() -> ArrayMesh:
	var b := MB.new()
	b.cyl(0.011, 0.014, 0.92, 0, 0, 0, Color(0.5, 0.3, 0.16), MB.WOOD, 6)
	b.sph(0.02, 0, 0.94, 0, Chars.GOLD, MB.GOLD, Vector3(0.8, 1.5, 0.8), 6, 5)
	var first := b.solid.v.size()
	for s: float in [-1.0, 1.0]:
		b.extrude(PackedVector2Array([Vector2(0.008, 0.9), Vector2(0.2, 0.87), Vector2(0.36, 0.8), Vector2(0.21, 0.775), Vector2(0.008, 0.72)]), 0.003, 0, 0, s * 0.002, YELLOW, MB.CLOTH)
	# Pin the hoist and the knot to the staff. Only the loose ends catch the wind.
	for i in range(first, b.solid.v.size()):
		b.solid.c[i].a = 1.0 - 0.68 * smoothstep(0.01, 0.36, b.solid.v[i].x)
	first = b.solid.v.size()
	b.tube(_pts([Vector3(0.006, 0.71, 0), Vector3(0.03, 0.66, 0.004), Vector3(0.022, 0.6, 0)]), 0.008, Color(0.76, 0.14, 0.14), MB.CLOTH, 4, 0.004)
	for i in range(first, b.solid.v.size()):
		b.solid.c[i].a = 1.0 - 0.27 * smoothstep(0.0, 0.11, 0.71 - b.solid.v[i].y)
	return b.build()
