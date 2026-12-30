class_name ModelsShrine
extends RefCounted
## Shrines, altars and memorials of the five communities.
##   datuk_kong, beduk, kuil_kecil, sininggazanak, pandong   decorations of one tile (ModelsDecor hands them on to here);
##                 each is drawn about the middle of its tile, its front toward +z
##   yard(b, comm) the small piece a household keeps beside its house, as Models.mesh("sisi_<comm>"): about half a tile
##                 across, its middle at the origin, its front toward +z
## These are living traditions: no deity is given a figure, nothing that is not halal stands before the Datuk Kong,
## and the Malay pieces are a drum and a water jar, not shrines.

const RED := Color(0.76, 0.08, 0.06)
const TILER := Color(0.82, 0.13, 0.09)
const GOLD := Color(0.94, 0.72, 0.18)
const OCHRE := Color(0.97, 0.57, 0.14)
const GILT := Color(1.0, 0.71, 0.2)       # gilding that must stay bright in the shade
const LIME := Color(0.94, 0.92, 0.86)
const BRASS := Color(0.9, 0.68, 0.24)
const FLAME := Color(1.0, 0.62, 0.18)
const GRANITE := Color(0.62, 0.6, 0.56)
const BAMBOO := Color(0.79, 0.65, 0.36)
const LEAFG := Color(0.27, 0.53, 0.2)
const EARTH := Color(0.5, 0.38, 0.26)
const HARD := Color(0.62, 0.52, 0.42)      # hardwood gone grey in the weather
const MARI := Models.C_MARI
const FRONT := Vector3(0, 0, 1)

const YARDS := {"sisi_melayu": "melayu", "sisi_cina": "cina", "sisi_india": "india", "sisi_kadazan": "kadazan", "sisi_iban": "iban"}

## Room for such a piece on the two by two tiles of a house, for each of its three shapes (Models.mesh("rumah", level, shape)).
const YARD_AT: Array[Vector2] = [Vector2(0.67, 1.75), Vector2(1.0, 1.75), Vector2(0.67, 1.75)]
## ... and on the four by two of a longhouse.
const YARD_LONG := Vector2(0.8, 1.75)

static func build(b: MB, id: String) -> void:
	b.at(0.5, 0, 0.5)
	Callable(ModelsShrine, id).call(b)

## The small piece beside a house of that community.
static func yard(b: MB, comm: String) -> void:
	Callable(ModelsShrine, "_yard_" + comm).call(b)

# ---------- small shared pieces ----------

## Words of the game's own font, cut out flat and facing +z: w wide, centred on (x, y).
static func _words(b: MB, text: String, w: float, x: float, y: float, z: float, col: Color, mat := MB.GOLD) -> void:
	const FONT := "res://assets/fonts/ui.ttf"
	if not ResourceLoader.exists(FONT):
		return
	var t := TextMesh.new()
	t.font = load(FONT)
	t.text = text
	t.font_size = 64
	t.pixel_size = 0.01
	t.depth = 0.0
	t.curve_step = 10.0   # the strokes are a few hundredths wide: no need for round curves
	var a := t.get_mesh_arrays()
	if a.is_empty() or a[Mesh.ARRAY_VERTEX] == null:
		return
	var pts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var lo := pts[0]
	var hi := pts[0]
	for p in pts:
		lo = lo.min(p)
		hi = hi.max(p)
	var k := w / (hi.x - lo.x)
	var mid := (lo + hi) * 0.5
	var s := b._buf(mat)
	var i0 := s.v.size()
	var nn := (b.base.basis * FRONT).normalized()
	for p in pts:
		var q := (p - mid) * k
		s.v.append(b.base * Vector3(x + q.x, y + q.y, z)); s.n.append(nn); s.c.append(b._shaded(col, 1.0))
		s.uv.append(Vector2(q.x, q.y)); s.uv2.append(Vector2(mat, 0))
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for q in range(0, idx.size(), 3):
		b._face(s, i0 + idx[q], i0 + idx[q + 1], i0 + idx[q + 2])

## Characters in plain brush strokes, h high, centred on (x, y): each stroke runs from (x0, y0) to (x1, y1) within a unit square.
const STROKES := {
	"福": [[0.18, 0.97, 0.27, 0.86], [0.05, 0.76, 0.4, 0.76], [0.38, 0.76, 0.06, 0.4], [0.23, 0.62, 0.23, 0.02], [0.27, 0.56, 0.41, 0.42], [0.48, 0.93, 0.97, 0.93],
		[0.56, 0.8, 0.9, 0.8], [0.57, 0.8, 0.57, 0.6], [0.89, 0.8, 0.89, 0.6], [0.56, 0.61, 0.9, 0.61], [0.5, 0.46, 0.96, 0.46], [0.51, 0.46, 0.51, 0.03],
		[0.95, 0.46, 0.95, 0.03], [0.5, 0.06, 0.96, 0.06], [0.5, 0.26, 0.96, 0.26], [0.73, 0.46, 0.73, 0.06]],
	"出": [[0.5, 0.98, 0.5, 0.06], [0.2, 0.85, 0.2, 0.54], [0.2, 0.54, 0.8, 0.54], [0.8, 0.85, 0.8, 0.5], [0.1, 0.4, 0.1, 0.05], [0.1, 0.06, 0.9, 0.06], [0.9, 0.4, 0.9, 0.02]],
	"入": [[0.36, 0.92, 0.52, 0.8], [0.52, 0.8, 0.4, 0.42], [0.4, 0.42, 0.06, 0.05], [0.5, 0.62, 0.68, 0.26], [0.68, 0.26, 0.96, 0.05]],
	"平": [[0.14, 0.88, 0.86, 0.88], [0.25, 0.76, 0.34, 0.56], [0.76, 0.76, 0.65, 0.56], [0.05, 0.46, 0.95, 0.46], [0.5, 0.88, 0.5, 0.0]],
	"安": [[0.5, 0.99, 0.54, 0.86], [0.1, 0.82, 0.9, 0.82], [0.1, 0.82, 0.08, 0.66], [0.9, 0.82, 0.85, 0.66], [0.05, 0.46, 0.95, 0.46], [0.44, 0.7, 0.26, 0.26],
		[0.26, 0.26, 0.86, 0.02], [0.7, 0.46, 0.52, 0.16], [0.52, 0.16, 0.12, 0.0]]}
static func _brush(b: MB, what: String, h: float, x: float, y: float, z: float, col: Color) -> void:
	for q: Array in STROKES[what]:
		ModelsBorneo._rib(b, PackedVector2Array([Vector2(x + (q[0] - 0.5) * h, y + (q[1] - 0.5) * h), Vector2(x + (q[2] - 0.5) * h, y + (q[3] - 0.5) * h)]), h * 0.1, h * 0.085, z, col)

## Hoop, rope or lashing round something round: a plain band about the y axis, open at both ends.
static func _band(b: MB, r: float, h: float, x: float, y: float, z: float, col: Color, n := 10, mat := MB.COL, r1 := -1.0) -> void:
	var s := b._buf(mat)
	var i0 := s.v.size()
	var un := MB.ring(n)
	for k in n + 1:
		var o := Vector3(un[k].x, 0, un[k].y)
		for e in 2:
			s.v.append(b.base * (Vector3(x, y + h * e, z) + o * (r if e == 0 or r1 < 0.0 else r1)))
			s.n.append((b.base.basis * o).normalized())
			s.c.append(b._shaded(col, 0.82 + 0.18 * e))
			s.uv.append(Vector2(TAU * r * k / n, h * e)); s.uv2.append(Vector2(mat, 0))
	for k in n:
		b._face(s, i0 + k * 2, i0 + k * 2 + 2, i0 + k * 2 + 3)
		b._face(s, i0 + k * 2, i0 + k * 2 + 3, i0 + k * 2 + 1)

## Fruit, dumpling, bud: a small ball standing on y.
static func _ball(b: MB, r: float, x: float, y: float, z: float, col: Color, mat := MB.COL, tall := 1.0) -> void:
	_spin(b, PackedVector2Array([Vector2(0, 0), Vector2(r * 0.86, r * 0.45 * tall), Vector2(r * 0.86, r * 1.5 * tall), Vector2(0.0, r * 1.95 * tall)]), x, y, z, col, mat, 5 if r < 0.02 else 6, Vector3.ZERO, 0.3)

static func _turned(b: MB, p: Array, x: float, y: float, z: float, col: Color, mat := MB.COL, n := 8, rot := Vector3.ZERO, shade := 0.25) -> void:
	_spin(b, ModelsDecor._pts(p), x, y, z, col, mat, n, rot, shade)

## Turned shape with exactly n sides: like MB.lathe, but small things stay as light as they are asked to be.
static func _spin(b: MB, p: PackedVector2Array, x: float, y: float, z: float, col: Color, mat: float, n: int, rot := Vector3.ZERO, shade := 0.25) -> void:
	var s := b._buf(mat)
	var i0 := s.v.size()
	var un := MB.ring(n)
	var tr := b.base * Transform3D(Basis.from_euler(rot), Vector3(x, y, z))
	var top := maxf(p[p.size() - 1].y, 0.001)
	for j in p.size():
		var t := p[mini(j + 1, p.size() - 1)] - p[maxi(j - 1, 0)]
		var nn := Vector2(t.y, -t.x).normalized()
		for k in n + 1:
			s.v.append(tr * Vector3(un[k].x * p[j].x, p[j].y, un[k].y * p[j].x))
			s.n.append((tr.basis * Vector3(un[k].x * nn.x, nn.y, un[k].y * nn.x)).normalized())
			s.c.append(b._shaded(col, 1.0 - shade * (1.0 - p[j].y / top)))
			s.uv.append(Vector2(TAU * maxf(p[j].x, 0.02) * k / n, p[j].y)); s.uv2.append(Vector2(mat, 0))
	for j in p.size() - 1:
		for k in n:
			var a := i0 + j * (n + 1) + k
			if p[j + 1].x > 0.0:
				b._face(s, a, a + n + 2, a + n + 1)
			if p[j].x > 0.0:
				b._face(s, a, a + 1, a + n + 2)

## Tiles and shingles made k times finer than on a house: everything laid with that material since vertex i0.
static func _fine(b: MB, mat: float, i0: int, k: float) -> void:
	var s := b._buf(mat)
	for q in range(i0, s.v.size()):
		if s.uv2[q].x == mat:
			s.uv[q] *= k

## A hand of bananas lying down.
static func _bananas(b: MB, x: float, y: float, z: float, ry: float, s := 1.0, n := 4) -> void:
	var old := ModelsDecor._in(b, x, y, z, ry, s)
	for k in n:
		var o := (k - (n - 1) * 0.5) * 0.019
		b.tube(PackedVector3Array([Vector3(0, 0.03, o * 0.5), Vector3(0.035, 0.034, o), Vector3(0.085, 0.024, o * 1.3 + 0.006), Vector3(0.118, 0.008, o * 1.4 + 0.018)]), 0.0138, Color(1.0, 0.68, 0.05).lerp(Color(0.85, 0.66, 0.08), 0.2 * (k % 2)), MB.COL, 4, 0.007, 0.35, false)
	b.box(0.024, 0.028, 0.036, -0.012, 0.014, 0, Color(0.45, 0.42, 0.16))
	b.base = old

## A leaf laid flat (banana leaf as a plate, betel leaf), its length along x.
static func _flatleaf(b: MB, x: float, y: float, z: float, ln: float, w: float, col: Color, ry := 0.0) -> void:
	var old := Models._h_in(b, x, y, z, ry)
	Models._w_poly(b, PackedVector3Array([Vector3(-ln * 0.5, 0, 0), Vector3(-ln * 0.32, 0, w * 0.42), Vector3(ln * 0.1, 0, w * 0.5), Vector3(ln * 0.5, 0, 0), Vector3(ln * 0.1, 0, -w * 0.5), Vector3(-ln * 0.32, 0, -w * 0.42)]), col, MB.COL, Vector3.UP)
	Models._w_poly(b, PackedVector3Array([Vector3(-ln * 0.47, 0.002, -w * 0.03), Vector3(ln * 0.46, 0.002, 0), Vector3(-ln * 0.47, 0.002, w * 0.03)]), col.lightened(0.3), MB.COL, Vector3.UP)
	b.base = old

