class_name AnimsRaya
extends RefCounted
## The movements of the last nights of Ramadan, of Hari Raya and of Haji (raya_nights.gd, raya_day.gd). As those of the
## Tamil mornings they are led by a story (Staged.Tale): cue.x is the seconds since this beat began, cue2 the point the
## hands go to and (cue.y, cue.z) a second one on the ground, all in the figure's own space. See anim.gd.

const J := Anim.J
const L := Anim.L
const R := Anim.R
const BOTH := Anim.BOTH
const CHEST := Anim.CHEST
const ROOT := Anim.ROOT
const HEAD := Anim.HEAD

static func install() -> void:
	for id: String in ["sugar", "parcel", "parcels_held", "bit", "kp_leaf", "kp_case", "kp_full", "kp_tied", "kp_crooked", "kp_cup", "taper", "coin", "cake", "cups", "basket_full", "bowl", "greens", "share", "piece"]:
		Anim.register_item("ry_" + id, ModelsRaya.mesh.bind(id), {"sugar": "both", "parcel": "both", "parcels_held": "both", "cups": "both", "basket_full": "both", "greens": "both", "share": "prop",
			"kp_leaf": "l", "kp_case": "l", "kp_full": "l", "kp_tied": "l", "kp_crooked": "l"}.get(id, "r"))
	Anim.register_item("ry_dip", ModelsRaya.mesh.bind("dip"), "r")
	Anim.register_item("ry_leaf_fan", ModelsRaya.mesh.bind("leaf_fan"), "r")
	Anim.register_item("ry_bunch", ModelsRaya.mesh.bind("bunch"), "r")
	Anim.register_item("ry_bunch_raw", ModelsRaya.mesh.bind("bunch:1"), "r")
	Anim.register_item("ry_beater", ModelsRaya.mesh.bind("beater"), "r")
	Anim.register_item("ry_beater_l", ModelsRaya.mesh.bind("beater"), "l")
	for id: String in ["kp_leaf", "kp_case", "kp_full"]:   # (the same in the other hand, as it is taken from a neighbour)
		Anim.register_item("ry_%s_r" % id, ModelsRaya.mesh.bind(id), "r")
	Anim.register("ry_paddle", {"fn": _paddle.bind(0.0, 0.0), "len": 3.0, "face": "calm"})
	Anim.register("ry_paddle_low", {"fn": _paddle.bind(0.105, 0.0), "len": 3.0, "face": "focus"})
	Anim.register("ry_heavy", {"fn": _paddle.bind(0.0, 1.0), "len": 3.0, "face": "focus"})
	Anim.register("ry_heavy_low", {"fn": _paddle.bind(0.105, 1.0), "len": 3.0, "face": "focus"})
	Anim.register("ry_wipe", {"fn": _wipe, "len": 3.0, "face": "focus"})
	Anim.register("ry_cool", {"fn": _cool, "len": 6.0, "seated": true, "face": "calm"})
	Anim.register("ry_fan", {"fn": _fan, "len": 2.0, "items": {"r": "ry_leaf_fan"}, "face": "happy"})
	Anim.register("ry_time", {"fn": _time, "len": 1.0, "face": "cheer"})
	Anim.register("ry_hot", {"fn": _hot, "len": 9.0, "items": {"r": "ry_bit"}, "face": "happy"})
	Anim.register("ry_haul", {"fn": _haul, "len": 1.0, "face": "focus"})
	Anim.register("ry_scrape", {"fn": _scrape, "len": 3.4, "face": "happy"})
	Anim.register("ry_strip", {"fn": _strip, "len": ROUND, "seated": true, "face": "calm"})
	Anim.register("ry_weave", {"fn": _weave, "len": ROUND, "seated": true, "face": "calm"})
	Anim.register("ry_fill", {"fn": _fill, "len": ROUND, "seated": true, "face": "calm"})
	Anim.register("ry_knot", {"fn": _knot, "len": ROUND, "seated": true, "face": "calm"})
	Anim.register("ry_crooked", {"fn": _crooked, "len": 7.0, "seated": true, "items": {"l": "ry_kp_crooked"}, "face": "focus"})
	Anim.register("ry_hold_out", {"fn": _hold_out, "len": 3.0, "seated": true, "face": "happy"})
	Anim.register("ry_mend", {"fn": _mend, "len": 7.0, "seated": true, "face": "calm"})
	Anim.register("ry_look_what", {"fn": _look_what, "len": 6.0, "items": {"l": "ry_kp_case"}, "face": "cheer"})
	Anim.register("ry_weave_own", {"fn": _weave_own, "len": 6.0, "seated": true, "items": {"l": "ry_kp_case"}, "face": "happy"})
	Anim.register("ry_hang", {"fn": _hang, "len": 6.0, "face": "focus"})
	Anim.register("ry_ask", {"fn": _ask, "len": ASKED, "seated": true, "face": "calm"})
	Anim.register("ry_pardon", {"fn": _pardon, "len": ASKED, "seated": true, "face": "calm"})
	Anim.register("ry_tears", {"fn": _tears, "len": 6.0, "seated": true, "face": "calm"})
	Anim.register("ry_two", {"fn": _two, "len": 7.0, "seated": true, "face": "calm"})
	Anim.register("ry_turn_round", {"fn": _turn_round, "len": 3.0, "face": "happy"})
	Anim.register("ry_apart", {"fn": _apart, "len": 7.0, "face": "calm"})
	Anim.register("ry_hand_out", {"fn": _hand_out, "len": 4.0, "face": "calm"})
	Anim.register("ry_count", {"fn": _count, "len": 3.0, "face": "happy"})
	Anim.register("ry_stake", {"fn": _stake, "len": 3.5, "face": "focus"})
	Anim.register("ry_taper", {"fn": _taper, "len": 3.0, "face": "focus"})
	Anim.register("ry_heave", {"fn": _heave, "len": 2.0, "face": "focus"})
	Anim.register("ry_seek", {"fn": _seek, "len": 6.0, "face": "calm"})
	Anim.register("beduk", {"fn": _beduk, "len": PHRASE, "items": {"r": "ry_beater", "l": "ry_beater_l"}, "face": "focus"})
	Anim.register("ry_murmur", {"fn": _murmur, "len": 4.0, "seated": true, "face": "calm"})
	Anim.register("ry_sip", {"fn": _sip, "len": 6.0, "seated": true, "items": {"r": "cup"}, "face": "happy"})
	Anim.register("ry_fold", {"fn": _fold, "len": FOLD, "seated": true, "face": "calm"})
	Anim.register("ry_even", {"fn": _even, "len": 9.0, "seated": true, "face": "focus"})
	Anim.register("ry_receive", {"fn": _receive, "len": 8.0, "face": "happy"})
	Anim.register("ry_roll", {"fn": _roll, "len": 4.0, "face": "focus"})
	Anim.register("ry_table", {"fn": _table, "len": 6.0, "seated": true, "face": "happy"})
	Anim.register("ry_small_ask", {"fn": _small_ask, "len": 4.0, "face": "happy"})
	Anim.register("ry_give_sitting", {"fn": _give_sitting, "len": 3.0, "seated": true, "face": "happy"})
	Anim.register("ry_look_coin", {"fn": _look_coin, "len": 5.0, "items": {"r": "ry_coin"}, "face": "happy"})
	Anim.register("ry_scoop", {"fn": _scoop, "len": 3.0, "items": {"r": "tm_ladle"}, "face": "happy"})
	Anim.register("ry_leaf_meal", {"fn": _leaf_meal, "len": 6.0, "seated": true, "face": "happy"})
	Anim.register("ry_dunk", {"fn": _dunk, "len": 5.0, "face": "happy"})

