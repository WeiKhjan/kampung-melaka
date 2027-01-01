class_name ReviewEvent
extends RefCounted
## --check=eventcam: the camera at every kind of event (EventCam, Sight). Each is set going as the game itself does it, or by
## a tap on its note; then a tall tree and a house are put between the camera and the people, and it is asked:
##   is the camera close; do the people stand in the free part of the screen (wide, and a phone held upright); is the window
##   round them, and do the tree and the house wear it; is it all let go when the event is over, when the player drags the
##   map, opens a panel or taps it; and does nothing move by itself with the setting off.
## With a window and --shot=<file> --pick=<kind>: a picture of that one instead (--size as given by --resolution).
## (Everything new is asked for by name, so that the same script can be run against the game as it was.) Best with --demo=city.

const AUTO := ["feast", "bridal", "wedding", "birth", "funeral", "rite", "story", "launch", "fire", "flood", "tiger", "raid"]   # the camera goes by itself
const NOTES := ["person", "kancil", "ship", "first"]       # by a tap on the note
const ASKED := ["panel", "host"]                           # from the feast's own panel; a feast given from the hall

var m: Node
var g: Game
var a: Agents
var f: Festival
var mo: Moments
var ui: UI
var rig: CamRig
var bad := PackedStringArray()
var end_: Callable            # ends the event that is on
var act: Festival.Act
var one: Agents.Unit          # the event is this one person
var folk: Array = []          # or these
var place := Vector3.INF
var _low := false
var _put: Array = []          # what has been put in the way
var _whom: Agents.Unit        # ...of whom

static func run(main: Node) -> void:
	var r := ReviewEvent.new()
	r.m = main
	r.g = main.game
	r.a = r.g.agents
	r.f = r.g.fest
	r.mo = main.moments
	r.ui = main.ui
	r.rig = main.rig
	await r._all()

func _wait(secs: float) -> void:
	var t := 0.0
	while t < secs:
		await m.get_tree().process_frame
		t += minf(m.get_process_delta_time() / Engine.time_scale, 0.1) if Engine.time_scale > 0.0 else 0.016

func _sight() -> Object:
	return m.walk.get("sight")

func _r() -> float:
	return float(_sight().r) if _sight() != null else 0.0

func _all() -> void:
	Anim.ready()
	mo.on = true
	g.peace = true   # (no tiger of its own accord: those here are sent for)
	Prefs.auto_cam = true
	Prefs.quick_night = false
	Prefs.told_night = true
	Prefs.told_malam = true
	g.story.quiet = false
	g.sky.speed = 0.0
	g.sky.raining = false
	g.sky.next_rain = 99999.0
	g.sky.t = 0.2
	g.raid_cd = 99999.0
	g.kancil_cd = 99999.0
	g.tiger_cd = -1.0
	ui.set_speed(1)
	await _wait(1.0)
	var pick: String = m.arg("pick")
	if DisplayServer.get_name() != "headless" and m.arg("shot") != "" and pick != "":
		RenderingServer.render_loop_enabled = false   # (drawn in software a frame takes seconds)
		await _picture(pick)
		return
	var kinds: Array = AUTO + NOTES + ASKED
	if pick != "":
		kinds = pick.split(",")
	for tall: bool in [false, true]:
		m.get_window().size = Vector2i(390, 844) if tall else Vector2i(1280, 720)
		for k in 4:
			await m.get_tree().process_frame
		print("EVENTCAM a screen of %s" % str(rig.vp_size()))
		for k in kinds.size():
			await _one(kinds[k], tall, (k + (1 if tall else 0)) % 4)
	Prefs.auto_cam = false
	for kind: String in kinds:
		if AUTO.has(kind):
			await _off(kind)
	Prefs.auto_cam = true
	await _follow()
	for b: String in bad:
		print("bad: ", b)
	print("EVENTCAM %s" % ("all well" if bad.is_empty() else "%d things wrong" % bad.size()))

# ---------- one event ----------

func _clear() -> void:
	_unput()
	if end_.is_valid():
		end_.call()
	end_ = Callable()
	act = null
	one = null
	folk = []
	place = Vector3.INF
	f.forced = ""
	f.events.forced = ""
	for x: Festival.Act in f.acts.duplicate():
		f._close(x)
	f._plan.clear()
	m.walk.close()
	ui.close_sheet()
	ui.letterbox_off()
	for c in ui.toasts.get_children():
		c.queue_free()
	g.sky.raining = false
	g.sky.heavy = false
	g.sky.t = 0.25   # (nobody sleeps into the next one)
	mo._todo = []
	if mo.get("eye") != null:
		mo.eye.let_go()
	await _wait(0.8)
	mo._touch = 99.0
	rig._has_goal = false
	rig._zoom_goal = -1.0
	rig.target = Vector3(6, 0, 6)
	rig.zoom = 15.0

