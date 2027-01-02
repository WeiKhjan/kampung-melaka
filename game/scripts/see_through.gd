class_name SeeThrough
extends RefCounted
## Whatever stands between the camera and the people one watches steps aside for as long as it does: a whole roof with what
## hangs under it, a whole wall, a whole tree, softly out and softly back. Never the floor they stand on, nor furniture, nor
## anything beside or behind them. Whom one watches is Sight's business, what a building is made of SeeParts'; here rays are
## followed from each of them toward the eye, and what they meet is let go.
##   Buildings: worked out here, part by part. Only a building with a part that goes wears the materials for it.
##   Trees: worked out by the graphics chip, a whole tree at a time (diorama_inc.gdshaderinc, see_crown); here only the kinds
##   that have a tree in the way are given the materials for it.
## Whoever wants to know whether somebody can be seen where they stand asks covered().

const OUT := 0.32            # seconds in which a part goes...
const BACK := 0.5            # ...and comes back
const HOLD := 0.45           # so long after it was last in the way
const HOLD_MANY := 0.7       # ...of a company: of each of them two rays are followed at a look, and the other two at the next
const NOT := ["jalan", "sawah", "pelita"]   # (low things)
const PERSON := [Vector2(0, 0.12), Vector2(0, 0.32), Vector2(0, 0.55), Vector2(-0.16, 0.3), Vector2(0.16, 0.3)]
const WORK := [Vector2(0, 0.22), Vector2(0, 0.32), Vector2(0, 0.55), Vector2(-0.16, 0.3), Vector2(0.16, 0.3)]

class Wear:
	var map: SeeParts.Map
	var mats: Array[ShaderMaterial] = []   # solid, leaf, fire, cold, flames
	var gone := PackedFloat32Array()
	var held := PackedFloat32Array()
	var cut := Vector2i.ZERO                  # parts past halfway, for the selection outline
	var kids := {}                          # MeshInstance3D -> [part it hangs on, its own five materials or [], its layers]
	var most := 0.0

var g: Game
var rig: CamRig
var sight: Sight
var worn := {}               # Game.Bld -> Wear
var _t := 0.0
var _turn := 0               # which two
var _read := 0               # so many houses had been read at the last look
var _pool: Array = []        # sets of materials to be used again
var _woods_on := false
var _woods_t := 0.0
var _at_work := false
var _tall := {}              # mesh -> its box
var _ask := {}               # Bld -> its map, for covered()

func _init(game: Game, cam: CamRig, s: Sight) -> void:
	g = game
	rig = cam
	sight = s
	SeeParts.kept = _kept

func _kept(mesh: ArrayMesh) -> Array:
	var out: Array = []
	for b: Game.Bld in g.blds:
		if b.mesh != null and is_instance_valid(b.mesh) and b.mesh.mesh == mesh:
			for k in mesh.get_surface_count():
				if b.mesh.get_surface_override_material(k) != null:
					out.append([b.mesh, k, b.mesh.get_surface_override_material(k)])
	return out

## Every frame, from Walk, in the player's own seconds.
func frame(dt: float, selected: Game.Bld = null) -> void:
	var budget := 1.5
	if sight.on or not sight.coming().is_empty():
		budget = clampf(dt * 200.0, 4.0, 12.0)   # a fifth of the frame for somebody being followed
	elif _at_work:
		budget = clampf(dt * 150.0, 1.5, 4.0)
	SeeParts.work(budget)
	_t -= dt
	if _t <= 0.0 or _read != SeeParts.read:   # (one has just been read: what of it is in the way goes now, not at the next look)
		_read = SeeParts.read
		_t = 0.1 if not sight.event else 0.2
		_look(selected)
	for b: Game.Bld in worn.keys():
		_ease(b, dt)
	_trees(dt)

# ---------- buildings ----------

static func solid_thing(b: Game.Bld) -> bool:
	return not b.id in NOT and b.mesh != null and is_instance_valid(b.mesh) and b.mesh.mesh is ArrayMesh and b.node != null and is_instance_valid(b.node)

func map_of(b: Game.Bld) -> SeeParts.Map:
	return SeeParts.of(b.mesh.mesh, _posts.bind(b))

