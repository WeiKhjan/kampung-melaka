class_name AnimsStall
extends RefCounted
## At the cloth stall (ClothStall). The keeper stands behind the counter (its top 0.23 above the ground, its back edge
## 0.18 before them): a length is thrown open across it, measured along the forearm from the elbow to the fingertip three
## times, and the folded headcloth is held out on both palms. The keeper never touches a customer: whoever has bought
## winds the cloth round their own head, or pins their own hair, then turns round once and pats the sleeve.
##
## What is in their hands has the colours of the set that is sold (item): a bolt, the length on the counter, the strip
## along the arm, the folds that heap up, the headcloth, its loose end.

const J := Anim.J
const L := Anim.L
const R := Anim.R
const BOTH := Anim.BOTH
const CHEST := Anim.CHEST
const ROOT := Anim.ROOT
const HEAD := Anim.HEAD
const NONE := Vector3(0.001, 0.001, 0.001)

const TOP := 0.236         # where cloth lies on the counter
const LEN_UNROLL := 3.4
const LEN_MEASURE := 4.8
const LEN_OFFER := 3.4
const LEN_TIE := 4.6
const LEN_SHOW := 5.2
const PARTS: Array[String] = ["len", "bolt", "strip", "heap", "hat", "tail"]
const WOUND := ["kerchief", "destar", "tengkolok", "turban", "kdcloth", "barkband", "beadband", "labong", "rattanband"]   # headgear that is wound on (Outfits.SETS "head")

static func install() -> void:
	for what in PARTS:
		Anim.register_item("st_" + what, _item.bind(what, "", 0), "both" if what == "hat" else "prop")
	Anim.register_item("st_pin", _pin, "r")
	Anim.register("st_unroll", {"fn": _unroll, "len": LEN_UNROLL, "loop": false, "items": {"prop": "st_len", "prop2": "st_bolt"}, "face": "happy"})
	Anim.register("st_measure", {"fn": _measure, "len": LEN_MEASURE, "loop": false, "items": {"prop": "st_strip", "prop2": "st_heap"}, "face": "focus"})
	Anim.register("st_offer", {"fn": _offer, "len": LEN_OFFER, "loop": false, "items": {"both": "st_hat"}, "face": "happy"})
	Anim.register("st_tie", {"fn": _tie, "len": LEN_TIE, "loop": false, "items": {"prop": "st_tail", "prop2": "st_tail"}, "face": "calm"})
	Anim.register("st_show", {"fn": _show, "len": LEN_SHOW, "loop": false, "face": "happy"})

## The name of a thing in the colours of a set in the colourway `variant` (made when it is first asked for).
static func item(what: String, garb: String, variant: int) -> String:
	if not Outfits.has(garb):
		return "st_" + what
	var v := posmod(variant, 3)
	var id := "st_%s_%s_%d" % [what, garb, v]
	if not Anim.ITEMS.has(id):
		Anim.register_item(id, _item.bind(what, garb, v), "both" if what == "hat" else "prop")
	return id

## [the cloth of it, its border, the headcloth, the stuff]
static func colours(garb: String, v: int) -> Array:
	if not Outfits.has(garb):
		return [ModelsCloth.INDIGO, ModelsCloth.PLAIN, ModelsCloth.SAPPAN, MB.COTTON]
	var s: Dictionary = Outfits.SETS[garb]
	return [Color(str(s["bottom"][v])), Color(str(s["top"][v])), Color(str(s["cloth"][v])), MB.SILK if int(s["grade"]) == 2 else MB.COTTON]

