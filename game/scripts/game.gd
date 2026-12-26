class_name Game
extends Node3D
## The simulation: resources, buildings, villagers' jobs, quests, events and saving.

signal changed
signal toast(text: String, kind: int)
signal floater(pos: Vector3, text: String, kind: String)
signal ship_changed
signal alert(on: bool)
signal celebrate
signal sound(name: String, at: Vector3)

const SAVE_PATH := "user://kampung.json"
static var SAVE_OFF := false
const RATES := {"rempah": 3.2, "timah": 3.0, "daging": 1.1, "ikan": 0.8, "padi": 0.55, "kayu": 0.45}

class Bld:
	var uid := 0
	var id := ""
	var lvl := 1
	var i := 0
	var j := 0
	var rot := 0.0
	var variant := 0
	var prog := 0.0
	var workers := 0          # villagers the player has put to work here
	var slots := 0            # worker places at this level
	var active := 0           # how many of them are at their posts right now (counted by Agents every frame)
	var res := 0              # residents, for a house
	var stock := {}             # goods kept at the building itself: {resource id: amount} (finished goods waiting for pickup; later, ingredients)
	var idle_reason := ""       # why nothing is being made right now: "" | no_worker | asleep | no_input | stock_full | store_full | no_tree
	var hint := ""              # what would make it run better while it works: "" | hungry | far | no_road
	var drop: Bld             # where its goods are carried: the palace or the nearest granary
	var trip := 0.0           # seconds, one way, to that drop-off
	var road := false         # a path tile touches it
	var del_day := 0.0        # delivered to storage since dawn
	var del_avg := -1.0       # delivered per minute over recent days (-1: no day on record yet)
	var tree := Vector2i(-1, -1)   # lumber camp: the tile of trees being cut
	var no_tree := false      # lumber camp: nothing left to fell within reach
	var node: Node3D
	var mesh: MeshInstance3D
	var rice: MultiMeshInstance3D
	var rice_stage := -1
	var pop_t := 1.0
	var cd := 0.0
	var boost := 0.0
	func w() -> int:
		return D.B[id]["w"]
	func d() -> int:
		return D.B[id]["d"]
	func center() -> Vector3:
		return Vector3(i + w() * 0.5, 0, j + d() * 0.5)

var terrain: Terrain
var sky: DaySky
var agents: Agents
var grid := AStarGrid2D.new()

var res := {}
var cap := 250
var blds: Array[Bld] = []
var occ := {}
var next_uid := 1
var pop := 4
var pop_cap := 0
var free_pop := 0             # villagers with no job (idle)
var homeless := 0             # villagers with no bed
var cleared := {}             # Vector2i -> seconds until the felled trees grow back
var tree_hp := {}             # Vector2i -> loads of logs left in a tile of trees that is being cut
var troops := 0
var troop_cap := 0
var train_t := -1.0
var heroes := {}
var quest := 0
var quest_ok := false
var stats := {"hunts": 0, "tigers": 0, "trades": 0, "raids": 0, "upgrades": 0}
var seri := 0
var day := 1
var hungry := false
var ship := {}
var ship_cd := 50.0
var raid_cd := 200.0
var kancil_cd := 90.0
var tiger_cd := -1.0
var was_night := false
var _grow_t := 0.0
var _tax_acc := 0.0
var _tax_t := 0.0
var _food_acc := 0.0
var _save_t := 0.0
var _quest_t := 0.0
var _full_t := 0.0
var _hungry_t := 0.0
var _starve_t := 0.0
var _homeless_t := 0.0
var _warn_t := 0.0
var _clear_t := 0.0
var offline_gain := {}
var won := false
var loading := false

func istana_lvl() -> int:
	for b in blds:
		if b.id == "istana":
			return b.lvl
	return 1

func find(id: String) -> Bld:
	for b in blds:
		if b.id == id:
			return b
	return null

func count(id: String) -> int:
	var n := 0
	for b in blds:
		if b.id == id:
			n += 1
	return n

func hero_lvl(h: String) -> int:
	return int(heroes.get(h, 0))

func hero_bonus(h: String) -> float:
	return hero_lvl(h) * float(D.HEROES[h]["per"]) * 0.01

func setup(t: Terrain, s: DaySky) -> void:
	terrain = t
	sky = s
	grid.region = Rect2i(0, 0, Terrain.N, Terrain.N)
	grid.cell_size = Vector2(1, 1)
	grid.offset = Vector2(0.5, 0.5)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	agents = Agents.new()
	agents.g = self
	add_child(agents)
	if not load_game():
		new_game()
	recompute()

func new_game() -> void:
	for b in blds.duplicate():
		_unseat(b)
		_remove_node(b)
	blds.clear()
	occ.clear()
	res = {"padi": 80.0, "ikan": 20.0, "daging": 0.0, "kayu": 120.0, "rempah": 0.0, "emas": 40.0}
	for r: String in D.RES:   # every resource in data.gd exists in the stores
		if not res.has(r):
			res[r] = 0.0
	_regrow_all()
	hungry = false
	_starve_t = 0.0
	_homeless_t = 0.0
	pop = 4
	troops = 0
	train_t = -1.0
	heroes = {"timah": 1}
	quest = 0
	quest_ok = false
	stats = {"hunts": 0, "tigers": 0, "trades": 0, "raids": 0, "upgrades": 0}
	day = 1
	won = false
	ship = {}
	loading = true
	place("istana", 15, 8, true)
	place("rumah", 20, 9, true)
	loading = false

# ---------- resources ----------

func afford(cost: Dictionary) -> bool:
	for k: String in cost:
		if float(res.get(k, 0.0)) < float(cost[k]):
			return false
	return true

func pay(cost: Dictionary) -> void:
	for k: String in cost:
		res[k] = float(res[k]) - float(cost[k])
	changed.emit()

func add(r: String, n: float, at = null) -> float:
	var before: float = res[r]
	var after := before + n
	if r != "emas" and after > cap:
		after = maxf(before, float(cap))
		if _full_t <= 0.0:
			_full_t = 90.0
			toast.emit(L.t("storage_full"), 1)
	res[r] = after
	var got := after - before
	if at != null and got >= 1.0:
		floater.emit(at, "+%d" % int(round(got)), r)
	return got

func food() -> float:
	var n := 0.0
	for r: String in D.FOOD:
		n += float(res[r])
	return n

# ---------- placement ----------

func door(b: Bld) -> Vector2:
	var w := b.w()
	var d := b.d()
	var cands: Array[Vector2] = []
	if b.id == "kedai":
		cands.append(Vector2(b.i + w + 0.45, b.j + d * 0.5))
	if b.rot != 0.0:
		cands.append(Vector2(b.i + w * 0.5, b.j - 0.45))
		cands.append(Vector2(b.i + w + 0.45, b.j + d * 0.5))
	cands.append(Vector2(b.i + w * 0.5, b.j + d + 0.45))
	cands.append(Vector2(b.i + w + 0.45, b.j + d * 0.5))
	cands.append(Vector2(b.i - 0.45, b.j + d * 0.5))
	cands.append(Vector2(b.i + w * 0.5, b.j - 0.45))
	for c in cands:
		var t := Vector2i(int(floor(c.x)), int(floor(c.y)))
		if terrain.walkable(t.x, t.y) and not is_solid(t):
			return c
	return cands[0]

