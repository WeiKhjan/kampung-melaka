class_name ReviewThrift
extends RefCounted
## --check=thrift: people who take turns (Turns) live as people do who are thought through in every picture. The same town
## works for a while three times: nobody taking turns, every second picture, every fourth. The same number are at their
## posts, as many loads arrive, nobody is lost, stands in the water or in a wall, or jumps; and through a night and a
## morning everybody goes home, sleeps and comes back. Then what decides about it (Turns.judge), what is made ready
## beforehand (Ahead, Warm), and that nothing of all this is on when nobody asked for it.

const SECS := 80.0        # of the kampung's time for each of the three
const ON_FOOT := ["to_work", "home", "haul", "pickup", "fetch", "to_tree", "to_log", "to_plant", "to_lodge", "work_walk"]
const PACE := 2.0          # so that four pictures are less than what is saved up at most

static var _bad := 0
static var _dead := {}      # who died meanwhile, as the game itself says (a day is a year of their lives)

static func _ok(good: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if good else "FAIL", what])
	if not good:
		_bad += 1

class Seen:
	var posts := 0.0       # workers at their posts, on average
	var loads := 0         # taken from the piles of the makers
	var wet := 0           # one person, once looked at, in the water
	var walled := 0        # ...in a wall
	var looks := 0
	var jumps := 0         # a figure that moved much farther in one picture than anybody walks
	var far := 0.0         # the farthest step of anybody in the picture, jumps left out
	var far_in := 0.0      # ...of those who were not in it five pictures ago, or when the view has just changed: they catch up
	var how := ""          # who took the farthest step
	var owed := 0.0        # the most time saved up for anybody
	var waited := 0        # turns that were put off

static func check(m: Node) -> void:
	_bad = 0
	_dead.clear()
	m.game.dying.connect(func(u: Agents.Unit) -> void: _dead[u.pid] = "%s, %.0f years" % [u.state, u.age])
	Prefs.sound = false
	var g: Game = m.game
	_judges()
	_ahead(g)
	print("thrift: nobody asked for it")
	_ok(Turns.now() == 1 and not Turns.allowed, "a check runs without turns")
	_ok(not Ahead.wanted() and not Warm.wanted(), "nothing is made beforehand in a check")
	g.sky.raining = false
	g.sky.next_rain = 99999.0
	var ids := _ids(g)
	await _watch(m, 25.0)   # (whoever is on the way arrives first)
	var rounds: Array[Seen] = []
	var zoom: float = m.rig.zoom
	for n: int in [1, 2, 4]:
		Turns.force = n
		var s := await _watch(m, SECS)
		rounds.append(s)
		print("thrift: %d pictures between turns: %.1f at their posts, %d loads, in the water %d and in a wall %d of %d looks, %d jumps, longest step %.3f (%s), coming into the picture %.3f, %d turns put off, %.3f s saved up at most" % [
			n, s.posts, s.loads, s.wet, s.walled, s.looks, s.jumps, s.far, s.how, s.far_in, s.waited, s.owed])
	var a := rounds[0]
	_ok(a.waited == 0 and a.owed == 0.0, "without turns nobody waits")
	_ok(a.posts > 10.0 and a.loads > 5, "there is work to compare")
	for k in [1, 2]:
		var b := rounds[k]
		var n: int = [1, 2, 4][k]
		_ok(b.waited > a.looks / 8, "%d: they did take turns" % n)
		_ok(b.owed <= Turns.OWED + 0.001, "%d: never more saved up than may be" % n)
		_ok(absf(b.posts - a.posts) <= maxf(4.0, a.posts * 0.2), "%d: as many at their posts (%.1f, without turns %.1f)" % [n, b.posts, a.posts])
		_ok(b.loads >= a.loads * 0.6 - 3.0 and b.loads <= a.loads * 1.6 + 6.0, "%d: as many loads (%d, without turns %d)" % [n, b.loads, a.loads])
		_ok(b.wet <= a.wet + a.looks / 200, "%d: nobody walks through water" % n)
		_ok(b.walled <= a.walled * 1.5 + a.looks / 100.0, "%d: nobody walks through walls" % n)
		_ok(b.jumps <= a.jumps * 2 + 6, "%d: nobody jumps" % n)
		_ok(b.far <= a.far * 1.5, "%d: whoever is in the picture glides on: %.3f at a time at most, without turns %.3f" % [n, b.far, a.far])
		_ok(b.far_in <= a.far * (n + 1), "%d: whoever comes into the picture catches up no more than was saved for them: %.3f" % [n, b.far_in])
	_all_there(g, ids, "after the work")
	print("thrift: a night and a morning in turns")
	await _night(m)
	_all_there(g, ids, "in the morning")
	Turns.force = 0
	await _watch(m, 3.0)
	var left := 0.0
	for u in g.agents.folk:
		left = maxf(left, u.owe)
	_ok(left == 0.0, "when nobody takes turns any more, nothing is owed to anybody")
	m.rig.zoom = zoom
	Engine.time_scale = 1.0
	print("THRIFT all well" if _bad == 0 else "THRIFT failed: %d" % _bad)

