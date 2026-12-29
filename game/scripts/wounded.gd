class_name Wounded
extends RefCounted
## Wounded warriors who have no bed are SEEN: waiting at the training ground on a mat of their own, a band round the
## head and some an arm in a sling, until a bed in the Infirmary (or on the Healer's couch) is free; then on the slow way
## there, on a staff; and back fit, the bandage off.
##
## Nothing of the simulation is touched (as with StoreDoor): a warrior struck down still goes to the door of the arena
## and sits out his days there, looks for a bed every twelve seconds, walks to it, lies in it and is well again at the
## same moments as ever (Agents._wounded, _mend), and no number is drawn from the game's luck here. Only the picture
## goes further: from the door the figure is DRAWN on, round the ring to its place (Unit.dv, added in Agents._place),
## rests there, and is drawn back onto its real way when it leaves.
##
## What is new beside the picture: the wounds go into the save ("hurt", see to_save), so a kampung that is closed with
## wounded warriors opens with them, at their places at once. A save without it loads as it always did (everybody fit);
## a short run of Cabaran keeps neither (its luck and its fights stay exactly as they were).
##
## The places (PLACES) are in the arena's own frame, the same at every level but for the bench of level 2. None lies on
## the ring, in the drill ground, in the gateway or on the steps of the pavilion: --check=wounded measures it.

const SLING := AnimsHurt.SLING
const WRAP := AnimsHurt.WRAP

## How somebody waits at a place.
enum { MAT, EDGE }
## A place: [x, z, height, facing, how, may lie at night, way round the ring from the gate ([x, z] ...), facing when lying].
## Facing as in Agents._dir (0 = towards the gate, PI/2 = towards +x); who lies has the feet that way. The places that
## are seen best come first: beside the guru's pavilion, where nothing stands before them, then under its eaves.
const PLACES := [
	[2.7, 0.64, 0.036, 0.0, MAT, true, [[2.34, 2.36], [2.38, 1.2]], 0.0],      # beside the pavilion, in its shade
	[0.8, 1.135, 0.112, 0.0, EDGE, false, [[0.68, 2.38], [0.7, 1.38]], 0.0],   # on the edge of the guru's verandah, under the eaves
	[2.46, 2.27, 0.036, 0.0, MAT, true, [], -PI * 0.5],                        # between the weapon rack and the drums
	[2.12, 2.46, 0.036, PI * 0.5, MAT, false, [], 0.0],                        # right of the gate, looking out over the rail
	[0.5, 1.86, 0.036, PI * 0.5, MAT, false, [[0.68, 2.38]], 0.0],             # between the two straw men
	[0.31, 1.27, 0.036, 1.17, MAT, false, [[0.68, 2.38], [0.7, 1.32]], 0.0],   # by the gong
	[0.88, 2.4, 0.036, PI * 0.5, MAT, false, [], 0.0],                         # left of the gate
	[2.2, 1.135, 0.112, 0.0, EDGE, false, [[2.34, 2.36], [2.3, 1.38]], 0.0],   # the verandah, right (behind the spears)
	[2.38, 1.66, 0.036, 0.0, MAT, true, [[2.34, 2.36]], 0.0],                  # at the ringside, before the weapon rack
]
## Level 2 has a bench for the elders left of the gate: that place is on it.
const BENCH := [0.71, 2.725, 0.032, PI, EDGE, false, [], 0.0]   # (its left half: a lamp stands through the right one)
const BENCH_K := 6
const GATE := [Vector2(1.5, 3.02), Vector2(1.5, 2.62)]   # through the gateway, from outside in

const RING := Vector2(1.5, 1.78)   # the fighting ring of the model (Models._gelanggang) and its outer edge
const RING_R := 0.655
const PACE := 0.5        # tiles a second on the drawn way to the mat
const CATCH := 0.95      # ...and back onto the real way, wounded; twice that once fit again
const UP := 1.9          # seconds of the stretch when the bandage comes off
const HAIL_EVERY := 14.0
const DRINK_EVERY := 46.0   # seconds from one drink to the next
const FALL := 0.7           # seconds a bandage takes to the ground

enum { WITH, TO_MAT, REST, RISE, BACK }