func is_solid(t: Vector2i) -> bool:
	if not occ.has(t):
		return false
	var b: Bld = occ[t]
	return b.id != "jalan" and b.id != "sawah"

func can_place(id: String, i: int, j: int, ignore: Bld = null) -> String:
	var sz := D.size(id)
	var def: Dictionary = D.B[id]
	if def.get("ore", false):
		return "" if ore_ok(i, j, ignore) else "need_ore"
	for dj in sz.y:
		for di in sz.x:
			var t := Vector2i(i + di, j + dj)
			if not (road_ok(t.x, t.y) if id == "jalan" else terrain.buildable(t.x, t.y)):
				return "cant_place"
			if occ.has(t) and occ[t] != ignore:
				return "cant_place"
	if def.get("water", false):
		var dir := terrain.near_water(i, j, sz.x, sz.y)
		if dir == Vector2i.ZERO:
			return "need_sea" if def.get("sea", false) else "need_water"
		if def.get("sea", false) and (dir != Vector2i(0, 1) or j + sz.y < 26):
			return "need_sea"
	return ""

func can_build(id: String) -> String:
	var def: Dictionary = D.B[id]
	var ist := istana_lvl()
	if int(def.get("unlock", 1)) > ist:
		return L.t("need_istana", [def["unlock"]])
	if count(id) >= D.limit(id, ist):
		return L.t("limit")
	if not afford(D.cost(id, 0)):
		return L.t("not_enough")
	return ""

func place(id: String, i: int, j: int, free := false) -> Bld:
	var b := Bld.new()
	b.uid = next_uid
	next_uid += 1
	b.id = id
	b.i = i
	b.j = j
	b.variant = b.uid % 3
	if not free:
		pay(D.cost(id, 0))
	_seat(b)
	blds.append(b)
	_make_node(b)
	if not loading:
		b.pop_t = 0.0
		# a new work site takes idle villagers straight away; the player can change it afterwards
		b.workers = mini(D.slots(id, b.lvl), free_pop)
		recompute()
		if not free and id != "jalan":
			toast.emit(L.t("built", [L.t("b_" + id)]), 0)
		_unlock_heroes()
	return b

func _seat(b: Bld) -> void:
	for dj in b.d():
		for di in b.w():
			occ[Vector2i(b.i + di, b.j + dj)] = b
			terrain.set_tufts(b.i + di, b.j + dj, false)
	if D.B[b.id].get("water", false):
		var dir := terrain.near_water(b.i, b.j, b.w(), b.d())
		b.rot = atan2(float(dir.x), float(dir.y))
	if D.B[b.id].get("ore", false) and terrain.has_method("set_deposit_used"):
		terrain.call("set_deposit_used", b.i, b.j, true)

func _unseat(b: Bld) -> void:
	for dj in b.d():
		for di in b.w():
			occ.erase(Vector2i(b.i + di, b.j + dj))
			terrain.set_tufts(b.i + di, b.j + dj, true)
	if D.B[b.id].get("ore", false) and terrain.has_method("set_deposit_used"):
		terrain.call("set_deposit_used", b.i, b.j, false)

func _make_node(b: Bld) -> void:
	if b.node:
		b.node.queue_free()
	b.node = Node3D.new()
	b.node.position = Vector3(b.i, 0, b.j)
	var pivot := Node3D.new()
	pivot.position = Vector3(b.w() * 0.5, 0, b.d() * 0.5)
	pivot.rotation.y = b.rot
	b.node.add_child(pivot)
	b.mesh = MeshInstance3D.new()
	b.mesh.mesh = Models.mesh(b.id, b.lvl, b.variant)
	b.mesh.position = Vector3(-b.w() * 0.5, 0.005 if b.id == "jalan" else 0.0, -b.d() * 0.5)
	if b.id == "jalan":
		b.mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(b.mesh)
	b.rice = null
	b.rice_stage = -1
	if b.id == "sawah":
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = Models.mesh("rice")
		var n := 7 + b.lvl
		mm.instance_count = n * n
		b.rice = MultiMeshInstance3D.new()
		b.rice.multimesh = mm
		b.rice.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.node.add_child(b.rice)
	# contact shade: buildings on land sit in a soft dark patch instead of floating on the grass
	if not D.B[b.id].get("water", false) and not b.id in ["jalan", "sawah", "pelita", "kelapa"]:
		var cs := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(b.w() + 1.1, b.d() + 1.1)
		var cm := ShaderMaterial.new()
		cm.shader = _contact_shader()
		cm.set_shader_parameter("half_size", Vector2(b.w() * 0.5, b.d() * 0.5))
		cm.render_priority = -1
		pm.material = cm
		cs.mesh = pm
		cs.position = Vector3(b.w() * 0.5, 0.012, b.d() * 0.5)
		cs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.node.add_child(cs)
	var glow: float = {"istana": 3.4, "rumah": 2.0, "kedai": 2.6, "pelita": 1.7, "gelanggang": 2.4, "pelabuhan": 2.6, "menara": 1.3, "gudang": 1.8, "balak": 1.6, "pemburu": 1.7, "jeti": 1.6, "taman": 1.5, "kandang": 1.6, "kebun": 1.8}.get(b.id, 0.0)
	if glow > 0.0:
		var pool := MeshInstance3D.new()
		pool.mesh = _pool_mesh()
		pool.scale = Vector3(glow * 2.0, 1.0, glow * 2.0)
		pool.position = Vector3(b.w() * 0.5, 0.03, b.d() * 0.5)
		pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.node.add_child(pool)
	add_child(b.node)

static var _contact: Shader
static func _contact_shader() -> Shader:
	if _contact == null:
		_contact = load("res://shaders/contact.gdshader")
	return _contact

static var _pool: PlaneMesh
## A warm pool of lamplight on the ground; the shader fades it in at dusk.
static func _pool_mesh() -> PlaneMesh:
	if _pool == null:
		_pool = PlaneMesh.new()
		_pool.size = Vector2(1, 1)
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/pool.gdshader")
		_pool.material = m
	return _pool

func _remove_node(b: Bld) -> void:
	if b.node:
		b.node.queue_free()
		b.node = null

func _update_rice(b: Bld) -> void:
	var stage := int(b.prog * 12.0)
	if b.workers == 0 and b.prog == 0.0:
		stage = 0
	if stage == b.rice_stage:
		return
	b.rice_stage = stage
	var mm := b.rice.multimesh
	var n := 7 + b.lvl
	var t := b.prog
	var hgt := lerpf(0.35, 1.25, smoothstep(0.0, 0.7, t))
	var col := Color(0.42, 0.72, 0.3).lerp(Color(0.5, 0.74, 0.28), smoothstep(0.0, 0.6, t)).lerp(Color(0.93, 0.78, 0.3), smoothstep(0.68, 0.95, t))
	var step := 2.4 / (n - 1)
	for a in n:
		for c in n:
			var k := a * n + c
			var jx := sin(float(k) * 12.9898) * 0.05
			var jz := cos(float(k) * 78.233) * 0.05
			var s := hgt * (0.85 + 0.3 * absf(sin(float(k) * 3.7)))
			mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, float(k) * 1.3).scaled(Vector3(1.0, s, 1.0)), Vector3(0.3 + a * step + jx, 0.03, 0.3 + c * step + jz)))
			mm.set_instance_color(k, col.darkened(0.12 * absf(sin(float(k) * 5.1))))

