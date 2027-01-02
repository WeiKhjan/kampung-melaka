class_name Year
extends Node3D
## The living year: the land shows where the kampung stands in its year, so that whoever watches for a while sees
## time pass. Looks only: nothing here is saved, earns, blocks a tile or takes a tap.
##   wet    0..1  the north-east monsoon: deep wet green, standing puddles, mist, fuller streams
##   dry    0..1  the dry south-west months: pale gold grass, dusty earth, warm hazy light, more leaves on the wind
##   bloom  0..1  a feast is near: flowering shrubs come out by the houses and along the paths, and go after it
## Between the two (0, 0) the land looks as it always has. There are no four seasons here: nothing turns red,
## nothing stands bare.
## All three are worked out from the game day and the sky's clock alone (see at), so a loaded kampung looks at once
## as it should, and the land turns as slowly at any game speed. The shaders read them as the global `season`
## (ground, leaves, water); DaySky and Fx take the light, the mist and the falling leaves from DaySky.months.

const TURN := 0.969         # the sky's clock at first light, when Game counts a new day (DaySky.is_night ends)
# The year in days from its first dawn (Festival.YEAR = 30; Story.season: north-east monsoon on days 26 to 8, the dry
# south-west one on days 12 to 23, calm between). The land follows the winds a little behind, as land does.
const WET_FROM := 27.0      # fully wet from here, round the new year...
const WET_TO := 6.0         # ...to here; then it dries over three days,
const CALM_A := 9.0         # stands for a day as it always was, in the calm between the winds,
const CALM := 1.0
const DRY_FROM := 13.0      # and is fully dry from here...
const DRY_TO := 21.0        # ...to here; the same way back, a little quicker,
const CALM_B := 23.5        # through the second calm
const LEAD := 3.0           # days before a great feast on which the first flowers show
const LEAD_SMALL := 1.5     # ...before a small one
const TOP_SMALL := 0.55     # a small feast brings out about half of them
const HOLD := 0.75          # they stay through the feast day and its evening...
const FADE := 1.0           # ...and are gone a day after that
const BLOOM_RATE := 1.5     # the most the flowers change in one game day (the calendar itself can change: a new community)
const MAX_FLOWERS := 150    # in the whole kampung
const POLL := 1.0           # seconds between looks at the building list, while there are flowers to set out
const KINDS := ["raya", "kertas", "kemboja"]   # hibiscus, bougainvillea, frangipani
# open yards and fields: no flowers set against these
const PLAIN := ["jalan", "sawah", "ladang", "kebun", "kandang", "kubur", "kubur_cina", "kubur_india", "kubur_kadazan", "kubur_iban", "gelanggang", "perigi", "lombong", "jeti", "pangkalan", "pelabuhan", "kelapa", "pelita"]

var g: Game
var sky: DaySky
var terrain: Terrain
var wet := 0.0
var dry := 0.0
var bloom := 0.0
var forced := Vector3(-1, 0, 0)   # review: --year=wet,dry,bloom holds the land there
var flowers := 0                  # how many plants are set out
var spots: Array = []             # where they stand: [Vector3 place, kind 0..2]
var _when := -1000.0
var _feasts: Array = []           # [day, top, lead] of the feasts around today
var _feast_day := -1000
var _feast_t := 0.0
var _poll := 0.0
var _sig := -1
var _sent := Vector4(-1, -1, -1, -1)
var _beds: Array[MultiMeshInstance3D] = []
static var _meshes: Array = []
static var _mat_leaf: ShaderMaterial
static var _mat_solid: ShaderMaterial

func setup(game: Game, sky_: DaySky, terrain_: Terrain, hold := "") -> void:
	g = game
	sky = sky_
	terrain = terrain_
	if hold != "":
		var p := hold.split(",")
		forced = Vector3(float(p[0]), float(p[1]) if p.size() > 1 else 0.0, float(p[2]) if p.size() > 2 else 0.0)
	refresh(true)

# ---------- when ----------

static func soft(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)

## The moment as one number: the game day and how far through it. The day is counted at first light, a little before
## the sky's clock comes round; `night` (it is still night for the game) keeps the two together over that moment.
static func moment(day: int, t: float, night: bool) -> float:
	var u := fposmod(t - TURN, 1.0)
	if u > 0.9 and not night:
		u = 0.0   # the day has been counted already
	elif u < 0.1 and night:
		u = 1.0   # not yet
	return float(day) + u

