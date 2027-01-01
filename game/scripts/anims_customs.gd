class_name AnimsCustoms
extends RefCounted
## Everyday manners between two people (see Customs and docs/CUSTOMS.md): the hand of an elder taken in both hands and
## touched with the brow, a clasp of hands that ends on the heart, a bow with fist in palm, a cup or the betel box held
## out with both hands, the feet of an elder touched for a blessing, a small bow in passing, the shoes left at the ladder.
##
## Two people play two of these on one clock (both start at 0). Customs tells each of them, every step, where the other
## is, in their own ROOT space:
##   r.cue    the point where the hands meet (or, where nothing is touched, the other's chest),
##   r.cue2   a second point: the crown of the bowed head for the hand that blesses, the feet for the one who bends down.
## So the hands truly meet whatever the two heights are, and whichever way the two are turned: everyone here stands a
## little open to the camera and turns the body, not the feet, to the other (`_tw`).

const J := Anim.J
const L := Anim.L
const R := Anim.R
const BOTH := Anim.BOTH
const CHEST := Anim.CHEST
const ROOT := Anim.ROOT
const UP := Vector3.UP

const T_PASS := 2.3                       # give and take: the moment the thing changes hands
const KISS := Vector3(0, 0.385, 0.115)     # the nose and lips, on the resting figure (the arms are short: the brow itself is out of their reach)
const KISS_UP := 0.012                    # the brow comes to rest this far above the hand that is held
const W_HIP := 0.15                       # how a bow is shared out: hips, waist, neck
const W_CHEST := 0.3
const W_HEAD := 0.55
const APART := 0.5                      # greeting without touching: the body turns only so far to the other, the rest stays to the camera
const REACH := 0.18                      # a hand gets this far from its shoulder without strain
const HEART := Vector3(0.012, 0.248, 0.1) # the right hand on the heart (CHEST space)

static func install() -> void:
	Anim.register_item("cs_cup", _cup, "both")
	Anim.register_item("cs_tepak", _tepak, "both")
	Anim.register_item("cs_wine", _wine, "both")
	Anim.register_item("cs_water", _water, "both")
	Anim.register_item("cs_dish", _dish, "both")
	Anim.register_item("cs_basket", _basket, "both")
	Anim.register_item("cs_sandal", _sandals.bind(1), "prop")
	Anim.register_item("cs_sandals", _sandals.bind(2), "prop")
	Anim.register("cs_cium", {"fn": _cium, "len": 6.6, "face": "happy"})
	Anim.register("cs_restu", {"fn": _restu, "len": 6.6, "face": "happy"})
	Anim.register("cs_salam", {"fn": _salam, "len": 4.5, "face": "happy"})
	Anim.register("cs_hail", {"fn": _hail.bind(0.0), "len": 3.6, "face": "happy"})
	Anim.register("cs_reply", {"fn": _hail.bind(0.7), "len": 3.6, "face": "happy"})
	Anim.register("cs_yi", {"fn": _yi, "len": 5.2, "face": "happy"})
	Anim.register("cs_yi_back", {"fn": _hail.bind(1.7), "len": 5.2, "face": "happy"})
	# what is held out with both hands: [kind, item, half its width in the hands]
	for e: Array in [["tea", 1, "cs_cup", 0.02], ["wine", 1, "cs_wine", 0.022], ["water", 1, "cs_water", 0.024], ["dish", 0, "cs_dish", 0.042],
			["load", 3, "cs_basket", 0.05], ["sirih", 2, "cs_tepak", 0.046]]:
		Anim.register("cs_give_" + str(e[0]), {"fn": _give.bind(e[1], e[2], e[3]), "len": 6.4, "face": "happy"})
		Anim.register("cs_take_" + str(e[0]), {"fn": _take.bind(e[1], e[2], e[3]), "len": 6.4, "face": "happy"})
	Anim.register("cs_pada", {"fn": _pada, "len": 7.0, "face": "calm"})
	Anim.register("cs_asirvad", {"fn": _asirvad, "len": 7.0, "face": "happy"})
	Anim.register("cs_lalu", {"fn": _lalu, "len": 0.62, "stride": 0.24, "rate_max": 3.0, "pace": 0.45, "face": "calm"})
	Anim.register("cs_nod", {"fn": _nod, "len": 2.4, "face": "happy", "items": {"r": "@stick"}})   # (an elder bows over the stick)
	Anim.register("cs_shoes", {"fn": _shoes, "len": 7.0, "face": "happy"})
	Anim.register("cs_invite", {"fn": _invite, "len": 7.0, "face": "happy"})

# ---------- the things that are held out ----------

