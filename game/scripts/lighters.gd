class_name Lighters
extends Node3D
## A trading ship at anchor off the Harbour, and the two broad boats that row her goods to the jetty and back.
##
## Agents makes one of these when a ship comes (ship_arrive) and there is room off the pier for her to lie at anchor;
## where there is none, or in a run of Cabaran, she lies at the quay with two porters as ever (DockCrew). The lighters
## come in behind her. While she lies there one of them is at the head of the pier and the other at her side: goods go
## from hand to hand, down from her deck and up onto the jetty, and others out to her; then both cast off, pass each
## other on a round that runs one way only, and change places. The harbour's people carry between the pier head and the
## customs house, so the stacks at the pier head grow and shrink. Before she weighs anchor the lighters row off, and
## the people on the pier clear away what is left.
##
## What they carry is what is traded: a deal that is struck sends out what was sold and brings in what was bought. Until
## then the ship lands wares of her own country and takes fresh food aboard. All of it is only to be seen: nothing here
## touches a store, a price, the ship's hours or the kampung's dice (the dice here are our own), and nothing is saved.
##
## Now and then a merchant with a chest goes out in a lighter to sail with her, and waves.
##
## The Harbour's own frame: x along the shore, the sea toward +z, the pier head at z 4.6 (Models._pelabuhan).

const WEST := -0.75            # where the ship lies: the middle of her hull
const AWAY := 8.6
const PIER := Vector2(1.35, 5.12)      # where a lighter lies at the pier head, its bow to -x
const PIER_Y := 0.172
const QUAY_Y := 0.145
const LAST := 85.0             # by this hour of the ship's stay (Agents.ship_t) the last goods are out of the boats
const ROW := 9.5               # seconds from her side to the pier, and back
const BEAT := 1.7              # seconds from one piece to the next
const PASS := 2.3              # ...and for each, from where it lay to where it is set down
const EACH := 3                # pieces to a load
const UNLOAD := EACH * BEAT + 1.3
const FAR := 9.5               # so far off the lighters come out of the haze
const SEAT := Vector3(-0.02, 0.057, 0.04)      # a passenger's place in a lighter
const SLOTS := [Vector3(0.2, 0.057, -0.2), Vector3(0.2, 0.057, -0.42), Vector3(0.2, 0.057, -0.64), Vector3(0.21, 0.057, 0.03)]   # (the last: a passenger's chest)
const WARES := {   # what a ship of each country lands before anything is traded
	"ming": ["ming", "bale:1", "ming", "ming"], "ryukyu": ["chest", "ming", "bale:3"],
	"gujarat": ["bale:0", "bale:1", "bale:2"], "keling": ["bale:2", "bale:0", "chest"], "arab": ["chest", "bale:3", "bale:0"]}
const MERCHANT := {"ming": ["ming", 0], "ryukyu": ["ming", 2], "gujarat": ["baba", 2], "keling": ["india", 0], "arab": ["baba", 1]}

static var off := false        # (checks: every ship lies at the quay, as if there were no lighters)
static var merchant := -1      # (checks and pictures: 1 always, 0 never)
static var watched := false    # (pictures: everybody is posed even while nothing is drawn)
static var last: Lighters      # (checks: the one of the ship that is in)

class Craft:
	var node: Node3D
	var rowers: Array = []     # [figure, 1 the oar over the boat's left side or -1, z, the oar]
	var man: Hand
	var load: Array = []       # what lies in it: [id, node, slot]
	var at := "sea"            # sea, pier, ship: where it lies, or where it is bound for
	var going := false
	var curve: Curve2D
	var far := 0.0
	var t := 0.0
	var secs := 1.0
	var s := 0.0
	var vel := 0.0
	var pos := Vector2.ZERO
	var yaw := 0.0
	var size := 1.0
	var beat := 0.0
	var pull := 0.0
	var shipped := 1.0         # the oars laid in along the sides (1)
	var draught := 0.0
	var jobs: Array = []
	var guest := false
	var trail: Array = []
	var drops: Array = []
	var wake: MeshInstance3D
	var gone := false

## Somebody who hands goods on: in a lighter, on the pier or on the ship's deck.
class Hand:
	var node: Node3D
	var base := Vector3.ZERO   # where they stand, in the frame of what they stand on
	var face := 0.0
	var pos := Vector3.ZERO
	var piece := Vector3.INF   # the middle of what their hands are on, in the harbour's frame

## Somebody who walks: the carriers, the hand of the pier head on the way there and back, the merchant.
class Walker:
	var node: Node3D
	var st := "in"             # in (the customs house), down, set, look, lift, up, gone, and the merchant's own
	var t := 0.0
	var way: Array = []
	var pos := Vector2.ZERO
	var yaw := 0.0
	var pack := ""
	var turn := 0

var ag: Agents
var g: Game
var pel: Game.Bld
var kind := "junk"
var from := "ming"
var phase := "come"            # come, work, row, out, clear
var clock := 0.0
var pt := 0.0
var visits := 0
var over := false              # the ship is leaving (or gone)
var boats: Array = []
var deck: Node3D               # her frame, for whoever stands on her deck
var mate: Hand                 # the sailor at her rail
var hand: Hand                 # the hand at the pier head
var hand_walk: Walker
var carriers: Array = []
var guest: Walker              # the merchant
var pier_in: Array = []        # the stacks at the pier head: [id, node]
var pier_out: Array = []
var deck_in: Array = []        # ...and on her deck
var deck_out: Array = []
var passing: Array = []        # what is in hands just now
var bring: Array = []          # what was bought and is still aboard; what was sold and is still in the store
var send: Array = []
var told := {}
var rng := RandomNumberGenerator.new()
var eye := VisibleOnScreenNotifier3D.new()
var ware := 0
# what a check asks about afterwards
var landed := 0
var shipped_out := 0
var most := 0                  # the most boats seen at once
var apart := 99.0              # the nearest two of them ever came to each other
var sailed := false            # the merchant stands on her deck
var hands_off := 0.0           # the furthest a pair of hands was from what it held

