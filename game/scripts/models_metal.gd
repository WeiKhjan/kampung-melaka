class_name ModelsMetal
extends RefCounted
## The metal chain: the Smelting House (relau, 2 x 2, front toward +z / +x), and what the Keris Smithy gains when it
## burns charcoal.
##
## Honest to the fifteenth century, after the account of 1433: tin ore is washed, smelted in a clay furnace and cast
## into small blocks, tied with rattan in tens and used as money. The blocks are plain tapered squares, not the
## animal shapes of later centuries. The fire is blown with the twin upright piston bellows (puputan): two hollowed
## trunks standing side by side, a plunger in each with feathers round its head to hold the air, worked by turns
## from a high seat.
##
## What MOVES is not in these meshes: the plungers are in the blower's own hands and the fire breathes with them
## (AnimsMetal); the metal in the moulds, bright and then grey, and the glow over a pour hang on the building
## (MetalScene). The places below are shared with both and with the routines in Life.WORK, so that a ladle tips
## where the mould is.

const WD := Models.WD
const WM := Models.WM
const WL := Models.WL
const BAMBOO := Models.BAMBOO
const BARK := Models.W_BARK
const CLAY := Color(0.72, 0.43, 0.28)     # the furnace, the pipes, the moulds
const BAKED := Color(0.5, 0.3, 0.22)      # clay the fire has been at
const TRUNK := Color(0.56, 0.38, 0.23)     # the hollowed trunks of the bellows
const RATTAN := Color(0.8, 0.66, 0.38)
const TIN := Color(0.8, 0.83, 0.88)
const HOT := Color(1.0, 0.72, 0.3)        # tin that still runs
const ORE := Color(0.41, 0.28, 0.21)
const COAL := Color(0.1, 0.09, 0.1)
const IRON := Color(0.33, 0.34, 0.38)
const SAND := Color(0.8, 0.7, 0.5)
const WATER := Color(0.36, 0.6, 0.64)
const FEATHER := Color(0.96, 0.94, 0.88)

# ---- the twin bellows, in the blower's own frame: the seat at the origin, the blower looks along +z, +x is the left hand
const LIFT := 0.12            # how far above the ground the blower is lifted by the high seat (Life.WORK gives it as the beat's height)
const CYL_X := 0.085          # the two trunks, either side of the middle
const CYL_Z := 0.17
const CYL_R := 0.058
const CYL_H := 0.4
const FIRE_Z := 0.47          # the fire they blow: its middle, before the seat ...
const FIRE_Y := 0.3           # ... and the height of its mouth
const ROD := 0.115            # the plunger's rod below the hand
const HAND_UP := 0.41          # a hand on its plunger, drawn up (above the blower's own feet) ...
const STROKE := 0.12          # ... and how far it is pushed down

# ---- the Smelting House: places in its plan (x toward the right, z toward the front; the roof stands over the back)
## (The camera looks down along x + z, so what is side by side on the screen differs in x - z: the blower sits at the
## left, the two trunks before the knees, the furnace at the right, none of them behind another.)
const SEAT := Vector3(0.725, 0.0, 1.304)  # the blower's high seat
const SEAT_F := 110.0                     # ... looking this way (degrees, as Life.WORK writes it): at the furnace
const FURN := Vector3(1.167, 0.0, 1.143)    # the furnace: SEAT and FIRE_Z along SEAT_F
const FURN_R := 0.2
const BASIN := Vector3(1.165, 0.0, 1.58)   # the clay basin before the tap hole, where the tin gathers and the ladle is filled
const POUR_AT := Vector3(1.14, 0.0, 1.79)  # the pourer, looking toward +x (f90): the basin at the left hand, the moulds before the feet
const MOULD_X := [1.4, 1.5]             # the moulds in their bed of sand: two rows ...
const MOULD_Z := [1.69, 1.79, 1.89]       # ... of three
const MOULDS := 6
const KNOCK_AT := Vector3(1.22, 0.0, 1.84)   # whoever knocks the cold blocks out, looking the same way (f90): never between the camera and the fire
const BOARD := Vector3(1.31, 0.0, 1.63)   # the board at their left hand, where ten blocks are tied into a bundle
const PILE := Vector3(1.84, 0.0, 1.3)     # the bundles that wait to be carried (SiteStock.SPOT)
const WASH_AT := Vector3(0.41, 0.0, 1.35) # the washer, looking toward the left (f270): the trough before the feet
const WASH_AT2 := Vector3(0.41, 0.0, 1.7)
const TROUGH := Vector3(0.2, 0.0, 1.52)   # ... lying along the plot's left edge
const TROUGH_LEN := 0.7

