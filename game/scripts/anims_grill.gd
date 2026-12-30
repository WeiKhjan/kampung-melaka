class_name AnimsGrill
extends RefCounted
## The cook of the Seaside Grill at the charcoal pit (ModelsPlay.ikan_bakar): the fish turned in its clamp of split bamboo,
## brushed with marinade, the coals fanned, the fish slid onto a banana leaf and set down before the guests.
## The pit stands before the cook: its bars are 0.175 above the feet, its middle 0.28 ahead. The cook's own fish is held by
## the figure in every one of these, so that hands and bars always meet (the model leaves its place on the bars free).

const J := Anim.J
const L := Anim.L
const R := Anim.R
const ROOT := Anim.ROOT
const HEAD := Anim.HEAD
const GRIP := Vector3(-0.045, 0.186, 0.15)       # the handle of the clamp when it lies on the bars
const FLAT := 1.5708                             # ... and it points straight ahead

const DISH_YAW := 1.04
const LEAF_OFFSET := Vector3(0, 0, 0.07)   # the left hand holds the near rim
const FISH_AT := 0.146                    # centre along the bamboo

static func install() -> void:
	var slots := {"grill_clamp": "r", "grill_clamp0": "r", "grill_brush": "r", "grill_bowl": "l", "leaf_fish": "both", "leaf_bare": "l", "leaf_plated": "l"}
	for id: String in slots:
		Anim.register_item(id, _item.bind(id), slots[id])
	Anim.register("grill_turn", {"fn": _turn, "len": 6.0, "items": {"r": "grill_clamp"}, "face": "focus"})
	Anim.register("grill_baste", {"fn": _baste, "len": 5.0, "items": {"r": "grill_brush", "l": "grill_bowl", "prop": "grill_clamp"}, "face": "calm"})
	Anim.register("grill_fan", {"fn": _fan, "len": 6.0, "items": {"r": "palm_fan", "prop": "grill_clamp"}, "face": "focus"})
	Anim.register("grill_plate", {"fn": _plate, "loop": false, "len": 5.0, "items": {"r": "grill_clamp", "l": "leaf_bare"}, "face": "happy"})
	Anim.register("grill_serve", {"fn": _serve, "loop": false, "len": 6.0, "items": {"prop": "leaf_fish"}, "face": "happy"})

# ---------- what is held ----------

static func _item(id: String) -> ArrayMesh:
	var b := MB.new()
	match id:
		"grill_clamp", "grill_clamp0":   # the handle at the origin, the fish from 0.06 to 0.23 up the shaft
			clamp_(b, id == "grill_clamp")
		"grill_brush":   # a stalk of lemongrass, its end beaten soft
			b.cyl(0.006, 0.0075, 0.13, 0, -0.03, 0, Color(0.72, 0.8, 0.42), MB.BAMBOO, 6)
			b.cyl(0.014, 0.007, 0.03, 0, 0.1, 0, Color(0.93, 0.86, 0.6), MB.BAMBOO, 7)
		"grill_bowl":   # marinade of turmeric and chilli
			b.lathe(PackedVector2Array([Vector2(0.012, -0.012), Vector2(0.03, 0.0), Vector2(0.04, 0.022), Vector2(0.036, 0.022), Vector2(0.026, 0.006)]), 0, 0, 0.02, Color(0.6, 0.36, 0.24), MB.GLAZE, 10)
			b.cyl(0.034, 0.034, 0.001, 0, 0.016, 0.02, Color(0.86, 0.42, 0.1), MB.COL, 10)
		"leaf_fish", "leaf_bare", "leaf_plated":
			b.base = Transform3D(Basis(Vector3.UP, DISH_YAW), Vector3.ZERO if id == "leaf_fish" else LEAF_OFFSET)
			_dish(b, id != "leaf_bare")
	b.pattern(0, 2.0)   # (small in the hand: the grain is as fine)
	return b.build()

