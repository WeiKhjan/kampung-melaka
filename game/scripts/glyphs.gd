class_name Glyphs
extends RefCounted
## Small 2D icons for the interface, drawn in code as vectors: sharp at any size and on any screen, nothing to load
## and nothing to render at start-up. One family: rounded shapes, a dark outline and one or two warm fills.
##
##   Glyphs.tex("worker")                      a Texture2D usable in TextureRect, Button.icon, draw_texture_rect...
##   Glyphs.tex("warn", 24, Color("fff3d6"))   the same with a cream outline, for dark chips
##   Glyphs.has("worker")                      false for a name this file does not know (tex() then gives a neutral tile)
##
## The picture is laid out on a 24 x 24 grid and scaled to whatever rectangle it is drawn into; `px` is only the
## size the texture reports when a control asks for its natural size.

const INK := Color("4a2f1c")       # default outline, for paper-coloured panels
const CREAM := Color("fff3d6")     # outline for dark chips
const GOLD := Color("e9b53e")
const STRAW := Color("e4c06a")
const JADE := Color("3a9370")
const LEAF := Color("5fa646")
const RED := Color("d14a36")
const MAROON := Color("8c2b22")
const SKY := Color("5f9fd6")
const NIGHT := Color("394a7a")
const WOOD := Color("b07a44")
const STONE := Color("a9b0b8")
const SKIN := Color("eab98c")
const PAPER := Color("fbf0d6")
const WHITE := Color("fffaf0")

## Every name tex() can draw. The first block is a contract with the game code (rows of chips name these).
const NAMES := [
	"worker", "idle", "sleep", "home", "food", "heart", "health", "faith", "learn", "fun", "shield", "clock", "cart", "box",
	"road", "tree", "ore", "warn", "ok", "lock", "up", "coin", "star", "people", "smile", "sad", "moon", "sun",
	"c_melayu", "c_cina", "c_india", "c_kadazan", "c_iban",
	# the interface's own
	"pause", "play", "speed1", "speed2", "speed3", "menu", "build", "hero", "trade", "settings", "close", "info", "move",
	"demolish", "upgrade", "plus", "minus", "quest", "camera", "sound", "music", "lang", "save", "back", "check", "map", "eye",
	"eye_off", "buzz", "gift", "target", "rotate", "reset", "quality", "rain", "fire", "down", "right", "bad", "dot", "bed", "tax", "harmony",
	"basic", "decor", "town", "none",
	"walk", "chat", "sit", "cat",
	"book", "order", "tuak",
	"garb", "undo", "axe",
	"left", "view",
]

static var _cache := {}

static func has(name: String) -> bool:
	return name in NAMES

## The icon `name` as a texture. `col` is the outline colour (INK on paper, CREAM on dark); fills keep their own colours.
static func tex(name: String, px: int = 32, col: Color = INK) -> Texture2D:
	var key := "%s|%d|%s" % [name, px, col.to_html()]
	if _cache.has(key):
		return _cache[key]
	var t := GlyphTex.new()
	t.name = name if has(name) else "none"
	t.px = px
	t.col = col
	_cache[key] = t
	return t

class GlyphTex extends Texture2D:   # (Later: this class is built on elsewhere, see later.gd)
	var name := "none"
	var px := 32
	var col := Glyphs.INK

	func _init() -> void:
		Later.of("glyphs")._all.append(self)

	func _get_width() -> int:
		return px

	func _get_height() -> int:
		return px

	func _has_alpha() -> bool:
		return true

	func _draw(ci: RID, pos: Vector2, modulate: Color, _transpose: bool) -> void:
		Later.of("glyphs").paint(ci, Rect2(pos, Vector2(px, px)), name, col, modulate)

	func _draw_rect(ci: RID, rect: Rect2, _tile: bool, modulate: Color, _transpose: bool) -> void:
		Later.of("glyphs").paint(ci, rect, name, col, modulate)

	func _draw_rect_region(ci: RID, rect: Rect2, _src: Rect2, modulate: Color, _transpose: bool, _clip_uv: bool) -> void:
		Later.of("glyphs").paint(ci, rect, name, col, modulate)

## A finished drawing: one list of triangles, so that putting it on the screen is one draw call and not one for every stroke.
class Shape:
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var ix := PackedInt32Array()

	func draw(ci: RID, at: Vector2, m := Color.WHITE) -> void:
		if ix.is_empty():
			return
		var c := cols
		if m != Color.WHITE:
			c = cols.duplicate()
			for i in c.size():
				c[i] *= m
		RenderingServer.canvas_item_add_triangle_array(ci, ix, Transform2D(0.0, at) * pts, c)

