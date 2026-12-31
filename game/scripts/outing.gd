class_name Outing
extends Node3D
## The court on feast days. From level 4 of the Palace on (D: LITTER_FROM) the ruler goes out on a feast day: in a railed
## litter under a canopy, borne by four in step, or, from level 5 on (ELEPHANT_FROM), on the royal elephant; the two take
## turns. From the Palace along the main road to where the feast is kept, a while there, and back; the elephant then goes
## to bathe, and children watch from a little way off. A white umbrella goes with the ruler, a yellow one with whoever of
## the family walks behind; nobody else carries either. (Figures: CourtFigs, Elephant; things: RoyalThings; how they
## move: AnimsOuting.)
##
## It asks nothing of the player and changes nothing that is counted. People on the way step aside, bow, and go on.
## Everything else comes first: a raid, a tiger, a funeral or a wedding, the birthday of the Sultan (Court), the days of
## the dead. Where the way is too narrow, too steep or broken by water for the elephant the litter goes; where there is
## no way for that either, they stay at home. Some lands have neither (NO_COURT), one has no elephant (NO_ELEPHANT).
##
## Not in a Cabaran run. This file throws no die of the kampung; what it needs is its own (_rng). Saved: which of the two
## went out last, and how far today's outing had come (save).

const LITTER_FROM := 4
const ELEPHANT_FROM := 5
const NO_COURT := ["rajang", "kinabatangan", "niah"]
const NO_ELEPHANT := ["kinabalu"]
const QUIET := ["sultan", "qingming", "ghost"]      # the birthday has a day of its own (Court); the dead are left in peace
const START := -0.015            # the hour they get ready at the earliest: first light ...
const LATE := 0.2                # ... and at the latest: later than that they stay at home for the day
const HOME_BY := 0.44            # from here on nothing new is begun: no bath, no way to the feast
const BATH_BY := 0.51            # the latest hour for the elephant to come to the water
const NIGHT := 0.6               # whoever is still out then is home at once
const STAY := 24.0               # seconds the ruler stays at the feast
const LONGEST := 36.0            # tiles: a longer way than this is not gone
const FAR := 24.0                # ... and if the hall is nearer than so far a feast, they go there: the day is to be long enough for the bath

const PACE := {"litter": 0.27, "gajah": 0.34}      # tiles a second: unhurried
const BARE := 0.4                # ... the elephant without its load, to the water
const HURRY := 0.42              # ... going home because there is trouble
const EASE := 0.16               # how gently they set off and stop (tiles a second, each second)
const TURN := 0.42               # radians a second, turning on the spot
const FOOT_TOP := 0.62           # the fastest somebody on foot goes to be at their place again
const FRONT := {"litter": 0.56, "gajah": 0.32}      # the points of the two that keep to the way, before and behind the middle
const REAR := {"litter": 0.56, "gajah": 0.36}
const STEPS_AT := 0.73           # the foot of the steps, from the middle line of the elephant to its left

const ASIDE := {"litter": 0.6, "gajah": 0.62}       # how far from their middle line people stand aside
const ASIDE_FOOT := 0.45         # ... and from those who walk behind
const ASIDE_AHEAD := 3.0         # they begin to so many tiles before it comes
const ASIDE_PACE := 0.6          # tiles a second
const KIDS := 4                  # children at the water (Saver: 2)
const KID_FAR := 24.0             # tiles: from no further than this

static var ALWAYS := false       # checks: people make way and the elephant is posed although nothing is drawn

## Every word of it: [Chinese, English, Malay].
const T := {
	"name_ruler": ["苏丹", "The Sultan", "Sultan"],
	"name_kin": ["王室成员", "Of the ruler's family", "Kerabat diraja"],
	"name_bear": ["抬轿的人", "Bearer of the litter", "Pengusung"],
	"name_white": ["撑白伞的侍从", "Bearer of the white umbrella", "Pembawa payung putih"],
	"name_yellow": ["撑黄伞的侍从", "Bearer of the yellow umbrella", "Pembawa payung kuning"],
	"name_guide": ["驭象人", "Elephant keeper", "Gembala gajah"],
	"name_keeper": ["照料大象的人", "Elephant hand", "Pembantu gembala gajah"],
	"name_spear": ["持矛侍从", "Herald with the spear of state", "Bentara tombak"],
	"name_betel": ["捧槟榔盒的侍从", "Herald with the betel box", "Bentara tepak sirih"],
	"do_litter": ["乘轿前往节庆", "Going to the feast in the litter", "Diusung ke tempat perayaan"],
	"do_gajah": ["骑象前往节庆", "Riding to the feast on the elephant", "Menunggang gajah ke tempat perayaan"],
	"do_stay": ["与大家同庆", "Keeping the feast with everybody", "Meraikan hari ini bersama semua"],
	"do_back": ["回宫", "Returning to the Palace", "Berangkat pulang ke Istana"],
	"do_with": ["随行", "Going with the ruler", "Mengiringi baginda"],
	"do_wash_go": ["带大象去水边", "Taking the elephant to the water", "Membawa gajah ke air"],
	"do_wash": ["给大象洗澡", "Bathing the elephant", "Memandikan gajah"],
	"tv_litter": ["四人抬轿，步履齐整", "The litter goes by, four bearers in step", "Usungan lalu, empat pengusung seiring langkah"],
	"tv_gajah": ["王室的大象走过大路", "The royal elephant walks the main road", "Gajah diraja menyusuri jalan besar"],
	"tv_mount": ["大象跪下，等人上来", "The elephant kneels to be mounted", "Gajah berlutut untuk ditunggangi"],
	"tv_wash": ["大象在水里洗澡，孩子们在一旁看", "The elephant bathes, and the children look on", "Gajah mandi, kanak-kanak memerhati"],
	"note_litter": ["节日到了：苏丹乘轿出宫。", "A feast day: the Sultan goes out in the litter.", "Hari perayaan: Sultan berangkat dengan usungan."],
	"note_gajah": ["节日到了：苏丹骑象出宫。", "A feast day: the Sultan goes out on the elephant.", "Hari perayaan: Sultan berangkat menunggang gajah."],
}

static func t(key: String) -> String:
	return str((T[key] as Array)[clampi(L.lang, 0, 2)])

## The wave of bows round the ruler, and the card of whoever is tapped, are those of the birthday (Court).
class Wave extends Court:
	var o: Outing

	func name_of(u: Agents.Unit) -> String:
		return o.name_of(u)

	func doing(u: Agents.Unit) -> String:
		return o.doing_of(u)

	func can_take() -> bool:
		return false

## One who goes with them on foot.
class Walker extends RefCounted:
	var u: Agents.Unit
	var part := ""             # ruler kin white yellow spear betel keeper guide, bear0..3
	var ahead := 0.0           # their place along the way, from the middle of the litter or the elephant ...
	var side := 0.0            # ... and beside it (to its left)
	var go := ""               # how they walk, and how they stand
	var still := ""
	var post := Vector2.INF    # where they stand while the ruler is on foot (INF: at their place in the train)
	var wait := 0.0            # seconds until they come out of the door
	var out := false           # they are here (else: in the Palace)
	var moving := false

## The drops of the bath: a few dozen small beads, thrown by this file's own die.
class Drops extends MultiMeshInstance3D:
	const N := 120
	var at := PackedVector3Array()
	var v := PackedVector3Array()
	var life := PackedFloat32Array()
	var k := 0
	var on := false

	func _init() -> void:
		multimesh = MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		var m := SphereMesh.new()
		m.radius = 0.021
		m.height = 0.042
		m.radial_segments = 6
		m.rings = 3
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.86, 0.94, 0.97)
		mat.roughness = 0.1
		mat.emission_enabled = true
		mat.emission = Color(0.2, 0.28, 0.3)
		m.material = mat
		multimesh.mesh = m
		multimesh.instance_count = N
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		custom_aabb = AABB(Vector3(-4, -2, -4), Vector3(8, 6, 8))
		at.resize(N)
		v.resize(N)
		life.resize(N)
		for i in N:
			multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))

	func throw(from: Vector3, way: Vector3) -> void:
		at[k] = from
		v[k] = way
		life[k] = 1.6
		k = (k + 1) % N
		on = true

	func step(dt: float, floor_y: float) -> void:
		if not on:
			return
		on = false
		for i in N:
			if life[i] <= 0.0:
				continue
			on = true
			life[i] -= dt
			v[i].y -= 3.2 * dt
			at[i] += v[i] * dt
			if at[i].y < floor_y:
				life[i] = 0.0
			var s := clampf(life[i] * 5.0, 0.0, 1.0)
			multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(s, s * 1.5, s)), at[i]))

