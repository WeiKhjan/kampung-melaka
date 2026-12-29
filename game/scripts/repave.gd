class_name Repave
extends Node3D
## Rearranging the town: every path is taken up at once and kept, the player moves the buildings about, and the
## planner then paves the town anew as it stands (Planner.village). From the town planner's sheet (RepaveUI).
##
## Nothing is lost by it. What is taken up lies by the Palace as the kampung's road stock, so many tiles of each level:
##   * a path laid while there is stock, by the plan or by hand, is taken from the stock and costs nothing (Game.place);
##     it keeps the level it had. Only what a plan needs beyond the stock is paid for, at the usual price (D.cost);
##   * the plan lays the best paving where most people pass: on the trunks by the Palace and the bazaar;
##   * right after the taking up it can all be put back exactly as it lay, for as long as nothing of the stock has been
##     used or returned and nothing stands on any of those tiles;
##   * "return the rest" gives back what pulling down a path gives: half of what it cost to lay.
## A path beneath a gate or an archway stays where it is: the gate stands on it (Game.under). Bridges are the land's own.
##
## While the roads are up life goes on. Nothing in the game needs a path: people walk on the ground at their plain pace
## (Game.speed_at), so goods take longer to come in and that is all. What a path is otherwise good for is kept meanwhile:
## the paving still counts for the kampung's seri, the forest does not come back over the lanes it lay on, and no building
## is told that it has no road.
##
## Saved with the kampung under "repave", only while there is stock: a save without it is a kampung with nothing kept.

const WAVE := 1.5          # seconds the lifting takes to run from the Palace to the edge of the town
const SLAB := 0.45         # seconds a lifted slab is in the air
const MOST_SLABS := 48
const LVL_COL := [Color(0.6, 0.5, 0.38), Color(0.72, 0.66, 0.55), Color(0.8, 0.74, 0.62), Color(0.72, 0.38, 0.27)]

var g: Game
var stock: Array[int] = [0, 0, 0, 0]   # tiles kept, by level (1..3)
var beds := {}             # Vector2i -> [level, look]: where the paths lay that were taken up, while paving is kept
var whole := false         # everything taken up is still in the stock: it can be put back as it lay
var want := {}             # Vector2i -> the level the plan being laid has chosen for that tile
var lifting := {}          # Vector2i -> level: gone already, but still to be seen on the ground until the wave has passed (Look)
var veiled := {}           # Vector2i -> true: laid again already, but not yet to be seen (Look)
var waves := 0             # waves that have run (review)
var _wave: Array = []      # [after so many seconds, tile, level, coming (true) or going]
var _wave_t := 0.0
var _tick := 0
var _slabs: Array = []     # [age, where, level, coming]
var _slab_mm: MultiMeshInstance3D
var _pile: MeshInstance3D
var _pile_key := ""
var _look_at := 0

func _init(game: Game) -> void:
	g = game
	set_process(false)

func clear() -> void:
	stock = [0, 0, 0, 0]
	beds.clear()
	whole = false
	want.clear()
	lifting.clear()
	veiled.clear()
	_wave.clear()
	_slabs.clear()
	_show_pile()

# ---------- the stock ----------

func kept() -> int:
	return stock[1] + stock[2] + stock[3]

func up() -> bool:
	return kept() > 0

## What the kept paving is worth to the kampung's seri, as it was on the ground (Game.recompute).
func paved() -> int:
	return stock[2] + 2 * stock[3]

## The paths that can be taken up: all but those a gate or an archway stands on.
func loose() -> Array[Game.Bld]:
	var out: Array[Game.Bld] = []
	for b in g.blds:
		if b.id == "jalan" and g.under.get(Vector2i(b.i, b.j), null) != b:
			out.append(b)
	return out

## How many of each level that would be: [_, level 1, level 2, level 3].
func count_loose() -> Array[int]:
	var n: Array[int] = [0, 0, 0, 0]
	for b in loose():
		n[clampi(b.lvl, 1, 3)] += 1
	return n

## Does a path laid on this tile come out of the stock? Any does while there is stock, but one the plan being laid has
## counted as new: that one is paid for, and the paving kept goes where the plan wants it.
func from_stock(t := Vector2i(-1, -1)) -> bool:
	return up() and int(want.get(t, 1)) > 0

