class_name Agents
extends Node3D
## Everyone who moves: villagers at work, hunters, silat warriors, heroes, wild game, tigers, pirates and ships.

class Unit:
	var node: Node3D
	var kind := ""
	var role := ""            # villager, pendekar, hero, beast, tiger, lanun, kancil
	var animal := false
	var pos := Vector2.ZERO
	var path := PackedVector2Array()
	var pi := 0
	var speed := 1.25
	var state := "idle"
	var timer := 0.0
	var anim := "idle"
	var at := 0.0
	var work: Game.Bld
	var home: Game.Bld
	var hp := 30.0
	var hp_max := 30.0
	var atk := 6.0
	var cd := 0.0
	var foe: Unit
	var hero := ""
	var marked := false
	var dead := false
	var lift := 0.0
	var target_b: Game.Bld
	var loot := 0.0
	var hunters := 0
	var origin := Vector2.ZERO
	var repath := 0.0
	var variant := 0
	var slot := 0             # which work spot at the building is theirs
	var bout := 0
	var perch := 0.0          # height of the work spot (a jetty deck, a shop floor)
	var face := Vector2.ZERO  # which way to look while working
	var cargo := ""           # the kind of goods being carried
	var src: Game.Bld         # the site the load came from
	var dst: Game.Bld          # where the goods in hand (or about to be picked up) are going
	var want := 0.0            # amount to pick up at `src` while walking there (state "pickup")
	var tree := Vector2i(-1, -1)
	var mate: Unit            # whoever they stopped to chat with
	var tool := false

var g: Game
var folk: Array[Unit] = []       # villagers (workers, hunters, idlers)
var guards: Array[Unit] = []     # pendekar
var heroes: Array[Unit] = []
var beasts: Array[Unit] = []     # deer, junglefowl
var foes: Array[Unit] = []       # tiger, pirates
var kancil: Unit
var shots: Array = []            # projectiles
var ship_node: Node3D
var ship_state := ""
var ship_t := 0.0
var ship_from := Vector3.ZERO
var ship_to := Vector3.ZERO
var raid_boat: Node3D
var raid := {}
var rally_t := 0.0
var _beast_t := 2.0
var _shot_mesh: Mesh

const MAX_FOLK := 96
static var HEADLESS := DisplayServer.get_name() == "headless"
var _zz_t := 3.0
var off_hours := false   # true in the evening and at night: nobody is at work
var _cargo := {}

func _ready() -> void:
	var b := MB.new()
	b.cyl(0.008, 0.008, 0.5, 0, 0, -0.25, Color(0.55, 0.42, 0.28), MB.WOOD, 4, Vector3(PI * 0.5, 0, 0))
	b.cyl(0.0, 0.02, 0.08, 0, 0, 0.25, Color(0.82, 0.84, 0.88), MB.COL, 4, Vector3(PI * 0.5, 0, 0))
	_shot_mesh = b.build()

func has_foe() -> bool:
	return not foes.is_empty() or not raid.is_empty()

func clear_all() -> void:
	for l: Array in [folk, guards, heroes, beasts, foes]:
		for u: Unit in l:
			u.node.queue_free()
		l.clear()
	if kancil:
		kancil.node.queue_free()
		kancil = null
	if ship_node:
		ship_node.queue_free()
		ship_node = null
	if raid_boat:
		raid_boat.queue_free()
		raid_boat = null
	raid = {}
	ship_state = ""

# ---------- creation ----------

func _unit(kind: String, role: String, p: Vector2, variant := 0, animal := false) -> Unit:
	var u := Unit.new()
	u.kind = kind
	u.role = role
	u.animal = animal
	u.variant = variant
	u.pos = p
	u.at = randf() * 10.0
	u.node = Chars.make_animal(kind) if animal else Chars.make(kind, variant)
	add_child(u.node)
	_place(u)
	return u

func _reskin(u: Unit, kind: String) -> void:
	if u.kind == kind:
		return
	var rot := u.node.rotation.y
	var vis := u.node.visible
	u.node.queue_free()
	u.kind = kind
	u.tool = false
	u.node = Chars.make(kind, u.variant)
	u.node.rotation.y = rot
	u.node.visible = vis
	add_child(u.node)
	_place(u)

func _place(u: Unit) -> void:
	u.node.position = Vector3(u.pos.x, g.terrain.walk_y(u.pos.x, u.pos.y) + u.lift, u.pos.y)

## Match the walking population to the game state: jobs, homes, warriors and heroes.
## Every villager is one person with one job (or none) and one bed; they keep both for as long as they can.
func sync() -> void:
	var want := mini(maxi(0, g.pop - g.troops), MAX_FOLK)
	var ist := g.find("istana")
	var spawn := g.door(ist) if ist else Vector2(16, 14)
	while folk.size() < want:
		var u := _unit("petani" if folk.size() % 2 == 0 else "petani_f", "villager", spawn + Vector2(randf_range(-1, 1), randf_range(0, 1)), folk.size() % 3)
		folk.append(u)
	while folk.size() > want:
		# whoever leaves is someone without a job, and without a bed, if there is such a person
		var pick := folk.size() - 1
		var best := -1
		for k in folk.size():
			var sc := (2 if folk[k].work == null else 0) + (1 if folk[k].home == null else 0)
			if sc > best:
				best = sc
				pick = k
		var u := folk[pick]
		_drop_load(u)
		folk.remove_at(pick)
		u.node.queue_free()
	# jobs: workers stay where they are when possible; the nearest idle villager takes each open place
	var need := {}
	for b in g.blds:
		if b.workers > 0:
			need[b] = b.workers
	var idle: Array[Unit] = []
	for u in folk:
		if u.work != null and int(need.get(u.work, 0)) > 0:
			need[u.work] = int(need[u.work]) - 1
		else:
			if u.work != null:
				_quit(u)
			idle.append(u)
	for b: Game.Bld in need:
		var c := Vector2(b.i + b.w() * 0.5, b.j + b.d() * 0.5)
		for k in int(need[b]):
			if idle.is_empty():
				break
			var pick := 0
			for q in idle.size():
				if idle[q].pos.distance_squared_to(c) < idle[pick].pos.distance_squared_to(c):
					pick = q
			var u: Unit = idle[pick]
			idle.remove_at(pick)
			u.work = b
			u.mate = null
			if u.state != "sleep" and u.state != "home":
				u.state = "idle"
				u.timer = 0.0
			var job: String = D.B[b.id].get("job", "petani")
			if job == "nyonya" and u.variant == 1:
				job = "baba"
			_reskin(u, job)
	for u in idle:
		_reskin(u, "petani" if u.variant != 1 else "petani_f")
	var taken := {}
	for u in folk:
		if u.work != null:
			u.slot = int(taken.get(u.work, 0))
			taken[u.work] = u.slot + 1
	# homes: residents keep their bed; newcomers and the evicted take the free ones; the rest are homeless
	var free := {}
	for b in g.blds:
		if b.res > 0:
			free[b] = b.res
	var roofless: Array[Unit] = []
	for u in folk:
		if u.home != null and int(free.get(u.home, 0)) > 0:
			free[u.home] = int(free[u.home]) - 1
		else:
			if u.home != null:
				u.home = null
				_rouse(u)
			roofless.append(u)
	for b: Game.Bld in free:
		for k in int(free[b]):
			if roofless.is_empty():
				break
			var u: Unit = roofless.pop_back()
			u.home = b
			_rouse(u)
	# warriors
	var gel := g.find("gelanggang")
	while guards.size() < g.troops and gel != null:
		var u := _unit("pendekar", "pendekar", g.door(gel), guards.size() % 3)
		u.work = gel
		u.speed = 2.3
		guards.append(u)
	while guards.size() > g.troops:
		var u: Unit = guards.pop_back()
		u.node.queue_free()
	for u in guards:
		u.work = gel
		u.hp_max = 55.0 * (1.0 + g.hero_bonus("laksamana"))
		u.atk = 7.0 * (1.0 + g.hero_bonus("awang"))
		u.hp = minf(u.hp_max, maxf(u.hp, u.hp_max * 0.5))
	# heroes
	for h: String in D.HERO_ORDER:
		if g.hero_lvl(h) <= 0:
			continue
		var have: Unit = null
		for u in heroes:
			if u.hero == h:
				have = u
		if have == null:
			have = _unit(D.HEROES[h]["kind"], "hero", spawn + Vector2(randf_range(-1, 1), randf_range(0, 1)))
			have.hero = h
			have.speed = 2.3 if h in ["awang", "laksamana", "jaafar"] else 1.2
			heroes.append(have)
		var lv := g.hero_lvl(h)
		have.hp_max = 80.0 + lv * 12.0
		have.hp = have.hp_max
		have.atk = 9.0 + lv * 1.5
		have.work = g.find({"timah": "sawah", "jaafar": "pemburu", "awang": "gelanggang", "meilan": "kedai", "nakhoda": "pelabuhan", "laksamana": "istana"}[h])
		if have.work == null:
			have.work = ist

