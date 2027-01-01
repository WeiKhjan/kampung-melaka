class_name Cargo
extends RefCounted
## Goods on the way: what each good looks like in somebody's arms, on the head, on a carrying pole or on the shoulder,
## small, middling and big, and how people take it up, walk under it and put it down. Agents says who carries what
## (a "pack": look/way/size, kept on the Unit from the taking up to the setting down); the meshes are made here, once
## each, the first time somebody carries that good that way, and shared by everybody after.
##
##   look   a good of D.RES, or what a trade brings home of it: padi_sheaf (from the field), kayu_split (firewood out of
##          the stores), venison and fowl (the hunters' kill), ayam (hens and eggs in a basket: nobody's load now
##          that the pen keeps one buffalo; it is still on the chart)
##   way    arms | head | pole | shoulder | back | pack          size   0 small, 1 a usual load, 2 a big one
##          (back: the Kadazan-Dusun wakid, a cone basket on the back, its band over the brow; pack: the Iban basket with
##          two straps over the shoulders. Rice, charcoal and the fruit of the gardens go so with them: BACK_GOODS.)
##
## Look at them:  --carry=chart (every good, every way)   --carry=home (hunter, fisherman, farmer)   --check=carry

const WAYS := ["arms", "head", "pole", "shoulder", "back", "pack"]
const SLOT := ["both", "head", "shoulder", "shoulder", "back", "back"]
const BEAR := ["carry", "carry_head", "carry_pole", "carry_log", "carry_back", "carry_back"]
## Who carries on the back, and what (Moving.RIDES says the same for every good): community -> way.
const BACK_WAY := {"kadazan": 4, "iban": 5}
## (WHICH goods go on the back is in Moving.RIDES, with every other way a good may travel.)
const GOODS := ["padi", "ikan", "daging", "kayu", "rempah", "timah", "emas", "cili", "makanan", "tuak", "keris", "ubat", "air", "tarah", "arang", "serat", "kain", "kain_celup", "bijih", "baju_kulit"]
const LOOKS := {"padi_sheaf": "padi", "kayu_split": "kayu", "venison": "daging", "fowl": "daging", "ayam": "daging", "buyung": "air", "buluh": "air", "timah_ikat": "timah"}   # (the last two: a household's own water vessels, HomeWater)
## A usual load of each good (one batch of a first-level producer): under three quarters of it is small, from one and a half big.
const USUAL := {"padi": 20.0, "ikan": 14.0, "daging": 11.0, "kayu": 10.0, "rempah": 10.0, "timah": 7.0, "emas": 32.0, "cili": 4.0,
	"makanan": 8.0, "tuak": 5.0, "keris": 1.0, "ubat": 4.0, "air": 12.0, "tarah": 3.0, "arang": 4.0,
	"serat": 6.0, "kain": 2.0, "kain_celup": 2.0, "bijih": 11.0, "hanks": 6.0, "baju_kulit": 1.0, "kain_halus": 1.0}   # (hanks: ship thread a weaver brings home, kain_halus: fine cloth for the stall; no goods of the stores)

const CANE := Color(0.82, 0.66, 0.4)
const WOOD := Color(0.5, 0.33, 0.19)
const BARK := Color(0.4, 0.27, 0.17)
const LEAFC := Color(0.3, 0.56, 0.22)
const SILVER := Color(0.8, 0.86, 0.93)
const GRAIN := Color(0.97, 0.8, 0.3)
const SACK := Color(0.84, 0.74, 0.54)
const CLAY := Color(0.76, 0.44, 0.28)
const MEAT := Color(0.78, 0.2, 0.18)
const RED := Color(0.88, 0.13, 0.1)
const HEWN := Color(0.93, 0.78, 0.52)    # fresh-cut wood, the bark and sapwood gone
const FINE := 2.4                       # these are small things held close: their patterns are finer than on a house
const COAL := Color(0.13, 0.12, 0.13)
const ORE := Color(0.41, 0.28, 0.21)     # tin ore washed clean: heavy black sand and grit, a grain glinting here and there
const TIN := Color(0.78, 0.81, 0.86)

static var _packs := {}      # pack -> [item id, slot, way index, size]
static var _meshes := {}
static var _anims := false

# ---------- what Agents asks ----------

## What a load of `r` taken at a building of the sort `src` looks like.
static func look(r: String, src := "") -> String:
	match r:
		"padi":
			return "padi_sheaf" if src == "sawah" else "padi"
		"kayu":
			return "kayu_split" if D.is_store(src) else "kayu"
		"daging":
			return "daging"   # (the pen's too: it keeps one buffalo, and no hens to carry off in baskets)
		"timah":   # from the Smelting House the blocks come tied in tens with rattan
			return "timah_ikat" if src == "relau" else "timah"
	return r if USUAL.has(r) else "padi"

static func good(lk: String) -> String:
	return LOOKS.get(lk, lk)

static func size_of(lk: String, n: float) -> int:
	var t: float = USUAL[good(lk)]
	return 0 if n < t * 0.75 else (1 if n < t * 1.5 else 2)

## How somebody bears it, as one is used to: timber on the shoulder, the fisherman's catch on his rod and the hunter's kill on his spear, water
## on the head, market goods on the head (women) or a pole (men), heavy and precious things in both arms.
static func way(lk: String, fem: bool, serial: int, own := false, comm := "") -> int:
	if BACK_WAY.has(comm) and Later.of("moving").rides(good(lk), "back"):
		return BACK_WAY[comm]
	match lk:
		"kayu", "tarah":
			return 3
		"venison", "fowl":   # the kill hung on the spear, across the shoulder
			return 2
		"air":
			return 1
		"buyung":   # the household's water pot: on her head, or two on his pole
			return 1 if fem else 2
		"buluh":    # bamboo water tubes over the shoulder
			return 3
		"bijih":   # ore is heavy: always a pair of baskets on a shoulder pole
			return 2
		"ikan":
			if own:   # home from the jetty: the catch strung on the rod, or in a basket on her head
				return 1 if fem else 2
			return 0 if serial % 3 == 0 or not fem else 1
		"padi", "padi_sheaf", "rempah", "cili", "kayu_split", "ayam", "arang", "serat":
			if serial % 3 == 0:
				return 0
			return 1 if fem else 2
		"makanan":
			return 1 if fem and serial % 3 != 0 else 0
		"kain", "kain_celup":   # folded over both arms, or in a bundle on her head
			return 1 if fem and serial % 2 == 0 else 0
	return 0

static func pack(lk: String, w: int, size: int) -> String:
	return "%s/%s/%d" % [lk, WAYS[w], size]

## The pack for `n` of good `r` taken at `src` by this person.
static func take(r: String, src: String, n: float, fem: bool, serial: int, own := false, comm := "") -> String:
	var lk := look(r, src)
	return pack(lk, way(lk, fem, serial, own, comm), size_of(lk, n))

static func _info(pk: String) -> Array:
	if not _packs.has(pk):
		var parts := pk.split("/")
		var w := maxi(0, WAYS.find(parts[1]))
		var id := "cg:" + pk
		Anim.register_item(id, mesh.bind(parts[0], w, int(parts[2])), SLOT[w])
		_packs[pk] = [id, SLOT[w], w, int(parts[2])]
	return _packs[pk]

## The name the animation system knows this pack by, and the slot it goes in.
static func item(pk: String) -> String:
	return _info(pk)[0]

static func slot(pk: String) -> String:
	return _info(pk)[1]

static func way_of(pk: String) -> int:
	return _info(pk)[2]

static func bear(pk: String) -> String:
	return BEAR[way_of(pk)]

## The animation for somebody with this pack, given what they would do without (lift_up, set_down, a walk, standing).
static func anim(a: String, pk: String, hatch := false) -> String:
	if not _anims:
		_install()
	var e := _info(pk)
	var w: int = e[2]
	match a:
		"lift_up":
			return OUT[w] if hatch else UP[w]
		"set_down":
			return IN[w] if hatch else DOWN[w]
		"carry", "carry_head", "carry_pole", "carry_log", "carry_back", "walk", "stroll", "rain_walk":
			return BIG[w] if e[3] == 2 else BEAR[w]
		"idle":
			return STAND[w]
	return a

const UP := ["cargo_up_arms", "cargo_up_head", "cargo_up_pole", "cargo_up_shoulder", "cargo_up_back", "cargo_up_back"]
const DOWN := ["cargo_down_arms", "cargo_down_head", "cargo_down_pole", "cargo_down_shoulder", "cargo_down_back", "cargo_down_back"]
const BIG := ["cargo_big_arms", "cargo_big_head", "cargo_big_pole", "cargo_big_shoulder", "cargo_big_back", "cargo_big_back"]
const IN := ["cargo_in_arms", "cargo_in_head", "cargo_in_pole", "cargo_in_shoulder", "cargo_in_back", "cargo_in_back"]       # at a store's hatch (StoreDoor)
const OUT := ["cargo_out_arms", "cargo_out_head", "cargo_out_pole", "cargo_out_shoulder", "cargo_out_back", "cargo_out_back"]
const STAND := ["cargo_stand_arms", "cargo_stand_head", "cargo_stand_pole", "cargo_stand_shoulder", "cargo_stand_back", "cargo_stand_back"]

# ---------- how it is taken up, borne and put down ----------

const J := Anim.J
const UP_LEN := 0.45
const DOWN_LEN := 0.4

static func _install() -> void:
	_anims = true
	Anim.ready()
	Anim.register("carry_back", {"fn": _carry_back, "len": 0.84, "stride": 0.2, "rate_max": 2.6, "pace": 0.42, "face": "calm"})
	var ups := [_up_arms, _up_head, _up_pole, _up_shoulder, _up_back]
	var downs := [_down_arms, _down_head, _down_pole, _down_shoulder, _down_back]
	var bigs := [_big_arms, _big_head, _big_pole, _big_shoulder, _big_back]
	var stands := [_stand_arms, _stand_head, _stand_pole, _stand_shoulder, _stand_back]
	for w in 5:
		Anim.register(UP[w], {"fn": ups[w], "len": UP_LEN, "loop": false, "face": "focus", "blend": 0.12})
		Anim.register(DOWN[w], {"fn": downs[w], "len": DOWN_LEN, "loop": false, "face": "focus", "blend": 0.12})
		var sp: Dictionary = (Anim.ANIMS[BEAR[w]] as Dictionary).duplicate()
		sp["fn"] = bigs[w]
		sp["items"] = {}
		sp["face"] = "focus"
		Anim.register(BIG[w], sp)
		Anim.register(STAND[w], {"fn": stands[w], "len": 4.0, "face": "calm"})
		Anim.register(IN[w], {"fn": [_in_arms, _in_head, _in_pole, _in_shoulder, _in_back][w], "len": DOWN_LEN, "loop": false, "face": "focus", "blend": 0.12})
		Anim.register(OUT[w], {"fn": [_out_arms, _out_head, _out_pole, _out_shoulder, _out_back][w], "len": UP_LEN, "loop": false, "face": "focus", "blend": 0.12})