## Where people stand and sit in a building: [x, z, how high].
func _posts(b: Game.Bld) -> Array:
	var out: Array = []
	for q: Array in g.agents._spots(b):
		if float(q[2]) > 0.02:
			out.append([q[0], q[1], q[2]])
	var own := "%s@%d/" % [b.id, b.lvl]
	for key: String in LifeSpots.AT:
		if key.begins_with(own):
			var v: Vector3 = LifeSpots.AT[key]
			if v.y > 0.02:
				out.append([v.x, v.z, v.y])
	for slot in maxi(b.slots, 1):
		for beat: Life.Beat in Life.work(b.id, b.lvl, slot):
			if not beat.here and beat.y > 0.02:
				out.append([beat.x, beat.z, beat.y])
	return out

const FEW := [[Vector2(0, 0.36), Vector2(0, 0.52)], [Vector2(-0.1, 0.45), Vector2(0.1, 0.45)]]   # (the same four that in_front asks about)

## Rays from a person at `p` (on the ground, y their feet) toward the eye: what they meet of this building (SeeParts.hit).
func _rays(b: Game.Bld, m: SeeParts.Map, p: Vector3, d: Vector3, side: Vector3, few: bool, working := false, hands: Array = []) -> int:
	var inv := b.mesh.global_transform.affine_inverse()
	var dl := inv.basis * d
	var out := 0
	var twice := 0
	for q: Vector2 in (WORK if working else (FEW[_turn] if few else PERSON)):
		var hit := SeeParts.hit(m, inv * (p + side * q.x + Vector3(0, q.y, 0)), dl)
		twice |= out & hit
		out |= hit
	if not working:
		return out
	# A grazing hit on a sleeve shouldn't take off the whole roof. A neighbour hiding a hand should.
	# Only check the hands against neighbours so the tools in use can stay in front of them.
	for hand: Vector3 in hands:
		twice |= SeeParts.hit(m, inv * hand, dl)
	return twice

func _way() -> Vector3:
	var d := rig.dir()
	return d / Vector2(d.x, d.z).length()

## May this building stand before somebody at p at all?
static func near(b: Game.Bld, p: Vector2, y: float, d: Vector3) -> bool:
	var bx := b.mesh.mesh.get_aabb()   # eaves and palm fronds reach out over the neighbours
	var out := maxf(maxf(-bx.position.x, bx.end.x - b.w()), maxf(-bx.position.z, bx.end.z - b.d())) if absf(sin(b.rot)) < 0.1 else 0.3
	return Walk._hides(Rect2(b.i, b.j, b.w(), b.d()).grow(clampf(out, 0.0, 1.5)), bx.end.y + 0.3, p, y, Vector2(d.x, d.z), d.y, 0.2)

func _look(selected: Game.Bld = null) -> void:
	var eyes := sight.eyes if sight.on else sight.workplace(g, rig, selected)
	_at_work = not sight.on and not eyes.is_empty()
	if not sight.on:
		if _ahead(sight.coming()):
			return
		_beforehand()
	if eyes.is_empty():
		return
	var d := _way()
	var side := Vector3(-d.z, 0, d.x)
	var mid := Vector2(sight.at.x, sight.at.z) if sight.on else Vector2(eyes[0][0])
	var reach := 9.0 + (sight.wide if sight.on else 3.0)
	var few := sight.on and eyes.size() > 3
	_turn = 1 - _turn
	for b in g.blds:
		if b == sight.keep or Vector2(b.i + b.w() * 0.5, b.j + b.d() * 0.5).distance_to(mid) > reach or not solid_thing(b):
			continue
		var m: SeeParts.Map = null
		var all := 0
		for e: Array in eyes:
			var p: Vector2 = e[0]
			if not near(b, p, e[1], d):
				continue
			if m == null:
				m = map_of(b)
				if not m.ready:
					SeeParts.first(m)
					break
			var hands: Array = e[2] if _at_work and b != sight.shop else []
			all |= _rays(b, m, Vector3(p.x, e[1], p.y), d, side, few, _at_work, hands)
		if all > 1 and m.ready:
			var x: Wear = worn.get(b)
			if x == null or x.map != m:
				if x != null:
					_undress(b)
				x = _dress(b, m)
			for k in range(1, m.n):
				if all & (1 << k):
					x.held[k] = HOLD_MANY if few else HOLD

