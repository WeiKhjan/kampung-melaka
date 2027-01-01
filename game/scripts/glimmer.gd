class_name Glimmer
extends RefCounted
## 河光倒影 — the lights of the kampung lying on the water after dark.
##
## Every lamp, lit window and lantern throws a long column of light on the river or the sea, on the side of it that
## is toward the viewer; the ripples break the column into slow, sliding dashes (water.gdshader). The moon lays a
## pale path on the open sea. Nothing here does anything: it is there to be looked at, and villagers come down to
## the bank in the evening to do just that (Agents: "gaze").
##
## How: the columns are painted into a small picture of the whole land (PX texels a tile; red, green and blue the
## lamps, alpha the moon), which the water samples once. It is painted again only when a building with a light has
## come or gone, and only while it is dark.

const PX := 4                       # texels a tile
const REACH := 4.6                  # tiles a column runs out from a light, plus...
const REACH_GLOW := 2.3             # ...this for each tile its lamp-light is wide (Game.glow_of)
const WIDTH := 0.26                 # half the width of a column at the light, tiles
const SPREAD := 0.05                # how much wider for each tile further out
const MOON := 0.4                   # how bright the moon's path is
const MOON_WIDE := 2.4
const SPOT_MIN := 0.2               # how much light must lie before a place on the bank for it to be worth coming to
const CHECK := 2.0                  # seconds between looks at whether the lights have changed
const LAMPS := 12                   # single lamps of one house that have a light of their own on the water...
const LONG := 2.4                   # ...and how far it runs, tiles
const LAMP_POWER := 0.6
const WARM := Color(1.0, 0.72, 0.36)
## The colour of some lights (the rest are lamp-warm): green on the mosque, red lanterns, the white of the harbour (warmed by the
## water itself: water.gdshader. These say as well where people come to look, and stay as they are).
const TINT := {"masjid": Color(0.62, 1.0, 0.74), "tokong": Color(1.0, 0.34, 0.2), "kuil": Color(1.0, 0.82, 0.3), "istana": Color(1.0, 0.84, 0.48),
	"pelabuhan": Color(0.86, 0.94, 1.0), "jeti": Color(0.86, 0.94, 1.0), "menara": Color(0.9, 0.95, 1.0), "hospital": Color(0.8, 0.95, 1.0),
	"kedai_tuak": Color(1.0, 0.5, 0.26), "pasar": Color(1.0, 0.6, 0.3), "gawai": Color(1.0, 0.56, 0.3), "kaamatan": Color(1.0, 0.56, 0.3)}

var g: Game
var tex: ImageTexture
var spots: Array = []               # [where to stand (Vector2), which way the water is (Vector2), how much light lies there]
var lights := 0                     # lights whose column was painted (review)
var _sig := -1
var _t := 0.0
var _moon := PackedFloat32Array()
var _told := false
var _lies := 0.0                    # the angle of the view (CamRig.spin) the columns now drawn lie for
var _seen := 0.0                    # ...the one the view has now, and how long it has kept still there
var _still := 0.0
var _job := {}                      # the picture for a turned view that is being painted, a little in each frame
var _usual := PackedByteArray()     # the picture for the usual view, so that it is there at once when the view goes back

func _init(game: Game) -> void:
	g = game

## The way from a light toward the viewer, on the ground, as the view usually lies.
static func toward() -> Vector2:
	return Vector2(CamRig.DIR.x, CamRig.DIR.z).normalized()

func tick(dt: float) -> void:
	_t -= dt
	if _t > 0.0:
		return
	_t = CHECK
	if g.sky.night <= 0.05 and tex != null:
		return
	var s := _signature()
	if s != _sig:
		_sig = s
		paint()
	if not _told and not Prefs.told_glim and g.sky.night > 0.6 and not g.sky.raining and not spots.is_empty() and not g.loading:
		_told = true
		Prefs.told_glim = true
		Prefs.save_all()
		var at: Vector2 = best()
		g.spot.emit(L.t("glim_note"), 0, func() -> Vector3: return Vector3(at.x, 0, at.y))

func _signature() -> int:
	var s := 17
	for b in g.blds:
		if Game.glow_of(b.id) > 0.0:
			s = (s * 31 + b.i * 131 + b.j * 17 + b.lvl) & 0x3fffffff
	return s