## One ikan bakar throughout, centred on the origin. The diagonal cuts brown on both sides.
static func _fish(b: MB) -> void:
	Models._w_fish(b, 0, -0.008, -0.085, 0.17, Color(0.84, 0.4, 0.12), true, 0.5)
	for side: float in [-1.0, 1.0]:
		for i in 3:
			var z := -0.008 + i * 0.021
			var y := side * (0.0071 if i == 0 else 0.008)
			Models._w_poly(b, PackedVector3Array([Vector3(-0.01, y, z - 0.009), Vector3(0.01, y, z + 0.002),
				Vector3(0.01, y, z + 0.0075), Vector3(-0.01, y, z - 0.004)]), Color(0.31, 0.105, 0.035), MB.COL, Vector3.UP * side)

## A cut banana leaf on a woven plate, curling up at the sides. The lime and chilli sit clear of the clamp.
static func _dish(b: MB, full: bool) -> void:
	b.cyl(0.098, 0.078, 0.012, 0, -0.012, 0, Color(0.73, 0.5, 0.23), MB.WEAVE, 16)
	b.torus(0.096, 0.004, 0, 0.001, 0, Color(0.95, 0.72, 0.38), MB.WEAVE, 16, 4)
	for side: float in [-1.0, 1.0]:
		var tip := Vector3(0, 0.003, 0.094)
		var tail := Vector3(0, 0.003, -0.094)
		var top := Vector3(0.071 * side, 0.011, 0.06)
		var low := Vector3(0.068 * side, 0.011, -0.066)
		var edge := Vector3(0.086 * side, 0.018, 0.002)
		Models._w_poly(b, PackedVector3Array([tail, tip, top, low]), Color(0.21, 0.49 + 0.04 * side, 0.16), MB.COL, Vector3.UP)
		Models._w_poly(b, PackedVector3Array([low, top, edge]), Color(0.36, 0.62, 0.16), MB.COL, Vector3.UP)
		for i in 6:
			var stem := tail.lerp(tip, 0.1 + i * 0.13) + Vector3.UP * 0.001
			var end := low.lerp(top, 0.06 + i * 0.18) + Vector3.UP * 0.001
			Models._w_poly(b, PackedVector3Array([stem, end, stem + Vector3(0, 0, 0.004)]), Color(0.46, 0.68, 0.22), MB.COL, Vector3.UP)
	b.tube(PackedVector3Array([Vector3(0, 0.002, -0.093), Vector3(0, 0.003, 0.093)]), 0.003, Color(0.63, 0.76, 0.3), MB.COL, 4, 0.001)
	var lime := Vector3(-0.049, 0.022, 0.027)
	b.cyl(0.02, 0.013, 0.014, lime.x, 0.008, lime.z, Color(0.43, 0.66, 0.08), MB.PEEL, 9)
	Models._w_disc(b, lime + Vector3.UP * 0.001, Vector3.UP, 0.016, Color(0.96, 0.93, 0.4))
	b.tube(PackedVector3Array([Vector3(0.044, 0.015, -0.023), Vector3(0.056, 0.017, -0.009), Vector3(0.051, 0.014, 0.038)]), 0.008, Color(0.89, 0.09, 0.03), MB.GLAZE, 6, 0.001)
	if full:
		b.base.origin.y += 0.014
		_fish(b)

## A fish between two halves of a split bamboo, tied at the end; along +y from the handle at the origin.
static func clamp_(b: MB, fish := true) -> void:
	var cane := Color(0.84, 0.7, 0.4)
	for s: float in [-1.0, 1.0]:
		b.tube(PackedVector3Array([Vector3(0, -0.03, 0), Vector3(0, 0.05, 0), Vector3(0, 0.1, 0.012 * s), Vector3(0, 0.2, 0.012 * s), Vector3(0, 0.25, 0)]), 0.0055, cane, MB.BAMBOO, 5)
	for y: float in [0.055, 0.238]:
		b.cyl(0.0095, 0.0095, 0.012, 0, y, 0, Color(0.5, 0.36, 0.2), MB.ROPE, 6)
	if fish:   # flat between the two halves, its back to one side
		var was := b.base
		b.base = was * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, FISH_AT, 0))
		_fish(b)
		b.base = was

# ---------- movement ----------

static func _lie(tilt: float, roll: float) -> Vector3:   # the clamp leaning forward by `tilt`, turned about its own length
	return (Quaternion(Vector3.RIGHT, tilt) * Quaternion(Vector3.UP, roll)).get_euler()

