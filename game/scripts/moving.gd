class_name Moving
extends Node3D
## Moving goods: more ways of carrying, the buffalo sledge and the log raft. Everything here is something to watch
## and a help; nothing ever waits for it. Without a sledge, a raft or a second pair of hands the goods go on foot as
## they always did. Not in a short run (Cabaran): there goods move exactly as before.
##
##   on people   the shoulder pole changes shoulders on the way (AnimsCore._carry_pole); Kadazan-Dusun and Iban villagers
##               carry rice, charcoal and the fruit of the gardens in a basket on the back (Cargo, ways "back" and
##               "pack"); heavy goods are carried by TWO with one pole when a second worker is free at the pile (the
##               sling: Pair, below); on a ferry lane somebody with a load is poled across in a LOADED sampan, and a load
##               that crosses a lane is four batches instead of two (SiteStock.load_of asks `batches`)
##   the sledge  each Livestock Pen from level 2 has one, drawn by the pen's own buffalo and driven by one of its
##               workers (Sledge): six batches a trip, for the sites that are "too far" and for heavy goods
##   the raft    at a Log Landing on a river the woodcutters stack their logs; thirty of them are lashed into a raft that
##               one of them poles downstream to the bank nearest the stores (LogRaft)
##
## WHICH GOOD RIDES HOW is one table, RIDES: a new good is given its line there and nowhere else.
##
## Vehicles are not in a save. Goods on board count as lying at the place they came from: `stock_for_save` adds them
## to that building's stock in the save, so after loading they lie on their pile again and the vehicle starts from
## its building. When a vehicle's building is moved or pulled down on the way, the goods go back to their pile at
## once (`Game.stock_put`), or into the stores when that pile is gone too.
##
## Look at it:  --check=moving   --moving=<scene> (ReviewMoving: pictures)   --moving=0 (none of it, for measuring)

## How each good may travel. back: on the back, with those who carry so (Cargo.BACK_WAY). sling: two with one pole, when
## there is more than one can carry and a second pair of hands. sledge: heavy enough to be worth the sledge's while between
## a pile and the stores (it takes over ANY good of a site that is "too far"). raft: floated.
## For the builders of the later chains: tin ore "bijih" and tin bundles want sledge and sling, bales of cloth the sling,
## fibre "serat" and cloth "kain" the back. Add the line; nothing else needs touching.
const RIDES := {
	"padi": {"back": true, "sledge": true},
	"kayu": {"sledge": true, "raft": true},
	"tarah": {"sling": true, "sledge": true},
	"arang": {"back": true, "sledge": true},
	"cili": {"back": true},
	"rempah": {"back": true},
}

const SLING_BATCHES := 4    # what two carry with one pole (each as much as alone)
const SLING_GAP := 0.6      # tiles between the two
const SLING_REACH := 2.4    # the second pair of hands is no farther from the pile than this
const SLING_WAIT := 3.0     # seconds the first waits for the second at most
const LANE_BATCHES := 4     # what a loaded sampan takes

static var off := false     # --moving=0: none of it (measuring before and after with one program)

var g: Game
var pairs: Array[Pair] = []
var slings := 0             # pairs that have set out (checks)
var _lane := {}             # building uid -> does its way to the stores cross a ferry lane?
var _sampans := {}

func _init(game: Game) -> void:
	g = game
	off = "--moving=0" in OS.get_cmdline_user_args()
	name = "Moving"

## In force? Never in a short run.
func on() -> bool:
	return g.run == null and not off

static func rides(r: String, how: String) -> bool:
	return RIDES.get(r, {}).get(how, false)

func clear() -> void:
	for p in pairs:
		_end_pair(p, true)
	pairs.clear()
	_lane.clear()
	slings = 0

## The ways through the kampung have changed (Game._refresh_routes).
func fresh() -> void:
	_lane.clear()

func tick(dt: float) -> void:
	if pairs.is_empty():
		return
	for k in range(pairs.size() - 1, -1, -1):
		if not _pair_tick(pairs[k], dt):
			pairs.remove_at(k)

