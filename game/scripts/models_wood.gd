class_name ModelsWood
extends RefCounted
## The wood chain: the Carpenters' Shed (bangsal) and the Charcoal Mound (busut). Both 2 x 2, front toward +z / +x.
##
## Honest to the fifteenth century: no saw anywhere. A log is split along the grain with hardwood wedges and a maul,
## the split face is dressed flat with the adze (beliung), joints are cut to fit, pegged, and bound with rattan.
## Charcoal is burnt under earth in a low mound at the forest's edge, not in a kiln of brick.
##
## What MOVES with the work is not in these meshes: the log that opens and the halves that fall apart, the billets set
## round the mound, the fresh earth over them, the charcoal raked out, the smoke (WoodScene hangs those on the
## building and moves them with the batch). The places below are shared with WoodScene and with the routines in
## Life.WORK, so that a mallet comes down where the wedge is.

const WD := Models.WD
const WM := Models.WM
const WL := Models.WL
const BAMBOO := Models.BAMBOO
const BARK := Models.W_BARK
const PALE := Color(0.9, 0.77, 0.53)      # wood fresh from the adze
const PALE2 := Color(0.82, 0.67, 0.44)
const HARD := Color(0.36, 0.24, 0.16)     # the hardwood of wedges and mauls
const IRON := Color(0.3, 0.31, 0.34)
const RATTAN := Color(0.78, 0.64, 0.38)
const SOIL := Color(0.47, 0.37, 0.27)     # the mound's old, baked earth
const FRESH := Color(0.31, 0.2, 0.125)    # earth just thrown on
const SOOT := Color(0.2, 0.18, 0.17)
const COAL := Color(0.09, 0.085, 0.09)
const LEAFC := Color(0.52, 0.5, 0.3)      # dried palm leaf

# ---- the shed: places in its plan (x toward the right, z toward the front; the roof stands over the back half) ----
const LOG := Vector3(0.66, 0.0, 1.62)     # the middle of the log that is being split; it lies along x
const LOG_R := 0.085
const LOG_LEN := 0.62
const LOG_APART := 0.13                   # how far each half lies from the middle once the log has opened
const WEDGE_X := 0.075                    # the two wedges, either side of the middle
const BEAM2 := Vector3(1.5, 0.0, 1.78)    # the second timber, dressed by the workmate; along x
const FRAME := Vector3(1.32, 0.0, 1.36)   # the wall frame that is pegged together (its left upright); the rails run toward +x
const FRAME_W := 0.34
const JOINT_H := 0.27                     # the joint that is pegged, above the ground
const SHED_PILE := Vector3(1.5, 0.0, 0.62)   # the finished timbers, on two skids under the roof (SiteStock.SPOT)
## Where the workers stand (Life.WORK says the same; --check=wood compares the two).
const AT_SPLIT := Vector3(0.66, 0.0, 1.35)    # behind the log, facing the front
const AT_DRESS := Vector3(0.28, 0.0, 1.49)    # at the end of the near half, looking along it
const AT_DRESS2 := Vector3(1.12, 0.0, 1.78)   # the same at the second timber
const AT_PEG := Vector3(1.32, 0.0, 1.16)      # behind the frame, facing the front

# ---- the mound: places in its plan ----
const DOME := Vector3(1.02, 0.0, 0.92)
const DOME_R := 0.5
const DOME_H := 0.4
const MOUTH := PI * 0.5                   # the side the charcoal is drawn from (radians from +x toward +z): the front
const RING_FROM := 0.25                   # the billets are set against the foot from here (the right-hand side) ...
const RING_TO := 3.0                      # ... round the front to here (the left-hand side, seen past the mound),
const RING_GAP := 0.36                    # leaving the mouth free on both sides
const BILLETS := 12                       # (an even number: the two stackers set them by turns, one on each side of the mouth)
const HOLE_A := 2.7                       # the air hole that is poked open by the first tender (the left-hand side),
const HOLE_B := 0.75                      # by the workmate (the right-hand side, before the mound),
const HOLE_C := 1.15                      # and by a third pair of hands
const STACK_A := 2.6                      # where the two stackers stand
const STACK_B := 0.7
const MOUND_PILE := Vector3(1.84, 0.0, 1.92)  # the baskets of charcoal, in a row along the right-hand edge (SiteStock.SPOT)

## Where somebody stands who works at the mound's side at `a` round it, `out` from its foot; .y = the way they face
## (degrees, as Life.WORK writes it): toward the mound's middle.
## The two arcs of the ring, each from its far end toward the mouth: [from, to] in radians.
static func arcs() -> Array:
	return [[RING_TO, MOUTH + RING_GAP], [RING_FROM, MOUTH - RING_GAP]]

## The angle at which billet k of the ring stands: by turns on the left and on the right, each side growing toward the mouth.
static func ring(k: int) -> float:
	var arc: Array = arcs()[k % 2]
	return lerpf(float(arc[0]), float(arc[1]), (k / 2 + 0.5) / (BILLETS / 2))

static func beside(a: float, out: float) -> Vector3:
	var d := Vector3(cos(a), 0, sin(a))
	var p := DOME + d * (DOME_R + out)
	return Vector3(p.x, fposmod(rad_to_deg(atan2(-d.x, -d.z)), 360.0), p.z)

static func build(b: MB, id: String, lvl: int) -> void:
	match id:
		"bangsal": _bangsal(b, lvl)
		"busut": _busut(b, lvl)
		"wood_half": half(b, LOG_LEN, LOG_R)
		"wood_beam": beam(b, LOG_LEN - 0.03, 0.118, 0.074)
		"wood_wedge": wedge(b)
		"busut_billet": billet(b, 0.24, 0.03)
		"busut_skirt": _skirt(b)
		"busut_coal": _coal_heap(b)

# ---------- pieces ----------

