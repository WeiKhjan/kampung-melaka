class_name Hazard
extends RefCounted
## Weather that asks a little of the kampung, and never takes anything for good.
##
## Every few days a long rain comes. While it lasts the water climbs over the banks: the low ground beside the river,
## the ponds and the sea goes under for a while, the workshops standing there wait until it is dry again, and the
## fields it covered bear more for the next days (the silt). In the same rain lightning may set a roof alight: the
## neighbours come running with water. With a staffed fire watch (bomba) in reach the fire is out before it has done
## anything; without one the roof is scorched and is mended with a little wood. Nobody is hurt and nothing is lost.
##
## Game owns one (g.haz): Game._step calls tick(), Game._new_day calls new_day(). Switched off in Settings
## (Prefs.hazards) no new storm is called; one that has begun runs its course.

const FIRST_DAY := 5            # no storm before this day of a new kampung
const GAP := [4, 7]             # days from one storm to the next
const STORM := [170.0, 230.0]   # seconds of rain
const RISE_AFTER := 35.0        # seconds of rain before the water comes over the banks
const RISE := 55.0              # seconds from the banks to the high mark
const FALL := 70.0              # seconds for it to run off again
const REACH := 3.0              # tiles from open water that go under at the highest water
const HIGH := 0.05              # ground higher than this (a rise, a hill) stays dry
const BURN := 48.0              # seconds a roof burns if nobody comes (see Rescue for who shortens it, and by how much)
const SCORCH_AFTER := 30.0      # a roof that burns longer than this is scorched, unless the fire watch is at it
const EVAC_AT := 0.8            # share of the flood's height at which the sampans come out
const MEND := 40.0              # seconds to mend a scorched roof
const SILT := 0.25              # more from a field the flood has covered
const SILT_DAYS := 2
const FIRE_ODDS := 0.65         # storms in which lightning finds a roof
const FIELDS := ["sawah", "ladang", "kebun"]
const DRY := ["bomba", "perigi", "menara", "jalan", "istana"]   # never stopped by the water
const NO_FIRE := ["busut", "jalan", "sawah", "ladang", "kebun", "kandang", "perigi", "pelita", "kelapa", "taman", "kubur", "kubur_cina", "kubur_india", "kubur_kadazan", "kubur_iban", "istana", "bomba", "lombong", "jeti", "pelabuhan", "pangkalan", "padang", "sepak_raga", "sasar", "tepian"]

class Fire:
	var b: Game.Bld
	var left := 0.0
	var watch: Game.Bld          # the fire watch that answered, or null
	var near := false            # ...and is near enough to be there before the roof is harmed, come what may
	var act: Festival.Act
	var node: Node3D
	var splash := 0.0
	var age := 0.0               # seconds it has burnt

var g: Game
var next_in := -1              # days until a storm is called (-1: not set yet)
var storm_at := -1.0           # hour (sky.t) at which today's storm breaks (-1: none today)
var storm := 0.0               # seconds of it left
var rained := 0.0              # seconds of it gone
var peak := 1.0                # how high this one's water gets (0..1 of REACH)
var level := 0.0               # how high it stands now
var strike_at := -1.0          # second of the storm at which lightning finds a roof (-1: it does not)
var fires: Array[Fire] = []
var floods := 0                # counted for the tasks and the checks
var burnt := 0
var saved := 0
var _rumble := 0.0
var _wet_t := 0.0
var _low := PackedFloat32Array()   # by tile: distance to open water, 99 where the ground is high or is water
var _sheet: MeshInstance3D
var _low_site := -1
var _sheet_site := -1

## How far the high water spreads at this place, against the usual: a land of many rivers lies a little higher above them,
## or all of it would go under (Terrain "flood").
static func _spread() -> float:
	return float(Terrain.site().get("flood", 1.0))
var _sheet_mat: ShaderMaterial
var _told_flood := false
var _tipped := false
var evac          # the sampans and the people they fetch, while the water stands
var _evac_tried := false
var banked := {}               # workshops whose door the fire watch has banked with sacks: they work on in the water
var bail := {}                 # workshops whose own people bail: the water leaves them a little sooner
var fetched := 0               # people brought out by boat in this flood
var _after: Array = []         # [scene, seconds left]: fires that are out, while the cheering lasts

