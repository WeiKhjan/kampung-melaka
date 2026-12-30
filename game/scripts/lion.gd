class_name LionDance
extends Node3D
## Southern lion dance: two dancers under one costume. A paper-and-bamboo head with blinking eyes, a hinged mouth and
## twitching ears, a sequinned cloth body in four rippling lengths, and the four trousered legs of the dancers.
## The lion looks along +z at heading 0 (like the villagers) and stands on its own origin.
##   var lion := LionDance.make(0); add_child(lion); lion.position = p; lion.heading = a; lion.play("walk"); lion.speed = 0.6

const ANIMS := ["idle", "walk", "dance", "bow", "rear", "eat"]
const WHITE := Color(0.97, 0.94, 0.87)
const GOLD := Color(0.95, 0.75, 0.2)
const INK := Color(0.09, 0.07, 0.08)

# main cloth, second colour, fur, accent, trousers, flame paint, eyelids
const LOOK := [
	[Color(0.82, 0.09, 0.07), Color(0.97, 0.66, 0.1), Color(0.98, 0.94, 0.84), Color(0.1, 0.58, 0.36), Color(0.95, 0.62, 0.1), Color(1.0, 0.86, 0.5), Color(0.98, 0.7, 0.14)],
	[Color(0.98, 0.7, 0.08), Color(0.84, 0.13, 0.08), Color(0.99, 0.96, 0.9), Color(0.12, 0.45, 0.72), Color(0.84, 0.13, 0.08), Color(0.86, 0.12, 0.08), Color(0.9, 0.22, 0.1)],
	[Color(0.13, 0.13, 0.16), Color(0.95, 0.94, 0.9), Color(0.97, 0.97, 0.94), Color(0.1, 0.62, 0.32), Color(0.15, 0.6, 0.34), Color(0.95, 0.95, 0.92), Color(0.12, 0.66, 0.34)],
]

const HIP := 0.185        # hip height of the dancers when they stand straight
const SPINE := 0.215      # height of the line the cloth hangs from
const SEG := 0.125        # length of one body section
const REAR_Z := -0.2      # rear dancer's place
const STRIDE := 0.17      # length of one prancing step

## Channels of a pose. Feet are given as (forward, lift).
enum J { Y, CROUCH, PITCH, HPITCH, HYAW, HROLL, HOUT, HUP, JAW, LID, EAR, WAVE, SWAY, TAIL, FLZ, FLY, FRZ, FRY, BLZ, BLY, BRZ, BRY, TUCK, WIDE, LEAF, COUNT }

## Facing in radians; plain `position` places the lion.
var heading: float = 0.0:
	set(v):
		heading = v
		rotation.y = v
## Ground speed in tiles per second: with "walk" the feet keep step with it. 0 = prancing on the spot.
var speed: float = 0.0
var anim := "idle"

var _t := 0.0              # time in this animation
var _clock := 0.0          # free-running time for blinks and ripples
var _step := 0.0           # gait phase, in cycles
var _cur := PackedFloat32Array()
var _off := PackedFloat32Array()   # what is left of the previous pose
var _seg: Array[MeshInstance3D] = []
var _leg: Array[MeshInstance3D] = []   # front left, front right, rear left, rear right
var _head: MeshInstance3D
var _jaw: MeshInstance3D
var _lids: MeshInstance3D
var _ears: Array[MeshInstance3D] = []
var _tail: MeshInstance3D
var _greens: MeshInstance3D

static var _cache := {}

static func make(variant: int = 0) -> LionDance:
	MB.init_materials()
	var l := LionDance.new()
	l._build(posmod(variant, LOOK.size()))
	return l

## Changes the animation; the new one blends in over a third of a second.
func play(name_: String) -> void:
	if name_ == anim or name_ not in ANIMS:
		return
	anim = name_
	_t = 0.0
	var next := _target()
	for k in J.COUNT:
		_off[k] = _cur[k] - next[k]

func _process(dt: float) -> void:
	advance(dt)

## Moves the animation on by dt seconds.
func advance(dt: float) -> void:
	_t += dt
	_clock += dt
	var v := speed if speed > 0.0 else 0.55
	_step += dt * v / (2.0 * STRIDE)
	var to := _target()
	var k := smoothstep(0.0, 1.0, clampf(_t / 0.35, 0.0, 1.0))
	for q in J.COUNT:
		_cur[q] = to[q] + _off[q] * (1.0 - k)
	_apply()

# ---------- movement ----------

## A quick down-and-up pulse of width w around time c.
static func _bump(t: float, c: float, w: float) -> float:
	var x := clampf(1.0 - absf(t - c) / w, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)

static func _hold(t: float, a: float, b: float, e := 0.18) -> float:
	return smoothstep(a, a + e, t) * (1.0 - smoothstep(b - e, b, t))