## Joss sticks fanned out of a pot, their tips alight.
static func _joss(b: MB, x: float, y: float, z: float, h: float, n := 3) -> void:
	for k in n:
		var o := Vector3((k - (n - 1) * 0.5) * 0.02, 0, 0.008 * (k % 2))
		var p := Vector3(x, y + h * (1.0 - 0.1 * (k % 2)), z) + o * 1.7
		b.tube(PackedVector3Array([Vector3(x, y, z) + o * 0.6, p]), 0.0038, Color(0.74, 0.1, 0.07), MB.COL, 3, -1.0, 0.2, false)
		b.cyl(0.0, 0.0065, 0.016, p.x, p.y - 0.002, p.z, Color(1.0, 0.5, 0.15), MB.FIRE, 3)
	b.smoke(x, y + h, z, Smoke.INCENSE, 0.5, 0.75)

## Red candle with a small flame that lights the night.
static func _candle(b: MB, x: float, y: float, z: float, h: float, r := 0.009) -> void:
	b.cyl(r, r, h, x, y, z, Color(0.86, 0.12, 0.08), MB.COL, 5)
	b.lathe(PackedVector2Array([Vector2(r * 0.4, 0), Vector2(r * 0.95, r * 1.2), Vector2(0, r * 4.0)]), x, y + h, z, FLAME, MB.GLOW, 5, Vector3.ZERO, 0.0, false)

static func _cup(b: MB, x: float, y: float, z: float, r := 0.0135, tea := Color(0.62, 0.34, 0.12)) -> void:
	b.cyl(r, r * 0.7, r * 1.7, x, y, z, Color(0.97, 0.96, 0.92), MB.COL, 6)
	Models._w_disc(b, Vector3(x, y + r * 1.72, z), Vector3.UP, r * 0.74, tea, MB.COL, 6)

## Gilt board or eave lip hung along the upswept edge of a loft roof (see Models._h_loft), on all four sides.
static func _lip(b: MB, w: float, d: float, x: float, y: float, z: float, flare: float, drop: float, col: Color, waves := 0) -> void:
	var n := 6 if waves == 0 else waves * 2
	for side in 4:
		var old := Models._h_in(b, x, y, z, side * PI * 0.5)
		var hl := (w if side % 2 == 0 else d) * 0.5
		var hr := (d if side % 2 == 0 else w) * 0.5
		var s := b._buf(MB.GOLD)
		var i0 := s.v.size()
		var pts := PackedVector3Array()
		for k in n + 1:
			var u := k * 2.0 / n - 1.0
			pts.append(Vector3(u * hl, flare * pow(absf(u), 2.2) + 0.006, hr + 0.003))
		Models._h_strip(b, pts, drop, FRONT, col, MB.GOLD)
		if waves > 0:   # scalloped along its lower edge
			for k in range(1, n, 2):
				s.v[i0 + k * 2 + 1] = b.base * (pts[k] - Vector3(0, drop * 1.7, 0))
		b.base = old

## The four hips of such a roof, each running out into a gilt curl at the corner of the eaves.
static func _hips(b: MB, w0: float, d0: float, w1: float, d1: float, h: float, x: float, y: float, z: float, flare: float, col: Color, r: float, curl: float) -> void:
	for c: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		var pts := PackedVector3Array()
		for k in 4:
			var t := 1.0 - k / 3.0
			pts.append(Vector3(x + c.x * lerpf(w0, w1, t) * 0.5, y + h * pow(t, 1.5) + flare * (1.0 - t) + r * 0.6, z + c.y * lerpf(d0, d1, t) * 0.5))
		b.tube(pts, r, col, MB.ROPE, 3, -1.0, 0.2, false)
		var e := pts[3]
		var o := Vector3(c.x, 0, c.y) * 0.7071 * curl
		b.tube(PackedVector3Array([e - o * 0.5 - Vector3(0, curl * 0.2, 0), e + o * 0.5 + Vector3(0, curl * 0.35, 0), e + o * 0.85 + Vector3(0, curl * 1.0, 0), e + o * 0.45 + Vector3(0, curl * 1.4, 0), e + o * 0.15 + Vector3(0, curl * 1.05, 0)]), r * 1.05, GOLD, MB.GOLD, 3, r * 0.5, 0.2, false)

## Ridge board that sweeps up at both ends like the prow of a boat, gilt along the top. It stands on y; rise is how far its ends climb.
static func _crest(b: MB, w0: float, w1: float, h: float, rise: float, thick: float, y: float, z: float, col: Color, clouds := true) -> void:
	var n := 8
	var low := PackedVector2Array()
	var top := PackedVector2Array()
	for k in n + 1:
		var u := k * 2.0 / n - 1.0
		low.append(Vector2(u * w0 * 0.5, y))
		top.append(Vector2(u * w1 * 0.5, y + h + rise * pow(absf(u), 2.3)))
	var s := b._buf(MB.CLAY)
	for sgn: float in [1.0, -1.0]:
		var i0 := s.v.size()
		for k in n + 1:
			for p: Vector2 in [low[k], top[k]]:
				s.v.append(b.base * Vector3(p.x, p.y, z + sgn * thick * 0.5)); s.n.append((b.base.basis * Vector3(0, 0, sgn)).normalized())
				s.c.append(b._shaded(col, 0.8 if p == low[k] else 1.0)); s.uv.append(p); s.uv2.append(Vector2(MB.CLAY, 0))
		for k in n:
			b._face(s, i0 + k * 2, i0 + k * 2 + 2, i0 + k * 2 + 3)
			b._face(s, i0 + k * 2, i0 + k * 2 + 3, i0 + k * 2 + 1)
		if clouds:   # a scroll of clouds along each face, curling outward from the middle
			for q in 6:
				var side := -1.0 if q < 3 else 1.0
				var u := (q - 2.5) / 3.1
				var c := Vector2(u * w0 * 0.5, y + h * 0.5 + rise * 0.6 * pow(absf(u), 2.3))
				var pts := PackedVector2Array([c + Vector2(-side * h * 0.55, -h * 0.16)])
				for m in 6:
					var a := -PI * 0.5 + m * 0.95
					pts.append(c + Vector2(side * cos(a), sin(a)) * h * (0.25 - 0.032 * m))
				ModelsBorneo._rib(b, pts, h * 0.08, h * 0.045, z + sgn * (thick * 0.5 + 0.003), GILT, sgn, MB.WOOD)
	for e: float in [-1.0, 1.0]:
		var k := 0 if e < 0.0 else n
		Models._w_poly(b, PackedVector3Array([Vector3(low[k].x, low[k].y, z - thick * 0.5), Vector3(low[k].x, low[k].y, z + thick * 0.5), Vector3(top[k].x, top[k].y, z + thick * 0.5), Vector3(top[k].x, top[k].y, z - thick * 0.5)]), col.darkened(0.1), MB.CLAY, Vector3(e, -0.1, 0))
	var edge := PackedVector3Array()
	for k in n + 1:
		edge.append(Vector3(top[k].x, top[k].y, z))
	b.tube(edge, minf(thick * 0.62, 0.0135), GOLD, MB.GOLD, 3, -1.0, 0.2, false)
	for e: float in [-1.0, 1.0]:
		var p := edge[0 if e < 0.0 else n]
		b.tube(PackedVector3Array([p, p + Vector3(e * 0.016, 0.03, 0), p + Vector3(e * 0.004, 0.055, 0), p + Vector3(-e * 0.016, 0.045, 0)]), thick * 0.55, GOLD, MB.GOLD, 3, thick * 0.3, 0.2, false)

## Pua kumbu: ikat cloth of deep red-brown with rows of hooked lozenges between dark borders, hung from y, facing +z.
static func _pua(b: MB, w: float, h: float, x: float, y: float, z: float, k := 0, fringe := true, cell := 0.14) -> void:
	var ground: Color = [Color(0.5, 0.11, 0.08), Color(0.42, 0.08, 0.08), Color(0.56, 0.15, 0.09)][k % 3]
	var cream := Color(0.94, 0.84, 0.64)
	var black := Color(0.12, 0.08, 0.08)
	b.sway = 0.06
	Models._h_card(b, w, h, x, y - h, z, ground, MB.CLOTH, 1.4)
	for s: float in [-1.0, 1.0]:   # striped selvedges
		Models._h_card(b, 0.022, h, x + s * (w * 0.5 - 0.011), y - h, z + 0.003, black, MB.COTTON)
		Models._h_card(b, 0.008, h, x + s * (w * 0.5 - 0.028), y - h, z + 0.003, cream, MB.COTTON)
	for q: Array in [[0.0, 0.02, black], [0.028, 0.008, cream]]:
		Models._h_card(b, w - 0.06, q[1], x, y - float(q[0]) - float(q[1]), z + 0.004, q[2], MB.COTTON)
		Models._h_card(b, w - 0.06, q[1], x, y - h + float(q[0]), z + 0.004, q[2], MB.COTTON)
	var iw := w - 0.075
	var ih := h - 0.085
	var nx := maxi(1, int(round(iw / cell)))
	var ny := maxi(1, int(round(ih / (cell * 1.15))))
	var cw := iw / nx
	var ch := ih / ny
	for i in nx:
		for j in ny:
			var cx := x - iw * 0.5 + cw * (i + 0.5)
			var cy := y - h + 0.0425 + ch * (j + 0.5)
			ModelsBorneo._dia(b, cx, cy, z + 0.004, cw * 0.92, ch * 0.94, cream, MB.COTTON)
			ModelsBorneo._dia(b, cx, cy, z + 0.007, cw * 0.68, ch * 0.7, black if (i + j) % 2 else ground.darkened(0.3), MB.COTTON)
			ModelsBorneo._dia(b, cx, cy, z + 0.01, cw * 0.34, ch * 0.36, Color(0.88, 0.55, 0.2), MB.COTTON)
			for s: float in [-1.0, 1.0]:   # hooks reaching out from the lozenge into the ground
				for t: float in [-1.0, 1.0]:
					ModelsBorneo._rib(b, PackedVector2Array([Vector2(cx + s * cw * 0.1, cy + t * ch * 0.32), Vector2(cx + s * cw * 0.45, cy + t * ch * 0.42)]), 0.011, 0.007, z + 0.005, cream, 1.0, MB.COTTON)
	if fringe:
		var n := int(w / 0.04)
		for q in n:
			var fx := x + ((q + 0.5) / n - 0.5) * w
			Models._w_poly(b, PackedVector3Array([Vector3(fx - 0.016, y - h, z), Vector3(fx + 0.016, y - h, z), Vector3(fx, y - h - 0.03, z)]), cream if q % 2 else ground, MB.LEAF, FRONT)
	b.sway = 0.0

## Teresang: a bamboo pole whose top is split, splayed and woven into a basket for the spirits' share.
static func _teresang(b: MB, x: float, z: float, h: float, r: float, n := 8) -> void:
	var y0 := h * 0.72
	b.cyl(0.017, 0.021, y0, x, 0, z, Color(0.72, 0.66, 0.34), MB.BAMBOO, 6, Vector3.ZERO, 0.35)
	for t: float in [0.3, 0.62]:   # joints of the bamboo
		_band(b, 0.0225, 0.012, x, h * t, z, Color(0.5, 0.42, 0.2), 6, MB.ROPE)
	for k in n:   # the splints
		var d := Vector3(cos(TAU * k / n), 0, sin(TAU * k / n))
		b.tube(PackedVector3Array([Vector3(x, y0 - 0.02, z) + d * 0.014, Vector3(x, lerpf(y0, h, 0.45), z) + d * r * 0.62, Vector3(x, h, z) + d * r]), 0.0075, BAMBOO.lightened(0.08 * (k % 2)), MB.BAMBOO, 3, 0.006)
	_band(b, r * 0.4, 0.035, x, lerpf(y0, h, 0.26), z, Color(0.7, 0.5, 0.27), 8, MB.WEAVE, r * 0.62)   # rattan woven through them
	_band(b, r * 0.84, 0.022, x, lerpf(y0, h, 0.7), z, Color(0.62, 0.42, 0.22), 8, MB.WEAVE, r * 0.92)
	Models._w_disc(b, Vector3(x, lerpf(y0, h, 0.5), z), Vector3.UP, r * 0.66, Color(0.8, 0.66, 0.4), MB.WEAVE, 8)
	_band(b, 0.024, 0.03, x, y0 - 0.035, z, Color(0.36, 0.22, 0.13), 6, MB.WEAVE)

