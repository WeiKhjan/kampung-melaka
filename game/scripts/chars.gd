class_name Chars
extends RefCounted
## Chibi villagers and animals, sculpted from smooth lofts, with faces, hems and stripes laid onto the surface.
## A person is one skinned mesh on a small shared skeleton (see Anim for the joints and how animations are written).
##
##   Chars.make(kind, variant, age)      build someone: age 0 child, 1 adult, 2 elder (+ garb, who: see _meshes)
##   Chars.redress(node, kind, variant, garb, who)   other clothes on the same person, nothing else changed
##   Chars.pose(node, anim, t)           move them; changing anim blends by itself. pose_lod(..., 1 or 2) is cheaper
##   Chars.look(node, world_point)       turn the head to something (null = stop)
##   Chars.set_mood(node, "happy")       neutral happy laugh cheer talk surprise sad focus angry sleep pain calm ("" = by animation)
##   Chars.set_item(node, "l", "cup")    fix what a slot holds, whatever the animation says ("none" = empty, "" = undo)
##   Chars.set_seat(node, "stool")       play standing animations sitting: floor stool kneel squat legs ("" = stand)
##   Chars.anim_list(), anim_info(name)  what exists: cycle length, pace (ground speed that suits it), seated / lying ...
##   Chars.register(), register_item()   add animations and props from other files (guide in anim.gd)

const SKIN := [Color(0.92, 0.65, 0.44), Color(0.8, 0.53, 0.34), Color(1.0, 0.78, 0.58)]
const HAIR := Color(0.13, 0.1, 0.1)
const INK := Color(0.1, 0.07, 0.07)
const GOLD := Color(0.95, 0.75, 0.22)
const STEEL := Color(0.78, 0.81, 0.86)
const TIMBER := Color(0.52, 0.36, 0.21)
const CANE := Color(0.82, 0.68, 0.4)

const FRONT := -PI * 0.5   # angle of the wearer's front on an upright loft
const HIP := 0.135         # pelvis height
const HAND := Vector3(0.027, -0.128, 0.03)   # grip, relative to the shoulder

static var _cache := {}
static var _hc := HAIR          # hair colour of the person being sculpted
static var _tm := MB.COTTON  # what their jacket is made of, their wrap or trousers, and the third cloth (sash, headcloth)
static var _bm := MB.COTTON
static var _cm := MB.COTTON
static var _marks: Array = []   # vertex ranges of the current part that belong to a bone of their own