## A scene of the calendar or of a household, at its own hour.
func _scene(hour_: float, fest: String, event: String) -> void:
	while not f.on_day(g.day).is_empty():
		g.day += 1
	f.forced = fest
	f.events.forced = event
	f.events.now = {}
	f._day = g.day
	f._new_day()
	var entry: Array = []
	for p: Array in f._plan:
		if p[3] == "main" and (hour_ < 0.0 or absf(float(p[0]) - hour_) < 0.001) and entry.is_empty():
			entry = p
	f._plan = [entry] if not entry.is_empty() else []
	if entry.is_empty():
		return
	g.sky.t = fposmod(float(entry[0]) + 0.03, 1.0)
	f._direct()
	act = entry[4]
	f.forced = ""
	f.events.forced = ""

func _tap_note() -> void:
	# notes come one at a time (Notes): the one just sent waits its turn, here with nothing else before it but what shows
	var nt = ui.notes
	var want: Notes.Note = null
	for n: Notes.Note in nt.waiting + [nt.cur]:
		if n != null and n.where.is_valid() and (want == null or n.born >= want.born):
			want = n
	nt.waiting = nt.waiting.filter(func(n: Notes.Note) -> bool: return n == want)
	var till := Luck.ms() + 15000
	while want != null and nt.cur != want and Luck.ms() < till:
		await m.get_tree().process_frame
	await m.get_tree().process_frame
	await m.get_tree().process_frame
	var note: Control = null
	for c in ui.toasts.get_children():
		if c.has_meta("tap") and not c.is_queued_for_deletion():
			note = c
	if note == null or nt.cur != want:
		bad.append("no note to tap")
		return
	await Review._tap(m, note.get_global_rect().get_center())