## 1 in the depth of the wet months, -1 in the depth of the dry ones; p = days since the first dawn of the year.
static func tide(p: float) -> float:
	p = fposmod(p, float(Festival.YEAR))
	if p >= WET_FROM or p < WET_TO:
		return 1.0
	if p < CALM_A:
		return 1.0 - soft((p - WET_TO) / (CALM_A - WET_TO))
	if p < CALM_A + CALM:
		return 0.0
	if p < DRY_FROM:
		return -soft((p - CALM_A - CALM) / (DRY_FROM - CALM_A - CALM))
	if p < DRY_TO:
		return -1.0
	if p < CALM_B:
		return -1.0 + soft((p - DRY_TO) / (CALM_B - DRY_TO))
	if p < CALM_B + CALM:
		return 0.0
	return soft((p - CALM_B - CALM) / (WET_FROM - CALM_B - CALM))

## How far out the flowers are for one feast, x days after its dawn (negative: before it).
static func flowering(x: float, major: bool) -> float:
	var lead := LEAD if major else LEAD_SMALL
	var top := 1.0 if major else TOP_SMALL
	if x < 0.0:
		return top * soft((x + lead) / lead)
	return top * (1.0 - soft((x - HOLD) / FADE))

## (wet, dry, bloom) as the land should stand at that moment of this kampung's year.
func at(when: float) -> Vector3:
	var p := when - 1.0 + (float(g.fest.year_off) if g.fest != null else 0.0)
	var k := tide(p)
	return Vector3(maxf(k, 0.0), maxf(-k, 0.0), _flowering(when))

func _flowering(when: float) -> float:
	if g.fest == null:
		return 0.0
	var d0 := int(floor(when))
	if d0 != _feast_day or _feast_t <= 0.0:   # (who keeps which feast changes as the kampung grows: look again now and then)
		_feast_day = d0
		_feast_t = 2.0
		_feasts.clear()
		for k in range(-2, int(ceil(LEAD)) + 1):
			var e = g.fest.on_day(d0 + k)
			if not e.is_empty():
				_feasts.append([d0 + k, bool(e.get("major", false))])
	var best := 0.0
	for f: Array in _feasts:
		best = maxf(best, flowering(when - float(f[0]), bool(f[1])))
	return best

# ---------- every frame: a handful of sums ----------

func _process(dt: float) -> void:
	_feast_t -= dt
	refresh(false)
	_poll -= dt
	if _poll <= 0.0:
		_poll = POLL
		_tend()

## Brings the land to this moment. now: at once (a loaded kampung, a check); otherwise the flowers may lag a calendar
## that has just changed, never the clock.
func refresh(now: bool) -> void:
	if g == null or sky == null:
		return
	var when := moment(g.day, sky.t, g.was_night or sky.is_night())
	var want := at(when)
	if forced.x >= 0.0:
		want = forced
		now = true
	var step := absf(when - _when)
	_when = when
	wet = want.x
	dry = want.y
	if now or step > 0.25:   # loaded, begun again, days skipped: as it should be, at once
		bloom = want.z
	else:
		bloom = move_toward(bloom, want.z, BLOOM_RATE * step)
	sky.months = Vector2(wet, dry)
	var v := Vector4(wet, dry, bloom if flowers > 0 else 0.0, 0.0)
	if not v.is_equal_approx(_sent):
		_sent = v
		RenderingServer.global_shader_parameter_set("season", v)
	var show := bloom > 0.001
	for bed in _beds:
		if bed.visible != show:
			bed.visible = show

# ---------- the flowers ----------

## Sets them out again when the kampung has changed. Only while a feast is near. In the Saver setting too: what stands on the land is
## the same there (a shrub that went away at the click showed what lay behind it, and was taken for a fault). Three draws and no shadow.
func _tend() -> void:
	if g == null or terrain == null:
		return
	if bloom <= 0.001:
		return
	var sig := g.blds.size() * 7919 + Terrain.site_id
	for b in g.blds:
		sig = (sig * 31 + b.i * 41 + b.j * 1291 + b.turn * 13 + b.lvl) & 0xffffffff
	if sig == _sig:
		return
	_sig = sig
	plant()

func _clear() -> void:
	for bed in _beds:
		bed.queue_free()
	_beds.clear()
	spots.clear()
	flowers = 0
	_sig = -1

