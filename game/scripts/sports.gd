class_name Sports
extends Node3D
## The sports places of the kampung and what goes on at them when nobody has called a feast: whoever comes of an
## evening to the sports ground (padang), the sepak raga court, the target ground (sasar) or the bathing landing
## (tepian) finds a place to play or a seat to look on from (spots(), see Agents._spots), and those who play are led
## by the games of sport_games.gd for as long as they stay. Also kept here: what Sports Day (sport_day.gd) wants
## remembered - today's placings, the champions of the years before, and who has a garland to their name.

const IDS := ["padang", "sepak_raga", "sasar", "tepian"]
const ROLES := {"padang": ["run", "tug"], "sepak_raga": ["raga"], "sasar": ["bow"], "tepian": ["swim"]}
const LOW_CAP := {"padang": 8, "sepak_raga": 5, "sasar": 4, "tepian": 4}   # guests at once on a phone / with Saver
const KINDS := ["lari", "tali", "raga", "panah", "renang"]

var g: Game
var main: Node
var fields := {}                 # building -> {role: SportGames.Bout}
var ui: SportUI
var _list: Array = []
var _slow := 0.0

# Sports Day
var day := -1                    # the day these placings are of
var res: Array = []              # [kind, team, who won it ("" a whole team), their name as it was]
var pts := [0, 0, 0]
var told := false                # the day's champion has been named
var hist: Array = []             # [day, team, points] of the last few years
var medals := {}                 # Story.who() -> [kind, day]
var join := ""                   # the contest the player has said yes to (not kept)
var asked := {}                  # the contests the player has answered for (not kept)

static func open(game: Game) -> Sports:
	var s := Sports.new()
	s.name = "Sports"
	s.g = game
	game.add_child(s)
	s.ui = SportUI.new(s)
	return s

# ---------- the places ----------

## Where the guests of a sports place go, by level: [x, z, height, facing, seat, what, part in the game].
## "sport": they play (the part says what); "cheer": they look on.
static func spots(id: String, lv: int) -> Array:
	var l: Array = []
	match id:
		"padang":
			for k in 3:
				var m := SportGames.Race.mark(k, 3)
				l.append([(m[0] as Vector2).x, (m[0] as Vector2).y, 0.0, m[1], "", "sport", "run"])
			for k in (4 if lv < 2 else 6):
				var sd := -1.0 if k % 2 == 0 else 1.0
				l.append([ModelsSport.TUG.x + sd * (0.34 + 0.28 * (k / 2)), ModelsSport.TUG.y, 0.0, -PI * 0.5 * sd, "", "sport", "tug"])
			if lv < 2:
				for x: float in [1.6, 2.0, 2.4]:
					l.append([x, 0.2, 0.0, 0.0, "stool", "cheer", ""])
				l.append([1.0, 0.56, 0.0, 0.0, "", "cheer", ""])
				l.append([3.0, 0.56, 0.0, 0.0, "", "cheer", ""])
			else:
				for x: float in [0.9, 1.45, 2.0, 2.55, 3.1]:
					l.append([x, 0.47, 0.04, 0.0, "stool", "cheer", ""])
				for x: float in [1.2, 1.75, 2.3, 2.85]:
					l.append([x, 0.19, 0.17, 0.0, "stool", "cheer", ""])
				l.append([2.86, 2.08, 0.0, 0.5, "", "gasing", ""])
		"sepak_raga":
			var n := 4 if lv < 2 else 5
			for k in n:
				var a := TAU * k / n + 0.6
				l.append([ModelsSport.RAGA.x + sin(a) * ModelsSport.RAGA_R, ModelsSport.RAGA.y + cos(a) * ModelsSport.RAGA_R, 0.0, a + PI, "", "sport", "raga"])
			for x: float in [0.7, 1.0, 1.3]:
				l.append([x, 0.2, 0.0, 0.0, "stool", "cheer", ""])
		"sasar":
			for k in 3:
				l.append([ModelsSport.LINE_X, ModelsSport.LANES[k], 0.0, PI * 0.5, "", "sport", "bow"])
			for x: float in [0.95, 1.3, 1.65]:   # (well back from the butts)
				l.append([x, 0.2, 0.0, 0.3, "", "cheer", ""])
			if lv >= 2:
				l.append([0.18, 1.86, 0.0, 1.2, "", "cheer", ""])
		"tepian":
			for k in 3:
				var m := SportGames.Swim.mark(k, 3)
				l.append([(m[0] as Vector2).x, (m[0] as Vector2).y, ModelsSport.DECK, 0.0, "", "sport", "swim"])
			l.append([0.32, 0.42, 0.0, 0.0, "stool", "cheer", ""])
			l.append([1.5, 0.45, 0.0, 0.0, "", "cheer", ""])
			l.append([0.64, 1.5, ModelsSport.DECK, 0.3, "", "shore", ""])
			l.append([1.36, 1.85, ModelsSport.DECK, -0.3, "", "shore", ""])
	return l