# ---- the Keris Smithy with charcoal: where its twin bellows stand (every level), and the basket of charcoal
# (before the rack of blades at the left, clear of the grinding wheel and of the pavilion of the third level)
const SMITH_SEAT := Vector3(0.2, 0.0, 1.64)
const SMITH_F := 95.0
const SMITH_COAL := Vector3(0.44, 0.0, 1.93)

static func build(b: MB, id: String, lvl: int) -> void:
	match id:
		"relau": _relau(b, lvl)
		"relau_hot": fill(b, true)
		"relau_cold": fill(b, false)
		"tukang_puputan":
			puputan(b)
			hearth(b, 0.0, FIRE_Z, 0.105, true)
		"tukang_arang": coal_basket(b, 0, 0, 1.25)

## Where mould k stands in the Smelting House's plan: the row nearer the furnace first.
static func mould_at(k: int) -> Vector3:
	return Vector3(MOULD_X[k / 3], 0.0, MOULD_Z[k % 3])

## The way somebody at `at` looking along `f` (degrees) sees a point of the plan: x to their left hand, z before them.
static func seen(at: Vector3, f: float, p: Vector3) -> Vector3:
	var a := deg_to_rad(f)
	var d := p - at
	return Vector3(d.x * cos(a) - d.z * sin(a), d.y, d.x * sin(a) + d.z * cos(a))

# ---------- pieces ----------

## The twin piston bellows with its high seat, in the blower's frame, standing on y = 0.
static func puputan(b: MB) -> void:
	# the seat: a plank on four splayed legs, a bar for the feet
	var top := LIFT + 0.148
	b.box(0.21, 0.024, 0.12, 0, top - 0.024, -0.025, WM, MB.WOOD)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			Models._w_bar(b, Vector3(sx * 0.115, 0, -0.025 + sz * 0.075), Vector3(sx * 0.085, top - 0.02, -0.025 + sz * 0.04), 0.014, WD, 5)
		Models._w_bar(b, Vector3(sx * 0.1, top * 0.42, -0.025 - 0.058), Vector3(sx * 0.1, top * 0.42, -0.025 + 0.058), 0.009, WD.lightened(0.1), 4)
	Models._w_bar(b, Vector3(-0.115, LIFT + 0.022, 0.058), Vector3(0.115, LIFT + 0.022, 0.058), 0.011, WL, 5, -1.0, MB.WOOD, true)
	for sx: float in [-1.0, 1.0]:
		Models._w_bar(b, Vector3(sx * 0.108, 0, 0.062), Vector3(sx * 0.108, LIFT + 0.03, 0.058), 0.011, WD, 4)
	# the two trunks: hollow, open at the top, hooped with rattan, a clay pipe from the foot of each to the fire
	for s: float in [-1.0, 1.0]:
		b.lathe(PackedVector2Array([Vector2(CYL_R + 0.006, 0), Vector2(CYL_R, 0.05), Vector2(CYL_R, CYL_H), Vector2(CYL_R - 0.013, CYL_H), Vector2(CYL_R - 0.015, CYL_H * 0.45)]), s * CYL_X, 0, CYL_Z, TRUNK.lightened(0.05 if s > 0.0 else 0.0), MB.WOOD, 10)
		b.cyl(CYL_R - 0.014, CYL_R - 0.014, 0.004, s * CYL_X, CYL_H * 0.45, CYL_Z, Color(0.07, 0.05, 0.04), MB.COL, 8)   # the dark inside
		for q in 3:
			b.torus(CYL_R + 0.003, 0.0065, s * CYL_X, 0.07 + 0.13 * q, CYL_Z, RATTAN, MB.ROPE, 10, 3)
		b.tube(PackedVector3Array([Vector3(s * CYL_X, 0.035, CYL_Z + CYL_R - 0.01), Vector3(s * CYL_X * 0.6, 0.04, CYL_Z + CYL_R + 0.05), Vector3(s * 0.016, 0.05, FIRE_Z - 0.1)]), 0.017, CLAY.darkened(0.06), MB.CLAY, 6)
	b.box(CYL_X * 2.0 + 0.04, 0.02, 0.03, 0, CYL_H * 0.62, CYL_Z - CYL_R - 0.012, WD, MB.WOOD)   # a tie between them