## A plate of offerings (piring): white rice, an egg, a betel leaf, rice cakes.
static func _piring(b: MB, x: float, y: float, z: float, r: float, k := 0) -> void:
	_turned(b, [r * 0.6, 0, r, 0.018, r * 0.86, 0.016, 0.0, 0.01], x, y, z, [Color(0.95, 0.94, 0.9), BRASS, Color(0.36, 0.52, 0.56)][k % 3], [MB.CLAY, MB.GOLD, MB.GLAZE][k % 3], 10)
	_turned(b, [r * 0.62, 0, r * 0.5, r * 0.3, 0.0, r * 0.52], x - r * 0.1, y + 0.012, z - r * 0.15, [Color(0.98, 0.96, 0.88), Color(0.95, 0.74, 0.24), Color(0.2, 0.13, 0.12)][k % 3], MB.COL, 6)
	if k % 3 != 1:
		_ball(b, r * 0.26, x + r * 0.42, y + 0.014, z + r * 0.42, Color(0.95, 0.84, 0.68), MB.COL, 1.2)
	else:
		for s: float in [-1.0, 1.0]:
			b.box(r * 0.4, r * 0.3, r * 0.3, x + s * r * 0.36, y + 0.014, z + r * 0.42, Color(0.62, 0.7, 0.3), MB.COL, Vector3(0, s * 0.5, 0))

# ---------- Datuk Kong ----------

## Roadside shrine of the Datuk Kong (拿督公), a guardian spirit of the place whom the Chinese of Malaysia honour as a Malay and a
## Muslim: a limewashed plinth girt with yellow cloth, and on it a little yellow house under a red roof. Tea, fruit and betel stand
## before him, never pork or wine.
static func datuk_kong(b: MB) -> void:
	# plinth, damp and mossy at the foot
	var lime := Color(1.0, 0.97, 0.9)
	b.box(0.81, 0.055, 0.79, 0, 0.34, 0, lime, MB.LIMEWASH, Vector3.ZERO, 0.08)
	for f in 4:
		var old := Models._h_in(b, 0, 0, 0, f * PI * 0.5)
		var ln := 0.76 if f % 2 == 0 else 0.74
		var out := 0.37 if f % 2 == 0 else 0.38
		Models._h_card(b, ln, 0.34, 0, 0, out, lime, MB.LIMEWASH, 0.0, 0.0)
		var s := b._buf(MB.LIMEWASH)
		for lay in 2:   # the damp creeping up, then the moss
			var i0 := s.v.size()
			var pts := PackedVector3Array()
			for k in 10:
				var up: float = [0.15, 0.055][lay] * (0.75 + 0.4 * Models._w_h(k + f * 13, 3 + lay))
				pts.append(Vector3(ln * (k / 9.0 - 0.5), up, out + 0.001 + 0.0015 * lay))
			Models._h_strip(b, pts, 0.02, FRONT, [Color(0.6, 0.57, 0.46), Color(0.27, 0.32, 0.16)][lay], MB.LIMEWASH)
			for k in 10:
				s.v[i0 + k * 2 + 1] = b.base * Vector3(pts[k].x, 0.0, pts[k].z)
				s.c[i0 + k * 2] = lime if lay == 0 else Color(0.74, 0.71, 0.59)
		for q in 3:   # a streak or two of rain from under the slab
			var x := (Models._w_h(q + f * 5, 8) - 0.5) * 0.66
			Models._w_poly(b, PackedVector3Array([Vector3(x - 0.007, 0.225, out + 0.002), Vector3(x + 0.007, 0.225, out + 0.002), Vector3(x + 0.002, 0.18 - 0.1 * Models._w_h(q, f + 4), out + 0.002)]), Color(0.84, 0.8, 0.71), MB.LIMEWASH, FRONT)
		b.base = old
	var tuft := Color(0.36, 0.5, 0.2)
	for q: Array in [[-0.37, 0.4, 3], [0.4, 0.3, 4], [0.24, 0.41, 9]]:
		Models._w_blades(b, q[0], 0, q[1], 3, 0.1, q[2], tuft, 0.03)
	for q: Array in [[-0.12, 0.44, 0.4], [0.3, 0.45, 2.0], [0.45, 0.02, 1.1]]:   # fallen leaves
		_flatleaf(b, q[0], 0.012, q[1], 0.055, 0.026, Color(0.72, 0.4, 0.18), q[2])
	# the yellow cloth, in folds, knotted at the front
	var yel := Color(1.0, 0.66, 0.08)
	b.box(0.775, 0.085, 0.755, 0, 0.222, 0, yel, MB.CLOTH, Vector3.ZERO, 0.12)
	for y: float in [0.232, 0.258, 0.284]:
		b.box(0.785, 0.013, 0.765, 0, y, 0, yel.lightened(0.12), MB.COTTON, Vector3.ZERO, 0.4)
	b.box(0.07, 0.07, 0.03, -0.05, 0.232, 0.392, yel.darkened(0.06), MB.CLOTH, Vector3(0, 0, 0.5))
	b.sway = 0.1
	for q: Array in [[-0.085, 0.2, 0.0], [-0.03, 0.245, 0.006]]:   # the two ends
		var x: float = q[0]
		var y: float = q[1]
		var pts := PackedVector3Array([Vector3(x + 0.02, 0.25, 0.4), Vector3(x + 0.055, 0.25, 0.4), Vector3(x + 0.05, 0.25 - y * 0.55, 0.405 + float(q[2])), Vector3(x + 0.07, 0.25 - y * 0.82, 0.402), Vector3(x + 0.035, 0.25 - y, 0.4), Vector3(x + 0.002, 0.25 - y * 0.8, 0.404 + float(q[2]))])
		Models._w_poly(b, pts, yel.lightened(0.16 if x < -0.05 else 0.05), MB.CLOTH, FRONT)
	b.sway = 0.0
	# the house: panelled foot, floor, corner posts, walls
	var hz := -0.08
	var fy := 0.535
	b.box(0.66, 0.022, 0.54, 0, 0.395, hz, OCHRE.darkened(0.12), MB.WOOD)
	b.box(0.62, 0.1, 0.5, 0, 0.41, hz, OCHRE, MB.WOOD, Vector3.ZERO, 0.12)
	b.box(0.68, 0.03, 0.56, 0, 0.505, hz, OCHRE.lightened(0.1), MB.WOOD)
	for x: float in [-0.215, 0.215]:   # red plaques
		Models._h_card(b, 0.17, 0.076, x, 0.425, hz + 0.252, GILT, MB.WOOD)
		Models._h_card(b, 0.154, 0.06, x, 0.433, hz + 0.255, RED, MB.WOOD)
		for k in 2:   # 出入平安: safe going out and coming in
			_brush(b, "出入平安"[k + (0 if x < 0.0 else 2)], 0.048, x + (k - 0.5) * 0.066, 0.463, hz + 0.258, GILT)
	var inner := Color(0.36, 0.05, 0.05)
	b.box(0.5, 0.47, 0.02, 0, fy, hz - 0.21, OCHRE, MB.WOOD, Vector3.ZERO, 0.1)
	Models._h_card(b, 0.5, 0.47, 0, fy, hz - 0.198, inner.lightened(0.1), MB.WOOD)
	for s: float in [-1.0, 1.0]:
		b.box(0.02, 0.47, 0.38, s * 0.262, fy, hz, OCHRE, MB.WOOD, Vector3.ZERO, 0.1)
		var old := Models._h_in(b, s * 0.25, fy, hz, -s * PI * 0.5)
		Models._h_card(b, 0.38, 0.47, 0, 0, 0, inner, MB.WOOD)
		b.base = old
		for z: float in [hz + 0.195, hz - 0.195]:
			b.box(0.066, 0.47, 0.066, s * 0.25, fy, z, OCHRE.lightened(0.05), MB.WOOD, Vector3.ZERO, 0.1)
			b.box(0.082, 0.03, 0.082, s * 0.25, fy, z, OCHRE.darkened(0.06), MB.WOOD)
			b.box(0.08, 0.02, 0.08, s * 0.25, fy + 0.44, z, OCHRE.lightened(0.16), MB.WOOD)
		# couplet on the front post
		Models._h_card(b, 0.046, 0.345, s * 0.25, fy + 0.045, hz + 0.23, RED, MB.WOOD)
		for k in 7:
			Models._h_glyph(b, s * 0.25, fy + 0.341 - k * 0.0465, hz + 0.232, k + (2 if s > 0.0 else 5), GOLD, MB.GOLD, 0.36)
		# side wall: moulded panel, the diamond of good fortune between two pairs of curls
		old = Models._h_in(b, s * 0.273, fy, hz, s * PI * 0.5)
		var line := OCHRE.darkened(0.3)
		for x: float in [-0.135, 0.135]:
			Models._h_card(b, 0.009, 0.345, x, 0.05, 0.002, line)
		for y: float in [0.05, 0.386]:
			Models._h_card(b, 0.279, 0.009, 0, y, 0.002, line)
		ModelsBorneo._dia(b, 0, 0.222, 0.003, 0.176, 0.21, GILT)
		ModelsBorneo._dia(b, 0, 0.222, 0.006, 0.144, 0.172, RED)
		_brush(b, "福", 0.075, 0, 0.222, 0.009, GILT)
		for up: float in [-1.0, 1.0]:
			for q: float in [-1.0, 1.0]:
				var cp := PackedVector2Array()
				for k in 7:
					var a := k * 0.85
					cp.append(Vector2(q * (0.034 - cos(a) * (0.026 - 0.003 * k)), 0.222 + up * (0.133 - sin(a) * (0.024 - 0.0026 * k))))
				ModelsBorneo._rib(b, cp, 0.009, 0.005, 0.003, line)
		b.base = old
	# lintel and signboard, the scalloped valance, red curtains drawn aside
	b.box(0.44, 0.18, 0.036, 0, 0.828, hz + 0.2, OCHRE, MB.WOOD, Vector3.ZERO, 0.06)
	b.box(0.302, 0.134, 0.04, 0, 0.826, hz + 0.236, GILT, MB.WOOD, Vector3.ZERO, 0.05)
	Models._h_card(b, 0.264, 0.098, 0, 0.844, hz + 0.257, RED, MB.WOOD, 1.0, 0.0)
	_words(b, "拿督公", 0.226, 0, 0.893, hz + 0.2595, GILT)
	var s2 := b._buf(MB.WOOD)
	for lay in 2:
		var pts := PackedVector3Array()
		var i0 := s2.v.size()
		for k in 21:
			pts.append(Vector3((k / 20.0 - 0.5) * 0.436, 0.832, hz + 0.22 - 0.006 * lay))
		Models._h_strip(b, pts, 0.01, FRONT, GILT if lay == 0 else Color(0.6, 0.3, 0.06), MB.WOOD)
		for k in 21:
			var u := absf(k / 10.0 - 1.0)
			s2.v[i0 + k * 2 + 1] = b.base * Vector3(pts[k].x, 0.8 - 0.11 * pow(u, 2.6) - 0.022 * absf(sin(k * PI * 0.25)) - 0.009 * lay, pts[k].z)
	_ball(b, 0.013, 0, 0.772, hz + 0.226, GOLD, MB.GOLD)
	for s: float in [-1.0, 1.0]:
		Models._w_poly(b, PackedVector3Array([Vector3(s * 0.225, 0.84, hz + 0.18), Vector3(s * 0.06, 0.84, hz + 0.18), Vector3(s * 0.12, 0.74, hz + 0.18), Vector3(s * 0.165, 0.665, hz + 0.18), Vector3(s * 0.178, fy, hz + 0.18), Vector3(s * 0.225, fy, hz + 0.18)]), Color(0.72, 0.09, 0.08), MB.CLOTH, FRONT)
		b.box(0.05, 0.012, 0.012, s * 0.198, 0.66, hz + 0.184, GOLD, MB.GOLD)
	# within: a stone wrapped in yellow stands for him; two candles burn at the front
	b.box(0.36, 0.06, 0.13, 0, fy, hz - 0.125, RED, MB.WOOD)
	b.box(0.37, 0.012, 0.14, 0, fy + 0.06, hz - 0.125, GOLD, MB.GOLD)
	_turned(b, [0.045, 0, 0.055, 0.04, 0.042, 0.095, 0.0, 0.125], 0, fy + 0.07, hz - 0.13, Color(0.4, 0.4, 0.38), MB.STONE, 7)
	_band(b, 0.06, 0.03, 0, fy + 0.09, hz - 0.13, yel, 7, MB.CLOTH, 0.055)
	_candle(b, -0.185, fy, hz + 0.165, 0.05, 0.011)
	_candle(b, 0.12, fy, hz + 0.17, 0.05, 0.011)
	# censer with three joss sticks, tea in cups
	_turned(b, [0.022, 0, 0.038, 0.014, 0.042, 0.036, 0.034, 0.05, 0.041, 0.056, 0.032, 0.056], 0.045, fy, hz + 0.13, Color(0.5, 0.06, 0.05), MB.GLAZE, 8)
	Models._w_disc(b, Vector3(0.045, fy + 0.058, hz + 0.13), Vector3.UP, 0.032, Color(0.8, 0.76, 0.68), MB.COL, 8)
	_joss(b, 0.045, fy + 0.055, hz + 0.13, 0.13)
	for k in 3:
		_cup(b, -0.135 + k * 0.045, fy, hz + 0.16)
	# a little red ladder for him to come down by
	for s: float in [-1.0, 1.0]:
		b.tube(PackedVector3Array([Vector3(-0.09 + s * 0.045, 0.4, 0.33), Vector3(-0.09 + s * 0.045, 0.565, hz + 0.262)]), 0.009, RED, MB.WOOD, 4, -1.0, 0.1, false)
	for k in 6:
		var t := (k + 0.5) / 6.0
		b.box(0.09, 0.008, 0.014, -0.09, lerpf(0.4, 0.565, t), lerpf(0.33, hz + 0.262, t), RED.lightened(0.06), MB.WOOD)
	# fruit, and betel leaf with its little casket, on the plinth
	_bananas(b, -0.34, 0.393, 0.31, 0.1, 1.35)
	b.cyl(0.062, 0.042, 0.016, 0.27, 0.395, 0.3, Color(0.97, 0.96, 0.92), MB.CLAY, 8)
	for q: Array in [[0.247, 0.286, 0.0], [0.293, 0.286, 0.0], [0.27, 0.325, 0.0], [0.27, 0.299, 0.034]]:
		_ball(b, 0.0235, q[0], 0.41 + float(q[2]), q[1], Color(0.98, 0.5, 0.08))
	b.box(0.07, 0.034, 0.045, 0.1, 0.395, 0.325, Color(0.5, 0.2, 0.1), MB.WOOD)
	b.box(0.074, 0.01, 0.049, 0.1, 0.429, 0.325, GOLD, MB.GOLD)
	_flatleaf(b, 0.095, 0.441, 0.33, 0.07, 0.04, LEAFG.lightened(0.1), 0.5)
	# hipped skirt of red tiles, a gabled roof on it, and a second small roof-shaped crest over the ridge
	var ey := 1.012
	b.box(0.62, 0.014, 0.5, 0, ey - 0.012, hz, OCHRE.darkened(0.15), MB.WOOD)
	var t0 := b._buf(MB.TILE).v.size()
	Models._h_loft(b, 0.86, 0.68, 0.52, 0.32, 0.13, 0, ey, hz, TILER, MB.TILE, 0.5, 0.085, 0.0, 0.25)
	_lip(b, 0.86, 0.68, 0, ey, hz, 0.085, 0.022, GOLD, 7)
	_hips(b, 0.86, 0.68, 0.52, 0.32, 0.13, 0, ey, hz, 0.085, TILER.darkened(0.12), 0.0135, 0.062)
	b.roof(0.55, 0.14, 0.35, 0, ey + 0.12, hz, TILER, false, 0.35, 0.0, 0.0, 0.02, MB.TILE, true, OCHRE, 0.004)
	_fine(b, MB.TILE, t0, 1.9)
	for s: float in [-1.0, 1.0]:   # gilt verges and a boss in each gable
		b.tube(PackedVector3Array([Vector3(s * 0.278, ey + 0.126, hz + 0.178), Vector3(s * 0.278, ey + 0.174, hz + 0.09), Vector3(s * 0.278, ey + 0.262, hz), Vector3(s * 0.278, ey + 0.174, hz - 0.09), Vector3(s * 0.278, ey + 0.126, hz - 0.178)]), 0.011, GOLD, MB.GOLD, 3, -1.0, 0.2, false)
		Models._w_disc(b, Vector3(s * 0.277, ey + 0.18, hz), Vector3(s, 0, 0), 0.03, GOLD, MB.GOLD, 8)
	_crest(b, 0.48, 0.62, 0.09, 0.09, 0.034, ey + 0.245, hz, TILER)

