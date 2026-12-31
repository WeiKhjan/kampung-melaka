class_name FindArt
extends RefCounted
## How the things of Finds look: a small picture of each kind for the book and the catch card, drawn in code like
## the other icons (Glyphs), and the little thing that lies on the ground waiting to be picked up.
##
##   FindArt.tex("fd_kembung", 48, col)     the picture of a kind (ui.tex_of sends every "fd_..." key here)
##   FindArt.marker(kind)                   a Node3D to stand in the world
##   FindArt.sway(node, seconds)            ...which moves a little
##
## A kind says how it is drawn in its "art": [shape, colour, second colour, ...], see _sketch.

const BIG := 1.5              # how much larger than life the things on the ground are made, to be seen from a little way off

static var _texs := {}
static var _meshes := {}
static var _glint: Mesh

static func tex(name: String, px: int, col: Color) -> Texture2D:
	var k := "%s|%d|%s" % [name, px, col.to_html()]
	if not _texs.has(k):
		var t := FindTex.new()
		t.name = name
		t.px = px
		t.col = col
		_texs[k] = t
	return _texs[k]

class FindTex extends Glyphs.GlyphTex:
	func _draw(ci: RID, pos: Vector2, modulate: Color, _transpose: bool) -> void:
		FindArt.paint(ci, Rect2(pos, Vector2(px, px)), name, col, modulate)
	func _draw_rect(ci: RID, rect: Rect2, _tile: bool, modulate: Color, _transpose: bool) -> void:
		FindArt.paint(ci, rect, name, col, modulate)
	func _draw_rect_region(ci: RID, rect: Rect2, _src: Rect2, modulate: Color, _transpose: bool, _clip_uv: bool) -> void:
		FindArt.paint(ci, rect, name, col, modulate)

static func paint(ci: RID, rect: Rect2, name: String, col: Color, mod: Color) -> void:
	Glyphs.paint(ci, rect, name, col, mod, _sketch)

static func _c(a: Array, i: int, otherwise: Color) -> Color:
	return Color(str(a[i])) if a.size() > i and str(a[i]) != "" else otherwise

