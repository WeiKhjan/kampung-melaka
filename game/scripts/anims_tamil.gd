class_name AnimsTamil
extends RefCounted
## The movements of the Tamil mornings (tamil_mornings.gd): round the pot of Ponggal, at the Bhogi fire, at the head of
## a buffalo, over a kolam, with the oil bowl and the lamps of Deepavali. All are led by a story (Staged.Tale): cue.x is
## the seconds since this beat began, cue2 the point the hands go to and (cue.y, cue.z) a second one on the ground, all
## in the figure's own space. See anim.gd for how these are written.

const J := Anim.J
const L := Anim.L
const R := Anim.R
const BOTH := Anim.BOTH
const CHEST := Anim.CHEST
const ROOT := Anim.ROOT
const HEAD := Anim.HEAD
const TINY := 0.0001

const OIL := 8.4         # seconds of the oil for one head
const EMPTIED := 1.25     # a full ladle has been tipped out over the leaf
const HANDFUL := 2.6     # a handful of rice, and when it is let go
const LET := 0.62
const LAY := 1.35        # something is laid down: the hands open
const DRUM := 1.76

static func install() -> void:
	for id: String in ["brass", "ladle", "ladle_full", "rice_bowl", "powder_bowl", "conch", "mat_roll", "old_broom", "split_basket", "torch",
		"hand_drum", "thin_stick", "stick", "wisp", "brush", "paint_bowl", "lamp_hand", "lamp_cold", "oil_bowl", "sweet", "neem", "grass_bundle",
		"stream", "grains", "turmeric_ring", "leaf_plate", "bird_leaf"]:
		Anim.register_item("tm_" + id, ModelsTamil.mesh.bind(id), {"brass": "both", "mat_roll": "both", "old_broom": "both", "split_basket": "both", "neem": "both",
			"turmeric_ring": "both", "leaf_plate": "both", "bird_leaf": "both", "rice_bowl": "l", "powder_bowl": "l", "hand_drum": "l", "paint_bowl": "l", "oil_bowl": "l", "stream": "prop2", "grains": "prop2"}.get(id, "r"))
	Anim.register_item("tm_leaf_food", _leaf_food, "both")
	Anim.register_item("tm_milk_pot", ModelsFest.mesh.bind("milk_pot"), "both")
	Anim.register("tm_feed", {"fn": _feed, "len": 7.5, "face": "focus"})
	Anim.register("tm_pour", {"fn": _pour, "len": 9.0, "items": {"both": "tm_brass", "prop2": "tm_stream"}, "face": "focus"})
	Anim.register("tm_wait", {"fn": _wait, "len": 4.0, "face": "happy"})
	Anim.register("tm_call", {"fn": _call, "len": 4.0, "face": "cheer", "blend": 0.12})
	Anim.register("tm_conch", {"fn": _conch, "len": 7.0, "items": {"r": "tm_conch"}, "face": "calm"})
	Anim.register("tm_rice", {"fn": _rice, "len": HANDFUL, "items": {"l": "tm_rice_bowl", "prop2": "tm_grains"}, "face": "calm"})
	Anim.register("tm_stir", {"fn": _stir, "len": 3.0, "items": {"r": "tm_ladle"}, "face": "calm"})
	Anim.register("tm_ladle", {"fn": _ladle, "len": 3.0, "items": {"r": "tm_ladle"}, "face": "happy"})
	Anim.register("tm_palms", {"fn": _palms_up, "len": 5.0, "face": "calm"})
	Anim.register("tm_tie", {"fn": _tie, "len": 3.0, "face": "focus"})
	Anim.register("tm_up", {"fn": _up, "len": 3.0, "face": "focus"})
	Anim.register("tm_lay", {"fn": _lay, "len": 3.0, "face": "calm"})
	Anim.register("tm_torch", {"fn": _torch, "len": 3.0, "items": {"r": "tm_torch"}, "face": "focus"})
	Anim.register("tm_warm", {"fn": _warm, "len": 8.0, "face": "happy"})
	Anim.register("tm_drum", {"fn": _drum, "len": DRUM, "items": {"l": "tm_hand_drum", "r": "tm_thin_stick"}, "face": "cheer"})
	Anim.register("tm_scrub", {"fn": _scrub, "len": 1.1, "items": {"r": "tm_wisp"}, "face": "focus"})
	Anim.register("tm_paint", {"fn": _paint, "len": 1.6, "items": {"r": "tm_brush", "l": "tm_paint_bowl"}, "face": "focus"})
	Anim.register("tm_dab", {"fn": _dab, "len": 2.2, "face": "calm"})
	Anim.register("tm_offer", {"fn": _offer, "len": 4.0, "face": "happy"})
	Anim.register("tm_give", {"fn": _give, "len": 4.0, "items": {"r": "tm_grass_bundle"}, "face": "happy"})
	Anim.register("tm_pinch", {"fn": _pinch, "len": 2.4, "items": {"l": "tm_rice_bowl"}, "face": "focus"})
	Anim.register("tm_kolam", {"fn": _kolam, "len": 3.0, "items": {"l": "tm_powder_bowl", "prop2": "tm_stream"}, "face": "focus"})
	Anim.register("tm_proud", {"fn": _proud, "len": 6.0, "face": "happy"})
	Anim.register("tm_oil", {"fn": _oil, "len": OIL, "seated": true, "items": {"l": "tm_oil_bowl"}, "face": "happy"})
	Anim.register("tm_oiled", {"fn": _oiled, "len": OIL, "seated": true, "face": "calm"})
	Anim.register("tm_light", {"fn": _light, "len": 2.0, "items": {"r": "tm_lamp_hand"}, "face": "calm"})
	Anim.register("tm_flame", {"fn": _flame, "len": 4.0, "items": {"r": "tm_lamp_hand"}, "face": "calm"})
	Anim.register("tm_eat", {"fn": _eat, "len": 6.0, "seated": true, "face": "happy"})
	Anim.register("tm_dish_out", {"fn": _dish_out, "len": 3.2, "items": {"l": "tm_rice_bowl", "r": "tm_ladle"}, "face": "happy"})
	Anim.register("tm_pot", {"fn": _pot, "len": 5.0, "face": "calm"})
	Anim.register("tm_give_pot", {"fn": _give_pot, "len": 5.4, "face": "calm"})
	Anim.register("tm_take_pot", {"fn": _take_pot, "len": 5.0, "face": "calm"})
	Anim.register("tm_bite", {"fn": _bite, "len": 5.0, "items": {"r": "tm_sweet"}, "face": "happy"})
	Anim.register("tm_hands", {"fn": _hands, "len": 4.0, "face": "happy"})