## Where the picture of a wounded warrior is, and what belongs to it.
class Seen extends RefCounted:
	var mode := WITH            # with the real one; on the way to the mat; on it; getting up well; back onto the real way
	var at := Vector2.ZERO      # the drawn place on the map
	var y := 0.0                # ...and how high above the ground there
	var yaw := 0.0
	var yaw_true := 0.0         # how the real one stands (given back before the simulation looks: before)
	var yaw_on := false
	var k := -1                 # the waiting place held (PLACES), -1: none
	var bld: Game.Bld           # the arena it is in
	var way := PackedVector3Array()    # points still to go (x, height, z)
	var gone := PackedVector3Array()   # ...and those gone, for the way out
	var trail := PackedVector2Array()  # where the real one has been since the picture was left behind
	var prop: MeshInstance3D    # the mat laid out
	var t := 0.0                # seconds in this mode
	var hail := 0.0             # a hand is lifted for so long yet; below 0: until the next may be
	var seen_at := -1.0         # the clock when it was last looked after
	var snap := false           # out of a save: at the place at once

static var _meshes := {}
static var _cloths: Array = []   # bandages let fall, on their way to the ground: [the cloth, when, from, to]

## The arena this one waits at (null: none, they rest where they are).
static func arena(a: Agents, u: Agents.Unit) -> Game.Bld:
	var b := u.work
	return b if b != null and b.id == "gelanggang" and a.g.blds.has(b) and b.lvl >= 1 else null

## A place of the arena as it stands at its level.
static func place(b: Game.Bld, k: int) -> Array:
	return BENCH if k == BENCH_K and b.lvl == 2 else PLACES[k]

## Where a place is on the map.
static func spot(a: Agents, b: Game.Bld, k: int) -> Vector2:
	var p := place(b, k)
	return a._world(b, p[0], p[1])

## How many wounded warriors and heroes wait without a bed, and how many lie in one.
static func waiting(a: Agents) -> int:
	var n := 0
	for l: Array[Agents.Unit] in [a.guards, a.heroes]:
		for u: Agents.Unit in l:
			n += int(u.state == "recover" and u.visit == null)
	return n

static func in_care(a: Agents) -> int:
	return a.wounded() - waiting(a)

## Why those who wait have no bed: "none" (no Infirmary and no Healer's Hut), "staff" (nobody works there), "full",
## or "" when a bed is free and they will be off to it in a moment.
static func why(g: Game) -> String:
	var any := false
	var staffed := false
	for b in g.blds:
		if D.B[b.id].has("keep") and not g.works.is_site(b):
			any = true
			if b.workers > 0:
				staffed = true
				for k in g.agents.places(b):
					if g.agents._guest(b, k) == null:
						return ""
	return "full" if staffed else ("staff" if any else "none")

## Is the small amber mark with a plaster due over this building? Over the arena while somebody waits there: from high up,
## where a bandage is a dot, it says that there are wounded to be looked after (UI._draw_overlay). It asks for nothing.
static func mark(g: Game, b: Game.Bld) -> bool:
	if b.id != "gelanggang" or g.agents == null:
		return false
	for u in g.agents.resting:
		if u.state == "recover" and u.visit == null and u.work == b:
			return true
	return false

## The few amber words on the arena's card and on a waiting warrior's ("" when nobody waits): how many wait, and what would help.
static func say(g: Game) -> String:
	var n := waiting(g.agents) if g.agents != null else 0
	if n <= 0:
		return ""
	var w := why(g)
	return L.t("wd_wait_n", [n]) + (L.t("wd_sep") + L.t("wd_" + w) if w != "" else "")

## The line on a wounded warrior's own card: [picture, words].
static func about(g: Game, u: Agents.Unit) -> Array:
	if u.state != "recover":
		return []
	if u.visit != null:
		return ["health", L.t("wd_in_care", [L.t("b_" + u.visit.id)])]
	var w := why(g)
	return ["clock", L.t("wd_" + w) if w != "" else L.t("wd_soon")]   # (that they wait is said above it: Life.doing)

# ---------- the save ----------

## The wounds as they go into the save: [[who, seconds left], ...]; who = the warrior's number, or a hero's name.
static func to_save(a: Agents) -> Array:
	var out: Array = []
	for k in a.guards.size():
		if a.guards[k].state == "recover":
			out.append([k, snappedf(a.guards[k].timer, 0.1)])
	for u in a.heroes:
		if u.state == "recover":
			out.append([u.hero, snappedf(u.timer, 0.1)])
	return out