# ---------- the great pan ----------

## Both hands on the shaft of the paddle, wherever the story has it just now: cue2 is a point on the shaft, (cue.y,
## cue.z) the ground under its blade. `lower`: how far below that point this pair of hands holds it, so that two people
## have room on one shaft. `hard`: the pan is dark and stiff; then the whole back pulls.
static func _paddle(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float, lower: float, hard: float) -> void:
	AnimsCore._stand(p, t)
	var w := smoothstep(0.0, 0.9, r.cue.x)
	var top := r.cue2
	var foot := Vector3(r.cue.y, 0.09, r.cue.z)
	var down := (foot - top).normalized()
	var a := top + down * lower
	var c := top + down * (lower + 0.085)
	p[J.HIPS] += Vector3(clampf(a.x, -0.1, 0.1) * 0.14, -0.012 * hard, -0.018 * hard)
	p[J.FOOT_L] = Vector3(0.012, 0, 0.02) * (0.5 + hard)
	p[J.FOOT_R] = Vector3(-0.012, 0, -0.014) * (0.5 + hard)
	p[J.HIPR].x += 0.06 + 0.12 * hard
	AnimsTamil._reach_for(p, (a + c) * 0.5, 0.0, 0.012 * hard, 0.8)
	p[J.CHEST].y += clampf(a.x * 1.1, -0.22, 0.22)
	p[J.CHEST].z -= clampf(a.x * 0.6, -0.1, 0.1) * (0.4 + 0.6 * hard)
	Anim.reach(p, R, a, w, ROOT, 0.4)
	Anim.reach(p, L, c, w, ROOT, 0.4)
	p[J.HEAD].x += 0.12
	p[J.EXPR].x = 4.0 if hard > 0.5 and int(t * 0.5) % 3 == 0 else (0.0 if hard > 0.5 else 1.0)

