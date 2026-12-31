class_name AnimsTemple
extends RefCounted
## How they move on the road to the temple and at the walk over the embers (temple_road.gd, ember_walk.gd). All of it is
## led by the clock of the story: cue.x seconds of the beat, cue2 the point the hands go to, in the figure's own space.
## Under the frame and with the pot on the head the load stays where it is, whatever the feet and the hands do.

const J := Anim.J
const L := Anim.L
const R := Anim.R
const BOTH := Anim.BOTH
const ROOT := Anim.ROOT
const CHEST := Anim.CHEST
const HEAD := Anim.HEAD
const TINY := 0.001

const HOLD := Vector3(0.105, 0.2, 0.07)        # where the rope runs through the hands of one who pulls (on the left; else mirrored)
const NUT_UP := 1.7                            # it is held high ...
const NUT_HIT := 2.35                          # ... and breaks on the stone
const FRAME := Vector3(0.212, 0.372, 0.055)    # a hand on the frame of the kavadi
const RAKE := Vector3(-0.055, 0.215, 0.05)     # the hind hand on the handle of the rake
const LAMP_DOWN := 1.4                         # the second at which a lamp stands on the ground

static func install() -> void:
	Anim.register_item("road_flowers", ModelsTemple.mesh.bind("flower_pot"), "head")
	Anim.register_item("road_nut", ModelsStage.mesh.bind("coconut"), "both")
	Anim.register("road_pull", {"fn": _pull, "len": 1.3, "stride": 0.17, "rate_max": 1.6, "pace": 0.27, "face": "happy"})
	Anim.register("road_bear", {"fn": _bear, "len": 5.0, "items": {"shoulder": "kavadi"}, "face": "calm"})
	Anim.register("road_pot", {"fn": _pot, "len": 5.0, "items": {"head": "paal_kudam"}, "face": "calm"})
	Anim.register("road_drink", {"fn": _drink, "len": 5.0, "face": "calm"})
	Anim.register("road_wash", {"fn": _wash, "len": 4.0, "items": {"both": "tm_brass", "prop2": "tm_stream"}, "face": "calm"})
	Anim.register("road_nut", {"fn": _nut, "len": 6.0, "items": {"both": "road_nut"}, "face": "focus"})
	Anim.register("road_lower", {"fn": _lower, "len": 4.0, "face": "calm"})
	Anim.register("road_rake", {"fn": _rake, "len": 2.4, "face": "focus"})
	Anim.register("road_hush", {"fn": _hush, "len": 4.0, "face": "calm"})
	Anim.register("road_arm", {"fn": _arm, "len": 4.0, "face": "happy"})
	Anim.register("road_set", {"fn": _set_lamp, "len": 3.0, "items": {"r": "tm_lamp_hand"}, "face": "calm"})

