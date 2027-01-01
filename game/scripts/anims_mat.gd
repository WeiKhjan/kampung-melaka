class_name AnimsMat
extends RefCounted
## The movements of the night of the long mat (long_mat.gd), and `row_pass`, the movement of somebody in a row along
## which a thing goes from hand to hand (PassRow), for whichever feast wants it. All are led from outside: cue2 is the
## point the hands go to, in the figure's own space; what cue.x, y, z mean is said at each. See anim.gd.

const J := Anim.J
const L := Anim.L
const R := Anim.R
const BOTH := Anim.BOTH
const CHEST := Anim.CHEST
const ROOT := Anim.ROOT
const HEAD := Anim.HEAD
const KNEES := 0.086          # how much lower the shoulders are of somebody who kneels or sits
const MALLET := 0.105         # from the hand to the head of the mallet

static func install() -> void:
	Anim.register_item("mat_folded", ModelsMat.mesh.bind("folded"), "both")
	Anim.register_item("mat_tree", ModelsMat.mesh.bind("ranyai"), "both")
	Anim.register("row_pass", {"fn": _row, "len": 5.0, "face": "calm"})
	Anim.register("mat_unroll", {"fn": _unroll, "len": 1.5, "seated": true, "face": "focus"})
	Anim.register("mat_pat", {"fn": _pat, "len": 2.4, "seated": true, "face": "calm"})
	Anim.register("mat_drag", {"fn": _drag, "len": 0.8, "stride": 0.16, "rate_max": 2.6, "pace": 0.3, "face": "focus"})
	Anim.register("mat_dust", {"fn": _dust, "len": 2.0, "face": "happy"})
	Anim.register("mat_fill", {"fn": _fill, "len": 4.0, "seated": true, "face": "focus"})
	Anim.register("mat_knees", {"fn": _knees, "len": 5.0, "seated": true, "face": "calm"})
	Anim.register("mat_pole", {"fn": _pole, "len": 1.2, "stride": 0.17, "rate_max": 1.7, "pace": 0.2, "face": "calm"})
	Anim.register("mat_fold", {"fn": _fold, "len": 1.4, "stride": 0.16, "rate_max": 1.6, "pace": 0.2, "items": {"both": "mat_folded"}, "face": "calm"})
	Anim.register("gawai_gong", {"fn": _gong, "len": 2.6, "items": {"r": "gong_mallet"}, "face": "calm"})
	Anim.register("mat_gong", {"fn": _gong, "len": 2.6, "items": {"r": "gong_mallet"}, "face": "calm"})   # (the same, before midnight and to the dance)
	Anim.register("mat_rise", {"fn": _rise, "len": 3.0, "face": "happy"})
	Anim.register("mat_invite", {"fn": _invite, "len": 3.0, "face": "happy"})
	Anim.register("mat_warm", {"fn": AnimsTamil._warm, "len": 8.0, "face": "happy"})   # (hands held out to a fire, turned, rubbed)
	Anim.register("mat_tumble", {"fn": _tumble, "len": 2.0, "lying": true, "face": "laugh"})

## Bends hips and back so far that the shoulders can reach q. `down`: how much lower the shoulders are than standing.
static func _bend(p: PackedVector3Array, q: Vector3, side: float, down: float, most := 0.95) -> float:
	return AnimsTamil._reach_for(p, q, side, down, most)

