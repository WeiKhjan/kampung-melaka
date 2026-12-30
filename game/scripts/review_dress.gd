class_name ReviewDress
extends RefCounted
## Review and check of the cloth stall (ClothStall): what is sold there, to whom, and what it does for the kampung.
##   --stall=<step>[,<plain>,<dyed>,<fine>]   for a picture: a stall in the middle of the kampung, staffed, with so much
##                       cloth, and the first customer held at that step: look, unroll, measure, offer, tie, show
##                       (unroll:0.6 = when 0.6 of it is over); "stock": nobody at the counter; "run": left to itself;
##                       "eve": the day before the feast of the largest community; "ship": the keeper on the way back
##   --stall=worn,<0..1> that share of the grown people in bought sets, as after some days with a stall ("worn,0": none)
##   --stall=panel       the panel of the stall; --stall=who: the card of somebody in a bought set
##   --check=dress       everything above as rules (see the parts below)

const POOR := 24.0         # seconds: how long somebody may be without a turn before the check wonders

static var _bad := 0
static var _stock: Array[int] = [6, 6, 4]
static var _froze := false

static func _ok(good: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if good else "FAIL", what])
	if not good:
		_bad += 1

# ---------- the scene ----------

## The stall, standing at once: the one there is, or a new one on the nearest free ground to the palace.
static func put(g: Game, near := 5.0) -> Game.Bld:
	var b := g.find(ClothStall.ID)
	if b != null:
		return b
	var home: Vector3 = g.find("istana").center() if g.find("istana") != null else Vector3(Terrain.N * 0.5, 0, Terrain.N * 0.5)
	var best := Vector2i(-1, -1)
	var far := 1e9
	for i in range(2, Terrain.N - 4):
		for j in range(2, Terrain.N - 5):
			var d := Vector2(i + 1 - home.x, j + 1 - home.z).length()
			if d < far and d > near and g.can_place(ClothStall.ID, i, j) == "" and g.can_place(ClothStall.ID, i, j + 2) == "":
				far = d
				best = Vector2i(i, j)
	return ReviewWood.built(g, ClothStall.ID, best) if best.x >= 0 else null

static func fill(b: Game.Bld, l: Array[int]) -> void:
	for k in 3:
		b.stock[D.STALL_GOODS[k]] = float(l[k])

## Its keeper behind the counter at once.
static func keep(g: Game, b: Game.Bld) -> Agents.Unit:
	ReviewWood.staff(g, b)
	g.agents.sync()
	for u in g.agents.folk:
		if u.work == b:
			g.agents._leave_place(u)
			u.pos = g.agents._world(b, ClothStall.KEEPER.x, ClothStall.KEEPER.y)
			u.node.position = Vector3(u.pos.x, u.node.position.y, u.pos.y)
			u.node.visible = true
			u.path = PackedVector2Array()
			u.pi = 0
			u.walking = false
			u.lift = 0.0
			u.timer = 0.0
			u.state = "work"
			u.beat = null
			return u
	return null

## Free people with nothing in hand, stood near the stall's front: as many as asked for. `who` picks them.
static func near(g: Game, b: Game.Bld, n: int, who := Callable()) -> Array[Agents.Unit]:
	var out: Array[Agents.Unit] = []
	var a := g.agents
	for l: Array[Agents.Unit] in [a.kin, a.folk]:
		for u in l:
			if out.size() >= n or not ClothStall.buys(u) or u.work == b or u.director != null or u.led or u.ill > 0.0 or u.held or g.selling.of(u) != null or (who.is_valid() and not who.call(u)):
				continue
			if u.role == "villager" and u.work != null and g.on_shift(u.work):
				continue
			calm(g, u, a.clear_spot(g.door(b) + Vector2(-1.5 + out.size() * 0.7, 0.8 + 0.3 * (out.size() % 2))))
			out.append(u)
	return out

static func calm(g: Game, u: Agents.Unit, at: Vector2) -> void:
	var a := g.agents
	if u.role == "kin":
		a.kith._leave_scene(u)
	a._leave_place(u)
	u.pos = at
	u.node.position = Vector3(at.x, u.node.position.y, at.y)
	u.path = PackedVector2Array()
	u.pi = 0
	u.pack = ""
	u.node.visible = true
	u.walking = false
	u.lying = false
	u.lift = 0.0
	u.gr = 0.0
	u.state = "idle"
	u.timer = 6.0

static func _dry(g: Game) -> void:
	g.sky.raining = false
	g.sky.next_rain = 99999.0

## The day before the great feast of `comm`, in the afternoon.
static func eve(g: Game, comm: String, t := 0.42) -> bool:
	for k in range(1, 70):
		var e: Dictionary = g.fest.on_day(g.day + k)
		if e.get("major", false) and (e["comm"] as Array) == [comm]:
			g.day += k - 1
			g.sky.t = t
			g.fest.today = g.fest.on_day(g.day)
			g.fest.tomorrow = e
			return true
	return false