# ---------- when ----------

## Is there room off this pier for a ship at anchor and the round of the boats?
static func room(game: Game, b: Game.Bld) -> bool:
	if off or L.inland() or game == null or game.run != null or b == null or absf(b.rot) > 0.01 or not deep(b.i, b.j):
		return false
	var sea := Rect2(b.i - 1.6, b.j + 4.9, 9.0, 5.8)
	for o: Game.Bld in game.blds:
		if o != b and (o.id in Solid.ON_WATER or o.id == "tepian") and Rect2(o.i, o.j, o.w(), o.d()).grow(1.6).intersects(sea):
			return false
	return true

## Is there deep water enough, and enough of it, off a harbour that stands there?
static func deep(i: int, j: int) -> bool:
	if i < 3 or i > 55 or j + 10.7 > Terrain.N:
		return false
	for z: float in [5.2, 7.0, 9.6]:
		for x: float in [-1.2, 0.3, 2.4, 5.0, 8.0]:
			if Terrain.water_dist(i + x, j + z) > -0.5:
				return false
	return true

func setup(agents: Agents, ship: String, b: Game.Bld) -> void:
	ag = agents
	g = agents.g
	pel = b
	kind = ship
	from = str(g.ship.get("from", "ming" if ship == "junk" else "gujarat"))
	last = self
	Cargo.anim("lift_up", Cargo.pack("kain", 0, 1))   # (the motions of lifting and setting down are ready)
	position = Vector3(b.i, 0, b.j)
	rng.seed = hash([g.day, b.i, int(ag.clock), 62])
	eye.aabb = AABB(Vector3(-2, -0.3, 0), Vector3(13, 1.5, 11))
	add_child(eye)
	deck = Node3D.new()
	add_child(deck)
	mate = _hand(_figure("cina" if kind == "junk" else "india", 0 if kind == "junk" else 1), deck, _mate_at())
	mate.face = -PI * 0.5
	hand = _hand(_figure("nelayan", 0), self, Vector3(1.65, PIER_Y, 4.4))
	hand_walk = Walker.new()
	hand_walk.node = hand.node
	hand_walk.t = 2.0
	hand.node.visible = false
	for k in (2 if not Prefs.low else 1):
		var w := Walker.new()
		w.node = _figure(["petani", "nelayan", "petani"][k], [2, 1, 0][k])
		w.node.visible = false
		w.turn = k
		add_child(w.node)
		carriers.append(w)
	for k in (2 if not Prefs.low else 1):
		_craft(k if not Prefs.low else 1)
	if merchant == 1 or (merchant < 0 and rng.randf() < 0.4):
		guest = Walker.new()
		var who: Array = MERCHANT.get(from, ["baba", 1])
		guest.node = _figure(who[0], who[1])
		Chars.set_item(guest.node, "r", "none")
		guest.node.visible = false
		add_child(guest.node)
	_fill_deck()

func _figure(who: String, variant: int) -> Node3D:
	var n := Chars.make(who, variant)
	Chars.set_seed(n, 5 + rng.randi() % 90)
	return n

func _hand(n: Node3D, on: Node3D, at: Vector3) -> Hand:
	var h := Hand.new()
	h.node = n
	h.base = at
	h.pos = at
	on.add_child(n)
	return h

func _craft(k: int) -> void:
	var c := Craft.new()
	c.node = Node3D.new()
	add_child(c.node)
	var hull := MeshInstance3D.new()
	hull.mesh = ModelsBoats.lighter(k)
	c.node.add_child(hull)
	for z: float in ModelsBoats.THOLES:
		for side: float in [1.0, -1.0]:
			var n := _figure("nelayan" if (side > 0.0) == (z > 0.5) else "petani", (int(side > 0.0) + k) % 2)
			c.node.add_child(n)
			n.transform = Transform3D(Basis(Vector3.UP, PI), Vector3(side * ModelsBoats.ROW_X, -0.01, z))
			var oar := MeshInstance3D.new()
			oar.mesh = ModelsBoats.oar()
			c.node.add_child(oar)
			c.rowers.append([n, side, z, oar])
	c.man = _hand(_figure("nelayan", 1 if k == 0 else 0), c.node, Vector3(0, 0.063, -0.82))
	c.wake = Later.of("boat_trips").make_wake()
	add_child(c.wake)
	boats.append(c)
	# out of the haze behind the ship: one to her side, one to the pier with the first of her goods
	var x0 := minf(FAR + 2.0, Terrain.N - 1.4 - pel.i)
	c.curve = Curve2D.new()
	c.curve.bake_interval = 0.05
	if k == 0:
		c.at = "ship"
		var b := _side()
		c.curve.add_point(Vector2(x0, 6.7), Vector2.ZERO, Vector2(-2, 0))
		c.curve.add_point(Vector2(b.x + 1.1, 6.7), Vector2(1, 0), Vector2(-0.6, 0))
		c.curve.add_point(b, Vector2(0, -0.9), Vector2.ZERO)
		_cast(c, 11.5, -2.2)
	else:
		c.at = "pier"
		c.curve.add_point(Vector2(x0, 5.5), Vector2.ZERO, Vector2(-2, 0))
		c.curve.add_point(PIER, Vector2(1.8, 0), Vector2.ZERO)
		_cast(c, 11.0, -1.4)
		for q in EACH:
			var id := _next_in()
			c.load.append([id, _piece(id), q])
	c.size = 0.3

# ---------- the ship ----------

## Where the sailor stands on her deck, in her own frame.
func _mate_at() -> Vector3:
	return Vector3(-0.33, 0.39, 0.86) if kind == "junk" else Vector3(-0.24, 0.305, 0.5)