# kind -> costume. cut: baju (tunic + trousers), vest (bare chest), sarong (tunic over a sarong), robe (long gown).
# (sirat: bare chest and legs with a loincloth. veshti: long wrapped cloth.)
# rest: how the figure stands when idle. armed: the item only comes out for silat and fighting.
const COSTUMES := {
	"petani": {"cut": "baju", "top": ["ead9a8", "c9a86a", "9fb27a"], "bottom": ["7a5436", "4f6a5a", "8a4a38"], "hat": "terendak", "item": "hoe", "rest": "staff", "rolled": true},
	"petani_f": {"cut": "sarong", "top": ["e2705c", "3fa08c", "e8ac3c"], "bottom": ["7a2c48", "2f5488", "8a4420"], "hat": "selendang", "item": "basket", "rest": "hold", "lips": true},
	"nelayan": {"cut": "baju", "top": ["4f93b8", "6fb0a8", "e6e0cc"], "bottom": ["4a4238", "34506a", "5a4a3a"], "hat": "semutar", "item": "rod", "rest": "shoulder", "rolled": true, "open": true},
	"pemburu": {"cut": "baju", "top": ["4f7a3c", "7a7034", "3a7058"], "bottom": ["5a4028", "4a4030", "604a30"], "hat": "band", "item": "spear", "rest": "staff", "stubble": true},
	"pendekar": {"cut": "baju", "top": ["b0242a", "24407a", "1c6650"], "bottom": ["b0242a", "24407a", "1c6650"], "cloth": ["d9a02c", "b8322c", "c8862a"], "hat": "tanjak", "item": "keris", "armed": true, "rest": "proud"},
	# the same warriors in hide armour, and in a coat from across the sea (Armour, ModelsArmour). Names of a length that gives
	# the same three faces (see SKIN)
	"pendekar_kulit": {"cut": "baju", "top": ["b0242a", "24407a", "1c6650"], "bottom": ["b0242a", "24407a", "1c6650"], "cloth": ["d9a02c", "b8322c", "c8862a"], "hat": "tanjak", "item": "keris", "armed": true, "rest": "proud"},
	"pendekar_zirah": {"cut": "baju", "top": ["b0242a", "24407a", "1c6650"], "bottom": ["b0242a", "24407a", "1c6650"], "cloth": ["d9a02c", "b8322c", "c8862a"], "hat": "topi_besi", "item": "spear", "rest": "staff"},
	"baba": {"cut": "robe", "top": ["2f62b0", "2f8468", "7a3f90"], "bottom": ["e8e0cc", "e8e0cc", "e8e0cc"], "hat": "cap", "item": "", "rest": "clasp"},
	"nyonya": {"cut": "sarong", "top": ["f58cb0", "4fc4b8", "f6c850"], "bottom": ["a82848", "28589a", "3f8040"], "hat": "bun", "item": "fan", "rest": "fan", "lips": true},
	"lanun": {"cut": "vest", "top": ["4a3a58", "7a2c24", "2c5450"], "bottom": ["34323c", "3c2e26", "26323c"], "cloth": ["c8302a", "d88a2a", "3a7a9a"], "hat": "bandana", "item": "parang", "rest": "ready"},
	# landing parties from the ships of Portugal, Holland and Britain (Agents.spawn_raid): two with muskets, an officer with a sabre
	"portugis": {"cut": "baju", "top": ["a8322a", "c29a34", "7a2a3a"], "bottom": ["3a3440", "4a3a2c", "34343c"], "cloth": ["e8dcc0", "e8dcc0", "c9a23a"], "hat": "morion", "item": ["musket", "musket", "sabre"], "rest": "staff", "moustache": true},
	"belanda": {"cut": "baju", "top": ["2c4474", "34506a", "20304e"], "bottom": ["4a4238", "3a3a40", "e8dcc0"], "cloth": ["e07a1e", "e07a1e", "f0e6cc"], "hat": "brim", "item": ["musket", "musket", "sabre"], "rest": "staff", "moustache": true},
	"inggeris": {"cut": "baju", "top": ["b4262c", "b4262c", "9a1e2a"], "bottom": ["ece6d6", "ece6d6", "ece6d6"], "cloth": ["f2eee2", "f2eee2", "d9a02c"], "hat": "tricorn", "item": ["musket", "musket", "sabre"], "rest": "staff"},
	"ming": {"cut": "robe", "top": ["b8342c", "2f7a56", "3a4f96"], "bottom": ["f0e8d4", "f0e8d4", "f0e8d4"], "hat": "gauze", "item": "", "rest": "clasp"},
	# heroes
	"awang": {"cut": "baju", "top": ["26232e"], "bottom": ["26232e"], "cloth": ["a01c28"], "hat": "tanjak", "item": "keris", "armed": true, "rest": "proud", "gold": true, "scale": 1.12},
	"timah": {"cut": "sarong", "top": ["2f9a80"], "bottom": ["8a2440"], "hat": "terendak", "item": "basket", "rest": "hold", "gold": true, "lips": true, "scale": 1.05},
	"jaafar": {"cut": "baju", "top": ["8a4a24"], "bottom": ["4a3826"], "hat": "pelt", "item": "spear", "rest": "staff", "gold": true, "scale": 1.1},
	"laksamana": {"cut": "baju", "top": ["2450b0"], "bottom": ["2450b0"], "cloth": ["a8182c"], "hat": "tanjak", "item": "keris", "armed": true, "rest": "proud", "gold": true, "scale": 1.16},
	"nakhoda": {"cut": "robe", "top": ["1f7a68"], "bottom": ["f2ead8"], "hat": "turban", "item": "chart", "rest": "hold", "gold": true, "scale": 1.1},
	"jaga": {"cut": "baju", "top": ["c2401e"], "bottom": ["3a2e28"], "cloth": ["f0c232"], "hat": "tanjak", "item": "", "rest": "proud", "gold": true, "moustache": true, "scale": 1.12},
	# the travelling teller of tales, who is also the master of the shadow play (Threads)
	"lipur": {"cut": "baju", "top": ["7a4a26"], "bottom": ["3c3430"], "cloth": ["c8962e"], "hat": "tanjak", "item": "", "rest": "clasp", "grey": true, "moustache": true, "scale": 1.04},
	# the Sultan and his retinue, who are in the kampung on his birthday (Court; the figures are built in CourtFigs).
	# Yellow is his alone. bentara: 0 the herald with the spear, 1 the herald with the betel box, 2 the umbrella bearer
	"sultan": {"court": "sultan", "cut": "sarong", "top": ["f5c31c"], "bottom": ["8a1c2c"], "cloth": ["a8182c"], "hat": "court", "item": "", "rest": "proud", "gold": true, "scale": 1.14},
	"bentara": {"court": "bentara", "cut": "sarong", "top": ["7a1f2a", "1f5c50", "efe6cf"], "bottom": ["2c3a5c", "5a2c30", "34405e"], "cloth": ["1c6650", "8a2a2a", "b8a078"], "hat": "court", "item": "", "rest": "proud", "scale": 1.05},
	# one of the ruler's family, out with them on a feast day (Outing): green and wine red, never yellow
	"kerabat": {"court": "kerabat", "cut": "sarong", "top": ["1f6a50"], "bottom": ["4a2550"], "cloth": ["8c2338"], "hat": "court", "item": "", "rest": "proud", "gold": true, "scale": 1.08},
	# the men of the fire watch (Rescue)
	"bomba": {"cut": "baju", "top": ["d0552a", "d0552a", "c8482a"], "bottom": ["3f3630", "45382c", "3a3432"], "cloth": ["f0c232", "f0c232", "f4ead0"], "hat": "semutar", "item": "", "rest": "ready", "rolled": true},
	# the communities. folk: worker (farms like the others), miner, elder. sleeve, item and rest may differ by variant.
	"india": {"folk": "worker", "cut": "veshti", "top": ["f4ecd8", "e88a2c", "3f9a8c"], "bottom": ["c02a34", "2f7a4c", "6a3a8c"], "cloth": ["d8482e", "f4ecd8", "e8a82c"], "sleeve": ["bare", "short", "long"], "moustache": [true, false, true], "hat": "folk", "item": "", "rest": "idle"},
	"india_f": {"folk": "worker", "cut": "sarong", "top": ["2f8a5c", "7a2c86", "c83a2c"], "bottom": ["e8385c", "f09a20", "2f74b8"], "cloth": ["f2b830", "7a2c86", "f2b830"], "sleeve": "short", "bangle": Color(0.95, 0.75, 0.22), "hat": "folk", "item": "", "rest": "idle", "lips": true},
	"cina": {"folk": "worker", "cut": "baju", "top": ["4a78b4", "7a8a5a", "b89a68"], "bottom": ["3a4250", "4a4438", "4c5a6a"], "cloth": ["2c3a5c", "8a3a2c", "3a6a8a"], "hat": "folk", "item": "", "rest": "idle"},
	"cina_f": {"folk": "worker", "cut": "sarong", "top": ["f4c0c8", "bfe0d0", "f6e2b0"], "bottom": ["c83a4c", "3f7a9c", "4f8a5a"], "cloth": ["8a2440", "2f5a86", "c8602c"], "sleeve": "wide", "hat": "folk", "item": "", "rest": "clasp", "lips": true},
	"pelombong": {"folk": "miner", "cut": "vest", "top": ["5a7a94", "a8703c", "6a7a4a"], "bottom": ["5a4a3a", "4a4440", "6a5238"], "cloth": ["f0e6cc", "d8482e", "e0a83a"], "sleeve": "bare", "rolled": true, "hat": "folk", "item": ["pick", "dulang", "pick"], "rest": ["staff", "hold", "shoulder"]},
	"kadazan": {"folk": "worker", "cut": "baju", "top": ["24212b", "24212b", "24212b"], "bottom": ["24212b", "24212b", "24212b"], "cloth": ["c8302a", "8a2c5c", "2f7a8a"], "piped": true, "hat": "folk", "item": "", "rest": "proud"},
	"kadazan_f": {"folk": "worker", "cut": "sarong", "top": ["24212b", "24212b", "24212b"], "bottom": ["24212b", "24212b", "24212b"], "cloth": ["d8342a", "e88a2c", "c82a5c"], "sleeve": "short", "piped": true, "bangle": Color(0.86, 0.62, 0.24), "hat": "folk", "item": ["", "tray", ""], "rest": ["clasp", "hold", "idle"], "lips": true},
	"iban": {"folk": "worker", "cut": "sirat", "top": ["7e2a1c", "7e2a1c", "7e2a1c"], "bottom": ["8a2a1e", "2c3450", "a04a1e"], "cloth": ["e8b040", "d8342a", "f0e0b8"], "sleeve": "bare", "hat": "folk", "item": ["", "sumpit", ""], "rest": ["proud", "staff", "proud"]},
	"iban_f": {"folk": "worker", "cut": "sarong", "top": ["2a2230", "5a1c1c", "2a2c44"], "bottom": ["7a2a1c", "8c3a1e", "6a2028"], "cloth": ["c8302a", "e09a28", "c8302a"], "sleeve": "bare", "bangle": Color(0.88, 0.9, 0.95), "hat": "folk", "item": "", "rest": "idle", "lips": true},
	"imam": {"folk": "elder", "cut": "robe", "top": ["fbf6ea"], "bottom": ["f0e8d6"], "cloth": ["dccfae"], "grey": true, "moustache": true, "hat": "folk", "item": "tasbih", "rest": "clasp", "scale": 1.05},
	"sami": {"folk": "elder", "cut": "veshti", "top": ["fbf6ea"], "bottom": ["fbf6ea"], "cloth": ["f08a1e"], "sleeve": "bare", "hat": "folk", "item": "lamp", "rest": "hold", "scale": 1.05},
	"tokong_sami": {"folk": "elder", "cut": "robe", "top": ["2c3e6a"], "bottom": ["e8e0cc"], "cloth": ["1e2030"], "sleeve": "wide", "moustache": true, "hat": "folk", "item": "incense", "rest": "clasp", "scale": 1.05},
	"bobohizan": {"folk": "elder", "cut": "sarong", "top": ["221f29"], "bottom": ["221f29"], "cloth": ["c8242a"], "piped": true, "bangle": Color(0.86, 0.62, 0.24), "grey": true, "hat": "folk", "item": "padi", "rest": "hold", "lips": true, "scale": 1.05},
	"lemambang": {"folk": "elder", "cut": "veshti", "top": ["3a2430"], "bottom": ["7a2a1c"], "cloth": ["c8302a"], "sleeve": "bare", "moustache": true, "grey": true, "hat": "folk", "item": "staff", "rest": "staff", "scale": 1.05},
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
		if u != _u:
			_ring(u)
		if (u > 0.999 or u < 0.001) and _r.x < 0.006:   # closed ends face along the spine
			return _d.normalized() * (1.0 if u > 0.5 else -1.0)
		var ca := cos(a)
		var sa := sin(a)
		var v := (Vector3(-_r.x * sa, 0, 0) + _up * (_r.y * ca)).cross(_d + Vector3(_rd.x * ca, 0, 0) + _up * (_rd.y * sa))   # (pa and pu)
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
		var k := 1.0 - shade * (0.5 - nn.y * 0.5)
		q.v.append(b.base * p)
		q.n.append((b.base.basis * nn).normalized())
		q.c.append(Color(col.r * k, col.g * k, col.b * k, 1.0 - b.sway))   # (MB._shaded)
		q.uv.append(uv)
		q.uv2.append(Vector2(mat, 0))

	static func _tri(b: MB, i: int, j: int, k: int) -> void:
		var q := b.solid
		var v := q.v
		var vi := v[i]
		var vj := v[j]
		var vk := v[k]
		if vi.distance_squared_to(vj) > 1e-7 and vj.distance_squared_to(vk) > 1e-7 and vi.distance_squared_to(vk) > 1e-7:
			q.idx.append(i)   # (as MB._face does it)
			if (vk - vi).cross(vj - vi).dot(q.n[i] + q.n[j] + q.n[k]) < 0.0:
				q.idx.append(k)
				q.idx.append(j)
			else:
				q.idx.append(j)
				q.idx.append(k)

	## The widest reach of the rings: how many sides the surface needs to look round (see MB.many).
	func _wide(b: MB, seg: int) -> int:
		var r := 0.0
		for e: Array in g:
			r = maxf(r, maxf(e[2], e[3]))
		return b.many(r, seg)

	## The whole surface. under tints everything facing down (pale bellies).
	func skin(b: MB, seg: int, rings: int, col: Color, mat := MB.COL, under := Color(-1, 0, 0), u0 := 0.0, u1 := 1.0, shade := 0.24) -> Loft:
		var i0 := b.solid.v.size()
		seg = _wide(b, seg)
		if seg >= 14 and rings > 2:
			rings = rings * 4 / 3
		# The pattern: threads and hairs run along the body from end to end and gather where it is narrow; round it goes
		# a whole number of repeats (of the ones a shell has), so that none is cut where it closes.
		var girth := 0.0
		for e: Array in g:
			girth = maxf(girth, maxf(e[2], e[3]))
		girth = 0.055 * maxf(1.0, roundf(girth / 0.055))
		var run := 0.0
		var last := Vector3.ZERO
		for k in rings + 1:
			var u := lerpf(u0, u1, float(k) / rings)
			_ring(u)
			run += _c.distance_to(last) if k > 0 else _c.length()
			last = _c
			for s in seg + 1:
				var a := TAU * s / seg
				var nn := normal(u, a)
				var c := col
				if under.r >= 0.0:
					c = col.lerp(under, smoothstep(0.05, 0.6, -nn.y))
				var p := at(u, a)
				_vert(b, p, nn, c, Vector2(a * girth, run) * us, mat, shade)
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
		seg = maxi(seg, ceili(_wide(b, seg) * (a1 - a0) / TAU))
		if rings > 1 and seg >= 12:   # hats, scarves and hair follow the round of the head
			rings = maxi(rings, 6 if a1 - a0 > 5.0 else 4)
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
				var q := at(u, a) + nn * o
				if o < 0.0 and rings > 0:   # the turned-in rim faces along the body: facing outwards, half of it would come out inside out
					var al := pu(u, a)
					if al.length() > 0.001:
						nn = (al.normalized() * (-1.0 if k == 0 else 1.0) + nn * 0.25).normalized()
				_vert(b, q, nn, col.darkened(0.25) if k == 0 else col, Vector2(a * 0.11, _c.y) * us, mat, shade)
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
		if seg > 4 and maxf(rx, ry) > 0.007:
			seg = maxi(seg, 14 if seg > 7 and maxf(rx, ry) > 0.015 else 8)   # eyes are looked at from closest of all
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
		var run := 0.0
		for k in m:
			var p: Vector2 = pts[k]
			run += p.distance_to(pts[maxi(k - 1, 0)])
			var t: Vector2 = ((pts[mini(k + 1, m - 1)] as Vector2) - (pts[maxi(k - 1, 0)] as Vector2)).normalized()
			var ww := w * 0.5 * lerpf(taper, 1.0, sin(PI * k / (m - 1)))
			for sg: float in [-1.0, 1.0]:
				_vert(b, _off(u, a, p + Vector2(-t.y, t.x) * ww * sg, off), normal(u, a), col, Vector2(sg * ww, run) * us if mat > MB.CRAG else Vector2(float(k) * 0.03, sg * ww), mat, 0.0)   # (cloth, hair and hide lie along the stroke)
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
	var thick := 0.0
	for r: float in rad:
		thick = maxf(thick, r)
	seg = b.many(thick, seg)
	var run := 0.0
	for k in m:
		if k > 0:
			run += (pts[k] as Vector3).distance_to(pts[k - 1])
		var tg: Vector3 = ((pts[mini(k + 1, m - 1)] as Vector3) - (pts[maxi(k - 1, 0)] as Vector3)).normalized()
		var x := tg.cross(ref).normalized()
		var y := tg.cross(x).normalized()
		var c: Color = (col as Array)[k] if col is Array else col
		var slope := (float(rad[mini(k + 1, m - 1)]) - float(rad[maxi(k - 1, 0)])) / maxf((pts[mini(k + 1, m - 1)] as Vector3).distance_to(pts[maxi(k - 1, 0)]), 0.004)
		for s in seg + 1:
			var a := TAU * s / seg
			var o := x * cos(a) + y * sin(a)
			Loft._vert(b, (pts[k] as Vector3) + o * float(rad[k]), (o - tg * clampf(slope, -3.0, 3.0)).normalized(), c, Vector2(a * thick, run) * 1.6, mat, shade)   # (1.6: as Loft.us)
	for k in m - 1:
		for s in seg:
			var j := i0 + k * (seg + 1) + s
			Loft._tri(b, j, j + seg + 2, j + 1)
			Loft._tri(b, j, j + seg + 1, j + seg + 2)

## Ellipsoid without wasted triangles at its poles (same arguments as MB.sph).
static func _ball(b: MB, r: float, x: float, y: float, z: float, col: Color, mat := MB.COL, sc := Vector3.ONE, seg := 8, rings := 5, _rough := 0.0, _seed := 0, shade := 0.24) -> void:
	var i0 := b.solid.v.size()
	var fine := b.many(r * maxf(sc.x, sc.z), seg)
	if fine > seg:
		seg = fine
		rings = maxi(rings, mini(fine * 5 / 8, rings + 3))
	for ri in rings + 1:
		var ph := PI * ri / rings
		for s in seg + 1:
			var a := TAU * s / seg
			var dir := Vector3(cos(a) * sin(ph), cos(ph), sin(a) * sin(ph))
			Loft._vert(b, Vector3(x, y, z) + dir * sc * r, (dir / sc).normalized(), col, Vector2(a * r, ph * r) * 1.6 if mat > MB.CRAG else Vector2(a * r, ph * r * 0.5), mat, shade)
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

## Marks everything added since vertex i0 as hanging from a soft bone: fixed at height y0, free at y1.
static func _hang(b: MB, i0: int, bone: int, y0: float, y1: float) -> void:
	_marks.append([i0, b.solid.v.size(), bone, y0, y1])

## Marks everything added since vertex i0 as moving rigidly with a bone.
## The same a little, all of it alike: a knot of hair, earrings (w: 1 goes with the bone, 0 with the head).
static func _loose(b: MB, i0: int, w: float) -> void:
	_marks.append([i0, b.solid.v.size(), Anim.B.SOFT_E, -INF, w])

static func _rigid(b: MB, i0: int, bone: int) -> void:
	_marks.append([i0, b.solid.v.size(), bone, INF, INF])

## A limb of loose cloth: hangs from its first point and lags behind the body.
static func _tail(b: MB, bone: int, pts: Array, rad: Array, col: Variant, mat := MB.COL, seg := 6) -> void:
	var i0 := b.solid.v.size()
	_limb(b, pts, rad, col, mat, seg)
	_hang(b, i0, bone, (pts[0] as Vector3).y, (pts[pts.size() - 1] as Vector3).y)

## Turns vertices added since i0 about the upright axis through p (faces kept on a drum or a flap inside the head).
static func _swing(b: MB, i0: int, p: Vector3, a: float) -> void:
	var q := Basis(Vector3.UP, a)
	for i in range(i0, b.solid.v.size()):
		b.solid.v[i] = q * (b.solid.v[i] - p) + p
		b.solid.n[i] = q * b.solid.n[i]

# ---------- people: heads ----------

static func _head_loft() -> Loft:
	return Loft.new([[-0.03, -0.004, 0.034, 0.034], [0.012, 0.004, 0.05, 0.05], [0.028, 0.012, 0.096, 0.094], [0.062, 0.008, 0.135, 0.127], [0.105, 0.002, 0.152, 0.14],
		[0.152, -0.002, 0.151, 0.142], [0.2, -0.005, 0.136, 0.13], [0.24, -0.007, 0.104, 0.1], [0.265, -0.008, 0.058, 0.056], [0.274, -0.008, 0.0002, 0.0002]])

static func _mirrored(pts: Array) -> Array:
	var r: Array = []
	for k in range(pts.size() - 1, -1, -1):
		r.append(Vector2(-(pts[k] as Vector2).x, (pts[k] as Vector2).y))
	return r

static func _face(h: MB, hl: Loft, cs: Dictionary, skin: Color, kind: String) -> void:
	var lips: bool = cs.get("lips", false)
	var hair := Color(0.42, 0.38, 0.36) if kind == "timah" else _hc
	var pm := Anim.P_MOUTH - Anim.P_NECK
	var pl := Anim.P_LID - Anim.P_NECK
	if cs.get("grey", false):
		hair = Color(0.6, 0.57, 0.54)
	var ue := hl.uy(0.112, FRONT)
	var old: bool = cs.get("grey", false)
	var fold := skin.darkened(0.2)
	for s: float in [-1.0, 1.0]:
		var a := FRONT + s * 0.43
		if old:   # a long life of laughing: crow's feet, a fold under the eye, smile lines
			hl.line(h, ue, a, [Vector2(s * 0.0325, 0.006), Vector2(s * 0.039, 0.0085), Vector2(s * 0.046, 0.0135)], 0.0042, fold, 0.0045, 0.3)
			hl.line(h, ue, a, [Vector2(s * 0.0325, -0.004), Vector2(s * 0.0395, -0.0055), Vector2(s * 0.046, -0.0045)], 0.0042, fold, 0.0045, 0.3)
			hl.line(h, ue, a, [Vector2(-0.018, -0.0335), Vector2(0.0, -0.0385), Vector2(0.018, -0.0335)], 0.0042, fold, 0.0045, 0.3)
			hl.line(h, hl.uy(0.058, FRONT), FRONT, [Vector2(s * 0.029, 0.025), Vector2(s * 0.038, 0.013), Vector2(s * 0.0385, -0.002)], 0.0046, fold, 0.0045, 0.3)
		# eye: white, dark iris, sparkle, upper lash line
		var eye := h.solid.v.size()
		hl.dot(h, ue, a, 0.0245, 0.0285, Color(0.98, 0.96, 0.92), 0.004, 9)
		var iris := h.solid.v.size()
		hl.dot(h, ue - 0.003, a - s * 0.02, 0.0205, 0.026, Color(0.32, 0.15, 0.065), 0.0055, 9)
		# Amber below, shaded by the upper lid. The colour travels with the eye.
		for i in range(iris + 1, h.solid.v.size()):
			h.solid.c[i] = Color(0.53, 0.265, 0.10).lerp(INK, smoothstep(-0.026, 0.012, h.solid.uv[i].y))
		hl.dot(h, ue + 0.003, a - s * 0.02, 0.0145, 0.0185, Color(0.08, 0.045, 0.04), 0.0064, 12)
		hl.dot(h, ue + 0.022, a - 0.049, 0.0075, 0.008, Color.WHITE, 0.0079, 7)
		hl.dot(h, ue - 0.041, a + 0.047, 0.003, 0.0035, Color(0.96, 0.79, 0.54), 0.0075, 6)
		var lash: Array = [Vector2(-0.0235, 0.0185), Vector2(-0.014, 0.0268), Vector2(0.0, 0.0302), Vector2(0.0145, 0.0268), Vector2(0.0275, 0.0145)]
		if lips:
			lash.append(Vector2(0.037, 0.0195))
		if s < 0.0:
			lash = _mirrored(lash)
		hl.line(h, ue, a, lash, 0.0085, INK, 0.0065, 0.5)
		_rigid(h, eye, Anim.B.EYES)
		# brow: the end by the nose drawn down on fighters, a soft arch on everybody else
		var stern := 0.003 if cs.get("rest", "") in ["proud", "ready"] else -0.006
		var i0 := h.solid.v.size()
		var brow: Array = [Vector2(-0.0235, 0.0445 - stern), Vector2(-0.01, 0.0475 - stern * 0.4), Vector2(0.006, 0.049 + stern * 0.3), Vector2(0.0265, 0.0435 + stern * 0.6)]
		if s < 0.0:
			brow = _mirrored(brow)
		hl.line(h, ue, a, brow, 0.007 if lips else (0.0135 if old else 0.010), hair, 0.005, 0.3)
		_rigid(h, i0, Anim.B.BROW_L if s > 0.0 else Anim.B.BROW_R)
		if kind != "lanun" or s > 0.0:   # (the eye patch never blinks)
			# Two expressions on opposite sides of the same pivot.
			i0 = h.solid.v.size()
			hl.line(h, ue, a, [Vector2(-0.027, -0.002), Vector2(-0.014, -0.009), Vector2(0, -0.011), Vector2(0.014, -0.009), Vector2(0.027, -0.002)], 0.008, INK, 0.0055, 0.32)
			_rigid(h, i0, Anim.B.LID)
			# laughing eye, kept inside the head and swung round to the front
			i0 = h.solid.v.size()
			hl.line(h, ue, a, [Vector2(-0.027, -0.01), Vector2(-0.015, 0.001), Vector2(0, 0.0055), Vector2(0.015, 0.001), Vector2(0.027, -0.01)], 0.0095, INK, 0.0055, 0.32)
			_swing(h, i0, pl, PI)
			_rigid(h, i0, Anim.B.LID)
	# nose, mouth
	var nz := hl.at(hl.uy(0.086, FRONT), FRONT)
	_ball(h, 0.0125, 0, nz.y, nz.z, skin.lerp(Color(0.85, 0.4, 0.3), 0.12), MB.SKIN, Vector3(1.1, 0.8, 0.8), 6, 4, 0.0, 0, 0.1)
	var um := hl.uy(0.058, FRONT)
	var lipc := Color(0.82, 0.2, 0.24) if lips else Color(0.5, 0.17, 0.14)
	var dark := Color(0.36, 0.08, 0.09)
	var tongue := Color(0.9, 0.42, 0.42)
	for k in 6:   # resting, smile, open, "o", sad, grin: round a drum, one showing at a time
		var i0 := h.solid.v.size()
		match k:
			0:
				if lips:
					hl.dot(h, um, FRONT, 0.0135, 0.0075, lipc, 0.0045, 7)
				else:
					hl.line(h, um, FRONT, [Vector2(-0.02, 0.005), Vector2(-0.009, -0.003), Vector2(0.009, -0.003), Vector2(0.02, 0.005)], 0.0075, lipc, 0.0045, 0.5)
			1:
				hl.line(h, um, FRONT, [Vector2(-0.025, 0.008), Vector2(-0.017, 0), Vector2(-0.009, -0.0045), Vector2(0, -0.006), Vector2(0.009, -0.0045), Vector2(0.017, 0), Vector2(0.025, 0.008)], 0.0095 if lips else 0.0085, lipc, 0.0045, 0.32)
			2, 3:
				var rx := 0.0155 if k == 2 else 0.0095
				var ry := 0.0125 if k == 2 else 0.0135
				hl.dot(h, um, FRONT, rx + 0.003, ry + 0.003, lipc, 0.0045, 8)
				hl.dot(h, um, FRONT, rx, ry, dark, 0.0055, 8)
				if k == 2:
					hl.dot(h, hl.uy(0.0515, FRONT), FRONT, 0.0095, 0.0052, tongue, 0.0065, 6)
			4:
				hl.line(h, um, FRONT, [Vector2(-0.018, -0.007), Vector2(-0.008, 0.002), Vector2(0.008, 0.002), Vector2(0.018, -0.007)], 0.008, lipc, 0.0045, 0.5)
			5:   # half moon with a row of teeth
				hl.line(h, um, FRONT, [Vector2(-0.026, 0.006), Vector2(-0.012, -0.0015), Vector2(0.012, -0.0015), Vector2(0.026, 0.006)], 0.0235, dark, 0.0048, 0.12)
				hl.line(h, um, FRONT, [Vector2(-0.0185, 0.0085), Vector2(0.0, 0.006), Vector2(0.0185, 0.0085)], 0.0068, Color(1, 0.98, 0.94), 0.0062, 0.5)
				hl.dot(h, hl.uy(0.0505, FRONT), FRONT, 0.0095, 0.0042, tongue, 0.0062, 6)
		_swing(h, i0, pm, -Anim.MOUTH_STEP * k)
		_rigid(h, i0, Anim.B.MOUTH)
	# whiskers
	if kind in ["laksamana", "awang", "ming", "nakhoda", "jaafar", "jaga"]:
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
		_ball(h, 0.026, s * 0.15, 0.096, -0.006, skin, MB.SKIN, Vector3(0.5, 1.0, 0.8), 6, 4, 0.0, 0, 0.15)
		if ring:
			_ball(h, 0.0085, s * 0.157, 0.07, 0.0, GOLD, MB.GOLD, Vector3.ONE, 5, 3)
			var i0 := h.solid.v.size()
			_ball(h, 0.0095, s * 0.16, 0.05, 0.0, GOLD, MB.GOLD, Vector3(0.9, 1.35, 0.9), 5, 3)   # a drop below it, that swings
			_loose(h, i0, 1.0)

## Hair cap with a hairline at height front over the brow and nape at the back. Uncovered hair falls in soft points
## over the brow, or is parted in the middle and drawn aside, and has a sheen round the crown.
static func _hair(h: MB, hl: Loft, front := 0.176, nape := 0.045, col := _hc, off := 0.012, hidden := false, parted := false) -> void:
	var line := func(a: float) -> float:
		var f := _facing(a)
		var y := lerpf(nape, 0.104, smoothstep(0.15, 0.5, f))
		var brow := front
		if parted:
			brow += lerpf(0.013, -0.012, minf(absf(wrapf(a - FRONT, -PI, PI)) / 0.85, 1.0))
		return hl.uy(lerpf(y, brow, smoothstep(0.52, 0.84, f)), a)
	var i0 := h.solid.v.size()
	hl.shell(h, 0.0, TAU, line, hl.uy(0.215) if hidden else 1.0, off, 16 if hidden else 26, 2 if hidden else 5, col, MB.HAIR)
	if hidden:
		return
	var lite := _sheen()
	for i in range(i0, h.solid.v.size()):
		var p := h.solid.v[i]
		var ring := (p.y - 0.232) / 0.02
		var c := h.solid.c[i]
		var k := exp(-ring * ring) * (0.7 + 0.3 * sin(atan2(p.z, p.x) * 7.0))
		h.solid.c[i] = Color(lerpf(c.r, lite.r, k), lerpf(c.g, lite.g, k), lerpf(c.b, lite.b, k), c.a)
	if parted:
		hl.line(h, hl.uy(front + 0.03, FRONT), FRONT, [Vector2(0, -0.016), Vector2(0, 0.0), Vector2(0, 0.03), Vector2(0, 0.055)], 0.0045, col.darkened(0.45), off + 0.0012, 0.3)
		return
	for k in 7:   # points of the fringe, swept a little to one side
		var a := FRONT + (k - 3) * 0.235
		var y := hl.uy(front + 0.014 - 0.0022 * absf(k - 3), a)
		var drop := (0.0215 + 0.0055 * ((k * 2) % 3)) * (1.0 if front > 0.17 else 0.72)   # (a child's hairline is lower already)
		hl.line(h, y, a, [Vector2(-0.003, 0.016), Vector2(0.0, 0.0), Vector2(0.004, -drop * 0.55), Vector2(0.0095, -drop)], 0.039, col, off + 0.0015, 0.12, MB.HAIR)

## The lighter tone where the light runs over a head of hair.
static func _sheen() -> Color:
	return _hc.lerp(Color(0.72, 0.52, 0.44), 0.24) if _hc.v < 0.45 else _hc.lightened(0.35)

## Fine combed strands over an uncovered head of hair, drawn up towards the crown.
static func _strands(h: MB, hl: Loft, y: float, off: float) -> void:
	var c := _hc.lerp(_sheen(), 0.55) if _hc.v < 0.45 else _hc.darkened(0.14)
	for k in 9:
		var a := FRONT + (k - 4) * 0.33
		var x := -(k - 4) * 0.0036
		hl.line(h, hl.uy(y, a), a, [Vector2(0, -0.02 + 0.005 * (k % 2)), Vector2(x * 0.3, 0.004), Vector2(x, 0.03), Vector2(x * 2.0, 0.058 + 0.006 * (k % 3))], 0.0052, c, off, 0.2)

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
			_hair(h, hl, 0.176, 0.045, Color(0.42, 0.38, 0.36) if gold else _hc, 0.012, true)
			if gold:   # Mak Timah keeps her grey hair in a bun
				var i0 := h.solid.v.size()
				_ball(h, 0.05, 0, 0.07, -0.158, Color(0.42, 0.38, 0.36), MB.HAIR, Vector3.ONE, 8, 5)
				_loose(h, i0, KNOT)
			_turn(h, Vector3(0, 0.178, -0.012), Vector3(-0.1, 0, 0))
			var r := 0.225
			h.lathe(PackedVector2Array([Vector2(0.12, 0.012), Vector2(r - 0.004, -0.012), Vector2(r, 0.0)]), 0, 0, 0, CANE.darkened(0.35), MB.WEAVE, 14)
			var v0 := h.solid.v.size()
			h.lathe(PackedVector2Array([Vector2(r, 0.0), Vector2(0.165, 0.038), Vector2(0.105, 0.082), Vector2(0.045, 0.13), Vector2(0.003, 0.158)]), 0, 0, 0, CANE.lightened(0.12), MB.PANDAN, 14)
			_fine(h, v0, 1.7)
			h.lathe(PackedVector2Array([Vector2(0.17, 0.0375), Vector2(0.15, 0.0545)]), 0, 0, 0, GOLD if gold else Color(0.72, 0.24, 0.16), MB.GOLD if gold else MB.COTTON, 14)
			_ball(h, 0.016, 0, 0.158, 0, Color(0.72, 0.24, 0.16), MB.COL, Vector3.ONE, 6, 4)
			h.reset()
			for s: float in [-1.0, 1.0]:   # chin cord
				h.tube(PackedVector3Array([Vector3(s * 0.156, 0.18, 0.02), Vector3(s * 0.146, 0.08, 0.05), Vector3(s * 0.06, 0.018, 0.092)]), 0.0045, Color(0.72, 0.24, 0.16), MB.ROPE, 3, -1.0, 0.1, false)
		"selendang":   # shawl draped over the hair and shoulders
			hl.shell(h, FRONT - 1.1, FRONT + 1.1, hl.uy(0.168), hl.uy(0.222), 0.007, 18, 3, _hc, MB.HAIR)
			var sc := top.lerp(Color(1, 0.96, 0.86), 0.62)
			var rim := func(a: float) -> float:
				return hl.uy(lerpf(0.01, 0.202, smoothstep(0.62, 0.86, _facing(a))), a)
			hl.shell(h, 0.0, TAU, rim, 1.0, 0.019, 36, 10, sc, MB.CLOTH, 0.004)
			hl.shell(h, 0.0, TAU, rim, func(a: float) -> float: return float(rim.call(a)) + 0.045, 0.024, 36, 1, top.lightened(0.1), _tm)
			var i0 := h.solid.v.size()
			_turn(h, Vector3(0, 0.0, -0.09), Vector3(0.12, 0, 0))   # tail of the shawl down the back
			Loft.new([[-0.128, -0.02, 0.035, 0.004], [-0.119, -0.019, 0.062, 0.009], [-0.06, -0.012, 0.075, 0.014], [0.0, -0.01, 0.085, 0.02], [0.05, -0.02, 0.09, 0.02]]).skin(h, 14, 7, sc, MB.CLOTH)
			h.reset()
			_hang(h, i0, Anim.B.SOFT_H, 0.03, -0.12)
		"semutar":   # cotton cloth wound round the brow
			_ears(h, skin)
			_hair(h, hl, 0.18)
			var cl := cloth
			hl.shell(h, 0.0, TAU, hl.uy(0.168), hl.uy(0.232), 0.0215, 26, 2, cl.darkened(0.12), _cm)
			for k in 2:
				h.torus(0.143 - k * 0.012, 0.0255, 0, 0.187 + k * 0.029, -0.006, cl if k == 0 else cl.darkened(0.08), _cm, 12, 5, Vector3(0.12 - k * 0.3, 0, 0.1 - k * 0.2))
			_ball(h, 0.03, 0.09, 0.2, -0.125, cl, _cm, Vector3.ONE, 6, 4)
			_tail(h, Anim.B.SOFT_H, [Vector3(0.09, 0.2, -0.13), Vector3(0.12, 0.155, -0.15), Vector3(0.115, 0.1, -0.16)], [0.012, 0.022, 0.006], cl, _cm, 5)
			_tail(h, Anim.B.SOFT_H, [Vector3(0.09, 0.2, -0.13), Vector3(0.075, 0.15, -0.165), Vector3(0.06, 0.115, -0.165)], [0.012, 0.018, 0.005], cl.darkened(0.08), _cm, 5)
		"band":   # head band, top-knot and a hornbill feather
			_ears(h, skin)
			_hair(h, hl, 0.182)
			hl.shell(h, 0.0, TAU, hl.uy(0.17), hl.uy(0.198), 0.0215, 24, 1, Color(0.82, 0.24, 0.16), MB.CLOTH)
			_strands(h, hl, 0.215, 0.0155)
			_ball(h, 0.046, 0, 0.293, -0.03, _hc, MB.HAIR, Vector3(1, 0.95, 1), 7, 4)
			h.torus(0.027, 0.01, 0, 0.262, -0.026, Color(0.82, 0.24, 0.16), MB.COTTON, 7, 3)
			_turn(h, Vector3(-0.118, 0.19, -0.08), Vector3(-0.35, 0, 0.3))
			Loft.new([[0.0, 0.0, 0.004, 0.004], [0.05, 0.0, 0.006, 0.018], [0.12, -0.006, 0.006, 0.02], [0.165, -0.016, 0.002, 0.003]]).skin(h, 4, 5, Color(0.97, 0.95, 0.9), MB.FEATHER)
			h.box(0.0135, 0.022, 0.044, 0, 0.082, -0.002, INK)
			h.reset()
		"pelt":   # tiger-head hood with ears, brow stripes and fangs
			_hair(h, hl, 0.17, 0.1, _hc, 0.012, true)
			var fur := MB.C("ee9428")
			var hood := func(a: float) -> float:
				return hl.uy(lerpf(0.012, 0.19, smoothstep(0.56, 0.84, _facing(a))), a)
			hl.shell(h, 0.0, TAU, hood, 1.0, 0.03, 18, 5, fur, MB.FUR, 0.006)
			hl.shell(h, 0.0, TAU, hood, func(a: float) -> float: return float(hood.call(a)) + 0.035, 0.034, 18, 1, Color(0.99, 0.93, 0.8), MB.FUR)
			for s: float in [-1.0, 1.0]:
				_ball(h, 0.042, s * 0.098, 0.268, -0.022, fur, MB.FUR, Vector3(1, 1, 0.5), 8, 5)
				_ball(h, 0.026, s * 0.1, 0.266, -0.006, Color(0.35, 0.2, 0.16), MB.COL, Vector3(1, 1, 0.45), 6, 4)
				hl.band(h, 0.8, FRONT + s * 0.65, FRONT + s * 1.6, 0.02, INK, 0.036, 0.1, MB.COL, 4)
				hl.band(h, 0.66, FRONT + s * 1.05, FRONT + s * 1.9, 0.022, INK, 0.037, 0.1, MB.COL, 4)
				hl.band(h, 0.5, FRONT + s * 1.4, FRONT + s * 2.2, 0.022, INK, 0.036, 0.1, MB.COL, 4)
				h.cyl(0.011, 0.001, 0.034, s * 0.05, 0.166, 0.158, Color(0.99, 0.97, 0.9), MB.COL, 5)
			for k in 3:
				hl.line(h, 0.76 + k * 0.05, FRONT, [Vector2(-0.034 + k * 0.006, 0.006), Vector2(0, -0.004), Vector2(0.034 - k * 0.006, 0.006)], 0.0115, INK, 0.037, 0.2)
		"tanjak":   # folded headcloth of rank with a swept peak
			_ears(h, skin)
			_hair(h, hl, 0.172, 0.045, _hc, 0.012, true)
			var tc := cloth if kind == "laksamana" else (MB.C("2c2834") if kind == "awang" else top.darkened(0.12))
			var edge := GOLD
			var mt := MB.SONGKET
			var brim := func(a: float) -> float: return hl.uy(0.166 + 0.014 * _facing(a) + 0.008 * sin(a), a)
			hl.shell(h, 0.0, TAU, brim, 1.0, 0.019, 14, 3, tc.darkened(0.12), MB.COTTON, 0.004)
			hl.shell(h, 0.0, TAU, brim, func(a: float) -> float: return float(brim.call(a)) + 0.075, 0.029, 14, 1, tc, mt, 0.002)
			hl.shell(h, 0.0, TAU, brim, func(a: float) -> float: return float(brim.call(a)) + 0.022, 0.035, 14, 1, edge, MB.GOLD)
			var tall := 1.25 if kind == "laksamana" else (1.1 if kind == "awang" else 1.0)
			_fold(h, Vector3(0.045, 0.195, 0.062), Vector3(-0.26, 0.35, -0.42), 0.105, 0.19 * tall, -0.045, tc, mt, edge)
			_fold(h, Vector3(-0.05, 0.195, 0.088), Vector3(-0.3, -0.25, 0.12), 0.09, 0.15 * tall, -0.03, tc.lightened(0.08), mt, edge)
			_fold(h, Vector3(0.022, 0.2, 0.012), Vector3(-0.3, 0.2, -0.3), 0.09, 0.15 * tall, -0.03, tc.darkened(0.12), mt, edge)
			_tail(h, Anim.B.SOFT_H, [Vector3(0.0, 0.18, -0.15), Vector3(0.03, 0.13, -0.185), Vector3(0.04, 0.075, -0.18)], [0.012, 0.024, 0.006], tc, MB.COTTON, 5)   # knot tails
			_tail(h, Anim.B.SOFT_H, [Vector3(0.0, 0.18, -0.15), Vector3(-0.03, 0.14, -0.18), Vector3(-0.045, 0.1, -0.175)], [0.012, 0.02, 0.005], tc.darkened(0.1), MB.COTTON, 5)
			if gold:   # jewelled brooch
				var bp := hl.at(hl.uy(0.19, FRONT), FRONT)
				_ball(h, 0.02, 0, bp.y, bp.z + 0.032, GOLD, MB.GOLD, Vector3(1, 1.2, 0.5), 8, 4)
				_ball(h, 0.011, 0, bp.y, bp.z + 0.041, Color(0.85, 0.1, 0.16) if kind == "laksamana" else Color(0.15, 0.7, 0.5), MB.GLAZE, Vector3(1, 1.2, 0.6), 6, 4)
		"topi_besi":   # the plain round cap that goes with the plated coat
			_ears(h, skin)
			_hair(h, hl, 0.172, 0.045, _hc, 0.012, true)
			ModelsArmour.cap(h, top.darkened(0.12))
		"morion":   # Portuguese steel helmet: a comb along the crown and a brim all round
			_ears(h, skin)
			_hair(h, hl, 0.172, 0.045, _hc, 0.012, true)
			h.lathe(PackedVector2Array([Vector2(0.16, 0.178), Vector2(0.162, 0.215), Vector2(0.143, 0.262), Vector2(0.097, 0.3), Vector2(0.04, 0.318), Vector2(0.003, 0.322)]), 0, 0, -0.006, Color(0.5, 0.53, 0.58), MB.GOLD, 14)
			h.lathe(PackedVector2Array([Vector2(0.158, 0.186), Vector2(0.198, 0.174), Vector2(0.203, 0.181), Vector2(0.16, 0.198)]), 0, 0, -0.006, Color(0.42, 0.45, 0.5), MB.GOLD, 14)
			h.box(0.012, 0.04, 0.2, 0, 0.318, -0.006, Color(0.58, 0.61, 0.66), MB.GOLD)
			h.lathe(PackedVector2Array([Vector2(0.163, 0.2), Vector2(0.164, 0.212)]), 0, 0, -0.006, GOLD, MB.GOLD, 14)
		"brim":   # Dutch felt hat: a tall crown, a broad brim, an orange band and plume
			_ears(h, skin)
			_hair(h, hl, 0.172, 0.03, _hc, 0.014, true)
			var felt := Color(0.2, 0.18, 0.19)
			_turn(h, Vector3(0, 0.0, -0.006), Vector3(0.0, 0, 0.1))
			h.lathe(PackedVector2Array([Vector2(0.158, 0.19), Vector2(0.15, 0.262), Vector2(0.128, 0.318), Vector2(0.003, 0.325)]), 0, 0, 0, felt, MB.FUR, 14)
			h.lathe(PackedVector2Array([Vector2(0.15, 0.2), Vector2(0.222, 0.192), Vector2(0.226, 0.2), Vector2(0.15, 0.212)]), 0, 0, 0, felt.lightened(0.04), MB.FUR, 16)
			h.lathe(PackedVector2Array([Vector2(0.158, 0.206), Vector2(0.155, 0.232)]), 0, 0, 0, cloth, _cm, 14)
			h.reset()
			_tail(h, Anim.B.SOFT_H, [Vector3(0.13, 0.225, 0.02), Vector3(0.17, 0.3, -0.05), Vector3(0.15, 0.345, -0.14)], [0.012, 0.03, 0.006], cloth.lightened(0.1), MB.FEATHER, 5)
		"tricorn":   # British cocked hat: the brim pinned up on three sides, a gold edge
			_ears(h, skin)
			_hair(h, hl, 0.176, 0.04, _hc, 0.012, true)
			_ball(h, 0.03, 0, 0.066, -0.162, _hc, MB.HAIR, Vector3(0.8, 1.3, 0.8), 6, 4)   # the queue, tied at the nape
			var black := Color(0.14, 0.13, 0.16)
			h.lathe(PackedVector2Array([Vector2(0.158, 0.19), Vector2(0.154, 0.24), Vector2(0.12, 0.272), Vector2(0.003, 0.28)]), 0, 0, -0.006, black, MB.FUR, 14)
			h.lathe(PackedVector2Array([Vector2(0.1, 0.2), Vector2(0.232, 0.2), Vector2(0.243, 0.25)]), 0, 0, -0.006, black.lightened(0.03), MB.FUR, 3, Vector3(0, PI / 6.0, 0), 0.0)
			h.lathe(PackedVector2Array([Vector2(0.243, 0.249), Vector2(0.24, 0.256)]), 0, 0, -0.006, GOLD, MB.GOLD, 3, Vector3(0, PI / 6.0, 0), 0.0)
			_ball(h, 0.022, 0.1, 0.24, 0.1, Color(0.96, 0.94, 0.88), MB.COL, Vector3(1, 1, 0.4), 6, 3)   # cockade
		"cap":   # black silk skullcap with a coral bead
			_ears(h, skin)
			_hair(h, hl, 0.172, 0.045, _hc, 0.012, true)
			h.lathe(PackedVector2Array([Vector2(0.157, 0.172), Vector2(0.158, 0.2), Vector2(0.142, 0.245), Vector2(0.1, 0.283), Vector2(0.05, 0.3), Vector2(0.003, 0.305)]), 0, 0, -0.006, Color(0.17, 0.16, 0.21), MB.SILK, 16)
			h.lathe(PackedVector2Array([Vector2(0.161, 0.17), Vector2(0.162, 0.196), Vector2(0.158, 0.198)]), 0, 0, -0.006, top.darkened(0.1), _tm, 16)
			_ball(h, 0.021, 0, 0.317, -0.006, Color(0.88, 0.2, 0.14), MB.GLAZE, Vector3.ONE, 7, 5)
			_ball(h, 0.013, 0, 0.184, 0.156, Color(0.35, 0.78, 0.55), MB.GLAZE, Vector3(1, 1, 0.6), 6, 4)
		"gauze":   # Ming black gauze hat with its two long wings
			_ears(h, skin)
			_hair(h, hl, 0.172, 0.045, _hc, 0.012, true)
			var bk := Color(0.15, 0.14, 0.18)
			h.lathe(PackedVector2Array([Vector2(0.158, 0.17), Vector2(0.159, 0.215), Vector2(0.15, 0.24), Vector2(0.112, 0.27), Vector2(0.04, 0.29)]), 0, 0, -0.006, bk, MB.COTTON, 16)
			_turn(h, Vector3(0, 0.225, -0.058), Vector3(-0.1, 0, 0))
			Loft.new([[0.0, 0, 0.108, 0.075], [0.06, 0, 0.105, 0.07], [0.1, 0, 0.08, 0.052], [0.112, 0, 0.001, 0.001]]).skin(h, 10, 4, bk.lightened(0.05), MB.COTTON)
			h.reset()
			h.lathe(PackedVector2Array([Vector2(0.1615, 0.17), Vector2(0.1625, 0.186), Vector2(0.159, 0.188)]), 0, 0, -0.006, GOLD, MB.GOLD, 16)
			for s: float in [-1.0, 1.0]:
				_turn(h, Vector3(s * 0.12, 0.225, -0.115), Vector3(0, s * 0.12, -s * (PI * 0.5 - 0.08)))
				Loft.new([[0.0, 0, 0.007, 0.007], [0.05, 0, 0.011, 0.009], [0.09, 0, 0.032, 0.008], [0.14, 0, 0.034, 0.008], [0.168, 0, 0.004, 0.004]]).skin(h, 6, 6, bk.lightened(0.06), MB.COTTON)
				h.reset()
			_ball(h, 0.014, 0, 0.215, 0.153, Color(0.35, 0.78, 0.55), MB.GLAZE, Vector3(1.2, 1, 0.6), 6, 4)
		"bun":   # sanggul with gold hairpins and flowers
			_ears(h, skin, true)
			_hair(h, hl, 0.18, 0.04, _hc, 0.016, false, true)
			_strands(h, hl, 0.205, 0.0195)
			var i0 := h.solid.v.size()
			_ball(h, 0.075, 0, 0.278, -0.058, _hc, MB.HAIR, Vector3(1.1, 0.8, 1.0), 9, 5)
			h.torus(0.058, 0.0125, 0, 0.246, -0.054, Color(0.99, 0.95, 0.88), MB.COL, 10, 3, Vector3(-0.15, 0, 0))   # jasmine garland
			for k in 5:   # fan of gold hairpins
				var f := (k - 2) * 0.42
				var tip := Vector3(sin(f) * 0.118, 0.278 + cos(f) * 0.092, -0.052)
				h.tube(PackedVector3Array([Vector3(0, 0.285, -0.055), tip]), 0.004, GOLD, MB.GOLD, 3, -1.0, 0.1, false)
				_ball(h, 0.0125, tip.x, tip.y, tip.z, GOLD, MB.GOLD, Vector3.ONE, 5, 3)
			_loose(h, i0, KNOT)
			for k in 5:   # hibiscus behind the ear
				var f := TAU * k / 5.0
				_ball(h, 0.0165, 0.142 + cos(f) * 0.006, 0.175 + sin(f) * 0.0185, 0.054 + cos(f) * 0.0165, Color(0.96, 0.22, 0.3), MB.COL, Vector3(0.6, 1, 1), 5, 3)
			_ball(h, 0.0105, 0.152, 0.175, 0.056, GOLD, MB.GOLD, Vector3.ONE, 5, 3)
		"bandana":
			_ears(h, skin)
			_hair(h, hl, 0.16, 0.055, _hc, 0.012, true)
			for s: float in [-1.0, 1.0]:
				h.torus(0.017, 0.0045, s * 0.158, 0.057, 0.0, GOLD, MB.GOLD, 8, 4, Vector3(0, 0, PI * 0.5))
			var rim := func(a: float) -> float: return hl.uy(lerpf(0.125, 0.172, smoothstep(0.2, 0.8, _facing(a))), a)
			hl.shell(h, 0.0, TAU, rim, 1.0, 0.021, 16, 4, cloth, _cm, 0.003)
			for k in 7:   # white dots on the cloth
				hl.dot(h, 0.72 + 0.1 * (k % 2), FRONT + (k - 3) * 0.52, 0.0125, 0.0125, Color(1, 0.94, 0.84), 0.0255, 6)
			_ball(h, 0.026, 0.055, 0.145, -0.155, cloth, _cm, Vector3.ONE, 6, 4)
			_tail(h, Anim.B.SOFT_H, [Vector3(0.055, 0.145, -0.16), Vector3(0.1, 0.1, -0.19), Vector3(0.11, 0.035, -0.185)], [0.01, 0.026, 0.004], cloth, _cm, 5)
			_tail(h, Anim.B.SOFT_H, [Vector3(0.055, 0.145, -0.16), Vector3(0.045, 0.09, -0.195), Vector3(0.03, 0.04, -0.19)], [0.01, 0.022, 0.004], cloth.darkened(0.12), _cm, 5)
			# eye patch and scar: one dashing rogue
			var ue := hl.uy(0.112, FRONT)
			hl.dot(h, ue, FRONT - 0.43, 0.031, 0.032, Color(0.14, 0.12, 0.14), 0.0085, 8)
			hl.line(h, ue, FRONT - 0.43, [Vector2(-0.06, 0.06), Vector2(0, 0.012), Vector2(0.07, 0.062)], 0.008, Color(0.14, 0.12, 0.14), 0.0075, 1.0)
		"turban":   # sea-captain's wound turban with jewel and plume
			_ears(h, skin, true)
			_hair(h, hl, 0.172, 0.045, _hc, 0.012, true)
			var tc := Color(0.98, 0.95, 0.88)
			hl.shell(h, 0.0, TAU, hl.uy(0.18), 1.0, 0.024, 12, 3, tc.darkened(0.12), MB.COTTON)
			for k in 3:
				h.torus(0.133 - k * 0.026, 0.037 - k * 0.002, 0, 0.196 + k * 0.034, -0.008, tc.darkened(0.05 * (k % 2)), MB.COTTON, 14 - k, 5, Vector3(0.1 - k * 0.12, 0, 0.16 * (1.0 if k % 2 == 0 else -1.0)))
			_ball(h, 0.066, 0, 0.292, -0.012, top.lightened(0.05), _tm, Vector3(1, 0.75, 1), 9, 5)
			h.torus(0.16, 0.0085, 0, 0.212, -0.006, GOLD, MB.GOLD, 14, 3, Vector3(0.08, 0, 0.16))
			_ball(h, 0.025, 0, 0.222, 0.158, GOLD, MB.GOLD, Vector3(1, 1.2, 0.5), 8, 4)
			_ball(h, 0.014, 0, 0.222, 0.169, Color(0.85, 0.12, 0.18), MB.GLAZE, Vector3(1, 1.2, 0.6), 6, 4)
			_turn(h, Vector3(0, 0.24, 0.148), Vector3(-0.2, 0, 0))
			Loft.new([[0.0, 0.0, 0.005, 0.005], [0.05, 0.0, 0.02, 0.008], [0.11, -0.012, 0.022, 0.008], [0.145, -0.04, 0.003, 0.004]]).skin(h, 6, 5, Color(0.9, 0.24, 0.2), MB.FEATHER)
			h.reset()

# ---------- people: bodies ----------

static func _belt(b: MB, l: Loft, y0: float, y1: float, col: Color, off := 0.012, mat := MB.COTTON, seg := 12) -> void:
	l.shell(b, 0.0, TAU, l.uy(y0), l.uy(y1), off, seg, 1, col, mat)

## Tunic seams: neck band, front opening with buttons.
static func _placket(b: MB, l: Loft, y0: float, y1: float, col: Color, w: float, btn: Color, count: int, off := 0.005) -> void:
	var pts: Array = []
	var um := l.uy((y0 + y1) * 0.5, FRONT)
	for k in 4:
		pts.append(Vector2(0, lerpf(y0, y1, k / 3.0) - (y0 + y1) * 0.5))
	l.line(b, um, FRONT, pts, w, col, off, 1.0, MB.COTTON)
	for k in count:
		l.dot(b, l.uy(lerpf(y0, y1, (k + 0.5) / count), FRONT), FRONT, 0.0085, 0.0085, btn, off + 0.003, 6, MB.GOLD, 0.004)

## Keris worn in the front of the samping: carved hilt, boat-shaped sampir and sheath.
static func _sheathed_keris(b: MB, rich: bool) -> void:
	_turn(b, Vector3(0.03, 0.172, 0.098), Vector3(0.1, 0, 0.62), Vector3.ONE * 1.22)
	_limb(b, [Vector3(0, -0.085, 0), Vector3(0, -0.03, 0), Vector3(0, 0.024, 0)], [0.007, 0.011, 0.013], GOLD if rich else TIMBER.lightened(0.12), MB.GOLD if rich else MB.WOOD, 5)
	_limb(b, [Vector3(-0.042, 0.034, 0), Vector3(-0.018, 0.024, 0), Vector3(0.018, 0.024, 0), Vector3(0.036, 0.04, 0)], [0.004, 0.013, 0.013, 0.004], TIMBER.darkened(0.15), MB.WOOD, 5)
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
				Loft.new([[0.082, 0, 0.05, 0.045], [0.096, 0, 0.083, 0.068], [0.125, 0, 0.09, 0.076], [0.16, 0, 0.086, 0.074]]).skin(b, 12, 3, bot, _bm)
			t.skin(b, 12, 6, top if cut == "baju" else skin, (_tm if cut == "baju" else MB.SKIN))
		"sarong":
			var sl := Loft.new([[0.03, 0, 0.098, 0.09], [0.06, 0, 0.1, 0.092], [0.11, 0, 0.103, 0.092], [0.15, 0, 0.086, 0.074], [0.18, 0, 0.074, 0.064]])
			sl.skin(b, 12, 3, bot, MB.CLOTH)
			_belt(b, sl, 0.034, 0.05, bot.lerp(GOLD, 0.65), 0.004, _bm)
			# the kepala: contrasting panel down the front of the batik
			var pan: Array = []
			for k in 4:
				pan.append(Vector2(0.0, -0.045 + k * 0.03))
			sl.line(b, sl.uy(0.095, FRONT), FRONT + 0.35, pan, 0.05, bot.lerp(Color(1.0, 0.85, 0.6), 0.55), 0.005, 1.0, MB.CLOTH)
			t.skin(b, 12, 6, top, _tm)
		"robe":
			var rl := Loft.new([[0.028, 0, 0.122, 0.112], [0.06, 0, 0.12, 0.108], [0.11, 0, 0.11, 0.096], [0.165, 0.002, 0.099, 0.085], [0.21, 0.003, 0.091, 0.077], [0.25, 0.002, 0.09, 0.07], [0.283, 0, 0.078, 0.058], [0.305, -0.002, 0.05, 0.044], [0.325, -0.003, 0.036, 0.035]])
			rl.skin(b, 14, 8, top if kind != "nakhoda" else bot, (_tm if kind != "nakhoda" else _bm))
			t = rl
	# neck line
	if cut != "vest":
		var neckc := trim if gold or kind.begins_with("pendekar") else top.lightened(0.35)
		t.shell(b, 0.0, TAU, t.uy(0.297), t.uy(0.312), 0.007, 12, 1, neckc, MB.GOLD if gold else _tm)
	match kind:
		"kid":   # a child's plain tunic with a bright sash
			_belt(b, t, 0.15, 0.172, cloth, 0.011, MB.CLOTH)
			_tail(b, Anim.B.SOFT_F, [Vector3(-0.045, 0.16, 0.08), Vector3(-0.05, 0.125, 0.1), Vector3(-0.05, 0.09, 0.098)], [0.008, 0.015, 0.005], cloth, _cm, 5)
			t.line(b, t.uy(0.262, FRONT), FRONT, [Vector2(0, -0.02), Vector2(0, 0.005), Vector2(0, 0.036)], 0.0085, top.darkened(0.3), 0.005, 0.9)
		"petani":
			t.line(b, t.uy(0.262, FRONT), FRONT, [Vector2(-0.024, 0.036), Vector2(0, -0.02), Vector2(0.024, 0.036)], 0.0075, top.darkened(0.35), 0.005, 0.8)
			t.dot(b, t.uy(0.288, FRONT), FRONT, 0.017, 0.022, skin, 0.004, 6, MB.SKIN)
			_belt(b, t, 0.148, 0.172, Color(0.8, 0.27, 0.18), 0.011, MB.CLOTH)
			_tail(b, Anim.B.SOFT_F, [Vector3(-0.06, 0.16, 0.075), Vector3(-0.064, 0.125, 0.095), Vector3(-0.066, 0.09, 0.09)], [0.008, 0.016, 0.004], Color(0.8, 0.27, 0.18), MB.COTTON, 5)
			# good-morning towel round the neck
			b.torus(0.062, 0.016, 0, 0.299, 0.002, Color(0.96, 0.93, 0.85), MB.COTTON, 12, 5, Vector3(0.22, 0, 0))
			_limb(b, [Vector3(0.05, 0.29, 0.045), Vector3(0.054, 0.25, 0.075), Vector3(0.05, 0.2, 0.082)], [0.014, 0.02, 0.015], [Color(0.96, 0.93, 0.85), Color(0.96, 0.93, 0.85), Color(0.82, 0.3, 0.22)], MB.COTTON, 5)
		"petani_f", "timah":
			_placket(b, t, 0.19, 0.3, top.lightened(0.4), 0.018, GOLD, 3)
			_belt(b, t, 0.137, 0.152, top.lightened(0.4) if not gold else GOLD, 0.006, MB.COL if not gold else MB.GOLD)
			var sash := top.lerp(Color(1, 0.96, 0.86), 0.62) if not gold else MB.C("e8a83a")
			t.shell(b, 0.0, TAU, func(a: float) -> float: return t.uy(0.262 - 0.03 * _facing(a), a), t.uy(0.302), 0.013, 14, 2, sash, MB.CLOTH if not gold else MB.SONGKET, 0.005)
			if gold:   # songket shawl end over the shoulder
				_limb(b, [Vector3(0.05, 0.28, 0.06), Vector3(0.058, 0.23, 0.092), Vector3(0.056, 0.165, 0.1)], [0.018, 0.024, 0.02], sash, MB.SONGKET, 6)
		"nelayan":
			# open shirt over a bare chest, creel at the hip
			t.line(b, t.uy(0.235, FRONT), FRONT, [Vector2(0, -0.075), Vector2(0, -0.03), Vector2(0, 0.015), Vector2(0, 0.062)], 0.042, skin, 0.004, 0.7, MB.SKIN)
			for s: float in [-1.0, 1.0]:
				t.line(b, t.uy(0.235, FRONT), FRONT, [Vector2(s * 0.02, -0.08), Vector2(s * 0.021, -0.03), Vector2(s * 0.02, 0.015), Vector2(s * 0.016, 0.062)], 0.011, top.lightened(0.3), 0.007, 1.0)
			_belt(b, t, 0.14, 0.166, cloth, 0.011, MB.CLOTH)
			b.tube(PackedVector3Array([Vector3(0.07, 0.29, 0.03), Vector3(0.0, 0.245, 0.085), Vector3(-0.09, 0.18, 0.05)]), 0.006, TIMBER, MB.LEATHER, 4, -1.0, 0.2, false)
			var v0 := b.solid.v.size()
			b.lathe(PackedVector2Array([Vector2(0.03, 0.0), Vector2(0.046, 0.02), Vector2(0.044, 0.05), Vector2(0.03, 0.07), Vector2(0.036, 0.08)]), -0.085, 0.105, -0.055, CANE, MB.WEAVE, 9)
			_fine(b, v0, 2.4)
			_limb(b, [Vector3(-0.085, 0.175, -0.055), Vector3(-0.09, 0.205, -0.062), Vector3(-0.1, 0.222, -0.07)], [0.013, 0.007, 0.018], Color(0.62, 0.74, 0.82), MB.GLAZE, 5)
		"pemburu":
			_belt(b, t, 0.14, 0.164, TIMBER.darkened(0.2), 0.011, MB.LEATHER)
			_ball(b, 0.013, 0, 0.152, 0.094, STEEL, MB.GOLD, Vector3(1.2, 1, 0.4), 6, 4)
			# pelt over the shoulders, with a baldric and a quiver of darts
			t.shell(b, 0.0, TAU, func(a: float) -> float: return t.uy(0.235 - 0.022 * _facing(a) + 0.012 * sin(a * 6.0), a), t.uy(0.305), 0.015, 15, 2, Color(0.66, 0.42, 0.22), MB.FUR, 0.008)
			for k in 6:
				t.dot(b, t.uy(0.262, 0.4 + k), FRONT + (k - 2.5) * 0.62, 0.0105, 0.008, Color(0.96, 0.88, 0.7), 0.0235, 5)
			b.tube(PackedVector3Array([Vector3(-0.082, 0.274, 0.058), Vector3(-0.046, 0.24, 0.092), Vector3(0.004, 0.204, 0.1), Vector3(0.082, 0.155, 0.056)]), 0.0085, TIMBER.darkened(0.1), MB.LEATHER, 4, -1.0, 0.2, false)
			var iq := b.solid.v.size()
			_turn(b, Vector3(0.045, 0.16, -0.105), Vector3(0, 0, 0.42))
			b.lathe(PackedVector2Array([Vector2(0.024, 0.0), Vector2(0.03, 0.02), Vector2(0.03, 0.13), Vector2(0.034, 0.14)]), 0, 0, 0, CANE.darkened(0.15), MB.WEAVE, 7)
			for k in 3:
				b.cyl(0.007, 0.003, 0.05, (k - 1) * 0.015, 0.135, 0.004 * (k % 2), [Color(0.9, 0.25, 0.18), Color(0.97, 0.94, 0.86), GOLD][k], MB.COL, 4)
			b.reset()
			_rigid(b, iq, Anim.B.CHEST)
		"jaafar":
			_belt(b, t, 0.138, 0.168, Color(0.72, 0.18, 0.12), 0.012, MB.SONGKET)
			_ball(b, 0.02, 0, 0.153, 0.096, GOLD, MB.GOLD, Vector3(1.2, 1, 0.4), 8, 4)
			# tiger pelt cape with stripes and paws knotted on the chest
			var fur := MB.C("ee9428")
			var cape := Loft.new([[0.075, -0.03, 0.118, 0.105], [0.13, -0.022, 0.113, 0.1], [0.19, -0.012, 0.106, 0.09], [0.245, -0.005, 0.1, 0.08], [0.285, 0, 0.082, 0.066], [0.31, 0, 0.05, 0.05]])
			var i0 := b.solid.v.size()
			cape.shell(b, FRONT + 0.95, FRONT + TAU - 0.95, 0.0, 1.0, 0.004, 14, 4, fur, MB.FUR)
			for k in 4:
				for s: float in [-1.0, 1.0]:
					cape.band(b, 0.14 + k * 0.17, PI * 0.5 + s * 0.12, PI * 0.5 + s * (1.3 + 0.2 * (k % 2)), 0.019, INK, 0.009, 0.1, MB.COL, 4, 0.05)
			_hang(b, i0, Anim.B.SOFT_B, 0.27, 0.03)
			for s: float in [-1.0, 1.0]:
				_limb(b, [Vector3(s * 0.066, 0.29, 0.045), Vector3(s * 0.04, 0.262, 0.078), Vector3(s * 0.018, 0.235, 0.088)], [0.022, 0.018, 0.021], [fur, fur, Color(0.99, 0.93, 0.8)], MB.FUR, 6)
			_tail(b, Anim.B.SOFT_B, [Vector3(0, 0.12, -0.13), Vector3(0.01, 0.07, -0.165), Vector3(0.03, 0.05, -0.2), Vector3(0.05, 0.075, -0.225), Vector3(0.055, 0.1, -0.23)], [0.017, 0.0155, 0.0145, 0.014, 0.003], [fur, INK, fur, INK, INK], MB.FUR, 6)
			b.torus(0.052, 0.006, 0, 0.292, 0.012, Color(0.97, 0.94, 0.86), MB.COL, 12, 4, Vector3(0.35, 0, 0))   # bone necklace
		"pendekar", "pendekar_kulit", "pendekar_zirah", "awang", "laksamana":
			_placket(b, t, 0.205, 0.302, GOLD, 0.016, GOLD.lightened(0.3), 3)
			var sl := Loft.new([[0.09, 0, 0.113, 0.101], [0.105, 0, 0.113, 0.101], [0.14, 0, 0.106, 0.094], [0.178, 0.002, 0.098, 0.086], [0.196, 0.003, 0.091, 0.079]])
			sl.us = 2.2
			sl.skin(b, 13, 3, cloth, MB.SONGKET)   # samping
			_belt(b, sl, 0.092, 0.102, GOLD, 0.004, MB.GOLD)
			sl.line(b, sl.uy(0.13, FRONT), FRONT - 0.42, [Vector2(0.03, 0.05), Vector2(0.012, 0.015), Vector2(-0.004, -0.02), Vector2(-0.01, -0.048)], 0.011, GOLD, 0.006, 1.0, MB.GOLD)
			var sash := MB.C("f4ead0") if kind.begins_with("pendekar") else (MB.C("f0b428") if kind == "laksamana" else MB.C("c02630"))
			_belt(b, t, 0.176, 0.206, sash, 0.013, MB.COTTON)
			_tail(b, Anim.B.SOFT_F, [Vector3(-0.072, 0.19, 0.062), Vector3(-0.088, 0.14, 0.088), Vector3(-0.084, 0.085, 0.092)], [0.009, 0.018, 0.012], sash, MB.COTTON, 5)
			_tail(b, Anim.B.SOFT_F, [Vector3(-0.072, 0.19, 0.062), Vector3(-0.066, 0.15, 0.096), Vector3(-0.06, 0.11, 0.104)], [0.009, 0.016, 0.01], sash.darkened(0.1), MB.COTTON, 5)
			_sheathed_keris(b, gold)
			if gold:
				_ball(b, 0.024, 0, 0.191, 0.091, GOLD, MB.GOLD, Vector3(1.3, 0.9, 0.35), 8, 4)   # pending buckle
			if kind == "laksamana":
				# teratai collar and the yellow sash of office
				t.shell(b, 0.0, TAU, func(a: float) -> float: return t.uy(0.262 - 0.013 * absf(sin(a * 3.0)), a), t.uy(0.306), 0.013, 24, 1, MB.C("a8182c"), MB.SONGKET, 0.007)
				t.shell(b, 0.0, TAU, func(a: float) -> float: return t.uy(0.254 - 0.013 * absf(sin(a * 3.0)), a), func(a: float) -> float: return t.uy(0.264 - 0.013 * absf(sin(a * 3.0)), a), 0.018, 24, 1, GOLD, MB.GOLD)
				# short cloak of rank
				var ck := Loft.new([[0.062, -0.055, 0.125, 0.092], [0.12, -0.036, 0.118, 0.092], [0.19, -0.018, 0.106, 0.085], [0.25, -0.005, 0.099, 0.077], [0.288, 0, 0.082, 0.062]])
				var i0 := b.solid.v.size()
				ck.shell(b, 0.25, PI - 0.25, 0.0, 1.0, 0.004, 10, 4, MB.C("a8182c"), MB.SILK)
				ck.shell(b, 0.25, PI - 0.25, 0.0, 0.1, 0.008, 10, 1, GOLD, MB.GOLD)
				_hang(b, i0, Anim.B.SOFT_B, 0.27, 0.03)
			elif kind == "awang":
				t.line(b, t.uy(0.24, FRONT), FRONT, [Vector2(-0.085, 0.045), Vector2(-0.03, 0.012), Vector2(0.03, -0.018), Vector2(0.075, -0.04)], 0.022, MB.C("a01c28"), 0.009, 1.0)
			elif kind != "pendekar":
				ModelsArmour.wear(b, 1 if kind == "pendekar_kulit" else 2)
		"bomba":
			# the fire watch: tunic piped in yellow, broad sash, water-drop badge, coil of rope on the hip
			_placket(b, t, 0.19, 0.302, cloth, 0.017, GOLD, 3)
			_belt(b, t, 0.137, 0.147, cloth, 0.006, _cm)
			_belt(b, t, 0.152, 0.18, cloth, 0.013, MB.CLOTH)
			_tail(b, Anim.B.SOFT_F, [Vector3(-0.055, 0.166, 0.08), Vector3(-0.066, 0.125, 0.102), Vector3(-0.062, 0.078, 0.1)], [0.009, 0.0185, 0.012], cloth, _cm, 5)
			_tail(b, Anim.B.SOFT_F, [Vector3(-0.055, 0.166, 0.08), Vector3(-0.046, 0.135, 0.102), Vector3(-0.04, 0.1, 0.106)], [0.009, 0.0155, 0.01], cloth.darkened(0.12), _cm, 5)
			t.dot(b, t.uy(0.243, FRONT), FRONT + 0.62, 0.0185, 0.0185, GOLD, 0.006, 10, MB.GOLD, 0.003)
			t.dot(b, t.uy(0.243, FRONT), FRONT + 0.62, 0.0135, 0.0135, Color(0.97, 0.95, 0.9), 0.0105, 10)
			t.line(b, t.uy(0.243, FRONT), FRONT + 0.62, [Vector2(0, -0.0095), Vector2(0, -0.003), Vector2(0, 0.0105)], 0.0135, Color(0.2, 0.52, 0.85), 0.0125, 0.25)
			for k in 3:
				b.torus(0.036 - 0.001 * k, 0.0075, 0.082 + 0.004 * k, 0.142, -0.062 - 0.008 * k, CANE.lightened(0.06 * (k % 2)), MB.ROPE, 12, 4, Vector3(PI * 0.5, 0, 0.55))
			b.tube(PackedVector3Array([Vector3(0.078, 0.176, -0.066), Vector3(0.092, 0.172, -0.05), Vector3(0.098, 0.16, -0.03)]), 0.006, CANE.darkened(0.2), MB.ROPE, 4, -1.0, 0.2, false)
		"jaga":
			# their captain: songket samping, gold-edged baldric, alarm whistle on a cord
			_placket(b, t, 0.205, 0.302, GOLD, 0.016, GOLD.lightened(0.3), 3)
			var sl := Loft.new([[0.09, 0, 0.113, 0.101], [0.105, 0, 0.113, 0.101], [0.14, 0, 0.106, 0.094], [0.178, 0.002, 0.098, 0.086], [0.196, 0.003, 0.091, 0.079]])
			sl.us = 2.2
			sl.skin(b, 13, 3, MB.C("7a1f2a"), MB.SONGKET)
			_belt(b, sl, 0.092, 0.104, GOLD, 0.004, MB.GOLD)
			_belt(b, t, 0.174, 0.206, cloth, 0.013, MB.CLOTH)
			_tail(b, Anim.B.SOFT_F, [Vector3(0.066, 0.19, 0.066), Vector3(0.082, 0.14, 0.09), Vector3(0.078, 0.082, 0.094)], [0.009, 0.019, 0.013], [cloth, cloth, GOLD], _cm, 5)
			_ball(b, 0.024, 0, 0.19, 0.092, GOLD, MB.GOLD, Vector3(1.3, 0.95, 0.35), 8, 4)
			t.line(b, t.uy(0.24, FRONT), FRONT, [Vector2(-0.085, 0.045), Vector2(-0.03, 0.012), Vector2(0.03, -0.018), Vector2(0.072, -0.034)], 0.027, GOLD, 0.0075, 1.0, MB.GOLD)
			t.line(b, t.uy(0.24, FRONT), FRONT, [Vector2(-0.085, 0.045), Vector2(-0.03, 0.012), Vector2(0.03, -0.018), Vector2(0.072, -0.034)], 0.018, MB.C("3a2e28"), 0.0095, 1.0)
			t.dot(b, t.uy(0.25, FRONT), FRONT + 0.68, 0.0185, 0.0185, GOLD, 0.006, 10, MB.GOLD, 0.003)
			t.line(b, t.uy(0.25, FRONT), FRONT + 0.68, [Vector2(0, -0.0095), Vector2(0, -0.003), Vector2(0, 0.0105)], 0.0135, Color(0.2, 0.52, 0.85), 0.0115, 0.25)
		"nyonya":
			# sheer kebaya: pale lace edges meeting at three kerosang brooches, open below
			var lace := top.lerp(Color(1, 0.98, 0.94), 0.72)
			t.line(b, t.uy(0.28, FRONT), FRONT, [Vector2(0, -0.045), Vector2(0, -0.012), Vector2(0, 0.022)], 0.04, Color(0.99, 0.95, 0.9), 0.004, 0.55)
			for s: float in [-1.0, 1.0]:
				t.line(b, t.uy(0.225, FRONT), FRONT, [Vector2(s * 0.034, -0.088), Vector2(s * 0.017, -0.05), Vector2(s * 0.009, -0.01), Vector2(s * 0.018, 0.04), Vector2(s * 0.03, 0.078)], 0.02, lace, 0.007, 0.9)
				for k in 3:
					t.dot(b, t.uy(0.165 + k * 0.03, FRONT), FRONT + s * (0.62 - k * 0.08), 0.0125, 0.0125, Color(0.95, 0.24, 0.42) if top.r < 0.7 else Color(0.99, 0.98, 0.9), 0.006, 5)
					t.dot(b, t.uy(0.165 + k * 0.03, FRONT), FRONT + s * (0.62 - k * 0.08), 0.005, 0.005, GOLD, 0.008, 4)
			t.shell(b, FRONT + 0.35, FRONT + TAU - 0.35, t.uy(0.136), t.uy(0.156), 0.012, 12, 1, lace, MB.COTTON)
			for k in 3:
				_ball(b, 0.0125, 0, 0.21 + k * 0.03, 0.079 - k * 0.007, GOLD, MB.GOLD, Vector3(1, 1, 0.6), 5, 3)
			b.torus(0.044, 0.0055, 0, 0.297, 0.008, GOLD, MB.GOLD, 10, 3, Vector3(0.3, 0, 0))
		"baba":
			# Chinese jacket over a pale skirt: stand collar, knot buttons, contrast hem
			t.shell(b, 0.0, TAU, 0.0, t.uy(0.092), 0.007, 14, 2, bot, _bm)
			t.shell(b, 0.0, TAU, t.uy(0.088), t.uy(0.108), 0.015, 14, 1, top.lightened(0.45), _tm)
			_placket(b, t, 0.115, 0.3, top.darkened(0.3), 0.009, GOLD, 5)
			for k in 4:
				var y := 0.135 + k * 0.04
				t.line(b, t.uy(y, FRONT), FRONT, [Vector2(-0.025, 0), Vector2(0, 0.001), Vector2(0.025, 0)], 0.007, GOLD, 0.0065, 0.6)
			for s: float in [-1.0, 1.0]:   # woven medallions
				t.dot(b, t.uy(0.21, FRONT), FRONT + s * 0.72, 0.022, 0.022, top.lightened(0.3), 0.0045, 9)
				t.dot(b, t.uy(0.21, FRONT), FRONT + s * 0.72, 0.012, 0.012, top.darkened(0.15), 0.006, 7)
		"ming":
			t.shell(b, 0.0, TAU, 0.0, t.uy(0.046), 0.006, 16, 1, top.darkened(0.45), _tm)
			_belt(b, t, 0.158, 0.182, INK.lightened(0.08), 0.012, MB.LEATHER)
			for k in 5:
				t.dot(b, t.uy(0.17, FRONT), FRONT + (k - 2) * 0.42, 0.011, 0.0095, Color(0.45, 0.82, 0.6) if k == 2 else GOLD, 0.0155, 6, MB.GOLD, 0.003)
			# rank badge on the chest: crane over waves
			t.line(b, t.uy(0.235, FRONT), FRONT, [Vector2(-0.034, 0), Vector2(-0.011, 0), Vector2(0.011, 0), Vector2(0.034, 0)], 0.062, GOLD, 0.005, 1.0, MB.GOLD)
			t.line(b, t.uy(0.235, FRONT), FRONT, [Vector2(-0.028, 0), Vector2(-0.01, 0), Vector2(0.01, 0), Vector2(0.028, 0)], 0.05, top.darkened(0.4), 0.0075, 1.0)
			t.line(b, t.uy(0.24, FRONT), FRONT, [Vector2(-0.022, 0.01), Vector2(-0.004, -0.004), Vector2(0.018, 0.012)], 0.013, Color(0.98, 0.96, 0.9), 0.01, 0.2)
			t.line(b, t.uy(0.219, FRONT), FRONT, [Vector2(-0.024, 0), Vector2(0, 0.002), Vector2(0.024, 0)], 0.009, Color(0.35, 0.65, 0.85), 0.01, 0.9)
			t.shell(b, 0.0, TAU, t.uy(0.288), t.uy(0.303), 0.011, 14, 1, Color(0.97, 0.94, 0.86), MB.COTTON)
		"nakhoda":
			# long open coat edged with gold over a white robe, wide sash
			t.shell(b, FRONT + 0.42, FRONT + TAU - 0.42, 0.0, t.uy(0.3), 0.014, 18, 6, top, _tm)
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
			_tail(b, Anim.B.SOFT_F, [Vector3(0.05, 0.175, 0.088), Vector3(0.058, 0.13, 0.118), Vector3(0.052, 0.075, 0.122)], [0.01, 0.019, 0.013], MB.C("c8342c"), MB.SONGKET, 5)
			# jambiya dagger in the sash
			_turn(b, Vector3(-0.025, 0.16, 0.108), Vector3(0.1, 0, -0.5))
			_limb(b, [Vector3(-0.014, -0.05, 0), Vector3(0.0, -0.035, 0), Vector3(0.002, 0.0, 0), Vector3(0, 0.02, 0)], [0.006, 0.0115, 0.014, 0.013], GOLD, MB.GOLD, 5)
			_limb(b, [Vector3(0, 0.02, 0), Vector3(0, 0.04, 0), Vector3(0, 0.062, 0)], [0.009, 0.008, 0.015], TIMBER.darkened(0.3), MB.WOOD, 5)
			b.reset()
		"portugis", "belanda", "inggeris":
			_belt(b, t, 0.146, 0.182, cloth, 0.014, MB.CLOTH)
			for s: float in ([-1.0, 1.0] if kind == "inggeris" else ([1.0] if kind == "belanda" else [])):   # white cross-belts, a bandolier
				var pts := PackedVector3Array()
				for k in 6:
					var a := FRONT + s * lerpf(-0.62, 0.6, k / 5.0)
					var u := t.uy(lerpf(0.292, 0.168, k / 5.0), a)
					pts.append(t.at(u, a) + t.normal(u, a) * 0.012)
				b.tube(pts, 0.0085, Color(0.95, 0.93, 0.86) if kind == "inggeris" else TIMBER.darkened(0.2), MB.LEATHER, 4, -1.0, 0.2, false)
			if kind == "portugis":   # a ruff at the neck and a steel gorget
				b.torus(0.06, 0.014, 0, 0.298, 0.006, Color(0.96, 0.94, 0.88), MB.COTTON, 12, 4)
			elif kind == "belanda":   # a falling collar of white linen
				b.torus(0.062, 0.01, 0, 0.292, 0.008, Color(0.96, 0.94, 0.88), MB.COTTON, 12, 4, Vector3(0.25, 0, 0))
		"lanun":
			# open vest, chest scar, broad sash, amulet
			t.shell(b, FRONT + 0.52, FRONT + TAU - 0.52, t.uy(0.15), t.uy(0.298), 0.012, 14, 4, top, _tm, 0.004)
			for s: float in [-1.0, 1.0]:
				var pts := PackedVector3Array()
				for k in 5:
					var u := t.uy(lerpf(0.152, 0.296, k / 4.0), FRONT + s * 0.54)
					pts.append(t.at(u, FRONT + s * 0.54) + t.normal(u, FRONT + s * 0.54) * 0.01)
				b.tube(pts, 0.0065, GOLD.darkened(0.1), MB.COL, 4, -1.0, 0.2, false)
			t.line(b, t.uy(0.23, FRONT), FRONT, [Vector2(-0.02, 0.012), Vector2(0, 0), Vector2(0.02, -0.014)], 0.006, skin.lerp(Color(0.8, 0.3, 0.25), 0.55), 0.004, 0.3, MB.SKIN)
			_belt(b, t, 0.142, 0.182, cloth, 0.015, MB.CLOTH)
			_tail(b, Anim.B.SOFT_F, [Vector3(-0.055, 0.165, 0.08), Vector3(-0.066, 0.12, 0.105), Vector3(-0.062, 0.07, 0.1)], [0.01, 0.021, 0.006], cloth, _cm, 5)
			_ball(b, 0.017, 0.01, 0.163, 0.098, GOLD, MB.GOLD, Vector3(1.2, 1, 0.4), 7, 4)
			b.torus(0.05, 0.0045, 0, 0.283, 0.018, TIMBER.darkened(0.3), MB.LEATHER, 12, 3, Vector3(0.42, 0, 0))
			b.cyl(0.007, 0.001, 0.028, 0, 0.238, 0.075, Color(0.98, 0.95, 0.86), MB.COL, 5)

## One arm, pivoted at the shoulder and hanging down with a slight bend towards the front.
static func _arm(a: MB, s: float, cs: Dictionary, kind: String, top: Color, skin: Color) -> void:
	var cuff := GOLD if cs.get("gold", false) or kind.begins_with("pendekar") else (MB.C("f0c232") if kind == "bomba" else top.lightened(0.4))
	var cmat := MB.GOLD if cs.get("gold", false) else MB.COTTON
	var elbow := Vector3(s * 0.022, -0.068, 0.002)
	var wrist := Vector3(s * 0.026, -0.108, 0.018)
	var hand := Vector3(s * HAND.x, HAND.y, HAND.z)
	if cs["cut"] == "vest":   # bare arm with an armlet
		_limb(a, [Vector3(0, 0.024, 0), Vector3(0, 0.008, 0), Vector3(s * 0.012, -0.032, 0), Vector3(s * 0.018, -0.053, 0), elbow, Vector3(s * 0.0235, -0.084, 0.0075), wrist, hand], [0.0006, 0.031, 0.033, 0.0295, 0.0275, 0.0262, 0.024, 0.02], skin, MB.SKIN, 6)
		if kind != "cina":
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
		if end == elbow:
			_limb(a, [Vector3(0, 0.026, 0), Vector3(0, 0.01, 0), up, last, end, end.lerp(up, -0.02)], [0.0006, 0.032, 0.0335, 0.031, 0.033, 0.02], [top, top, top, top, top, top.darkened(0.4)], _tm, 6)
		else:   # long sleeves bend at the elbow
			_limb(a, [Vector3(0, 0.026, 0), Vector3(0, 0.01, 0), up, Vector3(s * 0.018, -0.053, 0), Vector3(s * 0.022, -0.068, 0.002), Vector3(s * 0.0235, -0.084, 0.0075), last, end, end.lerp(up, -0.02)],
				[0.0006, 0.032, 0.0335, 0.0325 + wide * 0.35, 0.032 + wide * 0.5, 0.0315 + wide * 0.65, 0.031 + wide * 0.8, 0.033 + wide, 0.02], [top, top, top, top, top, top, top, top, top.darkened(0.4)], _tm, 6)
		_limb(a, [last.lerp(up, 0.12), last.lerp(end, 0.2), end.lerp(up, -0.05)], [0.031 + wide * 0.75, 0.0355 + wide, 0.036 + wide], cuff, cmat, 6)
		if end == elbow:
			_limb(a, [Vector3(s * 0.018, -0.054, 0), elbow, Vector3(s * 0.0235, -0.084, 0.0075), wrist, hand], [0.023, 0.0245, 0.0245, 0.0215, 0.018], skin, MB.SKIN, 6)
		else:
			_limb(a, [end.lerp(up, 0.2), wrist, hand], [0.022, 0.0215, 0.018], skin, MB.SKIN, 6)
		if kind in ["nyonya", "timah"]:
			a.torus(0.0235, 0.005, wrist.x, wrist.y - 0.006, wrist.z + 0.004, GOLD, MB.GOLD, 6, 3, Vector3(0.5, 0, 0))
		elif kind in ["jaafar", "pemburu"]:   # leather bracer
			_limb(a, [wrist.lerp(elbow, 0.7), wrist], [0.0265, 0.0255], TIMBER.darkened(0.2), MB.LEATHER, 6)
	# mitten hand: palm, curled fingers, thumb on the inner side
	_ball(a, 0.0262, hand.x, hand.y - 0.001, hand.z, skin, MB.SKIN, Vector3(0.84, 1.0, 1.0), 7, 4, 0.0, 0, 0.18)
	_ball(a, 0.0165, hand.x - s * 0.002, hand.y - 0.0205, hand.z + 0.008, skin, MB.SKIN, Vector3(1.0, 0.85, 1.25), 6, 4, 0.0, 0, 0.2)
	_ball(a, 0.0115, hand.x - s * 0.0185, hand.y + 0.001, hand.z + 0.0155, skin, MB.SKIN, Vector3(0.9, 1.35, 1.0), 5, 3, 0.0, 0, 0.1)

## One leg, pivoted at the hip.
static func _leg(l: MB, cs: Dictionary, kind: String, bot: Color, skin: Color) -> void:
	var cut: String = cs["cut"]
	var foot := skin
	if cut in ["robe", "sarong"]:
		_limb(l, [Vector3(0, 0.0, 0), Vector3(0, -0.05, 0), Vector3(0, -0.064, 0), Vector3(0, -0.078, 0), Vector3(0, -0.118, 0)], [0.03, 0.03, 0.029, 0.027, 0.02], bot.lightened(0.15) if cut == "robe" else skin, (_bm if cut == "robe" else MB.SKIN), 6)
	elif cs.get("rolled", false):
		_limb(l, [Vector3(0, 0.015, 0), Vector3(0, -0.02, 0), Vector3(0, -0.055, 0), Vector3(0, -0.056, 0)], [0.036, 0.041, 0.0385, 0.02], bot, _bm, 7)
		_limb(l, [Vector3(0, -0.044, 0), Vector3(0, -0.05, 0), Vector3(0, -0.062, 0), Vector3(0, -0.066, 0)], [0.036, 0.044, 0.044, 0.03], bot.lightened(0.18), _bm, 7)
		_limb(l, [Vector3(0, -0.05, 0), Vector3(0, -0.066, 0), Vector3(0, -0.082, -0.003), Vector3(0, -0.12, 0)], [0.025, 0.027, 0.027, 0.02], skin, MB.SKIN, 6)
	else:
		_limb(l, [Vector3(0, 0.015, 0), Vector3(0, -0.02, 0), Vector3(0, -0.047, 0), Vector3(0, -0.063, 0), Vector3(0, -0.079, 0), Vector3(0, -0.1, 0), Vector3(0, -0.102, 0)], [0.036, 0.042, 0.0402, 0.0388, 0.037, 0.034, 0.02], bot, _bm, 6)
		_limb(l, [Vector3(0, -0.09, 0), Vector3(0, -0.103, 0)], [0.0365, 0.037], GOLD if kind.begins_with("pendekar") or kind in ["awang", "laksamana"] else bot.darkened(0.25), MB.GOLD if cs.get("gold", false) else _bm, 7)
		_limb(l, [Vector3(0, -0.095, 0), Vector3(0, -0.125, 0)], [0.023, 0.02], skin, MB.SKIN, 6)
	match kind:
		"baba", "ming":   # cloth shoes with white soles
			foot = Color(0.17, 0.16, 0.2)
		"nyonya":   # beaded slippers
			foot = Color(0.93, 0.28, 0.46)
		"nakhoda":
			foot = MB.C("8a3a24")
	_ball(l, 0.032, 0, -0.1185, 0.017, foot, MB.SKIN if foot == skin else MB.LEATHER, Vector3(0.86, 0.5, 1.3), 7, 4, 0.0, 0, 0.2)
	match kind:
		"baba", "ming":
			_ball(l, 0.034, 0, -0.1275, 0.017, Color(0.95, 0.93, 0.88), MB.COL, Vector3(0.88, 0.22, 1.32), 8, 3)
		"nyonya":
			_ball(l, 0.0135, 0, -0.108, 0.043, GOLD, MB.GOLD, Vector3(1, 0.7, 1), 5, 3)
		"nakhoda":
			_limb(l, [Vector3(0, -0.12, 0.05), Vector3(0, -0.113, 0.068), Vector3(0, -0.094, 0.07)], [0.014, 0.009, 0.002], foot, MB.LEATHER, 4)
		"pendekar", "pendekar_kulit", "pendekar_zirah", "awang", "lanun", "petani", "petani_f", "cina":
			pass   # barefoot
		"portugis", "belanda", "inggeris":   # black leather shoes
			_ball(l, 0.036, 0, -0.118, 0.018, Color(0.15, 0.13, 0.13), MB.LEATHER, Vector3(0.86, 0.5, 1.32), 8, 4)
		_:   # sandals
			_ball(l, 0.034, 0, -0.1275, 0.017, TIMBER.darkened(0.25), MB.LEATHER, Vector3(0.84, 0.22, 1.28), 8, 3)
			l.torus(0.0245, 0.005, 0, -0.121, 0.026, TIMBER.darkened(0.25), MB.LEATHER, 6, 3, Vector3(-PI * 0.5, 0, 0), PI)

const KNOT := 0.22   # how much a knot of hair gives
const ELDER_HAIR := Color(0.74, 0.72, 0.69)
enum { ON_BODY, ON_HEAD, ON_ARM, ON_LEG }

## All parts of a person welded into one mesh, every vertex tied to its bones. Parts keep their own coordinates
## (arms from the shoulder, legs from the hip, head from the neck) until they are added here.
class Weld:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()
	var bones := PackedInt32Array()
	var wts := PackedFloat32Array()
	var skirt := 0.5   # how far cloth below the waist follows the legs
	const HEM := 0.3

	func add(b: MB, part: int, off := Vector3.ZERO, side := 0) -> void:
		var q := b.solid
		var i0 := v.size()
		var many := q.v.size()
		if Chars._marks.is_empty():
			for p in q.v:
				v.append(p + off)
				_bind(part, p, side, [])
		else:
			var who := PackedInt32Array()   # which mark a vertex belongs to
			who.resize(many)
			who.fill(-1)
			for m in Chars._marks.size():
				for i in range(int(Chars._marks[m][0]), int(Chars._marks[m][1])):
					who[i] = m
			for i in many:
				var p := q.v[i]
				v.append(p + off)
				_bind(part, p, side, Chars._marks[who[i]] if who[i] >= 0 else [])
		n.append_array(q.n)
		c.append_array(q.c)
		uv.append_array(q.uv)
		uv2.append_array(q.uv2)
		var k0 := idx.size()
		idx.append_array(q.idx)
		if i0 > 0:
			for k in range(k0, idx.size()):
				idx[k] += i0
		Chars._marks = []

	func _put(b0: int, w0: float, b1 := 0, w1 := 0.0, b2 := 0, w2 := 0.0, b3 := 0, w3 := 0.0) -> void:
		bones.append(b0); bones.append(b1); bones.append(b2); bones.append(b3)
		wts.append(w0); wts.append(w1); wts.append(w2); wts.append(w3)

	func _bind(part: int, p: Vector3, side: int, mark: Array) -> void:
		var sb := 0
		var sw := 0.0
		if not mark.is_empty():
			sb = mark[2]
			if float(mark[3]) == INF:
				_put(sb, 1.0)
				return
			sw = float(mark[4]) if float(mark[3]) == -INF else smoothstep(float(mark[3]), float(mark[4]), p.y)
		var k := 1.0 - sw
		match part:
			ON_HEAD:
				bones.append(Anim.B.HEAD); bones.append(sb); bones.append(0); bones.append(0)
				wts.append(k); wts.append(sw); wts.append(0.0); wts.append(0.0)
			ON_ARM:
				var o := Anim.B.UARM_L + side * 3
				var f := smoothstep(-0.05, -0.086, p.y)
				var w := smoothstep(-0.102, -0.116, p.y)
				_put(o, 1.0 - f, o + 1, f * (1.0 - w), o + 2, f * w)
			ON_LEG:
				var o := Anim.B.THIGH_L + side * 3
				var f := smoothstep(-0.047, -0.079, p.y)
				var w := smoothstep(-0.099, -0.111, p.y)
				_put(o, 1.0 - f, o + 1, f * (1.0 - w), o + 2, f * w)
			_:
				if p.y > 0.15:   # waist
					var ch := smoothstep(0.15, 0.212, p.y)
					_put(Anim.B.HIPS, (1.0 - ch) * k, Anim.B.CHEST, ch * k, sb, sw)
				else:            # seat and skirts are pushed about by the thighs
					var lg := smoothstep(0.15, 0.06, p.y) * skirt
					var le := smoothstep(-0.055, 0.055, p.x)
					if sw == 0.0 and skirt > 0.6:   # the hem of a wrap goes with what hangs loose before and behind, a little
						sb = Anim.B.SOFT_F
						sw = HEM * smoothstep(0.11, 0.04, p.y)
						k = 1.0 - sw
					_put(Anim.B.HIPS, (1.0 - lg) * k, Anim.B.THIGH_L, lg * le * k, Anim.B.THIGH_R, lg * (1.0 - le) * k, sb, sw)

	func build() -> ArrayMesh:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_TEX_UV2] = uv2
		arr[Mesh.ARRAY_BONES] = bones
		arr[Mesh.ARRAY_WEIGHTS] = wts
		arr[Mesh.ARRAY_INDEX] = idx
		MB.init_materials()
		# with simpler versions inside, which the renderer picks by itself when the figure is small on the screen
		var im := ImporterMesh.new()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, MB.mat_solid)
		im.generate_lods(60.0, 60.0, [])
		return im.get_mesh()

