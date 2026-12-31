class_name Elephant
extends RefCounted
## The body of the royal elephant (Outing brings it out on feast days): one skinned figure, and how it moves. It knows
## nothing of the kampung. An Asian elephant: the head with its two domes is the highest point, the back is round, the ears
## are small, the toes have nails. Its skin is a stuff of its own (MB.HIDE).
##   var e := Elephant.new(); add_child(e.root)
##   e.root.position / rotation.y are set by whoever leads it; then each frame
##   e.step(distance, turned, dt)    how far it went along the way it faces, and how much it turned
##   e.pose(dt)                      everything else: a foot stands where it was set down while the body goes over it
##   e.down_to = 1.0                 it kneels: the hindquarters first, then the front; 0.0: up again, the front first
##   e.trunk_do("drink")             what the trunk is at (TRUNKS)
##   e.saddle(), e.neck()            where a rider sits, in the frame of the root
## Lengths are tiles (a villager is 0.6 tall). It faces +z, y = 0 is the ground.

const BIG := 1.12                       # how large it is drawn: the lengths below are its own, the ways it goes are the map's
const HIP := 0.60                       # height of the joints of the legs in the body
const FRONT := Vector2(0.125, 0.285)
const BACK := Vector2(0.122, -0.325)
const KNEE := 0.33
const ANKLE := 0.07
const UPPER := HIP - KNEE
const LOWER := KNEE - ANKLE
const DROP := 0.29                      # how far the body comes down when it kneels
const FORE_REACH := 0.33                # kneeling: the forefeet are stretched out in front ...
const HIND_REACH := -0.33               # ... and the hind ones out behind
const STRIDE := 0.46                    # tiles the body goes forward in one round of the four legs
const TURN_PH := 0.62                   # rounds of the legs to a radian turned on the spot
const DUTY := 0.74                      # part of the round a foot stands on the ground: always two, mostly three
const ORDER := [0.75, 0.25, 0.5, 0.0]   # fore right, fore left, hind right, hind left: left hind, left fore, right hind, right fore
const FAR_FOOT := 0.2                   # a standing foot left further than this from under its hip is set down anew
const NECK := Vector3(0, 0.80, 0.37)    # what the head turns about
const EAR := Vector3(0.14, 0.93, 0.5)
const TAIL := Vector3(0, 0.80, -0.505)
const TRUNK := [Vector2(0.715, 0.735), Vector2(0.61, 0.765), Vector2(0.505, 0.778), Vector2(0.40, 0.783), Vector2(0.30, 0.787), Vector2(0.205, 0.792), Vector2(0.115, 0.803)]   # (height, forward) of its joints
const TRUNK_END := Vector3(0, 0.04, 0.845)
const SEAT := Vector3(0, 0.985, -0.075)  # where the howdah stands on the back
const RIDE := Vector3(0, 0.965, 0.335)   # where the one who guides it sits: on the neck, the knees behind the ears
const LENGTH := 1.4                     # from the tail to the brow
const HALF := 0.27                      # half its width

enum { BODY, HEAD, EAR_R, EAR_L, TIP_R, TIP_L, TRUNK0, TAIL0 = 13, TAIL1, LEG0, EYES = 27, LIDS, BONES }

## The curl of the trunk, joint by joint (positive: in toward the legs), and how far the head goes with it.
const TRUNKS := {
	"hang": [0.02, 0.03, 0.02, 0.0, -0.08, -0.24, -0.4, 0.0],
	"sniff": [-0.1, -0.12, -0.1, 0.02, 0.1, -0.25, -0.5, 0.14],
	"drink": [-0.12, -0.12, -0.1, -0.02, 0.1, 0.12, 0.05, 0.3],
	"mouth": [0.08, 0.3, 0.62, 0.8, 0.8, 0.62, 0.3, -0.12],
	"spray": [-0.55, -0.72, -0.72, -0.55, -0.42, -0.3, -0.1, -0.3],
	"greet": [-0.42, -0.55, -0.5, -0.3, 0.2, 0.35, 0.3, -0.16],
	"tuck": [0.1, 0.16, 0.22, 0.25, 0.2, 0.0, -0.4, 0.04],
	"side": [-0.1, -0.12, -0.12, -0.05, 0.0, -0.2, -0.35, 0.05],
}

var root := Node3D.new()
var skel := Skeleton3D.new()
var hide: MeshInstance3D
var dress: MeshInstance3D               # the trappings, on the same bones
var howdah: MeshInstance3D
var t := 0.0
var ph := 0.0                           # rounds of the legs, from the ground covered and the turns made
var mv := 0.0                           # 0 standing .. 1 going
var vel := 0.0
var spin := 0.0
var plant: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]   # where each foot stands, on the map
var down_to := 0.0
var down := 0.0
var trunk := "hang"
var trunk_speed := 2.0
var trunk_side := 0.0                   # to its left (1) or right (-1)
var yaw_to := 0.0
var nod_to := 0.0
var alert := 0.0                        # ears spread
var floor_at := Callable()              # how much higher than under its middle the ground lies: func(Vector2) -> float
var body_at := Transform3D.IDENTITY     # the body and the head as last posed, in the frame of the root
var head_at := Transform3D.IDENTITY
var tip_at := Vector3.ZERO              # the end of the trunk, in the frame of the root
var slid := 0.0                         # the most a standing foot has moved in one frame (checks)
var off_floor := 0.0                    # the most a standing foot is above or below its ground (checks)
var in_air := 0                         # feet in the air (checks)
var _curl := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0])
var _side := 0.0
var _yaw := 0.0
var _nod := 0.0
var _pitch := 0.0
var _sag := 0.0                          # how much lower it goes where the ground falls away under a foot
var _rise := 0.0
var _from: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
var _last: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
var _v0 := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _air := PackedByteArray([0, 0, 0, 0])
var _hop := PackedFloat32Array([-1.0, -1.0, -1.0, -1.0])
var _fresh := true
static var _mesh: ArrayMesh = null
static var _cloth: ArrayMesh = null
static var _seat: ArrayMesh = null
static var _bind: Skin = null

func _init() -> void:
	for k in BONES:
		skel.add_bone("e%d" % k)
		skel.set_bone_rest(k, Transform3D(Basis.IDENTITY, rest(k)))   # (no bone hangs on another: pose() says where each is)
		skel.set_bone_pose_position(k, rest(k))
	if _bind == null:
		_bind = skel.create_skin_from_rest_transforms()
	root.scale = Vector3.ONE * BIG
	root.set_meta(&"shade_size", Vector2(2.0, 3.1))
	root.add_to_group(&"afoot")   # (Soles)
	root.add_child(skel)
	hide = _part(_mesh_hide())
	dress = _part(_mesh_dress())
	howdah = MeshInstance3D.new()
	howdah.mesh = _mesh_howdah()
	root.add_child(howdah)
	pose(0.0)