## Where a lighter lies at her side: its hold beside him, its bow toward her stern.
func _side() -> Vector2:
	return Vector2(WEST + (1.0 if kind == "junk" else 0.9), AWAY - _mate_at().z + 0.32)

func _deck_pile(arriving: bool) -> Vector3:
	if kind == "junk":
		return Vector3(0.0, 0.455, 0.76) if arriving else Vector3(-0.1, 0.4, 1.12)
	return Vector3(0.03, 0.3, 0.4) if arriving else Vector3(-0.06, 0.32, 0.84)

## Which way she points: in from the east, round with her bow to the shore, and round again to go.
static func heading(state: String, t: float) -> float:
	if state == "in":
		return -PI * 0.5 - PI * 0.5 * smoothstep(5.2, 9.0, t)
	if state == "out":
		return -PI - PI * 0.5 * smoothstep(0.0, 4.0, t)
	return -PI

# ---------- the goods ----------

func _piece(id: String) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = ModelsBoats.piece(id)
	add_child(n)
	return n

## The deals that were struck since the last look: what they send out, what they bring in.
func _look_deals() -> void:
	if g.ship.is_empty() or over:
		return
	var l: Array = g.ship.get("deals", [])
	for k in l.size():
		if told.has(k) or not (l[k] as Dictionary).get("done", false):
			continue
		told[k] = true
		for q: Array in [[l[k]["give"], send], [l[k]["get"], bring]]:
			for r: String in q[0]:
				if r != "emas":
					for n in clampi(int(float(q[0][r]) / 20.0), 2, 5):
						(q[1] as Array).append(r)

func _next_in() -> String:
	if not bring.is_empty():
		return bring.pop_front()
	var l: Array = WARES.get(from, ["bale:0"])
	ware += 1
	return l[(ware - 1) % l.size()]

func _next_out() -> String:
	return send.pop_front() if not send.is_empty() else "basket"

func _fill_deck() -> void:
	while deck_in.size() < EACH:
		var id := _next_in()
		deck_in.append([id, _piece(id)])
	while deck_out.size() > 2:   # (into the hold)
		(deck_out.pop_front()[1] as Node).queue_free()

## Where the n-th piece of a stack stands: two piles, the first the nearer to the sea.
func _stack_at(l: Array, n: int, at: Vector3, beside := Vector3(0, 0, -0.24)) -> Vector3:
	var y := 0.0
	for k in range(n % 2, mini(n, l.size()), 2):
		y += ModelsBoats.high(l[k][0])
	return at + Vector3(0, y, 0) + beside * (n % 2)

const STACK_IN := Vector3(1.76, PIER_Y, 4.06)
const STACK_OUT := Vector3(1.22, PIER_Y, 4.05)

func _deck_at(l: Array, n: int, arriving: bool) -> Vector3:
	return deck.transform * _stack_at(l, n, _deck_pile(arriving), Vector3(0.21, 0, 0))

func _hold_at(c: Craft, slot: int) -> Vector3:
	var p: Vector3 = SLOTS[slot % 4]
	return c.node.transform * p

# ---------- the boats ----------

func _cast(c: Craft, secs: float, t := 0.0) -> void:
	c.far = c.curve.get_baked_length()
	c.secs = secs
	c.t = t
	c.s = 0.0
	c.going = true
	c.pos = c.curve.sample_baked(0.0)
	var d := c.curve.sample_baked(0.1) - c.pos
	if t < 0.0:
		c.yaw = atan2(d.x, d.y)

## Off to the other end of the round, which runs one way: along the ship from her bow to her stern, out and round, back
## to the shore further east, and in to the pier with the bow to the west.
func _change(c: Craft) -> void:
	var b := _side()
	c.curve = Curve2D.new()
	c.curve.bake_interval = 0.05
	if c.at == "pier":
		c.at = "ship"
		c.curve.add_point(PIER, Vector2.ZERO, Vector2(-0.65, 0))
		c.curve.add_point(Vector2(b.x + 0.06, 6.35), Vector2(0, -0.7), Vector2(0, 0.5))
		c.curve.add_point(b, Vector2(0, -0.6), Vector2.ZERO)
	else:
		c.at = "pier"
		c.curve.add_point(b, Vector2.ZERO, Vector2(0, 0.55))
		c.curve.add_point(b + Vector2(1.25, 0.95), Vector2(-0.7, 0), Vector2(0.7, 0))
		c.curve.add_point(b + Vector2(2.5, 0.0), Vector2(0, 0.55), Vector2(0, -0.6))
		c.curve.add_point(Vector2(b.x + 2.5, 6.3), Vector2(0, 0.6), Vector2(0, -0.65))
		c.curve.add_point(PIER, Vector2(0.9, 0), Vector2.ZERO)
	_cast(c, ROW)

## Away to the east, from wherever it is.
func _off(c: Craft) -> void:
	var x1 := minf(FAR + 2.0, Terrain.N - 1.4 - pel.i)
	var d := Vector2(sin(c.yaw), cos(c.yaw))
	var z := 7.1 if c.at == "pier" else 9.5
	c.curve = Curve2D.new()
	c.curve.bake_interval = 0.05
	c.curve.add_point(c.pos, Vector2.ZERO, d * 1.0)
	if d.x < 0.3:   # round to the left first
		c.curve.add_point(Vector2(c.pos.x + (0.9 if c.at == "ship" else 0.35), z), Vector2(-0.8, 0), Vector2(0.8, 0))
	c.curve.add_point(Vector2(maxf(x1, c.pos.x + 2.0), z), Vector2(-1.5, 0), Vector2.ZERO)
	c.at = "sea"
	_cast(c, maxf(5.0, c.curve.get_baked_length() / 1.15))

