class_name GuideHand
extends Control
## The hand of the first guide (Tutor): drawn here, it shows a gesture over the living screen: a tap, a drag, two
## fingers going apart, a mouse whose wheel turns, a thumb on the stick, the four keys to walk with, or a trail of arrows. A soft ring opens where it touches. It takes no taps: all of
## them go through to the game. A few rounded boxes and arcs a frame, nothing more.

const SKIN := Color(0.99, 0.93, 0.80)
const EDGE := Color(0.20, 0.11, 0.06)
const TAP := 1.7      # seconds of one showing of each gesture
const DRAG := 2.8
const SLIDE := 4.2    # a drag over the trees: the same, unhurried
const PINCH := 2.6
const WHEEL := 1.8
const STICK := 3.6    # a thumb on the stick: to the right, round and up, and back
const PUSH := 46.0    # ...how far it is pushed
const KEYS := 3.6     # W A S D, one after the other
const WAY := 1.5      # the little arrows that lead to somebody
const NEAR := 42.0    # two fingers: how far from the middle they begin and end, and along which line
const FAR := 92.0
const APART := Vector2(0.5, -0.866)
const BIG := 1.4      # the hand is drawn this much larger than its measures below

var kind := ""                    # "tap", "drag", "slide" (a slow drag over what it lights up), "pinch", "wheel"; "": no hand, only what is ringed
var at := Vector2.ZERO            # where the finger touches
var to := Vector2.ZERO            # drag: where it goes
var box := Rect2()                # the button meant: ringed
var round_spot := false           # ...a place in the kampung: a round ring
var plot := PackedVector2Array()  # the corners of a piece of ground: outlined on the land
var goal := Vector2.INF           # way: whoever or whatever it leads to, if in sight: ringed
var tiles: Array = []             # slide: pieces of ground that light up as it passes: [how far along 0..1, the corners]
var clock := 0.0                  # runs by the clock on the wall
var seen := 0.0                   # since this gesture came: it fades in
var _sb := StyleBoxFlat.new()

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sb.anti_aliasing_size = 1.2

func tick(dt: float) -> void:
	clock += dt
	seen += dt
	queue_redraw()

## A gesture begins again from its start (another step, another place).
func fresh() -> void:
	clock = 0.0
	seen = 0.0

## slide: how far along the finger is (-1: not touching).
func along() -> float:
	var t := fposmod(clock, SLIDE) / SLIDE * DRAG
	return _ease(_part(t, 0.6, 1.7)) if t > 0.5 and t < 2.3 else -1.0

static func _ease(x: float) -> float:   # in and out
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)

static func _out(x: float) -> float:    # quick, then settling
	x = clampf(x, 0.0, 1.0)
	return 1.0 - pow(1.0 - x, 3.0)

static func _part(t: float, from: float, till: float) -> float:
	return clampf((t - from) / (till - from), 0.0, 1.0)

func _rr(r: Rect2, radius: float, col: Color) -> void:
	_sb.bg_color = col
	_sb.set_corner_radius_all(int(radius))
	draw_style_box(_sb, r)

## A ring that reads on sand and at night alike: dark under light.
func _ring(c: Vector2, r: float, col: Color, w := 3.0) -> void:
	if r < 1.0 or col.a <= 0.01:
		return
	draw_arc(c, r, 0.0, TAU, 40, Color(EDGE, col.a * 0.55), w + 2.5, true)
	draw_arc(c, r, 0.0, TAU, 40, col, w, true)

## The ripple of a press: q 0..1 from the touch on.
func _ripple(c: Vector2, q: float, a := 1.0) -> void:
	if q <= 0.0 or q >= 1.0:
		return
	var o := _out(q)
	draw_circle(c, 10.0 + 28.0 * o, Color(1, 1, 1, 0.22 * (1.0 - q) * a), true, -1.0, true)
	_ring(c, 12.0 + 32.0 * o, Color(UI.GOLD.lightened(0.25), (1.0 - q) * a), 3.5)

