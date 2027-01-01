class_name Events
extends RefCounted
## Life in the houses between the feasts: weddings, births, now and then the funeral of an old grandparent, and the
## family's visits to the grave afterwards. A household is simply the people of one community who share a home; it is
## remembered by the tile of the house ("i,j"), which survives saving. The elders who die belong to the households
## but were never counted among the villagers (Game.pop), so nobody at work is lost; a child joins the count only when
## it has grown up and there is a bed for it.
##
## WHERE THE GRAVES ARE. A community that has its burial ground lays its dead INSIDE it, at the ground's own places
## (Pusara): they are taken one after the other, and when all are taken the oldest grave gives up its place. Such a
## grave belongs to the ground: it goes along when the ground is moved or turned. Graves that an older save has
## beside the fence are moved inside when it is loaded (settle). Where no ground is built the grave is dug at the edge
## of the forest, or the ashes are given to the water, and at most MAX_GRAVES of those are kept.

const GROWN := 8              # days until a child counts as a villager
const FUNERAL_FROM := 12      # no funeral before this day, nor in a kampung smaller than FUNERAL_POP
const FUNERAL_POP := 16
const MAX_GRAVES := 8           # graves kept outside a burial ground (inside it: as many as it has places)
const WAIT := 4               # days somebody who has died waits for a morning without a feast

var f: Festival
var g: Game
var next := {"wedding": 6, "birth": 8, "funeral": FUNERAL_FROM + 3}   # the first day each may come again
var births: Array = []        # [day of birth, community, girl, name number, parent's number] (the last three since people have names)
var graves: Array = []        # [community, x, z, turn, day]
var mourn := {}               # home "i,j" -> last day of mourning
var now := {}                 # today's event: {"kind", "comm", "home", "day"}
var passed: Array = []        # those who have died and are not yet laid to rest: [day, community, home "i,j", name] (Hayat)
var forced := ""              # --event=<kind>[:<community>]
var burial            # the laying to rest that is being watched now (never saved: the grave itself is in `graves`)
var _happy_day := -9
var _nodes: Array[Node3D] = []
var _hinted := false
var _t := 0.0
var _was := {}                # community -> [corner, angle] of its burial ground as it stood at the last look

static func key(b: Game.Bld) -> String:
	return "%d,%d" % [b.i, b.j]

func house(k: String) -> Game.Bld:
	var p := k.split(",")
	if p.size() != 2:
		return null
	var b: Game.Bld = g.occ.get(Vector2i(int(p[0]), int(p[1])), null)
	return b if b != null and D.B[b.id].has("pop") else null

var bangles := -9   # the day of the last bangle day (FirstDays)

func save() -> Dictionary:
	return {"next": next, "births": births, "graves": graves, "mourn": mourn, "now": now, "passed": passed, "bangles": bangles}

func load_from(d: Dictionary) -> void:
	clear()
	for k: String in next.keys():
		next[k] = int((d.get("next", {}) as Dictionary).get(k, maxi(int(next[k]), g.day + 2)))
	for e: Array in d.get("births", []):
		var b: Array = [int(e[0]), str(e[1])]
		if e.size() >= 5:   # the child has a name and a parent (Story.birth)
			b.append_array([bool(e[2]), int(e[3]), int(e[4])])
		births.append(b)
	for e: Array in d.get("graves", []):
		graves.append([str(e[0]), float(e[1]), float(e[2]), float(e[3]), int(e[4])])
	for k: String in d.get("mourn", {}):
		mourn[k] = int(d["mourn"][k])
	for e in d.get("passed", []):
		if typeof(e) == TYPE_ARRAY and (e as Array).size() >= 4:
			passed.append([int(e[0]), str(e[1]), str(e[2]), str(e[3])])
	bangles = int(d.get("bangles", -9))
	var n: Dictionary = d.get("now", {})
	if n.has("kind") and int(n.get("day", -1)) == g.day:
		now = {"kind": str(n["kind"]), "comm": str(n["comm"]), "home": str(n["home"]), "day": g.day}
		if typeof(n.get("two")) == TYPE_ARRAY:   # the pair themselves are in the scenes (Weddings)
			now["two"] = n["two"]
	_was = {}
	settle()
	_stones()

func clear() -> void:
	next = {"wedding": 6, "birth": 8, "funeral": FUNERAL_FROM + 3}
	births = []
	graves = []
	mourn = {}
	now = {}
	passed = []
	bangles = -9
	burial = null
	_happy_day = -9
	_stones()

func lift() -> float:
	return 3.0 if g.day - _happy_day <= 1 else 0.0

func music() -> String:
	if now.is_empty():
		return ""
	var h := f.hour()
	match now["kind"]:
		"wedding": return "fest_wedding" if h > 0.29 and h < 0.63 else ""
		"funeral": return "fest_mourning" if h > 0.0 and h < 0.24 else ""
	return ""

func mourns(u: Agents.Unit) -> bool:
	if mourn.is_empty() or u.home == null:
		return false
	return int(mourn.get(key(u.home), -1)) >= g.day and not now.is_empty() and now.get("comm", "") == u.comm

func tick(dt: float) -> void:
	if burial != null and not burial.on():   # laid to rest, or the rite was ended: the finished grave, at once
		burial = null
		_t = 0.0
	_t -= dt
	if _t > 0.0:
		return
	_t = 5.0
	if settle():   # (the ground was moved, turned or newly built)
		_stones()
	_show()

## Which graves are to be seen: not one that a house was built over (the stone gives way), and not yet the one that
## is being closed before the eyes of the family (Burial).
func _show() -> void:
	for k in mini(_nodes.size(), graves.size()):
		var e: Array = graves[k]
		if is_instance_valid(_nodes[k]):
			var t := Vector2i(floori(e[1]), floori(e[2]))   # (a burial ground is no house: the graves lie in it)
			_nodes[k].visible = (not g.is_solid(t) or D.GRAVES.has(g.occ[t].id)) and not (burial != null and burial.hides(e))

## Called at dawn, after the feasts of the day are known.
func new_day() -> void:
	for e: Array in births.duplicate():
		if g.day - int(e[0]) >= GROWN and _join(e):
			births.erase(e)
	for k: String in mourn.keys():
		if int(mourn[k]) < g.day:
			mourn.erase(k)
	if int(now.get("day", -1)) != g.day:
		now = {}
	for e: Array in passed.duplicate():   # (feast after feast: the burial was held quietly)
		if g.day - int(e[0]) > WAIT:
			passed.erase(e)
	if now.is_empty() and (forced != "" or f.today.is_empty()):
		_choose()
	if now.is_empty():
		_anniversary()
		return
	match now["kind"]:
		"wedding":
			f._plan.append([0.29, 0.44, func() -> Festival.Act: return Festival.about(bridal_walk(), "wedding"), "main", null, false])
			f._plan.append([0.44, 0.63, func() -> Festival.Act: return Festival.about(wedding(), "wedding"), "main", null, false])
		"birth":
			f._plan.append([0.2, 0.44, func() -> Festival.Act: return Festival.about(cradle(), "birth"), "main", null, false])
		"funeral":
			f._plan.append([0.0, 0.14, func() -> Festival.Act: return Festival.about(last_walk(), "funeral"), "main", null, false])
			f._plan.append([0.14, 0.24, func() -> Festival.Act: return Festival.about(rite(), "funeral"), "main", null, false])