func upgrade_reason(b: Bld) -> String:
	if b.lvl >= D.max_lvl(b.id):
		return L.t("max")
	if b.id == "istana":
		var req: Dictionary = D.ISTANA[b.lvl + 1]
		if pop < int(req["pop"]):
			return L.t("need_pop", [req["pop"]])
	elif b.lvl + 1 > istana_lvl():
		return L.t("need_istana", [b.lvl + 1])
	var c := D.cost(b.id, b.lvl)
	for k: String in c:
		if k != "emas" and float(c[k]) > cap:
			return L.t("need_store")
	if not afford(c):
		return L.t("not_enough")
	return ""

func upgrade(b: Bld) -> bool:
	if upgrade_reason(b) != "":
		return false
	pay(D.cost(b.id, b.lvl))
	var full := b.slots > 0 and b.workers >= b.slots
	b.lvl += 1
	if full and free_pop > 0:
		b.workers += 1   # a fully staffed site fills its new place if someone is idle
	_make_node(b)
	b.pop_t = 0.0
	stats["upgrades"] = int(stats["upgrades"]) + 1
	toast.emit(L.t("upgraded", [L.t("b_" + b.id), b.lvl]), 0)
	recompute()
	_unlock_heroes()
	if b.id == "istana" and b.lvl == 5 and not won:
		won = true
		celebrate.emit()
	return true

## Raise every path of one level by a level, as far as the stores allow. Returns how many were raised.
func upgrade_roads(lvl: int) -> int:
	var n := 0
	for b in blds:
		if b.id != "jalan" or b.lvl != lvl or upgrade_reason(b) != "":
			continue
		pay(D.cost(b.id, b.lvl))
		b.lvl += 1
		_make_node(b)
		b.pop_t = 0.0
		n += 1
	if n > 0:
		stats["upgrades"] = int(stats["upgrades"]) + 1
		toast.emit(L.t("upgraded", [L.t("b_jalan"), lvl + 1]), 0)
		recompute()
	return n

func demolish(b: Bld) -> void:
	if b.id == "istana":
		return
	var back := D.cost(b.id, 0)
	for k: String in back:
		add(k, floor(float(back[k]) * 0.5))
	for r: String in b.stock:
		if float(b.stock[r]) >= 1.0:
			add(r, float(b.stock[r]))   # what was kept at the building is salvaged
	_unseat(b)
	_remove_node(b)
	blds.erase(b)
	toast.emit(L.t("removed", [L.t("b_" + b.id)]), 0)
	recompute()

func move(b: Bld, i: int, j: int) -> bool:
	if can_place(b.id, i, j, b) != "":
		return false
	_unseat(b)
	b.i = i
	b.j = j
	_seat(b)
	_make_node(b)
	b.pop_t = 0.0
	recompute()
	return true

# ---------- derived state ----------

## Works out everything that follows from the buildings and the people. `layout` is false when only people
## changed (a newcomer, a worker moved): the walking grid and the delivery routes are then left alone.
func recompute(layout := true) -> void:
	pop_cap = 0
	cap = 250
	troop_cap = 0
	seri = 0
	if layout:
		_refresh_grid()
	var perigi: Array[Bld] = []
	var paved := 0
	for b in blds:
		var def: Dictionary = D.B[b.id]
		if def.has("pop"):
			pop_cap += int((def["pop"] as Array)[b.lvl])
		if def.has("store"):
			cap += int((def["store"] as Array)[b.lvl])
		if def.has("troops"):
			troop_cap += int((def["troops"] as Array)[b.lvl])
		if def.has("seri"):
			seri += int(def["seri"]) * b.lvl
		if b.id == "perigi":
			perigi.append(b)
		if b.id == "istana":
			seri += (b.lvl - 1) * 3
		if b.id == "jalan":
			paved += b.lvl - 1
	seri += paved / 4
	troops = mini(troops, troop_cap) if troop_cap > 0 else 0
	pop = maxi(pop, 1)
	for b in blds:
		b.slots = D.slots(b.id, b.lvl)
		b.workers = clampi(b.workers, 0, b.slots)
		b.boost = 0.0
		if b.id in ["sawah", "kebun", "kandang"]:
			for p in perigi:
				if p.center().distance_to(b.center()) < 4.2:
					b.boost = maxf(b.boost, 0.05 + 0.05 * p.lvl)
	_house_people()
	_fit_workers()
	if layout:
		_refresh_routes()
	if agents:
		agents.sync()
	changed.emit()

# ---------- workers ----------
# Every work site has places for workers (D.slots: the base number, +1 per level) and the player decides how many
# villagers work there. Output is proportional to the workers who are actually at their posts.
# Special roles: hunters are the lodge's workers and really go hunting; warriors are trained from villagers and
# are no longer workers; the palace (tax), harbour (ships' own crews), granary, well and tower need nobody.

## Add (d = 1) or take away (d = -1) a worker. Returns "" or the reason it cannot be done.
func assign(b: Bld, d: int) -> String:
	if d > 0:
		if b.workers >= b.slots:
			return L.t("w_full")
		if free_pop <= 0:
			return L.t("w_none")
		b.workers += 1
	else:
		if b.workers <= 0:
			return ""
		b.workers -= 1
	recompute(false)
	return ""

## Fill every work site in building order (old saves and demo scenes, which carry no assignments).
func auto_staff() -> void:
	var avail := maxi(0, pop - troops)
	for b in blds:
		b.workers = mini(D.slots(b.id, b.lvl), avail)
		avail -= b.workers
	recompute(false)

## Fewer villagers than jobs (someone left or became a warrior): take workers off, food producers last.
func _fit_workers() -> void:
	var avail := maxi(0, pop - troops)
	var total := 0
	for b in blds:
		total += b.workers
	var lost: PackedStringArray = []
	while total > avail:
		var from: Bld = null
		for id: String in D.SHED:
			for b in blds:
				if b.id == id and b.workers > 0 and (from == null or b.workers > from.workers):
					from = b
			if from != null:
				break
		if from == null:
			for b in blds:
				if b.workers > 0:
					from = b
		if from == null:
			break
		from.workers -= 1
		total -= 1
		var nm := L.t("b_" + from.id)
		if not lost.has(nm):
			lost.append(nm)
	free_pop = maxi(0, avail - total)
	if not lost.is_empty() and not loading:
		toast.emit(L.t("w_lost", [", ".join(lost)]), 1)

# ---------- homes ----------
# Every villager (warriors included) needs a bed in a house. People without one camp by the palace and, after
# a day, leave one by one. pop_cap is the number of beds.