## Somebody in a row, on their feet or on any seat. cue2: where the thing is. cue.y 0..1: how much their hands are on
## it. cue.z up to 1: how far it is tipped to the mouth; down to -1: a bow of the head over it. (cue.x stays unread: a
## Staged.Tale counts the seconds of the beat there by itself.) With nothing to hold they
## breathe, shift their weight and follow it with their eyes (Chars.look).
static func _row(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var sits := r.sit >= 0
	var low := KNEES if sits else 0.0
	var w := clampf(r.cue.y, 0.0, 1.0)
	var tip := maxf(r.cue.z, 0.0)
	var bow := maxf(-r.cue.z, 0.0)
	var q := r.cue2
	AnimsCore._stand(p, t * 0.7)
	var a := atan2(q.x, maxf(q.z, 0.05))
	var out := smoothstep(0.09, 0.2, absf(q.x)) * w
	var s := signf(q.x)
	p[J.CHEST] += Vector3(0.05 + 0.02 * sin(t * 1.7), a * 0.42 * out + sin(t * 0.37 + r.rnd(3) * 6.0) * 0.07 * (1.0 - w), -s * 0.3 * out)
	if not sits and q.y < 0.2 and w > 0.0:
		var b := AnimsCustoms._lean_for(q, s if s != 0.0 else -1.0, 0.95) * w
		p[J.HIPS].z -= sin(b) * 0.034
		p[J.HIPR].x += b * 0.42
		p[J.CHEST].x += b * 0.58
	elif sits:
		p[J.CHEST].x += w * clampf((q.z - 0.16) * 2.2 + (0.13 - q.y) * 2.2, 0.0, 0.5)
	# at rest: on the knees, or clasped
	var rl := Vector3(0.075, 0.118, 0.1) if sits else Vector3(0.018, 0.19, 0.112)
	var rr := Vector3(-0.07, 0.122, 0.098) if sits else Vector3(-0.016, 0.197, 0.116)
	if sits and r.skirt and r.female:
		rl = Vector3(0.026, 0.112, 0.115)
		rr = Vector3(-0.022, 0.12, 0.12)
	# on the thing: a hand at either side of it; when it is out to one side the further hand lies under the other arm
	var hl := q + Vector3(0.024, -0.004, -0.004)
	var hr := q + Vector3(-0.024, -0.004, -0.004)
	var under := smoothstep(0.12, 0.19, absf(q.x)) * 0.5
	if s > 0.0:
		hr = hr.lerp(Vector3(0.06, 0.24 - low, 0.1), under)
	else:
		hl = hl.lerp(Vector3(-0.06, 0.24 - low, 0.1), under)
	Anim.hand(p, L, rl.lerp(hl, w), ROOT, 0.35 + 0.15 * w)
	Anim.hand(p, R, rr.lerp(hr, w), ROOT, 0.35 + 0.15 * w)
	p[J.HND_L].z = 0.4 * w
	p[J.HND_R].z = 0.4 * w
	p[J.CHEST].x -= 0.1 * tip
	p[J.HEAD] = Vector3(0.02 * w - 0.2 * tip + 0.16 * bow, a * 0.3 * w, 0.0)
	if tip > 0.45:
		p[J.EXPR].x = 3.0
		p[J.FACE].x = 0.6 * tip

## Kneeling behind a rolled mat and pushing it open, hand over hand. cue2: the middle of the roll; cue.x: seconds;
## cue.y 0..1: how fast it goes; cue.z: +1 she pushes it away, -1 she rolls it up towards her.
static func _unroll(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	Anim.seat(p, Anim.KNEEL)
	var q := r.cue2
	var c := r.cue.x * TAU / 1.15 + r.rnd(4)
	var go := r.cue.y
	var s := sin(c)
	p[J.HIPS] += Vector3(0.008 * s * go, 0.022 + 0.004 * cos(c * 2.0) * go, 0.02)
	p[J.HIPR] = Vector3(0.22, 0.1 * s * go, 0)
	p[J.CHEST] = Vector3(0.62, -0.12 * s * go, 0.03 * sin(t * 1.3))
	p[J.HEAD] = Vector3(-0.42, 0.0, 0.05 * s * go)
	p[J.FOOT_L].z += 0.014 * s * go
	p[J.FOOT_R].z -= 0.014 * s * go
	for side in 2:
		var u := s if side == L else -s
		var x := 0.062 if side == L else -0.058
		var on := Vector3(q.x * 0.5 + x, q.y + 0.022 + maxf(0.0, cos(c) if side == L else -cos(c)) * 0.022 * go, q.z + 0.03 * u * go * (r.cue.z if r.cue.z != 0.0 else 1.0))
		Anim.hand(p, side, on, ROOT, 0.4)
	p[J.HND_L] = Vector3(0.35, 0, 0)
	p[J.HND_R] = Vector3(0.35, 0, 0)

## Kneeling: the edge of one mat laid over the other, smoothed outward with both hands, then patted. cue2: the seam.
static func _pat(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	Anim.seat(p, Anim.KNEEL)
	var c := fposmod(r.cue.x, 2.4)
	var q := r.cue2
	var smooth := Anim.hill(c, 0.0, 0.3, 0.9, 1.2)
	var wide := 0.02 + 0.075 * smoothstep(0.25, 0.95, c) * (1.0 - smoothstep(1.05, 1.3, c))
	var pat := maxf(0.0, sin((c - 1.2) * TAU / 0.5)) * (1.0 - smooth) * float(c > 1.2)
	var pat2 := maxf(0.0, -sin((c - 1.2) * TAU / 0.5)) * (1.0 - smooth) * float(c > 1.2)
	p[J.HIPR].x = 0.25
	p[J.HIPS] += Vector3(0, 0.018, 0.015)
	p[J.CHEST] = Vector3(0.66, 0.05 * sin(t * 1.1), 0)
	p[J.HEAD] = Vector3(-0.2, 0.04 * sin(t * 0.8), 0)
	Anim.hand(p, L, q + Vector3(wide, 0.012 + pat * 0.045, 0.0), ROOT, 0.45)
	Anim.hand(p, R, q + Vector3(-wide, 0.012 + pat2 * 0.045, 0.004), ROOT, 0.45)
	p[J.HND_L] = Vector3(0.5, 0, 0)
	p[J.HND_R] = Vector3(0.5, 0, 0)

## A child at the cord of the great basket. cue.y 0: ahead of it, the cord over the shoulder; 1: going backwards with
## the cord in both hands, leaning back. cue.x: how hard it is.
static func _drag(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var back := r.cue.y > 0.5
	var a := AnimsFest._tread(p, r, -0.05 if back else 0.055, 0.02, 0.62, 0.006)
	r.stride = absf(r.stride)
	var s := sin(a)
	var hard := r.cue.x
	var tug := 0.5 + 0.5 * sin(a * 2.0)
	if back:
		p[J.HIPS] = Vector3(0.006 * s, -0.028 * hard - 0.004, -0.03 * hard)
		p[J.HIPR] = Vector3(-0.2 * hard, 0.06 * s, 0)
		p[J.CHEST] = Vector3(-0.12 * hard - 0.08 * tug * hard, -0.1 * s, 0.05 * s)
		p[J.HEAD] = Vector3(0.12, 0.05 * sin(t * 1.4), 0)
		Anim.hand(p, L, Vector3(0.012, 0.18 + 0.012 * s, 0.15 - 0.02 * tug * hard), ROOT, 0.4)
		Anim.hand(p, R, Vector3(-0.012, 0.18 - 0.012 * s, 0.128 - 0.02 * tug * hard), ROOT, 0.4)
		p[J.EXPR].x = 5.0 if sin(t * 0.9) > 0.2 else 1.0
	else:
		p[J.HIPS] = Vector3(0.006 * s, -0.016 * hard, 0.0)
		p[J.HIPR] = Vector3(0.14 * hard, 0.07 * s, 0)
		p[J.CHEST] = Vector3(0.3 * hard + 0.06 * tug * hard, -0.1 * s, 0.04 * s)
		p[J.HEAD] = Vector3(-0.3 * hard, 0.18 * sin(t * 0.9), 0)
		Anim.hand(p, R, Vector3(-0.07, 0.268, 0.085), CHEST, 0.45)   # over the right shoulder
		Anim.hand(p, L, Vector3(-0.025, 0.225, 0.118), CHEST, 0.4)

## Hands struck and brushed off against each other: that is done with. cue.x: seconds.
static func _dust(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var s := sin(r.cue.x * TAU / 0.52 + r.rnd(2) * 2.0)
	Anim.hand(p, L, Vector3(0.012, 0.235 + 0.03 * s, 0.14), CHEST, 0.5)
	Anim.hand(p, R, Vector3(-0.012, 0.235 - 0.03 * s, 0.144), CHEST, 0.5)
	p[J.HND_L] = Vector3(-0.4 + 0.3 * s, 0, 0)
	p[J.HND_R] = Vector3(-0.4 - 0.3 * s, 0, 0)
	p[J.CHEST] = Vector3(0.08, 0, 0.03 * s)
	p[J.HEAD] = Vector3(0.1, 0.12 * sin(t * 1.3), 0.06 * s)
	p[J.EXPR].x = 5.0

## The elder before the seven plates: the fingertips of the right hand are at cue2 all the time (bowl, plate, bowl,
## plate); cue.x 0..1: how closed they are. The left lies on the knee, and moves aside when the bowl is there.
static func _fill(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	Anim.seat(p, Anim.CROSSED)
	var q := r.cue2
	p[J.CHEST] += Vector3(0.08 + clampf((q.z - 0.1) * 1.9 + (0.08 - q.y) * 1.3, 0.0, 0.42), clampf(q.x * 1.7, -0.5, 0.5), -clampf(q.x * 0.6, -0.16, 0.16))
	p[J.HIPR].x = 0.06
	Anim.hand(p, R, q + Vector3(0, 0.022, -0.02), ROOT, 0.4)
	p[J.HND_R] = Vector3(0.75, 0, 0.12 * sin(t * 2.0) * r.cue.x)
	Anim.hand(p, L, Vector3(0.088, 0.112, 0.085), Anim.HIPS, 0.5)
	p[J.HEAD] = Vector3(-0.1, -0.1 * q.x + 0.05 * sin(t * 0.6), 0.02 * sin(t * 0.9))

## On the floor in the row. cue.x 0: at ease with crossed legs; 1: the knees drawn up to let somebody by, arms round them.
static func _knees(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var w := smoothstep(0.0, 1.0, r.cue.x)
	var lady := r.skirt and r.female
	Anim.seat(p, Anim.SIDE if lady else Anim.CROSSED)
	var side := sin(t * 0.55 + r.rnd(6) * 6.0)
	p[J.CHEST] += Vector3(0.05 + 0.014 * sin(t * 1.8), 0, 0.03 * side)
	p[J.HIPR] = p[J.HIPR].lerp(Vector3(-0.08, 0, 0), w)
	p[J.CHEST] = p[J.CHEST].lerp(Vector3(0.14, 0, 0.02 * side), w)
	p[J.HIPS] = p[J.HIPS].lerp(Vector3(0, -0.083, -0.05), w)
	p[J.FOOT_L] = p[J.FOOT_L].lerp(Vector3(-0.012, 0.0, 0.022), w)
	p[J.FOOT_R] = p[J.FOOT_R].lerp(Vector3(0.012, 0.0, 0.03), w)
	p[J.LEG_L] = p[J.LEG_L].lerp(Vector3(0.0, 0.1, 0.12), w)
	p[J.LEG_R] = p[J.LEG_R].lerp(Vector3(0.0, 0.1, 0.12), w)
	var rl := Vector3(0.028, 0.112, 0.115) if lady else Vector3(0.08, 0.118, 0.09)
	var rr := Vector3(-0.022, 0.12, 0.12) if lady else Vector3(-0.078, 0.12, 0.092)
	Anim.hand(p, L, rl.lerp(Vector3(0.022, 0.118, 0.142), w), ROOT, 0.5)
	Anim.hand(p, R, rr.lerp(Vector3(-0.026, 0.126, 0.138), w), ROOT, 0.5)
	p[J.HEAD] = Vector3(0.03 - 0.12 * w, 0.0, -0.04 * side)
	p[J.EXPR].x = 1.0

## The end of a pole on the right shoulder, a hand on it: the one before and the one behind go in step.
static func _pole(p: PackedVector3Array, r: Anim.Rig, _t: float, k: float) -> void:
	AnimsFest._same_foot(r, k)
	var a := AnimsFest._tread(p, r, 0.048, 0.02, 0.62)
	var s := sin(a)
	p[J.HIPS] = Vector3(0.007 * s, -0.005 - 0.003 * cos(a * 2.0), 0)
	p[J.HIPR] = Vector3(0, -cos(a) * 0.06, 0.03 * s)
	p[J.CHEST] = Vector3(0.05, cos(a) * 0.05, 0.05 - 0.03 * s)
	p[J.HEAD] = Vector3(-0.02, 0.05, 0.05)
	Anim.hand(p, R, Vector3(-0.088, 0.325, 0.062), CHEST, 0.5)
	p[J.HND_R] = Vector3(-0.4, 0, 0)
	Anim.arm(p, L, 0.1 + 0.3 * -cos(a), 0.12, 0.0, 0.25)

## At the head of the walk: the folded cloth on both forearms, small even steps, eyes ahead.
static func _fold(p: PackedVector3Array, r: Anim.Rig, _t: float, k: float) -> void:
	AnimsFest._same_foot(r, k)
	var a := AnimsFest._tread(p, r, 0.044, 0.016, 0.64)
	var s := sin(a)
	p[J.HIPS] = Vector3(0.006 * s, -0.003, 0)
	p[J.HIPR] = Vector3(0, -cos(a) * 0.05, 0.03 * s)
	p[J.CHEST] = Vector3(-0.02, cos(a) * 0.04, -0.03 * s)
	p[J.HEAD] = Vector3(0.04, 0, 0.012 * s)
	Anim.hand(p, BOTH, Vector3(0.06, 0.213, 0.142), CHEST, 0.3)
	p[J.HND_L] = Vector3(0.1, 0, 0.9)
	p[J.HND_R] = Vector3(0.1, 0, -0.9)
	p[J.LOAD_P] = Vector3(0, 0.006, 0.006)

## At the hanging gong. cue2: its boss. cue.x: seconds. cue.z 0: soft and even, every third beat stronger (2.6 s to a
## round); 1: a single stroke, the arm drawn far back, let fall at STROKE, and then the hand held still in the air.
const STROKE := 1.7
const ROUND := 2.6
static func _gong(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t * 0.6)
	var q := r.cue2
	var wind: float
	var hit: float
	var hold := 0.0
	if r.cue.z > 0.5:
		var c := r.cue.x
		wind = smoothstep(0.35, 1.25, c) * (1.0 - smoothstep(STROKE - 0.22, STROKE, c))
		hit = smoothstep(STROKE - 0.2, STROKE, c) * (1.0 - smoothstep(STROKE + 0.06, STROKE + 0.5, c))
		hold = smoothstep(STROKE + 0.1, STROKE + 0.7, c)
		wind *= 1.25
	else:
		var u := fposmod(r.cue.x, ROUND) / ROUND * 3.0
		var n := int(u)
		var f := u - n
		wind = Anim.hill(f, 0.45, 0.8, 0.84, 1.0) * (0.75 if n == 2 else 0.45)
		hit = maxf(1.0 - smoothstep(0.03, 0.3, f), smoothstep(0.88, 1.0, f))
	var way := (q - Vector3(-0.1, q.y, 0.0)).normalized()
	var tip := q - way * (0.018 + 0.05 * (1.0 - hit) + 0.12 * wind + 0.03 * hold) + Vector3(-0.04 * wind, 0.05 * wind + 0.02 * hold, 0)
	var h := tip - way * MALLET * 0.94 + Vector3(0, -0.03, 0)
	Anim.hand(p, R, h, ROOT, 0.45)
	var d := (tip - h).normalized()
	p[J.ITEM_R] = Vector3(acos(clampf(d.y, -1.0, 1.0)), 0, 0)
	p[J.CHEST] += Vector3(0.05, 0.12 * hit - 0.24 * wind + 0.12, 0)
	Anim.hand(p, L, Vector3(0.05, 0.185, 0.105), CHEST, 0.5)
	p[J.HEAD] = Vector3(0.05 + 0.05 * hit, 0.1, 0.0)

## Getting up in the row: both hands brush off the knees, the back straightens, the shoulders settle. cue.x: seconds.
static func _rise(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var c := r.cue.x
	var bow := Anim.hill(c, 0.1, 0.5, 1.6, 2.2)
	var s := sin(c * TAU / 0.45)
	p[J.HIPR].x += 0.34 * bow
	p[J.CHEST].x += 0.5 * bow - 0.08 * smoothstep(2.0, 2.6, c)
	p[J.HIPS].z -= 0.035 * bow
	p[J.HEAD] = Vector3(0.15 * bow - 0.06 * smoothstep(2.0, 2.6, c), 0, 0)
	Anim.hand(p, L, Vector3(0.1, 0.185, 0.05).lerp(Vector3(0.05, 0.135 + 0.02 * s, 0.075), bow), ROOT, 0.6)
	Anim.hand(p, R, Vector3(-0.1, 0.185, 0.05).lerp(Vector3(-0.05, 0.135 - 0.02 * s, 0.075), bow), ROOT, 0.6)
	p[J.EXPR].x = 5.0

## The dance is offered to somebody else: a bow with one hand on the breast, the other held out, open, towards them.
static func _invite(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var c := r.cue.x
	var bow := Anim.hill(c, 0.1, 0.8, 1.5, 2.3)
	var out := smoothstep(0.7, 1.4, c)
	p[J.HIPR].x += 0.2 * bow
	p[J.CHEST].x += 0.34 * bow
	p[J.HIPS].z -= 0.02 * bow
	p[J.HEAD] = Vector3(0.12 * bow, 0, 0.05 * sin(t * 1.5))
	Anim.hand(p, L, Vector3(0.024, 0.255, 0.108), CHEST, 0.45)
	Anim.hand(p, R, Vector3(-0.09, 0.19, 0.05).lerp(Vector3(-0.12, 0.215 + 0.008 * sin(t * 2.4), 0.17), out), CHEST, 0.35)
	p[J.HND_R] = Vector3(0, 0, 1.1 * out)
	p[J.EXPR].x = 5.0

## A child rolled over by the mat as it comes: on its back, over and over about its own length. cue.x: turns so far.
static func _tumble(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	Anim.lie(p, r.cue.x * TAU, 0.075, 0.05)
	var s := sin(t * 9.0)
	Anim.hand(p, L, Vector3(0.05, 0.25, 0.11 + 0.01 * s), CHEST, 0.5)
	Anim.hand(p, R, Vector3(-0.05, 0.25, 0.11 - 0.01 * s), CHEST, 0.5)
	p[J.FOOT_L] = Vector3(0.0, 0.03 + 0.012 * s, 0.03)
	p[J.FOOT_R] = Vector3(0.0, 0.03 - 0.012 * s, 0.03)
	p[J.HEAD] = Vector3(-0.1, 0, 0.1 * s)
	p[J.FACE] = Vector3(0.6, 0.8, 0.5)
	p[J.EXPR].x = 5.0
