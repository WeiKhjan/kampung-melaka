class_name AlbumEye
extends RefCounted
## How the album's photographs are taken (Album, AlbumWatch): without the player noticing anything of it.
##
## OWN EYE (computers, browsers on computers): a small picture of the same world is drawn once, off the screen, by a
## camera of its own (a SubViewport of SIZE that lives for a few frames). The player's camera and the interface have no
## part in it. The camera stands where a photographer would: a little above people's heads, with a longish lens,
## on the side from which the most of them can be seen and their faces, and nothing (a roof, a tree, a hill) stands before
## them: DIRS sides are tried, one a frame. For the moment before, whoever will be in the picture is posed as if the
## player were looking (Anim.photo), and the woods behind them are there (PlantBatches.also).
## The work is laid out over some twenty frames, and the drawing waits for a frame in which nothing else is going on.
##
## THE SCREEN ITSELF (phones): drawing off the screen while the game runs is the least dependable thing on phone graphics
## (Thumbs: the screen went black for a frame or two). There a picture is taken only when what it is of is on the screen
## anyway, because the camera has gone to it or the player is sitting back: the part of the screen that nothing lies over
## is read back, and nothing more is drawn for it than what is there.
##
## Either way what lies behind the people of the picture is soft, as in a portrait (PhotoLens).
##
## In Saver mode the picture is smaller, and sharp all over. Nothing here throws the kampung's dice or changes anything in it.

const SIZE := Vector2i(640, 400)
const SIZE_LOW := Vector2i(480, 300)
const ASPECT := 1.6
const QUALITY := 0.84              # of the JPEG: 640x400 comes to some 60 to 90 KB
const FOV := 26.0                  # degrees, up and down: a longish lens
const NEAREST := 5.6               # tiles from the camera to the people: no nearer...
const FARTHEST := 17.0             # ...and no further, or they are too small to be the picture
const TALL := 0.62                 # a person, with something on the head
const DIRS := [0.0, 22.0, -22.0, 45.0, -45.0, 70.0, -70.0, 100.0, -100.0, 180.0]   # degrees from the side the game itself looks from
const LOW := 17.0                  # the camera looks down so steeply on people...
const HIGH := 30.0                 # ...or so, where that shows more of them
const PLACE := 27.0                # ...and so on a building
const SEEN := 0.72                 # so much of the people must be in clear view, or it is no picture...
const SEEN_LAST := 0.5             # ...when the moment is nearly over
const SEEN_THEN := 0.66            # ...and so much of them still, when they have been posed: they may have moved
const POSE := 0.5                  # seconds the people are posed for it beforehand
const PATIENCE := 1.5              # seconds the drawing waits for a quiet frame
const LAYER := 1 << 18             # the picture's own sky: the player's camera does not see it

## What is to be in the picture.
class Subject:
	var at := Vector3.ZERO           # the middle of it
	var who: Array = []              # the people it is about (Agents.Unit)
	var b: Game.Bld                  # the building it is about
	var box := AABB()                # ...or anything else that is big: a ship, a raft
	var moves := Callable()          # ...where that is now, if it is on its way (-> Vector3; `box` is then about nought)
	var front := 99.0                # the side it is best looked at from (an angle about the vertical; 99: any)
	var flank := 99.0                # ...or from either side of this line, for two who face each other (99: no matter)
	var shy := false                 # from a little way off, and not into their faces
	var quick := false               # over in a moment: no long posing for it
	var wide := 0.0                  # from afar, as the map is seen: so many tiles high
	var zoom := 6.0                  # (the screen itself) no picture from further off than this

var m: Node
var g: Game
var rig: CamRig
var busy := false
var screen := false                # the picture is read off the screen
var last := {}                     # what the last one cost, and how it was taken (review)
var draw := Callable()             # review: a picture for where nothing can be drawn (Vector2i -> Image)
var _s: Subject
var _done := Callable()
var _last_try := false
var _step := ""
var _k := 0
var _t := 0.0
var _boxes: Array[AABB] = []
var _open_: Array[Game.Bld] = []   # open places near by: looked into one a frame
var _folk: Array = []              # [person, box]: everybody who is about, they stand before each other as well
var _own: Array = []               # the buildings the people are in, or that the picture is about
var _best: Array = []              # [score, yaw, pitch, seen, how much stands before it]
var _vp: SubViewport
var _cam: Camera3D
var _glass: SubViewport            # what it is looked through, for a soft background (PhotoLens); null: none
var _back: MeshInstance3D
var _img: Image
var _jpg := PackedByteArray()
var _mean := 0.016                 # what a frame has taken lately
var _frame_us := 0
var _wait := 0

