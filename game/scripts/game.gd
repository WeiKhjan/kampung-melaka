class_name Game
extends Node3D
## The simulation: resources, buildings, villagers' jobs, quests, events and saving.

signal changed
signal toast(text: String, kind: int)
signal floater(pos: Vector3, text: String, kind: String)
signal ship_changed
signal alert(on: bool)
signal celebrate

const SAVE_PATH := "user://kampung.json"
static var SAVE_OFF := false
const RATES := {"rempah": 3.2, "daging": 1.1, "ikan": 0.8, "padi": 0.55, "kayu": 0.45}

class Bld:
	var uid := 0
	var id := ""
	var lvl := 1
	var i := 0
	var j := 0
	var rot := 0.0
	var variant := 0
	var prog := 0.0
	var workers := 0
	var slots := 0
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
var free_pop := 0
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
var offline_gain := {}
var won := false
var loading := false
var settled := false   # a place has been chosen: only then is there something to save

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
	settled = load_game()
	if not settled:
		new_game()
	recompute()

func new_game() -> void:
	for b in blds.duplicate():
		_unseat(b)
		_remove_node(b)
	blds.clear()
	occ.clear()
	res = {"padi": 80.0, "ikan": 20.0, "daging": 0.0, "kayu": 120.0, "rempah": 0.0, "emas": 40.0}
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
	for id: String in ["istana", "rumah"]:
		var at: Array = Terrain.site()[id]
		place(id, at[0], at[1], true)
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
	return float(res["padi"]) + float(res["ikan"]) + float(res["daging"])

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
	for dj in sz.y:
		for di in sz.x:
			var t := Vector2i(i + di, j + dj)
			if not terrain.buildable(t.x, t.y):
				return "cant_place"
			if occ.has(t) and occ[t] != ignore:
				return "cant_place"
	var def: Dictionary = D.B[id]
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
		recompute()
		if not free:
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

func _unseat(b: Bld) -> void:
	for dj in b.d():
		for di in b.w():
			occ.erase(Vector2i(b.i + di, b.j + dj))
			terrain.set_tufts(b.i + di, b.j + dj, true)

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
	b.lvl += 1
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

func demolish(b: Bld) -> void:
	if b.id == "istana":
		return
	var back := D.cost(b.id, 0)
	for k: String in back:
		add(k, floor(float(back[k]) * 0.5))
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

func recompute() -> void:
	pop_cap = 0
	cap = 250
	troop_cap = 0
	seri = 0
	for jj in Terrain.N:
		for ii in Terrain.N:
			var t := Vector2i(ii, jj)
			grid.set_point_solid(t, not terrain.walkable(ii, jj) or is_solid(t))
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
	var avail := pop - troops
	for b in blds:
		var def: Dictionary = D.B[b.id]
		b.slots = int(def.get("workers", 0))
		b.workers = mini(b.slots, maxi(0, avail))
		avail -= b.workers
		b.boost = 0.0
		if b.id in ["sawah", "kebun", "kandang"]:
			for p in perigi:
				if p.center().distance_to(b.center()) < 4.2:
					b.boost = maxf(b.boost, 0.05 + 0.05 * p.lvl)
	free_pop = maxi(0, avail)
	if agents:
		agents.sync()
	changed.emit()

func bonus(b: Bld) -> float:
	var m := 1.0 + b.boost
	if b.id == "sawah":
		m += hero_bonus("timah")
	elif b.id == "kedai":
		m += hero_bonus("meilan")
	return m + site_mod(b.id)

## What the chosen place adds to (or takes from) a trade: a building id, or "trade" for harbour deals.
func site_mod(k: String) -> float:
	return float((Terrain.site()["mods"] as Dictionary).get(k, 0.0))