# ---------- movement ----------

func _tile(p: Vector2) -> Vector2i:
	return Vector2i(clampi(int(floor(p.x)), 0, Terrain.N - 1), clampi(int(floor(p.y)), 0, Terrain.N - 1))

func go(u: Unit, dest: Vector2) -> void:
	var a := _tile(u.pos)
	var b := _tile(dest)
	u.path = PackedVector2Array()
	u.pi = 0
	if a != b and not g.grid.is_point_solid(b):
		var was := g.grid.is_point_solid(a)
		if was:
			g.grid.set_point_solid(a, false)
		var pts := g.grid.get_point_path(a, b)
		if was:
			g.grid.set_point_solid(a, true)
		for k in range(1, pts.size() - 1):
			u.path.append(pts[k] + Vector2(randf_range(-0.12, 0.12), randf_range(-0.12, 0.12)))
	u.path.append(dest)

## Advance along the path; true once the destination is reached.
func step(u: Unit, dt: float) -> bool:
	if u.pi >= u.path.size():
		return true
	var tgt := u.path[u.pi]
	var d := tgt - u.pos
	var dist := d.length()
	var mv := u.speed * dt
	if not u.animal and u.role != "lanun":
		mv *= g.speed_at(u.pos)   # people walk faster on a path
	if dist <= mv:
		u.pos = tgt
		u.pi += 1
	else:
		u.pos += d / dist * mv
		_face(u, d, dt)
	return u.pi >= u.path.size()

func _face(u: Unit, d: Vector2, dt: float) -> void:
	if d.length_squared() < 0.0001:
		return
	u.node.rotation.y = lerp_angle(u.node.rotation.y, atan2(d.x, d.y), minf(1.0, dt * 10.0))

func _rand_in(b: Game.Bld, m := 0.5) -> Vector2:
	return Vector2(b.i + randf_range(m, b.w() - m), b.j + randf_range(m, b.d() - m))

func _jungle_near(p: Vector2, r: int) -> Vector2:
	for k in 30:
		var t := _tile(p) + Vector2i(randi_range(-r, r), randi_range(-r, r))
		if g.terrain.tile(t.x, t.y) == Terrain.JUNGLE and not g.occ.has(t) and not g.is_cleared(t.x, t.y):
			return Vector2(t.x + 0.5, t.y + 0.5)
	return p

func _nearest_jungle(p: Vector2) -> Vector2:
	var best := Vector2(p.x, 4.5)
	var bd := 999.0
	for jj in Terrain.N:
		for ii in Terrain.N:
			if g.terrain.tile(ii, jj) == Terrain.JUNGLE and g.terrain.walkable(ii, jj):
				var q := Vector2(ii + 0.5, jj + 0.5)
				var d := q.distance_to(p) + randf() * 2.5
				if d < bd and g.terrain.wood_ok(ii, jj):
					bd = d
					best = q
	return best

# ---------- per-frame ----------

## One step of everyone who moves; called by Game right after its own step, so both always see the same time.
func tick(dt: float) -> void:
	var night := g.sky.is_night()        # for heroes, guards and beasts
	var ph := g.phase()                  # the villagers' own day: work, evening, sleep
	var asleep := ph == "sleep"
	off_hours = ph != "work"
	rally_t -= dt
	for b in g.blds:
		b.active = 0   # counted afresh below: who is at their post this frame
	_zz(dt, asleep)
	for u in folk:
		if asleep and u.state == "sleep" and u.home != null:
			continue   # indoors and asleep
		_villager(u, dt, asleep)
		_animate(u, dt)
	for u in heroes:
		_hero(u, dt, night)
		_animate(u, dt)
	for u in guards:
		_guard(u, dt)
		_animate(u, dt)
	_beasts(dt)
	_foes(dt)
	_towers(dt)
	_shots(dt)
	_ship(dt)
	if kancil:
		_kancil(dt)

func _animate(u: Unit, dt: float) -> void:
	u.at += dt
	if u.animal:
		var moving := 0.0
		if u.pi < u.path.size() and not u.dead:
			moving = u.speed
		Chars.pose_animal(u.node, moving, u.at)
	elif not HEADLESS and u.node.visible:
		Chars.pose(u.node, u.anim, u.at)
		_dress(u)
	_place(u)

## What is in the villager's hands: the goods being carried, or a parang while felling trees.
func _dress(u: Unit) -> void:
	if u.role != "villager":
		return
	Chars.set_item(u.node, "both", _cargo_item(u.cargo) if u.anim == "carry" and u.cargo != "" else "")
	Chars.set_item(u.node, "r", "parang" if u.state == "chop" else "")