## Knees bent and the back down by e (1: the load stands on the ground). What is heavy is taken up from the knees, with the back
## straight; for a light thing one just bends over.
static func _crouch(p: PackedVector3Array, r: Anim.Rig, e: float, back: float) -> void:
	var s := 0.8 if r.skirt else 1.0
	back *= 1.14 - 0.34 * r.heft
	p[J.FOOT_L] = Vector3(0.016, 0, 0.022 * s)
	p[J.FOOT_R] = Vector3(-0.016, 0, -0.018 * s)
	p[J.LEG_L] = Vector3(0, 0.25, 0.25 * e)
	p[J.LEG_R] = Vector3(0, 0.25, 0.25 * e)
	p[J.HIPS] = Vector3(0, -(0.05 + 0.016 * r.heft) * e, -0.03 * e * back)
	p[J.HIPR] = Vector3(0.38 * e * back, 0, 0)
	p[J.CHEST] = Vector3(0.52 * e * back, 0, 0)
	p[J.HEAD] = Vector3(-0.34 * e * back, 0, 0)

static func _arms(p: PackedVector3Array, r: Anim.Rig, e: float) -> void:
	_crouch(p, r, e, 1.0)
	Anim.hand(p, Anim.BOTH, Vector3(0.078, 0.2, 0.147).lerp(Vector3(0.09, 0.05, 0.21), e), Anim.ROOT, 0.5)
	p[J.LOAD_P] = Vector3(0, 0.032 * (1.0 - e), 0.016 * (1.0 - e))
	p[J.LOAD_R].x = -p[J.HIPR].x - p[J.CHEST].x   # (upright, however bent)

