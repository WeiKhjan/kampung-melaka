class_name SeeParts
extends RefCounted
## What a building is made of, for the eye: which parts of it may fade when they stand between the camera and somebody one
## watches (SeeThrough), and which never. Read off the model, for any building at any level, without a word of extra data:
##   0        never: floors, decks, steps, platforms, furniture, whatever is lower than the waist of those who stand there, and
##            thin posts that carry nothing
##   1, 2 ..  a whole roof with the beams, lamps and flames under it and the posts it rests on; a whole wall with its shutters;
##            a tree
## The number of the part goes into the mesh itself (CUSTOM0, one byte a corner), so that the shader can let a part go as a
## whole (diorama_inc.gdshaderinc). Beside it a small map is kept: which part stands over each spot, from what height to what
## height. Rays of sight are followed through that map (hit).
## Worked out a little at a time, the first time somebody is watched near such a building. Nothing of the kampung hangs on it.

const CELL := 0.1
const MOST := 63            # so many parts at most: one bit each in a number, and bit 0 for what never fades
const WAIST := 0.36         # what reaches no higher than this above a floor is furniture
const HEAD := 0.42          # what begins higher than this above a floor is overhead
const THIN := 0.15          # a post
const STEP := 0.07          # along a ray

class Map:
	var mesh: ArrayMesh
	var at := Vector2.ZERO            # the corner of the map, from the corner of the plot
	var w := 0
	var h := 0
	var top := 0.0
	var n := 1                        # parts, with 0
	var up := PackedByteArray()       # which part is overhead at a spot, and from where to where
	var up_lo := PackedFloat32Array()
	var up_hi := PackedFloat32Array()
	var wall := PackedByteArray()     # the same for what stands upright
	var wall_lo := PackedFloat32Array()
	var wall_hi := PackedFloat32Array()
	var base := PackedFloat32Array()  # how high what never fades stands there
	var floor_ := PackedFloat32Array()   # how high one stands there
	var ready := false
	# while it is being read
	var _surf := 0
	var _tri := 0
	var _stage := 0
	var _posts: Array = []
	var _v: Array = []                # corners, indices, part of each corner: a surface each
	var _ix: Array = []
	var _of: Array = []
	var _lo := PackedVector3Array()   # the pieces the model was put together from (a box, a post): their extents...
	var _hi := PackedVector3Array()
	var _kind := PackedByteArray()    # ...0 solid, 1 leaf, 2 fire...
	var _part := PackedByteArray()    # ...and the part each belongs to
	var _over := PackedByteArray()    # part -> 1: overhead
	var _role := PackedByteArray()
	var _up := PackedInt32Array()     # piece -> a piece it belongs to
	var _own := {}
	var _near := {}                   # spot -> the walls about it
	var _stand := {}                  # spot -> the post on it
	var _step := 0
	var _k := 0
	var _custom: Array = []
	var _seen := {}
	var _last := -1

	func cell(x: float, z: float) -> int:
		var i := floori((x - at.x) / CELL)
		var j := floori((z - at.y) / CELL)
		return j * w + i if i >= 0 and j >= 0 and i < w and j < h else -1

static var _all := {}       # mesh -> Map
static var _busy: Array[Map] = []
static var read := 0        # so many have been read to the end

## The map of this model, ready or not; `posts`: where people stand and sit in it ([x, z, how high]).
static func of(mesh: ArrayMesh, posts: Callable) -> Map:
	if _all.has(mesh):
		return _all[mesh]
	var m := Map.new()
	m.mesh = mesh
	m._posts = posts.call()
	var box := mesh.get_aabb()
	m.at = Vector2(floorf(box.position.x / CELL) - 1.0, floorf(box.position.z / CELL) - 1.0) * CELL
	m.w = mini(ceili(box.size.x / CELL) + 3, 200)
	m.h = mini(ceili(box.size.z / CELL) + 3, 200)
	m.top = box.end.y
	_all[mesh] = m
	_busy.append(m)
	return m

