class_name RayaNights
extends RefCounted
## The last nights of Ramadan and the eve of Hari Raya as small stories, each with a beginning, a middle and an end, on
## the staged tool (staged.gd): the great pan of dodol that is stirred from morning till afternoon and handed on without
## the paddle ever stopping; ketupat, from the leaf to the bunch on the pole; the lamps of the last nights and the
## gateway of light; the thin moon and the drum; the men who go from house to house. FestActs.plan says when.
##
## What it goes by: docs/FEST_TALK.md names the sources. Known from living custom: lamps in the last nights, dodol
## stirred for hours by turns, ketupat plaited at home, the drum at the mosque. What is inference (coconut oil in the
## lamps before there was kerosene, how a village looked for the moon) is marked there.
## Nobody grown eats or drinks here by day: until the sun is down it is a day of the fast. No words of prayer are sung or
## written anywhere, and no squibs, sparklers or bamboo cannon: they came centuries later.

const MALAY := ["melayu"]
const YARD: Array = [Vector2(0, 2.5), Vector2(1, 2.5), Vector2(2, 2.5), Vector2(0, 3.5), Vector2(1, 3.5), Vector2(2, 3.5)]

static func toward(a: Vector2, b: Vector2) -> float:
	return atan2(b.x - a.x, b.y - a.y)

static func who(role: String, at: Vector2, face: Vector2, anim: String, more := {}) -> Dictionary:
	var d := {"role": role, "own": true}
	d.merge(more, true)
	return FestActs.m(at.x, at.y, toward(at, face), anim, d)

static func v3(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)

## How much is in the way when the player looks at somebody standing here: houses and trees (Festival.hidden), and what
## that does not count, bushes, stones and the lower things of a yard.
static func veil(f: Festival, p: Vector2) -> float:
	var h := f.hidden(floori(p.x), floori(p.y)) + 0.8 * f.g.terrain.bars(p, 0.2).size()
	for k in range(1, 9):
		var q := p + Vector2(0.6, 0.6) * k
		var t := Vector2i(floori(q.x), floori(q.y))
		if f.g.terrain.tall_plant(t.x, t.y):   # (a crown reaches far over what is behind it)
			h += 1.5
		h += (1.6 * mini(1, f.g.terrain.bars(q, 0.3).size()) + (1.0 if f.g.occ.has(t) else 0.0) + (1.5 if f.g.is_tree(t.x, t.y) else 0.0)) / k
	return h

## The yards of Malay houses: the first as Festival gives it, the others by how well they are seen.
static func yards(f: Festival) -> Array[Festival.Venue]:
	var hs: Array[Festival.Venue] = f.yards(MALAY).duplicate()
	if hs.size() < 3:
		return hs
	var one: Festival.Venue = hs.pop_front()
	var shade := func(v: Festival.Venue) -> float:
		var h := 0.0
		for q: Vector2 in YARD:
			var at := v.at(q.x, q.y)
			h += f.hidden(floori(at.x), floori(at.y))
		return h
	hs.sort_custom(func(a: Festival.Venue, b: Festival.Venue) -> bool: return shade.call(a) < shade.call(b) - 0.01)
	hs.push_front(one)
	return hs

## A story of the kampung. By day only those are taken who have no work (or the family at home): a feast in the making
## must not cost the village its day's work.
class Kampung extends Staged.Tale:   # (Later: this class is built on elsewhere, see later.gd)
	var by_day := false
	var suit := ""              # "plain" or "good": in that set of the Malay dress (Outfits), not in sun hats
	var mats: Array = []        # [its middle, half its size]: no blade of grass comes through
	var _worn: Array = []       # [Agents.Unit, the kind, the set they came in]
	func _init() -> void:
		dress = "petani"
		comms = MALAY
	func _ours() -> void:
		var taken := {}
		for k: Dictionary in todo:
			if k.get("who", "own") != "own" or k.has("u") or k.has("comm"):
				continue
			var old: bool = k.get("old", false)
			var best: Agents.Unit = null
			var bd := 1e9
			for u: Agents.Unit in f.g.agents.folk:
				if (u.age == 2) != old or u.comm != "melayu" or not u.kind.begins_with(dress) or taken.has(u) or not f.at_leisure(u) or (by_day and u.work != null) or (suit != "" and u.node.visible and u.garb == "") or (int(k.get("fem", -1)) >= 0 and u.fem != (int(k["fem"]) == 1)):
					continue
				var d := u.pos.distance_to(v.at(k["x"], k["z"])) + (0.0 if u.node.visible else 3.0)
				if d < bd:
					bd = d
					best = u
			k["ours"] = true
			if best != null:
				k["u"] = best
				taken[best] = true
			elif old and (f._count("elder") < 3 or f._pooled("elder")):
				k["who"] = "elder"
			else:
				k["who"] = "kin"
	## Who comes out of a door for this has dressed for it; nobody changes under one's eyes.
	func _seat(p: Festival.Part, k: Dictionary) -> void:
		super._seat(p, k)
		var u := p.u
		var rig: Anim.Rig = u.node.get_meta(&"rig")
		if suit == "" or rig.age == 0 or u.comm != "melayu" or not u.kind.begins_with(dress) or u.garb != "" or (p.extra == "" and u.node.visible):
			return
		_worn.append([u, u.kind, u.togs])
		if p.extra == "kin" and rig.age == 2 and not k.get("old", false):   # (every third of the kin is old: not the young mother of a story)
			rig.age = 1
		f.g.agents._reskin(u, u.kind, "melayu_%s_%s" % ["f" if u.fem else "m", suit])
	func start(snap: bool) -> void:
		super.start(snap)
		_tread(true)
	func _tread(down: bool) -> void:
		if f.g.terrain.turf != null:
			for m: Array in mats:
				f.g.terrain.turf.under(v.at((m[0] as Vector2).x, (m[0] as Vector2).y), m[1], v.rot, down)
	func closing() -> void:
		super.closing()
		_tread(false)
		for e: Array in _worn:
			var u: Agents.Unit = e[0]
			if is_instance_valid(u.node) and u.garb == "":
				f.g.agents._reskin(u, e[1], e[2])
		_worn.clear()
	## Puts one of them at a place, turned to a point, for this step: for people who move with the thing they hold.
	func place(r: String, at: Vector2, to: Vector2, dt: float) -> void:
		var p := part(r)
		if p == null or p.mode != Festival.AT:
			return
		var w := v.at(at.x, at.y)
		p.u.pos = w if dt <= 0.0 else p.u.pos.move_toward(w, dt * 0.5)
		p.goal = p.u.pos
		p.face = Later.of("raya_nights").toward(at, to) + v.rot
	func now(r: String) -> int:
		return int(_beat[r][0]) if _beat.has(r) else -1

# ---------- the great pan ----------

const PAN := Vector2(0.92, 2.98)
const COOL := Vector2(0.5, 3.72)          # where it is set down when it is empty
const WEST := Vector2(-0.4, 0.03)         # the two places at the paddle, seen from the pan
const NORTH := Vector2(0.03, -0.4)
const MAT := Vector2(1.86, 2.96)
const REST := Vector2(0.02, 2.44)
const TAN := 58.0           # from this second it turns, from white to the brown of palm sugar
const TAKE := 84.0          # the second pair of hands is on the paddle
const LEFT_ := 90.0         # ...and the first lets go
const PAIR := 118.0
const DONE := 148.0
const SLAB := 151.0
const TIE := 172.0

class Kawah extends Node3D:
	var level := -1.0
	var paddle: MeshInstance3D
	var _fill: MultiMesh
	var _bub: MultiMesh
	var _steam: ShaderMaterial
	func _init() -> void:
		Staged.put_mesh(self, ModelsRaya.mesh("kawah"))
		_fill = Staged.many(self, ModelsRaya.mesh("fill:0"), 1, true)
		_bub = Staged.many(self, ModelsRaya.mesh("bubble"), 7, true)
		if not Prefs.low:
			_steam = Staged.puffs(self, Vector3(0, 0.17, 0), 6, 0.11, 0.62, 0.22, 0.1)
			_steam.set_shader_parameter("tint", Vector3(0.96, 0.95, 0.92))
	static func colour(c: float) -> Color:
		var a := Color(0.97, 0.94, 0.85).lerp(Color(0.86, 0.68, 0.42), smoothstep(32.0, RayaNights.TAN + 14.0, c))
		a = a.lerp(Color(0.6, 0.34, 0.14), smoothstep(RayaNights.TAN + 10.0, 104.0, c))
		return a.lerp(Color(0.25, 0.105, 0.045), smoothstep(102.0, 138.0, c))
	## full: 0 empty .. 1; boil: how much it bubbles; spin: the angle of the paddle.
	func set_to(full: float, c: float, boil: float, steam: float, spin: float) -> void:
		level = full
		if Agents.HEADLESS:
			return
		var y := lerpf(0.07, 0.128, full)
		var r := (lerpf(0.11, 0.178, (y - 0.07) / 0.03) if y < 0.1 else lerpf(0.178, 0.213, (y - 0.1) / 0.03)) - 0.004
		var col := colour(c)
		_fill.mesh = ModelsRaya.mesh("fill:%d" % int(c > RayaNights.TAN))   # (milk is dull, dodol shines)
		_fill.visible_instance_count = 1 if full > 0.02 else 0
		_fill.set_instance_transform(0, Transform3D(Basis(Vector3.UP, -spin * 0.35) * Basis.from_scale(Vector3(r, 1, r)), Vector3(0, y, 0)))
		_fill.set_instance_color(0, col)
		var n := 0 if boil < 0.05 or full < 0.1 else (4 if Prefs.low else 7)
		_bub.visible_instance_count = n
		for k in n:
			var u := fposmod(c * (0.42 + 0.05 * k) + k * 0.37, 1.0)
			var g := floorf(c * (0.42 + 0.05 * k) + k * 0.37)
			var a := g * 2.4 + k * 1.7
			var q := 0.05 + 0.115 * fposmod(g * 0.618 + k * 0.3, 1.0)
			var s := (0.006 + 0.016 * boil) * sin(minf(u * 1.15, 1.0) * PI)
			_bub.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * maxf(s, 0.0001)), Vector3(cos(a) * q, y - 0.003, sin(a) * q)))
			_bub.set_instance_color(k, col.lightened(0.16))
		if _steam != null:
			_steam.set_shader_parameter("amount", 0.8 * steam)

