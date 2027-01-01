class_name Sight
extends RefCounted
## Who is to be seen, whatever stands before them: the one place that says so, for those who ask for it:
##   * Walk, every frame, for the villager who is followed or walked (frame);
##   * EventCam, for the people of an event the camera has been taken to (show, hide);
##   * and with nobody to follow, the ground under the trees (woods) and the people at work in the one place in view.
## Whoever is followed or walked goes first. It never jumps from the one to the other: it shuts, and opens again.
## SeeThrough then lets the roofs, walls and trees go that are in the way, going by what is written here.

const LEAVES := 7.0          # nearer than this the crowns over the ground one looks at go

var on := false              # there is somebody to be seen
var at := Vector3.ZERO       # the middle of them: chest height
var r := 0.0                 # how far about them it is kept clear of trees (0: shut)
var eyes: Array = []         # those to be seen: [where they stand (Vector2), how high]
var wide := 0.0              # this much wider than for a single villager
var wood_at := Vector3.ZERO  # the same for the trees: as far back as the hindmost of them stands, along the way to the eye...
var wood_r := 0.0            # ...and wide enough for those at the ends of the row (for a single villager: at and r)
var _back := 0.0
var _more := 1.0
var keep: Game.Bld           # never opened: the house the event is about (a roof on fire)
var woods := false           # nobody to be seen: the ground under the crowns
var woods_at := Vector3.ZERO
var woods_r := 0.0
var event := false           # it is an event's just now
var _want := false           # an event asks for it...
var _at := Vector3.ZERO      # ...here
var _size := 0.0
var _eyes: Array = []
var _er := 0.0
var _keep: Game.Bld
var _ramp := 1.0
var _was := 0.0
var _view := Vector4.INF     # the view for which woods_at was found
var _again := 0.0
var shop: Game.Bld           # the workplace in the free view
var _settled := false

## Asked at the same rate as the rays. Pause over a workplace before looking in, so sweeping the view across
## the village leaves its roofs on. An open building card can put the workshop off centre.
func workplace(g: Game, rig: CamRig, selected: Game.Bld) -> Array:
	if not woods or is_instance_valid(rig.front_row):
		return []
	var b := selected
	if b == null and rig.zoom <= CamRig.CLOSE + (0.4 if _settled else 0.0):
		# From where the centre ray meets the hillside, come back up to chest height.
		var dir := rig.dir()
		var p := woods_at + dir * (rig.lift() / dir.y)
		b = g.occ.get(Vector2i(floori(p.x), floori(p.z)))
	if b != shop:
		shop = b
		_settled = false
		return []
	if b == null or b.slots == 0 or b.woe != "" or not is_instance_valid(b.node) or not b.node.is_visible_in_tree():
		return []
	_settled = true
	var plot := Rect2(b.i, b.j, b.w(), b.d()).grow(0.2)
	var screen := Rect2(Vector2.ZERO, rig.vp_size())
	var out: Array = []
	for u: Agents.Unit in g.agents.folk:
		var working := u.work == b and (u.state == "work" or u.state == "work_walk")
		if not working and not (u.visit == b and u.state == "ev_at"):
			continue
		if u.gone or not plot.has_point(u.pos) or not u.node.is_visible_in_tree():
			continue
		var feet := u.node.global_position
		if screen.has_point(rig.screen_of(feet + Vector3.UP * 0.3)):
			# A weaver's shuttle, for example, moves well below a standing person's chest.
			# Read both palms once per look, after the pose is complete. Customs.palm is in parent space.
			var hands: Array[Vector3] = []
			if working and not u.walking and u.node.has_meta(&"rig"):
				var parent := u.node.get_parent_node_3d()
				for side in 2:
					hands.append(parent.to_global(Customs.palm(u.node, side)))
			out.append([u.pos, feet.y, hands])
	return out

## The people of an event: the middle of them, how wide a window takes them all in, and [where, how high] for each.
func show(p: Vector3, size: float, who: Array, but: Game.Bld = null) -> void:
	_want = true
	_at = p
	_size = size
	_eyes = who
	_keep = but

func hide() -> void:
	_want = false