static func _sketch(p: Glyphs.Pen, name: String, col: Color) -> void:
	var kind = Later.of("finds").kind(name.trim_prefix("fd_"))
	if kind.is_empty():
		p.r(12, 12, 7, col)
		return
	var a: Array = kind["art"]
	var c1 := _c(a, 1, Glyphs.STONE)
	var c2 := _c(a, 2, Glyphs.WHITE)
	var k := col
	p.w = 1.1   # finer than the icons of the interface: these are looked at, not only recognised
	match str(a[0]):
		"fish":
			_fish(p, a, c1, c2)
		"ray":
			p.pl([14, 12, 22, 11.5], k, 1.6)
			p.fb([3, 12, 10, 4.5, 16, 12, 10, 19.5], c1)
			p.f([5.5, 12, 10, 8, 13.5, 12, 10, 16], c2)
			p.d(6.5, 10.6, 0.8, k)
			p.d(6.5, 13.4, 0.8, k)
		"squid":
			for i in 5:
				p.pl([15.5, 9 + i * 1.5, 19, 8 + i * 2.0, 22, 9 + i * 1.5], c2, 1.4)
			p.fb([2.5, 12, 6, 8, 9, 9.5, 16, 9, 16, 15, 9, 14.5, 6, 16], c1)
			p.d(14, 12, 1.3, Glyphs.WHITE)
			p.d(14.2, 12, 0.7, k)
		"prawn":
			p.pl([14, 9.5, 19, 5.5, 22.5, 6.5], c2, 1.7)
			p.pl([14, 11, 19.5, 8.5, 22.5, 10.5], c2, 1.7)
			p.pl([15, 8.5, 18, 3.5], k, 1.0)
			p.pl(p._arc_pts(10.5, 12, 6.5, 4.5, -20.0, 200.0), k, 6.6)
			p.pl(p._arc_pts(10.5, 12, 6.5, 4.5, -20.0, 200.0), c1, 4.4)
			for i in 4:
				var an := deg_to_rad(20.0 + i * 42.0)
				p.l(10.5 + cos(an) * 4.6, 12 + sin(an) * 3.0, 10.5 + cos(an) * 8.4, 12 + sin(an) * 6.0, k, 0.9)
			p.fb([3.5, 10, 1.5, 6.5, 6, 8.5], c1)
			p.d(15.3, 10.2, 0.8, k)
		"eel":
			var pts := [2.5, 15, 6, 10.5, 10, 14.5, 14, 9.5, 18, 12.5, 21.5, 10]
			p.pl(pts, k, 5.2)
			p.pl(pts, c1, 3.2)
			p.pl([6, 11.6, 10, 15.6, 14, 10.6], c2, 0.9)
			p.d(20.6, 9.9, 0.7, k)
		"fan":
			var rim := p._arc_pts(12, 16, 9, 9.5, 195.0, 345.0)
			rim.append_array([14.5, 19.5, 9.5, 19.5])
			p.fb(rim, c1)
			for i in 5:
				var an := deg_to_rad(210.0 + i * 30.0)
				p.l(12, 18.5, 12 + cos(an) * 8.0, 16 + sin(an) * 8.4, c2, 1.2)
		"snail":
			p.fb([3, 17.5, 21, 12, 17, 8, 9, 9.5], c1)
			for i in 4:
				p.l(7.5 + i * 3.2, 10.3 - i * 0.3, 8.6 + i * 3.4, 16.0 - i * 1.0, c2, 1.2)
			p.d(19.5, 11.8, 1.6, k)
		"cowrie":
			p.e(12, 12, 8.5, 6, c1)
			p.el(12, 12, 8.5, 6, k)
			p.pl([5.5, 12, 18.5, 12], k, 1.5)
			for i in 6:
				p.l(6.5 + i * 2.2, 11.0, 6.5 + i * 2.2, 13.0, k, 0.8)
			for q: Array in [[8, 8.8], [12, 8.0], [16, 8.8], [9.5, 15.6], [14.5, 15.6]]:
				p.d(q[0], q[1], 0.9, c2)
		"star":
			p.fb(p.star(12, 12.5, 9.5, 4.0, 5), c1)
			for i in 5:
				var an := deg_to_rad(-90.0 + i * 72.0)
				p.d(12 + cos(an) * 5.0, 12.5 + sin(an) * 5.0, 0.8, c2)
			p.d(12, 12.5, 1.1, c2)
		"dome":
			p.pl([14, 14, 22, 15.5], k, 1.5)
			var dome := p._arc_pts(10, 15, 8, 8.5, 180.0, 360.0)
			dome.append_array([16, 17.5, 4, 17.5])
			p.fb(dome, c1)
			p.pl(p._arc_pts(10, 15, 4.5, 5, 200.0, 340.0), c2, 1.3)
			p.d(7, 12.5, 0.8, k)
			p.d(13, 12.5, 0.8, k)
		"hermit":
			for i in 3:
				p.pl([8.5 - i * 1.2, 17, 6.0 - i * 1.6, 20.5], k, 1.3)
			p.fb([9.5, 15.5, 5.5, 13.5, 2.5, 15.5, 5, 18.5, 9, 18], c2)
			p.l(6.5, 13.6, 6.0, 10.5, k, 1.0)
			p.d(6.0, 10.0, 1.0, k)
			p.db(14, 13, 6.6, c1)
			p.pl(p._arc_pts(14.6, 12.4, 3.6, 3.6, 30.0, 300.0), k, 1.0)
			p.d(14.8, 12.4, 1.0, k)
		"crab":
			for s: float in [-1.0, 1.0]:
				for i in 3:
					p.pl([12 + s * 5.0, 13 + i * 1.6, 12 + s * 9.5, 12.5 + i * 2.6], k, 1.3)
				p.pl([12 + s * 4.5, 10.5, 12 + s * 8.5, 7.5], k, 1.5)
				p.db(12 + s * 8.8, 6.8, 2.0, c1)
				p.l(12 + s * 2.0, 9, 12 + s * 2.4, 6, k, 1.1)
				p.d(12 + s * 2.4, 5.6, 0.9, k)
			p.e(12, 13, 6.5, 4.5, c1)
			p.el(12, 13, 6.5, 4.5, k)
			p.pl([9.5, 14.5, 14.5, 14.5], c2, 1.0)
		"fruit":
			_fruit(p, int(a[3]) if a.size() > 3 else 0, c1, c2)
		"pod":
			for i in 2:
				var x := 9.0 + i * 6.5
				var pts := [x, 3.5, x + 1.6, 9, x - 1.0, 15, x + 0.8, 21]
				p.pl(pts, k, 5.4)
				p.pl(pts, c1, 3.4)
				for j in 4:
					p.d(x + [0.9, 0.7, -0.3, 0.1][j], 6.5 + j * 4.0, 1.1, c2)
			p.pl([9, 3.5, 12.5, 2.2, 15.5, 3.5], k, 1.4)
		"curl":
			for i in 2:
				var x := 8.0 + i * 8.0
				var top := 7.0 + i * 3.0
				p.pl([x, 21.5, x, top + 3.0], k, 3.6)
				p.pl([x, 21.5, x, top + 3.0], c1, 2.0)
				var sp := p._arc_pts(x + 3.0, top + 3.0, 3.0, 3.2, 180.0, 540.0)
				p.pl(sp, k, 3.6)
				p.pl(sp, c1, 2.0)
				p.d(x + 3.0, top + 3.0, 1.0, c2)
		"shroom":
			p.rb(10.2, 11, 3.6, 10, 1.4, Glyphs.WHITE)
			var cap := p._arc_pts(12, 12.5, 8.5, 8, 180.0, 360.0)
			p.fb(cap, c1)
			p.pl(p._arc_pts(12, 12.5, 5, 5, 215.0, 275.0), c2, 1.2)
			p.d(12, 5.3, 1.0, c2)
		"bud":
			p.pl([12, 22, 12, 13], k, 3.4)
			p.pl([12, 22, 12, 13], c2, 1.8)
			p.fb([12, 2.5, 17, 9.5, 15, 15, 9, 15, 7, 9.5], c1)
			p.pl([12, 4.5, 12, 14], k, 0.9)
			p.pl([9.5, 9, 10.5, 14.5], k, 0.9)
			p.pl([14.5, 9, 13.5, 14.5], k, 0.9)
		"tuft":
			if a.size() > 3 and int(a[3]) == 1:   # broad blades with a fold down the middle
				for i in 5:
					var x := 12.0 + (i - 2) * 4.2
					var blade := [12.0 + (i - 2) * 1.2, 21.5, x - 1.6, 12.0, x + (i - 2) * 0.8, 3.5 + absf(i - 2) * 2.0, x + 1.6, 12.0]
					p.f(blade, c1 if i % 2 == 0 else c2)
					p.pl(blade, k, 0.7, true)
			else:   # thin blades
				for i in 7:
					var x := 12.0 + (i - 3) * 3.0
					var blade := [12.0 + (i - 3) * 0.8, 21.5, (12.0 + x) * 0.5, 12.0, x, 3.0 + absf(i - 3) * 1.6]
					p.pl(blade, k, 2.8)
					p.pl(blade, c1 if i % 2 == 0 else c2, 1.4)
			p.e(12, 21, 3.2, 1.6, Glyphs.STRAW)
			p.el(12, 21, 3.2, 1.6, k, 1.2)
		"root":
			p.pl([12, 12, 9, 4], k, 3.2)
			p.pl([12, 12, 9, 4], c2, 1.6)
			p.pl([12, 12, 15.5, 3.5], k, 3.2)
			p.pl([12, 12, 15.5, 3.5], c2, 1.6)
			p.fb([5, 14.5, 9, 12, 15, 12.5, 19.5, 15.5, 17, 20, 11, 19, 6.5, 19.5], c1)
			p.pl([8.5, 13.5, 9.5, 18.5], k, 0.9)
			p.pl([14, 13.5, 14.8, 19], k, 0.9)
		"leaf":
			p.pl([12, 21.5, 12, 17], k, 1.6)
			p.fb([12, 19.5, 5, 13.5, 6, 7.5, 12, 3, 18, 7.5, 19, 13.5], c1)
			p.pl([12, 5, 12, 18.5], c2, 1.1)
			for i in 3:
				p.l(12, 9.0 + i * 3.0, 8.0 - i * 0.2, 7.5 + i * 3.0, c2, 0.9)
				p.l(12, 9.0 + i * 3.0, 16.0 + i * 0.2, 7.5 + i * 3.0, c2, 0.9)
		"fly":
			for s: float in [-1.0, 1.0]:
				p.fb([12, 11.5, 12 + s * 4.0, 4.0, 12 + s * 9.5, 5.0, 12 + s * 9.0, 11.0], c1)
				p.fb([12, 12.5, 12 + s * 8.0, 13.0, 12 + s * 7.0, 18.5, 12 + s * 3.0, 17.5], c1)
				p.d(12 + s * 7.6, 6.6, 1.1, c2)
				p.pl([12, 7, 12 + s * 2.4, 3.5], k, 0.9)
			p.pl([12, 7.5, 12, 17], k, 2.2)
		"hopper":
			p.pl([14, 14.5, 18.5, 7, 21.5, 16.5], k, 1.6)
			p.pl([8, 15.5, 6.5, 19.5], k, 1.2)
			p.pl([10.5, 15.5, 10, 19.5], k, 1.2)
			p.pl([5, 10.5, 2.5, 6], k, 0.9)
			p.fb([3.5, 13.5, 6, 10, 17.5, 11.5, 20.5, 14.5, 9, 16.5], c1)
			p.pl([8, 12.2, 17, 13.4], c2, 1.1)
			p.d(5.8, 12.3, 0.9, k)
		"dragon":
			for s: float in [-1.0, 1.0]:
				p.fb([10, 11.5, 6.5, 11.5 + s * 9.0, 10.5, 11.5 + s * 8.5, 12, 11.5 + s * 1.0], c2)
				p.fb([13, 11.5, 13.5, 11.5 + s * 7.5, 17, 11.5 + s * 7.0, 15.5, 11.5 + s * 1.0], c2)
			p.pl([4, 11.5, 22, 11.5], k, 2.8)
			p.pl([9, 11.5, 21.5, 11.5], c1, 1.4)
			p.db(4.6, 11.5, 2.0, c1)
		"beetle":
			for s: float in [-1.0, 1.0]:
				for i in 3:
					p.pl([12 + s * 4.0, 10.5 + i * 3.4, 12 + s * 8.5, 9.0 + i * 4.6], k, 1.3)
			if a.size() > 3 and int(a[3]) == 1:   # the horn
				p.pl([12, 7.5, 12, 3.5, 14.5, 1.8], k, 2.0)
				p.e(12, 14, 6.0, 7.0, c1)
				p.el(12, 14, 6.0, 7.0, k)
				p.pl([12, 9, 12, 20.5], c2, 1.2)
				p.pl(p._arc_pts(12, 9.5, 5.2, 2.0, 0.0, 180.0), c2, 1.2)
			else:   # clear wings folded over the back
				p.fb([12, 9, 17.5, 12, 15.5, 21.5, 12, 18.5, 8.5, 21.5, 6.5, 12], c2)
				p.e(12, 9, 4.6, 4.2, c1)
				p.el(12, 9, 4.6, 4.2, k)
				p.pl([12, 12, 12, 19], k, 0.9)
				p.d(8.6, 7.0, 1.0, k)
				p.d(15.4, 7.0, 1.0, k)
		"glow":
			p.d(12, 15.5, 7.5, Color(c1, 0.3))
			p.d(12, 15.5, 5.0, Color(c1, 0.55))
			p.fb([9, 7.5, 15, 7.5, 15.5, 13, 8.5, 13], c2)
			p.db(12, 5.6, 2.3, c2)
			p.e(12, 15.8, 3.4, 3.4, c1)
			p.el(12, 15.8, 3.4, 3.4, k, 1.3)
			p.pl([10.8, 3.8, 9.2, 1.8], k, 0.9)
			p.pl([13.2, 3.8, 14.8, 1.8], k, 0.9)
		"frog":
			p.fb([4.5, 19, 2.5, 14.5, 7.5, 13.5], c1)
			p.fb([19.5, 19, 21.5, 14.5, 16.5, 13.5], c1)
			p.e(12, 14, 7.5, 5.8, c1)
			p.el(12, 14, 7.5, 5.8, k)
			p.e(12, 16.2, 4.6, 2.6, c2)
			p.db(8.2, 8.2, 2.5, c1)
			p.db(15.8, 8.2, 2.5, c1)
			p.d(8.2, 8.2, 1.0, k)
			p.d(15.8, 8.2, 1.0, k)
			p.pl(p._arc_pts(12, 12.4, 3.4, 1.6, 15.0, 165.0), k, 1.1)
		_:
			p.db(12, 12, 7, c1)

