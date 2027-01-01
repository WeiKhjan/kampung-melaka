class_name AnimsVariety
extends RefCounted
## More to watch in people who are doing nothing special: the moods of a walk (tired home, brisk to work, a yawn,
## a look round, humming, a wipe of the brow, a limp), a lesson (the teacher counts on his fingers and looks over
## a pupil's shoulder; pupils recite, put a hand up, nod off, whisper), the drill on the training ground (punches
## from the horse stance, kicks, two who spar) and the way home from the tavern (a song, a stumble, and for those
## who had one too many, a moment at the roadside). How animations are written: see anim.gd.

const J := Anim.J
const L := Anim.L
const R := Anim.R
const HIPS := Anim.HIPS
const CHEST := Anim.CHEST
const HEAD := Anim.HEAD

const SPAR := 2.6          # seconds for one exchange of two who spar: one strikes, then the other

static func install() -> void:
	var gaits := {"walk_tired": [_tired, "sad"], "walk_brisk": [_brisk, "neutral"], "walk_yawn": [_wyawn, "neutral"], "walk_look": [_wlook, "calm"],
		"walk_hum": [_whum, "happy"], "walk_wipe": [_wwipe, "neutral"], "walk_limp": [_limp, "pain"]}
	for name: String in gaits:
		Anim.register(name, {"fn": gaits[name][0], "len": 0.62, "stride": 0.24, "rate_max": 3.0, "pace": 0.6, "items": {"r": "@own"}, "face": gaits[name][1], "blend": 0.35})
	Anim.register("teach_count", {"fn": _teach_count, "len": 7.5, "items": {"r": "rotan", "prop": "class_board"}, "face": "talk"})
	Anim.register("teach_check", {"fn": _teach_check, "len": 7.0, "items": {"r": "rotan"}, "face": "calm"})
	for name: String in ["pupil_recite", "pupil_hand", "pupil_doze", "pupil_whisper"]:
		Anim.register(name, {"fn": {"pupil_recite": _recite, "pupil_hand": _hand_up, "pupil_doze": _doze, "pupil_whisper": _whisper}[name], "len": 8.0,
			"items": {"prop": "rehal", "prop2": "page"}, "seated": true, "face": "calm", "blend": 0.4})
	Anim.register("drill_punch", {"fn": _punch, "len": 2.4, "face": "focus", "blend": 0.3})
	Anim.register("drill_kick", {"fn": _kick, "len": 3.2, "face": "focus", "blend": 0.3})
	Anim.register("spar_a", {"fn": _spar.bind(0.0), "len": SPAR, "items": {"r": "@weapon"}, "face": "focus", "blend": 0.3})
	Anim.register("spar_b", {"fn": _spar.bind(0.5), "len": SPAR, "items": {"r": "@weapon"}, "face": "focus", "blend": 0.3})
	Anim.register("tipsy_sing", {"fn": _sing, "len": 4.0, "face": "happy", "blend": 0.3})
	Anim.register("tipsy_stumble", {"fn": _stumble, "len": 1.9, "face": "surprise", "blend": 0.12})
	Anim.register("tipsy_retch", {"fn": _retch, "len": 5.6, "face": "sad", "blend": 0.3})

# ---------- the moods of a walk: the ordinary walk, and something of the walker's own on top ----------

static func _tired(p: PackedVector3Array, r: Anim.Rig, t: float, k: float) -> void:
	AnimsCore._walk(p, r, t, k)
	var sigh := Anim.hill(fposmod(t * 0.14 + r.rnd(61), 1.0), 0.0, 0.2, 0.3, 0.55)
	p[J.HIPS].y -= 0.007
	p[J.CHEST] += Vector3(0.2 - sigh * 0.12, 0, 0)
	p[J.HEAD] += Vector3(0.2 - sigh * 0.25, 0, 0)
	p[J.ARM_L].x *= 0.35
	p[J.ARM_R].x *= 0.35
	p[J.ELB_L].x *= 0.4
	p[J.ELB_R].x *= 0.4
	p[J.FACE].x = 0.3 + sigh * 0.5

