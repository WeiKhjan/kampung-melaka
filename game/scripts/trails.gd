class_name Trails
extends RefCounted
## The paths people wear in the grass where they walk most: from the doors to the well, to the stores, out to the field. Every step
## treads the grass down a little; where nobody walks any more it grows back over a few days. Only what is walked is kept (a cell is a
## quarter of a tile), and it is laid into the map the ground reads anyway (Look, land_map R), so a path costs no drawing at all.
## Show only: nothing in the game asks for it, and it takes no dice. Nobody treads a path on water, in the rice or in a crop.

const PX := 4                       # cells along a tile, as the pixels of Look's maps
const SIDE := Terrain.N * PX
const STEP := 0.02                  # what the way across one cell adds: some fifteen passes a day and the path shows
const FADE := 0.995                 # what is left of it each time Look.WALK_EVERY has passed: half of it is gone in a day and a half
const GONE := 0.004                 # the grass has closed over it
const FULL := 0.56                  # as bare as a path becomes (land_map R): trodden through in the middle, grass still in it
const MOST := 16000                 # cells at most, as a guard (a busy town treads some 5000, most of them hardly)
## Where things grow that nobody walks over.
const CROPS := ["sawah", "kebun", "ladang", "semaian", "bunga", "kolam_teratai"]

var worn := {}                      # cell -> how far it is trodden, 0..1
var fresh := true                   # something has changed since it was laid into the map

func clear() -> void:
	worn.clear()
	fresh = true

## Somebody has come as far as here (tiles), `way` cells from where they were. The step falls on the four cells round it, each by its share.
func tread(at: Vector2, way := 1.0) -> void:
	var q := at * PX - Vector2(0.5, 0.5)
	var x := int(floorf(q.x))
	var y := int(floorf(q.y))
	if x < 0 or y < 0 or x >= SIDE - 1 or y >= SIDE - 1 or worn.size() > MOST:
		return
	var f := q - Vector2(x, y)
	var k := y * SIDE + x
	_add(k, (1.0 - f.x) * (1.0 - f.y), way)
	_add(k + 1, f.x * (1.0 - f.y), way)
	_add(k + SIDE, (1.0 - f.x) * f.y, way)
	_add(k + SIDE + 1, f.x * f.y, way)
	fresh = true

func _add(k: int, share: float, way: float) -> void:
	if share > 0.05:
		worn[k] = minf(float(worn.get(k, 0.0)) + STEP * share * way, 1.0)

## Time passes: the grass comes back.
func fade() -> void:
	for k: int in worn.keys():
		var v := float(worn[k]) * FADE
		if v < GONE:
			worn.erase(k)
		else:
			worn[k] = v
	fresh = true

## Lays the paths into the picture of the ground (RGBA8, SIDE wide): R is never made less; hands it back. `shut`: one byte a tile, 1 where no path may be.
func lay(into: PackedByteArray, shut: PackedByteArray) -> PackedByteArray:
	fresh = false
	for k: int in worn.keys():
		@warning_ignore("integer_division")
		if shut[(k / SIDE / PX) * Terrain.N + (k % SIDE) / PX] > 0:
			worn.erase(k)   # (ground that has been tilled or paved since)
			continue
		var v := float(worn[k])
		if v > 0.06:
			into[k * 4] = maxi(into[k * 4], int(smoothstep(0.06, 0.5, v) * FULL * 255.0))
	return into

## As few letters as it takes: what can be seen, in eight steps, packed (about 2 KB for a town). "" when there is no path worth keeping.
func to_save() -> String:
	var all := PackedByteArray()
	all.resize(SIDE * SIDE)
	var any := false
	for k: int in worn:
		if float(worn[k]) > 0.12:
			all[k] = clampi(int(float(worn[k]) * 8.0 + 0.5), 1, 8)
			any = true
	return Marshalls.raw_to_base64(all.compress(FileAccess.COMPRESSION_DEFLATE)) if any else ""

func load_from(d: Variant) -> void:
	clear()
	if typeof(d) != TYPE_STRING or d == "":   # (a save from before, or one without a path)
		return
	var all := Marshalls.base64_to_raw(d).decompress(SIDE * SIDE, FileAccess.COMPRESSION_DEFLATE)
	if all.size() != SIDE * SIDE:
		return
	for k in all.size():
		if all[k] > 0 and all[k] < 9:
			worn[k] = all[k] / 8.0
