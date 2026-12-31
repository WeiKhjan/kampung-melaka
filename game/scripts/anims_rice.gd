class_name AnimsRice
extends RefCounted
## The movements of the harvest feast (rice_home.gd, rice_feast.gd), and those of a file of people who hold on to one
## another (ActMarch). Led from outside: cue2 is the point the hands go to, in the figure's own space; what cue.x, y, z
## mean is said at each. See anim.gd.

const J := Anim.J
const L := Anim.L
const R := Anim.R
const BOTH := Anim.BOTH
const CHEST := Anim.CHEST
const ROOT := Anim.ROOT
const HEAD := Anim.HEAD
const HELD := Vector3(0.052, 0.226, 0.135)     # where the seven are held in the left hand...
const BORNE := Vector3(0.0, 0.236, 0.142)      # ... and between both, on the way (ROOT space: RiceHome puts them there)
const PICKED := Vector3(-0.045, 0.2, 0.13)     # what was picked up, in the right hand

static func install() -> void:
	for id: String in ["knife", "light", "basket", "basket_full"]:
		Anim.register_item("rice_" + id, Later.of("models_rice").mesh.bind(id), "back" if id.begins_with("basket") else "r")
	var walk := {"len": 1.0, "stride": 0.19, "rate_max": 2.2, "pace": 0.27, "face": "calm"}
	Anim.register("line_walk", walk.merged({"fn": _line}))
	Anim.register("line_light", walk.merged({"fn": _line_light, "items": {"r": "rice_light"}}))
	Anim.register("line_bear", walk.merged({"fn": _line_bear}))
	Anim.register("rice_cut", {"fn": _cut, "len": 2.6, "items": {"r": "rice_knife"}, "face": "focus"})
	Anim.register("rice_tie", {"fn": _cut, "len": 2.6, "face": "calm"})
	Anim.register("rice_glean", {"fn": _glean, "len": 3.0, "face": "calm"})
	Anim.register("reap_ears", {"fn": _reap, "len": 9.6, "items": {"r": "rice_knife", "l": "padi_cut"}, "face": "focus"})
	Anim.register("rice_fly", {"fn": _fly, "len": 1.6, "face": "happy"})
	Anim.register("rice_sip", {"fn": _sip, "len": 4.0, "face": "calm"})
	Anim.register("mipulos", {"fn": _mipulos, "len": 4.0, "lying": true, "face": "focus"})
	Anim.register("one_gong", {"fn": _one_gong, "len": 2.0, "items": {"r": "gong_mallet"}, "face": "calm"})

## How the people of a community harvest their rice: ear by ear with the knife in the palm, or with the sickle.
static func harvest_of(comm: String) -> String:
	return "reap_ears" if comm in ["kadazan", "iban"] else "harvest"

