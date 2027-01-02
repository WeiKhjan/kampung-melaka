class_name PenBeast
extends Node3D
## The ONE animal of a Livestock Pen: a water buffalo that lives in the yard (every level has it, and only it). It hangs
## on the building's node, in the building's own frame, so it goes along when the pen is moved, turned or raised. Nothing
## of it is saved, and it throws no dice of the kampung (its own die is seeded by where the pen stands).
##   By itself it walks slowly about the yard, stands and looks out, pulls grass from the rack, drinks at the trough, grazes
## at the foot of the fence, lies down on its straw and chews, wallows in the mud and rolls, and sleeps lying down at night.
## It flicks its ears and tail, swings its head at the flies and looks up when somebody comes close. It keeps inside the
## fence, off the shelter, the rack, the trough and the washing corner (ModelsPen.BLOCKS), and waits for people in its way.
##   With the pen's workers: some beats of their routine (Life: pen_feed, pen_pat, pen_wash, pen_rest, pen_lead) are done
## WITH the animal when it is free for them. It comes to the worker, and the worker's hands are led to where its muzzle,
## neck or back really are (Chars.set_cue). When it is busy, asleep or away, the worker does a yard chore instead (SOLO).
## A worker never leaves the place and the time of the routine for this: where the pair walks together (pen_lead) only
## what is SEEN of the worker goes along, so the day's work, and a seeded run, stay exactly what they were.
##
## For whoever needs the animal elsewhere (a sledge to pull):
##   PenBeast.of(bld)                 the animal of a pen, or null
##   k.call_to_yoke()                 it stops what it is doing and walks to the yoke place; k.at_yoke() says when it stands there
##   k.yoke_place(), k.yoke_heading() that place and the way it then faces, on the map (just inside the gate, head to the gate)
##   k.set_away(true)                 "the buffalo is away": it is not in the yard, the workers do their chores without it
##   k.set_away(false)                "it is back": it stands at the yoke place again and goes back to its own life
##   k.is_away()
##   PenBeast.Rig                     the body by itself (parts, gait with planted feet, lying down, head, ears, tail), to
##                                    show the same animal on the road: rig.step(distance, turned) and rig.pose(dt) each frame

const SIZE := 1.15               # a big one: bigger than the buffalo of the fields (the lengths below are for this size)
const SLOW := 0.15               # tiles a second, about the yard
const BRISK := 0.3               # ... when a worker is waiting for it
const TURN := 1.25               # radians a second
const TURN_BRISK := 1.6
const LEAD_R := 0.3              # the ring it is led round, about the one who leads it
const LEAD_SPEED := 0.22
const WALK_R := 0.14             # ... and the least it walks with
const BACK := 0.18               # the step back it takes from a rack before it turns
const BODY := 0.185              # how much room its body takes round the middle
static var DBG := false
static var WHY := {}                 # (tracing: what it was at when a worker would have had it and it was not free)
static var POSE_ALWAYS := false      # checks: the body is posed although nothing is drawn
const FLANK := 0.245             # from its middle line to a worker who stands at its side
const FRONT := 0.63              # from its middle to a worker who stands before its head
const REAR := 0.25               # from its middle back to its rump
const FORE := 0.345              # ... and forward to its brow
const CLEAR := 0.24              # nobody is shown nearer its middle line than this
const POOR := -0.2               # a place for a beat that scores less is not worth its walk (_begin)
const REACH := 0.52              # from its middle to its muzzle, head level

## Beats that are done with the animal, and what the worker does instead while it is not free for them.
const SOLO := {"pen_feed": "sweep", "pen_pat": "idle", "pen_wash": "sweep", "pen_rest": "squat", "pen_lead": "sweep"}
## Where the worker stands for each of them: facing the animal's head (true) or at its flank.
const HEAD_ON := {"pen_feed": true, "pen_rest": true, "pen_pat": false, "pen_wash": false, "pen_lead": false}