func _boat(c: Craft, dt: float) -> void:
	if c.gone:
		return
	var way := 0.0
	if c.going:
		c.t += dt * (1.0 if not _in_way(c) else 0.0)
		var f := clampf(c.t / c.secs, 0.0, 1.0)
		var to := c.far * (lerpf(f, smoothstep(0.0, 1.0, f), 0.72) if c.at != "sea" else lerpf(f, f * f, 0.45))
		way = (to - c.s) / maxf(dt, 0.0001)
		c.s = to
		c.pos = c.curve.sample_baked(c.s)
		var d := c.curve.sample_baked(minf(c.far, c.s + 0.12)) - c.curve.sample_baked(maxf(0.0, c.s - 0.12))
		c.yaw = lerp_angle(c.yaw, atan2(d.x, d.y), minf(1.0, dt * 6.0))
		if phase == "come":
			c.size = lerpf(0.3, 1.0, clampf(c.t / 2.5, 0.0, 1.0))
		elif c.at == "sea":
			c.size = lerpf(1.0, 0.3, clampf((c.t - c.secs + 2.5) / 2.5, 0.0, 1.0))
		if f >= 1.0:
			c.going = false
			if c.at == "sea":
				_lose(c)
				return
	c.vel = lerpf(c.vel, way, minf(1.0, dt * 5.0))
	var left := c.far - c.s
	var glide := not c.going or c.t < 0.0 or (c.at != "sea" and left < 1.25) or (phase != "come" and c.s < 0.4)
	c.shipped = move_toward(c.shipped, 1.0 if glide else 0.0, dt / 0.9)
	c.pull = move_toward(c.pull, 1.0 if not glide and c.shipped < 0.3 else 0.0, dt * 1.6)
	var was := c.beat
	c.beat += dt * clampf(0.7 + 0.45 * c.vel, 0.7, 1.3)
	c.draught = lerpf(c.draught, 0.008 * c.load.size() + (0.012 if c.guest else 0.0), minf(1.0, dt * 2.0))
	var lie := Terrain.moored_pose(clock + 3.0 * boats.find(c), Transform3D(Basis(Vector3.UP, c.yaw), Vector3(c.pos.x, Terrain.WATER_Y + 0.052, c.pos.y)))
	lie.origin.y -= c.draught
	c.node.transform = lie.scaled_local(Vector3.ONE * c.size)
	for q in c.load.size():
		var e: Array = c.load[q]
		(e[1] as Node3D).transform = c.node.transform * Transform3D(Basis(), SLOTS[int(e[2]) % 4])
	# the oars, and whoever pulls them
	var cue := Vector3(fposmod(c.beat / AnimsBoats.PULL, 1.0), c.pull, c.shipped)
	var a := AnimsBoats.oar(cue)
	var d3 := AnimsBoats.oar_dir(a)
	# Feather the blade clear of the water on the return, rotating about the shaft at the thole.
	var roll := 1.12 * Anim.hill(cue.x, 0.53, 0.63, 0.88, 0.99) * cue.y * (1.0 - cue.z)
	var feather := Basis(Vector3.RIGHT, roll)
	for e: Array in c.rowers:
		var side: float = e[1]
		var x := Vector3(-d3.x * side, d3.y, -d3.z)
		var zz := x.cross(Vector3.UP).normalized()
		(e[3] as Node3D).transform = Transform3D(Basis(x, zz.cross(x), zz) * feather, Vector3(side * (ModelsBoats.ROW_X - AnimsBoats.THOLE.x), AnimsBoats.THOLE.y - 0.01, float(e[2]) - AnimsBoats.THOLE.z))
		Chars.set_cue(e[0], cue)
	if c.pull > 0.5 and floorf(c.beat / AnimsBoats.PULL - 0.08) > floorf(was / AnimsBoats.PULL - 0.08):
		for e: Array in c.rowers:
			var p: Vector3 = (e[3] as Node3D).transform * Vector3(AnimsBoats.OUTBOARD - 0.12, 0, 0)
			var q := c.node.transform * p
			c.drops.append([Vector2(q.x, q.z), clock])
		if ag.sfx != null:
			ag.sfx.play_at("oar", to_global(c.node.position), 0.45)
	var fwd := Vector2(sin(c.yaw), cos(c.yaw))
	var stern := c.pos - fwd * 0.8 * c.size
	if c.vel > 0.25 and (c.trail.is_empty() or (c.trail[-1][0] as Vector2).distance_to(stern) > 0.16):
		c.trail.append([stern, Vector2(fwd.y, -fwd.x) * 1.7, clock, clampf(c.vel / 1.5, 0.25, 1.0)])
	var lasts := 1.7 if not Prefs.low else 1.1
	while not c.trail.is_empty() and clock - float(c.trail[0][2]) > lasts:
		c.trail.pop_front()
	Later.of("boat_trips").draw_foam(c.wake.mesh as ImmediateMesh, c.trail, c.drops, clock, lasts, Terrain.WATER_Y + 0.018)

## The sampan the player steers has the right of way.
func _in_way(c: Craft) -> bool:
	var w: Object = g.get_parent().get("walk") if g.get_parent() != null else null
	if w == null or w.get("boat") == null or not w.boat.on or c.at == "sea":
		return false
	var ahead := c.pos + Vector2(sin(c.yaw), cos(c.yaw)) * 1.2 + Vector2(position.x, position.z)
	return (w.boat.pos as Vector2).distance_to(ahead) < 1.0

func _lose(c: Craft) -> void:
	c.gone = true
	for e: Array in c.load:
		(e[1] as Node).queue_free()
	c.load.clear()
	c.node.visible = false
	c.wake.visible = false

# ---------- handing over ----------

