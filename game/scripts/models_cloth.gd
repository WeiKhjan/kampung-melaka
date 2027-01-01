class_name ModelsCloth
extends RefCounted
## The cloth chain: the Fibre Shelter (pondok_serat), the Weaving House (tenun) and the Dye Yard (celup). All 2 x 2,
## front toward +z / +x.
##
## Honest to the fifteenth century: fibre from the bark of the terap tree and from wild plants, beaten and combed by
## hand; a backstrap loom, tied to a post of the house at one end and to the weaver's back at the other (no frame, no
## treadles); a small spinning wheel; dyes that grow here (indigo, sappanwood, mengkudu root, mangrove bark, mangosteen
## rind). The cloths are plain, striped or checked, never patterned with anything sacred, and none is all yellow: that
## was the ruler's colour.
##
## What MOVES with the work is not in these meshes: the cloth that grows on the loom, the wheel, the hanks of ship
## thread on the rail, the cloths that fill the lines (ClothScene). The places below are shared with ClothScene and
## with the routines in Life.WORK, so that a mallet comes down where the bark lies.

const WD := Models.WD
const WM := Models.WM
const WL := Models.WL
const BAMBOO := Models.BAMBOO
const BARK := Color(0.4, 0.29, 0.2)        # terap in its bark
const INNER := Color(0.9, 0.75, 0.52)      # the inner bark, fresh
const BARED := Color(0.7, 0.46, 0.27)      # the wood under it
const BASTC := Color(0.86, 0.72, 0.5)      # beaten bark cloth
const FIBRE := Color(0.96, 0.9, 0.72)      # combed and dried
const FIBRE2 := Color(0.87, 0.77, 0.54)
const PLAIN := Color(0.96, 0.92, 0.82)     # cloth as it comes off the loom
const PLAIN2 := Color(0.86, 0.79, 0.64)
const HARD := Color(0.36, 0.24, 0.16)
const RATTAN := Color(0.78, 0.64, 0.38)
const EARTH := Color(0.6, 0.49, 0.35)
const LEAFC := Color(0.36, 0.6, 0.24)
const INDIGO := Color(0.14, 0.25, 0.56)
const INDIGO2 := Color(0.09, 0.13, 0.3)    # dipped many times
const GREEN := Color(0.6, 0.72, 0.2)       # indigo as it leaves the jar
const SAPPAN := Color(0.78, 0.15, 0.13)
const MENGKUDU := Color(0.85, 0.36, 0.22)
const BROWN := Color(0.5, 0.29, 0.16)
const LIME := Color(0.97, 0.96, 0.92)
const CLAY := Color(0.52, 0.3, 0.19)
## Cotton thread off the ships: brighter than anything grown here.
const THREAD: Array[Color] = [Color(0.9, 0.16, 0.18), Color(0.1, 0.42, 0.82), Color(0.99, 0.97, 0.92), Color(0.06, 0.6, 0.5)]

# ---- the shelter: places in its plan (x toward the right, z toward the front) ----
const TERAP := Vector3(0.62, 0.0, 1.16)       # the near end of the length of terap that is peeled; it runs toward +x
const TERAP_H := 0.17                         # its middle above the ground, on two trestles
const TERAP_LEN := 0.62
const TERAP_R := 0.05
const BEATLOG := Vector3(0.62, 0.0, 1.76)     # the log the bark is beaten on; along x
const BEATLOG_R := 0.062
const COMB := Vector3(1.52, 0.0, 1.32)        # the comber's block and blade
const TROUGH := Vector3(1.42, 0.0, 1.84)      # the dug-out trough, along x
const SHELTER_PILE := Vector3(1.46, 0.0, 0.42)
const AT_PEEL := Vector3(0.36, 0.0, 1.16)     # at the end of the log, looking along it
const AT_BEAT := Vector3(0.62, 0.0, 1.56)     # kneeling behind the log, facing the front
const AT_COMB := Vector3(1.52, 0.0, 1.08)     # on a stool behind the block

# ---- the house: the floor of the verandah, and who sits where on it ----
const FLOOR := 0.3
const DECK := Rect2(0.06, 0.86, 1.42, 0.92)   # x, z, width, depth
const AT_WEAVE := Vector3(0.24, FLOOR, 1.5)   # facing the post on the right
const LOOM_POST := Vector3(0.98, FLOOR, 1.5)  # a post of the house: the loom is tied to it
const AT_SPIN := Vector3(1.2, FLOOR, 1.2)
const AT_TWIST := Vector3(0.47, FLOOR, 1.08)     # (between the weaver and the loom's post as the camera sees it)
const RAIL := Vector3(0.62, FLOOR + 0.5, 0.96)   # the middle of the rail of skeins under the eaves; along x
const RAIL_LEN := 1.0
const HANKS := 6                              # hanks of ship thread that find room on it
const HOUSE_PILE := Vector3(1.72, 0.12, 1.5)

# ---- the yard ----
const JARS: Array[Vector3] = [Vector3(0.34, 0, 0.86), Vector3(0.74, 0, 0.86), Vector3(1.14, 0, 0.86)]   # the row under the lean-to
const JAR_R := 0.1                            # their mouths, inside
const JAR_H := 0.25
const VAT := Vector3(0.38, 0, 1.5)            # the indigo jar, out in the yard
const REACH := 0.24                           # a worker stands this far behind the jar they work at
const LINE_Y := 0.47
const LINES: Array[Vector3] = [Vector3(0.96, LINE_Y, 1.72), Vector3(0.96, LINE_Y, 1.22)]   # the left ends; they run toward +x
const LINE_LEN := 0.96
const CLOTHS := 4                             # cloths on each line
const YARD_PILE := Vector3(1.64, 0.12, 0.62)

static func build(b: MB, id: String, lvl: int) -> void:
	match id:
		"pondok_serat": _pondok(b, lvl)
		"tenun": _tenun(b, lvl)
		"celup": _celup(b, lvl)
		"cloth_loom": loom(b)
		"cloth_web": web(b, 1.0)
		"cloth_beam": _roll(b)
		"cloth_wheel": wheel(b)
		"cloth_hank0", "cloth_hank1", "cloth_hank2", "cloth_hank3": skein(b, Vector3.ZERO, 0.2, THREAD[int(id.right(1))])
		"cloth_hung0", "cloth_hung1", "cloth_hung2", "cloth_hung3", "cloth_hung4", "cloth_hung5", "cloth_hung6", "cloth_hung7":
			hung(b, int(id.right(1)))

# ---------- cloth ----------

## A sheet of cloth through rows of points, seen from both sides. `col` (u 0..1 across, v 0..1 along the rows) -> Color.
## For a length hung over a rail at local y = 0, drop is the distance to its lower hem.
static func sheet(b: MB, rows: Array, col: Callable, mat := MB.COTTON, drop := 0.0) -> void:
	var s := b._buf(mat)
	var m2 := Vector2(mat, 0)
	var nr := rows.size()
	var n := (rows[0] as PackedVector3Array).size()
	var mid := n / 2   # the threads are measured along the cloth, so that they are as fine on a small piece as on a large one
	var us := PackedFloat32Array([0.0])
	for j in range(1, n):
		us.append(us[j - 1] + (rows[nr / 2][j] as Vector3).distance_to(rows[nr / 2][j - 1]))
	var vs := PackedFloat32Array([0.0])
	for k in range(1, nr):
		vs.append(vs[k - 1] + (rows[k][mid] as Vector3).distance_to(rows[k - 1][mid]))
	for side: float in [1.0, -1.0]:
		var nrm: Array = []
		for k in nr:
			var l := PackedVector3Array()
			var row: PackedVector3Array = rows[k]
			for j in n:
				var du := row[mini(j + 1, n - 1)] - row[maxi(j - 1, 0)]
				var dv: Vector3 = rows[mini(k + 1, nr - 1)][j] - rows[maxi(k - 1, 0)][j]
				l.append((b.base.basis * dv.cross(du)).normalized() * side)
			nrm.append(l)
		for k in nr - 1:
			for j in n - 1:   # (a colour of its own for every cell, so that stripes have an edge)
				var c := b._shaded(col.call((j + 0.5) / (n - 1), (k + 0.5) / (nr - 1)), 1.0 if side > 0.0 else 0.9)
				var i0 := s.v.size()
				for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					var point: Vector3 = rows[k + q.y][j + q.x]
					s.v.append(b.base * point)
					s.n.append(nrm[k + q.y][j + q.x])
					# Pin both faces over the rail. A shorter flap catches less wind.
					if drop > 0.0:
						c.a = 1.0 - b.sway * smoothstep(0.02, drop, -point.y)
					s.c.append(c)
					s.uv.append(Vector2(us[j + q.x], vs[k + q.y]))
					s.uv2.append(m2)
				b._face(s, i0, i0 + 1, i0 + 2)
				b._face(s, i0, i0 + 2, i0 + 3)

