class_name ReviewGoods
extends RefCounted
## --check=goodslist: the second part of the stores, "Workshop goods" (UI._shop_part). It is not there before the player has
## met with a workshop good; then a folded line, which a tap unfolds, which stays unfolded, and which lists exactly those met.
## While data.gd has no such goods, or not enough of them, some of today's stand in for them. Ends with "GOODSLIST all well".

static func _wait(m: Node, n: int) -> void:
	for k in n:
		await m.get_tree().process_frame

static func _head(ui: UI) -> Control:
	if ui.pop_panel == null:
		return null
	for c: Node in ui.pop_panel.find_children("*", "PanelContainer", true, false):
		if c.has_meta("shop") and not c.is_queued_for_deletion() and (c as Control).is_visible_in_tree():
			return c
	return null

static func _lists(ui: UI) -> Array:   # what has a cell, in both parts
	var out := ui.store_taps.keys()
	out.sort()
	return out

static func _sorted(a: Array) -> Array:
	var b := a.duplicate()
	b.sort()
	return b

static func check(m: Node) -> void:
	var g: Game = m.game
	var ui: UI = m.ui
	var bad := PackedStringArray()
	var ok := func(what: String, yes: bool) -> void:
		print("  %s %s" % ["ok " if yes else "BAD", what])
		if not yes:
			bad.append(what)
	var keep := [L.lang, m.get_window().size]
	ui.set_speed(0)
	g.run = null
	L.lang = 1
	m.get_window().size = Vector2i(390, 844)
	ui.rebuild()
	await _wait(m, 4)
	# ---- a short number never says more than there is ----
	var said: Array = [9999.6, 10960.0, 99999.0, 100999.0, 999999.0, 1999999.0].map(ui.num)
	ok.call("9999, 10960, 99999 ... are written %s" % ", ".join(said), said == ["9999", "10.9k", "99.9k", "100k", "999k", "1.9M"])
	# ---- as the game is ----
	var plain: Array = D.RES.filter(func(r: String) -> bool: return not D.WORKSHOP_GOODS.has(r))
	ok.call("every good that is no workshop good is known", plain.all(g.good_known))
	for r: String in D.WORKSHOP_GOODS:
		for b in g.blds.duplicate():
			if D.makers(r).has(b.id):
				g.demolish(b)
		g.res[r] = 0.0
	ok.call("a workshop good (%s) that nobody makes and nobody has is not" % ", ".join(D.WORKSHOP_GOODS), not D.WORKSHOP_GOODS.any(g.good_known))
	ui.open_stores()
	await _wait(m, 3)
	ok.call("so the stores show the %d goods and prosperity, and no second part" % plain.size(), _lists(ui) == _sorted(plain + ["seri"]) and _head(ui) == null)
	ui.close_pop()
	# ---- two of today's in their place ----
	var two: Array = ["keris", "tuak"]
	var rest: Array = plain.filter(func(r: String) -> bool: return not two.has(r)) + ["seri"]
	ui.shop_goods = two
	for b in g.blds.duplicate():
		if b.id in ["tukang", "lihing"]:
			g.demolish(b)
	g.res["keris"] = 0.0
	g.res["tuak"] = 0.0
	ui.open_stores()
	await _wait(m, 3)
	ok.call("not met yet: no heading, and they are not in the first part either", _head(ui) == null and _lists(ui) == _sorted(rest))
	g.res["tuak"] = 3.0
	ui._refresh()
	await _wait(m, 3)
	ok.call("some of one comes in while the stores are open: the heading is there, folded", _head(ui) != null and not ui.shop_open and _lists(ui) == _sorted(rest))
	if _head(ui) == null:
		print("GOODSLIST %d wrong" % (bad.size()))
		return
	ui._press(_head(ui))
	await _wait(m, 3)
	ok.call("a tap unfolds it: only what is met", ui.pop_kind == "stores" and _lists(ui) == _sorted(rest + ["tuak"]))
	ui.close_pop()
	ui.open_stores()
	await _wait(m, 3)
	ok.call("it is still unfolded when the stores are opened again", ui.shop_open and _lists(ui) == _sorted(rest + ["tuak"]))
	m.get_window().size = Vector2i(844, 390)
	await _wait(m, 6)
	ok.call("and after a turn of the screen", ui.pop_kind == "stores" and _lists(ui) == _sorted(rest + ["tuak"]))
	m.get_window().size = Vector2i(390, 844)
	await _wait(m, 6)
	var hall := g.find("istana")
	g.place("tukang", hall.i, hall.j, true)
	ui._refresh()
	await _wait(m, 3)
	ok.call("a building that makes the other stands: it is listed too, with none in the stores", _lists(ui) == _sorted(rest + two) and float(g.res["keris"]) == 0.0)
	(ui.store_taps["keris"] as Callable).call()
	await _wait(m, 2)
	ok.call("a tap on it tells what it is and who makes it", ui._bubble != null and (ui._bubble.get_child(0) as Label).text.contains(L.t("tip_keris")) and (ui._bubble.get_child(0) as Label).text.contains(L.t("b_tukang")))
	ui._press(_head(ui))
	await _wait(m, 3)
	ok.call("another tap folds it", not ui.shop_open and _lists(ui) == _sorted(rest))
	ui.close_pop()
	# ---- the market ----
	if g.find("tukar") == null:
		g.place("tukar", hall.i, hall.j, true)
	var offered := func() -> int:
		ui.open_market()
		var n := 0
		for b: Button in ui.sheet_body.find_children("*", "Button", true, false):
			n += 1 if b.tooltip_text != "" and not b.is_queued_for_deletion() else 0
		return n
	var both: int = offered.call()
	g.demolish(g.find("tukang"))
	var one: int = offered.call()
	ok.call("the barter market leaves out what is not met: %d, then %d of %d on both sides" % [both, one, D.MARKET.size()], both - one == 2)
	ui.close_sheet()
	# ---- no luck is drawn, and it fits, with as many as the chains will have ----
	ui.shop_goods = ["keris", "tuak", "ubat", "makanan", "timah", "rempah", "cili", "daging"]
	for r: String in ui.shop_goods:
		g.res[r] = 99999.0
	seed(5)
	var luck := randi()
	seed(5)
	ui.shop_open = true
	ui.open_stores()
	ui.close_pop()
	ok.call("no random number is drawn", randi() == luck)
	var cut := PackedStringArray()
	for size: Vector2i in [Vector2i(360, 640), Vector2i(390, 844), Vector2i(844, 390), Vector2i(1280, 720)]:
		m.get_window().size = size
		for lang in 3:
			L.lang = lang
			ui.rebuild()
			await _wait(m, 3)
			for open: bool in [false, true]:
				ui.shop_open = open
				ui.open_stores()
				await _wait(m, 4)
				var r := ui.pop_panel.get_global_rect()
				var at := "%dx%d in %s, %s" % [size.x, size.y, L.NAMES[lang], "unfolded" if open else "folded"]
				if not Rect2(Vector2.ZERO, ui.root.get_viewport_rect().size).encloses(r):
					cut.append("%s: the stores %s are off the screen" % [at, r])
				for t in ReviewMenus.inside(ui.pop_panel, r):
					cut.append("%s: %s" % [at, t])
				ui.close_pop()
	for t in cut:
		print("    ", t)
	ok.call("it fits four screens in three languages with eight goods in it", cut.is_empty())
	ui.shop_goods = D.WORKSHOP_GOODS
	ui.shop_open = false
	L.lang = keep[0]
	m.get_window().size = keep[1]
	ui.rebuild()
	for t in bad:
		print("bad: ", t)
	print("GOODSLIST all well" if bad.is_empty() else "GOODSLIST %d wrong" % bad.size())