func _init(game: Game) -> void:
	g = game

static func enabled() -> bool:
	return Prefs.hazards

# ---------- the calendar ----------

func new_day() -> void:
	for b in g.blds:
		if b.silt > 0.0:
			b.silt -= 1.0
	if not enabled():
		storm_at = -1.0
		return
	if next_in < 0:
		next_in = maxi(FIRST_DAY - g.day, 0) + randi_range(0, 2)
	elif next_in > 0:
		next_in -= 1
	storm_at = -1.0
	if next_in == 0 and storm <= 0.0 and g.day >= FIRST_DAY and _no_feast():
		storm_at = randf_range(0.1, 0.3)   # in the morning, when there is somebody to see it
		next_in = randi_range(GAP[0], GAP[1])

## Is there no feast today? (It is only just dawn: Festival.today is still yesterday's. A short run, whose luck is
## fixed, goes by that as it always has.)
func _no_feast() -> bool:
	return g.fest == null or (g.fest.today if g.run != null else g.fest.on_day(g.day)).is_empty()

## Break a storm now (also for the review: `fire` 1 lightning finds a roof, 0 it does not, -1 as luck has it).
func begin(fire := -1, high := -1.0) -> void:
	storm_at = -1.0
	storm = randf_range(STORM[0], STORM[1])
	rained = 0.0
	peak = high if high >= 0.0 else randf_range(0.5, 1.0)
	_told_flood = false
	_evac_tried = false
	fetched = 0
	_rumble = randf_range(6.0, 14.0)
	var lit := fire == 1 or (fire < 0 and randf() < FIRE_ODDS and g.blds.size() >= 8)
	strike_at = randf_range(20.0, storm * 0.6) if lit else -1.0
	g.sky.raining = true
	g.sky.rain_left = maxf(g.sky.rain_left, storm)
	g.sky.heavy = true
	g.toast.emit(L.t("storm_comes"), 0)

func tick(dt: float) -> void:
	if storm_at >= 0.0 and storm <= 0.0 and g.sky.t >= storm_at and g.sky.t < 0.45 and not g.agents.has_foe():
		begin()
	if storm > 0.0:
		storm -= dt
		rained += dt
		g.sky.raining = true
		g.sky.rain_left = maxf(g.sky.rain_left, storm)
		if strike_at >= 0.0 and rained >= strike_at:
			strike_at = -1.0
			strike()
		_rumble -= dt
		if _rumble <= 0.0:   # far lightning: only light and noise
			_rumble = randf_range(14.0, 30.0)
			g.sky.distant_bolt(0.86)
		if storm <= 0.0:
			g.sky.heavy = false
	var want := peak if storm > 0.0 and rained > RISE_AFTER else 0.0
	if level != want:
		level = move_toward(level, want, dt / (RISE if want > level else FALL))
		_show()
	_wet_t -= dt
	if _wet_t <= 0.0 and (level > 0.0 or _was_wet):
		_wet_t = 0.5
		_wet()
	if not _evac_tried and storm > 0.0 and level > 0.0 and level >= peak * EVAC_AT:
		_evac_tried = true
		evac = Rescue.evacuate(self)
		if evac != null and not evac.boats.is_empty():
			var a = evac
			g.spot.emit(L.t("evac_start" if a.site.id == "balai" else "evac_start_yard"), 1, func() -> Vector3:
				return a.where() if evac == a else Vector3.INF)
			g.sound.emit("drum_call", a.where())
			g.drama.emit(func() -> Vector3: return a.where() if evac == a else Vector3.INF, 10.0)
	if evac != null and (level <= 0.0 or evac.over):
		_evac_end()
	for k in range(fires.size() - 1, -1, -1):
		_burn(fires[k], dt)
	for k in range(_after.size() - 1, -1, -1):
		_after[k][1] = float(_after[k][1]) - dt
		if float(_after[k][1]) <= 0.0:
			if g.fest != null:
				g.fest._close(_after[k][0])
			_after.remove_at(k)
	_mend(dt)

# ---------- the water ----------