## Reads on for about so many milliseconds.
static func work(ms := 2.5) -> void:
	if _busy.is_empty():
		return
	var until := Time.get_ticks_usec() + int(ms * 1000.0)
	while not _busy.is_empty():
		var m := _busy[0]
		match m._stage:
			0: _split(m)
			1: _sort(m)
			2: _draw(m)
			3: _write(m)
		if m.ready:
			_busy.remove_at(0)
			read += 1
		if Time.get_ticks_usec() >= until:
			return

## This one before the others.
static func first(m: Map) -> void:
	if _busy[0] != m:
		_busy.erase(m)
		_busy.push_front(m)

static func idle() -> bool:
	return _busy.is_empty()

static func known(mesh: Mesh) -> bool:
	return _all.has(mesh)

## All of it at once (checks).
static func finish(m: Map) -> void:
	while not m.ready:
		work(50.0)

# ---------- the pieces ----------

## The corners of a piece lie one after the other in the mesh, and its faces share their places: that tells the pieces apart.
static func _split(m: Map) -> void:
	if m._surf >= m.mesh.get_surface_count():
		m._stage = 1
		m._surf = 0
		m._tri = 0
		m._seen = {}
		return
	if m._v.size() <= m._surf:
		var arr := m.mesh.surface_get_arrays(m._surf)
		m._v.append(arr[Mesh.ARRAY_VERTEX])
		m._ix.append(arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range((arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())))
		var of_ := PackedInt32Array()
		of_.resize((m._v[-1] as PackedVector3Array).size())
		m._of.append(of_)
		m._tri = 0
		m._last = -1
		m._seen = {}
		return
	var v: PackedVector3Array = m._v[m._surf]
	var ix: PackedInt32Array = m._ix[m._surf]
	var parts: PackedInt32Array = m._of[m._surf]
	var mat := m.mesh.surface_get_material(m._surf)
	var kind := 1 if mat == MB.mat_leaf else (2 if mat == MB.mat_fire else (3 if Flames.is_fire(mat) else 0))   # (3: a flame, whose corners all lie at its foot)
	var end := mini(m._tri + 1500, ix.size())
	var last := m._last
	var seen := m._seen
	for t in range(m._tri, end, 3):
		var most := maxi(ix[t], maxi(ix[t + 1], ix[t + 2]))
		if most <= last:
			continue
		if mini(ix[t], mini(ix[t + 1], ix[t + 2])) > last:   # a new face: of the same piece?
			if not (seen.has(Vector3i((v[ix[t]] * 400.0).round())) or seen.has(Vector3i((v[ix[t + 1]] * 400.0).round())) or seen.has(Vector3i((v[ix[t + 2]] * 400.0).round()))):
				seen = {}
				m._lo.append(v[most])
				m._hi.append(v[most])
				m._kind.append(kind)
		var p := m._lo.size() - 1
		var lo := m._lo[p]
		var hi := m._hi[p]
		for k in range(last + 1, most + 1):
			var q := v[k]
			lo = lo.min(q)
			hi = hi.max(q)
			parts[k] = p
			seen[Vector3i((q * 400.0).round())] = true
		m._lo[p] = lo
		m._hi[p] = hi
		last = most
	m._of[m._surf] = parts
	m._last = last
	m._seen = seen
	m._tri = end
	if end >= ix.size():
		m._surf += 1

static func _root(up: PackedInt32Array, k: int) -> int:
	while up[k] != k:
		up[k] = up[up[k]]
		k = up[k]
	return k

## The spots a piece lies over, seen from above (inside a wide one every third will do), grown by `by`.
static func _spots(m: Map, k: int, by := 0.0) -> PackedInt32Array:
	var out := PackedInt32Array()
	var i0 := maxi(floori((m._lo[k].x - by - m.at.x) / CELL), 0)
	var i1 := mini(floori((m._hi[k].x + by - m.at.x) / CELL), m.w - 1)
	var j0 := maxi(floori((m._lo[k].z - by - m.at.y) / CELL), 0)
	var j1 := mini(floori((m._hi[k].z + by - m.at.y) / CELL), m.h - 1)
	for j in range(j0, j1 + 1):
		for i in range(i0, i1 + 1):
			if i > i0 and i < i1 and j > j0 and j < j1 and (i + j) % 3 != 0:
				continue
			out.append(j * m.w + i)
	return out