## The drawing tools: everything is given in grid units (0..24) and lands in `out`, s pixels to the unit.
##
## The canvas is stretched to the screen, three times on a phone, and nothing there smooths the edges (ScreenCare), so every
## outline brings its own soft rim. Two things keep it clean at any size: the rim is one pixel OF THE SCREEN wide (Glyphs.fine),
## and it is one unbroken band. Where the rims of two strokes lie on one another they add up, and an outline put together of
## short strokes and round dots had a tooth at every joint.
class Pen:
	const FAT := 0.55        # pixels of the canvas by which every shape is fuller than its outline: strokes keep their weight
	const BLUNT := 0.7       # a bend sharper than this (radians) gets a round corner, a gentler one a plain joint
	var out := Shape.new()
	var s := 1.0
	var k := Glyphs.INK      # outline colour
	var w := 1.9             # outline width, grid units
	var fade := 1.0 / Glyphs.fine()   # how wide the rim is, in pixels of the canvas

	func _p(x: float, y: float) -> Vector2:
		return Vector2(x, y) * s

	func _pts(a: Array) -> PackedVector2Array:
		var out := PackedVector2Array()
		for i in range(0, a.size() - 1, 2):
			out.append(_p(a[i], a[i + 1]))
		return out

	## The same points without those that lie on one another.
	static func _clean(pts: PackedVector2Array, closed: bool) -> PackedVector2Array:
		var out := PackedVector2Array()
		for q in pts:
			if out.is_empty() or out[-1].distance_squared_to(q) > 0.0004:
				out.append(q)
		while closed and out.size() > 2 and out[0].distance_squared_to(out[-1]) <= 0.0004:
			out.remove_at(out.size() - 1)
		return out

	## So many straight pieces make a turn of that angle look round on the screen.
	func _steps(rad: float, turn: float) -> int:
		return maxi(1, ceili(absf(turn) / clampf(2.0 * acos(1.0 - minf(0.12 * fade / maxf(rad, 0.1), 0.5)), 0.09, 0.6)))

	## One piece of a band along an edge: from a to b, pushed out along na and nb from `i` (full) to `o` (clear, or full too).
	func _strip(a: Vector2, na: Vector2, b: Vector2, nb: Vector2, i: float, o: float, c: Color, c1: Color) -> void:
		var n := out.pts.size()
		out.pts.append_array(PackedVector2Array([a + na * i, b + nb * i, a + na * o, b + nb * o]))
		out.cols.append_array(PackedColorArray([c, c, c1, c1]))
		out.ix.append_array(PackedInt32Array([n, n + 1, n + 3, n, n + 3, n + 2]))

	## A pie round `at` from the direction `n0`, turning by `turn`: full up to r, then the rim.
	func _pie(at: Vector2, n0: Vector2, turn: float, rad: float, c: Color) -> void:
		var clear := Color(c, 0.0)
		var m := _steps(rad, turn)
		var b := out.pts.size()
		out.pts.append(at)
		out.cols.append(c)
		for i in m + 1:
			var v := n0.rotated(turn * i / m)
			out.pts.append(at + v * rad)
			out.pts.append(at + v * (rad + fade))
			out.cols.append(c)
			out.cols.append(clear)
			if i > 0:
				var q := b + 1 + i * 2
				out.ix.append_array(PackedInt32Array([b, q - 2, q, q - 2, q - 1, q + 1, q - 2, q + 1, q]))

	func _disc(at: Vector2, rad: float, c: Color) -> void:
		_pie(at, Vector2.RIGHT, TAU, maxf(rad + FAT - fade * 0.5, 0.05), c)

	## A stroke through all the points as one band, with round ends and corners.
	func _stroke(raw: PackedVector2Array, half: float, c: Color, closed: bool) -> void:
		var pts := _clean(raw, closed)
		var m := pts.size()
		var h := maxf(half + FAT - fade * 0.5, 0.05)
		if m < 2:
			if m == 1:
				_disc(pts[0], half, c)
			return
		closed = closed and m > 2
		var segs := m if closed else m - 1
		var nor := PackedVector2Array()
		for i in segs:
			nor.append((pts[(i + 1) % m] - pts[i]).normalized().orthogonal())
		# how the band stands at the beginning and at the end of every piece
		var n0 := nor.duplicate()
		var n1 := nor.duplicate()
		for i in range(0 if closed else 1, m if closed else m - 1):
			var e := posmod(i - 1, segs)
			var turn := nor[e].angle_to(nor[i])
			if absf(turn) < BLUNT:
				n0[i] = (nor[e] + nor[i]) / (1.0 + nor[e].dot(nor[i]))
				n1[e] = n0[i]
			else:   # round on the outer side; on the inner one the two pieces lie on one another
				_pie(pts[i], nor[e] * signf(turn), turn, h, c)
		var clear := Color(c, 0.0)
		for i in segs:
			var a := pts[i]
			var b := pts[(i + 1) % m]
			_strip(a, n0[i], b, n1[i], -h, h, c, c)
			_strip(a, n0[i], b, n1[i], h, h + fade, c, clear)
			_strip(a, n0[i], b, n1[i], -h, -h - fade, c, clear)
		if not closed:
			_pie(pts[0], nor[0], -PI, h, c)
			_pie(pts[m - 1], nor[-1], PI, h, c)

	## Filled disc.
	func d(x: float, y: float, r: float, c: Color) -> void:
		_disc(_p(x, y), r * s, c)

	## Filled polygon from a flat list x0, y0, x1, y1...
	func f(a: Array, c: Color) -> void:
		var pts := _clean(_pts(a), true)
		var m := pts.size()
		if m < 3:
			return
		var b := out.pts.size()
		out.pts.append_array(pts)
		for i in m:
			out.cols.append(c)
		for i in Geometry2D.triangulate_polygon(pts):
			out.ix.append(b + i)
		# the rim, all round it
		var round_ := 0.0
		for i in m:
			round_ += pts[i].cross(pts[(i + 1) % m])
		var way := signf(round_)
		var nor := PackedVector2Array()
		for i in m:
			nor.append((pts[(i + 1) % m] - pts[i]).normalized().orthogonal() * way)
		var n0 := nor.duplicate()
		var n1 := nor.duplicate()
		var h := maxf(FAT - fade * 0.5, 0.0)
		for i in m:
			var e := posmod(i - 1, m)
			var turn := nor[e].angle_to(nor[i])
			if turn * way > BLUNT:   # a corner that stands out
				_pie(pts[i], nor[e], turn, maxf(h, 0.001), c)
			else:
				n0[i] = ((nor[e] + nor[i]) / maxf(1.0 + nor[e].dot(nor[i]), 0.3)).limit_length(2.0)
				n1[e] = n0[i]
		for i in m:
			var q := pts[(i + 1) % m]
			if h > 0.0:
				_strip(pts[i], n0[i], q, n1[i], 0.0, h, c, c)
			_strip(pts[i], n0[i], q, n1[i], h, h + fade, c, Color(c, 0.0))

	## Stroked path with round ends and corners.
	func pl(a: Array, c: Color, lw := -1.0, closed := false) -> void:
		_stroke(_pts(a), (w if lw < 0.0 else lw) * s * 0.5, c, closed)

	func l(x0: float, y0: float, x1: float, y1: float, c: Color, lw := -1.0) -> void:
		pl([x0, y0, x1, y1], c, lw)

	func _arc_pts(x: float, y: float, rx: float, ry: float, a0: float, a1: float) -> Array:
		var n := maxi(4, int(absf(a1 - a0) / 9.0))
		var out := []
		for i in n + 1:
			var a := deg_to_rad(lerpf(a0, a1, float(i) / n))
			out.append(x + cos(a) * rx)
			out.append(y + sin(a) * ry)
		return out

	## Arc; angles in degrees, 0 = right, 90 = down.
	func a(x: float, y: float, r: float, a0: float, a1: float, c: Color, lw := -1.0) -> void:
		pl(_arc_pts(x, y, r, r, a0, a1), c, lw)

	## Ring.
	func r(x: float, y: float, rad: float, c: Color, lw := -1.0) -> void:
		var pts := _arc_pts(x, y, rad, rad, 0.0, 360.0)
		pts.resize(pts.size() - 2)
		pl(pts, c, lw, true)

	## Filled ellipse, and its outline.
	func e(x: float, y: float, rx: float, ry: float, c: Color) -> void:
		var pts := _arc_pts(x, y, rx, ry, 0.0, 360.0)
		pts.resize(pts.size() - 2)
		f(pts, c)

	func el(x: float, y: float, rx: float, ry: float, c: Color, lw := -1.0) -> void:
		var pts := _arc_pts(x, y, rx, ry, 0.0, 360.0)
		pts.resize(pts.size() - 2)
		pl(pts, c, lw, true)

	func _rr(x: float, y: float, ww: float, hh: float, rad: float) -> Array:
		var out := []
		for q: Array in [[x + ww - rad, y + rad, -90.0], [x + ww - rad, y + hh - rad, 0.0], [x + rad, y + hh - rad, 90.0], [x + rad, y + rad, 180.0]]:
			for i in 7:
				var an := deg_to_rad(float(q[2]) + i * 15.0)
				out.append(float(q[0]) + cos(an) * rad)
				out.append(float(q[1]) + sin(an) * rad)
		return out

	## Rounded rectangle: filled, outlined, or both.
	func rr(x: float, y: float, ww: float, hh: float, rad: float, c: Color) -> void:
		f(_rr(x, y, ww, hh, rad), c)

	func rl(x: float, y: float, ww: float, hh: float, rad: float, c: Color, lw := -1.0) -> void:
		pl(_rr(x, y, ww, hh, rad), c, lw, true)

	func rb(x: float, y: float, ww: float, hh: float, rad: float, c: Color) -> void:
		rr(x, y, ww, hh, rad, c)
		rl(x, y, ww, hh, rad, k)

	## Disc with the outline.
	func db(x: float, y: float, rad: float, c: Color) -> void:
		d(x, y, rad, c)
		r(x, y, rad, k)

	## Polygon with the outline.
	func fb(pts: Array, c: Color) -> void:
		f(pts, c)
		pl(pts, k, -1.0, true)

	func star(x: float, y: float, r0: float, r1: float, n: int, rot := -90.0) -> Array:
		var out := []
		for i in n * 2:
			var an := deg_to_rad(rot + i * 180.0 / n)
			var rad := r0 if i % 2 == 0 else r1
			out.append(x + cos(an) * rad)
			out.append(y + sin(an) * rad)
		return out

	## A little person: head and shoulders.
	func person(x: float, y: float, sc: float, body: Color, head := Glyphs.SKIN) -> void:
		var bw := 6.4 * sc
		f(_arc_pts(x, y + 10.6 * sc, bw, 6.4 * sc, 180.0, 360.0), body)
		pl(_arc_pts(x, y + 10.6 * sc, bw, 6.4 * sc, 180.0, 360.0), k, -1.0, true)
		db(x, y, 3.5 * sc, head)