## What one more path costs now (on this tile): nothing if it comes out of the stock.
func road_cost(t := Vector2i(-1, -1)) -> Dictionary:
	return {} if from_stock(t) else g.bill(D.cost("jalan", 0))

## What so many paths cost now: the stock first, the usual price for the rest (Game.bill: beams first, where there are
## some to spare; so the sheet shows what will really be taken).
func cost_for(n: int) -> Dictionary:
	var one: Dictionary = D.cost("jalan", 0)
	var out := {}
	for r: String in one:
		out[r] = int(one[r]) * maxi(0, n - kept())
	return g.bill(out)

## A path is being laid on this tile out of the stock: the level it gets (Game.place; only if from_stock(t)).
func lay(t: Vector2i) -> int:
	var lvl := int(want.get(t, 0))
	want.erase(t)
	if lvl < 1 or lvl > 3 or stock[lvl] <= 0:
		lvl = 1 if stock[1] > 0 else (2 if stock[2] > 0 else 3)   # by hand: the plain paving first, the best is kept for the plan
	stock[lvl] -= 1
	whole = false
	if not up():
		_done()
	_show_pile()
	return lvl

## Undo of a path laid by hand (Laying, Game.take_back): remember() before the first is laid, unlay() for each that is
## taken up again. The paving is kept as it was, and so is where it lay.
func remember() -> Dictionary:
	return {"beds": beds.duplicate(), "whole": whole}

func unlay(lvl: int, was: Dictionary) -> void:
	stock[clampi(lvl, 1, 3)] += 1
	if beds.is_empty():
		beds = (was.get("beds", {}) as Dictionary).duplicate()
	whole = bool(was.get("whole", false)) and beds.size() == kept()
	_show_pile()

## Nothing is kept any more: the lanes that were are forgotten, and the ground they lay on is ground like any other.
func _done() -> void:
	beds.clear()
	want.clear()
	whole = false

# ---------- taking up, putting back, returning ----------

## Every path is taken up and kept. Returns how many.
func take_up() -> int:
	var list := loose()
	if list.is_empty():
		return 0
	g.plan_q.clear()   # (a plan half laid is laid no further)
	want.clear()
	var fresh := not up()
	if fresh:
		beds.clear()
	var home := _home()
	var far := 0.01
	for b in list:
		far = maxf(far, Vector2(b.i + 0.5, b.j + 0.5).distance_to(home))
	_begin_wave()
	for b in list:
		var t := Vector2i(b.i, b.j)
		var lvl := clampi(b.lvl, 1, 3)
		stock[lvl] += 1
		beds[t] = [lvl, b.variant]
		lifting[t] = lvl
		veiled.erase(t)
		_wave.append([Vector2(t.x + 0.5, t.y + 0.5).distance_to(home) / far * WAVE, t, lvl, false])
		g.haz.forget(b)
		g._unseat(b)
		g._remove_node(b)
		g.blds.erase(b)
	for b in list:
		g._rejoin(b)   # (a garden path that ran up to a road ends there now)
	whole = fresh
	_sort_wave()
	_show_pile()
	g.recompute()
	g.toast.emit(T.t("rp_taken", [list.size()]), 0)
	return list.size()

## Can it all be put back as it lay? Once something stands on one of the tiles it cannot, and that stays so.
func can_put_back() -> bool:
	if not whole or beds.size() != kept():
		whole = false
		return false
	for t: Vector2i in beds:
		if g.occ.has(t) or not g.road_ok(t.x, t.y):
			whole = false
			return false
	return true

## Every path back where it lay, at its level. Returns how many.
func put_back() -> int:
	if not can_put_back():
		return 0
	var home := _home()
	var far := 0.01
	for t: Vector2i in beds:
		far = maxf(far, Vector2(t.x + 0.5, t.y + 0.5).distance_to(home))
	_begin_wave()
	var n := 0
	var was := g.loading
	g.loading = true   # (as when a kampung is read: each is put down without the town being worked out anew)
	for t: Vector2i in beds:
		var e: Array = beds[t]
		var b := g.place("jalan", t.x, t.y, true, int(e[1]))
		b.lvl = int(e[0])
		g._make_node(b)
		lifting.erase(t)
		veiled[t] = true
		_wave.append([Vector2(t.x + 0.5, t.y + 0.5).distance_to(home) / far * WAVE * 0.7, t, b.lvl, true])
		n += 1
	g.loading = was
	for b in g.blds:
		if D.joins(b.id):
			g._refit(b)
	stock = [0, 0, 0, 0]
	_done()
	_sort_wave()
	_show_pile()
	g.recompute()
	g.toast.emit(T.t("rp_back_done", [n]), 2)
	return n

