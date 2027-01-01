class_name MB
extends RefCounted
## Mesh builder: bakes simple primitives (with transform, vertex colour and a material id) into one mesh.
## Everything in the game world is assembled from these, so the whole village shares two materials.

const COL := 0.0
const THATCH := 1.0
const WOOD := 2.0
const WEAVE := 3.0
const STONE := 4.0
const TILE := 5.0
const GLOW := 6.0
const FIRE := 7.0        # embers, hot iron, the mouth of a stove (an open flame: flame(), below)
const GOLD := 8.0
const CLOTH := 9.0
const PADDY := 10.0
const PLASTER := 11.0   # lime-washed wall, grimy near the ground
const BRICK := 12.0     # laterite brick courses
const SHINGLE := 13.0   # staggered timber roof shingles
const CARVE := 14.0     # pierced floral wood carving (kerawang)
const SONGKET := 15.0   # rich cloth with gold-thread motifs
const PANDAN := 16.0    # fine two-tone woven mat
const GLAZE := 17.0     # glossy glazed ceramic
# (18 was a flame made of cones. Now a flame is a living one: flame(), below)
const SKIN := 19.0      # soft reflected light on faces, no painted grain
const CRAG := 20.0     # weathered bedrock and boulders
# The fine surfaces: what each is for, and how large its pattern is, stands in docs/SURFACES.md (21 and 22 are left free)
const COTTON := 23.0    # plain handwoven cloth: warp, weft and slubs (cotton, bark cloth)
const STRIPE := 24.0    # the same with stripes along v, in tones of its own colour (lurik)
const CHECK := 25.0     # the same with checks (kain pelikat)
const SILK := 26.0      # plain silk: a close twill with a lustre
const HAIR := 27.0      # combed hair, strands along v
const FUR := 28.0       # short hair of animals, lying along v
const FEATHER := 29.0   # lapped feathers, tips toward lower v
const SCALE := 30.0     # lapped scales (fish, naga), tips toward lower v
const LEATHER := 31.0   # tanned leather; pale colours are a scraped drum skin
const CLAY := 32.0      # unglazed earthenware with the rings of the wheel (GLAZE: glazed ware)
const BAMBOO := 33.0    # round: a culm with nodes along v; flat: split culms side by side along u. Cane too
const ROPE := 34.0      # twisted strands: rope, rattan and cane bindings
const SACK := 35.0      # coarse open weave: sacking, coir
const NET := 36.0       # knotted net, painted dark behind
const PEEL := 37.0      # waxy skin of fruit and vegetables
const IRON := 38.0      # forged iron with hammer marks (GOLD: burnished metal, bright blades)
const EARTH := 40.0     # trodden earth, garden soil, sand, heaps of grain (39 is left free)
const TURF := 41.0      # short grass, grazed or trodden, and moss
const DRESSED := 42.0   # stone worked with a chisel: gravestones, column bases, lions (STONE: cobbles)
const LIMEWASH := 43.0  # painted stucco, limewash, mouldings; no grime at its foot (PLASTER: whole walls down to the ground)
const BARK := 50.0      # bark of trees, ridges along v; on a sawn face (a disc) the year rings
const PALM := 51.0      # the stem of a palm, with a ring for every fallen leaf
const LEAFAGE := 52.0   # the crown of a tree behind its loose leaves
const HIDE := 53.0      # the bare, folded skin of an elephant: creases across v, a net of fine cracks between them
const POLISH := 54.0    # timber under oil and wax: the wood of palaces and houses of prayer
const LACQUER := 55.0   # many thin coats over wood, rubbed smooth: red pillars, shields, boxes, trays
const LEAF := 100.0     # this and above goes to the double-sided surface: keep it last

class Buf:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()

var solid := Buf.new()
var fire := Buf.new()     # FIRE, when split_fire: a surface of its own, so that one building's fires can go out
var split_fire := false
var bodies: MB = null     # the plain forms of the plants of a building, for the map of its ways, and where in the
var cuts := PackedInt32Array()   # indices each belongs (Bodies)
var _lamps := PackedInt32Array()   # start of each glowing primitive in the solid buffer
var leaf := Buf.new()
var crown := Buf.new()    # the cards of a tree's crown (Crowns): a surface of its own, with its own shader
var base := Transform3D.IDENTITY
var _flames: Array = []  # where it burns, see flame()
var _shines: Array = []  # ...and where that is a lamp whose light hangs in the night air: like _lamps
var _smokes: Array = []  # where it smokes: [place, kind, size, strength, ahead], see smoke()
var _stands: Array = []  # what stands on something in a building: [middle of its foot, half its width and depth, turn, height], see stands()
var lies := 0.0          # how large the ground is that it brings with it, in square tiles: see soil()
var _walls: Array = []   # large upright boxes of this mesh, see _join
var grain := 1.0   # how fine the kinds from COTTON on are drawn on a lathe, tube, torus or cyl (figures: 1.6, as Chars.Loft)
var sway := 0.0  # 0..1 wind sway baked into vertex alpha for following primitives

static var mat_solid: ShaderMaterial
static var mat_leaf: ShaderMaterial
static var mat_crown: ShaderMaterial
static var mat_fire: ShaderMaterial        # the fire surface of a building (the same shader as mat_solid)...
static var mat_cold: ShaderMaterial        # ...and what Fx puts over it when the fire is out
static var mat_solid_see: ShaderMaterial   # the same two for what may step aside (SeeThrough)
static var mat_leaf_see: ShaderMaterial
static var mat_crown_see: ShaderMaterial

## Is a roof to be seen from below, too, and a board from behind? Only for a view from down there (EyeWalk). (A phone on which another
## shader stands in for this one keeps that: Stumble.)
static func both_sides(yes: bool) -> void:
	if mat_solid == null or Stumble.all or not Stumble.plain.is_empty():
		return
	if _sides.is_empty():   # (both are kept: let go of, they would be made anew at every change)
		_sides = [mat_solid.shader, load("res://shaders/diorama_both.gdshader")]
	for m: ShaderMaterial in [mat_solid, mat_fire, mat_cold]:
		m.shader = _sides[1 if yes else 0]

static var _sides: Array[Shader] = []

static func init_materials() -> void:
	if mat_solid != null:
		return
	mat_solid = ShaderMaterial.new()
	mat_solid.shader = load("res://shaders/diorama.gdshader")
	mat_leaf = ShaderMaterial.new()
	mat_leaf.shader = load("res://shaders/diorama_leaf.gdshader")
	mat_fire = ShaderMaterial.new()
	mat_fire.shader = mat_solid.shader
	mat_cold = ShaderMaterial.new()
	mat_cold.shader = mat_solid.shader
	mat_cold.set_shader_parameter("fire_on", 0.0)
	mat_solid_see = ShaderMaterial.new()
	mat_solid_see.shader = load("res://shaders/diorama_see.gdshader")
	mat_leaf_see = ShaderMaterial.new()
	mat_leaf_see.shader = load("res://shaders/diorama_leaf_see.gdshader")
	mat_crown = ShaderMaterial.new()
	mat_crown.shader = load("res://shaders/crown.gdshader")
	mat_crown.set_shader_parameter("leaves", Crowns.sheet())
	mat_crown_see = ShaderMaterial.new()
	mat_crown_see.shader = load("res://shaders/crown_see.gdshader")
	mat_crown_see.set_shader_parameter("leaves", Crowns.sheet())

## A new material for a plant that may step aside, for a surface that wears `m` in the woods.
static func see_of(m: Material) -> ShaderMaterial:
	return (mat_crown_see if m == mat_crown else (mat_leaf_see if m == mat_leaf else mat_solid_see)).duplicate()

static func C(hex: String) -> Color:
	return Color.html(hex)

func at(x := 0.0, y := 0.0, z := 0.0, ry := 0.0, s := 1.0) -> MB:
	base = Transform3D(Basis(Vector3.UP, ry).scaled(Vector3(s, s, s)), Vector3(x, y, z))
	return self

func reset() -> MB:
	base = Transform3D.IDENTITY
	sway = 0.0
	return self

## UV2.y within one of this value and UV.xy are the rest offset from a hanging light's
## pivot (wind_sway.gdshaderinc). Flat face codes start much further down, at -4194304.
const LANTERN := -2.0

## Where the pattern of the next primitives begins, for pattern().
func mark() -> int:
	return solid.v.size()

## Changes the pattern on everything solid added since mark(): k times as fine (patterns are drawn at the size they have on
## a house: on something small in the hand 1.5 to 3 suits), turned = running the other way (u and v exchanged),
## back = pointing the other way along v (feathers, scales).
func pattern(from: int, k := 1.0, turned := false, back := false) -> MB:
	for i in range(from, solid.v.size()):
		var q := solid.uv[i] * k
		var e := solid.uv2[i].y
		if absf(e - LANTERN) < 1.0:   # a lantern: these are offsets from the knot, not a pattern
			continue
		if e < 0.0 and (k != 1.0 or turned or back):   # the size of the face travels with it, or its rims would land inside it
			var n := int(-e)
			var kind := n / 4194304
			var a := (n / 2048) % 2048
			var b := n % 2048
			if back and not (a == EDGE_NONE and b == EDGE_NONE):
				kind = 0   # (a face numbered backwards has no rims)
			var r := sqrt(k)
			a = a if a == EDGE_NONE else mini(int(a * r + 0.5), EDGE_NONE)
			b = b if b == EDGE_NONE else mini(int(b * r + 0.5), EDGE_NONE)
			if turned and kind == 2:
				kind = 0   # (a strip has its rims along one axis only)
			solid.uv2[i].y = 0.0 if kind == 0 else -float((kind * 2048 + (b if turned and kind == 1 else a)) * 2048 + (a if turned and kind == 1 else b))
		if turned:
			q = Vector2(q.y, q.x)
		solid.uv[i] = Vector2(q.x, -q.y) if back else q
	return self