func _part(m: ArrayMesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.skin = _bind
	mi.custom_aabb = AABB(Vector3(-0.7, -0.2, -0.95), Vector3(1.4, 2.1, 2.3))   # room for every pose
	skel.add_child(mi)
	if not Stumble.off.has("bones"):
		mi.skeleton = NodePath("..")
	return mi

## With its cloths and the seat, or bare (going to bathe).
func dressed(on: bool) -> void:
	dress.visible = on
	howdah.visible = on

static func rest(k: int) -> Vector3:
	if k == EYES or k == LIDS:
		return Vector3(0, 0.811 if k == EYES else 0.824, 0.659)
	if k >= LEG0:
		var leg := (k - LEG0) / 3
		var at := FRONT if leg < 2 else BACK
		return Vector3(at.x * (-1.0 if leg % 2 == 0 else 1.0), [HIP, KNEE, ANKLE][(k - LEG0) % 3], at.y)
	if k >= TRUNK0 and k < TAIL0:
		var q: Vector2 = TRUNK[k - TRUNK0]
		return Vector3(0, q.x, q.y)
	match k:
		BODY: return Vector3(0, HIP, 0)
		HEAD: return NECK
		EAR_R: return Vector3(-EAR.x, EAR.y, EAR.z)
		EAR_L: return EAR
		TIP_R: return Vector3(-EAR.x - 0.08, EAR.y, EAR.z - 0.1)
		TIP_L: return Vector3(EAR.x + 0.08, EAR.y, EAR.z - 0.1)
		TAIL0: return TAIL
	return TAIL + Vector3(0, -0.2, -0.045)

# ---------- moving ----------

func stand_fresh() -> void:
	_fresh = true

func trunk_do(what: String, speed := 2.0, side := 0.0) -> void:
	trunk = what
	trunk_speed = speed
	trunk_side = side

## It has gone so far along the way it faces (backwards: less than nothing) and turned so much.
func step(ds: float, turned: float, dt: float) -> void:
	var per := 1.0 / maxf(dt, 0.0001)
	var k := 1.0 - exp(-dt * 6.0)
	vel = lerpf(vel, ds * per, k)
	spin = lerpf(spin, turned * per, k)
	ph = fposmod(ph + maxf(absf(ds) / (STRIDE * BIG), absf(turned) * TURN_PH), 1.0)
	mv = lerpf(mv, clampf(maxf(absf(ds) * per / 0.12, absf(turned) * per / 0.3), 0.0, 1.0), 1.0 - exp(-dt * 4.0))

## Where a rider of the howdah sits, and the one on the neck (in the frame of the root; the basis leans with the body).
func saddle() -> Transform3D:
	return body_at * Transform3D(Basis.IDENTITY, SEAT)

func neck() -> Transform3D:
	return body_at * Transform3D(Basis.IDENTITY, RIDE)

## The brow, over which one climbs up while it kneels.
func brow() -> Vector3:
	return head_at * Vector3(0, 1.0, 0.62)

func settle(dt: float) -> void:
	down = move_toward(down, down_to, dt / (4.2 if down_to > down else 3.8))

func pose(dt: float, low := false) -> void:
	t += dt
	settle(dt)
	var a := ph * TAU
	var go := mv
	var dr := smoothstep(0.0, 0.62, down)
	var df := smoothstep(0.38, 1.0, down)
	var breath := sin(t * 1.25)
	# the ground under it
	var pos := Vector2(root.position.x, root.position.z)
	var fc := root.rotation.y
	var fwd := Vector2(sin(fc), cos(fc))
	var right := Vector2(fwd.y, -fwd.x)      # its x: its left hand side
	var gf := 0.0
	var gb := 0.0
	if floor_at.is_valid():
		gf = float(floor_at.call(pos + fwd * FRONT.y * BIG)) / BIG
		gb = float(floor_at.call(pos + fwd * BACK.y * BIG)) / BIG
	var soft := 1.0 - exp(-dt * 5.0) if not _fresh else 1.0
	_rise = lerpf(_rise, (gf + gb) * 0.5, soft)
	_pitch = lerpf(_pitch, atan2(gb - gf, FRONT.y - BACK.y), soft)
	# the body: heavy, it sinks a little on every step and leans over the feet that stand
	var drop_f := DROP * smoothstep(0.12, 1.0, df)
	var drop_b := DROP * smoothstep(0.12, 1.0, dr)
	var idle := (1.0 - go) * (1.0 - maxf(df, dr))
	var shift := sin(t * 0.55) * idle                       # standing, the weight goes from one side to the other
	var pitch := _pitch + atan2(drop_f - drop_b, FRONT.y - BACK.y) + 0.012 * go * sin(a * 2.0 + 0.9)
	var bank := 0.026 * go * sin(a + 0.5) + 0.012 * shift + 0.03 * sin(PI * dr) * sin(dr * 9.0)
	var tb := Basis.from_euler(Vector3(pitch, 0.018 * go * sin(a + 2.0), bank))
	var piv := Vector3(0, HIP, 0)
	var org := Vector3(0.014 * go * sin(a + 0.4) + 0.012 * shift, HIP - 0.017 - 0.006 * go * (1.0 - cos(a * 2.0)) + _rise - (drop_f + drop_b) * 0.5, -0.02 * df)
	var sag := 0.0
	if floor_at.is_valid() and not _fresh and down <= 0.0:
		for k in 4:
			if _air[k] == 1 and mv > 0.05:
				continue
			var at := BACK if k >= 2 else FRONT
			var hip := tb * Vector3(at.x * (-1.0 if k % 2 == 0 else 1.0), 0, at.y) + org
			var rel := (plant[k] - pos) / BIG
			var off := Vector2(rel.dot(right) - hip.x, rel.dot(fwd) - hip.z).length()
			var long := (UPPER + LOWER) * 1.045
			var high := float(floor_at.call(plant[k])) / BIG + ANKLE + sqrt(maxf(long * long - off * off, 0.0))
			sag = maxf(sag, hip.y - high)
	sag = minf(sag, 0.09)
	_sag = move_toward(_sag, sag, dt * (0.5 if sag > _sag else 0.12))
	org.y -= _sag
	body_at = Transform3D(tb * Basis.from_scale(Vector3(1.0 + breath * 0.008, 1.0 + breath * 0.004, 1.0)), org) * Transform3D(Basis.IDENTITY, -piv)
	var stiff := Transform3D(tb, org) * Transform3D(Basis.IDENTITY, -piv)   # (without the breath, for whatever hangs on it)
	_whole(BODY, body_at, rest(BODY))
	# legs
	var rate := maxf(absf(vel) / (STRIDE * BIG), absf(spin) * TURN_PH)
	var half := 0.5 * DUTY / rate if rate > 0.02 else 0.0
	var lead := fwd * clampf(vel * half, -0.21, 0.21)
	var swing := clampf(spin * half, -0.6, 0.6)
	slid = 0.0
	off_floor = 0.0
	in_air = 0
	for k in 4:
		var hind := k >= 2
		var at := BACK if hind else FRONT
		var s := -1.0 if k % 2 == 0 else 1.0
		var hip := stiff * Vector3(at.x * s, HIP, at.y)
		var f := dr if hind else df
		var under := pos + (right * at.x * s + fwd * at.y) * BIG
		# kneeling, one foot after the other is set out in front or behind
		var q := smoothstep(0.04, 0.42, f) if s > 0.0 else smoothstep(0.26, 0.66, f)
		var out := (fwd * (HIND_REACH if hind else FORE_REACH) + right * s * (0.05 if hind else 0.03)) * q * BIG
		var u := fposmod(ph - float(ORDER[k]), 1.0)
		if _fresh:
			plant[k] = under + out
			_air[k] = 0
			_hop[k] = -1.0
		var p := plant[k]
		var lift := 0.0
		var toe := 0.0
		var stood := false
		if f > 0.0:
			p = p.lerp(under, 1.0 - exp(-dt * 3.0)) if q <= 0.0 else p
			var want := under + out
			if q > 0.0:
				p = plant[k].lerp(want, 1.0 if q >= 1.0 else clampf(dt * 9.0, 0.0, 1.0))
			lift = 0.05 * sin(PI * q)
			plant[k] = p
			_hop[k] = -1.0
			_air[k] = 0
		elif _hop[k] >= 0.0:
			_hop[k] += dt / 0.55
			var v := minf(_hop[k], 1.0)
			p = _from[k].lerp(under, smoothstep(0.0, 1.0, v))
			lift = sin(PI * v) * 0.04
			if v >= 1.0:
				_hop[k] = -1.0
				plant[k] = p
		elif u > DUTY and mv > 0.05:
			var v := (u - DUTY) / (1.0 - DUTY)
			if _air[k] == 0:
				_air[k] = 1
				_from[k] = plant[k]
				_v0[k] = minf(v, 0.9)
			var w := clampf((v - _v0[k]) / (1.0 - _v0[k]), 0.0, 1.0)
			var to := pos + (under - pos).rotated(-swing) + lead
			p = _from[k].lerp(to, smoothstep(0.0, 1.0, w))
			lift = sin(PI * pow(w, 0.8)) * 0.062 * smoothstep(0.05, 0.4, mv)
			toe = sin(PI * w) * 0.5 - 0.3 * smoothstep(0.6, 1.0, w) * (1.0 - smoothstep(0.92, 1.0, w))
			plant[k] = p
			in_air += 1
		else:
			_air[k] = 0
			stood = true
			if p.distance_to(under) > FAR_FOOT or (mv < 0.1 and p.distance_to(under) > 0.07 and _calm(k)):
				_hop[k] = 0.0       # (standing still, it gathers its feet under it, one at a time)
				_from[k] = p
		if stood and not _fresh:
			slid = maxf(slid, p.distance_to(_last[k]))
		_last[k] = p
		var rel := (p - pos) / BIG
		var g := float(floor_at.call(p)) / BIG if floor_at.is_valid() else 0.0
		var sole := Vector3(rel.dot(right), g + lift, rel.dot(fwd))
		# the heel comes up at the end of a stance, as the body goes over it
		var fold := Vector3(0.95 * q if hind else -0.5 * smoothstep(0.7, 1.0, df), 0, 0)
		var ankle := sole + Vector3(0, ANKLE + (0.012 * q if hind else 0.02 * q), 0)
		var got := _leg(k, hip, ankle, s, f, hind, tb)
		if stood:
			off_floor = maxf(off_floor, absf(got.y - ankle.y))
		_put(LEG0 + k * 3 + 2, Transform3D(Basis.from_euler(Vector3(toe, 0, 0) + fold), got))
	_fresh = false
	# head, ears, trunk
	var goal: Array = TRUNKS[trunk]
	var tk := 1.0 - exp(-dt * trunk_speed)
	for k in 8:
		_curl[k] = lerpf(_curl[k], float(goal[k]), tk)
	_side = lerpf(_side, trunk_side, tk)
	_yaw = lerpf(_yaw, yaw_to, 1.0 - exp(-dt * 1.6))
	_nod = lerpf(_nod, nod_to, 1.0 - exp(-dt * 1.8))
	var nod := _nod + _curl[7] + 0.035 * go * sin(a * 2.0 + 1.6) - pitch * 0.75 + 0.012 * breath
	var hb := tb * Basis.from_euler(Vector3(nod, _yaw + 0.05 * sin(t * 0.37) * idle, 0.02 * sin(t * 0.43)))
	head_at = Transform3D(hb, stiff * NECK) * Transform3D(Basis.IDENTITY, -NECK)
	_whole(HEAD, head_at, NECK)
	# The upper lid falls quickly, then opens slowly. Narrow the eyes against the spray.
	var c := fposmod(t, 10.8)
	var blink := Anim.hill(c, 2.28, 2.39, 2.46, 2.7) + Anim.hill(c, 7.85, 7.94, 7.99, 8.18)
	var shut := maxf(blink, 0.85 * smoothstep(0.56, 0.70, -_curl[1]))
	var eye := Basis.from_scale(Vector3(1.0 - 0.035 * shut, 1.0 - 0.94 * shut, 1.0))
	_put(EYES, head_at * Transform3D(eye, rest(EYES) - Vector3.UP * (0.004 * shut)))
	_put(LIDS, head_at * Transform3D(Basis.IDENTITY, rest(LIDS) - Vector3.UP * (0.0115 * shut)))
	# Cooling sweeps and an occasional quicker flick of one ear. The flexible hem follows the root.
	var strength := 0.0 if low else 0.55 + 0.45 * sin(t * 0.31)
	for k in 2:
		var s := -1.0 if k == 0 else 1.0
		var phase := t * 2.1 + s * 0.24
		var flick := fposmod(t + 4.3 * k, 9.7)
		var flap := (0.5 + 0.5 * sin(phase)) * strength
		var snap := 0.0 if low else Anim.hill(flick, 3.0, 3.14, 3.19, 3.58) * (1.0 - alert)
		var open := 0.05 + 0.34 * flap + 0.75 * alert + 0.34 * snap
		var eb := Basis.from_euler(Vector3(0.0, -s * open, 0.0))
		var e := rest(EAR_R + k)
		var et := head_at * Transform3D(eb, e)
		_put(EAR_R + k, et)
		var late := 0.32 * sin(phase - 1.1) * strength - 0.16 * snap
		_put(TIP_R + k, et * Transform3D(Basis.from_euler(Vector3(0.0, -s * (late - 0.1 * alert), 0.0)), rest(TIP_R + k) - e))
	var tr := head_at
	var before := Vector3.ZERO
	for k in 7:
		var j := rest(TRUNK0 + k)
		var w := float(k) / 6.0
		var x := _curl[k] + (0.03 + 0.05 * w) * sin(t * 0.9 - k * 0.55) + 0.05 * go * sin(a * 2.0 - k * 0.5) * w
		var z := _side * 0.17 + 0.035 * sin(t * 0.63 - k * 0.6) + 0.06 * go * sin(a - k * 0.45)
		var rb := Basis.from_euler(Vector3(x, 0, z))
		tr = tr * Transform3D(rb, j - before) if k > 0 else tr * Transform3D(rb, j)
		before = j
		_put(TRUNK0 + k, tr)
	tip_at = tr * (TRUNK_END - before)
	# tail
	var wag := sin(t * 1.4) * 0.22 * (0.4 + 0.6 * smoothstep(0.0, 0.5, sin(t * 0.47))) + 0.12 * go * sin(a)
	var t0 := stiff * Transform3D(Basis.from_euler(Vector3(0.1 + 0.12 * dr - pitch * 0.8, 0, wag)), TAIL)
	_put(TAIL0, t0)
	_put(TAIL1, t0 * Transform3D(Basis.from_euler(Vector3(0.05 + 0.3 * dr + 0.06 * sin(t * 1.1), 0, wag * 1.3)), rest(TAIL1) - TAIL))
	howdah.transform = stiff * Transform3D(Basis.IDENTITY, SEAT)

## No other foot is being moved: one at a time.
func _calm(k: int) -> bool:
	for i in 4:
		if i != k and _hop[i] >= 0.0:
			return false
	return down <= 0.0 and down_to <= 0.0

## Hip, knee and ankle of one leg. The knees point forward; when the forelegs are laid out in front their elbows come down,
## turning outward on the way (the leg is all but straight then). Returns where the ankle came to be.
func _leg(k: int, hip: Vector3, ankle: Vector3, s: float, f: float, hind: bool, tb: Basis) -> Vector3:
	var d := ankle - hip
	var ln := d.length()
	var most := (UPPER + LOWER) * 1.05
	if ln > most:
		d *= most / ln
		ln = most
		ankle = hip + d
	var dir := d / ln
	var x := tb.x.normalized()
	var ahead := x.cross(-dir).normalized()                 # square to the leg, forward: where a knee points
	ahead = -ahead if ahead.dot(Vector3(0, 0, 1)) < 0.0 and absf(dir.y) > 0.3 else ahead
	var phi := 0.0 if hind else PI * smoothstep(0.3, 0.62, f)
	var pole := (ahead * cos(phi) + x * s * sin(phi)).normalized()
	var big := maxf(ln / (UPPER + LOWER), 1.0)
	var c := clampf((UPPER * UPPER * big * big + ln * ln - LOWER * LOWER * big * big) / (2.0 * UPPER * big * ln), -1.0, 1.0)
	var knee := hip + dir * UPPER * big * c + pole * UPPER * big * sqrt(maxf(1.0 - c * c, 0.0))
	_bone(LEG0 + k * 3, hip, knee, x, UPPER)
	_bone(LEG0 + k * 3 + 1, knee, ankle, x, LOWER)
	return ankle

## A bone from one point to another; at rest it hangs straight down.
func _bone(i: int, from: Vector3, to: Vector3, x: Vector3, ln: float) -> void:
	var y := from - to
	var l := y.length()
	y /= maxf(l, 0.001)
	var xx := (x - y * x.dot(y)).normalized()
	_put(i, Transform3D(Basis(xx, y * (l / ln), xx.cross(y)), from))

func _put(i: int, tr: Transform3D) -> void:
	skel.set_bone_pose(i, tr)

func _whole(i: int, whole: Transform3D, at: Vector3) -> void:
	skel.set_bone_pose(i, whole * Transform3D(Basis.IDENTITY, at))

# ---------- its shape ----------

const GREY := "867d78"
const DARK := "655e5c"
const PINK := "c39a8c"
const DUST := "9c8b7a"

class Weave extends RefCounted:   # collects the skinned parts
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()
	var bones := PackedInt32Array()
	var wts := PackedFloat32Array()

	## what: func(Vector3, int) -> [bone, weight, bone, weight], from the point at rest and its number in the builder.
	func add(b: MB, what: Callable) -> void:
		var i0 := v.size()
		for i in b.solid.v.size():
			var p := b.solid.v[i]
			v.append(p)
			var w: Array = what.call(p, i)
			bones.append(w[0]); bones.append(w[2]); bones.append(0); bones.append(0)
			wts.append(w[1]); wts.append(w[3]); wts.append(0.0); wts.append(0.0)
		n.append_array(b.solid.n)
		c.append_array(b.solid.c)
		uv.append_array(b.solid.uv)
		uv2.append_array(b.solid.uv2)
		for i in b.solid.idx:
			idx.append(i0 + i)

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
		var im := ImporterMesh.new()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, MB.mat_solid)
		im.generate_lods(60.0, 60.0, [])
		return im.get_mesh()