## The plunger of one trunk, as it is held: the grip at the origin, the rod going down to the head with its ring of
## feathers (they hold the air on the way down and let it by on the way up).
static func plunger(b: MB) -> void:
	b.tube(PackedVector3Array([Vector3(-0.034, 0, 0), Vector3(0.034, 0, 0)]), 0.0095, WD, MB.WOOD, 6)
	b.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0, -ROD, 0)]), 0.0075, BAMBOO.darkened(0.12), MB.BAMBOO, 5)
	b.cyl(CYL_R - 0.02, CYL_R - 0.02, 0.014, 0, -ROD - 0.014, 0, WM, MB.WOOD, 9)
	for k in 9:
		var a := TAU * k / 9.0
		Models._w_bar(b, Vector3(cos(a) * (CYL_R - 0.03), -ROD - 0.004, sin(a) * (CYL_R - 0.03)), Vector3(cos(a) * (CYL_R - 0.016), -ROD + 0.026, sin(a) * (CYL_R - 0.016)), 0.008, FEATHER.darkened(0.08 * (k % 2)), 3, 0.003, MB.FEATHER)

## The clay furnace of the Smelting House standing at (x, z): waist-high, open at the top, a tap hole low on the side
## `tap` (radians from +x toward +z).
static func furnace(b: MB, x: float, z: float, r: float, tap: float, seg := 12) -> void:
	b.lathe(PackedVector2Array([Vector2(r * 1.06, 0), Vector2(r, 0.05), Vector2(r * 0.97, 0.14), Vector2(r * 0.84, 0.25), Vector2(r * 0.68, FIRE_Y), Vector2(r * 0.52, FIRE_Y), Vector2(r * 0.5, FIRE_Y - 0.05)]), x, 0, z, CLAY, MB.CLAY, seg)
	b.torus(r * 0.6, 0.012, x, FIRE_Y - 0.004, z, BAKED, MB.CLAY, seg, 4)   # the rim, burnt dark
	b.smoke(x, FIRE_Y - 0.03, z, Smoke.FURNACE, 4.2 * r)
	b.cyl(r * 0.5, r * 0.5, 0.004, x, FIRE_Y - 0.05, z, Color(0.95, 0.34, 0.08), MB.FIRE, 10)   # the bed of coals, deep in the mouth
	for k in 7:
		var a := k * 2.4
		b.box(0.034, 0.024, 0.03, x + cos(a) * r * 0.07 * (k % 4), FIRE_Y - 0.048, z + sin(a) * r * 0.07 * (k % 4), Color(1.0, 0.52, 0.14) if k % 3 else COAL.lightened(0.08), MB.FIRE if k % 3 else MB.WOOD, Vector3(0.2, a, 0.2))
	for q in 2:   # two bands of rattan and clay keep it from cracking
		b.torus(r * (1.0 - 0.09 * q), 0.007, x, 0.07 + 0.1 * q, z, BAKED.lightened(0.1), MB.CLAY, seg, 3)
	# the tap hole: a small glowing arch, a lip of clay under it
	var old := Models._h_in(b, x, 0, z, PI * 0.5 - tap)
	Models._c_arch(b, 0.1, 0.1, 0, 0.012, r * 1.0, Color(1.0, 0.5, 0.1), MB.FIRE)
	b.flame(0, 0.014, r + 0.006, 0.045, 0.075, 2)
	Models._c_archrim(b, 0.1, 0.1, 0, 0.012, r * 0.995, 0.014, BAKED, MB.CLAY)
	b.box(0.05, 0.016, 0.07, 0, 0.0, r + 0.03, CLAY.darkened(0.1), MB.CLAY)
	b.base = old

