class_name ModelsArmour
extends RefCounted
## Warriors' armour: the Armourer's Shed (zirah, 2 x 2, front toward +z / +x), and what it makes, as it is worn, held,
## carried and piled up.
##
## Honest to the time. Cuirasses of buffalo hide and horn are attested in the islands in 1521 and pieces of hide over
## chest, back and sides in 1522; most people wore none. So: a brown cuirass of scraped buffalo hide, padded with kapok,
## a few plates of horn on it, laced with rattan, and a round rattan shield. "Dresses plated with armour" were among what
## was found at Melaka in 1511 and nobody says what they looked like: the plated coat is therefore plain, small iron
## plates riveted on dark cloth, with a plain round cap, and comes "from across the sea". No mail, no European helmet.
##
## The hide is that of the kampung's own buffaloes and of the hunt: it is only seen (it is no good of the stores).
##
## The places below are shared with the routines in Life.WORK, with the movements (AnimsArmour) and with what moves at the
## shed (ArmourScene), so that the knife meets the hide and the mallet the cuirass.

const WD := Models.WD
const WM := Models.WM
const WL := Models.WL
const HIDE := Color(0.46, 0.28, 0.15)      # tanned hide, as it is worn
const HIDE2 := Color(0.36, 0.21, 0.11)     # its edges and straps
const RAW := Color(1.0, 0.78, 0.5)        # a hide scraped clean
const RAW2 := Color(0.66, 0.4, 0.2)       # ... and where it is not yet
const HORN := Color(0.2, 0.17, 0.16)       # plates of buffalo horn: nearly black, streaked with honey
const HORN2 := Color(0.72, 0.56, 0.34)
const RATTAN := Color(0.84, 0.69, 0.4)
const KAPOK := Color(0.93, 0.89, 0.78)
const PLATE := Color(0.62, 0.65, 0.7)      # iron plates and cap
const COATCLOTH := Color(0.2, 0.17, 0.24)
const RED := Color(0.62, 0.14, 0.13)       # lacquer of the oval shield
const BAMBOO := Models.BAMBOO

# ---- the shed: places in its plan (x toward the right, z toward the front; the roof stands over the back). The camera
# looks down along x + z, so the three who work here stand apart in x - z: the scraper at the left, the cuirass on its post
# in the middle, the lacer at the right.
const SCRAPE_AT := Vector3(0.38, 0.0, 1.6)    # the scraper ...
const SCRAPE_F := 120.0                       # ... looking this way (degrees, as Life.WORK writes it): the knife's hand and the hide's worked side toward the camera and the light
const HIDE_AT := Vector3(0.045, 0.0, 0.32)    # the frame, as the scraper has it: x to the left hand, z before the feet ...
const HIDE_F := -100.0                        # ... and which way the hide faces there
const POST := Vector3(1.38, 0.0, 1.42)        # the post with the cuirass
const FIT_AT := Vector3(1.15, 0.0, 1.42)      # whoever fits it, looking toward +x (f90)
const POST_D := 0.23                          # from the one to the other
const LACE_AT := Vector3(1.66, 0.0, 0.98)     # the lacer on the mat, looking at the camera (f45)
const STAND_AT := Vector3(1.5, 0.0, 1.72)     # the warrior who is fitted, looking at the camera (f45), arms out ...
const TIE_AT := Vector3(1.655, 0.0, 1.565)    # ... and the armourer at the warrior's left side (f315)
const TIE_D := 0.22                           # between the two
const CUIRASS_Y := 0.2                        # the hem of the cuirass on its post
const PILE := Vector3(1.82, 0.0, 0.5)         # finished sets that wait to be carried (SiteStock.SPOT)

static func build(b: MB, id: String, lvl: int) -> void:
	match id:
		"zirah": _zirah(b, lvl)
		"zirah_cuirass": cuirass(b, 1)
		_: hide_frame(b, 0.42, 0.5, float(id.right(1)) / (ArmourScene.HIDES - 1))   # zirah_hide0 .. 4: raw to clean

# ---------- on the body ----------

## The torso of a figure (Chars._body), from the hips up: the armour is drawn over it.
static func _torso(dy := 0.0) -> Chars.Loft:
	return Chars.Loft.new([[0.135 + dy, 0, 0.09, 0.077], [0.165 + dy, 0.002, 0.092, 0.08], [0.21 + dy, 0.003, 0.084, 0.073], [0.25 + dy, 0.002, 0.088, 0.068], [0.283 + dy, 0, 0.078, 0.058], [0.305 + dy, -0.002, 0.05, 0.044], [0.325 + dy, -0.003, 0.036, 0.035]])