# ---------- bigger loads ----------

## Does the way from this site to where its goods go cross a ferry lane?
func by_lane(b: Game.Bld) -> bool:
	if not on() or g.terrain.ferry.is_empty() or b == null or b.drop == null:
		return false
	if not _lane.has(b.uid):
		_lane[b.uid] = _crosses(g.door(b), g.door(b.drop))
	return _lane[b.uid]

func _crosses(a: Vector2, c: Vector2) -> bool:
	var ta := Vector2i(clampi(int(floor(a.x)), 0, Terrain.N - 1), clampi(int(floor(a.y)), 0, Terrain.N - 1))
	var tb := Vector2i(clampi(int(floor(c.x)), 0, Terrain.N - 1), clampi(int(floor(c.y)), 0, Terrain.N - 1))
	if ta == tb:
		return false
	var sa := g.grid.is_point_solid(ta)
	var sb := g.grid.is_point_solid(tb)
	if sa:
		g.grid.set_point_solid(ta, false)
	if sb:
		g.grid.set_point_solid(tb, false)
	var pts := g.grid.get_id_path(ta, tb)
	if sa:
		g.grid.set_point_solid(ta, true)
	if sb:
		g.grid.set_point_solid(tb, true)
	for t in pts:
		if g.terrain.ferry.get(t, 0) == 1:
			return true
	return false

## Batches in one proper load from this site (SiteStock.load_of): four where the load crosses the water in a sampan.
func batches(b: Game.Bld, usual: int) -> int:
	return maxi(usual, LANE_BATCHES) if by_lane(b) else usual

## The share of the usual carrying time a batch of this site costs its crew (Game.arrives, haul_eff): less where the
## loads are bigger, so that what the panel says of the site stays true.
func haul_share(b: Game.Bld) -> float:
	if not on():
		return 1.0
	if by_lane(b):
		return float(SiteStock.LOAD) / LANE_BATCHES
	return 1.0

## What a building's stock is in a save: with what is on board a vehicle that took it from there.
func stock_for_save(b: Game.Bld) -> Dictionary:
	return b.stock

# ---------- the loaded sampan ----------

## The sampan somebody with a load is poled across in: the plain one (Agents._ferry_item) with the goods in its bows.
func sampan(plain: String, u: Agents.Unit) -> String:
	if not on() or u.pack == "" or u.state != "haul":
		return plain
	var lk := u.pack.get_slice("/", 0)
	var id := "ferry_boat/" + lk
	if not _sampans.has(id):
		_sampans[id] = true
		Anim.register_item(id, ModelsMoving.sampan.bind(lk), "prop")
	return id

# ---------- two with one pole ----------

class Pair extends RefCounted:
	var lead: Agents.Unit
	var rear: Agents.Unit
	var node: MeshInstance3D
	var r := ""
	var n := 0.0
	var from: Game.Bld
	var stage := 0          # 0 the second comes over, 1 they lift, 2 on the way, 3 they set it down
	var t := 0.0
	var up := 0.0           # 0 the load on the ground .. 1 the pole on the shoulders
	var trail := PackedVector2Array()   # where the first has walked, newest last
	var spot := Vector2.ZERO            # where the second stands to lift