## Distance from each tile to open water; 99 where the water never comes (high ground, the water itself).
func _lows() -> PackedFloat32Array:
	if _low.is_empty() or _low_site != Terrain.site_id:   # (another place has been settled since)
		_low_site = Terrain.site_id
		_low.resize(Terrain.N * Terrain.N)
		for j in Terrain.N:
			for i in Terrain.N:
				var x := i + 0.5
				var z := j + 0.5
				var wd := Terrain.water_dist(x, z)
				var dry := wd < 0.0 or Terrain.hill(x, z) > HIGH or g.terrain.tile(i, j) == Terrain.ROCK or g.terrain.tile(i, j) == Terrain.GORGE
				_low[j * Terrain.N + i] = 99.0 if dry else wd / _spread()
	return _low

## How near the water a building's lowest corner stands (99: out of its reach for good).
func low_of(b: Game.Bld) -> float:
	var low := _lows()
	var d := 99.0
	for j in range(b.j, b.j + b.d()):
		for i in range(b.i, b.i + b.w()):
			if i >= 0 and j >= 0 and i < Terrain.N and j < Terrain.N:
				d = minf(d, low[j * Terrain.N + i])
	return d

## Would the highest water reach this plot? (The building panel says so.)
func low_ground(b: Game.Bld) -> bool:
	return low_of(b) < REACH - 0.25

## Under water at the height of this flood (so the people there are fetched before it gets that far).
func under(b: Game.Bld) -> bool:
	return (storm > 0.0 or level > 0.0) and low_of(b) < peak * REACH - 0.25

## How near open water a tile is (99: never under).
func low_at(t: Vector2i) -> float:
	return _lows()[t.y * Terrain.N + t.x] if t.x >= 0 and t.y >= 0 and t.x < Terrain.N and t.y < Terrain.N else 99.0

func wet_tile(t: Vector2i) -> bool:
	return level > 0.0 and t.x >= 0 and t.y >= 0 and t.x < Terrain.N and t.y < Terrain.N and _lows()[t.y * Terrain.N + t.x] < level * REACH

## Is there flood water where somebody stands?
func under_at(p: Vector2) -> bool:
	return wet_tile(Vector2i(floori(p.x), floori(p.y)))

func water_y() -> float:
	return lerpf(0.004, 0.07, clampf(level, 0.0, 1.0))

## The fire watch has banked this workshop's door: it goes back to work with the water still standing.
func bank(b: Game.Bld) -> void:
	if banked.has(b):
		return
	banked[b] = true
	if b.woe == "flood":
		b.woe = ""
		g.stirred.emit(b)
	g.stats["banked"] = int(g.stats.get("banked", 0)) + 1
	g.toast.emit(L.t("flood_banked", [L.t("b_" + b.id)]), 0)
	g.changed.emit()

func _evac_end() -> void:
	var a = evac
	evac = null
	if a != null and g.fest != null and g.fest.acts.has(a):
		g.fest._close(a)

func stops(b: Game.Bld) -> bool:
	return b.slots > 0 and not (b.id in DRY) and not (b.id in FIELDS) and not D.B[b.id].get("water", false)

var _was_wet := false

func _wet() -> void:
	var reach := level * REACH - 0.25
	var any := false
	var first: Game.Bld = null
	for b in g.blds:
		var under := reach > 0.0 and low_of(b) < reach
		if under:
			any = true
		if under and b.woe == "flood" and bail.has(b) and low_of(b) >= reach - Rescue.BAIL:
			under = false   # bailed out a little before the others
		if under:
			if b.id in FIELDS:
				b.silt = float(SILT_DAYS)
			elif b.woe == "" and stops(b) and not banked.has(b):
				b.woe = "flood"
				if first == null:
					first = b
		elif b.woe == "flood":
			b.woe = ""
	if any and not _told_flood:
		_told_flood = true
		floods += 1
		g.stats["floods"] = int(g.stats.get("floods", 0)) + 1
		var at: Game.Bld = first
		g.spot.emit(L.t("flood_rise" if first != null else "flood_fields"), 1, func() -> Vector3:
			return at.center() if at != null and g.blds.has(at) and level > 0.0 else Vector3.INF)
	if _was_wet and not any and level <= 0.0:
		var helped = evac.helpers if evac != null else 0
		g.toast.emit((L.t("flood_gone_boats", [fetched]) if fetched > 0 else L.t("flood_gone")) + ("\n" + L.t("spirit_flood", [helped]) if helped >= 4 else ""), 0)
		if fetched > 0:
			g.stats["fetched"] = int(g.stats.get("fetched", 0)) + fetched
			g.spirit_day = g.day + 1
		banked.clear()
		bail.clear()
		_evac_end()
	_was_wet = any or level > 0.0