class Pan extends Kampung:
	var pan: Kawah
	var fire: Staged.Fire
	var paddle: MeshInstance3D
	var slabs: Staged.Pile
	var packs: Staged.Pile
	var women := 2
	var doors: Array = []
	var _tip := Vector3.ZERO
	var _top := Vector3.ZERO
	func _init() -> void:
		super._init()
		by_day = true
		length = 216.0
		patience = 20.0
		ends = 0.444
	func build() -> void:
		var p := RayaNights.PAN
		var at := v.at(p.x, p.y)
		mid = Vector3(at.x, 0, at.y)
		fire = put(Staged.Fire.new(0.17, 0.11, ModelsRaya.mesh("kawah_wood"), 9, 0.016, 0.1), p.x, p.y)
		thing(ModelsRaya.mesh("stones"), p.x, p.y)
		pan = put(Kawah.new(), p.x, p.y)
		paddle = put(MeshInstance3D.new(), p.x, p.y)
		paddle.mesh = ModelsRaya.mesh("paddle")
		paddle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		thing(ModelsRaya.mesh("mat"), RayaNights.MAT.x, RayaNights.MAT.y)
		thing(FestActs.stool(), RayaNights.REST.x, RayaNights.REST.y)
		thing(ModelsRaya.mesh("water_bowl"), RayaNights.REST.x + 0.02, RayaNights.REST.y + 0.27)
		var a: Array = []
		var b: Array = []
		for k in 6:
			var q := slot(k) - RayaNights.MAT
			a.append([ModelsRaya.mesh("slab"), Transform3D(Basis(Vector3.UP, 0.15 * sin(k * 2.0)), Vector3(q.x, 0.018, q.y))])
			b.append([ModelsRaya.mesh("parcel"), Transform3D(Basis(Vector3.UP, 0.2 * sin(k * 2.6)), Vector3(q.x, 0.02, q.y))])
		slabs = put(Staged.Pile.new(a), RayaNights.MAT.x, RayaNights.MAT.y)
		slabs.fall = 0.1
		packs = put(Staged.Pile.new(b), RayaNights.MAT.x, RayaNights.MAT.y)
		packs.fall = 0.0
	## Places on the mat, the three of the first woman and then those of the second.
	static func slot(k: int) -> Vector2:
		@warning_ignore("integer_division")
		return RayaNights.MAT + Vector2(-0.31 + 0.125 * (k % 3) + 0.375 * float(k / 3), 0.04 + 0.05 * float(k % 2) - 0.1 * float(k % 3 == 1))
	## The turning of the paddle, one long line without a stop: easy while it is milk, slower as it thickens.
	static func spin(c: float) -> float:
		c = minf(c, RayaNights.DONE)
		var hard := maxf(c - 104.0, 0.0)
		return 2.3 * minf(c, 54.0) + 1.75 * clampf(c - 54.0, 0.0, 50.0) + TAU / (AnimsRaya.BEAT * 4.0) * hard + 0.1 * sin(hard * TAU / AnimsRaya.BEAT) * minf(hard, 1.0)
	## Which way the shaft leans: 0 to the one in the west, 1 to the one in the north; between them while both hold it.
	static func lean(c: float) -> float:
		return smoothstep(RayaNights.TAKE, RayaNights.LEFT_, c) - 0.5 * smoothstep(RayaNights.PAIR, RayaNights.PAIR + 4.0, c)
	func stage(c: float, dt: float) -> void:
		if not is_instance_valid(pan):
			return
		fire.rain = f.g.sky.rain_strength
		fire.night = f.g.sky.night
		var out := smoothstep(RayaNights.DONE - 6.0, RayaNights.DONE + 14.0, c)
		fire.burn(1.0 - 0.7 * smoothstep(20.0, 150.0, c), smoothstep(-3.0, 8.0, c) * (0.9 - 0.25 * smoothstep(104.0, 120.0, c)) * (1.0 - out), smoothstep(5.0, 40.0, c) * (1.0 - smoothstep(170.0, 205.0, c)), smoothstep(30.0, 120.0, c), dt)
		var full := 0.3 + 0.35 * smoothstep(6.8, 10.5, c) + 0.35 * smoothstep(20.8, 24.5, c) - 0.28 * smoothstep(60.0, 140.0, c)
		full *= 1.0 - smoothstep(RayaNights.SLAB - 0.5, RayaNights.SLAB + 11.0, c)
		pan.set_to(full, c, smoothstep(40.0, 72.0, c) * (1.0 - smoothstep(144.0, 150.0, c)), smoothstep(10.0, 70.0, c) * (1.0 - 0.85 * smoothstep(146.0, 160.0, c)), spin(c))
		_blade(c)
		_carry(c, dt)
		_mat(c)
		_hands(c)
	## The paddle: its blade goes round the bottom of the pan, its top makes a smaller round where the hands are.
	func _blade(c: float) -> void:
		var a := spin(c)
		var o := pan.position
		var west := world(RayaNights.PAN.x + RayaNights.WEST.x, 0, RayaNights.PAN.y + RayaNights.WEST.y) - o
		var north := world(RayaNights.PAN.x + RayaNights.NORTH.x, 0, RayaNights.PAN.y + RayaNights.NORTH.y) - o
		west.y = 0.0
		north.y = 0.0
		var side := (west.lerp(north, lean(c))) * 0.42
		var ring := Vector3(cos(a + v.rot), 0, sin(a + v.rot))
		_tip = o + ring * 0.115 + Vector3(0, 0.078, 0)
		_top = o + side + ring * 0.05 + Vector3(0, 0.335, 0)
		var y := (_top - _tip).normalized()
		var x := y.cross(ring).normalized()
		if c < RayaNights.DONE:
			paddle.transform = Transform3D(Basis(x, y, x.cross(y)), _tip)
		else:   # leaning against the seat, its work done
			var rest := world(RayaNights.REST.x - 0.2, 0.012, RayaNights.REST.y + 0.42)
			var lay := (world(RayaNights.REST.x - 0.12, 0.17, RayaNights.REST.y + 0.02) - rest).normalized()
			var s := lay.cross(Vector3.UP).normalized()
			paddle.transform = Transform3D(Basis(s, lay, s.cross(lay)), rest)
	## The empty pan is lifted off the stones by its two rings and set on the grass to cool.
	func _carry(c: float, dt: float) -> void:
		var u := smoothstep(166.0, 171.0, c)
		var at := RayaNights.PAN.lerp(RayaNights.COOL, u)
		var up := 0.07 * Anim.hill(c, 164.6, 165.6, 171.0, 172.0) - 0.05 * smoothstep(171.0, 172.0, c)
		var w := world(at.x, up, at.y)
		pan.position = w
		if c < 163.8 or c > 172.6:
			return
		for r: String in ["father", "uncle"]:
			var p := part(r)
			if p == null or p.anim != "ry_haul" or p.mode != Festival.AT:
				continue
			var s := -1.0 if r == "father" else 1.0
			place(r, at + Vector2(s * 0.4, 0.0), at, dt)
			aim(r, world(at.x + s * (ModelsRaya.WIDE + 0.012), ModelsRaya.RIM + up, at.y), Anim.hill(c, 165.8, 166.2, 170.6, 171.0))
	func _mat(c: float) -> void:
		var n := clampf((c - RayaNights.SLAB - AnimsTamil.EMPTIED) / 3.0, 0.0, 9.0)
		if women == 2:
			n = 2.0 * floorf(n) + 2.0 * clampf(fposmod(n, 1.0) * 8.0, 0.0, 1.0) if c > RayaNights.SLAB + AnimsTamil.EMPTIED else 0.0
			# (both let theirs fall at once: the first woman's are 0 1 2, the second's 3 4 5)
		var tied := clampf((c - RayaNights.TIE - 1.4) / (4.0 if women == 2 else 2.2), 0.0, 6.0)
		for k in 6:
			@warning_ignore("integer_division")
			var turn := k if women == 1 else (k % 3) * 2 + k / 3
			var there := clampf(n - turn, 0.0, 1.0) if women == 1 else clampf(n - 2.0 * (k % 3), 0.0, 1.0)
			var done := tied > (float(k) if women == 1 else float(k % 3))
			_one(slabs, k, there if not done else 0.0, 0.1 * (1.0 - there))
			@warning_ignore("integer_division")
			var gone := c > 197.4 and part(["aunt", "father", "uncle"][k / 2]) != null
			_one(packs, k, 1.0 if done and not gone else 0.0, 0.0)
	func _one(pile: Staged.Pile, k: int, w: float, lift: float) -> void:
		var e: Array = pile._of[k]
		var t: Transform3D = e[2]
		t.origin.y += lift
		(e[0] as MultiMesh).visible_instance_count = 6
		(e[0] as MultiMesh).set_instance_transform(e[1], t if w > 0.01 else t.scaled_local(Vector3.ONE * 0.0001))
	func _hands(c: float) -> void:
		once("pour", 6.4, func() -> void: cry("pour_water", 0.35))
		once("call", TAKE - 5.0, func() -> void: cry("chatter", 0.5))
		once("laugh", 141.0, func() -> void: cry("children_laugh", 0.5))
		once("kids", 184.0, func() -> void: cry("children_laugh", 0.5))
		if c < DONE and int(c / 7.0) != int((c - 0.05) / 7.0):
			cry("stir_pot", 0.5)
		if Agents.HEADLESS:
			return
		for r: String in ["father", "uncle"]:
			var p := part(r)
			if p != null and p.mode == Festival.AT and (p.anim.begins_with("ry_paddle") or p.anim.begins_with("ry_heavy") or p.anim == "ry_wipe"):
				var q := p.u.node.transform.affine_inverse() * _tip
				aim(r, _top, q.x, q.z)
		for r: String in ["mother", "aunt", "kid1", "kid2"]:
			var p := part(r)
			if p != null and p.anim == "ry_time":
				(p.u.node.get_meta(&"rig") as Anim.Rig).cue.y = c