## What there is to do at a berth, one piece after the other: out of the boat first, then into it.
func _plan(c: Craft, final: bool) -> void:
	c.jobs.clear()
	var tt := 0.7
	for k in c.load.size():
		c.jobs.append([tt, "out"])
		tt += BEAT
	if guest != null and c.at == "pier" and guest.st == "in" and visits == 1:
		guest.st = "come"
		guest.t = 0.0
		c.guest = true
	elif c.guest and c.at == "ship":
		tt += 0.9
		c.jobs.append([tt, "guest"])
		tt += 3.6
	if not final:
		tt += 0.7   # (the last piece is down before anybody turns to the next stack)
		for k in EACH:
			c.jobs.append([tt, "in", k])
			tt += BEAT

func _begin() -> void:
	phase = "work"
	pt = 0.0
	visits += 1
	_look_deals()
	var final := over or ag.ship_t + 2.0 * UNLOAD + ROW + UNLOAD > LAST
	for c: Craft in boats:
		if not c.gone:
			_plan(c, final)

## Takes up the next pieces whose time has come.
func _start_jobs(c: Craft) -> void:
	while not c.jobs.is_empty() and pt >= float(c.jobs[0][0]):
		var j: Array = c.jobs.pop_front()
		var at_pier := c.at == "pier"
		if j[1] == "guest":
			if guest != null and guest.st == "aboard":
				guest.st = "rise"
				guest.t = 0.0
			continue
		var into: bool = j[1] == "in"
		var from_: Array = c.load if not into else (pier_out if at_pier else deck_in)
		if from_.is_empty():
			continue
		var e: Array = from_.pop_back()
		var p := {"id": e[0], "node": e[1], "t": 0.0, "boat": c, "into": into, "pier": at_pier, "a": Vector3.ZERO}
		var where: Vector3 = (e[1] as Node3D).position
		p["a"] = c.node.transform.affine_inverse() * where if not into else (where if at_pier else deck.transform.affine_inverse() * where)
		if into:
			p["slot"] = int(j[2])
		passing.append(p)

func _pass(p: Dictionary, dt: float) -> void:
	p["t"] = float(p["t"]) + dt
	var t: float = p["t"]
	var c: Craft = p["boat"]
	var into: bool = p["into"]
	var pier: bool = p["pier"]
	var land := Transform3D.IDENTITY if pier else deck.transform
	var a: Vector3 = (c.node.transform if not into else land) * (p["a"] as Vector3)
	var b: Vector3
	if into:
		b = _hold_at(c, p["slot"])
	elif pier:
		b = _stack_at(pier_in, pier_in.size(), STACK_IN)
	else:
		b = _deck_at(deck_out, deck_out.size(), false)
	var high := ModelsBoats.high(p["id"])
	var h := hand if pier else mate
	var ho: Vector3 = land * h.base
	var bo: Vector3 = c.node.transform * Vector3(-0.1, 0.057, -0.32)
	var m := ho.lerp(bo, 0.5)
	m.y = lerpf(ho.y, bo.y, 0.5) + 0.27 - high * 0.4
	var up := smoothstep(0.35, 1.05, t)
	var dn := smoothstep(1.25, 1.95, t)
	var at := a.lerp(m, up) if t < 1.15 else m.lerp(b, dn)
	at.y += (0.09 * sin(up * PI) if t < 1.15 else 0.09 * sin(dn * PI))
	var n: Node3D = p["node"]
	n.position = at
	n.rotation = Vector3(0, lerp_angle(c.yaw + PI * 0.5 if not into else 0.0, 0.0 if not into else c.yaw + PI * 0.5, smoothstep(0.5, 1.8, t)), 0)
	var mid := at + Vector3(0, high * 0.5, 0)
	var first := c.man if not into else h
	var second := h if not into else c.man
	if t < 1.25:
		first.piece = mid
	if t > 0.88 and t < 2.08:
		second.piece = mid
	if t >= PASS:
		if into:
			c.load.append([p["id"], n, p["slot"]])
		elif pier:
			pier_in.append([p["id"], n])
			landed += 1
		else:
			deck_out.append([p["id"], n])
			shipped_out += 1
		if ag.sfx != null:
			ag.sfx.play_at("sack_drop", to_global(at), 0.3)

func _work(h: Hand, on: Transform3D, dt: float, idle: String, seen: bool, lod: int) -> void:
	hands_off = maxf(hands_off, work(h, on, dt, idle, seen, lod, clock, h == hand))

## Moves and poses somebody whose hands are on a piece, or wait for the next. `on`: the frame they stand in; `free`: there
## is room to step about (in a boat and at a rail there is less). Returns how far the palms are from what they hold.
static func work(h: Hand, on: Transform3D, dt: float, idle: String, seen: bool, lod: int, time: float, free: bool) -> float:
	var want := h.base
	var turn := h.face
	var off_ := 0.0
	var busy := h.piece != Vector3.INF
	if busy:
		var q := on.affine_inverse() * h.piece
		var d := Vector2(q.x - h.base.x, q.z - h.base.z)
		var more := clampf(d.length() - 0.24, 0.0, 0.6 if free else 0.32)
		want = h.base + Vector3(d.normalized().x, 0, d.normalized().y) * more
		turn = atan2(q.x - h.pos.x, q.z - h.pos.z)
	var gap := Vector2(want.x - h.pos.x, want.z - h.pos.z).length()
	h.pos = h.pos.move_toward(want, dt * ((1.3 if free else 0.95) if busy else 0.6))
	if gap > 0.12 and not busy:
		turn = atan2(want.x - h.pos.x, want.z - h.pos.z)
	h.node.transform = Transform3D(Basis(Vector3.UP, lerp_angle(h.node.rotation.y, turn, minf(1.0, dt * 9.0))), h.pos)
	if busy:
		Chars.set_cue(h.node, h.node.transform.affine_inverse() * (on.affine_inverse() * h.piece))
	else:
		Chars.set_cue(h.node, Vector3(0, -9, 0))
	if seen:
		var an := "hand_load"
		if not busy:
			an = "walk" if gap > 0.12 else idle
		Chars.pose_lod(h.node, an, time, lod)
		if busy and lod == 0:   # (for the check, and for whoever changes the poses)
			var r: Anim.Rig = h.node.get_meta(&"rig")
			if r.t0 < time - 0.35 and float(h.node.get_meta(&"lh", 0.0)) > 0.35:
				for s in 2:
					var palm := r.skel.get_bone_global_pose(Anim.B.HAND_R if s == 0 else Anim.B.HAND_L).origin
					off_ = maxf(off_, (palm - r.cue).length())
			h.node.set_meta(&"lh", float(h.node.get_meta(&"lh", 0.0)) + dt)
	if not busy:
		h.node.set_meta(&"lh", 0.0)
	h.piece = Vector3.INF
	return off_

