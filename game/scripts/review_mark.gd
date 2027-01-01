class_name ReviewMark
extends RefCounted
## A part of --check=guide: marking trees and laying roads by a finger, and the bar of a building in hand (Laying, UI).
## Everything is done by real touches (and once by a mouse), in a new kampung that stands still, so that what a finger
## did can be told to the tile and to the last beam. Alone: --check=guide --part=mark
## Pictures: --check=guide --part=mark --strip=<folder>, on a screen of 1280 x 844.

static var bad := 0
static var _said := 0
static var _tell := false    # --tell: every one of them is printed

static func _ok(what: String, yes: bool) -> void:
	_said += 1
	if _tell:
		print("  %s %s" % ["ok " if yes else "BAD", what])
	if not yes:
		print("bad: mark: ", what)
		bad += 1

static func _wait(m: Node, n: int) -> void:
	for k in n:
		await m.get_tree().process_frame

## The view goes there and rests.
static func _look(m: Node, at: Vector3, zoom := 11.0) -> void:
	m.rig._has_goal = false
	m.rig._zoom_goal = -1.0
	m.rig.target = Vector3(at.x, 0, at.z)
	m.rig.zoom = zoom
	await _wait(m, 3)

static func _rest(m: Node) -> void:
	for k in 400:
		await _wait(m, 1)
		if k > 3 and not m.rig._has_goal:
			return

static func _slide(m: Node, a: Vector2, b: Vector2, steps := 8) -> void:
	await ReviewGuide._touch(m, 0, a, true)
	for k in range(1, steps + 1):
		await _drag(m, 0, a.lerp(b, float(k) / steps), (b - a) / steps)
	await ReviewGuide._touch(m, 0, b, false)

static func _drag(m: Node, index: int, to: Vector2, by := Vector2.ZERO) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = index
	ev.position = Review._finger(m, to)
	ev.relative = m.get_viewport().get_final_transform().basis_xform(by)
	Input.parse_input_event(ev)
	await _wait(m, 1)

static func _press(m: Node, c: Control) -> void:
	await Review._tap(m, c.get_global_rect().get_center())
	await _wait(m, 2)

static func _mouse(m: Node, button: int, a: Vector2, b: Vector2) -> void:
	for k in 10:
		var ev: InputEvent
		if k == 0 or k == 9:
			ev = InputEventMouseButton.new()
			ev.button_index = button
			ev.pressed = k == 0
		else:
			ev = InputEventMouseMotion.new()
			ev.relative = m.get_viewport().get_final_transform().basis_xform((b - a) / 8.0)
			ev.button_mask = 1 << (button - 1)
		ev.position = Review._finger(m, a.lerp(b, clampf((k - 1) / 7.0, 0.0, 1.0)))
		ev.global_position = ev.position
		Input.parse_input_event(ev)
		await _wait(m, 1)

static func _marks(g: Game) -> Array:
	var out: Array = g.marked.keys()
	out.sort()
	return out

## The trees a finger passes on this way, looked at closely.
static func _passed(ui: UI, a: Vector2, b: Vector2) -> Dictionary:
	var out := {}
	for k in 61:
		var t = ui.lay.pick(a.lerp(b, k / 60.0))
		if ui.g.terrain.has_trunk(t.x, t.y) and ui.g.can_mark(t):
			out[t] = true
	return out

## No bar shows a bare tick or cross; what is a choice says so in words, and is big enough for a thumb.
static func bar_ok(ui: UI) -> String:
	for n in ui.place_bar.find_children("*", "BaseButton", true, false):
		var b := n as Button
		if b == null or not b.is_visible_in_tree() or b.modulate.a < 0.05:
			continue
		var words := b.text
		for l: Label in b.find_children("*", "Label", true, false):
			words += l.text
		if words.strip_edges() == "" and b != ui.turn_btn:
			return "a button without a word"
		for sign_: String in ["check", "close"]:
			for px in [16, 22, 26, 30]:
				if b.icon == Glyphs.tex(sign_, px, UI.CREAM):
					return "a bare '%s'" % sign_
		if b.size.y < 56.0:
			return "'%s' is only %d high" % [words, b.size.y]
	return ""

