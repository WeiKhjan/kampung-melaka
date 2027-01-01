class_name AnimsWait
extends RefCounted
## People who wait, look on or listen, in a crowd above all: nobody in step with the neighbour, and everybody stands in a way
## of their own, which changes now and then. Anim.pose asks here for whatever somebody does "loosely" (LOOSE); everything else
## (work, dances, what two or more do together) stays on the clock it has.
##   - each has a moment of their own in such a movement, and takes it up a little later than the next one (late)
##   - standing about: on one foot with a hand on the hip, the hands behind the back, arms folded, shading the eyes, a palm
##     fan; a child hops or swings about with its hands behind it, or holds a grown-up's hand (Heed says whose); the old
##     lean on their stick. In between what the animation itself has (a stretch, a clap, up on the toes).
##   - beside the dead and at prayer (Rig.hush) only quietly: the hands clasped, behind the back or at the sides, head bowed.
## A change of stance is eased like a change of animation, and the feet step into it (Tread). No dice: it goes by the figure's
## own number and time. Costs no more than the animation it stands in for.

const J := Anim.J
const L := Anim.L
const R := Anim.R
const BOTH := Anim.BOTH
const CHEST := Anim.CHEST
const HEAD := Anim.HEAD
const ROOT := Anim.ROOT

## 1 stands about (the stances below), 2 each in their own time, 3 the same but begun at once (talk goes with the words)
const LOOSE := {"idle": 1, "watch": 1, "listen": 1, "mourn": 1, "clap": 2, "cheer": 2, "laugh": 2, "wave": 2, "point": 2, "look_up": 2,
	"fireworks_watch": 2, "sit": 2, "sit_floor": 2, "sit_bench": 2, "squat": 2, "eat": 2, "drink": 2, "talk": 3}

enum { PLAIN, HIP, BACK, FOLD, SHADE, FAN, HOP, SWING, LEAN, CLASP, SIDES }
const NAMES := ["plain", "hip", "back", "fold", "shade", "fan", "hop", "swing", "lean", "clasp", "sides"]
const LATE := 0.7            # seconds within which a crowd takes up something new, each at a moment of their own
const SPAN := [7.0, 8.0]     # seconds somebody stands the same way: at least, and up to so many more

static var day := true       # the sun is up and it does not rain: eyes are shaded, fans are out (Heed)

## Seconds this person is ahead of the clock.
static func lag(r: Anim.Rig) -> float:
	return r.rnd(5) * 60.0 if r.seed != 0 else 0.0

## Still at what they did until now, although something else has begun?
static func late(r: Anim.Rig, anim: String, t: float) -> bool:
	if r.seed == 0 or not r.goes or r.loose == 0 or r.loose == 3:
		return false
	var c: int = LOOSE.get(anim, 0)
	if c == 0 or c == 3:
		return false
	if r.pend != anim:
		r.pend = anim
		r.pend_t = t + LATE * r.rnd(int(t) + 31)
	return t < r.pend_t and t > r.pend_t - 1.0

static func _pick(r: Anim.Rig, n: int) -> int:
	var c := r.rnd(n * 7 + 400)
	var leans := r.stick != "" and (r.ids[0] == r.stick or r.ids[1] == r.stick)
	if r.hush:
		return LEAN if leans else (CLASP if c < 0.45 else (BACK if c < 0.72 and r.ids[0] == "" else SIDES))
	if r.anim == "mourn":
		return PLAIN
	if leans:
		return LEAN if r.anim != "idle" or c < 0.6 else PLAIN
	var free := r.ids[0] == "" and r.ids[2] == "" and r.rest != "clasp"
	if r.ids[1] != "" or r.ids[2] != "":
		return PLAIN
	if not free:     # with the hoe, the basket, the beads in the right hand
		return HIP if c < 0.45 and not (r.rest in ["clasp", "hold", "fan", "cane", "proud", "ready"] and not r.tidy) else PLAIN
	var hat := r.head_w > 0.2 * r.head_s
	if r.age == 0:
		return HOP if c < 0.2 else (SWING if c < 0.45 else (HIP if c < 0.58 else (SHADE if c < 0.68 and day and not hat else PLAIN)))
	if c < 0.2:
		return HIP
	if c < 0.38:
		return BACK
	if c < 0.53:
		return FOLD
	if c < 0.65 and day and not hat:
		return SHADE
	if c < 0.77 and day and (r.female or r.age == 2):
		return FAN
	return HIP if c > 0.94 else PLAIN