## Those an event's camera is on its way to ([] once it is there): the houses before them can be read meanwhile.
func coming() -> Array:
	return _eyes if _want and not on else []

## Every frame, from Walk: `on_` somebody is followed or walked, who stands at p; `rw` the radius for them, already eased.
func frame(dt: float, rig: CamRig, on_: bool, p: Vector3, who: Array, rw: float, wood := false) -> void:
	var ev := _want and not on_ and rig.zoom < 9.0
	_er = lerpf(_er, _size if ev else 0.0, 1.0 - exp(-dt * 8.0))
	if not ev and _er < 0.03:
		_er = 0.0
	var other := event != ev and (ev or on_)
	if other and r < 0.03:   # it is shut: the other one's turn
		event = ev
		_ramp = 0.0 if (_er if ev else rw) > 0.3 else 1.0   # (it has been waiting: open from nothing)
		other = false
	_ramp = minf(1.0, _ramp + dt * 4.0) if woods_r <= 0.0 else 0.0   # (the woods close first)
	var r_was := r
	on = (ev if event else on_) and not other
	r = (_er if event else rw) * _ramp
	if other:   # still shutting for the one before
		r = lerpf(r_was, 0.0, 1.0 - exp(-dt * 10.0))
		if r < 0.03:
			r = 0.0
	if on:
		at = _at if event else p
		eyes = _eyes if event else who
		wide = maxf(0.0, _size - 1.2) if event else 0.0
	keep = _keep if on and event else null
	_company(dt, rig.dir())
	# over the forest, with nobody to watch
	woods = wood and not on and not _want and r <= 0.0 and rig.zoom < LEAVES
	if not woods:
		shop = null
		_settled = false
	var size := rig.zoom * 0.42 * smoothstep(LEAVES, LEAVES - 1.5, rig.zoom) if woods else 0.0
	woods_r = lerpf(woods_r, size, 1.0 - exp(-dt * (5.0 if woods else 10.0)))
	if not woods and woods_r < 0.04:
		woods_r = 0.0
	var view := Vector4(rig.target.x, rig.zoom, rig.target.z, rig.stance())
	_again -= dt
	if woods and view != _view and _again <= 0.0:   # (from below the ground: a tree that stands in the very middle is what one is looking at, and stays)
		woods_at = rig.land_at(rig.vp_size() * 0.5) - Vector3(0, 0.5, 0)   # (on a hill the land seen is not where the view aims)
		_view = view
		_again = 0.1
	RenderingServer.global_shader_parameter_set("see_dir", rig.dir())
	var see := Vector4(wood_at.x, wood_at.y, wood_at.z, wood_r) if woods_r <= 0.0 else Vector4(woods_at.x, woods_at.y, woods_at.z, woods_r)
	if see.w > 0.0 or _was > 0.0:
		RenderingServer.global_shader_parameter_set("see_at", see)
	_was = see.w

## A company takes more room than one villager. The graphics chip knows only one spot and how wide (see_way.gdshaderinc):
## a tree behind that spot stays, and so does one before the last of a long row. So the spot moves back along the way to the
## eye to the hindmost of them, and the room grows until it holds them all.
func _company(dt: float, d: Vector3) -> void:
	var back := 0.0
	var more := 1.0
	if on and event and eyes.size() > 1 and r > 0.3:
		var flat := Vector2(d.x, d.z)
		var rise := d.y / flat.length()
		var way := flat.normalized()
		var front := 0.0
		var side := 0.0
		for e: Array in eyes:
			var v := (e[0] as Vector2) - Vector2(at.x, at.z)
			back = maxf(back, -v.dot(way))
			front = maxf(front, v.dot(way))
			side = maxf(side, absf(v.cross(way)))
		back = minf(back, 4.6)
		more = clampf(maxf((side + 0.15) / 0.8, minf((maxf(front, back) * rise - 0.3) / 0.28, r * 1.25)) / r, 1.0, 1.6)
	if r <= 0.0 or not event:
		_back = back
		_more = more
	else:
		_back = move_toward(_back, back, dt * 4.0)
		_more = move_toward(_more, more, dt * 1.5)
	wood_r = r * _more
	wood_at = at - d / Vector2(d.x, d.z).length() * _back
