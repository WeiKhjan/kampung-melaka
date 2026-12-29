class_name SmallLife
extends Node3D
## Small life: the animals one finds when looking closely. Doves on the roofs, egrets in the paddy, a kingfisher on
## its post, fish rising, fireflies flashing together along the river at night, and so on (KINDS). Each kind is few,
## lives where the land suits it and is out at its own hours; a place shows at most MOST kinds at once (the cast,
## chosen again every little while, when the hour turns and when rain comes or goes). Each does two or three things
## and reacts when people come near: it steps aside, flies up or slips into the water, so that nobody walks through it.
##
## Nothing here is a task, a cost or a warning, nothing is taken from the stores and nothing is saved. The animals
## only look at the game (where people are, what is built, the hour and the weather) and never write to it, and they
## throw their own dice (_rng): the luck of the kampung is the same with them as without. Not in a short run (Cabaran).
## The cats and the hens of the yards are Kin's (kin.gd), butterflies, the birds crossing the sky and the common
## fireflies are Fx's, the buffalo is Kerbau: those are only named here when tapped.
##
## Drawn cheaply: every pose of a kind is one MultiMesh for all of that kind; nothing on the ground is drawn from far
## off (FAR); in the Saver setting there are half as many of each and fewer kinds at once.
##
## For others:   SmallLife.sights()        where something small is going on now (the camera that sits back)
##               SmallLife.who_is_where()  which kinds live where on this land (the ear)
##               tap(screen point)         the name of the animal under the finger, in a small line
## Every text is [中文, English, Bahasa Melayu].

const MOST := 6          # kinds out at once (MOST_LOW in the Saver setting)
const MOST_LOW := 4
const FAR := 19.0        # zoom from which nothing on the ground is drawn
const RECAST := 45.0     # seconds between two looks at who should be out
const HOURS := ["dawn", "day", "dusk", "night"]

## id -> what it is. n: its name; d: one plain fact; hours: how much it likes to be out at dawn, by day, at dusk, at
## night (0: never); wet: the same in the rain; count: how many; poses: its meshes (SmallArt); fly: the poses that
## beat their wings; shade: whether it throws a shadow; sound: what the ear may make of it. New ones at the end.
const KINDS := {
	"tekukur": {"n": ["斑鸠", "Spotted Dove", "Tekukur"],
		"d": ["珠颈斑鸠爱停在屋脊上咕咕叫，一有动静就一齐飞起。", "Spotted doves sit cooing on the roof ridge, and all fly up together at a fright.", "Tekukur suka bertenggek di bumbung sambil berkukur, lalu terbang serentak bila terkejut."],
		"hours": [1.0, 0.8, 0.7, 0.0], "wet": 0.2, "count": 5, "poses": ["dove", "dove_fly"], "fly": [1], "shade": true, "sound": "coo"},
	"bangau": {"n": ["白鹭", "Egret", "Bangau"],
		"d": ["白鹭跟在犁后面，捡翻出来的小虫和泥鳅。", "Egrets step behind the plough for the worms and small fish it turns up.", "Bangau mengekori bajak untuk mematuk cacing dan anak ikan yang terbongkar."],
		"hours": [0.9, 1.0, 0.6, 0.0], "wet": 0.7, "count": 3, "poses": ["egret", "egret_peck", "egret_fly"], "fly": [2], "shade": true, "sound": ""},
	"ikan": {"n": ["跃水的鱼", "Rising Fish", "Ikan Timbul"],
		"d": ["清晨和傍晚，鱼儿浮上来吃水面的小虫，留下一圈圈水纹。", "At dawn and dusk the fish come up for insects and leave rings on the water.", "Pagi dan senja, ikan timbul menyambar serangga dan meninggalkan riak di air."],
		"hours": [1.0, 0.5, 1.0, 0.4], "wet": 0.6, "count": 2, "poses": ["fish"], "fly": [], "shade": false, "sound": "plop"},
	"raja_udang": {"n": ["翠鸟", "Kingfisher", "Raja Udang"],
		"d": ["翠鸟守在水边的枝头，看准了就一头扎进水里叼鱼。", "A kingfisher waits on a perch over the water, then dives headlong for a fish.", "Raja udang menunggu di ranting tepi air, lalu menjunam menyambar ikan."],
		"hours": [0.8, 1.0, 0.5, 0.0], "wet": 0.3, "count": 1, "poses": ["kingfisher", "kingfisher_fish", "kingfisher_fly"], "fly": [2], "shade": true, "sound": ""},
	"kelip": {"n": ["萤火虫", "Fireflies", "Kelip-kelip"],
		"d": ["河边的萤火虫聚在一棵树上，一齐亮、一齐暗，像一盏灯。", "Kelip-kelip: fireflies that gather in a riverside tree and flash together like one lamp.", "Kelip-kelip berkumpul di pokok tepi sungai dan berkelip serentak seperti sebuah pelita."],
		"hours": [0.0, 0.0, 0.3, 1.0], "wet": 0.0, "count": 3, "poses": [], "fly": [], "shade": false, "sound": ""},
}
## The ones that others keep, for the name under the finger.
const OTHERS := {
	"kucing": {"n": ["猫", "Cat", "Kucing"],
		"d": ["甘榜的猫白天在台阶上打盹，渔夫一回来就守在码头。", "The kampung cat naps on the steps by day and waits at the jetty when the boats come in.", "Kucing kampung tidur di tangga pada siang hari dan menunggu di jeti bila nelayan pulang."]},
	"ayam": {"n": ["鸡", "Hen", "Ayam"],
		"d": ["家家院子里都养几只鸡，白天自己找食，天黑回窝。", "Every yard keeps a few hens: they scratch about by day and go to roost at dark.", "Setiap laman ada beberapa ekor ayam: mencakar tanah pada siang hari, pulang ke reban bila gelap."]},
}

class Critter:
	var k := 0
	var pos := Vector3.ZERO
	var yaw := 0.0
	var home := Vector3.ZERO
	var from := Vector3.ZERO
	var to := Vector3.ZERO
	var state := "away"
	var t := 0.0
	var wait := 0.0
	var pose := -1
	var ph := 0.0          # its own phase, 0..1: so that no two move alike
	var n := 0
	var aux := Vector3.ZERO

class Band:
	var id := ""
	var def := {}
	var want := false      # in the cast now
	var luck := 0.0        # this turn's share of chance in the choice
	var spots: Array = []  # where it can be on this land (what an entry is depends on the kind)
	var all: Array[Critter] = []
	var mms: Array[MultiMeshInstance3D] = []
	var props: Array[Node3D] = []
	var state := "away"
	var t := 0.0
	var wait := 0.0
	var at := -1           # which of its spots it is at
	var next := -1
	var stir := 0.0        # seconds left in which it is worth looking at
	var what := ""         # ...and what it is doing then
	var did := {}          # what it has been seen to do, and how often (checks)
	func out() -> bool:
		return state != "away"

static var live: SmallLife      # the one of the kampung on screen (null: none)
static var told := {}           # kind -> true: its fact has been shown (this sitting)