## The body: the parts of Chars' buffalo, with ears of their own, and how they are posed. Knows nothing of the yard.
class Rig extends RefCounted:
	const HIP := 0.17
	const FRONT := Vector2(0.082, 0.17)
	const BACK := Vector2(0.082, -0.175)
	const HEAD := Vector3(0, 0.325, 0.235)
	const TAIL := Vector3(0, 0.33, -0.265)
	const BIG := 1.08
	const STRIDE := 0.3              # tiles the body goes forward in one round of the four legs
	const TURN_PH := 0.7             # rounds of the legs to a radian turned on the spot
	const FAR_FOOT := 0.17           # a standing foot left further than this from under its hip is set down anew
	const DUTY := 0.7                # part of the round a foot stands on the ground
	const ORDER := [0.75, 0.25, 0.5, 0.0]   # front right, front left, hind right, hind left: left hind, left fore, right hind, right fore
	const DROP := 0.122              # how far the belly comes down when it lies
	const MUZZLE := Vector3(0, -0.05, 0.2)   # in the head's own frame
	const BROW := Vector3(0, 0.07, 0.1)
	var stride := STRIDE             # ...as it goes now (see trot)
	var duty := DUTY
	var _order := PackedFloat32Array(ORDER)
	var root: Node3D
	var body: Node3D
	var legs: Array[Node3D] = []
	var head: Node3D
	var tail: Node3D
	var ears: Array[Node3D] = []
	var t := 0.0
	var ph := 0.0                    # rounds of the legs, counted from the ground it has covered and the turns it has made
	var mv := 0.0                    # 0 standing .. 1 going or turning
	var vel := 0.0                   # tiles a second along the way it faces (backwards: less than nothing)
	var spin := 0.0                  # radians a second
	# Each foot stands where it was set down, on the ground of whatever the root hangs on, while the body goes over it or
	# turns above it; then it is lifted and set down where the body will want it. So no foot slides.
	var plant: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
	var _from: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
	var _v0 := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])    # where in its swing a foot was taken up again
	var _air := PackedByteArray([0, 0, 0, 0])
	var _hop := PackedFloat32Array([-1.0, -1.0, -1.0, -1.0])   # a step out of turn, to get a foot back under its hip
	var _fresh := true
	var _last: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
	var slid := 0.0                  # the most a standing foot has moved in one frame (checks)
	var floor_at := Callable()       # (optional) how much higher than under its middle the ground lies at a place: func(Vector2) -> float
	var size := 1.0                  # how big it is drawn (the root's scale): its feet stand so much further apart, its stride is so much longer
	var down_to := 0.0               # lying
	var down := 0.0
	var roll_to := 0.0               # over on its side (the wallow)
	var roll := 0.0
	var sink_to := 0.0               # into the mud
	var sink := 0.0
	var nod_to := 0.0                # head: down, to its left, stretched out
	var yaw_to := 0.0
	var reach_to := 0.0
	var nod := 0.0
	var yaw := 0.0
	var reach := 0.0
	var lean_to := 0.0               # its weight to one side, standing
	var lean := 0.0
	var mouth := ""                  # chew graze tug sip
	var alert := 0.0                 # ears forward
	var sleep_to := 0.0
	var sleep := 0.0
	var quick := 5.0                 # how fast the head follows
	var _tw := Vector2.ZERO          # the ears' twitches, dying away
	var _swing := -9.0               # when it last swung its head (and to which side)
	var _swing_side := 1.0
	var _swish := -9.0
	var _swish_side := 1.0

	func _init(big := 1.0) -> void:
		size = big
		root = Chars.make_animal("kerbau", true)
		root.scale = Vector3.ONE * size
		body = root.get_child(0)
		for k in 4:
			legs.append(root.get_child(k + 1))
		head = root.get_child(5)
		tail = root.get_child(6)
		for s: float in [-1.0, 1.0]:
			var e := MeshInstance3D.new()
			e.mesh = Chars.kerbau_ear(s)
			e.position = Vector3(s * Chars.KERBAU_EAR.x, Chars.KERBAU_EAR.y, Chars.KERBAU_EAR.z)
			head.add_child(e)
			ears.append(e)

	## How fast it is going to go (tiles a second): from a walk into a trot its legs go by pairs across, its stride gets
	## longer and its feet are less and less on the ground.
	func trot(v: float) -> void:
		var q := smoothstep(1.0, 2.0, v)
		stride = STRIDE + 0.19 * maxf(0.0, v - 0.8)
		duty = minf(DUTY, 0.24 / (stride * size)) if q > 0.0 else DUTY
		for k in 4:
			_order[k] = lerpf(ORDER[k], [0.5, 0.0, 0.0, 0.5][k] if k != 3 else 0.5, q)

	## It has gone so far along the way it faces (backwards: less than nothing) and turned so much.
	func step(ds: float, turned: float, dt: float) -> void:
		var per := 1.0 / maxf(dt, 0.0001)
		var k := 1.0 - exp(-dt * 8.0)
		vel = lerpf(vel, ds * per, k)
		spin = lerpf(spin, turned * per, k)
		ph = fposmod(ph + maxf(absf(ds) / (stride * size), absf(turned) * TURN_PH), 1.0)
		mv = lerpf(mv, clampf(maxf(absf(ds) * per / 0.1, absf(turned) * per / 0.6), 0.0, 1.0), 1.0 - exp(-dt * 6.0))

	## It has been set down somewhere else: its feet are under it.
	func stand_fresh() -> void:
		_fresh = true

	func flick(side: int) -> void:
		_tw[side] = 1.0

	## A fly: the head swings round to that flank, the tail slaps at it, the ear goes.
	func swat(side: float) -> void:
		_swing = t
		_swing_side = side
		_swish = t + 0.1
		_swish_side = side
		flick(0 if side < 0.0 else 1)

	func swish(side: float) -> void:
		_swish = t
		_swish_side = side

	## Where a point of the head (in the head's own frame) is, in the frame of the root.
	func head_point(p: Vector3) -> Vector3:
		return head.transform * p

	## Where a point of the body is that at rest is at p.
	func body_point(p: Vector3) -> Vector3:
		return body.transform * p

	## Lying down and getting up take their time, seen or not.
	func settle(dt: float) -> void:
		down = move_toward(down, down_to, dt / (2.6 if down_to > down else 2.1))

	func pose(dt: float, low := false) -> void:
		t += dt
		var soft := 1.0 - exp(-dt * 2.2)
		roll = lerpf(roll, roll_to, soft)
		sink = lerpf(sink, sink_to, soft)
		lean = lerpf(lean, lean_to, soft)
		sleep = lerpf(sleep, sleep_to, 1.0 - exp(-dt * 0.8))
		var hk := 1.0 - exp(-dt * quick)
		nod = lerpf(nod, nod_to, hk)
		yaw = lerpf(yaw, yaw_to, hk)
		reach = lerpf(reach, reach_to, hk)
		var a := ph * TAU
		var go := mv
		# it kneels in front first and lets its hindquarters down after; getting up, the other way round
		var df := smoothstep(0.0, 0.62, down)
		var dr := smoothstep(0.32, 1.0, down)
		var breath := sin(t * (1.9 - 0.7 * sleep))
		var pitch := atan2((df - dr) * DROP, 0.345) + 0.014 * go * sin(a * 2.0 + 1.0)
		var bank := 0.03 * go * sin(a + 0.6) + lean + roll * down
		var y := HIP - 0.007 * go * (1.0 - cos(a * 2.0)) + 0.014 * smoothstep(1.2, 3.0, absf(vel)) * (1.0 + cos(a * 2.0)) - (df + dr) * 0.5 * DROP - sink * down
		var tb := Basis.from_euler(Vector3(pitch, 0, bank))
		var piv := Vector3(0, HIP, 0)
		var org := Vector3(0.006 * go * sin(a), y, 0)
		body.transform = Transform3D(tb * Basis.from_scale(Vector3(1.0 + breath * (0.012 + 0.01 * sleep), 1.0 + breath * 0.008, 1.0)), org - tb * piv)
		# where it is, on the ground of what it hangs on
		var par := root.get_parent() as Node3D
		var pos := Vector2(par.position.x, par.position.z) if par != null else Vector2.ZERO
		var fc := par.rotation.y if par != null else 0.0
		var fwd := Vector2(sin(fc), cos(fc))
		var right := Vector2(fwd.y, -fwd.x)
		var rate := maxf(absf(vel) / (stride * size), absf(spin) * TURN_PH)   # rounds of the legs a second
		var half := 0.5 * duty / rate if rate > 0.02 else 0.0          # half the time a foot will stand
		var lead := fwd * clampf(vel * half, -0.13 * size, 0.13 * size)
		var swing := clampf(spin * half, -0.6, 0.6)
		slid = 0.0
		for k in 4:
			var hind := k >= 2
			var at := BACK if hind else FRONT
			var x := at.x * (-1.0 if k % 2 == 0 else 1.0)
			var hip := org + tb * (Vector3(x, HIP, at.y) - piv)
			var under := pos + (right * x + fwd * at.y) * size              # under its hip, standing square
			var u := fposmod(ph - _order[k], 1.0)
			var f := df if not hind else dr
			if _fresh or f > 0.5:
				plant[k] = under
				_air[k] = 0
				_hop[k] = -1.0
			var p := plant[k]
			var lift := 0.0
			var stood := false
			# where it will be set down: under the hip as the body will be half a stance on
			var to := pos + (under - pos).rotated(-swing) + lead
			if _hop[k] >= 0.0:   # (a step out of turn)
				_hop[k] += dt / 0.3
				var v := minf(_hop[k], 1.0)
				p = _from[k].lerp(under, smoothstep(0.0, 1.0, v))
				lift = sin(PI * v) * 0.024
				if v >= 1.0:
					_hop[k] = -1.0
					plant[k] = p
			elif u > duty and mv > 0.04:   # lifted, carried forward, set down
				var v := (u - duty) / (1.0 - duty)
				if _air[k] == 0:
					_air[k] = 1
					_from[k] = plant[k]
					_v0[k] = minf(v, 0.9)
				var w := clampf((v - _v0[k]) / (1.0 - _v0[k]), 0.0, 1.0)
				p = _from[k].lerp(to, smoothstep(0.0, 1.0, w))
				lift = sin(PI * w) * (0.034 + 0.03 * smoothstep(1.2, 3.0, absf(vel)) if absf(vel) > 0.03 else 0.02) * smoothstep(0.04, 0.3, mv)
				plant[k] = p
			else:   # standing: where it was set down
				_air[k] = 0
				stood = true
				if p.distance_to(under) > FAR_FOOT * size and f <= 0.0:
					_hop[k] = 0.0
					_from[k] = p
			if stood and f <= 0.0 and not _fresh:
				slid = maxf(slid, p.distance_to(_last[k]))
			_last[k] = p
			var rel := (p - pos) / size
			var foot := Vector3(rel.dot(right), lift + (float(floor_at.call(p)) / size if floor_at.is_valid() else 0.0), rel.dot(fwd))
			if f > 0.0:   # folded under: the forelegs laid forward beside the chest, the hind ones along the belly
				foot = foot.lerp(Vector3(x * (0.7 if hind else 0.55), 0.03 - sink * down, at.y + (0.125 if hind else 0.115)), f)
			var d := foot - hip
			var ln := maxf(d.length(), 0.02)
			legs[k].transform = Transform3D(Basis(Quaternion(Vector3.DOWN, d / ln)) * Basis.from_scale(Vector3(1, ln / HIP, 1)), hip)   # (straight at its foot)
		_fresh = false
		# the head: where it is asked to be, the walk in it, what the mouth does, a fly now and then
		var n := nod + (0.1 + 0.055 * sin(a * 2.0 + 0.6)) * go
		var yw := yaw
		var tilt := 0.0
		var rc := reach
		if not low or mouth == "tug":
			match mouth:
				"chew":   # the cud: the jaw goes round, in spells
					var spell := smoothstep(-0.25, 0.1, sin(t * 0.62))
					tilt += 0.055 * sin(t * 9.2) * spell
					n += 0.016 * sin(t * 9.2 + 1.3) * spell
				"graze":   # nose in the grass, tearing at it, moving along
					n += 0.05 * sin(t * 6.4) * smoothstep(-0.2, 0.3, sin(t * 1.1))
					yw += 0.16 * sin(t * 0.83)
				"tug":   # a mouthful pulled from the rack or the hand, the head back and up with it, chewed
					var q := fposmod(t / 3.2, 1.0)
					var pull := Anim.hill(q, 0.08, 0.2, 0.26, 0.42)
					n -= 0.2 * pull
					rc -= 0.5 * pull
					var munch := Anim.hill(q, 0.3, 0.42, 0.9, 1.0)
					tilt += 0.06 * sin(t * 10.0) * munch
					n += 0.02 * sin(t * 10.0 + 1.0) * munch
				"sip":   # swallowing
					n += 0.012 * sin(t * 7.6)
		var sw := t - _swing
		if sw < 1.25:
			var e := smoothstep(0.0, 0.3, sw) - smoothstep(0.5, 1.25, sw)
			yw = lerpf(yw, _swing_side * 1.2, e)
			n = lerpf(n, 0.22, e)
			tilt += _swing_side * 0.2 * e
		var hp := org + tb * (HEAD + Vector3(0, -0.075 * rc, 0.04 * rc) - piv)
		head.transform = Transform3D(tb * Basis.from_euler(Vector3(n + sleep * 0.1, yw, tilt)) * Basis.from_scale(Vector3.ONE * BIG), hp)
		# ears: forward when something has its eye, drooping asleep, twitching at flies
		for k in 2:
			var s := -1.0 if k == 0 else 1.0
			var tw := 0.0
			if not low:
				_tw[k] = _tw[k] * exp(-dt * 5.0)
				tw = _tw[k] * sin(t * 34.0 + k)
			ears[k].transform = Transform3D(Basis.from_euler(Vector3(0.0, s * (-0.5 * alert + 0.3 * tw), s * (0.5 * sleep + 0.45 * tw) + 0.03 * breath)), Vector3(s * Chars.KERBAU_EAR.x, Chars.KERBAU_EAR.y, Chars.KERBAU_EAR.z))
		# the tail: hangs and sways, slaps at a flank, lies behind it on the ground
		var wag := 0.0 if low else sin(t * 2.3) * 0.34 * (0.35 + 0.65 * smoothstep(0.0, 0.5, sin(t * 0.6))) * (1.0 - sleep)
		var up := 0.0
		var hit := t - _swish
		if hit > 0.0 and hit < 0.9:
			var e := smoothstep(0.0, 0.14, hit) - smoothstep(0.22, 0.9, hit)
			wag = lerpf(wag, _swish_side * 1.5, e)
			up = 0.75 * e
		tail.transform = Transform3D(tb * Basis.from_euler(Vector3(up + dr * 1.15 + sin(t * 1.3) * 0.06 * (1.0 - sleep), wag + dr * 0.5, 0)), org + tb * (TAIL - piv))

