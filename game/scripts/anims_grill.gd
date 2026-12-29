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

static func install() -> void:
	for id: String in {"grill_clamp": "r", "grill_clamp0": "r", "grill_brush": "r", "grill_bowl": "l", "leaf_fish": "both", "leaf_bare": "l"}:
		Anim.register_item(id, _item.bind(id), {"grill_bowl": "l", "leaf_fish": "both", "leaf_bare": "l"}.get(id, "r"))
	Anim.register("grill_turn", {"fn": _turn, "len": 6.0, "items": {"r": "grill_clamp"}, "face": "focus"})
	Anim.register("grill_baste", {"fn": _baste, "len": 5.0, "items": {"r": "grill_brush", "l": "grill_bowl", "prop": "grill_clamp"}, "face": "calm"})
	Anim.register("grill_fan", {"fn": _fan, "len": 6.0, "items": {"r": "palm_fan", "prop": "grill_clamp"}, "face": "focus"})
	Anim.register("grill_plate", {"fn": _plate, "len": 5.0, "items": {"r": "grill_clamp", "l": "leaf_bare"}, "face": "happy"})
	Anim.register("grill_serve", {"fn": _serve, "len": 6.0, "items": {"prop": "leaf_fish"}, "face": "happy"})

# ---------- what is held ----------

static func _item(id: String) -> ArrayMesh:
	var b := MB.new()
	match id:
		"grill_clamp", "grill_clamp0":   # the handle at the origin, the fish from 0.06 to 0.23 up the shaft
			clamp_(b, id == "grill_clamp")
		"grill_brush":   # a stalk of lemongrass, its end beaten soft
			b.cyl(0.006, 0.0075, 0.13, 0, -0.03, 0, Color(0.72, 0.8, 0.42), MB.COL, 6)
			b.cyl(0.014, 0.007, 0.03, 0, 0.1, 0, Color(0.93, 0.86, 0.6), MB.COL, 7)
		"grill_bowl":   # marinade of turmeric and chilli
			b.lathe(PackedVector2Array([Vector2(0.012, -0.012), Vector2(0.03, 0.0), Vector2(0.04, 0.022), Vector2(0.036, 0.022), Vector2(0.026, 0.006)]), 0, 0, 0.02, Color(0.6, 0.36, 0.24), MB.GLAZE, 10)
			b.cyl(0.034, 0.034, 0.001, 0, 0.016, 0.02, Color(0.86, 0.42, 0.1), MB.COL, 10)
		"leaf_fish", "leaf_bare":   # a banana leaf on a woven plate
			var z := 0.0 if id == "leaf_fish" else 0.07
			b.cyl(0.1, 0.08, 0.012, 0, -0.012, z, Color(0.78, 0.62, 0.36), MB.WEAVE, 12)
			b.cyl(0.088, 0.088, 0.003, 0, 0.0, z, Color(0.3, 0.58, 0.24), MB.COL, 9)
			if id == "leaf_fish":
				for x: float in [-0.032, 0.034]:
					Models._w_fish(b, x, 0.006, z - 0.01, 0.13, Color(0.8, 0.56, 0.3), true)
				b.sph(0.013, 0.0, 0.01, 0.072, Color(0.62, 0.8, 0.24), MB.COL, Vector3.ONE, 6, 4)
	return b.build()

## A fish between two halves of a split bamboo, tied at the end; along +y from the handle at the origin.
static func clamp_(b: MB, fish := true) -> void:
	var cane := Color(0.84, 0.7, 0.4)
	for s: float in [-1.0, 1.0]:
		b.tube(PackedVector3Array([Vector3(0, -0.03, 0), Vector3(0, 0.05, 0), Vector3(0, 0.1, 0.012 * s), Vector3(0, 0.2, 0.012 * s), Vector3(0, 0.25, 0)]), 0.0055, cane, MB.COL, 5)
	for y: float in [0.055, 0.238]:
		b.cyl(0.0095, 0.0095, 0.012, 0, y, 0, Color(0.5, 0.36, 0.2), MB.COL, 6)
	if fish:   # flat between the two halves, its back to one side
		var was := b.base
		b.base = was * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.1, -0.005))
		Models._w_fish(b, 0, 0, 0, 0.17, Color(0.72, 0.46, 0.22), true, 0.5)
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
	var s := sin((c - 1.4) * TAU * 1.05) * (1.0 - dip)
	_stand(p, r, t, 0.24 - dip * 0.08)
	p[J.HEAD] = Vector3(0.1, dip * 0.22, 0)
	var bowl := Vector3(0.07, 0.215, 0.135)
	Anim.hand(p, L, bowl, ROOT, 0.45)
	Anim.hand(p, R, Vector3(-0.055, 0.262, 0.165 + s * 0.03).lerp(Vector3(-0.005, 0.3, 0.115), dip), ROOT, 0.4)
	p[J.ITEM_R] = AnimsWork._mix(Vector3(2.25 + s * 0.12, 0, 0), AnimsWork._aim(Vector3(0.07, -0.07, 0.03)), dip)
	_on_bars(p)
	AnimsWork._fit(p, r)
	p[J.EXPR].x = 1.0

## The palm-leaf fan low over the coals, quick and even; then the smoke comes round and the sweat is wiped away.
static func _fan(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 6.0
	var rest := Anim.hill(c, 4.0, 4.4, 5.4, 5.9)
	var f := sin(t * 13.0) * (1.0 - rest)
	_stand(p, r, t, 0.26 - rest * 0.2)
	p[J.CHEST].y = 0.06 * f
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
	var over := Anim.hill(c, 0.6, 1.6, 2.9, 3.7)
	var show_ := Anim.hill(c, 3.4, 3.9, 4.6, 5.0)
	_stand(p, r, t, 0.2 - over * 0.12 - show_ * 0.1)
	p[J.HEAD] = Vector3(0.12 - show_ * 0.12, over * 0.2, show_ * 0.08)
	Anim.hand(p, L, Vector3(0.075, 0.2 + show_ * 0.03, 0.125), ROOT, 0.45)
	Anim.hand(p, R, GRIP.lerp(Vector3(-0.075, 0.262, 0.13), over), ROOT, 0.4)
	p[J.ITEM_R] = AnimsWork._mix(Vector3(FLAT, 0, 0), AnimsWork._aim(Vector3(0.15, -0.02, 0.09)), over)
	AnimsWork._fit(p, r)
	r.show("r", "grill_clamp" if c < 2.3 else "grill_clamp0")
	AnimsWork._smile(p, show_)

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
