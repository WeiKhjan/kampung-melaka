class_name AnimsWater
extends RefCounted
## Play in the water (scripts/water_play.gd): what villagers do of a free afternoon at the pool under the falls, on the
## beach and in the shallows of a river. Same rules as the other anims_*.gd files (see anim.gd). Every one of them
## leaves both hands free: an elder's walking stick is put away for them.
##   at the pool     fall_shower, tuck_jump, pencil_jump, star_jump and pair_jump (cue.x 0..1 through the leap), come_up, swing_hold and swing_ride (a grown-up
##                   swings a child through the water by the hands; led by the cue), wash_hair, fill_tube, bank_watch
##   on the beach    wave_flee, wave_jump (cue.x 0..1 through one jump), sand_dig, crab_hunt, husk_boat (cue.y: where the
##                   water stands on the figure), skip_stone
##   at both         splash_at, splash_hit, feet_in, dry_off
## Also here: the few things of the game that are not held by anybody (the stage to jump from, the clothes left on
## the bank, a wet footprint). The rings and the drops are Splash's.
##
## Look at one:  --sheet="s:melayu_f:0:splash_at:8"

const J := Anim.J
const L := Anim.L
const R := Anim.R
const BOTH := Anim.BOTH
const ROOT := Anim.ROOT
const HEAD := Anim.HEAD
const HIPS := Anim.HIPS
const CHEST := Anim.CHEST

const WATER := Color(0.72, 0.9, 0.97)
const SAND := Color(0.8, 0.7, 0.5)
const BAMBOO := Color(0.74, 0.7, 0.38)
const LEAF := Color(0.33, 0.62, 0.24)

static func install() -> void:
	for id: String in ["bamboo_tube", "sand_heap", "crab", "husk_boat"]:
		Anim.register_item(id, _item.bind(id), "r" if id == "bamboo_tube" else "prop")   # (the things of a scene are props: nobody's hand is needed for them)
	Anim.register("fall_shower", {"fn": _fall_shower, "len": 6.0, "face": "happy", "blend": 0.4})
	Anim.register("splash_at", {"fn": _splash_at, "len": 1.7, "face": "laugh", "blend": 0.2})
	Anim.register("splash_hit", {"fn": _splash_hit, "len": 1.7, "face": "laugh", "blend": 0.2})
	Anim.register("tuck_jump", {"fn": _tuck_jump, "len": 1.0, "face": "cheer", "blend": 0.1})
	Anim.register("pencil_jump", {"fn": _pencil_jump, "len": 1.0, "face": "cheer", "blend": 0.1})
	Anim.register("star_jump", {"fn": _star_jump, "len": 1.0, "face": "laugh", "blend": 0.1})
	Anim.register("pair_jump", {"fn": _pair_jump, "len": 1.0, "face": "cheer", "blend": 0.1})
	Anim.register("come_up", {"fn": _come_up, "len": 2.6, "face": "laugh", "blend": 0.15})
	Anim.register("swing_hold", {"fn": _swing_hold, "len": 2.0, "face": "happy", "blend": 0.3})
	Anim.register("swing_ride", {"fn": _swing_ride, "len": 1.0, "lying": true, "face": "laugh", "blend": 0.3})
	Anim.register("feet_in", {"fn": _feet_in, "len": 4.0, "seated": true, "face": "calm"})
	Anim.register("wash_hair", {"fn": _wash_hair, "len": 7.0, "seated": true, "face": "calm"})
	Anim.register("fill_tube", {"fn": _fill_tube, "len": 7.0, "seated": true, "items": {"r": "bamboo_tube"}, "face": "focus"})
	Anim.register("bank_watch", {"fn": _bank_watch, "len": 9.0, "seated": true, "items": {"r": "@stick"}, "face": "happy"})
	Anim.register("wave_flee", {"fn": _wave_flee, "len": 0.4, "stride": 0.5, "rate_max": 3.4, "pace": 1.4, "face": "cheer"})
	Anim.register("wave_jump", {"fn": _wave_jump, "len": 1.0, "face": "cheer", "blend": 0.15})
	Anim.register("sand_dig", {"fn": _sand_dig, "len": 6.0, "seated": true, "items": {"prop": "sand_heap"}, "face": "focus"})
	Anim.register("crab_hunt", {"fn": _crab_hunt, "len": 7.0, "items": {"prop": "crab"}, "face": "focus"})
	Anim.register("husk_boat", {"fn": _husk_boat, "len": 8.0, "seated": true, "items": {"prop": "husk_boat"}, "face": "happy"})
	Anim.register("skip_stone", {"fn": _skip_stone, "len": 3.6, "face": "focus"})
	Anim.register("dry_off", {"fn": _dry_off, "len": 5.0, "face": "happy"})

# ---------- things ----------

