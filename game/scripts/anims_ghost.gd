class_name AnimsGhost
extends RefCounted
## The movements of the Hungry Ghost nights: the hands under the glove puppets, those who beat time for them and those
## who watch (PotehiShow), and the burning of joss paper before the houses (JossFire). All but the watching is led from
## outside by r.cue, so that hand, thing and fire meet. See anim.gd for how these are written.

const J := Anim.J
const L := Anim.L
const R := Anim.R
const BOTH := Anim.BOTH
const CHEST := Anim.CHEST
const ROOT := Anim.ROOT

static func install() -> void:
	Anim.register("ph_hands", {"fn": _hands, "len": 4.0, "face": "happy"})
	Anim.register("ph_drum", {"fn": _drum, "len": 4.0, "items": {"r": "drumstick", "l": "drumstick"}, "face": "happy"})
	Anim.register("ph_gong", {"fn": _gong, "len": 4.0, "items": {"r": "gong_mallet", "l": "gong_hand"}, "face": "happy"})
	Anim.register("ph_watch", {"fn": _watch, "len": 5.0, "face": "happy", "variants": 5})
	Anim.register("ph_shade", {"fn": _shade, "len": 5.0, "items": {"r": "paper_umbrella"}, "face": "happy"})

	for id: String in ["sheet", "sheet_s", "wad", "flat", "half", "ship", "poker"]:
		Anim.register_item("joss_" + id, Later.of("joss_fire").thing.bind(id), "prop" if id in ["flat", "half", "ship"] else ("l" if id == "wad" else "r"))
	Anim.register("joss_feed", {"fn": _feed, "len": 4.0, "items": {"l": "joss_wad"}, "face": "calm"})
	Anim.register("joss_fold", {"fn": _fold, "len": 6.5, "seated": true, "items": {"prop": "joss_flat"}, "face": "calm"})
	Anim.register("joss_stir", {"fn": _stir, "len": 9.0, "items": {"r": "joss_poker"}, "face": "calm"})
	Anim.register("joss_cover", {"fn": _cover, "len": 9.0, "items": {"r": "paper_umbrella"}, "face": "calm"})
	Anim.register("joss_pray", {"fn": _pray, "len": 13.0, "items": {"r": "joss"}, "face": "calm"})
	Anim.register("joss_guard", {"fn": _guard, "len": 11.0, "face": "calm"})
	Anim.register("joss_child", {"fn": _child, "len": 11.0, "face": "surprise"})
	Anim.register("joss_regard", {"fn": _regard, "len": 11.0, "face": "calm"})

# ---------- behind the stage ----------