static func _cup() -> ArrayMesh:   # a small porcelain cup on its saucer
	var b := MB.new()
	b.cyl(0.03, 0.022, 0.006, 0, -0.012, 0, Color(0.93, 0.93, 0.9), MB.GLAZE, 10)
	b.cyl(0.019, 0.013, 0.026, 0, -0.006, 0, Color(0.95, 0.95, 0.93), MB.GLAZE, 10)
	b.cyl(0.0195, 0.0195, 0.004, 0, 0.014, 0, Color(0.25, 0.4, 0.7), MB.GLAZE, 10)
	b.cyl(0.015, 0.015, 0.002, 0, 0.0195, 0, Color(0.55, 0.33, 0.14), MB.COL, 8)
	return b.build()

static func _tepak() -> ArrayMesh:   # the betel box: brass, with its little pots, the folded leaves on top
	var b := MB.new()
	var brass := Color(0.82, 0.63, 0.22)
	b.box(0.11, 0.022, 0.06, 0, -0.016, 0, brass, MB.GOLD)
	b.box(0.118, 0.006, 0.068, 0, -0.02, 0, brass.darkened(0.2), MB.GOLD)
	for k in 3:
		b.cyl(0.011, 0.012, 0.014, -0.03 + k * 0.03, 0.006, -0.012, brass.lightened(0.15), MB.GOLD, 8)
	for k in 4:
		b.box(0.022, 0.004, 0.03, -0.03 + k * 0.02, 0.006 + k * 0.002, 0.012, Color(0.18, 0.5, 0.2).lightened(0.06 * k), MB.COL, Vector3(0, 0.2 * k, 0.12))
	b.sph(0.008, 0.036, 0.012, 0.016, Color(0.7, 0.36, 0.14), MB.COL)
	return b.build()

static func _wine() -> ArrayMesh:   # rice wine in a cup cut from bamboo
	var b := MB.new()
	b.cyl(0.02, 0.019, 0.05, 0, -0.022, 0, Color(0.7, 0.66, 0.36), MB.WOOD, 9)
	b.cyl(0.0205, 0.0205, 0.004, 0, -0.024, 0, Color(0.5, 0.45, 0.22), MB.WOOD, 9)
	b.cyl(0.016, 0.016, 0.002, 0, 0.0265, 0, Color(0.95, 0.92, 0.8), MB.COL, 8)
	return b.build()

static func _water() -> ArrayMesh:   # water in half a coconut shell
	var b := MB.new()
	b.sph(0.026, 0, 0.004, 0, Color(0.36, 0.25, 0.16), MB.WOOD, Vector3(1, 0.62, 1), 10, 5)
	b.cyl(0.022, 0.022, 0.002, 0, 0.008, 0, Color(0.72, 0.84, 0.9), MB.COL, 9)
	return b.build()

static func _dish() -> ArrayMesh:   # a plate of something good under a cloth, a few pieces showing
	var b := MB.new()
	b.cyl(0.05, 0.036, 0.008, 0, -0.014, 0, Color(0.9, 0.88, 0.8), MB.GLAZE, 12)
	b.sph(0.04, 0, -0.004, -0.004, Color(0.86, 0.3, 0.26), MB.CLOTH, Vector3(1, 0.42, 0.9), 10, 5)
	for k in 4:
		b.sph(0.011, -0.027 + k * 0.018, 0.0, 0.031, [Color(0.3, 0.62, 0.3), Color(0.95, 0.85, 0.5), Color(0.85, 0.5, 0.6), Color(0.3, 0.62, 0.3)][k], MB.COL, Vector3(1, 0.7, 1), 7, 4)
	return b.build()

static func _basket() -> ArrayMesh:   # an old woman's marketing: a basket with greens and a gourd
	var b := MB.new()
	b.cyl(0.058, 0.044, 0.06, 0, -0.04, 0, Color(0.72, 0.56, 0.32), MB.WEAVE, 10)
	b.torus(0.058, 0.005, 0, 0.02, 0, Color(0.55, 0.4, 0.22), MB.WEAVE, 12, 5, Vector3(PI * 0.5, 0, 0))
	for k in 5:
		b.frond(0.06, 0.018, 0.25, -0.02 + k * 0.01, 0.018, -0.01, k * 1.3, 0.9, Color(0.25, 0.55, 0.22))
	b.sph(0.02, 0.022, 0.026, 0.016, Color(0.9, 0.72, 0.3), MB.COL, Vector3(1, 0.8, 1), 8, 5)
	return b.build()

static func _sandals(n: int) -> ArrayMesh:   # left at the foot of the ladder, side by side, toes to the house
	var b := MB.new()
	for k in n:
		var x := -0.016 + k * 0.032
		b.box(0.03, 0.007, 0.062, x * 1.2, 0.0, 0, Color(0.62, 0.45, 0.26), MB.WOOD)
		b.box(0.032, 0.005, 0.01, x * 1.2, 0.007, 0.012, Color(0.8, 0.22, 0.18), MB.CLOTH)
	return b.build()

# ---------- what they share ----------

## Seconds since the two began (the personal tempo taken out again: both are on one clock).
static func _c(r: Anim.Rig, t: float) -> float:
	return t / r.tempo

