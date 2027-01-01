class_name Heft
extends RefCounted
## What is borne has a weight, and what hangs comes after (Anim.pose calls this, for whoever is posed in full):
##   - of(): how heavy a load is, 0 a bundle of cloth .. 1 tin ore. The walks of the bearers (AnimsCore, AnimsLife, Cargo) read it
##     from Rig.heft: bent under it, lower in the knees, shorter steps. How fast they get on is never touched: only the picture;
##   - swing(): one pendulum for each bearer. At a stop the baskets on a pole go on a little and come back, in a turn they stay
##     behind, and the pole gives under them. Nothing of that in Saver or far off;
##   - clear(): a long handle that would go through the face, the headcloth or the chest is held so much farther off, with both
##     hands still on it. Heads here are big, those of children bigger, and one pose serves everybody.

const J := Anim.J

## How heavy a usual load of each look is (Cargo); a small one is less, a big one more.
const LOOKS := {"padi": 0.7, "ikan": 0.45, "daging": 0.5, "kayu": 0.9, "rempah": 0.25, "timah": 1.0, "emas": 0.7, "cili": 0.15, "makanan": 0.25,
	"tuak": 0.6, "keris": 0.35, "ubat": 0.1, "air": 0.9, "tarah": 1.0, "arang": 0.45, "serat": 0.1, "kain": 0.1, "kain_celup": 0.1, "kain_halus": 0.1,
	"hanks": 0.1, "bijih": 1.0, "baju_kulit": 0.5, "padi_sheaf": 0.3, "kayu_split": 0.65, "venison": 0.8, "fowl": 0.3, "ayam": 0.3, "buyung": 0.85,
	"buluh": 0.7, "timah_ikat": 1.0}
const THINGS := {"load_wood": 0.7, "load_meat": 0.5, "load_padi": 0.5, "load_ore": 1.0, "water_pot": 0.85, "pole_loads": 0.7, "log_shoulder": 0.9,
	"sack": 0.9, "tin_block": 1.0, "pen_bucket": 0.6, "tangga_gajah": 0.5, "bundle": 0.4}
## Things that hang from the hand, and swing in it.
const HANGS := {"basket": 1, "pail": 1, "lantern_hand": 1, "dusk_lamp": 1, "dusk_lamp_go": 1}
## Held to the face on purpose, or too wide to have a side.
const CLOSE := {"flute": 1, "tm_conch": 1, "erhu": 1, "leaf_shade": 1, "hand_bell": 1}

static func of(id: String) -> float:
	if id.begins_with("cg:"):
		var a := id.substr(3).split("/")
		return minf(1.0, float(LOOKS.get(a[0], 0.3)) * [0.65, 1.0, 1.35][int(a[2])]) if a.size() > 2 else 0.3
	return THINGS.get(id, 0.0)

## Told by Rig._set_slot whenever a hand or a shoulder takes up something else.
static func taken(r: Anim.Rig, k: int, id: String) -> void:
	if k < 2:
		r.long[k] = _long(id)
		r.hangs[k] = 1 if HANGS.has(id) else 0
	else:
		r.heft = 0.0
		r.pole_on = false
		for q in range(2, 6):
			r.heft = maxf(r.heft, of(r.ids[q]))
		if r.ids[5] != "":   # baskets on a pole, a bundle on a stick: what hangs, not a log and not the kavadi
			r.pole_on = r.ids[5] == "pole_loads" or r.ids[5].contains("/pole/") or (r.ids[5].begins_with("cg:") and not (r.ids[5].get_slice("/", 0).substr(3) in ["kayu", "tarah", "buluh", "kayu_split"]))
	r.sways = r.heft > 0.0 or r.hangs[0] != 0 or r.hangs[1] != 0

## Under it: steps this much shorter (and so many more of them: the ground goes by as fast as ever)...
static func steps(r: Anim.Rig) -> float:
	return 1.0 - 0.15 * r.heft

