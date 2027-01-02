class_name ReviewCard
extends RefCounted
## --check=buildcard: what the game says of a building before it is built (BuildCard) is true and can be read.
## Every one in D.ORDER has its line and its facts; asking changes nothing in the kampung; then each is really built, in a
## kampung as it is and in one that has nothing yet, and what was foretold is compared with what the game then works out;
## two go the player's whole way, through the menu, the bar and the villagers' work; what is locked or too dear says why; and it
## fits every screen in all three languages. And its line "what it needs → what it makes → who uses it" (Chain), on the card and
## on the panel of one that stands, with the mark on what is missing there. Ends with "BUILDCARD all well".

static func _wait(m: Node, n: int) -> void:
	for k in n:
		await m.get_tree().process_frame

static func _said(on: Node) -> String:
	var t := ""
	for l: Label in on.find_children("*", "Label", true, false):
		if not l.is_queued_for_deletion() and l.is_visible_in_tree():
			t += l.text + "|"
	return t

static func _fact(fs: Array, k: String) -> Dictionary:
	for f: Dictionary in fs:
		if f["k"] == k:
			return f
	return {}

## All that a question might have disturbed.
static func _state(g: Game) -> int:
	var s := [g.pop, g.free_pop, g.happy, g.needs, g.svc, g.fx, g.harmony, g.beauty, g.seri, g.res, g.meal_share, g.troops, g.armed, g.comm, g.tcomm, g.pop_cap, g.cap, g.occ.size(), g.next_uid, g.hungry, g.homeless]
	for b in g.blds:
		s.append([b.uid, b.id, b.workers, b.slots, b.boost, b.trip, b.res, b.stock, b.prog])
	return str(s).hash()

static func _card_of(ui: UI, id: String) -> Control:
	for c: Node in ui.sheet_body.find_children("*", "PanelContainer", true, false):
		if c.has_meta("build") and c.get_meta("build") == id and not c.is_queued_for_deletion():
			return c
	return null

## What is wrong with a building's line in the chain, in all three languages.
static func _line_of(ui: UI, id: String) -> PackedStringArray:
	var bad := PackedStringArray()
	var def: Dictionary = D.B[id]
	var all := Chain.steps(id)
	if def["cat"] == "decor":
		if not all.is_empty():
			bad.append("%s is an ornament with a chain" % id)
		return bad
	if all.size() < 2 or all.size() > 4:
		bad.append("%s: %d steps" % [id, all.size()])
	for lang in 3:
		L.lang = lang
		var t := Chain.text(id)
		if t.length() < (5 if lang == 0 else 10) or t.length() > (40 if lang == 0 else 90):
			bad.append("%s: its chain is %d long: %s" % [id, t.length(), t])
		for step: Array in all:
			if step.is_empty():
				bad.append("%s: an empty step: %s" % [id, t])
			for e: String in step:
				if Chain.word(e) == "" or Chain.word(e) == e or ui.tex_of(Chain.picture(e)) == null or not (D.RES.has(Chain.picture(e)) or Glyphs.has(Chain.picture(e)) or e.begins_with("b:")):
					bad.append("%s: '%s' has no name or no picture" % [id, e])
	# what data.gd says goes in and comes out is there, in that order
	if not Chain.OWN.has(id):
		var at := 0
		for key: String in ["in", "any", "keep", "pour", "grill", "sell", "out"]:
			for r: String in def.get(key, {}):
				at = 1 if key == "out" and all[0] != [r] else 0
				if not (all[at] as Array).has(r) and not (all[at] as Array).has("/" + r):
					bad.append("%s: %s (%s) is not in its chain: %s" % [id, r, key, all])
	return bad

static func _strip(on: Node) -> Control:
	for c: Node in on.find_children("*", "PanelContainer", true, false):
		if c.has_meta("chain") and not c.is_queued_for_deletion() and (c as Control).is_visible_in_tree():
			return c
	return null