func _init(main: Node) -> void:
	m = main
	g = main.game
	rig = main.rig
	screen = OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")
	rig.cam.cull_mask &= ~(LAYER | PhotoLens.LAYER)

static func size() -> Vector2i:
	return SIZE_LOW if Prefs.low else SIZE

## A picture of this, please. `done` is called with the JPEG some frames later, or with nothing if there is no good
## picture to be had just now. `last_try`: a middling one will do.
func look(s: Subject, done: Callable, last_try := false) -> void:
	if busy or Agents.HEADLESS and not draw.is_valid():   # (nothing can be drawn there)
		done.call(PackedByteArray())
		return
	busy = true
	_s = s
	_done = done
	_last_try = last_try
	_t = 0.0
	_k = 0
	_best = []
	_jpg = PackedByteArray()
	last = {"way": "screen" if screen else "own", "draw": 0.0, "read": 0.0, "pack": 0.0, "find": 0.0, "steps": 0, "seen": 0.0}
	_step = "off the screen" if screen and not draw.is_valid() else "surroundings"

func stop() -> void:
	if busy:
		_end(PackedByteArray())

func _end(jpg: PackedByteArray) -> void:
	var cb := _done
	busy = false
	_step = ""
	_s = null
	_img = null
	_done = Callable()
	_boxes = []
	_folk = []
	_own = []
	_let_go()
	if cb.is_valid():
		cb.call(jpg)

func _let_go() -> void:
	Anim.photo = Vector4.ZERO
	g.terrain.also([])
	if _glass != null and is_instance_valid(_glass):   # (it holds the other)
		_glass.queue_free()
	elif _vp != null and is_instance_valid(_vp):
		_vp.queue_free()
	_glass = null
	_vp = null
	_cam = null
	_back = null

## Every frame (AlbumWatch), with the player's own time.
func tick(dt: float) -> void:
	var now := Time.get_ticks_usec()
	var took := (now - _frame_us) * 0.000001
	_frame_us = now
	if took < 0.5:
		_mean = lerpf(_mean, took, 0.05)
	if not busy:
		return
	_t += dt
	last["steps"] = int(last["steps"]) + 1
	var t0 := Time.get_ticks_usec()
	match _step:
		"surroundings":
			_survey()
			_step = "side"
			_cost("find", t0)
		"side":
			if _open_.is_empty():
				_try()
			else:
				var b: Game.Bld = _open_.pop_back()
				if g.blds.has(b) and b.mesh != null and b.mesh.mesh != null:
					for bx in parts(b.mesh.mesh):
						_boxes.append(b.mesh.global_transform * bx)
			_cost("find", t0)
		"pose":
			if draw.is_valid():   # (nothing can be drawn here: the check paints one)
				_img = draw.call(size())
				_step = "pack"
				return
			if _vp == null:
				_open()
				_cost("open", t0)
			if _t >= (0.2 if _s.quick else POSE):
				_step = "quiet"
				_t = 0.0
		"quiet":   # not in a frame that has much to do as it is
			if _t < (0.4 if _s.quick else PATIENCE) and (took > _mean * 1.3 or m.thumbs.pending() > 0):
				return
			if not _frame():
				_end(PackedByteArray())
				return
			_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
			if _glass != null:
				PhotoLens.look(_glass, _cam, _round())
			_step = "drawn"
			_wait = 0
			_cost("aim", t0)
		"drawn":   # (it is drawn at the end of the frame it was asked in; read two later, nothing has to wait for it)
			_wait += 1
			if _wait == 1:
				last["draw"] = took * 1000.0   # the frame it was drawn in, whole
				last["usual"] = _mean * 1000.0
			if _wait < 2:
				return
			_img = _vp.get_texture().get_image()
			if _glass != null and _img != null and not _img.is_empty():
				var soft := _glass.get_texture().get_image()
				last["soft"] = PhotoLens.same(_img, soft)
				if last["soft"]:
					_img = soft
			_cost("read", t0)
			_let_go()
			_step = "pack"
		"pack":
			if _img == null or _img.is_empty() or not draw.is_valid() and blank(_img):
				_end(PackedByteArray())
				return
			_img.convert(Image.FORMAT_RGB8)
			_jpg = _img.save_jpg_to_buffer(QUALITY)
			_cost("pack", t0)
			_step = "hand over"
		"hand over":   # (a frame of its own: it goes to the disk)
			_end(_jpg)
		"off the screen":
			_off_screen()