func _choose() -> void:
	var kind := ""
	var c := ""
	if forced != "":
		kind = forced.get_slice(":", 0)
		c = forced.get_slice(":", 1) if forced.contains(":") else ""
	else:
		# whichever has been waiting longest for a day without a feast (so that a wedding does not always go before a cradle)
		var due := {}
		if not passed.is_empty():   # the dead do not wait their turn
			due["funeral"] = -1
		if g.day >= int(next["wedding"]) and g.pop >= 10:
			due["wedding"] = int(next["wedding"])
		if g.day >= int(next["birth"]) and g.pop >= 8:
			due["birth"] = int(next["birth"])
		for k: String in ["funeral", "wedding", "birth"]:
			if due.has(k) and (kind == "" or int(due[k]) < int(due[kind])):
				kind = k
	if kind == "":
		return
	var dead: Array = []   # whose funeral it is, when it is somebody's
	if kind == "funeral" and not passed.is_empty() and (c == "" or c == str(passed[0][1])):
		dead = passed.pop_front()
		c = str(dead[1])
	# who marries: two who are promised to each other need not wait for the luck of the draw, and after them the two
	# who have been sitting by the river (Threads); only then anybody
	var pair: Array = []
	if kind == "wedding" and c == "":
		for q: String in D.COMM:
			if int(g.comm.get(q, 0)) >= 4 and not g.hayat.promised(q).is_empty():
				c = q
				break
		if c == "" and f.threads != null:
			pair = f.threads.betrothed()
			if not pair.is_empty():
				c = (pair[0] as Agents.Unit).comm
	if c == "":
		var l: Array[String] = []
		for q: String in D.COMM:
			if int(g.comm.get(q, 0)) >= 4:
				l.append(q)
		if l.is_empty():
			return
		c = l[randi() % l.size()]
	var hs := f.homes([c])
	if hs.is_empty():
		return
	var at: Game.Bld = hs[randi() % hs.size()]
	if not dead.is_empty() and house(str(dead[2])) != null:   # from their own door
		at = house(str(dead[2]))
	if kind == "wedding":   # the bride leaves from her own door
		var vow = g.hayat.promised(c)
		var two: Array = vow if not vow.is_empty() else pair
		if two.size() >= 2 and hs.has((two[1] as Agents.Unit).home):
			at = (two[1] as Agents.Unit).home
	now = {"kind": kind, "comm": c, "home": key(at), "day": g.day}
	match kind:
		"wedding":
			next[kind] = g.day + randi_range(6, 9)
			_happy_day = g.day
			g.stats["weddings"] = int(g.stats.get("weddings", 0)) + 1
			now["two"] = g.story.wedding(c, now["home"], pair)
			if f.threads != null:
				f.threads.wed()
		"birth":
			next[kind] = g.day + randi_range(5, 8)
			var child: Array = [g.day, c]
			child.append_array(g.story.birth(c, now["home"]))
			births.append(child)
			g.stats["births"] = int(g.stats.get("births", 0)) + 1
		"funeral":
			next[kind] = g.day + randi_range(14, 20)
			mourn[now["home"]] = g.day
			if dead.is_empty():
				g.story.note("funeral", ["c:" + c])
			else:
				g.story.note("funeral_of", [str(dead[3]), "c:" + c])
			if forced == "" and not _hinted and g.find(D.GRAVE_OF[c]) == null:
				_hinted = true
				g.toast.emit(L.t("ev_need_grave"), 0)
	var hb := house(str(now["home"]))
	g.spot.emit(L.t("ev_funeral_of", [g.story.word(str(dead[3]))]) if not dead.is_empty() else L.t("ev_" + kind + "_t", [L.t("c_" + c)]), 2 if kind != "funeral" else 0, func() -> Vector3:
		return f.scene_at() if not f.acts.is_empty() else (hb.center() if hb != null and g.blds.has(hb) else Vector3.INF))

## Somebody has died (Hayat): their people will lay them to rest on the first morning without a feast.
func passed_on(u: Agents.Unit, tok: String) -> void:
	passed.append([g.day, u.comm, key(u.home) if u.home != null else "", tok])
	if u.home != null:
		mourn[key(u.home)] = maxi(int(mourn.get(key(u.home), 0)), g.day + 1)

## One more villager of a community, if there is a bed: the child of `e` (an entry of `births`) has grown up, and
## comes into the kampung as the person it was born as, with its name and its parent.
func _join(e: Array) -> bool:
	if g.pop >= g.pop_cap or g.homeless > 0:
		return false
	var c: String = e[1]
	g.pop += 1
	g.comm[c] = int(g.comm.get(c, 0)) + 1
	if e.size() >= 5 and g.agents != null:
		if not g.agents.saved_folk.has(c):
			g.agents.saved_folk[c] = []
		# as a save would hand them over: [woman, look, name, household, job, house, favourite, number, since, married to, child of]
		(g.agents.saved_folk[c] as Array).append([bool(e[2]), randi() % 3, int(e[3]), 0, -1, -1, false, g.agents.new_pid(), int(e[0]), 0, int(e[4]) if int(e[4]) > 0 else -1])   # (-1: born here, the parent no longer known)
		g.story.note("grown", ["n:%s:%d:%d" % [c, 1 if bool(e[2]) else 0, int(e[3])]])
	g.recompute(false)
	return true

# ---------- the wedding ----------

func _bride() -> Game.Bld:
	return house(now["home"])

func bridal_walk() -> Festival.Act:
	var c: String = now["comm"]
	if g.run == null and c != "cina":   # he goes to her (the Chinese pair, and those of a short run, walk together as ever)
		return Weddings.party(f)
	var b := _bride()
	var from := g.door(b) if b != null else f.hall_gate()
	var beat: Array = {"melayu": ["kompang_walk", "kompang"], "cina": ["cymbals_w", "cymbals"], "india": ["drum_walk", "drum_stand"]}.get(c, ["gong_w", "gong_beat"])
	var rows: Array = []
	var front := {"melayu": "manggar_0", "cina": "banner_1", "india": "banner_2", "kadazan": "banner_3", "iban": "banner_4"}
	for k in 2:
		rows.append(FestActs.r(0.0, -0.22 + k * 0.44, "banner_w", "", {"it": {"r": front[c]}}))
	for k in 4:
		rows.append(FestActs.r(0.5 + (k / 2) * 0.4, -0.2 + (k % 2) * 0.4, beat[0], beat[1], {"fem": 0 if k < 2 else -1}))
	if c == "melayu":
		rows.append(FestActs.r(1.62, 0.0, "procession", "", {"it": {"r": "manggar_1"}}))
	rows.append(FestActs.r(1.4, 0.14, "stroll", "wave", _pair(c, 0)))
	rows.append(FestActs.r(1.4, -0.14, "stroll", "wave", _pair(c, 1)))
	for k in 4:
		rows.append(FestActs.r(1.95 + (k / 2) * 0.38, -0.2 + (k % 2) * 0.4, "carry", "", {"it": {"both": "offer_tray"}, "who": ["own", "guest"][k % 2], "fem": 1 if k < 2 else -1}))
	for k in 5:
		rows.append(FestActs.r(2.75 + k * 0.3, -0.2 + (k % 2) * 0.4, "walk" if k < 2 else "stroll", "clap", {"who": ["kid", "kid", "guest", "own", "guest"][k]}))
	var stops: Array = [from, f.gate_of("istana"), f.hall_gate()]
	return FestActs.march(f, stops, [c], rows, 0.34)

