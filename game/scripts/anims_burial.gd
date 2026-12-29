class_name AnimsBurial
extends RefCounted
## The movements of the laying to rest (burial.gd): digging and drawing the earth back in with a hoe, letting a coffin
## down on ropes, laying something down into the grave by hand, three handfuls of earth, a basket of earth tipped in.
## All of them slow. See anim.gd for how these are written.

const J := Anim.J
const L := Anim.L
const R := Anim.R
const BOTH := Anim.BOTH
const CHEST := Anim.CHEST
const ROOT := Anim.ROOT
const TINY := 0.001
const CAST := 2.4   # seconds for one handful of earth

static var _done := false

static func install() -> void:
	if _done:
		return
	_done = true
	Anim.register_item("earth_basket", ModelsBurial.mesh.bind("earth_basket"), "both")
	Anim.register_item("earth_clod", ModelsBurial.mesh.bind("earth_clod"), "prop")
	Anim.register("grave_dig", {"fn": _dig, "len": 3.0, "items": {"r": "hoe"}, "face": "calm", "blend": 0.5})
	Anim.register("grave_lower", {"fn": _lower, "len": 4.0, "face": "sad", "blend": 0.6})
	Anim.register("grave_lay", {"fn": _lay, "len": 8.0, "seated": true, "face": "sad", "blend": 0.6})
	Anim.register("earth_cast", {"fn": _cast, "len": CAST, "items": {"prop": "earth_clod"}, "face": "sad", "blend": 0.5})
	Anim.register("grave_tip", {"fn": _tip, "len": 3.6, "items": {"both": "earth_basket"}, "face": "sad", "blend": 0.5})
	# the gong of a funeral: struck as at a feast, but nobody smiles over it; standing, and before the bier
	var gong := {"fn": _gong, "len": 2.4, "items": {"r": "gong_mallet", "l": "gong_hand"}, "face": "sad"}
	Anim.register("gong_mourn", gong)
	Anim.register("gong_mourn_w", {"fn": AnimsStage._over_walk.bind(_gong), "len": 1.2, "stride": 0.2, "rate_max": 1.5, "pace": 0.2, "items": gong["items"], "face": "sad"})

## The gong with bowed head and a still face.
static func _gong(p: PackedVector3Array, r: Anim.Rig, t: float, k: float) -> void:
	var still := p[J.EXPR]
	AnimsFest._gong_beat(p, r, t, k)
	p[J.HEAD] = Vector3(0.16, 0.06, 0)
	p[J.EXPR] = still
	p[J.FACE] = Vector3(0.35, 0, 0.1)

## The hoe, as in the fields but unhurried.
static func _dig(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	AnimsCore._dig(p, r, "hoe")
	p[J.FACE] = Vector3(0.3, 0, 0.1)
	p[J.EXPR].x = 0.0

## Standing at the edge, leaning over it, letting a rope out hand under hand.
static func _lower(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var s := sin(r.ph * TAU)
	p[J.FOOT_L] = Vector3(0.012, 0, 0.02)
	p[J.FOOT_R] = Vector3(-0.012, 0, -0.02)
	p[J.HIPS] = Vector3(0, -0.02, -0.012)
	p[J.CHEST] = Vector3(0.4 + s * 0.02, 0, 0)
	p[J.HEAD] = Vector3(0.22, 0, 0)
	Anim.hand(p, R, Vector3(-0.045, 0.2 + s * 0.022, 0.13), CHEST, 0.4)
	Anim.hand(p, L, Vector3(0.045, 0.2 - s * 0.022, 0.13), CHEST, 0.4)
	p[J.FACE] = Vector3(0.35, 0, 0.1)

## Down at the edge, both hands going down with what is laid in, and coming back empty.
static func _lay(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var c := r.ph
	var down := Anim.hill(c, 0.05, 0.6, 0.78, 0.97)
	Anim.seat(p, Anim.KNEEL)
	p[J.CHEST] = Vector3(0.3 + down * 0.4, 0, 0)
	p[J.HEAD] = Vector3(0.12 + down * 0.1, 0, 0)
	Anim.hand(p, BOTH, Vector3(0.055, 0.15 - down * 0.075, 0.16 + down * 0.04), ROOT, 0.4)
	p[J.FACE] = Vector3(0.4, 0, 0.1)

## A handful of earth: stooping for it, a moment with it in the hand, let fall into the grave.
static func _cast(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var c := r.ph
	var stoop := Anim.hill(c, 0.04, 0.24, 0.32, 0.5)
	var out := Anim.hill(c, 0.46, 0.62, 0.74, 0.94)
	p[J.HIPS] = Vector3(0, -0.045 * stoop, -0.02 * stoop)
	p[J.CHEST] = Vector3(0.14 + stoop * 0.62 + out * 0.1, -stoop * 0.15, 0)
	p[J.HEAD] = Vector3(0.2 - stoop * 0.05, 0, 0)
	var at := Vector3(-0.115, 0.165, 0.04).lerp(Vector3(-0.09, 0.03, 0.14), stoop).lerp(Vector3(-0.05, 0.19, 0.2), out)
	Anim.hand(p, R, at, ROOT, 0.35)
	p[J.HND_R] = Vector3(0.6 * out, 0, 0)
	Anim.hand(p, L, Vector3(0.03, 0.19, 0.105), CHEST, 0.3)
	var held := c > 0.24 and c < 0.9
	p[J.PROP_S] = Vector3.ONE * (1.0 if held else TINY)
	var fall := smoothstep(0.64, 0.9, c)
	p[J.PROP_P] = at + Vector3(0, -0.012, 0.012) + Vector3(0, -0.2 * fall * fall, 0.12 * fall)
	p[J.FACE] = Vector3(0.45, 0, 0.3)

## A basket of earth tipped out over the edge.
static func _tip(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var c := r.ph
	var tip := Anim.hill(c, 0.25, 0.5, 0.7, 0.9)
	p[J.HIPS] = Vector3(0, -0.012, 0)
	p[J.CHEST] = Vector3(0.14 + tip * 0.28, 0, 0)
	p[J.HEAD] = Vector3(0.15, 0, 0)
	Anim.hand(p, BOTH, Vector3(0.062, 0.21 - tip * 0.03, 0.13 + tip * 0.02), CHEST, 0.45)
	p[J.LOAD_R] = Vector3(tip * 1.25, 0, 0)
	p[J.FACE] = Vector3(0.3, 0, 0.1)