static func _stand(p: PackedVector3Array, r: Anim.Rig, t: float, lean: float) -> void:
	var sway := sin(t * 1.1)
	AnimsWork._feet(p, r, 0.014, 0.014)
	p[J.HIPS] = Vector3(sway * 0.005, -0.006, 0)
	p[J.HIPR] = Vector3(0.05, 0, sway * 0.02)
	p[J.CHEST] = Vector3(lean, 0, -sway * 0.03)
	p[J.HEAD] = Vector3(0.05, 0, sway * 0.04)

## The cook's own fish lying on the bars while the hands do something else.
static func _on_bars(p: PackedVector3Array) -> void:
	p[J.PROP_P] = GRIP
	p[J.PROP_R] = Vector3(FLAT, 0, 0)

## The clamp is lifted off the bars, turned over in the air and laid down again; a sniff, a nod.
static func _turn(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 6.0
	var up := Anim.hill(c, 0.6, 1.5, 2.5, 3.4)
	var over := Anim.seg(c, 1.4, 2.6)
	var sniff := Anim.hill(c, 3.6, 4.1, 4.9, 5.5)
	_stand(p, r, t, 0.2 - up * 0.08 + sniff * 0.12)
	p[J.HEAD].x += 0.08 - up * 0.06
	Anim.hand(p, R, GRIP + Vector3(-0.004, 0.06, -0.008) * up, ROOT, 0.35)
	p[J.ITEM_R] = _lie(FLAT - up * 0.5, PI * (float(int(t / 6.0) % 2) + over))
	Anim.hand(p, L, Vector3(0.085, 0.19, 0.13).lerp(Vector3(0.05, 0.23, 0.15), up), ROOT, 0.45)
	AnimsWork._fit(p, r)
	p[J.FACE] = Vector3(sniff * 0.8, 0, sniff * 0.6)
	p[J.EXPR].x = 1.0 if sniff > 0.3 else 0.0

## The brush dips into the bowl and strokes along the fish: three times, then a dip again.
static func _baste(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 5.0
	var dip := 1.0 - Anim.hill(c, 0.9, 1.4, 4.2, 4.8)
	# Broad first pass, two shorter strokes on the return. Follow the brush with the eyes.
	var phase := clampf((c - 1.4) / 2.8, 0.0, 1.0)
	var s := sin(TAU * (2.5 * phase + 0.5 * phase * phase)) * (1.0 - dip)
	var sweep := cos(phase * TAU * 1.5) * (1.0 - dip)
	_stand(p, r, t, 0.24 - dip * 0.08)
	p[J.HEAD] = Vector3(0.1 - s * 0.04, dip * 0.22 + sweep * 0.09, sweep * 0.035)
	var bowl := Vector3(0.07, 0.215, 0.135)
	Anim.hand(p, L, bowl, ROOT, 0.45)
	Anim.hand(p, R, Vector3(-0.045 + sweep * 0.012, 0.263 - s * 0.009, 0.165 + s * 0.032).lerp(Vector3(-0.005, 0.3, 0.115), dip), ROOT, 0.4)
	p[J.ITEM_R] = AnimsWork._mix(Vector3(2.18 - s * 0.09, 0, 0), AnimsWork._aim(Vector3(0.07, -0.07, 0.03)), dip)
	_on_bars(p)
	AnimsWork._fit(p, r)
	p[J.EXPR].x = 1.0

## The palm-leaf fan low over the coals, quick and even; then the smoke comes round and the sweat is wiped away.
static func _fan(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 6.0
	var rest := Anim.hill(c, 4.0, 4.4, 5.4, 5.9)
	# A flurry as the coals catch, then two broader sweeps. Ease back in after wiping the brow.
	var rush := Anim.hill(c, 0.1, 0.9, 1.8, 2.55)
	var beats := 7.0 + float((int(t / 6.0) + r.seed) % 2)
	var f := sin(TAU * (beats * c / 4.4 + 0.45 * rush)) * Anim.hill(c, 0.0, 0.32, 4.0, 4.4)
	_stand(p, r, t, 0.26 - rest * 0.2)
	p[J.CHEST].y = 0.055 * f - rest * 0.1
	p[J.HEAD] += Vector3(-0.1 * rest, 0.23 * rest - rush * 0.09, -0.1 * rest)
	Anim.hand(p, R, Vector3(-0.1, 0.215 + f * 0.01, 0.15), ROOT, 0.4)
	p[J.ITEM_R] = Vector3(1.2 + f * 0.4, 0.35, 0)
	Anim.hand(p, L, Vector3(0.085, 0.19, 0.125), ROOT, 0.45)
	_on_bars(p)
	AnimsWork._fit(p, r)
	p[J.FACE] = Vector3(0.15, 0.1, -0.2)
	AnimsWork._brow(p, r, L, t, rest)

## The fish leaves the bars, the clamp opens over the leaf in the other hand, and there it lies.
static func _plate(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 5.0
	var across := Anim.hill(c, 0.75, 1.94, 2.6, 3.68)
	var lift := Anim.hill(c, 0.36, 0.96, 3.42, 3.98)
	var lower := Anim.hill(c, 1.68, 2.26, 2.36, 2.9)
	var present := Anim.seg(c, 3.28, 4.18)
	var nod := Anim.bump(c, 4.05, 4.8)
	_stand(p, r, t, 0.2 - across * 0.12 - present * 0.13)
	p[J.HEAD] = Vector3(0.12 + lower * 0.06 - present * 0.18 + nod * 0.12, across * 0.23 + present * 0.14, present * 0.08)
	var plate := Vector3(0.087 - present * 0.056, 0.201 + present * 0.035, 0.125 + present * 0.022)
	Anim.hand(p, L, plate, ROOT, 0.45)
	# Rotate the whole clamp in the plane of the leaf. Its midpoint and the plated fish coincide at release.
	var yaw := DISH_YAW * across
	var target := plate + LEAF_OFFSET + Vector3.UP * (0.014 + 0.051 * (1.0 - lower))
	var grip := GRIP.lerp(target - Basis(Vector3.UP, yaw) * Vector3(0, 0, FISH_AT), across)
	grip.y += 0.08 * lift * (1.0 - across)
	Anim.hand(p, R, grip, ROOT, 0.4)
	p[J.ITEM_R] = Vector3(FLAT, yaw, 0)
	AnimsWork._fit(p, r)
	r.show("r", "grill_clamp" if c < 2.3 else "grill_clamp0")
	r.show("l", "leaf_bare" if c < 2.3 else "leaf_plated")
	AnimsWork._smile(p, present)

## The leaf of fish is set down on the low table ahead, and an open hand says: eat while it is hot.
static func _serve(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 6.0
	var down := Anim.seg(c, 0.2, 1.4)
	var free := Anim.seg(c, 1.5, 2.2)
	var bend := down * (1.0 - free * 0.8)
	AnimsWork._feet(p, r, 0.012, 0.016)
	p[J.HIPS] = Vector3(0, -0.004 - bend * 0.034, -bend * 0.006)
	p[J.HIPR] = Vector3(0.26 * bend, 0, 0)
	p[J.CHEST] = Vector3(0.05 + 0.4 * bend, 0, 0)
	p[J.HEAD] = Vector3(0.02 - bend * 0.14, 0, free * 0.08)
	var at := Vector3(0, 0.215, 0.17).lerp(Vector3(0, 0.152, 0.275), down)
	p[J.PROP_P] = at
	Anim.hand(p, Anim.BOTH, at + Vector3(0.09, 0.0, -0.02), ROOT, 0.4)
	AnimsWork._go(p, r, R, Vector3(-0.13, 0.24 + sin(t * 2.0) * 0.008, 0.14), Anim.CHEST, free, 0.25)
	AnimsWork._go(p, r, L, Vector3(0.03, 0.215, 0.11), Anim.CHEST, free, 0.45)
	p[J.HND_R] = Vector3(-0.3, 0, 1.2) * free
	AnimsWork._fit(p, r)
	AnimsWork._smile(p, 1.0)
	if free > 0.5:
		Anim.talk(p, t)