## The hand, its fingertip at `tip`; `press` 0..1 pushes it down a little; `flip`: it comes from above.
func _hand(tip: Vector2, a: float, press := 0.0, flip := false) -> void:
	if a <= 0.01:
		return
	var s := (1.0 - 0.08 * press) * BIG
	draw_set_transform(tip, (PI - 0.3) if flip else -0.3, Vector2(s, s))
	var parts: Array = [[Rect2(-6.5, 0, 13, 36), 6.5], [Rect2(6.5, 17, 9.5, 18), 4.5], [Rect2(15, 19, 9.5, 16), 4.5], [Rect2(23.5, 22, 9, 14), 4.5],
		[Rect2(-19, 33, 17, 12), 6.0], [Rect2(-9, 26, 42, 30), 11.0]]
	for p: Array in parts:   # a soft shadow, the dark edge, then the hand itself
		_rr((p[0] as Rect2).grow(2.5).grow_individual(-3, -5, 3, 5), float(p[1]) + 2.5, Color(0, 0, 0, 0.16 * a))
	for p: Array in parts:
		_rr((p[0] as Rect2).grow(2.2), float(p[1]) + 2.2, Color(EDGE, a))
	_rr(Rect2(-5, 53, 34, 13).grow(2.2), 5.0, Color(EDGE, a))
	for p: Array in parts:
		_rr(p[0], p[1], Color(SKIN, a))
	for x: float in [6.5, 15.5, 24.0]:   # between the folded fingers
		draw_line(Vector2(x, 27), Vector2(x, 36), Color(EDGE, 0.35 * a), 1.5, true)
	_rr(Rect2(-5, 53, 34, 13), 4.0, Color(UI.MAROON, a))   # a sleeve of the kampung's own colours
	draw_line(Vector2(-3, 57.5), Vector2(27, 57.5), Color(UI.GOLD, a), 2.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## A computer's mouse, its wheel turning forward.
func _mouse(c: Vector2, a: float) -> void:
	var t := fposmod(clock, WHEEL) / WHEEL
	var r := Rect2(c.x - 24.0, c.y - 36.0, 48.0, 72.0)
	_rr(r.grow(2.5).grow_individual(-3, -5, 3, 5), 26.0, Color(0, 0, 0, 0.16 * a))
	_rr(r.grow(2.5), 26.0, Color(EDGE, a))
	_rr(r, 24.0, Color(SKIN, a))
	draw_line(Vector2(c.x, r.position.y + 2.0), Vector2(c.x, c.y - 6.0), Color(EDGE, 0.5 * a), 2.0, true)
	draw_line(Vector2(r.position.x + 3.0, c.y - 6.0), Vector2(r.end.x - 3.0, c.y - 6.0), Color(EDGE, 0.5 * a), 2.0, true)
	var wy := c.y - 20.0 - 6.0 * _ease(_part(t, 0.1, 0.7))
	_rr(Rect2(c.x - 6.5, c.y - 30.0, 13.0, 22.0), 6.5, Color(EDGE, a))
	_rr(Rect2(c.x - 4.0, wy - 5.0, 8.0, 11.0), 4.0, Color(UI.GOLD, a))
	for k in 2:   # two small arrows rise from it
		var q := fposmod(t + k * 0.5, 1.0)
		var y := r.position.y - 10.0 - 16.0 * q
		var al := sin(q * PI) * a
		var pts := PackedVector2Array([Vector2(c.x - 8.0, y + 6.0), Vector2(c.x, y - 2.0), Vector2(c.x + 8.0, y + 6.0)])
		draw_polyline(pts, Color(EDGE, al * 0.6), 6.0, true)
		draw_polyline(pts, Color(UI.GOLD.lightened(0.25), al), 3.5, true)

func _draw() -> void:
	var fade := _out(seen / 0.35)
	# the piece of ground meant
	if plot.size() >= 3:
		var beat := 0.5 + 0.5 * sin(clock * 4.0)
		draw_colored_polygon(plot, Color(UI.GOLD.lightened(0.3), (0.16 + 0.10 * beat) * fade))
		var ring := plot.duplicate()
		ring.append(plot[0])
		draw_polyline(ring, Color(EDGE, 0.6 * fade), 6.0, true)
		draw_polyline(ring, Color(UI.GOLD.lightened(0.3), (0.75 + 0.25 * beat) * fade), 3.0, true)
	# the button or the spot meant
	if box.size.x > 0.0:
		var beat := 0.5 + 0.5 * sin(clock * 4.0)
		if round_spot:
			_ring(box.get_center(), box.size.x * 0.5 + 2.0 * beat, Color(UI.GOLD.lightened(0.2), (0.7 + 0.3 * beat) * fade), 3.0)
		else:
			_sb.draw_center = false
			_sb.set_corner_radius_all(UI.R_BTN + 3)
			_sb.set_border_width_all(6)
			_sb.border_color = Color(EDGE, 0.45 * fade)
			draw_style_box(_sb, box.grow(5.5 + 2.0 * beat))
			_sb.set_border_width_all(3)
			_sb.border_color = Color(UI.GOLD.lightened(0.2), (0.7 + 0.3 * beat) * fade)
			draw_style_box(_sb, box.grow(4.0 + 2.0 * beat))
			_sb.set_border_width_all(0)
			_sb.draw_center = true
	match kind:
		"tap":
			var t := fposmod(clock, TAP)
			var flip := at.y > size.y - 84.0   # no room below: it comes from above
			var off := Vector2(24, 32) * (-1.0 if flip else 1.0)
			var away := 1.0 - _out(_part(t, 0.0, 0.45)) + _ease(_part(t, 0.75, 1.2)) * 0.6
			var press := _ease(_part(t, 0.45, 0.58)) - _ease(_part(t, 0.66, 0.8))
			_ripple(at, _part(t, 0.55, 1.2), fade)
			_hand(at + off * away, fade, press, flip)
		"drag", "slide":
			var t := fposmod(clock, DRAG) if kind == "drag" else fposmod(clock, SLIDE) / SLIDE * DRAG
			for e: Array in tiles:   # laid out on the land as the finger comes by
				if along() >= float(e[0]):
					var fresh_ := _ease(_part(along(), float(e[0]), float(e[0]) + 0.12)) if along() < 1.0 else 1.0
					draw_colored_polygon(e[1], Color(UI.GOLD.lightened(0.3), 0.55 * fade * fresh_ * (1.0 - _part(t, 2.0, 2.3))))
			var a := fade * _part(t, 0.0, 0.25) * (1.0 - _part(t, 2.0, 2.4))
			var q := _ease(_part(t, 0.6, 1.7))
			var p := at.lerp(to, q)
			var lift := 1.0 - _out(_part(t, 0.0, 0.4)) + _ease(_part(t, 1.85, 2.3))
			var press := _ease(_part(t, 0.4, 0.55)) - _ease(_part(t, 1.75, 1.9))
			if q > 0.0:   # where the finger has been
				draw_line(at, p, Color(EDGE, 0.3 * a), 9.0, true)
				draw_line(at, p, Color(1, 1, 1, 0.55 * a), 5.0, true)
			if press > 0.5:
				draw_circle(p, 13.0, Color(1, 1, 1, 0.3 * a), true, -1.0, true)
				_ring(p, 14.0, Color(UI.GOLD.lightened(0.25), a), 2.5)
			_ripple(at, _part(t, 0.45, 1.0), a)
			_hand(p + Vector2(16, 22) * lift, a, press)
		"pinch":
			var t := fposmod(clock, PINCH)
			var a := fade * _part(t, 0.0, 0.25) * (1.0 - _part(t, 1.9, 2.3))
			var d := lerpf(NEAR, FAR, _ease(_part(t, 0.6, 1.6)))
			var v := APART
			var press := _ease(_part(t, 0.35, 0.5)) - _ease(_part(t, 1.7, 1.85))
			for sgn: float in [-1.0, 1.0]:
				var p: Vector2 = at + v * d * sgn
				if press > 0.5:
					draw_line(at + v * NEAR * sgn, p, Color(1, 1, 1, 0.5 * a), 5.0, true)
					draw_circle(p, 13.0, Color(1, 1, 1, 0.3 * a), true, -1.0, true)
					_ring(p, 14.0, Color(UI.GOLD.lightened(0.25), a), 2.5)
				_ripple(at + v * NEAR * sgn, _part(t, 0.4, 0.95), a)
				_hand(p, a, press, sgn > 0.0)
		"wheel":
			_mouse(at, fade)
		"stick":
			var t := fposmod(clock, STICK)
			var a := fade * _part(t, 0.0, 0.25) * (1.0 - _part(t, 3.1, 3.4))
			var press := _ease(_part(t, 0.4, 0.55)) - _ease(_part(t, 2.9, 3.05))
			var out := _ease(_part(t, 0.6, 1.0)) - _ease(_part(t, 2.5, 2.85))
			var p := at + Vector2.from_angle(-PI * 0.5 * _ease(_part(t, 1.3, 2.1))) * PUSH * out
			_ring(at, 58.0, Color(UI.GOLD.lightened(0.25), fade), 3.0)
			if press > 0.5:
				draw_line(at, p, Color(1, 1, 1, 0.5 * a), 5.0, true)
				draw_circle(p, 24.0, Color(1.0, 0.95, 0.84, 0.5 * a))
				_ring(p, 24.0, Color(UI.GOLD.lightened(0.25), a), 2.5)
			_ripple(at, _part(t, 0.45, 1.0), a)
			_hand(p + Vector2(16, 22) * (1.0 - _out(_part(t, 0.0, 0.4)) + _ease(_part(t, 3.0, 3.4))), a, press)
		"keys":
			var t := fposmod(clock, KEYS) / KEYS * 4.0
			var f := get_theme_default_font()
			var k := 0
			for e: Array in [["W", Vector2(0, -23)], ["D", Vector2(46, 23)], ["S", Vector2(0, 23)], ["A", Vector2(-46, 23)]]:
				var q := _ease(_part(t, k + 0.15, k + 0.3)) - _ease(_part(t, k + 0.75, k + 0.9))
				k += 1
				var r := Rect2(at + (e[1] as Vector2) - Vector2(20, 20) + Vector2(0, 3.0 * q), Vector2(40, 40))
				_rr(r.grow(2.5).grow_individual(-3, -5, 3, 5), 10.0, Color(0, 0, 0, 0.16 * fade))
				_rr(Rect2(r.position, r.size + Vector2(0, 5.0 - 3.0 * q)).grow(2.2), 10.0, Color(EDGE, fade))
				_rr(r, 8.0, Color(SKIN.lerp(UI.GOLD, q), fade))
				var w := f.get_string_size(e[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
				draw_string(f, r.get_center() + Vector2(-w * 0.5, 8.0), e[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(EDGE, fade))
		"way":
			if goal != Vector2.INF:
				_ring(goal, 26.0 + 3.0 * sin(clock * 4.0), Color(UI.GOLD.lightened(0.2), 0.85 * fade), 3.0)
			var long := at.distance_to(to)
			var d := (to - at) / maxf(long, 1.0)
			var side := Vector2(-d.y, d.x)
			var n := clampi(int(long / 26.0), 1, 5)
			for k in n:   # they light up one after the other, away from whoever walks
				var p := at + d * (12.0 + 26.0 * k)
				var q := fposmod(clock / WAY - k / 5.0, 1.0)
				var a := fade * (0.45 + 0.55 * pow(1.0 - q, 2.0))
				var pts := PackedVector2Array([p - d * 11.0 + side * 14.0, p, p - d * 11.0 - side * 14.0])
				draw_polyline(pts, Color(EDGE, a * 0.8), 10.0, true)
				draw_polyline(pts, Color(UI.GOLD.lightened(0.25), a), 5.5, true)