static func pan(f: Festival, v: Festival.Venue = null) -> Festival.Act:
	var hs := yards(f)
	if v == null and hs.is_empty():
		return null
	var a := Pan.new()
	a.f = f
	a.v = v if v != null else hs[0]
	var low := Prefs.low
	a.women = 1 if low else 2
	a.solid = [[PAN, 0.32], [MAT, 0.3], [REST, 0.15], [COOL, 0.3]]
	a.keep = [[PAN + Vector2(0.45, 0.45), 0.45], [MAT + Vector2(0.2, 0.35), 0.4]]
	a.tufts = YARD
	var w := PAN + WEST
	var n := PAN + NORTH
	var e := PAN + Vector2(0.34, -0.26)
	var south := PAN + Vector2(-0.27, 0.36)
	var top := v3(PAN, 0.14)
	var see := {"look": top, "k": 0.3}
	a.marks = [who("father", w, PAN, "ry_paddle", {"fem": 0, "must": true}), who("uncle", south, PAN, "tm_feed", {"fem": 0, "must": true}), who("mother", e, PAN, "tm_pour", {"fem": 1, "must": true}),
		who("kid1", PAN + Vector2(-0.36, -0.42), PAN, "tm_wait", {"who": "kid", "fem": 1})]
	if not low:
		a.marks.append(who("aunt", n, PAN, "tm_wait", {"fem": 1}))
		a.marks.append(who("kid2", PAN + Vector2(-0.4, 0.68), PAN, "tm_wait", {"who": "kid", "fem": 0}))
	var milk := v3(PAN, 0.15)
	var ma: Array = [[0.0, "tm_wait", see], [4.0, "tm_pour", {"aim": milk}], [13.5, "tm_wait", see]]
	var au: Array = [[0.0, "tm_wait", see], [18.0, "tm_pour", {"aim": milk}], [27.5, "tm_wait", see], [33.0, "tm_lay", {"aim": v3(PAN + Vector2(0, -0.12), 0.2), "it": {"both": "ry_sugar"}, "drop": AnimsTamil.LAY}], [37.0, "tm_wait", see],
		[TAKE - 9.0, "tm_wait", {"to": PAN + Vector2(-0.68, 0.26), "a": toward(Vector2(-0.68, 0.26), Vector2.ZERO), "look": top, "k": 0.2}]]
	if low:
		ma.append_array([[18.0, "tm_pour", {"aim": milk}], [27.5, "tm_wait", see], [33.0, "tm_lay", {"aim": v3(PAN + Vector2(0.1, -0.08), 0.2), "it": {"both": "ry_sugar"}, "drop": AnimsTamil.LAY}], [37.0, "tm_wait", see]])
	var taste := PAN + Vector2(0.5, 0.0)      # where the child stands for the first bit
	ma.append_array([[60.0, "talk"], [PAIR + 4.0, "ry_time"], [133.0, "tm_dab", {"aim": v3(PAN + Vector2(0.14, -0.1), 0.16), "it": {"r": "ry_bit"}}],
		[136.4, "tm_dab", {"a": toward(e, taste), "aim": v3(taste + Vector2(-0.05, -0.1), 0.2), "it": {"r": "ry_bit"}, "drop": 1.4}], [140.0, "laugh"]])
	au.append_array([[PAIR + 4.0, "ry_time"], [147.0, "tm_wait", see]])
	for k in 6 if low else 3:
		for q in 1 if low else 2:
			var s: Vector2 = Pan.slot(k if low else k + 3 * q)
			(ma if q == 0 else au).append([SLAB + k * 3.0, "tm_ladle", {"to": Vector2(s.x + 0.06, MAT.y - 0.34), "a": 0.0, "at2": s, "it": {"r": "ry_dip"}}])
	for k in 6 if low else 3:
		for q in 1 if low else 2:
			var s: Vector2 = Pan.slot(k if low else k + 3 * q)
			(ma if q == 0 else au).append([TIE + k * (2.2 if low else 4.0), "tm_tie", {"to": Vector2(s.x, MAT.y - 0.24), "a": 0.0, "aim": v3(s, 0.06)}])
	ma.append([187.0, "tm_proud"])
	ma.append([194.0, "talk", {"a": toward(MAT, COOL)}])
	a.score = {"mother": ma, "aunt": au,
		"father": [[0.0, "ry_paddle"], [66.0, "ry_wipe"], [73.0, "ry_paddle"], [TAKE - 8.0, "ry_wipe"], [TAKE - 1.0, "ry_paddle"], [LEFT_, "ry_cool", {"to": REST, "a": 0.35, "seat": "stool"}], [PAIR - 3.0, "ry_heavy", {"to": w, "a": toward(WEST, Vector2.ZERO)}],
			[DONE, "tm_proud"], [156.0, "talk"], [162.0, "ry_haul", {"to": PAN + Vector2(-0.4, 0), "a": PI * 0.5}], [173.0, "tm_proud", {"to": COOL + Vector2(-0.62, -0.4), "a": 0.9}]],
		"uncle": [[0.0, "tm_feed", {"aim": v3(PAN, 0.0)}], [30.0, "tm_wait", see], [44.0, "tm_feed", {"aim": v3(PAN, 0.0)}], [52.0, "talk"], [TAKE - 6.0, "ry_paddle_low", {"to": n, "a": toward(NORTH, Vector2.ZERO)}], [LEFT_ + 1.0, "ry_paddle"], [106.0, "ry_heavy"], [PAIR, "ry_heavy_low"],
			[DONE, "wipe_brow"], [154.0, "talk"], [161.0, "ry_haul", {"to": PAN + Vector2(0.4, 0), "a": -PI * 0.5}], [173.0, "talk", {"to": COOL + Vector2(0.72, -0.3), "a": -1.2}]],
		"kid1": [[0.0, "tm_wait", see], [LEFT_ + 4.0, "ry_fan", {"to": REST + Vector2(0.36, 0.1), "a": -1.75}], [112.0, "tm_wait", {"to": PAN + Vector2(-0.36, -0.42), "a": toward(Vector2(-0.36, -0.42), Vector2.ZERO), "look": top}], [PAIR + 6.0, "ry_time"],
			[131.0, "tm_hands", {"to": taste, "a": toward(taste, e), "aim": v3(taste + Vector2(-0.05, -0.1), 0.2)}], [135.8, "tm_hands", {"aim": v3(taste + Vector2(-0.05, -0.1), 0.2)}], [138.0, "ry_hot", {"a": 0.8}], [150.0, "tm_wait", {"to": Vector2(1.2, 3.5), "a": toward(Vector2(1.2, 3.5), MAT), "look": v3(MAT, 0.05), "k": 0.7}],
			[176.0, "ry_scrape", {"to": COOL + Vector2(0.06, -0.37), "a": 0.0, "aim": v3(COOL + Vector2(0.04, -0.12), 0.075)}]],
		"kid2": [[0.0, "tm_wait", see], [PAIR + 6.0, "ry_time"], [150.0, "tm_wait", {"look": top, "k": 0.6}], [174.5, "ry_scrape", {"to": COOL + Vector2(-0.37, 0.04), "a": PI * 0.5, "aim": v3(COOL + Vector2(-0.12, 0.03), 0.075)}]]}
	# six parcels, three people, six doors
	var near: Array = []
	for b in f.homes(Festival.ALL):
		if b != a.v.b:
			near.append(f._local(a.v, f.g.door(b)))
	near.sort_custom(func(x: Vector2, y: Vector2) -> bool: return x.distance_to(PAN) < y.distance_to(PAN))
	a.doors = near.slice(0, 3)
	for k in 3:
		var r: String = ["aunt", "father", "uncle"][k]
		if not a.score.has(r) or k >= near.size():
			continue
		var pick: Vector2 = [Pan.slot(0) + Vector2(0.06, -0.3), Pan.slot(2) + Vector2(0.06, 0.32), Pan.slot(5) + Vector2(0.36, 0.0)][k]
		var to: Vector2 = near[k]
		(a.score[r] as Array).append([192.0, "tm_dab", {"to": pick, "a": [0.0, PI, -PI * 0.5][k], "aim": v3(Pan.slot([0, 2, 5][k]), 0.06)}])
		(a.score[r] as Array).append([197.4, "tm_offer", {"to": to, "a": PI, "walk": "carry", "speed": 0.9, "aim": v3(to + Vector2(0, -0.2), 0.26), "it": {"both": "ry_parcels_held"}}])
	return a