var terrain: Terrain
var game: Game
var rig: CamRig
var sky: DaySky
var main: Node
var bands := {}                 # id -> Band
var clock := 0.0
var low := false
var cost_us := 0                # time spent here, all told, and in how many frames (checks)
var frames := 0
var cast_at := ""               # the hour and weather the cast was last chosen for
var hold := PackedStringArray() # review: only these are out, whatever the hour (empty: the usual choice)
var keep_out: Array = []        # [middle, radius] of the feasts' scenes: nobody small goes there
var _rng := RandomNumberGenerator.new()
var _site := -1
var _blds := -1
var _cast_t := 0.0
var _scan_t := 0.0
var _survey_t := 0.0
var _cells := {}                # Vector2i (2 x 2 tiles) -> the people there
var _rings: MultiMeshInstance3D
var _ring_free := 0
var _ring_t := PackedFloat32Array()   # each ring: when it began (-1: not on)
var _ring_at := PackedVector3Array()
var _ring_size := PackedFloat32Array()
var _roofs := {}                # mesh -> where birds can sit on it, in its own frame
var _tag: Control
var _tag_t := 0.0
var _tag_for := Vector3.ZERO
var _tag_life := 3.0

const RINGS := 10
const RING_SECS := 2.3

func setup(terrain_: Terrain, game_: Game, rig_: CamRig, sky_: DaySky, main_: Node = null) -> void:
	terrain = terrain_
	game = game_
	rig = rig_
	sky = sky_
	main = main_
	live = self
	low = Prefs.low
	for id: String in KINDS:
		var band := Band.new()
		band.id = id
		band.def = KINDS[id]
		bands[id] = band
	_make_rings()
	_begin()

func _exit_tree() -> void:
	if live == self:
		live = null

## Everything anew: another place, or the Saver setting turned on or off.
func _begin() -> void:
	_site = Terrain.site_id
	_rng.seed = 90210 + _site * 7919   # their own dice: the same animals in the same place every time
	clock = 0.0
	for id: String in bands:
		var band: Band = bands[id]
		for mi in band.mms:
			mi.queue_free()
		for n in band.props:
			n.queue_free()
		band.mms.clear()
		band.props.clear()
		band.all.clear()
		band.spots.clear()
		band.state = "away"
		band.want = false
		band.at = -1
		band.next = -1
		band.stir = 0.0
		var n := count_of(id)
		for k in n:
			var c := Critter.new()
			c.k = k
			c.ph = _rng.randf()
			band.all.append(c)
		var fly: Array = band.def["fly"]
		var poses: Array = band.def["poses"]
		for p in poses.size():
			band.mms.append(_swarm(SmallArt.mesh(poses[p]), n, p in fly, bool(band.def["shade"]) and not (p in fly)))
	_blds = -1
	_survey_t = 0.0
	_cast_t = 0.0
	cast_at = ""

## How many of a kind there are: half as many in the Saver setting.
func count_of(id: String) -> int:
	var n := int(KINDS[id]["count"])
	return (n + 1) / 2 if low else n

func set_low(v: bool) -> void:
	if v != low:
		low = v
		_begin()

func _swarm(mesh: Mesh, n: int, flies: bool, shade: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = flies
	mm.use_colors = flies
	mm.mesh = mesh
	mm.instance_count = n
	for k in n:
		mm.set_instance_transform(k, GONE)
		if flies:
			mm.set_instance_color(k, Color.WHITE)
			mm.set_instance_custom_data(k, Color(_rng.randf(), 1.0, 0.0, 0.25))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.custom_aabb = AABB(Vector3(0, -1, 0), Vector3(Terrain.N, 12, Terrain.N))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shade and not low else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

const GONE := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3(0, -50, 0))

# ---------- the frame ----------

func _process(dt: float) -> void:
	if terrain == null or sky == null or dt <= 0.0:
		return
	var us := Time.get_ticks_usec()
	if _site != Terrain.site_id or low != Prefs.low:
		low = Prefs.low
		_begin()
	clock += dt
	_scan_t -= dt
	if _scan_t <= 0.0:
		_scan_t = 0.25
		_scan_people()
	_survey_t -= dt
	if _survey_t <= 0.0:
		_survey_t = 6.0
		_survey()
	_cast_t -= dt
	var now := hour() + ("/rain" if sky.raining else "")
	if _cast_t <= 0.0 or now != cast_at:
		_cast_t = RECAST
		cast_at = now
		_cast()
	var near := rig == null or rig.zoom < FAR
	for id: String in bands:
		var band: Band = bands[id]
		band.stir = maxf(0.0, band.stir - dt)
		if not band.want and not band.out():
			continue
		match id:
			"tekukur": _doves(band, dt)
			"bangau": _egrets(band, dt)
			"ikan": _fish(band, dt)
			"raja_udang": _kingfisher(band, dt)
			"kelip": _kelip(band, dt)
		for mi in band.mms:
			mi.visible = near
	_run_rings(dt)
	_run_tag(dt)
	cost_us += Time.get_ticks_usec() - us
	frames += 1

## The hour as the animals know it.
func hour() -> String:
	var t := sky.t
	if t < 0.07 or t >= 0.965:
		return "dawn"
	if t < 0.43:
		return "day"
	if t < 0.56:
		return "dusk"
	return "night"

## How much a kind wants to be out now (0: not at all).
func liking(id: String) -> float:
	var band: Band = bands[id]
	if band.spots.is_empty():
		return 0.0
	var w := float(band.def["hours"][HOURS.find(hour())])
	if sky.raining:
		w *= float(band.def["wet"])
	return w

## Who is out: the kinds that like the hour best, MOST of them at the most. Whoever is out already stays if it can
## (nobody is sent home for a whim), and a little chance turns the rest round from one look to the next.
func _cast() -> void:
	var most := MOST_LOW if low else MOST
	if not hold.is_empty():
		for id: String in bands:
			(bands[id] as Band).want = id in hold and not (bands[id] as Band).spots.is_empty()
		return
	var list: Array = []
	for id: String in bands:
		var band: Band = bands[id]
		band.luck = _rng.randf() * 0.35
		var w := liking(id)
		if w <= 0.0:
			band.want = false
			continue
		list.append([w + band.luck + (0.25 if band.want else 0.0), id])
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for k in list.size():
		(bands[list[k][1]] as Band).want = k < most

## Which kinds are out now (in the cast, or still on their way home).
func cast() -> PackedStringArray:
	var out := PackedStringArray()
	for id: String in bands:
		if (bands[id] as Band).want:
			out.append(id)
	return out

# ---------- people ----------

## Where everybody is, in squares of two tiles: asked many times a second by the animals.
func _scan_people() -> void:
	_cells.clear()
	keep_out.clear()
	if game == null or game.agents == null:
		return
	for l: Array in game.agents._everyone:
		for u: Agents.Unit in l:
			if u.gone or u.dead or u.node == null or not u.node.visible:
				continue
			var c := Vector2i(floori(u.pos.x * 0.5), floori(u.pos.y * 0.5))
			if not _cells.has(c):
				_cells[c] = []
			(_cells[c] as Array).append(u)
	# a feast's great scene: its people in a ring, and room around them
	if game.fest != null:
		for a: Festival.Act in game.fest.acts:
			if a.over or a.parts.size() < 3:
				continue
			var mid := Vector2.ZERO
			var n := 0
			for p: Festival.Part in a.parts:
				if p.u != null:
					mid += p.u.pos
					n += 1
			if n < 3:
				continue
			mid /= n
			var r := 0.0
			for p: Festival.Part in a.parts:
				if p.u != null:
					r = maxf(r, p.u.pos.distance_to(mid))
			keep_out.append([mid, minf(r, 6.0) + 1.5])