static func check(m: Node) -> int:
	bad = 0
	_said = 0
	_tell = OS.get_cmdline_user_args().has("--tell")
	var ui: UI = m.ui
	var g: Game = m.game
	var tr: Terrain = g.terrain
	var rig: CamRig = m.rig
	g.peace = true
	ui.tutor.stop()
	Prefs.told_trees = true
	Prefs.told_lay = true
	Tutor.touch = true
	ui.close_sheet()
	ui.cancel_place()
	ui.set_speed(0)   # (nobody works meanwhile: every figure stays what the finger made it)
	g.marked.clear()
	g._show_marks()
	for r: String in g.res:
		g.res[r] = 200.0
	var no: Array = []

	# ---- 1. the task's chip opens the tool ----
	for k in D.QUESTS.size():
		if D.QUESTS[k][0] == "q_buka":
			g.quest = k
	g.quest_ok = false
	g.marked.clear()
	ui._refresh()
	await _wait(m, 4)
	await _press(m, ui.quest_box)
	_ok("a tap on the task that asks for land opens Clear Land", ui.lay.on and ui.lay.tool)
	await _rest(m)
	_ok("Clear Land: " + bar_ok(ui), bar_ok(ui) == "")
	_ok("its line says how", ui.lay._line.text == L.t("mark_how") and ui.lay.undo_btn.disabled)

	# ---- 2. a tap marks, a tap takes the mark off ----
	var way: Dictionary = ui.lay.path(rig.ground_at(ui.lay.land().get_center()))
	_ok("there are trees in sight to show it on", way.size() > 0 and (way["tiles"] as Array).size() >= 3)
	if way.is_empty():
		return bad
	var a: Vector2 = way["at"]
	var b: Vector2 = way["to"]
	var first = ui.lay.pick(a)
	await Review._tap(m, a)
	_ok("a tap marks the tree at once", _marks(g) == [first])
	_ok("the line counts it", ui.lay._line.text == L.t("mark_n", [1]) and not ui.lay.undo_btn.disabled)
	_ok("it shows on the tree", tr.picked_count("mark") > 0)
	await Review._tap(m, a)
	_ok("a second tap takes the mark off", g.marked.is_empty())
	await _press(m, ui.lay.undo_btn)
	_ok("Undo: the mark is back", _marks(g) == [first])
	await _press(m, ui.lay.undo_btn)
	_ok("Undo again: none, as at first", g.marked.is_empty() and ui.lay.strokes.is_empty())

	# ---- 3. a slide from any tree: all it passes, slow or fast ----
	for steps: int in [30, 3]:
		var want := _passed(ui, a, b)
		var view := rig.target
		await _slide(m, a, b, steps)
		no = want.keys().filter(func(t: Vector2i) -> bool: return not g.marked.has(t))
		_ok("a slide of %d steps marks the %d trees it passes (missed: %s)" % [steps, want.size(), no], no.is_empty() and want.size() >= 3)
		_ok("the view stays under it", rig.target.distance_to(view) < 0.01)
		_ok("it is one thing to undo", ui.lay.strokes.size() == 1)
		if steps == 30:
			var t0 := Time.get_ticks_usec()
			for k in 100:
				ui.lay.pick(a.lerp(b, k * 0.01))
			print("MARK a slide over %d trees marks %d tiles; the finger went %d of %d px, a look for the tree under it takes %d usec" % [want.size(), g.marked.size(), a.distance_to(b), ui._vp.x, (Time.get_ticks_usec() - t0) / 100])
			await _press(m, ui.lay.undo_btn)
			_ok("Undo after a slide: none", g.marked.is_empty())
	# from a marked tree: takes marks off, and puts none on
	var before := _marks(g)
	g.tree_hp[first] = D.MARK_CHOPS - 1 if D.MARK_CHOPS > 1 else 1
	var hp := int(g.tree_hp[first])
	await _slide(m, a, b, 20)
	_ok("a slide from a marked tree takes all marks off (%d left)" % g.marked.size(), g.marked.is_empty())
	await _press(m, ui.lay.undo_btn)
	_ok("Undo: all marks are back, and the blows already struck", _marks(g) == before and int(g.tree_hp.get(first, 0)) == hp)
	g.tree_hp.erase(first)
	await _press(m, ui.lay.done_btn)
	_ok("Done puts the tool away and keeps the marks", ui.placing.is_empty() and not ui.place_bar.visible and before.all(func(t: Vector2i) -> bool: return g.marked.has(t) or g.opened.has(t)))
	_ok("a tile with a tree on it still waits for the woodcutters", g.marked.has(first))
	ui.start_place("tebang")
	await _wait(m, 3)
	_ok("taken up again, the line counts the marks that are there; nothing of this time to undo", ui.lay._line.text == L.t("mark_n", [g.marked.size()]) and ui.lay.undo_btn.disabled)
	ui.cancel_place()

	# ---- 4. a felled tile and Undo; Done makes it meadow ----
	var stump := Vector2i(-1, -1)
	for e: Array in way["tiles"]:
		if e[1] != first:
			stump = e[1]
	g.marked.clear()
	g._show_marks()
	g._fell(stump.x, stump.y)
	g.cleared[stump] = D.regrow_secs()
	ui.start_place("tebang")
	await _look(m, Vector3(stump.x, 0, stump.y))
	ui.lay.at(stump)
	_ok("a felled tile takes a mark", g.marked.has(stump) and not g.opened.has(stump))
	ui.lay.undo()
	_ok("...and Undo leaves it felled", not g.marked.has(stump) and g.cleared.has(stump) and tr.is_cleared(stump.x, stump.y))
	ui.lay.at(stump)
	g.save_game()
	await _press(m, ui.lay.done_btn)
	_ok("Done: it is meadow", g.opened.has(stump) and not g.marked.has(stump))

	# ---- 5. open ground and water move the camera ----
	g.marked.clear()
	g._show_marks()
	var ist := g.find("istana")
	ui.start_place("tebang")
	await _look(m, ist.center())
	var open_ := Vector2.INF
	var mid = ui.lay.land().get_center()
	for y in range(-160, 170, 16):
		for x in range(-150, 60, 16):
			var p = mid + Vector2(x, y)
			if open_ == Vector2.INF and tr.buildable(ui.lay.pick(p).x, ui.lay.pick(p).y) and not ui.lay.takes(ui.lay.pick(p)):
				open_ = p
	var view := rig.target
	await _slide(m, open_, open_ + Vector2(110, 40))
	_ok("a slide from open ground moves the view and marks nothing", rig.target.distance_to(view) > 1.0 and g.marked.is_empty())
	await _look(m, ist.center())
	await Review._tap(m, open_)
	_ok("a tap on open ground marks nothing and says why", g.marked.is_empty() and ui.lay._line.text == L.t("mark_no"))

	# ---- 6. two fingers in the deep jungle: they move and zoom, and leave nothing behind ----
	var deep := Vector2i(-1, -1)
	for j in range(8, Terrain.N - 8):
		for i in range(8, Terrain.N - 8):
			if deep.x >= 0:
				continue
			var all := true
			for q in 121:
				all = all and tr.can_open(i - 5 + q % 11, j - 5 + q / 11)
			if all:
				deep = Vector2i(i, j)
	_ok("there is deep jungle", deep.x >= 0)
	await _look(m, Vector3(deep.x + 0.5, 0, deep.y + 0.5), 7.0)
	mid = ui.lay.land().get_center()
	for early: float in [0.0, 24.0, 60.0]:   # how far the first finger has gone when the second comes down
		await _look(m, Vector3(deep.x + 0.5, 0, deep.y + 0.5), 7.0)
		view = rig.target
		var zoom := rig.zoom
		await ReviewGuide._touch(m, 0, mid - Vector2(40, 0), true)
		if early > 0.0:
			await _drag(m, 0, mid - Vector2(40.0 + early * 0.5, 0))
			await _drag(m, 0, mid - Vector2(40.0 + early, 0))
			_ok("one finger in the jungle marks (%d px)" % early, not g.marked.is_empty())
		await ReviewGuide._touch(m, 1, mid + Vector2(40, 0), true)
		for k in range(1, 8):
			await _drag(m, 0, mid - Vector2(40.0 + early + k * 4.0, k * 5.0))
			await _drag(m, 1, mid + Vector2(40.0 + k * 4.0, -k * 5.0))
		await ReviewGuide._touch(m, 1, mid + Vector2(68, -35), false)
		await _drag(m, 0, mid - Vector2(130, 60))   # (the finger that is left does nothing more)
		await ReviewGuide._touch(m, 0, mid - Vector2(130, 60), false)
		_ok("a pinch in the jungle (%d px) marks nothing: %d" % [early, g.marked.size()], g.marked.is_empty() and ui.lay.strokes.is_empty())
		_ok("...and it zooms and moves the view (%.2f -> %.2f)" % [zoom, rig.zoom], rig.zoom < zoom - 0.3 and rig.target.distance_to(view) > 0.1)

	# ---- 7. near the edge the view creeps along ----
	await _look(m, Vector3(deep.x + 0.5, 0, deep.y + 0.5), 7.0)
	view = rig.target
	await ReviewGuide._touch(m, 0, mid, true)
	for k in range(1, 9):
		await _drag(m, 0, mid.lerp(Vector2(ui._vp.x - 10.0, mid.y), k / 8.0))
	var n := g.marked.size()
	await _wait(m, 50)
	_ok("held at the edge the view creeps on (%.1f) and marks on (%d -> %d)" % [rig.target.distance_to(view), n, g.marked.size()], rig.target.distance_to(view) > 0.8 and g.marked.size() > n)
	await ReviewGuide._touch(m, 0, Vector2(ui._vp.x - 10.0, mid.y), false)
	view = rig.target
	await _wait(m, 20)
	_ok("lifted, it stops", rig.target.distance_to(view) < 0.01)
	await _press(m, ui.lay.undo_btn)
	_ok("Undo takes all of it back", g.marked.is_empty())

	# ---- 8. a mouse ----
	await _look(m, Vector3(deep.x + 0.5, 0, deep.y + 0.5), 7.0)
	view = rig.target
	await _mouse(m, MOUSE_BUTTON_LEFT, mid, mid + Vector2(90, 0))
	_ok("the left button marks", g.marked.size() >= 2 and rig.target.distance_to(view) < 0.01)
	n = g.marked.size()
	view = rig.target
	await _mouse(m, MOUSE_BUTTON_RIGHT, mid, mid + Vector2(90, 0))
	_ok("the right button moves the view and marks nothing", rig.target.distance_to(view) > 0.5 and CamRig.spin == 0.0 and g.marked.size() == n)
	await _mouse(m, MOUSE_BUTTON_MIDDLE, mid, mid + Vector2(90, 0))
	_ok("the middle button turns the view and marks nothing", absf(CamRig.spin) > 0.3 and g.marked.size() == n)
	rig.home(true)
	ui.cancel_place()
	g.marked.clear()
	g._show_marks()

	# ---- 9. a road: a tap, a slide, what it costs, and Undo to the last beam ----
	await _look(m, ist.center())
	for id: String in ["jalan", "pagar"]:
		for r: String in g.res:
			g.res[r] = 200.0
		if g.res.has("tarah"):
			g.res["tarah"] = 22.0   # (twenty stay in the stores: two beams to spare, the rest is paid in timber)
		ui.start_place(id)
		await _rest(m)
		_ok(id + ": " + bar_ok(ui), bar_ok(ui) == "")
		way = ui.lay.path(rig.ground_at(ui.lay.land().get_center()))
		_ok(id + ": there is ground in sight to show it on", not way.is_empty())
		if way.is_empty():
			continue
		a = way["at"]
		b = way["to"]
		var had := g.res.duplicate()
		var stood := g.blds.size()
		var held := g.occ.size()
		await Review._tap(m, a)
		_ok(id + ": a tap lays one", g.blds.size() == stood + 1)
		await _press(m, ui.lay.undo_btn)
		_ok(id + ": Undo gives it back", g.blds.size() == stood and g.occ.size() == held and g.res == had)
		view = rig.target
		await _slide(m, a, b, 4)
		var line := g.blds.size() - stood
		_ok("%s: a slide lays a line of %d" % [id, line], line == (way["tiles"] as Array).size() and rig.target.distance_to(view) < 0.01)
		_ok(id + ": every piece of it touches the next", (way["tiles"] as Array).all(func(e: Array) -> bool: return g.occ.has(e[1])))
		var owed := D.cost(id, 0)
		var beams := float(had.get("tarah", 0.0)) - float(g.res.get("tarah", 0.0))
		var logs := float(had["kayu"]) - float(g.res["kayu"])
		_ok("%s: it was paid for (%d timber, %d beams)" % [id, logs, beams], is_equal_approx(logs + beams * 2.0, float(owed["kayu"]) * line))
		_ok(id + ": the line counts", ui.lay._line.text == L.t("lay_n", [line]))
		print("MARK %s: %d laid for %d timber and %d beams" % [id, line, logs, beams])
		await _press(m, ui.lay.undo_btn)
		_ok(id + ": Undo after the slide: ground, timber and beams as before", g.blds.size() == stood and g.occ.size() == held and g.res == had)
		# where nothing can be laid the finger moves the view
		var on_house := rig.screen_of(ist.center())
		await _slide(m, on_house, on_house + Vector2(70, 60))
		_ok(id + ": a slide from a building moves the view and lays nothing", rig.target.distance_to(view) > 0.8 and g.blds.size() == stood)
		await _look(m, view)
		# empty stores
		g.res["kayu"] = 0.0
		if g.res.has("tarah"):
			g.res["tarah"] = 0.0
		await Review._tap(m, a)
		_ok(id + ": with empty stores nothing is laid, and the line says why", g.blds.size() == stood and ui.lay._line.text == L.t("not_enough"))
		g.res["kayu"] = 200.0
		await _slide(m, a, b, 12)
		await _press(m, ui.lay.done_btn)
		_ok(id + ": Done keeps what is laid", ui.placing.is_empty() and g.blds.size() == stood + line)

	# paving that was taken up and is kept (Repave) is laid first, for nothing, and Undo puts it back where it was kept
	await _look(m, ist.center())
	for one: Array in [[0, 2, 0, 1], [0, 9, 0, 0]]:
		g.repave.stock.assign(one)
		g.repave.beds = {}   # (three tiles where a path can lie, so that it could all be put back)
		for j in range(ist.j + 12, ist.j - 12, -1):
			for i in range(ist.i - 12, ist.i + 12):
				if g.repave.beds.size() < 3 and g.can_place("jalan", i, j) == "":
					g.repave.beds[Vector2i(i, j)] = [3 if g.repave.beds.size() == 2 else 1, 0]
		g.repave.whole = one[1] == 2
		ui.start_place("jalan")
		await _rest(m)
		way = ui.lay.path(rig.ground_at(ui.lay.land().get_center()))
		var had := g.res.duplicate()
		var stood := g.blds.size()
		await _slide(m, way["at"], way["to"], 6)
		var used: int = int(one[1]) + int(one[3]) - g.repave.kept()
		_ok("kept paving: %d of 5 laid out of it, the rest paid for" % used, g.blds.size() == stood + 5 and used == mini(5, int(one[1]) + int(one[3])) and (g.res == had) == (used == 5))
		await _press(m, ui.lay.undo_btn)
		_ok("kept paving: Undo keeps it again as it was (%s, whole %s), and the stores as they were" % [g.repave.stock, g.repave.whole], g.repave.stock == one and g.repave.beds.size() == 3 and g.repave.whole == (one[1] == 2) and g.repave.can_put_back() == (one[1] == 2) and g.res == had and g.blds.size() == stood)
		ui.cancel_place()
	g.repave.clear()

	# ---- 10. a building in hand ----
	await _look(m, ist.center())
	ui.start_place("rumah")
	await _rest(m)
	_ok("a house: " + bar_ok(ui), bar_ok(ui) == "")
	_ok("it says Build here and Cancel, and the price", ui.place_go.text == L.t("build_here") and ui.place_no.text == L.t("cancel") and ui.place_price.visible)
	var at := Vector2i(ui.placing["i"], ui.placing["j"])
	var on_it := rig.screen_of(Vector3(at.x + 1.0, 0.4, at.y + 1.0))
	view = rig.target
	await _slide(m, on_it, on_it + Vector2(80, 0))
	var to := Vector2i(ui.placing["i"], ui.placing["j"])
	_ok("the house is moved by the finger on it (%s -> %s), the view stays" % [at, to], to != at and rig.target.distance_to(view) < 0.01)
	var free := on_it + Vector2(-120, 90)
	await _slide(m, free, free + Vector2(0, -80))
	_ok("a slide elsewhere moves the view, not the house", rig.target.distance_to(view) > 0.5 and Vector2i(ui.placing["i"], ui.placing["j"]) == to)
	ui.placing["i"] = ist.i
	ui.placing["j"] = ist.j
	ui._update_ghost()
	_ok("on the palace it cannot stand: the button waits, the line says why", ui.place_ok.disabled and ui.place_hint.text == L.t("cant_place"))
	await _look(m, ist.center())
	n = g.blds.size() + g.works.jobs.size()
	await _press(m, ui.place_ok)
	_ok("...and pressing it does nothing", g.blds.size() + g.works.jobs.size() == n and not ui.placing.is_empty())
	var plot := ui._nearest_ok("rumah", ist.i, ist.j, null)
	await _look(m, Vector3(plot.x + 1, 0, plot.y + 1))
	await Review._tap(m, rig.screen_of(Vector3(plot.x + 1, 0, plot.y + 1)))
	_ok("a tap on the ground puts it there", Vector2i(ui.placing["i"], ui.placing["j"]) == plot and not ui.place_ok.disabled)
	await _press(m, ui.place_ok)
	_ok("Build here begins the work", ui.placing.is_empty() and g.occ.has(plot))
	ui.start_move(ist)
	await _wait(m, 3)
	_ok("moving says Move here, without a price", ui.place_go.text == L.t("move_here") and not ui.place_price.visible and bar_ok(ui) == "")
	ui.cancel_place()

	# ---- 11. the first time on this device a hand shows it, once ----
	for id: String in ["tebang", "jalan"]:
		Prefs.told_trees = false
		Prefs.told_lay = false
		ui.start_place(id)
		await _rest(m)
		var lit := 0
		var shown := false
		n = g.marked.size()
		var stood := g.blds.size()
		for k in 260:
			await _wait(m, 1)
			shown = shown or (ui.lay._hand != null and ui.lay._hand.visible)
			lit = maxi(lit, tr.picked_count("hover"))
		_ok("%s: the hand slides over the land, %d plants light up" % [id, lit], shown and (lit > 0 or id == "jalan"))
		_ok(id + ": it only shows: nothing marked, nothing laid", g.marked.size() == n and g.blds.size() == stood)
		_ok(id + ": this device has seen it", Prefs.told_trees if id == "tebang" else Prefs.told_lay)
		await ReviewGuide._touch(m, 0, Vector2(ui._vp.x * 0.5, ui._top_bottom + 90.0), true)
		_ok(id + ": it goes at the first touch", ui.lay._hand == null and tr.picked_count("hover") == 0)
		await ReviewGuide._touch(m, 0, Vector2(ui._vp.x * 0.5, ui._top_bottom + 90.0), false)
		ui.cancel_place()
		ui.start_place(id)
		await _wait(m, 5)
		_ok(id + ": and does not come again", ui.lay._hand == null)
		ui.cancel_place()
	Prefs.told_trees = false
	var args := Loading.args
	for a_: String in ["shot", "check", "bot"]:
		Loading.args = {"moments": "", a_: "1"}
		ui.start_place("tebang")
		await _wait(m, 3)
		_ok("no hand with --" + a_, ui.lay._hand == null)
		ui.cancel_place()
	Loading.args = args
	Prefs.told_trees = true

	# ---- 12. the bars fit, in three languages ----
	var size0: Vector2i = m.get_window().size
	var lang0 := L.lang
	var seen := 0
	for size: Vector2i in [Vector2i(390, 844), Vector2i(844, 390), Vector2i(1280, 720), Vector2i(360, 640)]:
		m.get_window().size = size
		for lang in 3:
			L.lang = lang
			ui.rebuild()
			await _wait(m, 3)
			for id: String in ["tebang", "jalan", "pagar", "rumah", "pelita", "move"]:
				var what := "%s at %s in %s" % [id, size, L.NAMES[lang]]
				if id == "move":
					ui.start_move(g.find("rumah"))
				else:
					ui.start_place(id)
				await _wait(m, 2)
				if ui.lay.on:   # as it is after a slide
					ui.lay.strokes.append({"on": [], "off": {}, "laid": []})
					ui.lay.refresh()
					await _wait(m, 1)
				seen += 1
				_ok("%s: %s" % [what, bar_ok(ui)], bar_ok(ui) == "")
				_ok("%s: the bar %s is on the screen" % [what, ui.place_bar.get_global_rect()], Rect2(Vector2.ZERO, ui._vp).grow(-4.0).encloses(ui.place_bar.get_global_rect()))
				_ok("%s: the bar takes %d of %d" % [what, ui.place_bar.size.y, ui._vp.y], ui.place_bar.size.y < ui._vp.y * 0.3)
				for t in ReviewMenus.inside(ui.place_bar, ui.place_bar.get_global_rect()):
					_ok("%s: %s" % [what, t], false)
				ui.lay.strokes.clear()
				ui.cancel_place()
	m.get_window().size = size0
	L.lang = lang0
	ui.rebuild()
	await _wait(m, 3)
	print("MARK %d bars on 4 screens in 3 languages" % seen)
	print("MARK %d things looked at, %d wrong" % [_said, bad])
	return bad