func beds(b: Bld) -> int:
	var def: Dictionary = D.B[b.id]
	return int((def["pop"] as Array)[b.lvl]) if def.has("pop") else 0

func _house_people() -> void:
	var houses: Array[Bld] = []
	var housed := 0
	for b in blds:
		if D.B[b.id].has("pop"):
			b.res = clampi(b.res, 0, beds(b))
			housed += b.res
			houses.append(b)
	while housed > pop:
		var from: Bld = null
		for b in houses:
			if b.res > 0 and (from == null or b.res > from.res):
				from = b
		if from == null:
			break
		from.res -= 1
		housed -= 1
	while housed < pop:
		var to: Bld = null
		for b in houses:
			if b.res < beds(b) and (to == null or beds(b) - b.res > beds(to) - to.res):
				to = b
		if to == null:
			break
		to.res += 1
		housed += 1
	var was := homeless
	homeless = maxi(0, pop - housed)
	if homeless == 0:
		_homeless_t = 0.0
	elif homeless > was and not loading:
		toast.emit(L.t("homeless_new", [homeless]), 1)

## A villager walks away (hunger or no bed). The founding families always stay.
func _leave(why: String) -> bool:
	if pop <= D.MIN_POP or pop - troops <= 1:
		return false
	pop -= 1
	toast.emit(L.t(why), 1)
	recompute(false)
	return true

# ---------- food ----------

## Food per minute, averaged over day and night: what is brought in minus what is eaten.
func food_net() -> float:
	var n := -pop * D.EAT
	for b in blds:
		var def: Dictionary = D.B[b.id]
		if b.workers <= 0:
			continue
		if b.id == "pemburu" or out_res(b) in D.FOOD:
			n += day_rate(b)
		if def.has("in") and has_inputs(b):   # food used up as an ingredient
			for r: String in def["in"]:
				if r in D.FOOD:
					n -= day_rate(b) / maxf(1.0, batch(b)) * float(def["in"][r])
	return n

## How many days the stores will feed everyone at the present rate (99 = the kampung feeds itself).
func food_days() -> float:
	var n := food_net()
	if n >= 0.0:
		return 99.0
	return food() / (-n * DaySky.DAY_LEN / 60.0)

# ---------- roads and delivery ----------
# Goods wait at the work site (up to D.STOCK_BATCHES batches) until one of its own workers carries a batch to the
# nearest drop-off: the palace or a granary (gold always goes to the palace). Time on the road is time not worked,
# so distance costs output; paths make the walk faster and the path-finder prefers them.

const GRASS_W := 2.2   # path-finding weight of open ground; a level-3 path weighs 1.0

func speed_at(p: Vector2) -> float:
	var b: Bld = occ.get(Vector2i(int(floor(p.x)), int(floor(p.y))), null)
	return float(D.ROAD_SPEED[b.lvl]) if b != null and b.id == "jalan" else 1.0

func _refresh_grid() -> void:
	for jj in Terrain.N:
		for ii in Terrain.N:
			var t := Vector2i(ii, jj)
			grid.set_point_solid(t, not walk_ok(ii, jj) or is_solid(t))
			grid.set_point_weight_scale(t, GRASS_W / speed_at(Vector2(ii + 0.5, jj + 0.5)))

## Seconds a villager needs to walk from a to b along the paths they would take.
func path_time(a: Vector2, b: Vector2) -> float:
	var ta := Vector2i(clampi(int(floor(a.x)), 0, Terrain.N - 1), clampi(int(floor(a.y)), 0, Terrain.N - 1))
	var tb := Vector2i(clampi(int(floor(b.x)), 0, Terrain.N - 1), clampi(int(floor(b.y)), 0, Terrain.N - 1))
	if ta == tb:
		return a.distance_to(b) / D.WALK
	var sa := grid.is_point_solid(ta)
	var sb := grid.is_point_solid(tb)
	if sa:
		grid.set_point_solid(ta, false)
	if sb:
		grid.set_point_solid(tb, false)
	var pts := grid.get_point_path(ta, tb)
	if sa:
		grid.set_point_solid(ta, true)
	if sb:
		grid.set_point_solid(tb, true)
	if pts.is_empty():
		return a.distance_to(b) / D.WALK * 2.0
	var t := 0.0
	for k in range(1, pts.size()):
		t += pts[k - 1].distance_to(pts[k]) / (D.WALK * speed_at(pts[k]))
	return t

## Where goods of a kind are carried from a spot: the palace or the granary that is quickest to reach.
func drop_for(from: Vector2, r: String) -> Bld:
	var best := find("istana")
	if best == null or r == "emas":
		return best
	var bt := path_time(from, door(best))
	for b in blds:
		if b.id == "gudang":
			var t := path_time(from, door(b))
			if t < bt:
				bt = t
				best = b
	return best

func _by_road(b: Bld) -> bool:
	for di in range(-1, b.w() + 1):
		for dj in range(-1, b.d() + 1):
			var edge_i := di == -1 or di == b.w()
			var edge_j := dj == -1 or dj == b.d()
			if edge_i == edge_j:
				continue   # inside the footprint, or a corner
			var o: Bld = occ.get(Vector2i(b.i + di, b.j + dj), null)
			if o != null and o.id == "jalan":
				return true
	return false

func _refresh_routes() -> void:
	for b in blds:
		b.road = _by_road(b)
		var r := out_res(b)
		if b.id == "pemburu":
			r = "daging"
		if r == "":
			continue
		var from := door(b)
		if D.B[b.id].get("fell", false):
			var t := find_tree(b)
			if t.x >= 0:
				var st := tree_stand(t, 0)
				from = Vector2(st.x + 0.5, st.y + 0.5)
		b.drop = drop_for(from, r)
		b.trip = path_time(from, door(b.drop)) if b.drop != null else 0.0

func out_res(b: Bld) -> String:
	for k: String in D.B[b.id].get("out", {}):
		return k
	return ""

## One finished batch (or, for woodcutters, one load of logs).
func batch(b: Bld) -> float:
	var def: Dictionary = D.B[b.id]
	var r := out_res(b)
	if r == "":
		return 0.0
	var m := D.per_worker(b.id, b.lvl) if def.get("fell", false) else D.level_mult(b.lvl)
	return float(def["out"][r]) * m * bonus(b)

# --- a building's own stock: any resource, with a cap per resource ---

## How much of a resource the building holds (its product when no resource is named).
func stock_of(b: Bld, r := "") -> float:
	if r == "":
		r = out_res(b)
	return float(b.stock.get(r, 0.0))

## How much of a resource fits in the building: a few batches of its product, a few cycles of each ingredient.
func stock_cap(b: Bld, r := "") -> float:
	var def: Dictionary = D.B[b.id]
	if r == "" or r == out_res(b):
		return batch(b) * D.STOCK_BATCHES
	if def.get("in", {}).has(r):
		return float(def["in"][r]) * D.STOCK_BATCHES * D.level_mult(b.lvl)
	return 0.0

## Put goods into the building's stock; returns what fitted.
func stock_put(b: Bld, r: String, n: float) -> float:
	var got := clampf(stock_cap(b, r) - stock_of(b, r), 0.0, n)
	if got > 0.0:
		b.stock[r] = stock_of(b, r) + got
	return got