## Dressed as after some days with a stall: a share of the grown people own a set, plain, good and fine as it falls.
static func wear(g: Game, part: float) -> void:
	var l := g.stall.grown()
	for k in l.size():
		var u := l[k]
		if fposmod(k * 0.618, 1.0) < part:
			g.agents.give_garb(u, Outfits.id(u.comm, u.fem, [0, 1, 0, 2, 1][k % 5]), true)
			g.stall.days[u.pid] = [u.garb, maxi(1, g.day - k % 7)]

static func pose(m: Node, how: String) -> void:
	var g: Game = m.game
	var w := how.split(",")
	var step := w[0].get_slice(":", 0)
	var upto := float(w[0].get_slice(":", 1)) if w[0].contains(":") else 0.5
	_dry(g)
	if step == "worn":
		wear(g, float(w[1]) if w.size() > 1 else 0.75)
		return
	var b := put(g)
	if b == null:
		print("bad: no room for the stall")
		return
	print("STALL at %d,%d" % [b.i, b.j])
	for k in 3:
		_stock[k] = int(w[k + 1]) if w.size() > k + 1 else [4, 4, 2][k]
	fill(b, _stock)
	for o in g.blds.duplicate():   # (nothing stands before it in the picture)
		if o != b and o.i + o.w() > b.i - 1 and o.i < b.i + 7 and o.j + o.d() > b.j and o.j < b.j + 7 and o.id != "istana":
			g.demolish(o)
	var k := keep(g, b)
	if m.arg("at") == "" and m.arg("placed") == "":
		m.rig.target = b.center() + Vector3(0, 0.3, 0)
		m.rig.refresh()
	match step:
		"panel":
			m.ui.open_info(b)
			return
		"who":
			wear(g, 1.0)
			for u in g.agents.folk:
				if u.garb != "" and Outfits.grade(u.garb) == 1 and u.work == null or u == k:
					m.ui.open_unit(u) if m.ui.has_method("open_unit") else null
					return
		"ship":
			if g.find("pelabuhan") != null:
				ReviewCloth._ship_in(g)
				g.sky.t = 0.3
		"eve":
			var most := "melayu"
			for c: String in D.COMM:
				if int(g.comm.get(c, 0)) > int(g.comm.get(most, 0)):
					most = c
			eve(g, most, 0.5)
			near(g, b, 7, func(u: Agents.Unit) -> bool: return u.comm == most)
		"stock":
			pass
		_:
			g.sky.t = maxf(g.sky.t, D.WORK_END - 0.01)
			near(g, b, 3)
	if step in ["stock", "ship", "eve", "run"]:
		return
	_froze = false
	m.get_tree().process_frame.connect(func() -> void:
		if _froze:
			return
		for v in g.selling.visits:
			if v.b == b and v.stage == step:
				var long: float = {"unroll": ClothStall.UNROLL, "measure": ClothStall.MEASURE, "offer": ClothStall.OFFER, "tie": ClothStall.TIE, "show": ClothStall.SHOW}.get(step, 4.0)
				if v.t <= long * (1.0 - upto):
					_froze = true
					Engine.time_scale = 0.0
					print("STALL held at %s: %s buys %s" % [step, v.u.comm, v.garb]))

# ---------- the check ----------

## Lets the game run until `done` holds, `secs` of its seconds at most; says whether it does.
static func _wait(m: Node, secs: float, done: Callable, each := Callable(), pace := 6.0) -> bool:
	var t := 0.0
	Engine.time_scale = pace
	while t < secs and not done.call():
		Engine.time_scale = pace
		var dt: float = await Review._frame(m)
		t += dt
		if each.is_valid():
			each.call(dt)
	Engine.time_scale = 1.0
	return done.call()

static func check(m: Node) -> void:
	print("DRESS begins")
	_bad = 0
	var g: Game = m.game
	_dry(g)
	g.sky.speed = 0.0
	var b := put(g)
	fill(b, [3, 3, 2])
	var k := keep(g, b)
	g.sky.t = 0.51
	var l := near(g, b, 4)
	print("DRESS keeper %s, %d customers near" % [k != null, l.size()])
	var stages := {}
	var last := {}
	await _wait(m, 160.0, func() -> bool: return g.stall.dressed() >= 5, func(_dt: float) -> void:
		for v in g.selling.visits:
			if v.b == b and last.get(v) != v.stage:
				last[v] = v.stage
				stages[v.stage] = true
				print("    %s %s: %s %s" % [g.sky.t, v.u.nm, v.stage, v.garb]), 4.0)
	print(stages.keys(), g.stall.dressed(), b.stock, b.sold)
	print("DRESS all well" if _bad == 0 else "DRESS %d bad" % _bad)