## How they stand about just now. false: as the animation itself has it.
static func stand(p: PackedVector3Array, r: Anim.Rig, t: float) -> bool:
	if r.sit >= 0:
		return false
	var span := (SPAN[0] + SPAN[1] * r.rnd(6)) * (1.8 if r.hush else 1.0)
	var n := int(t / span)
	if n != r.w_n or r.hush != r.w_hush or r.anim != r.w_anim:
		var on := _pick(r, n)
		if on == r.w_on and n != r.w_n and on != PLAIN and not r.hush:   # (not the same again)
			on = _pick(r, n + 1000)
		if on != r.w_on and r.anim == r.w_anim and r.last > r.t0:
			if r.w_on == FAN:
				Anim._equip(r)
			Anim.ease_from(r, 0.5)
		if on == FAN:
			r.show("r", "palm_fan")
		r.w_n = n
		r.w_hush = r.hush
		r.w_anim = r.anim
		r.w_on = on
	if r.w_on == PLAIN:
		return false
	var c := t - n * span
	# on one foot, and after a while on the other
	var one := 1.0 if r.rnd(n + 50) < 0.5 else -1.0
	var turn := smoothstep(span * 0.55, span * 0.55 + 1.1, c)
	var w := lerpf(one, -one, turn) if r.rnd(n + 51) < 0.6 else one
	if r.w_on == BACK or r.hush:
		w *= 0.45
	var br := sin(t * 1.3)
	p[J.HIPS] = Vector3(w * 0.015, -0.004 - absf(w) * 0.003, 0)
	p[J.HIPR] = Vector3(0, w * 0.06, w * 0.075)
	p[J.CHEST] = Vector3(br * 0.008, -w * 0.05, -w * 0.11)
	p[J.HEAD] = Vector3(0.01, 0, w * 0.05 + sin(t * 0.43) * 0.03)
	var l := maxf(0.0, -w)    # the free leg, its knee bent, a little before the other
	var q := maxf(0.0, w)
	p[J.FOOT_L] = Vector3(0.006 * l, 0, 0.02 * l)
	p[J.FOOT_R] = Vector3(-0.006 * q, 0, 0.02 * q)
	p[J.LEG_L] = Vector3(0, 0.22 + 0.2 * l, 0.1 + 0.25 * l)
	p[J.LEG_R] = Vector3(0, 0.22 + 0.2 * q, 0.1 + 0.25 * q)
	var side := L if r.ids[0] != "" or r.rnd(n + 52) < 0.5 else R
	var s := 1.0 if side == L else -1.0
	if r.ids[0] != "" and not (r.w_on in [FAN, LEAN]):
		AnimsCore._rest(p, r, t)
	else:
		Anim.arm(p, BOTH, 0.03 + br * 0.015, 0.13, 0.08, 0.22)
	match r.w_on:
		HIP:
			Anim.hand(p, side, Vector3(s * 0.112, 0.182, 0.04), CHEST, 1.0)
		BACK:
			Anim.hand(p, L, Vector3(0.08, 0.164, -0.08), CHEST, 1.0)   # (as far round as the short arms go: farther, and the shoulders stick up)
			Anim.hand(p, R, Vector3(-0.08, 0.164, -0.08), CHEST, 1.0)
			p[J.CHEST].x -= 0.05
			# up on the toes and down again, once in a while
			var up := Anim.bump(fposmod(c, 5.0), 3.2, 4.3) * (0.0 if r.hush else 1.0)
			p[J.HIPS].y += up * 0.012
			p[J.FOOT_L].y = up * 0.012
			p[J.FOOT_R].y = up * 0.012
			p[J.LEG_L].x = up * 0.5
			p[J.LEG_R].x = up * 0.5
		FOLD:
			if r.female:   # one hand round the other elbow
				Anim.hand(p, side, Vector3(-s * 0.1, 0.212, 0.075), CHEST, 0.45)
			else:
				Anim.hand(p, L, Vector3(-0.05, 0.236, 0.118), CHEST, 0.6)
				Anim.hand(p, R, Vector3(0.046, 0.22, 0.126), CHEST, 0.6)
		SHADE:   # a hand over the eyes for a while, looking for something
			var e := Anim.hill(c, 0.3, 0.9, minf(5.2, span - 1.6), minf(6.0, span - 0.8))
			Anim.reach(p, side, Vector3(s * 0.062, 0.487, 0.15), e, HEAD, 0.75)
			p[J.HND_L + side * 5] = Vector3(0.25, 0, s * 0.9) * e
			p[J.CHEST].x += 0.05 * e
			p[J.HEAD] += Vector3(-0.05, sin(c * 0.9) * 0.12, 0) * e
			p[J.FACE].x = maxf(p[J.FACE].x, 0.22 * e)
			Anim.hand(p, 1 - side, Vector3(-s * 0.112, 0.182, 0.04), CHEST, 1.0)
		FAN:
			var on := smoothstep(-0.5, 0.0, sin(t * 0.8))
			var f := sin(t * 8.5) * on
			Anim.hand(p, R, Vector3(-0.085, 0.262 + on * 0.018, 0.12), CHEST, 0.3)
			p[J.ITEM_R] = Vector3(-0.2 + f * 0.32, -0.82, -0.22)
			p[J.HEAD].x -= 0.05 * on
			Anim.hand(p, L, Vector3(0.0, 0.198, 0.102), CHEST, 0.3)
		HOP:     # a few hops on both feet, a rest, a few more
			var g := fposmod(c, 3.4)
			var h := absf(sin(g * PI / 0.42)) if g < 1.68 else 0.0
			p[J.HIPS] = Vector3(0, h * 0.04 - (0.01 if g < 1.68 else 0.004), 0)
			p[J.HIPR] = Vector3.ZERO
			p[J.CHEST] = Vector3(0.04 - h * 0.08, 0, 0)
			p[J.FOOT_L] = Vector3(0, h * 0.034, 0)
			p[J.FOOT_R] = Vector3(0, h * 0.034, 0)
			p[J.LEG_L].x = h * 0.55
			p[J.LEG_R].x = h * 0.55
			Anim.arm(p, BOTH, 0.25 + h * 0.3, 0.35 + h * 0.35, 0.0, 0.5)
			p[J.EXPR].x = 5.0 if g < 1.68 else 1.0
		SWING:   # hands behind it, turning from side to side
			var v := sin(t * 2.1)
			Anim.hand(p, L, Vector3(0.08, 0.16, -0.078), CHEST, 1.0)
			Anim.hand(p, R, Vector3(-0.08, 0.16, -0.078), CHEST, 1.0)
			p[J.HIPR].y = v * 0.28
			p[J.CHEST] = Vector3(-0.05, v * 0.22, 0)
			p[J.HEAD].y = -v * 0.3
		CLASP:
			Anim.hand(p, R, Vector3(-0.012, 0.19, 0.115), CHEST, 0.3)
			Anim.hand(p, L, Vector3(0.02, 0.184, 0.107), CHEST, 0.3)
	if r.hush:
		p[J.CHEST].x += 0.07
		p[J.HEAD] = Vector3(0.2 + br * 0.012, 0, 0.02)
		p[J.FACE] = Vector3(0.4, 0, 0.1)
		p[J.EXPR] = Vector3(0, 0, 0.5)
	return true

## Hand in hand: that arm goes to where the two hands meet (Heed), whatever else they do.
static func hold(p: PackedVector3Array, r: Anim.Rig, dt: float) -> void:
	r.clasp_w = move_toward(r.clasp_w, 1.0 if r.clasp_on else 0.0, dt * 2.5)
	if r.clasp_w <= 0.0 or r.ids[1 - r.clasp_side] != "" or r.ids[2] != "":
		return
	Anim.reach(p, r.clasp_side, r.clasp, smoothstep(0.0, 1.0, r.clasp_w), ROOT, 0.1)