## With nobody to follow (the player may be looking into a workplace): what is likely to be asked for next, one house at a time
## and only when nothing else is waiting to be read.
func _beforehand() -> void:
	if not SeeParts.idle():
		return
	var hall := g.find("balai")   # (most feasts and weddings are held there, and it takes longest to read: beforehand, wherever one looks)
	if hall != null and solid_thing(hall) and not SeeParts.known(hall.mesh.mesh):
		map_of(hall)
	elif rig.zoom < 10.0:   # the houses in the picture are read before anybody asks for them
		for b in g.blds:
			if Vector2(b.i + b.w() * 0.5, b.j + b.d() * 0.5).distance_to(Vector2(rig.target.x, rig.target.z)) < 6.0 and solid_thing(b) and not SeeParts.known(b.mesh.mesh):
				map_of(b)
				break

## The camera is on its way to these people: the next house that will stand before one of them is read now. (The big hall takes a
## second and more, and whoever stood behind it at a wedding was hidden for as long after the camera had come.)
func _ahead(who: Array) -> bool:
	if who.is_empty():
		return false
	var d := EventCam._dir(CamRig.CLOSE, rig.heading())
	d /= Vector2(d.x, d.z).length()
	for b in g.blds:
		if not solid_thing(b) or (SeeParts.known(b.mesh.mesh) and map_of(b).ready):
			continue
		for e: Array in who:
			if near(b, e[0], e[1], d):
				SeeParts.first(map_of(b))
				return true
	return false

func _four() -> Array:
	if not _pool.is_empty():
		return _pool.pop_back()
	var mats: Array[ShaderMaterial] = []
	for k in 4:
		var m := ShaderMaterial.new()
		m.shader = MB.mat_leaf_see.shader if k == 1 else MB.mat_solid_see.shader
		if k == 3:
			m.set_shader_parameter("fire_on", 0.0)
		mats.append(m)
	mats.append(Flames.see())
	return mats

func _fresh() -> Array[ShaderMaterial]:
	var mats: Array[ShaderMaterial] = []
	mats.assign(_four())
	for m in mats:
		g.terrain.look.bind(m)
	return mats

func _dress(b: Game.Bld, m: SeeParts.Map) -> Wear:
	var x := Wear.new()
	x.map = m
	x.gone.resize(64)
	x.held.resize(64)
	x.mats = _fresh()
	worn[b] = x
	_clothe(b, x)
	return x

## Which of the five a surface takes (-1: it is not one of ours).
static func _which(m: Material, cold: bool) -> int:
	return 0 if m == MB.mat_solid else (1 if m == MB.mat_leaf else ((3 if cold else 2) if m == MB.mat_fire else (4 if m == Flames.lit() else -1)))

## What lies over the fire of a cold hearth (Fx._fire).
static func _put_out(m: Material) -> Material:
	return MB.mat_cold if m == MB.mat_fire else (Flames.cold() if m == Flames.lit() else null)

static func _lay(mi: MeshInstance3D, mats: Array[ShaderMaterial], cold: bool) -> void:
	mats[4].set_shader_parameter("heat", 0.0 if cold else 1.0)
	for k in mi.mesh.get_surface_count():
		var w := _which(mi.mesh.surface_get_material(k), cold)
		if w >= 0 and mi.get_surface_override_material(k) != mats[w]:
			mi.set_surface_override_material(k, mats[w])