## One small plate lying on the surface `t` about the height y and the angle a: `w` wide, `h` high, its rim turned in.
static func _plate(b: MB, t: Chars.Loft, y: float, a: float, w: float, h: float, col: Color, mat: float, off: float, up := 0.0045) -> void:
	var u := t.uy(y, a)
	var i0 := b.solid.v.size()
	var nn := t.normal(u, a)
	var al := t.pa(u, a).normalized()
	var ri := t.pu(u, a).normalized()
	for ring in 2:
		var k := 1.0 if ring == 0 else 0.74
		for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var d := Vector2(c.x * w * 0.5 * k, c.y * h * 0.5 * k)
			var p := t._off(u, a, d, off + (0.0 if ring == 0 else up))
			var n2 := (nn + (al * c.x + ri * c.y) * (0.55 if ring == 0 else 0.12)).normalized()
			Chars.Loft._vert(b, p, n2, col.darkened(0.14) if ring == 0 else col, Vector2(a * 0.09 + d.x, y + d.y) * 1.6, mat, 0.16)
	for s in 4:
		var q := (s + 1) % 4
		Chars.Loft._tri(b, i0 + s, i0 + q, i0 + 4 + q)
		Chars.Loft._tri(b, i0 + s, i0 + 4 + q, i0 + 4 + s)
	Chars.Loft._tri(b, i0 + 4, i0 + 5, i0 + 6)
	Chars.Loft._tri(b, i0 + 4, i0 + 6, i0 + 7)

## What goes over the jacket: the hide cuirass (step 1) or the plated coat (step 2). `dy` moves it all (a cuirass by itself).
static func wear(b: MB, step: int, dy := 0.0, bright := 0.0, light := false) -> void:   # (bright: for the small icon; light: see cuirass)
	var t := _torso(dy)
	if step == 1:
		_hide(b, t, dy, dy == 0.0, light)
	else:
		_coat(b, t, dy, bright)

static func _hide(b: MB, t: Chars.Loft, dy: float, flaps: bool, light := false) -> void:
	const F := Chars.FRONT
	# the padding shows at the neck and the arms: a pale rim of kapok in cotton
	var hi := func(a: float) -> float: return t.uy(lerpf(0.252, 0.291, pow(absf(sin(a)), 0.7)) + dy, a)
	t.shell(b, 0.0, TAU, t.uy(0.19 + dy), hi, 0.0125, 8 if light else 14, 1 if light else 3, KAPOK.darkened(0.12), MB.COTTON)
	var hi2 := func(a: float) -> float: return t.uy(lerpf(0.246, 0.284, pow(absf(sin(a)), 0.7)) + dy, a)
	t.shell(b, 0.0, TAU, func(a: float) -> float: return t.uy(0.184 - 0.006 * absf(sin(a)) + dy, a), hi2, 0.0185, 10 if light else 16, 2 if light else 3, HIDE, MB.LEATHER, 0.005)
	Chars._belt(b, t, 0.183 + dy, 0.193 + dy, HIDE2, 0.0255, MB.LEATHER, 8 if light else 14)   # the hem, bound
	for back in 2:
		var mid := F + PI * back
		for r in 2:   # two rows of horn, three plates to a row
			for c in 3:
				var tone := HORN.lerp(HORN2, 0.62 if (r + c + back) % 2 == 0 else 0.12)
				_plate(b, t, 0.2125 + 0.034 * r + dy, mid + (c - 1) * (0.42 if r == 0 else 0.4), 0.0315, 0.03, tone, MB.PEEL, 0.019, 0.0055)
		for r in 3:   # rattan drawn through between them
			t.band(b, t.uy(0.1955 + 0.034 * r + dy, mid), mid - 0.72, mid + 0.72, 0.0052, RATTAN, 0.0255 if r else 0.0275, 1.0, MB.ROPE, 4 if light else 8)
	for s: float in [0.0, PI]:   # the lacing down each side, where it is tied on
		for k in 2 if light else 4:
			var y := 0.196 + (0.027 if light else 0.0135) * k + dy
			t.line(b, t.uy(y, s), s, [Vector2(-0.015, -0.005), Vector2(0.0, 0.0015), Vector2(0.015, 0.008)], 0.0052, RATTAN, 0.0215, 1.0, MB.ROPE)
			t.line(b, t.uy(y, s), s, [Vector2(-0.015, 0.008), Vector2(0.0, 0.0015), Vector2(0.015, -0.005)], 0.0052, RATTAN.darkened(0.12), 0.0225, 1.0, MB.ROPE)
	for s: float in [-1.0, 1.0]:   # straps over the shoulders, a pad of hide on each
		if light:
			Chars._limb(b, [Vector3(s * 0.05, 0.272 + dy, 0.074), Vector3(s * 0.06, 0.32 + dy, 0.0), Vector3(s * 0.05, 0.272 + dy, -0.076)], [0.0105, 0.0125, 0.0105], HIDE2, MB.LEATHER, 4)
		else:
			Chars._limb(b, [Vector3(s * 0.05, 0.272 + dy, 0.074), Vector3(s * 0.058, 0.303 + dy, 0.05), Vector3(s * 0.06, 0.318 + dy, 0.0), Vector3(s * 0.058, 0.303 + dy, -0.052), Vector3(s * 0.05, 0.272 + dy, -0.076)], [0.0105, 0.012, 0.0125, 0.012, 0.0105], HIDE2, MB.LEATHER, 6)
		Chars._ball(b, 0.044, s * 0.092, 0.312 + dy, 0.0, HIDE, MB.LEATHER, Vector3(0.95, 0.46, 1.2), 6 if light else 9, 3 if light else 5)
		if light:
			continue
		Chars._ball(b, 0.017, s * 0.096, 0.329 + dy, 0.0, HORN.lerp(HORN2, 0.5), MB.PEEL, Vector3(1.0, 0.5, 1.25), 7, 4)
	if flaps:   # hide over the hips, open in front (the keris) and behind
		var h := Chars.Loft.new([[0.1, 0, 0.124, 0.112], [0.14, 0, 0.115, 0.102], [0.19, 0.002, 0.1, 0.088]])
		for e: Array in [[F + 0.5, F + 1.42], [F - 1.42, F - 0.5], [F + 1.6, F + 2.85], [F - 2.85, F - 1.6]]:
			h.shell(b, e[0], e[1], h.uy(0.112), 1.0, 0.007, 5, 2, HIDE.darkened(0.08), MB.LEATHER, 0.004)
			h.band(b, h.uy(0.121), float(e[0]) + 0.08, float(e[1]) - 0.08, 0.006, RATTAN, 0.0135, 1.0, MB.ROPE, 5)