func _cost(what: String, t0: int) -> void:
	last[what] = maxf(float(last.get(what, 0.0)), (Time.get_ticks_usec() - t0) / 1000.0)

## Is there nothing in the picture? (Some phones hand back an empty page.)
static func blank(im: Image) -> bool:
	var lo := 9.0
	var hi := -1.0
	for j in 6:
		for i in 8:
			var c := im.get_pixel(int((i + 0.5) / 8.0 * im.get_width()), int((j + 0.5) / 6.0 * im.get_height()))
			var v := c.r + c.g + c.b
			lo = minf(lo, v)
			hi = maxf(hi, v)
	return hi - lo < 0.04

# ---------- where the photographer stands ----------

static func way(yaw: float, pitch: float) -> Vector3:
	return Vector3(cos(pitch) * sin(yaw), sin(pitch), cos(pitch) * cos(yaw))

static func fits(u: Agents.Unit) -> bool:
	return u != null and not u.gone and is_instance_valid(u.node) and u.node.is_visible_in_tree()

## The points that are to be in the picture: people's feet and heads; the corners of a building or a ship.
func _points() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for u: Agents.Unit in _s.who:
		if fits(u):
			out.append(u.node.global_position)
			out.append(u.node.global_position + Vector3(0, TALL * u.node.scale.y, 0))
	var bx := _big()
	if bx.size != Vector3.ZERO:
		for k in 8:
			out.append(bx.get_endpoint(k))
	if out.is_empty():
		out.append(_s.at)
		out.append(_s.at + Vector3(0, TALL, 0))
	return out

func _big() -> AABB:
	if _s.b != null and g.blds.has(_s.b) and _s.b.mesh != null and _s.b.mesh.mesh != null:
		var bx := _s.b.mesh.global_transform * _s.b.mesh.mesh.get_aabb()
		return bx.grow(-minf(0.15, bx.size.x * 0.05))
	if _s.moves.is_valid():
		var p: Vector3 = _s.moves.call()
		return AABB(p + _s.box.position, _s.box.size) if p != Vector3.INF else AABB()
	return _s.box

## A house as two boxes: up to its eaves, and the roof, which narrows upwards.
func _stands(bx: AABB) -> void:
	var in_ := Vector2(bx.size.x, bx.size.z) * 0.2
	_boxes.append(AABB(bx.position + Vector3(0.06, 0, 0.06), bx.size - Vector3(0.12, bx.size.y * 0.36, 0.12)).abs())
	_boxes.append(AABB(bx.position + Vector3(in_.x, bx.size.y * 0.6, in_.y), Vector3(bx.size.x - in_.x * 2.0, bx.size.y * 0.34, bx.size.z - in_.y * 2.0)))

## A tree or a bush: its crown, and a trunk under it that one can stand beside.
func _tree(bx: AABB) -> void:
	var low := 0.42 if bx.size.y > 1.6 else 0.0
	var in_ := Vector3(bx.size.x * 0.14, 0, bx.size.z * 0.14)
	_boxes.append(AABB(bx.position + in_ + Vector3(0, bx.size.y * low, 0), bx.size - in_ * 2.0 - Vector3(0, bx.size.y * (low + 0.06), 0)))
	if low > 0.0:
		var c := bx.get_center()
		_boxes.append(AABB(Vector3(c.x - 0.13, bx.position.y, c.z - 0.13), Vector3(0.26, bx.size.y * low, 0.26)))