## Out of a save, to be laid on the warriors by the next sync (restore). `away`: seconds the player was gone; they mended meanwhile.
static func remember(a: Agents, v: Variant, away: float) -> void:
	a.hurt_saved = []
	if typeof(v) != TYPE_ARRAY:
		return
	for e: Variant in v:
		if typeof(e) == TYPE_ARRAY and (e as Array).size() >= 2 and typeof(e[1]) in [TYPE_FLOAT, TYPE_INT] and float(e[1]) - away > 1.0:
			a.hurt_saved.append([e[0], float(e[1]) - away])

## After the warriors have been made: those who were wounded are wounded again, with the days they still had.
static func restore(a: Agents) -> void:
	if a.hurt_saved.is_empty():
		return
	var l := a.hurt_saved
	a.hurt_saved = []
	for e: Array in l:
		var u: Agents.Unit = null
		if typeof(e[0]) == TYPE_STRING:
			for h in a.heroes:
				if h.hero == e[0]:
					u = h
		elif int(e[0]) >= 0 and int(e[0]) < a.guards.size():
			u = a.guards[int(e[0])]
		if u == null or u.state == "recover":
			continue
		u.hp = u.hp_max * 0.1
		u.timer = float(e[1])
		a._wounded(u, false)
		if u.visit == null and arena(a, u) != null:   # waiting, as when the game was left: at the arena already, not on the way there
			u.pos = a.g.door(u.work)
			u.path = PackedVector2Array()
			u.pi = 0
		_begin(a, u).snap = true

# ---------- the picture ----------

## The sign of the wound goes on (or comes off): a thing in a slot of the figure, and for the sling how the arm lies.
static func wear(u: Agents.Unit, sign_: int) -> void:
	u.hurt = sign_
	if not is_instance_valid(u.node) or not u.node.has_meta(&"rig"):
		return
	var r: Anim.Rig = u.node.get_meta(&"rig")
	r.hurt = sign_
	Chars.set_item(u.node, "back", "sling" if sign_ & SLING else "")
	Chars.set_item(u.node, "head", "head_wrap" if sign_ & WRAP else "")

static func _begin(a: Agents, u: Agents.Unit) -> Seen:
	if u.rest != null:
		return u.rest
	var s := Seen.new()
	u.rest = s
	s.at = u.pos
	s.seen_at = a.clock
	if not a.resting.has(u):
		a.resting.append(u)
	wear(u, SLING | WRAP if u.serial % 2 == 0 else WRAP)   # (the head is what is seen from above: every one of them has the band)
	return s

## Before the simulation looks at anybody: the wounded stand again as they really stand; who is gone or was not looked
## after (held by something else) is let go.
static func before(a: Agents) -> void:
	if not _cloths.is_empty():
		tidy(a)
	for k in range(a.resting.size() - 1, -1, -1):
		var u := a.resting[k]
		var s: Seen = u.rest
		if s == null or u.gone or not is_instance_valid(u.node):
			_end(a, u)
			continue
		if s.yaw_on:
			s.yaw_on = false
			u.node.rotation.y = s.yaw_true
		if a.clock - s.seen_at > 0.5 and s.mode != WITH:   # held by something else meanwhile: the picture is with the real one again
			_leave_mat(a, u, s)
			s.mode = WITH
			u.dv = Vector3.ZERO

## Lets go of everything (the kampung is cleared away).
static func clear(a: Agents) -> void:
	tidy(a, true)
	for u: Agents.Unit in a.resting.duplicate():
		_end(a, u)
	a.resting.clear()

static func _end(a: Agents, u: Agents.Unit) -> void:
	var s: Seen = u.rest
	if s != null:
		if is_instance_valid(s.prop):
			s.prop.queue_free()
		if s.yaw_on and is_instance_valid(u.node):
			u.node.rotation.y = s.yaw_true
	u.rest = null
	u.dv = Vector3.ZERO
	a.resting.erase(u)
	if is_instance_valid(u.node) and not u.gone:
		Chars.set_seat(u.node, "")
		Chars.set_item(u.node, "prop", "")
		Chars.set_item(u.node, "r", "" if a.guards.find(u) < a.g.armed else "staff")   # (as Agents.sync gives it)
		if u.hurt != 0:
			wear(u, 0)
	u.hurt = 0