## Triangles drawn for them when all are out (review).
func weight() -> int:
	var n := 0
	for bed in _beds:
		var mesh := bed.multimesh.mesh
		for s in mesh.get_surface_count():
			@warning_ignore("integer_division")
			n += mesh.surface_get_array_index_len(s) / 3 * bed.multimesh.instance_count
	return n

static func _h(i: int, j: int, k: int) -> float:
	return float(hash(Vector3i(i, j, k)) & 0xffff) / 65535.0

func _free_ground(i: int, j: int) -> bool:
	if i < 1 or j < 1 or i >= Terrain.N - 1 or j >= Terrain.N - 1 or g.occ.has(Vector2i(i, j)):
		return false
	var t := terrain.tile(i, j)
	return (t == Terrain.GRASS or t == Terrain.CLEARED) and Terrain.water_dist(i + 0.5, j + 0.5) > 0.9

## Finds the places and builds the three batches. Its own numbers (a hash of the tile): no draw of the game's is used.
func plant() -> void:
	_clear()
	_sig = -2
	var doors: Array[Vector2] = []
	for b in g.blds:
		if b.id != "jalan" and D.B.has(b.id):
			doors.append(g.door(b))
	var found: Array = []   # [order, x, z, kind, size]
	for b in g.blds:
		if not D.B.has(b.id):
			continue
		if b.id == "jalan":
			# along the paths: here and there on the verge, in the grass beside the road
			for q: Vector2i in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
				var ti := b.i + q.x
				var tj := b.j + q.y
				var r := _h(ti, tj, 11 + q.x * 3 + q.y)
				if r > 0.2 or not _free_ground(ti, tj):
					continue
				var along := (_h(ti, tj, 12) - 0.5) * 0.6
				var x := b.i + 0.5 + q.x * 0.64 + absf(float(q.y)) * along
				var z := b.j + 0.5 + q.y * 0.64 + absf(float(q.x)) * along
				found.append([r * 2.0 + 0.3, x, z, 0 if _h(ti, tj, 13) < 0.6 else 1, lerpf(0.78, 0.98, _h(ti, tj, 14))])
			continue
		if b.id in PLAIN or ModelsDecor.CATALOGUE.has(b.id) or D.B[b.id].get("water", false):
			continue
		# by the houses: at the corners, where nobody walks
		var w := b.w()
		var d := b.d()
		for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
			var ti := b.i - 1 + c.x * (w + 1)
			var tj := b.j - 1 + c.y * (d + 1)
			var r := _h(ti, tj, 21)
			if r > 0.62 or not _free_ground(ti, tj):
				continue
			var out := Vector2(c.x * 2.0 - 1.0, c.y * 2.0 - 1.0)
			var x := b.i + c.x * w + out.x * lerpf(0.14, 0.26, _h(ti, tj, 22))
			var z := b.j + c.y * d + out.y * lerpf(0.14, 0.26, _h(ti, tj, 23))
			var pick := _h(ti, tj, 24)
			found.append([r, x, z, 2 if pick < 0.24 else (1 if pick < 0.58 else 0), lerpf(0.95, 1.2, _h(ti, tj, 25))])
	var kept: Array = []
	for f: Array in found:
		var p := Vector2(f[1], f[2])
		var ok := true
		for dr in doors:
			if dr.distance_to(p) < 0.85:   # never in a doorway or on the step before it
				ok = false
				break
		if ok:
			for o: Array in kept:
				if Vector2(o[1], o[2]).distance_to(p) < 0.45:
					ok = false
					break
		if ok:
			kept.append(f)
	kept.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and (a[1] < b[1] or (a[1] == b[1] and a[2] < b[2]))))
	if kept.size() > MAX_FLOWERS:
		kept.resize(MAX_FLOWERS)
	_make_meshes()
	var by_kind: Array = [[], [], []]
	for f: Array in kept:
		var x := float(f[1])
		var z := float(f[2])
		var at_ := Vector3(x, maxf(0.0, terrain.height(x, z)), z)
		var s := float(f[4])
		(by_kind[int(f[3])] as Array).append([Transform3D(Basis(Vector3.UP, _h(int(x * 8.0), int(z * 8.0), 31) * TAU).scaled(Vector3(s, s, s)), at_), minf(float(f[0]), 1.0) * 0.6])
		spots.append([at_, int(f[3])])
	for k in 3:
		var l: Array = by_kind[k]
		if l.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true          # (white: without them this renderer draws custom-data instances black)
		mm.use_custom_data = true
		mm.mesh = _meshes[k]
		mm.instance_count = l.size()
		for n in l.size():
			mm.set_instance_transform(n, l[n][0])
			mm.set_instance_color(n, Color.WHITE)
			mm.set_instance_custom_data(n, Color(float(l[n][1]), 0, 0, 0))   # when this one comes out (shader: BLOOM)
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = bloom > 0.001
		add_child(mi)
		_beds.append(mi)
		flowers += l.size()
	_sent = Vector4(-1, -1, -1, -1)