## Puts the materials on, and finds what else hangs on the building (goods, a door, a flag). Looked at again and again: things come and go.
func _clothe(b: Game.Bld, x: Wear) -> void:
	var cold := b.idle_reason in Fx.COLD
	_lay(b.mesh, x.mats, cold)
	var inv := b.mesh.global_transform.affine_inverse()
	for mi: MeshInstance3D in b.node.find_children("*", "MeshInstance3D", true, false):
		if mi == b.mesh or mi.mesh == null or (mi.get_parent() == b.mesh and mi.mesh == b.mesh.mesh):   # Outline's twin
			continue
		if not x.kids.has(mi):
			var part := 0
			if b.node.has_meta("smoke") and mi == b.node.get_meta("smoke"):   # (it seeps out of a roof: it goes with that)
				for e: Array in b.mesh.mesh.get_meta(&"smoke", []):
					part = maxi(part, SeeParts.part_at(x.map, e[0], 0.12))
			elif mi.name == &"Smoke" or mi.mesh.get_aabb().size.y > 0.02:   # (not a shadow on the ground)
				part = SeeParts.part_at(x.map, inv * (mi.global_transform * mi.mesh.get_aabb().get_center()), 0.04)
			x.kids[mi] = [part, [], mi.layers]
			x.gone[0] = 0.0   # (and is told too)
		var kid: Array = x.kids[mi]
		if kid[0] > 0:
			var ours := false
			for k in mi.mesh.get_surface_count():
				ours = ours or _which(mi.mesh.surface_get_material(k), cold) >= 0
			if ours and mi.material_override == null:
				if (kid[1] as Array).is_empty():
					kid[1] = _fresh()
				_lay(mi, kid[1], cold)

func _ease(b: Game.Bld, dt: float) -> void:
	var x: Wear = worn[b]
	if not g.blds.has(b) or not solid_thing(b) or b.mesh.mesh != x.map.mesh or b == sight.keep:
		_undress(b)
		return
	var changed := false
	x.most = 0.0
	for k in range(1, x.map.n):
		x.held[k] -= dt
		var to := 1.0 if x.held[k] > 0.0 else 0.0
		if x.gone[k] != to:
			x.gone[k] = move_toward(x.gone[k], to, dt / (OUT if to > 0.0 else BACK))
			changed = true
		x.most = maxf(x.most, maxf(x.gone[k], to))
	if x.most <= 0.0:
		_undress(b)
		return
	if _t == 0.1 or _t == 0.2:   # (just looked)
		_clothe(b, x)
	if not changed and x.gone[0] == 1.0:
		return
	var out := PackedFloat32Array()
	out.resize(64)
	x.cut = Vector2i.ZERO
	for k in range(1, x.map.n):
		out[k] = smoothstep(0.0, 1.0, x.gone[k])
		if out[k] > 0.5:
			x.cut[k >> 5] |= 1 << (k & 31)
	x.gone[0] = 1.0   # (told once)
	for m in x.mats:
		m.set_shader_parameter("see_fade", out)
	for mi: Variant in x.kids.keys():
		if not is_instance_valid(mi):
			x.kids.erase(mi)
			continue
		var kid: Array = x.kids[mi]
		if kid[0] == 0:
			continue
		if mi.get_parent() is TavernSign:
			mi.get_parent().lettering(1.0 - out[kid[0]])
		if (kid[1] as Array).is_empty():
			(mi as MeshInstance3D).layers = 0 if out[kid[0]] > 0.5 else kid[2]
		else:
			var one := PackedFloat32Array()
			one.resize(64)
			one[0] = out[kid[0]]
			for m: ShaderMaterial in kid[1]:
				m.set_shader_parameter("see_fade", one)

func _undress(b: Game.Bld) -> void:
	var x: Wear = worn[b]
	worn.erase(b)
	var cold := b.idle_reason in Fx.COLD
	var all := x.kids.duplicate()
	if b.mesh != null and is_instance_valid(b.mesh):
		all[b.mesh] = [0, x.mats, 0]
	for mi: Variant in all:
		if not is_instance_valid(mi) or (mi as MeshInstance3D).mesh == null:
			continue
		var kid: Array = all[mi]
		if mi.get_parent() is TavernSign:
			mi.get_parent().lettering(1.0)
		if kid[2] != 0:
			(mi as MeshInstance3D).layers = kid[2]
		for k in (mi as MeshInstance3D).mesh.get_surface_count():
			if (mi as MeshInstance3D).get_surface_override_material(k) in kid[1]:
				(mi as MeshInstance3D).set_surface_override_material(k, _put_out((mi as MeshInstance3D).mesh.surface_get_material(k)) if cold else null)
	for mi: Variant in all:
		if not (all[mi][1] as Array).is_empty() and _pool.size() < 12:
			_pool.append(all[mi][1])