var g: Game
var a: Agents
var wave: Wave
var kind := ""                   # "" at home, "litter", "gajah"
var st := ""                     # come mount go land stay board back home away wash_go wash wash_back
var last := ""                   # which of the two went out last
var day := -1                    # the day `done` is of
var done := 0                    # today: 0 not yet, 1 on the way there, 2 there or on the way back, 3 over (or not at all)
var forced := ""                 # review: this one, whatever the last was
var why := ""                    # why nobody went out today (review)
var P := Vector2.ZERO            # the middle of the litter or the elephant on the map, and the way it faces (a rotation.y)
var H := 0.0
var line := PackedVector2Array() # the way being gone
var cum := PackedFloat32Array()
var s := 0.0                     # how far along it the middle is
var v := 0.0
var turning := false
var walkers: Array[Walker] = []
var ruler: Agents.Unit
var guide: Agents.Unit
var beast: Elephant
var seat_node: MeshInstance3D    # the litter
var shade_node: MeshInstance3D   # the umbrella over the seat of the elephant
var steps_node: MeshInstance3D
var drops: Drops
var up := 1.0                    # the litter: 0 on the ground .. 1 on the shoulders
var riding := false              # the ruler sits on it
var astride := false             # the keeper sits on its neck
var k_ride := 0.0                # between standing on the ground (0) and sitting (1)
var k_neck := 0.0
var fore := Vector2.ZERO         # where they get on, before the Palace
var goal := Vector2.ZERO         # ... and where they get off, at the feast
var lair := Vector2.ZERO         # behind the Palace, where the litter and the elephant come from
var post := Vector2.ZERO         # where the ruler stands at the feast, and the way they look
var post_face := Vector2(0, 1)
var way := PackedVector2Array()  # from the Palace to the feast
var water := Vector2.INF         # the last dry spot at the water, and the way in
var water_in := Vector2.ZERO
var part := 0                    # how far a mounting or an alighting has come
var clock := 0.0                 # seconds in this part
var kids: Array = []             # [unit, spot, on the way]
var hurry := false
var shoved := {}                 # unit -> [where they were put, how far aside]
var told := false
var _phase := 0.0                # the steps of the bearers
var _held := 0.0
var _look := 0.0
var _spray := 0.0
var _bath := 0
var _shown := ""                 # what the camera has been called to today (Moments)
var _y := {}                     # map place -> height of the ground (this frame)
var _from_save := 0
var _gr: AStarGrid2D             # the map as they may walk it: whose, and of when (grid_for)
var _gr_of := ""
var _gr_day := -1
var _gr_n := 0
var _gr_row := 0                 # how many rows of it are drawn (each is gone over twice)
var _shut := PackedByteArray()
var _want: Array = []            # today's choice, while the way is being looked for
var _rng := RandomNumberGenerator.new()
static var _mesh := {}

static func mesh(id: String) -> ArrayMesh:
	if not _mesh.has(id):
		_mesh[id] = {"litter": RoyalThings.litter, "steps": RoyalThings.steps, "white": RoyalThings.white_umbrella}[id].call()
	return _mesh[id]

func setup(game: Game) -> void:
	g = game
	a = game.agents
	wave = Wave.new()
	wave.o = self
	wave.setup(game)
	add_child(wave)

# ---------- who asks ----------

func on() -> bool:
	return kind != ""

func mine(u: Agents.Unit) -> bool:
	return u != null and wave.list.has(u)

## Somebody whose mind is on them: no small talk, no picture of their work over their head (Court.minds).
func minds(u: Agents.Unit) -> bool:
	return kind != "" and (wave.minds(u) or (u != null and u.director == self))

## Is there something to look at: they are out on the road, at the feast or at the water (Moments, Shots).
func on_show() -> bool:
	return kind != "" and not hurry and st in ["mount", "go", "land", "stay", "board", "back", "wash"]

func where() -> Vector3:
	return Vector3(P.x, 0, P.y) if kind != "" else Vector3.INF

## Once as they set out and once at the bath: the camera may come and look (Moments).
func calls() -> bool:
	var what := "bath" if st == "wash" else ("out" if st in ["mount", "go"] else "")
	if what == "" or not on_show() or _shown.contains(what):
		return false
	_shown += what
	return true

func body() -> Node3D:
	return beast.root if beast != null else seat_node

## Those the camera is to have in the picture.
func cast() -> Array:
	var out: Array = []
	if ruler != null and (riding or st in ["mount", "land", "stay", "board"]) and ruler.node.visible:
		out.append(ruler)
	if guide != null and guide.node.visible:
		out.append(guide)
	for w in walkers:
		if w.out and w.u != ruler and w.u != guide and w.u.node.visible and w.u.pos.distance_to(P) < 1.9:
			out.append(w.u)
	if st == "wash":
		for e: Array in kids:
			if (e[0] as Agents.Unit).pos.distance_to(P) < 4.0:
				out.append(e[0])
	return out

func words() -> String:
	if st == "wash":
		return t("tv_wash")
	if kind == "gajah" and st in ["mount", "board"]:
		return t("tv_mount")
	return t("tv_" + ("gajah" if kind == "gajah" else "litter"))

func name_of(u: Agents.Unit) -> String:
	for w in walkers:
		if w.u == u:
			return t("name_" + ("bear" if w.part.begins_with("bear") else w.part))
	return t("name_ruler")

func doing_of(u: Agents.Unit) -> String:
	if st.begins_with("wash"):
		return t("do_wash" if st == "wash" else "do_wash_go")
	if u != ruler and (ruler == null or u != ruler):
		return t("do_with")
	match st:
		"stay", "land", "board": return t("do_stay")
		"back", "home", "away": return t("do_back")
	return t("do_" + kind)

# ---------- may they ----------

static func allowed(site: String, lvl: int) -> Array:
	var out: Array = []
	if site in NO_COURT:
		return out
	if lvl >= LITTER_FROM:
		out.append("litter")
	if lvl >= ELEPHANT_FROM and not site in NO_ELEPHANT:
		out.append("gajah")
	return out

## What keeps them at home just now ("" = nothing).
func yields() -> String:
	if a.has_foe():
		return "raid"
	if g.tiger_cd >= 0.0:
		return "tiger"
	if g.fest == null:
		return "none"
	if g.fest.events != null and not g.fest.events.now.is_empty():
		return "family"   # a wedding, a birth, a funeral: the day is theirs
	if str(g.fest.today.get("id", "")) in QUIET:
		return "quiet"
	return ""

func _palace() -> Game.Bld:
	return g.find("istana")

# ---------- every step ----------

func tick(dt: float) -> void:
	if g.run != null or dt <= 0.0:
		return
	if day != g.day:
		day = g.day
		if kind == "":
			done = 0
		why = ""
		_want = []
		_shown = ""
	if kind == "":
		if not shoved.is_empty():
			_make_way(dt)
		_look -= dt
		if done < 3 and _look <= 0.0:
			_look = 1.0
			_try()
		return
	_y.clear()
	var foe := a.has_foe()
	if (foe or g.fest.hour() > NIGHT or _palace() == null) and not hurry:
		_run_home(foe and _palace() != null)
		if kind == "":
			return
	clock += dt
	_act(dt)
	if kind == "":
		return
	_carry(dt)
	_people(dt)
	wave._moved = v > 0.02
	if ruler != null and ruler.node.visible and st in ["mount", "go", "land", "stay", "board", "back"] and not hurry:
		wave._bows(dt)
	elif not wave.bows.is_empty():
		for rec: CourtBook.Bow in wave.bows.values():
			wave._release(rec, false)
	_children(dt)
	_make_way(dt)

func _try() -> void:
	var f = g.fest
	if f == null or f.today.is_empty():
		return
	var lvl := g.istana_lvl() if _palace() != null else 0
	var may := allowed(str(Terrain.site()["id"]), lvl)
	if may.is_empty():
		why = "level"
		return
	var h = f.hour()
	if h < START:
		return
	if h > (LATE if _from_save < 2 else HOME_BY):
		done = 3
		why = "late" if why == "" else why
		return
	why = yields()
	if why == "" and g.sky.raining:
		why = "rain"
	if why == "quiet":
		done = 3
	if why != "":
		return
	if _want.is_empty():
		if forced != "" and may.has(forced):
			_want = [forced]
		elif may.has("gajah") and last != "gajah":
			_want = ["gajah", "litter"]
		else:
			_want = ["litter"]
	var k: String = _want[0]
	if not _draw_grid(k, 6):   # (a few rows at a time)
		_look = 0.0
		return
	if _plan(k):
		_want = []
		_begin(k)
		return
	_want.pop_front()
	_look = 0.0
	if _want.is_empty():
		done = 3
		why = "way"

# ---------- the way ----------

func _ground(p: Vector2) -> float:
	if _y.has(p):
		return _y[p]
	var y := 0.0
	var tile := Vector2i(floori(p.x), floori(p.y))
	if Terrain.water_dist(p.x, p.y) < 0.0 and not g.terrain.bridge.has(tile):
		y = g.terrain.height(p.x, p.y)
	else:
		y = a.ground_y(p)
	_y[p] = y
	return y

## The map as they may walk it: over open ground and roads, not through the forest or by sampan; the elephant over no
## bridge either, and through no lane that has walls on both sides. The roads are the cheapest, so they keep to them.
func grid_for(k: String) -> AStarGrid2D:
	while not _draw_grid(k, Terrain.N):
		pass
	return _gr

## Draws so many rows of it more; true when it is done. (All at once it would hold up the picture on a phone: _try.)
func _draw_grid(k: String, rows: int) -> bool:
	if _gr == null or _gr_of != k or _gr_day != g.day or _gr_n != g.blds.size():
		_gr = AStarGrid2D.new()
		_gr.region = g.grid.region
		_gr.cell_size = g.grid.cell_size
		_gr.offset = g.grid.offset
		_gr.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		_gr.update()
		_gr_of = k
		_gr_day = g.day
		_gr_n = g.blds.size()
		_gr_row = 0
		_shut = PackedByteArray()
		_shut.resize(Terrain.N * Terrain.N)
	var big := k == "gajah"
	while rows > 0 and _gr_row < Terrain.N * 2:
		if _gr_row < Terrain.N:
			_shut_row(_gr_row, big)
		else:
			_weigh_row(_gr_row - Terrain.N, big)
		_gr_row += 1
		rows -= 1
	return _gr_row >= Terrain.N * 2