## The lowest place nobody holds (-1: all taken).
static func _free(a: Agents, b: Game.Bld) -> int:
	var taken := {}
	for o in a.resting:
		if o.rest != null and (o.rest as Seen).bld == b:
			taken[(o.rest as Seen).k] = true
	for k in PLACES.size():
		if not taken.has(k):
			return k
	return -1

## The drawn way from where the real one sits (the door) to a place: through the gateway and round the ring.
static func _route(a: Agents, b: Game.Bld, k: int, from: Vector2) -> PackedVector3Array:
	var out := PackedVector3Array()
	var p := place(b, k)
	var inside := Rect2(0.1, 0.1, b.plan().x - 0.2, b.plan().y - 0.2).has_point(a._local(b, from))
	if not inside:
		for q: Vector2 in GATE:
			var w := a._world(b, q.x, q.y)
			out.append(Vector3(w.x, 0.03, w.y))
	for q: Array in p[6]:
		var w := a._world(b, q[0], q[1])
		out.append(Vector3(w.x, 0.03, w.y))
	if p[4] == EDGE:   # the last step is taken on the ground, then up and round onto the seat
		var w := a._world(b, p[0] + sin(p[3]) * 0.16, p[1] + cos(p[3]) * 0.16)
		out.append(Vector3(w.x, 0.03, w.y))
	var at := spot(a, b, k)
	out.append(Vector3(at.x, p[2], at.y))
	return out

## Each time the simulation has looked at a wounded warrior (or at one who was): where the picture is, what it does.
static func after(a: Agents, u: Agents.Unit, dt: float) -> void:
	var s: Seen = u.rest
	var hurt := u.state == "recover"
	if s == null:
		if not hurt:
			return
		s = _begin(a, u)
	s.seen_at = a.clock
	s.t += dt
	var r: Anim.Rig = u.node.get_meta(&"rig")
	if hurt and r.hurt != u.hurt:
		wear(u, u.hurt)   # (the figure was made again meanwhile)
	var b := arena(a, u)
	var sits := hurt and u.visit == null and u.pi >= u.path.size()
	match s.mode:
		WITH:
			s.at = u.pos
			if not hurt:
				_well(a, u, s)   # up from the bed, or well on the way
			elif sits:
				_settle(a, u, s, b)
			elif u.anim == "walk_limp":
				u.anim = "hurt_walk"
				_hand(u, "")
		TO_MAT:
			if not hurt:
				_well(a, u, s)
			elif not sits or b == null or b != s.bld:
				_set_off(a, u, s)
			elif _along(s, PACE * dt, true):
				s.mode = REST
				s.t = 0.0
			u.anim = "hurt_walk"
			_hand(u, "")
		REST:
			if not hurt:
				_well(a, u, s)
			elif not sits or b != s.bld:
				_set_off(a, u, s)
			else:
				_rest(a, u, s, dt)
		RISE:
			u.anim = "hurt_well"
			_hand(u, "")
			_follow(u, s)
			if s.t >= UP:
				_leave_mat(a, u, s)
				s.mode = BACK
				s.t = 0.0
		BACK:
			var pace := (CATCH if hurt else CATCH * 2.0) * dt
			_follow(u, s)
			_across(a, u, s)
			var there := _along(s, pace, false) and _trail(u, s, pace)
			u.anim = "hurt_walk" if hurt else "walk"
			_hand(u, "")
			if there or (hurt and (u.lying or (u.visit != null and u.pi >= u.path.size()))) or (not hurt and not a.foes.is_empty()):
				s.mode = WITH
				s.at = u.pos
				if not hurt:
					_end(a, u)
					return
	if s.mode == WITH:
		u.dv = Vector3.ZERO
		return
	u.dv = Vector3(s.at.x - u.pos.x - u.off.x, a.ground_y(s.at) + s.y - u.gy - u.sl, s.at.y - u.pos.y - u.off.y)
	s.yaw_true = u.node.rotation.y
	s.yaw_on = true
	u.node.rotation.y = s.yaw

## What is in the right hand: "" leaves it to the animation (the staff on the way, the gourd on the mat).
static func _hand(u: Agents.Unit, id: String) -> void:
	Chars.set_item(u.node, "r", id)
	Chars.set_item(u.node, "prop", "")   # (the cloth over the knees stays on the mat)
	Chars.set_seat(u.node, "")