## Has this figure been made already?
static func known(kind: String, variant: int, age: int, garb := "") -> bool:
	if garb != "":
		return _cache.has("%s:%d:%d:%s:" % [kind, posmod(variant, VillageDress.count(kind, age)) % 3, age, Outfits.figure(garb, kind)])
	return _cache.has("%s:%d:%d" % [kind, posmod(variant, VillageDress.count(kind, age)), age])

## The welded figure of a kind in one of its looks. garb: an outfit set worn instead of the dress of the kind
## (Outfits; "" = none). who: whose face and skin it is, when the kind is the dress of a trade put on by somebody of
## a community ("nelayan" on a "cina_f"; "" = the kind's own). Without either, everything is as it always was, down
## to the name the mesh is kept under; with one, the person keeps the face and skin of their own kind, by the first
## three looks of it, and the name grows by the set and by whose face it is.
static func _meshes(kind: String, variant: int, age := 1, garb := "", who := "") -> Dictionary:
	var out: Array = []
	_sculpt(out, null, kind, variant, age, garb, who)
	return out[0]

## The same for somebody who can wait (Ahead): a figure takes tens of milliseconds, and so it is made in six pieces; each time `go` is
## given, the next one is. Others may be made in between: what belongs to the one being sculpted is put away meanwhile (_aside).
class Pace extends RefCounted:
	signal go
	var over := false