func _shut_row(j: int, big: bool) -> void:
	var tr := g.terrain
	for i in Terrain.N:
		var q := Vector2i(i, j)
		var what := tr.tile(i, j)
		var over := tr.bridge.has(q)
		if g.grid.is_point_solid(q) or tr.ferry.has(q) or what == Terrain.JUNGLE or (what == Terrain.WATER and not over) or (over and big) or not tr.walkable(i, j) or tr.is_tree(i, j):
			_shut[j * Terrain.N + i] = 1
		elif g.occ.has(q) and not (g.occ[q].id in ["jalan", "laluan"]) and not over:
			_shut[j * Terrain.N + i] = 1   # (fields, yards and gardens are walked round)

func _weigh_row(j: int, big: bool) -> void:
	var tr := g.terrain
	for i in Terrain.N:
		var q := Vector2i(i, j)
		var n := j * Terrain.N + i
		if _shut[n] == 1 or i == 0 or j == 0 or i == Terrain.N - 1 or j == Terrain.N - 1:
			_gr.set_point_solid(q)
			continue
		var tight := 0
		var y := tr.height(i + 0.5, j + 0.5)
		var steep := 0.0
		for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
			var x0 := _shut[n - d.x - d.y * Terrain.N]
			var x1 := _shut[n + d.x + d.y * Terrain.N]
			tight += x0 + x1
			if x0 + x1 == 2:
				tight += 4
			for w: int in [-1, 1]:
				if _shut[n + w * (d.x + d.y * Terrain.N)] == 0:
					steep = maxf(steep, absf(tr.height(i + 0.5 + d.x * w, j + 0.5 + d.y * w) - y))
		if steep > 0.4 or (big and tight >= 6):
			_gr.set_point_solid(q)
			continue
		_gr.set_point_weight_scale(q, (1.0 if g.road_at(q) != null else 2.4) + tight * 0.35)

static func _open(gr: AStarGrid2D, q: Vector2i, r := 1) -> bool:
	for j in range(-r, r + 1):
		for i in range(-r, r + 1):
			var w := q + Vector2i(i, j)
			if not gr.is_in_boundsv(w) or gr.is_point_solid(w):
				return false
	return true

static func _tile(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x), floori(p.y))

## How many steps every tile is from a place (-1: not to be reached).
static func _flood(gr: AStarGrid2D, from: Vector2i) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(Terrain.N * Terrain.N)
	out.fill(-1)
	if not gr.is_in_boundsv(from) or gr.is_point_solid(from):
		return out
	var q: Array[Vector2i] = [from]
	out[from.y * Terrain.N + from.x] = 0
	var k := 0
	while k < q.size():
		var w := q[k]
		k += 1
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := w + d
			if gr.is_in_boundsv(n) and not gr.is_point_solid(n) and out[n.y * Terrain.N + n.x] < 0:
				out[n.y * Terrain.N + n.x] = out[w.y * Terrain.N + w.x] + 1
				q.append(n)
	return out

## The open tile (nothing within one of it) nearest to a place, as the reckoning `cost` has it. INF: none.
func _best(gr: AStarGrid2D, near: Vector2, r: int, dist: PackedInt32Array, cost: Callable) -> Vector2:
	var best := Vector2.INF
	var bs := 1e9
	var c := _tile(near)
	for j in range(c.y - r, c.y + r + 1):
		for i in range(c.x - r, c.x + r + 1):
			var q := Vector2i(i, j)
			if not gr.is_in_boundsv(q) or (not dist.is_empty() and dist[j * Terrain.N + i] < 0) or not _open(gr, q):
				continue
			var p := Vector2(i + 0.5, j + 0.5)
			var w := float(cost.call(p))
			if w < bs:
				bs = w
				best = p
	return best

## A smooth line through the middles of the tiles from one place to another, along the roads.
func _way(gr: AStarGrid2D, from: Vector2, to: Vector2) -> PackedVector2Array:
	return _smooth(gr.get_id_path(_tile(from), _tile(to)), from, to)

static func _smooth(ids: Array[Vector2i], from: Vector2, to: Vector2) -> PackedVector2Array:
	var raw := PackedVector2Array()
	for q in ids:
		raw.append(Vector2(q.x + 0.5, q.y + 0.5))
	if raw.size() < 2:
		return PackedVector2Array()
	raw[0] = from
	raw[raw.size() - 1] = to
	for pass_ in 3:   # the corners are rounded off: something so long cannot turn on a coin
		var out := PackedVector2Array([raw[0]])
		for k in raw.size() - 1:
			out.append(raw[k].lerp(raw[k + 1], 0.25))
			out.append(raw[k].lerp(raw[k + 1], 0.75))
		out.append(raw[raw.size() - 1])
		raw = out
	return raw

static func length(l: PackedVector2Array) -> float:
	var out := 0.0
	for k in range(1, l.size()):
		out += l[k].distance_to(l[k - 1])
	return out

## Where the feast is kept: the house of worship of the community whose feast it is, else the hall.
func _ground_of() -> Array:
	var f = g.fest
	var out: Array = []
	var comm: Array = f.today.get("comm", [])
	if comm.size() == 1:
		var b := g.find(str(Festival.FAITH.get(comm[0], "")))
		if b != null:
			out.append([g.door(b), Vector2(b.center().x, b.center().z)])
	out.append([f.hall_gate(), Vector2(f.hall().mid3().x, f.hall().mid3().z)])
	return out

func _plan(k: String) -> bool:
	var ist := _palace()
	var gr := grid_for(k)
	var dr := g.door(ist)
	var o := wave._out(ist)
	var before := dr + o * 1.6
	fore = _best(gr, before, 4, PackedInt32Array(), func(p: Vector2) -> float: return p.distance_to(before) + (2.0 if (p - dr).dot(o) < 0.4 else 0.0))
	if fore == Vector2.INF:
		return false
	var dist := _flood(gr, _tile(fore))
	way = PackedVector2Array()
	var f = g.fest
	for e: Array in _ground_of():
		var gate: Vector2 = e[0]
		var mid: Vector2 = e[1]
		var spot := _best(gr, gate, 6, dist, func(p: Vector2) -> float:
			var c = absf(p.distance_to(gate) - 1.8) + f.hidden(int(p.x), int(p.y)) * 0.7
			for act: Festival.Act in f.acts:   # not in the middle of the dancers
				if act.where() != Vector3.ZERO:
					c += maxf(0.0, 2.8 - p.distance_to(Vector2(act.where().x, act.where().z))) * 2.0
			return c + maxf(0.0, 3.0 - p.distance_to(fore)) * 3.0)
		if spot == Vector2.INF:
			continue
		var l := _way(gr, fore, spot)
		if l.is_empty() or length(l) > LONGEST:
			continue
		if way.is_empty() or length(way) < 5.0 or (length(way) > FAR and length(l) < length(way) and length(l) > 7.0):
			way = l
			goal = spot
			post_face = (mid - spot).normalized() if mid.distance_to(spot) > 0.5 else Vector2(0, 1)
	if way.is_empty():
		return false
	if length(way) < 13.0:   # close by: they go round by the main road, so that the kampung sees them
		_longer(gr, dist)
	# from where the litter and the elephant come: near the forecourt, out of the camera's sight
	var c2 := ist.center()
	var back := Vector2(c2.x, c2.z)
	lair = fore
	var bs := -1e9
	for j in range(ist.j - 3, ist.j + ist.d() + 3):
		for i in range(ist.i - 3, ist.i + ist.w() + 3):
			var q := Vector2i(i, j)
			if not gr.is_in_boundsv(q) or gr.is_point_solid(q):
				continue
			var n := dist[j * Terrain.N + i]
			var p := Vector2(i + 0.5, j + 0.5)
			if n < 0 or n > 14 or p.distance_to(fore) < 1.5:
				continue
			var w := minf(f.hidden(i, j), 2.5) + (back.x - p.x + back.y - p.y) * 0.25 - n * 0.3 + (0.5 if _open(gr, q) else 0.0)
			if w > bs:
				bs = w
				lair = p
	water = Vector2.INF
	return true

func _longer(gr: AStarGrid2D, dist: PackedInt32Array) -> void:
	var best := way
	var bs := -1e9
	var n := 0
	for b in g.blds:
		if b.id != "jalan":
			continue
		var q := Vector2i(b.i, b.j)
		var steps := dist[q.y * Terrain.N + q.x]
		if steps < 5 or steps > 15 or gr.is_point_solid(q):
			continue
		n += 1
		if n % 4 != 0 or n > 200:   # (some of them are enough)
			continue
		var one := gr.get_id_path(_tile(fore), q)
		var two := gr.get_id_path(q, _tile(goal))
		if one.size() < 3 or two.size() < 3 or one.size() + two.size() > 19:
			continue
		var twice := 0   # not there and back by the same road
		for k in two:
			twice += int(one.has(k))
		var w := float(one.size() + two.size()) - twice * 6.0
		if twice <= 2 and w > bs:
			bs = w
			var ids := one.slice(0, one.size() - 1)
			ids.append_array(two)
			best = _smooth(ids, fore, goal)
	if length(best) > length(way):
		way = best