## The name the animation system knows a load of goods by (registered the first time it is carried).
func _cargo_item(r: String) -> String:
	match r:
		"kayu": return "load_wood"
		"daging": return "load_meat"
		"padi": return "load_padi"
	var id := "cargo_" + r
	if not _cargo.has(id):
		_cargo[id] = true
		Anim.register_item(id, _cargo_mesh.bind(r), "both")
	return id

func _cargo_mesh(r: String) -> ArrayMesh:
	if _cargo.has(r):
		return _cargo[r]
	var m: ArrayMesh
	match r:
		"kayu": m = Chars.item_mesh("load_wood")
		"daging": m = Chars.item_mesh("load_meat")
		"padi": m = Chars.item_mesh("load_padi")
		_:
			var b := MB.new()
			if r == "timah":   # a tray of tin ingots
				b.box(0.2, 0.014, 0.14, 0, -0.02, 0, Color(0.5, 0.36, 0.24), MB.WOOD)
				for k in 5:
					b.box(0.052, 0.03, 0.105, -0.062 + (k % 3) * 0.062 + (0.03 if k >= 3 else 0.0), 0.0 + (0.032 if k >= 3 else 0.0), 0, Color(0.74, 0.77, 0.82), MB.GOLD)
			else:   # a basket: fish, spices or coin
				var cane := Color(0.78, 0.62, 0.38)
				b.lathe(PackedVector2Array([Vector2(0.06, -0.04), Vector2(0.092, -0.015), Vector2(0.105, 0.012), Vector2(0.096, 0.012)]), 0, 0, 0, cane, MB.WEAVE, 12)
				b.torus(0.102, 0.007, 0, 0.012, 0, cane.darkened(0.25), MB.COL, 11, 3)
				var fill: Color = {"ikan": Color(0.66, 0.76, 0.86), "rempah": Color(0.72, 0.2, 0.12), "emas": Color(0.98, 0.8, 0.25)}.get(r, Color(0.9, 0.8, 0.5))
				b.sph(0.09, 0, 0.012, 0, fill, MB.GOLD if r == "emas" else MB.COL, Vector3(1, 0.5, 1), 9, 4)
				if r == "ikan":
					for k in 3:
						b.sph(0.045, -0.04 + k * 0.04, 0.05, 0.02 - k * 0.02, Color(0.8, 0.86, 0.92), MB.COL, Vector3(1.6, 0.5, 0.6), 7, 4)
			m = b.build()
	_cargo[r] = m
	return m

# ---------- villagers: work by day, home at night ----------

func _villager(u: Unit, dt: float, night: bool) -> void:
	u.timer -= dt
	var b := u.work
	# whoever is carrying goods finishes the delivery first, even at dusk
	if u.state == "haul":
		u.anim = "carry"
		if step(u, dt):
			_unload(u)
		return
	# on the way to collect goods for a carrying job (see job())
	if u.state == "pickup":
		u.anim = "walk"
		if night or u.src == null or u.dst == null or not g.blds.has(u.src) or not g.blds.has(u.dst):
			_unload(u)   # nothing in hand yet: the job is simply dropped
		elif step(u, dt):
			var got := g.pickup(u.src, u.cargo, u.want)
			if got > 0.0:
				_carry(u, u.src, u.cargo, got, u.dst)
			else:
				_unload(u)
		return
	if b != null and b.id == "pemburu" and (not off_hours or u.state == "fetch" or u.state == "bring"):
		u.node.visible = true
		_hunter(u, dt, b)
		return
	if night:
		if u.state != "home" and u.state != "sleep":
			u.state = "home"
			u.lift = 0.0
			u.speed = D.WALK
			u.mate = null
			go(u, _bed(u))
		if u.state == "home":
			u.anim = "walk"
			if step(u, dt):
				u.state = "sleep"
				u.node.visible = u.home == null   # the homeless sleep in the open by the palace
		else:
			u.anim = "sit"
		return
	if u.state == "sleep" or u.state == "home":
		u.node.visible = true
		u.state = "idle"
		u.timer = randf_range(0.0, 3.0)
	if b == null:
		_idler(u, dt)
	elif off_hours:
		_leisure(u, dt)
	elif D.B[b.id].get("fell", false):
		_woodcutter(u, dt, b)
	else:
		_worker(u, dt, b)

## Evening: work is over and it is not yet bedtime (D.WORK_END .. D.SLEEP_AT). For now everyone strolls, chats and
## rests around the kampung like the idle do — this is the place to send them to a warung or the night bazaar.
func _leisure(u: Unit, dt: float) -> void:
	if not (u.state in ["idle", "stroll", "chat", "rest"]):
		u.state = "idle"
		u.timer = randf_range(0.0, 2.5)
		u.lift = 0.0
		u.speed = D.WALK
		u.foe = null
		u.mate = null
	_idler(u, dt)

## Where a villager spends the night: the door of their house, or a spot before the palace.
func _bed(u: Unit) -> Vector2:
	if u.home != null:
		return g.door(u.home)
	var ist := g.find("istana")
	var p := g.door(ist) if ist != null else u.pos
	return p + Vector2(randf_range(-1.6, 1.6), randf_range(0.2, 1.0))

## Wake someone whose bed has changed in the middle of the night so that they walk to the new one.
func _rouse(u: Unit) -> void:
	if u.state == "sleep" or u.state == "home":
		u.state = "idle"
		u.timer = 0.0
		u.node.visible = true

## Leaving a job: anything in their arms goes straight into storage.
func _quit(u: Unit) -> void:
	_drop_load(u)
	u.work = null
	u.foe = null
	u.speed = D.WALK
	u.lift = 0.0
	if u.state != "sleep" and u.state != "home":
		u.state = "idle"
		u.timer = 0.0

func _drop_load(u: Unit) -> void:
	if u.loot > 0.0:
		var r := u.cargo if u.cargo != "" else "daging"
		g.dropoff(u.src if u.src != null and g.blds.has(u.src) else null, u.dst, r, u.loot, Vector3(u.pos.x, 1.0, u.pos.y))
	u.loot = 0.0
	u.want = 0.0
	u.cargo = ""
	u.src = null
	u.dst = null

func _unload(u: Unit) -> void:
	_drop_load(u)
	u.state = "idle"
	u.timer = randf_range(0.2, 0.8)

## Pick up a finished batch from the site's stock and set off for the drop-off. False if there is nothing to take
## or the stores have no room for it.
func _take_load(u: Unit, b: Game.Bld) -> bool:
	var q := g.batch(b)
	if q <= 0.0 or g.stock_of(b) < q - 0.01:
		return false
	var r := g.out_res(b)
	if r != "emas" and float(g.res[r]) >= g.cap - 0.5:
		return false
	var drop := b.drop if b.drop != null and g.blds.has(b.drop) else g.drop_for(u.pos, r)
	if drop == null:
		return false
	return job(u, b, drop, r, q, true)