## Ear by ear: the left hand steadies the stalks, the right goes to one, closes round it with the knife hidden in the
## palm, and gives the ear to the left. After three of them a look at the ears, a grain rubbed between the fingers, a nod.
static func _reap(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var c := r.ph * 9.6
	var look := Anim.hill(c, 7.1, 7.8, 8.9, 9.6)
	var n := int(c / 2.4)
	var u := c - n * 2.4 if n < 3 else 2.4
	var to := smoothstep(0.1, 0.7, u) * (1.0 - smoothstep(1.15, 1.8, u))
	var snip := Anim.hill(u, 0.75, 0.92, 1.0, 1.2)
	var side := [0.02, -0.035, 0.05, 0.0][n] as float
	AnimsCore._stand(p, _t * 0.6)
	p[J.FOOT_L] = Vector3(0.01, 0, 0.03)
	p[J.FOOT_R] = Vector3(-0.012, 0, -0.022)
	p[J.HIPR].x += 0.12 * (1.0 - look)
	p[J.HIPS] = Vector3(0, -0.012, -0.012 * (1.0 - look))
	p[J.CHEST] += Vector3(0.24 * (1.0 - look) + 0.06 * to, side * 1.6 * to + 0.05 * look, 0)
	p[J.HEAD] = Vector3(0.04 + 0.07 * look + 0.05 * look * sin(clampf(c - 8.2, 0.0, 0.6) * TAU / 0.6), 0.1 * look, 0.1 * look)
	Anim.hand(p, L, Vector3(0.058, 0.196, 0.152).lerp(Vector3(0.035, 0.29, 0.15), look), ROOT, 0.35)
	p[J.ITEM_L] = Vector3(0.12, 0, -0.1 + 0.2 * look)
	var rest := Vector3(-0.02, 0.216, 0.142)
	var ear := Vector3(-0.03 + side, 0.2, 0.225 - 0.02 * snip)
	var rub := Vector3(0.012 + 0.006 * sin(c * 14.0), 0.318, 0.166)
	Anim.hand(p, R, rest.lerp(ear, to).lerp(rub, look), ROOT, 0.4)
	p[J.HND_R] = Vector3(0.35 + 0.35 * snip, 0, -0.25 * to)
	if look > 0.5:
		p[J.EXPR].x = 1.0

# ---------- in file ----------

## A slow, even walk that is a quiet stand when nobody moves.
static func _tread(p: PackedVector3Array, r: Anim.Rig, t: float) -> float:
	var a := AnimsFest._tread(p, r, 0.056, 0.02, 0.6)
	var q := clampf(r.vel / 0.12, 0.0, 1.0)
	var s := sin(a) * q
	var c := cos(a) * q
	var rest := sin(t * 0.55 + r.rnd(4) * 6.0) * (1.0 - q)
	p[J.HIPS] = Vector3(0.009 * s + 0.005 * rest, -0.004 - 0.003 * cos(a * 2.0) * q, 0)
	p[J.HIPR] = Vector3(0.02 * q, -c * 0.06, s * 0.035)
	p[J.CHEST] = Vector3(0.04 + 0.012 * sin(t * 1.7) * (1.0 - q), c * 0.06, -s * 0.05 - 0.02 * rest)
	p[J.HEAD] = Vector3(0.02, 0.05 * sin(t * 0.43 + r.rnd(5) * 6.0), 0.03 * s)
	return c

## In the file: the left hand lies on the shoulder of the one before (cue2: that shoulder; cue.y 0..1: how far it is
## laid on), the right swings a little.
static func _line(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := _tread(p, r, t)
	_hold(p, r)
	Anim.arm(p, R, 0.08 + 0.32 * c, 0.12, 0.0, 0.22)

static func _hold(p: PackedVector3Array, r: Anim.Rig) -> void:
	var w := smoothstep(0.0, 1.0, r.cue.y)
	Anim.arm(p, L, 0.1, 0.12, 0.0, 0.22)
	if w <= 0.001:
		return
	var up := Anim.bump(w, 0.0, 1.0) * 0.05
	p[J.CHEST].y -= 0.2 * w     # the shoulder goes forward with the arm
	p[J.CHEST].x += 0.05 * w
	Anim.reach(p, L, r.cue2 + Vector3(0, 0.012 + up, 0), w, ROOT, 0.2)
	p[J.HND_L] = Vector3(0.45 * w, 0, 0)

static func _line_light(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := _tread(p, r, t)
	_hold(p, r)
	Anim.hand(p, R, Vector3(-0.13, 0.3 + 0.006 * c, 0.12), CHEST, 0.4)
	p[J.ITEM_R] = Vector3(0.12, 0, 0.12)

## At the head: both hands before the breast, on what she bears (cue.z 1) or folded (0).
static func _line_bear(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_tread(p, r, t)
	p[J.CHEST].x *= 0.4
	var w := clampf(r.cue.z, 0.0, 1.0)
	Anim.hand(p, L, Vector3(0.016, 0.205, 0.115).lerp(BORNE + Vector3(0.012, -0.014, 0.0), w), ROOT, 0.45)
	Anim.hand(p, R, Vector3(-0.012, 0.212, 0.118).lerp(BORNE + Vector3(-0.012, 0.004, 0.004), w), ROOT, 0.45)
	p[J.HND_L] = Vector3(0.3, 0, 0)
	p[J.HND_R] = Vector3(0.3, 0, 0)
	p[J.HEAD].x = 0.04

# ---------- at the seven ----------

## Before the seven stalks: the right hand is at cue2, the left holds what has been cut. cue.y 0..1: how far the right
## has gone there from her breast; cue.z 0..1: both hands lifted, she looks up at what she holds.
static func _cut(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t * 0.6)
	var w := clampf(r.cue.y, 0.0, 1.0)
	var up := smoothstep(0.0, 1.0, r.cue.z)
	var q := r.cue2
	var bow := w * clampf((q.z - 0.1) * 1.5 + (0.24 - q.y) * 1.2, 0.0, 0.5) * (1.0 - up)
	p[J.HIPR].x += 0.25 * bow
	p[J.HIPS].z -= 0.03 * bow
	p[J.CHEST] += Vector3(0.06 + 0.6 * bow - 0.08 * up, clampf(q.x, -0.2, 0.2) * w * 0.7, 0)
	p[J.HEAD] = Vector3(0.1 * (1.0 - up) - 0.14 * up, clampf(-q.x * 0.9, -0.2, 0.2) * w, 0)
	var held := HELD.lerp(Vector3(0.012, 0.335, 0.155), up)
	Anim.hand(p, L, held + Vector3(0.004, -0.012, 0), ROOT, 0.4)
	Anim.hand(p, R, Vector3(-0.05, 0.225, 0.125).lerp(q, w).lerp(held + Vector3(-0.022, 0.002, 0.006), up), ROOT, 0.4)
	p[J.HND_R] = Vector3(0.35, 0, -0.3 * w)
	p[J.HND_L] = Vector3(0.2, 0, 0)

## Picking up what has fallen. cue.x: seconds; cue2: where it lies. Down, a hand to it, up again with it at the breast.
const GLEAN := 1.0            # the hand is there
static func _glean(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var c := r.cue.x
	var w := smoothstep(0.1, GLEAN - 0.1, c) * (1.0 - smoothstep(GLEAN + 0.15, GLEAN + 1.0, c))
	var q := r.cue2
	p[J.HIPS] = Vector3(0, -0.045 * w, -0.035 * w)
	p[J.HIPR] = Vector3(0.42 * w, 0, 0)
	p[J.CHEST] += Vector3(0.5 * w, clampf(q.x, -0.2, 0.2) * w, 0)
	p[J.HEAD] = Vector3(0.06 - 0.16 * w, 0, 0)
	p[J.FOOT_R] = Vector3(0, 0, -0.03 * w)
	Anim.hand(p, R, PICKED.lerp(q + Vector3(0, 0.02, 0), w), ROOT, 0.35)
	Anim.hand(p, L, Vector3(0.07, 0.19, 0.075).lerp(Vector3(0.065, 0.125, 0.13), w), ROOT, 0.4)
	p[J.HND_R] = Vector3(0.4 * w, 0, 0)

# ---------- at the gong ----------

## One stroke at a hanging gong, led by the clock of the story. cue2: its boss; cue.x: seconds since the stroke (below
## 0: until it); cue.y 0..1: how far the arm is drawn back; cue.z 1: the left palm is laid flat on the gong and stills it.
const BACK := 0.85            # the arm begins to draw back so long before the stroke, if it is a strong one
static func _one_gong(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t * 0.6)
	var q := r.cue2
	var c := r.cue.x
	var hard := clampf(r.cue.y, 0.0, 1.0)
	var lead := lerpf(0.3, BACK, hard)
	var wind := smoothstep(-lead, -lead * 0.35, c) * (1.0 - smoothstep(-0.16, 0.0, c)) * lerpf(0.4, 1.2, hard)
	var hit := smoothstep(-0.14, 0.0, c) * (1.0 - smoothstep(0.04, lerpf(0.22, 0.5, hard), c))
	var still := smoothstep(0.0, 1.0, r.cue.z)
	var way := (q - Vector3(-0.1, q.y, 0.0)).normalized()
	var tip := q - way * (0.018 + 0.05 * (1.0 - hit) + 0.12 * wind + 0.09 * still) + Vector3(-0.04 * wind, 0.05 * wind - 0.05 * still, 0)
	var h := tip - way * AnimsMat.MALLET * 0.94 + Vector3(0, -0.03, 0)
	Anim.hand(p, R, h, ROOT, 0.45)
	var d := (tip - h).normalized()
	p[J.ITEM_R] = Vector3(acos(clampf(d.y, -1.0, 1.0)), 0, 0)
	p[J.CHEST] += Vector3(0.05 + 0.1 * still, 0.12 * hit - 0.24 * wind + 0.12 - 0.3 * still, 0)
	Anim.hand(p, L, Vector3(0.05, 0.185, 0.105).lerp(q + Vector3(0.03, 0.03, -0.012), still), ROOT, 0.5)
	p[J.HND_L] = Vector3(-1.0 * still, 0, 0)
	p[J.HEAD] = Vector3(0.05 + 0.05 * hit, 0.1, 0.03 * sin(t * 0.8))

# ---------- the dance ----------

## Sumazau, led by the clock of the story, so that rows of dancers open their arms as one. cue.x 0..1: how far the arms
## are open; cue.y: beats of 0.8 s, one small step to each; cue.z 0..1: one hand beside the mouth, for the call.
## Men spread wide and roll their shoulders; women keep their elbows lower and their hands softer.
static func _fly(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var fly := smoothstep(0.0, 1.0, r.cue.x)
	var cry := smoothstep(0.0, 1.0, r.cue.z)
	var a := r.cue.y * PI
	var s := sin(a)
	var man := 0.0 if r.female else 1.0
	var b := 0.5 - 0.5 * cos(a * 2.0)
	p[J.HIPS] = Vector3(s * (0.012 + man * 0.004), -0.007 - b * 0.006 - man * 0.004 + 0.012 * fly, 0)
	p[J.HIPR] = Vector3(0, s * 0.05, s * 0.045)
	p[J.CHEST] = Vector3(0.02 - fly * 0.05 - cry * 0.1, -s * 0.05, -s * (0.07 + fly * 0.05))
	p[J.HEAD] = Vector3(0.03 - fly * 0.05 - cry * 0.22, 0, s * 0.06)
	var hl := maxf(0.0, -s)
	var hr := maxf(0.0, s)
	p[J.FOOT_L] = Vector3(0.002 + man * 0.01, hl * 0.014, 0)
	p[J.LEG_L] = Vector3(maxf(hl * 0.6, 0.45 * fly), 0.15 + man * 0.15, 0.1 + man * 0.12)
	p[J.FOOT_R] = Vector3(-0.002 - man * 0.01, hr * 0.014, 0)
	p[J.LEG_R] = Vector3(maxf(hr * 0.6, 0.45 * fly), 0.15 + man * 0.15, 0.1 + man * 0.12)
	var wave := sin(a - 0.5)
	var late := sin(a - 1.7)
	var swing := s * 0.4 * (1.0 - fly)
	p[J.ARM_L] = Vector3(swing + 0.1, 0, 0.2 + fly * 0.9)
	p[J.ARM_R] = Vector3(-swing + 0.1, 0, 0.2 + fly * 0.9)
	p[J.ELB_L].x = 0.25
	p[J.ELB_R].x = 0.25
	var el := -0.02 + man * 0.2 + wave * 0.2
	var ln := 0.172 + man * 0.018
	Anim.reach(p, L, Vector3(0.093 + cos(el - s * 0.1) * ln, 0.288 + sin(el - s * 0.1) * ln, 0.035), fly, CHEST, 0.0)
	Anim.reach(p, R, Vector3(-0.093 - cos(el + s * 0.1) * ln, 0.288 + sin(el + s * 0.1) * ln, 0.035), fly, CHEST, 0.0)
	p[J.HND_L] = Vector3(0, 0, late * 0.75 * fly - 0.1)
	p[J.HND_R] = Vector3(0, 0, late * 0.75 * fly - 0.1)
	p[J.FACE] = Vector3(0.0, 0, 0.2)
	p[J.EXPR].x = 1.0
	if cry > 0.0:
		Anim.reach(p, R, Vector3(-0.085, 0.365, 0.12), cry, HEAD, 0.6)
		p[J.HND_R] = Vector3(0, 0.6 * cry, 0)
		p[J.EXPR].x = 3.0
		p[J.FACE] = Vector3(0, cry, 0.6 * cry)

# ---------- round the jar ----------

## Sitting before the jar with a straw to it. cue2: the end of the straw; cue.y 0..1: leaning to it, lips to the straw,
## one hand steadying it, the other on the knee; cue.z: the open palm turned to the next one, -1 at the right, +1 at the left.
static func _sip(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t * 0.7)
	var w := smoothstep(0.0, 1.0, r.cue.y)
	var q := r.cue2
	var a := atan2(q.x, maxf(q.z, 0.05))
	var b := asin(clampf((Vector2(q.x, q.z).length() - 0.17) / 0.24, -0.1, 0.9)) * w
	p[J.CHEST] += Vector3(0.05 + b, a * 0.5 * w, 0)
	p[J.HEAD] = Vector3(-0.35 * b + 0.05 * w, a * 0.5 * w, 0)
	var lady := r.skirt and r.female
	var rl := Vector3(0.026, 0.112, 0.115) if lady else Vector3(0.075, 0.118, 0.1)
	var rr := Vector3(-0.022, 0.12, 0.12) if lady else Vector3(-0.07, 0.122, 0.098)
	Anim.hand(p, L, rl, ROOT, 0.35)
	Anim.hand(p, R, rr.lerp(q + Vector3(-0.012, 0.012, 0.03), w), ROOT, 0.4)
	var z := r.cue.z
	if absf(z) > 0.01:
		var side := L if z > 0.0 else R
		var s := signf(z)
		Anim.reach(p, side, Vector3(s * 0.2, 0.2, 0.12), absf(z), ROOT, 0.35)
		p[J.HND_L if side == L else J.HND_R] = Vector3(0, 0, -s * 1.1 * absf(z))
		p[J.HEAD].y += s * 0.5 * absf(z)
		p[J.CHEST].y += s * 0.2 * absf(z)
		p[J.EXPR].x = 5.0
	if w > 0.6:
		p[J.EXPR].x = 3.0
		p[J.FACE].x = 0.5 * w

# ---------- a game of strength ----------

## Arm against arm (mipulos), two lying on their bellies face to face, an elbow each on the mat. cue2: where the hands
## are locked together; cue.y 0..1: how hard it is; cue.z 0..1: it is decided, and both laugh.
static func _mipulos(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var hard := r.cue.y
	var joy := smoothstep(0.0, 1.0, r.cue.z)
	var q := r.cue2
	var s := sin(t * 21.0 + r.rnd(2) * 6.0) * 0.006 * hard
	p[J.HIPS] = Vector3(0.0, 0.074 - Anim.HIP, -0.225)
	p[J.HIPR] = Vector3(PI * 0.5 - 0.1, 0.0, 0.05 * sin(t * 1.3) * hard)
	p[J.CHEST] = Vector3(-0.42 + 0.05 * sin(t * 9.0) * joy, 0.12 * q.x * 6.0 * hard, 0.0)
	p[J.HEAD] = Vector3(-0.62 - 0.12 * joy, 0.0, 0.1 * sin(t * 1.9) * hard + 0.12 * sin(t * 7.0) * joy)
	Anim.hand(p, R, q + Vector3(0.004, s, -0.008), ROOT, 0.75)
	Anim.hand(p, L, Vector3(0.12, 0.022, -0.02), ROOT, 0.7)
	p[J.LEG_L] = Vector3(0.9, 0.2, 0.0)
	p[J.LEG_R] = Vector3(0.9, 0.2, 0.0)
	p[J.FOOT_L] = Vector3(0.01, 0.02 * maxf(0.0, sin(t * 6.0)) * hard, 0)
	p[J.FOOT_R] = Vector3(-0.01, 0.02 * maxf(0.0, -sin(t * 6.0)) * hard, 0)
	if joy > 0.4:
		p[J.EXPR].x = 5.0
		p[J.FACE] = Vector3(0.7, 0.8, 0.5)
	else:
		p[J.EXPR].x = 0.0
		p[J.FACE] = Vector3(0.25 * hard, 0.15 * hard, -0.4 * hard)