func _pair(c: String, w: int) -> Dictionary:
	var d := {"fem": w}
	if c == "cina":
		d["who"] = "@baba" if w == 0 else "@nyonya"
	elif c == "melayu" and w == 0:
		d["who"] = "@pendekar"
	return d

func wedding() -> Festival.Act:
	var c: String = now["comm"]
	var tale := Weddings.today(f)
	if tale != null:
		return tale
	var v := f.hall()
	var y := FestActs.sq(v)
	var l: Array = []
	var things: Array = []
	var m := FestActs.m
	match c:
		"melayu":   # bersanding: king and queen for a day; the guests come up one by one to bless them
			things = [[ModelsFest.mesh("pelamin"), 2.0, 2.62, 0.0, y]]
			l = [m.call(1.81, 2.4, 0.0, "sit_bench", _with(_pair(c, 0), {"y": y + 0.12, "own": true})), m.call(2.19, 2.4, 0.0, "sit_bench", _with(_pair(c, 1), {"y": y + 0.12, "own": true})), m.call(2.0, 3.3, FestActs.BACK, "bless", {"y": y, "own": true})]
		"cina":   # tea for the elders, on their knees
			things = [[FestActs.stool(), 1.75, 2.5, 0.0, y], [FestActs.stool(), 2.25, 2.5, 0.0, y], [ModelsStage.decor_mesh("cny", 2.0, 0.4), 1.0, 1.9, 0.0, y]]
			l = [m.call(1.75, 2.5, 0.0, "drink", {"who": "own", "seat": "stool", "y": y, "own": true, "next": [["drink", 5.0], ["laugh", 3.0], ["talk", 4.0]]}), m.call(2.25, 2.5, 0.0, "talk", {"who": "own", "seat": "stool", "y": y, "own": true, "next": [["talk", 5.0], ["drink", 4.0]]}),
				m.call(1.78, 3.05, FestActs.BACK, "carry", _with(_pair(c, 0), {"seat": "kneel", "it": {"both": "offer_tray"}, "y": y})), m.call(2.22, 3.05, FestActs.BACK, "carry", _with(_pair(c, 1), {"seat": "kneel", "it": {"both": "offer_tray"}, "y": y}))]
		"india":   # garlands exchanged under a canopy, a lamp and a kolam before them
			things = [[ModelsStage.mesh("canopy"), 2.0, 2.75, 0.0, y]]
			l = [m.call(1.82, 2.75, FestActs.RIGHT, "garland_give", {"y": y, "fem": 0, "grp": "w"}), m.call(2.18, 2.75, FestActs.LEFT, "garland_give", {"y": y, "fem": 1, "grp": "w"}), m.call(2.0, 2.35, 0.0, "bell", {"who": "@sami", "y": y}), m.call(2.62, 2.7, FestActs.LEFT, "aarti", {"y": y})]
		_:   # the couple sit on gongs before woven cloths
			things = [[ModelsStage.mesh("gong_seat"), 2.0, 2.6, 0.0, y]]
			l = [m.call(1.8, 2.61, 0.0, "sit_bench", {"y": y, "fem": 0, "own": true}), m.call(2.2, 2.61, 0.0, "sit_bench", {"y": y, "fem": 1, "own": true}), m.call(2.75, 2.8, FestActs.LEFT, "bless", {"who": "@bobohizan" if c == "kadazan" else "@lemambang", "y": y}), m.call(1.3, 2.9, FestActs.RIGHT, "sumazau" if c == "kadazan" else "ngajat", {"y": y})]
	var music: Array = {"melayu": ["rebana_sit", "flute", "rebana_sit"], "cina": ["erhu", "flute"], "india": ["drum_stand", "flute"], "kadazan": ["gong_beat", "drum_stand"], "iban": ["gong_beat", "drum_stand"]}[c]
	l.append_array(FestActs.band(v, music, "own", [c]))
	for k in 6:   # the guests in front, from every community
		l.append(m.call(1.15 + (k % 3) * 0.85, 3.5 + (k / 3) * 0.42, FestActs.BACK, "watch", {"who": ["guest", "own"][k % 2], "own": true, "y": y if k < 3 else 0.0, "next": [["watch", 6.0], ["clap", 4.0], ["talk", 4.0], ["cheer", 3.0]]}))
	l.append_array(FestActs.onlookers(v, 6, "any", 3))
	return FestActs.scene(f, v, [c], l, things)

static func _with(a: Dictionary, b: Dictionary) -> Dictionary:
	var d := a.duplicate()
	d.merge(b, true)
	return d

# ---------- the child ----------

func cradle() -> Festival.Act:
	var c: String = now["comm"]
	var tale := FirstDays.today(f)
	if tale != null:
		return tale
	var ys := f.yards([c])
	if ys.is_empty():
		return null
	var v := ys[g.day % ys.size()]
	var x := v.w * 0.5
	var z := v.d + 0.5
	return FestActs.scene(f, v, [c], [FestActs.m(x, z, 0.0, "cradle", {"fem": 1, "own": true}), FestActs.m(x - 0.6, z + 0.35, 0.9, "carry", {"who": "guest", "it": {"both": "offer_tray"}}), FestActs.m(x + 0.6, z + 0.35, -0.9, "carry", {"who": "any", "it": {"both": "offer_tray"}}),
		FestActs.m(x + 0.5, z - 0.1, -0.6, "laugh", {"fem": 0, "own": true, "next": [["laugh", 4.0], ["talk", 5.0], ["watch", 4.0]]}), FestActs.m(x - 0.25, z + 0.75, FestActs.BACK, "watch", {"who": "kid", "own": true}), FestActs.m(x + 0.25, z + 0.8, FestActs.BACK, "watch", {"who": "kid", "own": true})])

# ---------- the last journey ----------

## Where a community lays its dead: [venue, spot of the new grave, its turn, door to walk to].
func _ground(c: String) -> Array:
	var v := ground(c)
	if v != null:   # inside its burial ground, at the next of the ground's places
		var p: Array = Pusara.PLACES[v.b.id][_next_place(c, v)]
		return [v, v.at(p[0], p[1]), v.rot, g.door(v.b)]
	if c == "india":
		var bk := f.bank(f.gate_of("kuil"))
		return [null, bk[0], atan2((bk[1] as Vector2).x, (bk[1] as Vector2).y), bk[0]]
	var e := edge(f.gate_of(Festival.FAITH[c]))
	return [null, e, 0.0, e]

## The burial ground of a community as a place (null: it has none).
func ground(c: String) -> Festival.Venue:
	var b := g.find(D.GRAVE_OF[c])
	return f.of(b) if b != null else null