## The nearest of the people within r of a point (null: nobody). moving: only those on the move.
func person_near(p: Vector2, r: float, moving := false) -> Agents.Unit:
	var best: Agents.Unit = null
	var bd := r * r
	var c0 := Vector2i(floori((p.x - r) * 0.5), floori((p.y - r) * 0.5))
	var c1 := Vector2i(floori((p.x + r) * 0.5), floori((p.y + r) * 0.5))
	for cy in range(c0.y, c1.y + 1):
		for cx in range(c0.x, c1.x + 1):
			var l: Variant = _cells.get(Vector2i(cx, cy))
			if l == null:
				continue
			for u: Agents.Unit in l:
				var d := u.pos.distance_squared_to(p)
				if d < bd and (not moving or u.vel > 0.05):
					bd = d
					best = u
	return best

## Inside a feast's scene?
func in_scene(p: Vector2) -> bool:
	for e: Array in keep_out:
		if (e[0] as Vector2).distance_to(p) < float(e[1]):
			return true
	return false

# ---------- the ground ----------

## Open ground where a small animal may be: dry, no trunk or stone, nothing built, clear of every wall, post and step.
func free_at(p: Vector2, wide := 3) -> bool:
	if p.x < 0.6 or p.y < 0.6 or p.x > Terrain.N - 0.6 or p.y > Terrain.N - 0.6:
		return false
	if Terrain.water_dist(p.x, p.y) < 0.12:
		return false
	var t := Vector2i(floori(p.x), floori(p.y))
	if terrain.tile(t.x, t.y) in [Terrain.ROCK, Terrain.WATER, Terrain.ORE, Terrain.CAVE]:
		return false
	if not terrain.bars(p, 0.1).is_empty():
		return false
	if game != null:
		var on: Game.Bld = game.occ.get(t)
		if on != null and on.id != "jalan":
			return false
		if game.grid.is_point_solid(t) or not game.agents._room_at(p, wide):
			return false
	return true

func ground_y(p: Vector2) -> float:
	return terrain.height(p.x, p.y)

## Open water a little way out from the bank (a river, a pond, a lake: not the sea), clear of bridges, boats and piers.
func calm_water(p: Vector2, deep := 0.25) -> bool:
	if p.x < 1.0 or p.y < 1.0 or p.x > Terrain.N - 1.0 or p.y > Terrain.SEA_Z - 1.5:
		return false
	var wd := Terrain.water_dist(p.x, p.y)
	if wd > -deep or Terrain.sea_w(p.x, p.y, wd) > 0.2:
		return false
	var f := Terrain.fall_at()
	if f.distance_to(p) < 3.0:
		return false   # (the pool under the falls is all foam)
	for d: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var t := Vector2i(floori(p.x), floori(p.y)) + d
		if terrain.bridge.has(t) or terrain.ferry.has(t) or (game != null and game.occ.has(t)):
			return false
	for s: Vector3 in terrain.snags:
		if Vector2(s.x, s.y).distance_to(p) < s.z + 0.4:
			return false
	return true

# ---------- drawing ----------

func _xf(c: Critter, s := 1.0, pitch := 0.0, roll := 0.0) -> Transform3D:
	var b := Basis(Vector3.UP, c.yaw)
	if pitch != 0.0:
		b = b * Basis(Vector3.RIGHT, pitch)
	if roll != 0.0:
		b = b * Basis(Vector3.BACK, roll)
	return Transform3D(b.scaled(Vector3(s, s, s)) if s != 1.0 else b, c.pos)

## Shows one of a band in a pose (-1: not at all).
func _show(band: Band, c: Critter, pose: int, xf := Transform3D.IDENTITY) -> void:
	if c.pose != pose:
		if c.pose >= 0:
			band.mms[c.pose].multimesh.set_instance_transform(c.k, GONE)
		c.pose = pose
	if pose >= 0:
		band.mms[pose].multimesh.set_instance_transform(c.k, xf)

## Along the way it flies: a bird's frame at p, looking where it goes.
func _flying(p: Vector3, ahead: Vector3, s := 1.0, bank := 0.0) -> Transform3D:
	var d := ahead
	if d.length_squared() < 0.000001:
		d = Vector3.FORWARD
	d = d.normalized()
	if absf(d.y) > 0.92:
		d = (d + Vector3(0.3, 0, 0.3)).normalized()
	var b := Basis.looking_at(-d, Vector3.UP)
	if bank != 0.0:
		b = b * Basis(Vector3.BACK, bank)
	return Transform3D(b.scaled(Vector3(s, s, s)) if s != 1.0 else b, p)

## From a to b through the air: up, a turn round and down again. u 0..1.
static func arc(a: Vector3, b: Vector3, u: float, lift: float, swirl: float, ph: float) -> Vector3:
	var e := u * u * (3.0 - 2.0 * u)
	var p := a.lerp(b, e)
	var s := sin(u * PI)
	p.y += lift * s
	if swirl > 0.0:
		var ang := ph * TAU + u * TAU
		p += Vector3(cos(ang) - cos(ph * TAU), 0, sin(ang) - sin(ph * TAU)) * swirl * s
	return p

func _note(band: Band, what: String, secs := 4.0) -> void:
	band.did[what] = int(band.did.get(what, 0)) + 1
	band.what = what
	band.stir = maxf(band.stir, secs)

# ---------- rings on the water ----------

func _make_rings() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = SmallArt.mesh("ring")
	mm.instance_count = RINGS
	_ring_t.resize(RINGS)
	_ring_at.resize(RINGS)
	_ring_size.resize(RINGS)
	for k in RINGS:
		_ring_t[k] = -1.0
		mm.set_instance_transform(k, GONE)
		mm.set_instance_color(k, Color(1, 1, 1, 0))
	_rings = MultiMeshInstance3D.new()
	_rings.multimesh = mm
	_rings.custom_aabb = AABB(Vector3(0, -1, 0), Vector3(Terrain.N, 2, Terrain.N))
	_rings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_rings)

## A ring spreads on the water at p.
func ring(p: Vector3, size := 0.55) -> void:
	var k := _ring_free
	_ring_free = (_ring_free + 1) % RINGS
	_ring_t[k] = 0.0
	_ring_at[k] = Vector3(p.x, Terrain.WATER_Y + 0.016, p.z)
	_ring_size[k] = size

func _run_rings(dt: float) -> void:
	var mm := _rings.multimesh
	var dim := 1.0 - 0.55 * sky.night
	for k in RINGS:
		if _ring_t[k] < 0.0:
			continue
		_ring_t[k] += dt
		var u := _ring_t[k] / RING_SECS
		if u >= 1.0:
			_ring_t[k] = -1.0
			mm.set_instance_transform(k, GONE)
			continue
		var s := _ring_size[k] * (0.15 + 0.85 * sqrt(u))
		mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3(s, 1, s)), _ring_at[k]))
		mm.set_instance_color(k, Color(0.9, 0.96, 1.0, (1.0 - u) * 0.7 * dim))

# ---------- where each kind can be ----------