## The plain weaves of the kampung: stripes, checks and bands. No cloth is all yellow.
static func pattern(k: int, u: float, v: float) -> Color:
	match k % 8:
		0:   # indigo, two pale stripes
			return Color(0.72, 0.8, 0.92) if absf(absf(u - 0.5) - 0.28) < 0.05 else INDIGO
		1:   # red, a dark band at the foot
			return Color(0.42, 0.07, 0.09) if v > 0.72 and v < 0.88 else SAPPAN
		2:   # brown and cream stripes
			return PLAIN if int(u * 8.0) % 4 == 1 else BROWN
		3:   # indigo check
			var a := int(u * 8.0) % 2
			var c := int(v * 8.0) % 2
			return INDIGO2 if a + c == 2 else (INDIGO if a + c == 1 else Color(0.62, 0.72, 0.88))
		4:   # brick red from mengkudu root
			return Color(0.97, 0.82, 0.66) if v > 0.12 and v < 0.2 or v > 0.8 and v < 0.88 else MENGKUDU
		5:   # nearly black: indigo over mangosteen
			return SAPPAN if absf(u - 0.5) < 0.07 else INDIGO2
		6:   # red check
			var a := int(u * 8.0) % 4 == 0
			var c := int(v * 8.0) % 4 == 0
			return INDIGO2 if a and c else (Color(0.5, 0.1, 0.14) if a or c else SAPPAN.lightened(0.08))
		_:   # clear blue
			return Color(0.2, 0.42, 0.74) if v < 0.84 else INDIGO2

## A cloth hung over a line at the origin (along x), the long side before it.
static func hung(b: MB, k: int, w := 0.215, h := 0.31) -> void:
	b.sway = 0.35
	var rows: Array = []
	var nc := 9
	for r in 9:   # up the short side behind, over the line, down the front
		var y: float = [-h * 0.5, -h * 0.25, -0.02, 0.006, -0.015, -h * 0.3, -h * 0.55, -h * 0.8, -h][r]
		var z: float = [-0.016, -0.014, -0.012, 0.0, 0.012, 0.016, 0.018, 0.02, 0.022][r]
		var row := PackedVector3Array()
		for j in nc:
			var u := float(j) / (nc - 1)
			var ripple := 0.009 * sin(u * 13.0 + k * 1.7) * clampf(-y / h * 1.6, 0.0, 1.0)
			row.append(Vector3((u - 0.5) * w, y, z + ripple))
		rows.append(row)
	sheet(b, rows, func(u: float, v: float) -> Color: return pattern(k, u, absf(v - 0.375) / 0.625), MB.COTTON, h)
	b.sway = 0.0
	for s: float in [-1.0, 1.0]:   # split-bamboo pegs
		b.box(0.012, 0.045, 0.034, s * w * 0.36, -0.026, 0.0, RATTAN.lightened(0.2), MB.BAMBOO)

## Cloths folded and laid one on another, on the frame `o`: `n` of them; `dyed` in colours, else as the loom gives them.
static func folded(b: MB, o: Transform3D, n: int, dyed: bool, from := 0) -> void:
	b.base = o
	for k in n:
		var c := (pattern(k * 3 + from, 0.62, 0.5) if dyed else (PLAIN if (k + from) % 2 == 0 else PLAIN.lerp(PLAIN2, 0.45)).darkened(0.12))   # (as white as that the sun would drown its threads)
		if dyed:
			c = [INDIGO, SAPPAN, BROWN, Color(0.24, 0.48, 0.78), MENGKUDU][(k + from) % 5]
		var y := 0.003 + k * 0.034
		var w := 0.19 - 0.012 * ((k * 2 + from) % 3)
		var x := 0.006 * ((k + from) % 3 - 1)
		for e in 2:   # each folded in four: two rounded folds toward the front, the open edges behind
			b.box(w, 0.0155, 0.118, x, y + e * 0.0165, -0.004, c.darkened(0.05 * e), MB.COTTON, Vector3.ZERO, 0.12)
			b.cyl(0.0085, 0.0085, w, x - w * 0.5, y + 0.0078 + e * 0.0165, 0.055, c.lightened(0.06), MB.COTTON, 6, Vector3(0, 0, -PI * 0.5), 0.1)
		var edge := (Color(0.95, 0.88, 0.74) if (k + from) % 2 == 0 else INDIGO2) if dyed else (Color(0.74, 0.3, 0.22) if k % 2 == 0 else Color(0.3, 0.42, 0.62))
		for s: float in [-0.3, 0.3]:   # the stripes of the border run across the fold
			b.box(0.014, 0.036, 0.13, x + s * w, y - 0.001, 0.0, edge, MB.COTTON, Vector3.ZERO, 0.0)

# ---------- fibre and thread ----------

## `n` bundles of combed fibre side by side on the frame `o`: long pale strands tied round the middle, loose at the ends.
static func fibre(b: MB, o: Transform3D, n: int, strands_ := 7) -> void:
	for k in n:
		var up := 1 if k >= 3 else 0
		var z := ((k - (mini(n, 3) - 1) * 0.5) * 0.058) if up == 0 else ((k - 3) - (n - 4) * 0.5) * 0.06
		b.base = o * Transform3D(Basis(Vector3.UP, 0.07 * ((k * 2) % 3 - 1)), Vector3(0, 0.032 + up * 0.046, z))
		tress(b, 0.115, 0.027, k, strands_)
	b.base = o

## One bundle along x about the origin.
static func tress(b: MB, half: float, r: float, k := 0, n := 7) -> void:   # (n - 1 strands round one in the middle)
	for j in n:
		var a := TAU * j / (n - 1.0)
		var q := 0.0 if j == n - 1 else r * 0.62
		var c := cos(a + k) * q
		var s := sin(a + k) * q
		var ln := half * (1.0 - 0.09 * ((j * 2 + k) % 3))
		b.tube(PackedVector3Array([Vector3(-ln, s * 1.7 - 0.006, c * 1.7), Vector3(-ln * 0.45, s * 1.25, c * 1.25), Vector3(0, s * 0.75, c * 0.75), Vector3(ln * 0.45, s * 1.25, c * 1.25), Vector3(ln, s * 1.7 - 0.006, c * 1.7)]),
			r * 0.44, FIBRE.lerp(FIBRE2, 0.35 * ((j + k) % 3)).darkened(0.12), MB.HAIR, 4, -1.0, 0.2, false)
	b.torus(r * 0.98, r * 0.2, 0, 0, 0, Color(0.62, 0.42, 0.22), MB.ROPE, 7, 3, Vector3(0, 0, PI * 0.5))

## Hanks of cotton thread off the ship on the frame `o`: twisted, bright, in a small heap.
static func hanks(b: MB, o: Transform3D, n: int) -> void:
	for k in n:
		var up := k / 3
		b.base = o * Transform3D(Basis(Vector3.UP, 0.12 * (k % 3 - 1)), Vector3(0.008 * (k % 2), 0.026 + up * 0.042, (k % 3 - 1) * 0.05 + 0.02 * up))
		var c := THREAD[k % THREAD.size()]
		for s in 2:   # two strands wound round each other
			var pts := PackedVector3Array()
			for q in 9:
				var a := q * PI * 0.5 + s * PI
				pts.append(Vector3((q - 4) * 0.026, cos(a) * 0.011, sin(a) * 0.011))
			b.tube(pts, 0.0145, c.darkened(0.12 * s), MB.ROPE, 5)
		b.torus(0.017, 0.007, 0.104, 0.004, 0, c.lightened(0.1), MB.ROPE, 7, 3, Vector3(PI * 0.5, 0, 0))
	b.base = o

## A skein hung over a rail at `p`: a long flat loop, `ln` deep.
static func skein(b: MB, p: Vector3, ln: float, c: Color) -> void:
	for j in 4:
		var x := p.x + (j - 1.5) * 0.013
		b.tube(PackedVector3Array([Vector3(x, p.y - ln, p.z + 0.012), Vector3(x * 1.0, p.y - ln * 0.5, p.z + 0.021), Vector3(x, p.y + 0.006, p.z + 0.014), Vector3(x, p.y + 0.012, p.z), Vector3(x, p.y + 0.004, p.z - 0.014), Vector3(x, p.y - ln * 0.5, p.z - 0.018), Vector3(x, p.y - ln, p.z + 0.004)]),
			0.0085, c.darkened(0.1 * (j % 2)), MB.HAIR, 4, -1.0, 0.2, false)
	b.box(0.058, 0.014, 0.05, p.x, p.y - ln * 0.42, p.z, c.darkened(0.35), MB.COTTON)

## A coil of cord lying flat on the ground at (x, y, z).
static func coil(b: MB, x: float, y: float, z: float, r := 0.075, n := 3) -> void:
	for k in n:
		b.torus(r - 0.004 * k, 0.012, x + 0.004 * (k % 2), y + 0.012 + 0.021 * k, z, FIBRE2.darkened(0.06 * (k % 2)), MB.ROPE, 11, 4)

## A rolled mat lying along `dir` at p.
static func mat_roll(b: MB, p: Vector3, dir: Vector3, r := 0.045, c := Color(0.8, 0.68, 0.42)) -> void:
	var d := dir * 0.5
	b.tube(PackedVector3Array([p - d + Vector3(0, r, 0), p + d + Vector3(0, r, 0)]), r, c, MB.PANDAN, 9)
	for s: float in [-1.0, 1.0]:
		Models._w_disc(b, p + d * s * 1.004 + Vector3(0, r, 0), dir.normalized() * s, r * 0.72, c.darkened(0.3), MB.PANDAN, 8)
		Models._w_disc(b, p + d * s * 1.012 + Vector3(0, r, 0), dir.normalized() * s, r * 0.36, c.lightened(0.1), MB.PANDAN, 7)

# ---------- the loom and the wheel (in the frame of whoever works at them: they sit at the origin and face +z) ----------

const BREAST := Vector3(0, 0.112, 0.112)     # the cloth beam, held in the lap by the strap
const WARP := Vector3(0, 0.29, 0.66)         # the warp beam, tied to the post
const WEB_MAX := 0.19                        # how long the cloth is when a batch is done

## Along the warp, `d` metres from the cloth beam.
static func on_warp(d: float) -> Vector3:
	return BREAST + (WARP - BREAST).normalized() * d