## Half of a split log lying along x: the split face in the plane y = 0, looking up; the bark below it.
static func half(b: MB, ln: float, r: float, bark := BARK, wood := PALE) -> void:
	var h := ln * 0.5
	var rows := []
	for k in 8:
		var a := PI * k / 7.0
		var o := Vector3(0, -sin(a) * r, cos(a) * r)
		rows.append(PackedVector3Array([Vector3(-h, 0, 0) + o, Vector3(h, 0, 0) + o * 0.95]))
	Models._w_skin(b, rows, [bark], MB.WOOD, Vector3(-h, 0, 0), Vector3(h, 0, 0))
	# the split face: pale, torn a little along the grain
	Models._w_poly(b, PackedVector3Array([Vector3(-h, 0, -r), Vector3(-h, 0, r), Vector3(h, 0, r * 0.95), Vector3(h, 0, -r * 0.95)]), wood, MB.WOOD, Vector3.UP)
	# Tapered streaks in the grain instead of raised strips crossing the blade.
	for k in 6:
		var z := (k - 2.5) * r * 0.27
		var x := h * (0.72 + 0.22 * sin(k * 3.8))
		Models._w_poly(b, PackedVector3Array([Vector3(-x, 0.001, z), Vector3(0, 0.001, z + 0.006),
			Vector3(x * 0.88, 0.001, z - 0.005), Vector3(0.01, 0.001, z + 0.001)]), wood.darkened(0.12 + 0.045 * (k % 3)), MB.WOOD, Vector3.UP)
	for s: float in [-1.0, 1.0]:
		var pts := PackedVector3Array()
		var rr := r * (1.0 if s < 0.0 else 0.95)
		for k in 8:
			var a := PI * k / 7.0
			pts.append(Vector3(s * h, -sin(a) * rr, cos(a) * rr * s))
		Models._w_poly(b, pts, wood.darkened(0.1), MB.WOOD, Vector3(s, 0, 0))
		# Growth rings follow the curved bark around the freshly opened heartwood.
		for radius: float in [0.3, 0.58, 0.81]:
			var arc := PackedVector3Array()
			for k in 9:
				var a := PI * k / 8.0
				arc.append(Vector3(s * (h + 0.001), -sin(a) * rr * radius, cos(a) * rr * radius))
			b.tube(arc, 0.0017, wood.darkened(0.34), MB.WOOD, 3, 0.0011, 0.1, false)

## A hewn timber lying along x, its top in the plane y = 0: squared with the adze, so every face is a little faceted.
static func beam(b: MB, ln: float, w: float, h: float, wood := PALE) -> void:
	b.box(ln, h, w, 0, -h, 0, wood, MB.WOOD, Vector3.ZERO, 0.3)
	var n := int(ln / 0.075)
	for k in n:   # the adze leaves a row of shallow scoops
		var x := -ln * 0.5 + ln * (k + 0.5) / n
		b.box(0.004, 0.002, w * 0.86, x, 0.0, 0, wood.darkened(0.13), MB.WOOD)
	for s: float in [-1.0, 1.0]:
		Models._w_poly(b, PackedVector3Array([Vector3(s * (ln * 0.5 + 0.002), -h * 0.8, -w * 0.3), Vector3(s * (ln * 0.5 + 0.002), -h * 0.8, w * 0.3), Vector3(s * (ln * 0.5 + 0.002), -h * 0.2, w * 0.3), Vector3(s * (ln * 0.5 + 0.002), -h * 0.2, -w * 0.3)]), wood.lightened(0.12), MB.WOOD, Vector3(s, 0, 0))

## A hardwood wedge standing on its point (the point at the origin), its head burred by the maul.
static func wedge(b: MB) -> void:
	b.extrude(PackedVector2Array([Vector2(0, 0), Vector2(0.017, 0.1), Vector2(-0.017, 0.1)]), 0.036, 0, 0, 0, HARD, MB.WOOD, Vector3(0, PI * 0.5, 0))
	b.box(0.042, 0.012, 0.04, 0, 0.098, 0, HARD.lightened(0.25), MB.WOOD)

## A billet of firewood standing on its end at the origin.
static func billet(b: MB, ln: float, r: float) -> void:
	Models._w_log(b, Vector3(0, 0, 0), Vector3(0, ln, 0), r, BARK.lightened(0.06), PALE2)

## A stack of beams, layer upon layer crosswise, on two bearers: `n` beams, two to a layer.
static func beam_stack(b: MB, x: float, z: float, n: int, ln := 0.5, th := 0.062, ry := 0.0) -> void:
	var old := Models._h_in(b, x, 0, z, ry)
	for s: float in [-1.0, 1.0]:
		Models._w_log(b, Vector3(s * ln * 0.3, 0.028, -ln * 0.36), Vector3(s * ln * 0.3, 0.028, ln * 0.36), 0.028, BARK, PALE2, true)
	for k in n:
		var layer := k / 2
		var side := (k % 2) * 2.0 - 1.0
		var y := 0.056 + layer * th
		var c := PALE.lightened(0.08 * Models._w_h(k, 71)).darkened(0.1 * Models._w_h(k, 72))
		var j := (Models._w_h(k, 73) - 0.5) * 0.04
		if layer % 2 == 0:
			b.box(ln + j, th - 0.004, th + 0.012, j * 0.5, y, side * ln * 0.2, c, MB.WOOD, Vector3.ZERO, 0.3)
			_end_grain(b, Vector3(ln * 0.5 + j, y + th * 0.5, side * ln * 0.2), Vector3(1, 0, 0), th)
		else:
			b.box(th + 0.012, th - 0.004, ln + j, side * ln * 0.2, y, j * 0.5, c, MB.WOOD, Vector3.ZERO, 0.3)
			_end_grain(b, Vector3(side * ln * 0.2, y + th * 0.5, ln * 0.5 + j), Vector3(0, 0, 1), th)
	b.base = old

static func _end_grain(b: MB, p: Vector3, dir: Vector3, th: float) -> void:
	var face := p + dir * 0.002
	Models._w_disc(b, face, dir, th * 0.35, PALE.darkened(0.2), MB.WOOD)
	Models._w_disc(b, face + dir * 0.001, dir, th * 0.28, PALE.lightened(0.12), MB.WOOD)
	Models._w_disc(b, face + dir * 0.002, dir, th * 0.13, PALE.darkened(0.28), MB.WOOD)

## A thin, curling shaving with a short lip catching the light.
static func shaving(b: MB, at: Vector3, turn: Vector3, ln: float, col: Color) -> void:
	var outline := PackedVector2Array([Vector2(-0.5, 0.06), Vector2(0.2, 0), Vector2(0.46, 0.085), Vector2(0.5, 0.23), Vector2(0.34, 0.15), Vector2(-0.46, 0.12)])
	for i in outline.size():
		outline[i] *= ln
	b.extrude(outline, ln * 0.28, at.x, at.y, at.z, col, MB.WOOD, turn)

