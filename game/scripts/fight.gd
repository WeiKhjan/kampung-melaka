class_name Fight
extends RefCounted
## How a blow lands, for warriors, raiders, the tiger, hunters and their game.
##
## Everything of a hit happens on ONE moment, the contact: the swing is begun and its pose is timed so that the
## weapon arrives CONTACT seconds later, and only then is there damage, the sound, the sparks, a short stop of both
## bodies (hit-stop: the eye reads it as weight), the victim's recoil along the blow (a damped spring, so it whips
## back past upright once), the knock-back and the flinch that breaks off whatever he was about to do. A heavy blow
## is slower and has more of all of it; now and then a blow is met with the blade instead. Whoever is killed goes
## down the way the blow sent him.
##
## Knock-back, the step into a blow and the shudder are drawn only (Unit.push, lunge, shake): nobody is moved
## through a wall, and the paths stay as they were.
##
## With a great beast it is the same: what is reckoned with is a place upon it, but it is drawn with a fighting distance
## between them (berths): as far as the beast is long that way and the weapon reaches, those who are at it spread round it
## and going a little to and fro, and the thrust and the paw each cover what is left, to the skin and no further.

const CONTACT := {"attack": 0.27, "attack_heavy": 0.43, "throw": 0.5, "shoot": 0.74}
const LENGTH := {"attack": 0.62, "attack_heavy": 0.86, "throw": 1.05, "shoot": 1.3}
const GUN_REACH := 4.2         # a musket ball is spent beyond this
const GUN_MISS := 0.2          # ...and one shot in five goes wide
const HEAVY := 0.28            # share of blows struck with the whole weight
const HEAVY_DMG := 1.6
const HOLD := [0.07, 0.12]     # seconds both stand still on a light, a heavy blow
const PUSH := [0.9, 2.1]       # tiles a second the struck one is knocked back at (it dies away quickly)
const LEAN := [0.17, 0.3]      # how hard the body is rocked
const REEL := [0.32, 0.55]     # seconds of flinching
const STIFF := 170.0
const DAMP := 13.0
const PARRY := 0.2             # chance that somebody on guard meets a blow with the blade
const REACH := 1.3             # a blow lands only on somebody still this near

# A beast in a fight, for its size 1 (it is drawn larger): how far it reaches from its middle to the front, to the side and to the back.
const BULK := {"harimau": [0.47, 0.27, 0.36]}
const PAW := 0.1               # how far the paw strikes beyond the nose
const CHEST := 0.12            # from the middle of a man to where he is struck
const SPARE := 0.17            # what a thrust still has to go, standing on guard
const BLADE := {"keris": 0.4, "parang": 0.41, "sabre": 0.44, "spear": 0.6, "staff": 0.52, "sumpit": 0.5, "musket": 0.5}
const ASIDE := 0.85            # those round one beast stand so far apart, radians (closer when there are many)
const RING := 1.7              # tiles: who is nearer than this and at it has a place in the ring

## What has happened so far (for Review.check_fight).
static var seen := {"begun": 0, "landed": 0, "heavy": 0, "parried": 0, "cut_short": 0, "missed": 0, "thrown": 0, "shots": 0, "fell": 0, "late": 0.0}

static func ready(u: Agents.Unit) -> bool:
	return u.swing < 0.0 and u.reel <= 0.0 and u.stop <= 0.0 and u.parry <= 0.0

## Begins a blow (kind "" = an ordinary or, now and then, a heavy one) or a throw ("throw"). `rest`: seconds
## until the next.
static func begin(a: Agents, u: Agents.Unit, foe: Agents.Unit, dmg: float, rest: float, kind := "") -> void:
	var heavy := kind == "" and (u.role == "tiger" or randf() < (HEAVY * 1.5 if u.role == "hero" else HEAVY))
	u.fighter = true
	u.swing = 0.0
	u.swing_kind = kind if kind != "" else ("attack_heavy" if heavy else "attack")
	u.swing_foe = foe
	u.swing_dmg = dmg * (HEAVY_DMG if heavy and u.role != "tiger" else 1.0) * (1.0 + a.g.study("arms") if u.role == "pendekar" or u.role == "hero" else 1.0)
	u.cd = rest + (0.35 if heavy else 0.0)
	u.side = -u.side
	if kind == "" and foe != null and not foe.animal and foe.role != "villager":   # (he sees it coming: dodge)
		foe.threat = u
		foe.side = -foe.side
	seen["begun"] += 1
	if kind == "" and u.near:
		a.g.sound.emit("tiger_growl" if u.role == "tiger" else "swing", Vector3(u.pos.x, 0.4, u.pos.y))