## One plant of each kind, drawn with the world's own material, which lets it come up and go (shader: BLOOM).
func _make_meshes() -> void:
	if _mat_leaf == null:
		_mat_leaf = ShaderMaterial.new()
		_mat_leaf.shader = load("res://shaders/diorama_bloom_leaf.gdshader")
		_mat_solid = ShaderMaterial.new()
		_mat_solid.shader = load("res://shaders/diorama_bloom.gdshader")
	if terrain.look != null:
		terrain.look.bind(_mat_leaf)
		terrain.look.bind(_mat_solid)
	if not _meshes.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	var lean := Props.lean
	Props.lean = 2   # the lighter cut that the woods wear from far off: these are small, and there may be many
	for k in 3:
		rng.seed = 4177 + k
		var b := MB.new()
		match k:
			0:   # bunga raya: a low shrub in red bloom
				Props.bush(b, rng, Color(0.86, 0.07, 0.08))
			1:   # bunga kertas: arching sprays, more colour than leaf
				_kertas(b, rng)
			2:   # kemboja: a young frangipani, white stars with yellow hearts, a few fallen round its foot
				ModelsDecor._frangipani(b, Vector3.ZERO, 0.8, rng, Color(0.98, 0.95, 0.88), 6)
				for q in 5:
					var a := rng.randf() * TAU
					var rr := rng.randf_range(0.12, 0.3)
					Props.bloom(b, Vector3(cos(a) * rr, 0.014, sin(a) * rr), Vector3(rng.randf_range(-0.3, 0.3), 1, rng.randf_range(-0.3, 0.3)).normalized(), 0.04, Color(1.0, 0.78, 0.15), Color(0.97, 0.94, 0.88), 5, 0.4, 0.15)
		var mesh := b.build()
		for s in mesh.get_surface_count():
			mesh.surface_set_material(s, _mat_leaf if mesh.surface_get_material(s) == MB.mat_leaf else _mat_solid)
		_meshes.append(mesh)
	Props.lean = lean

## Bougainvillea: a few long canes arching out of a low green heart, hung with papery magenta bracts.
static func _kertas(b: MB, rng: RandomNumberGenerator) -> void:
	b.sway = 0.35
	var pal := [Props._tone(Color.from_hsv(0.3, 0.68, 0.25)), Props._tone(Color.from_hsv(0.28, 0.6, 0.5)), Props._tone(Color.from_hsv(0.25, 0.55, 0.7))]
	Props._mass(b, Vector3(0, 0.11, 0), Vector3(0.17, 0.12, 0.17), 14, 0.15, pal, 0.0, 0.3, rng, 5)
	var turn := rng.randf() * TAU
	for i in 5:
		var a := turn + TAU * i / 5.0 + rng.randf_range(-0.3, 0.3)
		var dir := Vector3(cos(a), 0, sin(a))
		var reach := rng.randf_range(0.24, 0.34)
		var top := rng.randf_range(0.24, 0.36)
		var hue := Color(0.86, 0.13, 0.5) if i % 3 != 2 else Color(0.93, 0.33, 0.58)
		for q in 5:
			var u := (q + 1.0) / 5.0
			# along the cane: up, over and down a little at the tip
			var p := dir * reach * u + Vector3(0, 0.08 + top * sin(u * 2.2) , 0)
			var n := (dir * 0.5 + Vector3(rng.randf_range(-0.3, 0.3), 1.0, rng.randf_range(-0.3, 0.3))).normalized()
			Props.bloom(b, p, n, rng.randf_range(0.07, 0.09), hue.darkened(0.2), hue.lightened(0.14 * rng.randf()), 3, 0.66, 0.3)
			if q % 2 == 0:
				var side := Vector3(-dir.z, 0, dir.x) * 0.035
				Props._leaf(b, p - Vector3(0, 0.02, 0), p + dir * 0.09 - Vector3(0, 0.03, 0), side, Vector3.UP, pal[1], pal[2], 0.45)
	b.sway = 0.0
