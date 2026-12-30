class_name AnimsHands
extends RefCounted
## The movements of the weddings and of a child's first days (weddings.gd, first_days.gd), and `hd_act`, one hand that
## goes wherever a story sends it, for whoever does a small act in turn (GuestRow). All are led from outside: cue.x is
## the seconds since the beat began, cue2 a point in the figure's own space; what cue.y and cue.z mean is said at each.
## They work on one's feet and on any seat (Chars.set_seat). See anim.gd.

const J := Anim.J
const L := Anim.L
const R := Anim.R
const BOTH := Anim.BOTH
const CHEST := Anim.CHEST
const ROOT := Anim.ROOT
const HEAD := Anim.HEAD
const HIPS := Anim.HIPS
const LOW := AnimsMat.KNEES      # how much lower the shoulders are of somebody on the floor
const RAIN := 0.62               # the throw: when the hand opens

static func install() -> void:
	for id: String in ["egg_flower", "red_egg", "leaf_parcel", "purse", "bride_fan", "palm_candle", "handful", "knife", "rice_ball", "betel", "bangle:0", "bangle:1", "scissors", "hair_lock",
			"bangles_on:1", "bangles_on:2", "bangles_on:3", "bangles_on:4", "bangles_on:5", "gift:0", "gift:1", "gift:2", "gift:3", "gift:4"]:
		Anim.register_item("hd_" + id, ModelsHands.mesh.bind(id), "r")
	for id: String in ["garland_loop", "rice_tray", "thali", "pua_folded", "baby", "lock_bowl", "shell_bowl"]:
		Anim.register_item("hd_" + id, ModelsHands.mesh.bind(id), "both")
	for id: String in ["garland_worn", "pua_worn"]:
		Anim.register_item("hd_" + id, ModelsHands.mesh.bind(id), "shoulder")
	Anim.register("hd_fan", {"fn": _fan, "len": 4.0, "face": "calm"})
	Anim.register("hd_act", {"fn": _act, "len": 4.0, "face": "happy"})
	Anim.register("hd_both", {"fn": _both, "len": 4.0, "face": "happy"})
	Anim.register("hd_queue", {"fn": _queue, "len": 5.0, "face": "happy"})
	Anim.register("hd_gift", {"fn": _gift, "len": 5.0, "face": "happy"})
	Anim.register("hd_lap", {"fn": _lap, "len": 5.0, "seated": true, "face": "calm"})
	Anim.register("hd_pillow", {"fn": _pillow, "len": 5.0, "seated": true, "face": "calm"})
	Anim.register("hd_candle", {"fn": _candle, "len": 6.4, "items": {"r": "hd_palm_candle", "l": "hd_palm_candle"}, "face": "calm"})
	Anim.register("hd_sash", {"fn": _sash, "len": 4.0, "face": "laugh"})
	Anim.register("hd_ohh", {"fn": _ohh, "len": 4.0, "face": "surprise"})
	Anim.register("hd_peep", {"fn": _peep, "len": 4.0, "face": "happy"})
	Anim.register("hd_shoo", {"fn": _shoo, "len": 1.4, "face": "laugh"})
	Anim.register("hd_garland", {"fn": _garland, "len": 5.0, "face": "happy"})
	Anim.register("hd_bowed", {"fn": _bowed, "len": 4.0, "face": "happy"})
	Anim.register("hd_fist", {"fn": _fist, "len": 4.0, "items": {"r": "hd_handful"}, "face": "happy"})
	Anim.register("hd_throw", {"fn": _throw, "len": 2.0, "face": "cheer", "blend": 0.12})
	Anim.register("hd_signal", {"fn": _signal, "len": 3.0, "face": "cheer"})
	Anim.register("hd_lead", {"fn": _hand_in_hand.bind(-1.0), "len": 1.0, "stride": 0.17, "rate_max": 1.9, "pace": 0.4, "face": "happy"})
	Anim.register("hd_led", {"fn": _hand_in_hand.bind(1.0), "len": 1.0, "stride": 0.17, "rate_max": 1.9, "pace": 0.4, "face": "happy"})
	Anim.register("hd_shy", {"fn": _shy, "len": 3.0, "face": "laugh"})
	Anim.register("hd_five", {"fn": _five, "len": 4.0, "face": "happy"})
	Anim.register("hd_shake", {"fn": _shake, "len": 6.0, "seated": true, "face": "laugh"})
	Anim.register("hd_whisper", {"fn": _whisper, "len": 5.0, "face": "calm"})
	Anim.register("hd_aloud", {"fn": _aloud, "len": 4.0, "face": "cheer"})
	Anim.register("hd_draw", {"fn": _draw, "len": 3.0, "face": "calm"})

