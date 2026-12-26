class_name Chars
extends RefCounted
## Chibi villagers and animals. Every figure is a handful of cached meshes (body, limbs, head, held item)
## sculpted from smooth lofts, with faces, hems and stripes laid onto the surface, and animated by code.

const SKIN := [Color(0.92, 0.65, 0.44), Color(0.8, 0.53, 0.34), Color(1.0, 0.78, 0.58)]
const HAIR := Color(0.13, 0.1, 0.1)
const INK := Color(0.1, 0.07, 0.07)
const GOLD := Color(0.95, 0.75, 0.22)
const STEEL := Color(0.78, 0.81, 0.86)
const TIMBER := Color(0.52, 0.36, 0.21)
const CANE := Color(0.82, 0.68, 0.4)

const FRONT := -PI * 0.5   # angle of the wearer's front on an upright loft
const HIP := 0.135         # pelvis height
const NECK := 0.312        # head pivot
const SHOULDER := Vector3(0.093, 0.29, 0.0)
const HAND := Vector3(0.027, -0.128, 0.03)   # grip, relative to the right shoulder

static var _cache := {}

# kind -> costume. cut: baju (tunic + trousers), vest (bare chest), sarong (tunic over a sarong), robe (long gown).
# rest: how the figure stands when idle. armed: the item only comes out for silat and fighting.
const COSTUMES := {
	"petani": {"cut": "baju", "top": ["ead9a8", "c9a86a", "9fb27a"], "bottom": ["7a5436", "4f6a5a", "8a4a38"], "hat": "terendak", "item": "hoe", "rest": "staff", "rolled": true},
	"petani_f": {"cut": "sarong", "top": ["e2705c", "3fa08c", "e8ac3c"], "bottom": ["7a2c48", "2f5488", "8a4420"], "hat": "selendang", "item": "basket", "rest": "hold", "lips": true},
	"nelayan": {"cut": "baju", "top": ["4f93b8", "6fb0a8", "e6e0cc"], "bottom": ["4a4238", "34506a", "5a4a3a"], "hat": "semutar", "item": "rod", "rest": "shoulder", "rolled": true, "open": true},
	"pemburu": {"cut": "baju", "top": ["4f7a3c", "7a7034", "3a7058"], "bottom": ["5a4028", "4a4030", "604a30"], "hat": "band", "item": "spear", "rest": "staff", "stubble": true},
	"pendekar": {"cut": "baju", "top": ["b0242a", "24407a", "1c6650"], "bottom": ["b0242a", "24407a", "1c6650"], "cloth": ["d9a02c", "b8322c", "c8862a"], "hat": "tanjak", "item": "keris", "armed": true, "rest": "proud"},
	"baba": {"cut": "robe", "top": ["2f62b0", "2f8468", "7a3f90"], "bottom": ["e8e0cc", "e8e0cc", "e8e0cc"], "hat": "cap", "item": "", "rest": "clasp"},
	"nyonya": {"cut": "sarong", "top": ["f58cb0", "4fc4b8", "f6c850"], "bottom": ["a82848", "28589a", "3f8040"], "hat": "bun", "item": "fan", "rest": "fan", "lips": true},
	"lanun": {"cut": "vest", "top": ["4a3a58", "7a2c24", "2c5450"], "bottom": ["34323c", "3c2e26", "26323c"], "cloth": ["c8302a", "d88a2a", "3a7a9a"], "hat": "bandana", "item": "parang", "rest": "ready"},
	"ming": {"cut": "robe", "top": ["b8342c", "2f7a56", "3a4f96"], "bottom": ["f0e8d4", "f0e8d4", "f0e8d4"], "hat": "gauze", "item": "", "rest": "clasp"},
	# heroes
	"awang": {"cut": "baju", "top": ["26232e"], "bottom": ["26232e"], "cloth": ["a01c28"], "hat": "tanjak", "item": "keris", "armed": true, "rest": "proud", "gold": true, "scale": 1.12},
	"timah": {"cut": "sarong", "top": ["2f9a80"], "bottom": ["8a2440"], "hat": "terendak", "item": "basket", "rest": "hold", "gold": true, "lips": true, "scale": 1.05},
	"jaafar": {"cut": "baju", "top": ["8a4a24"], "bottom": ["4a3826"], "hat": "pelt", "item": "spear", "rest": "staff", "gold": true, "scale": 1.1},
	"laksamana": {"cut": "baju", "top": ["2450b0"], "bottom": ["2450b0"], "cloth": ["a8182c"], "hat": "tanjak", "item": "keris", "armed": true, "rest": "proud", "gold": true, "scale": 1.16},
	"nakhoda": {"cut": "robe", "top": ["1f7a68"], "bottom": ["f2ead8"], "hat": "turban", "item": "chart", "rest": "hold", "gold": true, "scale": 1.1},
}

# ---------- sculpting helpers ----------

## Smooth body swept through rings of [y, z, half-width, half-depth] in the x = 0 plane, with cloth, paint and
## trims laid onto its surface. u runs 0..1 along the rings, a is the angle around (0 = +x).
class Loft:
	var g: Array
	var n: int
	var us := 1.6   # pattern scale for woven cloth
	var _u := -1.0
	var _c := Vector3.ZERO
	var _d := Vector3.ZERO
	var _up := Vector3.ZERO
	var _r := Vector2.ZERO
	var _rd := Vector2.ZERO

	func _init(rings: Array) -> void:
		g = rings
		n = rings.size()

	func _ctl(k: int) -> Vector4:
		var r: Array = g[clampi(k, 0, n - 1)]
		return Vector4(r[0], r[1], r[2], r[3])

	func _eval(u: float) -> Vector4:
		var f := clampf(u, 0.0, 1.0) * (n - 1)
		var k := mini(int(f), n - 2)
		var w := f - k
		var p0 := _ctl(k - 1)
		var p1 := _ctl(k)
		var p2 := _ctl(k + 1)
		var p3 := _ctl(k + 2)
		var r := (p1 * 2.0 + (p2 - p0) * w + (p0 * 2.0 - p1 * 5.0 + p2 * 4.0 - p3) * w * w + (p1 * 3.0 - p0 - p2 * 3.0 + p3) * w * w * w) * 0.5
		r.z = maxf(r.z, 0.0002)
		r.w = maxf(r.w, 0.0002)
		return r

	func _ring(u: float) -> void:
		if u == _u:
			return
		_u = u
		var p := _eval(u)
		var a := _eval(maxf(u - 0.012, 0.0))
		var b := _eval(minf(u + 0.012, 1.0))
		var du := minf(u + 0.012, 1.0) - maxf(u - 0.012, 0.0)
		_c = Vector3(0, p.x, p.y)
		_r = Vector2(p.z, p.w)
		_d = Vector3(0, b.x - a.x, b.y - a.y) / du
		_rd = Vector2(b.z - a.z, b.w - a.w) / du
		_up = _d.normalized().cross(Vector3.RIGHT)

	func at(u: float, a: float) -> Vector3:
		_ring(u)
		return _c + Vector3(_r.x * cos(a), 0, 0) + _up * (_r.y * sin(a))

	func pu(u: float, a: float) -> Vector3:
		_ring(u)
		return _d + Vector3(_rd.x * cos(a), 0, 0) + _up * (_rd.y * sin(a))

	func pa(u: float, a: float) -> Vector3:
		_ring(u)
		return Vector3(-_r.x * sin(a), 0, 0) + _up * (_r.y * cos(a))

	func normal(u: float, a: float) -> Vector3:
		if u > 0.999 or u < 0.001:   # closed ends face along the spine
			_ring(u)
			if _r.x < 0.006:
				return _d.normalized() * (1.0 if u > 0.5 else -1.0)
		var v := pa(u, a).cross(pu(u, a))
		return v.normalized() if v.length() > 0.0000001 else _d.normalized() * (1.0 if u > 0.5 else -1.0)

	## u at which the surface at angle a reaches height y (upright lofts only).
	func uy(y: float, a := 0.0) -> float:
		var lo := 0.0
		var hi := 1.0
		for k in 12:
			var m := (lo + hi) * 0.5
			if at(m, a).y < y:
				lo = m
			else:
				hi = m
		return (lo + hi) * 0.5

	static func _vert(b: MB, p: Vector3, nn: Vector3, col: Color, uv: Vector2, mat: float, shade: float) -> void:
		var q := b.solid
		q.v.append(b.base * p)
		q.n.append((b.base.basis * nn).normalized())
		q.c.append(b._shaded(col, 1.0 - shade * (0.5 - nn.y * 0.5)))
		q.uv.append(uv)
		q.uv2.append(Vector2(mat, 0))

	static func _tri(b: MB, i: int, j: int, k: int) -> void:
		var v := b.solid.v
		if v[i].distance_squared_to(v[j]) > 1e-7 and v[j].distance_squared_to(v[k]) > 1e-7 and v[i].distance_squared_to(v[k]) > 1e-7:
			b._face(b.solid, i, j, k)

	## The whole surface. under tints everything facing down (pale bellies).
	func skin(b: MB, seg: int, rings: int, col: Color, mat := MB.COL, under := Color(-1, 0, 0), u0 := 0.0, u1 := 1.0, shade := 0.24) -> Loft:
		var i0 := b.solid.v.size()
		for k in rings + 1:
			var u := lerpf(u0, u1, float(k) / rings)
			for s in seg + 1:
				var a := TAU * s / seg
				var nn := normal(u, a)
				var c := col
				if under.r >= 0.0:
					c = col.lerp(under, smoothstep(0.05, 0.6, -nn.y))
				var p := at(u, a)
				_vert(b, p, nn, c, Vector2(a * _r.x, _c.length()) * us, mat, shade)
		for k in rings:
			for s in seg:
				var j := i0 + k * (seg + 1) + s
				_tri(b, j, j + seg + 2, j + 1)
				_tri(b, j, j + seg + 1, j + seg + 2)
		return self

	## Layer of cloth or hair lying on the surface between angles a0..a1, from edge lo to edge hi
	## (each a number or a function of the angle). The rim turns in so the layer looks thick.
	func shell(b: MB, a0: float, a1: float, lo: Variant, hi: Variant, off: float, seg: int, rings: int, col: Color, mat := MB.COL, flare := 0.0, shade := 0.24) -> Loft:
		var i0 := b.solid.v.size()
		var rows := rings + (3 if hi is Callable or float(hi) < 0.999 else 2)   # an open upper edge is turned in too
		var uls := PackedFloat32Array()   # the two edges, per column
		var uhs := PackedFloat32Array()
		for s in seg + 1:
			var a := lerpf(a0, a1, float(s) / seg)
			uls.append((lo as Callable).call(a) if lo is Callable else float(lo))
			uhs.append((hi as Callable).call(a) if hi is Callable else float(hi))
		for k in rows:
			var w := clampf(float(k - 1) / rings, 0.0, 1.0)
			for s in seg + 1:
				var a := lerpf(a0, a1, float(s) / seg)
				var u := lerpf(uls[s], uhs[s], w)
				var nn := normal(u, a)
				var o := -0.002 if k == 0 or k == rings + 2 else off + flare * (1.0 - w)
				var side_edge := a1 - a0 < TAU - 0.01 and (s == 0 or s == seg)
				if side_edge:
					o = minf(o, off * 0.25)
				_vert(b, at(u, a) + nn * o, nn, col.darkened(0.25) if k == 0 else col, Vector2(a * 0.11, _c.y) * us, mat, shade)
		for k in rows - 1:
			for s in seg:
				var j := i0 + k * (seg + 1) + s
				_tri(b, j, j + seg + 2, j + 1)
				_tri(b, j, j + seg + 1, j + seg + 2)
		return self

	func _off(u: float, a: float, d: Vector2, off: float) -> Vector3:
		var u2 := clampf(u + d.y / maxf(pu(u, a).length(), 0.01), 0.0, 1.0)
		var a2 := a + d.x / maxf(pa(u, a).length(), 0.01)
		return at(u2, a2) + normal(u2, a2) * off

	## Painted oval (eyes, blush, spots, buttons), centred at u, a; sizes in world units.
	func dot(b: MB, u: float, a: float, rx: float, ry: float, col: Color, off := 0.004, seg := 8, mat := MB.COL, dome := 0.0) -> Loft:
		var nn := normal(u, a)
		var i0 := b.solid.v.size()
		_vert(b, at(u, a) + nn * (off + dome), nn, col, Vector2.ZERO, mat, 0.0)
		for s in seg:
			var t := TAU * s / seg
			var o := (nn + (pa(u, a).normalized() * cos(t) + pu(u, a).normalized() * sin(t)) * (0.5 if dome > 0.0 else 0.0)).normalized()
			_vert(b, _off(u, a, Vector2(cos(t) * rx, sin(t) * ry), off), o, col, Vector2(cos(t) * rx, sin(t) * ry), mat, 0.0)
		for s in seg:
			_tri(b, i0, i0 + 1 + s, i0 + 1 + (s + 1) % seg)
		return self

	## Painted brush stroke through offsets (across, along) around u, a: brows, smiles, seams, tiger stripes.
	func line(b: MB, u: float, a: float, pts: Array, w: float, col: Color, off := 0.004, taper := 0.3, mat := MB.COL) -> Loft:
		var i0 := b.solid.v.size()
		var m := pts.size()
		for k in m:
			var p: Vector2 = pts[k]
			var t: Vector2 = ((pts[mini(k + 1, m - 1)] as Vector2) - (pts[maxi(k - 1, 0)] as Vector2)).normalized()
			var ww := w * 0.5 * lerpf(taper, 1.0, sin(PI * k / (m - 1)))
			for sg: float in [-1.0, 1.0]:
				_vert(b, _off(u, a, p + Vector2(-t.y, t.x) * ww * sg, off), normal(u, a), col, Vector2(float(k) * 0.03, sg * ww), mat, 0.0)
		for k in m - 1:
			_tri(b, i0 + k * 2, i0 + k * 2 + 1, i0 + k * 2 + 3)
			_tri(b, i0 + k * 2, i0 + k * 2 + 3, i0 + k * 2 + 2)
		return self

	## Stripe following the surface around the body at u from angle a0 to a1.
	func band(b: MB, u: float, a0: float, a1: float, w: float, col: Color, off := 0.005, taper := 0.15, mat := MB.COL, seg := 5, slant := 0.0) -> Loft:
		var i0 := b.solid.v.size()
		for k in seg + 1:
			var f := float(k) / seg
			var a := lerpf(a0, a1, f)
			var uu := u + slant * (f - 0.5)
			var hw := w * 0.5 * lerpf(taper, 1.0, sin(PI * f)) if taper < 1.0 else w * 0.5
			for sg: float in [-1.0, 1.0]:
				_vert(b, _off(uu, a, Vector2(0, hw * sg), off), normal(uu, a), col, Vector2(a * 0.11, sg * hw) * us, mat, 0.12)
		for k in seg:
			_tri(b, i0 + k * 2, i0 + k * 2 + 1, i0 + k * 2 + 3)
			_tri(b, i0 + k * 2, i0 + k * 2 + 3, i0 + k * 2 + 2)
		return self

## Bar through points with its own radius (and optionally colour) at every point: limbs, sleeves, horns, tails.
static func _limb(b: MB, pts: Array, rad: Array, col: Variant, mat := MB.COL, seg := 6, shade := 0.22) -> void:
	var m := pts.size()
	var whole: Vector3 = ((pts[m - 1] as Vector3) - (pts[0] as Vector3)).normalized()
	var ref := Vector3.BACK if absf(whole.z) < 0.8 else Vector3.UP
	var i0 := b.solid.v.size()
	for k in m:
		var tg: Vector3 = ((pts[mini(k + 1, m - 1)] as Vector3) - (pts[maxi(k - 1, 0)] as Vector3)).normalized()
		var x := tg.cross(ref).normalized()
		var y := tg.cross(x).normalized()
		var c: Color = (col as Array)[k] if col is Array else col
		var slope := (float(rad[mini(k + 1, m - 1)]) - float(rad[maxi(k - 1, 0)])) / maxf((pts[mini(k + 1, m - 1)] as Vector3).distance_to(pts[maxi(k - 1, 0)]), 0.004)
		for s in seg + 1:
			var a := TAU * s / seg
			var o := x * cos(a) + y * sin(a)
			Loft._vert(b, (pts[k] as Vector3) + o * float(rad[k]), (o - tg * clampf(slope, -3.0, 3.0)).normalized(), c, Vector2(a * 0.03, 0.03 * k), mat, shade)
	for k in m - 1:
		for s in seg:
			var j := i0 + k * (seg + 1) + s
			Loft._tri(b, j, j + seg + 2, j + 1)
			Loft._tri(b, j, j + seg + 1, j + seg + 2)

## Ellipsoid without wasted triangles at its poles (same arguments as MB.sph).
static func _ball(b: MB, r: float, x: float, y: float, z: float, col: Color, mat := MB.COL, sc := Vector3.ONE, seg := 8, rings := 5, _rough := 0.0, _seed := 0, shade := 0.24) -> void:
	var i0 := b.solid.v.size()
	for ri in rings + 1:
		var ph := PI * ri / rings
		for s in seg + 1:
			var a := TAU * s / seg
			var dir := Vector3(cos(a) * sin(ph), cos(ph), sin(a) * sin(ph))
			Loft._vert(b, Vector3(x, y, z) + dir * sc * r, (dir / sc).normalized(), col, Vector2(a * r, ph * r * 0.5), mat, shade)
	for ri in rings:
		for s in seg:
			var j := i0 + ri * (seg + 1) + s
			if ri > 0:
				b._face(b.solid, j, j + seg + 2, j + 1)
			if ri < rings - 1:
				b._face(b.solid, j, j + seg + 1, j + seg + 2)

## Shrinks the pattern of everything added since vertex i0 (weaves are drawn for houses, not hats).
static func _fine(b: MB, i0: int, k: float) -> void:
	for i in range(i0, b.solid.uv.size()):
		b.solid.uv[i] *= k

## Places the following primitives with a full rotation (Euler) at a point.
static func _turn(b: MB, p: Vector3, rot := Vector3.ZERO, s := Vector3.ONE) -> void:
	b.base = Transform3D(Basis.from_euler(rot) * Basis.from_scale(s), p)

## 1 facing front, 0 at the back of the head.
static func _facing(a: float) -> float:
	return 0.5 + 0.5 * cos(a - FRONT)

# ---------- people: heads ----------