func _buf(mat: float) -> Buf:
	if mat == GLOW:
		_lamps.append(solid.v.size())
	if split_fire and mat == FIRE:
		return fire
	return leaf if mat >= LEAF else solid

# ---------- softness ----------
# Nothing in the diorama has a knife edge. Three means, cheapest first:
#  - UV2.y tells the shader how large a flat face is (see edge_code), and it rolls the light over the rim: no triangles;
#  - boxes and drums thick enough for their outline to show get a real bevel;
#  - round things get as many sides as their size needs (many), and coarse profiles a point in between (see _curved).

const BEVEL_FROM := 0.034   # boxes thinner than this keep their outline, only the light is rounded
const BEVEL_MAX := 0.022
const EDGE_NONE := 2047     # no rim along this axis

static var _rings := {}     # sides -> unit circle, closed

static func ring(seg: int) -> PackedVector2Array:
	if not _rings.has(seg):
		var r := PackedVector2Array()
		for s in seg + 1:
			var a := TAU * (s % seg) / seg
			r.append(Vector2(cos(a), sin(a)))
		_rings[seg] = r
	return _rings[seg]

## What the shader needs to round the rim of a flat face: kind 1 = rectangle a x b, 2 = strip with rims at v = 0 and v = b,
## 3 = disc of radius a. Positive values are reserved for material-specific patterns.
static func edge_code(kind: int, a: float, b: float) -> float:
	var qa := int(sqrt(a / 8.0) * 2047.0 + 0.5) if a < 7.9 else EDGE_NONE
	var qb := int(sqrt(b / 8.0) * 2047.0 + 0.5) if b < 7.9 else EDGE_NONE
	return -float((kind * 2048 + qa) * 2048 + qb)
const EDGE_FLAT := -float((1 * 2048 + EDGE_NONE) * 2048 + EDGE_NONE)   # a flat face whose rims are bevelled already

## Sides of something round: at least what its radius needs to look round at the closest zoom. Three and four sides
## are meant (stakes, spires); so are the big six- and eight-sided plinths and tiled pagoda roofs (see cyl and lathe).
func many(r: float, seg: int) -> int:
	if seg < 5 or Props.lean > 1:   # (the plants of the far view stay as simple as they were)
		return seg
	r *= base.basis.y.length()
	if r < 0.014:
		return seg
	return maxi(seg, 7 if r < 0.024 else (8 if r < 0.04 else (10 if r < 0.07 else (12 if r < 0.11 else (16 if r < 0.2 else 22)))))

## A coarse outline with one more point between each two, on a smooth curve through them all. Corners of more than about
## a radian are meant and stay, and so does whatever runs straight.
static func _curved(p: PackedVector3Array, least: float) -> PackedVector3Array:
	var n := p.size()
	if n < 3 or n > 9 or Props.lean > 1:
		return p
	var bends := PackedFloat32Array()
	bends.resize(n)
	var any := false
	for k in range(1, n - 1):
		var u := p[k] - p[k - 1]
		var v := p[k + 1] - p[k]
		if u.length_squared() < 1e-9 or v.length_squared() < 1e-9:
			return p
		bends[k] = u.angle_to(v)
		if bends[k] > 0.16 and bends[k] < 1.05 and maxf(u.length(), v.length()) > least:
			any = true
	if not any:
		return p
	var out := PackedVector3Array()
	for k in n - 1:
		var a := p[k]
		var b := p[k + 1]
		var ln := a.distance_to(b)
		var ta := b - a
		var tb := b - a
		if k > 0 and bends[k] < 1.05:
			ta = ((b - a) / ln + (a - p[k - 1]).normalized()).normalized() * ln
		if k < n - 2 and bends[k + 1] < 1.05:
			tb = ((b - a) / ln + (p[k + 2] - b).normalized()).normalized() * ln
		out.append(a)
		out.append((a + b) * 0.5 + (ta - tb) * 0.125)
	out.append(p[n - 1])
	return out

func _xf(pos: Vector3, rot: Vector3) -> Transform3D:
	if rot == Vector3.ZERO:
		return base * Transform3D(Basis.IDENTITY, pos)
	return base * Transform3D(Basis.from_euler(rot), pos)

## Box anchored at its bottom centre. Its edges are bevelled where it is thick enough, and shaded round where it is not.
func box(w: float, h: float, d: float, x: float, y: float, z: float, col: Color, mat := COL, rot := Vector3.ZERO, shade := 0.22) -> MB:
	if y >= 0.0 and y <= 0.01 and rot == Vector3.ZERO and _plot(w, d, y + h, mat):
		return quad(w, d, x, y + h, z, col, mat)
	var b := _buf(mat)
	var t := _xf(Vector3(x, y, z), rot)
	var hw := w * 0.5
	var hd := d * 0.5
	if split_fire:
		_stand(t, hw, hd, h)
	var k := 1.0 - shade
	var dark := Color(col.r * k, col.g * k, col.b * k, 1.0 - sway)
	var lite := Color(col.r, col.g, col.b, 1.0 - sway)
	var thin := minf(w, minf(h, d))
	var c := minf(thin * 0.24, BEVEL_MAX) if thin * base.basis.y.length() >= BEVEL_FROM and mat < LEAF else 0.0
	# Planks are 1/7 wide. On bevelled timber a whole number of them is fitted between the bevels, or a seam would run
	# as a dark line beside the rounded edge. (v0..v1: the pattern across the top, vh: up the sides)
	var v0 := c
	var v1 := d - c
	var vh := h - c
	if c > 0.0 and mat == WOOD:
		v0 = 0.016
		v1 = maxf(1.0, roundf(d * 7.0)) / 7.0 - 0.016
		vh = maxf(1.0, roundf(h * 7.0)) / 7.0 - 0.016
	# Walls carry something flush on top (a gable, an upper floor, a roof): only their corners are rounded, or a joint would show.
	var ct := 0.0 if h >= 0.3 and maxf(w, d) >= 0.6 else c
	if ct == 0.0:
		vh = h
	var nx := (t.basis.x).normalized()
	var ny := (t.basis.y).normalized()
	var nz := (t.basis.z).normalized()
	# sides, each beginning at the corner where the one before it ended: +z, +x, -z, -x
	for f in 4:
		var alongx := f % 2 == 0
		var sg := 1.0 if f < 2 else -1.0
		var ln := w if alongx else d
		var o := Vector3(0, 0, hd * sg) if alongx else Vector3(hw * sg, 0, 0)   # out to the face
		var e := Vector3(sg, 0, 0) if alongx else Vector3(0, 0, -sg)           # along it
		var nn := nz * sg if alongx else nx * sg
		var hl := ln * 0.5 - c
		var i0 := b.v.size()
		var p0 := o - e * hl
		var p1 := o + e * hl
		var up := Vector3(0, h - ct, 0)
		var m2 := Vector2(mat, EDGE_FLAT if c > 0.0 else (edge_code(1, ln, h) if mat < LEAF else 0.0))
		b.v.append(t * p0); b.v.append(t * p1); b.v.append(t * (p1 + up)); b.v.append(t * (p0 + up))
		b.n.append(nn); b.n.append(nn); b.n.append(nn); b.n.append(nn)
		b.c.append(dark); b.c.append(dark); b.c.append(lite); b.c.append(lite)
		b.uv.append(Vector2(c, 0)); b.uv.append(Vector2(ln - c, 0)); b.uv.append(Vector2(ln - c, vh)); b.uv.append(Vector2(c, vh))
		b.uv2.append(m2); b.uv2.append(m2); b.uv2.append(m2); b.uv2.append(m2)
		b.idx.append(i0); b.idx.append(i0 + 2); b.idx.append(i0 + 1); b.idx.append(i0); b.idx.append(i0 + 3); b.idx.append(i0 + 2)
		if c > 0.0:
			# this side's bevels: towards the next side, towards the top, and the corner where the three meet
			var back := o * (1.0 - c / (hd if alongx else hw))
			var n2 := nx * sg if alongx else nz * -sg
			var q1 := back + e * ln * 0.5
			var hi := Vector3(0, h, 0)
			var in_ := back if ct > 0.0 else o
			b.v.append(t * q1); b.v.append(t * (q1 + up)); b.v.append(t * (in_ - e * hl + hi)); b.v.append(t * (in_ + e * hl + hi))
			b.n.append(n2); b.n.append(n2); b.n.append(ny); b.n.append(ny)
			b.c.append(dark); b.c.append(lite); b.c.append(lite); b.c.append(lite)
			b.uv.append(Vector2(ln, 0)); b.uv.append(Vector2(ln, vh)); b.uv.append(Vector2(c, vh + 0.004)); b.uv.append(Vector2(ln - c, vh + 0.004))
			b.uv2.append(m2); b.uv2.append(m2); b.uv2.append(m2); b.uv2.append(m2)
			b.idx.append(i0 + 1); b.idx.append(i0 + 5); b.idx.append(i0 + 4); b.idx.append(i0 + 1); b.idx.append(i0 + 2); b.idx.append(i0 + 5)
			if ct == 0.0:
				continue
			b.idx.append(i0 + 3); b.idx.append(i0 + 7); b.idx.append(i0 + 2); b.idx.append(i0 + 3); b.idx.append(i0 + 6); b.idx.append(i0 + 7)
			b.idx.append(i0 + 2); b.idx.append(i0 + 7); b.idx.append(i0 + 5)
	if h >= 0.25 and maxf(w, d) >= 0.25 and mat < LEAF:
		_walls.append([b.v.size() - 32 if c > 0.0 else -1, t, Vector3(hw, h, hd), c, t.affine_inverse()])
	# top
	var mt := Vector2(mat, EDGE_FLAT if c > 0.0 else (edge_code(1, w, d) if mat < LEAF else 0.0))
	var j0 := b.v.size()
	var tw := hw - c
	var td := hd - c
	b.v.append(t * Vector3(-tw, h, td)); b.v.append(t * Vector3(tw, h, td)); b.v.append(t * Vector3(tw, h, -td)); b.v.append(t * Vector3(-tw, h, -td))
	b.uv.append(Vector2(c, v0)); b.uv.append(Vector2(w - c, v0)); b.uv.append(Vector2(w - c, v1)); b.uv.append(Vector2(c, v1))
	for q in 4:
		b.n.append(ny); b.c.append(lite); b.uv2.append(mt)
	b.idx.append(j0); b.idx.append(j0 + 2); b.idx.append(j0 + 1); b.idx.append(j0); b.idx.append(j0 + 3); b.idx.append(j0 + 2)
	# bottom (only matters for things seen from below, e.g. floors on stilts)
	j0 = b.v.size()
	var mb := Vector2(mat, 0)
	b.v.append(t * Vector3(-tw, 0, -td)); b.v.append(t * Vector3(tw, 0, -td)); b.v.append(t * Vector3(tw, 0, td)); b.v.append(t * Vector3(-tw, 0, td))
	for q in 4:
		b.n.append(-ny); b.c.append(dark); b.uv2.append(mb); b.uv.append(Vector2.ZERO)
	b.idx.append(j0); b.idx.append(j0 + 2); b.idx.append(j0 + 1); b.idx.append(j0); b.idx.append(j0 + 3); b.idx.append(j0 + 2)
	return self