## Looks the land over: once for what the land itself gives (water, banks), and again whenever something has been
## built or pulled down, for what stands on it (roofs, paddies).
func _survey() -> void:
	var first := (bands["ikan"] as Band).spots.is_empty() and _blds < 0
	if first:
		_survey_water()
	var n := game.blds.size() if game != null else 0
	var sig := n
	if game != null:
		for b in game.blds:
			sig = (sig * 31 + b.i * 7 + b.j * 13 + b.lvl + int(b.rot * 10.0)) % 1000003
	if sig != _blds or first:
		_blds = sig
		_survey_built()

## Still and running fresh water for the fish, posts for the kingfisher, trees on the bank for the fireflies.
func _survey_water() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4711 + _site
	var fish: Array = []
	var posts: Array = []
	var trees: Array = []
	for k in 2600:
		var p := Vector2(rng.randf_range(1.5, Terrain.N - 1.5), rng.randf_range(2.0, Terrain.SEA_Z - 1.5))
		var wd := Terrain.water_dist(p.x, p.y)
		if wd < -0.3 and fish.size() < 60 and calm_water(p, 0.3):
			fish.append(Vector3(p.x, Terrain.WATER_Y, p.y))
		elif wd < -0.1 and wd > -0.28 and posts.size() < 24 and calm_water(p, 0.1) and _bank_dir(p) != Vector2.ZERO:
			var ok := true
			for e: Array in posts:
				if Vector2(e[0].x, e[0].z).distance_to(p) < 2.2:
					ok = false
			if ok:
				var out := -_bank_dir(p)   # towards the open water
				var w := p + out * 0.75
				if calm_water(w, 0.3):
					posts.append([Vector3(p.x, Terrain.WATER_Y, p.y), Vector3(w.x, Terrain.WATER_Y, w.y), rng.randf() * TAU])
		elif wd > 0.15 and wd < 0.9 and trees.size() < 40 and Terrain.has_river() and Terrain.river_dist(p.x, p.y) < 1.0 and p.y > Terrain.SEA_Z - Terrain.LAND * 0.75 and free_at(p):
			trees.append(Vector3(p.x, maxf(ground_y(p), 0.0), p.y))
	(bands["ikan"] as Band).spots = fish
	(bands["raja_udang"] as Band).spots = posts
	_plant_posts(bands["raja_udang"])
	(bands["kelip"] as Band).spots = _spread(trees, 3.0, 9)

## The way to the nearest dry land from a point on the water (zero: none within a tile).
func _bank_dir(p: Vector2) -> Vector2:
	var best := Vector2.ZERO
	var bd := -99.0
	for k in 8:
		var d := Vector2.from_angle(k * TAU / 8.0)
		var wd := Terrain.water_dist(p.x + d.x * 0.5, p.y + d.y * 0.5)
		if wd > bd:
			bd = wd
			best = d
	return best if bd > 0.05 else Vector2.ZERO

## Some of the points, none nearer to another than `apart`.
func _spread(pts: Array, apart: float, most: int) -> Array:
	var out: Array = []
	for p: Vector3 in pts:
		var ok := true
		for q: Vector3 in out:
			if Vector2(p.x - q.x, p.z - q.z).length() < apart:
				ok = false
				break
		if ok:
			out.append(p)
			if out.size() >= most:
				break
	return out

## Roofs for the doves and bunds for the egrets.
func _survey_built() -> void:
	var roofs: Array = []
	var fields: Array = []
	if game != null:
		for b in game.blds:
			if b.node == null or not is_instance_valid(b.node):
				continue
			if b.id in ["rumah", "rumah_panjang", "gudang"] and roofs.size() < 14:
				var pts := _roof(b)
				if pts.size() >= (bands["tekukur"] as Band).all.size():
					roofs.append([b, pts])
			elif b.id == "sawah" and fields.size() < 8:
				var pts := PackedVector3Array()
				for q: Vector3 in BUND:
					pts.append(b.node.transform * q)
				fields.append([b, pts])
	for e: Array in [["tekukur", roofs], ["bangau", fields]]:
		var band: Band = bands[e[0]]
		var on: Game.Bld = band.spots[band.at][0] if band.at >= 0 and band.at < band.spots.size() else null
		var to: Game.Bld = band.spots[band.next][0] if band.next >= 0 and band.next < band.spots.size() else null
		band.spots = e[1]
		var at := -1
		var next := -1
		for k in band.spots.size():
			if band.spots[k][0] == on:
				at = k
			if band.spots[k][0] == to:
				next = k
		if band.state == "up":
			band.next = next   # (the roof they were making for has gone: away, and back another time)
		elif band.out():
			band.at = at
			if at < 0:   # the roof or the field they were on has gone: up and off to another
				_flush(band, "moved")

## Where an egret stands on the bunds of a paddy, in the field's own frame: along the left and the back, away from
## the lane the buffalo walks, the hut and the places of the farmers. Three stretches (from, to): one to a bird.
const BUND: Array[Vector3] = [Vector3(0.09, 0.09, 0.4), Vector3(0.09, 0.09, 1.25), Vector3(0.5, 0.09, 0.09), Vector3(1.9, 0.09, 0.09), Vector3(0.09, 0.09, 1.72), Vector3(0.09, 0.09, 2.6)]

## Where birds can sit on a building's roof: the highest broad part of its mesh (the ridge), not a finial or a pole.
## The mesh is looked at once (in its own frame) and the answer kept.
func _roof(b: Game.Bld) -> PackedVector3Array:
	var out := PackedVector3Array()
	var mi := b.mesh
	if mi == null or not is_instance_valid(mi) or mi.mesh == null or not mi.is_inside_tree():
		return out
	var m := mi.mesh
	if not _roofs.has(m):
		_roofs[m] = _ridge(m)
	var xf := mi.global_transform
	for p: Vector3 in _roofs[m]:
		out.append(xf * p)
	return out

const RIDGE_CELL := 0.03