static func begin(pace: Pace, kind: String, variant: int, age := 1, garb := "") -> void:
	_sculpt([], pace, kind, variant, age, garb, "")

static func _aside() -> Array:
	var mine := [_hc, _tm, _bm, _cm, _marks, Outfits._trim]
	_hc = HAIR
	_tm = MB.COTTON
	_bm = MB.COTTON
	_cm = MB.COTTON
	_marks = []
	return mine

static func _again(mine: Array) -> void:
	_hc = mine[0]
	_tm = mine[1]
	_bm = mine[2]
	_cm = mine[3]
	_marks = mine[4]
	Outfits._trim = mine[5]

static func _sculpt(out: Array, pace: Pace, kind: String, variant: int, age: int, garb: String, who: String) -> void:
	var cs: Dictionary = COSTUMES[kind]
	var tops: Array = cs["top"]
	var bots: Array = cs["bottom"]
	var given := variant
	variant = posmod(variant, VillageDress.count(kind, age))
	var key := "%s:%d:%d" % [kind, variant, age]
	garb = Outfits.figure(garb, kind) if age > 0 else ""   # (children keep their own dress)
	if who == kind or age == 0 or not COSTUMES.has(who):
		who = ""
	var me := kind if who == "" else who   # whose face and skin
	if garb != "" or who != "":
		variant = posmod(given, VillageDress.count(me, age)) % 3
		key = "%s:%d:%d:%s:%s" % [kind, variant, age, garb, who]
	if _cache.has(key):
		out.append(_cache[key])
		if pace != null:
			pace.over = true
		return
	var mine: Dictionary = COSTUMES[me]
	var look: Dictionary = Outfits.look(kind, garb, mine.get("lips", false)) if garb != "" or who != "" else {}
	if not look.is_empty():   # the colours of the set, or of a woman's working dress
		tops = look["top"]
		bots = look["bottom"]
	var top := MB.C(tops[variant % tops.size()])
	var bot := MB.C(bots[variant % bots.size()])
	var cloths: Array = look.get("cloth", cs.get("cloth", ["d8482e", "f0e6cc", "e0a83a"]))
	var cloth := MB.C(cloths[variant % cloths.size()])
	var skin: Color = SKIN[(variant + me.length()) % 3]
	if TONES.has(me):
		skin = TONES[me][variant % (TONES[me] as Array).size()]
	elif me in ["nyonya", "ming", "baba"]:
		skin = SKIN[2].lerp(SKIN[0], 0.15 * variant)
	var style := ""
	if variant >= 3:
		var row: Array = VillageDress.LOOKS[kind][variant - 3]
		top = MB.C(row[0])
		bot = MB.C(row[1])
		cloth = MB.C(row[2])
		style = row[3]
		if VillageDress.porter(style):
			cs = cs.duplicate()
			cs["cut"] = "vest"
			cs["sleeve"] = "bare"
			cs["rolled"] = true
		elif kind == "india":
			cs = cs.duplicate()
			cs["sleeve"] = "long" if style == "dyer" else "short"
	var folk: bool = cs.has("folk")
	if not look.is_empty():
		cs = cs.duplicate()
		cs["cut"] = look["cut"]
	var cut: String = cs["cut"]
	var girl: bool = mine.get("lips", false)
	var grade: int = look.get("grade", 0)
	var bk := kind      # whose accessories the body and limbs wear
	var bv := 1 if kind == "iban" and not style.is_empty() else variant
	_hc = HAIR
	if kind in ["belanda", "inggeris"]:
		_hc = [Color(0.62, 0.44, 0.22), Color(0.4, 0.26, 0.16), Color(0.72, 0.56, 0.3)][variant % 3]
	elif kind == "portugis":
		_hc = [HAIR, Color(0.3, 0.2, 0.14), HAIR][variant % 3]
	if age != 1:
		cs = cs.duplicate()
	if age == 0:   # children: plain clothes in bright colours, nothing heavy to carry
		for k: String in ["moustache", "stubble", "gold", "armed", "grey"]:
			cs.erase(k)
		cs["rest"] = "idle"
		top = top.lightened(0.1)
		if not folk and kind not in ["nyonya", "baba", "ming"]:
			bk = "kid"
			cs["cut"] = "sarong" if girl else ("baju" if cut != "robe" else cut)
		if kind in ["iban", "kadazan_f"] and variant == 2:   # no shield, no carrying basket
			bv = 0
	elif age == 2:
		_hc = ELDER_HAIR
		cs["grey"] = true
		skin = skin.lerp(Color(0.86, 0.68, 0.54), 0.12)
	var fc := cs        # the costume the face is drawn by: their own, whatever they have on
	if me != kind:
		fc = mine.duplicate()
		if age == 2:
			fc["grey"] = true
	_marks = []
	_stuffs(kind, look, grade, variant, age)
	var w := Weld.new()
	w.skirt = {"robe": 0.82, "sarong": 0.86, "veshti": 0.84}.get(cs["cut"], 0.5)
	var b := MB.new()
	b.grain = 1.6
	if not look.is_empty():
		Outfits.body(b, look, grade, girl, top, bot, cloth, skin, variant)
	elif cs.has("court") and age > 0:
		CourtFigs.body(b, cs, variant, top, bot, cloth, skin)
	elif folk:
		_folk_body(b, cs, kind, bv, top, bot, cloth, skin)
	else:
		_body(b, cs, bk, variant, top, bot, cloth, skin)
	if not style.is_empty():
		VillageDress.gear(b, style, top, cloth)
	w.add(b, ON_BODY)
	if pace != null:
		var put := _aside()
		await pace.go
		_again(put)
	var h := MB.new()
	h.grain = 1.6
	var hl := _head_loft()
	hl.skin(h, 14, 8, skin, MB.SKIN, Color(-1, 0, 0), 0.0, hl.uy(0.21), 0.16)   # hair or a hat closes the crown
	# A flush beneath each eye, blended into the head so it shares the face's normals and shadow.
	for i in h.solid.v.size():
		var p: Vector3 = h.solid.v[i]
		if p.z > 0.04 and p.y > 0.04 and p.y < 0.12:
			var offset := Vector2(absf(p.x) - 0.088, p.y - 0.079) / Vector2(0.06, 0.036)
			var flush := 1.0 - smoothstep(0.0, 1.0, offset.length_squared())
			h.solid.c[i] = h.solid.c[i].lerp(Color(0.95, 0.27, 0.21), flush * (0.35 if skin.r > 0.75 else 0.22))
	_face(h, hl, fc, skin, me if age > 0 else "")
	if mine.has("folk"):
		_folk_face(h, hl, fc, me if age > 0 or me == "india_f" else "", variant)
	if pace != null:
		var put := _aside()
		await pace.go
		_again(put)
	if age == 0:
		_child_hair(h, hl, kind, variant, girl, cloth, skin)
	elif not look.is_empty():
		Outfits.head(h, hl, look, grade, variant, top, cloth, skin)
	elif not style.is_empty():
		VillageDress.head(h, hl, style, top, cloth, skin, girl)
	elif cs.has("court"):
		CourtFigs.head(h, hl, cs, variant, top, cloth, skin)
	elif folk:
		_folk_hat(h, hl, cs, kind, variant, top, cloth, skin)
	else:
		_headgear(h, hl, cs, kind, top, cloth, skin)
	if age == 2 and not girl and kind not in ["laksamana", "awang", "ming", "nakhoda", "jaafar", "imam", "tokong_sami", "lemambang"]:
		_elder_whiskers(h, hl, variant)
	var crown := 0.0   # what a load on the head would stand on
	for p in h.solid.v:
		if p.x * p.x + p.z * p.z < 0.0036:
			crown = maxf(crown, p.y)
	var wide := _head_wide(h)
	var reach := _head_reach(h)
	w.add(h, ON_HEAD, Anim.P_NECK)
	for side in 2:
		if pace != null:
			var put := _aside()
			await pace.go
			_again(put)
		var s := 1.0 - 2.0 * side
		var a := MB.new()
		a.grain = 1.6
		if not look.is_empty():
			Outfits.arm(a, s, look, grade, top, skin, cloth, girl)
		elif folk:
			_folk_arm(a, s, cs, kind, variant, top, skin)
		else:
			_arm(a, s, cs, kind if bk != "kid" else ("petani" if not girl else ""), top, skin)
		w.add(a, ON_ARM, Vector3(s * Anim.P_SHOULDER.x, Anim.P_SHOULDER.y, 0), side)
		var l := MB.new()
		l.grain = 1.6
		if not look.is_empty():
			Outfits.leg(l, look, grade, bot, skin, top, girl)
		elif VillageDress.porter(style):
			_leg(l, cs, kind, bot, skin)
		elif folk:
			_folk_leg(l, cs, kind, bot, skin)
		else:
			_leg(l, cs, kind if bk != "kid" else "petani", bot, skin)
		w.add(l, ON_LEG, Vector3(s * Anim.P_THIGH.x, Anim.P_THIGH.y, 0), side)
	if pace != null:
		var put := _aside()
		await pace.go
		_again(put)
	_hc = HAIR
	_tm = MB.COTTON
	_bm = MB.COTTON
	_cm = MB.COTTON
	var d := {"mesh": w.build(), "scale": cs.get("scale", 1.0), "crown": Anim.P_NECK.y + crown - 0.012, "skirt": cs["cut"] in ["robe", "sarong", "veshti"], "female": girl, "rest": cs.get("rest", ""),
		"set": garb != "", "me": me, "look": variant, "skin": skin, "grade": Outfits.grade(garb), "wide": wide, "reach": reach}
	if not _cache.has(key):   # (somebody may have needed it at once meanwhile)
		_cache[key] = d
	out.append(_cache[key])
	if pace != null:
		pace.over = true

## Half the width of a head with its hair and its hat: how far it reaches to the sides all round (ElbowRoom). A pigtail, a feather or
## the corner of a cloth that stands out on one side does not count.
static func _head_wide(h: MB) -> float:
	var far := PackedFloat32Array()
	far.resize(24)
	for p in h.solid.v:
		var k := int((atan2(p.z, p.x) + PI) / TAU * 24.0) % 24
		far[k] = maxf(far[k], sqrt(p.x * p.x + p.z * p.z))
	far.sort()
	return maxf(far[15], 0.15)

const ROUND := 12   # so many ways round the head,
const TIERS := 3    # and these downwards, level and upwards

## What stands out from a head with what is on it, from its middle: to each of so many sides the point farthest out. A knot of
## hair at the back, a turban, a beard (ElbowRoom: a head bowed or turned away is nearer to somebody behind it than its width
## says). Without what hangs and swings (but for the half of it that is fast to the head), and without a pin that stands out
## on one side only.
static func _head_reach(h: MB) -> PackedVector3Array:
	var far := PackedVector3Array()
	far.resize(ROUND * TIERS)
	var v := h.solid.v
	for i in v.size():
		var q: Vector3 = v[i] - Vector3(0, 0.12, 0)
		var l := q.length()
		if l < 0.15:
			continue
		var at := _reach_at(q / l)
		if l <= far[at].length():
			continue
		var loose := false
		for m: Array in _marks:
			if i >= int(m[0]) and i < int(m[1]) and int(m[2]) != Anim.B.HEAD and (is_inf(float(m[3])) or v[i].y < (float(m[3]) + float(m[4])) * 0.5):
				loose = true
				break
		if not loose:
			far[at] = q
	var out := PackedVector3Array()
	for y in TIERS:
		for k in ROUND:
			var q := far[y * ROUND + k]
			if q != Vector3.ZERO:
				var beside := maxf(far[y * ROUND + (k + 1) % ROUND].length(), far[y * ROUND + (k + ROUND - 1) % ROUND].length())
				out.append(q.limit_length(maxf(beside, 0.15) + 0.025))
	return out

static func _reach_at(d: Vector3) -> int:
	return (0 if d.y < -0.5 else (1 if d.y < 0.5 else 2)) * ROUND + int((atan2(d.z, d.x) + PI) / TAU * ROUND) % ROUND

## What the clothes of somebody are made of: plain cotton for nearly everybody, some of it woven in stripes or checks
## in tones of its own colour, always the same for the same look; silk for the robes of the well-to-do. (Batik and
## songket stay where they are: only where the dress rules allow them.)
static func _stuffs(kind: String, look: Dictionary, grade: int, variant: int, age: int) -> void:
	_tm = MB.COTTON
	_bm = MB.COTTON
	_cm = MB.COTTON
	if not look.is_empty():
		if grade == 2 and look.get("body", "") in ["wrap", "coat", "gown", "aoqun", "drape"]:   # fine cloth
			_tm = MB.SILK
			_bm = MB.SILK
			_cm = MB.SILK
		elif look.get("body", "") in ["fisher", "miner"]:
			_tm = [MB.COTTON, MB.STRIPE, MB.CHECK][variant % 3]
		return
	var row: Array = STUFF.get(kind, [])
	if row.is_empty():
		return
	if age == 0 and kind not in ["nyonya", "baba", "ming"]:   # children: the bright small patterns
		_tm = [MB.CHECK, MB.COTTON, MB.STRIPE][variant % 3] if not COSTUMES[kind].has("folk") else row[0][variant % (row[0] as Array).size()]
	else:
		_tm = row[0][variant % (row[0] as Array).size()]
	_bm = row[1][variant % (row[1] as Array).size()]
	_cm = row[2][variant % (row[2] as Array).size()]

const _C := MB.COTTON
const _S := MB.STRIPE
const _K := MB.CHECK
const _L := MB.SILK
# kind -> jacket, wrap or trousers, third cloth: each by look (looks 3 and up are VillageDress's). Not in it: cotton.
const STUFF := {
	"petani": [[_C, _S, _C, _C, _S], [_C, _C, _S, _C, _C], [_C, _K, _C, _C, _K]],
	"nelayan": [[_C, _S, _K], [_C], [_K, _C, _K]],
	"pelombong": [[_C], [_C, _S, _C], [_K, _C, _K]],
	"lanun": [[_S], [_C], [_C, _K, _C]],
	"cina": [[_C, _C, _S, _C, _C, _S], [_C], [_C]],
	"cina_f": [[_C], [_C, _S, _C, _S, _C], [_C]],
	"india": [[_C, _S, _C, _C, _S], [_C], [_C]],
	"india_f": [[_C], [_C, _S, _C, _C, _S], [_C]],
	"iban": [[_C], [_S], [_C]],
	"baba": [[_L], [_C], [_L]],
	"nyonya": [[_C], [_C], [_L]],
	"ming": [[_L], [_L], [_L]],
	"nakhoda": [[_L], [_C], [_L]],
	"laksamana": [[_L], [_L], [_L]],
	"pendekar_zirah": [[_L], [_L], [_L]],
	"tokong_sami": [[_C], [_C], [_C]],
	"sultan": [[_L], [_L], [_L]],
	"lipur": [[_S], [_C], [_C]],
}

## The white whiskers of old men: a moustache, a wise long beard, or a trimmed one all round the jaw.
static func _elder_whiskers(h: MB, hl: Loft, variant: int) -> void:
	var um := hl.uy(0.058, FRONT)
	for s: float in [-1.0, 1.0]:
		hl.line(h, um, FRONT, [Vector2(s * 0.002, 0.0145), Vector2(s * 0.012, 0.0155), Vector2(s * 0.024, 0.0115), Vector2(s * 0.036, 0.0025)], 0.0135, _hc, 0.0065, 0.35, MB.HAIR)
	match variant:
		1:
			_limb(h, [Vector3(0, 0.044, 0.106), Vector3(0, 0.026, 0.115), Vector3(0, 0.004, 0.115), Vector3(0, -0.02, 0.11)], [0.022, 0.026, 0.018, 0.003], _hc, MB.HAIR, 7)
		2:
			var lo := func(a: float) -> float: return hl.uy(lerpf(0.052, 0.024, smoothstep(0.75, 1.0, _facing(a))), a)
			var hi := func(a: float) -> float: return hl.uy(lerpf(0.104, 0.045, smoothstep(0.66, 0.9, _facing(a))), a)
			hl.shell(h, FRONT - 1.3, FRONT + 1.3, lo, hi, 0.0105, 14, 3, _hc, MB.HAIR)

## Children wear no hats: each people has its own way of doing a child's hair.
static func _child_hair(h: MB, hl: Loft, kind: String, variant: int, girl: bool, cloth: Color, skin: Color) -> void:
	_ears(h, skin, kind in ["india_f", "iban_f"])
	var red := MB.C("d8342a")
	if kind in ["cina", "baba", "ming", "tokong_sami"]:   # shaven but for a fringe and a tied tuft
		hl.shell(h, 0.0, TAU, hl.uy(0.19), 1.0, 0.003, 14, 2, skin.lerp(_hc, 0.32), MB.SKIN)
		hl.shell(h, FRONT - 0.62, FRONT + 0.62, hl.uy(0.166), hl.uy(0.222), 0.012, 8, 2, _hc, MB.HAIR)
		_ball(h, 0.03, 0, 0.292, -0.01, _hc, MB.HAIR, Vector3(1, 1.15, 1), 7, 5)
		h.torus(0.021, 0.0085, 0, 0.274, -0.01, red, MB.COTTON, 8, 3)
		for s: float in [-1.0, 1.0]:
			_ball(h, 0.013, s * 0.03, 0.28, 0.004, red, MB.COTTON, Vector3(1.3, 0.8, 0.6), 5, 3)
		return
	if girl:
		_hair(h, hl, 0.17, 0.04, _hc, 0.015, false, true)
		_strands(h, hl, 0.2, 0.0185)
		match kind:
			"cina_f", "nyonya":   # two round buns with ribbons
				for s: float in [-1.0, 1.0]:
					_ball(h, 0.05, s * 0.098, 0.262, -0.02, _hc, MB.HAIR, Vector3.ONE, 8, 5)
					h.torus(0.036, 0.009, s * 0.082, 0.236, -0.018, red if kind == "cina_f" else MB.C("f0b428"), MB.COTTON, 8, 3, Vector3(0, 0, -s * 0.6))
					_tail(h, Anim.B.SOFT_H, [Vector3(s * 0.125, 0.235, -0.02), Vector3(s * 0.158, 0.2, -0.02), Vector3(s * 0.165, 0.155, -0.015)], [0.006, 0.013, 0.007], red if kind == "cina_f" else MB.C("f0b428"), MB.COTTON, 4)
			"india_f":   # one long plait with jasmine
				_tail(h, Anim.B.SOFT_H, [Vector3(0, 0.13, -0.13), Vector3(0, 0.08, -0.17), Vector3(0.004, 0.02, -0.17), Vector3(0, -0.05, -0.155), Vector3(0, -0.085, -0.15)], [0.036, 0.033, 0.026, 0.021, 0.005], _hc, MB.HAIR, 6)
				for k in 5:
					_ball(h, 0.0155, (k - 2) * 0.026, 0.142 - 0.006 * absf(k - 2), -0.158, JASMINE if k % 2 == 0 else Color(1.0, 0.6, 0.16), MB.COL, Vector3.ONE, 5, 3)
				_ball(h, 0.016, 0, -0.052, -0.156, red, MB.COTTON, Vector3(1.4, 0.8, 1), 5, 3)
			"kadazan_f", "bobohizan", "iban_f":   # beaded band and a high tail of hair
				hl.shell(h, 0.0, TAU, hl.uy(0.178), hl.uy(0.2), 0.0225, 24, 1, cloth, MB.SONGKET)
				_ball(h, 0.032, 0, 0.262, -0.095, _hc, MB.HAIR, Vector3.ONE, 7, 4)
				_tail(h, Anim.B.SOFT_H, [Vector3(0, 0.262, -0.11), Vector3(0, 0.235, -0.172), Vector3(0, 0.16, -0.19), Vector3(0, 0.1, -0.178)], [0.024, 0.034, 0.029, 0.005], _hc, MB.HAIR, 6)
				h.torus(0.026, 0.0085, 0, 0.262, -0.112, cloth if kind != "iban_f" else SILVER, MB.COTTON if kind != "iban_f" else MB.GOLD, 8, 3, Vector3(PI * 0.5, 0, 0))
			_:   # two pigtails with ribbons
				for s: float in [-1.0, 1.0]:
					_tail(h, Anim.B.SOFT_H, [Vector3(s * 0.142, 0.125, -0.05), Vector3(s * 0.178, 0.095, -0.055), Vector3(s * 0.18, 0.045, -0.05), Vector3(s * 0.168, 0.005, -0.045)], [0.02, 0.031, 0.027, 0.005], _hc, MB.HAIR, 6)
					_ball(h, 0.016, s * 0.158, 0.118, -0.05, cloth.lightened(0.1), _cm, Vector3(0.8, 1.2, 1.4), 6, 4)
		return
	_hair(h, hl, 0.166, 0.045, _hc, 0.014)
	_strands(h, hl, 0.2, 0.0175)
	_limb(h, [Vector3(0, 0.27, -0.02), Vector3(0.012, 0.302, -0.03), Vector3(0.034, 0.318, -0.04)], [0.02, 0.012, 0.002], _hc, MB.HAIR, 5)   # cowlick
	if kind in ["kadazan", "iban", "lemambang"] or (kind == "petani" and variant == 1):
		hl.shell(h, 0.0, TAU, hl.uy(0.176), hl.uy(0.204), 0.0225, 24, 1, cloth, MB.SONGKET if kind != "petani" else MB.CLOTH)
		_tail(h, Anim.B.SOFT_H, [Vector3(0.04, 0.188, -0.16), Vector3(0.062, 0.15, -0.178), Vector3(0.064, 0.105, -0.172)], [0.01, 0.018, 0.006], cloth, _cm, 5)
	if kind == "iban":
		_feather(h, Vector3(-0.09, 0.2, -0.09), Vector3(-0.3, 0.5, 0.28), 0.14)

# ---------- the communities: Indian, Chinese, Kadazan and Iban villagers, clergy and miners ----------
# Their dress is described by the "folk" costumes: hats, sleeves and what they hold may differ by variant.

const SILVER := Color(0.88, 0.9, 0.95)
const BRASS := Color(0.86, 0.62, 0.24)
const JASMINE := Color(0.99, 0.97, 0.9)
const TONES := {   # skin by community, from lighter to deeper
	"india": [Color(0.66, 0.43, 0.28), Color(0.78, 0.53, 0.35), Color(0.57, 0.36, 0.24)],
	"india_f": [Color(0.76, 0.51, 0.34), Color(0.64, 0.42, 0.28), Color(0.85, 0.6, 0.41)],
	"sami": [Color(0.68, 0.45, 0.29)],
	"cina": [Color(1.0, 0.8, 0.61), Color(0.95, 0.72, 0.52), Color(0.98, 0.77, 0.58)],
	"cina_f": [Color(1.0, 0.83, 0.67), Color(0.99, 0.79, 0.61), Color(1.0, 0.82, 0.64)],
	"tokong_sami": [Color(0.97, 0.77, 0.58)],
	"portugis": [Color(0.93, 0.7, 0.54), Color(0.88, 0.64, 0.48), Color(0.96, 0.74, 0.58)],
	"belanda": [Color(1.0, 0.8, 0.68), Color(0.98, 0.76, 0.64), Color(1.0, 0.82, 0.7)],
	"inggeris": [Color(1.0, 0.8, 0.68), Color(0.99, 0.77, 0.65), Color(1.0, 0.83, 0.72)],
	"imam": [Color(0.86, 0.59, 0.39)],
	"pelombong": [Color(0.94, 0.7, 0.5), Color(0.76, 0.5, 0.33), Color(0.55, 0.36, 0.24)],
	"kadazan": [Color(0.94, 0.7, 0.49), Color(0.88, 0.62, 0.42), Color(0.97, 0.74, 0.54)],
	"kadazan_f": [Color(0.98, 0.76, 0.56), Color(0.93, 0.68, 0.48), Color(0.96, 0.73, 0.53)],
	"bobohizan": [Color(0.9, 0.65, 0.46)],
	"iban": [Color(0.84, 0.57, 0.37), Color(0.9, 0.64, 0.44), Color(0.78, 0.51, 0.33)],
	"iban_f": [Color(0.93, 0.68, 0.48), Color(0.88, 0.61, 0.42), Color(0.96, 0.73, 0.53)],
	"lemambang": [Color(0.8, 0.54, 0.35)],
}

## A costume entry that may be one value or one per variant.
static func _per(cs: Dictionary, key: String, variant: int, def: Variant) -> Variant:
	var v: Variant = cs.get(key, def)
	return (v as Array)[variant % (v as Array).size()] if v is Array else v

## Strip of cloth laid over a body through points (height, angle), w wide, with turned edges.
static func _ribbon(b: MB, l: Loft, pts: Array, w: float, col: Color, off: float, mat := MB.COTTON, edge := NOEDGE, ew := 0.2) -> void:
	var pos := PackedVector3Array()
	var nor := PackedVector3Array()
	for p: Vector2 in pts:
		var u := l.uy(p.x, p.y)
		nor.append(l.normal(u, p.y))
		pos.append(l.at(u, p.y))
	var i0 := b.solid.v.size()
	var m := pos.size()
	var cols := 4 if edge.r < 0.0 else 6
	for k in m:
		var side := nor[k].cross(pos[mini(k + 1, m - 1)] - pos[maxi(k - 1, 0)]).normalized() * w * 0.5
		var e := edge if edge.r >= 0.0 else col.darkened(0.2)
		var q := pos[k] + nor[k] * off
		var run := 0.05 * k
		Loft._vert(b, pos[k] - side - nor[k] * 0.004, (nor[k] - side.normalized()).normalized(), e, Vector2(run, 0), mat, 0.2)
		Loft._vert(b, q - side, nor[k], e, Vector2(run, 0), mat, 0.2)
		if cols == 6:   # a border in another colour on both sides
			Loft._vert(b, q - side * (1.0 - ew) + nor[k] * 0.001, nor[k], col, Vector2(run, w * ew), mat, 0.2)
			Loft._vert(b, q + side * (1.0 - ew) + nor[k] * 0.001, nor[k], col, Vector2(run, w * (1.0 - ew)), mat, 0.2)
		Loft._vert(b, q + side, nor[k], e, Vector2(run, w), mat, 0.2)
		Loft._vert(b, pos[k] + side - nor[k] * 0.004, (nor[k] + side.normalized()).normalized(), e, Vector2(run, w), mat, 0.2)
	for k in m - 1:
		for s in cols - 1:
			var j := i0 + k * cols + s
			var a := b.solid.v[j]
			var flip := (b.solid.v[j + 1] - a).cross(b.solid.v[j + cols] - a).dot(b.base.basis * nor[k]) > 0.0
			if s == 0 or s == cols - 2:   # the turned edges take their side from the strip itself
				flip = (b.solid.v[j + 1] - a).cross(b.solid.v[j + cols] - a).dot(b.solid.n[j]) > 0.0
			if flip:   # clockwise is the outer face
				Loft._tri(b, j, j + cols, j + 1)
				Loft._tri(b, j + 1, j + cols, j + cols + 1)
			else:
				Loft._tri(b, j, j + 1, j + cols)
				Loft._tri(b, j + 1, j + cols + 1, j + cols)
	if mat > MB.CRAG:
		b.pattern(i0, l.us, true)   # the threads and stripes run along the strip

const NOEDGE := Color(-1, 0, 0)

## String of beads round the neck: hangs drop lower in front than behind.
static func _beads(b: MB, l: Loft, y: float, drop: float, cols: Array, n: int, r := 0.0085, off := 0.006, mat := MB.COL) -> void:
	for k in n:
		var a := FRONT + (float(k) / (n - 1) - 0.5) * 3.6
		var yy := y - drop * pow(_facing(a), 3.0)
		l.dot(b, l.uy(yy, a), a, r, r, cols[k % cols.size()], off, 5, mat, r * 0.7)