## Cylinder / cone anchored at its bottom centre (rt = top radius, rb = bottom radius). Thick ones have a rounded rim.
func cyl(rt: float, rb: float, h: float, x: float, y: float, z: float, col: Color, mat := COL, seg := 8, rot := Vector3.ZERO, shade := 0.22) -> MB:
	if y == 0.0 and rb >= 0.5 and rt > rb * 0.8 and rot.x == 0.0 and rot.z == 0.0 and _plot(rb, rb, h, mat):
		var round_ := PackedVector2Array()
		for c in ring(16):
			round_.append(Vector2(x, z) + c * rb)
		return soil(round_.slice(0, 16), h, col, mat)
	var gr := grain if mat > CRAG else 1.0
	var b := _buf(mat)
	var t := _xf(Vector3(x, y, z), rot)
	var rm := maxf(rt, rb)
	if split_fire:
		_stand(t, rb, rb, h)
	if mat < LEAF and not (mat == TILE and seg < 9) and not (seg == 6 and rm >= 0.16) and not (seg == 8 and rm >= 0.3):
		seg = many(rm, seg)
	var k := 1.0 - shade
	var dark := Color(col.r * k, col.g * k, col.b * k, 1.0 - sway)
	var lite := Color(col.r, col.g, col.b, 1.0 - sway)
	var m2 := Vector2(mat, 0)
	var i0 := b.v.size()
	var slope := (rb - rt) / maxf(h, 0.0001)
	var circ := TAU * rm
	var un := ring(seg)
	var c := minf(minf(rt * 0.22, h * 0.3), 0.016) if rt >= 0.028 and seg > 6 and mat < LEAF else 0.0
	var rs := rt + slope * c   # where the side ends and the rim begins
	var run := sqrt(1.0 + slope * slope) if mat >= EARTH and mat < LEAF else 1.0   # the flat rim of a pad of earth: measured along it
	for s in seg + 1:
		var ca := un[s].x
		var sa := un[s].y
		var nn := (t.basis * Vector3(ca, slope, sa)).normalized()
		b.v.append(t * Vector3(ca * rb, 0, sa * rb)); b.v.append(t * Vector3(ca * rs, h - c, sa * rs))
		b.n.append(nn); b.n.append(nn)
		b.c.append(dark); b.c.append(lite)
		var u := circ * s / seg
		b.uv.append(Vector2(u, 0) * gr); b.uv.append(Vector2(u, (h - c) * run) * gr)
		b.uv2.append(m2); b.uv2.append(m2)
	for s in seg:
		var a0 := i0 + s * 2
		b.idx.append(a0); b.idx.append(a0 + 3); b.idx.append(a0 + 1); b.idx.append(a0); b.idx.append(a0 + 2); b.idx.append(a0 + 3)
	if rt > 0.004:
		var nt := t.basis.y.normalized()
		var rc := rt - c
		if c > 0.0:
			var e0 := b.v.size()
			for s in seg + 1:
				b.v.append(t * Vector3(un[s].x * rc, h, un[s].y * rc)); b.n.append(nt); b.c.append(lite)
				b.uv.append(Vector2(circ * s / seg, h) * gr); b.uv2.append(m2)
			for s in seg:
				var a0 := i0 + s * 2 + 1
				b.idx.append(a0); b.idx.append(e0 + s + 1); b.idx.append(e0 + s); b.idx.append(a0); b.idx.append(a0 + 2); b.idx.append(e0 + s + 1)
		_cap(b, t, un, rc, h, nt, lite, Vector2(mat, edge_code(3, rt, 0.0) if c == 0.0 and mat < LEAF else 0.0))
	if backs and rb >= BACK_FROM and _lies(t) and mat < LEAF:
		_cap(b, t, un, rb, 0.0, -t.basis.y.normalized(), dark, Vector2(mat, edge_code(3, rb, 0.0)), true)
	return self

## Is this round thing laid on its side, or tilted so far that its underside shows? One that stands on something has no
## bottom, to save triangles; one that lies would let the sight through from behind (a straw butt, a barrel, a jar).
const BACK_FROM := 0.016
var backs := true            # off while something is made that brings a back of its own (a shield, ring upon ring)
static func _lies(t: Transform3D) -> bool:
	return t.basis.y.normalized().y < 0.9

## Walls are often put together from several boxes standing flush: where one goes on in the plane of another, the bevel
## between them is taken back, so that they read as one surface.
func _join() -> void:
	for wa: Array in _walls:
		if int(wa[0]) < 0:
			continue
		var c: float = wa[3]
		var t: Transform3D = wa[1]
		var e: Vector3 = wa[2]
		var near := c * 0.4
		for f in 4:   # the corner between side f and the next: +z+x, +x-z, -z-x, -x+z
			var sx := 1.0 if f < 2 else -1.0
			var sz := 1.0 if f == 0 or f == 3 else -1.0
			var y := e.y * 0.5
			var a := t * Vector3(sx * (e.x + near), y, sz * (e.z - near))   # just past the corner along x, and along z
			var b := t * Vector3(sx * (e.x - near), y, sz * (e.z + near))
			var met := false
			for wb: Array in _walls:
				if is_same(wa, wb):
					continue
				var h: Vector3 = wb[2]
				var inv: Transform3D = wb[4]
				var p := inv * a
				var q := inv * b
				if (absf(p.x) < h.x and absf(p.z) < h.z and p.y > 0.0 and p.y < h.y) or (absf(q.x) < h.x and absf(q.z) < h.z and q.y > 0.0 and q.y < h.y):
					met = true
					break
			if not met:
				continue
			var i := int(wa[0]) + f * 8
			var j := int(wa[0]) + ((f + 1) % 4) * 8
			var foot := t * Vector3(sx * e.x, 0, sz * e.z)
			if solid.v.size() <= maxi(i, j) + 5 or absf(solid.v[i + 1].distance_to(foot) - c * t.basis.y.length()) > 0.002:
				continue   # (the caller has moved it since)
			var up := solid.v[i + 2] - solid.v[i + 1]
			for k: int in [i + 1, i + 4, j]:
				solid.v[k] = foot
			for k: int in [i + 2, i + 5, j + 3]:
				solid.v[k] = foot + up

func _cap(b: Buf, t: Transform3D, un: PackedVector2Array, r: float, h: float, nn: Vector3, col: Color, m2: Vector2, under := false) -> void:
	var c0 := b.v.size()
	b.v.append(t * Vector3(0, h, 0)); b.n.append(nn); b.c.append(col); b.uv.append(Vector2.ZERO); b.uv2.append(m2)
	for q in un:
		b.v.append(t * Vector3(q.x * r, h, q.y * r)); b.n.append(nn); b.c.append(col); b.uv.append(q * r); b.uv2.append(m2)
	for s in un.size() - 1:
		b.idx.append(c0); b.idx.append(c0 + (2 if under else 1) + s); b.idx.append(c0 + (1 if under else 2) + s)

