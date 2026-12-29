class_name SportDay
extends RefCounted
## Sports Day (Hari Sukan), once a year, for the whole kampung. The day as the calendar plays it (Festival, "sukan"):
##   in the morning   everybody gathers before the palace and walks behind pennants and drums, by the great hall,
##                    to the sports ground;
##   through the day  one contest after another, each where its place stands: the foot race and the tug of war
##                    (on the sports ground, or on open ground where there is none), sepak raga, shooting at the
##                    straw targets and swimming - those three only where their places have been built;
##   in the evening   the winners stand on a step before the hall and are given garlands; fireworks.
## Three teams in coloured sashes - red, yellow, blue. Everybody belongs to one for the day (Sports.team_of): each
## community is dealt out over all three, so no team is anybody's own. The contests are the games of sport_games.gd;
## who wins is skill and chance. Whoever the player walks as may take part (SportUI asks), or just look on.

const SLOT := {"lari": [0.1, 0.185], "tali": [0.185, 0.275], "raga": [0.275, 0.355], "panah": [0.355, 0.435], "renang": [0.435, 0.52]}
const PLACE := {"lari": "padang", "tali": "padang", "raga": "sepak_raga", "panah": "sasar", "renang": "tepian"}
const PRIZES := [0.53, 0.645]
const PZ := 2.8                  # where the step stands on the hall's square
const CHEERS := [["watch", 6.0], ["clap", 3.0], ["watch", 5.0], ["cheer", 2.5]]

static func plan(f: Festival, eve: bool) -> Array:
	if eve:
		return []
	var out: Array = [[-0.02, 0.1, func() -> Festival.Act: return opening(f), "main"]]
	for k: String in Sports.KINDS:
		var s: Array = SLOT[k]
		out.append([s[0], s[1], func() -> Festival.Act: return contest(f, k, s[1]), "main"])
	out.append([PRIZES[0], PRIZES[1], func() -> Festival.Act: return prizes(f), "main"])
	for p: Array in out:   # (what the people at every contest talk about: Says)
		var make: Callable = p[2]
		p[2] = func() -> Festival.Act: return Festival.about(make.call(), "sport")
	out.append([0.565, 0.64, func() -> Festival.Act: return FestActs.sky_show(f, "raya"), "fw"])
	return out

## Where a contest is held today (null: not here).
static func venue(f: Festival, kind: String) -> Festival.Venue:
	var b := f.g.find(PLACE[kind])
	if b != null and not f.g.works.is_site(b) and b.woe == "":
		var v := f.of(b)
		return v if kind != "renang" or SportGames.Swim.reach_of(f.g, v) > 0.0 else null
	if kind == "lari" or kind == "tali":
		return f.open_ground(4, 3, f.hall_gate() + Vector2(0.0, 3.0), "sukan")
	return null

## The contests that can be held as the kampung stands.
static func held(f: Festival) -> Array:
	var out: Array = []
	for k: String in Sports.KINDS:
		if venue(f, k) != null:
			out.append(k)
	return out

## Villagers of a team who are free to come, the nearest first.
static func pick(f: Festival, team: int, n: int, near: Vector2, taken: Dictionary) -> Array:
	var st: Sports = f.g.sports
	var l: Array = []
	for u in f.g.agents.folk:
		if not taken.has(u) and f.at_leisure(u) and u.node.visible and st.team_of(u) == team:
			l.append(u)
	l.sort_custom(func(a: Agents.Unit, b: Agents.Unit) -> bool: return a.pos.distance_squared_to(near) < b.pos.distance_squared_to(near))
	l.resize(mini(n, l.size()))
	for u: Agents.Unit in l:
		taken[u] = true
	return l

## Where the i-th of a team stands as a contest begins: [x, z, facing, height].
static func mark_of(kind: String, team: int, i: int, n: int) -> Array:
	match kind:
		"lari":
			var m := SportGames.Race.mark(team, 3)
			return [(m[0] as Vector2).x, (m[0] as Vector2).y, m[1], 0.0]
		"tali":
			if team == 2:
				return [ModelsSport.TUG.x - 0.3 + 0.3 * i, ModelsSport.TUG.y - 0.48, 0.0, 0.0]
			var sd := -1.0 if team == 0 else 1.0
			return [ModelsSport.TUG.x + sd * (0.34 + 0.28 * i), ModelsSport.TUG.y, -PI * 0.5 * sd, 0.0]
		"raga":
			var a := PI + (team * n + i - (3 * n - 1) * 0.5) * 0.42
			return [ModelsSport.RAGA.x + sin(a) * 0.86, ModelsSport.RAGA.y + cos(a) * 0.86, a + PI, 0.0]
		"panah":
			var m := SportGames.Shoot.mark(team)
			return [(m[0] as Vector2).x, (m[0] as Vector2).y, m[1], 0.0]
	var m := SportGames.Swim.mark(team, 3)
	return [(m[0] as Vector2).x, (m[0] as Vector2).y, m[1], ModelsSport.DECK]