## Gait: the foot slides back while it carries, then swings forward in an arc.
func _foot(p: PackedFloat32Array, ch: int, phase: float, reach: float, lift: float) -> void:
	var f := fposmod(_step + phase, 1.0)
	if f < 0.5:
		p[ch] = reach * (0.5 - f * 2.0)
	else:
		var s := (f - 0.5) * 2.0
		p[ch] = reach * (s * s * (3.0 - 2.0 * s) - 0.5)
		p[ch + 1] = lift * sin(s * PI)

func _target() -> PackedFloat32Array:
	var p := PackedFloat32Array()
	p.resize(J.COUNT)
	var c := _clock
	# always alive: blinking in ones and twos, ears that twitch, cloth that breathes
	var b := fmod(c, 3.1)
	p[J.LID] = maxf(_bump(b, 0.3, 0.13), _bump(b, 0.62, 0.12) if fmod(c, 6.2) > 3.1 else 0.0)
	p[J.EAR] = 0.1 * sin(c * 1.7) + 0.5 * _bump(fmod(c, 2.3), 0.4, 0.12) - 0.4 * _bump(fmod(c, 2.3), 0.6, 0.12)
	p[J.WAVE] = 0.004
	p[J.TAIL] = 0.25 * sin(c * 3.0)
	p[J.JAW] = 0.12 + 0.05 * sin(c * 2.0)
	match anim:
		"idle":
			p[J.HYAW] = 0.32 * sin(_t * 0.9)
			p[J.HROLL] = 0.12 * sin(_t * 0.9 + 0.9)
			p[J.HPITCH] = 0.07 * sin(_t * 1.6)
			p[J.HUP] = 0.01 * sin(_t * 1.6)
			p[J.CROUCH] = 0.006 + 0.006 * sin(_t * 1.6)
			p[J.JAW] += 0.3 * _bump(fmod(_t, 4.0), 2.6, 0.2) + 0.3 * _bump(fmod(_t, 4.0), 3.0, 0.2)
			p[J.SWAY] = 0.05 * sin(_t * 0.9 - 0.6)
		"walk":
			var w := _step * TAU
			var reach := STRIDE
			_foot(p, J.FLZ, 0.0, reach, 0.075)
			_foot(p, J.FRZ, 0.5, reach, 0.075)
			_foot(p, J.BLZ, 0.42, reach, 0.05)
			_foot(p, J.BRZ, 0.92, reach, 0.05)
			p[J.CROUCH] = 0.012 + 0.014 * cos(w * 2.0)
			p[J.HYAW] = 0.22 * sin(w)
			p[J.HROLL] = 0.16 * sin(w + 0.5)
			p[J.HPITCH] = 0.1 * sin(w * 2.0)
			p[J.HUP] = 0.02 * cos(w * 2.0 + 0.6)
			p[J.JAW] = 0.18 + 0.2 * maxf(0.0, sin(w * 2.0))
			p[J.WAVE] = 0.014
			p[J.SWAY] = 0.1 * sin(w - 0.5)
			p[J.TAIL] = 0.5 * sin(w * 2.0)
		"dance":
			var d := fmod(_t, 7.2)
			# shake: the head trembles from side to side
			var a := _hold(d, 0.0, 1.3)
			p[J.HROLL] += a * 0.24 * sin(_t * 21.0)
			p[J.HPITCH] += a * 0.12
			p[J.EAR] += a * 0.35 * sin(_t * 23.0)
			# crouch and wiggle, then leap
			a = _hold(d, 1.2, 2.5, 0.25)
			p[J.CROUCH] += a * 0.075
			p[J.WIDE] += a * 0.6
			p[J.HOUT] += a * 0.03
			p[J.HPITCH] += a * 0.3
			p[J.SWAY] += a * 0.22 * sin(_t * 9.0)
			p[J.TAIL] += a * 0.9 * sin(_t * 16.0)
			a = clampf((d - 2.45) / 0.62, 0.0, 1.0)
			var up := sin(a * PI)
			p[J.Y] += up * 0.2
			p[J.PITCH] += 0.35 * sin(a * TAU * 0.5) * (1.0 - a) * 2.0
			p[J.HPITCH] -= up * 0.35
			p[J.JAW] += up * 0.6
			p[J.FLZ] += up * 0.09
			p[J.FRZ] += up * 0.06
			p[J.BLZ] -= up * 0.09
			p[J.BRZ] -= up * 0.06
			p[J.CROUCH] += _bump(d, 3.15, 0.16) * 0.06
			# head tosses, left, right and round, snapping the mouth
			a = _hold(d, 3.3, 5.2)
			p[J.HYAW] += a * 0.75 * sin((d - 3.3) * 6.6)
			p[J.HROLL] += a * 0.4 * cos((d - 3.3) * 6.6)
			p[J.HUP] += a * 0.035 * absf(cos((d - 3.3) * 6.6))
			p[J.SWAY] += a * 0.2 * sin((d - 3.3) * 6.6 - 0.8)
			p[J.JAW] += a * 0.45 * maxf(0.0, sin((d - 3.3) * 13.2))
			# prancing on the spot, knees high
			a = _hold(d, 5.1, 7.2)
			var w := d * 9.0
			p[J.FLY] += a * 0.09 * maxf(0.0, sin(w))
			p[J.FRY] += a * 0.09 * maxf(0.0, -sin(w))
			p[J.BLY] += a * 0.05 * maxf(0.0, -sin(w))
			p[J.BRY] += a * 0.05 * maxf(0.0, sin(w))
			p[J.CROUCH] += a * 0.015 * (1.0 + cos(w * 2.0))
			p[J.HROLL] += a * 0.25 * sin(w)
			p[J.HYAW] += a * 0.2 * sin(w * 0.5)
			p[J.HPITCH] -= a * 0.12
			p[J.WAVE] = 0.018
		"bow":   # three deep bows, then it looks up again
			var d := fmod(_t, 4.6)
			var a := _bump(d, 0.7, 0.55) + _bump(d, 1.75, 0.55) + _bump(d, 2.8, 0.55)
			p[J.HPITCH] = a * 0.75
			p[J.HUP] = -a * 0.07
			p[J.HOUT] = a * 0.035
			p[J.PITCH] = -a * 0.26
			p[J.CROUCH] = a * 0.03
			p[J.LID] = maxf(p[J.LID], a * 0.75)
			p[J.JAW] = 0.1 + 0.4 * _bump(d, 3.7, 0.3)
			p[J.FLZ] = a * 0.05
			p[J.EAR] += a * 0.5
			p[J.HROLL] = 0.12 * sin(d * 9.0) * _hold(d, 3.3, 4.5)
		"rear":   # the front dancer is lifted: the lion stands tall and paws the air
			p[J.PITCH] = 1.02 + 0.05 * sin(_t * 1.8)
			p[J.TUCK] = 1.0
			p[J.WIDE] = 1.0
			p[J.CROUCH] = 0.018 + 0.008 * sin(_t * 1.8)
			p[J.HPITCH] = -0.12 + 0.12 * sin(_t * 1.8 + 0.7)
			p[J.HYAW] = 0.5 * sin(_t * 1.25)
			p[J.HROLL] = 0.2 * sin(_t * 1.25 + 0.8) + 0.14 * sin(_t * 19.0) * _hold(fmod(_t, 3.0), 1.6, 2.6)
			p[J.JAW] = 0.35 + 0.35 * maxf(0.0, sin(_t * 7.0))
			p[J.FLZ] = 0.05 + 0.05 * sin(_t * 6.0)
			p[J.FRZ] = 0.05 - 0.05 * sin(_t * 6.0)
			p[J.FLY] = 0.03 * sin(_t * 6.0)
			p[J.FRY] = -0.03 * sin(_t * 6.0)
			p[J.WAVE] = 0.01
			p[J.TAIL] = 0.8 * sin(_t * 6.0)
		"eat":   # sniffs the greens, plucks them, chews with its eyes shut, then tosses the leaves about for luck
			var d := fmod(_t, 5.6)
			var a := _hold(d, 0.2, 2.9, 0.5)
			var chew := _hold(d, 1.5, 3.4)
			p[J.HPITCH] = a * 0.8 - 0.6 * _bump(d, 3.85, 0.45) + chew * 0.08 * sin(_t * 15.0)
			p[J.HUP] = -a * 0.105 + 0.04 * _bump(d, 3.85, 0.4)
			p[J.HOUT] = a * (0.05 + 0.025 * sin(d * 8.0) * (1.0 - smoothstep(1.2, 1.5, d)))
			p[J.PITCH] = -a * 0.2
			p[J.CROUCH] = a * 0.05
			p[J.WIDE] = a * 0.5
			p[J.JAW] = 0.1 + 0.55 * _bump(d, 1.35, 0.25) + chew * 0.28 * (0.5 + 0.5 * sin(_t * 15.0)) + 0.8 * _bump(d, 3.85, 0.4)
			p[J.LID] = maxf(p[J.LID] * (1.0 - a), chew * 0.8)
			p[J.HYAW] = 0.5 * sin((d - 3.85) * 9.0) * _hold(d, 3.6, 4.8)
			p[J.TAIL] = 0.9 * sin(_t * 14.0) * maxf(a, 0.3)
			p[J.LEAF] = clampf((d - 3.75) / 1.5, 0.0, 1.0)
	return p

