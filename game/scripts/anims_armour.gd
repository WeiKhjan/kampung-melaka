class_name AnimsArmour
extends RefCounted
## The work of the Armourer's Shed, the fitting of a warrior, and how a shield is borne. Written as anims_work.gd writes
## its own (the figure at the origin, facing +z, +x its left hand).
##
##   scrape_hide    long strokes down a hide stretched on its frame, the frame at the left hand so that the hide, the knife
##                  and the scraper are all seen; after three strokes the palm feels over what is clean.
##   lace_plates    seated on the ground: an awl through the hide, a strand of rattan drawn through and up to the full
##                  length of the arm, pulled tight; the panel of horn plates in the left hand.
##   fit_cuirass    the cuirass on its post: three taps of the mallet on one side, two on the other, then it is turned
##                  round between the hands and looked over.
##   offer_cuirass, tie_armour   the armourer beside a warrior: holds the cuirass out, then ties the lacing down the side,
##   be_fitted                   ... and the warrior, who stands with the arms out and looks down at it.
##   watch_shield   on watch: the shield before the left side, the spear grounded.
##   parry_shield   a blow taken on the shield (as short as "parry", which it stands in for).
##
## Each brings its own work piece, so that it can be looked at by itself (--sheet); at the shed the routines say prop=none
## and the building's own frame, post and cuirass stand in those places (ModelsArmour, ArmourScene).

const J := Anim.J
const L := Anim.L
const R := Anim.R
const BOTH := Anim.BOTH
const ROOT := Anim.ROOT
const CHEST := Anim.CHEST

const NONE := Vector3(0.001, 0.001, 0.001)
const SCRAPE_LEN := 6.0
const LACE_LEN := 6.4
const FIT_LEN := 7.0
const OFFER_LEN := 2.0        # the cuirass held out; then it is on the warrior
const TIE_LEN := 3.2

const ITEMS := {"hide_knife": "r", "hide_set": "prop", "bits_hide": "prop2", "awl": "r", "lace_panel": "l", "lace_strand": "prop2",
	"fit_post": "prop", "fit_cuirass": "prop2", "cuirass_held": "both",
	"perisai": "l", "perisai_back": "back", "utar": "l", "utar_back": "back", "lembing_panjang": "r"}

static func install() -> void:
	for id: String in ITEMS:
		Anim.register_item(id, _item.bind(id), ITEMS[id])
	Anim.register("scrape_hide", {"fn": _scrape, "len": SCRAPE_LEN, "items": {"r": "hide_knife", "prop": "hide_set", "prop2": "bits_hide"}, "face": "focus"})
	Anim.register("lace_plates", {"fn": _lace, "len": LACE_LEN, "seated": true, "items": {"r": "awl", "l": "lace_panel", "prop2": "lace_strand"}, "face": "focus"})
	Anim.register("fit_cuirass", {"fn": _fit, "len": FIT_LEN, "items": {"r": "mallet", "prop": "fit_post", "prop2": "fit_cuirass"}, "face": "focus"})
	Anim.register("offer_cuirass", {"fn": _offer, "len": OFFER_LEN, "loop": false, "items": {"both": "cuirass_held"}, "face": "calm"})
	Anim.register("tie_armour", {"fn": _tie, "len": TIE_LEN, "items": {"prop2": "lace_strand"}, "face": "focus"})
	Anim.register("be_fitted", {"fn": _fitted, "len": 6.4, "items": {}, "face": "calm"})
	Anim.register("watch_shield", {"fn": _watch, "len": 8.0, "items": {"r": "spear", "l": "perisai"}, "face": "calm"})
	Anim.register("parry_shield", {"fn": _parry, "len": 0.4, "items": {"r": "@weapon", "l": "perisai"}, "face": "focus", "blend": 0.04})

# ---------- tools and work pieces ----------