static func _each(f: Festival, kind: String) -> int:
	match kind:
		"tali": return 2 if Prefs.low or f.g.pop < 12 else 3
		"raga": return 2
	return 1

## Those who look on, a drummer and a child or two: at the places the building has for them, or along the back.
static func watchers(v: Festival.Venue, kind: String) -> Array:
	var out: Array = []
	var n := 4 if Prefs.low else 9
	if v.b != null:
		for s: Array in Sports.spots(v.b.id, v.b.lvl):
			if s[5] == "cheer" and out.size() < n:
				out.append(FestActs.m(s[0], s[1], s[3], "watch", {"y": s[2], "seat": s[4], "who": "any", "own": true, "next": CHEERS}))
	else:
		for q in n:
			out.append(FestActs.m(0.8 + q * 0.3, 0.3 + 0.12 * (q % 2), 0.0, "watch", {"who": "any", "own": true, "next": CHEERS}))
	var drum: Array = {"lari": [3.74, 0.74, -0.7], "tali": [3.74, 0.74, -0.7], "raga": [1.84, 0.62, -0.5], "panah": [1.05, 1.86, 2.2], "renang": [1.72, 0.56, 0.0]}[kind]
	out.append(FestActs.m(drum[0], drum[1], drum[2], "drum_stand", {"who": "any", "fem": 0}))
	if not Prefs.low:
		var kids: Array = {"lari": [[0.26, 0.74], [0.48, 0.66]], "tali": [[0.26, 0.74], [0.48, 0.66]], "raga": [[0.16, 0.5], [0.16, 0.9]], "panah": [[1.95, 0.14], [0.2, 1.36]], "renang": [[0.7, 0.3], [1.0, 0.36]]}[kind]
		for q: Array in kids:
			out.append(FestActs.m(q[0], q[1], 0.3, "clap", {"who": "kid", "own": true, "next": [["clap", 3.0], ["cheer", 2.0], ["watch", 4.0]]}))
	return out

static func contest(f: Festival, kind: String, ends: float) -> Festival.Act:
	var st: Sports = f.g.sports
	st.begin_day()
	if st.has_res(kind):   # (read again after it was decided)
		return null
	var v := venue(f, kind)
	if v == null:
		return null
	var a := Contest.new()
	a.f = f
	a.v = v
	a.kind = kind
	a.ends = ends
	a.comms = Festival.ALL
	var n := _each(f, kind)
	var taken := {}
	var named: Array = []
	var rest: Array = []
	for i in n:
		for tm in 3:
			var us := pick(f, tm, 1, v.at(v.w * 0.5, v.d * 0.5), taken)
			var m := mark_of(kind, tm, i, n)
			var more := {"who": "any", "team": tm, "slot": i, "y": m[3], "it": {"back": "sash_%d" % tm}}
			if not us.is_empty():
				more["u"] = us[0]
			(named if more.has("u") else rest).append(FestActs.m(m[0], m[1], m[2], "idle", more))
	a.marks = named + rest + watchers(v, kind)
	return a

static func make(kind: String) -> SportGames.Bout:
	match kind:
		"lari": return SportGames.Race.new()
		"tali": return SportGames.Tug.new()
		"raga": return SportGames.Raga.new()
		"panah": return SportGames.Shoot.new()
	return SportGames.Swim.new()