func _stage(kind: String) -> void:
	match kind:
		"feast", "panel":
			if kind == "panel":
				Prefs.auto_cam = false
			_scene(-1.0, "cny", "")
			if kind == "panel":
				await _wait(1.0)
				Prefs.auto_cam = true
				ui.fui.open_feast()
		"bridal":
			_scene(0.29, "", "wedding:melayu")
		"wedding":
			_scene(0.44, "", "wedding:cina")
		"birth":
			_scene(0.2, "", "birth:melayu")
		"funeral":
			_scene(0.0, "", "funeral:cina")
		"rite":
			_scene(0.14, "", "funeral:melayu")
		"host":
			for r: String in D.FOOD:
				g.res[r] = 900.0
			f.today = {}
			ui.open_info(g.find("balai"))
			await _wait(0.2)
			var b: Button = null
			for c in ui.sheet.find_children("*", "Button", true, false):
				if (c as Button).text.contains(L.t("host")):
					b = c
			if b == null:
				bad.append("host: no button on the hall's panel (%s)" % f.host_reason())
				return
			b.pressed.emit()
			act = f.act("host")
			end_ = func() -> void: f.hosting = 0.001
		"fire":
			var at: Game.Bld = null
			for b in g.blds:
				if b.id == "rumah" and g.haz.can_burn(b) and (at == null or b.j + b.i > at.i + at.j):
					at = b
			g.haz.strike(at)
			act = g.haz.fires[-1].act
			end_ = func() -> void:
				for x: Hazard.Fire in g.haz.fires.duplicate():
					var fa: Variant = x.act
					g.haz._out(x, false)
					if fa != null:
						f._close(fa)
				g.haz.fires.clear()
		"flood":
			if not _low:   # (houses by the water, for the sampans to come to)
				_low = true
				Demo.low_houses(g, 3)
			g.haz.begin(0, 1.0)
			g.haz.rained = Hazard.RISE_AFTER + 1.0
			g.haz.level = 0.97
			g.haz._show()
			g.haz._wet()
			var t := 0
			while g.haz.evac == null and t < 200:
				t += 1
				await m.get_tree().process_frame
			act = g.haz.evac
			end_ = func() -> void:
				g.haz.storm = 0.0
				g.haz.level = 0.0
				g.haz._evac_end()
				g.haz._wet()
		"tiger":
			a.spawn_tiger()
			one = a.foes[-1]
			one.speed = 0.0
			g.spot.emit(L.t("tiger_warn"), 1, a.foe_at)
			end_ = _no_foes
		"raid":
			g.sky.t = 0.7
			a.spawn_raid(4)
			var t := 0
			Engine.time_scale = 4.0
			while (a.foes.is_empty()) and t < 4000:
				t += 1
				await m.get_tree().process_frame
			Engine.time_scale = 1.0
			for x in a.foes:
				x.speed = 0.0
			folk = a.foes.duplicate()
			g.spot.emit(L.t("raid_warn"), 1, a.foe_at)
			end_ = _no_foes
		"story", "launch":
			var c := 1 if kind == "story" else Kisah.N - 1
			g.sky.t = 0.32 if kind == "story" else 0.53
			g.kisah.jump(c, 0, kind == "launch")
			g.kisah._boat_refresh()
			g.kisah.forced = str(c + 1) + ("+" if kind == "launch" else "")
			f.snap_for = 3
			act = g.kisah._begin(c, kind == "launch")
			g.kisah.forced = ""
			if act != null:
				f.run(act, Kisah.KEY)
		"person":
			for u in a.folk:
				if u.node.visible and u.director == null and u.age == 1 and one == null:
					one = u
			one.pin = true
			g.hayat.mile(one, "job", ["b:sawah"])
			await _tap_note()
			var still := one   # (on their feet where they are: on the way to work they would walk out from behind the house that is set before them)
			still.director = m
			still.walking = false
			still.vel = 0.0
			Chars.pose(still.node, "idle", 1.0)
			end_ = func() -> void:
				if still.director == m:
					still.director = null
		"kancil":
			a.spawn_kancil()
			one = a.kancil
			one.speed = 0.0
			one.timer = 999.0
			g.spot.emit(L.t("kancil"), 2, func() -> Vector3:
				return Vector3(a.kancil.pos.x, 0, a.kancil.pos.y) if a.kancil != null else Vector3.INF)
			await _tap_note()
			end_ = func() -> void:
				if a.kancil != null:
					a.kancil.timer = 0.0
		"ship":
			var hb := g.find("pelabuhan")
			place = hb.center()
			var on := [true]
			g.spot.emit(L.t("ship_in", [L.t("ship_cina")]), 2, func() -> Vector3: return hb.center() if on[0] else Vector3.INF)
			await _tap_note()
			end_ = func() -> void: on[0] = false
		"first":
			place = g.find("istana").center() + Vector3(0, 0, 1.5)
			var on := [true]
			g.spot.emit(L.t("comm_first", [L.t("c_iban")]), 2, func() -> Vector3: return place if on[0] else Vector3.INF)
			await _tap_note()
			end_ = func() -> void: on[0] = false
	if act != null and not end_.is_valid():
		var x := act
		end_ = func() -> void: f._close(x)

func _no_foes() -> void:
	for x in a.foes:
		if is_instance_valid(x.node):
			x.node.queue_free()
	a.foes.clear()
	a.raid = {}
	if is_instance_valid(a.raid_boat):
		a.raid_boat.queue_free()
		a.raid_boat = null

## Those who have been called come running, and take their places (the time goes by faster).
func _gather() -> void:
	Engine.time_scale = 6.0
	var t := 0.0
	while t < 25.0 and act != null and _people().size() < 3:
		await m.get_tree().process_frame
		t += minf(m.get_process_delta_time() / 6.0, 0.1)
	Engine.time_scale = 1.0

func _where() -> Vector3:
	if act != null:
		return act.where()
	if one != null and is_instance_valid(one.node):
		return Vector3(one.pos.x, 0, one.pos.y)
	if not folk.is_empty():
		return Vector3(folk[0].pos.x, 0, folk[0].pos.y)
	return place

## The people the camera was sent to see.
func _people() -> Array:
	var out: Array = []
	if act != null:
		var p := act.where()
		for q: Festival.Part in act.parts:
			if is_instance_valid(q.u.node) and q.u.node.visible and not q.inside and q.mode != Festival.GO and q.u.pos.distance_to(Vector2(p.x, p.z)) < 3.2:
				out.append(q.u)
	elif one != null:
		out.append(one)
	else:
		for u: Agents.Unit in folk:
			if is_instance_valid(u.node) and u.pos.distance_to(folk[0].pos) < 3.2:
				out.append(u)
	return out