## The backstrap loom: threads stretched from a beam at the house post to a beam in the weaver's lap, a rod that lifts
## every other thread, a flat stick that holds the threads apart, and the cords round the post.
static func loom(b: MB) -> void:
	var ln := (WARP - BREAST).length()
	var tilt := -atan2(WARP.y - BREAST.y, WARP.z - BREAST.z)
	var old := b.base
	b.base = old * Transform3D(Basis(Vector3.RIGHT, tilt), BREAST)
	for k in 13:   # the warp: bands of thread, a few in colour for the stripes
		var x := (k - 6) * 0.0135
		var c := Color(0.72, 0.2, 0.17) if k in [2, 10] else (Color(0.24, 0.38, 0.66) if k in [4, 8] else PLAIN)
		b.box(0.0085, 0.0035, ln, x, -0.002, ln * 0.5, c, MB.COTTON, Vector3.ZERO, 0.05)
	b.tube(PackedVector3Array([Vector3(-0.125, 0.0, ln), Vector3(0.125, 0.0, ln)]), 0.013, WM, MB.WOOD, 6)   # the warp beam
	b.box(0.23, 0.007, 0.034, 0, 0.006, 0.42, BAMBOO, MB.BAMBOO)                                               # the stick that parts the threads
	b.tube(PackedVector3Array([Vector3(-0.115, 0.026, 0.335), Vector3(0.115, 0.026, 0.335)]), 0.0068, HARD.lightened(0.2), MB.WOOD, 5)   # the heddle rod
	for k in 7:
		var x := (k - 3) * 0.026
		b.box(0.003, 0.026, 0.012, x, 0.0, 0.335, Color(0.97, 0.95, 0.88), MB.COTTON)
	for s: float in [-1.0, 1.0]:   # tied to the post
		b.tube(PackedVector3Array([Vector3(s * 0.11, 0.0, ln), Vector3(s * 0.05, 0.004, ln + 0.05), Vector3(s * 0.024, 0.004, ln + 0.09)]), 0.0055, RATTAN, MB.ROPE, 4)
	b.base = old

## The cloth already woven, one unit long from the cloth beam (scaled along z by whoever draws it): a different face from
## the bare threads, closed, with stripes across.
static func web(b: MB, ln: float) -> void:
	var from := b.mark()
	b.box(0.186, 0.007, ln, 0, 0.0, ln * 0.5, PLAIN.lightened(0.2), MB.COTTON, Vector3.ZERO, 0.04)
	for k in [2, 4, 8, 10]:
		b.box(0.0095, 0.0085, ln, (k - 6) * 0.0135, 0.0, ln * 0.5, Color(0.72, 0.2, 0.17) if k in [2, 10] else Color(0.24, 0.38, 0.66), MB.COTTON, Vector3.ZERO, 0.04)
	for k in 7:
		b.box(0.187, 0.009, ln * 0.035, 0, 0.0, ln * (0.09 + 0.14 * k), Color(0.72, 0.2, 0.17) if k % 3 == 1 else Color(0.24, 0.38, 0.66), MB.COTTON, Vector3.ZERO, 0.04)
	if ln > 0.5:   # drawn a tenth to a fifth as long as it is made: its threads with it
		for i in range(from, b.solid.v.size()):
			if absf(b.solid.n[i].y) > 0.5:
				b.solid.uv[i].y *= WEB_MAX * 0.7

## The cloth beam in the lap with the cloth rolled on it, about its own axis (x); and the strap round the back.
static func _roll(b: MB) -> void:
	b.tube(PackedVector3Array([Vector3(-0.135, 0, 0), Vector3(0.135, 0, 0)]), 0.011, WM, MB.WOOD, 6)
	b.tube(PackedVector3Array([Vector3(-0.093, 0, 0), Vector3(0.093, 0, 0)]), 0.021, PLAIN, MB.COTTON, 8)

## A pair of beams' worth of cloth, the strap: a band of woven cane from one end of the beam round the back to the other.
static func strap(b: MB) -> void:
	var rows: Array = []
	for k in 13:
		var a := PI * k / 12.0
		var c := Vector3(cos(a) * 0.132, BREAST.y - 0.004, BREAST.z - 0.02 - sin(a) * 0.215)
		var h := 0.012 + 0.024 * sin(a)
		rows.append(PackedVector3Array([c - Vector3(0, h, 0), c, c + Vector3(0, h, 0)]))
	sheet(b, rows, func(_u: float, v: float) -> Color: return Color(0.66, 0.2, 0.16) if int(v * 24.0) % 3 != 0 else Color(0.93, 0.8, 0.5), MB.PANDAN)

# The spinning wheel, in the frame of whoever spins: the wheel's hub, the crank, the spindle's tip.
const HUB := Vector3(-0.088, 0.142, 0.215)
const WHEEL_R := 0.112
const CRANK := 0.045                          # how far from the hub the hand goes round
const CRANK_Z := -0.034                       # the crank is on the spinner's side
const SPINDLE := Vector3(0.135, 0.092, 0.2)

## The wheel about its own hub, turning about z: two hoops of split cane, spokes, and the crank toward the spinner.
static func wheel(b: MB) -> void:
	for s: float in [-1.0, 1.0]:
		b.torus(WHEEL_R, 0.008, 0, 0, s * 0.02, RATTAN.darkened(0.1), MB.WOOD, 18, 4, Vector3(PI * 0.5, 0, 0))
		for k in 3:
			var a := PI * k / 3.0
			b.tube(PackedVector3Array([Vector3(cos(a), sin(a), s * 0.02 / WHEEL_R) * WHEEL_R, Vector3(-cos(a), -sin(a), s * 0.02 / WHEEL_R) * WHEEL_R]), 0.007, WL, MB.WOOD, 4)
	for k in 12:   # the lacing of cord between the hoops, on which the belt runs
		var a := TAU * k / 12.0
		b.box(0.007, 0.007, 0.044, cos(a) * WHEEL_R, sin(a) * WHEEL_R, 0, FIBRE, MB.ROPE)
	b.tube(PackedVector3Array([Vector3(0, 0, -0.04), Vector3(0, 0, 0.034)]), 0.013, HARD.lightened(0.15), MB.WOOD, 6)
	b.box(0.016, CRANK + 0.012, 0.008, 0, -0.004, -0.036, HARD.lightened(0.1), MB.WOOD)
	b.tube(PackedVector3Array([Vector3(0, CRANK, -0.032), Vector3(0, CRANK, -0.062)]), 0.007, WL, MB.WOOD, 5)

## What the wheel stands in: a plank on the floor, two posts for the hub, two for the spindle, the belt between.
static func wheel_stand(b: MB) -> void:
	b.box(0.36, 0.022, 0.07, 0.02, 0.0, HUB.z, WM, MB.WOOD)
	for s: float in [-1.0, 1.0]:
		b.box(0.05, 0.02, 0.15, 0.02 + s * 0.15, 0.0, HUB.z, WM.darkened(0.12), MB.WOOD)
		b.box(0.018, HUB.y + 0.004, 0.011, HUB.x, 0.012, HUB.z + s * 0.03, WM, MB.WOOD)
	for s: float in [-1.0, 1.0]:
		b.box(0.014, 0.09, 0.01, SPINDLE.x - 0.016 + s * 0.026, 0.016, HUB.z, WL, MB.WOOD)
	b.tube(PackedVector3Array([SPINDLE + Vector3(-0.055, 0, 0.012), SPINDLE + Vector3(0.028, 0, 0.004)]), 0.0042, Color(0.5, 0.52, 0.56), MB.IRON, 5, 0.002)
	b.cyl(0.019, 0.006, 0.036, SPINDLE.x - 0.006, SPINDLE.y, SPINDLE.z + 0.008, PLAIN, MB.COTTON, 8, Vector3(0, 0, -PI * 0.5), 0.1)   # the thread wound on
	for s: float in [-1.0, 1.0]:   # the belt
		b.tube(PackedVector3Array([HUB + Vector3(0, s * WHEEL_R, 0), Vector3(SPINDLE.x - 0.034, SPINDLE.y + s * 0.008, HUB.z)]), 0.003, Color(0.93, 0.88, 0.74), MB.ROPE, 3)

# ---------- icons (Thumbs) ----------