static func _item(id: String) -> ArrayMesh:
	var b := MB.new()
	var wood := Color(0.5, 0.35, 0.2)
	match id:
		"bamboo_tube":   # a length of thick bamboo to carry water in: held near its foot, the open mouth at +y
			b.cyl(0.021, 0.023, 0.3, 0, -0.06, 0, BAMBOO, MB.WOOD, 8)
			for y: float in [-0.06, 0.05, 0.16, 0.24]:
				b.torus(0.022, 0.003, 0, y, 0, BAMBOO.darkened(0.3), MB.ROPE, 8, 3)
			b.cyl(0.017, 0.017, 0.004, 0, 0.238, 0, WATER.darkened(0.25), MB.GLAZE, 8)
		"sand_heap":   # a heap of wet sand before whoever kneels at it, a twig in it with a leaf for a flag
			var wet := SAND.darkened(0.3)
			b.lathe(PackedVector2Array([Vector2(0.1, 0.0), Vector2(0.075, 0.03), Vector2(0.04, 0.062), Vector2(0.0, 0.074)]), 0, 0, 0.22, wet, MB.EARTH, 9)
			b.lathe(PackedVector2Array([Vector2(0.05, 0.0), Vector2(0.03, 0.025), Vector2(0.0, 0.034)]), 0.11, 0, 0.27, wet.lightened(0.05), MB.EARTH, 7)
			for k in 3:   # where the hands have dug
				b.cyl(0.03, 0.022, 0.004, -0.1 + k * 0.035, 0.0, 0.1 + k * 0.02, wet.darkened(0.22), MB.EARTH, 7)
			b.cyl(0.003, 0.004, 0.1, 0, 0.066, 0.22, wood, MB.WOOD, 4)
			b.frond(0.085, 0.045, 0.012, 0, 0.158, 0.22, -PI * 0.5, 0.1, LEAF, LEAF.lightened(0.15))
		"crab":   # a little shore crab, its middle at the origin on the sand
			var red := Color(0.84, 0.36, 0.2)
			b.sph(0.016, 0, 0.009, 0, red, MB.GLAZE, Vector3(1.25, 0.55, 1.0), 7, 4)
			for s: float in [-1.0, 1.0]:
				b.sph(0.007, s * 0.017, 0.012, 0.014, red.lightened(0.12), MB.COL, Vector3(1, 0.8, 1.3), 5, 3)
				for k in 3:
					b.box(0.014, 0.003, 0.003, s * 0.022, 0.006, -0.012 + k * 0.009, red.darkened(0.2), MB.COL, Vector3(0, 0, s * -0.5))
			b.sph(0.003, 0.005, 0.02, 0.008, Color(0.1, 0.08, 0.08), MB.COL, Vector3.ONE, 4, 2)
			b.sph(0.003, -0.005, 0.02, 0.008, Color(0.1, 0.08, 0.08), MB.COL, Vector3.ONE, 4, 2)
		"husk_boat":   # half a coconut husk for a hull, a twig for a mast, a leaf for a sail; the origin at the water line
			var husk := Color(0.5, 0.36, 0.22)
			b.sph(0.03, 0, 0.004, 0, husk, MB.THATCH, Vector3(0.8, 0.55, 1.45), 8, 5)
			b.cyl(0.024, 0.024, 0.003, 0, 0.012, 0, husk.lightened(0.25), MB.ROPE, 8)
			b.cyl(0.002, 0.003, 0.085, 0, 0.012, 0.004, wood, MB.WOOD, 4)
			b.box(0.003, 0.058, 0.05, 0.0, 0.03, -0.012, LEAF.lightened(0.1), MB.LEAF, Vector3(0, 0.25, 0))
	b.pattern(0, 2.0)   # (small in the hand: the grain is as fine)
	return b.build()

static var _things := {}

## The things of the place: "stage" the little jumping stage of planks at the edge of the pool (its end at the origin, the water before
## it at +z, its planks at STAGE_TOP); "clothes" what is taken off before going in, folded on the bank; "print" a wet footprint.
static func thing(id: String) -> ArrayMesh:
	if _things.has(id):
		return _things[id]
	var b := MB.new()
	match id:
		"stage":   # planks on posts, two steps up at the back, a rail to hold on to on one side; it ends at z = 0, the water is before it
			var plank := Color(0.62, 0.47, 0.31)
			var post := Color(0.42, 0.3, 0.2)
			for z: float in [-0.05, -0.38, -0.7]:
				for x: float in [-0.19, 0.19]:
					b.cyl(0.02, 0.024, STAGE_TOP + 0.42, x, -0.44, z, post, MB.WOOD, 6)
				b.box(0.44, 0.022, 0.03, 0, STAGE_TOP - 0.042, z, post.lightened(0.06), MB.WOOD)
			for x: float in [-0.19, 0.19]:   # braced against the runners
				b.tube(PackedVector3Array([Vector3(x, -0.02, -0.05), Vector3(x, STAGE_TOP - 0.05, -0.38)]), 0.009, post, MB.WOOD, 5)
				b.tube(PackedVector3Array([Vector3(x, -0.02, -0.7), Vector3(x, STAGE_TOP - 0.05, -0.38)]), 0.009, post, MB.WOOD, 5)
			for k in 5:   # five planks, not one as long as another; the wet end is darker
				var x := -0.168 + 0.084 * k
				var end: float = [0.0, 0.018, 0.03, 0.012, 0.004][k]
				b.box(0.078, 0.02, 0.6, x, STAGE_TOP - 0.02, -0.46, plank.lightened([0.03, -0.02, 0.05, 0.0, 0.02][k]), MB.WOOD)
				b.box(0.078, 0.02, 0.17 + end, x, STAGE_TOP - 0.02, -0.075 + end * 0.5, plank.darkened(0.2 + 0.03 * (k % 2)), MB.WOOD)
			for k in 2:   # the steps
				b.box(0.36, 0.02, 0.1, 0, STAGE_TOP * (0.62 - 0.32 * k), -0.81 - 0.1 * k, plank.darkened(0.06 * k), MB.WOOD)
				for x: float in [-0.15, 0.15]:
					b.cyl(0.013, 0.015, STAGE_TOP * (0.62 - 0.32 * k) + 0.1, x, -0.1, -0.81 - 0.1 * k, post, MB.WOOD, 5)
			for z: float in [-0.38, -0.7]:   # the rail
				b.cyl(0.013, 0.015, 0.26, 0.205, STAGE_TOP - 0.03, z, BAMBOO.darkened(0.15), MB.BAMBOO, 6)
			b.tube(PackedVector3Array([Vector3(0.205, STAGE_TOP + 0.2, -0.32), Vector3(0.205, STAGE_TOP + 0.205, -0.76)]), 0.011, BAMBOO, MB.BAMBOO, 6)
			for z: float in [-0.38, -0.7]:
				b.torus(0.016, 0.004, 0.205, STAGE_TOP + 0.2, z, Color(0.72, 0.6, 0.38), MB.ROPE, 7, 3, Vector3(PI * 0.5, 0, 0))
		"clothes":   # a headcloth, a jacket and a sash, folded and laid one on another, and a basket beside them
			b.box(0.15, 0.022, 0.11, 0, 0.0, 0, Color(0.86, 0.8, 0.66), MB.CLOTH, Vector3(0, 0.2, 0))
			b.box(0.13, 0.02, 0.095, 0.005, 0.022, 0.0, Color(0.62, 0.3, 0.26), MB.CLOTH, Vector3(0, -0.1, 0))
			b.box(0.1, 0.018, 0.075, -0.005, 0.042, 0.004, Color(0.28, 0.42, 0.5), MB.CLOTH, Vector3(0, 0.35, 0))
			b.lathe(PackedVector2Array([Vector2(0.04, 0), Vector2(0.058, 0.05), Vector2(0.05, 0.085), Vector2(0.0, 0.085)]), 0.15, 0, 0.05, Color(0.78, 0.66, 0.4), MB.WEAVE, 9)
		"print":
			b.cyl(0.014, 0.014, 0.002, 0, 0, 0.012, Color(0.45, 0.38, 0.27), MB.COL, 6)
			b.cyl(0.011, 0.011, 0.002, 0, 0, -0.012, Color(0.45, 0.38, 0.27), MB.COL, 6)
	_things[id] = b.build()
	return _things[id]