## The sheet of brown water over the low ground: one mesh for the whole land, cut off by the shader at the reach.
func _show() -> void:
	if Agents.HEADLESS:
		return
	if _sheet != null and _sheet_site != Terrain.site_id:
		_sheet.queue_free()
		_sheet = null
	if _sheet == null:
		_sheet_site = Terrain.site_id
		if level <= 0.0:
			return
		_sheet = MeshInstance3D.new()
		_sheet.mesh = _sheet_mesh()
		_sheet_mat = ShaderMaterial.new()
		var sh := _shader(SHEET)
		_sheet_mat.shader = sh
		_sheet.material_override = _sheet_mat
		_sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.add_child(_sheet)
	_sheet.visible = level > 0.0
	_sheet.position.y = lerpf(0.004, 0.07, clampf(level, 0.0, 1.0))
	_sheet_mat.set_shader_parameter("reach", level * REACH)

## The shaders written here, each made once: the graphics driver takes its time over a new one, and the picture waits.
static var _made := {}
static func _shader(code: String) -> Shader:
	if not _made.has(code):
		var sh := Shader.new()
		sh.code = code
		_made[code] = sh
	return _made[code]

const SHEET := "shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float reach = 0.0;
varying vec3 at;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float wd = UV.x;
	float edge = (1.0 - smoothstep(reach - 0.4, reach, wd)) * smoothstep(-0.6, -0.15, wd);
	float lip = smoothstep(reach - 0.5, reach - 0.2, wd) * edge;   // the pale line where it laps at the grass
	// slow swirls of lighter mud, and the glint of the sky in patches that drift
	float a = at.x * 2.6 + at.z * 1.9 + TIME * 0.9 + sin(at.z * 1.3 + TIME * 0.5) * 1.5;
	float b = at.x * -1.7 + at.z * 3.1 - TIME * 0.7 + sin(at.x * 1.1 - TIME * 0.4) * 1.3;
	float swirl = sin(a) * sin(b) * 0.5 + 0.5;
	float glint = smoothstep(0.72, 0.98, sin(a * 2.3 + 1.0) * sin(b * 2.1));
	// rings where the rain falls
	vec2 cell = floor(at.xz * 2.2);
	vec2 in_cell = fract(at.xz * 2.2) - 0.5;
	float seed = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
	float age = fract(TIME * 0.7 + seed);
	float ring = smoothstep(0.05, 0.0, abs(length(in_cell + (vec2(seed, fract(seed * 7.3)) - 0.5) * 0.4) - age * 0.34)) * (1.0 - age) * step(0.35, seed);
	vec3 mud = mix(vec3(0.2, 0.17, 0.11), vec3(0.31, 0.26, 0.16), swirl);
	vec3 col = mix(mud, vec3(0.6, 0.68, 0.72), clamp(glint * 0.16 + ring * 0.5 + lip * 0.45, 0.0, 1.0));
	ALBEDO = col;
	EMISSION = col * 0.1;
	ROUGHNESS = 0.12;
	SPECULAR = 0.6;
	ALPHA = edge * 0.93;
}
"