## Paint every column afresh and hand the picture to the water.
func paint() -> void:
	var n := Terrain.N * PX
	var v := toward()
	var pe := Vector2(-v.y, v.x)
	var acc := PackedFloat32Array()
	acc.resize(n * n * 3)
	lights = 0
	for b in g.blds:
		var glow := Game.glow_of(b.id)
		if glow <= 0.0:
			continue
		lights += 1
		_column(acc, n, v, pe, Vector2(b.center().x, b.center().z), glow, TINT.get(b.id, WARM))
	var seen := acc.duplicate()   # what is drawn; `acc` alone says where people come to look (_find_spots)
	_single(seen, n, v, pe)
	if _moon.is_empty():
		_moon = _moon_path(n, v, pe)
	var data := PackedByteArray()
	data.resize(n * n * 4)
	for i in n * n:
		data[i * 4] = int(minf(seen[i * 3], 1.0) * 255.0)
		data[i * 4 + 1] = int(minf(seen[i * 3 + 1], 1.0) * 255.0)
		data[i * 4 + 2] = int(minf(seen[i * 3 + 2], 1.0) * 255.0)
		data[i * 4 + 3] = int(_moon[i] * 255.0)
	_usual = data
	_lies = 0.0
	_job = {}   # (seen from elsewhere: once more for that, see follow())
	_still = 0.0
	var img := Image.create_from_data(n, n, false, Image.FORMAT_RGBA8, data)
	if tex != null:
		_aim(v)
	if tex == null:
		tex = ImageTexture.create_from_image(img)
		if g.terrain != null and g.terrain.water_mat != null:
			g.terrain.water_mat.set_shader_parameter("glim_tex", tex)
			_aim(v)
			g.terrain.water_mat.set_shader_parameter("glim_n", float(Terrain.N))
	else:
		tex.update(img)
	_find_spots(acc, n)
	if "--look=1" in OS.get_cmdline_user_args():
		print("GLIM ", lights, " lights, ", spots.size(), " places on the bank, the brightest at ", best())

## The column of one house that is lit.
func _column(acc: PackedFloat32Array, n: int, v: Vector2, pe: Vector2, at: Vector2, glow: float, c: Color) -> void:
	var reach := REACH + REACH_GLOW * glow
	var power := 0.55 + 0.22 * glow
	var s := 0.3
	while s < reach:
		var half := WIDTH + SPREAD * s
		var along := smoothstep(0.3, 1.1, s) * pow(1.0 - s / reach, 1.1) * power
		var w := -half * 2.0
		while w <= half * 2.0:
			var p := at + v * s + pe * w
			var x := int(p.x * PX)
			var z := int(p.y * PX)
			if x >= 0 and z >= 0 and x < n and z < n:
				var k := along * exp(-w * w / (half * half))
				var o := (z * n + x) * 3
				acc[o] += c.r * k
				acc[o + 1] += c.g * k
				acc[o + 2] += c.b * k
			w += 1.0 / PX
		s += 1.0 / PX

# ---------- the view turned round (CamRig.spin) ----------

const STILL := 0.25                 # seconds the view has kept still before the columns are laid toward it
const SLICE := 2500                 # microseconds of a frame for that

## A column lies toward whoever looks, so once the view has been turned they are painted again for it: a little in each
## frame, so that nothing stops for it. Where people come to look (`spots`) stays what it is for the usual view.
func follow(dt: float) -> void:
	if tex == null or g.sky == null or g.sky.night <= 0.05:
		return
	if CamRig.spin != _seen:
		_seen = CamRig.spin
		_still = 0.0
		_job = {}
		return
	_still += dt
	if _still < STILL or absf(angle_difference(_lies, _seen)) < 0.02:
		return
	if _seen == 0.0:
		_show(_usual, toward(), 0.0)
		return
	if _job.is_empty():
		_job = _begin()
	var until := Time.get_ticks_usec() + SLICE
	while not _job.is_empty() and Time.get_ticks_usec() < until:
		_step()

func _show(data: PackedByteArray, v: Vector2, a: float) -> void:
	tex.update(Image.create_from_data(Terrain.N * PX, Terrain.N * PX, false, Image.FORMAT_RGBA8, data))
	_aim(v)
	_lies = a
	_job = {}

