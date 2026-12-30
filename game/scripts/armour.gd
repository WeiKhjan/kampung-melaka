class_name Armour
extends RefCounted
## Warriors' armour: the sets of hide armour the Armourer's Shed makes (the good "baju_kulit") and the few plated coats
## a ship may bring from across the sea.
##
## They are kept by COUNT, as the kerises are (Game.armed): so many sets worn, so many coats. The best goes to the first
## warriors in line, and that is all the save knows. Who wears what (Agents.Unit.gear) follows from it (settle).
##
## What it is worth: a quarter more strength in hide armour, half more in a coat (D.ARMOUR_ATK). A warrior who would be
## wounded stays on their feet: the set of hide armour is used up by it, a coat turns one such blow in each fight and
## lasts. Raids and tigers are exactly as strong as they were, and a kampung without armour plays as it always did.
## A short run of Cabaran knows nothing of it. Nothing here draws from the game's luck.

const SET := "baju_kulit"    # a good like any other: made, stored, sold, worn
const COAT := "baju_laut"    # no good of the stores: a ship's deal hands it straight to a warrior
const KINDS := ["pendekar", "pendekar_kulit", "pendekar_zirah"]   # what they look like in cloth, in hide armour, in a coat

var g: Game
var worn := 0    # sets of hide armour on warriors
var coats := 0   # plated coats the kampung owns (they are not used up)
var fit: ArmourScene.Fit   # a warrior is being fitted at the shed just now (armour day); null = nobody

func _init(game: Game) -> void:
	g = game

func clear() -> void:
	worn = 0
	coats = 0
	fit = null

# ---------- the numbers ----------

## Coats that are on somebody (an arena torn down leaves them waiting for the next warriors).
func coated() -> int:
	return mini(coats, g.troops)

## Warriors who wear armour of either kind.
func count() -> int:
	return 0 if g.run != null else mini(worn + coated(), g.troops)

## Fewer warriors than sets (or a coat has taken the place of one): what nobody wears goes back to the stores.
func fit_count() -> void:
	while worn > 0 and worn + coated() > g.troops:
		worn -= 1
		g.res[SET] = float(g.res[SET]) + 1.0

## The arena's card: hide armour once the kampung knows it, coats once it has one (what is missing is not spoken of).
func rows() -> Array:
	var out: Array = []
	if g.run != null:
		return out
	if worn > 0 or g.good_known(SET):
		out.append(g._row(SET, "%d/%d" % [worn, g.troops], "", "tip_worn"))
	if coats > 0:
		out.append(g._row(COAT, "%d/%d" % [coated(), g.troops], "", "tip_coats"))
	return out

# ---------- the save ----------

func save_into(d: Dictionary) -> void:
	if worn > 0:
		d["worn"] = worn
	if coats > 0:
		d["coats"] = coats

func load_from(d: Dictionary) -> void:
	clear()
	if g.run != null:
		return
	worn = clampi(_whole(d.get("worn")), 0, 99)   # (more than there are warriors: fit_count sends the rest to the stores)
	coats = clampi(_whole(d.get("coats")), 0, D.COATS_MOST)

static func _whole(v: Variant) -> int:
	return int(v) if typeof(v) in [TYPE_INT, TYPE_FLOAT] else 0

# ---------- the ship's coat ----------

## Now and then a ship has a coat from across the sea among its goods. It is one more line on the list, nothing says it
## is there, and it is the day that decides, not the dice (the other deals stay what they would have been).
func offer(deals: Array) -> void:
	if g.run != null or g.istana_lvl() < D.COAT_PALACE or coats >= mini(D.COATS_MOST, g.troops) or not rare(g.day):
		return
	deals.append({"give": {"emas": D.COAT_GOLD}, "get": {COAT: 1}, "done": false})

static func rare(day: int) -> bool:
	return absi(hash("coat %d" % day)) % 4 == 0

func bought(_pel: Game.Bld) -> void:
	coats = mini(coats + 1, D.COATS_MOST)
	fit_count()
	if g.agents != null:
		settle(g.agents)
	g.toast.emit(L.t("coat_bought"), 2)

# ---------- who wears what ----------

