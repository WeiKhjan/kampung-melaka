class_name EventCam
extends RefCounted
## The camera at an event: a feast, a wedding, a funeral, a birth, a fire, a flood, a tiger, a ship, a chapter of the
## kampung's story. Whenever the game takes the view to people (Moments, and the notes and buttons that go and see:
## UI.go_see) it comes down beside them as Follow does, and whatever stands before them turns see-through (Sight).
##   * WHO: the people of the scene itself (its Festival.Act); the tiger or the raiders and whoever stands up to them;
##     the one person a note is about; else whoever is about the place. Those who straggle far off are left out.
##   * HOW NEAR: so that they fill the free part of the screen, between the bars, notes and panels: one person as near as
##     Follow, a crowd as far off as it takes. Where nobody is (yet), as far as whoever sent the camera says.
##     A note about a place, not about people, shows the place, and whoever stands about it.
##   * HOW LONG: it stays with them as they move, until it is over; then the window shuts and the view rests where it is.
##     A drag, a pinch, a tap on the map, Esc, a panel or another card, following somebody, or the camera being sent
##     elsewhere, and it lets go at once.
##   * GONE IS GONE: whoever takes the view away by hand has done with this event. Its later scenes, the same event at
##     another place, do not call the camera back (left; asked by Moments). A note that is pressed always goes there.
## It never starts by itself: when the camera goes anywhere, and whether it may (Prefs.auto_cam), is up to Moments.

const NEAREST := 3.6         # one person, as Follow...
const NEAREST_TALL := 3.0    # ...and on an upright phone, where the picture is narrow and tall
const PLACE := 4.8           # a place, and whoever happens to be about it
const BUILDING := 6.5        # a building, with what lies at it (the harbour and the ship)
const FARTHEST := 8.0        # a crowd (the window works nearer than 9)
const TALL := 0.62           # a body with something on its head
const ABOUT := 4.6           # tiles from the middle of a scene: whoever is further off is on their way, or a straggler
const NEAR := 2.4            # the same where there is no scene, only a place
const SAME := 0.6            # scenes so near each other are at one place
const HOLD := 45.0           # seconds at a place, or with one person, that has no end of its own
const JUMP := 6.0            # a place that moves so far at once is another one: this is over

var main: Node
var g: Game
var rig: CamRig
var ui
var on := false
var who: Array[Agents.Unit] = []   # those in the picture
var centre := Vector3.ZERO         # the middle of them, chest high
var size := 0.0                    # the radius of the window
var free := Rect2()                # the part of the screen they are to be in
var _where := Callable()
var _act: Festival.Act
var _ask := 6.5
var _p := Vector3.ZERO
var _t := 0.0
var _find_t := 0.0
var _one := false                  # the event is one person
var _had := ""                     # the panel that was open when it began
var _aim := Vector3.INF            # where the camera is sent, and how near
var _zoom := 0.0
var _seen := false                 # the window has been set for these people
var _least := 0.0                  # never nearer than this (the director's groups and journeys: Programme)
var _clock := 0.0                  # the player's own seconds
var _cast: Array = []              # these people and nobody else (the director knows whom it shows)

func _init(m: Node) -> void:
	main = m
	g = m.game
	rig = m.rig
	ui = m.ui
	rig.dragged.connect(by_hand)
	rig.touched.connect(by_hand)
	rig.tapped.connect(func(_at: Vector2) -> void: by_hand())

## Off to an event: `where` is the place now, at any time it is asked (Vector3.INF: it is over).
func go(where: Callable, zoom: float, least := 0.0, cast: Array = []) -> void:
	var p: Vector3 = where.call()
	if p == Vector3.INF:
		return
	_where = where
	_act = null
	if g.fest != null and cast.is_empty():   # (a scene is kept by itself: the next one is another event; and where the director has said whom it shows, a dance beside them is not it)
		for x: Festival.Act in g.fest.acts:
			if x.where() != Vector3.ZERO and _flat(x.where()).distance_to(_flat(p)) < SAME and (_act == null or x.parts.size() > _act.parts.size()):
				_act = x
	on = true
	who = []
	free = Rect2()
	_ask = zoom
	_least = least
	_cast = cast
	_p = p
	_t = 0.0
	_find_t = 0.0
	_one = false
	_aim = Vector3.INF
	_seen = false
	_had = _panel()
	rig.home()   # what goes on there is laid out for the usual angle
	tick(0.0)

const LEFT := 240.0          # seconds for which an event that has been left is not gone back to
const BESIDE := 6.0          # so near the place of it, what comes next belongs to it
var _left: Array = []        # [where it was, which event ("": a mere place), when]