## A shallow bank with room beside it: [the last dry spot, the way in].
func _find_water(gr: AStarGrid2D, dist: PackedInt32Array) -> void:
	var bs := 34.0
	var tr := g.terrain
	for j in range(3, Terrain.N - 3):
		for i in range(3, Terrain.N - 3):
			var n := dist[j * Terrain.N + i]
			if n < 0 or n > 30:
				continue
			for d: Vector2i in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
				if tr.tile(i + d.x, j + d.y) != Terrain.WATER or tr.tile(i + d.x * 2, j + d.y * 2) != Terrain.WATER:
					continue
				var e := Vector2i(d.y, d.x)
				var cost = float(n) * 0.7 + g.fest.hidden(i, j) * 2.5 + (2.0 if d.x + d.y < 0 else 0.0)   # (rather where it is seen from the side of the camera)
				for q: Vector2i in [e, -e]:
					if gr.is_point_solid(Vector2i(i, j) + q):
						cost += 4.0
					if g.occ.has(Vector2i(i, j) + q * 2):   # (room for those who look on)
						cost += 4.0
					for m in [1, 2]:
						if tr.tile(i + q.x + d.x * m, j + q.y + d.y * m) != Terrain.WATER:
							cost += 4.0
				for m in [1, 2, 3]:
					for x in [-1, 0, 1]:
						var w: Vector2i = Vector2i(i, j) + d * int(m) + e * int(x)
						if g.occ.has(w) or tr.ferry.has(w) or tr.bridge.has(w):   # a jetty, a landing, a net: not among them
							cost += 9.0
				if cost < bs:
					bs = cost
					water = Vector2(i + 0.5, j + 0.5)
					water_in = Vector2(d)

# ---------- who goes ----------

func _begin(k: String) -> void:
	kind = k
	_rng.seed = hash([g.day, Terrain.site()["id"], k])
	hurry = false
	riding = false
	astride = false
	k_ride = 0.0
	k_neck = 0.0
	up = 0.0
	v = 0.0
	_phase = 0.0
	wave.walk = g.court.walk
	wave.state = "post"
	wave.bows.clear()
	wave.met.clear()
	wave.stay.clear()
	if k == "litter":
		seat_node = MeshInstance3D.new()
		seat_node.mesh = mesh("litter")
		add_child(seat_node)
	else:
		beast = Elephant.new()
		beast.floor_at = func(p: Vector2) -> float: return _ground(p) - _ground(P)
		add_child(beast.root)
		shade_node = MeshInstance3D.new()
		shade_node.mesh = mesh("white")
		add_child(shade_node)
		steps_node = MeshInstance3D.new()
		steps_node.mesh = mesh("steps")
		steps_node.visible = false
		add_child(steps_node)
	_people_of(k)
	ruler = _walker("ruler").u
	wave.sultan = ruler
	var there := _from_save >= 2
	var from := lair
	if _from_save > 0:   # as the save had it: at the Palace about to set out, or at the feast
		from = goal if there else fore
	_from_save = 0
	P = from
	var l := _way(grid_for(k), lair, fore) if from == lair else PackedVector2Array()
	_set_line(l if l.size() > 1 else PackedVector2Array([P, P + (way[1] - way[0]).normalized() * 0.01]))
	H = a.yaw(_dir(0.0))
	turning = false
	if beast != null:
		beast.stand_fresh()
	for w in walkers:
		if w.part.begins_with("bear") or w.part in ["guide", "keeper", "spear", "betel"]:
			w.out = true
			w.u.pos = _slot(w)
		else:
			w.u.pos = g.door(_palace())
			w.u.node.visible = false
	done = 1
	if there:
		done = 2
		for w in walkers:
			w.out = true
		_to_stay()
		for w in walkers:
			w.u.pos = w.post if w.post != Vector2.INF else _slot(w)
			w.u.node.visible = true
		clock = STAY * 0.5
	else:
		_go("come" if from == lair else "mount")
	last = k

func _people_of(k: String) -> void:
	var low := Prefs.low
	if k == "litter":
		for n in 4:
			var sx := 1.0 if n % 2 == 0 else -1.0
			var sz := 1.0 if n < 2 else -1.0
			_add("bentara", 2, "bear%d" % n, sz * RoyalThings.BEAR_Z, sx * RoyalThings.BEAR_X, "ut_bear" if sx > 0.0 else "ut_bear_l", "ut_bear" if sx > 0.0 else "ut_bear_l")
		_add("bentara", 2, "white", -0.04, 0.5, "ut_putih", "ut_putih")
	else:
		_add("bentara", 1, "guide", 0.75, 0.5, "ry_walk", "ry_stand")
		_add("bentara", 2, "keeper", 0.25, 0.66, "ut_keeper", "ut_keeper")
		_add("bentara", 2, "white", -0.62, 0.62, "ut_putih", "ut_putih")
	if not low:
		var fx := 1.75 if k == "litter" else 2.0
		_add("bentara", 0, "spear", fx, 0.3, "ry_herald", "ry_herald")
		_add("bentara", 1, "betel", fx, -0.3, "ry_tepak", "ry_tepak")
	_add("sultan", 0, "ruler", 0.0, 0.0, "ry_walk", "ry_stand")
	var bx := -1.55 if k == "litter" else -1.6
	_add("kerabat", 0, "kin", bx, 0.0, "ry_walk", "ry_stand")
	_add("bentara", 2, "yellow", bx - Court.OVER, 0.0, "ut_kerabat", "ut_kerabat")

func _add(what: String, variant: int, part_: String, ahead: float, side: float, go: String, still: String) -> void:
	var w := Walker.new()
	w.part = part_
	w.ahead = ahead
	w.side = side
	w.go = go
	w.still = still
	w.u = wave._make(what, variant, "istana", fore)
	w.u.anim = still
	w.u.state = "court"
	if part_ == "guide":
		guide = w.u
	elif part_.begins_with("bear"):
		Chars.set_seed(w.u.node, Court.SERIAL)   # (the four are renewed in the same picture, also from afar)
	walkers.append(w)

func _walker(part_: String) -> Walker:
	for w in walkers:
		if w.part == part_:
			return w
	return null

## Everybody and everything of it is gone from the map; nothing is owed to anybody.
func put_away() -> void:
	for rec: CourtBook.Bow in wave.bows.values():
		wave._release(rec, false)
	_free_kids()
	for w in walkers:
		w.u.gone = true
		if is_instance_valid(w.u.node):
			w.u.node.queue_free()
	walkers.clear()
	wave.list.clear()
	wave.sultan = null
	wave.state = ""
	ruler = null
	guide = null
	for n: Node in [seat_node, shade_node, steps_node, drops]:
		if is_instance_valid(n):
			n.queue_free()
	seat_node = null
	shade_node = null
	steps_node = null
	drops = null
	if beast != null:
		beast.root.queue_free()
		beast = null
	kind = ""
	st = ""
	hurry = false
	riding = false
	astride = false

func clear() -> void:
	if kind != "":
		put_away()
	_put_back()
	wave.clear()
	_look = 0.0
	last = ""
	day = -1
	done = 0
	told = false
	forced = ""
	why = ""
	_gr = null
	_want = []
	_from_save = 0
	_shown = ""

func save() -> Dictionary:
	return {"day": day, "last": last, "done": done, "told": told}

func load_from(d: Variant) -> void:
	clear()
	if not d is Dictionary:
		return
	last = str(d.get("last", ""))
	if not last in ["", "litter", "gajah"]:
		last = ""
	told = bool(d.get("told", false))
	var was: Variant = d.get("day", -1)
	var had: Variant = d.get("done", 0)
	if typeof(was) in [TYPE_INT, TYPE_FLOAT] and typeof(had) in [TYPE_INT, TYPE_FLOAT] and int(was) == g.day:
		day = g.day
		done = clampi(int(had), 0, 3)
		if done == 1 or done == 2:   # they were out: the same one goes on, from the Palace or from the feast
			_from_save = done
			forced = last

# ---------- what happens, one thing after another ----------

func _go(what: String) -> void:
	st = what
	clock = 0.0
	part = 0
	v = 0.0
	match what:
		"go":
			_set_line(way)
			done = 1
		"back":
			var l := way.duplicate()
			l.reverse()
			_set_line(l)
		"away", "wash_back":
			done = 3   # (the ruler is home: the rest of it need not be made up for)
			_no_posts()
			var l := _way(grid_for(kind), P if what == "away" else water, lair)
			if what == "wash_back" and l.size() > 1:
				l.insert(0, P)
			_set_line(l)
			if line.size() < 2:
				put_away()
				done = 3
		"stay":
			_to_stay()
		"wash_go":
			var l := _way(grid_for(kind), lair, water)
			if l.size() < 2 or g.fest.hour() + length(l) / BARE / DaySky.DAY_LEN > BATH_BY:   # (it is to be seen there by daylight)
				put_away()
				return
			var into := water + water_in * _wade()
			l.append(water + water_in * 0.5)
			l.append(into)
			_set_line(l)
		"wash":
			_bath = 0
			_spray = 0.0

## How far into the water it goes: until it stands in it to the knees.
func _wade() -> float:
	for k in range(10, 24):   # (its hind feet as well, so that it can lie down in it)
		var p := water + water_in * (k * 0.1)
		var b := p - water_in * 0.5
		if g.terrain.height(p.x, p.y) < -0.36 and g.terrain.height(b.x, b.y) < -0.3:
			return k * 0.1
	return 1.9