static var _shapes := {}
static var _fine := 0.0
static var _all: Array[GlyphTex] = []

## Pixels of the screen to one of the canvas. When that has changed (a window drawn larger, a phone unfolded) everything is
## drawn afresh, also what stands in controls that did not change their size.
static func fine() -> float:
	var tree := Engine.get_main_loop() as SceneTree
	var now := clampf(tree.root.get_final_transform().get_scale().x, 0.5, 8.0) if tree != null and tree.root != null else 1.0
	if absf(now - _fine) > 0.01:
		var first := _fine == 0.0
		_fine = now
		_shapes.clear()
		if not first:
			_again.call_deferred()
	return _fine

static func _again() -> void:
	for t in _all:
		t.emit_changed()

## Puts the picture `name` in a rectangle. `sketch` is what draws it with a Pen; done once for each size and outline colour.
static func paint(ci: RID, rect: Rect2, name: String, col: Color, modulate := Color.WHITE, sketch := _sketch) -> void:
	var side := minf(rect.size.x, rect.size.y)
	fine()
	var key := "%s|%.2f|%s|%d" % [name, side, col.to_html(), sketch.hash()]
	var sh: Shape = _shapes.get(key)
	if sh == null:
		var p := Pen.new()
		p.s = side / 24.0
		p.k = col
		sketch.call(p, name, col)
		sh = p.out
		if _shapes.size() > 600:   # (sizes change with the window)
			_shapes.clear()
		_shapes[key] = sh
	sh.draw(ci, rect.position + (rect.size - Vector2(side, side)) * 0.5, modulate)