func _sheet_mesh() -> ArrayMesh:
	var v := PackedVector3Array()
	var c := PackedVector2Array()
	var n := PackedVector3Array()
	var far := REACH + 0.6
	for j in Terrain.N:
		for i in Terrain.N:
			var w: Array[float] = []
			var near := false
			for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var wd := Terrain.water_dist(i + q.x, j + q.y)
				if wd > 0.0:
					wd /= _spread()
				w.append(wd)
				near = near or (wd < far and wd > -0.6)
			if not near or Terrain.hill(i + 0.5, j + 0.5) > 0.4 or Gorge.dist(i + 0.5, j + 0.5) < 0.4:   # (a gorge takes all the water that comes)
				continue
			for k: int in [0, 1, 2, 0, 2, 3]:
				var q: Vector2i = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)][k]
				v.append(Vector3(i + q.x, 0.0, j + q.y))
				c.append(Vector2(maxf(w[k], -1.0), 0.0))
				n.append(Vector3.UP)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = c
	arr[Mesh.ARRAY_NORMAL] = n
	var m := ArrayMesh.new()
	if not v.is_empty():
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

# ---------- lightning and fire ----------

func can_burn(b: Game.Bld) -> bool:
	return b.woe == "" and not (b.id in NO_FIRE) and not D.B[b.id].get("water", false) and not ModelsDecor.CATALOGUE.has(b.id) \
		and b.node != null and not g.works.busy(b)

## The fire watch that answers a fire or a flood at `b`: the nearest one with men on duty. It turns out however far
## off that is; within its reach (see in_reach) it is sure to be in time, beyond that its men have to run for it.
func watch_for(b: Game.Bld) -> Game.Bld:
	var best: Game.Bld = null
	var bd := 1e9
	for w in g.blds:
		if w.id != "bomba" or w.workers <= 0 or w.woe != "" or g.works.busy(w):
			continue
		var d := Vector2(w.center().x - b.center().x, w.center().z - b.center().z).length()
		if d < bd:
			bd = d
			best = w
	return best

func in_reach(w: Game.Bld, b: Game.Bld) -> bool:
	return w != null and Vector2(w.center().x - b.center().x, w.center().z - b.center().z).length() <= reach_of(w.lvl)

## Is there a fire watch standing that nobody mans? (worth telling when it is wanted)
func watch_idle() -> bool:
	for w in g.blds:
		if w.id == "bomba" and w.workers <= 0 and not g.works.busy(w):
			return true
	return false

static func reach_of(lvl: int) -> float:
	return 8.0 + 3.0 * lvl

## Lightning finds a roof (the one given, or one picked by chance). false: there was nothing to hit.
func strike(at: Game.Bld = null) -> bool:
	var b := at
	if b == null:
		var cands: Array[Game.Bld] = []
		for e in g.blds:
			if can_burn(e):
				cands.append(e)
		if cands.is_empty():
			return false
		b = cands[randi() % cands.size()]
	var top := _top(b)
	g.sky.bolt(1.0)
	g.sound.emit("thunder", b.center())
	_bolt(b.center() + Vector3(0, top, 0))
	var f := Fire.new()
	f.b = b
	f.watch = watch_for(b)
	f.near = in_reach(f.watch, b)
	f.left = BURN
	b.woe = "fire"
	fires.append(f)
	_flames(f, top)
	_call_out(f)
	g.stats["fires"] = int(g.stats.get("fires", 0)) + 1
	var name := L.t("b_" + b.id)
	var word := "fire_at_alone"
	if f.watch != null:
		word = "fire_at" if f.near else "fire_at_far"
	elif watch_idle():
		word = "fire_at_unmanned"
	g.spot.emit(L.t(word, [name]), 1, func() -> Vector3:
		return b.center() if g.blds.has(b) and b.woe == "fire" else Vector3.INF)
	g.sound.emit("alarm", b.center())
	g.sound.emit("drum_call", b.center())
	g.drama.emit(func() -> Vector3: return b.center() if g.blds.has(b) and b.woe == "fire" else Vector3.INF, 9.0)
	return true

func _top(b: Game.Bld) -> float:
	if b.mesh != null and b.mesh.mesh != null:
		return clampf(b.mesh.mesh.get_aabb().end.y, 0.5, 2.6)
	return 1.0