## Ellipsoid centred at (x,y,z). rough > 0 displaces vertices for rocks and foliage clumps.
func sph(r: float, x: float, y: float, z: float, col: Color, mat := COL, sc := Vector3.ONE, seg := 10, rings := 6, rough := 0.0, seed_ := 0, shade := 0.3) -> MB:
	var b := _buf(mat)
	var t := _xf(Vector3(x, y, z), Vector3.ZERO)
	var m2 := Vector2(mat, 0)
	if split_fire and y < r * sc.y + 0.01 and y > r * sc.y * -0.7:   # a stone, half in the ground
		_stand(t.translated_local(Vector3(0, -y, 0)), r * sc.x * 0.92, r * sc.z * 0.92, y + r * sc.y)
	if rough == 0.0 and mat < LEAF:
		var fine := many(r * maxf(sc.x, sc.z), seg)
		rings = maxi(rings, mini(fine * 5 / 8, rings + 4))
		seg = fine
	var i0 := b.v.size()
	for ri in rings + 1:
		var ph := PI * ri / rings
		var sy := cos(ph)
		var sr := sin(ph)
		for s in seg + 1:
			var a := TAU * s / seg
			var dir := Vector3(cos(a) * sr, sy, sin(a) * sr)
			var rr := r
			if rough > 0.0:
				var si := s % seg
				var hsh := sin(float(si * 37 + ri * 101 + seed_ * 53) * 12.9898) * 43758.5453
				rr *= 1.0 + (hsh - floorf(hsh) - 0.5) * rough * (0.3 + sr)
			var p := Vector3(dir.x * sc.x, dir.y * sc.y, dir.z * sc.z) * rr
			var nn := (t.basis * Vector3(dir.x / sc.x, dir.y / sc.y, dir.z / sc.z)).normalized()
			var k := 1.0 - shade * (0.5 - sy * 0.5)
			b.v.append(t * p); b.n.append(nn)
			b.c.append(Color(col.r * k, col.g * k, col.b * k, 1.0 - sway * (0.5 + sy * 0.5)))
			b.uv.append(Vector2(float(s) / seg * r * 6.0, float(ri) / rings * r * 3.0)); b.uv2.append(m2)
	var w := seg + 1
	for ri in rings:
		# Smooth poles repeat one position for the UV seam. Keep those vertices for
		# painting and rigging, but only one triangle per wedge. Rough poles can split.
		var upper := ri > 0 or rough > 0.0
		var lower := ri < rings - 1 or rough > 0.0
		for s in seg:
			var a0 := i0 + ri * w + s
			if upper:
				b.idx.append(a0); b.idx.append(a0 + w + 1); b.idx.append(a0 + 1)
			if lower:
				b.idx.append(a0); b.idx.append(a0 + w); b.idx.append(a0 + w + 1)
	return self

func _tri(b: Buf, t: Transform3D, p0: Vector3, p1: Vector3, p2: Vector3, c0: Color, c1: Color, c2: Color, u0: Vector2, u1: Vector2, u2: Vector2, m2: Vector2) -> void:
	var nn := (t.basis * (p2 - p0).cross(p1 - p0)).normalized()
	var i0 := b.v.size()
	b.v.append(t * p0); b.v.append(t * p1); b.v.append(t * p2)
	b.n.append(nn); b.n.append(nn); b.n.append(nn)
	b.c.append(c0); b.c.append(c1); b.c.append(c2)
	b.uv.append(u0); b.uv.append(u1); b.uv.append(u2)
	b.uv2.append(m2); b.uv2.append(m2); b.uv2.append(m2)
	b.idx.append(i0); b.idx.append(i0 + 1); b.idx.append(i0 + 2)

## Gable roof anchored at the eave centre. Ridge runs along x (or z when axis_z). lift raises the ridge ends.
func gable(w: float, h: float, d: float, x: float, y: float, z: float, col: Color, axis_z := false, lift := 0.0, mat := THATCH, end_col := Color(0.45, 0.33, 0.22), ends := true) -> MB:
	var b := _buf(mat)
	var t := _xf(Vector3(x, y, z), Vector3(0, PI * 0.5 if axis_z else 0.0, 0))
	var hw := w * 0.5
	var hd := d * 0.5
	var sl := Vector2(hd, h).length()
	var m2 := Vector2(mat, 0)
	var dark := Color(col.r * 0.68, col.g * 0.68, col.b * 0.68)
	var seg := 6 if lift > 0.0 else 1
	for s in seg:
		var t0 := float(s) / seg
		var t1 := float(s + 1) / seg
		var x0 := -hw + w * t0
		var x1 := -hw + w * t1
		var l0 := lift * pow(absf(t0 * 2.0 - 1.0), 2.2)
		var l1 := lift * pow(absf(t1 * 2.0 - 1.0), 2.2)
		for sgn: float in [1.0, -1.0]:
			var a := Vector3(x0, 0, hd * sgn)
			var bb := Vector3(x1, 0, hd * sgn)
			var c := Vector3(x1, h + l1, 0)
			var e := Vector3(x0, h + l0, 0)
			if sgn > 0:
				_tri(b, t, a, c, bb, dark, col, dark, Vector2(x0, 0), Vector2(x1, sl), Vector2(x1, 0), m2)
				_tri(b, t, a, e, c, dark, col, col, Vector2(x0, 0), Vector2(x0, sl), Vector2(x1, sl), m2)
			else:
				_tri(b, t, a, bb, c, dark, dark, col, Vector2(x0, 0), Vector2(x1, 0), Vector2(x1, sl), m2)
				_tri(b, t, a, c, e, dark, col, col, Vector2(x0, 0), Vector2(x1, sl), Vector2(x0, sl), m2)
	if ends:
		var ins := 0.1
		var eh := h * (1.0 - ins / hd) + lift * 0.8
		var ec := Color(end_col.r * 0.75, end_col.g * 0.75, end_col.b * 0.75)
		var mm := Vector2(WOOD, 0)
		for sgn: float in [1.0, -1.0]:
			var ex := sgn * (hw - ins)
			var a := Vector3(ex, 0, -(hd - ins))
			var bb := Vector3(ex, 0, hd - ins)
			var c := Vector3(ex, eh, 0)
			if sgn > 0:
				_tri(solid, t, a, c, bb, ec, end_col, ec, Vector2(0, 0), Vector2(hd, eh), Vector2(d, 0), mm)
			else:
				_tri(solid, t, a, bb, c, ec, ec, end_col, Vector2(0, 0), Vector2(d, 0), Vector2(hd, eh), mm)
	return self

## Hip roof anchored at the eave centre; rl = ridge length along x (0 gives a pyramid).
func hip(w: float, h: float, d: float, x: float, y: float, z: float, col: Color, rl := 0.0, axis_z := false, mat := THATCH) -> MB:
	var b := _buf(mat)
	var t := _xf(Vector3(x, y, z), Vector3(0, PI * 0.5 if axis_z else 0.0, 0))
	var hw := w * 0.5
	var hd := d * 0.5
	var r := rl * 0.5
	var m2 := Vector2(mat, 0)
	var dark := Color(col.r * 0.68, col.g * 0.68, col.b * 0.68)
	var A := Vector3(-hw, 0, hd)
	var B := Vector3(hw, 0, hd)
	var Cc := Vector3(hw, 0, -hd)
	var Dd := Vector3(-hw, 0, -hd)
	var R0 := Vector3(-r, h, 0)
	var R1 := Vector3(r, h, 0)
	var sl := Vector2(hd, h).length()
	var sl2 := Vector2(hw - r, h).length()
	_tri(b, t, A, R1, B, dark, col, dark, Vector2(-hw, 0), Vector2(r, sl), Vector2(hw, 0), m2)
	_tri(b, t, A, R0, R1, dark, col, col, Vector2(-hw, 0), Vector2(-r, sl), Vector2(r, sl), m2)
	_tri(b, t, Cc, R0, Dd, dark, col, dark, Vector2(-hw, 0), Vector2(r, sl), Vector2(hw, 0), m2)
	_tri(b, t, Cc, R1, R0, dark, col, col, Vector2(-hw, 0), Vector2(-r, sl), Vector2(r, sl), m2)
	_tri(b, t, B, R1, Cc, dark, col, dark, Vector2(-hd, 0), Vector2(0, sl2), Vector2(hd, 0), m2)
	_tri(b, t, Dd, R0, A, dark, col, dark, Vector2(-hd, 0), Vector2(0, sl2), Vector2(hd, 0), m2)
	return self