## Something other than before on this warrior, and the strength that goes with it.
func _give(u: Agents.Unit, gear: int) -> void:
	if u.gear == gear:
		return
	u.atk *= (1.0 + float(D.ARMOUR_ATK[gear])) / (1.0 + float(D.ARMOUR_ATK[u.gear]))
	u.gear = gear
	u.turned = false

## The counts laid on the warriors: coats to the first in line, hide armour to the next. Whoever has the right thing on
## keeps it; one who is given a coat passes the hide armour on.
func settle(a: Agents) -> void:
	var most := a.guards.size() if g.run == null else 0
	_deal(a, 2, mini(coats, most))
	_deal(a, 1, clampi(worn, 0, most - mini(coats, most)))
	for u in a.guards:
		if u.node.has_meta(ArmourScene.GEAR):
			u.node.set_meta(ArmourScene.GEAR, -1)   # (Agents.sync has just given the right hand its own again)

func _deal(a: Agents, gear: int, want: int) -> void:
	var have := 0
	for u in a.guards:
		have += int(u.gear == gear)
	for k in range(a.guards.size() - 1, -1, -1):   # too many: the last in line take theirs off
		if have > want and a.guards[k].gear == gear:
			_give(a.guards[k], 0)
			have -= 1
	for u in a.guards:
		if have < want and u.gear < gear:
			_give(u, gear)
			have += 1

## Twice a second: a set in the stores is for the first in line who has nothing on. They walk over to the Armourer's Shed
## and are fitted there (ArmourScene); with no shed, or with raiders in sight, they simply take it, as they take up a keris.
func tick(_dt: float) -> void:
	if g.run != null or g.agents == null:
		return
	var a := g.agents
	if a.foes.is_empty():
		for u in a.guards:
			u.turned = false
	if fit != null and (not a.guards.has(fit.u) or not g.blds.has(fit.b)):
		_let_go(a)
	if fit != null or float(g.res[SET]) < 1.0:
		return
	var u := next(a)
	if u == null:
		return
	var b := ArmourScene.shed(g)
	if b == null or not a.foes.is_empty():
		put_on(u)
	elif g.sky.night < 0.3 and ArmourScene.may_go(a, u):
		fit = ArmourScene.begin(a, u, b)

## Armour day leads this warrior's steps (Agents._guard). Raiders, or nobody at the shed for long: they take the set and go.
func leads(a: Agents, u: Agents.Unit, dt: float) -> bool:
	if fit == null or fit.u != u:
		return false
	if u.gr > 0.0 and a.foes.is_empty():
		return false   # (a word with a passer-by; then on)
	if u.state == "fit" and a.foes.is_empty() and ArmourScene.lead(a, fit, dt):
		return true
	put_on(u)
	_let_go(a)
	return false

func _let_go(a: Agents) -> void:
	ArmourScene.done(a, fit)
	fit = null

## The first in line who has nothing on and is fit.
func next(a: Agents) -> Agents.Unit:
	if worn + coated() >= g.troops:
		return null
	for u in a.guards:
		if u.gear == 0 and u.state != "recover":
			return u
	return null

## A set from the stores onto this warrior.
func put_on(u: Agents.Unit) -> void:
	if u.gear != 0 or float(g.res[SET]) < 1.0:
		return
	g.res[SET] = float(g.res[SET]) - 1.0
	worn += 1
	_give(u, 1)
	g.floater.emit(Vector3(u.pos.x, 1.0, u.pos.y), "+1", SET)
	g.changed.emit()

# ---------- the blow ----------

## A blow that would have struck this warrior down (Agents._die). True: what they wear has taken it and they fight on.
func takes_blow(a: Agents, u: Agents.Unit) -> bool:
	if g.run != null or u.role != "pendekar" or u.gear == 0 or u.state == "recover":
		return false
	if u.gear == 2:
		if u.turned:   # (one in each fight: the next one wounds, and the coat is kept)
			return false
		u.turned = true
	else:
		ArmourScene.fall(a, u)
		_give(u, 0)
		worn = maxi(0, worn - 1)
		g.floater.emit(Vector3(u.pos.x, 1.0, u.pos.y), "-1", SET)
		g.changed.emit()
	u.hp = u.hp_max * 0.5
	return true