## A fish seen from the side, head to the left: [.., length, depth, tail (2: deeply forked), marks (1 bars over the
## back, 2 spots, 3 a line along the side, 4 scales), colour of the fins, whiskers].
static func _fish(p: Glyphs.Pen, a: Array, c1: Color, c2: Color) -> void:
	var k := p.k
	var ln := clampf(float(a[3]) if a.size() > 3 else 1.0, 0.7, 1.3)
	var dp := float(a[4]) if a.size() > 4 else 0.3
	var rx := lerpf(5.8, 7.6, (ln - 0.7) / 0.6)
	var ry := clampf(rx * dp * 1.9, 1.9, 6.6)
	var forked := a.size() > 5 and int(a[5]) == 2
	var marks := int(a[6]) if a.size() > 6 else 0
	var fin := _c(a, 7, c1.darkened(0.22))
	var cx := rx + (4.2 if a.size() > 8 and bool(a[8]) else 2.6)   # (room for the whiskers)
	var tx := cx + rx - 0.8   # where the tail begins
	# the tail
	var th := maxf(ry * 1.15, 3.6) if not forked else maxf(ry * 1.0, 4.6)
	var te := minf(22.6, tx + (5.0 if forked else 4.0))
	if forked:
		p.fb([tx - 0.6, 12, te, 12 - th, te - 2.2, 12, te, 12 + th], fin)
	else:
		p.fb([tx - 0.6, 12, te, 12 - th, te - 0.6, 12, te, 12 + th], fin)
	# the fins
	p.fb([cx - rx * 0.4, 12 - ry + 0.8, cx + rx * 0.05, 12 - ry - 3.0, cx + rx * 0.62, 12 - ry + 1.1], fin)
	p.fb([cx - rx * 0.15, 12 + ry - 0.8, cx + rx * 0.2, 12 + ry + 2.6, cx + rx * 0.55, 12 + ry - 1.0], fin)
	# the body: back and belly
	p.e(cx, 12, rx, ry, c1)
	var belly := p._arc_pts(cx, 12.0 + ry * 0.18, rx * 0.94, ry * 0.8, 8.0, 172.0)
	p.f(belly, c2)
	p.el(cx, 12, rx, ry, k)
	match marks:
		1:
			for i in 5:
				var x := cx - rx * 0.45 + i * rx * 0.3
				p.l(x, 12 - ry * 0.82, x + 0.7, 12 - ry * 0.15, k, 0.85)
		2:
			for i in 6:
				p.d(cx - rx * 0.5 + (i % 3) * rx * 0.42 + (0.8 if i > 2 else 0.0), 12 - ry * 0.4 + (ry * 0.6 if i > 2 else 0.0), 0.75, k)
		3:
			p.pl([cx - rx * 0.55, 12, cx + rx * 0.8, 12], k, 0.9)
		4:
			for i in 4:
				p.pl(p._arc_pts(cx - rx * 0.3 + i * rx * 0.32, 12, ry * 0.5, ry * 0.62, -65.0, 65.0), k, 0.75)
	# the head
	p.pl(p._arc_pts(cx - rx * 0.52, 12, ry * 0.5, ry * 0.8, -70.0, 70.0), k, 0.9)
	p.d(cx - rx * 0.74, 12 - ry * 0.22, 1.15, Glyphs.WHITE)
	p.d(cx - rx * 0.76, 12 - ry * 0.22, 0.62, k)
	if a.size() > 8 and bool(a[8]):
		p.pl([cx - rx + 0.3, 12.4, cx - rx - 2.2, 10.0], k, 0.85)
		p.pl([cx - rx + 0.3, 12.8, cx - rx - 2.0, 15.2], k, 0.85)