## A drooping leaf or palm frond growing from (x,y,z) along heading ry, raised by tilt (radians).
func frond(length: float, wid: float, droop: float, x: float, y: float, z: float, ry: float, tilt: float, col: Color, tip := Color(-1, 0, 0), paddle := false, fold := 0.5) -> MB:
	var b := leaf
	var t := base * Transform3D(Basis.from_euler(Vector3(-tilt, ry, 0)), Vector3(x, y, z))
	# broad leaves (banana, taro) are arched across in a soft curve; narrow ones keep the plain fold
	var broad := paddle and Props.lean < 2 and wid * base.basis.y.length() >= 0.09
	var seg := 6 if broad else 4
	var across: Array = [-0.5, -0.27, 0.0, 0.27, 0.5] if broad else [-0.5, 0.0, 0.5]
	var row := across.size()
	var m2 := Vector2(LEAF, 1 if paddle else 0)
	var i0 := b.v.size()
	var tipc := col if tip.r < 0.0 else tip
	for s in seg + 1:
		var tt := float(s) / seg
		var taper := (sin(minf(1.0, tt * 1.15) * PI) * 0.9 + 0.1) if paddle else (1.0 - tt * 0.85)
		var yy := -droop * tt * tt * length
		var cc := col.lerp(tipc, tt)
		cc.a = 1.0 - (sway * tt)
		for px: float in across:
			var arch := 2.0 * px * px if broad else absf(px)
			var p := Vector3(px * wid * taper, yy - arch * wid * taper * fold, tt * length)
			b.v.append(t * p)
			# Follow the cross fold and the downward parabolic bend of the frond.
			var slope := (4.0 * px if broad else signf(px)) * fold
			b.n.append((t.basis * Vector3(slope, 1.0, 2.0 * droop * tt)).normalized())
			b.c.append(Color(cc.r * (1.0 - absf(px) * 0.25), cc.g * (1.0 - absf(px) * 0.25), cc.b * (1.0 - absf(px) * 0.25), cc.a))
			b.uv.append(Vector2(px, tt)); b.uv2.append(m2)
	for s in seg:
		for k in row - 1:
			var a0 := i0 + s * row + k
			b.idx.append(a0); b.idx.append(a0 + row); b.idx.append(a0 + 1); b.idx.append(a0 + 1); b.idx.append(a0 + row); b.idx.append(a0 + row + 1)
	return self

## Flat quad on the ground plane (decals, paths), facing up. The own ground of a plot gets a worn edge (soil).
func quad(w: float, d: float, x: float, y: float, z: float, col: Color, mat := COL) -> MB:
	if _plot(w, d, y, mat):
		return soil(PackedVector2Array([Vector2(x - w * 0.5, z - d * 0.5), Vector2(x + w * 0.5, z - d * 0.5), Vector2(x + w * 0.5, z + d * 0.5), Vector2(x - w * 0.5, z + d * 0.5)]), y, col, mat)
	var b := _buf(mat)
	var t := _xf(Vector3(x, y, z), Vector3.ZERO)
	var m2 := Vector2(mat, 0)
	var i0 := b.v.size()
	var hw := w * 0.5
	var hd := d * 0.5
	var c := Color(col.r, col.g, col.b, 1.0 - sway)
	b.v.append(t * Vector3(-hw, 0, hd)); b.v.append(t * Vector3(hw, 0, hd)); b.v.append(t * Vector3(hw, 0, -hd)); b.v.append(t * Vector3(-hw, 0, -hd))
	b.uv.append(Vector2(0, 0)); b.uv.append(Vector2(w, 0)); b.uv.append(Vector2(w, d)); b.uv.append(Vector2(0, d))
	var nn := (t.basis * Vector3.UP).normalized()
	for k in 4:
		b.n.append(nn); b.c.append(c); b.uv2.append(m2)
	b.idx.append(i0); b.idx.append(i0 + 2); b.idx.append(i0 + 1); b.idx.append(i0); b.idx.append(i0 + 3); b.idx.append(i0 + 2)
	return self

# ---------- the own ground of a plot ----------
# Trodden earth and mown grass do not end along a ruler. Whoever lays a large flat piece of EARTH or TURF on the land (quad, a
# thin box or drum, Models._w_poly) gets this instead: an edge that wanders in and out, and toward it the colour of the
# ground outside (UV2.y = how far toward that, from 0 to 1: diorama_inc.gdshaderinc), so that one wears away into the other.

const PLOT := 0.42           # from so large on both ways: smaller ones are beds, heaps and spots on the plot
const PLOT_STEP := 0.13      # a point of the edge every so many tiles...
const PLOT_WEAR := 0.13      # ...moved in by up to this
const PLOT_SOFT := 0.26      # over so much the colour goes over into that of the land

## Is this a plot's own ground, lying on the land?
func _plot(w: float, d: float, y: float, mat: float) -> bool:
	return (mat == EARTH or mat == TURF) and minf(w, d) >= PLOT and y > 0.0 and y <= 0.036 and absf(base.origin.y) < 0.001 and base.basis.y.is_equal_approx(Vector3.UP)

## The ground within `outline` (x, z; round it one way or the other), its surface at y. It never reaches over the outline.
## wear: how far the edge wanders; own: a number that stands for its shape, when another piece shall have the same.
func soil(outline: PackedVector2Array, y: float, col: Color, mat := EARTH, wear := PLOT_WEAR, own := INF) -> MB:
	var b := _buf(mat)
	var mid := Vector2.ZERO
	var long := 0.0
	var box := Rect2(outline[0], Vector2.ZERO)
	for p in outline:
		box = box.expand(p)
	var half := minf(box.size.x, box.size.y) * 0.5
	lies = maxf(lies, box.get_area())
	wear = minf(wear, half * 0.3)
	var soft := minf(PLOT_SOFT, half * 0.55)
	for k in outline.size():
		mid += outline[k] / outline.size()
		long += outline[k].distance_to(outline[(k + 1) % outline.size()])
	# as many points as it needs, evenly round it, the corners taken off
	var n := maxi(16, roundi(long / PLOT_STEP))
	var at := PackedVector2Array()
	var k0 := 0
	var gone := 0.0
	for q in n:
		var to := long * q / n
		while gone + outline[k0].distance_to(outline[(k0 + 1) % outline.size()]) < to and k0 < outline.size() - 1:
			gone += outline[k0].distance_to(outline[k0 + 1])
			k0 += 1
		at.append(outline[k0].move_toward(outline[(k0 + 1) % outline.size()], to - gone))
	for turn in 2:
		var was := at.duplicate()
		for q in n:
			at[q] = (was[(q + n - 1) % n] + was[q] * 2.0 + was[(q + 1) % n]) * 0.25
	if own == INF:
		own = outline[0].x * 3.1 + outline[0].y * 7.7 + long * 1.3
	var i0 := b.v.size()
	var low := y if y < 0.022 else 0.006   # (a raised ground runs out to the land, it has no step)
	var core := 0.7 if mat == TURF else 0.1   # (a mown lawn is of the same grass as the land round it)
	var nn := (base.basis * Vector3.UP).normalized()
	for ring_ in 2:
		for q in n:
			var along := (at[(q + 1) % n] - at[(q + n - 1) % n]).normalized()
			var into := Vector2(-along.y, along.x)
			if into.dot(mid - at[q]) < 0.0:
				into = -into
			# broad bays, and between them tongues from one point to the next
			var h := fposmod(sin(q * 12.9898 + own) * 43758.5453, 1.0)
			var worn := wear * clampf(0.5 + 0.17 * sin(q * 0.43 + own) + 0.1 * sin(q * 1.07 + own * 2.3) + (0.3 if q % 2 == 0 else -0.3) * (0.3 + 0.7 * h), 0.0, 1.0)
			var p := at[q] + into * (worn if ring_ == 0 else soft + worn * 0.4)
			b.v.append(base * Vector3(p.x, low if ring_ == 0 else y, p.y)); b.n.append(nn)
			b.c.append(_shaded(col, 1.0)); b.uv.append(Vector2(p.x, -p.y)); b.uv2.append(Vector2(mat, 1.0 if ring_ == 0 else core))
	for q in n:
		var o := (q + 1) % n
		_face(b, i0 + q, i0 + o, i0 + n + o)
		_face(b, i0 + q, i0 + n + o, i0 + n + q)
	b.v.append(base * Vector3(mid.x, y, mid.y)); b.n.append(nn); b.c.append(_shaded(col, 1.0)); b.uv.append(Vector2(mid.x, -mid.y)); b.uv2.append(Vector2(mat, core))
	for q in n:
		_face(b, i0 + n + q, i0 + n + (q + 1) % n, i0 + n * 2)
	return self

# ---------- richer primitives ----------

## Here it smokes or steams (a kind of Smoke). Nothing is laid into the mesh: a building's smoke is hung on it by Fx, a small
## thing's (a joss stick in the hand, a pot) goes with it as a surface of its own.
func smoke(x: float, y: float, z: float, kind: int, size := 1.0, strong := 1.0, ahead := 0.0) -> MB:
	_smokes.append([base * Vector3(x, y, z), kind, size * base.basis.y.length(), strong, ahead])
	return self

## Here a flame burns, its foot at (x, y, z): `n` living tongues within `wide`, up to `tall` high (Flames). With `sparks`, so many fly up
## from it at a time. `pool`: how far the light it lays on the ground by night reaches (0: none), that ground at `floor_y` (as given: the
## foot of whatever is being built). `trail`: how far it streams back from whoever carries it. `shines`: it is a lamp, and its light hangs
## in the night air about it as about anything of GLOW.
func flame(x: float, y: float, z: float, wide: float, tall: float, n := 1, sparks := 0, pool := 0.0, floor_y := 0.012, trail := 0.0, shines := false) -> MB:
	var k := base.basis.y.length()
	_flames.append([base * Vector3(x, y, z), wide * k, tall * k, n, sparks, pool * k, trail, base * Vector3(x, floor_y, z), shines])
	if shines:
		_shines.append([base * Vector3(x, y + tall * 0.4, z), tall * k, Color(0.8, 0.49, 0.14)])
	return self

