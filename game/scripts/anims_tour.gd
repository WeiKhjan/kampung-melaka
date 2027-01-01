class_name AnimsTour
extends RefCounted
## What visitors do along the route of a place (scripts/tours.gd): in the sea, on the sand, among the tea.
## Same rules as the other anims_*.gd files (see anim.gd).
##   in the water   swim, goggle_dive, float_back, tread, splash
##   in a boat      sail
##   on the beach   sunbathe, sandcastle, shell_pick
##   in the hills   tea_pick

const J := Anim.J
const L := Anim.L
const R := Anim.R
const BOTH := Anim.BOTH
const ROOT := Anim.ROOT
const HEAD := Anim.HEAD
const HIPS := Anim.HIPS
const CHEST := Anim.CHEST

static func install() -> void:
	Anim.register_item("dive_goggles", _item.bind("dive_goggles"), "head")
	Anim.register_item("sand_fort", _item.bind("sand_fort"), "prop")
	Anim.register_item("beach_mat", _item.bind("beach_mat"), "prop")
	Anim.register_item("tea_basket", _item.bind("tea_basket"), "back")
	Anim.register_item("shell_bag", _item.bind("shell_bag"), "l")
	Anim.register_item("tour_sail", _item.bind("tour_sail"), "prop")
	Anim.register("swim", {"fn": _swim, "len": 1.5, "lying": true, "face": "focus", "blend": 0.4})
	Anim.register("goggle_dive", {"fn": _goggle_dive, "len": 9.0, "lying": true, "items": {"head": "dive_goggles"}, "face": "calm", "blend": 0.5})
	Anim.register("float_back", {"fn": _float_back, "len": 6.0, "lying": true, "face": "happy", "blend": 0.6})
	Anim.register("tread", {"fn": _tread_water, "len": 1.8, "face": "happy", "blend": 0.4})
	Anim.register("splash", {"fn": _splash, "len": 2.4, "face": "laugh", "blend": 0.3})
	Anim.register("sunbathe", {"fn": _sunbathe, "len": 8.0, "lying": true, "items": {"prop": "beach_mat"}, "face": "calm", "blend": 0.6})
	Anim.register("sandcastle", {"fn": _sandcastle, "len": 4.0, "seated": true, "items": {"prop": "sand_fort"}, "face": "focus"})
	Anim.register("shell_pick", {"fn": _shell_pick, "len": 5.0, "items": {"l": "shell_bag"}, "face": "focus"})
	Anim.register("sail", {"fn": _sail, "len": 5.0, "seated": true, "items": {"prop": "tour_sail"}, "face": "happy"})
	Anim.register("tea_pick", {"fn": _tea_pick, "len": 2.6, "items": {"back": "tea_basket"}, "face": "focus"})