static func _sketch(p: Pen, name: String, col: Color) -> void:
	var k := col
	match name:
		# ---------- people and their needs ----------
		"worker":
			p.person(12, 10.5, 1.0, JADE)
			p.fb([3.5, 8.5, 12, 3, 20.5, 8.5], STRAW)
		"idle":
			p.person(10, 9.5, 1.0, STONE)
			for i in 3:
				p.d(15.5 + i * 3.0, 4.5, 1.25, k)
		"people":
			p.person(16.5, 8.5, 0.82, GOLD)
			p.person(9.5, 9.5, 1.0, JADE)
		"sleep":
			p.pl([5, 10, 12, 10, 5, 19, 12, 19], k, 2.2)
			p.pl([14.5, 4, 19.5, 4, 14.5, 10.5, 19.5, 10.5], SKY, 1.9)
		"bed":
			p.rb(3, 11, 18, 6, 1.5, SKY)
			p.rb(4.5, 8, 6, 4, 1.5, WHITE)
			p.l(3, 17, 3, 20, k)
			p.l(21, 17, 21, 20, k)
		"home":
			p.rb(6, 11, 12, 9.5, 1.2, PAPER)
			p.fb([3, 12, 12, 4, 21, 12], RED)
			p.rr(10.3, 15, 3.4, 5.5, 0.8, INK)
		"food":
			p.db(12, 11.5, 5.2, WHITE)
			p.f(p._arc_pts(12, 12, 8.5, 8, 0.0, 180.0), RED)
			p.pl(p._arc_pts(12, 12, 8.5, 8, 0.0, 180.0), k, -1.0, true)
			p.l(9, 20.3, 15, 20.3, k)
		"walk":   # two footprints
			for q: Array in [[8.0, 14.5], [16.0, 8.5]]:
				p.e(q[0], q[1], 3.1, 4.6, GOLD)
				p.el(q[0], q[1], 3.1, 4.6, k, 1.5)
				p.e(q[0], q[1] + 6.0, 2.1, 1.7, GOLD)
				p.el(q[0], q[1] + 6.0, 2.1, 1.7, k, 1.3)
		"chat":   # two people talking
			p.rb(2.5, 3.5, 13, 9, 3.2, PAPER)
			p.fb([5.5, 11.5, 9.5, 11.5, 5.5, 16], PAPER)
			p.rb(9.5, 9, 12, 8, 3.0, GOLD)
			p.fb([15, 16, 19, 16, 19, 20.5], GOLD)
			for q in 3:
				p.d(12.5 + q * 3.0, 13, 1.0, INK)
		"tuak":   # tavern: a bamboo cup, brim full
			p.rb(6, 7, 12, 13.5, 2.0, GOLD)
			p.l(6, 15.5, 18, 15.5, k, 1.4)
			p.e(12, 7, 6.0, 2.4, WHITE)
			p.el(12, 7, 6.0, 2.4, k, 1.6)
		"garb":   # outfit sets: a short jacket, crossed at the front and tied
			p.fb([8.5, 4, 2.5, 8, 4.5, 13, 7, 11.5, 7, 20, 17, 20, 17, 11.5, 19.5, 13, 21.5, 8, 15.5, 4, 12, 7], JADE)
			p.pl([15.5, 4, 9, 13.5], k, 1.5)
			p.l(7, 15.5, 17, 15.5, k, 1.5)
			p.d(12, 15.5, 1.5, GOLD)
		"sit":   # a stool
			p.rb(4, 8, 16, 4, 1.8, GOLD)
			p.l(6.5, 12.5, 5, 20.5, k, 2.4)
			p.l(17.5, 12.5, 19, 20.5, k, 2.4)
			p.l(6, 16.5, 18, 16.5, k, 1.6)
		"cat":
			p.fb([4.5, 12, 4.5, 3.5, 10, 7], GOLD)
			p.fb([19.5, 12, 19.5, 3.5, 14, 7], GOLD)
			p.db(12, 13, 7.6, GOLD)
			p.d(9, 12, 1.3, INK)
			p.d(15, 12, 1.3, INK)
			p.f([11, 15, 13, 15, 12, 16.4], RED)
		"heart":
			p.fb(_heart(12, 12.6, 0.56), RED)
		"health":
			p.rb(3.5, 3.5, 17, 17, 4.5, WHITE)
			p.rr(10.2, 6.5, 3.6, 11, 0.8, RED)
			p.rr(6.5, 10.2, 11, 3.6, 0.8, RED)
		"faith":   # a lit lamp: common to every house of prayer, and to none in particular
			p.fb([12, 2.5, 15.2, 8, 12, 11.5, 8.8, 8], GOLD)
			p.f(p._arc_pts(12, 13, 7.5, 5.5, 0.0, 180.0), JADE)
			p.pl(p._arc_pts(12, 13, 7.5, 5.5, 0.0, 180.0), k, -1.0, true)
			p.l(8.5, 21, 15.5, 21, k)
			p.l(12, 18.5, 12, 21, k)
		"learn":
			p.fb([12, 7, 4, 5, 4, 18, 12, 20], PAPER)
			p.fb([12, 7, 20, 5, 20, 18, 12, 20], SKY)
			p.l(6.5, 9.5, 9.5, 10.3, INK, 1.2)
			p.l(6.5, 13, 9.5, 13.8, INK, 1.2)
		"fun":   # a moon-kite
			p.fb([12, 2.5, 19, 10, 12, 17.5, 5, 10], RED)
			p.l(5, 10, 19, 10, k, 1.3)
			p.l(12, 2.5, 12, 17.5, k, 1.3)
			p.pl([12, 17.5, 10.5, 19.5, 13, 20.5, 11.5, 22.5], GOLD, 1.5)
		"shield":
			p.fb([12, 3, 19.5, 5.5, 19.5, 11.5, 17.5, 16.5, 12, 21, 6.5, 16.5, 4.5, 11.5, 4.5, 5.5], JADE)
			p.pl([8.6, 11.8, 11, 14.4, 15.6, 9], WHITE, 2.0)
		"smile":
			p.db(12, 12, 8.8, GOLD)
			p.d(8.8, 10, 1.3, INK)
			p.d(15.2, 10, 1.3, INK)
			p.a(12, 12, 4.6, 25.0, 155.0, INK, 1.7)
		"sad":
			p.db(12, 12, 8.8, STONE)
			p.d(8.8, 10, 1.3, INK)
			p.d(15.2, 10, 1.3, INK)
			p.a(12, 18.2, 4.2, 215.0, 325.0, INK, 1.7)
		"harmony":   # two hands of different colours, clasped
			p.db(8.5, 12, 5.6, GOLD)
			p.db(15.5, 12, 5.6, JADE)
			p.f(_heart(12, 12.7, 0.3), WHITE)
		# ---------- work and goods ----------
		"clock":
			p.db(12, 12, 8.8, PAPER)
			p.pl([12, 7, 12, 12, 15.5, 14], INK, 1.8)
		"cart":
			p.fb([3.5, 7, 17.5, 7, 16, 14.5, 5, 14.5], WOOD)
			p.l(17.5, 7, 21.5, 4.5, k)
			p.db(10.5, 17.5, 3.2, PAPER)
		"box":
			p.rb(4, 5.5, 16, 14, 1.8, WOOD)
			p.l(4.8, 10.3, 19.2, 10.3, INK, 1.4)
			p.l(12, 6.3, 12, 10.3, INK, 1.4)
		"road":
			p.fb([9, 3.5, 15, 3.5, 21, 20.5, 3, 20.5], STONE)
			p.l(12, 6.5, 12, 9, WHITE, 1.5)
			p.l(12, 12.5, 12, 16.5, WHITE, 1.8)
		"tree":
			p.rb(10.6, 13, 2.8, 8.5, 0.8, WOOD)
			p.db(12, 9.5, 6.8, LEAF)
		"ore":
			p.fb([4, 18.5, 6, 10, 11, 6.5, 17, 8, 20.5, 14, 19, 19.5, 8, 20.5], STONE)
			p.pl([11, 7.3, 12.5, 12.5, 6.8, 10.3], INK, 1.2)
			p.pl([12.5, 12.5, 18.4, 18.8], INK, 1.2)
			p.f(p.star(17.5, 6, 3.4, 1.2, 4), GOLD)
		"coin":
			p.db(12, 12, 8.8, GOLD)
			p.rl(9.6, 9.6, 4.8, 4.8, 0.6, INK, 1.5)
		"tax":
			p.db(9.5, 14, 6.4, GOLD)
			p.pl([17.5, 12.5, 17.5, 4.5], JADE, 2.2)
			p.pl([14.5, 7.3, 17.5, 4.3, 20.5, 7.3], JADE, 2.2)
		"up":
			p.fb([12, 3.5, 20, 12, 15, 12, 15, 20, 9, 20, 9, 12, 4, 12], JADE)
		"upgrade":
			p.pl([5, 12, 12, 5, 19, 12], JADE, 3.0)
			p.pl([5, 19, 12, 12, 19, 19], GOLD, 3.0)
		"star":
			p.fb(p.star(12, 12.6, 9.4, 4.2, 5), GOLD)
		# ---------- state ----------
		"warn":
			p.fb([12, 3.5, 21.5, 20, 2.5, 20], GOLD)
			p.l(12, 9.5, 12, 14, INK, 2.2)
			p.d(12, 17.2, 1.3, INK)
		"ok":
			p.db(12, 12, 8.8, JADE)
			p.pl([7.8, 12.3, 10.8, 15.3, 16.4, 9], WHITE, 2.3)
		"bad":
			p.db(12, 12, 8.8, RED)
			p.pl([8.6, 8.6, 15.4, 15.4], WHITE, 2.3)
			p.pl([15.4, 8.6, 8.6, 15.4], WHITE, 2.3)
		"lock":
			p.a(12, 10, 4.3, 180.0, 360.0, k, 2.2)
			p.rb(5.5, 10, 13, 10.5, 2.2, GOLD)
			p.d(12, 15.2, 1.5, INK)
		"moon":
			p.fb(_moon(12, 12, 8.6), Color("f3e3a0"))
		"sun":
			p.db(12, 12, 4.8, GOLD)
			for i in 8:
				var an := i * TAU / 8.0
				p.l(12 + cos(an) * 7.6, 12 + sin(an) * 7.6, 12 + cos(an) * 9.6, 12 + sin(an) * 9.6, GOLD.darkened(0.12), 2.0)
		"fire":   # a flame with a bright heart
			p.fb([12, 2.5, 15.2, 7.5, 14.6, 10.2, 17.6, 8.6, 19.2, 14.0, 17.0, 19.2, 12, 21.5,
				7.0, 19.2, 4.8, 14.2, 6.6, 9.4, 9.0, 11.6, 9.6, 6.6], Color("e8642a"))
			p.f([12, 10.5, 14.6, 15.0, 13.8, 18.6, 12, 19.6, 10.2, 18.6, 9.4, 15.0], Color("f9d24a"))
		"rain":
			p.db(9, 10.5, 4.6, STONE)
			p.db(14.5, 9.5, 5.4, STONE)
			p.rr(5.5, 9.5, 13.5, 5.2, 2.4, STONE)
			for i in 3:
				p.l(8 + i * 4.0, 17.5, 7 + i * 4.0, 20.5, SKY, 1.8)
		# ---------- communities: abstract emblems in each community's colours ----------
		"c_melayu":   # an eight-pointed songket star in gold thread on deep green
			p.rr(3, 3, 18, 18, 4.5, Color("1f5a43"))
			p.rl(3, 3, 18, 18, 4.5, GOLD, 1.3)
			p.f(p.star(12, 12, 7.6, 5.6, 8, -90.0), GOLD)
			p.f(p.star(12, 12, 3.6, 2.2, 4, -90.0), Color("1f5a43"))
		"c_cina":   # a red lantern
			p.l(12, 2.5, 12, 5, k, 1.5)
			p.e(12, 11.5, 7.6, 6.4, Color("d5382a"))
			p.el(12, 11.5, 3.4, 6.4, GOLD, 1.1)
			p.rr(8.6, 4.4, 6.8, 2.3, 0.8, GOLD)
			p.rr(8.6, 16.4, 6.8, 2.3, 0.8, GOLD)
			p.l(12, 18.7, 12, 22, GOLD, 1.7)
		"c_india":   # a kolam flower drawn on the doorstep
			for i in 8:
				var an := i * TAU / 8.0
				p.d(12 + cos(an) * 6.0, 12 + sin(an) * 6.0, 3.3, Color("d9488f") if i % 2 == 0 else Color("f08a24"))
			p.d(12, 12, 3.6, GOLD)
			p.d(12, 12, 1.4, WHITE)
			for i in 4:
				var an := (i + 0.5) * TAU / 4.0
				p.d(12 + cos(an) * 10.2, 12 + sin(an) * 10.2, 0.9, WHITE)
		"c_kadazan":   # black cloth with gold woven diamonds
			p.f([12, 2, 22, 12, 12, 22, 2, 12], Color("23201f"))
			p.pl([12, 5.2, 18.8, 12, 12, 18.8, 5.2, 12], GOLD, 1.3, true)
			p.f([12, 8.6, 15.4, 12, 12, 15.4, 8.6, 12], GOLD)
			p.d(12, 12, 1.2, Color("c8372b"))
		"c_iban":   # hornbill tail feathers: white with a black band, bound in red
			for i in 3:
				var an := deg_to_rad(-90.0 + (i - 1) * 32.0)
				var dx := cos(an)
				var dy := sin(an)
				var bx := 12.0 + dx * 3.0
				var by := 19.0 + dy * 3.0
				p.pl([bx, by, bx + dx * 13.0, by + dy * 13.0], Color("2a2422"), 5.4)
				p.pl([bx, by, bx + dx * 13.0, by + dy * 13.0], WHITE, 3.8)
				p.pl([bx + dx * 7.6, by + dy * 7.6, bx + dx * 10.2, by + dy * 10.2], Color("2a2422"), 3.8)
			p.d(12, 19, 3.6, Color("c8372b"))
			p.d(12, 19, 1.5, GOLD)
		# ---------- the interface's own ----------
		"pause":
			p.rr(6, 5, 4.2, 14, 1.4, k)
			p.rr(13.8, 5, 4.2, 14, 1.4, k)
		"play":
			p.f([7.5, 5, 19, 12, 7.5, 19], k)
			p.pl([7.5, 5, 19, 12, 7.5, 19], k, 1.6, true)
		"speed1", "speed2", "speed3":
			var n := int(name.right(1))
			var x0 := 12.0 - n * 3.1
			for i in n:
				var x := x0 + i * 6.2
				p.f([x, 6.5, x + 5.6, 12, x, 17.5], k)
				p.pl([x, 6.5, x + 5.6, 12, x, 17.5], k, 1.2, true)
		"menu":
			for i in 3:
				p.l(5, 6.5 + i * 5.5, 19, 6.5 + i * 5.5, k, 2.4)
		"close":
			p.l(6.5, 6.5, 17.5, 17.5, k, 2.6)
			p.l(17.5, 6.5, 6.5, 17.5, k, 2.6)
		"plus":
			p.l(12, 5, 12, 19, k, 2.8)
			p.l(5, 12, 19, 12, k, 2.8)
		"minus":
			p.l(5, 12, 19, 12, k, 2.8)
		"check":
			p.pl([5, 12.5, 10, 17.5, 19.5, 7], k, 2.8)
		"back":
			p.pl([11, 5.5, 4.5, 12, 11, 18.5], k, 2.5)
			p.l(4.5, 12, 19.5, 12, k, 2.5)
		"undo":   # an arrow that turns back
			p.pl([6.5, 9.5, 14.5, 9.5], k, 2.6)
			p.a(14.5, 14.0, 4.5, -90.0, 90.0, k, 2.6)
			p.l(14.5, 18.5, 8, 18.5, k, 2.6)
			p.pl([10.5, 5, 5.5, 9.5, 10.5, 14], k, 2.6)
		"axe":
			p.l(7, 20, 15.5, 5.5, k, 4.2)
			p.l(7, 20, 15.5, 5.5, WOOD, 2.0)
			p.fb([10.8, 7.2, 14.2, 2.6, 20.8, 6.2, 20.2, 12.6, 14.2, 10.6], STONE)
		"down":
			p.pl([6, 9.5, 12, 15.5, 18, 9.5], k, 2.5)
		"right":
			p.pl([9.5, 6, 15.5, 12, 9.5, 18], k, 2.5)
		"left":
			p.pl([14.5, 6, 8.5, 12, 14.5, 18], k, 2.5)
		"dot":
			p.d(12, 12, 4.0, k)
		"info":
			p.db(12, 12, 8.8, SKY)
			p.d(12, 7.8, 1.4, WHITE)
			p.l(12, 11.3, 12, 16.6, WHITE, 2.2)
		"book":
			p.fb([12, 6.5, 4, 4.5, 3, 18, 12, 20], PAPER)
			p.fb([12, 6.5, 20, 4.5, 21, 18, 12, 20], PAPER.darkened(0.08))
			for q in 3:
				p.l(5.6, 8.4 + q * 3.0, 9.8, 9.2 + q * 3.0, k, 1.2)
				p.l(14.2, 9.2 + q * 3.0, 18.4, 8.4 + q * 3.0, k, 1.2)
		"order":   # a carrying basket with a note
			p.pl(p._arc_pts(12, 11, 7, 7.5, 180.0, 360.0), WOOD, 2.0)
			p.fb([3.5, 11, 20.5, 11, 18, 20.5, 6, 20.5], STRAW)
			for q in 2:
				p.l(5.2 + q * 0.8, 14 + q * 3.2, 18.8 - q * 0.8, 14 + q * 3.2, WOOD, 1.2)
			p.d(12, 15.6, 3.0, RED)
			p.l(10.7, 15.8, 11.7, 16.8, WHITE, 1.2)
			p.l(11.7, 16.8, 13.5, 14.4, WHITE, 1.2)
		"build":   # a mallet
			p.l(6, 19, 13.5, 11.5, WOOD.darkened(0.25), 3.6)
			p.l(6, 19, 13.5, 11.5, WOOD, 2.0)
			p.fb([11.5, 6.5, 15.5, 2.8, 21.2, 8.5, 17.2, 12.5], STONE)
		"hero":   # a medal
			p.fb([7.5, 2.5, 11, 2.5, 13, 9, 9.5, 10], RED)
			p.fb([16.5, 2.5, 13, 2.5, 11, 9, 14.5, 10], SKY)
			p.db(12, 14.5, 6.4, GOLD)
			p.f(p.star(12, 14.7, 3.5, 1.5, 5), WHITE)
		"trade":   # a ship under sail
			p.l(12, 3, 12, 15, k, 1.6)
			p.fb([13.5, 4, 19.5, 13, 13.5, 13], RED)
			p.fb([10.5, 6.5, 10.5, 13, 5.5, 13], PAPER)
			p.fb([2.5, 15.5, 21.5, 15.5, 18, 20.5, 6, 20.5], WOOD)
		"settings":
			var gear := []
			for i in 16:
				var rad := 9.6 if (i % 2 == 0) else 7.0
				for q: float in [-0.45, 0.45]:
					var an := (i + q * (0.62 if i % 2 == 0 else 1.38)) * TAU / 16.0
					gear.append(12 + cos(an) * rad)
					gear.append(12 + sin(an) * rad)
			p.fb(gear, STONE)
			p.db(12, 12, 2.8, PAPER)
		"move":
			p.l(12, 4, 12, 20, k, 2.1)
			p.l(4, 12, 20, 12, k, 2.1)
			for q: Array in [[12, 3.5, 0, 1], [12, 20.5, 0, -1], [3.5, 12, 1, 0], [20.5, 12, -1, 0]]:
				var tx: float = q[0]
				var ty: float = q[1]
				var ix: float = q[2]
				var iy: float = q[3]
				p.pl([tx + ix * 3.0 - iy * 3.0, ty + iy * 3.0 - ix * 3.0, tx, ty, tx + ix * 3.0 + iy * 3.0, ty + iy * 3.0 + ix * 3.0], k, 2.1)
		"demolish":   # a bin
			p.fb([6, 8, 18, 8, 16.8, 21, 7.2, 21], RED)
			p.l(4, 7.5, 20, 7.5, k, 2.2)
			p.pl([9.5, 7, 9.5, 4, 14.5, 4, 14.5, 7], k, 1.8)
			p.l(10, 11.5, 10.3, 17.5, WHITE, 1.4)
			p.l(14, 11.5, 13.7, 17.5, WHITE, 1.4)
		"quest":   # a scroll
			p.rb(5.5, 4, 13, 16, 1.5, PAPER)
			p.rb(3.5, 17.2, 17, 3.6, 1.8, STRAW)
			p.l(8.5, 8, 15.5, 8, INK, 1.4)
			p.l(8.5, 11.5, 15.5, 11.5, INK, 1.4)
			p.d(15.5, 14.2, 1.7, RED)
		"gift":
			p.rb(4.5, 10.5, 15, 10, 1.5, RED)
			p.rb(3.5, 7, 17, 4.2, 1.2, RED.lightened(0.15))
			p.l(12, 7, 12, 20.5, GOLD, 2.4)
			p.pl([12, 7, 9, 3.8, 7.5, 6, 12, 7, 15, 3.8, 16.5, 6, 12, 7], GOLD, 1.7)
		"camera":
			p.rb(3, 7, 18, 12.5, 2.4, STONE)
			p.rr(8, 4.5, 6, 3.2, 1.0, k)
			p.db(12, 13.3, 3.7, SKY)
		"sound":
			p.fb([3.5, 9.5, 7.5, 9.5, 12.5, 5, 12.5, 19, 7.5, 14.5, 3.5, 14.5], STONE)
			p.a(13, 12, 4.0, -45.0, 45.0, k, 1.8)
			p.a(13, 12, 7.6, -45.0, 45.0, k, 1.8)
		"buzz":   # a phone that shakes
			p.rb(8, 4, 8, 16, 1.8, SKY)
			p.l(11, 17.6, 13, 17.6, k, 1.4)
			for s: float in [-1.0, 1.0]:
				p.l(12 + s * 6.6, 9, 12 + s * 6.6, 15, k, 1.7)
				p.l(12 + s * 9.4, 10.6, 12 + s * 9.4, 13.4, k, 1.7)
		"music":
			p.l(9.5, 17, 9.5, 5.5, k, 2.0)
			p.l(18.5, 15, 18.5, 3.8, k, 2.0)
			p.l(9.5, 5.5, 18.5, 3.8, k, 3.0)
			p.db(7, 17.2, 3.1, GOLD)
			p.db(16, 15.2, 3.1, GOLD)
		"lang":   # a globe
			p.db(12, 12, 8.8, SKY)
			p.el(12, 12, 3.8, 8.8, INK, 1.3)
			p.l(4, 12, 20, 12, INK, 1.3)
		"save":
			p.fb([4, 4, 16.5, 4, 20, 7.5, 20, 20, 4, 20], SKY)
			p.rr(7.5, 4.5, 8, 5, 0.6, PAPER)
			p.rr(7, 13, 10, 6.6, 0.8, WHITE)
		"map":
			p.fb([3.5, 6, 9, 4, 15, 6.5, 20.5, 4.5, 20.5, 18, 15, 20, 9, 17.5, 3.5, 19.5], PAPER)
			p.l(9, 4.8, 9, 16.8, INK, 1.2)
			p.l(15, 7.2, 15, 19.2, INK, 1.2)
			p.d(12.2, 11.5, 1.8, RED)
		"eye", "eye_off":
			var lid := p._arc_pts(12, 16.5, 10.5, 10.5, 206.0, 334.0) + p._arc_pts(12, 7.5, 10.5, 10.5, 26.0, 154.0)
			p.fb(lid, WHITE)
			p.d(12, 12, 3.7, SKY)
			p.d(12, 12, 1.7, INK)
			if name == "eye_off":
				p.l(5, 19.5, 19, 4.5, PAPER, 4.2)
				p.l(5, 19.5, 19, 4.5, k, 2.1)
		"view":   # a head, and what lies before its eyes (not "eye": that one is for sitting back)
			p.fb([10.5, 11.5, 21.5, 4.5, 21.5, 18.5], GOLD)
			p.db(8.2, 12.5, 5.6, SKIN)
			p.fb(p._arc_pts(8.2, 12.5, 5.6, 5.6, 150.0, 330.0), INK)
			p.d(11.0, 13.0, 1.2, INK)
		"target":
			p.db(12, 12, 8.8, WHITE)
			p.r(12, 12, 5.0, RED, 1.9)
			p.d(12, 12, 1.9, RED)
		"rotate", "reset":
			p.a(12, 12, 7.6, -60.0, 215.0, k if name == "rotate" else RED, 2.4)
			p.f([11.2, 1.8, 18.6, 5.2, 12.2, 9.4], k if name == "rotate" else RED)
		"quality":   # sparkles
			p.fb(p.star(10, 13, 8.2, 2.7, 4), GOLD)
			p.f(p.star(18.5, 6, 4.2, 1.4, 4), SKY)
		"basic":   # hut on stilts
			p.fb([2.5, 11, 12, 3.5, 21.5, 11], STRAW)
			p.rb(6, 11, 12, 6.5, 1.0, WOOD)
			p.l(7.5, 17.5, 7.5, 21, k)
			p.l(16.5, 17.5, 16.5, 21, k)
		"decor":   # a hibiscus
			for i in 5:
				var an := -PI * 0.5 + i * TAU / 5.0
				p.db(12 + cos(an) * 5.4, 12 + sin(an) * 5.4, 4.3, RED)
			p.d(12, 12, 2.6, GOLD)
		"town":   # a row of shophouses
			p.rb(3, 9, 8.5, 11.5, 1.0, SKY)
			p.rb(12.5, 6, 8.5, 14.5, 1.0, GOLD)
			p.fb([2, 9.5, 7.2, 5, 12.5, 9.5], RED)
			p.fb([11.5, 6.5, 16.8, 2.5, 22, 6.5], RED)
			p.rr(5.6, 15, 3.2, 5.5, 0.6, INK)
			p.rr(15.2, 15, 3.2, 5.5, 0.6, INK)
		_:
			p.rb(4.5, 4.5, 15, 15, 4.0, PAPER.darkened(0.12))
			p.d(12, 12, 2.2, k)

static func _heart(cx: float, cy: float, sc: float) -> Array:
	var out := []
	for i in 48:
		var t := i * TAU / 48.0
		out.append(cx + 16.0 * pow(sin(t), 3.0) * sc)
		out.append(cy - (13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)) * sc)
	return out

static func _moon(cx: float, cy: float, r: float) -> Array:
	var out := []
	for i in 31:   # the outer limb
		var an := deg_to_rad(55.0 + i * 250.0 / 30.0)
		out.append(cx + cos(an) * r)
		out.append(cy + sin(an) * r)
	for i in 25:   # the inner curve, back to the start
		var an := deg_to_rad(282.0 - i * 204.0 / 24.0)
		out.append(cx + r * 0.42 + cos(an) * r * 0.8)
		out.append(cy + sin(an) * r * 0.8)
	return out
