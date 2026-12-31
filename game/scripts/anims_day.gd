class_name AnimsDay
extends RefCounted
## What people do at the hours that make a day (day_life.gd): the face washed at the jar at first light; a packed meal,
## a drink from a bamboo and a nap under one's hat at noon; the lamp carried from door to door at dusk; a story told by
## the fire, those who hang on every word of it, a child asleep on a lap; the torch of the watch.
## Same rules as the other anims_*.gd files (see anim.gd).
## Look at them:  --sheet="s:petani:0:leaf_meal:8"   --sheet="s:petani:0:hat_nap:4:1:0.75"

const J := Anim.J
const L := Anim.L
const R := Anim.R
const BOTH := Anim.BOTH
const ROOT := Anim.ROOT
const HEAD := Anim.HEAD
const HIPS := Anim.HIPS
const CHEST := Anim.CHEST

const TELL := 12.0     # seconds of one round of the story: creeping up, how big it was, hush, and the leap
const WASH := 6.0

static func install() -> void:
	Anim.register_item("leaf_meal", _item.bind("leaf_meal"), "prop")
	Anim.register_item("nap_hat", _item.bind("nap_hat"), "prop")
	Anim.register_item("meal_wraps", _item.bind("meal_wraps"), "prop2")
	Anim.register_item("bamboo_cup", _item.bind("bamboo_cup"), "r")
	Anim.register_item("dusk_lamp", _item.bind("dusk_lamp"), "r")
	Anim.register_item("hand_torch", _item.bind("hand_torch"), "r")
	Anim.register_item("dusk_lamp_go", _item.bind("dusk_lamp_go"), "r")
	Anim.register_item("hand_torch_go", _item.bind("hand_torch_go"), "r")
	Anim.register("leaf_meal", {"fn": _meal, "len": 4.4, "seated": true, "items": {"prop": "leaf_meal"}, "face": "calm"})
	Anim.register("leaf_drink", {"fn": _drink, "len": 4.2, "seated": true, "items": {"r": "bamboo_cup", "prop2": "meal_wraps"}, "face": "calm"})
	Anim.register("hat_nap", {"fn": _nap, "len": 5.0, "seated": true, "lying": true, "items": {"prop": "nap_hat"}, "face": "sleep", "blend": 0.5})
	Anim.register("hat_doze", {"fn": _doze, "len": 5.0, "seated": true, "items": {"prop2": "meal_wraps"}, "face": "sleep", "blend": 0.5})
	Anim.register("jar_wash", {"fn": _wash, "len": WASH, "face": "calm"})
	Anim.register("lamp_walk", {"fn": _lamp_walk, "len": 0.72, "stride": 0.22, "rate_max": 2.8, "pace": 0.45, "items": {"r": "dusk_lamp_go"}, "face": "calm"})
	Anim.register("lamp_light", {"fn": _lamp_light, "len": 3.2, "items": {"r": "dusk_lamp"}, "face": "calm"})
	Anim.register("torch_walk", {"fn": _torch_walk, "len": 0.72, "stride": 0.22, "rate_max": 2.8, "pace": 0.45, "items": {"r": "hand_torch_go"}, "face": "calm"})
	Anim.register("torch_look", {"fn": _torch_look, "len": 6.0, "items": {"r": "hand_torch"}, "face": "focus"})
	Anim.register("tale_tell", {"fn": _tell, "len": TELL, "seated": true, "face": "talk"})
	Anim.register("tale_hear", {"fn": _hear, "len": TELL, "seated": true, "face": "happy"})
	Anim.register("tale_laugh", {"fn": _laugh, "len": 2.6, "seated": true, "face": "laugh"})
	Anim.register("lap_sleep", {"fn": _lap_sleep, "len": 5.0, "seated": true, "lying": true, "face": "sleep", "blend": 0.6})
	Anim.register("lap_hold", {"fn": _lap_hold, "len": 5.0, "seated": true, "face": "calm"})