## At which of the places of the ground `v` this grave lies (-1: at none).
func place_of(e: Array, v: Festival.Venue) -> int:
	var pl: Array = Pusara.PLACES[v.b.id]
	for k in pl.size():
		if v.at(pl[k][0], pl[k][1]).distance_to(Vector2(e[1], e[2])) < 0.15:
			return k
	return -1

## The next place in the ground: the first that is free; when all are taken, that of the oldest grave there.
func _next_place(c: String, v: Festival.Venue) -> int:
	var used := {}
	var oldest := -1
	for e: Array in graves:
		var k := place_of(e, v) if e[0] == c else -1
		if k >= 0:
			used[k] = true
			if oldest < 0:
				oldest = k
	for k in Pusara.order(v.b.id, Pusara.turn_of(v.rot), _read(v.b)):
		if not used.has(k):
			return k
	return maxi(oldest, 0)

## The ground that the graves lying in the plot of `v` take, in its own frame (all but the grave `but`).
func in_ground(v: Festival.Venue, but: Array = []) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for e: Array in graves:
		if not but.is_empty() and is_same(e, but):
			continue
		var l := f._local(v, Vector2(e[1], e[2]))
		if Rect2(0, 0, 3, 3).has_point(l):
			out.append(Pusara.grave_rect(v.b.id, l).grow(0.03))
	return out

## The graves of a community belong inside its burial ground: those that lie in it go along when it is moved or
## turned, and those that lie beside it (an older save: the row along the fence) or anywhere on its plot are moved
## to the ground's places, the oldest first; if there are more than places, the oldest are let go. Graves far off
## (the edge of the forest, the water, from before the ground was built) stay where they are. True if any moved.
func settle() -> bool:
	if f == null or g == null:
		return false
	var changed := false
	for c: String in D.GRAVE_OF:
		var v := ground(c)
		if v == null:
			continue
		var old: Festival.Venue = null
		var was: Array = _was.get(c, [])
		if not was.is_empty() and (not (was[0] as Vector2).is_equal_approx(v.o) or not is_equal_approx(float(was[1]), v.rot)):
			old = Festival.Venue.new()
			old.o = was[0]
			old.rot = was[1]
			old.w = v.w
			old.d = v.d
		_was[c] = [v.o, v.rot]
		var used := {}
		var loose: Array = []
		for e: Array in graves:
			if e[0] != c:
				continue
			if old != null:
				var lo := f._local(old, Vector2(e[1], e[2]))
				if Rect2(0, 0, 3, 3).has_point(lo):
					var to := v.at(lo.x, lo.y)
					e[1] = to.x
					e[2] = to.y
					e[3] = v.rot
					changed = true
			var k := place_of(e, v)
			if k >= 0 and not used.has(k):
				used[k] = true
			elif Rect2(-1.3, -1.3, 5.6, 5.6).has_point(f._local(v, Vector2(e[1], e[2]))):
				loose.append(e)
		var pl: Array = Pusara.PLACES[v.b.id]
		while loose.size() > pl.size() - used.size():
			graves.erase(loose.pop_front())
			changed = true
		for e: Array in loose:
			for k in pl.size():
				if not used.has(k):
					used[k] = true
					var to := v.at(pl[k][0], pl[k][1])
					e[1] = to.x
					e[2] = to.y
					e[3] = v.rot
					changed = true
					break
	return changed

## Of the graves outside the burial grounds only the newest are kept.
func _cap() -> void:
	var loose: Array = []
	for e: Array in graves:
		var v := ground(str(e[0]))
		if v == null or place_of(e, v) < 0:
			loose.append(e)
	while loose.size() > MAX_GRAVES:
		graves.erase(loose.pop_front())

## A place of remembrance on the bank of the river or the sea (the Indian rite when there is no cremation ground).
func _by_water(p: Vector2) -> bool:
	for dj in range(-2, 3):
		for di in range(-2, 3):
			if g.terrain.tile(floori(p.x) + di, floori(p.y) + dj) == Terrain.WATER:
				return true
	return false

func _taken(p: Vector2) -> bool:
	for e: Array in graves:
		if Vector2(e[1], e[2]).distance_to(p) < 0.4:
			return true
	return false

## Open ground at the edge of the forest nearest to a point, with room for the family in front.
func edge(near: Vector2) -> Vector2:
	var best := near
	var bs := 1e9
	for j in range(3, Terrain.N - 3):
		for i in range(3, Terrain.N - 3):
			var p := Vector2(i + 0.5, j + 0.5)
			var s := p.distance_to(near)
			if s >= bs or not f.free_at(p) or _taken(p):
				continue
			if g.terrain.tile(i, j - 1) != Terrain.JUNGLE and g.terrain.tile(i - 1, j) != Terrain.JUNGLE:
				continue
			if not (f.free_at(p + Vector2(0, 1)) and f.free_at(p + Vector2(1, 1)) and f.free_at(p + Vector2(-1, 1))):
				continue
			bs = s
			best = p
	return best

const SCATTER := {"cina": "joss", "india": "bunga"}   # what the one who walks ahead scatters on the road (Strew.KINDS)
const LITTER := {"melayu": "bier", "cina": "litter_0", "india": "litter_1", "kadazan": "litter_2", "iban": "litter_2"}
const CLERGY := {"melayu": "@imam", "cina": "@tokong_sami", "india": "@sami", "kadazan": "@bobohizan", "iban": "@lemambang"}

func last_walk() -> Festival.Act:
	var c: String = now["comm"]
	var b := _bride()
	var from := g.door(b) if b != null else f.hall_gate()
	var to: Array = _ground(c)
	var r := FestActs.r
	var lead: String = "gong_w" if c in ["cina", "kadazan", "iban"] else "stroll"
	# who walks ahead of the bier: paper money is scattered to buy the road for a Chinese dead, flowers are strewn
	# before a Hindu one, a parasol shades the head of a Malay one; the gong goes before the others
	var rows: Array = []
	var first := 0.0
	if SCATTER.has(c):
		rows.append(r.call(0.0, 0.0, "strew_w", "strew", {"fem": 0, "own": true}))
		first = 0.5
	rows.append(r.call(first, -0.2 if first > 0.0 else 0.0, "stroll", "doa", {"who": CLERGY[c]}))
	if c == "melayu":
		rows.append(r.call(0.52, 0.0, "procession", "idle", {"fem": 0, "it": {"r": "payung_kubur"}}))
	rows.append_array([r.call(0.95, -0.288, "bier_lead", "", {"fem": 0, "it": {"prop": LITTER[c]}}), r.call(0.95, 0.288, "bier_carry_l", "", {"fem": 0}), r.call(2.07, -0.288, "bier_carry", "", {"fem": 0}), r.call(2.07, 0.288, "bier_carry_l", "", {"fem": 0}),
		r.call(2.6, 0.0, "mourn_w", "mourn", {"fem": 1}), r.call(3.0, 0.27, "mourn_w", "mourn"), r.call(3.02, -0.27, "mourn_w", "mourn")])   # (a hat's width and more between any two)
	if lead == "gong_w":
		rows.append(r.call(0.42, 0.25, "gong_mourn_w", "gong_mourn"))
	for k in 6:
		rows.append(r.call(3.52 + (k / 2) * 0.52, -0.26 + (k % 2) * 0.52, "stroll", "idle", {"who": ["own", "guest"][k % 2]}))
	# to the gate of the burial ground and in through it, up its path (where the gate is free to come in by)
	var gv: Festival.Venue = to[0]
	if gv != null and not f._walk_grid().is_point_solid(Vector2i(floori(gv.at(1.5, 1.5).x), floori(gv.at(1.5, 1.5).y))):
		f._venue.erase("grid")   # (the ground was built today: the way there goes round it, not across)
	var a := FestActs.march(f, [from, to[3]], [c], rows, 0.26)
	if gv != null and (to[3] as Vector2).distance_to(gv.at(1.5, 3.45)) < 0.2:
		var line := a.line.duplicate()
		line.append_array([gv.at(1.5, 3.0), gv.at(1.5, 2.6), gv.at(1.5, float(Pusara.HEAD[gv.b.id]))])
		a.setup_line(line)
	a.stay = 5.0
	a.until = 0.15
	if SCATTER.has(c):   # (the Chinese ground lies on a slope: whoever walks up its path walks on it)
		a.tick_cb = func(x: Festival.Act, dt: float) -> void:
			f.strew.lead(x, dt, SCATTER[c])
			if gv != null:
				_climb(x, gv)
	return a

