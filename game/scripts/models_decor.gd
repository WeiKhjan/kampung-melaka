class_name ModelsDecor
extends RefCounted
## The decoration catalogue: small pieces that are placed purely for beauty. Fences and paths that join up, flower beds,
## fruit trees, ponds, lamps of the five communities, seats, poles, stalls and monuments; all of it in period dress.
##
## A piece is drawn by ModelsDecor.build(b, id, lvl, variant), which is what Models.mesh(id, lvl, variant) forwards to.
## Its origin is the corner of the footprint (x 0..w, z 0..d) and its front looks toward +z.
##
## CONNECTING PIECES ("joins": true). Which neighbours a tile joins is a 4-bit mask, one bit per side of the tile:
##     1 = north (-z, tile j-1)    2 = east (+x, tile i+1)    4 = south (+z, tile j+1)    8 = west (-x, tile i-1)
## Ask for the mesh with the mask packed above the variant: Models.mesh("pagar", 1, ModelsDecor.pack(variant, mask)).
## Every combination is its own cached mesh. Joining tiles must not be turned: leave their rotation at 0.
##   pagar, gate   count neighbours that are "pagar" or "gate"
##   laluan        counts neighbours that are "laluan", "jalan" or "gate"
## A piece with no neighbour, or only one, is a straight run through the whole tile (along x when it stands alone).

const N := 1
const E := 2
const S := 4
const W := 8

## w, d footprint in tiles; variants; group (tab section); tris of the heaviest standalone variant (no neighbours).
## Optional: joins (see above), flat (no shadow needed, people may walk on it), pass (people walk through it), glow (radius of the night light pool).
const CATALOGUE := {
	"pagar": {"w": 1, "d": 1, "variants": 4, "group": "border", "tris": 1130, "joins": true},
	"gate": {"w": 1, "d": 1, "variants": 4, "group": "border", "tris": 1850, "joins": true, "pass": true, "glow": 0.9},
	"laluan": {"w": 1, "d": 1, "variants": 4, "group": "border", "tris": 252, "joins": true, "flat": true, "pass": true},
	"bunga": {"w": 1, "d": 1, "variants": 6, "group": "garden", "tris": 3248},
	"pokok": {"w": 1, "d": 1, "variants": 7, "group": "garden", "tris": 3218},
	"pokok_hujan": {"w": 2, "d": 2, "variants": 1, "group": "garden", "tris": 5290, "glow": 1.4},
	"kolam": {"w": 1, "d": 1, "variants": 3, "group": "garden", "tris": 2042},
	"kolam_teratai": {"w": 2, "d": 2, "variants": 1, "group": "garden", "tris": 5864, "glow": 1.0},
	"kebun_mini": {"w": 1, "d": 1, "variants": 4, "group": "garden", "tris": 2221},
	"pasu": {"w": 1, "d": 1, "variants": 4, "group": "garden", "tris": 2493},
	"lampu": {"w": 1, "d": 1, "variants": 5, "group": "street", "tris": 1976, "glow": 1.7},
	"bangku": {"w": 1, "d": 1, "variants": 4, "group": "street", "tris": 2551},
	"tiang_panji": {"w": 1, "d": 1, "variants": 5, "group": "street", "tris": 1162},
	"sangkar_merbok": {"w": 1, "d": 1, "variants": 2, "group": "street", "tris": 2081},
	"wau": {"w": 1, "d": 1, "variants": 3, "group": "street", "tris": 1043},
	"papan_tanda": {"w": 1, "d": 1, "variants": 1, "group": "street", "tris": 1305, "glow": 0.9},
	"gerai": {"w": 1, "d": 1, "variants": 2, "group": "street", "tris": 4444, "glow": 1.0},
	"kereta_lembu": {"w": 2, "d": 1, "variants": 1, "group": "street", "tris": 3794},
	"perahu": {"w": 2, "d": 1, "variants": 1, "group": "street", "tris": 2257},
	"congkak": {"w": 1, "d": 1, "variants": 1, "group": "street", "tris": 1282},
	"unggun": {"w": 1, "d": 1, "variants": 1, "group": "street", "tris": 1712, "glow": 1.8},
	"rumah_merpati": {"w": 1, "d": 1, "variants": 1, "group": "street", "tris": 1932},
	"tugu_kancil": {"w": 1, "d": 1, "variants": 1, "group": "monument", "tris": 2409},
	"tugu_keris": {"w": 1, "d": 1, "variants": 1, "group": "monument", "tris": 1596},
	"tugu_timah": {"w": 1, "d": 1, "variants": 1, "group": "monument", "tris": 2362},
	"tugu_enggang": {"w": 1, "d": 1, "variants": 1, "group": "monument", "tris": 2209},
	"singa_batu": {"w": 1, "d": 1, "variants": 2, "group": "monument", "tris": 4427},
	"kolam_rangoli": {"w": 1, "d": 1, "variants": 3, "group": "monument", "tris": 826, "flat": true, "pass": true},
	"gong_besar": {"w": 1, "d": 1, "variants": 1, "group": "monument", "tris": 2142},
	"pintu_gerbang": {"w": 1, "d": 1, "variants": 4, "group": "monument", "tris": 2598, "pass": true, "glow": 1.3},
	"tiang_matahari": {"w": 1, "d": 1, "variants": 1, "group": "monument", "tris": 2719},
	"taman_batu": {"w": 2, "d": 2, "variants": 1, "group": "monument", "tris": 4267, "glow": 1.0},
	"pentas_kecil": {"w": 2, "d": 2, "variants": 1, "group": "monument", "tris": 3911, "glow": 1.8},
	# a shrine, a drum, an altar or a memorial of each community (ModelsShrine)
	"datuk_kong": {"w": 1, "d": 1, "variants": 1, "group": "monument", "tris": 3413, "glow": 1.0},
	"beduk": {"w": 1, "d": 1, "variants": 1, "group": "monument", "tris": 2110},
	"kuil_kecil": {"w": 1, "d": 1, "variants": 1, "group": "monument", "tris": 2429, "glow": 1.0},
	"sininggazanak": {"w": 1, "d": 1, "variants": 1, "group": "monument", "tris": 2073},
	"pandong": {"w": 1, "d": 1, "variants": 1, "group": "monument", "tris": 2769},
	# the trophies of the short runs (Cabaran): look 0 for a bronze medal, 1 for silver, 2 for gold (ModelsTrophyA, ModelsTrophyB)
	"rumah_api": {"w": 2, "d": 2, "variants": 3, "group": "trophy", "tris": 4458, "glow": 2.2},
	"taman_rafflesia": {"w": 2, "d": 2, "variants": 3, "group": "trophy", "tris": 4854, "glow": 0.8},
	"tugu_helang": {"w": 2, "d": 2, "variants": 3, "group": "trophy", "tris": 4477, "glow": 0.6},
	"tugu_harimau": {"w": 2, "d": 2, "variants": 3, "group": "trophy", "tris": 5134, "glow": 0.8},
	"tempayan_naga": {"w": 2, "d": 2, "variants": 3, "group": "trophy", "tris": 4683, "glow": 1.0},
	"astaka_juara": {"w": 2, "d": 2, "variants": 3, "group": "trophy", "tris": 4569, "glow": 1.4},
}

const WD := Models.WD
const WM := Models.WM
const WL := Models.WL
const BAMBOO := Models.BAMBOO
const STONEC := Models.STONEC
const GOLD := Models.ROYAL
const RED := Models.RED
const LIME := Models.LIME
const LAMP := Models.LAMPC
const SOIL := Color(0.3, 0.2, 0.13)
const BRICKC := Color(0.72, 0.38, 0.27)
const GRANITE := Color(0.62, 0.6, 0.56)
const WATER := Color(0.16, 0.46, 0.52)
const THATCHC := Color(0.7, 0.57, 0.35)

static func pack(variant: int, mask: int) -> int:
	return (variant & 15) | (mask << 4)

static func build(b: MB, id: String, _lvl := 1, variant := 0) -> void:
	var v := variant & 15
	var mask := variant >> 4
	match id:
		"pagar": pagar(b, v % 4, mask)
		"gate": gate(b, v % 4, mask)
		"laluan": laluan(b, v % 4, mask)
		"rumah_api", "tugu_helang", "astaka_juara": Callable(ModelsTrophyA, id).call(b, v % 3)
		"taman_rafflesia", "tugu_harimau", "tempayan_naga": Callable(ModelsTrophyB, id).call(b, v % 3)
		"datuk_kong", "beduk", "kuil_kecil", "sininggazanak", "pandong": Later.of("models_shrine").build(b, id)
		_: Callable(ModelsDecor, id).call(b, v % int(CATALOGUE[id]["variants"]))
	b.reset()

# ---------- small shared pieces ----------

## Local frame at (x, y, z), turned by ry and scaled by s; returns the old base so that it can be put back.
static func _in(b: MB, x: float, y: float, z: float, ry := 0.0, s := 1.0) -> Transform3D:
	var old := b.base
	b.base = old * Transform3D(Basis(Vector3.UP, ry).scaled(Vector3(s, s, s)), Vector3(x, y, z))
	return old