# ---------- the people of the harbour ----------

const DOOR := Vector2(1.05, 1.22)
const DOWN := [Vector2(1.05, 1.5), Vector2(1.28, 1.74), Vector2(1.38, 2.0), Vector2(1.4, 3.72), Vector2(1.47, 3.93)]
const UP := [Vector2(1.6, 3.66), Vector2(1.6, 2.0), Vector2(1.3, 1.72), Vector2(1.05, 1.5), Vector2(1.05, 1.22)]

static func _floor(p: Vector2) -> float:
	return lerpf(QUAY_Y, PIER_Y, clampf((p.y - 1.66) / 0.1, 0.0, 1.0))

## A step along the way. True at its end.
func _step(w: Walker, dt: float, pace := 0.62) -> bool:
	var left := pace * dt
	while left > 0.0 and not w.way.is_empty():
		var d: Vector2 = (w.way[0] as Vector2) - w.pos
		var far := d.length()
		if far > 0.02:
			w.yaw = lerp_angle(w.yaw, atan2(d.x, d.y), minf(1.0, dt * 9.0))
		if far <= left:
			w.pos = w.way.pop_front()
			left -= far
		else:
			w.pos += d / far * left
			left = 0.0
	return w.way.is_empty()

func _stand(w: Walker, an: String, seen: bool, lod: int, t := -1.0) -> void:
	w.node.visible = true
	w.node.position = Vector3(w.pos.x, _floor(w.pos), w.pos.y)
	w.node.rotation = Vector3(0, w.yaw, 0)
	if seen:
		Chars.pose_lod(w.node, an, clock if t < 0.0 else t, lod)

func _bear(w: Walker, id: String) -> void:
	w.pack = id
	Chars.set_item(w.node, "both", ModelsBoats.held(id) if id != "" else "none")

## Will more goods come to the pier?
func _more() -> bool:
	if phase in ["out", "clear"]:
		return false
	for c: Craft in boats:
		if not c.gone and (not c.load.is_empty() or phase == "row" or c.at == "ship"):
			return true
	for p: Dictionary in passing:
		if p["pier"] and not p["into"]:
			return true
	return false

func _carrier(w: Walker, dt: float, seen: bool, lod: int) -> void:
	w.t += dt
	match w.st:
		"in":
			w.node.visible = false
			if w.t < 0.0:
				return
			if w.turn >= 0:   # (one after the other out of the door the first time)
				if w.t < 1.6 + 2.6 * w.turn:
					return
				w.turn = -1
			elif w.t < 1.1:
				return
			var due := pier_out.size()
			for o: Walker in carriers:
				due += int(o != w and o.pack != "" and o.st in ["down", "set"])
			var more := _more() and not over
			if more and due < EACH + 1 and visits < 3:
				_look_deals()
				_bear(w, _next_out())
			elif not (more or not pier_in.is_empty() or (over and not pier_out.is_empty())):
				w.st = "gone"
				return
			w.st = "down"
			w.t = 0.0
			w.pos = DOOR
			w.yaw = 0.0
			w.way = DOWN.duplicate()
		"down":
			var ahead := false
			for o: Walker in carriers:   # one at a time between the stacks
				ahead = ahead or (o != w and (o.st in ["set", "look", "lift"] or (o.st == "down" and o.way.size() < w.way.size())) and w.pos.distance_to(o.pos) < (0.5 if o.st == "down" else 0.62) and o.pos.y > w.pos.y)
			var there := false
			if not ahead:
				there = _step(w, dt)
			_stand(w, ("carry" if w.pack != "" else "walk") if not ahead else ("idle" if w.pack == "" else "cargo_stand_arms"), seen, lod)
			if there:
				w.st = "set" if w.pack != "" else "look"
				w.t = 0.0
		"set":
			w.yaw = lerp_angle(w.yaw, -PI * 0.5, minf(1.0, dt * 9.0))
			_stand(w, "cargo_down_arms" if w.t > 0.35 else "cargo_stand_arms", seen, lod)
			if w.t > 0.35 + Cargo.DOWN_LEN + 0.1:
				var n := _piece(w.pack)
				n.position = _stack_at(pier_out, pier_out.size(), STACK_OUT)
				pier_out.append([w.pack, n])
				_bear(w, "")
				w.st = "look"
				w.t = 0.0
		"look":   # is there anything to take ashore?
			w.yaw = lerp_angle(w.yaw, PI * 0.5, minf(1.0, dt * 6.0))
			_stand(w, "idle", seen, lod)
			if w.t < 0.45:
				return
			var l := pier_in if not pier_in.is_empty() else (pier_out if over else [])
			if not l.is_empty():
				var e: Array = l.pop_back()
				(e[1] as Node).queue_free()
				_bear(w, e[0])
				w.st = "lift"
				w.t = 0.0
			elif w.t > 4.0 or not _more():
				w.st = "up"
				w.way = UP.duplicate()
		"lift":
			_stand(w, "cargo_up_arms", seen, lod)
			if w.t > Cargo.UP_LEN + 0.05:
				w.st = "up"
				w.t = 0.0
				w.way = UP.duplicate()
		"up":
			var home := _step(w, dt)
			_stand(w, "carry" if w.pack != "" else "walk", seen, lod)
			if home:
				_bear(w, "")
				w.st = "in"
				w.t = 0.0
				w.node.visible = false
		"gone":
			w.node.visible = false