static func icon(b: MB, r: String) -> void:
	match r:
		"serat":   # a big hank of pale fibre, tied, its ends loose, standing on its foot
			for j in 13:
				var a := TAU * j / 12.0
				var q := 0.0 if j == 12 else 1.0
				b.tube(PackedVector3Array([Vector3(cos(a) * 0.3 * q, 0.0, sin(a) * 0.22 * q), Vector3(cos(a) * 0.2 * q, 0.24, sin(a) * 0.15 * q), Vector3(cos(a) * 0.09 * q, 0.5, sin(a) * 0.08 * q), Vector3(cos(a) * 0.17 * q, 0.72, sin(a) * 0.12 * q), Vector3(cos(a) * 0.27 * q, 0.86 - 0.05 * (j % 3), sin(a) * 0.18 * q)]),
					0.052, FIBRE.lerp(FIBRE2, 0.4 * (j % 3)), MB.HAIR, 5, 0.034)
			b.torus(0.125, 0.042, 0, 0.5, 0, Color(0.58, 0.34, 0.16), MB.ROPE, 12, 5)
			b.torus(0.13, 0.03, 0, 0.44, 0, Color(0.66, 0.42, 0.22), MB.ROPE, 12, 5)
		"kain", "kain_celup":   # three cloths folded and stacked
			var dyed := r == "kain_celup"
			var from := b.mark()
			var cols: Array = [INDIGO, SAPPAN, Color(0.62, 0.36, 0.18)] if dyed else [PLAIN, PLAIN.lerp(PLAIN2, 0.5), PLAIN.lightened(0.3)]
			for k in 3:
				var c: Color = cols[k]
				var y := k * 0.225
				for e in 2:
					b.box(0.86, 0.1, 0.52, 0, y + e * 0.108, -0.03, c.darkened(0.07 * e), MB.COTTON, Vector3.ZERO, 0.15)
					b.cyl(0.053, 0.053, 0.86, -0.43, y + 0.05 + e * 0.108, 0.23, c.lightened(0.1), MB.COTTON, 8, Vector3(0, 0, -PI * 0.5), 0.12)
				var edge: Color = Color(0.97, 0.9, 0.76) if dyed else [Color(0.78, 0.26, 0.2), Color(0.25, 0.4, 0.68), Color(0.78, 0.26, 0.2)][k]
				for s: float in [-0.3, -0.21, 0.27]:
					b.box(0.05, 0.225, 0.575, s, y - 0.003, 0.0, edge, MB.COTTON, Vector3.ZERO, 0.0)
			b.pattern(from, 0.3)   # (drawn four times as large as the cloths themselves)

# ---------- the Fibre Shelter ----------

## The length of terap on its trestles, lying along +x from the origin: its bark opened along the top, `bare` 0..1 of the
## way round already pale.
static func terap_log(b: MB) -> void:
	var y := TERAP_H
	for k in 2:   # the trestles: two crossed poles each
		var x := 0.1 + k * (TERAP_LEN - 0.2)
		for s: float in [-1.0, 1.0]:
			Models._w_bar(b, Vector3(x + s * 0.012, 0, -s * 0.13), Vector3(x + s * 0.012, y + 0.05, s * 0.085), 0.013, BARK.lightened(0.14), 5)
		b.torus(0.022, 0.006, x, y - 0.052, 0, RATTAN, MB.ROPE, 6, 3, Vector3(0, 0, PI * 0.5))
	b.tube(PackedVector3Array([Vector3(0, y, 0), Vector3(TERAP_LEN, y, 0)]), TERAP_R, BARK, MB.WOOD, 9)
	for s: float in [0.0, 1.0]:
		Models._w_disc(b, Vector3(s * (TERAP_LEN + 0.004) - 0.002, y, 0), Vector3(s * 2.0 - 1.0, 0, 0), TERAP_R * 0.9, Color(0.93, 0.83, 0.62), MB.WOOD, 9)
	# where the strips have come away: the pale wood underneath, in long panels along the top and the near side
	for k in 3:
		var a := 0.52 * k
		var ln := TERAP_LEN * (0.97 - 0.2 * k)
		b.box(ln, 0.006, TERAP_R * 0.5, ln * 0.5, y + cos(a) * (TERAP_R - 0.003), sin(a) * (TERAP_R - 0.003), BARED.darkened(0.06 * k), MB.WOOD, Vector3(a, 0, 0), 0.0)

## The beating log, along x about the origin, its top worn flat and pale.
static func beat_log(b: MB) -> void:
	b.tube(PackedVector3Array([Vector3(-0.3, BEATLOG_R, 0), Vector3(0.3, BEATLOG_R, 0)]), BEATLOG_R, BARK.lightened(0.05), MB.WOOD, 9)
	for s: float in [-1.0, 1.0]:
		Models._w_disc(b, Vector3(s * 0.303, BEATLOG_R, 0), Vector3(s, 0, 0), BEATLOG_R * 0.9, WL.lightened(0.2), MB.WOOD, 9)
		b.extrude(PackedVector2Array([Vector2(-0.03, 0), Vector2(0.03, 0), Vector2(0.0, 0.04)]), 0.05, s * 0.2, 0.0, 0.066, HARD.lightened(0.15), MB.WOOD, Vector3(0, PI * 0.5, 0))
		b.extrude(PackedVector2Array([Vector2(-0.03, 0), Vector2(0.03, 0), Vector2(0.0, 0.04)]), 0.05, s * 0.2, 0.0, -0.066, HARD.lightened(0.15), MB.WOOD, Vector3(0, PI * 0.5, 0))
	b.box(0.5, 0.01, 0.07, 0, BEATLOG_R * 2.0 - 0.009, 0, BARED.darkened(0.1), MB.WOOD)

## The comber's block: a post with a flat top, a blade held down on it by a springy bamboo; a rail for the clean strands
## at the left. The worker sits behind it, at the origin less COMB_Z.
const COMB_Z := 0.24
const COMB_Y := 0.2                            # where the leaf passes under the blade
static func comb_block(b: MB) -> void:
	b.lathe(PackedVector2Array([Vector2(0.055, 0), Vector2(0.045, 0.05), Vector2(0.045, COMB_Y - 0.006)]), 0, 0, 0, BARK.lightened(0.1), MB.WOOD, 8)
	b.box(0.17, 0.02, 0.062, 0, COMB_Y - 0.016, 0, WL.lightened(0.1), MB.WOOD)
	b.box(0.15, 0.036, 0.007, 0, COMB_Y + 0.008, 0, Color(0.6, 0.6, 0.62), MB.IRON)                      # the blade, edge down
	b.box(0.17, 0.018, 0.018, 0, COMB_Y + 0.042, 0, HARD.lightened(0.12), MB.WOOD)
	b.tube(PackedVector3Array([Vector3(0.0, COMB_Y + 0.055, 0.0), Vector3(-0.1, COMB_Y + 0.09, 0.02), Vector3(-0.2, COMB_Y + 0.02, 0.03), Vector3(-0.21, 0.0, 0.03)]), 0.0085, BAMBOO, MB.BAMBOO, 5)
	for k in 5:   # what is scraped away: a small green heap before the block
		b.box(0.05, 0.006, 0.02, 0.05 * sin(k * 2.0), 0.004 + 0.004 * k, 0.07 + 0.02 * cos(k * 1.7), LEAFC.darkened(0.1 * (k % 3)), MB.COL, Vector3(0.1, k * 1.1, 0.1))

## A little rail on two forked sticks, strands over it: `n` of them.
static func strand_rail(b: MB, n: int, h := 0.3, w := 0.22) -> void:
	for s: float in [-1.0, 1.0]:
		Models._w_bar(b, Vector3(s * w * 0.5, 0, 0), Vector3(s * w * 0.5, h + 0.03, 0), 0.0095, BAMBOO.darkened(0.15), 5, -1.0, MB.BAMBOO)
	Models._w_bar(b, Vector3(-w * 0.62, h, 0), Vector3(w * 0.62, h, 0), 0.0085, BAMBOO, 5, -1.0, MB.BAMBOO)
	for k in n:
		strands(b, Vector3((k - (n - 1) * 0.5) * w * 0.8 / maxf(n, 2.0), h, 0), 0.2, k)

## Combed fibre thrown over a rail at p: a fall of fine pale strands on both sides, `ln` long.
static func strands(b: MB, p: Vector3, ln: float, k: int, w := 0.05) -> void:
	for j in 5:
		var x := p.x + (j - 2) * w * 0.2
		var d := ln * (1.0 - 0.1 * ((j * 2 + k) % 3))
		b.tube(PackedVector3Array([Vector3(x * 1.0 + (j - 2) * 0.004, p.y - d, p.z + 0.02), Vector3(x, p.y - d * 0.4, p.z + 0.016), Vector3(x, p.y + 0.008, p.z), Vector3(x, p.y - d * 0.4, p.z - 0.016), Vector3(x + (j - 2) * 0.003, p.y - d * 0.85, p.z - 0.018)]),
			0.0078, FIBRE.lerp(FIBRE2, 0.32 * ((j + k) % 3)).darkened(0.12), MB.HAIR, 4, 0.005, 0.2, false)

## The trough: a dug-out length of trunk full of water, strips of bark soaking in it, their ends over the rim. Along x.
static func trough(b: MB, ln := 0.62) -> void:
	var h := ln * 0.5
	b.box(ln, 0.12, 0.2, 0, 0.0, 0, WM.lightened(0.04), MB.WOOD)
	for s: float in [-1.0, 1.0]:
		b.box(ln, 0.03, 0.028, 0, 0.11, s * 0.088, WM.lightened(0.12), MB.WOOD)
		b.box(0.04, 0.03, 0.2, s * (h - 0.02), 0.11, 0, WM.lightened(0.12), MB.WOOD)
	b.box(ln - 0.06, 0.006, 0.15, 0, 0.119, 0, Color(0.36, 0.5, 0.48), MB.GLAZE)
	for k in 4:
		var x := -h + 0.13 + k * (ln - 0.24) / 3.0
		b.tube(PackedVector3Array([Vector3(x - 0.03, 0.122, -0.06), Vector3(x, 0.128, 0.02), Vector3(x + 0.012, 0.146, 0.09), Vector3(x + 0.02, 0.09, 0.114), Vector3(x + 0.022, 0.03 + 0.02 * (k % 2), 0.118)]), 0.013, INNER.darkened(0.08 * (k % 2)), MB.WOOD, 4)

