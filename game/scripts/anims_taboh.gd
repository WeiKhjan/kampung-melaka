class_name AnimsTaboh
extends RefCounted
## The four players of the Iban taboh, the belikan, and those who dance to them one at a time (Taboh, GawaiDay).
##
## The players strike by the score in Taboh: cue.y is where in the piece the feast is, in half beats (0: nobody leads
## them, then they go by their own time). Each brings its instrument (ModelsTaboh), so hand and metal always meet.
##   taboh_row     the engkerumong: a stick in either hand over the eight small gongs, eyes on the row
##   taboh_great   the tawak: beside the great gong, one wide slow stroke, and the gong swings
##   taboh_middle  the bebendai: small even strokes, the beat of all the others; the head nods it
##   taboh_drum    the dumbak: the drum across the lap, a palm at either end
## The dancers are led by the story: cue.x seconds of the dance, cue.y the piece as above, cue.z 0..1 how far they are
## on their way round the tree (the steps) and not on the spot.
##   ngajat_ruai   a man, after the great argus: sweeps his floor clean, goes round with open arms, turns, one leap
##   ngajat_pua    a woman, with a cloth over her arms: small gliding steps, the arms rise and sink like a wing
##   ngajat_frog   a child, as a frog: down on its haunches, hop by hop

const J := Anim.J
const L := Anim.L
const R := Anim.R
const BOTH := Anim.BOTH
const CHEST := Anim.CHEST
const ROOT := Anim.ROOT
const STICK := 0.1            # from the hand to the end that strikes
const ROW_Z := 0.212          # the row before the knees
const HUNG_Z := 0.045         # the hung gongs beside the player
const DRUM_AT := Vector3(0.0, 0.118, 0.112)

# the man's dance, in seconds: he sweeps, goes round, turns, gathers himself, leaps
const SWEPT := 3.2
const ROUND := 19.2
const TURNED := 24.0
const LEAP := 25.6
const RUAI := 28.0
const HOP := 1.6               # two beats to a hop of the frog

static func install() -> void:
	for id: String in ["row", "great", "middle", "drum", "belikan"]:
		Anim.register_item("taboh_" + id, ModelsTaboh.mesh.bind(id), "prop")
	for id: String in ["great_frame", "middle_frame"]:
		Anim.register_item("taboh_" + id, ModelsTaboh.mesh.bind(id), "prop2")
	Anim.register_item("taboh_stick", ModelsTaboh.mesh.bind("stick"), "r")
	Anim.register_item("taboh_mallet", ModelsTaboh.mesh.bind("mallet"), "r")
	Anim.register_item("dance_pua", ModelsTaboh.mesh.bind("shawl"), "both")
	Anim.register_item("ranyai_parcel", ModelsTaboh.mesh.bind("parcel"), "both")
	Anim.register("taboh_row", {"fn": _row, "len": Taboh.LOOP, "seated": true, "items": {"r": "taboh_stick", "l": "taboh_stick", "prop": "taboh_row"}, "face": "focus"})
	Anim.register("taboh_great", {"fn": _great, "len": Taboh.LOOP, "seated": true, "items": {"r": "taboh_mallet", "prop": "taboh_great", "prop2": "taboh_great_frame"}, "face": "calm"})
	Anim.register("taboh_middle", {"fn": _middle, "len": Taboh.LOOP, "seated": true, "items": {"r": "taboh_mallet", "prop": "taboh_middle", "prop2": "taboh_middle_frame"}, "face": "calm"})
	Anim.register("taboh_drum", {"fn": _drum, "len": Taboh.LOOP, "seated": true, "items": {"prop": "taboh_drum"}, "face": "happy"})
	Anim.register("belikan", {"fn": _belikan, "len": 3.64, "seated": true, "items": {"prop": "taboh_belikan"}, "face": "calm"})
	Anim.register("ngajat_ruai", {"fn": _ruai, "len": RUAI, "face": "calm"})
	Anim.register("ngajat_pua", {"fn": _pua, "len": 25.6, "items": {"both": "dance_pua"}, "face": "calm"})
	Anim.register("ngajat_frog", {"fn": _frog, "len": HOP * 4.0, "face": "happy"})

# ---------- the players ----------

static func _moment(r: Anim.Rig, t: float) -> float:
	return r.cue.y if r.cue.y > 0.0 else fposmod(t / r.tempo, Taboh.LOOP) / Taboh.UNIT