## The hand of the pier head walks out there, and home again when all is done.
func _pier_hand(dt: float, seen: bool, lod: int) -> void:
	var w := hand_walk
	w.t += dt
	match w.st:
		"in":
			if w.t > 3.4:
				w.st = "down"
				w.pos = DOOR
				w.way = DOWN.slice(0, 4) + [Vector2(1.5, 4.1), Vector2(hand.base.x, hand.base.z)]
		"down":
			var there := _step(w, dt, 0.7)
			_stand(w, "walk", seen, lod)
			if there:
				w.st = "work"
				hand.pos = hand.base
		"work":
			_work(hand, Transform3D.IDENTITY, dt, "idle" if phase != "row" else "look_up", seen, lod)
			if phase == "clear" or (phase == "out" and passing.is_empty()):
				w.st = "up"
				w.pos = Vector2(hand.pos.x, hand.pos.z)
				w.yaw = hand.node.rotation.y
				w.way = [Vector2(1.5, 4.05)] + UP
				w.t = 0.0
		"up":
			var home := _step(w, dt)
			_stand(w, "walk", seen, lod)
			if home:
				w.st = "gone"
				w.node.visible = false

## The merchant: out of the customs house with a chest, down the pier, into the lighter; over there up onto her deck.
func _merchant(dt: float, seen: bool, lod: int) -> void:
	var w := guest
	w.t += dt
	var c: Craft = null
	for q: Craft in boats:
		if q.guest and not q.gone:
			c = q
	var seat := c.node.transform * SEAT if c != null else Vector3.ZERO
	match w.st:
		"come":
			if w.t > 0.6:
				w.st = "down"
				w.pos = DOOR
				w.yaw = 0.0
				w.way = DOWN.slice(0, 3) + [Vector2(1.5, 3.4), Vector2(1.48, 4.1), Vector2(1.34, 4.44)]
				_bear(w, "chest")
		"down":
			var there := _step(w, dt, 0.68)
			_stand(w, "carry", seen, lod)
			if over or c == null:
				_turn_back(w)
			elif there:
				w.st = "hop"
				w.t = 0.0
		"hop":
			var f := smoothstep(0.0, 1.0, w.t / 0.7)
			var p := Vector3(w.pos.x, PIER_Y, w.pos.y).lerp(seat, f)
			w.yaw = lerp_angle(w.yaw, 0.0, minf(1.0, dt * 9.0))
			_stand(w, "carry", seen, lod)
			w.node.position = p + Vector3(0, 0.07 * sin(f * PI), 0)
			if c == null:
				_turn_back(w)
			elif w.t >= 0.7:
				w.st = "aboard"
				w.t = 0.0
				_bear(w, "")
				var n := _piece("chest")
				c.load.push_front(["chest", n, 3])
				Chars.set_seat(w.node, "floor")
		"aboard":
			if c == null:
				w.st = "gone"
				w.node.visible = false
				return
			# sitting with the chest beside them, the eyes on the shore, a wave now and then
			w.yaw = lerp_angle(w.yaw, c.yaw + PI, minf(1.0, dt * 3.0))
			w.node.transform = c.node.transform * Transform3D(Basis(Vector3.UP, w.yaw - c.yaw), SEAT)
			if seen:
				Chars.pose_lod(w.node, "wave" if waving() else "boat_gaze", clock, lod)
		"rise":
			Chars.set_seat(w.node, "")
			var f := clampf(w.t / 0.9, 0.0, 1.0)
			var in_boat := SEAT.lerp(Vector3(-0.14, 0.057, -0.3), f)
			var stand: Vector3 = (c.node.transform if c != null else deck.transform) * in_boat
			var on: Vector3 = deck.transform * _mate_at()
			var up := smoothstep(1.1, 1.9, w.t)
			var p := stand.lerp(on, up)
			w.yaw = lerp_angle(w.yaw, (c.yaw + PI) if c != null and w.t < 0.8 else -PI * 0.5, minf(1.0, dt * 6.0))
			w.node.position = p + Vector3(0, 0.16 * sin(up * PI), 0)
			w.node.rotation = Vector3(0, w.yaw, 0)
			if seen:
				Chars.pose_lod(w.node, "walk" if f < 1.0 or up > 0.0 else "idle", clock, lod)
			if w.t > 2.0:
				w.st = "board"
				w.t = 0.0
				if c != null:
					c.guest = false
		"board":   # along her deck to where they stay
			var f := clampf(w.t / 1.0, 0.0, 1.0)
			_on_deck(w, _mate_at().lerp(_stay(), f), PI * 0.1 if f < 1.0 else -PI * 0.42, dt)
			if seen:
				Chars.pose_lod(w.node, "walk", clock, lod)
			if f >= 1.0:
				w.st = "deck"
				w.t = 0.0
				sailed = true
		"deck":
			_on_deck(w, _stay(), -PI * 0.42, dt)
			if seen:
				Chars.pose_lod(w.node, "wave" if waving() else "idle", clock, lod)
			if ag.ship_node == null:
				w.st = "gone"
				w.node.visible = false
		"back":
			var home := _step(w, dt)
			_stand(w, "carry", seen, lod)
			if home:
				w.st = "gone"
				w.node.visible = false