static func _body_loft() -> Chars.Loft:
	return Chars.Loft.new([[0.70, -0.545, 0.004, 0.004], [0.70, -0.53, 0.095, 0.115], [0.69, -0.465, 0.17, 0.195], [0.685, -0.35, 0.213, 0.245], [0.672, -0.19, 0.24, 0.285],
		[0.672, -0.02, 0.252, 0.305], [0.69, 0.14, 0.238, 0.285], [0.72, 0.28, 0.2, 0.245], [0.75, 0.39, 0.155, 0.2], [0.77, 0.47, 0.11, 0.15], [0.775, 0.5, 0.004, 0.004]])

static func _head_loft() -> Chars.Loft:
	var g: Array = [[0.80, 0.33, 0.12, 0.165], [0.835, 0.41, 0.15, 0.187], [0.855, 0.50, 0.163, 0.198], [0.845, 0.585, 0.152, 0.186], [0.80, 0.665, 0.122, 0.146], [0.735, 0.72, 0.098, 0.107]]
	var hw := [0.079, 0.066, 0.056, 0.048, 0.041, 0.035, 0.031]
	for k in 7:
		var q: Vector2 = TRUNK[k]
		if k > 0:
			g.append([q.x, q.y, hw[k], hw[k] * 0.95])
	g.append([0.06, 0.822, 0.03, 0.028])
	g.append([0.04, 0.845, 0.023, 0.02])
	return Chars.Loft.new(g)