## Every frame for whoever has struck or been struck. true = held still this frame (hit-stop).
static func tick(a: Agents, u: Agents.Unit, dt: float) -> bool:
	if u.bend != Vector2.ZERO or u.bend_v != Vector2.ZERO:
		var d := minf(dt, 0.05)
		u.bend_v += (-u.bend * STIFF - u.bend_v * DAMP) * d
		u.bend = (u.bend + u.bend_v * d).limit_length(0.4)
		if u.bend.length_squared() < 0.00002 and u.bend_v.length_squared() < 0.002:
			u.bend = Vector2.ZERO
			u.bend_v = Vector2.ZERO
		lean(u)
	if u.kvel != Vector2.ZERO:
		u.push = (u.push + u.kvel * dt).limit_length(0.4)   # (however many are at him)
		u.kvel *= exp(-dt * 7.0)
		if u.kvel.length_squared() < 0.003:
			u.kvel = Vector2.ZERO
	elif u.push != Vector2.ZERO:
		u.push = u.push.move_toward(Vector2.ZERO, dt * 0.45)   # and he steps back up to it
	u.reel = maxf(0.0, u.reel - dt)
	u.parry = maxf(0.0, u.parry - dt)
	if u.stop > 0.0:
		u.stop -= dt
		u.shake = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * 0.014 if u.reel > 0.0 else Vector2.ZERO
		return true
	u.shake = Vector2.ZERO
	dodge(u, dt)
	if u.swing >= 0.0:
		var c: float = CONTACT[u.swing_kind]
		var was := u.swing
		u.swing += dt
		var f := u.swing_foe
		var there := f != null and is_instance_valid(f.node)
		if u.swing_kind != "throw" and there:
			# the step in: under way while the blow gathers, the foot planted as it lands, then back
			var k := smoothstep(0.0, c, u.swing) - smoothstep(c + 0.1, LENGTH[u.swing_kind], u.swing)
			var step_ := 0.34 if u.animal else (0.16 if u.swing_kind == "attack_heavy" else 0.1)
			var to := at(f) - at(u)
			if u.animal:
				step_ = clampf(to.length() - bulk(u, to) - (PAW + CHEST) * u.node.scale.y, 0.04, 0.5)
				k = smoothstep(0.06, c, u.swing) - smoothstep(c + 0.16, LENGTH[u.swing_kind], u.swing)
			elif f.animal and BULK.has(f.kind):   # as far as the point comes to its hide
				step_ = clampf(to.length() - bulk(f, -to) - blade(u), 0.02, 0.36)
			u.lunge = to.normalized() * k * step_
			if u.animal:   # the tiger springs, touches him on the way down, and goes back in a bow
				u.hop = sin(clampf((u.swing - 0.05) / (c + 0.04), 0.0, 1.0) * PI) * 0.2
				u.lunge += to.normalized().orthogonal() * u.side * 0.16 * sin(PI * smoothstep(c + 0.06, LENGTH[u.swing_kind], u.swing))
		if was < c and u.swing >= c:
			land(a, u)
		if u.swing >= float(LENGTH[u.swing_kind]):
			u.swing = -1.0
			u.lunge = Vector2.ZERO
			u.hop = 0.0
	return false

# ---------- round a beast ----------

## Where somebody is seen to stand (without the step into a blow).
static func at(u: Agents.Unit) -> Vector2:
	return u.pos + u.berth + u.push + u.dodge

## How far a beast reaches from its middle towards `way`, as it is turned and drawn.
static func bulk(u: Agents.Unit, way: Vector2) -> float:
	var l: Array = BULK.get(u.kind, [0.1, 0.1, 0.1])
	var y := u.node.rotation.y
	var w := way.normalized()
	var on := w.dot(Vector2(sin(y), cos(y))) / float(l[0] if w.dot(Vector2(sin(y), cos(y))) > 0.0 else l[2])
	var off := w.dot(Vector2(cos(y), -sin(y))) / float(l[1])
	return u.node.scale.y / maxf(sqrt(on * on + off * off), 0.01)

## How far the point of somebody's weapon is before them as the blow lands.
static func blade(u: Agents.Unit) -> float:
	return float(BLADE.get((u.node.get_meta(&"rig") as Anim.Rig).own, 0.36)) * u.node.scale.y

static var _ring: Array = []      # who has a place round a beast just now, or is on the way back from one