# ---------- ketupat, hand by hand ----------

const ROW_Z := 2.84
const ROW := [0.36, 0.7, 1.08, 1.46]       # the four on the mat: leaf, weaving, rice, the knot
const TRAY := Vector2(1.72, 3.08)
const BOIL := Vector2(2.22, 2.94)
const POLE := Vector2(0.92, 2.3)
const BUNCH := AnimsRaya.ROUND * 5.0       # five parcels are a bunch
const LESSON := 38.0
const CHILD := Vector2(0.62, 3.5)
const GRAN := Vector2(0.2, 3.36)

static func hook_x(k: int) -> float:
	return POLE.x - 0.55 + 0.22 * k

class Ketupat extends Kampung:
	var tray: Staged.Pile
	var pole: Staged.Pile
	var fire: Staged.Fire
	var steam: ShaderMaterial
	func _init() -> void:
		super._init()
		by_day = true
		length = 144.0
		patience = 22.0
		ends = 0.453
	func build() -> void:
		var at := v.at(1.1, RayaNights.ROW_Z)
		mid = Vector3(at.x, 0, at.y)
		thing(ModelsRaya.mesh("mat_long"), 0.92, RayaNights.ROW_Z + 0.06)
		thing(ModelsRaya.mesh("leaf_heap"), RayaNights.ROW[0] - 0.2, RayaNights.ROW_Z + 0.14)
		thing(ModelsRaya.mesh("rice_tub"), RayaNights.ROW[2] - 0.02, RayaNights.ROW_Z + 0.27, 0.0, 0.012)
		thing(ModelsRaya.mesh("tray"), RayaNights.TRAY.x, RayaNights.TRAY.y)
		thing(ModelsRaya.mesh("rack"), RayaNights.POLE.x, RayaNights.POLE.y)
		fire = put(Staged.Fire.new(0.12, 0.1, ModelsRaya.mesh("boiler_wood"), 6, 0.016, 0.09), RayaNights.BOIL.x, RayaNights.BOIL.y)
		var pot := thing(ModelsRaya.mesh("boiler"), RayaNights.BOIL.x, RayaNights.BOIL.y)
		if not Prefs.low:
			steam = Staged.puffs(pot, Vector3(0, 0.26, 0), 5, 0.09, 0.55, 0.26, 0.05)
			steam.set_shader_parameter("tint", Vector3(0.96, 0.96, 0.93))
			steam.set_shader_parameter("amount", 0.36)
		var a: Array = []
		for k in 5:
			a.append([ModelsRaya.mesh("one"), Transform3D(Basis(Vector3.UP, k * 1.1), Vector3(cos(k * 1.257) * 0.056, 0.012, sin(k * 1.257) * 0.056) if k < 4 else Vector3(0, 0.036, 0))])
		tray = put(Staged.Pile.new(a), RayaNights.TRAY.x, RayaNights.TRAY.y)
		tray.fall = 0.03
		var b: Array = []
		for k in 6:
			b.append([ModelsRaya.mesh("bunch"), Transform3D(Basis(Vector3.UP, k * 0.8), Vector3(RayaNights.hook_x(k) - RayaNights.POLE.x, ModelsRaya.RACK - 0.006, 0.0))])
		pole = put(Staged.Pile.new(b), RayaNights.POLE.x, RayaNights.POLE.y)
		pole.fall = 0.0
	## Bunch k (from 0) lies complete on the tray at this second.
	static func full(k: int) -> float:
		return RayaNights.BUNCH * (k + 1)
	func stage(c: float, dt: float) -> void:
		if not is_instance_valid(pole):
			return
		fire.rain = f.g.sky.rain_strength
		fire.night = f.g.sky.night
		fire.burn(0.8, 0.8, 0.7, 0.8, dt)
		var made := floorf(c / AnimsRaya.ROUND) - (0.0 if fposmod(c, AnimsRaya.ROUND) > 0.12 else 1.0)
		var got := 0
		for k in 5:   # (a bunch is taken off the tray a little after its fifth is laid down)
			got += int(c > full(k) + 3.2)
		tray.set_count(clampf(made - 5.0 * got, 0.0, 5.0))
		var hung := 1
		for k in 5:
			hung += int(c > full(k) + 13.6)
		pole.set_count(hung)
		if c < length and int(c / 9.0) != int((c - dt) / 9.0) and dt > 0.0:
			cry("chatter", 0.25)
		once("glad", RayaNights.LESSON + 18.0, func() -> void: cry("children_laugh", 0.5))
		if Agents.HEADLESS:
			return
		for k in 4:
			var r: String = ["strip", "weave", "fill", "knot"][k]
			var p := part(r)
			if p == null or p.mode != Festival.AT or not p.anim in ["ry_strip", "ry_weave", "ry_fill", "ry_knot"]:
				continue
			var to := world((float(RayaNights.ROW[k]) + float(RayaNights.ROW[k + 1])) * 0.5, 0.14, RayaNights.ROW_Z + 0.12) if k < 3 else world(RayaNights.TRAY.x - 0.03, 0.08, RayaNights.TRAY.y - 0.02)
			aim(r, to, c)

static func ketupat(f: Festival, v: Festival.Venue = null) -> Festival.Act:
	var hs := yards(f)
	if v == null and hs.is_empty():
		return null
	var a := Ketupat.new()
	a.f = f
	a.v = v if v != null else hs[mini(1, hs.size() - 1)]
	var low := Prefs.low
	a.solid = [[Vector2(0.6, ROW_Z + 0.1), 0.3], [Vector2(1.2, ROW_Z + 0.1), 0.3], [BOIL, 0.22]]
	a.keep = [[Vector2(1.5, 3.5), 0.5], [Vector2(0.8, 3.4), 0.5]]
	a.tufts = YARD
	a.marks = []
	for k in 4:
		var o := {"fem": 1, "must": k > 0}
		if k == 0:
			o = {"who": "kid", "fem": 1}
		elif low or k == 3:   # (in Saver the family has only a few grown up besides: here the old do it)
			o["old"] = true
		var r: String = ["strip", "weave", "fill", "knot"][k]
		var at := Vector2(ROW[k], ROW_Z)
		a.marks.append(who(r, at, at + Vector2(0, 1), "ry_" + r, o))
		a.score[r] = [[0.0, "ry_" + r]]
	# the one who sees to the pot and the pole
	var pot := v3(BOIL, 0.24)
	var stand := BOIL + Vector2(0.05, -0.4)
	var h: Array = [[0.0, "tm_feed", {"to": BOIL + Vector2(0.38, 0.05), "a": -PI * 0.5, "aim": v3(BOIL, 0.0)}]]
	for k in 5:
		var t := Ketupat.full(k)
		var hook := Vector2(hook_x(k + 1), POLE.y - 0.17)
		h.append_array([[t + 0.6, "tm_dab", {"to": TRAY + Vector2(0.18, -0.3), "a": toward(Vector2(0.18, -0.3), Vector2.ZERO), "aim": v3(TRAY, 0.08)}],
			[t + 3.4, "ry_dunk", {"to": stand, "a": toward(stand, BOIL), "aim": pot}],
			[t + 8.6, "ry_hang", {"to": hook, "a": 0.0, "aim": Vector3(hook.x, ModelsRaya.RACK, POLE.y), "speed": 1.0}],
			[t + 16.0, "tm_feed" if k % 2 == 0 else "tm_warm", {"to": BOIL + (Vector2(0.38, 0.05) if k % 2 == 0 else Vector2(0.34, -0.2)), "a": -PI * 0.5, "aim": v3(BOIL, 0.0)}]])
	a.marks.append(who("pot", BOIL + Vector2(0.38, 0.05), BOIL, "tm_feed", {"fem": 0}))
	a.score["pot"] = h
	# the lesson
	if not low:
		var t := LESSON
		var hand := v3(CHILD.lerp(GRAN, 0.5), 0.16)
		a.marks.append(who("child", CHILD, GRAN, "ry_crooked", {"who": "kid", "fem": 1}))
		a.marks.append(who("gran", GRAN, CHILD, "sit_floor", {"fem": 1, "old": true}))
		var ca := toward(CHILD, GRAN)
		var ga := toward(GRAN, CHILD)
		a.score["gran"] = [[0.0, "sit_floor", {"a": ga + 0.4}], [t, "ry_hold_out", {"a": ga, "aim": hand}], [t + 3.0, "ry_mend"], [t + 10.5, "ry_hold_out", {"aim": hand, "it": {"l": "ry_kp_case"}, "drop": 1.4}], [t + 14.0, "sit_floor", {"a": ga + 0.4}]]
		a.score["child"] = [[0.0, "ry_crooked", {"a": ca + 0.5}], [t, "ry_hold_out", {"a": ca, "aim": hand, "it": {"l": "ry_kp_crooked"}, "drop": 1.4}], [t + 3.0, "sit_floor", {"a": ca, "look": v3(GRAN, 0.2)}], [t + 10.5, "ry_hold_out", {"aim": hand}], [t + 14.0, "ry_look_what", {"a": 0.7}],
			[t + 21.0, "ry_weave_own", {"a": ca + 0.5}]]
	return a