func _to_stay() -> void:
	st = "stay"
	clock = 0.0
	part = 0
	done = 2
	var gr := grid_for(kind)
	if kind == "gajah":   # (there is time to look for a bank now)
		_find_water(gr, _flood(gr, _tile(lair)))
	# a little way before the litter or the elephant, and to the side the feast is on
	post = P + Vector2(sin(H), cos(H)) * 1.7
	for r: float in [1.55, 1.8, 1.3]:
		var found := false
		for x: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5]:
			var p := P + post_face.rotated(x) * r
			var fw := Vector2(sin(H), cos(H))
			if absf((p - P).dot(fw.orthogonal())) < 0.75 and absf((p - P).dot(fw)) < 1.35:
				continue
			if not gr.is_point_solid(_tile(p)) and not gr.is_point_solid(_tile(p + post_face * 0.5)):
				post = p
				found = true
				break
		if found:
			break
	var f := post_face
	var sd := Vector2(-f.y, f.x)
	_post_at("ruler", post)
	_post_at("white", post - f * Court.OVER)
	_post_at("kin", post + sd * 0.62 - f * 0.12)
	_post_at("yellow", post + sd * 0.62 - f * (0.12 + Court.OVER))
	_post_at("spear", post - sd * 0.6 + f * 0.1)
	_post_at("betel", post - sd * 0.95 - f * 0.25)

func _post_at(part_: String, p: Vector2) -> void:
	var w := _walker(part_)
	if w != null:
		w.post = p

func _no_posts() -> void:
	for w in walkers:
		w.post = Vector2.INF

func _act(dt: float) -> void:
	match st:
		"come":
			if _travel(dt, float(PACE[kind])):
				_go("mount")
		"mount", "board":
			_mount(dt)
		"go":
			if not told and s > 1.0:
				told = true
				g.toast.emit(t("note_" + kind), 0)
			if _travel(dt, float(PACE[kind])):
				_go("land")
		"land":
			_alight(dt)
		"stay":
			if clock > STAY:
				_go("board")
		"back":
			if _travel(dt, float(PACE[kind]) if not hurry else HURRY):
				if hurry:   # (round behind the Palace at once)
					_go("away")
				else:
					_go("home")
		"home":
			_alight(dt)
		"away":
			if _travel(dt, float(PACE[kind]) if not hurry else HURRY):
				if kind == "gajah" and not hurry and water != Vector2.INF and g.fest.hour() < HOME_BY and not g.sky.raining and yields() == "":
					_strip()
					_go("wash_go")
				else:
					put_away()
		"wash_go":
			if _travel(dt, BARE):
				_go("wash")
		"wash":
			_wash(dt)
		"wash_back":
			if _travel(dt, BARE if not hurry else HURRY):
				put_away()

## Trouble, or night: whoever rides is taken home at a brisker step, whoever is on foot goes in at once.
func _run_home(foe: bool) -> void:
	hurry = true
	done = 3
	_free_kids()
	for rec: CourtBook.Bow in wave.bows.values():
		wave._release(rec, false)
	if not foe or st in ["come", "mount", "home"]:
		put_away()
		return
	if st in ["away", "wash_back", "back"]:
		return
	var gr := grid_for(kind)
	var to := lair if st.begins_with("wash") else fore
	var from := P if not gr.is_point_solid(_tile(P)) else water
	var l := _way(gr, from, to) if from != Vector2.INF else PackedVector2Array()
	if l.size() < 2:
		put_away()
		return
	l[0] = P
	_no_posts()
	if not riding and ruler != null:   # he and his people walk back by the same road, before the others
		k_ride = 0.0
		_walker("ruler").ahead = 1.15
	if beast != null:
		beast.down_to = 0.0
		beast.trunk_do("hang")
	up = maxf(up, 0.0)
	st = "wash_back" if st.begins_with("wash") else "back"
	clock = 0.0
	v = 0.0
	_set_line(l)

# ---------- along the way ----------

func _set_line(l: PackedVector2Array) -> void:
	line = l
	cum = PackedFloat32Array()
	var sum := 0.0
	for k in l.size():
		if k > 0:
			sum += l[k].distance_to(l[k - 1])
		cum.append(sum)
	s = 0.0
	v = 0.0
	turning = true

func total() -> float:
	return cum[cum.size() - 1] if not cum.is_empty() else 0.0

## The way at so many tiles from its beginning; before it and beyond it, straight on.
func at(d: float) -> Vector2:
	if line.size() < 2:
		return P
	if d <= 0.0:
		return line[0] + (line[1] - line[0]).normalized() * d
	var n := line.size()
	if d >= cum[n - 1]:
		return line[n - 1] + (line[n - 1] - line[n - 2]).normalized() * (d - cum[n - 1])
	var k := maxi(1, cum.bsearch(d))
	return line[k - 1].lerp(line[k], (d - cum[k - 1]) / maxf(cum[k] - cum[k - 1], 0.0001))

func _dir(d: float) -> Vector2:
	var q := at(d + float(FRONT[kind])) - at(d - float(REAR[kind]))
	return q.normalized() if q.length_squared() > 0.0001 else Vector2(sin(H), cos(H))

## One step along the line; first it turns to face it. True: there.
func _travel(dt: float, top: float) -> bool:
	if hurry and not _is_up():   # (called home while it stood on the ground)
		_up(dt)
		if beast != null:
			_step(0.0, 0.0, dt)
		return false
	if turning:
		var left := angle_difference(H, a.yaw(_dir(0.0)))
		var up_ := kind != "litter" or up >= 1.0
		if absf(left) > 0.03:
			if up_:
				var d := clampf(left, -TURN * dt, TURN * dt)
				H = wrapf(H + d, -PI, PI)
				_step(0.0, d, dt)
			return false
		turning = false
	var want := top
	if _blocked(dt):
		want = 0.0
	var end := total() - s
	v = move_toward(v, minf(want, sqrt(2.0 * EASE * maxf(end, 0.0)) + 0.012), EASE * dt)
	var ds := minf(v * dt, end)
	s += ds
	P = at(s)
	var h := a.yaw(_dir(s))
	var dh := clampf(angle_difference(H, h), -1.2 * dt, 1.2 * dt)
	H = wrapf(H + dh, -PI, PI)
	_step(ds, dh, dt)
	if fmod(clock, 1.0) < dt and not _still_open():
		return false
	return end < 0.004

func _step(ds: float, turned: float, dt: float) -> void:
	_phase = fposmod(_phase + maxf(ds, absf(turned) * 0.6) / AnimsOuting.STEP, 1.0)
	if beast != null:
		beast.step(ds, turned, dt)

## The next tiles are looked at once a second: what has been built across the way is gone round, or they turn for home.
func _still_open() -> bool:
	var ok := true
	for k in 5:
		var q := _tile(at(s + 0.8 + k * 0.8))
		if s + 0.8 + k * 0.8 < total() and g.grid.is_point_solid(q) and g.is_solid(q):
			ok = false
	if ok:
		return true
	_gr = null   # (the map has changed)
	var gr := grid_for(kind)
	var l := _way(gr, P, line[line.size() - 1])
	if l.size() > 1:
		l[0] = P
		var was := v
		_set_line(l)
		v = was
		if st == "go":
			way = _way(gr, fore, goal)
		return false
	put_away()
	done = 3
	return false

## Another procession, a sledge or a loaded pair right before them goes first: they stand a while.
func _blocked(dt: float) -> bool:
	if hurry:
		return false
	var by := false
	for act: Festival.Act in g.fest.acts:
		if act is FestActs.March and (act as FestActs.March).line.size() > 1:
			for p: Festival.Part in act.parts:
				if p.mode == Festival.MARCH and _before(p.u.pos, 2.1):
					by = true
					break
	for sl: Sledge in g.moving.sledges:
		if _before(sl.P, 1.9) or _before(sl.S, 1.9):
			by = true
	_held = _held + dt if by else 0.0
	return by and _held < 14.0

func _before(p: Vector2, far: float) -> bool:
	var f := Vector2(sin(H), cos(H))
	var d := p - P
	var y := d.dot(f)
	return y > 0.3 and y < far and absf(d.dot(f.orthogonal())) < 0.75

## The place of one who walks with them.
func _slot(w: Walker) -> Vector2:
	if w.part.begins_with("bear") or (w.part in ["white", "keeper", "guide"]) or st in ["mount", "board", "land", "stay", "home"] or turning:
		var f := Vector2(sin(H), cos(H))
		return P + f * w.ahead + Vector2(f.y, -f.x) * w.side
	var c := at(s + w.ahead)
	var d := at(s + w.ahead + 0.25) - at(s + w.ahead - 0.25)
	d = d.normalized() if d.length_squared() > 0.001 else Vector2(sin(H), cos(H))
	return c + Vector2(d.y, -d.x) * w.side

# ---------- getting on and off ----------

## The frame of the litter, or of the elephant.
func _frame() -> Transform3D:
	var f := Vector2(sin(H), cos(H))
	var b := Basis(Vector3.UP, H)
	if kind == "litter":
		var hf := _ground(P + f * RoyalThings.BEAR_Z)
		var hb := _ground(P - f * RoyalThings.BEAR_Z)
		var size := float(_walker("bear0").u.node.get_meta(&"s"))
		var go := clampf(v / 0.12, 0.0, 1.0)
		var y := (hf + hb) * 0.5 + AnimsOuting.pole(up, _phase, go) * size
		b = b * Basis.from_euler(Vector3(atan2(hb - hf, RoyalThings.BEAR_Z * 2.0), 0, 0.012 * sin(_phase * TAU) * go))
		return Transform3D(b, Vector3(P.x, y, P.y))
	return Transform3D(b, Vector3(P.x, _ground(P), P.y))