## Adds one triangle between existing vertices, wound so that it faces the way their normals point.
func _face(b: Buf, ia: int, ib: int, ic: int) -> void:
	var g := (b.v[ic] - b.v[ia]).cross(b.v[ib] - b.v[ia])
	if g.dot(b.n[ia] + b.n[ib] + b.n[ic]) < 0.0:
		b.idx.append(ia); b.idx.append(ic); b.idx.append(ib)
	else:
		b.idx.append(ia); b.idx.append(ib); b.idx.append(ic)

func _shaded(col: Color, k: float) -> Color:
	return Color(col.r * k, col.g * k, col.b * k, 1.0 - sway)

## Solid of revolution about the y axis. profile lists (radius, height) points from bottom to top.
## For jars, turned posts, finials, domes, lanterns, drums, tree trunks with a flare.
## Set refine to false for a finished silhouette whose exact rings matter, such as the inside of a jar.
func lathe(profile: PackedVector2Array, x: float, y: float, z: float, col: Color, mat := COL, seg := 10, rot := Vector3.ZERO, shade := 0.25, refine := true) -> MB:
	var gr := grain if mat > CRAG else 1.0
	var b := _buf(mat)
	var t := _xf(Vector3(x, y, z), rot)
	var m2 := Vector2(mat, 0)
	var rmax := 0.0
	for p in profile:
		rmax = maxf(rmax, p.x)
	if split_fire and not profile.is_empty():
		var foot := profile[0] if profile[0].y <= profile[-1].y else profile[-1]
		_stand(t.translated_local(Vector3(0, foot.y, 0)), maxf(foot.x, rmax * 0.7), maxf(foot.x, rmax * 0.7), absf(profile[-1].y - profile[0].y))
	if refine and mat < LEAF and not (mat == TILE and seg < 9):
		seg = many(rmax, seg)
		if rmax > 0.03:
			var flat := PackedVector3Array()
			for p in profile:
				flat.append(Vector3(p.x, p.y, 0))
			flat = _curved(flat, 0.03)
			if flat.size() > profile.size():
				profile = PackedVector2Array()
				for p in flat:
					profile.append(Vector2(maxf(p.x, 0.0), p.y))
	var n := profile.size()
	var i0 := b.v.size()
	var y0 := profile[0].y
	var y1 := profile[n - 1].y
	var un := ring(seg)
	var run := 0.0
	for k in n:
		var p := profile[k]
		var tan := profile[mini(k + 1, n - 1)] - profile[maxi(k - 1, 0)]
		var nr := Vector2(tan.y, -tan.x)
		nr = nr.normalized() if nr.length() > 0.00001 else Vector2(1, 0)
		if k > 0:
			run += p.distance_to(profile[k - 1])
		var f := clampf((p.y - y0) / (y1 - y0), 0.0, 1.0) if y1 != y0 else 1.0
		var cc := _shaded(col, 1.0 - shade * (1.0 - f))
		for s in seg + 1:
			b.v.append(t * Vector3(un[s].x * p.x, p.y, un[s].y * p.x))
			b.n.append((t.basis * Vector3(un[s].x * nr.x, nr.y, un[s].y * nr.x)).normalized())
			b.c.append(cc)
			b.uv.append(Vector2(TAU * rmax * s / seg, run) * gr); b.uv2.append(m2)
	var w := seg + 1
	for k in n - 1:
		# A zero-radius ring closes the profile at a single point.
		var first := profile[k].x != 0.0
		var second := profile[k + 1].x != 0.0
		for s in seg:
			var a0 := i0 + k * w + s
			if first:
				_face(b, a0, a0 + w + 1, a0 + 1)
			if second:
				_face(b, a0, a0 + w, a0 + w + 1)
	var rt := profile[n - 1].x
	if rt > 0.004:
		_cap(b, t, un, rt, y1, t.basis.y.normalized(), _shaded(col, 1.0), Vector2(mat, edge_code(3, rt, 0.0) if mat < LEAF else 0.0))
	if backs and profile[0].x >= BACK_FROM and _lies(t) and mat < LEAF:
		_cap(b, t, un, profile[0].x, y0, -t.basis.y.normalized(), _shaded(col, 1.0 - shade), Vector2(mat, edge_code(3, profile[0].x, 0.0)), true)
	return self

## Round bar swept along a list of points: ropes, railings, branches, curved beams, tusks.
## r1 < 0 keeps the radius constant; otherwise it tapers from r0 to r1.
func tube(pts: PackedVector3Array, r0: float, col: Color, mat := COL, seg := 5, r1 := -1.0, shade := 0.2, caps := true) -> MB:
	var gr := grain if mat > CRAG else 1.0
	var b := _buf(mat)
	var m2 := Vector2(mat, 0)
	if split_fire and pts.size() > 1:
		for e: Array in [[pts[0], pts[1]], [pts[-1], pts[-2]]]:
			if e[1].y - e[0].y > 0.05:   # (a post, whichever end it was begun at)
				_stand(_xf(e[0], Vector3.ZERO), r0, r0, e[1].y - e[0].y)
	if mat < LEAF:
		seg = many(maxf(r0, r1), seg)
		if seg > 3 and maxf(r0, r1) > 0.006:
			pts = _curved(pts, 0.05)
	var n := pts.size()
	if n < 2:
		return self
	var un := ring(seg)
	var i0 := b.v.size()
	var run := 0.0
	var dirs: Array[Vector3] = []
	for k in n:
		var tg := (pts[mini(k + 1, n - 1)] - pts[maxi(k - 1, 0)]).normalized()
		dirs.append(tg)
		var ref := Vector3.UP if absf(tg.y) < 0.95 else Vector3.RIGHT
		var u := tg.cross(ref).normalized()
		var v := tg.cross(u).normalized()
		var r := r0 if r1 < 0.0 else lerpf(r0, r1, float(k) / (n - 1))
		if k > 0:
			run += pts[k].distance_to(pts[k - 1])
		for s in seg + 1:
			var o := u * un[s].x + v * un[s].y
			b.v.append(base * (pts[k] + o * r))
			b.n.append((base.basis * o).normalized())
			b.c.append(_shaded(col, 1.0 - shade * (0.5 - o.y * 0.5)))
			b.uv.append(Vector2(TAU * r0 * s / seg, run) * gr); b.uv2.append(m2)
	var w := seg + 1
	for k in n - 1:
		for s in seg:
			var a0 := i0 + k * w + s
			_face(b, a0, a0 + w + 1, a0 + 1)
			_face(b, a0, a0 + w, a0 + w + 1)
	if caps:
		for e in 2:
			var k := 0 if e == 0 else n - 1
			var nn := (base.basis * (dirs[k] * (-1.0 if e == 0 else 1.0))).normalized()
			var c0 := b.v.size()
			b.v.append(base * pts[k]); b.n.append(nn); b.c.append(_shaded(col, 1.0)); b.uv.append(Vector2.ZERO); b.uv2.append(m2)
			for s in seg + 1:
				b.v.append(b.v[i0 + k * w + s]); b.n.append(nn); b.c.append(_shaded(col, 1.0)); b.uv.append(Vector2.ZERO); b.uv2.append(m2)
			for s in seg:
				_face(b, c0, c0 + 1 + s, c0 + 2 + s)
	return self

## Ring lying flat (axis = y) centred at (x,y,z): well rims, wheels, wreaths, hoops. arc < TAU gives an arch piece.
func torus(big_r: float, r: float, x: float, y: float, z: float, col: Color, mat := COL, seg := 14, sides := 6, rot := Vector3.ZERO, arc := TAU, shade := 0.22) -> MB:
	var gr := grain if mat > CRAG else 1.0
	var b := _buf(mat)
	var t := _xf(Vector3(x, y, z), rot)
	var m2 := Vector2(mat, 0)
	if mat < LEAF and seg > 5:
		seg = maxi(seg, int(many(big_r, seg) * arc / TAU))
		sides = many(r, sides)
	var i0 := b.v.size()
	for k in seg + 1:
		var a := arc * k / seg
		var c := Vector3(cos(a), 0, sin(a))
		for s in sides + 1:
			var ph := TAU * s / sides
			var o := c * cos(ph) + Vector3.UP * sin(ph)
			b.v.append(t * (c * big_r + o * r))
			b.n.append((t.basis * o).normalized())
			b.c.append(_shaded(col, 1.0 - shade * (0.5 - sin(ph) * 0.5)))
			b.uv.append(Vector2(arc * big_r * k / seg, TAU * r * s / sides) * gr); b.uv2.append(m2)
	var w := sides + 1
	for k in seg:
		for s in sides:
			var a0 := i0 + k * w + s
			_face(b, a0, a0 + w + 1, a0 + 1)
			_face(b, a0, a0 + w, a0 + w + 1)
	return self