func _burn(f: Fire, dt: float) -> void:
	var b := f.b
	if not g.blds.has(b) or b.woe != "fire":   # pulled down meanwhile
		_out(f, false)
		return
	# the neighbours' pails hardly count; the fire watch (and its captain) is what puts it out
	var hands := 0
	var team := 0
	var act := f.act as Rescue.FireAct
	if act != null:
		for p in act.parts:
			if p.mode == Festival.AT:
				if act.team.has(p):
					team += 1
				else:
					hands += 1
	f.age += dt
	var rate := 1.0 + Rescue.HAND * mini(hands, 6)
	if f.watch != null:
		if team > 0 or (f.near and f.age > 9.0):
			rate += Rescue.TEAM * (1.0 + Rescue.hero(g))
	elif team > 0:
		rate += Rescue.HERO_ALONE * (1.0 + Rescue.hero(g))
	f.left -= dt * rate
	f.splash -= dt
	if hands > 0 and f.splash <= 0.0:
		f.splash = randf_range(1.6, 3.0)
		g.sound.emit("pour_water", b.center())
	if f.node != null and is_instance_valid(f.node):
		var k := clampf(f.left / 8.0, 0.25, 1.0)   # dying down at the end
		f.node.scale = Vector3(k, k, k)
	if f.left <= 0.0:
		_out(f, true)

func _out(f: Fire, done: bool) -> void:
	fires.erase(f)
	var act := f.act as Rescue.FireAct
	var came := act.turnout() if act != null else 0
	if act != null and g.fest != null:
		if done and g.fest.acts.has(act):
			act.relief()   # a cheer, and the household's thanks, before everybody goes back to their day
			_after.append([act, Rescue.RELIEF])
		else:
			g.fest._close(act)
	if f.node != null and is_instance_valid(f.node):
		for c in f.node.get_children():
			if c is CPUParticles3D:
				c.emitting = false
		var n := f.node
		g.get_tree().create_timer(3.0).timeout.connect(func() -> void:
			if is_instance_valid(n):
				n.queue_free())
	if not done:
		return
	var b := f.b
	g.sound.emit("ember_hiss", b.center())
	if came >= 8:
		g.spirit_day = g.day + 1
		g.stats["turnout"] = maxi(int(g.stats.get("turnout", 0)), came)
		g.sound.emit("cheer", b.center())
		g.drama.emit(func() -> Vector3: return b.center() if g.blds.has(b) else Vector3.INF, Rescue.RELIEF)
	if (f.watch != null and f.near) or f.age <= SCORCH_AFTER:
		b.woe = ""
		saved += 1
		g.stats["fires_saved"] = int(g.stats.get("fires_saved", 0)) + 1
		g.toast.emit(L.t("fire_saved", [L.t("b_" + b.id)]) + ("\n" + L.t("spirit_fire", [came]) if came >= 8 else ""), 0)
	else:
		b.woe = "scorch"
		b.woe_t = 0.0
		burnt += 1
		g.toast.emit(L.t("fire_scorched", [L.t("b_" + b.id), mend_cost(b)]) + ("\n" + L.t("spirit_fire", [came]) if came >= 8 else ""), 1)
		if not _tipped and g.find("bomba") == null:
			_tipped = true
			g.toast.emit(L.t("tip_bomba"), 0)

static func mend_cost(b: Game.Bld) -> int:
	return 10 + 10 * b.lvl

## Scorched roofs are mended by themselves as soon as there is wood for it.
func _mend(dt: float) -> void:
	for b in g.blds:
		if b.woe == "scorch":
			var cost := g.bill({"kayu": mend_cost(b)})   # (beams first where there are some to spare, as for anything built)
			if g.afford(cost):
				var k := 0
				for r: String in cost:
					g.res[r] = float(g.res[r]) - float(cost[r])
					g.floater.emit(b.center() + Vector3(0, 1.2 + 0.35 * k, 0), "-%d" % int(cost[r]), r)
					k += 1
				b.woe = "mend"
				b.woe_t = MEND
				g.changed.emit()
		elif b.woe == "mend":
			b.woe_t -= dt * (1.0 + Rescue.hero(g))
			if b.woe_t <= 0.0:
				b.woe = ""
				g.stirred.emit(b)   # the little bounce of something new
				g.sound.emit("hammer_anvil", b.center())
				g.changed.emit()

## The neighbours with their pails, and the fire watch if one answers (see Rescue).
func _call_out(f: Fire) -> void:
	f.act = Rescue.fire_scene(self, f)