## The ruler on the way up (k 0 on the ground before it .. 1 sitting): where, and which way turned, on the map.
func _ride_at(k: float) -> Transform3D:
	var fr := _frame()
	if kind == "litter":
		var y0 := _ground(P) - fr.origin.y
		var z := lerpf(1.15, 0.43, smoothstep(0.0, 0.5, k))
		var yaw := PI * (1.0 - smoothstep(0.46, 0.68, k))
		var sit := smoothstep(0.68, 1.0, k)
		var p := Vector3(0.0, lerpf(y0, RoyalThings.FLOOR + 0.002, sit) + 0.02 * sin(PI * sit), lerpf(z, -0.03, sit))
		return fr * Transform3D(Basis(Vector3.UP, yaw), p)
	var big := Elephant.BIG
	var sd := beast.saddle()
	var seat := Vector3(sd.origin.x, sd.origin.y, sd.origin.z) * big + sd.basis * Vector3(0, RoyalThings.BENCH * big, 0.02)
	var rise := RoyalThings.STEP_UP * RoyalThings.STEPS
	var top := Vector3(STEPS_AT - RoyalThings.STEP_ON * RoyalThings.STEPS + 0.03, rise, seat.z)
	var foot := Vector3(STEPS_AT + 0.02, 0.0, seat.z)
	var q := Vector3.ZERO
	if k < 0.16:
		q = (foot + Vector3(0.34, 0, 0)).lerp(foot, k / 0.16)
	elif k < 0.62:
		var w := (k - 0.16) / 0.46 * RoyalThings.STEPS          # tread by tread
		var n := floorf(w)
		var fr2 := w - n
		q = foot.lerp(top, minf((n + smoothstep(0.25, 1.0, fr2)) / RoyalThings.STEPS, 1.0))
		q.y = minf((n + smoothstep(0.0, 0.55, fr2)) * RoyalThings.STEP_UP, rise)
	elif k < 0.8:
		q = top.lerp(seat + Vector3(0.02, 0, 0), smoothstep(0.62, 0.8, k))
		q.y += 0.03 * sin(PI * (k - 0.62) / 0.18)
	else:
		q = seat
	var yaw2 := -PI * 0.5 * (1.0 - smoothstep(0.74, 0.92, k))
	var lean := sd.basis.orthonormalized() if k > 0.8 else Basis.IDENTITY
	return fr * Transform3D(lean * Basis(Vector3.UP, yaw2), q)

## The keeper climbing over the head (k 0 .. 1 astride).
func _neck_at(k: float) -> Transform3D:
	var fr := _frame()
	var big := Elephant.BIG
	var nk := beast.neck()
	var seat := nk.origin * big + Vector3(0, 0.012, 0)
	if k >= 1.0:
		return fr * Transform3D(nk.basis.orthonormalized(), seat)
	var brow := beast.brow() * big
	var z0 := brow.z + 0.42
	var pts := [Vector3(0.3, 0, z0 + 0.25), Vector3(0.1, 0.02, z0), Vector3(0.03, brow.y * 0.5, brow.z + 0.3), Vector3(0.0, brow.y - 0.05, brow.z + 0.12), Vector3(0.0, brow.y + 0.03, brow.z - 0.08), seat]
	var ts := [0.0, 0.18, 0.45, 0.65, 0.8, 1.0]
	var n := 0
	while n < 4 and k > ts[n + 1]:
		n += 1
	var f := (k - float(ts[n])) / (float(ts[n + 1]) - float(ts[n]))
	var p := (pts[n] as Vector3).lerp(pts[n + 1], smoothstep(0.0, 1.0, f) if n in [0, 4] else f)
	return fr * Transform3D(Basis(Vector3.UP, PI * (1.0 - smoothstep(0.78, 0.96, k))), p)

func _mount(dt: float) -> void:
	var first := st == "mount"
	match part:
		0:   # it is set down, or kneels; the ruler and the family come out of the Palace, or walk over from the feast
			_down(dt)
			if first and clock > 0.6:
				_come_out()
			if not first:
				_no_posts()
			_ruler_waits()
			if _is_down() and _ruler_ready():
				part = 1
				clock = 0.0
		1:   # the keeper is up first
			if kind == "gajah" and not astride:
				k_neck = minf(k_neck + dt / 4.6, 1.0)
				astride = k_neck >= 1.0
				_ruler_waits()
				return
			k_ride = minf(k_ride + dt / (4.4 if kind == "litter" else 6.4), 1.0)
			_walker("ruler").post = Vector2.INF
			if k_ride >= 1.0:
				riding = true
				part = 2
				clock = 0.0
		2:   # a breath, and up
			if clock < 0.9:
				return
			_up(dt)
			if _is_up() and _train_ready():
				_go("go" if first else "back")

## The way off again: at the feast the ruler goes to where they will stand; at the Palace, in.
func _alight(dt: float) -> void:
	match part:
		0:
			_down(dt)
			if _is_down() and clock > 1.0:
				part = 1
				clock = 0.0
				riding = false
		1:
			k_ride = maxf(k_ride - dt / (4.0 if kind == "litter" else 6.0), 0.0)
			if k_ride <= 0.0:
				_walker("ruler").u.pos = _on_map(_ride_at(0.0).origin)
				part = 2
				clock = 0.0
				if st == "land":
					_go("stay")
				else:
					var dr := g.door(_palace())
					for w in walkers:
						if w.part in ["ruler", "white", "kin", "yellow"]:
							w.post = dr
		2:
			if beast != null and clock > 1.5:
				_up(dt)
			var all_in := true
			for w in walkers:
				if w.part in ["ruler", "white", "kin", "yellow"] and w.out:
					all_in = false
			if all_in or clock > 25.0:
				_up(dt)
				if _is_up():
					_go("away")

static func _on_map(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)

func _down(dt: float) -> void:
	if kind == "litter":
		up = move_toward(up, 0.0, dt / 1.9)
		return
	beast.down_to = 1.0
	beast.trunk_do("tuck", 1.4)

func _up(dt: float) -> void:
	if kind == "litter":
		up = move_toward(up, 1.0, dt / 2.1)
		return
	beast.down_to = 0.0
	beast.trunk_do("hang", 1.2)

func _is_down() -> bool:
	return up <= 0.0 if kind == "litter" else beast.down >= 1.0

func _is_up() -> bool:
	return up >= 1.0 if kind == "litter" else beast.down <= 0.0

func _come_out() -> void:
	var n := 0
	for k: String in ["ruler", "white", "kin", "yellow"]:
		var w := _walker(k)
		if not w.out and clock > 0.6 + n * 1.1:
			w.out = true
			w.u.pos = g.door(_palace())
			w.u.node.rotation.y = a.yaw(wave._out(_palace()))
			w.u.node.visible = true
		n += 1

## Before it is down the ruler waits a step from where they will get on, the umbrella behind.
func _ruler_waits() -> void:
	var p := _on_map(_ride_at(0.0).origin)
	var c := P
	var f := (p - c).normalized()
	_post_at("ruler", p + f * 0.25)
	var w := _walker("white")
	w.post = p + f * (0.25 + Court.OVER) if kind == "gajah" else p + f * 0.25 + f.orthogonal() * 0.42

func _ruler_ready() -> bool:
	var w := _walker("ruler")
	return w.out and w.u.pos.distance_to(w.post) < 0.05

## Those on foot are at their places in the train (or have had long enough).
func _train_ready() -> bool:
	_walker("white").post = Vector2.INF
	if clock > 9.0:
		return true
	for w in walkers:
		if w.out and w.u != ruler and w.u != guide and w.u.pos.distance_to(_slot(w)) > 0.3:
			return false
	return true

# ---------- the figures ----------

func _people(dt: float) -> void:
	for w in walkers:
		var u := w.u
		if not w.out:
			continue
		if w.part == "ruler" and (riding or k_ride > 0.0):
			_put_on(u, _ride_at(1.0 if riding else k_ride))
			u.anim = "ry_seat" if riding or k_ride > (0.68 if kind == "litter" else 0.9) else "ry_walk"
			if not riding and kind == "litter" and k_ride > 0.5 and k_ride <= 0.68:
				u.anim = "ry_stand"
			_pose(u, dt)
			continue
		if w.part == "guide" and (astride or k_neck > 0.0):
			_put_on(u, _neck_at(1.0 if astride else k_neck))
			u.anim = "ut_neck" if astride or k_neck > 0.88 else ("ry_walk" if k_neck < 0.16 else "ut_climb")
			_pose(u, dt)
			continue
		if w.part.begins_with("bear"):
			_bearer(w, dt)
			continue
		var to := w.post if w.post != Vector2.INF else _slot(w)
		var d := to - u.pos
		var far := d.length()
		w.moving = far > 0.02
		if w.moving:
			var top := FOOT_TOP * (1.0 if not hurry else 1.4)
			var sp := minf(top, maxf(v * 1.02, 0.12) + far * 1.3)
			if w.part in ["ruler", "white", "kin", "yellow"] and w.post != Vector2.INF:
				sp = minf(sp, 0.4)
			var by := _around(u.pos, to, w) - u.pos   # (round the litter or the elephant, not through it)
			var q := u.pos + by.limit_length(sp * dt)
			var gone := q - u.pos
			u.pos = q
			if far > 0.05 and gone.length_squared() > 0.000001:
				a._face(u, gone, dt)
		if not w.moving or far < 0.05:
			var face := Vector2(sin(H), cos(H))
			if w.post != Vector2.INF:
				face = post_face if st == "stay" else (P - u.pos)
			elif w.part == "keeper" and st in ["mount", "board", "land"]:
				face = P - u.pos
			a._face(u, face, dt)
		u.anim = w.go if w.moving else w.still
		if w.part == "white":
			_shade(u, dt)
		if w.part == "keeper":
			_keeper(w)
		if st == "home" and part == 2 and w.post != Vector2.INF and far < 0.08:   # in at the door
			w.out = false
			u.node.visible = false
			continue
		u.at += dt
		if u.sl != u.lift:
			u.sl = move_toward(u.sl, u.lift, dt)
		if u.node.visible and (ALWAYS or (u.seen and not Agents.HEADLESS)):
			Chars.pose_lod(u.node, u.anim, u.at, 0 if ALWAYS else -1)
		a._place(u)
		u.node.position.y = _ground(u.pos)
	for w in walkers:   # (nobody is seen before they have come out)
		if w.out and not w.u.node.visible:
			w.u.node.visible = true