# ---------- pictures ----------

static func _keep(m: Node, dir: String, name_: String) -> void:
	RenderingServer.render_loop_enabled = true
	for k in 5:
		await RenderingServer.frame_post_draw
	var size: Vector2i = m.get_window().size
	var img: Image = m.get_viewport().get_texture().get_image()
	img.save_png("%s/%s-%d.png" % [dir, name_, size.x])
	print("MARK picture %s-%d" % [name_, size.x])
	RenderingServer.render_loop_enabled = false

static func pictures(m: Node, dir: String) -> void:
	var ui: UI = m.ui
	var g: Game = m.game
	ui.tutor.stop()
	g.quest_ok = false
	var only := ""   # --size=390: only the screen of that width
	for w in OS.get_cmdline_user_args():
		if w.begins_with("--size="):
			only = w.trim_prefix("--size=")
	RenderingServer.render_loop_enabled = false   # (nothing is drawn between the pictures: it goes faster. Needs --fixed-fps 60)
	for r: String in g.res:
		g.res[r] = 200.0
	for size: Vector2i in [Vector2i(390, 844), Vector2i(844, 390), Vector2i(1280, 720)]:
		if only != "" and int(only) != size.x:
			continue
		m.get_window().size = size
		ui.rebuild()
		g.sky.t = 0.3
		await _wait(m, 4)
		Prefs.told_trees = false
		ui.start_place("tebang")
		await _still(m)
		await _wait(m, 2)
		if ui.lay._hand != null:
			ui.lay._hand_t = 0.0
			for k in 6 if size.x == 390 else 1:   # the hand on its way
				ui.lay._hand.clock = GuideHand.SLIDE * ([0.14, 0.24, 0.34, 0.44, 0.54, 0.66][k] if size.x == 390 else 0.5)
				ui.lay._hand.seen = 1.0
				ui.lay._hand_t = 0.1
				await _keep(m, dir, "hand-trees" + (str(k) if size.x == 390 else ""))
		ui.lay._bye()
		await _keep(m, dir, "clear-before")
		var way: Dictionary = ui.lay.path(m.rig.ground_at(ui.lay.land().get_center()))
		if not way.is_empty():
			Demo._pull(m, way["at"], way["to"])
		await _wait(m, 6)
		await _keep(m, dir, "clear-after")
		g.sky.t = 0.92
		await _wait(m, 8)
		await _keep(m, dir, "clear-night")
		g.sky.t = 0.3
		ui.cancel_place()
		g.marked.clear()
		g._show_marks()
		var ist := g.find("istana")
		m.rig.target = ist.center()
		Prefs.told_lay = false
		ui.start_place("jalan")
		await _still(m)
		await _wait(m, 2)
		if ui.lay._hand != null:
			ui.lay._hand.clock = GuideHand.SLIDE * 0.5
			ui.lay._hand.seen = 1.0
			ui.lay._hand_t = 0.1
			await _keep(m, dir, "hand-road")
		ui.lay._bye()
		way = ui.lay.path(m.rig.ground_at(ui.lay.land().get_center()))
		if not way.is_empty():
			Demo._pull(m, way["at"], way["to"])
		await _wait(m, 6)
		await _keep(m, dir, "road-after")
		ui.lay.undo()
		ui.cancel_place()
		ui.start_place("rumah")
		await _still(m)
		await _keep(m, dir, "house-ok")
		ui.placing["i"] = ist.i + 2
		ui.placing["j"] = ist.j + 2
		ui._update_ghost()
		await _keep(m, dir, "house-no")
		ui.cancel_place()

static func _still(m: Node) -> void:
	await _wait(m, 2)
	if m.rig._has_goal:
		m.rig.target = m.rig._goal
		m.rig._has_goal = false
	await _wait(m, 2)