## A carrying job, the same for every kind of trip: take `n` of resource `r` at building `from` and bring it to
## building `to`. `from` and `to` may be any building: a store (palace, granary) stands for the town's stores, any
## other building for its own stock. With `at_hand` the villager is already standing at `from` and loads at once;
## otherwise they first walk to its door (state "pickup"), then carry (state "haul"). False if there is nothing to take.
func job(u: Unit, from: Game.Bld, to: Game.Bld, r: String, n: float, at_hand := false) -> bool:
	if from == null or to == null or n <= 0.0:
		return false
	if at_hand:
		var got := g.pickup(from, r, n)
		if got <= 0.0:
			return false
		_carry(u, from, r, got, to)
		return true
	u.src = from
	u.dst = to
	u.cargo = r
	u.want = n
	u.loot = 0.0
	u.state = "pickup"
	u.lift = 0.0
	u.speed = D.WALK
	go(u, g.door(from) + Vector2(randf_range(-0.2, 0.2), randf_range(0.0, 0.2)))
	return true

## Goods in the arms, on the way to a building's door.
func _carry(u: Unit, from: Game.Bld, r: String, n: float, drop: Game.Bld) -> void:
	u.loot = n
	u.cargo = r
	u.src = from
	u.dst = drop
	u.state = "haul"
	u.lift = 0.0
	u.speed = D.WALK
	go(u, g.door(drop) + Vector2(randf_range(-0.25, 0.25), randf_range(-0.1, 0.2)))

func _worker(u: Unit, dt: float, b: Game.Bld) -> void:
	match u.state:
		"idle":
			u.anim = "idle"
			if u.timer <= 0.0:
				u.state = "to_work"
				u.lift = 0.0
				go(u, g.door(b))
		"to_work":
			u.anim = "walk"
			if step(u, dt):
				_begin_work(u)
		"work_walk":
			u.anim = "walk"
			if step(u, dt):
				u.state = "work"
				u.lift = u.perch
				u.timer = randf_range(5.0, 9.0)
		"work":
			b.active += 1
			if _take_load(u, b):
				return
			if u.face != Vector2.ZERO:
				_face(u, u.face, dt)
			if b.idle_reason != "":
				u.anim = "idle"   # at their post with nothing to do (no ingredients, or no room for more goods)
			else:
				match b.id:
					"sawah": u.anim = "harvest" if b.prog > 0.72 else "work"
					"jeti": u.anim = "fish"
					"kebun", "kandang": u.anim = "harvest"
					"kedai": u.anim = "idle"
					_: u.anim = "work"
			if u.timer <= 0.0 and b.id != "jeti" and b.id != "kedai":
				_begin_work(u)
		_:
			u.state = "idle"
			u.timer = 0.0

## Work spots, in the building's own frame (x toward +x, z toward the front), one per worker place.
const SPOTS := {
	"sawah": [Vector2(0.8, 0.85), Vector2(2.2, 1.4), Vector2(1.4, 2.25), Vector2(2.25, 2.35)],
	"kebun": [Vector2(0.55, 0.55), Vector2(1.45, 1.05), Vector2(2.0, 1.55), Vector2(0.9, 1.55)],
	"kandang": [Vector2(1.0, 1.45), Vector2(1.5, 1.0), Vector2(0.62, 1.3)],
	"jeti": [Vector2(1.0, 2.7), Vector2(1.2, 2.15), Vector2(0.8, 1.65), Vector2(1.2, 1.3)],
	"kedai": [Vector2(1.42, 0.75), Vector2(1.42, 2.0), Vector2(1.42, 1.4), Vector2(1.42, 2.45)],
	"balak": [Vector2(0.6, 1.95), Vector2(1.25, 1.55), Vector2(0.4, 1.05), Vector2(1.0, 1.85)],
	"lombong": [Vector2(0.55, 1.75), Vector2(1.5, 1.75), Vector2(1.0, 1.45), Vector2(1.8, 1.3)],
}
const SPOT_FACE := {
	"kebun": [Vector2(0, -1)],
	"jeti": [Vector2(0, 1), Vector2(1, 0), Vector2(-1, 0), Vector2(1, 0)],
	"kedai": [Vector2(1, 0)],
	"lombong": [Vector2(0, -1)],
}
const SPOT_JITTER := {"sawah": 0.3, "kebun": 0.22, "kandang": 0.12, "lombong": 0.1, "balak": 0.08}
const SPOT_LIFT := {"jeti": 0.26, "kedai": 0.08}

func _begin_work(u: Unit) -> void:
	var b := u.work
	if b == null:
		u.state = "idle"
		return
	u.bout += 1
	var half := Vector2(b.w() * 0.5, b.d() * 0.5)
	var p := Vector2(half.x, b.d() + 0.3)
	u.face = Vector2.ZERO
	if SPOTS.has(b.id):
		var l: Array = SPOTS[b.id]
		p = l[u.slot % l.size()]
		var jit: float = SPOT_JITTER.get(b.id, 0.0)
		p += Vector2(randf_range(-jit, jit), randf_range(-jit, jit) if b.id != "kebun" else 0.0)
		if SPOT_FACE.has(b.id):
			var f: Array = SPOT_FACE[b.id]
			u.face = f[u.slot % f.size()]
	u.perch = SPOT_LIFT.get(b.id, 0.0)
	# buildings on the water are turned to face it
	var o := p - half
	var cs := cos(b.rot)
	var sn := sin(b.rot)
	var spot := Vector2(b.i, b.j) + half + Vector2(o.x * cs + o.y * sn, -o.x * sn + o.y * cs)
	u.face = Vector2(u.face.x * cs + u.face.y * sn, -u.face.x * sn + u.face.y * cs)
	u.state = "work_walk"
	u.path = PackedVector2Array([spot])
	u.pi = 0