static func _item(what: String, garb: String, v: int) -> ArrayMesh:
	var b := MB.new()
	var k := colours(garb, v)
	var c: Color = k[0]
	var e: Color = k[1]
	var h: Color = k[2]
	var m: float = k[3]
	if absf(c.get_luminance() - e.get_luminance()) < 0.08:   # (a border that can be seen)
		e = e.darkened(0.35) if e.get_luminance() > 0.4 else e.lightened(0.4)
	match what:
		"len":   # lies on the counter from the origin one unit toward -x, a hand and a half broad, in soft waves
			var rows: Array = []
			for r in 17:
				var u := r / 16.0
				var row := PackedVector3Array()
				for j in 8:
					row.append(Vector3(-u, 0.004 + 0.0035 * (1.0 + sin(r * 1.35 + j * 0.22)), (j / 7.0 - 0.5) * 0.15))
				rows.append(row)
			ModelsCloth.sheet(b, rows, func(q: float, w: float) -> Color: return e if q < 0.15 or q > 0.85 or w < 0.05 else (c.lightened(0.05) if int(w * 16.0) % 2 == 0 else c), m)
		"bolt":   # rolled on a flat stick, along z
			b.cyl(0.024, 0.024, 0.15, 0, 0.0, -0.075, c, m, 11, Vector3(PI * 0.5, 0, 0), 0.12)
			for s: float in [-0.066, 0.055]:
				b.cyl(0.0248, 0.0248, 0.012, 0, 0.0, s, e, m, 11, Vector3(PI * 0.5, 0, 0), 0.0)
			b.box(0.018, 0.006, 0.18, 0, -0.003, 0, ModelsCloth.HARD, MB.WOOD)
		"strip":   # hangs one unit down (stretched between two points), folded to the breadth of a hand
			b.box(0.046, 1.0, 0.007, 0, -1.0, 0, c, m, Vector3.ZERO, 0.05)
			for s: float in [-0.0195, 0.0195]:
				b.box(0.0065, 1.0, 0.0084, s, -1.0, 0, e, m, Vector3.ZERO, 0.0)
		"heap":   # soft folds one on another; as many as have been measured (its height is stretched)
			for q in 5:
				var x := 0.007 * (1 if q % 2 == 0 else -1)
				b.box(0.115, 0.011, 0.085, x, q * 0.0125, 0, c.darkened(0.05 * (q % 2)), m, Vector3(0, 0.05 * (q % 3 - 1), 0), 0.1)
				b.cyl(0.0062, 0.0062, 0.085, x + (0.057 if q % 2 == 0 else -0.057), q * 0.0125 + 0.006, -0.0425, c.lightened(0.06), m, 6, Vector3(PI * 0.5, 0, 0), 0.0)
				b.box(0.116, 0.0118, 0.01, x, q * 0.0125, 0.036, e, m, Vector3(0, 0.05 * (q % 3 - 1), 0), 0.0)
		"hat":   # the folded headcloth on the length: what is held out, taken and carried round behind the cloths
			for q in 2:
				b.box(0.125, 0.015, 0.09, 0, -0.022 + q * 0.0155, 0, c.darkened(0.05 * q), m, Vector3.ZERO, 0.1)
				b.cyl(0.008, 0.008, 0.125, -0.0625, -0.0145 + q * 0.0155, 0.045, c.lightened(0.06), m, 6, Vector3(0, 0, -PI * 0.5), 0.0)
			for s: float in [-0.052, 0.052]:
				b.box(0.008, 0.0325, 0.1, s, -0.0225, 0.0, e, m, Vector3.ZERO, 0.0)
			b.box(0.08, 0.014, 0.07, 0, 0.0095, 0, h, m, Vector3(0, 0.12, 0), 0.08)
			b.extrude(PackedVector2Array([Vector2(-0.036, -0.03), Vector2(0.036, -0.03), Vector2(0.0, 0.034)]), 0.005, 0, 0.0255, 0, h.lightened(0.12), m, Vector3(-PI * 0.5, 0.12, 0))
			if garb.contains("_f_"):   # a hairpin laid on it
				b.tube(PackedVector3Array([Vector3(-0.03, 0.033, 0.012), Vector3(0.036, 0.033, -0.004)]), 0.0026, _metal(garb), MB.GOLD if garb.ends_with("fine") else MB.WOOD, 4)
				b.sph(0.0075, 0.038, 0.034, -0.005, _metal(garb).lightened(0.1), MB.GOLD if garb.ends_with("fine") else MB.WOOD, Vector3.ONE, 6, 4)
		"tail":   # the loose end of the headcloth: hangs one unit down, stretched between the knot and the hand
			b.box(0.042, 1.0, 0.009, 0, -1.0, 0, h, m, Vector3.ZERO, 0.06)
			b.box(0.007, 1.0, 0.0102, 0.0145, -1.0, 0, h.lightened(0.3) if h.get_luminance() < 0.6 else h.darkened(0.25), m, Vector3.ZERO, 0.0)
	b.pattern(0, 2.0)   # (held close: finer than on a house)
	return b.build()