## What returning the rest of the stock gives: for each tile what pulling down a path gives (Game.demolish).
func worth() -> Dictionary:
	var one: Dictionary = D.cost("jalan", 0)
	var out := {}
	for r: String in one:
		out[r] = int(floor(float(one[r]) * 0.5)) * kept()
	return out

## The rest of the stock goes back to the stores. Returns what came in.
func give_back() -> Dictionary:
	var n := kept()
	var got := {}
	if n == 0:
		return got
	var one: Dictionary = D.cost("jalan", 0)
	for k in n:
		for r: String in one:
			got[r] = float(got.get(r, 0.0)) + g.add(r, floor(float(one[r]) * 0.5))
	stock = [0, 0, 0, 0]
	_done()
	_show_pile()
	g.recompute()
	g.toast.emit(T.t("rp_returned", [n]), 0)
	g.changed.emit()
	return got

# ---------- paving anew ----------

## The planner's lanes for the town as it stands, and what of the stock goes where: Planner.village() with
##   "lvl": tile -> level out of the stock (the best paving where most pass; 0: a new path, to be paid for),
##   "free": how many come from the stock, "cost": for the rest,
##   "left": [_, n1, n2, n3] what stays in the stock afterwards.
func plan() -> Dictionary:
	var p := Planner.village(g)
	var tiles: Array = p["tiles"]
	var busy: Dictionary = p["busy"]
	var rank: Array = []
	for k in tiles.size():
		rank.append([-int(busy.get(tiles[k], 0)), k])
	rank.sort()   # the busiest first; of equals, the nearer the Palace (the order of laying)
	var left: Array[int] = stock.duplicate()
	var lvl := {}
	var free := 0
	for e: Array in rank:
		var t: Vector2i = tiles[e[1]]
		var lv := 3 if left[3] > 0 else (2 if left[2] > 0 else (1 if left[1] > 0 else 0))
		if lv > 0:
			left[lv] -= 1
			free += 1
		lvl[t] = lv
	p["lvl"] = lvl
	p["free"] = free
	p["left"] = left
	p["cost"] = cost_for(tiles.size())
	return p

## The plan is laid, tile by tile, as the planner's other plans are: "" or why not.
func lay_plan(p: Dictionary) -> String:
	var why := g.plan_lay(p["tiles"])
	if why == "":
		want = (p["lvl"] as Dictionary).duplicate()
		g.plan_far = true   # (what was taken up on a bank without bridge or boat is laid there again)
	return why

# ---------- the save ----------

func save() -> Dictionary:
	var bl: Array = []
	for t: Vector2i in beds:
		bl.append([t.x, t.y, int(beds[t][0]), int(beds[t][1])])
	return {"stock": [stock[1], stock[2], stock[3]], "beds": bl, "whole": whole}

## (`moved`: a save from a smaller land, where every tile lies elsewhere: the paving is kept, where it lay is not.)
func load_from(d: Variant, moved := false) -> void:
	clear()
	_look_at = 0
	if typeof(d) != TYPE_DICTIONARY:
		return
	var st: Variant = (d as Dictionary).get("stock")
	if typeof(st) == TYPE_ARRAY and (st as Array).size() == 3:
		for k in 3:
			stock[k + 1] = maxi(0, int(st[k]))
	if not up():
		return
	var bl: Variant = (d as Dictionary).get("beds")
	if typeof(bl) == TYPE_ARRAY and not moved:
		for e: Variant in bl:
			if typeof(e) == TYPE_ARRAY and (e as Array).size() >= 3:
				beds[Vector2i(int(e[0]), int(e[1]))] = [clampi(int(e[2]), 1, 3), int(e[3]) if (e as Array).size() > 3 else 0]
	whole = bool((d as Dictionary).get("whole", false)) and beds.size() == kept()
	_show_pile()

# ---------- what is seen ----------

func _home() -> Vector2:
	var ist := g.find("istana")
	return g.door(ist) if ist != null else Vector2(Terrain.N * 0.5, Terrain.N * 0.5)

