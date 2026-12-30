class_name ModelsBorneo
extends RefCounted
## Buildings of Malaysian Borneo: the Kadazan-Dusun harvest hall and rice-wine house (Sabah),
## the Iban Gawai ground with its hornbill pole and the longhouse (Sarawak).
## Kadazan-Dusun colours: black with gold and red. Iban colours: deep red, black, cream, yellow accents.

const RED := Color(0.74, 0.14, 0.1)
const DEEP := Color(0.45, 0.09, 0.08)     # pua kumbu red-brown
const BLACK := Color(0.11, 0.09, 0.09)
const CREAM := Color(0.95, 0.88, 0.72)
const YELLOW := Color(0.97, 0.7, 0.12)
const GOLD := Color(0.93, 0.76, 0.2)
const BRONZE := Color(0.82, 0.58, 0.24)
const BAMBOO := Color(0.76, 0.6, 0.33)
const MATC := Color(0.74, 0.55, 0.3)      # pandan and rattan mats
const GREENB := Color(0.62, 0.68, 0.34)   # young bamboo
const BELIAN := Color(0.27, 0.19, 0.14)   # ironwood
const EARTHJ := Color(0.42, 0.22, 0.12)   # brown jar glaze
const RICE := Color(0.88, 0.63, 0.22)     # ripe rice
const LAMP := Color(0.94, 0.52, 0.18)
const PACKED := Color(0.63, 0.49, 0.32)   # beaten earth

# ---------- drawing helpers ----------