## Once a frame, before anybody is drawn: a place in the picture for all who are at a beast. Nothing is decided by it.
static func berths(a: Agents, dt: float) -> void:
	if a.foes.is_empty() and _ring.is_empty():
		return
	var was := _ring
	_ring = []
	for t: Agents.Unit in a.foes:
		if t.dead or not BULK.has(t.kind):
			continue
		var by: Array = []
		for l: Array in [a.heroes, a.guards]:
			for u: Agents.Unit in l:
				if u.foe == t and u.state == "fight" and u.pos.distance_squared_to(t.pos) < RING * RING:
					by.append(u)
		if by.is_empty():
			continue
		for u: Agents.Unit in by:
			var d := u.pos - t.pos
			var way := d.angle() if d.length_squared() > 0.0025 else u.serial * 2.4
			if not was.has(u) or a.g.run != null:
				u.berth_a = way
			else:
				u.berth_a = lerp_angle(u.berth_a, way, minf(1.0, dt * 0.4))
		if a.g.run == null and by.size() > 1:   # (in a short run they face as they always did, so nobody goes round it)
			for u: Agents.Unit in by:
				u.berth_a = fposmod(u.berth_a, TAU)
			by.sort_custom(func(x: Agents.Unit, y: Agents.Unit) -> bool: return x.berth_a < y.berth_a)
			var room := minf(ASIDE, TAU * 0.92 / by.size())
			# First where each would have room, then a step that way. (When each push was no longer than a step, one between two
			# was pushed as hard from either side however near the one and far the other, and two stood in each other for as
			# long as the fight went on.)
			var to := PackedFloat32Array()
			for u: Agents.Unit in by:
				to.append(u.berth_a)
			for sweep in 8:
				for k in to.size():
					var o := (k + 1) % to.size()
					var gap := to[o] - to[k] + (TAU if o == 0 else 0.0)   # (less than nothing when he was pushed past the next)
					if gap < room:
						to[k] -= (room - gap) * 0.5
						to[o] += (room - gap) * 0.5
			for k in to.size():
				(by[k] as Agents.Unit).berth_a += clampf(to[k] - (by[k] as Agents.Unit).berth_a, -dt * 1.6, dt * 1.6)
		for u: Agents.Unit in by:
			var sway := 0.0 if a.g.run != null else 0.2 * sin(a.clock * 0.55 + u.serial * 1.7)
			var way := Vector2.from_angle(u.berth_a + sway)
			var far := maxf(u.pos.distance_to(t.pos), bulk(t, way) + blade(u) + SPARE)
			u.berth = u.berth.lerp((t.pos + way * far - u.pos).limit_length(1.5), 1.0 - exp(-dt * 7.0))
			_ring.append(u)
	for u: Agents.Unit in was:   # it is over: back to where they are, at a slow step
		if not _ring.has(u) and is_instance_valid(u.node) and u.berth != Vector2.ZERO:
			u.berth = u.berth.move_toward(Vector2.ZERO, dt * (0.9 if u.vel > 0.1 else 0.35))
			_ring.append(u)

## And after all are drawn: whatever the blows did to them, nobody is seen inside the beast.
static func clear(a: Agents) -> void:
	for t: Agents.Unit in a.foes:
		if t.dead or not BULK.has(t.kind):
			continue
		for u: Agents.Unit in _ring + (a.heroes + a.guards).filter(func(x: Agents.Unit) -> bool: return x.foe == t and x.state == "fight" and not _ring.has(x)):   # (who has only just begun has no place in the ring yet)
			var d := Vector2(u.node.position.x - t.node.position.x, u.node.position.z - t.node.position.z)
			if u.foe != t or d.length_squared() > 2.0:
				continue
			if d.length_squared() < 0.0001:
				d = Vector2.from_angle(u.berth_a)
			var short := bulk(t, d) + CHEST * u.node.scale.y - d.length()
			if short > 0.0:
				d = d.normalized() * short
				u.node.position += Vector3(d.x, 0, d.y)

# ---------- the two of them together ----------
#
# A blow and its answer are one thing in two parts, both read off the striker's clock (swing), so that neither can be out of
# time with the other: she crouches while her next blow is still to come (cd), leaps, touches at CONTACT, both stand still for
# a blink (HOLD), and she drops beside him, turns and goes back in a bow. He sees it coming: a step aside and back (dodge),
# which takes him out of the weight of it; then he staggers, and is steady again. All of it is drawn and nothing else: when a
# blow begins, whether it lands and what it does is decided as ever.