## They walk round the litter and the elephant, not through them: where to go next on the way to a place.
func _around(p: Vector2, to: Vector2, w: Walker) -> Vector2:
	if w.part == "ruler" and kind == "litter":   # (he gets in and out in front, where it is open)
		return to
	var box := Vector2(0.44, 0.94) if kind == "litter" else Vector2(0.45, 0.92)
	var f := Vector2(sin(H), cos(H))
	var l := Vector2(f.y, -f.x)
	var a0 := Vector2((p - P).dot(l), (p - P).dot(f))
	var b0 := Vector2((to - P).dot(l), (to - P).dot(f))
	if not _crosses(a0, b0, box):
		return to
	var best := to
	var bd := 1e9
	for c: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		var q := (box + Vector2(0.06, 0.06)) * c
		if _crosses(a0, q, box) or a0.distance_to(q) < 0.03:
			continue
		var n := a0.distance_to(q) + q.distance_to(b0) + (1.0 if _crosses(q, b0, box) else 0.0)
		if n < bd:
			bd = n
			best = P + l * q.x + f * q.y
	return best

## Does the way from one place to another lead through this box about the middle? (Not if one of them is in it.)
static func _crosses(p: Vector2, q: Vector2, box: Vector2) -> bool:
	if (absf(p.x) < box.x and absf(p.y) < box.y) or (absf(q.x) < box.x and absf(q.y) < box.y):
		return false
	for k in range(1, 12):
		var c := p.lerp(q, k / 12.0)
		if absf(c.x) < box.x and absf(c.y) < box.y:
			return true
	return false

func _bearer(w: Walker, dt: float) -> void:
	var u := w.u
	var rest_ := st == "stay" and up <= 0.0 or (st == "home" and part == 2 and up <= 0.0)
	var f := Vector2(sin(H), cos(H))
	var l := Vector2(f.y, -f.x)
	var to := P + f * w.ahead + l * (w.side + (signf(w.side) * 0.16 if rest_ else 0.0))
	if rest_:   # the litter stands: they straighten up and step out from under it
		var d := to - u.pos
		u.pos += d.limit_length(0.3 * dt)
		w.wait = move_toward(w.wait, 1.0, dt / 1.2)
	else:
		u.pos = u.pos.move_toward(to, 0.4 * dt) if w.wait > 0.0 else to
		w.wait = move_toward(w.wait, 0.0, dt / 1.2)
	u.node.rotation = Vector3(0, H, 0)
	u.anim = w.go if w.wait < 0.5 else "ry_stand"
	Chars.set_cue(u.node, Vector3(up, _phase, 1))   # (all on the same foot, whatever each of them has walked)
	u.at += dt
	if u.node.visible and (ALWAYS or (u.seen and not Agents.HEADLESS)):
		Chars.pose_lod(u.node, u.anim, u.at, 0 if ALWAYS else -1)
	a._place(u)
	u.node.position.y = _ground(u.pos)

## The white umbrella leans over whoever it is for, and a little to where the sun stands.
func _shade(u: Agents.Unit, _dt: float) -> void:
	var over := ruler.pos if ruler != null else P
	if kind == "gajah" and riding:
		Chars.set_cue(u.node, Vector3(0.03, 0.1, 0))   # (over the seat there is one already)
		return
	var c := over + _to_sun() * 0.1
	var d := c - u.pos
	var h := u.node.rotation.y
	var fw := d.dot(Vector2(sin(h), cos(h)))
	var lf := d.dot(Vector2(cos(h), -sin(h)))
	Chars.set_cue(u.node, Vector3(clampf(lf / 1.35, -0.5, 0.5), clampf(fw / 1.35, -0.3, 0.45), 0))

func _to_sun() -> Vector2:
	var sun: DirectionalLight3D = g.terrain.sun
	if sun == null or not is_instance_valid(sun) or not sun.is_inside_tree():
		return Vector2.ZERO
	var z := sun.global_basis.z
	return Vector2(z.x, z.z).limit_length(1.0)

## The keeper on foot: the steps on the shoulder on the way; they stand by the elephant's side while it kneels.
func _keeper(w: Walker) -> void:
	var set_down := beast.down > 0.55 and st in ["mount", "board", "land", "home"]
	if steps_node != null and steps_node.visible != set_down:
		steps_node.visible = set_down
		w.go = "ry_walk" if set_down or st.begins_with("wash") else "ut_keeper"
		w.still = "ut_steady" if set_down else ("ry_stand" if st.begins_with("wash") else "ut_keeper")
	w.ahead = 0.42 if set_down else 0.25
	w.side = 0.82 if set_down else 0.66
	if st.begins_with("wash"):   # on foot one stays on dry ground, by the bank
		w.post = Vector2.INF
		var q := _slot(w)
		if Terrain.water_dist(q.x, q.y) < 0.25:
			w.post = water + water_in.orthogonal() * 0.8 - water_in * 0.15
			if not g.fest.free_at(w.post):
				w.post = water - water_in.orthogonal() * 0.8 - water_in * 0.15

func _put_on(u: Agents.Unit, tr: Transform3D) -> void:
	u.pos = Vector2(tr.origin.x, tr.origin.z)
	var size := float(u.node.get_meta(&"s"))
	u.node.transform = Transform3D(tr.basis.orthonormalized() * Basis.from_scale(Vector3.ONE * size), tr.origin)

func _pose(u: Agents.Unit, dt: float) -> void:
	u.at += dt
	if u.node.visible and (ALWAYS or (u.seen and not Agents.HEADLESS)):
		Chars.pose_lod(u.node, u.anim, u.at, 0 if ALWAYS else -1)

## The litter, the elephant and what is on it, where they are now.
func _carry(dt: float) -> void:
	if kind == "litter":
		seat_node.transform = _frame() * Transform3D(Basis.from_scale(Vector3.ONE * 1.0), Vector3.ZERO)
		return
	beast.root.position = Vector3(P.x, _ground(P), P.y)
	beast.root.rotation.y = H
	if not st in ["go", "back", "come", "away", "wash_go", "wash_back"]:
		beast.step(0.0, 0.0, dt)
	if ALWAYS or not Agents.HEADLESS:
		beast.pose(dt)
	else:
		beast.settle(dt)
	var fr := beast.root.transform * beast.saddle()
	shade_node.visible = beast.howdah.visible
	if shade_node.visible:   # it stands in a socket behind the seat, leans forward over it and nods with the steps
		var sun := _to_sun().rotated(H)
		var tilt := Basis.from_euler(Vector3(0.17 + 0.03 * sun.y + 0.012 * sin(beast.ph * TAU * 2.0) * beast.mv, 0.25 * sin(clock * 0.4), 0.04 * sun.x))
		shade_node.transform = fr.orthonormalized() * Transform3D(tilt, Vector3(0.0, 0.2, -0.235))
	if steps_node.visible:
		var z := beast.saddle().origin.z * Elephant.BIG
		steps_node.transform = _frame() * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(STEPS_AT, 0, z))

# ---------- the bath ----------

func _strip() -> void:
	beast.dressed(false)
	for k: String in ["ruler", "kin", "white", "yellow", "spear", "betel"]:   # the others are home
		var w := _walker(k)
		if w != null:
			w.u.gone = true
			wave.list.erase(w.u)
			w.u.node.queue_free()
			walkers.erase(w)
	ruler = null
	wave.sultan = null
	var kp := _walker("keeper")
	kp.go = "ry_walk"
	kp.still = "ry_stand"
	kp.ahead = 0.35
	kp.side = 0.72

## In the water: it drinks, throws water over its back, again and again, and once lies down in it.
const BATHING := [["drink", 3.0, 0.0], ["mouth", 2.2, 0.0], ["drink", 2.4, 0.0], ["spray", 3.0, 0.4], ["side", 2.0, 1.0], ["drink", 2.4, 0.0], ["spray", 3.0, -0.4], ["hang", 1.4, 0.0],
	["down", 9.0, 0.0], ["greet", 2.6, 0.5], ["drink", 2.6, 0.0], ["spray", 3.2, 0.0], ["hang", 6.0, 0.0]]