static func _brisk(p: PackedVector3Array, r: Anim.Rig, t: float, k: float) -> void:
	AnimsCore._walk(p, r, t, k)
	p[J.CHEST] += Vector3(0.07, 0, 0)
	p[J.HEAD] += Vector3(-0.07, 0, 0)
	p[J.ARM_L].x *= 1.45
	p[J.ARM_R].x *= 1.45
	p[J.ELB_L].x += 0.5
	p[J.ELB_R].x += 0.5

static func _wyawn(p: PackedVector3Array, r: Anim.Rig, t: float, k: float) -> void:
	AnimsCore._walk(p, r, t, k)
	var c := fposmod(t + r.rnd(62) * 6.0, 6.0)
	var a := Anim.hill(c, 0.4, 1.2, 2.8, 3.5)
	var st := Anim.hill(c, 2.6, 3.3, 4.2, 5.0)
	Anim.reach(p, R, Vector3(-0.02, 0.375, 0.105), a, HEAD, 0.3)
	p[J.CHEST] += Vector3(-0.1 * a - 0.16 * st, 0, 0)
	p[J.HEAD] += Vector3(-0.16 * a - 0.1 * st, 0, 0)
	p[J.ARM_L] = p[J.ARM_L].lerp(Vector3(-0.5, 0, 0.7), st)   # the other arm stretched out behind
	p[J.ELB_L].x = lerpf(p[J.ELB_L].x, 0.1, st)
	if a > 0.05:
		p[J.FACE] = Vector3(a, a, 0.5 * a)
		p[J.EXPR].x = 3.0 if a > 0.3 else 0.0

static func _wlook(p: PackedVector3Array, r: Anim.Rig, t: float, k: float) -> void:
	AnimsCore._walk(p, r, t, k)
	var turn := sin(t * 0.8 + r.rnd(63) * TAU)
	var up := Anim.hill(fposmod(t * 0.17 + r.rnd(64), 1.0), 0.1, 0.3, 0.6, 0.8)
	p[J.HEAD] += Vector3(-0.3 * up, turn * 0.6, 0)
	p[J.CHEST] += Vector3(-0.06 * up, turn * 0.15, 0)
	Anim.reach(p, R, Vector3(-0.06, 0.475, 0.13), up * 0.9, HEAD, 0.5)   # a hand to shade the eyes

static func _whum(p: PackedVector3Array, r: Anim.Rig, t: float, k: float) -> void:
	AnimsCore._walk(p, r, t, k)
	var a := r.ph * TAU
	p[J.HIPS].y += 0.005 * sin(a * 2.0)
	p[J.HEAD] += Vector3(-0.08, 0, 0.17 * sin(a))
	p[J.CHEST] += Vector3(-0.03, 0, 0.06 * sin(a))
	p[J.ARM_L].x *= 1.3
	p[J.ARM_R].x *= 1.3
	p[J.ARM_L].z += 0.12
	p[J.ARM_R].z += 0.12
	p[J.EXPR].x = 3.0
	p[J.FACE].y = 0.25 + 0.2 * absf(sin(t * 3.1))

static func _wwipe(p: PackedVector3Array, r: Anim.Rig, t: float, k: float) -> void:
	AnimsCore._walk(p, r, t, k)
	var c := fposmod(t + r.rnd(65) * 5.0, 5.0)
	var a := Anim.hill(c, 0.3, 0.8, 1.9, 2.5)
	Anim.reach(p, R, Vector3(-0.07 + 0.11 * Anim.seg(c, 0.8, 1.9), 0.47, 0.125), a, HEAD, 0.6)
	p[J.HEAD] += Vector3(0.12 * a, -0.15 * a, 0)
	p[J.FACE].x = maxf(p[J.FACE].x, 0.6 * a)
	p[J.CHEST] += Vector3(0.06, 0, 0)

## Hurt: the weight comes off the bad leg as quickly as it can, the body dips and rolls over the good one, a hand
## holds the side.
static func _limp(p: PackedVector3Array, r: Anim.Rig, t: float, k: float) -> void:
	AnimsCore._walk(p, r, t, k)
	var bad := maxf(0.0, sin(r.ph * TAU))
	p[J.HIPS] += Vector3(0.01 * bad, -0.006 - 0.013 * bad, 0)
	p[J.HIPR].z += 0.1 * bad
	p[J.CHEST] += Vector3(0.16, 0, 0.16 * bad)
	p[J.HEAD] += Vector3(0.1, 0, -0.08 * bad)
	Anim.hand(p, L, Vector3(-0.045, 0.2, 0.085), CHEST, 0.5)
	p[J.ARM_R].x *= 0.4