## The free part of the screen, seen with other eyes than EventCam's: below the bar at the top, above the one at the foot.
func _open() -> Rect2:
	var s := rig.vp_size()
	var top := ui._top_bottom
	var end := ui.bar.position.y if ui.bar.visible else s.y
	var right := s.x
	if s.y > s.x:
		top = ui.quest_box.position.y + ui.quest_box.size.y
	if ui.sheet.visible:
		if s.x > s.y:
			right = ui.sheet.position.x
		else:
			end = ui.sheet.position.y
	return Rect2(0, top, right, end - top)

func _arrive() -> void:
	await _wait(2.5)
	var t := 0.0
	while t < 5.0:
		var p := rig.target
		var z := rig.zoom
		await _wait(0.25)
		t += 0.25
		if rig.target.distance_to(p) < 0.03 and absf(rig.zoom - z) < 0.03:
			return

func _one(kind: String, tall: bool, way: int) -> void:
	await _clear()
	await _stage(kind)
	var what := "%s, %s" % [kind, "upright" if tall else "wide"]
	if act == null and one == null and folk.is_empty() and place == Vector3.INF:
		bad.append(what + ": it does not begin")
		return
	await _gather()
	await _arrive()
	var pp := _people()
	var w := _where()
	var open := _open()
	# the camera is there, and close
	var box := Rect2()
	var inside := 0
	for u: Agents.Unit in pp:
		var foot := rig.screen_of(u.node.global_position)
		var head := rig.screen_of(u.node.global_position + Vector3(0, 0.55, 0))
		box = Rect2(foot, Vector2.ZERO) if box.size == Vector2.ZERO else box
		box = box.expand(foot).expand(head)
		inside += 1 if open.has_point(foot) and open.has_point(head) else 0
	if act != null:   # (those still on their way are in the picture too, and the house that burns)
		for x: Festival.Act in f.acts:
			for q: Festival.Part in x.parts:
				if is_instance_valid(q.u.node) and q.u.node.visible and not q.inside and q.u.pos.distance_to(Vector2(w.x, w.z)) < 4.5:
					box = box.expand(rig.screen_of(q.u.node.global_position))
		if kind == "fire":
			box = box.expand(rig.screen_of(w))
			# ...and its roof, which is what it is about: to be seen, in the picture
			var it: Game.Bld = g.occ.get(Vector2i(Vector2(w.x, w.z).floor()))
			if it != null and it.woe == "fire":
				var roof := rig.screen_of(Vector3(w.x, maxf(0.5, g.haz._top(it) * 0.85), w.z))
				box = box.expand(roof)
				if not open.has_point(roof):
					bad.append("%s: the burning roof is outside the picture (%s of %s)" % [what, roof.round(), open])
			else:
				bad.append(what + ": no house burns where the camera went")
	var fill := maxf(box.size.x / open.size.x, box.size.y / open.size.y)
	var line := "EVENTCAM %-16s zoom %.1f, %d people, %d in the free part, filling %d%% of it" % [what, rig.zoom, pp.size(), inside, int(fill * 100.0)]
	if place != Vector3.INF:
		if not open.has_point(rig.screen_of(w)) or rig.zoom > 7.5:
			bad.append("%s: the camera is not at the place (zoom %.1f)" % [what, rig.zoom])
	else:
		if pp.is_empty():
			bad.append(what + ": nobody to be seen there")
			return
		if rig.zoom > 8.1 or (fill < 0.4 and rig.zoom > 4.2):
			bad.append("%s: not close: zoom %.1f, they fill %d%%" % [what, rig.zoom, int(fill * 100.0)])
		if inside < ceili(pp.size() * (1.0 if pp.size() <= 8 else 0.85)):
			bad.append("%s: %d of %d people stand in the free part of the screen (%s)" % [what, inside, pp.size(), str(open)])
		# something tall in the way, and the window
		var mid := pp[0] as Agents.Unit
		for u: Agents.Unit in pp:
			if u.pos.distance_to(Vector2(w.x, w.z)) < mid.pos.distance_to(Vector2(w.x, w.z)):
				mid = u
		# ...and nobody of them stands behind anything that has not stepped aside: no house, no wall, no crown, however wide they stand
		await _read_all(pp)
		var hid := _hidden(pp)
		line += "; %d hidden" % hid.size()
		if not hid.is_empty():
			bad.append("%s: %d of %d people hidden (sight %.2f about %s): %s" % [what, hid.size(), pp.size(), _r(), m.walk.sight.at.snappedf(0.01), ", ".join(hid)])
		if kind == "wedding":
			await _slow(pp)
		if kind == "birth":
			_leaver(what, mid)
		var worn := []
		for again in 3:   # (a guest more, and the camera looks down steeper, over the house that was set there: another is set)
			_block(mid)
			await _along(0.7)
			worn = _worn()
			if worn[1] != "away":
				break
		var si := _sight()
		var seen := 0
		if si != null:
			var d := rig.dir()
			for u: Agents.Unit in pp:
				var v: Vector3 = u.node.global_position + Vector3(0, 0.3, 0) - si.at
				if (v - d * v.dot(d)).length() < _r():
					seen += 1
		line += "; window %.1f round %d; tree %s, house %s" % [_r(), seen, worn[0], worn[1]]
		if _r() < 0.6 or seen < ceili(pp.size() * (1.0 if pp.size() <= 8 else 0.85)):
			bad.append("%s: the window (%.1f) is round %d of %d people" % [what, _r(), seen, pp.size()])
		for k in 2:
			if worn[k] == "shut":
				bad.append("%s: %s in front of them stays in the way" % [what, ["a tree", "a house"][k]])
		if worn[1] == "away":
			bad.append("%s: the check has set a house before them three times, and none of the three stood there any more when it was asked" % what)
		if worn[0] == "none" and worn[1] == "none":
			bad.append(what + ": nothing could be put in the way")
	# let go
	var rest := rig.target
	var hold: bool = mo.get("eye") != null and mo.eye.on
	if not hold and place == Vector3.INF:
		bad.append(what + ": the camera does not stay with them")
	match way:
		0:   # it is over
			line += "; over"
			_unput()
			end_.call()
			if kind == "person":   # (no end of its own: a time)
				if mo.get("eye") != null:
					mo.eye._t = 1000.0
			await _wait(1.3)
		1:   # the player drags the map
			line += "; dragged"
			var s := rig.vp_size()
			await _drag(Vector2(s.x * 0.5, open.get_center().y), Vector2(70, 40))
			rest = rig.target
			await _wait(1.3)
			if rig.target.distance_to(rest) > 0.05:
				bad.append("%s: the camera goes back after a drag (%.2f)" % [what, rig.target.distance_to(rest)])
		2:   # opens a panel
			line += "; a panel"
			ui.open_town()
			await _wait(0.15)
			rest = rig.target
			await _wait(1.3)
			if rig.target.distance_to(rest) > 0.05:
				bad.append(what + ": the camera goes on behind a panel")
		3:   # pinches
			line += "; pinched"
			var ev := InputEventMagnifyGesture.new()
			ev.factor = 0.8
			ev.position = Vector2(m.get_window().size) * 0.5
			Input.parse_input_event(ev)
			await m.get_tree().process_frame
			await m.get_tree().process_frame
			var z := rig.zoom
			await _wait(1.3)
			if absf(rig.zoom - z) > 0.05:
				bad.append("%s: the zoom goes back after a pinch" % what)
	if mo.get("eye") != null and mo.eye.on:
		bad.append(what + line.get_slice(";", line.get_slice_count(";") - 1) + ": it does not let go")
	if _r() > 0.0:
		bad.append(what + line.get_slice(";", line.get_slice_count(";") - 1) + ": the window stays open")
	print(line)