## Output per minute for the info panel.
func rate(b: Bld) -> Dictionary:
	var def: Dictionary = D.B[b.id]
	var out := {}
	if def.has("cycle") and b.slots > 0:
		var f := float(b.workers) / b.slots * 60.0 / float(def["cycle"]) * float(D.LVL_OUT[b.lvl]) * bonus(b)
		for k: String in def["out"]:
			out[k] = float(def["out"][k]) * f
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
	return {"padi": 40 + troops * 15, "emas": 25 + troops * 15}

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
	var mult := (1.0 + 0.1 * (pel.lvl - 1)) * (1.0 + hero_bonus("nakhoda")) * (1.0 + seri * 0.004) * (1.0 + site_mod("trade"))
	var deals: Array = []
	var pool: Array = ["rempah", "padi", "ikan", "daging", "kayu"]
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

func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	var night := sky.is_night()
	if was_night and not night:
		day += 1
		changed.emit()
	if night and not was_night:
		if (istana_lvl() >= 2 or find("gelanggang") != null) and (quest_id() == "q_tiger" or randf() < float(Terrain.site()["tiger"])):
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
		if def.has("cycle") and b.workers > 0:
			var sp := float(b.workers) / b.slots * (0.5 if hungry else 1.0)
			if b.id == "sawah" or b.id == "kebun":
				sp *= rainy
			b.prog += dt * sp / float(def["cycle"])
			if b.prog >= 1.0:
				if def.has("in") and not afford(def["in"]):
					b.prog = 1.0
				else:
					b.prog = 0.0
					if def.has("in"):
						pay(def["in"])
					var k := 0
					for r: String in def["out"]:
						add(r, float(def["out"][r]) * float(D.LVL_OUT[b.lvl]) * bonus(b), b.center() + Vector3(0.3 * k, 1.3, 0))
						k += 1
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
		changed.emit()
	# growth
	_grow_t += dt
	if _grow_t > 13.0:
		_grow_t = 0.0
		if pop < pop_cap and food() > 15.0:
			pop += 1
			recompute()
	# training
	if train_t >= 0.0:
		train_t -= dt
		if train_t < 0.0:
			troops = mini(troop_cap, troops + 1)
			recompute()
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

## The place the save was settled in (saves from before there was a choice are at the river mouth).
static func saved_site() -> int:
	if SAVE_OFF or not FileAccess.file_exists(SAVE_PATH):
		return 0
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	return int(d.get("site", 0)) if typeof(d) == TYPE_DICTIONARY else 0

func save_game() -> void:
	if SAVE_OFF or not settled:
		return
	var bl: Array = []
	for b in blds:
		bl.append([b.id, b.lvl, b.i, b.j, b.variant, snappedf(b.prog, 0.01)])
	var d := {"v": 1, "site": Terrain.site_id, "res": res, "pop": pop, "troops": troops, "heroes": heroes, "quest": quest, "stats": stats, "day": day,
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
	if int(d.get("site", 0)) != Terrain.site_id:
		return false   # started with --site=N: another place, another game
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
	for e: Array in d["blds"]:
		if not D.B.has(e[0]):
			continue
		var b := place(e[0], int(e[2]), int(e[3]), true)
		b.lvl = int(e[1])
		b.variant = int(e[4])
		b.prog = float(e[5])
		_make_node(b)
	loading = false
	if find("istana") == null:
		return false
	recompute()
	# what the kampung earned while the player was away (half speed, up to 4 hours)
	var away := minf(Time.get_unix_time_from_system() - float(d.get("time", 0.0)), 4.0 * 3600.0)
	if away > 90.0:
		var gain := {}
		for b in blds:
			var r := rate(b)
			for k: String in r:
				if D.B[b.id].has("in"):
					continue
				gain[k] = float(gain.get(k, 0.0)) + float(r[k]) * away / 60.0 * 0.5
			if b.id == "pemburu":
				gain["daging"] = float(gain.get("daging", 0.0)) + b.workers * 5.0 * float(D.LVL_OUT[b.lvl]) * bonus(b) * away / 60.0 * 0.5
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