static func _coat(b: MB, t: Chars.Loft, dy: float, bright: float) -> void:
	var iron := PLATE.lerp(Color.WHITE, bright)
	const F := Chars.FRONT
	var hi := func(a: float) -> float: return t.uy(lerpf(0.256, 0.292, pow(absf(sin(a)), 0.7)) + dy, a)
	t.shell(b, 0.0, TAU, t.uy(0.17 + dy), hi, 0.013, 16, 3, COATCLOTH, MB.COTTON)
	t.shell(b, 0.0, TAU, func(a: float) -> float: return float(hi.call(a)) - 0.035, hi, 0.0165, 16, 1, RED.darkened(0.1), MB.SILK)
	for r in 4:   # rows of small iron plates, each row half a plate on
		var y := 0.1885 + 0.0235 * r + dy
		for c in 14:
			var a := TAU * (c + 0.5 * (r % 2)) / 14.0
			if r == 3 and absf(sin(a)) < 0.62:
				continue   # (the arms)
			_plate(b, t, y, a, 0.0355, 0.0205, iron.darkened(0.07 * ((c * 2 + r) % 3)), MB.IRON, 0.0145, 0.004)
	# the skirt of the coat to the thigh, slit in front and behind, two rows of plates on it
	var h := Chars.Loft.new([[0.072, 0, 0.134, 0.122], [0.11, 0, 0.126, 0.113], [0.15, 0, 0.113, 0.1], [0.186, 0.002, 0.1, 0.087]])
	for e: Array in [[F + 0.2, F + PI - 0.12], [F - PI + 0.12, F - 0.2]]:
		h.shell(b, e[0], e[1], h.uy(0.082), 1.0, 0.005, 9, 3, COATCLOTH, MB.COTTON, 0.004)
		h.band(b, h.uy(0.089), float(e[0]) + 0.03, float(e[1]) - 0.03, 0.013, RED.darkened(0.1), 0.0115, 1.0, MB.SILK, 9)
		for r in 3:
			for c in 6:
				_plate(b, h, 0.1075 + 0.0235 * r, lerpf(e[0], e[1], (c + 0.5 + (0.12 if r % 2 else -0.12)) / 6.0), 0.041, 0.0205, iron.darkened(0.07 * ((c + r) % 3)), MB.IRON, 0.0075, 0.004)
	Chars._belt(b, t, 0.172 + dy, 0.186 + dy, HIDE2, 0.0235, MB.LEATHER, 14)
	Chars._ball(b, 0.017, 0.0, 0.179 + dy, 0.105, Chars.GOLD, MB.GOLD, Vector3(1.2, 0.95, 0.4), 8, 4)
	for s: float in [-1.0, 1.0]:   # the shoulders: cloth with three plates lapping
		Chars._ball(b, 0.045, s * 0.092, 0.31 + dy, 0.0, COATCLOTH, MB.COTTON, Vector3(1.0, 0.5, 1.2), 9, 5)
		for k in 3:
			b.box(0.034, 0.009, 0.082 - 0.008 * k, s * (0.082 + 0.021 * k), 0.329 - 0.0095 * k + dy, 0.0, iron.darkened(0.26 + 0.05 * k), MB.IRON, Vector3(0, 0, -s * (0.2 + 0.32 * k)), 0.1)