## Pieces whose plans lie over the same spots belong together.
static func _join(m: Map, k: int, own: Dictionary) -> void:
	for c in _spots(m, k, 0.12 if m._kind[k] == 3 else 0.0):
		if own.has(c):
			var a := _root(m._up, own[c])
			var b := _root(m._up, k)
			if a != b:
				m._up[b] = a
		else:
			own[c] = k

## Which part each piece belongs to: step by step, a few pieces at a time.
static func _sort(m: Map) -> void:
	var n := m._lo.size()
	var end := mini(m._k + 60, n)
	match m._step:
		0:
			var cells := m.w * m.h
			m.up.resize(cells)
			m.wall.resize(cells)
			for name_: String in ["up_lo", "up_hi", "wall_lo", "wall_hi", "base", "floor_"]:
				var a := PackedFloat32Array()
				a.resize(cells)
				m.set(name_, a)
			m._part.resize(n)
			m._role.resize(n)
			m._up = PackedInt32Array(range(n))
			for p: Array in m._posts:
				for j in range(-4, 5):
					for i in range(-4, 5):
						var c := m.cell(float(p[0]) + i * CELL, float(p[1]) + j * CELL)
						if c >= 0:
							m.floor_[c] = maxf(m.floor_[c], float(p[2]))
			end = n
		1:   # where one stands: wide flat things not far from the ground (and wherever somebody has a place)
			for k in range(m._k, end):
				var lo := m._lo[k]
				var hi := m._hi[k]
				if m._kind[k] != 0 or hi.x - lo.x < 0.35 or hi.z - lo.z < 0.35 or hi.y > (0.9 if lo.y < 0.06 else 0.5):
					continue
				for j in range(maxi(floori((lo.z - m.at.y) / CELL), 0), mini(floori((hi.z - m.at.y) / CELL) + 1, m.h)):
					for i in range(maxi(floori((lo.x - m.at.x) / CELL), 0), mini(floori((hi.x - m.at.x) / CELL) + 1, m.w)):
						m.floor_[j * m.w + i] = maxf(m.floor_[j * m.w + i], hi.y)
		2:
			for k in range(m._k, end):
				m._role[k] = _what(m, k)
				if m._role[k] == POST:
					for c in _spots(m, k, 0.03):
						m._stand[c] = k
				elif m._role[k] == HOST:
					for c in _spots(m, k, 0.05):
						if not m._near.has(c):
							m._near[c] = PackedInt32Array()
						m._near[c].append(k)
		3:   # the bowl on a pole and the flame in it stay with the pole
			for k in range(m._k, end):
				var size := m._hi[k] - m._lo[k]
				if m._role[k] == OVER and maxf(size.x, size.z) <= 0.3:
					for c in _spots(m, k):
						var p: int = m._stand.get(c, -1)
						if p >= 0 and m._hi[p].y >= m._lo[k].y - 0.06 and (m._kind[k] == 3 or m._hi[p].y <= m._hi[k].y + 0.02):
							m._role[k] = POST
							m._up[k] = _root(m._up, p)
							m._stand[c] = k
							break
		4:
			for k in range(m._k, end):
				if m._role[k] == OVER:
					_join(m, k, m._own)
			if end >= n:   # the posts that carry a roof go with it
				for k in n:
					if m._role[k] != POST or m._hi[k].y - m._lo[k].y < 0.3:
						continue
					for c in _spots(m, k):
						var r: int = m._own.get(c, -1)
						if r >= 0 and m._lo[r].y < m._hi[k].y + 0.15 and m._hi[r].y > m._hi[k].y - 0.1:
							m._up[_root(m._up, k)] = _root(m._up, r)
							break
		5:   # a wall: what stands in one plane and touches
			for q in range(m._k, end):
				if m._role[q] != HOST:
					continue
				var qx := m._hi[q].x - m._lo[q].x < m._hi[q].z - m._lo[q].z
				var met := {}
				for c in _spots(m, q, 0.05):
					for p in (m._near.get(c, NONE) as PackedInt32Array):
						if p >= q or met.has(p):
							continue
						met[p] = true
						if qx == (m._hi[p].x - m._lo[p].x < m._hi[p].z - m._lo[p].z) and absf((m._lo[p] + m._hi[p] - m._lo[q] - m._hi[q])[0 if qx else 2]) * 0.5 < 0.1 and _touch(m, p, q, 0.1):
							m._up[_root(m._up, q)] = _root(m._up, p)
			if end >= n:
				m._own = {}
		6:   # what hangs on a wall goes with it; what is left makes parts of its own
			for k in range(m._k, end):
				if m._role[k] != OTHER:
					continue
				var to := -1
				if m._kind[k] != 1:
					for c in _spots(m, k):
						for p in (m._near.get(c, NONE) as PackedInt32Array):
							if _touch(m, p, k, 0.04):
								to = p
								break
						if to >= 0:
							break
				if to < 0:   # (what hangs on a post, a shield or a cloth, goes with the post)
					for c in _spots(m, k):
						var p: int = m._stand.get(c, -1)
						if p >= 0 and _touch(m, p, k, 0.03) and m._lo[k].y > m._lo[p].y + 0.12:
							to = p
							break
				if to >= 0:
					m._up[_root(m._up, k)] = _root(m._up, to)
				else:
					_join(m, k, m._own)
		7:
			_number(m)
			end = n
	m._k = end
	if end >= n:
		m._k = 0
		m._step += 1
		if m._step > 7:
			m._stage = 2
			m._own = {}
			m._near = {}
			m._stand = {}