const STAGE_TOP := 0.27

# ---------- at the pool ----------

## Under the fall: the head back and the arms out to it, a shiver at the cold of it, then both hands through the hair.
static func _fall_shower(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph
	var rub := Anim.hill(c, 0.5, 0.6, 0.82, 0.92)
	var cold := sin(t * 11.0) * 0.004 * (1.0 - rub)
	p[J.HIPS] = Vector3(cold, -0.01, 0)
	p[J.CHEST] = Vector3(-0.14 + 0.24 * rub, sin(t * 1.1) * 0.1, 0)
	p[J.HEAD] = Vector3(-0.6 + 0.8 * rub, sin(t * 0.8) * 0.12, 0)
	Anim.arm(p, BOTH, 0.5, 0.95 + 0.12 * sin(t * 1.7), 0.0, 0.7)
	Anim.reach(p, L, Vector3(0.05, 0.55 + 0.015 * sin(t * 12.0), 0.04), rub, HEAD, 0.9)
	Anim.reach(p, R, Vector3(-0.05, 0.55 - 0.015 * sin(t * 12.0), 0.04), rub, HEAD, 0.9)
	p[J.FACE] = Vector3(1.0, 0.6 * (1.0 - rub), 0.5)
	p[J.EXPR] = Vector3(5.0 if rub < 0.5 else 1.0, 1.0, 0)

## A leap off the rock: a crouch, the arms flung up, then the knees drawn right up and hugged, all the way down.
static func _tuck_jump(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var c := r.cue.x
	var crouch := Anim.hill(c, -0.2, 0.04, 0.1, 0.2)
	var fling := Anim.hill(c, 0.1, 0.24, 0.3, 0.46)
	var tuck := Anim.hill(c, 0.22, 0.44, 0.88, 1.0)
	var hug := tuck * (1.0 - fling)
	p[J.HIPS] = Vector3(0, -0.045 * crouch + 0.02 * tuck, 0)
	p[J.HIPR] = Vector3(-0.3 * tuck, 0, 0)
	p[J.CHEST] = Vector3(0.35 * crouch + 0.5 * tuck, 0, 0)
	p[J.HEAD] = Vector3(-0.25 * crouch - 0.25 * tuck, 0, 0)
	p[J.FOOT_L] = Vector3(0.012, 0.1 * tuck, 0.055 * tuck)
	p[J.FOOT_R] = Vector3(-0.012, 0.108 * tuck, 0.06 * tuck)
	p[J.LEG_L] = Vector3(0.3 * tuck, 0.1, 0.25 * tuck)
	p[J.LEG_R] = Vector3(0.3 * tuck, 0.1, 0.25 * tuck)
	Anim.arm(p, BOTH, -0.7 * crouch + 2.9 * fling + 0.8 * hug, 0.35, 0.0, 0.2 + 0.8 * hug)
	Anim.reach(p, L, Vector3(0.06, 0.2, 0.125), hug, HIPS, 0.6)
	Anim.reach(p, R, Vector3(-0.06, 0.2, 0.125), hug, HIPS, 0.6)
	p[J.FACE] = Vector3(0.7 * hug, minf(1.0, tuck + fling), 1.0)
	p[J.EXPR] = Vector3(5.0, 0, 0)

## ...straight as a pencil: the arms go up beside the ears, the legs stay long and close.
static func _pencil_jump(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var c := r.cue.x
	var crouch := Anim.hill(c, -0.2, 0.04, 0.1, 0.2)
	var long := Anim.hill(c, 0.12, 0.3, 0.95, 1.1)
	p[J.HIPS] = Vector3(0, -0.05 * crouch + 0.012 * long, 0)
	p[J.CHEST] = Vector3(0.35 * crouch - 0.05 * long, 0, 0)
	p[J.HEAD] = Vector3(-0.2 * crouch - 0.1 * long, 0, 0)
	p[J.FOOT_L] = Vector3(-0.012 * long, 0.012 * long, -0.012 * long)
	p[J.FOOT_R] = Vector3(0.012 * long, 0.012 * long, -0.012 * long)
	p[J.LEG_L] = Vector3(0.5 * long, 0, 0)   # (the toes down)
	p[J.LEG_R] = Vector3(0.5 * long, 0, 0)
	Anim.arm(p, BOTH, -0.7 * crouch + 3.0 * long, 0.12, 0.0, 0.1)
	p[J.FACE] = Vector3(0.9 * long, 0.4, 0.8)
	p[J.EXPR] = Vector3(5.0, 0, 0)

## ...all wide: arms and legs flung out like a star, the feet together again just before the water.
static func _star_jump(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.cue.x
	var crouch := Anim.hill(c, -0.2, 0.04, 0.1, 0.2)
	var wide := Anim.hill(c, 0.14, 0.36, 0.76, 0.98)
	p[J.HIPS] = Vector3(0, -0.045 * crouch + 0.015 * wide, 0)
	p[J.CHEST] = Vector3(0.35 * crouch - 0.12 * wide, 0, 0.06 * sin(t * 13.0) * wide)
	p[J.HEAD] = Vector3(-0.2 * crouch - 0.2 * wide, 0, 0)
	p[J.FOOT_L] = Vector3(0.085 * wide, 0.05 * wide, 0.02 * wide)
	p[J.FOOT_R] = Vector3(-0.085 * wide, 0.05 * wide, 0.02 * wide)
	Anim.arm(p, BOTH, -0.7 * crouch + 1.9 * wide, 1.25 * wide, 0.0, 0.15)
	p[J.FACE] = Vector3(0.2, 1.0, 1.0)
	p[J.EXPR] = Vector3(5.0, 1.0, 0)

## ...two of them hand in hand, the knees half up; the free arm goes round and round. cue.y: on which side the friend is (1 left, -1 right).
static func _pair_jump(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var c := r.cue.x
	var crouch := Anim.hill(c, -0.2, 0.04, 0.1, 0.2)
	var up := Anim.hill(c, 0.12, 0.32, 0.92, 1.05)
	p[J.HIPS] = Vector3(0, -0.045 * crouch + 0.015 * up, 0)
	p[J.HIPR] = Vector3(-0.12 * up, 0, 0)
	p[J.CHEST] = Vector3(0.3 * crouch + 0.12 * up, 0, 0)
	p[J.HEAD] = Vector3(-0.2 * crouch - 0.15 * up, 0.45 * r.cue.y * Anim.hill(c, 0.1, 0.25, 0.45, 0.6), 0)
	p[J.FOOT_L] = Vector3(0.01, 0.075 * up, 0.045 * up)
	p[J.FOOT_R] = Vector3(-0.01, 0.06 * up, 0.0)
	p[J.LEG_L] = Vector3(0.25 * up, 0, 0)
	p[J.LEG_R] = Vector3(0.45 * up, 0, 0)
	var near: int = L if r.cue.y > 0.0 else R
	var free: int = R if r.cue.y > 0.0 else L
	Anim.arm(p, free, -0.6 * crouch + (2.6 + 0.5 * sin(c * 22.0)) * up, 0.5, 0.0, 0.2)
	Anim.hand(p, near, Vector3(0.1 * r.cue.y, 0.27 + 0.08 * up, 0.03), ROOT, 0.3)   # (as far as the middle between the two)
	p[J.FACE] = Vector3(0.4, 1.0, 1.0)
	p[J.EXPR] = Vector3(5.0, 1.0, 0)

## Up out of the water again: the head shaken, both hands down over the face, and a laugh with the arms in the air.
static func _come_up(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph
	var burst := Anim.hill(c, 0.0, 0.07, 0.2, 0.32)
	var wipe := Anim.hill(c, 0.26, 0.36, 0.54, 0.64)
	var joy := Anim.hill(c, 0.6, 0.7, 0.92, 1.0)
	var hop := absf(sin(t * 7.0)) * joy
	p[J.HIPS] = Vector3(0, 0.02 * burst - 0.01 + 0.014 * hop, 0)
	p[J.CHEST] = Vector3(-0.2 * burst + 0.08 * wipe - 0.12 * joy, 0, 0)
	p[J.HEAD] = Vector3(-0.3 * burst + 0.06 * wipe - 0.22 * joy, sin(t * 16.0) * 0.4 * burst, 0)
	Anim.arm(p, BOTH, 0.4 + 2.1 * burst + 2.3 * joy, 0.5, 0.0, 0.3 + 0.3 * hop)
	Anim.reach(p, L, Vector3(0.035, 0.43, 0.13), wipe, HEAD, 0.5)
	Anim.reach(p, R, Vector3(-0.035, 0.44, 0.13), wipe, HEAD, 0.5)
	p[J.FACE] = Vector3(maxf(burst, wipe), 0.9 * (1.0 - wipe), 0.7)
	p[J.EXPR] = Vector3(5.0, joy, 0)

## The grown-up of the two: feet apart, knees bent, leaning back against the pull, both hands out low to the child's.
## cue.x: which way the child is going round (-1..1), cue.y: how high the hands are lifted (0..1).
static func _swing_hold(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var sw := r.cue.x
	var st := sin(t * 5.0) * absf(sw)
	p[J.HIPS] = Vector3(0, -0.03 + sin(t * 2.2) * 0.003, -0.025)
	p[J.HIPR] = Vector3(-0.1, 0, 0)
	p[J.CHEST] = Vector3(0.24, 0, sw * 0.1)
	p[J.HEAD] = Vector3(-0.02, 0, -sw * 0.08)
	p[J.FOOT_L] = Vector3(0.03, maxf(0.0, st) * 0.014, 0)
	p[J.FOOT_R] = Vector3(-0.03, maxf(0.0, -st) * 0.014, 0)
	Anim.hand(p, L, Vector3(0.035, 0.13 + 0.07 * r.cue.y, 0.17), ROOT, 0.25)
	Anim.hand(p, R, Vector3(-0.035, 0.13 + 0.07 * r.cue.y, 0.17), ROOT, 0.25)
	p[J.FACE] = Vector3(0, 0.6, 0.5)
	p[J.EXPR] = Vector3(5.0, 0, 0)

## The child: held by both hands and drawn through the water, the body stretched out behind and the legs kicking.
## cue.x: which way round (-1..1); cue.y, cue.z: how high and how far before the child the two hands are held.
static func _swing_ride(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var sp := r.cue.x
	var kick := sin(t * 9.0) * 0.022
	p[J.HIPS] = Vector3(0, 0.07 - Anim.HIP, -0.05)
	p[J.HIPR] = Vector3(1.0, sp * 0.3, 0)
	p[J.CHEST] = Vector3(-0.25, 0, 0)
	p[J.HEAD] = Vector3(-0.75, 0, sp * 0.1)
	Anim.hand(p, L, Vector3(0.045, r.cue.y, r.cue.z), ROOT, 0.2)
	Anim.hand(p, R, Vector3(-0.045, r.cue.y, r.cue.z), ROOT, 0.2)
	p[J.FOOT_L] = Vector3(0.02, 0, kick)
	p[J.FOOT_R] = Vector3(-0.02, 0, -kick)
	p[J.LEG_L] = Vector3(0.9, 0, 0)
	p[J.LEG_R] = Vector3(0.9, 0, 0)
	p[J.FACE] = Vector3(0, 1.0, 1.0)
	p[J.EXPR] = Vector3(5.0, 1.0, 0)

## Kneeling in the shallows: water scooped up in both hands and poured over the bent head, the hair rubbed through,
## then thrown back and wrung out at the side of the neck.
static func _wash_hair(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	Anim.seat(p, Anim.KNEEL)
	var c := r.ph * 7.0
	var scoop := Anim.hill(c, 0.2, 0.7, 1.0, 1.4)
	var pour := Anim.hill(c, 1.3, 1.8, 2.3, 2.7)
	var scrub := Anim.hill(c, 2.6, 3.0, 4.7, 5.1)
	var flip := Anim.hill(c, 5.1, 5.5, 6.4, 6.9)
	var bend := maxf(scoop * 0.9, maxf(pour * 0.55, scrub * 0.7))
	var rub := sin(t * 10.0) * 0.016 * scrub
	p[J.CHEST] = Vector3(0.15 + 0.7 * bend - 0.3 * flip, 0, 0)
	p[J.HEAD] = Vector3(0.1 + 0.45 * bend - 0.5 * flip, 0.3 * flip, 0)
	Anim.reach(p, BOTH, Vector3(0.04, 0.045, 0.17), scoop, ROOT, 0.3)
	Anim.reach(p, BOTH, Vector3(0.04, 0.61, 0.07), pour, HEAD, 0.8)
	Anim.reach(p, L, Vector3(0.06, 0.55 + rub, 0.05), scrub, HEAD, 0.9)
	Anim.reach(p, R, Vector3(-0.06, 0.55 - rub, 0.05), scrub, HEAD, 0.9)
	Anim.reach(p, L, Vector3(-0.06, 0.36, 0.05), flip, HEAD, 0.4)
	Anim.reach(p, R, Vector3(-0.09, 0.31 + 0.012 * sin(t * 6.0), 0.04), flip, HEAD, 0.4)
	p[J.FACE] = Vector3(maxf(pour, scrub), 0, 0.2)
	p[J.EXPR] = Vector3(1.0, 0, 0)

## Squatting at the edge with a length of bamboo: its mouth held under until it is full, then stood up and looked into.
static func _fill_tube(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	Anim.seat(p, Anim.SQUAT)
	var c := r.ph * 7.0
	var dip := Anim.hill(c, 0.4, 1.0, 3.3, 3.9)
	var up := Anim.hill(c, 3.9, 4.5, 6.2, 6.8)
	var look := Anim.hill(c, 4.6, 5.0, 5.8, 6.2)
	p[J.CHEST] = Vector3(0.3 + 0.3 * dip - 0.1 * up, 0, 0)
	p[J.HEAD] = Vector3(-0.1 + 0.2 * dip + 0.3 * look, 0, 0)
	var grip := Vector3(-0.03, 0.12, 0.14).lerp(Vector3(-0.03, 0.085, 0.13), dip).lerp(Vector3(-0.02, 0.17, 0.15), up)
	var turn := Vector3(0.5, 0, 0).lerp(Vector3(1.95 + 0.04 * sin(t * 5.0), 0, 0), dip).lerp(Vector3(0.0, 0, 0), up)
	Anim.tool(p, grip, turn, 0.09, ROOT, 0.3)

## An old one on the bank, cross-legged, the walking stick (of those who have one: AnimsCore.stick) across the knees: looking on, nodding,
## a chuckle, and a hand up now and then when the splashing gets wild.
static func _bank_watch(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	Anim.seat(p, Anim.CROSSED)
	var c := r.ph * 9.0
	var call := Anim.hill(c, 5.5, 6.0, 7.4, 7.9)
	var glee := Anim.hill(c, 2.0, 2.4, 3.6, 4.0)
	p[J.HIPS].y += absf(sin(t * 6.5)) * 0.004 * glee
	p[J.CHEST] = Vector3(0.14 - 0.08 * glee, sin(t * 0.33) * 0.22, 0)
	p[J.HEAD] = Vector3(-0.02 + sin(t * 1.3) * 0.05 - 0.12 * glee, sin(t * 0.33 + 0.5) * 0.3, 0)
	Anim.hand(p, L, Vector3(0.085, 0.096, 0.08), ROOT, 0.5)
	Anim.hand(p, R, Vector3(-0.085, 0.096, 0.08), ROOT, 0.5)
	Anim.reach(p, L, Vector3(0.1, 0.42 + 0.02 * sin(t * 8.0), 0.12), call, CHEST, 0.5)
	p[J.FACE] = Vector3(0.6 * glee, maxf(0.7 * glee, 0.6 * call), 0.3)
	p[J.EXPR] = Vector3(5.0 if glee > 0.3 else (2.0 if call > 0.3 else 1.0), glee, 0)

# ---------- on the beach ----------

## Running up the sand before the wave: knees high, arms in the air, the head turned to see how near it is.
static func _wave_flee(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var s := 0.09 * (0.8 if r.skirt else 1.0)
	r.stride = 2.0 * s / 0.32
	var a := r.ph * TAU
	AnimsCore._gait(p, a, 0.0, 0.004, 0.2, 0.3)
	p[J.HIPS].y = absf(sin(a - 0.5)) * 0.03 - 0.012
	AnimsCore._step(p, L, r.ph, s, 0.085, 0.32)
	AnimsCore._step(p, R, fposmod(r.ph + 0.5, 1.0), s, 0.085, 0.32)
	Anim.arm(p, L, 2.5 + 0.35 * sin(a), 0.5, 0.0, 0.35)
	Anim.arm(p, R, 2.5 - 0.35 * sin(a), 0.5, 0.0, 0.35)
	p[J.CHEST].y += 0.35
	p[J.HEAD] = Vector3(-0.1, 0.85, 0)
	p[J.FACE] = Vector3(0, 1.0, 1.0)
	p[J.EXPR] = Vector3(5.0, 0, 0)

## Waist deep, the arms out for balance: down a little as the wave comes, and up over it with the arms in the air.
## cue.x: 0..1 through one jump (0: waiting for the next one).
static func _wave_jump(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.cue.x
	var crouch := Anim.hill(c, 0.0, 0.14, 0.2, 0.3)
	var up := Anim.hill(c, 0.2, 0.4, 0.75, 0.95)
	var bal := sin(t * 2.0) * (1.0 - up)
	p[J.HIPS] = Vector3(0, -0.035 * crouch, 0)
	p[J.CHEST] = Vector3(0.25 * crouch - 0.1 * up, 0, bal * 0.06)
	p[J.HEAD] = Vector3(-0.18 * up, 0, 0)
	Anim.arm(p, L, 0.3 + 2.3 * up - 0.3 * crouch, 0.95 - 0.45 * up + bal * 0.12, 0.0, 0.25)
	Anim.arm(p, R, 0.3 + 2.3 * up - 0.3 * crouch, 0.95 - 0.45 * up - bal * 0.12, 0.0, 0.25)
	p[J.FOOT_L] = Vector3(0.015 * up, 0.05 * up, 0.012 * up)
	p[J.FOOT_R] = Vector3(-0.015 * up, 0.06 * up, 0.014 * up)
	p[J.FACE] = Vector3(0, 0.3 + 0.7 * up, 0.8)
	p[J.EXPR] = Vector3(5.0, 0, 0)

## Kneeling at a heap of wet sand: both hands rake more in from the sides, pat it firm, straighten the leaf that
## is its flag, and then a look at it from further back.
static func _sand_dig(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	Anim.seat(p, Anim.KNEEL)
	var c := r.ph * 6.0
	var scoop := Anim.hill(c, 0.2, 0.7, 1.0, 1.5)
	var pat := Anim.hill(c, 1.5, 1.9, 3.2, 3.6)
	var flag := Anim.hill(c, 3.6, 4.0, 4.6, 5.0)
	var back := Anim.hill(c, 5.0, 5.3, 5.8, 6.0)
	var tap := absf(sin(t * 9.0)) * 0.018 * pat
	p[J.CHEST] = Vector3(0.22 + 0.22 * scoop + 0.08 * pat - 0.25 * back, 0, 0)
	p[J.HEAD] = Vector3(0.08 + 0.12 * scoop - 0.15 * back, 0.25 * back * sin(t * 1.4), 0)
	p[J.PROP_S] = Vector3.ONE * 1.6
	p[J.PROP_P] = Vector3(0, 0, -0.1)
	var lh := Vector3(0.06, 0.11, 0.17).lerp(Vector3(0.15, 0.02, 0.19), scoop).lerp(Vector3(0.065, 0.1 + tap, 0.19), pat).lerp(Vector3(0.02, 0.2, 0.21), flag).lerp(Vector3(0.07, 0.11, 0.09), back)
	var rh := Vector3(-0.06, 0.11, 0.17).lerp(Vector3(-0.15, 0.02, 0.19), scoop).lerp(Vector3(-0.065, 0.118 - tap, 0.19), pat).lerp(Vector3(-0.09, 0.08, 0.2), flag).lerp(Vector3(-0.07, 0.11, 0.09), back)
	Anim.hand(p, L, lh, ROOT, 0.3)
	Anim.hand(p, R, rh, ROOT, 0.3)

## After a crab at the water's edge: creeping up on it bent low, a pounce - and it is off sideways; a second pounce
## has it, and it is held up to be admired before it is let go again.
static func _crab_hunt(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 7.0
	var stalk := Anim.hill(c, 0.0, 0.4, 1.8, 2.0)
	var p1 := Anim.hill(c, 1.9, 2.05, 2.6, 3.0)
	var lookl := Anim.hill(c, 2.4, 2.8, 3.9, 4.2)
	var p2 := Anim.hill(c, 4.0, 4.2, 4.7, 5.0)
	var show := Anim.hill(c, 4.8, 5.2, 6.2, 6.6)
	var down := maxf(p1, p2)
	var low := maxf(stalk * 0.45, down)
	p[J.HIPS] = Vector3(0.012 * sin(t * 2.0) * stalk + 0.03 * p2, -0.075 * down - 0.02 * stalk, -0.02 * low)
	p[J.CHEST] = Vector3(0.75 * low - 0.1 * show, 0.5 * p2 + 0.3 * lookl * (1.0 - p2), 0)
	p[J.HEAD] = Vector3(0.15 * low - 0.15 * show, 0.45 * lookl * (1.0 - show), 0)
	var lh := Vector3(0.07, 0.17, 0.14).lerp(Vector3(0.035, 0.03, 0.2), p1).lerp(Vector3(0.17, 0.03, 0.15), p2)
	var rh := Vector3(-0.07, 0.17, 0.14).lerp(Vector3(-0.03, 0.03, 0.2), p1).lerp(Vector3(0.11, 0.03, 0.15), p2).lerp(Vector3(-0.04, 0.4, 0.17), show)
	Anim.reach(p, L, lh, maxf(stalk, down), ROOT, 0.4)
	Anim.reach(p, R, rh, maxf(stalk, maxf(down, show)), ROOT, 0.4)
	# the crab: still, sideways from under the first pounce, caught at the second, held up, and set down where it was
	var dart := Anim.seg(c, 1.95, 2.25) * (1.0 - Anim.seg(c, 6.5, 7.0))
	var at := Vector3(0.0, 0.0, 0.2).lerp(Vector3(0.14, 0.0, 0.15), dart)
	at.x += 0.004 * sin(t * 15.0) * (1.0 - show)
	p[J.PROP_P] = at.lerp(Vector3(-0.04, 0.43, 0.175), show)
	p[J.PROP_R] = Vector3(0, 1.2 * dart + 0.3 * sin(t * 3.0), 0)
	p[J.PROP_S] = Vector3.ONE * 1.7
	p[J.FACE] = Vector3(0, 0.8 * show, 0.6 * show - 0.3 * stalk)
	p[J.EXPR] = Vector3(5.0 if show > 0.3 else 0.0, 0, 0)

## Squatting in a hand's depth of water with a boat made of half a coconut husk: set on the water, a push, and it
## sails out on its leaf; clapping after it, then leaning out to draw it in again. cue.y: how high the water stands.
static func _husk_boat(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	Anim.seat(p, Anim.SQUAT)
	var c := r.ph * 8.0
	var set_ := Anim.hill(c, 0.0, 0.5, 1.2, 1.6)
	var push := Anim.hill(c, 1.4, 1.7, 1.9, 2.3)
	var out := Anim.seg(c, 1.7, 4.2) - Anim.seg(c, 6.3, 7.6)
	var glad := Anim.hill(c, 2.4, 2.8, 5.0, 5.4)
	var fetch := Anim.hill(c, 5.6, 6.2, 7.3, 7.9)
	var wl := r.cue.y
	var bz := 0.19 + 0.36 * out
	var by := wl + 0.004 * sin(t * 3.0)
	p[J.CHEST] = Vector3(0.3 + 0.25 * maxf(set_, fetch) + 0.15 * push - 0.15 * glad, 0, 0)
	p[J.HEAD] = Vector3(-0.15 + 0.1 * set_, 0, 0)
	p[J.PROP_P] = Vector3(0.02 * sin(t * 0.9) * out, by, bz)
	p[J.PROP_S] = Vector3.ONE * 2.2
	p[J.PROP_R] = Vector3(0.06 * sin(t * 2.3), 0.3 * sin(t * 0.7) * out, 0.1 * sin(t * 3.1))
	var near := maxf(set_, maxf(push, fetch))
	var hz := minf(bz - 0.02, 0.25) + 0.03 * push
	Anim.reach(p, L, Vector3(0.035, by + 0.035, hz), near, ROOT, 0.3)
	Anim.reach(p, R, Vector3(-0.035, by + 0.035, hz), near, ROOT, 0.3)
	var clap := absf(sin(t * 8.0)) * 0.03
	Anim.reach(p, L, Vector3(0.012 + clap, 0.29, 0.14), glad, CHEST, 0.4)
	Anim.reach(p, R, Vector3(-0.012 - clap, 0.29, 0.14), glad, CHEST, 0.4)
	p[J.FACE] = Vector3(0, 0.7 * glad, 0.5)
	p[J.EXPR] = Vector3(5.0 if glad > 0.3 else 1.0, 0, 0)

## A flat stone picked up, the body turned and low, a quick throw from the hip along the water - and a hand over the
## eyes to count how often it skips.
static func _skip_stone(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var c := r.ph * 3.6
	var pick := Anim.hill(c, 0.0, 0.35, 0.55, 0.9)
	var wind := Anim.hill(c, 0.9, 1.25, 1.4, 1.55)
	var throw := Anim.hill(c, 1.45, 1.6, 2.0, 2.4)
	var look := Anim.hill(c, 2.0, 2.4, 3.3, 3.6)
	p[J.HIPS] = Vector3(0, -0.07 * pick - 0.035 * wind - 0.02 * throw, 0.02 * throw - 0.015 * wind)
	p[J.HIPR] = Vector3(0, -0.5 * wind + 0.45 * throw, 0)
	p[J.CHEST] = Vector3(0.8 * pick + 0.15 * wind + 0.3 * throw, -0.6 * wind + 0.55 * throw, -0.25 * wind - 0.15 * throw)
	p[J.HEAD] = Vector3(0.3 * pick - 0.1 * look, 0.5 * wind - 0.3 * throw, 0)
	p[J.FOOT_L] = Vector3(0, 0, 0.05 * maxf(wind, throw))
	var rh := Vector3(-0.12, 0.16, 0.03).lerp(Vector3(-0.06, 0.02, 0.14), pick).lerp(Vector3(-0.21, 0.15, -0.1), wind).lerp(Vector3(0.02, 0.18, 0.25), throw)
	Anim.reach(p, R, rh, maxf(pick, maxf(wind, throw)), ROOT, 0.5)
	Anim.reach(p, L, Vector3(0.05, 0.475, 0.13), look, HEAD, 0.7)
	p[J.FACE] = Vector3(0, 0.5 * look, 0.5 * look)
	p[J.EXPR] = Vector3(1.0 if look > 0.3 else 0.0, 0, 0)

# ---------- at both ----------

const THROW := 0.4   # when in the motion of splash_at the water leaves the hands

## Thigh deep, opposite somebody: down sideways for a double handful, and up it goes at them (the water
## itself is WaterPlay.jet, let go at THROW of the way through).
static func _splash_at(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var c := r.ph
	var scoop := Anim.hill(c, 0.0, 0.18, 0.3, 0.42)
	var fling := Anim.hill(c, 0.32, 0.46, 0.7, 0.95)
	p[J.HIPS] = Vector3(0, -0.035 * scoop, -0.01 * scoop + 0.015 * fling)
	p[J.HIPR] = Vector3(0.1 * scoop, 0.25 * scoop - 0.15 * fling, 0)
	p[J.CHEST] = Vector3(0.7 * scoop - 0.28 * fling, 0.35 * scoop - 0.2 * fling, 0)
	p[J.HEAD] = Vector3(-0.35 * scoop + 0.1 * fling, -0.3 * scoop, 0)
	var at := Vector3(-0.05, 0.2, 0.1).lerp(Vector3(-0.1, 0.11, 0.13), scoop).lerp(Vector3(0.0, 0.4, 0.2), fling)
	Anim.hand(p, R, at + Vector3(-0.035, 0, 0), ROOT, 0.4)
	Anim.hand(p, L, at + Vector3(0.045, 0, 0.01), ROOT, 0.4)
	p[J.FACE] = Vector3(0, 0.4 + 0.5 * fling, 0.5)
	p[J.EXPR] = Vector3(5.0, 0, 0)

## Getting it full in the face: turned half away, a knee up, both forearms before the eyes, and laughing.
static func _splash_hit(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var c := r.ph
	var hit := Anim.hill(c, 0.05, 0.2, 0.6, 0.85)
	p[J.HIPS] = Vector3(0, -0.02 * hit, -0.02 * hit)
	p[J.HIPR] = Vector3(0, 0.5 * hit, 0)
	p[J.CHEST] = Vector3(0.25 * hit, 0.5 * hit, 0.1 * hit)
	p[J.HEAD] = Vector3(0.3 * hit, 0.5 * hit, 0)
	Anim.reach(p, L, Vector3(0.02, 0.42, 0.16), hit, CHEST, 0.6)
	Anim.reach(p, R, Vector3(-0.07, 0.38, 0.15), hit, CHEST, 0.6)
	p[J.FOOT_R] = Vector3(0, 0.035 * hit, -0.02 * hit)
	p[J.LEG_R] = Vector3(0.4 * hit, 0, 0.2 * hit)
	p[J.FACE] = Vector3(hit, 0.8, 0.6)
	p[J.EXPR] = Vector3(5.0, 1.0, 0)

## Sitting at the edge with the legs out and the feet in the water, leaning back on the hands and kicking a little.
static func _feet_in(p: PackedVector3Array, _r: Anim.Rig, t: float, _k: float) -> void:
	Anim.seat(p, Anim.LEGS_OUT)
	var a := t * 2.6
	var kl := maxf(0.0, sin(a))
	var kr := maxf(0.0, -sin(a))
	p[J.CHEST] = Vector3(-0.2, sin(t * 0.5) * 0.1, 0)
	p[J.HEAD] = Vector3(0.12, sin(t * 0.4) * 0.35, 0)
	Anim.hand(p, L, Vector3(0.11, 0.0, -0.09), ROOT, 0.3)
	Anim.hand(p, R, Vector3(-0.11, 0.0, -0.09), ROOT, 0.3)
	p[J.FOOT_L] = Vector3(0.014, kl * 0.03, 0.066)
	p[J.LEG_L] = Vector3(-1.0 + 0.5 * kl, 0.25, 0.2)
	p[J.FOOT_R] = Vector3(-0.014, kr * 0.03, 0.066)
	p[J.LEG_R] = Vector3(-1.0 + 0.5 * kr, 0.25, 0.2)

## Out of the water: the head shaken like a dog's, the wet cloth wrung out at the hip, then the arms held wide to the sun.
static func _dry_off(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 5.0
	var shake := Anim.hill(c, 0.0, 0.2, 1.0, 1.3)
	var wring := Anim.hill(c, 1.3, 1.7, 3.0, 3.4)
	var sun := Anim.hill(c, 3.4, 3.9, 4.7, 5.0)
	var tw := sin(t * 5.0) * 0.012
	p[J.HIPS] = Vector3(0, -0.02 * wring, 0)
	p[J.CHEST] = Vector3(0.2 * shake + 0.45 * wring - 0.12 * sun, 0.3 * wring, 0)
	p[J.HEAD] = Vector3(0.15 * shake + 0.2 * wring - 0.4 * sun, sin(t * 17.0) * 0.4 * shake, sin(t * 13.0) * 0.15 * shake)
	p[J.ARM_L] = Vector3(0.2 * sun, 0, 0.1 + 1.25 * sun)
	p[J.ARM_R] = Vector3(0.2 * sun, 0, 0.1 + 1.25 * sun)
	Anim.reach(p, L, Vector3(-0.02, 0.15 + tw, 0.11), wring, HIPS, 0.4)
	Anim.reach(p, R, Vector3(-0.07, 0.13 - tw, 0.11), wring, HIPS, 0.4)
	p[J.FACE] = Vector3(maxf(shake, sun), 0, 0.3)
	p[J.EXPR] = Vector3(1.0, 0, 0)
