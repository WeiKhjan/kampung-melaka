class_name Orders
extends RefCounted
## Orders: now and then a household or a ship asks for some goods and pays a little better than usual. Nothing happens if they
## are left alone; after a few days they are gone. Everything that can be tuned is in data.gd (D.ORDERS and below).
## An order is {"by", "who" (picture), "name", "c" (community), "r", "n", "gold", "day"}.

var g: Game
var open: Array = []
var _next := 60.0
var _joy := 0.0

func _init(game: Game) -> void:
	g = game

func clear() -> void:
	open.clear()
	_next = 60.0
	_joy = 0.0

func tick(dt: float) -> void:
	_joy = maxf(0.0, _joy - D.ORDER_JOY_MAX * dt / DaySky.DAY_LEN)
	if g.quest < D.ORDER_FROM:
		return
	_next -= dt
	if _next > 0.0:
		return
	_next = randf_range(D.ORDER_EVERY[0], D.ORDER_EVERY[1])
	for k in range(open.size() - 1, -1, -1):
		if g.day - int(open[k]["day"]) > D.ORDER_DAYS:
			open.remove_at(k)
	if ask():
		g.changed.emit()

## A new order for something the kampung can make and nobody else is asking for. True if there is one.
func ask() -> bool:
	if open.size() >= D.ORDER_MAX:
		return false
	var pool: Array = []
	for q: Array in D.ORDERS:
		if g.find(q[3]) == null or (q[0] == "ship" and g.find("pelabuhan") == null):
			continue
		var taken := false
		for o: Dictionary in open:
			taken = taken or o["r"] == q[1]
		if not taken:
			pool.append(q)
	if pool.is_empty() or g.agents == null or g.agents.folk.is_empty():
		return false
	var p: Array = pool[randi() % pool.size()]
	var n := float(p[2]) * (1.0 + D.ORDER_GROW * (g.istana_lvl() - 1)) * randf_range(0.8, 1.2)
	var amount := int(round(n / 5.0)) * 5 if n >= 10.0 else maxi(1, int(round(n)))
	var o := {"by": p[0], "r": p[1], "n": amount, "gold": maxi(5, int(round(amount * float(D.PRICE[p[1]]) * float(D.ORDER_PAY[p[0]])))), "day": g.day, "c": "", "name": ""}
	if p[0] == "ship":
		o["who"] = "junk1" if randf() < 0.5 else "dhow1"
	else:
		var u: Agents.Unit = g.agents.folk[randi() % g.agents.folk.size()]
		o["who"] = "who:%s:%d:%d" % [D.COMM_INFO[u.comm]["f" if u.fem else "m"], u.variant, u.age]
		o["name"] = g.agents.name_of(u)
		o["c"] = u.comm
	open.append(o)
	return true

func can(o: Dictionary) -> bool:
	return float(g.res.get(o["r"], 0.0)) >= float(o["n"])

## How many of the open orders could be filled from the stores right now.
func ready() -> int:
	var n := 0
	for o: Dictionary in open:
		n += 1 if can(o) else 0
	return n

func fill(o: Dictionary) -> bool:
	if not open.has(o) or not can(o):
		return false
	open.erase(o)
	g.res[o["r"]] = float(g.res[o["r"]]) - float(o["n"])
	var ist := g.find("istana")
	g.add("emas", float(o["gold"]), ist.center() + Vector3(0, 2.0, 0) if ist != null else null)
	if ist != null:
		g.gathered.emit(ist.center() + Vector3(0, 2.0, 0), {"emas": o["gold"]}, ist)
	_joy = minf(D.ORDER_JOY_MAX, _joy + D.ORDER_JOY)
	g.stats["orders"] = int(g.stats.get("orders", 0)) + 1
	g.changed.emit()
	return true

## The happiness that filled orders are giving at the moment.
func joy() -> float:
	return _joy

func to_save() -> Dictionary:
	return {"open": open, "joy": snappedf(_joy, 0.01), "next": int(_next)}

func load_from(d) -> void:
	clear()
	if typeof(d) != TYPE_DICTIONARY:
		return
	_joy = clampf(float(d.get("joy", 0.0)), 0.0, D.ORDER_JOY_MAX)
	_next = float(d.get("next", 60.0))
	for o in d.get("open", []):
		if typeof(o) == TYPE_DICTIONARY and D.PRICE.has(o.get("r", "")) and o.has("gold") and o.has("who") and open.size() < D.ORDER_MAX:
			o["n"] = int(o["n"])
			o["gold"] = int(o["gold"])
			open.append(o)