## 0 a hairy red one, 1 a dark round one with a green cap, 2 a thorny one.
static func _fruit(p: Glyphs.Pen, which: int, c1: Color, c2: Color) -> void:
	var k := p.k
	match which:
		0:
			for i in 16:
				var an := i * TAU / 16.0
				p.l(12 + cos(an) * 6.5, 13 + sin(an) * 6.5, 12 + cos(an + 0.25) * 9.6, 13 + sin(an + 0.25) * 9.6, c2, 1.2)
			p.db(12, 13, 6.8, c1)
			p.pl([12, 6, 13, 2.5], k, 1.5)
		1:
			p.db(12, 13.5, 7.6, c1)
			p.fb(p.star(12, 6.8, 5.0, 2.4, 4, -45.0), c2)
			p.pl([12, 6.5, 12, 2.5], k, 1.6)
			p.d(9, 11, 1.2, Color(1, 1, 1, 0.35))
		_:
			p.fb(p.star(12, 13, 10.0, 7.4, 13), c1)
			for i in 7:
				var an := i * TAU / 7.0
				p.d(12 + cos(an) * 4.2, 13 + sin(an) * 4.2, 0.8, c2)
			p.d(12, 13, 0.8, c2)
			p.pl([12, 4.5, 13.5, 1.8], k, 1.8)