# ---------- one hand, or both, wherever they are sent ----------

static func _down(r: Anim.Rig) -> float:
	return LOW if r.sit >= 0 and r.sit != Anim.STOOL else 0.0

## The right hand goes to cue2. cue.y 0..1: how far it is on its way there from its rest; cue.z: how much it shakes
## something loose from the fingers. The left lies at the belt.
static func _act(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t * 0.8)
	var w := clampf(r.cue.y, 0.0, 1.0)
	var low := _down(r)
	var rest := Vector3(-0.07, 0.245 - low, 0.125)
	var q := rest.lerp(r.cue2, w)
	AnimsTamil._reach_for(p, q, -1.0, low, 0.85 * w)
	q += Vector3(0.007 * sin(t * 19.0), 0.006 * absf(sin(t * 14.0)), 0) * r.cue.z
	Anim.hand(p, R, q, ROOT, 0.45)
	p[J.HND_R] = Vector3(0.5 * w, 0, 0.25 * sin(t * 17.0) * r.cue.z)
	p[J.ITEM_R] = Vector3(-(p[J.CHEST].x + p[J.HIPR].x) * 0.0, 0, 0)
	Anim.hand(p, L, Vector3(0.05, 0.205, 0.11), CHEST, 0.4)
	p[J.HEAD].x += 0.1 * w
	p[J.EXPR].x = 1.0

## The same with both hands, at either side of a thing `cue.z` wide (0: joined). cue.y as above.
static func _both(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t * 0.8)
	var w := clampf(r.cue.y, 0.0, 1.0)
	var low := _down(r)
	var half := r.cue.z
	var q := Vector3(0, 0.225 - low, 0.128).lerp(r.cue2, w)
	AnimsTamil._reach_for(p, q, 0.0, low, 0.85 * w)
	Anim.hand(p, R, q + Vector3(-maxf(half, 0.016), -0.004, 0), ROOT, 0.45)
	Anim.hand(p, L, q + Vector3(maxf(half, 0.016), -0.004, 0), ROOT, 0.45)
	p[J.LOAD_P] = Vector3.ZERO
	p[J.LOAD_R] = Vector3(-(p[J.CHEST].x + p[J.HIPR].x), 0, 0)
	p[J.HEAD].x += 0.1 * w
	p[J.EXPR].x = 1.0