## Convex outline of (x, y) points extruded along z by depth, centred on z: gable walls, pediments,
## wedges, ramps, shaped boards, boat ribs. The outline may be given in either direction. Thick boards have a bevelled
## outline; where the outline is a curve drawn with a few points, the light runs smoothly round it.
func extrude(outline: PackedVector2Array, depth: float, x: float, y: float, z: float, col: Color, mat := COL, rot := Vector3.ZERO, shade := 0.22) -> MB:
	var b := _buf(mat)
	var t := _xf(Vector3(x, y, z), rot)
	var n := outline.size()
	var lo := outline[0]
	var hi := outline[0]
	var mid := Vector2.ZERO
	for p in outline:
		lo = lo.min(p); hi = hi.max(p); mid += p / n
	var hz := depth * 0.5
	var span := maxf(hi.y - lo.y, 0.0001)
	# which way each side faces
	var out: Array[Vector2] = []
	var least := INF
	for k in n:
		var e := outline[(k + 1) % n] - outline[k]
		var o := Vector2(e.y, -e.x).normalized()
		if o.dot((outline[k] + outline[(k + 1) % n]) * 0.5 - mid) < 0.0:
			o = -o
		out.append(o)
		least = minf(least, e.length())
	var c := minf(minf(depth * 0.24, minf(hi.x - lo.x, span) * 0.2), minf(least * 0.4, 0.018)) if depth >= 0.03 and mat < LEAF else 0.0
	if c < 0.004:
		c = 0.0
	var inner := outline.duplicate()
	if c > 0.0:
		var wide := hi.x - lo.x >= 0.6   # a gable stands flush on its wall: no bevel along its foot
		for k in n:
			var oa := out[(k + n - 1) % n]
			var ob := out[k]
			if wide and (oa.y < -0.99) != (ob.y < -0.99) and outline[k].y < lo.y + 0.001:
				var other := ob if oa.y < -0.99 else oa
				inner[k] = outline[k] - Vector2(signf(other.x) * c, 0)
				continue
			var m := oa + ob
			inner[k] = outline[k] - (m / maxf(m.length_squared() * 0.5, 0.35)) * c
	var flat := Vector2(mat, EDGE_FLAT if mat < LEAF else 0.0)
	for sgn: float in [1.0, -1.0]:
		var nn := (t.basis * Vector3(0, 0, sgn)).normalized()
		var c0 := b.v.size()
		for p in inner:
			b.v.append(t * Vector3(p.x, p.y, hz * sgn)); b.n.append(nn)
			b.c.append(_shaded(col, 1.0 - shade * (1.0 - (p.y - lo.y) / span)))
			b.uv.append(p - lo); b.uv2.append(flat)
		for k in range(1, n - 1):
			_face(b, c0, c0 + k, c0 + k + 1)
	var run := 0.0
	var side := Vector2(mat, (EDGE_FLAT if c > 0.0 else edge_code(2, 8.0, depth)) if mat < LEAF else 0.0)
	for k in n:
		var p0 := outline[k]
		var p1 := outline[(k + 1) % n]
		var ln := (p1 - p0).length()
		var o := out[k]
		var o0 := out[(k + n - 1) % n]
		var o1 := out[(k + 1) % n]
		o0 = (o + o0).normalized() if o.dot(o0) > 0.8 else o   # part of a curve: no crease
		o1 = (o + o1).normalized() if o.dot(o1) > 0.8 else o
		var n0 := (t.basis * Vector3(o0.x, o0.y, 0)).normalized()
		var n1 := (t.basis * Vector3(o1.x, o1.y, 0)).normalized()
		var c0 := b.v.size()
		var s0 := _shaded(col, 1.0 - shade * (1.0 - (p0.y - lo.y) / span))
		var s1 := _shaded(col, 1.0 - shade * (1.0 - (p1.y - lo.y) / span))
		var zz := hz - c
		b.v.append(t * Vector3(p0.x, p0.y, zz)); b.v.append(t * Vector3(p1.x, p1.y, zz)); b.v.append(t * Vector3(p1.x, p1.y, -zz)); b.v.append(t * Vector3(p0.x, p0.y, -zz))
		b.n.append(n0); b.n.append(n1); b.n.append(n1); b.n.append(n0)
		b.c.append(s0); b.c.append(s1); b.c.append(s1); b.c.append(s0)
		b.uv.append(Vector2(run, depth - c)); b.uv.append(Vector2(run + ln, depth - c)); b.uv.append(Vector2(run + ln, c)); b.uv.append(Vector2(run, c))
		for q in 4:
			b.uv2.append(side)
		_face(b, c0, c0 + 1, c0 + 2)
		_face(b, c0, c0 + 2, c0 + 3)
		if c > 0.0:
			var i0 := inner[k]
			var i1 := inner[(k + 1) % n]
			for sgn: float in [1.0, -1.0]:
				var nn := (t.basis * Vector3(0, 0, sgn)).normalized()
				var f := b.v.size()   # the bevel carries on the pattern of the broad face
				b.v.append(t * Vector3(p0.x, p0.y, zz * sgn)); b.v.append(t * Vector3(p1.x, p1.y, zz * sgn))
				b.v.append(t * Vector3(i0.x, i0.y, hz * sgn)); b.v.append(t * Vector3(i1.x, i1.y, hz * sgn))
				b.n.append(n0); b.n.append(n1); b.n.append(nn); b.n.append(nn)
				b.c.append(s0); b.c.append(s1); b.c.append(s0); b.c.append(s1)
				b.uv.append(p0 - lo); b.uv.append(p1 - lo); b.uv.append(i0 - lo); b.uv.append(i1 - lo)
				for q in 4:
					b.uv2.append(side)
				_face(b, f, f + 1, f + 3)
				_face(b, f, f + 3, f + 2)
		run += ln
	return self

## What the cut edge of a roof is made of: straw ends, the clay of the tiles, or a board.
static func edge_mat(mat: float) -> float:
	return mat if mat == THATCH or mat == COL else (CLAY if mat == TILE else WOOD)

const FRAY := 0.1   # from one straw end to the next along an eave

## The lower edge of a roof of leaf. Under `line`, its eave, hang the ends of the thatch, each of its own length (drop: what they hang
## down on the whole): one triangle to an end. `out` is where the eave looks; t: where all this lies (nothing: the builder's own place).
func fringe(line: PackedVector3Array, drop: float, out: Vector3, col: Color, t := Transform3D(Basis(), Vector3.INF)) -> MB:
	if t.origin == Vector3.INF:
		t = base
	var b := _buf(THATCH)
	var n := (t.basis * out).normalized()
	var m := Vector2(THATCH, 0)
	var run := 0.0
	var at := 0
	for k in line.size() - 1:
		var p := line[k]
		var q := line[k + 1]
		var long := p.distance_to(q)
		var ends := maxi(1, int(round(long / FRAY)))
		var i0 := b.v.size()
		for e in 2:
			b.v.append(t * (p if e == 0 else q)); b.n.append(n); b.c.append(_shaded(col, 0.5)); b.uv2.append(m)
			b.uv.append(Vector2(run + long * e, drop))
		for e in ends + 1:
			var h := fposmod(sin((at + e) * 12.9898 + line[0].x * 7.1 + line[0].z * 3.7) * 43758.5453, 1.0)
			var low := drop * ((1.15 + 0.7 * h) if (at + e) % 2 == 0 else (0.35 + 0.45 * h))
			var u := float(e) / ends
			if e > 0 and e < ends:
				u += (h - 0.5) * 0.7 / ends
			b.v.append(t * (p.lerp(q, u) - Vector3(0, low, 0))); b.n.append(n); b.c.append(_shaded(col, 0.5 + 0.3 * h)); b.uv2.append(m)
			b.uv.append(Vector2(run + long * u, drop - low))
		@warning_ignore("integer_division")
		var half := ends / 2
		for e in ends:
			_face(b, i0 + (0 if e < half else 1), i0 + 2 + e, i0 + 3 + e)
		_face(b, i0, i0 + 1, i0 + 2 + half)
		at += ends
		run += long
	return self