static func _head_loft() -> Loft:
	return Loft.new([[-0.03, -0.004, 0.034, 0.034], [0.012, 0.004, 0.05, 0.05], [0.028, 0.012, 0.096, 0.094], [0.062, 0.008, 0.135, 0.127], [0.105, 0.002, 0.152, 0.14],
		[0.152, -0.002, 0.151, 0.142], [0.2, -0.005, 0.136, 0.13], [0.24, -0.007, 0.104, 0.1], [0.265, -0.008, 0.058, 0.056], [0.274, -0.008, 0.0002, 0.0002]])

static func _face(h: MB, hl: Loft, cs: Dictionary, skin: Color, kind: String) -> void:
	var lips: bool = cs.get("lips", false)
	var hair := Color(0.42, 0.38, 0.36) if kind == "timah" else HAIR
	var ue := hl.uy(0.112, FRONT)
	for s: float in [-1.0, 1.0]:
		var a := FRONT + s * 0.43
		# eye: white, dark iris, sparkle, upper lash line
		hl.dot(h, ue, a, 0.0245, 0.0285, Color(0.98, 0.96, 0.92), 0.004, 9)
		hl.dot(h, ue - 0.003, a - s * 0.02, 0.0195, 0.0255, Color(0.17, 0.09, 0.06), 0.0055, 9)
		hl.dot(h, ue + 0.015, a - 0.045, 0.0075, 0.0085, Color.WHITE, 0.007, 5)
		var lash: Array = [Vector2(-0.025, 0.013), Vector2(-0.012, 0.0275), Vector2(0.01, 0.0285), Vector2(0.027, 0.014)] if s > 0.0 else [Vector2(-0.027, 0.014), Vector2(-0.01, 0.0285), Vector2(0.012, 0.0275), Vector2(0.025, 0.013)]
		if lips:
			lash.insert(4 if s > 0.0 else 0, Vector2(s * 0.036, 0.019))
		hl.line(h, ue, a, lash, 0.0085, INK, 0.0065, 0.5)
		# brow: stern on fighters, soft on everybody else
		var stern := 0.007 if cs.get("rest", "") in ["proud", "ready"] else -0.003
		hl.line(h, ue, a, [Vector2(-0.024, 0.044 + s * stern), Vector2(0.0, 0.0475), Vector2(0.024, 0.044 - s * -stern)], 0.007 if lips else 0.0115, hair, 0.0045, 0.45)
		# blush
		hl.dot(h, hl.uy(0.079, FRONT), FRONT + s * 0.66, 0.0235, 0.0145, skin.lerp(Color(1.0, 0.36, 0.32), 0.55), 0.0045, 8)
	# nose, mouth
	var nz := hl.at(hl.uy(0.086, FRONT), FRONT)
	_ball(h, 0.0125, 0, nz.y, nz.z, skin.lerp(Color(0.85, 0.4, 0.3), 0.12), MB.COL, Vector3(1.1, 0.8, 0.8), 6, 4, 0.0, 0, 0.1)
	var um := hl.uy(0.058, FRONT)
	if lips:
		hl.dot(h, um, FRONT, 0.0135, 0.0075, Color(0.82, 0.2, 0.24), 0.0045, 7)
	else:
		hl.line(h, um, FRONT, [Vector2(-0.02, 0.005), Vector2(-0.009, -0.003), Vector2(0.009, -0.003), Vector2(0.02, 0.005)], 0.0075, Color(0.5, 0.17, 0.14), 0.0045, 0.5)
	# whiskers
	if kind in ["laksamana", "awang", "ming", "nakhoda", "jaafar"]:
		for s: float in [-1.0, 1.0]:
			hl.line(h, um, FRONT, [Vector2(s * 0.002, 0.0145), Vector2(s * 0.018, 0.0135), Vector2(s * 0.036, 0.002 if kind != "awang" else 0.02)], 0.0125, hair, 0.006, 0.35)
	if kind in ["nakhoda", "jaafar"]:   # full beard
		var lo := func(a: float) -> float: return hl.uy(lerpf(0.05, 0.03, smoothstep(0.75, 1.0, _facing(a))), a)
		var hi := func(a: float) -> float: return hl.uy(lerpf(0.112, 0.05, smoothstep(0.66, 0.9, _facing(a))), a)
		hl.shell(h, FRONT - 1.35, FRONT + 1.35, lo, hi, 0.011, 10, 3, hair)
		var chin := 0.05 if kind == "nakhoda" else 0.03
		_limb(h, [Vector3(0, 0.05, 0.104), Vector3(0, 0.028, 0.114), Vector3(0, 0.03 - chin, 0.108)], [0.03, 0.032, 0.003], hair, MB.COL, 6)
	elif kind in ["ming", "laksamana"]:   # goatee
		_limb(h, [Vector3(0, 0.042, 0.112), Vector3(0, 0.025, 0.116), Vector3(0, -0.012 if kind == "ming" else 0.006, 0.115)], [0.012, 0.014, 0.002], hair, MB.COL, 5)
	elif cs.get("stubble", false):
		hl.dot(h, hl.uy(0.036, FRONT), FRONT, 0.015, 0.008, hair, 0.004, 6)

static func _ears(h: MB, skin: Color, ring := false) -> void:
	for s: float in [-1.0, 1.0]:
		_ball(h, 0.026, s * 0.15, 0.096, -0.006, skin, MB.COL, Vector3(0.5, 1.0, 0.8), 6, 4, 0.0, 0, 0.15)
		if ring:
			_ball(h, 0.0095, s * 0.158, 0.066, 0.0, GOLD, MB.GOLD, Vector3.ONE, 5, 3)

## Hair cap with a hairline at height front over the brow and nape at the back.
static func _hair(h: MB, hl: Loft, front := 0.176, nape := 0.045, col := HAIR, off := 0.012, hidden := false) -> void:
	var line := func(a: float) -> float:
		var f := _facing(a)
		var y := lerpf(nape, 0.11, smoothstep(0.2, 0.5, f))
		return hl.uy(lerpf(y, front, smoothstep(0.5, 0.82, f)), a)
	hl.shell(h, 0.0, TAU, line, hl.uy(0.215) if hidden else 1.0, off, 14, 2 if hidden else 3, col)

## Lighter combed strands over an uncovered head of hair, drawn up towards the crown.
static func _strands(h: MB, hl: Loft, y: float, off: float) -> void:
	for k in 5:
		var a := FRONT + (k - 2) * 0.5
		hl.line(h, hl.uy(y, a), a, [Vector2(0, -0.012), Vector2(-(k - 2) * 0.004, 0.02), Vector2(-(k - 2) * 0.011, 0.048)], 0.0085, Color(0.33, 0.25, 0.24), off, 0.15)

## Flat pointed fold of cloth standing up from p: the peaks of a tanjak.
static func _fold(h: MB, p: Vector3, rot: Vector3, w: float, ht: float, curl: float, col: Color, mat: float, edge: Color) -> void:
	_turn(h, p, rot)
	var fl := Loft.new([[0.0, -0.02, w, 0.052], [ht * 0.35, -0.012 + curl * 0.12, w * 0.92, 0.042], [ht * 0.7, curl * 0.45, w * 0.55, 0.024], [ht, curl, 0.003, 0.004]])
	fl.skin(h, 6, 4, col, mat)
	h.tube(PackedVector3Array([fl.at(0.02, 0.0), fl.at(0.35, 0.0), fl.at(0.7, 0.0), fl.at(1.0, 0.0)]), 0.0055, edge, MB.GOLD, 3, 0.004, 0.1, false)
	h.reset()

static func _headgear(h: MB, hl: Loft, cs: Dictionary, kind: String, top: Color, cloth: Color, skin: Color) -> void:
	var gold: bool = cs.get("gold", false)
	match cs["hat"]:
		"terendak":   # wide conical straw hat
			_ears(h, skin, gold)
			_hair(h, hl, 0.176, 0.045, Color(0.42, 0.38, 0.36) if gold else HAIR, 0.012, true)
			if gold:   # Mak Timah keeps her grey hair in a bun
				_ball(h, 0.05, 0, 0.07, -0.158, Color(0.42, 0.38, 0.36), MB.COL, Vector3.ONE, 8, 5)
			_turn(h, Vector3(0, 0.178, -0.012), Vector3(-0.1, 0, 0))
			var r := 0.225
			h.lathe(PackedVector2Array([Vector2(0.12, 0.012), Vector2(r - 0.004, -0.012), Vector2(r, 0.0)]), 0, 0, 0, CANE.darkened(0.35), MB.COL, 14)
			var v0 := h.solid.v.size()
			h.lathe(PackedVector2Array([Vector2(r, 0.0), Vector2(0.165, 0.038), Vector2(0.105, 0.082), Vector2(0.045, 0.13), Vector2(0.003, 0.158)]), 0, 0, 0, CANE.lightened(0.12), MB.PANDAN, 14)
			_fine(h, v0, 1.7)
			h.lathe(PackedVector2Array([Vector2(0.17, 0.0375), Vector2(0.15, 0.0545)]), 0, 0, 0, GOLD if gold else Color(0.72, 0.24, 0.16), MB.GOLD if gold else MB.COL, 14)
			_ball(h, 0.016, 0, 0.158, 0, Color(0.72, 0.24, 0.16), MB.COL, Vector3.ONE, 6, 4)
			h.reset()
			for s: float in [-1.0, 1.0]:   # chin cord
				h.tube(PackedVector3Array([Vector3(s * 0.156, 0.18, 0.02), Vector3(s * 0.146, 0.08, 0.05), Vector3(s * 0.06, 0.018, 0.092)]), 0.0045, Color(0.72, 0.24, 0.16), MB.COL, 3, -1.0, 0.1, false)
		"selendang":   # shawl draped over the hair and shoulders
			hl.shell(h, FRONT - 0.85, FRONT + 0.85, hl.uy(0.168), hl.uy(0.222), 0.006, 6, 1, HAIR)
			var sc := top.lerp(Color(1, 0.96, 0.86), 0.62)
			var rim := func(a: float) -> float:
				return hl.uy(lerpf(0.01, 0.202, smoothstep(0.62, 0.86, _facing(a))), a)
			hl.shell(h, 0.0, TAU, rim, 1.0, 0.019, 16, 4, sc, MB.CLOTH, 0.004)
			hl.shell(h, 0.0, TAU, rim, func(a: float) -> float: return float(rim.call(a)) + 0.045, 0.0225, 16, 1, top.lightened(0.1))
			_turn(h, Vector3(0, 0.0, -0.09), Vector3(0.12, 0, 0))   # tail of the shawl down the back
			Loft.new([[-0.125, -0.02, 0.066, 0.008], [-0.06, -0.012, 0.075, 0.014], [0.0, -0.01, 0.085, 0.02], [0.05, -0.02, 0.09, 0.02]]).skin(h, 8, 4, sc, MB.CLOTH)
			h.reset()
		"semutar":   # cotton cloth wound round the brow
			_ears(h, skin)
			_hair(h, hl, 0.18)
			var cl := cloth
			hl.shell(h, 0.0, TAU, hl.uy(0.168), hl.uy(0.232), 0.02, 12, 1, cl.darkened(0.12))
			for k in 2:
				h.torus(0.143 - k * 0.012, 0.0255, 0, 0.187 + k * 0.029, -0.006, cl if k == 0 else cl.darkened(0.08), MB.CLOTH, 12, 5, Vector3(0.12 - k * 0.3, 0, 0.1 - k * 0.2))
			_ball(h, 0.03, 0.09, 0.2, -0.125, cl, MB.COL, Vector3.ONE, 6, 4)
			_limb(h, [Vector3(0.09, 0.2, -0.13), Vector3(0.12, 0.155, -0.15), Vector3(0.115, 0.1, -0.16)], [0.012, 0.022, 0.006], cl, MB.COL, 5)
			_limb(h, [Vector3(0.09, 0.2, -0.13), Vector3(0.075, 0.15, -0.165), Vector3(0.06, 0.115, -0.165)], [0.012, 0.018, 0.005], cl.darkened(0.08), MB.COL, 5)
		"band":   # head band, top-knot and a hornbill feather
			_ears(h, skin)
			_hair(h, hl, 0.182)
			hl.shell(h, 0.0, TAU, hl.uy(0.17), hl.uy(0.198), 0.0185, 16, 1, Color(0.82, 0.24, 0.16), MB.CLOTH)
			_strands(h, hl, 0.215, 0.0155)
			_ball(h, 0.046, 0, 0.293, -0.03, HAIR, MB.COL, Vector3(1, 0.95, 1), 7, 4)
			h.torus(0.027, 0.01, 0, 0.262, -0.026, Color(0.82, 0.24, 0.16), MB.COL, 7, 3)
			_turn(h, Vector3(-0.118, 0.19, -0.08), Vector3(-0.35, 0, 0.3))
			Loft.new([[0.0, 0.0, 0.004, 0.004], [0.05, 0.0, 0.006, 0.018], [0.12, -0.006, 0.006, 0.02], [0.165, -0.016, 0.002, 0.003]]).skin(h, 4, 5, Color(0.97, 0.95, 0.9))
			h.box(0.0135, 0.022, 0.044, 0, 0.082, -0.002, INK)
			h.reset()
		"pelt":   # tiger-head hood with ears, brow stripes and fangs
			_hair(h, hl, 0.17, 0.1, HAIR, 0.012, true)
			var fur := MB.C("ee9428")
			var hood := func(a: float) -> float:
				return hl.uy(lerpf(0.012, 0.19, smoothstep(0.56, 0.84, _facing(a))), a)
			hl.shell(h, 0.0, TAU, hood, 1.0, 0.03, 18, 5, fur, MB.COL, 0.006)
			hl.shell(h, 0.0, TAU, hood, func(a: float) -> float: return float(hood.call(a)) + 0.035, 0.034, 18, 1, Color(0.99, 0.93, 0.8))
			for s: float in [-1.0, 1.0]:
				_ball(h, 0.042, s * 0.098, 0.268, -0.022, fur, MB.COL, Vector3(1, 1, 0.5), 8, 5)
				_ball(h, 0.026, s * 0.1, 0.266, -0.006, Color(0.35, 0.2, 0.16), MB.COL, Vector3(1, 1, 0.45), 6, 4)
				hl.band(h, 0.8, FRONT + s * 0.65, FRONT + s * 1.6, 0.02, INK, 0.036, 0.1, MB.COL, 4)
				hl.band(h, 0.66, FRONT + s * 1.05, FRONT + s * 1.9, 0.022, INK, 0.037, 0.1, MB.COL, 4)
				hl.band(h, 0.5, FRONT + s * 1.4, FRONT + s * 2.2, 0.022, INK, 0.036, 0.1, MB.COL, 4)
				h.cyl(0.011, 0.001, 0.034, s * 0.05, 0.166, 0.158, Color(0.99, 0.97, 0.9), MB.COL, 5)
			for k in 3:
				hl.line(h, 0.76 + k * 0.05, FRONT, [Vector2(-0.034 + k * 0.006, 0.006), Vector2(0, -0.004), Vector2(0.034 - k * 0.006, 0.006)], 0.0115, INK, 0.037, 0.2)
		"tanjak":   # folded headcloth of rank with a swept peak
			_ears(h, skin)
			_hair(h, hl, 0.172, 0.045, HAIR, 0.012, true)
			var tc := cloth if kind == "laksamana" else (MB.C("2c2834") if kind == "awang" else top.darkened(0.12))
			var edge := GOLD
			var mt := MB.SONGKET
			var brim := func(a: float) -> float: return hl.uy(0.166 + 0.014 * _facing(a) + 0.008 * sin(a), a)
			hl.shell(h, 0.0, TAU, brim, 1.0, 0.019, 14, 3, tc.darkened(0.12), MB.COL, 0.004)
			hl.shell(h, 0.0, TAU, brim, func(a: float) -> float: return float(brim.call(a)) + 0.075, 0.029, 14, 1, tc, mt, 0.002)
			hl.shell(h, 0.0, TAU, brim, func(a: float) -> float: return float(brim.call(a)) + 0.022, 0.035, 14, 1, edge, MB.GOLD)
			var tall := 1.25 if kind == "laksamana" else (1.1 if kind == "awang" else 1.0)
			_fold(h, Vector3(0.045, 0.195, 0.062), Vector3(-0.26, 0.35, -0.42), 0.105, 0.19 * tall, -0.045, tc, mt, edge)
			_fold(h, Vector3(-0.05, 0.195, 0.088), Vector3(-0.3, -0.25, 0.12), 0.09, 0.15 * tall, -0.03, tc.lightened(0.08), mt, edge)
			_fold(h, Vector3(0.022, 0.2, 0.012), Vector3(-0.3, 0.2, -0.3), 0.09, 0.15 * tall, -0.03, tc.darkened(0.12), mt, edge)
			_limb(h, [Vector3(0.0, 0.18, -0.15), Vector3(0.03, 0.13, -0.185), Vector3(0.04, 0.075, -0.18)], [0.012, 0.024, 0.006], tc, MB.COL, 5)   # knot tails
			_limb(h, [Vector3(0.0, 0.18, -0.15), Vector3(-0.03, 0.14, -0.18), Vector3(-0.045, 0.1, -0.175)], [0.012, 0.02, 0.005], tc.darkened(0.1), MB.COL, 5)
			if gold:   # jewelled brooch
				var bp := hl.at(hl.uy(0.19, FRONT), FRONT)
				_ball(h, 0.02, 0, bp.y, bp.z + 0.032, GOLD, MB.GOLD, Vector3(1, 1.2, 0.5), 8, 4)
				_ball(h, 0.011, 0, bp.y, bp.z + 0.041, Color(0.85, 0.1, 0.16) if kind == "laksamana" else Color(0.15, 0.7, 0.5), MB.GLAZE, Vector3(1, 1.2, 0.6), 6, 4)
		"cap":   # black silk skullcap with a coral bead
			_ears(h, skin)
			_hair(h, hl, 0.172, 0.045, HAIR, 0.012, true)
			h.lathe(PackedVector2Array([Vector2(0.157, 0.172), Vector2(0.158, 0.2), Vector2(0.142, 0.245), Vector2(0.1, 0.283), Vector2(0.05, 0.3), Vector2(0.003, 0.305)]), 0, 0, -0.006, Color(0.17, 0.16, 0.21), MB.COL, 16)
			h.lathe(PackedVector2Array([Vector2(0.161, 0.17), Vector2(0.162, 0.196), Vector2(0.158, 0.198)]), 0, 0, -0.006, top.darkened(0.1), MB.COL, 16)
			_ball(h, 0.021, 0, 0.317, -0.006, Color(0.88, 0.2, 0.14), MB.GLAZE, Vector3.ONE, 7, 5)
			_ball(h, 0.013, 0, 0.184, 0.156, Color(0.35, 0.78, 0.55), MB.GLAZE, Vector3(1, 1, 0.6), 6, 4)
		"gauze":   # Ming black gauze hat with its two long wings
			_ears(h, skin)
			_hair(h, hl, 0.172, 0.045, HAIR, 0.012, true)
			var bk := Color(0.15, 0.14, 0.18)
			h.lathe(PackedVector2Array([Vector2(0.158, 0.17), Vector2(0.159, 0.215), Vector2(0.15, 0.24), Vector2(0.112, 0.27), Vector2(0.04, 0.29)]), 0, 0, -0.006, bk, MB.COL, 16)
			_turn(h, Vector3(0, 0.225, -0.058), Vector3(-0.1, 0, 0))
			Loft.new([[0.0, 0, 0.108, 0.075], [0.06, 0, 0.105, 0.07], [0.1, 0, 0.08, 0.052], [0.112, 0, 0.001, 0.001]]).skin(h, 10, 4, bk.lightened(0.05))
			h.reset()
			h.lathe(PackedVector2Array([Vector2(0.1615, 0.17), Vector2(0.1625, 0.186), Vector2(0.159, 0.188)]), 0, 0, -0.006, GOLD, MB.GOLD, 16)
			for s: float in [-1.0, 1.0]:
				_turn(h, Vector3(s * 0.12, 0.225, -0.115), Vector3(0, s * 0.12, -s * (PI * 0.5 - 0.08)))
				Loft.new([[0.0, 0, 0.007, 0.007], [0.05, 0, 0.011, 0.009], [0.09, 0, 0.032, 0.008], [0.14, 0, 0.034, 0.008], [0.168, 0, 0.004, 0.004]]).skin(h, 6, 6, bk.lightened(0.06))
				h.reset()
			_ball(h, 0.014, 0, 0.215, 0.153, Color(0.35, 0.78, 0.55), MB.GLAZE, Vector3(1.2, 1, 0.6), 6, 4)
		"bun":   # sanggul with gold hairpins and flowers
			_ears(h, skin, true)
			_hair(h, hl, 0.18, 0.04, HAIR, 0.016)
			_strands(h, hl, 0.205, 0.0195)
			_ball(h, 0.075, 0, 0.278, -0.058, HAIR, MB.COL, Vector3(1.1, 0.8, 1.0), 9, 5)
			h.torus(0.058, 0.0125, 0, 0.246, -0.054, Color(0.99, 0.95, 0.88), MB.COL, 10, 3, Vector3(-0.15, 0, 0))   # jasmine garland
			for k in 5:   # fan of gold hairpins
				var f := (k - 2) * 0.42
				var tip := Vector3(sin(f) * 0.118, 0.278 + cos(f) * 0.092, -0.052)
				h.tube(PackedVector3Array([Vector3(0, 0.285, -0.055), tip]), 0.004, GOLD, MB.GOLD, 3, -1.0, 0.1, false)
				_ball(h, 0.0125, tip.x, tip.y, tip.z, GOLD, MB.GOLD, Vector3.ONE, 5, 3)
			for k in 5:   # hibiscus behind the ear
				var f := TAU * k / 5.0
				_ball(h, 0.0165, 0.142 + cos(f) * 0.006, 0.175 + sin(f) * 0.0185, 0.054 + cos(f) * 0.0165, Color(0.96, 0.22, 0.3), MB.COL, Vector3(0.6, 1, 1), 5, 3)
			_ball(h, 0.0105, 0.152, 0.175, 0.056, GOLD, MB.GOLD, Vector3.ONE, 5, 3)
		"bandana":
			_ears(h, skin)
			_hair(h, hl, 0.16, 0.055, HAIR, 0.012, true)
			for s: float in [-1.0, 1.0]:
				h.torus(0.017, 0.0045, s * 0.158, 0.057, 0.0, GOLD, MB.GOLD, 8, 4, Vector3(0, 0, PI * 0.5))
			var rim := func(a: float) -> float: return hl.uy(lerpf(0.125, 0.172, smoothstep(0.2, 0.8, _facing(a))), a)
			hl.shell(h, 0.0, TAU, rim, 1.0, 0.021, 16, 4, cloth, MB.COL, 0.003)
			for k in 7:   # white dots on the cloth
				hl.dot(h, 0.72 + 0.1 * (k % 2), FRONT + (k - 3) * 0.52, 0.0125, 0.0125, Color(1, 0.94, 0.84), 0.0255, 6)
			_ball(h, 0.026, 0.055, 0.145, -0.155, cloth, MB.COL, Vector3.ONE, 6, 4)
			_limb(h, [Vector3(0.055, 0.145, -0.16), Vector3(0.1, 0.1, -0.19), Vector3(0.11, 0.035, -0.185)], [0.01, 0.026, 0.004], cloth, MB.COL, 5)
			_limb(h, [Vector3(0.055, 0.145, -0.16), Vector3(0.045, 0.09, -0.195), Vector3(0.03, 0.04, -0.19)], [0.01, 0.022, 0.004], cloth.darkened(0.12), MB.COL, 5)
			# eye patch and scar: one dashing rogue
			var ue := hl.uy(0.112, FRONT)
			hl.dot(h, ue, FRONT - 0.43, 0.031, 0.032, Color(0.14, 0.12, 0.14), 0.0085, 8)
			hl.line(h, ue, FRONT - 0.43, [Vector2(-0.06, 0.06), Vector2(0, 0.012), Vector2(0.07, 0.062)], 0.008, Color(0.14, 0.12, 0.14), 0.0075, 1.0)
		"turban":   # sea-captain's wound turban with jewel and plume
			_ears(h, skin, true)
			_hair(h, hl, 0.172, 0.045, HAIR, 0.012, true)
			var tc := Color(0.98, 0.95, 0.88)
			hl.shell(h, 0.0, TAU, hl.uy(0.18), 1.0, 0.024, 12, 3, tc.darkened(0.12))
			for k in 3:
				h.torus(0.133 - k * 0.026, 0.037 - k * 0.002, 0, 0.196 + k * 0.034, -0.008, tc.darkened(0.05 * (k % 2)), MB.COL, 14 - k, 5, Vector3(0.1 - k * 0.12, 0, 0.16 * (1.0 if k % 2 == 0 else -1.0)))
			_ball(h, 0.066, 0, 0.292, -0.012, top.lightened(0.05), MB.COL, Vector3(1, 0.75, 1), 9, 5)
			h.torus(0.16, 0.0085, 0, 0.212, -0.006, GOLD, MB.GOLD, 14, 3, Vector3(0.08, 0, 0.16))
			_ball(h, 0.025, 0, 0.222, 0.158, GOLD, MB.GOLD, Vector3(1, 1.2, 0.5), 8, 4)
			_ball(h, 0.014, 0, 0.222, 0.169, Color(0.85, 0.12, 0.18), MB.GLAZE, Vector3(1, 1.2, 0.6), 6, 4)
			_turn(h, Vector3(0, 0.24, 0.148), Vector3(-0.2, 0, 0))
			Loft.new([[0.0, 0.0, 0.005, 0.005], [0.05, 0.0, 0.02, 0.008], [0.11, -0.012, 0.022, 0.008], [0.145, -0.04, 0.003, 0.004]]).skin(h, 6, 5, Color(0.9, 0.24, 0.2))
			h.reset()