## Which event a scene belongs to: the day's feast, wedding or funeral with all its scenes, a story that is told, or itself alone.
func _event(act: Festival.Act) -> String:
	if act == null:
		return ""
	var f: Festival = g.fest
	if act.own:
		return "%d/%s/%s" % [g.day, f.today.get("id", ""), "" if f.events.now.is_empty() else "%s %s %s" % [f.events.now["kind"], f.events.now["comm"], f.events.now["home"]]]
	return "%d/%s" % [g.day, act.topic] if act.topic != "" else "scene %d" % act.get_instance_id()

## The player has taken the view away.
func by_hand() -> void:
	if not on:
		return
	var p := _place()
	_left.append([_flat(p if p != Vector3.INF else _p), _event(_act), _clock])
	if _left.size() > 6:
		_left.pop_front()
	let_go()

## Has the player done with what is going on there? `act`: the scene it is about, if it is one. The same event is known by its
## name wherever it has gone; what has no name by its place. Another event at the same house is another event.
func left(p: Vector3, act: Festival.Act = null, beside := BESIDE) -> bool:
	_left = _left.filter(func(e: Array) -> bool: return _clock - float(e[2]) < LEFT)
	var it := _event(act)
	for e: Array in _left:
		if it != "" or e[1] != "":
			if it == e[1]:
				return true
		elif (e[0] as Vector2).distance_to(_flat(p)) < beside:
			return true
	return false

## The view is the player's again: the camera stops where it is and the window shuts.
func let_go() -> void:
	if not on:
		return
	_over()
	if _aim != Vector3.INF and rig._has_goal and rig._goal.distance_to(_aim) < 0.01:   # (unless it has been sent elsewhere)
		rig._has_goal = false
		rig._zoom_goal = -1.0

## It is over: the window shuts, and the camera comes to rest there.
func _over() -> void:
	on = false
	who = []
	_act = null
	_where = Callable()
	main.walk.sight.hide()

func _panel() -> String:
	if ui.sheet.visible:
		return "sheet " + ui.sheet_kind
	if is_instance_valid(ui._card_dim) and not ui._card_dim.is_queued_for_deletion():
		return "card"
	if ui.pop_panel != null and is_instance_valid(ui.pop_panel) and not ui.pop_panel.is_queued_for_deletion():
		return "pop"
	return ""

func tick(dt: float) -> void:
	_clock += dt
	if not on:
		return
	var open := _panel()
	if (open != "" and open != _had) or (main.walk.mode != "" and not main.walk.out()) or not ui.placing.is_empty():
		let_go()
		return
	if _aim != Vector3.INF and rig._goal != _aim:   # somebody has sent the camera elsewhere
		_over()
		return
	_had = open
	_t += dt
	var p := _place()
	if p == Vector3.INF or p.distance_to(_p) > JUMP or (_t > HOLD and _act == null and not _foe(p)):
		_over()
		return
	_p = p
	_find_t -= dt
	if _find_t <= 0.0:
		_find_t = 0.25
		_look()
	_frame(dt)

func _place() -> Vector3:
	if _act != null:
		return _act.where() if g.fest.acts.has(_act) and not _act.over else Vector3.INF
	return _where.call() if _where.is_valid() else Vector3.INF

static func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)

## The ruler's litter or elephant on a feast day: those who are by it, and they change as it goes (Outing).
func _court() -> bool:
	return g.outing.on() and _flat(g.outing.where()).distance_to(_flat(_p)) < 0.1

func _foe(p: Vector3) -> bool:
	return g.agents.has_foe() and g.agents.foe_at() == p

# ---------- who ----------

func _fits(u: Agents.Unit) -> bool:
	return not u.gone and is_instance_valid(u.node) and u.node.is_visible_in_tree()