## Woodcutters: walk to the nearest trees at the jungle's edge, cut a load, carry it to storage, come back.
func _woodcutter(u: Unit, dt: float, b: Game.Bld) -> void:
	match u.state:
		"idle":
			u.anim = "idle"
			if u.timer <= 0.0:
				var t := g.find_tree(b)
				var st := g.tree_stand(t, u.slot) if t.x >= 0 else Vector2i(-1, -1)
				if st.x < 0:
					u.state = "to_work"   # nothing to fell within reach: wait in the yard
					go(u, g.door(b))
				else:
					u.tree = t
					var from := Vector2(st.x + 0.5, st.y + 0.5)
					var to := Vector2(t.x + 0.5, t.y + 0.5)
					var side := Vector2(to.y - from.y, from.x - to.x)
					u.state = "to_tree"
					go(u, from + (to - from) * 0.3 + side * ((u.slot % 3) - 1) * 0.28)
		"to_tree":
			u.anim = "walk"
			if step(u, dt):
				if g.is_tree(u.tree.x, u.tree.y):
					u.state = "chop"
					u.timer = D.CHOP_TIME * (2.0 if g.hungry else 1.0)
					u.cd = 0.4
				else:
					u.state = "idle"   # a workmate brought it down first
					u.timer = 0.2
		"chop":
			b.active += 1
			u.anim = "work"
			_face(u, Vector2(u.tree.x + 0.5, u.tree.y + 0.5) - u.pos, dt)
			u.cd -= dt
			if u.cd <= 0.0:
				u.cd = 1.15
				g.sound.emit("chop", Vector3(u.pos.x, 0.5, u.pos.y))
			if not g.is_tree(u.tree.x, u.tree.y):
				u.state = "idle"
				u.timer = 0.2
			elif u.timer <= 0.0:
				var r := g.out_res(b)
				var n := g.batch(b)
				g.chop(u.tree)
				_carry(u, b, r, n, g.drop_for(u.pos, r))
		"to_work":
			u.anim = "walk"
			if step(u, dt):
				_begin_work(u)
		"work_walk":
			u.anim = "walk"
			if step(u, dt):
				u.state = "yard"
				u.timer = randf_range(5.0, 8.0)
		"yard":
			u.anim = "sit" if u.slot % 2 == 1 else "idle"
			if u.timer <= 0.0:
				u.state = "idle"
				u.timer = 0.0
				if g.find_tree(b).x < 0:
					u.state = "yard"
					u.timer = randf_range(5.0, 8.0)
		_:
			u.state = "idle"
			u.timer = 0.0

## Villagers without a job stroll about the kampung, rest, or stop to chat with one another.
func _idler(u: Unit, dt: float) -> void:
	match u.state:
		"idle":
			u.anim = "idle"
			if u.timer <= 0.0:
				var r := randf()
				var m: Unit = _chat_mate(u) if r < 0.3 else null
				if m != null:
					u.mate = m
					u.state = "stroll"
					var d := (u.pos - m.pos).normalized() if u.pos.distance_to(m.pos) > 0.1 else Vector2(1, 0)
					go(u, m.pos + d * 0.5)
				elif r > 0.82:
					u.state = "rest"
					u.timer = randf_range(6.0, 12.0)
				else:
					u.mate = null
					u.state = "stroll"
					var places: Array[Game.Bld] = []
					for b in g.blds:
						if b.id in ["istana", "rumah", "taman", "perigi", "pelita", "kelapa", "gudang", "kedai"]:
							places.append(b)
					var b: Game.Bld = places[randi() % places.size()] if not places.is_empty() else g.blds[randi() % g.blds.size()]
					go(u, g.door(b) + Vector2(randf_range(-0.7, 0.7), randf_range(-0.3, 0.7)))
		"stroll":
			u.anim = "walk"
			if step(u, dt):
				var m := u.mate
				if m != null and folk.has(m) and (m.work == null or off_hours) and m.pos.distance_to(u.pos) < 1.3 and m.state in ["idle", "rest", "chat"]:
					u.state = "chat"
					u.timer = randf_range(5.0, 9.0)
					m.state = "chat"
					m.mate = u
					m.timer = u.timer
				else:
					u.mate = null
					u.state = "idle"
					u.timer = randf_range(2.0, 6.0)
		"chat":
			var m := u.mate
			u.anim = "cheer" if int(u.at * 0.35 + u.variant) % 5 == 0 else "idle"
			if m == null or not folk.has(m) or m.state != "chat" or u.timer <= 0.0:
				u.mate = null
				u.state = "idle"
				u.timer = randf_range(1.0, 4.0)
			else:
				_face(u, m.pos - u.pos, dt)
		"rest":
			u.anim = "sit"
			if u.timer <= 0.0:
				u.state = "idle"
				u.timer = randf_range(0.5, 2.0)
		_:
			u.state = "idle"
			u.timer = randf_range(0.0, 2.0)

func _chat_mate(u: Unit) -> Unit:
	var best: Unit = null
	var bd := 7.0
	for m in folk:
		if m != u and (m.work == null or off_hours) and (m.state == "idle" or m.state == "rest") and m.node.visible:
			var d := m.pos.distance_to(u.pos)
			if d < bd:
				bd = d
				best = m
	return best

## A little "z z" now and then over the houses where people are asleep.
func _zz(dt: float, night: bool) -> void:
	if not night:
		return
	_zz_t -= dt
	if _zz_t > 0.0:
		return
	_zz_t = randf_range(1.4, 2.8)
	var asleep: Array[Unit] = []
	for u in folk:
		if u.state == "sleep":
			asleep.append(u)
	if asleep.is_empty():
		return
	var u: Unit = asleep[randi() % asleep.size()]
	var p := u.home.center() + Vector3(randf_range(-0.4, 0.4), 1.5, 0.3) if u.home != null else Vector3(u.pos.x, 0.7, u.pos.y)
	g.floater.emit(p, "z z", "zz")

## Trees have grown back on these tiles: nobody may be left standing inside them.
func unstick(tiles: Array[Vector2i]) -> void:
	for l: Array in [folk, heroes, guards]:
		for u: Unit in l:
			var t := _tile(u.pos)
			if not tiles.has(t) or not g.grid.is_point_solid(t):
				continue
			var best := t
			var bd := 999.0
			for dj in range(-4, 5):
				for di in range(-4, 5):
					var n := t + Vector2i(di, dj)
					if n.x < 0 or n.y < 0 or n.x >= Terrain.N or n.y >= Terrain.N or g.grid.is_point_solid(n):
						continue
					var d := Vector2(di, dj).length()
					if d < bd:
						bd = d
						best = n
			u.pos = Vector2(best.x + 0.5, best.y + 0.5)
			u.path = PackedVector2Array()
			u.pi = 0

# ---------- hunting ----------

func _pick_prey(u: Unit) -> Unit:
	var best: Unit = null
	var bd := 999.0
	for a in beasts:
		if a.dead and a.foe != null and a.foe != u:
			continue
		var d := a.pos.distance_to(u.pos) - (30.0 if a.marked else 0.0) + a.hunters * 6.0
		if d < bd:
			bd = d
			best = a
	return best