## The smith's small hearth at (x, z): its mouth as high as the furnace's, so that the same bellows blow it.
static func hearth(b: MB, x: float, z: float, r: float, coals := true) -> void:
	b.lathe(PackedVector2Array([Vector2(r * 1.1, 0), Vector2(r, 0.06), Vector2(r * 0.9, 0.2), Vector2(r * 0.75, FIRE_Y), Vector2(r * 0.6, FIRE_Y), Vector2(r * 0.55, FIRE_Y - 0.04)]), x, 0, z, CLAY.darkened(0.05), MB.CLAY, 9)
	b.torus(r * 0.68, 0.009, x, FIRE_Y - 0.003, z, BAKED, MB.CLAY, 9, 3)
	if coals:
		b.cyl(r * 0.56, r * 0.56, 0.004, x, FIRE_Y - 0.04, z, Color(0.95, 0.34, 0.08), MB.FIRE, 8)
		for k in 5:
			var a := k * 2.4
			b.box(0.026, 0.02, 0.024, x + cos(a) * r * 0.1 * (k % 3), FIRE_Y - 0.038, z + sin(a) * r * 0.1 * (k % 3), Color(1.0, 0.52, 0.14) if k % 2 else COAL.lightened(0.08), MB.FIRE if k % 2 else MB.WOOD, Vector3(0.2, a, 0.2))

## One clay mould in the sand at the origin: a small square trough, tapering down.
static func mould(b: MB, x: float, z: float) -> void:
	b.box(0.082, 0.03, 0.082, x, 0.0, z, CLAY, MB.CLAY)
	b.box(0.058, 0.004, 0.058, x, 0.028, z, BAKED.darkened(0.25), MB.CLAY)

## What lies in a mould (the mould's middle at the origin): tin that still glows, or the grey block it has set to.
static func fill(b: MB, hot: bool) -> void:
	if hot:
		b.box(0.056, 0.006, 0.056, 0, 0.0285, 0, HOT, MB.FIRE)
		b.box(0.03, 0.003, 0.03, 0, 0.0345, 0, Color(1.0, 0.9, 0.6), MB.FIRE)
	else:
		b.box(0.056, 0.007, 0.056, 0, 0.0285, 0, TIN, MB.GOLD)

## One block of tin, a plain tapered square, its broad face down on y = 0.
static func block(b: MB, x: float, y: float, z: float, ry := 0.0, s := 1.0, tone := 0.0) -> void:
	var old := Models._h_in(b, x, y, z, ry)
	b.extrude(PackedVector2Array([Vector2(-0.03, 0) * s, Vector2(0.03, 0) * s, Vector2(0.024, 0.014) * s, Vector2(-0.024, 0.014) * s]), 0.058 * s, 0, 0, 0, TIN.darkened(0.1 + tone), MB.GOLD)
	b.base = old

## Ten blocks tied with rattan: two columns of five, standing on y = 0 at (x, z).
static func bundle(b: MB, x: float, y: float, z: float, ry := 0.0, s := 1.0) -> void:
	var old := Models._h_in(b, x, y, z, ry)
	for k in 10:
		block(b, 0.0, (k / 2) * 0.0145 * s, (k % 2 - 0.5) * 0.066 * s, 0.05 * sin(k * 1.9), s, 0.05 * (k % 3))
	for z2: float in [-0.033 * s, 0.033 * s]:
		b.box(0.068 * s, 0.078 * s, 0.007 * s, 0, -0.002, z2, RATTAN, MB.ROPE)
	b.box(0.009 * s, 0.08 * s, 0.134 * s, 0, -0.003, 0, RATTAN.darkened(0.12), MB.ROPE)
	b.base = old

## A basket heaped with charcoal at (x, z).
static func coal_basket(b: MB, x: float, z: float, s := 1.0) -> void:
	b.lathe(PackedVector2Array([Vector2(0.06, 0) * s, Vector2(0.095 * s, 0.07 * s), Vector2(0.09 * s, 0.12 * s)]), x, 0, z, RATTAN.darkened(0.2), MB.WEAVE, 9)
	b.torus(0.09 * s, 0.008 * s, x, 0.12 * s, z, RATTAN.darkened(0.05), MB.ROPE, 9, 3)
	b.sph(0.082 * s, x, 0.1 * s, z, COAL, MB.WOOD, Vector3(1, 0.55, 1), 8, 4, 0.3, 3)
	for k in 7:
		b.box(0.034 * s, 0.024 * s, 0.03 * s, x + cos(k * 1.3) * 0.045 * s, (0.125 + 0.012 * (k % 2)) * s, z + sin(k * 1.3) * 0.045 * s, COAL.lightened(0.06 + 0.04 * (k % 3)), MB.WOOD, Vector3(0.4, k * 0.9, 0.3))

