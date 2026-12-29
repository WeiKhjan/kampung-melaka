class_name Kerbau
extends Node3D
## The buffalo of a paddy field (from level 2), alive: it hangs on the building's node, in the building's own frame, so
## it goes along when the building is moved, turned or raised. Nothing of it is saved. (The pen's buffalo: PenBeast.)
##   In the field it walks the grass path between the plots, stops to graze, goes down into its wallow and lies in the mud,
##   and when the back plot has been cut it draws the plough through it before the planting (Paddy holds the plot back
##   until it is out). At night it lies in the wallow.
##   It turns first and then walks the way it faces, waits for anybody in its way, and never leaves its path, its
##   wallow or the bare plot, so it cannot come into standing rice, a post or the hut.

const WALK := 0.3                # tiles a second
const TURN := 1.5                # radians a second
const LANE := Vector2(0.5, 2.42)   # how far along the path it goes
const ENTRY := Vector2(1.9, Paddy.LANE_Z)   # where it goes down into the back plot: no farmer works near the path here
const FURROWS: Array[Vector2] = [Vector2(1.9, 1.1), Vector2(1.25, 1.1), Vector2(1.45, Paddy.LANE_Z)]   # down, the furrow, out
const JOIN := Vector2(2.7, 1.1)  # where the farmer takes the handle: behind it as it stands at the head of the furrow
const BEHIND := 0.8              # the ploughman's place behind its shoulders
const EVERY := 3                 # it ploughs before one planting in so many (a batch is short)
const PULL := 0.38               # a steady pull at the plough, so that the plot is not kept from the planters for long
const PEN: Array[Vector2] = [Vector2(1.5, 1.45), Vector2(1.6, 1.37), Vector2(1.55, 1.42)]
const LANE_Y := 0.074

var g: Game
var b: Game.Bld
var beast: Node3D
var far: MeshInstance3D         # the same in one piece, shown from far off: one draw call instead of eight
var plough: MeshInstance3D
var bird: MeshInstance3D
var at := Vector2.ZERO           # in the building's frame
var face := 0.0
var path: Array[Vector2] = []
var doing := "stand"             # stand | walk | lie | plough
var lie := 0.0                   # 0 up .. 1 down
var wait := 0.0
var clock := 0.0
var going := 0.0                 # speed now
var walked := 0.0                # tiles, all told (checks)
var driver: Agents.Unit = null   # the farmer at the plough's handle (Agents._play asks: see drive)
var driver_near := false
var since := EVERY - 1         # plantings since it last ploughed
var _await := 0.0                # seconds it has stood in the furrow with nobody at the handle
var _driven := -9                # the frame in which the ploughman last answered
const PATIENCE := 6.0            # so long it stands for a farmer; then the plough is taken off and it goes out by itself
var _was := 0.0
var _then_lie := false
var _ploughed := false
var _blocked := false
var _look := 0.0
var _rng := RandomNumberGenerator.new()

## Gives a field or a pen of the right level its buffalo (Game._make_node: so also after moving, turning, raising, loading).
static func settle(game: Game, bld: Game.Bld) -> void:
	if bld.id == "kandang":   # the pen's one animal lives a life of its own
		PenBeast.settle(game, bld)
		return
	if bld.id != "sawah" or bld.lvl < 2 or bld.node == null:
		return
	var k := Kerbau.new()
	k.g = game
	k.b = bld
	bld.node.set_meta("kerbau", k)
	bld.node.add_child(k)

## Is the furrow being drawn now (from the head of the furrow to its end)?
func pulling() -> bool:
	return doing == "plough" and path.size() == 2

## Is a farmer of this field at the plough now? (One who was called away, went home or stopped answering is none.)
func driven() -> bool:
	return driver != null and is_instance_valid(driver.node) and driver.work == b and driver.state == "work" and Engine.get_process_frames() - _driven <= 3

## The plough is taken off: nobody of the field came to hold it. It walks out by itself, and the plot is planted.
func _unhitch() -> void:
	Paddy.hold(b, false)
	_ploughed = true
	doing = "walk"
	driver = null
	driver_near = false

## Where the ploughman stands, on the map.
func handle() -> Vector2:
	var q := JOIN if path.size() > 2 else at - Vector2(sin(face), cos(face)) * BEHIND
	var p := b.node.transform * Vector3(q.x, 0, q.y)
	return Vector2(p.x, p.z)

