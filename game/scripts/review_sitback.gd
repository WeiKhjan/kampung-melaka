class_name ReviewSitback
extends RefCounted
## --check=sitback and --check=sitnight: sitting back (Moments, Programme, Shots), as a player meets it. Best with --demo=city.
## Two checks of about the same length, so that neither comes near its time limit on a slow machine; together:
##   the way in is found by pressing what the main screen offers; the programme begins, with a line of words;
##   ten minutes of it, five in each: at least four kinds of picture, never two of a kind running, near, middle and far in turn,
##   none shorter than 8 or longer than 30 seconds, nothing shown that is hidden, no place twice within three minutes,
##   the line fits a phone in all three languages and names what is shown;
##   a touch gives the screen back as it was, the camera too, and a drag leaves the view where the player took it;
##   it begins by itself after the wait, and not with a panel open or the setting off; an event still takes the picture;
##   the line is true of the hour, the rain and a fire, a danger elsewhere has its sign, whoever shelters is dry;
##   night and rain give pictures of their own; and the kampung's dice are not touched by any of it.
## The lines that begin "SITBACK shot" are the programme: twice the same for the same luck (tools/check.sh --twice).
## --sitback=strip with --shot=<file> and a window: one frame of every picture of a programme, side by side
## (--secs=600 how long, --t=0.1 the hour it begins, --rain=1, --shower=400 a shower after so many seconds, --low=1 Saver
## mode, --every=5 how far into each picture, --frames=<folder> each frame whole as well).
## --sitback=bench with a window: what a frame costs while playing and while sitting back.

const PHONE := 720.0      # how wide the interface measures a phone held upright (390 by 844: the project stretches from 720)
const READABLE := 20.0    # letters of the line no smaller than this there (11 points on the glass)

var m: Node
var g: Game
var a: Agents
var mo: Moments
var show: Programme
var ui: UI
var rig: CamRig
var bad := PackedStringArray()
var _pulse := 60.0
var home := Vector3.ZERO   # where the player's view was left

static func check(main: Node, second := false) -> void:
	var r := ReviewSitback.new()
	r._begin(main)
	if second:
		await r._night()
	else:
		await r._evening()
	r._end("SITNIGHT" if second else "SITBACK")

func _begin(main: Node) -> void:
	m = main
	g = main.game
	a = g.agents
	mo = main.moments
	show = mo.show
	ui = main.ui
	rig = main.rig

func _wait(secs: float) -> void:
	var t := 0.0
	while t < secs:
		await m.get_tree().process_frame
		t += minf(m.get_process_delta_time() / Engine.time_scale, 0.1) if Engine.time_scale > 0.0 else 0.016

func _calm() -> void:
	Anim.ready()
	mo.on = true
	g.peace = true
	Prefs.auto_cam = true
	Prefs.quick_night = true
	Prefs.told_night = true
	Prefs.told_malam = true
	Prefs.told_glim = true
	g.raid_cd = 99999.0
	g.kancil_cd = 99999.0
	g.tiger_cd = -1.0
	g.sky.speed = 1.0
	ui.set_speed(1)

# ---------- is what is shown in plain view ----------

## What is wrong with the picture that is up: "" when what it shows can be seen.
func hidden() -> String:
	var s := show.now
	if s == null:
		return "nothing is up"
	if s.kind == "wide":
		return ""
	var size := rig.vp_size()
	var at := rig.screen_of(show._p + Vector3(0, 0.3, 0))
	if not Rect2(Vector2.ZERO, size).grow(-8.0).has_point(at):
		return "%s is off the screen, at %s" % [s.key, str(at)]
	if rig.zoom * rig.tight >= 9.0 and not s.who.is_empty():
		return "%s: people from too far off to be made out (zoom %.1f)" % [s.key, rig.zoom]
	if not (s.kind in ["person", "group", "journey", "event"]):
		return ""   # (a place is what stands there)
	if s.act == null and s.kind != "event":   # whoever the line names is among those the camera frames
		for u: Agents.Unit in s.who:
			if (s.kind != "group" or show.line.contains(a.name_of(u))) and Shots.seen(u) and not mo.eye.who.has(u):
				return "%s: %s, whom the line names ('%s'), is not among those the camera shows" % [s.key, a.name_of(u), show.line]
			if s.kind != "group":
				break
	# nothing that is there hides them: every roof, wall and tree before them has stepped aside
	for u: Agents.Unit in mo.eye.who:
		var what: String = m.walk.through.in_front(u.node.global_position) if Shots.seen(u) else ""
		if what != "":
			var si: Sight = m.walk.sight
			return "%s: %s (at %s) stands behind %s, which has not stepped aside (sight %s, %.1f about %s, for them %s; they are %d)" % [s.key, a.name_of(u), u.node.global_position.snappedf(0.01), what, si.on, si.r, si.at.snappedf(0.01),
				si.eyes.any(func(e: Array) -> bool: return (e[0] as Vector2).distance_to(u.pos) < 0.3), mo.eye.who.size()]
	return ""

# ---------- the programme, for so long ----------