## A stick or mallet in that hand whose end is at `tip`, the hand on the player's side of it, `back` from there.
static func _hold(p: PackedVector3Array, side: int, tip: Vector3, back: Vector3) -> void:
	var d := -back.normalized()
	Anim.hand(p, side, tip - d * STICK, ROOT, 0.35)
	p[J.ITEM_L + side] = Vector3(acos(clampf(d.y, -1.0, 1.0)), atan2(d.x, d.z), 0.0)

static func _row(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var u := _moment(r, t)
	AnimsFest._sit(p, r, Anim.CROSSED)
	AnimsFest._face_front(p)
	var a := Taboh.between(Taboh.ROW_L, u)
	var b := Taboh.between(Taboh.ROW_R, u)
	var ra := Taboh.idle(a)
	var rb := Taboh.idle(b)
	var xa := lerpf(ModelsTaboh.row_x(Taboh.over(Taboh.ROW_L, u, a)), 0.105, ra)
	var xb := lerpf(ModelsTaboh.row_x(Taboh.over(Taboh.ROW_R, u, b)), -0.105, rb)
	var la := Taboh.lift(a) * (1.0 - ra)
	var lb := Taboh.lift(b) * (1.0 - rb)
	var lean := (xa + xb) * 0.5
	p[J.PROP_P] = Vector3(0, 0, ROW_Z)
	# at rest both sticks lie on the near edge of the bed
	_hold(p, L, Vector3(xa, ModelsTaboh.BOSS + 0.006 + la * 0.046 - ra * 0.022, ROW_Z - 0.042 * ra), Vector3(-xa * 0.35 + 0.03, 0.026 + la * 0.006, -0.085))
	_hold(p, R, Vector3(xb, ModelsTaboh.BOSS + 0.006 + lb * 0.046 - rb * 0.022, ROW_Z - 0.042 * rb), Vector3(-xb * 0.35 - 0.03, 0.026 + lb * 0.006, -0.085))
	var beat := sin(u * PI * 0.5)
	p[J.CHEST] += Vector3(0.17 + 0.015 * beat, clampf(lean * 1.1, -0.2, 0.2), clampf(-lean * 0.7, -0.12, 0.12))
	p[J.HEAD] = Vector3(0.13 + 0.03 * beat, clampf(lean * 1.6, -0.3, 0.3), 0.03 * sin(u * PI * 0.125))
	p[J.EXPR].x = 1.0

## Beside a hung gong: x to the player's right, y the middle, out how far the boss stands out, wide how far the arm swings.
static func _hung(p: PackedVector3Array, r: Anim.Rig, u: float, hand: int, x: float, y: float, out: float, wide: float) -> void:
	AnimsFest._sit(p, r, Anim.CROSSED)
	AnimsFest._face_front(p)
	var a := Taboh.between(hand, u)
	var rest := Taboh.idle(a)
	var strong := 1.0 if Taboh.note(hand, roundi(u - a.x)) == 2 else 0.55
	var next := 1.0 if Taboh.note(hand, roundi(u + a.y)) == 2 else 0.6
	var lift := smoothstep(0.1, 1.1, a.x) * smoothstep(0.0, 0.5, a.y) * lerpf(strong, next, smoothstep(0.0, 2.0, a.x))
	# the gong swings away from the stroke and comes to rest
	var swing := strong * wide * 1.6 * exp(-a.x * 0.5) * sin(minf(a.x, 12.0) * 2.1)
	p[J.PROP_P] = Vector3(-x, ModelsTaboh.BEAM, HUNG_Z)
	p[J.PROP_R] = Vector3(swing, 0, 0)
	p[J.PROP2_P] = Vector3(-x, 0, HUNG_Z)
	var boss := Vector3(-x, y, HUNG_Z + out + 0.019)
	var tip := boss + Vector3(0.03, 0.012, 0.09) * lift * (wide / 0.1) + Vector3(0.012, -0.004, 0.03) * rest
	_hold(p, R, tip, Vector3(0.105, -0.012 - 0.03 * lift, 0.055 + 0.02 * lift))
	p[J.CHEST] += Vector3(0.06, -0.34 + 0.12 * wide * 10.0 * (1.0 - lift) - 0.06, 0.05)
	Anim.hand(p, L, Vector3(0.078, 0.115, 0.092), ROOT, 0.5)

static func _great(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var u := _moment(r, t)
	_hung(p, r, u, Taboh.GREAT, ModelsTaboh.GREAT_X, ModelsTaboh.GREAT_Y, 0.054, 0.1)
	var slow := sin(u * PI * 0.125)
	p[J.CHEST].z += 0.05 * slow
	p[J.HEAD] = Vector3(0.05, 0.12, 0.06 * slow)

static func _middle(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var u := _moment(r, t)
	_hung(p, r, u, Taboh.MIDDLE, ModelsTaboh.MIDDLE_X, ModelsTaboh.MIDDLE_Y, 0.044, 0.055)
	var nod := 0.5 + 0.5 * cos(u * PI)      # down with every stroke
	p[J.HEAD] = Vector3(0.02 + 0.07 * nod, 0.16, 0.05 * sin(u * PI * 0.25))
	p[J.HND_L] = Vector3(0.25 * nod, 0, 0)   # the free hand taps the knee with it
	p[J.TGT_L].y += 0.012 * (1.0 - nod)
	p[J.EXPR].x = 1.0

static func _drum(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var u := _moment(r, t)
	AnimsFest._sit(p, r, Anim.CROSSED)
	AnimsFest._face_front(p)
	p[J.PROP_P] = DRUM_AT
	var h := ModelsTaboh.DRUM_LONG * 0.5 + 0.014
	var ups := Vector2.ZERO
	for side in 2:
		var a := Taboh.between(Taboh.PALM_L + side, u)
		var rest := Taboh.idle(a)
		var lift := Taboh.lift(a) * (1.0 - rest) * (1.0 if side == R else 0.7)
		var s := 1.0 if side == L else -1.0
		if side == L:
			ups.x = lift
		else:
			ups.y = lift
		# struck from the side; at rest the hand lies on top of the barrel
		var at := Vector3(s * (h + 0.05 * lift), DRUM_AT.y + 0.006 + 0.042 * lift, DRUM_AT.z)
		Anim.hand(p, side, at.lerp(Vector3(s * 0.055, DRUM_AT.y + ModelsTaboh.DRUM_R + 0.014, DRUM_AT.z), rest), ROOT, 0.55)
		p[J.HND_L + side * 5] = Vector3(0.2, 0, 0.5 * (1.0 - rest))
	var sway := sin(u * PI * 0.25)
	p[J.CHEST] += Vector3(0.1 + 0.02 * cos(u * PI), 0.08 * (ups.y - ups.x) + 0.05 * sway, 0.05 * sway)
	p[J.HEAD] = Vector3(0.0 + 0.05 * cos(u * PI), 0.14 * sway, 0.07 * sway)
	p[J.EXPR].x = 5.0 if sway > 0.6 else 1.0

## The belikan: held higher and struck quicker than the sape, the thumb going down and up.
static func _belikan(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsFest._sit(p, r, Anim.CROSSED)
	AnimsFest._face_front(p)
	var c := fposmod(t / r.tempo, 3.64) / 3.64 * 8.0     # eight beats, a phrase of the sound
	var on := 1.0 - smoothstep(6.6, 7.2, c)
	var at := Vector3(0.012, 0.128, 0.118)
	var turn := Vector3(-0.3, 0.14, 0.42)
	var q := Quaternion.from_euler(turn)
	p[J.PROP_P] = at
	p[J.PROP_R] = turn
	var pick := sin(c * TAU) * on
	Anim.hand(p, R, at + q * Vector3(-0.085, 0.004 - pick * 0.013, 0.034), ROOT, 0.55)
	p[J.HND_R] = Vector3(0.45 + pick * 0.3, 0, 0)
	var g := 0.5 + 0.5 * sin(c * TAU / 4.0 + 0.6 * sin(c * TAU / 2.0))
	Anim.hand(p, L, at + q * Vector3(0.075 + g * 0.085, -0.004, 0.012), ROOT, 0.35)
	p[J.CHEST] += Vector3(0.1 + 0.02 * sin(c * PI), 0.05, 0.03 * sin(c * PI * 0.5))
	p[J.HEAD] = Vector3(0.1 + 0.05 * absf(sin(c * PI)) * on, 0.2 - g * 0.1, 0.05 * sin(c * PI * 0.5))
	p[J.EXPR].x = 1.0

# ---------- the dancers ----------

## Slow steps, one to a beat: go 0 on the spot .. 1 on the way (s: half the ground a foot covers).
static func _feet(p: PackedVector3Array, u: float, go: float, s: float, lift: float) -> void:
	var f := fposmod(u * 0.25, 1.0)
	AnimsCore._step(p, L, f, s * go, lift, 0.62, 0.012)
	AnimsCore._step(p, R, fposmod(f + 0.5, 1.0), s * go, lift, 0.62, 0.012)

static func _dance_time(r: Anim.Rig, t: float, ln: float) -> float:
	return r.cue.x if r.cue.y > 0.0 else fposmod(t / r.tempo, ln)

static func _ruai(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := _dance_time(r, t, RUAI)
	var u := _moment(r, t)
	var s := sin(u * PI * 0.5)                  # over one foot, over the other: two beats each way
	var w := sin(u * PI * 0.25 - 0.6)           # the arms take twice as long
	var sweep := Anim.hill(c, 0.2, 0.8, SWEPT - 0.5, SWEPT)
	var way := smoothstep(SWEPT, SWEPT + 0.8, c) * (1.0 - smoothstep(ROUND - 0.6, ROUND, c))
	var turn := smoothstep(ROUND, TURNED, c)
	var fan := Anim.hill(c, ROUND - 0.4, ROUND + 0.8, TURNED - 0.4, TURNED + 0.5)
	var coil := Anim.hill(c, TURNED, LEAP - 0.35, LEAP - 0.1, LEAP + 0.1)
	var leap := Anim.bump(c, LEAP, LEAP + 0.65)
	var glad := Anim.hill(c, LEAP, LEAP + 0.2, LEAP + 1.1, LEAP + 1.9)
	_feet(p, u, way, 0.066, 0.04)
	p[J.HIPS] = Vector3(s * 0.016, -0.028 - 0.03 * coil - 0.006 * fan + leap * 0.1, 0)
	p[J.HIPR] = Vector3(0.06, s * 0.16 * (1.0 - fan), s * 0.03)
	p[J.CHEST] = Vector3(0.1 + 0.24 * coil - 0.2 * glad, -s * 0.08, -s * 0.1 + 0.06 * w * way)
	p[J.HEAD] = Vector3(-0.04 + 0.2 * sweep - 0.1 * glad, -s * 0.18 * (1.0 - fan) + 0.12 * w * fan, s * 0.06)
	if sweep > 0.0:   # one foot brushes the mat clean, to the side and back, twice
		var q := sin((c - 0.5) * TAU / 1.3)
		p[J.FOOT_R] = p[J.FOOT_R].lerp(Vector3(-0.03 - 0.045 * q, 0.004, 0.07 + 0.02 * cos((c - 0.5) * TAU / 1.3)), sweep)
		p[J.HIPS].x = lerpf(p[J.HIPS].x, 0.022, sweep)
	p[J.FOOT_L].y += leap * 0.09
	p[J.FOOT_R].y += leap * 0.09
	p[J.LEG_L] = Vector3(p[J.LEG_L].x + leap * 0.6, 0.4, 0.4)
	p[J.LEG_R] = Vector3(p[J.LEG_R].x + leap * 0.6, 0.4, 0.4)
	# the arms: wings that rise by turns on the way, both wide in the turn, drawn in before the leap and thrown up
	var hl := Vector3(0.18, 0.29 + 0.075 * w, 0.075 - 0.03 * w)
	var hr := Vector3(-0.18, 0.29 - 0.075 * w, 0.075 + 0.03 * w)
	var flutter := 0.012 * sin(u * PI)
	hl = hl.lerp(Vector3(0.225, 0.335 + flutter, 0.01), fan).lerp(Vector3(0.05, 0.2, 0.125), coil).lerp(Vector3(0.15, 0.46, 0.05), glad)
	hr = hr.lerp(Vector3(-0.225, 0.335 - flutter, 0.01), fan).lerp(Vector3(-0.05, 0.2, 0.125), coil).lerp(Vector3(-0.15, 0.46, 0.05), glad)
	var on := smoothstep(0.0, 0.9, c) * (1.0 - smoothstep(LEAP + 1.4, RUAI, c))
	Anim.hand(p, L, Vector3(0.105, 0.17, 0.045).lerp(hl, on), CHEST, 0.3)
	Anim.hand(p, R, Vector3(-0.105, 0.17, 0.045).lerp(hr, on), CHEST, 0.3)
	var wr := sin(u * PI * 0.25 - 1.5)          # the wrists turn over at the end of each arc
	p[J.HND_L] = Vector3(wr * 0.6, 0, 0.3 + 0.3 * wr) * on
	p[J.HND_R] = Vector3(-wr * 0.6, 0, 0.3 - 0.3 * wr) * on
	p[J.FACE] = Vector3(0.12, glad * 0.8, 0.1 + 0.6 * glad)
	p[J.EXPR] = Vector3(5 if glad > 0.3 else 1, 0, 0)
	AnimsFest._spin(p, -turn * TAU)

static func _pua(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var u := _moment(r, t)
	var go := r.cue.z if r.cue.y > 0.0 else 0.0
	var s := sin(u * PI)                        # a small step to every half beat
	var x := sin(u * PI * 0.125)                # the long sway
	var f := fposmod(u * 0.5, 1.0)
	AnimsCore._step(p, L, f, 0.03 * go, 0.014, 0.6)
	AnimsCore._step(p, R, fposmod(f + 0.5, 1.0), 0.03 * go, 0.014, 0.6)
	p[J.HIPS] = Vector3(s * 0.005 + x * 0.01, -0.012, 0)
	p[J.HIPR] = Vector3(0, x * 0.1, x * 0.04 + s * 0.015)
	p[J.CHEST] = Vector3(-0.02, -x * 0.05, -x * 0.12)
	p[J.HEAD] = Vector3(0.07, -x * 0.18, x * 0.1)
	# both arms out under the cloth, one a little higher than the other, changing
	Anim.hand(p, L, Vector3(0.152, 0.255 + 0.03 * x, 0.1), CHEST, 0.3)
	Anim.hand(p, R, Vector3(-0.152, 0.255 - 0.03 * x, 0.1), CHEST, 0.3)
	p[J.HND_L] = Vector3(0.3 * sin(u * PI * 0.25), 0, 0.9)
	p[J.HND_R] = Vector3(-0.3 * sin(u * PI * 0.25), 0, 0.9)
	p[J.LOAD_P] = Vector3(0, 0.004, 0.002)
	p[J.LOAD_R] = Vector3(0, 0, 0.19 * x)
	p[J.FACE].x = 0.25
	p[J.EXPR].x = 1.0

## How far through a hop the frog is: 0 on the ground .. 1 landed; the story moves it along by the same number.
static func hop(c: float) -> float:
	return clampf((fposmod(c, HOP) - 0.75) / 0.5, 0.0, 1.0)

static func _frog(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := _dance_time(r, t, HOP * 4.0)
	var q := fposmod(c, HOP)
	var h := hop(c)
	var air := sin(PI * h)
	var gather := Anim.hill(q, 0.35, 0.7, 0.75, 0.9)
	var look := sin(floorf(c / HOP) * 2.4)      # between two hops it looks about, now here, now there
	Anim.seat(p, Anim.SQUAT)
	p[J.HIPS] += Vector3(0, 0.012 - 0.014 * gather + 0.105 * air, 0.012)
	p[J.HIPR] = Vector3(0.3 - 0.2 * air, 0, 0)
	p[J.CHEST] = Vector3(0.34 - 0.3 * air, 0.0, 0.0)
	p[J.HEAD] = Vector3(-0.42 + 0.1 * gather, look * 0.45 * (1.0 - gather) * float(h < 0.02 or h > 0.98), 0.0)
	Anim.foot(p, BOTH, Vector3(0.026, 0.085 * air, 0.0 - 0.06 * air), 0.9 * air, 0.55, 0.75)
	# the hands down between the knees; in the air they reach ahead
	var low := Vector3(0.045, 0.035, 0.125)
	Anim.hand(p, L, low.lerp(Vector3(0.075, 0.22, 0.15), air), ROOT, 0.5)
	Anim.hand(p, R, Vector3(-low.x, low.y, low.z).lerp(Vector3(-0.075, 0.22, 0.15), air), ROOT, 0.5)
	p[J.HND_L] = Vector3(0.7 * (1.0 - air), 0, 0.3)
	p[J.HND_R] = Vector3(0.7 * (1.0 - air), 0, 0.3)
	var puff := 0.5 + 0.5 * sin(c * TAU / 0.8)   # puffed cheeks and a round mouth: it croaks
	p[J.FACE] = Vector3(0, 0.5 * puff * (1.0 - air), 0.6)
	p[J.EXPR].x = 5.0 if air > 0.1 else 3.0