## Agents._play, for a farmer at work in the field: while the buffalo ploughs, one of them walks behind it with a hand on the
## plough, and goes back to the routine afterwards. true = this farmer is busy with that now. (It is work like any other
## beat: what the field yields is counted before this is asked.)
static func drive(a: Agents, u: Agents.Unit, bld: Game.Bld, dt: float) -> bool:
	var k: Kerbau = bld.node.get_meta("kerbau", null) if bld.node != null and bld.node.has_meta("kerbau") else null
	if k == null or not is_instance_valid(k) or u.beat == null:
		return false
	var on := k.doing == "plough" and k.path.size() >= 2
	if not on:
		if k.driver == u:   # done: back to the first beat of the season that has a place
			k.driver = null
			k.driver_near = false
			for q: Life.Beat in u.beats:
				if not q.here and (q.at == "" or q.at == Life.season(bld.prog)):
					a._start_beat(u, bld, q)
					break
		return false
	if not k.driven():
		k.driver = u
		k.driver_near = false
	if k.driver != u:
		return false
	k._driven = Engine.get_process_frames()
	var want := k.handle()
	var d := want - u.pos
	var far := d.length()
	var mv := D.WALK * 0.9 * dt
	u.walking = false
	u.lift = 0.0
	if far > maxf(mv, 0.04):
		u.pos += d / far * mv
		a._face(u, d, dt)
		u.vel = D.WALK * 0.9
		u.anim = "walk" if far > 0.3 else "carry"
	else:
		u.pos = want
		a._face(u, k.heading(), dt)
		u.vel = k.going
		u.anim = "carry" if k.going > 0.1 else "idle"   # (both hands forward, on the handle)
	k.driver_near = far < 0.25
	return true

func _ready() -> void:
	add_to_group("kerbau")
	_rng.seed = hash(Vector2i(b.i * 7 + 3, b.j))
	beast = Chars.make_animal("kerbau")
	add_child(beast)
	far = MeshInstance3D.new()
	far.mesh = Models.mesh("kerbau_far" if b.id == "sawah" else "kerbau_pen")
	far.visible = false
	add_child(far)
	if b.id == "sawah":
		plough = MeshInstance3D.new()
		plough.mesh = Models.mesh("plough")
		plough.visible = false
		add_child(plough)
		bird = MeshInstance3D.new()
		bird.mesh = Models.mesh("egret")
		bird.position = Vector3(0.0, 0.365, -0.06)
		bird.rotation.y = 0.5
		add_child(bird)
		at = Vector2(_rng.randf_range(LANE.x, LANE.y), Paddy.LANE_Z)
		face = PI * 0.5 if _rng.randf() < 0.5 else -PI * 0.5
	else:
		at = PEN[2]
		face = 0.5
	wait = _rng.randf_range(0.5, 2.0)
	_place()

## Where it is on the map.
func where() -> Vector2:
	var p := b.node.transform * Vector3(at.x, 0, at.y)
	return Vector2(p.x, p.z)

## The way it faces on the map (unit vector).
func heading() -> Vector2:
	var d := b.node.transform.basis * Vector3(sin(face), 0, cos(face))
	return Vector2(d.x, d.z).normalized()

func _process(dt: float) -> void:
	if g == null or b.node == null:
		return
	clock += dt
	if b.prog < _was - 0.5:
		since += 1
	_was = b.prog
	lie = move_toward(lie, 1.0 if doing == "lie" else 0.0, dt * 0.7)
	if path.is_empty():
		_think(dt)
	going = 0.0
	if not path.is_empty() and lie <= 0.0:
		_walk(dt)
	_place()
	if not Agents.HEADLESS and beast.visible:
		Chars.pose_animal(beast, going * 2.2, clock)

func _place() -> void:
	var on_lane := b.id == "sawah" and absf(at.y - Paddy.LANE_Z) < Paddy.LANE_W * 0.5
	position = Vector3(at.x, move_toward(position.y, LANE_Y if on_lane else 0.0, 0.004), at.y)
	rotation.y = face
	var rig: CamRig = g.agents.rig if g.agents != null else null
	var near := rig == null or rig.zoom < CamRig.FAR   # (from the map's height its legs cannot be made out)
	beast.visible = near
	far.visible = not near
	beast.position.y = -0.135 * lie      # down on its belly, the legs in the mud
	beast.rotation.z = 0.16 * lie
	far.position.y = -0.135 * lie
	if plough != null:
		plough.visible = pulling()   # put to it at the head of the furrow, taken off at its end
		bird.visible = near and lie < 0.15        # the egret is off while it rolls in the mud
		bird.position.y = 0.365 + 0.006 * sin(clock * 2.3)