## ...bent forward against it (`lean` < 0: leaning back, with the load before the belly), and lower in the knees.
static func bear(p: PackedVector3Array, r: Anim.Rig, lean: float) -> void:
	var w := r.heft
	if w < 0.3:
		return
	w = (w - 0.3) / 0.7
	p[J.HIPR].x += lean * 0.35 * w
	p[J.CHEST].x += lean * 0.65 * w
	p[J.HEAD].x -= lean * (0.6 if lean > 0.0 else 0.2) * w   # (the chin stays clear of what is before the chest)
	p[J.HIPS].y -= 0.012 * w

## However much the bearer bends, the pole lies level on the shoulder (else the basket before them drags on the ground).
static func level(p: PackedVector3Array) -> void:
	var tip := (p[J.HIPR].x + p[J.CHEST].x) * 0.85
	p[J.LOAD_R].x -= tip
	for side in 2:
		var ik := p[J.IK_L + side * 5]
		if ik.x > 0.999 and ik.y == float(Anim.CHEST):
			p[J.TGT_L + side * 5].y += p[J.TGT_L + side * 5].z * sin(tip)

# ---------- on the head ----------

const END := Vector3(0.163, -0.09, 0.041)   # where a hand has the end of the head cloth, from where the load stands

## An arm is too short to reach what stands on a head this big. So the cloth it stands on has two long ends that come down at the
## temples, and it is those that are held: one, or with a heavy load both.
static func at_cloth(p: PackedVector3Array, r: Anim.Rig, side: int) -> void:
	var at := Vector3(END.x, r.head_top + END.y, 0.035)
	if side == Anim.R:
		at.x = -at.x
	Anim.hand(p, side, at, Anim.HEAD, 0.35)

## The two ends, for the mesh of a load that stands on y = 0.
static func ends(b: MB, col: Color, mat: float) -> void:
	for s: float in [-1.0, 1.0]:
		b.tube(PackedVector3Array([Vector3(s * 0.035, 0.006, 0.0), Vector3(s * 0.085, -0.006, 0.012), Vector3(s * 0.132, -0.036, 0.028), Vector3(s * END.x, END.y, END.z), Vector3(s * 0.172, -0.128, 0.046)]), 0.0095, col, mat, 4, 0.013)

static var _reach := {}

## From where to where a thing reaches along its handle, and how thick it is there (nothing for what is short).
static func _long(id: String) -> Vector3:
	if id == "" or id == "none" or CLOSE.has(id):
		return Vector3.ZERO
	if not _reach.has(id):
		var m := Anim.item(id)
		var v := Vector3.ZERO
		if m != null:
			var b := m.get_aabb()
			var thick := (b.size.x + b.size.z) * 0.25   # (the head of a hammer, the blade of an adze)
			if b.size.y > 0.13 and b.size.y > minf(b.size.x, b.size.z) * 1.5:
				v = Vector3(b.position.y + 0.008, b.end.y - 0.008, clampf(thick, 0.008, 0.038))
		_reach[id] = v
	return _reach[id]

# ---------- clear of the head ----------

const HEAD_AT := Vector3(0, 0.145, 0)           # the middle of the head from the neck, and how big it is with hair and cloth
const HEAD_R := Vector3(0.152, 0.13, 0.145)
const BODY_AT := Vector3(0, 0.055, 0.012)       # the chest from the waist
const BODY_R := Vector3(0.07, 0.11, 0.07)
const MOST := 0.13                              # never held off farther than this