func _wash(dt: float) -> void:
	if drops == null:
		drops = Drops.new()
		add_child(drops)
	var now: Array = BATHING[mini(_bath, BATHING.size() - 1)]
	if part == 0:
		part = 1
		clock = 0.0
	var what := str(now[0])
	beast.trunk_do("spray" if what == "down" and fmod(clock, 4.0) > 2.0 else ("sniff" if what == "down" else what), 2.4, float(now[2]))
	beast.down_to = 1.0 if what == "down" and clock < 5.0 else 0.0
	beast.alert = move_toward(beast.alert, 0.5 if what in ["spray", "greet"] else 0.0, dt)
	var base := Vector3(P.x, 0, P.y)
	var tip := beast.root.transform * beast.tip_at - base
	if (what == "spray" and clock > 1.0 and clock < 2.6) or (what == "down" and fmod(clock, 4.0) > 2.9):
		_spray += dt * (30.0 if Prefs.low else 62.0)
		var f := Vector3(sin(H), 0, cos(H))
		while _spray >= 1.0:
			_spray -= 1.0
			var spread := Vector3(_rng.randf_range(-0.32, 0.32), _rng.randf_range(0.7, 1.25), _rng.randf_range(-0.32, 0.32))
			drops.throw(tip, -f * _rng.randf_range(0.5, 1.2) + spread)
	drops.position = base
	drops.step(dt, Terrain.WATER_Y)
	if clock >= float(now[1]):
		clock = 0.0
		_bath += 1
		if _bath >= BATHING.size():
			beast.alert = 0.0
			beast.down_to = 0.0
			_go("wash_back")
			_free_kids()

## The children who come to look: whoever is free and not far. They stay on the dry side, a few steps off.
func _children(dt: float) -> void:
	if st == "wash_go" and kids.is_empty() and total() - s < 11.0 and part == 0:
		part = 1
		_call_kids()
	for e: Array in kids.duplicate():
		var u: Agents.Unit = e[0]
		if u.gone or not is_instance_valid(u.node) or u.director != self:
			kids.erase(e)
			continue
		if not u.held:
			continue
		if not e[2]:
			u.speed = D.WALK
			a.go(u, e[1])
			e[2] = true
		if a.step(u, dt):
			a._face(u, P - u.pos, dt)
			u.anim = ["watch", "point", "clap", "watch"][(u.serial + int(a.clock / 5.0)) % 4]
		else:
			u.anim = "walk"
		a._animate(u, dt)

func _call_kids() -> void:
	var into := water + water_in * _wade()
	var l: Array = []
	var was := wave.state
	wave.state = "walk"   # (from their games as well: an elephant in the water is better)
	for u: Agents.Unit in a.kin:
		if u.age == 0 and u.pos.distance_to(water) < KID_FAR and u.pack == "" and u.seat == "" and wave._free(u):
			l.append(u)
	wave.state = was
	l.sort_custom(func(x: Agents.Unit, y: Agents.Unit) -> bool:
		var dx := x.pos.distance_squared_to(water)
		var dy := y.pos.distance_squared_to(water)
		return dx < dy or (dx == dy and x.serial < y.serial))
	var e := water_in.orthogonal()
	var spots: Array[Vector2] = []
	for off: Vector2 in [Vector2(1.7, 0.2), Vector2(-1.7, 0.25), Vector2(2.05, 0.65), Vector2(-2.05, 0.7), Vector2(1.45, 0.85), Vector2(-1.45, 0.9)]:
		var p := water + e * off.x - water_in * off.y
		var on: Game.Bld = g.occ.get(_tile(p))
		if g.fest.free_at(p) and (on == null or on.id == "jalan") and p.distance_to(into) > 1.7:
			spots.append(p)
	for k in mini(mini(l.size(), spots.size()), 2 if Prefs.low else KIDS):
		var u: Agents.Unit = l[k]
		if wave.bows.has(u):
			wave._release(wave.bows[u], true)
		a.kith._leave_scene(u)
		u.director = self   # (Agents lets go of them at its next step: then they set out)
		kids.append([u, spots[k], false])

func _free_kids() -> void:
	for e: Array in kids:
		var u: Agents.Unit = e[0]
		if u != null and is_instance_valid(u.node) and u.director == self:
			u.director = null
			u.worn = "-"
	kids.clear()

# ---------- people make way ----------

## Whoever is on their way, or close by it, is SEEN to step aside before they come and back again after they have passed.
## Only what is seen of them moves: their own way, their work and their time stay as they were (as Moving.give_room).
func _make_way(dt: float) -> void:
	if Agents.HEADLESS and not ALWAYS:
		return
	var rings := _rings()
	for l: Array[Agents.Unit] in a._everyone:
		if is_same(l, wave.list):
			continue
		for u: Agents.Unit in l:
			_step_aside(u, rings, dt)
	for u: Variant in shoved.keys():
		if not is_instance_valid(u) or (u as Agents.Unit).gone:
			shoved.erase(u)

## The room they need, now and on the next tiles of the way: [x, y, radius], one after another.
func _rings() -> Array[Vector3]:
	var out: Array[Vector3] = []
	if kind == "":
		return out
	var body := float(ASIDE[kind])
	var beside: Array[Walker] = []
	for w in walkers:
		if w.out and not w.part.begins_with("bear") and w.side > 0.45 and w.post == Vector2.INF and not (w.part == "guide" and astride):
			beside.append(w)
	var going := not turning and st in ["go", "back", "come", "away", "wash_go", "wash_back"]
	if going:
		var d := s - 2.6
		while d <= s + ASIDE_AHEAD:
			var p := at(d)
			if d < s:   # those who walk behind
				out.append(Vector3(p.x, p.y, ASIDE_FOOT))
			else:
				_ring_body(out, p, _dir(d), body, beside)
			d += 0.45
		_ring_heralds(out)
	else:
		if turning and v <= 0.0 and st in ["go", "back"]:   # it turns about: so far its head and its tail reach
			out.append(Vector3(P.x, P.y, 1.08))
		_ring_body(out, P, Vector2(sin(H), cos(H)), body, beside)
	for w in walkers:
		if w.out and not w.part.begins_with("bear") and w.u.node.visible and w.u != guide and (w.u != ruler or (not riding and k_ride <= 0.0)):
			out.append(Vector3(w.u.pos.x, w.u.pos.y, 0.38 if w.moving else 0.3))
	return out

func _ring_body(out: Array[Vector3], p: Vector2, f: Vector2, r: float, beside: Array[Walker]) -> void:
	for k: float in [-0.45, 0.1, 0.62]:
		out.append(Vector3(p.x + f.x * k, p.y + f.y * k, r))
	for w in beside:
		var q := p + f * w.ahead + Vector2(f.y, -f.x) * w.side
		out.append(Vector3(q.x, q.y, 0.4))

## The heralds before them, a little further on.
func _ring_heralds(out: Array[Vector3]) -> void:
	for w in walkers:
		if w.ahead > 1.0 and w.out:
			for k: float in [0.4, 0.8]:
				var c := at(s + w.ahead + k)
				var d := _dir(s + w.ahead + k)
				out.append(Vector3(c.x + d.y * w.side, c.y - d.x * w.side, 0.4))

static func _clear(p: Vector2, rings: Array[Vector3]) -> bool:
	for c in rings:
		var x := p.x - c.x
		var y := p.y - c.y
		if x * x + y * y < c.z * c.z:
			return false
	return true

func _step_aside(u: Agents.Unit, rings: Array[Vector3], dt: float) -> void:
	if u.node == null or not is_instance_valid(u.node):
		return
	var was: Array = shoved.get(u, [])
	var far := kind == "" or absf(u.pos.x - P.x) > 5.0 or absf(u.pos.y - P.y) > 5.0
	if (far and was.is_empty()) or not u.node.visible or u.lying or u.director == self:
		return
	var base := u.node.position
	if not was.is_empty() and base.is_equal_approx(was[0]):
		base -= Vector3((was[1] as Vector2).x, 0, (was[1] as Vector2).y)   # (nobody has placed them since: not twice)
	var old: Vector2 = was[1] if not was.is_empty() else Vector2.ZERO
	var want: Vector2 = was[2] if not was.is_empty() else Vector2.ZERO
	var next := float(was[3]) - dt if not was.is_empty() else 0.0
	var p := Vector2(base.x, base.z)
	if far or _clear(p, rings):
		want = Vector2.ZERO
	elif (want == Vector2.ZERO or not _clear(p + want, rings)) and next <= 0.0:
		want = _off(p, rings, old)
		next = 0.25   # (looked for a few times a second, not in every picture)
	var now := old.move_toward(want, ASIDE_PACE * dt)
	if now == Vector2.ZERO and want == Vector2.ZERO:
		if not was.is_empty():
			shoved.erase(u)
			u.node.position = base
		return
	u.node.position = base + Vector3(now.x, 0, now.y)
	shoved[u] = [u.node.position, now, want, next]

## The shortest way out of the room they need, on free ground, rather to the side one has already gone to.
func _off(p: Vector2, rings: Array[Vector3], old: Vector2) -> Vector2:
	var best := old
	var bs := 1e9
	var stay := 0.8 if old.length() < 0.2 else 2.4   # (nobody who has stepped aside crosses to the other side before them)
	for k in 16:
		var d := Vector2.from_angle(k * TAU / 16.0)
		for n in range(1, 15):
			var o := d * (n * 0.1)
			var w := o.length() + o.distance_to(old) * stay
			if w >= bs:
				break
			if _clear(p + o, rings):
				if g.fest.free_at(p + o):
					bs = w
					best = o
				break
	return best

## Everybody is where they really are again.
func _put_back() -> void:
	for u: Variant in shoved.keys():
		if is_instance_valid(u) and is_instance_valid((u as Agents.Unit).node):
			var e: Array = shoved[u]
			var n := (u as Agents.Unit).node
			if n.position.is_equal_approx(e[0]):
				n.position -= Vector3((e[1] as Vector2).x, 0, (e[1] as Vector2).y)
	shoved.clear()