## Long wrapped skirt; low is its hem height. Returns its loft for trims.
static func _skirt(b: MB, col: Color, mat: float, low := 0.03, w := 0.098) -> Loft:
	var sl := Loft.new([[low, 0, w, w * 0.92], [low + 0.03, 0, w + 0.002, w * 0.94], [0.11, 0, 0.103, 0.092], [0.15, 0, 0.088, 0.076], [0.18, 0, 0.076, 0.066]])
	sl.skin(b, 12, 3, col, mat)
	return sl

## Vertical folds down a skirt, evenly round the visible front.
static func _pleats(b: MB, l: Loft, y0: float, y1: float, n: int, col: Color, w := 0.006) -> void:
	for k in n:
		var a := FRONT + (k - (n - 1) * 0.5) * 2.6 / n
		var um := l.uy((y0 + y1) * 0.5, a)
		l.line(b, um, a, [Vector2(0, (y0 - y1) * 0.5), Vector2(0, 0), Vector2(0, (y1 - y0) * 0.5)], w, col, 0.0035, 0.5)

## Crossed collar of a Chinese jacket, closing to the wearer's right.
static func _crosscollar(b: MB, t: Loft, col: Color, inner: Color, low := 0.18) -> void:
	_ribbon(b, t, [Vector2(0.305, FRONT - 0.95), Vector2(0.28, FRONT - 0.45), Vector2(0.245, FRONT + 0.02)], 0.02, col.darkened(0.1), 0.0055)
	t.line(b, t.uy(0.285, FRONT), FRONT, [Vector2(-0.018, 0.018), Vector2(0.0, -0.008), Vector2(0.018, 0.018)], 0.012, inner, 0.0045, 1.0)
	_ribbon(b, t, [Vector2(0.305, FRONT + 0.95), Vector2(0.28, FRONT + 0.45), Vector2(0.24, FRONT - 0.12), Vector2(low, FRONT - 0.75)], 0.022, col, 0.009)

static func _folk_body(b: MB, cs: Dictionary, kind: String, variant: int, top: Color, bot: Color, cloth: Color, skin: Color) -> void:
	var woman: bool = cs["cut"] == "sarong"
	var bare: bool = _per(cs, "sleeve", variant, "long") == "bare"
	var sh := 0.076 if woman else 0.088
	var t := Loft.new([[0.135, 0, 0.09, 0.077], [0.165, 0.002, 0.092, 0.08], [0.21, 0.003, 0.084, 0.073], [0.25, 0.002, sh, 0.068], [0.283, 0, sh - 0.01, 0.058], [0.305, -0.002, 0.05, 0.044], [0.325, -0.003, 0.036, 0.035]])
	if woman:
		t = Loft.new([[0.132, 0, 0.094, 0.083], [0.165, 0.002, 0.088, 0.077], [0.21, 0.003, 0.08, 0.071], [0.25, 0.002, sh, 0.066], [0.283, 0, sh - 0.01, 0.057], [0.305, -0.002, 0.05, 0.044], [0.325, -0.003, 0.036, 0.035]])
	match cs["cut"]:
		"baju", "vest", "sirat":
			Loft.new([[0.082, 0, 0.05, 0.045], [0.096, 0, 0.083, 0.068], [0.125, 0, 0.09, 0.076], [0.16, 0, 0.086, 0.074]]).skin(b, 12, 3, bot, _bm)
		"robe":
			t = Loft.new([[0.028, 0, 0.122, 0.112], [0.06, 0, 0.12, 0.108], [0.11, 0, 0.11, 0.096], [0.165, 0.002, 0.099, 0.085], [0.21, 0.003, 0.091, 0.077], [0.25, 0.002, 0.09, 0.07], [0.283, 0, 0.078, 0.058], [0.305, -0.002, 0.05, 0.044], [0.325, -0.003, 0.036, 0.035]])
	if cs["cut"] == "robe":
		t.skin(b, 14, 8, top, _tm)
	else:
		t.skin(b, 12, 6, skin if bare and kind != "iban_f" else top, (MB.SKIN if bare and kind != "iban_f" else _tm))
	match kind:
		"india":
			# white veshti with a coloured border, kurta or a shawl over bare shoulders
			var sl := _skirt(b, Color(0.98, 0.96, 0.9), MB.COTTON)
			_belt(b, sl, 0.034, 0.05, bot, 0.004, _bm)
			_belt(b, sl, 0.053, 0.058, GOLD, 0.004)
			_pleats(b, sl, 0.055, 0.15, 5, Color(0.84, 0.8, 0.72))
			_ribbon(b, sl, [Vector2(0.036, FRONT + 0.5), Vector2(0.09, FRONT + 0.42), Vector2(0.15, FRONT + 0.3)], 0.016, bot, 0.006, _bm)
			if bare:
				_belt(b, t, 0.146, 0.17, Color(0.98, 0.96, 0.9), 0.012)
				_ribbon(b, t, [Vector2(0.17, PI * 0.5 + 0.5), Vector2(0.27, PI * 0.5 + 0.9), Vector2(0.305, 0.1 + PI), Vector2(0.27, FRONT - 0.72), Vector2(0.2, FRONT - 0.62), Vector2(0.15, FRONT - 0.55)], 0.046, cloth, 0.013, _cm, GOLD)
				_beads(b, t, 0.305, 0.045, [GOLD], 12, 0.006)
			else:
				t.shell(b, 0.0, TAU, 0.0, t.uy(0.175), 0.016, 12, 1, top, _tm, 0.006)   # skirt of the kurta
				_belt(b, t, 0.136, 0.146, top.lerp(GOLD, 0.6), 0.024, _tm)
				_placket(b, t, 0.215, 0.305, top.lightened(0.45), 0.017, GOLD, 3)
				t.shell(b, 0.0, TAU, t.uy(0.297), t.uy(0.312), 0.007, 12, 1, top.lightened(0.45), _tm)
				_ribbon(b, t, [Vector2(0.2, PI * 0.5 - 0.6), Vector2(0.28, 0.75), Vector2(0.303, 0.0), Vector2(0.275, FRONT + 0.72), Vector2(0.21, FRONT + 0.62), Vector2(0.165, FRONT + 0.58)], 0.036, Color(0.98, 0.96, 0.9), 0.013, MB.COTTON, bot)
		"india_f":
			# sari: wrapped skirt with fanned pleats, contrast border, pallu over the left shoulder
			var sl := _skirt(b, bot, _bm)
			_belt(b, sl, 0.033, 0.053, cloth, 0.004, MB.SONGKET)
			_belt(b, sl, 0.055, 0.06, GOLD, 0.005, MB.GOLD)
			_pleats(b, sl, 0.06, 0.155, 5, bot.darkened(0.25), 0.007)
			for k in 7:   # woven gold sprigs
				sl.dot(b, sl.uy(0.085 + 0.03 * (k % 2), FRONT + (k - 3) * 0.36), FRONT + (k - 3) * 0.36 + 0.12, 0.006, 0.008, GOLD, 0.005, 4)
			_belt(b, t, 0.142, 0.166, bot, 0.011, _bm)
			_ribbon(b, t, [Vector2(0.15, FRONT - 1.35), Vector2(0.18, FRONT - 0.6), Vector2(0.225, FRONT + 0.05), Vector2(0.27, FRONT + 0.62), Vector2(0.302, 0.0), Vector2(0.27, 0.75), Vector2(0.2, 1.05), Vector2(0.14, 1.15)], 0.066, bot, 0.012, _bm, cloth, 0.3)
			_tail(b, Anim.B.SOFT_B, [Vector3(0.05, 0.15, -0.09), Vector3(0.055, 0.1, -0.122), Vector3(0.05, 0.05, -0.125)], [0.026, 0.034, 0.03], [bot, bot, cloth], _bm, 6)   # its fall behind
			_beads(b, t, 0.306, 0.038, [GOLD], 12, 0.0075, 0.006, MB.GOLD)
		"sami":
			# priest: white veshti with a gold border, saffron sash, bead necklace and shoulder cloth
			var sl := _skirt(b, Color(0.99, 0.97, 0.92), MB.COTTON)
			_belt(b, sl, 0.034, 0.052, GOLD, 0.004, MB.GOLD)
			_belt(b, sl, 0.055, 0.06, MB.C("c8322a"), 0.004)
			_pleats(b, sl, 0.06, 0.15, 5, Color(0.86, 0.82, 0.74))
			_belt(b, t, 0.144, 0.178, cloth, 0.013, _cm)
			_belt(b, t, 0.157, 0.164, GOLD, 0.0155, MB.GOLD)
			_tail(b, Anim.B.SOFT_F, [Vector3(0.045, 0.165, 0.085), Vector3(0.052, 0.115, 0.112), Vector3(0.048, 0.06, 0.115)], [0.01, 0.022, 0.018], [cloth, cloth, GOLD], _cm, 6)
			_ribbon(b, t, [Vector2(0.18, PI * 0.5 - 0.2), Vector2(0.28, 0.7), Vector2(0.304, 0.0), Vector2(0.27, FRONT + 0.75), Vector2(0.2, FRONT + 0.68), Vector2(0.17, FRONT + 0.64)], 0.042, cloth, 0.012, _cm, GOLD)
			_ribbon(b, t, [Vector2(0.29, FRONT + 0.6), Vector2(0.23, FRONT), Vector2(0.18, FRONT - 0.65)], 0.0055, JASMINE, 0.005)
			_beads(b, t, 0.306, 0.07, [MB.C("6e3420"), MB.C("6e3420"), MB.C("8a4a28")], 17, 0.0085)
			for s: float in [-1.0, 1.0]:   # ash lines on the chest
				t.line(b, t.uy(0.262, FRONT), FRONT + s * 0.95, [Vector2(-0.014, 0), Vector2(0, 0), Vector2(0.014, 0)], 0.005, JASMINE, 0.004, 0.8)
		"cina":
			if cs.cut == "vest":
				# The quay crew wear a gathered trouser waist and a knotted cotton sash.
				_belt(b, t, 0.135, 0.169, cloth, 0.013, MB.CLOTH)
				_belt(b, t, 0.16, 0.166, cloth.lightened(0.38), 0.015, _cm)
				_ball(b, 0.018, 0.056, 0.154, 0.078, cloth, _cm)
				_tail(b, Anim.B.SOFT_F, [Vector3(0.056, 0.155, 0.081), Vector3(0.065, 0.127, 0.089), Vector3(0.058, 0.087, 0.092)], [0.009, 0.016, 0.01], cloth, MB.CLOTH, 5)
				return
			# cross-collared jacket over trousers, cloth sash
			t.shell(b, 0.0, TAU, 0.0, t.uy(0.175), 0.016, 12, 1, top, _tm, 0.008)
			_belt(b, t, 0.134, 0.146, top.darkened(0.3), 0.0255, _tm)
			_crosscollar(b, t, cloth, JASMINE)
			_belt(b, t, 0.158, 0.18, cloth, 0.018, _cm)
			_tail(b, Anim.B.SOFT_F, [Vector3(-0.03, 0.166, 0.094), Vector3(-0.036, 0.125, 0.112), Vector3(-0.034, 0.085, 0.112)], [0.008, 0.013, 0.012], cloth, _cm, 5)
			_tail(b, Anim.B.SOFT_F, [Vector3(-0.03, 0.166, 0.094), Vector3(-0.014, 0.135, 0.11), Vector3(-0.012, 0.1, 0.112)], [0.008, 0.012, 0.011], cloth.darkened(0.12), _cm, 5)
			_ball(b, 0.013, -0.03, 0.168, 0.1, cloth, _cm, Vector3.ONE, 5, 3)
			if variant == 0:   # coin purse
				_ball(b, 0.021, 0.062, 0.135, 0.085, MB.C("b8342c"), MB.COTTON, Vector3(1, 1.15, 0.7), 6, 4)
				_ball(b, 0.007, 0.062, 0.16, 0.086, GOLD, MB.GOLD, Vector3.ONE, 5, 3)
		"cina_f":
			# aoqun: short jacket, high-waisted pleated skirt, ribbon and jade
			var sl := _skirt(b, bot, _bm, 0.028, 0.106)
			_belt(b, sl, 0.031, 0.045, bot.lightened(0.45), 0.004, _bm)
			_pleats(b, sl, 0.046, 0.155, 7, bot.darkened(0.2), 0.008)
			for k in 5:   # embroidered blossoms above the hem
				var a := FRONT + (k - 2) * 0.55
				sl.dot(b, sl.uy(0.066, a), a, 0.011, 0.011, JASMINE, 0.005, 5)
				sl.dot(b, sl.uy(0.066, a), a, 0.005, 0.005, GOLD, 0.0065, 4)
			_crosscollar(b, t, cloth, JASMINE, 0.17)
			_belt(b, t, 0.144, 0.172, cloth, 0.012, _cm)
			_belt(b, t, 0.155, 0.161, GOLD, 0.0145)
			for s: float in [-1.0, 1.0]:   # sash ribbons
				_tail(b, Anim.B.SOFT_F, [Vector3(0.012, 0.158, 0.092), Vector3(0.014 + s * 0.012, 0.115, 0.11), Vector3(0.014 + s * 0.016, 0.066, 0.11)], [0.006, 0.0095, 0.009], cloth, _cm, 4)
			b.torus(0.011, 0.0045, 0.014, 0.135, 0.114, Color(0.45, 0.82, 0.62), MB.GLAZE, 8, 4, Vector3(PI * 0.5, 0, 0))
		"imam":
			# white jubah with a pale outer coat and a shawl over the shoulders
			var coat := cloth
			t.shell(b, 0.0, TAU, 0.0, t.uy(0.042), 0.005, 14, 1, Color(0.86, 0.8, 0.66), MB.COTTON)
			t.shell(b, FRONT + 0.5, FRONT + TAU - 0.5, 0.0, t.uy(0.3), 0.013, 14, 4, coat, MB.COTTON)
			for s: float in [-1.0, 1.0]:
				_ribbon(b, t, [Vector2(0.03, FRONT + s * 0.5), Vector2(0.1, FRONT + s * 0.5), Vector2(0.18, FRONT + s * 0.5), Vector2(0.25, FRONT + s * 0.52), Vector2(0.3, FRONT + s * 0.6)], 0.014, GOLD.lerp(JASMINE, 0.25), 0.016)
			_placket(b, t, 0.19, 0.303, Color(0.88, 0.84, 0.74), 0.014, GOLD, 4)
			t.shell(b, 0.0, TAU, t.uy(0.297), t.uy(0.312), 0.007, 12, 1, Color(0.9, 0.86, 0.76), MB.COTTON)
			for s: float in [-1.0, 1.0]:   # ends of the shoulder shawl
				_ribbon(b, t, [Vector2(0.29, FRONT + s * 2.2), Vector2(0.303, FRONT + s * 1.5), Vector2(0.28, FRONT + s * 0.95), Vector2(0.23, FRONT + s * 0.78), Vector2(0.17, FRONT + s * 0.74)], 0.034, JASMINE, 0.021, MB.COTTON, MB.C("2e7a5c"))
		"tokong_sami":
			# temple keeper: dark robe, broad facings, white inner collar, cord belt
			t.shell(b, 0.0, TAU, 0.0, t.uy(0.052), 0.006, 14, 1, cloth, _cm)
			t.shell(b, 0.0, TAU, t.uy(0.052), t.uy(0.058), 0.007, 14, 1, GOLD)
			_ribbon(b, t, [Vector2(0.306, FRONT - 0.9), Vector2(0.28, FRONT - 0.35), Vector2(0.245, FRONT)], 0.014, JASMINE, 0.006)
			_ribbon(b, t, [Vector2(0.306, FRONT + 0.9), Vector2(0.28, FRONT + 0.35), Vector2(0.25, FRONT)], 0.014, JASMINE, 0.007)
			for s: float in [-1.0, 1.0]:
				_ribbon(b, t, [Vector2(0.303, FRONT + s * 1.25), Vector2(0.27, FRONT + s * 0.55), Vector2(0.2, FRONT + s * 0.17), Vector2(0.12, FRONT + s * 0.13), Vector2(0.05, FRONT + s * 0.12)], 0.026, cloth, 0.011, _cm)
			_belt(b, t, 0.166, 0.178, GOLD, 0.016)
			for s: float in [-1.0, 1.0]:
				_tail(b, Anim.B.SOFT_F, [Vector3(0.0, 0.172, 0.103), Vector3(s * 0.012, 0.13, 0.12), Vector3(s * 0.014, 0.088, 0.122)], [0.0055, 0.0055, 0.0095], [GOLD, GOLD, MB.C("c8322a")], MB.COL, 5)
			_beads(b, t, 0.3, 0.075, [MB.C("7a3a22")], 15, 0.008, 0.014)
		"pelombong":
			# tin miner: sleeveless work shirt, clay-stained, tool belt and a towel
			t.shell(b, 0.0, TAU, 0.0, t.uy(0.17), 0.011, 12, 1, top, _tm, 0.004)
			t.shell(b, FRONT + 0.3, FRONT + TAU - 0.3, t.uy(0.14), t.uy(0.3), 0.01, 14, 4, top, _tm)
			for s: float in [-1.0, 1.0]:
				_ribbon(b, t, [Vector2(0.14, FRONT + s * 0.3), Vector2(0.22, FRONT + s * 0.3), Vector2(0.299, FRONT + s * 0.5)], 0.011, top.lightened(0.35), 0.012, _tm)
				for k in 2:   # stitched patch pocket
					t.line(b, t.uy(0.185, FRONT), FRONT + s * 0.85, [Vector2(-0.016, 0.012 - 0.024 * k), Vector2(0, 0.012 - 0.024 * k), Vector2(0.016, 0.012 - 0.024 * k)], 0.004, top.lightened(0.35), 0.0125, 1.0)
			_belt(b, t, 0.148, 0.17, TIMBER.darkened(0.25), 0.017, MB.LEATHER)
			_ball(b, 0.012, 0, 0.159, 0.1, SILVER, MB.GOLD, Vector3(1.2, 1, 0.4), 6, 4)
			_ball(b, 0.027, -0.088, 0.135, 0.03, CANE.darkened(0.1), MB.WEAVE, Vector3(0.8, 1.2, 1), 7, 4)   # ore pouch
			_ball(b, 0.016, -0.088, 0.16, 0.03, SILVER, MB.GOLD, Vector3(1, 0.6, 1), 5, 3)
			b.torus(0.06, 0.0135, 0, 0.298, 0.002, cloth, _cm, 10, 4, Vector3(0.22, 0, 0))
			_limb(b, [Vector3(-0.045, 0.29, 0.048), Vector3(-0.05, 0.25, 0.078), Vector3(-0.047, 0.205, 0.085)], [0.012, 0.018, 0.014], cloth, _cm, 5)
		"kadazan":
			# black jacket piped with gold, woven sash
			t.shell(b, 0.0, TAU, 0.0, t.uy(0.17), 0.013, 12, 1, top, _tm, 0.006)
			_belt(b, t, 0.133, 0.145, GOLD, 0.0205, MB.GOLD)
			t.shell(b, 0.0, TAU, t.uy(0.297), t.uy(0.314), 0.007, 12, 1, GOLD, MB.GOLD)
			for s: float in [-1.0, 1.0]:
				_ribbon(b, t, [Vector2(0.17, FRONT + s * 0.12), Vector2(0.24, FRONT + s * 0.12), Vector2(0.3, FRONT + s * 0.16)], 0.009, GOLD, 0.007, MB.GOLD)
				_ribbon(b, t, [Vector2(0.18, FRONT + s * 0.95), Vector2(0.24, FRONT + s * 0.95), Vector2(0.298, FRONT + s * 1.1)], 0.008, GOLD, 0.006, MB.GOLD)
			for k in 4:
				t.dot(b, t.uy(0.192 + 0.027 * k, FRONT), FRONT, 0.007, 0.007, GOLD, 0.006, 6, MB.GOLD, 0.004)
			_belt(b, t, 0.152, 0.184, cloth, 0.017, MB.SONGKET)
			_tail(b, Anim.B.SOFT_F, [Vector3(0.05, 0.17, 0.088), Vector3(0.058, 0.12, 0.112), Vector3(0.055, 0.066, 0.11)], [0.01, 0.02, 0.017], [cloth, cloth, GOLD], MB.SONGKET, 6)
		"kadazan_f":
			# black velvet sinuangga and long skirt, gold seams, silver-coin himpogot and brass hip rings
			var sl := _skirt(b, bot, _bm)
			_belt(b, sl, 0.033, 0.048, GOLD, 0.004, MB.GOLD)
			for s: float in [-1.0, 0.0, 1.0]:
				_ribbon(b, sl, [Vector2(0.055, FRONT + s * 0.75), Vector2(0.1, FRONT + s * 0.7), Vector2(0.145, FRONT + s * 0.7)], 0.011 if s == 0.0 else 0.008, GOLD, 0.005, MB.GOLD)
			_ribbon(b, t, [Vector2(0.18, FRONT), Vector2(0.23, FRONT), Vector2(0.275, FRONT)], 0.013, GOLD, 0.006, MB.GOLD)
			t.shell(b, 0.0, TAU, func(a: float) -> float: return t.uy(0.292 - 0.022 * _facing(a), a), func(a: float) -> float: return t.uy(0.306 - 0.022 * _facing(a), a), 0.0065, 14, 1, GOLD, MB.GOLD)
			t.shell(b, 0.0, TAU, func(a: float) -> float: return t.uy(0.305 - 0.021 * _facing(a), a), 0.999, 0.003, 14, 1, skin, MB.SKIN)
			for k in 3:   # brass rings round the hips
				b.torus(0.092 + 0.002 * (2 - k), 0.0068, 0, 0.137 + 0.0115 * k, 0, BRASS, MB.GOLD, 11, 3)
			for k in 11:   # himpogot: two rows of linked silver coins
				var a := FRONT + (k - 5) * 0.27
				t.dot(b, t.uy(0.176, a), a, 0.0115, 0.0115, SILVER, 0.011, 6, MB.GOLD, 0.003)
				if k < 10:
					sl.dot(b, sl.uy(0.118 + 0.007 * absf(k - 4.5) * 0.5, a), a + 0.13, 0.0095, 0.0095, SILVER, 0.007, 6, MB.GOLD, 0.003)
			_beads(b, t, 0.303, 0.045, [MB.C("d8342a"), GOLD, MB.C("2f9a80")], 11, 0.0085, 0.009)
			if variant == 2:   # wakid: tall carrying basket on the back
				var v0 := b.solid.v.size()
				b.lathe(PackedVector2Array([Vector2(0.036, 0.0), Vector2(0.05, 0.03), Vector2(0.062, 0.13), Vector2(0.066, 0.16), Vector2(0.056, 0.158)]), 0, 0.13, -0.135, CANE, MB.WEAVE, 10)
				_fine(b, v0, 2.4)
				b.torus(0.064, 0.007, 0, 0.29, -0.135, TIMBER, MB.ROPE, 10, 4)
				_ball(b, 0.056, 0, 0.285, -0.135, Color(0.5, 0.7, 0.3), MB.COL, Vector3(1, 0.5, 1), 7, 4)
				_rigid(b, v0, Anim.B.CHEST)
				for s: float in [-1.0, 1.0]:
					_ribbon(b, t, [Vector2(0.25, FRONT + s * 2.3), Vector2(0.302, FRONT + s * 1.5), Vector2(0.27, FRONT + s * 0.85), Vector2(0.2, FRONT + s * 1.0), Vector2(0.18, FRONT + s * 1.7)], 0.013, CANE.darkened(0.2), 0.009, MB.LEATHER)
		"bobohizan":
			# Kadazan priestess: black gown, crossed red-and-gold sashes, bead strands
			var sl := _skirt(b, bot, _bm)
			_belt(b, sl, 0.032, 0.05, cloth, 0.004, MB.SONGKET)
			_belt(b, sl, 0.052, 0.058, GOLD, 0.005, MB.GOLD)
			_ribbon(b, sl, [Vector2(0.06, FRONT), Vector2(0.1, FRONT), Vector2(0.15, FRONT)], 0.03, cloth, 0.006, MB.SONGKET, GOLD)
			for s: float in [-1.0, 1.0]:
				_ribbon(b, t, [Vector2(0.18, FRONT + s * 2.6), Vector2(0.28, FRONT + s * 2.0), Vector2(0.303, FRONT + s * 1.45), Vector2(0.27, FRONT + s * 0.75), Vector2(0.225, FRONT), Vector2(0.18, FRONT - s * 0.8)], 0.028, cloth, 0.01 + 0.003 * s, MB.SONGKET, GOLD)
			_belt(b, t, 0.148, 0.18, cloth, 0.015, MB.SONGKET)
			b.torus(0.1, 0.0065, 0, 0.144, 0, SILVER, MB.GOLD, 12, 3)
			for k in 9:
				var a := FRONT + (k - 4) * 0.3
				sl.dot(b, sl.uy(0.125, a), a, 0.01, 0.01, SILVER, 0.009, 6, MB.GOLD, 0.003)
			_beads(b, t, 0.306, 0.03, [JASMINE, MB.C("d8342a")], 13, 0.0075, 0.012)
			_beads(b, t, 0.302, 0.085, [MB.C("f0b428"), MB.C("2f9a80"), MB.C("d8342a")], 13, 0.0095, 0.015)
		"iban":
			# woven sirat with a long front panel, bead necklace, sheathed ilang; one carries the terabai on his back
			_belt(b, t, 0.133, 0.172, bot, 0.012, MB.SONGKET)
			_belt(b, t, 0.166, 0.174, cloth, 0.0135, _cm)
			for q in 2:   # front and back panels with banded ends
				var z := 1.0 if q == 0 else -1.0
				var lo := 0.042 if q == 0 else 0.075
				_tail(b, Anim.B.SOFT_F, [Vector3(0, 0.158, z * 0.088), Vector3(0, 0.115, z * 0.108), Vector3(0, lo + 0.022, z * 0.106), Vector3(0, lo + 0.021, z * 0.106), Vector3(0, lo, z * 0.104)], [0.022, 0.029, 0.031, 0.031, 0.03], [bot, bot, bot, cloth, cloth], MB.SONGKET, 4)
				for k in (3 if q == 0 else 0):
					b.box(0.012, 0.018, 0.012, (k - 1) * 0.018, lo - 0.014, z * 0.105, [GOLD, JASMINE, GOLD][k], MB.COL)
			_beads(b, t, 0.306, 0.028, [MB.C("d8342a"), GOLD, JASMINE], 11, 0.0085)
			_beads(b, t, 0.302, 0.066, [JASMINE, MB.C("26364e"), MB.C("d8342a")], 12, 0.0095)
			_ball(b, 0.011, 0, 0.226, 0.08, JASMINE, MB.COL, Vector3(0.7, 1.5, 0.6), 5, 3)
			if variant != 1:
				_turn(b, Vector3(-0.098, 0.15, 0.015), Vector3(0.75, 0, 0.12))
				_limb(b, [Vector3(0, -0.13, 0), Vector3(0, -0.06, 0), Vector3(0, 0.02, 0)], [0.008, 0.012, 0.012], TIMBER.lightened(0.05), MB.WOOD, 5)
				for k in 2:
					b.torus(0.013, 0.0045, 0, -0.085 + 0.06 * k, 0, CANE, MB.ROPE, 6, 3)
				_limb(b, [Vector3(0, 0.024, 0), Vector3(0, 0.055, 0), Vector3(0, 0.07, 0.016)], [0.009, 0.0095, 0.014], JASMINE.darkened(0.08), MB.COL, 5)
				b.reset()
			if variant == 2:   # painted shield slung behind the shoulders
				var i0 := b.solid.v.size()
				_turn(b, Vector3(0, 0.2, -0.125), Vector3(0.12, 0, 0.16))
				var out := PackedVector2Array([Vector2(-0.03, -0.17), Vector2(0.03, -0.17), Vector2(0.07, -0.1), Vector2(0.07, 0.1), Vector2(0.03, 0.17), Vector2(-0.03, 0.17), Vector2(-0.07, 0.1), Vector2(-0.07, -0.1)])
				b.extrude(out, 0.014, 0, 0, 0, MB.C("8a2a1c"), MB.COL)
				_ball(b, 0.024, 0, 0, -0.01, MB.C("e8b040"), MB.COL, Vector3(1, 1, 0.5), 7, 4)
				for sy: float in [-1.0, 1.0]:   # curling fern-tendril painting
					for sx: float in [-1.0, 1.0]:
						b.tube(PackedVector3Array([Vector3(0, sy * 0.035, -0.009), Vector3(sx * 0.036, sy * 0.055, -0.009), Vector3(sx * 0.044, sy * 0.095, -0.009), Vector3(sx * 0.02, sy * 0.112, -0.009), Vector3(sx * 0.014, sy * 0.088, -0.009)]), 0.0055, MB.C("f0c860") if sx > 0.0 else JASMINE, MB.COL, 3, -1.0, 0.0, false)
				b.reset()
				_rigid(b, i0, Anim.B.CHEST)
		"iban_f":
			# ngepan: ikat kain kebat, silver belts, beaded marik empang over the shoulders
			var sl := _skirt(b, bot, MB.CLOTH, 0.045, 0.092)
			for k in 2:
				_belt(b, sl, 0.05 + 0.042 * k, 0.059 + 0.042 * k, [GOLD.lerp(bot, 0.2), JASMINE.lerp(bot, 0.25)][k], 0.004)
			for k in 6:   # diamond ikat motifs
				var a := FRONT + (k - 2.5) * 0.45
				sl.dot(b, sl.uy(0.068 + 0.028 * (k % 2), a), a, 0.012, 0.009, MB.C("e8c890"), 0.005, 4)
			for k in 3:   # rawai: silver hoops at the waist
				b.torus(0.099 - 0.002 * k, 0.0072, 0, 0.143 + 0.0135 * k, 0, SILVER, MB.GOLD, 11, 3)
			for k in 9:
				var a := FRONT + (k - 4) * 0.33
				sl.dot(b, sl.uy(0.124, a), a, 0.0095, 0.0095, SILVER, 0.012, 6, MB.GOLD, 0.003)
			var cols := [MB.C("d8342a"), MB.C("f2b830"), MB.C("26364e"), JASMINE, MB.C("d8342a")]
			for k in 4:   # rings of beads, zigzag at the rim
				var y0 := 0.244 + 0.0145 * k
				var zig := 0.012 if k == 0 else 0.0
				t.shell(b, 0.0, TAU, func(a: float) -> float: return t.uy(y0 - 0.006 - zig * absf(sin(a * 3.75)), a), t.uy(y0 + 0.014), 0.024 - 0.0045 * k, 15 if k == 0 else 11, 1, cols[k], MB.COL, 0.003)
		"lemambang":
			# Iban bard: ikat waistcloth, sleeveless jacket, pua kumbu blanket over one shoulder
			var sl := _skirt(b, bot, MB.CLOTH, 0.04, 0.094)
			_belt(b, sl, 0.045, 0.056, GOLD.lerp(bot, 0.2), 0.004)
			_belt(b, sl, 0.075, 0.081, JASMINE.lerp(bot, 0.25), 0.004)
			_belt(b, t, 0.145, 0.178, cloth, 0.014, MB.SONGKET)
			t.shell(b, FRONT + 0.36, FRONT + TAU - 0.36, t.uy(0.15), t.uy(0.299), 0.01, 14, 3, top, _tm)
			_beads(b, t, 0.304, 0.05, [MB.C("d8342a"), GOLD, JASMINE], 12, 0.009, 0.008)
			var pua := MB.C("7e2a1c")
			_ribbon(b, t, [Vector2(0.15, PI * 0.5 + 0.35), Vector2(0.22, PI * 0.5 + 0.1), Vector2(0.285, 0.75), Vector2(0.304, 0.0), Vector2(0.27, FRONT + 0.72), Vector2(0.21, FRONT + 0.5), Vector2(0.15, FRONT + 0.42)], 0.078, pua, 0.02, MB.CLOTH, MB.C("e8c890"), 0.14)
			_limb(b, [Vector3(0.04, 0.155, 0.098), Vector3(0.044, 0.11, 0.115), Vector3(0.044, 0.07, 0.112)], [0.034, 0.036, 0.033], [pua, pua, MB.C("e8c890")], MB.CLOTH, 5)
			for k in 3:   # ikat motifs on the blanket
				t.dot(b, t.uy(0.185 + 0.035 * k, FRONT + 0.5), FRONT + 0.46 + 0.1 * k, 0.012, 0.0085, MB.C("e8c890"), 0.0235, 4)