## Chips from the adze, strewn round (x, z).
static func chips(b: MB, x: float, z: float, n: int, spread: float, seed_: int) -> void:
	for k in n:
		var a := Models._w_h(k, seed_) * TAU
		var r := spread * (0.25 + 0.75 * Models._w_h(k, seed_ + 1))
		var at := Vector3(x + cos(a) * r, 0.004, z + sin(a) * r * 0.8)
		shaving(b, at, Vector3(0.1, a * 3.0, 0.12), 0.036 + 0.02 * Models._w_h(k, seed_ + 2), PALE.lightened(0.12 * Models._w_h(k, seed_ + 3)))

## The adze (beliung): a knee-shaped haft with the blade lashed across its foot. Stands with its blade on the ground at
## the origin, the haft leaning toward `lean`.
static func adze(b: MB, x: float, y: float, z: float, lean: Vector3, ln := 0.3) -> void:
	var foot := Vector3(x, y + 0.03, z)
	var top := foot + lean.normalized() * ln
	b.tube(PackedVector3Array([foot + Vector3(0, 0.012, 0), foot.lerp(top, 0.5) + Vector3(0, 0.01, 0), top]), 0.011, WL, MB.WOOD, 5)
	var side := lean.cross(Vector3.UP).normalized()
	b.box(0.03, 0.05, 0.02, foot.x, foot.y - 0.03, foot.z, WM, MB.WOOD)
	Models._w_poly(b, PackedVector3Array([foot + side * 0.02 + Vector3(0, -0.005, 0), foot - side * 0.02 + Vector3(0, -0.005, 0), foot - side * 0.026 + Vector3(0, -0.032, 0) - lean.normalized() * 0.02, foot + side * 0.026 + Vector3(0, -0.032, 0) - lean.normalized() * 0.02]), IRON.lightened(0.3), MB.LEAF, -lean.normalized())
	b.torus(0.017, 0.005, foot.x, foot.y, foot.z, RATTAN, MB.ROPE, 6, 3)

## The maul that drives the wedges: a heavy head of root wood on a long handle, lying on the ground along `dir`.
static func maul(b: MB, x: float, y: float, z: float, dir: Vector3, ln := 0.3) -> void:
	var d := dir.normalized()
	var p0 := Vector3(x, y + 0.014, z)
	Models._w_bar(b, p0, p0 + d * ln, 0.011, WL, 5)
	var side := d.cross(Vector3.UP).normalized()
	Models._w_bar(b, p0 + d * ln - side * 0.05 + Vector3(0, 0.02, 0), p0 + d * ln + side * 0.05 + Vector3(0, 0.02, 0), 0.034, HARD.lightened(0.1), 7, -1.0, MB.WOOD, true)

## A basket of pegs: a little cane basket, the heads of the pegs standing out of it.
static func pegs(b: MB, x: float, y: float, z: float) -> void:
	b.lathe(PackedVector2Array([Vector2(0.045, 0), Vector2(0.062, 0.05), Vector2(0.058, 0.085)]), x, y, z, RATTAN.darkened(0.1), MB.WEAVE, 8)
	b.torus(0.059, 0.007, x, y + 0.085, z, RATTAN, MB.ROPE, 8, 3)
	for k in 7:
		var a := k * 0.9
		Models._w_bar(b, Vector3(x + cos(a) * 0.022, y + 0.05, z + sin(a) * 0.022), Vector3(x + cos(a) * 0.036, y + 0.125, z + sin(a) * 0.036), 0.007, PALE, 4)

## A coil of split rattan hanging from (x, y, z), flat against +z.
static func rattan(b: MB, x: float, y: float, z: float, r := 0.07, face_x := false) -> void:
	var rot := Vector3(PI * 0.5, 0, 0) if not face_x else Vector3(0, 0, PI * 0.5)
	for k in 3:
		b.torus(r - 0.006 * k, 0.007, x + (0.008 * k if face_x else 0.0), y - r, z + (0.0 if face_x else 0.008 * k), RATTAN.lightened(0.06 * k), MB.ROPE, 10, 3, rot)

# ---------- the Carpenters' Shed ----------