# ---------- people: bodies ----------

static func _belt(b: MB, l: Loft, y0: float, y1: float, col: Color, off := 0.012, mat := MB.COL, seg := 12) -> void:
	l.shell(b, 0.0, TAU, l.uy(y0), l.uy(y1), off, seg, 1, col, mat)

## Tunic seams: neck band, front opening with buttons.
static func _placket(b: MB, l: Loft, y0: float, y1: float, col: Color, w: float, btn: Color, count: int, off := 0.005) -> void:
	var pts: Array = []
	var um := l.uy((y0 + y1) * 0.5, FRONT)
	for k in 4:
		pts.append(Vector2(0, lerpf(y0, y1, k / 3.0) - (y0 + y1) * 0.5))
	l.line(b, um, FRONT, pts, w, col, off, 1.0)
	for k in count:
		l.dot(b, l.uy(lerpf(y0, y1, (k + 0.5) / count), FRONT), FRONT, 0.0085, 0.0085, btn, off + 0.003, 6, MB.GOLD, 0.004)

## Keris worn in the front of the samping: carved hilt, boat-shaped sampir and sheath.
static func _sheathed_keris(b: MB, rich: bool) -> void:
	_turn(b, Vector3(0.03, 0.172, 0.098), Vector3(0.1, 0, 0.62), Vector3.ONE * 1.22)
	_limb(b, [Vector3(0, -0.085, 0), Vector3(0, -0.03, 0), Vector3(0, 0.024, 0)], [0.007, 0.011, 0.013], GOLD if rich else TIMBER.lightened(0.12), MB.GOLD if rich else MB.COL, 5)
	_limb(b, [Vector3(-0.042, 0.034, 0), Vector3(-0.018, 0.024, 0), Vector3(0.018, 0.024, 0), Vector3(0.036, 0.04, 0)], [0.004, 0.013, 0.013, 0.004], TIMBER.darkened(0.15), MB.COL, 5)
	_limb(b, [Vector3(0, 0.03, 0), Vector3(0, 0.05, 0.002), Vector3(0.006, 0.072, 0.006), Vector3(0.024, 0.082, 0.012)], [0.009, 0.0105, 0.0135, 0.006], GOLD if rich else Color(0.93, 0.86, 0.7), MB.GOLD if rich else MB.COL, 5)
	b.reset()