# ---- hats and hair ----

## Hornbill tail feather: white with a black band (or any two colours).
static func _feather(h: MB, p: Vector3, rot: Vector3, ln: float, col := Color(0.97, 0.95, 0.9), bandc := INK) -> void:
	_turn(h, p, rot)
	Loft.new([[0.0, 0.0, 0.004, 0.004], [ln * 0.3, 0.0, 0.017, 0.005], [ln * 0.72, -0.006, 0.02, 0.005], [ln, -0.016, 0.003, 0.002]]).skin(h, 4, 5, col, MB.FEATHER)
	h.box(0.0415, ln * 0.14, 0.0135, 0, ln * 0.5, -0.004, bandc)
	h.reset()

## Wound headcloth of two or three rolls; knot at the side.
static func _wrap(h: MB, hl: Loft, col: Color, rolls := 2, mat := MB.COTTON) -> void:
	hl.shell(h, 0.0, TAU, hl.uy(0.182), 1.0, 0.028, 12, 3, col.darkened(0.08), mat)
	for k in rolls:
		h.torus(0.146 - k * 0.02, 0.03, 0, 0.19 + k * 0.031, -0.006, col.darkened(0.06 * (k % 2)), mat, 12, 5, Vector3(0.1 - k * 0.2, 0, 0.14 * (1.0 if k % 2 == 0 else -1.0)))

static func _folk_hat(h: MB, hl: Loft, cs: Dictionary, kind: String, variant: int, top: Color, cloth: Color, skin: Color) -> void:
	var grey := Color(0.6, 0.57, 0.54)
	match kind:
		"india":
			_ears(h, skin)
			if variant == 1:   # combed hair with a side parting
				_hair(h, hl, 0.178, 0.045, _hc, 0.014)
				_strands(h, hl, 0.212, 0.0175)
				hl.line(h, hl.uy(0.207, FRONT), FRONT, [Vector2(-0.068, -0.017), Vector2(-0.024, 0.002), Vector2(0.01, 0.009), Vector2(0.078, -0.002)], 0.024, _hc.lightened(0.055), 0.019, 0.12, MB.HAIR)
			else:
				_hair(h, hl, 0.178, 0.045, _hc, 0.012, true)
				_wrap(h, hl, cloth if variant == 2 else Color(0.98, 0.95, 0.88), 3 if variant == 2 else 2)
				_ball(h, 0.024, 0.1, 0.2, -0.118, cloth if variant == 2 else Color(0.98, 0.95, 0.88), MB.COTTON, Vector3.ONE, 6, 4)
				_tail(h, Anim.B.SOFT_H, [Vector3(0.1, 0.2, -0.12), Vector3(0.128, 0.15, -0.14), Vector3(0.12, 0.09, -0.145)], [0.01, 0.022, 0.012], cloth, _cm, 5)
				if variant == 0:   # coloured edge on the white cloth
					h.torus(0.146, 0.0075, 0, 0.207, -0.006, cloth, _cm, 14, 3, Vector3(0.1, 0, 0.14))
		"india_f":   # centre parting, low bun wrapped in jasmine, jhumka earrings
			_ears(h, skin, true)
			_hair(h, hl, 0.182, 0.04, _hc, 0.015, false, true)
			_strands(h, hl, 0.205, 0.0185)
			var i0 := h.solid.v.size()
			_ball(h, 0.066, 0, 0.125, -0.165, _hc, MB.HAIR, Vector3(1.1, 1, 0.85), 9, 5)
			for k in 10:   # string of jasmine buds, seen from the sides
				var f := TAU * k / 10.0
				_ball(h, 0.0165, cos(f) * 0.074, 0.125 + sin(f) * 0.068, -0.15, JASMINE if k % 3 else Color(1.0, 0.6, 0.16), MB.COL, Vector3.ONE, 5, 3)
			_loose(h, i0, KNOT)
			for k in 4:
				_ball(h, 0.0175, 0.105 - 0.006 * k, 0.205 - 0.03 * k, -0.085 - 0.014 * k, JASMINE, MB.COL, Vector3.ONE, 5, 3)
			hl.line(h, hl.uy(0.21, FRONT), FRONT, [Vector2(0, -0.024), Vector2(0, 0.0), Vector2(0, 0.03)], 0.006, GOLD, 0.019, 0.8, MB.GOLD)   # parting jewel
			i0 = h.solid.v.size()
			for s: float in [-1.0, 1.0]:   # the bells of her earrings, under the drops
				h.cyl(0.004, 0.012, 0.018, s * 0.16, 0.028, 0.0, GOLD, MB.GOLD, 6)
			_loose(h, i0, 1.0)
		"sami":   # hair drawn to a knot at the back, ash on the brow
			_ears(h, skin, true)
			_hair(h, hl, 0.192, 0.045, _hc, 0.012)
			_strands(h, hl, 0.216, 0.0155)
			_ball(h, 0.045, 0.02, 0.235, -0.125, _hc, MB.HAIR, Vector3(1, 1, 0.9), 8, 5)
			h.torus(0.03, 0.009, 0.014, 0.22, -0.105, C_SAFFRON, MB.COTTON, 8, 3, Vector3(-0.9, 0, 0))
		"cina":
			_ears(h, skin)
			match variant:
				0:   # topknot under a cloth wrap
					_hair(h, hl, 0.182, 0.045, _hc, 0.014)
					_strands(h, hl, 0.212, 0.0175)
					_ball(h, 0.046, 0, 0.292, -0.02, cloth, _cm, Vector3(1, 0.95, 1), 8, 5)
					h.torus(0.03, 0.0105, 0, 0.264, -0.018, cloth.darkened(0.15), _cm, 8, 4)
					for s: float in [-1.0, 1.0]:
						_tail(h, Anim.B.SOFT_H, [Vector3(0, 0.27, -0.05), Vector3(s * 0.02, 0.24, -0.1), Vector3(s * 0.026, 0.19, -0.13)], [0.006, 0.014, 0.009], cloth, _cm, 4)
				1:   # soft square merchant's cap
					_hair(h, hl, 0.178, 0.045, _hc, 0.012, true)
					var bk := Color(0.17, 0.17, 0.23)
					h.lathe(PackedVector2Array([Vector2(0.157, 0.172), Vector2(0.158, 0.205), Vector2(0.142, 0.25), Vector2(0.128, 0.29), Vector2(0.06, 0.303), Vector2(0.003, 0.303)]), 0, 0, -0.006, bk, MB.SILK, 12)
					h.lathe(PackedVector2Array([Vector2(0.162, 0.17), Vector2(0.163, 0.196), Vector2(0.158, 0.198)]), 0, 0, -0.006, cloth, _cm, 14)
					_ball(h, 0.014, 0, 0.186, 0.157, Color(0.45, 0.82, 0.62), MB.GLAZE, Vector3(1.2, 1, 0.6), 6, 4)
				_:   # labourer's head cloth, topknot showing
					_hair(h, hl, 0.182, 0.045, _hc, 0.014)
					_ball(h, 0.044, 0, 0.29, -0.025, _hc, MB.HAIR, Vector3(1, 0.95, 1), 7, 4)
					h.torus(0.026, 0.009, 0, 0.264, -0.022, cloth, _cm, 7, 3)
					hl.shell(h, 0.0, TAU, hl.uy(0.168), hl.uy(0.208), 0.0225, 24, 1, cloth, _cm)
					_ball(h, 0.022, 0.03, 0.184, -0.165, cloth, _cm, Vector3.ONE, 6, 4)
					_tail(h, Anim.B.SOFT_H, [Vector3(0.03, 0.184, -0.17), Vector3(0.05, 0.14, -0.185), Vector3(0.05, 0.09, -0.18)], [0.009, 0.018, 0.008], cloth, _cm, 5)
		"cina_f":   # looped buns, hairpin with a jade drop, blossoms
			_ears(h, skin)
			_hair(h, hl, 0.184, 0.04, _hc, 0.015, false, true)
			_strands(h, hl, 0.208, 0.0185)
			_ball(h, 0.058, 0, 0.285, -0.045, _hc, MB.HAIR, Vector3(1.15, 0.85, 1), 9, 5)
			for s: float in [-1.0, 1.0]:
				h.torus(0.036, 0.0165, s * 0.062, 0.298, -0.045, _hc, MB.HAIR, 10, 5, Vector3(PI * 0.5, 0, s * 0.35))
			h.torus(0.05, 0.0085, 0, 0.256, -0.042, cloth, _cm, 10, 3, Vector3(-0.15, 0, 0))
			h.tube(PackedVector3Array([Vector3(-0.09, 0.262, -0.01), Vector3(0.1, 0.285, -0.01)]), 0.0045, GOLD, MB.GOLD, 4)
			_ball(h, 0.014, 0.105, 0.286, -0.01, Color(0.45, 0.82, 0.62), MB.GLAZE, Vector3.ONE, 6, 4)
			h.tube(PackedVector3Array([Vector3(0.105, 0.28, -0.008), Vector3(0.108, 0.24, 0.0)]), 0.0028, GOLD, MB.GOLD, 3)
			_ball(h, 0.0085, 0.108, 0.235, 0.0, MB.C("d8342a"), MB.COL, Vector3.ONE, 5, 3)
			for k in 5:   # peony at the temple
				var f := TAU * k / 5.0
				_ball(h, 0.0165, -0.128 + cos(f) * 0.004, 0.198 + sin(f) * 0.018, 0.062 + cos(f) * 0.0165, top.lerp(Color(1, 0.5, 0.6), 0.6), _tm, Vector3(0.6, 1, 1), 5, 3)
			_ball(h, 0.0105, -0.14, 0.198, 0.064, GOLD, MB.GOLD, Vector3.ONE, 5, 3)
			for s: float in [-1.0, 1.0]:
				_ball(h, 0.0095, s * 0.158, 0.062, 0.0, Color(0.45, 0.82, 0.62), MB.GLAZE, Vector3(1, 1.4, 1), 5, 3)
		"imam":   # white serban wound over a cap, its tail over the shoulder
			_ears(h, skin)
			_hair(h, hl, 0.172, 0.05, grey, 0.01, true)
			var tc := Color(0.99, 0.97, 0.92)
			hl.shell(h, 0.0, TAU, hl.uy(0.178), 1.0, 0.024, 12, 3, tc.darkened(0.08), MB.COTTON)
			for k in 3:
				h.torus(0.133 - k * 0.026, 0.035 - k * 0.002, 0, 0.196 + k * 0.032, -0.008, tc.darkened(0.05 * (k % 2)), MB.COTTON, 13 - k, 4, Vector3(0.1 - k * 0.12, 0, 0.16 * (1.0 if k % 2 == 0 else -1.0)))
			_ball(h, 0.062, 0, 0.285, -0.012, MB.C("2e7a5c"), MB.COTTON, Vector3(1, 0.7, 1), 9, 5)
			_tail(h, Anim.B.SOFT_H, [Vector3(0.06, 0.19, -0.14), Vector3(0.085, 0.12, -0.165), Vector3(0.085, 0.03, -0.155)], [0.014, 0.026, 0.022], tc.darkened(0.05), MB.COTTON, 5)
		"tokong_sami":   # small black cap, topknot held by a jade pin
			_ears(h, skin)
			_hair(h, hl, 0.178, 0.045, _hc, 0.012, true)
			var bk := Color(0.15, 0.15, 0.2)
			h.lathe(PackedVector2Array([Vector2(0.157, 0.176), Vector2(0.16, 0.2), Vector2(0.148, 0.232), Vector2(0.09, 0.258), Vector2(0.045, 0.262)]), 0, 0, -0.006, bk, MB.SILK, 14)
			h.lathe(PackedVector2Array([Vector2(0.1625, 0.176), Vector2(0.1635, 0.19), Vector2(0.16, 0.192)]), 0, 0, -0.006, GOLD, MB.GOLD, 14)
			_ball(h, 0.044, 0, 0.285, -0.008, _hc, MB.HAIR, Vector3(1, 0.9, 1), 8, 5)
			h.torus(0.042, 0.009, 0, 0.267, -0.008, bk.lightened(0.1), MB.SILK, 8, 3)
			h.tube(PackedVector3Array([Vector3(-0.085, 0.282, -0.008), Vector3(0.085, 0.29, -0.008)]), 0.0055, Color(0.45, 0.82, 0.62), MB.GLAZE, 4)
			_ball(h, 0.015, 0, 0.21, 0.153, Color(0.45, 0.82, 0.62), MB.GLAZE, Vector3(1.2, 1, 0.5), 6, 4)
		"pelombong":
			_headgear(h, hl, {"hat": "terendak" if variant == 0 else "semutar"}, "", top, cloth, skin)
		"kadazan":   # siga: woven headcloth folded into a stiff peak
			_ears(h, skin)
			_hair(h, hl, 0.176, 0.045, _hc, 0.012, true)
			var brim := func(a: float) -> float: return hl.uy(0.168 + 0.012 * _facing(a), a)
			hl.shell(h, 0.0, TAU, brim, 1.0, 0.018, 14, 3, cloth.darkened(0.2), _cm)
			hl.shell(h, 0.0, TAU, brim, func(a: float) -> float: return float(brim.call(a)) + 0.07, 0.028, 14, 1, cloth, MB.SONGKET, 0.002)
			hl.shell(h, 0.0, TAU, brim, func(a: float) -> float: return float(brim.call(a)) + 0.016, 0.033, 14, 1, INK.lightened(0.05), MB.COTTON)
			hl.shell(h, 0.0, TAU, func(a: float) -> float: return float(brim.call(a)) + 0.02, func(a: float) -> float: return float(brim.call(a)) + 0.03, 0.032, 14, 1, GOLD, MB.GOLD)
			_fold(h, Vector3(-0.07, 0.205, 0.05), Vector3(-0.2, -0.45, 0.34), 0.09, 0.2, -0.025, cloth, MB.SONGKET, GOLD)
			_fold(h, Vector3(0.03, 0.21, 0.055), Vector3(-0.28, 0.2, -0.1), 0.09, 0.13, -0.025, cloth.darkened(0.15), MB.SONGKET, GOLD)
			_tail(h, Anim.B.SOFT_H, [Vector3(0.05, 0.19, -0.14), Vector3(0.075, 0.145, -0.17), Vector3(0.08, 0.09, -0.165)], [0.012, 0.024, 0.01], [cloth, cloth, GOLD], _cm, 5)
		"kadazan_f":   # high bun with gold pins and flowers
			_ears(h, skin, true)
			_hair(h, hl, 0.182, 0.04, _hc, 0.015, false, true)
			_strands(h, hl, 0.206, 0.0185)
			var i0 := h.solid.v.size()
			_ball(h, 0.07, 0, 0.278, -0.055, _hc, MB.HAIR, Vector3(1.1, 0.85, 1), 9, 5)
			h.torus(0.054, 0.011, 0, 0.245, -0.052, cloth, MB.SONGKET, 10, 3, Vector3(-0.15, 0, 0))
			for k in 3:
				var f := (k - 1) * 0.6
				var tip := Vector3(sin(f) * 0.12, 0.275 + cos(f) * 0.1, -0.05)
				h.tube(PackedVector3Array([Vector3(0, 0.285, -0.055), tip]), 0.0045, GOLD, MB.GOLD, 3, -1.0, 0.1, false)
				_ball(h, 0.014, tip.x, tip.y, tip.z, GOLD if k != 1 else MB.C("d8342a"), MB.GOLD if k != 1 else MB.COL, Vector3.ONE, 5, 3)
			_loose(h, i0, KNOT)
			for q in 1:   # bloom at the side
				for k in 5:
					var f := TAU * k / 5.0
					_ball(h, 0.0175, 0.128 - 0.012 * q, 0.188 + 0.034 * q + sin(f) * 0.0165, 0.062 - 0.034 * q + cos(f) * 0.0155, [MB.C("f05a50"), MB.C("f8c840")][q], MB.COL, Vector3(0.6, 1, 1), 5, 3)
				_ball(h, 0.0095, 0.139 - 0.012 * q, 0.188 + 0.034 * q, 0.064 - 0.034 * q, JASMINE, MB.COL, Vector3.ONE, 5, 3)
		"bobohizan":   # tall beaded headdress crowned with feathers
			_ears(h, skin, true)
			_hair(h, hl, 0.182, 0.03, grey.darkened(0.3), 0.014)
			h.lathe(PackedVector2Array([Vector2(0.158, 0.176), Vector2(0.162, 0.215), Vector2(0.166, 0.275), Vector2(0.09, 0.288), Vector2(0.003, 0.29)]), 0, 0, -0.006, cloth, MB.SONGKET, 12)
			for k in 2:
				h.lathe(PackedVector2Array([Vector2(0.163 + 0.004 * k, 0.176 + 0.078 * k), Vector2(0.167 + 0.004 * k, 0.186 + 0.078 * k), Vector2(0.163 + 0.004 * k, 0.196 + 0.078 * k)]), 0, 0, -0.006, GOLD, MB.GOLD, 12)
			for k in 5:   # row of beads
				var a := FRONT + (k - 2) * 0.42
				_ball(h, 0.0105, cos(a) * 0.166, 0.226, -0.006 - sin(a) * 0.166, [JASMINE, MB.C("2f9a80")][k % 2], MB.COL, Vector3.ONE, 5, 3)
			for k in 6:   # fan of feathers
				var f := (k - 2.5) * 0.35
				_feather(h, Vector3(sin(f) * 0.09, 0.262, -0.03), Vector3(-0.1, 0, -f * 0.75), 0.2 - 0.012 * absf(k - 2.5), [Color(0.97, 0.95, 0.9), MB.C("d8342a")][k % 2], [INK, GOLD][k % 2])
			for s: float in [-1.0, 1.0]:   # strands falling at the temples
				for k in 3:
					_ball(h, 0.011, s * 0.163, 0.165 - 0.024 * k, 0.045, [MB.C("d8342a"), GOLD, JASMINE, MB.C("2f9a80")][k], MB.COL, Vector3.ONE, 5, 3)
		"iban":
			_ears(h, skin, true)
			_hair(h, hl, 0.176, 0.02, _hc, 0.014)
			if variant == 1:   # woven headcloth, one feather
				_strands(h, hl, 0.23, 0.0175)
				hl.shell(h, 0.0, TAU, hl.uy(0.172), hl.uy(0.214), 0.02, 16, 1, cloth, MB.SONGKET)
				hl.shell(h, 0.0, TAU, hl.uy(0.188), hl.uy(0.196), 0.0225, 16, 1, GOLD)
				_ball(h, 0.022, -0.11, 0.196, -0.11, cloth, _cm, Vector3.ONE, 6, 4)
				_feather(h, Vector3(-0.09, 0.2, -0.09), Vector3(-0.3, 0.5, 0.28), 0.2)
			else:   # rattan cap (ketapu) with two feathers
				var v0 := h.solid.v.size()
				h.lathe(PackedVector2Array([Vector2(0.16, 0.176), Vector2(0.162, 0.215), Vector2(0.15, 0.25), Vector2(0.11, 0.276), Vector2(0.003, 0.286)]), 0, 0, -0.006, CANE.lightened(0.1), MB.WEAVE, 14)
				_fine(h, v0, 2.0)
				h.lathe(PackedVector2Array([Vector2(0.163, 0.174), Vector2(0.167, 0.184), Vector2(0.163, 0.196)]), 0, 0, -0.006, cloth, _cm, 14)
				h.torus(0.156, 0.006, 0, 0.24, -0.006, INK.lightened(0.1), MB.ROPE, 11, 3)
				for s: float in [-1.0, 1.0]:
					_feather(h, Vector3(s * 0.035, 0.262, -0.06), Vector3(-0.22, 0, -s * 0.3), 0.215)
				_ball(h, 0.019, 0, 0.215, 0.158, SILVER, MB.GOLD, Vector3(1, 1, 0.4), 7, 4)
		"iban_f":   # sugu tinggi: tall silver comb crown with trembling flowers
			_ears(h, skin)
			_hair(h, hl, 0.182, 0.04, _hc, 0.015, false, true)
			_ball(h, 0.062, 0, 0.13, -0.16, _hc, MB.HAIR, Vector3(1.1, 1, 0.8), 8, 5)
			hl.shell(h, 0.0, TAU, hl.uy(0.186), hl.uy(0.214), 0.0225, 24, 1, cloth, MB.SONGKET)
			_turn(h, Vector3(0, 0.235, 0.012), Vector3(-0.12, 0, 0))
			var fan := PackedVector2Array([Vector2(-0.088, 0), Vector2(0.088, 0), Vector2(0.128, 0.09), Vector2(0.092, 0.142), Vector2(0.034, 0.166), Vector2(-0.034, 0.166), Vector2(-0.092, 0.142), Vector2(-0.128, 0.09)])
			h.extrude(fan, 0.009, 0, 0, 0, SILVER.lightened(0.5), MB.COL, Vector3.ZERO, 0.1)
			for q in 2:   # chased arches on the comb
				var arc := PackedVector3Array()
				for k in 7:
					var f := (k - 3) * 0.36
					arc.append(Vector3(sin(f) * (0.062 + 0.04 * q), -0.01 + cos(f) * (0.09 + 0.045 * q), 0.0065))
				h.tube(arc, 0.006, [MB.C("d8342a"), GOLD][q], MB.COL if q == 0 else MB.GOLD, 3, -1.0, 0.0, false)
			_ball(h, 0.017, 0, 0.034, 0.008, MB.C("d8342a"), MB.GLAZE, Vector3(1, 1, 0.5), 7, 4)
			for k in 5:   # silver sprays above the rim
				var f := (k - 2) * 0.42
				var p := Vector3(sin(f) * 0.115, 0.045 + cos(f) * 0.118, 0)
				var e := p + Vector3(sin(f), cos(f), 0) * 0.055
				h.tube(PackedVector3Array([p, e]), 0.004, SILVER, MB.GOLD, 3, 0.0025, 0.1, false)
				_ball(h, 0.0135, e.x, e.y, 0, [SILVER, MB.C("f2b830")][k % 2], MB.GOLD, Vector3(1, 1, 0.6), 5, 3)
			h.reset()
			for s: float in [-1.0, 1.0]:
				h.torus(0.018, 0.005, s * 0.16, 0.052, 0.0, SILVER, MB.GOLD, 6, 3, Vector3(0, 0, PI * 0.5))
		"lemambang":   # bard's headdress: woven band and an arc of feathers
			_ears(h, skin, true)
			_hair(h, hl, 0.178, 0.0, Color(0.36, 0.33, 0.32), 0.014)
			hl.shell(h, 0.0, TAU, hl.uy(0.172), hl.uy(0.216), 0.02, 16, 1, cloth, MB.SONGKET)
			hl.shell(h, 0.0, TAU, hl.uy(0.172), hl.uy(0.18), 0.0235, 16, 1, GOLD, MB.GOLD)
			for k in 5:
				var f := (k - 2) * 0.42
				_feather(h, Vector3(sin(f) * 0.12, 0.2 + 0.03 * cos(f), -0.075), Vector3(-0.22, 0, -f * 0.8), 0.215 - 0.015 * absf(k - 2))
			_ball(h, 0.02, 0, 0.196, 0.16, SILVER, MB.GOLD, Vector3(1, 1, 0.4), 7, 4)

const C_SAFFRON := Color(0.96, 0.55, 0.12)

## Whiskers and marks of dignity: moustache, beards, pottu, ash lines.
static func _folk_face(h: MB, hl: Loft, cs: Dictionary, kind: String, variant: int) -> void:
	var hair := _hc
	if cs.get("grey", false):
		hair = Color(0.66, 0.63, 0.6)
	var um := hl.uy(0.058, FRONT)
	if _per(cs, "moustache", variant, false):
		for s: float in [-1.0, 1.0]:
			hl.line(h, um, FRONT, [Vector2(s * 0.002, 0.0145), Vector2(s * 0.018, 0.0135), Vector2(s * 0.036, 0.006)], 0.0125, hair, 0.006, 0.35, MB.HAIR)
	match kind:
		"imam":   # short trimmed beard
			var lo := func(a: float) -> float: return hl.uy(lerpf(0.052, 0.026, smoothstep(0.75, 1.0, _facing(a))), a)
			var hi := func(a: float) -> float: return hl.uy(lerpf(0.108, 0.046, smoothstep(0.66, 0.9, _facing(a))), a)
			hl.shell(h, FRONT - 1.3, FRONT + 1.3, lo, hi, 0.01, 10, 3, hair, MB.HAIR)
			_limb(h, [Vector3(0, 0.044, 0.108), Vector3(0, 0.026, 0.112), Vector3(0, 0.004, 0.106)], [0.024, 0.027, 0.004], hair, MB.HAIR, 6)
		"tokong_sami", "lemambang":   # thin beard
			_limb(h, [Vector3(0, 0.042, 0.112), Vector3(0, 0.022, 0.117), Vector3(0, -0.02, 0.114)], [0.012, 0.015, 0.002], hair, MB.HAIR, 5)
		"india_f":
			hl.dot(h, hl.uy(0.146, FRONT), FRONT, 0.0078, 0.0078, MB.C("d01c2c"), 0.0045, 7)
		"sami":   # three ash lines and a dot of kumkum
			for k in 3:
				hl.line(h, hl.uy(0.164 + 0.009 * k, FRONT), FRONT, [Vector2(-0.032, 0), Vector2(0, 0), Vector2(0.032, 0)], 0.0052, JASMINE, 0.0045, 0.85)
			hl.dot(h, hl.uy(0.151, FRONT), FRONT, 0.007, 0.007, MB.C("d01c2c"), 0.005, 7)

static func _folk_arm(a: MB, s: float, cs: Dictionary, kind: String, variant: int, top: Color, skin: Color) -> void:
	var hand := Vector3(s * HAND.x, HAND.y, HAND.z)
	match _per(cs, "sleeve", variant, "long"):
		"bare":
			_arm(a, s, {"cut": "vest"}, kind, top, skin)
		"short":
			_arm(a, s, {"cut": "baju"}, "petani", top, skin)
		"wide":
			_arm(a, s, {"cut": "robe"}, "ming", top, skin)
		_:
			_arm(a, s, {"cut": "baju", "gold": cs.get("piped", false)}, "", top, skin)
	var bangle: Color = _per(cs, "bangle", variant, NOEDGE)
	if bangle.r >= 0.0:   # bracelets up the wrist
		for k in 2:
			var p := Vector3(s * 0.026, -0.108, 0.018).lerp(Vector3(s * 0.022, -0.068, 0.002), 0.34 * k)
			a.torus(0.0245, 0.0055, p.x, p.y, p.z, bangle if k != 1 else bangle.lerp(MB.C("d8342a"), 0.6 if kind == "india_f" else 0.0), MB.GOLD, 6, 3, Vector3(0.4, 0, 0))
	if kind == "iban" or kind == "lemambang":   # shell and rattan armlets
		a.torus(0.0325, 0.007, s * 0.0125, -0.022, 0, JASMINE, MB.COL, 7, 3, Vector3(0, 0, s * 0.28))
	elif kind == "sami":
		a.torus(0.0245, 0.006, hand.x, hand.y + 0.026, hand.z - 0.014, MB.C("6e3420"), MB.COL, 7, 3, Vector3(0.6, 0, 0))

static func _folk_leg(l: MB, cs: Dictionary, kind: String, bot: Color, skin: Color) -> void:
	match kind:
		"iban":   # bare legs, black rattan rings under the knee
			_limb(l, [Vector3(0, 0.015, 0), Vector3(0, -0.02, 0), Vector3(0, -0.05, 0), Vector3(0, -0.066, 0), Vector3(0, -0.09, -0.003), Vector3(0, -0.122, 0)], [0.034, 0.038, 0.032, 0.029, 0.029, 0.021], skin, MB.SKIN, 7)
			for k in 2:
				l.torus(0.03, 0.0052, 0, -0.064 - 0.012 * k, -0.001, INK.lightened(0.06), MB.ROPE, 7, 3)
			_ball(l, 0.032, 0, -0.1185, 0.017, skin, MB.SKIN, Vector3(0.86, 0.5, 1.3), 7, 4, 0.0, 0, 0.2)
		"kadazan":
			_leg(l, cs, "pendekar", bot, skin)
		"cina", "cina_f", "tokong_sami":   # cloth shoes
			_leg(l, cs, "baba", bot, skin)
		"india", "imam":   # sandals
			_leg(l, {"cut": "sarong"}, "", bot, skin)
		_:
			_leg(l, cs if cs["cut"] == "vest" else {"cut": "sarong"}, "petani", bot, skin)
	if kind in ["india_f", "iban_f"]:   # anklets
		l.torus(0.026, 0.0045, 0, -0.1, 0, GOLD if kind == "india_f" else SILVER, MB.GOLD, 8, 3)