static func _bangsal(b: MB, lvl: int) -> void:
	var post: Color = [WD, Color(0.42, 0.27, 0.16), Color(0.46, 0.22, 0.13)][lvl - 1]
	var trim: Color = [WM, Color(0.9, 0.78, 0.52), Color(0.94, 0.72, 0.32)][lvl - 1]
	# the yard: trodden earth, paler where the chips fall
	b.cyl(1.0, 1.04, 0.012, 1.0, 0, 1.02, Color(0.6, 0.49, 0.35), MB.EARTH, 14)
	b.cyl(0.46, 0.5, 0.015, LOG.x + 0.05, 0, LOG.z - 0.02, Color(0.72, 0.6, 0.42), MB.EARTH, 10)
	b.cyl(0.36, 0.4, 0.015, BEAM2.x, 0, BEAM2.z - 0.02, Color(0.72, 0.6, 0.42), MB.EARTH, 10)
	if lvl == 3:   # a kerb of squared timber round the floor under the roof
		for z: float in [0.12, 1.14]:
			b.box(1.72, 0.035, 0.05, 1.0, 0.0, z, WM, MB.WOOD)
	# ---- the roof: open on every side, on round posts sunk in the ground, braced with rattan-lashed struts
	var x0 := 0.2
	var x1 := 1.8
	var z0 := 0.2
	var z1 := 1.08
	var ph := 0.8 + 0.04 * lvl
	for k in 3:
		for r in 2:
			var px := x0 + (x1 - x0) * k / 2.0
			var pz := z0 if r == 0 else z1
			b.cyl(0.03, 0.036, ph, px, 0, pz, post, MB.WOOD, 7)
			b.torus(0.034, 0.006, px, ph - 0.05, pz, RATTAN, MB.ROPE, 7, 3)
			if lvl >= 2 and r == 1:
				b.box(0.1, 0.03, 0.1, px, 0, pz, Models.STONEC, MB.STONE)
			if lvl == 3 and r == 1:
				Models._h_card(b, 0.05, 0.16, px, ph - 0.24, pz + 0.034, trim, MB.CARVE, 1.6)
	for z: float in [z0, z1]:
		Models._w_bar(b, Vector3(x0 - 0.1, ph, z), Vector3(x1 + 0.1, ph, z), 0.028, post, 6, -1.0, MB.WOOD, true)
	for k in 3:
		var px := x0 + (x1 - x0) * k / 2.0
		Models._w_bar(b, Vector3(px, ph + 0.03, z0 - 0.08), Vector3(px, ph + 0.03, z1 + 0.08), 0.024, post, 6, -1.0, MB.WOOD, true)
		for s: float in [-1.0, 1.0]:   # struts from the posts up to the tie beams
			if (k == 0 and s < 0.0) or (k == 2 and s > 0.0):
				continue
			Models._w_bar(b, Vector3(px, ph - 0.26, z1), Vector3(px + s * 0.22, ph - 0.01, z1), 0.014, post.lightened(0.1), 4)
	var cx := (x0 + x1) * 0.5
	var cz := (z0 + z1) * 0.5
	var ro := {"vent": lvl == 3, "fin": lvl == 3, "fret": lvl >= 2, "trim": trim, "screen": trim, "thick": 0.05, "gable": Color(0.55, 0.42, 0.27), "inset": 0.1}
	Models._h_roof(b, x1 - x0 + 0.42, 0.42 + 0.03 * lvl, z1 - z0 + 0.46, cx, ph + 0.05, cz, Models._th(1), false, 0.09, ro)
	for k in 5:   # rafters seen from below, between the tie beams
		var px := x0 + (x1 - x0) * (k + 0.5) / 5.0
		Models._w_bar(b, Vector3(px, ph + 0.06, z0), Vector3(px, ph + 0.3, cz), 0.011, BAMBOO.darkened(0.2), 4, -1.0, MB.BAMBOO)
		Models._w_bar(b, Vector3(px, ph + 0.06, z1), Vector3(px, ph + 0.3, cz), 0.011, BAMBOO.darkened(0.2), 4, -1.0, MB.BAMBOO)
	# ---- a boat taking shape on its stocks, at the back: keel, stem and stern posts, the ribs
	_boat(b, 0.74, 0.52, lvl)
	# ---- two skids under the roof: the finished timbers are stacked on them, crosswise, to season (the pile: SiteStock)
	for s: float in [-1.0, 1.0]:
		Models._w_log(b, Vector3(SHED_PILE.x - 0.3, 0.025, SHED_PILE.z - 0.12 + s * 0.2), Vector3(SHED_PILE.x + 0.3, 0.025, SHED_PILE.z - 0.12 + s * 0.2), 0.025, BARK, PALE2, true)
	if lvl >= 2:   # and timber that has seasoned a year already, at the back
		beam_stack(b, 1.5, 0.22, 2 * lvl, 0.5, 0.05)
	# ---- the wall frame that is being pegged together: it leans on the shed's corner post
	_frame(b, lvl)
	# ---- the log that is split lies on the ground between two chocks (the log itself: WoodScene)
	for s: float in [-1.0, 1.0]:
		for e: float in [-1.0, 1.0]:
			b.extrude(PackedVector2Array([Vector2(-0.03, 0), Vector2(0.03, 0), Vector2(0.0, 0.04)]), 0.05, LOG.x + e * 0.22, 0.0, LOG.z + s * (LOG_R + 0.012), HARD.lightened(0.15), MB.WOOD, Vector3(0, PI * 0.5, 0))
	chips(b, LOG.x, LOG.z, 16, 0.42, 20)
	# bark stripped from the logs, in a heap
	for k in 5:
		b.box(0.2 - 0.02 * k, 0.012, 0.05, 1.0 + 0.02 * k, 0.012 * k, 1.94 - 0.01 * k, BARK.lightened(0.08 * (k % 2)), MB.WOOD, Vector3(0, 0.3 * k - 0.4, 0.06))
	# ---- the second timber: half dressed, the far end still in its bark
	var old := Models._h_in(b, BEAM2.x, 0.085, BEAM2.z)
	half(b, 0.62, 0.085)
	b.box(0.34, 0.012, 0.13, -0.14, -0.01, 0, PALE.lightened(0.06), MB.WOOD)   # where the adze has been: flat and clean
	b.base = old
	chips(b, BEAM2.x - 0.1, BEAM2.z, 14, 0.34, 40)
	# ---- the tool block: an axe struck into a stump, the maul beside it, pegs, rattan, a spare adze
	var tx := 0.2
	var tz := 1.84
	b.lathe(PackedVector2Array([Vector2(0.12, 0), Vector2(0.1, 0.05), Vector2(0.095, 0.15)]), tx, 0, tz, BARK, MB.WOOD, 9)
	Models._w_disc(b, Vector3(tx, 0.153, tz), Vector3.UP, 0.088, PALE2, MB.WOOD, 9)
	Models._w_disc(b, Vector3(tx, 0.156, tz), Vector3.UP, 0.05, PALE2.darkened(0.08), MB.WOOD, 7)
	Models._w_bar(b, Vector3(tx + 0.01, 0.2, tz), Vector3(tx + 0.19, 0.42, tz - 0.05), 0.012, WL, 5)
	b.extrude(PackedVector2Array([Vector2(-0.03, 0.0), Vector2(0.032, 0.035), Vector2(0.066, -0.008), Vector2(0.0, -0.085)]), 0.024, tx + 0.005, 0.225, tz, IRON.lightened(0.2), MB.IRON)
	maul(b, tx + 0.2, 0, tz + 0.08, Vector3(0.3, 0, -1), 0.26)
	pegs(b, tx - 0.04, 0, tz - 0.2)
	adze(b, x0 + 0.05, 0, z1 + 0.07, Vector3(-0.12, 1, -0.25), 0.3)
	rattan(b, x0, ph - 0.2, z1 + 0.04, 0.075)
	if lvl >= 2:
		rattan(b, cx, ph - 0.16, z1 + 0.04, 0.065)
		# a rail of tools between the back posts: adzes of two sizes, an axe, a chisel roll
		Models._w_bar(b, Vector3(x0, 0.56, z0 + 0.02), Vector3(cx, 0.56, z0 + 0.02), 0.012, post, 4)
		for k in 3:
			adze(b, x0 + 0.16 + 0.2 * k, 0.3, z0 + 0.05, Vector3(0.04, 1, -0.06), 0.24 + 0.03 * (k % 2))
	Models._w_lantern(b, x1 - 0.08, ph - 0.04, z1 + 0.02, 0.04 + 0.006 * lvl, Color(1.0, 0.68, 0.3))
	if lvl == 3:
		Models._w_lantern(b, x0 + 0.1, ph - 0.04, z1 + 0.02, 0.05, Color(1.0, 0.68, 0.3))
		# more timber waiting: logs in their bark, under the eaves at the side
		for k in 3:
			Models._w_log(b, Vector3(1.8 + 0.126 * (k % 2) + 0.063 * (k / 2), 0.06 + 0.108 * (k / 2), 0.3 + 0.06 * k), Vector3(1.8 + 0.126 * (k % 2) + 0.063 * (k / 2), 0.06 + 0.108 * (k / 2), 1.0 + 0.05 * k), 0.06, BARK.lightened(0.05 * k))
	for k in 3:
		Models._w_blades(b, [0.08, 1.93, 0.1][k], 0, [0.9, 1.3, 1.95][k], 4, 0.12, k + 300)