func _look() -> void:
	var a = g.agents
	var p := _flat(_p)
	if _act != null:
		who = []
		for x: Festival.Act in g.fest.acts:   # (a table and a dance beside it are one feast)
			if x != _act and _flat(x.where()).distance_to(p) > SAME:
				continue
			for q: Festival.Part in x.parts:
				if not _fits(q.u) or q.inside:
					continue
				# (whoever walks off to somewhere else is let go as soon as they have left the others: the picture would grow
				# with every step they take, and then jump back)
				if q.u.pos.distance_to(p) < (NEAR if q.mode == Festival.GO and q.goal.distance_to(p) > ABOUT else ABOUT):
					who.append(q.u)
		return
	if _foe(_p):
		who = []
		for f in a.foes:
			if _fits(f) and not f.dead and f.pos.distance_to(p) < ABOUT:
				who.append(f)
		for l: Array in [a.guards, a.heroes, a.folk]:
			for u: Agents.Unit in l:
				if _fits(u) and u.foe != null and u.pos.distance_to(p) < NEAR:
					who.append(u)
		return
	if _court():
		who = []
		for u: Agents.Unit in g.outing.cast():
			if _fits(u):
				who.append(u)
		return
	if not _cast.is_empty():
		who = []
		for u: Agents.Unit in _cast:
			if _fits(u) and u.pos.distance_to(p) < ABOUT:
				who.append(u)
		_one = _cast.size() == 1
		return
	if _one:
		return
	if a.kancil != null and _fits(a.kancil) and a.kancil.pos.distance_to(p) < 0.1:
		who = [a.kancil]
		_one = true
		return
	who = who.filter(func(u: Agents.Unit) -> bool: return _fits(u) and u.pos.distance_to(p) < ABOUT)
	if who.is_empty():
		for l: Array in [a.folk, a.kin, a.guards, a.heroes, a.clergy]:
			for u: Agents.Unit in l:
				if not _fits(u):
					continue
				var d := u.pos.distance_to(p)
				if d < 0.05 and _t == 0.0:   # it is about them and nobody else
					who = [u]
					_one = true
					return
				if d < NEAR and who.size() < 8:
					who.append(u)

# ---------- how near ----------

## Where the camera looks from at this zoom (CamRig.dir, ahead of time).
static func _dir(z: float, turned := 0.0) -> Vector3:
	var c := smoothstep(CamRig.FAR, CamRig.CLOSE, z)
	var d := Vector3(CamRig.DIR.x, lerpf(CamRig.DIR.y, CamRig.LOW_Y, c), CamRig.DIR.z).normalized()
	return d if turned == 0.0 else d.rotated(Vector3.UP, turned)

## The part of the screen that nothing lies over. It only ever shrinks while one is there: a note that fades does not move the view.
func _free() -> Rect2:
	var s := rig.vp_size()
	var top := 0.0
	var end := s.y
	var right := s.x
	if ui.visible and not ui.hidden:
		var tall := s.x < s.y * 1.2
		top = ui._top_bottom
		if tall and ui.quest_box.visible:
			top = ui.quest_box.position.y + ui.quest_box.size.y
		for c in ui.toasts.get_children():
			if c is Control and not c.is_queued_for_deletion():
				top = maxf(top, ui.toasts.position.y + (c as Control).position.y + (c as Control).size.y)
		if ui.sheet.visible and ui.sheet.size.x < s.x * 0.6 and ui.sheet.position.x > s.x * 0.3:
			right = ui.sheet.position.x
		elif ui.sheet.visible:
			end = ui.sheet.position.y
		elif ui.bar.visible:
			end = ui.bar.position.y
		if main.walk.card.visible and main.walk.card.size.x > s.x * 0.5:   # (a look from a walk, on an upright phone)
			top = maxf(top, main.walk.card.position.y + main.walk.card.size.y)
	if not ui._bars.is_empty() and ui._bars[0].visible:
		top = maxf(top, s.y * 0.085)
		end = minf(end, s.y * 0.915)
	top = minf(top, s.y * 0.45)
	end = maxf(end, top + s.y * 0.3)
	return Rect2(0, top, right, end - top)

