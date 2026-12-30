class_name ModelsPen
extends RefCounted
## The Livestock Pen as it is seen: a fenced yard for ONE water buffalo (PenBeast, the animal itself, is alive and is no
## part of this model). In the yard, at every level: the shelter with its straw bed, the fodder rack and the water trough
## along the right-hand fence, the washing corner with the big water jar, and the mud wallow. A higher level shows a
## better shelter, a fuller rack and a deeper wallow; never more animals.
##   The places below are in the plot's own frame (x to the right, z toward the gate), and PenBeast reads them: where the
## animal eats, drinks, wallows, sleeps and is yoked, and what stands in its way.
##   (Where people can WALK in the yard is still read off the yard as it was laid out before, Models "kandang_ways": see
## Solid.of. So the workers' ways, and with them the dice of a seeded run, fall as they always did.)

const RACK := Vector2(1.76, 0.48)          # middle of the fodder rack (it runs along the fence)
const TROUGH := Vector2(1.44, 0.25)        # middle of the water trough (it lies along the back fence)
const WALLOW := Vector2(0.45, 1.5)         # middle of the mud wallow (nobody's way goes through that corner)
const WALLOW_R := [0.0, 0.27, 0.31, 0.31]  # by level: how far the mud reaches
const FLOOR := Vector2(1.5, 1.42)          # middle of the stone washing floor (from level 2)
const BED := Vector2(0.66, 0.6)            # the straw under the shelter's roof
## What grows in the yard (it grazes at it and brushes past it: nothing it has to keep off).
const GRASS: Array[Vector2] = [Vector2(0.05, 0.6), Vector2(1.95, 0.5), Vector2(0.6, 1.95), Vector2(1.5, 1.95), Vector2(1.95, 1.2), Vector2(0.05, 1.2),
	Vector2(0.2, 1.1), Vector2(0.2, 0.98), Vector2(1.82, 0.94), Vector2(1.83, 1.06)]
const RUSHES: Array[Vector2] = [Vector2(0.16, 1.36), Vector2(0.16, 1.49), Vector2(0.16, 1.62)]   # by the wallow, at the third level
const JAR := Vector2(1.75, 1.76)           # the washing corner: water jar, bucket, coir brush
const YOKE := Vector2(1.0, 1.5)            # where it stands to be yoked, its head toward the gate (+z)
const GATE := Vector2(1.0, 1.9)

## What stands in the animal's way, as rectangles [x0, z0, x1, z1]; the fence is the yard's edge (0.1 .. 1.9).
const BLOCKS: Array[Rect2] = [
	Rect2(0.1, 0.1, 1.08, 0.17),     # the shelter's back wall
	Rect2(0.1, 0.2, 0.14, 0.7),      # ... its side wall
	Rect2(0.19, 0.83, 0.07, 0.07),   # ... the two posts at its open front
	Rect2(1.08, 0.83, 0.07, 0.07),
	Rect2(1.08, 0.2, 0.07, 0.08),    # ... and the one at the back corner
	Rect2(1.62, 0.14, 0.28, 0.56),   # the fodder rack, and the corner behind it (a sheaf stands there at the third level)
	Rect2(1.2, 0.14, 0.48, 0.21),    # the trough
	Rect2(1.63, 1.64, 0.27, 0.26),   # the washing corner: the jar
	Rect2(1.76, 1.44, 0.14, 0.2),    # ... and its bench
]

## How high the ground lies at a place of the yard (the washing floor is a step up).
static func ground(p: Vector2, lv: int) -> float:
	if lv >= 2:
		var d := p.distance_to(FLOOR)
		if d < 0.4:
			return lerpf(0.036, 0.01, smoothstep(0.3, 0.4, d))
	return 0.012