# ---------- beduk ----------

## The great drum (beduk) in its roofed stand, with a wooden slit drum (kerantung) beside it and the padded striker on a peg.
static func beduk(b: MB) -> void:
	var post := Color(0.4, 0.24, 0.14)
	var trim := Color(0.93, 0.74, 0.38)
	var green := Color(0.12, 0.42, 0.33)
	b.box(0.86, 0.05, 0.84, 0, 0, 0, GRANITE, MB.STONE)
	b.box(0.78, 0.025, 0.76, 0, 0.05, 0, Color(0.72, 0.36, 0.25), MB.BRICK)
	for c: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		b.box(0.09, 0.045, 0.09, c.x * 0.29, 0.075, c.y * 0.3, LIME, MB.PLASTER)
		b.box(0.054, 0.75, 0.054, c.x * 0.29, 0.11, c.y * 0.3, post, MB.WOOD)
	for s: float in [-1.0, 1.0]:
		b.box(0.04, 0.05, 0.64, s * 0.29, 0.79, 0, post.lightened(0.08), MB.WOOD)   # wall plates
		b.box(0.7, 0.05, 0.04, 0, 0.75, s * 0.3, post.lightened(0.08), MB.WOOD)
		b.box(0.6, 0.036, 0.036, 0, 0.7, s * 0.17, post.lightened(0.12), MB.WOOD)   # the drum hangs from these two
		var old := Models._h_in(b, 0, 0, 0, 0.0 if s > 0.0 else PI)
		b.box(0.54, 0.09, 0.02, 0, 0.1, 0.3, trim, MB.CARVE)   # carved rail under the drum
		b.box(0.56, 0.018, 0.034, 0, 0.19, 0.3, post, MB.WOOD)
		for q: float in [-1.0, 1.0]:   # carved brackets
			Models._w_poly(b, PackedVector3Array([Vector3(q * 0.262, 0.75, 0.315), Vector3(q * 0.262, 0.62, 0.315), Vector3(q * 0.225, 0.69, 0.315), Vector3(q * 0.14, 0.75, 0.315)]), trim, MB.CARVE, FRONT)
		b.base = old
		old = Models._h_in(b, 0, 0, 0, s * PI * 0.5)
		b.box(0.54, 0.07, 0.02, 0, 0.1, 0.29, trim, MB.CARVE)
		b.box(0.56, 0.018, 0.034, 0, 0.17, 0.29, post, MB.WOOD)
		b.base = old
	# the drum: a hollowed trunk, buffalo hide pegged over the mouth
	var dy := 0.45
	var body := Color(0.62, 0.3, 0.15)
	var hide := Color(0.96, 0.7, 0.42)
	var side := Vector3(PI * 0.5, 0, 0)
	_turned(b, [0.165, 0, 0.196, 0.1, 0.208, 0.26, 0.203, 0.42, 0.19, 0.56], 0, dy, -0.28, body, MB.WOOD, 16, side, 0.15)
	var keep := b.base
	b.base = keep * Transform3D(Basis.from_euler(side), Vector3(0, dy, -0.28))
	for q: Array in [[0.5, 0.062, 0.2, 0.193, hide.darkened(0.16)], [0.0, 0.05, 0.17, 0.188, hide.darkened(0.2)]]:   # the hide drawn over the rim at both ends
		_band(b, q[2], q[1], 0, q[0], 0, q[4], 16, MB.LEATHER, q[3])
	for q: Array in [[0.1, 0.2], [0.42, 0.207]]:
		_band(b, q[1], 0.024, 0, q[0], 0, Color(0.84, 0.68, 0.4), 16, MB.WEAVE)
	_band(b, 0.2105, 0.05, 0, 0.235, 0, green, 16, MB.WOOD)
	for y: float in [0.225, 0.29]:
		_band(b, 0.2115, 0.01, 0, y, 0, trim, 16, MB.WOOD)
	for k in 12:   # pegs
		var a := TAU * (k + 0.5) / 12.0
		b.box(0.017, 0.045, 0.017, cos(a) * 0.202, 0.475, sin(a) * 0.202, post.darkened(0.2), MB.WOOD)
	b.base = keep
	for q: Array in [[0.194, 0.0, hide.darkened(0.1)], [0.16, 0.002, hide], [0.075, 0.004, Color(0.6, 0.38, 0.22)]]:
		Models._w_disc(b, Vector3(0, dy, 0.283 + float(q[1])), FRONT, q[0], q[2], MB.LEATHER, 16)
	for z: float in [-0.17, 0.155]:   # ropes up to the bearers
		for s: float in [-1.0, 1.0]:
			b.tube(PackedVector3Array([Vector3(s * 0.2, dy + 0.02, z), Vector3(s * 0.185, dy + 0.13, z), Vector3(s * 0.15, 0.74, z)]), 0.011, Color(0.86, 0.72, 0.46), MB.ROPE, 4, -1.0, 0.2, false)
	# the slit drum hung at the front corner
	var kx := -0.395
	var kz := 0.33
	b.box(0.17, 0.03, 0.03, -0.35, 0.72, kz, post, MB.WOOD)
	b.tube(PackedVector3Array([Vector3(kx, 0.72, kz), Vector3(kx, 0.6, kz)]), 0.007, Color(0.86, 0.72, 0.46), MB.ROPE, 3, -1.0, 0.2, false)
	_turned(b, [0.012, 0, 0.05, 0.02, 0.06, 0.08, 0.06, 0.3, 0.046, 0.345, 0.02, 0.38], kx, 0.225, kz, Color(0.72, 0.48, 0.26), MB.WOOD, 10)
	var old2 := Models._h_in(b, kx, 0, kz, PI * 0.25)
	b.box(0.022, 0.22, 0.012, 0, 0.3, 0.054, Color(0.14, 0.08, 0.05), MB.WOOD)
	b.base = old2
	for y: float in [0.27, 0.54]:
		_band(b, 0.0625, 0.014, kx, y, kz, green, 10, MB.WOOD)
	# the padded striker on its peg
	var px := 0.29
	b.box(0.016, 0.016, 0.06, px, 0.6, 0.35, trim, MB.WOOD)
	b.tube(PackedVector3Array([Vector3(px, 0.64, 0.355), Vector3(px + 0.012, 0.34, 0.36)]), 0.0135, Models.WL, MB.WOOD, 5)
	_turned(b, [0.012, 0, 0.034, 0.02, 0.034, 0.075, 0.014, 0.095], px + 0.012, 0.27, 0.36, Color(0.86, 0.2, 0.13), MB.CLOTH, 8)
	# roof: shingles, gable screens of rising rays, bargeboards, fretwork under the eaves
	var ey := 0.85
	var rh := 0.27
	var hw := 0.42
	var t0 := b._buf(MB.SHINGLE).v.size()
	b.roof(0.9, rh, hw * 2.0, 0, ey, 0, Color(0.5, 0.31, 0.21), true, 0.35, 0.012, 0.0, 0.03, MB.SHINGLE, true, Color(0.72, 0.45, 0.25), 0.08)
	_fine(b, MB.SHINGLE, t0, 1.6)
	for f in 2:
		var old := Models._h_in(b, 0, ey, 0, PI * f)
		Models._h_tri(b, 0.5, 0.17, 0, 0.02, 0.374, green)
		for k in 7:   # tebar layar: the rays of the rising sun
			var a := PI * (k + 1) / 8.0
			var ln := 0.165 / maxf(sin(a) + absf(cos(a)) * 0.66, 0.5)
			ModelsBorneo._rib(b, PackedVector2Array([Vector2(cos(a), sin(a)) * 0.035 + Vector2(0, 0.022), Vector2(cos(a), sin(a)) * ln + Vector2(0, 0.022)]), 0.01, 0.024, 0.378, trim)
		var sun := PackedVector3Array()
		for k in 7:
			sun.append(Vector3(cos(PI * k / 6.0) * 0.045, 0.022 + sin(PI * k / 6.0) * 0.045, 0.381))
		Models._w_poly(b, sun, GOLD, MB.GOLD, FRONT)
		b.box(0.72, 0.035, 0.03, 0, -0.012, 0.37, trim, MB.WOOD)
		for s: float in [-1.0, 1.0]:
			var pts := PackedVector3Array()
			for k in 6:
				var v := k / 5.0
				pts.append(Vector3(s * hw * (1.0 - v), rh * pow(v, 1.35) + 0.012 * v + 0.006, 0.456))
			Models._h_strip(b, pts, 0.046, FRONT, trim, MB.WOOD)
			b.tube(PackedVector3Array([Vector3(s * 0.03, rh, 0.44), Vector3(-s * 0.03, rh + 0.085, 0.44), Vector3(-s * 0.045, rh + 0.135, 0.44)]), 0.015, trim, MB.WOOD, 4, 0.009)
		b.base = old
		old = Models._h_in(b, 0, ey, 0, PI * (f + 0.5))
		Models._h_card(b, 0.88, 0.022, 0, -0.026, hw + 0.002, trim, MB.WOOD)
		for k in 14:   # each tooth with a round eye cut in it
			var x := ((k + 0.5) / 14.0 - 0.5) * 0.88
			Models._w_poly(b, PackedVector3Array([Vector3(x - 0.0314, -0.026, hw + 0.002), Vector3(x + 0.0314, -0.026, hw + 0.002), Vector3(x + 0.025, -0.05, hw + 0.002), Vector3(x, -0.072, hw + 0.002), Vector3(x - 0.025, -0.05, hw + 0.002)]), trim, MB.LEAF, FRONT)
			ModelsBorneo._dia(b, x, -0.04, hw + 0.004, 0.02, 0.026, green)
		b.base = old