## Speckles without pigment, as on every old Asian elephant: on the ears, the brow and down the trunk.
static func _freckle(p: Vector3) -> float:
	var q := p * 46.0
	var i := q.floor()
	var h := fposmod(sin(i.x * 12.9898 + i.y * 78.233 + i.z * 37.719) * 43758.5453, 1.0)
	return h

static func _tint(b: MB, from: int, col: Callable) -> void:
	for i in range(from, b.solid.v.size()):
		if b.solid.uv2[i].x == MB.HIDE:
			var k: Color = col.call(b.solid.v[i], b.solid.c[i], b.solid.n[i])
			b.solid.c[i] = Color(k.r, k.g, k.b, b.solid.c[i].a)

static func _mesh_hide() -> ArrayMesh:
	if _mesh != null:
		return _mesh
	var grey := MB.C(GREY)
	var dark := MB.C(DARK)
	var pink := MB.C(PINK)
	var dust := MB.C(DUST)
	var w := Weave.new()
	# the body: a barrel slung from an arched back
	var b := MB.new()
	_body_loft().skin(b, 28, 26, grey, MB.HIDE, dust)
	_tint(b, 0, func(p: Vector3, c: Color, nn: Vector3) -> Color:
		var k := c.lerp(Color(c.r * 0.8, c.g * 0.79, c.b * 0.79), smoothstep(0.35, 1.0, nn.y) * 0.8)
		var x := absf(p.x)
		return k.lerp(Color(k.r * 0.84, k.g * 0.83, k.b * 0.83), exp(-pow((p.z - 0.13) / 0.045, 2.0)) * smoothstep(0.1, 0.2, x) * 0.5))   # the hollow behind the shoulder
	w.add(b, func(p: Vector3, _i: int) -> Array:
		var h := smoothstep(0.36, 0.48, p.z) * 0.75
		return [BODY, 1.0 - h, HEAD, h])
	# head and trunk in one piece
	b = MB.new()
	var hl := _head_loft()
	var rings := 40
	hl.skin(b, 26, rings, grey, MB.HIDE)
	var skinned := b.solid.v.size()
	for s: float in [-1.0, 1.0]:
		Chars._ball(b, 0.098, s * 0.062, 0.955, 0.52, grey, MB.HIDE, Vector3(0.94, 0.98, 1.12), 16, 10)       # the two domes
		Chars._ball(b, 0.07, s * 0.092, 0.765, 0.60, grey, MB.HIDE, Vector3(0.8, 1.0, 1.05), 14, 9)          # cheek
		Chars._ball(b, 0.05, s * 0.074, 0.69, 0.685, grey, MB.HIDE, Vector3(0.82, 1.25, 0.9), 12, 8)         # the root of the tusk
		Chars._ball(b, 0.03, s * 0.118, 0.845, 0.655, grey, MB.HIDE, Vector3(0.75, 0.8, 1.15), 12, 8)         # brow over the eye
		Chars._ball(b, 0.02, s * 0.1255, 0.8, 0.6575, dark, MB.HIDE, Vector3(0.7, 0.5, 1.1), 10, 6)
	# the lower lip
	Chars._ball(b, 0.056, 0, 0.665, 0.60, grey, MB.HIDE, Vector3(0.85, 0.85, 1.25), 12, 8)
	Chars._ball(b, 0.027, 0, 0.628, 0.655, grey.lerp(pink, 0.3), MB.HIDE, Vector3(0.85, 0.7, 1.5), 10, 7)
	_tint(b, 0, func(p: Vector3, c: Color, nn: Vector3) -> Color:
		var k := c.lerp(Color(c.r * 0.84, c.g * 0.83, c.b * 0.83), smoothstep(0.4, 1.0, nn.y) * 0.7)
		if nn.y < 0.4 and p.y > 0.8 and p.z < 0.6:
			k = k.lerp(dark, 0.12)
		var low := smoothstep(0.82, 0.3, p.y) * 0.5 + 0.28 * smoothstep(0.62, 0.72, p.z)
		var fr := _freckle(p)
		return k.lerp(pink, clampf(low, 0.0, 0.75) * (0.55 if fr > 0.62 else 0.16)))
	var side := (skinned / _rows(b, skinned))
	w.add(b, func(p: Vector3, i: int) -> Array:
		if i >= skinned:
			return [HEAD, 1.0, HEAD, 0.0]
		var row := i / side
		var c := hl.at(float(row) / (skinned / side - 1), 0.0)
		if c.y > 0.735 or c.z < 0.7:
			var nb := 1.0 - smoothstep(0.36, 0.46, p.z)
			return [HEAD, 1.0 - nb, BODY, nb]
		return _trunk_bones(c.y))
	# Paired parts of the same skin. The highlights disappear under the lid with the pupils.
	b = MB.new()
	for s: float in [-1.0, 1.0]:
		Chars._ball(b, 0.017, s * 0.13, 0.812, 0.659, MB.C("854b24"), MB.GLAZE, Vector3(0.74, 0.88, 1.1), 10, 7)
		Chars._ball(b, 0.011, s * 0.139, 0.812, 0.663, MB.C("271811"), MB.GLAZE, Vector3(0.53, 1, 1.1), 8, 5)
		Chars._ball(b, 0.0042, s * 0.144, 0.817, 0.667, Color(1.0, 0.98, 0.92), MB.COL, Vector3(0.6, 1, 1), 6, 4)
	w.add(b, func(_p: Vector3, _i: int) -> Array: return [EYES, 1.0, EYES, 0.0])
	b = MB.new()
	for s: float in [-1.0, 1.0]:
		Chars._ball(b, 0.022, s * 0.126, 0.826, 0.657, grey, MB.HIDE, Vector3(0.76, 0.48, 1.14), 10, 6)
		b.tube(PackedVector3Array([Vector3(s * 0.129, 0.812, 0.637), Vector3(s * 0.143, 0.821, 0.658), Vector3(s * 0.127, 0.814, 0.68)]), 0.0025, MB.C("49342e"), MB.COL, 4)
	w.add(b, func(_p: Vector3, _i: int) -> Array: return [LIDS, 1.0, LIDS, 0.0])
	# the ears
	for s: float in [-1.0, 1.0]:
		b = MB.new()
		_ear(b, s, grey, pink)
		var e := EAR_R if s < 0.0 else EAR_L
		w.add(b, func(p: Vector3, _i: int) -> Array:
			var k := smoothstep(-0.04, -0.19, p.z - EAR.z)
			return [e, 1.0 - k, e + 2, k])
		# the tusk
		b = MB.new()
		Chars._limb(b, [Vector3(s * 0.076, 0.695, 0.70), Vector3(s * 0.084, 0.63, 0.735), Vector3(s * 0.094, 0.565, 0.785), Vector3(s * 0.1, 0.525, 0.845), Vector3(s * 0.099, 0.51, 0.905), Vector3(s * 0.094, 0.517, 0.952), Vector3(s * 0.091, 0.522, 0.963)],
			[0.022, 0.0215, 0.0205, 0.0185, 0.0145, 0.007, 0.001], [MB.C("cbb48a"), MB.C("dcc89e"), MB.C("e8d8b0"), MB.C("eddfb8"), MB.C("f0e3bc"), MB.C("f0e3bc"), MB.C("f0e3bc")], MB.GLAZE, 12)
		w.add(b, func(_p: Vector3, _i: int) -> Array: return [HEAD, 1.0, HEAD, 0.0])
	# the legs
	for k in 4:
		b = MB.new()
		var at := rest(LEG0 + k * 3)
		var hind := k >= 2
		b.base = Transform3D(Basis.IDENTITY, Vector3(at.x, 0, at.z))
		var l: Chars.Loft
		if hind:
			l = Chars.Loft.new([[0.0, 0.0, 0.076, 0.084], [0.018, 0.002, 0.084, 0.093], [0.055, 0.0, 0.08, 0.088], [0.13, -0.012, 0.066, 0.071], [0.22, -0.005, 0.069, 0.078], [0.32, 0.012, 0.081, 0.099], [0.44, 0.008, 0.096, 0.132], [0.57, -0.002, 0.104, 0.158], [0.69, -0.012, 0.094, 0.15], [0.78, -0.015, 0.055, 0.09], [0.81, -0.015, 0.004, 0.004]])
		else:
			l = Chars.Loft.new([[0.0, 0.0, 0.08, 0.086], [0.018, 0.002, 0.09, 0.097], [0.055, 0.0, 0.085, 0.092], [0.13, -0.006, 0.072, 0.075], [0.24, 0.0, 0.071, 0.077], [0.33, 0.004, 0.076, 0.083], [0.45, -0.004, 0.088, 0.108], [0.57, -0.01, 0.096, 0.132], [0.69, -0.012, 0.088, 0.132], [0.79, -0.01, 0.05, 0.08], [0.82, -0.01, 0.004, 0.004]])
		l.skin(b, 18, 20, grey, MB.HIDE)
		b.base = Transform3D.IDENTITY
		_tint(b, 0, func(p: Vector3, c: Color, _n: Vector3) -> Color:
			return c.lerp(dust, 0.6 * smoothstep(0.3, 0.02, p.y)))
		var nails := 4 if hind else 5
		for i in nails:
			var an := (float(i) - (nails - 1) * 0.5) * 0.43
			Chars._ball(b, 0.018, at.x + sin(an) * 0.082, 0.021, at.z + cos(an) * (0.088 if hind else 0.092), MB.C("cdbfa8"), MB.GLAZE, Vector3(0.95, 1.05, 0.6), 8, 6)
		var o := LEG0 + k * 3
		w.add(b, func(p: Vector3, _i: int) -> Array:
			if p.y > 0.47:
				var q := smoothstep(0.49, 0.68, p.y)
				return [o, 1.0 - q, BODY, q]
			if p.y > 0.2:
				var q := smoothstep(KNEE - 0.075, KNEE + 0.075, p.y)
				return [o + 1, 1.0 - q, o, q]
			var q := smoothstep(ANKLE - 0.03, ANKLE + 0.045, p.y)
			return [o + 2, 1.0 - q, o + 1, q])
	# the tail with its brush
	b = MB.new()
	Chars._limb(b, [TAIL + Vector3(0, 0.03, 0.05), TAIL, TAIL + Vector3(0, -0.1, -0.03), TAIL + Vector3(0, -0.2, -0.045), TAIL + Vector3(0, -0.32, -0.05), TAIL + Vector3(0, -0.4, -0.05)],
		[0.034, 0.028, 0.019, 0.015, 0.011, 0.009], grey, MB.HIDE, 10)
	for i in 7:
		var an := TAU * i / 7.0
		var o2 := Vector3(cos(an), 0, sin(an))
		Chars._limb(b, [TAIL + Vector3(0, -0.375, -0.05) + o2 * 0.004, TAIL + Vector3(0, -0.43, -0.05) + o2 * 0.013, TAIL + Vector3(0, -0.49 - 0.012 * (i % 3), -0.05) + o2 * 0.009], [0.004, 0.0055, 0.001], MB.C("2b2624"), MB.HAIR, 5)
	w.add(b, func(p: Vector3, _i: int) -> Array:
		var k := smoothstep(-0.16, -0.25, p.y - TAIL.y)
		return [TAIL0, 1.0 - k, TAIL1, k])
	_mesh = w.build()
	return _mesh