## The hull on its stocks: a keel of one timber, ribs grown to shape (naturally crooked wood), pegged, not nailed.
static func _boat(b: MB, x: float, z: float, lvl: int) -> void:
	var ln := 0.86 + 0.06 * lvl
	var h := ln * 0.5
	for s: float in [-0.55, 0.55]:   # the stocks
		Models._w_log(b, Vector3(x + s * h, 0.04, z - 0.16), Vector3(x + s * h, 0.04, z + 0.16), 0.04, BARK, PALE2, true)
	var keel := PackedVector3Array()
	for k in 7:
		var u := k / 6.0 * 2.0 - 1.0
		keel.append(Vector3(x + u * h, 0.11 + 0.2 * pow(absf(u), 3.0), z))
	b.tube(keel, 0.024, WM, MB.WOOD, 5)
	var n := 5 + lvl
	for k in n:
		var u := (k + 0.5) / n * 2.0 - 1.0
		var w := 0.19 * (1.0 - 0.6 * u * u)
		var top := 0.3 + 0.06 * u * u
		var px := x + u * h * 0.82
		var y0 := 0.12 + 0.2 * pow(absf(u * 0.82), 3.0)
		b.tube(PackedVector3Array([Vector3(px, top, z - w), Vector3(px, y0 + 0.05, z - w * 0.82), Vector3(px, y0 + 0.012, z), Vector3(px, y0 + 0.05, z + w * 0.82), Vector3(px, top, z + w)]), 0.014, PALE2.lightened(0.06 * (k % 2)), MB.WOOD, 4)
	if lvl >= 2:   # the first strakes are on, bent round the ribs
		for side: float in [-1.0, 1.0]:
			for row in (lvl - 1) * 2:
				var pts := PackedVector3Array()
				for k in 7:
					var u := k / 6.0 * 2.0 - 1.0
					var w := 0.19 * (1.0 - 0.6 * u * u) + 0.012
					var f := 0.86 - 0.3 * row
					pts.append(Vector3(x + u * h * 0.9, lerpf(0.13 + 0.2 * pow(absf(u * 0.9), 3.0), 0.3 + 0.06 * u * u, f), z + side * w * (0.55 + 0.45 * f)))
				b.tube(pts, 0.017, PALE.darkened(0.06 * row), MB.WOOD, 4, -1.0, 0.3, false)
	if lvl == 3:   # stem and stern posts carved to a curl
		for s: float in [-1.0, 1.0]:
			b.tube(PackedVector3Array([Vector3(x + s * h, 0.3, z), Vector3(x + s * (h + 0.04), 0.4, z), Vector3(x + s * (h + 0.02), 0.47, z)]), 0.02, WM, MB.WOOD, 5, 0.008)

## Two uprights and two rails, tenoned through and pegged: a piece of a house wall, stood up in the yard on a sill and
## held by two props while its joints are made fast. The carpenter stands behind it.
static func _frame(b: MB, lvl: int) -> void:
	var old := Models._h_in(b, FRAME.x, 0.0, FRAME.z)
	var w := FRAME_W
	b.box(w + 0.2, 0.03, 0.07, w * 0.5, 0, 0, PALE2.darkened(0.12), MB.WOOD, Vector3.ZERO, 0.3)   # the sill
	for k in 2:
		b.box(0.05, 0.53, 0.045, k * w, 0.03, 0, PALE.darkened(0.04 + 0.05 * k), MB.WOOD, Vector3.ZERO, 0.3)
		Models._w_bar(b, Vector3(k * w, 0.44, 0.02), Vector3(k * w + (0.05 if k == 1 else -0.05), 0.0, 0.2), 0.012, WD.lightened(0.12), 4)   # a prop
	for y: float in [0.085, JOINT_H - 0.025]:
		b.box(w + 0.14, 0.05, 0.036, w * 0.5, y, 0, PALE.lightened(0.04), MB.WOOD, Vector3.ZERO, 0.3)
		for k in 2:   # the peg through each joint, and the rattan round it
			if y < 0.2 or k == 1:
				Models._w_bar(b, Vector3(k * w, y + 0.025, -0.04), Vector3(k * w, y + 0.025, 0.045), 0.008, HARD, 4, -1.0, MB.WOOD, true)
			if (y < 0.2 and lvl >= 2) or (y > 0.2 and k == 1):
				b.torus(0.036, 0.006, k * w, y + 0.025, 0, RATTAN, MB.ROPE, 7, 3, Vector3(0, 0, PI * 0.5))
	if lvl == 3:   # the panel between them is carved
		Models._h_card(b, w - 0.06, 0.1, w * 0.5, 0.14, 0.012, Color(0.94, 0.8, 0.5), MB.CARVE, 1.6)
	b.base = old

# ---------- the Charcoal Mound ----------

## A point on the mound's skin: `a` round it (radians from +x toward +z), `f` up it (0 the foot, 1 the top).
static func on_dome(a: float, f: float, out := 0.0, c := DOME, r := DOME_R, h := DOME_H) -> Vector3:
	var e := f * PI * 0.5
	return Vector3(c.x + cos(a) * (r * cos(e) + out), h * sin(e) + out * 0.3 * f, c.z + sin(a) * (r * cos(e) + out))