## Lets the programme run, and looks at every picture a few seconds in. Returns the part of the log that was shown.
func _run(secs: float, tall := false) -> Array:
	var from := show.log.size()
	var looked := from - 1
	var t := 0.0
	var beat := 0
	while t < secs:
		await m.get_tree().process_frame
		t += minf(m.get_process_delta_time() / Engine.time_scale, 0.1) if Engine.time_scale > 0.0 else 0.016
		if not mo.touring:
			bad.append("sitting back ended by itself after %.0f s" % t)
			break
		if int(t / _pulse) != beat:   # the kampung itself, so that two runs can be told apart
			beat = int(t / _pulse)
			var sum := 0.0
			var walking := 0
			for u: Agents.Unit in a.folk:
				sum += u.pos.x * 3.0 + u.pos.y
				walking += 1 if u.walking else 0
			print("SITBACK the kampung after %.0f s of this part: hour %.4f, %d on their way, where they all are %.2f, dice thrown %d, the picture '%s' for %.1f s, camera %.2f %.2f" % [t, g.sky.t, walking, sum, Luck._n,
				show.now.key if show.now != null else "", show.t, rig.target.x, rig.target.z])
		var k := show.log.size() - 1
		if k > looked and show.now != null and show.t > 5.0 and show._phase == "":
			looked = k
			var e: Dictionary = show.log[k]
			var why := hidden()
			e["seen"] = why
			if why != "":
				bad.append("hidden: " + why)
			e["fits"] = _fits(tall)
	var out: Array = show.log.slice(from)
	return out

## The line of the picture that is up, in all three languages: does it fit one row of a phone, and does it name what is shown?
func _fits(_tall: bool) -> String:
	var s := show.now
	var was := L.lang
	var wrong := ""
	for k in 3:
		L.lang = k
		var w := str(s.words.call()) if s.words.is_valid() else ""
		if w == "":
			wrong = "no words (%s)" % s.key
			continue
		var px := ui.tour_fit(w, PHONE)
		if px < READABLE:
			wrong = "'%s' does not fit one row of a phone at a size that reads (%d)" % [w, int(px)]
		var names := ""
		match s.kind:
			"person", "journey":
				names = a.name_of(s.who[0]) if not s.who.is_empty() else ""
			"place":
				names = L.t("b_" + s.b.id) if s.tag == "" or s.why in ["the fire"] or not s.who.is_empty() else ""
		if names != "" and not w.contains(names):
			wrong = "'%s' does not name %s" % [w, names]
	L.lang = was
	return wrong

func _print(l: Array) -> void:
	for e: Dictionary in l:
		print("SITBACK shot %-7s %s %5.1f s %-5s %-14s '%s'%s%s%s" % [e["kind"], ["near", "mid ", "far "][int(e["far"])], float(e["secs"]), e["how"], e["key"], e["line"],
			(" [" + str(e["tag"]) + "]") if str(e["tag"]) != "" else "", " (cut by an event)" if e["cut"] else "", (" rare: " + str(e["rare"])) if str(e["rare"]) != "" else ""])

## The rules of a good programme, asked of what was shown.
func _rules(l: Array, what: String) -> void:
	var kinds := {}
	for k in l.size():
		var e: Dictionary = l[k]
		kinds[e["kind"]] = int(kinds.get(e["kind"], 0)) + 1
		var last := k == l.size() - 1
		if not last and not e["cut"] and (float(e["secs"]) < 8.0 or float(e["secs"]) > 30.0):
			bad.append("%s: a picture of %.1f s (%s)" % [what, float(e["secs"]), e["key"]])
		if str(e.get("fits", "")) != "":
			bad.append("%s: %s" % [what, e["fits"]])
		if k == 0:
			continue
		var p: Dictionary = l[k - 1]
		if p["kind"] == e["kind"] and e["kind"] != "event":
			bad.append("%s: two of a kind running (%s, then %s)" % [what, p["key"], e["key"]])
		if p["far"] == e["far"] and e["kind"] != "event" and p["kind"] != "event":
			bad.append("%s: twice from as far off (%s, then %s)" % [what, p["key"], e["key"]])
		for j in k:
			var o: Dictionary = l[j]
			if float(e["t0"]) - float(o["t0"]) >= Programme.AGAIN or e["kind"] == "event" or o["kind"] == "event":
				continue
			var same: bool = o["key"] == e["key"] or (o["kind"] != "wide" and e["kind"] != "wide" and (o["at"] as Vector3).distance_to(e["at"]) < Programme.SAME)
			if same:
				bad.append("%s: %s again after %.0f s (first as %s)" % [what, e["key"], float(e["t0"]) - float(o["t0"]), o["key"]])
	print("SITBACK %s: %d pictures, kinds %s" % [what, l.size(), str(kinds)])

const TEXTS := ["tv_is", "tv_pair", "tv_group", "tv_at", "tv_day", "tv_fields", "tv_dawn", "tv_dusk", "tv_glim", "tv_rain", "tv_asleep", "tv_cross", "tv_carry", "tv_buffalo",
	"tv_plough", "tv_stay", "tv_go", "sit_back", "sit_auto", "sit_tip"]

func _town(hour: float) -> void:
	_calm()
	Prefs.sit_back = true
	Prefs.told_sit = false
	g.sky.raining = false
	g.sky.next_rain = 99999.0
	g.sky.t = float(m.arg("t", str(hour)))
	home = g.find("istana").center() + Vector3(3.0, 0, 2.0)