## How many rings a loft laid: the points of one ring share their place along it.
static func _rows(b: MB, upto: int) -> int:
	var first := b.solid.uv[0].y
	var n := 0
	while n < upto and is_equal_approx(b.solid.uv[n].y, first):
		n += 1
	return upto / n

static func _trunk_bones(y: float) -> Array:
	for k in range(6, -1, -1):
		var at := (TRUNK[k] as Vector2).x
		if y <= at + 0.035:
			var q := smoothstep(at + 0.035, at - 0.035, y)
			return [TRUNK0 + k, q, (TRUNK0 + k - 1) if k > 0 else HEAD, 1.0 - q]
	return [HEAD, 1.0, HEAD, 0.0]

## An ear: a leaf of skin, its upper edge turned over, coming to a point below; hung at the side of the head, laid back.
static func _ear(b: MB, s: float, grey: Color, pink: Color) -> void:
	var rows := 14
	var cols := 9
	var out := Vector3(s * 0.62, 0.0, -0.785)              # the way it lies: back, and a little out
	var nrm := Vector3(s * 0.785, 0.0, 0.62)
	var pt := func(i: int, j: int) -> Vector3:
		var v := float(i) / rows                           # 0 top .. 1 the point
		var w := float(j) / cols
		var top := 0.085 - 0.02 * sin(PI * w)
		var wide := 0.265 * pow(sin(PI * clampf(0.2 + 0.72 * v, 0.0, 1.0)), 0.75) * (1.0 - 0.22 * smoothstep(0.55, 1.0, v))
		var y := lerpf(top, -0.265 - 0.03 * sin(PI * w), v) - 0.035 * w * (1.0 - v)
		var hinge := lerpf(0.0, 0.045, smoothstep(0.25, 1.0, v))   # the root runs forward to the cheek
		var bend := 0.028 * sin(w * PI * 0.9) + 0.010 * sin(w * 7.0 + v * 6.0) * w - 0.045 * smoothstep(0.35, 0.0, v) * w * w
		var x := out * (wide * w) + nrm * (bend + 0.012) + Vector3(0, y, hinge)
		return Vector3(s * EAR.x, EAR.y, EAR.z) + x
	for face_: int in [0, 1]:
		var i0 := b.solid.v.size()
		for i in rows + 1:
			for j in cols + 1:
				var p: Vector3 = pt.call(i, j)
				var du: Vector3 = pt.call(i, mini(j + 1, cols)) - pt.call(i, maxi(j - 1, 0))
				var dv: Vector3 = pt.call(mini(i + 1, rows), j) - pt.call(maxi(i - 1, 0), j)
				var nn := du.cross(dv).normalized() * -s
				if face_ == 1:
					nn = -nn
				var edge := maxf(smoothstep(0.55, 1.0, float(j) / cols), smoothstep(0.7, 1.0, float(i) / rows) * 0.9)
				var fr := _freckle(p * 1.3)
				var col := grey.lerp(pink, (0.85 if fr > 0.45 else 0.4) * edge + (0.12 if face_ == 0 else 0.3))
				var thin := 0.007 * (1.0 - 0.75 * smoothstep(0.7, 1.0, float(j) / cols))
				Chars.Loft._vert(b, p + nn * thin, nn, col, Vector2(float(i) / rows * 0.5, float(j) / cols * 0.36), MB.HIDE, 0.18)
		for i in rows:
			for j in cols:
				var q := i0 + i * (cols + 1) + j
				var flip := (s > 0.0) == (face_ == 0)
				if flip:
					b._face(b.solid, q, q + cols + 2, q + 1)
					b._face(b.solid, q, q + cols + 1, q + cols + 2)
				else:
					b._face(b.solid, q, q + 1, q + cols + 2)
					b._face(b.solid, q, q + cols + 2, q + cols + 1)