## The plain round cap that goes with the coat (on the head's own loft, crown at about 0.32), over a headcloth in the
## warrior's own colour, whose knot hangs behind.
static func cap(h: MB, cloth: Color) -> void:
	var iron := PLATE.darkened(0.2)
	h.lathe(PackedVector2Array([Vector2(0.161, 0.184), Vector2(0.161, 0.215), Vector2(0.146, 0.26), Vector2(0.105, 0.298), Vector2(0.05, 0.317), Vector2(0.003, 0.321)]), 0, 0, -0.006, iron, MB.IRON, 18)
	h.lathe(PackedVector2Array([Vector2(0.162, 0.186), Vector2(0.169, 0.188), Vector2(0.169, 0.205), Vector2(0.162, 0.208)]), 0, 0, -0.006, HIDE2, MB.LEATHER, 18)
	for k in 10:   # rivets round the band
		var a := TAU * k / 10.0
		h.sph(0.0075, cos(a) * 0.169, 0.196, sin(a) * 0.169 - 0.006, Chars.GOLD, MB.GOLD, Vector3.ONE, 5, 3)
	h.sph(0.013, 0, 0.324, -0.006, iron.lightened(0.1), MB.IRON, Vector3(1, 0.7, 1), 7, 4)
	h.lathe(PackedVector2Array([Vector2(0.158, 0.158), Vector2(0.169, 0.162), Vector2(0.1745, 0.174), Vector2(0.17, 0.187), Vector2(0.16, 0.19)]), 0, 0, -0.006, cloth, MB.COTTON, 18)
	h.sph(0.02, 0, 0.17, -0.18, cloth.darkened(0.08), MB.COTTON, Vector3(1.1, 0.9, 0.7), 7, 5)
	for s: float in [-1.0, 1.0]:
		h.tube(PackedVector3Array([Vector3(s * 0.006, 0.166, -0.182), Vector3(s * 0.024, 0.12, -0.192), Vector3(s * 0.034, 0.082, -0.184)]), 0.014, cloth, MB.COTTON, 5, 0.006)

# ---------- by itself: on the post, in the arms, in a pile ----------

## A cuirass by itself, its hem at y = 0, facing +z: the hide outside, the kapok padding inside.
## `light`: fewer corners, the same plates and laces, for the load in the arms and the pile (Cargo), of which many are seen.
static func cuirass(b: MB, step := 1, light := false) -> void:
	var dy := -0.184
	wear(b, step, dy, 0.0, light)
	# the inside, as one looks down into it: padded cotton, dark lower down
	b.sph(0.078, 0.0, 0.075, 0.0, KAPOK.darkened(0.34), MB.COTTON, Vector3(1.0, 0.5, 0.78), 6 if light else 10, 3 if light else 4)

## A form of wood and stuffed sacking on a post, for the cuirass to hang on: the post at the origin, feet on y = 0.
static func post(b: MB, form := true) -> void:
	for a: float in [0.0, PI * 0.5]:
		b.box(0.27, 0.028, 0.04, 0, 0.0 if a == 0.0 else 0.001, 0, WD, MB.WOOD, Vector3(0, a + 0.4, 0))
	b.cyl(0.021, 0.026, 0.37, 0, 0.02, 0, WM, MB.WOOD, 7)
	for k in 4:
		var a := k * PI * 0.5 + 0.4
		Models._w_bar(b, Vector3(cos(a) * 0.1, 0.02, -sin(a) * 0.1), Vector3(cos(a) * 0.018, 0.12, -sin(a) * 0.018), 0.008, WD, 4)
	if form:
		_torso(CUIRASS_Y - 0.184).skin(b, 12, 6, Color(0.7, 0.6, 0.44), MB.SACK)
		b.sph(0.034, 0, CUIRASS_Y + 0.165, 0, WL, MB.WOOD, Vector3(1, 0.9, 1), 8, 5)

## The round shield: split rattan wound ring upon ring and bound, a boss of horn. It faces +z, its grip at the origin.
static func shield(b: MB, r := 0.088, light := false) -> void:   # (light: see cuirass)
	var z := 0.02
	if light:   # its rings are painted on one bowl, ring by ring; the loops for the arm lie against what it leans on
		var on := [1.0, 0.8, 0.6, 0.4, 0.03]
		for k in 4:
			var out := Vector2(r * float(on[k]), 0.031 * (1.0 - pow(float(on[k]), 1.7)))
			var into := Vector2(r * float(on[k + 1]), 0.031 * (1.0 - pow(float(on[k + 1]), 1.7)))
			b.lathe(PackedVector2Array([out, into]), 0, 0, z, RATTAN if k % 2 else RED.lerp(RATTAN, 0.25), MB.ROPE, 9, Vector3(PI * 0.5, 0, 0))
		Models._w_disc(b, Vector3(0, 0, z), Vector3(0, 0, -1), r * 0.97, RATTAN.darkened(0.45), MB.WEAVE, 9)
		b.lathe(PackedVector2Array([Vector2(r * 1.09, -0.004), Vector2(r * 0.96, 0.009)]), 0, 0, z, HIDE2, MB.ROPE, 9, Vector3(PI * 0.5, 0, 0))   # the bound rim
		b.sph(0.02, 0, 0, z + 0.031, HORN.lerp(HORN2, 0.3), MB.PEEL, Vector3(1, 1, 0.6), 5, 3)
		return
	b.lathe(PackedVector2Array([Vector2(r, 0.0), Vector2(r * 0.8, 0.012), Vector2(r * 0.45, 0.024), Vector2(0.002, 0.03)]), 0, 0, z, RATTAN.darkened(0.14), MB.WEAVE, 16, Vector3(PI * 0.5, 0, 0))
	b.lathe(PackedVector2Array([Vector2(r, 0.0), Vector2(r * 0.8, 0.006), Vector2(r * 0.4, 0.016), Vector2(0.002, 0.02)]), 0, 0, z, RATTAN.darkened(0.42), MB.WEAVE, 14, Vector3(PI * 0.5, 0, 0), 0.0)
	_back(b, r * 0.97, z - 0.001)
	for k in 5:
		var q := r * (1.0 - 0.17 * k)
		b.torus(q, 0.0062 if k else 0.0088, 0, 0, z + 0.031 * (1.0 - pow(q / r, 1.7)), HIDE2 if k == 0 else (RATTAN if k % 2 else RED.lerp(RATTAN, 0.25)), MB.ROPE, 18, 4, Vector3(PI * 0.5, 0, 0))
	b.sph(0.02, 0, 0, z + 0.031, HORN.lerp(HORN2, 0.3), MB.PEEL, Vector3(1, 1, 0.6), 9, 5)