static func _ids(g: Game) -> Dictionary:
	var d := {}
	for u in g.agents.folk:
		d[u.pid] = true
	return d

static func _all_there(g: Game, ids: Dictionary, when: String) -> void:
	var now := _ids(g)
	var lost := 0
	for k: int in ids:
		if now.has(k):
			continue
		if _dead.has(k):
			print("  (%d died: %s)" % [k, _dead[k]])
		else:
			lost += 1
	var gone := 0
	for u in g.agents.folk:
		if not is_instance_valid(u.node) or not is_finite(u.pos.x) or not is_finite(u.pos.y) or u.pos.x < 0.0 or u.pos.y < 0.0 or u.pos.x > Terrain.N or u.pos.y > Terrain.N:
			gone += 1
	_ok(lost == 0 and gone == 0, "nobody is lost %s: %d of %d not there and not dead, %d off the land" % [when, lost, ids.size(), gone])

## The town works for `secs`, the view near and far in turn.
static func _watch(m: Node, secs: float) -> Seen:
	var g: Game = m.game
	var s := Seen.new()
	var t := 0.0
	var frames := 0
	var last := {}
	var since := {}   # in the picture since
	var had := _carried(g)
	g.sky.t = 0.28
	Engine.time_scale = PACE
	while t < secs:
		var dt := await Review._frame(m)
		t += dt
		frames += 1
		if g.sky.t > 0.4:
			g.sky.t = 0.28
		if frames % 200 == 0:   # near (nobody of these waits), middling, and the whole town
			m.rig.zoom = [6.0, 14.0, 26.0][(frames / 200) % 3]
			m.rig.refresh()
			since.clear()
		g.agents._eye()
		var c := _carried(g)
		s.loads += maxi(c - had, 0)
		had = c
		for b in g.blds:
			s.posts += b.active
		for u in g.agents.folk:
			s.owed = maxf(s.owed, u.owe)
			s.waited += int(u.owe > 0.0)
			if not u.node.visible or u.led or u.ride != null or u.afloat:
				last.erase(u)
				continue
			var p: Vector3 = u.node.position
			if not seen_now(g, u):
				since.erase(u)
			elif not since.has(u):
				since[u] = frames
			if last.has(u):
				var step := Vector2(p.x, p.z).distance_to(last[u])
				if step > 0.5:
					s.jumps += 1
				elif since.has(u) and frames - int(since[u]) > 5:
					if step > s.far:
						s.far = step
						s.how = "%s kid %s, waits %d, saved %.3f, zoom %.0f" % [u.state, u.kid, u.turn, u.owe, m.rig.zoom]
				elif since.has(u):
					s.far_in = maxf(s.far_in, step)
			last[u] = Vector2(p.x, p.z)
			if (frames + u.serial) % 20 != 0:
				continue
			s.looks += 1
			var tile := Vector2i(u.pos)
			if not u.state in ON_FOOT:
				continue   # (who works or plays may well stand in the water, or at a wall)
			if Terrain.water_dist(u.pos.x, u.pos.y) < -0.1 and not g.terrain.bridge.has(tile) and not g.terrain.ferry.has(tile) and not g.occ.has(tile):
				s.wet += 1
			elif not g.agents._room_beside(u.pos, tile):
				s.walled += 1
	s.posts /= maxi(frames, 1)
	return s