## Where the other is; for a figure on a review sheet, just in front.
static func _m(r: Anim.Rig) -> Vector3:
	return r.cue if r.cue != Vector3.ZERO else Vector3(0, 0.24, 0.17)

## How far the body turns to the other while the feet stay as they stand.
static func _tw(m: Vector3) -> float:
	return clampf(atan2(m.x, m.z), -0.7, 0.7)

static func _rx(v: Vector3, a: float) -> Vector3:
	var c := cos(a)
	var s := sin(a)
	return Vector3(v.x, v.y * c - v.z * s, v.y * s + v.z * c)

## A bow of `beta` radians in all, shared between hips, waist and neck, the knees giving by `drop`, towards `tw`.
static func _bend(p: PackedVector3Array, beta: float, drop: float, tw: float) -> void:
	p[J.HIPS] = Vector3(0, -drop, -beta * 0.03).rotated(UP, tw)
	p[J.HIPR] = Vector3(beta * W_HIP, tw, 0)
	p[J.CHEST] = Vector3(beta * W_CHEST, 0, 0)
	p[J.HEAD] = Vector3(beta * W_HEAD, 0, 0)

## Where the brow is after such a bow (before the turn), for a head of that size.
static func kiss_at(beta: float, drop: float, head_s: float) -> Vector3:
	var v := _rx((KISS - Anim.P_NECK) * head_s, beta * W_HEAD)
	v = _rx(Anim.P_NECK - Anim.P_WAIST + v, beta * W_CHEST)
	v = _rx(Anim.P_WAIST - Anim.P_HIP + v, beta * W_HIP)
	return Anim.P_HIP + Vector3(0, -drop, -beta * 0.03) + v

## The bow that brings the brow down to height y: (radians, how much the knees give). A small child before a tall
## elder hardly bends; a grown son bows low and gives at the knees.
static func bow_for(y: float, head_s: float) -> Vector2:
	var drop := clampf((kiss_at(0.0, 0.0, head_s).y - y) * 0.3, 0.0, 0.05)
	var lo := 0.0
	var hi := 1.7
	for k in 12:
		var mid := (lo + hi) * 0.5
		if kiss_at(mid, drop, head_s).y > y:
			lo = mid
		else:
			hi = mid
	return Vector2((lo + hi) * 0.5, drop)

## How far in front of their own feet the brow of somebody ends who bows down to a hand held at height y.
static func kiss_z(y: float, head_s: float) -> float:
	var s := bow_for(y + KISS_UP, head_s)
	return kiss_at(s.x, s.y, head_s).z

## How far somebody must lean forward (radians) for a hand to reach point q before them (ROOT space, turned to
## face it; side: 1 left hand, -1 right).
static func _lean_for(q: Vector3, side: float, most := 0.75) -> float:
	var a := 0.0
	while a < most:
		var sh := Vector3(0.093 * side, Anim.P_HIP.y + 0.155 * cos(a), 0.155 * sin(a) - 0.03 * a)
		if sh.distance_to(q) < REACH:
			break
		a += 0.05
	return a

## Hands held out to somebody are held out by people who stand upright, the head a little back: wide heads would meet sooner than
## the hands do. The stoop of the old, which comes on top of every movement (Anim.pose), is taken out again so far (k).
static func _upright(p: PackedVector3Array, r: Anim.Rig, k: float) -> void:
	if r.stoops:
		p[J.CHEST].x -= 0.2 * k
		p[J.HEAD].x += 0.13 * k
	p[J.HIPS] += Vector3(0, 0, 0.028 * k).rotated(UP, p[J.HIPR].y)   # (the hips forward and the chest back: the shoulders come nearer, the head does not)
	p[J.CHEST].x -= 0.08 * k
	p[J.HEAD].x -= 0.02 * k

static func _feet(p: PackedVector3Array) -> void:
	p[J.LEG_L] = Vector3(0, 0.15, 0.05)
	p[J.LEG_R] = Vector3(0, 0.15, 0.05)

## The right hand comes to rest on the heart, with a small nod: how a salam ends.
static func _heart(p: PackedVector3Array, w: float) -> void:
	Anim.reach(p, R, HEART, w, CHEST, 0.45)
	p[J.HEAD].x += 0.12 * w
	p[J.FACE].x = maxf(p[J.FACE].x, 0.6 * w)

# ---------- salam cium tangan ----------