# ---------- its trappings ----------

const CLOTH_RED := "9c2430"
const CLOTH_GOLD := "e2ae3a"

static func _mesh_dress() -> ArrayMesh:
	if _cloth != null:
		return _cloth
	var w := Weave.new()
	var b := MB.new()
	b.grain = 1.6
	var bl := _body_loft()
	var red := MB.C(CLOTH_RED)
	var gold := MB.C(CLOTH_GOLD)
	var yellow := CourtFigs.YELLOW
	# the great cloth over the back: it follows the body down to where that is widest, and hangs from there
	var us := 22
	var hang := 0.2
	var lay := func(z: float, m: float, off: float) -> Vector3:   # m: how far down the side, along the cloth, 0 on the spine
		var u := _at_z(bl, z)
		var s := signf(m) if m != 0.0 else 1.0
		var q := absf(m)
		var arc := 0.40                                          # the length of cloth that lies on the body
		if q <= arc:
			var a := PI * 0.5 - s * (q / arc) * PI * 0.5
			return bl.at(u, a) + bl.normal(u, a) * off
		var p := bl.at(u, 0.0 if s > 0.0 else PI)
		var d := q - arc
		return p + Vector3(s * (off + 0.018 * sin(z * 26.0) * smoothstep(0.0, 0.2, d) + 0.02 * d), -d, 0.0)
	var most := 0.40 + hang
	var z0 := -0.335
	var z1 := 0.165
	var zs: Array[float] = []
	for i in us + 1:
		zs.append(lerpf(z0, z1, float(i) / us))
	# Stepped lozenges woven into the side panels. Use the actual folds as the ground for the pattern.
	var cuts: Array[float] = [-most, -most + 0.016, -most + 0.06, -most + 0.075, -most + 0.088]
	for j in 12:
		cuts.append(-0.50 + j * 0.024)
	cuts.append_array([-0.2, -0.1, 0.0] as Array[float])
	for i in range(cuts.size() - 2, -1, -1):
		cuts.append(-cuts[i])
	var thread := gold.lightened(0.28)
	for i in us:
		for j in cuts.size() - 1:
			var m := absf(cuts[j] + cuts[j + 1]) * 0.5
			var ed := minf(most - m, minf((zs[i] + zs[i + 1]) * 0.5 - z0, z1 - (zs[i] + zs[i + 1]) * 0.5))
			var band := ed < 0.078
			var col := gold if band else red
			if band:
				col = red.darkened(0.18) if ed < 0.018 else (thread if ed > 0.055 else gold)
			else:
				var x := absf(i + 0.5 - us * 0.5)
				var y := absf((m - 0.368) / 0.024)
				var d := x + y
				if d < 1.65 or (d >= 3.4 and d < 4.6) or (x >= 5.0 and y < 1.6 and x + y < 7.0):
					col = thread if d < 1.65 else gold
				elif d < 3.4:
					col = RoyalThings.VELVET
				elif d < 5.6 or ed < 0.096:
					col = red.darkened(0.24)
			_sheet(b, lay, zs[i], zs[i + 1], cuts[j], cuts[j + 1], 0.016, col, MB.SONGKET if band else MB.SILK)
	# a fringe along its lower edge
	for s: float in [-1.0, 1.0]:
		var n := 20
		for i in n:
			var z := lerpf(z0 + 0.012, z1 - 0.012, float(i) / (n - 1))
			var p: Vector3 = lay.call(z, s * most, 0.012)
			var drop := 0.043 if i % 3 == 1 else 0.028
			Chars._limb(b, [p + Vector3(0, 0.006, 0), p + Vector3(s * 0.004, -drop, 0)], [0.004, 0.009], yellow if i % 3 == 1 else gold, MB.HAIR, 5)
	# the two girths and the breast band that keep the seat in its place
	for z: float in [-0.21, 0.085]:
		var u := _at_z(bl, z)
		var pts := PackedVector3Array()
		for i in 25:
			var a := PI + PI * i / 24.0
			pts.append(bl.at(u, a) + bl.normal(u, a) * 0.008)
		b.tube(pts, 0.0095, MB.C("b99a5e"), MB.ROPE, 6)
	var chest := PackedVector3Array()
	for i in 17:
		var a := PI + PI * i / 16.0
		var mid := sin(PI * i / 16.0)
		var u := _at_z(bl, lerpf(0.15, 0.40, pow(mid, 0.7)))
		chest.append(bl.at(u, a) + bl.normal(u, a) * lerpf(0.044, 0.012, smoothstep(0.75, 0.98, mid)))   # (out over the shoulders)
	b.tube(chest, 0.012, red, MB.SILK, 6)
	for i in [4, 6, 8, 10, 12]:   # gilt bells on it
		var p := chest[i]
		Chars._ball(b, 0.0165, p.x, p.y - 0.018, p.z + 0.006, gold, MB.GOLD, Vector3(1, 1.1, 1), 9, 6)
	w.add(b, func(_p: Vector3, _i: int) -> Array: return [BODY, 1.0, BODY, 0.0])
	# the brow cloth: a pointed piece between the eyes, a gilt boss, a fringe
	b = MB.new()
	b.grain = 1.6
	var hl := _head_loft()
	var brow := func(z: float, m: float, off: float) -> Vector3:   # (z runs along the loft here)
		var wide := 0.98 * (1.0 - smoothstep(0.30, 0.475, z) * 0.94) * smoothstep(0.10, 0.15, z + 0.02)
		var a := -PI * 0.5 - m * wide
		var up := hl.at(z, -PI * 0.5)
		var top := hl.at(z, PI * 0.5)
		if top.y + top.z > up.y + up.z:
			a = PI * 0.5 - m * wide
		var p := hl.at(z, a) + hl.normal(z, a) * off
		for s: float in [-1.0, 1.0]:   # over the two domes
			var c := Vector3(s * 0.062, 0.955, 0.52)
			var r := Vector3(0.094, 0.098, 0.112) * 1.0 + Vector3.ONE * off
			var d := (p - c) / r
			var ln := d.length()
			if ln < 1.0 and ln > 0.01:
				p = c + d / ln * r
		return p
	var n2 := 18
	for i in n2:
		for j in 12:
			var u0 := lerpf(0.13, 0.475, float(i) / n2)
			var u1 := lerpf(0.13, 0.475, float(i + 1) / n2)
			var m0 := lerpf(-1.0, 1.0, j / 12.0)
			var m1 := lerpf(-1.0, 1.0, (j + 1) / 12.0)
			var band := j == 0 or j == 11 or i == 0
			_sheet(b, brow, u0, u1, m0, m1, 0.009, gold if band else red, MB.SONGKET if band else MB.SILK)
	var bp: Vector3 = brow.call(0.33, 0.0, 0.014)
	Chars._ball(b, 0.024, bp.x, bp.y, bp.z, gold, MB.GOLD, Vector3(1, 1, 0.7), 12, 8)
	for k in 8:
		var a := TAU * k / 8
		var bead: Vector3 = brow.call(0.33 + 0.019 * cos(a), 0.24 * sin(a), 0.015)
		Chars._ball(b, 0.007, bead.x, bead.y, bead.z, thread, MB.GOLD, Vector3.ONE, 6, 4)
	var gem: Vector3 = brow.call(0.33, 0.0, 0.032)
	Chars._ball(b, 0.013, gem.x, gem.y, gem.z, RoyalThings.VELVET, MB.GLAZE, Vector3.ONE, 8, 5)
	var tp: Vector3 = brow.call(0.475, 0.0, 0.012)
	Chars._limb(b, [tp + Vector3(0, 0.01, 0), tp + Vector3(0, -0.012, 0.008), tp + Vector3(0, -0.06, 0.016)], [0.006, 0.012, 0.015], yellow, MB.HAIR, 8)
	w.add(b, func(_p: Vector3, _i: int) -> Array: return [HEAD, 1.0, HEAD, 0.0])
	_cloth = w.build()
	return _cloth