static func _item(id: String) -> ArrayMesh:
	var b := MB.new()
	var wood := Color(0.5, 0.33, 0.19)
	var cane := Color(0.82, 0.68, 0.4)
	match id:
		"dive_goggles":   # the sea people's goggles: two rings of carved wood with a pane in each, on a cord (stands on the crown)
			for s: float in [-1.0, 1.0]:
				b.torus(0.022, 0.008, s * 0.03, -0.16, 0.1, wood, MB.WOOD, 8, 4, Vector3(PI * 0.5, 0, 0))
				b.cyl(0.02, 0.02, 0.004, s * 0.03, -0.16, 0.103, Color(0.62, 0.84, 0.88), MB.GLAZE, 8, Vector3(PI * 0.5, 0, 0))
			b.torus(0.088, 0.004, 0, -0.16, 0.012, wood.darkened(0.3), MB.ROPE, 12, 3)
		"sand_fort":   # a sand fort in the making, in front of whoever squats at it
			var sand := Color(0.9, 0.82, 0.62)
			b.cyl(0.07, 0.1, 0.05, 0, 0, 0.2, sand, MB.EARTH, 9)
			b.cyl(0.035, 0.05, 0.05, 0, 0.05, 0.2, sand.lightened(0.05), MB.EARTH, 8)
			for k in 4:
				var a := TAU * k / 4.0 + 0.6
				b.cyl(0.016, 0.022, 0.04, cos(a) * 0.085, 0.03, 0.2 + sin(a) * 0.085, sand.darkened(0.04), MB.EARTH, 6)
			b.cyl(0.003, 0.003, 0.07, 0, 0.1, 0.2, wood, MB.WOOD, 4)
			b.box(0.035, 0.022, 0.002, 0.018, 0.146, 0.2, Color(0.8, 0.2, 0.16), MB.COTTON)
			b.sph(0.016, 0.13, 0.012, 0.12, Color(0.96, 0.9, 0.82), MB.COL, Vector3(1, 0.5, 1), 6, 3)
		"beach_mat":   # a pandan mat spread on the sand, under whoever lies on it
			var mat := Color(0.8, 0.7, 0.42)
			b.box(0.34, 0.006, 0.66, 0, 0, 0.0, mat, MB.WEAVE)
			for k in 3:
				b.box(0.34, 0.007, 0.03, 0, 0, -0.24 + k * 0.24, Color(0.72, 0.3, 0.24) if k != 1 else Color(0.24, 0.46, 0.4), MB.WEAVE)
		"tea_basket":   # the picker's basket on the back, its strap over the brow
			b.lathe(PackedVector2Array([Vector2(0.05, 0), Vector2(0.085, 0.1), Vector2(0.09, 0.17), Vector2(0.0, 0.17)]), 0, -0.1, -0.075, cane, MB.WEAVE, 10)
			b.sph(0.08, 0, 0.07, -0.075, Color(0.36, 0.62, 0.26), MB.PEEL, Vector3(1, 0.4, 1), 8, 4)
		"tour_sail":   # a perahu under a tanned lug sail, whoever steers it sitting aft
			b.at(0, -0.035, 0.3)
			Models._w_boat(b, MB.C("2f6f7a"), MB.C("e8d9a8"), 1.06)
			b.cyl(0.012, 0.016, 0.98, 0, 0.05, 0.14, wood, MB.WOOD, 5)
			# the sail: four cloths, each a little narrower than the one below, set a little across the boat
			var tan := MB.C("c0522c")
			for k in 4:
				b.box(0.012, 0.165, 0.62 - k * 0.07, -0.03, 0.26 + k * 0.165, 0.1 - k * 0.02, tan.lightened(0.07 * (k % 2)), MB.COTTON, Vector3(0, 0.35, 0))
			b.box(0.014, 0.03, 0.64, -0.03, 0.245, 0.1, MB.C("e2c98a"), MB.COTTON, Vector3(0, 0.35, 0))
			b.box(0.014, 0.022, 0.42, -0.03, 0.92, 0.04, wood.darkened(0.2), MB.WOOD, Vector3(0, 0.35, 0))
			b.box(0.004, 0.06, 0.13, 0, 1.0, 0.08, MB.C("d0a52a"), MB.COTTON)
			b.reset()
		"shell_bag":   # a little woven bag for what the tide left
			b.lathe(PackedVector2Array([Vector2(0.03, 0), Vector2(0.045, 0.04), Vector2(0.036, 0.08), Vector2(0.0, 0.08)]), 0, -0.1, 0, cane.darkened(0.1), MB.WEAVE, 8)
			b.tube(PackedVector3Array([Vector3(-0.034, -0.022, 0), Vector3(-0.01, 0.004, 0), Vector3(0.01, 0.004, 0), Vector3(0.034, -0.022, 0)]), 0.0045, cane.darkened(0.35), MB.ROPE, 4)   # the cord it hangs by
	b.pattern(0, 2.0)   # (small in the hand: the grain is as fine)
	return b.build()