## Things the communities carry, gripped like every other held item.
static func _folk_item(b: MB, id: String) -> void:
	match id:
		"pick":   # miner's pickaxe
			_limb(b, [Vector3(0, -0.15, 0), Vector3(0, 0.1, 0.003), Vector3(0, 0.31, 0)], [0.0105, 0.01, 0.012], TIMBER.lightened(0.1), MB.WOOD, 5)
			_limb(b, [Vector3(0, 0.245, -0.12), Vector3(0, 0.285, -0.055), Vector3(0, 0.298, 0), Vector3(0, 0.285, 0.055), Vector3(0, 0.235, 0.13)], [0.004, 0.014, 0.019, 0.014, 0.002], STEEL.darkened(0.25), MB.IRON, 5)
			_limb(b, [Vector3(0, 0.27, 0), Vector3(0, 0.325, 0)], [0.017, 0.016], STEEL.darkened(0.4), MB.IRON, 6)
		"dulang":   # broad wooden washing pan with a crescent of tin ore
			b.lathe(PackedVector2Array([Vector2(0.002, -0.03), Vector2(0.05, -0.022), Vector2(0.1, 0.008), Vector2(0.105, 0.014), Vector2(0.094, 0.012), Vector2(0.045, -0.012), Vector2(0.002, -0.017)]), 0.035, 0.012, 0.075, TIMBER.lightened(0.16), MB.WOOD, 11)
			b.cyl(0.072, 0.05, 0.004, 0.035, 0.002, 0.075, Color(0.36, 0.6, 0.66), MB.GLAZE, 12)
			_ball(b, 0.035, 0.018, 0.006, 0.09, Color(0.32, 0.27, 0.23), MB.COL, Vector3(1.2, 0.35, 1), 7, 3)
			for k in 5:
				_ball(b, 0.0105, 0.035 - 0.014 * k, 0.018, 0.09 + 0.01 * (k % 2), SILVER, MB.GOLD, Vector3.ONE, 4, 3)
		"tasbih":   # loop of prayer beads
			for k in 12:
				var a := TAU * k / 12.0
				_ball(b, 0.0098, sin(a) * 0.026, -0.05 - cos(a) * 0.052, 0.012, MB.C("8a4a28") if k else GOLD, MB.COL, Vector3.ONE, 4, 3)
			_limb(b, [Vector3(0, -0.105, 0.012), Vector3(0, -0.135, 0.012)], [0.005, 0.011], MB.C("2e7a5c"), MB.COL, 5)
		"lamp":   # brass plate with a burning lamp, flowers and a bell-shaped cup
			b.lathe(PackedVector2Array([Vector2(0.002, 0.004), Vector2(0.06, 0.006), Vector2(0.078, 0.02), Vector2(0.074, 0.022), Vector2(0.055, 0.012), Vector2(0.002, 0.01)]), 0.012, 0.012, 0.045, BRASS.lightened(0.1), MB.GOLD, 12)
			b.lathe(PackedVector2Array([Vector2(0.018, 0.0), Vector2(0.008, 0.014), Vector2(0.026, 0.032), Vector2(0.028, 0.038), Vector2(0.004, 0.034)]), 0.012, 0.022, 0.045, GOLD, MB.GOLD, 8)
			b.flame(0.012, 0.055, 0.045, 0.02, 0.07)
			for k in 6:
				var a := TAU * k / 6.0
				_ball(b, 0.0125, 0.012 + cos(a) * 0.05, 0.028, 0.045 + sin(a) * 0.05, [C_SAFFRON, JASMINE, MB.C("e83a50")][k % 3], MB.COL, Vector3(1, 0.7, 1), 5, 3)
		"incense":   # three joss sticks held upright, glowing tips and a wisp of smoke
			for k in 3:
				var x := (k - 1) * 0.011
				_limb(b, [Vector3(x * 0.5, -0.03, 0.01), Vector3(x, 0.05, 0.01), Vector3(x * 1.8, 0.15, 0.01)], [0.0038, 0.0042, 0.0038], [MB.C("d8342a"), MB.C("c89a50"), MB.C("c89a50")], MB.COL, 4)
				_ball(b, 0.0065, x * 1.85, 0.153, 0.01, Color(1.0, 0.45, 0.12), MB.FIRE, Vector3.ONE, 5, 3)
			b.smoke(0, 0.155, 0.01, Smoke.INCENSE, 0.4)
		"padi":   # tied sheaf of ripe rice
			_limb(b, [Vector3(0, -0.06, 0), Vector3(0, 0.0, 0), Vector3(0, 0.05, 0.002)], [0.018, 0.011, 0.02], Color(0.86, 0.72, 0.34), MB.THATCH, 6)
			b.torus(0.0135, 0.006, 0, 0.004, 0, MB.C("c02630"), MB.COL, 8, 3)
			for k in 6:
				var a := TAU * k / 6.0
				var r := 0.055 + 0.012 * (k % 2)
				_limb(b, [Vector3(cos(a) * 0.01, 0.04, sin(a) * 0.01), Vector3(cos(a) * 0.035, 0.12, sin(a) * 0.035), Vector3(cos(a) * r, 0.145 - 0.012 * (k % 3), sin(a) * r), Vector3(cos(a) * (r + 0.03), 0.112, sin(a) * (r + 0.03))], [0.004, 0.0075, 0.013, 0.002], [Color(0.72, 0.72, 0.32), Color(0.92, 0.76, 0.3), Color(0.98, 0.82, 0.32), Color(0.98, 0.82, 0.32)], MB.COL, 4)
		"tray":   # winnowing tray (nyiru) with rice
			b.lathe(PackedVector2Array([Vector2(0.002, -0.012), Vector2(0.075, -0.01), Vector2(0.1, 0.008), Vector2(0.094, 0.012), Vector2(0.07, -0.002), Vector2(0.002, -0.004)]), 0.035, 0.01, 0.07, CANE, MB.WEAVE, 11)
			_fine(b, 0, 2.2)
			b.torus(0.099, 0.0065, 0.035, 0.018, 0.07, TIMBER, MB.WOOD, 11, 3)
			_ball(b, 0.06, 0.035, 0.008, 0.07, Color(0.97, 0.93, 0.8), MB.COL, Vector3(1, 0.28, 1), 9, 4)
		"staff":   # bard's staff: carved shaft, bead bindings, feather and cloth
			_limb(b, [Vector3(0, -0.16, 0), Vector3(0, 0.1, 0.003), Vector3(0, 0.36, 0)], [0.0095, 0.0105, 0.0095], TIMBER.darkened(0.1), MB.WOOD, 6)
			for k in 3:
				b.torus(0.0125, 0.0065, 0, 0.09 + 0.09 * k, 0.001, [MB.C("d8342a"), GOLD][k % 2], MB.COL, 5, 3)
			_ball(b, 0.025, 0, 0.375, 0, TIMBER.lightened(0.1), MB.WOOD, Vector3(1, 1.3, 1), 7, 4)
			b.torus(0.024, 0.006, 0, 0.372, 0, GOLD, MB.GOLD, 8, 3)
			for s: float in [-1.0, 1.0]:
				_limb(b, [Vector3(0, 0.35, 0), Vector3(s * 0.022, 0.31, 0.012), Vector3(s * 0.026, 0.25, 0.012)], [0.005, 0.013, 0.01], [MB.C("7e2a1c"), MB.C("7e2a1c"), MB.C("e8c890")], MB.CLOTH, 4)
		"sumpit":   # hardwood blowpipe with its lashed spear blade
			_limb(b, [Vector3(0, -0.17, 0), Vector3(0, 0.44, 0)], [0.0095, 0.0085], TIMBER.darkened(0.25), MB.WOOD, 6)
			for k in 4:
				b.torus(0.0115, 0.004, 0, 0.34 + 0.026 * k, 0.002, CANE, MB.ROPE, 6, 3)
			Loft.new([[0.4, 0.012, 0.006, 0.006], [0.44, 0.012, 0.005, 0.016], [0.5, 0.012, 0.004, 0.013], [0.55, 0.012, 0.0009, 0.0009]]).skin(b, 4, 4, STEEL, MB.GOLD)
			_limb(b, [Vector3(0, -0.12, 0), Vector3(0, -0.1, 0)], [0.013, 0.013], CANE, MB.BAMBOO, 6)
		"load_ore":   # basket heaped with silvery tin ore
			b.lathe(PackedVector2Array([Vector2(0.05, -0.05), Vector2(0.078, -0.03), Vector2(0.092, 0.02), Vector2(0.084, 0.022)]), 0, 0, 0, CANE, MB.WEAVE, 12)
			_fine(b, 0, 2.4)
			b.torus(0.09, 0.0075, 0, 0.02, 0, CANE.darkened(0.25), MB.ROPE, 11, 3)
			_ball(b, 0.076, 0, 0.02, 0, Color(0.42, 0.38, 0.35), MB.COL, Vector3(1, 0.5, 1), 8, 4)
			for k in 9:
				var a := k * 2.4
				_ball(b, 0.018, cos(a) * 0.0065 * k, 0.057 - 0.0028 * k, sin(a) * 0.0065 * k, SILVER.darkened(0.12 * (k % 2)), MB.GOLD, Vector3(1.1, 0.9, 1), 5, 3)

# ---------- things held in the hand ----------

## Held item, gripped at the origin with its shaft along +y and its working edge towards +z.
static func item_mesh(id: String) -> ArrayMesh:
	var key := "item:" + id
	if _cache.has(key):
		return _cache[key]
	var b := MB.new()
	match id:
		"hoe":   # cangkul: broad iron blade socketed at a right angle
			_limb(b, [Vector3(0, -0.15, 0), Vector3(0, 0.1, 0.004), Vector3(0, 0.3, 0)], [0.0105, 0.01, 0.011], TIMBER.lightened(0.1), MB.WOOD, 5)
			_limb(b, [Vector3(0, 0.262, 0), Vector3(0, 0.312, 0)], [0.018, 0.018], STEEL.darkened(0.35), MB.IRON, 6)
			_turn(b, Vector3(0, 0.29, 0.008), Vector3(PI * 0.5 + 0.2, 0, 0))
			b.extrude(PackedVector2Array([Vector2(-0.024, 0), Vector2(0.024, 0), Vector2(0.05, 0.04), Vector2(0.052, 0.115), Vector2(-0.052, 0.115), Vector2(-0.05, 0.04)]), 0.013, 0, 0, 0, STEEL.darkened(0.25), MB.IRON)
			b.box(0.1, 0.022, 0.015, 0, 0.096, 0, STEEL.lightened(0.15), MB.GOLD)
			b.reset()
		"sickle":   # sabit with a bright inner edge
			_limb(b, [Vector3(0, -0.035, 0), Vector3(0, 0.03, 0)], [0.012, 0.01], TIMBER, MB.WOOD, 6)
			_turn(b, Vector3.ZERO, Vector3(0, PI * 0.5, 0), Vector3(0.4, 1, 1))   # cuts sideways
			_limb(b, [Vector3(0, 0.025, 0), Vector3(0, 0.065, -0.026), Vector3(0, 0.115, -0.02), Vector3(0, 0.145, 0.022), Vector3(0, 0.135, 0.066), Vector3(0, 0.105, 0.092)], [0.006, 0.0115, 0.013, 0.0125, 0.009, 0.001], STEEL, MB.GOLD, 4)
			b.reset()
		"spear":   # lembing with a red horsehair tassel
			_limb(b, [Vector3(0, -0.16, 0), Vector3(0, 0.5, 0)], [0.009, 0.009], TIMBER.lightened(0.05), MB.WOOD, 5)
			_limb(b, [Vector3(0, 0.425, 0), Vector3(0, 0.455, 0), Vector3(0, 0.49, 0)], [0.024, 0.021, 0.01], Color(0.86, 0.2, 0.14), MB.COL, 7)
			b.torus(0.0115, 0.005, 0, 0.495, 0, GOLD, MB.GOLD, 7, 4)
			Loft.new([[0.495, 0, 0.007, 0.007], [0.525, 0, 0.007, 0.022], [0.57, 0, 0.005, 0.017], [0.625, 0, 0.0009, 0.0009]]).skin(b, 4, 4, STEEL.lightened(0.1), MB.GOLD)
		"keris":   # wavy blade, flared base, carved pistol-grip hilt
			_limb(b, [Vector3(0, 0.026, 0), Vector3(0, 0.0, 0), Vector3(0, -0.028, 0.004), Vector3(0, -0.044, 0.02)], [0.009, 0.0105, 0.014, 0.006], TIMBER.darkened(0.2), MB.WOOD, 5)
			b.torus(0.011, 0.005, 0, 0.028, 0, GOLD, MB.GOLD, 6, 3)
			var w: Array = [[0.03, 0.0, 0.004, 0.026]]
			for k in 9:
				w.append([0.042 + k * 0.022, sin(k * 1.75) * 0.0085, 0.0045 - k * 0.0002, 0.0165 - k * 0.001])
			w.append([0.247, 0.004, 0.0009, 0.0009])
			Loft.new(w).skin(b, 4, 13, STEEL.lightened(0.05), MB.GOLD)
		"musket":   # walnut stock from butt to fore-end, a long iron barrel, brass bands
			_limb(b, [Vector3(0, -0.2, -0.016), Vector3(0, -0.11, -0.002), Vector3(0, 0.0, 0.004), Vector3(0, 0.22, 0.004)], [0.021, 0.016, 0.0125, 0.0105], TIMBER.darkened(0.22), MB.WOOD, 6)
			_limb(b, [Vector3(0, -0.05, 0.015), Vector3(0, 0.45, 0.015)], [0.0078, 0.0066], STEEL.darkened(0.45), MB.IRON, 6)
			b.box(0.012, 0.034, 0.02, 0.012, -0.045, 0.012, STEEL.darkened(0.3), MB.IRON)
			for y: float in [0.1, 0.21]:
				b.torus(0.0125, 0.0035, 0, y, 0.009, GOLD.darkened(0.1), MB.GOLD, 6, 3)
		"sabre":   # an officer's sword: a curved blade and a brass knuckle-bow
			_limb(b, [Vector3(0, 0.026, 0), Vector3(0, -0.03, 0)], [0.0095, 0.0105], Color(0.16, 0.14, 0.15), MB.COL, 6)
			b.torus(0.016, 0.0045, 0, 0.03, 0, GOLD, MB.GOLD, 8, 4)
			b.tube(PackedVector3Array([Vector3(0, 0.03, 0.016), Vector3(0, 0.0, 0.03), Vector3(0, -0.03, 0.012)]), 0.0035, GOLD, MB.GOLD, 4)
			Loft.new([[0.035, 0, 0.0038, 0.0105], [0.15, 0.004, 0.0038, 0.0105], [0.27, 0.017, 0.0034, 0.009], [0.335, 0.032, 0.001, 0.002]]).skin(b, 4, 8, STEEL.lightened(0.06), MB.GOLD)
		"parang":   # heavy jungle blade, broad towards the tip
			_limb(b, [Vector3(0, 0.028, 0), Vector3(0, -0.03, 0), Vector3(0, -0.048, 0.012)], [0.0105, 0.0115, 0.01], TIMBER.darkened(0.25), MB.WOOD, 6)
			b.torus(0.013, 0.0055, 0, 0.031, 0, GOLD, MB.GOLD, 8, 4)
			Loft.new([[0.03, 0, 0.0045, 0.013], [0.1, 0.002, 0.0045, 0.018], [0.18, 0.006, 0.0045, 0.027], [0.232, 0.013, 0.004, 0.026], [0.27, 0.026, 0.001, 0.002]]).skin(b, 4, 8, STEEL, MB.GOLD)
		"rod", "rod_cast":   # bamboo rod with a wound line; cast: line, float and a bite
			var tip := Vector3(0, 0.55, 0.05)
			_limb(b, [Vector3(0, -0.12, 0), Vector3(0, 0.1, 0), Vector3(0, 0.35, 0.012), tip], [0.0095, 0.0085, 0.006, 0.003], [CANE, CANE.darkened(0.12), CANE, CANE.lightened(0.1)], MB.BAMBOO, 5)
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
			b.torus(0.064, 0.0065, 0, -0.028, 0, CANE.darkened(0.25), MB.ROPE, 9, 3)
			b.torus(0.058, 0.0055, 0, -0.03, 0, TIMBER, MB.WOOD, 7, 3, Vector3(-PI * 0.5, 0, 0), PI)
			_ball(b, 0.056, 0, -0.03, 0, Color(0.96, 0.78, 0.28), MB.THATCH, Vector3(1, 0.5, 1), 8, 4)
			for k in 3:
				var a := k * 2.1 + 0.5
				_limb(b, [Vector3(cos(a) * 0.02, -0.02, sin(a) * 0.02), Vector3(cos(a) * 0.042, 0.018, sin(a) * 0.042), Vector3(cos(a) * 0.068, 0.012, sin(a) * 0.068)], [0.004, 0.0125, 0.003], Color(0.98, 0.82, 0.32), MB.COL, 4)
		"fan":   # painted round silk fan
			_limb(b, [Vector3(0, -0.045, 0), Vector3(0, 0.05, 0)], [0.006, 0.005], TIMBER.darkened(0.2), MB.WOOD, 5)
			_turn(b, Vector3(0, 0.092, 0), Vector3(PI * 0.5, 0, 0))
			b.lathe(PackedVector2Array([Vector2(0.001, -0.004), Vector2(0.054, -0.004), Vector2(0.058, 0.0), Vector2(0.054, 0.004)]), 0, 0, 0, Color(0.99, 0.95, 0.86), MB.COL, 10, Vector3.ZERO, 0.0)
			b.torus(0.056, 0.006, 0, 0, 0, GOLD, MB.GOLD, 10, 3)
			b.reset()
			for k in 3:
				var a := TAU * k / 3.0 + 0.5
				_ball(b, 0.015, cos(a) * 0.014, 0.092 + sin(a) * 0.014, 0.005, Color(0.95, 0.3, 0.42), MB.COL, Vector3(1, 1, 0.3), 5, 3)
		"chart":   # rolled sea chart tied with a red ribbon
			_turn(b, Vector3(0, 0.01, 0.012), Vector3(0, 0, -0.35))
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
				b.torus(0.057, 0.006, s * 0.08, 0, 0, CANE, MB.ROPE, 8, 3, Vector3(0, 0, PI * 0.5))
		"load_meat":   # game wrapped in banana leaf and tied
			_ball(b, 0.075, 0, 0, 0, Color(0.36, 0.62, 0.26), MB.COL, Vector3(1.55, 0.72, 0.9), 9, 5)
			for s: float in [-1.0, 1.0]:
				b.torus(0.06, 0.006, s * 0.045, 0, 0, CANE, MB.ROPE, 8, 3, Vector3(0, 0, PI * 0.5))
				_limb(b, [Vector3(s * 0.1, 0, 0), Vector3(s * 0.14, 0.012, 0), Vector3(s * 0.158, 0.014, 0)], [0.022, 0.012, 0.018], Color(0.96, 0.92, 0.82), MB.COL, 6)
		"load_padi":   # round tray heaped with harvest
			b.lathe(PackedVector2Array([Vector2(0.06, -0.035), Vector2(0.092, -0.015), Vector2(0.105, 0.012), Vector2(0.096, 0.012)]), 0, 0, 0, CANE, MB.WEAVE, 12)
			_fine(b, 0, 2.4)
			b.torus(0.102, 0.007, 0, 0.012, 0, CANE.darkened(0.25), MB.ROPE, 11, 3)
			_ball(b, 0.09, 0, 0.012, 0, Color(0.96, 0.78, 0.28), MB.THATCH, Vector3(1, 0.55, 1), 9, 4)
		_:
			_folk_item(b, id)
	var m := b.build()
	_cache[key] = m
	return m

# ---------- assembling people ----------

# bone -> [parent, joint of the resting figure]
const BONES := [
	[-1, Vector3(0, 0.135, 0)], [Anim.B.HIPS, Vector3(0, 0.175, 0)], [Anim.B.CHEST, Vector3(0, 0.312, 0)],
	[Anim.B.HEAD, Anim.P_LID], [Anim.B.HEAD, Anim.P_MOUTH], [Anim.B.HEAD, Anim.P_BROW], [Anim.B.HEAD, Vector3(-0.062, 0.4695, 0.13)],
	[Anim.B.HEAD, Vector3(0, 0.5, -0.13)], [Anim.B.HIPS, Vector3(0, 0.17, 0.085)], [Anim.B.CHEST, Vector3(0, 0.285, -0.06)],
	[Anim.B.CHEST, Vector3(0.093, 0.29, 0)], [Anim.B.UARM_L, Vector3(0.115, 0.222, 0.002)], [Anim.B.FARM_L, Vector3(0.119, 0.182, 0.018)],
	[Anim.B.CHEST, Vector3(-0.093, 0.29, 0)], [Anim.B.UARM_R, Vector3(-0.115, 0.222, 0.002)], [Anim.B.FARM_R, Vector3(-0.119, 0.182, 0.018)],
	[Anim.B.HIPS, Vector3(0.045, 0.135, 0)], [Anim.B.THIGH_L, Vector3(0.045, 0.072, 0)], [Anim.B.SHIN_L, Vector3(0.045, 0.027, 0)],
	[Anim.B.HIPS, Vector3(-0.045, 0.135, 0)], [Anim.B.THIGH_R, Vector3(-0.045, 0.072, 0)], [Anim.B.SHIN_R, Vector3(-0.045, 0.027, 0)],
	[Anim.B.HEAD, Anim.P_LID], [Anim.B.HEAD, Vector3(0, 0.385, 0)],
]

static var _skin: Skin   # every figure has the same joints, so they share the binding

## Builds a person. age: 0 child, 1 adult, 2 elder. The node holds one skeleton with one mesh; things carried are
## added beside it when an animation asks for them. The node may be moved, turned and scaled freely.
static var _shade_mesh: SphereMesh
## What casts a person's shadow (never seen itself): a squat ball standing on the ground between the feet.
static func shade_mesh() -> SphereMesh:
	if _shade_mesh == null:
		_shade_mesh = SphereMesh.new()
		_shade_mesh.radius = 0.17
		_shade_mesh.height = 0.36
		_shade_mesh.radial_segments = 10
		_shade_mesh.rings = 5
	return _shade_mesh

static func _shade() -> MeshInstance3D:
	var sh := MeshInstance3D.new()
	sh.mesh = shade_mesh()
	sh.position = Vector3(0, 0.17, 0)
	sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	return sh

## The name of somebody's portrait (Thumbs): "who:<kind>:<look>:<age>", and with a set on or in the dress of a trade
## over their own face "who:<kind>:<look>:<age>:<set>:<whose face>". As _meshes names the figure, so that one
## picture serves all who look alike.
static func face_key(kind: String, variant: int, age: int, garb := "", who := "") -> String:
	garb = Outfits.figure(garb, kind) if age > 0 else ""
	if who == kind or age == 0 or not COSTUMES.has(who):
		who = ""
	if garb == "" and who == "":
		return "who:%s:%d:%d" % [kind, posmod(variant, VillageDress.count(kind, age)), age]
	return "who:%s:%d:%d:%s:%s" % [kind, posmod(variant, VillageDress.count(kind if who == "" else who, age)) % 3, age, garb, who]

## What a figure's dress means for the way it stands and what it carries (m: its entry from _meshes).
static func _wear(rg: Anim.Rig, m: Dictionary, kind: String, variant: int, age: int) -> void:
	var cs: Dictionary = COSTUMES[kind]
	var me: String = m["me"]
	var plain := me == kind and not bool(m["set"])   # in the dress of their kind, as ever
	var v3 := posmod(variant, 3) if plain else int(m["look"])
	rg.kind = kind
	rg.skirt = m["skirt"]
	rg.female = m["female"]
	rg.head_top = m["crown"]
	rg.head_w = float(m.get("wide", 0.165)) * (1.14 if age == 0 else 1.0)
	rg.head_far = m.get("reach", PackedVector3Array())
	rg.folk = cs.get("folk", "")
	rg.rest = "idle"
	rg.own = ""
	rg.bowl = false
	rg.armed = false
	rg.way = 0
	if age > 0:
		rg.rest = _per(cs, "rest", v3, "")
		rg.armed = cs.get("armed", false)
		rg.own = _per(cs, "item", v3, "")
		if (age == 1 and plain and posmod(variant, VillageDress.count(kind)) >= 3) or bool(m["set"]):
			# The new outfits keep hands free for their work and meal animations.
			rg.own = ""
			rg.rest = "idle"
			rg.bowl = kind in ["cina", "cina_f"]
	# the old walk with a stick: women and men of every community, in whatever they have on; about three in four of
	# them, always the same ones (a few stay sprightly without)
	rg.stick = _stick(rg, int(m.get("grade", -1)), variant) if age == 2 else ""
	if rg.stick != "":
		rg.own = rg.stick
		rg.rest = "cane"
	# how they greet goes with who they are, not with what they have on
	if me in ["cina", "cina_f", "baba", "nyonya", "ming", "tokong_sami"]:
		rg.way = 2
	elif me in ["india", "india_f", "sami"]:
		rg.way = 3
	elif not (COSTUMES[me] as Dictionary).has("folk") or me == "imam":
		rg.way = 1

const STICKS := ["cane", "cane_branch", "cane_bamboo", "cane_fine"]   # crooked handle, a branch as it grew, bamboo, carved with a brass cap
const STICK_SHARE := 0.75

## The walking stick of somebody old ("" = none: one in four goes without, and so does whoever has a spear
## or a staff to lean on, or goes armed; the old Iban leaves his blowpipe at home for it). Which of them have one, and which kind, hangs on the person (Chars.set_person)
## and never on the hour or the dress, so that it does not come and go; only a fine set brings out the good stick.
## Nobody has told who this is (a figure on a review sheet, a visitor): then by the look of the figure.
static func _stick(rg: Anim.Rig, grade: int, variant: int) -> String:
	if rg.pid < 0 or rg.armed or rg.own in ["spear", "staff"]:   # (the hunter at work has the spear to lean on, the bard the staff)
		return ""
	if rg.pid == 0:
		return "cane_fine" if grade == 2 else STICKS[posmod(variant, 3)]
	if fposmod(rg.pid * 0.6180339887 + 0.21, 1.0) >= STICK_SHARE:
		return ""
	if grade == 2:
		return "cane_fine"
	return STICKS[int(fposmod(rg.pid * 0.3819660113 + 0.05, 1.0) * 3.0) % 3]

## Says who this figure is: the person's own number (Agents tells the one they keep for good), by which the old do or
## do not walk with a stick whatever they have on. Without it a figure goes by its look; under 0: nobody in
## particular, and no stick (a portrait).
static func set_person(n: Node3D, pid: int) -> void:
	var rg: Anim.Rig = n.get_meta(&"rig")
	rg.goes = true
	if rg.pid == pid:
		return
	rg.pid = pid
	if rg.age != 2:
		return
	var had := rg.stick
	var m := _meshes(rg.kind, rg.dress_v, rg.age, rg.dress_g, rg.dress_w)
	_wear(rg, m, rg.kind, rg.dress_v, rg.age)
	if rg.anim != "" and rg.stick != had:
		Anim._equip(rg)

## Puts another dress on a figure that stands in the world: the same person and the same node, with whatever they
## hold, their mood, their seat and what they look at. Only the welded mesh changes, and what the dress means for
## the way they stand. (Every figure has the same joints, so any of them fits.)
static func redress(n: Node3D, kind: String, variant := 0, garb := "", who := "") -> void:
	var rg: Anim.Rig = n.get_meta(&"rig")
	var m := _meshes(kind, variant, rg.age, garb, who)
	if rg.body.mesh == m["mesh"] and rg.kind == kind:
		return
	rg.body.mesh = m["mesh"]
	rg.dress_v = variant
	rg.dress_g = garb
	rg.dress_w = who
	_wear(rg, m, kind, variant, rg.age)
	Anim._serial += 1   # (counted like a figure made, as a change of clothes always was: whoever is made later keeps the number, and so the gait, they would have had)
	var s: float = float(m["scale"]) * (0.97 if rg.age == 2 else 1.0)
	if rg.age == 0:
		s = 0.62
	var was: float = n.get_meta("s")
	if not is_equal_approx(s, was):
		n.scale *= s / was
		n.set_meta("s", s)
	if rg.anim != "":
		Anim._equip(rg)

static func make(kind: String, variant := 0, age := 1, garb := "", who := "") -> Node3D:
	Anim.ready()
	var m := _meshes(kind, variant, age, garb, who)
	var root := Node3D.new()
	var rg := Anim.Rig.new()
	rg.root = root
	rg.age = age
	rg.dress_v = variant
	rg.dress_g = garb
	rg.dress_w = who
	_wear(rg, m, kind, variant, age)
	Anim._serial += 1
	rg.seed = Anim._serial
	rg.tempo = (0.95 + 0.1 * rg.rnd(1)) * (0.86 if age == 2 else (1.08 if age == 0 else 1.0))
	rg.blink = 2.8 + 1.9 * rg.rnd(2)
	rg.p.resize(Anim.J.COUNT)
	var sk := Skeleton3D.new()
	for k in BONES.size():
		sk.add_bone("b%d" % k)
		var par: int = BONES[k][0]
		var at: Vector3 = BONES[k][1]
		if par >= 0:
			sk.set_bone_parent(k, par)
			at -= BONES[par][1]
		sk.set_bone_rest(k, Transform3D(Basis.IDENTITY, at))
		sk.set_bone_pose_position(k, at)
	if _skin == null:
		_skin = sk.create_skin_from_rest_transforms()
	rg.skel = sk
	root.add_child(sk)
	var mi := MeshInstance3D.new()
	mi.mesh = m["mesh"]
	mi.skin = _skin
	mi.custom_aabb = AABB(Vector3(-0.6, -0.2, -0.6), Vector3(1.2, 1.3, 1.2))   # room for every pose
	sk.add_child(mi)
	if not Stumble.off.has("bones"):   # (a phone that falls over them: people who glide, but a kampung that opens)
		mi.skeleton = NodePath("..")
	rg.body = mi
	# The figure itself casts no shadow: with a big head and hat on short legs, the shadow that mattered was the hat's,
	# and it fell a body's width away from the feet with nothing joining the two (the owner: "the shadow can move
	# closer"). A low rounded stand-in at the feet casts instead: a soft shadow that starts under them.
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ball := _shade()
	root.add_child(ball)
	root.set_meta(&"shade", ball)   # (CrowdShade draws those of the whole kampung at once)
	var s: float = m["scale"]
	if age == 0:
		s = 0.62
		rg.head_s = 1.14
		sk.set_bone_pose_scale(Anim.B.HEAD, Vector3.ONE * rg.head_s)
	elif age == 2:
		s *= 0.97
	root.scale = Vector3(s, s, s)
	root.set_meta("s", s)
	root.set_meta("rig", rg)
	root.add_to_group(&"afoot")   # (a soft shade lies under them: Soles)
	return root

## What "@own", "@weapon", "@tool" and "@load" mean for a person.
static func item_for(r: Anim.Rig, what: String) -> String:
	match what:
		"@plate":
			return "" if r.bowl else "leaf_rice"
		"@bowl":
			return "rice_bowl" if r.bowl else ""
		"@sticks":
			return "rice_sticks" if r.bowl else ""
		"@own":
			return "" if r.armed or r.tidy else r.own
		"@stick":   # an elder's walking stick, in the poses that keep it in the hand ("" for everybody else)
			return r.stick
		"@weapon":   # the Iban draws the parang from his hip
			return "parang" if r.own == "" and r.kind == "iban" else r.own
		"@tool":
			if r.kind in ["petani", "petani_f", "timah"] or r.folk == "worker":
				return "hoe"
			return "pick" if r.folk == "miner" else r.own
		"@sickle":
			return "sickle" if r.kind in ["petani", "petani_f", "timah"] or r.folk == "worker" else r.own
		"@rod":
			return "rod_cast" if r.own == "rod" else r.own
		"@load":
			if r.kind == "petani":
				return "load_wood"
			if r.kind in ["pemburu", "jaafar"]:
				return "load_meat"
			return "load_ore" if r.folk == "miner" else "load_padi"
	return ""

## The things sculpted in this file, known to the animation system by name.
static func register_items() -> void:
	for id: String in ["hoe", "sickle", "spear", "keris", "parang", "rod", "rod_cast", "basket", "fan", "chart", "pick", "dulang", "tasbih", "lamp", "incense", "padi", "tray", "staff", "sumpit", "musket", "sabre"]:
		Anim.register_item(id, item_mesh.bind(id), "r")
	for id: String in ["load_wood", "load_meat", "load_padi", "load_ore"]:
		Anim.register_item(id, item_mesh.bind(id), "both")

# ---------- moving people: what the game calls ----------

## Pose a character for an animation at time t (seconds). Changing animation blends over about a quarter second.
## Call it every frame: it saves work by itself for people who look small or are out of sight.
static func pose(n: Node3D, anim: String, t: float) -> void:
	Anim.pose(n, anim, t, -1)

## The same with a fixed level of detail. 0: everything, always (portraits); 1: no face, gaze, wrists or swaying cloth;
## 2: also only every third call.
static func pose_lod(n: Node3D, anim: String, t: float, lod: int) -> void:
	Anim.pose(n, anim, t, lod)

## Turns the head towards a point of the world while it can (Vector3), or lets it go (null).
static func look(n: Node3D, at: Variant) -> void:
	var r: Anim.Rig = n.get_meta(&"rig")
	r.look_on = at is Vector3
	r.look_by = 1 if r.look_on else 0
	if r.look_on:
		r.look_at = at

## Keeps an expression until changed; "" returns to the one that goes with each animation.
static func set_mood(n: Node3D, mood: String) -> void:
	var r: Anim.Rig = n.get_meta(&"rig")
	if r.mood != mood:
		r.mood = mood
		if r.anim != "":
			Anim._face_base(r)

## Fixes what a slot (r l both head back shoulder waist prop prop2) holds: an item id, "none" for empty, "" to undo.
static func set_item(n: Node3D, slot: String, id: String) -> void:
	var r: Anim.Rig = n.get_meta(&"rig")
	var k := Anim.SLOTS.find(slot)
	if k < 0 or r.fixed[k] == id:
		return
	r.fixed[k] = id
	if r.anim != "":
		Anim._equip(r)

## Whoever keeps a counter or stands before one has put the tool of the field by (an old one leans on the stick as ever).
static func set_tidy(n: Node3D, on: bool) -> void:
	var r: Anim.Rig = n.get_meta(&"rig")
	on = on and r.stick == ""
	if r.tidy == on:
		return
	r.tidy = on
	if r.anim != "":
		Anim._equip(r)

## What an animation that is led from outside is to show just now (each of the three 0..1; see the animation).
static func set_cue(n: Node3D, cue: Vector3) -> void:
	(n.get_meta(&"rig") as Anim.Rig).cue = cue

## Sits someone down whatever they are doing: "floor", "stool" (a seat 0.13 high), "kneel", "squat", "legs" or "" to stand.
static func set_seat(n: Node3D, seat: String) -> void:
	var r: Anim.Rig = n.get_meta(&"rig")
	r.sit = {"floor": Anim.CROSSED, "side": Anim.SIDE, "kneel": Anim.KNEEL, "stool": Anim.STOOL, "squat": Anim.SQUAT, "legs": Anim.LEGS_OUT}.get(seat, -1)

## Fixes a figure's personal variation (timing, order of idle gestures). 0 = none, for repeatable pictures.
static func set_seed(n: Node3D, seed_: int) -> void:
	var r: Anim.Rig = n.get_meta(&"rig")
	r.seed = seed_
	if seed_ == 0:
		r.tempo = 1.0
		r.blink = 3.4

static func register(name: String, spec: Dictionary) -> void:
	Anim.register(name, spec)

static func register_item(id: String, fn: Callable, slot := "r") -> void:
	Anim.register_item(id, fn, slot)

## Facts about an animation: len, loop, pace (ground speed in tiles per second that looks right, 0 = stands still),
## stride, seated, lying, moving, items, face, variants. Empty when there is none of that name.
static func anim_info(name: String) -> Dictionary:
	Anim.ready()
	var s: Dictionary = Anim.ANIMS.get(name, {})
	var out := {}
	for k: String in ["len", "loop", "pace", "stride", "seated", "lying", "moving", "items", "face", "variants"]:
		if s.has(k):
			out[k] = s[k]
	return out

static func anim_list() -> PackedStringArray:
	Anim.ready()
	return PackedStringArray(Anim.ANIMS.keys())