## How high the ground is at this place of the map, where it is a burial ground on a slope (else 0).
func slope(p: Vector2) -> float:
	var b: Game.Bld = g.occ.get(Vector2i(floori(p.x), floori(p.y)))
	return Pusara.lift(b.id, f._local(f.of(b), p)) if b != null and b.id == "kubur_cina" else 0.0

## Whoever walks in a burial ground that lies on a slope walks on the slope.
func _climb(a: Festival.Act, v: Festival.Venue) -> void:
	if v.b == null or v.b.id != "kubur_cina":
		return
	for p in a.parts:
		if p.mode == Festival.MARCH:
			p.lift = Pusara.lift(v.b.id, f._local(v, p.u.pos))
		elif p.mode == Festival.GO:
			p.u.lift = Pusara.lift(v.b.id, f._local(v, p.u.pos))

func rite() -> Festival.Act:
	var c: String = now["comm"]
	settle()
	var to: Array = _ground(c)
	var at: Vector2 = to[1]
	var turn: float = to[2]
	var dug: Array = []
	for e: Array in graves:   # the game was closed during the burial and opened again: it is the same grave
		if e[0] == c and int(e[4]) == g.day:
			dug = e
			at = Vector2(e[1], e[2])
			turn = float(e[3])
	var gv: Festival.Venue = to[0]   # the burial ground, if the grave lies in it
	if gv != null and not dug.is_empty() and place_of(dug, gv) < 0:
		gv = null
	if dug.is_empty():
		if gv != null:   # every place is taken: the oldest grave gives up its own
			for e: Array in graves.duplicate():
				if Vector2(e[1], e[2]).distance_to(at) < 0.15:
					graves.erase(e)
		graves.append([c, at.x, at.y, turn, g.day])
	_cap()
	_stones()
	if gv != null:
		return _rite_in(c, gv, dug if not dug.is_empty() else graves[-1], dug.is_empty())
	var v := Festival.Venue.new()   # a frame of 3 x 3 whose centre is the new grave
	v.w = 3.0
	v.d = 3.0
	v.o = at - Vector2(1.5, 1.5)
	v.rot = turn
	var m := FestActs.m
	var l: Array = []
	var things: Array = []
	var cb := Callable()
	var kind := ""   # what is scattered here, by whoever wears "strew"
	var water := c == "india" and _by_water(at)
	# Everybody stands on the side of the grave away from the camera and looks towards it, so that the grave itself
	# is seen (CamRig.DIR: the view always comes from the same corner). Places, from the middle of the grave, in its
	# own frame: "A" at its long side and "B" at its far end are the two men who dig, lower and fill (Burial), "kin"
	# lets earth fall, "cl" leads the prayers, "f1" and "f2" are of the family; the others stand behind them.
	var cam := f._local(v, at + Vector2(CamRig.DIR.x, CamRig.DIR.z)) - Vector2(1.5, 1.5)
	var side := Vector2(1.0 if cam.x >= 0.0 else -1.0, 1.0 if cam.y >= 0.0 else -1.0)
	var spots := {"A": Vector2(-0.45, 0.0), "B": Vector2(0.3, 0.6), "kin": Vector2(-0.38, 0.78), "cl": Vector2(-0.04, 1.1), "f1": Vector2(0.48, 1.06), "f2": Vector2(-0.52, 1.22)}
	var roles: Array = []
	# beyond the far end of the grave if there is room (0), else beyond its far side (1); only where forest or walls
	# leave neither do they stand at the near end, to one side of it (2)
	var way := 2
	for k in [1, 0]:
		var room := 0
		for q0: Vector2 in spots.values():
			room += int(f.free_at(v.at(1.5 + _burial_spot(q0, side, k).x, 1.5 + _burial_spot(q0, side, k).y)))
		if room >= 5:
			way = k
	var put := func(slot: String, anim: String, more := {}) -> Dictionary:
		var q := _burial_spot(spots[slot], side, way)
		if way != 1 and not f.free_at(v.at(1.5 + q.x, 1.5 + q.y)):   # the wall of the graveyard: closer in
			q.x = signf(q.x) * minf(absf(q.x), 0.45)
		if slot in ["A", "B", "kin"]:
			roles.append([1.5 + q.x, 1.5 + q.y, "L" if slot == "A" else "R" if slot == "B" else "kin"])
		return m.call(1.5 + q.x, 1.5 + q.y, atan2(-q.x, -q.y), anim, more)
	# at the water they stand along the bank to one side, so that the camera sees where the ashes are given to it
	var wx := func(x: float, z: float) -> float:
		var nx := 1.5 - side.x * (0.4 + (x - 0.55) * 0.6)
		return nx if f.free_at(v.at(nx, z)) else x
	var wet := 0.8   # how far in front of the place the water begins
	if water:
		kind = "bunga"
		for k in range(3, 30):
			var p := v.at(1.5, 1.5 + k * 0.1)
			if g.terrain.water_dist(p.x, p.y) < -0.08:
				wet = k * 0.1
				break
		var gx := 1.75   # the one who gives the ashes to the water: at its edge, wherever there is room to stand
		var gz := 1.6
		for q: Vector2 in [Vector2(-0.42 * side.x, 0.3), Vector2(0.42 * side.x, 0.3), Vector2(-0.42 * side.x, 0.55), Vector2(0.42 * side.x, 0.55), Vector2(0.0, 0.5), Vector2(-0.8 * side.x, 0.3)]:
			if f.free_at(v.at(1.5 + q.x, 1.5 + wet - q.y)) and g.terrain.water_dist(v.at(1.5 + q.x, 1.5 + wet - q.y).x, v.at(1.5 + q.x, 1.5 + wet - q.y).y) > 0.05:
				gx = 1.5 + q.x
				gz = 1.5 + wet - q.y
				break
		var by: float = wx.call(1.2, 1.55)   # whoever says the prayers
		l = [m.call(by, minf(1.55, gz - 0.42) if absf(by - gx) < 0.42 else 1.55, 0.0, "doa", {"who": "@sami", "own": true}), m.call(gx, gz, atan2(1.5 - gx, 1.5 + wet - gz), "strew", {"own": true}), m.call(wx.call(2.1, 1.35), 1.35, 0.0, "mourn", {"own": true, "fem": 1}), m.call(wx.call(0.5, 1.3), 1.3, 0.0, "doa", {"own": true})]
		for k in range(2, 4):   # (the bank may leave little room to the side: whoever has none beside the others stands a step behind)
			for n in 8:
				var e: Dictionary = l[k]
				if not l.slice(0, k).any(func(o: Dictionary) -> bool: return Vector2(o["x"] - e["x"], o["z"] - e["z"]).length() < 0.42):
					break
				e["z"] -= 0.1
		roles = [[gx, gz, "give"]]
		var lamps: Array = []
		for k in 5:
			lamps.append([ModelsStage.mesh("leaf_lamp"), 1.0 + k * 0.28, 2.3, 0.0, 0.0])
		things = lamps
		cb = func(a: Festival.Act, _dt: float) -> void:
			for k in mini(5, a.props.size()):
				var p := v.at(0.7 + k * 0.38 + sin(a.t * 0.2 + k) * 0.15, 2.35 + minf(1.9, a.t * 0.03) + 0.2 * sin(k * 2.0))
				a.props[k].position = Vector3(p.x, Terrain.WATER_Y + 0.02 + sin(a.t * 1.6 + k) * 0.006, p.y)
	else:
		match c:
			"melayu":   # the talkin read; water poured along the grave from a kendi, and petals scattered on it
				kind = "petals"
				l = [put.call("cl", "doa", {"who": "@imam"}), put.call("A", "grave_tend", {"own": true, "fem": 0}), put.call("B", "grave_pray", {"off": 1.5, "fem": 0}), put.call("kin", "doa", {"own": true, "fem": 0}),
					put.call("f1", "strew", {"own": true, "fem": 1}), put.call("f2", "doa", {"own": true, "fem": 1})]
			"cina":   # red candles and joss sticks lit at the foot of the grave, tea and oranges, paper money burnt and scattered
				kind = "joss"
				things = [[ModelsFest.mesh("offer_qingming"), 1.5, 1.98, 0.0], [ModelsRite.mesh("candles"), 1.5, 1.74, 0.0]]
				l = [put.call("cl", "doa", {"who": "@tokong_sami", "own": true}), put.call("A", "mourn", {"fem": 0}), put.call("B", "strew", {"own": true, "fem": 0}), put.call("kin", "bow_low", {"own": true}),
					put.call("f1", "incense"), put.call("f2", "paper_burn")]
			"india":   # at the cremation ground: a lamp is lit in its niche, flowers and rice laid before it
				kind = "bunga"
				things = [[ModelsStage.mesh("leaf_lamp"), 1.3, 1.9, 0.0, 0.0], [ModelsStage.mesh("leaf_lamp"), 1.7, 1.9, 0.0, 0.0], [ModelsRite.mesh("offer_india"), 1.5, 1.68, 0.0, 0.0]]
				l = [put.call("cl", "doa", {"who": "@sami", "own": true}), put.call("A", "doa", {"fem": 0}), put.call("B", "doa", {"fem": 0}), put.call("kin", "offer", {"own": true}),
					put.call("f1", "strew", {"own": true, "fem": 1}), put.call("f2", "mourn", {"own": true, "fem": 1})]
			_:   # Kadazan and Iban: the chant and the slow gong; food and rice wine, or what the dead is given to take along, laid down
				things = [[ModelsRite.mesh("offer_kadazan" if c == "kadazan" else "baya"), 1.5, 1.86, 0.0, 0.0]]
				l = [put.call("cl", "chant", {"who": CLERGY[c]}), put.call("A", "doa", {"fem": 0}), put.call("B", "doa", {"fem": 0}), put.call("kin", "doa", {"own": true}),
					put.call("f1", "gong_mourn", {"fem": 0}), put.call("f2", "mourn", {"own": true, "fem": 1})]
	for k in 7:
		var x := 0.55 + (k % 4) * (0.8 if water else 0.6) + (0.3 if k > 3 else 0.0)   # (a hat's width between any two: at the water wx draws them together)
		var z := 0.78 - (k / 4) * 0.48
		var turn_k := 0.0
		if water:
			x = wx.call(x, z)
		else:   # two rows behind the family
			var q := _burial_spot(Vector2(-0.75 + (k % 4) * 0.5 + (0.25 if k > 3 else 0.0), 1.68 + (k / 4) * 0.46), side, way)
			x = 1.5 + q.x
			z = 1.5 + q.y
			turn_k = atan2(-q.x, -q.y)
		if f.free_at(v.at(x, z)):
			l.append(m.call(x, z, turn_k, "mourn" if k % 3 == 0 else "idle", {"who": ["own", "guest"][k % 2], "own": true}))
	var a := FestActs.scene(f, v, [c], l, things)
	a.mid = Vector3(at.x, 0, at.y)
	if water:   # (the view takes in the water's edge)
		a.mid = Vector3(v.at(1.5, 1.5 + wet * 0.6).x, 0, v.at(1.5, 1.5 + wet * 0.6).y)
	# seen once: the first time the rite of this grave begins. A game opened again in the middle finds the grave closed.
	var bur: Burial = Burial.begin(self, a, graves[-1], water, roles, side, wet) if dug.is_empty() else null
	if bur != null:
		burial = bur
		_show()
	a.tick_cb = func(x: Festival.Act, dt: float) -> void:
		_lay_by(x)
		if bur != null:
			bur.tick(dt)
		if kind != "" and (bur == null or bur.over()):   # nothing is scattered before the grave is closed
			f.strew.lead(x, dt, kind, at)
		if cb.is_valid():
			cb.call(x, dt)
	if c == "cina":
		_candle_light(a, v.at(1.5, 1.74))
	return a