# ---------- in the world ----------

## The thing as it lies (or sits, or hovers) on the ground: a Node3D with the body and a small glint over it.
static func marker(kind: Dictionary) -> Node3D:
	var n := Node3D.new()
	var id := str(kind["id"])
	if not _meshes.has(id):
		_meshes[id] = _mesh(kind)
	var body := MeshInstance3D.new()
	body.name = "body"
	body.mesh = _meshes[id]
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.scale = Vector3.ONE * BIG
	n.add_child(body)
	if _glint == null:   # a four-pointed sparkle that always faces the eye
		var img := Image.create(48, 48, false, Image.FORMAT_RGBA8)
		for y in 48:
			for x in 48:
				var q := Vector2(absf(x - 23.5), absf(y - 23.5)) / 23.5
				var v := pow(q.x, 0.62) + pow(q.y, 0.62)
				img.set_pixel(x, y, Color(1.0, 0.95, 0.7, clampf(smoothstep(1.0, 0.55, v) + 0.5 * smoothstep(0.45, 0.0, q.length()), 0.0, 1.0)))
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.billboard_keep_scale = true
		mat.albedo_texture = ImageTexture.create_from_image(img)
		var quad := QuadMesh.new()
		quad.size = Vector2(0.2, 0.2)
		quad.material = mat
		_glint = quad
	var gl := MeshInstance3D.new()
	gl.name = "glint"
	gl.mesh = _glint
	gl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(gl)
	var shape := str((kind["art"] as Array)[0])
	n.set_meta(&"air", 0.16 if shape in ["fly", "dragon", "glow"] else 0.0)
	return n