## One contest: its people come to their marks, the game is played, the placing is written down, and they stay as
## the game left them - the winners cheering - until the next one is called.
class Contest extends FestActs.Scene:
	var kind := ""
	var ends := 9.0
	var bout: SportGames.Bout
	var phase := 0               # 0 they come, 1 the game, 2 it is decided, 3 (the place was moved after that)
	var ath: Array = []
	var c := 0.0
	var joined: Agents.Unit = null
	func _seat(p: Festival.Part, k: Dictionary) -> void:
		super._seat(p, k)
		if k.has("team"):
			p.set_meta("team", k["team"])
			p.set_meta("slot", k["slot"])
			p.set_meta("mark", k)
			p.speed = 1.5
			ath.append(p)
	func tick(dt: float) -> void:
		super.tick(dt)
		c += dt
		var st: Sports = f.g.sports
		for k in range(ath.size() - 1, -1, -1):
			if not parts.has(ath[k]):
				_lost(k)
		match phase:
			0:
				if st.join == kind and joined == null:
					_join()
				var there := not ath.is_empty()
				for p: Festival.Part in ath:
					there = there and p.mode != Festival.GO
				if (there and c > 2.5 and not (st.ui.asking(self) and c < 10.0)) or c > 22.0 or f.snap_for > 0 or f.hour() > ends - 0.05:
					_begin()
			1, 2:
				bout.step(dt)
				_things()
				if not bout.done and f.hour() >= ends - 0.012:
					bout.finish()
				if bout.done and phase == 1:
					phase = 2
					st.record(kind, bout.rank, bout.best)
					f.sound("cheer", mid, 0.7)
	func _begin() -> void:
		if ath.is_empty():
			over = true
			return
		var l := ath.duplicate()
		l.sort_custom(func(a: Festival.Part, b: Festival.Part) -> bool:
			return int(a.get_meta("team")) * 10 + int(a.get_meta("slot")) < int(b.get_meta("team")) * 10 + int(b.get_meta("slot")))
		bout = SportDay.make(kind).setup(f.g, v, f, true)
		for p: Festival.Part in l:
			if p.mode == Festival.GO:   # (still on the way: no longer)
				p.u.pos = p.goal
				p.u.path = PackedVector2Array()
				p.u.pi = 0
			p.mode = Festival.MARCH
			p.u.lift = p.lift
			bout.who.append(p.u)
			bout.team.append(int(p.get_meta("team")))
		bout.mine = joined
		if bout is SportGames.Shoot:
			(bout as SportGames.Shoot).lvl = v.lvl()
		if bout is SportGames.Swim:
			(bout as SportGames.Swim).reach = minf(SportGames.Swim.reach_of(f.g, v), 1.5)
		phase = 1
		c = 0.0
	func _lost(k: int) -> void:
		var p: Festival.Part = ath[k]
		ath.remove_at(k)
		if bout != null and bout.who.has(p.u):
			bout.leave(bout.who.find(p.u))
		if p.u == joined:
			joined = null
	func _things() -> void:
		for k in range(props.size() - 1, -1, -1):
			if not is_instance_valid(props[k]) or props[k].is_queued_for_deletion():
				props.remove_at(k)
		if bout != null:
			for n: Node3D in bout.props:
				if not props.has(n):
					props.append(n)
	## Whoever the player walks as takes the place of one of their own team.
	func _join() -> void:
		var st: Sports = f.g.sports
		st.join = ""
		var w: Agents.Unit = f.main.walk.who
		if w == null or w.gone or w.ill > 0.0 or w.role != "villager" or w.director != null:
			return
		var tm := st.team_of(w)
		var old: Festival.Part = null
		for p: Festival.Part in ath:
			if int(p.get_meta("team")) == tm and (old == null or p.extra != ""):
				old = p
		if old == null:
			return
		f.main.walk.follow()
		var np := f.take(w)
		if np == null:
			return
		var mk: Dictionary = old.get_meta("mark")
		ath.erase(old)
		parts.erase(old)
		f.let_go(old)
		_seat(np, mk)
		np.speed = 1.75
		parts.append(np)
		joined = w
		c = minf(c, 3.0)
	func _go_along(n: Festival.Venue) -> void:
		var decided := bout != null and bout.done
		if bout != null:
			bout.drop()
			bout = null
		super._go_along(n)
		_things()
		if phase == 1:   # the game begins again where the place now is
			phase = 0
			c = 0.0
		elif phase == 2:
			phase = 3
			var st: Sports = f.g.sports
			for p: Festival.Part in ath:
				p.anim = "cheer" if decided and not st.res.is_empty() and int(p.get_meta("team")) == int(st.res[st.res.size() - 1][1]) else "clap"
	## Called as the act is closed (Festival._close): the things go, and a player who took part walks on as before.
	func closing() -> void:
		if bout != null:
			bout.drop()
			bout = null
		if joined != null:
			f.g.sports.ui.give_back(joined)
			joined = null

# ---------- the morning ----------

static func opening(f: Festival) -> Festival.Act:
	f.g.sports.begin_day()
	var rows: Array = []
	for s: float in [-0.22, 0.22]:
		rows.append(FestActs.r(0.0, s, "procession", "", {"who": "any", "it": {"r": "panji"}}))
	var bands: Array = [["kompang_walk", "kompang"], ["drum_walk", "drum_stand"], ["gong_w", "gong_beat"]]
	for k in 3:
		rows.append(FestActs.r(0.5, (k - 1) * 0.3, bands[k][0], bands[k][1], {"who": "any", "fem": 0}))
	for q in (2 if Prefs.low else 3):
		for k in 3:
			rows.append(FestActs.r(1.05 + q * 0.4, (k - 1) * 0.3, "stroll", ["wave", "cheer", "clap"][(q + k) % 3], {"who": "any", "it": {"back": "sash_%d" % k}}))
	if not Prefs.low:
		for s: float in [-0.2, 0.2]:
			rows.append(FestActs.r(2.4, s, "walk", "cheer", {"who": "kid"}))
	var v := venue(f, "lari")
	var to: Vector2 = f.g.door(v.b) if v.b != null else v.at(2.0, 3.3)
	var a := FestActs.march(f, [f._heart(), f.hall_gate(), to], Festival.ALL, rows, 0.36)
	a.until = 0.1
	return a