## How far this part of a building has gone (0..1).
func gone(b: Game.Bld, part: int) -> float:
	var x: Wear = worn.get(b)
	return x.gone[part] if x != null and part > 0 else 0.0

# ---------- trees ----------

func _box(m: Mesh) -> AABB:
	if not _tall.has(m):
		_tall[m] = m.get_aabb()
	return _tall[m]

## Do the plants of this tile stand as they were made (nothing built there, nothing felled)?
func _grown(i: int, j: int) -> bool:
	return not g.occ.has(Vector2i(i, j)) and not g.terrain.is_cleared(i, j)

## The tiles that can stand between this one and the eye (six to each side, as the view usually lies), and so many around them.
func _before(c: Vector2i, dir: Vector2, more: int) -> Rect2i:
	var far := Vector2i((dir.normalized() * 8.5).round())
	return Rect2i(c, Vector2i.ONE).expand(c + far).grow(more).intersection(Rect2i(0, 0, Terrain.N, Terrain.N))

func _trees(dt: float) -> void:
	_woods_t -= dt
	if _woods_t > 0.0:
		return
	_woods_t = 0.2
	var on := sight.on or sight.woods
	if not on and (not _woods_on or sight.r > 0.0 or sight.woods_r > 0.0):   # (they are back before the woods change)
		return
	_woods_on = on
	var want := {}
	if on:
		var d := _way()
		var dir := Vector2(d.x, d.z)
		var side := Vector2(-dir.y, dir.x)
		var p := sight.wood_at if sight.on else sight.woods_at
		var wide := maxf(sight.wide + 1.4, sight.wood_r) if sight.on else sight.woods_r + 1.0
		var mid := Vector2(p.x, p.z)
		var c := Vector2i(mid.floor())
		var q := _before(c, dir, 3 + ceili(wide - 1.4))
		if sight.on and sight._back > 0.0:
			q = q.merge(_before(Vector2i(Vector2(sight.at.x, sight.at.z).floor()), dir, 3 + ceili(wide - 1.4)))
		for j in range(q.position.y, q.end.y):
			for i in range(q.position.x, q.end.x):
				var key := j * Terrain.N + i
				if not g.terrain.tufts.has(key) or not _grown(i, j):
					continue
				for e: Array in g.terrain.tufts[key]:
					var mm: MultiMesh = e[0]
					if want.has(mm) or mm.mesh == null:
						continue
					var xf: Transform3D = e[2]
					var bx := _box(mm.mesh)
					var sc := xf.basis.get_scale()
					var h := bx.end.y * sc.y + xf.origin.y
					var r := maxf(bx.size.x, bx.size.z) * 0.6 * sc.x
					var v := Vector2(xf.origin.x, xf.origin.z) - mid
					var s := v.dot(dir)
					if h > 0.4 and s > -r - 0.4 and absf(v.dot(side)) < r + wide and (s - r - wide) * d.y < h - p.y + 1.0 + 0.35 * wide:
						want[mm] = true
	g.terrain.open_woods(want)

# ---------- can they be seen? ----------

## Does something that is there now stand before a person at p (their feet)? Their face counts, not their feet.
func covered(p: Vector3) -> bool:
	return in_front(p) != ""

## What it is, in a word for a log ("": nothing).
func in_front(p: Vector3) -> String:
	var d := _way()
	var side := Vector3(-d.z, 0, d.x)
	var q := Vector2(p.x, p.z)
	for b in g.blds:
		if Vector2(b.i + b.w() * 0.5, b.j + b.d() * 0.5).distance_to(q) > 8.0 or not solid_thing(b) or not near(b, q, p.y, d):
			continue
		var m := map_of(b)
		if not m.ready:
			continue
		var x: Wear = worn.get(b)
		var behind := 0
		for h: Vector3 in [Vector3(0, 0.36, 0), Vector3(0, 0.52, 0), side * 0.1 + Vector3(0, 0.45, 0), side * -0.1 + Vector3(0, 0.45, 0)]:
			var inv := b.mesh.global_transform.affine_inverse()
			var bits := SeeParts.hit(m, inv * (p + h), inv.basis * d)
			for k in range(1, m.n):
				if bits & (1 << k) and (x == null or x.held[k] <= 0.0):
					behind += 1
					break
		if behind >= 3:
			return "%s at %d,%d" % [b.id, b.i, b.j]
	return _in_leaves(q, p.y + 0.45, d)