## With the setting off nothing moves by itself.
func _off(kind: String) -> void:
	await _clear()
	var was := rig.target
	await _stage(kind)
	await _wait(1.6)
	var moved := rig.target.distance_to(was)
	print("EVENTCAM %s, switched off: the camera %s, window %.1f" % [kind, "stays" if moved < 0.01 else "goes", _r()])
	if moved > 0.01 or _r() > 0.0 or (mo.get("eye") != null and mo.eye.on):
		bad.append("%s: with the setting off the camera goes all the same" % kind)

## Follow, in the middle of an event: the one window goes over to the one who is followed, and back to nobody.
func _follow() -> void:
	await _clear()
	await _stage("wedding")
	await _arrive()
	var u: Agents.Unit = null
	for c in a.folk:
		if c.node.visible and c.director == null:
			u = c
	m.walk.open(u)
	m.walk.follow()
	await _wait(2.5)
	var si := _sight()
	var near: float = si.at.distance_to(u.node.global_position + Vector3(0, 0.3, 0)) if si != null else 99.0
	print("EVENTCAM then Follow: window %.2f, %.2f from the one followed, zoom %.1f" % [_r(), near, rig.zoom])
	if near > 0.2 or absf(_r() - clampf(rig.zoom * 0.34, 0.9, 1.8)) > 0.05 or (mo.get("eye") != null and mo.eye.on):
		bad.append("the window does not go over to the one who is followed")
	m.walk.close()
	await _wait(1.2)
	if _r() > 0.0:
		bad.append("the window stays open after Follow")
	await _clear()