## The real one has sat down at the door: the picture goes on to a place (or stays, where there is no arena).
static func _settle(a: Agents, u: Agents.Unit, s: Seen, b: Game.Bld) -> void:
	s.k = _free(a, b) if b != null else -1
	s.bld = b if s.k >= 0 else null
	s.way = PackedVector3Array()
	s.gone = PackedVector3Array()
	s.trail = PackedVector2Array()
	s.y = 0.0
	s.t = 0.0
	if s.k < 0:   # no arena (a hero at his own post), or no place left: on a mat where they are
		s.mode = REST
		s.at = u.pos
		s.yaw = u.node.rotation.y
		return
	s.way = _route(a, b, s.k, u.pos)
	s.gone.append(Vector3(u.pos.x, 0.0, u.pos.y))
	s.mode = TO_MAT
	if s.snap:
		_along(s, 1000.0, true)
		s.yaw = 0.0
		s.mode = REST
	s.snap = false

## Moves the picture along its way; true when the end is reached. Points gone are kept (s.gone) for the way out.
static func _along(s: Seen, step: float, keep: bool) -> bool:
	while step > 0.0 and not s.way.is_empty():
		var q := s.way[0]
		var to := Vector2(q.x, q.z)
		var d := to.distance_to(s.at)
		if d <= step:
			step -= d
			s.at = to
			s.y = q.y
			if keep:
				s.gone.append(q)
			s.way.remove_at(0)
		else:
			var dir := (to - s.at) / d
			s.yaw = lerp_angle(s.yaw, atan2(dir.x, dir.y), 0.25)
			s.y = lerpf(s.y, q.y, step / d)
			s.at += dir * step
			step = 0.0
	return s.way.is_empty()

## On the mat: sitting and looking on, a hand for a passer-by, dozing or lying down at night.
static func _rest(a: Agents, u: Agents.Unit, s: Seen, dt: float) -> void:
	var edge := false
	var lies := false
	var face := s.yaw
	var along := s.yaw   # how the mat lies
	if s.k < 0:
		lies = a.g.sky.is_night()
	else:
		var p := place(s.bld, s.k)
		s.at = spot(a, s.bld, s.k)
		s.y = p[2]
		edge = p[4] == EDGE
		lies = p[5] and a.g.sky.is_night()
		var d := a._dir(s.bld, p[7] if lies else p[3])
		face = atan2(d.x, d.y)
		d = a._dir(s.bld, p[7] if p[5] else p[3])
		along = atan2(d.x, d.y)
	if s.prop == null:
		_lay(a, s, edge)
	if is_instance_valid(s.prop):
		s.prop.position = Vector3(s.at.x, a.ground_y(s.at) + s.y - (0.0 if edge else 0.006), s.at.y)
		s.prop.rotation.y = along
	Chars.set_seat(u.node, "stool" if edge else "")
	Chars.set_item(u.node, "r", "")
	Chars.set_item(u.node, "prop", "" if lies else ("lap_cloth_edge" if edge else "lap_cloth"))
	s.yaw = lerp_angle(s.yaw, face, minf(1.0, dt * 6.0)) if s.t > dt else face
	if a.g.sky.is_night():   # asleep: lying where there is room for it, else sitting up
		u.anim = "hurt_lie" if lies else "hurt_doze"
		s.hail = 0.0
		return
	# a hand for whoever walks by, now and then
	if s.hail > 0.0:
		s.hail -= dt
		if s.hail <= 0.0:
			s.hail = -HAIL_EVERY
	elif s.hail < 0.0:
		s.hail = minf(0.0, s.hail + dt)
	elif (u.serial + Engine.get_process_frames()) % 20 == 0:
		for o: Agents.Unit in a.folk:
			if o.node.visible and o.vel > 0.2 and o.pos.distance_squared_to(s.at) < 2.2:
				s.hail = 2.6
				break
	# ...and a drink from the gourd every so often, each in their own time
	var thirst := fmod(s.t + float(u.serial % 7) * 6.5, DRINK_EVERY)
	u.anim = "hurt_hail" if s.hail > 0.0 else ("hurt_drink" if thirst < AnimsHurt.DRINK and s.t > AnimsHurt.DRINK else "hurt_sit")