func _begin_wave() -> void:
	# (a wave still running is ended where it stands: what it had left is seen as it is)
	for e: Array in _wave:
		lifting.erase(e[1])
		veiled.erase(e[1])
	_wave.clear()
	_wave_t = 0.0
	_tick = Luck.usec()
	waves += 1
	set_process(true)

func _sort_wave() -> void:
	_wave.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	if g.terrain != null and g.terrain.look != null:
		g.terrain.look.touch()

## The wave, on the player's own clock (it runs as quickly at any speed of the game, and while it stands still).
func _process(_dt: float) -> void:
	var now := Luck.usec()
	var dt := minf((now - _tick) * 0.000001, 0.05)
	_tick = now
	_wave_t += dt
	var moved := false
	var n := 0
	while not _wave.is_empty() and float(_wave[0][0]) <= _wave_t:
		var e: Array = _wave.pop_front()
		var t: Vector2i = e[1]
		if e[3]:
			veiled.erase(t)
		else:
			lifting.erase(t)
		moved = true
		n += 1
		if not Prefs.low and _slabs.size() < MOST_SLABS and (n % 2 == 1 or _wave.size() < 8):
			_slabs.append([0.0, Vector3(t.x + 0.5, g.terrain.height(t.x + 0.5, t.y + 0.5), t.y + 0.5), int(e[2]), bool(e[3])])
		if (_wave.size() % 24) == 0:   # a soft sweeping as it goes, and the last stones set down
			g.sound.emit("ore_drop" if _wave.is_empty() else "broom", Vector3(t.x + 0.5, 0.1, t.y + 0.5))
	if moved and g.terrain != null and g.terrain.look != null:
		g.terrain.look.touch()
	for k in range(_slabs.size() - 1, -1, -1):
		_slabs[k][0] = float(_slabs[k][0]) + dt
		if float(_slabs[k][0]) >= SLAB:
			_slabs.remove_at(k)
	_draw_slabs()
	if _wave.is_empty() and _slabs.is_empty():
		set_process(false)

## The slabs in the air: each lifts off the ground, turns a little and is gone (or comes down, when they are put back).
func _draw_slabs() -> void:
	if _slabs.is_empty():
		if _slab_mm != null:
			_slab_mm.visible = false
		return
	if _slab_mm == null:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		var bm := BoxMesh.new()
		bm.size = Vector3(0.62, 0.05, 0.62)
		mm.mesh = bm
		mm.instance_count = MOST_SLABS
		var sm := StandardMaterial3D.new()
		sm.vertex_color_use_as_albedo = true
		sm.roughness = 1.0
		_slab_mm = MultiMeshInstance3D.new()
		_slab_mm.multimesh = mm
		_slab_mm.material_override = sm
		_slab_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_slab_mm)
	_slab_mm.visible = true
	var mm := _slab_mm.multimesh
	mm.visible_instance_count = _slabs.size()
	for k in _slabs.size():
		var e: Array = _slabs[k]
		var q := clampf(float(e[0]) / SLAB, 0.0, 1.0)
		if e[3]:
			q = 1.0 - q
		var size := 1.0 - q * q
		var at: Vector3 = e[1]
		var b := Basis(Vector3.UP, q * 1.4).scaled(Vector3(size, size, size))
		mm.set_instance_transform(k, Transform3D(b, at + Vector3(0, 0.06 + sin(q * PI * 0.6) * 0.55, 0)))
		mm.set_instance_color(k, LVL_COL[int(e[2])])

## Each second (of the player's clock): once something stands where a path lay, it can no longer all be put back; and the pile keeps out of the way.
func tick(_dt: float) -> void:
	if not up() or Luck.ms() < _look_at:
		return
	_look_at = Luck.ms() + 1000
	if whole:
		can_put_back()
	_show_pile()