## Is the way from there to the eye barred by the crown of a wild tree?
func _in_leaves(q: Vector2, y: float, d: Vector3) -> String:
	var dir := Vector2(d.x, d.z)
	var side := Vector2(-dir.y, dir.x)
	var c := Vector2i(q.floor())
	var near_ := _before(c, dir, 1)
	for j in range(near_.position.y, near_.end.y):
		for i in range(near_.position.x, near_.end.x):
			var off := Vector2(i + 0.5, j + 0.5) - q
			if absf(off.dot(side)) > 2.2 or not g.terrain.tufts.has(j * Terrain.N + i) or not _grown(i, j):
				continue
			for e: Array in g.terrain.tufts[j * Terrain.N + i]:
				if (e[0] as MultiMesh).mesh == null:
					continue
				var xf: Transform3D = e[2]
				var bx := _box((e[0] as MultiMesh).mesh)
				var sc := xf.basis.get_scale()
				var top := bx.end.y * sc.y + xf.origin.y
				if top < 0.9:
					continue
				var r := maxf(bx.size.x, bx.size.z) * 0.36 * sc.x
				var v := Vector2(xf.origin.x, xf.origin.z) - q
				var s := v.dot(dir)
				var at := y + s * d.y
				if s > 0.2 and absf(v.dot(side)) < r and at < top - 0.05 and at > xf.origin.y + (top - xf.origin.y) * 0.45:
					var told: Variant = _told(e[0]) if sight.on else null
					if told is Vector4 and (at < xf.origin.y + (told as Vector4).y * xf.basis.y.length() or _aside(told, xf, _foot(e[0]))):
						continue   # (under its crown, or it has stepped aside)
					return "a tree at %.1f,%.1f" % [xf.origin.x, xf.origin.z]
	return ""

## What the graphics chip is told of this tree, if it wears what lets it go (Terrain.see_mesh): null, or its see_crown.
static func _told(mm: MultiMesh) -> Variant:
	var mat := mm.mesh.surface_get_material(0) as ShaderMaterial
	return mat.get_shader_parameter("see_crown") if mat != null else null

static func _foot(mm: MultiMesh) -> float:
	var v: Variant = (mm.mesh.surface_get_material(0) as ShaderMaterial).get_shader_parameter("see_trunk")
	return v if v is float else 0.0

## Has this tree stepped aside? Reckoned as the graphics chip does it (see_way.gdshaderinc, crown_gone): the two must agree.
func _aside(crown: Vector4, xf: Transform3D, foot := 0.0) -> bool:
	if not sight.on or sight.wood_r <= 0.02:
		return false
	var size := xf.basis.y.length()
	var wide := crown.x * size
	var low := crown.y * size
	var top := crown.z * size
	var d := rig.dir()
	var flat := Vector2(d.x, d.z)
	var rise := d.y / flat.length()
	var way := flat.normalized()
	var to := xf.origin - sight.wood_at
	var s := to.x * way.x + to.z * way.y
	var side := absf(to.x * way.y - to.z * way.x)
	var clear := sight.wood_r * lerpf(0.25, 0.8, smoothstep(0.5, 1.2, top))
	var high := 0.35 + 0.35 * clear
	var in_way := minf(minf(clear + wide - side, s + wide - 0.25), minf(to.y + top + high - maxf(0.0, s - wide) * rise, high + (s + wide) * rise - to.y - low))
	var trunk := minf(minf(maxf(0.62, 0.56 + foot * size) - side, s - 0.15 + maxf(0.0, foot * size - 0.2)), to.y + low + 0.5 - s * rise)
	return smoothstep(0.0, 0.3, maxf(in_way, trunk)) * smoothstep(0.02, 0.5, sight.wood_r) > 0.5