static func _pondok(b: MB, lvl: int) -> void:
	var post: Color = [BAMBOO.darkened(0.3), Color(0.45, 0.3, 0.18), Color(0.46, 0.24, 0.14)][lvl - 1]
	b.cyl(1.0, 1.04, 0.012, 1.0, 0, 1.04, EARTH.lerp(Color(0.5, 0.52, 0.3), 0.25), MB.EARTH, 14)
	# ---- the shelter: a steep roof of palm leaf on four forked posts, open all round
	var x0 := 0.16
	var x1 := 0.92 + 0.04 * lvl
	var z0 := 0.16
	var z1 := 0.76
	var ph := 0.66 + 0.04 * lvl
	for px: float in [x0, x1]:
		for pz: float in [z0, z1]:
			b.cyl(0.024, 0.03, ph, px, 0, pz, post, MB.WOOD, 6)
			b.torus(0.029, 0.006, px, ph - 0.05, pz, RATTAN, MB.ROPE, 7, 3)
			if lvl == 3:
				b.box(0.09, 0.035, 0.09, px, 0, pz, Models.STONEC, MB.STONE)
	for pz: float in [z0, z1]:
		Models._w_bar(b, Vector3(x0 - 0.08, ph, pz), Vector3(x1 + 0.08, ph, pz), 0.02, post, 5)
	var cx := (x0 + x1) * 0.5
	var cz := (z0 + z1) * 0.5
	Models._h_roof(b, x1 - x0 + 0.34, 0.36 + 0.03 * lvl, z1 - z0 + 0.36, cx, ph + 0.03, cz, Models._th(1) if lvl > 1 else Models._th(1).darkened(0.06), false, 0.06, {"mat": MB.THATCH, "fin": lvl == 3, "trim": BAMBOO, "gable": Color(0.55, 0.44, 0.26), "inset": 0.08})
	for k in 9:   # palm leaf hanging ragged along the eaves
		b.frond(0.2, 0.07, 0.5, x0 - 0.06 + (x1 - x0 + 0.12) * k / 8.0, ph + 0.05, z1 + 0.13, 0.12 * sin(k * 2.0), -0.7, Color(0.66, 0.55, 0.3).darkened(0.1 * (k % 2)), Color(0.76, 0.66, 0.4))
	# ---- under it: a floor of split bamboo, mats rolled up, coils of cord, bark cloth folded
	b.box(x1 - x0 - 0.06, 0.05, 0.42, cx, 0, z0 + 0.25, BAMBOO.darkened(0.08), MB.WOOD)
	for k in 2 + lvl:
		mat_roll(b, Vector3(x0 + 0.24, 0.05 + 0.075 * (k / 3), z0 + 0.1 + 0.095 * (k % 3) + 0.045 * (k / 3)), Vector3(0.34, 0, 0), 0.042, [Color(0.82, 0.7, 0.44), Color(0.74, 0.56, 0.32), Color(0.86, 0.76, 0.52)][k % 3])
	for k in 1 + lvl:
		coil(b, x1 - 0.13 - 0.17 * (k % 2), 0.05 + 0.066 * (k / 2), z0 + 0.36 - 0.02 * (k / 2), 0.07, 3)
	for k in 3:
		b.box(0.2 - 0.01 * k, 0.018, 0.14, x1 - 0.14, 0.05 + 0.019 * k, z0 + 0.13, BASTC.darkened(0.08 * (k % 2)), MB.COTTON)
	coil(b, x0 + 0.02, ph - 0.24, z1 + 0.02, 0.0, 0)
	for k in 1 + lvl:   # cord hung from the beam
		b.torus(0.06, 0.012, x0 + 0.2 + 0.2 * k, ph - 0.07, z1 + 0.01, FIBRE2.lightened(0.1 * (k % 2)), MB.ROPE, 10, 4, Vector3(PI * 0.5, 0, 0))
	# ---- the length of terap that is peeled, more of it stacked at the left, and bark in long curls on the ground
	b.at(TERAP.x, 0, TERAP.z)
	terap_log(b)
	b.reset()
	for k in 2 + lvl:
		var y := 0.045 + 0.08 * (k / 3)
		Models._w_log(b, Vector3(0.09 + 0.09 * (k % 3) + 0.045 * (k / 3), y, 0.9), Vector3(0.09 + 0.09 * (k % 3) + 0.045 * (k / 3), y, 1.0 + 0.5 - 0.42 * 0.5), 0.043, BARK.lightened(0.05 * (k % 2)), Color(0.93, 0.83, 0.62), true)
	for k in 4:
		b.tube(PackedVector3Array([Vector3(0.84 + 0.13 * k, 0.01, 1.32), Vector3(0.88 + 0.13 * k, 0.034, 1.37 + 0.02 * k), Vector3(0.95 + 0.12 * k, 0.012, 1.4), Vector3(0.93 + 0.13 * k, 0.03, 1.45)]), 0.013, INNER.darkened(0.07 * k), MB.WOOD, 4)
	# ---- the beating log; a finished sheet of bark cloth spread beside it
	b.at(BEATLOG.x, 0, BEATLOG.z)
	beat_log(b)
	b.reset()
	for k in lvl:
		b.box(0.2, 0.006, 0.26, 0.14, 0.006 + 0.007 * k, 1.78 - 0.02 * k, BASTC.lightened(0.06 * k), MB.COTTON, Vector3(0, 0.12 * k - 0.1, 0))
		for q in 4:
			b.box(0.2, 0.002, 0.004, 0.14, 0.0135 + 0.007 * k, 1.7 + 0.055 * q - 0.02 * k, BASTC.darkened(0.16), MB.COTTON, Vector3(0, 0.12 * k - 0.1, 0))
	# ---- the comber's block, a stool, the rail of strands, leaves waiting
	b.at(COMB.x, 0, COMB.z)
	comb_block(b)
	b.at(COMB.x, 0, COMB.z - COMB_Z)
	stool(b)
	b.at(COMB.x + 0.25, 0, COMB.z - 0.12, -0.5)
	strand_rail(b, 1 + lvl, 0.3, 0.2 + 0.03 * lvl)
	b.reset()
	for k in 6:   # long green leaves in a heap
		b.box(0.3, 0.008, 0.032, COMB.x - 0.3, 0.008 + 0.009 * k, COMB.z + 0.1 - 0.012 * (k % 3), LEAFC.lightened(0.1 * (k % 3)), MB.COL, Vector3(0, 0.25 * (k % 3) - 0.9, 0.05))
	b.at(TROUGH.x, 0, TROUGH.z)
	trough(b)
	b.reset()
	# ---- the forest's edge: a young terap with its great leaves, wild ramie and ferns
	_terap_tree(b, 1.84, 0.16, 1.0 + 0.08 * lvl)
	for k in 5:
		_ramie(b, [1.02, 1.12, 1.86, 1.93, 1.2][k], [0.1, 0.2, 0.86, 1.0, 0.08][k], 0.3 + 0.05 * (k % 3), k)
	for k in 5:
		Models._w_blades(b, [0.05, 1.94, 1.05, 1.9, 0.3][k], 0, [1.6, 1.55, 1.95, 1.95, 1.95][k], 4, 0.12, k + 500)
	Models._w_lantern(b, x1 - 0.06, ph - 0.03, z1 + 0.02, 0.036 + 0.005 * lvl, Color(1.0, 0.68, 0.3))
	if lvl >= 2:   # a second rail, high, with whole hanks drying in the wind
		b.at(1.05, 0, 0.84, 0.1)
		strand_rail(b, 3 + lvl, 0.46, 0.4)
		b.reset()

static func stool(b: MB) -> void:
	b.cyl(0.075, 0.07, 0.025, 0, 0.105, 0, WL, MB.WOOD, 9)
	for k in 3:
		var a := TAU * k / 3.0 + 0.4
		Models._w_bar(b, Vector3(cos(a) * 0.066, 0, sin(a) * 0.066), Vector3(cos(a) * 0.045, 0.108, sin(a) * 0.045), 0.011, WM, 5)

## A young terap: a straight grey trunk, great lobed leaves in tufts.
static func _terap_tree(b: MB, x: float, z: float, h: float) -> void:
	b.tube(PackedVector3Array([Vector3(x, 0, z), Vector3(x - 0.02, h * 0.5, z + 0.01), Vector3(x + 0.01, h, z)]), 0.042, BARK.lightened(0.16), MB.WOOD, 7, 0.022)
	b.sway = 0.25
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for t in 3:
		var c := Vector3(x + [0.0, -0.13, 0.09][t], h + [0.12, -0.04, -0.1][t], z + [0.0, 0.08, 0.12][t])
		Props._mass(b, c, Vector3(0.2, 0.15, 0.2), 16, 0.17, [Color(0.2, 0.42, 0.14), Color(0.3, 0.55, 0.18), Color(0.42, 0.66, 0.24)], c.y - 0.15, c.y + 0.16, rng, 7)
	b.sway = 0.0

## Wild ramie: upright stems with broad leaves, pale underneath.
static func _ramie(b: MB, x: float, z: float, h: float, k: int) -> void:
	b.sway = 0.3
	for j in 3:
		var a := j * 2.1 + k
		var top := Vector3(x + cos(a) * 0.05, h * (1.0 - 0.12 * j), z + sin(a) * 0.05)
		b.tube(PackedVector3Array([Vector3(x, 0, z), top]), 0.006, Color(0.45, 0.55, 0.25), MB.COL, 4)
		for q in 4:
			var u := 0.45 + 0.18 * q
			b.frond(0.11, 0.075, 0.45, x + (top.x - x) * u, top.y * u, z + (top.z - z) * u, a + q * 1.9, 0.35, Color(0.33, 0.56, 0.22), Color(0.6, 0.76, 0.4), true)
	b.sway = 0.0

# ---------- the Weaving House ----------