## The inner side of a shield: dark wicker and the two loops for the arm.
static func _back(b: MB, r: float, z: float, tall := 1.0) -> void:
	var old := b.base
	b.base = old * Transform3D(Basis.from_scale(Vector3(1, tall, 1)), Vector3.ZERO)
	Models._w_disc(b, Vector3(0, 0, z), Vector3(0, 0, -1), r, RATTAN.darkened(0.45), MB.WEAVE, 16)
	b.base = old
	for s: float in [-1.0, 1.0]:
		b.tube(PackedVector3Array([Vector3(s * 0.022, 0.026, z), Vector3(s * 0.022, 0.012, z - 0.014), Vector3(s * 0.022, -0.012, z - 0.014), Vector3(s * 0.022, -0.026, z)]), 0.0045, HIDE2, MB.LEATHER, 4)

## The oval shield that goes with the coat: lacquered wood, a rim and a boss of iron. It faces +z, its grip at the origin.
static func oval(b: MB) -> void:
	var old := b.base
	var k := 1.62
	var r := 0.084
	b.base = old * Transform3D(Basis.from_scale(Vector3(1, k, 1)), Vector3.ZERO)
	b.lathe(PackedVector2Array([Vector2(r, 0.0), Vector2(r * 0.82, 0.012), Vector2(r * 0.45, 0.022), Vector2(0.002, 0.027)]), 0, 0, 0.02, RED, MB.WOOD, 20, Vector3(PI * 0.5, 0, 0))
	b.torus(r, 0.0075, 0, 0, 0.02, PLATE, MB.IRON, 20, 4, Vector3(PI * 0.5, 0, 0))
	b.torus(r * 0.62, 0.004, 0, 0, 0.0375, Chars.GOLD, MB.GOLD, 18, 3, Vector3(PI * 0.5, 0, 0))
	b.base = old
	_back(b, r * 0.97, 0.019, k)
	b.sph(0.026, 0, 0, 0.046, PLATE.lightened(0.08), MB.IRON, Vector3(1, 1, 0.6), 10, 5)
	for s: float in [-1.0, 1.0]:
		b.sph(0.0095, 0, s * r * k * 0.68, 0.036, Chars.GOLD, MB.GOLD, Vector3.ONE, 6, 4)

## The long lance: half as long again as the watch's spear, a leaf blade, a tuft under it. Gripped at the origin.
static func lance(b: MB) -> void:
	b.tube(PackedVector3Array([Vector3(0, -0.17, 0), Vector3(0, 0.3, 0), Vector3(0, 0.76, 0)]), 0.0092, Color(0.4, 0.24, 0.14), MB.WOOD, 6)
	b.cyl(0.006, 0.012, 0.04, 0, -0.205, 0, PLATE, MB.IRON, 6)
	for k in 3:
		b.torus(0.0105, 0.004, 0, 0.62 + 0.03 * k, 0, RATTAN, MB.ROPE, 7, 3)
	b.lathe(PackedVector2Array([Vector2(0.013, 0.0), Vector2(0.027, 0.018), Vector2(0.024, 0.045), Vector2(0.01, 0.062)]), 0, 0.695, 0, Color(0.93, 0.9, 0.82), MB.HAIR, 8)
	b.cyl(0.008, 0.012, 0.04, 0, 0.75, 0, PLATE.darkened(0.15), MB.IRON, 7)
	Chars.Loft.new([[0.785, 0, 0.0065, 0.007], [0.825, 0, 0.0065, 0.026], [0.88, 0, 0.005, 0.02], [0.96, 0, 0.0009, 0.0009]]).skin(b, 6, 5, PLATE.lightened(0.25), MB.GOLD)