## --check=sitback: the words, the button, the way in, five minutes on a wide screen from the afternoon into the night,
## "stay here", an event, and the kampung's dice.
func _evening() -> void:
	_town(0.38)
	# ---- the words ----
	for key: String in TEXTS:
		if not L.T.has(key) or (L.T[key] as Array).size() != 3 or (L.T[key] as Array).has(""):
			bad.append("no words in three languages for " + key)
			continue
		for w: String in L.T[key]:
			for c in w.length():
				if w.unicode_at(c) > 32 and not ui.font.has_char(w.unicode_at(c)):
					bad.append("no '%s' in the font, for: %s" % [w[c], w])
	# ---- the button: whole on every screen, and no wider than the others, so that the notes keep the room they had ----
	var spoke := L.lang
	for sh: Vector2i in [Vector2i(390, 844), Vector2i(844, 390), Vector2i(1280, 720)]:
		m.get_window().size = sh
		for lang in 3:
			L.lang = lang
			ui.rebuild()
			await _wait(0.3)
			var at := "%dx%d in %s" % [sh.x, sh.y, L.NAMES[lang]]
			var b := ui.sit_btn
			var room := ui.btn_box.position.x - ui.top.get_rect().end.x - 16.0   # (as Notes._room has it)
			if lang == 1:
				print("SITBACK the button, %s: %.0f wide (pause %.0f), a note has %.0f beside the buttons" % [at, b.size.x, ui.pause_btn.size.x, room])
			if not b.is_visible_in_tree() or b.get_global_rect().position.x < 0.0 or b.get_global_rect().end.x > ui._vp.x or b.size.x < UI.TOUCH - 0.5 or b.size.y < UI.TOUCH - 0.5:
				bad.append("the button of sitting back is not whole on the screen, " + at)
			if b.tooltip_text != L.t("sit_back"):
				bad.append("the button of sitting back does not tell its word, " + at)
			if b.size.x > ui.pause_btn.size.x + 0.5:
				bad.append("the button of sitting back is wider than the others and takes room from the notes (%.0f, pause %.0f), %s" % [b.size.x, ui.pause_btn.size.x, at])
	L.lang = spoke
	m.get_window().size = Vector2i(1280, 720)
	ui.rebuild()
	await _wait(3.0)   # (the town goes to its work)
	# ---- the way in: found by pressing what the main screen offers ----
	rig.focus(home, 9.5)
	rig.target = home
	await _wait(0.5)
	var found := ""
	for c in ui.btn_box.get_children():
		if not (c is Button) or not (c as Button).visible:
			continue
		ui._press(c)
		await _wait(0.4)
		if mo.touring:
			found = (c as Button).tooltip_text   # (its word; not written on it: the notes have that room)
			if c != ui.sit_btn:
				bad.append("another button than the one for it begins sitting back")
			break
		ui.close_sheet()   # (what that one did is put back)
		ui.set_speed(1)
	print("SITBACK the way in: %s, with the word '%s'; the interface hidden %s, the few buttons %d" % ["found" if mo.touring else "not found", found, ui.hidden and not ui.hud.visible,
		ui.watch_box.get_child_count() if ui.watch_box.visible else 0])
	if not mo.touring or not ui.hidden or ui.hud.visible or not ui.watch_box.visible or ui.watch_box.get_child_count() != 3 or found != L.t("sit_back"):
		bad.append("sitting back is not found on the main screen, or the interface stays (%s, %s, '%s')" % [mo.touring, ui.hidden, found])
	if not mo.touring:   # (so that the rest can be looked at all the same)
		ui.set_hidden(true)
		mo.start_tour()
	await _wait(2.5)
	print("SITBACK begins: a picture up %s, line '%s'" % [show.now != null, ui.tour_cap.text])
	if show.now == null or ui.tour_cap.text == "" or not ui.tour_cap.visible:
		bad.append("the programme does not begin")
	# ---- five minutes of it on a wide screen, dusk and the first of the night among them ----
	var secs := float(m.arg("secs", "300"))
	_pulse = float(m.arg("pulse", "60"))
	await _run(secs)
	print("SITBACK after %.0f s: day %d, hour %.2f, the sky's night %.2f" % [secs, g.day, g.sky.t, g.sky.night])
	_programme(["night"] if secs >= 300.0 else [], "five minutes, wide")
	# ---- "stay here" holds the picture past its time; pressed again, the programme goes on ----
	var n0 := show.log.size()
	ui._press(ui.tour_btn)
	var over := show.stay - show.t + 4.0
	await _wait(over)
	var kept := show.log.size() == n0 and show.held and show.t > show.stay
	ui._press(ui.tour_btn)
	await _wait(3.0)
	print("SITBACK stay here: held %s for %.0f s past its time, and on again %s" % [kept, 4.0, show.log.size() > n0 and not show.held])
	if not kept or show.held or show.log.size() == n0:
		bad.append("'stay here' does not hold the picture, or does not let it go")
	# ---- an event still takes the picture (the same sitting) ----
	var told := []
	var hear := func(what: String, _line: String, _at: Vector3) -> void: told.append(what)
	mo.special.connect(hear)
	var ist := g.find("istana")
	var far := Vector3(clampf(ist.center().x + 14.0, 4.0, Terrain.N - 4.0), 0, clampf(ist.center().z + 12.0, 4.0, Terrain.N - 4.0))
	if rig.target.distance_to(far) < 10.0:
		far = Vector3(clampf(ist.center().x - 14.0, 4.0, Terrain.N - 4.0), 0, clampf(ist.center().z - 12.0, 4.0, Terrain.N - 4.0))
	show._event_at = -999.0   # (as if nothing special had been on for a while)
	var act := Festival.Act.new()
	act.key = "main"
	act.mid = far
	g.fest.acts.append(act)
	var took := false   # (something else special may come as well, at this hour: it is asked while this one is up)
	var near := 99.0
	for k in 24:
		await _wait(0.25)
		var e: Dictionary = show.log[-1]
		if e["kind"] == "event" and (e["at"] as Vector3).distance_to(far) < 0.1 and show.log.size() > 1 and (show.log[-2] as Dictionary)["cut"]:
			took = true
			near = minf(near, rig.target.distance_to(far))
	print("SITBACK an event: it takes the picture %s, the camera comes to %.1f tiles from it, told of %s" % [took, near, str(told)])
	if not took or near > 2.5 or not told.has("event"):
		bad.append("an event does not take the picture while sitting back")
	g.fest.acts.erase(act)
	mo.special.disconnect(hear)
	var n1 := show.log.size()
	await _wait(Programme.LEAST)
	print("SITBACK the event over: the programme goes on %s" % (show.log.size() > n1))
	if show.log.size() == n1:
		bad.append("the programme does not go on when the event is over")
	# ---- an event close by, just as the picture goes dark for another one far off: it is the event that is seen ----
	var other := Shots.Shot.new()
	other.kind = "wide"
	other.key = "far off"
	other.zoom = 16.0
	other.at = far if rig.target.distance_to(far) > 10.0 else home
	rig.zoom = 8.0
	show._later = []
	show._phase = ""
	show._go_to(other)
	await _wait(0.2)
	# Ask to stay after the picture has already begun to fade.
	var picture := show.now
	ui._press(ui.tour_btn)
	await _wait(1.1)
	if not show.held or show.now != picture or show._dim > 0.0:
		bad.append("'stay here' loses the picture during a fade")
	ui._press(ui.tour_btn)
	other.at = far if rig.target.distance_to(far) > rig.target.distance_to(home) else home   # (far off from where the view is by now)
	show._go_to(other)
	await _wait(0.2)
	var dark := show._phase
	var by := rig.target + Vector3(1.0, 0, 1.0)
	show._event_at = -999.0
	show.event(func() -> Vector3: return by, Moments.EVENT_ZOOM)
	await _wait(2.0)
	print("SITBACK an event close by while the picture goes dark (%s) for another: seen after it '%s', the dip %.2f" % [dark, show.now.kind, show._dim])
	if dark != "out" or show.now.kind != "event" or show._dim > 0.0:
		bad.append("an event close by is lost to the picture that was to come next")
	# ---- a scene of a feast is known for one, and comes before a chat at the well ----
	var hall = g.fest.hall()
	var dance := FestActs.dance(g.fest, hall, "joget", Festival.ALL, 4) if hall != null else null
	if dance != null:
		g.fest.run(dance, "sitback")
		for p: Festival.Part in dance.parts:   # (they are there already)
			p.u.pos = p.goal
			p.u.path = PackedVector2Array()
		await _wait(0.5)
	var scene: Shots.Shot = null
	for s: Shots.Shot in show.shots.find():
		if dance != null and s.act == dance:
			scene = s
	print("SITBACK a dance of %d before the hall: among the things to see as a scene %s" % [dance.parts.size() if dance != null else 0, "'%s', %s" % [scene.why, scene.rare] if scene != null else "not at all"])
	if scene == null or scene.rare != "feast":
		bad.append("a scene of a feast is not known for one")
	g.fest.end("sitback")
	# ---- two of a group of four walk off: the line is about the two who stay, and there is one ----
	var four: Array = a.folk.filter(Shots.seen).slice(0, 4)
	var were: Array = four.map(func(u: Agents.Unit) -> Vector2: return u.pos)
	var spots := [Vector2(40.4, 20.2), Vector2(28.5, 21.5), Vector2(41.6, 23.5), Vector2(29.5, 21.5)]
	for k in four.size():
		four[k].pos = spots[k]
	var stay_on := four.duplicate()
	Shots.part_ways(stay_on)
	var said := show.shots._group_line(stay_on, "do_sway")
	for k in four.size():
		four[k].pos = were[k]
	print("SITBACK two of four walk off: still together %d, and the line is '%s'" % [stay_on.size(), said])
	if said == "" or stay_on.size() != 2 or (stay_on.has(four[0]) != stay_on.has(four[2])):   # (0 and 2 went one way)
		bad.append("no words for a group of which two have walked off")
	# ---- the kampung's dice are not touched by choosing ----
	seed(4711)
	var want := randi()
	seed(4711)
	var c := show.shots.find()
	var pick := show._choose(c)
	for s: Shots.Shot in c:
		s.words.call()
	var got := randi()
	print("SITBACK choosing among %d things to see ('%s' it would be) leaves the dice alone: %s" % [c.size(), pick.key if pick != null else "", want == got])
	if want != got or c.size() < 8:
		bad.append("choosing a picture throws the kampung's dice, or finds hardly anything (%d)" % c.size())