static func _leaf_food() -> ArrayMesh:
	var b := MB.new()
	ModelsTamil.leaf_plate(b)
	ModelsTamil.ponggal_food(b)
	return b.build()

# ---------- helpers ----------

## How far the body must bend for a hand to reach q; sets hips and chest for it. `down` = how low the hips are.
static func _reach_for(p: PackedVector3Array, q: Vector3, side: float, down := 0.0, most := 1.0) -> float:
	var a := AnimsCustoms._lean_for(q + Vector3(0, down, 0), side, most)
	p[J.HIPS].z -= sin(a) * 0.034
	p[J.HIPR].x += a * 0.42
	p[J.CHEST].x += a * 0.58
	p[J.HEAD].x -= a * 0.3
	return a

static func _haunch(p: PackedVector3Array, r: Anim.Rig, w := 1.0) -> void:   # down on the heels (w: how far)
	var out := 0.012 if r.skirt and r.female else 0.03
	p[J.HIPS] += Vector3(0, -0.068 * w, -0.028 * w)
	Anim.foot(p, BOTH, Vector3(out * 0.5, 0, 0.012) * w, 0.0, 0.3 * w, (0.3 if r.skirt and r.female else 0.6) * w)

static func _breathe(p: PackedVector3Array, t: float) -> void:
	var s := sin(t * 1.7)
	p[J.CHEST].x += s * 0.012
	p[J.HIPS].x += sin(t * 0.7) * 0.005

# ---------- round the pot ----------