## A buffalo hide laced into a frame of poles that stands on y = 0, the worked side toward +z. `done` 0..1: how much of
## it has been scraped pale (from the top down).
static func hide_frame(b: MB, w: float, h: float, done: float, tone := 0.0) -> void:
	var y0 := 0.05
	var hw := w * 0.5
	for s: float in [-1.0, 1.0]:
		Models._w_bar(b, Vector3(s * hw, 0, 0), Vector3(s * hw, y0 + h + 0.06, 0), 0.0145, WD.lightened(0.04), 6, -1.0, MB.WOOD, true)
	for y: float in [y0, y0 + h]:
		Models._w_bar(b, Vector3(-hw - 0.045, y, 0.004), Vector3(hw + 0.045, y, 0.004), 0.013, WM, 6, -1.0, MB.WOOD, true)
	for s: float in [-1.0, 1.0]:
		for y: float in [y0, y0 + h]:
			b.torus(0.018, 0.005, s * hw, y, 0.002, RATTAN, MB.ROPE, 7, 3, Vector3(PI * 0.5, 0, 0.7))
	# the hide: a broad body, the four legs drawn out to the corners, the neck up
	var o: Array[Vector2] = [Vector2(-0.12, 0.07), Vector2(-0.4, 0.05), Vector2(-0.33, 0.24), Vector2(-0.38, 0.5), Vector2(-0.33, 0.74), Vector2(-0.41, 0.94), Vector2(-0.16, 0.9),
		Vector2(0.0, 0.96), Vector2(0.16, 0.9), Vector2(0.41, 0.94), Vector2(0.33, 0.74), Vector2(0.38, 0.5), Vector2(0.33, 0.24), Vector2(0.4, 0.05), Vector2(0.12, 0.07)]
	o.reverse()   # (counted against the clock, as extrude wants it)
	var pts := PackedVector2Array()
	for p in o:
		pts.append(Vector2(p.x * w, y0 + p.y * h))
	b.extrude(pts, 0.009, 0, 0, 0, RAW2.lightened(tone), MB.LEATHER)
	if done > 0.05:   # the part already clean, a touch before the rest: it ends in a ragged edge
		var cut := 1.0 - done * 0.94
		var clean := PackedVector2Array()
		for p in o:
			var q := Vector2(p.x * 0.93, 0.5 + (p.y - 0.5) * 0.95)
			clean.append(Vector2(q.x * w, y0 + maxf(q.y, cut + 0.02 * sin(q.x * 31.0)) * h))
		b.extrude(clean, 0.0125, 0, 0, 0, RAW.darkened(0.05).lightened(tone), MB.LEATHER)
	for p: Vector2 in [Vector2(-0.4, 0.05), Vector2(-0.38, 0.5), Vector2(-0.41, 0.94), Vector2(0.41, 0.94), Vector2(0.38, 0.5), Vector2(0.4, 0.05)]:   # laced out to the poles
		var at := Vector3(p.x * w, y0 + p.y * h, 0.0)
		b.tube(PackedVector3Array([at - Vector3(signf(p.x) * 0.012, 0, -0.007), Vector3(signf(p.x) * (hw + 0.012), at.y + 0.012, 0.012)]), 0.0038, RATTAN, MB.ROPE, 4)
	for x: float in [-0.13, 0.13]:
		for y: float in [0.92, 0.07]:
			var to := y0 + h + 0.014 if y > 0.5 else y0 - 0.014
			b.tube(PackedVector3Array([Vector3(x * w, y0 + y * h, 0.007), Vector3(x * w * 1.1, to, 0.016)]), 0.0038, RATTAN, MB.ROPE, 4)

## Plates of horn waiting in a flat basket at (x, z), a strip of rattan among them.
static func horn_tray(b: MB, x: float, y: float, z: float, r := 0.085) -> void:
	b.lathe(PackedVector2Array([Vector2(0.004, 0.0), Vector2(r * 0.8, 0.004), Vector2(r, 0.026), Vector2(r * 0.94, 0.027), Vector2(r * 0.7, 0.011)]), x, y, z, RATTAN.darkened(0.12), MB.PANDAN, 12)
	for k in 8:
		var a := k * 2.4
		b.box(0.034, 0.006, 0.03, x + cos(a) * r * 0.5 * (0.4 + 0.2 * (k % 3)), y + 0.012 + 0.005 * (k % 3), z + sin(a) * r * 0.5 * (0.4 + 0.2 * (k % 3)), HORN.lerp(HORN2, 0.15 + 0.5 * (k % 2)), MB.PEEL, Vector3(0.12 * (k % 2), a, 0.1))