# ---------- lemang ----------

class Lemang extends Kampung:
	func _init() -> void:
		super._init()
		by_day = true
		length = 180.0
		ends = 0.46
	func stage(c: float, dt: float) -> void:
		if dt > 0.0 and int(c / 11.0) != int((c - dt) / 11.0):
			cry("ember_hiss", 0.35)

## Glutinous rice and coconut milk in bamboo, leaning over the embers: somebody has to go along and turn every one of
## them, over and over, so that no side burns.
static func lemang(f: Festival, v: Festival.Venue = null) -> Festival.Act:
	var hs := yards(f)
	if v == null and hs.size() < 3:
		return null
	var a := Lemang.new()
	a.f = f
	a.v = v if v != null else hs[2]
	var at := Vector2(1.1, 2.7)
	a.things = [[ModelsStage.mesh("lemang"), at.x, at.y, 0.0]]
	a.solid = [[at, 0.4]]
	a.tufts = YARD
	a.marks = [who("man", at + Vector2(-0.36, 0.42), at, "ry_roll", {"fem": 0, "must": true}), who("child", at + Vector2(0.8, 0.3), at, "tm_wait", {"who": "kid"})]
	if not Prefs.low:
		a.marks.append(who("wife", at + Vector2(-0.8, 0.0), at, "tm_wait", {"fem": 1}))
	var l: Array = []
	for k in 22:   # along the row and back
		var q: int = [0, 1, 2, 3, 2, 1][k % 6]
		var x := at.x - 0.36 + 0.24 * q
		l.append([k * 8.0, "ry_roll", {"to": Vector2(x, at.y + 0.34), "a": PI, "aim": Vector3(x, 0.3, at.y + 0.07)}])
	var see := {"look": v3(at, 0.2), "k": 0.3}
	a.score = {"man": l, "child": [[0.0, "tm_wait", see], [20.0, "point", see], [24.0, "tm_wait", see], [60.0, "talk"], [70.0, "tm_wait", see]], "wife": [[0.0, "tm_wait", see], [16.0, "talk"], [40.0, "tm_wait", see], [90.0, "talk"]]}
	return a

# ---------- the lamps before the house ----------

const EACH := 6.4           # from one lamp to the next

class Likur extends Kampung:
	var lamps: RayaLamps
	var places := PackedVector3Array()
	var old := 0                # so many stand there from last evening
	var n := 3
	func _init() -> void:
		super._init()
		suit = "plain"
		patience = 16.0
	static func lit_at(k: int) -> float:
		return 1.0 + k * RayaNights.EACH + 4.3
	func build() -> void:
		mid = Vector3(v.at(v.w * 0.5, v.d + 0.4).x, 0, v.at(v.w * 0.5, v.d + 0.4).y)
	func stage(c: float, _dt: float) -> void:
		var lit := 0.0
		for k in n:
			lit += smoothstep(lit_at(k), lit_at(k) + 0.9, c)
		lamps.hold[v.b] = lit
		lamps.look(RayaLamps.before(f))
		var p := part("girl")
		if p != null and p.anim == "ry_count" and not Agents.HEADLESS:
			(p.u.node.get_meta(&"rig") as Anim.Rig).cue.y = floorf(lit)
	func closing() -> void:
		super.closing()
		lamps.hold.erase(v.b)

## An evening before the feast: the boy sets the stakes, the father lights one lamp after another, the girl keeps count.
static func likur(f: Festival, days: int) -> Festival.Act:
	var lamps := RayaLamps.of(f)
	var best: Game.Bld = null
	var bs := 1e9
	for b in f.homes(MALAY).slice(0, 6):
		if f._built_up(b) or b.id == "istana":
			continue
		var d := f.g.door(b)
		var o := f.of(b)
		var s := veil(f, d) + veil(f, o.at(o.w * 0.5 + 0.6, o.d + 0.5)) + veil(f, o.at(o.w * 0.5 - 0.6, o.d + 0.5)) + (0.0 if is_zero_approx(b.rot) else 1.5)
		if s < bs:
			bs = s
			best = b
	if best == null:
		return null
	var a := Likur.new()
	a.f = f
	a.v = f.of(best)
	a.lamps = lamps
	a.n = RayaLamps.nights(days)
	a.old = 0 if days == 3 else RayaLamps.nights(days + 1)
	a.length = 6.0 + EACH * a.n + 8.0
	var w := a.v.w
	var d := a.v.d
	var man: Array = []
	var boy: Array = []
	var see := {"k": 0.3}
	for k in a.n:
		var q := RayaLamps.place(w, d, k)
		var t := 1.0 + k * EACH
		var out := 1.0 if q.x > w * 0.5 else -1.0
		if k == 2:
			out = 1.0
		var from := q + Vector2(-0.3 * out, 0.16)
		man.append([maxf(0.0, t - 0.9), "idle", {"to": from, "a": toward(from, q), "it": {"r": "tm_lamp_hand"}}])
		man.append([t + 2.9, "tm_flame", {"to": from, "a": toward(from, q), "aim": v3(q, ModelsRaya.STAKE - 0.02)}])
		if k >= a.old:
			var there := q + Vector2(0.24 * out, 0.12)
			boy.append([maxf(0.0, t - 0.9), "ry_stake", {"to": there, "a": toward(there, q), "aim": v3(q, 0.24)}])
		else:
			boy.append([maxf(0.0, t - 0.9), "tm_wait", {"to": q + Vector2(0.3 * out, 0.3), "a": toward(q + Vector2(0.3 * out, 0.3), q), "k": 0.6}])
	var done := 1.0 + a.n * EACH + 0.5
	var house := Vector2(w * 0.5, d)
	var c0 := Vector2(w * 0.5 - 0.6, d + 0.8)
	man.append([done, "tm_proud", {"to": Vector2(w * 0.5 - 0.42, d + 0.72), "a": toward(Vector2(w * 0.5 - 0.42, d + 0.72), house) + 0.7}])
	man.append([done + 6.0, "talk"])
	boy.append([done, "look_up", {"to": Vector2(w * 0.5 + 0.44, d + 0.86), "a": -2.4}])
	boy.append([done + 4.0, "talk"])
	a.marks = [who("man", Vector2(w * 0.5, d + 0.5), house, "idle", {"fem": 0, "must": true, "it": {"r": "tm_lamp_hand"}}), who("boy", Vector2(w * 0.5 + 0.5, d + 0.6), house, "tm_wait", {"who": "kid", "fem": 0}), who("girl", c0, house, "ry_count", {"who": "kid", "fem": 1})]
	if not Prefs.low:
		a.marks.append(who("gran", Vector2(w * 0.5 - 1.0, d + 0.62), c0, "talk", {"fem": 1, "old": true}))
	a.score = {"man": man, "boy": boy, "girl": [[0.0, "ry_count", {"a": PI - 0.7}], [done, "clap"], [done + 4.0, "talk"]], "gran": [[0.0, "talk"], [8.0, "tm_wait", see], [20.0, "talk"], [done, "clap"], [done + 4.0, "talk"]]}
	return a

## What the plan of a day is given on the evenings before the eve (Festival._new_day).
static func evening(f: Festival, k: int) -> Array:
	return [RayaLamps.ON, 0.56, func() -> Festival.Act: return likur(f, k), "likur"]

static func before(f: Festival) -> Array:
	if f.g.run != null or f.forced != "":
		return []
	for k: int in [2, 3]:
		if RayaLamps._raya_in(f, k) and f.today.is_empty() and f.tomorrow.is_empty():
			return [evening(f, k)]
	return []

# ---------- the thin moon ----------

const SEEN := 14.0          # the second at which it begins to show