func _bolt(top: Vector3) -> void:
	if Agents.HEADLESS:
		return
	var root := Node3D.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.93, 0.95, 1.0)
	var p := top
	var y := top.y
	while y < 16.0:
		var q := Vector3(p.x + randf_range(-0.5, 0.5), y + randf_range(0.9, 1.6), p.z + randf_range(-0.35, 0.35))
		var seg := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.07, p.distance_to(q), 0.07)
		box.material = mat
		seg.mesh = box
		seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(seg)
		seg.position = (p + q) * 0.5
		var up := (q - p).normalized()
		seg.basis = Basis(Quaternion(Vector3.UP, up))
		p = q
		y = q.y
	g.add_child(root)
	g.get_tree().create_timer(0.28, true, false, true).timeout.connect(func() -> void:
		if is_instance_valid(root):
			root.queue_free())

func _flames(f: Fire, top: float) -> void:
	if Agents.HEADLESS or f.b.node == null:
		return
	var b := f.b
	var root := Node3D.new()
	root.position = Vector3(D.B[b.id]["w"] * 0.5, top * 0.74, D.B[b.id]["d"] * 0.5)
	var spread := Vector3(D.B[b.id]["w"] * 0.32, 0.1, D.B[b.id]["d"] * 0.3)
	var body := _puffs(46 if not Prefs.low else 18, 0.95, spread, 0.9, [0.9, 1.7],
		[Color(1.0, 0.82, 0.25, 0.95), Color(0.98, 0.42, 0.08, 0.9), Color(0.6, 0.1, 0.03, 0.0)], false)
	root.add_child(body)
	var heart := _puffs(24 if not Prefs.low else 10, 0.7, spread * 0.75, 0.6, [0.8, 1.3],
		[Color(1.0, 0.97, 0.7, 0.9), Color(1.0, 0.75, 0.25, 0.7), Color(1.0, 0.4, 0.1, 0.0)], true)
	heart.position.y = 0.05
	root.add_child(heart)
	var smoke := _puffs(22 if not Prefs.low else 9, 3.4, spread * 0.8, 1.1, [0.7, 1.1],
		[Color(0.13, 0.12, 0.12, 0.0), Color(0.17, 0.16, 0.16, 0.72), Color(0.34, 0.33, 0.32, 0.0)], false)
	smoke.position.y = 0.7
	root.add_child(smoke)
	# the flames themselves: tongues of fire that lick up out of the thatch
	var n := 7 if not Prefs.low else 4
	for k in n:
		var t := MeshInstance3D.new()
		t.mesh = _tongue()
		var u := (k + 0.5) / n - 0.5
		var h := randf_range(0.5, 0.78) * (1.15 if k % 2 == 0 else 0.8)
		t.scale = Vector3(randf_range(0.26, 0.36), h, randf_range(0.26, 0.36))
		t.position = Vector3(u * 2.0 * spread.x + randf_range(-0.08, 0.08), h * 0.5 - 0.22, (0.55 if k % 2 == 0 else -0.55) * spread.z * randf_range(0.2, 1.0))
		t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(t)
	if not Prefs.low:
		var lamp := OmniLight3D.new()
		lamp.light_color = Color(1.0, 0.55, 0.2)
		lamp.light_energy = 2.4
		lamp.omni_range = 4.5
		lamp.shadow_enabled = false
		lamp.position.y = 0.3
		root.add_child(lamp)
	b.node.add_child(root)
	f.node = root

const TONGUE := "shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
varying float up;
void vertex() {
	up = clamp(VERTEX.y + 0.5, 0.0, 1.0);   // 0 at the root of the flame, 1 at its tip
	float t = TIME * 7.0 + MODEL_MATRIX[3].x * 3.1 + MODEL_MATRIX[3].z * 5.7 + MODEL_MATRIX[0].x * 40.0;
	VERTEX.x += sin(t + up * 5.0) * 0.3 * up;
	VERTEX.z += cos(t * 0.8 + up * 4.0) * 0.24 * up;
	VERTEX.y += (sin(t * 1.3) * 0.14 + 0.08) * up;
}
void fragment() {
	// (linear colours: yellow at the root, orange, a dark red tip)
	vec3 c = mix(vec3(1.0, 0.5, 0.05), vec3(1.0, 0.17, 0.01), smoothstep(0.0, 0.45, up));
	ALBEDO = mix(c, vec3(0.5, 0.035, 0.005), smoothstep(0.45, 1.0, up));
}
"