func _hunter(u: Unit, dt: float, lodge: Game.Bld) -> void:
	u.cd -= dt
	match u.state:
		"hunt":
			var a := u.foe
			if a == null or not is_instance_valid(a.node) or not beasts.has(a):
				u.foe = null
				u.state = "idle"
				u.timer = 1.0
				return
			if a.dead:
				u.state = "fetch"
				a.foe = u
				go(u, a.pos)
				return
			var dist := a.pos.distance_to(u.pos)
			if dist < 2.6:
				u.anim = "throw" if u.cd < 0.5 else "idle"
				_face(u, a.pos - u.pos, dt)
				if u.cd <= 0.0:
					u.cd = 1.5
					var dmg := (9.0 + 3.0 * lodge.lvl) * (1.5 if a.marked else 1.0) * (1.6 if u.role == "hero" else 1.0)
					_shoot(u.pos, a, dmg, u)
			else:
				u.anim = "run"
				u.repath -= dt
				if u.repath <= 0.0 or u.pi >= u.path.size():
					u.repath = 0.9
					go(u, a.pos)
				u.speed = 2.3
				step(u, dt)
		"fetch":
			u.anim = "run"
			if step(u, dt):
				var a := u.foe
				if a != null and beasts.has(a):
					u.loot = (14.0 if a.kind == "rusa" else 5.0) * D.per_worker("pemburu", lodge.lvl) * (1.0 + g.hero_bonus("jaafar")) * g.bonus(lodge)
					beasts.erase(a)
					a.node.queue_free()
				u.foe = null
				u.state = "bring"
				u.speed = 1.3
				u.cargo = "daging"
				u.src = lodge
				go(u, g.door(g.drop_for(u.pos, "daging")))   # the meat goes to the palace or the nearest granary
		"bring":
			u.anim = "carry"
			if step(u, dt):
				if u.loot > 0.0:
					g.stats["hunts"] = int(g.stats["hunts"]) + 1
					g.deliver(lodge, "daging", u.loot, Vector3(u.pos.x, 1.0, u.pos.y))
				u.loot = 0.0
				u.cargo = ""
				u.state = "idle"
				u.timer = randf_range(2.0, 5.0)
		"idle", "wait":
			u.anim = "idle"
			if u.timer <= 0.0:
				var a := _pick_prey(u)
				if a != null:
					u.foe = a
					a.hunters += 1
					u.state = "hunt"
					u.repath = 0.0
				else:
					u.state = "to_lodge"
					go(u, g.door(lodge) + Vector2(randf_range(-0.6, 0.6), randf_range(0, 0.6)))
		_:
			u.anim = "walk"
			u.speed = 1.3
			if step(u, dt):
				u.state = "idle"
				u.timer = randf_range(2.0, 4.0)

func _shoot(from: Vector2, target: Unit, dmg: float, by: Unit) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _shot_mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	shots.append({"node": mi, "from": Vector3(from.x, 0.45, from.y), "to": target, "t": 0.0, "dmg": dmg, "by": by, "dur": maxf(0.25, from.distance_to(target.pos) / 9.0)})

func _shots(dt: float) -> void:
	for s: Dictionary in shots.duplicate():
		var tgt: Unit = s["to"]
		if not is_instance_valid(tgt.node):
			(s["node"] as Node3D).queue_free()
			shots.erase(s)
			continue
		s["t"] = float(s["t"]) + dt / float(s["dur"])
		var t: float = s["t"]
		var a: Vector3 = s["from"]
		var b := Vector3(tgt.pos.x, 0.3, tgt.pos.y)
		var p := a.lerp(b, minf(t, 1.0))
		p.y += sin(minf(t, 1.0) * PI) * 0.6
		var n: Node3D = s["node"]
		var prev := n.position
		n.position = p
		if (p - prev).length() > 0.001:
			n.look_at(p + (p - prev), Vector3.UP)
			n.rotate_object_local(Vector3.UP, PI)
		if t >= 1.0:
			n.queue_free()
			shots.erase(s)
			hurt(tgt, float(s["dmg"]), s["by"])

func hurt(u: Unit, dmg: float, by: Unit) -> void:
	if u.dead:
		return
	u.hp -= dmg
	g.floater.emit(Vector3(u.pos.x, 0.9, u.pos.y), "-%d" % int(dmg), "hit")
	if u.role == "beast":
		u.state = "flee"
		u.timer = 2.4
		u.speed = 2.7
		var away := (u.pos - by.pos).normalized() if by != null else Vector2(0, -1)
		go(u, _jungle_near(u.pos + away * 3.0, 2))
	if u.hp <= 0.0:
		_die(u)

func _die(u: Unit) -> void:
	u.dead = true
	u.path = PackedVector2Array()
	match u.role:
		"beast":
			u.node.rotation.z = PI * 0.5
			u.timer = 45.0
		"tiger":
			var gold := 40 + 20 * g.istana_lvl()
			g.add("emas", gold, Vector3(u.pos.x, 1.0, u.pos.y))
			g.stats["tigers"] = int(g.stats["tigers"]) + 1
			g.toast.emit(L.t("tiger_dead", [gold]), 2)
			foes.erase(u)
			_vanish(u)
			_all_clear()
		"lanun":
			raid["killed"] = int(raid.get("killed", 0)) + 1
			foes.erase(u)
			_vanish(u)
			_raid_check()
		"pendekar", "hero":
			# knocked out: recover at the arena
			u.dead = false
			u.state = "recover"
			u.timer = 25.0
			u.hp = u.hp_max * 0.3
			u.foe = null
			if u.work != null:
				go(u, g.door(u.work))

func _vanish(u: Unit) -> void:
	var n := u.node
	var tw := create_tween()
	tw.tween_property(n, "scale", Vector3(0.01, 0.01, 0.01), 0.5)
	tw.tween_callback(n.queue_free)

func _all_clear() -> void:
	if foes.is_empty() and raid.is_empty():
		g.alert.emit(false)

# ---------- wild animals ----------

func _beasts(dt: float) -> void:
	_beast_t -= dt
	var lodges := g.count("pemburu")
	var want := 4 + 2 * lodges
	if _beast_t <= 0.0 and beasts.size() < mini(want, 12):
		_beast_t = 7.0
		var p := _jungle_near(Vector2(randf_range(2, 30), randf_range(1, 26)), 3)
		if g.terrain.tile(int(p.x), int(p.y)) == Terrain.JUNGLE:
			var kind := "rusa" if randf() < 0.65 else "ayam"
			var u := _unit(kind, "beast", p, 0, true)
			u.hp = 30.0 if kind == "rusa" else 9.0
			u.hp_max = u.hp
			u.node.scale = Vector3.ONE * 1.15
			beasts.append(u)
	for u: Unit in beasts.duplicate():
		u.timer -= dt
		if u.dead:
			if u.timer <= 0.0 and u.foe == null:
				beasts.erase(u)
				u.node.queue_free()
			continue
		match u.state:
			"flee":
				step(u, dt)
				if u.timer <= 0.0:
					u.state = "idle"
					u.speed = 0.8
					u.timer = randf_range(1.0, 3.0)
			"roam":
				if step(u, dt):
					u.state = "idle"
					u.timer = randf_range(2.0, 6.0)
			_:
				if u.timer <= 0.0:
					u.state = "roam"
					u.speed = 0.7
					go(u, _jungle_near(u.pos, 3))
		_animate(u, dt)

func mark(u: Unit) -> void:
	u.marked = true

# ---------- tiger and pirates ----------