static func _flow(on: Node) -> HFlowContainer:
	return _strip(on).find_children("*", "HFlowContainer", true, false)[0]

## The items of the line on the screen that wear the mark.
static func _marked(ui: UI) -> Array:
	var out: Array = []
	for c: Control in _strip(ui.sheet_body).find_children("Mark", "Control", true, false):
		if c.visible and c.is_visible_in_tree():
			var up: Node = c
			while not up.has_meta("item"):
				up = up.get_parent()
			out.append(up.get_meta("item"))
	return out

## A standing building with something missing, and with all it needs.
static func _lacking(m: Node, ok: Callable) -> void:
	var g: Game = m.game
	var ui: UI = m.ui
	var at := g.find("istana")
	for id: String in ["tukang", "warung", "kedai_tuak", "tabib", "chetti", "balak"]:
		var b := g.find(id)
		if b == null:
			b = g.place(id, at.i, at.j, true)
		b.workers = maxi(1, b.workers)
	m.get_window().size = Vector2i(390, 844)
	for lang in [1, 2, 0]:
		L.lang = lang
		ui.rebuild()
		await _wait(m, 3)
		for e: Array in [["tukang", ["timah"], ["timah"], "wait"], ["tukang", ["timah", "air"], ["timah", "air"], "wait"], ["warung", ["ikan", "daging"], ["ikan", "daging"], "wait"], ["warung", ["daging"], [], ""],
				["kedai_tuak", ["tuak"], ["tuak"], "wait"], ["tabib", ["ubat"], ["ubat"], "without"], ["chetti", ["keris", "tuak", "ubat", "rempah"], ["keris", "tuak", "ubat", "rempah"], "spare"]]:
			var b := g.find(e[0])
			for r: String in D.RES:
				g.res[r] = 3000.0
			for r: String in g.wants(b):
				b.stock[r] = g.stock_cap(b, r)
			b.idle_reason = g.idle_reason(b)
			ui.open_info(b)
			ui._refresh()
			await _wait(m, 2)
			var fed := _marked(ui)
			var fed_said := _said(_strip(ui.sheet_body))
			Chain.starve(g, b, e[1])
			ui._refresh()
			await _wait(m, 3)
			var got := _marked(ui).map(func(x: String) -> String: return x.trim_prefix("/"))
			var said := _said(_strip(ui.sheet_body))
			var word: String = Chain.lack(g, b).get("say", "")
			var right: bool = got == e[2] and (word == "") == (e[2] as Array).is_empty() and (word == "" or said.contains(word))
			if e[3] == "wait" and lang == 1:
				right = right and word.begins_with("No ") and word.ends_with(": waiting")
			var whole := ReviewMenus.inside(ui.sheet, ui.sheet.get_global_rect())
			ok.call("%s in %s: fed no mark%s; with no %s the mark is on %s: '%s'" % [e[0], L.NAMES[lang], "" if fed.is_empty() else " BUT " + str(fed), "/".join(e[1]), got, word],
				fed.is_empty() and right and whole.is_empty() and (word == "" or not fed_said.contains(word)))
			# some comes into the stores: it is on its way, then there
			if e[0] == "tukang":
				for r: String in e[1]:
					g.res[r] = 50.0
				ui._refresh()
				ok.call("  there is some again: '%s'" % Chain.lack(g, b).get("say", ""), g.idle_reason(b) != "no_input" or Chain.lack(g, b).get("say", "") == Chain.t("come", [Chain._names(e[1], Chain.t("comma"))]))
				for r: String in e[1]:
					b.stock[r] = g.stock_cap(b, r)
				b.idle_reason = g.idle_reason(b)
				ui._refresh()
				ok.call("  and once it is there the mark is gone", _marked(ui).is_empty())
	L.lang = 1
	var camp := g.find("balak")
	var no := camp.no_tree
	camp.no_tree = true
	ui.open_info(camp)
	ok.call("a lumber camp with no trees in reach says so: '%s'" % Chain.lack(g, camp).get("say", ""), _marked(ui) == ["kayu"])
	camp.no_tree = no
	# a tap on a good tells what it is and who uses it, and the camera stays
	var smith := g.find("tukang")
	ui.open_info(smith)
	await _wait(m, 150)   # (the camera first brings the smithy into view)
	var from: Vector3 = m.rig.target
	for c: Control in _strip(ui.sheet_body).find_children("*", "PanelContainer", true, false):
		if c.has_meta("item") and c.get_meta("item") == "timah":
			ui._press(c)
	await _wait(m, 20)
	var tip := _said(ui._bubble) if ui._bubble != null else ""
	ok.call("a tap on a good in the line tells of it: '%s'" % tip.replace("\n", " / "), tip.contains(L.t("tip_timah")) and tip.contains(L.t("b_lombong")) and tip.contains(L.t("b_tukang")))
	ok.call("and the camera stays where it is", from.distance_to(m.rig.target) < 0.01)
	# every kind of building that stands, in the narrowest panel and the widest letters
	var long := PackedStringArray()
	for size: Vector2i in [Vector2i(360, 640), Vector2i(1280, 720)]:
		m.get_window().size = size
		for lang in 3:
			L.lang = lang
			ui.rebuild()
			await _wait(m, 3)
			var seen := {}
			for b in g.blds:
				if seen.has(b.id) or D.B[b.id]["cat"] == "decor":
					continue
				seen[b.id] = true
				ui.open_info(b)
				await _wait(m, 2)
				var n := _flow(ui.sheet_body).get_line_count()
				if n > (2 if size.y > size.x else 4):
					long.append("%s at %s in %s: %d lines" % [b.id, size, L.NAMES[lang], n])
	for t in long:
		print("    ", t)
	ok.call("on a panel the line takes no more than two lines upright, four at the side", long.is_empty())
	ui.close_sheet()
	L.lang = 1
	for r: String in D.RES:
		g.res[r] = 3000.0
	m.get_window().size = Vector2i(390, 844)
	ui.rebuild()
	await _wait(m, 3)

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
	g.peace = false
	g.cap = 99999
	for r: String in g.res:
		g.res[r] = 3000.0
	await _wait(m, 3)
	# ---- every one has its line and its facts, and data.gd agrees ----
	var dumb := PackedStringArray()
	var most := 0
	for lang in 3:
		L.lang = lang
		for id: String in D.ORDER:
			var line := BuildCard.purpose(id)
			var fs := BuildCard.facts(g, id)
			if line.length() < (5 if lang == 0 else 12) or line.length() > (34 if lang == 0 else 84):
				dumb.append("%s: '%s'" % [id, line])
			if fs.is_empty() or fs.size() > BuildCard.MOST:
				dumb.append("%s has %d facts" % [id, fs.size()])
			most = maxi(most, fs.size())
			for f: Dictionary in fs:
				if f["word"] == "" or (f["icon"] as String) == "" or ui.tex_of(f["icon"]) == null:
					dumb.append("%s: %s" % [id, f])
			var def: Dictionary = D.B[id]
			var said := str(fs)
			for e: Array in [["pop", "beds", "beds"], ["store", "store", "stores"], ["troops", "troops", "warriors"]]:
				if def.has(e[0]):
					var add := int(def[e[0]][1])
					var t: String = _fact(fs, e[1]).get("text", "")
					var n: int = add if not t.contains("→") else int(t.get_slice("→", 1)) - int(t.get_slice("→", 0))
					if n != add or t == "":
						dumb.append("%s: %s '%s', data.gd has %d" % [id, e[1], t, add])
			if D.slots(id, 1) > 0 and not _fact(fs, "workers").is_empty() and not (_fact(fs, "workers")["text"] as String).begins_with(str(D.slots(id, 1))):
				dumb.append("%s: workers %s" % [id, _fact(fs, "workers")])
			for k: String in def.get("in", {}):
				if not _fact(fs, "uses").is_empty() and not said.contains("[\"%s\", \"%d\"" % [k, int(def["in"][k])]):
					dumb.append("%s does not say it uses %s" % [id, k])
	for id: String in ["istana"] + D.ORDER:
		dumb.append_array(_line_of(ui, id))
	L.lang = 1
	for t in dumb:
		print("    ", t)
	ok.call("all %d have a short line, their place in the chain and one to %d facts in three languages, as data.gd has them" % [D.ORDER.size(), most], dumb.is_empty())
	# ---- asking changes nothing, draws no luck and is quick ----
	var was := _state(g)
	var needs_was := g.needs
	seed(77)
	var luck := randi()
	seed(77)
	var from := Time.get_ticks_usec()
	var spot := g.find("istana")
	for id: String in D.ORDER:
		BuildCard.facts(g, id, BuildCard.MOST, Vector2i(spot.i + 5, spot.j + 5))
	var took := (Time.get_ticks_usec() - from) / 1000.0 / D.ORDER.size()
	ok.call("asking about all of them leaves the kampung exactly as it was", _state(g) == was and is_same(needs_was, g.needs))
	ok.call("and draws no random number", randi() == luck)
	ok.call("%.2f ms for each, with %d buildings standing" % [took, g.blds.size()], took < 6.0)
	# ---- foretold, then built ----
	for round_: String in ["as it is", "with nothing for the people yet"]:
		if round_ != "as it is":
			for b in g.blds.duplicate():
				if b.id != "istana" and (D.B[b.id].has("serve") or D.B[b.id].has("faith") or D.B[b.id].has("beauty") or D.B[b.id].get("rest", false) or D.B[b.id].has("troops") or b.id == "menara"):
					g.demolish(b)
			g.armed = 0
			g.meal_share = 0.0
			for r: String in ["cili", "ubat", "tuak", "makanan", "daging"]:
				g.res[r] = 0.0
		var off := PackedStringArray()
		var n := 0
		var rises := {}
		for id: String in D.ORDER:
			if D.tool(id):
				continue
			var there := g.find(id)
			if there != null and D.B[id].get("unique", false):
				g.demolish(there)
			for b in g.blds:   # hands enough for its crew
				if g.free_pop >= 3:
					break
				if b.id in ["sawah", "balak", "kebun", "jeti", "lombong"] and b.workers > 0:
					b.workers -= 1
					g._fit_workers()
			g.recompute(false)
			var stock := g.res.duplicate()
			var now := BuildCard.look(g)
			var then := BuildCard.look(g, id)
			var ready := BuildCard.look(g, id, true)
			var b := g.place(id, spot.i, spot.j, true)
			g.res = stock.duplicate()
			g._refresh_needs()
			n += 1
			if b.workers != b.slots:
				off.append("%s got %d workers of %d" % [id, b.workers, b.slots])
			var real := {"happy": g.happy, "seri": g.seri, "tax": g.tax_rate(), "harmony": g.harmony}
			for k: String in real:
				if absf(float(real[k]) - float(then[k])) > 0.05:
					off.append("%s, %s: foretold %.2f, is %.2f" % [id, k, then[k], real[k]])
				if absf(float(then[k]) - float(now[k])) > 0.05:
					rises[k] = int(rises.get(k, 0)) + 1
			for k: String in D.NEEDS:
				if absf(float(g.needs[k]) - float(then["needs"][k])) > 0.002:
					off.append("%s, %s: foretold %.3f, is %.3f" % [id, k, then["needs"][k], g.needs[k]])
				if absf(float(then["needs"][k]) - float(now["needs"][k])) > 0.004:
					rises[k] = int(rises.get(k, 0)) + 1
			# the figures marked "~": its goods there, or its warriors trained
			var r := BuildCard.gives(id)
			if D.B[id].has("troops"):
				g.troops += int(D.B[id]["troops"][1])
				g.recompute(false)
			elif r == "makanan":
				g.meal_share = maxf(g.meal_share, minf(1.0, BuildCard._fed(g, BuildCard._stand_in(g, id)) / g.pop))
			elif r != "":
				g.res[r] = maxf(float(g.res[r]), float(g.pop))
			g._refresh_needs()
			if absf(g.happy - float(ready["happy"])) > 0.6:
				off.append("%s, once it delivers: foretold %.1f, is %.1f" % [id, ready["happy"], g.happy])
			if D.B[id].has("troops"):
				g.troops -= int(D.B[id]["troops"][1])
			g.meal_share = 0.0 if round_ != "as it is" else g.meal_share
			g.demolish(b)
			g.res = stock
			g._refresh_needs()
		for t in off:
			print("    ", t)
		ok.call("a kampung %s: %d built, happiness, the six needs, prosperity and tax are what was foretold (changed by: %s)" % [round_, n, rises], off.is_empty())
	for k: String in ["happy", "health", "faith", "learn", "fun", "safety", "seri"]:
		var some := false
		for id: String in D.ORDER:
			some = some or not _fact(BuildCard.facts(g, id, 99), k).is_empty()
		ok.call("something says what it does for: " + k, some)
	# ---- food and output, on real ground ----
	for id: String in ["sawah", "jeti", "pemburu", "kandang", "ladang", "kedai", "warung"]:
		for b in g.blds.duplicate():
			if b.id == id:
				g.demolish(b)
		for b in g.blds:
			if g.free_pop < 3 and b.id in ["balak", "kebun", "lombong", "sawah", "tukang"] and b.workers > 0:
				b.workers -= 1
				g._fit_workers()
		var t := ui._nearest_ok(id, spot.i + 6, spot.j + 6, null)
		if g.can_place(id, t.x, t.y) != "":
			ok.call("%s: no ground for it" % id, false)
			continue
		var fake := BuildCard._stand_in(g, id, t)
		var makes := BuildCard._makes(g, fake)
		var fed := BuildCard._fed(g, fake, true)
		var net := g.food_net()
		var b := g.place(id, t.x, t.y, true)
		var real := g.day_rate(b) if id == "pemburu" else float(g.rate(b)[BuildCard.gives(id)])
		b.prog = 0.5   # (a kitchen at work: what it uses up counts too)
		var eats := (g.food_net() - net) / D.EAT if BuildCard.gives(id) in D.FOOD or id == "warung" else 0.0
		ok.call("%s: said %.0f a minute, makes %.0f; said to feed %.0f, feeds %.0f" % [id, makes, real, fed, eats], absf(makes - real) <= 0.03 * real + 0.2 and absf(fed - eats) <= 0.25 * eats + 0.5)
	# ---- the player's own way: the menu, the bar, the villagers' work ----
	for b in g.blds.duplicate():   # room for another of each
		if b.id in ["tabib", "wayang", "rumah"] and g.count(b.id) > 1:
			g.demolish(b)
	for r: String in g.res:
		g.res[r] = 3000.0
	m.get_window().size = Vector2i(390, 844)
	ui.rebuild()
	await _wait(m, 5)
	for id: String in ["tabib", "wayang"]:
		ui.build_cat = D.B[id]["cat"]
		ui.open_build()
		await _wait(m, 4)
		ui._press(_card_of(ui, id))
		await _wait(m, 4)
		ok.call("%s: one tap in the menu and it is in hand, with its line in the bar" % id, ui.placing.get("id", "") == id and ui.about.strip.is_visible_in_tree() and _said(ui.about.strip).contains(BuildCard.purpose(id)))
		var in_bar := _said(ui.about.strip)
		var bar_h := ui.place_bar.size.y / ui._vp.y
		ok.call("the bar leaves the land in sight: %d%% of the screen" % int(bar_h * 100.0), bar_h < 0.27)
		ui._press(ui.about.strip)
		await _wait(m, 4)
		ok.call("a tap on it opens the card", ui.card_open() and _said(ui._card_pan).contains(BuildCard.purpose(id)) and in_bar.contains("→"))
		for b: Button in ui._card_pan.find_children("*", "Button", true, false):
			if b.has_meta("go"):
				ui._press(b)
		await _wait(m, 4)
		ok.call("its button goes back to choosing the spot", not ui.card_open() and ui.placing.get("id", "") == id)
		for b in g.blds:
			if g.free_pop < 3 and b.id in ["balak", "kebun", "lombong", "sawah", "tukang"] and b.workers > 0:
				b.workers -= 1
				g._fit_workers()
		var foretold := BuildCard.look(g, id)
		var before := BuildCard.look(g)
		var n := g.built(id)
		ui.confirm_place()
		ok.call("Build here begins the work", g.count(id) == n + 1 and g.built(id) == n)
		ui.set_speed(3)
		var t0 := Luck.ms()
		while g.built(id) == n and Luck.ms() - t0 < 60000:
			await _wait(m, 1)
		ui.set_speed(0)
		g._refresh_needs()
		var key: String = (D.B[id]["serve"] as Dictionary).keys()[0]
		ok.call("%s stands: %s %d%% -> foretold %d%%, is %d%%; happiness %.0f -> %.0f, is %.0f" % [id, key, 100 * before["needs"][key], 100 * foretold["needs"][key], 100 * g.needs[key], before["happy"], foretold["happy"], g.happy],
			g.built(id) == n + 1 and absf(g.needs[key] - foretold["needs"][key]) < 0.06 and absf(g.happy - float(foretold["happy"])) < 3.0)
	await _lacking(m, ok)
	# ---- too dear, and locked ----
	ui.build_cat = "basic"
	g.res["kayu"] = 5.0
	g.res["tarah"] = 0.0   # (and no beams: one of them would pay for two of timber, see Ways)
	ui.open_build()
	await _wait(m, 4)
	ui._press(_card_of(ui, "rumah"))
	await _wait(m, 3)
	var go: Button = null
	for b: Button in ui._card_pan.find_children("*", "Button", true, false) if ui.card_open() else []:
		if b.has_meta("go"):
			go = b
	ok.call("a house with 5 timber: the card says what is missing (25), and Build waits", go != null and go.disabled and _said(ui._card_pan).contains(BuildCard.w("short", [25])) and ui.placing.is_empty())
	g.res["kayu"] = 500.0
	ui._refresh()
	ok.call("the timber comes in: Build can be pressed", go != null and not go.disabled)
	if go != null:
		ui._press(go)
	await _wait(m, 3)
	ok.call("and it is in hand", ui.placing.get("id", "") == "rumah" and not ui.card_open())
	ui.cancel_place()
	spot.lvl = 1
	g.recompute(false)
	ui.build_cat = "trade"
	ui.open_build()
	await _wait(m, 4)
	ui._press(_card_of(ui, "kedai"))
	await _wait(m, 3)
	ok.call("a locked one opens too, and says which palace it needs", ui.card_open() and ui.placing.is_empty() and _said(ui._card_pan).contains(L.t("need_istana", [3])) and _said(ui._card_pan).contains(BuildCard.purpose("kedai")))
	ui.close_card()
	spot.lvl = 5
	g.recompute(false)
	var about: Control = null
	for c: Control in _card_of(ui, "kebun").find_children("*", "Control", true, false):
		if c.has_meta("about"):
			about = c
	ui._press(about)
	await _wait(m, 3)
	ok.call("the small i in the menu opens the card, and the menu stays", ui.card_open() and ui.placing.is_empty() and ui.sheet_kind == "build")
	ui.close_card()
	ui.start_place("pagar")
	await _wait(m, 3)
	ok.call("an ornament says little: no line, %d facts" % ui.about._chips.get_child_count(), not ui.about._for.visible and ui.about._chips.get_child_count() <= BuildCard.MOST_DECOR)
	ui.cancel_place()
	ui.start_place("perigi")
	ok.call("a well shows on the ground how far it reaches", ui.ghost.has_node("Reach"))
	ui.cancel_place()
	ui.close_sheet()
	# ---- with no sheet open: what kept a card and the bar up to date goes with them ----
	await _wait(m, 3)
	ui.start_place("balak")
	await _wait(m, 3)
	ui.about.open("balak")
	await _wait(m, 3)
	var kept := ui.updaters.size()
	ui.close_card()
	ui.cancel_place()
	ui.start_place("rumah")   # (the price in the bar is another one)
	await _wait(m, 3)
	var bar_now := ui.updaters.size()
	ui.cancel_place()
	ui.start_place("perigi")
	ui.cancel_place()
	ui._refresh()
	ok.call("the card and the bar are kept up to date (%d, then %d things to look after), and nothing is looked after that is gone (%d)" % [kept, bar_now, ui.updaters.size()],
		kept > bar_now and bar_now > 0 and ui.updaters.size() <= D.cost("perigi", 0).size())
	# ---- it fits ----
	var cut := PackedStringArray()
	var seen := 0
	for size: Vector2i in [Vector2i(360, 640), Vector2i(390, 844), Vector2i(844, 390), Vector2i(1280, 720)]:
		m.get_window().size = size
		for lang in 3:
			L.lang = lang
			ui.rebuild()
			await _wait(m, 3)
			var vp := ui.root.get_viewport_rect().size
			var room := Rect2(Vector2.ZERO, vp).grow(-4.0)
			for id: String in D.ORDER:
				if D.is_decor(id) and id not in ["pagar", "datuk_kong", "astaka_juara"]:
					continue
				var at := "%s at %dx%d in %s" % [id, size.x, size.y, L.NAMES[lang]]
				ui.start_place(id)
				await _wait(m, 2)
				if not room.encloses(ui.place_bar.get_global_rect()):
					cut.append("%s: the bar %s" % [at, ui.place_bar.get_global_rect()])
				if ui.place_bar.size.y > vp.y * 0.3:
					cut.append("%s: the bar takes %d of %d" % [at, ui.place_bar.size.y, vp.y])
				for t in ReviewMenus.inside(ui.place_bar, ui.place_bar.get_global_rect()):
					cut.append(at + ", bar: " + t)
				ui.about.open(id)
				await _wait(m, 3)
				if not room.encloses(ui._card_pan.get_global_rect()):
					cut.append("%s: the card %s" % [at, ui._card_pan.get_global_rect()])
				for t in ReviewMenus.inside(ui._card_pan, ui._card_pan.get_global_rect()):
					cut.append(at + ", card: " + t)
				var rows := _flow(ui._card_pan).get_line_count() if not D.is_decor(id) and D.B[id]["cat"] != "decor" else 1
				if rows > 2:
					cut.append("%s: its chain takes %d lines" % [at, rows])
				if ui._card_box.get_combined_minimum_size().y > (ui._card_box.get_parent() as Control).size.y + 1.0:
					cut.append("%s: the card has to be scrolled" % at)
				ui._card_dim.free()
				ui.cancel_place()
				seen += 1
	for k in mini(cut.size(), 30):
		print("    ", cut[k])
	ok.call("%d bars and cards on 4 screens in 3 languages, %d not whole" % [seen, cut.size()], cut.is_empty())
	L.lang = keep[0]
	m.get_window().size = keep[1]
	ui.rebuild()
	for t in bad:
		print("bad: ", t)
	print("BUILDCARD all well" if bad.is_empty() else "BUILDCARD %d wrong" % bad.size())