var g: Game
var b: Game.Bld
var rig: Rig
var far: MeshInstance3D          # the same in one piece, from far off: one draw call instead of nine
var rope: MeshInstance3D         # the nose rope, while it is led
var at := Vector2.ZERO           # in the building's frame
var face := 0.0
var doing := "stand"             # stand walk eat drink graze chew wallow sleep scene yoke
var want := ""                   # what it is on its way to
var path: Array[Vector2] = []
var face_to := 0.0               # the way it stands once it is there
var turning := false
var backing := 0.0               # tiles still to step back from a rack or a person before it turns
var wait := 0.0
var clock := 0.0
var going := 0.0
var walked := 0.0                # tiles, all told (checks)
var done := {}                   # how often it has done each thing (checks)
var away := false
var called := false              # it has been called to the yoke place, and stays there until it is taken or sent off
var partner: Agents.Unit = null  # the worker it is with
var scene := ""                  # ... and what they do
var head_on := false
var side := 1.0                  # the worker stands on its left (1) or right (-1)
var here := 0.0                  # 0 on its way .. 1 with the worker
var stage := Vector2.ZERO        # where the worker is SEEN to stand for it (a step or two from their place, where the two
var stage_k := 0.0               # can be seen together): 0 at their place .. 1 there
var stage_from := Vector2.ZERO   # ... and how far from their place they were seen when it began (on the map)
var _staged: Array = []          # [who, how far from their place they are still seen (on the map), how much of it, their place, since when]
var _back := {}                  # who is seen walking the step back to their place just now
var guest: Agents.Unit = null    # somebody who has come to lend a hand (the villager the player walks: Walk)
var guest_anim := ""
var guest_until := 0.0
var _guest_seen := -9.0          # when the guest's beat was last played
var _g_ang := 0.0                # the way the guest is seen to face
var own_until := 0.0             # until then it is left to itself
var early := false               # it has set out before the worker has turned to it (it knows the day's round)
var early_until := 0.0
var lead_t := 0.0                # seconds of the walk the two take together
var lead_w := 0.0                # how much the worker is seen at its shoulder (from when the two set out)
var lead_pts: Array[Vector2] = []
var lead_speed := LEAD_SPEED
var _bag: Array[String] = []
var _look := 0.0
var _blocked := false
var _blocker: Agents.Unit = null
var _tried := false              # it has looked for a way round whoever stands in its way
var _nudge_until := 0.0
var _stuck := 0.0
var _scan := 0.0
var _fly := 6.0
var _eye := 0.0                  # seconds it still looks at somebody
var _eye_rest := 0.0
var _eye_at := Vector2.ZERO
var _crew: Array[Agents.Unit] = []
var _near: Array[Agents.Unit] = []
var _stand_at := Vector2.ZERO
var _stand_face := 0.0
var _rng := RandomNumberGenerator.new()
var _roll_t := 0.0
static var _links := {}          # level -> which of its places are joined by a straight way

## Gives a pen its animal (Game._make_node: so also after moving, turning, raising, loading).
static func settle(game: Game, bld: Game.Bld) -> void:
	if bld.id != "kandang" or bld.node == null:
		return
	var k := PenBeast.new()
	k.g = game
	k.b = bld
	bld.node.set_meta("pen_beast", k)
	bld.node.add_child(k)
	if not Agents.HEADLESS and bld.mesh != null and bld.mesh.mesh != null:
		Solid.seen(bld)   # (the yard as it is seen, for whoever the player walks into it: read when there is time)

static func of(bld: Game.Bld) -> PenBeast:
	if bld == null or bld.node == null or not bld.node.has_meta("pen_beast"):
		return null
	var k: PenBeast = bld.node.get_meta("pen_beast")
	return k if is_instance_valid(k) and not k.is_queued_for_deletion() else null

## Agents._play, Walk: the animation a pen's worker (or somebody lending a hand there) shows for this beat. (Nothing else
## of the beat is touched.)
static func shown(u: Agents.Unit, bld: Game.Bld, anim: String) -> String:
	if not SOLO.has(anim):
		return anim
	var k := of(bld)
	if k != null and k.guest == u:
		k._guest_seen = k.clock
		if not k.away and not (k.partner == u and k.stepping()):
			return anim   # (they wait for it with the thing in their hand)
	if k != null and k.partner == u and not k.away and not k.early:
		return "walk" if k.stepping() else anim
	return SOLO[anim]

## Agents._play: a worker of the pen who is seen taking the step back to their place after a beat with the animal.
static func walking_back(u: Agents.Unit, bld: Game.Bld) -> bool:
	var k := of(bld)
	return k != null and k._back.has(u)

## Walk: somebody is coming into the yard to do this with it (a deed of the pen). It leaves what it is at and comes to them.
static func invite(bld: Game.Bld, u: Agents.Unit, anim: String) -> void:
	var k := of(bld)
	if k == null or not SOLO.has(anim):
		return
	k.guest = u
	k.guest_anim = anim
	k.guest_until = k.clock + 9.0
	k._guest_seen = -9.0
	k._scan = 0.0

## The worker is taking the step or two to where the two are seen together.
func stepping() -> bool:
	return partner != null and not early and stage_k < 0.999 and not partner.walking and (_world(stage) - partner.pos).distance_to(stage_from) > 0.03

# ---------- for whoever takes it out of the yard ----------

func call_to_yoke() -> void:
	if away or called:
		return
	called = true
	_part()
	if doing != "yoke":
		_go_to("yoke")

## It is not needed after all: back to its own life.
func dismiss() -> void:
	called = false
	if doing == "yoke" or want == "yoke":
		path.clear()
		turning = false
		want = ""
		doing = "stand"
		wait = 2.0

func at_yoke() -> bool:
	return not away and doing == "yoke" and path.is_empty() and not turning

func yoke_place() -> Vector2:
	return _world(ModelsPen.YOKE)

func yoke_heading() -> Vector2:
	var d := b.node.transform.basis * Vector3(0, 0, 1)
	return Vector2(d.x, d.z).normalized()

func set_away(gone: bool) -> void:
	if gone == away:
		return
	away = gone
	called = false
	_part()
	path.clear()
	turning = false
	at = ModelsPen.YOKE
	face = PI   # (it comes back in through the gate)
	doing = "stand"
	want = ""
	wait = 2.0
	rig.down = 0.0
	rig.stand_fresh()
	rig.down_to = 0.0
	_place()

func is_away() -> bool:
	return away

# ---------- where it is ----------

func where() -> Vector2:
	return _world(at)

func heading() -> Vector2:
	var d := b.node.transform.basis * Vector3(sin(face), 0, cos(face))
	return Vector2(d.x, d.z).normalized()

func _world(p: Vector2) -> Vector2:
	var q := b.node.transform * Vector3(p.x, 0, p.y)
	return Vector2(q.x, q.z)

func _local(p: Vector2) -> Vector2:
	var q := b.node.transform.affine_inverse() * Vector3(p.x, 0, p.y)
	return Vector2(q.x, q.z)

static func _dir(a: float) -> Vector2:
	return Vector2(sin(a), cos(a))

## The places of its own life in the yard of this level: name -> [where it stands, the way it faces].
static func spots() -> Dictionary:
	var w := ModelsPen.WALLOW
	return {
		"eat": [Vector2(ModelsPen.RACK.x - 0.57, ModelsPen.RACK.y + 0.07), PI * 0.5],
		"drink": [Vector2(ModelsPen.TROUGH.x - 0.03, ModelsPen.TROUGH.y + 0.57), PI],
		"wallow": [w, 0.75],
		"chew": [ModelsPen.BED + Vector2(-0.02, 0.42), 1.3],    # (lying, its head out from under the eaves: beside the
		"sleep": [ModelsPen.BED + Vector2(-0.04, 0.27), 1.15],  # shelter's front post, not behind it as the player looks)
		"graze": [Vector2(0.7, 1.05), -PI * 0.5],
		"graze2": [Vector2(1.36, 1.0), PI * 0.5],
		"yoke": [ModelsPen.YOKE, 0.0],
		"look": [Vector2(1.47, 1.42), 0.0],
		"mid": [Vector2(0.98, 1.14), 0.35],
		"lane": [Vector2(1.37, 0.84), 0.0],
	}

## Room for its body round a point? (r: how much)
static func room(p: Vector2, r := BODY) -> bool:
	if p.x < 0.12 + r or p.y < 0.12 + r or p.x > 1.88 - r or p.y > 1.88 - r:
		return false
	for q: Rect2 in ModelsPen.BLOCKS:
		var d := Vector2(maxf(maxf(q.position.x - p.x, p.x - q.end.x), 0.0), maxf(maxf(q.position.y - p.y, p.y - q.end.y), 0.0))
		if d.length() < r:
			return false
	return true

## Room for it standing at a place, facing a way: its hindquarters, its middle, its shoulders (and its head).
static func fits(p: Vector2, a: float, with_head := true) -> bool:
	var d := _dir(a)
	return room(p - d * 0.2, 0.15) and room(p, BODY - 0.02) and room(p + d * 0.15, 0.15) and (not with_head or room(p + d * FORE, 0.115))