## The younger one: both hands out for the elder's hand, a step of the body towards it, the brow lowered onto it, a
## breath there with the eyes shut; then up, the hand let go, and one's own hand to the heart.
static func _cium(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := _c(r, t)
	var m := _m(r)
	var tw := _tw(m)
	_feet(p)
	var sol := bow_for(m.y + KISS_UP, r.head_s)
	var ask := Anim.seg(c, 0.2, 1.0)
	var bow := Anim.hill(c, 1.3, 2.2, 3.9, 4.7)
	var lean := ask * 0.5 * (1.0 - Anim.seg(c, 4.6, 5.3))   # leaning in for the hand is the first half of the bow
	var b := maxf(bow, lean)
	_bend(p, sol.x * b, sol.y * b, tw)
	var w := ask * (1.0 - Anim.seg(c, 4.5, 5.0))
	# (the elder's hand lies on the two that hold it, a little nearer to oneself)
	Anim.reach(p, R, m + Vector3(-0.012, -0.008, -0.004).rotated(UP, tw), w, ROOT, 0.25)
	Anim.reach(p, L, m + Vector3(0.013, -0.005, -0.006).rotated(UP, tw), w, ROOT, 0.25)
	var up := clampf((m.y - 0.24) * 3.0, 0.0, 0.32)   # a child looks up at the elder first, and again afterwards
	p[J.HEAD].x -= up * (1.0 - bow) * (0.4 + 0.6 * ask)
	p[J.FACE] = Vector3(bow, 0, 0.3 * (1.0 - bow))
	p[J.EXPR].x = 1.0
	var heart := Anim.hill(c, 4.9, 5.4, 6.0, 6.45)
	if heart > w:
		p[J.IK_L].x = 0.0
		_heart(p, heart)

## The elder: the right hand given, low enough for the one who asks; the left laid on the bowed head and resting there;
## a word of blessing; and the hand to the heart in turn.
static func _restu(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := _c(r, t)
	var m := _m(r)
	var tw := _tw(m)
	_feet(p)
	var give := Anim.hill(c, 0.5, 1.15, 4.5, 5.05)
	var pat := Anim.hill(c, 2.2, 2.9, 3.5, 3.95)   # (lifted again before the head comes up)
	var low := clampf((0.52 - r.cue2.y) * 1.3, 0.05, 0.13) if r.cue2 != Vector3.ZERO else 0.1
	# the hand is laid on the near side of the head (her own left): it need not reach across, and it is seen
	var on := r.cue2 + Vector3(0.045, -0.012, 0).rotated(UP, tw)
	var grown := m.y > 0.24   # a grown son or daughter: their head is out of reach; both hands close over theirs instead
	var lean := _lean_for(on.rotated(UP, -tw), 1.0, 0.1) * pat if r.cue2 != Vector3.ZERO and not grown else 0.0
	p[J.HIPS] = Vector3(0, 0, -0.014 * give - 0.03 * lean).rotated(UP, tw)
	p[J.HIPR] = Vector3(0.07 * give + 0.4 * lean, tw, 0)
	p[J.CHEST] = Vector3(0.03 * give + 0.6 * lean, 0, 0)
	p[J.HEAD] = Vector3(low * give + 0.05 * pat, 0, 0.07 * pat)
	_upright(p, r, give)
	if grown:   # (who bows down to it is tall: a little more of the same)
		p[J.HIPS] += Vector3(0, 0, 0.04 * give).rotated(UP, tw)
		p[J.CHEST].x -= 0.15 * give
	Anim.reach(p, R, m, give, ROOT, 0.2)
	p[J.HND_R] = Vector3(0.35 * give, 0, 0)
	if grown:
		Anim.reach(p, L, m + Vector3(0.008, 0.01, -0.01).rotated(UP, tw), pat, ROOT, 0.25)
	elif r.cue2 != Vector3.ZERO:
		# (the hand is lifted by the shoulder first and goes over to the head from there, and back the same way: a
		# straight way from the hip would lead through the head of a small child)
		var up := Anim.hill(c, 1.6, 2.2, 4.2, 4.8)
		var stroke := sin((c - 2.8) * 4.0) * 0.005 * pat
		var own := Vector3(0.105, 0.3, 0.075).rotated(UP, tw)
		Anim.reach(p, L, own.lerp(on + Vector3(0, 0.008, stroke), pat), up, ROOT, 0.3)
		p[J.HND_L] = Vector3(0.7 * pat, 0, 0)
	# two wide heads keep them apart (ElbowRoom): the shoulder goes after the hand, the head stays where it is
	var far := clampf((Vector2(m.x, m.z).length() - 0.17) * 9.0, 0.0, 0.05 if grown else 0.5) * give
	p[J.CHEST].y += far
	p[J.HEAD].y -= far
	p[J.FACE].x = 0.1 + 0.45 * pat
	p[J.EXPR].x = 1.0
	if c > 3.7 and c < 5.2:
		Anim.talk(p, t)
	var heart := Anim.hill(c, 5.0, 5.5, 6.0, 6.45)
	if heart > give:
		_heart(p, heart)

## Two grown people of the same standing: both hands out, a light clasp without a grip, then the right hand to the heart.
static func _salam(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := _c(r, t)
	var m := _m(r)
	var tw := _tw(m)
	_feet(p)
	var out := Anim.hill(c, 0.3, 1.0, 2.3, 2.9)
	var heart := Anim.hill(c, 2.75, 3.25, 3.8, 4.3)
	p[J.HIPS] = Vector3(0, 0, -0.01 * out).rotated(UP, tw)
	p[J.HIPR] = Vector3(0.05 * out, tw, 0)
	p[J.CHEST] = Vector3(0.03 * out + 0.08 * heart, 0, 0)
	_upright(p, r, out)
	Anim.reach(p, R, m + Vector3(-0.005, -0.002, -0.003).rotated(UP, tw), out, ROOT, 0.2)
	Anim.reach(p, L, m + Vector3(0.016, 0.004, -0.012).rotated(UP, tw), out, ROOT, 0.2)
	p[J.EXPR].x = 1.0
	if c > 0.9 and c < 2.4:
		Anim.talk(p, t)
	if heart > out:
		p[J.IK_L].x = 0.0
		_heart(p, heart)

# ---------- a greeting without touching, each in their own way ----------

## Rig.way: 1 the hand on the heart and a nod, 2 fist in palm, 3 palms together, 0 a raised hand and a nod.
## `delay`: the one who answers begins a moment later, watching the other first.
static func _hail(p: PackedVector3Array, r: Anim.Rig, t: float, k: float, delay: float) -> void:
	var c := _c(r, t) - delay
	var tw := _tw(_m(r)) * APART
	_feet(p)
	p[J.EXPR].x = 1.0
	if c > 0.0:
		var ph := clampf(c / 2.8, 0.0, 1.0)
		if r.way == 1:
			var e := Anim.hill(ph, 0.06, 0.26, 0.78, 0.96)
			var bow := Anim.hill(ph, 0.2, 0.42, 0.6, 0.82)
			Anim.reach(p, R, HEART, e, CHEST, 0.45)
			p[J.CHEST].x = 0.2 * bow
			p[J.HEAD].x = 0.16 * bow
			p[J.FACE].x = bow * 0.8
			p[J.ARM_L].x = 0.05
		else:
			var keep := r.ph
			r.ph = ph
			AnimsCore._greet(p, r, t, k)
			r.ph = keep
	p[J.HIPR].y += tw
	p[J.HIPS] = p[J.HIPS].rotated(UP, tw)

## A Chinese child before an elder: calls them first, then the joined hands rise to the brow and come down with a bow
## from the waist, held a breath.
static func _yi(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := _c(r, t)
	var tw := _tw(_m(r)) * APART
	_feet(p)
	var e := Anim.hill(c, 0.8, 1.4, 3.7, 4.3)
	var bow := Anim.hill(c, 1.5, 2.3, 3.1, 3.8)
	var y := 0.268 + 0.1 * e * (1.0 - bow) - 0.02 * bow
	Anim.reach(p, R, Vector3(-0.012, y, 0.142 + 0.02 * bow), e, CHEST, 0.6)
	Anim.reach(p, L, Vector3(0.016, y - 0.002, 0.152 + 0.02 * bow), e, CHEST, 0.6)
	p[J.HIPS] = Vector3(0, 0, -0.022 * bow).rotated(UP, tw)
	p[J.HIPR] = Vector3(0.16 * bow, tw, 0)
	p[J.CHEST] = Vector3(0.38 * bow, 0, 0)
	p[J.HEAD] = Vector3(0.12 * bow - 0.18 * (1.0 - bow) * Anim.hill(c, 0.0, 0.3, 1.2, 1.6), 0, 0)
	p[J.FACE].x = bow * 0.85
	p[J.EXPR].x = 1.0
	if (c > 0.15 and c < 0.85) or (c > 4.2 and c < 4.9):
		p[J.EXPR].x = 2.0 if sin(t * 15.0) > 0.0 else 1.0
		p[J.FACE].y = 0.45

# ---------- held out with both hands ----------

## kind: 0 a dish, taken with thanks; 1 a drink, sipped; 2 the betel box, which stays with the host; 3 an elder's load.
## The one who gives: the thing at the chest, then held out with both hands and a lowered head; hands home again.
static func _give(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float, kind: int, item: String, w: float) -> void:
	var c := _c(r, t)
	var m := _m(r)
	var tw := _tw(m)
	_feet(p)
	var stay := kind == 2
	var offer := Anim.seg(c, 0.6, 1.5)
	var back := Anim.seg(c, 4.4, 5.1) if stay else Anim.seg(c, T_PASS + 0.25, T_PASS + 0.9)
	var out := offer * (1.0 - back)
	var has := stay or c < T_PASS
	var hold := Vector3(0, 0.2 if kind == 3 else 0.215, 0.118).rotated(UP, tw)
	var ctr := hold.lerp(m, out)
	var low := 0.03 if kind >= 2 else 0.05   # respect: the head goes down as the hands go out
	p[J.HIPS] = Vector3(0, 0, -0.012 * out).rotated(UP, tw)
	p[J.HIPR] = Vector3(0.08 * out, tw, 0)
	p[J.CHEST] = Vector3(low * out, 0, 0)
	p[J.HEAD] = Vector3((0.1 if stay else 0.16) * out, 0, 0)
	_upright(p, r, out)
	p[J.FACE].x = 0.5 * out
	p[J.EXPR].x = 1.0
	r.show("both", item if has and (not stay or c < 5.7) else "")
	var grip := 1.0 if has else 1.0 - Anim.seg(c, T_PASS + 0.3, T_PASS + 1.0)
	if stay:
		grip = 1.0 - Anim.seg(c, 5.6, 6.2)
	Anim.reach(p, L, ctr + Vector3(w, 0, 0).rotated(UP, tw), grip, ROOT, 0.4)
	Anim.reach(p, R, ctr + Vector3(-w, 0, 0).rotated(UP, tw), grip, ROOT, 0.4)
	p[J.LOAD_P] = Vector3(0, -0.004, 0)
	if c > 0.8 and c < 2.0:
		Anim.talk(p, t)
	if not stay:
		var glad := Anim.hill(c, T_PASS + 1.0, T_PASS + 1.5, T_PASS + 2.6, T_PASS + 3.2)
		if r.way == 1 and glad > grip:
			p[J.IK_L].x = 0.0
			_heart(p, glad)
		else:
			p[J.HEAD].x += 0.2 * Anim.bump(c, T_PASS + 1.1, T_PASS + 2.0)

## The one who receives: both hands out under it, a small bow, then it is drawn in; a drink is lifted and sipped, a
## dish or a load is held with a nod of thanks. From the betel box a quid is taken with the right hand, and chewed.
static func _take(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float, kind: int, item: String, w: float) -> void:
	var c := _c(r, t)
	var m := _m(r)
	var tw := _tw(m)
	_feet(p)
	p[J.EXPR].x = 1.0
	p[J.HIPR].y = tw
	if kind == 2:
		var pick := Anim.hill(c, 1.6, 2.3, 2.7, 3.2)
		var eat := Anim.hill(c, 3.0, 3.5, 4.0, 4.5)
		p[J.CHEST].x = 0.03 * pick
		p[J.HEAD].x = 0.16 * pick - 0.06 * eat
		_upright(p, r, pick)
		Anim.reach(p, R, m + Vector3(0, 0.02, -0.024).rotated(UP, tw), pick, ROOT, 0.3)
		if eat > pick:
			Anim.reach(p, R, Vector3(-0.004, 0.352, 0.15), eat, CHEST, 0.5)
		Anim.reach(p, L, Vector3(0.02, 0.2, 0.1), Anim.hill(c, 1.5, 2.1, 4.2, 4.8), CHEST, 0.4)   # the left hand waits at the belt
		if c > 3.5 and c < 5.9:   # chewing
			p[J.EXPR].x = 2.0 if sin(t * 9.0) > 0.2 else 1.0
			p[J.FACE].y = 0.25
		var th := Anim.hill(c, 4.6, 5.1, 5.7, 6.2)
		if r.way == 1 and th > 0.0:
			_heart(p, th)
		else:
			p[J.HEAD].x += 0.2 * Anim.bump(c, 4.7, 5.6)
		return
	var rch := Anim.seg(c, 1.1, 1.9)
	var home := Anim.seg(c, T_PASS + 0.3, T_PASS + 1.0)
	var has := c >= T_PASS
	var hold := Vector3(0, 0.215, 0.118).rotated(UP, tw)
	var ctr := m.lerp(hold, home)
	var under := 0.008 * (1.0 - Anim.seg(c, T_PASS - 0.3, T_PASS))
	p[J.HIPS] = Vector3(0, 0, -0.01 * rch * (1.0 - home)).rotated(UP, tw)
	p[J.CHEST].x = 0.03 * rch * (1.0 - home)
	p[J.HEAD].x = 0.12 * rch * (1.0 - home)
	_upright(p, r, rch * (1.0 - home))
	r.show("both", item if has else "")
	p[J.LOAD_P] = Vector3(0, -0.004, 0)
	if kind == 1:
		var sip := Anim.hill(c, T_PASS + 1.3, T_PASS + 1.9, T_PASS + 2.7, T_PASS + 3.3)
		ctr = ctr.lerp(Vector3(0, 0.35, 0.155).rotated(UP, tw), sip)
		p[J.HEAD].x -= 0.13 * sip
		p[J.LOAD_R] = Vector3(-0.45 * sip, 0, 0)
		p[J.FACE].x = 0.7 * sip
		p[J.HEAD].x += 0.18 * Anim.bump(c, T_PASS + 3.3, T_PASS + 4.0)
	else:
		var nod := Anim.hill(c, T_PASS + 1.3, T_PASS + 1.8, T_PASS + 2.4, T_PASS + 3.0)
		p[J.CHEST].x += 0.18 * nod
		p[J.HEAD].x += 0.15 * nod
		p[J.FACE].x = 0.7 * nod
		if c > T_PASS + 2.9:
			Anim.talk(p, t)
	Anim.reach(p, L, ctr + Vector3(w, -under, 0).rotated(UP, tw), rch, ROOT, 0.4)
	Anim.reach(p, R, ctr + Vector3(-w, -under, 0).rotated(UP, tw), rch, ROOT, 0.4)

# ---------- the feet of an elder ----------

## The younger one: palms together first, then down, knees giving, both hands to the elder's feet (r.cue2), a breath
## there; up again, and the palms together at the chest with the head bowed.
static func _pada(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := _c(r, t)
	var tw := _tw(_m(r))
	_feet(p)
	var v1 := Anim.hill(c, 0.3, 0.8, 1.4, 1.8)
	var down := Anim.hill(c, 1.9, 2.8, 3.7, 4.5)
	var v2 := Anim.hill(c, 4.7, 5.2, 6.0, 6.6)
	# a step up to the elder and, afterwards, back (Customs moves us; here the feet are lifted for it)
	p[J.FOOT_R] = Vector3(0, 0.022 * (Anim.bump(c, 1.9, 2.35) + Anim.bump(c, 4.1, 4.5)), 0)
	p[J.FOOT_L] = Vector3(0, 0.022 * (Anim.bump(c, 2.35, 2.8) + Anim.bump(c, 3.7, 4.1)), 0)
	# down on the heels, the back bent forward and turned so that the right hand reaches the feet; the left rests on
	# the knee; the face lifted a little. (Both hands would bring the big head against the elder's knees.)
	p[J.HIPS] = Vector3(0, -0.085 * down, -0.012 * down).rotated(UP, tw)
	p[J.HIPR] = Vector3(0.2 * down, tw + 0.25 * down, 0)
	p[J.CHEST] = Vector3(0.5 * down, 0.35 * down, 0)
	p[J.HEAD] = Vector3(-0.45 * down, -0.5 * down, 0)
	p[J.LEG_L].z = 0.05 + 0.3 * down
	p[J.LEG_R].z = 0.05 + 0.3 * down
	var v := maxf(v1, v2)
	var brow := Anim.hill(c, 4.0, 4.5, 4.7, 5.1)   # the hand that touched the feet is brought to one's own brow
	if down > 0.0 and c < 4.2 and r.cue2 != Vector3.ZERO:
		Anim.reach(p, R, r.cue2 + Vector3(0, 0.006, -0.01).rotated(UP, tw), down, ROOT, 0.5)
		Anim.reach(p, L, Vector3(0.07, 0.15, 0.1), down, CHEST, 0.3)
	elif brow > v:
		Anim.reach(p, R, Vector3(-0.02, 0.4, 0.15), brow, CHEST, 0.6)
		p[J.HEAD].x += 0.2 * brow
	else:
		Anim.reach(p, BOTH, Vector3(0.0165, 0.272, 0.13), v, CHEST, 0.95)
		Anim.palm(p, BOTH, Vector3(-0.5, 0, 0) * v)
		p[J.HEAD].x += 0.16 * v
	p[J.FACE].x = maxf(down, maxf(brow, v2 * 0.7))
	p[J.EXPR].x = 1.0

## The elder: looks down, the right hand raised over the bowed head, palm down, while the blessing is said; then the
## palms together in answer.
static func _asirvad(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := _c(r, t)
	var tw := _tw(_m(r))
	_feet(p)
	var bless := Anim.hill(c, 2.6, 3.1, 3.6, 4.0)
	var v := maxf(Anim.hill(c, 0.7, 1.2, 1.6, 2.1), Anim.hill(c, 4.7, 5.2, 6.0, 6.6))
	var lean := _lean_for((r.cue2 + Vector3(0, 0.03, 0)).rotated(UP, -tw), -1.0, 0.15) * bless if r.cue2 != Vector3.ZERO else 0.0
	p[J.HIPS] = Vector3(0, 0, -0.03 * lean).rotated(UP, tw)
	p[J.HIPR] = Vector3(0.05 * bless + 0.4 * lean, tw, 0)
	p[J.CHEST].x = 0.05 * bless + 0.6 * lean
	p[J.HEAD] = Vector3(0.22 * bless + 0.1 * v, 0, 0.05 * bless)
	p[J.HIPS] += Vector3(0, 0, -0.058 * bless).rotated(UP, tw)   # back a little: the one who bends down needs the room
	p[J.CHEST].x -= 0.1 * bless
	_upright(p, r, bless)
	# the one before them stands close: the hand is raised by the shoulder, the palm to them; from there it goes
	# over the bowed head and back (never the straight way from the hip, which leads through a child's head)
	var up := Anim.hill(c, 0.7, 1.2, 6.0, 6.6)
	var own := Vector3(-0.105, 0.31, 0.07).rotated(UP, tw)
	var over := r.cue2 + Vector3(0, 0.03, 0) if r.cue2 != Vector3.ZERO else own
	Anim.reach(p, R, own.lerp(over, bless), up, ROOT, 0.3)
	p[J.HND_R] = Vector3(-1.2 * up * (1.0 - bless) + 0.8 * bless, 0, 0)
	p[J.HEAD].x += 0.12 * v
	p[J.FACE].x = 0.15 + 0.3 * bless
	p[J.EXPR].x = 1.0
	if c > 2.8 and c < 4.3:
		Anim.talk(p, t)

# ---------- in passing ----------

## Walking past an elder: the back bent a little, the right hand held low before one, the eyes down.
static func _lalu(p: PackedVector3Array, r: Anim.Rig, t: float, k: float) -> void:
	AnimsCore._walk(p, r, t, k)
	p[J.CHEST].x += 0.34
	p[J.HIPS].y -= 0.008
	p[J.HEAD] = Vector3(0.1, 0, 0)
	Anim.hand(p, R, Vector3(-0.045, 0.125, 0.15), CHEST, 0.2)
	p[J.HND_R] = Vector3(0.5, 0, 0)
	Anim.hand(p, L, Vector3(0.06, 0.175, 0.07), CHEST, 0.4)
	p[J.FACE].x = 0.45
	p[J.EXPR].x = 1.0

## The elder who is passed: a nod and a smile, the hand lifted a little: go on, child.
static func _nod(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := _c(r, t)
	var tw := _tw(_m(r)) * APART
	AnimsCore._stand(p, t)
	p[J.HIPR].y = tw
	var e := Anim.hill(c, 0.2, 0.6, 1.5, 2.0)
	p[J.HEAD].x = 0.26 * Anim.bump(c, 0.5, 1.4)
	Anim.reach(p, R, Vector3(-0.1, 0.23, 0.12), e, CHEST, 0.3)
	p[J.HND_R] = Vector3(-0.3 * e, 0, 0)
	p[J.EXPR].x = 1.0

## Calling in: a greeting at the foot of the ladder, then one foot and the other slipped out of its sandal; they stay
## there side by side. Into them again when the visit is over.
static func _shoes(p: PackedVector3Array, r: Anim.Rig, t: float, k: float) -> void:
	var c := _c(r, t)
	var hi := Anim.seg(c, 0.0, 2.4)
	if hi < 1.0:
		_hail(p, r, t * 1.15, k, 0.0)
	else:
		_feet(p)
		p[J.HIPR].y = _tw(_m(r)) * APART
	var one := Anim.hill(c, 2.5, 2.9, 3.3, 3.7)
	var two := Anim.hill(c, 3.8, 4.2, 4.6, 5.0)
	var on := Anim.hill(c, 6.1, 6.35, 6.5, 6.8)
	p[J.FOOT_R] = Vector3(0, 0.03 * one + 0.016 * on, -0.035 * one)
	p[J.LEG_R].x = 0.7 * one
	p[J.FOOT_L] = Vector3(0, 0.03 * two + 0.016 * on, -0.035 * two)
	p[J.LEG_L].x = 0.7 * two
	p[J.HIPS] += Vector3(0.012 * one - 0.012 * two, 0, 0)
	p[J.CHEST].z += -0.08 * one + 0.08 * two
	p[J.CHEST].x += 0.1 * maxf(one, two)
	p[J.HEAD].x += 0.22 * maxf(one, two)
	r.show("prop", "cs_sandals" if c > 4.4 and c < 6.4 else ("cs_sandal" if c > 3.1 and c < 6.4 else ""))
	p[J.PROP_P] = Vector3(-0.115, 0.002, 0.03)
	p[J.EXPR].x = 1.0
	if c > 5.0 and c < 6.1:
		Anim.talk(p, t)

## The one at home: answers the greeting, then the open right hand shows the way up into the house.
static func _invite(p: PackedVector3Array, r: Anim.Rig, t: float, k: float) -> void:
	var c := _c(r, t)
	var tw := _tw(_m(r)) * APART
	if c < 3.0:
		_hail(p, r, t, k, 0.5)
	else:
		_feet(p)
		p[J.HIPR].y = tw
	var show := Anim.hill(c, 3.0, 3.7, 5.4, 6.2)
	if show > 0.0:
		Anim.reach(p, R, Vector3(-0.19, 0.215 + 0.02 * sin(c * 3.0), 0.07), show, CHEST, 0.2)
		p[J.HND_R] = Vector3(-0.5 * show, 0, 0.3 * show)
		p[J.CHEST] += Vector3(0.06 * show, -0.14 * show, 0)
		p[J.HEAD] += Vector3(0.1 * Anim.bump(c, 3.4, 4.4), 0.1 * show, 0.06 * show)
		Anim.talk(p, t)
	p[J.EXPR].x = 1.0