## Nobody stands at a grave with a spear or a tool from work in the hand (the old keep their walking stick).
func _lay_by(a: Festival.Act) -> void:
	for p in a.parts:
		if p.anim == "idle" and p.items.is_empty() and not p.dressed and is_instance_valid(p.u.node):
			var r: Anim.Rig = p.u.node.get_meta(&"rig")
			if r.own != "" and r.stick == "":
				p.items = {"r": "none"}

## The model of a burial ground as people can stand in it (Solid). It is read a little at a time; here a little more
## at once, since everybody is about to be given a place. If it is still not read, the places are found without it.
func _read(b: Game.Bld) -> Solid.Grid:
	var grid := Solid.of(b)
	for k in 40:
		if grid.ready:
			break
		Solid.work(2.0)
	return grid

## The rite at a grave inside the burial ground: the same people and the same things as on open ground, standing
## among the graves where there is room (Pusara.plan), on the side of the grave away from the camera. They come in
## by the gate (Pusara.send); whoever finds no room inside stands at the gate and along the fence, looking in.
func _rite_in(c: String, v: Festival.Venue, e: Array, fresh: bool) -> Festival.Act:
	var id := v.b.id
	var at := Vector2(e[1], e[2])
	var o := f._local(v, at)   # the grave in the ground's own frame
	var up := Pusara.lift(id, o)
	var kind := ""             # what is scattered here, by whoever wears "strew"
	var cast := {}             # place -> [what they do, who]
	var set_down: Array = []   # [mesh, to the side, to the front] from the middle of the grave
	match c:
		"melayu":   # the talkin read; water poured along the grave from a kendi, and petals scattered on it
			kind = "petals"
			cast = {"cl": ["doa", {"who": "@imam"}], "A": ["grave_tend", {"own": true, "fem": 0}], "B": ["grave_pray", {"off": 1.5, "fem": 0}], "kin": ["doa", {"own": true, "fem": 0}],
				"f1": ["strew", {"own": true, "fem": 1}], "f2": ["doa", {"own": true, "fem": 1}]}
		"cina":   # red candles and joss sticks lit at the foot of the grave, tea and oranges, paper money burnt and scattered
			kind = "joss"
			set_down = [[ModelsFest.mesh("offer_qingming"), 0.0, 0.48], [ModelsRite.mesh("candles"), 0.0, 0.26]]
			cast = {"cl": ["doa", {"who": "@tokong_sami", "own": true}], "A": ["mourn", {"fem": 0}], "B": ["strew", {"own": true, "fem": 0}], "kin": ["bow_low", {"own": true}],
				"f1": ["incense", {}], "f2": ["paper_burn", {}]}
		"india":   # at the cremation ground: a lamp is lit in its niche, flowers and rice laid before it
			kind = "bunga"
			set_down = [[ModelsStage.mesh("leaf_lamp"), -0.2, 0.3], [ModelsStage.mesh("leaf_lamp"), 0.2, 0.3], [ModelsRite.mesh("offer_india"), 0.0, 0.2]]
			cast = {"cl": ["doa", {"who": "@sami", "own": true}], "A": ["doa", {"fem": 0}], "B": ["doa", {"fem": 0}], "kin": ["offer", {"own": true}],
				"f1": ["strew", {"own": true, "fem": 1}], "f2": ["mourn", {"own": true, "fem": 1}]}
		_:   # Kadazan and Iban: the chant and the slow gong; food and rice wine, or what the dead is given to take along, laid down
			set_down = [[ModelsRite.mesh("offer_kadazan" if c == "kadazan" else "baya"), 0.0, 0.42]]
			cast = {"cl": ["chant", {"who": CLERGY[c]}], "A": ["doa", {"fem": 0}], "B": ["doa", {"fem": 0}], "kin": ["doa", {"own": true}],
				"f1": ["gong_mourn", {"fem": 0}], "f2": ["mourn", {"own": true, "fem": 1}]}
	var things: Array = []
	var laid: Array = []
	for t: Array in set_down:
		var q := o + Vector2(t[1], t[2])
		laid.append(q)
		things.append([t[0], q.x, q.y, 0.0, Pusara.lift(id, q)])
	var pl := Pusara.plan(id, v.b.lvl, Pusara.turn_of(v.rot), o, in_ground(v, e), laid, 7, func(q: Vector2) -> bool: return f.free_at(v.at(q.x, q.y)), Burial.PIT.get(c, Vector2.ONE), _read(v.b))
	var m := FestActs.m
	var l: Array = []
	var roles: Array = []
	for slot: String in ["cl", "A", "B", "kin", "f1", "f2"]:
		var p: Vector2 = pl[slot]
		var more: Dictionary = (cast[slot][1] as Dictionary).duplicate()
		more["y"] = Pusara.lift(id, p)
		l.append(m.call(p.x, p.y, atan2(o.x - p.x, o.y - p.y), cast[slot][0], more))
		if slot in Pusara.CLOSE:
			roles.append([p.x, p.y, "L" if slot == "A" else "R" if slot == "B" else "kin"])
	var back: Array = pl["rows"]
	for k in back.size():
		var p: Vector2 = back[k]
		l.append(m.call(p.x, p.y, atan2(o.x - p.x, o.y - p.y), "mourn" if k % 3 == 0 else "idle", {"who": ["own", "guest"][k % 2], "own": true, "y": Pusara.lift(id, p)}))
	var a := FestActs.scene(f, v, [c], l, things)
	a.mid = Vector3(at.x, 0, at.y)
	# seen once: the first time the rite of this grave begins. A game opened again in the middle finds the grave closed.
	var bur: Burial = Burial.begin(self, a, e, false, roles, pl["side"], 0.8) if fresh else null
	if bur != null:
		bur.rest = pl["rest"]
		bur.across = pl["across"]
		bur.rest_up = pl["rest_up"]
		bur.heap_k = pl["heap_k"]
		bur.heap = pl["heap"]
		bur.lift = up
		bur.bed = Pusara.BED.get(id, 0.0)
		burial = bur
		_show()
	a.tick_cb = func(x: Festival.Act, dt: float) -> void:
		_lay_by(x)
		if bur != null:
			bur.tick(dt)
		if kind != "" and (bur == null or bur.over()):   # nothing is scattered before the grave is closed
			f.strew.lead(x, dt, kind, Vector2(e[1], e[2]), up + 0.03 if up > 0.0 else 0.0)
		_climb(x, v)
	if c == "cina":
		_candle_light(a, v.at(o.x, o.y + 0.26), up)
	return a