static func clear(r: Anim.Rig, p: PackedVector3Array) -> void:
	var framed := false
	var qg := Quaternion.IDENTITY
	var qk := Quaternion.IDENTITY
	var cg := Vector3.ZERO
	var nk := Vector3.ZERO
	for k in 2:   # slot 0 is the right hand
		var lg := r.long[k]
		var side := 1 - k
		var o := side * 5
		if lg.z == 0.0 or p[J.IK_L + o].x < 0.999 or r.tip_on == side:
			continue
		var qh := Quaternion.from_euler(p[J.HIPR])
		if not framed:
			framed = true
			qg = qh * Quaternion.from_euler(p[J.CHEST])
			cg = p[J.HIPS] + Anim.P_HIP + qh * (Anim.P_WAIST - Anim.P_HIP)
			nk = cg + qg * (Anim.P_NECK - Anim.P_WAIST)
			qk = qg * Quaternion.from_euler(p[J.HEAD])
		var sp := int(p[J.IK_L + o].y)
		var f := qg if sp == Anim.CHEST else (Quaternion.IDENTITY if sp == Anim.ROOT else (qk if sp == Anim.HEAD else qh))
		var at := _root(p[J.TGT_L + o], sp, qg, qk, qh, cg, nk, p, r.head_s)
		var dir := f * (Quaternion.from_euler(p[J.ITEM_L + side]) * Vector3.UP)
		var a := at + dir * lg.x
		var b := at + dir * lg.y
		var ki := qk.inverse()
		var hs := r.head_s
		var d := qk * _off(ki * (a - nk) / hs - HEAD_AT, ki * (b - nk) / hs - HEAD_AT, HEAD_R + Vector3.ONE * (lg.z / hs)) * hs
		var gi := qg.inverse()
		d += qg * _off(gi * (a + d - cg) - BODY_AT, gi * (b + d - cg) - BODY_AT, BODY_R + Vector3.ONE * lg.z)
		if d == Vector3.ZERO:
			continue
		d = d.limit_length(MOST)
		p[J.TGT_L + o] += f.inverse() * d / (hs if sp == Anim.HEAD else 1.0)
		# the other hand, when it is on the same handle
		var u := (1 - side) * 5
		if p[J.IK_L + u].x < 0.999:
			continue
		var sq := int(p[J.IK_L + u].y)
		var two := _root(p[J.TGT_L + u], sq, qg, qk, qh, cg, nk, p, hs) - a
		var along := clampf(two.dot(dir), 0.0, lg.y - lg.x)
		if (two - dir * along).length_squared() < 0.0016:
			var fu := qg if sq == Anim.CHEST else (Quaternion.IDENTITY if sq == Anim.ROOT else (qk if sq == Anim.HEAD else qh))
			p[J.TGT_L + u] += fu.inverse() * d / (hs if sq == Anim.HEAD else 1.0)

## A hand's place in the figure's own space.
static func _root(v: Vector3, sp: int, qg: Quaternion, qk: Quaternion, qh: Quaternion, cg: Vector3, nk: Vector3, p: PackedVector3Array, hs: float) -> Vector3:
	match sp:
		Anim.CHEST:
			return cg + qg * (v - Anim.P_WAIST)
		Anim.HEAD:
			return nk + qk * ((v - Anim.P_NECK) * hs)
		Anim.HIPS:
			return p[J.HIPS] + Anim.P_HIP + qh * (v - Anim.P_HIP)
	return v

## How far the line from a to b has to go to be outside an egg of these half widths about the origin.
static func _off(a: Vector3, b: Vector3, r: Vector3) -> Vector3:
	var u := a / r
	var w := b / r - u
	var c := u + w * clampf(-u.dot(w) / maxf(0.0001, w.length_squared()), 0.0, 1.0)
	var ln := c.length_squared()
	if ln >= 1.0:
		return Vector3.ZERO
	if ln < 0.01:   # right through the middle: to the front of it
		c += Vector3(0, 0, 0.1)
		ln = c.length_squared()
	ln = sqrt(ln)
	return c * (1.0 / ln - 1.0) * r

# ---------- the load comes after ----------

const PULL := 46.0      # how it is drawn back to where it hangs (about once a second)...
const DRAG := 5.2       # ...and comes to rest
const WIDE := Vector3(0.34, 0.3, 0.3)