## Hides rolled and tied, lying along x at (x, z).
static func rolls(b: MB, x: float, z: float, n: int, ln := 0.3) -> void:
	for k in n:
		var up := 1 if k >= 2 else 0
		var zz := z + ((k % 2) * 0.1 - 0.05 if up == 0 else 0.0)
		var y := 0.046 + up * 0.08
		b.tube(PackedVector3Array([Vector3(x - ln * 0.5, y, zz), Vector3(x + ln * 0.5, y, zz)]), 0.046, HIDE.lerp(RAW, 0.3 * (k % 3)), MB.LEATHER, 9)
		for s: float in [-0.28, 0.28]:
			b.torus(0.048, 0.005, x + s * ln, y, zz, RATTAN, MB.ROPE, 9, 3, Vector3(0, 0, PI * 0.5))

# ---------- the Armourer's Shed ----------

static func _zirah(b: MB, lvl: int) -> void:
	var post_: Color = [WD, Color(0.42, 0.27, 0.16), Color(0.46, 0.22, 0.13)][lvl - 1]
	var trim: Color = [WM, Color(0.9, 0.78, 0.52), Color(0.94, 0.72, 0.32)][lvl - 1]
	# the yard: trodden earth, pale where the scrapings fall
	b.cyl(1.0, 1.04, 0.012, 1.0, 0, 1.02, Color(0.6, 0.48, 0.34), MB.EARTH, 14)
	var fr := _frame_at()
	b.cyl(0.3, 0.33, 0.015, fr.x + 0.06, 0, fr.z - 0.02, Color(0.73, 0.62, 0.45), MB.EARTH, 10)
	# ---- the roof over the back: goods and tools under it, the work before it in the light
	var x0 := 0.2
	var x1 := 1.46
	var z0 := 0.18
	var z1 := 0.8
	var ph := 0.76 + 0.05 * lvl
	if lvl >= 2:   # a floor of planks a hand above the ground
		b.box(x1 - x0 + 0.14, 0.05, z1 - z0 + 0.14, (x0 + x1) * 0.5, 0.0, (z0 + z1) * 0.5, WM, MB.WOOD)
	for k in 3:
		for r in 2:
			var px := x0 + (x1 - x0) * k / 2.0
			var pz := z0 if r == 0 else z1
			b.cyl(0.029, 0.035, ph, px, 0, pz, post_, MB.WOOD, 7)
			b.torus(0.033, 0.006, px, ph - 0.05, pz, RATTAN, MB.ROPE, 7, 3)
			if lvl == 3 and r == 1:
				Models._h_card(b, 0.05, 0.16, px, ph - 0.24, pz + 0.034, trim, MB.CARVE, 1.6)
	for z: float in [z0, z1]:
		Models._w_bar(b, Vector3(x0 - 0.1, ph, z), Vector3(x1 + 0.1, ph, z), 0.027, post_, 6, -1.0, MB.WOOD, true)
	for k in 3:
		var px := x0 + (x1 - x0) * k / 2.0
		Models._w_bar(b, Vector3(px, ph + 0.03, z0 - 0.08), Vector3(px, ph + 0.03, z1 + 0.08), 0.023, post_, 6, -1.0, MB.WOOD, true)
	var cx := (x0 + x1) * 0.5
	var cz := (z0 + z1) * 0.5
	var ro := {"vent": lvl >= 2, "fin": lvl == 3, "fret": lvl >= 2, "trim": trim, "screen": trim, "thick": 0.05, "gable": Color(0.55, 0.42, 0.27), "inset": 0.1}
	Models._h_roof(b, x1 - x0 + 0.34, 0.38 + 0.04 * lvl, z1 - z0 + 0.32, cx, ph + 0.05, cz, Models._th(1), false, 0.09, ro)
	b.box(x1 - x0, 0.48, 0.03, cx, 0.0, z0 + 0.02, Color(0.8, 0.66, 0.42), MB.WEAVE)
	# ---- under the roof: rolled hides, a bench with horn and rattan
	var fl := 0.05 if lvl >= 2 else 0.0
	var old := Models._h_in(b, 0, fl, 0)
	rolls(b, 0.46, 0.42, 2 + lvl)
	b.box(0.5, 0.03, 0.2, 1.1, 0.16, 0.44, WL, MB.WOOD)
	for sx: float in [-1.0, 1.0]:
		b.box(0.03, 0.16, 0.16, 1.1 + sx * 0.2, 0.0, 0.44, WD, MB.WOOD)
	horn_tray(b, 0.97, 0.19, 0.44)
	b.lathe(PackedVector2Array([Vector2(0.04, 0.0), Vector2(0.062, 0.03), Vector2(0.056, 0.075), Vector2(0.06, 0.08)]), 1.25, 0.19, 0.44, RATTAN.darkened(0.2), MB.WEAVE, 10)   # kapok for the padding, in its basket
	b.sph(0.056, 1.25, 0.262, 0.44, KAPOK, MB.FUR, Vector3(1, 0.62, 1), 9, 5, 0.25, 3)
	b.base = old
	ModelsWood.rattan(b, cx - 0.32, ph - 0.04, z1 + 0.04, 0.07)
	Models._w_lantern(b, x0 + 0.1, ph - 0.04, z1 + 0.02, 0.04 + 0.006 * lvl, Color(1.0, 0.68, 0.3))
	# ---- shields drying: hung in a row from the front beam, and at the higher levels on a rail of their own
	for k in 1 + lvl:
		var x := cx - 0.08 + 0.215 * k - 0.03 * lvl
		var o2 := Models._h_in(b, x, ph - 0.145, z1 + 0.02)
		shield(b, 0.092)
		b.base = o2
		Models._w_bar(b, Vector3(x, ph - 0.05, z1 + 0.03), Vector3(x, ph, z1 + 0.03), 0.004, RATTAN, 4, -1.0, MB.ROPE)
	# ---- the hide that is being scraped is in ArmourScene (it grows pale under the knife); others dry at the plot's left edge and corner
	for k in mini(lvl, 2):
		var o3 := Models._h_in(b, [0.22, 0.12][k], 0, [1.88, 1.0][k], deg_to_rad([24.0, 18.0][k]))
		b.base = b.base * Transform3D(Basis(Vector3.RIGHT, -0.16), Vector3.ZERO)
		hide_frame(b, 0.3 + 0.06 * k, 0.34 + 0.16 * k, 1.0, 0.06 * k)
		b.base = o3
	# ---- the post the cuirass is shaped on, a block with the tools beside it
	old = Models._h_in(b, POST.x, 0, POST.z)
	post(b)
	b.base = old
	b.cyl(0.062, 0.068, 0.11, 1.2, 0, 1.68, WM, MB.WOOD, 9)   # (at the fitter's side: a block, an awl and a knife stuck in it)
	Models._w_disc(b, Vector3(1.2, 0.112, 1.68), Vector3.UP, 0.056, WL.lightened(0.15), MB.WOOD, 9)
	Models._w_bar(b, Vector3(1.18, 0.11, 1.67), Vector3(1.165, 0.17, 1.665), 0.0075, HORN2, 5)
	Models._w_bar(b, Vector3(1.22, 0.11, 1.69), Vector3(1.235, 0.165, 1.69), 0.0065, HIDE2, 5)
	# ---- the lacer's mat, plates to the left hand, a coil of split rattan to the right
	old = Models._h_in(b, LACE_AT.x, 0, LACE_AT.z, deg_to_rad(45.0))
	b.box(0.4, 0.014, 0.36, 0, 0.006, 0.05, Color(0.84, 0.72, 0.46), MB.PANDAN, Vector3.ZERO, 0.08)
	horn_tray(b, 0.17, 0.02, 0.12, 0.066)
	for k in 2:
		b.torus(0.045 - 0.006 * k, 0.006, -0.17, 0.027 + 0.011 * k, 0.1, RATTAN.lightened(0.06 * k), MB.ROPE, 11, 3)
	b.base = old
	if lvl >= 2:   # finished spears of the watch in a rack by the right post, a second post with a cuirass on it
		var o4 := Models._h_in(b, 1.72, 0, 0.28)
		for s: float in [-1.0, 1.0]:
			Models._w_bar(b, Vector3(s * 0.16, 0, 0), Vector3(s * 0.16, 0.42, 0), 0.014, WD, 5)
		for y: float in [0.16, 0.38]:
			Models._w_bar(b, Vector3(-0.2, y, 0.012), Vector3(0.2, y, 0.012), 0.012, WM, 5)
		for k in 2 + lvl:
			var x := -0.12 + 0.06 * k
			Models._w_bar(b, Vector3(x, 0.0, 0.06), Vector3(x + 0.01, 0.66, -0.005), 0.0075, WL.darkened(0.1), 5)
			b.cyl(0.001, 0.013, 0.085, x + 0.0115, 0.66, -0.006, PLATE.lightened(0.1), MB.IRON, 5)
		b.base = o4
	if lvl == 3:
		var o5 := Models._h_in(b, 0.86, fl, 0.62, 0.5)   # a set kept for show under the front beam
		post(b)
		b.base = b.base * Transform3D(Basis.IDENTITY, Vector3(0, CUIRASS_Y, 0))
		cuirass(b, 1)
		b.base = o5
		Models._h_roof(b, 0.62, 0.16, 0.42, cx, ph + 0.49, cz, Models._th(1).lightened(0.05), false, 0.05, {"trim": trim, "vent": false, "fin": true, "thick": 0.035})
	for k in 3:
		Models._w_blades(b, [0.06, 1.94, 1.92][k], 0, [1.35, 1.2, 0.16][k], 4, 0.12, k + 510)

## Where the frame with the hide stands in the plan (HIDE_AT is told as the scraper sees it).
static func _frame_at() -> Vector3:
	return of(SCRAPE_AT, SCRAPE_F, HIDE_AT)

## A point as somebody at `at` looking along `f` (degrees) has it (x to the left hand, z before the feet), in the plan.
static func of(at: Vector3, f: float, p: Vector3) -> Vector3:
	return at + Basis(Vector3.UP, deg_to_rad(f)) * p