## A place at a burial, given as (to the side, away from the camera), in the frame of the grave. `side`: where the
## camera is. way 0: away along the grave, 1: away across it, 2: at the end the camera is at, to one side of it.
static func _burial_spot(q: Vector2, side: Vector2, way: int) -> Vector2:
	match way:
		0: return Vector2(q.x * side.x, -q.y * side.y)
		1: return Vector2(-q.y * side.x, q.x * side.y)
	return Vector2((q.x - 0.75 if q.y > 0.0 else q.x) * side.x, q.y * side.y)   # (to one side, out of the line of sight)

## The small light of candles before a grave.
func _candle_light(a: Festival.Act, at: Vector2, up := 0.0) -> void:
	if Prefs.low:
		return
	var lamp := OmniLight3D.new()
	lamp.shadow_enabled = false
	lamp.omni_attenuation = 0.8
	lamp.light_color = Color(1.0, 0.72, 0.4)
	lamp.light_energy = 0.9
	lamp.omni_range = 1.5
	lamp.position = Vector3(at.x, g.terrain.walk_y(at.x, at.y) + 0.22 + up, at.y)
	f.add_child(lamp)
	a.props.append(lamp)

func _stones() -> void:
	for n in _nodes:
		if is_instance_valid(n):
			n.queue_free()
	_nodes.clear()
	if f == null or g == null:
		return
	for e: Array in graves:
		var k := ["melayu", "cina", "india", "kadazan", "iban"].find(e[0])
		_nodes.append(f.prop(null, ModelsStage.mesh("grave:%d" % k), Vector2(e[1], e[2]), e[3], _up(e)))

## How high a grave lies above the land: on the slope of its burial ground.
func _up(e: Array) -> float:
	var v := ground(str(e[0]))
	return Pusara.lift(v.b.id, f._local(v, Vector2(e[1], e[2]))) if v != null else 0.0