static func _dome(b: MB, c: Vector3, r: float, h: float, seed_: int, holes: int, mouth: float) -> void:
	# the scorched ring it stands in
	b.cyl(r + 0.16, r + 0.2, 0.012, c.x, 0, c.z, Color(0.36, 0.3, 0.25), MB.EARTH, 14)
	b.cyl(r + 0.05, r + 0.09, 0.016, c.x, 0, c.z, SOOT.lightened(0.08), MB.EARTH, 14)
	# the mound: earth over leaves over the stacked wood; lumpy, baked grey at the crown
	b.sph(r, c.x, 0, c.z, SOIL, MB.EARTH, Vector3(1, h / r, 1), 18, 10, 0.045, seed_)
	b.sph(r * 0.66, c.x, h * 0.4, c.z, SOIL.lerp(SOOT, 0.3), MB.EARTH, Vector3(1, 0.64 * h / r * 1.55, 1), 14, 7, 0.06, seed_ + 3)
	b.sph(r * 0.3, c.x, h * 0.8, c.z, SOIL.lerp(SOOT, 0.7), MB.EARTH, Vector3(1, 0.5, 1), 10, 5, 0.08, seed_ + 5)
	# sods and patches where it has been mended
	var turn := 0.0 if holes > 3 else 0.5   # (the second, smaller mound: everything a little further round)
	for k in 6:
		var a := Models._w_h(k, seed_ + 11) * TAU
		var f := 0.2 + 0.45 * Models._w_h(k, seed_ + 12)
		if absf(angle_difference(a, (HOLE_B + HOLE_C) * 0.5 + turn)) < 0.5 or absf(angle_difference(a, HOLE_A + turn)) < 0.3:
			a += 1.1   # (never over an air hole)
		var p := on_dome(a, f, -0.035, c, r, h)
		b.sph(0.06 + 0.03 * Models._w_h(k, seed_ + 13), p.x, p.y, p.z, SOIL.lightened(0.07) if k % 2 == 0 else SOIL.lerp(FRESH, 0.6), MB.EARTH, Vector3(1, 0.5, 1), 7, 4, 0.12, k)
	# dry leaves peeping out at the foot
	for k in 9:
		var a := TAU * (k + 0.3 * Models._w_h(k, seed_ + 21)) / 9.0
		if absf(angle_difference(a, mouth)) < 0.5:
			continue
		var p := on_dome(a, 0.02, 0.0, c, r, h)
		b.frond(0.13, 0.05, 0.6, p.x, 0.03, p.z, -a + PI * 0.5, 0.35, LEAFC, LEAFC.darkened(0.2))
	# the vent at the crown, and the air holes low down: dark mouths with the fire behind them
	b.torus(0.045, 0.016, c.x, h * 1.0 - 0.012, c.z, SOOT, MB.COL, 8, 4)
	b.cyl(0.04, 0.04, 0.008, c.x, h - 0.012, c.z, Color(1.0, 0.42, 0.1), MB.FIRE, 7)
	# Three are poked open with the pole (HOLE_A, B, C); the fourth lies between B and C, so that on the side that is
	# seen they run down the mound in a slanting row, small and dark. The others are draught holes at the very foot.
	# Never two alike side by side over the mouth: the mound must not look out of the dark with a face.
	for k in holes:
		var a: float = [HOLE_A, HOLE_B, HOLE_C, (HOLE_B + HOLE_C) * 0.5, -0.4, 2.2, -1.15, 3.6][k % 8] + turn
		var high := k < 4
		var p := on_dome(a, [0.42, 0.56, 0.26, 0.41][k] if high else 0.07 + 0.05 * Models._w_h(k, seed_ + 31), 0.004, c, r, h)
		var n := (p - Vector3(c.x, -0.1, c.z)).normalized()
		Models._w_disc(b, p, n, [0.022, 0.024, 0.02, 0.017][k] if high else 0.016, SOOT.darkened(0.3), MB.COL, 7)
		Models._w_disc(b, p + n * 0.003, n, [0.009, 0.01, 0.007, 0.006][k] if high else 0.005, Color(1.0, 0.36, 0.06), MB.FIRE, 5)
	# the mouth it is drawn from: an opening built of sooty stones, two jambs and a flat lintel laid across, the dark behind
	var m := on_dome(mouth, 0.0, 0.0, c, r, h)
	var out := Vector3(cos(mouth), 0, sin(mouth))
	var side := Vector3(-out.z, 0, out.x)
	var grey := Color(0.4, 0.35, 0.3)   # (laterite, smoked brown)
	b.sph(0.1, m.x - out.x * 0.04, 0.0, m.z - out.z * 0.04, SOOT.darkened(0.45), MB.COL, Vector3(1.05, 0.95, 1.0), 8, 5)
	for s: float in [-1.0, 1.0]:
		var q := m + side * s * 0.105 + out * 0.012
		b.box(0.06, 0.085 + 0.01 * s, 0.075, q.x, 0.0, q.z, grey.darkened(0.05 + 0.05 * s), MB.DRESSED, Vector3(0, PI * 0.5 - mouth + 0.12 * s, 0.05 * s))
	var top := m + out * 0.012
	b.box(0.29, 0.036, 0.09, top.x, 0.088, top.z, grey.lightened(0.05), MB.DRESSED, Vector3(0.03, PI * 0.5 - mouth + 0.05, -0.035))
	b.sph(0.05, top.x - out.x * 0.03, 0.11, top.z - out.z * 0.03, SOIL.lerp(FRESH, 0.5), MB.EARTH, Vector3(2.4, 0.5, 1.0), 7, 4, 0.2, 3)   # (earth packed over the lintel)
	b.cyl(0.16, 0.2, 0.01, m.x + out.x * 0.16, 0.012, m.z + out.z * 0.16, COAL.lightened(0.06), MB.EARTH, 9)