# ---------- kuil kecil ----------

## Vel, the spear of Murugan, standing in its stone.
static func _vel(b: MB, x: float, y: float, z: float, s: float) -> void:
	b.box(0.1 * s, 0.05 * s, 0.09 * s, x, y, z, Color(0.34, 0.33, 0.33), MB.STONE)
	b.cyl(0.011 * s, 0.013 * s, 0.26 * s, x, y + 0.05 * s, z, BRASS, MB.GOLD, 5)
	_ball(b, 0.022 * s, x, y + 0.27 * s, z, BRASS, MB.GOLD)
	b.extrude(PackedVector2Array([Vector2(0, 0), Vector2(0.038, 0.04) * s, Vector2(0.052, 0.085) * s, Vector2(0.034, 0.135) * s, Vector2(0, 0.2) * s, Vector2(-0.034, 0.135) * s, Vector2(-0.052, 0.085) * s, Vector2(-0.038, 0.04) * s]), 0.014 * s, x, y + 0.3 * s, z, Color(1.0, 0.82, 0.3), MB.GOLD)
	Models._w_disc(b, Vector3(x, y + 0.385 * s, z + 0.0085 * s), FRONT, 0.017 * s, Color(0.82, 0.08, 0.06), MB.COL, 7)   # a dab of kunkumam

## Wayside Tamil shrine: a striped base, a sanctum with the vel within, a small painted tower and its kalasam.
static func kuil_kecil(b: MB) -> void:
	var white := Color(0.97, 0.95, 0.89)
	var red := Color(0.78, 0.17, 0.12)
	var pink := Color(0.93, 0.42, 0.56)
	var blue := Color(0.2, 0.55, 0.78)
	var teal := Color(0.14, 0.62, 0.58)
	var yel := Color(0.98, 0.78, 0.2)
	var hz := -0.18
	# base in the red and white stripes of a temple wall, two steps in front
	b.box(0.8, 0.035, 0.6, 0, 0, hz, GRANITE, MB.STONE)
	b.box(0.74, 0.12, 0.54, 0, 0.035, hz, white, MB.LIMEWASH, Vector3.ZERO, 0.1)
	b.box(0.79, 0.03, 0.59, 0, 0.155, hz, red, MB.LIMEWASH)
	for f in 4:
		var old := Models._h_in(b, 0, 0.035, hz, PI * 0.5 * f)
		var ln := 0.74 if f % 2 == 0 else 0.54
		var n := 9 if f % 2 == 0 else 7
		for k in n:
			Models._h_card(b, ln / n * 0.5, 0.12, ((k + 0.5) / n - 0.5) * ln, 0, (0.27 if f % 2 == 0 else 0.37) + 0.002, red, MB.LIMEWASH)
		b.base = old
	b.box(0.3, 0.06, 0.16, 0, 0, 0.17, white, MB.LIMEWASH)
	b.box(0.3, 0.12, 0.08, 0, 0, 0.13, white, MB.LIMEWASH)
	for q: Array in [[0.06, 0.252], [0.12, 0.172]]:
		Models._h_card(b, 0.3, 0.016, 0, float(q[0]) - 0.02, q[1], red, MB.LIMEWASH)
	# sanctum, open at the front
	var y0 := 0.185
	var hh := 0.37
	var wall := Color(0.55, 0.82, 0.86)
	var zf := hz + 0.2
	b.box(0.44, hh, 0.03, 0, y0, hz - 0.185, wall, MB.LIMEWASH, Vector3.ZERO, 0.12)
	Models._h_card(b, 0.4, hh, 0, y0, hz - 0.168, Color(0.4, 0.08, 0.1), MB.LIMEWASH)
	for s: float in [-1.0, 1.0]:
		b.box(0.03, hh, 0.4, s * 0.205, y0, hz, wall, MB.LIMEWASH, Vector3.ZERO, 0.12)
		var old := Models._h_in(b, s * 0.189, y0, hz, -s * PI * 0.5)
		Models._h_card(b, 0.38, hh, 0, 0, 0, Color(0.34, 0.07, 0.09), MB.LIMEWASH)
		b.base = old
		b.box(0.05, hh, 0.03, s * 0.195, y0, zf - 0.015, wall, MB.LIMEWASH, Vector3.ZERO, 0.12)
		b.box(0.038, 0.32, 0.038, s * 0.172, y0, zf + 0.012, yel, MB.LIMEWASH, Vector3.ZERO, 0.1)   # door posts
		b.box(0.054, 0.022, 0.054, s * 0.172, y0 + 0.3, zf + 0.012, pink, MB.LIMEWASH)
		old = Models._h_in(b, s * 0.2205, y0, hz, s * PI * 0.5)   # false niche on the side
		Models._c_arch(b, 0.2, 0.27, 0, 0.02, 0.002, white, MB.LIMEWASH, 6)
		Models._c_arch(b, 0.16, 0.235, 0, 0.02, 0.005, pink, MB.LIMEWASH, 6)
		for k in 6:
			var a := TAU * k / 6.0
			ModelsBorneo._dia(b, cos(a) * 0.028, 0.12 + sin(a) * 0.028, 0.008, 0.032, 0.032, yel, MB.LIMEWASH)
		Models._w_disc(b, Vector3(0, 0.12, 0.011), FRONT, 0.016, red, MB.LIMEWASH, 6)
		for x: float in [-0.175, 0.175]:
			b.box(0.036, hh, 0.02, x, 0, 0.004, white, MB.LIMEWASH)
		b.base = old
	b.box(0.44, 0.055, 0.04, 0, y0 + 0.315, zf - 0.012, wall, MB.LIMEWASH)
	Models._h_card(b, 0.3, 0.036, 0, y0 + 0.325, zf + 0.0095, red, MB.LIMEWASH)
	for k in 5:
		ModelsBorneo._dia(b, (k - 2) * 0.055, y0 + 0.343, zf + 0.0125, 0.034, 0.026, yel, MB.LIMEWASH)
	# the tower: two storeys with their little pavilions, then the dome
	var y := y0 + hh
	b.box(0.52, 0.022, 0.48, 0, y, hz, white, MB.LIMEWASH)
	b.box(0.56, 0.026, 0.52, 0, y + 0.022, hz, pink, MB.LIMEWASH)
	y += 0.048
	for t in 2:
		var w: float = [0.4, 0.29][t]
		var d: float = [0.37, 0.27][t]
		var h: float = [0.105, 0.09][t]
		var cols: Array = [[teal, yel, red], [blue, pink, yel]][t]
		b.box(w, h, d, 0, y, hz, cols[0], MB.LIMEWASH, Vector3.ZERO, 0.12)
		for f in 4:
			var old := Models._h_in(b, 0, y, hz, PI * 0.5 * f)
			var ln := w if f % 2 == 0 else d
			var out := (d if f % 2 == 0 else w) * 0.5
			Models._c_arch(b, ln * 0.34, h * 0.98, 0, 0, out + 0.014, white, MB.LIMEWASH, 5)
			Models._c_arch(b, ln * 0.24, h * 0.8, 0, 0, out + 0.017, cols[1], MB.LIMEWASH, 5)
			Models._w_disc(b, Vector3(0, h * 0.38, out + 0.02), FRONT, h * 0.16, cols[2], MB.LIMEWASH, 6)
			for s: float in [-1.0, 1.0]:
				Models._h_card(b, ln * 0.13, h * 0.72, s * ln * 0.27, 0.006, out + 0.003, cols[1], MB.LIMEWASH)
			b.base = old
			var c: Vector2 = [Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(-1, 1)][f]   # corner pavilions
			var k2: float = [1.0, 0.78][t]
			_turned(b, [0.036 * k2, 0, 0.036 * k2, 0.05 * k2, 0.05 * k2, 0.062 * k2, 0.04 * k2, 0.095 * k2, 0.0, 0.135 * k2], c.x * w * 0.5, y, hz + c.y * d * 0.5, cols[2], MB.LIMEWASH, 6)
		b.box(w + 0.06, 0.018, d + 0.06, 0, y + h, hz, white, MB.LIMEWASH)
		b.box(w + 0.03, 0.018, d + 0.03, 0, y + h + 0.018, hz, cols[1], MB.LIMEWASH)
		y += h + 0.036
	_turned(b, [0.1, 0, 0.1, 0.035, 0.128, 0.05, 0.132, 0.085, 0.11, 0.135, 0.06, 0.175, 0.02, 0.19], 0, y, hz, Color(0.24, 0.66, 0.36), MB.LIMEWASH, 8, Vector3.ZERO, 0.15)
	_band(b, 0.134, 0.016, 0, y + 0.06, hz, yel, 8, MB.LIMEWASH)
	for f in 4:   # horseshoe gables of the dome
		var old := Models._h_in(b, 0, y, hz, PI * 0.5 * f)
		Models._c_arch(b, 0.1, 0.12, 0, 0.034, 0.126, yel, MB.LIMEWASH, 6)
		Models._c_arch(b, 0.062, 0.084, 0, 0.034, 0.129, red, MB.LIMEWASH, 6)
		b.base = old
	Models._c_kalasam(b, 0, y + 0.185, hz, 0.95, 6)
	# within: the vel, garlanded, and a small lamp
	_vel(b, 0, y0, zf + 0.0, 0.57)
	_candle(b, -0.09, y0, zf - 0.01, 0.02, 0.012)
	_candle(b, 0.09, y0, zf - 0.01, 0.02, 0.012)
	# garland of marigold and jasmine over the doorway
	var gy := y0 + 0.34
	var g0 := PackedVector3Array([Vector3(-0.172, gy - 0.17, zf + 0.036), Vector3(-0.172, gy - 0.08, zf + 0.037), Vector3(-0.17, gy, zf + 0.036), Vector3(-0.08, gy - 0.018, zf + 0.036), Vector3(0, gy - 0.024, zf + 0.036), Vector3(0.08, gy - 0.018, zf + 0.036), Vector3(0.17, gy, zf + 0.036), Vector3(0.172, gy - 0.08, zf + 0.037), Vector3(0.172, gy - 0.17, zf + 0.036)])
	for k in 8:
		for q in 2:
			var p := g0[k].lerp(g0[k + 1], (q + 0.5) * 0.5)
			b.box(0.028, 0.028, 0.022, p.x, p.y - 0.014, p.z, MARI if (k * 2 + q) % 3 else Color(1.0, 0.98, 0.92), MB.COL, Vector3(0, 0, 0.6 * k))
	# before the steps: a kolam, the brass lamp, offerings on a banana leaf, a trident
	Models._c_kolam(b, 0, 0.004, 0.36, 0.115, 1)
	_turned(b, [0.05, 0, 0.044, 0.014, 0.018, 0.026, 0.014, 0.06, 0.024, 0.075, 0.012, 0.09, 0.012, 0.2, 0.026, 0.212, 0.014, 0.224, 0.058, 0.25, 0.062, 0.262, 0.016, 0.262, 0.022, 0.285, 0.0, 0.325], 0.31, 0, 0.25, BRASS, MB.GOLD, 8)
	for k in 5:   # its five wicks
		var a := TAU * k / 5.0 + PI * 0.25
		b.lathe(PackedVector2Array([Vector2(0.007, 0), Vector2(0.0, 0.03)]), 0.31 + cos(a) * 0.05, 0.262, 0.25 + sin(a) * 0.05, FLAME, MB.GLOW if k == 0 else MB.FIRE, 4, Vector3.ZERO, 0.0, false)
	_flatleaf(b, -0.3, 0.012, 0.36, 0.3, 0.17, LEAFG, 0.35)
	_ball(b, 0.042, -0.36, 0.014, 0.35, Color(0.48, 0.3, 0.17), MB.THATCH)
	b.cyl(0.002, 0.014, 0.03, -0.36, 0.09, 0.35, Color(0.62, 0.44, 0.24), MB.PEEL, 4)
	_bananas(b, -0.29, 0.012, 0.38, -0.4, 1.15, 3)
	for k in 3:
		_ball(b, 0.013, -0.3 + 0.026 * k, 0.014, 0.31 + 0.004 * k, [MARI, red, Color(1.0, 0.98, 0.92)][k])
	var tx := -0.32
	var tz := 0.19
	b.box(0.07, 0.05, 0.07, tx, 0, tz, GRANITE, MB.STONE)
	b.cyl(0.008, 0.009, 0.42, tx, 0.04, tz, Color(0.32, 0.3, 0.3), MB.GOLD, 4)
	for s: float in [-1.0, 1.0]:
		b.tube(PackedVector3Array([Vector3(tx, 0.44, tz), Vector3(tx + s * 0.045, 0.46, tz), Vector3(tx + s * 0.05, 0.56, tz)]), 0.0075, Color(0.32, 0.3, 0.3), MB.GOLD, 3, 0.002)
	b.cyl(0.0, 0.012, 0.14, tx, 0.45, tz, Color(0.32, 0.3, 0.3), MB.GOLD, 4)
	for k in 2:   # limes stuck on its points
		_ball(b, 0.014, tx + (0.05 if k == 0 else -0.05), 0.54, tz, Color(0.75, 0.82, 0.2))