func _apply() -> void:
	var c := _cur
	# the spine: a chain from the rear dancer's back to the front dancer's shoulders, curling up as the lion rears
	var pitch := c[J.PITCH]
	var at := Vector3(0, SPINE - c[J.CROUCH] + c[J.Y], REAR_Z - 0.07)
	var yaw := 0.0
	var front := Transform3D.IDENTITY
	for k in 4:
		var ang: float = pitch * float([0.35, 0.9, 1.05, 1.0][k] if pitch > 0.0 else [0.2, 0.5, 1.0, 1.3][k])
		yaw += c[J.SWAY] * float([-0.6, 0.5, 0.8, 0.5][k])
		var bs := Basis.from_euler(Vector3(-ang, yaw, 0))
		var rip := sin(_clock * 7.0 - k * 1.5) * c[J.WAVE]
		var tr := Transform3D(bs, at + Vector3(0, rip, 0))
		_seg[k].transform = tr
		if k == 0:
			_tail.transform = tr * Transform3D(Basis.from_euler(Vector3(0, c[J.TAIL], 0)), Vector3(0, 0.05, 0.0))
		at += bs * Vector3(0, 0, SEG)
		front = Transform3D(bs, at)
	# the head rides on the front dancer's raised arms and mostly keeps its own level
	var hb := Basis.from_euler(Vector3(c[J.HPITCH] - maxf(pitch, 0.0) * 0.28, c[J.HYAW] + yaw * 0.4, c[J.HROLL]), EULER_ORDER_YXZ)
	var neck := front.origin + front.basis * Vector3(0, 0.02, -0.045) + Vector3(0, 0.075 + c[J.HUP], 0.02 + c[J.HOUT])
	_head.transform = Transform3D(hb, neck)
	_jaw.rotation.x = clampf(c[J.JAW], 0.0, 0.95) * 0.75
	_lids.rotation.x = lerpf(-1.35, 0.35, clampf(c[J.LID], 0.0, 1.0))
	_ears[0].rotation = Vector3(0, -c[J.EAR] * 0.4, c[J.EAR])
	_ears[1].rotation = Vector3(0, c[J.EAR] * 0.4, -c[J.EAR])
	# legs reach from the hips to where the feet belong
	for k in 4:
		var s := -1.0 if k % 2 == 0 else 1.0
		var ch: int = [J.FLZ, J.FRZ, J.BLZ, J.BRZ][k]
		var hip: Vector3
		var foot: Vector3
		if k < 2:
			hip = _seg[3].transform * Vector3(s * 0.058, -0.045, 0.05)
			foot = Vector3(s * (0.06 + 0.03 * c[J.WIDE]), c[ch + 1] + c[J.Y], REAR_Z + 0.36 + c[ch])
			foot = foot.lerp(hip + Vector3(s * 0.02, -0.135 + c[ch + 1], 0.03 + c[ch]), c[J.TUCK])
		else:
			hip = _seg[0].transform * Vector3(s * 0.058, -0.045, 0.07)
			foot = Vector3(s * (0.06 + 0.04 * c[J.WIDE]), c[ch + 1] + c[J.Y], REAR_Z + 0.005 + c[ch] + 0.03 * s * c[J.WIDE])
		var d := hip - foot
		var ln := maxf(d.length(), 0.05)
		var y := d / ln
		var x := y.cross(Vector3.BACK).normalized()
		_leg[k].transform = Transform3D(Basis(x, y * (ln / HIP), x.cross(y)), foot)
	# leaves of the lettuce, flung out and fluttering down
	var lf := c[J.LEAF]
	_greens.visible = lf > 0.01 and lf < 0.99
	if _greens.visible:
		var o := _head.transform * Vector3(0, 0, 0.26)
		_greens.position = Vector3(o.x * 0.3, lerpf(0.42, 0.02, lf * lf) + 0.22 * sin(lf * PI), 0.42)
		_greens.scale = Vector3(0.25 + 0.85 * sqrt(lf), 0.3 + lf * 0.5, 0.25 + 0.85 * sqrt(lf))
		_greens.rotation.y = lf * 1.5