## Agents._take_load: a worker has just taken a load of `r` at their own site `b`. Where the good is carried by two and
## there is more than one can carry, a workmate who is free there takes the other end of the pole, and the two take
## as much as two would. Otherwise nothing changes.
func sling(u: Agents.Unit, b: Game.Bld, r: String) -> bool:
	if not on() or not rides(r, "sling") or u.state != "haul" or by_lane(b):
		return false
	var q := g.piles.unit(b)
	if q <= 0.0 or u.loot < SiteStock.LOAD * q - 0.01:
		return false   # one carries a smaller load as ever
	var mate := _mate(u, b)
	if mate == null:
		return false
	var room := 99999.0 if r == "emas" else maxf(g.cap - float(g.res[r]) - u.loot, 0.0)
	var more := minf(floorf(minf(g.stock_of(b, r), room) / q + 0.01), SLING_BATCHES - SiteStock.LOAD) * q
	if more > 0.0:
		u.loot += g.pickup(b, r, more)
	var p := Pair.new()
	p.lead = u
	p.rear = mate
	p.r = r
	p.n = u.loot
	p.from = b
	var dir := Vector2(0, 1)
	if u.pi < u.path.size():
		dir = (u.path[u.pi] - u.pos).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2(0, 1)
	p.spot = u.pos - dir * SLING_GAP
	p.trail = PackedVector2Array([p.spot, u.pos])
	u.pack = ""
	u.bear = "carry_pair"
	u.pause = 0.0
	Chars.set_cue(u.node, Vector3(1, 0, 0))
	g.agents._leave_place(mate)
	mate.beat = null
	mate.walking = false
	mate.lift = 0.0
	mate.state = "pair"
	mate.path = PackedVector2Array()
	mate.pi = 0
	mate.speed = D.WALK
	Chars.set_cue(mate.node, Vector3(1, 0, 0))
	if not Agents.HEADLESS:
		p.node = MeshInstance3D.new()
		p.node.mesh = ModelsMoving.sling(Cargo.look(r, b.id), Cargo.size_of(Cargo.look(r, b.id), u.loot * 0.5))
		p.node.visible = false
		add_child(p.node)
	pairs.append(p)
	slings += 1
	return true

## A workmate at the same site who has their hands free and stands near.
func _mate(u: Agents.Unit, b: Game.Bld) -> Agents.Unit:
	var best: Agents.Unit = null
	var bd := SLING_REACH
	for m in g.agents.folk:
		if m == u or m.work != b or m.state != "work" or m.director != null or m.led or m.ill > 0.0 or m.age != 1 or not m.node.visible:
			continue
		var d := m.pos.distance_to(u.pos)
		if d < bd:
			bd = d
			best = m
	return best

func pair_of(u: Agents.Unit) -> Pair:
	for p in pairs:
		if p.lead == u or p.rear == u:
			return p
	return null

## Agents._villager, for the one in front (state "haul", bearing "carry_pair"): true while they stand (waiting for
## the other, lifting); false once they walk, or when they are no pair after all.
func lead_step(u: Agents.Unit, dt: float) -> bool:
	var p := pair_of(u)
	if p == null or p.lead != u:
		u.pack = Cargo.pack(Cargo.look(u.cargo), 0, 2)   # (the other was called away: the load in the arms)
		u.bear = Cargo.bear(u.pack)
		return false
	match p.stage:
		0:
			u.anim = "idle"
			return true
		1:
			u.anim = "sling_up"
			return true
	return false

## Agents._villager, for the one behind (state "pair").
func rear_step(u: Agents.Unit, dt: float) -> void:
	var p := pair_of(u)
	if p == null or p.rear != u:
		u.state = "idle"
		u.timer = 0.3
		return
	var a := g.agents
	match p.stage:
		0:   # over to the other end of the pole
			var d := p.spot - u.pos
			var ln := d.length()
			var go := D.WALK * 1.25 * dt
			u.anim = "walk"
			if ln <= go:
				u.pos = p.spot
				u.vel = 0.0
			else:
				u.pos += d / ln * go
				u.vel = D.WALK * 1.25
				a._face(u, d, dt)
		1:
			u.anim = "sling_up"
			u.vel = 0.0
			a._face(u, p.lead.pos - u.pos, dt)
		2:   # behind the first, along the way the first has gone
			var was := u.pos
			u.pos = _behind(p)
			u.vel = p.lead.vel
			u.anim = "carry_pair"
			a._face(u, (p.lead.pos - u.pos) if u.pos.distance_squared_to(was) < 0.000001 else (u.pos - was) * 0.5 + (p.lead.pos - u.pos).normalized() * 0.02, dt)
		_:
			u.anim = "sling_down"
			u.vel = 0.0