## The father at the fire: a stick from the heap beside him goes under the pot, then he bends and blows, waves the smoke away.
static func _feed(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := fposmod(r.cue.x, 7.5)
	_haunch(p, r)
	var q := r.cue2
	var heap := Vector3(r.cue.y, 0.05, r.cue.z) if r.cue.z != 0.0 else Vector3(-0.17, 0.05, 0.08)
	var take := Anim.hill(c, 0.0, 0.6, 0.8, 1.3)
	var push := Anim.hill(c, 1.1, 1.8, 2.3, 2.9)
	var blow := Anim.hill(c, 3.3, 3.8, 4.9, 5.3)
	var smoke := Anim.hill(c, 5.2, 5.5, 6.5, 6.9)
	var near := q + Vector3(-0.02, 0.045, -0.13)
	var h := Vector3(-0.08, 0.16, 0.13).lerp(heap, take).lerp(near, push)
	p[J.HIPR].x += 0.1
	p[J.CHEST] = Vector3(0.22 + 0.16 * take + 0.22 * push + 0.34 * blow - 0.16 * smoke, -0.35 * take, 0)
	p[J.HEAD] = Vector3(-0.2 - 0.1 * blow, -0.3 * take + 0.3 * smoke, 0)
	Anim.hand(p, R, h, ROOT, 0.35)
	r.show("r", "tm_stick" if c > 0.7 and c < 2.2 else "")
	p[J.ITEM_R] = Vector3(1.4, 0, 0)
	Anim.hand(p, L, Vector3(0.085, 0.14, 0.12).lerp(Vector3(0.06 + sin(t * 12.0) * 0.045, 0.33, 0.19), smoke), ROOT, 0.45)
	p[J.FACE] = Vector3(0.1 + 0.8 * smoke, 0.1, -0.2)
	p[J.EXPR].x = 3.0 if blow > 0.4 else (4.0 if smoke > 0.5 else 0.0)

## Milk from the brass pot in a thin white stream: lifted, tipped slowly, held, set upright again.
static func _pour(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.cue.x
	AnimsCore._stand(p, t)
	var q := r.cue2
	var up := Anim.hill(c, 0.3, 1.4, 7.4, 8.4)
	var tip := Anim.hill(c, 1.5, 2.8, 6.4, 7.2)
	var h := Vector3(0, 0.22, 0.14).lerp(Vector3(q.x, maxf(q.y + 0.16, 0.36), q.z - 0.075), up)
	_reach_for(p, h, 0.0)
	Anim.hand(p, R, h + Vector3(-0.066, -0.005, -0.01), ROOT, 0.45)
	Anim.hand(p, L, h + Vector3(0.066, -0.005, -0.01), ROOT, 0.45)
	p[J.LOAD_R] = Vector3(tip * 1.32 - p[J.CHEST].x - p[J.HIPR].x, 0, 0)
	p[J.HEAD].x += 0.16 * up
	var flow := Anim.hill(c, 2.3, 2.7, 6.3, 6.6)
	var lip := h + Vector3(0, 0.032, 0.062)
	p[J.PROP2_P] = Vector3(q.x, lip.y, q.z)
	p[J.PROP2_S] = Vector3(0.7 + 0.5 * flow, maxf(lip.y - q.y + 0.03, 0.01), 0.7 + 0.5 * flow) if flow > 0.02 else Vector3.ONE * TINY
	p[J.EXPR].x = 1.0 if c > 7.0 else 0.0

## Waiting for the milk: the nearer it is to the edge (cue.y 0..1) the further they lean in and the stiller they get.
static func _wait(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var near := r.cue.y
	var kid := r.age == 0
	var w := 0.35 + 0.65 * near
	var fid := 1.0 - near
	match r.seed % 4:
		0:   # hands on the knees
			p[J.HIPS] += Vector3(0, -0.014 * w, -0.02 * w)
			p[J.CHEST].x += 0.3 * w
			p[J.HEAD].x -= 0.24 * w
			Anim.hand(p, R, Vector3(-0.055, 0.17, 0.09), ROOT, 0.5)
			Anim.hand(p, L, Vector3(0.055, 0.17, 0.09), ROOT, 0.5)
		1:   # hands together under the chin
			p[J.CHEST].x += 0.14 * w
			var y := 0.27 + 0.055 * near
			Anim.hand(p, R, Vector3(-0.012, y, 0.125), CHEST, 0.6)
			Anim.hand(p, L, Vector3(0.014, y - 0.008, 0.128), CHEST, 0.6)
			p[J.HEAD].x -= 0.08 * w
		2:   # one arm folded, a finger at the cheek, now and then pointing
			var pt := Anim.bump(fposmod(t + r.rnd(4) * 5.0, 6.0), 0.4, 2.4) * fid
			p[J.CHEST].x += 0.12 * w
			Anim.hand(p, L, Vector3(-0.03, 0.225, 0.115), CHEST, 0.4)
			Anim.hand(p, R, Vector3(-0.045, 0.335, 0.14).lerp(Vector3(-0.09, 0.265, 0.21), pt), CHEST, 0.5)
		_:   # arms a little away from the body, ready to fly up
			p[J.CHEST].x += 0.2 * w
			p[J.HEAD].x -= 0.14 * w
			Anim.hand(p, R, Vector3(-0.125, 0.2 + 0.03 * near, 0.1), CHEST, 0.35)
			Anim.hand(p, L, Vector3(0.125, 0.2 + 0.03 * near, 0.1), CHEST, 0.35)
	if kid:   # on tiptoe, and a hop from one foot to the other while nothing happens yet
		var hop := absf(sin(t * 4.0 + r.rnd(1) * 3.0)) * fid
		p[J.HIPS].y += 0.012 * near + 0.004 * hop
		p[J.LEG_L].x = 0.55 * near + 0.3 * hop
		p[J.LEG_R].x = 0.55 * near + 0.3 * (1.0 - hop) * fid
	p[J.FACE] = Vector3(0, 0.25 * near, 0.4 + 0.6 * near)
	p[J.EXPR].x = 3.0 if near > 0.75 else 1.0

## It has boiled over! Each a blink after the other: the arms fly up, a hop, the call; then clapping over the head.
static func _call(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var c := r.cue.x - 0.42 * r.rnd(3)
	var up := Anim.hill(c, 0.0, 0.28, 5.8, 6.6)
	var clap := smoothstep(2.6, 3.0, c)
	var beat := absf(sin(t * 5.2 + r.rnd(2)))
	var hop := maxf(0.0, sin(c * 7.0 + 0.4)) * (1.0 - smoothstep(1.6, 2.4, c)) * (1.0 if c > 0.0 else 0.0)
	p[J.HIPS].y += 0.03 * hop - 0.006
	p[J.FOOT_L].y = 0.028 * hop
	p[J.FOOT_R].y = 0.028 * hop
	p[J.LEG_L].x = 0.6 * hop
	p[J.LEG_R].x = 0.6 * hop
	var open := lerpf(0.13, 0.02 + 0.055 * beat, clap)
	var high := lerpf(0.5, 0.455, clap) + 0.012 * sin(c * 9.0) * (1.0 - clap)
	Anim.hand(p, R, Vector3(-0.1, 0.22, 0.11).lerp(Vector3(-open, high, 0.09 + 0.05 * clap), up), CHEST, 0.6)
	Anim.hand(p, L, Vector3(0.1, 0.22, 0.11).lerp(Vector3(open, high, 0.09 + 0.05 * clap), up), CHEST, 0.6)
	p[J.CHEST].x -= 0.12 * up
	p[J.HEAD].x -= 0.1 * up
	var call := Anim.hill(c, 0.05, 0.2, 2.2, 2.7)
	p[J.FACE] = Vector3(0, 0.25 + 0.75 * call, 0.7)
	p[J.EXPR] = Vector3(5.0, 1.0 if c > 2.6 else 0.0, 0)

## The conch: lifted with both hands, a deep breath, one long call upward, and let down with a smile.
static func _conch(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var c := r.cue.x
	var up := Anim.hill(c, 0.1, 0.8, 5.6, 6.4)
	var blow := Anim.hill(c, 1.0, 1.25, 5.0, 5.4)
	var at := Vector3(-0.03, 0.235, 0.12).lerp(Vector3(-0.004, 0.375, 0.215), up)
	Anim.hand(p, R, at, HEAD if up > 0.5 else CHEST, 0.6)
	Anim.hand(p, L, at + Vector3(0.028, -0.004, 0.012), HEAD if up > 0.5 else CHEST, 0.6)
	p[J.ITEM_R] = Vector3(-0.5 * up, 0, 0)
	p[J.CHEST].x = -0.13 * up - 0.05 * Anim.bump(c, 0.5, 1.1) + 0.02 * blow
	p[J.HEAD].x = -0.2 * up
	p[J.FACE] = Vector3(0.55 * blow, 0.0, 0.2)
	p[J.EXPR].x = 3.0 if blow > 0.3 else 1.0

## New rice from the bowl in the left hand: a handful is carried over the pot, the fingers open, it falls in.
static func _rice(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var n := floorf(r.cue.x / HANDFUL)
	var on := 1.0 if n < 3.0 else 0.0
	var c := (r.cue.x - n * HANDFUL) / HANDFUL
	var bowl := Vector3(0.055, 0.235, 0.12)
	var q := r.cue2 + Vector3(0, 0.1, 0)
	var over := Anim.hill(c, 0.25, 0.5, 0.74, 0.95) * on
	_reach_for(p, bowl.lerp(q, maxf(over, 0.5 * on)), -1.0)
	Anim.hand(p, L, bowl, CHEST, 0.45)
	var h := (bowl + Vector3(-0.01, 0.045, 0.02)).lerp(q, over)
	Anim.hand(p, R, h, ROOT if over > 0.02 else CHEST, 0.45)
	p[J.HND_R] = Vector3(0.9 * over, 0, 0)
	var fall := clampf((c - LET) / 0.12, 0.0, 1.0)
	p[J.PROP2_P] = q + Vector3(0, -0.03 - 0.1 * fall, 0.01)
	p[J.PROP2_S] = Vector3.ONE * (1.0 if on > 0.0 and fall > 0.0 and fall < 1.0 else TINY)
	p[J.HEAD].x += 0.12
	p[J.EXPR].x = 1.0

## Slow rounds with the long ladle, both hands on it now and then.
static func _stir(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var a := t * 2.1
	var q := r.cue2 + Vector3(cos(a) * 0.026, 0.165, sin(a) * 0.026)
	_reach_for(p, q, -1.0)
	Anim.hand(p, R, q, ROOT, 0.5)
	p[J.ITEM_R] = Vector3(sin(a) * 0.12 - p[J.CHEST].x - p[J.HIPR].x, 0, -cos(a) * 0.12)
	Anim.hand(p, L, Vector3(0.1, 0.18, 0.06), CHEST, 0.45)
	p[J.CHEST].y += sin(a) * 0.05
	p[J.HEAD].x += 0.1
	p[J.EXPR].x = 1.0

## A full ladle, brought from the pot, is let down over a leaf on the ground (cue.y, cue.z) and tipped out.
static func _ladle(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var c := r.cue.x
	var down := Anim.hill(c, 0.1, 0.8, 1.7, 2.6)
	var q := Vector3(-0.07, 0.36, 0.17).lerp(Vector3(r.cue.y, 0.235, r.cue.z), down)
	p[J.HIPS].y -= 0.05 * down
	_reach_for(p, q, -1.0, 0.05 * down)
	Anim.hand(p, R, q, ROOT, 0.5)
	p[J.ITEM_R] = Vector3(-(p[J.CHEST].x + p[J.HIPR].x), 0, 0.85 * Anim.hill(c, 0.9, EMPTIED, 1.7, 2.1))
	Anim.hand(p, L, Vector3(0.09, 0.19, 0.08), CHEST, 0.45)
	p[J.HEAD].x += 0.1
	p[J.EXPR].x = 1.0

## Palms together, raised to the brow toward the sun, held, let down with a small bow.
static func _palms_up(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var c := r.cue.x - 0.5 * r.rnd(6)
	var on := smoothstep(0.0, 0.8, c)
	var up := Anim.hill(c, 0.9, 1.7, 4.6, 5.5)
	var bow := Anim.hill(c, 4.4, 5.2, 5.8, 6.6)
	var at := Vector3(0.0165, 0.275, 0.13).lerp(Vector3(0.0165, 0.45, 0.165), up)
	Anim.reach(p, BOTH, at, on, HEAD if up > 0.5 else CHEST, 0.9)
	Anim.palm(p, BOTH, Vector3(-0.5, 0, 0) * on)
	p[J.CHEST].x += 0.05 + 0.2 * bow
	p[J.HEAD].x += 0.05 + 0.12 * bow
	p[J.FACE].x = 0.85 * maxf(up, bow)
	p[J.EXPR].x = 1.0

# ---------- hands at a thing ----------

## Both hands at a thing, tying: crossing, drawing tight, crossing again. On the heels where it is low.
static func _tie(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var q := r.cue2
	if q.y < 0.3:
		_haunch(p, r)
	else:
		AnimsCore._stand(p, t)
	var w := smoothstep(0.0, 0.7, r.cue.x)
	_reach_for(p, q + Vector3(0, 0, -0.05), 0.0, 0.068 if q.y < 0.3 else 0.0)
	var a := t * 3.2
	var pull := maxf(0.0, sin(a * 0.5)) 
	Anim.reach(p, R, q + Vector3(-0.055 - 0.03 * pull, 0.012 * sin(a), -0.05 + 0.02 * cos(a)), w, ROOT, 0.5)
	Anim.reach(p, L, q + Vector3(0.055 + 0.03 * pull, -0.012 * sin(a), -0.05 - 0.02 * cos(a)), w, ROOT, 0.5)
	p[J.HEAD].x += 0.12
	p[J.EXPR].x = 1.0

## Tying something overhead, on the toes.
static func _up(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var w := smoothstep(0.0, 0.8, r.cue.x)
	var a := t * 3.0
	p[J.HIPS].y += 0.01 * w
	p[J.LEG_L].x = 0.5 * w
	p[J.LEG_R].x = 0.5 * w
	p[J.CHEST].x -= 0.1 * w
	p[J.HEAD].x -= 0.35 * w
	var q := r.cue2
	Anim.reach(p, R, q + Vector3(-0.035 - 0.014 * sin(a), -0.02, -0.02), w, ROOT, 0.5)
	Anim.reach(p, L, q + Vector3(0.035 + 0.014 * sin(a), -0.02 + 0.01 * cos(a), -0.02), w, ROOT, 0.5)

## Something in both hands is laid down at a place; after LAY seconds the hands are empty (the story takes it over).
static func _lay(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var c := r.cue.x
	var low := clampf((0.3 - r.cue2.y) / 0.2, 0.0, 1.0)
	var down := Anim.hill(c, 0.1, LAY - 0.15, LAY + 0.2, LAY + 1.2)
	_haunch(p, r, down * low)
	var h := Vector3(0, 0.215, 0.13).lerp(r.cue2 + Vector3(0, 0.02, 0), down)
	_reach_for(p, h, 0.0, 0.068 * down * low)
	var held := 1.0 if c < LAY else 0.0
	Anim.hand(p, R, h + Vector3(-0.075, 0, 0), ROOT, 0.45)
	Anim.hand(p, L, h + Vector3(0.075, 0, 0), ROOT, 0.45)
	p[J.LOAD_P] = Vector3.ZERO
	p[J.LOAD_R] = Vector3(-(p[J.CHEST].x + p[J.HIPR].x) * held, 0, 0)
	p[J.HEAD].x += 0.14 * down

## A torch held to the foot of a heap, the other arm before the face.
static func _torch(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var c := r.cue.x
	var on := Anim.hill(c, 0.4, 1.4, 4.2, 5.2)
	var q := r.cue2 + Vector3(0, 0.05, -0.13)
	var h := Vector3(-0.1, 0.27, 0.13).lerp(q, on)
	p[J.HIPS].y -= 0.03 * on
	_reach_for(p, h, -1.0, 0.03 * on)
	Anim.hand(p, R, h, ROOT, 0.35)
	p[J.ITEM_R] = Vector3(0.15 + 1.75 * on - (p[J.CHEST].x + p[J.HIPR].x) * 0.8, 0, 0.1 * sin(t * 2.0))
	Anim.hand(p, L, Vector3(0.09, 0.19, 0.08).lerp(Vector3(0.05, 0.36, 0.17), on * smoothstep(1.4, 2.4, c)), CHEST, 0.5)
	p[J.HEAD].x += 0.1 * on

## At a fire: palms toward it, then rubbed together, a word to the neighbour.
static func _warm(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var c := fposmod(t + r.rnd(7) * 8.0, 8.0)
	var rub := Anim.hill(c, 4.0, 4.5, 6.0, 6.5)
	var a := sin(t * 11.0) * 0.012 * rub
	var y := 0.225 + 0.012 * sin(t * 1.3 + r.rnd(2) * 6.0)
	Anim.hand(p, R, Vector3(-0.07, y, 0.17).lerp(Vector3(-0.012, 0.245 + a, 0.12), rub), CHEST, 0.45)
	Anim.hand(p, L, Vector3(0.07, y + 0.008, 0.168).lerp(Vector3(0.012, 0.245 - a, 0.12), rub), CHEST, 0.45)
	Anim.palm(p, BOTH, Vector3(-1.0 * (1.0 - rub), 0, 0))
	p[J.CHEST].x += 0.07
	var turn := Anim.hill(c, 6.6, 7.0, 7.7, 8.0) * (1.0 if r.seed % 2 == 0 else -1.0)
	p[J.HEAD] = Vector3(0.08, 0.6 * turn, 0)
	if absf(turn) > 0.6:
		Anim.talk(p, t)
	p[J.EXPR].x = maxf(p[J.EXPR].x, 1.0)

## The flat drum of the children: ta - ta - ta-ta-ta, the knees going with it.
static func _drum(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := fposmod(t + r.rnd(5) * 0.5, DRUM)
	var hit := 0.0
	for at: float in [0.0, 0.44, 0.88, 1.1, 1.32]:
		hit = maxf(hit, 1.0 - clampf(absf(c - at - 0.05) / 0.09, 0.0, 1.0))
	var sway := sin(t * TAU / DRUM * 2.0)
	p[J.HIPS] = Vector3(sway * 0.014, -0.006 - 0.012 * hit, 0)
	p[J.HIPR] = Vector3(0, 0, sway * 0.05)
	p[J.CHEST] = Vector3(0.05, 0.12, -sway * 0.07)
	p[J.FOOT_L] = Vector3(0, maxf(0.0, sway) * 0.02, 0)
	p[J.FOOT_R] = Vector3(0, maxf(0.0, -sway) * 0.02, 0)
	Anim.hand(p, L, Vector3(0.075, 0.245, 0.15), CHEST, 0.5)
	p[J.ITEM_L] = Vector3(-0.35, -1.05, 0.0)
	Anim.hand(p, R, Vector3(-0.075, 0.275, 0.135).lerp(Vector3(-0.04, 0.262, 0.15), hit), CHEST, 0.6)
	p[J.ITEM_R] = Vector3(0.7, 0.0, -0.45 - 0.7 * hit)
	p[J.HEAD] = Vector3(-0.05 + 0.07 * hit, -0.1, sway * 0.08)
	p[J.EXPR].x = 5.0

## Rubbing a flank with a wisp of wet straw, the other hand resting on the animal.
static func _scrub(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var a := t * 5.6
	var q := r.cue2 + Vector3(cos(a) * 0.035, sin(a) * 0.045, 0)
	_reach_for(p, q, -1.0)
	Anim.hand(p, R, q, ROOT, 0.5)
	p[J.HND_R] = Vector3(-0.8, 0, 0)
	Anim.hand(p, L, r.cue2 + Vector3(0.13, 0.075, 0.005), ROOT, 0.5)
	p[J.CHEST].y += cos(a) * 0.06
	p[J.CHEST].z += sin(a) * 0.04
	p[J.HIPS].x += cos(a) * 0.006
	p[J.HEAD].x += 0.1

## Paint on a horn: short strokes along it, and the brush back to the bowl.
static func _paint(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var c := fposmod(r.cue.x, 3.2)
	var dip := Anim.hill(c, 2.1, 2.45, 2.7, 3.1)
	var stroke := sin(r.cue.x * 7.0) * 0.022 * (1.0 - dip)
	var bowl := Vector3(0.05, 0.27, 0.13)
	var q := (r.cue2 + Vector3(stroke, stroke * 0.5 - 0.02, -0.055)).lerp(bowl + Vector3(-0.005, 0.085, 0.0), dip)
	_reach_for(p, r.cue2 + Vector3(0, -0.02, -0.055), -1.0)
	Anim.hand(p, R, q, ROOT if dip < 0.5 else CHEST, 0.5)
	p[J.ITEM_R] = Vector3(1.0 + stroke * 8.0, 0, 0.2).lerp(Vector3(2.8, 0, 0), dip)
	Anim.hand(p, L, bowl, CHEST, 0.45)
	p[J.HEAD].x += 0.05

## A finger's touch of colour: pressed on, and away.
static func _dab(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var on := Anim.hill(r.cue.x, 0.4, 1.1, 1.9, 2.6)
	var q := Vector3(-0.07, 0.26, 0.13).lerp(r.cue2 + Vector3(0, 0, -0.02), on)
	_reach_for(p, q, -1.0)
	Anim.hand(p, R, q, ROOT, 0.5)
	Anim.hand(p, L, Vector3(0.09, 0.2, 0.08), CHEST, 0.45)
	p[J.EXPR].x = 1.0

## A leaf held out in both hands, low enough for the mouth of an animal or level for a neighbour.
static func _offer(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var w := smoothstep(0.0, 0.9, r.cue.x)
	var q := Vector3(0, 0.235, 0.13).lerp(r.cue2, w) + Vector3(0, 0.004 * sin(t * 2.3), 0)
	_reach_for(p, q, 0.0)
	Anim.hand(p, R, q + Vector3(-0.06, -0.005, -0.012), ROOT, 0.45)
	Anim.hand(p, L, q + Vector3(0.06, -0.005, -0.012), ROOT, 0.45)
	p[J.LOAD_P] = Vector3.ZERO
	p[J.LOAD_R] = Vector3(-p[J.CHEST].x - p[J.HIPR].x, 0, 0)
	p[J.EXPR].x = 1.0

## A handful of grass held up to it with a straight arm, drawn back a little when the tongue comes.
static func _give(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var w := smoothstep(0.0, 0.8, r.cue.x)
	var shy := Anim.bump(fposmod(r.cue.x, 3.6), 2.2, 3.2)
	var q := Vector3(-0.08, 0.2, 0.12).lerp(r.cue2 + Vector3(0, 0, -0.1 - 0.05 * shy), w)
	_reach_for(p, q, -1.0)
	Anim.hand(p, R, q, ROOT, 0.3)
	p[J.ITEM_R] = Vector3(1.1, 0, 0)
	Anim.hand(p, L, Vector3(0.03, 0.3, 0.13).lerp(Vector3(0.09, 0.2, 0.08), 1.0 - shy), CHEST, 0.5)
	p[J.CHEST].x -= 0.12 * shy
	p[J.FACE].z = 0.8 * shy
	p[J.EXPR] = Vector3(5.0 if shy > 0.3 else 1.0, 0, 0)

## A pinch from the bowl, laid down as a small heap at the point given; pressed round with two fingers.
static func _pinch(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_haunch(p, r)
	var c := fposmod(r.cue.x, 2.4) / 2.4
	var bowl := Vector3(0.055, 0.17, 0.12)
	var down := Anim.hill(c, 0.3, 0.52, 0.82, 0.98)
	var q := (bowl + Vector3(-0.01, 0.045, 0.02)).lerp(r.cue2 + Vector3(0.006 * sin(t * 14.0) * down, 0.035, 0), down)
	_reach_for(p, bowl.lerp(r.cue2 + Vector3(0, 0.04, 0), 0.35 + 0.65 * down), -1.0, 0.068)
	Anim.hand(p, R, q, ROOT, 0.4)
	p[J.HND_R] = Vector3(0.8 * down, 0, 0)
	Anim.hand(p, L, bowl, CHEST, 0.45)
	p[J.HEAD].x += 0.1
	p[J.EXPR].x = 1.0

# ---------- the kolam ----------

## Powder between thumb and two fingers: cue2 is where it falls just now, cue.y whether it falls, cue.z how fast she shuffles.
static func _kolam(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_haunch(p, r)
	var q := r.cue2 + Vector3(0, 0.06, 0)
	_reach_for(p, q, -1.0, 0.068)
	p[J.CHEST].y += clampf(q.x * 1.6, -0.4, 0.4)
	Anim.hand(p, R, q, ROOT, 0.35)
	p[J.HND_R] = Vector3(0.7, 0, 0)
	Anim.hand(p, L, Vector3(0.075, 0.17, 0.11), CHEST, 0.45)
	p[J.PROP2_P] = q + Vector3(0.0, -0.012, 0.012)
	p[J.PROP2_S] = Vector3(0.45, q.y - 0.014, 0.45) if r.cue.y > 0.5 else Vector3.ONE * TINY
	var hop := clampf(absf(r.cue.z) * 6.0, 0.0, 1.0)
	var s := sin(t * 8.0)
	p[J.FOOT_L] += Vector3(0, maxf(0.0, s) * 0.016 * hop, 0)
	p[J.FOOT_R] += Vector3(0, maxf(0.0, -s) * 0.016 * hop, 0)
	p[J.HIPS] += Vector3(s * 0.006 * hop, 0, 0)
	p[J.HEAD].x += 0.08

## Up again, the back of the wrist to the brow, hands on the hips, a nod at what has been made.
static func _proud(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var c := r.cue.x
	var brow := Anim.hill(c, 0.4, 1.0, 1.9, 2.4)
	Anim.hand(p, L, Vector3(0.095, 0.2, 0.03), CHEST, 0.9)
	Anim.hand(p, R, Vector3(-0.095, 0.2, 0.03).lerp(Vector3(-0.03 + 0.02 * sin(c * 6.0), 0.43, 0.165), brow), CHEST, 0.8)
	p[J.HEAD] = Vector3(0.14 + 0.07 * sin(t * 2.4) * smoothstep(2.6, 3.0, c), 0, 0.09 * sin(t * 0.9))
	p[J.EXPR].x = 1.0

# ---------- oil before dawn ----------

## The grandmother on her stool, the bowl in her lap: two fingers in the oil, to the crown of the head before her
## (cue2), twice from the brow to the nape, then the flat hand rests there a moment.
static func _oil(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	Anim.seat(p, Anim.STOOL)
	var c := r.cue.x
	var bowl := Vector3(0.05, 0.215, 0.115)
	var work := Anim.hill(c, 0.9, 1.6, 7.4, 8.2)
	var s1 := Anim.seg(c, 2.4, 3.9)
	var s2 := Anim.seg(c, 4.5, 6.0)
	var back := s1 if c < 4.2 else (s2 if c > 4.5 else 1.0 - Anim.seg(c, 4.2, 4.5))
	var lift := Anim.bump(c, 4.0, 4.5) * 0.03
	var q := r.cue2 + Vector3(0.008 * sin(t * 3.0), 0.012 + lift - 0.035 * back * back, 0.045 - 0.1 * back)
	if c > 6.3:
		q = q.lerp(r.cue2 + Vector3(0, 0.014, 0), Anim.seg(c, 6.3, 6.8))
	var dip := bowl + Vector3(-0.012, 0.035 - 0.012 * Anim.hill(c, 0.2, 0.5, 0.7, 1.0), 0.02)
	var h := dip.lerp(q, work)
	_reach_for(p, h.lerp(q, 0.5), -1.0, -0.048, 0.6)
	Anim.hand(p, L, bowl, CHEST, 0.45)
	Anim.hand(p, R, h, ROOT if work > 0.03 else CHEST, 0.45)
	p[J.HND_R] = Vector3(0.7 * work, 0, 0)
	p[J.HEAD] += Vector3(0.12, 0, 0.05 * sin(t * 1.1))
	if c > 6.2 and c < 7.8:
		Anim.talk(p, t)
	p[J.EXPR].x = maxf(p[J.EXPR].x, 1.0)

## Whoever sits before her, the back to her: the head gives with the hand, the eyes shut; the smallest cannot sit still (cue.y).
static func _oiled(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	Anim.seat(p, Anim.SIDE if r.skirt and r.female else Anim.CROSSED)
	var c := r.cue.x
	var wrig := r.cue.y
	var on := Anim.hill(c, 1.5, 2.2, 6.4, 7.0)
	var back := maxf(Anim.bump(c, 2.4, 3.9), Anim.bump(c, 4.5, 6.0))
	Anim.hand(p, R, Vector3(-0.07, 0.14, 0.1), CHEST, 0.5)
	Anim.hand(p, L, Vector3(0.07, 0.14, 0.1), CHEST, 0.5)
	p[J.CHEST] += Vector3(0.08 - 0.05 * back, 0, 0)
	p[J.HEAD] = Vector3(0.14 * on - 0.16 * back, 0, 0.05 * sin(t * 2.0) * on)
	p[J.FACE].x = 0.9 * on
	p[J.EXPR].x = 1.0
	if wrig > 0.0:
		var w := sin(t * 7.0) * on * wrig
		p[J.HIPS].x += 0.012 * w
		p[J.CHEST] += Vector3(0.03 * absf(w), 0.22 * w, 0.12 * w)
		p[J.HEAD] += Vector3(0.05, -0.2 * w, 0.16 * w)
		var up := Anim.hill(fposmod(c, 4.0), 2.6, 3.0, 3.5, 3.9) * wrig * on
		p[J.TGT_R] = p[J.TGT_R].lerp(Vector3(-0.07, 0.36, 0.12), up)
		p[J.FACE] = Vector3(on, 0.8 * on, 0.4)
		p[J.EXPR] = Vector3(5.0, 1.0, 0)

# ---------- lamps ----------

## Down by a row of lamps: the burning one is held to the wick at cue2, a hand round the new flame, on to the next one.
static func _light(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_haunch(p, r)
	var on := r.cue.y      # 0 on the way to the next lamp .. 1 at its wick
	var q := r.cue2 + Vector3(-0.03, 0.035, -0.035)
	var h := Vector3(-0.055, 0.17, 0.14).lerp(q, on)
	_reach_for(p, h, -1.0, 0.068)
	Anim.hand(p, R, h, ROOT, 0.4)
	p[J.ITEM_R] = Vector3(0.35 * on - 0.6 * (p[J.CHEST].x + p[J.HIPR].x), 0, -0.25 * on)
	Anim.hand(p, L, Vector3(0.06, 0.16, 0.12).lerp(r.cue2 + Vector3(0.05, 0.03, -0.01), on), ROOT, 0.45)
	var hop := r.cue.z
	var s := sin(t * 9.0)
	p[J.FOOT_L] += Vector3(0, maxf(0.0, s) * 0.016 * hop, 0)
	p[J.FOOT_R] += Vector3(0, maxf(0.0, -s) * 0.016 * hop, 0)
	p[J.HEAD].x += 0.06
	p[J.EXPR].x = 1.0

## Standing, a lamp in the right hand held out to another's at cue2, the left hand round the two flames.
static func _flame(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var on := Anim.hill(r.cue.x, 0.2, 1.1, 3.0, 3.8)
	var h := Vector3(-0.06, 0.25, 0.14).lerp(r.cue2, on)
	_reach_for(p, h, -1.0, 0.0, 0.5)
	Anim.hand(p, R, h, ROOT, 0.45)
	p[J.ITEM_R] = Vector3(-p[J.CHEST].x - p[J.HIPR].x, 0, 0)
	Anim.hand(p, L, Vector3(0.045, 0.235, 0.15).lerp(r.cue2 + Vector3(0.065, 0.01, -0.03), on), ROOT, 0.45)
	p[J.HEAD].x += 0.1
	p[J.EXPR].x = 1.0

## Both hands held out for a sweet or a small gift, then brought back.
static func _hands(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var on := Anim.hill(r.cue.x, 0.1, 0.9, 2.4, 3.2)
	var q := Vector3(0, 0.23, 0.12).lerp(r.cue2, on)
	_reach_for(p, q, 0.0, 0.0, 0.5)
	Anim.hand(p, R, q + Vector3(-0.022, 0, 0), ROOT, 0.45)
	Anim.hand(p, L, q + Vector3(0.022, -0.004, 0), ROOT, 0.45)
	Anim.palm(p, BOTH, Vector3(-1.1, 0, 0))
	p[J.EXPR].x = 1.0

# ---------- eating, serving ----------

## Cross-legged at a leaf (cue2). cue.y: seconds since it was filled (below 0 they wait): the right hand to the mouth and
## back, each in their own time, a word to the neighbour between.
static func _eat(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	Anim.seat(p, Anim.SIDE if r.skirt and r.female else Anim.CROSSED)
	var full := r.cue.y
	Anim.hand(p, L, Vector3(0.075, 0.13, 0.1), CHEST, 0.5)
	var rest := Vector3(-0.075, 0.13, 0.1)
	if full < 0.6 + r.rnd(3):
		Anim.hand(p, R, rest, CHEST, 0.5)
		p[J.CHEST].x += 0.05
		p[J.HEAD] = Vector3(0.02 if full < 0.0 else 0.2, 0.3 * sin(t * 0.8 + r.rnd(2) * 6.0), 0)
		p[J.EXPR].x = 1.0
		return
	var beat := 3.0 + r.rnd(4)
	var c := fposmod(full, beat) / beat
	var down := Anim.hill(c, 0.02, 0.2, 0.3, 0.42)
	var up := Anim.hill(c, 0.4, 0.55, 0.64, 0.8)
	var q := rest.lerp(r.cue2 + Vector3(0, 0.03, 0), down).lerp(Vector3(-0.012, 0.35, 0.135), up)
	_reach_for(p, q, -1.0, -0.02, 0.7 * down)
	Anim.hand(p, R, q, ROOT if down > 0.02 else HEAD, 0.45)
	p[J.HND_R] = Vector3(0.7 * down - 0.6 * up, 0, 0)
	p[J.HEAD].x += 0.14 * down + 0.08 * up
	p[J.FACE].y = 0.6 * Anim.bump(c, 0.5, 0.66) + 0.18 * absf(sin(t * 9.0)) * Anim.hill(c, 0.64, 0.68, 0.94, 1.0)
	if int(full / beat) % 3 == 2:
		p[J.HEAD].y = 0.55 * Anim.hill(c, 0.7, 0.78, 0.94, 1.0) * (1.0 if r.seed % 2 == 0 else -1.0)
	p[J.EXPR].x = 1.0

## A ladle of it onto the leaf of somebody who sits (cue.y, cue.z).
static func _dish_out(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var c := r.cue.x
	var bowl := Vector3(0.06, 0.225, 0.13)
	var down := Anim.hill(c, 0.45, 1.1, 1.75, 2.3)
	var leaf := Vector3(r.cue.y, 0.235, r.cue.z)
	var q := (bowl + Vector3(-0.02, 0.19, 0.0)).lerp(leaf, down)
	p[J.HIPS].y -= 0.05 * down
	_reach_for(p, q, -1.0, 0.05 * down)
	Anim.hand(p, R, q, ROOT if down > 0.01 else CHEST, 0.5)
	r.show("r", "tm_ladle_full" if c > 0.2 and c < 1.4 else "tm_ladle")
	p[J.ITEM_R] = Vector3(-(p[J.CHEST].x + p[J.HIPR].x), 0, 0.8 * Anim.hill(c, 1.15, 1.4, 1.7, 2.0))
	Anim.hand(p, L, bowl, CHEST, 0.45)
	p[J.HEAD].x += 0.1
	p[J.EXPR].x = 1.0

# ---------- a pot of milk at the temple door ----------

## Standing with it on the head, a hand at it, the weight going from one foot to the other.
static func _pot(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var s := sin(t * 0.9 + r.rnd(1) * 6.0)
	p[J.HIPS].x += 0.012 * s
	p[J.HIPR].z += 0.03 * s
	p[J.CHEST].z -= 0.045 * s
	var x := -1.0 if r.seed % 2 == 0 else 1.0
	if r.seed % 3 == 2:
		Heft.at_cloth(p, r, BOTH)
	else:
		Heft.at_cloth(p, r, R if x < 0.0 else L)
	p[J.FACE].x = 0.4 * maxf(0.0, sin(t * 0.6 + r.rnd(2) * 5.0))
	p[J.EXPR].x = 1.0

const PASS := 2.7           # the second at which the pot goes from her hands to his

## Both hands to the pot on her head, it is lifted down before her, held out, let go.
static func _give_pot(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var c := r.cue.x
	var up := Vector3(0, 0.53, 0.02)
	var mid := Vector3(0, 0.32, 0.17)
	var q := up.lerp(mid, Anim.seg(c, 0.9, 1.7)).lerp(r.cue2, Anim.seg(c, 1.7, 2.4)) if c > 0.9 else up
	var off := Vector3(0.075, 0, 0).lerp(Vector3(Heft.END.x, r.head_top + Heft.END.y - up.y, Heft.END.z - up.z), 1.0 - Anim.seg(c, 0.78, 0.98))   # (first at the ends of the cloth, then under the pot)
	var back := Anim.seg(c, PASS + 0.15, PASS + 0.9)
	var w := smoothstep(0.0, 0.5, c)
	_reach_for(p, r.cue2, 0.0, 0.0, 0.6 * Anim.hill(c, 1.7, 2.4, PASS, PASS + 0.7))
	Anim.reach(p, R, (q + Vector3(-off.x, off.y, off.z)).lerp(Vector3(-0.012, 0.26, 0.12), back), w, ROOT, 0.45)
	Anim.reach(p, L, (q + off).lerp(Vector3(0.012, 0.26, 0.12), back), w, ROOT, 0.45)
	r.show("head", "paal_kudam" if c < 0.9 else "")
	r.show("both", "tm_milk_pot" if c >= 0.9 and c < PASS else "")
	p[J.LOAD_P] = Vector3(0, -0.055, 0)
	p[J.LOAD_R] = Vector3(-(p[J.CHEST].x + p[J.HIPR].x), 0, 0)
	p[J.HEAD].x += 0.18 * smoothstep(PASS, PASS + 0.5, c)
	p[J.EXPR].x = 1.0

## The priest at the door: both hands out for it, taken to the breast, a nod.
static func _take_pot(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var c := r.cue.x
	var out := Anim.hill(c, 1.4, 2.3, PASS + 0.1, PASS + 0.9)
	var q := Vector3(0, 0.225, 0.13).lerp(r.cue2, out)
	_reach_for(p, q, 0.0)
	Anim.hand(p, R, q + Vector3(-0.082, -0.012, 0), ROOT, 0.45)
	Anim.hand(p, L, q + Vector3(0.082, -0.012, 0), ROOT, 0.45)
	r.show("both", "tm_milk_pot" if c >= PASS else "")
	p[J.LOAD_P] = Vector3(0, -0.045, 0)
	p[J.LOAD_R] = Vector3(-(p[J.CHEST].x + p[J.HIPR].x), 0, 0)
	p[J.HEAD].x += 0.12 * Anim.bump(c, PASS + 0.6, PASS + 1.6)
	p[J.EXPR].x = 1.0

## The sweet: looked at, bitten into, chewed with round cheeks, a small jump of joy.
static func _bite(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var c := r.cue.x
	var up := Anim.hill(c, 0.9, 1.3, 1.7, 2.1) + Anim.hill(c, 3.4, 3.7, 4.0, 4.4)
	Anim.hand(p, R, Vector3(-0.03, 0.27, 0.15).lerp(Vector3(-0.008, 0.352, 0.128), up), HEAD if up > 0.4 else CHEST, 0.6)
	Anim.hand(p, L, Vector3(0.05, 0.22, 0.12), CHEST, 0.45)
	r.show("r", "tm_sweet" if c < 4.0 else "")
	p[J.HEAD].x += 0.16 * (1.0 - up) * (1.0 - smoothstep(4.0, 4.4, c))
	var hop := maxf(0.0, sin((c - 5.0) * 8.0)) * Anim.hill(c, 5.0, 5.1, 6.4, 6.6)
	p[J.HIPS].y += 0.022 * hop
	p[J.FOOT_L].y += 0.02 * hop
	p[J.FOOT_R].y += 0.02 * hop
	p[J.FACE] = Vector3(0.1, 0.6 * Anim.bump(c, 1.1, 1.6) + 0.2 * absf(sin(t * 9.0)) * Anim.hill(c, 1.8, 2.0, 4.8, 5.0), 0.3)
	p[J.EXPR].x = 1.0