static func _tenun(b: MB, lvl: int) -> void:
	var post: Color = [WD, Color(0.44, 0.27, 0.16), Color(0.48, 0.2, 0.13)][lvl - 1]
	var wall: Color = [Color(0.76, 0.62, 0.4), Color(0.72, 0.5, 0.3), Color(0.66, 0.4, 0.24)][lvl - 1]
	var trim: Color = [BAMBOO, Color(0.9, 0.78, 0.52), Color(0.94, 0.72, 0.32)][lvl - 1]
	b.cyl(1.0, 1.04, 0.012, 1.0, 0, 1.04, EARTH, MB.EARTH, 14)
	# ---- the house at the back, on posts, and the wide verandah before it
	var dx := DECK.position.x
	var dw := DECK.size.x
	var dz := DECK.position.y
	var dd := DECK.size.y
	var hx := dx + dw * 0.5
	# A through-breeze from the back to the loom. The fibre and rolled mats sit low on the floor,
	# clear of the spinning wheel seen from the other side of the house.
	var h := 0.63 + 0.03 * lvl
	var ry := ModelsTown._hall(b, dx + 0.03, 0.2, dx + dw - 0.03, 0.83, FLOOR, h, post, trim, 0.65)
	Models._h_blinds(b, hx, FLOOR, 0.23, dw - 0.12, h, 2, post, wall)
	for s: float in [-1.0, 1.0]:
		Models._h_blinds(b, hx + s * (dw * 0.5 - 0.06), FLOOR, 0.515, 0.57, h, 1, post, wall, true)
	Models._h_roof(b, dw + 0.34, 0.42 + 0.03 * lvl, 1.12, hx, ry, 0.52, Models._th(1), false, 0.09, {"fin": lvl >= 2, "trim": trim})
	basket(b, dx + 0.24, FLOOR, 0.43, 0.12, FIBRE2)
	mat(b, hx, FLOOR, 0.56, 0.44, 0.34, RATTAN)
	for k in lvl + 1:
		mat_roll(b, Vector3(dx + dw - 0.19 - 0.096 * k, FLOOR, 0.5), Vector3(0, 0, 0.33 + 0.05 * (k % 2)), 0.046, [PLAIN, RATTAN, INDIGO, SAPPAN][k])
	# the deck: planks on a frame, posts under its edge
	Models._w_planks(b, dx, dx + dw, dz, dz + dd, FLOOR - 0.035, 12, true, WL.darkened(0.04), 0.035, 0.0)
	b.box(dw + 0.02, 0.05, 0.035, hx, FLOOR - 0.08, dz + dd - 0.02, post, MB.WOOD)
	b.box(0.035, 0.05, dd, dx + dw - 0.02, FLOOR - 0.08, dz + dd * 0.5, post, MB.WOOD)
	for k in 4:
		var px := dx + 0.05 + (dw - 0.1) * k / 3.0
		b.cyl(0.026, 0.03, FLOOR - 0.03, px, 0, dz + dd - 0.05, post, MB.WOOD, 6)
		b.box(0.09, 0.04, 0.09, px, 0, dz + dd - 0.05, Models.STONEC, MB.STONE)
	b.cyl(0.026, 0.03, FLOOR - 0.03, dx + dw - 0.05, 0, dz + 0.4, post, MB.WOOD, 6)
	# ---- the eave over the back of the verandah, so that the front of it, where the work is done, lies open to the light
	var eh := FLOOR + 0.72
	Models._h_lean(b, hx, 0.78, dw + 0.16, 0.36, eh + 0.12, 0.14, Models._th(1), trim, MB.THATCH)
	for k in 4:
		var px := dx + 0.04 + (dw - 0.08) * k / 3.0
		b.cyl(0.018, 0.02, eh - FLOOR - 0.03, px, FLOOR, 1.1, post, MB.WOOD, 6)
		if lvl == 3:
			Models._h_card(b, 0.05, 0.14, px, eh - 0.2, 1.121, trim, MB.CARVE, 1.6)
	# ---- the post the loom is tied to: it goes through the floor and stands free, with a crosspiece
	b.cyl(0.026, 0.03, FLOOR + 0.56, LOOM_POST.x, 0, LOOM_POST.z, post, MB.WOOD, 7)
	b.sph(0.034, LOOM_POST.x, FLOOR + 0.57, LOOM_POST.z, trim if lvl > 1 else post.lightened(0.1), MB.WOOD, Vector3(1, 0.8, 1), 7, 4)
	for k in 3:   # the turns of cord round it
		b.torus(0.033, 0.0055, LOOM_POST.x, FLOOR + 0.285 + 0.011 * k, LOOM_POST.z, RATTAN, MB.ROPE, 8, 3)
	# ---- mats where they sit
	mat(b, AT_WEAVE.x + 0.06, FLOOR, AT_WEAVE.z, 0.44, 0.34, Color(0.78, 0.6, 0.36))
	mat(b, AT_SPIN.x + 0.02, FLOOR, AT_SPIN.z + 0.1, 0.42, 0.46, Color(0.86, 0.74, 0.46))
	mat(b, AT_TWIST.x, FLOOR, AT_TWIST.z + 0.02, 0.3, 0.3, Color(0.7, 0.5, 0.32))
	if lvl >= 2:   # (a third pair of hands twists yarn as well)
		mat(b, 0.8, FLOOR, 1.08, 0.28, 0.28, Color(0.7, 0.5, 0.32))
	# ---- the spinning wheel's stand (the wheel itself: ClothScene)
	b.base = spin_frame()
	wheel_stand(b)
	b.reset()
	# ---- the loom, tied to the post; two short sticks bear its near end when nobody sits at it
	b.base = weave_frame()
	loom(b)
	for s: float in [-1.0, 1.0]:
		b.cyl(0.008, 0.01, BREAST.y - 0.008, s * 0.128, 0, BREAST.z, BAMBOO.darkened(0.15), MB.WOOD, 5)
	b.reset()
	# ---- the rail of skeins under the eaves: yarn of the kampung's own fibre
	Models._w_bar(b, RAIL + Vector3(-RAIL_LEN * 0.5, 0, 0.1), RAIL + Vector3(RAIL_LEN * 0.5, 0, 0.1), 0.011, BAMBOO, 6, -1.0, MB.BAMBOO)
	for k in 3 + lvl:
		skein(b, RAIL + Vector3(-RAIL_LEN * 0.5 + 0.06 + 0.075 * k, 0, 0.1), 0.19, [FIBRE, FIBRE2, FIBRE.lightened(0.2)][k % 3])
	# ---- baskets of fibre and balls of yarn at the wall
	basket(b, dx + 0.14, FLOOR, dz + 0.09, 0.075, FIBRE)
	if lvl >= 2:
		basket(b, dx + dw - 0.12, FLOOR, dz + 0.07, 0.07, Color(0.93, 0.88, 0.78))
	for k in 3:
		b.sph(0.026, 0.62 + 0.05 * k, FLOOR + 0.026, dz + 0.42 + 0.02 * (k % 2), [FIBRE, FIBRE2, FIBRE][k], MB.ROPE, Vector3.ONE, 7, 5)
	# ---- a finished length hung over the rail at the left: plain, striped
	Models._w_bar(b, Vector3(dx + 0.03, FLOOR + 0.42, 1.12), Vector3(dx + 0.03, FLOOR + 0.42, 1.74), 0.012, post, 5)
	Models._w_bar(b, Vector3(dx + 0.03, FLOOR, 1.74), Vector3(dx + 0.03, FLOOR + 0.45, 1.74), 0.014, post, 5)
	b.base = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(dx + 0.03, FLOOR + 0.43, 1.3))
	_length(b, 0.24, 0.34, 0)
	if lvl >= 2:
		b.base = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(dx + 0.03, FLOOR + 0.43, 1.58))
		_length(b, 0.24, 0.3, 1)
	b.reset()
	# ---- the ladder at the right, and a low bench where the finished cloth is laid
	for k in 2:
		b.box(0.13, 0.03, 0.3, dx + dw + 0.07 + 0.11 * (1 - k), 0.08 + 0.1 * k, 1.12, WL, MB.WOOD)
		for s: float in [-1.0, 1.0]:
			b.box(0.12, 0.08 + 0.1 * k, 0.03, dx + dw + 0.07 + 0.11 * (1 - k), 0, 1.12 + s * 0.12, post, MB.WOOD)
	bench(b, HOUSE_PILE.x, HOUSE_PILE.z, 0.4, 0.36, HOUSE_PILE.y)
	# ---- the kapok beside the house: branches in level tiers, pods, floss
	_kapok(b, 1.74, 0.4, 1.5 + 0.06 * lvl)
	for k in 4:
		Models._w_blades(b, [1.95, 1.9, 0.12, 1.56][k], 0, [0.9, 1.92, 1.93, 1.95][k], 4, 0.12, k + 600)
	Models._w_lantern(b, dx + dw - 0.08, eh - 0.02, 1.13, 0.038 + 0.006 * lvl, Color(1.0, 0.7, 0.34))
	if lvl >= 2:
		Models._w_lantern(b, dx + 0.12, eh - 0.02, 1.13, 0.04, Color(1.0, 0.7, 0.34))
	if lvl == 3:   # flower pots along the edge
		for k in 3:
			Props.plant_pot(b, dx + 0.16 + 0.3 * k, 0, dz + dd + 0.1)

## The frame of whoever spins on the verandah, a little turned toward the front right.
static func spin_frame() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(SPIN_FACE)), AT_SPIN)
const SPIN_FACE := 20.0

static func weave_frame() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI * 0.5), AT_WEAVE)