static func _up_arms(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	_arms(p, r, 1.0 - smoothstep(0.1, 0.95, r.ph))

static func _down_arms(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	_arms(p, r, smoothstep(0.0, 0.8, r.ph))

## On the head: down on the heels with a straight back, the load brought up before the face and set on the crown.
static func _head(p: PackedVector3Array, r: Anim.Rig, e: float) -> void:
	_crouch(p, r, e, 0.35)
	var mid := Anim.bump(e, 0.0, 1.0)
	var lp := Vector3(0, -0.4 * e + 0.02 * mid, 0.2 * smoothstep(0.0, 0.45, e))
	p[J.LOAD_P] = lp
	_to_sides(p, r, lp, smoothstep(0.04, 0.3, e))

## From the ends of the head cloth to the sides of the load itself, and the other way.
static func _to_sides(p: PackedVector3Array, r: Anim.Rig, lp: Vector3, w: float) -> void:
	var at := Vector3(Heft.END.x, r.head_top + Heft.END.y, 0.035).lerp(Vector3(0.082, r.head_top + 0.012, 0.0), w)
	Anim.hand(p, Anim.BOTH, at + lp, Anim.HEAD, 0.45)

static func _up_head(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	_head(p, r, 1.0 - smoothstep(0.05, 0.95, r.ph))

static func _down_head(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	_head(p, r, smoothstep(0.0, 0.85, r.ph))

## The pole: knees bent until the two loads stand, the shoulder under the pole, and up.
static func _pole(p: PackedVector3Array, r: Anim.Rig, e: float) -> void:
	_crouch(p, r, e * 1.12, 0.12)
	_pole_on(p, r, -0.012 * e)
	if r.pole >= 0.0:
		Anim.reach(p, Anim.L, Vector3(0.05, 0.3, 0.12), e, Anim.CHEST, 0.3)
	else:
		Anim.reach(p, Anim.R, Vector3(-0.05, 0.3, 0.12), e, Anim.CHEST, 0.3)

## The pole on the shoulder it lies on (AnimsCore._carry_pole changes shoulders now and then), that hand on it.
static func _pole_on(p: PackedVector3Array, r: Anim.Rig, lift: float) -> void:
	var s := 1.0 if r.pole >= 0.0 else -1.0
	p[J.LOAD_P] = Vector3(0.118 * (1.0 - s), lift, 0)
	p[J.LOAD_R] = Vector3(-0.05, 0.06 * s, 0)
	Anim.hand(p, Anim.R if s > 0.0 else Anim.L, Vector3(-0.118 * s, 0.325 + lift, 0.11), Anim.CHEST, 0.2)
	Heft.level(p)

static func _up_pole(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	r.pole = 1.0   # taken up on the right shoulder, and the count to the first change begins
	r.pole_t0 = t
	r.pole_at = t
	_pole(p, r, 1.0 - smoothstep(0.1, 0.95, r.ph))

static func _down_pole(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	_pole(p, r, smoothstep(0.0, 0.8, r.ph))

## On the shoulder: one end is lifted first, the shoulder goes under, the other end follows.
static func _shoulder(p: PackedVector3Array, r: Anim.Rig, e: float) -> void:
	_crouch(p, r, e, 0.55)
	if r.pole_on:   # a bundle on a stick: that end comes down behind, the hand stays up in front
		var tip := 0.25 * e + p[J.HIPR].x + p[J.CHEST].x
		p[J.LOAD_P] = Vector3(0, -0.02 * e, 0)
		p[J.LOAD_R] = Vector3(-0.1 - tip, 0.05, 0)
		Anim.hand(p, Anim.R, Vector3(-0.115, 0.335 - 0.02 * e + 0.125 * sin(tip), 0.125 * cos(tip)), Anim.CHEST, 0.2)
		p[J.CHEST].z += 0.07 * (1.0 - e)
		return
	var lp := Vector3(0.0, -0.13 * e, 0.07 * e)
	p[J.LOAD_P] = lp
	p[J.LOAD_R] = Vector3(-0.1 - 0.5 * Anim.bump(e, 0.0, 1.0), 0.05, 0)
	Anim.hand(p, Anim.R, Vector3(-0.115, 0.335, 0.125) + lp, Anim.CHEST, 0.2)
	Anim.reach(p, Anim.L, Vector3(-0.02, 0.33, 0.13) + lp, e, Anim.CHEST, 0.3)
	p[J.CHEST].z += 0.07 * (1.0 - e)

static func _up_shoulder(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	_shoulder(p, r, 1.0 - smoothstep(0.1, 0.95, r.ph))

static func _down_shoulder(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	_shoulder(p, r, smoothstep(0.0, 0.8, r.ph))

## Into a hatch before them (e: 1 = right in), or out of it: forward and up from the arms, forward and down from
## the head, forward from the shoulder.
static func _hatch(p: PackedVector3Array, r: Anim.Rig, e: float, w: int) -> void:
	_still(p, r, 0.0)
	p[J.CHEST] = Vector3(0.22 * e, 0, 0)
	p[J.HEAD] = Vector3(-0.1 * e, 0, 0)
	match w:
		0:
			var lp := Vector3(0, 0.1, 0.13) * e
			p[J.CHEST].x = 0.32 * e
			Anim.hand(p, Anim.BOTH, Vector3(0.078, 0.2, 0.147) + lp, Anim.CHEST, 0.5)
			p[J.LOAD_P] = Vector3(0, 0.032, 0.016 + 0.02 * e)
		1:
			var lp := Vector3(0, -0.22 * e, 0.34 * e)
			p[J.LOAD_P] = lp
			_to_sides(p, r, lp, smoothstep(0.04, 0.3, e))
		2:
			var sd := 1.0 if r.pole >= 0.0 else -1.0
			var lp := Vector3(0.06 * e * sd, 0.2 * e, 0.5 * e)
			p[J.LOAD_P] = lp + Vector3(0.118 * (1.0 - sd), 0, 0)
			p[J.LOAD_R] = Vector3(-0.05, 0.06 * sd, 0)
			Anim.hand(p, Anim.R if sd > 0.0 else Anim.L, Vector3(-0.118 * sd, 0.325, 0.11) + lp, Anim.CHEST, 0.2)
			Anim.reach(p, Anim.L if sd > 0.0 else Anim.R, Vector3(0.0, 0.33, 0.16) + lp, e, Anim.CHEST, 0.3)
		4:   # the basket off the back and in at the hatch: turned half round, let down from one shoulder
			var lp := Vector3(0.1 * e, 0.06 * e, 0.3 * e)
			p[J.LOAD_P] = lp
			p[J.LOAD_R] = Vector3(-0.5 * e, 0, 0)
			p[J.CHEST] = Vector3(0.22 * e, -0.5 * e, 0)
			Anim.hand(p, Anim.BOTH, Vector3(0.08, 0.26, 0.09), Anim.CHEST, 0.4)
		_:
			var lp := Vector3(0.06 * e, 0.06 * e, 0.5 * e)
			p[J.LOAD_P] = lp
			p[J.LOAD_R] = Vector3(-0.1, 0.05, 0)
			Anim.hand(p, Anim.R, Vector3(-0.115, 0.335, 0.125) + lp, Anim.CHEST, 0.2)
			Anim.reach(p, Anim.L, Vector3(-0.02, 0.33, 0.16) + lp, e, Anim.CHEST, 0.3)

static func _in_arms(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	_hatch(p, r, smoothstep(0.0, 0.8, r.ph), 0)

static func _in_head(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	_hatch(p, r, smoothstep(0.0, 0.8, r.ph), 1)

static func _in_pole(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	_hatch(p, r, smoothstep(0.0, 0.8, r.ph), 2)

static func _in_shoulder(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	_hatch(p, r, smoothstep(0.0, 0.8, r.ph), 3)

static func _out_arms(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	_hatch(p, r, 1.0 - smoothstep(0.1, 0.95, r.ph), 0)

static func _out_head(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	_hatch(p, r, 1.0 - smoothstep(0.1, 0.95, r.ph), 1)

static func _out_pole(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	_hatch(p, r, 1.0 - smoothstep(0.1, 0.95, r.ph), 2)

static func _out_shoulder(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	_hatch(p, r, 1.0 - smoothstep(0.1, 0.95, r.ph), 3)

static func _in_back(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	_hatch(p, r, smoothstep(0.0, 0.8, r.ph), 4)

static func _out_back(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	_hatch(p, r, 1.0 - smoothstep(0.1, 0.95, r.ph), 4)

# ---------- on the back ----------

## The basket on the back: the body leans forward from the hips under it, the head a little down against the band, both
## thumbs hooked in the straps before the chest, and a slow, even tread on soft knees.
static func _carry_back(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var q := AnimsCore._haste(r)
	var s := lerpf(0.046, 0.078, q) * (lerpf(0.82, 0.88, q) if r.skirt else 1.0) * Heft.steps(r)
	var duty := lerpf(0.6, 0.46, q)
	r.stride = 2.0 * s / duty
	var a := r.ph * TAU
	AnimsCore._gait(p, a, 0.0085, 0.006, 0.05, 0.42)
	AnimsCore._step(p, Anim.L, r.ph, s, 0.022 + q * 0.008, duty, 0.006)
	AnimsCore._step(p, Anim.R, fposmod(r.ph + 0.5, 1.0), s, 0.022 + q * 0.008, duty, 0.006)
	p[J.HEAD] = Vector3(p[J.HEAD].x + 0.1, p[J.HEAD].y * 0.5, p[J.HEAD].z)
	p[J.LOAD_P] = Vector3(0, -cos(a * 2.0 - 1.5) * 0.004, 0)
	p[J.LOAD_R] = Vector3(sin(a * 2.0 - 1.2) * 0.02, 0, sin(a - 0.5) * 0.03)
	Anim.hand(p, Anim.BOTH, Vector3(0.066, 0.262 + sin(a * 2.0) * 0.002, 0.082), Anim.CHEST, 0.45)
	Heft.bear(p, r, 0.16)
	# now and then, on a long way, a hand goes down to the knee for a few steps
	if r.seed != 0 and fposmod(t + r.seed * 1.7, 11.0) < 2.2:
		var w := Anim.hill(fposmod(t + r.seed * 1.7, 11.0), 0.0, 0.5, 1.7, 2.2)
		Anim.reach(p, Anim.R if r.seed % 2 == 0 else Anim.L, Vector3(-0.055 if r.seed % 2 == 0 else 0.055, 0.095, 0.07), w, Anim.HIPS, 0.3)

static func _big_back(p: PackedVector3Array, r: Anim.Rig, t: float, k: float) -> void:
	_carry_back(p, r, t, k)
	p[J.CHEST].x += 0.06 * r.heft

## Down on the heels with the back to the basket, the straps slipped on, and up with it (e: 1 = the basket stands).
static func _back(p: PackedVector3Array, r: Anim.Rig, e: float) -> void:
	_crouch(p, r, e * 1.15, 0.5)
	p[J.LOAD_P] = Vector3(0, -0.035 * e, -0.035 * e)
	p[J.LOAD_R] = Vector3(-0.34 * e, 0, 0)
	Anim.hand(p, Anim.BOTH, Vector3(0.066, 0.262, 0.082).lerp(Vector3(0.1, 0.3, -0.02), Anim.bump(e, 0.0, 1.0)), Anim.CHEST, 0.45)
	p[J.CHEST] = Vector3(p[J.CHEST].x + 0.3 * (1.0 - e), p[J.CHEST].y, p[J.CHEST].z)

static func _up_back(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	_back(p, r, 1.0 - smoothstep(0.1, 0.95, r.ph))

static func _down_back(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	_back(p, r, smoothstep(0.0, 0.8, r.ph))

## Standing under it: bent a little, the hands on the knees to take the weight off the shoulders.
static func _stand_back(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_still(p, r, t)
	p[J.HIPR] = Vector3(0.16, 0, 0)
	p[J.CHEST] = Vector3(0.34, 0, 0)
	p[J.HEAD] = Vector3(-0.2, sin(t * 0.5) * 0.2, 0)
	p[J.LOAD_P] = Vector3(0, sin(t * 1.6) * 0.002, 0)
	Anim.hand(p, Anim.BOTH, Vector3(0.058, 0.1, 0.075), Anim.HIPS, 0.35)

## A big load: the same walk, the back against the weight.
static func _big_arms(p: PackedVector3Array, r: Anim.Rig, t: float, k: float) -> void:
	AnimsCore._carry(p, r, t, k)   # (the leaning is Heft's, by what it weighs)
	p[J.CHEST].x -= 0.04 * r.heft

static func _big_head(p: PackedVector3Array, r: Anim.Rig, t: float, k: float) -> void:
	AnimsCore._carry_head(p, r, t, k)
	# both hands to it
	var side := Anim.L if r.seed % 2 == 0 else Anim.R
	Heft.at_cloth(p, r, side)
	Anim.palm(p, side, Vector3(-0.3, 0, 0))

static func _big_pole(p: PackedVector3Array, r: Anim.Rig, t: float, k: float) -> void:
	AnimsCore._carry_pole(p, r, t, k)
	var a := r.ph * TAU
	# (heavier: it springs deeper; which shoulder it lies on, and the hands, are as the walk has them)
	p[J.LOAD_P] = Vector3(p[J.LOAD_P].x, p[J.LOAD_P].y - cos(a * 2.0 - 1.9) * 0.006 - 0.004, p[J.LOAD_P].z)
	p[J.LOAD_R] = Vector3(p[J.LOAD_R].x + sin(a * 2.0 - 1.0) * 0.025, p[J.LOAD_R].y, p[J.LOAD_R].z)
	p[J.CHEST].x += 0.04 * r.heft
	p[J.LOAD_R].x -= 0.034 * r.heft

static func _big_shoulder(p: PackedVector3Array, r: Anim.Rig, t: float, k: float) -> void:
	AnimsLife._carry_log(p, r, t, k)
	p[J.CHEST].x += 0.04 * r.heft
	p[J.LOAD_R].x -= 0.034 * r.heft
	p[J.CHEST].z += 0.04 * r.heft

static func _still(p: PackedVector3Array, r: Anim.Rig, t: float) -> void:
	var s := 0.8 if r.skirt else 1.0
	p[J.FOOT_L] = Vector3(0.012, 0, 0.01 * s)
	p[J.FOOT_R] = Vector3(-0.012, 0, -0.008 * s)
	p[J.HIPS] = Vector3(sin(t * 0.8) * 0.003, 0, 0)
	p[J.HEAD] = Vector3(0.02, sin(t * 0.5) * 0.25, 0)

static func _stand_arms(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_still(p, r, t)
	Anim.hand(p, Anim.BOTH, Vector3(0.078, 0.2 + sin(t * 1.6) * 0.003, 0.147), Anim.CHEST, 0.5)
	p[J.LOAD_P] = Vector3(0, 0.032, 0.016)

static func _stand_head(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_still(p, r, t)
	p[J.HEAD] = Vector3.ZERO
	Heft.at_cloth(p, r, Anim.R)
	Anim.palm(p, Anim.R, Vector3(-0.3, 0, 0))
	Anim.arm(p, Anim.L, 0.05, 0.2, 0.1, 0.3)

static func _stand_pole(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_still(p, r, t)
	Anim.arm(p, Anim.L, 0.05, 0.2, 0.1, 0.3)
	Anim.arm(p, Anim.R, 0.05, 0.2, 0.1, 0.3)
	_pole_on(p, r, sin(t * 2.0) * 0.003)

static func _stand_shoulder(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_still(p, r, t)
	p[J.LOAD_R] = Vector3(-0.1, 0.05, 0)
	Anim.hand(p, Anim.R, Vector3(-0.115, 0.335, 0.125), Anim.CHEST, 0.2)
	Anim.arm(p, Anim.L, 0.05, 0.2, 0.1, 0.3)
	p[J.CHEST].z += 0.07
	p[J.HEAD] += Vector3(0.03, 0.06, -0.14)

# ---------- the meshes ----------

## The mesh of a look borne one way, in the frame of its slot (see Anim: both between the hands, head on the crown,
## shoulder on the right shoulder with z forward).
static func mesh(lk: String, w: int, size: int) -> ArrayMesh:
	var key := "%s/%d/%d" % [lk, w, size]
	if _meshes.has(key):
		return _meshes[key]
	var b := MB.new()
	var lean := Props.lean
	Props.lean = 2   # (small things in the hand: round enough with the sides they are given)
	match w:
		0:
			if lk == "buyung":   # in the arms a round-bottomed pot sits in its rattan stand: that is what the hands hold
				b.torus(0.085, 0.014, 0, -0.031, 0.014, CANE, MB.ROPE, 10, 4)
			elif lk == "buluh":   # and tubes lie on a strip of bark cloth
				b.box(0.21, 0.012, 0.15, 0, -0.045, 0.014, Color(0.62, 0.47, 0.3), MB.COTTON)
			_core(b, Transform3D(Basis(), Vector3(0, -0.045, 0.014)), lk, size)
		1:   # on a ring of cloth
			b.torus(0.045, 0.014, 0, 0.004, 0, _ring_col(lk), MB.CHECK, 9, 4)
			Heft.ends(b, _ring_col(lk), MB.CHECK)
			_core(b, Transform3D(Basis(), Vector3(0, 0.016, 0)), lk, size)
		2:
			var sag := 0.0 if HANGS.has(lk) else 0.03 * Heft.of("cg:%s/2/%d" % [lk, size])   # (the pole bends under it)
			if lk == "venison" or lk == "fowl":   # the kill on the hunter's own spear
				b.tube(PackedVector3Array([Vector3(0, -0.012, -0.32), Vector3(0, 0.0, 0.0), Vector3(0, -0.012, 0.32)]), 0.0095, WOOD, MB.WOOD, 5)
				b.cyl(0.0, 0.015, 0.075, 0, -0.012, 0.32, Color(0.74, 0.76, 0.8), MB.GOLD, 4, Vector3(PI * 0.5, 0, 0))
				b.torus(0.011, 0.005, 0, -0.012, 0.31, Color(0.8, 0.2, 0.16), MB.COTTON, 5, 3, Vector3(PI * 0.5, 0, 0))
			elif lk == "ikan":   # the catch on the fisherman's rod, the cast net folded over it
				b.tube(PackedVector3Array([Vector3(0, -0.02, -0.31), Vector3(0, 0.0, -0.14), Vector3(0, 0.0, 0.14), Vector3(0, -0.016, 0.3), Vector3(0, 0.0, 0.44)]), 0.009, Color(0.78, 0.66, 0.32), MB.BAMBOO, 5, 0.004)
				var fine := b.mark()
				b.sph(0.044, 0, -0.012, -0.14, Color(0.92, 0.9, 0.8), MB.NET, Vector3(0.7, 1.0, 1.25), 7, 4)
				b.pattern(fine, 2.2)
				for k in 5:
					b.sph(0.01, 0.032 * sin(k * 2.0), -0.05, -0.19 + k * 0.025, Color(0.36, 0.34, 0.32), MB.IRON, Vector3.ONE, 4, 3)
			else:
				b.tube(PackedVector3Array([Vector3(0, -0.028 - sag, -0.3), Vector3(0, -sag * 0.3, -0.14), Vector3(0, 0.0, 0.0), Vector3(0, -sag * 0.3, 0.14), Vector3(0, -0.028 - sag, 0.3)]), 0.0105, CANE.darkened(0.1), MB.BAMBOO, 5)
			for s: float in [-1.0, 1.0]:
				var z := s * 0.285
				if HANGS.has(lk):
					_hang(b, Transform3D(Basis().scaled(Vector3.ONE * 0.86), Vector3(0, -0.03, z)), lk, size)
				else:
					for q in 3:
						var a := TAU * q / 3.0 + 0.5
						b.tube(PackedVector3Array([Vector3(0, -0.024 - sag, z), Vector3(cos(a) * 0.07, -0.175 - sag, z + sin(a) * 0.07)]), 0.003, WOOD, MB.ROPE, 3)
					_core(b, Transform3D(Basis(Vector3.UP, 0.4 * s).scaled(Vector3.ONE * 0.74), Vector3(0, -0.22 - sag, z)), lk, size)
		4, 5:
			_on_back(b, lk, size, w == 5)
		_:
			_on_shoulder(b, lk, size)
	b.pattern(0, 1.0 if lk in ["kain", "kain_celup", "kain_halus"] else FINE)   # (finer than that nobody sees the threads of folded cloth)
	b.reset()
	Props.lean = lean
	var m := b.build()
	_meshes[key] = m
	return m

## A basket on the back, in the frame of the back slot (the middle of the back, z forward): the Kadazan-Dusun wakid, a
## cone of split bamboo narrow at the foot and wide at the mouth, on a band over the brow and two cords under the arms;
## or (straps) the Iban carrying basket, a straight rattan cylinder on a foot, with two straps over the shoulders. The
## good heaps out of its mouth.
static func _on_back(b: MB, lk: String, size: int, straps: bool) -> void:
	var k := 0.9 + 0.1 * size
	var z := -0.058 - 0.01 * size
	var foot := -0.125
	var rim := 0.075 + 0.012 * size
	var cane := CANE if not straps else Color(0.66, 0.46, 0.26)
	var r0 := 0.04 if not straps else 0.07 * k
	var r1 := 0.092 * k if not straps else 0.078 * k
	b.base = Transform3D(Basis(), Vector3(0, foot, z))
	if straps:   # a wooden foot, the staves of rattan, three dark hoops
		b.cyl(r0 * 0.96, r0 * 0.9, 0.016, 0, 0.008, 0, WOOD, MB.WOOD, 9)
		b.lathe(PackedVector2Array([Vector2(r0, 0.016), Vector2(r1, (rim - foot) * 0.5), Vector2(r1, rim - foot), Vector2(r1 - 0.009, rim - foot)]), 0, 0, 0, cane, MB.WEAVE, 10)
		for q in 3:
			b.torus(lerpf(r0, r1, 0.3 + 0.35 * q) + 0.002, 0.005, 0, 0.03 + (rim - foot - 0.03) * q / 2.0, 0, Color(0.3, 0.19, 0.12), MB.ROPE, 10, 3)
	else:   # the cone: four ribs run up it, a hoop at the mouth
		b.lathe(PackedVector2Array([Vector2(r0 * 0.6, 0.0), Vector2(r0, 0.012), Vector2(lerpf(r0, r1, 0.62), (rim - foot) * 0.5), Vector2(r1, rim - foot), Vector2(r1 - 0.009, rim - foot)]), 0, 0, 0, cane, MB.WEAVE, 10)
		for q in 4:
			var a := TAU * q / 4.0 + 0.78
			b.tube(PackedVector3Array([Vector3(cos(a) * r0, 0.0, sin(a) * r0), Vector3(cos(a) * (r1 + 0.003), rim - foot, sin(a) * (r1 + 0.003))]), 0.0045, cane.darkened(0.3), MB.BAMBOO, 3)
		b.torus(r1 - 0.002, 0.007, 0, rim - foot, 0, cane.darkened(0.3), MB.ROPE, 10, 3)
	# what is in it, up to the brim and over
	_core(b, Transform3D(Basis().scaled(Vector3.ONE * (r1 - 0.012) / 0.1), Vector3(0, rim - 0.034 - (0.02 if lk == "padi_sheaf" else 0.0), z)), lk, 0 if lk == "padi" else size)
	b.base = Transform3D.IDENTITY
	var strap := Color(0.36, 0.24, 0.15) if straps else Color(0.84, 0.76, 0.58)
	if straps:   # over each shoulder and down the chest to the basket's foot, a band across the chest between them
		for s: float in [-1.0, 1.0]:
			b.tube(PackedVector3Array([Vector3(s * 0.05, rim - 0.03, z + r1 * 0.7), Vector3(s * 0.058, 0.092, 0.035), Vector3(s * 0.062, 0.07, 0.132), Vector3(s * 0.07, -0.01, 0.15), Vector3(s * 0.094, -0.07, 0.07), Vector3(s * 0.06, foot + 0.03, z + r0)]), 0.0065, strap, MB.LEATHER, 4)
		b.tube(PackedVector3Array([Vector3(-0.064, 0.03, 0.146), Vector3(0.064, 0.03, 0.146)]), 0.005, strap.lightened(0.15), MB.LEATHER, 3)
	else:   # the band of bark cloth from the basket's shoulders up over the crown to the brow
		b.tube(PackedVector3Array([Vector3(-0.07, rim - 0.05, z + 0.03), Vector3(-0.078, 0.2, 0.02), Vector3(-0.07, 0.262, 0.1), Vector3(0, 0.268, 0.135), Vector3(0.07, 0.262, 0.1), Vector3(0.078, 0.2, 0.02), Vector3(0.07, rim - 0.05, z + 0.03)]), 0.0085, strap, MB.COTTON, 4)
		for s: float in [-1.0, 1.0]:   # and a cord under each arm, to keep it from swinging
			b.tube(PackedVector3Array([Vector3(s * 0.06, foot + 0.05, z + r0 + 0.01), Vector3(s * 0.1, -0.03, 0.03), Vector3(s * 0.066, 0.033, 0.168)]), 0.004, strap.darkened(0.2), MB.ROPE, 3)

const HANGS := ["ikan", "venison", "fowl", "padi_sheaf"]

static func _ring_col(lk: String) -> Color:
	return [Color(0.78, 0.26, 0.2), Color(0.2, 0.45, 0.6), Color(0.86, 0.66, 0.2)][good(lk).length() % 3]

static func _on_shoulder(b: MB, lk: String, size: int) -> void:
	match lk:
		"kayu":   # logs along z over the right shoulder
			var l: Array = [[[0.0, 0.0, 0.3, 0.03]], [[0.0, 0.0, 0.36, 0.034], [0.034, 0.03, 0.3, 0.03]], [[0.0, 0.0, 0.38, 0.04], [0.04, 0.034, 0.34, 0.034], [-0.036, 0.04, 0.3, 0.028]]][size]
			for q: Array in l:
				var x: float = q[0]
				var y := 0.012 + float(q[1])
				var ln: float = q[2]
				var rr: float = q[3]
				b.tube(PackedVector3Array([Vector3(x, y, -ln), Vector3(x, y, ln - 0.06)]), rr, BARK, MB.WOOD, 7)
				for s: float in [-1.0, 1.0]:
					Props.end_grain(b, Vector3(x, y, -ln - 0.0015 if s < 0.0 else ln - 0.0585), Vector3(0, 0, s), rr * 0.96, Color(0.88, 0.7, 0.46), 2.0)
		"tarah":   # hewn beams along z over the right shoulder: square, pale, the ends cut clean; a pad of leaves under them
			var l: Array = [[[0.0, 0.0, 0.31]], [[-0.022, 0.0, 0.33], [0.03, 0.004, 0.3]], [[-0.022, 0.0, 0.34], [0.03, 0.004, 0.31], [0.004, 0.05, 0.29]]][size]
			var k := 0
			for q: Array in l:
				var ln: float = q[2]
				b.box(0.048, 0.046, ln * 2.0 - 0.05, float(q[0]), 0.006 + float(q[1]), -0.025, HEWN.darkened(0.07 * k), MB.WOOD)
				for z: float in [-ln - 0.001, ln - 0.049]:   # the end grain, a shade darker
					b.box(0.04, 0.038, 0.004, float(q[0]), 0.01 + float(q[1]), z, Color(0.78, 0.6, 0.38), MB.WOOD)
				k += 1
			b.torus(0.036 + 0.012 * size, 0.005, 0.004, 0.03, 0.17, CANE, MB.ROPE, 7, 3, Vector3(PI * 0.5, 0, 0))   # a turn of rattan keeps them together
			b.torus(0.036 + 0.012 * size, 0.005, 0.004, 0.03, -0.2, CANE, MB.ROPE, 7, 3, Vector3(PI * 0.5, 0, 0))
		"buluh":   # the tubes along the shoulder as a log lies there, the mouths forward and a little up, the hand on them
			var k := 0.94 + 0.06 * size
			b.base = Transform3D(Basis.from_euler(Vector3(PI * 0.5 - 0.1, 0, 0)).scaled_local(Vector3(k, k, k)), Vector3(0, 0.018, -0.07))
			AnimsHomeWater.tubes(b, 2 + mini(size, 1))
			b.reset()
		"kayu_split":   # a long faggot of split wood
			var n := 3 + size * 2
			for k in n:
				var a := TAU * k / n
				var rr := 0.026 + size * 0.006
				b.tube(PackedVector3Array([Vector3(cos(a) * rr, 0.03 + sin(a) * rr, -0.27 - 0.02 * (k % 3)), Vector3(cos(a) * rr, 0.03 + sin(a) * rr, 0.2 + 0.015 * (k % 2))]), 0.016, Color(0.86, 0.68, 0.44).darkened(0.08 * (k % 3)), MB.WOOD, 4)
			for z: float in [-0.16, 0.1]:
				b.torus(0.045 + size * 0.006, 0.006, 0, 0.03, z, CANE, MB.ROPE, 8, 3, Vector3(PI * 0.5, 0, 0))
		_:
			# a stick over the shoulder (the fisherman's rod, the hunter's spear), the load hanging behind
			var tip := 0.2
			var col := WOOD
			if lk == "ikan":
				tip = 0.34
				col = Color(0.74, 0.6, 0.3)
			b.tube(PackedVector3Array([Vector3(0, 0.014, -0.36), Vector3(0, 0.014, tip)]), 0.009, col, MB.BAMBOO if lk == "ikan" else MB.WOOD, 5, 0.006 if lk == "ikan" else -1.0)
			if lk == "venison" or lk == "fowl":   # the spear's head
				b.cyl(0.0, 0.014, 0.07, 0, 0.014, tip, Color(0.72, 0.74, 0.78), MB.GOLD, 4, Vector3(PI * 0.5, 0, 0))
			if lk == "ikan":   # the line wound round the rod, and the cast net folded over it
				var fine := b.mark()
				b.sph(0.05, 0, 0.0, -0.13, Color(0.9, 0.88, 0.78), MB.NET, Vector3(0.75, 0.9, 1.3), 7, 4)
				b.pattern(fine, 2.2)
				for k in 4:
					b.sph(0.011, 0.03 * sin(k * 2.0), -0.04, -0.17 + k * 0.03, Color(0.42, 0.4, 0.36), MB.IRON, Vector3.ONE, 4, 3)
			if HANGS.has(lk):
				_hang(b, Transform3D(Basis(), Vector3(0, 0.0, -0.3)), lk, size)
			else:
				for q in 3:
					var a := TAU * q / 3.0 + 0.5
					b.tube(PackedVector3Array([Vector3(0, 0.01, -0.3), Vector3(cos(a) * 0.076, -0.165, -0.3 + sin(a) * 0.076)]), 0.003, WOOD, MB.ROPE, 3)
				_core(b, Transform3D(Basis().scaled(Vector3.ONE * 0.8), Vector3(0, -0.215, -0.3)), lk, size)

static func _at(b: MB, o: Transform3D, pos: Vector3, rot := Vector3.ZERO, sc := Vector3.ONE) -> void:
	b.base = o * Transform3D(Basis.from_euler(rot).scaled_local(sc), pos)

## One fish, nose toward +z of its frame, about 0.13 long.
static func _fish(b: MB, o: Transform3D, pos: Vector3, rot: Vector3, k := 1.0, tint := 0) -> void:
	_at(b, o, pos, rot, Vector3(k, k, k))
	var c: Color = [SILVER, Color(0.9, 0.78, 0.62), Color(0.72, 0.84, 0.86)][tint % 3]
	var from := b.mark()
	b.sph(0.03, 0, 0, 0, c, MB.SCALE, Vector3(0.5, 0.9, 2.1), 7, 5)
	Coat.lay(b, from, 3.5)
	from = b.mark()
	b.sph(0.026, 0, 0.012, -0.002, Color(0.3, 0.42, 0.56), MB.SCALE, Vector3(0.42, 0.5, 2.0), 6, 3)
	Coat.lay(b, from, 3.5)
	_at(b, o, pos, rot, Vector3(k * 0.25, k, k))
	b.cyl(0.036, 0.006, 0.05, 0, 0, -0.052, Color(0.42, 0.54, 0.66), MB.HAIR, 5, Vector3(-PI * 0.5, 0, 0))
	b.sph(0.006, 0.05, 0.008, 0.04, Color(0.08, 0.08, 0.1), MB.COL, Vector3(1, 1, 1), 4, 3)
	b.sph(0.006, -0.05, 0.008, 0.04, Color(0.08, 0.08, 0.1), MB.COL, Vector3(1, 1, 1), 4, 3)

## A round basket standing on y = 0.
static func _basket(b: MB, r0: float, r1: float, h: float, col: Color) -> void:
	b.lathe(PackedVector2Array([Vector2(r0, 0.0), Vector2(r1 * 0.9, h * 0.45), Vector2(r1, h), Vector2(r1 - 0.01, h)]), 0, 0, 0, col, MB.WEAVE, 10)
	b.torus(r1 - 0.003, 0.007, 0, h, 0, col.darkened(0.28), MB.ROPE, 10, 3)

## A piece of banana leaf to lay things on.
static func _banana_leaf(b: MB) -> void:
	b.frond(0.232, 0.195, 0.012, -0.116, 0.008, 0, PI * 0.5, 0.0, LEAFC, LEAFC.lightened(0.12), true, 0.06)

static func _tray(b: MB, r: float, col: Color, mat := MB.WEAVE) -> void:
	b.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(r * 0.85, 0.0), Vector2(r, 0.016), Vector2(r - 0.008, 0.02), Vector2(r * 0.8, 0.008), Vector2(0.0, 0.008)]), 0, 0, 0, col, mat, 11)

static func _sack(b: MB, r: float, h: float, col: Color, fill: Color, fmat := MB.EARTH) -> void:
	var fine := b.mark()
	b.lathe(PackedVector2Array([Vector2(r * 0.7, 0.0), Vector2(r, h * 0.3), Vector2(r * 0.96, h * 0.7), Vector2(r * 0.8, h), Vector2(r * 0.88, h + 0.012), Vector2(r * 0.74, h + 0.004)]), 0, 0, 0, col, MB.SACK, 9)
	b.pattern(fine, 1.5)
	b.sph(r * 0.8, 0, h - 0.004, 0, fill, fmat, Vector3(1, 0.42, 1), 8, 4)

## The good itself, standing on y = 0 of the frame `o`, within a hand's breadth (0.1) of its middle.
static func _core(b: MB, o: Transform3D, lk: String, s: int) -> void:
	b.base = o
	match lk:
		"padi":
			if s == 0:   # a winnowing tray of grain
				_tray(b, 0.1, CANE)
				b.sph(0.078, 0, 0.012, 0, GRAIN, MB.EARTH, Vector3(1, 0.4, 1), 9, 4)
			else:   # a sack rolled open, heaped
				_sack(b, 0.082 + 0.012 * s, 0.085 + 0.022 * s, SACK, GRAIN, MB.EARTH)
				b.torus(0.07 + 0.012 * s, 0.009, 0, 0.082 + 0.022 * s, 0, SACK.lightened(0.12), MB.SACK, 9, 4)
				if s == 2:
					_at(b, o, Vector3(0.0, 0.0, 0.085), Vector3(0.5, 0, 0))
					_sack(b, 0.05, 0.07, SACK.darkened(0.08), GRAIN, MB.EARTH)
		"padi_sheaf":
			_tray(b, 0.1, CANE.darkened(0.15))
			for k in s + 1:
				_sheaf(b, o, Vector3(-0.02, 0.05 + 0.012 * (k % 2), (k - s * 0.5) * 0.056), Vector3(0, 0.0, 0.12 * (k - 1)), 0.3)
		"ikan":
			_basket(b, 0.06, 0.1, 0.05, CANE)
			b.sph(0.085, 0, 0.045, 0, SILVER.darkened(0.12), MB.SCALE, Vector3(1, 0.3, 1), 8, 3)
			var n := 4 + s
			for k in n:
				var a := TAU * k / n + 0.3
				_fish(b, o, Vector3(cos(a) * 0.045, 0.066 + 0.008 * (k % 2), sin(a) * 0.045), Vector3(0.28 if k % 2 == 0 else -0.5, PI * 0.5 - a + (PI if k % 2 == 1 else 0.0), 0), 0.82 + 0.06 * s, k)
		"daging":   # cut meat on a banana leaf
			_banana_leaf(b)
			var n := 2 + s * 2
			for k in n:
				var a := TAU * k / n + 0.4
				var q := 0.046 if n > 2 else 0.036
				_at(b, o, Vector3(cos(a) * q, 0.012 + 0.03 * (k / 4), sin(a) * q), Vector3(0, a, 0.2))
				b.sph(0.034, 0, 0.02, 0, MEAT.darkened(0.1 * (k % 2)), MB.PEEL, Vector3(1.15, 0.72, 0.85), 6, 4)
				b.box(0.07, 0.006, 0.014, 0, 0.038, 0.0, Color(0.97, 0.9, 0.84), MB.PEEL)
			_at(b, o, Vector3(0, 0.03 + 0.012 * s, 0), Vector3(0, 0.6, 0))   # a joint on the bone
			b.sph(0.036, 0.0, 0.03, 0, MEAT.lightened(0.06), MB.PEEL, Vector3(1.3, 0.8, 0.9), 6, 4)
			b.tube(PackedVector3Array([Vector3(0.03, 0.035, 0), Vector3(0.085, 0.05, 0)]), 0.009, Color(0.98, 0.95, 0.88), MB.WOOD, 5)
			b.sph(0.014, 0.088, 0.051, 0, Color(0.98, 0.95, 0.88), MB.WOOD, Vector3.ONE, 5, 3)
		"venison":
			_banana_leaf(b)
			for k in s + 1:
				_haunch(b, o * Transform3D(Basis.from_euler(Vector3(0, 0.5 * (k - s * 0.5), PI * 0.5)), Vector3(-0.07, 0.04 + 0.03 * (k % 2), (k - s * 0.5) * 0.05)))
		"fowl":
			_basket(b, 0.07, 0.1, 0.03, CANE)
			for k in s + 1:
				_cock(b, o * Transform3D(Basis.from_euler(Vector3(0, PI + (k - 1) * 0.5, PI * 0.5)), Vector3(-0.06 + 0.03 * k, 0.05 + 0.025 * k, 0.02 + (k - s * 0.5) * 0.04)))
		"ayam":   # hens sitting in a basket, their eggs before them
			_basket(b, 0.07, 0.1, 0.045, CANE.darkened(0.1))
			b.sph(0.088, 0, 0.04, 0, Color(0.9, 0.78, 0.42), MB.THATCH, Vector3(1, 0.25, 1), 8, 3)
			var n := 1 + s
			for k in n:
				var a := TAU * k / maxf(n, 2.0) + 2.0
				var q := 0.0 if n == 1 else 0.046
				_hen(b, o * Transform3D(Basis(Vector3.UP, -a + PI * 0.5), Vector3(cos(a) * q, 0.05, sin(a) * q - 0.012)), k)
			b.base = o
			for k in 3 + s:
				b.sph(0.014, -0.036 + k * 0.024, 0.06, 0.07 - absf(k - 1.5) * 0.008, Color(0.98, 0.94, 0.84), MB.PEEL, Vector3(1, 1.25, 1), 5, 4)
		"kayu":   # short logs in their bark
			for k in s + 1:
				var y := 0.034 + (0.058 if k == 2 else 0.0)
				var z := 0.0 if s == 0 or k == 2 else (k - 0.5) * 0.07
				var rr := 0.036 - 0.004 * k
				b.tube(PackedVector3Array([Vector3(-0.11, y, z), Vector3(0.11, y, z)]), rr, BARK.lightened(0.05 * k), MB.WOOD, 7)
				for sx: float in [-1.0, 1.0]:
					Props.end_grain(b, Vector3(sx * 0.1115, y, z), Vector3(sx, 0, 0), rr * 0.96, Color(0.88, 0.7, 0.46), 2.0)
		"tarah":   # short hewn billets, squared, laid crosswise
			for k in s + 2:
				var up := k / 2
				var z := (k % 2 - 0.5) * 0.062 if up % 2 == 0 else 0.0
				var x := 0.0 if up % 2 == 0 else (k % 2 - 0.5) * 0.09
				if up % 2 == 0:
					b.box(0.2, 0.046, 0.05, x, 0.004 + up * 0.048, z, HEWN.darkened(0.06 * (k % 3)), MB.WOOD)
				else:
					b.box(0.05, 0.046, 0.15, x, 0.004 + up * 0.048, z, HEWN.darkened(0.06 * (k % 3)), MB.WOOD)
		"arang":   # a dark basket heaped with charcoal: black lumps, a few sticks that kept their shape
			_basket(b, 0.062, 0.098, 0.05 + 0.006 * s, Color(0.5, 0.36, 0.22))
			b.sph(0.086, 0, 0.042 + 0.006 * s, 0, COAL, MB.EARTH, Vector3(1, 0.5 + 0.12 * s, 1), 8, 4)
			var n := 6 + s * 3
			for k in n:
				var a := k * 2.4
				var q := 0.02 + 0.045 * float(k % 3) / 2.0
				var y := 0.07 + 0.012 * s + 0.02 * (1.0 - float(k % 3) / 2.0) * (1.0 + 0.5 * s)
				b.box(0.03, 0.022, 0.026, cos(a) * q, y, sin(a) * q, COAL.lightened(0.05 + 0.04 * (k % 3)), MB.WOOD, Vector3(0.3 * k, a, 0.2))
			for k in 2 + s:
				_at(b, o, Vector3(-0.03 + k * 0.03, 0.085 + 0.014 * s, 0.01 - 0.02 * (k % 2)), Vector3(0.25, 0.8 + k * 1.1, 0.2))
				b.cyl(0.011, 0.012, 0.085, 0, 0, 0, COAL.lightened(0.1), MB.WOOD, 5, Vector3(PI * 0.5, 0, 0))
				b.cyl(0.0105, 0.0105, 0.004, 0, 0.0, 0.0425, Color(0.42, 0.4, 0.42), MB.WOOD, 5, Vector3(PI * 0.5, 0, 0))   # the grey ring of the end grain
			b.base = o
		"serat":   # hanks of pale fibre, tied round the middle, the ends loose
			ModelsCloth.fibre(b, o, 2 + s, 5)
			b.base = o
		"hanks":   # bright cotton thread off the ship, in twisted hanks
			ModelsCloth.hanks(b, o, 3 + s)
			b.base = o
		"kain":   # plain cloth, folded and stacked
			ModelsCloth.folded(b, o, 2 + s, false)
			b.base = o
		"kain_celup":   # the same in blue, red and brown
			ModelsCloth.folded(b, o, 2 + s, true)
			b.base = o
		"kain_halus":   # one bolt of fine cloth: a thick bright roll, an end of it falling open
			ModelsStall.fold(b, o, 2, 0, 0.2)
			b.base = o
			b.cyl(0.034, 0.034, 0.2, -0.1, 0.071, -0.006, ModelsStall.FINE[0], MB.SILK, 12, Vector3(0, 0, -PI * 0.5), 0.1)
			for x: float in [-0.084, -0.07, 0.062, 0.076]:
				b.cyl(0.0347, 0.0347, 0.007, x, 0.071, -0.006, ModelsStall.FINE2[0], MB.SILK, 12, Vector3(0, 0, -PI * 0.5), 0.0)
		"kayu_split":   # split firewood lashed with rattan
			var n := 4 + s * 2
			var rr := 0.03 + s * 0.008
			for k in n:
				var a := TAU * k / n
				var ln := 0.112 + 0.008 * (k % 3)
				b.tube(PackedVector3Array([Vector3(-ln, 0.05 + cos(a) * rr, sin(a) * rr), Vector3(ln, 0.05 + cos(a) * rr, sin(a) * rr)]), 0.019, Color(0.9, 0.72, 0.46).darkened(0.1 * (k % 3)), MB.WOOD, 4)
			b.tube(PackedVector3Array([Vector3(-0.11, 0.05, 0), Vector3(0.11, 0.05, 0)]), 0.018, Color(0.8, 0.6, 0.36), MB.WOOD, 4)
			for sx: float in [-1.0, 1.0]:
				b.torus(rr + 0.021, 0.006, sx * 0.06, 0.05, 0, CANE, MB.ROPE, 8, 3, Vector3(0, 0, PI * 0.5))
		"rempah":   # nutmeg, cloves and mace in a dark basket, cinnamon quills, a string of pepper
			_basket(b, 0.065, 0.1, 0.04, Color(0.46, 0.3, 0.2))
			var heaps: Array = [Color(0.56, 0.36, 0.2), Color(0.2, 0.12, 0.1), Color(0.86, 0.3, 0.12)]
			for k in 3:
				var a := TAU * k / 3.0 + 0.5
				b.sph(0.046 + 0.006 * s, cos(a) * 0.044, 0.036, sin(a) * 0.044, heaps[k], MB.EARTH, Vector3(1, 0.62 + 0.14 * s, 1), 7, 4)
			for k in 3 + s:   # nutmegs
				var a := 0.5 + TAU / 3.0 * 0.0 + k * 1.3
				b.sph(0.013, cos(0.5) * 0.044 + cos(a) * 0.022, 0.066 + 0.008 * s, sin(0.5) * 0.044 + sin(a) * 0.022, Color(0.66, 0.44, 0.24), MB.PEEL, Vector3.ONE, 5, 3)
			for k in 2 + s:   # cinnamon
				_at(b, o, Vector3(-0.02 + k * 0.02, 0.05, -0.02 + 0.012 * k), Vector3(0.35, k * 0.9, 0.3 - 0.25 * k))
				b.cyl(0.008, 0.008, 0.1, 0, 0, 0, Color(0.7, 0.42, 0.22), MB.WOOD, 5)
			b.base = o
			for k in 6:   # green pepper on its string, over the rim
				var a := -0.8 + k * 0.3
				b.sph(0.0095, cos(a) * 0.104, 0.042 - 0.012 * absf(k - 2.5) * 0.6, sin(a) * 0.104 + 0.004, Color(0.36, 0.6, 0.2) if k % 3 != 0 else Color(0.76, 0.2, 0.12), MB.PEEL, Vector3.ONE, 4, 3)
		"cili":   # a heap of red chillies, green stalks
			_tray(b, 0.1, CANE.lightened(0.08), MB.PANDAN)
			b.sph(0.07, 0, 0.012, 0, RED.darkened(0.12), MB.PEEL, Vector3(1, 0.4 + 0.12 * s, 1), 7, 4)
			var n := 9 + s * 4
			for k in n:
				var a := k * 2.4
				var q := 0.018 + 0.05 * float(k % 4) / 3.0
				var y := 0.03 + 0.026 * (1.0 - float(k % 4) / 3.0) * (1.0 + 0.4 * s)
				_at(b, o, Vector3(cos(a) * q, y, sin(a) * q), Vector3(PI * 0.5 - 0.25, -a + PI * 0.5 + 0.5 * sin(k * 1.7), 0))
				b.cyl(0.004, 0.012, 0.062, 0, -0.01, 0, RED.lightened(0.06 * (k % 3)), MB.PEEL, 5)
				b.cyl(0.012, 0.007, 0.01, 0, -0.019, 0, Color(0.26, 0.6, 0.2), MB.PEEL, 5)
				b.cyl(0.003, 0.003, 0.02, 0, -0.038, 0, Color(0.26, 0.6, 0.2), MB.PEEL, 3)
		"timah":   # ingots on a board
			b.box(0.2, 0.014, 0.15, 0, 0, 0, WOOD, MB.WOOD)
			var rows: Array = [[2], [3, 2], [3, 3, 2]][s]
			for q in rows.size():
				var n: int = rows[q]
				for k in n:
					_at(b, o, Vector3((k - (n - 1) * 0.5) * 0.062, 0.014 + q * 0.03, 0.0), Vector3(0, PI * 0.5 * (q % 2), 0))
					b.extrude(PackedVector2Array([Vector2(-0.028, 0), Vector2(0.028, 0), Vector2(0.021, 0.028), Vector2(-0.021, 0.028)]), 0.11 if q % 2 == 0 else 0.1, 0, 0, 0, Color(0.78, 0.81, 0.86), MB.GOLD)
		"timah_ikat":   # blocks from the Smelting House: plain tapered squares, ten to a bundle, bound with rattan, on a woven tray
			b.box(0.2, 0.014, 0.15, 0, 0, 0, CANE.darkened(0.06), MB.WEAVE)
			b.box(0.21, 0.008, 0.16, 0, 0, 0, CANE.darkened(0.3), MB.WEAVE)
			var n := [1, 2, 3][s] as int
			for q in n:
				var bx := (q - (n - 1) * 0.5) * 0.086 if q < 2 else 0.0
				var by := 0.014 if q < 2 else 0.076
				for k in 10:   # two columns of five
					var col := k % 2
					var row := k / 2
					_at(b, o, Vector3(bx, by + row * 0.0118, (col - 0.5) * 0.058), Vector3(0, 0.06 * sin(k * 1.9), 0))
					b.extrude(PackedVector2Array([Vector2(-0.026, 0), Vector2(0.026, 0), Vector2(0.021, 0.011), Vector2(-0.021, 0.011)]), 0.05, 0, 0, 0, TIN.darkened(0.1 + 0.05 * (k % 3)), MB.GOLD)
				_at(b, o, Vector3(bx, by, 0.0))
				for z: float in [-0.03, 0.03]:   # two turns of rattan round each column, and one round the lot
					b.box(0.062, 0.064, 0.006, 0, -0.002, z, CANE, MB.ROPE)
				b.box(0.008, 0.066, 0.118, 0, -0.003, 0, CANE.darkened(0.12), MB.ROPE)
			b.base = o
		"bijih":   # a carrying basket of mengkuang leaf heaped with dark ore
			_basket(b, 0.065, 0.1, 0.056 + 0.006 * s, Color(0.66, 0.62, 0.36))
			b.sph(0.088, 0, 0.049 + 0.006 * s, 0, ORE, MB.EARTH, Vector3(1, 0.42 + 0.1 * s, 1), 8, 4)
			var n := 7 + s * 3
			for k in n:
				var a := k * 2.4
				var q := 0.018 + 0.05 * float(k % 3) / 2.0
				var y := 0.066 + 0.009 * s + 0.018 * (1.0 - float(k % 3) / 2.0) * (1.0 + 0.5 * s)
				b.sph(0.017 + 0.004 * (k % 2), cos(a) * q, y, sin(a) * q, ORE.lightened(0.06 * (k % 3)), MB.CRAG, Vector3(1.1, 0.8, 1.0), 5, 3, 0.3, k)
			for k in 3 + s:   # the glint of the tin in it
				var a := 0.9 + k * 1.7
				b.sph(0.0075, cos(a) * 0.04, 0.088 + 0.012 * s, sin(a) * 0.04, Color(0.93, 0.95, 1.0), MB.GOLD, Vector3.ONE, 4, 3)
			b.base = o
		"emas":   # a small open chest, coins to the brim
			var k := 0.86 + 0.12 * s
			_at(b, o, Vector3.ZERO, Vector3.ZERO, Vector3(k, k, k))
			b.box(0.18, 0.085, 0.13, 0, 0, 0, Color(0.42, 0.24, 0.14), MB.WOOD)
			for sx: float in [-1.0, 0.0, 1.0]:
				b.box(0.022, 0.09, 0.136, sx * 0.075, 0, 0, Color(0.95, 0.76, 0.26), MB.GOLD)
			b.sph(0.08, 0, 0.082, 0, Color(1.0, 0.82, 0.24), MB.GOLD, Vector3(1.0, 0.36, 0.7), 8, 4)
			for q in 5 + s * 2:
				var a := q * 2.3
				b.cyl(0.016, 0.016, 0.005, cos(a) * 0.05, 0.1 + 0.004 * (q % 3), sin(a) * 0.03, Color(1.0, 0.86, 0.3), MB.GOLD, 6, Vector3(0.5 * sin(a), 0, 0.5 * cos(a)))
			for sz: float in [-1.0, 1.0]:   # the rim, iron-bound
				b.box(0.186, 0.012, 0.012, 0, 0.082, sz * 0.064, Color(0.95, 0.76, 0.26), MB.GOLD)
		"makanan":   # a tray under a woven food cover, leaf packets beside it, steaming
			_tray(b, 0.1, Color(0.62, 0.42, 0.24), MB.WOOD)
			var cols: Array = [Color(0.86, 0.2, 0.16), Color(0.96, 0.8, 0.3), Color(0.2, 0.56, 0.3), Color(0.96, 0.8, 0.3), Color(0.86, 0.2, 0.16)]
			var rr := 0.066 + 0.008 * s
			for k in 5:
				var t0 := k / 5.0
				var t1 := (k + 1) / 5.0
				b.lathe(PackedVector2Array([Vector2(rr * cos(t0 * 1.45), 0.016 + rr * 1.05 * sin(t0 * 1.45)), Vector2(rr * cos(t1 * 1.45), 0.016 + rr * 1.05 * sin(t1 * 1.45))]), 0, 0, -0.012, cols[k], MB.WEAVE, 9)
			b.sph(0.012, 0, 0.022 + rr * 1.05, -0.012, Color(0.86, 0.2, 0.16), MB.COL, Vector3.ONE, 5, 3)
			for k in 2 + s:   # nasi bungkus
				var a := 0.9 + k * 0.62
				b.cyl(0.002, 0.03, 0.045, cos(a) * 0.074, 0.014, sin(a) * 0.074 + 0.004, LEAFC.lightened(0.1 * (k % 2)), MB.LEAF, 4, Vector3(0, a, 0))
			b.smoke(0, 0.026 + rr * 1.05, -0.012, Smoke.STEAM, 0.34, 0.9)
		"tuak":   # a stoneware jar of rice wine, stoppered with cloth
			b.torus(0.088, 0.013, 0, 0.013, 0, CANE.darkened(0.15), MB.WEAVE, 9, 4)   # on its ring of rattan
			_jar(b, o, Vector3.ZERO, 0.86 + 0.12 * s, Color(0.42, 0.26, 0.16), true)
			if s == 2:
				_jar(b, o, Vector3(0.062, 0, 0.07), 0.5, Color(0.5, 0.32, 0.2), true)
		"air":   # a clay pot, brim full
			var k := 0.84 + 0.12 * s
			b.torus(0.088, 0.013, 0, 0.013, 0, CANE.darkened(0.15), MB.WEAVE, 9, 4)
			_at(b, o, Vector3.ZERO, Vector3.ZERO, Vector3(k, k, k))
			b.lathe(PackedVector2Array([Vector2(0.05, 0.0), Vector2(0.1, 0.05), Vector2(0.106, 0.1), Vector2(0.07, 0.15), Vector2(0.084, 0.176), Vector2(0.076, 0.176)]), 0, 0, 0, CLAY, MB.CLAY, 10)
			b.cyl(0.076, 0.076, 0.006, 0, 0.166, 0, Color(0.36, 0.7, 0.86), MB.GLAZE, 9)
			b.sph(0.02, 0.03, 0.172, 0.01, Color(0.86, 0.95, 1.0), MB.GLAZE, Vector3(1, 0.3, 1), 5, 3)
			b.torus(0.105, 0.006, 0, 0.09, 0, CLAY.lightened(0.25), MB.CLAY, 10, 3)
		"buyung":   # a household's water pot (nearly the same empty or full: it has a narrow neck)
			var k := 0.92 + 0.07 * s
			_at(b, o, Vector3.ZERO, Vector3.ZERO, Vector3(k, k, k))
			AnimsHomeWater.pot(b)
		"buluh":   # bamboo water tubes, lying across
			var k := 0.94 + 0.06 * s
			_at(b, o, Vector3(-0.5 * AnimsHomeWater.TUBE_L * k, 0.046, 0), Vector3(0, 0, -PI * 0.5), Vector3(k, k, k))
			AnimsHomeWater.tubes(b, 2 + mini(s, 1))
		"keris":   # blades on songket
			b.box(0.21, 0.014, 0.15, 0, 0, 0, WOOD, MB.WOOD)
			b.box(0.19, 0.022, 0.13, 0, 0.012, 0, Color(0.7, 0.14, 0.2), MB.SONGKET)
			for k in s + 1:
				var z := (k - s * 0.5) * 0.042
				for q in 5:   # the waves of the blade
					b.box(0.03, 0.008, 0.014, -0.05 + q * 0.027, 0.036, z + (0.007 if q % 2 == 0 else -0.007), Color(0.78, 0.8, 0.84), MB.GOLD, Vector3(0, 0.5 if q % 2 == 0 else -0.5, 0))
				b.box(0.016, 0.014, 0.04, -0.068, 0.034, z, Color(0.95, 0.76, 0.26), MB.GOLD)
				b.box(0.036, 0.02, 0.022, -0.09, 0.034, z + 0.006, Color(0.36, 0.2, 0.1), MB.WOOD, Vector3(0, 0.5, 0))
		"baju_kulit":   # a cuirass, its padding inside, a round shield leaning on it, on a big load two, one over the other
			ModelsArmour.cuirass(b, 1, true)
			if s > 0:
				_at(b, o, Vector3(0.05, 0.085, 0.084), Vector3(-0.25, 0.3, 0))
				ModelsArmour.shield(b, 0.074, true)
			if s > 1:
				_at(b, o, Vector3(-0.004, 0.076, 0.108), Vector3(-0.25, 0.12, 0))
				ModelsArmour.shield(b, 0.074, true)
		"ubat":   # roots and leaves in a cloth, a little jar
			var k := 0.94 + 0.07 * s
			_at(b, o, Vector3.ZERO, Vector3.ZERO, Vector3(k, k, k))
			b.lathe(PackedVector2Array([Vector2(0.05, 0.0), Vector2(0.1, 0.02), Vector2(0.1, 0.06), Vector2(0.088, 0.066)]), 0, 0, 0, Color(0.95, 0.93, 0.86), MB.COTTON, 8)
			for q in 4:   # the corners of the cloth
				var a := TAU * q / 4.0 + 0.78
				b.cyl(0.0, 0.02, 0.04, cos(a) * 0.092, 0.05, sin(a) * 0.092, Color(0.95, 0.93, 0.86), MB.COTTON, 4, Vector3(0.5 * sin(a), 0, -0.5 * cos(a)))
			for q in 3 + s:   # ginseng and ginger
				var a := q * 1.7 + 0.3
				b.tube(PackedVector3Array([Vector3(cos(a) * 0.05, 0.05, sin(a) * 0.05), Vector3(cos(a) * 0.02, 0.078, sin(a) * 0.02), Vector3(-cos(a) * 0.03, 0.07, -sin(a) * 0.03)]), 0.013, Color(0.84, 0.66, 0.4), MB.CLAY, 5, 0.005)
			for q in 4 + s:
				var a := q * 1.37
				b.frond(0.09, 0.04, 0.3, cos(a) * 0.03, 0.06, sin(a) * 0.03 - 0.02, a, 0.9, Color(0.24, 0.56, 0.24), Color(0.5, 0.74, 0.3), true)
			b.lathe(PackedVector2Array([Vector2(0.018, 0.0), Vector2(0.03, 0.02), Vector2(0.026, 0.05), Vector2(0.014, 0.06), Vector2(0.018, 0.068)]), 0.05, 0.05, 0.05, Color(0.3, 0.5, 0.8), MB.GLAZE, 7)
			b.sph(0.014, 0.05, 0.12, 0.05, Color(0.8, 0.2, 0.16), MB.COTTON, Vector3(1, 0.7, 1), 5, 3)
		_:
			_basket(b, 0.06, 0.1, 0.05, CANE)
			b.sph(0.085, 0, 0.045, 0, Color(0.9, 0.8, 0.5), MB.EARTH, Vector3(1, 0.5, 1), 8, 4)
	b.base = Transform3D.IDENTITY

static func _jar(b: MB, o: Transform3D, pos: Vector3, k: float, col: Color, stopper: bool) -> void:
	_at(b, o, pos, Vector3.ZERO, Vector3(k, k, k))
	b.lathe(PackedVector2Array([Vector2(0.05, 0.0), Vector2(0.092, 0.05), Vector2(0.098, 0.1), Vector2(0.06, 0.158), Vector2(0.042, 0.178), Vector2(0.052, 0.19)]), 0, 0, 0, col, MB.GLAZE, 9)
	b.lathe(PackedVector2Array([Vector2(0.094, 0.07), Vector2(0.1, 0.085), Vector2(0.095, 0.1)]), 0, 0, 0, Color(0.86, 0.72, 0.42), MB.GLAZE, 9)
	if stopper:
		b.sph(0.05, 0, 0.195, 0, Color(0.95, 0.9, 0.76), MB.COTTON, Vector3(1, 0.62, 1), 7, 4)
		b.torus(0.046, 0.006, 0, 0.18, 0, Color(0.8, 0.2, 0.16), MB.ROPE, 8, 3)

## A tied sheaf of padi lying along x: cut straw at -x, the heavy ears fanning out and drooping at +x.
static func _sheaf(b: MB, o: Transform3D, pos: Vector3, rot: Vector3, droop := 1.0) -> void:
	_at(b, o, pos, rot)
	var straw := Color(0.9, 0.8, 0.5)
	b.tube(PackedVector3Array([Vector3(-0.11, 0, 0), Vector3(0.0, 0, 0), Vector3(0.04, 0, 0)]), 0.017, straw, MB.THATCH, 5, 0.026)
	b.torus(0.021, 0.006, -0.02, 0, 0, Color(0.5, 0.3, 0.16), MB.ROPE, 6, 3, Vector3(0, 0, PI * 0.5))
	var ears := b.mark()   # the husks lap over one another like feathers, their points toward the end of the ear
	for k in 7:
		var a := TAU * k / 7.0
		var y := cos(a) * 0.034
		var z := sin(a) * 0.04
		b.tube(PackedVector3Array([Vector3(0.03, y * 0.5, z * 0.5), Vector3(0.08, y, z), Vector3(0.125, y - 0.022 * droop, z * 1.25), Vector3(0.15, y - 0.05 * droop, z * 1.35)]), 0.0085, GRAIN if k % 2 == 0 else Color(0.9, 0.66, 0.16), MB.FEATHER, 3, 0.006)
	b.tube(PackedVector3Array([Vector3(0.03, 0, 0), Vector3(0.09, 0.0, 0), Vector3(0.14, -0.03 * droop, 0)]), 0.012, GRAIN, MB.FEATHER, 4, 0.006)
	b.pattern(ears, 2.0, false, true)

## A deer's hind leg: the hoof at the origin, the thigh along -y, the cut red.
static func _haunch(b: MB, o: Transform3D) -> void:
	b.base = o
	var fur := Color(0.64, 0.42, 0.22)
	b.cyl(0.011, 0.014, 0.022, 0, -0.02, 0, Color(0.14, 0.1, 0.08), MB.LEATHER, 5)
	b.tube(PackedVector3Array([Vector3(0, -0.02, 0), Vector3(0.004, -0.085, 0), Vector3(-0.004, -0.12, 0)]), 0.01, fur.lightened(0.1), MB.FUR, 5, 0.016)
	b.sph(0.042, -0.006, -0.16, 0, fur, MB.FUR, Vector3(0.9, 1.3, 0.72), 7, 5)
	b.sph(0.034, -0.008, -0.2, 0, MEAT, MB.PEEL, Vector3(1.0, 0.5, 0.8), 6, 3)
	b.sph(0.012, -0.008, -0.214, 0, Color(0.98, 0.95, 0.88), MB.PEEL, Vector3(1, 0.5, 1), 5, 3)
	b.sph(0.016, 0.0, -0.13, -0.026, Color(0.96, 0.94, 0.9), MB.FUR, Vector3(1, 1.4, 0.5), 5, 3)   # the white of the rump

## A jungle cock hung by the feet: feet at the origin, the head down.
static func _cock(b: MB, o: Transform3D) -> void:
	b.base = o
	b.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0, -0.04, 0)]), 0.005, Color(0.86, 0.7, 0.3), MB.COL, 4)
	var from := b.mark()
	b.sph(0.034, 0, -0.075, 0, Color(0.72, 0.3, 0.1), MB.FEATHER, Vector3(0.85, 1.3, 1.0), 6, 4)
	Coat.lay(b, from, 3.5, Vector3.DOWN)
	from = b.mark()
	b.sph(0.02, 0, -0.118, 0.012, Color(0.95, 0.66, 0.16), MB.FEATHER, Vector3(0.9, 1.3, 0.9), 5, 3)
	Coat.lay(b, from, 3.5, Vector3.DOWN)
	from = b.mark()
	b.sph(0.014, 0, -0.146, 0.018, Color(0.86, 0.3, 0.1), MB.FEATHER, Vector3.ONE, 5, 3)
	Coat.lay(b, from, 3.5, Vector3.DOWN)
	b.sph(0.009, 0, -0.158, 0.03, RED, MB.COL, Vector3(0.5, 1.2, 1.3), 4, 3)
	for k in 3:   # tail feathers, falling outward
		b.tube(PackedVector3Array([Vector3(0, -0.05, -0.024), Vector3((k - 1) * 0.016, -0.03, -0.06), Vector3((k - 1) * 0.03, -0.07, -0.085)]), 0.008, Color(0.1, 0.3, 0.26) if k != 1 else Color(0.12, 0.16, 0.3), MB.FEATHER, 4, 0.003)

## A hen sitting, looking toward +z.
static func _hen(b: MB, o: Transform3D, k: int) -> void:
	b.base = o
	var c: Color = [Color(0.96, 0.94, 0.88), Color(0.72, 0.42, 0.2), Color(0.3, 0.26, 0.24)][k % 3]
	var from := b.mark()
	b.sph(0.04, 0, 0.012, 0, c, MB.FEATHER, Vector3(0.85, 0.8, 1.15), 6, 4)
	Coat.lay(b, from, 3.5)
	from = b.mark()
	b.sph(0.022, 0, 0.046, 0.034, c, MB.FEATHER, Vector3.ONE, 5, 4)
	Coat.lay(b, from, 3.5)
	b.cyl(0.0, 0.007, 0.016, 0, 0.044, 0.054, Color(0.96, 0.74, 0.2), MB.COL, 4, Vector3(PI * 0.5, 0, 0))
	b.sph(0.009, 0, 0.068, 0.034, RED, MB.COL, Vector3(0.5, 1.0, 1.4), 4, 3)
	b.cyl(0.004, 0.024, 0.04, 0, 0.022, -0.046, c.darkened(0.15), MB.FEATHER, 4, Vector3(-0.9, 0, 0))

## What hangs from the end of a pole or stick, its top at the origin: a string of fish, haunches, cocks, sheaves.
static func _hang(b: MB, o: Transform3D, lk: String, s: int) -> void:
	b.base = o
	match lk:
		"ikan":   # a rattan loop through the gills
			b.torus(0.03, 0.004, 0, -0.03, 0, CANE.darkened(0.2), MB.ROPE, 8, 3, Vector3(0, PI * 0.5, 0))
			var n := 2 + s
			for k in n:
				var a := (k - (n - 1) * 0.5) * 0.3
				_fish(b, o, Vector3(sin(a) * 0.05 * 1.0, -0.12 - 0.012 * (k % 2), (k - (n - 1) * 0.5) * 0.02), Vector3(-PI * 0.5, 0, a * 0.8), 1.15 + 0.08 * s, k)
		"venison":
			for k in s + 1:
				var a := (k - s * 0.5) * 0.9
				_haunch(b, o * Transform3D(Basis.from_euler(Vector3(0, a + 0.4, 0.14 * (k - s * 0.5))), Vector3(sin(a) * 0.026, -0.004, cos(a) * 0.016 - 0.01)))
		"fowl":
			for k in s + 1:
				var a := (k - s * 0.5) * 1.2
				_cock(b, o * Transform3D(Basis.from_euler(Vector3(0, a, 0.2 * (k - s * 0.5))), Vector3(sin(a) * 0.03, -0.006, 0)))
		"padi_sheaf":
			for k in s + 1:
				var a := (k - s * 0.5) * 0.5
				_sheaf(b, o, Vector3(0.03 * (k - s * 0.5), -0.12, 0.0), Vector3(a * 0.6, 0, -PI * 0.5 + a * 0.4))
	b.base = Transform3D.IDENTITY