static var NONE := PackedInt32Array()
enum { NEVER, OVER, HOST, OTHER, POST }

static func _what(m: Map, k: int) -> int:
	var lo := m._lo[k]
	var hi := m._hi[k]
	var mid := (lo + hi) * 0.5
	var here := 0.0
	var most := 0.0
	var first := true
	for q: Vector2 in [Vector2(mid.x, mid.z), Vector2(lo.x, mid.z), Vector2(hi.x, mid.z), Vector2(mid.x, lo.z), Vector2(mid.x, hi.z)]:
		var c := m.cell(q.x, q.y)
		var f := m.floor_[c] if c >= 0 else 0.0
		if first:
			here = f
			first = false
		most = maxf(most, f)
	if hi.y <= most + WAIST:
		return NEVER
	if lo.y >= minf(here + HEAD, 1.2) and not (here > 0.9 and lo.y < here + HEAD):
		return OVER
	if m._kind[k] == 2:
		return NEVER   # (a fire on the ground)
	if m._kind[k] == 0 and maxf(hi.x - lo.x, hi.z - lo.z) >= 0.4 and hi.y - lo.y >= 0.25:
		return HOST
	if hi.x - lo.x <= THIN and hi.z - lo.z <= THIN and lo.y < here + 0.06 and hi.y - lo.y > 0.4:
		return POST
	return OTHER