# ---------- sininggazanak ----------

## Sininggazanak: a hardwood figure set up at the edge of the fields for someone who left no heir. Plain and weathered, with rice,
## a jar and a small stand of bamboo before it.
static func sininggazanak(b: MB) -> void:
	# a corner of the rice field behind a low bund
	Models._w_poly(b, PackedVector3Array([Vector3(-0.47, 0.02, -0.47), Vector3(0.47, 0.02, -0.47), Vector3(0.47, 0.02, -0.19), Vector3(-0.47, 0.02, -0.1)]), Color(0.38, 0.5, 0.46), MB.PADDY, Vector3.UP)
	var bund := [[-0.48, -0.09], [-0.2, -0.13], [0.1, -0.14], [0.48, -0.18]]
	for k in 3:
		var p := Vector3(bund[k][0], 0, bund[k][1])
		var q := Vector3(bund[k + 1][0], 0, bund[k + 1][1])
		var up := Vector3(0, 0.05, 0)
		Models._w_poly(b, PackedVector3Array([p + Vector3(0, 0.0, 0.07), q + Vector3(0, 0.0, 0.07), q + up, p + up]), Color(0.46, 0.56, 0.24), MB.TURF, Vector3(0, 0.8, 0.6))
		Models._w_poly(b, PackedVector3Array([p + up, q + up, q - Vector3(0, 0, 0.055), p - Vector3(0, 0, 0.055)]), Color(0.42, 0.36, 0.24), MB.EARTH, Vector3(0, 0.8, -0.6))
	ModelsDecor._patch(b, 0.0, 0.012, 0.13, 0.31, Color(0.6, 0.48, 0.32), MB.EARTH, 14, 0.1, 4)
	var rows := [[-0.41, -0.23], [-0.27, -0.26], [-0.14, -0.28], [0.13, -0.28], [0.26, -0.27], [0.4, -0.29], [-0.36, -0.39], [-0.18, -0.4], [0.0, -0.4], [0.18, -0.4], [0.36, -0.4]]
	b.sway = 0.6
	for k in rows.size():
		for i in 4:
			var a := TAU * (i + Models._w_h(k, 5)) / 4.0
			var o := Vector3(rows[k][0], 0.0, rows[k][1])
			var d := Vector3(cos(a), 0, sin(a))
			var h := 0.24 + 0.05 * Models._w_h(k * 3 + i, 6)
			Props.blade(b, o + d * 0.008, o + d * 0.034 + Vector3(0, h, 0), Vector3(-d.z, 0, d.x) * 0.014, Color(0.4, 0.58, 0.2), Color(0.8, 0.72, 0.26), 0.6)
			if i % 2 == 0:   # the ear bends over with its weight
				var e := o + d * 0.028 + Vector3(0, h - 0.02, 0)
				var w := Vector3(-d.z, 0, d.x) * 0.011
				Models._w_poly(b, PackedVector3Array([e - w * 0.4, e + d * 0.03 + Vector3(0, 0.016, 0) - w, e + d * 0.055 - Vector3(0, 0.05, 0), e + d * 0.03 + Vector3(0, 0.016, 0) + w, e + w * 0.4]), Color(0.95, 0.72, 0.22), MB.LEAF, Vector3(d.x, 0.7, d.z))
	b.sway = 0.0
	# the figure, cut from one post: foot, legs, body, arms laid across it, head
	var old := ModelsDecor._in(b, 0, 0, 0.0, 0.0, 1.0)
	var c := HARD
	_turned(b, [0.118, 0, 0.112, 0.1, 0.104, 0.17, 0.0, 0.17], 0, 0, 0, c.darkened(0.14), MB.WOOD, 12, Vector3.ZERO, 0.4)
	for k in 5:   # stones wedging it
		var a := TAU * k / 5.0 + 0.4
		_turned(b, [0.05, 0, 0.044, 0.03, 0.026, 0.05 + 0.02 * Models._w_h(k, 9), 0.0, 0.055 + 0.02 * Models._w_h(k, 9)], cos(a) * 0.15, 0, sin(a) * 0.135, GRANITE.darkened(0.12 * Models._w_h(k, 2)), MB.STONE, 5)
	for s: float in [-1.0, 1.0]:
		_turned(b, [0.056, 0, 0.05, 0.04, 0.056, 0.13, 0.05, 0.2, 0.062, 0.32, 0.06, 0.38], s * 0.052, 0.17, 0, c, MB.WOOD, 9, Vector3.ZERO, 0.2)
		b.box(0.074, 0.036, 0.09, s * 0.052, 0.165, 0.05, c.lightened(0.04), MB.WOOD)
	ModelsBorneo._swell(b, ModelsDecor._pts([0, 0.5, 0, 0.56, 0, 0.68, 0, 0.82, 0, 0.89, 0, 0.93, 0, 0.955]), ModelsDecor._pts([0.108, 0.076, 0.114, 0.08, 0.108, 0.078, 0.128, 0.08, 0.13, 0.076, 0.1, 0.064, 0.05, 0.05]), [c], 14, MB.WOOD)
	for s: float in [-1.0, 1.0]:   # arms in low relief, the hands meeting over the belly
		b.tube(PackedVector3Array([Vector3(s * 0.085, 0.895, 0.0), Vector3(s * 0.122, 0.83, 0.02), Vector3(s * 0.12, 0.74, 0.045), Vector3(s * 0.09, 0.69, 0.07), Vector3(s * 0.045, 0.692, 0.085), Vector3(s * 0.006, 0.696, 0.086)]), 0.03, c.lightened(0.07), MB.WOOD, 6, 0.022, 0.25, false)
	# the head: broad, a straight nose left standing, two shallow cuts for the eyes; no more than that
	ModelsBorneo._swell(b, ModelsDecor._pts([0, 0.93, 0, 0.975, 0, 0.99, 0, 1.03, 0, 1.1, 0, 1.15, 0, 1.185, 0, 1.2]), ModelsDecor._pts([0.05, 0.05, 0.05, 0.05, 0.062, 0.066, 0.08, 0.08, 0.086, 0.082, 0.08, 0.078, 0.052, 0.052, 0.001, 0.001]), [c.lightened(0.05)], 14, MB.WOOD)
	b.box(0.02, 0.074, 0.024, 0, 1.046, 0.074, c.lightened(0.12), MB.WOOD)
	for s: float in [-1.0, 1.0]:
		b.box(0.026, 0.008, 0.01, s * 0.036, 1.078, 0.071, c.darkened(0.55), MB.COL)
	# a strip of black, red and gold cloth tied about the waist
	for q: Array in [[0.58, 0.05, Color(0.1, 0.08, 0.09)], [0.588, 0.01, Color(0.93, 0.7, 0.2)], [0.608, 0.012, Color(0.76, 0.12, 0.09)]]:
		var band := b._buf(MB.CLOTH)
		var i0 := band.v.size()
		_band(b, 1.0, q[1], 0, q[0], 0, q[2], 14, MB.CLOTH)
		var grow := 0.0 if float(q[1]) > 0.02 else 0.0025
		for k in range(i0, band.v.size()):
			var p := b.base.affine_inverse() * band.v[k]
			band.v[k] = b.base * Vector3(p.x * (0.118 + grow), p.y, p.z * (0.084 + grow))
	b.sway = 0.15
	Models._h_card(b, 0.046, 0.2, 0.072, 0.395, 0.074, Color(0.1, 0.08, 0.09), MB.CLOTH)
	Models._h_card(b, 0.046, 0.012, 0.072, 0.42, 0.0765, Color(0.93, 0.7, 0.2))
	Models._h_card(b, 0.046, 0.016, 0.072, 0.445, 0.0765, Color(0.76, 0.12, 0.09))
	Models._h_card(b, 0.046, 0.012, 0.072, 0.474, 0.0765, Color(0.93, 0.7, 0.2))
	b.sway = 0.0
	b.base = old
	# offering stand of bamboo: rice on a leaf, a bamboo cup, betel
	var sx := 0.34
	var sz := 0.1
	for q: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		b.cyl(0.0125, 0.0135, 0.32, sx + q.x * 0.095, 0, sz + q.y * 0.075, BAMBOO, MB.BAMBOO, 6, Vector3.ZERO, 0.35)
	b.box(0.25, 0.016, 0.2, sx, 0.27, sz, Color(0.82, 0.66, 0.38), MB.WEAVE)
	for s: float in [-1.0, 1.0]:
		b.box(0.26, 0.016, 0.016, sx, 0.262, sz + s * 0.1, BAMBOO.darkened(0.2), MB.BAMBOO)
		b.box(0.016, 0.016, 0.21, sx + s * 0.125, 0.262, sz, BAMBOO.darkened(0.2), MB.BAMBOO)
	b.box(0.2, 0.012, 0.012, sx, 0.12, sz + 0.075, BAMBOO.darkened(0.12), MB.BAMBOO)
	_flatleaf(b, sx - 0.02, 0.29, sz + 0.02, 0.2, 0.13, LEAFG, 0.3)
	b.cyl(0.014, 0.046, 0.034, sx - 0.03, 0.29, sz + 0.02, Color(0.98, 0.95, 0.86), MB.COL, 7)
	b.cyl(0.019, 0.019, 0.06, sx + 0.075, 0.286, sz - 0.03, Color(0.66, 0.68, 0.32), MB.BAMBOO, 7)
	_ball(b, 0.018, sx + 0.06, 0.288, sz + 0.05, Color(0.93, 0.66, 0.2))
	# a sheaf leaning by the post, a small brown jar
	b.tube(PackedVector3Array([Vector3(-0.25, 0.0, 0.17), Vector3(-0.215, 0.2, 0.12)]), 0.045, Color(0.88, 0.72, 0.32), MB.THATCH, 7, 0.028, 0.3, false)
	_band(b, 0.036, 0.022, -0.222, 0.165, 0.128, Color(0.62, 0.2, 0.13), 7)
	b.sway = 0.15
	for k in 9:
		var a := TAU * k / 9.0
		var o := Vector3(-0.215, 0.19, 0.12)
		var d := Vector3(cos(a), 0, sin(a))
		Models._w_poly(b, PackedVector3Array([o + d * 0.012, o + d * 0.05 + Vector3(-d.z * 0.018, 0.1, d.x * 0.018), o + d * 0.1 + Vector3(0, 0.07, 0), o + d * 0.05 + Vector3(d.z * 0.018, 0.085, -d.x * 0.018)]), Color(0.95, 0.75, 0.27).lightened(0.12 * (k % 2)), MB.LEAF, Vector3(d.x, 0.8, d.z))
	b.sway = 0.0
	_turned(b, [0.04, 0, 0.07, 0.05, 0.074, 0.09, 0.05, 0.13, 0.034, 0.142, 0.046, 0.158, 0.033, 0.157], -0.08, 0, 0.3, Color(0.42, 0.22, 0.12), MB.GLAZE, 11)
	Models._w_disc(b, Vector3(-0.08, 0.156, 0.3), Vector3.UP, 0.034, Color(0.1, 0.06, 0.05), MB.COL, 8)
	_band(b, 0.0745, 0.01, -0.08, 0.075, 0.3, Color(0.72, 0.48, 0.2), 11, MB.GLAZE)