static func clear_way(p: Vector2, q: Vector2) -> bool:
	var n := maxi(1, ceili(p.distance_to(q) / 0.04))
	for k in n + 1:
		var m := p.lerp(q, float(k) / n)
		if not room(m) and not (m.distance_to(p) < 0.16 and room(m, WALK_R)):   # (out from a tight place it may always go)
			return false
	return true

## Where it sets out from: it steps back from a rack, the trough or the fence first.
func _start() -> Vector2:
	var back := backing if backing > 0.0 else (BACK if doing in ["eat", "drink", "graze", "graze2"] else 0.0)
	var p := at - _dir(face) * back
	return p if back > 0.0 and room(p, WALK_R) else at

## The way from where it is to a point: straight, or over the places of the yard that lie open to each other. (round: who
## stands where, to be gone round: x, y on the map of the yard, and how far off.)
func _route(to: Vector2, round: Array[Vector3] = []) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var from := _start()
	var free := func(x: Vector2, y: Vector2) -> bool:
		for c in round:
			var av := Vector2(c.x, c.y)
			if _seg_dist(av, x, y) < c.z and x.distance_to(av) >= c.z:   # (from beside them it may always go)
				return false
		return true
	var off := func(x: Vector2) -> bool:
		for c in round:
			if x.distance_to(Vector2(c.x, c.y)) < c.z:
				return false
		return true
	if clear_way(from, to) and free.call(from, to):
		out.append(to)
		return out
	var sp := spots()
	var names: Array = sp.keys()
	var n := names.size()
	if not _links.has(b.lvl):
		var m := {}
		for i in n:
			for j in n:
				m[i * 32 + j] = i != j and clear_way(sp[names[i]][0], sp[names[j]][0])
		_links[b.lvl] = m
	var open: Dictionary = _links[b.lvl]
	var dist := PackedFloat32Array()
	var prev := PackedInt32Array()
	var seen := PackedByteArray()
	dist.resize(n)
	prev.resize(n)
	seen.resize(n)
	for i in n:
		var pi: Vector2 = sp[names[i]][0]
		dist[i] = from.distance_to(pi) if clear_way(from, pi) and free.call(from, pi) and off.call(pi) else 1e9
		prev[i] = -1
	var best := -1
	var best_d := 1e9
	for _turn in n:
		var k := -1
		for i in n:
			if seen[i] == 0 and (k < 0 or dist[i] < dist[k]):
				k = i
		if k < 0 or dist[k] >= 1e8:
			break
		seen[k] = 1
		var pk: Vector2 = sp[names[k]][0]
		if clear_way(pk, to) and free.call(pk, to) and dist[k] + pk.distance_to(to) < best_d:
			best_d = dist[k] + pk.distance_to(to)
			best = k
		for j in n:
			var pj: Vector2 = sp[names[j]][0]
			if seen[j] == 0 and open[k * 32 + j] and free.call(pk, pj) and dist[k] + pk.distance_to(pj) < dist[j]:
				dist[j] = dist[k] + pk.distance_to(pj)
				prev[j] = k
	if best < 0:
		return out   # (no way: it stays)
	out.append(to)
	var k := best
	while k >= 0:
		out.push_front(sp[names[k]][0])
		k = prev[k]
	return out

# ---------- its day ----------

func _ready() -> void:
	add_to_group("pen_beast")
	process_priority = 10   # after the villagers have been placed: it may lead one by the hand (see _show_partner)
	_rng.seed = hash(Vector2i(b.i * 11 + 5, b.j * 3 + b.lvl))
	rig = Rig.new(SIZE)
	rig.floor_at = func(p: Vector2) -> float: return ModelsPen.ground(p, b.lvl) - position.y   # (each foot on its own ground: the step up to the washing floor)
	add_child(rig.root)
	far = MeshInstance3D.new()
	far.mesh = Models.mesh("kerbau_pen")
	far.scale = Vector3.ONE * SIZE
	far.visible = false
	add_child(far)
	var sp := spots()
	var first: String = ["look", "mid", "graze"][_rng.randi() % 3]
	at = sp[first][0]
	face = sp[first][1]
	wait = _rng.randf_range(1.0, 3.0)
	own_until = _rng.randf_range(4.0, 12.0)
	_fly = _rng.randf_range(3.0, 9.0)
	rig.t = _rng.randf() * 50.0
	_place()

func _process(dt: float) -> void:
	if g == null or b.node == null:
		return
	clock += dt
	if away:
		_place()
		return
	_watch(dt)
	going = 0.0
	if backing > 0.0 or not path.is_empty() or turning:
		_walk(dt)
	else:
		rig.step(0.0, 0.0, dt)
		_think(dt)
	_manner(dt)
	rig.settle(dt)
	_place()
	if POSE_ALWAYS or (not Agents.HEADLESS and rig.root.visible):
		rig.pose(dt, Prefs.low)
	_show_partner(dt)

func _place() -> void:
	position = Vector3(at.x, ModelsPen.ground(at, b.lvl), at.y)
	rotation.y = face
	var cam: CamRig = g.agents.rig if g.agents != null else null
	var near := cam == null or cam.zoom < CamRig.FAR
	rig.root.visible = near and not away
	far.visible = not near and not away
	far.position.y = -0.13 * SIZE * rig.down
	if rope != null and (scene != "pen_lead" or away):
		rope.visible = false

## Where somebody is seen, in the yard's frame: where they are, or the step aside they have taken for a beat with it.
func seen_of(u: Agents.Unit) -> Vector2:
	var p := u.pos
	if u == partner and not early:
		p += stage_from.lerp(_world(stage) - u.pos, smoothstep(0.0, 1.0, stage_k))
	else:
		for e: Array in _staged:
			if e[0] == u:
				p += (e[1] as Vector2) * (float(e[2]) if _back.has(u) else smoothstep(0.0, 1.0, float(e[2])))
	return _local(p)

## Who stands in the yard, to be gone round (and, for a beat with somebody, the place where they will be seen).
func _standing(but: Agents.Unit = null, their := Vector2.INF, r := 0.0) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for u: Agents.Unit in _near:
		if u == but or (u == partner and not early) or not is_instance_valid(u.node) or u.vel > 0.05:
			continue
		var p := seen_of(u)
		if p.x > 0.1 and p.y > 0.1 and p.x < 1.9 and p.y < 1.9:
			out.append(Vector3(p.x, p.y, 0.27))
	if their != Vector2.INF:
		out.append(Vector3(their.x, their.y, r))
	return out

## It has waited for somebody who does not move and found no way round: it goes on, slowly, and they give it room.
func nudging() -> bool:
	return clock < _nudge_until

## Somebody right in front of it (or all but under it)?
func _someone_ahead() -> bool:
	if clock < _look:
		return _blocked
	_look = clock + 0.08
	var fwd := _dir(face)
	_blocked = false
	if called or clock < _nudge_until:   # (called out, it comes: who is in its way is seen to step round it)
		return false
	for u: Agents.Unit in _near:
		if (u == partner and not early and not u.walking and not stepping()) or not is_instance_valid(u.node):
			continue
		var d := seen_of(u) - at
		var ahead := d.dot(fwd)
		if ahead > 0.05 and ahead < 0.66 and absf(d.dot(Vector2(fwd.y, -fwd.x))) < 0.2:
			_blocked = true
			_blocker = u
			return true
	return false

func _walk(dt: float) -> void:
	face = wrapf(face, -PI, PI)
	var speed := BRISK if doing == "scene" and scene != "pen_lead" else SLOW
	if doing == "scene" and (scene == "pen_feed" or (partner != null and partner == guest)):   # (for fodder, and for somebody who has come for a moment only)
		speed = 0.34
	if doing == "scene" and scene == "pen_lead" and lead_t > 0.0:
		speed = lead_speed
	if rig.down > 0.02:   # (it is still getting up)
		rig.step(0.0, 0.0, dt)
		return
	if backing > 0.0:   # a step or two back, out from a rack or the trough, before it turns
		var s := minf(SLOW * 0.7 * dt, backing)
		var to := at - _dir(face) * s
		backing -= s
		if room(to, WALK_R):
			at = to
			walked += s
			going = SLOW * 0.7
			rig.step(-s, 0.0, dt)
		else:
			backing = 0.0
		return
	var turn := TURN_BRISK if doing == "scene" else TURN
	if path.is_empty():   # there: it turns to stand as it means to
		var rest := wrapf(face_to - face, -PI, PI)
		var tr := clampf(rest, -turn * dt, turn * dt)
		face += tr
		rig.step(0.0, tr, dt)
		if absf(rest) < 0.02:
			turning = false
			_arrived()
		return
	var d := path[0] - at
	var far_ := d.length()
	if far_ < 0.025:
		path.pop_front()
		if path.is_empty():
			turning = true
		return
	var diff := wrapf(atan2(d.x, d.y) - face, -PI, PI)
	var tr := clampf(diff, -turn * dt, turn * dt)
	face += tr
	# it goes the way it faces, slower the more it has to turn, and not at all into anything or anybody
	var keen := clampf(1.0 - absf(diff) / 0.9, 0.0, 1.0) * (0.6 if clock < _nudge_until else 1.0)
	var s := minf(speed * keen * dt, far_)
	var to := at + _dir(face) * s
	if s > 0.0 and (_someone_ahead() or not room(to, WALK_R)):
		s = 0.0
		_stuck += dt
		if _stuck > 0.7 and not _tried and _blocked and _blocker != null:   # they stay there: round them, if there is a way
			_tried = true
			var round := _standing()
			var bp := seen_of(_blocker)
			round.append(Vector3(bp.x, bp.y, 0.27))
			var by := _route(path[path.size() - 1], round)
			if not by.is_empty():
				path = by
				_stuck = 0.0
				return
		if _blocked and _blocker == partner:   # (the one it has come for: it waits until they stand)
			_stuck = minf(_stuck, 0.5)
		if _stuck > 1.7 and _blocked and _blocker != null and room(to, WALK_R):   # no way round: on, slowly; they give it room
			_nudge_until = clock + 2.5
			_stuck = 0.0
			done["nudge"] = int(done.get("nudge", 0)) + 1
			if DBG:
				print("PEN %.0f: goes on past %s at %s (it is at %s, wants %s)" % [clock, _blocker.anim, seen_of(_blocker), at, want])
		if _stuck > 4.0:   # somebody stays in its way: it thinks of something else
			_stuck = 0.0
			if DBG:
				print("PEN %.0f: stuck at %s facing %.2f doing %s want %s, before it %s" % [clock, at, face, doing, want, (_blocker.anim + " at " + str(seen_of(_blocker))) if _blocked and _blocker != null else "no room"])
			if doing == "scene":
				_part()
				own_until = clock + 6.0
			path.clear()
			turning = false
			doing = "stand"
			want = ""
			wait = 1.5
	elif s > 0.0:
		_stuck = 0.0
		_tried = false
		at = to
		walked += s
		going = speed * keen
	rig.step(s, tr, dt)