## Which way the lights lie: for the water here and for the sea beyond the edge.
func _aim(v: Vector2) -> void:
	if g.terrain == null:
		return
	if g.terrain.water_mat != null:
		g.terrain.water_mat.set_shader_parameter("glim_dir", v)
	if g.terrain.outland != null:
		g.terrain.outland._mat.set_shader_parameter("glim_dir", v)

func _begin() -> Dictionary:
	var n := Terrain.N * PX
	var v := CamRig.flat(toward())
	var acc := PackedFloat32Array()
	acc.resize(n * n * 3)
	var out := PackedByteArray()
	out.resize(n * n * 4)
	var glows: Array = []           # [where, how wide, colour], and the single lamps [where, colour]: as they are now
	var lamps: Array = []
	for b in g.blds:
		var glow := Game.glow_of(b.id)
		if glow > 0.0:
			glows.append([Vector2(b.center().x, b.center().z), glow, TINT.get(b.id, WARM)])
			if b.mesh != null and is_instance_valid(b.mesh) and b.mesh.mesh != null:
				var few := 0
				for l: Array in b.mesh.mesh.get_meta(&"lights", []):
					var at: Vector3 = b.mesh.global_transform * (l[0] as Vector3)
					if few < LAMPS and _wet(at, v):
						few += 1
						lamps.append([at, (l[2] as Color).lerp(WARM, 0.5)])
	if g.terrain != null:
		for at: Vector3 in g.terrain.bridge_lamps:
			lamps.append([at, WARM])
	return {"n": n, "v": v, "pe": Vector2(-v.y, v.x), "acc": acc, "out": out, "glows": glows, "lamps": lamps, "row": 0}

func _step() -> void:
	var n: int = _job["n"]
	var v: Vector2 = _job["v"]
	var pe: Vector2 = _job["pe"]
	var acc: PackedFloat32Array = _job["acc"]
	if not (_job["glows"] as Array).is_empty():
		var e: Array = _job["glows"].pop_back()
		_column(acc, n, v, pe, e[0], e[1], e[2])
	elif not (_job["lamps"] as Array).is_empty():
		var e: Array = _job["lamps"].pop_back()
		_lamp(acc, n, v, pe, e[0], e[1])
	else:   # (the picture itself, row by row)
		var out: PackedByteArray = _job["out"]
		var z: int = _job["row"]
		for x in n:
			var i := z * n + x
			out[i * 4] = int(minf(acc[i * 3], 1.0) * 255.0)
			out[i * 4 + 1] = int(minf(acc[i * 3 + 1], 1.0) * 255.0)
			out[i * 4 + 2] = int(minf(acc[i * 3 + 2], 1.0) * 255.0)
			out[i * 4 + 3] = int(_moon_on(x, z, v, pe) * 255.0)
		_job["row"] = z + 1
		if z + 1 >= n:
			_show(out, v, _seen)

## Every single lamp of the houses at the water and of the bridges has a narrow light of its own as well, there where the
## water shows it: the higher it hangs, the further out. (The lamps on a jetty stand well before the middle of its house.)
func _single(to: PackedFloat32Array, n: int, v: Vector2, pe: Vector2) -> void:
	for b in g.blds:
		if Game.glow_of(b.id) <= 0.0 or b.mesh == null or not is_instance_valid(b.mesh) or b.mesh.mesh == null:
			continue
		var done := 0
		for l: Array in b.mesh.mesh.get_meta(&"lights", []):
			if done < LAMPS and _lamp(to, n, v, pe, b.mesh.global_transform * (l[0] as Vector3), (l[2] as Color).lerp(WARM, 0.5)):
				done += 1
	if g.terrain != null:
		for at: Vector3 in g.terrain.bridge_lamps:
			_lamp(to, n, v, pe, at, WARM)

func _lamp(to: PackedFloat32Array, n: int, v: Vector2, pe: Vector2, at: Vector3, c: Color) -> bool:
	var far := _far(at)
	var p0 := Vector2(at.x, at.z)
	if not _wet(at, v):
		return false
	var s := far * 0.7
	while s < far + LONG:
		var half := 0.13 + 0.05 * absf(s - far)
		var along := smoothstep(far * 0.7, far, s) * (1.0 - smoothstep(far, far + LONG, s)) * LAMP_POWER
		var w := -half * 2.0
		while w <= half * 2.0:
			var p := p0 + v * s + pe * w
			var x := int(p.x * PX)
			var z := int(p.y * PX)
			if x >= 0 and z >= 0 and x < n and z < n:
				var k := along * exp(-w * w / (half * half))
				var o := (z * n + x) * 3
				to[o] = maxf(to[o], c.r * k)
				to[o + 1] = maxf(to[o + 1], c.g * k)
				to[o + 2] = maxf(to[o + 2], c.b * k)
			w += 0.5 / PX
		s += 0.5 / PX
	return true