## Numbers for the parts. A small thing by itself overhead (a lamp, the knob of a pole) hides nobody.
static func _number(m: Map) -> void:
	var box := {}
	for k in m._lo.size():
		var role := m._role[k]
		var r := _root(m._up, k)
		if role == NEVER or (role == POST and r == k):
			continue
		if not box.has(r):
			box[r] = [m._lo[k], m._hi[k], role == OVER, 0, 0]
		box[r][0] = (box[r][0] as Vector3).min(m._lo[k])
		box[r][1] = (box[r][1] as Vector3).max(m._hi[k])
		box[r][3 + int(m._kind[k] == 1)] += 1
		box[r][2] = box[r][2] or role == OVER
	var number := {}
	m._over = PackedByteArray([0])
	for r: int in box:
		var size: Vector3 = (box[r][1] as Vector3) - (box[r][0] as Vector3)
		if maxf(size.x, size.z) <= 0.3 or m.n > MOST - 1:
			number[r] = 0
			continue
		number[r] = m.n
		m._over.append(1 if box[r][2] else 0)
		m.n += 1
	for k in m._lo.size():
		if m._role[k] != NEVER:
			m._part[k] = number.get(_root(m._up, k), 0)
		if m._role[k] == POST and m._part[k] == 0:   # the trunk goes with its crown
			for r: int in box:
				if number[r] > 0 and box[r][2] and box[r][4] > box[r][3]:
					var lo: Vector3 = box[r][0]
					var hi: Vector3 = box[r][1]
					var mid := (m._lo[k] + m._hi[k]) * 0.5
					if mid.x > lo.x and mid.x < hi.x and mid.z > lo.z and mid.z < hi.z and m._hi[k].y > lo.y - 0.1:
						m._part[k] = number[r]

static func _touch(m: Map, a: int, b: int, by: float) -> bool:
	var g := Vector3(by, by, by)
	return AABB(m._lo[a] - g, m._hi[a] - m._lo[a] + g * 2.0).intersects(AABB(m._lo[b], m._hi[b] - m._lo[b] + Vector3(0.001, 0.001, 0.001)))

# ---------- the map ----------

static func _draw(m: Map) -> void:
	if m._surf >= m._v.size():
		m._stage = 3
		m._surf = 0
		m._k = 0
		return
	var v: PackedVector3Array = m._v[m._surf]
	var ix: PackedInt32Array = m._ix[m._surf]
	var parts: PackedInt32Array = m._of[m._surf]
	var end := ix.size()
	if Flames.is_fire(m.mesh.surface_get_material(m._surf)):   # (a flame hides nobody)
		m._tri = end
	var points := 0
	var t := m._tri
	while t < end and points < 700:
		var a := v[ix[t]]
		var b := v[ix[t + 1]]
		var c := v[ix[t + 2]]
		var piece := parts[ix[t]]
		var part := m._part[piece] if m._role[piece] != POST else 0   # (a post hides nobody, whatever it goes with)
		t += 3
		var long := maxf(a.distance_squared_to(b), maxf(b.distance_squared_to(c), c.distance_squared_to(a)))
		if long < 0.012:
			_dot(m, (a + b + c) * 0.33333, part)
			points += 1
			continue
		var n := mini(ceili(sqrt(long) / 0.07), 60)
		for i in n + 1:
			for j in n + 1 - i:
				_dot(m, a + (b - a) * (float(i) / n) + (c - a) * (float(j) / n), part)
		points += (n + 1) * (n + 2) / 2
	m._tri = t
	if t >= end:
		m._surf += 1
		m._tri = 0

static func _dot(m: Map, p: Vector3, part: int) -> void:
	var c := m.cell(p.x, p.z)
	if c < 0:
		return
	if part == 0:
		if p.y > m.base[c]:
			m.base[c] = p.y if p.y < m.floor_[c] + WAIST + 0.02 else m.base[c]   # (a post is no wall)
	elif m._over[part] == 1:
		if m.up[c] != part:
			m.up[c] = part
			m.up_lo[c] = p.y
			m.up_hi[c] = p.y
		m.up_lo[c] = minf(m.up_lo[c], p.y)
		m.up_hi[c] = maxf(m.up_hi[c], p.y)
	else:
		if m.wall[c] != part:
			m.wall[c] = part
			m.wall_lo[c] = p.y
			m.wall_hi[c] = p.y
		m.wall_lo[c] = minf(m.wall_lo[c], p.y)
		m.wall_hi[c] = maxf(m.wall_hi[c], p.y)