func _go_to(what: String) -> void:
	var sp := spots()
	var p: Vector2 = sp[what][0]
	_leave()
	path = _route(p, _standing())   # round whoever stands in the yard, if there is such a way
	if path.is_empty():
		path = _route(p)
	face_to = sp[what][1]
	if what == "wallow":
		face_to = [0.75, 2.3, 3.9, 5.4][_rng.randi() % 4]
	want = what
	doing = "walk"
	turning = path.is_empty() and at.distance_to(p) < 0.05
	if path.is_empty() and not turning:   # (no way there from here: a step back, and something else)
		if DBG:
			print("PEN no way to %s from %s" % [what, at])
		want = ""
		doing = "stand"
		wait = 2.0
		if backing <= 0.0 and not room(at):
			backing = 0.1

## Up from where it lies, back from what it has its nose in.
func _leave() -> void:
	if doing in ["eat", "drink", "graze", "graze2"]:
		backing = BACK
	rig.down_to = 0.0
	rig.roll_to = 0.0
	rig.sink_to = 0.0
	rig.sleep_to = 0.0
	rig.mouth = ""
	rig.nod_to = 0.0
	rig.yaw_to = 0.0
	rig.reach_to = 0.0
	rig.lean_to = 0.0

func _arrived() -> void:
	var what := want
	want = ""
	doing = what if what != "" else "stand"
	done[doing.trim_suffix("2")] = int(done.get(doing.trim_suffix("2"), 0)) + 1
	match doing:
		"eat":
			wait = _rng.randf_range(11.0, 17.0)
		"drink":
			wait = _rng.randf_range(6.0, 9.0)
		"graze", "graze2":
			wait = _rng.randf_range(9.0, 14.0)
		"chew":
			wait = _rng.randf_range(20.0, 30.0)
		"wallow":
			wait = _rng.randf_range(22.0, 34.0)
			_roll_t = _rng.randf_range(5.0, 9.0)
		"sleep":
			wait = 6.0
		"yoke":
			wait = 1e9
		"scene":
			wait = 1e9
		_:
			doing = "stand"
			wait = _rng.randf_range(3.0, 6.0)

## What it does next, left to itself.
func _think(dt: float) -> void:
	if doing == "scene" or doing == "yoke":
		return
	if called:   # (it could not get there at once: again)
		_go_to("yoke")
		if want != "yoke":
			wait = 1.0
		return
	wait -= dt
	var night := g.sky.is_night()
	if doing == "sleep":
		if night:
			return
		wait = minf(wait, 0.0)
	if wait > 0.0:
		return
	if night:
		_go_to("sleep")
		return
	if _bag.is_empty():   # everything once, in an order of its own, before anything comes round again
		_bag = ["eat", "look", "drink", "graze", "wallow", "mid", "chew", "graze2"]
		for k in range(_bag.size() - 1, 0, -1):
			var j := _rng.randi() % (k + 1)
			var keep := _bag[k]
			_bag[k] = _bag[j]
			_bag[j] = keep
	var next: String = _bag.pop_back()
	if next == doing:
		wait = 1.0
		return
	var to: Vector2 = spots()[next][0]
	for u: Agents.Unit in _near:   # somebody is standing just there: later, then
		if seen_of(u).distance_to(to) < 0.3:
			wait = 1.0
			return
	_go_to(next)

## How it holds itself for what it is doing.
func _manner(dt: float) -> void:
	rig.quick = 5.0
	rig.alert = move_toward(rig.alert, 1.0 if _eye > 0.0 or doing == "scene" else 0.0, dt * 3.0)
	match doing:
		"eat":
			rig.mouth = "tug"
			rig.nod_to = 0.16
			rig.reach_to = 0.45
		"drink":
			var up := Anim.hill(fposmod(clock / 7.0, 1.0), 0.62, 0.72, 0.86, 0.96)   # a breath between two draughts
			rig.mouth = "sip" if up < 0.3 else ""
			rig.nod_to = lerpf(0.66, 0.1, up)
			rig.reach_to = lerpf(0.75, 0.0, up)
		"graze", "graze2":
			rig.mouth = "graze"
			rig.nod_to = 0.98
			rig.reach_to = 1.0
		"chew":
			rig.down_to = 1.0
			rig.mouth = "chew"
			rig.nod_to = 0.02
			rig.roll_to = 0.1
		"wallow":
			rig.down_to = 1.0
			rig.sink_to = 0.03 if b.lvl >= 2 else 0.012
			rig.mouth = "chew" if rig.down > 0.99 else ""
			_roll_t -= dt
			var over := Anim.hill(clampf(1.0 + _roll_t / 5.0, 0.0, 1.0), 0.0, 0.3, 0.6, 1.0) if _roll_t < 0.0 else 0.0   # over on to its side and back
			if _roll_t < -5.0:
				_roll_t = _rng.randf_range(7.0, 12.0)
				done["roll"] = int(done.get("roll", 0)) + 1
			rig.roll_to = 0.12 + 0.55 * over
			rig.nod_to = -0.12 * over
		"sleep":
			rig.down_to = 1.0
			rig.sleep_to = 1.0 if rig.down > 0.95 else 0.0
			rig.mouth = ""
			rig.roll_to = 0.1
			rig.nod_to = 0.5
			rig.yaw_to = 0.85
		"scene":
			_scene_manner(dt)
		"yoke":
			rig.nod_to = 0.05
		"stand", "walk":
			if _eye <= 0.0 and scene == "":
				rig.nod_to = 0.0
				rig.yaw_to = 0.0 if doing == "walk" else 0.5 * sin(clock * 0.45 + 1.0) * smoothstep(0.2, 0.7, sin(clock * 0.3))
				rig.reach_to = 0.0
	# a fly: awake, with nothing in its mouth, not in the middle of a step with a worker
	_fly -= dt
	if _fly <= 0.0:
		_fly = _rng.randf_range(7.0, 16.0)
		if doing != "sleep" and doing != "drink" and not doing.begins_with("graze") and not (doing == "scene" and here > 0.5):
			if _rng.randf() < 0.45 and going < 0.01 and _eye <= 0.0:
				rig.swat(-1.0 if _rng.randf() < 0.5 else 1.0)
			elif _rng.randf() < 0.6:
				rig.swish(-1.0 if _rng.randf() < 0.5 else 1.0)
			else:
				rig.flick(_rng.randi() % 2)
		elif doing == "sleep" and _rng.randf() < 0.5:
			rig.flick(_rng.randi() % 2)
	# somebody has come close: it lifts its head and looks
	if _eye > 0.0:
		_eye -= dt
		if doing in ["stand", "walk", "chew", "wallow", "yoke"] or (doing == "eat" and _eye > 1.2):
			var d := _eye_at - at
			var turn := wrapf(atan2(d.x, d.y) - face, -PI, PI)
			rig.yaw_to = clampf(turn, -1.25, 1.25)
			rig.nod_to = -0.12
			rig.reach_to = 0.0
			if doing == "eat":
				rig.mouth = "chew"

## Who is in the yard or at its fence: the pen's own workers, and whoever comes close.
func _watch(dt: float) -> void:
	_scan -= dt
	_eye_rest -= dt
	if _scan > 0.0:
		return
	_scan = 0.25
	_crew.clear()
	_near.clear()
	if g.agents == null:
		return
	var c := b.center()
	var nearest: Agents.Unit = null
	var nd := 1.0
	for l: Array in [g.agents.folk, g.agents.kin]:
		for u: Agents.Unit in l:
			if absf(u.pos.x - c.x) > 2.4 or absf(u.pos.y - c.z) > 2.4 or not is_instance_valid(u.node):
				continue
			_near.append(u)
			if u == guest:
				pass
			elif u.work == b and u.state == "work":
				_crew.append(u)
			elif u.vel > 0.05:
				var d := _local(u.pos).distance_to(at)
				if d < nd:
					nd = d
					nearest = u
	if nearest != null and _eye_rest <= 0.0 and _eye <= 0.0 and doing != "sleep" and doing != "scene":
		_eye = _rng.randf_range(1.8, 3.2)
		_eye_rest = _eye + _rng.randf_range(5.0, 9.0)
		_eye_at = _local(nearest.pos)
		done["look_up"] = int(done.get("look_up", 0)) + 1
	_scenes()