## Points of a spiral in a plane: radius r0 -> r1 while turning `turns` from angle a0 (in turns).
static func _sp(c: Vector2, r0: float, r1: float, a0: float, turns: float, n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in n + 1:
		var t := float(k) / n
		var a := (a0 + turns * t) * TAU
		out.append(c + Vector2(cos(a), sin(a)) * lerpf(r0, r1, t))
	return out

static func _to3(p: PackedVector2Array, z: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for q in p:
		out.append(Vector3(q.x, q.y, z))
	return out

## Carved tendril: a tapering tube that follows a 2D curve in the plane z.
static func _tendril(b: MB, p: PackedVector2Array, z: float, r0: float, r1: float, col: Color, mat := MB.COL, seg := 4) -> void:
	b.tube(_to3(p, z), r0, col, mat, seg, r1, 0.25, true)

## Painted line: a flat tapering ribbon lying in the plane z and facing sgn * z.
static func _rib(b: MB, p: PackedVector2Array, w0: float, w1: float, z: float, col: Color, sgn := 1.0, mat := MB.COL) -> void:
	var s := b._buf(mat)
	var i0 := s.v.size()
	var nn := (b.base.basis * Vector3(0, 0, sgn)).normalized()
	var n := p.size()
	for k in n:
		var d := (p[mini(k + 1, n - 1)] - p[maxi(k - 1, 0)]).normalized()
		var o := Vector2(-d.y, d.x) * lerpf(w0, w1, float(k) / (n - 1)) * 0.5
		for q: Vector2 in [p[k] - o, p[k] + o]:
			s.v.append(b.base * Vector3(q.x, q.y, z)); s.n.append(nn); s.c.append(b._shaded(col, 1.0))
			s.uv.append(q); s.uv2.append(Vector2(mat, 0))
	for k in n - 1:
		b._face(s, i0 + k * 2, i0 + k * 2 + 1, i0 + k * 2 + 3)
		b._face(s, i0 + k * 2, i0 + k * 2 + 3, i0 + k * 2 + 2)

## Painted diamond facing +z, centred on (x, y).
static func _dia(b: MB, x: float, y: float, z: float, w: float, h: float, col: Color, mat := MB.COL) -> void:
	Models._w_poly(b, PackedVector3Array([Vector3(x - w * 0.5, y, z), Vector3(x, y - h * 0.5, z), Vector3(x + w * 0.5, y, z), Vector3(x, y + h * 0.5, z)]), col, mat, Vector3(0, 0, 1))

## Rounded carved body: oval rings along a 2D spine. Every band between two rings has its own flat paint colour.
static func _swell(b: MB, spine: PackedVector2Array, rad: PackedVector2Array, cols: Array, seg := 8, mat := MB.COL) -> void:
	var s := b.solid
	var n := spine.size()
	for k in n - 1:
		var i0 := s.v.size()
		for e in 2:
			var j := k + e
			var t := (spine[mini(j + 1, n - 1)] - spine[maxi(j - 1, 0)]).normalized()
			var u := Vector2(-t.y, t.x)
			var r := rad[j]
			for q in seg + 1:
				var a := TAU * q / seg
				var o := Vector3(u.x * cos(a) * r.x, u.y * cos(a) * r.x, sin(a) * r.y)
				var nn := Vector3(u.x * cos(a) * r.y, u.y * cos(a) * r.y, sin(a) * r.x)
				s.v.append(b.base * (Vector3(spine[j].x, spine[j].y, 0) + o))
				s.n.append((b.base.basis * nn).normalized())
				s.c.append(b._shaded(cols[k % cols.size()], 0.82 + 0.18 * cos(a) * signf(u.y + 0.001)))
				s.uv.append(Vector2(float(q) / seg, j * 0.1)); s.uv2.append(Vector2(mat, 0))
		for q in seg:
			b._face(s, i0 + q, i0 + q + seg + 2, i0 + q + 1)
			b._face(s, i0 + q, i0 + q + seg + 1, i0 + q + seg + 2)

## Frame whose +y axis points along d; returns the old base.
static func _aim(b: MB, p: Vector3, d: Vector3) -> Transform3D:
	var old := b.base
	var y := d.normalized()
	var x := y.cross(Vector3.BACK if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	b.base = old * Transform3D(Basis(x, y, x.cross(y)), p)
	return old

# ---------- the rhinoceros hornbill (kenyalang) ----------

## Carved and painted hornbill effigy in the current frame: it looks along +x and stands on y = 0; about 1.7 long and 1 high.
## vis = +1 when the side toward +z is the one the camera sees, -1 for the other. lod 0 small finial, 1 festival carving, 2 the masterpiece.
static func _hornbill(b: MB, lod: int, vis := 1.0) -> void:
	var seg := 6 if lod == 0 else 8
	# body, breast, neck and head
	_swell(b, PackedVector2Array([Vector2(-0.3, 0.24), Vector2(-0.18, 0.225), Vector2(-0.04, 0.22), Vector2(0.09, 0.245), Vector2(0.175, 0.33), Vector2(0.2, 0.42), Vector2(0.225, 0.49), Vector2(0.285, 0.545), Vector2(0.36, 0.55)]),
		PackedVector2Array([Vector2(0.05, 0.055), Vector2(0.105, 0.095), Vector2(0.14, 0.112), Vector2(0.135, 0.106), Vector2(0.1, 0.084), Vector2(0.075, 0.066), Vector2(0.076, 0.064), Vector2(0.082, 0.064), Vector2(0.066, 0.046)]),
		[CREAM, BLACK, BLACK, RED, YELLOW, BLACK, BLACK, RED], seg, MB.WOOD)
	# long curved bill
	_swell(b, PackedVector2Array([Vector2(0.34, 0.535), Vector2(0.46, 0.55), Vector2(0.58, 0.525), Vector2(0.69, 0.46), Vector2(0.765, 0.36)]),
		PackedVector2Array([Vector2(0.064, 0.044), Vector2(0.062, 0.04), Vector2(0.05, 0.034), Vector2(0.032, 0.023), Vector2(0.002, 0.002)]),
		[CREAM, YELLOW, YELLOW, RED], 6, MB.WOOD)
	# the great casque, sweeping up from the brow and curling back on itself
	var cq := PackedVector2Array([Vector2(0.22, 0.6), Vector2(0.33, 0.655), Vector2(0.47, 0.67), Vector2(0.61, 0.7)])
	cq.append_array(_sp(Vector2(0.6, 0.86), 0.165, 0.035, -0.16, 1.15, 9 if lod > 0 else 6))
	var cr := PackedVector2Array()
	for k in cq.size():
		var t := float(k) / (cq.size() - 1)
		cr.append(Vector2(lerpf(0.066, 0.015, pow(t, 0.8)), lerpf(0.054, 0.017, t)))
	cr[0] = Vector2(0.02, 0.025)
	_swell(b, cq, cr, [RED, RED, YELLOW, RED, RED, YELLOW, RED, RED, YELLOW, RED, RED, YELLOW, RED], 6, MB.WOOD)
	if lod > 0:
		_rib(b, PackedVector2Array([Vector2(0.36, 0.548), Vector2(0.47, 0.556), Vector2(0.58, 0.528), Vector2(0.7, 0.45)]), 0.012, 0.004, vis * 0.045, BLACK, vis, MB.WOOD)
	# eye
	var ez := vis * 0.067
	Models._w_disc(b, Vector3(0.292, 0.565, ez), Vector3(0, 0, vis), 0.032, CREAM, MB.WOOD, 8)
	Models._w_disc(b, Vector3(0.294, 0.565, ez + vis * 0.005), Vector3(0, 0, vis), 0.021, RED if lod > 0 else BLACK, MB.WOOD, 8)
	if lod > 0:
		Models._w_disc(b, Vector3(0.296, 0.565, ez + vis * 0.01), Vector3(0, 0, vis), 0.011, BLACK, MB.WOOD, 6)
	# folded wings with painted feathers
	for s: float in [-1.0, 1.0]:
		var z := s * 0.112
		b.extrude(PackedVector2Array([Vector2(0.14, 0.27), Vector2(0.125, 0.345), Vector2(0.03, 0.375), Vector2(-0.12, 0.35), Vector2(-0.32, 0.27), Vector2(-0.44, 0.17), Vector2(-0.3, 0.165), Vector2(-0.08, 0.175), Vector2(0.07, 0.2)]), 0.03, 0, 0, z, BLACK, MB.WOOD, Vector3.ZERO, 0.1)
		if s != vis:
			continue
		var zf := z + s * 0.021
		for f in 3:   # long flight feathers
			_rib(b, PackedVector2Array([Vector2(-0.02 - f * 0.01, 0.335 - f * 0.05), Vector2(-0.16, 0.308 - f * 0.045), Vector2(-0.29 + f * 0.01, 0.25 - f * 0.03), Vector2(-0.39 + f * 0.03, 0.185 - f * 0.005)]), 0.03, 0.01, zf, [RED, YELLOW, CREAM][f], s, MB.WOOD)
		if lod > 0:   # curl painted on the shoulder
			_rib(b, _sp(Vector2(0.055, 0.28), 0.07, 0.015, 0.4, -1.4, 10), 0.022, 0.012, zf, YELLOW, s, MB.WOOD)
			Models._w_disc(b, Vector3(0.055, 0.28, zf + s * 0.003), Vector3(0, 0, s), 0.018, RED, MB.WOOD, 6)
	# long tail: white with the black band, rising into a scroll
	_swell(b, PackedVector2Array([Vector2(-0.26, 0.245), Vector2(-0.4, 0.27), Vector2(-0.54, 0.32), Vector2(-0.66, 0.39), Vector2(-0.76, 0.48), Vector2(-0.82, 0.59)]),
		PackedVector2Array([Vector2(0.045, 0.055), Vector2(0.05, 0.07), Vector2(0.05, 0.075), Vector2(0.046, 0.068), Vector2(0.04, 0.05), Vector2(0.026, 0.03)]),
		[CREAM, CREAM, BLACK, CREAM, RED], 6, MB.WOOD)
	var tip := PackedVector2Array([Vector2(-0.8, 0.55), Vector2(-0.84, 0.66)])
	tip.append_array(_sp(Vector2(-0.73, 0.71), 0.115, 0.02, 0.47, -1.2, 9 if lod > 0 else 6))
	_tendril(b, tip, 0, 0.03, 0.012, RED, MB.WOOD)
	# crest feathers behind the head
	var cs := PackedVector2Array([Vector2(0.2, 0.52), Vector2(0.12, 0.58)])
	cs.append_array(_sp(Vector2(0.09, 0.65), 0.06, 0.015, -0.2, 1.0, 6))
	_tendril(b, cs, 0, 0.018, 0.007, YELLOW, MB.WOOD)
	if lod > 0:
		# swirling tendrils that the carver frees from the same block of wood
		var c2 := PackedVector2Array([Vector2(-0.62, 0.35), Vector2(-0.74, 0.32), Vector2(-0.86, 0.33)])
		c2.append_array(_sp(Vector2(-0.9, 0.42), 0.09, 0.018, -0.2, 1.05, 8))
		_tendril(b, c2, 0, 0.025, 0.01, YELLOW, MB.WOOD)
		var c3 := PackedVector2Array([Vector2(-0.44, 0.29), Vector2(-0.5, 0.37)])
		c3.append_array(_sp(Vector2(-0.43, 0.43), 0.075, 0.016, 0.45, -1.1, 8))
		_tendril(b, c3, 0, 0.023, 0.01, RED, MB.WOOD)
		var c4 := PackedVector2Array([Vector2(0.06, 0.08), Vector2(0.22, 0.05), Vector2(0.38, 0.08)])
		c4.append_array(_sp(Vector2(0.38, 0.19), 0.11, 0.02, -0.18, 1.1, 9))
		_tendril(b, c4, 0, 0.03, 0.011, YELLOW, MB.WOOD)
		var c5 := PackedVector2Array([Vector2(-0.06, 0.08), Vector2(-0.24, 0.04), Vector2(-0.4, 0.05)])
		c5.append_array(_sp(Vector2(-0.42, 0.135), 0.085, 0.018, -0.25, -1.05, 9))
		_tendril(b, c5, 0, 0.03, 0.011, RED, MB.WOOD)
	if lod > 1:
		var c6 := PackedVector2Array([Vector2(-0.2, 0.33), Vector2(-0.25, 0.42)])
		c6.append_array(_sp(Vector2(-0.17, 0.48), 0.085, 0.016, 0.47, -1.15, 8))
		_tendril(b, c6, 0, 0.023, 0.01, YELLOW, MB.WOOD)
		var c7 := PackedVector2Array([Vector2(-0.02, 0.36), Vector2(-0.06, 0.45)])
		c7.append_array(_sp(Vector2(0.0, 0.5), 0.065, 0.014, 0.47, -1.1, 7))
		_tendril(b, c7, 0, 0.018, 0.008, RED, MB.WOOD)
		var c8 := PackedVector2Array([Vector2(-0.8, 0.52), Vector2(-0.9, 0.55), Vector2(-0.98, 0.62)])
		c8.append_array(_sp(Vector2(-0.95, 0.7), 0.075, 0.014, -0.35, -1.1, 8))
		_tendril(b, c8, 0, 0.017, 0.007, CREAM, MB.WOOD)
		# small painted heart in every big scroll
		for q: Vector2 in [Vector2(0.38, 0.19), Vector2(-0.42, 0.135), Vector2(-0.73, 0.71), Vector2(0.6, 0.86)]:
			b.sph(0.024, q.x, q.y, 0, GOLD, MB.GOLD, Vector3.ONE, 6, 4)
	# feet and the carved block it stands on
	for x: float in [-0.05, 0.05]:
		b.box(0.05, 0.13, 0.09, x, 0.03, 0, YELLOW if lod > 0 else BLACK, MB.WOOD)
	b.box(0.26, 0.05, 0.17, 0, 0, 0, RED, MB.WOOD)
	b.box(0.29, 0.018, 0.19, 0, 0.045, 0, YELLOW, MB.WOOD)

# ---------- ornament ----------

## Painted Iban scrollwork in the current frame (facing +z), centred on x, standing on y: mirrored curls around a stem.
static func _scroll(b: MB, x: float, y: float, z: float, w: float, h: float, c1: Color, c2: Color, tiers := 1) -> void:
	for t in tiers:
		var yy := y + h * t / tiers
		var hh := h / tiers
		var ww := w * (1.0 - 0.45 * t / maxf(1.0, tiers))
		for s: float in [-1.0, 1.0]:
			var r := minf(ww * 0.2, hh * 0.34)
			var p := PackedVector2Array([Vector2(x + s * ww * 0.02, yy), Vector2(x + s * ww * 0.12, yy + hh * 0.12)])
			for q in _sp(Vector2(s * ww * 0.26, yy + hh * 0.42), r, r * 0.16, -0.25 if s > 0.0 else 0.75, s * 1.3, 8):
				p.append(Vector2(x + q.x, q.y))
			_rib(b, p, hh * 0.13, hh * 0.05, z, c1, 1.0, MB.WOOD)
			var p2 := PackedVector2Array([Vector2(x + s * ww * 0.02, yy + hh * 0.44), Vector2(x + s * ww * 0.035, yy + hh * 0.66)])
			for q in _sp(Vector2(s * ww * 0.15, yy + hh * 0.82), r * 0.6, r * 0.12, 0.5 if s > 0.0 else 0.0, -s * 1.1, 6):
				p2.append(Vector2(x + q.x, q.y))
			_rib(b, p2, hh * 0.09, hh * 0.035, z + 0.002, c2, 1.0, MB.WOOD)
		_dia(b, x, yy + hh * 0.4, z + 0.003, ww * 0.09, hh * 0.3, c2, MB.WOOD)

## Kadazan-Dusun trim board (facing +z, centred on x): black with gold edges and a row of gold and red diamonds.
static func _frieze(b: MB, ln: float, h: float, x: float, y: float, z: float, rich := true) -> void:
	Models._h_card(b, ln, h, x, y, z, BLACK, MB.WOOD, 1.0, 0.0)
	for q: Array in [[0.0, GOLD], [0.84, RED if rich else GOLD]]:
		Models._h_card(b, ln, h * 0.16, x, y + h * float(q[0]), z + 0.003, q[1], MB.WOOD, 1.0, 0.0)
	var n := maxi(2, int(round(ln / (h * 1.15))))
	for k in n:
		_dia(b, x - ln * 0.5 + ln * (k + 0.5) / n, y + h * 0.5, z + 0.003, h * 0.62, h * 0.5, GOLD if k % 2 == 0 else RED, MB.WOOD)

## Pua kumbu: the sacred ikat blanket of the Iban, hung from its top edge at y (facing +z in the current frame).
static func _pua(b: MB, w: float, h: float, x: float, y: float, z: float, k := 0) -> void:
	b.sway = 0.12
	var base_c: Color = [DEEP, Color(0.52, 0.13, 0.09), Color(0.38, 0.08, 0.09)][k % 3]
	Models._h_card(b, w, h, x, y - h, z, base_c, MB.CLOTH, 1.4)
	for s: float in [-1.0, 1.0]:   # striped selvedges
		Models._h_card(b, w * 0.07, h, x + s * w * 0.465, y - h, z + 0.004, BLACK, MB.COTTON)
		Models._h_card(b, w * 0.035, h, x + s * w * 0.4, y - h, z + 0.004, YELLOW if k % 2 == 0 else CREAM, MB.COTTON)
	# ikat figures: a ladder of diamonds with hooked arms
	var n := maxi(2, int(round(h / (w * 0.62))))
	for q in n:
		var yy := y - h + h * (q + 0.5) / n
		var hh := h / n
		_dia(b, x, yy, z + 0.004, w * 0.62, hh * 0.92, CREAM, MB.COTTON)
		_dia(b, x, yy, z + 0.007, w * 0.47, hh * 0.7, base_c.darkened(0.15), MB.COTTON)
		_dia(b, x, yy, z + 0.01, w * 0.26, hh * 0.4, CREAM if k % 2 == 1 else YELLOW, MB.COTTON)
		_dia(b, x, yy, z + 0.013, w * 0.12, hh * 0.19, RED, MB.COTTON)
	Models._h_card(b, w, h * 0.035, x, y - h * 0.035, z + 0.016, BLACK, MB.COTTON)
	Models._h_card(b, w * 0.96, 0.02, x, y - h - 0.018, z, CREAM, MB.COTTON)
	b.sway = 0.0

## Terabai: tall painted war shield with pointed ends, standing on y and facing +z.
static func _terabai(b: MB, x: float, y: float, z: float, h: float, k := 0) -> void:
	var w := h * 0.36
	var c: Color = [CREAM, RED, YELLOW][k % 3]
	var c1: Color = [RED, CREAM, BLACK][k % 3]
	var c2: Color = [BLACK, YELLOW, RED][k % 3]
	var ol := PackedVector2Array([Vector2(0, 0), Vector2(w * 0.5, h * 0.2), Vector2(w * 0.5, h * 0.8), Vector2(0, h), Vector2(-w * 0.5, h * 0.8), Vector2(-w * 0.5, h * 0.2)])
	b.extrude(ol, 0.022, x, y, z, BLACK, MB.WOOD)
	var inn := PackedVector3Array()
	for p in ol:
		inn.append(Vector3(x + p.x * 0.86, y + h * 0.5 + (p.y - h * 0.5) * 0.92, z + 0.015))
	Models._w_poly(b, inn, c, MB.WOOD, Vector3(0, 0, 1))
	_scroll(b, x, y + h * 0.52, z + 0.019, w * 1.02, h * 0.34, c1, c2)
	for s: float in [-1.0, 1.0]:   # the lower scrolls hang the other way up
		var p := PackedVector2Array([Vector2(x, y + h * 0.46)])
		for q in _sp(Vector2(s * w * 0.24, h * 0.33), w * 0.18, w * 0.03, 0.25, -s * 1.3, 9):
			p.append(Vector2(x + q.x, y + q.y))
		_rib(b, p, h * 0.042, h * 0.016, z + 0.019, c1, 1.0, MB.WOOD)
	_dia(b, x, y + h * 0.17, z + 0.02, w * 0.3, h * 0.14, c2, MB.WOOD)
	_dia(b, x, y + h * 0.88, z + 0.02, w * 0.24, h * 0.1, c2, MB.WOOD)
	b.box(w * 0.92, h * 0.02, 0.01, x, y + h * 0.48, z + 0.017, c2, MB.WOOD)

## Parang ilang in its carved sheath, hanging point down from (x, y), with a dyed tassel at the hilt.
static func _parang(b: MB, x: float, y: float, z: float, h: float) -> void:
	b.tube(PackedVector3Array([Vector3(x, y, z), Vector3(x + h * 0.02, y - h * 0.5, z), Vector3(x + h * 0.12, y - h, z)]), h * 0.055, DEEP, MB.WOOD, 4, h * 0.03)
	b.tube(PackedVector3Array([Vector3(x, y, z), Vector3(x, y + h * 0.16, z), Vector3(x - h * 0.13, y + h * 0.24, z)]), h * 0.04, CREAM, MB.WOOD, 4, h * 0.03)
	b.box(h * 0.13, h * 0.04, h * 0.13, x + h * 0.01, y - h * 0.24, z, YELLOW, MB.WOOD)
	b.cyl(h * 0.02, h * 0.07, h * 0.2, x - h * 0.11, y + h * 0.04, z, RED, MB.WOOD, 5)

## Heirloom tajau jar about 0.3 * s high. cap: 0 open, 1 sealed with red cloth, 2 wooden lid, 3 leaf seal. fine adds a dragon coiled round it.
static func _tajau(b: MB, x: float, y: float, z: float, s: float, col := EARTHJ, cap := 1, fine := false) -> void:
	var seg := 9 if s > 1.05 else (7 if s > 0.7 else 6)
	b.lathe(PackedVector2Array([Vector2(0.058, 0) * s, Vector2(0.072, 0.03) * s, Vector2(0.114, 0.14) * s, Vector2(0.108, 0.205) * s, Vector2(0.062, 0.26) * s, Vector2(0.074, 0.292) * s]), x, y, z, col, MB.GLAZE, seg)
	match cap:
		0:
			Models._w_disc(b, Vector3(x, y + 0.294 * s, z), Vector3.UP, 0.055 * s, BLACK, MB.COL, 7)
		1:
			b.lathe(PackedVector2Array([Vector2(0.096, -0.04) * s, Vector2(0.074, 0.012) * s, Vector2(0.0, 0.034) * s]), x, y + 0.285 * s, z, RED, MB.COTTON, 6, Vector3.ZERO, 0.4)
		2:
			b.cyl(0.076 * s, 0.084 * s, 0.022 * s, x, y + 0.292 * s, z, Models.WL, MB.WOOD, 6)
		3:
			b.cyl(0.03 * s, 0.092 * s, 0.05 * s, x, y + 0.268 * s, z, Color(0.5, 0.58, 0.26), MB.THATCH, 6)
	if fine:
		var p := PackedVector3Array()
		for k in 10:
			var a := PI * (0.95 - 1.45 * k / 9.0)
			var yy := (0.15 + 0.035 * sin(k * 1.7)) * s
			p.append(Vector3(x + cos(a) * 0.114 * s, y + yy, z + sin(a) * 0.114 * s))
		b.tube(p, 0.012 * s, Color(0.88, 0.66, 0.26), MB.GLAZE, 3, 0.005 * s)
		b.sph(0.02 * s, p[0].x, p[0].y, p[0].z, Color(0.88, 0.66, 0.26), MB.GLAZE, Vector3.ONE, 5, 3)
	elif s > 1.05:
		for a: float in [0.2, 1.4]:   # lugs on the shoulder
			b.box(0.03 * s, 0.03 * s, 0.022 * s, x + cos(a) * 0.1 * s, y + 0.2 * s, z + sin(a) * 0.1 * s, col.darkened(0.25), MB.GLAZE, Vector3(0, -a, 0))

## Row of bronze gongs hung on a carved frame, facing +z in the current frame; the biggest hangs on the left.
static func _gongs(b: MB, n: int, r: float, frame: Color, trim: Color, two := false) -> void:
	var gap := r * 2.15
	var ln := gap * n + r * 0.3
	var top := r * (5.6 if two else 3.4)
	for s: float in [-1.0, 1.0]:
		b.box(0.045, top, 0.045, s * ln * 0.5, 0, 0, frame, MB.WOOD)
		b.box(0.07, 0.045, 0.22, s * ln * 0.5, 0, 0, frame.darkened(0.2), MB.WOOD)
		b.box(0.058, 0.03, 0.058, s * ln * 0.5, top * 0.62, 0, trim, MB.WOOD)
		b.tube(PackedVector3Array([Vector3(s * ln * 0.45, top, 0), Vector3(s * (ln * 0.5 + 0.07), top + 0.01, 0), Vector3(s * (ln * 0.5 + 0.12), top + 0.08, 0), Vector3(s * (ln * 0.5 + 0.07), top + 0.12, 0)]), 0.022, frame, MB.WOOD, 4, 0.01)
	b.box(ln * 0.96, 0.05, 0.05, 0, top - 0.025, 0, frame, MB.WOOD)
	Models._h_card(b, ln * 0.9, 0.018, 0, top - 0.008, 0.03, trim, MB.WOOD)
	if two:
		b.box(ln * 0.96, 0.035, 0.04, 0, r * 2.75, 0, frame, MB.WOOD)
	for row in (2 if two else 1):
		var hy := (top - 0.03) if row == 0 else r * 2.75
		for k in n:
			var rr := r * lerpf(1.0, 0.74, float(k) / maxf(1.0, n - 1))
			var x := -ln * 0.5 + r * 0.15 + gap * (k + 0.5)
			var cy := hy - rr - r * 0.35
			b.lathe(PackedVector2Array([Vector2(rr, 0), Vector2(rr, 0.035), Vector2(rr * 0.84, 0.05)]), x, cy, -0.02, BRONZE, MB.GOLD, 11, Vector3(PI * 0.5, 0, 0), 0.0)
			Models._w_disc(b, Vector3(x, cy, 0.031), Vector3.BACK, rr * 0.8, BRONZE.darkened(0.4), MB.GOLD, 10)
			Models._w_disc(b, Vector3(x, cy, 0.034), Vector3.BACK, rr * 0.62, BRONZE, MB.GOLD, 10)
			b.sph(rr * 0.26, x, cy, 0.034, GOLD.lightened(0.15), MB.GOLD, Vector3(1, 1, 0.8), 7, 4)
			for s: float in [-1.0, 1.0]:
				b.box(0.008, r * 0.62, 0.008, x + s * rr * 0.5, cy + rr * 0.72, 0.0, RED, MB.ROPE)

## Notched-log ladder from the ground to a floor edge.
static func _notched(b: MB, foot: Vector3, top: Vector3, r: float, n: int, head := 0, col := Color(0.5, 0.36, 0.24)) -> void:
	var d := top - foot
	var ln := d.length()
	var old := _aim(b, foot, d)
	var p := PackedVector2Array()
	for k in n:
		p.append(Vector2(r * 0.72, ln * k / n + 0.004))
		p.append(Vector2(r * 1.12, ln * (k + 1) / n))
	b.lathe(p, 0, 0, 0, col, MB.WOOD, 6, Vector3.ZERO, 0.1)
	b.base = old
	for k in n:   # pale worn treads
		var q := foot.lerp(top, (k + 0.93) / n)
		var out := Vector3(-d.x, 0, -d.z).normalized() * r * 0.75
		b.box(r * 1.5, 0.016, r * 1.5, q.x + out.x, q.y - 0.004, q.z + out.z, Models.WL, MB.WOOD, Vector3(0, atan2(out.x, out.z), 0))
	if head > 0:   # the top is carved into a scroll that watches over the steps
		var f := Vector3(-d.x, 0, -d.z).normalized()
		var pts := PackedVector3Array()
		var cv := PackedVector2Array([Vector2(0, -0.04), Vector2(-0.03, 0.1)])
		cv.append_array(_sp(Vector2(0.075, 0.19), 0.1, 0.03, 0.45, -0.95, 8))
		for q in cv:
			pts.append(top + f * q.x + Vector3(0, q.y, 0))
		b.tube(pts, 0.036, RED if head > 1 else col.lightened(0.1), MB.WOOD if head > 1 else MB.WOOD, 5, 0.014)
		if head > 1:
			b.cyl(0.045, 0.045, 0.025, top.x, top.y + 0.04, top.z, YELLOW, MB.WOOD, 6)

## Wall of upright bamboo culms in the current frame, facing +z, with dark binding strips.
static func _culms(b: MB, ln: float, h: float, x: float, y: float, z: float, col: Color, pitch := 0.075) -> void:
	var s := b.solid
	var n := maxi(3, int(round(ln / pitch)))
	var w := ln / n
	for k in n:
		var c := col.lightened(0.14 * Models._w_h(k, 5)).darkened(0.16 * Models._w_h(k, 6))
		var x0 := x - ln * 0.5 + w * k
		var i0 := s.v.size()
		for q in 3:
			for e in 2:
				s.v.append(b.base * Vector3(x0 + w * q * 0.5, y + h * e, z + (0.024 if q == 1 else 0.0)))
				s.n.append((b.base.basis * Vector3(q - 1.0, 0, 0.9)).normalized())
				s.c.append(b._shaded(c, (0.82 + 0.18 * e) * (1.0 if q == 1 else 0.72)))
				s.uv.append(Vector2(x0 + w * q * 0.5, h * e)); s.uv2.append(Vector2(MB.BAMBOO, 0))
		for q in 2:
			b._face(s, i0 + q * 2, i0 + q * 2 + 2, i0 + q * 2 + 3)
			b._face(s, i0 + q * 2, i0 + q * 2 + 3, i0 + q * 2 + 1)
	for t: float in [0.2, 0.72]:
		Models._h_card(b, ln, 0.02, x, y + h * t, z + 0.028, Color(0.42, 0.28, 0.16), MB.WOOD)

## Gable peak: the two rafters cross and run on into the sky as long horns. The ridge runs along x (or z).
static func _horns(b: MB, x: float, y: float, z: float, ln: float, out: float, axis_z: bool, col: Color, tip: Color, wrap: Color) -> void:
	for s: float in [-1.0, 1.0]:
		var pts := PackedVector3Array()
		for q: Vector2 in [Vector2(-0.34, -0.36), Vector2(0.0, 0.0), Vector2(0.36, 0.5), Vector2(0.62, 1.0)]:
			var e := out * maxf(0.0, q.y) + 0.012 * s
			pts.append(Vector3(x + s * q.x * ln, y + q.y * ln, z + e) if axis_z else Vector3(x + e, y + q.y * ln, z + s * q.x * ln))
		b.tube(PackedVector3Array([pts[0], pts[1], pts[2]]), 0.026, col, MB.WOOD, 4, 0.02)
		b.tube(PackedVector3Array([pts[2], pts[3]]), 0.02, tip, MB.GOLD if tip == GOLD else MB.WOOD, 4, 0.006)
	b.box(0.075, 0.06, 0.075, x, y - 0.02, z, wrap, MB.COTTON)

## Tall bamboo festival pole: the tip bends over and carries long banded streamers. dir is the way it leans.
static func _penjor(b: MB, x: float, z: float, h: float, dir: Vector3, cols: Array, n := 3) -> void:
	var pts := PackedVector3Array()
	for k in 7:
		var t := k / 6.0
		pts.append(Vector3(x, h * (t - 0.24 * pow(t, 4.0)), z) + dir * h * 0.3 * pow(t, 3.2))
	b.tube(pts, 0.021, GREENB, MB.BAMBOO, 5, 0.007)
	for k in range(1, 5):
		b.cyl(0.024 - k * 0.002, 0.024 - k * 0.002, 0.012, pts[k].x, pts[k].y, pts[k].z, GREENB.darkened(0.4), MB.BAMBOO, 5)
	# streamers face the camera
	b.sway = 0.45
	for k in n:
		var p := pts[6 - k] if k < 2 else pts[5].lerp(pts[4], 0.6)
		var old := b.base
		var ln := h * (0.34 - 0.05 * k)
		var w := 0.075 - 0.008 * k
		for face: float in [PI * 0.25, PI * 1.25]:   # (cloth has two sides)
			Models._h_in(b, p.x, p.y, p.z, face)
			for q in 5:
				Models._h_card(b, w, ln / 5.0, 0, -ln * (q + 1) / 5.0, 0, cols[(q + k) % cols.size()], MB.COTTON)
			Models._h_tri(b, w * 1.3, -0.07, 0, -ln, 0, cols[k % cols.size()], MB.COTTON)
			b.base = old
	b.sway = 0.0

## Rice stalk with a heavy nodding ear.
static func _stalk(b: MB, x: float, y: float, z: float, h: float, a: float) -> void:
	var o := Vector3(cos(a), 0, sin(a)) * h
	b.tube(PackedVector3Array([Vector3(x, y, z), Vector3(x, y + h * 0.7, z) + o * 0.12, Vector3(x, y + h, z) + o * 0.3]), 0.007, Color(0.72, 0.68, 0.3), MB.THATCH, 3, -1.0, 0.2, false)
	b.tube(PackedVector3Array([Vector3(x, y + h, z) + o * 0.3, Vector3(x, y + h * 0.99, z) + o * 0.48, Vector3(x, y + h * 0.78, z) + o * 0.62]), 0.018, RICE, MB.THATCH, 4, 0.006)

## Beaten earth with a worn, uneven edge that darkens into the grass.
static func _ground(b: MB, x0: float, z0: float, x1: float, z1: float, col: Color) -> void:
	for layer in 2:
		var inset := 0.0 if layer == 0 else 0.07
		var pts := PackedVector3Array()
		for k in 20:
			var a := TAU * k / 20.0
			var c := Vector2(cos(a), sin(a))
			c = c / pow(pow(absf(c.x), 7.0) + pow(absf(c.y), 7.0), 1.0 / 7.0)   # rounded rectangle
			var j := 1.0 - 0.045 * Models._w_h(k, 31)
			pts.append(Vector3((x0 + x1) * 0.5 + c.x * j * ((x1 - x0) * 0.5 - inset), 0.011 + 0.008 * layer, (z0 + z1) * 0.5 + c.y * j * ((z1 - z0) * 0.5 - inset)))
		Models._w_poly(b, pts, col.darkened(0.24) if layer == 0 else col, MB.EARTH, Vector3.UP)

## Woven mat lying flat, with a coloured border.
static func _mat(b: MB, x: float, y: float, z: float, w: float, d: float, col: Color, edge: Color, ry := 0.0) -> void:
	b.box(w, 0.01, d, x, y, z, edge, MB.PANDAN, Vector3(0, ry, 0))
	b.box(w * 0.88, 0.008, d * 0.84, x, y + 0.006, z, col, MB.PANDAN, Vector3(0, ry, 0))

## Offering plate with little cakes and rice.
static func _plate(b: MB, x: float, y: float, z: float, r: float, k := 0) -> void:
	b.cyl(r, r * 0.6, 0.022, x, y, z, BRONZE if k % 2 == 0 else Color(0.93, 0.93, 0.92), MB.GOLD if k % 2 == 0 else MB.GLAZE, 8)
	b.cyl(0.004, r * 0.7, r * 0.75, x, y + 0.02, z, [CREAM, RICE, Color(0.5, 0.62, 0.28)][k % 3], MB.EARTH, 6)

## Posts under a raised floor: a grid of nx by nz between two corners.
static func _posts(b: MB, x0: float, x1: float, z0: float, z1: float, nx: int, nz: int, h: float, col: Color, r := 0.032) -> void:
	for i in nx:
		for j in nz:
			if j < nz - 1 and i < nx - 1 and i > 0 and j > 0:
				continue
			var x := lerpf(x0, x1, float(i) / (nx - 1))
			var z := lerpf(z0, z1, float(j) / (nz - 1))
			b.cyl(r, r * 1.12, h, x, 0, z, col, MB.WOOD, 6, Vector3.ZERO, 0.45)

## Lamp hanging in a woven bamboo shade.
static func _lamp(b: MB, x: float, y: float, z: float, s := 1.0) -> void:
	b.box(0.007, 0.07 * s, 0.007, x, y - 0.07 * s, z, BLACK)
	b.lathe(PackedVector2Array([Vector2(0.024, 0) * s, Vector2(0.048, 0.03) * s, Vector2(0.046, 0.075) * s, Vector2(0.026, 0.1) * s]), x, y - 0.165 * s, z, LAMP, MB.GLOW, 7, Vector3.ZERO, 0.0)
	b.cyl(0.012 * s, 0.062 * s, 0.035 * s, x, y - 0.085 * s, z, Color(0.6, 0.42, 0.22), MB.WEAVE, 7)

## Wakid: tall cylindrical back-basket of the Kadazan-Dusun, heaped with rice.
static func _wakid(b: MB, x: float, y: float, z: float, s := 1.0) -> void:
	b.cyl(0.085 * s, 0.062 * s, 0.24 * s, x, y, z, Color(0.8, 0.6, 0.33), MB.WEAVE, 8)
	b.cyl(0.09 * s, 0.09 * s, 0.022 * s, x, y + 0.225 * s, z, BLACK, MB.ROPE, 8)
	b.cyl(0.072 * s, 0.07 * s, 0.02 * s, x, y + 0.08 * s, z, RED, MB.ROPE, 8)
	b.sph(0.075 * s, x, y + 0.245 * s, z, RICE, MB.EARTH, Vector3(1, 0.5, 1), 7, 3)

## Sompoton: gourd mouth-organ with its raft of bamboo pipes, standing on y and facing the camera.
static func _sompoton(b: MB, x: float, y: float, z: float, s := 1.0) -> void:
	var old := Models._h_in(b, x, y, z, PI * 0.25)
	b.sph(0.055 * s, 0, 0.055 * s, 0, Color(0.86, 0.62, 0.28), MB.GLAZE, Vector3(1.15, 1, 1), 7, 5)
	b.tube(PackedVector3Array([Vector3(-0.04, 0.06, 0) * s, Vector3(-0.1, 0.085, 0) * s, Vector3(-0.14, 0.075, 0) * s]), 0.02 * s, Color(0.86, 0.62, 0.28), MB.WOOD, 4, 0.009 * s)
	for k in 4:
		b.box(0.018 * s, (0.3 - 0.045 * k) * s, 0.016 * s, (-0.012 + k * 0.021) * s, 0.09 * s, 0, BAMBOO.lightened(0.1 * (k % 2)), MB.BAMBOO)
	b.box(0.095 * s, 0.018 * s, 0.026 * s, 0.02 * s, 0.17 * s, 0, RED, MB.ROPE)
	b.base = old

## Wood fire under a big pot with a woven rice steamer on top.
static func _steamer(b: MB, x: float, z: float, s := 1.0) -> void:
	b.cyl(0.15 * s, 0.15 * s, 0.01, x, 0.014, z, Color(0.24, 0.21, 0.19), MB.EARTH, 8)
	for k in 3:
		var a := TAU * k / 3.0 + 0.4
		Models._w_bar(b, Vector3(x + cos(a) * 0.17 * s, 0.03, z + sin(a) * 0.17 * s), Vector3(x, 0.05, z), 0.02 * s, Models.W_BARK, 4, -1.0, MB.WOOD, true)
	Models._w_flame(b, x + 0.04 * s, 0.02, z + 0.04 * s, s)
	for k in 3:
		var a := TAU * k / 3.0 + 0.9
		b.cyl(0.03 * s, 0.045 * s, 0.13 * s, x + cos(a) * 0.105 * s, 0, z + sin(a) * 0.105 * s, Color(0.45, 0.42, 0.4), MB.DRESSED, 5)
	b.lathe(PackedVector2Array([Vector2(0.06, 0) * s, Vector2(0.125, 0.045) * s, Vector2(0.13, 0.09) * s, Vector2(0.1, 0.13) * s, Vector2(0.115, 0.145) * s]), x, 0.13 * s, z, Color(0.2, 0.18, 0.18), MB.GLAZE, 9)
	b.cyl(0.1 * s, 0.075 * s, 0.16 * s, x, 0.265 * s, z, Color(0.86, 0.68, 0.38), MB.WEAVE, 8)
	b.cyl(0.01 * s, 0.115 * s, 0.075 * s, x, 0.425 * s, z, Color(0.72, 0.52, 0.28), MB.WEAVE, 8)
	b.smoke(x, 0.48 * s, z, Smoke.STEAM, 0.8 * s)

# ---------- Kadazan-Dusun: the Kaamatan harvest hall ----------

## Thatch by level: weathered, fresh golden, then thick dressed thatch.
static func _thatch(lvl: int) -> Color:
	return [Color(0.62, 0.52, 0.35), Color(0.84, 0.66, 0.35), Color(0.78, 0.55, 0.27)][lvl - 1]

## Bamboo hall on posts with a steep thatched roof, ridge along x, front toward +z. Returns the eave height.
static func _kd_hall(b: MB, cx: float, cz: float, w: float, d: float, st: float, wh: float, rh: float, lvl: int, bays: int) -> float:
	var post := Models.WD if lvl < 3 else BLACK.lightened(0.05)
	var wall: Color = [BAMBOO.darkened(0.1), BAMBOO.lightened(0.05), Color(0.86, 0.66, 0.34)][lvl - 1]
	_posts(b, cx - w * 0.5 + 0.04, cx + w * 0.5 - 0.04, cz - d * 0.5 + 0.04, cz + d * 0.5 - 0.04, 2 + int(w / 0.55), 3, st, post)
	b.box(w + 0.08, 0.055, d + 0.08, cx, st, cz, Models.WM, MB.WOOD)
	var fy := st + 0.055
	b.box(w - 0.02, wh + 0.05, d - 0.02, cx, fy, cz, wall.darkened(0.3), MB.WEAVE)
	# front wall: bamboo culms, door in the middle, windows beside it
	var old := Models._h_in(b, cx, fy, cz + d * 0.5 - 0.01)
	_culms(b, w, wh, 0, 0, 0, wall)
	for i in bays + 1:
		b.box(0.05, wh, 0.05, -w * 0.5 + w * i / bays, 0, 0.02, post, MB.WOOD)
	for i in bays:
		var x := -w * 0.5 + w * (i + 0.5) / bays
		if i == bays >> 1:
			Models._door(b, x, 0, 0.03, minf(0.3, w / bays * 0.6), wh - 0.14, true, Models.WM if lvl < 3 else RED.darkened(0.2))
		else:
			Models._window(b, x, wh * 0.3, 0.03, minf(0.19, w / bays * 0.4), wh * 0.36, false, Models.WM if lvl < 3 else RED.darkened(0.2))
	if lvl >= 2:
		_frieze(b, w, 0.075, 0, wh - 0.03, 0.05, lvl >= 3)
	# end wall toward +x
	b.base = old * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(cx + w * 0.5 - 0.01, fy, cz))
	_culms(b, d, wh, 0, 0, 0, wall)
	for s: float in [-1.0, 1.0]:
		b.box(0.05, wh, 0.05, s * d * 0.5, 0, 0.02, post, MB.WOOD)
	if lvl >= 2 or d > 0.8:
		Models._window(b, 0, wh * 0.3, 0.03, 0.22, wh * 0.36, false, Models.WM if lvl < 3 else RED.darkened(0.2))
	if lvl >= 2:
		_frieze(b, d, 0.075, 0, wh - 0.03, 0.05, lvl >= 3)
	b.base = old
	# the steep roof
	var ey := fy + wh + 0.02
	_kd_roof(b, w + 0.34, rh, d + 0.36, cx, ey, cz, false, lvl)
	return ey

## Steep thatched gable with crossed horns and, from level 2, a painted gable in black, gold and red.
static func _kd_roof(b: MB, w: float, h: float, d: float, x: float, y: float, z: float, axis_z: bool, lvl: int, horn := 0.3) -> void:
	var trim: Color = [Models.WM, Models.WD, BLACK][lvl - 1]
	var o := {"mat": MB.THATCH, "curve": 0.16, "flare": 0.03, "fin": false, "vent": false, "fret": false, "inset": 0.13, "thick": 0.07, "trim": trim, "tmat": MB.WOOD if lvl >= 3 else MB.WOOD, "gable": [Models.WM, Models.WM.darkened(0.1), BLACK.lightened(0.03)][lvl - 1], "cap": [Models.THATCH_OLD, Color(0.58, 0.4, 0.2), BLACK][lvl - 1], "cmat": MB.THATCH if lvl < 3 else MB.WOOD, "capr": 0.042}
	Models._h_roof(b, w, h, d, x, y, z, _thatch(lvl), axis_z, 0.07, o)
	var hw := w * 0.5
	for s: float in [-1.0, 1.0]:
		var tip := GOLD if lvl >= 3 else trim
		var wr := RED if lvl >= 2 else Models.W_ROPE
		if axis_z:
			_horns(b, x, y + h + 0.05, z + s * (hw - 0.01), horn, s * horn * 0.18, true, trim, tip, wr)
		else:
			_horns(b, x + s * (hw - 0.01), y + h + 0.05, z, horn, s * horn * 0.18, false, trim, tip, wr)
	# painted gable
	var g := hw - 0.13 + 0.022
	var old := Models._h_in(b, x if axis_z else x + g, y, z + g if axis_z else z, 0.0 if axis_z else PI * 0.5)
	if lvl == 1:
		Models._h_tri(b, d * 0.5, h * 0.5, 0, h * 0.14, 0, BAMBOO.darkened(0.1), MB.WEAVE)
		b.box(d * 0.66, 0.03, 0.03, 0, h * 0.11, 0, Models.WD, MB.WOOD)
	else:
		_frieze(b, d * 0.72, h * 0.1, 0, h * 0.03, 0.0, true)
		Models._h_tri(b, d * 0.6, h * 0.6, 0, h * 0.14, 0, RED if lvl >= 3 else BLACK, MB.WOOD)
		Models._h_tri(b, d * 0.48, h * 0.48, 0, h * 0.165, 0.004, BLACK if lvl >= 3 else Color(0.6, 0.42, 0.22), MB.WOOD if lvl >= 3 else MB.WEAVE)
		_dia(b, 0, h * 0.34, 0.008, d * 0.17, h * 0.24, GOLD, MB.GOLD if lvl >= 3 else MB.WOOD)
		_dia(b, 0, h * 0.34, 0.012, d * 0.1, h * 0.14, RED, MB.WOOD)
		for s: float in [-1.0, 1.0]:
			_dia(b, s * d * 0.135, h * 0.235, 0.008, d * 0.08, h * 0.1, GOLD if lvl >= 3 else RED, MB.WOOD)
	b.base = old

## Kaamatan: the harvest-festival hall and ritual ground.
static func kaamatan(b: MB, lvl: int) -> void:
	var post := Models.WD if lvl < 3 else BLACK.lightened(0.05)
	var trim: Color = [Models.WL, RED, GOLD][lvl - 1]
	var streamers := [BLACK, GOLD, RED, GOLD]
	_ground(b, 0.06, 1.35, 2.94, 2.96, PACKED)
	var cx := 1.42
	var w: float = [1.6, 2.0, 2.3][lvl - 1]
	var d: float = [0.86, 0.96, 1.02][lvl - 1]
	var st: float = [0.32, 0.38, 0.42][lvl - 1]
	var wh: float = [0.42, 0.46, 0.5][lvl - 1]
	var rh: float = [0.8, 0.9, 0.9][lvl - 1]
	var cz := 0.2 + d * 0.5
	var ey := _kd_hall(b, cx, cz, w, d, st, wh, rh, lvl, 3 if lvl == 1 else 5)
	var zf := cz + d * 0.5
	var fy := st + 0.05
	# verandah
	var vd: float = [0.42, 0.48, 0.52][lvl - 1]
	Models._h_deck(b, cx, zf + vd * 0.5, w, vd, st, post)
	var gap := 0.24
	var rh2 := 0.17
	for s: float in [-1.0, 1.0]:
		Models._h_rail(b, cx + s * gap, zf + vd - 0.03, cx + s * (w * 0.5 - 0.03), zf + vd - 0.03, fy, rh2, post, Models.NOC if lvl < 3 else RED, 0.42)
	Models._h_rail(b, cx + w * 0.5 - 0.03, zf + vd - 0.03, cx + w * 0.5 - 0.03, zf + 0.05, fy, rh2, post, Models.NOC if lvl < 3 else RED, 0.42)
	_notched(b, Vector3(cx, 0, zf + vd + 0.26), Vector3(cx, fy + 0.02, zf + vd - 0.01), 0.055, 5, 0)
	if lvl >= 2:
		# entrance gable carried on two tall carved posts
		var pw := 0.72 if lvl == 2 else 0.84
		for s: float in [-1.0, 1.0]:
			var px := cx + s * (pw * 0.5 - 0.09)
			b.cyl(0.032, 0.036, wh + 0.02, px, fy, zf + vd - 0.06, post, MB.WOOD, 7)
			for q in 3:
				b.cyl(0.042, 0.042, 0.03, px, fy + wh * (0.5 + 0.15 * q), zf + vd - 0.06, [GOLD, RED, GOLD][q], MB.WOOD, 7)
			_lamp(b, px, ey - 0.02, zf + vd + 0.08, 1.0)
		_kd_roof(b, vd + d * 0.5 + 0.2, rh * 0.66, pw, cx, ey, zf + vd + 0.1 - (vd + d * 0.5 + 0.2) * 0.5, true, lvl, 0.22)
	if lvl >= 3:
		# raised upper roof over the middle of the hall
		var uy := ey + rh * 0.62
		b.box(w * 0.42, 0.24, 0.3, cx, uy, cz, BLACK, MB.WOOD)
		var o2 := Models._h_in(b, cx + w * 0.21, uy + 0.12, cz, PI * 0.5)
		_frieze(b, 0.3, 0.09, 0, 0.02, 0.006)
		b.base = o2
		_kd_roof(b, w * 0.42 + 0.34, rh * 0.52, 0.62, cx, uy + 0.22, cz, false, lvl, 0.26)
	# on the verandah: drum, sompoton, a jar
	Models._w_drum(b, cx - w * 0.5 + 0.2, fy, zf + 0.16, 0.075, 0.19, RED if lvl >= 2 else Models.WM)
	_sompoton(b, cx + gap + 0.14, fy, zf + vd - 0.17, 1.05)
	if lvl >= 2:
		_tajau(b, cx + w * 0.5 - 0.18, fy, zf + 0.2, 0.75, EARTHJ, 1)
		_lamp(b, cx - w * 0.5 + 0.02, ey, zf + 0.16)
		_lamp(b, cx + w * 0.5 - 0.02, ey, zf + 0.16)
	# heirloom jars in a row beside the hall
	var jz := [0.5, 0.82, 1.14, 0.2, 1.42]
	for k in ([2, 4, 5][lvl - 1] as int):
		_tajau(b, cx + w * 0.5 + (0.24 if lvl == 3 else 0.34), 0, jz[k], [1.15, 1.0, 1.2, 0.9, 0.95][k], [EARTHJ, Color(0.32, 0.2, 0.13), Color(0.5, 0.3, 0.14), EARTHJ, Color(0.3, 0.33, 0.2)][k], 1 if k % 2 == 0 else 2, lvl >= 3 and k % 2 == 0)
	# the gongs
	var old := Models._h_in(b, 0.34, 0, 2.28, PI * 0.5)
	_gongs(b, [2, 4, 4][lvl - 1], [0.15, 0.13, 0.13][lvl - 1], post if lvl < 3 else BLACK, trim, lvl == 3)
	b.base = old
	Models._w_drum(b, 0.62, 0.012, 1.72, 0.095, 0.26, Models.WM if lvl == 1 else RED.darkened(0.1))
	# offering platform with sheaves of the first rice and the seven stalks
	var ox := 2.5
	var oz := 2.12
	var oh := 0.26 if lvl < 3 else 0.32
	for s: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		b.cyl(0.018, 0.02, oh, ox + s.x * 0.24, 0, oz + s.y * 0.17, BAMBOO.darkened(0.15), MB.BAMBOO, 5)
	b.box(0.58, 0.035, 0.44, ox, oh, oz, BAMBOO, MB.WEAVE)
	if lvl >= 2:
		_frieze(b, 0.56, 0.12, ox, oh - 0.1, oz + 0.224, true)
		old = Models._h_in(b, ox + 0.294, oh - 0.1, oz, PI * 0.5)
		_frieze(b, 0.42, 0.12, 0, 0, 0, true)
		b.base = old
	var ty := oh + 0.035
	_tajau(b, ox - 0.02, ty, oz - 0.06, 0.52, EARTHJ, 0)
	for k in 7:
		_stalk(b, ox - 0.02, ty + 0.14, oz - 0.06, 0.34 if k > 0 else 0.42, TAU * k / 7.0 + 0.3)
	Props.sheaf(b, ox - 0.19, ty, oz + 0.05)
	Props.sheaf(b, ox + 0.19, ty, oz - 0.08)
	_plate(b, ox + 0.12, ty, oz + 0.12, 0.055, 0)
	if lvl >= 2:
		_plate(b, ox - 0.06, ty, oz + 0.15, 0.05, 1)
		Props.sheaf(b, ox + 0.36, 0.012, oz + 0.34)
		Props.sheaf(b, ox + 0.2, 0.012, oz + 0.42)
	# dancing place: a mat, later a low floor of split bamboo (not the sprung lansaran, which is of the Murut)
	var lx := 1.42
	if lvl == 1:
		_mat(b, lx, 0.014, 2.52, 0.95, 0.6, MATC, RED.darkened(0.1))
		_wakid(b, 2.12, 0.012, 2.72)
		Models._w_tray(b, 2.45, 0.012, 2.74, 0.15, RICE)
	else:
		var lw := 1.1 if lvl == 2 else 1.24
		var z0 := 2.14
		var z1 := 2.88
		b.box(lw, 0.07, z1 - z0, lx, 0.012, (z0 + z1) * 0.5, Models.WD, MB.WOOD)
		for k in 14:
			var c := BAMBOO.lightened(0.12 * Models._w_h(k, 3)).darkened(0.14 * Models._w_h(k, 4))
			var bx := lx - lw * 0.5 + lw * (k + 0.5) / 14.0
			Models._w_bar(b, Vector3(bx, 0.095, z0 - 0.03), Vector3(bx, 0.095, z1 + 0.03), lw / 28.0, c, 6, -1.0, MB.BAMBOO, true)
		if lvl == 3:
			_frieze(b, lw, 0.075, lx, 0.012, z1 + 0.034, true)
			old = Models._h_in(b, lx + lw * 0.5 + 0.004, 0.012, (z0 + z1) * 0.5, PI * 0.5)
			_frieze(b, z1 - z0, 0.075, 0, 0, 0, true)
			b.base = old
		_wakid(b, 2.2, 0.012, 2.78)
	# festival poles
	_penjor(b, 2.92, 1.72, [1.3, 1.6, 1.8][lvl - 1], Vector3(0.05, 0, -0.75), streamers, 3)
	if lvl >= 2:
		_penjor(b, 0.14, 1.5, [0, 1.9, 2.2][lvl - 1], Vector3(-0.1, 0, 0.75), streamers, 3)
	if lvl >= 3:
		Models._w_torch(b, 0.62, 0.012, 2.9, 0.55)
		Models._w_torch(b, 2.86, 0.012, 2.84, 0.55)
	else:
		Models._w_torch(b, 0.62, 0.012, 2.88, 0.42)

# ---------- Kadazan-Dusun: the rice-wine house ----------

## Bamboo rack with two shelves of jars; long side along the current x axis, jars toward +z.
static func _jar_rack(b: MB, ln: float, lvl: int, roofed: bool) -> void:
	var n := int(round(ln / 0.24))
	for s: float in [-1.0, 1.0]:
		for z: float in [-0.13, 0.13]:
			b.cyl(0.02, 0.024, 0.86 if roofed else 0.3, s * ln * 0.5, 0, z, Models.WD, MB.WOOD, 5)
	for y: float in ([0.08, 0.42] if roofed else [0.16]):
		b.box(ln + 0.06, 0.03, 0.3, 0, y, 0, BAMBOO.darkened(0.12), MB.BAMBOO)
		for k in n:
			var i := k + (n if y > 0.2 else 0)
			var col: Color = [EARTHJ, Color(0.32, 0.2, 0.13), Color(0.52, 0.31, 0.13), Color(0.31, 0.34, 0.2)][(i * 3 + 1) % 4]
			var fine := lvl >= 3 and i % 3 == 0
			if lvl >= 3 and i % 4 == 2:
				col = Color(0.93, 0.94, 0.95)
			_tajau(b, -ln * 0.5 + ln * (k + 0.5) / n, y + 0.03, 0.01, 0.92 if y < 0.2 else 0.84, col, [1, 3, 2][i % 3], fine)
	if roofed:
		b.roof(ln + 0.26, 0.24, 0.62, 0, 0.84, 0, _thatch(lvl), false, 0.15, 0.03, 0.02, 0.05, MB.THATCH, true, Models.WM, 0.06)
		b.box(ln + 0.2, 0.03, 0.05, 0, 1.075, 0, _thatch(lvl).darkened(0.4), MB.WOOD)

## Lihing: the house of the rice-wine brewer.
static func lihing(b: MB, lvl: int) -> void:
	_ground(b, 0.08, 0.95, 1.94, 1.94, PACKED)
	var st: float = [0.36, 0.4, 0.42][lvl - 1]
	var w: float = [1.05, 1.1, 1.16][lvl - 1]
	var d := 0.72
	var cx := 0.72
	var cz := 0.52
	var wh := 0.38
	var ey := _kd_hall(b, cx, cz, w, d, st, wh, [0.52, 0.6, 0.68][lvl - 1], lvl, 3)
	# jars kept cool under the house
	for k in lvl:
		_tajau(b, cx + 0.34 - k * 0.33, 0, cz + 0.2, 0.95, [EARTHJ, Color(0.32, 0.2, 0.13), Color(0.5, 0.3, 0.14)][k], 2)
	# ladder and wakid basket
	var zf := cz + d * 0.5
	b.box(0.5, 0.04, 0.2, cx, st + 0.01, zf + 0.09, Models.WL, MB.WOOD)
	for s: float in [-1.0, 1.0]:
		b.cyl(0.02, 0.024, st, cx + s * 0.2, 0, zf + 0.15, Models.WD, MB.WOOD, 5)
	_notched(b, Vector3(cx, 0, zf + 0.42), Vector3(cx, st + 0.06, zf + 0.18), 0.048, 4 if lvl == 1 else 5, 0)
	if lvl >= 2:
		_wakid(b, cx + 0.24, 0.012, zf + 0.32, 1.0)
	else:
		b.cyl(0.085, 0.062, 0.24, cx + 0.24, 0.012, zf + 0.32, Color(0.8, 0.6, 0.33), MB.WEAVE, 8)
	# rack of sealed jars beside the house, sheltered from level 2
	var old := Models._h_in(b, 1.68, 0, 0.6, PI * 0.5)
	_jar_rack(b, 0.74 if lvl == 1 else 0.98, lvl, lvl >= 2)
	b.base = old
	# big winnowing tray of steamed rice cooling, with yeast cakes beside it
	b.cyl(0.25, 0.22, 0.03, 0.33, 0.03, 1.6, Color(0.82, 0.62, 0.34), MB.WEAVE, 10)
	b.torus(0.245, 0.014, 0.33, 0.06, 1.6, Color(0.5, 0.33, 0.18), MB.ROPE, 10, 3)
	b.cyl(0.13, 0.215, 0.03, 0.33, 0.055, 1.6, Color(0.97, 0.94, 0.84), MB.EARTH, 11)
	for k in 4:
		b.cyl(0.012, 0.022, 0.014, 0.27 + 0.045 * k, 0.085, 1.62 - 0.03 * (k % 2), Color(0.8, 0.68, 0.45), MB.COL, 5)
	# steaming the rice
	_steamer(b, 0.93, 1.55, 1.15)
	# tubes and cups of bamboo
	for k in (2 if lvl == 1 else 3):
		var h := 0.2 - 0.03 * k
		b.cyl(0.026, 0.028, h, 0.62 + k * 0.062, 0.012, 1.84 - 0.02 * k, GREENB.darkened(0.08 * k), MB.BAMBOO, 5)
		b.cyl(0.03, 0.03, 0.012, 0.62 + k * 0.062, h * 0.62, 1.84 - 0.02 * k, GREENB.darkened(0.4), MB.BAMBOO, 5)
	if lvl < 3:
		if lvl == 2:
			Props.firewood(b, 1.24, 0.01, 1.8, 0.3)
		else:
			for k in 2:
				Models._w_bar(b, Vector3(1.14 + 0.07 * k, 0.045, 1.68), Vector3(1.2 + 0.07 * k, 0.045, 1.92), 0.035, Color(0.8, 0.58, 0.33), 5, -1.0, MB.WOOD, true)
		_mat(b, 1.62, 0.014, 1.52, 0.44, 0.5, MATC, RED.darkened(0.1))
		_tajau(b, 1.62, 0.028, 1.46, 0.8, EARTHJ, 0)
		for k in 2:
			b.cyl(0.02, 0.017, 0.05, 1.5 + 0.1 * k, 0.028, 1.65 + 0.03 * (k % 2), GREENB, MB.BAMBOO, 5)
	else:
		# drinking platform: low table, a big jar with long bamboo straws, cups
		var px := 1.56
		var pz := 1.54
		_posts(b, px - 0.3, px + 0.3, pz - 0.3, pz + 0.3, 2, 2, 0.14, BLACK, 0.026)
		b.box(0.7, 0.04, 0.7, px, 0.13, pz, Models.WL, MB.WOOD)
		_frieze(b, 0.7, 0.06, px, 0.11, pz + 0.354)
		old = Models._h_in(b, px + 0.354, 0.11, pz, PI * 0.5)
		_frieze(b, 0.7, 0.06, 0, 0, 0)
		b.base = old
		_mat(b, px, 0.17, pz, 0.6, 0.6, MATC, RED)
		b.box(0.34, 0.03, 0.24, px, 0.27, pz + 0.08, Color(0.45, 0.28, 0.17), MB.WOOD)
		for s: float in [-1.0, 1.0]:
			b.box(0.03, 0.09, 0.2, px + s * 0.13, 0.18, pz + 0.08, BLACK, MB.WOOD)
		for k in 4:
			b.cyl(0.02, 0.017, 0.05, px - 0.11 + 0.075 * k, 0.3, pz + 0.05 + 0.06 * (k % 2), GREENB, MB.BAMBOO, 5)
		_tajau(b, px - 0.2, 0.18, pz - 0.2, 0.95, EARTHJ, 0, true)
		for k in 3:
			Models._w_bar(b, Vector3(px - 0.2, 0.42, pz - 0.2), Vector3(px - 0.2, 0.42, pz - 0.2) + Vector3(cos(k * 1.3), 1.5, sin(k * 1.3)) * 0.15, 0.007, GREENB, 3, -1.0, MB.BAMBOO)
		b.cyl(0.018, 0.024, 0.95, px + 0.31, 0, pz - 0.31, BLACK, MB.WOOD, 5)
		b.box(0.2, 0.02, 0.02, px + 0.24, 0.92, pz - 0.31, BLACK, MB.WOOD)
		_lamp(b, px + 0.16, 0.92, pz - 0.31, 1.2)
		Props.firewood(b, 1.02, 0.01, 1.86, 0.0)
	if lvl >= 2:
		_lamp(b, cx - 0.32, ey, zf + 0.13, 1.1)
		_lamp(b, cx + 0.32, ey, zf + 0.13, 1.1)
		_penjor(b, 0.12, 1.1, 1.35, Vector3(-0.1, 0, 0.75), [BLACK, GOLD, RED, GOLD], 2)

# ---------- Iban: the Gawai festival ground ----------

## The festival pole: carved drums of ironwood painted in bands, then the hornbill on top.
static func _pole(b: MB, x: float, z: float, y0: float, h: float, r: float, tiers: int) -> void:
	var th := h / tiers
	for k in tiers:
		var y := y0 + th * k
		var rr := r * (1.0 - 0.34 * float(k) / tiers)
		var c: Color = [RED, BLACK, YELLOW, BLACK][k % 4]
		b.lathe(PackedVector2Array([Vector2(rr * 1.05, 0), Vector2(rr * 1.05, th * 0.1), Vector2(rr * 0.82, th * 0.16), Vector2(rr * 0.82, th * 0.78), Vector2(rr * 1.22, th * 0.9), Vector2(rr * 1.05, th)]), x, y, z, c if tiers > 3 else BELIAN.lightened(0.08), MB.WOOD if tiers > 3 else MB.WOOD, 9, Vector3.ZERO, 0.1)
		b.cyl(rr * 1.26, rr * 1.26, th * 0.05, x, y + th * 0.875, z, CREAM if k % 2 == 0 else YELLOW, MB.WOOD, 9)
		# scrolls painted on the two faces the camera sees
		for a: float in [0.0, PI * 0.5]:
			var old := Models._h_in(b, x, y, z, a)
			_scroll(b, 0, th * 0.2, rr * 0.84, rr * 1.35, th * 0.52, [YELLOW, CREAM, RED, CREAM][k % 4], [CREAM, RED, BLACK, YELLOW][k % 4])
			b.base = old

## Ranyai: the ceremonial tree of life, hung with cakes, flasks, cloth and leaves.
static func _ranyai(b: MB, x: float, z: float, h: float, tiers: int) -> void:
	b.cyl(0.016, 0.022, h, x, 0, z, BAMBOO.darkened(0.1), MB.BAMBOO, 5)
	_tajau(b, x, 0.0, z, 0.8, EARTHJ, 0)
	for t in tiers:
		var y := h * (0.95 - 0.27 * t)
		var r := 0.12 + 0.085 * t
		b.torus(r, 0.011, x, y, z, [RED, YELLOW, RED][t % 3], MB.ROPE, 10, 3)
		b.box(r * 2.0, 0.01, 0.012, x, y, z, Models.WM, MB.WOOD)
		b.box(0.012, 0.01, r * 2.0, x, y, z, Models.WM, MB.WOOD)
		b.sway = 0.3
		var n := 6 + t
		for k in n:
			var a := TAU * k / n + t * 0.4
			var p := Vector3(x + cos(a) * r, y, z + sin(a) * r)
			if k % 3 == 0:   # strip of ikat cloth
				var old := Models._h_in(b, p.x, p.y, p.z, PI * 0.25)
				Models._h_card(b, 0.06, 0.15, 0, -0.15, 0, DEEP, MB.CLOTH)
				Models._h_card(b, 0.06, 0.02, 0, -0.1, 0.004, CREAM, MB.COTTON)
				Models._h_card(b, 0.06, 0.02, 0, -0.15, 0.004, YELLOW, MB.COTTON)
				b.base = old
			else:
				b.box(0.005, 0.05, 0.005, p.x, p.y - 0.05, p.z, CREAM)
				if k % 3 == 1:   # rice cakes in palm leaf
					b.box(0.05, 0.05, 0.05, p.x, p.y - 0.1, p.z, Color(0.55, 0.68, 0.28), MB.PANDAN, Vector3(0, a, 0))
				else:            # gourd flask
					b.sph(0.03, p.x, p.y - 0.075, p.z, [YELLOW, RED, Color(0.9, 0.5, 0.15)][(k + t) % 3], MB.PEEL, Vector3(1, 1.2, 1), 6, 4)
		b.sway = 0.0
	b.sway = 0.4
	for k in 7:   # plume of palm leaves
		b.frond(0.24, 0.06, 0.45, x, h, z, TAU * k / 7.0, 0.75, Color(0.45, 0.62, 0.25), Color(0.85, 0.78, 0.3))
	b.sway = 0.0

## Rack of shields and swords in the current frame, facing +z.
static func _armoury(b: MB, n: int, h: float) -> void:
	var gap := h * 0.42
	var ln := gap * n
	for s: float in [-1.0, 1.0]:
		b.cyl(0.02, 0.024, h * 1.08, s * ln * 0.5, 0, -0.03, BELIAN, MB.WOOD, 5)
	b.box(ln + 0.1, 0.03, 0.03, 0, h * 0.78, -0.03, BELIAN, MB.WOOD)
	b.box(ln + 0.04, 0.05, 0.09, 0, 0, 0, BELIAN, MB.WOOD)
	for k in n:
		_terabai(b, -ln * 0.5 + gap * (k + 0.5), 0.05, 0.0, h, k)
	for k in n - 1:
		_parang(b, -ln * 0.5 + gap * (k + 1.0), h * 0.86, 0.045, h * 0.42)

## Long drum (ketebong) lying on two trestles; the length runs along the current x axis.
static func _long_drum(b: MB, ln: float, r: float, painted: bool) -> void:
	for s: float in [-1.0, 1.0]:
		b.box(0.04, 0.14, r * 2.2, s * ln * 0.3, 0, 0, BELIAN, MB.WOOD)
	b.lathe(PackedVector2Array([Vector2(r, 0), Vector2(r * 0.82, ln * 0.3), Vector2(r * 0.72, ln * 0.55), Vector2(r * 0.86, ln * 0.85), Vector2(r * 0.98, ln)]), -ln * 0.5, 0.14 + r * 0.8, 0, DEEP if painted else Models.WM, MB.WOOD, 9, Vector3(0, 0, -PI * 0.5), 0.0)
	var y := 0.14 + r * 0.8
	Models._w_disc(b, Vector3(ln * 0.5 + 0.004, y, 0), Vector3.RIGHT, r * 0.88, CREAM, MB.LEATHER, 9)
	for q: Array in [[0.03, YELLOW], [0.42, CREAM], [0.86, YELLOW]]:
		b.cyl(r * 1.03, r * 1.03, 0.024, ln * (float(q[0]) - 0.5), y, 0, q[1], MB.LEATHER, 9, Vector3(0, 0, -PI * 0.5))

## Gawai: festival ground with the Kenyalang pole.
static func gawai(b: MB, lvl: int) -> void:
	_ground(b, 0.06, 0.06, 2.94, 2.94, PACKED)
	var post := BELIAN
	# ---- the pole
	var px := 0.9
	var pz := 2.05
	var y0 := 0.05
	if lvl == 1:
		b.cyl(0.2, 0.24, 0.05, px, 0.0, pz, Models.STONEC, MB.STONE, 9)
	else:
		b.cyl(0.36, 0.4, 0.09, px, 0.0, pz, Models.STONEC, MB.STONE, 10)
		b.cyl(0.24, 0.26, 0.09, px, 0.09, pz, DEEP if lvl == 3 else Models.STONEC.darkened(0.1), MB.WOOD if lvl == 3 else MB.STONE, 10)
		y0 = 0.18
		if lvl == 3:
			b.cyl(0.255, 0.255, 0.022, px, 0.165, pz, YELLOW, MB.WOOD, 10)
	var h: float = [0.85, 1.35, 2.0][lvl - 1]
	_pole(b, px, pz, y0, h, [0.075, 0.1, 0.125][lvl - 1], [3, 4, 6][lvl - 1])
	var bs: float = [0.62, 0.9, 1.22][lvl - 1]
	if lvl >= 2:   # carved cradle that spreads out under the bird
		b.lathe(PackedVector2Array([Vector2(0.08, 0), Vector2(0.19, 0.06), Vector2(0.19, 0.09), Vector2(0.14, 0.11)]), px, y0 + h, pz, BLACK, MB.WOOD, 9)
		b.cyl(0.196, 0.196, 0.018, px, y0 + h + 0.066, pz, YELLOW, MB.WOOD, 9)
	var keep := b.base
	b.base = Transform3D(Basis(Vector3.UP, PI * 1.25).scaled(Vector3(bs, bs, bs)), Vector3(px, y0 + h + (0.1 if lvl >= 2 else 0.0), pz))
	_hornbill(b, lvl - 1 if lvl != 2 else 1, -1.0)
	b.base = keep
	# offerings at its foot
	for k in ([2, 4, 4][lvl - 1] as int):
		var a := -0.35 + TAU * k / 9.0
		var rr := 0.3 if lvl == 1 else 0.47
		_plate(b, px + cos(a) * rr, 0.012, pz + sin(a) * rr, 0.055, k)
	# ---- pavilion with pua kumbu
	if lvl >= 2:
		var cx := 1.72
		var cz := 0.62
		var w := 2.05 if lvl == 2 else 2.3
		var d := 0.92
		var st := 0.2 if lvl == 2 else 0.26
		var hh := 0.62 if lvl == 2 else 0.7
		_posts(b, cx - w * 0.5 + 0.05, cx + w * 0.5 - 0.05, cz - d * 0.5 + 0.05, cz + d * 0.5 - 0.05, 5, 3, st, post)
		b.box(w, 0.05, d, cx, st, cz, Models.WM, MB.WOOD)
		var fy := st + 0.05
		var nb := 4
		for i in nb + 1:
			var x := cx - w * 0.5 + 0.05 + (w - 0.1) * i / nb
			for z: float in [cz + d * 0.5 - 0.05, cz - d * 0.5 + 0.05]:
				if z < cz and i < nb:
					continue
				b.cyl(0.026, 0.03, hh, x, fy, z, post if lvl == 2 else DEEP, MB.WOOD, 6)
				if lvl == 3:
					for q in 2:
						b.cyl(0.036, 0.036, 0.028, x, fy + hh * (0.55 + 0.2 * q), z, [YELLOW, CREAM][q], MB.WOOD, 6)
		b.box(w - 0.1, hh + 0.02, 0.03, cx, fy, cz - d * 0.5 + 0.03, BAMBOO.darkened(0.25), MB.WEAVE)
		_mat(b, cx, fy, cz + 0.05, w * 0.86, d * 0.62, MATC, DEEP)
		var ey := fy + hh
		b.box(w, 0.045, 0.045, cx, ey - 0.045, cz + d * 0.5 - 0.05, post, MB.WOOD)
		# textiles: full cloths in the outer bays, short ones over the middle
		var bw := (w - 0.1) / nb
		for i in nb:
			var x := cx - w * 0.5 + 0.05 + bw * (i + 0.5)
			var full := i == 0 or i == nb - 1
			_pua(b, bw * 0.78, hh * (0.86 if full else 0.34), x, ey - 0.05, cz + d * 0.5 - 0.015, i)
			if i > 0:   # big lamps along the eave, one per post
				_lamp(b, x - bw * 0.5, ey - 0.02, cz + d * 0.5 + 0.1, 1.55)
		_lamp(b, cx + w * 0.5 + 0.05, ey - 0.02, cz + d * 0.5 + 0.04, 1.55)
		var old := Models._h_in(b, cx + w * 0.5 - 0.015, 0, cz, PI * 0.5)
		for s: float in [-1.0, 1.0]:
			_pua(b, 0.34, hh * 0.86, s * 0.21, ey - 0.04, 0.0, 1 if s > 0.0 else 2)
		b.base = old
		# roof
		var rh := 0.6 if lvl == 2 else 0.72
		var rc := Color(0.84, 0.66, 0.35) if lvl == 2 else Color(0.66, 0.44, 0.23)
		Models._h_roof(b, w + 0.3, rh, d + 0.34, cx, ey, cz, rc, false, 0.12, {"mat": MB.THATCH, "curve": 0.26, "fin": false, "vent": false, "fret": false, "inset": 0.13, "trim": Models.WD if lvl == 2 else DEEP, "gable": DEEP.darkened(0.1), "cap": BELIAN.lightened(0.05), "cmat": MB.WOOD, "tmat": MB.WOOD if lvl == 2 else MB.WOOD})
		old = Models._h_in(b, cx + w * 0.5 + 0.15 - 0.13 + 0.024, ey, cz, PI * 0.5)
		_scroll(b, 0, rh * 0.08, 0, (d + 0.3) * 0.62, rh * 0.62, YELLOW, CREAM, 2 if lvl == 3 else 1)
		b.base = old
		for s: float in [-1.0, 1.0]:   # curled ridge ends
			var cv := PackedVector2Array([Vector2(0, 0), Vector2(0.12, 0.05)])
			cv.append_array(_sp(Vector2(0.13, 0.15), 0.09, 0.02, -0.2, 1.1, 8))
			old = Models._h_in(b, cx + s * (w * 0.5 + 0.1), ey + rh + 0.1, cz, 0.0 if s > 0.0 else PI)
			_tendril(b, cv, 0, 0.034, 0.012, RED if lvl == 3 else post, MB.WOOD if lvl == 3 else MB.WOOD, 5)
			b.base = old
		# music on the platform edge
		b.at(cx - 0.02, fy + 0.012, cz + 0.12)
		_long_drum(b, 0.5, 0.07, true)
		b.reset()
	else:
		b.at(1.95, 0.012, 1.0)
		_long_drum(b, 0.6, 0.08, false)
		b.reset()
		# simple frame with one pua kumbu
		for s: float in [-1.0, 1.0]:
			b.cyl(0.022, 0.026, 0.95, 1.95 + s * 0.42, 0, 0.6, Models.WD, MB.WOOD, 5)
		b.box(1.0, 0.035, 0.035, 1.95, 0.9, 0.6, Models.WD, MB.WOOD)
		_pua(b, 0.62, 0.74, 1.95, 0.9, 0.625, 0)
	# ---- ranyai tree
	_ranyai(b, 2.42, 1.72, [0.75, 0.95, 1.12][lvl - 1], [2, 3, 3][lvl - 1])
	# ---- gongs
	b.at(0.3, 0.012, 0.95, PI * 0.5)
	if lvl == 1:
		b.at(0.95, 0.012, 0.5)
	if lvl >= 2:
		_gongs(b, 3 if lvl == 2 else 4, 0.125, post, YELLOW if lvl == 3 else Models.WL)
	else:
		_gongs(b, 1, 0.15, post, Models.WL)
	b.reset()
	# ---- shields and swords
	b.at(2.36, 0.012, 2.55, 0.0)
	_armoury(b, [1, 2, 3][lvl - 1], [0.5, 0.56, 0.62][lvl - 1])
	b.reset()
	# ---- mats, jars, welcome
	_mat(b, 1.45, 0.016, 2.55, 0.62, 0.5, MATC, DEEP)
	if lvl >= 2:
		_mat(b, 1.72, 0.014, 1.52, 0.62, 0.5, MATC, RED.darkened(0.15))
		_plate(b, 1.62, 0.03, 1.5, 0.06, 1)
		_plate(b, 1.84, 0.03, 1.56, 0.06, 2)
	for k in ([2, 3, 4][lvl - 1] as int):
		_tajau(b, 0.24 + 0.25 * (k % 2), 0.012, 2.5 + 0.23 * (k >> 1) + 0.06 * (k % 2), [1.1, 0.95, 0.85, 0.9][k], [EARTHJ, Color(0.32, 0.2, 0.13), Color(0.5, 0.3, 0.14), Color(0.93, 0.94, 0.95)][k], [1, 3, 0, 1][k], lvl == 3 and k == 0)
	# ---- banners and torches
	var cols := [DEEP, CREAM, BLACK, YELLOW]
	if lvl >= 2:
		_penjor(b, 0.14, 1.72, 1.7 if lvl == 2 else 2.0, Vector3(-0.1, 0, 0.6), cols, 3)
	if lvl >= 3:
		Models._w_torch(b, 1.92, 0.012, 2.84, 0.56)
	if lvl >= 2:
		Models._w_torch(b, 2.86, 0.012, 1.3, 0.56)
	Models._w_torch(b, 0.92, 0.012, 2.84, [0.42, 0.5, 0.56][lvl - 1])

# ---------- Iban: the longhouse ----------

## Rumah panjang: many families under one roof, raised high on ironwood posts.
## `feast`: the open deck cleared for the night of the long mat (LongMat): no rice out to dry, no baskets and jars on it,
## the hand rail taken down and the woven cloths hung from the edge of the floor.
static func rumah_panjang(b: MB, lvl: int, feast := false) -> void:
	var x0: float = [0.35, 0.22, 0.16][lvl - 1]
	var x1: float = [2.75, 3.42, 3.44][lvl - 1]
	var doors: int = [3, 5, 5][lvl - 1]
	var w := x1 - x0
	var cx := (x0 + x1) * 0.5
	var st: float = [0.5, 0.56, 0.6][lvl - 1]
	var wh: float = [0.6, 0.64, 0.68][lvl - 1]
	var rh: float = [0.5, 0.6, 0.72][lvl - 1]
	var post := BELIAN
	var zb := 0.12      # back wall
	var zr := 0.68      # wall of the family rooms
	var zg := 1.0       # front of the covered gallery
	var zt := 1.62      # edge of the open tanju
	var fy := st + 0.05
	_ground(b, x0 - 0.12, 0.08, minf(x1 + 0.5, 3.96), 1.97, PACKED)
	# ---- ironwood posts and floors
	var np := doors + 2
	_posts(b, x0 + 0.05, x1 - 0.05, zb + 0.05, zt - 0.05, np, 4, st, post, 0.036)
	b.box(w, 0.05, zg - zb, cx, st, (zb + zg) * 0.5, Models.WM, MB.WOOD)
	Models._w_planks(b, x0, x1, zg + 0.01, zt, fy, 6, true, BAMBOO.darkened(0.12), 0.03, 0.0)
	b.box(w, 0.04, 0.035, cx, st - 0.03, zt - 0.04, post, MB.WOOD)
	b.box(0.035, 0.04, zt - zb, x1 - 0.05, st - 0.03, (zt + zb) * 0.5, post, MB.WOOD)
	# ---- family rooms
	b.box(w - 0.04, wh, zr - zb, cx, fy, (zb + zr) * 0.5, [BAMBOO.darkened(0.2), Color(0.62, 0.45, 0.28), Color(0.55, 0.36, 0.22)][lvl - 1], MB.WEAVE if lvl == 1 else MB.WOOD)
	var bw := w / doors
	for i in doors:
		var x := x0 + bw * (i + 0.5)
		var paint: Color = Models.WM if lvl == 1 else [RED.darkened(0.15), Color(0.2, 0.42, 0.36), YELLOW.darkened(0.15)][i % 3]
		Models._door(b, x - bw * 0.14, fy, zr + 0.004, 0.2, 0.36, true, paint)
		Models._h_card(b, 0.13, 0.15, x + bw * 0.27, fy + 0.15, zr + 0.008, LAMP, MB.GLOW, 1.0, 0.0)
		b.box(0.16, 0.02, 0.03, x + bw * 0.27, fy + 0.13, zr + 0.014, Models.WD, MB.WOOD)
		b.box(0.012, 0.15, 0.012, x + bw * 0.27, fy + 0.15, zr + 0.014, Models.WD, MB.WOOD)
		if i > 0:
			b.box(0.04, wh, 0.05, x0 + bw * i, fy, zr + 0.01, post, MB.WOOD)
		if lvl >= 2 and i % 2 == 1:   # shield on the wall
			_terabai(b, x + bw * 0.05, fy + 0.05, zr + 0.016, 0.3, i >> 1)
	# end wall toward +x
	var old := Models._h_in(b, x1 - 0.02, fy, (zb + zr) * 0.5, PI * 0.5)
	b.box(0.045, wh, 0.045, -(zr - zb) * 0.5, 0, 0.01, post, MB.WOOD)
	b.box(0.045, wh, 0.045, (zr - zb) * 0.5, 0, 0.01, post, MB.WOOD)
	Models._window(b, 0, wh * 0.34, 0.006, 0.2, 0.2, false, Models.WM if lvl == 1 else RED.darkened(0.15))
	if lvl >= 3:
		Models._h_card(b, zr - zb, 0.1, 0, 0.03, 0.006, DEEP, MB.WOOD)
		for k in 3:
			_scroll(b, (k - 1) * 0.18, 0.035, 0.01, 0.17, 0.09, YELLOW, CREAM)
	b.base = old
	# ---- the ruai gallery
	var ey := fy + wh
	var ng := doors + 1
	for i in ng:
		var x := lerpf(x0 + 0.05, x1 - 0.05, float(i) / (ng - 1))
		b.cyl(0.026, 0.03, wh, x, fy, zg - 0.04, post if lvl < 3 else DEEP, MB.WOOD, 6)
		if lvl >= 3:
			for q in 2:
				b.cyl(0.037, 0.037, 0.026, x, fy + wh * (0.56 + 0.16 * q), zg - 0.04, [YELLOW, CREAM][q], MB.WOOD, 6)
	b.box(w, 0.045, 0.045, cx, ey - 0.045, zg - 0.04, post, MB.WOOD)
	_mat(b, cx - w * 0.18, fy + 0.002, (zr + zg) * 0.5, w * 0.36, 0.2, MATC, DEEP)
	_mat(b, cx + w * 0.26, fy + 0.002, (zr + zg) * 0.5, w * 0.24, 0.2, MATC, RED.darkened(0.15))
	# ---- roof
	var rc: Color = [Color(0.6, 0.51, 0.35), Color(0.82, 0.64, 0.34), Color(0.37, 0.26, 0.2)][lvl - 1]
	var rd := zg - zb + 0.16
	var rz := (zg + zb) * 0.5 - 0.03
	Models._h_roof(b, w + 0.26, rh, rd, cx, ey, rz, rc, false, [0.05, 0.08, 0.12][lvl - 1], {"mat": MB.SHINGLE if lvl == 3 else MB.THATCH, "curve": 0.2, "fin": lvl == 1, "fcol": Models.WD, "vent": false, "fret": lvl >= 2, "inset": 0.12, "trim": [Models.WM, Models.WD, DEEP][lvl - 1], "tmat": MB.WOOD if lvl == 3 else MB.WOOD, "gable": [Models.WM, BELIAN.lightened(0.1), DEEP.darkened(0.15)][lvl - 1], "cap": BELIAN, "cmat": MB.WOOD})
	old = Models._h_in(b, x1 + 0.13 - 0.12 + 0.024, ey, rz, PI * 0.5)
	if lvl == 1:
		Models._h_tri(b, rd * 0.5, rh * 0.5, 0, rh * 0.14, 0, BAMBOO.darkened(0.12), MB.WEAVE)
	else:
		_scroll(b, 0, rh * 0.06, 0, rd * 0.7, rh * 0.66, YELLOW if lvl == 3 else CREAM, CREAM if lvl == 3 else YELLOW, 2 if lvl == 3 else 1)
	b.base = old
	var ry: float = ey + rh + [0.05, 0.08, 0.12][lvl - 1]
	if lvl == 2:
		for s: float in [-1.0, 1.0]:
			var cv := PackedVector2Array([Vector2(0, 0), Vector2(0.1, 0.04)])
			cv.append_array(_sp(Vector2(0.11, 0.13), 0.08, 0.02, -0.2, 1.1, 8))
			old = Models._h_in(b, cx + s * (w * 0.5 + 0.06), ry, rz, 0.0 if s > 0.0 else PI)
			_tendril(b, cv, 0, 0.032, 0.012, post, MB.WOOD, 5)
			b.base = old
	elif lvl == 3:
		for s: float in [-1.0, 1.0]:   # hornbills keep watch at both ends of the ridge
			_ridge_bird(b, cx + s * (w * 0.5 - 0.2), ry - 0.035, rz, 0.0 if s > 0.0 else PI, 0.66, s)
	# ---- tanju: rice drying in the sun, baskets, people's things
	var nm: int = [2, 3, 3][lvl - 1] if not feast else 0
	for k in nm:
		var mx := x0 + w * (k + 0.5) / nm + 0.06
		_mat(b, mx, fy + 0.002, 1.3, w / nm * 0.6, 0.3, MATC, DEEP if k % 2 == 0 else BLACK)
		b.cyl(0.07, 0.13, 0.02, mx, fy + 0.014, 1.3, RICE, MB.EARTH, 10)
	if not feast:
		Props.basket(b, x0 + 0.2, fy, 1.2, RICE)
		Props.basket(b, x1 - 0.16, fy, 1.12, Color(0.55, 0.68, 0.28))
		_tajau(b, x0 + 0.16, fy, 1.45, 0.62, EARTHJ, 1)
		if lvl >= 2:
			_tajau(b, x1 - 0.13, fy, 0.86, 0.72, EARTHJ, 1)
			_tajau(b, x0 + 0.34, fy, 1.5, 0.52, Color(0.93, 0.94, 0.95), 2)
		# rail with pua kumbu hung out over the edge
		Models._h_rail(b, x0 + 0.04, zt - 0.03, x1 - 0.5, zt - 0.03, fy, 0.15, post if lvl < 3 else DEEP, Models.NOC, 0.56)
	if lvl >= 2 or feast:
		for k in ([2, 3, 4][lvl - 1] as int):
			_pua(b, 0.3, 0.42 if not feast else 0.3, x0 + 0.42 + (w - 1.2) * k / float([1, 2, 3][lvl - 1]), fy + 0.18 if not feast else fy + 0.012, zt + 0.004, k)
	# ---- baskets, fish trap and lamps under the eaves
	for i in doors:
		var x := x0 + bw * (i + 0.5)
		if lvl >= 2 or i == 1:
			_lamp(b, x, ey - 0.02 if not feast else ey + 0.1, zg + 0.08, 1.1 if lvl < 3 else 1.3)   # (over the heads of those who sit there)
	b.sway = 0.1
	b.lathe(PackedVector2Array([Vector2(0.045, 0), Vector2(0.055, 0.1), Vector2(0.03, 0.2)]), x0 + bw, ey - 0.27, zg + 0.05, Color(0.78, 0.6, 0.34), MB.WEAVE, 7)
	b.cyl(0.055, 0.04, 0.08, x0 + bw * 2.0, ey - 0.16, zg + 0.05, Color(0.72, 0.5, 0.27), MB.WEAVE, 7)
	b.sway = 0.0
	# ---- ladders
	var head: int = lvl - 1
	_notched(b, Vector3(x1 - 0.26, 0, zt + 0.32), Vector3(x1 - 0.26, fy + 0.02, zt - 0.01), 0.062, 6, head)
	if lvl >= 2:
		_notched(b, Vector3(x1 + 0.34, 0, 1.24), Vector3(x1 - 0.01, fy + 0.02, 1.24), 0.056, 6, head)
		# hand rail beside the front ladder
		Models._w_bar(b, Vector3(x1 - 0.12, 0.28, zt + 0.3), Vector3(x1 - 0.12, fy + 0.26, zt - 0.02), 0.014, post)
		b.cyl(0.018, 0.02, 0.32, x1 - 0.12, 0, zt + 0.3, post, MB.WOOD, 5)
	# ---- under the house: the river boat, firewood, jars, cocks in their baskets
	b.base = Transform3D(Basis(Vector3.UP, PI * 0.5).scaled(Vector3(0.95, 0.95, 0.95)), Vector3(x0 + 0.95, 0.1, zt - 0.2))
	Models._w_boat(b, Color(0.5, 0.33, 0.2) if lvl < 3 else DEEP, Models.WL if lvl < 3 else YELLOW, 0.95, 0.3)
	b.reset()
	for k in 2:
		b.box(0.05, 0.06, 0.34, x0 + 0.62 + 0.66 * k, 0, zt - 0.2, post, MB.WOOD)
	Props.firewood(b, x0 + w * 0.63, 0, zt - 0.16)
	if lvl >= 2:
		Props.firewood(b, x0 + w * 0.63 + 0.36, 0, zt - 0.16)
	_tajau(b, x1 - 0.14, 0, 0.5, 0.9, EARTHJ, 2)
	_tajau(b, x1 - 0.12, 0, 0.76, 0.75, Color(0.32, 0.2, 0.13), 3)
	Props.serkap(b, x1 + 0.3, 0, 0.42)
	if lvl == 1:
		Props.serkap(b, 3.55, 0, 1.0)
		Props.lesung(b, 3.2, 0, 1.45)
		Props.basket(b, 3.45, 0, 1.6, RICE)
		Models._w_tray(b, 3.75, 0, 1.55, 0.13, RICE)
	else:
		Props.lesung(b, x1 + 0.32, 0, 0.86)
	Models._w_torch(b, 0.12, 0, 1.86, 0.5)
	if lvl >= 2:
		Models._w_torch(b, 3.86, 0, 1.84, 0.5)
		_penjor(b, 0.1, zt + 0.12, 1.7 if lvl == 2 else 2.0, Vector3(-0.05, 0, 0.35), [DEEP, CREAM, BLACK, YELLOW], 3)

## Small hornbill finial on a roof ridge; s = +1 looks along +x, -1 along -x.
static func _ridge_bird(b: MB, x: float, y: float, z: float, ry: float, size: float, vis: float) -> void:
	var old := b.base
	b.base = old * Transform3D(Basis(Vector3.UP, ry).scaled(Vector3(size, size, size)), Vector3(x, y, z))
	_hornbill(b, 0, vis)
	b.base = old