func _drag(from: Vector2, by: Vector2) -> void:
	for k in 8:
		var at := Review._finger(m, from + by * minf(1.0, k / 6.0))
		var ev: InputEvent
		if k == 0 or k == 7:
			ev = InputEventMouseButton.new()
			ev.button_index = MOUSE_BUTTON_LEFT
			ev.pressed = k == 0
		else:
			ev = InputEventMouseMotion.new()
			ev.relative = Review._finger(m, from + by * (k / 6.0)) - Review._finger(m, from + by * ((k - 1) / 6.0))
		ev.position = at
		Input.parse_input_event(ev)
		await m.get_tree().process_frame

# ---------- who is hidden ----------

func _hidden(pp: Array) -> PackedStringArray:
	var hid: PackedStringArray = []
	var keep: Game.Bld = m.walk.sight.keep
	for u: Agents.Unit in pp:
		var by: String = m.walk.through.in_front(u.node.global_position)
		if by != "" and not (keep != null and by == "%s at %d,%d" % [keep.id, keep.i, keep.j]):   # (the house that burns stays whole: it is what one came to see)
			hid.append("%s at %s behind %s" % [u.kind, u.pos.snappedf(0.01), by])
	return hid

## The houses that may stand before them.
func _houses(pp: Array) -> Array:
	var th: SeeThrough = m.walk.through
	var d := th._way()
	return g.blds.filter(func(b: Game.Bld) -> bool: return SeeThrough.solid_thing(b) and pp.any(func(u: Agents.Unit) -> bool:
		var p := u.node.global_position
		return SeeThrough.near(b, Vector2(p.x, p.z), p.y, d)))

## A house that has not been read hides nobody as far as in_front knows, and how soon it is read hangs on the machine: so all
## that stand here are read to the end, and the game has a frame to look at them.
func _read_all(pp: Array) -> void:
	var late: PackedStringArray = []
	for b: Game.Bld in _houses(pp):
		var map: SeeParts.Map = m.walk.through.map_of(b)
		if not map.ready:
			late.append(b.id)
			SeeParts.finish(map)
	if not late.is_empty():
		print("     (not read yet when the camera was there: %s)" % ", ".join(late))
	for k in 2:
		await m.get_tree().process_frame

## A house that is read only when the camera has been there for a while, as on a slow machine: with the very next picture nobody
## is hidden by it any more.
func _slow(pp: Array) -> void:
	var th: SeeThrough = m.walk.through
	var before: PackedStringArray = []
	for b: Game.Bld in _houses(pp):
		if th.worn.has(b):
			before.append(b.id)
			th._undress(b)
			SeeParts._all.erase(b.mesh.mesh)
	th._t = 0.2   # (it has just looked)
	for b: Game.Bld in _houses(pp):
		SeeParts.finish(th.map_of(b))
	for k in 2:
		await m.get_tree().process_frame
	var hid := _hidden(pp)
	print("EVENTCAM houses read late (%s): %d of %d people hidden at the next picture" % [", ".join(before), hid.size(), pp.size()])
	if before.is_empty() or not hid.is_empty():
		bad.append("houses read late (%s): %d of %d people hidden: %s" % [", ".join(before), hid.size(), pp.size(), ", ".join(hid)])

## Who walks off to somewhere else does not pull the camera along: in the picture while they are beside the others, and no longer.
## Who comes walking to a place in the scene is in it from farther off. (All of it within one picture: the kampung does not notice.)
func _leaver(what: String, mid: Agents.Unit) -> void:
	var eye: EventCam = mo.eye
	var p := Vector2(_where().x, _where().z)
	for q: Festival.Part in act.parts:
		if q.u == mid or q.inside or not eye.who.has(q.u):
			continue
		var was := [q.u.pos, q.mode, q.goal]
		q.mode = Festival.GO
		var got: Array = []
		for e: Array in [[1.5, 9.0], [3.4, 9.0], [3.4, 1.0]]:   # how far off they are, and how far off the place is that they walk to
			q.u.pos = p + Vector2(e[0], 0)
			q.goal = p + Vector2(e[1], 0)
			eye._look()
			got.append(eye.who.has(q.u))
		q.u.pos = was[0]
		q.mode = was[1]
		q.goal = was[2]
		eye._look()
		print("EVENTCAM walking off: %s in the picture beside the others, %s once away from them; coming: %s" % got)
		if got != [true, false, true]:
			bad.append("%s: who walks off, and who comes (in the picture beside them, gone from them, on the way to them): %s" % [what, got])
		return
	bad.append(what + ": nobody there who could walk off")