static func _body(b: MB, cs: Dictionary, kind: String, variant: int, top: Color, bot: Color, cloth: Color, skin: Color) -> void:
	var gold: bool = cs.get("gold", false)
	var cut: String = cs["cut"]
	var trim := GOLD
	var man := cut != "sarong"
	var sh := 0.088 if man else 0.076   # shoulder half-width
	var t := Loft.new([[0.135, 0, 0.09, 0.077], [0.165, 0.002, 0.092, 0.08], [0.21, 0.003, 0.084, 0.073], [0.25, 0.002, sh, 0.068], [0.283, 0, sh - 0.01, 0.058], [0.305, -0.002, 0.05, 0.044], [0.325, -0.003, 0.036, 0.035]])
	if not man:   # women's tunics flare over the sarong
		t = Loft.new([[0.132, 0, 0.1, 0.09], [0.165, 0.002, 0.094, 0.082], [0.21, 0.003, 0.08, 0.071], [0.25, 0.002, sh, 0.066], [0.283, 0, sh - 0.01, 0.057], [0.305, -0.002, 0.05, 0.044], [0.325, -0.003, 0.036, 0.035]])
	match cut:
		"baju", "vest":
			# seat of the trousers
			if not cs.get("armed", false):   # (the samping covers it)
				Loft.new([[0.082, 0, 0.05, 0.045], [0.096, 0, 0.083, 0.068], [0.125, 0, 0.09, 0.076], [0.16, 0, 0.086, 0.074]]).skin(b, 12, 3, bot)
			t.skin(b, 12, 6, top if cut == "baju" else skin)
		"sarong":
			var sl := Loft.new([[0.03, 0, 0.098, 0.09], [0.06, 0, 0.1, 0.092], [0.11, 0, 0.103, 0.092], [0.15, 0, 0.086, 0.074], [0.18, 0, 0.074, 0.064]])
			sl.skin(b, 12, 3, bot, MB.CLOTH)
			_belt(b, sl, 0.034, 0.05, bot.lerp(GOLD, 0.65), 0.004)
			# the kepala: contrasting panel down the front of the batik
			var pan: Array = []
			for k in 4:
				pan.append(Vector2(0.0, -0.045 + k * 0.03))
			sl.line(b, sl.uy(0.095, FRONT), FRONT + 0.35, pan, 0.05, bot.lerp(Color(1.0, 0.85, 0.6), 0.55), 0.005, 1.0, MB.CLOTH)
			t.skin(b, 12, 6, top)
		"robe":
			var rl := Loft.new([[0.028, 0, 0.122, 0.112], [0.06, 0, 0.12, 0.108], [0.11, 0, 0.11, 0.096], [0.165, 0.002, 0.099, 0.085], [0.21, 0.003, 0.091, 0.077], [0.25, 0.002, 0.09, 0.07], [0.283, 0, 0.078, 0.058], [0.305, -0.002, 0.05, 0.044], [0.325, -0.003, 0.036, 0.035]])
			rl.skin(b, 14, 8, top if kind != "nakhoda" else bot)
			t = rl
	# neck line
	if cut != "vest":
		var neckc := trim if gold or kind == "pendekar" else top.lightened(0.35)
		t.shell(b, 0.0, TAU, t.uy(0.297), t.uy(0.312), 0.007, 12, 1, neckc, MB.GOLD if gold else MB.COL)
	match kind:
		"petani":
			t.line(b, t.uy(0.262, FRONT), FRONT, [Vector2(-0.024, 0.036), Vector2(0, -0.02), Vector2(0.024, 0.036)], 0.0075, top.darkened(0.35), 0.005, 0.8)
			t.dot(b, t.uy(0.288, FRONT), FRONT, 0.017, 0.022, skin, 0.004, 6)
			_belt(b, t, 0.148, 0.172, Color(0.8, 0.27, 0.18), 0.011, MB.CLOTH)
			_limb(b, [Vector3(-0.06, 0.16, 0.075), Vector3(-0.064, 0.125, 0.095), Vector3(-0.066, 0.09, 0.09)], [0.008, 0.016, 0.004], Color(0.8, 0.27, 0.18), MB.COL, 5)
			# good-morning towel round the neck
			b.torus(0.062, 0.016, 0, 0.299, 0.002, Color(0.96, 0.93, 0.85), MB.COL, 12, 5, Vector3(0.22, 0, 0))
			_limb(b, [Vector3(0.05, 0.29, 0.045), Vector3(0.054, 0.25, 0.075), Vector3(0.05, 0.2, 0.082)], [0.014, 0.02, 0.015], [Color(0.96, 0.93, 0.85), Color(0.96, 0.93, 0.85), Color(0.82, 0.3, 0.22)], MB.COL, 5)
		"petani_f", "timah":
			_placket(b, t, 0.19, 0.3, top.lightened(0.4), 0.018, GOLD, 3)
			_belt(b, t, 0.137, 0.152, top.lightened(0.4) if not gold else GOLD, 0.006, MB.COL if not gold else MB.GOLD)
			var sash := top.lerp(Color(1, 0.96, 0.86), 0.62) if not gold else MB.C("e8a83a")
			t.shell(b, 0.0, TAU, func(a: float) -> float: return t.uy(0.262 - 0.03 * _facing(a), a), t.uy(0.302), 0.013, 14, 2, sash, MB.CLOTH if not gold else MB.SONGKET, 0.005)
			if gold:   # songket shawl end over the shoulder
				_limb(b, [Vector3(0.05, 0.28, 0.06), Vector3(0.058, 0.23, 0.092), Vector3(0.056, 0.165, 0.1)], [0.018, 0.024, 0.02], sash, MB.SONGKET, 6)
		"nelayan":
			# open shirt over a bare chest, creel at the hip
			t.line(b, t.uy(0.235, FRONT), FRONT, [Vector2(0, -0.075), Vector2(0, -0.03), Vector2(0, 0.015), Vector2(0, 0.062)], 0.042, skin, 0.004, 0.7)
			for s: float in [-1.0, 1.0]:
				t.line(b, t.uy(0.235, FRONT), FRONT, [Vector2(s * 0.02, -0.08), Vector2(s * 0.021, -0.03), Vector2(s * 0.02, 0.015), Vector2(s * 0.016, 0.062)], 0.011, top.lightened(0.3), 0.007, 1.0)
			_belt(b, t, 0.14, 0.166, cloth, 0.011, MB.CLOTH)
			b.tube(PackedVector3Array([Vector3(0.07, 0.29, 0.03), Vector3(0.0, 0.245, 0.085), Vector3(-0.09, 0.18, 0.05)]), 0.006, TIMBER, MB.COL, 4, -1.0, 0.2, false)
			var v0 := b.solid.v.size()
			b.lathe(PackedVector2Array([Vector2(0.03, 0.0), Vector2(0.046, 0.02), Vector2(0.044, 0.05), Vector2(0.03, 0.07), Vector2(0.036, 0.08)]), -0.085, 0.105, -0.055, CANE, MB.WEAVE, 9)
			_fine(b, v0, 2.4)
			_limb(b, [Vector3(-0.085, 0.175, -0.055), Vector3(-0.09, 0.205, -0.062), Vector3(-0.1, 0.222, -0.07)], [0.013, 0.007, 0.018], Color(0.62, 0.74, 0.82), MB.GLAZE, 5)
		"pemburu":
			_belt(b, t, 0.14, 0.164, TIMBER.darkened(0.2), 0.011)
			_ball(b, 0.013, 0, 0.152, 0.094, STEEL, MB.GOLD, Vector3(1.2, 1, 0.4), 6, 4)
			# pelt over the shoulders, with a baldric and a quiver of darts
			t.shell(b, 0.0, TAU, func(a: float) -> float: return t.uy(0.235 - 0.022 * _facing(a) + 0.012 * sin(a * 6.0), a), t.uy(0.305), 0.015, 15, 2, Color(0.66, 0.42, 0.22), MB.COL, 0.008)
			for k in 6:
				t.dot(b, t.uy(0.262, 0.4 + k), FRONT + (k - 2.5) * 0.62, 0.0105, 0.008, Color(0.96, 0.88, 0.7), 0.0235, 5)
			b.tube(PackedVector3Array([Vector3(-0.076, 0.27, 0.05), Vector3(-0.01, 0.212, 0.092), Vector3(0.082, 0.155, 0.05)]), 0.0085, TIMBER.darkened(0.1), MB.COL, 4, -1.0, 0.2, false)
			_turn(b, Vector3(0.045, 0.16, -0.105), Vector3(0, 0, 0.42))
			b.lathe(PackedVector2Array([Vector2(0.024, 0.0), Vector2(0.03, 0.02), Vector2(0.03, 0.13), Vector2(0.034, 0.14)]), 0, 0, 0, CANE.darkened(0.15), MB.WEAVE, 7)
			for k in 3:
				b.cyl(0.007, 0.003, 0.05, (k - 1) * 0.015, 0.135, 0.004 * (k % 2), [Color(0.9, 0.25, 0.18), Color(0.97, 0.94, 0.86), GOLD][k], MB.COL, 4)
			b.reset()
		"jaafar":
			_belt(b, t, 0.138, 0.168, Color(0.72, 0.18, 0.12), 0.012, MB.SONGKET)
			_ball(b, 0.02, 0, 0.153, 0.096, GOLD, MB.GOLD, Vector3(1.2, 1, 0.4), 8, 4)
			# tiger pelt cape with stripes and paws knotted on the chest
			var fur := MB.C("ee9428")
			var cape := Loft.new([[0.075, -0.03, 0.118, 0.105], [0.13, -0.022, 0.113, 0.1], [0.19, -0.012, 0.106, 0.09], [0.245, -0.005, 0.1, 0.08], [0.285, 0, 0.082, 0.066], [0.31, 0, 0.05, 0.05]])
			cape.shell(b, FRONT + 0.95, FRONT + TAU - 0.95, 0.0, 1.0, 0.004, 14, 4, fur)
			for k in 4:
				for s: float in [-1.0, 1.0]:
					cape.band(b, 0.14 + k * 0.17, PI * 0.5 + s * 0.12, PI * 0.5 + s * (1.3 + 0.2 * (k % 2)), 0.019, INK, 0.009, 0.1, MB.COL, 4, 0.05)
			for s: float in [-1.0, 1.0]:
				_limb(b, [Vector3(s * 0.066, 0.29, 0.045), Vector3(s * 0.04, 0.262, 0.078), Vector3(s * 0.018, 0.235, 0.088)], [0.022, 0.018, 0.021], [fur, fur, Color(0.99, 0.93, 0.8)], MB.COL, 6)
			_limb(b, [Vector3(0, 0.12, -0.13), Vector3(0.01, 0.07, -0.165), Vector3(0.03, 0.05, -0.2), Vector3(0.05, 0.075, -0.225), Vector3(0.055, 0.1, -0.23)], [0.017, 0.0155, 0.0145, 0.014, 0.003], [fur, INK, fur, INK, INK], MB.COL, 6)
			b.torus(0.052, 0.006, 0, 0.292, 0.012, Color(0.97, 0.94, 0.86), MB.COL, 12, 4, Vector3(0.35, 0, 0))   # bone necklace
		"pendekar", "awang", "laksamana":
			_placket(b, t, 0.205, 0.302, GOLD, 0.016, GOLD.lightened(0.3), 3)
			var sl := Loft.new([[0.09, 0, 0.113, 0.101], [0.105, 0, 0.113, 0.101], [0.14, 0, 0.106, 0.094], [0.178, 0.002, 0.098, 0.086], [0.196, 0.003, 0.091, 0.079]])
			sl.us = 2.2
			sl.skin(b, 13, 3, cloth, MB.SONGKET)   # samping
			_belt(b, sl, 0.092, 0.102, GOLD, 0.004, MB.GOLD)
			sl.line(b, sl.uy(0.13, FRONT), FRONT - 0.42, [Vector2(0.03, 0.05), Vector2(0.012, 0.015), Vector2(-0.004, -0.02), Vector2(-0.01, -0.048)], 0.011, GOLD, 0.006, 1.0, MB.GOLD)
			var sash := MB.C("f4ead0") if kind == "pendekar" else (MB.C("f0b428") if kind == "laksamana" else MB.C("c02630"))
			_belt(b, t, 0.176, 0.206, sash, 0.013)
			_limb(b, [Vector3(-0.072, 0.19, 0.062), Vector3(-0.088, 0.14, 0.088), Vector3(-0.084, 0.085, 0.092)], [0.009, 0.018, 0.012], sash, MB.COL, 5)
			_limb(b, [Vector3(-0.072, 0.19, 0.062), Vector3(-0.066, 0.15, 0.096), Vector3(-0.06, 0.11, 0.104)], [0.009, 0.016, 0.01], sash.darkened(0.1), MB.COL, 5)
			_sheathed_keris(b, gold)
			if gold:
				_ball(b, 0.024, 0, 0.191, 0.091, GOLD, MB.GOLD, Vector3(1.3, 0.9, 0.35), 8, 4)   # pending buckle
			if kind == "laksamana":
				# teratai collar and the yellow sash of office
				t.shell(b, 0.0, TAU, func(a: float) -> float: return t.uy(0.262 - 0.013 * absf(sin(a * 3.0)), a), t.uy(0.306), 0.013, 24, 1, MB.C("a8182c"), MB.SONGKET, 0.007)
				t.shell(b, 0.0, TAU, func(a: float) -> float: return t.uy(0.254 - 0.013 * absf(sin(a * 3.0)), a), func(a: float) -> float: return t.uy(0.264 - 0.013 * absf(sin(a * 3.0)), a), 0.018, 24, 1, GOLD, MB.GOLD)
				# short cloak of rank
				var ck := Loft.new([[0.062, -0.055, 0.125, 0.092], [0.12, -0.036, 0.118, 0.092], [0.19, -0.018, 0.106, 0.085], [0.25, -0.005, 0.099, 0.077], [0.288, 0, 0.082, 0.062]])
				ck.shell(b, 0.25, PI - 0.25, 0.0, 1.0, 0.004, 10, 4, MB.C("a8182c"), MB.COL)
				ck.shell(b, 0.25, PI - 0.25, 0.0, 0.1, 0.008, 10, 1, GOLD, MB.GOLD)
			elif kind == "awang":
				t.line(b, t.uy(0.24, FRONT), FRONT, [Vector2(-0.085, 0.045), Vector2(-0.03, 0.012), Vector2(0.03, -0.018), Vector2(0.075, -0.04)], 0.022, MB.C("a01c28"), 0.009, 1.0)
		"nyonya":
			# sheer kebaya: pale lace edges meeting at three kerosang brooches, open below
			var lace := top.lerp(Color(1, 0.98, 0.94), 0.72)
			t.line(b, t.uy(0.28, FRONT), FRONT, [Vector2(0, -0.045), Vector2(0, -0.012), Vector2(0, 0.022)], 0.04, Color(0.99, 0.95, 0.9), 0.004, 0.55)
			for s: float in [-1.0, 1.0]:
				t.line(b, t.uy(0.225, FRONT), FRONT, [Vector2(s * 0.034, -0.088), Vector2(s * 0.017, -0.05), Vector2(s * 0.009, -0.01), Vector2(s * 0.018, 0.04), Vector2(s * 0.03, 0.078)], 0.02, lace, 0.007, 0.9)
				for k in 3:
					t.dot(b, t.uy(0.165 + k * 0.03, FRONT), FRONT + s * (0.62 - k * 0.08), 0.0125, 0.0125, Color(0.95, 0.24, 0.42) if top.r < 0.7 else Color(0.99, 0.98, 0.9), 0.006, 5)
					t.dot(b, t.uy(0.165 + k * 0.03, FRONT), FRONT + s * (0.62 - k * 0.08), 0.005, 0.005, GOLD, 0.008, 4)
			t.shell(b, FRONT + 0.35, FRONT + TAU - 0.35, t.uy(0.136), t.uy(0.156), 0.012, 12, 1, lace)
			for k in 3:
				_ball(b, 0.0125, 0, 0.21 + k * 0.03, 0.079 - k * 0.007, GOLD, MB.GOLD, Vector3(1, 1, 0.6), 5, 3)
			b.torus(0.044, 0.0055, 0, 0.297, 0.008, GOLD, MB.GOLD, 10, 3, Vector3(0.3, 0, 0))
		"baba":
			# Chinese jacket over a pale skirt: stand collar, knot buttons, contrast hem
			t.shell(b, 0.0, TAU, 0.0, t.uy(0.092), 0.007, 14, 2, bot)
			t.shell(b, 0.0, TAU, t.uy(0.088), t.uy(0.108), 0.015, 14, 1, top.lightened(0.45))
			_placket(b, t, 0.115, 0.3, top.darkened(0.3), 0.009, GOLD, 5)
			for k in 4:
				var y := 0.135 + k * 0.04
				t.line(b, t.uy(y, FRONT), FRONT, [Vector2(-0.025, 0), Vector2(0, 0.001), Vector2(0.025, 0)], 0.007, GOLD, 0.0065, 0.6)
			for s: float in [-1.0, 1.0]:   # woven medallions
				t.dot(b, t.uy(0.21, FRONT), FRONT + s * 0.72, 0.022, 0.022, top.lightened(0.3), 0.0045, 9)
				t.dot(b, t.uy(0.21, FRONT), FRONT + s * 0.72, 0.012, 0.012, top.darkened(0.15), 0.006, 7)
		"ming":
			t.shell(b, 0.0, TAU, 0.0, t.uy(0.046), 0.006, 16, 1, top.darkened(0.45))
			_belt(b, t, 0.158, 0.182, INK.lightened(0.08), 0.012)
			for k in 5:
				t.dot(b, t.uy(0.17, FRONT), FRONT + (k - 2) * 0.42, 0.011, 0.0095, Color(0.45, 0.82, 0.6) if k == 2 else GOLD, 0.0155, 6, MB.GOLD, 0.003)
			# rank badge on the chest: crane over waves
			t.line(b, t.uy(0.235, FRONT), FRONT, [Vector2(-0.034, 0), Vector2(-0.011, 0), Vector2(0.011, 0), Vector2(0.034, 0)], 0.062, GOLD, 0.005, 1.0, MB.GOLD)
			t.line(b, t.uy(0.235, FRONT), FRONT, [Vector2(-0.028, 0), Vector2(-0.01, 0), Vector2(0.01, 0), Vector2(0.028, 0)], 0.05, top.darkened(0.4), 0.0075, 1.0)
			t.line(b, t.uy(0.24, FRONT), FRONT, [Vector2(-0.022, 0.01), Vector2(-0.004, -0.004), Vector2(0.018, 0.012)], 0.013, Color(0.98, 0.96, 0.9), 0.01, 0.2)
			t.line(b, t.uy(0.219, FRONT), FRONT, [Vector2(-0.024, 0), Vector2(0, 0.002), Vector2(0.024, 0)], 0.009, Color(0.35, 0.65, 0.85), 0.01, 0.9)
			t.shell(b, 0.0, TAU, t.uy(0.288), t.uy(0.303), 0.011, 14, 1, Color(0.97, 0.94, 0.86))
		"nakhoda":
			# long open coat edged with gold over a white robe, wide sash
			t.shell(b, FRONT + 0.42, FRONT + TAU - 0.42, 0.0, t.uy(0.3), 0.014, 18, 6, top)
			t.shell(b, FRONT + 0.42, FRONT + TAU - 0.42, 0.0, t.uy(0.046), 0.019, 18, 1, GOLD, MB.GOLD)
			for s: float in [-1.0, 1.0]:
				var ln: Array = []
				for k in 7:
					var y := lerpf(0.03, 0.296, k / 6.0)
					ln.append([t.uy(y, FRONT + s * 0.45), FRONT + s * 0.45])
				var pts := PackedVector3Array()
				for e: Array in ln:
					pts.append(t.at(e[0], e[1]) + t.normal(e[0], e[1]) * 0.012)
				b.tube(pts, 0.0085, GOLD, MB.GOLD, 4, -1.0, 0.2, false)
			t.line(b, t.uy(0.25, FRONT), FRONT, [Vector2(0, -0.04), Vector2(0, 0), Vector2(0, 0.04)], 0.007, GOLD, 0.005, 1.0, MB.GOLD)
			_belt(b, t, 0.158, 0.192, MB.C("c8342c"), 0.018, MB.SONGKET)
			_limb(b, [Vector3(0.05, 0.175, 0.088), Vector3(0.058, 0.13, 0.118), Vector3(0.052, 0.075, 0.122)], [0.01, 0.019, 0.013], MB.C("c8342c"), MB.SONGKET, 5)
			# jambiya dagger in the sash
			_turn(b, Vector3(-0.025, 0.16, 0.108), Vector3(0.1, 0, -0.5))
			_limb(b, [Vector3(-0.014, -0.05, 0), Vector3(0.0, -0.035, 0), Vector3(0.002, 0.0, 0), Vector3(0, 0.02, 0)], [0.006, 0.0115, 0.014, 0.013], GOLD, MB.GOLD, 5)
			_limb(b, [Vector3(0, 0.02, 0), Vector3(0, 0.04, 0), Vector3(0, 0.062, 0)], [0.009, 0.008, 0.015], TIMBER.darkened(0.3), MB.COL, 5)
			b.reset()
		"lanun":
			# open vest, chest scar, broad sash, amulet
			t.shell(b, FRONT + 0.52, FRONT + TAU - 0.52, t.uy(0.15), t.uy(0.298), 0.012, 14, 4, top, MB.COL, 0.004)
			for s: float in [-1.0, 1.0]:
				var pts := PackedVector3Array()
				for k in 5:
					var u := t.uy(lerpf(0.152, 0.296, k / 4.0), FRONT + s * 0.54)
					pts.append(t.at(u, FRONT + s * 0.54) + t.normal(u, FRONT + s * 0.54) * 0.01)
				b.tube(pts, 0.0065, GOLD.darkened(0.1), MB.COL, 4, -1.0, 0.2, false)
			t.line(b, t.uy(0.23, FRONT), FRONT, [Vector2(-0.02, 0.012), Vector2(0, 0), Vector2(0.02, -0.014)], 0.006, skin.lerp(Color(0.8, 0.3, 0.25), 0.55), 0.004, 0.3)
			_belt(b, t, 0.142, 0.182, cloth, 0.015, MB.CLOTH)
			_limb(b, [Vector3(-0.055, 0.165, 0.08), Vector3(-0.066, 0.12, 0.105), Vector3(-0.062, 0.07, 0.1)], [0.01, 0.021, 0.006], cloth, MB.COL, 5)
			_ball(b, 0.017, 0.01, 0.163, 0.098, GOLD, MB.GOLD, Vector3(1.2, 1, 0.4), 7, 4)
			b.torus(0.05, 0.0045, 0, 0.283, 0.018, TIMBER.darkened(0.3), MB.COL, 12, 3, Vector3(0.42, 0, 0))
			b.cyl(0.007, 0.001, 0.028, 0, 0.238, 0.075, Color(0.98, 0.95, 0.86), MB.COL, 5)

## One arm, pivoted at the shoulder and hanging down with a slight bend towards the front.
static func _arm(a: MB, s: float, cs: Dictionary, kind: String, top: Color, skin: Color) -> void:
	var cuff := GOLD if cs.get("gold", false) or kind == "pendekar" else top.lightened(0.4)
	var cmat := MB.GOLD if cs.get("gold", false) else MB.COL
	var elbow := Vector3(s * 0.022, -0.068, 0.002)
	var wrist := Vector3(s * 0.026, -0.108, 0.018)
	var hand := Vector3(s * HAND.x, HAND.y, HAND.z)
	if cs["cut"] == "vest":   # bare arm with an armlet
		_limb(a, [Vector3(0, 0.024, 0), Vector3(0, 0.008, 0), Vector3(s * 0.012, -0.032, 0), elbow, wrist, hand], [0.008, 0.031, 0.033, 0.027, 0.024, 0.02], skin, MB.COL, 6)
		a.torus(0.031, 0.006, s * 0.013, -0.036, 0, GOLD, MB.GOLD, 8, 4, Vector3(0, 0, s * 0.28))
	else:
		var wide := 0.0
		var end := wrist
		if cs["cut"] == "robe":
			wide = 0.016 if kind != "ming" else 0.024
		elif kind in ["petani", "nelayan", "pemburu", "jaafar"]:   # short sleeves
			end = elbow
		var up := Vector3(s * 0.012, -0.032, 0)
		var last := end.lerp(up, 0.14)
		_limb(a, [Vector3(0, 0.026, 0), Vector3(0, 0.01, 0), up, last, end, end.lerp(up, -0.02)], [0.008, 0.032, 0.0335, 0.031 + wide * 0.8, 0.033 + wide, 0.02], [top, top, top, top, top, top.darkened(0.4)], MB.COL, 6)
		_limb(a, [last.lerp(up, 0.12), last.lerp(end, 0.2), end.lerp(up, -0.05)], [0.031 + wide * 0.75, 0.0355 + wide, 0.036 + wide], cuff, cmat, 6)
		_limb(a, [end.lerp(up, 0.2), end.lerp(wrist, 0.5), wrist, hand], [0.022, 0.024, 0.0215, 0.018], skin, MB.COL, 6)
		if kind in ["nyonya", "timah"]:
			a.torus(0.0235, 0.005, wrist.x, wrist.y - 0.006, wrist.z + 0.004, GOLD, MB.GOLD, 6, 3, Vector3(0.5, 0, 0))
		elif kind in ["jaafar", "pemburu"]:   # leather bracer
			_limb(a, [wrist.lerp(elbow, 0.7), wrist], [0.0265, 0.0255], TIMBER.darkened(0.2), MB.COL, 6)
	_ball(a, 0.0275, hand.x, hand.y - 0.003, hand.z, skin, MB.COL, Vector3(0.88, 1.0, 1.0), 6, 4, 0.0, 0, 0.18)
	_ball(a, 0.0115, hand.x - s * 0.02, hand.y + 0.004, hand.z + 0.014, skin, MB.COL, Vector3(0.9, 1.2, 1.0), 5, 3, 0.0, 0, 0.1)