## --check=sitnight: five more minutes, on a phone held upright, from the night into the next morning with a shower towards
## the end; then the ways out of it (a tap, a drag, its button), and how it begins by itself.
func _night() -> void:
	_town(0.75)
	m.get_window().size = Vector2i(1280, 720)
	await _wait(3.0)   # (the town goes to its evening)
	rig.focus(home, 9.5)
	rig.target = home
	await _wait(0.5)
	ui._press(ui.sit_btn)
	await _wait(0.4)
	if not mo.touring:
		bad.append("the button of sitting back does not begin it")
		ui.set_hidden(true)
		mo.start_tour()
	await _wait(2.5)
	m.get_window().size = Vector2i(390, 844)
	var secs := float(m.arg("secs", "300"))
	_pulse = float(m.arg("pulse", "60"))
	await _run(secs * 0.6)
	print("SITBACK after %.0f s: day %d, hour %.2f, the sky's night %.2f" % [secs * 0.6, g.day, g.sky.t, g.sky.night])
	g.sky.next_rain = 0.5
	await _run(secs * 0.4)
	_programme(["night", "rain"] if secs >= 300.0 else [], "five minutes, on a phone")
	g.sky.raining = false
	g.sky.next_rain = 99999.0
	# ---- a touch gives everything back ----
	var size := rig.vp_size()
	var speed_was := ui.speed
	await Review._tap(m, size * 0.5)
	await _wait(0.4)
	print("SITBACK a tap: touring %s, interface back %s, view %.1f tiles from where it was left, zoom %.1f (was 9.5), somebody chosen '%s'" % [mo.touring, not ui.hidden and ui.hud.visible,
		rig.target.distance_to(home), rig.zoom, m.walk.mode])
	if mo.touring or ui.hidden or not ui.hud.visible or ui.watch_box.visible or ui.tour_cap.visible or rig.target.distance_to(home) > 0.05 or absf(rig.zoom - 9.5) > 0.05:
		bad.append("a tap does not give the screen back as it was")
	if m.walk.mode != "" or ui.sheet.visible or ui.speed != speed_was or not is_equal_approx(rig.tight, 1.0):
		bad.append("the tap that gave the screen back did something else as well (mode '%s', panel %s, speed %d, tight %.2f)" % [m.walk.mode, ui.sheet.visible, ui.speed, rig.tight])
	# ---- a drag gives it back too, and leaves the view where the player takes it ----
	m.get_window().size = Vector2i(1280, 720)
	await _wait(0.3)
	size = rig.vp_size()
	ui._press(ui.sit_btn)
	await _wait(4.0)
	var far_off := 0.0
	for k in 30:   # (until the programme is somewhere else than the player was)
		far_off = rig.target.distance_to(home)
		if far_off > 4.0 and show._phase == "":
			break
		await _wait(1.0)
	var before := rig.target
	var at := size * 0.5
	_mouse(at, true)
	await _wait(0.05)
	for k in 6:
		at += Vector2(14.0, 6.0)
		_move(at, Vector2(14.0, 6.0))
		await _wait(0.03)
	_mouse(at, false)
	await _wait(0.5)
	# (how far the finger takes it hangs on how near the picture was: the land that was under it is under it still)
	var pulled := rig.ground_at(size * 0.5) - rig.ground_at(at)
	var beside := (rig.target - before - pulled).length()
	print("SITBACK a drag: touring %s, interface back %s, the view %.1f tiles from the picture it was at, %.2f beside where the finger took it (%.1f, zoom %.1f), and %.1f from the old place (the picture was %.1f away)" % [mo.touring, not ui.hidden,
		rig.target.distance_to(before), beside, pulled.length(), rig.zoom, rig.target.distance_to(home), far_off])
	if mo.touring or ui.hidden or beside > 0.6 or pulled.length() < 0.5 or (far_off > 4.0 and rig.target.distance_to(home) < 1.0):
		bad.append("a drag while sitting back does not leave the view where the player took it")
	# ---- by itself after the wait: not with a panel open, not in walk mode, not when switched off, not in a short run ----
	# (the clock of it is watched for a while, and then put forward to just short of the wait: the check must not take all day)
	mo.idle = 0.0
	await _wait(3.0)
	var counted := mo.idle
	ui.open_town()
	mo.idle = Moments.SIT_AFTER - 2.0
	await _wait(5.0)
	print("SITBACK the wait: %.1f s counted in 3 s; %.0f s without a touch, a panel open: touring %s" % [counted, mo.idle, mo.touring])
	if mo.touring or ui.sitting_down() or mo.idle < Moments.SIT_AFTER or absf(counted - 3.0) > 0.3:
		bad.append("sitting back begins with a panel open, or the wait is not counted")
	var may := []   # (asked within one frame, so that it does not begin meanwhile)
	ui.sheet.visible = false
	var would := mo.may_sit()
	Prefs.sit_back = false
	may.append(mo.may_sit())
	Prefs.sit_back = true
	g.run = Cabaran.new()
	may.append(mo.may_sit())
	g.run = null
	m.walk.open(a.folk[0])
	may.append(mo.may_sit())
	m.walk.close()
	ui.set_speed(0)
	may.append(mo.may_sit())
	ui.set_speed(1)
	mo.on = false
	may.append(mo.may_sit())
	mo.on = true
	ui.sheet.visible = true
	print("SITBACK may it begin: with the panel away %s; but switched off %s, in a short run %s, somebody's card open %s, paused %s, in a check or a picture %s" % ([would] + may))
	if may.has(true) or not would:
		bad.append("sitting back would begin where it must not, or not where it may: %s %s" % [would, str(may)])
	ui.close_sheet()   # (nobody touches anything: the panel is shut for them)
	await _wait(0.3)
	var fading := ui.sitting_down()
	await _wait(Moments.SIT_FADE + 0.6)
	print("SITBACK the panel shut: the interface fades %s, then touring %s, by itself %s" % [fading, mo.touring, mo.by_itself])
	if not fading or not mo.touring or not mo.by_itself or not ui.hidden:
		bad.append("sitting back does not begin by itself after the wait")
	await _wait(2.0)
	await Review._tap(m, size * 0.5)
	await _wait(0.4)
	print("SITBACK and a tap: touring %s, interface back %s, told how %s" % [mo.touring, not ui.hidden, Prefs.told_sit])
	if mo.touring or ui.hidden or not Prefs.told_sit or not is_equal_approx(ui.hud.modulate.a, 1.0):
		bad.append("a tap does not give the screen back after it began by itself")
	# ---- the third of the few buttons leads back to playing ----
	ui._press(ui.sit_btn)
	await _wait(1.0)
	var sat := mo.touring
	ui._press(ui.eye_btn)
	await _wait(0.3)
	print("SITBACK back to playing by its button: sat back %s, and back %s" % [sat, not mo.touring and not ui.hidden])
	if not sat or mo.touring or ui.hidden:
		bad.append("the button for it does not lead back to playing")
	await _true_lines()