static func _item(id: String) -> ArrayMesh:
	var b := MB.new()
	match id:
		"hide_knife":   # a broad curved scraper across the end of a short handle, its edge toward +z
			b.tube(PackedVector3Array([Vector3(0, -0.035, 0), Vector3(0, 0.02, 0), Vector3(0, 0.05, 0)]), 0.0105, ModelsArmour.WL, MB.WOOD, 7)
			b.torus(0.011, 0.004, 0, 0.05, 0, ModelsArmour.RATTAN, MB.ROPE, 7, 3)
			b.extrude(PackedVector2Array([Vector2(-0.012, 0.05), Vector2(0.012, 0.05), Vector2(0.04, 0.07), Vector2(0.044, 0.092), Vector2(0.0, 0.102), Vector2(-0.044, 0.092), Vector2(-0.04, 0.07)]), 0.007, 0, 0, 0, ModelsArmour.PLATE, MB.GOLD)
		"hide_set":   # the frame with its hide, as it stands at the shed
			b.base = frame_local()
			ModelsArmour.hide_frame(b, 0.42, 0.5, 0.6)
			b.reset()
		"bits_hide":   # scrapings: thin curls
			AnimsWork._bits(b, ModelsArmour.RAW2.lightened(0.25), 7, 0.13, Vector3(1.5, 0.35, 0.8), MB.LEATHER)
		"awl":
			b.sph(0.0125, 0, -0.008, 0, ModelsArmour.HORN2, MB.WOOD, Vector3(1, 1.5, 1), 7, 5)
			b.cyl(0.001, 0.0048, 0.06, 0, 0.008, 0, ModelsArmour.PLATE, MB.GOLD, 6)
		"lace_panel":   # the front of a cuirass in the making: hide, plates of horn on its lower half, held at its left edge
			var w := 0.17
			b.box(w, 0.142, 0.008, -w * 0.5 + 0.018, -0.07, 0.0, ModelsArmour.HIDE, MB.LEATHER)
			b.box(w + 0.006, 0.142, 0.004, -w * 0.5 + 0.018, -0.0695, -0.006, ModelsArmour.KAPOK, MB.COTTON)
			for r in 3:
				for c in 4:
					if r == 2 and c < 2:
						continue   # (still to come)
					var x := -w + 0.036 + c * 0.0415
					b.box(0.036, 0.037, 0.007, x, -0.062 + 0.0435 * r, 0.006, ModelsArmour.HORN.lerp(ModelsArmour.HORN2, 0.62 if (r + c) % 2 == 0 else 0.15), MB.PEEL)
				b.tube(PackedVector3Array([Vector3(-w + 0.014, -0.0225 + 0.0435 * r, 0.011), Vector3(0.012, -0.0225 + 0.0435 * r, 0.011)]) if r < 2 else PackedVector3Array([Vector3(-0.06, 0.063, 0.011), Vector3(0.012, 0.063, 0.011)]), 0.0032, ModelsArmour.RATTAN, MB.ROPE, 4)
		"lace_strand":   # split rattan, one unit down (stretched between the work and the hand)
			b.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0, -1, 0)]), 0.0044, ModelsArmour.RATTAN, MB.ROPE, 4, -1.0, 0.2, false)
		"fit_post":
			b.at(0, 0, ModelsArmour.POST_D)
			ModelsArmour.post(b)
			b.reset()
		"fit_cuirass":
			ModelsArmour.cuirass(b, 1)
		"cuirass_held":   # between two hands, at half its height
			b.at(0, -0.06, 0.02)
			ModelsArmour.cuirass(b, 1)
			b.reset()
		"perisai":
			ModelsArmour.shield(b)
		"utar":
			ModelsArmour.oval(b)
		"perisai_back":   # slung: its face to the rear, a little aslant, the strap over it
			b.base = Transform3D(Basis.from_euler(Vector3(0.1, PI, 0.0)), Vector3(0.0, -0.028, -0.012))
			ModelsArmour.shield(b)
			b.reset()
		"utar_back":
			b.base = Transform3D(Basis.from_euler(Vector3(0.08, PI, 0.24)), Vector3(0.0, -0.045, -0.018))
			ModelsArmour.oval(b)
			b.reset()
		"lembing_panjang":
			ModelsArmour.lance(b)
	if ITEMS[id] in ["r", "l"] and id not in ["lace_panel"]:   # (held close: its pattern is finer than on a house)
		b.pattern(0, 1.6)
	return b.build()

## Where the frame stands before the scraper: leaning a little away from the eye.
static func frame_local() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(ModelsArmour.HIDE_F)) * Basis(Vector3.RIGHT, -0.1), ModelsArmour.HIDE_AT)

# ---------- at the shed ----------