## Somebody right in front of it (or all but under it)?
func _someone_ahead() -> bool:
	_look -= 1.0
	if _look > 0.0:
		return _blocked
	_look = 6.0   # every sixth frame it moves
	var inv := b.node.transform.affine_inverse()
	var fwd := Vector2(sin(face), cos(face))
	_blocked = false
	if g.agents == null:
		return false
	for l: Array in [g.agents.folk, g.agents.kin]:
		for u: Agents.Unit in l:
			if absf(u.pos.x - b.i - 1.5) > 2.6 or absf(u.pos.y - b.j - 1.5) > 2.6:
				continue
			if u == driver:
				continue
			var q := inv * Vector3(u.pos.x, 0, u.pos.y)
			var d := Vector2(q.x, q.z) - at
			var ahead := d.dot(fwd)
			if ahead > 0.0 and ahead < 0.6 and absf(d.dot(Vector2(fwd.y, -fwd.x))) < 0.16:   # (a farmer in the water beside the path is not in the way)
				_blocked = true
				return true
	return false

func _walk(dt: float) -> void:
	var d := path[0] - at
	if d.length() < 0.015:   # there (near enough: no last sideways step)
		path.pop_front()
		if path.is_empty():
			_arrived()
		return
	var diff := wrapf(atan2(d.x, d.y) - face, -PI, PI)
	var quick := 1.5 if doing == "plough" else 1.0
	face += clampf(diff, -TURN * quick * dt, TURN * quick * dt)
	going = 0.08   # shifting its feet as it turns
	if pulling():   # the plough never goes by itself: it stands until a farmer of the field has the handle
		if not driven():
			driver = null
			driver_near = false
		if not driver_near:
			_await += dt
			if _await > PATIENCE:
				_unhitch()
			return
		_await = 0.0
	if absf(diff) < 0.25 and not _someone_ahead():
		var s := minf((PULL if doing == "plough" else WALK) * dt, d.length())
		at += Vector2(sin(face), cos(face)) * s   # always the way it faces
		walked += s
		going = WALK

func _arrived() -> void:
	if doing == "plough":
		Paddy.hold(b, false)
		_ploughed = true
		doing = "stand"
		wait = 1.5
	elif _then_lie:
		_then_lie = false
		doing = "lie"
		wait = _rng.randf_range(7.0, 13.0)
	else:
		doing = "stand"
		wait = _rng.randf_range(2.0, 5.0)   # grazing, looking about (Chars.pose_animal)

## Time to plough the back plot: it has just been cut, and the planters are not there yet. (A batch is short: it starts
## at once or not at all, and Paddy plants the plot as soon as it is out.)
func plot_free() -> bool:
	if b.workers == 0 and b.prog == 0.0:
		return false
	return b.prog > Game.RICE_CUT + Paddy.CUT[1].y * (0.985 - Game.RICE_CUT) + 0.005 or b.prog < 0.05

func _think(dt: float) -> void:
	wait -= dt
	var night := g.sky.is_night()
	if doing == "lie":
		if wait > 0.0 or night:
			return
		doing = "stand"   # up again
		wait = 1.6
		return
	if wait > 0.0 or lie > 0.0:
		return
	if b.id == "kandang":
		if night or _rng.randf() < 0.4:
			_then_lie = true
		path = [PEN[_rng.randi() % PEN.size()]]
		if path[0].distance_to(at) < 0.02:
			path = [PEN[(PEN.find(path[0]) + 1) % PEN.size()]]
		doing = "walk"
		return
	var in_wallow := at.y < Paddy.LANE_Z - 0.1
	var free := plot_free()
	if not free:
		_ploughed = false
	path = []
	if in_wallow:
		path.append(Vector2(Paddy.WALLOW.x, Paddy.LANE_Z))   # up on to the path first
	var due := since >= (EVERY - 2 if b.prog > 0.5 else EVERY - 1)
	if free and due and not _ploughed and not night and b.workers > 0:   # (nobody works there: no ploughing)
		path.append(ENTRY)
		path.append_array(FURROWS)
		doing = "plough"
		_await = 0.0
		since = -1 if b.prog > 0.5 else 0
		Paddy.hold(b, true)
	elif not night and b.workers > 0 and b.prog > Game.RICE_GOLD and due:   # the harvest is near: it waits where it will go down to plough
		if at.distance_to(ENTRY) > 0.05:
			path.append(ENTRY)
			doing = "walk"
		else:
			wait = 0.6
	elif night or _rng.randf() < 0.28:
		if in_wallow:
			path = []   # it is there already
		else:
			path.append(Vector2(Paddy.WALLOW.x, Paddy.LANE_Z))
		path.append(Paddy.WALLOW)
		_then_lie = true
		doing = "walk"
	else:
		var x := _rng.randf_range(LANE.x, LANE.y)
		if absf(x - at.x) < 0.5:
			x = LANE.x if at.x > (LANE.x + LANE.y) * 0.5 else LANE.y
		path.append(Vector2(x, Paddy.LANE_Z))
		doing = "walk"

func _exit_tree() -> void:
	if b != null and doing == "plough":
		Paddy.hold(b, false)