# ---------- the evening ----------

static func prizes(f: Festival) -> Festival.Act:
	var st: Sports = f.g.sports
	st.begin_day()
	var v := f.hall()
	if st.res.is_empty():   # (nothing was held: a dance, then)
		return FestActs.dance(f, v, "joget", Festival.ALL, 6, 9)
	var a := Prizes.new()
	a.f = f
	a.v = v
	a.comms = Festival.ALL
	var y := FestActs.sq(v)
	a.things = [[ModelsSport.podium(), 2.0, PZ, 0.0, y]]
	var n := st.res.size()
	var taken := {}
	var named: Array = []
	var rest: Array = []
	for i in n:
		var e: Array = st.res[i]
		var x := 2.0 + (i - (n - 1) * 0.5) * 0.29
		var more := {"who": "any", "team": int(e[1]), "win": i, "y": y + float(ModelsSport.PODIUM_Y[0 if absf(x - 2.0) < 0.24 else 1]), "it": {"back": "sash_%d" % int(e[1])}}
		var u: Agents.Unit = null
		if str(e[2]) != "":
			for o in f.g.agents.folk:
				if Story.who(o) == str(e[2]) and not taken.has(o) and not o.gone:
					u = o
		if u == null or u.ill > 0.0 or u.director != null:   # (a whole team won it, or the winner is ill or away: one of their team stands there)
			var us := pick(f, int(e[1]), 1, v.at(2.0, PZ), taken)
			u = us[0] if not us.is_empty() else null
		if u != null:
			taken[u] = true
			more["u"] = u
		(named if u != null else rest).append(FestActs.m(x, PZ, 0.0, "idle", more))
	a.marks = named + rest
	a.marks.append(FestActs.m(1.12, PZ + 0.3, FestActs.RIGHT, "clap", {"who": "any", "fem": 1, "giver": true, "y": y}))
	a.marks.append_array(FestActs.band(v, ["kompang", "drum_stand", "gong_beat"], "any"))
	a.marks.append_array(FestActs.onlookers(v, 4 if Prefs.low else 9, "any", 0 if Prefs.low else 3, "clap"))
	return a

## The winners on the step; one after another is given a garland of jasmine and marigold.
class Prizes extends FestActs.Scene:
	var win: Array = []
	var giver: Festival.Part
	var at := -1
	var given := false
	var c := 0.0
	func _seat(p: Festival.Part, k: Dictionary) -> void:
		super._seat(p, k)
		if k.has("win"):
			p.set_meta("win", k["win"])
			p.set_meta("team", k["team"])
			win.append(p)
			win.sort_custom(func(a: Festival.Part, b: Festival.Part) -> bool: return int(a.get_meta("win")) < int(b.get_meta("win")))
		if k.has("giver"):
			giver = p
	## The first who has no garland yet (somebody may have come late to the step, or been taken ill on it).
	func _next() -> int:
		for k in win.size():
			if not (win[k] as Festival.Part).has_meta("got"):
				return k
		return win.size()
	func tick(dt: float) -> void:
		super.tick(dt)
		for k in range(win.size() - 1, -1, -1):
			if not parts.has(win[k]):
				win.remove_at(k)
		if giver != null and not parts.has(giver):
			giver = null
		if t < 6.0 and f.snap_for <= 0:
			return
		c += dt
		if given:
			return
		if at < 0 or c > 3.4 or at >= win.size():   # (the last of them may have been taken ill just now)
			at = _next()
			c = 0.0
			if at >= win.size():   # all have theirs
				given = true
				f.g.sports.close_day()
				f.sound("cheer", mid, 0.8)
				for p: Festival.Part in win:
					p.next = [["wave", 3.0], ["cheer", 2.5]]
				if giver != null:
					giver.anim = "clap"
					giver.face = wrapf(FestActs.RIGHT + v.rot, -PI, PI)
					f.send(giver, v.at(1.12, SportDay.PZ + 0.3), v)
			elif giver != null:
				var w: Festival.Part = win[at]
				var q := f._local(v, w.goal)
				giver.anim = "garland_give"
				giver.face = wrapf(FestActs.BACK + v.rot, -PI, PI)
				f.send(giver, v.at(q.x, q.y + 0.36), v)
		elif c > 1.8 and not (win[at] as Festival.Part).has_meta("got"):
			var w: Festival.Part = win[at]
			w.set_meta("got", true)
			w.items["back"] = "sash_%d_g" % int(w.get_meta("team"))
			if is_instance_valid(w.u.node):
				Chars.set_item(w.u.node, "back", w.items["back"])
			w.anim = "cheer"
			f.sound("clap", mid, 0.6)