## Do they wave just now? On casting off, and as she sails; else a little now and then.
func waving() -> bool:
	if guest.st == "aboard" and phase == "row" and pt > 1.0 and pt < 5.5:
		return true
	if guest.st == "deck" and (guest.t < 3.5 or over):
		return true
	return fposmod(clock, 13.0) < 2.4

func _turn_back(w: Walker) -> void:
	w.st = "back"
	w.way = UP.duplicate()

func _stay() -> Vector3:
	return Vector3(0.12, 0.42, 1.2) if kind == "junk" else Vector3(0.0, 0.37, 1.06)

func _on_deck(w: Walker, p: Vector3, face: float, dt: float) -> void:
	w.yaw = lerp_angle(w.yaw, face, minf(1.0, dt * 5.0))
	w.node.transform = deck.transform * Transform3D(Basis(Vector3.UP, w.yaw), p)

# ---------- the hours ----------

## She leaves: whatever is in hand is set down, the boats go before her.
func leave() -> void:
	over = true
	if not g.blds.has(pel):   # the harbour itself is gone: nobody stands on it any more
		for w: Walker in carriers:
			w.st = "gone"
			w.node.visible = false
		hand_walk.st = "gone"
		hand.node.visible = false
		for l: Array in [pier_in, pier_out]:
			for e: Array in l:
				(e[1] as Node).queue_free()
			l.clear()
		if guest != null and guest.st in ["in", "come", "down", "hop", "back"]:
			guest.st = "gone"
			guest.node.visible = false
	if phase != "out" and phase != "clear":
		_away()

func _away() -> void:
	for p: Dictionary in passing:
		(p["node"] as Node).queue_free()
	passing.clear()
	if guest != null and guest.st == "rise":
		guest.st = "board"
		guest.t = 0.0
		for c: Craft in boats:
			c.guest = false
	phase = "out"
	pt = 0.0
	for c: Craft in boats:
		c.jobs.clear()
		if not c.gone:
			_off(c)

## All done: nobody on the pier, no boat on the water.
func done() -> bool:
	if phase != "clear" or ag.ship_node != null or hand_walk.st != "gone":
		return false
	for w: Walker in carriers:
		if w.st != "gone":
			return false
	return guest == null or guest.st in ["gone", "in"]

func tick(dt: float) -> void:
	clock += dt
	pt += dt
	var seen := (not Agents.HEADLESS and eye.is_on_screen()) or watched
	var zoom := ag.rig.zoom if ag.rig != null else 0.0
	var lod := 2 if zoom > 24.0 else (1 if zoom > 13.0 else 0)
	deck.visible = ag.ship_node != null
	if ag.ship_node != null:
		deck.transform = transform.affine_inverse() * ag.ship_node.transform
	# --- what comes next
	var still := true
	var here := 0
	for c: Craft in boats:
		still = still and not c.going
		here += int(not c.gone)
	most = maxi(most, here)
	match phase:
		"come", "row":
			if still:
				_begin()
		"work":
			for c: Craft in boats:
				_start_jobs(c)
				still = still and c.jobs.is_empty() and not (c.guest and c.at == "pier" and guest.st in ["come", "down", "hop"]) and not (guest != null and guest.st in ["rise"] and c.at == "ship")
			if still and passing.is_empty() and pt > 2.0 and not _rough():
				if not over and ag.ship_t + ROW + UNLOAD <= LAST and boats.any(func(c: Craft) -> bool: return not c.load.is_empty()):
					phase = "row"
					pt = 0.0
					_fill_deck()
					for c: Craft in boats:
						_change(c)
				else:
					_away()
		"out":
			if here == 0:
				phase = "clear"
				over = true
				pt = 0.0
	# --- everything that moves
	for c: Craft in boats:
		_boat(c, dt)
	if boats.size() > 1 and not boats[0].gone and not boats[1].gone:
		apart = minf(apart, (boats[0] as Craft).pos.distance_to((boats[1] as Craft).pos))
	for p: Dictionary in passing.duplicate():
		_pass(p, dt)
		if float(p["t"]) >= PASS:
			passing.erase(p)
	for k in pier_in.size():
		(pier_in[k][1] as Node3D).position = _stack_at(pier_in, k, STACK_IN)
	for k in pier_out.size():
		(pier_out[k][1] as Node3D).position = _stack_at(pier_out, k, STACK_OUT)
	for l: Array in [deck_in, deck_out]:
		for k in l.size():
			var n: Node3D = l[k][1]
			n.visible = ag.ship_node != null
			n.transform = Transform3D(deck.transform.basis, _deck_at(l, k, is_same(l, deck_in)))
	for c: Craft in boats:
		if c.gone:
			continue
		var alongside := not c.going and phase == "work"
		c.man.base = Vector3(-0.1, 0.057, -0.32) if alongside and not (guest != null and guest.st == "rise" and c.guest) else Vector3(0, 0.063, -0.82)
		c.man.face = -PI * 0.5 if alongside else 0.0
		_work(c.man, c.node.transform, dt, "long_steer" if c.going else "idle", seen, lod)
		if seen:
			for e: Array in c.rowers:
				Chars.pose_lod(e[0], "row_a" if float(e[1]) > 0.0 else "row_b", clock, lod)
	if ag.ship_node != null:
		mate.base = _mate_at() + (Vector3(0, 0, -0.34) if guest != null and guest.st in ["rise", "board"] else Vector3.ZERO)
		_work(mate, deck.transform, dt, "idle", seen, lod)
	_pier_hand(dt, seen, lod)
	for w: Walker in carriers:
		_carrier(w, dt, seen, lod)
	if guest != null and guest.st != "in" and guest.st != "gone":
		_merchant(dt, seen, lod)

## Wind and waves, or a raid: the boats stay where they are tied.
func _rough() -> bool:
	return not over and ((g.haz != null and g.haz.storm > 0.0) or ag.has_foe())