func _survey() -> void:
	_boxes = []
	_open_ = []
	_own = [_s.b] if _s.b != null else []
	var in_ := {}
	for u: Agents.Unit in _s.who:   # most of them in the hall, under one roof: that building is where it happens, not in the way
		var b: Game.Bld = g.occ.get(Vector2i(u.pos.floor()))
		if b != null:
			in_[b] = int(in_.get(b, 0)) + 1
			if int(in_[b]) * 2 >= _s.who.size() and not _own.has(b):
				_own.append(b)
	var mid := Vector2(_s.at.x, _s.at.z)
	for b in g.blds:
		if _own.has(b) or b.id == "jalan" or b.mesh == null or b.mesh.mesh == null:
			continue
		if Vector2(b.center().x, b.center().z).distance_to(mid) > 14.0:
			continue
		var bx := b.mesh.global_transform * b.mesh.mesh.get_aabb()
		if b.id in ModelsSite.OPEN or b.id == "taman":   # a field with a hut in its corner is not one big house
			_open_.append(b)
		elif bx.size.y > 0.45:
			_stands(bx)
		var flag := HallFlag.of(b)
		if flag != null:
			for n in flag.get_children():
				if n is MeshInstance3D:
					_boxes.append((n as MeshInstance3D).global_transform * (n as MeshInstance3D).get_aabb())
	_folk = []
	var a = g.agents
	for l: Array in [a.folk, a.kin, a.guards, a.heroes, a.clergy, a.foes]:
		for u: Agents.Unit in l:
			if fits(u) and u.pos.distance_to(mid) < 6.0:
				_folk.append([u, _body(u)])
	for u: Agents.Unit in _s.who:   # (children and players of a feast are on no list)
		if not _folk.any(func(e: Array) -> bool: return e[0] == u):
			_folk.append([u, _body(u)])
	var c := Vector2i(mid.floor())
	var walk: Walk = m.walk
	for j in range(maxi(c.y - 9, 0), mini(c.y + 10, Terrain.N)):
		for i in range(maxi(c.x - 9, 0), mini(c.x + 10, Terrain.N)):
			var key := j * Terrain.N + i
			if not g.terrain.tufts.has(key) or not walk.through._grown(i, j):
				continue
			for e: Array in g.terrain.tufts[key]:
				var mm: MultiMesh = e[0]
				if mm.mesh == null:
					continue
				var bx: AABB = (e[2] as Transform3D) * walk.through._box(mm.mesh)
				if bx.end.y > 0.55:
					_tree(bx)

static func _body(u: Agents.Unit) -> AABB:
	var s := u.node.scale.y
	var w := 0.3 * s if not u.animal else 0.55 * s
	return AABB(u.node.global_position - Vector3(w * 0.5, 0, w * 0.5), Vector3(w, TALL * s, w))

static var _parts := {}            # the mesh of an open place -> what stands in it

## What stands in an open place (a field, a yard, a garden): in nine parts of it, whatever is higher than the knee.
static func parts(mesh: Mesh) -> Array[AABB]:
	var id := mesh.get_rid()
	if _parts.has(id):
		return _parts[id]
	if _parts.size() > 80:
		_parts.clear()
	var all := mesh.get_aabb()
	var cell := Vector2(maxf(all.size.x, 0.1), maxf(all.size.z, 0.1)) / 3.0
	var of := {}
	for k in mesh.get_surface_count():
		var pts: PackedVector3Array = mesh.surface_get_arrays(k)[Mesh.ARRAY_VERTEX]
		for q in pts:
			if q.y > 0.5:
				var c := Vector2i(mini(int((q.x - all.position.x) / cell.x), 2), mini(int((q.z - all.position.z) / cell.y), 2))
				of[c] = (of[c] as AABB).expand(q) if of.has(c) else AABB(q, Vector3.ZERO)
	var out: Array[AABB] = []
	for c: Vector2i in of:
		var bx: AABB = of[c]
		if bx.size.x > 0.25 and bx.size.z > 0.25:   # (a post or a flag hides nobody)
			out.append(bx)
	_parts[id] = out
	return out

## One more side is tried; after the last, the best of them is where the picture is taken from.
func _try() -> void:
	if _s.wide > 0.0:   # from afar there is nothing to choose
		_best = [1.0, PI * 0.25, 0.0, 1.0, 1.0]
		_pose()
		return
	var steep: Array = [PLACE] if _s.who.is_empty() else [LOW, HIGH]
	var all := DIRS.size() * steep.size()
	if _k < all:
		@warning_ignore("integer_division")
		var dev := deg_to_rad(DIRS[_k / steep.size()])
		var pitch := deg_to_rad(steep[_k % steep.size()])
		var yaw := PI * 0.25 + dev
		_k += 1
		var seen := _seen(yaw, pitch)
		if seen <= 0.0:
			return
		var score := seen * 3.0 - 0.45 * absf(dev) / PI   # scenes are laid out for the side the game looks from
		score += 1.5 * _faces(yaw, pitch) * (-0.5 if _s.shy else 1.0)
		if _s.front < 90.0:
			score += (0.8 if _s.who.is_empty() else 1.2) * cos(yaw - _s.front)
		if _s.flank < 90.0:
			score += 1.2 * absf(sin(yaw - _s.flank))
		var key: Vector3 = g.sky.sun.global_basis.z   # the light on them rather than behind them
		score += 0.22 * Vector2(key.x, key.z).normalized().dot(Vector2(sin(yaw), cos(yaw)))
		var beyond := _s.at - way(yaw, 0.0) * 13.0   # not over the edge of the world
		if beyond.x < 0.0 or beyond.z < 0.0 or beyond.x > Terrain.N or beyond.z > Terrain.N:
			score -= 0.35
		var before := _before(yaw, pitch)
		score -= 1.5 * before
		if not steep.is_empty() and pitch > deg_to_rad(LOW + 1.0) and not _s.who.is_empty():
			score -= 0.12
		if _best.is_empty() or score > float(_best[0]):
			_best = [score, yaw, pitch, seen, before]
		if _k < all:
			return
	last["seen"] = float(_best[3]) if not _best.is_empty() else 0.0
	if _best.is_empty() or float(_best[3]) < (SEEN_LAST if _last_try else SEEN):
		_end(PackedByteArray())
		return
	_pose()