## Waiting for one's turn: the hands folded, a look past the one in front, up on the toes, down again.
static func _queue(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var c := fposmod(t + 7.0 * r.rnd(2), 7.0)
	var up := Anim.hill(c, 1.0, 1.6, 2.8, 3.4)
	var side := 1.0 if r.rnd(5) > 0.5 else -1.0
	p[J.HIPS] += Vector3(0.016 * side * up, 0.01 * up, 0)
	p[J.LEG_L].x = 0.5 * up
	p[J.LEG_R].x = 0.5 * up
	p[J.CHEST].z += -0.09 * side * up
	p[J.HEAD] += Vector3(-0.05 * up, 0, -0.06 * side * up)
	if r.seed % 3 == 0:   # fingers at a fold of the dress
		Anim.hand(p, R, Vector3(-0.045, 0.2 + 0.006 * sin(t * 4.0), 0.11), CHEST, 0.4)
		Anim.hand(p, L, Vector3(0.03, 0.195, 0.115), CHEST, 0.4)
	else:
		Anim.hand(p, R, Vector3(-0.016, 0.198, 0.12), CHEST, 0.45)
		Anim.hand(p, L, Vector3(0.018, 0.192, 0.116), CHEST, 0.45)
	p[J.EXPR].x = 1.0

## With a gift in the hand: looked at from all sides, held up to be seen, kept at the breast.
static func _gift(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var c := fposmod(t + 9.0 * r.rnd(1), 9.0)
	var see := Anim.hill(c, 0.6, 1.3, 3.0, 3.8)
	var show := Anim.hill(c, 4.6, 5.2, 6.4, 7.1)
	Anim.hand(p, R, Vector3(-0.045, 0.225, 0.125) + Vector3(0.02, 0.05, 0.02) * see + Vector3(-0.05, 0.07, 0.04) * show, CHEST, 0.5)
	p[J.ITEM_R] = Vector3(0.25 - 0.1 * see, 1.2 * sin(t * 1.1) * see, 0.12)
	Anim.hand(p, L, Vector3(0.02, 0.205, 0.118) + Vector3(-0.01, 0.045, 0.01) * see, CHEST, 0.45)
	p[J.HEAD].x += 0.16 * see - 0.06 * show
	p[J.EXPR].x = 5.0 if show > 0.5 else 1.0

# ---------- the couple ----------

## On a seat side by side. cue.y 0..1: both hands held out on the knees, palms up. cue.z: a bow of the head.
static func _lap(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var b := sin(t * 1.6)
	Anim.seat(p, Anim.STOOL)
	var w := r.cue.y
	var bow := clampf(r.cue.z, 0.0, 1.0)
	p[J.CHEST] = Vector3(0.03 + b * 0.012 + 0.1 * bow, 0, 0)
	p[J.HEAD] = Vector3(0.03 + 0.24 * bow, 0.05 * sin(t * 0.4 + r.rnd(1) * 6.0), 0)
	var y := 0.17 + 0.035 * w
	var z := 0.098 + 0.045 * w
	Anim.hand(p, L, Vector3(0.034, y, z), HIPS, 0.35)
	Anim.hand(p, R, Vector3(-0.034, y, z), HIPS, 0.35)
	p[J.HND_L] = Vector3(-1.1 * w, 0, 0)
	p[J.HND_R] = Vector3(-1.1 * w, 0, 0)
	p[J.FACE].x = 0.35 + 0.3 * bow
	p[J.EXPR].x = 1.0

## On the same seat, a fan before the face. cue.y 0..1: how far it has sunk; then the eyes come up, and a smile.
static func _fan(p: PackedVector3Array, r: Anim.Rig, t: float, k: float) -> void:
	_lap(p, r, t, k)
	var low := clampf(r.cue.y, 0.0, 1.0)
	Anim.hand(p, L, Vector3(0.034, 0.17, 0.098), HIPS, 0.35)
	Anim.hand(p, R, Vector3(0.0, 0.315, 0.165).lerp(Vector3(-0.03, 0.185, 0.115), low) + Vector3(0.004 * sin(t * 2.1), 0, 0), ROOT, 0.5)
	p[J.HND_R] = Vector3.ZERO
	p[J.ITEM_R] = Vector3(0.05 + 0.9 * low, 0, 0.1 * low)
	p[J.CHEST] = Vector3(0.03, 0, 0)
	p[J.HEAD] = Vector3(0.1 - 0.12 * low, 0, 0)
	p[J.FACE].x = 0.6 * (1.0 - low)

## The bride of the evening before: on her cushion, both hands open on a pillow before her (cue2: the middle of it).
## cue.y: she looks down at what has been put there.
static func _pillow(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	Anim.seat(p, Anim.SIDE)
	var b := sin(t * 1.5)
	var see := r.cue.y
	p[J.CHEST] = Vector3(0.17 + 0.012 * b, 0.4, 0)
	p[J.HEAD] = Vector3(0.05 + 0.2 * see, -0.05 + 0.12 * sin(t * 0.5) * (1.0 - see), 0.03 * sin(t * 0.7))
	var q := r.cue2 if r.cue2 != Vector3.ZERO else Vector3(0, 0.115, 0.2)
	Anim.hand(p, L, q + Vector3(0.042, 0.006, -0.012), ROOT, 0.4)
	Anim.hand(p, R, q + Vector3(-0.042, 0.006, -0.012), ROOT, 0.4)
	p[J.HND_L] = Vector3(-1.25, 0, 0.0)
	p[J.HND_R] = Vector3(-1.25, 0, 0.0)
	p[J.EXPR].x = 1.0
	p[J.FACE].x = 0.25 + 0.3 * see

# ---------- the evening before ----------

## A small dish with a flame lies on each open palm: the arms draw slow rounds, one high, one low, and it never tips.
static func _candle(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var a := r.ph * TAU
	var s := sin(a)
	var c := cos(a)
	p[J.HIPS] = Vector3(0.022 * s, -0.012 - 0.008 * absf(c), 0)
	p[J.HIPR] = Vector3(0.02, 0.22 * s, 0.05 * s)
	p[J.CHEST] = Vector3(0.03, 0.2 * s, -0.09 * s)
	p[J.HEAD] = Vector3(-0.02, -0.22 * s, 0.05 * s)
	var step := maxf(0.0, sin(a * 2.0))
	p[J.FOOT_R] = Vector3(-0.012, 0.016 * step * float(s > 0.0), 0.03 * maxf(0.0, s))
	p[J.FOOT_L] = Vector3(0.012, 0.016 * step * float(s <= 0.0), 0.03 * maxf(0.0, -s))
	Anim.hand(p, L, Vector3(0.135 + 0.02 * c, 0.29 + 0.1 * s, 0.1 - 0.03 * c), CHEST, 0.35)
	Anim.hand(p, R, Vector3(-0.135 - 0.02 * c, 0.29 - 0.1 * s, 0.1 + 0.03 * c), CHEST, 0.35)
	p[J.HND_L] = Vector3(-1.2, 0, 0)
	p[J.HND_R] = Vector3(-1.2, 0, 0)
	var up := Vector3(-(p[J.CHEST].x + p[J.HIPR].x), 0, -(p[J.CHEST].z + p[J.HIPR].z))
	p[J.ITEM_L] = up
	p[J.ITEM_R] = up
	p[J.EXPR].x = 1.0

## A child behind a low screen. cue.y 0..1: how far the head is over it.
static func _peep(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var up := clampf(r.cue.y, 0.0, 1.0)
	var out := 1.0 - up
	p[J.HIPS] = Vector3(0, -0.075 * out + 0.012 * up, -0.03 * out)
	Anim.foot(p, BOTH, Vector3(0.012, 0, 0.012) * out, 0.45 * up, 0.3 * out, 0.6 * out)
	p[J.CHEST] = Vector3(0.12 + 0.35 * out, 0, 0.05 * sin(t * 1.9 + r.rnd(1) * 5.0) * up)
	p[J.HEAD] = Vector3(-0.1 - 0.1 * out, 0.18 * sin(t * 0.9 + r.rnd(2) * 5.0) * up, 0)
	Anim.hand(p, L, Vector3(0.06, 0.29 - 0.07 * out, 0.115), ROOT, 0.45)
	Anim.hand(p, R, Vector3(-0.06, 0.29 - 0.07 * out, 0.115), ROOT, 0.45)
	p[J.FACE] = Vector3(0, 0.1, 0.8 * up)
	p[J.EXPR].x = 5.0

## Off with you! One arm sweeps them away, the other is at the hip, and she laughs over it.
static func _shoo(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var s := sin(r.ph * TAU)
	p[J.CHEST] += Vector3(0.12, 0.12 * s, 0)
	Anim.hand(p, R, Vector3(-0.1 - 0.035 * s, 0.27 + 0.02 * s, 0.17), CHEST, 0.4)
	p[J.HND_R] = Vector3(0.7 * s, 0, 0)
	Anim.hand(p, L, Vector3(0.1, 0.185, 0.03), CHEST, 0.9)
	p[J.HEAD].x += 0.08
	p[J.EXPR].x = 5.0
	p[J.FACE].y = 0.35 + 0.25 * s

# ---------- at the gate ----------

## One of two who hold a sash across the way: its end is at cue2 (either side); the other hand is held out, palm up, for
## what is asked. cue.y: how firmly it is held, cue.z: how much she asks.
static func _sash(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var q := r.cue2
	var side := L if q.x > 0.0 else R
	var s := 1.0 if q.x > 0.0 else -1.0
	var w := clampf(r.cue.y, 0.0, 1.0)
	var ask := clampf(r.cue.z, 0.0, 1.0)
	p[J.HIPS].x -= 0.012 * s * w
	p[J.CHEST] += Vector3(0.02, 0.25 * s * w, 0.05 * s * w)
	p[J.HEAD] = Vector3(0, -0.2 * s * w + 0.28 * sin(t * 5.0) * ask * float(fposmod(t, 4.0) < 1.6), 0.04 * sin(t * 1.2))
	Anim.reach(p, side, q, w, ROOT, 0.35)
	var beg := Vector3(-s * 0.08, 0.235 + 0.01 * sin(t * 6.0), 0.165)
	Anim.hand(p, R if side == L else L, Vector3(-s * 0.05, 0.21, 0.11).lerp(beg, ask), CHEST, 0.4)
	if ask > 0.3:
		Anim.palm(p, R if side == L else L, Vector3(-1.1 * ask, 0, 0))
	p[J.EXPR].x = 5.0
	p[J.FACE].y = 0.2 + 0.25 * maxf(0.0, sin(t * 7.0)) * float(fposmod(t + r.rnd(3) * 3.0, 3.0) < 1.3)

## Ohh! Hands to the cheeks, a long breath, then clapping.
static func _ohh(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var c := r.cue.x - 0.35 * r.rnd(3)
	var up := Anim.hill(c, 0.0, 0.35, 2.2, 2.7)
	var clap := smoothstep(2.6, 3.0, c)
	var beat := absf(sin(t * 5.4 + r.rnd(2)))
	var o := 0.02 + 0.055 * beat
	var rest := Vector3(0.018, 0.2, 0.116).lerp(Vector3(o, 0.275, 0.14), clap)
	Anim.hand(p, BOTH, rest.lerp(Vector3(0.062, 0.355, 0.115), up), CHEST, 0.6)
	p[J.CHEST].x += 0.05 - 0.08 * up
	p[J.HEAD].x += -0.06 * up
	p[J.HIPS].y += 0.008 * up
	p[J.FACE] = Vector3(0, 0.9 * up + 0.2 * clap * beat, up)
	p[J.EXPR].x = 3.0 if up > 0.4 else 5.0

# ---------- garlands, rice, the fire ----------

const ON := 2.1        # the garland is laid over the other's head

## A garland is lifted in both hands and laid round the neck of the one at cue2 (the crown of their head). cue.y 0..1: how
## high she has to stretch for it (they lift him: the whole hall laughs).
static func _garland(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var c := r.cue.x
	var hop := r.cue.y
	var up := Anim.hill(c, 0.5, 1.6, ON + 0.1, ON + 0.9)
	var over := r.cue2 + Vector3(0, 0.02, 0.0)
	var q := Vector3(0, 0.26, 0.13).lerp(over, up)
	q.y -= 0.1 * Anim.seg(c, ON - 0.35, ON)   # ...and down over it
	var tip := hop * Anim.hill(c, 0.6, 1.4, ON, ON + 0.6)
	p[J.HIPS].y += 0.018 * tip + 0.008 * absf(sin(t * 6.0)) * tip
	p[J.LEG_L].x = 0.75 * tip
	p[J.LEG_R].x = 0.75 * tip
	AnimsTamil._reach_for(p, q, 0.0, 0.0, 0.4 * up)
	p[J.HEAD].x -= 0.22 * tip
	Anim.hand(p, BOTH, q + Vector3(0.075, 0, 0), ROOT, 0.45)
	p[J.LOAD_P] = Vector3.ZERO
	p[J.LOAD_R] = Vector3(-(p[J.CHEST].x + p[J.HIPR].x), 0, 0)
	p[J.EXPR].x = 5.0 if tip > 0.3 else 1.0

## The one who gets it: a bow of the head (cue.y 0..1); held up by friends (cue.z), the knees drawn up and laughing.
static func _bowed(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var b := r.cue.y
	var up := r.cue.z
	p[J.CHEST].x += 0.16 * b - 0.08 * up
	p[J.HEAD].x += 0.3 * b - 0.05 * up
	Anim.hand(p, BOTH, Vector3(0.03, 0.2, 0.115).lerp(Vector3(0.17, 0.27 + 0.012 * sin(t * 8.0), 0.03), up), CHEST, 0.45)
	Anim.foot(p, BOTH, Vector3(0.0, 0.03, 0.03) * up, 0.35 * up, 0.1, 0.2)
	p[J.LEG_L].x += 0.2 * sin(t * 7.0) * up
	p[J.LEG_R].x -= 0.2 * sin(t * 7.0) * up
	p[J.FACE] = Vector3(0.6 * b, 0.6 * up, 0.5 * up)
	p[J.EXPR] = Vector3(5.0 if up > 0.3 else 1.0, up, 0)

## A handful kept in the closed right hand, the left laid over it, and eyes only for the couple. cue.y 0..1: any moment now.
static func _fist(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var near := r.cue.y
	p[J.CHEST].x += 0.05 + 0.08 * near
	p[J.HIPS].y += 0.006 * near * absf(sin(t * 4.0 + r.rnd(1) * 3.0))
	Anim.hand(p, R, Vector3(-0.03, 0.24, 0.13).lerp(Vector3(-0.1, 0.29, 0.1), near), CHEST, 0.5)
	Anim.hand(p, L, Vector3(0.012, 0.232, 0.135).lerp(Vector3(0.05, 0.22, 0.12), near), CHEST, 0.5)
	p[J.FACE].z = 0.3 + 0.5 * near
	p[J.EXPR].x = 1.0

## ...and thrown, up and over: the hand opens at RAIN seconds. Then clapping.
static func _throw(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var c := r.cue.x
	var back := Anim.hill(c, 0.0, 0.3, 0.34, 0.6)
	var up := Anim.hill(c, 0.34, RAIN, 1.5, 2.2)
	var clap := smoothstep(2.0, 2.4, c)
	var beat := absf(sin(t * 5.4 + r.rnd(2)))
	var a := Vector3(-0.1, 0.29, 0.1).lerp(Vector3(-0.15, 0.24, -0.02), back).lerp(Vector3(-0.1, 0.47, 0.17), up)
	Anim.hand(p, R, a.lerp(Vector3(-0.02 - 0.05 * beat, 0.28, 0.14), clap), CHEST, 0.45)
	Anim.hand(p, L, Vector3(0.07, 0.22, 0.11).lerp(Vector3(0.02 + 0.05 * beat, 0.28, 0.14), clap), CHEST, 0.45)
	r.show("r", "hd_handful" if c < RAIN else "")
	p[J.CHEST].x += 0.1 * back - 0.06 * up
	p[J.CHEST].y = -0.18 * back + 0.14 * up
	p[J.HIPS].y += 0.012 * up * (1.0 - clap)
	p[J.FACE] = Vector3(0, 0.8 * up + 0.2, 0.6)
	p[J.EXPR].x = 5.0

## The eldest: an open hand goes up, stays, and comes down. Now!
static func _signal(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var up := Anim.hill(r.cue.x, 0.1, 0.7, 2.2, 2.9)
	Anim.hand(p, R, Vector3(-0.05, 0.21, 0.11).lerp(Vector3(-0.12, 0.49, 0.07), up), CHEST, 0.35)
	p[J.HND_R] = Vector3(-0.3 * up, 0, 0)
	Anim.hand(p, L, Vector3(0.05, 0.205, 0.11), CHEST, 0.4)
	p[J.HEAD].x -= 0.08 * up
	p[J.FACE].y = 0.6 * up
	p[J.EXPR].x = 2.0 if up > 0.3 else 1.0

## Two walk one behind the other, hand in hand. `side` -1: the one who leads, an arm held back; +1: the one who is led.
## cue2, where it is given: the point where the two hands are.
static func _hand_in_hand(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float, side: float) -> void:
	var a := AnimsFest._tread(p, r, 0.045, 0.018, 0.62, 0.004)
	var s := sin(a)
	p[J.HIPS] = Vector3(0.005 * s, -0.003 + 0.004 * cos(a * 2.0), 0)
	p[J.HIPR] = Vector3(0, 0.05 * s, 0)
	p[J.CHEST] = Vector3(0.03, -0.06 * s - side * 0.12, 0)
	p[J.HEAD] = Vector3(0.05, 0.1 * sin(a * 0.25), 0)
	var q := r.cue2 if r.cue2 != Vector3.ZERO else Vector3(-0.06, 0.2, side * 0.17)
	Anim.hand(p, R, q, ROOT, 0.2)
	Anim.hand(p, L, Vector3(0.03, 0.205 + 0.004 * s, 0.112), CHEST, 0.4)
	p[J.FACE].x = 0.2
	p[J.EXPR].x = 1.0

# ---------- a pan of rice, a nut ----------

## Turned a little away, the back of a hand before the mouth, laughing without a sound.
static func _shy(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var c := fposmod(r.cue.x, 4.2)
	var w := Anim.hill(c, 0.1, 0.6, 2.8, 3.6)
	var away := 1.0 if r.rnd(1) > 0.5 else -1.0
	var shake := sin(t * 13.0) * 0.014 * w
	p[J.CHEST] += Vector3(0.12 * w + shake, 0.1 * away * w, 0)
	p[J.HEAD] = Vector3(0.14 * w + shake, 0.3 * away * w, 0.06 * away * w)
	Anim.hand(p, L, Vector3(0.055, 0.17, 0.11), CHEST, 0.4)
	Anim.hand(p, R, Vector3(-0.05, 0.2, 0.11).lerp(Vector3(-0.012, 0.366, 0.152), w), HEAD if w > 0.5 else CHEST, 0.6)
	p[J.FACE] = Vector3(0.8 * w, 0.2, 0.5 * w)
	p[J.EXPR] = Vector3(5.0, w, 0)

## Five! An open hand is held up for all to see, turned to one side and to the other.
static func _five(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var low := _down(r)
	var c := r.cue.x
	var up := Anim.hill(c, 0.1, 0.7, 3.2, 3.9)
	Anim.hand(p, R, Vector3(-0.05, 0.2, 0.11).lerp(Vector3(-0.105, 0.43, 0.11), up), CHEST, 0.35)
	p[J.HND_R] = Vector3(-0.5 * up, 0, 0)
	Anim.hand(p, L, Vector3(0.06, 0.185 if low > 0.0 else 0.205, 0.11), CHEST, 0.4)
	p[J.CHEST].y = 0.24 * sin(c * 1.7) * up
	p[J.HEAD].y = 0.24 * sin(c * 1.7) * up
	Anim.talk(p, t, 1.0 - up)

# ---------- a child is coming, a child is here ----------

## The mother on her seat, both wrists held out over her lap. cue.y: she shakes them, and the glass rings; cue.z: a hand
## on her belly, and the other over it.
static func _shake(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	Anim.seat(p, Anim.STOOL)
	var b := sin(t * 1.6)
	var sh := clampf(r.cue.y, 0.0, 1.0)
	var on := clampf(r.cue.z, 0.0, 1.0)
	p[J.CHEST] = Vector3(0.0 + 0.012 * b, 0.05 * sin(t * 9.0) * sh, 0)
	p[J.HEAD] = Vector3(0.05 + 0.2 * on, 0.06 * sin(t * 0.6), 0.03 * sin(t * 0.8))
	var up := 0.09 * sh
	var hl := Vector3(0.062, 0.235 + up + 0.02 * sin(t * 21.0) * sh, 0.165)
	var hr := Vector3(-0.062, 0.235 + up + 0.02 * sin(t * 21.0 + 1.3) * sh, 0.165)
	Anim.hand(p, L, hl.lerp(Vector3(0.022, 0.215, 0.108), on), CHEST, 0.4)
	Anim.hand(p, R, hr.lerp(Vector3(-0.022, 0.19, 0.112), on), CHEST, 0.4)
	p[J.FACE] = Vector3(0.45 * on, 0.5 * sh, 0.4 * sh)
	p[J.EXPR] = Vector3(5.0 if sh > 0.3 else 1.0, sh, 0)

## Bent deep over a cradle, the mouth close to a small ear (cue2). cue.y 0..1: how far down; cue.z: he is speaking.
static func _whisper(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var w := r.cue.y
	p[J.HIPS] += Vector3(0, -0.026, -0.05) * w
	p[J.HIPR].x += 0.5 * w
	p[J.CHEST].x += 0.55 * w
	p[J.HEAD].x += 0.1 * w
	p[J.HEAD].z = 0.12 * w
	Anim.reach(p, L, r.cue2 + Vector3(0.05, 0.0, -0.03), w, ROOT, 0.4)
	Anim.reach(p, R, Vector3(-0.024, 0.362, 0.15), w, HEAD, 0.5)
	p[J.FACE] = Vector3(0.35 * w, 0.28 * absf(sin(t * 6.0)) * r.cue.z, 0)
	p[J.EXPR].x = 2.0 if r.cue.z > 0.3 and sin(t * 6.0) > 0.0 else 1.0

## Upright again, both arms open to everybody: this is the name.
static func _aloud(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var up := Anim.hill(r.cue.x, 0.1, 0.8, 3.4, 4.4)
	Anim.hand(p, BOTH, Vector3(0.03, 0.2, 0.115).lerp(Vector3(0.16, 0.32, 0.11), up), CHEST, 0.4)
	Anim.palm(p, BOTH, Vector3(-0.8, 0, 0) * up)
	p[J.CHEST].x -= 0.08 * up
	p[J.HEAD].x -= 0.08 * up
	p[J.FACE] = Vector3(0, 0.7 * up * (0.5 + 0.5 * sin(t * 7.0)), 0.6 * up)
	p[J.EXPR].x = 5.0

## Drawing a cradle by its sash (cue2: the end held in both hands). cue.y -1..1: how the cradle swings just now.
static func _draw(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t * 0.6)
	var low := _down(r)
	var s := r.cue.y
	p[J.CHEST].x += 0.05 - 0.07 * s
	p[J.HIPS].z -= 0.008 * s
	AnimsTamil._reach_for(p, r.cue2, 0.0, low, 0.3)
	Anim.hand(p, R, r.cue2 + Vector3(-0.012, 0.002, 0.02), ROOT, 0.4)
	Anim.hand(p, L, r.cue2 + Vector3(0.014, 0.006, -0.014), ROOT, 0.4)
	p[J.HEAD].x += 0.06
	p[J.EXPR].x = 1.0 if sin(t * 0.9) < 0.3 else 2.0
	p[J.FACE] = Vector3(0.35, 0.15 * maxf(0.0, sin(t * 0.9)), 0)