## One leg, pivoted at the hip.
static func _leg(l: MB, cs: Dictionary, kind: String, bot: Color, skin: Color) -> void:
	var cut: String = cs["cut"]
	var foot := skin
	if cut in ["robe", "sarong"]:
		_limb(l, [Vector3(0, 0.0, 0), Vector3(0, -0.06, 0), Vector3(0, -0.118, 0)], [0.03, 0.03, 0.02], bot.lightened(0.15) if cut == "robe" else skin, MB.COL, 6)
	elif cs.get("rolled", false):
		_limb(l, [Vector3(0, 0.015, 0), Vector3(0, -0.02, 0), Vector3(0, -0.055, 0), Vector3(0, -0.056, 0)], [0.036, 0.041, 0.0385, 0.02], bot, MB.COL, 7)
		_limb(l, [Vector3(0, -0.044, 0), Vector3(0, -0.05, 0), Vector3(0, -0.062, 0), Vector3(0, -0.066, 0)], [0.036, 0.044, 0.044, 0.03], bot.lightened(0.18), MB.COL, 7)
		_limb(l, [Vector3(0, -0.05, 0), Vector3(0, -0.08, -0.003), Vector3(0, -0.12, 0)], [0.025, 0.027, 0.02], skin, MB.COL, 6)
	else:
		_limb(l, [Vector3(0, 0.015, 0), Vector3(0, -0.02, 0), Vector3(0, -0.07, 0), Vector3(0, -0.1, 0), Vector3(0, -0.102, 0)], [0.036, 0.042, 0.038, 0.034, 0.02], bot, MB.COL, 6)
		_limb(l, [Vector3(0, -0.09, 0), Vector3(0, -0.103, 0)], [0.0365, 0.037], GOLD if kind in ["pendekar", "awang", "laksamana"] else bot.darkened(0.25), MB.GOLD if cs.get("gold", false) else MB.COL, 7)
		_limb(l, [Vector3(0, -0.095, 0), Vector3(0, -0.125, 0)], [0.023, 0.02], skin, MB.COL, 6)
	match kind:
		"baba", "ming":   # cloth shoes with white soles
			foot = Color(0.17, 0.16, 0.2)
		"nyonya":   # beaded slippers
			foot = Color(0.93, 0.28, 0.46)
		"nakhoda":
			foot = MB.C("8a3a24")
	_ball(l, 0.032, 0, -0.1185, 0.017, foot, MB.COL, Vector3(0.86, 0.5, 1.3), 7, 4, 0.0, 0, 0.2)
	match kind:
		"baba", "ming":
			_ball(l, 0.034, 0, -0.1275, 0.017, Color(0.95, 0.93, 0.88), MB.COL, Vector3(0.88, 0.22, 1.32), 8, 3)
		"nyonya":
			_ball(l, 0.0135, 0, -0.108, 0.043, GOLD, MB.GOLD, Vector3(1, 0.7, 1), 5, 3)
		"nakhoda":
			_limb(l, [Vector3(0, -0.12, 0.05), Vector3(0, -0.113, 0.068), Vector3(0, -0.094, 0.07)], [0.014, 0.009, 0.002], foot, MB.COL, 4)
		"pendekar", "awang", "lanun", "petani", "petani_f":
			pass   # barefoot
		_:   # sandals
			_ball(l, 0.034, 0, -0.1275, 0.017, TIMBER.darkened(0.25), MB.COL, Vector3(0.84, 0.22, 1.28), 8, 3)
			l.torus(0.0245, 0.005, 0, -0.121, 0.026, TIMBER.darkened(0.25), MB.COL, 6, 3, Vector3(-PI * 0.5, 0, 0), PI)

static func _meshes(kind: String, variant: int) -> Dictionary:
	var cs: Dictionary = COSTUMES[kind]
	var tops: Array = cs["top"]
	var bots: Array = cs["bottom"]
	variant = posmod(variant, 3 if tops.size() > 1 else 1)
	var key := "%s:%d" % [kind, variant]
	if _cache.has(key):
		return _cache[key]
	var top := MB.C(tops[variant % tops.size()])
	var bot := MB.C(bots[variant % bots.size()])
	var cloths: Array = cs.get("cloth", ["d8482e", "f0e6cc", "e0a83a"])
	var cloth := MB.C(cloths[variant % cloths.size()])
	var skin: Color = SKIN[(variant + kind.length()) % 3]
	if kind in ["nyonya", "ming", "baba"]:
		skin = SKIN[2].lerp(SKIN[0], 0.15 * variant)
	var b := MB.new()
	_body(b, cs, kind, variant, top, bot, cloth, skin)
	var h := MB.new()
	var hl := _head_loft()
	hl.skin(h, 14, 8, skin, MB.COL, Color(-1, 0, 0), 0.0, hl.uy(0.21), 0.16)   # hair or a hat closes the crown
	_face(h, hl, cs, skin, kind)
	_headgear(h, hl, cs, kind, top, cloth, skin)
	var arms: Array = []
	for s: float in [-1.0, 1.0]:
		var a := MB.new()
		_arm(a, s, cs, kind, top, skin)
		arms.append(a.build())
	var l := MB.new()
	_leg(l, cs, kind, bot, skin)
	var d := {"body": b.build(), "head": h.build(), "arm_l": arms[0], "arm_r": arms[1], "leg": l.build(), "scale": cs.get("scale", 1.0)}
	_cache[key] = d
	return d

# ---------- things held in the hand ----------

## Held item, gripped at the origin with its shaft along +y and its working edge towards +z.
static func item_mesh(id: String) -> ArrayMesh:
	var key := "item:" + id
	if _cache.has(key):
		return _cache[key]
	var b := MB.new()
	match id:
		"hoe":   # cangkul: broad iron blade socketed at a right angle
			_limb(b, [Vector3(0, -0.15, 0), Vector3(0, 0.1, 0.004), Vector3(0, 0.3, 0)], [0.0105, 0.01, 0.011], TIMBER.lightened(0.1), MB.COL, 5)
			_limb(b, [Vector3(0, 0.262, 0), Vector3(0, 0.312, 0)], [0.018, 0.018], STEEL.darkened(0.35), MB.COL, 6)
			_turn(b, Vector3(0, 0.29, 0.008), Vector3(PI * 0.5 + 0.2, 0, 0))
			b.extrude(PackedVector2Array([Vector2(-0.024, 0), Vector2(0.024, 0), Vector2(0.05, 0.04), Vector2(0.052, 0.115), Vector2(-0.052, 0.115), Vector2(-0.05, 0.04)]), 0.013, 0, 0, 0, STEEL.darkened(0.25), MB.COL)
			b.box(0.1, 0.022, 0.015, 0, 0.096, 0, STEEL.lightened(0.15), MB.GOLD)
			b.reset()
		"sickle":   # sabit with a bright inner edge
			_limb(b, [Vector3(0, -0.035, 0), Vector3(0, 0.03, 0)], [0.012, 0.01], TIMBER, MB.COL, 6)
			_turn(b, Vector3.ZERO, Vector3.ZERO, Vector3(0.4, 1, 1))
			_limb(b, [Vector3(0, 0.025, 0), Vector3(0, 0.065, -0.026), Vector3(0, 0.115, -0.02), Vector3(0, 0.145, 0.022), Vector3(0, 0.135, 0.066), Vector3(0, 0.105, 0.092)], [0.006, 0.0115, 0.013, 0.0125, 0.009, 0.001], STEEL, MB.GOLD, 4)
			b.reset()
		"spear":   # lembing with a red horsehair tassel
			_limb(b, [Vector3(0, -0.16, 0), Vector3(0, 0.5, 0)], [0.009, 0.009], TIMBER.lightened(0.05), MB.COL, 5)
			_limb(b, [Vector3(0, 0.425, 0), Vector3(0, 0.455, 0), Vector3(0, 0.49, 0)], [0.024, 0.021, 0.01], Color(0.86, 0.2, 0.14), MB.COL, 7)
			b.torus(0.0115, 0.005, 0, 0.495, 0, GOLD, MB.GOLD, 7, 4)
			Loft.new([[0.495, 0, 0.007, 0.007], [0.525, 0, 0.007, 0.022], [0.57, 0, 0.005, 0.017], [0.625, 0, 0.0009, 0.0009]]).skin(b, 4, 4, STEEL.lightened(0.1), MB.GOLD)
		"keris":   # wavy blade, flared base, carved pistol-grip hilt
			_limb(b, [Vector3(0, 0.026, 0), Vector3(0, 0.0, 0), Vector3(0, -0.028, 0.004), Vector3(0, -0.044, 0.02)], [0.009, 0.0105, 0.014, 0.006], TIMBER.darkened(0.2), MB.COL, 5)
			b.torus(0.011, 0.005, 0, 0.028, 0, GOLD, MB.GOLD, 6, 3)
			var w: Array = [[0.03, 0.0, 0.004, 0.026]]
			for k in 9:
				w.append([0.042 + k * 0.022, sin(k * 1.75) * 0.0085, 0.0045 - k * 0.0002, 0.0165 - k * 0.001])
			w.append([0.247, 0.004, 0.0009, 0.0009])
			Loft.new(w).skin(b, 4, 13, STEEL.lightened(0.05), MB.GOLD)
		"parang":   # heavy jungle blade, broad towards the tip
			_limb(b, [Vector3(0, 0.028, 0), Vector3(0, -0.03, 0), Vector3(0, -0.048, 0.012)], [0.0105, 0.0115, 0.01], TIMBER.darkened(0.25), MB.COL, 6)
			b.torus(0.013, 0.0055, 0, 0.031, 0, GOLD, MB.GOLD, 8, 4)
			Loft.new([[0.03, 0, 0.0045, 0.013], [0.1, 0.002, 0.0045, 0.018], [0.18, 0.006, 0.0045, 0.027], [0.232, 0.013, 0.004, 0.026], [0.27, 0.026, 0.001, 0.002]]).skin(b, 4, 8, STEEL, MB.GOLD)
		"rod", "rod_cast":   # bamboo rod with a wound line; cast: line, float and a bite
			var tip := Vector3(0, 0.55, 0.05)
			_limb(b, [Vector3(0, -0.12, 0), Vector3(0, 0.1, 0), Vector3(0, 0.35, 0.012), tip], [0.0095, 0.0085, 0.006, 0.003], [CANE, CANE.darkened(0.12), CANE, CANE.lightened(0.1)], MB.COL, 5)
			for k in 3:
				b.torus(0.009 - k * 0.001, 0.0032, 0, 0.08 + k * 0.11, 0.002 * k, Color(0.72, 0.26, 0.16), MB.COL, 6, 3)
			if id == "rod":
				_limb(b, [Vector3(0, 0.02, 0), Vector3(0, 0.045, 0), Vector3(0, 0.07, 0)], [0.008, 0.017, 0.008], Color(0.95, 0.93, 0.86), MB.COL, 6)
			else:   # rod is held at pitch 0.95, so "down" is towards (0, -cos, sin)
				var dn := Vector3(0, -cos(0.95), sin(0.95))
				b.tube(PackedVector3Array([tip, tip + dn * 0.34, tip + dn * 0.62]), 0.0022, Color(0.96, 0.96, 0.93), MB.COL, 3, -1.0, 0.0, false)
				var f := tip + dn * 0.52
				_ball(b, 0.017, f.x, f.y, f.z, Color(0.92, 0.24, 0.16), MB.GLAZE, Vector3.ONE, 7, 5)
		"basket":   # hanging bakul heaped with padi
			b.lathe(PackedVector2Array([Vector2(0.034, -0.1), Vector2(0.05, -0.085), Vector2(0.062, -0.045), Vector2(0.066, -0.028), Vector2(0.059, -0.026)]), 0, 0, 0, CANE, MB.WEAVE, 9)
			_fine(b, 0, 2.4)
			b.torus(0.064, 0.0065, 0, -0.028, 0, CANE.darkened(0.25), MB.COL, 9, 3)
			b.torus(0.058, 0.0055, 0, -0.03, 0, TIMBER, MB.COL, 7, 3, Vector3(-PI * 0.5, 0, 0), PI)
			_ball(b, 0.056, 0, -0.03, 0, Color(0.96, 0.78, 0.28), MB.THATCH, Vector3(1, 0.5, 1), 8, 4)
			for k in 3:
				var a := k * 2.1 + 0.5
				_limb(b, [Vector3(cos(a) * 0.02, -0.02, sin(a) * 0.02), Vector3(cos(a) * 0.042, 0.018, sin(a) * 0.042), Vector3(cos(a) * 0.068, 0.012, sin(a) * 0.068)], [0.004, 0.0125, 0.003], Color(0.98, 0.82, 0.32), MB.COL, 4)
		"fan":   # painted round silk fan
			_limb(b, [Vector3(0, -0.045, 0), Vector3(0, 0.05, 0)], [0.006, 0.005], TIMBER.darkened(0.2), MB.COL, 5)
			_turn(b, Vector3(0, 0.092, 0), Vector3(PI * 0.5, 0, 0))
			b.lathe(PackedVector2Array([Vector2(0.001, -0.004), Vector2(0.054, -0.004), Vector2(0.058, 0.0), Vector2(0.054, 0.004)]), 0, 0, 0, Color(0.99, 0.95, 0.86), MB.COL, 10, Vector3.ZERO, 0.0)
			b.torus(0.056, 0.006, 0, 0, 0, GOLD, MB.GOLD, 10, 3)
			b.reset()
			for k in 3:
				var a := TAU * k / 3.0 + 0.5
				_ball(b, 0.015, cos(a) * 0.014, 0.092 + sin(a) * 0.014, 0.005, Color(0.95, 0.3, 0.42), MB.COL, Vector3(1, 1, 0.3), 5, 3)
		"chart":   # rolled sea chart tied with a red ribbon
			_turn(b, Vector3(0, 0.01, 0.012), Vector3(0, 0, 0.35))
			_limb(b, [Vector3(0, -0.085, 0), Vector3(0, -0.083, 0), Vector3(0, 0.083, 0), Vector3(0, 0.085, 0)], [0.002, 0.021, 0.021, 0.002], Color(0.96, 0.88, 0.68), MB.COL, 8)
			_limb(b, [Vector3(0, 0.03, 0), Vector3(0, 0.046, 0)], [0.024, 0.024], Color(0.85, 0.2, 0.15), MB.COL, 8)
			for s: float in [-1.0, 1.0]:
				_limb(b, [Vector3(0, s * 0.084, 0), Vector3(0, s * 0.105, 0)], [0.011, 0.013], GOLD, MB.GOLD, 6)
			b.reset()
		"load_wood":   # bundle of firewood lashed with rattan
			for k in 5:
				var a := TAU * k / 5.0
				var r := 0.034
				var c := TIMBER.lightened(0.06 * (k % 3))
				var p := Vector3(0, cos(a) * r, sin(a) * r)
				var ln := 0.15 + 0.014 * (k % 3)
				_limb(b, [p - Vector3(ln, 0, 0), p + Vector3(ln, 0, 0)], [0.0215, 0.0205], c, MB.COL, 5)
				for s: float in [-1.0, 1.0]:
					_turn(b, p + Vector3(s * ln, 0, 0), Vector3(0, 0, -s * PI * 0.5))
					b.cyl(0.0205, 0.0205, 0.002, 0, 0, 0, Color(0.9, 0.74, 0.5), MB.COL, 5)
					b.reset()
			for s: float in [-1.0, 1.0]:
				b.torus(0.057, 0.006, s * 0.08, 0, 0, CANE, MB.COL, 8, 3, Vector3(0, 0, PI * 0.5))
		"load_meat":   # game wrapped in banana leaf and tied
			_ball(b, 0.075, 0, 0, 0, Color(0.36, 0.62, 0.26), MB.COL, Vector3(1.55, 0.72, 0.9), 9, 5)
			for s: float in [-1.0, 1.0]:
				b.torus(0.06, 0.006, s * 0.045, 0, 0, CANE, MB.COL, 8, 3, Vector3(0, 0, PI * 0.5))
				_limb(b, [Vector3(s * 0.1, 0, 0), Vector3(s * 0.14, 0.012, 0), Vector3(s * 0.158, 0.014, 0)], [0.022, 0.012, 0.018], Color(0.96, 0.92, 0.82), MB.COL, 6)
		"load_padi":   # round tray heaped with harvest
			b.lathe(PackedVector2Array([Vector2(0.06, -0.035), Vector2(0.092, -0.015), Vector2(0.105, 0.012), Vector2(0.096, 0.012)]), 0, 0, 0, CANE, MB.WEAVE, 12)
			_fine(b, 0, 2.4)
			b.torus(0.102, 0.007, 0, 0.012, 0, CANE.darkened(0.25), MB.COL, 11, 3)
			_ball(b, 0.09, 0, 0.012, 0, Color(0.96, 0.78, 0.28), MB.THATCH, Vector3(1, 0.55, 1), 9, 4)
	var m := b.build()
	_cache[key] = m
	return m

# ---------- assembling and posing people ----------

# joint channels of a pose
enum J { HX, HY, HZ, LEAN, TWIST, ROLL, NX, NY, NZ, LX, LO, LI, RX, RO, RI, LLX, LLO, LLU, RLX, RLO, RLU, TOOL, BR, COUNT }
# HX..HZ pelvis offset, NX..NZ head turn, L*/R* arm raise (negative = forward), out and in,
# LL*/RL* leg swing, splay and lift, TOOL pitch of the held item relative to the chest, BR breathing.

## The moving parts of one figure and what it needs to blend from one animation into the next.
class Rig extends RefCounted:
	var kind := ""
	var rest := ""
	var skirt := false
	var armed := false
	var item_id := ""
	var shown := ""
	var body: MeshInstance3D
	var al: MeshInstance3D
	var ar: MeshInstance3D
	var ll: MeshInstance3D
	var lr: MeshInstance3D
	var head: MeshInstance3D
	var item: MeshInstance3D
	var cargo: MeshInstance3D
	var anim := ""
	var prev := ""
	var t0 := 0.0
	var cur := PackedFloat32Array()
	var off := PackedFloat32Array()