func _frame(dt: float) -> void:
	var now := _free()
	if free.size == Vector2.ZERO or _had != "" or absf(now.size.x - free.size.x) > 1.0:
		free = now
	else:
		var a := maxf(free.position.y, now.position.y)
		var b := minf(free.end.y, now.end.y)
		free = Rect2(0, a, now.size.x, b - a) if b - a > rig.vp_size().y * 0.28 else now
	var s := rig.vp_size()
	var pts: Array[Vector3] = []
	for u in who:
		if _fits(u):
			pts.append(u.node.global_position)
	var fire: Game.Bld = null
	var b: Game.Bld = g.occ.get(Vector2i(_flat(_p).floor()))
	if b != null and b.woe == "fire":
		fire = b
	var least := maxf(NEAREST if s.x > s.y else NEAREST_TALL, _least)
	var only := _act == null and not _one and not _foe(_p) and _cast.is_empty() and not _court()   # a place, not people: that is what the camera looks at
	var z := _ask
	var box := Rect2()
	var d := rig.dir()
	if rig.heading() != CamRig.spin:   # on its way back to the usual angle: as it will be
		d = _dir(rig.zoom, rig.heading())
	var right := Vector3.UP.cross(d).normalized()
	var up := d.cross(right)
	var lows: Array[float] = []
	for q in pts:
		lows.append(q.y)
	lows.sort()
	if pts.is_empty():
		box = Rect2(_p.dot(right), _p.dot(up) + 0.3 * up.y, 0, 0)
	else:
		if fire != null:   # and the roof it is all about
			pts.append(Vector3(_p.x, maxf(0.5, g.haz._top(fire) * 0.85), _p.z))
		z = clampf(_zoom if _seen else 5.0, least, FARTHEST)
		for round_ in 2:   # (how near it is decides how steep it looks down, and that how much room they take)
			d = _dir(z, rig.heading())
			up = d.cross(right)
			while true:
				box = _box(pts, right, up)
				var per := maxf((box.size.x + 0.7) / (free.size.x * 0.9), (box.size.y + 0.3) / (free.size.y * 0.9))   # tiles to a pixel
				z = per * minf(s.x, s.y)
				if z <= FARTHEST or pts.size() < 3:
					break
				var far := 0   # too wide for one picture: without whoever is furthest off
				var m := box.get_center()
				for k in (pts.size() if fire == null else pts.size() - 1):   # (never the roof)
					if Vector2(pts[k].dot(right), pts[k].dot(up)).distance_to(m) > Vector2(pts[far].dot(right), pts[far].dot(up)).distance_to(m):
						far = k
				pts.remove_at(far)
			z = clampf(z, least, FARTHEST)
	if only:
		z = minf(_ask, PLACE if b == null else BUILDING)
		d = _dir(z, rig.heading())
		up = d.cross(right)
		if not pts.is_empty():
			box = _box(pts, right, up)
	# the middle of them, on the ground they stand on
	@warning_ignore("integer_division")
	var ground: float = minf(lows[-1], lows[lows.size() / 2] + 0.5) if not lows.is_empty() else 0.0
	var c := box.get_center()
	var chest := _on_plane(c, right, up, d, ground + 0.3)
	# the camera looks past them so that they stand in the middle of the free part
	var per_px := z / minf(s.x, s.y)
	var off := free.get_center() - s * 0.5
	var lift := 0.28 * smoothstep(CamRig.FAR, CamRig.CLOSE, z)
	var look := _on_plane(c + Vector2(-off.x, off.y) * per_px, right, up, d, lift)
	var aim := Vector3(look.x, 0, look.z) if not only and not pts.is_empty() else _p
	if _aim == Vector3.INF or pts.size() < 3 or aim.distance_to(_aim) > 0.07 * z:   # (a crowd that mills about does not rock the view)
		_aim = Vector3(clampf(aim.x, 2.0, Terrain.N - 2.0), 0, clampf(aim.z, 2.0, Terrain.N - 2.0))
	if _zoom <= 0.0 or not _seen or absf(z - _zoom) > 0.08 * _zoom:
		_zoom = z
	rig.glide(_aim, _zoom)
	# the window: wide enough for all of them
	if pts.is_empty():
		main.walk.sight.hide()
		_seen = false
		return
	var rad := clampf(_zoom * 0.34, 0.9, 1.8)
	var eyes: Array = []
	for q in pts:
		for h: float in [0.0, TALL]:
			rad = maxf(rad, Vector2(q.dot(right), q.dot(up) + h * up.y).distance_to(Vector2(chest.dot(right), chest.dot(up))) + 0.3)
		eyes.append([_flat(q), q.y])
	var ease_ := 1.0 - exp(-dt * 5.0)
	centre = centre.lerp(chest, ease_) if _seen else chest
	size = lerpf(size, rad, ease_) if _seen else rad
	_seen = true
	main.walk.sight.show(centre, size, eyes, fire)

## The room people take on the screen, from their feet to the top of their hats.
static func _box(pts: Array[Vector3], right: Vector3, up: Vector3) -> Rect2:
	var box := Rect2(pts[0].dot(right), pts[0].dot(up), 0, 0)
	for q in pts:
		box = box.expand(Vector2(q.dot(right), q.dot(up))).expand(Vector2(q.dot(right), q.dot(up) + TALL * up.y))
	return box

## The point at this height which is seen at `c` (along the screen's right and up).
static func _on_plane(c: Vector2, right: Vector3, up: Vector3, d: Vector3, y: float) -> Vector3:
	var p := right * c.x + up * c.y
	return p + d * ((y - p.y) / d.y)
