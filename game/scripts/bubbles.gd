class_name Bubbles
extends RefCounted
## Words over heads. People who greet one another, sit talking, call their wares or think aloud at their work say
## something one can read when the view is near enough; WHAT they say is chosen by Says, from what is going on.
## A few at a time, nobody goes on and on, nobody says the same thing twice running, and two people in the picture
## never say the same thing at once. Walk owns the layer the bubbles are drawn on and calls frame() every frame.
##
## Whoever stands behind a house or a tree has no words over the roof: a bubble waits until they can be seen, and one that is
## up fades while its speaker goes behind something (SeeThrough.covered). The same under the chips and cards of the game: the words
## step aside for them, and where there is no room near the head they are not said, or fade.
##
## Nothing here draws a random number or touches the simulation: who speaks is decided from the clock and from
## people's own numbers, so a short run plays out the same with or without the bubbles.

const ZOOM := 7.5            # nearer than this the words can be read
const MAX := 3               # so many at once; one of them is kept for people who greet or chat
const LOOK := 0.35           # seconds between two looks round for somebody with something to say
const SLOT := 5.0            # seconds for which somebody's words stay the same
const ANSWER := 1.9          # seconds after a greeting that the other answers it

var w: Walk
var g: Game
var says: Array = []         # [unit, panel, seconds left, seconds in all, the words, how far aside they stand]
var _over: Array[Rect2] = []  # what stands on the screen (as of the last look)
var quiet := {}              # serial -> the clock time until which they have nothing more to say
var last := {}               # serial -> what they said last
var due: Array = []          # answers still to come: [who answers, whom, at what clock time]
var said := 0                # how many bubbles have been shown (for the checks)
var why            # the small conversations that explain a feast
var behind := {}             # serial of a speaker -> [stands behind something now, how far the words have faded for it]
var _t := 0.0

func _init(walk: Walk) -> void:
	w = walk
	g = walk.g
	why = FestTalk.new(self)
	g.finished.connect(func(b: Game.Bld) -> void: Says.built(g, b))

## The words showing now (for the checks).
func showing() -> Array:
	var out: Array = []
	for e: Array in says:
		out.append(e[4])
	return out

func has(u: Agents.Unit) -> bool:
	for e: Array in says:
		if e[0] == u:
			return true
	return false

func clear() -> void:
	for e: Array in says:
		(e[1] as Control).queue_free()
	says.clear()
	due.clear()
	why.stop()