static func mat(b: MB, x: float, y: float, z: float, w: float, d: float, c: Color) -> void:
	b.box(w, 0.006, d, x, y, z, c, MB.PANDAN)
	for s: float in [-1.0, 1.0]:
		b.box(w, 0.0075, 0.014, x, y, z + s * (d * 0.5 - 0.012), Color(0.62, 0.2, 0.16), MB.PANDAN)

static func basket(b: MB, x: float, y: float, z: float, r: float, fill: Color) -> void:
	b.lathe(PackedVector2Array([Vector2(r * 0.72, 0), Vector2(r * 1.02, r * 0.7), Vector2(r, r * 1.15)]), x, y, z, RATTAN.darkened(0.1), MB.WEAVE, 9)
	b.torus(r, 0.008, x, y + r * 1.15, z, RATTAN, MB.ROPE, 10, 3)
	for k in 5:
		b.sph(r * 0.5, x + cos(k * 1.26) * r * 0.45, y + r * 1.12, z + sin(k * 1.26) * r * 0.45, fill.darkened(0.06 * (k % 2)), MB.HAIR, Vector3(1, 0.75, 1), 7, 4)

static func bench(b: MB, x: float, z: float, w: float, d: float, h: float) -> void:
	b.box(w, 0.022, d, x, h - 0.022, z, WL, MB.WOOD)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			b.box(0.035, h - 0.02, 0.035, x + sx * (w * 0.5 - 0.03), 0, z + sz * (d * 0.5 - 0.03), WM, MB.WOOD)

## A length of new cloth over a rail at the origin (along x).
static func _length(b: MB, w: float, h: float, k: int) -> void:
	b.sway = 0.2
	var rows: Array = []
	for r in 8:
		var y: float = [-h * 0.6, -h * 0.3, 0.004, 0.014, 0.0, -h * 0.35, -h * 0.7, -h][r]
		var z: float = [-0.02, -0.018, -0.014, 0.0, 0.014, 0.018, 0.02, 0.022][r]
		var row := PackedVector3Array()
		for j in 9:
			var u := j / 8.0
			row.append(Vector3((u - 0.5) * w, y, z + 0.006 * sin(u * 12.0 + k) * clampf(-y / h * 1.5, 0.0, 1.0)))
		rows.append(row)
	sheet(b, rows, func(u: float, _v: float) -> Color: return (Color(0.72, 0.2, 0.17) if k == 0 else Color(0.24, 0.38, 0.66)) if int(u * 8.0) in [1, 6] else PLAIN, MB.COTTON, h)
	b.sway = 0.0

## A kapok: a straight green-grey trunk, branches in level whorls, few leaves, brown pods, some of them open and white.
static func _kapok(b: MB, x: float, z: float, h: float) -> void:
	b.tube(PackedVector3Array([Vector3(x, 0, z), Vector3(x, h * 0.3, z), Vector3(x + 0.01, h, z)]), 0.05, Color(0.56, 0.58, 0.42), MB.WOOD, 8, 0.018)
	for k in 4:   # small buttresses at the foot
		var a := k * PI * 0.5 + 0.4
		b.tube(PackedVector3Array([Vector3(x + cos(a) * 0.1, 0.0, z + sin(a) * 0.1), Vector3(x + cos(a) * 0.035, 0.14, z + sin(a) * 0.035)]), 0.02, Color(0.52, 0.54, 0.4), MB.WOOD, 5, 0.008)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	for t in 4:
		var y := h * (0.52 + 0.15 * t)
		var ln := 0.34 - 0.055 * t
		for k in 4:
			var a := k * PI * 0.5 + t * 0.75 + 0.3
			var tip := Vector3(x + cos(a) * ln, y + 0.045, z + sin(a) * ln)
			b.tube(PackedVector3Array([Vector3(x, y, z), tip]), 0.013, Color(0.52, 0.52, 0.38), MB.WOOD, 4, 0.006)
			b.sway = 0.2
			Props._mass(b, tip + Vector3(0, 0.025, 0), Vector3(0.095, 0.04, 0.095), 7, 0.085, [Color(0.3, 0.52, 0.2), Color(0.42, 0.64, 0.26), Color(0.52, 0.72, 0.32)], tip.y - 0.04, tip.y + 0.06, rng, 5)
			b.sway = 0.0
			var pod := Vector3(x + cos(a) * ln * 0.72, y - 0.035, z + sin(a) * ln * 0.72)
			if (k + t) % 3 == 0:   # burst open: a tuft of white floss
				b.sph(0.03, pod.x, pod.y, pod.z, Color(1.0, 0.99, 0.95), MB.COTTON, Vector3(1, 1.25, 1), 7, 5, 0.25, k)
			else:
				b.sph(0.018, pod.x, pod.y, pod.z, Color(0.5, 0.36, 0.2), MB.WOOD, Vector3(1, 2.0, 1), 6, 4)

# ---------- the Dye Yard ----------

## A big jar standing at the origin, open, dye up to a hand's breadth below the rim: burnt
## clay, the indigo's a glazed one off the ship.
static func dye_jar(b: MB, dye: Color, clay := CLAY, s := 1.0, mat_ := MB.CLAY) -> void:
	b.lathe(PackedVector2Array([Vector2(0.07, 0), Vector2(0.1, 0.03), Vector2(0.138, 0.1), Vector2(0.14, 0.16), Vector2(0.118, 0.215), Vector2(0.112, 0.235), Vector2(0.124, JAR_H), Vector2(0.112, JAR_H + 0.004), Vector2(JAR_R, JAR_H - 0.01), Vector2(JAR_R + 0.004, 0.2)]) if s == 1.0 else
		PackedVector2Array([Vector2(0.07, 0) * s, Vector2(0.138, 0.1) * s, Vector2(0.118, 0.215) * s, Vector2(0.124, JAR_H) * s, Vector2(JAR_R, JAR_H - 0.01) * s, Vector2(JAR_R + 0.004, 0.2) * s]), 0, 0, 0, clay, mat_, 14, Vector3.ZERO, 0.35, false)
	b.torus(0.128 * s, 0.006, 0, 0.19 * s, 0, clay.lightened(0.2), mat_, 14, 3)
	Models._w_disc(b, Vector3(0, 0.222 * s, 0), Vector3.UP, JAR_R * s, dye, MB.GLAZE, 14)
	# where it has run over the rim
	for k in 3:
		var a := 0.6 + k * 0.7
		b.box(0.022, 0.07 + 0.03 * (k % 2), 0.006, cos(a) * 0.134 * s, 0.13 * s, sin(a) * 0.134 * s, dye.darkened(0.15), MB.GLAZE, Vector3(0, PI * 0.5 - a, 0))