func _pose() -> void:
	last["yaw"] = rad_to_deg(float(_best[1]) - PI * 0.25)
	last["pitch"] = rad_to_deg(float(_best[2]))
	Anim.photo = Vector4(_s.at.x, 0, _s.at.z, 9.0 if _s.wide <= 0.0 else _s.wide)
	_t = 0.0
	_step = "pose"

## How many of the faces are seen from this side, 0..1: turned this way, and nobody and nothing before them. Those in
## the middle count double: the picture is of them.
func _faces(yaw: float, pitch: float) -> float:
	var from: Vector3 = _stand(way(yaw, pitch))[0]
	var all := 0.0
	var f := 0.0
	for k in mini(_s.who.size(), 10):
		var u: Agents.Unit = _s.who[k]
		if not fits(u):
			continue
		var much := 2.0 if k < 3 else 1.0
		all += much
		var turned := cos(u.node.rotation.y - yaw)
		if turned < -0.1:
			continue
		var head := u.node.global_position + Vector3(0, 0.45 * u.node.scale.y, 0)
		if _hidden(head, from) or _folk.any(func(e: Array) -> bool: return e[0] != u and (e[1] as AABB).intersects_segment(head, from)):
			continue
		f += much * minf(1.0, 0.35 + turned)
	return f / all if all > 0.0 else 0.0

func _hidden(p: Vector3, from: Vector3) -> bool:
	for bx in _boxes:
		if bx.has_point(p) or bx.intersects_segment(p, from):
			return true
	return false

## How much of what is to be seen can be seen from there, 0..1.
func _seen(yaw: float, pitch: float) -> float:
	var d := way(yaw, pitch)
	var pts: Array[Vector3] = []
	if not _s.who.is_empty():
		var n := 0
		for u: Agents.Unit in _s.who:
			if fits(u) and n < 10:
				n += 1
				pts.append(u.node.global_position + Vector3(0, 0.5 * u.node.scale.y, 0))   # the face counts twice as much as the feet
				pts.append(u.node.global_position + Vector3(0, 0.42 * u.node.scale.y, 0))
				pts.append(u.node.global_position + Vector3(0, 0.15, 0))
	else:
		var bx := _big()
		if bx.size == Vector3.ZERO:
			pts.append(_s.at + Vector3(0, 0.4, 0))
		else:
			for q: Vector3 in [Vector3(0.5, 0.92, 0.5), Vector3(0.2, 0.45, 0.2), Vector3(0.8, 0.45, 0.2), Vector3(0.2, 0.45, 0.8), Vector3(0.8, 0.45, 0.8), Vector3(0.5, 0.2, 0.5)]:
				pts.append(bx.position + bx.size * q)
	if pts.is_empty():
		return 0.0
	var fit := _stand(d)
	var from: Vector3 = fit[0]
	if from.y < maxf(g.terrain.height(clampf(from.x, 0, Terrain.N), clampf(from.z, 0, Terrain.N)), 0.0) + 0.5:
		return 0.0
	var clear := 0
	for p in pts:
		var hid := _hidden(p, from)
		if not hid:
			for k in range(1, 7):   # a hill
				var q := p.lerp(from, k / 7.0)
				if q.x > 0.0 and q.z > 0.0 and q.x < Terrain.N and q.z < Terrain.N and g.terrain.height(q.x, q.z) > q.y:
					hid = true
					break
		if not hid:
			clear += 1
	return float(clear) / pts.size()