## The real one is off (a bed is free): the picture goes back the way it came and after them.
static func _set_off(a: Agents, u: Agents.Unit, s: Seen) -> void:
	_leave_mat(a, u, s)
	s.way = PackedVector3Array()
	for k in range(s.gone.size() - 1, -1, -1):
		if k < s.gone.size() - 1 or s.mode == TO_MAT:
			s.way.append(s.gone[k])
	s.gone = PackedVector3Array()
	s.trail = PackedVector2Array([u.pos])
	s.mode = BACK
	s.t = 0.0

## Well again: the bandage comes off where the picture is, a stretch, and then after the real one.
static func _well(a: Agents, u: Agents.Unit, s: Seen) -> void:
	var was := u.hurt
	wear(u, 0)
	_shed(a, u, was)
	if s.mode == WITH:
		s.yaw = u.node.rotation.y
		s.y = 0.0
	s.way = PackedVector3Array()
	for k in range(s.gone.size() - 1, -1, -1):   # (from the mat: out by the gate again, unless the real one comes in: _across)
		if k < s.gone.size() - 1 or s.mode == TO_MAT:
			s.way.append(s.gone[k])
	s.gone = PackedVector3Array()
	s.trail = PackedVector2Array([u.pos])
	s.mode = RISE
	s.t = 0.0

## While the picture stays behind, the way the real one goes is kept, to be walked after them.
static func _follow(u: Agents.Unit, s: Seen) -> void:
	if s.trail.is_empty() or s.trail[s.trail.size() - 1].distance_squared_to(u.pos) > 0.01:
		s.trail.append(u.pos)

## Both inside the rail (healed on the mat, and the real one has come in to drill): straight across, not out by the gate.
static func _across(a: Agents, u: Agents.Unit, s: Seen) -> void:
	var b := s.bld
	if b == null or not a.g.blds.has(b):
		return
	var box := Rect2(0.14, 0.14, b.plan().x - 0.28, b.plan().y - 0.28)
	if box.has_point(a._local(b, u.pos)) and box.has_point(a._local(b, s.at)):
		s.way = PackedVector3Array()
		s.trail = PackedVector2Array([u.pos])

## Walks the picture along the kept way; true when it has caught up with the real one.
static func _trail(u: Agents.Unit, s: Seen, step: float) -> bool:
	while step > 0.0 and not s.trail.is_empty():
		var to := s.trail[0]
		var d := to.distance_to(s.at)
		if d <= step:
			step -= d
			s.at = to
			s.trail.remove_at(0)
		else:
			var dir := (to - s.at) / d
			s.yaw = lerp_angle(s.yaw, atan2(dir.x, dir.y), 0.3)
			s.at += dir * step
			step = 0.0
	s.y = move_toward(s.y, 0.0, 0.02)
	return s.trail.is_empty() and s.at.distance_squared_to(u.pos) < 0.0025

# ---------- the mat ----------

static func _lay(a: Agents, s: Seen, edge: bool) -> void:
	var key := "edge" if edge else ("mat" if s.k < 0 or bool(place(s.bld, s.k)[5]) else "small")
	if not _meshes.has(key):
		_meshes[key] = _mat_mesh(key)
	var m := MeshInstance3D.new()
	m.mesh = _meshes[key]
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	a.add_child(m)
	s.prop = m
	m.scale = Vector3(0.01, 0.01, 0.01)
	m.create_tween().tween_property(m, "scale", Vector3.ONE, 0.35)

static func _leave_mat(_a: Agents, _u: Agents.Unit, s: Seen) -> void:
	if is_instance_valid(s.prop):
		var m := s.prop
		var tw := m.create_tween()
		tw.tween_interval(2.0)
		tw.tween_property(m, "scale", Vector3(0.01, 0.01, 0.01), 0.4)
		tw.tween_callback(m.queue_free)
	s.prop = null