static func _part(root: Node3D, mesh: Mesh, p := Vector3.ZERO, shadow := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = p
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	return mi

## Build a character node: children are body, arm_l, arm_r, leg_l, leg_r (in that order), then the head;
## the held item hangs from arm_r.
static func make(kind: String, variant := 0) -> Node3D:
	var m := _meshes(kind, variant)
	var cs: Dictionary = COSTUMES[kind]
	var root := Node3D.new()
	var rg := Rig.new()
	rg.kind = kind
	rg.rest = cs["rest"]
	rg.skirt = cs["cut"] in ["robe", "sarong"]
	rg.armed = cs.get("armed", false)
	rg.item_id = cs["item"]
	rg.body = _part(root, m["body"])
	rg.al = _part(root, m["arm_l"], Vector3(-SHOULDER.x, SHOULDER.y, 0))
	rg.ar = _part(root, m["arm_r"], SHOULDER)
	rg.ll = _part(root, m["leg"], Vector3(-0.045, HIP, 0), not rg.skirt)
	rg.lr = _part(root, m["leg"], Vector3(0.045, HIP, 0), not rg.skirt)
	rg.head = _part(root, m["head"], Vector3(0, NECK, 0))
	rg.item = _part(rg.ar, null, HAND)
	var s: float = m["scale"]
	root.scale = Vector3(s, s, s)
	root.set_meta("s", s)
	root.set_meta("rig", rg)
	_equip(rg, "idle")
	return root

## Chooses what the hands hold for an animation: tool, weapon, or a load carried in both arms.
static func _equip(rg: Rig, anim: String) -> void:
	var id := rg.item_id
	var farmer := rg.kind in ["petani", "petani_f", "timah"]
	match anim:
		"harvest":
			if farmer:
				id = "sickle"
		"work":
			if farmer:
				id = "hoe"
		"fish":
			if id == "rod":
				id = "rod_cast"
		"carry", "sit":
			id = ""
		"silat", "attack":
			pass
		_:
			if rg.armed:
				id = ""
	if id != rg.shown:
		rg.shown = id
		rg.item.mesh = item_mesh(id) if id != "" else null
	if anim == "carry" and rg.cargo == null:
		var ld := "load_padi"
		if rg.kind == "petani":
			ld = "load_wood"
		elif rg.kind in ["pemburu", "jaafar"]:
			ld = "load_meat"
		rg.cargo = _part(rg.body, item_mesh(ld), Vector3(0, 0.235, 0.175))
	if rg.cargo != null:
		rg.cargo.visible = anim == "carry"

# Silat as key poses [time, {channel: value}]: guard, langkah step, bunga hand flourish, keris thrust,
# turn-away, high kick, low sweep, open-armed rise, sembah salute, back to guard.
const SILAT_LEN := 6.6
const SILAT := [
	[0.0, {J.HX: 0.012, J.LEAN: 0.08, J.TWIST: 0.35, J.NY: -0.3, J.LX: -1.75, J.LO: 0.25, J.LI: 0.15, J.RX: -0.9, J.RO: 0.75, J.LLX: -0.55, J.LLO: 0.32, J.RLX: 0.5, J.RLO: 0.42, J.TOOL: 0.75}],
	[0.6, {J.HX: 0.016, J.LEAN: 0.1, J.TWIST: 0.4, J.NY: -0.35, J.LX: -1.85, J.LO: 0.3, J.LI: 0.15, J.RX: -1.0, J.RO: 0.8, J.LLX: -0.6, J.LLO: 0.34, J.RLX: 0.55, J.RLO: 0.44, J.TOOL: 0.65}],
	[1.05, {J.HX: -0.02, J.LEAN: 0.02, J.TWIST: -0.35, J.NY: 0.25, J.LX: -0.7, J.LO: 0.9, J.RX: -2.2, J.RO: 0.35, J.LLX: 0.1, J.LLO: 0.25, J.LLU: 0.0, J.RLX: -0.5, J.RLO: 0.35, J.RLU: 0.3, J.TOOL: 0.1}],
	[1.5, {J.HX: 0.02, J.LEAN: 0.12, J.TWIST: -0.55, J.NY: 0.4, J.LX: -1.3, J.LO: 0.15, J.LI: 0.6, J.RX: -1.5, J.RO: 1.0, J.LLX: 0.6, J.LLO: 0.3, J.RLX: -0.6, J.RLO: 0.35, J.TOOL: 0.5}],
	[1.9, {J.HX: -0.01, J.LEAN: -0.08, J.TWIST: -0.7, J.NY: 0.5, J.LX: -1.5, J.LO: 0.3, J.RX: 0.4, J.RO: 0.5, J.LLX: 0.45, J.LLO: 0.3, J.RLX: -0.45, J.RLO: 0.35, J.TOOL: 1.2}],
	[2.1, {J.HZ: 0.045, J.LEAN: 0.3, J.TWIST: 0.45, J.NY: -0.4, J.LX: 0.5, J.LO: 0.8, J.RX: -1.62, J.RO: 0.0, J.RI: 0.15, J.LLX: 0.75, J.LLO: 0.2, J.RLX: -0.8, J.RLO: 0.15, J.TOOL: 1.55}],
	[2.55, {J.HZ: 0.05, J.LEAN: 0.32, J.TWIST: 0.5, J.NY: -0.45, J.LX: 0.6, J.LO: 0.9, J.RX: -1.62, J.RO: 0.0, J.RI: 0.15, J.LLX: 0.8, J.LLO: 0.2, J.RLX: -0.85, J.RLO: 0.15, J.TOOL: 1.55}],
	[3.05, {J.HX: 0.0, J.LEAN: 0.05, J.TWIST: -0.2, J.LX: -1.4, J.LO: 0.5, J.RX: -1.2, J.RO: 0.7, J.LLX: 0.0, J.LLO: 0.12, J.RLX: -0.9, J.RLO: 0.1, J.RLU: 0.35, J.TOOL: 0.5}],
	[3.3, {J.HZ: -0.01, J.LEAN: -0.38, J.TWIST: -0.3, J.NX: 0.3, J.NY: 0.2, J.LX: -1.0, J.LO: 0.95, J.RX: -0.4, J.RO: 1.25, J.LLX: 0.05, J.LLO: 0.12, J.RLX: -1.75, J.RLO: 0.05, J.TOOL: 0.3}],
	[3.55, {J.HZ: -0.01, J.LEAN: -0.36, J.TWIST: -0.3, J.NX: 0.3, J.NY: 0.2, J.LX: -1.0, J.LO: 0.95, J.RX: -0.4, J.RO: 1.25, J.LLX: 0.05, J.LLO: 0.12, J.RLX: -1.65, J.RLO: 0.05, J.TOOL: 0.3}],
	[4.0, {J.HX: 0.0, J.LEAN: 0.35, J.TWIST: 0.3, J.NX: -0.25, J.LX: -1.5, J.LO: 0.4, J.RX: -0.6, J.RO: 1.1, J.LLX: -0.85, J.LLO: 0.45, J.RLX: 0.75, J.RLO: 0.55, J.TOOL: 1.4}],
	[4.6, {J.LEAN: 0.15, J.TWIST: -0.3, J.NY: 0.2, J.LX: -0.9, J.LO: 1.2, J.RX: -0.9, J.RO: 1.2, J.LLX: -0.3, J.LLO: 0.5, J.RLX: 0.2, J.RLO: 0.5, J.TOOL: 0.2}],
	[5.1, {J.LEAN: -0.1, J.NX: -0.12, J.LX: -2.7, J.LO: 0.45, J.RX: -2.7, J.RO: 0.45, J.LLX: 0.0, J.LLO: 0.1, J.RLX: 0.0, J.RLO: 0.1, J.TOOL: -0.2}],
	[5.6, {J.LEAN: 0.12, J.NX: 0.18, J.LX: -1.65, J.LI: 0.68, J.RX: -1.65, J.RI: 0.68, J.LLO: 0.05, J.RLO: 0.05, J.TOOL: 0.0}],
	[6.0, {J.LEAN: 0.12, J.NX: 0.18, J.LX: -1.65, J.LI: 0.68, J.RX: -1.65, J.RI: 0.68, J.LLO: 0.05, J.RLO: 0.05, J.TOOL: 0.0}],
	[6.6, {J.HX: 0.012, J.LEAN: 0.08, J.TWIST: 0.35, J.NY: -0.3, J.LX: -1.75, J.LO: 0.25, J.LI: 0.15, J.RX: -0.9, J.RO: 0.75, J.LLX: -0.55, J.LLO: 0.32, J.RLX: 0.5, J.RLO: 0.42, J.TOOL: 0.75}],
]

static func _silat(p: PackedFloat32Array, t: float) -> PackedFloat32Array:
	var c := fmod(t, SILAT_LEN)
	var k := 0
	while k < SILAT.size() - 2 and c >= float(SILAT[k + 1][0]):
		k += 1
	var t0: float = SILAT[k][0]
	var w := smoothstep(0.0, 1.0, (c - t0) / (float(SILAT[k + 1][0]) - t0))
	var a: Dictionary = SILAT[k][1]
	var b: Dictionary = SILAT[k + 1][1]
	for j: int in J.COUNT:
		p[j] = lerpf(a.get(j, 0.0), b.get(j, 0.0), w)
	p[J.LLO] *= 1.45   # low, wide stances
	p[J.RLO] *= 1.45
	# a slow roll of the wrists and weight keeps the holds alive
	p[J.HX] += sin(t * 2.1) * 0.004
	p[J.LO] += sin(t * 3.0) * 0.06
	p[J.RO] += cos(t * 3.0) * 0.06
	return p

## Joint values of an animation at time t; k is the time since it began (used by one-shot moves).
static func _target(rg: Rig, anim: String, t: float, k: float) -> PackedFloat32Array:
	var p := PackedFloat32Array()
	p.resize(J.COUNT)
	p[J.LO] = 0.1
	p[J.RO] = 0.1
	p[J.LLO] = 0.06
	p[J.RLO] = 0.06
	p[J.BR] = sin(t * 2.2)
	var stride := 0.62 if rg.skirt else 1.0
	match anim:
		"walk", "run", "carry":
			var run := anim == "run"
			var ph := t * (13.0 if run else 9.0)
			var s := sin(ph)
			var c := cos(ph)
			var amp := (0.95 if run else 0.66) * stride
			p[J.LLX] = s * amp
			p[J.RLX] = -s * amp
			p[J.LLU] = maxf(0.0, -c) * (0.34 if run else 0.24)   # the swinging foot clears the ground
			p[J.RLU] = maxf(0.0, c) * (0.34 if run else 0.24)
			p[J.HY] = absf(c) * (0.03 if run else 0.012)
			p[J.HX] = c * 0.007
			p[J.ROLL] = c * 0.05
			p[J.TWIST] = s * (0.2 if run else 0.13)
			p[J.NY] = -p[J.TWIST] * 0.8
			p[J.NZ] = -p[J.ROLL] * 0.7
			p[J.NX] = sin(ph * 2.0) * 0.03 - (0.14 if run else 0.0)
			p[J.LEAN] = 0.26 if run else 0.07
			p[J.LX] = -s * (1.0 if run else 0.65) - (0.25 if run else 0.0)
			p[J.RX] = s * (1.0 if run else 0.65) - (0.25 if run else 0.0)
			if anim == "carry":
				p[J.LX] = -1.12 + sin(ph * 2.0) * 0.04
				p[J.RX] = -1.12 + sin(ph * 2.0) * 0.04
				p[J.LEAN] = -0.07
				p[J.NX] = 0.05
			elif rg.item_id in ["hoe", "rod", "spear"]:   # tool over the shoulder
				p[J.RX] = -0.78 + s * 0.08 if rg.item_id != "spear" else -0.55 + s * 0.2
				p[J.RO] = 0.16
				p[J.TOOL] = (-0.72 if rg.item_id != "spear" else 0.95) + s * 0.05
			elif rg.item_id == "basket":
				p[J.RX] = -0.35 + s * 0.1
				p[J.RO] = 0.35
				p[J.TOOL] = s * 0.1
			elif rg.item_id == "parang":
				p[J.TOOL] = p[J.RX] + 1.1
			else:
				p[J.TOOL] = 0.25
		"work":   # swing the hoe: slow lift, quick chop, a bite and a drag
			var c := fmod(t, 1.35) / 1.35
			var up := smoothstep(0.0, 0.42, c) - smoothstep(0.5, 0.62, c)
			var hit := smoothstep(0.5, 0.62, c) - smoothstep(0.78, 1.0, c)
			var bite := sin(clampf((c - 0.62) / 0.16, 0.0, 1.0) * PI) * 0.12
			p[J.LEAN] = 0.2 - up * 0.36 + hit * 0.34 - bite * 0.4
			p[J.RX] = -1.05 - up * 1.45 + hit * 0.1 + bite
			p[J.LX] = -1.3 - up * 1.1 + hit * 0.15 + bite
			p[J.LI] = 0.5
			p[J.RI] = 0.3
			p[J.TOOL] = 0.75 - up * 1.35 + hit * 1.15 - bite
			p[J.TWIST] = -up * 0.2 + hit * 0.1
			p[J.NX] = 0.12 + up * 0.1
			p[J.LLX] = -0.42 * stride
			p[J.RLX] = 0.42 * stride
			p[J.HZ] = -up * 0.018 + hit * 0.02
			p[J.HY] = up * 0.008
		"harvest":   # bend, gather with the left, cut with the right, then lift the sheaf
			var c := fmod(t, 1.9) / 1.9
			var cut := sin(c * TAU * 2.0) * (1.0 - smoothstep(0.62, 0.72, c))
			var rise := smoothstep(0.66, 0.8, c) - smoothstep(0.86, 1.0, c)
			p[J.LEAN] = 0.62 - rise * 0.4
			p[J.TWIST] = cut * 0.16 + rise * 0.25
			p[J.RX] = -0.95 + cut * 0.4 + rise * 0.3
			p[J.RI] = 0.2 + cut * 0.4
			p[J.LX] = -1.05 - rise * 0.6
			p[J.LI] = 0.25 - cut * 0.15
			p[J.TOOL] = 1.05 + cut * 0.3 - rise * 0.6
			p[J.NX] = -0.12 + rise * 0.1
			p[J.LLX] = -0.35 * stride
			p[J.RLX] = 0.3 * stride
			p[J.LLO] = 0.16
			p[J.RLO] = 0.16
		"fish":   # watch the float, a twitch now and then, an occasional strike
			var c := fmod(t, 6.0)
			var strike := smoothstep(4.6, 4.8, c) - smoothstep(5.1, 5.8, c)
			p[J.RX] = -1.12 + sin(t * 1.6) * 0.05 - strike * 0.5
			p[J.LX] = -1.2 + sin(t * 1.6) * 0.05 - strike * 0.4
			p[J.LI] = 0.62
			p[J.RI] = 0.2
			p[J.TOOL] = 0.95 + sin(t * 1.6) * 0.05 - strike * 0.7
			p[J.LEAN] = 0.05 - strike * 0.24
			p[J.NX] = 0.16 - strike * 0.1
			p[J.NY] = sin(t * 0.6) * 0.12
			p[J.LLX] = -0.25
			p[J.RLX] = 0.2
			p[J.HX] = sin(t * 0.8) * 0.006
		"throw":   # wind up, step through, release half a second in, follow through
			var c := fmod(k, 1.1)
			var wind := smoothstep(0.0, 0.26, c) - smoothstep(0.34, 0.48, c)
			var rel := smoothstep(0.34, 0.5, c) - smoothstep(0.75, 1.1, c)
			p[J.RX] = -1.0 - wind * 1.75 + rel * 0.15
			p[J.RO] = 0.12 + wind * 0.35
			p[J.RI] = rel * 0.4
			p[J.LX] = -0.4 - wind * 1.1 + rel * 1.0
			p[J.LO] = 0.2 + rel * 0.5
			p[J.TWIST] = -wind * 0.65 + rel * 0.6
			p[J.NY] = wind * 0.6 - rel * 0.5
			p[J.LEAN] = -wind * 0.22 + rel * 0.38
			p[J.HZ] = -wind * 0.02 + rel * 0.035
			p[J.LLX] = -0.25 - wind * 0.35 - rel * 0.45
			p[J.LLU] = wind * 0.2
			p[J.RLX] = 0.3 + rel * 0.45
			p[J.TOOL] = 1.45 + rel * 0.3
		"silat":
			p = _silat(p, t)
			p[J.BR] = sin(t * 2.2)
		"attack":   # coil, lunge, recover
			var c := fmod(k * 1.6, 1.0)
			var coil := smoothstep(0.0, 0.25, c) - smoothstep(0.3, 0.42, c)
			var hit := smoothstep(0.3, 0.44, c) - smoothstep(0.62, 1.0, c)
			var chop := 1.0 if rg.item_id != "keris" else 0.0
			p[J.LEAN] = 0.1 - coil * 0.22 + hit * 0.3
			p[J.TWIST] = -0.1 - coil * 0.5 + hit * 0.65
			p[J.NY] = 0.1 + coil * 0.45 - hit * 0.55
			p[J.RX] = -0.9 + (coil * -1.7 + hit * -0.35) * chop + (coil * 1.0 - hit * 0.72) * (1.0 - chop)
			p[J.RO] = 0.25 + coil * 0.3 - hit * 0.2
			p[J.TOOL] = lerpf(1.1 + hit * 0.42, 0.7 - coil * 1.2 + hit * 1.1, chop)
			p[J.LX] = -1.25 + hit * 1.5
			p[J.LO] = 0.3 + hit * 0.45
			p[J.LLX] = 0.35 + hit * 0.35
			p[J.RLX] = -0.35 - hit * 0.4
			p[J.LLO] = 0.18
			p[J.RLO] = 0.18
			p[J.HZ] = -coil * 0.015 + hit * 0.045
		"cheer":   # crouch, leap, both fists up
			var c := fmod(t * 1.5, 1.0)
			var air := maxf(0.0, sin((c - 0.25) / 0.6 * PI)) if c > 0.25 and c < 0.85 else 0.0
			var sq := maxf(0.0, cos((c - 0.12) * TAU * 1.6)) * (1.0 - air) if c < 0.3 or c > 0.85 else 0.0
			p[J.HY] = air * 0.075
			p[J.LEAN] = sq * 0.16 - air * 0.1
			p[J.LX] = -2.75 + sq * 0.7
			p[J.RX] = -2.75 + sq * 0.7
			p[J.LO] = 0.42 + sin(t * 9.0) * 0.1
			p[J.RO] = 0.42 - sin(t * 9.0) * 0.1
			p[J.LLX] = sq * 0.5
			p[J.RLX] = -sq * 0.5
			p[J.LLO] = 0.12 + air * 0.3
			p[J.RLO] = 0.12 + air * 0.3
			p[J.NX] = -0.2 * air
			p[J.NZ] = sin(t * 4.7) * 0.1
			p[J.TOOL] = 0.0
		"sit":
			p[J.LLX] = -1.45
			p[J.RLX] = -1.4
			p[J.LLO] = 0.25
			p[J.RLO] = 0.25
			p[J.HY] = -0.095
			p[J.LEAN] = 0.14 + sin(t * 1.8) * 0.03
			p[J.LX] = -0.55
			p[J.RX] = -0.55
			p[J.NX] = 0.2 + sin(t * 1.8) * 0.04
		_:   # idle: breathe, shift the weight, look about
			var sh := sin(t * 0.75)
			p[J.HX] = sh * 0.007
			p[J.ROLL] = -sh * 0.03
			p[J.NZ] = sh * 0.05
			p[J.NY] = smoothstep(0.35, 0.8, sin(t * 0.47)) * 0.5 - smoothstep(0.35, 0.8, sin(t * 0.47 + 2.6)) * 0.5
			p[J.NX] = sin(t * 1.1) * 0.03
			p[J.LX] = sin(t * 2.2 - 0.6) * 0.04
			p[J.RX] = sin(t * 2.2 - 0.6) * 0.04
			match rg.rest:
				"staff":   # leaning on the tool
					p[J.RX] = -0.5
					p[J.RO] = 0.55
					p[J.TOOL] = -0.03
				"shoulder":
					p[J.RX] = -0.8
					p[J.RO] = 0.14
					p[J.TOOL] = -0.6
				"hold":
					p[J.RX] = -0.55
					p[J.RO] = 0.3
					p[J.TOOL] = sin(t * 1.5) * 0.05
				"clasp":
					p[J.LX] = -0.92
					p[J.RX] = -0.92
					p[J.LO] = 0.02
					p[J.RO] = 0.02
					p[J.LI] = 0.78
					p[J.RI] = 0.78
				"fan":   # fluttering her fan
					p[J.RX] = -1.0
					p[J.RO] = 0.5
					p[J.RI] = 0.15 + sin(t * 5.0) * 0.12
					p[J.TOOL] = -0.12
					p[J.LX] = -0.55
					p[J.LI] = 0.6
				"proud":   # feet apart, chest out, fists ready
					p[J.LLO] = 0.24
					p[J.RLO] = 0.24
					p[J.LEAN] = -0.05
					p[J.LX] = -0.38
					p[J.RX] = -0.38
					p[J.LO] = 0.5
					p[J.RO] = 0.5
				"ready":
					p[J.LLO] = 0.2
					p[J.RLO] = 0.2
					p[J.LEAN] = 0.06
					p[J.LO] = 0.42
					p[J.RX] = -0.75
					p[J.RO] = 0.3
					p[J.TOOL] = 0.35 + sin(t * 2.2) * 0.06
	return p

## Pose a character for an animation at time t (seconds). Changing animation blends over a quarter second.
static func pose(n: Node3D, anim: String, t: float) -> void:
	var rg: Rig = n.get_meta("rig")
	if rg.anim != anim:
		if rg.anim != "":
			rg.t0 = t
			rg.off = rg.cur.duplicate()   # remembered until the first new frame is known
		rg.prev = rg.anim
		rg.anim = anim
		_equip(rg, anim)
		if not rg.off.is_empty():
			var first := _target(rg, anim, t, 0.0)
			for j in J.COUNT:
				rg.off[j] -= first[j]
	var since := t - rg.t0
	var p := _target(rg, anim, t, since)
	if not rg.off.is_empty():
		var w := 1.0 - smoothstep(0.0, 0.25, since)
		if w > 0.0 and since >= 0.0:
			for j in J.COUNT:
				p[j] += rg.off[j] * w
		else:
			rg.off = PackedFloat32Array()
	rg.cur = p
	# a thrown spear is gone from the hand for a moment
	rg.item.visible = not (rg.kind in ["pemburu", "jaafar"] and ((anim == "throw" and fmod(since, 1.1) > 0.48) or (rg.prev == "throw" and anim == "idle" and since < 0.7)))
	# legs, and a pelvis height that keeps the lower foot on the ground
	var bl := Basis.from_euler(Vector3(p[J.LLX], p[J.TWIST] * 0.3, -p[J.LLO]))
	var br := Basis.from_euler(Vector3(p[J.RLX], p[J.TWIST] * 0.3, p[J.RLO]))
	var kl := 1.0 - p[J.LLU]
	var kr := 1.0 - p[J.RLU]
	var reach := maxf(bl.y.y * kl, br.y.y * kr) if anim != "sit" else 1.0
	var pel := Vector3(p[J.HX], HIP * reach + p[J.HY], p[J.HZ])
	var tb := Basis.from_euler(Vector3(p[J.LEAN], p[J.TWIST], p[J.ROLL]))
	var piv := Vector3(0, HIP, 0)
	var br_s := 1.0 + p[J.BR] * 0.009
	rg.body.transform = Transform3D(tb * Basis.from_scale(Vector3(1.0 + p[J.BR] * 0.006, br_s, 1.0 + p[J.BR] * 0.012)), pel - tb * piv)
	var lift := Vector3(0, p[J.BR] * 0.0022, 0)
	var sl := pel + tb * (Vector3(-SHOULDER.x, SHOULDER.y, 0) + lift - piv)
	var sr := pel + tb * (SHOULDER + lift - piv)
	rg.al.transform = Transform3D(tb * Basis.from_euler(Vector3(p[J.LX], p[J.LI], -p[J.LO])), sl)
	rg.ar.transform = Transform3D(tb * Basis.from_euler(Vector3(p[J.RX], -p[J.RI], p[J.RO])), sr)
	rg.head.transform = Transform3D(tb * Basis.from_euler(Vector3(p[J.NX] - p[J.LEAN] * 0.45, p[J.NY], p[J.NZ])), pel + tb * (Vector3(0, NECK, 0) + lift - piv))
	var hb := Basis(Vector3.UP, p[J.TWIST] * 0.3)
	rg.ll.transform = Transform3D(bl * Basis.from_scale(Vector3(1, kl, 1)), pel + hb * Vector3(-0.045, 0, 0))
	rg.lr.transform = Transform3D(br * Basis.from_scale(Vector3(1, kr, 1)), pel + hb * Vector3(0.045, 0, 0))
	if rg.shown != "":
		rg.item.basis = rg.ar.basis.inverse() * tb * Basis.from_euler(Vector3(p[J.TOOL], 0, 0))
		if rg.shown == "sickle":   # cuts sideways
			rg.item.basis *= Basis(Vector3.UP, -PI * 0.5)

# ---------- animals ----------

# legs: hip height. front / back: leg positions [half-spacing, z]. head: pivot of the head and neck.
# graze: how far the head comes down when feeding. big: enlarged heads keep them cute.
const ANIMALS := {
	"rusa": {"legs": 0.215, "front": [0.048, 0.125], "back": [0.05, -0.135], "head": Vector3(0, 0.32, 0.17), "tail": Vector3(0, 0.315, -0.215), "graze": 1.25, "step": 0.55, "big": 1.2},
	"kancil": {"legs": 0.11, "front": [0.028, 0.055], "back": [0.031, -0.062], "head": Vector3(0, 0.155, 0.078), "tail": Vector3(0, 0.16, -0.104), "graze": 0.75, "step": 0.6, "big": 1.32},
	"harimau": {"legs": 0.17, "front": [0.078, 0.165], "back": [0.074, -0.185], "head": Vector3(0, 0.3, 0.215), "tail": Vector3(0, 0.29, -0.285), "graze": 0.4, "step": 0.55, "big": 1.14},
	"ayam": {"legs": 0.062, "front": [0.024, 0.0], "back": [], "head": Vector3(0, 0.105, 0.04), "tail": Vector3(0, 0.115, -0.055), "graze": 1.25, "step": 0.7, "big": 1.25},
	"kerbau": {"legs": 0.17, "front": [0.082, 0.17], "back": [0.082, -0.175], "head": Vector3(0, 0.325, 0.235), "tail": Vector3(0, 0.33, -0.265), "graze": 0.75, "step": 0.42, "big": 1.08},
}

class Beast extends RefCounted:
	var kind := ""
	var head: MeshInstance3D
	var tail: MeshInstance3D
	var mv := 0.0      # smoothed speed
	var last := -1.0

## Big glossy animal eyes with a sparkle.
static func _eyes(h: MB, l: Loft, u: float, a: float, r: float, iris := Color(0.13, 0.08, 0.06), white := Color(-1, 0, 0)) -> void:
	for s: float in [-1.0, 1.0]:
		var aa := PI * 0.5 + s * a
		if white.r >= 0.0:
			l.dot(h, u, aa, r * 1.3, r * 1.25, white, 0.004, 8)
		l.dot(h, u, aa, r, r * 1.1, iris, 0.006, 8, MB.GLAZE, r * 0.25)
		l.dot(h, u - r * 0.8, aa - s * 0.12, r * 0.32, r * 0.32, Color.WHITE, 0.008 + r * 0.2, 5)

## Ear: a cupped leaf with a paler inside, growing from p and turned by rot.
static func _ear(h: MB, p: Vector3, rot: Vector3, w: float, ln: float, col: Color, inner: Color) -> void:
	_turn(h, p, rot)
	var l := Loft.new([[0.0, 0, w * 0.4, w * 0.3], [ln * 0.4, 0, w, w * 0.32], [ln * 0.8, 0, w * 0.6, w * 0.22], [ln, 0, 0.001, 0.001]])
	l.skin(h, 6, 4, col)
	l.line(h, 0.45, FRONT, [Vector2(0, -ln * 0.3), Vector2(0, 0), Vector2(0, ln * 0.35)], w * 1.25, inner, 0.0035, 0.3)
	h.reset()

static func _animal_meshes(kind: String) -> Dictionary:
	var key := "animal:" + kind
	if _cache.has(key):
		return _cache[key]
	var b := MB.new()   # body
	var h := MB.new()   # head and neck, origin at the pivot
	var t := MB.new()   # tail
	var f := MB.new()   # front leg
	var k := MB.new()   # hind leg
	match kind:
		"harimau":
			var fur := MB.C("f0912a")
			var pale := MB.C("fff0d6")
			var bl := Loft.new([[0.285, -0.3, 0.004, 0.004], [0.275, -0.285, 0.062, 0.062], [0.262, -0.225, 0.107, 0.105], [0.252, -0.1, 0.104, 0.1], [0.256, 0.03, 0.112, 0.108], [0.268, 0.14, 0.123, 0.122], [0.282, 0.22, 0.1, 0.1], [0.29, 0.265, 0.05, 0.05], [0.29, 0.275, 0.004, 0.004]])
			bl.skin(b, 12, 10, fur, MB.COL, pale)
			for j in 9:   # flank stripes, forked in pairs from the spine down
				var u := 0.16 + j * 0.077
				for s: float in [-1.0, 1.0]:
					bl.band(b, u, PI * 0.5 + s * 0.05, PI * 0.5 + s * (1.55 + 0.25 * (j % 2)), 0.026 if j % 2 == 0 else 0.019, INK, 0.0045, 0.12, MB.COL, 4, 0.035)
			for s: float in [-1.0, 1.0]:   # haunch and shoulder muscle
				_ball(b, 0.076, s * 0.066, 0.232, -0.19, fur, MB.COL, Vector3(0.72, 1.15, 1.05), 7, 5)
				_ball(b, 0.073, s * 0.074, 0.24, 0.16, fur, MB.COL, Vector3(0.72, 1.15, 0.95), 7, 5)
			var hl := Loft.new([[-0.02, -0.03, 0.07, 0.07], [0.02, 0.01, 0.115, 0.105], [0.04, 0.07, 0.137, 0.12], [0.034, 0.13, 0.126, 0.108], [0.014, 0.175, 0.085, 0.074], [0.0, 0.205, 0.06, 0.05], [-0.004, 0.226, 0.034, 0.028], [-0.004, 0.232, 0.002, 0.002]])
			hl.skin(h, 14, 10, fur, MB.COL, pale)
			for s: float in [-1.0, 1.0]:
				_ball(h, 0.043, s * 0.092, 0.142, 0.05, fur, MB.COL, Vector3(1, 1, 0.5), 8, 5)
				_ball(h, 0.027, s * 0.093, 0.141, 0.065, MB.C("5a2f22"), MB.COL, Vector3(1, 1, 0.4), 6, 4)
				_ball(h, 0.034, s * 0.03, -0.012, 0.2, pale, MB.COL, Vector3(1, 0.8, 1), 8, 5)   # muzzle pads
				hl.dot(h, 0.52, PI * 0.5 + s * 0.52, 0.026, 0.017, pale, 0.0035, 7)   # white brow patch
				hl.dot(h, 0.45, PI * 0.5 + s * 1.62, 0.034, 0.03, pale, 0.0035, 8)     # white cheek
				for j in 3:   # cheek and crown stripes
					hl.band(h, 0.27 + j * 0.095, PI * 0.5 + s * (1.02 + j * 0.03), PI * 0.5 + s * (1.75 - j * 0.12), 0.0155, INK, 0.006, 0.1, MB.COL, 4)
			for j in 3:
				hl.band(h, 0.44 + j * 0.055, PI * 0.5 - 0.42 + j * 0.09, PI * 0.5 + 0.42 - j * 0.09, 0.0125, INK, 0.005, 0.2, MB.COL, 4)
			for j in 2:   # nape stripes, seen from above
				hl.band(h, 0.2 + j * 0.1, PI * 0.5 - 0.6, PI * 0.5 + 0.6, 0.017, INK, 0.006, 0.1, MB.COL, 4)
			_eyes(h, hl, 0.585, 0.62, 0.0185, INK, MB.C("ffd24a"))
			_ball(h, 0.02, 0, 0.012, 0.226, MB.C("d8605a"), MB.GLAZE, Vector3(1.2, 0.75, 0.6), 7, 4)
			_ball(h, 0.026, 0, -0.042, 0.182, pale, MB.COL, Vector3(1.1, 0.6, 1), 7, 4)   # chin
			for s: float in [-1.0, 1.0]:
				h.cyl(0.0065, 0.001, 0.022, s * 0.024, -0.052, 0.214, Color.WHITE, MB.COL, 4)   # fangs
			var cols: Array = []
			var pts: Array = []
			var rad: Array = []
			for j in 11:
				var w := j / 10.0
				pts.append(Vector3(sin(w * 2.6) * 0.035, -0.115 * sin(w * PI * 0.62) + 0.21 * w * w, -0.27 * sin(w * 1.75)))
				rad.append(0.0235 - w * 0.005 if j < 10 else 0.003)
				cols.append(INK if j % 3 == 2 or j > 8 else fur)
			_limb(t, pts, rad, cols, MB.COL, 5)
			_limb(f, [Vector3(0, 0.05, 0), Vector3(0, 0, 0), Vector3(0, -0.07, -0.006), Vector3(0, -0.13, 0), Vector3(0, -0.155, 0.004)], [0.03, 0.047, 0.039, 0.034, 0.03], fur, MB.COL, 7)
			_limb(k, [Vector3(0, 0.05, 0.01), Vector3(0, 0, 0.012), Vector3(0, -0.06, 0.012), Vector3(0, -0.105, -0.016), Vector3(0, -0.155, 0.0)], [0.03, 0.05, 0.04, 0.029, 0.03], fur, MB.COL, 7)
			for m: MB in [f, k]:
				_ball(m, 0.041, 0, -0.146, 0.016, pale, MB.COL, Vector3(0.95, 0.58, 1.2), 8, 5)
				for j in 2:
					_limb(m, [Vector3(0, -0.036 - j * 0.045, 0), Vector3(0, -0.05 - j * 0.045, 0)], [0.0455 - j * 0.004, 0.0445 - j * 0.004], INK, MB.COL, 6)
		"rusa":
			var fur := MB.C("bd7238")
			var pale := MB.C("f8e4c2")
			var bl := Loft.new([[0.3, -0.225, 0.003, 0.003], [0.292, -0.212, 0.045, 0.048], [0.272, -0.15, 0.083, 0.086], [0.26, -0.04, 0.083, 0.082], [0.262, 0.06, 0.084, 0.086], [0.278, 0.14, 0.074, 0.082], [0.302, 0.19, 0.05, 0.055], [0.312, 0.205, 0.004, 0.004]])
			bl.skin(b, 12, 10, fur, MB.COL, pale)
			for s: float in [-1.0, 1.0]:
				_ball(b, 0.058, s * 0.045, 0.248, -0.14, fur, MB.COL, Vector3(0.75, 1.15, 1.05), 8, 5)
				_ball(b, 0.05, s * 0.05, 0.248, 0.122, fur, MB.COL, Vector3(0.7, 1.15, 0.95), 8, 5)
				for j in 11:   # rows of cream spots
					bl.dot(b, 0.24 + (j % 6) * 0.083 + (0.04 if j > 5 else 0.0), PI * 0.5 + s * (0.42 if j < 6 else 0.88), 0.0115, 0.0125, Color(1.0, 0.94, 0.8), 0.005, 6)
			bl.dot(b, 0.09, PI * 0.5, 0.036, 0.026, pale, 0.004, 8)
			bl.band(b, 0.45, PI * 0.5 - 0.09, PI * 0.5 + 0.09, 0.27, fur.darkened(0.35), 0.0035, 1.0, MB.COL, 2)
			var nl := Loft.new([[-0.06, -0.04, 0.052, 0.062], [0.0, 0.0, 0.05, 0.056], [0.06, 0.03, 0.04, 0.045], [0.11, 0.045, 0.036, 0.04]])
			nl.skin(h, 9, 5, fur, MB.COL, pale)
			var hl := Loft.new([[0.14, -0.012, 0.003, 0.003], [0.138, 0.0, 0.045, 0.043], [0.142, 0.045, 0.069, 0.064], [0.133, 0.09, 0.058, 0.053], [0.114, 0.135, 0.036, 0.034], [0.103, 0.166, 0.029, 0.027], [0.1, 0.18, 0.003, 0.003]])
			hl.skin(h, 12, 9, fur, MB.COL, pale)
			_eyes(h, hl, 0.43, 0.98, 0.0175)
			_ball(h, 0.0165, 0, 0.115, 0.178, INK, MB.GLAZE, Vector3(1.2, 0.8, 0.7), 6, 4)
			for s: float in [-1.0, 1.0]:
				hl.dot(h, 0.46, PI * 0.5 + s * 0.5, 0.0125, 0.0085, pale, 0.0035, 6)
				_ear(h, Vector3(s * 0.055, 0.17, 0.015), Vector3(-0.25, 0, -s * 1.05), 0.028, 0.092, fur.darkened(0.1), MB.C("f2c0a0"))
				var ant := MB.C("f0dcb0")
				_limb(h, [Vector3(s * 0.026, 0.19, 0.03), Vector3(s * 0.05, 0.25, 0.0), Vector3(s * 0.092, 0.305, -0.01), Vector3(s * 0.098, 0.365, 0.02), Vector3(s * 0.078, 0.4, 0.04)], [0.0135, 0.012, 0.0105, 0.0085, 0.002], ant, MB.COL, 5)
				_limb(h, [Vector3(s * 0.037, 0.217, 0.018), Vector3(s * 0.05, 0.24, 0.055), Vector3(s * 0.05, 0.272, 0.08)], [0.01, 0.008, 0.002], ant, MB.COL, 4)
				_limb(h, [Vector3(s * 0.092, 0.305, -0.01), Vector3(s * 0.125, 0.335, -0.025), Vector3(s * 0.135, 0.372, -0.02)], [0.009, 0.0075, 0.002], ant, MB.COL, 4)
			_limb(t, [Vector3(0, 0, 0.01), Vector3(0, 0.004, -0.02), Vector3(0, -0.03, -0.042), Vector3(0, -0.062, -0.042)], [0.012, 0.021, 0.02, 0.003], [fur, fur, pale, pale], MB.COL, 6)
			_limb(f, [Vector3(0, 0.04, 0), Vector3(0, 0, 0), Vector3(0, -0.09, 0.003), Vector3(0, -0.105, 0.005), Vector3(0, -0.18, 0), Vector3(0, -0.188, 0)], [0.022, 0.031, 0.018, 0.0195, 0.0145, 0.016], [fur, fur, fur, fur, pale, pale], MB.COL, 6)
			_limb(k, [Vector3(0, 0.04, 0.01), Vector3(0, 0, 0.012), Vector3(0, -0.065, 0.012), Vector3(0, -0.11, -0.022), Vector3(0, -0.18, -0.002), Vector3(0, -0.188, 0)], [0.024, 0.037, 0.024, 0.0175, 0.0145, 0.016], [fur, fur, fur, fur, pale, pale], MB.COL, 6)
			for m: MB in [f, k]:
				_limb(m, [Vector3(0, -0.182, 0), Vector3(0, -0.198, 0.004), Vector3(0, -0.215, 0.009)], [0.0155, 0.02, 0.0225], INK.lightened(0.08), MB.COL, 6)
		"kancil":
			# the legendary white mouse-deer: pearl coat, gold hooves, a glowing star on the brow
			var fur := MB.C("f6eedf")
			var blush := MB.C("ffd9c8")
			var bl := Loft.new([[0.155, -0.112, 0.003, 0.003], [0.15, -0.104, 0.028, 0.03], [0.142, -0.068, 0.051, 0.053], [0.134, -0.015, 0.049, 0.05], [0.137, 0.04, 0.046, 0.05], [0.147, 0.078, 0.032, 0.036], [0.152, 0.09, 0.003, 0.003]])
			bl.skin(b, 11, 9, fur, MB.COL, Color(-1, 0, 0), 0.0, 1.0, 0.24)
			for s: float in [-1.0, 1.0]:
				_ball(b, 0.034, s * 0.026, 0.13, -0.062, fur, MB.COL, Vector3(0.75, 1.1, 1.05), 7, 5, 0.0, 0, 0.12)
				for j in 4:
					bl.dot(b, 0.27 + j * 0.12, PI * 0.5 + s * (0.55 + 0.25 * (j % 2)), 0.0075, 0.0075, Color(1.0, 0.78, 0.3), 0.004, 5, MB.FIRE)
			b.torus(0.031, 0.0055, 0, 0.162, 0.07, GOLD, MB.GOLD, 10, 4, Vector3(0.75, 0, 0))   # gold collar
			var nl := Loft.new([[-0.03, -0.015, 0.031, 0.034], [0.01, 0.006, 0.028, 0.031], [0.045, 0.018, 0.024, 0.026]])
			nl.skin(h, 8, 3, fur, MB.COL, Color(-1, 0, 0), 0.0, 1.0, 0.24)
			var hl := Loft.new([[0.065, -0.022, 0.003, 0.003], [0.064, -0.014, 0.034, 0.033], [0.066, 0.018, 0.05, 0.047], [0.059, 0.05, 0.039, 0.036], [0.048, 0.078, 0.021, 0.02], [0.045, 0.094, 0.003, 0.003]])
			hl.skin(h, 11, 8, fur, MB.COL, Color(-1, 0, 0), 0.0, 1.0, 0.24)
			_eyes(h, hl, 0.44, 0.92, 0.0155)
			_ball(h, 0.0095, 0, 0.052, 0.093, MB.C("e88a80"), MB.GLAZE, Vector3(1.2, 0.8, 0.7), 5, 4)
			hl.dot(h, 0.42, PI * 0.5, 0.0095, 0.015, Color(1.0, 0.8, 0.35), 0.005, 4, MB.FIRE)
			for s: float in [-1.0, 1.0]:
				hl.dot(h, 0.6, PI * 0.5 + s * 1.3, 0.0095, 0.0065, blush, 0.0035, 5)
				_ear(h, Vector3(s * 0.034, 0.095, -0.002), Vector3(-0.2, -s * 0.35, -s * 0.9), 0.026, 0.06, fur, MB.C("ffb8a8"))
			_limb(t, [Vector3(0, 0, 0.006), Vector3(0, 0.014, -0.014), Vector3(0, 0.038, -0.014)], [0.008, 0.014, 0.002], fur, MB.COL, 5)
			_limb(f, [Vector3(0, 0.02, 0), Vector3(0, 0, 0), Vector3(0, -0.05, 0.002), Vector3(0, -0.095, 0)], [0.012, 0.017, 0.0095, 0.0085], fur, MB.COL, 5, 0.12)
			_limb(k, [Vector3(0, 0.02, 0.004), Vector3(0, 0, 0.006), Vector3(0, -0.032, 0.006), Vector3(0, -0.058, -0.01), Vector3(0, -0.095, 0)], [0.012, 0.021, 0.0135, 0.0095, 0.0085], fur, MB.COL, 5, 0.12)
			for m: MB in [f, k]:
				_limb(m, [Vector3(0, -0.092, 0), Vector3(0, -0.11, 0.004)], [0.0095, 0.0125], GOLD, MB.GOLD, 5)
		"kerbau":
			var hide := MB.C("625b60")
			var pale := MB.C("9a8f98")
			var bl := Loft.new([[0.3, -0.285, 0.004, 0.004], [0.29, -0.27, 0.07, 0.072], [0.272, -0.2, 0.127, 0.122], [0.254, -0.06, 0.142, 0.13], [0.258, 0.06, 0.138, 0.13], [0.278, 0.16, 0.12, 0.122], [0.3, 0.225, 0.082, 0.085], [0.31, 0.255, 0.004, 0.004]])
			bl.skin(b, 14, 10, hide, MB.COL, pale)
			for s: float in [-1.0, 1.0]:
				_ball(b, 0.082, s * 0.078, 0.232, -0.18, hide, MB.COL, Vector3(0.7, 1.12, 1.0), 9, 6)
				_ball(b, 0.078, s * 0.082, 0.238, 0.165, hide, MB.COL, Vector3(0.7, 1.15, 0.92), 9, 6)
			bl.band(b, 0.79, PI * 0.5 + 2.55, PI * 0.5 - 2.55, 0.026, MB.C("e8c890"), 0.007, 1.0, MB.COL, 12)   # rope collar
			var hl := Loft.new([[0.0, -0.06, 0.07, 0.075], [0.004, -0.01, 0.083, 0.086], [0.012, 0.045, 0.092, 0.086], [-0.002, 0.095, 0.078, 0.072], [-0.024, 0.14, 0.062, 0.055], [-0.038, 0.175, 0.062, 0.05], [-0.044, 0.196, 0.04, 0.032], [-0.045, 0.202, 0.003, 0.003]])
			hl.skin(h, 12, 11, hide, MB.COL, pale)
			hl.shell(h, 0.0, TAU, 0.74, 1.0, 0.003, 12, 3, MB.C("c8b4b4"))   # soft muzzle
			for s: float in [-1.0, 1.0]:
				hl.dot(h, 0.88, PI * 0.5 + s * 0.6, 0.0105, 0.008, INK, 0.007, 6)
				_ear(h, Vector3(s * 0.082, 0.035, 0.0), Vector3(-0.2, 0, -s * 1.85), 0.03, 0.088, hide.darkened(0.1), MB.C("d8a8a0"))
				var hc := MB.C("4a4038")
				_limb(h, [Vector3(s * 0.05, 0.072, 0.012), Vector3(s * 0.115, 0.092, -0.005), Vector3(s * 0.178, 0.12, -0.04), Vector3(s * 0.2, 0.17, -0.09), Vector3(s * 0.168, 0.212, -0.128)], [0.03, 0.028, 0.0235, 0.016, 0.002], [hc.lightened(0.25), hc.lightened(0.1), hc, hc.darkened(0.1), hc.darkened(0.2)], MB.COL, 7)
			_eyes(h, hl, 0.47, 0.92, 0.0165)
			_ball(h, 0.04, 0, 0.1, 0.012, hide.darkened(0.3), MB.COL, Vector3(1.1, 0.5, 1.0), 7, 4)   # tuft
			h.torus(0.013, 0.0035, 0, -0.058, 0.196, GOLD, MB.GOLD, 8, 3, Vector3(PI * 0.5, 0, 0))   # nose ring
			_limb(t, [Vector3(0, 0, 0.01), Vector3(0, -0.02, -0.022), Vector3(0.006, -0.1, -0.036), Vector3(0.008, -0.145, -0.034), Vector3(0.008, -0.17, -0.034), Vector3(0.008, -0.2, -0.03)], [0.014, 0.0135, 0.0085, 0.009, 0.018, 0.002], [hide, hide, hide, INK, INK, INK], MB.COL, 6)
			_limb(f, [Vector3(0, 0.05, 0), Vector3(0, 0, 0), Vector3(0, -0.075, 0.002), Vector3(0, -0.09, 0.004), Vector3(0, -0.13, 0)], [0.035, 0.05, 0.035, 0.037, 0.031], [hide, hide, hide, hide, pale], MB.COL, 7)
			_limb(k, [Vector3(0, 0.05, 0.01), Vector3(0, 0, 0.012), Vector3(0, -0.055, 0.01), Vector3(0, -0.09, -0.014), Vector3(0, -0.13, 0)], [0.035, 0.054, 0.04, 0.032, 0.031], [hide, hide, hide, hide, pale], MB.COL, 7)
			for m: MB in [f, k]:
				_limb(m, [Vector3(0, -0.125, 0), Vector3(0, -0.148, 0.004), Vector3(0, -0.17, 0.01)], [0.033, 0.039, 0.043], INK.lightened(0.1), MB.COL, 7)
				_ball(m, 0.036, 0, -0.17, 0.012, INK, MB.COL, Vector3(1, 0.05, 1), 5, 2)
		"ayam":
			# junglefowl cock: golden hackle, russet back, green-black breast and plumes
			var bl := Loft.new([[0.1, -0.078, 0.003, 0.003], [0.096, -0.066, 0.022, 0.024], [0.086, -0.03, 0.042, 0.04], [0.084, 0.01, 0.044, 0.044], [0.092, 0.042, 0.032, 0.034], [0.1, 0.058, 0.003, 0.003]])
			bl.skin(b, 8, 6, MB.C("c0441e"), MB.COL, MB.C("1f4a3c"))
			for s: float in [-1.0, 1.0]:   # folded wings
				_turn(b, Vector3(s * 0.042, 0.092, -0.006), Vector3(0.12, 0, s * 0.12))
				_ball(b, 0.034, 0, 0, 0, MB.C("e07a24"), MB.COL, Vector3(0.32, 0.72, 1.15), 6, 4)
				_ball(b, 0.022, s * 0.004, -0.008, -0.02, MB.C("1f5a4a"), MB.COL, Vector3(0.4, 0.5, 1.2), 4, 3)
				b.reset()
			_limb(h, [Vector3(0, -0.02, -0.014), Vector3(0, 0.012, 0.0), Vector3(0, 0.048, 0.01), Vector3(0, 0.062, 0.012)], [0.034, 0.03, 0.019, 0.012], [MB.C("e8902a"), MB.C("f4b03a"), MB.C("f0982c"), MB.C("e07a24")], MB.COL, 7)
			_ball(h, 0.0215, 0, 0.068, 0.016, MB.C("dc4a28"), MB.COL, Vector3(0.9, 1, 1.05), 6, 4)
			_limb(h, [Vector3(0, 0.068, 0.034), Vector3(0, 0.064, 0.056)], [0.0095, 0.0012], MB.C("f4cc4a"), MB.COL, 4)
			for s: float in [-1.0, 1.0]:
				_ball(h, 0.0062, s * 0.0175, 0.073, 0.024, INK, MB.GLAZE, Vector3.ONE, 5, 3)
				_ball(h, 0.0085, s * 0.008, 0.046, 0.034, MB.C("e02820"), MB.COL, Vector3(0.6, 1.3, 0.8), 4, 3)
			h.extrude(PackedVector2Array([Vector2(-0.022, 0), Vector2(0.02, 0), Vector2(0.022, 0.018), Vector2(0.006, 0.03), Vector2(-0.014, 0.026), Vector2(-0.028, 0.012)]), 0.007, 0, 0.082, 0.01, MB.C("e82a20"), MB.COL, Vector3(0, -PI * 0.5, 0))
			for j in 5:   # arching sickle feathers
				var s := (j - 2) * 0.5
				var hi := 0.075 - absf(s) * 0.022
				_limb(t, [Vector3(s * 0.008, -0.012, 0.012), Vector3(s * 0.018, hi * 0.75, -0.018), Vector3(s * 0.026, hi, -0.052), Vector3(s * 0.032, hi * 0.55, -0.088)], [0.008, 0.011, 0.0095, 0.001], MB.C("1f6a54") if j % 2 == 0 else MB.C("26405a"), MB.COL, 4)
			var shank := MB.C("eab840")
			_limb(f, [Vector3(0, 0.012, 0), Vector3(0, -0.018, -0.002), Vector3(0, -0.02, -0.002), Vector3(0, -0.058, 0)], [0.016, 0.012, 0.0055, 0.005], [MB.C("1f4a3c"), MB.C("1f4a3c"), shank, shank], MB.COL, 5)
			for j in 3:
				_limb(f, [Vector3(0, -0.057, 0), Vector3(sin((j - 1) * 0.6) * 0.024, -0.059, cos((j - 1) * 0.6) * 0.024)], [0.0048, 0.002], shank, MB.COL, 3)
	var d := {"body": b.build(), "head": h.build(), "tail": t.build(), "front": f.build(), "back": k.build()}
	_cache[key] = d
	return d

## Build an animal: children are the body, then the legs (front pair, hind pair; birds only one pair), head, tail.
static func make_animal(kind: String) -> Node3D:
	var sp: Dictionary = ANIMALS[kind]
	var m := _animal_meshes(kind)
	var root := Node3D.new()
	var bs := Beast.new()
	bs.kind = kind
	_part(root, m["body"])
	for pr: String in ["front", "back"]:
		var at: Array = sp[pr]
		if at.is_empty():
			continue
		for s: float in [-1.0, 1.0]:
			_part(root, m[pr], Vector3(s * float(at[0]), sp["legs"], at[1]))
	bs.head = _part(root, m["head"], sp["head"])
	bs.tail = _part(root, m["tail"], sp["tail"])
	root.set_meta("beast", bs)
	return root

## Gait and idling of an animal; moving is its speed (0 = standing).
static func pose_animal(n: Node3D, moving: float, t: float) -> void:
	var bs: Beast = n.get_meta("beast")
	var sp: Dictionary = ANIMALS[bs.kind]
	var dt := clampf(t - bs.last, 0.0, 0.2) if bs.last >= 0.0 else 1.0
	bs.last = t
	bs.mv = lerpf(bs.mv, moving, minf(1.0, dt * 7.0))
	var go := minf(1.0, bs.mv * 1.4)
	var gallop := smoothstep(1.3, 2.2, bs.mv) if bs.kind != "ayam" else 0.0
	var ph := t * ((7.0 if bs.kind != "ayam" else 13.0) + minf(bs.mv, 3.0) * 3.0)
	var legs := n.get_child_count() - 3
	var hip: float = sp["legs"]
	var step: float = float(sp["step"]) * (1.0 + gallop * 0.45)
	# walking uses diagonal pairs; at speed the fore and hind pairs gather and spring together
	var bob := absf(sin(ph)) * 0.05 * hip * go * (1.0 - gallop) + maxf(0.0, sin(ph)) * 0.3 * hip * gallop
	var pitch := sin(ph + 0.9) * 0.11 * gallop
	var breath := sin(t * 1.9)
	# standing: long spells of feeding, broken by looking around
	var feed := (smoothstep(-0.1, 0.35, sin(t * 0.55)) if bs.kind != "harimau" else 0.0) * (1.0 - go)
	var body := n.get_child(0) as Node3D
	var tb := Basis.from_euler(Vector3(pitch + feed * 0.07, 0, sin(ph) * 0.035 * go * (1.0 - gallop)))
	var piv := Vector3(0, hip, 0)
	var org := Vector3(0, hip + bob, 0)
	body.transform = Transform3D(tb * Basis.from_scale(Vector3(1.0 + breath * 0.012, 1.0 + breath * 0.008, 1.0)), org - tb * piv)
	for k in legs:
		var leg := n.get_child(k + 1) as Node3D
		var hind := k >= 2
		var walk_ph := ph + (0.0 if (k == 0 or k == 3) else PI)
		var run_ph := ph + (2.4 if hind else 0.0) + (0.35 if k % 2 == 1 else 0.0)
		var sw := lerpf(sin(walk_ph), sin(run_ph), gallop)
		var up := lerpf(maxf(0.0, -cos(walk_ph)), maxf(0.0, -cos(run_ph)), gallop) * 0.24 * go
		var at: Array = sp["back"] if hind else sp["front"]
		var x := float(at[0]) * (-1.0 if k % 2 == 0 else 1.0)
		var p := org + tb * (Vector3(x, hip, at[1]) - piv)
		# standing legs reach the ground even when the body pitches
		var ln := lerpf(clampf(p.y / hip, 0.8, 1.15), 1.0, gallop) - up
		leg.transform = Transform3D(Basis.from_euler(Vector3(sw * step * go, 0, 0)) * Basis.from_scale(Vector3(1, ln, 1)), p)
	var look := (smoothstep(0.3, 0.7, sin(t * 0.8 + 1.0)) - smoothstep(0.3, 0.7, sin(t * 0.8 + 3.6))) * 0.5 * (1.0 - go) * (1.0 - feed)
	var nod := sin(ph * 2.0 + 0.6) * 0.05 * go - pitch * 0.8
	var hz := 0.0
	var graze: float = sp["graze"]
	if bs.kind == "ayam":
		hz = sin(ph * 2.0) * 0.012 * go   # the thrusting head of a walking fowl
		nod += feed * (graze - 0.25 + 0.35 * smoothstep(0.2, 0.9, sin(t * 9.0)))   # pecking
	else:
		nod += feed * (graze + sin(t * 5.0) * 0.05)
	if bs.kind == "harimau":
		nod += 0.12 * go   # prowls with a low head
	bs.head.transform = Transform3D(tb * Basis.from_euler(Vector3(nod, look, look * 0.15)) * Basis.from_scale(Vector3.ONE * float(sp["big"])), org + tb * ((sp["head"] as Vector3) + Vector3(0, 0, hz) - piv))
	var wag := sin(t * 1.7) * 0.35 + sin(t * 3.1) * 0.12
	if bs.kind == "kerbau":
		wag = sin(t * 2.3) * 0.45 * (0.4 + 0.6 * smoothstep(0.0, 0.5, sin(t * 0.6)))
	elif bs.kind in ["rusa", "kancil"]:
		wag = sin(t * 14.0) * 0.4 * smoothstep(0.75, 0.95, sin(t * 0.9))   # quick flicks
	elif bs.kind == "ayam":
		wag = sin(t * 2.0) * 0.08
	bs.tail.transform = Transform3D(tb * Basis.from_euler(Vector3(sin(t * 1.3) * 0.08 + gallop * 0.35, wag, 0)), org + tb * ((sp["tail"] as Vector3) - piv))