static var _tongue_mesh: Mesh

static func _tongue() -> Mesh:
	if _tongue_mesh == null:
		var c := CylinderMesh.new()
		c.top_radius = 0.0
		c.bottom_radius = 0.5
		c.height = 1.0
		c.radial_segments = 7
		c.rings = 4
		c.cap_top = false
		c.cap_bottom = false
		var m := ShaderMaterial.new()
		var sh := _shader(TONGUE)
		m.shader = sh
		c.material = m
		_tongue_mesh = c
	return _tongue_mesh

func _puffs(amount: int, life: float, box: Vector3, size: float, speed: Array, cols: Array, glow: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = box
	p.direction = Vector3(0.12, 1, 0.0)
	p.spread = 12.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = speed[0]
	p.initial_velocity_max = speed[1]
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.25
	var sc := Curve.new()
	if glow:
		sc.add_point(Vector2(0.0, 0.7)); sc.add_point(Vector2(0.25, 1.0)); sc.add_point(Vector2(1.0, 0.15))
	else:
		sc.add_point(Vector2(0.0, 0.5)); sc.add_point(Vector2(1.0, 1.9))
	p.scale_amount_curve = sc
	var gr := Gradient.new()
	gr.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	gr.colors = PackedColorArray(cols)
	p.color_ramp = gr
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if glow else BaseMaterial3D.BLEND_MODE_MIX
	m.albedo_texture = _soft()
	q.material = m
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p

static var _soft_tex: GradientTexture2D

static func _soft() -> GradientTexture2D:
	if _soft_tex == null:
		var gr := Gradient.new()
		gr.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
		gr.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
		_soft_tex = GradientTexture2D.new()
		_soft_tex.gradient = gr
		_soft_tex.fill = GradientTexture2D.FILL_RADIAL
		_soft_tex.fill_from = Vector2(0.5, 0.5)
		_soft_tex.fill_to = Vector2(0.5, 0.0)
		_soft_tex.width = 48
		_soft_tex.height = 48
	return _soft_tex

# ---------- pulled down, saved, loaded ----------

## A building is going: whatever was happening to it is over.
func forget(b: Game.Bld) -> void:
	banked.erase(b)
	bail.erase(b)
	for f in fires.duplicate():
		if f.b == b:
			b.woe = ""
			_out(f, false)

func to_save() -> Dictionary:
	var marks: Array = []
	for b in g.blds:
		if b.woe == "scorch" or b.woe == "mend" or b.woe == "fire" or b.silt > 0.0:
			marks.append([b.i, b.j, "scorch" if b.woe == "fire" else b.woe if b.woe != "flood" else "", snappedf(b.woe_t, 0.1), b.silt])
	return {"n": next_in, "at": storm_at, "marks": marks, "tip": _tipped}

func load_from(d: Variant) -> void:
	next_in = -1
	storm_at = -1.0
	if storm > 0.0:
		g.sky.heavy = false
	storm = 0.0
	rained = 0.0
	strike_at = -1.0
	if level > 0.0:   # (the water of another kampung's storm)
		level = 0.0
		_show()
	if g.fest != null:   # (nobody is left standing at a fire or a flood that is forgotten here)
		for f in fires:
			g.fest._close(f.act)
		for e: Array in _after:
			g.fest._close(e[0])
		g.fest._close(evac)
	fires.clear()
	_after.clear()
	banked.clear()
	bail.clear()
	evac = null
	if typeof(d) != TYPE_DICTIONARY:
		return
	next_in = int(d.get("n", -1))
	storm_at = float(d.get("at", -1.0))
	_tipped = bool(d.get("tip", false))
	for e: Array in d.get("marks", []):
		for b in g.blds:
			if b.i == int(e[0]) and b.j == int(e[1]):
				var w := str(e[2])
				b.woe = w if w in ["scorch", "mend"] else ""
				b.woe_t = float(e[3])
				b.silt = float(e[4])
				break