# ---------- pandong ----------

## Pandong: the altar raised at an Iban feast: bamboo posts hung with pua kumbu, plates of offerings on a mat, a teresang beside it.
static func pandong(b: MB) -> void:
	var cx := 0.05
	var cz := -0.09
	var hw := 0.3
	var hd := 0.26
	ModelsDecor._patch(b, 0.0, 0.01, 0.0, 0.49, Color(0.62, 0.49, 0.32), MB.EARTH, 16, 0.07, 8)
	var green := Color(0.7, 0.66, 0.34)
	var top := 0.98
	for q: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		var h := top + (0.1 if q.y < 0.0 else 0.04)
		b.cyl(0.021, 0.024, h, cx + q.x * hw, 0, cz + q.y * hd, green, MB.BAMBOO, 8, Vector3.ZERO, 0.35)
		for y: float in [0.2, 0.62]:
			_band(b, 0.0255, 0.012, cx + q.x * hw, y, cz + q.y * hd, Color(0.5, 0.44, 0.2), 8, MB.ROPE)
		_band(b, 0.027, 0.045, cx + q.x * hw, top - 0.055, cz + q.y * hd, Color(0.42, 0.26, 0.14), 8, MB.WEAVE)
	for s: float in [-1.0, 1.0]:
		b.tube(PackedVector3Array([Vector3(cx - hw - 0.06, top - 0.03, cz + s * hd), Vector3(cx + hw + 0.05, top - 0.03, cz + s * hd)]), 0.0165, BAMBOO, MB.BAMBOO, 6)
		b.tube(PackedVector3Array([Vector3(cx + s * hw, top - 0.01, cz - hd - 0.05), Vector3(cx + s * hw, top - 0.01, cz + hd + 0.05)]), 0.0165, BAMBOO.darkened(0.08), MB.BAMBOO, 6)
	# shelf with a mat
	var fy := 0.4
	b.box(hw * 2.0 + 0.04, 0.024, hd * 2.0 + 0.04, cx, fy, cz, BAMBOO, MB.BAMBOO)
	b.box(hw * 2.0 - 0.06, 0.008, hd * 2.0 - 0.05, cx, fy + 0.024, cz, Color(0.7, 0.16, 0.12), MB.PANDAN)
	b.box(hw * 2.0 - 0.12, 0.006, hd * 2.0 - 0.11, cx, fy + 0.03, cz, Color(0.88, 0.74, 0.46), MB.PANDAN)
	# the cloths: round the foot of the altar on all sides, and up behind it on the two far ones
	for f in 4:
		var old := Models._h_in(b, cx, 0, cz, PI * 0.5 * f)
		var ln := (hw if f % 2 == 0 else hd) * 2.0
		var out := (hd if f % 2 == 0 else hw) + 0.024
		_pua(b, ln + 0.03, 0.31, 0, fy + 0.012, out, f, true, 0.13 if f < 2 else 0.24)
		b.base = old
	for q: Array in [[0.0, -hd, hw, 0.0, 1], [-hw, 0.0, hd, PI * 0.5, 2]]:   # each is seen from within and from behind
		for s in 2:
			var old := Models._h_in(b, cx + float(q[0]), 0, cz + float(q[1]), float(q[3]) + PI * s)
			_pua(b, float(q[2]) * 2.0 - 0.05, 0.47, 0, top - 0.04, 0.004, q[4], s == 0, 0.15 if s == 0 else 0.24)
			b.base = old
	# plates in two rows, a covered dish, a tall cup
	var py := fy + 0.036
	for q: Array in [[-0.19, 0.13, 0], [-0.03, 0.15, 1], [0.13, 0.13, 2], [-0.19, -0.05, 1], [-0.03, -0.04, 0], [0.13, -0.05, 1]]:
		_piring(b, cx + float(q[0]), py, cz + float(q[1]), 0.063, q[2])
	b.cyl(0.024, 0.02, 0.085, cx + 0.23, py, cz + 0.03, Color(0.68, 0.68, 0.34), MB.BAMBOO, 7)
	b.cyl(0.024, 0.02, 0.085, cx + 0.23, py, cz - 0.08, Color(0.68, 0.68, 0.34), MB.BAMBOO, 7)
	_flatleaf(b, cx + 0.23, py + 0.004, cz + 0.17, 0.1, 0.06, LEAFG.lightened(0.1), 0.8)
	# under the top rail: shredded young palm leaf (isang) and woven balls of palm
	b.sway = 0.25
	for f in 2:
		var old := Models._h_in(b, cx, top - 0.045, cz, PI * 0.5 * f)
		var ln := (hw if f == 0 else hd) * 2.0
		var out := hd if f == 0 else hw
		var n := 13 if f == 0 else 11
		for k in n:
			var x := ((k + 0.5) / n - 0.5) * (ln - 0.06)
			var l := 0.105 + 0.03 * Models._w_h(k + f * 20, 7)
			if k % 4 == 2:
				b.box(0.004, 0.05, 0.004, x, -0.05, out + 0.012, Color(0.9, 0.8, 0.5))
				b.box(0.042, 0.042, 0.042, x, -0.1, out + 0.012, Color(0.9, 0.8, 0.42), MB.PANDAN, Vector3(0.6, 0.78, 0))
				Models._w_poly(b, PackedVector3Array([Vector3(x - 0.012, -0.1, out + 0.012), Vector3(x + 0.012, -0.1, out + 0.012), Vector3(x, -0.15, out + 0.012)]), Color(0.78, 0.14, 0.1), MB.LEAF, FRONT)
				continue
			Models._w_poly(b, PackedVector3Array([Vector3(x - 0.018, 0, out + 0.014), Vector3(x + 0.018, 0, out + 0.014), Vector3(x + 0.013, -l * 0.6, out + 0.02), Vector3(x + 0.003, -l, out + 0.014), Vector3(x - 0.012, -l * 0.62, out + 0.02)]), Color(0.95, 0.86, 0.5).darkened(0.1 * (k % 2)), MB.LEAF, FRONT)
		b.base = old
	for s: float in [-1.0, 1.0]:   # sprays of palm leaf on the back posts
		for k in 4:
			b.frond(0.17, 0.035, 0.5, cx + s * hw, top + 0.09, cz - hd, TAU * k / 4.0 + 0.6, 0.9, Color(0.72, 0.74, 0.32), Color(0.95, 0.85, 0.45))
	b.sway = 0.0
	# the teresang, with its share, and the jar
	_teresang(b, -0.375, 0.33, 0.8, 0.1)
	_piring(b, -0.375, 0.692, 0.33, 0.05, 0)
	b.sway = 0.15
	var old3 := Models._h_in(b, -0.375, 0, 0.33, PI * 0.25)
	Models._h_card(b, 0.055, 0.15, 0, 0.36, 0.024, Color(0.5, 0.11, 0.08), MB.CLOTH)
	for y: float in [0.375, 0.43, 0.485]:
		ModelsBorneo._dia(b, 0, y, 0.027, 0.036, 0.034, Color(0.94, 0.84, 0.64))
	b.base = old3
	b.sway = 0.0
	_turned(b, [0.052, 0, 0.09, 0.07, 0.096, 0.13, 0.07, 0.19, 0.045, 0.21, 0.06, 0.232, 0.044, 0.231], 0.33, 0, 0.36, Color(0.44, 0.23, 0.12), MB.GLAZE, 12)
	Models._w_disc(b, Vector3(0.33, 0.23, 0.36), Vector3.UP, 0.046, Color(0.1, 0.06, 0.05), MB.COL, 9)
	_band(b, 0.098, 0.012, 0.33, 0.12, 0.36, Color(0.78, 0.54, 0.22), 12, MB.GLAZE)
	for k in 3:   # lugs on its shoulder
		var a := 0.4 + k * 1.3
		b.box(0.024, 0.026, 0.018, 0.33 + cos(a) * 0.084, 0.165, 0.36 + sin(a) * 0.084, Color(0.3, 0.15, 0.08), MB.GLAZE, Vector3(0, -a, 0))

# ---------- beside the house ----------

## Little roof with upswept corners: four slopes and the edge under them.
static func _caproof(b: MB, w: float, d: float, w1: float, h: float, x: float, y: float, z: float, flare: float, col: Color, mat: float, edge: Color, emat: float, drop: float) -> void:
	for side in 4:
		var old := Models._h_in(b, x, y, z, side * PI * 0.5)
		var hl := (w if side % 2 == 0 else d) * 0.5
		var hr := (d if side % 2 == 0 else w) * 0.5
		var tl := w1 * 0.5 if side % 2 == 0 else 0.0
		var tr := 0.0 if side % 2 == 0 else w1 * 0.5
		var pts := PackedVector3Array()
		var s := b._buf(mat)
		var i0 := s.v.size()
		var nn := (b.base.basis * Vector3(0, hr - tr, h)).normalized()
		for k in 5:
			var u := k * 0.5 - 1.0
			pts.append(Vector3(u * hl, flare * u * u, hr))
			for q in 3:   # eave, a hollow half way up, ridge
				var p := Vector3(lerpf(u * hl, u * tl, q * 0.5), lerpf(pts[k].y, h, q * 0.5) - (h * 0.1 if q == 1 else 0.0), lerpf(hr, tr, q * 0.5))
				s.v.append(b.base * p); s.n.append(nn); s.c.append(b._shaded(col, 0.82 + 0.09 * q))
				s.uv.append(Vector2(p.x, Vector2(hr - p.z, p.y).length()) * 1.9); s.uv2.append(Vector2(mat, 0))
		for k in 4:
			for q in 2:
				var a := i0 + k * 3 + q
				b._face(s, a, a + 3, a + 4)
				b._face(s, a, a + 4, a + 1)
		Models._h_strip(b, pts, drop, FRONT, edge, emat)
		b.base = old

## A water jar on its stand at the foot of the stairs, to wash one's feet before going up, and a small oil lamp on a stake.
static func _yard_melayu(b: MB) -> void:
	var x := -0.05
	for q: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		b.box(0.032, 0.1, 0.032, x + q.x * 0.105, 0, q.y * 0.105, Models.WD, MB.WOOD)
	b.box(0.28, 0.028, 0.28, x, 0.095, 0, Models.WL, MB.WOOD)
	var jar := Color(0.13, 0.4, 0.33)
	_turned(b, [0.07, 0, 0.118, 0.055, 0.134, 0.125, 0.115, 0.2, 0.08, 0.24, 0.1, 0.266], x, 0.123, 0, jar, MB.GLAZE, 11, Vector3.ZERO, 0.35)
	_band(b, 0.131, 0.02, x, 0.275, 0, Color(0.72, 0.62, 0.3), 11, MB.GLAZE, 0.126)
	_turned(b, [0.1, 0, 0.106, 0.014, 0.0, 0.016], x, 0.388, 0, Color(0.78, 0.58, 0.34), MB.WOOD, 11)
	# coconut-shell dipper laid across the lid
	_turned(b, [0.014, 0, 0.042, 0.016, 0.046, 0.04, 0.036, 0.038, 0.0, 0.014], x - 0.03, 0.403, 0.02, Color(0.36, 0.2, 0.12), MB.WOOD, 7)
	b.tube(PackedVector3Array([Vector3(x, 0.434, 0.025), Vector3(x + 0.155, 0.42, 0.065)]), 0.009, Color(0.86, 0.66, 0.38), MB.WOOD, 3)
	for q: Array in [[0.02, 0.2, 0.07], [-0.14, 0.195, 0.05]]:   # wet flat stones
		_turned(b, [float(q[2]) + 0.006, 0, q[2], 0.016, 0.0, 0.018], q[0], 0, q[1], GRANITE.darkened(0.2), MB.STONE, 7)
	# pelita
	b.box(0.024, 0.5, 0.024, 0.19, 0, 0.1, Models.WD, MB.WOOD)
	_turned(b, [0.012, 0, 0.036, 0.012, 0.036, 0.018, 0.0, 0.018], 0.19, 0.496, 0.1, Color(0.7, 0.5, 0.3), MB.WOOD, 7)
	_turned(b, [0.022, 0, 0.034, 0.016, 0.026, 0.036, 0.0, 0.046], 0.19, 0.514, 0.1, BRASS, MB.GOLD, 6)
	b.lathe(PackedVector2Array([Vector2(0.008, 0), Vector2(0.019, 0.022), Vector2(0.0, 0.075)]), 0.19, 0.556, 0.1, FLAME, MB.GLOW, 5, Vector3.ZERO, 0.0, false)