## A basket of washed ore at (x, z): dark, heavy, a grain glinting here and there.
static func ore_basket(b: MB, x: float, z: float, s := 1.0) -> void:
	b.lathe(PackedVector2Array([Vector2(0.055, 0) * s, Vector2(0.09 * s, 0.08 * s), Vector2(0.088 * s, 0.11 * s)]), x, 0, z, RATTAN.darkened(0.08), MB.WEAVE, 9)
	b.torus(0.088 * s, 0.008 * s, x, 0.11 * s, z, RATTAN.darkened(0.3), MB.ROPE, 9, 3)
	b.sph(0.08 * s, x, 0.1 * s, z, ORE, MB.EARTH, Vector3(1, 0.5, 1), 8, 4, 0.3, 5)
	for k in 6:
		b.sph(0.02 * s, x + cos(k * 2.4) * 0.04 * s, 0.128 * s, z + sin(k * 2.4) * 0.04 * s, ORE.lightened(0.07 * (k % 3)), MB.CRAG, Vector3(1.1, 0.8, 1), 5, 3, 0.3, k)
	for k in 3:
		b.sph(0.008 * s, x + cos(1.0 + k * 2.0) * 0.045 * s, 0.14 * s, z + sin(1.0 + k * 2.0) * 0.045 * s, Color(0.93, 0.95, 1.0), MB.GOLD, Vector3.ONE, 4, 3)

## The washing trough: half a hollowed trunk let into the ground along x, water standing in it, its middle at (x, z).
static func trough(b: MB, x: float, z: float, ln: float) -> void:
	b.box(ln, 0.034, 0.24, x, 0.0, z, BARK.lightened(0.1), MB.WOOD)
	b.box(ln - 0.05, 0.004, 0.18, x, 0.0325, z, WATER, MB.GLAZE)
	for s: float in [-1.0, 1.0]:
		b.box(0.03, 0.05, 0.26, x + s * ln * 0.5, 0.0, z, BARK, MB.WOOD)
	# black sand washed out along its lip, and the spout of split bamboo that feeds it
	for k in 6:
		b.sph(0.022, x - ln * 0.4 + k * ln * 0.16, 0.035, z + 0.118, ORE.lightened(0.05 * (k % 3)), MB.CRAG, Vector3(1.3, 0.35, 0.8), 5, 3, 0.3, k)
	Models._w_bar(b, Vector3(x - ln * 0.5 - 0.3, 0.2, z - 0.06), Vector3(x - ln * 0.5 + 0.03, 0.075, z), 0.02, BAMBOO, 5, -1.0, MB.BAMBOO)
	for k in 2:
		Models._w_bar(b, Vector3(x - ln * 0.5 - 0.24 + k * 0.03, 0, z - 0.09 + k * 0.08), Vector3(x - ln * 0.5 - 0.2, 0.2, z - 0.045), 0.011, WD, 4)

## The bed of sand with its six moulds, the basin before the tap, the board where blocks are tied: in the plan.
static func casting_floor(b: MB) -> void:
	var mx := (float(MOULD_X[0]) + float(MOULD_X[1])) * 0.5
	b.box(0.25, 0.014, 0.36, mx, 0.0, MOULD_Z[1], SAND, MB.EARTH, Vector3.ZERO, 0.1)
	for k in MOULDS:
		var p := mould_at(k)
		mould(b, p.x, p.z)
	# the basin: the tin runs into it from the tap hole and is ladled out
	b.lathe(PackedVector2Array([Vector2(0.05, 0), Vector2(0.07, 0.03), Vector2(0.066, 0.045), Vector2(0.052, 0.045), Vector2(0.04, 0.02)]), BASIN.x, 0, BASIN.z, CLAY.darkened(0.12), MB.CLAY, 10)
	b.cyl(0.05, 0.05, 0.003, BASIN.x, 0.036, BASIN.z, HOT, MB.FIRE, 10)
	var from := FURN.z + FURN_R   # the runnel: tin creeping from the tap hole down into the basin, between two lips of clay
	b.box(0.032, 0.01, BASIN.z - from - 0.02, FURN.x, 0.01, (from + BASIN.z) * 0.5 - 0.01, HOT.darkened(0.1), MB.FIRE)
	for s: float in [-1.0, 1.0]:
		b.box(0.018, 0.024, BASIN.z - from - 0.07, FURN.x + s * 0.026, 0.0, (from + BASIN.z) * 0.5 - 0.035, CLAY.darkened(0.12), MB.CLAY)
	# the board: loose blocks waiting for their rattan
	b.box(0.12, 0.018, 0.17, BOARD.x, 0.0, BOARD.z, WM, MB.WOOD)
	for k in 5:
		block(b, BOARD.x + 0.02, 0.018 + 0.0145 * (k / 2), BOARD.z - 0.045 + 0.064 * (k % 2), 0.06 * k, 1.0, 0.04 * (k % 3))
	b.torus(0.04, 0.006, BOARD.x - 0.03, 0.024, BOARD.z + 0.05, RATTAN, MB.ROPE, 9, 3)
	b.torus(0.03, 0.006, BOARD.x - 0.03, 0.034, BOARD.z + 0.05, RATTAN.lightened(0.08), MB.ROPE, 9, 3)