## The numbers go into the mesh: the very same mesh, so that whoever holds it keeps it. What is laid over its surfaces on some
## building (a cold hearth) would be lost by that: `kept` is asked for it before, and given it back.
static func _write(m: Map) -> void:
	if m._surf < m._of.size():
		if m._custom.size() <= m._surf:
			var empty := PackedByteArray()
			empty.resize((m._of[m._surf] as PackedInt32Array).size() * 4)
			m._custom.append(empty)
			m._k = 0
		var of_: PackedInt32Array = m._of[m._surf]
		var own: PackedByteArray = m._custom[m._surf]
		m._custom[m._surf] = null
		var end := mini(m._k + 2500, of_.size())
		for k in range(m._k, end):
			own[k * 4] = m._part[of_[k]]
		m._custom[m._surf] = own
		m._k = end
		if end >= of_.size():
			m._surf += 1
		return
	if m.n > 1:
		var parts: Array = []
		for s in m.mesh.get_surface_count():
			var arr := m.mesh.surface_get_arrays(s)
			arr[Mesh.ARRAY_CUSTOM0] = m._custom[s]
			parts.append([arr, m.mesh.surface_get_material(s)])
		var was: Array = []
		if kept.is_valid():
			was = kept.call(m.mesh)
		var box := m.mesh.custom_aabb
		m.mesh.clear_surfaces()
		for e: Array in parts:
			m.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, e[0], [], {}, Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
			m.mesh.surface_set_material(m.mesh.get_surface_count() - 1, e[1])
		m.mesh.custom_aabb = box
		for e: Array in was:   # [who shows it, surface, what lay over it]
			(e[0] as MeshInstance3D).set_surface_override_material(e[1], e[2])
	for name_: String in ["_v", "_ix", "_of", "_custom", "_posts"]:
		m.set(name_, [])
	for name_: String in ["_lo", "_hi"]:
		m.set(name_, PackedVector3Array())
	m.ready = true

static var kept := Callable()

# ---------- looking through it ----------

## What a ray of sight from `p` toward the eye (`d`: its way, for one tile over the ground) meets: a bit for each part, bit 0 for
## something that never fades.
static func hit(m: Map, p: Vector3, d: Vector3) -> int:
	var out := 0
	var s := 0.12
	var y := p.y + d.y * s
	while y < m.top + 0.05 and s < 14.0:
		var i := floori((p.x + d.x * s - m.at.x) / CELL)
		var j := floori((p.z + d.z * s - m.at.y) / CELL)
		if i >= 0 and j >= 0 and i < m.w and j < m.h:
			var c := j * m.w + i
			if m.up[c] != 0 and y > m.up_lo[c] - 0.03 and y < m.up_hi[c] + 0.03:
				out |= 1 << m.up[c]
			if m.wall[c] != 0 and y > m.wall_lo[c] - 0.03 and y < m.wall_hi[c]:
				out |= 1 << m.wall[c]
			if y < m.base[c] - 0.03:
				out |= 1
		elif (i < 0 and d.x <= 0.0) or (j < 0 and d.z <= 0.0) or (i >= m.w and d.x >= 0.0) or (j >= m.h and d.z >= 0.0):
			break
		s += STEP
		y += d.y * STEP
	return out

## The part something at this point hangs on or lies under (0: none that ever goes).
static func part_at(m: Map, p: Vector3, by: float) -> int:
	var c := m.cell(p.x, p.z)
	if c < 0:
		return 0
	if m.up[c] != 0 and p.y > m.up_lo[c] - by and p.y < m.up_hi[c] + maxf(by, 0.1):
		return m.up[c]
	for q: int in [c, c - 1, c + 1, c - m.w, c + m.w]:
		if q >= 0 and q < m.wall.size() and m.wall[q] != 0 and p.y > m.wall_lo[q] and p.y < m.wall_hi[q] and p.y > m.floor_[q] + WAIST * 0.5:
			return m.wall[q]
	return 0