static func _metal(garb: String) -> Color:
	return ModelsStall.BRASS if garb.ends_with("fine") else ModelsCloth.HARD.lightened(0.15)

static func _pin() -> ArrayMesh:
	var b := MB.new()
	b.tube(PackedVector3Array([Vector3(0, -0.045, 0), Vector3(0, 0.07, 0)]), 0.0048, ModelsStall.BRASS, MB.GOLD, 5, 0.0025)
	b.sph(0.014, 0, -0.05, 0, ModelsStall.BRASS.lightened(0.15), MB.GOLD, Vector3.ONE, 7, 5)
	return b.build()

# ---------- the keeper ----------

## UNROLL: the bolt is swung back to their left and thrown along the counter; the length runs out behind it. Then the
## flat hand goes over the cloth twice, and a look up: well?
static func _unroll(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var c := minf(r.ph, 0.9999) * LEN_UNROLL
	var back := Anim.hill(c, 0.05, 0.5, 0.62, 0.86)
	var fling := Anim.seg(c, 0.62, 1.0)
	var run := Anim.seg(c, 0.68, 1.3)
	var smooth := Anim.hill(c, 1.4, 1.7, 2.7, 3.0)
	var q := fposmod((c - 1.6) / 0.6, 1.0)
	var over := 0.5 - 0.5 * cos(PI * clampf(q * 1.25, 0.0, 1.0))
	var ask := Anim.hill(c, 2.7, 3.0, 3.35, 3.4)
	AnimsWork._feet(p, r, 0.022, 0.008)
	p[J.HIPS] = Vector3(0.016 * back - 0.016 * fling * (1.0 - ask), -0.006, 0.0)
	p[J.HIPR] = Vector3(0.05, 0.3 * back - 0.16 * fling * (1.0 - smooth) * (1.0 - ask), 0)
	p[J.CHEST] = Vector3(0.2 + 0.1 * fling * (1.0 - ask) - 0.12 * ask, 0.38 * back - 0.3 * fling * (1.0 - smooth) * (1.0 - ask) - 0.12 * smooth * (over - 0.5), 0)
	p[J.HEAD] = Vector3(0.1 - 0.2 * ask, 0.15 * back - 0.12 * fling * (1.0 - ask), 0.1 * ask)
	var z := 0.262
	var from := Vector3(0.15, 0.31, 0.2)
	var bolt := Vector3(0.03, 0.27, 0.2).lerp(from, Anim.seg(c, 0.05, 0.5))
	if c > 0.62:
		bolt = from.lerp(Vector3(-0.275, TOP + 0.026, z), run)
		bolt.y += 0.05 * sin(PI * minf(run * 1.4, 1.0))
	var end := Vector3(0.175, TOP, z)
	# the left hand keeps the end of the cloth down, the right one throws and lets go
	AnimsWork._go(p, r, L, bolt + Vector3(0.05, 0.0, -0.01), ROOT, 1.0 - fling, 0.4)
	AnimsWork._go(p, r, L, Vector3(0.12, TOP + 0.022, 0.225), ROOT, fling, 0.4)
	var give := Vector3(maxf(bolt.x, -0.17), maxf(bolt.y, TOP + 0.03), 0.215)
	AnimsWork._go(p, r, R, give + Vector3(-0.03 * (1.0 - fling), 0, 0), ROOT, 1.0, 0.4)
	AnimsWork._go(p, r, R, Vector3(0.05 - 0.2 * over, TOP + 0.02 + 0.03 * Anim.bump(q, 0.8, 1.0), 0.225), ROOT, smooth, 0.4)
	AnimsWork._go(p, r, R, Vector3(-0.13, 0.27, 0.2), ROOT, ask, 0.3)   # (the open hand: there it is)
	AnimsWork._go(p, r, L, Vector3(0.13, 0.27, 0.2), ROOT, ask, 0.3)
	AnimsWork._fit(p, r)
	p[J.HND_L] = Vector3(0.3, 0, 0.7) * ask
	p[J.HND_R] = Vector3(0.3, 0, -0.7) * ask
	if c > 0.62:
		p[J.PROP_P] = end if run > 0.1 else bolt
		p[J.PROP_S] = Vector3(maxf(0.02, end.x - bolt.x), 1.0 + 1.5 * (1.0 - run), 1.0)
		p[J.PROP_R] = Vector3(0, 0, atan2(end.y - (bolt.y - 0.026), end.x - bolt.x) if run < 1.0 else 0.0)
	else:
		p[J.PROP_S] = NONE
	p[J.PROP2_P] = bolt
	p[J.PROP2_R] = Vector3(0, 0, run * 9.0)
	p[J.PROP2_S] = Vector3(1, 1, 1) * 1.0 if run < 0.05 else Vector3(1.0 - 0.45 * run, 1.0 - 0.45 * run, 1.0)
	p[J.FACE] = Vector3(0, 0.2 * ask, 0.5 * ask)
	if ask > 0.4:
		Anim.talk(p, c)

## MEASURE: the left forearm lies level before the breast; the right hand draws the cloth along it from the elbow to
## the fingertip and lets the measured piece down on the counter. Three times, and the heap grows.
static func _measure(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var c := minf(r.ph, 0.9999) * LEN_MEASURE
	var each := 1.42
	var n := clampi(int((c - 0.15) / each), 0, 2)
	var q := clampf((c - 0.15 - n * each) / each, 0.0, 1.0)
	var done := Anim.seg(c, 4.36, 4.62)
	var draw := Anim.seg(q, 0.08, 0.56)
	var drop := Anim.seg(q, 0.6, 0.84)
	var back := Anim.seg(q, 0.86, 1.0) if n < 2 else 0.0
	AnimsWork._feet(p, r, 0.02, 0.01)
	p[J.HIPS] = Vector3(0, -0.004, 0)
	p[J.HIPR] = Vector3(0.03, 0.0, 0)
	p[J.CHEST] = Vector3(0.1 + 0.12 * drop * (1.0 - back), 0.12 - 0.2 * draw * (1.0 - back), 0)
	p[J.HEAD] = Vector3(0.2 - 0.12 * done, 0.22 - 0.42 * draw * (1.0 - back) + 0.1 * done, 0.05)
	var elbow := Vector3(0.142, 0.245, 0.135)
	var tip := Vector3(-0.015, 0.292, 0.222)
	var down := Vector3(-0.115, TOP + 0.035, 0.225)
	var pull := elbow.lerp(tip + Vector3(-0.03, 0.006, 0.005), draw)
	pull.y += 0.018 * sin(PI * draw)
	pull = pull.lerp(down, drop).lerp(elbow, back)
	pull = pull.lerp(Vector3(-0.1, 0.25, 0.2), done)
	Anim.hand(p, L, Vector3(0.0, 0.284, 0.205).lerp(Vector3(0.1, 0.25, 0.2), done), ROOT, 0.85 * (1.0 - done) + 0.3)
	Anim.hand(p, R, pull, ROOT, 0.45)
	AnimsWork._fit(p, r)
	p[J.HND_L] = Vector3(0.0, 0.0, 0.5) * (1.0 - done)
	var a := elbow + Vector3(0, 0.022, 0.012)
	var end := p[J.TGT_R] + Vector3(0.0, 0.004, 0.012)
	a = a.lerp(tip + Vector3(0, 0.012, 0.01), drop)          # (it slides off the arm after the hand)
	if back > 0.0 or done > 0.3 or draw < 0.03:
		p[J.PROP_S] = NONE
	else:
		AnimsWork._line(p, J.PROP_P, a, end)
	var heap := n + drop
	p[J.PROP2_P] = Vector3(-0.115, TOP, 0.262)
	p[J.PROP2_S] = Vector3(1.0, clampf(heap / 3.0, 0.02, 1.0), 1.0) if heap > 0.05 else NONE
	p[J.FACE] = Vector3(0.1, 0.25 * Anim.bump(q, 0.6, 0.8), 0.3 * done)   # (counted under the breath)

## OFFER: the folded cloth on both open palms, held out with a small bow, and the hands come home empty.
static func _offer(p: PackedVector3Array, r: Anim.Rig, _t: float, k: float) -> void:
	var c := minf(r.ph, 0.9999) * LEN_OFFER
	var out := Anim.hill(c, 0.2, 0.95, 2.0, 2.7)
	var bow := Anim.hill(c, 0.7, 1.2, 1.9, 2.4)
	AnimsWork._feet(p, r, 0.016, 0.006)
	p[J.CHEST] = Vector3(0.04 + 0.2 * out, 0, 0)
	p[J.HEAD] = Vector3(0.04 + 0.16 * bow, 0, 0.04 * out)
	Anim.hand(p, BOTH, Vector3(0.058, 0.225, 0.13).lerp(Vector3(0.05, 0.268, 0.222), out), CHEST, 0.42)
	p[J.HND_L] = Vector3(0.25, 0, 0.5)
	p[J.HND_R] = Vector3(0.25, 0, -0.5)
	p[J.FACE] = Vector3(0.45 * bow, 0, 0.7)
	if c > 2.3:
		Anim.talk(p, k)

# ---------- whoever has bought ----------

## TIE ON: a headcloth is wound round the head, knotted at the temple and pulled tight; a knot of hair is held in the
## left hand while the right one pushes the pin through; a cap is set straight. Then a pat to see that it holds.
static func _tie(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := minf(r.ph, 0.9999) * LEN_TIE
	var how: String = str(Outfits.SETS[r.dress_g]["head"]) if Outfits.has(r.dress_g) else ("knot" if r.female else "destar")
	AnimsWork._feet(p, r, 0.012, 0.006)
	var up := Anim.hill(c, 0.05, 0.55, 4.1, 4.55)
	var pat := Anim.hill(c, 3.35, 3.6, 4.0, 4.3)
	p[J.PROP_S] = NONE
	p[J.PROP2_S] = NONE
	if how in WOUND:
		var wind := clampf((c - 0.6) / 1.6, 0.0, 1.0)
		var w := wind * TAU * 2.0                             # twice round
		var knot := Anim.hill(c, 2.15, 2.4, 3.2, 3.45)
		var pull := Anim.bump(c, 2.95, 3.3)
		p[J.CHEST] = Vector3(0.02, 0.07 * sin(w) * (1.0 - knot), 0)
		p[J.HEAD] = Vector3(0.1 + 0.04 * sin(w), -0.12 * sin(w) * (1.0 - knot) + 0.1 * knot, -0.08 * knot)
		# the right hand goes round with the loose end; behind the head the left one takes it and brings it to the front
		var a := w - PI * 0.35
		var orbit := Vector3(-sin(a) * 0.17, 0.452 + 0.02 * cos(a), cos(a) * 0.165)
		var rh := Vector3(minf(orbit.x, -0.03), orbit.y, maxf(orbit.z, -0.07))
		var lh := Vector3(maxf(orbit.x, 0.06) if orbit.x > 0.0 else 0.13, 0.452, maxf(orbit.z, -0.06) if orbit.x > 0.0 else 0.09)
		var at := Vector3(0.085, 0.47, 0.145)                  # the knot
		var tw := 0.014 * sin(t * 13.0) * (1.0 - pull)
		rh = rh.lerp(at + Vector3(-0.04 - 0.05 * pull, tw, 0.012), knot)
		lh = lh.lerp(at + Vector3(0.036 + 0.05 * pull, -tw, -0.012), knot)
		Anim.reach(p, R, rh.lerp(Vector3(-0.1, 0.5, 0.12), pat), up, HEAD, 0.7)
		Anim.reach(p, L, lh.lerp(Vector3(0.115, 0.485 + 0.012 * sin(t * 11.0) * pat, 0.11), pat), up, HEAD, 0.7)
		if c > 0.45 and c < 3.3:
			var hand := orbit if knot < 0.5 else at + Vector3(-0.05 - 0.08 * pull, -0.02, 0.02)
			var held := AnimsWork._at(p, r, hand * Vector3(1.1, 1.0, 1.1), HEAD)
			AnimsWork._line(p, J.PROP_P, AnimsWork._at(p, r, Vector3(0.09, 0.47, 0.14), HEAD), held)
			AnimsWork._line(p, J.PROP2_P, held, held + Vector3(0.012 * sin(t * 5.0), -0.15 + 0.03 * knot, 0.03))   # (and what is left of it hangs from the hand)
	elif how in ["knot", "bun", "braid"]:
		var twist := Anim.hill(c, 0.6, 0.9, 1.7, 2.0)
		var push := Anim.seg(c, 2.35, 2.85)
		var fetch := Anim.hill(c, 1.75, 2.05, 2.05, 2.4)
		p[J.CHEST] = Vector3(0.05, 0.08 * push * (1.0 - pat), 0)
		p[J.HEAD] = Vector3(0.12 - 0.08 * pat, 0.16 * (1.0 - pat), 0.1)
		AnimsFest._spin(p, 1.15 * Anim.hill(c, 0.1, 0.7, 3.2, 3.7))   # (half round, so that one sees the knot)
		var lh := Vector3(0.168, 0.45 + 0.02 * sin(t * 6.0) * twist, -0.05)   # (as far round as hands come past the hair)
		var rh := Vector3(-0.172, 0.45 - 0.02 * sin(t * 6.0) * twist, -0.05)
		rh = rh.lerp(Vector3(-0.09, 0.36, 0.16), fetch)       # the pin, from between the lips
		rh = rh.lerp(Vector3(-0.2, 0.49, -0.0), Anim.seg(c, 2.05, 2.4)).lerp(Vector3(-0.172, 0.475, -0.065), push)
		Anim.reach(p, R, rh.lerp(Vector3(-0.17, 0.46 + 0.012 * sin(t * 11.0) * pat, -0.02), pat), up, HEAD, 0.85)
		Anim.reach(p, L, lh.lerp(Vector3(0.168, 0.45, 0.0), pat), up, HEAD, 0.85)
		p[J.ITEM_R] = Vector3(0.5, 0, -1.35)
		r.show("r", "st_pin" if c > 1.95 and c < 2.85 else "")
	else:   # a cap, a topknot: lowered on with both hands and set straight
		var down := Anim.seg(c, 0.7, 1.6)
		var turn := Anim.hill(c, 1.7, 2.0, 3.1, 3.4)
		p[J.HEAD] = Vector3(0.12 - 0.1 * pat, 0.06 * sin(t * 4.0) * turn, 0)
		p[J.CHEST] = Vector3(0.02, 0, 0)
		var y := lerpf(0.6, 0.48, down)
		Anim.reach(p, R, Vector3(-0.135, y + 0.012 * sin(t * 4.0) * turn, 0.05), up, HEAD, 0.75)
		Anim.reach(p, L, Vector3(0.135, y - 0.012 * sin(t * 4.0) * turn, 0.05), up, HEAD, 0.75)
	p[J.FACE] = Vector3(0.15 * (1.0 - pat), 0.0, 0.3 + 0.5 * pat)

## SHOW: once round on small steps, the arms a little out; then a pat on the sleeve, and a smile for whoever is looking.
static func _show(p: PackedVector3Array, r: Anim.Rig, _t: float, k: float) -> void:
	var c := minf(r.ph, 0.9999) * LEN_SHOW
	var a := TAU * smoothstep(0.25, 3.4, c)
	var going := Anim.hill(c, 0.2, 0.6, 3.0, 3.5)
	var pat := Anim.hill(c, 3.5, 3.85, 4.75, 5.1)
	var tap := absf(sin((c - 3.8) * PI / 0.36)) if c > 3.8 and c < 4.7 else 0.0
	var st := c * 2.4 * PI
	p[J.FOOT_L] = Vector3(0.006, maxf(0.0, sin(st)) * 0.018 * going, 0)
	p[J.FOOT_R] = Vector3(-0.006, maxf(0.0, -sin(st)) * 0.018 * going, 0)
	p[J.HIPS] = Vector3(0, -0.003 + 0.004 * absf(cos(st)) * going, 0)
	p[J.CHEST] = Vector3(-0.02, 0.2 * pat, 0.03 * sin(st) * going)
	p[J.HEAD] = Vector3(0.02 + 0.2 * pat * (1.0 - Anim.seg(c, 4.4, 4.8)), -0.18 * going + 0.35 * pat * (1.0 - Anim.seg(c, 4.4, 4.8)), 0.05)
	Anim.arm(p, BOTH, 0.12, 0.2 + 0.32 * going, 0.0, 0.3)
	p[J.HND_L] = Vector3(0, 0, 0.4 * going)
	p[J.HND_R] = Vector3(0, 0, -0.4 * going)
	Anim.reach(p, L, Vector3(0.115, 0.2, 0.1), pat, CHEST, 0.5)
	Anim.reach(p, R, Vector3(0.088, 0.25 + 0.014 * tap, 0.115 + 0.008 * tap), pat, CHEST, 0.55)
	AnimsFest._spin(p, a)
	p[J.FACE] = Vector3(0.1, 0.0, 0.8)
	if pat > 0.5:
		Anim.talk(p, k, 0.4)