# ---------- the Smelting House ----------

static func _relau(b: MB, lvl: int) -> void:
	var post: Color = [WD, Color(0.42, 0.27, 0.16), Color(0.46, 0.22, 0.13)][lvl - 1]
	var trim: Color = [WM, Color(0.9, 0.78, 0.52), Color(0.94, 0.72, 0.32)][lvl - 1]
	# the yard: trodden earth, burnt dark round the furnace, pale sand where the tin is cast
	b.cyl(1.0, 1.04, 0.012, 1.0, 0, 1.02, Color(0.6, 0.47, 0.34), MB.EARTH, 14)
	b.cyl(0.4, 0.46, 0.015, FURN.x - 0.06, 0, FURN.z + 0.02, Color(0.4, 0.31, 0.25), MB.EARTH, 12)
	if lvl >= 2:   # a floor of laterite under the roof
		b.box(1.66, 0.03, 0.78, 1.0, 0.0, 0.5, Color(0.7, 0.42, 0.3), MB.BRICK)
	# ---- the roof: an open shed over the stores at the back; the fire stands out before it, clear of the thatch
	var x0 := 0.2
	var x1 := 1.8
	var z0 := 0.16
	var z1 := 0.84
	var ph := 0.78 + 0.05 * lvl
	for k in 3:
		for r in 2:
			var px := x0 + (x1 - x0) * k / 2.0
			var pz := z0 if r == 0 else z1
			b.cyl(0.03, 0.036, ph, px, 0, pz, post, MB.WOOD, 7)
			b.torus(0.034, 0.006, px, ph - 0.05, pz, RATTAN, MB.ROPE, 7, 3)
			if lvl == 3 and r == 1:
				Models._h_card(b, 0.05, 0.16, px, ph - 0.24, pz + 0.034, trim, MB.CARVE, 1.6)
	for z: float in [z0, z1]:
		Models._w_bar(b, Vector3(x0 - 0.1, ph, z), Vector3(x1 + 0.1, ph, z), 0.028, post, 6, -1.0, MB.WOOD, true)
	for k in 3:
		var px := x0 + (x1 - x0) * k / 2.0
		Models._w_bar(b, Vector3(px, ph + 0.03, z0 - 0.08), Vector3(px, ph + 0.03, z1 + 0.08), 0.024, post, 6, -1.0, MB.WOOD, true)
	var cx := (x0 + x1) * 0.5
	var cz := (z0 + z1) * 0.5
	var ro := {"vent": lvl >= 2, "fin": lvl == 3, "fret": lvl >= 2, "trim": trim, "screen": trim, "thick": 0.05, "gable": Color(0.55, 0.42, 0.27), "inset": 0.1}
	Models._h_roof(b, x1 - x0 + 0.36, 0.4 + 0.04 * lvl, z1 - z0 + 0.3, cx, ph + 0.05, cz, Models._th(1), false, 0.09, ro)
	if lvl == 3:   # a second, smaller roof over the ridge lets the heat out
		Models._h_roof(b, 0.8, 0.18, 0.46, cx, ph + 0.5, cz, Models._th(1).lightened(0.05), false, 0.05, {"trim": trim, "vent": false, "fin": true, "thick": 0.035})
	b.box(x1 - x0, 0.5, 0.03, cx, 0.0, z0 + 0.02, Color(0.8, 0.66, 0.42), MB.WEAVE)   # a back wall of woven bamboo
	# ---- under the roof: charcoal in baskets, ore as it comes from the mine, spare moulds, the tools
	for k in 2 + lvl:
		coal_basket(b, 0.34 + 0.2 * (k % 3), 0.42 + 0.18 * (k / 3), 1.15)
	for k in 1 + lvl:
		ore_basket(b, 1.02 + 0.2 * (k % 2), 0.4 + 0.2 * (k / 2), 1.2)
	for k in 2 + lvl * 2:   # spare moulds, stacked two deep
		b.box(0.08, 0.03, 0.08, 1.5 + 0.09 * (k % 3), 0.03 * (k / 3), 0.66, CLAY.darkened(0.04 * (k % 2)), MB.CLAY)
	if lvl >= 2:   # bundles that have been counted, on a low rack: ten blocks each, tied with rattan
		b.box(0.5, 0.03, 0.2, 1.55, 0.06, 0.36, WM, MB.WOOD)
		for k in 2 * lvl:
			bundle(b, 1.4 + 0.15 * (k % 3), 0.09 + 0.075 * (k / 3), 0.36, PI * 0.5, 1.1)
	# a ladle and tongs on two pegs of the front post, a coil of rattan beside
	Models._w_bar(b, Vector3(x1 - 0.03, ph - 0.2, z1 + 0.04), Vector3(x1 - 0.03, ph - 0.52, z1 + 0.05), 0.008, IRON, 4, -1.0, MB.IRON)
	b.sph(0.03, x1 - 0.03, ph - 0.54, z1 + 0.05, IRON, MB.IRON, Vector3(1, 0.6, 1), 6, 4)
	ModelsWood.rattan(b, cx, ph - 0.18, z1 + 0.04, 0.07)
	Models._w_lantern(b, x0 + 0.1, ph - 0.04, z1 + 0.02, 0.04 + 0.006 * lvl, Color(1.0, 0.68, 0.3))
	# ---- before the roof: the bellows on their high seat, the furnace, the casting floor, the washing trough
	var old := Models._h_in(b, SEAT.x, 0, SEAT.z, deg_to_rad(SEAT_F))
	puputan(b)
	b.base = old
	furnace(b, FURN.x, FURN.z, FURN_R, PI * 0.5)
	if lvl == 3:   # a second mouth: a smaller furnace built against the first, fed by the same blast
		furnace(b, FURN.x + 0.38, FURN.z - 0.12, FURN_R * 0.72, 0.9, 9)
		b.tube(PackedVector3Array([Vector3(FURN.x + 0.14, 0.06, FURN.z - 0.04), Vector3(FURN.x + 0.28, 0.06, FURN.z - 0.09)]), 0.02, CLAY.darkened(0.06), MB.CLAY, 6)
	casting_floor(b)
	if lvl >= 2:   # more moulds: a second bed, filled when the first is full
		b.box(0.14, 0.018, 0.36, 1.68, 0.0, 1.84, SAND, MB.EARTH, Vector3.ZERO, 0.1)
		for k in 2 + (lvl - 2):
			mould(b, 1.68, 1.74 + 0.1 * k)
	old = Models._h_in(b, TROUGH.x, 0, TROUGH.z, -PI * 0.5)   # (along z, its spout at the back)
	trough(b, 0, 0, TROUGH_LEN)
	b.base = old
	# a heap of ore at the trough's end, waiting to be washed, and the washing tray leaning on it
	b.sph(0.14, 0.24, 0.0, 1.97, ORE.lightened(0.04), MB.EARTH, Vector3(1, 0.45, 0.9), 8, 4, 0.4, 2)
	for k in 5:
		b.sph(0.03, 0.16 + 0.05 * k, 0.03, 1.95 + 0.04 * (k % 2), ORE.lightened(0.05 * (k % 3)), MB.CRAG, Vector3(1.1, 0.7, 1), 5, 3, 0.4, k)
	b.lathe(PackedVector2Array([Vector2(0.002, 0.0), Vector2(0.06, 0.008), Vector2(0.11, 0.034), Vector2(0.1, 0.034), Vector2(0.05, 0.014)]), 0.42, 0.03, 1.97, WL, MB.WOOD, 12, Vector3(0, 0, -1.0))
	# slag knocked out of the furnace, behind it
	for k in 4:
		b.sph(0.03 + 0.008 * (k % 2), FURN.x - 0.1 + 0.07 * k, 0.0, FURN.z - 0.25 - 0.02 * (k % 2), Color(0.3, 0.27, 0.27).lightened(0.06 * k), MB.CRAG, Vector3(1.2, 0.5, 1), 5, 3, 0.5, k)
	for k in 3:
		Models._w_blades(b, [0.08, 1.93, 1.9][k], 0, [1.1, 1.2, 0.2][k], 4, 0.12, k + 410)