# ---------- something in the way ----------

## A tall tree and a house on the line between the camera and somebody.
func _block(u: Agents.Unit, tree_at := 1.5, house_at := 2.6) -> void:
	_unput()
	_whom = u
	var way := Vector2(0.70711, 0.70711)
	# the tree: one of the forest's own, moved here
	var t := g.terrain
	var from: Array = []
	for key: int in t.tufts:
		for e: Array in t.tufts[key]:
			if from.is_empty() and t._names.get(e[0], "") == "rain":
				from = [key, e]
	var spot := Vector2i(-1, -1)
	var place_tree := Vector2.ZERO
	var best := 9.0
	for k in 14:
		for s: float in [0.0, -0.4, 0.4]:
			var p := u.pos + way * (0.9 + k * 0.2) + Vector2(-way.y, way.x) * s
			var q := Vector2i(p.floor())
			if q.x < Terrain.N - 1 and q.y < Terrain.N - 1 and m.walk.through._grown(q.x, q.y) and p.distance_to(u.pos + way * tree_at) < best:
				best = p.distance_to(u.pos + way * tree_at)
				spot = q
				place_tree = p
	if not from.is_empty() and spot.x >= 0:
		var e: Array = from[1]
		var mm: MultiMesh = e[0]
		var xf: Transform3D = e[2]
		var to := Transform3D(xf.basis, Vector3(place_tree.x, 0.0, place_tree.y))
		mm.set_instance_transform(e[1], to)
		var key := spot.y * Terrain.N + spot.x
		if not t.tufts.has(key):
			t.tufts[key] = []
		var mine := [mm, e[1], to]
		(t.tufts[key] as Array).append(mine)
		_put.append(["tree", mm, func() -> void:
			mm.set_instance_transform(e[1], xf)
			(t.tufts[key] as Array).erase(mine)])
	# the house
	var h := u.pos + way * house_at
	var b := Game.Bld.new()
	b.id = "rumah"
	b.i = floori(h.x)
	b.j = floori(h.y)
	b.node = Node3D.new()
	b.node.position = Vector3(b.i, 0, b.j)
	b.mesh = MeshInstance3D.new()
	b.mesh.mesh = Models.mesh("rumah", 1, 0)
	b.node.add_child(b.mesh)
	g.add_child(b.node)
	g.blds.append(b)
	# (a house goes only where it truly stands before them, and not by a hair: a step nearer or farther, where it does so for most
	# of these: a little to the left, to the right, higher and lower, and from as steep as the camera may yet look down)
	var th: SeeThrough = m.walk.through
	var map := th.map_of(b)
	SeeParts.finish(map)
	var most := -1
	var best_at := 0.0
	for s: float in [0.0, -0.4, 0.4, -0.8, 0.8, -1.2]:
		b.node.position = Vector3(b.i, 0, b.j) + Vector3(way.x, 0, way.y) * s
		var n := 100 if _before(u, b) > 1 else 0   # (as it is now comes before all else)
		for z: float in [rig.zoom, minf(rig.zoom + 1.5, EventCam.FARTHEST), EventCam.FARTHEST]:
			var d := EventCam._dir(z, rig.heading())
			d /= Vector2(d.x, d.z).length()
			for off: Vector2 in [Vector2.ZERO, Vector2(-0.12, 0), Vector2(0.12, 0), Vector2(0, -0.08), Vector2(0, 0.08)]:
				n += 1 if _before(u, b, d, off) > 1 and SeeThrough.near(b, u.pos, u.node.global_position.y, d) else 0
		if n > most:
			most = n
			best_at = s
	b.node.position = Vector3(b.i, 0, b.j) + Vector3(way.x, 0, way.y) * best_at
	_put.append(["house", b, func() -> void:
		g.blds.erase(b)
		if th.worn.has(b):
			th._undress(b)
		b.node.queue_free()])

## Which parts of this house stand before them (SeeParts.hit; more than 1: some part that can go). Of a company the game asks
## whether the faces can be seen, of one or a few the whole body: here the same, or a house would do that only their feet are behind.
## (`from`: seen from there and not from where the camera is now; `off`: if they stood so much to the side, so much higher.)
func _before(u: Agents.Unit, b: Game.Bld, from := Vector3.ZERO, off := Vector2.ZERO) -> int:
	var th: SeeThrough = m.walk.through
	var d := th._way() if from == Vector3.ZERO else from
	var side := Vector3(-d.z, 0, d.x)
	var p := u.node.global_position + side * off.x + Vector3(0, off.y, 0)
	if m.walk.sight.eyes.size() <= 3:
		return th._rays(b, th.map_of(b), p, d, side, false)
	var was := th._turn
	var out := 0
	for k in SeeThrough.FEW.size():
		th._turn = k
		out |= th._rays(b, th.map_of(b), p, d, side, true)
	th._turn = was
	return out