## r.sw: how far the load hangs forward, to the own left, and how far it is turned behind. Before the joints are worked out.
static func swing(r: Anim.Rig, p: PackedVector3Array, dt: float) -> void:
	var yaw := r.root.rotation.y
	var turn := angle_difference(r.sw_yaw, yaw)
	var quick := clampf(r.vel - r.sw_vel, -0.5, 0.5)
	r.sw_yaw = yaw
	r.sw_vel = r.vel
	if absf(turn) > 1.0 or dt > 0.3:   # set down somewhere else, or not looked at for a while
		turn = 0.0
		r.sw = Vector3.ZERO
		r.sw_v = Vector3.ZERO
	var w := lerpf(0.35, 1.0, r.heft) if r.heft > 0.0 else 0.8
	var v := r.sw_v + Vector3(-quick * 6.5, -turn * (r.vel * 4.5 + 0.5), -turn * 1.9) * w
	if r.stride > 0.0 and r.heft > 0.0:   # the steps keep it going a little
		var a := r.ph * TAU
		v += Vector3(sin(a * 2.0) * 20.0, cos(a) * 5.0, 0) * (r.heft * minf(1.0, r.vel * 2.4) * (1.0 - r.halt) * dt)
	var h := minf(dt, 0.1) * 0.5
	var s := r.sw
	for q in 2:
		v -= (s * PULL + v * DRAG) * h
		s += v * h
	r.sw = s.clamp(-WIDE, WIDE)
	r.sw_v = v
	if r.pole_on:   # (with the lean of starting and stopping too it stays near level)
		var tip := p[J.HIPR].x + p[J.CHEST].x + p[J.LOAD_R].x
		var back := clampf(tip, -0.13, 0.05) - tip
		p[J.LOAD_R].x += back
		for side in 2:
			if p[J.IK_L + side * 5].x > 0.0 and p[J.IK_L + side * 5].y == float(Anim.CHEST):
				p[J.TGT_L + side * 5].y -= p[J.TGT_L + side * 5].z * sin(back)
	if r.ids[5] != "" and r.heft > 0.0:   # the whole pole turns behind, and the hand on it goes along
		var z := s.z * (0.8 if r.pole_on else 0.3)
		p[J.LOAD_R].y += z
		for side in 2:
			var ik := p[J.IK_L + side * 5]
			if ik.x > 0.0 and ik.y == float(Anim.CHEST):
				p[J.TGT_L + side * 5].x += p[J.TGT_L + side * 5].z * sin(z)

## Where the thing in slot q is, with what hangs of it behind.
static func hung(r: Anim.Rig, q: int, xf: Transform3D) -> Transform3D:
	var s := r.sw
	match q:
		0, 1:
			if r.hangs[q] != 0:
				xf.basis = Basis.from_euler(Vector3(-s.x, 0, s.y)) * xf.basis
		5:
			if r.blend > 0.0:   # from one movement into the next the body is half way: the pole stays near level, held where the hand is
				var z := xf.basis.z.normalized()
				var d := clampf(z.y, -0.05, 0.13) - z.y
				if d != 0.0 and r.pole_on:
					var g := xf * Vector3(0, 0, 0.11)
					var turn := Basis(xf.basis.x.normalized(), -d)
					xf = Transform3D(turn * xf.basis, g + turn * (xf.origin - g))
			if r.pole_on:   # the pole stays on the shoulder, and the farther below it, the farther behind; its ends give
				var b := xf.basis
				var give := 1.0 + clampf(r.sw_v.x * 0.012, -0.05, 0.05) * r.heft
				xf.basis = Basis(b.x, b.y * give - b.x * s.y - b.z * s.x, b.z)
		2:
			xf.basis = xf.basis * Basis.from_euler(Vector3(s.x * 0.22, 0, -s.y * 0.2))
		3:
			xf.basis = xf.basis * Basis.from_euler(Vector3(s.x * 0.28, 0, -s.y * 0.28))
		4:
			xf.basis = xf.basis * Basis.from_euler(Vector3(clampf(s.x * 0.2, -0.05, 0.03), 0, -s.y * 0.25))
	return xf