func spawn_tiger() -> void:
	var p := g.terrain.wild_edge(12.0, 28.0, 4.5)
	var u := _unit("harimau", "tiger", p, 0, true)
	u.hp = 70.0 + 30.0 * g.istana_lvl()
	u.hp_max = u.hp
	u.atk = 8.0 + 2.0 * g.istana_lvl()
	u.speed = 1.5
	u.origin = p
	u.node.scale = Vector3.ONE * 1.25
	var cands: Array[Game.Bld] = []
	for b in g.blds:
		if b.id in ["kandang", "gudang", "sawah", "rumah"]:
			cands.append(b)
	u.target_b = cands[randi() % cands.size()] if not cands.is_empty() else g.find("istana")
	u.state = "advance"
	go(u, g.door(u.target_b))
	foes.append(u)

func spawn_raid(n: int) -> void:
	var x := randf_range(14.0, 27.0)
	var land := Vector2(x, 26.3)
	raid = {"n": n, "killed": 0, "stolen": 0, "gone": 0, "t": 0.0, "land": land, "spawned": false}
	raid_boat = MeshInstance3D.new()
	(raid_boat as MeshInstance3D).mesh = Models.mesh("lanun")
	raid_boat.position = Vector3(x + 5.0, -0.1, 30.5)
	raid_boat.rotation.y = -PI * 0.5 - 0.5
	add_child(raid_boat)

func _raid_check() -> void:
	if raid.is_empty() or not raid["spawned"]:
		return
	for f in foes:
		if f.role == "lanun":
			return
	var stolen := int(raid["stolen"])
	if stolen == 0 or int(raid["killed"]) * 2 >= int(raid["n"]):
		var gold := 50 * g.istana_lvl() + stolen
		g.add("emas", gold)
		g.stats["raids"] = int(g.stats["raids"]) + 1
		g.toast.emit(L.t("raid_won", [gold]), 2)
	else:
		g.toast.emit(L.t("raid_lost", [stolen]), 1)
	raid = {}
	if raid_boat:
		var rb := raid_boat
		raid_boat = null
		var tw := create_tween()
		tw.tween_property(rb, "position", rb.position + Vector3(6, 0, 4), 6.0)
		tw.tween_callback(rb.queue_free)
	g.changed.emit()
	_all_clear()

func _defenders() -> Array[Unit]:
	var out: Array[Unit] = []
	for u in guards:
		if u.state != "recover":
			out.append(u)
	for u in heroes:
		if u.hero in ["awang", "laksamana"] and u.state != "recover":
			out.append(u)
	return out

func _foes(dt: float) -> void:
	# raid boat lands, pirates jump out
	if not raid.is_empty() and not raid["spawned"]:
		raid["t"] = float(raid["t"]) + dt
		var land: Vector2 = raid["land"]
		var dst := Vector3(land.x, -0.1, 27.9)
		raid_boat.position = raid_boat.position.lerp(dst, minf(1.0, dt * 0.6))
		if float(raid["t"]) > 7.0:
			raid["spawned"] = true
			var targets: Array[Game.Bld] = []
			for b in g.blds:
				if b.id in ["gudang", "istana", "kedai", "pelabuhan"]:
					targets.append(b)
			for k in int(raid["n"]):
				var u := _unit("lanun", "lanun", land + Vector2(randf_range(-0.8, 0.8), randf_range(-0.3, 0.3)), k % 3)
				u.hp = 34.0 + 8.0 * g.istana_lvl()
				u.hp_max = u.hp
				u.atk = 4.0 + g.istana_lvl()
				u.speed = 1.4
				u.origin = land
				u.target_b = targets[randi() % targets.size()]
				u.state = "advance"
				go(u, g.door(u.target_b) + Vector2(randf_range(-0.4, 0.4), randf_range(-0.2, 0.4)))
				foes.append(u)
	var defs := _defenders()
	for u: Unit in foes.duplicate():
		u.cd -= dt
		u.timer -= dt
		# fight whoever is on top of us
		var near: Unit = null
		var nd := 0.85
		for d in defs:
			var dist := d.pos.distance_to(u.pos)
			if dist < nd:
				nd = dist
				near = d
		if near != null and u.state != "leave":
			u.anim = "attack"
			_face(u, near.pos - u.pos, dt)
			if u.cd <= 0.0:
				u.cd = 1.0
				hurt(near, u.atk * randf_range(0.8, 1.2), u)
		else:
			match u.state:
				"advance":
					u.anim = "run" if u.role == "lanun" else "walk"
					if step(u, dt):
						u.state = "loot"
						u.timer = 6.0 if u.role == "tiger" else 4.0
				"loot":
					u.anim = "work"
					if u.timer <= 0.0:
						if u.role == "tiger":
							var took := 0.0
							for r: String in ["daging", "padi", "ikan"]:
								var t := minf(float(g.res[r]), 30.0 - took)
								g.res[r] = float(g.res[r]) - t
								took += t
							g.toast.emit(L.t("tiger_stole", [int(took)]), 1)
						else:
							var t := minf(float(g.res["emas"]), 20.0 + 10.0 * g.istana_lvl())
							g.res["emas"] = float(g.res["emas"]) - t
							u.loot = t
							raid["stolen"] = int(raid["stolen"]) + int(t)
						g.changed.emit()
						u.state = "leave"
						u.speed *= 1.25
						go(u, u.origin)
				"leave":
					u.anim = "run"
					if step(u, dt):
						foes.erase(u)
						u.node.queue_free()
						if u.role == "lanun":
							raid["gone"] = int(raid["gone"]) + 1
							_raid_check()
						else:
							_all_clear()
						continue
		_animate(u, dt)

func _guard(u: Unit, dt: float) -> void:
	_fighter(u, dt, "silat")

func _fighter(u: Unit, dt: float, rest_anim: String) -> bool:
	u.cd -= dt
	u.timer -= dt
	if u.state == "recover":
		u.anim = "walk" if u.pi < u.path.size() else "sit"
		step(u, dt)
		if u.timer <= 0.0:
			u.state = "idle"
			u.hp = u.hp_max
		return true
	if not foes.is_empty():
		if u.foe == null or not foes.has(u.foe):
			var best: Unit = null
			var bd := 999.0
			for f in foes:
				var d := f.pos.distance_to(u.pos) - (50.0 if f.marked else 0.0)
				if d < bd:
					bd = d
					best = f
			u.foe = best
			u.repath = 0.0
		var f := u.foe
		var dist := f.pos.distance_to(u.pos)
		if dist < 0.7:
			u.anim = "attack" if int(u.at * 0.7) % 2 == 0 else "silat"
			_face(u, f.pos - u.pos, dt)
			if u.cd <= 0.0:
				u.cd = 0.8
				hurt(f, u.atk * randf_range(0.8, 1.25) * (1.5 if rally_t > 0.0 else 1.0), u)
		else:
			u.anim = "run"
			u.repath -= dt
			if u.repath <= 0.0 or u.pi >= u.path.size():
				u.repath = 0.6
				go(u, f.pos)
			step(u, dt)
		u.state = "fight"
		return true
	if u.state == "fight":
		u.state = "back"
		u.foe = null
		u.anim = "cheer"
		u.timer = 2.0
		return true
	if u.state == "back":
		if u.timer <= 0.0:
			u.state = "return"
			if u.work != null:
				go(u, g.door(u.work))
		return true
	u.hp = minf(u.hp_max, u.hp + dt * 2.0)
	if u.role != "pendekar":
		return false
	# drill inside the arena
	match u.state:
		"return", "walk":
			u.anim = "walk"
			u.speed = 1.3
			if step(u, dt):
				u.state = "drill"
				u.timer = randf_range(6.0, 12.0)
				u.speed = 2.3
		"drill":
			u.anim = rest_anim
			if u.timer <= 0.0:
				u.state = "idle"
		_:
			if u.work != null:
				u.state = "walk"
				u.path = PackedVector2Array([g.door(u.work), Vector2(u.work.i + randf_range(0.9, 2.1), u.work.j + randf_range(1.3, 2.3))])
				u.pi = 0
	return true