## So long a wait in which the house goes along with the one it has been set before: a funeral train walks on, and who walks out
## from behind it says nothing of whether it steps aside. The camera may still be drawing back meanwhile: a part of the house that
## comes before them only then has its time from then on (three seconds in all). The time is counted from a look of the game's:
## of a company it follows half the rays at each, and when the last look was hangs on the moment the house happened to be set.
func _along(secs: float) -> void:
	var house: Game.Bld = null
	for e: Array in _put:
		if e[0] == "house":
			house = e[1]
	var from := _whom.node.global_position
	var at := house.node.position
	var t := 0.0
	var all := 0.0
	var hid := _before(_whom, house)
	m.walk.through._t = 0.0
	while t < secs:
		await m.get_tree().process_frame
		var dt := minf(m.get_process_delta_time() / Engine.time_scale, 0.1) if Engine.time_scale > 0.0 else 0.016
		t += dt
		all += dt
		var gone := _whom.node.global_position - from
		house.node.position = at + Vector3(gone.x, 0.0, gone.z)
		var now := _before(_whom, house)
		if now & ~hid and all < 3.0:
			t = 0.0
			m.walk.through._t = 0.0
		hid |= now

func _unput() -> void:
	for e: Array in _put:
		(e[2] as Callable).call()
	_put.clear()

## Do they wear the window? ["yes" | "shut" | "none"] for the tree and the house; the house "away": it does not stand before them
## any more, which says nothing of the game.
func _worn() -> Array:
	var out := ["none", "none"]
	for e: Array in _put:
		if e[0] == "tree":
			out[0] = "yes" if g.terrain._woods[e[1]][2] else "shut"
		else:
			var b: Game.Bld = e[1]
			var x: SeeThrough.Wear = m.walk.through.worn.get(b)
			var hid := _before(_whom, b)
			var any: bool = x != null and hid > 1 and m.walk.through.in_front(_whom.node.global_position) != "%s at %d,%d" % [b.id, b.i, b.j]
			for k in range(1, x.map.n if x != null else 0):
				if hid & (1 << k) and x.gone[k] < 0.9:   # every part of it that is before them has gone, and as a whole
					any = false
			out[1] = "yes" if any else ("shut" if hid > 1 else "away")
			if not any:   # (why not)
				var d: Vector3 = m.walk.through._way()
				var still: PackedStringArray = []
				for k in range(1, x.map.n if x != null else 0):
					if hid & (1 << k):
						still.append("part %d gone %.2f, held %.2f" % [k, x.gone[k], x.held[k]])
				print("     the house at %s on the plot %d,%d; they at %s; before them: %d; may stand before them: %s; %s" % [b.node.position.snappedf(0.01), b.i, b.j, _whom.node.global_position.snappedf(0.01), hid,
					SeeThrough.near(b, _whom.pos, _whom.node.global_position.y, d), "nothing of it asked to go" if x == null else ", ".join(still)])
	return out

# ---------- pictures ----------

## --pick=<kind>[,tree][,house][,night][,rain]
func _picture(pick: String) -> void:
	var l := pick.split(",")
	await _clear()
	await _stage(l[0])
	if l.has("night"):
		g.sky.t = 0.62
	if l.has("rain"):
		g.sky.raining = true
		g.sky.rain_left = 999.0
	await _gather()
	await _arrive()
	if l.size() > 1 and (l.has("tree") or l.has("house")):
		var pp := _people()
		var w := _where()
		var mid := pp[0] as Agents.Unit
		for u: Agents.Unit in pp:
			if u.pos.distance_to(Vector2(w.x, w.z)) < mid.pos.distance_to(Vector2(w.x, w.z)):
				mid = u
		_block(mid)
		for k in range(_put.size() - 1, -1, -1):
			if not l.has(_put[k][0]):
				(_put[k][2] as Callable).call()
				_put.remove_at(k)
		await _wait(1.2)
	print("EVENTCAM picture of %s: zoom %.1f, window %.2f, %d people" % [pick, rig.zoom, _r(), _people().size()])
	RenderingServer.render_loop_enabled = true
	for k in 3:
		await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png(m.arg("shot"))