## How far out the water shows a lamp that hangs so high (the view is steeper from afar, flatter close by: in between).
func _far(at: Vector3) -> float:
	return maxf(at.y, 0.2) * Vector2(CamRig.DIR.x, CamRig.DIR.z).length() / 0.85

func _wet(at: Vector3, v: Vector2) -> bool:
	var p := Vector2(at.x, at.z)
	return _over_water(p + v * _far(at)) or _over_water(p + v * (_far(at) + 0.8))

func _over_water(p: Vector2) -> bool:
	return p.y >= Terrain.SEA_Z or (g.terrain != null and g.terrain.tile(floori(p.x), floori(p.y)) == Terrain.WATER)

## The moon's path: one pale band across the open sea, running toward the viewer like the columns of the lamps.
func _moon_path(n: int, v: Vector2, pe: Vector2) -> PackedFloat32Array:
	var m := PackedFloat32Array()
	m.resize(n * n)
	for z in range(int((Terrain.SEA_Z - 6.0) * PX), n):
		for x in n:
			m[z * n + x] = _moon_on(x, z, v, pe)
	return m

func _moon_on(x: int, z: int, v: Vector2, pe: Vector2) -> float:
	if z < int((Terrain.SEA_Z - 6.0) * PX):
		return 0.0
	var p := Vector2((x + 0.5) / PX, (z + 0.5) / PX) - Vector2(Terrain.N * 0.56, Terrain.N - 2.0)
	var w := p.dot(pe) / MOON_WIDE
	var far := smoothstep(Terrain.SEA_Z - 5.0, Terrain.SEA_Z + 1.0, (z + 0.5) / PX)
	return MOON * exp(-w * w) * far * smoothstep(-14.0, -4.0, p.dot(v))

## Places on the bank with light on the water before them: where somebody would stop and look.
func _find_spots(acc: PackedFloat32Array, n: int) -> void:
	spots.clear()
	if g.terrain == null:
		return
	for j in range(1, Terrain.N - 1):
		for i in range(1, Terrain.N - 1):
			var t := Vector2i(i, j)
			if g.terrain.tile(i, j) == Terrain.WATER or g.occ.has(t) or not g.terrain.walkable(i, j):
				continue
			for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
				if g.terrain.tile(i + d.x, j + d.y) != Terrain.WATER:
					continue
				var lit := 0.0
				for k in [0.9, 1.6, 2.4]:   # the water straight out from here
					var p: Vector2 = Vector2(i + 0.5, j + 0.5) + Vector2(d) * k
					var x := clampi(int(p.x * PX), 0, n - 1)
					var z := clampi(int(p.y * PX), 0, n - 1)
					var o := (z * n + x) * 3
					lit = maxf(lit, acc[o] + acc[o + 1] + acc[o + 2])
				if lit >= SPOT_MIN:
					spots.append([Vector2(i + 0.5, j + 0.5) + Vector2(d) * 0.22, Vector2(d), lit])
				break

## The brightest place on the bank (the middle of the land if there is none).
func best() -> Vector2:
	var at := Vector2(Terrain.N * 0.5, Terrain.N * 0.5)
	var most := 0.0
	for s: Array in spots:
		if s[2] > most:
			most = s[2]
			at = s[0]
	return at

## A place on the bank within `far` tiles of `p` for somebody to go and look at the water from: [where, which way], or [].
func spot_near(p: Vector2, far: float) -> Array:
	var pick: Array = []
	var n := 0
	for s: Array in spots:
		if (s[0] as Vector2).distance_to(p) <= far:
			n += 1
			if randi() % n == 0:   # any of them, evenly
				pick = s
	return pick

## Which way the water lies from a place on the bank.
func water_from(p: Vector2) -> Vector2:
	var best_d := 1.5
	var way := Vector2.ZERO
	for s: Array in spots:
		var d := (s[0] as Vector2).distance_to(p)
		if d < best_d:
			best_d = d
			way = s[1]
	return way