# ---------- a lesson ----------

## One, two, three ... on the fingers of the raised hand, a nod with every one, the cane beating time, and then
## the open hand to the class: now you.
static func _teach_count(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 7.5
	var n := mini(int(c), 4)
	var beat := Anim.bump(c - floorf(c), 0.0, 0.35) if c < 5.0 else 0.0
	var count := Anim.hill(c, 0.0, 0.4, 5.0, 5.5)
	var you := Anim.hill(c, 5.3, 5.8, 6.9, 7.4)
	p[J.LEG_L] = Vector3(0, 0.15, 0.1)
	p[J.LEG_R] = Vector3(0, 0.3, 0.1)
	p[J.HIPS] = Vector3(0, -0.005 - beat * 0.004, 0)
	p[J.CHEST] = Vector3(-0.02 + beat * 0.05 + you * 0.1, sin(c * 1.2) * 0.12, 0)
	p[J.HEAD] = Vector3(-0.05 + beat * 0.14, sin(c * 1.2 + 0.6) * 0.3, 0)
	p[J.PROP_P] = Vector3(-0.27, 0, 0.0)
	p[J.PROP_R] = Vector3(0, 0.4, 0)
	Anim.hand(p, L, Vector3(0.11, 0.37 + n * 0.008 + beat * 0.012, 0.11), CHEST, 0.3)
	p[J.HND_L] = Vector3(-0.5, 0, 0.2)
	Anim.reach(p, L, Vector3(0.14, 0.27, 0.19), you, CHEST, 0.2)
	Anim.hand(p, R, Vector3(-0.12, 0.22 - beat * 0.02, 0.12), CHEST, 0.3)
	p[J.ITEM_R] = Vector3(0.5 + beat * 0.5, 0, 0.2)
	Anim.talk(p, t, 0.0)
	p[J.FACE].z = 0.3 + beat * 0.4

## Along the row: he bends over a pupil's book with a hand behind his back, follows a line with the cane, nods
## (or shakes his head, now and then), and straightens.
static func _teach_check(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 7.0
	var bend := Anim.hill(c, 0.3, 1.2, 5.4, 6.3)
	var line := Anim.seg(c, 1.6, 3.6)
	var nod := sin(c * 6.0) * Anim.hill(c, 3.8, 4.1, 5.0, 5.3)
	var no := r.rnd(71) > 0.75
	p[J.LEG_L] = Vector3(0, 0.15, 0.1)
	p[J.LEG_R] = Vector3(0, 0.25, 0.1)
	p[J.HIPS] = Vector3(0, -0.006 - bend * 0.012, -bend * 0.02)
	p[J.HIPR] = Vector3(bend * 0.3, 0, 0)
	p[J.CHEST] = Vector3(bend * 0.42, 0, 0)
	p[J.HEAD] = Vector3(bend * 0.12 + (0.0 if no else nod * 0.14), nod * 0.25 if no else 0.0, 0)
	Anim.arm(p, L, -0.5, 0.25, -0.7, 1.3)   # a hand in the small of the back
	Anim.hand(p, R, Vector3(-0.1, 0.21, 0.12).lerp(Vector3(-0.07 + line * 0.06, 0.16, 0.2), bend), CHEST, 0.3)
	p[J.ITEM_R] = Vector3(0.4 + bend * 0.9, 0, 0.1)
	p[J.FACE].z = 0.3 * bend
	if nod != 0.0 and not no:
		p[J.EXPR].x = 1.0

## All together, rocking with the words.
static func _recite(p: PackedVector3Array, r: Anim.Rig, t: float, k: float) -> void:
	AnimsWork._study(p, r, t, k)
	var rock := sin(t * 3.4)
	p[J.CHEST].x += rock * 0.1 - 0.08
	p[J.HEAD].x += -0.16 - rock * 0.06
	var o := absf(sin(t * 6.8))
	p[J.EXPR].x = 2.0 if o > 0.3 else 1.0
	p[J.FACE].y = o * 0.8

## I know, I know: the arm straight up, straining after it, the other hand propping the elbow.
static func _hand_up(p: PackedVector3Array, r: Anim.Rig, t: float, k: float) -> void:
	AnimsWork._study(p, r, t, k)
	var c := fposmod(k, 8.0)
	var a := Anim.hill(c, 0.2, 0.7, 6.5, 7.2)
	var strain := sin(t * 7.0) * 0.012 * a
	Anim.reach(p, L, Vector3(0.1 + strain, 0.53 + strain, 0.03), a, CHEST, 0.2)
	p[J.CHEST].x -= 0.22 * a
	p[J.CHEST].z -= 0.08 * a
	p[J.HEAD] = p[J.HEAD].lerp(Vector3(-0.2, p[J.HEAD].y, 0), a)
	if a > 0.3:
		Anim.mood(p, "happy")
		p[J.FACE].z = 0.8

## The head sinks, and sinks, and comes up with a start.
static func _doze(p: PackedVector3Array, r: Anim.Rig, t: float, k: float) -> void:
	AnimsWork._study(p, r, t, k)
	var c := fposmod(k + r.rnd(73) * 3.0, 6.0)
	var sink := smoothstep(0.5, 4.6, c) * (1.0 - smoothstep(4.7, 4.85, c))
	var start := Anim.bump(c, 4.7, 5.3)
	p[J.CHEST].x += sink * 0.22 - start * 0.2
	p[J.HEAD].x += sink * 0.5 - start * 0.3
	p[J.HEAD].z += sink * 0.2
	p[J.FACE] = Vector3(clampf(sink * 1.6, 0.0, 1.0) * (1.0 - start), 0, start)
	p[J.EXPR].x = 3.0 if start > 0.3 else 0.0

## Leaning over to the next one with a hand by the mouth; a giggle; and back to the book before anybody sees.
static func _whisper(p: PackedVector3Array, r: Anim.Rig, t: float, k: float) -> void:
	AnimsWork._study(p, r, t, k)
	var c := fposmod(k, 8.0)
	var a := Anim.hill(c, 0.6, 1.3, 4.6, 5.2)
	var side := 1.0 if r.seed % 2 == 0 else -1.0
	p[J.CHEST].z += side * 0.28 * a
	p[J.CHEST].x -= 0.1 * a
	p[J.HEAD] = p[J.HEAD].lerp(Vector3(-0.05, -side * 0.75, side * 0.12), a)
	Anim.reach(p, L if side > 0.0 else R, Vector3(side * 0.045, 0.37, 0.1), a, HEAD, 0.4)
	if a > 0.3:
		var gig := Anim.hill(c, 3.2, 3.5, 4.4, 4.8)
		p[J.EXPR].x = 5.0 if gig > 0.3 else 2.0
		p[J.FACE].y = 0.3 + gig * 0.5
		p[J.HIPS].y += gig * absf(sin(t * 14.0)) * 0.004

# ---------- the training ground ----------

## Kuda-kuda: the horse stance held low, a punch from the hip with a shout, the other fist drawn back.
static func _punch(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := fposmod(t, 2.4)
	var n := int(c / 1.2)
	var q := c - n * 1.2
	var out := Anim.hill(q, 0.1, 0.2, 0.62, 0.86)
	var settle := Anim.bump(q, 0.1, 0.4)
	var s := 1.0 if n == 0 else -1.0
	p[J.HIPS] = Vector3(0, -0.046 - settle * 0.006, 0)
	p[J.FOOT_L] = Vector3(0.045, 0, 0)
	p[J.FOOT_R] = Vector3(-0.045, 0, 0)
	p[J.LEG_L] = Vector3(0, 0.75, 0.2)
	p[J.LEG_R] = Vector3(0, 0.75, 0.2)
	p[J.HIPR] = Vector3(0, -s * out * 0.18, 0)
	p[J.CHEST] = Vector3(0.03, -s * out * 0.38, 0)
	p[J.HEAD] = Vector3(-0.03, s * out * 0.5, 0)
	var fist := Vector3(0.03, 0.27, 0.24)
	var hip := Vector3(0.095, 0.2, 0.03)
	Anim.hand(p, L, hip.lerp(fist, out if n == 0 else 0.0), CHEST, 0.35)
	Anim.hand(p, R, Vector3(-hip.x, hip.y, hip.z).lerp(Vector3(-fist.x, fist.y, fist.z), out if n == 1 else 0.0), CHEST, 0.35)
	p[J.HND_L] = Vector3(0, 0, 1.2)
	p[J.HND_R] = Vector3(0, 0, -1.2)
	var shout := Anim.hill(q, 0.14, 0.2, 0.4, 0.5)
	p[J.EXPR].x = 2.0 if shout > 0.3 else 0.0
	p[J.FACE].y = shout

## A step, the knee up, the foot snapped out and back, down again on guard; then the other leg.
static func _kick(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := fposmod(t, 3.2)
	var n := int(c / 1.6)
	var q := c - n * 1.6
	var knee := Anim.hill(q, 0.25, 0.5, 0.95, 1.2)
	var snap := Anim.hill(q, 0.5, 0.62, 0.72, 0.9)
	var s := 1.0 if n == 0 else -1.0
	var lift := Vector3(-s * 0.02, knee * 0.075 + snap * 0.04, 0.02 + knee * 0.03 + snap * 0.11)
	p[J.HIPS] = Vector3(s * knee * 0.012, -0.022 + knee * 0.01, -snap * 0.012)
	p[J.HIPR] = Vector3(-snap * 0.2, s * 0.25 * (1.0 - knee), 0)
	p[J.CHEST] = Vector3(0.08 - snap * 0.3, -s * 0.2, 0)
	p[J.HEAD] = Vector3(snap * 0.12, s * 0.3, 0)
	p[J.FOOT_L] = Vector3(0.014, 0, -0.02)
	p[J.FOOT_R] = Vector3(-0.014, 0, -0.02)
	if n == 0:
		p[J.FOOT_R] += Vector3(0, lift.y, 0.02 + lift.z)
	else:
		p[J.FOOT_L] += Vector3(0, lift.y, 0.02 + lift.z)
	p[J.LEG_L] = Vector3(0, 0.4, 0.2)
	p[J.LEG_R] = Vector3(0, 0.4, 0.2)
	Anim.arm(p, L, 1.0, 0.4, 0.15, 1.1 - snap * 0.3)
	Anim.arm(p, R, 0.9, 0.4, 0.15, 1.2 - snap * 0.3)
	var shout := Anim.hill(q, 0.52, 0.6, 0.8, 0.9)
	p[J.EXPR].x = 2.0 if shout > 0.3 else 0.0
	p[J.FACE].y = shout

## Two who spar, face to face on the shared clock: one strikes (not to hurt) and the other meets it with the
## blade, then the other way round. `off` 0 for the one, 0.5 for the other.
static func _spar(p: PackedVector3Array, r: Anim.Rig, t: float, k: float, off: float) -> void:
	var c := fposmod(t / SPAR + off, 1.0) * SPAR
	var on := fposmod(c, SPAR * 0.5)
	if on > 0.52:   # blade on blade: both stand still for a blink
		c -= minf(on - 0.52, 0.08)
	if c < SPAR * 0.5:
		AnimsCore._attack(p, r, t, clampf(c - 0.25, 0.0, 0.62))
	else:
		AnimsFight._parry(p, r, t, clampf(c - SPAR * 0.5 - 0.25 - Later.of("fight").CONTACT["attack"] + 0.04, 0.0, 0.4))

# ---------- home from the tavern ----------

## He stops in the road for the best bit of the song: an arm flung wide, the head back, swaying.
static func _sing(p: PackedVector3Array, r: Anim.Rig, t: float, k: float) -> void:
	var a := Anim.hill(k, 0.0, 0.6, 3.3, 4.0)
	var sway := sin(t * 2.1)
	p[J.HIPS] = Vector3(sway * 0.016, -0.012, 0)
	p[J.HIPR] = Vector3(0, 0, -sway * 0.1)
	p[J.CHEST] = Vector3(-0.16 * a, sway * 0.12, -sway * 0.12)
	p[J.HEAD] = Vector3(-0.3 * a, -sway * 0.15, sway * 0.12)
	p[J.FOOT_L] = Vector3(0.03, 0, 0)
	p[J.FOOT_R] = Vector3(-0.03, 0, 0.01)
	Anim.arm(p, R, 1.3 + sway * 0.25, 0.9 * a + 0.2, 0.0, 0.3)
	Anim.reach(p, L, Vector3(0.05, 0.25, 0.1), a, CHEST, 0.3)   # a hand on the heart
	var o := absf(sin(t * 3.3)) * a
	p[J.EXPR].x = 5.0 if o > 0.25 else 1.0
	p[J.FACE] = Vector3(0.6 * a, o, 0.7 * a)

## A foot catches: the body pitches forward, the arms windmill, two quick steps save it, and he stands blinking.
static func _stumble(p: PackedVector3Array, r: Anim.Rig, t: float, k: float) -> void:
	var fall := Anim.hill(k, 0.0, 0.3, 0.6, 1.1)
	var mill := Anim.hill(k, 0.1, 0.3, 0.9, 1.2)
	var st := Anim.hill(k, 1.1, 1.3, 1.7, 1.9)
	var w := k * 16.0
	p[J.HIPS] = Vector3(0, -0.014 - fall * 0.02, fall * 0.03)
	p[J.HIPR] = Vector3(fall * 0.25, 0, sin(w * 0.5) * 0.08 * mill)
	p[J.CHEST] = Vector3(fall * 0.5 - st * 0.08, sin(w * 0.5) * 0.2 * mill, 0)
	p[J.HEAD] = Vector3(-fall * 0.2, 0, 0)
	p[J.FOOT_L] = Vector3(0.02, maxf(0.0, sin(w)) * 0.03 * mill, 0.04 * fall)
	p[J.FOOT_R] = Vector3(-0.02, maxf(0.0, -sin(w)) * 0.03 * mill, -0.03 * fall)
	Anim.arm(p, L, 1.2 * mill + sin(w) * 0.9 * mill, 0.5 + 0.5 * mill, 0.0, 0.3)
	Anim.arm(p, R, 1.2 * mill - sin(w) * 0.9 * mill, 0.5 + 0.5 * mill, 0.0, 0.3)
	p[J.FACE] = Vector3(0.0, fall, 1.0 - st * 0.5)
	p[J.EXPR].x = 3.0 if fall > 0.2 else 0.0

## One too many. He turns aside, bends over with his hands on his knees, and it comes up, twice; then he
## straightens slowly, wipes his mouth on the back of his hand, and looks as if nothing had happened.
## (Fx.sick is thrown by Agents at RETCH_AT.)
const RETCH_AT := [1.55, 2.6]
static func _retch(p: PackedVector3Array, r: Anim.Rig, t: float, k: float) -> void:
	var over := Anim.hill(k, 0.4, 1.2, 3.3, 4.2)
	var heave := Anim.bump(k, 1.3, 1.8) + Anim.bump(k, 2.35, 2.85)
	var wipe := Anim.hill(k, 4.1, 4.5, 5.0, 5.4)
	var sway := sin(t * 1.9) * (1.0 - over)
	p[J.HIPS] = Vector3(sway * 0.012, -0.016 - over * 0.022, -over * 0.035)
	p[J.HIPR] = Vector3(over * 0.45, 0, -sway * 0.08)
	p[J.CHEST] = Vector3(over * 0.55 + heave * 0.2, 0, -sway * 0.1)
	p[J.HEAD] = Vector3(over * 0.2 + heave * 0.3 - wipe * 0.1, 0, sway * 0.1)
	p[J.FOOT_L] = Vector3(0.04, 0, 0.01)
	p[J.FOOT_R] = Vector3(-0.04, 0, 0.0)
	p[J.LEG_L] = Vector3(0, 0.5 * over, 0.2)
	p[J.LEG_R] = Vector3(0, 0.5 * over, 0.2)
	Anim.reach(p, L, Vector3(0.05, 0.105, 0.075), over, HIPS, 0.5)
	Anim.reach(p, R, Vector3(-0.05, 0.105, 0.075), over * (1.0 - wipe), HIPS, 0.5)
	Anim.reach(p, R, Vector3(-0.02 + sin(k * 9.0) * 0.02, 0.37, 0.105), wipe, HEAD, 0.4)
	p[J.FACE] = Vector3(clampf(over + heave, 0.0, 1.0), heave, 0.0)
	p[J.EXPR].x = 3.0 if heave > 0.25 else 4.0
	if wipe > 0.5 or k > 5.2:
		Anim.mood(p, "calm")