## How much somebody with a free evening would like to go there (see Agents._go_out).
func wish(b: Game.Bld) -> float:
	if b.woe != "" or busy_at(b):
		return 0.0
	if Prefs.low:
		var n := 0
		for u in b.guests:
			n += int(u != null)
		if n >= int(LOW_CAP[b.id]):
			return 0.0
	var w: float = {"padang": 2.8, "sepak_raga": 2.4, "sasar": 2.0, "tepian": 2.4}[b.id]
	return w * (0.25 if g.sky.raining else 1.0)

## Is a contest of Sports Day being held there just now? (The evening's players make room for it.)
func busy_at(b: Game.Bld) -> bool:
	if g.fest == null:
		return false
	for a in g.fest.acts:
		if a is SportDay.Contest and (a as SportDay.Contest).v != null and (a as SportDay.Contest).v.b == b:
			return true
	return false

func _process(dt: float) -> void:
	if main == null and g != null:
		main = g.get_parent()
	if g == null or g.loading or main == null or not main.playing:
		return
	if main.arg("sportpic") != "":   # review pictures (see ReviewSport.picture)
		main.by("review_sport").picture(main)
	dt = minf(dt, 0.25)
	_slow -= dt
	if _slow <= 0.0:
		_slow = 1.0
		_list.clear()
		for b in g.blds:
			if b.id in IDS:
				_list.append(b)
		for b: Game.Bld in fields.keys():
			if not _list.has(b):
				_drop(b)
	for b: Game.Bld in _list:
		_play(b, dt)
	ui.tick(dt)

func _drop(b: Game.Bld) -> void:
	for r: String in fields.get(b, {}):
		(fields[b][r] as SportGames.Bout).drop()
	fields.erase(b)

func _play(b: Game.Bld, dt: float) -> void:
	if not g.blds.has(b) or g.works.is_site(b):
		_drop(b)
		return
	var sp: Array = g.agents._spots(b)
	var by := {}
	for k in mini(b.guests.size(), sp.size()):
		var u: Agents.Unit = b.guests[k]
		if u == null or u.visit != b or u.state != "ev_at" or u.director != null or u.led or u.gone or (sp[k] as Array)[5] != "sport":
			continue
		var r: String = (sp[k] as Array)[6]
		if not by.has(r):
			by[r] = []
		(by[r] as Array).append(u)
	var held := b.woe != "" or busy_at(b)
	var v: Festival.Venue = g.fest.of(b)
	var reach := SportGames.Swim.reach_of(g, v) if b.id == "tepian" and by.has("swim") else 0.0
	for r: String in ROLES[b.id]:
		var now: Array = by.get(r, [])
		var bout: SportGames.Bout = fields.get(b, {}).get(r)
		if now.is_empty() or held or (r == "swim" and reach <= 0.0):
			if bout != null:
				bout.drop()
				(fields[b] as Dictionary).erase(r)
			for u: Agents.Unit in now:   # there is nothing to play just now: they look on
				u.anim = ["idle", "wave", "look_up", "watch"][(u.serial + int(u.at / 4.0)) % 4]
				u.lift = float((sp[u.place] as Array)[2])
			continue
		if bout == null:
			bout = _make(r, v)
			if not fields.has(b):
				fields[b] = {}
			fields[b][r] = bout
		bout.v = v
		if bout is SportGames.Shoot:
			(bout as SportGames.Shoot).lvl = b.lvl
		if bout is SportGames.Swim:
			(bout as SportGames.Swim).reach = minf(reach, 1.5)
		for k in range(bout.who.size() - 1, -1, -1):   # whoever has gone; then the newcomers at the end
			if not now.has(bout.who[k]):
				bout.leave(k)
		for u: Agents.Unit in now:
			if not bout.who.has(u):
				bout.who.append(u)
		bout.step(dt)
		for u: Agents.Unit in now:
			if bout.busy(u):
				u.timer = maxf(u.timer, 1.5)   # (nobody walks off in the middle of a lap or out of the water)

func _make(r: String, v: Festival.Venue) -> SportGames.Bout:
	var bout: SportGames.Bout
	match r:
		"run": bout = SportGames.Race.new()
		"tug": bout = SportGames.Tug.new()
		"raga": bout = SportGames.Raga.new()
		"bow": bout = SportGames.Shoot.new()
		_: bout = SportGames.Swim.new()
	return bout.setup(g, v, self, false)