## One hand goes on stirring; the back of the other goes over the brow, and he calls for whoever is next.
static func _wipe(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_paddle(p, r, t, 0.0, 0.0, 0.3)
	var c := r.cue.x
	var up := Anim.hill(c, 0.2, 0.9, 2.6, 3.2)
	var call := Anim.hill(c, 3.6, 4.0, 5.6, 6.2)
	if maxf(up, call) > 0.02:
		p[J.TGT_L] = p[J.TGT_L].lerp(Vector3(0.03 - 0.03 * sin(c * 5.0), 0.445, 0.15), up).lerp(Vector3(0.13, 0.3, 0.14 + 0.03 * sin(c * 9.0)), call)
		p[J.IK_L] = Vector3(1.0, CHEST if up + call > 0.5 else ROOT, 0.5)
	p[J.HEAD] = p[J.HEAD].lerp(Vector3(-0.08, 0.5, 0), call)
	p[J.FACE] = Vector3(0.7 * up, 0.7 * call, 0)
	p[J.EXPR].x = 5.0 if call > 0.5 else 4.0

## Relieved, on a low seat: water from a bowl over the face (nobody grown drinks: the fast lasts until evening), then
## the arms hang over the knees and he breathes.
static func _cool(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	Anim.seat(p, Anim.STOOL)
	var c := r.cue.x
	var on := 1.0 - smoothstep(9.0, 9.8, c)
	var q := fposmod(c, 3.0)
	var up := Anim.hill(q, 0.6, 1.1, 1.9, 2.3) * on
	var rub := sin(t * 12.0) * 0.014 * up
	Anim.hand(p, BOTH, Vector3(0.02, 0.16, 0.16).lerp(Vector3(0.026, 0.395 + rub, 0.135), up).lerp(Vector3(0.062, 0.12, 0.14), 1.0 - on), CHEST if up < 0.5 else HEAD, 0.5)
	p[J.CHEST].x += 0.24 - 0.1 * up + 0.06 * sin(t * 2.6)
	p[J.HEAD].x += 0.16 * up - 0.06 * (1.0 - on)
	p[J.FACE] = Vector3(maxf(up, 0.5 * Anim.bump(c, 10.0, 13.0)), 0.25 * (1.0 - on), 0)
	p[J.EXPR].x = 1.0

## A child with half a leaf for a fan, both arms to it.
static func _fan(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var a := sin(t * 7.0)
	Anim.hand(p, R, Vector3(-0.035, 0.255 + 0.045 * a, 0.17), CHEST, 0.5)
	Anim.hand(p, L, Vector3(0.0, 0.225 + 0.04 * a, 0.16), CHEST, 0.5)
	p[J.ITEM_R] = Vector3(0.9 - 0.45 * a, 0, 0)
	p[J.CHEST].x += 0.06 + 0.04 * a
	p[J.HIPS].y += 0.004 * a
	p[J.EXPR].x = 1.0

const BEAT := 1.2           # the seconds of one heavy stroke of the paddle, and of one clap

## Clapping the time for the two at the paddle: everybody on the same beat, by the clock of the story.
static func _time(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var u := fposmod(r.cue.y, BEAT) / BEAT
	var open := 1.0 - Anim.hill(u, 0.72, 0.98, 1.0, 1.01) - (1.0 - smoothstep(0.0, 0.3, u))
	var y := 0.265 + 0.012 * r.rnd(2)
	Anim.hand(p, BOTH, Vector3(0.012 + 0.075 * open, y - 0.012 * open, 0.15), CHEST, 0.6)
	p[J.HIPS].y -= 0.01 * (1.0 - open)
	p[J.HEAD].x += 0.07 * (1.0 - open)
	p[J.FACE].y = 0.6 * Anim.hill(u, 0.75, 0.95, 1.0, 1.01) + 0.5 * (1.0 - smoothstep(0.1, 0.4, u))
	p[J.EXPR].x = 5.0

## The first bit of it on a scrap of leaf: blown on, tried, far too hot, blown on again, and then eaten.
static func _hot(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var c := r.cue.x
	var blow := Anim.hill(c, 0.4, 0.7, 1.7, 2.0) + Anim.hill(c, 4.4, 4.7, 6.3, 6.6)
	var eat := Anim.hill(c, 2.1, 2.5, 2.8, 3.0) + Anim.hill(c, 6.8, 7.2, 7.7, 8.2)
	var ow := Anim.hill(c, 2.8, 2.95, 3.9, 4.3)
	Anim.hand(p, R, Vector3(-0.03, 0.275, 0.15).lerp(Vector3(-0.008, 0.35, 0.125), eat), HEAD if eat > 0.4 else CHEST, 0.6)
	Anim.hand(p, L, Vector3(0.03, 0.255, 0.14).lerp(Vector3(0.03 + 0.05 * sin(t * 22.0), 0.36, 0.17), ow), CHEST, 0.6)
	r.show("r", "ry_bit" if c < 7.6 else "")
	p[J.HEAD].x += 0.16 * blow - 0.14 * ow
	p[J.CHEST].x += 0.05 * blow
	var hop := maxf(0.0, sin(c * 11.0)) * ow + maxf(0.0, sin((c - 8.6) * 7.0)) * Anim.hill(c, 8.6, 8.7, 10.4, 10.6)
	p[J.HIPS].y += 0.018 * hop
	p[J.FOOT_L].y += 0.022 * hop
	p[J.LEG_L].x = 0.4 * hop
	p[J.FACE] = Vector3(0.8 * ow, 0.7 * ow + 0.5 * eat + 0.25 * absf(sin(t * 8.0)) * smoothstep(7.8, 8.0, c) * (1.0 - smoothstep(10.0, 10.4, c)), 0.3)
	p[J.EXPR].x = 3.0 if blow > 0.4 else (4.0 if ow > 0.4 else 1.0)

## Something heavy between two people, carried by its rings with small quick steps.
static func _haul(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var s := sin(t * 11.0) * clampf(r.cue.y, 0.0, 1.0)
	p[J.HIPS] = Vector3(0.006 * s, -0.022, -0.02)
	p[J.HIPR].x = 0.12
	AnimsTamil._reach_for(p, r.cue2, 0.0, 0.022, 0.9)
	Anim.hand(p, R, r.cue2 + Vector3(-0.03, 0, 0), ROOT, 0.35)
	Anim.hand(p, L, r.cue2 + Vector3(0.03, 0, 0), ROOT, 0.35)
	p[J.FOOT_L] += Vector3(0, maxf(0.0, s) * 0.02, 0)
	p[J.FOOT_R] += Vector3(0, maxf(0.0, -s) * 0.02, 0)
	p[J.EXPR].x = 4.0

## On the heels at the empty pan: a finger round the side of it, into the mouth, eyes shut with pleasure, and again.
static func _scrape(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsTamil._haunch(p, r)
	var c := fposmod(r.cue.x + r.rnd(3) * 1.5, 3.4)
	var dip := Anim.hill(c, 0.1, 0.5, 1.3, 1.7)
	var lick := Anim.hill(c, 1.6, 2.0, 2.8, 3.3)
	var a := lerpf(-0.8, 0.8, smoothstep(0.5, 1.3, c))
	var q := Vector3(-0.05, 0.2, 0.13).lerp(r.cue2 + Vector3(sin(a) * 0.06, 0.012, 0.02 * cos(a)), dip)
	AnimsTamil._reach_for(p, q, -1.0, 0.068, 0.9 * dip)
	Anim.hand(p, R, q.lerp(Vector3(-0.01, 0.345, 0.125), lick), HEAD if lick > 0.4 else ROOT, 0.5)
	Anim.hand(p, L, r.cue2 + Vector3(0.09, 0.05, -0.07), ROOT, 0.5)
	p[J.HEAD] += Vector3(-0.1 * lick, 0, 0.1 * lick * sin(t * 3.0))
	p[J.FACE] = Vector3(0.95 * lick, 0.35 * lick, 0.3)
	p[J.EXPR].x = 1.0

# ---------- ketupat, from hand to hand ----------

const ROUND := 5.0          # seconds of one parcel with each of the four; at the full round it changes hands

static func _mat_seat(p: PackedVector3Array, r: Anim.Rig) -> void:
	Anim.seat(p, Anim.SIDE if r.skirt and r.female else Anim.CROSSED)

## What two of them do alike: the right hand takes from the neighbour on the right as the round begins, the left gives
## to the neighbour on the left (cue2) as it ends. Leaves the hands in the lap between.
static func _row(p: PackedVector3Array, r: Anim.Rig, c: float, takes: bool) -> void:
	_mat_seat(p, r)
	var lap := Vector3(0.036, 0.135, 0.135)
	var give := Anim.seg(c, ROOT_GIVE, ROUND - 0.2) if c > 2.0 else 1.0 - Anim.seg(c, 0.0, 0.6)
	var take := (Anim.seg(c, ROUND - 0.9, ROUND - 0.1) if c > 2.0 else 1.0 - Anim.seg(c, 0.05, 0.8)) if takes else 0.0
	Anim.hand(p, L, lap.lerp(r.cue2, give), ROOT, 0.35)
	Anim.hand(p, R, Vector3(-lap.x, lap.y, lap.z).lerp(Vector3(-r.cue2.x, r.cue2.y, r.cue2.z), take), ROOT, 0.35)
	p[J.CHEST].x += 0.1
	p[J.CHEST].y += 0.16 * (give - take)
	p[J.HEAD] = Vector3(0.22 - 0.14 * maxf(give, take), 0.3 * (give - take), 0)
	p[J.EXPR].x = 1.0

const ROOT_GIVE := 4.2

## The first: a frond from the heap at her right, the strip pulled off the rib in one long pull, and once more.
static func _strip(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := fposmod(r.cue.y, ROUND)
	_row(p, r, c, false)
	var fetch := Anim.hill(c, 0.2, 0.7, 0.9, 1.4)
	var pull := maxf(Anim.seg(c, 1.5, 2.3) * (1.0 - Anim.seg(c, 2.3, 2.6)), Anim.seg(c, 2.7, 3.6) * (1.0 - Anim.seg(c, 3.8, 4.2)))
	p[J.TGT_R] = p[J.TGT_R].lerp(Vector3(-0.2, 0.07, 0.12), fetch).lerp(Vector3(-0.15, 0.24, 0.13), pull)
	p[J.CHEST].y += -0.25 * fetch - 0.12 * pull
	p[J.HEAD].y += -0.3 * fetch
	r.show("l", "ry_kp_leaf" if c > 1.2 else "")

## The second: over, under, over; the ends drawn tight by turns, and out of two strips there is a little box.
static func _weave(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := fposmod(r.cue.y, ROUND)
	_row(p, r, c, true)
	var on := Anim.hill(c, 0.7, 1.1, 3.8, 4.2)
	_plait(p, t, on)
	r.show("r", "ry_kp_leaf_r" if c < 0.75 else "")
	r.show("l", "" if c < 0.75 else ("ry_kp_leaf" if c < 2.5 else "ry_kp_case"))

static func _plait(p: PackedVector3Array, t: float, on: float) -> void:
	var a := t * 5.2
	var pull := maxf(0.0, sin(a * 0.5))
	p[J.TGT_L] += Vector3(-0.012 + 0.03 * pull, 0.02 + 0.006 * sin(a), 0.004) * on
	p[J.TGT_R] += Vector3(0.03 - 0.05 * pull, 0.03 + 0.02 * cos(a), 0.012 * sin(a)) * on
	p[J.HND_L] = Vector3(0, 0, 0.25 * sin(a * 0.5)) * on
	p[J.HEAD] += Vector3(0.04, 0, 0.05 * sin(a * 0.25)) * on

## The third: rice from the tub before her, with half a coconut, twice; the case is tapped so that it settles.
static func _fill(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := fposmod(r.cue.y, ROUND)
	_row(p, r, c, true)
	var tub := Vector3(-0.03, 0.075, 0.24)
	var dip := Anim.hill(c, 0.9, 1.3, 1.4, 1.8) + Anim.hill(c, 2.3, 2.6, 2.7, 3.0)
	var pour := Anim.hill(c, 1.6, 1.9, 2.1, 2.4) + Anim.hill(c, 2.8, 3.1, 3.3, 3.6)
	p[J.TGT_R] = p[J.TGT_R].lerp(tub, dip).lerp(Vector3(0.01, 0.215, 0.145), pour)
	p[J.TGT_L] += Vector3(0, 0.02 + 0.012 * maxf(0.0, sin(t * 16.0)) * Anim.hill(c, 3.5, 3.6, 4.0, 4.1), 0) * Anim.hill(c, 0.9, 1.2, 4.0, 4.2)
	p[J.CHEST].x += 0.16 * dip
	p[J.ITEM_R] = Vector3(0.5 * dip, 0, -1.1 * pour)
	r.show("r", "ry_kp_case_r" if c < 0.75 else ("ry_kp_cup" if c < 3.8 else ""))
	r.show("l", "" if c < 0.75 else ("ry_kp_case" if c < 2.0 else "ry_kp_full"))

## The fourth: closes the corner, ties the two ends in a loop with a tug, and lays it on the tray at her left (cue2).
static func _knot(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := fposmod(r.cue.y, ROUND)
	_row(p, r, c, true)
	var on := Anim.hill(c, 0.8, 1.2, 3.7, 4.0)
	var a := t * 4.0
	var tug := Anim.bump(c, 2.6, 3.2) + Anim.bump(c, 3.2, 3.8)
	p[J.TGT_R] += Vector3(0.024 - 0.06 * tug, 0.045 + 0.03 * tug + 0.014 * sin(a) * (1.0 - tug), 0.01 * cos(a)) * on
	p[J.TGT_L] += Vector3(0.0, 0.01 - 0.016 * tug, 0) * on
	p[J.HEAD].x += 0.05 * on
	r.show("r", "ry_kp_full_r" if c < 0.75 else "")
	r.show("l", "" if c < 0.75 else ("ry_kp_full" if c < 2.8 else "ry_kp_tied"))

## Watching the row, a child's own first one in the hands: it will not come right (a tongue out, the head on one side).
static func _crooked(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_mat_seat(p, r)
	Anim.hand(p, L, Vector3(0.03, 0.15, 0.13), ROOT, 0.4)
	Anim.hand(p, R, Vector3(-0.03, 0.15, 0.13), ROOT, 0.4)
	var c := fposmod(r.cue.x, 7.0)
	var look := Anim.hill(c, 4.4, 4.8, 6.3, 6.8)
	_plait(p, t * 0.6, 1.0 - look)
	p[J.TGT_L] += Vector3(0.0, 0.07, 0.03) * look
	p[J.CHEST].x += 0.14
	p[J.HEAD] += Vector3(0.24 - 0.2 * look, 0, 0.22 * sin(t * 0.7) + 0.14 * look)
	p[J.EXPR].x = 4.0 if look > 0.5 else 0.0

## Something small held out to somebody sitting opposite (cue2), or taken from them: both hands.
static func _hold_out(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_mat_seat(p, r)
	var on := Anim.hill(r.cue.x, 0.1, 0.9, 1.9, 2.7)
	var h := Vector3(0.0, 0.17, 0.13).lerp(r.cue2, on)
	AnimsTamil._reach_for(p, h, 0.0, 0.05, 0.6 * on)
	Anim.hand(p, L, h + Vector3(0.02, 0, 0), ROOT, 0.4)
	Anim.hand(p, R, h + Vector3(-0.022, -0.004, 0), ROOT, 0.4)
	p[J.HEAD].x -= 0.08 * on
	p[J.EXPR].x = 1.0

## The grandmother turns it once, pulls one strip, pulls the other, and it is straight.
static func _mend(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_mat_seat(p, r)
	var c := r.cue.x
	var turn := Anim.hill(c, 0.2, 0.8, 1.6, 2.0)
	var one := Anim.hill(c, 2.4, 3.1, 3.5, 3.9)
	var two := Anim.hill(c, 4.4, 5.1, 5.5, 5.9)
	Anim.hand(p, L, Vector3(0.026, 0.185 + 0.03 * turn, 0.135), ROOT, 0.4)
	Anim.hand(p, R, Vector3(-0.012, 0.2 + 0.02 * turn, 0.145).lerp(Vector3(-0.1, 0.26, 0.15), one).lerp(Vector3(-0.09, 0.16, 0.2), two), ROOT, 0.5)
	p[J.HND_L] = Vector3(0, 0.9 * sin(c * 2.4) * turn, 0)
	p[J.CHEST].x += 0.1
	p[J.HEAD] = Vector3(0.2, 0, 0.08 * sin(c * 1.1))
	r.show("l", "ry_kp_crooked" if c < 5.0 else "ry_kp_case")
	if c > 0.8 and c < 2.4 or c > 5.8:
		Anim.talk(p, t)
	p[J.EXPR].x = maxf(p[J.EXPR].x, 1.0)

## Holds up what has come right, high, for everybody to see, and hugs it.
static func _look_what(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var c := r.cue.x
	var up := Anim.hill(c, 0.1, 0.5, 4.6, 5.2)
	var hop := absf(sin(c * 7.0)) * Anim.hill(c, 0.4, 0.6, 3.0, 3.4)
	Anim.hand(p, L, Vector3(0.03, 0.24, 0.12).lerp(Vector3(0.05, 0.52, 0.09), up), CHEST, 0.6)
	Anim.hand(p, R, Vector3(-0.02, 0.235, 0.12).lerp(Vector3(-0.13, 0.4, 0.05), up), CHEST, 0.6)
	p[J.HIPS].y += 0.026 * hop
	p[J.FOOT_L].y = 0.024 * hop
	p[J.FOOT_R].y = 0.024 * hop
	p[J.HEAD].x -= 0.12 * up
	p[J.FACE] = Vector3(0, 0.6 * up, 0.5)
	p[J.EXPR].x = 5.0

## A bunch of five on a loop: down into the pot (cue2), and another one, done, up out of the steam.
static func _dunk(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var c := r.cue.x
	var down := Anim.hill(c, 0.3, 1.2, 2.6, 3.6)
	var q := Vector3(-0.07, 0.36, 0.15).lerp(r.cue2 + Vector3(0, 0.12, 0), down)
	AnimsTamil._reach_for(p, q, -1.0)
	Anim.hand(p, R, q, ROOT, 0.4)
	p[J.ITEM_R] = Vector3(-(p[J.CHEST].x + p[J.HIPR].x), 0, 0)
	r.show("r", "ry_bunch_raw" if c < 1.3 else ("" if c < 2.2 else "ry_bunch"))
	Anim.hand(p, L, Vector3(0.09, 0.2, 0.08).lerp(Vector3(0.05, 0.36, 0.17), Anim.hill(c, 2.0, 2.5, 3.6, 4.2)), CHEST, 0.5)
	p[J.HEAD].x += 0.1 * down
	p[J.FACE].x = 0.6 * Anim.bump(c, 2.0, 3.4)
	p[J.EXPR].x = 1.0

## The bunch is hooked over the pole above the head (cue2): on the toes, a push to see that it holds, a step back.
static func _hang(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var c := r.cue.x
	var up := Anim.hill(c, 0.1, 0.9, 1.9, 2.6)
	var h := Vector3(-0.07, 0.36, 0.15).lerp(r.cue2 + Vector3(0, 0.012, -0.012), up)
	p[J.HIPS].y += 0.012 * up
	p[J.LEG_L].x = 0.55 * up
	p[J.LEG_R].x = 0.55 * up
	p[J.CHEST].x -= 0.08 * up
	p[J.HEAD].x -= 0.35 * up
	Anim.hand(p, R, h, ROOT, 0.4)
	Anim.hand(p, L, Vector3(0.08, 0.2, 0.09).lerp(r.cue2 + Vector3(0.09, 0.0, -0.01), up), ROOT, 0.4)
	p[J.ITEM_R] = Vector3(-(p[J.CHEST].x + p[J.HIPR].x), 0, 0)
	r.show("r", "ry_bunch" if c < 1.2 else "")
	p[J.EXPR].x = 1.0

## Now she can do it: quick and sure, humming.
static func _weave_own(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_mat_seat(p, r)
	Anim.hand(p, L, Vector3(0.036, 0.15, 0.135), ROOT, 0.4)
	Anim.hand(p, R, Vector3(-0.036, 0.15, 0.135), ROOT, 0.4)
	_plait(p, t, 1.0)
	p[J.CHEST].x += 0.08
	p[J.HEAD] += Vector3(0.16, 0, 0.1 * sin(t * 1.8))
	p[J.EXPR].x = 1.0

# ---------- the morning of Raya ----------

const KISS_ON := 2.2        # of asking pardon: the brow is on the hand, and until when
const KISS_OFF := 6.2
const ASKED := 9.0

## Kneeling before father or mother: both hands take the elder's hand (cue2), the brow goes down on it and stays there
## for four long seconds; then up again, and one's own hand to the heart.
static func _ask(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	Anim.seat(p, Anim.KNEEL)
	var c := r.cue.x
	var take := Anim.hill(c, 0.3, 1.2, 6.8, 7.4)
	var bow := Anim.hill(c, 1.3, KISS_ON, KISS_OFF, 7.0)
	var heart := Anim.hill(c, 7.3, 7.8, 8.5, 9.0)
	var m := r.cue2
	var breath := 0.006 * sin(c * 2.2) * bow
	p[J.HIPS].z += 0.01 * take - 0.03 * bow
	p[J.HIPR].x = 0.1 * take + 0.2 * bow
	p[J.CHEST].x = 0.05 + 0.12 * take + clampf((0.33 - m.y) * 2.6, 0.2, 0.62) * bow + breath
	p[J.HEAD].x = -0.12 * take * (1.0 - bow) + 0.42 * bow + 0.14 * heart
	Anim.hand(p, L, Vector3(0.05, 0.12, 0.09).lerp(m + Vector3(0.014, -0.008, -0.012), take), ROOT, 0.3)
	Anim.hand(p, R, Vector3(-0.05, 0.12, 0.09).lerp(m + Vector3(-0.014, -0.012, -0.012), take), ROOT, 0.3)
	if heart > 0.4:
		Anim.reach(p, R, Vector3(0.008, 0.2, 0.105), heart, CHEST, 0.45)
	p[J.FACE] = Vector3(maxf(bow, 0.5 * heart), 0, -0.1)
	p[J.EXPR].x = 1.0

## The elder on the mat: the right hand given (cue2), the left on the bowed back (over cue.y, cue.z), slowly to and fro.
static func _pardon(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_mat_seat(p, r)
	var c := r.cue.x
	var give := Anim.hill(c, 0.2, 1.1, 6.6, 7.4)
	var pat := Anim.hill(c, 2.0, 2.8, 6.0, 6.8)
	var m := r.cue2
	var back := Vector3(r.cue.y * 0.82, m.y + 0.13, r.cue.z * 0.82) + Vector3(0, 0, 0.03 * sin(c * 2.6))
	AnimsTamil._reach_for(p, m, -1.0, 0.05, 0.4 * give)
	Anim.hand(p, R, Vector3(-0.06, 0.125, 0.1).lerp(m, give), ROOT, 0.3)
	Anim.hand(p, L, Vector3(0.06, 0.125, 0.1).lerp(back, pat), ROOT, 0.35)
	p[J.HND_L] = Vector3(0.6 * pat, 0, 0)
	p[J.HEAD] += Vector3(0.16 * give, 0, 0.08 * pat)
	p[J.FACE].x = 0.35 * pat
	if c > 3.4 and c < 6.6 or c > 7.4 and c < 8.8:
		Anim.talk(p, t)
	p[J.EXPR].x = maxf(p[J.EXPR].x, 1.0)

## The end of her shawl to one eye, to the other; she laughs at herself.
static func _tears(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_mat_seat(p, r)
	var c := r.cue.x
	var one := Anim.hill(c, 0.3, 0.9, 2.0, 2.4)
	var two := Anim.hill(c, 2.3, 2.7, 3.6, 4.2)
	var dab := 0.008 * sin(t * 9.0)
	Anim.hand(p, L, Vector3(0.05, 0.125, 0.1), ROOT, 0.4)
	Anim.hand(p, R, Vector3(-0.05, 0.13, 0.1).lerp(Vector3(-0.05, 0.4 + dab, 0.14), one).lerp(Vector3(0.045, 0.4 + dab, 0.142), two), CHEST if one + two > 0.4 else ROOT, 0.5)
	p[J.HEAD] = Vector3(0.14 * maxf(one, two) - 0.05, 0, 0.1 * one - 0.1 * two)
	p[J.FACE] = Vector3(0.9 * maxf(one, two), 0.3 * Anim.bump(c, 4.4, 5.6), 0.2)
	p[J.EXPR].x = 1.0

## Man and wife on their knees before one another: all four hands together (cue2), both heads bent to them.
static func _two(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	Anim.seat(p, Anim.KNEEL)
	var c := r.cue.x
	var on := Anim.hill(c, 0.2, 1.1, 5.6, 6.3)
	var bow := Anim.hill(c, 1.3, 2.1, 4.2, 5.0)
	Anim.hand(p, L, Vector3(0.05, 0.12, 0.09).lerp(r.cue2 + Vector3(0.024, 0.0, -0.006), on), ROOT, 0.35)
	Anim.hand(p, R, Vector3(-0.05, 0.12, 0.09).lerp(r.cue2 + Vector3(-0.024, 0.0, -0.006), on), ROOT, 0.35)
	p[J.CHEST].x = 0.05 + 0.08 * on + 0.16 * bow
	p[J.HEAD].x = 0.3 * bow - 0.04 * on
	p[J.FACE] = Vector3(0.85 * bow, 0, 0.3 * (1.0 - bow))
	if c > 2.4 and c < 4.0 or c > 5.0:
		Anim.talk(p, t)
	p[J.EXPR].x = maxf(p[J.EXPR].x, 1.0)

## Takes a small one by the shoulders (cue2) and turns them round the right way.
static func _turn_round(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var on := Anim.hill(r.cue.x, 0.1, 0.6, 2.2, 2.8)
	var way := 0.03 * sin(r.cue.x * 3.0)
	AnimsTamil._reach_for(p, r.cue2, 0.0, 0.0, 0.5 * on)
	Anim.reach(p, L, r.cue2 + Vector3(0.05, 0, way), on, ROOT, 0.4)
	Anim.reach(p, R, r.cue2 + Vector3(-0.05, 0, -way), on, ROOT, 0.4)
	p[J.HEAD].x += 0.1 * on
	p[J.FACE] = Vector3(0, 0.4 * Anim.bump(r.cue.x, 0.8, 2.4), 0.4)
	p[J.EXPR].x = 5.0

## Standing apart: the arms folded, half turned away, a look out of the corner of the eye, down again.
static func _apart(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var c := fposmod(t + r.rnd(3) * 4.0, 7.0)
	var look := Anim.hill(c, 2.6, 3.0, 4.2, 4.7)
	Anim.hand(p, L, Vector3(-0.045, 0.215, 0.115), CHEST, 0.5)
	Anim.hand(p, R, Vector3(0.045, 0.235, 0.105), CHEST, 0.5)
	p[J.HEAD] = Vector3(0.2 - 0.16 * look, 0.7 * look * (r.cue.y if r.cue.y != 0.0 else 1.0), 0)
	p[J.FACE] = Vector3(0.25, 0, -0.35)
	p[J.EXPR].x = 0.0

## A step, and a hand held out, and kept there until it is taken.
static func _hand_out(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var on := smoothstep(0.5, 1.4, r.cue.x)
	Anim.reach(p, R, Vector3(-0.03, 0.26, 0.21), on, CHEST, 0.2)
	Anim.palm(p, R, Vector3(-0.5 * on, 0, 0))
	p[J.CHEST].x += 0.08 * on
	p[J.HEAD].x += 0.06
	p[J.FACE].z = 0.4
	p[J.EXPR].x = 1.0

# ---------- lamps ----------

## The child that keeps count: one hand up before the face, the other takes finger after finger; cue.y is how many burn.
static func _count(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var n := r.cue.y
	var tap := absf(sin(t * 3.4)) * 0.012
	var finger := (fposmod(n, 5.0) - 2.0) * 0.009
	Anim.hand(p, L, Vector3(0.03, 0.3, 0.15), CHEST, 0.5)
	Anim.palm(p, L, Vector3(-1.2, 0, 0))
	Anim.hand(p, R, Vector3(0.012 + finger, 0.33 - tap, 0.16), CHEST, 0.6)
	var up := 1.0 if int(t * 0.42) % 3 == 1 else 0.0
	p[J.HEAD] = Vector3(0.1 - 0.12 * up, 0.35 * up, 0.08 * sin(t * 1.1))
	Anim.talk(p, t * 1.3)
	p[J.EXPR].x = maxf(p[J.EXPR].x, 1.0)

## A stake is set in the ground: both hands on it (cue2), three pushes with the whole weight, a pull to see that it holds.
static func _stake(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var c := r.cue.x
	var w := Anim.hill(c, 0.0, 0.5, 2.9, 3.4)
	var push := Anim.bump(c, 0.5, 1.1) + Anim.bump(c, 1.1, 1.7) + Anim.bump(c, 1.7, 2.3)
	var q := r.cue2 + Vector3(0, -0.05 - 0.03 * push, 0)
	p[J.HIPS].y -= 0.02 * push * w
	AnimsTamil._reach_for(p, q, 0.0, 0.02 * push, 0.7 * w)
	Anim.reach(p, R, q + Vector3(-0.012, 0.03, 0), w, ROOT, 0.5)
	Anim.reach(p, L, q + Vector3(0.012, -0.03, 0), w, ROOT, 0.5)
	p[J.FACE].x = 0.4 * push
	p[J.EXPR].x = 4.0 if push > 0.4 else 1.0

## A long taper held up with both hands (the story draws it; cue2 is where the right hand has it), small steps sideways
## (cue.z: how fast).
static func _taper(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var q := r.cue2
	AnimsTamil._reach_for(p, q, -1.0, 0.0, 0.3)
	Anim.hand(p, R, q, ROOT, 0.45)
	Anim.hand(p, L, q + Vector3(0.03, -0.075, 0.012), ROOT, 0.45)
	p[J.HEAD].x -= 0.12 + 0.3 * r.cue.y
	var s := sin(t * 9.0)
	p[J.FOOT_L].y += maxf(0.0, s) * 0.02 * r.cue.z
	p[J.FOOT_R].y += maxf(0.0, -s) * 0.02 * r.cue.z
	p[J.FACE].z = 0.4
	p[J.EXPR].x = 1.0

## On a rope, or under something heavy, with both hands at cue2 and the weight thrown the way it must go (cue.y: back
## when positive, forward when negative).
static func _heave(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var f := r.cue.y
	p[J.FOOT_L] = Vector3(0.012, 0, 0.035)
	p[J.FOOT_R] = Vector3(-0.012, 0, -0.04)
	p[J.HIPS] += Vector3(0, -0.018 * absf(f), -0.045 * maxf(f, 0.0) + 0.02 * maxf(-f, 0.0))
	p[J.HIPR].x -= 0.24 * f
	p[J.CHEST].x -= 0.1 * f
	Anim.hand(p, R, r.cue2 + Vector3(-0.014, 0.012, 0.03 * signf(f)), ROOT, 0.35)
	Anim.hand(p, L, r.cue2 + Vector3(0.014, -0.012, -0.02 * signf(f)), ROOT, 0.35)
	p[J.HEAD].x -= 0.18
	p[J.FACE] = Vector3(0.5 * absf(f), 0.3 * absf(f), -0.2)
	p[J.EXPR].x = 4.0

# ---------- the moon, the drum ----------

## Looking for the thin moon: a hand over the eyes, hardly moving, the head going slowly along the edge of the sky. When
## it is there (cue.y 1) the hand sinks and they stand a moment longer.
static func _seek(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t * 0.6)
	var there := r.cue.y
	var pan := sin(t * 0.5 + r.rnd(2) * 6.0) * (1.0 - there)
	var shade := (1.0 if r.seed % 3 != 1 else 0.0) * (1.0 - there)
	p[J.CHEST] += Vector3(-0.04, pan * 0.1, 0)
	p[J.HEAD] = Vector3(-0.16 - 0.06 * there, pan * 0.22, 0)
	Anim.hand(p, L, Vector3(0.03, 0.17, 0.115), CHEST, 0.4)
	Anim.hand(p, R, Vector3(-0.025, 0.175, 0.12).lerp(Vector3(-0.035, 0.47, 0.085), shade), HEAD if shade > 0.5 else CHEST, 0.6)
	if r.age == 0:
		p[J.HIPS].y += 0.01
		p[J.LEG_L].x = 0.5
		p[J.LEG_R].x = 0.5
	p[J.FACE] = Vector3(0.1 * (1.0 - there), 0.15 * there, 0.2 + 0.4 * there)
	p[J.EXPR].x = 1.0 if there > 0.5 else 0.0

## The strokes of the great drum as they are heard (tools/audio/effects.py, "beduk"): three slow ones, a run that grows
## faster and faster, one last.
const STROKES := [0.0, 1.1, 2.2, 3.1, 3.7, 4.15, 4.5, 4.78, 5.0, 5.18, 5.34, 5.9]
const PHRASE := 8.6

## At the great drum of the mosque: a broad stance, side on to it, a thick stick in each hand, by turns; the slow strokes
## come from behind the shoulder, the quick ones from the wrist. cue.y: seconds of the phrase, cue2: the middle of the skin.
static func _beduk(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var c := r.cue.y
	var hit := r.cue2
	p[J.FOOT_L] = Vector3(0.04, 0, 0.03)
	p[J.FOOT_R] = Vector3(-0.04, 0, -0.03)
	p[J.LEG_L] = Vector3(0, 0.35, 0.25)
	p[J.LEG_R] = Vector3(0, 0.35, 0.25)
	p[J.HIPS] = Vector3(0, -0.026, -0.006)
	var up_r := 0.32
	var up_l := 0.32
	var blow := 0.0
	for k in STROKES.size():
		var at: float = STROKES[k]
		var before: float = at - (STROKES[k - 1] as float) if k > 0 else 1.4
		var after: float = (STROKES[k + 1] as float) - at if k + 1 < STROKES.size() else 1.4
		var big := clampf(before * 0.95, 0.28, 1.0)
		var w := 0.0
		if c > at - before and c <= at:
			var u := (c - at + before) / before
			w = lerpf(0.32, big, smoothstep(0.0, 0.6, u)) * (1.0 - smoothstep(0.72, 1.0, u))
		elif c > at and c < at + after:
			w = 0.32 * smoothstep(0.0, 0.8, (c - at) / after)
		else:
			continue
		if k % 2 == 0:
			up_r = w
		else:
			up_l = w
		if c > at:
			blow = maxf(blow, 1.0 - smoothstep(0.0, 0.25, c - at)) * big
	var lean := up_r - up_l
	p[J.HIPR] = Vector3(0.04 + 0.07 * blow, 0.1 * lean, 0)
	p[J.CHEST] = Vector3(0.1 - 0.12 * maxf(up_r, up_l) + 0.12 * blow, 0.32 * lean, -0.05 * lean)
	p[J.HEAD] = Vector3(-0.04 + 0.08 * blow, -0.24 * lean, 0)
	var near := hit + Vector3(0, 0.03, -0.16)
	Anim.hand(p, R, (near + Vector3(-0.045, 0, 0)).lerp(Vector3(-0.17, 0.47, -0.02), up_r), ROOT, 0.45)
	Anim.hand(p, L, (near + Vector3(0.045, 0, 0)).lerp(Vector3(0.17, 0.47, -0.02), up_l), ROOT, 0.45)
	p[J.ITEM_R] = Vector3(1.6, 0.18, 0).lerp(Vector3(-0.35, 0, 0.3), up_r)
	p[J.ITEM_L] = Vector3(1.6, -0.18, 0).lerp(Vector3(-0.35, 0, -0.3), up_l)
	p[J.FACE] = Vector3(0.3 * blow, 0, -0.1)
	p[J.EXPR].x = 0.0

# ---------- from house to house ----------

## Sitting together in the half dark: hands in the lap, a slow rocking all in one time (cue.y, the clock of the story),
## the lips hardly moving. What is said is not told anywhere.
static func _murmur(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_mat_seat(p, r)
	var a := sin(r.cue.y * 1.5)
	Anim.hand(p, BOTH, Vector3(0.05, 0.125, 0.1), ROOT, 0.4)
	p[J.CHEST] += Vector3(0.05 + 0.025 * a, 0, 0.03 * a)
	p[J.HEAD] = Vector3(0.12, 0, 0.02 * a)
	p[J.FACE] = Vector3(0.45, 0.1 + 0.1 * absf(sin(t * 5.0)), 0)
	p[J.EXPR].x = 0.0

## Seated, a cup or a bowl with both hands to the lips, and down again.
static func _sip(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_mat_seat(p, r)
	var c := fposmod(t + r.rnd(3) * 5.0, 6.0)
	var up := Anim.hill(c, 0.6, 1.3, 2.6, 3.2)
	var h := Vector3(-0.012, 0.19, 0.135).lerp(Vector3(-0.006, 0.33, 0.15), up)
	Anim.hand(p, R, h, HEAD if up > 0.4 else CHEST, 0.5)
	Anim.hand(p, L, h + Vector3(0.036, -0.016, 0.004), HEAD if up > 0.4 else CHEST, 0.5)
	p[J.ITEM_R] = Vector3(-0.7 * smoothstep(0.6, 1.0, up), 0, 0)
	p[J.HEAD] = Vector3(0.1 - 0.24 * up, 0.4 * Anim.hill(c, 3.6, 4.0, 5.2, 5.6) * (1.0 if r.seed % 2 == 0 else -1.0), 0)
	p[J.FACE].x = 0.7 * up
	p[J.EXPR].x = 3.0 if up > 0.6 else 1.0
	if c > 3.8 and c < 5.4:
		Anim.talk(p, t)

# ---------- the shares of Haji ----------

const FOLD := 4.8           # seconds of one parcel, from the open leaf to the row

## A share is wrapped: one side of the leaf over, the other over, turned, a string round it twice and a tug; then it is
## set down in the row (cue2).
static func _fold(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	_mat_seat(p, r)
	var c := fposmod(r.cue.y, FOLD)
	var one := Anim.bump(c, 0.3, 1.1)
	var two := Anim.bump(c, 1.0, 1.8)
	var tie := Anim.hill(c, 1.9, 2.1, 3.1, 3.3)
	var tug := Anim.bump(c, 2.7, 3.2)
	var put := Anim.hill(c, 3.3, 4.0, 4.1, 4.7)
	var work := Vector3(0, 0.08, 0.17)
	var h := work.lerp(r.cue2 + Vector3(0, 0.03, 0), put)
	AnimsTamil._reach_for(p, h, 0.0, 0.06, 0.3 + 0.5 * put)
	Anim.hand(p, L, h + Vector3(0.05 - 0.07 * one + 0.05 * tug, 0.05 * one + 0.02 * tie, 0), ROOT, 0.45)
	Anim.hand(p, R, h + Vector3(-0.05 + 0.07 * two - 0.05 * tug, 0.05 * two + 0.02 * tie + 0.02 * sin(c * 9.0) * tie, 0), ROOT, 0.45)
	r.show("prop", "ry_share" if c < 1.7 else ("ry_parcel" if c < 4.05 else ""))
	p[J.PROP_P] = h + Vector3(0, -0.05, 0.0) if put > 0.02 else Vector3(0, 0.004, 0.17)
	p[J.HEAD].x += 0.16
	p[J.EXPR].x = 1.0

## The eldest looks from share to share, takes a piece off the one that has come out big (cue2) and lays it on the one
## that has come out small (over cue.y, cue.z); sits back and looks again.
static func _even(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_mat_seat(p, r)
	var c := fposmod(r.cue.x, 9.0)
	var take := Anim.hill(c, 2.0, 2.9, 3.3, 4.0)
	var lay := Anim.hill(c, 3.6, 4.5, 4.9, 5.8)
	var to := Vector3(r.cue.y, 0.05, r.cue.z)
	var h := Vector3(-0.055, 0.14, 0.1).lerp(r.cue2 + Vector3(0, 0.04, 0), take).lerp(to, lay)
	AnimsTamil._reach_for(p, h, -1.0, 0.06, 0.8 * maxf(take, lay))
	Anim.hand(p, R, h, ROOT, 0.4)
	Anim.hand(p, L, Vector3(0.06, 0.125, 0.09).lerp(Vector3(0.03, 0.33, 0.12), Anim.hill(c, 0.2, 0.8, 1.6, 2.1)), ROOT, 0.5)
	p[J.HEAD] += Vector3(0.2, 0.3 * sin(c * 1.4) * (1.0 - maxf(take, lay)), 0.06)
	r.show("r", "ry_piece" if c > 3.1 and c < 4.7 else "")
	if c > 6.4:
		Anim.talk(p, t)
	p[J.EXPR].x = maxf(p[J.EXPR].x, 1.0)

## At the door: a parcel taken with both hands (cue2), held to the breast; then the right hand on the heart, and a nod.
static func _receive(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var c := r.cue.x
	var out := Anim.hill(c, 0.2, 1.1, 1.7, 2.5)
	var heart := Anim.hill(c, 2.7, 3.4, 5.6, 6.4)
	var q := Vector3(0, 0.215, 0.125).lerp(r.cue2, out)
	AnimsTamil._reach_for(p, q, 0.0, 0.0, 0.5 * out)
	Anim.hand(p, L, q + Vector3(0.045, -0.004, 0), ROOT if out > 0.02 else CHEST, 0.45)
	Anim.hand(p, R, (q + Vector3(-0.045, -0.004, 0)).lerp(Vector3(0.006, 0.285, 0.115), heart), ROOT if out > 0.02 else CHEST, 0.45)
	r.show("both", "ry_parcel" if c > 1.35 else "")
	p[J.LOAD_P] = Vector3(0.02 * heart, 0, 0)
	p[J.LOAD_R] = Vector3(-(p[J.CHEST].x + p[J.HIPR].x), 0, 0)
	p[J.HEAD].x += 0.2 * Anim.bump(c, 3.2, 5.0)
	p[J.FACE].x = 0.7 * Anim.bump(c, 3.2, 5.0)
	if c > 5.4 and c < 8.0:
		Anim.talk(p, t)
	p[J.EXPR].x = maxf(p[J.EXPR].x, 1.0)

## On the heels at a bamboo that leans over the embers: it is taken with both hands (cue2) and rolled a quarter round.
static func _roll(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	AnimsTamil._haunch(p, r)
	var c := fposmod(r.cue.x, 8.0)
	var on := Anim.hill(c, 0.3, 1.0, 4.6, 5.3)
	var roll := sin(c * 3.2) * on
	var hot := Anim.hill(c, 5.4, 5.7, 6.8, 7.2)
	AnimsTamil._reach_for(p, r.cue2, 0.0, 0.068, 0.8 * on)
	Anim.hand(p, R, Vector3(-0.07, 0.15, 0.12).lerp(r.cue2 + Vector3(-0.02, 0.02 + 0.016 * roll, 0.0), on).lerp(Vector3(-0.02 + 0.01 * sin(c * 14.0), 0.2, 0.14), hot), ROOT, 0.45)
	Anim.hand(p, L, Vector3(0.07, 0.15, 0.12).lerp(r.cue2 + Vector3(0.025, -0.05 - 0.016 * roll, 0.0), on).lerp(Vector3(0.02 - 0.01 * sin(c * 14.0), 0.2, 0.14), hot), ROOT, 0.45)
	p[J.HEAD] += Vector3(0.12, 0.12 * roll, 0)
	p[J.EXPR].x = 3.0 if hot > 0.5 else 0.0

# ---------- at the table, and at the pan of soup ----------

## At the cloth with everybody: a hand to the dishes, to the mouth, a word to the neighbour.
static func _table(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_mat_seat(p, r)
	var c := fposmod(t + r.rnd(3) * 6.0, 6.0)
	var out := Anim.hill(c, 0.3, 1.0, 1.4, 2.0)
	var up := Anim.hill(c, 1.9, 2.4, 2.9, 3.4)
	var h := Vector3(-0.055, 0.125, 0.1).lerp(Vector3(-0.03, 0.09, 0.27), out).lerp(Vector3(-0.012, 0.345, 0.135), up)
	AnimsTamil._reach_for(p, h, -1.0, 0.05, 0.7 * out)
	Anim.hand(p, R, h, HEAD if up > 0.4 else ROOT, 0.45)
	Anim.hand(p, L, Vector3(0.06, 0.125, 0.1), ROOT, 0.4)
	p[J.HEAD].y = 0.5 * Anim.hill(c, 3.9, 4.3, 5.4, 5.8) * (1.0 if r.seed % 2 == 0 else -1.0)
	p[J.FACE].y = 0.2 * absf(sin(t * 9.0)) * Anim.hill(c, 3.2, 3.3, 3.9, 4.0)
	if c > 4.2 and c < 5.6:
		Anim.talk(p, t)
	p[J.EXPR].x = maxf(p[J.EXPR].x, 1.0)

## The smallest stands before somebody with both hands held up as they have seen the others do it.
static func _small_ask(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var on := smoothstep(0.1, 0.8, r.cue.x)
	var nod := Anim.bump(fposmod(r.cue.x, 2.4), 1.0, 2.0)
	Anim.hand(p, L, Vector3(0.03, 0.2, 0.12).lerp(Vector3(0.026, 0.3, 0.19), on), CHEST, 0.4)
	Anim.hand(p, R, Vector3(-0.03, 0.2, 0.12).lerp(Vector3(-0.026, 0.3, 0.19), on), CHEST, 0.4)
	p[J.CHEST].x += 0.2 * nod
	p[J.HEAD].x += -0.2 * on + 0.35 * nod
	p[J.EXPR].x = 1.0

## Something small given from the mat (cue2).
static func _give_sitting(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	_mat_seat(p, r)
	var on := Anim.hill(r.cue.x, 0.2, 1.1, 1.7, 2.6)
	var h := Vector3(-0.055, 0.13, 0.1).lerp(r.cue2, on)
	AnimsTamil._reach_for(p, h, -1.0, 0.05, 0.6 * on)
	Anim.hand(p, R, h, ROOT, 0.4)
	Anim.hand(p, L, Vector3(0.06, 0.125, 0.1), ROOT, 0.4)
	p[J.HEAD].x += 0.1
	p[J.EXPR].x = 1.0

## A coin, turned this way and that close before the eyes.
static func _look_coin(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var c := r.cue.x
	Anim.hand(p, R, Vector3(-0.012, 0.33 + 0.01 * sin(c * 2.0), 0.17), CHEST, 0.6)
	Anim.hand(p, L, Vector3(0.03, 0.27, 0.15), CHEST, 0.6)
	p[J.HND_R] = Vector3(0, 0.8 * sin(c * 3.0), 0)
	p[J.HEAD] = Vector3(0.06, 0, 0.12 * sin(c * 1.5))
	p[J.HIPS].y += 0.012 * absf(sin(c * 6.0)) * Anim.hill(c, 1.6, 1.8, 3.6, 3.8)
	p[J.FACE] = Vector3(0, 0.5 * Anim.bump(c, 0.2, 1.6), 0.6)
	p[J.EXPR].x = 1.0

## A ladle from the pan (cue2), lifted, and let down over a bowl (over cue.y, cue.z).
static func _scoop(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var c := r.cue.x
	var dip := Anim.hill(c, 0.1, 0.7, 0.9, 1.4)
	var pour := Anim.hill(c, 1.2, 1.8, 2.1, 2.7)
	var q := Vector3(-0.07, 0.36, 0.17).lerp(r.cue2 + Vector3(0, 0.15, 0), dip).lerp(Vector3(r.cue.y, 0.36, r.cue.z), pour)
	AnimsTamil._reach_for(p, q, -1.0, 0.0, 0.8)
	Anim.hand(p, R, q, ROOT, 0.5)
	p[J.ITEM_R] = Vector3(-(p[J.CHEST].x + p[J.HIPR].x), 0, 0.8 * Anim.hill(c, 1.7, 1.9, 2.2, 2.5))
	Anim.hand(p, L, Vector3(0.09, 0.19, 0.08), CHEST, 0.45)
	p[J.HEAD].x += 0.1
	p[J.EXPR].x = 1.0

## Eating from a leaf on the knees with the right hand.
static func _leaf_meal(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_mat_seat(p, r)
	var c := fposmod(t, 4.0)
	var down := Anim.hill(c, 0.1, 0.6, 1.0, 1.5)
	var up := Anim.hill(c, 1.4, 2.0, 2.5, 3.0)
	Anim.hand(p, R, Vector3(-0.055, 0.14, 0.1).lerp(Vector3(-0.02, 0.1, 0.2), down).lerp(Vector3(-0.012, 0.345, 0.135), up), HEAD if up > 0.4 else ROOT, 0.45)
	Anim.hand(p, L, Vector3(0.07, 0.085, 0.17), ROOT, 0.4)
	p[J.PROP_P] = Vector3(0, 0.055, 0.19)
	p[J.HEAD].x += 0.14 * down
	p[J.FACE].y = 0.2 * absf(sin(t * 9.0)) * Anim.hill(c, 2.8, 2.9, 3.8, 3.9)
	p[J.EXPR].x = 1.0