static func _celup(b: MB, lvl: int) -> void:
	var post: Color = [WD, Color(0.44, 0.27, 0.16), Color(0.46, 0.22, 0.14)][lvl - 1]
	b.cyl(1.0, 1.04, 0.012, 1.0, 0, 1.04, EARTH, MB.EARTH, 14)
	for k in 7:   # the ground is stained where the cloths have dripped
		b.cyl(0.07 + 0.02 * (k % 3), 0.075 + 0.02 * (k % 3), 0.003, [0.5, 0.62, 0.3, 1.1, 1.4, 1.7, 0.8][k], 0.0115, [1.72, 1.5, 1.72, 1.86, 1.84, 1.84, 1.1][k],
			EARTH.lerp([INDIGO, INDIGO, GREEN, SAPPAN, INDIGO, BROWN, BROWN][k], 0.42), MB.EARTH, 9)
	# ---- the lean-to: high in front, low behind, so that one sees in under it
	var x0 := 0.12
	var x1 := 1.9
	var fz := 0.62
	var bz := 0.16
	var fh := 0.86 + 0.03 * lvl
	var bh := 0.74 + 0.02 * lvl
	for k in 3:
		var px := x0 + 0.04 + (x1 - x0 - 0.08) * k / 2.0
		b.cyl(0.024, 0.03, bh, px, 0, bz, post, MB.WOOD, 6)
		if k != 1:
			b.cyl(0.026, 0.032, fh, px, 0, fz, post, MB.WOOD, 6)
			b.torus(0.031, 0.006, px, fh - 0.05, fz, RATTAN, MB.ROPE, 7, 3)
			if lvl >= 2:
				b.box(0.1, 0.035, 0.1, px, 0, fz, Models.STONEC, MB.STONE)
	Models._w_bar(b, Vector3(x0 - 0.04, fh, fz), Vector3(x1 + 0.04, fh, fz), 0.022, post, 6, -1.0, MB.WOOD, true)
	Models._w_bar(b, Vector3(x0 - 0.04, bh, bz), Vector3(x1 + 0.04, bh, bz), 0.02, post, 6, -1.0, MB.WOOD, true)
	_shed_roof(b, x0 - 0.08, x1 + 0.08, bz - 0.12, fz + 0.12, bh - 0.02, fh + 0.05, Models._th(1), BAMBOO if lvl == 1 else Color(0.9, 0.76, 0.48))
	# a low wall of woven bamboo along the back
	Models._h_card(b, x1 - x0, 0.4, (x0 + x1) * 0.5, 0.0, bz + 0.025, BAMBOO.darkened(0.12), MB.WEAVE)
	if lvl == 3:   # a kerb and a floor of laid stone under the jars
		b.box(1.2, 0.012, 0.36, 0.74, 0.012, 0.86, Color(0.66, 0.63, 0.57), MB.STONE)
	# ---- the row of jars: red, brown and dark
	var dyes: Array[Color] = [SAPPAN.darkened(0.1), BROWN, Color(0.66, 0.2, 0.12)]
	for k in JARS.size():
		b.at(JARS[k].x, 0.0, JARS[k].z)
		dye_jar(b, dyes[k], [CLAY, CLAY.darkened(0.2), CLAY.lightened(0.1)][k])
		b.reset()
	for k in lvl:   # small jars at the back, stoppered: dye that has still to steep
		Props.tempayan(b, 0.5 + 0.4 * k, 0, 0.3, CLAY.darkened(0.1 * k))
	# ---- the indigo jar in the yard, the basket its cloths go into
	b.at(VAT.x, 0, VAT.z)
	dye_jar(b, Color(0.3, 0.42, 0.2), Color(0.3, 0.27, 0.27), 1.0, MB.GLAZE)
	for k in 5:   # the coppery froth
		b.sph(0.018, 0.05 * cos(k * 1.4), 0.224, 0.05 * sin(k * 1.4), Color(0.36, 0.34, 0.62), MB.GLAZE, Vector3(1, 0.4, 1), 6, 3)
	b.at(VAT.x + 0.3, 0, VAT.z - 0.12)
	basket_of_cloth(b)
	b.reset()
	# ---- sappanwood: a heap of red chips on a mat, the billets they are cut from, a hatchet; the mortar; the shell lime
	sappan_heap(b, 0.24, 1.86)
	_mortar(b, 0.62, 1.86)
	b.at(0.86, 0, 1.9)
	_bowl(b, 0.055, Color(0.5, 0.34, 0.22))
	b.cyl(0.0, 0.05, 0.05, 0, 0.035, 0, LIME, MB.LIMEWASH, 9)
	b.reset()
	for k in 5:   # the shells it is burnt from
		b.sph(0.016, 0.8 + 0.035 * k, 0.008, 1.98 - 0.01 * (k % 2), Color(0.93, 0.86, 0.78).darkened(0.05 * (k % 2)), MB.SCALE, Vector3(1.3, 0.6, 1), 6, 3)
	# indigo leaves in a basket, mangosteen rinds and mangrove bark in another
	basket(b, 0.1, 0, 1.24, 0.075, Color(0.26, 0.44, 0.3))
	basket(b, 0.1, 0, 1.06, 0.065, Color(0.36, 0.14, 0.2))
	for k in 4:
		b.box(0.16, 0.012, 0.035, 0.74, 0.007 + 0.012 * k, 1.1 + 0.01 * k, Color(0.5, 0.26, 0.18).darkened(0.08 * (k % 2)), MB.WOOD, Vector3(0, 0.3 * k - 0.4, 0))
	# ---- the lines (their cloths: ClothScene)
	for l: Vector3 in LINES:
		drying_line(b, l, lvl)
	bench(b, YARD_PILE.x, YARD_PILE.z, 0.42, 0.34, YARD_PILE.y)
	Models._w_lantern(b, x1 - 0.1, fh - 0.02, fz + 0.02, 0.038 + 0.006 * lvl, Color(1.0, 0.7, 0.34))
	if lvl >= 2:
		Models._w_lantern(b, x0 + 0.12, fh - 0.02, fz + 0.02, 0.04, Color(1.0, 0.7, 0.34))
		# a third, higher line under the eave, whose cloths stay
		Models._w_bar(b, Vector3(1.32, fh - 0.24, fz - 0.02), Vector3(1.86, fh - 0.24, fz - 0.02), 0.004, RATTAN, 4, -1.0, MB.ROPE)
		for k in 2 if lvl == 2 else 3:
			b.at(1.42 + 0.17 * k, fh - 0.24, fz - 0.02)
			hung(b, [2, 5, 0][k], 0.15, 0.2)
			b.reset()
	for k in 4:
		Models._w_blades(b, [0.05, 1.95, 0.08, 1.93][k], 0, [1.5, 1.5, 1.95, 1.95][k], 4, 0.12, k + 700)

## A single slope of thatch from a low back edge to a high front one, thick, with a pole along each edge.
static func _shed_roof(b: MB, x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, c: Color, trim: Color) -> void:
	var th := 0.05
	var a := atan2(y1 - y0, z1 - z0)
	var ln := Vector2(z1 - z0, y1 - y0).length()
	b.base = Transform3D(Basis(Vector3.RIGHT, -a), Vector3((x0 + x1) * 0.5, y0, z0))
	var from := b.mark()
	b.box(x1 - x0, th, ln, 0, 0, ln * 0.5, c, MB.THATCH, Vector3.ZERO, 0.1)
	for k in 5:   # courses of leaf, one over the other
		b.box(x1 - x0 + 0.01, 0.014, ln * 0.2, 0, th - 0.004 + 0.003 * (k % 2), ln * (0.1 + 0.2 * k), c.darkened(0.06 + 0.07 * (k % 2)), MB.THATCH, Vector3(0.05, 0, 0), 0.1)
	b.pattern(from, 1.0, true)   # (the straw lies down the slope)
	b.reset()
	Models._w_bar(b, Vector3(x0, y1 + 0.03, z1), Vector3(x1, y1 + 0.03, z1), 0.02, trim, 6, -1.0, MB.WOOD, true)
	for s: float in [x0 + 0.02, x1 - 0.02]:
		Models._w_bar(b, Vector3(s, y0 + 0.055, z0), Vector3(s, y1 + 0.055, z1), 0.014, trim, 5)

static func drying_line(b: MB, l: Vector3, lvl: int) -> void:
	var c: Color = [Color(0.48, 0.36, 0.24), WM, Color(0.5, 0.24, 0.16)][lvl - 1]
	for s: float in [-0.04, LINE_LEN + 0.02]:
		b.cyl(0.014, 0.018, l.y + 0.05, l.x + s, 0, l.z, c, MB.WOOD, 6)
		for q: float in [-1.0, 1.0]:   # a fork at the top
			Models._w_bar(b, Vector3(l.x + s, l.y - 0.01, l.z), Vector3(l.x + s, l.y + 0.07, l.z + q * 0.03), 0.009, c, 4)
	Models._w_bar(b, l + Vector3(-0.05, 0, 0), l + Vector3(LINE_LEN + 0.03, 0, 0), 0.006, RATTAN, 4, -1.0, MB.ROPE)

## Where cloth k of a line hangs.
static func on_line(line: int, k: int) -> Vector3:
	return LINES[line] + Vector3((k + 0.5) * LINE_LEN / CLOTHS - 0.01, 0, 0)

static func basket_of_cloth(b: MB) -> void:
	b.lathe(PackedVector2Array([Vector2(0.075, 0), Vector2(0.1, 0.06), Vector2(0.098, 0.09)]), 0, 0, 0, RATTAN.darkened(0.1), MB.WEAVE, 10)
	b.torus(0.098, 0.008, 0, 0.09, 0, RATTAN, MB.ROPE, 10, 3)
	for k in 4:
		b.sph(0.05, cos(k * 1.6) * 0.04, 0.088, sin(k * 1.6) * 0.04, [INDIGO, INDIGO2, Color(0.2, 0.36, 0.68), INDIGO][k], MB.COTTON, Vector3(1.1, 0.6, 1), 7, 4, 0.2, k)

static func sappan_heap(b: MB, x: float, z: float) -> void:
	mat(b, x, 0.012, z, 0.34, 0.24, Color(0.8, 0.68, 0.44))
	b.cyl(0.02, 0.12, 0.075, x - 0.03, 0.018, z, Color(0.72, 0.14, 0.1), MB.WOOD, 10)
	for k in 22:
		var a := k * 2.4
		var q := 0.015 + 0.115 * float(k % 7) / 6.0
		b.box(0.034, 0.008, 0.018, x - 0.03 + cos(a) * q, 0.024 + 0.066 * (1.0 - q / 0.13), z + sin(a) * q * 0.85, Color(0.86, 0.2, 0.12).lightened(0.12 * (k % 3)).darkened(0.12 * ((k / 3) % 2)), MB.WOOD, Vector3(0.4 * sin(k), a, 0.3 * cos(k)))
	for k in 3:
		Models._w_log(b, Vector3(x + 0.06 + 0.012 * k, 0.03 + 0.036 * (k / 2), z - 0.1 + 0.045 * (k % 2)), Vector3(x + 0.2, 0.03 + 0.036 * (k / 2), z - 0.08 + 0.045 * (k % 2)), 0.019, Color(0.45, 0.3, 0.22), Color(0.86, 0.26, 0.14), true)

static func _mortar(b: MB, x: float, z: float) -> void:
	b.lathe(PackedVector2Array([Vector2(0.06, 0), Vector2(0.045, 0.03), Vector2(0.075, 0.1), Vector2(0.072, 0.115), Vector2(0.055, 0.105)]), x, 0, z, Color(0.52, 0.5, 0.48), MB.STONE, 10, Vector3.ZERO, 0.25, false)
	Models._w_disc(b, Vector3(x, 0.1, z), Vector3.UP, 0.055, SAPPAN, MB.WOOD, 9)
	Models._w_bar(b, Vector3(x - 0.01, 0.09, z), Vector3(x + 0.055, 0.21, z - 0.03), 0.014, WM, 6, 0.018, MB.WOOD, true)

static func _bowl(b: MB, r: float, c: Color) -> void:
	b.lathe(PackedVector2Array([Vector2(r * 0.5, 0), Vector2(r * 0.95, r * 0.55), Vector2(r, r * 0.75), Vector2(r * 0.86, r * 0.66)]), 0, 0, 0, c, MB.WOOD, 10, Vector3.ZERO, 0.25, false)