## The ridge of a mesh: its triangles near the top are drawn into a small height map, and the highest cells that have
## neighbours as high as themselves along some line are taken, a hand apart.
static func _ridge(m: Mesh) -> PackedVector3Array:
	var out := PackedVector3Array()
	var box := m.get_aabb()
	if box.size.y < 0.4:
		return out
	var tris: Array = []   # [a, b, c] of the upper part
	var from := box.end.y - maxf(0.35, box.size.y * 0.3)
	for s in m.get_surface_count():
		var arr := m.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: Variant = arr[Mesh.ARRAY_INDEX]
		if idx == null or (idx as PackedInt32Array).is_empty():
			continue
		var ix: PackedInt32Array = idx
		for k in range(0, ix.size() - 2, 3):
			var a := v[ix[k]]
			var c := v[ix[k + 1]]
			var d := v[ix[k + 2]]
			if maxf(a.y, maxf(c.y, d.y)) < from:
				continue
			var nrm := (c - a).cross(d - a)
			if absf(nrm.y) < 0.2 * nrm.length():
				continue   # (a wall, a post: nothing to sit on)
			tris.append([a, c, d])
	var w := int(box.size.x / RIDGE_CELL) + 1
	var d2 := int(box.size.z / RIDGE_CELL) + 1
	var h := PackedFloat32Array()
	h.resize(w * d2)
	h.fill(-99.0)
	for t: Array in tris:
		var a: Vector3 = t[0]
		var c: Vector3 = t[1]
		var e: Vector3 = t[2]
		var x0 := int((minf(a.x, minf(c.x, e.x)) - box.position.x) / RIDGE_CELL)
		var x1 := int((maxf(a.x, maxf(c.x, e.x)) - box.position.x) / RIDGE_CELL)
		var z0 := int((minf(a.z, minf(c.z, e.z)) - box.position.z) / RIDGE_CELL)
		var z1 := int((maxf(a.z, maxf(c.z, e.z)) - box.position.z) / RIDGE_CELL)
		var den := (c.z - e.z) * (a.x - e.x) + (e.x - c.x) * (a.z - e.z)
		if absf(den) < 0.0000001:
			continue
		for cz in range(maxi(z0, 0), mini(z1, d2 - 1) + 1):
			var pz := box.position.z + (cz + 0.5) * RIDGE_CELL
			for cx in range(maxi(x0, 0), mini(x1, w - 1) + 1):
				var px := box.position.x + (cx + 0.5) * RIDGE_CELL
				var l1 := ((c.z - e.z) * (px - e.x) + (e.x - c.x) * (pz - e.z)) / den
				var l2 := ((e.z - a.z) * (px - e.x) + (a.x - e.x) * (pz - e.z)) / den
				var l3 := 1.0 - l1 - l2
				if l1 < 0.0 or l2 < 0.0 or l3 < 0.0:
					continue
				var y := l1 * a.y + l2 * c.y + l3 * e.y
				if y > h[cz * w + cx]:
					h[cz * w + cx] = y
	# cells that are a top (nothing higher close by) and part of something broad (not a spike)
	var cand: Array = []
	for cz in range(2, d2 - 2):
		for cx in range(2, w - 2):
			var y := h[cz * w + cx]
			if y < from:
				continue
			var top := true
			var along := 0
			for dz in range(-2, 3):
				for dx in range(-2, 3):
					var q := h[(cz + dz) * w + cx + dx]
					if q > y + 0.004:
						top = false
					if q > y - 0.02 and (dx != 0 or dz != 0):
						along += 1
			if top and along >= 3:
				cand.append(Vector3(box.position.x + (cx + 0.5) * RIDGE_CELL, y, box.position.z + (cz + 0.5) * RIDGE_CELL))
	cand.sort_custom(func(p: Vector3, q: Vector3) -> bool: return p.y > q.y)
	for p: Vector3 in cand:
		if not out.is_empty() and p.y < out[0].y - 0.1:
			break
		var ok := true
		for q in out:
			if Vector2(p.x - q.x, p.z - q.z).length() < 0.24:
				ok = false
				break
		if ok:
			out.append(p)
			if out.size() >= 8:
				break
	return out

# ---------- birds that sit together and fly up together ----------

## Sends a band up: to another of its spots, or away for good (next = -1) when it is no longer wanted.
func _flush(band: Band, why: String) -> void:
	var n := band.spots.size()
	band.next = -1
	if band.want and n > 0:
		band.next = _rng.randi() % n
		if band.next == band.at and n > 1:
			band.next = (band.next + 1 + _rng.randi() % (n - 1)) % n
	band.state = "up"
	band.t = 0.0
	for c in band.all:
		c.from = c.pos
		c.state = "up"
		c.n = -1
		c.t = -_rng.randf() * 0.5   # not all in the same instant
	if why != "":
		_note(band, why, 5.0)

## Somewhere off the land to come from and go to: over the forest in the north.
func _afar(near: Vector3) -> Vector3:
	return Vector3(clampf(near.x + _rng.randf_range(-8.0, 8.0), 2.0, Terrain.N - 2.0), 7.0, maxf(near.z - 14.0, -3.0))

## The birds of a band in the air, each along its own bow from where it sat to where it will sit (`perch`: the place
## of each at the spot they are going to). True when all are down.
func _in_air(band: Band, dt: float, fly_pose: int, perch: Callable, speed: float, lift: float, swirl: float, s := 1.0) -> bool:
	var down := true
	for c in band.all:
		if c.state != "up":
			continue
		c.t += dt
		if c.t < 0.0:
			down = false
			continue
		if c.n == -1:   # just off: where to, and how long it takes
			c.to = perch.call(c) if band.next >= 0 else _afar(c.from)
			c.n = -2
			c.wait = maxf(1.2, c.from.distance_to(c.to) / speed + swirl * 2.0)
		var u := c.t / c.wait
		if u >= 1.0:
			c.pos = c.to
			c.state = "sit" if band.next >= 0 else "away"
			c.n = 0
			c.t = 0.0
			c.wait = _rng.randf_range(1.0, 5.0)
			c.yaw = _rng.randf() * TAU
			c.aux = Vector3(0, c.yaw, 0)
			if band.next < 0:
				_show(band, c, -1)
			continue
		down = false
		var p := arc(c.from, c.to, u, lift, swirl, c.ph)
		var q := arc(c.from, c.to, minf(u + 0.02, 1.0), lift, swirl, c.ph)
		c.pos = p
		_show(band, c, fly_pose, _flying(p, q - p, s, clampf((q - p).x * 6.0, -0.5, 0.5) if swirl > 0.0 else 0.0))
	return down

## Comes in from afar to one of its spots.
func _arrive(band: Band) -> void:
	band.at = -1
	band.next = _rng.randi() % band.spots.size()
	band.state = "up"
	band.t = 0.0
	var from := _afar(_spot_mid(band, band.next))
	for c in band.all:
		c.from = from + Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-0.4, 0.4), _rng.randf_range(-1.0, 1.0))
		c.pos = c.from
		c.state = "up"
		c.n = -1
		c.t = -_rng.randf() * 0.8

func _spot_mid(band: Band, k: int) -> Vector3:
	var e: Variant = band.spots[k]
	if e is Vector3:
		return e
	var first: Variant = (e as Array)[0]
	if first is Vector3:
		return first
	var pts: PackedVector3Array = (e as Array)[1]
	return pts[pts.size() / 2]

# ---------- the kinds ----------

## Tekukur on a roof ridge: they sit, turn about, bob and preen; when somebody comes walking under the eaves, and
## now and then for no reason at all, they clap up together, wheel round and come down on another roof.
func _doves(band: Band, dt: float) -> void:
	if band.state == "away":
		if band.want:
			_arrive(band)
		return
	if band.state == "up":
		var perch := func(c: Critter) -> Vector3:
			var pts: PackedVector3Array = band.spots[band.next][1]
			return pts[c.k % pts.size()]
		if band.next >= band.spots.size():
			band.next = -1
		if _in_air(band, dt, 1, perch, 2.6, 1.1, 0.9):
			band.at = band.next
			band.state = "sit" if band.at >= 0 else "away"
			band.wait = _rng.randf_range(25.0, 60.0)
			band.t = 0.0
		return
	if band.at >= band.spots.size():
		_flush(band, "moved")
		return
	band.wait -= dt
	var mid := _spot_mid(band, band.at)
	var who := person_near(Vector2(mid.x, mid.z), 0.9, true) if band.t > 12.0 else null
	if not band.want or band.wait <= 0.0 or who != null:
		_flush(band, "flush" if who != null else ("leave" if not band.want else "wheel"))
		return
	band.t += dt
	for c in band.all:
		c.t += dt
		c.wait -= dt
		if c.wait <= 0.0:   # a turn on the ridge, then a bob or a preen
			c.wait = _rng.randf_range(2.0, 7.0)
			c.aux.y = c.yaw + _rng.randf_range(-1.6, 1.6)
			c.n = _rng.randi() % 3
			c.t = 0.0
			_note(band, ["turn", "bob", "preen"][c.n], 0.0)
		c.yaw = lerp_angle(c.yaw, c.aux.y, minf(1.0, dt * 5.0)) if c.aux.y != 0.0 else c.yaw
		var bob := 0.0
		var roll := 0.0
		if c.n == 1 and c.t < 1.6:
			bob = 0.45 * maxf(0.0, sin(c.t * 9.0))        # the cooing bow
		elif c.n == 2 and c.t < 2.0:
			roll = 0.5 * sin(minf(c.t, 2.0) * PI * 0.5) * sin(c.t * 7.0)   # a beak under the wing
		_show(band, c, 0, _xf(c, 1.0, bob, roll))