static var plain := false      # without any of it (only for the check, which compares what comes of a fight)

const CROUCH := 0.5            # seconds before her blow she goes down for it
const ASIDE_BY := [0.07, 0.15] # how far one steps aside, and back, from a man, from a beast

## Before a blow lands on them (and as it does): out of its way. Those who are at the same beast give it room as it leaps.
static func dodge(u: Agents.Unit, dt: float) -> void:
	var want := Vector2.ZERO
	if u.threat != null and (not is_instance_valid(u.threat.node) or u.threat.dead or u.threat.swing < 0.0):
		u.threat = null
	if plain:
		return
	var t := u.threat
	if t != null and not u.animal and not t.gun:
		var c: float = CONTACT[t.swing_kind]
		if t.swing_foe == u and t.swing > c * 0.35 and t.swing < c + 0.12:
			var away := (at(u) - at(t)).normalized()
			var far: float = ASIDE_BY[1 if t.animal else 0]
			want = (away.orthogonal() * u.side * 0.85 + away * 0.5) * far * (0.7 if u.swing >= 0.0 else 1.0)   # (less when he is striking himself)
	elif u.foe != null and u.foe.role == "tiger" and u.foe.swing >= 0.0 and u.foe.swing_foe != u and u.state == "fight" and is_instance_valid(u.foe.node):
		want = (u.pos - u.foe.pos).normalized() * 0.06
	if want == Vector2.ZERO and u.dodge == Vector2.ZERO:
		return
	u.dodge = u.dodge.lerp(want, 1.0 - exp(-dt * (20.0 if want != Vector2.ZERO else 4.5)))
	if want == Vector2.ZERO and u.dodge.length_squared() < 0.00002:
		u.dodge = Vector2.ZERO

## On the way out of a blow, and not doing anything else?
static func dodging(u: Agents.Unit) -> bool:
	return u.threat != null and is_instance_valid(u.threat.node) and u.threat.swing_foe == u and u.threat.swing > 0.1 and u.threat.swing < float(CONTACT[u.threat.swing_kind]) + 0.12 and u.dodge.length_squared() > 0.0004

## The tiger in a fight: down on its haunches with the tail lashing, the leap stretched out, one paw first, down on all fours,
## round and back; and a jerk of the head when it is struck. Over what Chars.pose_animal has made of it.
static func spring(u: Agents.Unit, dt: float) -> void:
	var n := u.node
	if plain or n.get_child_count() < 7:
		return
	var s := u.swing
	var c: float = CONTACT["attack_heavy"]
	var down := 0.0
	if s < 0.0 and u.anim == "guard" and u.reel <= 0.25 and not u.dead:
		down = 1.0 - smoothstep(CROUCH * 0.25, CROUCH, u.cd)
	elif s >= 0.0:
		down = 1.0 - smoothstep(0.0, 0.09, s)
	u.coil = move_toward(u.coil, down, dt * (12.0 if s >= 0.0 else 6.0))
	var air := Anim.hill(s, 0.03, 0.14, c, c + 0.1) if s >= 0.0 else 0.0
	var squat := Anim.bump(s, c + 0.03, c + 0.28) if s >= 0.0 else 0.0
	var hurt := smoothstep(0.0, 0.3, u.reel) if s < 0.0 or s > c else 0.0
	if u.coil <= 0.0 and air <= 0.0 and squat <= 0.0 and hurt <= 0.0 and s < 0.0:
		return
	var hit := Anim.hill(s, c * 0.55, c - 0.02, c + 0.06, c + 0.24) if s >= 0.0 else 0.0
	var turn := sin(PI * smoothstep(c + 0.08, LENGTH["attack_heavy"], s)) * 0.55 * u.side if s > c else 0.0
	var wag := sin(u.at * 15.0) * 0.05 * u.coil     # (the rump is never still before the leap)
	var drop := 0.052 * u.coil + 0.035 * squat + 0.02 * hurt
	var pitch := 0.1 * u.coil - 0.42 * air * (1.0 - smoothstep(c * 0.5, c, s)) + 0.1 * squat
	var hip: float = Chars.ANIMALS[u.kind]["legs"]
	var back := Vector3(0, hip, float((Chars.ANIMALS[u.kind]["back"] as Array)[1]))
	var round_ := Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO)
	var trunk := Transform3D(Basis.from_euler(Vector3(pitch, wag, hurt * 0.1)), back + Vector3(0, -drop, -0.02 * u.coil)) * Transform3D(Basis(), -back)
	for k: int in [0, 5, 6]:
		var q := n.get_child(k) as Node3D
		var own := q.transform
		if k == 5:   # the head low and forward, up as it leaps, thrown aside when it is struck
			own.basis = Basis.from_euler(Vector3(0.02 * u.coil + 0.25 * air - hurt * 0.3, hurt * 0.55 * u.side, 0)) * own.basis
			own.origin += Vector3(0, -0.03 * u.coil, 0.025 * u.coil + 0.02 * air)
		elif k == 6:
			own.basis = Basis.from_euler(Vector3(0.5 * air - 0.25 * u.coil, sin(u.at * 9.0) * 0.5 * u.coil, 0)) * own.basis
		q.transform = round_ * trunk * own
	for k in 4:
		var q := n.get_child(1 + k) as Node3D
		var top := trunk * q.transform.origin
		var way := 0.0
		var ln := q.transform.basis.get_scale().y
		if k < 2:   # the fore legs reach out before it, one paw strikes
			way = -1.05 * air
			if k == u.serial % 2:
				way = lerpf(way, -1.7 + 0.8 * smoothstep(c - 0.08, c + 0.05, s), hit)
		else:       # the hind legs push off and trail
			way = 0.95 * air
		var high := maxf(air, hit if k == u.serial % 2 else 0.0)
		ln = lerpf(clampf(top.y / hip, 0.45, 1.15), maxf(ln, 1.0), high)
		q.transform = round_ * Transform3D(Basis(Vector3.RIGHT, way) * (q.transform.basis.orthonormalized() if high < 0.5 else Basis()) * Basis.from_scale(Vector3(1, ln, 1)), top)