## Dry ground beside the water, open to where the sun goes down: from here one looks for the moon.
static func shore(f: Festival, near: Vector2) -> Vector2:
	var way := Staged.sunward(0.47)
	var best := Vector2(-1, -1)
	var bs := 1e9
	var sea := PackedVector2Array()
	for k in range(1, 7):
		for e: float in [-0.75, 0.0, 0.35]:
			sea.append(way.rotated(e) * k)
	for ring in 4:   # the near ones first: a good place soon found spares looking closely at the many far off
		for j in range(3, Terrain.N - 3):
			for i in range(3, Terrain.N - 3):
				var c := Vector2(i + 0.5, j + 0.5)
				var d := c.distance_to(near)
				if mini(3, int(d / 9.0)) != ring:
					continue
				var s := d * 0.6
				if s > bs:
					continue
				var wet := 0      # (water is asked for first: it costs next to nothing and tells the most)
				for e in sea:
					wet += int(f.g.terrain.tile(floori(c.x + e.x), floori(c.y + e.y)) == Terrain.WATER)
				s += 22.0 * maxf(0.0, 4.0 - wet) / 4.0
				if s > bs or not f.free_at(c):
					continue
				for q: Vector2 in [Vector2(1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(1, 1)]:
					s += (0.0 if f.free_at(c + q) else 2.5) + (3.0 if f.g.occ.has(Vector2i((c + q).floor())) else 0.0)
				for k in range(1, 5):
					for e: float in [-0.75, 0.0, 0.35]:
						var t := (c + way.rotated(e) * k).floor()
						if f.g.is_solid(Vector2i(t)) or f.g.terrain.tile(int(t.x), int(t.y)) == Terrain.JUNGLE:
							s += 3.0 / k
				if s < bs:
					s += veil(f, c) * 2.0
				if s < bs:
					s += veil(f, c + way * 0.6) * 1.5 + veil(f, c + Vector2(-0.6, 1.2)) * 1.5 + 2.5 * f.g.terrain.bars(c + Vector2(-0.3, 1.4), 1.4).size()
				if s < bs:
					bs = s
					best = c
	return best

class Moon extends Kampung:
	var moon: MeshInstance3D
	var way := Vector2.ZERO
	func _init() -> void:
		super._init()
		suit = "plain"
		length = 34.0
		patience = 14.0
		ends = 0.514
	func build() -> void:
		mid = Vector3(v.o.x, 0, v.o.y) + Vector3(way.x, 0, way.y) * 0.45
		var g := way * 1.4
		moon = put(MeshInstance3D.new(), g.x, g.y)
		moon.position = Vector3(v.o.x + g.x, f.g.terrain.walk_y(v.o.x, v.o.y) + 1.12, v.o.y + g.y)
		moon.mesh = ModelsRaya.crescent()
		moon.material_override = moon.mesh.surface_get_material(0).duplicate()
		moon.material_override.render_priority = 20      # (after the water, which it may stand before)
		moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	func stage(c: float, _dt: float) -> void:
		if not is_instance_valid(moon):
			return
		var w := smoothstep(RayaNights.SEEN, RayaNights.SEEN + 5.0, c)
		(moon.material_override as StandardMaterial3D).albedo_color.a = 0.95 * w * (1.0 - 0.5 * f.g.sky.overcast)
		moon.visible = w > 0.01
		moon.basis = f.main.rig.cam.global_basis.orthonormalized() * Basis.from_scale(Vector3.ONE * 0.23)
		once("there", RayaNights.SEEN + 3.2, func() -> void: cry("children_laugh", 0.4))
		once("glad", RayaNights.SEEN + 6.0, func() -> void: cry("chatter", 0.5))
		if Agents.HEADLESS:
			return
		var known := smoothstep(RayaNights.SEEN + 4.0, RayaNights.SEEN + 6.0, c)
		for r: String in role:
			var p := part(r)
			if p != null and p.anim == "ry_seek":
				(p.u.node.get_meta(&"rig") as Anim.Rig).cue.y = known

## The last sunset of the month: they stand by the water with a hand over their eyes, quite still. A child sees it first.
static func moon(f: Festival) -> Festival.Act:
	var m := f.g.find("masjid")
	var near := f.g.door(m) if m != null else f._heart()
	var at := shore(f, near)
	if at.x < 0.0:
		return null
	var a := Moon.new()
	a.f = f
	a.v = Festival.Venue.new()
	a.v.w = 0.0
	a.v.d = 0.0
	a.v.o = at
	a.way = Staged.sunward(0.47)
	var w := a.way
	var p := Vector2(-w.y, w.x)
	var face := atan2(w.x, w.y)
	var spot := func(along: float, side: float) -> Vector2: return w * along + p * side
	var put_ := func(r: String, along: float, side: float, more: Dictionary) -> void:
		var q: Vector2 = spot.call(along, side)
		a.marks.append(who(r, q, q + w, "ry_seek", more))
		a.score[r] = [[0.0, "ry_seek", {"a": face}]]
	put_.call("imam", 0.12, 0.12, {"who": "@imam", "fem": 0, "must": true})
	put_.call("elder", -0.2, -0.4, {"old": true, "fem": 0, "must": true})
	put_.call("man", -0.34, 0.42, {"fem": 0})
	put_.call("child", 0.5, -0.36, {"who": "kid"})
	put_.call("child2", 0.74, 0.08, {"who": "kid"})
	if not Prefs.low:
		put_.call("woman", -0.98, 0.3, {"fem": 1})
		put_.call("elder2", -0.68, -0.1, {"old": true})
	var up := {"look": Vector3(w.x * 1.4, 1.1, w.y * 1.4)}
	a.score["child"].append_array([[SEEN + 2.6, "point", {"a": face, "look": up["look"]}], [SEEN + 8.0, "cheer"], [SEEN + 12.0, "point", up]])
	a.score["child2"].append_array([[SEEN + 5.4, "point", up], [SEEN + 8.4, "cheer"], [SEEN + 13.0, "talk"]])
	a.score["elder"].append_array([[SEEN + 8.0, "talk", {"a": face + 1.4}]])
	a.score["imam"].append_array([[SEEN + 6.4, "talk", {"a": face - 1.1}], [SEEN + 12.0, "ry_seek", {"a": face}]])
	if a.score.has("woman"):
		a.score["woman"].append_array([[SEEN + 7.0, "talk", {"a": face + 0.8}]])
	if m != null:   # somebody runs to the mosque with the news
		var to := f._local(a.v, f.g.door(m))
		a.score["man"].append_array([[SEEN + 7.0, "listen", {"a": face + 2.0}], [SEEN + 9.4, "idle", {"to": to, "walk": "run", "speed": 2.3}]])
	else:
		a.score["man"].append([SEEN + 8.0, "talk"])
	return a

# ---------- the great drum ----------

const DRUM := Vector2(0.02, 3.42)         # beside the way to the gate
const SIDE := Vector2(0.7071, -0.7071)    # from the drum to the drummer: across the picture, so that both are seen from the side

class Drum extends Kampung:
	var stand := RayaNights.DRUM
	func _init() -> void:
		super._init()
		suit = "plain"
		length = 60.0
		patience = 10.0
		ends = 0.585
	func build() -> void:
		var d := stand
		mid = Vector3(v.at(d.x + 0.25, d.y).x, 0, v.at(d.x + 0.25, d.y).y)
		thing(ModelsRaya.mesh("beduk"), d.x, d.y, atan2(RayaNights.SIDE.x, RayaNights.SIDE.y))
	func stage(c: float, dt: float) -> void:
		var n := floorf(c / AnimsRaya.PHRASE)
		var u := c - n * AnimsRaya.PHRASE
		var p := part("drummer")
		if p == null or p.anim != "beduk" or p.mode != Festival.AT:
			return
		if dt > 0.0 and u - dt < 0.0:
			f.sound("beduk", mid)
		if not Agents.HEADLESS:
			var q := stand + RayaNights.SIDE * (ModelsRaya.DRUM_Z + 0.01)
			aim("drummer", world(q.x, ModelsRaya.DRUM_Y, q.y), u)

## The drum tells everybody who could not see it: tomorrow is the feast. It stands before the gate that evening.
static func drum(f: Festival) -> Festival.Act:
	var b := f.g.find("masjid")
	if b == null:
		return null
	var a := Drum.new()
	a.f = f
	a.v = f.of(b)
	var n := Vector2(0.7071, 0.7071)
	var least := 1e9
	for d: Vector2 in [DRUM, Vector2(-0.55, 3.75), Vector2(0.35, 4.0), Vector2(2.75, 3.6), Vector2(3.3, 3.75)]:   # beside the way, where trees and walls leave them to be seen
		var s := 0.0 if d == DRUM else 0.6
		for along: float in [0.47, 0.0, -0.55]:
			var q := a.v.at(d.x + SIDE.x * along, d.y + SIDE.y * along)
			s += veil(f, q) + (0.0 if f.free_at(q) or d == DRUM else 4.0)
		if s < least:
			least = s
			a.stand = d
	var at := func(along: float, near: float) -> Vector2: return a.stand + SIDE * along + n * near
	a.solid = [[a.stand, 0.3]]
	var me: Vector2 = at.call(0.47, 0.0)
	a.marks = [who("drummer", me, a.stand, "beduk", {"fem": 0, "must": true}), who("old", at.call(0.42, 1.05), a.stand, "listen", {"old": true, "fem": 0}), who("child", at.call(1.0, 0.24), a.stand, "tm_wait", {"who": "kid"})]
	if not Prefs.low:
		a.marks.append(who("wife", at.call(0.72, -0.55), a.stand, "listen", {"fem": 1}))
	var end := 5.0 * AnimsRaya.PHRASE
	a.score = {"drummer": [[0.0, "beduk", {"a": toward(me, a.stand)}], [end - 1.4, "wipe_brow"], [end + 3.0, "talk", {"a": 0.6}]],
		"old": [[0.0, "listen"], [20.0, "cs_nod"], [27.0, "listen"], [end, "talk"]], "child": [[0.0, "tm_wait", {"k": 0.9}], [9.0, "cheer"], [13.0, "tm_wait", {"k": 1.0}], [end, "clap"]], "wife": [[0.0, "listen"], [12.0, "talk"], [18.0, "listen"], [end, "clap"]]}
	return a

# ---------- the gateway of lamps ----------

const UP := 17.0            # it stands
const FIRST := 25.0         # the first lamp on it is lit
const TOUCH := 1.2          # from one to the next

class Arch extends Kampung:
	var lamps: RayaLamps
	var at := Vector2.ZERO
	var ropes: Array[MeshInstance3D] = []
	var taper: Node3D
	var _hand := Vector3.ZERO
	func _init() -> void:
		super._init()
		suit = "plain"
		length = 62.0
		patience = 14.0
		ends = 0.62
	func build() -> void:
		mid = Vector3(v.at(at.x, at.y).x, 0, v.at(at.x, at.y).y)
		for k in 2:
			var r := MeshInstance3D.new()
			r.mesh = ModelsRaya.mesh("cord")
			r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			f.add_child(r)
			props.append(r)
			ropes.append(r)
		taper = Node3D.new()
		Staged.put_mesh(taper, ModelsRaya.mesh("taper"))
		Staged.put_mesh(taper, Staged.flames([[Vector3(0, ModelsRaya.TAPER - 0.01, 0), 0.02, 0.07]], -0.4, 0.0))
		f.add_child(taper)
		props.append(taper)
		lamps.hold["gate"] = 0.0
		lamps._gateway(1, 0.5)
	## How far down it still is: three heaves, each a little further, and a rest between.
	static func lies(c: float) -> float:
		return 1.0 - 0.3 * smoothstep(5.0, 7.4, c) - 0.36 * smoothstep(8.8, 11.4, c) - 0.34 * smoothstep(12.8, 15.6, c)
	static func strain(c: float) -> float:
		return Anim.hill(c, 4.4, 5.2, 7.2, 7.9) + Anim.hill(c, 8.4, 9.0, 11.2, 11.8) + Anim.hill(c, 12.4, 13.0, 15.4, 16.2)
	func lit(c: float) -> float:
		return clampf((c - RayaNights.FIRST) / RayaNights.TOUCH + 0.6, 0.0, ModelsRaya.LAMPS)
	func stage(c: float, dt: float) -> void:
		if lamps.gate == null or not is_instance_valid(lamps.gate):
			return
		var g := lamps.gate
		var down := lies(c)
		g.raise(down)
		g.row.set_lit(floorf(lit(c) * 4.0) / 4.0)
		once("wood", 5.2, func() -> void: cry("wood_creak", 0.4))
		once("stand", 16.4, func() -> void: cry("pound", 0.4))
		once("clap", RayaNights.FIRST + RayaNights.TOUCH * ModelsRaya.LAMPS, func() -> void: cry("clap", 0.5))
		var on := c < 23.0
		var tilt := down * 1.5
		var pull := strain(c)
		for k in 2:
			var s := -1.0 if k == 0 else 1.0
			# those who lift: their hands on the posts, nearer the foot the higher it stands
			var h := 0.36
			var far := clampf(h / maxf(cos(tilt), 0.28), 0.36, 1.05)
			var post := Vector3(s * (ModelsRaya.POST_X - 0.065), far * cos(tilt), far * sin(tilt))
			var r := "lift%d" % k
			if on:
				place(r, at + Vector2(post.x, post.z + 0.24), at + Vector2(post.x, 0.0), dt)
				_aim(r, "ry_heave", world(at.x + post.x, 0, at.y) + _turned(Vector3(0, post.y, post.z)), -pull)
			# those who pull: a rope each from the shoulder of the arch
			var top := Vector3(s * 0.42, 1.12 * cos(tilt), 1.12 * sin(tilt))
			var mine := Vector3(s * 0.34, 0.27, -0.66 + 0.06 * pull)
			var a := world(at.x + top.x, 0, at.y) + _turned(Vector3(0, top.y, top.z))
			var b := world(at.x + mine.x, mine.y, at.y + mine.z)
			ropes[k].visible = c > 1.0 and on
			var y := a - b
			var x := y.cross(Vector3.UP).normalized()
			ropes[k].transform = Transform3D(Basis(x, y, x.cross(y.normalized())), b)
			_aim("pull%d" % k, "ry_heave", b, pull)
		_light(c, dt)
	func _turned(q: Vector3) -> Vector3:
		return q.rotated(Vector3.UP, v.rot)
	func _aim(r: String, anim: String, to: Vector3, y: float) -> void:
		var p := part(r)
		if p != null and p.anim == anim and p.mode == Festival.AT and not Agents.HEADLESS:
			aim(r, to, y)
	## The boy with the taper walks from lamp to lamp; its burning end is at the one that is just catching.
	func _light(c: float, dt: float) -> void:
		var p := part("boy")
		taper.visible = p != null and p.mode == Festival.AT and p.anim == "ry_taper"
		if not taper.visible:
			return
		var q := clampf((c - RayaNights.FIRST) / RayaNights.TOUCH, 0.0, ModelsRaya.LAMPS - 1.0)
		var k := int(q)
		var u := smoothstep(0.45, 1.0, q - k)
		var places := lamps.gate.row.places
		var here := (places[k] as Vector3).lerp(places[mini(k + 1, ModelsRaya.LAMPS - 1)], u) + Vector3(0, 0.03 + 0.05 * sin(u * PI), 0.03)
		if c > RayaNights.FIRST + RayaNights.TOUCH * ModelsRaya.LAMPS:
			here = Vector3(0.62, 0.9, 0.5)
		var stand := at + Vector2(clampf(here.x * 0.72, -0.5, 0.5), 0.52)
		var was := p.u.pos
		place("boy", stand, at + Vector2(here.x, 0.0), dt)
		var tip := lamps.gate.transform * here
		var hold_ := p.u.node.position + Vector3(0, 0.24 * p.u.node.scale.y, 0)
		var way := tip - hold_
		var dir := way.normalized()
		var grip := tip - dir * ModelsRaya.TAPER
		if way.length() < ModelsRaya.TAPER:   # a low lamp: he holds it higher up and the end is out behind him
			grip = hold_ + dir * 0.1
		var x := dir.cross(Vector3.FORWARD).normalized()
		taper.transform = Transform3D(Basis(x, dir, x.cross(dir)), tip - dir * ModelsRaya.TAPER)
		if not Agents.HEADLESS:
			aim("boy", grip + dir * 0.05, clampf((here.y - 0.5) / 0.8, 0.0, 1.0), clampf(was.distance_to(p.u.pos) / maxf(dt, 0.01) * 4.0, 0.0, 1.0))
	func closing() -> void:
		super.closing()
		lamps.hold.erase("gate")

## On the way to the mosque four of them raise the gateway of split bamboo: two lift, two pull. Then a boy with a long
## taper goes from lamp to lamp, and the arch draws itself in light.
static func arch(f: Festival) -> Festival.Act:
	var lamps := RayaLamps.of(f)
	var s := lamps.spot()
	if s.is_empty():
		return null
	var a := Arch.new()
	a.f = f
	a.v = s[0]
	a.lamps = lamps
	a.at = Vector2(s[1], s[2])
	var at := a.at
	a.marks = []
	for k in 2:
		var x := (-1.0 if k == 0 else 1.0)
		var lift := at + Vector2(x * (ModelsRaya.POST_X - 0.065), 1.28)
		var pull := at + Vector2(x * 0.34, -0.9)
		a.marks.append(who("lift%d" % k, lift, lift + Vector2(0, -1), "ry_heave", {"fem": 0, "must": true}))
		a.marks.append(who("pull%d" % k, pull, pull + Vector2(0, 1), "ry_heave", {"fem": 0, "must": k == 0}))
		var off := at + Vector2(x * 1.0, 0.7 + 0.12 * k)
		a.score["lift%d" % k] = [[0.0, "ry_heave", {"a": PI}], [UP + 0.6, "ry_stake", {"aim": Vector3(at.x + x * (ModelsRaya.POST_X - 0.065), 0.3, at.y)}], [UP + 4.0, "tm_proud"], [UP + 8.0, "talk", {"to": off, "a": toward(off, at)}], [FIRST + 14.0, "look_up"], [FIRST + 26.0, "clap"], [FIRST + 31.0, "talk"]]
		var by := at + Vector2(x * 1.05, 0.05 - 0.2 * k)
		a.score["pull%d" % k] = [[0.0, "ry_heave", {"a": 0.0}], [UP + 5.5, "talk", {"to": by, "a": toward(by, at + Vector2(0, 0.6))}], [FIRST + 4.0, "look_up"], [FIRST + 26.5, "clap"], [FIRST + 32.0, "talk"]]
	a.marks.append(who("boy", at + Vector2(-1.0, 0.95), at, "tm_wait", {"who": "kid", "fem": 0}))
	a.score["boy"] = [[0.0, "tm_wait", {"look": v3(at, 0.6), "k": 0.5}], [FIRST - 4.0, "ry_taper", {"to": at + Vector2(-0.45, 0.52), "a": PI}], [FIRST + 29.5, "tm_proud", {"to": at + Vector2(0.55, 0.85), "a": -2.6}]]
	if not Prefs.low:
		var q := at + Vector2(0.3, 1.5)
		a.marks.append(who("small", q, at, "tm_wait", {"who": "kid"}))
		a.score["small"] = [[0.0, "tm_wait", {"k": 0.5}], [FIRST + 6.0, "point", {"look": v3(at, 1.0)}], [FIRST + 12.0, "tm_wait", {"k": 0.9}], [FIRST + 26.0, "cheer"], [FIRST + 31.0, "look_up"]]
	return a

# ---------- from house to house ----------

const WALK := 1.3

class Rounds extends Kampung:
	var stops: Array = []       # per house [its yard, the second they sit down there, the second they rise]
	var cups: Array = []
	func _init() -> void:
		super._init()
		suit = "plain"
		patience = 8.0
		ends = 0.74
	func build() -> void:
		var at := v.at(1.0, 3.0)
		mid = Vector3(at.x, 0, at.y)
		for k in stops.size():
			var w: Festival.Venue = stops[k][0]
			f.prop(self, ModelsRaya.mesh("mat_big"), w.at(1.0, 2.9), w.rot)
			var lamp := Staged.Row.new([Vector3.ZERO], ModelsRaya.mesh("cup"), Vector3(0, 0.022, 0))   # a light in their middle
			lamp.tall = 0.09
			var at_ := w.at(1.0, 2.9)
			lamp.position = Vector3(at_.x, f.g.terrain.walk_y(at_.x, at_.y) + 0.01, at_.y)
			lamp.set_lit(1.0)
			f.add_child(lamp)
			props.append(lamp)
			var s := f.prop(self, ModelsRaya.mesh("shoes"), w.at(1.0, 3.52), w.rot)
			s.set_meta("k", k)
			cups.append(s)
	func stage(c: float, dt: float) -> void:
		for k in stops.size():
			cups[k].visible = c > float(stops[k][1]) + 4.0 and c < float(stops[k][2]) + 1.6
			if c > float(stops[k][1]) - 5.0:
				var at := (stops[k][0] as Festival.Venue).at(1.0, 2.9)
				mid = Vector3(at.x, 0, at.y)
			if dt > 0.0 and c > float(stops[k][1]) + 5.0 and c < float(stops[k][2]) - 2.0 and int(c / 4.0) != int((c - dt) / 4.0):
				f.sound("chatter", mid, 0.12)
		if Agents.HEADLESS:
			return
		for r: String in role:
			var p := part(r)
			if p != null and p.anim == "ry_murmur":
				(p.u.node.get_meta(&"rig") as Anim.Rig).cue.y = c

## Men and boys go by torchlight from ladder to ladder: sandals off, a while together on the mat, a cup, and up again;
## at every house somebody gets up and goes along.
static func rounds(f: Festival) -> Festival.Act:
	var hs := yards(f)
	if hs.is_empty():
		return null
	var a := Rounds.new()
	a.f = f
	var first_ := 1e9
	for v in hs:   # they set out where the next house is nearest
		for w in hs:
			var d := v.at(1.0, 3.0).distance_to(w.at(1.0, 3.0)) + 0.5 * hs.find(v)
			if w != v and d < first_:
				first_ = d
				a.v = v
	if a.v == null:
		a.v = hs[0]
	var go := 0.0
	var from := a.v.at(1.0, 3.0)
	var left: Array[Festival.Venue] = hs.duplicate()
	while not left.is_empty():   # always to the nearest that is still to come
		var near := a.v if a.stops.is_empty() else left[0]
		for v in left:
			if not a.stops.is_empty() and v.at(1.0, 3.0).distance_to(from) < near.at(1.0, 3.0).distance_to(from):
				near = v
		left.erase(near)
		var to := near.at(1.0, 3.0)
		var walk := 3.0 if a.stops.is_empty() else to.distance_to(from) * 1.3 / WALK + 2.0
		if not a.stops.is_empty() and go + walk + 16.0 > 72.0:
			break
		a.stops.append([near, go + walk, go + walk + 14.0])
		go += walk + 16.0
		from = to
	a.length = go + 4.0
	for e: Array in a.stops:
		a.mats.append([f._local(a.v, (e[0] as Festival.Venue).at(1.0, 2.9)), Vector2(0.5, 0.5)])
		for q: Vector2 in YARD:
			a.tufts.append(f._local(a.v, (e[0] as Festival.Venue).at(q.x, q.y)))
	var low := Prefs.low
	var n := 5 if low else 6
	var seats: Array = []
	for k in 8:   # round three sides of the mat; the side the player looks in from stays open
		seats.append([Vector2(0.66 + 0.34 * k, 2.48), 0.0] if k < 3 else ([Vector2(0.46, 2.78 + 0.32 * (k - 3)), PI * 0.5] if k < 5 else [Vector2(1.54, 2.74 + 0.3 * (k - 5)), -PI * 0.5]))
	for q in n + a.stops.size() - 1:
		var r := "m%d" % q
		var kid := q == 2 or q == 5
		var join := maxi(0, q - n + 1)      # those who get up at a house and go along
		var o := {"fem": 0}
		if kid:
			o = {"who": "kid", "fem": 0}
		elif q == 0:
			o["old"] = true
			o["must"] = true
		var l: Array = []
		var w0: Festival.Venue = a.stops[maxi(0, join - 1)][0]
		for k in a.stops.size():
			if k < join - 1:
				continue
			var yard: Festival.Venue = a.stops[k][0]
			var s: Array = seats[q % 8]
			var torch: Dictionary = {"r": "hand_torch_go"} if q == 1 or q == 3 else {}
			var gate_ := f._local(a.v, yard.at(0.62 + 0.13 * q, 3.75 + 0.12 * (q % 2)))
			var seat := f._local(a.v, yard.at((s[0] as Vector2).x, (s[0] as Vector2).y))
			var t0: float = a.stops[k][1]
			var t1: float = a.stops[k][2]
			if k >= join:
				var set_off := 0.0 if k == 0 else float(a.stops[k - 1][2]) + 0.25 * q
				l.append([set_off, "idle", {"to": gate_, "a": PI, "it": torch, "walk": "torch_walk" if not torch.is_empty() else "walk", "speed": WALK}])
			else:
				l.append([0.0, "ry_murmur", {"to": seat, "a": s[1]}])
			if not torch.is_empty() and q == 1:   # one of the two with a torch stays standing and gives them light
				l.append([t0 + 1.0, "torch_look", {"to": f._local(a.v, yard.at(0.2, 2.36)), "a": 0.7, "it": torch, "walk": "torch_walk"}])
				if k == a.stops.size() - 1:
					l.append([t1, "torch_look", {"to": gate_, "a": PI, "it": torch, "walk": "torch_walk"}])
				continue
			if k >= join:
				l.append([t0 - 1.2 + 0.2 * q, "cs_shoes"])
				l.append([t0 + 4.0 + 0.2 * q, "ry_murmur", {"to": seat, "a": s[1]}])
			l.append([t0 + 8.6 + 0.2 * q, "ry_sip", {"to": seat, "a": s[1]}])
			if k == a.stops.size() - 1:
				l.append([t1 + 0.2 * q, "talk", {"to": gate_, "a": PI + 0.5 * sin(q * 2.0)}])
		var first := f._local(w0, w0.at(1.0, 3.8))
		var at0 := f._local(a.v, w0.at(first.x + 0.2 * (q % 3), first.y))
		a.marks.append(who(r, at0, at0 + Vector2(0, -1), "idle", o))
		a.score[r] = l
	# she who brings the cups at the first house
	if not low:
		var tray := Vector2(1.95, 3.35)
		a.marks.append(who("host", tray, Vector2(1, 2.9), "idle", {"fem": 1}))
		var t: float = a.stops[0][1]
		a.score["host"] = [[0.0, "tm_offer", {"to": tray, "a": toward(tray, Vector2(1, 2.9)), "aim": v3(tray + Vector2(-0.12, -0.12), 0.24), "it": {"both": "ry_cups"}}], [t + 6.0, "tm_lay", {"to": Vector2(1.3, 3.3), "a": -2.6, "aim": Vector3(1.12, 0.03, 2.98), "it": {"both": "ry_cups"}, "drop": 99.0}], [t + 10.0, "listen", {"to": tray, "a": toward(tray, Vector2(1, 2.9))}], [a.stops[0][2] + 1.0, "wave", {"a": toward(tray, Vector2(1.0, 3.8))}], [a.stops[0][2] + 7.0, "listen", {"a": -0.9}]]
		# her daughter beside her, who looks after them
		var by := tray + Vector2(-0.3, 0.22)
		a.marks.append(who("girl", by, Vector2(1, 2.9), "tm_wait", {"who": "kid", "fem": 1}))
		a.score["girl"] = [[0.0, "tm_wait", {"a": toward(by, Vector2(1, 2.9)), "k": 0.2}], [a.stops[0][2] + 2.0, "wave", {"a": toward(by, Vector2(1.0, 3.8))}], [a.stops[0][2] + 7.0, "tm_wait", {"a": 0.9, "k": 0.2}]]
	return a

# ---------- when ----------

static func plan(f: Festival) -> Array:
	return [[0.115, 0.446, func() -> Festival.Act: return pan(f), "main"],
		[0.22, 0.455, func() -> Festival.Act: return ketupat(f), "show"],
		[0.173, 0.46, func() -> Festival.Act: return lemang(f) if not Prefs.low else null, "lemang"],
		[0.447, 0.516, func() -> Festival.Act: return moon(f), "main"],
		[0.489, 0.588, func() -> Festival.Act: return drum(f), "drum"],
		[0.516, 0.623, func() -> Festival.Act: return arch(f), "main"],
		[0.623, 0.742, func() -> Festival.Act: return rounds(f), "main"]]