static func seen_now(g: Game, u: Agents.Unit) -> bool:
	g.agents._inside = false
	g.agents._turns_of(u)
	return g.agents._inside

static func _carried(g: Game) -> int:
	var n := 0
	for k in g.piles.carried:
		n += int(g.piles.carried[k])
	return n

## Evening, night and morning with four pictures between turns: they go home to sleep, and are at work again by day.
static func _night(m: Node) -> void:
	var g: Game = m.game
	Turns.force = 4
	Engine.time_scale = PACE
	g.sky.t = D.WORK_END - 0.02
	var t := 0.0
	var slept := 0
	while t < 260.0 and g.phase() != "sleep":
		t += await Review._frame(m)
	var t1 := 0.0
	while t1 < 110.0:
		t1 += await Review._frame(m)
		if g.phase() != "sleep":
			break
	for u in g.agents.folk:
		slept += int(u.state == "sleep")
	# (guards, the tavern, a feast: a good part of the town is up at any hour, without turns too)
	_ok(slept >= g.agents.folk.size() * 0.5, "they sleep at night: %d of %d" % [slept, g.agents.folk.size()])
	g.sky.t = D.WAKE_AT - 0.002 if D.WAKE_AT > 0.5 else D.WAKE_AT
	t = 0.0
	while t < 70.0:
		t += await Review._frame(m)
	var busy := 0
	for b in g.blds:
		busy += b.active
	_ok(busy > 10, "and are at their posts in the morning: %d" % busy)

## What decides: slow pictures and people who take the time.
static func _judges() -> void:
	print("thrift: when they take turns")
	var was := Turns.allowed
	Turns.allowed = false
	Turns.reset()
	for k in 200:
		Turns.judge(0.05, 0.02, 60.0)
	_ok(Turns.every == 1, "never where it is not allowed")
	Turns.allowed = true
	for k in 200:
		Turns.judge(0.05, 0.0004, 60.0)
	_ok(Turns.every == 1, "not when something else is too slow")
	Turns.reset()
	for k in 200:
		Turns.judge(0.0167, 0.008, 60.0)
	_ok(Turns.every == 1, "not while the rate holds")
	Turns.reset()
	for k in 25:
		Turns.judge(0.05, 0.02, 60.0)
	_ok(Turns.every == 2, "a second of slow pictures: every second picture (%d)" % Turns.every)
	for k in 200:
		Turns.judge(0.05, 0.02, 60.0)
	_ok(Turns.every == Turns.MOST, "still too slow: every fourth (%d)" % Turns.every)
	for k in 1200:
		Turns.judge(0.0167, 0.006, 60.0)
	_ok(Turns.every < Turns.MOST, "when it holds, fewer wait (%d)" % Turns.every)
	Turns.reset()
	for k in 25:
		Turns.judge(0.05, 0.02, 60.0, true)
	_ok(Turns.every == Turns.MOST, "in Saver all the way at once")
	Turns.reset()
	Turns.allowed = was

## The next visitors are guessed right: the figures of a party that comes ashore have all been made.
static func _ahead(g: Game) -> void:
	print("thrift: who comes next")
	if g.tours == null or g.tours.route.is_empty():
		return
	for e: Array in g.tours.coming():
		Chars._meshes(e[0], e[1], e[2])
	var size: Array = g.tours.route["size"]
	var unknown := 0
	for k in int(size[1]):
		var kid: bool = k == int(size[1]) - 1 and k > 1
		var n: int = Chars._cache.size()
		var u = g.tours._guest(Vector2(Terrain.N, Terrain.N) * 0.5, kid).u
		unknown += Chars._cache.size() - n
		u.node.queue_free()
	_ok(unknown == 0, "a party of %d comes, and every figure was there already (%d were not)" % [int(size[1]), unknown])