## The body rocked about its feet, the way the blow went.
static func lean(u: Agents.Unit) -> void:
	var th := u.node.rotation.y
	u.node.rotation.x = u.bend.dot(Vector2(sin(th), cos(th)))
	u.node.rotation.z = -u.bend.dot(Vector2(cos(th), -sin(th)))

## The moment of contact.
static func land(a: Agents, u: Agents.Unit) -> void:
	var f := u.swing_foe
	if f == null or not is_instance_valid(f.node) or f.dead:
		return
	seen["late"] = maxf(seen["late"], u.swing - float(CONTACT[u.swing_kind]))
	if u.swing_kind == "throw":
		seen["thrown"] += 1
		a._shoot(u.pos, f, u.swing_dmg, u)
		a.g.sound.emit("swing", Vector3(u.pos.x, 0.4, u.pos.y))
		return
	var d := f.pos - u.pos
	if u.swing_kind == "shoot":   # a musket: flash, smoke and the report; the ball is there at once
		seen["shots"] += 1
		var way := d.normalized()
		var muzzle := Vector3(u.pos.x + way.x * 0.5, a.ground_y(u.pos) + 0.42, u.pos.y + way.y * 0.5)
		Fx.gunsmoke(a, muzzle, Vector3(way.x, 0.15, way.y), 1.0)
		a.g.sound.emit("bamboo_cannon", muzzle)
		u.kvel -= way * 0.5
		if d.length() > GUN_REACH or randf() < GUN_MISS:
			seen["missed"] += 1
			var past := f.pos + way * randf_range(0.5, 1.3) + Vector2(-way.y, way.x) * randf_range(-0.5, 0.5)
			Fx.dust(a, Vector3(past.x, a.ground_y(past) + 0.04, past.y), 5)   # it kicks up the dirt beyond
			return
		seen["landed"] += 1
		impact(a, f, way, true, u)
		a.hurt(f, u.swing_dmg, u)
		return
	if d.length() > REACH:
		seen["missed"] += 1
		return
	var dir := d.normalized()
	var heavy := u.swing_kind == "attack_heavy" or u.role == "tiger"
	if not f.animal and not u.animal and f.role != "villager" and ready(f) and f.state != "recover" and randf() < PARRY:
		# met with the blade: no harm done, both are thrown apart a little
		seen["parried"] += 1
		f.fighter = true
		f.parry = 0.36
		f.stop = 0.1
		u.stop = 0.1
		f.kvel += dir * 0.6
		u.kvel -= dir * 0.5
		f.cd = minf(f.cd, 0.25)   # ...and he is quick to answer
		var mid := (u.pos + f.pos) * 0.5 + u.lunge * 0.5
		Fx.hit(a, Vector3(mid.x, a.ground_y(mid) + 0.3, mid.y), Vector3(0, 1, 0), true, Color(1.0, 0.9, 0.55))
		a.g.sound.emit("clang" if f.gear == 0 else "mallet", Vector3(mid.x, 0.4, mid.y))   # (a shield is wood and rattan)
		return
	seen["landed"] += 1
	seen["heavy"] += 1 if heavy else 0
	impact(a, f, dir, heavy, u)
	a.hurt(f, u.swing_dmg, u)