static func _item(id: String) -> ArrayMesh:
	var b := MB.new()
	var leaf := Color(0.32, 0.56, 0.24)
	var cane := Color(0.8, 0.67, 0.4)
	var go := id.ends_with("_go")   # carried along: the flame streams back
	match id:
		"leaf_meal":   # rice and a little fish on an opened banana leaf, the rest of it still tied up beside it
			b.lathe(PackedVector2Array([Vector2(0.0, 0.004), Vector2(0.085, 0.008), Vector2(0.105, 0.018)]), 0, 0, 0, leaf, MB.LEAF, 8)
			b.sph(0.045, -0.012, 0.012, 0.0, Color(0.96, 0.94, 0.88), MB.EARTH, Vector3(1.1, 0.62, 1.0), 8, 4)
			b.sph(0.02, 0.046, 0.022, 0.018, Color(0.72, 0.4, 0.2), MB.SCALE, Vector3(1.7, 0.5, 0.8), 7, 3)
			b.sph(0.013, 0.04, 0.02, -0.032, Color(0.78, 0.16, 0.1), MB.PEEL, Vector3(1.5, 0.7, 0.8), 6, 3)
			_parcel(b, Vector3(0.16, 0.0, -0.02), leaf)
		"meal_wraps":   # the leaf folded up again
			_parcel(b, Vector3(0.0, 0.0, 0.0), leaf.lightened(0.05))
		"nap_hat":   # the broad straw hat, laid over the face
			b.cyl(0.006, 0.152, 0.082, 0, 0, 0, cane, MB.WEAVE, 14)
			b.torus(0.15, 0.006, 0, 0.004, 0, cane.darkened(0.25), MB.ROPE, 14, 3)
			b.torus(0.075, 0.004, 0, 0.043, 0, cane.darkened(0.18), MB.ROPE, 12, 3)
			b.sph(0.012, 0, 0.082, 0, cane.darkened(0.3), MB.WEAVE, Vector3.ONE, 6, 4)
		"bamboo_cup":   # a joint of bamboo cut open at the top
			b.lathe(PackedVector2Array([Vector2(0.0, -0.05), Vector2(0.021, -0.05), Vector2(0.021, 0.066), Vector2(0.016, 0.066), Vector2(0.015, 0.045), Vector2(0.0, 0.045)]), 0, 0, 0, Color(0.68, 0.7, 0.34), MB.BAMBOO, 8)
			b.torus(0.0215, 0.003, 0, -0.03, 0, Color(0.52, 0.56, 0.26), MB.BAMBOO, 8, 3)
		"dusk_lamp", "dusk_lamp_go":   # a brass oil lamp on a foot, its flame standing up well over the rim: the light that goes from door to door
			b.lathe(PackedVector2Array([Vector2(0.0, -0.05), Vector2(0.026, -0.05), Vector2(0.011, -0.036), Vector2(0.009, 0.002), Vector2(0.036, 0.018), Vector2(0.041, 0.034), Vector2(0.0, 0.026)]), 0, 0, 0, Color(0.9, 0.66, 0.26), MB.GOLD, 10)
			b.flame(0, 0.033, 0, 0.03, 0.115, 1, 0, 0.0, 0.0, 0.35 if go else 0.0)
		"hand_torch", "hand_torch_go":   # dry palm leaves bound round a stick, burning at the top
			b.tube(PackedVector3Array([Vector3(0, -0.09, 0), Vector3(0, 0.15, 0)]), 0.0095, Color(0.46, 0.32, 0.18), MB.WOOD, 6)
			b.cyl(0.026, 0.013, 0.075, 0, 0.12, 0, Color(0.45, 0.33, 0.16), MB.THATCH, 7)
			b.torus(0.02, 0.004, 0, 0.145, 0, Color(0.62, 0.5, 0.3), MB.ROPE, 7, 3)
			b.flame(0, 0.18, 0, 0.055, 0.19, 3, 2, 0.0, 0.0, 0.5 if go else 0.0)
	b.pattern(0, 2.0)
	return b.build()

## Rice wrapped in a leaf and tied with a strip of it.
static func _parcel(b: MB, p: Vector3, leaf: Color) -> void:
	b.box(0.08, 0.034, 0.06, p.x, p.y, p.z, leaf.darkened(0.08), MB.PEEL, Vector3(0, 0.3, 0))
	b.torus(0.036, 0.004, p.x, p.y + 0.017, p.z, Color(0.72, 0.68, 0.38), MB.ROPE, 8, 3, Vector3(0, 0.3, PI * 0.5))