## A point of the hide's worked side: `along` away from the scraper, `y` above the ground, `off` before it.
static func _on_hide(along: float, y: float, off: float) -> Vector3:
	return frame_local() * Vector3(along, y, off)

static func _scrape(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var c := r.ph * SCRAPE_LEN
	var n := mini(int(c / 1.5), 3)
	var s := c - n * 1.5                                    # a stroke: up, set the edge, and down the whole hide
	var feel := float(n == 3)
	var up := 1.0 - Anim.seg(s, 0.42, 1.25) if s >= 0.42 else Anim.seg(s, 0.0, 0.36)   # 1 at the top, 0 at the foot
	var bite := Anim.hill(s, 0.38, 0.5, 1.15, 1.35) * (1.0 - feel)
	var palm := Anim.hill(s, 0.1, 0.4, 1.15, 1.45) * feel
	if n == 3:
		up = 0.55
	AnimsWork._feet(p, r, 0.024, 0.018, 0.2)
	var low := (1.0 - up) * bite
	p[J.HIPS] = Vector3(-0.01, -0.012 - low * 0.03, 0.022 + bite * 0.008)
	p[J.HIPR] = Vector3(0.08 + low * 0.14, 0.06, 0)
	p[J.CHEST] = Vector3(0.06 + low * 0.26 - up * 0.06, 0.18 - palm * 0.34, 0.04)
	p[J.HEAD] = Vector3(-0.02 + low * 0.1, -0.1 + palm * 0.1, -0.05)
	var edge := _on_hide(-0.1 + 0.035 * n, lerpf(0.17, 0.44, up), 0.045 - 0.022 * bite)
	if n == 3:
		edge = edge.lerp(Vector3(-0.13, 0.19, 0.09), palm)
	Anim.hand(p, R, edge, ROOT, 0.5)
	p[J.ITEM_R] = Vector3(1.75 + low * 0.35 - up * 0.2, 0.35, 0.0)
	# the left hand holds the frame's near pole, then feels over what is clean
	var hold := _on_hide(-0.225, 0.33, 0.0)
	Anim.hand(p, L, hold.lerp(_on_hide(-0.08 - 0.03 * sin(s * 5.0), 0.36 - 0.1 * Anim.seg(s, 0.3, 1.2), 0.03), palm), ROOT, 0.35)
	AnimsWork._fit(p, r)
	p[J.PROP_P] = Vector3.ZERO
	var fall := (s - 0.62) / 0.8
	if n < 3 and fall > 0.0 and fall < 1.0:
		var from := _on_hide(-0.1 + 0.035 * n, 0.3, 0.04)
		AnimsWork._burst(p, J.PROP2_P, from, Vector3(from.x + 0.02, 0.012, from.z), 0.01, fall, 0.05)
	else:
		p[J.PROP2_S] = NONE
	p[J.FACE] = Vector3(0.12 + low * 0.1, bite * 0.12, -0.3 + palm * 0.8)
	p[J.EXPR].x = 1.0 if palm > 0.5 else 0.0

static func _lace(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var c := r.ph * LACE_LEN
	AnimsWork._floor(p, r)
	var prick := Anim.bump(c, 0.35, 0.75) + Anim.bump(c, 0.8, 1.2)                         # the awl, twice
	var thread := Anim.hill(c, 1.35, 1.75, 5.0, 5.3)                                        # the strand is in the hand
	var draw := Anim.hill(c, 1.95, 2.85, 3.35, 3.65) + Anim.hill(c, 3.85, 4.35, 4.75, 5.05)   # drawn up, twice: a long pull and a shorter one
	var tug := Anim.bump(c, 2.9, 3.05) + Anim.bump(c, 3.1, 3.25) + Anim.bump(c, 4.4, 4.55) + Anim.bump(c, 4.6, 4.75)
	var look := Anim.hill(c, 5.2, 5.6, 6.0, 6.35)
	p[J.CHEST] += Vector3(0.2 - draw * 0.16 - look * 0.05, draw * -0.12, draw * 0.05)
	p[J.HEAD] = Vector3(0.14 - draw * 0.08, 0.06 - draw * 0.16 + look * 0.1, 0.05 + look * 0.1)
	var at := Vector3(0.082, 0.182 + look * 0.03, 0.15 + look * 0.012)   # the left hand with the panel, turned up to the light
	Anim.hand(p, L, at, CHEST, 0.4)
	var tilt := Vector3(-0.62 + look * 0.3, 0.05 + 0.12 * sin(c * 2.0) * look, 0.0)
	p[J.ITEM_L] = tilt
	var hole := at + Quaternion.from_euler(tilt) * Vector3(-0.056, 0.063, 0.012)
	var ready := hole + Vector3(-0.045, 0.035, 0.03)
	var pulled := Vector3(-0.17, 0.33, 0.14) if c < 3.7 else Vector3(-0.19, 0.27, 0.13)
	var hand := ready.lerp(hole + Vector3(-0.014, 0.012, 0.018), clampf(prick + Anim.hill(c, 1.4, 1.7, 1.85, 2.0), 0.0, 1.0)).lerp(pulled + Vector3(-0.012, 0.008, 0.0) * tug, draw)
	hand = hand.lerp(at + Vector3(-0.07, 0.01, 0.03), look)
	Anim.hand(p, R, hand, CHEST, 0.5)
	p[J.ITEM_R] = Vector3(1.9, 0.0, -0.9)   # (the awl's point toward the hole)
	r.show("r", "awl" if thread < 0.3 and look < 0.3 else "")
	if thread > 0.5 and draw > 0.02:
		# (the strand is drawn in the space of the ground: hands and hole are carried there with the chest)
		AnimsWork._frame(p, r)
		AnimsWork._line(p, J.PROP2_P, _to_root(hole), _to_root(hand + Vector3(0.004, -0.004, 0.012)), 1.0)
	else:
		p[J.PROP2_S] = NONE
	p[J.FACE] = Vector3(0.22 - draw * 0.1, tug * 0.3, -0.25 + look * 0.7)
	p[J.EXPR].x = 1.0 if look > 0.5 else 0.0

## A point of the chest's space on the ground's (after AnimsWork._frame).
static func _to_root(v: Vector3) -> Vector3:
	return AnimsWork._cg + AnimsWork._qg * (v - Anim.P_WAIST)

const TAPS := [0.62, 1.12, 1.62, 2.72, 3.22]   # when the mallet lands: three on one side, two on the other

## How far the cuirass on its post is turned at this point of the loop (radians), and how it starts under a tap.
static func turned(ph: float) -> float:
	var c := ph * FIT_LEN
	return Anim.seg(c, 4.1, 4.9) * 0.9 - Anim.seg(c, 5.2, 6.2) * 0.9

static func jolt(ph: float) -> float:
	var c := ph * FIT_LEN
	var v := 0.0
	for k in TAPS.size():
		v += Anim.bump(c, float(TAPS[k]), float(TAPS[k]) + 0.14) * (1.0 if k < 3 else -1.0)
	return v

static func _fit(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var c := r.ph * FIT_LEN
	var back := 0.0
	var tap := 0.0
	for h: float in TAPS:
		back += Anim.hill(c, h - 0.36, h - 0.15, h - 0.1, h - 0.005)
		tap += Anim.bump(c, h - 0.02, h + 0.13)
	var other := Anim.hill(c, 1.9, 2.3, 3.4, 3.7)            # round to the far side
	var turn := Anim.hill(c, 3.8, 4.15, 6.2, 6.6)            # the mallet put by, both hands on it
	var tw := turned(r.ph)
	AnimsWork._feet(p, r, 0.024, 0.016, 0.16)
	p[J.HIPS] = Vector3(other * 0.016, -0.01 - turn * 0.006, 0.004 + turn * 0.01)
	p[J.HIPR] = Vector3(0.03, -0.06 + other * 0.18, 0)
	p[J.CHEST] = Vector3(0.1 + tap * 0.03 + turn * 0.06, back * -0.12 + tap * 0.05 + other * 0.12 - tw * 0.12, 0)
	p[J.HEAD] = Vector3(0.08 + turn * 0.02, -0.06 - other * 0.08 + tw * 0.35, 0.06 - turn * 0.1 * signf(sin(c * 1.6)))
	var post := Vector3(0, 0, ModelsArmour.POST_D)
	var y := ModelsArmour.CUIRASS_Y + 0.066
	var hit := Vector3(-0.115, y + 0.012, post.z - 0.035).lerp(Vector3(0.012, y + 0.02, post.z - 0.105), other)
	var mal := hit.lerp(hit + Vector3(-0.035, 0.05, -0.05), back).lerp(post + Vector3(-0.1, -0.012, -0.055) + Vector3(tw * 0.03, 0, tw * 0.06), turn)
	Anim.hand(p, R, mal, ROOT, 0.5)
	p[J.ITEM_R] = AnimsWork._mix(Vector3(0.95, 0.5 - other * 0.5, 0.1), Vector3(0.05, 0.4, 0.35), back)
	Anim.hand(p, L, (post + Vector3(0.1, 0.006 + y - 0.2, -0.05)).lerp(post + Vector3(0.1, y - 0.03, -0.055) - Vector3(tw * 0.02, 0, tw * 0.05), turn), ROOT, 0.45)
	p[J.TGT_L].y = lerpf(y - 0.01, y - 0.03, turn)
	p[J.TGT_R].y = lerpf(p[J.TGT_R].y, y - 0.03, turn)
	r.show("r", "" if turn > 0.4 else "mallet")
	AnimsWork._fit(p, r)
	p[J.PROP_P] = Vector3.ZERO
	p[J.PROP2_P] = post + Vector3(0, ModelsArmour.CUIRASS_Y, 0)
	p[J.PROP2_R] = Vector3(0, PI + tw + jolt(r.ph) * 0.045, 0)
	p[J.FACE] = Vector3(0.14 + tap * 0.35, 0.0, -0.25 + turn * 0.8)
	p[J.EXPR].x = 1.0 if turn > 0.6 else 0.0

# ---------- the fitting ----------

static func _offer(p: PackedVector3Array, r: Anim.Rig, _t: float, k: float) -> void:
	var out := Anim.seg(k, 0.7, 1.7)
	AnimsWork._feet(p, r, 0.022, 0.014, 0.12)
	p[J.HIPS] = Vector3(0, -0.006, out * 0.016)
	p[J.CHEST] = Vector3(0.02 + out * 0.16, 0, 0)
	p[J.HEAD] = Vector3(0.05 - out * 0.1, 0, 0.05)
	Anim.hand(p, BOTH, Vector3(0.085, 0.19, 0.125).lerp(Vector3(0.085, 0.26, 0.18), out), CHEST, 0.4)
	p[J.LOAD_R] = Vector3(0, PI * out * 0.0, 0)
	p[J.EXPR].x = 1.0

## Tying the lacing down the warrior's side: a cross, the strand drawn out to one hand, a tug, a cross the other way.
static func _tie(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var c := r.ph * TIE_LEN
	var s := fposmod(c, 1.6)
	var side := 1.0 if c < 1.6 else -1.0
	var pull := Anim.hill(s, 0.45, 0.85, 1.15, 1.45)
	var tug := Anim.bump(s, 0.88, 1.0) + Anim.bump(s, 1.03, 1.15)
	var y := 0.255 - 0.035 * Anim.seg(c, 1.4, 1.8) + 0.035 * Anim.seg(c, 3.0, 3.2)
	AnimsWork._feet(p, r, 0.026, 0.018, 0.24)
	p[J.HIPS] = Vector3(0, -0.026, 0.008 - pull * 0.012)
	p[J.HIPR] = Vector3(0.1, 0, 0)
	p[J.CHEST] = Vector3(0.18 - pull * 0.1, -side * pull * 0.16, 0)
	p[J.HEAD] = Vector3(0.06, side * pull * 0.08, 0.06 * side)
	var knot := Vector3(0.0, y, ModelsArmour.TIE_D - 0.105)
	var near := knot + Vector3(0.02, 0.0, -0.012)
	var far := Vector3(0.15, y + 0.045, 0.05) + Vector3(0.008, 0.004, -0.004) * tug
	var a := near.lerp(far, pull)                      # the hand that draws
	var h := knot + Vector3(-0.022, 0.004, -0.014)     # the one that holds the crossing
	if side > 0.0:
		Anim.hand(p, L, a, ROOT, 0.4)
		Anim.hand(p, R, h, ROOT, 0.45)
	else:
		Anim.hand(p, R, Vector3(-a.x, a.y, a.z), ROOT, 0.4)
		Anim.hand(p, L, Vector3(-h.x, h.y, h.z), ROOT, 0.45)
	AnimsWork._fit(p, r)
	if pull > 0.03:
		AnimsWork._line(p, J.PROP2_P, knot, p[J.TGT_L if side > 0.0 else J.TGT_R], 1.0)
	else:
		p[J.PROP2_S] = NONE
	p[J.FACE] = Vector3(0.18, tug * 0.3, -0.2)
	p[J.EXPR].x = 0.0

## The warrior: arms out to the sides, a look down at it, a deep breath to try the fit.
static func _fitted(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 6.4
	var down := Anim.hill(c, 0.8, 1.3, 2.5, 3.0)
	var breath := Anim.bump(c, 3.4, 5.4)
	var sh := sin(t * 1.3)
	p[J.HIPS] = Vector3(sh * 0.005, -0.004 + breath * 0.004, 0)
	p[J.LEG_L] = Vector3(0, 0.25, 0.12)
	p[J.LEG_R] = Vector3(0, 0.25, 0.12)
	p[J.FOOT_L] = Vector3(0.012, 0, 0)
	p[J.FOOT_R] = Vector3(-0.012, 0, 0)
	p[J.CHEST] = Vector3(-breath * 0.1, sh * 0.02, sh * 0.02)
	p[J.HEAD] = Vector3(down * 0.3 - breath * 0.1, down * 0.35, 0.04 * sh)
	Anim.arm(p, L, 0.12, 1.18 + breath * 0.08 + sh * 0.03, 0.0, 0.12)
	Anim.arm(p, R, 0.12, 1.18 + breath * 0.08 - sh * 0.03, 0.0, 0.12)
	p[J.FACE] = Vector3(0.0, 0.0, 0.3 + down * 0.4)
	p[J.EXPR].x = 1.0 if down < 0.5 else 0.0

# ---------- the shield ----------

## On watch: the spear's foot on the ground, the shield before the left side; a look to one side and the other.
static func _watch(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := fposmod(t + r.rnd(3) * 8.0, 8.0)
	var e := Anim.hill(c, 1.0, 1.6, 2.8, 3.3) - Anim.hill(c, 4.6, 5.2, 6.4, 7.0)
	var sh := sin(t * 0.6)
	p[J.HIPS] = Vector3(sh * 0.007, -0.004, 0)
	p[J.HIPR] = Vector3(0, 0, sh * 0.03)
	p[J.CHEST] = Vector3(-0.02, e * 0.12, -sh * 0.04)
	p[J.HEAD] = Vector3(-0.02, e * 0.6, 0)
	p[J.FOOT_L] = Vector3(0.014, 0, 0.008)
	p[J.FOOT_R] = Vector3(-0.014, 0, -0.008)
	p[J.LEG_L] = Vector3(0, 0.3, 0.12)
	p[J.LEG_R] = Vector3(0, 0.3, 0.12)
	# (the shaft stands on the ground: the grip is as high above it as the shaft is long below the hand)
	Anim.hand(p, R, Vector3(-0.165, 0.205 if r.ids[0] == "lembing_panjang" else 0.165, 0.07), ROOT, 0.3)
	p[J.ITEM_R] = Vector3.ZERO
	Anim.hand(p, L, Vector3(0.112, 0.205, 0.085), CHEST, 0.35)
	p[J.ITEM_L] = Vector3(0, 0.5, 0)

static func _parry(p: PackedVector3Array, r: Anim.Rig, t: float, k: float) -> void:
	AnimsFight._guard(p, r, t, k)
	var a := smoothstep(0.0, 0.05, k) * (1.0 - smoothstep(0.2, 0.38, k))
	p[J.HIPS] += Vector3(0, -a * 0.02, -a * 0.024)
	p[J.CHEST] += Vector3(a * 0.06, -a * 0.12, 0)
	p[J.HEAD] += Vector3(a * 0.12, 0.05 * a, 0)
	Anim.hand(p, L, Vector3(0.09, 0.24, 0.14).lerp(Vector3(0.015, 0.315, 0.165), a), CHEST, 0.4)
	p[J.ITEM_L] = Vector3(-0.25 * a, 0.3 - 0.1 * a, 0)
	Anim.hand(p, R, Vector3(-0.125, 0.245, 0.1).lerp(Vector3(-0.15, 0.22, 0.02), a), CHEST, 0.3)
