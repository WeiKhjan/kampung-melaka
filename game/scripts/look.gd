class_name Look
extends Node
## What the ground knows about the village: two small maps, painted from the building list and read by the shaders.
##   path_map  R how much a point belongs to a road, G level of that road / 3, B 1 on built tiles
##   land_map  R wear, G lamplight at night, BA heights of the trees and roofs seen in the water
## Roads are drawn by the ground shader from path_map as one continuous ribbon, so the square road tiles that
## Models builds (still used by the build menu and the placing ghost) are hidden once the road lies on the ground.
## Reads game.blds / game.agents only (and, while a town is rearranged, which lanes Repave is still lifting); owned by
## Terrain. Nothing here needs a call from the game.

const N := Terrain.N
const PX := 4                 # map pixels per tile
const POLL := 0.25            # seconds between looks at the building list
const LAMP_FALLOFF := [1.0, 0.42, 0.1]
const WALK_EVERY := 8.0       # seconds between repaints of the walked-in tracks

# how strongly the ground round a building is trodden (default 0.85, decorations 0.4)
const WEAR := {"jalan": 0.0, "kelapa": 0.0, "pelita": 0.3, "sawah": 0.3, "taman": 0.35, "istana": 0.7, "kebun": 0.8, "kubur": 0.2, "kubur_india": 0.2, "kubur_kadazan": 0.2, "kubur_iban": 0.2, "laluan": 0.2, "bunga": 0.0, "pokok": 0.1, "pokok_hujan": 0.3, "kolam_teratai": 0.1}
# lamplight round a building at night (0..1); decorations use the "glow" of their catalogue entry
const LAMP := {"istana": 1.0, "rumah": 0.8, "kedai": 1.0, "pelita": 1.0, "gelanggang": 0.9, "pelabuhan": 0.9, "menara": 0.6, "gudang": 0.6, "balak": 0.5, "wakaf": 0.8, "padang": 0.7, "sepak_raga": 0.6, "sasar": 0.6, "tepian": 0.7, "ikan_bakar": 1.0, "wayang": 1.0, "tukar": 0.9, "akademi": 0.8, "rumah_pelawat": 1.0, "semaian": 0.4,
	"pemburu": 0.6, "jeti": 0.6, "taman": 0.5, "kandang": 0.5, "kebun": 0.5, "balai": 0.9, "warung": 1.0, "pasar": 0.9, "tabib": 0.7, "hospital": 0.8, "sekolah": 0.6,
	"masjid": 0.9, "tokong": 1.0, "kuil": 0.9, "tukang": 0.7, "sinseh": 0.7, "chetti": 0.7, "lombong": 0.5, "rumah_panjang": 0.9, "kaamatan": 0.8, "lihing": 0.7, "gawai": 0.8, "kedai_tuak": 1.0, "bangsal": 0.6, "busut": 0.5, "pondok_serat": 0.5, "tenun": 0.7, "celup": 0.6, "relau": 0.8, "zirah": 0.6, "gerai_kain": 0.8}

var lawn := Vector3.ZERO      # the grass of this land on the whole, for the plots that lie in it (MB.soil)
var path_tex: ImageTexture
var land_tex: ImageTexture
var _heat := PackedFloat32Array()     # footsteps per tile
var _dirty := true
var _land_dirty := true
var _levels := PackedByteArray()
var _roof := PackedFloat32Array()
var _last_land := PackedByteArray()
var _sig := 0
var _t := 0.0
var _walk_t := 0.0
var _wear := PackedFloat32Array()
var _lamp := PackedFloat32Array()
var _canopy := PackedFloat32Array()
const HEIGHT_RANGE := 5.0  # tiles, also in water.gdshader

func _init() -> void:
	_heat.resize(N * N)
	_roof.resize(N * N)
	_wear.resize(N * N)
	_lamp.resize(N * N)
	_canopy.resize(N * N)
	var im := Image.create(N * PX, N * PX, false, Image.FORMAT_RGBA8)
	im.fill(Color(0, 0, 0, 1))
	path_tex = ImageTexture.create_from_image(im)
	im.fill(Color(0, 0, 0, 0))
	land_tex = ImageTexture.create_from_image(im)