static func _rng(k: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = k * 7919 + 17
	return r

static func _pal(hue: float, sat := 0.66, light := 1.0) -> Array:
	return [Props._tone(Color.from_hsv(hue + 0.04, sat + 0.05, 0.22 * light)), Props._tone(Color.from_hsv(hue, sat, 0.48 * light)), Props._tone(Color.from_hsv(hue - 0.035, sat - 0.05, 0.7 * light))]

static func _pts(a: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in range(0, a.size(), 2):
		out.append(Vector2(a[k], a[k + 1]))
	return out

static func _bar(b: MB, p0: Vector3, p1: Vector3, r: float, col: Color, seg := 4, mat := MB.WOOD, r1 := -1.0) -> void:
	b.tube(PackedVector3Array([p0, p1]), r, col, mat, seg, r1, 0.25, false)

## Open flower facing n, colour c1 with c0 at its heart. (wide, cup: how its plain form is cut, Bodies)
static func _bloom(b: MB, p: Vector3, n: Vector3, r: float, c0: Color, c1: Color, petals := 5, wide := 0.44, cup := 0.25) -> void:
	var top := Bodies.enter(b)
	if top:
		Props.bloom(b.bodies, p, n, r, c0, c1, petals, wide, cup)
	Green.blossom(b, p, n, r, c1, c0, petals)
	if top:
		Bodies.leave(b)

## Hibiscus (bunga raya): five broad red petals, dark heart, long golden stamen.
static func _raya(b: MB, p: Vector3, n: Vector3, r: float, col := Color(0.86, 0.06, 0.07)) -> void:
	Props._flower(b, p, n, r, col, Color(1.0, 0.75, 0.12))

## Raised bed: edging of the given material round dark soil heaped in the middle. y of the soil is about h + 0.03.
static func _bed(b: MB, w: float, d: float, h: float, col: Color, mat: float, rim := 0.07) -> void:
	Models._h_loft(b, w, d, w - 0.03, d - 0.03, h, 0.5, 0, 0.5, col, mat, 0.0, 0.0, 0.0, 0.25)
	b.quad(w - 0.03, d - 0.03, 0.5, h, 0.5, col.lightened(0.08), mat)
	Models._h_loft(b, w - rim * 2.0, d - rim * 2.0, w * 0.45, d * 0.45, 0.045, 0.5, h + 0.004, 0.5, SOIL, MB.EARTH, 0.0, 0.0, 0.0, 0.15)
	b.quad(w * 0.45, d * 0.45, 0.5, h + 0.049, 0.5, SOIL.lightened(0.05), MB.EARTH)

## Flat patch with a wavy outline (soil, gravel, lawn).
static func _patch(b: MB, x: float, y: float, z: float, r: float, col: Color, mat := MB.EARTH, n := 14, wob := 0.12, k := 1) -> void:
	var pts := PackedVector3Array()
	for i in n:
		var a := TAU * i / n
		var rr := r * (1.0 - wob * Models._w_h(i, k))
		pts.append(Vector3(x + cos(a) * rr, y, z + sin(a) * rr))
	Models._w_poly(b, pts, col, mat, Vector3.UP)

## Plinth with a stepped foot, dado and projecting cap; returns the height of its top.
static func _plinth(b: MB, x: float, z: float, w: float, h: float, col: Color, mat := MB.PLASTER, trim := Color(-1, 0, 0), tmat := MB.LIMEWASH) -> float:
	var t := col.lightened(0.06) if trim.r < 0.0 else trim
	b.box(w + 0.16, 0.05, w + 0.16, x, 0, z, col.darkened(0.12), mat)
	Models._h_loft(b, w + 0.08, w + 0.08, w, w, 0.05, x, 0.05, z, t, tmat)
	b.box(w, h - 0.1, w, x, 0.05, z, col, mat)
	Models._h_loft(b, w, w, w + 0.08, w + 0.08, 0.035, x, h - 0.07, z, t, tmat)
	b.box(w + 0.09, 0.035, w + 0.09, x, h - 0.035, z, col.lightened(0.05), mat)
	return h

## Lamp-lit lantern box with a small cap, standing on y.
static func _lampbox(b: MB, x: float, y: float, z: float, w: float, h: float, col: Color, cap: Color, cmat := MB.WOOD) -> void:
	b.box(w + 0.03, 0.016, w + 0.03, x, y, z, col, MB.WOOD)
	b.box(w, h, w, x, y + 0.016, z, LAMP, MB.GLOW, Vector3.ZERO, 0.0)
	for c: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:
		b.box(0.014, h, 0.014, x + c.x * w * 0.5, y + 0.016, z + c.y * w * 0.5, col, MB.WOOD)
	Models._h_loft(b, w + 0.11, w + 0.11, 0.01, 0.01, h * 0.62, x, y + h + 0.012, z, cap, cmat, 0.3, 0.02, 0.012)

## Fallen petals or fruit scattered on the ground.
static func _fallen(b: MB, rng: RandomNumberGenerator, n: int, r0: float, r1: float, c0: Color, c1: Color, s := 0.04) -> void:
	for k in n:
		var a := rng.randf() * TAU
		var rr := rng.randf_range(r0, r1)
		_bloom(b, Vector3(0.5 + cos(a) * rr, 0.014, 0.5 + sin(a) * rr), Vector3(rng.randf_range(-0.3, 0.3), 1, rng.randf_range(-0.3, 0.3)).normalized(), s, c0, c1)

# ---------- fences ----------

## Angle that turns the local +x axis toward side k (0 north, 1 east, 2 south, 3 west).
static func _turn(k: int) -> float:
	return [PI * 0.5, 0.0, -PI * 0.5, PI][k]

## The arms that are drawn for a mask: none or one neighbour gives a straight run through the tile.
static func _reach(mask: int) -> int:
	match mask:
		0, E, W: return E | W
		N, S: return N | S
	return mask

## Stretch of fence along the local x axis from x0 to x1.
static func _run(b: MB, v: int, x0: float, x1: float) -> void:
	var ln := x1 - x0
	var xc := (x0 + x1) * 0.5
	match v:
		0:   # split bamboo pickets tied to two rails
			var n := int(round(ln / 0.1))
			for k in n:
				var x := x0 + (k + 0.5) * ln / n
				var j := Models._w_h(int(x * 97.0), 3)
				b.cyl(0.024, 0.027, 0.29 + 0.07 * j, x, 0, 0.004 * (1 - 2 * (k % 2)), BAMBOO.lerp(Color(0.62, 0.62, 0.3), 0.55 * Models._w_h(int(x * 53.0), 8)).darkened(0.1 * j), MB.BAMBOO, 5, Vector3(0.05 * (j - 0.5), 0, 0.09 * (j - 0.5)), 0.4)
			for y: float in [0.085, 0.235]:
				b.box(ln, 0.028, 0.076, xc, y, 0, Color(0.6, 0.45, 0.25), MB.WOOD, Vector3.ZERO, 0.3)
		1:   # rails with a crossed brace
			b.box(ln, 0.035, 0.03, xc, 0.255, 0, WM.lightened(0.12), MB.WOOD)
			b.box(ln, 0.03, 0.026, xc, 0.075, 0, WM, MB.WOOD)
			_bar(b, Vector3(x0, 0.1, 0.008), Vector3(x1, 0.255, 0.008), 0.013, WL, 4)
			_bar(b, Vector3(x0, 0.255, -0.008), Vector3(x1, 0.1, -0.008), 0.013, WL, 4)
		2:   # laterite wall: stone foot, brick, weathered coping, pierced panel on both faces
			b.box(ln, 0.05, 0.16, xc, 0, 0, GRANITE, MB.STONE)
			b.box(ln, 0.2, 0.11, xc, 0.05, 0, BRICKC, MB.BRICK, Vector3.ZERO, 0.1)
			b.box(ln, 0.035, 0.155, xc, 0.25, 0, LIME, MB.PLASTER)
			for s: float in [1.0, -1.0]:
				var old := _in(b, xc, 0, 0, 0.0 if s > 0.0 else PI)
				Models._h_card(b, ln - 0.2, 0.11, 0, 0.095, 0.06, LIME.darkened(0.1), MB.CARVE, 1.7)
				b.base = old
		_:   # clipped hedge of hibiscus: a dark box wrapped in leaves
			var pal := _pal(0.29, 0.66)
			var top := Bodies.enter(b)
			if top:
				Bodies.hedge(b.bodies, x0, ln)
			b.box(ln, 0.268, 0.155, xc, 0, 0, (pal[0] as Color).lerp(pal[1], 0.75), MB.TURF, Vector3.ZERO, 0.25)
			b.quad(ln, 0.155, xc, 0.272, 0, (pal[1] as Color).darkened(0.12), MB.TURF)
			b.sway = 0.12
			_clipped(b, x0, ln, pal, int(x0 * 40.0) + 60)
			if top:
				Bodies.leave(b)
			for k in 2:
				var x := x0 + ln * (0.3 + 0.45 * k)
				_raya(b, Vector3(x, 0.24 + 0.05 * k, 0.1 - 0.08 * k), Vector3(0.35, 0.7, 0.7).normalized(), 0.05)
			b.sway = 0.0

## The leaves of a hedge from x0 on, `ln` long: small ones all over its sides and its rounded top, a few standing out.
static func _clipped(b: MB, x0: float, ln: float, pal: Array, seed_: int) -> void:
	var own := RandomNumberGenerator.new()
	own.seed = seed_
	var n := int(round(ln * 290.0))
	for k in n:
		var x := x0 + (k + own.randf()) * ln / n
		var a := (fposmod(k * 0.618, 1.0) - 0.5) * 2.0
		a = signf(a) * pow(absf(a), 0.66)   # round from the foot of one side over the top to the other
		var y := 0.295 - 0.24 * pow(absf(a), 2.4) * 1.05
		var out := Vector3(own.randf_range(-0.25, 0.25), 1.0 - 1.1 * absf(a), a * 1.3).normalized()
		var p := Vector3(x, y, 0.098 * clampf(a * 1.75, -1.0, 1.0)) + out * own.randf_range(-0.008, 0.014)
		var down := Vector3(own.randf_range(-0.9, 0.9), -0.65 * absf(a), signf(a) * (0.75 - 0.5 * absf(a)))
		var axis := (down - out * out.dot(down)).normalized() + out * own.randf_range(0.1, 0.55)
		var sz := own.randf_range(0.038, 0.06)
		var t := clampf(0.36 + y / 0.3 * 0.4 + out.y * 0.24, 0.0, 1.0)
		var cc := Green.tinted((pal[0] as Color).lerp(pal[1], smoothstep(0.0, 0.5, t)).lerp(pal[2], smoothstep(0.5, 1.0, t) * 0.85), own, 0.16)
		Green.leaf(b, p - axis * sz * 0.4, p + axis * sz * 0.6, out.cross(axis).normalized() * sz * 0.33, out, cc.darkened(0.3), cc)

## Post, pier or clipped ball that stands at the middle, the ends and the shared edges of a fence.
static func _stake(b: MB, v: int, x: float, big: bool) -> void:
	match v:
		0:
			b.cyl(0.03, 0.034, 0.4, x, 0, 0, Color(0.6, 0.55, 0.3), MB.BAMBOO, 6, Vector3.ZERO, 0.35)
			for y: float in [0.095, 0.245]:   # rattan lashing
				b.cyl(0.043, 0.043, 0.04, x, y - 0.01, 0, Color(0.38, 0.25, 0.14), MB.ROPE, 6)
		1:
			b.box(0.058, 0.33, 0.058, x, 0, 0, WD.lightened(0.05), MB.WOOD)
			Models._h_loft(b, 0.075, 0.075, 0.075, 0.075, 0.018, x, 0.33, 0, WL, MB.WOOD)
			Models._h_loft(b, 0.075, 0.075, 0.0, 0.0, 0.07, x, 0.348, 0, WL, MB.WOOD)
		2:
			b.box(0.184, 0.33, 0.184, x, 0, 0, BRICKC.lightened(0.05), MB.BRICK, Vector3.ZERO, 0.1)
			b.box(0.225, 0.035, 0.225, x, 0.33, 0, LIME, MB.PLASTER)
			if big:
				b.lathe(_pts([0.05, 0, 0.035, 0.025, 0.06, 0.07, 0.0, 0.13]), x, 0.365, 0, LIME.darkened(0.04), MB.LIMEWASH, 7)
			else:
				Models._h_loft(b, 0.18, 0.18, 0.0, 0.0, 0.06, x, 0.365, 0, LIME, MB.LIMEWASH)
		_:
			if big:
				Props._mass(b, Vector3(x, 0.3, 0), Vector3(0.14, 0.14, 0.14), 26, 0.1, _pal(0.29), 0.1, 0.46, _rng(5), 7)

## Fence (pagar): 0 split bamboo, 1 timber rails, 2 laterite wall, 3 hibiscus hedge. mask: see the top of the file.
static func pagar(b: MB, variant: int, mask: int) -> void:
	var arms := _reach(mask)
	var straight := arms == (E | W) or arms == (N | S)
	b.at(0.5, 0, 0.5)
	for k in 4:
		if not arms & (1 << k):
			continue
		var old := _in(b, 0, 0, 0, _turn(k))
		_run(b, variant, 0.0, 0.5)
		if not mask & (1 << k):   # open end
			_stake(b, variant, 0.5 - [0.034, 0.03, 0.09, 0.12][variant], true)
		elif k in [1, 2] and variant < 2:   # the shared edge post belongs to the tile on its north / west side
			_stake(b, variant, 0.5, false)
		b.base = old
	if variant == 3 and not straight:
		b.box(0.17, 0.275, 0.17, 0, 0, 0, Props._g("2f5a2a"), MB.TURF)
	if not (straight and variant == 3):
		_stake(b, variant, 0.0, not straight)

## Gate (pintu pagar): a small roofed gateway with two open leaves. It turns to follow the fence it stands in.
static func gate(b: MB, variant: int, mask := 0) -> void:
	var turn := (mask & (N | S)) != 0 and (mask & (E | W)) == 0
	b.at(0.5, 0, 0.5, PI * 0.5 if turn else 0.0)
	var hw := 0.31   # half the distance between the posts
	b.box(0.5, 0.02, 0.98, 0, 0, 0, Color(0.72, 0.64, 0.5), MB.STONE, Vector3.ZERO, 0.2)   # flagged way through
	for k in 2:
		var old := _in(b, 0, 0, 0, PI * k)
		_run(b, variant, hw, 0.5)
		if variant < 2:
			if (mask & (S if turn else E)) and k == (1 if turn else 0):
				_stake(b, variant, 0.5, false)
		b.base = old
	match variant:
		0:   # bamboo posts, attap roof
			for s: float in [-1.0, 1.0]:
				for z: float in [-0.13, 0.13]:
					b.cyl(0.026, 0.03, 0.82, s * hw, 0, z, Color(0.62, 0.56, 0.3), MB.BAMBOO, 6, Vector3.ZERO, 0.35)
				b.cyl(0.02, 0.02, 0.36, s * hw, 0.74, -0.18, BAMBOO, MB.BAMBOO, 5, Vector3(PI * 0.5, 0, 0))
			b.cyl(0.022, 0.022, 0.84, -0.42, 0.79, 0.13, BAMBOO, MB.BAMBOO, 5, Vector3(0, 0, -PI * 0.5))
			b.roof(0.94, 0.26, 0.56, 0, 0.8, 0, THATCHC, false, 0.3, 0.07, 0.03, 0.045, MB.THATCH, true, BAMBOO, 0.08)
			b.cyl(0.035, 0.035, 0.7, -0.35, 1.06, 0, THATCHC.darkened(0.3), MB.THATCH, 6, Vector3(0, 0, -PI * 0.5))
			for s: float in [-1.0, 1.0]:
				Models._finial(b, s * 0.42, 1.11, 0)
		1:   # squared posts, carved board, shingled hip roof
			for s: float in [-1.0, 1.0]:
				b.box(0.06, 0.84, 0.06, s * hw, 0, 0, WD.lightened(0.06), MB.WOOD)
				b.box(0.1, 0.05, 0.1, s * hw, 0, 0, STONEC, MB.STONE)
				_bar(b, Vector3(s * hw, 0.62, 0), Vector3(s * hw, 0.8, 0.17), 0.016, WM)
				_bar(b, Vector3(s * hw, 0.62, 0), Vector3(s * hw, 0.8, -0.17), 0.016, WM)
			b.box(0.86, 0.045, 0.05, 0, 0.8, 0, WM, MB.WOOD)
			b.box(0.56, 0.1, 0.02, 0, 0.7, 0, Color(0.86, 0.68, 0.4), MB.CARVE)
			Models._h_limas(b, 0.96, 0.25, 0.56, 0, 0.83, 0, Color(0.5, 0.32, 0.22), 0.44, {"mat": MB.SHINGLE, "flare": 0.05, "capr": 0.02, "thick": 0.04})
			for s: float in [-1.0, 1.0]:
				Models._w_bud(b, s * 0.25, 1.1, 0, 0.7)
		2:   # brick piers, lime arch board, tiled roof
			for s: float in [-1.0, 1.0]:
				b.box(0.15, 0.78, 0.17, s * (hw + 0.03), 0, 0, BRICKC, MB.BRICK, Vector3.ZERO, 0.1)
				b.box(0.19, 0.07, 0.21, s * (hw + 0.03), 0, 0, GRANITE, MB.STONE)
				b.box(0.19, 0.04, 0.21, s * (hw + 0.03), 0.6, 0, LIME, MB.PLASTER)
			b.box(0.86, 0.11, 0.18, 0, 0.74, 0, LIME, MB.PLASTER, Vector3.ZERO, 0.1)
			Models._h_card(b, 0.5, 0.075, 0, 0.757, 0.095, Color(0.12, 0.44, 0.48), MB.CARVE, 1.4)
			b.roof(0.98, 0.22, 0.5, 0, 0.85, 0, Color(0.76, 0.36, 0.24), false, 0.3, 0.05, 0.03, 0.04, MB.TILE, true, LIME, 0.06)
			b.tube(PackedVector3Array([Vector3(-0.49, 1.16, 0), Vector3(-0.25, 1.085, 0), Vector3(0.25, 1.085, 0), Vector3(0.49, 1.16, 0)]), 0.028, LIME, MB.LIMEWASH, 5)
		_:   # posts and thatch grown over with jasmine
			var rng := _rng(31)
			for s: float in [-1.0, 1.0]:
				b.box(0.05, 0.8, 0.05, s * hw, 0, 0, WD, MB.WOOD)
				b.sway = 0.1
				Props._mass(b, Vector3(s * hw, 0.4, 0), Vector3(0.12, 0.4, 0.13), 30, 0.12, _pal(0.29), -0.35, 1.0, rng, 6)
				b.sway = 0.0
			b.roof(0.9, 0.2, 0.46, 0, 0.8, 0, THATCHC, false, 0.3, 0.0, 0.0, 0.045, MB.THATCH, true, WM, 0.06)
			b.sway = 0.15
			for q: Array in [[-0.26, 0.93, 0.05, 0.24], [0.04, 1.01, 0.0, 0.26], [0.32, 0.92, 0.06, 0.2]]:
				Props._mass(b, Vector3(q[0], q[1], q[2]), Vector3(q[3], 0.1, 0.2), 24, 0.12, _pal(0.28), 0.7, 1.12, rng, 6)
			for k in 14:
				var a := k * 2.4
				var p := Vector3(-0.42 + 0.84 * ((k * 0.618) - floorf(k * 0.618)), 0.98 + 0.04 * sin(a), 0.08 + 0.13 * cos(a)) if k < 9 else Vector3((hw + 0.09) * (1.0 if k % 2 else -1.0), 0.2 + 0.1 * (k - 9), 0.12)
				_bloom(b, p, Vector3(0.3, 0.8, 0.5).normalized(), 0.045, Color(0.95, 0.85, 0.4), Color(0.97, 0.95, 0.88))
			b.sway = 0.0
	# the two leaves stand open toward the back
	for s: float in [-1.0, 1.0]:
		var old := _in(b, s * (hw - 0.045), 0, 0, (-1.25 if s > 0.0 else 1.25))
		var c := s * -0.11
		match variant:
			0:
				for k in 4:
					b.cyl(0.018, 0.02, 0.3 - 0.015 * k, c + s * (0.075 - 0.05 * k), 0.03, 0, BAMBOO.darkened(0.06 * (k % 2)), MB.BAMBOO, 5)
				b.box(0.2, 0.024, 0.05, c, 0.1, 0, Color(0.55, 0.4, 0.22), MB.WOOD)
				b.box(0.2, 0.024, 0.05, c, 0.24, 0, Color(0.55, 0.4, 0.22), MB.WOOD)
			2:
				b.box(0.2, 0.5, 0.022, c, 0.03, 0, Color(0.13, 0.42, 0.42), MB.WOOD)
				b.box(0.15, 0.11, 0.03, c, 0.36, 0, GOLD, MB.CARVE)
			_:
				b.box(0.2, 0.3, 0.02, c, 0.04, 0, WM.lightened(0.08), MB.WOOD)
				b.box(0.21, 0.025, 0.03, c, 0.33, 0, WD, MB.WOOD)
		b.base = old
	if variant != 3:
		Models._h_lantern(b, 0, 0.78 if variant != 2 else 0.74, 0.2 if variant != 2 else 0.14, 0.75, Color(1.0, 0.5, 0.14))

# ---------- paths ----------

## Garden path (laluan): 0 stepping stones, 1 boardwalk, 2 laterite brick, 3 patterned paving that fills the tile.
static func laluan(b: MB, variant: int, mask: int) -> void:
	var arms := _reach(mask)
	b.at(0.5, 0, 0.5)
	match variant:
		0:   # flat river stones, mossy at the joints
			var stone := func(x: float, z: float, r: float, k: int) -> void:
				var c := Props._g("cfc8b6").darkened(0.16 * Models._w_h(k, 51))
				var pts := PackedVector3Array()
				var low := PackedVector3Array()
				for i in 7:
					var a := TAU * i / 7.0 + k
					var rr := r * (0.86 + 0.24 * Models._w_h(i + k * 7, 52))
					pts.append(Vector3(x + cos(a) * rr, 0.03, z + sin(a) * rr * 0.86))
					low.append(Vector3(x + cos(a) * rr * 1.1, 0.0, z + sin(a) * rr * 0.95))
				Models._w_poly(b, pts, c, MB.PLASTER, Vector3.UP)
				pts.append(pts[0]); low.append(low[0])
				Models._w_skin(b, [low, pts], [c.darkened(0.45), c.darkened(0.15)], MB.DRESSED, Vector3(x, 0, z), Vector3(x, 0.01, z), false, false)
			stone.call(0.0, 0.0, 0.17, 1)
			for k in 4:
				if not arms & (1 << k):
					continue
				var old := _in(b, 0, 0, 0, _turn(k))
				stone.call(0.3, -0.07 if k % 2 else 0.06, 0.125, k * 3 + 4)
				stone.call(0.4, 0.14 if k % 2 else -0.13, 0.075, k * 5 + 3)
				if k in [1, 2] and mask & (1 << k):   # the stone on the shared edge belongs to one tile only
					stone.call(0.5, 0.0, 0.07, k + 9)
				Models._w_blades(b, 0.17, 0.0, 0.17, 4, 0.085, k * 11 + 3)
				Models._w_blades(b, 0.42, 0.0, -0.2, 3, 0.07, k * 11 + 7)
				b.base = old
		1:   # planks on two bearers
			for k in 4:
				if not arms & (1 << k):
					continue
				var old := _in(b, 0, 0, 0, _turn(k))
				for s: float in [-0.24, 0.24]:
					b.box(0.5, 0.03, 0.05, 0.25, 0, s, WD, MB.WOOD)
				for q in 4:
					var x := 0.4375 - q * 0.125
					if q == 3 and not arms in [E | W, N | S]:
						continue
					var h := Models._w_h(q + k * 4, 61)
					b.box(0.112, 0.022, 0.6 + 0.05 * (h - 0.5), x, 0.028 + 0.003 * h, 0.03 * (h - 0.5), WL.lerp(WM, h * 0.8), MB.WOOD, Vector3(0, 0.02 * (h - 0.5), 0), 0.3)
				b.base = old
			if not arms in [E | W, N | S]:   # square landing where runs meet
				b.box(0.6, 0.026, 0.6, 0, 0, 0, WD, MB.WOOD)
				for q in 5:
					b.box(0.112, 0.022, 0.62, -0.248 + q * 0.124, 0.03, 0, WL.lerp(WM, Models._w_h(q, 64)), MB.WOOD, Vector3.ZERO, 0.3)
			# short bollards at the corners of the crossing
			for c: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
				b.cyl(0.026, 0.03, 0.11, c.x * 0.3, 0, c.y * 0.3, WD.lightened(0.08), MB.WOOD, 6)
		2:   # red laterite brick between kerbs of river stone
			var hw := 0.3
			var y := 0.03
			b.box(hw * 2.0, y, hw * 2.0, 0, 0, 0, BRICKC, MB.BRICK, Vector3.ZERO, 0.0)
			for k in 4:
				var old := _in(b, 0, 0, 0, _turn(k))
				if arms & (1 << k):
					b.box(0.5 - hw, y, hw * 2.0, (0.5 + hw) * 0.5, 0, 0, BRICKC.lightened(0.04), MB.BRICK, Vector3.ZERO, 0.0)
					for s: float in [-1.0, 1.0]:
						b.box(0.5 - hw, 0.046, 0.06, (0.5 + hw) * 0.5, 0, s * (hw + 0.0), STONEC.darkened(0.06), MB.PLASTER)
				else:
					b.box(0.06, 0.046, hw * 2.0 + 0.06, hw, 0, 0, STONEC.darkened(0.06), MB.PLASTER)
				b.base = old
			# a darker diamond set in the middle of every tile
			b.box(0.21, 0.004, 0.21, 0, y, 0, Color(0.5, 0.22, 0.17), MB.CLAY, Vector3(0, PI * 0.25, 0))
			b.box(0.13, 0.007, 0.13, 0, y, 0, Color(0.88, 0.8, 0.64), MB.LIMEWASH, Vector3(0, PI * 0.25, 0))
		_:   # patterned paving: star in the middle, quarter circles that close across four tiles
			var y := 0.03
			b.box(1.0, y, 1.0, 0, 0, 0, Color(0.8, 0.7, 0.53), MB.PLASTER, Vector3.ZERO, 0.0)
			ModelsHall._star(b, 0, y + 0.004, 0, 0.36, 0.16, 8, PI / 8.0, Color(0.72, 0.38, 0.26), Color(0.56, 0.26, 0.19))
			ModelsHall._star(b, 0, y + 0.007, 0, 0.3, 0.1, 4, 0.0, Color(0.14, 0.44, 0.46), Color(0.08, 0.31, 0.35))
			ModelsHall._ring(b, 0, y + 0.01, 0, 0.0, 0.055, 6, [GOLD.darkened(0.12)])
			for k in 4:
				var old := _in(b, 0, 0, 0, _turn(k))
				var o := Vector3(0.5, y + 0.004, 0.5)
				for q in 4:
					var a0 := PI + PI * 0.125 * q
					var a1 := a0 + PI * 0.125
					var u := Vector3(cos(a0), 0, sin(a0))
					var w := Vector3(cos(a1), 0, sin(a1))
					Models._w_poly(b, PackedVector3Array([o + u * 0.2, o + u * 0.27, o + w * 0.27, o + w * 0.2]), Color(0.6, 0.28, 0.2) if q % 2 else Color(0.14, 0.42, 0.44), MB.GLAZE, Vector3.UP)
					Models._w_poly(b, PackedVector3Array([o, o + u * 0.1, o + w * 0.1]), Color(0.6, 0.28, 0.2), MB.GLAZE, Vector3.UP)
				if not mask & (1 << k):   # stone kerb on the open sides
					b.box(0.074, 0.05, 1.006, 0.466, 0, 0, STONEC, MB.PLASTER)
				b.base = old
	b.reset()

# ---------- flower beds ----------

## Flower beds: 0 hibiscus, 1 jasmine and frangipani, 2 orchids on a trellis, 3 marigolds, 4 torch ginger and heliconia, 5 lotus tub.
static func bunga(b: MB, variant := 0) -> void:
	var rng := _rng(100 + variant)
	match variant:
		0:   # bunga raya: three glossy shrubs covered in big red blooms, river-stone edging
			_bed(b, 0.92, 0.92, 0.05, STONEC, MB.STONE)
			b.sway = 0.2
			for q: Array in [[0.36, 0.36, 0.26, 0.29], [0.68, 0.42, 0.2, 0.22], [0.42, 0.7, 0.2, 0.2]]:
				var c := Vector3(q[0], 0.08 + float(q[3]), q[1])
				var rad := Vector3(q[2], q[3], q[2])
				Props._mass(b, c, rad, 30, 0.15, _pal(0.31, 0.7), 0.05, 0.62, rng, 6)
				var n := 7 if float(q[2]) > 0.22 else 4
				for k in n:
					var a := PI * 0.25 + (k - (n - 1) * 0.5) * 0.75
					var d := Vector3(cos(a), 0.35 + 0.75 * (k % 3) * 0.6, sin(a)).normalized()
					_raya(b, c + d * rad * 1.06, d, 0.088)
			b.sway = 0.0
			_raya(b, Vector3(0.78, 0.07, 0.76), Vector3(0.1, 1, 0.1).normalized(), 0.06)
			Models._w_blades(b, 0.75, 0.07, 0.68, 5, 0.1, 9)
		1:   # white garden: a little frangipani over clipped jasmine
			_bed(b, 0.92, 0.92, 0.06, LIME, MB.PLASTER)
			_frangipani(b, Vector3(0.36, 0.08, 0.36), 0.56, rng, Color(0.98, 0.95, 0.88), 5)
			b.sway = 0.15
			for q: Array in [[0.74, 0.32, 0.14], [0.76, 0.56, 0.15], [0.66, 0.76, 0.16], [0.4, 0.76, 0.15]]:
				var c := Vector3(q[0], 0.15, q[1])
				Props._mass(b, c, Vector3(q[2], 0.13, q[2]), 18, 0.1, _pal(0.32, 0.62), 0.03, 0.3, rng, 5)
				for k in 6:
					var a := k * 2.4 + 0.4
					var d := Vector3(cos(a) * 0.7, 0.9, sin(a) * 0.7).normalized()
					_bloom(b, c + d * Vector3(q[2], 0.135, q[2]) * 1.08, d, 0.03, Color(0.98, 0.96, 0.8), Color(0.98, 0.97, 0.93), 5, 0.3)
			b.sway = 0.0
		2:   # orchids: a bamboo trellis with sprays of mauve, white and gold, more in hanging husks
			_patch(b, 0.5, 0.01, 0.52, 0.46, SOIL.lightened(0.06), MB.EARTH, 14, 0.14, 4)
			for x: float in [0.14, 0.86]:
				b.cyl(0.022, 0.026, 0.86, x, 0, 0.3, BAMBOO.darkened(0.08), MB.BAMBOO, 6, Vector3.ZERO, 0.35)
			for k in 4:
				_bar(b, Vector3(0.08, 0.2 + k * 0.19, 0.3), Vector3(0.92, 0.2 + k * 0.19, 0.3), 0.012, BAMBOO, 4, MB.BAMBOO)
			for k in 5:
				_bar(b, Vector3(0.24 + k * 0.13, 0.1, 0.315), Vector3(0.24 + k * 0.13, 0.84, 0.315), 0.01, BAMBOO.darkened(0.1), 4, MB.BAMBOO)
			var cols := [Color(0.72, 0.16, 0.56), Color(0.96, 0.93, 0.95), Color(0.96, 0.72, 0.14), Color(0.86, 0.36, 0.62)]
			for k in 5:   # coconut-husk baskets tied to the trellis, each with an arching spray
				var p := Vector3(0.22 + 0.14 * k, [0.36, 0.62, 0.3, 0.56, 0.4][k], 0.34)
				b.sph(0.05, p.x, p.y, p.z, Color(0.36, 0.24, 0.14), MB.ROPE, Vector3(1, 0.85, 0.8), 5, 3)
				b.sway = 0.25
				for q in 3:
					var a := PI * (0.15 + 0.35 * q)
					Props._leaf(b, p, p + Vector3(cos(a) * 0.13, 0.05, sin(a) * 0.11), Vector3(0, 0.008, 0.026), Vector3(0, 1, 0.3), Props._g("3f7a35"), Props._g("86b34d"))
				var dir := Vector3(0.5 - 0.25 * k, 0, 1).normalized()
				var arch := PackedVector3Array()
				for q in 4:
					var t := q / 3.0
					arch.append(p + dir * 0.24 * t + Vector3(0, 0.3 * t - 0.24 * t * t, 0))
				b.tube(arch, 0.006, Props._g("6f9a45"), MB.PEEL, 3, 0.003, 0.2, false)
				for q in 5:
					var t := 0.35 + 0.16 * q
					var f := p + dir * 0.24 * t + Vector3(0.012 * (1 - 2 * (q % 2)), 0.3 * t - 0.24 * t * t, 0)
					_bloom(b, f, (dir + Vector3(0.4, 0.7, 0)).normalized(), 0.046 - 0.004 * q, Color(0.99, 0.9, 0.5), cols[k % 4], 5, 0.42)
				b.sway = 0.0
			for k in 3:   # pots at the foot
				var x := 0.24 + 0.26 * k
				b.lathe(_pts([0.045, 0, 0.07, 0.07, 0.062, 0.085]), x, 0.01, 0.66 - 0.04 * (k % 2), [Color(0.7, 0.38, 0.26), Color(0.14, 0.42, 0.48), Color(0.7, 0.38, 0.26)][k], MB.GLAZE, 7)
				b.sway = 0.2
				for q in 5:
					var a := TAU * q / 5.0 + k
					var o := Vector3(x, 0.09, 0.66 - 0.04 * (k % 2))
					Props._leaf(b, o, o + Vector3(cos(a) * 0.09, 0.11, sin(a) * 0.09), Vector3(-sin(a), 0, cos(a)) * 0.022, Vector3(cos(a) * 0.4, 1, sin(a) * 0.4), Props._g("3f7a35"), Props._g("86b34d"))
					if q < 3:
						_bloom(b, o + Vector3(cos(a * 1.7) * 0.05, 0.16 + 0.04 * q, 0.04), Vector3(0.4, 0.6, 0.7).normalized(), 0.042, Color(0.99, 0.9, 0.5), cols[(k + 2) % 4])
				b.sway = 0.0
		3:   # marigolds in rows, a brass pot and a basket of heads for garlands
			_bed(b, 0.94, 0.94, 0.06, BRICKC, MB.BRICK)
			b.sway = 0.12
			for i in 4:
				for j in 4:
					if i == 3 and j == 3:
						continue
					var p := Vector3(0.2 + 0.2 * i, 0.09, 0.2 + 0.2 * j) + Vector3(rng.randf_range(-0.02, 0.02), 0, rng.randf_range(-0.02, 0.02))
					var dice := Bodies.twin(rng)
					var top := Bodies.enter(b)
					if top:
						Bodies.marigold(b.bodies, p, i, j, rng)
					Props._mass(b, p + Vector3.UP * 0.045, Vector3(0.085, 0.065, 0.085), 9, 0.075, [Props._g("335f26"), Props._g("4c8234"), Props._g("7fae4a")], 0.06, 0.22, dice, 5)
					var c: Color = [Color(0.98, 0.5, 0.05), Color(1.0, 0.74, 0.1), Color(0.95, 0.36, 0.04)][(i + j) % 3]
					for q in 3 if (i + j) % 3 == 0 else 2:   # a full round head: two frills, one in the other
						var a := q * 2.3 + i + j * 1.7
						var d := Vector3(cos(a), 0, sin(a))
						var at := p + d * 0.05 + Vector3.UP * (0.112 + 0.013 * q)
						for ring in 2:
							Green.blossom(b, at + Vector3.UP * 0.011 * ring, (Vector3.UP + d * 0.4).normalized(), 0.05 - 0.018 * ring, c.lightened(0.1 * ring), c.darkened(0.12), 6 - ring)
					if top:
						Bodies.leave(b)
			b.sway = 0.0
			Props.basket(b, 0.8, 0.075, 0.8, Color(0.98, 0.56, 0.06))
		4:   # torch ginger and heliconia among great leaves
			_patch(b, 0.5, 0.01, 0.5, 0.48, SOIL, MB.EARTH, 14, 0.14, 7)
			b.sway = 0.35
			for k in 9:
				var a := k * 2.4
				var o := Vector3(0.44 + cos(a) * 0.16, 0, 0.42 + sin(a) * 0.14)
				_bar(b, o, o + Vector3(cos(a) * 0.05, 0.34 + 0.05 * (k % 3), sin(a) * 0.05), 0.012, Props._g("6d8f3e"), 3, MB.PEEL)
				b.frond(0.5, 0.19, 0.45, o.x + cos(a) * 0.05, 0.32 + 0.05 * (k % 3), o.z + sin(a) * 0.05, PI * 0.5 - a, 0.95 + 0.1 * (k % 3), Props._g("3d7a34"), Props._g("8fbb4a"), true, 0.4)
			b.sway = 0.15
			for q: Array in [[0.74, 0.44, 0.46], [0.62, 0.72, 0.38], [0.84, 0.66, 0.3], [0.36, 0.78, 0.5]]:   # torch ginger: a flame of waxy bracts
				var h: float = q[2]
				_bar(b, Vector3(q[0], 0, q[1]), Vector3(q[0], h, q[1]), 0.012, Props._g("7a9a4a"), 4, MB.PEEL)
				for ring in 2:
					for k in 6:
						var a := TAU * (k + 0.5 * ring) / 6.0
						var d := Vector3(cos(a), 0, sin(a))
						var p := Vector3(q[0], h - 0.01 + 0.03 * ring, q[1])
						Props.petal(b, p, d * (0.1 - 0.035 * ring) + Vector3(0, 0.02 + 0.06 * ring, 0), Vector3(-d.z, 0, d.x) * 0.03, Vector3(-d.x, 0.8, -d.z), Color(0.6, 0.03, 0.12), Color(0.95, 0.26, 0.36))
				b.lathe(_pts([0.032, 0, 0.034, 0.03, 0.002, 0.09]), q[0], h, q[1], Color(0.86, 0.12, 0.2), MB.PEEL, 5)
			for q: Array in [[0.2, 0.62, 0.66], [0.62, 0.24, 0.7], [0.52, 0.58, 0.62]]:   # heliconia: zigzag of red and gold boats
				var h: float = q[2]
				_bar(b, Vector3(q[0], 0, q[1]), Vector3(q[0], h, q[1]), 0.01, Props._g("7a9a4a"), 3, MB.PEEL)
				for k in 5:
					var p := Vector3(q[0], h - 0.055 * k, q[1])
					var d := Vector3(0.75, 0.35, -0.75) * (1.0 if k % 2 else -1.0)
					d.y = 0.45
					Props._leaf(b, p, p + d * (0.07 + 0.017 * k), Vector3(0, 0.026, 0), Vector3(1, 0.3, 1), Color(0.86, 0.08, 0.05), Color(0.99, 0.72, 0.1), 0.35)
			b.sway = 0.0
		_:   # great glazed tub with a lotus in flower and a goldfish
			_patch(b, 0.5, 0.01, 0.5, 0.45, Color(0.76, 0.7, 0.58), MB.STONE, 14, 0.1, 9)
			b.cyl(0.24, 0.26, 0.05, 0.5, 0, 0.5, GRANITE, MB.STONE, 10)
			b.lathe(_pts([0.2, 0, 0.29, 0.12, 0.31, 0.22, 0.28, 0.28, 0.31, 0.3, 0.31, 0.32, 0.27, 0.32, 0.26, 0.28]), 0.5, 0.05, 0.5, Color(0.12, 0.36, 0.44), MB.GLAZE, 14, Vector3.ZERO, 0.3)
			b.torus(0.302, 0.016, 0.5, 0.21, 0.5, GOLD, MB.GOLD, 14, 3)
			b.cyl(0.27, 0.27, 0.004, 0.5, 0.33, 0.5, WATER, MB.PADDY, 12)
			_lotus(b, 0.45, 0.336, 0.46, 0.3, rng)
			b.sph(0.03, 0.62, 0.336, 0.62, Color(1.0, 0.42, 0.08), MB.PEEL, Vector3(0.8, 0.35, 1.6), 5, 3)
			for q: Array in [[0.16, 0.7], [0.82, 0.24], [0.26, 0.86]]:
				b.at(q[0], 0, q[1], 0, 0.8)
				Props.wildflower(b, rng, Color(0.97, 0.94, 0.86))
			b.reset()

## Lotus standing out of the water: three blooms at different heights over raised leaves.
static func _lotus(b: MB, x: float, y: float, z: float, s: float, rng: RandomNumberGenerator) -> void:
	b.sway = 0.2
	for k in 5:
		var a := TAU * k / 5.0 + 0.5
		var h := s * (0.18 + 0.32 * (k % 3))
		var c := Vector3(x + cos(a) * s * 0.55, y + h, z + sin(a) * s * 0.55)
		_bar(b, Vector3(x + cos(a) * s * 0.3, y, z + sin(a) * s * 0.3), c, 0.007, Props._g("6f9a45"), 3, MB.PEEL)
		var tilt := Vector3(cos(a) * 0.35, 1, sin(a) * 0.35).normalized()
		var g := Props._vary(Props._g("4f8f45"), rng, 0.12)
		Props.lily_pad(b, c, tilt, s * 0.4, s * 0.07, a, g)
	for f in 3:
		var a := f * 2.2 + 0.9
		var h: float = s * [1.05, 0.72, 1.3][f]
		var r: float = s * [0.38, 0.3, 0.22][f]
		var o := Vector3(x + cos(a) * s * 0.32, y + h, z + sin(a) * s * 0.32)
		_bar(b, Vector3(x, y, z), o, 0.007, Props._g("6f9a45"), 3, MB.PEEL)
		for ring in 2:
			for k in 6:
				var t := TAU * (k + 0.5 * ring) / 6.0
				var d := Vector3(cos(t), (0.7 + ring * 1.1) if f < 2 else 2.6, sin(t)).normalized()
				Props.petal(b, o, d * r, Vector3(-sin(t), 0, cos(t)) * r * 0.32, Vector3(-cos(t) * d.y, Vector2(d.x, d.z).length(), -sin(t) * d.y), Color(0.98, 0.84, 0.86), Color(0.9, 0.36, 0.56))
		b.sph(r * 0.2, o.x, o.y + r * 0.35, o.z, Color(0.95, 0.72, 0.2), MB.PEEL, Vector3.ONE, 5, 2)
	b.sway = 0.0

## Frangipani (kemboja): stubby grey limbs that fork again and again, each tipped with a rosette and a posy of flowers.
static func _frangipani(b: MB, o: Vector3, h: float, rng: RandomNumberGenerator, col: Color, tips := 9) -> void:
	var bark := Props._g("a89a88")
	var k := h / 1.0
	var fork := o + Vector3(0.02, h * 0.34, 0.0)
	b.tube(PackedVector3Array([o, o + Vector3(-0.02 * k, h * 0.17, 0.01), fork]), 0.07 * k, bark, MB.WOOD, 6, 0.055 * k, 0.4, false)
	var pal := [Props._g("3f7434"), Props._g("7fae48")]
	for i in tips:
		var inner := i >= tips * 2 / 3.0
		var a := i * 2.4 + 0.5
		var rr := h * (0.16 if inner else 0.36)
		var tip := o + Vector3(cos(a) * rr, h * ((0.86 if inner else 0.66) + 0.07 * (i % 3)), sin(a) * rr)
		b.tube(PackedVector3Array([fork, fork.lerp(tip, 0.55) + Vector3(cos(a), -0.4, sin(a)) * h * 0.05, tip]), 0.042 * k, bark, MB.WOOD, 5, 0.026 * k, 0.4, false)
		b.sway = 0.25
		for q in 8:
			var la := TAU * q / 8.0 + i
			var d := Vector3(cos(la), 0.3 + 0.25 * (q % 2), sin(la)).normalized()
			var ln := h * rng.randf_range(0.2, 0.27)
			var c := Props._vary(pal[1], rng, 0.12)
			Props._leaf(b, tip, tip + d * ln - Vector3(0, ln * 0.2, 0), Vector3(-sin(la), 0, cos(la)) * ln * 0.21, Vector3(d.x * 0.5, 1, d.z * 0.5), pal[0], c, 0.6)
		for q in 4:
			var la := TAU * q / 4.0 + i * 0.7
			var d := Vector3(cos(la) * 0.7, 1.0, sin(la) * 0.7).normalized()
			_bloom(b, tip + d * h * 0.065 + Vector3(0, h * 0.025, 0), d, maxf(0.05 * k + 0.014, 0.04), Color(1.0, 0.76, 0.12), col, 5, 0.4, 0.15)
		b.sway = 0.0

# ---------- trees ----------

## Round fruit on the outside of a crown: n points on the lower shell of an ellipsoid, seen from the camera side.
static func _on_crown(c: Vector3, rad: Vector3, k: int, n: int) -> Vector3:
	var a := PI * 0.25 + (float(k) / maxf(1.0, n - 1.0) - 0.5) * PI * 1.35
	var y := 0.4 - 0.85 * Models._w_h(k, 71)
	var hr := sqrt(1.0 - y * y)
	return c + Vector3(cos(a) * hr, y, sin(a) * hr) * rad * 1.13

## Trees: 0 frangipani, 1 rambutan, 2 durian, 3 mangosteen, 4 banana, 5 yellow bamboo, 6 betel palms with a sirih vine.
static func pokok(b: MB, variant := 0) -> void:
	var rng := _rng(200 + variant)
	var bark := Props._g("7d6650")
	match variant:
		0:
			_frangipani(b, Vector3(0.5, 0, 0.5), 1.25, rng, Color(0.98, 0.95, 0.88), 9)
			_fallen(b, rng, 7, 0.22, 0.46, Color(1.0, 0.78, 0.15), Color(0.97, 0.94, 0.88), 0.042)
			for k in 6:
				var a := TAU * k / 6.0
				b.box(0.17, 0.05, 0.08, 0.5 + cos(a) * 0.25, 0, 0.5 + sin(a) * 0.25, STONEC, MB.STONE, Vector3(0, PI * 0.5 - a, 0))
		1:   # rambutan: spreading crown hung with hairy red fruit
			b.lathe(_pts([0.11, 0, 0.065, 0.1, 0.05, 0.6]), 0.5, -0.02, 0.5, bark, MB.WOOD, 6, Vector3.ZERO, 0.45)
			var pal := _pal(0.29, 0.68, 0.95)
			var i := 0
			for q: Array in [[0.0, 1.22, 0.0, 0.33], [0.27, 0.9, 0.12, 0.27], [-0.05, 0.92, 0.27, 0.28], [-0.27, 0.95, -0.02, 0.27], [0.08, 0.96, -0.27, 0.27]]:
				var c := Vector3(0.5 + float(q[0]), q[1], 0.5 + float(q[2]))
				var rad := Vector3(q[3], float(q[3]) * 0.72, q[3])
				if i > 0:
					_bar(b, Vector3(0.5, 0.5, 0.5), c, 0.032, bark, 4, MB.WOOD, 0.016)
				b.sway = 0.3
				Props._mass(b, c, rad, 30, 0.17, pal, 0.68, 1.45, rng, 6)
				if i < 4:
					for k in 2 if i == 3 else 3:   # bunches of three
						var p := _on_crown(c, rad, k, 3)
						for f in 2:
							var a := f * PI + k
							b.sph(0.05, p.x + cos(a) * 0.036, p.y - 0.02 - 0.03 * f, p.z + sin(a) * 0.036, [Color(0.88, 0.08, 0.05), Color(0.95, 0.3, 0.08)][f], MB.PEEL, Vector3(1, 1.1, 1), 5, 2, 0.5, f + k)
				b.sway = 0.0
				i += 1
			Props.basket(b, 0.8, 0, 0.8, Color(0.82, 0.1, 0.08))
		2:   # durian: tall and narrow, thorny fruit on the limbs, one fallen and split
			b.lathe(_pts([0.12, 0, 0.07, 0.12, 0.05, 1.1, 0.02, 1.7]), 0.45, -0.02, 0.45, Props._g("8d7560"), MB.WOOD, 6, Vector3.ZERO, 0.4)
			var pal := _pal(0.25, 0.6, 0.9)
			for q in 6:
				var t := q / 5.0
				var a := q * 2.4 + 0.6
				var rr := lerpf(0.3, 0.0, t)
				var c := Vector3(0.45 + cos(a) * rr, lerpf(0.88, 1.85, t), 0.45 + sin(a) * rr)
				if q < 5:
					_bar(b, Vector3(0.45, c.y - 0.08, 0.45), Vector3(0.45, c.y - 0.12, 0.45) + Vector3(cos(a), 0, sin(a)) * 0.4, 0.024, bark, 4, MB.WOOD, 0.014)
				b.sway = 0.3
				var cr := lerpf(0.29, 0.2, t)
				Props._mass(b, c, Vector3(cr, cr * 0.7, cr), 24, 0.17, pal, 0.75, 1.95, rng, 5)
				b.sway = 0.0
			for q: Vector3 in [Vector3(0.82, 0.72, 0.6), Vector3(0.5, 0.66, 0.84), Vector3(0.84, 1.08, 0.44), Vector3(0.42, 1.12, 0.82)]:
				_durian(b, q, 0.085, 8)
			_durian(b, Vector3(0.24, 0.07, 0.82), 0.1, 12)
			# the fallen fruit split open: pale husk, golden flesh
			for s: float in [-1.0, 1.0]:
				var old := _in(b, 0.74 + s * 0.055, 0.0, 0.8 - s * 0.055, PI * 0.25 + (0.0 if s > 0.0 else PI))
				b.sph(0.085, 0.02, 0.055, 0, Props._g("8f8f3c"), MB.PEEL, Vector3(0.62, 0.62, 1.15), 6, 2, 0.3, 3)
				Models._w_disc(b, Vector3(-0.012, 0.075, 0), Vector3(-0.45, 1, 0).normalized(), 0.07, Color(0.93, 0.87, 0.68), MB.PEEL, 8)
				b.sph(0.032, -0.014, 0.085, 0.028, Color(0.98, 0.76, 0.2), MB.PEEL, Vector3(0.9, 0.6, 1.1), 5, 2)
				b.sph(0.032, -0.014, 0.085, -0.03, Color(0.98, 0.76, 0.2), MB.PEEL, Vector3(0.9, 0.6, 1.1), 5, 2)
				b.base = old
		3:   # mangosteen: dense dark cone, purple fruit with green caps
			b.lathe(_pts([0.09, 0, 0.055, 0.1, 0.045, 0.5]), 0.45, -0.02, 0.45, Props._g("5f4c3e"), MB.WOOD, 6, Vector3.ZERO, 0.4)
			var pal := _pal(0.35, 0.68, 0.82)
			var tiers := [[0.62, 0.36], [0.92, 0.32], [1.2, 0.23], [1.44, 0.13]]
			for q in 4:
				var c := Vector3(0.45, tiers[q][0], 0.45)
				var r: float = tiers[q][1]
				var rad := Vector3(r, 0.23, r)
				b.sway = 0.2
				Props._mass(b, c, rad, 40 - 8 * q, 0.17, pal, 0.42, 1.55, rng, 8)
				for k in [6, 5, 3, 0][q]:
					var p := _on_crown(c, rad, k, [6, 5, 3, 1][q])
					b.sph(0.052, p.x, p.y, p.z, Color(0.42, 0.07, 0.24), MB.PEEL, Vector3(1, 0.9, 1), 6, 2)
					b.cyl(0.0, 0.036, 0.02, p.x, p.y + 0.036, p.z, Props._g("b4d468"), MB.PEEL, 4)
				b.sway = 0.0
			b.cyl(0.13, 0.1, 0.04, 0.76, 0, 0.78, Color(0.82, 0.66, 0.4), MB.WEAVE, 9)   # picked fruit on a tray, one cut to show its white heart
			for k in 5:
				var a := TAU * k / 5.0
				b.sph(0.04, 0.76 + cos(a) * 0.065, 0.065, 0.78 + sin(a) * 0.065, Color(0.42, 0.07, 0.24), MB.PEEL, Vector3(1, 0.9, 1), 5, 2)
				b.cyl(0.0, 0.026, 0.016, 0.76 + cos(a) * 0.065, 0.095, 0.78 + sin(a) * 0.065, Props._g("9bbf5a"), MB.PEEL, 4)
			b.cyl(0.04, 0.03, 0.03, 0.76, 0.09, 0.78, Color(0.42, 0.08, 0.2), MB.PEEL, 7)
			b.sph(0.027, 0.76, 0.122, 0.78, Color(0.97, 0.94, 0.88), MB.PEEL, Vector3(1, 0.6, 1), 6, 2)
		4:   # banana clump with a prop under the heavy bunch and yam leaves at its feet
			b.at(0.45, 0, 0.45, 0.5, 0.86)
			Props.banana(b, rng)
			b.reset()
			b.at(0.45, 0, 0.45, 0.0, 1.0)
			b.sway = 0.4
			for k in 6:   # keladi
				var a := PI * 0.25 + (k - 2.5) * 0.42
				var o := Vector3(cos(a) * 0.34, 0, sin(a) * 0.34)
				var t := o + Vector3(cos(a) * 0.05, 0.12 + 0.05 * (k % 3), sin(a) * 0.05)
				_bar(b, o, t, 0.007, Props._g("7c4a5a"), 3, MB.PEEL)
				var d := Vector3(cos(a), -0.35, sin(a)).normalized()
				Props._leaf(b, t - d * 0.05, t + d * 0.13, Vector3(-sin(a), 0, cos(a)) * 0.066, Vector3(cos(a) * 0.4, 1, sin(a) * 0.4), Color(0.5, 0.1, 0.2) if k % 2 else Props._g("3f7a35"), Props._g("6fa548"), 0.3)
			b.reset()
		5:   # buluh kuning: golden culms striped with green, young shoots, ring of stones
			b.at(0.5, 0, 0.5, 0.3, 0.68)
			for i in 7:
				var a := TAU * i / 7.0 + rng.randf_range(-0.3, 0.3)
				var out := Vector3(cos(a), 0, sin(a))
				var o := out * rng.randf_range(0.05, 0.24)
				var h := rng.randf_range(1.9, 2.9)
				var bend := rng.randf_range(0.2, 0.5)
				var prev := o
				b.sway = 0.25
				for k in 5:
					var t := (k + 1) / 5.0
					var q := o + out * bend * t * t + Vector3.UP * h * (t - 0.1 * bend * t * t)
					var d := q - prev
					b.cyl(lerpf(0.034, 0.014, t), lerpf(0.04, 0.018, t), d.length(), prev.x, prev.y, prev.z, Props._g("d9b443") if (k + i) % 3 else Props._g("9aa84a"), MB.BAMBOO, 4, Quaternion(Vector3.UP, d.normalized()).get_euler(), 0.45)
					if k < 3:
						b.cyl(0.048 - 0.005 * k, 0.048 - 0.005 * k, 0.02, q.x, q.y - 0.01, q.z, Props._g("8a7a34"), MB.BAMBOO, 3)
					prev = q
				b.sway = 0.7
				for k in 5:
					var t := lerpf(0.45, 1.0, k / 4.0)
					var p := o + out * bend * t * t + Vector3.UP * h * (t - 0.1 * bend * t * t)
					var fa := a + rng.randf_range(-1.3, 1.3)
					for s in 4:
						var la := fa + (s - 1.5) * 0.6
						var d := Vector3(cos(la), rng.randf_range(-0.6, 0.05), sin(la)).normalized()
						var cc := Props._vary(Props._g("7fae3e").lerp(Props._g("c8dc6c"), k / 5.0), rng, 0.13)
						Props._leaf(b, p, p + d * rng.randf_range(0.28, 0.42), Vector3(-sin(la), 0, cos(la)) * 0.04, Vector3(d.x * 0.3, 1.0, d.z * 0.3), cc.darkened(0.25), cc, 0.35)
			b.reset()
			for q: Array in [[0.78, 0.6, 0.17], [0.62, 0.8, 0.13], [0.74, 0.74, 0.1]]:   # rebung
				b.lathe(_pts([0.032, 0, 0.034, float(q[2]) * 0.4, 0.002, q[2]]), q[0], 0, q[1], Props._g("a9824e"), MB.WOOD, 6, Vector3.ZERO, 0.3)
			for k in 5:
				var a := TAU * k / 5.0 + 0.2
				Props._boulder(b, 0.5 + cos(a) * 0.4, -0.02, 0.5 + sin(a) * 0.4, Vector3(0.09, 0.08, 0.08), Props._g("b3ab9c"), rng, 0.4, 5)
		_:   # pinang: two slim ringed palms with orange nuts, sirih climbing one of them
			for q: Array in [[0.32, 0.64, 2.0], [0.68, 0.36, 1.45]]:
				var h: float = q[2]
				var prev := 0.0
				for k in 5:
					var y := h * (k + 1) / 5.0
					b.cyl(0.03, 0.028 + (0.02 if k == 0 else 0.0), y - prev, q[0], prev, q[1], Props._g("b6ab98") if k % 2 else Props._g("9c9180"), MB.WOOD, 5, Vector3.ZERO, 0.15)
					prev = y
				b.lathe(_pts([0.034, 0, 0.044, 0.05, 0.026, 0.24]), q[0], h, q[1], Props._g("7fae4a"), MB.PEEL, 6)
				var top := Vector3(q[0], h + 0.2, q[1])
				b.sway = 0.6
				for i in 8:
					Props._feather(b, top, TAU * i / 8.0 + rng.randf_range(-0.15, 0.15), rng.randf_range(0.5, 0.6), 1.0 if i % 2 else 0.6, 1.0, 0.24, 6, Props._vary(Props._g("3f7d34"), rng), Props._vary(Props._g("8ebb48"), rng), 0.35)
				b.sway = 0.2
				for i in 2:   # branching strings of nuts under the crown
					var a := PI * 0.25 + (i - 0.5) * 1.1
					for k in 5:
						b.sph(0.03, q[0] + cos(a) * (0.05 + 0.02 * (k % 3)), h - 0.03 - 0.032 * k, q[1] + sin(a) * (0.05 + 0.02 * (k % 2)), Color(0.93, 0.46, 0.08) if k % 3 else Color(0.62, 0.6, 0.16), MB.PEEL, Vector3(1, 1.25, 1), 4, 2)
				b.sway = 0.0
			b.sway = 0.1
			for k in 18:   # sirih: heart-shaped leaves winding up
				var a := k * 1.1
				var d := Vector3(cos(a), 0, sin(a))
				var p := Vector3(0.68, 0.06 + k * 0.052, 0.36) + d * 0.045
				Props._leaf(b, p + Vector3(0, 0.03, 0), p + d * 0.07 - Vector3(0, 0.06, 0), Vector3(-d.z, 0, d.x) * 0.048, Vector3(d.x, 0.6, d.z), Props._g("3b7232"), Props._g("92c454"), 0.35)
			b.sway = 0.0
			b.cyl(0.1, 0.085, 0.025, 0.72, 0, 0.88, Color(0.82, 0.66, 0.4), MB.WEAVE, 8)
			for k in 4:
				b.sph(0.025, 0.72 + 0.04 * cos(k * 1.6), 0.035, 0.88 + 0.04 * sin(k * 1.6), Color(0.93, 0.46, 0.08), MB.PEEL, Vector3.ONE, 4, 2)

## Thorny durian hanging from (or lying at) p.
static func _durian(b: MB, p: Vector3, r: float, spikes: int) -> void:
	var c := Props._g("a3a243")
	b.sph(r * 0.86, p.x, p.y, p.z, c.darkened(0.15), MB.PEEL, Vector3(1, 1.2, 1), 6, 3)
	for k in spikes:
		var a := k * 2.4
		var y := 0.85 - 1.5 * (k + 0.5) / spikes
		var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
		var e := d * Vector3(1, 1.2, 1) * r * 0.78
		b.cyl(0.0, r * 0.3, r * 0.42, p.x + e.x, p.y + e.y, p.z + e.z, c.lightened(0.1), MB.PEEL, 3, Quaternion(Vector3.UP, d).get_euler(), 0.4)
	_bar(b, p + Vector3(0, r, 0), p + Vector3(0, r * 2.1, 0), 0.009, Props._g("7d6650"), 3, MB.WOOD)

## Great rain tree (2x2): buttressed trunk under a wide flat umbrella, ferns on its limbs, a round bench and hanging lamps.
static func pokok_hujan(b: MB, _variant := 0) -> void:
	var rng := _rng(260)
	var bark := Props._g("7d6853")
	_patch(b, 1.0, 0.008, 1.0, 0.62, Props._g("8a7a4e"), MB.EARTH, 16, 0.12, 3)
	b.at(1.0, 0, 1.0)
	b.lathe(_pts([0.24, 0, 0.16, 0.16, 0.12, 0.45, 0.13, 0.85]), 0, -0.03, 0, bark, MB.WOOD, 8, Vector3.ZERO, 0.45)
	for i in 5:
		b.extrude(_pts([0.05, 0, 0.36, 0, 0.12, 0.34]), 0.05, 0, -0.02, 0, bark, MB.WOOD, Vector3(0, -(0.35 + TAU * i / 5.0), 0), 0.4)
	var pal := _pal(0.27, 0.64, 1.0)
	for i in 8:
		var a := 0.3 + TAU * i / 8.0
		var rr := 0.66 if i % 2 else 0.56
		var c := Vector3(cos(a) * rr, 1.5 + 0.1 * (i % 2), sin(a) * rr)
		b.tube(PackedVector3Array([Vector3(0, 0.76, 0), Vector3(c.x * 0.5, 1.12, c.z * 0.5), c]), 0.066, bark, MB.WOOD, 5, 0.03, 0.4, false)
		b.sway = 0.35
		Props._mass(b, c, Vector3(0.42, 0.2, 0.42), 36, 0.24, pal, 1.25, 2.0, rng, 7)
		for k in 2:   # pink powder-puff blooms
			var q := _on_crown(c, Vector3(0.42, 0.2, 0.42), k * 2 + i, 5)
			_bloom(b, Vector3(c.x + (q.x - c.x) * 0.7, c.y + 0.19, c.z + (q.z - c.z) * 0.7), Vector3.UP, 0.05, Color(0.97, 0.9, 0.86), Color(0.93, 0.42, 0.55), 6, 0.3, 0.6)
		b.sway = 0.0
	b.sway = 0.35
	for q: Array in [[0.1, 1.82, 0.1, 0.46], [-0.3, 1.76, -0.25, 0.4]]:
		Props._mass(b, Vector3(q[0], q[1], q[2]), Vector3(q[3], 0.22, q[3]), 46, 0.24, pal, 1.25, 2.02, rng, 7)
	b.sway = 0.0
	for q: Array in [[0.27, 1.0, 0.18], [-0.12, 0.98, 0.32], [0.32, 0.98, -0.12]]:   # bird's-nest ferns
		var old := _in(b, q[0], q[1], q[2], 0.0, 0.5)
		b.sway = 0.3
		for k in 7:
			b.frond(0.42, 0.12, 0.7, 0, 0, 0, TAU * k / 7.0, 0.9, Props._g("4f8f3a"), Props._g("a4cc58"), true, 0.3)
		b.sway = 0.0
		b.base = old
	# round bench on stone feet
	b.torus(0.46, 0.05, 0, 0.17, 0, WL, MB.WOOD, 16, 4)
	for k in 8:
		var a := TAU * k / 8.0 + 0.2
		b.box(0.07, 0.15, 0.09, cos(a) * 0.46, 0, sin(a) * 0.46, STONEC, MB.STONE, Vector3(0, -a, 0))
	for q: Vector3 in [Vector3(0.6, 1.36, 0.36), Vector3(0.18, 1.3, 0.66), Vector3(0.72, 1.4, -0.2)]:
		_bar(b, q, q - Vector3(0, 0.18, 0), 0.004, WD, 3, MB.ROPE)
		Models._h_lantern(b, q.x, q.y - 0.14, q.z, 1.0, Color(1.0, 0.5, 0.14))
	b.reset()

# ---------- water ----------

static func _koi(b: MB, x: float, y: float, z: float, ry: float, c: Color, spot: Color, s := 1.0) -> void:
	var old := _in(b, x, y, z, ry, s)
	b.sph(0.038, 0, 0, 0, c, MB.GLAZE, Vector3(0.75, 0.4, 2.1), 6, 3)
	Props._leaf(b, Vector3(0, 0.008, -0.06), Vector3(0.02, 0.008, -0.135), Vector3(0.032, 0, 0), Vector3.UP, c, spot, 0.8)
	Props._leaf(b, Vector3(0, 0.019, 0.05), Vector3(0, 0.018, -0.005), Vector3(0.018, 0, 0), Vector3.UP, spot, spot, 0.5)
	for q: float in [-1.0, 1.0]:
		Props._leaf(b, Vector3(q * 0.02, 0.008, 0.03), Vector3(q * 0.062, 0.004, 0.005), Vector3(0, 0, 0.014), Vector3.UP, c, c.lightened(0.2), 0.6)
	b.base = old

## Water: 0 rock pool with a cascade, 1 stone basin filled from a bamboo spout, 2 tiered fountain bowl.
static func kolam(b: MB, variant := 0) -> void:
	var rng := _rng(300 + variant)
	match variant:
		0:
			_patch(b, 0.52, 0.012, 0.54, 0.48, Props._g("7d7a5c"), MB.STONE, 16, 0.1, 5)
			_patch(b, 0.56, 0.05, 0.6, 0.34, WATER, MB.PADDY, 16, 0.08, 6)
			var rock := Props._g("b5ac9d")
			for q: Array in [[0.26, 0.24, 0.2, 0.52], [0.5, 0.18, 0.16, 0.34], [0.18, 0.48, 0.15, 0.3], [0.72, 0.22, 0.12, 0.17], [0.88, 0.42, 0.09, 0.12], [0.92, 0.66, 0.08, 0.1], [0.84, 0.86, 0.09, 0.12], [0.6, 0.94, 0.08, 0.09], [0.36, 0.9, 0.09, 0.12], [0.18, 0.74, 0.1, 0.16]]:
				Props._boulder(b, q[0], -0.03, q[1], Vector3(q[2], q[3], q[2]), rock.darkened(rng.randf() * 0.15), rng, 0.6, 5)
			# water falling over the lip of the tall stone in two steps
			var fall := [PackedVector3Array([Vector3(0.36, 0.42, 0.24), Vector3(0.24, 0.42, 0.36)]), PackedVector3Array([Vector3(0.45, 0.39, 0.33), Vector3(0.33, 0.39, 0.45)]), PackedVector3Array([Vector3(0.485, 0.26, 0.365), Vector3(0.355, 0.26, 0.495)]), PackedVector3Array([Vector3(0.505, 0.055, 0.385), Vector3(0.365, 0.055, 0.525)])]
			Models._w_skin(b, fall, [Color(0.6, 0.8, 0.84), Color(0.8, 0.92, 0.94), Color(0.5, 0.74, 0.8), Color(0.86, 0.95, 0.96)], MB.PADDY, Vector3(0, 0, 0), Vector3(0, 0.3, 0))
			for k in 2:
				b.sph(0.042, 0.44 + 0.07 * k, 0.055, 0.48 - 0.07 * k, Color(0.9, 0.95, 0.95), MB.COL, Vector3(1, 0.6, 1), 5, 2)
			ModelsHall._ring(b, 0.6, 0.054, 0.64, 0.12, 0.13, 12, [Color(0.55, 0.76, 0.8)])
			ModelsHall._ring(b, 0.6, 0.054, 0.64, 0.19, 0.198, 12, [Color(0.42, 0.66, 0.72)])
			for q: Array in [[0.14, 0.28, 0.5], [0.62, 0.12, 0.42], [0.08, 0.62, 0.4]]:
				b.at(q[0], 0.02, q[1], rng.randf() * 3.0, q[2])
				Props.fern(b, rng)
			b.reset()
			_koi(b, 0.68, 0.056, 0.72, 0.8, Color(0.95, 0.4, 0.1), Color(0.97, 0.94, 0.9), 0.8)
			# a frog on the warm stone
			b.sph(0.03, 0.85, 0.12, 0.86, Props._g("7fb445"), MB.PEEL, Vector3(1, 0.75, 1.2), 6, 3)
			for s: float in [-1.0, 1.0]:
				b.sph(0.011, 0.85 + s * 0.014 + 0.01, 0.146, 0.87 - s * 0.012, Color(0.95, 0.9, 0.6), MB.COL, Vector3.ONE, 4, 2)
		1:   # kolah: mossy stone trough, water running from a split bamboo
			_patch(b, 0.5, 0.012, 0.5, 0.47, Color(0.72, 0.68, 0.58), MB.STONE, 14, 0.1, 8)
			b.lathe(_pts([0.24, 0, 0.27, 0.06, 0.29, 0.24, 0.29, 0.27, 0.23, 0.27, 0.21, 0.2]), 0.54, 0, 0.56, GRANITE.lightened(0.06), MB.PLASTER, 8, Vector3.ZERO, 0.4)
			b.cyl(0.225, 0.225, 0.004, 0.54, 0.235, 0.56, WATER, MB.PADDY, 10)
			for k in 8:   # lotus petals carved round the bowl
				var a := TAU * (k + 0.5) / 8.0
				var d := Vector3(cos(a), 0, sin(a))
				Models._w_poly(b, PackedVector3Array([Vector3(0.54, 0.05, 0.56) + d * 0.272, Vector3(0.54, 0.14, 0.56) + d * 0.29 + Vector3(-d.z, 0, d.x) * 0.07, Vector3(0.54, 0.22, 0.56) + d * 0.292, Vector3(0.54, 0.14, 0.56) + d * 0.29 - Vector3(-d.z, 0, d.x) * 0.07]), GRANITE.lightened(0.28), MB.DRESSED, d)
			var bam := Props._g("a9ad55")
			b.cyl(0.03, 0.034, 0.62, 0.24, 0, 0.24, bam, MB.BAMBOO, 6, Vector3.ZERO, 0.35)
			b.cyl(0.026, 0.026, 0.4, 0.17, 0.56, 0.17, bam.lightened(0.08), MB.BAMBOO, 6, Quaternion(Vector3.UP, Vector3(1, -0.22, 1).normalized()).get_euler())
			b.cyl(0.042, 0.042, 0.05, 0.24, 0.51, 0.24, Color(0.38, 0.25, 0.14), MB.ROPE, 6)
			b.tube(PackedVector3Array([Vector3(0.435, 0.485, 0.435), Vector3(0.475, 0.45, 0.475), Vector3(0.5, 0.36, 0.5), Vector3(0.51, 0.24, 0.51)]), 0.013, Color(0.72, 0.88, 0.92), MB.PADDY, 4, 0.018, 0.0, false)
			ModelsHall._ring(b, 0.515, 0.241, 0.515, 0.045, 0.056, 10, [Color(0.62, 0.8, 0.84)])
			ModelsHall._ring(b, 0.515, 0.241, 0.515, 0.09, 0.098, 10, [Color(0.42, 0.66, 0.72)])
			for k in 3:   # frangipani afloat
				_bloom(b, Vector3([0.66, 0.6, 0.44][k], 0.246, [0.56, 0.68, 0.68][k]), Vector3.UP, 0.035, Color(1.0, 0.78, 0.15), Color(0.97, 0.94, 0.88))
			# coconut dipper on the rim, jar at the side
			b.lathe(_pts([0.012, 0, 0.042, 0.02, 0.05, 0.05]), 0.72, 0.272, 0.74, Color(0.36, 0.22, 0.12), MB.WOOD, 7)
			_bar(b, Vector3(0.75, 0.31, 0.72), Vector3(0.9, 0.35, 0.6), 0.008, WL, 4)
			Props.jar(b, 0.86, 0.01, 0.3, Color(0.7, 0.38, 0.26))
			for q: Array in [[0.14, 0.4, 0.5], [0.42, 0.12, 0.45]]:
				b.at(q[0], 0, q[1], 0.6, q[2])
				Props.fern(b, rng)
			b.reset()
			Props._boulder(b, 0.14, -0.02, 0.68, Vector3(0.1, 0.12, 0.09), Props._g("b5ac9d"), rng, 0.7, 6)
		_:   # fountain: eight-sided pool faced with glazed tiles, two bowls and a gilded lotus
			b.cyl(0.47, 0.48, 0.035, 0.5, 0, 0.5, Color(0.8, 0.7, 0.53), MB.STONE, 8)
			b.lathe(_pts([0.43, 0, 0.42, 0.03, 0.4, 0.04, 0.4, 0.15, 0.43, 0.165, 0.43, 0.19, 0.35, 0.19, 0.35, 0.12]), 0.5, 0.035, 0.5, LIME, MB.PLASTER, 8, Vector3.ZERO, 0.2)
			for k in 8:
				var a := TAU * (k + 0.5) / 8.0
				var old := _in(b, 0.5 + cos(a) * 0.4 * 0.924, 0.075, 0.5 + sin(a) * 0.4 * 0.924, PI * 0.5 - a)
				for q in 3:
					Models._h_card(b, 0.086, 0.086, (q - 1) * 0.093, 0.01, 0.006, [Color(0.12, 0.42, 0.5), Color(0.92, 0.8, 0.46)][(k + q) % 2], MB.GLAZE)
				b.base = old
			b.cyl(0.35, 0.35, 0.004, 0.5, 0.185, 0.5, WATER, MB.PADDY, 12)
			b.lathe(_pts([0.1, 0, 0.06, 0.05, 0.05, 0.16, 0.08, 0.19, 0.22, 0.25, 0.24, 0.28, 0.2, 0.28, 0.18, 0.26]), 0.5, 0.17, 0.5, LIME, MB.PLASTER, 12, Vector3.ZERO, 0.3)
			b.cyl(0.2, 0.2, 0.004, 0.5, 0.437, 0.5, Color(0.26, 0.58, 0.64), MB.PADDY, 12)
			b.lathe(_pts([0.045, 0, 0.03, 0.08, 0.1, 0.13, 0.11, 0.15, 0.085, 0.15]), 0.5, 0.43, 0.5, LIME, MB.PLASTER, 10, Vector3.ZERO, 0.3)
			b.lathe(_pts([0.03, 0, 0.055, 0.04, 0.035, 0.08, 0.0, 0.13]), 0.5, 0.57, 0.5, GOLD, MB.GOLD, 8)
			for k in 8:   # jets falling from bowl to pool
				var a := TAU * k / 8.0
				var d := Vector3(cos(a), 0, sin(a))
				var o := Vector3(0.5, 0, 0.5)
				b.tube(PackedVector3Array([o + d * 0.23 + Vector3(0, 0.445, 0), o + d * 0.28 + Vector3(0, 0.42, 0), o + d * 0.305 + Vector3(0, 0.19, 0)]), 0.012, Color(0.78, 0.9, 0.93), MB.PADDY, 3, 0.017, 0.0, false)
				if k % 2 == 0:
					b.tube(PackedVector3Array([o + d * 0.1 + Vector3(0, 0.585, 0), o + d * 0.13 + Vector3(0, 0.56, 0), o + d * 0.145 + Vector3(0, 0.44, 0)]), 0.008, Color(0.78, 0.9, 0.93), MB.PADDY, 3, 0.009, 0.0, false)

## Lotus pond (2x2): stone-ringed water with koi, lilies, reeds, a stone lantern and a plank landing.
static func kolam_teratai(b: MB, _variant := 0) -> void:
	var rng := _rng(340)
	_patch(b, 1.0, 0.01, 1.0, 0.98, Props._g("8d9a5e"), MB.TURF, 20, 0.06, 2)
	_patch(b, 1.0, 0.045, 1.02, 0.84, WATER, MB.PADDY, 20, 0.05, 11)
	var rock := Props._g("bdb4a4")
	for k in 22:
		var a := TAU * k / 22.0
		if absf(a - 3.75) < 0.36:   # room for the landing
			continue
		var r := 0.85 + 0.03 * Models._w_h(k, 12)
		var s := 0.085 + 0.06 * Models._w_h(k, 13)
		Props._boulder(b, 1.0 + cos(a) * r, -0.03, 1.02 + sin(a) * r * 0.98, Vector3(s, s * 0.95, s * 0.9), rock.darkened(0.18 * Models._w_h(k, 14)), rng, 0.5, 5)
	# lilies on the water, tall lotus at the back
	for q: Array in [[1.28, 1.42, 1.0], [0.6, 1.36, 0.8]]:
		b.at(q[0], 0.052, q[1], rng.randf() * 6.0, q[2])
		Props.lotus(b, rng)
	b.reset()
	_lotus(b, 1.32, 0.05, 0.66, 0.38, rng)
	for q: Array in [[0.98, 1.14, 0.6, 0], [1.16, 1.02, 2.4, 1], [0.86, 1.4, 1.9, 2], [1.02, 1.62, -1.2, 3], [1.52, 1.12, 3.6, 0], [0.74, 1.06, -0.4, 1]]:
		_koi(b, q[0], 0.052, q[1], q[2], [Color(0.96, 0.4, 0.08), Color(0.97, 0.94, 0.9), Color(0.98, 0.7, 0.16), Color(0.95, 0.3, 0.12)][q[3]], [Color(0.97, 0.94, 0.9), Color(0.9, 0.22, 0.08), Color(0.97, 0.94, 0.9), Color(0.2, 0.16, 0.16)][q[3]], 1.25)
	# plank landing with a stone lantern beside it
	var old := _in(b, 0.36, 0, 0.42, -PI * 0.25)
	for s: float in [-0.13, 0.13]:
		for x: float in [-0.1, 0.42]:
			b.cyl(0.026, 0.03, 0.2 if x > 0.0 else 0.15, x, 0, s, WD, MB.WOOD, 6)
	Models._w_planks(b, -0.16, 0.46, -0.17, 0.17, 0.15, 6, false, WL, 0.03, 0.03)
	b.base = old
	old = _in(b, 1.72, 0, 0.3, 0.0, 1.35)
	b.cyl(0.13, 0.14, 0.05, 0, 0, 0, GRANITE, MB.STONE, 7)
	Props.stone_lantern(b, 0, 0.04, 0)
	b.base = old
	for q: Array in [[0.22, 0.98, 0.7], [0.78, 0.2, 0.75], [1.84, 1.1, 0.5]]:
		b.at(q[0], 0.0, q[1], rng.randf() * 3.0, q[2])
		Props.reeds(b, rng)
	b.at(0.24, 0, 1.66, 0, 0.8)
	Props.fern(b, rng)
	b.at(1.72, 0, 1.74, 1.0, 0.7)
	Props.bush(b, rng, Color(0.96, 0.5, 0.62))
	b.reset()

# ---------- little plots ----------

## Soil ridge for planting, running along x.
static func _ridge(b: MB, x0: float, x1: float, z: float, w := 0.17, h := 0.055, y := 0.0) -> void:
	b.extrude(_pts([-w * 0.5, 0, w * 0.5, 0, w * 0.24, h, -w * 0.24, h]), x1 - x0, (x0 + x1) * 0.5, y, z, SOIL.lightened(0.06), MB.EARTH, Vector3(0, PI * 0.5, 0), 0.35)

## Little plots: 0 herbs, 1 vegetables with a scarecrow, 2 sugar cane, 3 pepper on poles.
static func kebun_mini(b: MB, variant := 0) -> void:
	var rng := _rng(400 + variant)
	match variant:
		0:   # herbs in a split-bamboo frame: lemongrass, pandan, turmeric, chilli, basil
			_bed(b, 0.94, 0.94, 0.09, Color(0.62, 0.48, 0.28), MB.WOOD, 0.045)
			for k in 2:   # dividers
				b.box(0.84, 0.05, 0.025, 0.5, 0.08, 0.5, WM, MB.WOOD, Vector3(0, PI * 0.5 * k, 0))
			b.sway = 0.4
			for q: Array in [[0.2, 0.22], [0.38, 0.32], [0.24, 0.4]]:   # serai
				for k in 11:
					var a := k * 2.4
					var d := Vector3(cos(a), 0, sin(a))
					var o := Vector3(q[0], 0.1, q[1]) + d * 0.02
					Props._leaf(b, o, o + d * rng.randf_range(0.06, 0.16) + Vector3.UP * rng.randf_range(0.22, 0.34), Vector3(-d.z, 0, d.x) * 0.012, Vector3(d.x * 0.4, 1, d.z * 0.4), Props._g("8f9f5a"), Props._vary(Props._g("b8cf74"), rng), 0.35)
			b.at(0.72, 0.08, 0.28, 0.4, 0.55)
			Props.pandan(b, rng)
			b.reset()
			b.sway = 0.3
			for k in 9:   # kunyit: broad upright leaves, one white cone of bracts
				var a := k * 2.4
				b.frond(0.27, 0.09, 0.3, 0.27 + 0.07 * cos(a), 0.09, 0.72 + 0.07 * sin(a), a, 1.15, Props._g("4a8a38"), Props._g("a9d060"), true, 0.4)
			b.sway = 0.15
			for q: Array in [[0.64, 0.64], [0.82, 0.68], [0.68, 0.84], [0.84, 0.86]]:   # cili
				Props._mass(b, Vector3(q[0], 0.2, q[1]), Vector3(0.09, 0.09, 0.09), 13, 0.075, _pal(0.3), 0.08, 0.32, rng, 5)
				for k in 4:
					var a := k * 1.7 + 0.2
					b.cyl(0.0, 0.013, 0.06, float(q[0]) + cos(a) * 0.092, 0.2 + 0.03 * (k % 2), float(q[1]) + sin(a) * 0.092, Color(0.9, 0.1, 0.05) if k % 3 else Color(0.55, 0.72, 0.2), MB.PEEL, 4, Vector3(PI, 0, 0))
			b.sway = 0.0
		1:   # rows of greens watched by a scarecrow in a batik shirt
			_patch(b, 0.5, 0.008, 0.5, 0.52, SOIL.lightened(0.12), MB.EARTH, 16, 0.08, 12)
			for k in 3:
				_ridge(b, 0.08, 0.92, 0.42 + 0.22 * k)
			for i in 5:
				var x := 0.16 + 0.17 * i
				b.sway = 0.15
				for k in 6:   # kangkung and sawi: loose rosettes
					var a := TAU * k / 6.0 + i
					var d := Vector3(cos(a), 0, sin(a))
					Props._leaf(b, Vector3(x, 0.05, 0.42), Vector3(x, 0.12, 0.42) + d * 0.075, Vector3(-d.z, 0, d.x) * 0.034, Vector3(d.x * 0.4, 1, d.z * 0.4), Props._g("cfe0a0"), Props._g("6da844"), 0.65)
				b.sph(0.058, x + 0.03, 0.075, 0.64, Props._g("9cc664") if i % 2 else Props._g("a6d070"), MB.PEEL, Vector3(1, 0.85, 1), 6, 3, 0.25, i, 0.45)   # cabbages
				b.sway = 0.0
				if i < 4:   # labu: pumpkins and a gourd vine
					b.sph(0.056, x + 0.05, 0.075, 0.87, [Color(0.9, 0.5, 0.12), Color(0.35, 0.5, 0.2)][i % 2], MB.PEEL, Vector3(1.1, 0.78, 1.1), 7, 4, 0.12, i)
					b.cyl(0.006, 0.012, 0.03, x + 0.05, 0.11, 0.87, Props._g("6f8f3f"), MB.PEEL, 4)
			_scarecrow(b, 0.4, 0.2)
		2:   # tebu: jointed purple-green canes with long arching leaves, a cut bundle in front
			_patch(b, 0.48, 0.008, 0.48, 0.48, SOIL.lightened(0.05), MB.EARTH, 14, 0.1, 13)
			for k in 10:
				var a := k * 2.4
				var rr := 0.075 * sqrt(k + 0.4)
				var o := Vector3(0.42 + cos(a) * rr, 0, 0.42 + sin(a) * rr)
				var h := rng.randf_range(0.85, 1.15)
				var lean := Vector3(cos(a), 0, sin(a)) * 0.1
				b.sway = 0.2
				for q in 4:
					var p := o + lean * (q / 4.0) + Vector3(0, h * q / 4.0, 0)
					b.cyl(0.022, 0.026, h / 4.0 + 0.004, p.x, p.y, p.z, Props._g("8a5a6a") if (q + k) % 3 == 0 else Props._g("a5a24e"), MB.BAMBOO, 4, Vector3(lean.z * 0.9, 0, -lean.x * 0.9), 0.45)
				b.sway = 0.7
				var top := o + lean + Vector3(0, h, 0)
				for q in 6:
					var la := a + q * 1.05
					var d := Vector3(cos(la), 0, sin(la))
					var m := top + d * 0.13 + Vector3(0, 0.2 - 0.02 * q, 0)
					var c := Props._vary(Props._g("8fbb4e"), rng, 0.12)
					Props._leaf(b, top - Vector3(0, 0.03 * q, 0), m + d * 0.02, Vector3(-d.z, 0, d.x) * 0.022, Vector3(d.x * 0.3, 1, d.z * 0.3), c.darkened(0.3), c, 0.5)
					Props._leaf(b, m - d * 0.02, m + d * 0.2 - Vector3(0, 0.12, 0), Vector3(-d.z, 0, d.x) * 0.02, Vector3(d.x * 0.6, 1, d.z * 0.6), c, c.lightened(0.15), 0.2)
			b.sway = 0.0
			for k in 6:   # cut canes tied in a bundle
				var y := 0.028 + 0.042 * floorf(k / 3.0)
				var z := 0.84 + 0.042 * (k % 3) + 0.02 * floorf(k / 3.0)
				b.cyl(0.022, 0.022, 0.6 - 0.05 * (k % 2), 0.36 + 0.02 * k, y, z, Props._g("a5a24e") if k % 2 else Props._g("8a5a6a"), MB.BAMBOO, 5, Vector3(0, 0, -PI * 0.5), 0.1)
				Models._w_disc(b, Vector3(0.965 + 0.02 * k - 0.05 * (k % 2) + 0.0, y, z), Vector3.RIGHT, 0.018, Color(0.93, 0.9, 0.68), MB.WOOD, 5)
			for x: float in [0.52, 0.8]:
				b.box(0.025, 0.09, 0.15, x, 0.0, 0.888, Color(0.38, 0.25, 0.14), MB.WOOD)
		_:   # lada hitam: four vines on ironwood posts, peppercorns drying on a mat
			_patch(b, 0.5, 0.008, 0.5, 0.5, SOIL.lightened(0.08), MB.EARTH, 14, 0.08, 14)
			for k in 5:
				var p := Vector2([0.2, 0.52, 0.82, 0.22, 0.52][k], [0.2, 0.22, 0.24, 0.54, 0.54][k])
				b.cyl(0.07, 0.11, 0.05, p.x, 0, p.y, SOIL, MB.EARTH, 7)
				Models._w_vine(b, p.x, p.y, [0.88, 0.8, 0.72, 0.78, 0.7][k], k * 3 + 1)
			ModelsBorneo._mat(b, 0.7, 0.012, 0.8, 0.44, 0.26, Color(0.84, 0.74, 0.5), Color(0.6, 0.2, 0.14))
			var fine := b.mark()
			b.cyl(0.1, 0.11, 0.012, 0.64, 0.03, 0.8, Color(0.13, 0.1, 0.08), MB.EARTH, 9)
			b.cyl(0.06, 0.07, 0.012, 0.82, 0.03, 0.8, Color(0.75, 0.16, 0.08), MB.EARTH, 8)
			b.pattern(fine, 2.0)
			Props.basket(b, 0.24, 0, 0.84, Color(0.36, 0.52, 0.16))

## Orang-orang: straw man in a batik shirt and terendak hat, arms spread, a dove on one of them.
static func _scarecrow(b: MB, x: float, z: float) -> void:
	var old := _in(b, x, 0, z, PI * 0.2)
	_bar(b, Vector3(0, 0, 0), Vector3(0, 0.66, 0), 0.016, WM, 5)
	_bar(b, Vector3(-0.27, 0.47, 0), Vector3(0.27, 0.49, 0), 0.013, WM, 5)
	b.sway = 0.12
	Models._h_loft(b, 0.2, 0.11, 0.15, 0.09, 0.26, 0, 0.26, 0, Color(0.72, 0.2, 0.18), MB.CHECK)
	for s: float in [-1.0, 1.0]:
		b.cyl(0.048, 0.034, 0.17, s * 0.05, 0.485, 0, Color(0.72, 0.2, 0.18), MB.CHECK, 6, Vector3(0, 0, -s * PI * 0.5))
		for k in 3:   # straw fingers
			_bar(b, Vector3(s * 0.21, 0.485, 0), Vector3(s * 0.28, 0.46 + 0.025 * k, 0.02 * (k - 1)), 0.006, Color(0.9, 0.76, 0.4), 3, MB.THATCH)
	Models._h_loft(b, 0.24, 0.14, 0.17, 0.1, 0.16, 0, 0.13, 0, Color(0.16, 0.36, 0.5), MB.COTTON)
	b.sway = 0.0
	b.sph(0.068, 0, 0.61, 0, Color(0.88, 0.76, 0.5), MB.PANDAN, Vector3(1, 1.05, 1), 7, 5)
	for s: float in [-1.0, 1.0]:
		b.box(0.014, 0.016, 0.008, s * 0.026, 0.61, 0.064, Color(0.14, 0.1, 0.08))
	b.box(0.04, 0.008, 0.008, 0, 0.58, 0.062, Color(0.6, 0.16, 0.1))
	Models._w_hat(b, 0, 0.645, 0, 0.135)
	_dove(b, 0.24, 0.5, 0, 0.6, Color(0.66, 0.58, 0.54), 0.8)
	b.base = old

## Dove sitting at (x, y, z), looking along +z turned by ry.
static func _dove(b: MB, x: float, y: float, z: float, ry: float, c: Color, s := 1.0) -> void:
	var old := _in(b, x, y, z, ry, s)
	var fine := b.mark()
	b.sph(0.034, 0, 0.034, 0, c, MB.FEATHER, Vector3(0.8, 0.85, 1.35), 5, 3)
	b.sph(0.019, 0, 0.072, 0.032, c.lightened(0.12), MB.FEATHER, Vector3.ONE, 5, 2)
	b.pattern(fine, 3.0, false, true)
	b.cyl(0.0, 0.006, 0.018, 0, 0.071, 0.047, Color(0.3, 0.24, 0.2), MB.COL, 3, Vector3(PI * 0.5, 0, 0))
	Props._leaf(b, Vector3(0, 0.036, -0.03), Vector3(0, 0.02, -0.105), Vector3(0.018, 0, 0), Vector3.UP, c.darkened(0.2), c.darkened(0.35), 0.8)
	b.base = old

# ---------- potted plants ----------

## Pots: 0 lady palm in a porcelain jar, 1 crotons in terracotta, 2 kumquat in fruit, 3 jade-green jar of pink frangipani.
static func pasu(b: MB, variant := 0) -> void:
	var rng := _rng(450 + variant)
	match variant:
		0:
			b.cyl(0.2, 0.21, 0.06, 0.5, 0, 0.5, Color(0.42, 0.16, 0.1), MB.WOOD, 8)
			b.lathe(_pts([0.1, 0, 0.17, 0.1, 0.19, 0.21, 0.14, 0.31, 0.16, 0.35, 0.135, 0.35, 0.12, 0.31]), 0.5, 0.06, 0.5, Color(0.93, 0.94, 0.95), MB.GLAZE, 12)
			b.cyl(0.125, 0.125, 0.004, 0.5, 0.38, 0.5, SOIL, MB.EARTH, 8)
			for k in 7:
				var a := k * 2.4
				var h := 0.42 + 0.075 * k
				var o := Vector3(0.5, 0.38, 0.5) + Vector3(cos(a), 0, sin(a)) * 0.05
				var t := Vector3(0.5 + cos(a) * 0.14, 0.38 + h * 0.62, 0.5 + sin(a) * 0.14)
				_bar(b, o, t, 0.009, Props._g("6f7f3a"), 3, MB.WOOD)
				b.sway = 0.4
				for q in 8:   # fan of narrow fingers
					var la := a + (q - 3.5) * 0.42
					var d := Vector3(cos(la), 0.12, sin(la)).normalized()
					var c := Props._vary(Props._g("6aa244"), rng, 0.12)
					Props._leaf(b, t, t + d * 0.21 - Vector3(0, 0.06, 0), Vector3(-sin(la), 0, cos(la)) * 0.026, Vector3(d.x * 0.4, 1, d.z * 0.4), c.darkened(0.35), c, 0.5)
				b.sway = 0.0
		1:
			for q: Array in [[0.34, 0.36, 1.0], [0.7, 0.42, 0.8], [0.48, 0.74, 0.72]]:
				var old := _in(b, q[0], 0, q[1], float(q[2]) * 4.0, q[2])
				b.lathe(_pts([0.09, 0, 0.12, 0.13, 0.15, 0.19, 0.15, 0.22, 0.125, 0.22]), 0, 0, 0, Color(0.72, 0.38, 0.25), MB.CLAY, 9, Vector3.ZERO, 0.35)
				b.torus(0.125, 0.009, 0, 0.12, 0, Color(0.55, 0.26, 0.17), MB.CLAY, 9, 3)
				b.cyl(0.13, 0.13, 0.004, 0, 0.205, 0, SOIL, MB.EARTH, 8)
				b.sway = 0.2
				for k in 24:   # puding: leaves of green, gold and crimson
					var a := k * 2.4
					var t := k / 24.0
					var d := Vector3(cos(a), 0.35 + t, sin(a)).normalized()
					var o := Vector3(0, 0.24 + 0.24 * t, 0)
					var c: Color = [Color(0.72, 0.12, 0.1), Color(0.93, 0.68, 0.14), Color(0.28, 0.46, 0.14), Color(0.86, 0.34, 0.1)][(k + int(float(q[2]) * 10.0)) % 4]
					Props._leaf(b, o + d * 0.03, o + d * 0.24, Vector3(-sin(a), 0, cos(a)) * 0.05, Vector3(d.x, 1, d.z), Props._g("35602a"), c, 0.55)
				b.sway = 0.0
				b.base = old
		2:
			b.box(0.46, 0.05, 0.46, 0.5, 0, 0.5, Color(0.5, 0.14, 0.1), MB.WOOD)
			b.lathe(_pts([0.15, 0, 0.19, 0.08, 0.2, 0.2, 0.22, 0.22, 0.22, 0.25, 0.18, 0.25]), 0.5, 0.05, 0.5, Color(0.74, 0.12, 0.08), MB.GLAZE, 10)
			for a: float in [0.0, PI * 0.5]:   # gilt characters on the seen faces
				var old := _in(b, 0.5, 0, 0.5, a)
				ModelsBorneo._dia(b, 0, 0.17, 0.206, 0.13, 0.13, GOLD, MB.GOLD)
				ModelsBorneo._dia(b, 0, 0.17, 0.211, 0.075, 0.075, Color(0.74, 0.12, 0.08), MB.SILK)
				b.base = old
			b.cyl(0.19, 0.19, 0.004, 0.5, 0.285, 0.5, SOIL, MB.EARTH, 9)
			b.cyl(0.02, 0.032, 0.18, 0.5, 0.28, 0.5, Props._g("7d6650"), MB.WOOD, 5)
			b.sway = 0.15
			for q: Array in [[0.56, 0.26], [0.78, 0.21], [0.96, 0.13]]:
				var c := Vector3(0.5, q[0], 0.5)
				var rad := Vector3(q[1], 0.15, q[1])
				Props._mass(b, c, rad, 26, 0.11, _pal(0.31), 0.4, 1.1, rng, 7)
				for k in int(float(q[1]) * 38.0):
					var a := k * 2.4
					var y := 0.6 - 0.9 * Models._w_h(k, 77)
					var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
					var p := c + d * rad * 1.1
					b.sph(0.032, p.x, p.y, p.z, Color(0.99, 0.55, 0.05), MB.PEEL, Vector3.ONE, 5, 2)
			b.sway = 0.2
			for k in 4:   # red ribbons
				var a := PI * 0.25 + (k - 1.5) * 0.7
				var p := Vector3(0.5 + cos(a) * 0.27, 0.6, 0.5 + sin(a) * 0.27)
				Props._leaf(b, p, p - Vector3(0, 0.15, 0), Vector3(-sin(a), 0, cos(a)) * 0.018, Vector3(cos(a), 0.3, sin(a)), Color(0.85, 0.06, 0.05), Color(0.9, 0.1, 0.07), 0.5)
			b.sway = 0.0
		_:
			b.cyl(0.27, 0.28, 0.035, 0.5, 0, 0.5, STONEC, MB.STONE, 10)
			b.lathe(_pts([0.11, 0, 0.2, 0.1, 0.23, 0.2, 0.17, 0.29, 0.19, 0.32, 0.15, 0.32]), 0.5, 0.035, 0.5, Color(0.42, 0.62, 0.48), MB.GLAZE, 12)
			b.torus(0.222, 0.01, 0.5, 0.24, 0.5, Color(0.6, 0.76, 0.6), MB.GLAZE, 12, 3)
			b.cyl(0.15, 0.15, 0.004, 0.5, 0.345, 0.5, SOIL, MB.EARTH, 8)
			_frangipani(b, Vector3(0.5, 0.34, 0.5), 0.72, rng, Color(0.94, 0.42, 0.52), 7)

# ---------- lamps ----------

## Lamp posts: 0 Malay, 1 Chinese, 2 Indian, 3 Kadazan-Dusun, 4 Iban.
static func lampu(b: MB, variant := 0) -> void:
	match variant:
		0:   # carved post, curling bracket and a big pierced brass lamp
			b.box(0.24, 0.06, 0.24, 0.5, 0, 0.5, STONEC, MB.STONE)
			b.box(0.15, 0.07, 0.15, 0.5, 0.06, 0.5, WD, MB.WOOD)
			b.lathe(_pts([0.055, 0, 0.034, 0.06, 0.03, 0.3, 0.048, 0.34, 0.026, 0.39, 0.024, 0.78, 0.045, 0.82, 0.03, 0.88]), 0.5, 0.13, 0.5, Color(0.46, 0.28, 0.17), MB.WOOD, 8)
			Models._w_bud(b, 0.5, 1.0, 0.5, 0.9)
			var old := _in(b, 0.5, 0, 0.5, PI * 0.25)   # local x runs across the screen
			for s: float in [-1.0, 1.0]:
				b.tube(PackedVector3Array([Vector3(0, 0.72, 0), Vector3(s * 0.08, 0.86, 0), Vector3(s * 0.2, 0.9, 0), Vector3(s * 0.27, 0.84, 0), Vector3(s * 0.22, 0.8, 0)]), 0.013, GOLD.darkened(0.1), MB.GOLD, 4, 0.008)
				_brasslamp(b, s * 0.21, 0.88, 0, 1.25)
			b.base = old
			for a: float in [0.0, PI * 0.5]:
				var o2 := _in(b, 0.5, 0.06, 0.5, a)
				Models._h_card(b, 0.13, 0.055, 0, 0.008, 0.079, GOLD, MB.CARVE, 1.8)
				b.base = o2
		1:   # red pole, swept bracket under a tiny tiled roof, strings of lanterns
			b.lathe(_pts([0.15, 0, 0.15, 0.04, 0.1, 0.06, 0.12, 0.1, 0.07, 0.13]), 0.5, 0, 0.5, GRANITE.lightened(0.1), MB.DRESSED, 6)
			b.cyl(0.026, 0.03, 0.98, 0.5, 0.12, 0.5, Color(0.72, 0.1, 0.07), MB.WOOD, 6)
			b.cyl(0.036, 0.036, 0.03, 0.5, 0.86, 0.5, GOLD, MB.GOLD, 8)
			var old := _in(b, 0.5, 0, 0.5, PI * 0.25)   # local x runs across the screen
			b.box(0.62, 0.032, 0.036, 0, 0.98, 0, Color(0.72, 0.1, 0.07), MB.WOOD)
			for s: float in [-1.0, 1.0]:
				b.tube(PackedVector3Array([Vector3(s * 0.03, 0.84, 0), Vector3(s * 0.1, 0.93, 0), Vector3(s * 0.2, 0.98, 0)]), 0.012, Color(0.12, 0.46, 0.36), MB.WOOD, 4)
				b.box(0.03, 0.04, 0.045, s * 0.31, 0.976, 0, GOLD, MB.GOLD)
			b.roof(0.72, 0.13, 0.3, 0, 1.04, 0, Color(0.14, 0.46, 0.34), false, 0.35, 0.07, 0.03, 0.025, MB.TILE, true, Color(0.72, 0.1, 0.07), 0.04)
			b.tube(PackedVector3Array([Vector3(-0.38, 1.27, 0), Vector3(-0.2, 1.185, 0), Vector3(0.2, 1.185, 0), Vector3(0.38, 1.27, 0)]), 0.018, LIME, MB.LIMEWASH, 4)
			for s: float in [-1.0, 1.0]:
				_redlantern(b, s * 0.225, 0.98, 0.0, 1.5)
				_redlantern(b, s * 0.225, 0.72, 0.0, 1.0)
			b.base = old
		2:   # deepa stambham: tiers of brass saucers ringed with flames, a peacock-blue foot, marigold garland
			b.cyl(0.3, 0.32, 0.05, 0.5, 0, 0.5, Color(0.66, 0.25, 0.17), MB.LIMEWASH, 8)
			b.lathe(_pts([0.22, 0, 0.17, 0.05, 0.12, 0.08, 0.14, 0.13, 0.07, 0.17]), 0.5, 0.05, 0.5, GOLD.darkened(0.05), MB.GOLD, 10)
			b.lathe(_pts([0.045, 0, 0.03, 0.05, 0.028, 0.86, 0.05, 0.9, 0.0, 1.06]), 0.5, 0.2, 0.5, GOLD.darkened(0.08), MB.GOLD, 8)
			for k in 4:
				var y := 0.42 + 0.2 * k
				var r := 0.2 - 0.037 * k
				b.lathe(_pts([0.03, 0, r * 0.7, 0.025, r, 0.05, r * 0.92, 0.05, 0.03, 0.035]), 0.5, y, 0.5, GOLD, MB.GOLD, 8)
				var n := 7 - k
				for q in n:
					var a := TAU * q / n + 0.35 * k + PI * 0.25
					b.lathe(_pts([0.012, 0, 0.017, 0.02, 0.0, 0.07]), 0.5 + cos(a) * r * 0.92, y + 0.04, 0.5 + sin(a) * r * 0.92, Color(1.0, 0.56, 0.12), MB.FIRE, 3)
			for k in 4:
				var a := PI * 0.25 + (k - 1.5) * PI * 0.5
				var c := a + PI * 0.5
				Models._c_garland(b, Vector3(0.5 + cos(a) * 0.19, 0.16, 0.5 + sin(a) * 0.19), Vector3(0.5 + cos(c) * 0.19, 0.16, 0.5 + sin(c) * 0.19), 0.03, 4, 0.02)
			for k in 8:   # lotus of rice flour round the foot
				var a := TAU * k / 8.0
				var d := Vector3(cos(a), 0, sin(a))
				Models._w_poly(b, PackedVector3Array([Vector3(0.5, 0.01, 0.5) + d * 0.32, Vector3(0.5, 0.01, 0.5) + d * 0.39 + Vector3(-d.z, 0, d.x) * 0.06, Vector3(0.5, 0.01, 0.5) + d * 0.47, Vector3(0.5, 0.01, 0.5) + d * 0.39 - Vector3(-d.z, 0, d.x) * 0.06]), Color(0.96, 0.94, 0.88), MB.EARTH, Vector3.UP)
		3:   # three bamboo torches bound in a tripod, rattan rings, black-gold-red sash
			for q: Array in [[0.0, 1.02], [2.1, 0.84], [4.2, 0.7]]:
				var a := float(q[0]) + 0.5
				var h: float = q[1]
				var foot := Vector3(0.5 - cos(a) * 0.13, 0, 0.5 - sin(a) * 0.13)
				var top := Vector3(0.5 + cos(a) * 0.14, h, 0.5 + sin(a) * 0.14)
				var d := top - foot
				var rot := Quaternion(Vector3.UP, d.normalized()).get_euler()
				b.cyl(0.034, 0.03, d.length(), foot.x, 0, foot.z, Props._g("b9ad58"), MB.BAMBOO, 7, rot, 0.35)
				for k in 4:
					var p := foot.lerp(top, 0.2 + 0.22 * k)
					b.cyl(0.039, 0.039, 0.014, p.x, p.y, p.z, Props._g("80763a"), MB.ROPE, 7, rot)
				b.cyl(0.046, 0.036, 0.07, top.x, top.y - 0.03, top.z, Color(0.2, 0.15, 0.12), MB.ROPE, 7, rot)
				Models._w_flame(b, top.x, h + 0.03, top.z, 0.85)
			b.cyl(0.075, 0.075, 0.09, 0.5, 0.36, 0.5, Color(0.13, 0.1, 0.1), MB.COTTON, 8)
			b.cyl(0.078, 0.078, 0.02, 0.5, 0.37, 0.5, GOLD, MB.COTTON, 8)
			b.cyl(0.078, 0.078, 0.02, 0.5, 0.415, 0.5, Color(0.74, 0.12, 0.08), MB.COTTON, 8)
			for k in 7:
				var a := TAU * k / 7.0 + 0.2
				Props._boulder(b, 0.5 + cos(a) * 0.23, -0.02, 0.5 + sin(a) * 0.23, Vector3(0.075, 0.08, 0.07), Props._g("b5ac9d"), _rng(k + 3), 0.3, 5)
		_:   # ironwood post cut with scrolls, a hornbill bracket and a lamp in its bill
			b.cyl(0.17, 0.19, 0.05, 0.5, 0, 0.5, GRANITE, MB.STONE, 8)
			ModelsBorneo._pole(b, 0.5, 0.5, 0.04, 0.86, 0.066, 2)
			var old := _in(b, 0.5, 0.9, 0.5, PI * 0.25)
			b.box(0.15, 0.03, 0.15, 0, 0, 0, Color(0.93, 0.7, 0.16), MB.WOOD)
			var red := Color(0.74, 0.14, 0.09)
			ModelsBorneo._swell(b, _pts([-0.12, 0.05, 0.0, 0.1, 0.08, 0.17, 0.17, 0.2]), _pts([0.03, 0.03, 0.065, 0.055, 0.05, 0.045, 0.04, 0.036]), [Color(0.12, 0.1, 0.1), Color(0.95, 0.88, 0.72), Color(0.12, 0.1, 0.1)], 6, MB.FEATHER)
			ModelsBorneo._swell(b, _pts([0.15, 0.2, 0.25, 0.19, 0.33, 0.13]), _pts([0.034, 0.026, 0.026, 0.02, 0.003, 0.003]), [Color(0.95, 0.85, 0.6), Color(0.93, 0.62, 0.14)], 5, MB.PEEL)
			b.tube(PackedVector3Array([Vector3(0.12, 0.235, 0), Vector3(0.2, 0.26, 0), Vector3(0.27, 0.3, 0), Vector3(0.24, 0.35, 0), Vector3(0.19, 0.33, 0)]), 0.022, red, MB.WOOD, 5, 0.008)
			b.tube(PackedVector3Array([Vector3(-0.1, 0.055, 0), Vector3(-0.2, 0.08, 0), Vector3(-0.27, 0.17, 0), Vector3(-0.21, 0.23, 0), Vector3(-0.17, 0.17, 0)]), 0.03, Color(0.95, 0.88, 0.72), MB.WOOD, 5, 0.01)
			for s: float in [-1.0, 1.0]:
				Models._w_disc(b, Vector3(0.15, 0.215, s * 0.042), Vector3(0, 0, s), 0.014, Color(0.95, 0.88, 0.72), MB.COL, 6)
			_bar(b, Vector3(0.29, 0.16, 0), Vector3(0.29, 0.02, 0), 0.005, WD, 3, MB.GOLD)
			ModelsBorneo._lamp(b, 0.29, 0.05, 0, 1.6)
			b.base = old

## Pierced brass lamp on a chain; y is where it hangs from.
static func _brasslamp(b: MB, x: float, y: float, z: float, s := 1.0) -> void:
	_bar(b, Vector3(x, y, z), Vector3(x, y - 0.07 * s, z), 0.005, Color(0.62, 0.46, 0.22), 3, MB.GOLD)
	b.lathe(_pts([0.06 * s, 0, 0.058 * s, 0.018 * s, 0.028 * s, 0.045 * s, 0.006, 0.075 * s]), x, y - 0.125 * s, z, GOLD, MB.GOLD, 8)
	b.lathe(_pts([0.03 * s, 0, 0.054 * s, 0.04 * s, 0.05 * s, 0.1 * s]), x, y - 0.22 * s, z, LAMP, MB.GLOW, 8, Vector3.ZERO, 0.0)
	b.cyl(0.058 * s, 0.058 * s, 0.014 * s, x, y - 0.175 * s, z, GOLD, MB.GOLD, 8)
	b.lathe(_pts([0.0, 0, 0.018 * s, 0.03 * s, 0.034 * s, 0.045 * s]), x, y - 0.262 * s, z, GOLD, MB.GOLD, 6)

## Round red silk lantern with gilt caps, ribs and a tassel.
static func _redlantern(b: MB, x: float, y: float, z: float, s := 1.0) -> void:
	b.sway = 0.15
	_bar(b, Vector3(x, y, z), Vector3(x, y - 0.05 * s, z), 0.005, WD, 3, MB.ROPE)
	b.lathe(_pts([0.026 * s, 0, 0.056 * s, 0.02 * s, 0.066 * s, 0.05 * s, 0.056 * s, 0.08 * s, 0.026 * s, 0.1 * s]), x, y - 0.155 * s, z, Color(0.92, 0.07, 0.03), MB.GLOW, 7, Vector3.ZERO, 0.0)
	for q: float in [-0.052, -0.168]:
		b.cyl(0.03 * s, 0.03 * s, 0.014 * s, x, y + q * s, z, GOLD, MB.GOLD, 5)
	b.cyl(0.0, 0.018 * s, 0.075 * s, x, y - 0.24 * s, z, Color(0.96, 0.66, 0.1), MB.ROPE, 4)
	b.sway = 0.0

# ---------- seats ----------

## Seats: 0 wakaf (roofed bench), 1 stone bench, 2 swing, 3 ring bench round a little tree.
static func bangku(b: MB, variant := 0) -> void:
	match variant:
		0:
			for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				b.box(0.075, 0.05, 0.075, 0.5 + c.x * 0.35, 0, 0.5 + c.y * 0.3, STONEC, MB.STONE)
				b.box(0.045, 0.78, 0.045, 0.5 + c.x * 0.35, 0.03, 0.5 + c.y * 0.3, Color(0.44, 0.27, 0.17), MB.WOOD)
			Models._w_planks(b, 0.12, 0.88, 0.17, 0.83, 0.23, 5, true, WL, 0.03, 0.02)
			b.box(0.76, 0.035, 0.03, 0.5, 0.17, 0.82, WM, MB.WOOD)
			b.box(0.03, 0.035, 0.66, 0.87, 0.17, 0.5, WM, MB.WOOD)
			ModelsBorneo._mat(b, 0.5, 0.232, 0.52, 0.56, 0.44, Color(0.86, 0.76, 0.52), Color(0.62, 0.14, 0.12))
			# railings on the two back sides, carved boards under the eaves
			Models._h_rail(b, 0.15, 0.2, 0.85, 0.2, 0.23, 0.16, WM, Color(0.86, 0.68, 0.4), 0.8)
			Models._h_rail(b, 0.15, 0.8, 0.15, 0.2, 0.23, 0.16, WM, Color(0.86, 0.68, 0.4), 0.8)
			Models._h_limas(b, 1.04, 0.32, 0.92, 0.5, 0.79, 0.5, THATCHC, 0.36, {"mat": MB.THATCH, "flare": 0.06, "capr": 0.024})
			for s: float in [-1.0, 1.0]:
				Models._w_bud(b, 0.5 + s * 0.2, 1.13, 0.5, 0.6)
			Models._h_strip(b, PackedVector3Array([Vector3(0.1, 0.815, 0.835), Vector3(0.9, 0.815, 0.835)]), 0.06, Vector3(0, 0, 1), Color(0.9, 0.72, 0.42), MB.CARVE, 1.9)
			Models._h_strip(b, PackedVector3Array([Vector3(0.885, 0.815, 0.84), Vector3(0.885, 0.815, 0.16)]), 0.06, Vector3(1, 0, 0), Color(0.9, 0.72, 0.42), MB.CARVE, 1.9)
			b.box(0.2, 0.05, 0.1, 0.34, 0.25, 0.32, Color(0.75, 0.2, 0.3), MB.SONGKET)
			# water jar and cups on the mat
			b.lathe(_pts([0.025, 0, 0.045, 0.03, 0.02, 0.06, 0.028, 0.075]), 0.62, 0.25, 0.42, Color(0.72, 0.4, 0.28), MB.GLAZE, 6)
			b.cyl(0.018, 0.012, 0.025, 0.54, 0.25, 0.5, LIME, MB.GLAZE, 5)
		1:   # curved-end stone bench beside a flowering pot, on a small apron of flags
			_patch(b, 0.5, 0.012, 0.54, 0.46, Color(0.78, 0.72, 0.6), MB.STONE, 12, 0.1, 21)
			for s: float in [-1.0, 1.0]:
				b.extrude(_pts([-0.09, 0, 0.09, 0, 0.07, 0.05, 0.05, 0.1, 0.09, 0.16, -0.09, 0.16, -0.05, 0.1, -0.07, 0.05]), 0.07, 0.42 + s * 0.23, 0, 0.5, GRANITE.lightened(0.14), MB.DRESSED, Vector3(0, PI * 0.5, 0))
			b.box(0.68, 0.045, 0.24, 0.42, 0.16, 0.5, GRANITE.lightened(0.24), MB.PLASTER)
			b.box(0.7, 0.016, 0.26, 0.42, 0.176, 0.5, GRANITE.lightened(0.34), MB.DRESSED)
			Models._h_card(b, 0.4, 0.036, 0.42, 0.164, 0.634, GRANITE, MB.CARVE, 1.6)
			b.box(0.2, 0.035, 0.18, 0.24, 0.206, 0.5, Color(0.14, 0.44, 0.48), MB.SONGKET)
			Props.plant_pot(b, 0.87, 0.01, 0.4, Color(0.14, 0.4, 0.5))
			var rng := _rng(503)
			for q: Array in [[0.14, 0.24], [0.6, 0.2], [0.84, 0.76]]:
				b.at(q[0], 0, q[1], 0, 0.85)
				Props.wildflower(b, rng, Color(0.96, 0.58, 0.7) if q[1] > 0.22 else Color(0.97, 0.94, 0.86))
			b.reset()
		2:   # buaian: a plank swing on ropes from a trestle, flowers wound round the beam
			var old := _in(b, 0.5, 0, 0.5, 0.0)
			for s: float in [-1.0, 1.0]:
				for q: float in [-1.0, 1.0]:
					_bar(b, Vector3(s * 0.42, 0, q * 0.26), Vector3(s * 0.38, 1.02, -q * 0.03), 0.027, WD.lightened(0.1), 6)
				_bar(b, Vector3(s * 0.41, 0.3, -0.18), Vector3(s * 0.41, 0.3, 0.18), 0.018, WM, 5)
				b.cyl(0.05, 0.05, 0.07, s * 0.38, 0.93, 0, Models.W_ROPE, MB.WEAVE, 6)
			b.cyl(0.03, 0.03, 0.98, -0.49, 1.0, 0, WM, MB.WOOD, 7, Vector3(0, 0, -PI * 0.5))
			b.sway = 0.35
			var tilt := 0.13   # caught in mid-swing
			for s: float in [-1.0, 1.0]:
				_bar(b, Vector3(s * 0.2, 0.99, 0), Vector3(s * 0.2, 0.3, tilt), 0.009, Models.W_ROPE, 4, MB.ROPE)
			b.box(0.48, 0.028, 0.17, 0, 0.28, tilt, WL, MB.WOOD, Vector3(-0.18, 0, 0))
			b.box(0.28, 0.022, 0.14, 0, 0.308, tilt, Color(0.8, 0.24, 0.3), MB.CHECK, Vector3(-0.18, 0, 0))
			b.sway = 0.1
			for k in 11:
				var x := -0.36 + 0.072 * k
				var a := k * 1.3
				var p := Vector3(x, 1.0 + sin(a) * 0.035, cos(a) * 0.035)
				Props._leaf(b, p, p + Vector3(0.05, 0.03 * sin(a) - 0.03, 0.06), Vector3(0.022, 0.02, 0), Vector3(0.3, 1, 0.6), Props._g("3f7a35"), Props._g("86b34d"))
				if k % 2 == 0:
					_bloom(b, p + Vector3(0, 0.02, 0.03), Vector3(0.3, 0.8, 0.6).normalized(), 0.045, Color(1.0, 0.78, 0.15), Color(0.97, 0.94, 0.88) if k % 4 else Color(0.94, 0.4, 0.5))
			b.sway = 0.0
			b.base = old
			_patch(b, 0.5, 0.008, 0.6, 0.26, Color(0.62, 0.5, 0.32), MB.EARTH, 12, 0.2, 22)
		_:   # low masonry ring with plank seats round a flowering tree
			var rng := _rng(505)
			b.lathe(_pts([0.4, 0, 0.4, 0.14, 0.3, 0.14, 0.28, 0.1]), 0.5, 0, 0.5, LIME, MB.PLASTER, 12, Vector3.ZERO, 0.2)
			b.cyl(0.3, 0.3, 0.004, 0.5, 0.11, 0.5, SOIL, MB.EARTH, 10)
			for k in 8:
				var a := TAU * (k + 0.5) / 8.0
				b.box(0.29, 0.028, 0.15, 0.5 + cos(a) * 0.37, 0.145 - 0.004 * (k % 2), 0.5 + sin(a) * 0.37, WL.lerp(WM, 0.3 * (k % 2)), MB.WOOD, Vector3(0, PI * 0.5 - a, 0))
			b.tube(PackedVector3Array([Vector3(0.5, 0.1, 0.5), Vector3(0.48, 0.4, 0.51), Vector3(0.52, 0.72, 0.48)]), 0.05, Props._g("8a7460"), MB.WOOD, 6, 0.03, 0.4, false)
			b.sway = 0.25
			for q: Array in [[0.0, 1.06, 0.0, 0.29], [0.2, 0.86, 0.12, 0.22], [-0.1, 0.84, 0.2, 0.22], [-0.2, 0.88, -0.08, 0.22]]:   # bungur in mauve bloom
				var c := Vector3(0.5 + float(q[0]), q[1], 0.5 + float(q[2]))
				var rad := Vector3(q[3], float(q[3]) * 0.72, q[3])
				Props._mass(b, c, rad, 26, 0.16, _pal(0.28), 0.65, 1.3, rng, 6)
				for k in 5:
					var a := k * 2.4 + float(q[3]) * 20.0
					var d := Vector3(cos(a) * 0.72, 0.62, sin(a) * 0.72)
					_bloom(b, c + d * rad * 1.08, d.normalized(), 0.065, Color(0.98, 0.8, 0.3), Color(0.72, 0.4, 0.78) if k % 3 else Color(0.9, 0.62, 0.88), 5, 0.5)
			b.sway = 0.0
			for k in 3:
				var a := TAU * k / 3.0 + 0.8
				Models._h_flower(b, 0.5 + cos(a) * 0.2, 0.5 + sin(a) * 0.2, 0.16, [Color(0.98, 0.58, 0.7), Color(1.0, 0.82, 0.26)][k % 2])

# ---------- poles ----------

## Banner pole with the long pennant of one community: 0 Malay, 1 Chinese, 2 Indian, 3 Kadazan-Dusun, 4 Iban.
static func tiang_panji(b: MB, variant := 0) -> void:
	var gold := variant < 2
	var pole: Color = [Color(0.95, 0.74, 0.2), Color(0.72, 0.1, 0.07), Color(0.95, 0.88, 0.72), Props._g("b9ad58"), Color(0.36, 0.22, 0.14)][variant]
	b.box(0.3, 0.05, 0.3, 0.5, 0, 0.5, STONEC, MB.STONE)
	b.box(0.2, 0.08, 0.2, 0.5, 0.05, 0.5, LIME, MB.PLASTER)
	b.box(0.23, 0.02, 0.23, 0.5, 0.13, 0.5, ModelsHall.EDGES[variant].darkened(0.25), MB.WOOD)
	b.cyl(0.017, 0.026, 1.75, 0.5, 0.14, 0.5, pole, MB.BAMBOO if variant == 3 else MB.WOOD, 7)
	for k in 5:   # painted bands
		b.cyl(0.027 - 0.0015 * k, 0.027 - 0.0015 * k, 0.03, 0.5, 0.3 + 0.12 * k, 0.5, ModelsHall.CLOTHS[variant], MB.COTTON, 7)
	if variant == 4:
		b.at(0.5, 1.88, 0.5, PI * 0.25)
		var o := _in(b, 0, 0, 0, 0, 0.3)
		ModelsBorneo._hornbill(b, 0, 1.0)
		b.base = o
		b.reset()
	elif variant == 1:
		b.lathe(_pts([0.02, 0, 0.05, 0.05, 0.05, 0.08, 0.015, 0.13, 0.02, 0.15, 0.0, 0.24]), 0.5, 1.88, 0.5, GOLD, MB.GOLD, 8)
	else:
		Models._w_bud(b, 0.5, 1.88, 0.5, 1.3)
	var old := _in(b, 0.5, 0, 0.5, PI * 0.25)
	b.box(0.36, 0.02, 0.02, 0.14, 1.78, 0.0, GOLD if gold else WL, MB.GOLD if gold else MB.WOOD)
	b.sph(0.02, 0.33, 1.79, 0, GOLD, MB.GOLD, Vector3.ONE, 5, 3)
	b.sway = 0.22
	ModelsHall._panel(b, variant, 0.24, 1.12, 0.175, 0.65, 0.012, 6)
	for s: float in [-1.0, 1.0]:   # swallow-tail with tassels
		Models._w_poly(b, PackedVector3Array([Vector3(0.175, 0.65, 0.012), Vector3(0.175 + s * 0.12, 0.65, 0.012), Vector3(0.175 + s * 0.12, 0.5, 0.012)]), ModelsHall.EDGES[variant], MB.SILK, Vector3(0, 0, 1))
		b.cyl(0.004, 0.015, 0.08, 0.175 + s * 0.115, 0.43, 0.012, ModelsHall.CLOTHS[variant], MB.ROPE, 4)
	b.sway = 0.0
	b.base = old

## Prize merbok (zebra dove) in its domed rattan cage: 0 hoisted on one tall pole, 1 three cages on a contest rail.
static func sangkar_merbok(b: MB, variant := 0) -> void:
	if variant == 0:
		b.box(0.2, 0.06, 0.2, 0.5, 0, 0.5, STONEC, MB.STONE)
		b.cyl(0.018, 0.03, 1.9, 0.5, 0.04, 0.5, Color(0.5, 0.33, 0.2), MB.WOOD, 7)
		for k in 4:
			b.cyl(0.032 - 0.002 * k, 0.032 - 0.002 * k, 0.03, 0.5, 0.24 + 0.4 * k, 0.5, GOLD if k % 2 else Color(0.66, 0.14, 0.1), MB.GOLD if k % 2 else MB.COTTON, 7)
		var old := _in(b, 0.5, 0, 0.5, PI * 0.25)
		b.tube(PackedVector3Array([Vector3(0, 1.72, 0), Vector3(0.06, 1.88, 0), Vector3(0.16, 1.95, 0), Vector3(0.24, 1.92, 0)]), 0.014, WM, MB.WOOD, 5, 0.01)
		Models._w_bud(b, 0, 1.93, 0, 1.0)
		_cage(b, 0.24, 1.88, 0, 1.25, 0)
		# halyard back to the cleat
		_bar(b, Vector3(0.2, 1.93, 0.01), Vector3(0.035, 0.5, 0.02), 0.004, Models.W_ROPE, 3, MB.ROPE)
		b.box(0.06, 0.02, 0.03, 0.02, 0.5, 0.02, WL, MB.WOOD)
		b.base = old
		Props.jar(b, 0.74, 0, 0.7, Color(0.7, 0.4, 0.28))
		return
	for q: Vector2 in [Vector2(0.08, 0.92), Vector2(0.92, 0.08)]:
		b.box(0.12, 0.05, 0.12, q.x, 0, q.y, STONEC, MB.STONE)
		b.cyl(0.02, 0.026, 1.08, q.x, 0.03, q.y, Color(0.5, 0.33, 0.2), MB.WOOD, 6)
		Models._w_bud(b, q.x, 1.1, q.y, 0.9)
	var old := _in(b, 0.5, 0, 0.5, PI * 0.25)
	b.box(1.2, 0.03, 0.03, 0, 1.02, 0, WM, MB.WOOD)
	b.box(1.1, 0.07, 0.014, 0, 0.96, 0, Color(0.88, 0.7, 0.4), MB.CARVE)
	for k in 3:
		_cage(b, (k - 1) * 0.36, 0.98, 0.0, 1.0, k)
	b.base = old

## Domed cage hanging from (x, y, z) with a dove on its perch and a cloth hood.
static func _cage(b: MB, x: float, y: float, z: float, s: float, k: int) -> void:
	var old := _in(b, x, y, z, 0.0, s)
	b.sway = 0.12
	var c := Color(0.86, 0.66, 0.36)
	_bar(b, Vector3(0, 0, 0), Vector3(0, -0.05, 0), 0.006, Color(0.62, 0.46, 0.22), 3, MB.GOLD)
	b.cyl(0.118, 0.105, 0.03, 0, -0.36, 0, Color(0.5, 0.28, 0.16), MB.WOOD, 9)
	for q in 8:
		var d := Vector3(cos(TAU * q / 8.0), 0, sin(TAU * q / 8.0))
		b.tube(PackedVector3Array([d * 0.108 - Vector3(0, 0.33, 0), d * 0.116 - Vector3(0, 0.17, 0), d * 0.08 - Vector3(0, 0.09, 0)]), 0.0045, c, MB.BAMBOO, 3, -1.0, 0.2, false)
	b.torus(0.116, 0.007, 0, -0.18, 0, c.darkened(0.2), MB.ROPE, 8, 3)
	b.lathe(_pts([0.1, 0, 0.06, 0.045, 0.012, 0.062]), 0, -0.107, 0, [Color(0.76, 0.14, 0.2), Color(0.1, 0.4, 0.44), Color(0.9, 0.62, 0.12)][k], MB.STRIPE, 9)
	_bar(b, Vector3(-0.1, -0.26, 0), Vector3(0.1, -0.26, 0), 0.006, WD, 3, MB.WOOD)
	_dove(b, 0, -0.256, 0, 0.5, Color(0.64, 0.55, 0.5), 1.05)
	b.lathe(_pts([0.012, 0, 0.02, 0.02]), 0.07, -0.325, 0.04, Color(0.93, 0.94, 0.95), MB.GLAZE, 5)
	b.sway = 0.0
	b.base = old

## Ribbon of varying width through 2D points, lying in the plane z and facing +z.
static func _band(b: MB, p: PackedVector2Array, w: Callable, z: float, col: Color, mat := MB.COTTON) -> void:
	var n := p.size()
	var lo := PackedVector3Array()
	var hi := PackedVector3Array()
	for k in n:
		var d := (p[mini(k + 1, n - 1)] - p[maxi(k - 1, 0)]).normalized()
		var o: Vector2 = Vector2(-d.y, d.x) * float(w.call(float(k) / (n - 1))) * 0.5
		lo.append(Vector3(p[k].x - o.x, p[k].y - o.y, z))
		hi.append(Vector3(p[k].x + o.x, p[k].y + o.y, z))
	for k in n - 1:
		Models._w_poly(b, PackedVector3Array([lo[k], lo[k + 1], hi[k + 1], hi[k]]), col, mat, Vector3(0, 0, 1))

## Wau on a display stand: 0 wau bulan (moon kite), 1 wau kucing (cat), 2 wau jala budi.
static func wau(b: MB, variant := 0) -> void:
	_patch(b, 0.5, 0.01, 0.5, 0.36, Color(0.76, 0.7, 0.56), MB.STONE, 12, 0.12, 25)
	var ground: Color = [Color(0.58, 0.05, 0.1), Color(0.06, 0.32, 0.42), Color(0.14, 0.1, 0.12)][variant]
	var mid: Color = [Color(0.95, 0.62, 0.1), Color(0.96, 0.9, 0.76), Color(0.88, 0.22, 0.12)][variant]
	var lite: Color = [Color(0.13, 0.46, 0.4), Color(0.9, 0.28, 0.14), Color(0.96, 0.72, 0.16)][variant]
	var old := _in(b, 0.5, 0, 0.5, PI * 0.25)
	# easel
	for s: float in [-1.0, 1.0]:
		_bar(b, Vector3(s * 0.2, 0, 0.14), Vector3(s * 0.05, 1.12, -0.12), 0.018, Color(0.44, 0.27, 0.17), 5)
	_bar(b, Vector3(0, 0, -0.3), Vector3(0, 1.08, -0.13), 0.018, Color(0.44, 0.27, 0.17), 5)
	b.box(0.44, 0.035, 0.06, 0, 0.16, 0.1, Color(0.5, 0.31, 0.19), MB.WOOD)
	b.base = b.base * Transform3D(Basis(Vector3.RIGHT, -0.21), Vector3(0, 0.0, 0.17))
	b.sway = 0.05
	var o := Vector2(0, 0.92)
	# wing: a pointed almond drawn in three nested layers of cut paper
	var pts := PackedVector2Array()
	for q in 13:
		var x := -0.52 + 1.04 * q / 12.0
		pts.append(o + Vector2(x, (0.1 if variant != 2 else -0.02) * pow(absf(x) / 0.52, 2.0)))
	for lay in 3:
		var m := 1.0 - 0.27 * lay
		var sub := PackedVector2Array()
		for q in pts:
			sub.append(o + Vector2((q.x - o.x) * (1.0 - 0.09 * lay), q.y - o.y))
		_band(b, sub, func(t: float) -> float: return 0.27 * m * pow(maxf(sin(t * PI), 0.0), 0.7) + 0.004, 0.006 * lay, [ground, mid, ground][lay], MB.COTTON)
	# body and tail
	b.box(0.05, 0.78, 0.012, 0, 0.36, -0.006, WL, MB.WOOD)
	match variant:
		0:   # crescent moon
			var arc := PackedVector2Array()
			for q in 15:
				var a := PI * (0.86 + 1.28 * q / 14.0)
				arc.append(Vector2(cos(a) * 0.24, 0.5 + sin(a) * 0.24))
			for lay in 3:
				var m := 1.0 - 0.3 * lay
				_band(b, arc.slice(lay >> 1, 15 - (lay >> 1)), func(t: float) -> float: return 0.18 * m * pow(maxf(sin(t * PI), 0.0), 0.75) + 0.004, 0.006 * lay, [ground, mid, ground][lay], MB.COTTON)
			for s: float in [-1.0, 1.0]:
				_tassel(b, s * 0.225, 0.6, lite)
		1:   # curled cat's tail
			for s: float in [-1.0, 1.0]:
				var curl := PackedVector2Array([Vector2(0, 0.72), Vector2(s * 0.05, 0.55)])
				for q in 9:
					var a := PI + PI * 1.45 * q / 8.0
					curl.append(Vector2(s * (0.17 + cos(a) * 0.115), 0.4 + sin(a) * 0.125))
				_band(b, curl, func(t: float) -> float: return 0.13 * (1.0 - 0.75 * t) + 0.004, 0.0, ground)
				_band(b, curl, func(t: float) -> float: return 0.07 * (1.0 - 0.8 * t) + 0.004, 0.006, mid)
		_:   # leaf-shaped fan
			for lay in 3:
				var m := 1.0 - 0.27 * lay
				Models._w_poly(b, PackedVector3Array([Vector3(0, 0.72, 0.006 * lay), Vector3(-0.17 * m, 0.52, 0.006 * lay), Vector3(-0.27 * m, 0.34 + 0.02 * lay, 0.006 * lay), Vector3(-0.1 * m, 0.28 + 0.03 * lay, 0.006 * lay), Vector3(0, 0.24 + 0.04 * lay, 0.006 * lay), Vector3(0.1 * m, 0.28 + 0.03 * lay, 0.006 * lay), Vector3(0.27 * m, 0.34 + 0.02 * lay, 0.006 * lay), Vector3(0.17 * m, 0.52, 0.006 * lay)]), [ground, mid, ground][lay], MB.COTTON, Vector3(0, 0, 1))
	# flowers of cut paper joined by a running stem
	for q: Array in [[0.0, 0.9, 0.062], [-0.2, 0.92, 0.05], [0.2, 0.92, 0.05], [-0.36, 0.965, 0.035], [0.36, 0.965, 0.035], [0.0, 0.3 if variant == 0 else 0.46, 0.05]]:
		if variant == 1 and q[1] == 0.46:
			continue
		if variant == 2:
			q[1] = float(q[1]) - (0.045 if absf(q[0]) > 0.1 else 0.0) - (0.045 if absf(q[0]) > 0.3 else 0.0)
		Props.bloom(b, Vector3(q[0], q[1], 0.02), Vector3(0, 0, 1), float(q[2]) * 1.1, mid, mid.lightened(0.15), 8, 0.4, 0.05)
		Props.bloom(b, Vector3(q[0], q[1], 0.026), Vector3(0, 0, 1), float(q[2]) * 0.62, GOLD, lite, 5, 0.5, 0.05)
	# head with the humming bow
	Models._w_poly(b, PackedVector3Array([Vector3(-0.045, 1.02, 0.004), Vector3(0.045, 1.02, 0.004), Vector3(0.03, 1.12, 0.004), Vector3(0, 1.18, 0.004), Vector3(-0.03, 1.12, 0.004)]), ground, MB.COTTON, Vector3(0, 0, 1))
	var bow := PackedVector3Array()
	for q in 9:
		var x := -0.34 + 0.085 * q
		bow.append(Vector3(x, 1.18 - 0.75 * x * x, 0.0))
	b.tube(bow, 0.009, BAMBOO, MB.BAMBOO, 4, -1.0, 0.2, false)
	for s: float in [-1.0, 1.0]:
		_tassel(b, s * 0.5, 1.02 if variant != 2 else 0.88, lite)
	b.sway = 0.0
	b.base = old

static func _tassel(b: MB, x: float, y: float, col: Color) -> void:
	var sw := b.sway
	b.sway = 0.3
	for k in 3:
		Props._leaf(b, Vector3(x, y, 0.01), Vector3(x + 0.02 * (k - 1), y - 0.15, 0.012 + 0.004 * k), Vector3(0.01, 0, 0), Vector3(0, 0.3, 1), col, col.lightened(0.1), 0.6)
	b.sway = sw

## Signpost: carved arrow boards pointing four ways, a lamp on top.
static func papan_tanda(b: MB, _variant := 0) -> void:
	b.box(0.2, 0.06, 0.2, 0.5, 0, 0.5, STONEC, MB.STONE)
	b.box(0.07, 1.0, 0.07, 0.5, 0.04, 0.5, Color(0.42, 0.27, 0.17), MB.WOOD)
	_lampbox(b, 0.5, 1.04, 0.5, 0.1, 0.12, WD, Color(0.5, 0.32, 0.22), MB.SHINGLE)
	for q: Array in [[0.84, 0.25, 0.46, Color(0.12, 0.4, 0.4), 0], [0.67, -0.85, 0.42, Color(0.66, 0.16, 0.12), 1], [0.5, 1.15, 0.38, Color(0.24, 0.42, 0.2), 2]]:
		var old := _in(b, 0.5, q[0], 0.5, q[1])
		var ln: float = q[2]
		b.extrude(_pts([-0.1, 0, ln - 0.09, 0, ln, 0.065, ln - 0.09, 0.13, -0.1, 0.13]), 0.026, 0, 0, 0.048, WL, MB.WOOD)
		Models._w_poly(b, PackedVector3Array([Vector3(-0.08, 0.02, 0.065), Vector3(ln - 0.1, 0.02, 0.065), Vector3(ln - 0.035, 0.065, 0.065), Vector3(ln - 0.1, 0.11, 0.065), Vector3(-0.08, 0.11, 0.065)]), q[3], MB.WOOD, Vector3(0, 0, 1))
		match int(q[4]):   # little pictures instead of letters: house, fish, flower
			0:
				Models._h_card(b, 0.06, 0.035, 0.06, 0.035, 0.069, Color(0.95, 0.86, 0.62))
				Models._h_tri(b, 0.1, 0.04, 0.06, 0.068, 0.069, GOLD)
			1:
				ModelsBorneo._dia(b, 0.05, 0.065, 0.069, 0.1, 0.05, Color(0.95, 0.86, 0.62))
				Models._w_poly(b, PackedVector3Array([Vector3(0.0, 0.065, 0.069), Vector3(-0.035, 0.09, 0.069), Vector3(-0.035, 0.04, 0.069)]), Color(0.95, 0.86, 0.62), MB.WOOD, Vector3(0, 0, 1))
			_:
				Props.bloom(b, Vector3(0.05, 0.065, 0.07), Vector3(0, 0, 1), 0.042, GOLD, Color(0.96, 0.9, 0.82), 6, 0.42, 0.03)
		for k in 3:
			Models._h_card(b, 0.036, 0.012, ln - 0.24 + 0.055 * k, 0.06, 0.069, Color(0.95, 0.86, 0.62))
		b.base = old
	var rng := _rng(560)
	for q: Array in [[0.68, 0.62], [0.34, 0.66]]:
		b.at(q[0], 0, q[1])
		Props.wildflower(b, rng, Color(0.99, 0.8, 0.24))
	b.reset()

# ---------- stalls and vehicles ----------

## Stalls: 0 fruit cart under an awning, 1 the water-seller's jars.
static func gerai(b: MB, variant := 0) -> void:
	match variant:
		0:
			for x: float in [0.24, 0.76]:
				Models._w_wheel(b, x, 0.17, 0.83, 0.17, 4)
			for q: Array in [[0.12, 0.3], [0.88, 0.3]]:
				b.box(0.04, 0.3, 0.04, q[0], 0, q[1], WD, MB.WOOD)
			b.box(0.84, 0.035, 0.52, 0.5, 0.3, 0.52, WM, MB.WOOD)
			Models._h_card(b, 0.82, 0.12, 0.5, 0.19, 0.784, Color(0.12, 0.42, 0.42), MB.WOOD)
			b.box(0.82, 0.12, 0.02, 0.5, 0.19, 0.765, WM, MB.WOOD)
			Models._h_card(b, 0.78, 0.07, 0.5, 0.21, 0.788, GOLD, MB.CARVE, 1.6)
			for z: float in [0.27, 0.78]:
				b.box(0.84, 0.06, 0.02, 0.5, 0.33, z, WL, MB.WOOD)
			for x: float in [0.09, 0.91]:
				b.box(0.02, 0.06, 0.5, x, 0.33, 0.52, WL, MB.WOOD)
			# fruit in heaps: mangosteen, mango, rambutan, papaya; a hanging hand of bananas
			for i in 4:
				var x := 0.2 + 0.2 * i
				var c: Color = [Color(0.95, 0.62, 0.1), Color(0.8, 0.1, 0.08), Color(0.32, 0.06, 0.18), Color(0.62, 0.72, 0.2)][i]
				for k in 6:
					var a := TAU * k / 5.0
					var top := k == 5
					b.sph(0.047, x + (0.0 if top else cos(a) * 0.058), 0.375 + (0.05 if top else 0.0), 0.62 + (0.0 if top else sin(a) * 0.075), c.lightened(0.1 * (k % 2)), MB.PEEL, Vector3(1, 0.95, 1), 5, 2)
			for k in 3:
				b.sph(0.07, 0.22 + 0.17 * k, 0.395, 0.4, Color(0.24, 0.42, 0.16) if k != 1 else Color(0.36, 0.55, 0.2), MB.PEEL, Vector3(1, 0.95, 1), 6, 3)   # melons
			Models._w_poly(b, PackedVector3Array([Vector3(0.67, 0.345, 0.46), Vector3(0.86, 0.345, 0.46), Vector3(0.86, 0.43, 0.34), Vector3(0.67, 0.43, 0.34)]), Color(0.86, 0.14, 0.12), MB.LEAF, Vector3(0, 0.7, 0.5))
			# awning
			for q: Vector2 in [Vector2(0.1, 0.28), Vector2(0.9, 0.28), Vector2(0.1, 0.78), Vector2(0.9, 0.78)]:
				_bar(b, Vector3(q.x, 0.33, q.y), Vector3(q.x, 0.86 if q.y > 0.5 else 1.0, q.y), 0.013, BAMBOO.darkened(0.1), 5, MB.BAMBOO)
			b.sway = 0.1
			var awning := b.mark()
			for k in 8:
				var x := 0.03 + 0.1175 * k
				var c := Color(0.92, 0.88, 0.76) if k % 2 else Color(0.86, 0.3, 0.12)
				for face: float in [1.0, -1.0]:   # (cloth is seen from below too)
					Models._w_poly(b, PackedVector3Array([Vector3(x, 1.01, 0.22), Vector3(x + 0.1175, 1.01, 0.22), Vector3(x + 0.1175, 0.86, 0.86), Vector3(x, 0.86, 0.86)]), c, MB.COTTON, Vector3(0, face, 0.25 * face).normalized())
					Models._w_poly(b, PackedVector3Array([Vector3(x, 0.86, 0.86), Vector3(x + 0.1175, 0.86, 0.86), Vector3(x + 0.059, 0.78, 0.865)]), c, MB.COTTON, Vector3(0, 0, face))
			b.pattern(awning, 0.5)
			b.sway = 0.0
			for k in 5:   # bananas
				b.tube(PackedVector3Array([Vector3(0.9, 0.8, 0.84), Vector3(0.88 + 0.018 * k, 0.72, 0.87), Vector3(0.87 + 0.02 * k, 0.66, 0.85)]), 0.014, Color(0.95, 0.76, 0.15), MB.PEEL, 4, 0.006)
			Models._h_lantern(b, 0.18, 0.86, 0.8, 0.8, Color(1.0, 0.5, 0.14))
			Props.basket(b, 0.5, 0, 0.92, Color(0.95, 0.62, 0.1))
		_:   # shoulder pole resting on a rack, big glazed jars, dippers, cups on a stool, a leaning sunshade
			_patch(b, 0.5, 0.01, 0.5, 0.46, Color(0.68, 0.58, 0.42), MB.EARTH, 14, 0.1, 31)
			for q: Array in [[0.24, 0.3, 1.45, Color(0.14, 0.36, 0.44)], [0.56, 0.24, 1.25, Color(0.52, 0.26, 0.14)], [0.8, 0.36, 1.05, Color(0.68, 0.36, 0.22)]]:
				b.cyl(0.13, 0.14, 0.03, q[0], 0.0, q[1], Models.W_ROPE, MB.WEAVE, 6)
				var old := _in(b, q[0], 0.02, q[1], 0.0, q[2])
				Props.tempayan(b, 0, 0, 0, q[3])
				b.base = old
			# two tin-bound pails on a carrying pole laid across them
			for x: float in [0.28, 0.72]:
				b.cyl(0.09, 0.075, 0.13, x, 0.01, 0.74, WL, MB.WOOD, 7)
				b.cyl(0.092, 0.09, 0.018, x, 0.1, 0.74, WD, MB.ROPE, 7)
				b.cyl(0.082, 0.082, 0.003, x, 0.141, 0.74, Color(0.3, 0.6, 0.66), MB.PADDY, 7)
				for s: float in [-1.0, 1.0]:
					_bar(b, Vector3(x + s * 0.08, 0.13, 0.74), Vector3(x, 0.3, 0.74), 0.005, Models.W_ROPE, 3, MB.ROPE)
			b.tube(PackedVector3Array([Vector3(0.14, 0.29, 0.74), Vector3(0.5, 0.33, 0.74), Vector3(0.86, 0.29, 0.74)]), 0.014, BAMBOO, MB.BAMBOO, 5)
			b.box(0.16, 0.02, 0.12, 0.5, 0.13, 0.56, WL, MB.WOOD)
			for s: float in [-1.0, 1.0]:
				b.box(0.02, 0.13, 0.1, 0.5 + s * 0.06, 0, 0.56, WM, MB.WOOD)
			for k in 3:
				b.cyl(0.02, 0.013, 0.035, 0.455 + 0.045 * k, 0.15, 0.56 + 0.02 * (k % 2), Color(0.93, 0.94, 0.95), MB.GLAZE, 4)
			var old2 := _in(b, 0.4, 0, 0.44, 0.0, 1.0)
			b.base = b.base * Transform3D(Basis(Vector3(0.0, 0, 1), 0.1), Vector3.ZERO)
			_bar(b, Vector3(0, 0, 0), Vector3(0, 1.02, 0), 0.014, Color(0.62, 0.2, 0.14), 5)
			b.lathe(_pts([0.36, -0.07, 0.37, 0.0, 0.2, 0.1, 0.0, 0.15]), 0, 0.88, 0, Color(0.8, 0.62, 0.34), MB.PANDAN, 10, Vector3.ZERO, 0.25)
			b.torus(0.365, 0.01, 0, 0.88, 0, Color(0.66, 0.16, 0.12), MB.ROPE, 10, 3)
			b.cyl(0.0, 0.025, 0.08, 0, 1.02, 0, GOLD, MB.GOLD, 5)
			b.base = old2

## Kereta lembu (2x1): the Melaka cart with its boat-shaped thatched hood, a buffalo resting in the shafts.
static func kereta_lembu(b: MB, _variant := 0) -> void:
	_patch(b, 0.62, 0.008, 0.5, 0.46, Color(0.62, 0.52, 0.34), MB.EARTH, 14, 0.12, 33)
	var cx := 0.62
	for s: float in [-1.0, 1.0]:
		Models._w_wheel(b, cx, 0.27, 0.5 + s * 0.32, 0.27, 5, false, Color(0.42, 0.2, 0.13))
		b.cyl(0.05, 0.05, 0.03, cx, 0.27, 0.5 + s * 0.35 - 0.015, GOLD, MB.GOLD, 7, Vector3(PI * 0.5, 0, 0))
	_bar(b, Vector3(cx, 0.27, 0.16), Vector3(cx, 0.27, 0.84), 0.026, WD, 5)
	b.box(0.98, 0.045, 0.5, cx, 0.3, 0.5, WM, MB.WOOD)
	for s: float in [-1.0, 1.0]:
		b.box(1.0, 0.13, 0.025, cx, 0.34, 0.5 + s * 0.24, Color(0.62, 0.17, 0.12), MB.WOOD)
		var o := _in(b, cx, 0.345, 0.5 + s * 0.254, 0.0 if s > 0.0 else PI)
		Models._h_card(b, 0.94, 0.09, 0, 0.015, 0.002, GOLD, MB.CARVE, 1.4)
		b.base = o
		for x: float in [-0.42, 0.42]:
			b.box(0.035, 0.42, 0.035, cx + x, 0.34, 0.5 + s * 0.22, WD, MB.WOOD)
		# shafts run forward to the yoke
		_bar(b, Vector3(cx + 0.45, 0.31, 0.5 + s * 0.13), Vector3(1.86, 0.36, 0.5 + s * 0.13), 0.018, WM, 5)
	# the hood: ridge ends sweep up like prows
	b.roof(1.2, 0.3, 0.74, cx, 0.72, 0.5, Color(0.72, 0.57, 0.33), false, 0.3, 0.26, 0.05, 0.045, MB.THATCH, true, Color(0.8, 0.58, 0.32), 0.12)
	b.tube(PackedVector3Array([Vector3(cx - 0.62, 1.32, 0.5), Vector3(cx - 0.4, 1.12, 0.5), Vector3(cx - 0.15, 1.035, 0.5), Vector3(cx + 0.15, 1.035, 0.5), Vector3(cx + 0.4, 1.12, 0.5), Vector3(cx + 0.62, 1.32, 0.5)]), 0.024, Color(0.62, 0.17, 0.12), MB.WOOD, 5)
	for s: float in [-1.0, 1.0]:
		Models._w_bud(b, cx + s * 0.62, 1.31, 0.5, 0.7)
	# load: sacks, a mat roll, a jar at the tail
	Props.sack(b, cx - 0.3, 0.345, 0.56)
	Props.sack(b, cx - 0.12, 0.345, 0.44, Color(0.72, 0.58, 0.38))
	b.cyl(0.05, 0.05, 0.42, cx + 0.3, 0.4, 0.3, Color(0.86, 0.72, 0.44), MB.PANDAN, 7, Vector3(PI * 0.5, 0, 0))
	Props.jar(b, cx + 0.1, 0.345, 0.62, Color(0.6, 0.3, 0.2))
	Models._buffalo(b, 1.52, 0.5, PI * 0.5)
	_bar(b, Vector3(1.66, 0.4, 0.3), Vector3(1.66, 0.4, 0.7), 0.024, WL, 5)
	for s: float in [-1.0, 1.0]:
		_bar(b, Vector3(1.66, 0.4, 0.5 + s * 0.13), Vector3(1.68, 0.34, 0.5 + s * 0.13), 0.012, Models.W_ROPE, 3, MB.ROPE)
	b.lathe(_pts([0.032, 0, 0.026, 0.03, 0.01, 0.05]), 1.74, 0.17, 0.56, GOLD, MB.GOLD, 6)   # wooden bell
	b.cyl(0.004, 0.13, 0.13, 1.42, 0.0, 0.86, Color(0.66, 0.68, 0.3), MB.THATCH, 7)   # a heap of fodder

## Perahu (2x1): a painted fishing boat up on trestles, nets drying over its mast and oars.
static func perahu(b: MB, _variant := 0) -> void:
	_patch(b, 1.0, 0.01, 0.5, 0.5, Color(0.86, 0.77, 0.56), MB.EARTH, 16, 0.1, 35)
	for x: float in [0.58, 1.42]:   # trestles
		for s: float in [-1.0, 1.0]:
			_bar(b, Vector3(x - 0.09, 0, 0.5 + s * 0.24), Vector3(x + 0.03, 0.3, 0.5 + s * 0.17), 0.018, WD, 5)
			_bar(b, Vector3(x + 0.09, 0, 0.5 + s * 0.24), Vector3(x - 0.03, 0.3, 0.5 + s * 0.17), 0.018, WD, 5)
		b.cyl(0.024, 0.024, 0.5, x, 0.27, 0.25, WM, MB.WOOD, 6, Vector3(PI * 0.5, 0, 0))
	var old := b.base
	b.base = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(1.0, 0.34, 0.5))
	var st := []
	for k in 9:
		var t := k / 8.0
		var e := absf(t * 2.0 - 1.0)
		st.append([(t - 0.5) * 1.72, 0.2 * pow(maxf(0.0, 1.0 - pow(e, 2.6)), 0.7) + 0.012, -0.06 + 0.12 * e * e, 0.12 + 0.2 * pow(e, 2.6), 0.055 + 0.16 * pow(e, 3.0)])
	Models._hull(b, st, [[0.45, Color(0.9, 0.84, 0.7)], [0.72, Color(0.1, 0.4, 0.42)], [1.0, Color(0.78, 0.2, 0.12)]], Color(0.93, 0.7, 0.18), Color(0.42, 0.28, 0.18), 0.014)
	for z: float in [-0.42, -0.08, 0.3]:
		b.box(0.36, 0.022, 0.09, 0, 0.09, z, WL, MB.WOOD)
	# bangau: the carved crane's-neck rest for the mast
	b.tube(PackedVector3Array([Vector3(0.0, 0.18, 0.62), Vector3(0, 0.32, 0.6), Vector3(0, 0.42, 0.66), Vector3(0, 0.45, 0.75), Vector3(0, 0.4, 0.8)]), 0.024, Color(0.93, 0.7, 0.18), MB.WOOD, 5, 0.008)
	b.cyl(0.014, 0.02, 0.86, 0, 0.08, 0.1, WM, MB.WOOD, 6)
	_bar(b, Vector3(-0.02, 0.8, -0.44), Vector3(0.02, 0.86, 0.62), 0.013, BAMBOO, 5, MB.BAMBOO)
	b.base = old
	# net over the yard and a second one down to the pegs
	Models._w_net(b, Vector3(0.6, 1.17, 0.52), Vector3(1.6, 1.13, 0.5), 0.56, Vector3(0, 0, 0.36), 10, 6, Color(0.36, 0.5, 0.46))
	for k in 6:
		b.sph(0.02, 0.62 + 0.19 * k, 0.6 - 0.09 * sin((k + 0.2) / 5.4 * PI), 0.875, Color(0.93, 0.6, 0.16), MB.WOOD, Vector3(1.4, 1, 1), 5, 3)
	Models._w_oar(b, Vector3(1.86, 0.02, 0.66), Vector3(1.6, 0.6, 0.72))
	Models._w_coil(b, 0.3, 0.012, 0.8, 0.09)
	Props.basket(b, 1.72, 0.01, 0.82, Color(0.72, 0.78, 0.84))
	# bubu fish trap
	b.lathe(_pts([0.075, 0, 0.09, 0.12, 0.05, 0.26, 0.02, 0.32]), 0.36, 0.09, 0.2, Color(0.8, 0.62, 0.34), MB.WEAVE, 8, Vector3(0, 0, PI * 0.5))

## Congkak: the carved game board on a mat, two stools, bowls of cowries.
static func congkak(b: MB, _variant := 0) -> void:
	var old := _in(b, 0.5, 0, 0.5, PI * 0.25)
	ModelsBorneo._mat(b, 0, 0.006, 0, 0.86, 0.6, Color(0.86, 0.75, 0.5), Color(0.13, 0.42, 0.42))
	b.box(0.5, 0.045, 0.2, 0, 0.018, 0, Color(0.4, 0.22, 0.13), MB.WOOD)
	b.extrude(_pts([-0.4, 0.09, -0.3, 0.0, 0.3, 0.0, 0.4, 0.09, 0.3, 0.075, -0.3, 0.075]), 0.18, 0, 0.055, 0, Color(0.58, 0.32, 0.18), MB.WOOD)
	for s: float in [-1.0, 1.0]:   # storehouses at the ends, curling prows
		b.cyl(0.05, 0.05, 0.004, s * 0.27, 0.131, 0, Color(0.26, 0.14, 0.09), MB.WOOD, 9)
		b.sph(0.034, s * 0.27, 0.133, 0, Color(0.95, 0.9, 0.78), MB.PEEL, Vector3(1, 0.4, 1), 6, 2, 0.3, 3)
		b.tube(PackedVector3Array([Vector3(s * 0.36, 0.13, 0), Vector3(s * 0.43, 0.17, 0), Vector3(s * 0.44, 0.23, 0), Vector3(s * 0.39, 0.23, 0)]), 0.02, GOLD, MB.GOLD, 5, 0.008)
		Models._h_card(b, 0.56, 0.04, 0, 0.07, 0.092, GOLD, MB.CARVE, 1.8)
		for k in 7:
			b.cyl(0.024, 0.024, 0.004, -0.186 + 0.062 * k, 0.131, s * 0.045, Color(0.26, 0.14, 0.09), MB.WOOD, 5)
			if (k + int(s)) % 3:
				b.sph(0.013, -0.186 + 0.062 * k, 0.136, s * 0.045, Color(0.95, 0.9, 0.78), MB.GLAZE, Vector3(1.3, 0.6, 1), 4, 2)
	for s: float in [-1.0, 1.0]:
		b.cyl(0.11, 0.12, 0.045, 0.02 * s, 0.018, s * 0.22, [Color(0.75, 0.2, 0.3), Color(0.12, 0.36, 0.5)][0 if s > 0.0 else 1], MB.SONGKET, 10)
	b.lathe(_pts([0.03, 0, 0.055, 0.04, 0.05, 0.045]), 0.36, 0.016, 0.2, Color(0.93, 0.94, 0.95), MB.GLAZE, 8)
	b.sph(0.042, 0.36, 0.055, 0.2, Color(0.95, 0.88, 0.74), MB.PEEL, Vector3(1, 0.5, 1), 6, 3, 0.4, 2)
	# tea tray
	b.cyl(0.09, 0.08, 0.016, -0.34, 0.018, 0.17, GOLD, MB.GOLD, 9)
	b.lathe(_pts([0.024, 0, 0.044, 0.03, 0.016, 0.06, 0.02, 0.07]), -0.35, 0.034, 0.16, Color(0.72, 0.4, 0.28), MB.GLAZE, 7)
	for k in 2:
		b.cyl(0.016, 0.011, 0.02, -0.31 + 0.02 * k, 0.034, 0.19 - 0.05 * k, Color(0.93, 0.94, 0.95), MB.GLAZE, 5)
	b.base = old

## Unggun api: an evening fire in a ring of stones, log seats, a kettle on a tripod, skewers by the embers.
static func unggun(b: MB, _variant := 0) -> void:
	_patch(b, 0.5, 0.008, 0.5, 0.48, Color(0.6, 0.48, 0.32), MB.EARTH, 16, 0.1, 41)
	Models._w_fire(b, 0.5, 0.5, 1.15)
	for q: Array in [[0.2, 0.16, 0.56, 0.1], [0.12, 0.3, 0.12, 0.72], [0.84, 0.44, 0.84, 0.8]]:
		Models._w_log(b, Vector3(q[0], 0.06, q[1]), Vector3(q[2], 0.06, q[3]), 0.06)
	for k in 3:
		var a := TAU * k / 3.0 + 0.9
		_bar(b, Vector3(0.5 + cos(a) * 0.24, 0, 0.5 + sin(a) * 0.24), Vector3(0.5 - cos(a) * 0.02, 0.56, 0.5 - sin(a) * 0.02), 0.012, WM, 4)
	_bar(b, Vector3(0.5, 0.54, 0.5), Vector3(0.5, 0.41, 0.5), 0.004, Color(0.2, 0.18, 0.18), 3, MB.IRON)
	b.lathe(_pts([0.03, 0, 0.062, 0.025, 0.064, 0.05, 0.03, 0.085, 0.012, 0.1]), 0.5, 0.3, 0.5, Color(0.26, 0.23, 0.22), MB.IRON, 8)
	for k in 4:   # fish on sticks
		var a := PI * 0.25 + (k - 1.5) * 0.45
		var p := Vector3(0.5 + cos(a) * 0.25, 0, 0.5 + sin(a) * 0.25)
		var t := Vector3(0.5 + cos(a) * 0.19, 0.2, 0.5 + sin(a) * 0.19)
		_bar(b, p, t, 0.006, WL, 3, MB.WOOD)
		Models._w_fish(b, t.x, t.y + 0.005, t.z, 0.1, Color(0.8, 0.55, 0.32), false, 0.6)
	Props.firewood(b, 0.3, 0.0, 0.86, PI * 0.5)

## Dovecote: a painted house on a pole for the village pigeons.
static func rumah_merpati(b: MB, _variant := 0) -> void:
	b.box(0.24, 0.06, 0.24, 0.5, 0, 0.5, STONEC, MB.STONE)
	b.cyl(0.035, 0.05, 0.78, 0.5, 0.05, 0.5, Color(0.44, 0.27, 0.17), MB.WOOD, 7)
	for k in 4:
		var a := PI * 0.25 + PI * 0.5 * k
		_bar(b, Vector3(0.5, 0.62, 0.5), Vector3(0.5 + cos(a) * 0.2, 0.8, 0.5 + sin(a) * 0.2), 0.014, WM)
	b.box(0.54, 0.03, 0.54, 0.5, 0.8, 0.5, WL, MB.WOOD)
	b.box(0.34, 0.34, 0.34, 0.5, 0.83, 0.5, Color(0.9, 0.85, 0.74), MB.WOOD, Vector3.ZERO, 0.1)
	for a: float in [0.0, PI * 0.5]:
		var old := _in(b, 0.5, 0.83, 0.5, a)
		for s: float in [-1.0, 1.0]:
			for q in 2:
				Models._c_arch(b, 0.11, 0.13, s * 0.08, 0.026 + 0.16 * q, 0.174, Color(0.12, 0.42, 0.42))
				Models._c_arch(b, 0.078, 0.105, s * 0.08, 0.03 + 0.16 * q, 0.179, Color(0.16, 0.1, 0.08))
				b.box(0.11, 0.012, 0.05, s * 0.08, 0.018 + 0.16 * q, 0.19, WL, MB.WOOD)
			b.box(0.03, 0.34, 0.03, s * 0.165, 0, 0.165, WD, MB.WOOD)
		b.base = old
	Models._h_loft(b, 0.6, 0.6, 0.16, 0.16, 0.2, 0.5, 1.15, 0.5, Color(0.7, 0.56, 0.33), MB.THATCH, 0.3, 0.05, 0.035)
	Models._h_loft(b, 0.24, 0.24, 0.0, 0.0, 0.17, 0.5, 1.36, 0.5, Color(0.62, 0.48, 0.28), MB.THATCH, 0.3, 0.03, 0.03)
	Models._w_bud(b, 0.5, 1.5, 0.5, 0.9)
	var w := Color(0.95, 0.94, 0.9)
	_dove(b, 0.62, 0.83, 0.74, 0.9, w, 1.35)
	_dove(b, 0.74, 0.83, 0.58, 2.2, Color(0.56, 0.58, 0.64), 1.35)
	_dove(b, 0.72, 1.27, 0.5, 1.2, w, 1.25)
	_dove(b, 0.28, 0, 0.78, 0.4, Color(0.56, 0.58, 0.64), 1.35)
	_dove(b, 0.42, 0, 0.86, 2.6, w, 1.35)
	for k in 6:
		b.box(0.012, 0.006, 0.012, 0.3 + 0.03 * k, 0.004, 0.86 + 0.03 * (k % 3), Color(0.95, 0.76, 0.3))

# ---------- monuments ----------

## Seated-goat-sized mouse-deer in the current frame, looking along +z, one foreleg raised.
static func _kancil(b: MB, c: Color, mat := MB.PLASTER) -> void:
	# haunches higher than the shoulders: the hunched back of a kancil
	ModelsBorneo._swell(b, _pts([-0.185, 0.27, -0.16, 0.27, -0.08, 0.285, 0.03, 0.27, 0.11, 0.265, 0.155, 0.27]), _pts([0.02, 0.02, 0.075, 0.062, 0.098, 0.078, 0.085, 0.068, 0.066, 0.052, 0.03, 0.026]), [c], 9, mat)
	b.tube(PackedVector3Array([Vector3(0.1, 0.27, 0), Vector3(0.155, 0.33, 0), Vector3(0.17, 0.41, 0)]), 0.052, c, mat, 7, 0.034, 0.15, false)
	b.sph(0.05, 0.185, 0.425, 0, c, mat, Vector3(1.15, 0.9, 0.82), 8, 5)
	b.tube(PackedVector3Array([Vector3(0.2, 0.42, 0), Vector3(0.25, 0.402, 0), Vector3(0.285, 0.392, 0)]), 0.034, c, mat, 6, 0.014, 0.15)
	b.sph(0.009, 0.289, 0.396, 0, Color(0.16, 0.12, 0.12), MB.COL, Vector3.ONE, 5, 3)
	for s: float in [-1.0, 1.0]:
		b.sph(0.0135, 0.208, 0.438, s * 0.037, Color(0.12, 0.08, 0.08), MB.GLAZE, Vector3.ONE, 6, 4)
		Models._w_poly(b, PackedVector3Array([Vector3(0.165, 0.45, s * 0.022), Vector3(0.135, 0.485, s * 0.05), Vector3(0.14, 0.52, s * 0.062), Vector3(0.175, 0.475, s * 0.042)]), c.darkened(0.08), MB.LEAF, Vector3(0.6, 0.3, s).normalized())
		# hind legs: thick thigh, slim shank, tiny hoof
		b.sph(0.062, -0.115, 0.23, s * 0.042, c, mat, Vector3(0.95, 1.25, 0.55), 7, 4)
		b.tube(PackedVector3Array([Vector3(-0.11, 0.2, s * 0.045), Vector3(-0.15, 0.11, s * 0.045), Vector3(-0.125, 0.0, s * 0.045)]), 0.026, c, mat, 5, 0.011, 0.2, false)
	b.tube(PackedVector3Array([Vector3(0.1, 0.24, -0.035), Vector3(0.11, 0.12, -0.035), Vector3(0.105, 0.0, -0.035)]), 0.022, c, mat, 5, 0.011, 0.2, false)
	b.tube(PackedVector3Array([Vector3(0.11, 0.24, 0.035), Vector3(0.185, 0.19, 0.035), Vector3(0.18, 0.12, 0.035), Vector3(0.165, 0.09, 0.035)]), 0.022, c, mat, 5, 0.01, 0.2, false)
	Props._leaf(b, Vector3(-0.18, 0.3, 0), Vector3(-0.235, 0.27, 0), Vector3(0, 0, 0.02), Vector3(-0.4, 1, 0), c, c.lightened(0.1))

## The white mouse-deer of Melaka on a laterite plinth, under a leafy melaka-tree sprig.
static func tugu_kancil(b: MB, _variant := 0) -> void:
	b.cyl(0.47, 0.48, 0.035, 0.5, 0, 0.5, Color(0.78, 0.72, 0.6), MB.STONE, 10)
	var y := 0.035 + _plinth_at(b, 0.035, 0.42, 0.36, BRICKC, MB.BRICK, LIME, MB.PLASTER)
	for a: float in [0.0, PI * 0.5]:   # gilded panels on the seen faces
		var old := _in(b, 0.5, 0.035, 0.5, a)
		Models._h_card(b, 0.3, 0.14, 0, 0.12, 0.214, Color(0.12, 0.36, 0.38), MB.GLAZE)
		Models._h_card(b, 0.28, 0.12, 0, 0.13, 0.218, GOLD, MB.CARVE, 1.2)
		b.base = old
	# turf and a rock for it to stand on
	Models._h_loft(b, 0.4, 0.4, 0.3, 0.3, 0.05, 0.5, y, 0.5, Color(0.6, 0.57, 0.5), MB.DRESSED)
	b.quad(0.3, 0.3, 0.5, y + 0.05, 0.5, Color(0.66, 0.63, 0.55), MB.DRESSED)
	var old := _in(b, 0.5, y + 0.05, 0.5, PI * 0.12, 1.12)
	_kancil(b, Color(0.95, 0.93, 0.88), MB.LIMEWASH)
	b.base = old
	var rng := _rng(601)
	b.tube(PackedVector3Array([Vector3(0.36, y + 0.02, 0.38), Vector3(0.33, y + 0.3, 0.34), Vector3(0.4, y + 0.56, 0.36)]), 0.018, Props._g("7d6650"), MB.WOOD, 5, 0.01, 0.3, false)
	b.sway = 0.15
	for q: Array in [[0.42, 0.62, 0.36, 0.15], [0.28, 0.5, 0.36, 0.11], [0.36, 0.48, 0.24, 0.1]]:
		Props._mass(b, Vector3(q[0], y + float(q[1]), q[2]), Vector3(q[3], float(q[3]) * 0.65, q[3]), 18, 0.09, _pal(0.25), y + 0.35, y + 0.75, rng, 5)
	b.sway = 0.0
	for k in [1, 3]:
		var a: float = PI * 0.25 + PI * 0.5 * k
		Props.plant_pot(b, 0.5 + cos(a) * 0.4, 0.035, 0.5 + sin(a) * 0.4, Color(0.72, 0.4, 0.28))

static func _plinth_at(b: MB, y: float, w: float, h: float, col: Color, mat: float, trim: Color, tmat: float) -> float:
	var old := _in(b, 0, y, 0)
	_plinth(b, 0.5, 0.5, w, h, col, mat, trim, tmat)
	b.base = old
	return h

## Great keris standing point upward on stepped stone: thirteen waves of watered steel, gilded guard and hilt.
static func tugu_keris(b: MB, _variant := 0) -> void:
	for k in 3:   # eight-sided steps
		b.cyl(0.47 - 0.085 * k, 0.48 - 0.085 * k, 0.065, 0.5, 0.065 * k, 0.5, [GRANITE, STONEC, LIME][k], [MB.STONE, MB.PLASTER, MB.PLASTER][k], 8)
	b.torus(0.31, 0.012, 0.5, 0.196, 0.5, GOLD, MB.GOLD, 8, 4)
	b.lathe(_pts([0.2, 0, 0.15, 0.04, 0.13, 0.08, 0.17, 0.12, 0.1, 0.15]), 0.5, 0.195, 0.5, Color(0.12, 0.38, 0.4), MB.GLAZE, 10)
	for ring in 2:   # gilt lotus
		for k in 8:
			var a := TAU * (k + 0.5 * ring) / 8.0
			var d := Vector3(cos(a), 0, sin(a))
			var p := Vector3(0.5, 0.32, 0.5) + d * 0.07
			Models._w_poly(b, PackedVector3Array([p, p + d * 0.07 + Vector3(-d.z, 0, d.x) * 0.045 + Vector3(0, 0.03, 0), p + d * (0.13 - 0.04 * ring) + Vector3(0, 0.07 + 0.04 * ring, 0), p + d * 0.07 - Vector3(-d.z, 0, d.x) * 0.045 + Vector3(0, 0.03, 0)]), GOLD.darkened(0.12 * ring), MB.LEAF, (d + Vector3(0, 0.8, 0)).normalized())
	var old := _in(b, 0.5, 0.33, 0.5, PI * 0.25)
	# hilt (hulu pekaka) bowed forward, ring, guard
	b.tube(PackedVector3Array([Vector3(0.0, 0.0, 0), Vector3(0.02, 0.05, 0), Vector3(0.035, 0.11, 0), Vector3(0.01, 0.18, 0), Vector3(0, 0.23, 0)]), 0.048, Color(0.34, 0.18, 0.1), MB.WOOD, 7, 0.026)
	b.tube(PackedVector3Array([Vector3(0.03, 0.09, 0), Vector3(0.09, 0.085, 0), Vector3(0.1, 0.045, 0)]), 0.024, Color(0.34, 0.18, 0.1), MB.WOOD, 5, 0.006)
	b.lathe(_pts([0.034, 0, 0.05, 0.015, 0.05, 0.03, 0.03, 0.045]), 0, 0.215, 0, GOLD, MB.GOLD, 9)
	b.extrude(_pts([-0.17, 0.29, -0.13, 0.262, 0.09, 0.262, 0.115, 0.285, 0.05, 0.325, -0.04, 0.33, -0.12, 0.305]), 0.036, 0, 0, 0, GOLD, MB.GOLD)
	# the blade: four facets a side, bending in waves that die out toward the tip
	var n := 30
	var steel := Color(0.8, 0.83, 0.88)
	var prev := []
	for k in n + 1:
		var t := float(k) / n
		var y := 0.32 + 1.0 * t
		var cx := sin(t * TAU * 3.25) * 0.042 * (1.0 - t * 0.65)
		var w := lerpf(0.082, 0.03, pow(t, 0.8)) if k < n else 0.0
		if k == 0:
			w = 0.1
		var th := lerpf(0.022, 0.008, t) if k < n else 0.0
		var row := [Vector3(cx - w, y, 0), Vector3(cx, y, th), Vector3(cx + w, y, 0), Vector3(cx, y, -th)]
		if k > 0:
			for q in 4:
				var a: Vector3 = prev[q]
				var c: Vector3 = row[(q + 1) % 4]
				Models._w_poly(b, PackedVector3Array([a, prev[(q + 1) % 4], c, row[q]]), steel.darkened(0.3 if q in [1, 3] else 0.0).darkened(0.07 * (k % 2)), MB.IRON, Vector3([-0.4, 0.4, 0.4, -0.4][q], 0, [1, 1, -1, -1][q]).normalized())
		prev = row
	b.base = old
	for k in 4:   # small guardian lamps
		var a := PI * 0.5 * k
		b.lathe(_pts([0.045, 0, 0.03, 0.03, 0.05, 0.06, 0.045, 0.07]), 0.5 + cos(a) * 0.4, 0.065, 0.5 + sin(a) * 0.4, GOLD, MB.GOLD, 6)
		b.cyl(0.0, 0.018, 0.06, 0.5 + cos(a) * 0.4, 0.13, 0.5 + sin(a) * 0.4, Color(1.0, 0.6, 0.15), MB.FIRE, 4)

## Tin animal money of old Malaya, cast large: elephant, cockerel, tortoise and crocodile on a carved two-step stand.
static func tugu_timah(b: MB, _variant := 0) -> void:
	var tin := Color(0.68, 0.72, 0.78)
	var wood := Color(0.42, 0.2, 0.12)
	for q: Array in [[0.94, 0.94, 0.5, 0.5, 0.0, 0.2], [0.9, 0.44, 0.5, 0.27, 0.2, 0.2]]:
		b.box(q[0], q[5], q[1], q[2], q[4], q[3], wood, MB.WOOD)
		b.box(float(q[0]) + 0.03, 0.025, float(q[1]) + 0.03, q[2], float(q[4]) + float(q[5]) - 0.01, q[3], Color(0.6, 0.32, 0.18), MB.WOOD)
		for a in 2:
			var ln: float = q[0] if a == 0 else q[1]
			var old := _in(b, float(q[2]) + (0.0 if a == 0 else float(q[0]) * 0.5), q[4], float(q[3]) + (float(q[1]) * 0.5 if a == 0 else 0.0), PI * 0.5 * a)
			Models._h_card(b, ln - 0.08, 0.12, 0, 0.035, 0.006, GOLD, MB.CARVE, 1.2)
			b.base = old
	# red cloths under the pieces
	b.box(0.8, 0.008, 0.36, 0.5, 0.215, 0.72, Color(0.6, 0.06, 0.12), MB.SONGKET)
	b.box(0.8, 0.008, 0.34, 0.5, 0.415, 0.27, Color(0.6, 0.06, 0.12), MB.SONGKET)
	# crocodile
	var o := _in(b, 0.49, 0.223, 0.73, 0.0)
	b.tube(PackedVector3Array([Vector3(-0.38, 0.03, 0.09), Vector3(-0.31, 0.035, 0.02), Vector3(-0.21, 0.05, -0.01), Vector3(-0.08, 0.07, 0), Vector3(0.08, 0.07, 0), Vector3(0.17, 0.06, 0)]), 0.012, tin, MB.GOLD, 7, 0.012)
	ModelsBorneo._swell(b, _pts([-0.3, 0.04, -0.2, 0.05, -0.08, 0.062, 0.06, 0.064, 0.15, 0.058, 0.2, 0.062, 0.27, 0.052, 0.36, 0.04, 0.39, 0.04]), _pts([0.016, 0.018, 0.034, 0.042, 0.05, 0.076, 0.05, 0.078, 0.038, 0.05, 0.042, 0.054, 0.026, 0.036, 0.022, 0.03, 0.006, 0.01]), [tin], 8, MB.GOLD)
	for k in 9:
		b.cyl(0.0, 0.02, 0.04, -0.22 + 0.042 * k, 0.09 + 0.014 * sin(k * 0.4), 0.016 * (1 - 2 * (k % 2)), tin.darkened(0.12), MB.GOLD, 3)
	for s: float in [-1.0, 1.0]:
		b.sph(0.014, 0.2, 0.105, s * 0.028, tin.lightened(0.1), MB.GOLD, Vector3.ONE, 5, 3)
		for x: float in [-0.12, 0.1]:
			b.tube(PackedVector3Array([Vector3(x, 0.05, s * 0.06), Vector3(x - 0.02, 0.035, s * 0.115), Vector3(x + 0.03, 0.008, s * 0.13)]), 0.019, tin.darkened(0.08), MB.GOLD, 5, 0.013)
	b.base = o
	# elephant in the middle, cockerel and tortoise beside it
	o = _in(b, 0.5, 0.424, 0.27, 0.25, 1.25)
	b.sph(0.098, 0, 0.15, 0, tin, MB.GOLD, Vector3(1.25, 0.95, 0.9), 8, 5)
	for x: float in [-0.065, 0.07]:
		for s: float in [-1.0, 1.0]:
			b.cyl(0.03, 0.034, 0.11, x, 0, s * 0.045, tin.darkened(0.08), MB.GOLD, 7)
	b.sph(0.064, 0.13, 0.19, 0, tin, MB.GOLD, Vector3(0.95, 1.05, 0.95), 8, 5)
	b.tube(PackedVector3Array([Vector3(0.17, 0.18, 0), Vector3(0.215, 0.12, 0), Vector3(0.22, 0.06, 0), Vector3(0.26, 0.05, 0), Vector3(0.275, 0.085, 0)]), 0.03, tin, MB.GOLD, 6, 0.011)
	for s: float in [-1.0, 1.0]:
		Models._w_poly(b, PackedVector3Array([Vector3(0.115, 0.24, s * 0.05), Vector3(0.05, 0.235, s * 0.1), Vector3(0.05, 0.15, s * 0.11), Vector3(0.1, 0.13, s * 0.07)]), tin.darkened(0.15), MB.LEAF, Vector3(0.2, 0.2, s).normalized())
		b.tube(PackedVector3Array([Vector3(0.17, 0.15, s * 0.035), Vector3(0.22, 0.13, s * 0.05), Vector3(0.25, 0.15, s * 0.05)]), 0.011, Color(0.95, 0.92, 0.82), MB.WOOD, 4, 0.003)
	b.box(0.1, 0.012, 0.17, -0.02, 0.236, 0, GOLD, MB.GOLD)   # howdah: a little pagoda ingot
	Models._c_tampang(b, -0.02, 0.245, 0, 0.62)
	b.base = o
	o = _in(b, 0.2, 0.424, 0.27, PI * 0.25, 1.1)   # cockerel: plump breast, arched tail, comb
	b.cyl(0.03, 0.05, 0.03, 0, 0, 0, tin.darkened(0.15), MB.GOLD, 7)
	ModelsBorneo._swell(b, _pts([-0.1, 0.13, -0.05, 0.1, 0.01, 0.09, 0.055, 0.12, 0.065, 0.17, 0.075, 0.2, 0.1, 0.2]), _pts([0.012, 0.01, 0.045, 0.036, 0.062, 0.05, 0.05, 0.042, 0.028, 0.026, 0.028, 0.026, 0.01, 0.01]), [tin], 7, MB.GOLD)
	b.cyl(0.0, 0.011, 0.03, 0.095, 0.2, 0, GOLD, MB.GOLD, 4, Vector3(0, 0, -1.7))
	b.extrude(_pts([0.045, 0.215, 0.1, 0.215, 0.095, 0.245, 0.07, 0.255, 0.045, 0.24]), 0.01, 0, 0, 0, Color(0.76, 0.12, 0.08), MB.COL)
	for k in 4:
		var h := 0.24 - 0.045 * k
		b.tube(PackedVector3Array([Vector3(-0.06, 0.12, 0), Vector3(-0.1, h * 0.85, 0), Vector3(-0.15 - 0.01 * k, h, 0), Vector3(-0.19, h - 0.06, 0)]), 0.017, tin.darkened(0.08 * (k % 2)), MB.GOLD, 4, 0.005)
	b.base = o
	o = _in(b, 0.81, 0.424, 0.3, -0.4, 1.35)
	Models._c_tinbeast(b, 0, 0, 0, 0, 0.0, 1.0)
	for k in 6:
		var a := TAU * k / 6.0
		b.cyl(0.01, 0.018, 0.008, cos(a) * 0.036, 0.052, sin(a) * 0.03, tin.darkened(0.2), MB.GOLD, 5)
	b.base = o

## Hornbill of the Land of the Hornbills on a short painted pole.
static func tugu_enggang(b: MB, _variant := 0) -> void:
	for k in 5:   # river stones at the foot
		var a := TAU * k / 5.0 + 0.4
		Props._boulder(b, 0.5 + cos(a) * 0.3, -0.02, 0.5 + sin(a) * 0.3, Vector3(0.1, 0.1, 0.09), Props._g("b5ac9d"), _rng(k + 40), 0.5, 5)
	b.cyl(0.27, 0.3, 0.07, 0.5, 0, 0.5, GRANITE, MB.STONE, 9)
	ModelsBorneo._pole(b, 0.5, 0.5, 0.06, 0.62, 0.105, 2)
	b.cyl(0.13, 0.1, 0.05, 0.5, 0.67, 0.5, Color(0.93, 0.7, 0.16), MB.WOOD, 10)
	var old := _in(b, 0.5, 0.72, 0.5, PI * 0.25, 0.72)   # it looks across the screen
	ModelsBorneo._hornbill(b, 0, 1.0)
	b.base = old

## Stone guardian lion looking toward +z: 0 the male with a ball under his paw, 1 the female with her cub.
static func singa_batu(b: MB, variant := 0) -> void:
	var c := Color(0.8, 0.78, 0.71)
	var sh := c.darkened(0.16)
	var m := 1.0 if variant == 0 else -1.0
	b.box(0.62, 0.06, 0.82, 0.5, 0, 0.5, GRANITE, MB.STONE)
	Models._h_loft(b, 0.54, 0.72, 0.46, 0.64, 0.05, 0.5, 0.06, 0.5, c, MB.DRESSED)
	b.box(0.44, 0.16, 0.62, 0.5, 0.1, 0.5, Color(0.6, 0.2, 0.14), MB.PLASTER, Vector3.ZERO, 0.1)
	b.box(0.54, 0.04, 0.72, 0.5, 0.26, 0.5, c, MB.DRESSED)
	for q: Array in [[0.0, 0.3, 0.311, 0.36], [PI * 0.5, 0.0, 0.221, 0.54]]:
		var o := _in(b, 0.5, 0.1, 0.5, q[0])
		Models._h_card(b, q[3], 0.1, 0, 0.03, float(q[2]) + 0.003, c, MB.CARVE, 1.3)
		b.base = o
	Models._w_poly(b, PackedVector3Array([Vector3(0.34, 0.262, 0.863), Vector3(0.66, 0.262, 0.863), Vector3(0.5, 0.14, 0.863)]), Color(0.86, 0.66, 0.2), MB.SONGKET, Vector3(0, 0, 1))
	var old := _in(b, 0.5, 0.3, 0.5)
	# sitting body leaning back, haunches, chest
	b.lathe(_pts([0.15, 0, 0.17, 0.09, 0.14, 0.24, 0.1, 0.36]), 0, 0, -0.08, c, MB.DRESSED, 8, Vector3(0.22, 0, 0), 0.35)
	b.sph(0.11, 0, 0.23, 0.05, c, MB.DRESSED, Vector3(1.05, 1.2, 0.8), 7, 4)
	for s: float in [-1.0, 1.0]:
		b.sph(0.1, s * 0.12, 0.09, -0.08, c, MB.DRESSED, Vector3(0.62, 0.95, 1.25), 7, 4)
		b.sph(0.05, s * 0.13, 0.03, 0.07, sh, MB.DRESSED, Vector3(1, 0.65, 1.5), 6, 3)
	# head: broad muzzle, open grin, bulging eyes
	b.sph(0.125, 0, 0.46, 0.06, c, MB.DRESSED, Vector3(1.05, 0.92, 0.95), 8, 5)
	b.sph(0.076, 0, 0.44, 0.155, c.lightened(0.05), MB.DRESSED, Vector3(1.15, 0.62, 0.8), 7, 3)
	b.box(0.13, 0.03, 0.07, 0, 0.375, 0.14, c, MB.DRESSED)
	b.box(0.115, 0.035, 0.055, 0, 0.398, 0.145, Color(0.62, 0.12, 0.08), MB.COL)
	for s: float in [-1.0, 1.0]:
		b.cyl(0.0, 0.012, 0.03, s * 0.05, 0.43, 0.178, Color(0.97, 0.95, 0.88), MB.COL, 4, Vector3(PI, 0, 0))
		b.sph(0.027, s * 0.05, 0.51, 0.142, Color(0.96, 0.94, 0.86), MB.COL, Vector3.ONE, 5, 3)
		b.sph(0.013, s * 0.052, 0.512, 0.163, Color(0.12, 0.1, 0.1), MB.COL, Vector3.ONE, 4, 2)
		_bar(b, Vector3(s * 0.018, 0.525, 0.172), Vector3(s * 0.095, 0.562, 0.125), 0.017, sh, 5, MB.DRESSED, 0.011)
		b.cyl(0.0, 0.035, 0.06, s * 0.105, 0.54, 0.05, c, MB.DRESSED, 5, Vector3(0, 0, -s * 0.5))
	b.sph(0.024, 0, 0.475, 0.215, sh, MB.DRESSED, Vector3(1.35, 0.8, 0.8), 6, 3)
	# mane: rows of snail curls round the head and down the back
	for k in 15:
		var ring := 0 if k < 9 else 1
		var a := (PI * (0.08 + 0.105 * k)) if ring == 0 else PI * (0.16 + 0.135 * (k - 9))
		var r := 0.15 if ring == 0 else 0.115
		b.sph(0.04, cos(a) * r, 0.445 + sin(a) * r * 0.9, 0.02 - 0.075 * ring, sh if k % 2 else c, MB.DRESSED, Vector3(1, 1, 0.9), 5, 2)
	# tail like a flame
	b.lathe(_pts([0.03, 0, 0.055, 0.06, 0.035, 0.13, 0.0, 0.2]), 0, 0.1, -0.25, sh, MB.DRESSED, 6, Vector3(-0.2, 0, 0))
	# collar with a bell
	b.torus(0.115, 0.016, 0, 0.34, 0.05, Color(0.76, 0.12, 0.08), MB.COTTON, 10, 3, Vector3(0.35, 0, 0))
	b.sph(0.028, 0, 0.3, 0.158, GOLD, MB.GOLD, Vector3.ONE, 7, 4)
	# forelegs: one planted, one on the ball or the cub
	b.tube(PackedVector3Array([Vector3(-m * 0.085, 0.28, 0.08), Vector3(-m * 0.09, 0.14, 0.13), Vector3(-m * 0.09, 0.0, 0.15)]), 0.047, c, MB.DRESSED, 7, 0.042, 0.25, false)
	b.sph(0.052, -m * 0.09, 0.028, 0.18, c.lightened(0.04), MB.DRESSED, Vector3(1, 0.6, 1.25), 6, 3)
	b.tube(PackedVector3Array([Vector3(m * 0.085, 0.28, 0.08), Vector3(m * 0.12, 0.19, 0.15), Vector3(m * 0.115, 0.14, 0.2)]), 0.045, c, MB.DRESSED, 7, 0.04, 0.25, false)
	b.sph(0.046, m * 0.115, 0.14, 0.215, c.lightened(0.04), MB.DRESSED, Vector3(1, 0.65, 1.2), 6, 3)
	if variant == 0:
		b.sph(0.068, m * 0.115, 0.062, 0.21, GOLD.lerp(c, 0.25), MB.GOLD, Vector3.ONE, 7, 5)
		b.torus(0.068, 0.008, m * 0.115, 0.062, 0.21, Color(0.76, 0.12, 0.08), MB.COTTON, 10, 3, Vector3(PI * 0.5, 0.5, 0))
	else:   # cub on its back, reaching up
		b.sph(0.055, m * 0.12, 0.045, 0.19, c.lightened(0.06), MB.DRESSED, Vector3(0.9, 0.75, 1.3), 6, 4)
		b.sph(0.042, m * 0.115, 0.075, 0.275, c.lightened(0.06), MB.DRESSED, Vector3.ONE, 6, 4)
		for s: float in [-1.0, 1.0]:
			b.sph(0.009, m * 0.115 + s * 0.016, 0.085, 0.314, Color(0.12, 0.1, 0.1), MB.COL, Vector3.ONE, 4, 2)
			b.sph(0.016, m * 0.115 + s * 0.034, 0.106, 0.265, sh, MB.DRESSED, Vector3.ONE, 4, 2)
	b.base = old

# ---------- floor art ----------

static func _petal(b: MB, o: Vector3, a: float, r0: float, r1: float, w: float, col: Color, mid := 0.55) -> void:
	var d := Vector3(cos(a), 0, sin(a))
	var s := Vector3(-d.z, 0, d.x) * w * 0.5
	Models._w_poly(b, PackedVector3Array([o + d * r0, o + d * lerpf(r0, r1, mid) + s, o + d * lerpf(r0, r1, mid + 0.22) + s * 0.72, o + d * r1, o + d * lerpf(r0, r1, mid + 0.22) - s * 0.72, o + d * lerpf(r0, r1, mid) - s]), col, MB.EARTH, Vector3.UP)

## Rangoli drawn in coloured rice: 0 lotus, 1 peacocks, 2 star of lamps.
static func kolam_rangoli(b: MB, variant := 0) -> void:
	var white := Color(0.95, 0.93, 0.87)
	var o := Vector3(0.5, 0.0, 0.5)
	var up := Vector3.UP
	b.cyl(0.485, 0.49, 0.012, 0.5, 0, 0.5, Color(0.56, 0.24, 0.16), MB.EARTH, 24, Vector3.ZERO, 0.0)
	ModelsHall._ring(b, 0.5, 0.016, 0.5, 0.455, 0.475, 24, [white], MB.EARTH)
	match variant:
		0:
			for k in 24:
				_petal(b, o + up * 0.018, TAU * k / 24.0, 0.375, 0.45, 0.075, [Color(0.96, 0.5, 0.08), Color(0.98, 0.76, 0.14)][k % 2], 0.4)
			for ring in 3:
				var n := 12 if ring == 0 else 8
				var r1: float = [0.37, 0.27, 0.16][ring]
				for k in n:
					var a := TAU * (k + 0.5 * (ring % 2)) / n
					var y := 0.02 + 0.006 * ring
					_petal(b, o + up * y, a, 0.03, r1, r1 * [0.46, 0.6, 0.6][ring], white)
					_petal(b, o + up * (y + 0.003), a, 0.05, r1 * 0.9, r1 * [0.32, 0.42, 0.4][ring], [Color(0.86, 0.12, 0.42), Color(0.52, 0.16, 0.58), Color(0.98, 0.72, 0.14)][ring])
			Models._w_disc(b, o + up * 0.042, up, 0.045, Color(0.96, 0.5, 0.08), MB.EARTH, 10)
			for k in 12:
				var a := TAU * (k + 0.5) / 12.0
				Models._w_disc(b, o + up * 0.024 + Vector3(cos(a), 0, sin(a)) * 0.345, up, 0.016, white, MB.EARTH, 6)
		1:   # two peacocks circling a lamp
			ModelsHall._ring(b, 0.5, 0.017, 0.5, 0.42, 0.45, 24, [Color(0.05, 0.42, 0.48), Color(0.98, 0.74, 0.14)], MB.EARTH)
			for s in 2:
				var old := _in(b, 0.5, 0, 0.5, PI * s + 0.6, 1.1)
				var tail := Vector3(0.0, 0.019, 0.15)
				for k in 9:   # the fan of the tail with its eyes
					var a := PI * 0.5 + (k - 4) * 0.27 + 0.5
					_petal(b, tail + up * 0.001 * (k % 2), a, 0.02, 0.235, 0.075, [Color(0.08, 0.5, 0.36), Color(0.05, 0.4, 0.5)][k % 2], 0.65)
					var e := tail + Vector3(cos(a), 0, sin(a)) * 0.17 + up * 0.004
					Models._w_disc(b, e, up, 0.024, Color(0.98, 0.74, 0.14), MB.EARTH, 7)
					Models._w_disc(b, e + up * 0.002, up, 0.013, Color(0.1, 0.14, 0.5), MB.EARTH, 6)
				_petal(b, Vector3(-0.03, 0.026, 0.19), -0.2, 0.0, 0.19, 0.095, Color(0.07, 0.26, 0.6), 0.45)
				var neck := PackedVector2Array([Vector2(0.11, 0.16), Vector2(0.17, 0.14), Vector2(0.2, 0.08), Vector2(0.18, 0.02)])
				for k in 3:
					var p := Vector3(neck[k].x, 0.029, neck[k].y)
					var q := Vector3(neck[k + 1].x, 0.029, neck[k + 1].y)
					var sd := (q - p).normalized().cross(up) * (0.03 - 0.005 * k)
					Models._w_poly(b, PackedVector3Array([p - sd, p + sd, q + sd * 0.85, q - sd * 0.85]), Color(0.07, 0.3, 0.66), MB.EARTH, up)
				Models._w_disc(b, Vector3(0.18, 0.031, 0.01), up, 0.03, Color(0.07, 0.3, 0.66), MB.EARTH, 8)
				Models._w_poly(b, PackedVector3Array([Vector3(0.195, 0.032, -0.012), Vector3(0.165, 0.032, -0.015), Vector3(0.17, 0.032, -0.055)]), Color(0.96, 0.5, 0.08), MB.EARTH, up)
				for k in 3:
					Models._w_disc(b, Vector3(0.205 + 0.018 * k, 0.031, 0.035 + 0.018 * k - 0.03), up, 0.009, Color(0.98, 0.74, 0.14), MB.EARTH, 5)
				b.base = old
			for k in 8:
				_petal(b, o + up * 0.034, TAU * k / 8.0, 0.02, 0.105, 0.05, white)
				_petal(b, o + up * 0.037, TAU * k / 8.0, 0.03, 0.09, 0.032, Color(0.86, 0.12, 0.42))
			Models._c_vilakku(b, 0.5, 0.03, 0.5, 0.55)
		_:   # interlaced star with oil lamps at its points
			for k in 16:
				_petal(b, o + up * 0.018, TAU * k / 16.0, 0.3, 0.45, 0.13, [Color(0.05, 0.42, 0.48), Color(0.86, 0.12, 0.42)][k % 2], 0.35)
				_petal(b, o + up * 0.021, TAU * k / 16.0, 0.32, 0.42, 0.06, white, 0.35)
			var from := b.mark()
			ModelsHall._star(b, 0.5, 0.024, 0.5, 0.36, 0.2, 8, 0.0, white, white.darkened(0.12))
			ModelsHall._star(b, 0.5, 0.028, 0.5, 0.31, 0.17, 8, 0.0, Color(0.98, 0.72, 0.14), Color(0.96, 0.5, 0.08))
			ModelsHall._star(b, 0.5, 0.032, 0.5, 0.22, 0.11, 8, PI / 8.0, Color(0.36, 0.62, 0.24), Color(0.22, 0.48, 0.2))
			for i in range(from, b.solid.uv2.size()):   # (the star is laid of coloured rice too)
				b.solid.uv2[i].x = MB.EARTH
			ModelsHall._ring(b, 0.5, 0.036, 0.5, 0.0, 0.085, 12, [Color(0.86, 0.12, 0.42), white], MB.EARTH)
			for k in 8:
				var a := TAU * k / 8.0
				var p := o + Vector3(cos(a), 0, sin(a)) * 0.385
				b.lathe(_pts([0.016, 0, 0.034, 0.018, 0.028, 0.02]), p.x, 0.024, p.z, Color(0.66, 0.32, 0.2), MB.CLAY, 6)
				b.cyl(0.0, 0.012, 0.045, p.x, 0.04, p.z, Color(1.0, 0.6, 0.15), MB.FIRE, 4)

# ---------- showpieces ----------

## Great bronze gong in a frame whose beam ends in naga heads.
static func gong_besar(b: MB, _variant := 0) -> void:
	var wood := Color(0.46, 0.13, 0.09)
	b.box(0.98, 0.06, 0.56, 0.5, 0, 0.5, GRANITE, MB.STONE)
	b.box(0.9, 0.035, 0.46, 0.5, 0.06, 0.5, LIME, MB.PLASTER)
	for s: float in [-1.0, 1.0]:
		var x := 0.5 + s * 0.37
		b.box(0.1, 0.07, 0.38, x, 0.095, 0.5, wood.darkened(0.2), MB.WOOD)
		for q: float in [-1.0, 1.0]:
			_bar(b, Vector3(x, 0.15, 0.5 + q * 0.17), Vector3(x, 0.42, 0.5 + q * 0.02), 0.02, wood, 5)
		b.box(0.07, 0.86, 0.07, x, 0.13, 0.5, wood, MB.WOOD)
		for y: float in [0.3, 0.6, 0.86]:
			b.box(0.088, 0.024, 0.088, x, y, 0.5, GOLD, MB.GOLD)
	b.box(0.92, 0.075, 0.08, 0.5, 0.97, 0.5, wood, MB.WOOD)
	Models._h_card(b, 0.66, 0.11, 0.5, 0.865, 0.51, GOLD, MB.CARVE, 1.0)
	for s: float in [-1.0, 1.0]:   # naga: neck, snout, crest
		var x := 0.5 + s * 0.46
		b.tube(PackedVector3Array([Vector3(x - s * 0.04, 1.0, 0.5), Vector3(x + s * 0.03, 1.03, 0.5), Vector3(x + s * 0.05, 1.12, 0.5), Vector3(x + s * 0.0, 1.19, 0.5), Vector3(x + s * 0.045, 1.235, 0.5)]), 0.036, Color(0.12, 0.42, 0.38), MB.WOOD, 6, 0.028)
		b.tube(PackedVector3Array([Vector3(x + s * 0.02, 1.235, 0.5), Vector3(x + s * 0.09, 1.225, 0.5), Vector3(x + s * 0.12, 1.25, 0.5)]), 0.03, GOLD, MB.GOLD, 6, 0.01)
		for k in 3:
			b.cyl(0.0, 0.016, 0.055, x + s * (0.03 - 0.03 * k), 1.25 - 0.03 * k, 0.5, Color(0.8, 0.2, 0.1), MB.WOOD, 4, Vector3(0, 0, s * (0.2 + 0.5 * k)))
		b.sph(0.01, x + s * 0.05, 1.25, 0.528, Color(0.97, 0.95, 0.88), MB.COL, Vector3.ONE, 4, 3)
	Models._h_loft(b, 0.44, 0.17, 0.16, 0.02, 0.13, 0.5, 1.045, 0.5, Color(0.6, 0.2, 0.13), MB.SHINGLE, 0.3, 0.02, 0.02)
	Models._w_bud(b, 0.5, 1.16, 0.5, 0.9)
	# the gong: turned rim, beaten face, bright boss
	var gy := 0.52
	b.lathe(_pts([0.28, 0, 0.29, 0.07, 0.275, 0.085, 0.16, 0.08, 0.15, 0.092, 0.09, 0.092, 0.07, 0.13, 0.0, 0.15]), 0.5, gy, 0.455, Color(0.78, 0.5, 0.2), MB.GOLD, 20, Vector3(PI * 0.5, 0, 0), 0.0)
	b.torus(0.215, 0.007, 0.5, gy, 0.54, Color(0.56, 0.34, 0.14), MB.GOLD, 16, 3, Vector3(PI * 0.5, 0, 0))
	for s: float in [-1.0, 1.0]:
		_bar(b, Vector3(0.5 + s * 0.12, 0.97, 0.5), Vector3(0.5 + s * 0.12, gy + 0.25, 0.49), 0.011, Color(0.8, 0.16, 0.1), 5, MB.ROPE)
	# padded mallet leaning on the frame, tasselled
	_bar(b, Vector3(0.83, 0.1, 0.72), Vector3(0.88, 0.5, 0.56), 0.014, WL, 5)
	b.sph(0.045, 0.827, 0.12, 0.725, Color(0.8, 0.16, 0.1), MB.COTTON, Vector3(1, 1.2, 1), 7, 4)

## Ceremonial archway over a road that runs along z: 0 Malay, 1 Chinese, 2 Indian, 3 Bornean bamboo. Clear opening 0.74 x 0.95.
static func pintu_gerbang(b: MB, variant := 0) -> void:
	match variant:
		0:   # black and gold posts, carved lintel, three stepped roofs, yellow pennants
			for s: float in [-1.0, 1.0]:
				var x := 0.5 + s * 0.435
				b.box(0.125, 0.08, 0.3, x, 0, 0.5, STONEC, MB.STONE)
				for z: float in [0.4, 0.6]:
					b.box(0.062, 1.02, 0.062, x, 0.06, z, Color(0.36, 0.2, 0.12), MB.WOOD)
					b.box(0.078, 0.035, 0.078, x, 0.3, z, GOLD, MB.GOLD)
				b.box(0.03, 0.3, 0.15, x, 0.34, 0.5, Color(0.88, 0.66, 0.34), MB.CARVE)
			b.box(1.02, 0.055, 0.3, 0.5, 0.97, 0.5, Color(0.42, 0.24, 0.14), MB.WOOD)
			Models._h_card(b, 0.96, 0.13, 0.5, 1.03, 0.656, GOLD, MB.CARVE, 1.0)
			b.box(0.96, 0.13, 0.28, 0.5, 1.02, 0.505, Color(0.1, 0.32, 0.3), MB.WOOD)
			b.roof(1.14, 0.26, 0.6, 0.5, 1.14, 0.5, Color(0.5, 0.31, 0.22), false, 0.35, 0.12, 0.05, 0.045, MB.SHINGLE, true, Color(0.7, 0.44, 0.26), 0.1)
			b.box(0.44, 0.12, 0.2, 0.5, 1.32, 0.5, Color(0.88, 0.66, 0.34), MB.CARVE)
			b.roof(0.64, 0.2, 0.42, 0.5, 1.42, 0.5, Color(0.56, 0.34, 0.24), false, 0.35, 0.1, 0.04, 0.035, MB.SHINGLE, true, Color(0.7, 0.44, 0.26), 0.07)
			b.tube(PackedVector3Array([Vector3(0.17, 1.74, 0.5), Vector3(0.33, 1.645, 0.5), Vector3(0.67, 1.645, 0.5), Vector3(0.83, 1.74, 0.5)]), 0.02, GOLD, MB.GOLD, 4)
			Models._w_bud(b, 0.5, 1.64, 0.5, 1.2)
			for s: float in [-1.0, 1.0]:
				Models._finial(b, 0.5 + s * 0.54, 1.52, 0.5, false, GOLD)
				_bar(b, Vector3(0.5 + s * 0.435, 0.93, 0.62), Vector3(0.5 + s * 0.435, 0.95, 0.74), 0.012, GOLD, 4, MB.GOLD)
				Models._h_lantern(b, 0.5 + s * 0.435, 0.94, 0.725, 0.9, Color(1.0, 0.5, 0.14))   # hung before the posts: the way stays clear
		1:   # paifang: red columns on drum stones, painted beams, green tiled roofs
			var red := Color(0.72, 0.1, 0.07)
			for s: float in [-1.0, 1.0]:
				var x := 0.5 + s * 0.435
				b.box(0.12, 0.07, 0.34, x, 0, 0.5, GRANITE.lightened(0.12), MB.PLASTER)
				for z: float in [0.38, 0.62]:
					b.cyl(0.085, 0.085, 0.045, x - 0.0225, 0.14, z, GRANITE.lightened(0.24), MB.DRESSED, 10, Vector3(0, 0, -PI * 0.5))
				b.cyl(0.043, 0.048, 1.3, x, 0.05, 0.5, red, MB.WOOD, 9)
				b.cyl(0.056, 0.056, 0.03, x, 0.3, 0.5, GOLD, MB.GOLD, 9)
			for q: Array in [[0.95, 0.085, Color(0.1, 0.36, 0.42)], [1.17, 0.07, Color(0.1, 0.36, 0.42)]]:
				b.box(0.98, q[1], 0.075, 0.5, q[0], 0.5, q[2], MB.WOOD)
				Models._h_card(b, 0.78, float(q[1]) - 0.024, 0.5, float(q[0]) + 0.012, 0.541, GOLD, MB.CARVE, 1.7)
			b.box(0.8, 0.14, 0.03, 0.5, 1.035, 0.5, red, MB.WOOD)
			Models._c_plaque(b, 0.5, 1.02, 0.535, 0.32, 2, Color(0.08, 0.1, 0.18))
			for s: float in [-1.0, 1.0]:   # low wings of roof over the posts, high one in the middle
				b.roof(0.42, 0.13, 0.34, 0.5 + s * 0.35, 1.25, 0.5, Color(0.14, 0.46, 0.34), false, 0.35, 0.07, 0.03, 0.035, MB.TILE, true, red, 0.04)
			b.box(0.5, 0.17, 0.09, 0.5, 1.24, 0.5, red, MB.WOOD)
			Models._h_card(b, 0.46, 0.09, 0.5, 1.3, 0.549, GOLD, MB.CARVE, 1.2)
			b.roof(0.72, 0.2, 0.46, 0.5, 1.41, 0.5, Color(0.14, 0.46, 0.34), false, 0.4, 0.13, 0.05, 0.04, MB.TILE, true, red, 0.06)
			b.tube(PackedVector3Array([Vector3(0.12, 1.78, 0.5), Vector3(0.26, 1.67, 0.5), Vector3(0.5, 1.63, 0.5), Vector3(0.74, 1.67, 0.5), Vector3(0.88, 1.78, 0.5)]), 0.024, LIME, MB.LIMEWASH, 5)
			b.sph(0.042, 0.5, 1.69, 0.5, Color(1.0, 0.5, 0.12), MB.GLOW, Vector3.ONE, 8, 5)
			for s: float in [-1.0, 1.0]:
				_bar(b, Vector3(0.5 + s * 0.435, 0.9, 0.5), Vector3(0.5 + s * 0.435, 0.93, 0.66), 0.013, GOLD, 4, MB.GOLD)
				_redlantern(b, 0.5 + s * 0.435, 0.925, 0.645, 1.1)
		2:   # stone gopuram gate in bright paint, mango leaves and marigolds across the opening
			for s: float in [-1.0, 1.0]:
				var x := 0.5 + s * 0.435
				b.box(0.125, 0.1, 0.32, x, 0, 0.5, Color(0.66, 0.25, 0.17), MB.LIMEWASH)
				b.box(0.1, 0.86, 0.25, x, 0.1, 0.5, Color(0.95, 0.88, 0.72), MB.LIMEWASH, Vector3.ZERO, 0.1)
				for k in 5:   # painted bands
					b.box(0.106, 0.045, 0.256, x, 0.17 + 0.165 * k, 0.5, [Color(0.05, 0.5, 0.56), Color(0.86, 0.2, 0.36), Color(0.96, 0.62, 0.12)][k % 3], MB.LIMEWASH)
				b.box(0.125, 0.04, 0.3, x, 0.94, 0.5, GOLD, MB.GOLD)
			b.box(1.0, 0.11, 0.3, 0.5, 0.97, 0.5, Color(0.05, 0.42, 0.5), MB.LIMEWASH, Vector3.ZERO, 0.1)
			Models._h_card(b, 0.94, 0.08, 0.5, 0.985, 0.656, GOLD, MB.CARVE, 1.4)
			var y := 1.08
			for k in 3:
				y = Models._c_tier(b, 0.5, y, 0.5, 0.82 - 0.2 * k, 0.24 - 0.04 * k, 0.16 - 0.02 * k, k, 2)
			b.cyl(0.095, 0.095, 0.38, 0.31, y + 0.02, 0.5, Color(0.05, 0.5, 0.56), MB.LIMEWASH, 8, Vector3(0, 0, -PI * 0.5))
			for k in 3:
				Models._c_kalasam(b, 0.38 + 0.12 * k, y + 0.105, 0.5, 1.0)
			Models._c_mango(b, 0.14, 0.86, 0.97, 0.66, 0.065)
			for s: float in [-1.0, 1.0]:
				Models._c_garland(b, Vector3(0.5, 0.97, 0.672), Vector3(0.5 + s * 0.37, 0.97, 0.672), 0.05, 7, 0.018)
				Models._c_garland(b, Vector3(0.5 + s * 0.4, 0.97, 0.668), Vector3(0.5 + s * 0.4, 0.5, 0.65), 0.0, 6, 0.018)
				b.sph(0.03, 0.5 + s * 0.4, 0.48, 0.65, Color(0.86, 0.12, 0.42), MB.COTTON, Vector3.ONE, 6, 4)
				_bar(b, Vector3(0.5 + s * 0.46, 0.96, 0.62), Vector3(0.5 + s * 0.46, 0.97, 0.74), 0.01, GOLD, 4, MB.GOLD)
				_brasslamp(b, 0.5 + s * 0.46, 0.965, 0.73, 0.85)
		_:   # Borneo: clustered bamboo, crossed horns, woven band, hanging gongs and rice
			var bam := Props._g("b9ad58")
			for s: float in [-1.0, 1.0]:
				var x := 0.5 + s * 0.435
				for q: Vector2 in [Vector2(-0.022, 0.4), Vector2(0.022, 0.46), Vector2(-0.022, 0.54), Vector2(0.022, 0.6)]:
					b.cyl(0.032, 0.036, 1.12 + 0.08 * (1 if q.x > 0.0 else 0), x + q.x, 0, q.y, bam.darkened(0.12 if q.x > 0.0 else 0.0), MB.BAMBOO, 6, Vector3.ZERO, 0.3)
				for yy: float in [0.24, 0.62, 0.95]:
					b.box(0.135, 0.05, 0.28, x, yy, 0.5, [Color(0.13, 0.1, 0.1), Color(0.74, 0.12, 0.08)][int(yy * 10.0) % 2], MB.WEAVE)
					b.box(0.139, 0.014, 0.284, x, yy + 0.018, 0.5, GOLD, MB.WEAVE)
			for z: float in [0.42, 0.58]:
				b.cyl(0.03, 0.03, 1.1, -0.05, 1.03, z, bam.lightened(0.06), MB.BAMBOO, 7, Vector3(0, 0, -PI * 0.5))
				b.cyl(0.026, 0.026, 1.0, 0.0, 1.21, z, bam, MB.BAMBOO, 6, Vector3(0, 0, -PI * 0.5))
			b.box(0.92, 0.13, 0.13, 0.5, 1.055, 0.5, Color(0.8, 0.64, 0.38), MB.WEAVE)
			ModelsBorneo._frieze(b, 0.86, 0.11, 0.5, 1.065, 0.615)
			b.roof(1.16, 0.3, 0.62, 0.5, 1.2, 0.5, THATCHC, false, 0.25, 0.08, 0.0, 0.05, MB.THATCH, true, Color(0.8, 0.64, 0.38), 0.12)
			for s: float in [-1.0, 1.0]:
				ModelsBorneo._horns(b, 0.5 + s * 0.56, 1.56, 0.5, 0.26, s * 0.06, false, WM, GOLD, Color(0.74, 0.12, 0.08))
				for k in 4:   # sheaves of ripe rice
					ModelsBorneo._stalk(b, 0.5 + s * 0.435, 0.9, 0.66, 0.3 + 0.03 * k, PI * 0.5 + (k - 1.5) * 0.5)
				ModelsBorneo._lamp(b, 0.5 + s * 0.4, 0.98, 0.76, 1.1)

## Sundial (tiang matahari): marble dial with brass rings and gnomon on a fluted pedestal.
static func tiang_matahari(b: MB, _variant := 0) -> void:
	b.cyl(0.46, 0.47, 0.04, 0.5, 0, 0.5, Color(0.8, 0.7, 0.53), MB.STONE, 12)
	for k in 12:   # hour stones round the foot
		var a := TAU * k / 12.0
		b.box(0.09, 0.03, 0.05, 0.5 + cos(a) * 0.4, 0.035, 0.5 + sin(a) * 0.4, Color(0.12, 0.38, 0.4) if k % 3 == 0 else BRICKC, MB.DRESSED, Vector3(0, -a, 0))
	b.lathe(_pts([0.2, 0, 0.2, 0.05, 0.14, 0.08, 0.1, 0.12, 0.085, 0.36, 0.11, 0.42, 0.17, 0.46]), 0.5, 0.04, 0.5, LIME, MB.PLASTER, 8, Vector3.ZERO, 0.25)
	b.torus(0.107, 0.012, 0.5, 0.16, 0.5, GOLD, MB.GOLD, 10, 4)
	var old := _in(b, 0.5, 0.5, 0.5)
	b.base = b.base * Transform3D(Basis(Vector3(1, 0, -1).normalized(), 0.3), Vector3.ZERO)   # tipped toward the viewer
	b.cyl(0.27, 0.25, 0.045, 0, 0, 0, Color(0.93, 0.9, 0.82), MB.DRESSED, 20)
	ModelsHall._ring(b, 0, 0.05, 0, 0.235, 0.26, 24, [GOLD.darkened(0.1)], MB.GOLD)
	ModelsHall._ring(b, 0, 0.05, 0, 0.15, 0.158, 20, [Color(0.12, 0.38, 0.4)])
	for k in 12:
		var a := TAU * k / 12.0
		_petal(b, Vector3(0, 0.05, 0), a, 0.17, 0.222, 0.03, Color(0.62, 0.14, 0.1) if k % 3 == 0 else Color(0.2, 0.16, 0.14))
	ModelsHall._star(b, 0, 0.05, 0, 0.12, 0.045, 8, 0.0, GOLD, GOLD.darkened(0.3))
	b.extrude(_pts([-0.13, 0, 0.13, 0, 0.13, 0.2, 0.09, 0.13]), 0.016, 0, 0.048, 0, GOLD, MB.GOLD, Vector3(0, PI * 0.25, 0))
	b.base = old
	for k in 5:
		var a := PI * 0.25 + (k - 2) * 0.55
		Models._h_flower(b, 0.5 + cos(a) * 0.29, 0.5 + sin(a) * 0.29, 0.13, [Color(0.98, 0.58, 0.7), Color(1.0, 0.82, 0.26)][k % 2])

## Scholar's rock (gongshi): a leaning, waisted column of grey limestone that spreads into a cloud-shaped crest, eaten through with holes.
static func _taihu(b: MB, x: float, z: float, h: float, rng: RandomNumberGenerator) -> void:
	var c := Props._g("b9b8b4")
	var old := _in(b, x, 0, z, PI * 0.25)   # local x runs across the screen
	for q: Array in [[0.02, 0.0, 0.2, 0.26], [-0.07, 0.2, 0.12, 0.34], [0.0, 0.42, 0.11, 0.3], [0.09, 0.58, 0.17, 0.26], [0.22, 0.7, 0.1, 0.17], [-0.05, 0.72, 0.1, 0.36], [0.17, 0.16, 0.08, 0.3]]:
		Props._boulder(b, q[0], h * float(q[1]) - 0.03, 0.0, Vector3(q[2], h * float(q[3]), float(q[2]) * 0.72), c.darkened(rng.randf() * 0.2), rng, 0.12, 6)
	for q: Array in [[0.1, 0.71, 0.125, 0.055, 0.8], [-0.06, 0.4, 0.088, 0.032, 1.5], [0.02, 0.14, 0.145, 0.04, 0.8]]:
		var pts := PackedVector3Array()
		for k in 8:
			var a := TAU * k / 8.0
			pts.append(Vector3(float(q[0]) + cos(a) * float(q[3]) * (1.0 + 0.25 * sin(a * 2.0)), h * float(q[1]) + sin(a) * float(q[3]) * float(q[4]), q[2]))
		Models._w_poly(b, pts, Color(0.2, 0.2, 0.2), MB.COL, Vector3(0, 0, 1))
	b.base = old

## Trained tree in a shallow glazed tray, on a small stand.
static func _bonsai(b: MB, x: float, y: float, z: float, s: float, kind: int, rng: RandomNumberGenerator) -> void:
	var old := _in(b, x, y, z, PI * 0.25, s)
	b.box(0.34, 0.03, 0.2, 0, 0, 0, Color(0.32, 0.14, 0.09), MB.WOOD)
	Models._h_loft(b, 0.24, 0.12, 0.31, 0.18, 0.065, 0, 0.03, 0, [Color(0.12, 0.36, 0.5), Color(0.6, 0.24, 0.14)][kind % 2], MB.GLAZE)
	b.quad(0.3, 0.17, 0, 0.0955, 0, Props._g("6f8f3f"), MB.TURF)
	var bark := Props._g("7a5f49")
	var pts := PackedVector3Array([Vector3(-0.06, 0.09, 0), Vector3(0.03, 0.17, 0.01), Vector3(-0.03, 0.26, 0), Vector3(0.05, 0.36, 0)])
	b.tube(pts, 0.026, bark, MB.WOOD, 5, 0.011, 0.3, false)
	b.tube(PackedVector3Array([pts[1], Vector3(0.12, 0.22, 0.02)]), 0.012, bark, MB.WOOD, 4, 0.007, 0.3, false)
	b.tube(PackedVector3Array([pts[2], Vector3(-0.13, 0.31, 0.01)]), 0.012, bark, MB.WOOD, 4, 0.007, 0.3, false)
	for q: Array in [[0.05, 0.4, 0.0, 0.1], [0.14, 0.25, 0.02, 0.08], [-0.14, 0.33, 0.01, 0.085]]:
		b.sway = 0.08
		Props._mass(b, Vector3(q[0], q[1], q[2]), Vector3(q[3], float(q[3]) * 0.42, float(q[3]) * 0.85), 14, 0.055, _pal(0.32 if kind == 0 else 0.27), 0.2, 0.46, rng, 6)
		if kind == 1:
			for k in 4:
				var a := k * 1.7
				_bloom(b, Vector3(float(q[0]) + cos(a) * float(q[3]) * 0.6, float(q[1]) + float(q[3]) * 0.4, float(q[2]) + sin(a) * float(q[3]) * 0.5), Vector3.UP, 0.026, Color(0.98, 0.85, 0.4), Color(0.93, 0.36, 0.5))
	b.sway = 0.0
	b.base = old

## Scholar's rock garden (2x2): moon gate in a white wall, raked gravel round pierced rocks, bonsai on stands.
static func taman_batu(b: MB, _variant := 0) -> void:
	var rng := _rng(700)
	var white := Color(0.93, 0.9, 0.83)
	var tile := Color(0.3, 0.36, 0.37)
	# gravel court in a stone kerb, raked in long lines
	b.box(1.96, 0.03, 1.96, 1.0, 0, 1.0, GRANITE, MB.PLASTER, Vector3.ZERO, 0.1)
	b.box(1.8, 0.012, 1.66, 1.0, 0.026, 1.06, Color(0.68, 0.62, 0.5), MB.EARTH, Vector3.ZERO, 0.0)
	for k in 15:
		b.quad(1.76, 0.014, 1.0, 0.0405, 0.32 + 0.107 * k, Color(0.56, 0.5, 0.39), MB.EARTH)
	for q: Array in [[0.72, 0.98, 0.34], [1.5, 1.36, 0.2]]:   # ripples round the rocks
		_patch(b, q[0], 0.0425, q[1], q[2], Color(0.68, 0.62, 0.5), MB.EARTH, 18, 0.0, 0)
		for k in 3:
			var r := float(q[2]) * (1.0 - 0.2 * k)
			ModelsHall._ring(b, q[0], 0.045, q[1], r - 0.014, r, 20, [Color(0.55, 0.49, 0.38)])
	# wall along the back with a moon gate
	var zc := 0.13
	var mr := 0.3
	var mx := 1.3
	var top := 0.82
	for q: Vector2 in [Vector2(0.03, mx - mr), Vector2(mx + mr, 1.97)]:
		b.box(q.y - q.x, top, 0.12, (q.x + q.y) * 0.5, 0.02, zc, white, MB.PLASTER, Vector3.ZERO, 0.1)
	var cy := 0.4
	for k in 8:   # masonry above and below the circle, in slices
		var x0 := -mr + mr * 2.0 * k / 8.0
		var x1 := x0 + mr / 4.0
		var h := sqrt(maxf(0.0, mr * mr - pow((x0 + x1) * 0.5, 2.0)))
		b.box(mr / 4.0, top - cy - h + 0.02, 0.12, mx + (x0 + x1) * 0.5, cy + h, zc, white, MB.PLASTER, Vector3.ZERO, 0.0)
		if cy - h > 0.05:
			b.box(mr / 4.0, cy - h - 0.02, 0.12, mx + (x0 + x1) * 0.5, 0.02, zc, white, MB.PLASTER, Vector3.ZERO, 0.0)
	b.torus(mr, 0.03, mx, cy, zc, GRANITE.lightened(0.05), MB.DRESSED, 18, 4, Vector3(PI * 0.5, 0, 0))
	b.roof(2.04, 0.15, 0.32, 1.0, 0.84, zc, tile, false, 0.25, 0.05, 0.02, 0.03, MB.TILE, true, white, 0.05)
	b.tube(PackedVector3Array([Vector3(0.0, 1.05, zc), Vector3(0.4, 0.995, zc), Vector3(1.6, 0.995, zc), Vector3(2.0, 1.05, zc)]), 0.026, tile.darkened(0.2), MB.LIMEWASH, 5)
	# fan window, and a lantern each side of the gate
	var fan := PackedVector3Array()
	for k in 7:
		var a := PI * (0.2 + 0.1 * k)
		fan.append(Vector3(0.5 + cos(a) * 0.24, 0.32 + sin(a) * 0.24, zc + 0.064))
	for k in 4:
		var a := PI * (0.8 - 0.2 * k)
		fan.append(Vector3(0.5 + cos(a) * 0.1, 0.32 + sin(a) * 0.1, zc + 0.064))
	Models._w_poly(b, fan, Color(0.14, 0.38, 0.32), MB.CARVE, Vector3(0, 0, 1))
	Models._w_poly(b, PackedVector3Array([fan[0] - Vector3(0, 0, 0.003), fan[3] - Vector3(0, 0, 0.003), fan[6] - Vector3(0, 0, 0.003), fan[7] - Vector3(0, 0, 0.003), fan[10] - Vector3(0, 0, 0.003)]), LAMP, MB.GLOW, Vector3(0, 0, 1))
	for x: float in [mx - mr - 0.1, mx + mr + 0.12]:
		_redlantern(b, x, 0.8, zc + 0.17, 1.0)
	# rocks, moss, bamboo behind them
	_patch(b, 0.72, 0.05, 0.98, 0.27, Props._g("6f8f3f"), MB.TURF, 12, 0.25, 4)
	_taihu(b, 0.72, 0.96, 0.82, rng)
	Props._boulder(b, 0.98, 0.02, 1.12, Vector3(0.11, 0.14, 0.1), Props._g("b8b4ab"), rng, 0.4, 6)
	Props._boulder(b, 0.5, 0.02, 1.2, Vector3(0.09, 0.1, 0.08), Props._g("b8b4ab"), rng, 0.4, 6)
	_patch(b, 1.5, 0.05, 1.36, 0.13, Props._g("6f8f3f"), MB.TURF, 10, 0.2, 5)
	Props._boulder(b, 1.5, 0.0, 1.36, Vector3(0.12, 0.2, 0.1), Props._g("a9a59c"), rng, 0.4, 7)
	for k in 6:   # slim black bamboo
		var x := 0.16 + 0.05 * (k % 3) + 0.02 * k
		var z := 0.36 + 0.09 * (k >> 1)
		var h := 0.8 + 0.08 * (k % 4)
		b.sway = 0.15
		_bar(b, Vector3(x, 0.03, z), Vector3(x + 0.03, h, z + 0.03), 0.011, Props._g("7a8a42"), 4, MB.BAMBOO)
		b.sway = 0.35
		for q in 5:
			var a := q * 2.1 + k
			var d := Vector3(cos(a), -0.35, sin(a)).normalized()
			var p := Vector3(x + 0.02, h * (0.55 + 0.09 * q), z + 0.02)
			Props._leaf(b, p, p + d * 0.17, Vector3(-sin(a), 0, cos(a)) * 0.022, Vector3(d.x * 0.3, 1, d.z * 0.3), Props._g("4f8038"), Props._g("a8cc5e"), 0.35)
		b.sway = 0.0
	# bonsai: one on a tall stone table, two on low stands
	b.box(0.3, 0.035, 0.3, 1.68, 0.36, 0.62, GRANITE.lightened(0.2), MB.DRESSED)
	b.lathe(_pts([0.13, 0, 0.07, 0.06, 0.06, 0.24, 0.12, 0.33]), 1.68, 0.03, 0.62, GRANITE.lightened(0.12), MB.DRESSED, 8)
	_bonsai(b, 1.68, 0.395, 0.62, 1.15, 0, rng)
	b.box(0.5, 0.1, 0.26, 0.42, 0.03, 1.66, Color(0.4, 0.17, 0.1), MB.WOOD)
	_bonsai(b, 0.42, 0.13, 1.66, 1.1, 1, rng)
	# stepping stones in through the front, a drum stool
	for q: Array in [[1.12, 1.86, 0.1], [1.2, 1.64, 0.09], [1.13, 1.42, 0.09], [1.26, 1.1, 0.09], [1.3, 0.72, 0.09], [1.3, 0.46, 0.1]]:
		b.cyl(float(q[2]) * 0.92, q[2], 0.03, q[0], 0.036, q[1], GRANITE.lightened(0.16), MB.PLASTER, 7, Vector3(0, float(q[1]) * 9.0, 0))
	b.lathe(_pts([0.08, 0, 0.105, 0.07, 0.105, 0.13, 0.08, 0.2]), 1.76, 0.036, 1.72, Color(0.93, 0.94, 0.95), MB.GLAZE, 10)

## Little open-air stage (2x2) for buskers: low platform, painted back screen, mat, drum, gambus and hanging lamps.
# A painted sunset, with the lightest wash just above the ridgeline.
# All the brush shapes share the stage's solid surface.
static func _pentas_screen(b: MB, st: float) -> void:
	var first := b.solid.v.size()
	b.box(1.6, 0.86, 0.02, 1.0, st + 0.04, 0.13, Color.WHITE, MB.COTTON, Vector3.ZERO, 0.0)
	for i in range(first, b.solid.v.size()):
		var height := b.solid.v[i].y - st
		b.solid.c[i] = Color("ffb768").lerp(Color("fff2ca"), smoothstep(0.04, 0.90, height))
	# Thin clouds cut across the sun. Keep the centre clear of the overhead lamps.
	var sun := Vector3(1.24, 0.709, 0.144)
	Models._w_disc(b, sun, Vector3.BACK, 0.122, Color("f9c06c"), MB.COTTON, 24)
	Models._w_disc(b, sun + Vector3.BACK * 0.002, Vector3.BACK, 0.104, Color("f27b39"), MB.COTTON, 24)
	for q: Vector3 in [Vector3(0.6, 0.704, 0.18), Vector3(0.73, 0.68, 0.13), Vector3(1.40, 0.724, 0.12), Vector3(1.33, 0.661, 0.19), Vector3(1.135, 0.638, 0.09)]:
		var o := Vector3(q.x, q.y, 0.148)
		var w := Vector3.RIGHT * q.z
		var h := Vector3.UP * 0.007
		Models._w_poly(b, PackedVector3Array([o - w, o + h, o + w, o - h]), Color("ffde9d"), MB.COTTON, Vector3.BACK)
	# A distant pair of swifts in ink.
	for bird: Vector3 in [Vector3(0.725, 0.745, 0.054), Vector3(0.838, 0.665, 0.039)]:
		var o := Vector3(bird.x, bird.y, 0.148)
		for s: float in [-1.0, 1.0]:
			var wing := Vector3(s, 0.28 + s * 0.15, 0) * bird.z
			var arch := Vector3.UP * bird.z
			Models._w_poly(b, PackedVector3Array([o - arch * 0.09, o + wing * 0.48 + arch * 0.11, o + wing, o + wing * 0.42 + arch * 0.24, o + arch * 0.08]), Color("634338"), MB.COTTON, Vector3.BACK)
	var z := 0.15
	for q: Array in [[1.03, 0.68, 0.358, Color("8a9980")], [0.55, 0.62, 0.36, Color("43827c")], [1.3, 0.74, 0.3, Color("2e706d")], [0.92, 0.5, 0.24, Color("1d5157")]]:
		var hill := PackedVector3Array()
		for k in 17:
			var t := k / 16.0
			hill.append(Vector3(clampf(float(q[0]) + (t - 0.5) * float(q[1]) * 1.6, 0.21, 1.79), st + 0.05 + float(q[2]) * sin(t * PI), z))
		Models._w_poly(b, hill, q[3], MB.COTTON, Vector3.BACK)
		z += 0.003
	b.pattern(first, 0.5)

static func pentas_kecil(b: MB, _variant := 0) -> void:
	var st := 0.2
	var wood := Color(0.46, 0.28, 0.17)
	for q: Array in [[0.12, 0.12], [1.0, 0.12], [1.88, 0.12], [0.12, 1.32], [1.0, 1.32], [1.88, 1.32]]:
		b.box(0.1, 0.16, 0.1, q[0], 0, q[1], STONEC, MB.STONE)
	b.box(1.9, 0.05, 1.36, 1.0, 0.11, 0.72, wood.darkened(0.2), MB.WOOD)
	Models._w_planks(b, 0.03, 1.97, 0.02, 1.42, st, 9, true, WL, 0.045, 0.02)
	Models._h_card(b, 1.86, 0.1, 1.0, 0.055, 1.405, GOLD.darkened(0.05), MB.CARVE, 1.1)
	var o := _in(b, 1.955, 0.055, 0.72, PI * 0.5)
	Models._h_card(b, 1.3, 0.1, 0, 0, 0.0, GOLD.darkened(0.05), MB.CARVE, 1.1)
	b.base = o
	for k in 2:   # steps
		b.box(0.5, 0.075 * (2 - k), 0.13, 1.0, 0, 1.49 + 0.13 * k, WM, MB.WOOD)
	# four posts, roof over the back half
	for x: float in [0.16, 1.84]:
		for z: float in [0.12, 0.84]:
			Models._h_col(b, x, st, z, 0.98, Color(0.62, 0.17, 0.12), 0.026, GOLD, MB.GOLD)
	for z: float in [0.12, 0.84]:
		b.box(1.8, 0.05, 0.05, 1.0, 1.15, z, wood, MB.WOOD)
	for x: float in [0.16, 1.84]:
		b.box(0.05, 0.05, 0.8, x, 1.15, 0.48, wood, MB.WOOD)
	Models._h_strip(b, PackedVector3Array([Vector3(0.12, 1.16, 0.87), Vector3(1.88, 1.16, 0.87)]), 0.08, Vector3(0, 0, 1), GOLD, MB.CARVE, 1.5)
	Models._h_strip(b, PackedVector3Array([Vector3(1.87, 1.16, 0.86), Vector3(1.87, 1.16, 0.1)]), 0.08, Vector3(1, 0, 0), GOLD, MB.CARVE, 1.5)
	b.roof(2.06, 0.38, 1.04, 1.0, 1.19, 0.48, THATCHC, false, 0.32, 0.13, 0.05, 0.05, MB.THATCH, true, Color(0.78, 0.56, 0.32), 0.12)
	b.tube(PackedVector3Array([Vector3(0.0, 1.71, 0.48), Vector3(0.4, 1.6, 0.48), Vector3(1.6, 1.6, 0.48), Vector3(2.0, 1.71, 0.48)]), 0.032, THATCHC.darkened(0.35), MB.THATCH, 5)
	for s: float in [-1.0, 1.0]:
		Models._finial(b, 1.0 + s * 0.96, 1.67, 0.48)
	_pentas_screen(b, st)
	b.box(1.66, 0.05, 0.04, 1.0, st, 0.13, wood, MB.WOOD)
	for s: float in [-1.0, 1.0]:   # looped curtains
		b.sway = 0.06
		Models._w_poly(b, PackedVector3Array([Vector3(1.0 + s * 0.8, 1.14, 0.17), Vector3(1.0 + s * 0.3, 1.14, 0.17), Vector3(1.0 + s * 0.6, 0.78, 0.19), Vector3(1.0 + s * 0.66, 0.6, 0.19), Vector3(1.0 + s * 0.62, st + 0.02, 0.18), Vector3(1.0 + s * 0.8, st + 0.02, 0.18)]), Color(0.62, 0.07, 0.12), MB.SONGKET, Vector3(0, 0, 1))
		b.sway = 0.0
		Models._h_card(b, 0.17, 0.035, 1.0 + s * 0.72, 0.6, 0.198, GOLD, MB.GOLD)
		Models._h_lantern(b, 1.0 + s * 0.55, 1.13, 0.9, 1.2, Color(1.0, 0.5, 0.14))
	Models._h_lantern(b, 1.0, 1.13, 0.9, 1.2, Color(1.0, 0.36, 0.12))
	# mat and instruments: rebana on a stand, gendang, kompang, gambus on a cushion
	var deck := _in(b, 0, 0, -0.22)   # leave the front boards free for the players
	ModelsBorneo._mat(b, 1.0, st + 0.004, 0.9, 1.2, 0.62, Color(0.86, 0.75, 0.5), Color(0.62, 0.08, 0.13))
	Models._w_drum(b, 0.62, st + 0.02, 0.72, 0.12, 0.2, Color(0.66, 0.2, 0.12))
	b.cyl(0.05, 0.05, 0.05, 0.84, st + 0.045, 0.66, wood, MB.WOOD, 6)
	var o2 := _in(b, 0.78, st + 0.09, 0.98, 0.5)
	b.lathe(_pts([0.055, 0, 0.075, 0.1, 0.066, 0.24, 0.05, 0.3]), -0.15, 0, 0, Color(0.5, 0.26, 0.14), MB.WOOD, 9, Vector3(0, 0, -PI * 0.5))
	b.cyl(0.05, 0.05, 0.006, 0.15, 0, 0, Color(0.93, 0.85, 0.68), MB.LEATHER, 9, Vector3(0, 0, -PI * 0.5))
	b.cyl(0.071, 0.071, 0.02, -0.07, 0, 0, GOLD, MB.GOLD, 9, Vector3(0, 0, -PI * 0.5))
	b.base = o2
	b.box(0.26, 0.05, 0.2, 1.3, st + 0.02, 0.8, Color(0.12, 0.38, 0.4), MB.SONGKET)
	o2 = _in(b, 1.3, st + 0.09, 0.8, 0.5)   # gambus lying on its back
	b.sph(0.085, 0, 0, 0, Color(0.62, 0.34, 0.16), MB.WOOD, Vector3(1.45, 0.42, 0.95), 9, 4)
	b.cyl(0.024, 0.024, 0.004, 0.02, 0.036, 0, Color(0.16, 0.09, 0.06), MB.WOOD, 8)
	_bar(b, Vector3(0.1, 0.02, 0), Vector3(0.32, 0.03, 0), 0.017, Color(0.36, 0.18, 0.1), 5, MB.WOOD, 0.011)
	_bar(b, Vector3(0.31, 0.03, 0), Vector3(0.36, -0.02, 0), 0.015, GOLD, 4, MB.GOLD, 0.008)
	_bar(b, Vector3(-0.07, 0.042, 0), Vector3(0.31, 0.044, 0), 0.003, LIME, 3, MB.ROPE)
	b.base = o2
	b.cyl(0.095, 0.085, 0.045, 1.1, st + 0.02, 1.1, Color(0.6, 0.32, 0.18), MB.WOOD, 11)
	b.cyl(0.088, 0.088, 0.003, 1.1, st + 0.066, 1.1, Color(0.93, 0.85, 0.68), MB.LEATHER, 11)
	b.base = deck
	# Footlights between the two marks and at the wings, clear of a heel tap.
	for x: float in [0.2, 0.9, 1.1, 1.8]:
		b.lathe(_pts([0.025, 0, 0.04, 0.025, 0.034, 0.03]), x, st, 1.34, Color(0.66, 0.34, 0.2), MB.CLAY, 6)
		b.cyl(0.034, 0.038, 0.005, x, st + 0.026, 1.34, GOLD, MB.GOLD, 8)
		b.lathe(_pts([0.007, 0, 0.015, 0.014, 0.011, 0.029, 0, 0.053]), x, st + 0.03, 1.34, Color(1, 0.67, 0.16), MB.FIRE, 7, Vector3(0, 0, 0.13 * sin(x * 8)))
	b.lathe(_pts([0.04, 0, 0.07, 0.04, 0.062, 0.042]), 1.42, 0, 1.68, Color(0.4, 0.24, 0.14), MB.WOOD, 8)
	for k in 4:
		b.cyl(0.016, 0.016, 0.006, 1.41 + 0.018 * (k % 2), 0.035 + 0.004 * k, 1.67 + 0.018 * (k >> 1), GOLD, MB.GOLD, 6)
