class_name Ways
extends RefCounted
## The better way (D.BETTER): raw still works, refined is better. A workshop, or the builders, may know a better way
## of working: it gives more, takes less time or costs less, and it is taken whenever what it asks for is at hand.
## When it is not, the usual way goes on as it always did; nothing waits, and nobody is told off for it.
##
##   builders    bill(cost): what a cost really takes out of the stores. A beam of hewn timber pays for two logs in
##               anything that is built, raised, laid or mended; 20 beams stay in the stores for what only beams do.
##   workshops   recipe(b): the recipe a workshop works by just now, D.B's own or the better one. A better
##               ingredient is fetched by the carriers like any other (alts), and a batch that was begun one way is
##               finished that way. lacking(b) tells the building's panel what the better way still wants.
##
## Not in force on a short run (Cabaran): its tables are timed on the usual way. A kampung with none of the better
## goods pays, makes and draws its luck exactly as before: no call here uses a random number.
##
## Look at it:  --check=wood

var g: Game
var table: Dictionary = D.BETTER   # (the check "wood" puts the later chains' ways here to try them)
var _both := {}                     # id -> the recipe of D.B with the better way worked into it
var _kinds := {}                    # id -> the buildings of that kind, for as long as g.blds stays as it is
var _kinds_of := 0
var _looked := -1                   # the picture in which that was last looked at
var _town: Array = []               # the buildings at that time, held here so that a new one never passes for one that is gone
static var _holds := {}             # good -> the kinds of building it can lie at

func _init(game: Game) -> void:
	g = game

func on() -> bool:
	return g.run == null

## The better way of a workshop ("build": of the builders); {} when it has none, or none is in force.
func of(id: String) -> Dictionary:
	if not on():
		return {}
	return table.get(id, {})

# ---------- the builders ----------

## What paying this cost takes out of the stores right now: the better good first, in whole pieces and never for
## more than is asked, then the usual one for the rest. The cost itself when there is nothing better to pay with.
func bill(cost: Dictionary) -> Dictionary:
	var w := of("build")
	if w.is_empty():
		return cost
	var swap: Dictionary = w.get("swap", {})
	var keep: Dictionary = w.get("keep", {})
	var out := {}
	var better := false
	for r: String in cost:
		var n := 0
		if swap.has(r):
			var with: String = swap[r][0]
			var per := float(swap[r][1])
			var spare := floorf(float(g.res.get(with, 0.0))) - float(keep.get(with, 0.0)) - float(cost.get(with, 0.0))
			n = clampi(int(floor(float(cost[r]) * per + 0.0001)), 0, maxi(0, int(spare)))
			if n > 0:
				better = true
				out[with] = int(out.get(with, 0)) + n
				var left := int(round(float(cost[r]) - n / per))
				if left > 0:
					out[r] = left
				continue
		out[r] = (int(out[r]) + int(cost[r])) if out.has(r) else cost[r]
	return out if better else cost

func afford(cost: Dictionary) -> bool:
	return g.afford(bill(cost))

## Pays a cost the better way as far as it goes. Returns what was taken.
func pay(cost: Dictionary) -> Dictionary:
	var b := bill(cost)
	g.pay(b)
	return b

# ---------- the workshops ----------

## Has this workshop a better way that could be worked now: a rule in force, and the building it needs standing?
func open(b: Game.Bld) -> bool:
	return open_at(b.id)

## The same for a kind of workshop: every one of a kind is on the same way.
func open_at(id: String) -> bool:
	var w := of(id)
	if w.is_empty():
		return false
	if w.has("needs") and kind(str(w["needs"])).is_empty():
		return false
	if w.has("manned") and not manned(str(w["manned"])):
		return false
	for r: String in w.get("swap", {}):   # a good the kampung has never met is not asked for: nothing changes there
		if not g.good_known(str(w["swap"][r][0])):
			return false
	for r: String in w.get("ahead", {}):
		if about(r) >= float(w["ahead"][r]) - 0.01:
			return false
	return true

## The buildings of one kind that stand. Asked many times a step (every worker of a mine or a smithy asks how they
## work just now), so the town is gone through only when a building has come or gone.
func kind(id: String) -> Array:
	var f := Engine.get_process_frames()
	if f != _looked or g.blds.size() != _town.size() or (not _town.is_empty() and not is_same(_town.back(), g.blds.back())):
		_looked = f   # (within one picture the number and the newest of them tell; from one to the next, all of them)
		var h := g.blds.hash()
		if h != _kinds_of:
			_kinds_of = h
			_town = g.blds.duplicate()
			_kinds.clear()
	if not _kinds.has(id):
		var l: Array = []
		for b in g.blds:
			if b.id == id:
				l.append(b)
		_kinds[id] = l
	return _kinds[id]

## Is one of these at work: standing (not a building site), with hands, and neither alight, flooded nor being mended?
func manned(id: String) -> bool:
	for b: Game.Bld in kind(id):
		if b.workers > 0 and b.woe == "" and not g.works.is_site(b):
			return true
	return false