## Egrets in a paddy: each keeps to a stretch of bund, stands, steps along it and stabs at the mud; while the buffalo
## ploughs they are down in the furrow behind the plough; they lift off together when somebody comes close, and
## come down in another field.
func _egrets(band: Band, dt: float) -> void:
	if band.state == "away":
		if band.want:
			_arrive(band)
		return
	if band.state == "up":
		var perch := func(c: Critter) -> Vector3:
			var run: PackedVector3Array = band.spots[band.next][1]
			return run[(c.k % 3) * 2].lerp(run[(c.k % 3) * 2 + 1], c.ph)
		if band.next >= band.spots.size():
			band.next = -1
		if _in_air(band, dt, 2, perch, 2.2, 1.0, 0.7):
			band.at = band.next
			band.state = "sit" if band.at >= 0 else "away"
			band.wait = _rng.randf_range(50.0, 110.0)
			band.t = 0.0
			for c in band.all:
				c.aux = c.pos
		return
	if band.at >= band.spots.size():
		_flush(band, "moved")
		return
	var b: Game.Bld = band.spots[band.at][0]
	var run: PackedVector3Array = band.spots[band.at][1]
	band.wait -= dt
	band.t += dt
	var plough: Kerbau = null
	if is_inside_tree():
		for kb: Node in get_tree().get_nodes_in_group("kerbau"):
			if (kb as Kerbau).b == b and (kb as Kerbau).pulling():
				plough = kb
	var scare := false
	if plough == null and band.t > 10.0:
		for c in band.all:
			if person_near(Vector2(c.pos.x, c.pos.z), 0.5, true) != null:
				scare = true
	if not band.want or band.wait <= 0.0 or scare:
		_flush(band, "flush" if scare else ("leave" if not band.want else "wheel"))
		return
	for c in band.all:
		c.t += dt
		if c.state == "hop":   # a flap and a glide over the rice, to the furrow or back to the bund
			var u := c.t / 1.1
			if u >= 1.0:
				c.state = "sit"
				c.pos = c.to
				c.t = 0.0
			else:
				var p := arc(c.from, c.to, u, 0.35, 0.0, 0.0)
				var q := arc(c.from, c.to, minf(u + 0.03, 1.0), 0.35, 0.0, 0.0)
				c.pos = p
				_show(band, c, 2, _flying(p, q - p))
			continue
		c.wait -= dt
		var a := run[(c.k % 3) * 2]
		var e := run[(c.k % 3) * 2 + 1]
		var goal := c.aux
		var pace := 0.12
		if plough != null:   # in the furrow behind the plough, one after the other
			var w := plough.where() - plough.heading() * (0.6 + 0.3 * c.k) + plough.heading().orthogonal() * (0.13 if c.k % 2 == 0 else -0.12)
			goal = Vector3(w.x, a.y - 0.05, w.y)
			pace = 0.45
			if c.n != 9:
				c.n = 9
				_note(band, "plough", 8.0)
		elif c.n == 9:   # the ploughing is over: back up onto the bund
			c.n = 0
			c.aux = a.lerp(e, c.ph)
			goal = c.aux
		elif c.wait <= 0.0:   # a few steps along the bund, or a stab at the mud
			c.wait = _rng.randf_range(2.5, 7.0)
			c.n = _rng.randi() % 3
			c.t = 0.0
			if c.n == 2:
				var along := clampf((c.pos - a).dot(e - a) / (e - a).length_squared() + _rng.randf_range(-0.45, 0.45), 0.0, 1.0)
				c.aux = a.lerp(e, along)
				goal = c.aux
			_note(band, ["stand", "peck", "step"][c.n], 0.0)
		var flat := Vector2(goal.x - c.pos.x, goal.z - c.pos.z)
		if flat.length() > 0.75:
			c.state = "hop"
			c.from = c.pos
			c.to = goal
			c.t = 0.0
			_note(band, "hop", 2.0)
			continue
		var walking := flat.length() > 0.02
		if walking:
			c.pos += Vector3(flat.x, 0, flat.y).normalized() * minf(flat.length(), pace * dt)
			c.pos.y = move_toward(c.pos.y, goal.y, dt * 0.3)
			c.yaw = lerp_angle(c.yaw, atan2(flat.x, flat.y), minf(1.0, dt * 6.0))
		elif c.n == 2:
			c.n = 0
		var peck := (c.n == 1 and c.t < 1.3 and fmod(c.t, 0.65) < 0.4) or (plough != null and fmod(clock * 0.7 + c.ph * 3.0, 2.2) < 0.5)
		var bob := absf(sin(clock * 9.0 + c.ph * 6.0)) * 0.012 if walking else 0.0   # a lift with each step
		_show(band, c, 1 if peck else 0, Transform3D(Basis(Vector3.UP, c.yaw), c.pos + Vector3(0, bob, 0)))

## Fish rising: a ring spreads where one has taken an insect, and now and then one leaps clear of the water.
## Where people stand at the bank or wade, the fish keep away.
func _fish(band: Band, dt: float) -> void:
	if band.state == "away":
		if not band.want:
			return
		band.state = "on"
		band.wait = 1.0
	var busy := false
	for c in band.all:
		if c.state != "leap":
			continue
		busy = true
		c.t += dt
		var u := c.t / 0.75
		if u >= 1.0:
			c.state = "away"
			_show(band, c, -1)
			ring(c.to, 0.7)
			continue
		var p := c.from.lerp(c.to, u) + Vector3.UP * (0.3 * sin(u * PI) - 0.03)
		c.pos = p
		var dir := c.to - c.from
		c.yaw = atan2(dir.x, dir.z)
		# on its side in the mesh: turned upright, the nose along the bow of the leap
		_show(band, c, 0, Transform3D(Basis(Vector3.UP, c.yaw) * Basis(Vector3.RIGHT, -cos(u * PI) * 1.1) * Basis(Vector3.BACK, PI * 0.5), p))
	band.wait -= dt
	if band.wait > 0.0:
		return
	if not band.want:
		if not busy:
			band.state = "away"
		return
	band.wait = _rng.randf_range(1.6, 5.0) * (0.6 if hour() != "day" else 1.0) * (1.6 if low else 1.0)
	var p := _water_in_view(band.spots)
	if p == Vector3.INF or person_near(Vector2(p.x, p.z), 1.1) != null:
		return
	if _rng.randf() < 0.3:
		for c in band.all:
			if c.state == "away":
				var a := _rng.randf() * TAU
				var q := p + Vector3(cos(a), 0, sin(a)) * 0.34
				if Terrain.water_dist(q.x, q.z) < -0.15:
					c.state = "leap"
					c.t = 0.0
					c.from = p
					c.to = q
					ring(p, 0.4)
					_note(band, "leap", 3.0)
					band.at = band.spots.find(p)
				return
	ring(p, _rng.randf_range(0.4, 0.75))
	band.at = band.spots.find(p)
	_note(band, "rise", 2.0)