## A household's own little red shrine to the Datuk Kong, on a concrete foot.
static func _yard_cina(b: MB) -> void:
	var z := -0.05
	b.box(0.38, 0.07, 0.4, 0, 0, 0.01, Color(0.78, 0.77, 0.73), MB.PLASTER)
	b.box(0.3, 0.03, 0.24, 0, 0.07, z, RED.darkened(0.2), MB.WOOD)
	var fy := 0.1
	b.box(0.27, 0.24, 0.016, 0, fy, z - 0.1, RED, MB.WOOD)
	Models._h_card(b, 0.24, 0.22, 0, fy, z - 0.09, Color(1.0, 0.62, 0.14), MB.WOOD)
	Models._h_card(b, 0.1, 0.14, 0, fy + 0.02, z - 0.087, RED, MB.WOOD)   # the red tablet
	Models._h_glyph(b, 0, fy + 0.055, z - 0.084, 0, GILT, MB.WOOD, 0.7)
	for s: float in [-1.0, 1.0]:
		b.box(0.018, 0.24, 0.19, s * 0.127, fy, z, RED, MB.WOOD, Vector3.ZERO, 0.12)
		b.box(0.033, 0.24, 0.033, s * 0.127, fy, z + 0.1, GILT, MB.WOOD, Vector3.ZERO, 0.1)
		var old := Models._h_in(b, s * 0.137, fy, z, s * PI * 0.5)
		ModelsBorneo._dia(b, 0, 0.12, 0.002, 0.11, 0.13, GILT, MB.WOOD)
		ModelsBorneo._dia(b, 0, 0.12, 0.004, 0.08, 0.098, RED, MB.WOOD)
		b.base = old
	b.box(0.25, 0.066, 0.024, 0, fy + 0.18, z + 0.1, RED, MB.WOOD)
	Models._h_card(b, 0.17, 0.052, 0, fy + 0.186, z + 0.1135, GILT)   # plaque
	Models._h_card(b, 0.154, 0.038, 0, fy + 0.193, z + 0.1155, RED)
	for k in 3:
		ModelsBorneo._dia(b, (k - 1) * 0.046, fy + 0.212, z + 0.1175, 0.03, 0.026, GILT, MB.WOOD)
	var ey := fy + 0.245
	_caproof(b, 0.42, 0.36, 0.2, 0.12, 0, ey, z, 0.05, TILER, MB.TILE, GILT, MB.WOOD, 0.022)
	b.tube(PackedVector3Array([Vector3(-0.155, ey + 0.17, z), Vector3(-0.1, ey + 0.122, z), Vector3(0.1, ey + 0.122, z), Vector3(0.155, ey + 0.17, z)]), 0.016, GILT, MB.WOOD, 3, -1.0, 0.2, false)
	# before it: incense, two cups of tea, an orange
	_turned(b, [0.022, 0, 0.038, 0.014, 0.034, 0.038, 0.0, 0.038], 0, 0.07, 0.125, BRASS, MB.GOLD, 7)
	_joss(b, 0, 0.105, 0.125, 0.11)
	for s: float in [-1.0, 1.0]:
		_turned(b, [0.011, 0, 0.017, 0.026, 0.0, 0.022], s * 0.07, 0.07, 0.15, Color(0.99, 0.97, 0.92), MB.COL, 5)
	_ball(b, 0.027, 0.135, 0.07, 0.125, Color(1.0, 0.45, 0.05))
	_candle(b, -0.07, fy, z + 0.05, 0.045, 0.01)

## Tulasi madam: holy basil in its striped planter, a lamp in the niche, a kolam before it.
static func _yard_india(b: MB) -> void:
	var white := Color(1.0, 0.98, 0.93)
	var red := Color(0.8, 0.15, 0.1)
	var yel := Color(1.0, 0.74, 0.16)
	var z := -0.075
	b.box(0.33, 0.045, 0.33, 0, 0, z, red, MB.LIMEWASH)
	b.box(0.23, 0.24, 0.23, 0, 0.045, z, white, MB.LIMEWASH, Vector3.ZERO, 0.08)
	for f in 4:
		var old := Models._h_in(b, 0, 0.045, z, PI * 0.5 * f)
		for k in 4:
			Models._h_card(b, 0.027, 0.24, (k - 1.5) * 0.06, 0, 0.117, red, MB.LIMEWASH)
		b.base = old
	b.box(0.3, 0.032, 0.3, 0, 0.285, z, yel, MB.LIMEWASH)
	b.box(0.26, 0.05, 0.26, 0, 0.317, z, white, MB.LIMEWASH)
	b.box(0.2, 0.006, 0.2, 0, 0.364, z, Color(0.3, 0.2, 0.13), MB.EARTH)
	# the lamp niche
	Models._c_arch(b, 0.14, 0.18, 0, 0.06, z + 0.119, yel, MB.LIMEWASH, 6)
	Models._c_arch(b, 0.1, 0.148, 0, 0.064, z + 0.121, Color(0.22, 0.08, 0.07), MB.COL, 6)
	b.box(0.14, 0.016, 0.055, 0, 0.047, z + 0.137, yel, MB.LIMEWASH)
	_turned(b, [0.018, 0, 0.012, 0.012, 0.034, 0.028, 0.0, 0.03], 0, 0.063, z + 0.14, BRASS, MB.GOLD, 7)
	b.lathe(PackedVector2Array([Vector2(0.006, 0), Vector2(0.014, 0.018), Vector2(0.0, 0.055)]), 0, 0.09, z + 0.142, FLAME, MB.GLOW, 4, Vector3.ZERO, 0.0, false)
	# basil: small leaves about a few stems, purple flower spikes over them
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	b.sway = 0.3
	b.box(0.014, 0.1, 0.014, 0, 0.365, z, Color(0.42, 0.28, 0.2), MB.WOOD)
	Props._mass(b, Vector3(0, 0.46, z), Vector3(0.125, 0.11, 0.125), 28, 0.09, ModelsDecor._pal(0.31, 0.62, 1.4), 0.0, 1.0, rng, 6)
	for k in 6:
		var a := TAU * k / 6.0 + 0.5
		var o := Vector3(cos(a) * 0.065, 0.575 + 0.02 * (k % 2), z + sin(a) * 0.065)
		b.tube(PackedVector3Array([o, o + Vector3(cos(a) * 0.025, 0.07, sin(a) * 0.025)]), 0.012, Color(0.6, 0.3, 0.6), MB.COL, 3, 0.003, 0.2, false)
	b.sway = 0.0
	Models._c_kolam(b, 0, 0.005, 0.165, 0.083, 1)

## The first stalks of the harvest, tied up under a cap of thatch for Bambarayon, the spirit of the rice.
static func _yard_kadazan(b: MB) -> void:
	for s: float in [-1.0, 1.0]:
		b.cyl(0.0135, 0.016, 0.54, s * 0.15, 0, -0.03, BAMBOO, MB.BAMBOO, 5, Vector3.ZERO, 0.35)
		_band(b, 0.018, 0.012, s * 0.15, 0.28, -0.03, Color(0.52, 0.42, 0.2), 5, MB.ROPE)
	for y: float in [0.13, 0.43]:
		b.tube(PackedVector3Array([Vector3(-0.19, y, -0.012), Vector3(0.19, y, -0.012)]), 0.0125, BAMBOO.darkened(0.1), MB.BAMBOO, 4)
	_caproof(b, 0.46, 0.34, 0.24, 0.17, 0, 0.51, -0.03, -0.012, Color(0.8, 0.64, 0.36), MB.THATCH, Color(0.62, 0.47, 0.25), MB.THATCH, 0.03)
	b.tube(PackedVector3Array([Vector3(-0.145, 0.682, -0.03), Vector3(0.145, 0.682, -0.03)]), 0.021, Color(0.56, 0.42, 0.24), MB.THATCH, 4)
	# the bundle: stalks tied twice, heavy ears hanging over the tie
	var straw := Color(0.92, 0.74, 0.32)
	_turned(b, [0.06, 0, 0.046, 0.07, 0.05, 0.14, 0.032, 0.27, 0.04, 0.31], 0, 0.06, 0.035, straw.darkened(0.08), MB.THATCH, 8, Vector3.ZERO, 0.3)
	for y: float in [0.13, 0.325]:
		_band(b, 0.052 if y < 0.2 else 0.038, 0.024, 0, y, 0.035, Color(0.74, 0.14, 0.09), 8)
	b.sway = 0.2
	for k in 13:
		var a := TAU * k / 13.0
		var d := Vector3(cos(a), 0, sin(a))
		var o := Vector3(0, 0.36, 0.035)
		var r := 0.1 + 0.03 * Models._w_h(k, 3)
		var side := Vector3(-d.z, 0, d.x) * 0.018
		var tip := o + d * r + Vector3(0, -0.075 - 0.03 * Models._w_h(k, 4), 0)
		Models._w_poly(b, PackedVector3Array([o + d * 0.01, o + d * r * 0.55 + side + Vector3(0, 0.05, 0), tip, o + d * r * 0.55 - side + Vector3(0, 0.05, 0)]), Color(1.0, 0.77, 0.24).darkened(0.14 * (k % 2)), MB.LEAF, Vector3(d.x, 0.9, d.z))
	b.sway = 0.0
	# jar and gourd at its foot
	_turned(b, [0.034, 0, 0.062, 0.042, 0.065, 0.08, 0.034, 0.122, 0.044, 0.136, 0.03, 0.135], 0.15, 0, 0.12, Color(0.46, 0.23, 0.12), MB.GLAZE, 8)
	Models._w_disc(b, Vector3(0.15, 0.134, 0.12), Vector3.UP, 0.031, Color(0.1, 0.06, 0.05), MB.COL, 6)
	_turned(b, [0.03, 0, 0.05, 0.025, 0.045, 0.06, 0.022, 0.09, 0.026, 0.115, 0.0, 0.145], -0.13, 0, 0.13, Color(0.86, 0.58, 0.24), MB.PEEL, 7)
	_band(b, 0.027, 0.014, -0.13, 0.082, 0.13, Color(0.3, 0.17, 0.1), 6)

## Teresang by the longhouse stairs or a family's own door, a strip of pua cloth tied to it.
static func _yard_iban(b: MB) -> void:
	_teresang(b, 0, -0.02, 0.74, 0.14, 7)
	_piring(b, 0, 0.638, -0.02, 0.072, 0)
	b.sway = 0.12
	var old := Models._h_in(b, 0, 0, -0.02, PI * 0.25)   # hung cornerwise, a plain back to it
	_pua(b, 0.18, 0.25, 0, 0.5, 0.026, 0, true, 0.11)
	Models._h_card(b, 0.18, 0.25, 0, 0.25, 0.024, Color(0.42, 0.1, 0.08), MB.LEAF)
	b.base = old
	b.sway = 0.0
	b.box(0.19, 0.018, 0.018, 0.018, 0.492, -0.002, BAMBOO, MB.BAMBOO, Vector3(0, PI * 0.25, 0))
	for k in 4:   # stones about the foot
		var a := TAU * k / 4.0 + 0.3
		_turned(b, [0.04, 0, 0.028, 0.035, 0.0, 0.04 + 0.02 * Models._w_h(k, 9)], cos(a) * 0.057, 0, -0.02 + sin(a) * 0.057, GRANITE.darkened(0.15 * Models._w_h(k, 2)), MB.STONE, 5)