static func sway(n: Node3D, t: float) -> void:
	var air := float(n.get_meta(&"air", 0.0))
	var body: Node3D = n.get_node("body")
	var gl: Node3D = n.get_node("glint")
	if air > 0.0:
		body.position = Vector3(sin(t * 1.3) * 0.07, air + sin(t * 2.1) * 0.03, cos(t * 1.7) * 0.07)
		body.rotation.y = t * 0.8
	var tw := 0.5 + 0.5 * sin(t * 2.4)
	gl.position = body.position + Vector3(0, 0.2 + tw * 0.025, 0)
	gl.scale = Vector3.ONE * (0.5 + 0.6 * tw * tw)

static func _mesh(kind: Dictionary) -> Mesh:
	var a: Array = kind["art"]
	var c1 := _c(a, 1, Glyphs.STONE)
	var c2 := _c(a, 2, Glyphs.WHITE)
	var b := MB.new()
	match str(a[0]):
		"fan":
			b.sph(0.05, 0, 0.012, 0, c1, MB.GLAZE, Vector3(1.0, 0.36, 0.86), 8, 4)
			b.sph(0.018, 0, 0.012, 0.04, c2, MB.GLAZE, Vector3(1.0, 0.5, 0.6), 6, 3)
		"snail":
			b.cyl(0.004, 0.034, 0.1, 0, 0.03, 0, c1, MB.GLAZE, 7, Vector3(0, 0, PI * 0.5))
			b.sph(0.02, -0.045, 0.025, 0, c2, MB.GLAZE, Vector3.ONE, 6, 4)
		"cowrie":
			b.sph(0.046, 0, 0.02, 0, c1, MB.GLAZE, Vector3(1.25, 0.62, 0.85), 9, 5)
		"star":
			for i in 5:
				var an := i * TAU / 5.0
				b.cyl(0.004, 0.02, 0.085, cos(an) * 0.04, 0.012, sin(an) * 0.04, c1, MB.PEEL, 5, Vector3(0, -an, -PI * 0.5), 0.3)
			b.sph(0.024, 0, 0.012, 0, c2, MB.PEEL, Vector3(1, 0.6, 1), 6, 3)
		"dome":
			b.sph(0.062, 0, 0.0, 0, c1, MB.GLAZE, Vector3(1.0, 0.6, 1.1), 9, 5)
			b.cyl(0.002, 0.006, 0.1, 0, 0.012, 0.09, c2, MB.PEEL, 4, Vector3(PI * 0.5, 0, 0))
		"hermit":
			b.cyl(0.004, 0.038, 0.075, 0.012, 0.045, 0, c1, MB.GLAZE, 7, Vector3(0, 0, -0.6))
			b.sph(0.02, -0.03, 0.02, 0, c2, MB.GLAZE, Vector3(1.2, 0.8, 1.0), 6, 4)
		"crab":
			b.sph(0.034, 0, 0.026, 0, c1, MB.GLAZE, Vector3(1.3, 0.6, 1.0), 8, 4)
			for s: float in [-1.0, 1.0]:
				b.sph(0.014, s * 0.052, 0.036, 0.022, c2, MB.GLAZE, Vector3.ONE, 5, 3)
				for i in 3:
					b.cyl(0.003, 0.003, 0.05, s * 0.055, 0.016, -0.02 + i * 0.018, c2, MB.PEEL, 4, Vector3(0, 0, s * 1.0))
		"fruit":
			var which := int(a[3]) if a.size() > 3 else 0
			if which == 2:
				b.sph(0.075, 0, 0.065, 0, c1, MB.PEEL, Vector3(1.0, 1.1, 1.0), 9, 6, 0.3, 7)
			else:
				for q: Array in [[0.0, 0.0], [0.07, 0.03], [-0.03, 0.065]]:
					b.sph(0.04, q[0], 0.036, q[1], c1, MB.PEEL, Vector3.ONE, 8, 5, 0.22 if which == 0 else 0.0, 3)
					if which == 1:
						b.sph(0.018, q[0], 0.07, q[1], c2, MB.PEEL, Vector3(1, 0.4, 1), 5, 3)
		"pod":
			for i in 3:
				var z := (i - 1) * 0.035
				b.tube(PackedVector3Array([Vector3(-0.1, 0.012, z), Vector3(-0.03, 0.02, z + 0.012), Vector3(0.04, 0.016, z - 0.008), Vector3(0.1, 0.012, z + 0.006)]), 0.011, c1 if i != 1 else c2, MB.PEEL, 5)
		"curl":
			for i in 3:
				var x := (i - 1) * 0.05
				var z := 0.02 * (i % 2)
				var h := 0.13 + 0.03 * (i % 2)
				b.tube(PackedVector3Array([Vector3(x, 0, z), Vector3(x, h, z), Vector3(x + 0.03, h + 0.03, z), Vector3(x + 0.05, h, z), Vector3(x + 0.03, h - 0.025, z)]), 0.008, c1 if i != 1 else c2, MB.PEEL, 5)
		"shroom":
			for q: Array in [[0.0, 0.0, 1.0], [0.06, 0.03, 0.7], [-0.04, 0.05, 0.8]]:
				var s: float = q[2]
				b.cyl(0.011 * s, 0.014 * s, 0.07 * s, q[0], 0.035 * s, q[1], Color(0.96, 0.94, 0.88), MB.PEEL, 6)
				b.sph(0.042 * s, q[0], 0.07 * s, q[1], c1, MB.PEEL, Vector3(1, 0.55, 1), 8, 4)
		"bud":
			b.cyl(0.008, 0.01, 0.2, 0, 0.1, 0, c2, MB.PEEL, 5)
			b.sph(0.034, 0, 0.22, 0, c1, MB.PEEL, Vector3(0.85, 1.5, 0.85), 8, 5)
			b.frond(0.2, 0.05, 0.3, 0.02, 0, 0, 0.6, 0.9, c2)
		"tuft":
			var broad := a.size() > 3 and int(a[3]) == 1
			for i in 7:
				b.frond(0.2 + 0.05 * (i % 3), 0.045 if broad else 0.014, 0.5, 0, 0, 0, i * TAU / 7.0, 0.95 + 0.15 * (i % 2), c1 if i % 2 == 0 else c2)
		"root":
			b.sph(0.03, 0, 0.012, 0, c1, MB.BARK, Vector3(1.5, 0.7, 0.9), 7, 4, 0.2, 5)
			for i in 4:
				b.frond(0.2, 0.05, 0.4, 0, 0.01, 0, i * TAU / 4.0 + 0.4, 1.1, c2)
		"leaf":
			for i in 6:
				b.frond(0.11, 0.07, 0.35, 0, 0.0, 0, i * TAU / 6.0, 0.5 + 0.2 * (i % 2), c1 if i % 2 == 0 else c2, Color(-1, 0, 0), true)
		"fly":
			b.cyl(0.004, 0.004, 0.05, 0, 0, 0, c2, MB.PEEL, 4, Vector3(PI * 0.5, 0, 0))
			for s: float in [-1.0, 1.0]:
				b.box(0.055, 0.002, 0.06, s * 0.03, 0.012, 0, c1, MB.SILK, Vector3(0, 0, s * 0.5))
		"dragon":
			b.cyl(0.003, 0.005, 0.11, 0, 0, 0, c1, MB.PEEL, 4, Vector3(PI * 0.5, 0, 0))
			b.sph(0.01, 0, 0, 0.055, c1, MB.PEEL, Vector3.ONE, 5, 3)
			for s: float in [-1.0, 1.0]:
				b.box(0.07, 0.002, 0.018, s * 0.04, 0.004, 0.03, c2, MB.SILK)
				b.box(0.06, 0.002, 0.016, s * 0.035, 0.004, 0.006, c2, MB.SILK)
		"glow":
			b.sph(0.016, 0, 0, 0, c1, MB.GLOW, Vector3.ONE, 6, 4)
		"hopper":
			b.sph(0.02, 0, 0.022, 0, c1, MB.PEEL, Vector3(2.4, 0.8, 0.8), 6, 4)
			for s: float in [-1.0, 1.0]:
				b.tube(PackedVector3Array([Vector3(0.01, 0.02, s * 0.014), Vector3(0.03, 0.06, s * 0.022), Vector3(0.055, 0.004, s * 0.028)]), 0.004, c2, MB.PEEL, 4)
		"beetle":
			b.sph(0.03, 0, 0.02, 0, c1, MB.GLAZE, Vector3(1.4, 0.75, 1.0), 8, 4)
			if a.size() > 3 and int(a[3]) == 1:
				b.tube(PackedVector3Array([Vector3(-0.035, 0.02, 0), Vector3(-0.06, 0.03, 0), Vector3(-0.065, 0.055, 0)]), 0.005, c1, MB.PEEL, 4)
			else:
				b.sph(0.03, 0.012, 0.026, 0, c2, MB.PEEL, Vector3(1.4, 0.4, 0.9), 6, 3)
		"frog":
			b.sph(0.034, 0, 0.026, 0, c1, MB.PEEL, Vector3(1.2, 0.75, 1.0), 8, 5)
			for s: float in [-1.0, 1.0]:
				b.sph(0.011, -0.026, 0.05, s * 0.016, c2, MB.PEEL, Vector3.ONE, 5, 3)
				b.sph(0.016, 0.022, 0.012, s * 0.034, c1, MB.PEEL, Vector3(1.4, 0.6, 0.8), 5, 3)
		_:
			b.sph(0.04, 0, 0.03, 0, c1, MB.PEEL)
	b.pattern(0, 3.0)   # (things as small as a finger: their grain is as fine)
	return b.build()