## The colours of the land's grass, as ground.gdshader makes a lawn of them.
func set_lawn(grass: Array) -> void:
	var c := (grass[0] as Color).lerp(grass[1], 0.5).lerp(grass[2], 0.15)
	var g := Vector3(c.r * 0.84, c.g * 0.86, c.b * 0.89)
	lawn = g.lerp(Vector3(1.07, 0.99, 0.84) * g.dot(Vector3(0.3, 0.6, 0.1)), 0.18) * 0.93

func set_canopy(key: int, height: float) -> void:
	if key >= 0 and key < N * N and not is_equal_approx(_canopy[key], height):
		_canopy[key] = height
		_land_dirty = true

## Hands the maps to a material.
func bind(m: ShaderMaterial) -> void:
	m.set_shader_parameter("path_map", path_tex)
	m.set_shader_parameter("land_map", land_tex)
	DayLamps.bind(m)
	m.set_shader_parameter("map_size", float(N))
	m.set_shader_parameter("lawn", lawn)

## Optional: call after placing, removing or upgrading to repaint on the very next frame instead of within POLL.
func touch() -> void:
	_dirty = true

func _game() -> Game:
	var m := get_parent().get_parent()
	if m == null or not "game" in m:
		return null
	return m.get("game") as Game

func _process(dt: float) -> void:
	_t -= dt
	if _t > 0.0 and not _dirty and not _land_dirty:
		return
	_t = POLL
	var g := _game()
	if g == null:
		return
	var sig := g.blds.size()
	for b in g.blds:
		sig = (sig * 31 + b.lvl * 7 + b.i * 41 + b.j * 1291 + b.uid + b.turn * 13 + b.variant * 17) & 0xffffffff
		if b.id == "jalan" and b.mesh != null and is_instance_valid(b.mesh) and b.mesh.visible:
			b.mesh.visible = false
	if g.agents != null:
		for u: Agents.Unit in g.agents.folk:
			if u.path.size() > 0 and not u.animal:
				var k := int(u.pos.y) * N + int(u.pos.x)
				if k >= 0 and k < N * N:
					_heat[k] = minf(_heat[k] + 0.02, 1.0)
	_walk_t += POLL
	if _walk_t > WALK_EVERY:
		_walk_t = 0.0
		for k in N * N:
			_heat[k] *= 0.985
		_land_dirty = true
	if sig != _sig or _dirty:
		_sig = sig
		_dirty = false
		_paint_buildings(g)
		_land_dirty = true
	if _land_dirty:
		_land_dirty = false
		_paint_land()

## Keep the building contributions between updates of footprints and tree cover.
func _paint_buildings(g: Game) -> void:
	_wear.fill(0.0)
	_lamp.fill(0.0)
	var lv := PackedByteArray()
	lv.resize(N * N)
	_roof.fill(0.0)
	if g.terrain:
		for tile: Vector2i in g.terrain.bridge:
			_roof[tile.y * N + tile.x] = 0.47
	for b in g.blds:
		if b.id == "jalan":
			lv[b.j * N + b.i] = clampi(b.lvl, 1, 3)
			continue
		var decor := ModelsDecor.CATALOGUE.has(b.id)
		var height := 0.0
		if is_instance_valid(b.mesh) and b.mesh.mesh:
			height = b.mesh.mesh.get_aabb().end.y
		var wear: float = WEAR.get(b.id, 0.35 if decor else 0.85)
		var lamp: float = LAMP.get(b.id, minf(1.0, float(ModelsDecor.CATALOGUE[b.id].get("glow", 0.0)) * 0.6) if decor else 0.5)
		var w := b.w()
		var d := b.d()
		for j in range(maxi(b.j - 2, 0), mini(b.j + d + 2, N)):
			for i in range(maxi(b.i - 2, 0), mini(b.i + w + 2, N)):
				var dx := maxi(maxi(b.i - i, i - b.i - w + 1), 0)
				var dy := maxi(maxi(b.j - j, j - b.j - d + 1), 0)
				var k := j * N + i
				var r := maxi(dx, dy)
				if r == 0:
					_wear[k] = maxf(_wear[k], wear)
					_roof[k] = maxf(_roof[k], height)
				elif r == 1 and wear > 0.6:
					_wear[k] = maxf(_wear[k], 0.36 if dx == 0 or dy == 0 else 0.16)
				_lamp[k] += lamp * (LAMP_FALLOFF[r] as float) * (0.7 if dx > 0 and dy > 0 else 1.0)
	if g.repave != null:   # a town being rearranged: its lanes go, and come back, in a wave rather than all at once
		for t: Vector2i in g.repave.lifting:
			lv[t.y * N + t.x] = int(g.repave.lifting[t])
		for t: Vector2i in g.repave.veiled:
			lv[t.y * N + t.x] = 0
	if lv != _levels:
		_levels = lv
		_paint_roads()