## Take goods out of the building's stock; returns what was there to take.
func stock_take(b: Bld, r: String, n: float) -> float:
	var got := minf(n, stock_of(b, r))
	if got > 0.0:
		b.stock[r] = stock_of(b, r) - got
		if float(b.stock[r]) < 0.01:
			b.stock.erase(r)
	return got

# --- ingredients: a recipe is D.B[id]["in"] -> D.B[id]["out"] ---

## True when the ingredients for one batch are at hand: in the building's own stock, or else in the town's stores.
func has_inputs(b: Bld) -> bool:
	var need: Dictionary = D.B[b.id].get("in", {})
	if need.is_empty():
		return true
	var local := true
	for r: String in need:
		if stock_of(b, r) < float(need[r]):
			local = false
	return local or afford(need)

## Use up the ingredients for one batch (the building's own stock first).
func use_inputs(b: Bld) -> void:
	var need: Dictionary = D.B[b.id].get("in", {})
	if need.is_empty():
		return
	for r: String in need:
		if stock_of(b, r) < float(need[r]):
			pay(need)
			return
	for r: String in need:
		stock_take(b, r, float(need[r]))

# --- carrying: every trip is (from building, to building, resource, amount) ---

## A carrier picks goods up. From a store (palace, granary) they come out of the town's stores, anywhere else out of
## the building's own stock. Returns what the carrier got.
func pickup(from: Bld, r: String, n: float) -> float:
	if from == null:
		return 0.0
	if D.is_store(from.id):
		var got := minf(n, float(res.get(r, 0.0)))
		res[r] = float(res.get(r, 0.0)) - got
		if got > 0.0:
			changed.emit()
		return got
	return stock_take(from, r, n)

## A carrier puts goods down. At a store they join the town's stores (and count as the source's delivery);
## at any other building they go into its own stock, and what does not fit goes on to the stores.
func dropoff(from: Bld, to: Bld, r: String, n: float, at: Vector3) -> void:
	if to != null and blds.has(to) and not D.is_store(to.id):
		n -= stock_put(to, r, n)
		if n < 0.01:
			changed.emit()
			return
	deliver(from, r, n, at)

## Goods have reached the town's stores.
func deliver(b: Bld, r: String, n: float, at: Vector3) -> void:
	var got := add(r, n, at)
	if b != null:
		b.del_day += got
	changed.emit()

## What the villagers do at this time of day: "work", "evening" (free time before bed) or "sleep".
## The times are fractions of a day in data.gd, so they hold for any day length.
func phase() -> String:
	var t: float = sky.t
	if t >= D.WAKE_AT or t < D.WORK_END:
		return "work"
	return "evening" if t < D.SLEEP_AT else "sleep"

## Why a work site is making nothing right now ("" = it is working). One place decides; panels, markers and
## the villagers' animation all read b.idle_reason.
func idle_reason(b: Bld) -> String:
	var def: Dictionary = D.B[b.id]
	if b.slots <= 0:
		return ""
	if b.workers <= 0:
		return "no_worker"
	if def.get("fell", false) and b.no_tree:
		return "no_tree"
	var r := out_res(b)
	if r != "" and def.has("cycle") and stock_of(b) >= stock_cap(b) - 0.01:
		return "store_full" if (r != "emas" and float(res[r]) >= cap - 0.5) else "stock_full"
	if phase() != "work":
		return "asleep" if phase() == "sleep" else "evening"
	if b.prog >= 0.999 and not has_inputs(b):
		return "no_input"
	return ""

## What holds a working site back: hunger, a long walk to storage, no path at the door.
func work_hint(b: Bld) -> String:
	if b.slots <= 0 or b.workers <= 0:
		return ""
	if hungry:
		return "hungry"
	if is_far(b):
		return "far"
	if out_res(b) != "" and not b.road:
		return "no_road"
	return ""

## Goods per minute reaching storage while the crew is at work: making them plus carrying them.
func arrives(b: Bld) -> float:
	var def: Dictionary = D.B[b.id]
	if b.workers <= 0 or out_res(b) == "":
		return 0.0
	var wf := 0.5 if hungry else 1.0
	var haul := 2.0 * b.trip + D.HANDLE
	if def.has("cycle"):
		return D.SLACK * batch(b) * b.workers * 60.0 / (float(def["cycle"]) * b.slots / wf + haul)
	if def.get("fell", false) and not b.no_tree:
		return D.SLACK * batch(b) * b.workers * 60.0 / (D.CHOP_TIME / wf + haul)
	return 0.0

## Share of the crew's time that goes into making rather than carrying (1 = storage next door).
func haul_eff(b: Bld) -> float:
	var def: Dictionary = D.B[b.id]
	var work: float = float(def["cycle"]) * b.slots if def.has("cycle") else D.CHOP_TIME
	return work / (work + 2.0 * b.trip + D.HANDLE)

## True when carrying costs this site so much of its day that a road or a nearer store would clearly help.
func is_far(b: Bld) -> bool:
	if out_res(b) == "" or b.drop == null:
		return false
	if D.B[b.id].get("fell", false):
		return b.trip > D.FAR_TRIP   # woodcutters always walk to the trees; only a long way counts
	return haul_eff(b) < D.FAR_EFF

## Goods per minute reaching storage averaged over day and night (the recorded figure when there is one).
func day_rate(b: Bld) -> float:
	if b.workers <= 0:
		return 0.0
	if b.del_avg >= 0.0:
		return b.del_avg
	if b.id == "pemburu":
		return b.workers * 4.0 * D.per_worker(b.id, b.lvl)
	return arrives(b) * D.DAY_FRAC * 0.95

# ---------- trees and clearings ----------
# Woodcutters fell real tiles of jungle. A cleared tile can be walked on and paved; left unpaved it grows back.

## A tile of trees a camp can reach: the nearest one at the jungle's edge within D.CHOP_RANGE.
func find_tree(b: Bld) -> Vector2i:
	if b.tree.x >= 0 and is_tree(b.tree.x, b.tree.y) and tree_stand(b.tree, 0).x >= 0:
		return b.tree
	var c := Vector2(b.i + b.w() * 0.5, b.j + b.d() * 0.5)
	var best := Vector2i(-1, -1)
	var bd := 1e9
	var r := int(ceil(D.CHOP_RANGE))
	for j in range(b.j - r, b.j + r + 2):
		for i in range(b.i - r, b.i + r + 2):
			if not is_tree(i, j):
				continue
			var t := Vector2i(i, j)
			var d := Vector2(i + 0.5, j + 0.5).distance_to(c)
			if d > D.CHOP_RANGE:
				continue
			if tree_hp.has(t):
				d -= 1.5   # finish a tile that is already half cut
			if d < bd and tree_stand(t, 0).x >= 0:
				bd = d
				best = t
	b.tree = best
	b.no_tree = best.x < 0
	return best