## How much of the picture is taken up by things that stand well before the people (a roof in the corner, a tree), 0..1.
func _before(yaw: float, pitch: float) -> float:
	var d := way(yaw, pitch)
	var st := _stand(d)
	var from: Vector3 = st[0]
	var dist := from.distance_to(st[1]) - 1.6
	var right := Vector3.UP.cross(d).normalized()
	var up := d.cross(right)
	var tv := tan(deg_to_rad(FOV) * 0.5) * dist
	var n := 0
	for j in 3:
		for i in 4:
			var to := from - d * dist + right * ((i / 1.5 - 1.0) * 0.86 * tv * ASPECT) + up * ((j - 1.0) * 0.8 * tv)
			var was := n
			for bx in _boxes:
				if bx.intersects_segment(from, to):
					n += 1
					break
			if n == was:
				for e: Array in _folk:   # somebody's head at the lower edge
					if not _s.who.has(e[0]) and (e[1] as AABB).intersects_segment(from, to):
						n += 1
						break
	return n / 12.0

## Where to stand on that side so that all of them are in the middle of the picture: [the camera, the point it looks at].
## Those who are too far off for one picture are left out, the furthest first.
func _stand(d: Vector3) -> Array:
	var pts := _points()
	var right := Vector3.UP.cross(d).normalized()
	var up := d.cross(right)
	var tv := tan(deg_to_rad(FOV) * 0.5)
	var fill := Vector2(0.72, 0.62) if not _s.shy else Vector2(0.5, 0.42)
	if _s.who.is_empty():
		fill = Vector2(0.78, 0.74)
	while true:
		var box := Rect2(pts[0].dot(right), pts[0].dot(up), 0, 0)
		var z := 0.0
		for p in pts:
			box = box.expand(Vector2(p.dot(right), p.dot(up)))
			z += p.dot(d)
		z /= pts.size()
		var c := box.get_center()
		var dist := 0.0
		for p in pts:
			var near := p.dot(d) - z
			dist = maxf(dist, near + absf(p.dot(right) - c.x) / (tv * ASPECT * fill.x))
			dist = maxf(dist, near + absf(p.dot(up) - c.y) / (tv * fill.y))
		if dist > FARTHEST and pts.size() > 6 and not _s.who.is_empty() and _s.box.size == Vector3.ZERO and _s.b == null:
			var far := 0
			for k in pts.size():
				if Vector2(pts[k].dot(right), pts[k].dot(up)).distance_to(c) > Vector2(pts[far].dot(right), pts[far].dot(up)).distance_to(c):
					far = k
			pts.remove_at(far)
			continue
		dist = clampf(dist, NEAREST * (1.5 if _s.shy else 1.0), 30.0)
		var look_ := right * c.x + up * (c.y + 0.17 * dist * tv) + d * z   # (a little more of what lies behind them than before their feet)
		return [look_ + d * dist, look_]
	return []

# ---------- the picture ----------

func _open() -> void:
	var sky: DaySky = m.sky
	_vp = SubViewport.new()
	_vp.size = size()
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_vp.positional_shadow_atlas_size = 0
	_vp.msaa_3d = Viewport.MSAA_DISABLED if Prefs.low or Stumble.off.has("bloom") else ScreenCare.edges(Viewport.MSAA_4X)
	_vp.gui_disable_input = true
	_vp.handle_input_locally = false
	_cam = Camera3D.new()
	_cam.cull_mask = (0xFFFFF | LAYER) & ~(DaySky.LAYER | PhotoLens.LAYER)
	_vp.add_child(_cam)
	_back = MeshInstance3D.new()   # the sky behind the land hangs on a camera: this one has its own
	_back.mesh = sky.backdrop.mesh
	_back.material_override = (sky._back_mat as ShaderMaterial).duplicate()
	_back.layers = LAYER
	_back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cam.add_child(_back)
	if not Prefs.low and not Stumble.off.has("finish"):   # the same finish as on the screen (post.gdshader)
		var cl := CanvasLayer.new()
		var cr := ColorRect.new()
		cr.set_anchors_preset(Control.PRESET_FULL_RECT)
		var mat: ShaderMaterial = (sky.post_mat as ShaderMaterial).duplicate()
		mat.set_shader_parameter("cloud", 0.0)   # (the shadows of the clouds are laid out for the player's view)
		mat.set_shader_parameter("sharpen", 0.12)
		cr.material = mat
		cl.add_child(cr)
		_vp.add_child(cl)
	if sky.rain.visible:   # the rain falls where the player looks: here it falls round the people of the picture
		var rain := MultiMeshInstance3D.new()
		rain.multimesh = sky.rain.multimesh
		var mat: ShaderMaterial = sky._rain_mat.duplicate()
		var span := 13.0 if _s.wide <= 0.0 else 10.0 + _s.wide * 1.6
		mat.set_shader_parameter("centre", Vector2(_s.at.x, _s.at.z).clamp(Vector2.ONE * span * 0.5, Vector2.ONE * (Terrain.N - span * 0.5)))
		mat.set_shader_parameter("span", span)
		mat.set_shader_parameter("zoom", 11.0 if _s.wide <= 0.0 else _s.wide * 1.8)   # (broader drops than on the screen: it is a small picture)
		rain.material_override = mat
		rain.custom_aabb = sky.rain.custom_aabb
		rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rain.layers = LAYER
		_vp.add_child(rain)
	if PhotoLens.on(m) and _s.wide <= 0.0:
		_glass = PhotoLens.glass(_vp)
	m.add_child(_glass if _glass != null else _vp)
	_cam.current = true
	_aim()
	g.terrain.also([_cam.position, -_cam.basis.z, tan(deg_to_rad(FOV) * 0.5) * 1.9, 46.0] if _s.wide <= 0.0 else [])