static func _part(root: Node3D, mesh: Mesh, p := Vector3.ZERO, shadow := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = p
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	return mi

# ---------- animals ----------

# legs: hip height. front / back: leg positions [half-spacing, z]. head: pivot of the head and neck.
# graze: how far the head comes down when feeding. big: enlarged heads keep them cute.
const ANIMALS := {
	"rusa": {"legs": 0.215, "front": [0.048, 0.125], "back": [0.05, -0.135], "head": Vector3(0, 0.32, 0.17), "tail": Vector3(0, 0.315, -0.215), "graze": 1.25, "step": 0.55, "big": 1.2, "shade": [0.7, 1.3]},
	"kancil": {"legs": 0.11, "front": [0.028, 0.055], "back": [0.031, -0.062], "head": Vector3(0, 0.155, 0.078), "tail": Vector3(0, 0.16, -0.104), "graze": 0.75, "step": 0.6, "big": 1.32, "shade": [0.4, 0.65]},
	"harimau": {"legs": 0.17, "front": [0.078, 0.165], "back": [0.074, -0.185], "head": Vector3(0, 0.3, 0.215), "tail": Vector3(0, 0.29, -0.285), "graze": 0.4, "step": 0.55, "big": 1.14, "shade": [0.9, 1.6]},
	"ayam": {"legs": 0.062, "front": [0.024, 0.0], "back": [], "head": Vector3(0, 0.105, 0.04), "tail": Vector3(0, 0.115, -0.055), "graze": 1.25, "step": 0.7, "big": 1.25, "shade": [0.36, 0.42]},
	"kerbau": {"legs": 0.17, "front": [0.082, 0.17], "back": [0.082, -0.175], "head": Vector3(0, 0.325, 0.235), "tail": Vector3(0, 0.33, -0.265), "graze": 0.75, "step": 0.42, "big": 1.08, "shade": [1.0, 1.65]},
}

class Beast extends RefCounted:
	var kind := ""
	var head: MeshInstance3D
	var tail: MeshInstance3D
	var phase := 0.0   # integrated stride angle, independent of how long the world has run
	var mv := 0.0      # smoothed speed
	var last := -1.0

## Big glossy animal eyes with a sparkle.
static func _eyes(h: MB, l: Loft, u: float, a: float, r: float, iris := Color(0.13, 0.08, 0.06), white := Color(-1, 0, 0)) -> void:
	for s: float in [-1.0, 1.0]:
		var aa := PI * 0.5 + s * a
		if white.r >= 0.0:
			l.dot(h, u, aa, r * 1.3, r * 1.25, white, 0.004, 8)
		var pupil := h.solid.v.size()
		l.dot(h, u, aa, r, r * 1.1, iris, 0.006, 8, MB.GLAZE, r * 0.25)
		# Amber at the lower edge, in head space even when the animal grazes.
		var center := h.solid.v[pupil].y
		for i in range(pupil + 1, h.solid.v.size()):
			var lower := smoothstep(0.0, r, center - h.solid.v[i].y)
			h.solid.c[i] = iris.lerp(Color(0.53, 0.26, 0.085), lower)
		l.dot(h, u - r * 0.8, aa - s * 0.12, r * 0.32, r * 0.32, Color.WHITE, 0.008 + r * 0.2, 5)

## Darkens the hide along the back, fading out down the flanks (w: how far from the spine it reaches).
static func _saddle(b: MB, w: float, dark: Color) -> void:
	for i in b.solid.v.size():
		var k := smoothstep(0.55, 0.95, b.solid.n[i].y) * (1.0 - smoothstep(0.0, w, absf(b.solid.v[i].x)))
		var c := b.solid.c[i]
		b.solid.c[i] = Color(lerpf(c.r, dark.r, k), lerpf(c.g, dark.g, k), lerpf(c.b, dark.b, k), c.a)

## Ear: a cupped leaf with a paler inside, growing from p and turned by rot.
static func _ear(h: MB, p: Vector3, rot: Vector3, w: float, ln: float, col: Color, inner: Color, mat := MB.FUR) -> void:
	_turn(h, p, rot)
	var l := Loft.new([[0.0, 0, w * 0.4, w * 0.3], [ln * 0.4, 0, w, w * 0.32], [ln * 0.8, 0, w * 0.6, w * 0.22], [ln, 0, 0.001, 0.001]])
	var from := h.mark()
	l.skin(h, 6, 4, col, mat)
	h.pattern(from, 1.6)
	l.line(h, 0.45, FRONT, [Vector2(0, -ln * 0.3), Vector2(0, 0), Vector2(0, ln * 0.35)], w * 1.25, inner, 0.0035, 0.3)
	h.reset()

## (bare: the buffalo's head without its ears, which PenBeast hangs on as parts of their own so that they can flick.)
static func _animal_meshes(kind: String, bare := false) -> Dictionary:
	var key := "animal:" + kind + (":bare" if bare else "")
	if _cache.has(key):
		return _cache[key]
	var b := MB.new()   # body
	var h := MB.new()   # head and neck, origin at the pivot
	var t := MB.new()   # tail
	var f := MB.new()   # front leg
	var k := MB.new()   # hind leg
	var from := 0
	match kind:
		"harimau":
			var fur := MB.C("f0912a")
			var pale := MB.C("fff0d6")
			var bl := Loft.new([[0.285, -0.3, 0.004, 0.004], [0.275, -0.285, 0.062, 0.062], [0.262, -0.225, 0.107, 0.105], [0.252, -0.1, 0.104, 0.1], [0.256, 0.03, 0.112, 0.108], [0.268, 0.14, 0.123, 0.122], [0.282, 0.22, 0.1, 0.1], [0.29, 0.265, 0.05, 0.05], [0.29, 0.275, 0.004, 0.004]])
			from = b.mark()
			bl.skin(b, 12, 10, fur, MB.FUR, pale)
			b.pattern(from, 1.0, false, true)
			_saddle(b, 0.12, MB.C("ce601b"))
			for j in 9:   # flank stripes, forked in pairs from the spine down
				var u := 0.16 + j * 0.077 + 0.009 * sin(j * 2.4)
				var slant := 0.042 * cos(j * 2.5)
				for s: float in [-1.0, 1.0]:
					var reach := 1.56 + 0.29 * sin(j * 2.1 + s * 0.6)
					bl.band(b, u, PI * 0.5 + s * 0.05, PI * 0.5 + s * reach, 0.026 if j % 2 == 0 else 0.019, INK, 0.0045, 0.12, MB.FUR, 4, slant)
			for s: float in [-1.0, 1.0]:   # haunch and shoulder muscle
				from = b.mark()
				_ball(b, 0.076, s * 0.066, 0.232, -0.19, fur, MB.FUR, Vector3(0.72, 1.15, 1.05), 7, 5)
				Coat.lay(b, from, 1.6)
				from = b.mark()
				_ball(b, 0.073, s * 0.074, 0.24, 0.16, fur, MB.FUR, Vector3(0.72, 1.15, 0.95), 7, 5)
				Coat.lay(b, from, 1.6)
			var hl := Loft.new([[-0.02, -0.03, 0.07, 0.07], [0.02, 0.01, 0.115, 0.105], [0.04, 0.07, 0.137, 0.12], [0.034, 0.13, 0.126, 0.108], [0.014, 0.175, 0.085, 0.074], [0.0, 0.205, 0.06, 0.05], [-0.004, 0.226, 0.034, 0.028], [-0.004, 0.232, 0.002, 0.002]])
			from = h.mark()
			hl.skin(h, 14, 10, fur, MB.FUR, pale)
			h.pattern(from, 1.0, false, true)
			for s: float in [-1.0, 1.0]:
				from = h.mark()
				_ball(h, 0.043, s * 0.092, 0.142, 0.05, fur, MB.FUR, Vector3(1, 1, 0.5), 8, 5)
				Coat.lay(h, from, 1.6)
				_ball(h, 0.027, s * 0.093, 0.141, 0.065, MB.C("5a2f22"), MB.COL, Vector3(1, 1, 0.4), 6, 4)
				from = h.mark()
				_ball(h, 0.034, s * 0.03, -0.012, 0.2, pale, MB.FUR, Vector3(1, 0.8, 1), 8, 5)   # muzzle pads
				Coat.lay(h, from, 1.6)
				hl.dot(h, 0.52, PI * 0.5 + s * 0.52, 0.026, 0.017, pale, 0.0035, 7, MB.FUR)   # white brow patch
				hl.dot(h, 0.45, PI * 0.5 + s * 1.62, 0.034, 0.03, pale, 0.0035, 8, MB.FUR)     # white cheek
				for j in 3:   # cheek and crown stripes
					hl.band(h, 0.27 + j * 0.095, PI * 0.5 + s * (1.02 + j * 0.03), PI * 0.5 + s * (1.75 - j * 0.12), 0.0155, INK, 0.006, 0.1, MB.FUR, 4)
			for j in 3:
				hl.band(h, 0.44 + j * 0.055, PI * 0.5 - 0.42 + j * 0.09, PI * 0.5 + 0.42 - j * 0.09, 0.0125, INK, 0.005, 0.2, MB.FUR, 4)
			for j in 2:   # nape stripes, seen from above
				hl.band(h, 0.2 + j * 0.1, PI * 0.5 - 0.6, PI * 0.5 + 0.6, 0.017, INK, 0.006, 0.1, MB.FUR, 4)
			_eyes(h, hl, 0.585, 0.62, 0.0185, INK, MB.C("ffd24a"))
			_ball(h, 0.02, 0, 0.012, 0.226, MB.C("d8605a"), MB.GLAZE, Vector3(1.2, 0.75, 0.6), 7, 4)
			from = h.mark()
			_ball(h, 0.026, 0, -0.042, 0.182, pale, MB.FUR, Vector3(1.1, 0.6, 1), 7, 4)   # chin
			Coat.lay(h, from, 1.6)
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
			_limb(t, pts, rad, cols, MB.FUR, 5)
			_limb(f, [Vector3(0, 0.05, 0), Vector3(0, 0, 0), Vector3(0, -0.07, -0.006), Vector3(0, -0.13, 0), Vector3(0, -0.155, 0.004)], [0.03, 0.047, 0.039, 0.034, 0.03], fur, MB.FUR, 7)
			_limb(k, [Vector3(0, 0.05, 0.01), Vector3(0, 0, 0.012), Vector3(0, -0.06, 0.012), Vector3(0, -0.105, -0.016), Vector3(0, -0.155, 0.0)], [0.03, 0.05, 0.04, 0.029, 0.03], fur, MB.FUR, 7)
			for m: MB in [f, k]:
				from = m.mark()
				_ball(m, 0.041, 0, -0.146, 0.016, pale, MB.FUR, Vector3(0.95, 0.58, 1.2), 8, 5)
				Coat.lay(m, from, 1.6)
				for j in 2:
					_limb(m, [Vector3(0, -0.036 - j * 0.045, 0), Vector3(0, -0.05 - j * 0.045, 0)], [0.0455 - j * 0.004, 0.0445 - j * 0.004], INK, MB.FUR, 6)
		"rusa":
			var fur := MB.C("bd7238")
			var pale := MB.C("f8e4c2")
			var bl := Loft.new([[0.3, -0.225, 0.003, 0.003], [0.292, -0.212, 0.045, 0.048], [0.272, -0.15, 0.083, 0.086], [0.26, -0.04, 0.083, 0.082], [0.262, 0.06, 0.084, 0.086], [0.278, 0.14, 0.074, 0.082], [0.302, 0.19, 0.05, 0.055], [0.312, 0.205, 0.004, 0.004]])
			from = b.mark()
			bl.skin(b, 12, 10, fur, MB.FUR, pale)
			b.pattern(from, 1.0, false, true)
			_saddle(b, 0.085, MB.C("884224"))
			for s: float in [-1.0, 1.0]:
				from = b.mark()
				_ball(b, 0.058, s * 0.045, 0.248, -0.14, fur, MB.FUR, Vector3(0.75, 1.15, 1.05), 8, 5)
				Coat.lay(b, from, 1.6)
				from = b.mark()
				_ball(b, 0.05, s * 0.05, 0.248, 0.122, fur, MB.FUR, Vector3(0.7, 1.15, 0.95), 8, 5)
				Coat.lay(b, from, 1.6)
				for j in 11:   # rows of cream spots
					var spot := 0.010 + 0.0025 * sin(j * 4.3 + s)
					var angle := (0.42 if j < 6 else 0.88) + 0.085 * cos(j * 2.7 + s)
					bl.dot(b, 0.24 + (j % 6) * 0.083 + (0.04 if j > 5 else 0.0), PI * 0.5 + s * angle, spot, spot * 1.2, Color(1.0, 0.94, 0.8), 0.005, 6, MB.FUR)
			bl.dot(b, 0.09, PI * 0.5, 0.036, 0.026, pale, 0.004, 8, MB.FUR)
			var nl := Loft.new([[-0.105, -0.085, 0.012, 0.014], [-0.06, -0.04, 0.049, 0.056], [0.0, 0.0, 0.05, 0.056], [0.06, 0.03, 0.04, 0.045], [0.11, 0.045, 0.036, 0.04]])
			from = h.mark()
			nl.skin(h, 9, 5, fur, MB.FUR, pale)
			h.pattern(from, 1.0, false, true)
			var hl := Loft.new([[0.14, -0.012, 0.003, 0.003], [0.138, 0.0, 0.045, 0.043], [0.142, 0.045, 0.069, 0.064], [0.133, 0.09, 0.058, 0.053], [0.114, 0.135, 0.036, 0.034], [0.103, 0.166, 0.029, 0.027], [0.1, 0.18, 0.003, 0.003]])
			from = h.mark()
			hl.skin(h, 12, 9, fur, MB.FUR, pale)
			h.pattern(from, 1.0, false, true)
			_eyes(h, hl, 0.43, 0.98, 0.0175)
			_ball(h, 0.0165, 0, 0.115, 0.178, INK, MB.GLAZE, Vector3(1.2, 0.8, 0.7), 6, 4)
			for s: float in [-1.0, 1.0]:
				hl.dot(h, 0.46, PI * 0.5 + s * 0.5, 0.0125, 0.0085, pale, 0.0035, 6)
				_ear(h, Vector3(s * 0.055, 0.17, 0.015), Vector3(-0.25, 0, -s * 1.05), 0.028, 0.092, fur.darkened(0.1), MB.C("f2c0a0"))
				var at_ := h.mark()
				var ant := MB.C("f0dcb0")
				_limb(h, [Vector3(s * 0.026, 0.19, 0.03), Vector3(s * 0.05, 0.25, 0.0), Vector3(s * 0.092, 0.305, -0.01), Vector3(s * 0.098, 0.365, 0.02), Vector3(s * 0.078, 0.4, 0.04)], [0.0135, 0.012, 0.0105, 0.0085, 0.002], ant, MB.CLAY, 5)
				_limb(h, [Vector3(s * 0.037, 0.217, 0.018), Vector3(s * 0.05, 0.24, 0.055), Vector3(s * 0.05, 0.272, 0.08)], [0.01, 0.008, 0.002], ant, MB.CLAY, 4)
				_limb(h, [Vector3(s * 0.092, 0.305, -0.01), Vector3(s * 0.125, 0.335, -0.025), Vector3(s * 0.135, 0.372, -0.02)], [0.009, 0.0075, 0.002], ant, MB.CLAY, 4)
				h.pattern(at_, 1.4)   # rough and ringed as antlers are
			_limb(t, [Vector3(0, 0, 0.01), Vector3(0, 0.004, -0.02), Vector3(0, -0.03, -0.042), Vector3(0, -0.062, -0.042)], [0.012, 0.021, 0.02, 0.003], [fur, fur, pale, pale], MB.FUR, 6)
			_limb(f, [Vector3(0, 0.04, 0), Vector3(0, 0, 0), Vector3(0, -0.09, 0.003), Vector3(0, -0.105, 0.005), Vector3(0, -0.18, 0), Vector3(0, -0.188, 0)], [0.022, 0.031, 0.018, 0.0195, 0.0145, 0.016], [fur, fur, fur, fur, pale, pale], MB.FUR, 6)
			_limb(k, [Vector3(0, 0.04, 0.01), Vector3(0, 0, 0.012), Vector3(0, -0.065, 0.012), Vector3(0, -0.11, -0.022), Vector3(0, -0.18, -0.002), Vector3(0, -0.188, 0)], [0.024, 0.037, 0.024, 0.0175, 0.0145, 0.016], [fur, fur, fur, fur, pale, pale], MB.FUR, 6)
			for m: MB in [f, k]:
				_limb(m, [Vector3(0, -0.182, 0), Vector3(0, -0.198, 0.004), Vector3(0, -0.215, 0.009)], [0.0155, 0.02, 0.0225], INK.lightened(0.08), MB.CLAY, 6)
		"kancil":
			# the legendary white mouse-deer: pearl coat, gold hooves, a glowing star on the brow
			var fur := MB.C("f6eedf")
			var blush := MB.C("ffd9c8")
			var bl := Loft.new([[0.155, -0.112, 0.003, 0.003], [0.15, -0.104, 0.028, 0.03], [0.142, -0.068, 0.051, 0.053], [0.134, -0.015, 0.049, 0.05], [0.137, 0.04, 0.046, 0.05], [0.147, 0.078, 0.032, 0.036], [0.152, 0.09, 0.003, 0.003]])
			from = b.mark()
			bl.skin(b, 11, 9, fur, MB.FUR, Color(-1, 0, 0), 0.0, 1.0, 0.24)
			b.pattern(from, 1.0, false, true)
			for s: float in [-1.0, 1.0]:
				from = b.mark()
				_ball(b, 0.034, s * 0.026, 0.13, -0.062, fur, MB.FUR, Vector3(0.75, 1.1, 1.05), 7, 5, 0.0, 0, 0.12)
				Coat.lay(b, from, 1.6)
				for j in 4:
					bl.dot(b, 0.27 + j * 0.12, PI * 0.5 + s * (0.55 + 0.25 * (j % 2)), 0.0075, 0.0075, Color(1.0, 0.78, 0.3), 0.004, 5, MB.FIRE)
			b.torus(0.031, 0.0055, 0, 0.162, 0.07, GOLD, MB.GOLD, 10, 4, Vector3(0.75, 0, 0))   # gold collar
			var nl := Loft.new([[-0.03, -0.015, 0.031, 0.034], [0.01, 0.006, 0.028, 0.031], [0.045, 0.018, 0.024, 0.026]])
			from = h.mark()
			nl.skin(h, 8, 3, fur, MB.FUR, Color(-1, 0, 0), 0.0, 1.0, 0.24)
			h.pattern(from, 1.0, false, true)
			var hl := Loft.new([[0.065, -0.022, 0.003, 0.003], [0.064, -0.014, 0.034, 0.033], [0.066, 0.018, 0.05, 0.047], [0.059, 0.05, 0.039, 0.036], [0.048, 0.078, 0.021, 0.02], [0.045, 0.094, 0.003, 0.003]])
			from = h.mark()
			hl.skin(h, 11, 8, fur, MB.FUR, Color(-1, 0, 0), 0.0, 1.0, 0.24)
			h.pattern(from, 1.0, false, true)
			_eyes(h, hl, 0.44, 0.92, 0.0155)
			_ball(h, 0.0095, 0, 0.052, 0.093, MB.C("e88a80"), MB.GLAZE, Vector3(1.2, 0.8, 0.7), 5, 4)
			hl.dot(h, 0.42, PI * 0.5, 0.0095, 0.015, Color(1.0, 0.8, 0.35), 0.005, 4, MB.FIRE)
			for s: float in [-1.0, 1.0]:
				hl.dot(h, 0.6, PI * 0.5 + s * 1.3, 0.0095, 0.0065, blush, 0.0035, 5)
				_ear(h, Vector3(s * 0.034, 0.095, -0.002), Vector3(-0.2, -s * 0.35, -s * 0.9), 0.026, 0.06, fur, MB.C("ffb8a8"))
			_limb(t, [Vector3(0, 0, 0.006), Vector3(0, 0.014, -0.014), Vector3(0, 0.038, -0.014)], [0.008, 0.014, 0.002], fur, MB.FUR, 5)
			_limb(f, [Vector3(0, 0.02, 0), Vector3(0, 0, 0), Vector3(0, -0.05, 0.002), Vector3(0, -0.095, 0)], [0.012, 0.017, 0.0095, 0.0085], fur, MB.FUR, 5, 0.12)
			_limb(k, [Vector3(0, 0.02, 0.004), Vector3(0, 0, 0.006), Vector3(0, -0.032, 0.006), Vector3(0, -0.058, -0.01), Vector3(0, -0.095, 0)], [0.012, 0.021, 0.0135, 0.0095, 0.0085], fur, MB.FUR, 5, 0.12)
			for m: MB in [f, k]:
				_limb(m, [Vector3(0, -0.092, 0), Vector3(0, -0.11, 0.004)], [0.0095, 0.0125], GOLD, MB.GOLD, 5)
		"kerbau":
			var hide := MB.C("625b60")
			var pale := MB.C("9a8f98")
			var bl := Loft.new([[0.3, -0.285, 0.004, 0.004], [0.29, -0.27, 0.07, 0.072], [0.272, -0.2, 0.127, 0.122], [0.254, -0.06, 0.142, 0.13], [0.258, 0.06, 0.138, 0.13], [0.278, 0.16, 0.12, 0.122], [0.3, 0.225, 0.082, 0.085], [0.31, 0.255, 0.004, 0.004]])
			from = b.mark()
			bl.skin(b, 14, 10, hide, MB.FUR, pale)
			b.pattern(from, 1.0, false, true)
			_saddle(b, 0.17, MB.C("40383a"))
			for s: float in [-1.0, 1.0]:
				from = b.mark()
				_ball(b, 0.082, s * 0.078, 0.232, -0.18, hide, MB.FUR, Vector3(0.7, 1.12, 1.0), 9, 6)
				Coat.lay(b, from, 1.6)
				from = b.mark()
				_ball(b, 0.078, s * 0.082, 0.238, 0.165, hide, MB.FUR, Vector3(0.7, 1.15, 0.92), 9, 6)
				Coat.lay(b, from, 1.6)
			bl.band(b, 0.79, PI * 0.5 + 2.55, PI * 0.5 - 2.55, 0.026, MB.C("e8c890"), 0.007, 1.0, MB.ROPE, 12)   # rope collar
			var hl := Loft.new([[0.0, -0.06, 0.07, 0.075], [0.004, -0.01, 0.083, 0.086], [0.012, 0.045, 0.092, 0.086], [-0.002, 0.095, 0.078, 0.072], [-0.024, 0.14, 0.062, 0.055], [-0.038, 0.175, 0.062, 0.05], [-0.044, 0.196, 0.04, 0.032], [-0.045, 0.202, 0.003, 0.003]])
			from = h.mark()
			hl.skin(h, 12, 11, hide, MB.FUR, pale)
			h.pattern(from, 1.0, false, true)
			hl.shell(h, 0.0, TAU, 0.74, 1.0, 0.003, 12, 3, MB.C("c8b4b4"), MB.LEATHER)   # soft muzzle
			for s: float in [-1.0, 1.0]:
				hl.dot(h, 0.88, PI * 0.5 + s * 0.6, 0.0105, 0.008, INK, 0.007, 6)
				if not bare:
					_ear(h, Vector3(s * 0.082, 0.035, 0.0), Vector3(-0.2, 0, -s * 1.85), 0.03, 0.088, hide.darkened(0.1), MB.C("d8a8a0"))
				var at_ := h.mark()
				var hc := MB.C("4a4038")
				_limb(h, [Vector3(s * 0.05, 0.072, 0.012), Vector3(s * 0.115, 0.092, -0.005), Vector3(s * 0.178, 0.12, -0.04), Vector3(s * 0.2, 0.17, -0.09), Vector3(s * 0.168, 0.212, -0.128)], [0.03, 0.028, 0.0235, 0.016, 0.002], [hc.lightened(0.25), hc.lightened(0.1), hc, hc.darkened(0.1), hc.darkened(0.2)], MB.CLAY, 7)
				h.pattern(at_, 0.6)   # the rings of its years
			_eyes(h, hl, 0.47, 0.92, 0.0195, Color(0.13, 0.08, 0.06), Color(0.83, 0.77, 0.74))
			from = h.mark()
			_ball(h, 0.04, 0, 0.1, 0.012, hide.darkened(0.3), MB.HAIR, Vector3(1.1, 0.5, 1.0), 7, 4)   # tuft
			Coat.lay(h, from, 1.6)
			h.torus(0.013, 0.0035, 0, -0.058, 0.196, GOLD, MB.GOLD, 8, 3, Vector3(PI * 0.5, 0, 0))   # nose ring
			_limb(t, [Vector3(0, 0, 0.01), Vector3(0, -0.02, -0.022), Vector3(0.006, -0.1, -0.036), Vector3(0.008, -0.145, -0.034), Vector3(0.008, -0.17, -0.034), Vector3(0.008, -0.2, -0.03)], [0.014, 0.0135, 0.0085, 0.009, 0.018, 0.002], [hide, hide, hide, INK, INK, INK], MB.FUR, 6)
			_limb(f, [Vector3(0, 0.05, 0), Vector3(0, 0, 0), Vector3(0, -0.075, 0.002), Vector3(0, -0.09, 0.004), Vector3(0, -0.13, 0)], [0.035, 0.05, 0.035, 0.037, 0.031], [hide, hide, hide, hide, pale], MB.FUR, 7)
			_limb(k, [Vector3(0, 0.05, 0.01), Vector3(0, 0, 0.012), Vector3(0, -0.055, 0.01), Vector3(0, -0.09, -0.014), Vector3(0, -0.13, 0)], [0.035, 0.054, 0.04, 0.032, 0.031], [hide, hide, hide, hide, pale], MB.FUR, 7)
			for m: MB in [f, k]:
				_limb(m, [Vector3(0, -0.125, 0), Vector3(0, -0.148, 0.004), Vector3(0, -0.17, 0.01)], [0.033, 0.039, 0.043], INK.lightened(0.1), MB.CLAY, 7)
				_ball(m, 0.036, 0, -0.17, 0.012, INK, MB.COL, Vector3(1, 0.05, 1), 5, 2)
		"ayam":
			# junglefowl cock: golden hackle, russet back, green-black breast and plumes
			var bl := Loft.new([[0.1, -0.078, 0.003, 0.003], [0.096, -0.066, 0.022, 0.024], [0.086, -0.03, 0.042, 0.04], [0.084, 0.01, 0.044, 0.044], [0.092, 0.042, 0.032, 0.034], [0.1, 0.058, 0.003, 0.003]])
			from = b.mark()
			bl.skin(b, 8, 6, MB.C("c0441e"), MB.FEATHER, MB.C("1f4a3c"))
			b.pattern(from, 1.5)
			for s: float in [-1.0, 1.0]:   # folded wings
				_turn(b, Vector3(s * 0.042, 0.092, -0.006), Vector3(0.12, 0, s * 0.12))
				from = b.mark()
				_ball(b, 0.034, 0, 0, 0, MB.C("e07a24"), MB.FEATHER, Vector3(0.32, 0.72, 1.15), 6, 4)
				Coat.lay(b, from, 2.2)
				from = b.mark()
				_ball(b, 0.022, s * 0.004, -0.008, -0.02, MB.C("1f5a4a"), MB.FEATHER, Vector3(0.4, 0.5, 1.2), 4, 3)
				Coat.lay(b, from, 2.2)
				b.reset()
			from = h.mark()
			_limb(h, [Vector3(0, -0.02, -0.014), Vector3(0, 0.012, 0.0), Vector3(0, 0.048, 0.01), Vector3(0, 0.062, 0.012)], [0.034, 0.03, 0.019, 0.012], [MB.C("e8902a"), MB.C("f4b03a"), MB.C("f0982c"), MB.C("e07a24")], MB.FEATHER, 7)
			h.pattern(from, 1.8)
			_ball(h, 0.0215, 0, 0.068, 0.016, MB.C("dc4a28"), MB.LEATHER, Vector3(0.9, 1, 1.05), 6, 4)
			_limb(h, [Vector3(0, 0.068, 0.034), Vector3(0, 0.064, 0.056)], [0.0095, 0.0012], MB.C("f4cc4a"), MB.COL, 4)
			for s: float in [-1.0, 1.0]:
				_ball(h, 0.0062, s * 0.0175, 0.073, 0.024, INK, MB.GLAZE, Vector3.ONE, 5, 3)
				_ball(h, 0.0085, s * 0.008, 0.046, 0.034, MB.C("e02820"), MB.COL, Vector3(0.6, 1.3, 0.8), 4, 3)
			h.extrude(PackedVector2Array([Vector2(-0.022, 0), Vector2(0.02, 0), Vector2(0.022, 0.018), Vector2(0.006, 0.03), Vector2(-0.014, 0.026), Vector2(-0.028, 0.012)]), 0.007, 0, 0.082, 0.01, MB.C("e82a20"), MB.COL, Vector3(0, -PI * 0.5, 0))
			for j in 5:   # arching sickle feathers
				var s := (j - 2) * 0.5
				var hi := 0.075 - absf(s) * 0.022
				_limb(t, [Vector3(s * 0.008, -0.012, 0.012), Vector3(s * 0.018, hi * 0.75, -0.018), Vector3(s * 0.026, hi, -0.052), Vector3(s * 0.032, hi * 0.55, -0.088)], [0.008, 0.011, 0.0095, 0.001], MB.C("1f6a54") if j % 2 == 0 else MB.C("26405a"), MB.FEATHER, 4)
			t.pattern(0, 1.6, false, true)
			var shank := MB.C("eab840")
			_limb(f, [Vector3(0, 0.012, 0), Vector3(0, -0.018, -0.002), Vector3(0, -0.02, -0.002), Vector3(0, -0.058, 0)], [0.016, 0.012, 0.0055, 0.005], [MB.C("1f4a3c"), MB.C("1f4a3c"), shank, shank], MB.FEATHER, 5)
			f.pattern(0, 2.0, false, true)
			for j in 3:
				_limb(f, [Vector3(0, -0.057, 0), Vector3(sin((j - 1) * 0.6) * 0.024, -0.059, cos((j - 1) * 0.6) * 0.024)], [0.0048, 0.002], shank, MB.COL, 3)
	var d := {"body": b.build(), "head": h.build(), "tail": t.build(), "front": f.build(), "back": k.build()}
	_cache[key] = d
	return d

## One ear of the buffalo by itself (side -1 or 1), growing from the origin: hung on the bare head at KERBAU_EAR.
const KERBAU_EAR := Vector3(0.082, 0.035, 0.0)
static func kerbau_ear(side: float) -> ArrayMesh:
	var key := "animal:kerbau:ear%d" % int(side)
	if not _cache.has(key):
		var e := MB.new()
		_ear(e, Vector3.ZERO, Vector3(-0.2, 0, -side * 1.85), 0.03, 0.088, MB.C("625b60").darkened(0.1), MB.C("d8a8a0"))
		_cache[key] = {"ear": e.build()}
	return _cache[key]["ear"]

## Build an animal: children are the body, then the legs (front pair, hind pair; birds only one pair), head, tail.
static func make_animal(kind: String, bare := false) -> Node3D:
	var sp: Dictionary = ANIMALS[kind]
	var m := _animal_meshes(kind, bare)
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
	root.set_meta(&"shade_size", Vector2(sp["shade"][0], sp["shade"][1]))   # how wide and how long the soft shade under it is, against a person's (Soles)
	root.add_to_group(&"afoot")
	return root

## Gait and idling of an animal; moving is its speed (0 = standing).
static func pose_animal(n: Node3D, moving: float, t: float) -> void:
	var bs: Beast = n.get_meta("beast")
	var sp: Dictionary = ANIMALS[bs.kind]
	# Integrate cadence rather than multiplying the current speed by the
	# entire clock. The exact exponential keeps the same gait at 30/60/120 Hz.
	var base := 13.0 if bs.kind == "ayam" else 7.0
	if bs.last < 0.0 or t < bs.last or t - bs.last > 0.5:
		bs.mv = moving
		bs.phase = fposmod(t * (base + minf(moving, 3.0) * 3.0), TAU)
	else:
		var dt := t - bs.last
		var decay := exp(-7.0 * dt)
		var speed := minf(moving, 3.0)
		var distance := speed * dt + (minf(bs.mv, 3.0) - speed) * (1.0 - decay) / 7.0
		bs.phase = fposmod(bs.phase + base * dt + 3.0 * distance, TAU)
		bs.mv = lerpf(moving, bs.mv, decay)
	bs.last = t
	var go := minf(1.0, bs.mv * 1.4)
	var gallop := smoothstep(1.3, 2.2, bs.mv) if bs.kind != "ayam" else 0.0
	var ph := bs.phase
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