func _paint_roads() -> void:
	var path := Image.create(N, N, false, Image.FORMAT_RGBA8)
	path.fill(Color(0, 0, 0, 1))
	# Spread each road level one tile to cover the ragged edge. A road tile
	# always keeps its own level, even beside a higher-level road.
	for k in _levels.size():
		var level := _levels[k]
		if level == 0:
			continue
		var x := k % N
		@warning_ignore("integer_division")
		var y := k / N
		var green := level / 3.0
		path.set_pixel(x, y, Color(1, green, 0, 1))
		for j in range(maxi(y - 1, 0), mini(y + 2, N)):
			for i in range(maxi(x - 1, 0), mini(x + 2, N)):
				if _levels[j * N + i] == 0 and path.get_pixel(i, j).g < green:
					path.set_pixel(i, j, Color(0, green, 0, 1))
	path.resize(N * 2, N * 2, Image.INTERPOLATE_NEAREST)
	path.resize(N * PX, N * PX, Image.INTERPOLATE_CUBIC)
	path_tex.update(path)

func g_tile(i: int, j: int) -> int:
	return (get_parent() as Terrain).tile(i, j)

func _paint_land() -> void:
	var wear := _wear.duplicate()
	# footpaths: the gap between a building and a road, and wherever people have been walking
	for j in N:
		for i in N:
			var k := j * N + i
			if _levels[k] == 0 and wear[k] < 0.4:
				var near_road := (i > 0 and _levels[k - 1] > 0) or (i < N - 1 and _levels[k + 1] > 0) or (j > 0 and _levels[k - N] > 0) or (j < N - 1 and _levels[k + N] > 0)
				var near_home := near_road and ((i > 0 and wear[k - 1] >= 0.7) or (i < N - 1 and wear[k + 1] >= 0.7) or (j > 0 and wear[k - N] >= 0.7) or (j < N - 1 and wear[k + N] >= 0.7))
				var h := smoothstep(0.12, 0.7, _heat[k]) * 0.75
				wear[k] = maxf(wear[k], maxf(h, 0.45 if near_home else 0.0))
			if Gorge.on and g_tile(i, j) == Terrain.GORGE:
				wear[k] = 0.0   # (whoever walks there is on a bridge, high above it)
	var land := Image.create(N, N, false, Image.FORMAT_RGBA8)
	for j in N:
		for i in N:
			var k := j * N + i
			land.set_pixel(i, j, Color(wear[k], minf(_lamp[k], 1.0), _canopy[k] / HEIGHT_RANGE, _roof[k] / HEIGHT_RANGE))
	# A small change in heat may have left every 8-bit pixel unchanged.
	var pixels := land.get_data()
	if pixels == _last_land:
		return
	_last_land = pixels
	land.resize(N * PX, N * PX, Image.INTERPOLATE_CUBIC)
	land_tex.update(land)