# ---------- with the workers ----------

## Is this worker at (or on the way to) a beat that is done with the animal? The beat's animation, or "".
func _asks(u: Agents.Unit) -> String:
	if u == guest:
		return guest_anim if clock < guest_until or clock - _guest_seen < 0.4 else ""
	if u.beat == null or u.state != "work" or u.work != b or not SOLO.has(u.beat.anim):
		return ""
	return u.beat.anim

## Where that worker does the beat, in the yard.
func _spot_of(u: Agents.Unit) -> Vector2:
	return _local(u.path[u.path.size() - 1]) if u.walking and u.pi < u.path.size() else seen_of(u)

func _free_for_scene(what := "") -> bool:
	if away or called or g.sky.is_night() or want == "yoke" or doing == "yoke" or doing == "sleep":
		return false
	if what == "pen_feed":   # (for an armful of cut grass it always comes, out of the mud too)
		return true
	if clock < own_until:
		return false
	return doing in ["stand", "walk", "graze", "graze2", "eat", "drink"] or ((doing == "chew" or doing == "wallow") and wait < 12.0)

func _scenes() -> void:
	if guest != null:   # a guest first, whatever it was at
		var ask := _asks(guest) if is_instance_valid(guest.node) and not guest.dead else ""
		if ask == "":
			if partner == guest:
				_part()
			guest = null
		elif partner != guest and not away and not called and want != "yoke" and doing != "yoke":
			_part()
			own_until = 0.0
			_g_ang = guest.node.rotation.y
			_begin(guest, ask, false)
			return
		elif partner == guest:
			if ask != scene and not _begin(guest, ask, true):
				_part()
			return
	if partner != null:
		var mine := is_instance_valid(partner.node) and partner in _crew
		var ask := _asks(partner) if mine else ""
		if ask == "":
			if early and clock < early_until and mine:   # (they have not turned to it yet)
				return
			# a moment the worker takes for themselves between two things done with it: it stays by them
			if mine and not early and here > 0.5 and not partner.walking and partner.bt < 5.0 and _next_of(partner) != null:
				scene = "pen_wait"
				return
			_part()
			return
		early = false
		if ask != scene and not _begin(partner, ask, true):   # the next thing, with the same worker
			_part()
		return
	if DBG and not _free_for_scene():
		for u in _crew:
			if _asks(u) != "" and not _free_for_scene(_asks(u)):
				var why := "away or night or called" if away or called or g.sky.is_night() else ("left to itself" if clock < own_until else doing)
				WHY[why] = int(WHY.get(why, 0)) + 1
	for u in _crew:
		var ask := _asks(u)
		if ask != "" and (u.walking or u.bt > 3.0) and _free_for_scene(ask):
			if _begin(u, ask, false):
				return
	for u in _crew:   # it knows the day's round: it is on its way before the worker turns to it
		if _asks(u) == "" and not u.walking and u.bt < 4.5:
			var nx := _next_of(u)
			if nx != null and _free_for_scene(nx.anim) and _begin(u, nx.anim, false, nx):
				early = true
				early_until = clock + u.bt + 3.0
				return

## The next beat of a worker's round, if it is one that is done with the animal (else null).
func _next_of(u: Agents.Unit) -> Life.Beat:
	var n := u.beats.size()
	if n == 0 or u.beat == null or u.state != "work" or u.work != b:
		return null
	for k in n:
		var q: Life.Beat = u.beats[(u.bk + 1 + k) % n]
		if q.at != "" and q.at != Life.season(b.prog):
			continue
		if q.need != "":
			return null
		return q if SOLO.has(q.anim) else null
	return null

## Takes up a beat with a worker: where it has to stand for it, and the way there. False if there is no room for the two.
func _begin(u: Agents.Unit, what: String, goes_on: bool, coming: Life.Beat = null) -> bool:
	var p := _spot_of(u)
	if coming != null and not coming.here:   # (where they will do it)
		p = _local(g.agents._world(b, coming.x, coming.z))
	var on: bool = HEAD_ON[what]
	if goes_on and here > 0.5 and (on == head_on or what == "pen_pat"):   # it stands with them already: the next thing is done as they stand
		scene = what
		done[what] = int(done.get(what, 0)) + 1
		if what == "pen_lead":
			_plan_lead()
		return true
	var rot := b.node.rotation.y
	var cands: Array = []   # [score, where it stands, how it faces, the worker's side of it, where the worker is seen]
	for strict: bool in [true, false]:   # (for somebody who came to lend a hand, the workers make room if they must)
		if not strict and (u != guest or cands.any(func(x: Array) -> bool: return float(x[0]) >= POOR)):
			break
		_candidates(cands, u, p, what, on, rot, strict)
	cands.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	if what == "pen_lead" and not cands.is_empty():   # (of the best few: one from where the two can take their round)
		var few := cands.slice(0, 14)
		for e: Array in few:
			if _ring(e[1], e[2], e[3], 8.0).is_empty():
				e[0] = float(e[0]) - 0.7
		few.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
		cands = few
	var pick: Array = []
	var clear := true   # (first a way round everybody; if there is none, one round the worker themselves at least)
	for turn in 2:
		for k in mini(cands.size(), 10):
			var round: Array[Vector3] = _standing(u, cands[k][4], 0.34 if on else 0.23) if turn == 0 else ([Vector3(cands[k][4].x, cands[k][4].y, 0.34 if on else 0.23)] as Array[Vector3])
			if _route_len(cands[k][1], round) < 1e8:
				pick = cands[k]
				break
		if not pick.is_empty():
			break
		clear = false
	if pick.is_empty() or (float(pick[0]) < POOR and u != guest):   # (somebody who came for it alone is not left standing: any place will do)
		if DBG:
			print("PEN %.0f: no good place for %s with the worker at %s (%d places tried), it is at %s doing %s" % [clock, what, p, cands.size(), at, doing])
		return false
	if not goes_on and coming == null and u != guest and not u.walking:   # (they are at it already: only if it can be there for most of it)
		var need := _route_len(pick[1]) / BRISK + 2.0 + (2.1 if rig.down > 0.3 else 0.0)
		if need > u.bt - 2.5:
			return false
	var b_at: Vector2 = pick[1]
	var b_face: float = pick[2]
	var b_side: float = pick[3]
	# (if they are still seen a step from their place, from a beat before: they go on from there)
	stage_from = Vector2.ZERO
	for e: Array in _staged:
		if e[0] == u:
			stage_from = (e[1] as Vector2) * (float(e[2]) if _back.has(u) else smoothstep(0.0, 1.0, float(e[2])))
			_staged.erase(e)
			break
	stage = pick[4]
	stage_k = 0.0
	if DBG:
		print("PEN %.0f: %s%s: worker at %s seen at %s, it stands at %s facing %.2f (score %.2f of %d), it is at %s" % [clock, what, " (early)" if coming != null else "", p, stage, b_at, b_face, pick[0], cands.size(), at])
	_leave()
	partner = u
	scene = what
	head_on = on
	side = b_side if not on else 1.0
	here = 0.0
	_stand_at = b_at
	_stand_face = b_face
	var round: Array[Vector3] = _standing(u, stage, 0.34 if on else 0.23) if clear else ([Vector3(stage.x, stage.y, 0.34 if on else 0.23)] as Array[Vector3])
	path = _route(b_at, round)
	var pre := b_at - _dir(b_face) * 0.35   # (it comes up to them along the way it will stand: no turning about beside them)
	if at.distance_to(b_at) > 0.4 and room(pre) and clear_way(pre, b_at):
		var by := _route(pre, round)
		if not by.is_empty() and _len_of(by) + 0.35 < _len_of(path) + 0.25:   # (if that is not much of a way round)
			by.append(b_at)
			path = by
	face_to = b_face
	turning = path.is_empty()
	want = "scene"
	doing = "scene"
	done[what] = int(done.get(what, 0)) + 1
	lead_t = 0.0
	return true

func _len_of(way: Array[Vector2]) -> float:
	var n := 0.0
	var from := at
	for q in way:
		n += from.distance_to(q)
		from = q
	return n