## Cross-legged at the opened leaf: a pinch of rice, up to the mouth, a look out over the field while chewing.
static func _meal(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	Anim.seat(p, Anim.SIDE if r.skirt and r.female else Anim.CROSSED)
	var c := r.ph
	var up := Anim.hill(c, 0.26, 0.42, 0.52, 0.68)
	var look := Anim.hill(c, 0.6, 0.74, 0.9, 1.0)
	var mix := sin(t * 9.0) * (1.0 - up) * 0.012
	var yaw := p[J.HIPR].y + p[J.CHEST].y
	var plate := Vector3(0.0, 0.0, 0.2)
	p[J.PROP_P] = plate
	p[J.CHEST] += Vector3(0.3 - up * 0.18 - look * 0.14, 0, 0.03)
	p[J.HEAD] = Vector3(0.14 - up * 0.14 - look * 0.12, -yaw + look * 0.5 * (1.0 if r.seed % 2 == 0 else -1.0), 0)
	Anim.hand(p, L, Vector3(0.092, 0.128, 0.09), HIPS, 0.4)
	var mouth := Vector3(-0.012, 0.335 + p[J.HIPS].y + 0.02, 0.2)
	Anim.hand(p, R, (plate + Vector3(-0.022 + mix, 0.06, -0.01 - absf(mix))).lerp(mouth, up) + Vector3(0, 0, up * (1.0 - up) * 0.09), ROOT, 0.25)
	p[J.HND_R] = Vector3(0.5 - up * 0.6, 0, 0)
	if up > 0.35 and c < 0.5:
		p[J.EXPR].x = 2.0
		p[J.FACE].y = smoothstep(0.35, 0.9, up)
	else:
		p[J.EXPR].x = 0.0 if sin(t * 13.0) > 0.0 else 1.0
		p[J.HEAD].x += absf(sin(t * 6.5)) * 0.03

## A long pull from the bamboo, the back of the hand across the mouth, and a breath.
static func _drink(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	Anim.seat(p, Anim.SIDE if r.skirt and r.female else Anim.CROSSED)
	var c := r.ph * 4.2
	var up := Anim.hill(c, 0.3, 0.9, 2.2, 2.7)
	var ah := Anim.hill(c, 2.6, 2.9, 3.6, 4.1)
	p[J.PROP2_P] = Vector3(0.1, 0.0, 0.17)
	p[J.CHEST] += Vector3(0.08 - up * 0.14 + ah * 0.05, 0, 0)
	p[J.HEAD] = Vector3(-0.42 * up + 0.05, -p[J.HIPR].y - p[J.CHEST].y, 0)
	Anim.hand(p, L, Vector3(0.1, 0.13, 0.09), HIPS, 0.5)
	Anim.hand(p, R, Vector3(-0.1, 0.2, 0.12), CHEST, 0.3)
	Anim.reach(p, R, Vector3(-0.03, 0.385, 0.165), up, HEAD, 0.5)
	p[J.ITEM_R] = Vector3(-1.15 * up, 0, 0)
	p[J.FACE] = Vector3(0.7 * up + 0.5 * ah, 0.3 * ah, 0.4 * ah)
	p[J.EXPR].x = 1.0

## Flat on the back, the hat over the face going up and down with the breath, one knee drawn up, hands on the belly.
static func _nap(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var b := sin(t * TAU / 4.6)
	Anim.lie(p, 0.0, 0.075, 0.1)
	p[J.CHEST] = Vector3(0.05 + b * 0.03, 0, 0)
	p[J.HEAD] = Vector3(0.1, 0, 0)
	var knee := 0 if r.seed % 2 == 0 else 1
	Anim.foot(p, L if knee == 0 else R, Vector3(0, 0.05, -0.05), 0.2, 0, 0.1)
	p[J.HND_L] = Vector3.ZERO
	Anim.hand(p, BOTH, Vector3(0.03, 0.2 + b * 0.004, 0.105 + b * 0.006), CHEST, 0.6)
	# over the face: it lies on the brow and the chin
	p[J.PROP_P] = Vector3(0, 0.252 + b * 0.005, -0.1)
	p[J.PROP_R] = Vector3(0.1 + b * 0.02, 0, 0.05)

## Whoever wears a broad hat naps sitting, legs out: the chin sinks on the breast and the brim comes down over the face.
static func _doze(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	Anim.seat(p, Anim.SIDE if r.skirt and r.female else Anim.LEGS_OUT)
	var b := sin(t * TAU / 4.6)
	var nod := smoothstep(0.0, 1.0, fposmod(t / 9.0, 1.0)) * 0.12
	p[J.CHEST] += Vector3(0.1 + b * 0.02 + nod * 0.5, 0, 0.03)
	p[J.HEAD] = Vector3(0.5 + b * 0.02 + nod, 0, 0.1)
	Anim.hand(p, BOTH, Vector3(0.028, 0.19 + b * 0.003, 0.11), CHEST, 0.6)
	p[J.PROP2_P] = Vector3(0.17, 0.0, 0.06)

## At the house jar: down with both hands, the water to the face, a rub, and the drops shaken off.
static func _wash(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * WASH
	var dip := Anim.hill(c, 0.1, 0.6, 0.9, 1.4) + Anim.hill(c, 2.3, 2.8, 3.0, 3.4)
	var face := Anim.hill(c, 1.2, 1.5, 2.0, 2.4) + Anim.hill(c, 3.3, 3.6, 4.3, 4.7)
	var shake := Anim.hill(c, 4.7, 4.9, 5.4, 5.8)
	p[J.HIPS] = Vector3(0, -0.012 * dip, -0.01 * dip)
	p[J.CHEST] = Vector3(0.12 + 0.42 * dip + 0.2 * face, 0, 0)
	p[J.HEAD] = Vector3(0.1 + 0.18 * face - 0.12 * dip, sin(t * 16.0) * 0.16 * shake, 0)
	Anim.hand(p, BOTH, Vector3(0.05, 0.2, 0.13), CHEST, 0.4)
	Anim.reach(p, BOTH, Vector3(0.035, 0.235, 0.255), dip, ROOT, 0.3)
	Anim.reach(p, BOTH, Vector3(0.036, 0.395 + sin(t * 9.0) * 0.022, 0.155), face, HEAD, 0.5)
	p[J.FACE] = Vector3(clampf(face * 1.4 + shake, 0.0, 1.0), 0.15 * shake, 0.3 * shake)
	p[J.EXPR].x = 1.0

## On the way with a lamp: held up before one, the other hand round the flame against the wind.
static func _lamp_walk(p: PackedVector3Array, r: Anim.Rig, t: float, k: float) -> void:
	AnimsCore._walk(p, r, t, k)
	Anim.hand(p, R, Vector3(-0.07, 0.262, 0.165), CHEST, 0.4)
	Anim.hand(p, L, Vector3(0.012, 0.235, 0.17), CHEST, 0.4)
	p[J.HEAD].x += 0.08

## The flame held to the wick of the lamp by the door, the free hand round it, until that one burns as well.
static func _lamp_light(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 3.2
	var up := Anim.hill(c, 0.2, 0.9, 2.3, 3.0)
	p[J.HIPS] = Vector3(0, 0.012 * up, 0)
	p[J.CHEST] = Vector3(-0.06 * up, -0.06 * up, 0)
	p[J.HEAD] = Vector3(0.08 - 0.42 * up, 0, 0)
	Anim.hand(p, R, Vector3(-0.07, 0.262, 0.165), CHEST, 0.4)
	Anim.hand(p, L, Vector3(0.012, 0.235, 0.17), CHEST, 0.4)
	Anim.reach(p, R, Vector3(-0.05, 0.47 + sin(t * 3.0) * 0.004, 0.17), up, CHEST, 0.3)
	Anim.reach(p, L, Vector3(0.035, 0.42, 0.18), up, CHEST, 0.3)
	p[J.FACE].x = 0.4 * up
	p[J.EXPR].x = 1.0

## The watch on its round: the torch held high and a little ahead.
static func _torch_walk(p: PackedVector3Array, r: Anim.Rig, t: float, k: float) -> void:
	AnimsCore._walk(p, r, t, k)
	Anim.hand(p, R, Vector3(-0.15, 0.36, 0.12), CHEST, 0.5)
	p[J.ITEM_R] = Vector3(0.14, 0, 0.1)
	p[J.HEAD].y = sin(t * 0.8) * 0.35

static func _torch_look(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 6.0
	var a := Anim.hill(c, 0.3, 1.0, 2.2, 2.9) - Anim.hill(c, 3.0, 3.7, 4.9, 5.7)
	p[J.HIPS] = Vector3(0.006 * a, -0.004, 0)
	p[J.CHEST] = Vector3(0.05 * absf(a), 0.35 * a, 0)
	p[J.HEAD] = Vector3(0, 0.45 * a, 0)
	Anim.hand(p, R, Vector3(-0.15, 0.4 + 0.02 * absf(a) + sin(t * 1.4) * 0.004, 0.12), CHEST, 0.5)
	p[J.ITEM_R] = Vector3(0.12, 0, 0.1)
	Anim.arm(p, L, 0.12, 0.16, 0.0, 0.25)

## The story, told with the hands: something creeps up, it was as big as this, hush, and out it leaps.
static func _tell(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	Anim.seat(p, Anim.SIDE if r.skirt and r.female else Anim.CROSSED)
	var yaw := p[J.HIPR].y + p[J.CHEST].y
	var c := r.ph * TELL
	var creep := Anim.hill(c, 0.2, 0.8, 2.9, 3.4)
	var big := Anim.hill(c, 3.3, 3.9, 5.6, 6.1)
	var hush := Anim.hill(c, 6.1, 6.6, 8.3, 8.7)
	var leap := Anim.hill(c, 8.65, 8.95, 10.2, 10.8)
	var step := sin(t * 5.0)
	Anim.hand(p, BOTH, Vector3(0.095, 0.13, 0.09), HIPS, 0.5)
	# creeping: low, two paws, one before the other
	Anim.reach(p, L, Vector3(0.07, 0.17 + maxf(0.0, step) * 0.035, 0.2 + step * 0.03), creep, CHEST, 0.5)
	Anim.reach(p, R, Vector3(-0.07, 0.17 + maxf(0.0, -step) * 0.035, 0.2 - step * 0.03), creep, CHEST, 0.5)
	# as big as this
	Anim.reach(p, BOTH, Vector3(0.13 + 0.09 * smoothstep(3.8, 5.0, c), 0.31 + 0.07 * smoothstep(3.8, 5.0, c), 0.1), big, CHEST, 0.3)
	# hush: a finger before the lips, the other hand held low
	Anim.reach(p, R, Vector3(-0.008, 0.372, 0.17), hush, HEAD, 0.4)
	Anim.reach(p, L, Vector3(0.14, 0.2 + sin(t * 2.0) * 0.008, 0.17), hush, CHEST, 0.4)
	# and out it leaps
	Anim.reach(p, BOTH, Vector3(0.12, 0.5 - 0.05 * absf(sin(t * 8.0)), 0.14), leap, CHEST, 0.2)
	p[J.CHEST] += Vector3(0.3 * creep - 0.12 * big + 0.34 * hush - 0.2 * leap, sin(t * 0.9) * 0.16 * (1.0 - hush), 0)
	p[J.HEAD] = Vector3(-0.2 * creep - 0.12 * big - 0.12 * hush - 0.14 * leap, -yaw + sin(t * 0.9 + 0.5) * 0.4 * (1.0 - leap), 0.08 * sin(t * 1.3) * big)
	p[J.FACE].z = big + leap
	Anim.talk(p, t, hush * 0.9)
	if leap > 0.3:
		p[J.EXPR].x = 2.0
		p[J.FACE].y = 0.9 * leap
	elif big > 0.4:
		p[J.EXPR].x = 3.0

## Listening to it: leaning in the more the quieter it gets, back with a start when it leaps, and laughing at oneself.
## (Its round is as long as the story's: DayLife starts them together.)
static func _hear(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	Anim.seat(p, [Anim.CROSSED, Anim.LEGS_OUT, Anim.CROSSED][r.seed % 3] if not (r.skirt and r.female) else Anim.SIDE)
	var yaw := p[J.HIPR].y + p[J.CHEST].y
	var late := (r.rnd(5) - 0.5) * 0.5
	var c := r.ph * TELL - late
	var into := Anim.hill(c, 0.8, 2.2, 3.2, 4.0) * 0.5 + Anim.hill(c, 6.2, 7.4, 8.7, 8.9)
	var oh := Anim.hill(c, 4.2, 4.6, 5.6, 6.1)
	var start := Anim.hill(c, 8.8, 9.0, 9.4, 9.9)
	var ha := Anim.hill(c, 9.7, 10.1, 11.4, 11.9)
	p[J.CHEST] += Vector3(0.06 + 0.3 * into - 0.1 * oh - 0.26 * start + ha * (0.1 + 0.05 * sin(t * 13.0)), 0, 0.04 * sin(t * 0.7 + r.rnd(3) * 6.0))
	p[J.HEAD] = Vector3(-0.16 * into - 0.05 * oh - 0.12 * start - 0.12 * ha, -yaw, 0.1 * sin(t * 0.5 + r.rnd(4) * 6.0) * (1.0 - into))
	Anim.hand(p, BOTH, Vector3(0.085, 0.128, 0.095), HIPS, 0.5)
	match int(r.rnd(9) * 3.0):
		0:   # chin on the fists
			Anim.reach(p, BOTH, Vector3(0.035, 0.326, 0.13), into, HEAD, 0.3)
		1:   # a hand before the mouth
			Anim.reach(p, R, Vector3(-0.014, 0.366, 0.15), maxf(oh, start), HEAD, 0.4)
		_:   # both arms round the knees
			Anim.reach(p, BOTH, Vector3(0.02, 0.14, 0.165), into, HIPS, 0.6)
	Anim.reach(p, BOTH, Vector3(0.13, 0.33, 0.14), start, CHEST, 0.4)
	p[J.FACE] = Vector3(0.8 * ha, 0.5 * oh + 0.95 * start + 0.7 * ha, oh + start)
	p[J.EXPR].x = 3.0 if oh > 0.4 or start > 0.4 else (5.0 if ha > 0.3 else 1.0)
	p[J.EXPR].y = 1.0 if ha > 0.4 else 0.0

static func _laugh(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	Anim.seat(p, Anim.SIDE if r.skirt and r.female else Anim.CROSSED)
	var yaw := p[J.HIPR].y + p[J.CHEST].y
	var b := sin(t * 12.0)
	var sway := sin(r.ph * TAU)
	p[J.CHEST] += Vector3(-0.06 + 0.14 * sway + b * 0.03, 0, 0.06 * sway)
	p[J.HEAD] = Vector3(-0.22 + 0.16 * sway + b * 0.03, -yaw, 0.08 * sway)
	Anim.hand(p, L, Vector3(0.025, 0.2, 0.108), CHEST, 0.5)
	Anim.hand(p, R, Vector3(-0.095, 0.13 + absf(b) * 0.03, 0.1), HIPS, 0.5)
	p[J.FACE] = Vector3(1.0, 0.7 + 0.2 * b, 0.6)
	p[J.EXPR].x = 5.0
	p[J.EXPR].y = 1.0

## A child who did not see the end of the story: on its side, the head on somebody's lap. (Head towards -z.)
static func _lap_sleep(p: PackedVector3Array, _r: Anim.Rig, t: float, _k: float) -> void:
	var b := sin(t * TAU / 4.4)
	Anim.lie(p, -1.15, 0.088, 0.34)
	p[J.CHEST] = Vector3(0.2 + b * 0.03, 0, 0.16)
	p[J.HEAD] = Vector3(0.16, -0.05, 0.16)
	p[J.FOOT_L] = Vector3(-0.01, 0.05, 0.05)
	p[J.LEG_L] = Vector3(0.3, 0, 0.1)
	p[J.FOOT_R] = Vector3(0.0, 0.03, 0.03)
	p[J.LEG_R] = Vector3(0.3, 0, 0)
	Anim.hand(p, R, Vector3(-0.06, 0.3, 0.12), HEAD, 0.2)
	Anim.hand(p, L, Vector3(0.0, 0.2 + b * 0.004, 0.13), CHEST, 0.3)

## ...and whoever's lap it is: a hand that goes over the hair, the eyes on the storyteller and down again.
static func _lap_hold(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	Anim.seat(p, Anim.CROSSED)
	var c := r.ph * 5.0
	var down := Anim.hill(c, 0.4, 1.2, 2.8, 3.6)
	var rub := sin(t * 2.2) * 0.035
	p[J.CHEST] = Vector3(0.12 + 0.06 * down, -0.12, 0.02)
	p[J.HEAD] = Vector3(0.02 + 0.3 * down, 0.1 + 0.25 * down, 0.08 * down)
	Anim.hand(p, L, Vector3(0.1 + rub, 0.155, 0.12), HIPS, 0.5)
	Anim.hand(p, R, Vector3(-0.09, 0.13, 0.09), HIPS, 0.5)
	p[J.FACE] = Vector3(0.35 * down, 0, 0)
	p[J.EXPR].x = 1.0