## A free tile beside a tile of trees where a woodcutter can stand (k picks among them); (-1, -1) if none.
func tree_stand(t: Vector2i, k: int) -> Vector2i:
	var ok: Array[Vector2i] = []
	for d: Vector2i in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
		var n := t + d
		if n.x < 0 or n.y < 0 or n.x >= Terrain.N or n.y >= Terrain.N:
			continue
		if not is_tree(n.x, n.y) and walk_ok(n.x, n.y) and not is_solid(n):
			ok.append(n)
	return ok[k % ok.size()] if not ok.is_empty() else Vector2i(-1, -1)

## One load of logs has been cut from a tile; the trees fall when the last load is taken. True if they fell.
func chop(t: Vector2i) -> bool:
	var left := int(tree_hp.get(t, D.TREE_CHOPS)) - 1
	if left > 0:
		tree_hp[t] = left
		return false
	tree_hp.erase(t)
	_fell(t.x, t.y)
	cleared[t] = D.regrow_secs()
	recompute()
	return true

func _tick_clearings(dt: float) -> void:
	var grown: Array[Vector2i] = []
	for t: Vector2i in cleared.keys():
		if occ.has(t):
			cleared[t] = D.regrow_secs()   # paved: nothing grows; lifting the path starts the wait again
			continue
		cleared[t] = float(cleared[t]) - dt
		if float(cleared[t]) <= 0.0:
			cleared.erase(t)
			_regrow(t.x, t.y)
			grown.append(t)
	if not grown.is_empty():
		recompute()
		if agents:
			agents.unstick(grown)

func _regrow_all() -> void:
	for t: Vector2i in cleared.keys():
		_regrow(t.x, t.y)
	cleared.clear()
	tree_hp.clear()

# ---------- terrain hooks ----------
# The felling and ore-deposit API lives in terrain.gd (another branch). Each hook uses it when it is there.
# FALLBACK (delete at merge): without that API cleared tiles are only remembered in _fb_cleared, nothing changes
# on screen, and a mine may stand on any free ground beside the jungle.
var _fb_cleared := {}

func is_tree(i: int, j: int) -> bool:
	if terrain.has_method("is_tree"):
		return terrain.call("is_tree", i, j)
	return terrain.tile(i, j) == Terrain.JUNGLE and not _fb_cleared.has(Vector2i(i, j)) and i >= 2 and j >= 2 and i < Terrain.N - 2 and j < Terrain.N - 2   # FALLBACK

func is_cleared(i: int, j: int) -> bool:
	if terrain.has_method("is_cleared"):
		return terrain.call("is_cleared", i, j)
	return _fb_cleared.has(Vector2i(i, j))   # FALLBACK

func _fell(i: int, j: int) -> void:
	if terrain.has_method("fell"):
		terrain.call("fell", i, j)
	else:
		_fb_cleared[Vector2i(i, j)] = true   # FALLBACK

func _regrow(i: int, j: int) -> void:
	if terrain.has_method("regrow"):
		terrain.call("regrow", i, j)
	else:
		_fb_cleared.erase(Vector2i(i, j))   # FALLBACK

func road_ok(i: int, j: int) -> bool:
	if terrain.has_method("road_ok"):
		return terrain.call("road_ok", i, j)
	return terrain.buildable(i, j) or _fb_cleared.has(Vector2i(i, j))   # FALLBACK

func walk_ok(i: int, j: int) -> bool:
	return terrain.walkable(i, j) or _fb_cleared.has(Vector2i(i, j))   # the second half is FALLBACK

func _set_cleared(tiles: Array) -> void:
	if terrain.has_method("set_cleared"):
		terrain.call("set_cleared", tiles)
	else:
		_fb_cleared.clear()   # FALLBACK
		for e: Array in tiles:
			_fb_cleared[Vector2i(int(e[0]), int(e[1]))] = true

## May a mine stand with its top-left corner on this tile?
func ore_ok(i: int, j: int, ignore: Bld = null) -> bool:
	if ignore != null and ignore.i == i and ignore.j == j:
		return true
	for dj in 2:
		for di in 2:
			var t := Vector2i(i + di, j + dj)
			if occ.has(t) and occ[t] != ignore:
				return false
	if terrain.has_method("deposit_at"):
		return terrain.call("deposit_at", i, j)
	# FALLBACK: any free ground touching the jungle
	var edge := false
	for dj in range(-1, 3):
		for di in range(-1, 3):
			var inside := di >= 0 and di < 2 and dj >= 0 and dj < 2
			if inside and not terrain.buildable(i + di, j + dj):
				return false
			if not inside and terrain.tile(i + di, j + dj) == Terrain.JUNGLE:
				edge = true
	return edge

func bonus(b: Bld) -> float:
	var m := 1.0 + b.boost
	if b.id == "sawah":
		m += hero_bonus("timah")
	elif b.id == "kedai":
		m += hero_bonus("meilan")
	return m

## What the crew makes per minute while everyone is at their post (before anything is carried away).
func rate(b: Bld) -> Dictionary:
	var def: Dictionary = D.B[b.id]
	var out := {}
	var r := out_res(b)
	if r == "" or b.slots <= 0:
		return out
	var wf := 0.5 if hungry else 1.0
	if def.has("cycle"):
		out[r] = float(b.workers) / b.slots * 60.0 / float(def["cycle"]) * batch(b) * wf
	elif def.get("fell", false) and not b.no_tree:
		out[r] = b.workers * 60.0 / D.CHOP_TIME * batch(b) * wf
	return out

func tax_rate() -> float:
	return pop * 0.55 * (0.6 + 0.4 * istana_lvl()) * (1.0 + seri * 0.01)

func _unlock_heroes() -> void:
	for h: String in D.HERO_ORDER:
		if hero_lvl(h) > 0:
			continue
		var u: String = D.HEROES[h]["unlock"]
		var ok := u == "start" or (u == "istana4" and istana_lvl() >= 4) or (u != "istana4" and find(u) != null)
		if ok:
			heroes[h] = 1
			if not loading:
				toast.emit("★ " + L.t("h_" + h), 2)
			if agents:
				agents.sync()

func hero_up(h: String) -> bool:
	var lv := hero_lvl(h)
	if lv <= 0 or lv >= D.HERO_MAX:
		return false
	var c := D.hero_cost(lv)
	if not afford(c):
		return false
	pay(c)
	heroes[h] = lv + 1
	recompute()
	return true

func train() -> String:
	if find("gelanggang") == null:
		return L.t("need_troops")
	if train_t >= 0.0:
		return L.t("training")
	if troops >= troop_cap:
		return L.t("limit")
	if free_pop <= 0 and pop - troops <= 1:
		return L.t("no_free_pop")
	if not afford(train_cost()):
		return L.t("not_enough")
	pay(train_cost())
	train_t = 12.0
	return ""

func train_cost() -> Dictionary:
	var c := {"padi": 40 + troops * 15, "emas": 25 + troops * 15}
	if troops >= D.TIN_FROM:
		c["timah"] = D.TIN_TRAIN   # tin for the keris and spearheads of a growing guard
	return c

# ---------- quests ----------