## On the rope: both hands on it at one side, leaning into it while it goes, upright and at ease when it stands.
## cue.y: which side the rope is on (1 left, -1 right).
static func _pull(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var s := -1.0 if r.cue.y < 0.0 else 1.0
	var go := clampf(r.vel / 0.12, 0.0, 1.0)
	var a := AnimsFest._tread(p, r, 0.05, 0.024, 0.62)
	var w := sin(a)
	p[J.HIPS] = Vector3(w * 0.008, -0.008 * go - 0.004 * cos(a * 2.0) * go, 0.0)
	p[J.HIPR] = Vector3(0.12 * go, -cos(a) * 0.07 * go, w * 0.03 * go)
	p[J.CHEST] = Vector3(0.16 * go + 0.02 * sin(t * 1.4) * (1.0 - go), s * 0.2, -w * 0.04 * go)
	p[J.HEAD] = Vector3(-0.2 * go, -s * 0.16 + 0.12 * sin(t * 0.5 + r.rnd(2) * 6.0) * (1.0 - go), 0)
	var near := R if s < 0.0 else L
	Anim.hand(p, near, Vector3(HOLD.x * s, HOLD.y, HOLD.z - 0.045), ROOT, 0.5)
	Anim.hand(p, 1 - near, Vector3(HOLD.x * s * 0.9, HOLD.y + 0.004, HOLD.z + 0.07), ROOT, 0.35)
	p[J.HND_L].z = 0.4 * s
	p[J.HND_R].z = 0.4 * s
	p[J.EXPR].x = 1.0

## One foot is held out under the water, then the other (w: 1 the left, -1 the right).
static func _foot_out(p: PackedVector3Array, r: Anim.Rig, w: float, t: float) -> void:
	var a := clampf(absf(w), 0.0, 1.0)
	var s := signf(w)
	p[J.HIPS].x -= 0.016 * w
	p[J.HIPR].z -= 0.03 * w
	p[J.CHEST].z += 0.045 * w
	var f := Vector3(-0.004 * s, 0.017 + 0.003 * sin(t * 5.0), 0.038 if not r.skirt else 0.026) * a
	if s > 0.0:
		p[J.FOOT_L] = f
		p[J.LEG_L] = Vector3(-0.12 * a, 0.15, 0.1)
	else:
		p[J.FOOT_R] = f
		p[J.LEG_R] = Vector3(-0.12 * a, 0.15, 0.1)

static func _frame(p: PackedVector3Array, t: float) -> void:   # the kavadi on both shoulders, as in AnimsFest._kavadi_walk
	p[J.LOAD_P] = Vector3(0.118, -0.02 + 0.002 * sin(t * 1.6), -0.004)
	p[J.LOAD_R] = Vector3(0.012 * sin(t * 1.1), 0, 0.02 * sin(t * 0.8))

## Standing under the kavadi. cue.y: the foot held out (see above).
static func _bear(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t * 0.8)
	_foot_out(p, r, r.cue.y, t)
	_frame(p, t)
	Anim.hand(p, L, FRAME, CHEST, 0.15)
	Anim.hand(p, R, Vector3(-FRAME.x, FRAME.y, FRAME.z), CHEST, 0.15)
	p[J.HEAD] = Vector3(0.05, 0.05 * sin(t * 0.6), 0)
	p[J.FACE].x = 0.3 + 0.3 * absf(r.cue.y)
	p[J.EXPR].x = 1.0

static func _pot_hand(p: PackedVector3Array, r: Anim.Rig, side: int) -> void:
	Anim.hand(p, side, Vector3(0.16 if side == L else -0.16, 0.5, 0.035), HEAD, 0.35)
	p[J.LOAD_R] = Vector3(-(p[J.CHEST].x + p[J.HIPR].x), 0, -(p[J.CHEST].z + p[J.HIPR].z))

## Standing with the pot on the head. cue.y: the foot held out.
static func _pot(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t * 0.8)
	_foot_out(p, r, r.cue.y, t)
	_pot_hand(p, r, BOTH if r.seed % 3 == 2 else (R if r.seed % 2 == 0 else L))
	if r.seed % 3 == 2:
		Anim.hand(p, BOTH, Vector3(0.158, 0.5, 0.03), HEAD, 0.35)
	p[J.HEAD] = Vector3(0.02, 0.04 * sin(t * 0.6), 0)
	p[J.FACE].x = 0.25 + 0.3 * absf(r.cue.y)
	p[J.EXPR].x = 1.0

## A cup is held out to somebody who carries: one hand comes down for it, the other stays at the load. Told by PassRow
## like "row_pass": cue2 where the cup is, cue.y how much the hand is on it, cue.z how far it is tipped to the mouth.
static func _drink(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t * 0.8)
	var w := clampf(r.cue.y, 0.0, 1.0)
	var tip := maxf(r.cue.z, 0.0)
	var q := r.cue2
	var hand := R if q.x < 0.0 else L
	var frame := r.ids[5] == "kavadi"
	if frame:
		_frame(p, t)
		Anim.hand(p, L, FRAME, CHEST, 0.15)
		Anim.hand(p, R, Vector3(-FRAME.x, FRAME.y, FRAME.z), CHEST, 0.15)
	else:
		_pot_hand(p, r, 1 - hand)
	var rest := Vector3(FRAME.x if hand == L else -FRAME.x, FRAME.y, FRAME.z) if frame else Vector3(0.105 if hand == L else -0.105, 0.17, 0.06)
	Anim.hand(p, hand, rest.lerp(q + Vector3(0.022 if hand == L else -0.022, -0.004, -0.004), w), ROOT, 0.4)
	p[J.CHEST].y = clampf(q.x * 1.2, -0.25, 0.25) * w
	p[J.HEAD] = Vector3(-0.16 * tip, clampf(q.x, -0.2, 0.2) * w * (1.0 - tip), 0)
	p[J.FACE].x = 0.2 + 0.6 * tip
	p[J.EXPR].x = 3.0 if tip > 0.45 else 1.0

## Down on the heels before somebody who walks, a brass pot in both hands: water over the feet. cue2: the foot;
## cue.y 0..1: how it runs.
static func _wash(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var c := r.cue.x
	var q := r.cue2
	var down := smoothstep(0.0, 0.8, c)
	var flow := clampf(r.cue.y, 0.0, 1.0)
	AnimsTamil._haunch(p, r, down)
	var far := minf(q.z - 0.075, 0.215)
	var h := Vector3(0, 0.2, 0.13).lerp(Vector3(clampf(q.x, -0.07, 0.07), 0.165 + 0.004 * sin(t * 2.0), far), down)
	AnimsTamil._reach_for(p, h, 0.0, 0.0, 0.55)
	Anim.hand(p, R, h + Vector3(-0.066, -0.005, -0.01), ROOT, 0.5)
	Anim.hand(p, L, h + Vector3(0.066, -0.005, -0.01), ROOT, 0.5)
	p[J.LOAD_R] = Vector3((0.25 + 0.95 * flow) * down - p[J.CHEST].x - p[J.HIPR].x, 0, 0)
	p[J.HEAD].x += 0.14 * down
	var lip := h + Vector3(0, 0.03, 0.06)
	var on := q + Vector3(0, 0.02, 0)
	p[J.PROP2_P] = Vector3(lip.x, lip.y, minf(lip.z, on.z))
	var way := on - p[J.PROP2_P]
	p[J.PROP2_R] = Vector3(atan2(-way.z, -way.y), 0, 0)
	p[J.PROP2_S] = Vector3(1.1, maxf(way.length(), 0.01), 1.1) if flow > 0.05 and down > 0.9 else Vector3.ONE * TINY
	p[J.FACE].x = 0.35
	p[J.EXPR].x = 1.0

## A coconut lifted high in both hands and thrown down on the stone (cue2). It leaves the hands a little before it breaks.
static func _nut(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var c := r.cue.x
	var up := Anim.hill(c, 0.3, 1.2, NUT_UP + 0.25, NUT_HIT)
	var down := Anim.hill(c, NUT_UP + 0.25, NUT_HIT, NUT_HIT + 0.4, NUT_HIT + 1.4)
	p[J.HIPS] = Vector3(0, 0.004 * up - 0.03 * down, -0.02 * down)
	p[J.HIPR].x = 0.2 * down
	p[J.CHEST].x = -0.13 * up + 0.46 * down
	p[J.HEAD].x = -0.12 * up - 0.12 * down
	p[J.LEG_L].x = 0.35 * up
	p[J.LEG_R].x = 0.35 * up
	Anim.hand(p, BOTH, Vector3(0.045, 0.21, 0.12).lerp(Vector3(0.047, 0.57, 0.06), up).lerp(Vector3(0.05, 0.14, 0.2), down), CHEST, 0.3)
	r.show("both", "road_nut" if c < NUT_LEAVES else "")
	p[J.FACE].x = 0.7 * Anim.hill(c, 0.6, 1.1, 1.5, 1.8)

const NUT_LEAVES := NUT_HIT - 0.16

## The kavadi is lifted off over the head and set down in front: both hands at its frame (cue2: its middle; cue.y: how
## much they hold it).
static func _lower(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var w := clampf(r.cue.y, 0.0, 1.0)
	var q := r.cue2
	var low := clampf((0.25 - q.y) / 0.25, 0.0, 1.0) * w
	p[J.HIPS] += Vector3(0, -0.05 * low, -0.045 * low)
	p[J.HIPR].x = 0.36 * low
	p[J.CHEST].x = 0.5 * low
	p[J.HEAD].x = 0.12 * low
	for s: float in [-1.0, 1.0]:
		var on := Vector3(q.x + s * 0.19, minf(q.y + 0.06 + 0.05 * low, 0.5), q.z - 0.02)
		Anim.reach(p, R if s < 0.0 else L, on, w, ROOT, 0.3)
	p[J.FACE].x = 0.3
	p[J.EXPR].x = 1.0

## A long rake drawn through the embers. cue2: where its head is.
static func _rake(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var q := r.cue2
	var far := clampf((q.z - 0.55) / 0.6, 0.0, 1.0)
	p[J.HIPS] = Vector3(0, -0.012, 0.02 * far)
	p[J.FOOT_L] = Vector3(0, 0, 0.045)
	p[J.FOOT_R] = Vector3(0, 0, -0.03)
	p[J.HIPR] = Vector3(0.12 + 0.1 * far, -0.12, 0)
	p[J.CHEST] = Vector3(0.14 + 0.16 * far, -0.1 + clampf(q.x * 0.5, -0.2, 0.2), 0)
	p[J.HEAD] = Vector3(-0.08, 0.1, 0)
	Anim.hand(p, R, RAKE, ROOT, 0.6)
	Anim.hand(p, L, rake_hand(q), ROOT, 0.5)
	p[J.FACE].x = 0.2 + 0.1 * sin(t * 0.8)

static func rake_hand(q: Vector3) -> Vector3:   # the fore hand on the handle
	return RAKE + (q - RAKE).normalized() * 0.15

## Looking on while one of them is on the embers. cue.y 1: the breath is held, the hands are together at the chin, nobody
## stirs. 0: it is let out; the shoulders come down, a smile.
static func _hush(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var still := clampf(r.cue.y, 0.0, 1.0)
	AnimsCore._stand(p, t * (0.75 if still < 0.5 else 0.12))
	var y := lerpf(0.215, 0.288, still)
	var z := lerpf(0.115, 0.135, still)
	p[J.CHEST].x += 0.09 * still - 0.03 * (1.0 - still)
	p[J.HEAD] = Vector3(-0.05 * still + 0.03 * (1.0 - still), 0, 0)
	p[J.HIPS].y += 0.004 * still
	match r.seed % 3:
		0:
			Anim.hand(p, BOTH, Vector3(0.0165, y, z), CHEST, 0.85)
			Anim.palm(p, BOTH, Vector3(-0.5, 0, 0))
		1:   # one hand in the other
			Anim.hand(p, R, Vector3(-0.012, y - 0.02, z), CHEST, 0.6)
			Anim.hand(p, L, Vector3(0.014, y - 0.03, z + 0.004), CHEST, 0.6)
		_:   # a hand on the heart, the other held by its wrist
			Anim.hand(p, R, Vector3(0.012, y - 0.012, z - 0.02), CHEST, 0.45)
			Anim.hand(p, L, Vector3(0.05, 0.2, 0.115), CHEST, 0.5)
	p[J.FACE] = Vector3(0.05 * still + 0.3 * (1.0 - still), 0.12 * still, 0.35 * still)
	p[J.EXPR].x = 0.0 if still > 0.5 else 1.0

## Somebody's arm is taken in both hands (cue2) as they step off the embers. cue.y: how firmly.
static func _arm(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var w := clampf(r.cue.y, 0.0, 1.0)
	var q := Vector3(0, 0.2, 0.12).lerp(r.cue2, w)
	AnimsTamil._reach_for(p, q, 0.0, 0.0, 0.5 * w)
	Anim.hand(p, R, q + Vector3(-0.024, -0.012, 0), ROOT, 0.5)
	Anim.hand(p, L, q + Vector3(0.024, 0.014, 0), ROOT, 0.5)
	p[J.EXPR].x = 1.0

## A lamp set down on the ground (cue2) from the right hand, a hand cupped round its flame.
static func _set_lamp(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var c := r.cue.x
	var w := Anim.hill(c, 0.2, LAMP_DOWN - 0.1, LAMP_DOWN + 0.3, LAMP_DOWN + 1.2)
	AnimsTamil._haunch(p, r, w)
	var h := Vector3(-0.05, 0.215, 0.14).lerp(r.cue2 + Vector3(0, 0.03, 0), w)
	AnimsTamil._reach_for(p, h, -1.0, 0.0, 0.9 * w)
	Anim.hand(p, R, h, ROOT, 0.45)
	Anim.hand(p, L, h + Vector3(0.07, 0.02, -0.03), ROOT, 0.45)
	p[J.ITEM_R] = Vector3(-(p[J.CHEST].x + p[J.HIPR].x), 0, 0)
	r.show("r", "tm_lamp_hand" if c < LAMP_DOWN else "")
	p[J.FACE].x = 0.3
	p[J.EXPR].x = 1.0