static var _zu := {}
## Where along the body loft its middle line comes to z.
static func _at_z(l: Chars.Loft, z: float) -> float:
	var key := roundi(z * 10000.0)
	if _zu.has(key):
		return _zu[key]
	var lo := 0.0
	var hi := 1.0
	for k in 14:
		var m := (lo + hi) * 0.5
		if l._eval(m).y < z:
			lo = m
		else:
			hi = m
	_zu[key] = (lo + hi) * 0.5
	return _zu[key]

## One small piece of a cloth laid by `lay`, seen from outside and from inside.
static func _sheet(b: MB, lay: Callable, u0: float, u1: float, m0: float, m1: float, off: float, col: Color, mat: float) -> void:
	var i0 := b.solid.v.size()
	for e: Array in [[u0, m0], [u1, m0], [u1, m1], [u0, m1]]:
		var p: Vector3 = lay.call(e[0], e[1], off)
		var du: Vector3 = lay.call(e[0] + 0.004, e[1], off) - lay.call(e[0] - 0.004, e[1], off)
		var dm: Vector3 = lay.call(e[0], e[1] + 0.004, off) - lay.call(e[0], e[1] - 0.004, off)
		var nn := dm.cross(du).normalized()
		if nn.dot(p - Vector3(0, 0.6, p.z)) < 0.0:
			nn = -nn
		Chars.Loft._vert(b, p, nn, col, Vector2(e[1], e[0]) * 1.6, mat, 0.2)
	var v := b.solid.v
	var up := (v[i0 + 1] - v[i0]).cross(v[i0 + 2] - v[i0]).dot(b.solid.n[i0]) < 0.0   # (which way round it faces out)
	for q: Array in [[0, 1, 2], [0, 2, 3]]:
		if up:
			b._face(b.solid, i0 + q[0], i0 + q[1], i0 + q[2])
		else:
			b._face(b.solid, i0 + q[0], i0 + q[2], i0 + q[1])

## The seat on its back: a low bench with turned rails, a mat and a cushion, and the white umbrella of the ruler over it.
## y = 0 is the top of the back.
static func _mesh_howdah() -> ArrayMesh:
	if _seat != null:
		return _seat
	var b := MB.new()
	b.grain = 1.6
	RoyalThings.howdah(b)
	_seat = b.build()
	return _seat