## One of the water places that the picture shows (any, when none is in it or nobody is looking).
func _water_in_view(spots: Array) -> Vector3:
	if spots.is_empty():
		return Vector3.INF
	if rig != null and rig.zoom < FAR:
		var reach := rig.zoom * 0.9 + 1.0
		for k in 8:
			var p: Vector3 = spots[_rng.randi() % spots.size()]
			if absf(p.x - rig.target.x) < reach and absf(p.z - rig.target.z) < reach:
				return p
	return spots[_rng.randi() % spots.size()]

## The kingfisher: on its post it bobs and looks down; it dives, comes back with a fish and swallows it; and it is
## off to its other post when somebody comes along the bank.
func _kingfisher(band: Band, dt: float) -> void:
	var c: Critter = band.all[0]
	if band.props.is_empty():
		return
	if band.state == "away":
		if not band.want:
			return
		band.at = 0
		c.from = _afar(band.props[0].position)
		c.to = _top(band, 0)
		c.state = "fly"
		c.t = 0.0
		band.state = "on"
	c.t += dt
	match c.state:
		"sit", "fish":
			c.pos = _top(band, band.at)
			c.wait -= dt
			var e: Array = band.spots[_post(band, band.at)]
			var water: Vector3 = e[1]
			c.yaw = lerp_angle(c.yaw, atan2(water.x - c.pos.x, water.z - c.pos.z) + 0.5 * sin(clock * 0.4), minf(1.0, dt * 4.0))
			var bob := 0.25 * maxf(0.0, sin(clock * 5.0)) if fmod(clock + c.ph * 5.0, 6.0) < 1.2 else 0.0
			_show(band, c, 1 if c.state == "fish" else 0, _xf(c, 1.0, bob))
			if c.state == "fish" and c.t > 3.0:
				c.state = "sit"
				_note(band, "swallow", 0.0)
			var who := person_near(Vector2(c.pos.x, c.pos.z), 1.3, true)
			if not band.want or (who != null and c.t > 3.0 and band.props.size() > 1):
				c.from = c.pos
				c.state = "fly"
				c.t = 0.0
				if band.want:
					band.at = 1 - band.at
					c.to = _top(band, band.at)
					_note(band, "flit", 4.0)
				else:
					band.at = -1
					c.to = _afar(c.pos)
			elif c.wait <= 0.0 and c.state == "sit":
				c.wait = _rng.randf_range(9.0, 22.0)
				if person_near(Vector2(water.x, water.z), 1.0) == null:
					c.state = "dive"
					c.t = 0.0
					c.from = c.pos
					c.to = water
					_note(band, "dive", 5.0)
		"dive":
			var u := c.t / 1.5
			if u >= 1.0:
				c.state = "fish"
				c.t = 0.0
				c.pos = c.from
			elif u < 0.4:   # down like a dart
				var q := u / 0.4
				c.pos = c.from.lerp(c.to, q * q) + Vector3.UP * 0.12 * sin(q * PI)
				_show(band, c, 2, _flying(c.pos, c.to - c.from + Vector3.DOWN * q))
				if u + dt / 1.5 >= 0.4:
					ring(c.to, 0.6)
			elif u < 0.52:   # under
				_show(band, c, -1)
			else:
				var q := (u - 0.52) / 0.48
				c.pos = c.to.lerp(c.from, q) + Vector3.UP * 0.25 * sin(q * PI)
				_show(band, c, 2, _flying(c.pos, c.from - c.to + Vector3.UP * (1.0 - q)))
		"fly":
			var secs := maxf(1.2, c.from.distance_to(c.to) / 3.2)
			var u := c.t / secs
			if u >= 1.0:
				if band.at < 0:
					c.state = "away"
					band.state = "away"
					_show(band, c, -1)
				else:
					c.state = "sit"
					c.t = 0.0
					c.wait = _rng.randf_range(4.0, 10.0)
					c.pos = c.to
				return
			var p := arc(c.from, c.to, u, 0.25, 0.0, 0.0)
			var q := arc(c.from, c.to, minf(u + 0.02, 1.0), 0.25, 0.0, 0.0)
			c.pos = p
			_show(band, c, 2, _flying(p, q - p))

## The kingfisher's two posts stand in the water whether it is out or not.
func _plant_posts(band: Band) -> void:
	for k in mini(2, band.spots.size()):
		var mi := MeshInstance3D.new()
		mi.mesh = SmallArt.mesh("stake")
		var e: Array = band.spots[_post(band, k)]
		mi.position = e[0]
		mi.rotation.y = float(e[2])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if low else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(mi)
		band.props.append(mi)

## Which of the water's posts is this band's k-th: two that are some way apart, near the middle of the land.
func _post(band: Band, k: int) -> int:
	if band.next < 0:   # chosen once: the one nearest the palace, and its nearest neighbour
		var s: Dictionary = Terrain.site()
		var heart := Vector3(float(s["istana"][0]) + 2.0, 0, float(s["istana"][1]) + 3.0)
		var bd := 1e9
		for i in band.spots.size():
			var d: float = (band.spots[i][0] as Vector3).distance_to(heart)
			if d < bd:
				bd = d
				band.next = i
		bd = 1e9
		band.wait = band.next
		for i in band.spots.size():
			var d: float = (band.spots[i][0] as Vector3).distance_to(band.spots[band.next][0])
			if i != band.next and d < bd:
				bd = d
				band.wait = i
	return band.next if k == 0 else int(band.wait)

func _top(band: Band, k: int) -> Vector3:
	var n := band.props[mini(k, band.props.size() - 1)]
	return n.transform * SmallArt.STAKE_TOP