func frame(dt: float) -> void:
	var s := w.root.get_viewport_rect().size
	why.frame(dt)
	for e: Array in says.duplicate():
		e[2] = float(e[2]) - dt
		var u: Agents.Unit = e[0]
		var p: PanelContainer = e[1]
		if float(e[2]) <= 0.0 or u.gone or not is_instance_valid(u.node) or not u.node.visible or w.rig.zoom > ZOOM + 1.0:
			p.queue_free()
			says.erase(e)
			continue
		var at := w.rig.screen_of(u.node.position + Vector3(0, 0.8, 0))
		p.reset_size()
		var want := Vector2(clampf(at.x - p.size.x * 0.5, 4.0, s.x - p.size.x - 4.0), at.y - p.size.y)
		var aside := _aside(Rect2(want, p.size), s)
		var covered := aside == Vector2.INF
		if covered:
			aside = e[5] if e[5] != Vector2.INF else Vector2.ZERO
		e[5] = aside if e[5] == Vector2.INF else (e[5] as Vector2).lerp(aside, 1.0 - exp(-dt * 14.0))
		p.position = want + e[5]
		var hid: Array = behind.get(u.serial, [false, 0.0])   # [behind something, how far the words have faded for it]
		hid[1] = move_toward(float(hid[1]), 1.0 if hid[0] or covered else 0.0, dt / 0.3)
		p.modulate.a = clampf(minf(float(e[2]) / 0.35, (float(e[3]) - float(e[2])) / 0.2), 0.0, 1.0) * (1.0 - float(hid[1]))
	_t -= dt
	if _t > 0.0:
		return
	_t = LOOK
	_over.clear()
	if w.rig.zoom <= ZOOM + 1.0:
		_over = w.ui.standing()
	for id: int in behind.keys():
		if not says.any(func(e: Array) -> bool: return (e[0] as Agents.Unit).serial == id):
			behind.erase(id)
	for e: Array in says:
		_look_at(e[0])
	var ui := w.ui
	w.talk_layer.visible = ui.title == null and w.main.playing and ui.placing.is_empty() and not ui.sheet.visible
	if not w.talk_layer.visible or w.rig.zoom > ZOOM:
		due.clear()
		why.stop()
		return
	why.seek(LOOK)
	var now := Luck.ms() / 1000.0
	for d: Array in due.duplicate():   # somebody greeted is answering
		if now < float(d[2]):
			continue
		due.erase(d)
		var m: Agents.Unit = d[0]
		if says.size() <= MAX and _can(m, s) and not has(m) and not why.holds(m) and not g.court.minds(m):
			var back := Says.reply(g, m, d[1])
			if showing().has(back) and now < float(d[2]) + 2.0:   # (the same words are over a head: in a moment)
				due.append([m, d[1], now + 0.4])
			elif not showing().has(back):
				say(m, back, 2.0)
	if _full():
		return
	var hint := {"help": w._job} if w.act == "work" and w._job != null else {}
	var lists: Array = [w.a.folk, w.a.kin, w.a.heroes, w.a.guards]
	if g.tours != null:
		for p: Tours.Party in g.tours.parties:
			var l: Array[Agents.Unit] = []
			for q: Tours.Guest in p.guests:
				if q.u != null:
					l.append(q.u)
			lists.append(l)
	var slot := int(now / SLOT)
	for l: Array in lists:
		for u: Agents.Unit in l:
			if _full():
				return
			if why.holds(u) or u == w.who or u == w.meet.m or g.court.minds(u) or now < float(quiet.get(u.serial, 0.0)):
				continue
			var hail := u.gr > 0.6 and u.gm != null and Says.begins(g, u, u.gm)
			var talks := u.anim == "talk" or (Says.ALOUD.has(u.anim) and (u.serial + slot) % 3 == 0)
			var muse := not hail and not talks and says.size() < MAX - 1 and Says.muses(g, u, slot)
			if not (hail or talks or muse) or not _can(u, s) or _crowded(u):
				continue
			var text := ""
			if hail:
				text = Says.hail(g, u, u.gm)
			else:
				var avoid := showing()
				avoid.append(last.get(u.serial, ""))
				text = Says.choose(g, u, slot, avoid, u.mate if u.state == "chat" else null, hint).text
			if text == "":   # (a moment for saying nothing)
				quiet[u.serial] = now + 4.0
				continue
			if showing().has(text):   # (never the same words over two heads at once)
				continue
			say(u, text, 2.2 if hail else 3.2)
			quiet[u.serial] = now + (20.0 if hail else (16.0 if talks else 30.0))
			if hail and Says.reply(g, u.gm, u) != "":
				due.append([u.gm, u, now + ANSWER])
				quiet[u.gm.serial] = maxf(float(quiet.get(u.gm.serial, 0.0)), now + 6.0)
	if quiet.size() > 400:
		quiet.clear()
	if last.size() > 400:
		last.clear()

func _can(u: Agents.Unit, s: Vector2) -> bool:   # there to be seen, and well inside the picture
	if u == null or u.gone or not is_instance_valid(u.node) or not u.node.visible:
		return false
	if Eyes.on and u.node.position.distance_squared_to(Eyes.at) > 49.0:   # (out of one's own eyes: only whoever is near enough to be heard)
		return false
	var at := w.rig.screen_of(u.node.position + Vector3(0, 0.8, 0))
	return _fits(at, s) and not hidden(u)