# ---------- the costume ----------

func _part(mesh: Mesh, parent: Node3D, p := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = p
	parent.add_child(mi)
	return mi

func _build(v: int) -> void:
	var m := _meshes(v)
	_cur.resize(J.COUNT)
	_off.resize(J.COUNT)
	for k in 4:
		_seg.append(_part(m["seg%d" % k], self))
	_tail = _part(m["tail"], self)
	for k in 4:
		_leg.append(_part(m["leg"], self))
	_head = _part(m["head"], self)
	_jaw = _part(m["jaw"], _head, Vector3(0, -0.012, 0.01))
	_lids = _part(m["lids"], _head, Vector3(0, 0.112, 0.158))
	for s: float in [-1.0, 1.0]:
		_ears.append(_part(m["ear_l" if s < 0.0 else "ear_r"], _head, Vector3(s * 0.125, 0.165, 0.03)))
	_greens = _part(m["greens"], self)
	_greens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_clock = randf() * 10.0
	_cur = _target()
	_apply()

## Fringe of fur: one tapering lock between every pair of neighbouring points, pointing along `out` (one per point).
static func _fur(b: MB, pts: PackedVector3Array, out: PackedVector3Array, ln: float, col: Color, tip := Color(-1, 0, 0), closed := false) -> void:
	var s := b.leaf
	var n := pts.size()
	for k in (n if closed else n - 1):
		var a := pts[k]
		var c := pts[(k + 1) % n]
		var d := (out[k] + out[(k + 1) % n]).normalized()
		var side := (c - a) * 0.22
		var e := (a + c) * 0.5 + d * ln * (0.85 + 0.3 * Models._w_h(k, 9))
		var nn := (c - a).cross(d).normalized()
		if nn.dot(Vector3(0.3, 1, 0.5)) < 0.0:
			nn = -nn
		var i0 := s.v.size()
		var t := col if tip.r < 0.0 else tip
		for q: Array in [[a - side, 0.86, 0.0], [c + side, 0.86, 0.0], [e, 1.0, 0.35]]:
			var cc := (col if float(q[2]) == 0.0 else t) * float(q[1])
			s.v.append(b.base * (q[0] as Vector3)); s.n.append((b.base.basis * (nn + Vector3.UP * 0.5)).normalized())
			s.c.append(Color(cc.r, cc.g, cc.b, 1.0 - float(q[2]) * 0.4))
			s.uv.append(Vector2(k * 0.07, float(q[2]) * 0.1)); s.uv2.append(Vector2(MB.LEAF, 0))
		b._face(s, i0, i0 + 1, i0 + 2)

## Ring of points (and outward directions) around an axis-aligned ellipse in the plane z.
static func _hoop(c: Vector3, rx: float, ry: float, a0: float, a1: float, n: int, back := 0.0) -> Array:
	var p := PackedVector3Array()
	var o := PackedVector3Array()
	for k in n + 1:
		var a := lerpf(a0, a1, float(k) / n)
		p.append(c + Vector3(cos(a) * rx, sin(a) * ry, 0))
		o.append(Vector3(cos(a), sin(a), back).normalized())
	return [p, o]

## Half cross-section of the hanging cloth, from the left hem over the back to the right hem.
static func _arch(z: float, w: float, top: float, hem: float) -> PackedVector3Array:
	var p := PackedVector3Array()
	p.append(Vector3(-w * 1.06, hem, z))
	for k in 7:
		var a := PI * (1.0 - k / 6.0)
		p.append(Vector3(cos(a) * w, sin(a) * top, z))
	p.append(Vector3(w * 1.06, hem, z))
	return p

static func _meshes(v: int) -> Dictionary:
	if _cache.has(v):
		return _cache[v]
	var look: Array = LOOK[v]
	var main: Color = look[0]
	var second: Color = look[1]
	var fur: Color = look[2]
	var acc: Color = look[3]
	var trou: Color = look[4]
	var out := {}
	var b := MB.new()
	# the four lengths of the body: sequinned cloth, a bright band, fur at every seam, hem and along the spine
	for k in 4:
		var w: float = [0.088, 0.096, 0.098, 0.1][k]
		var top: float = [0.07, 0.078, 0.08, 0.084][k]
		var w0: float = w - 0.006 if k > 0 else 0.066
		var hem := -0.085
		var rows := [_arch(-0.012, w0, top - (0.0 if k > 0 else 0.02), hem), _arch(0.03, w, top, hem), _arch(0.05, w + 0.004, top + 0.003, hem - 0.004), _arch(0.095, w, top, hem), _arch(SEG + 0.012, w - 0.004, top - 0.002, hem)]
		Models._w_skin(b, rows, [main, second, main, main], MB.SONGKET, Vector3(0, -0.02, 0), Vector3(0, -0.02, SEG))
		if k == 0:   # closed rump
			Models._w_poly(b, rows[0], main, MB.SONGKET, Vector3(0, 0, -1))
		# round sequins on the flanks
		for s: float in [-1.0, 1.0]:
			Models._w_disc(b, Vector3(s * (w * 1.0 + 0.008), -0.025, 0.04), Vector3(s, 0.1, 0), 0.02, acc, MB.GOLD, 7)
			Models._w_disc(b, Vector3(s * (w * 1.0 + 0.011), -0.025, 0.04), Vector3(s, 0.1, 0), 0.01, GOLD, MB.GOLD, 6)
			# hem
			var hp := PackedVector3Array()
			var ho := PackedVector3Array()
			for q in 5:
				hp.append(Vector3(s * (w * 1.06 + 0.002), hem + 0.012, -0.01 + (SEG + 0.02) * q / 4.0))
				ho.append(Vector3(s * 0.35, -1, 0))
			_fur(b, hp, ho, 0.05, fur)
			for q in 5:
				hp[q].y += 0.02
			_fur(b, hp, ho, 0.03, second if k % 2 == 0 else acc)
		# seam ruff
		var ruff := PackedVector3Array()
		var ro := PackedVector3Array()
		for q in 14:
			var a := PI * (1.12 - 1.24 * q / 13.0)
			var p := Vector3(cos(a) * (w + 0.003), sin(a) * (top + 0.002), SEG - 0.004)
			ruff.append(p)
			ro.append((Vector3(p.x, p.y * 1.2, 0).normalized() + Vector3(0, 0, -0.9)).normalized())
		_fur(b, ruff, ro, 0.034, fur if k < 3 else second)
		# crest along the spine
		var cp := PackedVector3Array()
		var co := PackedVector3Array()
		for q in 5:
			cp.append(Vector3(0, top - 0.004, -0.01 + SEG * q / 4.0))
			co.append(Vector3(0, 1, -0.55))
		_fur(b, cp, co, 0.055, acc if v != 0 else GOLD, fur)
		for s: float in [-1.0, 1.0]:
			for q in 5:
				cp[q].x = s * 0.012
				co[q] = Vector3(s * 0.8, 1, -0.5)
			_fur(b, cp, co, 0.04, fur)
		out["seg%d" % k] = b.build()
	# tail: a curl with a brush of fur
	b.tube(PackedVector3Array([Vector3(0, -0.01, 0.01), Vector3(0, 0.02, -0.05), Vector3(0, 0.075, -0.075), Vector3(0, 0.125, -0.06)]), 0.022, second, MB.SONGKET, 6, 0.012)
	for k in 9:
		var a := TAU * k / 9.0
		var d := Vector3(cos(a) * 0.55, 0.9, sin(a) * 0.55 - 0.2)
		var side := Vector3(-sin(a), 0, cos(a)) * 0.016
		_fur(b, PackedVector3Array([Vector3(0, 0.118, -0.06) - side, Vector3(0, 0.118, -0.06) + side]), PackedVector3Array([d, d]), 0.085, fur if k % 3 else acc, fur)
	out["tail"] = b.build()
	# a dancer's leg standing on y = 0: loose trousers, two fur cuffs and a cloth shoe
	b.lathe(PackedVector2Array([Vector2(0.024, 0.045), Vector2(0.036, 0.06), Vector2(0.04, 0.1), Vector2(0.045, 0.15), Vector2(0.04, 0.2)]), 0, 0, 0, trou, MB.SONGKET, 6, Vector3.ZERO, 0.3)
	b.cyl(0.02, 0.022, 0.04, 0, 0.014, 0, WHITE, MB.COTTON, 5)
	b.sph(0.032, 0, 0.016, 0.016, main if v != 0 else INK, MB.COTTON, Vector3(0.8, 0.62, 1.45), 6, 3)
	b.box(0.044, 0.007, 0.082, 0, 0.0, 0.018, WHITE)
	for cuff: Array in [[0.066, 0.036, fur], [0.12, 0.043, second if v != 2 else acc]]:
		var h := _hoop(Vector3.ZERO, float(cuff[1]), float(cuff[1]), 0.0, TAU, 8)
		var cp := PackedVector3Array()
		var co := PackedVector3Array()
		for q in 8:
			var p: Vector3 = h[0][q]
			cp.append(Vector3(p.x, cuff[0], p.y))
			co.append(Vector3(p.x, -0.055, p.y).normalized())
		_fur(b, cp, co, 0.04, cuff[2], Color(-1, 0, 0), true)
	out["leg"] = b.build()
	_head_meshes(b, look, v, out)
	# a scatter of lettuce leaves
	for k in 9:
		var a := TAU * k / 9.0 + 0.3
		var r := 0.1 + 0.16 * Models._w_h(k, 2)
		b.frond(0.075, 0.05, 0.9, cos(a) * r, 0.05 * Models._w_h(k, 3), sin(a) * r, a * 2.3, 0.5, Color(0.42, 0.72, 0.24), Color(0.72, 0.88, 0.42), true, 0.4)
	out["greens"] = b.build()
	_cache[v] = out
	return out

## The head: pivot at the back of the neck, looking along +z.
static func _head_meshes(b: MB, look: Array, v: int, out: Dictionary) -> void:
	var main: Color = look[0]
	var second: Color = look[1]
	var fur: Color = look[2]
	var acc: Color = look[3]
	var flame: Color = look[5]
	var f := Chars.FRONT
	# skull and broad upper lip
	var l := Chars.Loft.new([[0.0, 0.085, 0.115, 0.12], [0.012, 0.09, 0.142, 0.15], [0.045, 0.085, 0.152, 0.152], [0.09, 0.07, 0.146, 0.126], [0.145, 0.055, 0.136, 0.118], [0.195, 0.035, 0.105, 0.09], [0.224, 0.02, 0.05, 0.045], [0.232, 0.015, 0.0006, 0.0006]])
	l.skin(b, 14, 8, main, MB.SILK)
	# painted flames sweeping back over the cheeks and brow, dots between them
	for s: float in [-1.0, 1.0]:
		for q in 3:
			var u := 0.3 + 0.13 * q
			l.line(b, u, f + s * (0.95 + 0.1 * q), [Vector2(0, -0.012), Vector2(s * 0.03, 0.004), Vector2(s * 0.062, 0.0), Vector2(s * 0.1, 0.022)], 0.026, [flame, acc, second][q], 0.004 + q * 0.001, 0.05)
		l.dot(b, 0.77, f + s * 0.55, 0.013, 0.013, acc, 0.005, 6)
		l.dot(b, 0.8, f + s * 1.05, 0.011, 0.011, flame, 0.005, 6)
		l.dot(b, 0.74, f + s * 1.5, 0.013, 0.013, second, 0.005, 6)
	# upper lip: a rolled edge in the second colour with white fur below and above it
	var lip := PackedVector3Array()
	var lo := PackedVector3Array()
	var uo := PackedVector3Array()
	for k in 13:
		var a := lerpf(-0.18, PI + 0.18, k / 12.0)
		lip.append(Vector3(cos(a) * 0.15, 0.022, 0.092 + sin(a) * 0.152))
		lo.append(Vector3(cos(a) * 0.55, -1, sin(a) * 0.55).normalized())
		uo.append(Vector3(cos(a), 0.55, sin(a)).normalized())
	b.tube(lip, 0.017, second, MB.SONGKET, 4)
	_fur(b, lip, lo, 0.046, fur)
	_fur(b, lip, uo, 0.036, fur)
	# teeth and the dark of the mouth
	Models._w_disc(b, Vector3(0, 0.004, 0.085), Vector3.DOWN, 0.13, Color(0.3, 0.03, 0.04), MB.COL, 10)
	for k in 5:
		b.box(0.02, 0.02, 0.012, (k - 2) * 0.026, -0.008, 0.222 - absf(k - 2.0) * 0.008, WHITE)
	# nose with flared nostrils
	b.sph(0.034, 0, 0.066, 0.232, acc, MB.GLAZE, Vector3(1.35, 0.8, 0.8), 8, 5)
	for s: float in [-1.0, 1.0]:
		b.sph(0.02, s * 0.037, 0.058, 0.228, acc, MB.GLAZE, Vector3(1, 0.9, 1), 5, 3)
		Models._w_disc(b, Vector3(s * 0.037, 0.057, 0.249), Vector3(0, 0, 1), 0.009, INK, MB.COL, 6)
	# great round eyes ringed in gold, with fur brows
	for s: float in [-1.0, 1.0]:
		var e := Vector3(s * 0.068, 0.112, 0.158)
		b.sph(0.042, e.x, e.y, e.z, Color(1.0, 0.99, 0.95), MB.GLAZE, Vector3(1, 1.05, 1), 9, 5, 0.0, 0, 0.0)
		b.torus(0.044, 0.0085, e.x, e.y, e.z + 0.006, GOLD, MB.GOLD, 10, 3, Vector3(PI * 0.5, 0, 0))
		var g := Vector3(-s * 0.03, 0.16, 1.0).normalized()
		Models._w_disc(b, e + g * 0.0432, g, 0.023, acc if v != 2 else Color(0.8, 0.12, 0.08), MB.COL, 9)
		Models._w_disc(b, e + g * 0.0444, g, 0.016, INK, MB.COL, 8)
		Models._w_disc(b, e + g * 0.0456 + Vector3(-0.006, 0.008, 0), g, 0.006, Color(1, 1, 1), MB.COL, 5)
		var br := _hoop(e + Vector3(0, 0.006, 0.008), 0.05, 0.05, -0.1 if s > 0.0 else PI + 0.1, PI * 0.8 if s > 0.0 else PI * 0.2, 7, 0.35)
		_fur(b, br[0], br[1], 0.045, fur)
	# brow mirror, which frightens evil away
	b.lathe(PackedVector2Array([Vector2(0.032, 0), Vector2(0.03, 0.008), Vector2(0.021, 0.011)]), 0, 0.172, 0.132, GOLD, MB.GOLD, 10, Vector3(PI * 0.32, 0, 0))
	Models._w_disc(b, Vector3(0, 0.1785, 0.1425), Vector3(0, 0.53, 0.85), 0.019, Color(0.8, 0.9, 0.98), MB.GLAZE, 9)
	# curling horn with a knob, and red pompoms on springs
	b.tube(PackedVector3Array([Vector3(0, 0.215, 0.045), Vector3(0, 0.258, 0.05), Vector3(0, 0.295, 0.032), Vector3(0, 0.315, 0.0)]), 0.024, acc, MB.GLAZE, 7, 0.008)
	b.torus(0.025, 0.007, 0, 0.222, 0.046, GOLD, MB.GOLD, 8, 3)
	b.torus(0.02, 0.005, 0, 0.262, 0.049, GOLD, MB.GOLD, 8, 3, Vector3(-0.2, 0, 0))
	for s: float in [-1.0, 1.0]:
		b.tube(PackedVector3Array([Vector3(s * 0.055, 0.2, 0.075), Vector3(s * 0.075, 0.245, 0.09)]), 0.004, GOLD, MB.GOLD, 3)
		b.sph(0.02, s * 0.077, 0.255, 0.092, Color(0.92, 0.12, 0.1) if v != 0 else second, MB.FUR, Vector3.ONE, 6, 3, 0.2, 3)
		# cheek pompoms with tassels
		b.sph(0.024, s * 0.152, 0.05, 0.1, second if v != 2 else acc, MB.FUR, Vector3.ONE, 6, 3, 0.2, 5)
		_fur(b, PackedVector3Array([Vector3(s * 0.155, 0.035, 0.085), Vector3(s * 0.155, 0.035, 0.1), Vector3(s * 0.155, 0.035, 0.115)]), PackedVector3Array([Vector3.DOWN, Vector3.DOWN, Vector3.DOWN]), 0.07, second)
	# mane: two rings of fur behind the face, and the cloth that hides the front dancer
	var m1 := _hoop(Vector3(0, 0.085, 0.01), 0.142, 0.13, -0.45, PI + 0.45, 15, -0.45)
	_fur(b, m1[0], m1[1], 0.062, fur)
	var m2 := _hoop(Vector3(0, 0.085, -0.015), 0.13, 0.12, -0.5, PI + 0.5, 13, -0.9)
	_fur(b, m2[0], m2[1], 0.075, second, fur)
	Models._w_skin(b, [_arch(0.03, 0.128, 0.19, -0.07), _arch(-0.04, 0.12, 0.165, -0.1), _arch(-0.085, 0.105, 0.105, -0.12)], [main, second], MB.SONGKET, Vector3(0, 0, -0.1), Vector3(0, 0, 0.1))
	out["head"] = b.build()
	# lower jaw, hinged at the back: lip, tongue, teeth and a long beard
	var jp := PackedVector3Array()
	var jo := PackedVector3Array()
	for k in 11:
		var a := lerpf(0.0, PI, k / 10.0)
		jp.append(Vector3(cos(a) * 0.118, -0.012, 0.072 + sin(a) * 0.138))
		jo.append(Vector3(cos(a) * 0.35, -1, sin(a) * 0.3).normalized())
	b.tube(jp, 0.015, second, MB.SONGKET, 4)
	b.lathe(PackedVector2Array([Vector2(0.03, -0.05), Vector2(0.09, -0.036), Vector2(0.116, -0.008)]), 0, 0, 0.076, main, MB.SONGKET, 12)
	Models._w_disc(b, Vector3(0, -0.0065, 0.076), Vector3.UP, 0.112, Color(0.45, 0.05, 0.06), MB.COL, 12)
	b.sph(0.05, 0, -0.004, 0.115, Color(0.94, 0.36, 0.4), MB.GLAZE, Vector3(0.85, 0.24, 1.35), 8, 4)
	_fur(b, jp, jo, 0.04, fur)
	var bp := PackedVector3Array()
	var bo := PackedVector3Array()
	for k in 7:
		bp.append(Vector3((k - 3) * 0.02, -0.022, 0.2 - absf(k - 3.0) * 0.008))
		bo.append(Vector3((k - 3) * 0.08, -1, 0.12))
	_fur(b, bp, bo, 0.115, fur, second if v == 1 else fur)
	for k in 7:
		bp[k].z -= 0.02
	_fur(b, bp, bo, 0.09, second)
	out["jaw"] = b.build()
	# eyelids: painted half shells that roll down over the eyes (pivot between the eyes)
	for s: float in [-1.0, 1.0]:
		var i0 := b.solid.v.size()
		for r in 5:
			for q in 9:
				var a := PI * r / 4.0         # front to back over the top
				var t := PI * q / 8.0         # from side to side
				var d := Vector3(cos(t), sin(t) * sin(a), sin(t) * cos(a))
				b.solid.v.append(Vector3(s * 0.068, 0, 0) + d * Vector3(0.0465, 0.049, 0.0475)); b.solid.n.append(d)
				b.solid.c.append(look[6]); b.solid.uv.append(Vector2(t, a) * 0.05); b.solid.uv2.append(Vector2(MB.COL, 0))
		for r in 4:
			for q in 8:
				b._face(b.solid, i0 + r * 9 + q, i0 + r * 9 + q + 1, i0 + r * 9 + q + 10)
				b._face(b.solid, i0 + r * 9 + q, i0 + r * 9 + q + 10, i0 + r * 9 + q + 9)
		var lash := PackedVector3Array()
		var lashes := PackedVector3Array()
		for q in 6:
			var t := PI * (q + 1.0) / 7.0
			lash.append(Vector3(s * 0.068 + cos(t) * 0.047, 0.002, sin(t) * 0.048))
			lashes.append(Vector3(cos(t), 0.25, sin(t)))
		_fur(b, lash, lashes, 0.02, INK)
	out["lids"] = b.build()
	# ears: leaf shaped, lined with fur
	for s: float in [-1.0, 1.0]:
		var o := Vector3(s * 0.8, 0.45, 0.1).normalized()
		var side := Vector3(0, -0.3, 1).normalized()
		var nn := side.cross(o) * s
		var pts := PackedVector3Array([-side * 0.012, -side * 0.032 + o * 0.035, o * 0.1, side * 0.032 + o * 0.035, side * 0.012])
		Models._w_poly(b, pts, main, MB.LEAF, nn)
		var inner := PackedVector3Array()
		for p in pts:
			inner.append(p * 0.68 + nn * 0.004)
		Models._w_poly(b, inner, second if v != 2 else acc, MB.LEAF, nn)
		_fur(b, pts, PackedVector3Array([-side, -side + o * 0.5, o, side + o * 0.5, side]), 0.028, fur)
		out["ear_l" if s < 0.0 else "ear_r"] = b.build()