func _aim() -> void:
	var sky: DaySky = m.sky
	var env: Environment = sky.env.duplicate()
	var dist := 90.0
	if _s.wide > 0.0:   # as the map is seen
		var d := CamRig.DIR.normalized()
		_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		_cam.size = _s.wide
		_cam.position = _s.at + d * dist
		_cam.look_at_from_position(_cam.position, _s.at, Vector3.UP)
		var half := minf(_s.wide * 0.66 + 12.0, Terrain.N * 1.2 + 12.0)
		_cam.near = dist - half
		_cam.far = dist + half
		env.fog_depth_end = dist + clampf(_s.wide * 0.5 / tan(asin(d.y)) * DaySky.HAZE_FAR, 5.0, Terrain.N * 0.95)
	else:
		var st := _stand(way(_best[1], _best[2]))
		dist = (st[0] as Vector3).distance_to(st[1])
		_cam.projection = Camera3D.PROJECTION_PERSPECTIVE
		_cam.fov = FOV
		_cam.near = 0.6
		_cam.far = dist + 36.0   # (beyond that is only haze)
		_cam.look_at_from_position(st[0], st[1], Vector3.UP)
		env.fog_depth_begin = dist + 1.5   # the haze begins behind them
		env.fog_depth_end = dist + 34.0
		var close := 1.0 - smoothstep(4.0, 13.0, rig.zoom)   # (the shade is lit for how near the player's camera is: this one is near)
		var by := lerpf(0.17, 0.25, sky.night)
		env.ambient_light_energy *= (1.0 + by) / (1.0 + close * by)
	if sky.rain_strength > 0.05:   # a storm is dark on the screen, where everything moves: a small still picture needs more light
		env.ambient_light_energy *= 1.0 + 0.7 * sky.rain_strength * (1.0 - sky.night)
	_cam.environment = env
	var high := 2.0 * (_cam.far - 0.5) * tan(deg_to_rad(FOV) * 0.5) if _s.wide <= 0.0 else _s.wide
	_back.position = Vector3(0, 0, -(_cam.far - 0.5))
	_back.scale = Vector3(high * ASPECT, high, 1.0) * 1.02
	(_back.material_override as ShaderMaterial).set_shader_parameter("span", 12.0)
	sky.sun.directional_shadow_max_distance = maxf(rig.cam.far, _cam.far)   # (DaySky sets it again at every frame)

## What stays sharp in it: the people, the building it is of.
func _round() -> PhotoLens.Focus:
	var st := _stand(way(_best[1], _best[2]))
	return PhotoLens.round_(_points(), 2.0 * tan(deg_to_rad(FOV) * 0.5) * (st[0] as Vector3).distance_to(st[1]))

## The last look before it is taken: they may have moved. False: there is nothing left to see.
func _frame() -> bool:
	if _s.wide <= 0.0:
		if not _s.who.is_empty() and not _s.who.any(fits):
			return false
		if not _last_try and _before(_best[1], _best[2]) > float(_best[4]) + 0.17:   # ...and have gone behind something
			return false
		if _seen(_best[1], _best[2]) < (SEEN_LAST if _last_try else SEEN_THEN):   # somebody has gone behind a house meanwhile
			return false
	_aim()
	return true