static func _busut(b: MB, lvl: int) -> void:
	# cleared ground at the forest's edge
	b.cyl(1.0, 1.04, 0.01, 1.0, 0, 1.0, Color(0.55, 0.45, 0.33), MB.EARTH, 14)
	_dome(b, DOME, DOME_R, DOME_H, 5, 5 + lvl, MOUTH)
	if lvl >= 2:   # a second, smaller mound is built up behind the first
		_dome(b, Vector3(0.62, 0, 0.3), 0.23 + 0.03 * lvl, 0.2 + 0.03 * lvl, 9, 3, 0.9)
	# ---- the watch hut: somebody sleeps by the mound while it burns
	_hut(b, 1.38, 0.3, lvl)
	# ---- billets waiting to be stacked: cordwood between stakes at the left, the cut ends toward the mound
	var sx := 0.14
	var sz := 0.72
	var rows := 2 + lvl
	for s: float in [-1.0, 1.0]:
		Models._w_bar(b, Vector3(sx - 0.1, 0, sz + s * 0.3), Vector3(sx - 0.1, 0.12 + 0.07 * rows, sz + s * 0.3), 0.014, WD, 4)
		Models._w_bar(b, Vector3(sx + 0.13, 0, sz + s * 0.3), Vector3(sx + 0.13, 0.12 + 0.07 * rows, sz + s * 0.3), 0.014, WD, 4)
	for row in rows:
		for k in 8 - row % 2:
			var z := sz - 0.26 + (k + 0.5 * (row % 2)) * 0.07
			var r := 0.03 + 0.006 * Models._w_h(k + row * 9, 81)
			Models._w_log(b, Vector3(sx - 0.1 - 0.02 * Models._w_h(k, row + 82), 0.034 + row * 0.062, z), Vector3(sx + 0.14, 0.034 + row * 0.062, z), r, BARK.lightened(0.12 * Models._w_h(k, row + 83)), PALE2)
	for k in 3:   # a few lying loose, where the next armful is taken from
		Models._w_log(b, Vector3(sx + 0.02 + 0.05 * k, 0.032, sz + 0.36 + 0.03 * k), Vector3(sx + 0.05 + 0.04 * k, 0.032, sz + 0.58 - 0.02 * k), 0.03, BARK.lightened(0.05 * k), PALE2, true)
	# ---- the tools: a rake and the long pole on two forked sticks, at the left of the yard
	var rx := 0.07
	for z: float in [1.5, 1.86]:
		Models._w_bar(b, Vector3(rx, 0, z), Vector3(rx, 0.34, z), 0.014, WD, 4)
		Models._w_bar(b, Vector3(rx, 0.3, z), Vector3(rx + 0.04, 0.4, z + 0.02), 0.01, WD, 3)
		Models._w_bar(b, Vector3(rx, 0.3, z), Vector3(rx - 0.04, 0.4, z - 0.02), 0.01, WD, 3)
	Models._w_bar(b, Vector3(rx, 0.345, 1.26), Vector3(rx, 0.345, 1.98), 0.011, BAMBOO, 5, -1.0, MB.BAMBOO, true)   # the pole
	Models._w_bar(b, Vector3(rx + 0.03, 0.365, 1.36), Vector3(rx + 0.03, 0.365, 1.94), 0.01, WL, 4)               # the rake's handle
	b.box(0.03, 0.02, 0.16, rx + 0.03, 0.355, 1.94, WM, MB.WOOD)
	for k in 5:
		Models._w_bar(b, Vector3(rx + 0.03, 0.36, 1.875 + 0.033 * k), Vector3(rx + 0.03, 0.29, 1.875 + 0.033 * k), 0.006, HARD, 3)
	# ---- water at hand, in case the fire breaks through, and to quench the charcoal: a jar and a coconut-shell dipper
	var jx := 0.36
	var jz := 1.88
	b.lathe(PackedVector2Array([Vector2(0.06, 0), Vector2(0.115, 0.08), Vector2(0.12, 0.17), Vector2(0.075, 0.25), Vector2(0.085, 0.275)]), jx, 0, jz, Color(0.5, 0.3, 0.2), MB.GLAZE, 10)
	b.cyl(0.07, 0.07, 0.006, jx, 0.262, jz, Color(0.25, 0.4, 0.5), MB.GLAZE, 8)
	Models._w_bar(b, Vector3(jx + 0.05, 0.28, jz), Vector3(jx - 0.1, 0.33, jz + 0.12), 0.007, WL, 3)
	b.sph(0.03, jx + 0.04, 0.275, jz, Color(0.36, 0.26, 0.18), MB.COL, Vector3(1, 0.6, 1), 6, 4)
	# an empty basket beside the mouth, blackened inside: the charcoal is tipped into it (the raker stands at its right)
	var bp := Vector3(DOME.x - 0.22, 0, DOME.z + DOME_R + 0.06)
	b.lathe(PackedVector2Array([Vector2(0.06, 0), Vector2(0.095, 0.07), Vector2(0.09, 0.12)]), bp.x, 0, bp.z, RATTAN.darkened(0.15), MB.WEAVE, 9)
	b.cyl(0.082, 0.07, 0.012, bp.x, 0.1, bp.z, COAL.lightened(0.05), MB.EARTH, 8)
	b.torus(0.09, 0.008, bp.x, 0.12, bp.z, RATTAN, MB.ROPE, 9, 3)
	if lvl == 3:   # a low fence of stakes along the back keeps the wind off the fire
		for k in 9:
			var x := 0.08 + k * 0.1
			Models._w_bar(b, Vector3(x, 0, 0.04), Vector3(x, 0.3 + 0.04 * Models._w_h(k, 91), 0.035), 0.012, WD.lightened(0.1 * Models._w_h(k, 92)), 4)
		Models._w_bar(b, Vector3(0.04, 0.2, 0.04), Vector3(0.92, 0.2, 0.04), 0.008, RATTAN, 3, -1.0, MB.ROPE)
	for k in 4:
		Models._w_blades(b, [0.06, 1.94, 1.95, 0.5][k], 0, [1.14, 0.8, 1.95, 1.96][k], 4, 0.13, k + 400)

