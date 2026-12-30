class_name ReviewFell
extends RefCounted
## A part of --check=fell: how long the felling of a tree takes, for the woodcutters of a Lumber Camp and on land
## marked for clearing, that one round is one tree for them too, and that its loads are carried off from where it lies.

const SWINGS := 4.4        # by hand and for a woodcutter: seconds from the first swing until an ordinary tree tips, at most
const DOWN := 1.6          # ...and from there until it lies
const ROUND := 7.3         # by hand: from the press until the villager is free again
const PLOT := 30.0         # four woodcutters, six marked trees beside one another: from the first at a trunk to the last tree down

static func check(m: Node) -> PackedStringArray:
	var g: Game = m.game
	var a := g.agents
	var fe := g.felling
	var tr := g.terrain
	var bad := PackedStringArray()
	var camp := g.find("balak")
	# ---- the work in a tile is what it was, however it is shared out between the trunk and the logs ----
	var odd := 0
	var tried := 0
	var longest := 0.0
	for j in Terrain.N:
		for i in Terrain.N:
			var t := Vector2i(i, j)
			if fe._tree(t).is_empty():
				continue
			tried += 1
			longest = maxf(longest, fe.round_secs(t, 1.0))
			if fe.round_secs(t, 1.0) > SWINGS + DOWN + 0.7 + (Felling.BLOW + 0.5 if fe._height(t) > Felling.BIG else 0.0):
				odd += 1
	print("FELL pace: %d trees, the longest round at the trunk %.1f s, %d take too long" % [tried, longest, odd])
	if odd > 0 or tried < 40:
		bad.append("%d of %d trees take too long to fell" % [odd, tried])
	# ---- six trees marked for clearing ----
	g.marked.clear()
	g.logs.clear()
	g.tree_hp.clear()   # (the short run left some half cut)
	m.rig.target = Vector3(camp.i + 1.0, 0, camp.j + 1.0)   # (the falling trees are shown near the camera only)
	m.rig.zoom = 20.0
	for u in a.folk:
		if u.work == camp:   # all of them with empty hands, whatever they were about
			a._drop_load(u)
			u.state = "idle"
			u.timer = 0.0
	# ...and no load waiting on the camp's own pile: with the stores kept low below, one of the four would carry that
	# home before anything else (Agents._from_pile) and come to the plot from the stores, and PLOT is the time of four
	var lies := g.stock_of(camp, g.piles.good(camp))
	if lies >= g.piles.unit(camp) - 0.01:
		g.pickup(camp, g.piles.good(camp), lies)
	print("FELL the camp: %d woodcutters, %.0f wood on its pile put by" % [camp.workers, lies if lies >= g.piles.unit(camp) - 0.01 else 0.0])
	var near: Array = []
	for j in Terrain.N:
		for i in Terrain.N:
			var t := Vector2i(i, j)
			if not fe._tree(t).is_empty() and g.can_mark(t) and g.tree_stand(t, 0).x >= 0 and fe._height(t) <= Felling.BIG:
				near.append([Vector2(i, j).distance_to(Vector2(camp.i, camp.j)), t])
	near.sort()
	var plot: Array = []
	for e: Array in near:
		if plot.size() < 6 and Vector2(e[1] - near[0][1]).length() < 6.0:
			plot.append(e[1])
	for t: Vector2i in plot:
		g.mark_land(t)
	var seen := {}       # tile -> [who, first swing, tips, lies, cleared, how often a round was begun there]
	var held := {}       # who -> the tile they are at
	var clock := 0.0
	var from := -1.0
	var done := -1.0
	var most := 0
	var fetched := 0
	var strange := 0
	var was := {}
	while clock < 200.0 and (done < 0.0 or not g.logs.lying.is_empty()):
		g.res["kayu"] = minf(float(g.res["kayu"]), float(g.cap) * 0.3)
		clock += await Review._frame(m)
		for u in a.folk:
			if u.work != camp:
				continue
			var before: String = was.get(u.serial, "")
			was[u.serial] = u.state
			if u.state == "haul" and before == "log":
				fetched += 1
				strange += 0 if absf(u.loot - g.batch(camp)) < 0.01 and u.cargo == "kayu" else 1
			if u.state != "chop" or not plot.has(u.tree):
				held.erase(u.serial)
				continue
			if from < 0.0:
				from = clock
			if held.get(u.serial) != u.tree:
				held[u.serial] = u.tree
				if not seen.has(u.tree):
					seen[u.tree] = [u.serial, -1.0, -1.0, -1.0, -1.0, 0]
				seen[u.tree][5] += 1
			var s: Array = seen[u.tree]
			if s[0] == u.serial and s[1] < 0.0 and int((u.node.get_meta(&"rig") as Anim.Rig).cue.x) == 3:
				s[1] = clock
		for t: Vector2i in seen:
			var s: Array = seen[t]
			var f := fe._fall_of(t)
			if f != null and s[2] < 0.0:
				s[2] = clock
			if f != null and f.landed and s[3] < 0.0:
				s[3] = clock
			if s[4] < 0.0 and not tr.is_tree(t.x, t.y):
				s[4] = clock
		var lie := 0
		for t: Vector2i in g.logs.lying:
			lie += int(g.logs.lying[t][0])
		most = maxi(most, lie)
		if done < 0.0 and plot.all(func(t: Vector2i) -> bool: return not tr.is_tree(t.x, t.y)):
			done = clock
	var once := 0
	var slow := 0.0
	var drop := 0.0
	for t: Vector2i in seen:
		var s: Array = seen[t]
		if s[5] == 1 and s[1] >= 0.0 and s[2] > s[1] and s[3] > s[2] and s[4] >= 0.0:
			once += 1
			slow = maxf(slow, s[2] - s[1])
			drop = maxf(drop, s[4] - s[2])
	print("FELL a plot: %d marked trees, %d of them seen to come down in one round of one woodcutter; first swing to the tip %.1f s at most, from there to the cleared tile %.1f s; all down after %.1f s; %d loads lay at once, %d fetched in %.0f s" % [plot.size(), once, slow, drop, done - from, most, fetched, clock])
	if plot.size() < 6 or once < 4:
		bad.append("on marked land one round is not one tree (%d of %d)" % [once, plot.size()])
	if slow > SWINGS / minf(1.0, g.work_mult()) or drop > DOWN + 0.3 or done < 0.0 or done - from > PLOT:
		bad.append("clearing marked land takes too long (%.1f s of swings, %.1f s to fall, the plot %.1f s)" % [slow, drop, done - from])
	if fetched < plot.size() or strange > 0 or not g.logs.lying.is_empty():
		bad.append("the logs of the plot are not all carried off (%d fetched, %d of the wrong size, %d tiles left)" % [fetched, strange, g.logs.lying.size()])
	# ---- an ordinary tree of the forest: one round, and then its three loads ----
	var tree := Vector2i(-1, -1)
	clock = 0.0
	while clock < 120.0 and tree.x < 0:
		g.res["kayu"] = minf(float(g.res["kayu"]), float(g.cap) * 0.3)
		clock += await Review._frame(m)
		for t: Vector2i in g.logs.lying:
			tree = t
	if tree.x < 0:
		bad.append("no tree of the forest was felled for its logs")
		return bad
	var loads := int(g.logs.lying[tree][0])
	var each := g.logs.secs(tree)
	var work := fe._tips(tree) + fe._landing(tree) + loads * g.logs.secs(tree)
	var text: Dictionary = JSON.parse_string(g.save_text())
	var kept: Array = text.get("logs", [])
	var had: Dictionary = g.logs.lying.duplicate(true)
	g.logs.load_from(kept)
	var same := g.logs.lying.size() == had.size() and g.logs.lying.has(tree) and int(g.logs.lying[tree][0]) == loads
	g.logs.load_from("nonsense")
	var none := g.logs.lying.is_empty()
	g.logs.lying = had
	var is_clear := tr.is_cleared(tree.x, tree.y)
	clock = 0.0
	while clock < 200.0 and g.logs.lying.has(tree):
		g.res["kayu"] = minf(float(g.res["kayu"]), float(g.cap) * 0.3)
		clock += await Review._frame(m)
	print("FELL the forest: the tree at %s down in one round, %d loads lie there (%.1f s of work each, %.1f s with the round; cut from the standing tree %.1f s), the tile %s; the last carried off %.0f s later; saved and read back: %s" % [tree, loads, each, work, D.TREE_CHOPS * LyingLogs.LOAD, "cleared" if is_clear else "not cleared", clock, "the same" if same and none else "not the same"])
	if loads != D.TREE_CHOPS or not is_clear or g.logs.lying.has(tree) or not same or not none:
		bad.append("a tree of the forest does not leave its loads where it fell, to be fetched and saved")
	if work > D.TREE_CHOPS * LyingLogs.LOAD + 0.1 or work < D.TREE_CHOPS * LyingLogs.LOAD - 2.0:
		bad.append("felling a tree and fetching its loads is not the work it was (%.1f s for %.1f s)" % [work, D.TREE_CHOPS * LyingLogs.LOAD])
	# ---- built over: what lies there is not lost ----
	var at := Vector2i(1, 1)
	g.logs.lying[at] = [2, 1.0, Vector2(0, 1)]
	var stood: Variant = g.occ.get(at)
	g.occ[at] = camp
	g.res["kayu"] = 10.0
	clock = 0.0
	while clock < 1.0 and g.logs.lying.has(at):
		clock += await Review._frame(m)
	if stood == null:
		g.occ.erase(at)
	else:
		g.occ[at] = stood
	if g.logs.lying.has(at) or float(g.res["kayu"]) < 10.0 + 2.0 * Felling.load_by_hand() - 1.0:
		bad.append("logs that are built over are lost")
	return bad