## What the line says is so: of every place at every hour, in the rain, of a roof that burns; a danger elsewhere shows its sign,
## and a tap on it leads there; whoever "shelters from the rain" has a roof over the head or a leaf.
func _true_lines() -> void:
	var sh: Shots = show.shots
	var b := g.find("menara")
	if b == null:
		b = g.find("rumah")
	var t_was := g.sky.t
	var named := PackedStringArray()
	for h: Array in [[0.02, "dawn"], [0.25, "noon"], [0.5, "dusk"], [0.75, "night"], [0.8333, "night"]]:
		g.sky.t = h[0]
		g.sky.raining = false
		var plain := sh._at(b)
		g.sky.raining = true
		g.sky.rain_strength = 1.0
		var rainy := sh._at(b)
		var day_ := sh.day_line()
		named.append("%.2f '%s' / '%s' / '%s'" % [h[0], plain, rainy, day_])
		if not plain.to_lower().contains(L.t(sh.part()).to_lower()) or rainy == plain or not day_.contains(L.t("tv_wet")):
			bad.append("at %.2f the line says '%s', in rain '%s' and '%s'" % [h[0], plain, rainy, day_])
	print("SITBACK the words by the hour: ", ", ".join(named))
	if sh._at(b) == "" or named[1].get_slice("'", 1) == named[4].get_slice("'", 1):
		bad.append("noon and the small hours read the same")
	g.sky.t = t_was
	# ---- the rain comes down: where do they shelter? ----
	g.sky.next_rain = 99999.0
	g.sky.rain_left = 300.0
	g.sky.t = 0.2   # (a working day, so that nobody is at home asleep)
	await _wait(4.0)
	var called := 0
	for u: Agents.Unit in a.folk:
		if called < 14 and u.node.visible and u.role == "villager" and u.age == 1 and u.ill <= 0.0 and u.director == null and u.ride == null and not u.led and u.eaves == null:
			called += 1
			u.path = PackedVector2Array()
			u.pi = 0
			a.shelter(u)
	await _wait(25.0)
	var roofed := 0
	var leaf := 0
	var open_ := 0
	for u: Agents.Unit in a.folk + a.kin:   # (children and the old take the verandahs as well, and are often there first)
		if u.state != "shelter" or u.pi < u.path.size() or not u.node.is_visible_in_tree():
			continue
		if dry_at(g, u.node.global_position):
			roofed += 1
		elif u.anim == "leaf_wait":
			leaf += 1
		else:
			open_ += 1
	print("SITBACK sheltering from the rain: %d called to it; %d under a roof, %d under a leaf, %d in the open" % [called, roofed, leaf, open_])
	if roofed < 4 or open_ > 0:
		bad.append("%d shelter in the open, %d under a roof" % [open_, roofed])
	# ---- it is over: everybody comes down the steps and goes on ----
	g.sky.raining = false
	var on_way := {}
	var longest := 0.0
	var doing := ""
	var sat := 0
	for u: Agents.Unit in a.folk + a.kin:
		sat += int(u.eaves != null)
	for k in 160:
		await _wait(0.25)
		for u: Agents.Unit in a.folk + a.kin:
			if u.eaves != null and u.state != "shelter":
				if not on_way.has(u):
					on_way[u] = {}
				var did := "%s, %s" % [u.state, "walking" if u.pi < u.path.size() else "standing or sitting"]
				on_way[u][did] = float(on_way[u].get(did, 0.0)) + 0.25
				var all_ := 0.0
				for what: String in on_way[u]:
					if what.ends_with("walking"):   # (who likes to rest up there for a while may)
						all_ += on_way[u][what]
				if all_ > longest:
					longest = all_
					doing = str(on_way[u])
			else:
				on_way.erase(u)
	var still := 0
	for u: Agents.Unit in a.folk + a.kin:
		still += int(u.eaves != null)
	print("SITBACK after the rain: %d had a verandah, %d still have one 40 seconds later; the longest walk down the steps took %.1f s: %s" % [sat, still, longest, doing])
	if sat < 4 or still > 0 or longest > 10.0:
		bad.append("whoever sheltered does not get away again: %d of %d still there, the longest way down %.1f s" % [still, sat, longest])
	g.sky.raining = true
	g.sky.rain_left = 300.0
	# ---- a roof burns elsewhere ----
	ui._press(ui.sit_btn)
	await _wait(2.0)
	var hz = g.haz
	var roof: Game.Bld = null
	for x in g.blds:
		if hz.can_burn(x) and (roof == null or x.center().distance_to(rig.target) > roof.center().distance_to(rig.target)):
			roof = x
	for x in g.blds:
		if x.id == "bomba":
			x.workers = 0
	hz.strike(roof)
	for k in 30:
		ui.danger._t = 0.0
		await _wait(0.1)
		if ui.danger.btn.visible:
			break
	var sign_: bool = ui.danger.btn.visible
	var r: Rect2 = ui.danger.btn.get_global_rect()
	var whole := Rect2(Vector2.ZERO, ui.root.size).encloses(r) and not r.intersects(ui.watch_box.get_global_rect())
	await Review._tap(m, r.get_center() * rig.vp_size() / ui.root.size)
	await _wait(3.0)
	var off: float = Vector2(rig.target.x - roof.center().x, rig.target.z - roof.center().z).length()
	print("SITBACK a roof burns: sign %s '%s' (whole %s); after a tap on it touring %s, %.1f tiles from it, sign %s, the line '%s'" % [sign_, ui.danger.btn.text, whole, mo.touring, off, ui.danger.btn.visible, ui.tour_cap.text])
	if not sign_ or not whole or not mo.touring or off > 5.0 or ui.danger.btn.visible or not ui.tour_cap.text in [L.t("tv_fire", [L.t("b_" + roof.id)]), L.t("tv_fire_hands", [L.t("b_" + roof.id)])]:
		bad.append("the sign of a danger does not lead to it, or the line does not tell of it")

