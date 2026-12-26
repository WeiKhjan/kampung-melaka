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

const MAX_FOLK := 36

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
	u.node.queue_free()
	u.kind = kind
	u.node = Chars.make(kind, u.variant)
	u.node.rotation.y = rot
	add_child(u.node)
	_place(u)

func _place(u: Unit) -> void:
	u.node.position = Vector3(u.pos.x, g.terrain.walk_y(u.pos.x, u.pos.y) + u.lift, u.pos.y)

## Match the walking population to the game state: jobs, homes, warriors and heroes.
func sync() -> void:
	var want := mini(maxi(0, g.pop - g.troops), MAX_FOLK)
	var ist := g.find("istana")
	var spawn := g.door(ist) if ist else Vector2(16, 14)
	while folk.size() < want:
		var u := _unit("petani" if folk.size() % 2 == 0 else "petani_f", "villager", spawn + Vector2(randf_range(-1, 1), randf_range(0, 1)), folk.size() % 3)
		folk.append(u)
	while folk.size() > want:
		var u: Unit = folk.pop_back()
		u.node.queue_free()
	# jobs: keep workers where they are when possible
	var need := {}
	for b in g.blds:
		if b.workers > 0:
			need[b] = b.workers
	var idle: Array[Unit] = []
	for u in folk:
		if u.work != null and need.has(u.work) and int(need[u.work]) > 0:
			need[u.work] = int(need[u.work]) - 1
		else:
			if u.work != null:
				u.state = "idle"
				u.foe = null
			u.work = null
			idle.append(u)
	for b: Game.Bld in need:
		for k in int(need[b]):
			if idle.is_empty():
				break
			var u: Unit = idle.pop_back()
			u.work = b
			u.state = "idle"
			u.timer = 0.0
			var job: String = D.B[b.id].get("job", "petani")
			if job == "nyonya" and u.variant == 1:
				job = "baba"
			_reskin(u, job)
	for u in idle:
		_reskin(u, "petani" if u.variant != 1 else "petani_f")
	# homes
	var houses: Array[Game.Bld] = []
	for b in g.blds:
		if b.id == "rumah":
			houses.append(b)
	for k in folk.size():
		folk[k].home = houses[k % houses.size()] if not houses.is_empty() else null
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
		if g.terrain.tile(t.x, t.y) == Terrain.JUNGLE and not g.occ.has(t):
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
				if d < bd and (ii > Terrain.river_x(jj + 0.5) or jj < 6):
					bd = d
					best = q
	return best

# ---------- per-frame ----------

func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	var night := g.sky.is_night()
	rally_t -= dt
	for u in folk:
		_villager(u, dt, night)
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
	else:
		Chars.pose(u.node, u.anim, u.at)
	_place(u)

func _villager(u: Unit, dt: float, night: bool) -> void:
	u.timer -= dt
	if u.work != null and u.work.id == "pemburu" and not night:
		u.node.visible = true
		_hunter(u, dt, u.work)
		return
	if night and u.home != null:
		if u.state != "home" and u.state != "sleep":
			u.state = "home"
			u.lift = 0.0
			go(u, g.door(u.home))
		if u.state == "home":
			u.anim = "walk"
			if step(u, dt):
				u.state = "sleep"
				u.node.visible = false
		return
	if u.state == "sleep" or u.state == "home":
		u.node.visible = true
		u.state = "idle"
		u.timer = randf_range(0.0, 3.0)
	match u.state:
		"idle":
			u.anim = "idle"
			if u.timer <= 0.0:
				if u.work != null:
					u.state = "to_work"
					u.lift = 0.0
					go(u, g.door(u.work))
				else:
					u.state = "stroll"
					var b: Game.Bld = g.blds[randi() % g.blds.size()]
					go(u, g.door(b) + Vector2(randf_range(-0.5, 0.5), randf_range(-0.3, 0.6)))
		"stroll":
			u.anim = "walk"
			if step(u, dt):
				u.state = "idle"
				u.timer = randf_range(3.0, 9.0)
		"to_work":
			u.anim = "walk"
			if step(u, dt):
				_begin_work(u)
		"errand":
			u.anim = "walk"
			if step(u, dt):
				u.state = "chop"
				u.timer = randf_range(4.0, 7.0)
		"chop":
			u.anim = "work"
			if u.timer <= 0.0:
				u.state = "haul"
				go(u, g.door(u.work))
		"haul":
			u.anim = "carry"
			if step(u, dt):
				u.state = "idle"
				u.timer = randf_range(0.5, 2.0)
		"work_walk":
			u.anim = "walk"
			if step(u, dt):
				u.state = "work"
				u.timer = randf_range(4.0, 8.0)
		"work":
			var b := u.work
			if b == null:
				u.state = "idle"
				return
			match b.id:
				"sawah": u.anim = "harvest" if b.prog > 0.72 else "work"
				"jeti": u.anim = "fish"
				"kebun", "kandang": u.anim = "harvest"
				"kedai": u.anim = "idle"
				_: u.anim = "work"
			if u.timer <= 0.0:
				if b.id == "jeti" or randf() < 0.75:
					_begin_work(u)
				else:
					u.state = "idle"
					u.lift = 0.0
					u.timer = randf_range(1.0, 3.0)

func _begin_work(u: Unit) -> void:
	var b := u.work
	if b == null:
		u.state = "idle"
		return
	var c := Vector2(b.i + b.w() * 0.5, b.j + b.d() * 0.5)
	var spot := g.door(b)
	match b.id:
		"sawah": spot = _rand_in(b, 0.5)
		"kebun": spot = Vector2(b.i + randf_range(0.4, 2.0), b.j + [0.55, 1.05, 1.55][randi() % 3])
		"kandang": spot = Vector2(b.i + randf_range(0.5, 1.5), b.j + randf_range(1.1, 1.6))
		"jeti":
			var dir := Vector2(sin(b.rot), cos(b.rot))
			spot = c + dir * randf_range(0.5, 1.6) + Vector2(dir.y, -dir.x) * randf_range(-0.2, 0.2)
			u.lift = 0.26
		"kedai": spot = Vector2(b.i + 2.25, b.j + randf_range(0.4, 2.6))
		"balak":
			if randf() < 0.7:
				u.state = "errand"
				go(u, _nearest_jungle(c))
				return
			spot = Vector2(b.i + 1.45, b.j + 1.85)
	u.state = "work_walk"
	u.path = PackedVector2Array([spot])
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
					u.loot = (14.0 if a.kind == "rusa" else 5.0) * float(D.LVL_OUT[lodge.lvl]) * (1.0 + g.hero_bonus("jaafar"))
					beasts.erase(a)
					a.node.queue_free()
				u.foe = null
				u.state = "bring"
				u.speed = 1.3
				go(u, g.door(lodge))
		"bring":
			u.anim = "carry"
			if step(u, dt):
				if u.loot > 0.0:
					g.add("daging", u.loot, Vector3(u.pos.x, 1.0, u.pos.y))
					g.stats["hunts"] = int(g.stats["hunts"]) + 1
					g.changed.emit()
				u.loot = 0.0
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
	var p := Vector2(randf_range(12.0, 28.0), 4.5)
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
	var p := Vector2(randf_range(11.0, 28.0), 5.2)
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
