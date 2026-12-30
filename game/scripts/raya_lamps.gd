class_name RayaLamps
extends Node3D
## The lamps on bamboo stakes before the Malay houses in the last nights of Ramadan and on the feasts, and the gateway of
## lamps on the way to the mosque. Two nights before the eve three stand before each house, the night after five, on the
## eve seven and the gateway: one can see from the houses alone how far it is. By day the flames are out; at nightfall
## one catches after the other, house after house, and they burn until dawn. (They used to be part of the decoration of
## a house, seven at once and alight at noon.)
## All stakes of the kampung are one MultiMesh and all flames one mesh. Festival looks in twice a second (keep).

const MALAY := ["melayu"]
const ON := 0.47            # the hour at which the first is lit
const EACH := 0.0017        # and how much later the next one, at every house
const MOST := 7

var f: Festival
var hold := {}              # Game.Bld -> how many burn there: led by a story just now
var gate: Gate
var force := -1             # pictures: so many stakes, whatever the day
var _stakes: MultiMesh
var _flames: Array[MeshInstance3D] = []
var _sig := 0
var _lit_sig := 0
var _of: Array = []         # [Game.Bld, [world places], lit]

## So many stand before a house on an evening so many days before the feast (0: the feast itself).
static func nights(before: int) -> int:
	return [MOST, MOST, 5, 3][before] if before >= 0 and before < 4 else 0

## Where they stand before a house of that size, in the order they are set and lit: from the path outward.
static func place(w: float, d: float, k: int) -> Vector2:
	var t := minf(0.32, (w * 0.5 - 0.28) / 2.0)
	match k:
		0: return Vector2(0.06 + t * 2.0, d + 0.06)
		1: return Vector2(w - 0.06 - t * 2.0, d + 0.06)
		2: return Vector2(w + 0.02, d - 0.5)
		3: return Vector2(0.06 + t, d + 0.06)
		4: return Vector2(w - 0.06 - t, d + 0.06)
		5: return Vector2(0.06, d + 0.06)
	return Vector2(w - 0.06, d + 0.06)

static func of(fest: Festival) -> RayaLamps:
	var n: RayaLamps = fest.get_node_or_null("RayaLamps")
	if n == null:
		n = RayaLamps.new()
		n.name = "RayaLamps"
		n.f = fest
		fest.add_child(n)
	return n

static func _raya_in(fest: Festival, days: int) -> bool:
	return str(fest.on_day(fest.g.day + days).get("id", "")) == "raya"

## How many evenings from today to the feast (0..3), 9 = none near. Lamps are also put up for Haji and Maulid.
static func before(fest: Festival) -> int:
	if Festival.entry(fest._decor_for).get("decor", "") == "raya":
		return 1 if str(fest.tomorrow.get("id", "")) == fest._decor_for else 0
	if fest.g.run != null or fest.forced != "":
		return 9
	for k in [1, 2, 3]:
		if _raya_in(fest, k):
			return k
	return 9

static func keep(fest: Festival) -> void:
	var n: RayaLamps = fest.get_node_or_null("RayaLamps")
	var b := before(fest)
	if n == null and b > 3:
		return
	(n if n != null else of(fest)).look(b)

func look(b: int) -> void:
	var h := f.hour()
	var n := nights(b)
	if force >= 0:
		n = force
	elif f.g.run == null and h < 0.4 and b >= 1 and b <= 3:   # by day those of last evening still stand there
		n = 0 if b == 3 else nights(b + 1)
	_set_up(n)
	var c := 0.0
	if f.g.run != null:
		c = MOST
	elif h < 0.0:
		c = MOST
	elif h >= ON:
		c = (h - ON) / EACH
	var sig := 0
	for k in _of.size():
		var e: Array = _of[k]
		var w := clampf(c - k * 0.8, 0.0, e[1].size())
		if hold.has(e[0]):
			w = clampf(hold[e[0]], 0.0, e[1].size())
		w = floorf(w * 3.0) / 3.0
		e[2] = w
		sig = hash([sig, w])
	if sig != _lit_sig:
		_lit_sig = sig
		_burn()
	_gateway(b, h)

func _set_up(n: int) -> void:
	var list: Array[Game.Bld] = []
	if n > 0:
		for b in f.homes(MALAY).slice(0, 6 if Prefs.low else 12):
			if not f._built_up(b):
				list.append(b)
		if n == MOST and Festival.entry(f._decor_for).get("decor", "") == "raya":
			for id: String in ["balai", "masjid"]:
				var b := f.g.find(id)
				if b != null and not list.has(b):
					list.append(b)
	var sig := n
	for b in list:
		sig = hash([sig, b.uid, b.i, b.j, b.turn])
	if sig == _sig:
		return
	_sig = sig
	_lit_sig = -1
	_of.clear()
	var at := PackedVector3Array()
	for b in list:
		var v := f.of(b)
		var d := 2.05 if b.id == "balai" else v.d
		var own := PackedVector3Array()
		for k in n:
			var q := place(v.w, d, k)
			var p := v.at(q.x, q.y)
			own.append(Vector3(p.x, f.g.terrain.walk_y(p.x, p.y), p.y))
		at.append_array(own)
		_of.append([b, own, 0.0])
	if _stakes == null:
		_stakes = Staged.many(self, ModelsRaya.mesh("stake"), 0)
	_stakes.instance_count = at.size()
	_stakes.visible_instance_count = at.size()
	for k in at.size():
		_stakes.set_instance_transform(k, Transform3D(Basis(Vector3.UP, k * 1.3), at[k]))