## Both arms up and forward under the cloth. cue = where the puppet on the left hand and on the right one is (x, from
## where he stands; 9: nothing on that hand), and how fast he goes sideways; cue2 = their heights and how far in front.
static func _hands(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var go := clampf(absf(r.cue.z) * 4.0, 0.0, 1.0)
	var st := sin(t * 13.0)
	p[J.FOOT_L] = Vector3(0, maxf(0.0, st) * 0.022 * go, 0)
	p[J.FOOT_R] = Vector3(0, maxf(0.0, -st) * 0.022 * go, 0)
	p[J.HIPS] = Vector3(0, -0.002 - absf(st) * 0.004 * go, -0.018)
	var z := r.cue2.z if r.cue2.z > 0.0 else 0.27
	var gaze := 0.0
	var n := 0.0
	if r.cue.x < 5.0:
		Anim.hand(p, L, Vector3(clampf(r.cue.x, -0.12, 0.27), r.cue2.x + sin(t * 9.0) * 0.004, z), ROOT, 0.15)
		gaze += r.cue.x
		n += 1.0
	else:   # the free hand takes the next one down and shakes out its robe
		Anim.hand(p, L, Vector3(0.1, 0.2 + sin(t * 3.0) * 0.02, 0.12), CHEST, 0.4)
	if r.cue.y < 5.0:
		Anim.hand(p, R, Vector3(clampf(r.cue.y, -0.27, 0.12), r.cue2.y + sin(t * 9.7 + 1.0) * 0.004, z), ROOT, 0.15)
		gaze += r.cue.y
		n += 1.0
	else:
		Anim.hand(p, R, Vector3(-0.1, 0.2 + sin(t * 3.0 + 1.5) * 0.02, 0.12), CHEST, 0.4)
	gaze = gaze / n if n > 0.0 else sin(t * 0.8) * 0.1
	# Tip the chin towards the overhead cues. A wide terendak clears the backcloth
	# even when the puppeteer faces forward. Hand targets stay in the stage frame.
	p[J.CHEST] = Vector3(-0.16, clampf(gaze * 1.4, -0.35, 0.35), 0)
	p[J.HEAD] = Vector3(-0.22, clampf(gaze * 1.6, -0.4, 0.4), sin(t * 1.9) * 0.06)
	Anim.talk(p, t * 1.15, 0.0 if n > 0.0 else 1.0)   # he speaks for them all

# ---------- beside it ----------

## A stick in each hand over the drum before him: cue = (raised for the next stroke, on the skin, whose turn it is).
static func _drum(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var right := r.cue.z < 0.5
	var up := r.cue.x
	var on := r.cue.y
	for s in 2:
		var mine := (s == R) == right
		var u := up if mine else 0.12
		var h := on if mine else 0.0
		var side := 1.0 if s == L else -1.0
		Anim.hand(p, s, Vector3(side * (0.085 + u * 0.03), 0.225 + u * 0.085 - h * 0.012, 0.115 - u * 0.02), CHEST, 0.45)
		p[J.ITEM_L if s == L else J.ITEM_R] = Vector3(1.62 - u * 1.0 + h * 0.13, 0, side * 0.42)
	p[J.HEAD] = Vector3(0.16 + on * 0.06, 0.12 * (1.0 if right else -1.0), sin(t * 2.0) * 0.06)
	p[J.CHEST] = Vector3(0.1 + on * 0.03, 0, 0)
	p[J.EXPR].x = 1.0

static func _gong(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var wind := r.cue.x
	var hit := r.cue.y
	Anim.hand(p, L, Vector3(0.088, 0.385, 0.145), CHEST, 0.35)
	p[J.ITEM_L] = Vector3(-p[J.CHEST].x, 0.25, sin(t * 11.0) * 0.1 * hit)
	Anim.hand(p, R, Vector3(-0.115, 0.245, 0.125).lerp(Vector3(-0.19, 0.31, 0.07), wind).lerp(Vector3(-0.055, 0.268, 0.158), hit), CHEST, 0.35)
	p[J.ITEM_R] = Vector3(0.25, 0, -0.35).lerp(Vector3(0, 0, 0.2), wind).lerp(Vector3(0.05, 0, -1.5), hit)
	p[J.CHEST] += Vector3(0.03, -wind * 0.18 + hit * 0.14, 0)
	p[J.HIPS].y -= hit * 0.007
	p[J.HEAD] = Vector3(hit * 0.07, 0.1, sin(t * 1.4) * 0.07)
	p[J.EXPR].x = 1.0

# ---------- before it ----------

## Taken up with the play: hands on the knees and leaning in, chin in the hand, arms folded, whispering to a neighbour.
static func _watch(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var n := int(t / 5.0)
	var c := t - n * 5.0
	var e := Anim.hill(c, 0.1, 0.9, 4.2, 4.95)
	Anim.hand(p, R, Vector3(-0.052, 0.185, 0.118), CHEST, 0.4)
	Anim.hand(p, L, Vector3(0.05, 0.182, 0.114), CHEST, 0.4)
	p[J.CHEST].x += 0.05 + sin(t * 1.1) * 0.02
	p[J.HEAD] = Vector3(-0.03 + sin(t * 1.6) * 0.03, 0, sin(t * 0.9) * 0.06)
	match int(r.rnd(n + 11) * 5.0):
		0:     # leaning in, not to miss a word
			p[J.CHEST].x += 0.17 * e
			p[J.HEAD].x -= 0.12 * e
			p[J.FACE].z = 0.8 * e
		1:     # chin in the hand
			p[J.TGT_R] = p[J.TGT_R].lerp(Vector3(-0.028, 0.325, 0.15), e)
			p[J.TGT_L] = p[J.TGT_L].lerp(Vector3(-0.02, 0.215, 0.13), e)
			p[J.HEAD] += Vector3(0.05, 0, -0.1) * e
		2:     # arms folded, nodding with the drum
			p[J.TGT_R] = p[J.TGT_R].lerp(Vector3(0.05, 0.235, 0.12), e)
			p[J.TGT_L] = p[J.TGT_L].lerp(Vector3(-0.05, 0.225, 0.135), e)
			p[J.HEAD].x += absf(sin(t * 4.4)) * 0.09 * e
		3:     # a word to the one beside them
			var to := 1.0 if r.seed % 2 == 0 else -1.0
			var tell := Anim.hill(c, 0.6, 1.1, 3.0, 3.6)
			p[J.HEAD] += Vector3(0.02, to * 0.7, to * -0.1) * tell
			p[J.CHEST].z -= to * 0.08 * tell
			p[J.TGT_R] = p[J.TGT_R].lerp(Vector3(0.02 if to > 0.0 else -0.06, 0.32, 0.15), tell)
			if tell > 0.5:
				Anim.talk(p, t)
		_:     # rocking to and fro
			p[J.CHEST] += Vector3(0, 0, sin(t * 2.2) * 0.07) * e
			p[J.HEAD].z -= sin(t * 2.2) * 0.1 * e
	p[J.EXPR].x = maxf(p[J.EXPR].x, 1.0)

## In the rain: the umbrella up, and the eyes on the stage all the same.
static func _shade(p: PackedVector3Array, _r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	Anim.hand(p, R, Vector3(-0.085, 0.33 + sin(t * 1.3) * 0.004, 0.105), CHEST, 0.35)
	p[J.ITEM_R] = Vector3(-0.04 + sin(t * 1.7) * 0.03, 0, -0.12)
	Anim.hand(p, L, Vector3(0.045, 0.19, 0.115), CHEST, 0.4)
	p[J.HEAD] = Vector3(-0.02, 0, sin(t * 0.9) * 0.05)
	p[J.EXPR].x = 1.0

# ---------- at the fire of joss paper ----------

const RELEASE := 0.6                       # when the sheet leaves the hand (JossFire.Yard gives it to the fire then)
const FEED := Vector3(-0.022, 0.135, 0.225)   # and where the hand is (ROOT)
const SET := 0.64                          # when the joss sticks are in the ground
const PLANT := Vector3(0.0, 0.0, 0.215)
const PILE := Vector3(0.15, 0, 0.15)       # beside whoever folds: the paper to the left, the basket to the right
const BASKET := Vector3(-0.19, 0, 0.13)

static func _phase(r: Anim.Rig, t: float, ln: float) -> float:
	return r.cue.x if r.cue.y > 0.5 else fposmod(t, ln) / ln

## On the heels before the fire (or on a stool): a sheet from the wad, held for a breath, given with the fingers open;
## the face turned from the heat a little, and the next one.
static func _feed(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := _phase(r, t, 4.0)
	var low := 0.0 if r.sit < 0 or r.sit == Anim.SQUAT else 0.08
	Anim.seat(p, Anim.SQUAT if r.sit < 0 else r.sit)
	var take := Anim.hill(c, 0.02, 0.12, 0.15, 0.26)
	var hold := Anim.hill(c, 0.2, 0.32, 0.36, 0.48)
	var give := Anim.hill(c, 0.4, 0.56, 0.64, 0.82)
	var warm := Anim.hill(c, 0.66, 0.76, 0.84, 0.98)
	p[J.CHEST] = Vector3(0.2 - low + give * (0.24 + low * 1.6) - warm * 0.12, give * 0.1, 0)
	p[J.HIPS].z += give * 0.012
	Anim.hand(p, L, Vector3(0.062, 0.2, 0.118), CHEST, 0.4)
	p[J.ITEM_L] = Vector3(0.25, 0, 0)
	var h := Vector3(-0.06, 0.2, 0.13).lerp(Vector3(0.03, 0.222, 0.138), take).lerp(Vector3(-0.012, 0.285, 0.15), hold)
	Anim.hand(p, R, h, CHEST, 0.4)
	if give > 0.02:   # out over the ring
		p[J.TGT_R] = h.lerp(Vector3(FEED.x, FEED.y + 0.075, FEED.z - 0.03), give) if give < 0.5 else FEED + Vector3(0, 0.05 * (1.0 - give), -0.03 * (1.0 - give))
		p[J.IK_R] = Vector3(1, CHEST if give < 0.5 else ROOT, 0.35)
	p[J.HND_R] = Vector3(-0.35 * give, 0, 0)
	p[J.ITEM_R] = Vector3(0.1 - 0.5 * give, 0, 0)
	r.show("r", ("joss_sheet_s" if r.cue.z > 0.5 else "joss_sheet") if c > 0.13 and c < RELEASE else "")
	p[J.HEAD] = Vector3(0.12 - low * 2.4 + hold * 0.12 + give * 0.08 - warm * 0.16, warm * 0.3 - take * 0.12, warm * 0.08)
	p[J.FACE] = Vector3(maxf(0.3, hold * 0.95), 0, 0.2)
	p[J.EXPR] = Vector3(0, 0, 0.35)

## On the ground beside the fire: a sheet from the pile, folded over once, its ends turned up, a little ship of gold
## for the basket.
static func _fold(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := _phase(r, t, 6.5)
	AnimsFest._sit(p, r, Anim.CROSSED)
	AnimsFest._face_front(p)
	var take := Anim.hill(c, 0.0, 0.07, 0.09, 0.2)
	var lay := Anim.hill(c, 0.78, 0.87, 0.9, 0.99)
	var lap := Vector3(0, 0.118, 0.155)
	var fold := Anim.bump(c, 0.24, 0.4)
	var press := Anim.bump(c, 0.4, 0.5) + Anim.bump(c, 0.52, 0.62)
	var shape := Anim.hill(c, 0.6, 0.66, 0.74, 0.8)
	var lh := lap + Vector3(0.042, 0.012 + fold * 0.03, 0.0)
	var rh := lap + Vector3(-0.042, 0.012 + press * 0.012, 0.0)
	lh = lh.lerp(lap + Vector3(-0.012, 0.03, 0.03), fold)
	rh = rh.lerp(lap + Vector3(0.03 * sin(c * 60.0), 0.016, 0.0), press * 0.8)
	lh = lh.lerp(lap + Vector3(0.026, 0.03 + 0.006 * sin(t * 9.0), 0), shape)
	rh = rh.lerp(lap + Vector3(-0.026, 0.03 - 0.006 * sin(t * 9.0), 0), shape)
	lh = lh.lerp(PILE + Vector3(0, 0.06, -0.01), take)
	rh = rh.lerp(BASKET + Vector3(0.01, 0.105, 0), lay)
	Anim.hand(p, L, lh, ROOT, 0.4)
	Anim.hand(p, R, rh, ROOT, 0.4)
	p[J.CHEST].x = 0.2 + take * 0.12 + lay * 0.1
	p[J.CHEST].z = -take * 0.12 + lay * 0.12
	p[J.HEAD] = Vector3(0.28 - lay * 0.08, take * 0.35 - lay * 0.4, 0)
	r.show("prop", "joss_flat" if c < 0.38 else ("joss_half" if c < 0.64 else "joss_ship"))
	if c < 0.2:
		p[J.PROP_P] = (lh + Vector3(-0.01, -0.012, 0.01)).lerp(lap, smoothstep(0.12, 0.2, c))
		p[J.PROP_S] = Vector3.ONE * (1.0 if c > 0.075 else 0.001)
	elif c > 0.78:
		p[J.PROP_P] = lap.lerp(rh + Vector3(0, -0.02, 0.005), smoothstep(0.78, 0.82, c)) if c < 0.9 else BASKET + Vector3(0, 0.075 - 0.02 * smoothstep(0.9, 0.95, c), 0)
		p[J.PROP_S] = Vector3.ONE * (1.0 - 0.999 * smoothstep(0.95, 0.99, c))
	else:
		p[J.PROP_P] = lap + Vector3(0, 0.014 * shape, 0)
		p[J.PROP_S] = Vector3(1, 1, 1.0 - 0.45 * smoothstep(0.26, 0.38, c)) if c < 0.38 else Vector3.ONE
	p[J.PROP_R] = Vector3(-fold * 0.3, 0, 0)
	p[J.FACE] = Vector3(0.35, 0, 0.1)
	p[J.EXPR].x = 1.0

## A stick through the embers, round and round, lifting what has not burnt; then resting on it, watching.
static func _stir(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := _phase(r, t, 9.0)
	var on := Anim.hill(c, 0.08, 0.18, 0.6, 0.7)
	var a := c * 9.0 * 2.1
	var tip := Vector3(sin(a) * 0.05, 0.05 + absf(cos(a * 0.5)) * 0.014 + Anim.bump(c, 0.5, 0.6) * 0.06, 0.42 + cos(a) * 0.045).lerp(Vector3(-0.09, 0.03, 0.27), 1.0 - on)
	var grip := Vector3(-0.045, 0.235, 0.15).lerp(Vector3(-0.09, 0.255, 0.13), 1.0 - on)
	var d := tip - grip
	p[J.HIPS] = Vector3(sin(a) * 0.006 * on, -0.012 - 0.012 * on, 0)
	p[J.FOOT_L] = Vector3(0.008, 0, 0.03)
	p[J.LEG_L] = Vector3(0, 0.2, 0.1)
	p[J.LEG_R] = Vector3(0, 0.25, 0.1)
	p[J.CHEST] = Vector3(0.12 + 0.2 * on, sin(a) * 0.07 * on, 0)
	Anim.tool(p, grip, Vector3(atan2(Vector2(d.x, d.z).length(), d.y), atan2(d.x, d.z), 0), 0.055, ROOT, 0.35)
	p[J.HEAD] = Vector3(0.24 + 0.05 * on, -0.05, sin(t * 0.8) * 0.04)
	p[J.FACE] = Vector3(0.3, 0, 0.0)

## In the rain: a paper umbrella held out over the fire, so that it does not go out, and not over oneself.
static func _cover(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	p[J.CHEST] = Vector3(0.16, 0, 0)
	Anim.hand(p, R, Vector3(-0.035, 0.335 + sin(t * 1.2) * 0.005, 0.185), ROOT, 0.3)
	Anim.hand(p, L, Vector3(0.0, 0.29 + sin(t * 1.2) * 0.005, 0.165), ROOT, 0.3)
	p[J.ITEM_R] = Vector3(0.62 + sin(t * 1.7) * 0.02, 0.05, 0)
	p[J.HEAD] = Vector3(0.2, 0, sin(t * 0.8) * 0.05)
	p[J.FACE] = Vector3(0.3, 0, 0)

## Three sticks of incense before the brow, three bows; down on the heels, they are set into the ground; up again, the
## palms together, and a while of standing still. cue.z = where they go, beside those that stand there already.
static func _pray(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := _phase(r, t, 13.0)
	var up := Anim.hill(c, 0.03, 0.1, 0.4, 0.47)
	var b := (c - 0.12) / 0.09
	var bow := pow(sin(clampf(b - floorf(b), 0.0, 1.0) * PI), 1.4) if b > 0.0 and b < 3.0 else 0.0
	var down := Anim.hill(c, 0.47, 0.57, 0.68, 0.77)
	var plant := Anim.hill(c, 0.55, 0.62, 0.66, 0.71)
	var palms := Anim.hill(c, 0.77, 0.83, 0.93, 0.99)
	AnimsFest._toes(p, 0.15, 0.06)
	p[J.HIPS] = Vector3(0, -0.042 * down, -0.034 * down)
	p[J.FOOT_L] = Vector3(0.018, 0, 0.012) * down
	p[J.FOOT_R] = Vector3(-0.018, 0, 0.012) * down
	p[J.LEG_L] = Vector3(0, 0.15 + 0.16 * down, 0.06 + 0.32 * down)
	p[J.LEG_R] = p[J.LEG_L]
	Anim.hand(p, R, Vector3(-0.008, 0.25, 0.128).lerp(Vector3(-0.008, 0.33, 0.165), up), CHEST, 0.6)
	Anim.hand(p, L, Vector3(0.012, 0.238, 0.13).lerp(Vector3(0.014, 0.316, 0.165), up), CHEST, 0.6)
	p[J.ITEM_R] = Vector3(-0.1 - 0.1 * up, 0, 0)
	AnimsFest._bow(p, bow * 0.85)
	p[J.CHEST].x += down * 0.62
	p[J.HEAD].x = 0.08 + bow * 0.12 + down * 0.14
	if plant > 0.0:
		var to := Vector3(PLANT.x + r.cue.z, 0.035, PLANT.z)
		p[J.TGT_R] = p[J.TGT_R].lerp(to, plant) if plant > 0.5 else p[J.TGT_R].lerp(Vector3(-0.02, 0.17, 0.2), plant)
		p[J.IK_R] = Vector3(1, ROOT if plant > 0.5 else CHEST, 0.3)
		p[J.ITEM_R] = Vector3.ZERO
	if palms > 0.0:
		AnimsFest._palms(p, palms, 0.272, 0.13)
		p[J.HEAD].x += palms * 0.2
	r.show("r", "joss" if c < SET else "")
	p[J.FACE].x = 0.35 + 0.6 * maxf(up * smoothstep(0.1, 0.14, c), palms)

## A hand on the child's shoulder (it stands at their left), and a gentle pull back when it leans too near.
static func _guard(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := _phase(r, t, 11.0)
	var pull := Anim.hill(c, 0.42, 0.5, 0.58, 0.68)
	AnimsCore._stand(p, t)
	Anim.hand(p, L, Vector3(0.155, 0.235 + pull * 0.006, 0.07 - pull * 0.03), ROOT, 0.5)
	Anim.hand(p, R, Vector3(-0.045, 0.2, 0.12).lerp(Vector3(-0.02, 0.27, 0.15), pull), CHEST, 0.4)
	p[J.CHEST] = Vector3(0.04 + pull * 0.06, 0.1 + pull * 0.12, 0.05 * pull)
	p[J.HEAD] = Vector3(0.06 + pull * 0.12, pull * 0.65, 0)
	if pull > 0.4:
		Anim.talk(p, t)
	p[J.EXPR].x = maxf(p[J.EXPR].x, 1.0)

## Beside them: up on the toes to see, a finger after the sparks; drawn back, and good again for a while.
static func _child(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := _phase(r, t, 11.0)
	AnimsCore._stand(p, t)
	var near := Anim.hill(c, 0.2, 0.38, 0.44, 0.54)
	var show := Anim.hill(c, 0.62, 0.7, 0.86, 0.95)
	p[J.HIPS] = Vector3(0, near * 0.01, near * 0.028)
	p[J.LEG_L].x = near * 0.5
	p[J.LEG_R].x = near * 0.5
	p[J.FOOT_L].y = near * 0.011
	p[J.FOOT_R].y = near * 0.011
	p[J.CHEST] = Vector3(near * 0.26, 0, 0)
	Anim.hand(p, L, Vector3(0.05, 0.19, 0.11), CHEST, 0.4)
	Anim.hand(p, R, Vector3(-0.05, 0.19, 0.11).lerp(Vector3(-0.1, 0.36 + 0.03 * sin(t * 2.2), 0.17), show), CHEST, 0.4)
	p[J.HEAD] = Vector3(-near * 0.12 - show * 0.22, 0.0, sin(t * 1.3) * 0.06)
	p[J.EXPR].x = 3.0 if near > 0.5 or show > 0.5 else 1.0
	p[J.FACE] = Vector3(0, 0.3 * maxf(near, show), 0.7)

## A neighbour of another custom, some way off: hands folded, a nod, not a word.
static func _regard(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := _phase(r, t, 11.0)
	AnimsCore._stand(p, t)
	Anim.hand(p, R, Vector3(-0.012, 0.2, 0.114), CHEST, 0.35)
	Anim.hand(p, L, Vector3(0.02, 0.195, 0.106), CHEST, 0.35)
	p[J.HEAD] = Vector3(0.1 + Anim.bump(c, 0.4, 0.52) * 0.3, 0, sin(t * 0.7) * 0.03)
	p[J.FACE] = Vector3(0.3, 0, 0.1)