## What lies at a place while somebody waits there, the figure at its origin facing +z: a pandan mat with a bolster
## at the head end, the staff laid beside it and a jar of water; on an edge only a folded cloth to sit on and the staff.
static func _mat_mesh(key: String) -> ArrayMesh:
	var b := MB.new()
	var wood := Color(0.52, 0.36, 0.2)
	if key == "edge":
		b.box(0.26, 0.012, 0.17, 0, 0.128, -0.01, AnimsHurt.LINEN_D, MB.CLOTH)
		b.box(0.26, 0.006, 0.03, 0, 0.134, 0.05, Color(0.72, 0.26, 0.2))
		b.tube(PackedVector3Array([Vector3(0.17, -0.07, 0.11), Vector3(0.165, 0.14, 0.085), Vector3(0.16, 0.3, 0.06)]), 0.0095, wood, MB.COL, 5)   # the staff leant against the edge
		b.sph(0.02, 0.16, 0.305, 0.06, AnimsHurt.LINEN_D, MB.CLOTH, Vector3(1.0, 0.8, 1.0), 6, 4)
		return b.build()
	var long := 0.66 if key == "mat" else 0.44
	var mid := -0.035 if key == "mat" else 0.02   # (who lies has the head at -z: Anim.lie)
	b.box(0.36, 0.008, long, 0, 0.0, mid, Color(0.88, 0.76, 0.46), MB.PANDAN)
	for sx: float in [-1.0, 1.0]:
		b.box(0.022, 0.01, long, sx * 0.175, 0.0, mid, Color(0.72, 0.26, 0.2))
	if key == "small":   # a folded cloth at the back of it
		b.box(0.2, 0.022, 0.09, 0.03, 0.006, mid - long * 0.5 + 0.06, AnimsHurt.LINEN, MB.CLOTH)
		b.box(0.2, 0.006, 0.02, 0.03, 0.028, mid - long * 0.5 + 0.085, Color(0.72, 0.26, 0.2))
	if key == "mat":
		b.tube(PackedVector3Array([Vector3(-0.12, 0.032, mid - long * 0.5 + 0.06), Vector3(0.12, 0.032, mid - long * 0.5 + 0.06)]), 0.036, AnimsHurt.LINEN, MB.CLOTH, 8)
	# the staff laid along the mat, and water within reach
	b.tube(PackedVector3Array([Vector3(-0.215, 0.012, mid - long * 0.42), Vector3(-0.22, 0.012, mid + long * 0.42)]), 0.0095, wood, MB.COL, 5)
	b.sph(0.019, -0.215, 0.014, mid - long * 0.42, AnimsHurt.LINEN_D, MB.CLOTH, Vector3(1.0, 0.8, 1.0), 6, 4)
	b.lathe(PackedVector2Array([Vector2(0.03, 0), Vector2(0.05, 0.03), Vector2(0.052, 0.062), Vector2(0.03, 0.09), Vector2(0.036, 0.1)]), 0.225, 0.0, mid + long * 0.5 - 0.09, Color(0.62, 0.36, 0.24), MB.COL, 8)
	b.cyl(0.03, 0.03, 0.004, 0.225, 0.088, mid + long * 0.5 - 0.09, Color(0.5, 0.7, 0.8), MB.GLAZE, 8)
	return b.build()

## The fallen bandages drop beside whoever wore them, lie there a moment and are gone (by the kampung's own clock,
## so that it is the same at any speed). With `all` those still lying about are taken away at once.
static func tidy(a: Agents, all := false) -> void:
	for k in range(_cloths.size() - 1, -1, -1):
		var c: Array = _cloths[k]
		var m: MeshInstance3D = c[0]
		var t := a.clock - float(c[1])
		if all or t > FALL + 1.1 or t < 0.0 or not is_instance_valid(m):
			if is_instance_valid(m):
				m.queue_free()
			_cloths.remove_at(k)
			continue
		var f := clampf(t / FALL, 0.0, 1.0)
		m.position = (c[2] as Vector3).lerp(c[3], f * f)
		m.rotation.z = 1.3 * f
		m.scale = Vector3.ONE * float(c[4]) * (1.0 - smoothstep(FALL + 0.6, FALL + 1.1, t))

## The cloth of the bandage, let fall.
static func _shed(a: Agents, u: Agents.Unit, sign_: int) -> void:
	if sign_ == 0 or Agents.HEADLESS or not u.node.visible:
		return
	var m := MeshInstance3D.new()
	m.mesh = Anim.item("sling" if sign_ & SLING else "head_wrap")
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	a.add_child(m)
	var from := u.node.position + Vector3(0, 0.25 if sign_ & SLING else 0.3, 0) * u.node.scale.y
	var side := Vector3(cos(u.node.rotation.y), 0, -sin(u.node.rotation.y)) * 0.22
	m.position = from
	m.rotation.y = u.node.rotation.y
	m.scale = u.node.scale
	_cloths.append([m, a.clock, from, Vector3(from.x + side.x, u.node.position.y + 0.03, from.z + side.z), u.node.scale.y])