## The crawl: face down in the water, one arm reaching as the other pulls, the body rolling a little with each stroke.
static func _swim(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var a := r.ph * TAU
	var s := sin(a)
	p[J.HIPS] = Vector3(0, 0.07 - Anim.HIP, -0.1)
	p[J.HIPR] = Vector3(1.4, s * 0.06, s * 0.2)
	p[J.CHEST] = Vector3(-0.16, 0, 0)
	p[J.HEAD] = Vector3(-0.95, s * 0.35, 0)
	Anim.arm(p, L, 1.75 + 1.3 * s, 0.22, 0.0, 0.2 + 0.5 * maxf(0.0, -cos(a)))
	Anim.arm(p, R, 1.75 - 1.3 * s, 0.22, 0.0, 0.2 + 0.5 * maxf(0.0, cos(a)))
	var kick := sin(a * 3.0) * 0.03
	p[J.FOOT_L] = Vector3(0, 0, kick)
	p[J.FOOT_R] = Vector3(0, 0, -kick)
	p[J.LEG_L] = Vector3(0.9, 0, 0)
	p[J.LEG_R] = Vector3(0.9, 0, 0)
	p[J.FACE].y = 0.3 * maxf(0.0, s)

## Floating face down with the goggles on, looking at the coral; now and then a duck under and back up with a find.
static func _goggle_dive(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 9.0
	var down := Anim.hill(c, 5.0, 5.8, 7.2, 8.0)
	var show := Anim.hill(c, 8.0, 8.3, 8.8, 9.0)
	var b := sin(t * 1.5)
	p[J.HIPS] = Vector3(0, 0.06 - Anim.HIP - down * 0.02 + b * 0.004, -0.1)
	p[J.HIPR] = Vector3(1.45 + down * 0.7 - show * 0.5, 0, b * 0.05)
	p[J.CHEST] = Vector3(-0.05, 0, 0)
	p[J.HEAD] = Vector3(-0.2 - show * 0.8, sin(t * 0.6) * 0.3 * (1.0 - down), 0)
	Anim.arm(p, L, 0.4 + down * 2.2 + show * 2.0, 0.5 - down * 0.4, 0.0, 0.3)
	Anim.arm(p, R, 0.4 + down * 2.2, 0.5 - down * 0.4, 0.0, 0.3)
	var kick := sin(t * (2.2 + down * 5.0)) * (0.018 + down * 0.02)
	p[J.FOOT_L] = Vector3(0.02, 0, kick)
	p[J.FOOT_R] = Vector3(-0.02, 0, -kick)
	p[J.LEG_L] = Vector3(0.9, 0, 0)
	p[J.LEG_R] = Vector3(0.9, 0, 0)

## On the back, arms out, looking at the sky.
static func _float_back(p: PackedVector3Array, _r: Anim.Rig, t: float, _k: float) -> void:
	var b := sin(t * TAU / 6.0)
	Anim.lie(p, 0.0, 0.075 + b * 0.004, 0.05)
	p[J.CHEST] = Vector3(-0.05 + b * 0.02, 0, 0)
	p[J.HEAD] = Vector3(-0.1, sin(t * 0.4) * 0.2, 0)
	var scull := sin(t * 2.0) * 0.12
	Anim.arm(p, L, 0.1, 1.2 + scull, 0.0, 0.1)
	Anim.arm(p, R, 0.1, 1.2 - scull, 0.0, 0.1)
	p[J.FOOT_L] = Vector3(0.03, 0, sin(t * 1.7) * 0.012)
	p[J.FOOT_R] = Vector3(-0.03, 0, -sin(t * 1.7) * 0.012)
	p[J.FACE].x = 0.5 + 0.5 * smoothstep(-0.2, 0.6, sin(t * 0.5))

## Upright in deep water: the hands scull at the surface, the head bobs.
static func _tread_water(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var a := r.ph * TAU
	p[J.HIPS] = Vector3(0, sin(a) * 0.008, 0)
	p[J.CHEST] = Vector3(0.06, sin(a * 0.5) * 0.08, 0)
	p[J.HEAD] = Vector3(-0.12, sin(t * 0.7) * 0.3, 0)
	Anim.arm(p, L, 0.75 + sin(a) * 0.12, 0.9 + cos(a) * 0.3, 0.0, 0.35)
	Anim.arm(p, R, 0.75 - sin(a) * 0.12, 0.9 - cos(a) * 0.3, 0.0, 0.35)
	p[J.FOOT_L] = Vector3(0.02, 0.02 + 0.02 * sin(a), 0.02 * cos(a))
	p[J.FOOT_R] = Vector3(-0.02, 0.02 - 0.02 * sin(a), -0.02 * cos(a))
	Anim.talk(p, t, 0.3)

## Standing in the shallows and throwing water at whoever is opposite.
static func _splash(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var c := r.ph
	var scoop := Anim.hill(c, 0.0, 0.25, 0.4, 0.55)
	var fling := Anim.hill(c, 0.4, 0.55, 0.75, 1.0)
	p[J.HIPS] = Vector3(0, -0.02 * scoop, 0)
	p[J.CHEST] = Vector3(0.5 * scoop - 0.25 * fling, 0, 0)
	p[J.HEAD] = Vector3(-0.3 * scoop + 0.1 * fling, 0, 0)
	Anim.arm(p, BOTH, 0.5 + 1.9 * fling, 0.2 + 0.2 * fling, 0.0, 0.5 - 0.4 * fling)
	p[J.FACE].y = 0.3 + 0.5 * fling

## Stretched out on a mat in the sun, hands behind the head, one knee up.
static func _sunbathe(p: PackedVector3Array, _r: Anim.Rig, t: float, _k: float) -> void:
	var b := sin(t * TAU / 4.0)
	Anim.lie(p, 0.0, 0.088, 0.1)
	p[J.CHEST] = Vector3(0.04 + b * 0.02, 0, 0)
	p[J.HEAD] = Vector3(0.12, sin(t * 0.3) * 0.15, 0)
	Anim.hand(p, L, Vector3(0.06, 0.5, -0.02), HEAD, 1.0)
	Anim.hand(p, R, Vector3(-0.06, 0.5, -0.02), HEAD, 1.0)
	p[J.FOOT_L] = Vector3(0.0, 0.05, 0.05)
	p[J.LEG_L] = Vector3(0.3, 0, 0.1)
	p[J.FOOT_R] = Vector3(0.0, 0.0, sin(t * 0.9) * 0.008)
	p[J.FACE].x = 0.85

## Squatting at a sand fort: scoop, pat, lean back to look.
static func _sandcastle(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	Anim.seat(p, Anim.SQUAT)
	var c := r.ph
	var pat := Anim.hill(c, 0.1, 0.2, 0.55, 0.65)
	var look := Anim.hill(c, 0.65, 0.75, 0.9, 1.0)
	p[J.CHEST] = Vector3(0.3 + 0.2 * pat - 0.25 * look, 0, 0)
	p[J.HEAD] = Vector3(0.25 - 0.3 * look, look * 0.2, 0)
	var tap := absf(sin(t * 9.0)) * 0.02 * pat
	Anim.hand(p, L, Vector3(0.05, 0.1 + tap, 0.2), ROOT, 0.3)
	Anim.hand(p, R, Vector3(-0.05, 0.12 - tap, 0.2), ROOT, 0.3)

## Wandering the tide line: bend, pick something up, look at it, into the bag.
static func _shell_pick(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var c := r.ph * 5.0
	var down := Anim.hill(c, 0.6, 1.2, 1.7, 2.2)
	var look := Anim.hill(c, 2.2, 2.6, 3.4, 3.8)
	var bag := Anim.hill(c, 3.8, 4.1, 4.4, 4.8)
	p[J.HIPS] = Vector3(0, -0.07 * down, -0.02 * down)
	p[J.CHEST] = Vector3(0.9 * down + 0.1 * look, 0.2 * bag, 0)
	p[J.HEAD] = Vector3(0.3 * down + 0.35 * look, 0.25 * bag, 0)
	Anim.reach(p, R, Vector3(-0.05, 0.02, 0.16), down, ROOT, 0.2)
	Anim.reach(p, R, Vector3(-0.02, 0.3, 0.14), look, CHEST, 0.3)
	Anim.reach(p, R, Vector3(0.1, 0.17, 0.08), bag, CHEST, 0.3)
	Anim.hand(p, L, Vector3(0.13, 0.17, 0.06), CHEST, 0.3)

## Plucking the top leaves off the row in front with both hands, and a handful over the shoulder into the basket.
static func _tea_pick(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph
	var toss := Anim.hill(c, 0.7, 0.8, 0.88, 1.0)
	var pl := absf(sin(t * 7.0)) * (1.0 - toss)
	p[J.CHEST] = Vector3(0.32 - 0.2 * toss, 0.12 * sin(c * TAU), 0)
	p[J.HEAD] = Vector3(0.22 - 0.2 * toss, 0, 0)
	Anim.hand(p, L, Vector3(0.07, 0.17 + pl * 0.02, 0.2), CHEST, 0.4)
	Anim.hand(p, R, Vector3(-0.07 + 0.02 * sin(t * 3.0), 0.19 - pl * 0.02, 0.2), CHEST, 0.4)
	Anim.reach(p, R, Vector3(-0.1, 0.36, -0.06), toss, CHEST, 0.9)

## Sitting aft in a perahu under sail: one hand on the steering paddle over the quarter, the other holding the sheet,
## leaning out a little as she heels, a look up at the sail now and then.
static func _sail(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	Anim.seat(p, Anim.CROSSED)
	var heel := sin(t * TAU / 5.0)
	var up := Anim.hill(r.ph, 0.55, 0.65, 0.8, 0.9)
	p[J.CHEST] = Vector3(0.05 - 0.1 * up, -0.25 + 0.1 * heel, 0.1 * heel)
	p[J.HEAD] = Vector3(-0.1 - 0.4 * up, 0.3 - 0.2 * up, 0)
	Anim.hand(p, R, Vector3(-0.16, 0.1, -0.1), CHEST, 0.3)
	Anim.hand(p, L, Vector3(0.1, 0.2 + 0.02 * heel, 0.18), CHEST, 0.3)