func _candidates(cands: Array, u: Agents.Unit, p: Vector2, what: String, on: bool, rot: float, strict: bool) -> void:
	for si in 17:   # the worker's own place, or a step or two from it
		var s := p if si == 0 else p + _dir((si - 1) * TAU / 8.0) * (0.22 if si <= 8 else 0.42)
		if si > 0 and (not _stage_ok(s, u) or _seg_dist(s, at - _dir(face) * REAR, at + _dir(face) * FORE) < 0.33):
			continue
		for k in 16:
			var a := k * TAU / 16.0
			var d := _dir(a)
			var w := a + rot   # that direction on the map
			for sg: float in ([1.0] if on else [1.0, -1.0]):
				var q := s + d * (FRONT if on else FLANK)
				var f := a + PI if on else a + sg * PI * 0.5
				if not on:
					q -= _dir(f) * (0.115 if what != "pen_wash" else -0.1)   # at its shoulder (with the bucket: at its back, clear of its horns)
				if not fits(q, f, not on):
					continue
				var crowd := false
				for o in _crew:
					if o != u and _seg_dist(_spot_of(o), q - _dir(f) * REAR, q + _dir(f) * FORE) < CLEAR + 0.04:
						crowd = true
				if crowd and strict:
					continue
				# (the camera looks down from the south-east.) Face to face they are seen from the side, the worker's face
				# a little to the camera; at its flank the worker stands behind its back and a little to one side, seen
				# over it with their hands on it, and it looks out toward the camera
				var view := absf(wrapf(w - PI * 0.25, -PI, PI))
				var score := cos(view - 0.98) if on else cos(view - (1.3 if what != "pen_wash" else 1.6)) + 0.35 * cos(f + rot - PI * 0.25)
				if on and view > 2.2:   # (the worker's back would hide where hand and muzzle meet)
					score -= 0.6 * (view - 2.2)
				# (and it should be there while the beat lasts: the turn out, the way, the turn in)
				var way := q - at
				var out := absf(wrapf(atan2(way.x, way.y) - face, -PI, PI)) if way.length() > 0.08 else 0.0
				var into := absf(wrapf(f - (atan2(way.x, way.y) if way.length() > 0.08 else face), -PI, PI))
				score -= 0.5 * s.distance_to(p) + 0.05 * (way.length() / BRISK + (out + into) / TURN_BRISK)
				if q.x < 1.3 and q.y < 1.08:   # (under the roof little is seen of it)
					score -= 0.6
				if q.distance_to(ModelsPen.WALLOW) < float(ModelsPen.WALLOW_R[b.lvl]) + 0.12:
					score -= 0.5
				if _hidden(s) or _hidden(s.lerp(q, 0.35 if on else 0.6)):   # (a gate post stands before them)
					score -= 0.45
				for o in _crew:   # (a workmate does)
					if o != u:
						var c := _spot_of(o)
						score -= (0.3 if _before(c, s) else 0.0) + (0.3 if _before(c, s.lerp(q, 0.5)) else 0.0) + (0.2 if _before(c, q) else 0.0)
				cands.append([score, q, f, sg, s])

## May a worker be seen to stand there for a beat with it? (In the open yard, out of the mud, not where a workmate is.)
func _stage_ok(s: Vector2, u: Agents.Unit) -> bool:
	if not room(s, 0.14) or s.distance_to(ModelsPen.WALLOW) < float(ModelsPen.WALLOW_R[b.lvl]) + 0.1 or (s.x < 1.3 and s.y < 1.05):
		return false
	for o in _crew:
		if o != u and _spot_of(o).distance_to(s) < 0.3:
			return false
	return true

## Does a post of the gate stand between that place and the camera? (From the second level the gate has posts and a beam.)
func _hidden(p: Vector2) -> bool:
	if b.lvl < 2:
		return false
	var c := _dir(PI * 0.25 - b.node.rotation.y)   # toward the camera, in the yard's own frame
	for gx: float in [0.72, 1.28]:
		var d := Vector2(gx, 1.9) - p
		var along := d.dot(c)
		if along > 0.0 and along < 1.3 and absf(d.x * c.y - d.y * c.x) < 0.12:
			return true
	return false

## Somebody at c stands between the place p and the camera.
func _before(c: Vector2, p: Vector2) -> bool:
	var cam := _dir(PI * 0.25 - b.node.rotation.y)
	var d := c - p
	return d.dot(cam) > 0.05 and d.dot(cam) < 1.2 and absf(d.x * cam.y - d.y * cam.x) < 0.22

func _route_len(q: Vector2, round: Array[Vector3] = []) -> float:
	var r := _route(q, round)
	if r.is_empty():
		return 0.0 if at.distance_to(q) < 0.05 else 1e9
	var n := _start().distance_to(r[0])
	for k in range(1, r.size()):
		n += r[k - 1].distance_to(r[k])
	return n

static func _seg_dist(p: Vector2, a: Vector2, c: Vector2) -> float:
	var ab := c - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return p.distance_to(a + ab * t)

## The two part: the worker to the next beat, the animal to itself for a while.
func _part() -> void:
	if partner != null and is_instance_valid(partner.node):
		Chars.set_cue(partner.node, Vector3.ZERO)
		(partner.node.get_meta(&"rig") as Anim.Rig).cue2 = Vector3.ZERO
	var was := partner != null
	if DBG and was:
		print("PEN %.0f: parts from %s (with them %.2f, early %s, %.2f from its place)" % [clock, scene, here, early, at.distance_to(_stand_at)])
	if was and is_instance_valid(partner.node):   # seen a step from their place still: back with the first steps they take
		var off := (_world(shown_at(partner)) - partner.pos) if not early else Vector2.ZERO
		if off.length() > 0.02:
			_staged.append([partner, off, 1.0, partner.pos, clock])
	partner = null
	scene = ""
	here = 0.0
	stage_k = 0.0
	stage_from = Vector2.ZERO
	lead_t = 0.0
	lead_w = 0.0
	lead_pts.clear()
	early = false
	if rope != null:
		rope.visible = false
	if was:
		own_until = clock + _rng.randf_range(12.0, 24.0)
		if doing == "scene":
			path.clear()
			turning = false
			want = ""
			doing = "stand"
			wait = _rng.randf_range(2.5, 4.5)
		rig.lean_to = 0.0

## The round the two take: it walks a ring and comes to stand again where it set out, the worker at its shoulder with
## the nose rope in hand. As wide a ring as the beat gives time for and the yard gives room to both; about the worker
## if that can be (they turn nearly on the spot), else the other way round, the worker on the outside.
func _plan_lead() -> void:
	lead_pts.clear()
	lead_t = 0.0
	if partner == null or early or partner.walking or stepping():   # (first they walk up to it: then the two set out)
		return
	var ring := _ring(at, face, side, partner.bt, _standing(partner))
	if ring.is_empty():   # (no room or no time: they stand, the rope slack)
		return
	lead_pts = ring[0]
	lead_speed = ring[1]
	lead_t = float(ring[2])
	path = lead_pts.duplicate()
	face_to = _stand_face
	turning = false
	done["led"] = int(done.get("led", 0)) + 1

## A ring from a place, facing a way, with somebody at its shoulder on a side, for so many seconds: [the points of it,
## the speed it is walked at, the seconds it takes], or nothing if there is none with room for the two all the way round.
## (If the beat is over before they are round, the worker lets go and walks back to their place: _part.)
func _ring(from: Vector2, facing: float, sd: float, secs: float, others: Array[Vector3] = []) -> Array:
	var f := _dir(facing)
	const N := 24
	if secs < 4.0:
		return []
	for inner: bool in [true, false]:
		var speed := LEAD_SPEED if inner else 0.17
		var widest := clampf((secs - 1.6) * speed * 0.8 / TAU, 0.15, LEAD_R)   # (it slows a little at every bend)
		for r: float in [widest, 0.22, 0.18, 0.15]:
			if r > widest + 0.0001 or r < 0.15:
				continue
			var to_c := Vector2(f.y, -f.x) * (sd if inner else -sd)
			var c := from + to_c * r
			var a := atan2(-to_c.y, -to_c.x)   # (where it is on the ring)
			var sgn := 1.0 if Vector2(-sin(a), cos(a)).dot(f) > 0.0 else -1.0
			var pts: Array[Vector2] = []
			for k in N:
				var a2 := a + sgn * TAU * (k + 1) / N
				var q := c + Vector2(cos(a2), sin(a2)) * r
				var t := Vector2(-sin(a2), cos(a2)) * sgn
				var w := q + t * 0.14 + Vector2(t.y, -t.x) * (FLANK * sd)   # (the worker, at its shoulder there)
				var free := room(q, WALK_R + 0.02) and room(w, 0.07) and w.distance_to(ModelsPen.WALLOW) > float(ModelsPen.WALLOW_R[b.lvl]) + 0.03
				for o in others:
					if Vector2(o.x, o.y).distance_to(q) < o.z + 0.04 or Vector2(o.x, o.y).distance_to(w) < 0.2:
						free = false
				if not free:
					break
				pts.append(q)
			if pts.size() == N:
				pts[N - 1] = from
				return [pts, speed, TAU * r / (speed * 0.8) + 0.6]
	return []