## The point SLING_GAP behind the first along their trail.
func _behind(p: Pair) -> Vector2:
	var left := SLING_GAP
	var at := p.lead.pos
	for k in range(p.trail.size() - 1, -1, -1):
		var q := p.trail[k]
		var d := at.distance_to(q)
		if d >= left:
			return at.lerp(q, left / maxf(d, 0.0001))
		left -= d
		at = q
	return at

func _pair_tick(p: Pair, dt: float) -> bool:
	var a := g.agents
	var lead_ok := p.lead != null and a.folk.has(p.lead) and is_instance_valid(p.lead.node) and p.lead.director == null and not p.lead.led
	var rear_ok := p.rear != null and a.folk.has(p.rear) and is_instance_valid(p.rear.node) and p.rear.director == null and not p.rear.led and p.rear.state == "pair"
	p.t += dt
	if p.stage < 3 and (not lead_ok or not rear_ok or p.lead.state != "haul"):
		if lead_ok and p.lead.state == "haul":   # (the second was called away: the first goes on alone)
			_end_pair(p, true)
			return false
		p.stage = 3   # arrived, or dropped: it is set down
		p.t = 0.0
	match p.stage:
		0:
			if p.rear.pos.distance_to(p.spot) < 0.02 or p.t > SLING_WAIT:
				p.rear.pos = p.spot
				p.stage = 1
				p.t = 0.0
		1:
			p.up = smoothstep(0.15, 0.95, p.t / 0.6)
			if p.t >= 0.6:
				p.stage = 2
				p.up = 1.0
		2:
			if p.trail[p.trail.size() - 1].distance_to(p.lead.pos) > 0.04:
				p.trail.append(p.lead.pos)
				if p.trail.size() > 64:
					p.trail = p.trail.slice(32)
		_:
			p.up = 1.0 - smoothstep(0.0, 0.8, p.t / 0.45)
			if p.t >= 0.5:
				_end_pair(p, false)
				return false
	_show_pair(p)
	return true

func _end_pair(p: Pair, at_once: bool) -> void:
	if p.node != null and is_instance_valid(p.node):
		p.node.queue_free()
	p.node = null
	if p.rear != null and p.rear.state == "pair":
		p.rear.state = "idle"
		p.rear.timer = 0.0 if at_once else randf_range(0.3, 0.6)
		p.rear.anim = "idle"
	if p.lead != null and p.lead.bear == "carry_pair":
		p.lead.bear = "carry"
		if p.lead.state == "haul" and p.lead.loot > 0.0:   # the first goes on alone: the load in the arms
			p.lead.pack = Cargo.pack(Cargo.look(p.r), 0, 2)
			p.lead.bear = Cargo.bear(p.lead.pack)
	p.rear = null

## The pole from shoulder to shoulder, the load slung under its middle.
func _show_pair(p: Pair) -> void:
	if p.node == null:
		return
	var c := p.lead.node.transform * Vector3(-0.118, 0.338, 0.0)
	var a := p.rear.node.transform * Vector3(-0.118, 0.338, 0.0)
	if p.stage == 0:   # it lies where it will be lifted, the first standing at its head
		var back := p.spot - p.lead.pos
		a = c + Vector3(back.x, 0, back.y)
	var mid := (a + c) * 0.5
	var floor_y := minf(p.rear.node.position.y, p.lead.node.position.y) + ModelsMoving.SLING_DROP
	mid.y = lerpf(floor_y, mid.y, p.up)
	var d := c - a
	d.y *= p.up
	if d.length_squared() < 0.0001:
		d = Vector3(0, 0, 1)
	var z := d.normalized()
	var x := Vector3.UP.cross(z).normalized()
	var sway := 0.05 * sin(g.agents.clock * 5.2) * p.up if p.stage == 2 else 0.0
	p.node.transform = Transform3D(Basis(x, z.cross(x), z) * Basis(Vector3(0, 0, 1), sway), mid)
	p.node.visible = p.lead.node.visible and p.rear.node.visible