## Kelip-kelip: at night the fireflies of a riverside tree flash together, all the trees in one time. They go dark
## for a while when people come close, and light up again when it is quiet.
func _kelip(band: Band, dt: float) -> void:
	const EACH := 34
	if band.props.is_empty():
		var n := mini(count_of("kelip"), band.spots.size())
		for k in n:
			var mid: Vector3 = band.spots[k]
			var crown := Vector3(0.5, 0.75, 1.0)   # half width, half height, height of the middle
			var tile := Vector2i(floori(mid.x), floori(mid.z))
			for e: Array in terrain._measure_crowns(tile.y * Terrain.N + tile.x):
				mid = Vector3(e[0].x, mid.y, e[0].y)
				crown = Vector3(minf(float(e[1]), 0.8), (float(e[2]) - float(e[3])) * 0.3, float(e[3]) + (float(e[2]) - float(e[3])) * 0.62)
				break
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.mesh = SmallArt.mesh("glow")
			mm.instance_count = EACH / 2 if low else EACH
			for i in mm.instance_count:
				var a := _rng.randf() * TAU
				var r := sqrt(_rng.randf())
				var y := _rng.randf_range(-1.0, 1.0)
				var p := Vector3(cos(a) * r * crown.x * sqrt(1.0 - y * y * 0.6), crown.z + y * crown.y, sin(a) * r * crown.x * sqrt(1.0 - y * y * 0.6))
				mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * _rng.randf_range(0.6, 1.0)), p))
				mm.set_instance_color(i, Color(1, 1, 1, _rng.randf_range(0.55, 1.0)))
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.position = Vector3(mid.x, mid.y, mid.z)
			mi.material_override = SmallArt.glow().duplicate()
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visible = false
			mi.set_meta(&"lit", 0.0)
			add_child(mi)
			band.props.append(mi)
	if band.state == "away":
		if not band.want:
			return
		band.state = "on"
	var night := smoothstep(0.55, 0.9, sky.night)
	var beat := pow(maxf(0.0, sin(clock * TAU / 0.95)), 3.0)   # short flashes, all in one time
	var any := false
	for mi: MultiMeshInstance3D in band.props:
		var quiet := person_near(Vector2(mi.position.x, mi.position.z), 1.5, true) == null
		var lit: float = move_toward(float(mi.get_meta(&"lit")), night if band.want and quiet else 0.0, dt * (0.25 if quiet else 1.5))
		if not quiet and float(mi.get_meta(&"lit")) > 0.5:
			_note(band, "dark", 0.0)
		mi.set_meta(&"lit", lit)
		mi.visible = lit > 0.01
		if mi.visible:
			any = true
			(mi.material_override as StandardMaterial3D).albedo_color = Color(1.9, 2.1, 0.7, lit * (0.12 + 0.88 * beat))
			mi.position.y = float(band.spots[band.props.find(mi)].y) + 0.03 * sin(clock * 0.6 + mi.position.x)
	if any and beat > 0.9:
		_note(band, "flash", 2.0)
	if not any and not band.want:
		band.state = "away"

# ---------- under the finger ----------

## The animal under a screen point: [kind, where] ([]: none). Only from near enough to tell one from another.
func pick(sp: Vector2, radius := 34.0) -> Array:
	var best: Array = []
	if rig == null or rig.zoom >= FAR:
		return best
	var bd := radius
	for id: String in bands:
		var band: Band = bands[id]
		if not band.out():
			continue
		for p: Vector3 in _places(band):
			var d := rig.screen_of(p).distance_to(sp)
			if d < bd:
				bd = d
				best = [id, p]
	if game != null and game.agents != null and game.agents.kith != null:
		for pet: Kin.Pet in game.agents.kith.pets:
			if pet.node != null and pet.node.visible:
				var d := rig.screen_of(pet.node.position + Vector3(0, 0.08, 0)).distance_to(sp)
				if d < bd:
					bd = d
					best = ["kucing" if pet.cat else "ayam", pet.node.position]
	return best

## Where the animals of a band are now.
func _places(band: Band) -> PackedVector3Array:
	var out := PackedVector3Array()
	for c in band.all:
		if c.pose >= 0:
			out.append(c.pos)
	for n in band.props:
		if n.visible and band.id == "kelip":
			out.append(n.position + Vector3(0, 1.0, 0))
	if band.id == "ikan" and band.stir > 0.0 and band.at >= 0 and band.at < band.spots.size():
		out.append(band.spots[band.at])
	return out

static func name_of(id: String) -> Array:
	return KINDS[id]["n"] if KINDS.has(id) else OTHERS[id]["n"]

static func fact_of(id: String) -> Array:
	return KINDS[id]["d"] if KINDS.has(id) else OTHERS[id]["d"]

## A tap on the map: the name of the animal there, in one small line (in the player's language first, then the other
## two), and the first time one plain fact about it. False: no animal there.
func tap(sp: Vector2) -> bool:
	var hit := pick(sp)
	if hit.is_empty():
		return false
	show_tag(hit[0], hit[1])
	return true

func show_tag(id: String, at: Vector3) -> void:
	if main == null or main.get("ui") == null:
		return
	var ui: UI = main.ui
	if _tag != null and is_instance_valid(_tag):
		_tag.queue_free()
	var names := name_of(id)
	var first := not told.has(id)
	told[id] = true
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", ui.sbox(Color(UI.INK, 0.93), UI.R_CHIP, UI.GOLD, 1, 8))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 7)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(ui.lbl(str(names[L.lang]), 17, UI.CREAM))
	var rest := PackedStringArray()
	for k in 3:
		if k != L.lang:
			rest.append(str(names[k]))
	h.add_child(ui.lbl(" · ".join(rest), 14, Color(UI.CREAM, 0.72)))
	v.add_child(h)
	if first:
		var fact := ui.lbl(str(fact_of(id)[L.lang]), 14, Color(UI.CREAM, 0.9), true)
		fact.custom_minimum_size = Vector2(minf(250.0, ui.text_w(fact.text, 14) + 4.0), 0)
		v.add_child(fact)
	p.add_child(v)
	p.modulate.a = 0.0
	p.set_meta(&"kind", id)
	ui.floats.add_child(p)
	_tag = p
	_tag_t = 0.0
	_tag_for = at
	_tag_life = 5.5 if first else 2.6

func _run_tag(dt: float) -> void:
	if _tag == null or not is_instance_valid(_tag):
		_tag = null
		return
	_tag_t += dt / maxf(Engine.time_scale, 0.01)
	if _tag_t > _tag_life or rig == null:
		_tag.queue_free()
		_tag = null
		return
	_tag.reset_size()
	var sz := _tag.size
	var vp := rig.vp_size()
	var at := rig.screen_of(_tag_for + Vector3(0, 0.25, 0))
	_tag.position = Vector2(clampf(at.x - sz.x * 0.5, 6.0, maxf(6.0, vp.x - sz.x - 6.0)), clampf(at.y - sz.y - 14.0, 6.0, maxf(6.0, vp.y - sz.y - 6.0)))
	_tag.modulate.a = clampf(minf(_tag_t * 7.0, (_tag_life - _tag_t) * 3.0), 0.0, 1.0)

# ---------- for others ----------

## Where something small is going on right now, the liveliest first: [{"kind", "what", "at": Vector3, "worth": 0..1}].
## For a camera that looks for things worth showing. Empty when nothing is, or there is no kampung on screen.
static func sights() -> Array:
	var out: Array = []
	if live == null or not is_instance_valid(live):
		return out
	for id: String in live.bands:
		var band: Band = live.bands[id]
		if not band.out():
			continue
		var pl := live._places(band)
		if pl.is_empty():
			continue
		var mid := Vector3.ZERO
		for p in pl:
			mid += p
		mid /= pl.size()
		out.append({"kind": id, "what": band.what if band.stir > 0.0 else "", "at": mid, "worth": clampf(0.3 + band.stir * 0.14, 0.0, 1.0)})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["worth"]) > float(b["worth"]))
	return out

## Who lives where on this land: [{"kind", "sound", "at": Vector3, "out": bool}], one entry for each place a kind
## has here (its roofs, its fields, its stretch of bank), whether it is out at this hour or not. For the ear.
static func who_is_where() -> Array:
	var out: Array = []
	if live == null or not is_instance_valid(live):
		return out
	for id: String in live.bands:
		var band: Band = live.bands[id]
		for k in mini(band.spots.size(), 6):
			out.append({"kind": id, "sound": str(band.def.get("sound", "")), "at": live._spot_mid(band, k), "out": band.out() and (band.at == k or band.at < 0)})
	return out