## What was shown since sitting back began: every picture printed, the rules asked of it, at least four kinds, and pictures
## that only these hours or this weather give.
func _programme(only: Array, what: String) -> void:
	var l: Array = show.log.duplicate()   # (from the first picture on)
	_print(l)
	_rules(l, what)
	var kinds := {}
	var tags := {"night": 0, "rain": 0}
	for e: Dictionary in l:
		if e["kind"] != "event":
			kinds[e["kind"]] = true
		if tags.has(e["tag"]):
			tags[e["tag"]] += 1
	if kinds.size() < 4:
		bad.append("only %d kinds of picture in %s" % [kinds.size(), what])
	print("SITBACK pictures only the night gives: %d, only the rain: %d" % [tags["night"], tags["rain"]])
	for t: String in only:
		if tags[t] == 0:
			bad.append("%s: no picture that only the %s gives" % [what, t])

func _end(name: String) -> void:
	for b: String in bad:
		print("bad: ", b)
	print("%s %s" % [name, "all well" if bad.is_empty() else "%d things wrong" % bad.size()])

func _mouse(at: Vector2, down: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = down
	ev.position = Review._finger(m, at)
	ev.global_position = ev.position
	Input.parse_input_event(ev)

func _move(at: Vector2, by: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = Review._finger(m, at)
	ev.global_position = ev.position
	ev.relative = by
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(ev)

# ---------- pictures ----------

## One frame of every picture of a programme, with its line, side by side in one file.
static func strip(main: Node, path: String) -> void:
	var r := ReviewSitback.new()
	r._begin(main)
	if main.arg("sitback") == "bench":
		await r._bench()
	else:
		await r._strip(path)

## --sitback=bench with a window: what a frame costs in the big town while playing, and while sitting back (--secs=60 each).
func _bench() -> void:
	_calm()
	g.sky.t = float(m.arg("t", "0.2"))
	g.sky.next_rain = 99999.0
	if m.arg("low") != "":
		Prefs.low = true
	var ist := g.find("istana")
	rig.focus(ist.center() + Vector3(3.0, 0, 2.0), 9.5)
	rig.target = ist.center() + Vector3(3.0, 0, 2.0)
	RenderingServer.render_loop_enabled = true
	await _wait(float(m.arg("settle", "10")))
	var secs := float(m.arg("secs", "60"))
	var playing: Array = await _cost(secs)
	ui.set_hidden(true)
	mo.start_tour()
	var sitting: Array = await _cost(secs)
	var kinds := {}
	for e: Dictionary in show.log:
		kinds[e["kind"]] = int(kinds.get(e["kind"], 0)) + 1
	var t0 := Time.get_ticks_usec()
	for k in 10:
		show._choose(show.shots.find())
	var find := (Time.get_ticks_usec() - t0) / 10000.0
	t0 = Time.get_ticks_usec()
	for k in 200:
		show._keep(0.0)
	var keep := (Time.get_ticks_usec() - t0) / 200000.0
	print("SITBACK cost%s, %d folk: playing (the palace, from 9.5) a frame %.1f ms, scripts %.2f ms, %d draw calls; sitting back (%s) a frame %.1f ms, scripts %.2f ms, %d draw calls" % [
		" in Saver mode" if Prefs.low else "", a.folk.size(), playing[0], playing[1], playing[2], str(kinds), sitting[0], sitting[1], sitting[2]])
	print("SITBACK cost of the director itself: choosing the next picture %.2f ms (once a picture), keeping the one that is up %.3f ms a frame" % [find, keep])

func _cost(secs: float) -> Array:
	var n := 0
	var cpu := 0.0
	var draws := 0.0
	var t := 0.0
	var t0 := Time.get_ticks_usec()
	while t < secs:
		await m.get_tree().process_frame
		t += minf(m.get_process_delta_time() / Engine.time_scale, 0.1) if Engine.time_scale > 0.0 else 0.016
		n += 1
		cpu += Performance.get_monitor(Performance.TIME_PROCESS)
		draws += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	return [(Time.get_ticks_usec() - t0) / 1000.0 / n, cpu / n * 1000.0, int(draws / n)]

func _strip(path: String) -> void:
	RenderingServer.render_loop_enabled = false
	_calm()
	g.sky.t = float(m.arg("t", "0.1"))
	g.sky.raining = m.arg("rain") != ""
	g.sky.next_rain = 99999.0
	if g.sky.raining:
		g.sky.rain_left = 99999.0
	if m.arg("low") != "":
		Prefs.low = true
	await _wait(float(m.arg("settle", "20")))
	ui.set_hidden(true)
	mo.start_tour()
	var secs := float(m.arg("secs", "600"))
	var every := float(m.arg("every", "5"))
	var shower := float(m.arg("shower", "-1"))   # so many seconds in, a shower comes
	var frames: Array[Image] = []
	var looked := -1
	var t := 0.0
	var vp := m.get_viewport()
	while t < secs:
		await m.get_tree().process_frame
		t += minf(m.get_process_delta_time() / Engine.time_scale, 0.1) if Engine.time_scale > 0.0 else 0.016
		if shower >= 0.0 and t >= shower:
			shower = -1.0
			g.sky.next_rain = 0.5
		var k := show.log.size() - 1
		if k > looked and show.now != null and show.t > every and show._phase == "":
			looked = k
			RenderingServer.render_loop_enabled = true
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var im := vp.get_texture().get_image()
			RenderingServer.render_loop_enabled = false
			im.convert(Image.FORMAT_RGB8)
			if m.arg("frames") != "":   # each one whole as well, into this folder
				im.save_png("%s/%02d.png" % [m.arg("frames"), frames.size() + 1])
			frames.append(im)
			print("SITBACK frame %d at %.0f s: %s '%s'" % [frames.size(), t, show.now.kind, show.line])
	_print(show.log)
	if frames.is_empty():
		print("SITBACK strip: nothing was shown")
		return
	var size := frames[0].get_size()
	var w := 480 if size.x > size.y else 260
	var h := int(round(w * float(size.y) / float(size.x)))
	var cols := mini(frames.size(), 4 if size.x > size.y else 7)
	@warning_ignore("integer_division")
	var rows := (frames.size() + cols - 1) / cols
	var out := Image.create_empty(cols * (w + 4) + 4, rows * (h + 4) + 4, false, Image.FORMAT_RGB8)
	out.fill(Color(0.1, 0.08, 0.07))
	for k in frames.size():
		var im := frames[k]
		im.resize(w, h, Image.INTERPOLATE_LANCZOS)
		@warning_ignore("integer_division")
		out.blit_rect(im, Rect2i(0, 0, w, h), Vector2i(4 + (k % cols) * (w + 4), 4 + (k / cols) * (h + 4)))
	out.save_png(path)
	print("SITBACK strip: %d pictures in %s" % [frames.size(), path])

# ---------- a roof over the head ----------

static var _tris := {}

## Has somebody standing or sitting at `at`, feet at that height, a roof over the head?
static func dry_at(g: Game, at: Vector3) -> bool:
	for dj: int in [0, -1, 1]:
		for di: int in [0, -1, 1]:
			var b: Game.Bld = g.occ.get(Vector2i(floori(at.x) + di, floori(at.z) + dj))
			if b == null or b.mesh == null or not is_instance_valid(b.mesh) or b.mesh.mesh == null or not b.mesh.is_inside_tree():
				continue
			var m := b.mesh.mesh
			if not _tris.has(m):
				var t := Stand.Tris.new()
				t.add(m, Transform3D.IDENTITY, 3.0, false)
				_tris[m] = t
			if _above(_tris[m], b.mesh.global_transform.affine_inverse() * at):
				return true
	return false

static func _above(t: Stand.Tris, p: Vector3) -> bool:
	for k: int in t.near(p, 0.001):
		var a := t.v[k * 3]
		var b := t.v[k * 3 + 1]
		var c := t.v[k * 3 + 2]
		var den := (b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z)
		if t.top[k] < p.y + 0.3 or absf(den) < 1e-7:
			continue
		var u := ((b.z - c.z) * (p.x - c.x) + (c.x - b.x) * (p.z - c.z)) / den
		var w := ((c.z - a.z) * (p.x - c.x) + (a.x - c.x) * (p.z - c.z)) / den
		if u >= 0.0 and w >= 0.0 and u + w <= 1.0 and u * a.y + w * b.y + (1.0 - u - w) * c.y > p.y + 0.3:
			return true
	return false