func quest_progress() -> Array:
	if quest >= D.QUESTS.size():
		return [1, 1]
	var q: Array = D.QUESTS[quest]
	var cur := 0
	match q[1]:
		"build": cur = count(q[2])
		"pop": cur = pop
		"stat": cur = int(stats[q[2]])
		"istana": cur = istana_lvl()
		"troops": cur = troops
		"herolvl":
			for h: String in heroes:
				cur = maxi(cur, int(heroes[h]))
		"seri": cur = seri
		"have": cur = int(res[q[2]])
	return [mini(cur, int(q[3])), int(q[3])]

func claim_quest() -> void:
	if not quest_ok or quest >= D.QUESTS.size():
		return
	var rew: Dictionary = (D.QUESTS[quest] as Array)[4]
	var ist := find("istana")
	for k: String in rew:
		res[k] = float(res[k]) + float(rew[k])
		floater.emit(ist.center() + Vector3(randf_range(-1, 1), 1.5, randf_range(-1, 1)), "+%d" % int(rew[k]), k)
	quest += 1
	quest_ok = false
	changed.emit()

# ---------- trade ----------

func make_deals(kind: String) -> Array:
	var pel := find("pelabuhan")
	var n := 2 + pel.lvl
	var mult := (1.0 + 0.1 * (pel.lvl - 1)) * (1.0 + hero_bonus("nakhoda")) * (1.0 + seri * 0.004)
	var deals: Array = []
	var pool: Array = []
	for r: String in D.RES:   # everything with a price can be sold
		if r != "emas" and RATES.has(r):
			pool.append(r)
	pool.sort_custom(func(a: String, b: String) -> bool: return float(res[a]) * float(RATES[a]) > float(res[b]) * float(RATES[b]))
	for k in n - 1:
		var r: String = pool[k % pool.size()]
		var q := int(clampf(float(res[r]) * randf_range(0.3, 0.6), 10.0, 40.0 + 25.0 * pel.lvl) / 5.0) * 5
		var price := q * float(RATES[r]) * mult * randf_range(0.9, 1.3) * (1.35 if (kind == "junk" and r == "rempah") else 1.0)
		deals.append({"give": {r: q}, "get": {"emas": int(round(price))}, "done": false})
	var br: String = ["kayu", "padi"][randi() % 2]
	var bq := 40 + 20 * pel.lvl
	deals.append({"give": {"emas": int(round(bq * float(RATES[br]) * 2.2))}, "get": {br: bq}, "done": false})
	return deals

func do_deal(k: int) -> bool:
	if ship.is_empty() or not ship.get("docked", false):
		return false
	var deal: Dictionary = (ship["deals"] as Array)[k]
	if deal["done"] or not afford(deal["give"]):
		return false
	pay(deal["give"])
	var pel := find("pelabuhan")
	for r: String in deal["get"]:
		add(r, float(deal["get"][r]), pel.center() + Vector3(0, 1.2, 1.5))
	deal["done"] = true
	stats["trades"] = int(stats["trades"]) + 1
	changed.emit()
	return true

# ---------- main loop ----------

## One frame. A long frame (a slow device, or the fast-forward used by the automated checks) is cut into steps of
## at most 0.2 s, so that the kampung keeps pace with the sky: a working day must stay a working day.
func _process(dt: float) -> void:
	var n := clampi(int(ceil(dt / 0.2)), 1, 4) if dt > 0.1 else 1
	var h := minf(dt / n, 0.2)
	for k in n:
		_step(h)
		agents.tick(h)

func _step(dt: float) -> void:
	var night := sky.is_night()
	if was_night and not night:
		day += 1
		_new_day()
		changed.emit()
	if night and not was_night:
		if (istana_lvl() >= 2 or find("gelanggang") != null) and (quest_id() == "q_tiger" or randf() < 0.6):
			tiger_cd = randf_range(6.0, 22.0)
	was_night = night
	_full_t -= dt
	_hungry_t -= dt
	# production
	var rainy := 1.2 if sky.raining else 1.0
	for b in blds:
		if b.pop_t < 1.0:
			b.pop_t = minf(1.0, b.pop_t + dt * 2.2)
			var e := 1.0 - b.pop_t
			var s := 1.0 + sin(b.pop_t * PI * 2.5) * 0.12 * e - 0.25 * e * e
			b.node.scale = Vector3(s, 1.0 + (1.0 - s) * 0.5 if b.pop_t > 0.4 else s, s)
		var def: Dictionary = D.B[b.id]
		# work goes on only while workers are at their posts (not at night, not while they carry goods away)
		# and stops when the site's own stock is full
		if b.slots > 0:
			b.idle_reason = idle_reason(b)
			b.hint = work_hint(b) if b.idle_reason == "" else ""
		if def.has("cycle") and b.active > 0 and stock_of(b) < stock_cap(b) - 0.01:
			var sp := float(b.active) / b.slots * (0.5 if hungry else 1.0)
			if b.id == "sawah" or b.id == "kebun":
				sp *= rainy
			b.prog += dt * sp / float(def["cycle"])
			if b.prog >= 1.0:
				if not has_inputs(b):
					b.prog = 1.0
				else:
					b.prog = 0.0
					use_inputs(b)
					b.stock[out_res(b)] = stock_of(b) + batch(b)
					changed.emit()
		if b.rice:
			_update_rice(b)
	# tax
	_tax_acc += tax_rate() / 60.0 * dt
	_tax_t += dt
	if _tax_t > 20.0:
		_tax_t = 0.0
		var n := floorf(_tax_acc)
		_tax_acc -= n
		if n >= 1.0:
			add("emas", n, find("istana").center() + Vector3(0, 2.2, 0))
			changed.emit()
	# food
	_food_acc += pop * D.EAT / 60.0 * dt
	if _food_acc >= 1.0:
		var need := floorf(_food_acc)
		_food_acc -= need
		for r: String in D.FOOD:
			var take := minf(need, float(res[r]))
			res[r] = float(res[r]) - take
			need -= take
		var hung := food() < 1.0
		if hung and not hungry and _hungry_t <= 0.0:
			_hungry_t = 60.0
			toast.emit(L.t("hungry"), 1)
		hungry = hung
		if not hung and _warn_t <= 0.0 and food_days() < D.FOOD_WARN_DAYS:
			_warn_t = 150.0
			toast.emit(L.t("food_low"), 1)
		changed.emit()
	_warn_t -= dt
	# hunger that lasts drives villagers away, one at a time
	if hungry and pop > D.MIN_POP:
		_starve_t += dt
		if _starve_t >= D.STARVE_FIRST:
			_starve_t -= D.STARVE_NEXT
			_leave("left_hungry")
	else:
		_starve_t = 0.0
	# so does having no bed
	if homeless > 0 and pop > D.MIN_POP:
		_homeless_t += dt
		if _homeless_t >= D.homeless_secs():
			_homeless_t -= D.HOMELESS_NEXT
			_leave("left_homeless")
	# growth: a newcomer needs a free bed and food in the stores
	_grow_t += dt
	if _grow_t > 13.0:
		_grow_t = 0.0
		if pop < pop_cap and homeless == 0 and not hungry and food() >= maxf(15.0, pop * D.EAT * D.GROW_FOOD_DAYS * DaySky.DAY_LEN / 60.0):
			pop += 1
			recompute(false)
	_clear_t += dt
	if _clear_t >= 1.0:
		_tick_clearings(_clear_t)
		_clear_t = 0.0
	# training
	if train_t >= 0.0:
		train_t -= dt
		if train_t < 0.0:
			troops = mini(troop_cap, troops + 1)
			recompute(false)
	# events
	if tiger_cd >= 0.0:
		tiger_cd -= dt
		if tiger_cd < 0.0 and not agents.has_foe():
			agents.spawn_tiger()
			toast.emit(L.t("tiger_warn"), 1)
			alert.emit(true)
	if istana_lvl() >= 3:
		raid_cd -= dt
		if raid_cd <= 0.0 and not agents.has_foe():
			raid_cd = randf_range(240.0, 380.0)
			agents.spawn_raid(1 + istana_lvl())
			toast.emit(L.t("raid_warn"), 1)
			alert.emit(true)
	kancil_cd -= dt
	if kancil_cd <= 0.0:
		kancil_cd = randf_range(150.0, 260.0)
		agents.spawn_kancil()
		toast.emit(L.t("kancil"), 2)
	_ship_tick(dt)
	# quests
	_quest_t += dt
	if _quest_t > 0.5:
		_quest_t = 0.0
		if quest < D.QUESTS.size() and not quest_ok:
			var p := quest_progress()
			if int(p[0]) >= int(p[1]):
				quest_ok = true
				toast.emit(L.t("quest_done"), 2)
				changed.emit()
	_save_t += dt
	if _save_t > 20.0:
		_save_t = 0.0
		save_game()