static func build(b: MB, lv: int) -> void:
	var wd := Models.WD
	var wm := Models.WM
	var wl := Models.WL
	var straw := Models.W_STRAW
	b.quad(1.76, 1.76, 1.0, 0.01, 1.0, Color(0.6, 0.49, 0.34), MB.EARTH)
	b.cyl(0.42, 0.46, 0.014, 0.95, 0, 1.38, Color(0.68, 0.56, 0.39), MB.EARTH, 11)
	# woven bamboo fence with a gate gap at the front
	var fc := Color(0.86, 0.74, 0.48) if lv < 3 else Color(0.66, 0.43, 0.26)
	Models._w_wattle(b, Vector2(0.1, 0.1), Vector2(1.9, 0.1), 0.26, fc)
	Models._w_wattle(b, Vector2(0.1, 0.1), Vector2(0.1, 1.9), 0.26, fc)
	Models._w_wattle(b, Vector2(1.9, 0.1), Vector2(1.9, 1.9), 0.26, fc)
	Models._w_wattle(b, Vector2(0.1, 1.9), Vector2(0.72, 1.9), 0.26, fc)
	Models._w_wattle(b, Vector2(1.28, 1.9), Vector2(1.9, 1.9), 0.26, fc)
	# the shelter: open front, woven back and side, a roof that rises with the level
	var top := 0.0 if lv < 3 else 0.16
	for x: float in [0.22, 1.12]:
		b.cyl(0.026, 0.032, 0.66 + top, x, 0, 0.24, wd, MB.WOOD, 5)
		b.cyl(0.026, 0.032, 0.6 + top, x, 0, 0.86, wd, MB.WOOD, 5)
	b.box(0.9, 0.5, 0.025, 0.67, 0.02, 0.22, Color(0.72, 0.6, 0.4), MB.PANDAN)
	b.box(0.025, 0.3, 0.6, 0.2, 0.02, 0.55, Color(0.72, 0.6, 0.4), MB.PANDAN)
	Models._w_bar(b, Vector3(0.14, 0.61 + top, 0.86), Vector3(1.2, 0.61 + top, 0.86), 0.02, wm)
	Models._w_gable(b, 1.22, 0.36 + top * 0.6, 0.98, 0.67, 0.6 + top, 0.54, 1, false, 0.04 + top * 0.5, lv >= 2)
	Models._w_lantern(b, 1.19, 0.6 + top, 0.9, 0.045, Color(1.0, 0.7, 0.3))   # (at the post: it does not walk under it)
	# its bed: straw trodden flat, deeper at the back, a little of it dragged out in front
	var bed := Color(1.0, 0.88, 0.52)
	b.sph(0.3, BED.x, -0.004, BED.y - 0.04, bed.darkened(0.08), MB.TURF, Vector3(1.38, 0.09, 0.92), 10, 4, 0.12, 4)
	b.sph(0.21, BED.x + 0.02, -0.004, BED.y + 0.31, bed, MB.TURF, Vector3(1.5, 0.075, 0.62), 9, 3, 0.15, 7)
	for k in 9:   # loose stalks on it
		var a := k * 2.1
		var o := Vector3(BED.x + cos(a) * (0.1 + 0.03 * (k % 4)), 0.018, BED.y + 0.2 + sin(a) * 0.16)
		Models._w_bar(b, o, o + Vector3(cos(a * 1.7) * 0.07, 0.004, sin(a * 1.7) * 0.07), 0.0035, bed.lightened(0.1), 3, -1.0, MB.COL)
	if lv >= 2:   # the yoke and a coil of rope on the front post: this buffalo also works
		b.tube(PackedVector3Array([Vector3(1.155, 0.36, 0.78), Vector3(1.165, 0.45, 0.83), Vector3(1.165, 0.47, 0.9), Vector3(1.155, 0.38, 0.95)]), 0.017, wl, MB.WOOD, 5, 0.012)
		b.torus(0.045, 0.011, 1.16, 0.3, 0.87, Models.W_ROPE, MB.WEAVE, 9, 4, Vector3(0, 0, PI * 0.5))
	# the fodder rack along the fence: two posts, leaning bars, cut grass that is heaped higher with every level
	var rz0 := RACK.y - 0.2
	var rz1 := RACK.y + 0.2
	for z: float in [rz0, rz1]:
		b.cyl(0.02, 0.024, 0.34, 1.84, 0, z, wd, MB.WOOD, 5)
		b.cyl(0.018, 0.022, 0.2, 1.66, 0, z, wd, MB.WOOD, 5)
		Models._w_bar(b, Vector3(1.66, 0.19, z), Vector3(1.84, 0.3, z), 0.012, wm, 4)
	Models._w_bar(b, Vector3(1.66, 0.19, rz0 - 0.03), Vector3(1.66, 0.19, rz1 + 0.03), 0.014, wm, 4)
	Models._w_bar(b, Vector3(1.84, 0.31, rz0 - 0.03), Vector3(1.84, 0.31, rz1 + 0.03), 0.014, wm, 4)
	for k in 6:
		var z := lerpf(rz0 + 0.02, rz1 - 0.02, k / 5.0)
		Models._w_bar(b, Vector3(1.66, 0.19, z), Vector3(1.74, 0.07, z), 0.007, wl, 3, -1.0, MB.BAMBOO)
	var heap := 0.7 + 0.22 * lv
	var grass := Color(0.66, 0.74, 0.36)
	b.sph(0.12, 1.765, 0.1, RACK.y, grass.darkened(0.18), MB.TURF, Vector3(0.6, 0.6 * heap, 1.55), 8, 4, 0.5, 11)
	for k in 5 + 3 * lv:   # cut grass, heaped higher with every level, hanging out between the bars where it pulls at it
		var z := lerpf(rz0 + 0.03, rz1 - 0.03, fposmod(k * 0.37, 1.0))
		var y := 0.1 + 0.09 * heap * fposmod(k * 0.61, 1.0)
		Models._w_blades(b, 1.74 + 0.04 * fposmod(k * 0.43, 1.0), y, z, 4, 0.13, k + 231, grass.lightened(0.08 * (k % 3)), 0.03)
	if lv >= 3:   # a sheaf of cut grass standing ready beside it
		b.lathe(PackedVector2Array([Vector2(0.06, 0), Vector2(0.045, 0.1), Vector2(0.075, 0.2), Vector2(0.01, 0.22)]), 1.78, 0, 0.2, grass.darkened(0.05), MB.THATCH, 7, Vector3.ZERO, 0.35)
		b.torus(0.047, 0.007, 1.78, 0.1, 0.2, Models.W_ROPE, MB.ROPE, 8, 3)
	# hollowed-log trough, filled with water
	b.at(TROUGH.x, 0, TROUGH.y, PI * 0.5)
	b.extrude(PackedVector2Array([Vector2(-0.09, 0.12), Vector2(-0.05, 0), Vector2(0.05, 0), Vector2(0.09, 0.12)]), 0.44, 0, 0.03, 0, wm, MB.WOOD)
	b.box(0.13, 0.01, 0.38, 0, 0.138, 0, Color(0.5, 0.66, 0.7), MB.GLAZE)
	for q: float in [-0.15, 0.15]:   # ... on two billets
		b.box(0.16, 0.03, 0.05, 0, 0, q, wd, MB.WOOD)
	b.reset()
	# the washing corner: the big jar of water, the bucket, the coir brush on its bench
	b.at(JAR.x, 0, JAR.y, 0.0, 1.55)
	Props.jar(b, 0, 0, 0, Color(0.42, 0.3, 0.24) if lv < 3 else Color(0.3, 0.4, 0.34))
	b.reset()
	b.cyl(0.058, 0.058, 0.006, JAR.x, 0.262, JAR.y, Color(0.42, 0.56, 0.6), MB.GLAZE, 9)
	b.box(0.1, 0.016, 0.22, 1.83, 0.075, 1.54, wl, MB.WOOD)                        # its bench, along the fence
	for q: float in [-0.08, 0.08]:
		b.box(0.08, 0.075, 0.016, 1.83, 0, 1.54 + q, wd, MB.WOOD)
	b.cyl(0.05, 0.04, 0.075, 1.83, 0.091, 1.49, wm, MB.WOOD, 8)                    # the bucket
	b.torus(0.049, 0.005, 1.83, 0.141, 1.49, wd, MB.ROPE, 8, 3)
	b.torus(0.04, 0.004, 1.83, 0.169, 1.49, Models.W_ROPE, MB.ROPE, 8, 3, Vector3(PI * 0.5, 0.4, 0), PI)
	b.box(0.035, 0.022, 0.07, 1.82, 0.103, 1.6, wm, MB.WOOD)                       # the brush: a block of wood, coir under it
	b.box(0.031, 0.016, 0.066, 1.82, 0.091, 1.6, Color(0.56, 0.4, 0.24), MB.THATCH)
	b.cyl(0.03, 0.036, 0.03, 1.58, 0.0, 1.82, Color(0.5, 0.36, 0.22), MB.PEEL, 7)   # half a coconut shell to dip with
	if lv >= 2:   # the washing floor: flat river stones laid in packed earth, where it is watered, scrubbed and fed
		b.cyl(0.36, 0.4, 0.03, FLOOR.x, 0, FLOOR.y, Color(0.56, 0.47, 0.36), MB.EARTH, 12)
		b.cyl(0.3, 0.3, 0.006, FLOOR.x, 0.03, FLOOR.y, Color(0.6, 0.58, 0.54), MB.STONE, 12)
		for k in 7:
			var a := k * 0.9
			var rr := 0.31 + 0.02 * (k % 2)
			b.sph(0.034, FLOOR.x + cos(a) * rr, 0.012, FLOOR.y + sin(a) * rr, Color(0.64, 0.62, 0.57).darkened(0.08 * (k % 3)), MB.STONE, Vector3(1.2, 0.62, 1.0), 6, 3, 0.15, k + 9)
	# the wallow: a puddle at first, then dug out and banked; dark wet mud, brown water standing in the middle
	var r: float = WALLOW_R[lv]
	var mud := Color(0.43, 0.32, 0.22)
	var wet := Color(0.25, 0.19, 0.14)
	var wx := WALLOW.x
	if lv == 1:
		b.cyl(r, r + 0.03, 0.02, wx, 0, WALLOW.y, mud, MB.EARTH, 12)
		b.cyl(r - 0.06, r - 0.04, 0.005, wx, 0.02, WALLOW.y, wet, MB.GLAZE, 12)
	else:
		b.cyl(r, r + 0.04, 0.03, wx, 0, WALLOW.y, mud, MB.EARTH, 12)
		b.cyl(r - 0.07, r - 0.05, 0.006, wx, 0.03, WALLOW.y, wet, MB.GLAZE, 12)
	for k in (4 if lv == 1 else 7):   # mud thrown up on the bank, hoof marks filled with water
		var a := 0.5 + k * 1.31
		b.sph(0.045, wx + cos(a) * (r - 0.01), 0.012 if lv == 1 else 0.022, WALLOW.y + sin(a) * (r - 0.01), mud.lightened(0.06 * (k % 3)), MB.EARTH, Vector3(1.3, 0.4, 1.0), 6, 3, 0.2, k)
		b.cyl(0.02, 0.022, 0.003, wx + cos(a + 0.6) * (r + 0.07), 0.011, WALLOW.y + sin(a + 0.6) * (r + 0.07), wet, MB.GLAZE, 6)
	if lv >= 3:   # ... and at last kerbed with river stones on the fence side, with rushes growing there
		for k in 6:
			var a := 1.9 + k * 0.33
			b.sph(0.04, wx + cos(a) * (r + 0.02), 0.012, WALLOW.y + sin(a) * (r + 0.02), Color(0.66, 0.64, 0.6).darkened(0.1 * (k % 2)), MB.STONE, Vector3(1.2, 0.7, 1.0), 6, 4, 0.15, k + 3)
		for k in RUSHES.size():
			Models._w_blades(b, RUSHES[k].x, 0.02, RUSHES[k].y, 5, 0.2, k + 240, Color(0.42, 0.56, 0.3), 0.03, 0.22)
	for k in GRASS.size():   # grass along the foot of the fence: what it grazes at
		Models._w_blades(b, GRASS[k].x, 0, GRASS[k].y, 5, 0.13, k + 160, Models.W_GRASS, 0.05, 0.45)   # (upright: the animal passes close by)
	if lv == 1:
		return
	# --- level 2: the gate with its beam, the horns over it, a lantern
	for s: float in [0.72, 1.28]:
		b.cyl(0.03, 0.036, 0.78, s, 0, 1.9, wd, MB.WOOD, 6)
	b.box(0.78, 0.045, 0.06, 1.0, 0.74, 1.9, wm, MB.WOOD)
	for s: float in [-1.0, 1.0]:   # buffalo horns over the gate
		b.tube(PackedVector3Array([Vector3(1.0 + s * 0.02, 0.8, 1.93), Vector3(1.0 + s * 0.12, 0.81, 1.93), Vector3(1.0 + s * 0.17, 0.9, 1.93)]), 0.02, Color(0.3, 0.27, 0.25), MB.COL, 4, 0.004)
	if lv == 2:
		Models._w_lantern(b, 1.16, 0.74, 1.94, 0.045, Color(1.0, 0.7, 0.3))
		return
	# --- level 3: a roofed gate with two lanterns, a hay loft under the shelter's roof, a banner and bunting
	Models._w_gable(b, 0.98, 0.18, 0.36, 1.0, 0.79, 1.9, 0, false, 0.05, false)
	Models._w_bud(b, 1.0, 0.96, 1.9, 0.8)
	Models._w_lantern(b, 0.86, 0.74, 1.94, 0.04)
	Models._w_lantern(b, 1.14, 0.74, 1.94, 0.04)
	b.box(0.92, 0.12, 0.6, 0.67, 0.52, 0.52, straw, MB.THATCH)
	b.box(1.0, 0.035, 0.02, 0.67, 0.72, 0.89, Models.ROYAL.darkened(0.08), MB.GOLD)
	Models._w_bunting(b, Vector3(0.72, 0.72, 1.9), Vector3(0.38, 0.6, 1.6), 4, [Models.RED, Models.ROYAL, Models.TEAL], 0.07, 0.05)
	Props.banner(b, 0.12, 0.12, 1.2, Color(0.85, 0.5, 0.2))