## A free tile by the Palace for the pile: beside its door, not on the doorstep and not where a lane lay.
func pile_tile() -> Vector2i:
	var ist := g.find("istana")
	if ist == null:
		return Vector2i(-1, -1)
	var d := g.door(ist)
	var dt := Vector2i(int(floor(d.x)), int(floor(d.y)))
	var best := Vector2i(-1, -1)
	var bd := 1e9
	for j in range(ist.j - 2, ist.j + ist.d() + 3):
		for i in range(ist.i - 2, ist.i + ist.w() + 3):
			var t := Vector2i(i, j)
			if t == dt or g.occ.has(t) or beds.has(t) or not g.terrain.buildable(i, j):
				continue
			# beside the Palace's wall, to one side of the door: people gather before the door itself
			var far := Vector2(i + 0.5, j + 0.5).distance_to(d)
			far = absf(far - CLEAR) + (0.0 if far >= CLEAR else 3.0)
			far += 0.0 if i >= ist.i - 1 and i <= ist.i + ist.w() and j >= ist.j - 1 and j <= ist.j + ist.d() else 1.5
			if far < bd:
				bd = far
				best = t
	return best

const CLEAR := 2.6   # the pile lies this far from the Palace's door
const BIG := 1.5     # ...and is this much larger than a tile's worth of paving: it is to be found at a glance

## The pile of paving by the Palace: a heap of earth and pebbles, a stack of flat stones, a stack of bricks, each as high
## as there is of it. Made anew only when the numbers or the place change.
func _show_pile() -> void:
	if g == null or g.terrain == null:
		return
	var t := pile_tile() if up() else Vector2i(-1, -1)
	var rows: Array[int] = [0, 0, 0, 0]
	for lv in range(1, 4):
		rows[lv] = 0 if stock[lv] <= 0 else clampi(1 + stock[lv] / 12, 1, 6)
	var key := "%s|%s" % [t, rows] if t.x >= 0 else ""
	if key == _pile_key:
		return
	_pile_key = key
	if _pile != null:
		_pile.queue_free()
		_pile = null
	if key == "":
		return
	var b := MB.new()
	var jit := func(k: int, m: float) -> float: return fposmod(sin(k * 12.9898 + 4.0) * 43758.5, 1.0) * m
	# level 1: trodden earth with its pebbles, in a low heap
	for k in rows[1] * 5:
		var a: float = jit.call(k, TAU)
		var r: float = 0.05 + jit.call(k + 30, 0.17) * (1.0 - k / float(rows[1] * 5 + 1))
		b.sph(0.085 + jit.call(k + 60, 0.03), 0.27 + cos(a) * r, 0.03 + 0.028 * (k / 5), 0.3 + sin(a) * r, Color(0.66, 0.58, 0.46).darkened(jit.call(k + 90, 0.25)), MB.COL, Vector3(1, 0.62, 1), 6, 4)
	# level 2: flat stones, stacked
	for k in rows[2] * 2:
		var top := 0.03 + 0.045 * (k / 2)
		var x: float = 0.72 + (0.11 if k % 2 == 0 else -0.1) + jit.call(k + 5, 0.03)
		b.cyl(0.11, 0.125, 0.04, x, top, 0.3 + jit.call(k + 12, 0.05), Color(0.8, 0.74, 0.62).darkened(jit.call(k + 40, 0.2)), MB.COL, 6, Vector3(0, jit.call(k, TAU), 0), 0.3)
	# level 3: bricks, laid crosswise layer on layer
	for k in rows[3] * 3:
		var layer := k / 3
		var along := (k % 3 - 1) * 0.125
		var turned := layer % 2 == 1
		b.box(0.11, 0.05, 0.3, 0.5 + (0.0 if turned else along), 0.03 + 0.055 * layer, 0.72 + (along if turned else 0.0), Color(0.72, 0.38, 0.27).darkened(jit.call(k + 7, 0.16)), MB.BRICK, Vector3(0, PI * 0.5 if turned else 0.0, 0), 0.2)
	if b.is_empty():
		return
	_pile = b.instance()
	_pile.scale = Vector3.ONE * BIG
	_pile.position = Vector3(t.x + 0.5 - 0.5 * BIG, g.terrain.height(t.x + 0.5, t.y + 0.5), t.y + 0.5 - 0.5 * BIG)
	add_child(_pile)

# ---------- the words ----------