## A lean-to of palm leaf on four poles, a sleeping platform of split bamboo under it. Better with each level: a
## raised floor and a woven back wall, then a proper little attap roof.
static func _hut(b: MB, x: float, z: float, lvl: int) -> void:
	var w := 0.5 + 0.04 * lvl
	var d := 0.42
	var hf := 0.5 + 0.03 * lvl      # the front poles
	var hb := 0.3 + 0.03 * lvl      # the back ones
	for sx: float in [-1.0, 1.0]:
		b.cyl(0.016, 0.02, hf, x + sx * w * 0.5, 0, z + d * 0.5, WD, MB.WOOD, 5)
		b.cyl(0.016, 0.02, hb, x + sx * w * 0.5, 0, z - d * 0.5, WD, MB.WOOD, 5)
		Models._w_bar(b, Vector3(x + sx * w * 0.5, hb, z - d * 0.5 - 0.06), Vector3(x + sx * w * 0.5, hf + 0.03, z + d * 0.5 + 0.1), 0.012, BAMBOO.darkened(0.15), 4, -1.0, MB.BAMBOO)
	# the platform
	var fy := 0.1 + 0.04 * lvl
	for sx: float in [-1.0, 1.0]:
		Models._w_bar(b, Vector3(x + sx * w * 0.5, fy, z - d * 0.5), Vector3(x + sx * w * 0.5, fy, z + d * 0.5), 0.012, WD, 4)
	Models._w_planks(b, x - w * 0.5, x + w * 0.5, z - d * 0.5, z + d * 0.46, fy + 0.03, 7, true, BAMBOO, 0.016, 0.02)
	b.box(0.2, 0.02, 0.12, x - w * 0.2, fy + 0.03, z - d * 0.2, Color(0.75, 0.68, 0.5), MB.PANDAN, Vector3(0, 0.2, 0))   # a mat rolled back
	if lvl >= 2:
		b.box(w, hb - fy, 0.014, x, fy, z - d * 0.5, Color(0.78, 0.66, 0.42), MB.WEAVE)
	# the roof: one slope of palm leaf, in overlapping courses
	var under := Vector3(x, -40, z)
	var rows := []
	for r in 4:
		var t := r / 3.0
		var row := PackedVector3Array()
		for k in 5:
			row.append(Vector3(x - w * 0.5 - 0.07 + (w + 0.14) * k / 4.0, lerpf(hf + 0.05, hb - 0.02, t) - 0.012 * Models._w_h(k, r + 7), z + d * 0.5 + 0.13 - (d + 0.24) * t))
		rows.append(row)
	var c0: Color = LEAFC if lvl < 3 else Models._th(0)
	Models._w_skin(b, rows, [c0.lightened(0.08), c0, c0.darkened(0.12)], MB.THATCH, under, under)
	var low := PackedVector3Array()
	for p: Vector3 in rows[0]:
		low.append(p - Vector3(0, 0.04, 0))
	Models._w_skin(b, [low, rows[0]], [c0.darkened(0.45)], MB.THATCH, Vector3(x, hf, z - 4.0), Vector3(x, hf, z - 4.0))
	for k in 2 if lvl < 3 else 3:   # poles laid over the leaf to hold it down
		var px := x - w * 0.3 + w * 0.6 * k / (1.0 if lvl < 3 else 2.0)
		Models._w_bar(b, Vector3(px, hf + 0.075, z + d * 0.5 + 0.12), Vector3(px, hb + 0.01, z - d * 0.5 - 0.1), 0.008, BAMBOO, 3, -1.0, MB.BAMBOO)
	# the watcher's lamp, hung from the front
	Models._w_lantern(b, x + w * 0.5 - 0.06, hf - 0.02, z + d * 0.5 + 0.03, 0.034, Color(1.0, 0.66, 0.28))
	# a water gourd and the night's firewood
	b.sph(0.04, x - w * 0.5 + 0.08, fy + 0.07, z + d * 0.3, Color(0.7, 0.55, 0.3), MB.CLAY, Vector3(1, 1.2, 1), 7, 5)

## The fresh earth thrown over a new ring of billets (WoodScene raises it): a band lying against the mound's foot, its
## origin at the mound's middle.
static func _skirt(b: MB) -> void:
	var n := 9
	for arc: Array in arcs():
		var from := float(arc[0])
		var to := float(arc[1])
		var ext := 0.14 * signf(from - to)   # (a little beyond the last billet at the far end; it stops short at the mouth)
		var rows := []
		for f: Vector2 in [Vector2(0.0, 0.21), Vector2(0.14, 0.185), Vector2(0.34, 0.125), Vector2(0.56, 0.04), Vector2(0.68, -0.012)]:
			var row := PackedVector3Array()
			for k in n + 1:
				var a := lerpf(from + ext, to, k / float(n))
				var thin := 1.0 - 0.8 * pow(absf(k / float(n) * 2.0 - 1.0), 4.0)   # it runs out at both ends
				row.append(on_dome(a, f.x * (0.3 + 0.7 * thin), f.y * thin, Vector3.ZERO))
			if from > to:
				row.reverse()   # (both arcs wound the same way round)
			rows.append(row)
		Models._w_skin(b, rows, [FRESH.darkened(0.08), FRESH, FRESH.lightened(0.07), SOIL.darkened(0.1)], MB.EARTH, Vector3(0, -0.2, 0), Vector3(0, 0.3, 0))
		for k in 5:   # clods
			var a := lerpf(from, to, (k + 0.5) / 5.0)
			var p := on_dome(a, 0.1 + 0.3 * Models._w_h(k, 31 + int(from * 7.0)), 0.14, Vector3.ZERO)
			b.sph(0.042, p.x, p.y, p.z, FRESH.lightened(0.12 * Models._w_h(k, 32)), MB.EARTH, Vector3(1, 0.6, 1), 5, 3, 0.3, k)

## Charcoal raked out before the mouth (WoodScene sizes it): black lumps and whole charred sticks, at the origin.
static func _coal_heap(b: MB) -> void:
	b.sph(0.2, 0, 0, 0, COAL, MB.CRAG, Vector3(1, 0.42, 0.8), 9, 5, 0.3, 4)
	for k in 14:
		var a := Models._w_h(k, 51) * TAU
		var r := 0.05 + 0.15 * Models._w_h(k, 52)
		var s := 0.03 + 0.022 * Models._w_h(k, 53)
		b.box(s * 1.3, s, s, cos(a) * r, 0.02 + 0.05 * (1.0 - r / 0.2), sin(a) * r * 0.8, COAL.lightened(0.05 * (k % 3)), MB.WOOD, Vector3(a, a * 2.0, 0.4))
	for k in 5:
		var a := k * 1.3 + 0.4
		Models._w_bar(b, Vector3(cos(a) * 0.04, 0.07, sin(a) * 0.04), Vector3(cos(a) * 0.2, 0.03, sin(a) * 0.16), 0.014, COAL.lightened(0.04), 5, -1.0, MB.COL, true)
	for k in 4:   # a few still glow at the heart
		var a := k * 1.7
		b.box(0.022, 0.014, 0.022, cos(a) * 0.05, 0.078, sin(a) * 0.04, Color(1.0, 0.4, 0.08), MB.FIRE, Vector3(0.3, a, 0.2))