# ---------- off the screen ----------

## The part of the screen that nothing lies over, in the shape of a picture, round what it is to be of; an empty one
## when that is not on the screen, too small on it, or something lies over it.
func on_screen(s: Subject) -> Rect2:
	var vs := rig.vp_size()
	var ui: UI = m.ui
	if s.wide > 0.0:
		if not ui.hidden:
			return Rect2()
		var clear := Rect2(0, vs.y * 0.09, vs.x, vs.y * 0.73)   # (below: the line of words)
		var w := minf(clear.size.x, clear.size.y * ASPECT)
		var c := rig.screen_of(s.at)   # (an upright phone shows a band of it: the one with the water, or the roofs)
		var of := Vector2(w, w / ASPECT)
		var pic := Rect2((c - of * 0.5).clamp(clear.position, clear.end - of), of)
		return pic if pic.grow_individual(-w * 0.2, -of.y * 0.1, -w * 0.2, -of.y * 0.1).has_point(c) else Rect2()
	if rig.zoom * rig.tight > s.zoom * 1.25:
		return Rect2()
	_s = s
	var box := Rect2()
	for p in _points():
		var q := rig.screen_of(p)
		box = Rect2(q, Vector2.ZERO) if box == Rect2() else box.expand(q)
	var free: Rect2 = m.moments.eye._free()
	if ui.hidden:   # sitting back: the line of words at the bottom, the few buttons at the top
		free = Rect2(0, vs.y * 0.09, vs.x, vs.y * 0.79)
	var pic := _within(box, free)
	if ui.compass.visible and pic.intersects(ui.compass.get_global_rect()):   # (it stands at the right edge: then the picture beside it)
		pic = _within(box, Rect2(free.position, Vector2(ui.compass.global_position.x - 4.0 - free.position.x, free.size.y)))
	if pic == Rect2():
		return Rect2()
	for e: Array in m.walk.bubbles.says:   # somebody is saying something in the middle of it: a little later
		if is_instance_valid(e[1]) and (e[1] as Control).visible and pic.intersects((e[1] as Control).get_global_rect()):
			return Rect2()
	for p: Doing.Pill in m.walk.doing.pool:
		if p.box != null and p.box.visible and p.box.modulate.a > 0.05 and pic.intersects(p.box.get_global_rect()):
			return Rect2()
	return pic

## A picture of that, within this part of the screen; an empty one when it does not go in.
static func _within(box: Rect2, free: Rect2) -> Rect2:
	var w := minf(minf(free.size.x, free.size.y * ASPECT), maxf(box.size.x / 0.7, box.size.y / 0.6 * ASPECT))
	w = maxf(w, minf(free.size.x, 420.0))
	var size_ := Vector2(w, w / ASPECT)
	if size_.y > free.size.y or box.size.x > size_.x or box.size.y > size_.y:
		return Rect2()
	var pic := Rect2((box.get_center() - size_ * 0.5 - Vector2(0, size_.y * 0.05)).clamp(free.position, free.end - size_), size_)
	return pic if pic.grow(-size_.y * 0.03).encloses(box) else Rect2()

func _off_screen() -> void:
	var r := on_screen(_s)
	var still: bool = not rig._has_goal or rig.target.distance_to(rig._goal) < 0.4
	if m.moments.touring and m.moments.show._dim > 0.0:
		still = false
	if r == Rect2() or not still:
		if _t > 6.0:
			_end(PackedByteArray())
		return
	_step = "reading"
	await RenderingServer.frame_post_draw
	if _step != "reading":
		return
	var t0 := Time.get_ticks_usec()
	var img: Image
	if PhotoLens.on(m) and PhotoLens.quick() and _s.wide <= 0.0:   # (made between two frames: nothing of it is on the screen)
		await m.get_tree().process_frame
		if _step != "reading":
			return
		t0 = Time.get_ticks_usec()
		img = PhotoLens.take(m, PhotoLens.round_(_points(), rig.cam.size * r.size.y / rig.vp_size().y), r.size.y / minf(rig.vp_size().x, rig.vp_size().y))
		last["soft"] = img != null
	if img == null:
		img = m.get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		_end(PackedByteArray())
		return
	var by := Vector2(img.get_size()) / rig.vp_size()
	_img = img.get_region(Rect2i(Rect2(r.position * by, r.size * by)))
	_img.resize(size().x, size().y, Image.INTERPOLATE_BILINEAR)
	_cost("read", t0)
	last["seen"] = 1.0
	_step = "pack"