class T:
	const S := {
		"rp_title": ["重整村镇", "Rearrange the town", "Susun semula pekan"],
		"rp_intro": ["把所有的路收起来，随意搬动房屋，再让规划师按新的布局重新铺路。收起的路料一格不少。",
			"Take up every road, move the buildings as you like, then let the planner pave the town anew. The paving is kept: nothing is lost.",
			"Angkat semua jalan, pindahkan bangunan sesuka hati, kemudian biar perancang menurap semula. Turapan disimpan: tiada yang hilang."],
		"rp_take": ["收起所有道路", "Take up all roads", "Angkat semua jalan"],
		"rp_repave": ["重新铺好全镇", "Repave all roads", "Turap semula semua"],
		"rp_none": ["现在没有可收的路", "There are no roads to take up", "Tiada jalan untuk diangkat"],
		"rp_ask": ["收起 %d 格路？", "Take up %d paths?", "Angkat %d petak jalan?"],
		"rp_ask_keep": ["路料都堆在王宫旁，一格不少。再铺回去不花任何资源，等级照旧。",
			"All of it is kept by the Palace. Laying it again costs nothing, and each piece keeps its level.",
			"Semuanya disimpan di sisi Istana. Menurapnya semula percuma, dan setiap keping kekal tahapnya."],
		"rp_ask_life": ["路收起后日子照常：大家在地上走得慢一些，货物晚一点到，没有什么会停工。",
			"Life goes on meanwhile: people walk a little slower on the ground and goods come in later. Nothing stops for want of a road.",
			"Hidup berjalan seperti biasa: orang berjalan perlahan sedikit dan barang lambat sampai. Tiada yang terhenti tanpa jalan."],
		"rp_ask_gate": ["门楼底下的 %d 格路留在原地", "%d paths under gates stay where they are", "%d petak jalan di bawah pintu gerbang kekal di tempatnya"],
		"rp_do": ["收起", "Take them up", "Angkat"],
		"rp_stock": ["路料", "Road stock", "Stok turapan"],
		"rp_lvl": ["%d 级", "Level %d", "Tahap %d"],
		"rp_back": ["原样铺回", "Put them back", "Letak semula"],
		"rp_back_tip": ["只要还没在原来的路上盖东西，就能一格不差地铺回去", "As long as nothing stands where a road lay, every path goes back exactly as it was",
			"Selagi tiada apa-apa di atas bekas jalan, semuanya kembali tepat seperti dahulu"],
		"rp_move": ["搬动房屋", "Move buildings", "Pindah bangunan"],
		"rp_move_hint": ["点一座房屋来搬动", "Tap a building to move it", "Ketik bangunan untuk memindahkannya"],
		"rp_move_done": ["搬好了", "Done", "Selesai"],
		"rp_return": ["退回剩余", "Return the rest", "Pulangkan baki"],
		"rp_sum": ["%d 格路：%d 格用路料（免费），%d 格新铺", "%d paths: %d from the stock (free), %d new", "%d petak: %d daripada stok (percuma), %d baharu"],
		"rp_links": ["连通 %d / %d 座建筑", "Links %d of %d buildings to the Palace", "Menghubungkan %d daripada %d bangunan dengan Istana"],
		"rp_apart": ["有 %d 座建筑隔着水：那边另铺自己的路", "%d buildings lie beyond water: that bank gets lanes of its own", "%d bangunan di seberang air: tebing itu mendapat lorongnya sendiri"],
		"rp_left": ["铺完后路料还剩 %d 格", "%d will be left in the stock", "%d akan berbaki dalam stok"],
		"rp_lay": ["开始铺路", "Lay it", "Turap"],
		"rp_free": ["免费", "Free", "Percuma"],
		"rp_chip": ["路已收起：存 %d 格", "Roads are up: %d kept", "Jalan diangkat: %d disimpan"],
		"rp_chip_go": ["重铺", "Repave", "Turap"],
		"rp_taken": ["收起了 %d 格路，都堆在王宫旁", "%d paths taken up and kept by the Palace", "%d petak jalan diangkat dan disimpan di sisi Istana"],
		"rp_back_done": ["%d 格路原样铺回", "%d paths put back as they were", "%d petak jalan diletak semula seperti dahulu"],
		"rp_returned": ["退回了 %d 格路料", "%d pieces of paving returned to the stores", "%d keping turapan dipulangkan ke stor"],
		"rp_trunk": ["最好的路料铺在王宫和市集旁最热闹的大路上", "The best paving goes on the busiest lanes, by the Palace and the bazaar",
			"Turapan terbaik untuk lorong paling sibuk, dekat Istana dan pasar"],
	}
	static func t(key: String, args: Array = []) -> String:
		var s: String = (S[key] as Array)[L.lang]
		return s if args.is_empty() else s % args