## Curved Malay roof anchored at the eave centre; the ridge runs along x (or z when axis_z).
## curve > 0 makes the slopes sag (steep at the ridge, shallow at the eaves); lift raises the ridge ends;
## flare kicks the eave corners up; thick gives the roof a visible edge. ends closes the gables with boards.
func roof(w: float, h: float, d: float, x: float, y: float, z: float, col: Color, axis_z := false, curve := 0.35, lift := 0.0, flare := 0.0, thick := 0.05, mat := THATCH, ends := true, end_col := Color(0.45, 0.33, 0.22), end_inset := 0.1) -> MB:
	var b := _buf(mat)
	var t := _xf(Vector3(x, y, z), Vector3(0, PI * 0.5 if axis_z else 0.0, 0))
	var hw := w * 0.5
	var hd := d * 0.5
	var m2 := Vector2(mat, 0)
	var nu := 8 if (lift != 0.0 or flare != 0.0) else 1
	var nv := 5 if curve != 0.0 else 1
	var sl := Vector2(hd, h).length()
	var edge := _shaded(col, 0.5)
	var prof := func(u: float, v: float, sgn: float) -> Vector3:
		var e := pow(absf(u * 2.0 - 1.0), 2.2)
		return Vector3(-hw + w * u, h * pow(v, 1.0 + curve) + lift * e * v + flare * e * (1.0 - v), sgn * hd * (1.0 - v))
	for sgn: float in [1.0, -1.0]:
		var i0 := b.v.size()
		for iu in nu + 1:
			for iv in nv + 1:
				var u := float(iu) / nu
				var v := float(iv) / nv
				var p: Vector3 = prof.call(u, v, sgn)
				var du: Vector3 = prof.call(minf(u + 0.02, 1.0), v, sgn) - prof.call(maxf(u - 0.02, 0.0), v, sgn)
				var dv: Vector3 = prof.call(u, minf(v + 0.02, 1.0), sgn) - prof.call(u, maxf(v - 0.02, 0.0), sgn)
				var nn := du.cross(dv).normalized()
				if nn.y < 0.0:
					nn = -nn
				b.v.append(t * p); b.n.append((t.basis * nn).normalized())
				b.c.append(_shaded(col, 0.68 + 0.32 * v))
				b.uv.append(Vector2(p.x, v * sl)); b.uv2.append(m2)
		var row := nv + 1
		for iu in nu:
			for iv in nv:
				var a0 := i0 + iu * row + iv
				_face(b, a0, a0 + row + 1, a0 + 1)
				_face(b, a0, a0 + row, a0 + row + 1)
		if thick > 0.0:
			# eave edge
			var mm := Vector2(edge_mat(mat), 0)
			var ne := (t.basis * Vector3(0, 0, sgn)).normalized()
			var e0 := b.v.size()
			if mat == THATCH:
				var eave := PackedVector3Array()
				for iu in nu + 1:
					eave.append(prof.call(float(iu) / nu, 0.0, sgn))
				fringe(eave, thick, Vector3(0, 0, sgn), col, t)
			for iu in nu + 1 if mat != THATCH else 0:
				var p: Vector3 = prof.call(float(iu) / nu, 0.0, sgn)
				b.v.append(t * p); b.v.append(t * (p - Vector3(0, thick, 0)))
				b.n.append(ne); b.n.append(ne); b.c.append(edge); b.c.append(_shaded(col, 0.4))
				b.uv.append(Vector2(p.x, thick)); b.uv.append(Vector2(p.x, 0)); b.uv2.append(mm); b.uv2.append(mm)
			for iu in nu if mat != THATCH else 0:
				_face(b, e0 + iu * 2, e0 + iu * 2 + 2, e0 + iu * 2 + 3)
				_face(b, e0 + iu * 2, e0 + iu * 2 + 3, e0 + iu * 2 + 1)
			# rake edges at both gable ends
			for u: float in [0.0, 1.0]:
				var nr := (t.basis * Vector3(u * 2.0 - 1.0, 0, 0)).normalized()
				var r0 := b.v.size()
				for iv in nv + 1:
					var p: Vector3 = prof.call(u, float(iv) / nv, sgn)
					b.v.append(t * p); b.v.append(t * (p - Vector3(0, thick, 0)))
					b.n.append(nr); b.n.append(nr); b.c.append(edge); b.c.append(_shaded(col, 0.4))
					b.uv.append(Vector2(p.z, thick)); b.uv.append(Vector2(p.z, 0)); b.uv2.append(mm); b.uv2.append(mm)
				for iv in nv:
					_face(b, r0 + iv * 2, r0 + iv * 2 + 2, r0 + iv * 2 + 3)
					_face(b, r0 + iv * 2, r0 + iv * 2 + 3, r0 + iv * 2 + 1)
	if ends:
		var mm := Vector2(WOOD, 0)
		var k := (hd - end_inset) / hd
		for sx: float in [1.0, -1.0]:
			var ex := sx * (hw - end_inset)
			var u := (ex + hw) / w
			var nn := (t.basis * Vector3(sx, 0, 0)).normalized()
			var c0 := solid.v.size()
			solid.v.append(t * Vector3(ex, 0, 0)); solid.n.append(nn); solid.c.append(_shaded(end_col, 0.75)); solid.uv.append(Vector2(hd, 0)); solid.uv2.append(mm)
			var cnt := 0
			for sgn: float in [1.0, -1.0]:
				for iv in nv + 1:
					var v := float(iv) / nv if sgn > 0.0 else 1.0 - float(iv) / nv
					var p: Vector3 = prof.call(u, v, sgn)
					solid.v.append(t * Vector3(ex, p.y * k, p.z * k)); solid.n.append(nn)
					solid.c.append(_shaded(end_col, 0.75 + 0.25 * v)); solid.uv.append(Vector2(p.z * k + hd, p.y * k)); solid.uv2.append(mm)
					cnt += 1
			for q in cnt - 1:
				_face(solid, c0, c0 + 1 + q, c0 + 2 + q)
	return self

## Something of a building stands here, upright or nearly so.
func _stand(t: Transform3D, hw: float, hd: float, h: float) -> void:
	var s := t.basis.y.length()
	if h * s > 0.004 and t.basis.y.y > 0.85 * s and t.origin.y < 0.7:
		_stands.append([t.origin, Vector2(hw, hd) * s, atan2(t.basis.x.z, t.basis.x.x), h * s])

const STANDS := 72   # so many soft shades under the things of one building

## The feet of what stands on the ground or on a floor of the building, six numbers each: the middle, half the width and the
## depth, the turn. Game lays a small soft shade round each of them.
func stands() -> PackedFloat32Array:
	var floors: Array = []
	for e: Array in _stands:   # (boards and slabs too)
		if e[1].x * e[1].y > 0.004:
			floors.append(e)
	var out := PackedFloat32Array()
	var seen := {}
	for e: Array in _stands:
		var at: Vector3 = e[0]
		var half: Vector2 = e[1]
		if e[3] < 0.035 or maxf(half.x, half.y) < 0.012 or minf(half.x, half.y) > 0.55:   # a twig; a whole floor (the patch under the building is its shade)
			continue
		var y := maxf(at.y, 0.0)
		if at.y > 0.05:   # (lower than that it can only be the ground, or paving)
			y = -1.0
			for f: Array in floors:
				var top: float = f[0].y + f[3]
				if absf(top - at.y) < 0.014 and f[1].x * f[1].y > half.x * half.y * 1.2:
					var d := Vector2(at.x - f[0].x, at.z - f[0].z).rotated(-f[2])
					if absf(d.x) < f[1].x and absf(d.y) < f[1].y:
						y = maxf(y, top)
			if y < 0.0:
				continue
		var spot := Vector3i((Vector3(at.x, y, at.z) * 25.0).round())   # (a pot is often two or three forms, one in the other)
		if seen.has(spot):
			var o: int = seen[spot]
			out[o + 3] = maxf(out[o + 3], half.x)
			out[o + 4] = maxf(out[o + 4], half.y)
			continue
		if seen.size() >= STANDS:
			break
		seen[spot] = out.size()
		out.append_array([at.x, y, at.z, half.x, half.y, e[2]])
	return out

func is_empty() -> bool:
	return solid.v.is_empty() and leaf.v.is_empty() and fire.v.is_empty() and _flames.is_empty()

func build() -> ArrayMesh:
	if _walls.size() > 1:
		_join()
	_walls = []
	var mesh := ArrayMesh.new()
	if lies > 0.0:
		mesh.set_meta(&"lies", lies)
		lies = 0.0
	if not _stands.is_empty():
		mesh.set_meta(&"stands", stands())
		_stands = []
	# The centre, size and colour of each lamp, plus the pivot tag if it swings.
	# Read these before upload so no mesh data has to come back from the GPU.
	if not _lamps.is_empty() or not _shines.is_empty():
		var lights := _shines
		for i in _lamps.size():
			var start := _lamps[i]
			var end := _lamps[i + 1] if i + 1 < _lamps.size() else solid.v.size()
			if start >= end or solid.uv2[start].x != GLOW:
				continue
			var bounds := AABB(solid.v[start], Vector3.ZERO)
			for j in range(start + 1, end):
				if solid.uv2[j].x != GLOW:
					break
				bounds = bounds.expand(solid.v[j])
			var light := [bounds.get_center(), bounds.get_longest_axis_size(), solid.c[start]]
			if absf(solid.uv2[start].y - LANTERN) < 1.0:
				var knot_y := solid.v[start].y - (solid.uv2[start].y - LANTERN)
				light.append(LANTERN + bounds.get_center().y - knot_y)   # pool follows the moving lamp
			lights.append(light)
		mesh.set_meta(&"lights", lights)
		_lamps.clear()
		_shines = []
	var kinds := PackedInt32Array()   # what each surface is: solid, leaf, fire
	for pair in [[solid, mat_solid], [leaf, mat_leaf], [fire, mat_fire], [crown, mat_crown]]:
		var b: Buf = pair[0]
		if b.v.is_empty():
			continue
		kinds.append(0 if b == solid else (1 if b == leaf else (2 if b == fire else 3)))
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = b.v
		arr[Mesh.ARRAY_NORMAL] = b.n
		arr[Mesh.ARRAY_COLOR] = b.c
		arr[Mesh.ARRAY_TEX_UV] = b.uv
		arr[Mesh.ARRAY_TEX_UV2] = b.uv2
		arr[Mesh.ARRAY_INDEX] = b.idx
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		mesh.surface_set_material(mesh.get_surface_count() - 1, pair[1])
	if not _flames.is_empty():
		kinds.append(2)
		Flames.add_to(mesh, _flames)
		_flames = []
	if bodies != null:
		mesh.set_meta(&"bodies", [kinds, cuts, bodies.solid.v, bodies.solid.idx, bodies.leaf.v, bodies.leaf.idx])
		bodies = null
		cuts = PackedInt32Array()
	if not _smokes.is_empty():
		mesh.set_meta(&"smoke", _smokes)
		if not split_fire:   # (not a building)
			Smoke.add_to(mesh, _smokes, false)
		_smokes = []
	solid = Buf.new()
	leaf = Buf.new()
	fire = Buf.new()
	reset()
	return mesh

func instance(shadows := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = build()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