## Dawn: fold yesterday's deliveries into each site's day average (used for earnings while away).
func _new_day() -> void:
	for b in blds:
		if out_res(b) == "" and b.id != "pemburu":
			continue
		var per := b.del_day / (DaySky.DAY_LEN / 60.0)
		b.del_avg = per if b.del_avg < 0.0 else lerpf(b.del_avg, per, 0.6)
		b.del_day = 0.0

func quest_id() -> String:
	return (D.QUESTS[quest] as Array)[0] if quest < D.QUESTS.size() else ""

func _ship_tick(dt: float) -> void:
	var pel := find("pelabuhan")
	if pel == null:
		return
	if ship.is_empty():
		ship_cd -= dt
		if ship_cd <= 0.0:
			var kind := "junk" if randf() < 0.5 else "dhow"
			ship = {"kind": kind, "t": 0.0, "docked": false, "deals": make_deals(kind)}
			agents.ship_arrive(kind, pel)
	else:
		ship["t"] = float(ship["t"]) + dt
		if not ship["docked"] and float(ship["t"]) > 9.0:
			ship["docked"] = true
			toast.emit(L.t("ship_in", [L.t("ship_" + str(ship["kind"]))]), 2)
			ship_changed.emit()
		elif float(ship["t"]) > 9.0 + 80.0:
			ship = {}
			ship_cd = randf_range(80.0, 130.0)
			agents.ship_leave()
			toast.emit(L.t("ship_gone"), 0)
			ship_changed.emit()

# ---------- save / load ----------

func save_game() -> void:
	if SAVE_OFF:
		return
	var bl: Array = []
	for b in blds:
		bl.append([b.id, b.lvl, b.i, b.j, b.variant, snappedf(b.prog, 0.01), b.workers, b.res, b.stock, snappedf(b.del_avg, 0.01)])
	var cl: Array = []
	for t: Vector2i in cleared:
		cl.append([t.x, t.y, int(cleared[t])])
	var d := {"v": 1, "res": res, "pop": pop, "troops": troops, "heroes": heroes, "quest": quest, "stats": stats, "day": day,
		"cleared": cl,
		"blds": bl, "t": sky.t, "time": Time.get_unix_time_from_system(), "won": won, "lang": L.lang}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))
		f.close()

func load_game() -> bool:
	if SAVE_OFF:
		return false
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var txt := FileAccess.get_file_as_string(SAVE_PATH)
	var d = JSON.parse_string(txt)
	if typeof(d) != TYPE_DICTIONARY or not d.has("blds"):
		return false
	loading = true
	res = {}
	for r: String in D.RES:
		res[r] = float((d["res"] as Dictionary).get(r, 0.0))
	pop = int(d["pop"])
	troops = int(d.get("troops", 0))
	heroes = {}
	for h: String in d["heroes"]:
		if D.HEROES.has(h):
			heroes[h] = int(d["heroes"][h])
	quest = int(d["quest"])
	for s: String in d["stats"]:
		stats[s] = int(d["stats"][s])
	day = int(d.get("day", 1))
	won = bool(d.get("won", false))
	sky.t = float(d.get("t", 0.36))
	var away := maxf(0.0, minf(Time.get_unix_time_from_system() - float(d.get("time", 0.0)), 4.0 * 3600.0))
	_regrow_all()
	var cl: Array = []
	for e: Array in d.get("cleared", []):
		if float(e[2]) > away:   # the jungle kept growing while the player was away
			cl.append([int(e[0]), int(e[1])])
			cleared[Vector2i(int(e[0]), int(e[1]))] = float(e[2]) - away
	_set_cleared(cl)
	var legacy := false
	for e: Array in d["blds"]:
		if not D.B.has(e[0]):
			continue
		var b := place(e[0], int(e[2]), int(e[3]), true)
		b.lvl = int(e[1])
		b.variant = int(e[4])
		b.prog = float(e[5])
		if e.size() > 9:
			b.workers = int(e[6])
			b.res = int(e[7])
			if typeof(e[8]) == TYPE_DICTIONARY:
				for r: String in e[8]:
					if D.RES.has(r) and float(e[8][r]) > 0.0:
						b.stock[r] = float(e[8][r])
			b.del_avg = float(e[9])
		else:
			legacy = true   # a save from before workers were deployed by hand
		_make_node(b)
	loading = false
	if find("istana") == null:
		return false
	recompute()
	if legacy:
		auto_staff()
	# what the kampung earned while the player was away (half speed, up to 4 hours)
	# (each site counts with what it really delivered per minute over its recent days and nights)
	if away > 90.0:
		var gain := {}
		for b in blds:
			var k := "daging" if b.id == "pemburu" else out_res(b)
			if k == "" or D.B[b.id].has("in"):
				continue
			gain[k] = float(gain.get(k, 0.0)) + day_rate(b) * away / 60.0 * 0.5
		gain["emas"] = float(gain.get("emas", 0.0)) + tax_rate() * away / 60.0 * 0.5
		var eaten := pop * D.EAT * away / 60.0 * 0.5
		gain["padi"] = float(gain.get("padi", 0.0)) - eaten
		offline_gain = {}
		for k: String in gain:
			var before: float = res[k]
			var after := maxf(0.0, before + float(gain[k]))
			if k != "emas":
				after = minf(after, maxf(before, float(cap)))
			res[k] = after
			if absf(after - before) >= 1.0:
				offline_gain[k] = int(round(after - before))
	return true

func reset_game() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.open("user://").remove("kampung.json")
	agents.clear_all()
	new_game()
	sky.t = 0.36
	recompute()