## The flames as they are now; one mesh for each height of the ground (the light on it lies at one height).
func _burn() -> void:
	var by := {}
	for e: Array in _of:
		var own: PackedVector3Array = e[1]
		for k in own.size():
			var w := clampf(float(e[2]) - k, 0.0, 1.0)
			if w < 0.05:
				continue
			var y := snappedf(own[k].y, 0.02)
			if not by.has(y):
				by[y] = []
			by[y].append([own[k] + Vector3(0, ModelsRaya.STAKE - 0.012, 0), 0.026 * (0.5 + 0.5 * w), 0.105 * w])
	var n := 0
	for y: float in by:
		if n >= _flames.size():
			_flames.append(Staged.put_mesh(self, null))
		_flames[n].mesh = Staged.flames(by[y], y + 0.012, 0.3)
		_flames[n].visible = true
		n += 1
	for k in range(n, _flames.size()):
		_flames[k].visible = false

## How many burn in the whole kampung (checks).
func burning() -> int:
	var n := 0
	for e: Array in _of:
		n += int(float(e[2]))
	return n

func standing() -> int:
	return _stakes.instance_count if _stakes != null else 0

func at_house(b: Game.Bld) -> PackedVector3Array:
	for e: Array in _of:
		if e[0] == b:
			return e[1]
	return PackedVector3Array()

# ---------- the gateway ----------

class Gate extends Node3D:
	var frame: Node3D
	var row: Staged.Row
	var tilt := -1.0
	func _init() -> void:
		frame = Node3D.new()
		add_child(frame)
		Staged.put_mesh(frame, ModelsRaya.mesh("gateway"))
		row = Staged.Row.new(ModelsRaya.arch_lamps(), ModelsRaya.mesh("cup"), Vector3(0, 0.022, 0))
		row.tall = 0.08
		add_child(row)
	## 0 upright .. 1 lying on the ground, its head toward whoever comes; the lamps are set on it when it stands.
	func raise(t: float) -> void:
		if t != tilt:
			tilt = t
			frame.rotation.x = t * 1.5
			row.visible = t < 0.01

var _spot: Array = []       # [Venue, x, z]

## Before the gate of the mosque, on the path; without a mosque before the yard of the first house.
func spot() -> Array:
	var m := f.g.find("masjid")
	var best: Array = []
	var bs := 1e9
	if m != null:
		var v := f.of(m)
		for z: float in [3.62, 3.9]:
			if f.free_at(v.at(0.6, z)) and f.free_at(v.at(1.8, z)) and f.free_at(v.at(1.2, z + 0.7)):
				bs = RayaNights.veil(f, v.at(1.2, z)) + RayaNights.veil(f, v.at(1.2, z + 0.7))
				best = [v, 1.2, z]
				break
	if bs > 4.0:   # (hidden there: on the way out of a yard)
		for v in f.yards(MALAY):
			var w := 4.0 + RayaNights.veil(f, v.at(1.0, 2.9)) + RayaNights.veil(f, v.at(1.0, 3.6))
			if w < bs:
				bs = w
				best = [v, 1.0, 2.9]
	return best

func _gateway(b: int, h: float) -> void:
	var want := f.g.run == null and f._decor_for == "raya" and ((b == 1 and (h > 0.6 or hold.has("gate"))) or b == 0)
	if not want:
		if gate != null:
			gate.queue_free()
			gate = null
		return
	if gate == null:
		var s := spot()
		if s.is_empty():
			return
		_spot = s
		var v: Festival.Venue = s[0]
		var p := v.at(s[1], s[2])
		gate = Gate.new()
		gate.position = Vector3(p.x, f.g.terrain.walk_y(p.x, p.y), p.y)
		gate.rotation.y = v.rot
		add_child(gate)
	if hold.has("gate"):
		return
	gate.raise(0.0)
	gate.row.set_lit(ModelsRaya.LAMPS if h < 0.0 or h >= 0.6 else clampf((h - ON) / EACH, 0.0, ModelsRaya.LAMPS))
	var t := Vector2i(floori(gate.position.x), floori(gate.position.z))
	gate.visible = not f.g.is_solid(t)