## Do they stand behind something from where the player looks?
func hidden(u: Agents.Unit) -> bool:
	if Eyes.on:
		return w.eyes.behind(u)
	return w.through != null and w.through.covered(u.node.global_position)

func _look_at(u: Agents.Unit) -> void:
	var hid := hidden(u)
	if behind.has(u.serial):
		behind[u.serial][0] = hid
	else:
		behind[u.serial] = [hid, 1.0 if hid else 0.0]

func _fits(at: Vector2, s: Vector2) -> bool:
	return at.x >= 40.0 and at.x <= s.x - 40.0 and at.y >= w.ui._top_bottom + 40.0 and at.y <= s.y - 120.0 \
			and not w.ui.under_chips(Rect2(clampf(at.x - WIDE * 0.5, 4.0, s.x - WIDE - 4.0), at.y - 30.0, WIDE, 30.0)) \
			and _aside(Rect2(clampf(at.x - WIDE * 0.5, 4.0, s.x - WIDE - 4.0), at.y - 54.0, WIDE, 54.0), s) != Vector2.INF   # (nor under a chip)

const ASIDE := 76.0          # so far from over the head the words may stand and still be theirs

## How far words that would stand here have to move so that nothing lies over them. Vector2.INF: there is no room so near.
func _aside(r: Rect2, s: Vector2) -> Vector2:
	var to := r
	to.position.y = maxf(to.position.y, w.ui._top_bottom + 4.0)
	for turn in 4:
		var hit := Rect2()
		for o in _over:
			if o.intersects(to):
				hit = o.grow(4.0)
				break
		if not hit.has_area():
			return to.position - r.position if to.position.distance_to(r.position) <= ASIDE else Vector2.INF
		var best := Vector2.INF   # the shortest way out from under it
		for d: Vector2 in [Vector2(hit.position.x - to.end.x, 0), Vector2(hit.end.x - to.position.x, 0), Vector2(0, hit.position.y - to.end.y), Vector2(0, hit.end.y - to.position.y)]:
			var q := Rect2(to.position + d, to.size)
			if d.length() < best.length() and q.position.x >= 3.0 and q.end.x <= s.x - 3.0 and q.position.y >= w.ui._top_bottom + 3.0:
				best = d
		if best == Vector2.INF:
			return Vector2.INF
		to.position += best
	return Vector2.INF

## While something is being explained only one more may speak, and not beside it.
func _full() -> bool:
	var other := 0
	for e: Array in says:
		other += 0 if why.holds(e[0]) else 1
	return other >= (MAX if why.on.is_empty() else 1)

func _crowded(u: Agents.Unit) -> bool:
	for v: Agents.Unit in why.on.get("two", []):
		if v.pos.distance_squared_to(u.pos) < 9.0:
			return true
	for e: Array in says:
		if (e[0] as Agents.Unit).pos.distance_squared_to(u.pos) < 2.2:
			return true
	return false

## Put words over somebody's head for so many seconds, wrapped at this width.
func say(u: Agents.Unit, text: String, secs: float, wide := WIDE) -> void:
	if text == "":
		return
	var ui := w.ui
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", ui.sbox(Color(UI.CREAM, 0.94), 10, Color(UI.TEAK, 0.7), 1, 5))
	var lb := ui.lbl(text, 15, UI.INK, true)
	lb.custom_minimum_size = Vector2(minf(wide, ui.text_w(text, 15) + 4.0), 0)
	p.add_child(lb)
	p.modulate.a = 0.0
	w.talk_layer.add_child(p)
	says.append([u, p, secs, secs, text, Vector2.INF])
	_look_at(u)
	g.agents.heed.word(u, secs)
	last[u.serial] = text
	said += 1

const WIDE := 190.0          # the widest a bubble's words run before they wrap (fits a 390 px screen)