## How much of a good lies about in the kampung: in the stores, on the piles and in the workshops.
func about(r: String) -> float:
	if not _holds.has(r):
		var l: Array = []
		for id: String in D.B:
			var def: Dictionary = D.B[id]
			for where: Dictionary in [def.get("in", {}), def.get("any", {}), def.get("out", {}), D.BETTER.get(id, {}).get("out", {})]:
				if where.has(r) and not l.has(id):
					l.append(id)
		_holds[r] = l
	var n := float(g.res.get(r, 0.0))
	for id: String in _holds[r]:
		for b: Game.Bld in kind(id):
			n += float(b.stock.get(r, 0.0))
	return n

## A workshop that makes one good the usual way and another the better way (a mine: tin, or ore) has just changed
## from one to the other: what still lies there of the other good is brought into the stores, so that nothing is
## left behind on a pile nobody carries from. Called once a step for such a workshop (Game._step).
func settle(b: Game.Bld) -> void:
	if b.stock.is_empty() or not table.has(b.id) or not (table[b.id] as Dictionary).has("out"):
		return
	var now := g.out_res(b)
	for r: String in [D.B[b.id]["out"].keys()[0], (table[b.id]["out"] as Dictionary).keys()[0]]:
		if r != now and b.stock.has(r):
			var n := float(b.stock[r])
			b.stock.erase(r)
			if n >= 1.0:
				g.add(r, n, b.center() + Vector3(0, 1.2, 0))
			g.piles.show(b)

## The better ingredients of a workshop, and those they stand for: {good: units a batch}, so that the carriers keep
## both at hand. Empty for nearly every building.
func alts(b: Game.Bld) -> Dictionary:
	if not table.has(b.id) or not open(b):
		return {}
	var out := {}
	var swap: Dictionary = table[b.id].get("swap", {})
	var plain: Dictionary = D.B[b.id].get("in", {})
	for r: String in swap:
		if plain.has(r):
			out[r] = float(plain[r])
			out[str(swap[r][0])] = float(plain[r]) * float(swap[r][1])
	return out

## The better good that stands for `r` at this workshop ("" if none).
func stands_for(b: Game.Bld, r: String) -> String:
	if not table.has(b.id) or not open(b):
		return ""
	var swap: Dictionary = table[b.id].get("swap", {})
	return str(swap[r][0]) if swap.has(r) else ""

## The recipe of the better way: D.B's, with the swapped ingredients, the other product and the other time.
func _better(id: String) -> Dictionary:
	var w: Dictionary = table[id]
	if _both.has(id) and _both[id][0] == w:
		return _both[id][1]
	var def: Dictionary = (D.B[id] as Dictionary).duplicate(true)
	var swap: Dictionary = w.get("swap", {})
	if not swap.is_empty():
		var into := {}
		for r: String in def.get("in", {}):
			if swap.has(r):
				into[str(swap[r][0])] = float(def["in"][r]) * float(swap[r][1])
			else:
				into[r] = def["in"][r]
		def["in"] = into
	if w.has("out"):
		def["out"] = w["out"]
	if w.has("cycle"):
		def["cycle"] = w["cycle"]
	_both[id] = [w, def]
	return def

## Is everything the better way swaps in lying in the workshop's own stock, enough for a batch?
func _at_hand(b: Game.Bld) -> bool:
	var a := alts(b)
	var swap: Dictionary = table[b.id].get("swap", {})
	for r: String in swap:
		var with := str(swap[r][0])
		if a.has(with) and g.stock_of(b, with) < float(a[with]) - 0.01:
			return false
	return true

## The recipe this workshop works by now: D.B's own entry (the very same Dictionary), or the better one. A batch
## under way keeps the way it was begun with; between batches the better way is taken when its goods are at hand.
func recipe(b: Game.Bld) -> Dictionary:
	if not table.has(b.id) or not on():
		return D.B[b.id]
	if not open(b):
		return D.B[b.id]
	var swaps: bool = not (table[b.id].get("swap", {}) as Dictionary).is_empty()
	if swaps and b.prog > 0.0:
		return _better(b.id) if b.better else D.B[b.id]
	if swaps and not _at_hand(b):
		return D.B[b.id]
	return _better(b.id)

## Is the workshop on its better way just now?
func better(b: Game.Bld) -> bool:
	return table.has(b.id) and recipe(b) != D.B[b.id]

## A batch begins (Game.use_inputs): the way it is begun with is the way it is finished.
func begin(b: Game.Bld) -> void:
	b.better = better(b)

## What the better way of this workshop still wants: goods that are not at hand, or the building that must stand.
## Empty when it has no better way, or is working by it. For the building's panel.
func lacking(b: Game.Bld) -> Array[String]:
	var out: Array[String] = []
	var w := of(b.id)
	if w.is_empty() or better(b):
		return out
	if w.has("needs") and g.built(str(w["needs"])) == 0:
		out.append(str(w["needs"]))
		return out
	if w.has("manned") and not manned(str(w["manned"])):
		out.append(str(w["manned"]))
		return out
	var a := alts(b)
	var swap: Dictionary = w.get("swap", {})
	for r: String in swap:
		var with := str(swap[r][0])
		if a.has(with) and g.stock_of(b, with) < float(a[with]) - 0.01:
			out.append(with)
	return out