## Family at the newer graves of a community (at Raya, at Qingming, on the eve of the other feasts and on the
## anniversaries), each in the way of its people. null if there are none.
func visitors(c: String, held: Array = []) -> Festival.Act:
	settle()
	for k in range(graves.size() - 1, -1, -1):
		var e: Array = graves[k]
		if e[0] != c:
			continue
		var gv := ground(c)
		if gv != null and place_of(e, gv) >= 0:
			return _visit_in(c, gv, e, held)
		var v := Festival.Venue.new()
		v.w = 3.0
		v.d = 3.0
		var at := Vector2(e[1], e[2])
		v.o = at - Vector2(1.5, 1.5)
		v.rot = e[3]
		var back := FestActs.BACK
		var water := c == "india" and _by_water(at)
		var z := 2.05 if not water else 0.95
		if water:
			back = 0.0
		var m := FestActs.m
		var l: Array = []
		var things: Array = []
		var kind := ""
		match c:
			"melayu":   # the grave tidied, water poured along it, petals scattered, a prayer
				kind = "petals"
				l = [m.call(1.45, z, back, "grave_tend", {"own": true}), m.call(1.95, z, back, "grave_pray", {"own": true}), m.call(1.0, z + 0.1, back, "doa", {"who": "kid", "own": true}), m.call(1.92, 1.5, FestActs.LEFT, "strew", {"own": true, "fem": 1})]
			"cina":   # candles and joss sticks lit, paper money burnt, coloured paper laid on the mound
				kind = "tomb"
				things = [[ModelsRite.mesh("candles"), 1.5, 1.76, 0.0]]
				l = [m.call(1.45, z + 0.05, back, "grave_pray", {"own": true}), m.call(2.15, z + 0.2, back, "paper_burn", {"own": true}), m.call(0.95, z + 0.15, back, "bow_low", {"who": "kid", "own": true}), m.call(1.92, 1.45, FestActs.LEFT, "strew", {"own": true, "fem": 1})]
			"india":   # a lamp lit, rice and flowers on a leaf, flowers scattered
				kind = "bunga"
				if not water:
					things = [[ModelsRite.mesh("offer_india"), 1.5, 1.74, 0.0, 0.0]]
				l = [m.call(1.45, z, back, "doa", {"own": true}), m.call(1.98, z - 0.05, back, "strew", {"own": true, "fem": 1}), m.call(1.0, z + 0.1, back, "doa", {"who": "kid", "own": true})]
			"kadazan":   # rice and a little jar of rice wine set down for the one who is gone
				things = [[ModelsRite.mesh("offer_kadazan"), 1.5, 1.8, 0.0, 0.0]]
				l = [m.call(1.3, z + 0.15, back, "grave_tend", {"own": true}), m.call(1.95, z + 0.1, back, "doa", {"own": true}), m.call(0.85, z + 0.2, back, "doa", {"who": "kid", "own": true})]
			_:   # Iban: the plates of an offering laid out before the grave
				l = [m.call(1.5, z + 0.2, back, "miring", {"own": true}), m.call(2.05, z + 0.1, back, "doa", {"own": true}), m.call(0.95, z + 0.15, back, "doa", {"who": "kid", "own": true})]
		var a := FestActs.scene(f, v, [c], l, things)
		a.mid = Vector3(e[1], 0, e[2])
		if kind != "":
			a.tick_cb = func(x: Festival.Act, dt: float) -> void: f.strew.lead(x, dt, kind, at)
		if c == "cina":
			_candle_light(a, v.at(1.5, 1.76))
		return a
	return null

## A visit to a grave inside the burial ground: the family comes in by the gate and stands by the grave, on the side
## away from the camera. `held`: places in the ground where somebody of another scene stands already.
func _visit_in(c: String, v: Festival.Venue, e: Array, held: Array) -> Festival.Act:
	var id := v.b.id
	var at := Vector2(e[1], e[2])
	var o := f._local(v, at)
	var up := Pusara.lift(id, o)
	var kind := ""
	var cast: Array = []       # [what they do, who], the nearest to the grave first
	var set_down: Array = []
	match c:
		"melayu":   # the grave tidied, water poured along it, petals scattered, a prayer
			kind = "petals"
			cast = [["grave_tend", {"own": true}], ["grave_pray", {"own": true}], ["doa", {"who": "kid", "own": true}], ["strew", {"own": true, "fem": 1}]]
		"cina":   # candles and joss sticks lit, paper money burnt, coloured paper laid on the mound
			kind = "tomb"
			set_down = [[ModelsRite.mesh("candles"), 0.0, 0.26]]
			cast = [["grave_pray", {"own": true}], ["paper_burn", {"own": true}], ["bow_low", {"who": "kid", "own": true}], ["strew", {"own": true, "fem": 1}]]
		"india":   # a lamp lit, rice and flowers on a leaf, flowers scattered
			kind = "bunga"
			set_down = [[ModelsRite.mesh("offer_india"), 0.0, 0.24]]
			cast = [["doa", {"own": true}], ["strew", {"own": true, "fem": 1}], ["doa", {"who": "kid", "own": true}]]
		"kadazan":   # rice and a little jar of rice wine set down for the one who is gone
			set_down = [[ModelsRite.mesh("offer_kadazan"), 0.0, 0.42]]
			cast = [["grave_tend", {"own": true}], ["doa", {"own": true}], ["doa", {"who": "kid", "own": true}]]
		_:   # Iban: the plates of an offering laid out before the grave
			cast = [["miring", {"own": true}], ["doa", {"own": true}], ["doa", {"who": "kid", "own": true}]]
	var things: Array = []
	var laid: Array = []
	for t: Array in set_down:
		var q := o + Vector2(t[1], t[2])
		laid.append(q)
		things.append([t[0], q.x, q.y, 0.0, Pusara.lift(id, q)])
	var at_: Array = Pusara.visit(id, v.b.lvl, Pusara.turn_of(v.rot), o, in_ground(v, e), laid, cast.size(), held, _read(v.b))
	var l: Array = []
	for k in mini(cast.size(), at_.size()):
		var p: Vector2 = at_[k]
		var more: Dictionary = (cast[k][1] as Dictionary).duplicate()
		more["y"] = Pusara.lift(id, p)
		l.append(FestActs.m(p.x, p.y, atan2(o.x - p.x, o.y - p.y), cast[k][0], more))
	var a := FestActs.scene(f, v, [c], l, things)
	a.mid = Vector3(at.x, 0, at.y)
	a.tick_cb = func(x: Festival.Act, dt: float) -> void:
		if kind != "":
			f.strew.lead(x, dt, kind, Vector2(e[1], e[2]), up + 0.03 if up > 0.0 else 0.0)
		_climb(x, v)
	if c == "cina":
		_candle_light(a, v.at(o.x, o.y + 0.26), up)
	return a

## Six days after, and every twelfth day from then on, somebody goes to tidy the grave towards evening.
func _anniversary() -> void:
	for e: Array in graves:
		var n := g.day - int(e[4])
		if n == 6 or (n > 6 and n % 12 == 0):
			var c: String = e[0]
			f._plan.append([0.5, 0.6, func() -> Festival.Act: return Festival.about(visitors(c), "grave"), "main", null, false])
			return