## What a blow (or a spear, an arrow) does to the one it hits. Call it BEFORE Agents.hurt, so that whoever dies
## of it falls the way it sent him.
static func impact(a: Agents, v: Agents.Unit, dir: Vector2, heavy: bool, by: Agents.Unit = null) -> void:
	var k := 1 if heavy else 0
	var big := v.role == "tiger" or v.kind == "rusa"
	v.fighter = true
	v.blow = dir
	v.blow_heavy = heavy
	v.stop = maxf(v.stop, HOLD[k])
	if by != null:
		by.stop = maxf(by.stop, HOLD[k])
	v.kvel += dir * PUSH[k] * (0.55 if big else 1.0)
	v.bend_v += dir * LEAN[k] * 22.0 * (0.7 if big else 1.0)
	v.reel = maxf(v.reel, REEL[k])
	if v.swing >= 0.0 and v.swing < float(CONTACT[v.swing_kind]) and v.role != "tiger":
		seen["cut_short"] += 1
		v.swing = -1.0          # the blow he was about to strike is knocked out of him
		v.lunge = Vector2.ZERO
		v.cd = maxf(v.cd, 0.35)
	var on := at(v) - dir * (bulk(v, -dir) if BULK.has(v.kind) else 0.09)
	Fx.hit(a, Vector3(on.x, a.ground_y(v.pos) + (0.24 if BULK.has(v.kind) else 0.16 if v.animal else 0.26), on.y), Vector3(dir.x, 0.45, dir.y), heavy, Color(1.0, 0.95, 0.82))
	if heavy:
		Fx.dust(a, Vector3(v.pos.x, a.ground_y(v.pos) + 0.02, v.pos.y), 5)
	a.g.sound.emit("hit_heavy" if heavy else "hit", Vector3(v.pos.x, 0.4, v.pos.y))

## Killed: down the way the blow went (a man on his back, an animal on its side), a slide, dust as the body
## lands; `gone` = taken off the map after a moment (raiders, the tiger), else it lies (game, for the hunter).
static func fall(a: Agents, u: Agents.Unit, gone: bool) -> void:
	seen["fell"] += 1
	var n := u.node
	var dir := u.blow if u.blow != Vector2.ZERO else Vector2(sin(n.rotation.y), cos(n.rotation.y)) * -1.0
	var far := 0.38 if u.blow_heavy else 0.2
	u.bend = Vector2.ZERO
	u.bend_v = Vector2.ZERO
	u.kvel = Vector2.ZERO
	u.swing = -1.0
	u.stop = 0.0
	var from := n.position
	var to := from + Vector3(dir.x, 0, dir.y) * far
	u.pos += dir * far
	if u.animal:
		n.rotation.x = 0.0
	else:
		if not Agents.HEADLESS:
			Chars.pose(n, "flinch", u.at)
		n.rotation.y = atan2(-dir.x, -dir.y)   # he faced where it came from
		n.rotation.z = 0.0
		to.y += 0.045
	var tw := a.create_tween()
	tw.set_parallel(true)
	if u.animal:
		tw.tween_property(n, "rotation:z", PI * 0.5 * (1.0 if randf() < 0.5 else -1.0), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		tw.tween_property(n, "rotation:x", -PI * 0.5, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(n, "position:x", to.x, 0.5).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tw.tween_property(n, "position:z", to.z, 0.5).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	if u.blow_heavy:   # lifted off its feet
		tw.tween_property(n, "position:y", to.y + 0.12, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(n, "position:y", to.y, 0.19).set_delay(0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	else:
		tw.tween_property(n, "position:y", to.y, 0.3)
	tw.tween_callback(func() -> void:
		Fx.dust(a, Vector3(to.x, from.y + 0.02, to.z), 7)
		a.g.sound.emit("body_fall", to)).set_delay(0.33)
	if gone:
		tw.chain().tween_interval(1.3)
		tw.chain().tween_property(n, "position:y", to.y - 0.16, 0.7)
		tw.parallel().tween_property(n, "scale", n.scale * 0.6, 0.7)
		tw.chain().tween_callback(n.queue_free)