## Everything put away (a kampung is being read or left).
func clear() -> void:
	for b: Game.Bld in fields.keys():
		_drop(b)
	join = ""
	asked.clear()

# ---------- Sports Day's book ----------

## The team somebody belongs to for the day: 0 red, 1 yellow, 2 blue. Each community is dealt out over the three in
## turn, so that every team has people of every community and none is anybody's own.
func team_of(u: Agents.Unit) -> int:
	if not g.agents.folk.has(u):
		return posmod(u.serial, 3)
	var n := 0
	for o in g.agents.folk:
		if o.comm == u.comm and o.serial < u.serial and not o.gone:
			n += 1
	return posmod(n + D.COMM.find(u.comm), 3)

func begin_day() -> void:
	if day == g.day:
		return
	day = g.day
	res.clear()
	pts = [0, 0, 0]
	told = false
	join = ""
	asked.clear()
	ui._skip.clear()

func has_res(kind: String) -> bool:
	for e: Array in res:
		if e[0] == kind:
			return true
	return false

## A contest is decided: `rank` are the teams, the best first; `best` the one who won it (null: the whole team).
func record(kind: String, rank: Array, best: Agents.Unit) -> void:
	begin_day()
	if has_res(kind) or rank.is_empty():
		return
	for k in mini(rank.size(), 3):
		pts[int(rank[k])] = int(pts[int(rank[k])]) + [3, 2, 1][k]
	var w := Story.who(best) if best != null else ""
	res.append([kind, int(rank[0]), w, g.agents.name_of(best) if best != null else ""])
	if best != null and g.agents.folk.has(best):
		medals[w] = [kind, g.day]
		while medals.size() > 60:
			medals.erase(medals.keys()[0])
	var team := L.t("sp_team_%d" % int(rank[0]))
	g.toast.emit(L.t("sp_won_one", [L.t("sp_" + kind), g.agents.name_of(best), team]) if best != null else L.t("sp_won_team", [L.t("sp_" + kind), team]), 0)

## The team of the day: the most points; level on points, the one that won more contests, then the first of them.
func champion() -> int:
	var top := 0
	for k in 3:
		if int(pts[k]) > int(pts[top]) or (int(pts[k]) == int(pts[top]) and _wins(k) > _wins(top)):
			top = k
	return top

func _wins(team: int) -> int:
	var n := 0
	for e: Array in res:
		n += int(int(e[1]) == team)
	return n

## The prizes are given: the day goes into the kampung's book, once.
func close_day() -> void:
	if told or res.is_empty():
		return
	told = true
	var c := champion()
	hist.append([day, c, int(pts[c])])
	while hist.size() > 8:
		hist.pop_front()
	var first: Array = res[0]
	for e: Array in res:
		if str(e[2]) != "":
			first = e
			break
	if str(first[2]) != "":
		g.story.note("sukan_%d" % c, [first[2]])
	else:
		g.story.note("sukan_t%d" % c)
	g.toast.emit(L.t("sp_champion", [L.t("sp_team_%d" % c)]), 1)

## What somebody's card says of a garland won ("" = none).
func medal(u: Agents.Unit) -> String:
	var e: Array = medals.get(Story.who(u), [])
	return L.t("sp_medal", [L.t("sp_" + str(e[0]))]) if e.size() == 2 and L.T.has("sp_" + str(e[0])) else ""

func save() -> Dictionary:
	return {"day": day, "res": res, "pts": pts, "told": told, "hist": hist, "medals": medals}

## `d` is {} for a kampung saved before there were sports.
func load_from(d: Dictionary) -> void:
	clear()
	day = int(d.get("day", -1))
	res = []
	for e in d.get("res", []):
		if e is Array and (e as Array).size() >= 4:
			res.append([str(e[0]), int(e[1]), str(e[2]), str(e[3])])
	pts = [0, 0, 0]
	var p: Array = d.get("pts", [])
	for k in mini(3, p.size()):
		pts[k] = int(p[k])
	told = bool(d.get("told", false))
	hist = []
	for e in d.get("hist", []):
		if e is Array and (e as Array).size() >= 3:
			hist.append([int(e[0]), int(e[1]), int(e[2])])
	medals = {}
	var md: Dictionary = d.get("medals", {}) if typeof(d.get("medals")) == TYPE_DICTIONARY else {}
	for k: String in md:
		var e: Array = md[k]
		if e.size() == 2:
			medals[k] = [str(e[0]), int(e[1])]