func _hero(u: Unit, dt: float, night: bool) -> void:
	u.node.visible = true
	if u.hero in ["awang", "laksamana"]:
		if _fighter(u, dt, "silat"):
			return
	u.timer -= dt
	if u.hero == "jaafar" and u.work != null and u.work.id == "pemburu" and not night:
		_hunter(u, dt, u.work)
		return
	match u.state:
		"move":
			u.anim = "walk"
			u.speed = 1.2
			if step(u, dt):
				u.state = "stay"
				u.timer = randf_range(5.0, 10.0)
		"stay":
			u.anim = "silat" if u.hero in ["awang", "laksamana"] else ("work" if u.hero == "timah" else "idle")
			if u.timer <= 0.0:
				u.state = "idle"
		_:
			var b := u.work if (u.work != null and randf() < 0.75) else g.blds[randi() % g.blds.size()]
			u.state = "move"
			var spot := g.door(b) + Vector2(randf_range(-0.6, 0.6), randf_range(0.0, 0.6))
			if b.id == "sawah":
				go(u, g.door(b))
				u.path.append(_rand_in(b, 0.5))
			else:
				go(u, spot)

func _towers(dt: float) -> void:
	if foes.is_empty():
		return
	for b in g.blds:
		if b.id != "menara":
			continue
		b.cd -= dt
		if b.cd > 0.0:
			continue
		var c := Vector2(b.i + 0.5, b.j + 0.5)
		for f in foes:
			if f.pos.distance_to(c) < 4.5 + b.lvl:
				b.cd = 1.4
				_shoot(c, f, 5.0 + 4.0 * b.lvl, null)
				(shots[shots.size() - 1] as Dictionary)["from"] = Vector3(c.x, 1.6, c.y)
				break

func rally(f: Unit) -> bool:
	if _defenders().is_empty():
		return false
	for x in foes:
		x.marked = false
	f.marked = true
	rally_t = 8.0
	for d in _defenders():
		d.foe = null
	return true

# ---------- the white mousedeer ----------

func spawn_kancil() -> void:
	if kancil:
		return
	var p := g.terrain.wild_edge(11.0, 28.0, 5.2)
	kancil = _unit("kancil", "kancil", p, 0, true)
	kancil.node.scale = Vector3.ONE * 1.6
	kancil.timer = 40.0
	kancil.speed = 1.6

func _kancil(dt: float) -> void:
	var u := kancil
	u.timer -= dt
	if u.timer <= 0.0:
		u.node.queue_free()
		kancil = null
		return
	if step(u, dt):
		if randf() < dt * 0.8:
			go(u, u.pos + Vector2(randf_range(-2.5, 2.5), randf_range(-0.6, 2.2)))
	_animate(u, dt)
	u.node.position.y += absf(sin(u.at * 7.0)) * 0.08 if u.pi < u.path.size() else 0.0

func catch_kancil() -> void:
	var u := kancil
	var ist := g.istana_lvl()
	var p := Vector3(u.pos.x, 0.8, u.pos.y)
	var r: String = ["padi", "kayu", "emas"][randi() % 3]
	g.add(r, (60.0 if r != "emas" else 35.0) * ist, p)
	g.add("emas", 15.0 * ist, p + Vector3(0.4, 0.3, 0))
	g.toast.emit(L.t("kancil_got"), 2)
	g.changed.emit()
	_vanish(u)
	kancil = null

# ---------- trading ships ----------

func ship_arrive(kind: String, pel: Game.Bld) -> void:
	if ship_node:
		ship_node.queue_free()
	ship_node = MeshInstance3D.new()
	(ship_node as MeshInstance3D).mesh = Models.mesh(kind)
	ship_to = Vector3(pel.i + 1.5, -0.12, pel.j + 5.6)
	ship_from = Vector3(minf(ship_to.x + 9.0, 30.0), -0.12, 30.6)
	ship_node.position = ship_from
	ship_node.rotation.y = -PI * 0.5
	ship_node.scale = Vector3(0.3, 0.3, 0.3)
	add_child(ship_node)
	ship_state = "in"
	ship_t = 0.0

func ship_leave() -> void:
	if ship_node:
		ship_state = "out"
		ship_t = 0.0

func _ship(dt: float) -> void:
	if ship_node == null:
		return
	ship_t += dt
	var bob := sin(ship_t * 1.3) * 0.02
	match ship_state:
		"in":
			var t := smoothstep(0.0, 1.0, minf(1.0, ship_t / 9.0))
			ship_node.position = ship_from.lerp(ship_to, t) + Vector3(0, bob, 0)
			ship_node.scale = Vector3.ONE * lerpf(0.3, 1.0, minf(1.0, ship_t / 2.5))
			if ship_t >= 9.0:
				ship_state = "docked"
		"docked":
			ship_node.position.y = ship_to.y + bob
			ship_node.rotation.z = sin(ship_t * 0.9) * 0.02
		"out":
			var t := smoothstep(0.0, 1.0, minf(1.0, ship_t / 9.0))
			ship_node.position = ship_to.lerp(ship_from, t) + Vector3(0, bob, 0)
			ship_node.scale = Vector3.ONE * lerpf(1.0, 0.3, clampf((ship_t - 6.5) / 2.5, 0.0, 1.0))
			if ship_t >= 9.0:
				ship_node.queue_free()
				ship_node = null
				ship_state = ""

## Nearest tappable creature to a screen point (for input). Returns [type, unit] or [].
func pick(sp: Vector2, rig: CamRig, radius := 46.0) -> Array:
	var best: Array = []
	var bd := radius
	var cands: Array = []
	if kancil:
		cands.append(["kancil", kancil])
	for f in foes:
		cands.append(["foe", f])
	for a in beasts:
		if not a.dead:
			cands.append(["beast", a])
	for c: Array in cands:
		var u: Unit = c[1]
		var d := rig.screen_of(Vector3(u.pos.x, 0.3, u.pos.y)).distance_to(sp)
		if d < bd:
			bd = d
			best = c
	return best