## With a worker: how it holds itself, and how much it is "there" for them.
func _scene_manner(dt: float) -> void:
	var there := path.is_empty() and not turning and backing <= 0.0 and at.distance_to(_stand_at) < 0.06
	if partner != null and not partner.walking and not early:
		stage_k = move_toward(stage_k, 1.0, dt * 0.3 / maxf((_world(stage) - partner.pos).distance_to(stage_from), 0.05))
	here = move_toward(here, 1.0 if there or _leading() else 0.0, dt * 1.6)
	rig.mouth = ""
	rig.lean_to = 0.0
	rig.reach_to = 0.0
	rig.yaw_to = 0.0
	rig.nod_to = 0.0
	lead_w = move_toward(lead_w, 1.0 if scene == "pen_lead" and not lead_pts.is_empty() else 0.0, dt * 1.6)   # (at its shoulder from then on)
	if scene == "pen_lead":
		lead_t -= dt
		if there and lead_pts.is_empty() and partner != null and partner.bt > 4.0 and here > 0.9:
			_plan_lead()
		rig.nod_to = 0.06
		rig.yaw_to = side * 0.2 * (1.0 - clampf(going * 8.0, 0.0, 1.0))
		return
	if not there:
		return
	match scene:
		"pen_wait":   # the worker has a moment to themselves: it looks round at them
			rig.yaw_to = 0.0 if head_on else side * 0.4
			rig.nod_to = 0.04
		"pen_feed":   # it takes the grass from the hand
			rig.mouth = "tug"
			rig.nod_to = 0.12
			rig.reach_to = 0.5
		"pen_rest":   # its head down to the one who squats there, and a nudge
			var push := Anim.hill(fposmod(clock / 3.4, 1.0), 0.1, 0.3, 0.42, 0.7)
			rig.nod_to = 0.42 - 0.1 * push
			rig.reach_to = 0.35 + 0.6 * push
		"pen_pat":
			if head_on:   # the brow pushed into the hand
				var push := Anim.hill(fposmod(clock / 2.6, 1.0), 0.1, 0.35, 0.5, 0.8)
				rig.nod_to = 0.14
				rig.reach_to = 0.2 + 0.5 * push
			else:   # the neck stroked: it turns its head to them and leans their way
				var nudge := Anim.hill(fposmod(clock / 4.2, 1.0), 0.3, 0.5, 0.62, 0.85)
				rig.yaw_to = side * (0.5 + 0.45 * nudge)
				rig.nod_to = 0.05 + 0.1 * nudge
				rig.lean_to = side * 0.05
		"pen_wash":   # it stands square, lets the water run, leans into the brush
			var rub := smoothstep(0.42, 0.55, fposmod(_partner_k() / 6.0, 1.0))
			rig.lean_to = side * 0.07 * rub
			rig.nod_to = 0.22 - 0.14 * rub            # (its head low and turned a little from them: its horns out of their way)
			rig.yaw_to = side * (-0.32 + 0.3 * rub)
			rig.reach_to = 0.3 * rub

## Seconds the worker has been at the present animation (their own clock: the two keep time).
func _partner_k() -> float:
	if partner == null or not is_instance_valid(partner.node):
		return clock
	var r: Anim.Rig = partner.node.get_meta(&"rig")
	return maxf(0.0, partner.at - r.t0) if r != null else clock

## The point of the animal the worker's hand goes to, in the frame of the root.
func touch() -> Vector3:
	var t := rig.root.transform   # (the body is drawn at its size)
	match scene:
		"pen_feed", "pen_rest":
			return t * rig.head_point(Rig.MUZZLE + Vector3(0, 0.0, 0.03))
		"pen_pat":
			if head_on:
				return t * rig.head_point(Rig.BROW)
			return t * rig.body_point(Vector3(side * 0.075, 0.365, 0.17))
		"pen_lead":
			return t * rig.body_point(Vector3(side * 0.085, 0.36, 0.13))
	return t * rig.body_point(Vector3(side * 0.08, 0.37, -0.1))   # its back, on their side

## Where the one who leads it walks: at its shoulder, on their side of it.
func _shoulder() -> Vector2:
	return at + _dir(face) * 0.14 + Vector2(_dir(face).y, -_dir(face).x) * (FLANK * side)

## The two are on their round of the yard.
func _leading() -> bool:
	return scene == "pen_lead" and not lead_pts.is_empty() and (lead_t > 0.0 or not path.is_empty() or turning)

func _lead_k() -> float:
	return smoothstep(0.0, 1.0, clampf(here, 0.0, 1.0)) * smoothstep(0.0, 1.0, lead_w)

## Shows the worker with it: their hands where the animal is, and, on the round of the yard, themselves at its shoulder
## (only what is seen of them: where they are counted to be does not change).
func _show_partner(dt: float) -> void:
	_show_staged(dt)
	if partner == null or early or not is_instance_valid(partner.node) or Agents.HEADLESS:
		_keep_clear()
		return
	var n := partner.node
	var to_stage := _world(stage) - partner.pos
	var seen := _world(shown_at(partner))   # where they are seen, on the map: at the place for the beat, at its shoulder, clear of it
	n.position += Vector3(seen.x - partner.pos.x, 0.0, seen.y - partner.pos.y)
	var turn_to := Vector2.ZERO
	if stepping():
		turn_to = to_stage - stage_from
	elif lead_w <= 0.0:
		var d := _world(at) - seen
		turn_to = _world(_stand_at + _dir(_stand_face) * (REACH if head_on else 0.115)) - seen   # (waiting: to where it will stand)
		if here > 0.3 and d.length() > 0.05:
			turn_to = _world(at + _dir(face) * (REACH if head_on else (0.115 if scene != "pen_wash" else -0.1))) - seen
	if turn_to.length() > 0.03:
		if partner == guest:   # (Walk turns them its own way: seen as the beat wants them)
			_g_ang = lerp_angle(_g_ang, atan2(turn_to.x, turn_to.y), 1.0 - exp(-dt * 9.0))
			n.rotation.y = _g_ang
		else:
			partner.face = turn_to.normalized()
			if stepping():
				n.rotation.y = lerp_angle(n.rotation.y, atan2(turn_to.x, turn_to.y), 1.0 - exp(-dt * 10.0))
	if lead_w > 0.0:   # at its shoulder, going the way it goes
		n.rotation.y = lerp_angle(n.rotation.y, face + b.node.rotation.y, _lead_k())
	var cue := n.global_transform.affine_inverse() * (global_transform * touch())
	Chars.set_cue(n, cue)
	(n.get_meta(&"rig") as Anim.Rig).cue2 = Vector3(here, side, going)
	if scene == "pen_lead" and here > 0.2:
		_show_rope(n)
	_keep_clear()

## Workers who stood a step from their place for a beat with it are seen to walk back to it (or, if they walk on to
## something else, to go from where they stood).
func _show_staged(dt: float) -> void:
	_back.clear()
	for k in range(_staged.size() - 1, -1, -1):
		var e: Array = _staged[k]
		var u: Agents.Unit = e[0]
		if not is_instance_valid(u.node) or u.dead:
			_staged.remove_at(k)
			continue
		var off: Vector2 = e[1]
		var back := false
		if u.pos.distance_to(e[3]) > 0.02:   # they walk on: back to themselves with the first steps
			e[2] = float(e[2]) - dt * 1.4
		elif clock - float(e[4]) > 0.5:      # they stay: the step back, at a walk
			e[2] = float(e[2]) - dt * 0.3 / maxf(off.length(), 0.05)
			back = true
		if float(e[2]) <= 0.0:
			_staged.remove_at(k)
			continue
		if back:
			_back[u] = true
		if not Agents.HEADLESS:
			var k2 := float(e[2])
			var shown_off := off * (k2 if back else smoothstep(0.0, 1.0, k2))
			u.node.position += Vector3(shown_off.x, 0.0, shown_off.y)
			if back and off.length() > 0.03:
				u.node.rotation.y = lerp_angle(u.node.rotation.y, atan2(-off.x, -off.y), 1.0 - exp(-dt * 10.0))

## The nose rope from its ring to the worker's hand.
func _show_rope(n: Node3D) -> void:
	if rope == null:
		rope = MeshInstance3D.new()
		var m := MB.new()
		m.cyl(0.004, 0.004, 1.0, 0, 0, 0, Models.W_ROPE, MB.ROPE, 4, Vector3(PI * 0.5, 0, 0))
		rope.mesh = m.build()
		rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(rope)
	var a := rig.root.transform * rig.head_point(Rig.MUZZLE + Vector3(0, -0.01, -0.01))
	var hand := global_transform.affine_inverse() * (n.global_transform * Vector3(0.1 * side, 0.2, 0.1))
	var d := hand - a
	rope.visible = d.length() > 0.02
	if rope.visible:
		rope.transform = Transform3D(Basis.looking_at(-d.normalized(), Vector3.UP) * Basis.from_scale(Vector3(1, 1, d.length())), a)

## Where somebody is shown: where they are seen, or, if that is where it stands or lies, round its side.
func shown_at(u: Agents.Unit) -> Vector2:
	var p := seen_of(u)
	var f := _dir(face)
	var a := at - f * REAR
	var ab := f * ((FORE if rig.down < 0.5 else 0.41) + REAR)
	var on := a + ab * clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	var off := p - on
	if off.length() < CLEAR:
		p = on + (off.normalized() if off.length() > 0.001 else Vector2(f.y, -f.x)) * CLEAR
	if u == partner and not early and lead_w > 0.0:
		return p.lerp(_shoulder(), _lead_k())   # (led: at its shoulder, going the way it goes)
	return p

## Nobody is seen to walk through it: who crosses where it stands or lies is shown going round its side.
func _keep_clear() -> void:
	if Agents.HEADLESS or not rig.root.visible:
		return
	for u in _near:
		if (u == partner and not early and not u.walking) or not is_instance_valid(u.node) or not u.node.visible:
			continue
		var q := shown_at(u)
		var p := seen_of(u)
		if q.distance_to(p) > 0.0005:   # (seen_of: a step for a beat with it is in their place already, _show_staged)
			var w := _world(q) - _world(p)
			u.node.position += Vector3(w.x, 0.0, w.y)
