class_name Game
extends Node3D
## The simulation: resources, buildings, villagers' jobs, quests, events and saving.

signal changed
signal toast(text: String, kind: int)
signal spot(text: String, kind: int, where: Callable)   # the same, of something to go and see: where() is the place now (Vector3.INF: gone)
signal floater(pos: Vector3, text: String, kind: String)
signal ship_changed
signal alert(on: bool)
signal drama(where: Callable, secs: float)   # a moment the whole kampung is part of (a fire, a flood, the relief after): the camera goes close and holds
signal celebrate
signal sound(name: String, at: Vector3)
signal dying(u)   # somebody is about to be taken out of the kampung for good (Hayat.die)
signal passed(rec: Dictionary, led: bool, told: bool)   # ...and has died: their life as it stood, whether the player walked as them, whether it is to be told
signal run_over              # the short run has ended, won or lost (Cabaran)
signal finished(b: Bld)   # a building, or its next level, has just been completed by the villagers  # site
signal stirred(b: Bld)    # something new stands there: placed, raised, moved or mended (Feel gives it a little bounce)
signal gathered(at: Vector3, goods: Dictionary, from: Variant)   # the player has gathered these with their own hands; from: a Bld, a Node3D or null (Feel)

const SAVE_PATH := SaveFile.PATH
static var SAVE_OFF := false
const RATES := D.PRICE   # what a ship pays for one unit of each good

class Bld:
	var uid := 0
	var id := ""
	var lvl := 1
	var i := 0
	var j := 0
	var rot := 0.0
	var flip := false         # built mirrored, left for right (Game.mirrored); its own plan and coordinates stay the same
	var turn := 0             # quarter turns the player has given it (0..3); waterside buildings turn by themselves instead
	var off := false          # stand: the player sent the last worker away: nobody goes there on their own
	var cut := Rect2()        # stand: the ground whose plants are gone (a pier's runs out over the water)
	var laid := 1             # the day its roof was laid: built, raised a level or mended (Look: how old its leaf and wood look)
	var variant := 0          # the look; for pieces that join up, their neighbours are packed above it (ModelsDecor.pack)
	var prog := 0.0
	var better := false       # the batch under way was begun the better way (Ways)
	var workers := 0          # villagers the player has put to work here
	var pref: Array[String] = []   # the communities the player wants at work here ([] = anybody): see Agents._dedicate
	var slots := 0            # worker places at this level
	var active := 0           # how many of them are at their posts right now (counted by Agents every frame)
	var manned := 0           # the same as it stood at the end of the last frame (while `active` is being counted afresh, read this)
	## Is anybody at their post here? Safe to ask at any moment of a frame.
	func staffed() -> bool:
		return active > 0 or manned > 0
	var eff := 0.0            # the same, each counted with their own pace (1.0, more for the faithful)
	var guests: Array = []    # evening visitors and patients, by place (Agents.Unit or null); kept by Agents
	var from: Bld             # the store its ingredients are fetched from
	var fetch_t := 0.0        # seconds until its workers look again for something to fetch
	var sold := 0.0           # gold taken from visitors since dawn (warung, bazaar)
	var res := 0              # residents, for a house
	var stock := {}             # goods kept at the building itself: {resource id: amount} (finished goods waiting for pickup; later, ingredients)
	var idle_reason := ""       # why nothing is being made right now: "" | no_worker | asleep | no_input | stock_full | store_full | no_tree
	var hint := ""              # what would make it run better while it works: "" | hungry | far | no_road
	var drop: Bld             # where its goods are carried: the palace or the nearest granary
	var trip := 0.0           # seconds, one way, to that drop-off
	var road := false         # a path tile touches it
	var del_day := 0.0        # delivered to storage since dawn
	var del_avg := -1.0       # delivered per minute over recent days (-1: no day on record yet)
	var tree := Vector2i(-1, -1)   # lumber camp: the tile of trees being cut
	var no_tree := false      # lumber camp: nothing left to fell within reach
	var node: Node3D
	var mesh: MeshInstance3D
	var rice: MultiMeshInstance3D
	var fruit: MultiMeshInstance3D   # chilli farm, spice garden: what hangs on the bushes (D.FRUIT)
	var rice_stage := -1
	var cd := 0.0
	var boost := 0.0
	var woe := ""             # what has befallen it: "" | flood | fire | scorch | mend (Hazard); nothing is made meanwhile
	var woe_t := 0.0          # seconds of mending left
	var silt := 0.0           # days for which a field the flood covered bears more
	var leaves: Array = []    # a family house: the two leaves of its door (MeshInstance3D), which swing
	var trims: Array = []     # its small parts that are drawn by themselves: those leaves, the shade under it, the glow of its lamps (FarTown)
	var ajar := 0.0           # how far they stand open, 0..1
	var ajar_t := 0.0         # seconds for which somebody still holds them open
	var unit_at := -1         # what SiteStock.unit and good gave when nothing had changed since (Game.stamp)
	var unit_n := 0.0
	var unit_r := ""
	func w() -> int:          # tiles taken on the map, along x and z
		return D.B[id]["w"] if turn % 2 == 0 else D.B[id]["d"]
	func d() -> int:
		return D.B[id]["d"] if turn % 2 == 0 else D.B[id]["w"]
	func plan() -> Vector2:   # the same in the building's own frame, however it is turned
		return Vector2(D.B[id]["w"], D.B[id]["d"])
	func center() -> Vector3:
		return Vector3(i + w() * 0.5, 0, j + d() * 0.5)

var terrain: Terrain
var sky: DaySky
var made := 0                # buildings whose model was set up so far (FarTown)
var agents
var fest   # the calendar and its stage  # fest
var sports   # the sports places and Sports Day's book
var boats  # the boatman's boat at every landing: rounds on the water, and across to another landing
var market_raft   # the bamboo raft of the market evenings
var grid := AStarGrid2D.new()
var orders = Later.of("orders").new(self)   # what people ask for now and then
var bonds = Later.of("bonds").new(self)     # the player's own villager: friends, errands, places seen
var works = Later.of("site").new(self)     # what is being built (see Works)  # site
var piles = Later.of("site_stock").new(self)  # the goods lying at the work sites, and what asks for them (see SiteStock)
var homewater = Later.of("home_water").new(self)  # every household's water jar, and who goes to fill it (see HomeWater)
var ways = Later.of("ways").new(self)       # the better way of working: beams for logs, and what the later chains bring (see Ways)
var album = Later.of("album").new(self)     # small photographs of its special moments, which the game keeps by itself (Album, AlbumWatch)
var firsts = Later.of("firsts").new(self)   # the first beam, the first charcoal, the first block of tin: a note and a glance, once (see Firsts)
var haz = Later.of("hazard").new(self)      # the long rain, the flood and the lightning
var tours: Tours                 # the visitors who come to walk the route of the place (see Tours)
var glim = Later.of("glimmer").new(self)    # the lights of the kampung on the water after dark

var res := {}
var stamp := 0                # goes up with every step and whenever goods, hands or recipes change: what has been worked out holds as long as it stands still
var cap := 250
var blds: Array[Bld] = []
var occ := {}
var under := {}               # Vector2i -> the path that runs on beneath a gate or an archway
var beauty := 0.0             # what the decorations are worth together (D.B "beauty")
var peace := false            # peaceful (the player's choice in the settings): never any raids or tigers
var santai := true            # easy-going (the player's choice in the settings): nobody ever leaves for hunger or want of a bed
var run: Cabaran              # the short run being played (null: the player's own kampung, which has no end)
var walk_mul: float:          # how much faster than usual people walk (a short run on a larger land, see Cabaran.RULES)
	get: return _walk_mul if run != null else 1.0
var _walk_mul: float = Cabaran.RULES["walk"]
var story              # the kampung's name, chronicle, book, treasures and milestones, and the year of the winds
var court              # the Sultan in the kampung on his birthday, and walking as him (never in a Cabaran run)
var outing            # the litter and the royal elephant on feast days (never in a Cabaran run)
var customs          # everyday manners between two people: who greets whom how (not in the save, but for what has been seen)
var selling           # who goes shopping, and who keeps the shops on a feast day (not in the save)
var stall         # the cloth stall: who buys a set of clothes there, and what it does for the kampung (not in the save)
var hayat              # everybody's road through life: their crossroads, what they took on, what came of it
var kisah              # the kampung's own story in six chapters, with a beginning and an end
var finds              # what the player has caught and found with their own hands, and what lies about today
var water          # play in the water of a free afternoon: at the pool, on the beach, in a shallow of the river
var day_life         # first light, the rest at noon, lamps lit one by one, the fire of an evening
var felling          # how a tree comes down, for the woodcutters and for the player's own villager
var logs           # the logs of felled trees, until the woodcutters have carried them off
var repave            # rearranging the town: the paths taken up and kept, until they are laid again
var moving            # more ways of carrying, the buffalo sledge and the log raft (never in a Cabaran run)
var next_uid := 1
var pop := 4
var pop_cap := 0
var free_pop := 0             # villagers with no job (idle)
var homeless := 0             # villagers with no bed
var cleared := {}             # Vector2i -> seconds until the felled trees grow back
var planted := {}             # Vector2i -> true: a clearing the foresters have set with saplings (it grows back much sooner)
var tree_hp := {}             # Vector2i -> loads of logs left in a tile of trees that is being cut
var _old_n := Terrain.N       # size of the land the save being loaded was made on
var marked := {}              # Vector2i -> true: jungle the player wants cleared for good
var opened := {}              # Vector2i -> true: tiles that were jungle and are meadow now
var troops := 0
var troop_cap := 0
var train_t := -1.0
var heroes := {}
var quest := 0
var quest_ok := false
var guide := ""               # the step of the first guide this kampung is at (Tutor); "": none
var guide_me := ""            # ...and of the one to living here as a villager (TutorWalk): "" not spoken of yet, "wait" due, a step, "done"
var stats := {"hunts": 0, "tigers": 0, "trades": 0, "raids": 0, "upgrades": 0, "meals": 0, "keris": 0, "served": 0, "cured": 0}
var comm := {}                # villagers by community: {community id: count}; the counts add up to pop
var tcomm := {}               # how many of each community are warriors
var armed := 0                # warriors who carry a keris
var armour = Later.of("armour").new(self)   # hide armour and plated coats: how many are worn, who wears them, how they are put on
var needs := {}               # the six needs (D.NEEDS), each 0..1; refreshed a few times a second
var happy := 50.0             # happiness, 0..100
var harmony := 0              # how many communities have their place of worship standing
var fx := {}                  # effects of the places of worship in force: {effect: amount} (see D.EFFECT)
var svc := {}                 # service capacity by need: {need: villagers looked after}
var sick := 0                 # villagers who are ill right now (counted by Agents)
var welcomed := {}            # communities that have been told they are welcome (so each is announced once)
var _need_t := 0.0
var _sick_t := 0.0
var _arrive_t := 0.0
var meal_share := 0.0      # share of the food eaten lately that was cooked meals (0..1)
var _train_keris := false
var seri := 0
var day := 1
var hungry := false
var ship := {}
var ship_cd := 50.0
var raid_cd := 200.0
var spirit_day := -1          # until the end of this day the kampung is glad of having stood together (Hazard)
var kancil_cd := 90.0
var tiger_cd := -1.0
var was_night := false
var _grow_t := 0.0
var _tax_acc := 0.0
var _tax_t := 0.0
var _food_acc := 0.0
var _save_t := 0.0
var _save_at := Luck.ms()
var _save_due := true    # something may have changed since the last of those saves
var _quest_t := 0.0
var _full_t := 0.0
var _hungry_t := 0.0
var _starve_t := 0.0
var _homeless_t := 0.0
var _warn_t := 0.0
var _clear_t := 0.0
var offline_gain := {}
var won := false
var loading := false
var settled := false   # a place has been chosen: only then is there something to save
var kid := ""          ## which kampung this is: its own for good, so that a copy of it is known for one (Shelf)
var saved_at := 0.0    ## when the save this kampung was read from was written (0: a new one)

## A rule of the short run being played; in the player's own kampung the usual number.
func rule(k: String, usual := 1.0) -> float:
	return run.rule(k, usual) if run != null else usual

## How many loads a kill comes home in. A short run is measured against kills carried off whole, in one.
func cuts(kind: String) -> int:
	return 1 if run != null else D.cuts(kind)

## How much one load of timber is. On a short run on a land larger than the 48 tiles its tasks were timed on, the
## woods are that much farther from the stores, and a load is that much bigger (see Cabaran.RULES, "walk").
func load_mult(b: Bld) -> float:
	return _walk_mul if run != null and D.B[b.id].get("fell", false) else 1.0

## The tasks set: the kampung's long list, or the short run's own.
func tasks() -> Array:
	return run.tasks if run != null else D.QUESTS

func istana_lvl() -> int:
	for b in blds:
		if b.id == "istana":
			return b.lvl
	return 1

func find(id: String) -> Bld:
	for b in blds:
		if b.id == id:
			return b
	return null

## How many there are of a kind, those still being built included (built(): only what stands).
func count(id: String) -> int:
	return built(id) + works.pending(id)   # site

func built(id: String) -> int:
	var n := 0
	for b in blds:
		if b.id == id:
			n += 1
	return n

## Is this building still there, finished or not?  # site
func stands(b: Bld) -> bool:
	return blds.has(b) or works.is_site(b)

func hero_lvl(h: String) -> int:
	return int(heroes.get(h, 0))

func hero_bonus(h: String) -> float:
	return hero_lvl(h) * float(D.HEROES[h]["per"]) * 0.01

func setup(t: Terrain, s: DaySky) -> void:
	terrain = t
	sky = s
	grid.region = Rect2i(0, 0, Terrain.N, Terrain.N)
	grid.cell_size = Vector2(1, 1)
	grid.offset = Vector2(0.5, 0.5)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	agents = Agents.new()
	agents.g = self
	add_child(agents)
	story = Story.new(self)
	hayat = Hayat.new(self)
	customs = Later.of("customs").new(self)
	selling = Later.of("market").new(self)
	stall = Later.of("cloth_stall").new(self)
	court = Later.of("court").new()
	court.setup(self)
	add_child(court)
	outing = Later.of("outing").new()
	outing.setup(self)
	add_child(outing)
	kisah = Later.of("kisah").new(self)
	finds = Finds.new(self)
	felling = Later.of("felling").new(self)
	add_child(felling)
	logs = LyingLogs.new(self)
	add_child(logs)
	repave = Repave.new(self)
	add_child(repave)
	moving = Later.of("moving").new(self)
	add_child(moving)
	fest = Later.of("festival").open(self)  # fest
	sports = Later.of("sports").open(self)
	water = Later.of("water_play").open(self)
	day_life = Later.of("day_life").open(self)   # what each hour of the day looks like
	boats = Later.of("boat_trips").open(self)
	market_raft = Later.of("market_raft").open(self)
	tours = Tours.new(self)     # visitors and the route they walk
	add_child(tours)
	add_child(FarTown.new(self))
	settled = load_game()
	if not settled:
		new_game()
	recompute()

func new_game() -> void:
	kid = Shelf.new_id()
	saved_at = 0.0
	works.clear()   # site
	for b in blds.duplicate():
		_unseat(b)
		_remove_node(b)
	blds.clear()
	occ.clear()
	piers.clear()   # boats
	terrain.ferry.clear()
	terrain.mark_ferry()
	_reach_old = true
	under.clear()
	peace = D.PEACE_DEFAULT
	orders.clear()
	bonds.clear()
	res = {"padi": 80.0, "ikan": 20.0, "daging": 0.0, "kayu": 120.0, "rempah": 0.0, "emas": 40.0, "air": 20.0}   # (tavern: a little water to begin with)
	for r: String in D.RES:   # every resource in data.gd exists in the stores
		if not res.has(r):
			res[r] = 0.0
	_regrow_all()
	hungry = false
	_starve_t = 0.0
	_homeless_t = 0.0
	pop = 4
	troops = 0
	train_t = -1.0
	heroes = {"timah": 1}
	quest = 0
	quest_ok = false
	guide = ""
	stats = {"hunts": 0, "tigers": 0, "trades": 0, "raids": 0, "upgrades": 0, "meals": 0, "keris": 0, "served": 0, "cured": 0}
	comm = {founder(): pop}
	tcomm = {}
	armed = 0
	armour.clear()
	welcomed = {}
	firsts.clear()
	album.clear()
	sick = 0
	day = 1
	won = false
	ship = {}
	santai = true   # a new kampung is easy-going unless the player says otherwise
	run = Cabaran.take()
	if run != null:   # a short run: fuller stores, and nobody is easy-going
		for r: String in Cabaran.kit():
			res[r] = float(Cabaran.kit()[r])
		santai = false
		peace = false
	story.begin()
	sports.load_from({})
	boats.clear()
	market_raft.clear()
	hayat.clear()
	piles.clear()
	homewater.clear()
	customs.clear()
	selling.clear()
	stall.clear()
	court.clear()
	outing.clear()
	kisah.clear()
	finds.clear()
	# what else belonged to the kampung before this one: its trees half down, its weather, its scholars, whoever was on the way
	felling.reset()
	water.clear()
	day_life.clear()
	moving.clear()
	logs.clear()
	plan_q.clear()
	plan_n = 0
	repave.clear()
	haz.load_from(null)
	studies = {}
	study_now = ""
	spirit_day = -1
	meal_share = 0.0
	_tax_acc = 0.0
	_food_acc = 0.0
	ship_cd = 50.0
	raid_cd = 200.0
	kancil_cd = 90.0
	tiger_cd = -1.0
	was_night = false
	loading = true
	for id: String in ["istana", "rumah"]:
		var at: Array = Terrain.site()[id]
		place(id, at[0], at[1], true)
	loading = false

# ---------- resources ----------

func afford(cost: Dictionary) -> bool:
	for k: String in cost:
		if float(res.get(k, 0.0)) < float(cost[k]):
			return false
	return true

func pay(cost: Dictionary) -> void:
	for k: String in cost:
		res[k] = float(res[k]) - float(cost[k])
	changed.emit()

func add(r: String, n: float, at = null) -> float:
	var before: float = res[r]
	var after := before + n
	if r != "emas" and after > cap:
		after = maxf(before, float(cap))
		if _full_t <= 0.0:
			_full_t = 90.0
			toast.emit(L.t("storage_full"), 1)
	res[r] = after
	stamp += 1
	var got := after - before
	if at != null and got >= 1.0:
		floater.emit(at, "+%d" % int(round(got)), r)
	return got

## What a cost of building, raising, laying or mending takes out of the stores right now: hewn timber first where
## logs are asked (Ways.bill). The cost itself in a kampung that has no beams to spare.
func bill(cost: Dictionary) -> Dictionary:
	return ways.bill(cost)

## What one more of these would take out of the stores right now: its bill, or nothing for a path while paving is kept.
func price(id: String) -> Dictionary:
	return repave.road_cost() if id == "jalan" else bill(D.cost(id, 0))

## Everything edible in the stores, in units of raw food (a cooked meal counts for D.MEAL_FEEDS).
func food() -> float:
	var n := float(res["makanan"]) * D.MEAL_FEEDS
	for r: String in D.FOOD:
		n += float(res[r])
	return n

# ---------- placement ----------

## The two leaves of a family house's door, each on its own hinge so that it can swing (Agents opens and shuts them).
func _hang_doors(b: Bld) -> void:
	var store := b.id != "rumah"   # carry: a store's doors hang and swing the same way (StoreDoor)
	var dd := StoreDoor.door(b.id) if store else Models.rumah_door(b.lvl, b.variant)
	var wide := float(dd["w"]) if store else Models.DOOR_W
	for s: float in [-1.0, 1.0]:
		var leaf := MeshInstance3D.new()
		leaf.mesh = StoreDoor.leaf_mesh(b.id, b.lvl) if store else Models.mesh("door_leaf", b.lvl, b.variant % 3)
		leaf.position = Vector3(float(dd["x"]) - s * wide * 0.5, dd["y"], float(dd["z"]) + 0.028)
		leaf.set_meta("side", s)
		leaf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.node.add_child(leaf)
		b.leaves.append(leaf)
		b.trims.append(leaf)
	swing(b)

## Set the leaves to where `ajar` says: shut across the doorway, or folded back against the wall outside.
func swing(b: Bld) -> void:
	for leaf: MeshInstance3D in b.leaves:
		var s: float = leaf.get_meta("side")
		leaf.rotation.y = (0.0 if s > 0.0 else PI) - s * b.ajar * DOOR_SWING   # the left leaf is hinged on the left, the right one on the right; both swing outward

const DOOR_SWING := 1.9     # radians a leaf turns from shut to open

## How far a building's lamps and windows throw their light at night (0: it has none).
const GLOW := {"istana": 3.4, "rumah": 2.0, "kedai": 2.6, "pelita": 1.7, "gelanggang": 2.4, "pelabuhan": 2.6, "menara": 1.3, "gudang": 1.8, "balak": 1.6, "pemburu": 1.7, "jeti": 1.6, "taman": 1.5, "kandang": 1.6, "kebun": 1.8,
	"warung": 2.2, "pasar": 3.0, "balai": 3.4, "masjid": 2.6, "tokong": 2.6, "kuil": 2.6, "kaamatan": 2.4, "gawai": 2.4, "tukang": 1.8, "bangsal": 1.6, "busut": 1.4, "pondok_serat": 1.4, "tenun": 1.9, "celup": 1.6, "relau": 2.0, "zirah": 1.8, "gerai_kain": 1.6, "sinseh": 1.9, "chetti": 2.0, "lihing": 1.8, "kedai_tuak": 2.6,
	"tabib": 1.7, "hospital": 2.4, "sekolah": 1.8, "rumah_panjang": 2.6}

static func glow_of(id: String) -> float:
	return GLOW.get(id, ModelsDecor.CATALOGUE.get(id, {}).get("glow", 0.0))

func door(b: Bld) -> Vector2:
	var w := b.w()
	var d := b.d()
	var cands: Array[Vector2] = []
	if b.turn > 0:   # turned by the player: the same doors, carried round with it
		var pl := b.plan()
		var own: Array[Vector2] = []
		if D.B[b.id].has("door"):
			own.append(Vector2(D.B[b.id]["door"][0], D.B[b.id]["door"][1]))
		if b.id == "kedai":
			own.append(Vector2(pl.x + 0.45, pl.y * 0.5))
		own.append_array([Vector2(pl.x * 0.5, pl.y + 0.45), Vector2(pl.x + 0.45, pl.y * 0.5), Vector2(-0.45, pl.y * 0.5), Vector2(pl.x * 0.5, -0.45)])
		for q in own:
			cands.append(agents._world(b, q.x, q.y))
	elif D.B[b.id].has("door"):
		var dr: Array = D.B[b.id]["door"]
		cands.append(Vector2(b.i + float(dr[0]), b.j + float(dr[1])))
	if b.id == "kedai" and b.turn == 0:
		cands.append(Vector2(b.i + w + 0.45, b.j + d * 0.5))
	if b.rot != 0.0 and b.turn == 0:
		cands.append(Vector2(b.i + w * 0.5, b.j - 0.45))
		cands.append(Vector2(b.i + w + 0.45, b.j + d * 0.5))
	cands.append(Vector2(b.i + w * 0.5, b.j + d + 0.45))
	cands.append(Vector2(b.i + w + 0.45, b.j + d * 0.5))
	cands.append(Vector2(b.i - 0.45, b.j + d * 0.5))
	cands.append(Vector2(b.i + w * 0.5, b.j - 0.45))
	for dry: float in [0.1, -99.0]:   # stand: rather a side where the shore is not right at the step
		for c in cands:
			var t := Vector2i(int(floor(c.x)), int(floor(c.y)))
			if terrain.walkable(t.x, t.y) and not is_solid(t) and (Terrain.water_dist(c.x, c.y) > dry or terrain.bridge.has(t)):
				return c
	# stand: shut in on every side, by neighbours or the sea: the nearest free ground, rather than out in the water
	var mid := Vector2(b.i + w * 0.5, b.j + d * 0.5)
	var best := cands[0]
	var near := 99.0
	for z in range(b.j - 3, b.j + d + 3):
		for x in range(b.i - 3, b.i + w + 3):
			var c := Vector2(x + 0.5, z + 0.5)
			var far := c.distance_to(mid)
			if far < near and terrain.walkable(x, z) and not is_solid(Vector2i(x, z)) and Terrain.water_dist(c.x, c.y) > 0.15:
				near = far
				best = c
	return best

func is_solid(t: Vector2i) -> bool:
	if not occ.has(t):
		return false
	var b: Bld = occ[t]
	return b.id != "jalan" and b.id != "sawah" and b.id != "pangkalan" and not D.passable(b.id)   # (boats: one walks across a landing to its boats)

## The path on a tile, also where it runs on beneath a gate or an archway (null if there is none).
func road_at(t: Vector2i) -> Bld:
	var b: Bld = under.get(t, occ.get(t, null))
	return b if b != null and b.id == "jalan" else null

## Tiles a building takes with so many quarter turns.
static func size_of(id: String, turn: int) -> Vector2i:
	var sz := D.size(id)
	return sz if turn % 2 == 0 else Vector2i(sz.y, sz.x)

func can_place(id: String, i: int, j: int, ignore: Bld = null, turn := 0) -> String:
	var sz := size_of(id, turn)
	var def: Dictionary = D.B[id]
	if D.tool(id):
		return "" if marked.has(Vector2i(i, j)) or terrain.can_open(i, j) else "mark_no"
	if def.get("ore", false):
		if not ore_ok(i, j, ignore):
			return "need_ore"
		return "" if _in_reach(id, i, j, sz, ignore) else "need_boat"
	var wild := false   # ground that counts as jungle although no tree stands on it
	for dj in sz.y:
		for di in sz.x:
			var t := Vector2i(i + di, j + dj)
			if not terrain.buildable(t.x, t.y):
				if not terrain.can_open(t.x, t.y):
					return "cant_place"
				if terrain.standing(t.x, t.y):
					return "need_clear"   # a tree: the Clear Land tool takes it away
				wild = wild or not terrain.is_cleared(t.x, t.y)
			if D.spans(id) and occ.has(t) and occ[t].id == "jalan":
				continue   # a gate or an archway may stand over a path
			if occ.has(t) and occ[t] != ignore:
				return "cant_place"
	if wild and not _by_open(i, j, sz):
		return "need_clear"   # a gap in the middle of the forest
	if def.get("sight", false) and not Tours.near_sight(i, j, sz.x, sz.y):
		return "need_sight"   # the Visitors' Lodge: by the sight of the place, nowhere else
	if def.get("water", false):
		var dir := terrain.near_water(i, j, sz.x, sz.y)
		if dir == Vector2i.ZERO:
			return "need_sea" if def.get("sea", false) else "need_water"
		if def.get("sea", false) and (dir != Vector2i(0, 1) or j + sz.y < int(Terrain.SEA_Z) - 1):
			return "need_sea"
		if id == Later.of("moving").LANDING and not moving.landing_ok(i, j):
			return "need_river"
	return "" if _in_reach(id, i, j, sz, ignore) else "need_boat"

## Is there open ground in this plot or right beside it?
func _by_open(i: int, j: int, sz: Vector2i) -> bool:
	for dj in range(-1, sz.y + 1):
		for di in range(-1, sz.x + 1):
			if (di < 0 or di == sz.x) and (dj < 0 or dj == sz.y):
				continue   # only corner to corner
			if terrain.road_ok(i + di, j + dj):
				return true
	return false

## The tiles of a plot on which a tree is in the way.
func in_way(id: String, i: int, j: int, turn := 0) -> Array:
	var sz := size_of(id, turn)
	var out: Array = []
	for dj in sz.y:
		for di in sz.x:
			if terrain.standing(i + di, j + dj):
				out.append(Vector2i(i + di, j + dj))
	return out

## What is built where the forest has been felled, or where only undergrowth was, makes that ground meadow for good.
## (A path leaves a clearing a clearing: lifted, the trees come back.)
func _break_ground(id: String, i: int, j: int, turn: int) -> void:
	if loading or D.tool(id) or D.B[id].get("ore", false):
		return
	var sz := size_of(id, turn)
	for dj in sz.y:
		for di in sz.x:
			var t := Vector2i(i + di, j + dj)
			if terrain.can_open(t.x, t.y) and not terrain.standing(t.x, t.y) and not (id == "jalan" and terrain.is_cleared(t.x, t.y)):
				open_land(t)

## Is this building in the build menu at all? The workshops of the product chains ("chain" in D.B) are not part of
## a short run: its tables are timed without them.
func offered(id: String) -> bool:
	return run == null and Later.of("moving").offers(id) or not D.B[id].has("chain")   # (the Log Landing: only where a river runs)

func can_build(id: String) -> String:
	var def: Dictionary = D.B[id]
	var ist := istana_lvl()
	if D.tool(id):
		return ""
	if Piala.is_trophy(id):   # won in a short run, and put up at home
		if run != null:
			return L.t("trophy_home")
		if Piala.looks(id) == 0:
			return Piala.locked(id)
	if not offered(id):
		return L.t("limit")   # (never seen: such a building is not in the menu of a short run)
	if int(def.get("unlock", 1)) > ist:
		return L.t("need_istana", [def["unlock"]])
	if count(id) >= D.limit(id, ist):
		return L.t("limit")
	if not afford(price(id)):
		return L.t("not_enough")
	return ""

func place(id: String, i: int, j: int, free := false, variant := -1, turn := 0) -> Bld:
	var b := Bld.new()
	b.uid = next_uid
	next_uid += 1
	b.id = id
	b.i = i
	b.j = j
	b.turn = turn
	b.laid = day
	b.variant = variant if variant >= 0 else (0 if D.is_decor(id) else int(D.B[id].get("variant", b.uid % 3)))
	var paid := {}
	if not free and id == "jalan" and repave.from_stock(Vector2i(i, j)):
		b.lvl = repave.lay(Vector2i(i, j))   # paving that was taken up and kept: laid again at its level, for nothing
	elif not free:
		paid = ways.pay(D.cost(id, 0))
	_break_ground(id, i, j, turn)
	_seat(b)
	if not free and not loading and Works.takes(id):   # site: the villagers have to build it first (then _stand)
		works.begin(b, false, paid)
		recompute()
		return b
	return _stand(b, free)

## A building is there: at once for what is put down free of charge, after the villagers' work for the rest.  # site
func _stand(b: Bld, free: bool) -> Bld:
	var id := b.id
	blds.append(b)
	_make_node(b)
	if not loading:
		_rejoin(b)
		stirred.emit(b)
		_fill_jar(b)   # tavern
		# a new work site takes idle villagers straight away; the player can change it afterwards
		b.workers = mini(D.slots(id, b.lvl), free_pop)
		recompute()
		if not free and D.B[id].get("in", {}).has("air"):
			_thirst(true)   # tavern
		if not free and id != "jalan" and not D.is_decor(id):   # (a dozen flower beds need no dozen messages)
			toast.emit(L.t("built", [L.t("b_" + id)]), 0)
			if (id == "menara" or id == "gelanggang") and not peace and built("menara") + built("gelanggang") == 1:
				toast.emit(L.t("guard_on"), 1)   # from now on tigers and pirates may come
		_unlock_heroes()
		_greet_communities()
	return b

## The Seaside Grill has its pit on one side of the deck, the cooks looking across it: with the water to the right (+x) or behind
## (-z) it is built the other way round, or they would show the camera their backs.
static func mirrored(id: String, water: Vector2i) -> bool:
	return id == "ikan_bakar" and (water.x > 0 or water.y < 0)

func _seat(b: Bld) -> void:
	b.rot = b.turn * PI * 0.5
	for dj in b.d():
		for di in b.w():
			var t := Vector2i(b.i + di, b.j + dj)
			var was: Bld = occ.get(t, null)
			if b.id == "jalan" and was != null and D.spans(was.id):   # (a save may list the gate before its path)
				under[t] = b
			else:
				if D.spans(b.id) and was != null and was.id == "jalan":
					under[t] = was
				occ[t] = b
			terrain.set_tufts(b.i + di, b.j + dj, false)
	b.cut = Rect2(b.i, b.j, b.w(), b.d())   # stand
	if D.B[b.id].get("water", false):
		var dir := terrain.near_water(b.i, b.j, b.w(), b.d())
		b.rot = atan2(float(dir.x), float(dir.y))
		b.flip = mirrored(b.id, dir)
		b.cut = b.cut.merge(Rect2(b.cut.position + Vector2(dir), b.cut.size))
	if b.id != "jalan" and not D.flat(b.id):
		terrain.clear_round(b.cut, false)   # stand: a stone at the edge of the next tile would reach into the house
	if D.B[b.id].get("ore", false):
		terrain.set_deposit_used(b.i, b.j, true)
	if b.id == "pangkalan":   # boats
		piers.append(b)
		_lay_ferry()
	elif b.id == "istana":
		_reach_old = true

func _unseat(b: Bld) -> void:
	if b.id != "jalan" and not D.flat(b.id):   # stand
		terrain.clear_round(b.cut, true)
	for dj in b.d():
		for di in b.w():
			var t := Vector2i(b.i + di, b.j + dj)
			if under.get(t, null) == b:
				under.erase(t)
				continue
			occ.erase(t)
			if under.has(t):
				occ[t] = under[t]
				under.erase(t)
			else:
				terrain.set_tufts(t.x, t.y, true)
	if D.B[b.id].get("ore", false):
		terrain.set_deposit_used(b.i, b.j, false)
	if b.id == "pangkalan":   # boats
		piers.erase(b)
		_lay_ferry()

func _make_node(b: Bld) -> void:
	if b.node:
		b.node.queue_free()
	_yard_t = 0.0   # (a house built anew gets its piece back at the next look)
	# the node's own frame is the building's (origin at the corner of its plan), so whatever hangs on it turns with it
	var plan := b.plan()
	var flat := b.id == "jalan" or D.flat(b.id)
	b.node = Node3D.new()
	b.node.rotation.y = b.rot
	if b.flip:
		b.node.scale.x = -1.0
	b.node.position = b.center() - b.node.basis * Vector3(plan.x * 0.5, 0, plan.y * 0.5)
	b.mesh = MeshInstance3D.new()
	if D.joins(b.id):
		b.variant = ModelsDecor.pack(b.variant, join_mask(b.id, b.i, b.j))
	Models.yard_jar = b.id != "rumah" or not homewater.on()   # (a house's water jar is HomeWater's: it shows what is in it. Not on a short run, which plays out to the last step as it always did)
	if D.GRAVES.has(b.id):   # a burial ground is drawn for the way it is turned: nothing tall before its graves (Pusara)
		b.variant = Pusara.variant(b.id, b.turn)
	b.mesh.mesh = Models.mesh(b.id, b.lvl, b.variant)
	Models.yard_jar = true
	b.fruit = null
	if D.FRUIT.has(b.id):
		var bare := Models.bare(b.id, b.lvl)
		var spots: Array = bare[1]
		b.mesh.mesh = bare[0]
		var fm := MultiMesh.new()
		fm.transform_format = MultiMesh.TRANSFORM_3D
		fm.use_colors = true
		fm.mesh = Models.mesh(D.FRUIT[b.id][0])
		fm.instance_count = spots.size()
		b.fruit = MultiMeshInstance3D.new()
		b.fruit.multimesh = fm
		b.fruit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.node.add_child(b.fruit)
	b.mesh.position = Vector3(0, 0.005 if flat else 0.0, 0)
	if flat:
		b.mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.node.add_child(b.mesh)
	b.rice = null
	b.rice_stage = -1
	b.leaves = []
	b.trims = []
	made += 1
	if b.id == "rumah":
		_hang_doors(b)
	elif StoreDoor.has(b.id):
		_hang_doors(b)   # carry: the granary's hatch, the Palace's door
	if b.id == "sawah":
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = Models.mesh("rice")
		mm.instance_count = Paddy.lay(b.lvl).count()
		b.rice = MultiMeshInstance3D.new()
		b.rice.multimesh = mm
		b.rice.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.node.add_child(b.rice)
	Kerbau.settle(self, b)   # the buffalo of a field or a pen
	# contact shade: buildings on land sit in a soft dark patch instead of floating on the grass
	# (and the posts, pots, baskets, walls and stones on it each in one of their own: all in the one mesh)
	var whole: bool = not D.B[b.id].get("water", false) and not b.id in ["jalan", "sawah", "pelita", "kelapa"] and not flat and not D.joins(b.id) \
		and float(b.mesh.mesh.get_meta(&"lies", 0.0)) < plan.x * plan.y * 0.7   # (a plot of trodden earth or grass wears away into the land: no dark rim round it)
	var under := _contact_mesh(b.mesh.mesh, plan, whole) if not b.id in ["jalan", "sawah"] else null   # (there are many fields: no draw more for each)
	if under != null:
		var cs := MeshInstance3D.new()
		cs.mesh = under
		cs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.node.add_child(cs)
		b.trims.append(cs)
	var glow := glow_of(b.id)
	if glow > 0.0:
		var pool := MeshInstance3D.new()
		pool.mesh = _pool_mesh(b.mesh.mesh, plan, glow)
		pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pool.visible = sky.lamps
		pool.add_to_group("lamp_pools")
		b.node.add_child(pool)
		b.trims.append(pool)
	if b.id == "kedai_tuak":   # tavern: its sign, in the language of the game
		b.node.add_child(TavernSign.make(b.lvl, b.rot))
	if b.id == "wayang":   # the play on its screen
		b.node.add_child(WayangShow.make(self, b))
	HallFlag.hang(b)   # the flag of the state, at the Palace and the Great Hall
	add_child(b.node)

# ---------- what stands beside a house ----------
# Every house has in its yard a small piece of its household's own (ModelsShrine.yard): a water jar and a lamp, a
# little Datuk Kong shrine, a tulasi altar, the first stalks of the harvest, a teresang. It is that of the community
# most of the people living there belong to, and changes by itself when they do. Nothing is saved.

var _yard_t := 0.0

## Where the piece stands on the house's own ground (x, z from the corner of its plan).
func _yard_at(b: Bld) -> Vector2:
	if b.id == "rumah":
		return ModelsShrine.YARD_AT[b.variant % 3]
	return ModelsShrine.YARD_LONG if b.id == "rumah_panjang" else Vector2.INF

## Looks at who lives where and puts the right piece beside every house.
func yards() -> void:
	if agents == null:
		return
	var of := {}   # house -> {community: how many of its people}
	for u in agents.folk:
		if u.home != null:
			if not of.has(u.home):
				of[u.home] = {}
			of[u.home][u.comm] = int(of[u.home].get(u.comm, 0)) + 1
	for b in blds:
		var at := _yard_at(b)
		if at == Vector2.INF or b.node == null:
			continue
		var comm := ""
		var most := 0
		var here: Dictionary = of.get(b, {})
		for c: String in D.COMM:   # in the order of the communities: a tie always falls the same way
			if int(here.get(c, 0)) > most:
				most = int(here[c])
				comm = c
		var id := "sisi_" + comm if comm != "" else ""
		var was: Node = b.node.get_node_or_null("yard")
		if (was.get_meta("id") if was != null else "") == id:
			continue
		if was != null:
			b.node.remove_child(was)
			was.queue_free()
		if id == "":
			continue
		var m := MeshInstance3D.new()
		m.name = "yard"
		m.set_meta("id", id)
		m.mesh = Models.mesh(id)
		m.position = Vector3(at.x, 0, at.y)
		b.node.add_child(m)
		Smoke.hang(m, m.mesh, false)

## The community whose piece stands beside this house ("" for none).
func yard_of(b: Bld) -> String:
	var n: Node = b.node.get_node_or_null("yard") if b.node != null else null
	return str(n.get_meta("id")).trim_prefix("sisi_") if n != null else ""

## The soft shade under a building lies on the grass, beneath every floor a building brings (theirs begin at 0.004), and the light
## of its lamps between two heights nobody lays a floor at. In one plane with a floor the two flicker as the view moves
## (tools/test_buildings.gd looks at it).
const CONTACT_Y := 0.002
const POOL_Y := 0.033
static var _contact: Shader
static func _contact_shader() -> Shader:
	if _contact == null:
		_contact = load("res://shaders/contact.gdshader")
	return _contact

static var _pool_material: ShaderMaterial
## Ground spill and all the halos share one draw per lit building and one mesh per model.
static var _contact_mat: ShaderMaterial

## The soft shade under a building (`whole`) and round the foot of everything that stands in it (MB.stands); null: there is none.
static func _contact_mesh(model: Mesh, plan: Vector2, whole: bool) -> ArrayMesh:
	if model.has_meta(&"shade"):
		return model.get_meta(&"shade")
	var stands: PackedFloat32Array = model.get_meta(&"stands", PackedFloat32Array())
	var verts := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for k in range(-6 if whole else 0, stands.size(), 6):
		var at := Vector3(plan.x * 0.5, CONTACT_Y, plan.y * 0.5)
		var half := plan * 0.5
		var turn := 0.0
		var soft := 0.55
		if k >= 0:
			at = Vector3(stands[k], stands[k + 1] + 0.005, stands[k + 2])
			half = Vector2(stands[k + 3], stands[k + 4])
			turn = stands[k + 5]
			soft = clampf(0.03 + minf(half.x, half.y) * 0.7, 0.04, 0.11)
		var n := verts.size()
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var p := q * (half + Vector2(soft, soft))
			var o := p.rotated(turn)
			verts.append(at + Vector3(o.x, 0, o.y))
			uv.append(p)
			uv2.append(half)
			cols.append(Color(soft, 0.0 if k < 0 else 1.0, 0.0))
		idx.append_array([n, n + 1, n + 2, n, n + 2, n + 3])
	var shade: ArrayMesh = null
	if not verts.is_empty():
		if _contact_mat == null:
			_contact_mat = ShaderMaterial.new()
			_contact_mat.shader = _contact_shader()
			_contact_mat.render_priority = -1
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_TEX_UV] = uv
		arrays[Mesh.ARRAY_TEX_UV2] = uv2
		arrays[Mesh.ARRAY_COLOR] = cols
		arrays[Mesh.ARRAY_INDEX] = idx
		shade = ArrayMesh.new()
		shade.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		shade.surface_set_material(0, _contact_mat)
	model.set_meta(&"shade", shade)
	return shade

static func _pool_mesh(model: Mesh, plan: Vector2, glow: float) -> ArrayMesh:
	if model.has_meta(&"pool"):
		return model.get_meta(&"pool")
	if _pool_material == null:
		_pool_material = ShaderMaterial.new()
		_pool_material.shader = load("res://shaders/pool.gdshader")
		_pool_material.render_priority = 1
		DayLamps.bind(_pool_material)
	var verts := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var lights: Array = model.get_meta(&"lights", [])
	for i in range(-1, lights.size()):
		var floor_light := i == -1
		var at: Vector3 = Vector3(plan.x * 0.5, POOL_Y, plan.y * 0.5) if floor_light else lights[i][0]
		var radius := 0.0 if floor_light else clampf(0.21 + lights[i][1] * 1.45, 0.22, 0.68)
		var pivot: float = glow if floor_light else (lights[i][3] if lights[i].size() > 3 else 0.0)
		# where many lamps hang together their halos add up: each a little fainter, or the goods beneath drown in white
		var tint: Color = Color.WHITE if floor_light else (lights[i][2] as Color) * clampf(sqrt(9.0 / lights.size()), 0.45, 1.0)
		var base := verts.size()
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			verts.append(at + Vector3(q.x, 0, q.y) * glow if floor_light else at)
			uv.append(q)
			uv2.append(Vector2(radius, pivot))
			cols.append(tint)
		idx.append_array([base, base + 1, base + 2, base, base + 2, base + 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var pool := ArrayMesh.new()
	pool.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	pool.surface_set_material(0, _pool_material)
	pool.custom_aabb = pool.get_aabb().grow(0.75)
	model.set_meta(&"pool", pool)
	return pool

# --- pieces that join their neighbours (fences, gates, garden paths) ---

const SIDES := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]   # mask bits 1 N, 2 E, 4 S, 8 W

func join_mask(id: String, i: int, j: int) -> int:
	var m := 0
	for k in 4:
		var t: Vector2i = Vector2i(i, j) + SIDES[k]
		var o: Bld = occ.get(t, null)
		if o != null and D.joined(id, o.id) or (id == "laluan" and road_at(t) != null):
			m |= 1 << k
	return m

## After something has come, gone or moved: the joining pieces on and around its tiles take the shape that fits.
func _rejoin(b: Bld) -> void:
	for dj in range(-1, b.d() + 1):
		for di in range(-1, b.w() + 1):
			_refit(occ.get(Vector2i(b.i + di, b.j + dj), null))

func _refit(o: Bld) -> void:
	if o == null or not D.joins(o.id) or o.mesh == null:
		return
	var v := ModelsDecor.pack(o.variant, join_mask(o.id, o.i, o.j))
	if v != o.variant:
		o.variant = v
		o.mesh.mesh = Models.mesh(o.id, o.lvl, v)

func _remove_node(b: Bld) -> void:
	if b.node:
		b.node.queue_free()
		b.node = null

# The year of a paddy field, told by one batch (b.prog 0..1):
#   bare water with last season's stubble sinking  ->  seedlings set row by row  ->  the rice grows tall and green
#   ->  it turns gold  ->  it is cut row by row, down to the stubble.
const RICE_BARE := 0.04      # until here: stubble going under
const RICE_SET := 0.2       # by here every row is planted
const RICE_TALL := 0.55       # full height
const RICE_GOLD := 0.82      # fully ripe
const RICE_CUT := 0.9       # the sickles start
const RICE_STRAW := Color(0.82, 0.72, 0.42)

## Where clump (a, c) of n x n comes in the planting and in the cutting: row after row from one bund to the other.
static func rice_turn(a: int, c: int, n: int) -> float:
	return clampf((float(a) + 0.5 + 0.45 * sin(float(c) * 2.3 + float(a) * 1.7)) / float(n), 0.02, 0.98)

## [height, colour] of clump (a, c) at this point of the batch; idle = an untended field, which stands empty.
static func rice_look(t: float, a: int, c: int, n: int, idle := false) -> Array:
	var turn := rice_turn(a, c, n)
	return Paddy.look(t, turn, turn, idle)   # (the field itself is laid out in plots: see Paddy)

func _update_rice(b: Bld) -> void:
	var stage := int(b.prog * 60.0)
	var idle := b.workers == 0 and b.prog == 0.0
	if idle:
		stage = -2
	if stage == b.rice_stage:
		return
	b.rice_stage = stage
	Paddy.update(b)

## The fruit of a chilli farm or spice garden through one batch: nothing on the bushes just after the picking, then
## it sets, swells green, ripens red, and is picked bush after bush at the end.
func _update_fruit(b: Bld) -> void:
	var stage := int(b.prog * 40.0)
	var idle := b.workers == 0 and b.prog == 0.0
	if idle:
		stage = -2
	if stage == b.rice_stage:
		return
	b.rice_stage = stage
	var spots: Array = Models.bare(b.id, b.lvl)[1]
	var mm := b.fruit.multimesh
	var t := b.prog
	var green: Color = D.FRUIT[b.id][1]
	var red: Color = D.FRUIT[b.id][2]
	var w := float(b.w())
	for k in spots.size():
		var xf: Transform3D = spots[k]
		var look := fruit_look(t, k, xf.origin.x / w, idle)
		mm.set_instance_transform(k, Transform3D(xf.basis.scaled(Vector3.ONE * maxf(0.0005, look.x)), xf.origin))
		mm.set_instance_color(k, green.lerp(red, look.y))

## (size 0..1, ripeness 0..1) of fruit k, which hangs at this share of the farm's width, at point t of the batch.
static func fruit_look(t: float, k: int, across: float, idle := false) -> Vector2:
	var turn := clampf(across + 0.04 * sin(float(k) * 2.1), 0.02, 0.98)
	var late := 0.1 * absf(sin(float(k) * 4.3))   # not every fruit sets on the same day
	if idle or t < 0.06 or (t >= 0.9 and turn <= (t - 0.9) / 0.085):
		return Vector2.ZERO   # picked
	var ripe := smoothstep(0.5 + late, 0.78 + late, t) if k % 6 != 0 else 0.0   # a few are still green at the picking
	return Vector2(smoothstep(0.06, 0.45 + late, t) * 0.9 + 0.1, ripe)

## Close up, the rice gives way around whoever is working in it, so that they and their hands can be seen. `who` = their places
## on the map; with none the field closes again.
func part_rice(b: Bld, who: PackedVector2Array) -> void:
	if b.rice == null:
		return
	Paddy.update(b, who)

func upgrade_reason(b: Bld) -> String:
	if b.lvl >= D.max_lvl(b.id):
		return L.t("max")
	if works.busy(b):
		return L.t("site_busy")   # site
	if b.id == "istana":
		var req: Dictionary = D.ISTANA[b.lvl + 1]
		if pop < int(req["pop"]):
			return L.t("need_pop", [req["pop"]])
	elif b.lvl + 1 > istana_lvl():
		return L.t("need_istana", [b.lvl + 1])
	var c := bill(D.cost(b.id, b.lvl))
	for k: String in c:
		if k != "emas" and float(c[k]) > cap:
			return L.t("need_store")
	if not afford(c):
		return L.t("not_enough")
	return ""

func upgrade(b: Bld) -> bool:
	if upgrade_reason(b) != "":
		return false
	var paid = ways.pay(D.cost(b.id, b.lvl))
	if Works.takes(b.id):   # site: the villagers bring the materials and build; it works on at its old level meanwhile
		works.begin(b, true, paid)
		changed.emit()
		return true
	_raise(b)
	return true

## A building reaches its next level.  # site
func _raise(b: Bld) -> void:
	var full := b.slots > 0 and b.workers >= b.slots
	b.lvl += 1
	b.laid = day
	if full and free_pop > 0:
		b.workers += 1   # a fully staffed site fills its new place if someone is idle
	_make_node(b)
	stirred.emit(b)
	stats["upgrades"] = int(stats["upgrades"]) + 1
	toast.emit(L.t("upgraded", [L.t("b_" + b.id), b.lvl]), 0)
	recompute()
	_unlock_heroes()
	if b.id == "istana":
		HallFlag.hoist(b)   # the flag goes up its new staff
		story.note("era", ["e:%d" % b.lvl])
		if b.lvl == 2 and guide_me == "" and run == null:   # time to be shown how to live here as one of the villagers (TutorWalk)
			guide_me = "wait"
	if b.id == "istana" and b.lvl == 5 and not won:
		won = true
		celebrate.emit()

## Raise every path of one level by a level, as far as the stores allow. Returns how many were raised.
func upgrade_roads(lvl: int) -> int:
	var n := 0
	for b in blds:
		if b.id != "jalan" or b.lvl != lvl or upgrade_reason(b) != "":
			continue
		ways.pay(D.cost(b.id, b.lvl))
		b.lvl += 1
		_make_node(b)
		stirred.emit(b)
		n += 1
	if n > 0:
		stats["upgrades"] = int(stats["upgrades"]) + 1
		toast.emit(L.t("upgraded", [L.t("b_jalan"), lvl + 1]), 0)
		recompute()
	return n

func demolish(b: Bld) -> void:
	if b.id == "istana":
		return
	haz.forget(b)
	if works.busy(b):   # site: what was paid for unfinished work comes back
		var new = works.is_site(b)
		works.cancel(b)
		if new:
			toast.emit(L.t("removed", [L.t("b_" + b.id)]), 0)
			recompute()
			return
	var back := D.cost(b.id, 0)
	for k: String in back:
		add(k, floor(float(back[k]) * 0.5))
	for r: String in b.stock:
		if float(b.stock[r]) >= 1.0:
			if r == "kain_halus":   # (no good of the stores: it goes back for what it was got for)
				add("kain_celup", float(b.stock[r]) * D.FINE_FOR)
			else:
				add(r, float(b.stock[r]))   # what was kept at the building is salvaged
	_unseat(b)
	_remove_node(b)
	blds.erase(b)
	_rejoin(b)
	if not D.is_decor(b.id):
		toast.emit(L.t("removed", [L.t("b_" + b.id)]), 0)
	recompute()

## Undo while roads and fences are being laid (Laying): each [building, what was paid for it] is taken up again as if
## it had never been laid, and all that was paid comes back, timber as timber and beams as beams. A path that came out of
## the paving kept while the town is rearranged has that level as a third entry, and goes back there (`kept`: Repave.remember).
func take_back(list: Array, kept := {}) -> int:
	var n := 0
	for e: Array in list:
		var b: Bld = e[0]
		if not blds.has(b):
			continue
		for r: String in e[1]:
			res[r] = float(res[r]) + float(e[1][r])
		if int(e[2]) > 0:
			repave.unlay(int(e[2]), kept)
		haz.forget(b)
		_unseat(b)
		_remove_node(b)
		blds.erase(b)
		_rejoin(b)
		n += 1
	if n > 0:
		recompute()
		changed.emit()
	return n

func move(b: Bld, i: int, j: int, turn := -1) -> bool:
	if turn < 0:
		turn = b.turn
	if can_place(b.id, i, j, b, turn) != "":
		return false
	_unseat(b)
	_rejoin(b)
	b.i = i
	b.j = j
	b.turn = turn
	_break_ground(b.id, i, j, turn)
	_seat(b)
	_make_node(b)
	_rejoin(b)
	stirred.emit(b)
	b.tree = Vector2i(-1, -1)
	recompute()
	works.moved(b)   # site
	_resettle_folk(b)
	return true

## May the player turn this building? Not the waterside ones (they face the water), nor what looks the same all round
## or joins its neighbours, nor the palace, which stays where it is.
static func can_turn(id: String) -> bool:
	return not (D.B[id].get("water", false) or D.joins(id) or id in ["istana", "sawah", "jalan", "perigi", "kelapa", "pelita"])

## A quarter turn where it stands. A long building may shift a tile to fit, and failing that turns right round.
func turn(b: Bld) -> bool:
	if not can_turn(b.id):
		return false
	for q in 3:
		var n := (b.turn + 1 + q) % 4
		for o: Vector2i in [Vector2i.ZERO, Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, -1), Vector2i(-1, 1)]:
			if (q == 1 or b.plan().x == b.plan().y) and o != Vector2i.ZERO:
				continue
			if move(b, b.i + o.x, b.j + o.y, n):
				return true
	return false

## The building has moved under its people: whoever works or sits there walks over to the new place, and nobody is left standing
## inside a wall.
func _resettle_folk(b: Bld) -> void:
	if agents == null:
		return
	for u in agents.folk:
		if u.work == b and u.ill <= 0.0 and u.state in ["work", "work_walk", "to_work"]:
			agents._hire(u, b)
		elif u.visit == b:
			agents._leave_place(u)
			if u.ill <= 0.0:
				u.state = "idle"
				u.timer = 0.3
		if u.home == b and u.ill <= 0.0 and not u.led:   # on the way to its door, or on its steps
			agents.rehouse(u)
	var tiles: Array[Vector2i] = []
	for dj in b.d():
		for di in b.w():
			tiles.append(Vector2i(b.i + di, b.j + dj))
	agents.unstick(tiles)

# ---------- derived state ----------

## Works out everything that follows from the buildings and the people. `layout` is false when only people
## changed (a newcomer, a worker moved): the walking grid and the delivery routes are then left alone.
func recompute(layout := true) -> void:
	stamp += 1
	pop_cap = 0
	cap = 250
	troop_cap = 0
	seri = 0
	beauty = 0.0
	if layout:
		_refresh_grid()
	_refresh_effects()
	seri += int(fx.get("seri", 0)) + int(D.HARMONY_SERI[harmony])
	var perigi: Array[Bld] = []
	var paved := 0
	for b in blds:
		var def: Dictionary = D.B[b.id]
		if def.has("pop"):
			pop_cap += int((def["pop"] as Array)[b.lvl])
		if def.has("store"):
			cap += int((def["store"] as Array)[b.lvl])
		if def.has("troops"):
			troop_cap += int((def["troops"] as Array)[b.lvl])
		if def.has("seri"):
			seri += int(def["seri"]) * b.lvl
		beauty += float(def.get("beauty", 0.0))
		if b.id == "perigi":
			perigi.append(b)
		if b.id == "istana":
			seri += (b.lvl - 1) * 3
		if b.id == "jalan":
			paved += b.lvl - 1
	paved += repave.paved()   # (paving kept by the Palace while the town is rearranged is the kampung's still)
	pop_cap = mini(pop_cap, maxi(pop, Agents.MAX_FOLK + troops))   # beds beyond what the island can hold draw nobody (everyone walks about in person)
	seri += paved / 4
	seri += fest.seri_bonus() if fest != null else 0  # fest
	troops = mini(troops, troop_cap) if troop_cap > 0 else 0
	pop = maxi(pop, 1)
	for b in blds:
		b.slots = D.slots(b.id, b.lvl)
		b.workers = clampi(b.workers, 0, b.slots)
		b.boost = 0.0
		if b.id in ["sawah", "kebun", "kandang", "ladang"]:
			for p in perigi:
				if p.center().distance_to(b.center()) < 4.2:
					b.boost = maxf(b.boost, 0.05 + 0.05 * p.lvl)
		elif b.id == "pondok_serat" and by_forest(b.center()):
			b.boost = D.FOREST_EXTRA
	_fit_comm()
	_house_people()
	_fit_workers()
	if layout:
		_refresh_routes()
	_refresh_needs()
	if agents:
		agents.sync()
	changed.emit()

# ---------- workers ----------
# Every work site has places for workers (D.slots: the base number, +1 per level) and the player decides how many
# villagers work there. Output is proportional to the workers who are actually at their posts.
# Special roles: hunters are the lodge's workers and really go hunting; warriors are trained from villagers and
# are no longer workers; the palace (tax), harbour (ships' own crews), granary, well and tower need nobody.

## Add (d = 1) or take away (d = -1) a worker. Returns "" or the reason it cannot be done.
func assign(b: Bld, d: int) -> String:
	if d > 0:
		if b.workers >= b.slots:
			return L.t("w_full")
		if free_pop <= 0:
			return L.t("w_none")
		if not D.halal(b.id) and wine_hands() >= hosts():
			return L.t("w_hosts")   # tavern, brewery: only those who drink work there
		b.workers += 1
		b.off = false
	else:
		if b.workers <= 0:
			return ""
		b.workers -= 1
		b.off = b.workers == 0   # stand
	recompute(false)
	return ""

## Villagers at work where rice wine is made or poured.
func wine_hands() -> int:
	var n := 0
	for b in blds:
		if not D.halal(b.id):
			n += b.workers
	return n

## The player says whose work this is: a community is added to (or taken off) the list. Nobody chosen = anybody.
func prefer(b: Bld, c: String) -> void:
	if b.pref.has(c):
		b.pref.erase(c)
	elif D.may_work(c, b.id):
		b.pref.append(c)
	if agents:
		agents.sync()
	changed.emit()

## Fill every work site in building order (old saves and demo scenes, which carry no assignments).
func auto_staff() -> void:
	var avail := maxi(0, pop - troops)
	for b in blds:
		b.workers = mini(D.slots(b.id, b.lvl), avail)
		avail -= b.workers
	recompute(false)

# tavern
## Villagers of the communities that drink rice wine (warriors included), those among them who are free to keep a tavern, and
## whether there is a cup of it anywhere (in the stores or in the tavern's own jars: it is one and the same good).
func drinking() -> int:
	var n := 0
	for c: String in D.COMM:
		if D.COMM_INFO[c]["tuak"]:
			n += int(comm.get(c, 0))
	return n

func hosts() -> int:
	var n := 0
	for c: String in D.COMM:
		if D.COMM_INFO[c]["tuak"]:
			n += maxi(0, int(comm.get(c, 0)) - int(tcomm.get(c, 0)))
	return n

func has_wine() -> bool:
	if float(res.get("tuak", 0.0)) >= 1.0:
		return true
	for b in blds:
		if D.B[b.id].has("pour") and stock_of(b, "tuak") >= 1.0:
			return true
	return false

## Fewer villagers than jobs (someone left or became a warrior): take workers off, food producers last.
func _fit_workers() -> void:
	stamp += 1
	var avail := maxi(0, pop - troops)
	var total := 0
	for b in blds:
		total += b.workers
	var lost: PackedStringArray = []
	for b in blds:   # tavern: kept only by the communities that drink
		if D.B[b.id].has("pour"):
			var most := hosts()
			if b.workers > most:
				total -= b.workers - most
				b.workers = most
	while total > avail:
		var from: Bld = null
		for id: String in D.SHED:
			for b in blds:
				if b.id == id and b.workers > 0 and (from == null or b.workers > from.workers):
					from = b
			if from != null:
				break
		if from == null:
			for b in blds:
				if b.workers > 0:
					from = b
		if from == null:
			break
		from.workers -= 1
		total -= 1
		var nm := L.t("b_" + from.id)
		if not lost.has(nm):
			lost.append(nm)
	free_pop = maxi(0, avail - total)
	if free_pop > 0 and not loading:   # stand: a well built while everybody was busy gets its hands as soon as there are some
		for b in blds:
			if (b.id == "perigi" or (b.id == "tukar" and run == null and not works.is_site(b))) and b.workers == 0 and not b.off and free_pop > 0:   # (and a market its trader)
				b.workers = 1
				free_pop -= 1
	if not lost.is_empty() and not loading:
		toast.emit(L.t("w_lost", [", ".join(lost)]), 1)

# ---------- homes ----------
# Every villager (warriors included) needs a bed in a house. People without one camp by the palace and, after
# a day, leave one by one. pop_cap is the number of beds.

func beds(b: Bld) -> int:
	var def: Dictionary = D.B[b.id]
	return int((def["pop"] as Array)[b.lvl]) if def.has("pop") else 0

func _house_people() -> void:
	var houses: Array[Bld] = []
	var housed := 0
	for b in blds:
		if D.B[b.id].has("pop"):
			b.res = clampi(b.res, 0, beds(b))
			housed += b.res
			houses.append(b)
	while housed > pop:
		var from: Bld = null
		for b in houses:
			if b.res > 0 and (from == null or b.res > from.res):
				from = b
		if from == null:
			break
		from.res -= 1
		housed -= 1
	while housed < pop:
		var to: Bld = null
		for b in houses:
			if b.res < beds(b) and (to == null or beds(b) - b.res > beds(to) - to.res):
				to = b
		if to == null:
			break
		to.res += 1
		housed += 1
	var was := homeless
	homeless = maxi(0, pop - housed)
	if homeless == 0:
		_homeless_t = 0.0
	elif homeless > was and not loading:
		toast.emit(L.t("homeless_new", [homeless]), 1)

## A villager walks away (hunger or no bed). The founding families always stay.
func _leave(why: String) -> bool:
	if pop <= D.MIN_POP or pop - troops <= 1:
		return false
	pop -= 1
	_depart()
	toast.emit(L.t(why), 1)
	recompute(false)
	return true

# ---------- food ----------

## Food per minute, averaged over day and night: what is brought in minus what is eaten.
func food_net() -> float:
	var n := -pop * D.EAT * rule("eat")
	for b in blds:
		var def: Dictionary = D.B[b.id]
		if b.workers <= 0:
			continue
		var makes := out_res(b)
		if b.id == "pemburu" or makes in D.FOOD:
			n += day_rate(b)
		elif makes == "makanan":
			n += day_rate(b) * D.MEAL_FEEDS
		if def.has("in") and (b.prog > 0.0 or has_inputs(b)):   # food used up as an ingredient
			var per := day_rate(b) / maxf(1.0, batch(b))
			for r: String in def["in"]:
				if r in D.FOOD:
					n -= per * float(def["in"][r])
			var alt := 0.0   # one of the "any" ingredients, on average
			for r: String in def.get("any", {}):
				if r in D.FOOD:
					alt = maxf(alt, float(def["any"][r]))
			n -= per * alt
	return n

## How many days the stores will feed everyone at the present rate (99 = the kampung feeds itself).
func food_days() -> float:
	var n := food_net()
	if n >= 0.0:
		return 99.0
	return food() / (-n * DaySky.DAY_LEN / 60.0)

## food_days() >= days, for what is asked many times a step (SiteStock.wanted: every worker beside a pile). Most of the
## time the stores would last that long even if nothing at all were brought in: that is soon said (only the kitchens
## that use food up are gone through), and only when it is not so, the whole town is.
func food_lasts(days: float) -> bool:
	if _eaten_at != stamp:
		_eaten_at = stamp
		_eaten_net = INF
		_eaten = pop * D.EAT * rule("eat")   # what is eaten and used up at the most
		for id: String in _kitchens():
			for b: Bld in ways.kind(id):
				if b.workers > 0:
					_eaten += day_rate(b) / maxf(1.0, batch(b)) * float(_uses_food[id])
	var have := food()
	if have > days * _eaten * DaySky.DAY_LEN / 60.0 * 1.001:
		return true
	if _eaten_net == INF:
		_eaten_net = food_net()
	return (99.0 if _eaten_net >= 0.0 else have / (-_eaten_net * DaySky.DAY_LEN / 60.0)) >= days   # (= food_days() >= days)

var _eaten_at := -1      # ...as it was worked out at that `stamp`
var _eaten := 0.0
var _eaten_net := INF

static var _uses_food := {}   # the workshops that use up food -> how much of it for one batch at the most
static func _kitchens() -> Dictionary:
	if _uses_food.is_empty():
		for id: String in D.B:
			var n := 0.0
			var alt := 0.0
			if D.B[id].has("in"):
				for r: String in D.B[id]["in"]:
					n += float(D.B[id]["in"][r]) if r in D.FOOD else 0.0
				for r: String in D.B[id].get("any", {}):
					alt = maxf(alt, float(D.B[id]["any"][r]) if r in D.FOOD else 0.0)
			if n + alt > 0.0:
				_uses_food[id] = n + alt
	return _uses_food

# ---------- roads and delivery ----------
# Goods wait at the work site (up to D.STOCK_BATCHES batches) until one of its own workers carries a batch to the
# nearest drop-off: the palace or a granary (gold always goes to the palace). Time on the road is time not worked,
# so distance costs output; paths make the walk faster and the path-finder prefers them.

const GRASS_W := 2.2   # path-finding weight of open ground; a level-3 path weighs 1.0

# ---------- boats ----------
# Where a river has no bridge, people cross from one boat landing to another. Every two landings are joined by a lane of water
# tiles; on a lane everybody is poled across in a sampan (see Agents), and the path-finder takes it like a bridge. In a place
# that lies in pieces between its rivers (Terrain "boats") one can only build where people can get to.

var piers: Array[Bld] = []        # the boat landings, also those still being built
var _reach := PackedByteArray()   # per tile: 1 where people can get to from the palace, on foot, by bridge and by boat
var _reach_old := true

## The water tiles under a landing's pier.
func _pier_tiles(b: Bld) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for jj in range(int(b.cut.position.y), int(b.cut.end.y)):
		for ii in range(int(b.cut.position.x), int(b.cut.end.x)):
			var t := Vector2i(ii, jj)
			if occ.get(t) != b and terrain.tile(ii, jj) == Terrain.WATER and not terrain.bridge.has(t):
				out.append(t)
	return out

## Lays the lanes anew: from each landing the cheapest way over open water to every other, rather down the middle of a channel
## than along its bank, rather along a lane that is already there, and never under a bridge or somebody's jetty.
func _lay_ferry() -> void:
	var n := Terrain.N
	terrain.ferry.clear()
	_reach_old = true
	var ends: Array = []
	var taken := {}
	for b in piers:
		var e := _pier_tiles(b)
		ends.append(e)
		for t in e:
			taken[t] = true
	for b in blds:
		if b.id in Solid.ON_WATER and b.id != "pangkalan":
			for t in _pier_tiles(b):
				taken[t] = true
	var wat := PackedByteArray()
	wat.resize(n * n)
	for jj in n:
		for ii in n:
			wat[jj * n + ii] = 1 if terrain.tile(ii, jj) == Terrain.WATER and not terrain.bridge.has(Vector2i(ii, jj)) else 0
	var toll := PackedFloat32Array()
	toll.resize(n * n)
	for jj in n:
		for ii in n:
			var c := 1.0
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
				var q := Vector2i(ii, jj) + d
				if q.x >= 0 and q.y >= 0 and q.x < n and q.y < n and wat[q.y * n + q.x] == 0:
					c += 0.7
			toll[jj * n + ii] = c
	for a in piers.size():
		if (ends[a] as Array).is_empty():
			continue
		var cost := PackedFloat32Array()
		cost.resize(n * n)
		cost.fill(1e9)
		var from := PackedInt32Array()
		from.resize(n * n)
		from.fill(-1)
		var open: Array[int] = []
		for t: Vector2i in ends[a]:
			cost[t.y * n + t.x] = 0.0
			open.append(t.y * n + t.x)
		while not open.is_empty():
			var bi := 0
			for k in range(1, open.size()):
				if cost[open[k]] < cost[open[bi]]:
					bi = k
			var cur := open[bi]
			open.remove_at(bi)
			var ct := Vector2i(cur % n, cur / n)
			for d: Vector2i in SIDES:
				var q := ct + d
				if q.x < 0 or q.y < 0 or q.x >= n or q.y >= n or wat[q.y * n + q.x] == 0:
					continue
				var qk := q.y * n + q.x
				if taken.has(q) and not terrain.ferry.has(q) and not q in ends[a]:   # (another landing's own water: only to arrive there)
					var mine := false
					for m in range(a + 1, piers.size()):
						mine = mine or q in ends[m]
					if not mine:
						continue
				var c := cost[cur] + (toll[qk] if not terrain.ferry.has(q) else 0.6)
				if c < cost[qk] - 0.0001:
					if cost[qk] > 1e8:
						open.append(qk)
					cost[qk] = c
					from[qk] = cur
		for m in range(a + 1, piers.size()):
			var best := -1
			for t: Vector2i in ends[m]:
				var k := t.y * n + t.x
				if cost[k] < 1e8 and (best < 0 or cost[k] < cost[best]):
					best = k
			while best >= 0:
				terrain.ferry[Vector2i(best % n, best / n)] = 1
				best = from[best]
	for e: Array in ends:
		for t: Vector2i in e:
			terrain.ferry[t] = 2
	terrain.mark_ferry()

## Can people get to this tile from the palace?
func reachable(i: int, j: int) -> bool:
	if _reach_old:
		_reach_old = false
		var n := Terrain.N
		_reach.resize(n * n)
		_reach.fill(0)
		var home := find("istana")
		if home == null:
			_reach.fill(1)
		else:
			var todo: Array[Vector2i] = []
			for dj in home.d():
				for di in home.w():
					todo.append(Vector2i(home.i + di, home.j + dj))
					_reach[(home.j + dj) * n + home.i + di] = 1
			while not todo.is_empty():
				var p: Vector2i = todo.pop_back()
				for d: Vector2i in SIDES:
					var q := p + d
					if q.x < 0 or q.y < 0 or q.x >= n or q.y >= n or _reach[q.y * n + q.x] == 1 or not terrain.walkable(q.x, q.y):
						continue
					_reach[q.y * n + q.x] = 1
					todo.append(q)
	return i >= 0 and j >= 0 and i < Terrain.N and j < Terrain.N and _reach[j * Terrain.N + i] == 1

## In a place of many rivers: only where people can get to. A boat landing may also stand on a far bank, once there is one
## to cross from.
func _in_reach(id: String, i: int, j: int, sz: Vector2i, ignore: Bld = null) -> bool:
	if not Terrain.boats() or loading or find("istana") == null:
		return true
	if id == "pangkalan" and (piers.size() > 1 or (piers.size() == 1 and piers[0] != ignore)):
		return true
	for dj in range(-1, sz.y + 1):
		for di in range(-1, sz.x + 1):
			if reachable(i + di, j + dj):
				return true
	return false

func speed_at(p: Vector2) -> float:
	var t := Vector2i(int(floor(p.x)), int(floor(p.y)))
	var b := road_at(t)
	if b != null:
		return float(D.ROAD_SPEED[b.lvl])
	if occ.has(t):
		return D.PATH_SPEED if occ[t].id == "laluan" else 1.0
	return D.BOAT_SPEED if terrain.ferry.get(t, 0) == 1 else 1.0   # boats

var _grid_was := PackedFloat32Array()   # what the grid was last told of every tile: its weight, negative when solid
var _fastest := 1.0                      # the best walking speed anywhere on the land

func _refresh_grid() -> void:
	var open := terrain.walk_map()
	if _grid_was.is_empty():
		_grid_was.resize(Terrain.N * Terrain.N)   # (0: nothing told yet)
	_fastest = 1.0
	var k := -1
	for jj in Terrain.N:
		for ii in Terrain.N:
			k += 1
			var t := Vector2i(ii, jj)
			var solid := open[k] == 0
			var w := GRASS_W
			if occ.has(t):
				var v := speed_at(Vector2(ii + 0.5, jj + 0.5))
				solid = solid or is_solid(t)
				w = GRASS_W / v
				_fastest = maxf(_fastest, v)
			elif terrain.ferry.get(t, 0) == 1:   # boats
				w = GRASS_W / D.BOAT_SPEED
				_fastest = maxf(_fastest, D.BOAT_SPEED)
			var now := -w if solid else w
			if is_equal_approx(_grid_was[k], now):
				continue
			_grid_was[k] = now
			grid.set_point_solid(t, solid)
			grid.set_point_weight_scale(t, w)

## Seconds a villager needs to walk from a to b along the paths they would take.
func path_time(a: Vector2, b: Vector2) -> float:
	var ta := Vector2i(clampi(int(floor(a.x)), 0, Terrain.N - 1), clampi(int(floor(a.y)), 0, Terrain.N - 1))
	var tb := Vector2i(clampi(int(floor(b.x)), 0, Terrain.N - 1), clampi(int(floor(b.y)), 0, Terrain.N - 1))
	if ta == tb:
		return a.distance_to(b) / D.WALK
	var sa := grid.is_point_solid(ta)
	var sb := grid.is_point_solid(tb)
	if sa:
		grid.set_point_solid(ta, false)
	if sb:
		grid.set_point_solid(tb, false)
	var pts := grid.get_point_path(ta, tb)
	if sa:
		grid.set_point_solid(ta, true)
	if sb:
		grid.set_point_solid(tb, true)
	if pts.is_empty():
		return a.distance_to(b) / D.WALK * 2.0
	var t := 0.0
	for k in range(1, pts.size()):
		t += pts[k - 1].distance_to(pts[k]) / (D.WALK * speed_at(pts[k]))
	return t

## Where goods of a kind are carried from a spot: the palace or the granary that is quickest to reach.
func drop_for(from: Vector2, r: String) -> Bld:
	var home := find("istana")
	if home == null or r == "emas":
		return home
	var to: Array[Bld] = [home]
	for b in blds:
		if b.id == "gudang":
			to.append(b)
	return to[_quickest(from, _doors(to))[0]]

func _doors(to: Array[Bld]) -> PackedVector2Array:
	var out := PackedVector2Array()
	for b in to:
		out.append(door(b))
	return out

## Which of these places is quickest to walk to, and how long it takes: [index, seconds] (the first of equals).
## Finding a way is slow and a big town has many stores, so the nearest as the crow flies is tried first, and then only those
## that could still beat it if there were a straight paved path all the way.
func _quickest(from: Vector2, to: PackedVector2Array) -> Array:
	var least := PackedFloat32Array()
	var first := 0
	var mid := from.floor()
	for k in to.size():
		least.append(minf(mid.distance_to(to[k].floor()) / _fastest, from.distance_to(to[k]) * 2.0) / D.WALK)   # (see path_time)
		if least[k] < least[first]:
			first = k
	var best := first
	var bt := path_time(from, to[first])
	for k in to.size():
		if k == first or least[k] > bt + 0.001:
			continue
		var t := path_time(from, to[k])
		if t < bt or (t == bt and k < best):
			bt = t
			best = k
	return [best, bt]

func _by_road(b: Bld) -> bool:
	for di in range(-1, b.w() + 1):
		for dj in range(-1, b.d() + 1):
			var edge_i := di == -1 or di == b.w()
			var edge_j := dj == -1 or dj == b.d()
			if edge_i == edge_j:
				continue   # inside the footprint, or a corner
			if road_at(Vector2i(b.i + di, b.j + dj)) != null:
				return true
	return false

func _refresh_routes() -> void:
	var home := find("istana")
	var stores: Array[Bld] = []
	if home != null:
		stores.append(home)
		for b in blds:
			if b.id == "gudang":
				stores.append(b)
	var doors := _doors(stores)
	for b in blds:
		b.road = _by_road(b)
		b.from = null
		var near: Array = []   # the store nearest to the door: looked for once, whether for what comes in or what goes out
		if home != null and not wants(b).is_empty():
			near = _quickest(door(b), doors)
			b.from = stores[near[0]]   # ingredients come from the nearest store
		var r := out_res(b)
		if b.id == "pemburu":
			r = "daging"
		if r == "":
			continue
		var from := door(b)
		if D.B[b.id].get("fell", false):
			var t := find_tree(b)
			if t.x >= 0:
				var st := tree_stand(t, 0)
				from = Vector2(st.x + 0.5, st.y + 0.5)
				near = []
		b.drop = null
		b.trip = 0.0
		if home == null:
			continue
		if r == "emas":   # gold always goes to the palace
			b.drop = home
			b.trip = path_time(from, doors[0])
			continue
		if near.is_empty():
			near = _quickest(from, doors)
		b.drop = stores[near[0]]
		b.trip = near[1]
	moving.fresh()

## The recipe a building works by just now: D.B's own entry, or its better way when that is at hand (Ways).
func recipe(b: Bld) -> Dictionary:
	return ways.recipe(b)

func out_res(b: Bld) -> String:
	for k: String in recipe(b).get("out", {}):
		return k
	return ""

## One finished batch (or, for woodcutters, one load of logs).
func batch(b: Bld) -> float:
	var def := recipe(b)
	var r := out_res(b)
	if r == "":
		return 0.0
	var m := D.per_worker(b.id, b.lvl) if def.get("fell", false) else D.level_mult(b.lvl)
	return float(def["out"][r]) * m * bonus(b) * load_mult(b)

# --- a building's own stock: any resource, with a cap per resource ---

## How much of a resource the building holds (its product when no resource is named).
func stock_of(b: Bld, r := "") -> float:
	if r == "":
		r = out_res(b)
	return float(b.stock.get(r, 0.0))

## How much of a resource fits in the building: a few batches of its product, a few cycles of each ingredient.
func stock_cap(b: Bld, r := "") -> float:
	if b.id == Later.of("moving").LANDING:
		return Later.of("moving").LANDING_ROOM if r == "kayu" else 0.0   # the logs stacked at a Log Landing, waiting for their raft
	if r == "" or r == out_res(b) or (SiteStock.has_pile(b.id) and r == piles.good(b)):
		return piles.unit(b) * piles.room()   # (SiteStock: more room in the open, and a batch is a piece of the pile)
	return float(wants(b).get(r, 0.0))

## Put goods into the building's stock; returns what fitted.
func stock_put(b: Bld, r: String, n: float) -> float:
	var got := clampf(stock_cap(b, r) - stock_of(b, r), 0.0, n)
	if got > 0.0:
		b.stock[r] = stock_of(b, r) + got
		stamp += 1
	return got

## Take goods out of the building's stock; returns what was there to take.
func stock_take(b: Bld, r: String, n: float) -> float:
	var got := minf(n, stock_of(b, r))
	if got > 0.0:
		b.stock[r] = stock_of(b, r) - got
		if float(b.stock[r]) < 0.01:
			b.stock.erase(r)
		stamp += 1
	return got

## A workshop good is known once a building that makes it stands or some of it is in the stores. Any other good is
## always known.
func good_known(r: String) -> bool:
	return not D.WORKSHOP_GOODS.has(r) or Later.of("chain").met(self, r)

# --- ingredients: a recipe is D.B[id]["in"] -> D.B[id]["out"] ---

## What a building keeps in its own stock to work with, and how much of each fits: ingredients for a few batches
## (twice D.STOCK_BATCHES, so that one trip to the stores lasts a while), medicine for a healer, goods for the bazaar's
## tables, the next lots a Chitty merchant will sell abroad. Carriers bring these from the stores.
func wants(b: Bld) -> Dictionary:
	var def: Dictionary = D.B[b.id]
	var out := {}
	if not (def.has("in") or def.has("keep") or def.has("sell") or def.has("pour")):
		return out
	var m := D.level_mult(b.lvl)
	for r: String in def.get("in", {}):
		out[r] = float(def["in"][r]) * 2.0 * D.STOCK_BATCHES * m * (D.WATER_JAR if r == "air" else 1.0)
	for r: String in def.get("pour", {}):   # tavern
		out[r] = float(def["pour"][r]) * m
	for r: String in def.get("any", {}):
		out[r] = float(def["any"][r]) * 2.0 * D.STOCK_BATCHES * m
	var alt = ways.alts(b)   # a better ingredient, and the one it stands for
	for r: String in alt:
		out[r] = float(alt[r]) * 2.0 * D.STOCK_BATCHES * m
	for r: String in def.get("keep", {}):
		out[r] = float(def["keep"][r]) * m
	for r: String in def.get("sell", {}):
		out[r] = float(def["sell"][r]) * D.STOCK_BATCHES * m if def.get("abroad", false) else D.PASAR_STOCK * m
	return out

## True for a workshop that turns ingredients into goods (or, the Chitty house, goods into gold).
func is_recipe(b: Bld) -> bool:
	var def: Dictionary = D.B[b.id]
	return def.has("cycle") and (def.has("in") or def.get("abroad", false))

## True when everything for one batch is in the building's own stock (carriers bring it from the stores).
func has_inputs(b: Bld) -> bool:
	if not is_recipe(b):
		return true
	if D.B[b.id].get("abroad", false):
		return _lot(b) != ""
	return missing(b).is_empty()

## Which ingredients one batch still lacks. For "one of these" ingredients the first is named when none is at hand.
## (With a better way at hand the batch is counted by that; otherwise by the usual recipe.)
func missing(b: Bld) -> Array[String]:
	var def := recipe(b)
	var out: Array[String] = []
	for r: String in def.get("in", {}):
		if stock_of(b, r) < float(def["in"][r]) - 0.01:
			out.append(r)
	for r: String in def.get("pour", {}):   # tavern
		if stock_of(b, r) < 1.0:
			out.append(r)
	var any: Dictionary = def.get("any", {})
	if not any.is_empty() and _any_pick(b) == "":
		out.append(any.keys()[0])
	return out

## Of the "one of these" ingredients, the one to use now: the one the building holds most of ("" if none will do).
func _any_pick(b: Bld) -> String:
	var any: Dictionary = D.B[b.id].get("any", {})
	var best := ""
	for r: String in any:
		if stock_of(b, r) >= float(any[r]) - 0.01 and (best == "" or stock_of(b, r) > stock_of(b, best)):
			best = r
	return best

## Use up the ingredients for one batch from the building's own stock.
func use_inputs(b: Bld) -> void:
	var def := recipe(b)
	ways.begin(b)
	for r: String in def.get("in", {}):
		stock_take(b, r, float(def["in"][r]))
	var pick := _any_pick(b)
	if pick != "":
		stock_take(b, pick, float(def["any"][pick]))

## The Chitty merchant's next lot: the most valuable good in the house ("" if there is nothing to sell).
func _lot(b: Bld) -> String:
	var best := ""
	var bv := 0.0
	for r: String in D.B[b.id].get("sell", {}):
		var v := minf(stock_of(b, r), float(D.B[b.id]["sell"][r])) * float(D.PRICE[r])
		if stock_of(b, r) >= 1.0 and v > bv:
			bv = v
			best = r
	return best

## How much of a good a building may take out of the stores right now. Food is left alone when the kampung is short
## of it, unless it is cooked into meals; the Chitty merchant takes only the surplus above D.CHETTI_KEEP; the bazaar
## never takes the last of anything.
func available(b: Bld, r: String) -> float:
	var def: Dictionary = D.B[b.id]
	var n := float(res.get(r, 0.0))
	if def.get("abroad", false):
		return n - float(D.CHETTI_KEEP.get(r, 0.0))
	if def.has("sell"):
		n -= 20.0
	if r in D.FOOD and out_res(b) != "makanan" and food_days() < D.FOOD_WARN_DAYS:
		return 0.0
	return n

## What a carrier should bring this building next: [resource, amount], or [] when nothing is running low (or the
## stores have none, or someone is already on the way with it).
func to_fetch(b: Bld) -> Array:
	var def: Dictionary = D.B[b.id]
	var w := wants(b)
	if w.is_empty() or b.workers <= 0:
		return []
	var any: Dictionary = def.get("any", {})
	var have_any := false
	for r: String in any:
		if stock_of(b, r) >= 2.0 * float(any[r]):
			have_any = true
	var alt = ways.alts(b)
	var best := ""
	var bu := 0.0
	var bn := 0.0
	for r: String in w:
		if any.has(r) and have_any:
			continue   # one of the alternatives is well stocked: that will do
		var have := stock_of(b, r)
		var low := float(w[r]) * 0.5
		if alt.has(r):
			# the better ingredient is fetched like any other; what it stands for only while none of it can be had
			var with = ways.stands_for(b, r)
			if with != "" and (stock_of(b, with) >= 2.0 * float(alt[with]) or piles.reach(b, with) >= float(alt[with])):
				continue
			low = 2.0 * float(alt[r])
		elif def.get("in", {}).has(r):
			low = 2.0 * float(def["in"][r])   # top up before the last two batches are gone
		elif any.has(r):
			low = 2.0 * float(any[r])
		var room := float(w[r]) - have
		var n := minf(minf(room, piles.reach(b, r)), D.CARRY)   # (the stores, and what lies at the makers)
		if have >= low or n < 1.0 or (agents != null and agents.on_way(b, r)):
			continue
		var u := 1.0 - have / low + (0.001 * float(res[r]) if any.has(r) else 0.0)   # of the alternatives, the plentiful one
		if u > bu:
			bu = u
			best = r
			bn = n
	return [best, floorf(bn)] if best != "" else []

# --- carrying: every trip is (from building, to building, resource, amount) ---

## A carrier picks goods up. From a store (palace, granary) they come out of the town's stores, anywhere else out of
## the building's own stock. Returns what the carrier got.
func pickup(from: Bld, r: String, n: float) -> float:
	if from == null:
		return 0.0
	if D.is_store(from.id):
		var got := minf(n, float(res.get(r, 0.0)))
		res[r] = float(res.get(r, 0.0)) - got
		stamp += 1
		if got > 0.0:
			changed.emit()
		return got
	var took := stock_take(from, r, n)
	piles.took(from, r, took)   # (SiteStock: a piece leaves the pile, for a reason)
	return took

## A carrier puts goods down. At a store they join the town's stores (and count as the source's delivery);
## at any other building they go into its own stock, and what does not fit goes on to the stores.
func dropoff(from: Bld, to: Bld, r: String, n: float, at: Vector3) -> void:
	if to != null and blds.has(to) and not D.is_store(to.id):
		var put := stock_put(to, r, n)
		if to.id == Later.of("moving").LANDING and from != null:
			from.del_day += put   # (logs laid at a Log Landing are as good as home: the raft takes them in)
		piles.laid(from, to, r, put, n - put)   # (SiteStock: home from the wilds onto the pile, or straight from a pile to a workshop)
		n -= put
		if n < 0.01:
			changed.emit()
			return
	deliver(from, r, n, at)

## Goods have reached the town's stores.
func deliver(b: Bld, r: String, n: float, at: Vector3) -> void:
	var got := add(r, n, at)
	piles.note_brought(b, r, got, n)
	if b != null:
		b.del_day += got
	changed.emit()

## What the villagers do at this time of day: "work", "evening" (free time before bed) or "sleep".
## The times are fractions of a day in data.gd, so they hold for any day length.
func phase() -> String:
	var t: float = sky.t
	if t >= D.WAKE_AT or t < D.WORK_END:
		return "work"
	return "evening" if t < D.SLEEP_AT else "sleep"

## True while a building's workers should be at their posts (most: dawn to D.WORK_END; a warung or the night
## bazaar: the afternoon and the evening — see "shift" in data.gd).
func on_shift(b: Bld) -> bool:
	if b.id == "tukar" and run == null and sky.t >= D.WORK_END and sky.t < Later.of("market").TILL:
		return true   # the market keeps open for those who come after work
	return D.in_shift(b.id, sky.t)

## How fast everyone works: half speed when hungry, and up to 10 % more or less with happiness.
func work_mult() -> float:
	return (0.5 if hungry else 1.0) * (1.0 + D.HAPPY_WORK * (happy - 50.0) / 50.0) * rule("work")

## Why a work site is making nothing right now ("" = it is working). One place decides; panels, markers and
## the villagers' animation all read b.idle_reason.
func idle_reason(b: Bld) -> String:
	var def: Dictionary = D.B[b.id]
	if b.slots <= 0:
		return ""
	if b.woe != "":
		return b.woe   # under water, alight or being mended: see Hazard
	if b.workers <= 0:
		return "no_worker"
	if def.get("fell", false) and b.no_tree:
		return "no_tree"
	var r := out_res(b)
	if r != "" and def.has("cycle") and stock_of(b, r) > 0.0 and stock_of(b, r) >= stock_cap(b) - 0.01:   # (nothing there: no need to work out how much there may be)
		if r == "air" and homewater.on() and def.has("enough") and float(res[r]) >= float(def["enough"]):
			return "enough"   # plenty in the stores and the Well's own jars full: it waits for the homes to come and take it
		return "store_full" if (r != "emas" and float(res[r]) >= cap - 0.5) else "stock_full"
	if not on_shift(b):
		if def.get("watch", false):
			return ""   # the night watch rests by day
		if phase() == "work":
			return "closed"   # a warung or bazaar by day: it opens later
		return "asleep" if phase() == "sleep" else "evening"
	if fest != null and fest.shut(b): return "holiday"  # fest
	if is_recipe(b) and b.prog <= 0.0 and not has_inputs(b):
		return "no_input"
	if def.has("pour") and not missing(b).is_empty():
		return "no_input"   # tavern: the jars are empty
	if def.has("grill") and float(res["ikan"]) < 1.0:
		return "no_fish"
	if def.has("enough") and b.prog <= 0.0 and float(res[r]) >= float(def["enough"]) and not (r == "air" and homewater.on() and stock_of(b, r) < stock_cap(b, r) - 0.01):   # (a Well goes on until it is full itself: the homes draw there)
		var ch := find("chetti")
		if ch == null or ch.workers <= 0 or not (D.B["chetti"]["sell"] as Dictionary).has(r):
			return "enough"   # plenty in the stores and nobody to sell the surplus abroad: no point making more
	return ""

## What holds a working site back: hunger, a long walk to storage, no path at the door.
func work_hint(b: Bld) -> String:
	if b.slots <= 0 or b.workers <= 0:
		return ""
	if hungry:
		return "hungry"
	if is_far(b):
		return "far"
	if out_res(b) != "" and not b.road and not repave.up():   # (while the roads are up nobody needs telling)
		return "no_road"
	return ""

## Goods per minute reaching storage while the crew is at work: making them plus carrying them.
func arrives(b: Bld) -> float:
	var def: Dictionary = D.B[b.id]
	if b.workers <= 0 or out_res(b) == "":
		return 0.0
	var wf := work_mult()
	var haul = (2.0 * b.trip + D.HANDLE) * moving.haul_share(b)   # (less where the loads are bigger or a sledge fetches them: Moving)
	if def.has("cycle"):
		return D.SLACK * batch(b) * b.workers * 60.0 / (float(recipe(b)["cycle"]) * b.slots / wf + haul)
	if def.get("fell", false) and not b.no_tree:
		return D.SLACK * batch(b) * b.workers * 60.0 / (D.CHOP_TIME / wf + haul)
	return 0.0

## Share of the crew's time that goes into making rather than carrying (1 = storage next door).
func haul_eff(b: Bld) -> float:
	var def: Dictionary = D.B[b.id]
	var work: float = float(recipe(b)["cycle"]) * b.slots if def.has("cycle") else D.CHOP_TIME
	return work / (work + (2.0 * b.trip + D.HANDLE) * moving.haul_share(b))

## True when carrying costs this site so much of its day that a road or a nearer store would clearly help.
func is_far(b: Bld) -> bool:
	if out_res(b) == "" or b.drop == null:
		return false
	if moving.serves(b):
		return false   # a buffalo sledge fetches what is made there (Moving)
	if D.B[b.id].get("fell", false):
		return b.trip > D.FAR_TRIP   # woodcutters always walk to the trees; only a long way counts
	return haul_eff(b) < D.FAR_EFF

## Goods per minute reaching storage averaged over day and night (the recorded figure when there is one).
func day_rate(b: Bld) -> float:
	if b.workers <= 0:
		return 0.0
	if b.del_avg >= 0.0:
		return b.del_avg
	if b.id == "pemburu":
		return b.workers * 4.0 * D.per_worker(b.id, b.lvl)
	return arrives(b) * D.shift_frac(b.id) * 0.95

# ---------- trees and clearings ----------
# Woodcutters fell real tiles of jungle. A cleared tile can be walked on and paved; left unpaved it grows back.

## A tile of trees a camp can reach: the nearest one at the jungle's edge within D.CHOP_RANGE.
## (`skip`: tiles that somebody else is felling.)
func find_tree(b: Bld, skip := {}) -> Vector2i:
	var c := Vector2(b.i + b.w() * 0.5, b.j + b.d() * 0.5)
	var best := Vector2i(-1, -1)
	var bd := 1e9
	# land the player has marked comes first, and from farther off
	var keep := b.tree.x >= 0 and terrain.has_trunk(b.tree.x, b.tree.y) and tree_stand(b.tree, 0).x >= 0 and not skip.has(b.tree)   # stand: a trunk, not just undergrowth
	if keep and marked.has(b.tree):
		return b.tree
	for t: Vector2i in marked:
		var d := Vector2(t.x + 0.5, t.y + 0.5).distance_to(c)
		if d > D.MARK_RANGE or not terrain.has_trunk(t.x, t.y) or skip.has(t):
			continue
		if tree_hp.has(t):
			d -= 1.5
		if d < bd and tree_stand(t, 0).x >= 0:
			bd = d
			best = t
	if best.x >= 0:
		b.tree = best
		b.no_tree = false
		return best
	if keep:
		return b.tree
	var r := int(ceil(D.CHOP_RANGE))
	for j in range(b.j - r, b.j + r + 2):
		for i in range(b.i - r, b.i + r + 2):
			if not terrain.has_trunk(i, j):   # stand
				continue
			var t := Vector2i(i, j)
			var d := Vector2(i + 0.5, j + 0.5).distance_to(c)
			if d > D.CHOP_RANGE or skip.has(t):
				continue
			if tree_hp.has(t):
				d -= 1.5   # finish a tile that is already half cut
			if d < bd and tree_stand(t, 0).x >= 0:
				bd = d
				best = t
	b.tree = best
	b.no_tree = best.x < 0
	return best

## A free tile beside a tile of trees where a woodcutter can stand (k picks among them); (-1, -1) if none.
func tree_stand(t: Vector2i, k: int) -> Vector2i:
	var ok: Array[Vector2i] = []
	for d: Vector2i in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
		var n := t + d
		if n.x < 0 or n.y < 0 or n.x >= Terrain.N or n.y >= Terrain.N:
			continue
		if not terrain.has_trunk(n.x, n.y) and walk_ok(n.x, n.y) and not is_solid(n):   # stand: undergrowth can be stood in
			ok.append(n)
	return ok[k % ok.size()] if not ok.is_empty() else Vector2i(-1, -1)

## One load of logs has been cut from a tile; the trees fall when the last load is taken. True if they fell.
func chop(t: Vector2i) -> bool:
	var full := D.MARK_CHOPS if marked.has(t) else D.TREE_CHOPS
	var left := mini(int(tree_hp.get(t, full)), full) - 1   # (an older save may still count six)
	if left > 0:
		tree_hp[t] = left
		return false
	tree_hp.erase(t)
	_fell(t.x, t.y)
	if marked.has(t):
		open_land(t)   # the stumps are grubbed out: meadow from now on
		return true
	cleared[t] = D.regrow_secs()
	for d: Vector2i in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
		_brush(t + d)
	recompute()
	return true

# ---------- clearing land for good ----------
# The player marks jungle with the "clear land" tool. Woodcutters fell marked tiles first; what they fell there does
# not grow back: it is meadow, to build on. Undergrowth without a tree goes as soon as there is open ground beside it.

## May this tile be marked (or is it marked already)?
func can_mark(t: Vector2i) -> bool:
	return marked.has(t) or terrain.can_open(t.x, t.y)

## Marks a tile of jungle for clearing. A tile that is felled already becomes meadow at once. False if nothing changed.
## `hold`: the finger is still at it (Laying): nothing is opened yet, so that it can be taken back, and the caller shows
## the marks; settle_marks() then does the rest.
func mark_land(t: Vector2i, hold := false) -> bool:
	if marked.has(t) or not terrain.can_open(t.x, t.y):
		return false
	if hold:
		marked[t] = true
		return true
	if terrain.is_cleared(t.x, t.y):
		open_land(t)
		return true
	marked[t] = true
	_brush(t)
	_show_marks()
	return true

func unmark_land(t: Vector2i, hold := false) -> bool:
	if not marked.has(t):
		return false
	marked.erase(t)
	if tree_hp.has(t):
		tree_hp[t] = mini(int(tree_hp[t]), D.TREE_CHOPS)
	if not hold:
		_show_marks()
	return true

## The player is done marking: what was felled already, or is only undergrowth by open ground, becomes meadow now.
func settle_marks() -> void:
	for t: Vector2i in marked.keys():
		if marked.has(t) and terrain.is_cleared(t.x, t.y):
			open_land(t)
		else:
			_brush(t)

## A marked tile with nothing but undergrowth on it is cleared as soon as open ground lies beside it.
func _brush(t: Vector2i) -> void:
	if not marked.has(t) or terrain.has_trunk(t.x, t.y):
		return
	for d: Vector2i in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
		var k := terrain.tile(t.x + d.x, t.y + d.y)
		if k == Terrain.GRASS or k == Terrain.SAND or k == Terrain.CLEARED:
			open_land(t)
			return

## The jungle on this tile is gone for good: meadow. Undergrowth marked beside it goes with it.
func open_land(t: Vector2i) -> void:
	var todo: Array[Vector2i] = [t]
	var any := false
	while not todo.is_empty():
		var q: Vector2i = todo.pop_back()
		if not terrain.open_land(q.x, q.y):
			continue
		any = true
		opened[q] = true
		marked.erase(q)
		cleared.erase(q)
		planted.erase(q)
		tree_hp.erase(q)
		stats["opened"] = int(stats.get("opened", 0)) + 1
		for d: Vector2i in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
			var n := q + d
			if marked.has(n) and not terrain.has_trunk(n.x, n.y):
				todo.append(n)
	if any:
		_show_marks()
		recompute()
		changed.emit()

func _show_marks() -> void:
	terrain.show_marks(marked.keys().filter(func(t: Vector2i) -> bool: return not felling.is_falling(t)))

## Marked land that has a tree on it and a camp of woodcutters within reach / without one.
func marks_reach() -> Array:
	var n := [0, 0]
	for t: Vector2i in marked:
		var ok := false
		for b in blds:
			if D.B[b.id].get("fell", false) and Vector2(t.x + 0.5, t.y + 0.5).distance_to(Vector2(b.i + 1.0, b.j + 1.0)) <= D.MARK_RANGE:
				ok = true
				break
		n[0 if ok else 1] += 1
	return n

## A clearing the foresters of a nursery can replant: the nearest bare one within D.PLANT_RANGE that nobody is
## on the way to (taken) and nothing is built or paved on; (-1, -1) if there is none.
func find_clearing(b: Bld, taken: Array = []) -> Vector2i:
	var c := Vector2(b.i + b.w() * 0.5, b.j + b.d() * 0.5)
	var best := Vector2i(-1, -1)
	var bd := 1e9
	for t: Vector2i in cleared:
		if planted.has(t) or occ.has(t) or repave.beds.has(t) or taken.has(t) or logs.lying.has(t) or float(cleared[t]) < 4.0:
			continue
		var d := Vector2(t.x + 0.5, t.y + 0.5).distance_to(c)
		if d <= D.PLANT_RANGE and d < bd and walk_ok(t.x, t.y):
			bd = d
			best = t
	return best

## The clearings for the save: [i, j, seconds left], with a fourth entry for those set with saplings.
func clearings_save() -> Array:
	var cl: Array = []
	for t: Vector2i in cleared:
		cl.append([t.x, t.y, int(cleared[t]), 1] if planted.has(t) else [t.x, t.y, int(cleared[t])])
	return cl

## ... and back from it, less the time the player was away. Returns the tiles that are still bare.
func clearings_load(list: Array, away: float) -> Array:
	var cl: Array = []
	for e: Array in list:
		if float(e[2]) > away:   # the jungle kept growing while the player was away
			var t := Vector2i(int(e[0]), int(e[1]))
			cl.append([t.x, t.y])
			cleared[t] = float(e[2]) - away
			if e.size() > 3:
				planted[t] = true   # the saplings show again at the next tick
	return cl

## [saplings growing, bare clearings] within a nursery's reach.
func clearings(b: Bld) -> Array:
	var c := Vector2(b.i + b.w() * 0.5, b.j + b.d() * 0.5)
	var n := [0, 0]
	for t: Vector2i in cleared:
		if not occ.has(t) and Vector2(t.x + 0.5, t.y + 0.5).distance_to(c) <= D.PLANT_RANGE:
			n[0 if planted.has(t) else 1] += 1
	return n

## Saplings are set on a clearing: it is forest again after D.SAPLING_SECS. False if it could not be planted.
func plant(t: Vector2i) -> bool:
	if not cleared.has(t) or planted.has(t) or occ.has(t) or repave.beds.has(t):
		return false
	planted[t] = true
	cleared[t] = minf(float(cleared[t]), D.SAPLING_SECS)
	terrain.sapling(t.x, t.y, SAPLING_FROM)
	return true

const SAPLING_FROM := 0.2   # how big saplings are when set, as a share of the grown tree
const SAPLING_TO := 0.55    # ... and just before they close into forest again

func _tick_clearings(dt: float) -> void:
	var grown: Array[Vector2i] = []
	for t: Vector2i in cleared.keys():
		if occ.has(t) or repave.beds.has(t):   # (a lane taken up to be laid again is a lane still)
			cleared[t] = D.regrow_secs()   # paved: nothing grows; lifting the path starts the wait again
			if planted.has(t):
				planted.erase(t)
				terrain.sapling(t.x, t.y, 0.0)
			continue
		cleared[t] = float(cleared[t]) - dt
		if planted.has(t) and float(cleared[t]) > 0.0:
			terrain.sapling(t.x, t.y, lerpf(SAPLING_TO, SAPLING_FROM, clampf(float(cleared[t]) / D.SAPLING_SECS, 0.0, 1.0)))
		if float(cleared[t]) <= 0.0:
			cleared.erase(t)
			planted.erase(t)
			_regrow(t.x, t.y)
			grown.append(t)
	if not grown.is_empty():
		recompute()
		if agents:
			agents.unstick(grown)

func _regrow_all() -> void:
	for t: Vector2i in cleared.keys():
		_regrow(t.x, t.y)
	cleared.clear()
	planted.clear()
	tree_hp.clear()
	marked.clear()
	opened.clear()
	terrain.set_opened([])
	_show_marks()

# ---------- terrain hooks ----------
# Felling, clearings and ore deposits live in terrain.gd; these are the game's names for them.

func is_tree(i: int, j: int) -> bool:
	return terrain.is_tree(i, j)

## Is there forest close to this place (the Fibre Shelter gathers a little more there)?
func by_forest(c: Vector3) -> bool:
	var n := 0
	for j in range(int(c.z) - 4, int(c.z) + 5):
		for i in range(int(c.x) - 4, int(c.x) + 5):
			if terrain.is_tree(i, j):
				n += 1
				if n >= D.FOREST_TREES:
					return true
	return false

func is_cleared(i: int, j: int) -> bool:
	return terrain.is_cleared(i, j)

func _fell(i: int, j: int) -> void:
	terrain.fell(i, j)

func _regrow(i: int, j: int) -> void:
	terrain.regrow(i, j)

func road_ok(i: int, j: int) -> bool:
	return terrain.road_ok(i, j)

func walk_ok(i: int, j: int) -> bool:
	return terrain.walkable(i, j)

func _set_cleared(tiles: Array) -> void:
	terrain.set_cleared(tiles)

## May a mine stand with its top-left corner on this tile?
func ore_ok(i: int, j: int, ignore: Bld = null) -> bool:
	if ignore != null and ignore.i == i and ignore.j == j:
		return true
	for dj in 2:
		for di in 2:
			var t := Vector2i(i + di, j + dj)
			if occ.has(t) and occ[t] != ignore:
				return false
	return terrain.deposit_at(i, j)

func bonus(b: Bld) -> float:
	var m = 1.0 + b.boost + (Later.of("hazard").SILT if b.silt > 0.0 else 0.0)
	match b.id:
		"sawah": m += hero_bonus("timah") + effect("padi") + study("almanac")
		"kedai": m += hero_bonus("meilan") + effect("trade") + study("charts")
		"chetti": m += effect("trade") + study("charts")
		"kebun", "ladang": m += effect("spice") + study("almanac")
		"pemburu": m += effect("hunt")
	return m + site_mod(b.id)

## What the places of worship add right now for an effect in D.EFFECT (0 when none stands).
func effect(k: String) -> float:
	return float(fx.get(k, 0.0))

## What the chosen place adds to (or takes from) a trade: a building id, or "trade" for harbour deals.
func site_mod(k: String) -> float:
	return float((Terrain.site()["mods"] as Dictionary).get(k, 0.0))

## What the crew makes per minute while everyone is at their post (before anything is carried away).
func rate(b: Bld) -> Dictionary:
	var def: Dictionary = D.B[b.id]
	var out := {}
	var r := out_res(b)
	if r == "" or b.slots <= 0:
		return out
	var wf := work_mult()
	if def.has("cycle"):
		out[r] = float(b.workers) / b.slots * 60.0 / float(recipe(b)["cycle"]) * batch(b) * wf
	elif def.get("fell", false) and not b.no_tree:
		out[r] = b.workers * 60.0 / D.CHOP_TIME * batch(b) * wf
	return out

func tax_rate() -> float:
	return pop * 0.55 * (0.6 + 0.4 * istana_lvl()) * (1.0 + seri * 0.01) * (1.0 + D.HAPPY_TAX * (happy - 50.0) / 50.0) * (1.0 + study("ledger"))

func _unlock_heroes() -> void:
	for h: String in D.HERO_ORDER:
		if hero_lvl(h) > 0:
			continue
		var u: String = D.HEROES[h]["unlock"]
		var ok := u == "start" or (u == "istana4" and istana_lvl() >= 4) or (u != "istana4" and find(u) != null)
		if ok:
			heroes[h] = 1
			if not loading:
				toast.emit("★ " + L.t("h_" + h), 2)
				story.note("hero", ["h:" + h])
			if agents:
				agents.sync()

func hero_up(h: String) -> bool:
	var lv := hero_lvl(h)
	if lv <= 0 or lv >= D.HERO_MAX:
		return false
	var c := D.hero_cost(lv)
	if not afford(c):
		return false
	pay(c)
	heroes[h] = lv + 1
	recompute()
	return true

func train() -> String:
	if find("gelanggang") == null:
		return L.t("need_troops")
	if train_t >= 0.0:
		return L.t("training")
	if troops >= troop_cap:
		return L.t("limit")
	if free_pop <= 0 and pop - troops <= 1:
		return L.t("no_free_pop")
	if not afford(train_cost()):
		return L.t("not_enough")
	_train_keris = train_cost().has("keris")
	pay(train_cost())
	train_t = 12.0
	return ""

func train_cost() -> Dictionary:
	var c := {"padi": 40 + troops * 15, "emas": 25 + troops * 15}
	if float(res["keris"]) >= 1.0:
		c["keris"] = 1             # a keris from the forge arms the new warrior (and spares the tin)
	elif troops >= D.TIN_FROM:
		c["timah"] = D.TIN_TRAIN   # tin for the spearheads of a growing guard
	return c

# ---------- quests ----------

func quest_progress() -> Array:
	if quest >= tasks().size():
		return [1, 1]
	var q := quest_def()
	var cur := 0
	match q[1]:
		"build": cur = built(q[2])   # site
		"pop": cur = pop
		"stat": cur = int(stats.get(q[2], 0))   # (feasts are counted from the first one on)
		"istana": cur = istana_lvl()
		"troops": cur = troops
		"herolvl":
			for h: String in heroes:
				cur = maxi(cur, int(heroes[h]))
		"seri": cur = seri
		"have": cur = int(res[q[2]])
		"sig":
			for b in blds:
				if D.B[b.id].has("comm") and D.B[b.id]["comm"] != founder():
					cur += 1
		"comm": cur = communities().size()
		"faith": cur = harmony
		"happy": cur = int(happy)
	return [mini(cur, int(q[3])), int(q[3])]

func claim_quest() -> void:
	if not quest_ok or quest >= tasks().size():
		return
	var rew: Dictionary = quest_def()[4]
	var ist := find("istana")
	if run == null:   # (in a short run it is paid by itself)
		gathered.emit(ist.center() + Vector3(0, 1.4, 0), rew, ist)
	for k: String in rew:
		res[k] = float(res[k]) + float(rew[k])
		floater.emit(ist.center() + Vector3(randf_range(-1, 1), 1.5, randf_range(-1, 1)), "+%d" % int(rew[k]), k)
	quest += 1
	quest_ok = false
	changed.emit()

# ---------- trade ----------

func make_deals(kind: String) -> Array:
	var pel := find("pelabuhan")
	var n := 2 + pel.lvl
	var mult := (1.0 + 0.1 * (pel.lvl - 1)) * (1.0 + hero_bonus("nakhoda")) * (1.0 + seri * 0.004) * (1.0 + site_mod("trade")) * (1.0 + effect("trade"))
	var deals: Array = []
	var pool: Array = []
	for r: String in D.RES:   # everything with a price can be sold (a workshop good once the kampung knows it)
		if r != "emas" and RATES.has(r) and good_known(r):
			pool.append(r)
	pool.sort_custom(func(a: String, b: String) -> bool: return float(res[a]) * float(RATES[a]) > float(res[b]) * float(RATES[b]))
	for k in n - 1:
		var r: String = pool[k % pool.size()]
		var q := int(clampf(float(res[r]) * randf_range(0.3, 0.6), 10.0, 40.0 + 25.0 * pel.lvl) / 5.0) * 5
		var price := q * float(RATES[r]) * mult * randf_range(0.9, 1.3) * (1.35 if (kind == "junk" and r == "rempah") else 1.0)
		deals.append({"give": {r: q}, "get": {"emas": int(round(price))}, "done": false})
	var br := "kayu" if float(res["kayu"]) <= float(res["padi"]) else "padi"   # they bring what the kampung is short of
	var bq := 50 + 50 * pel.lvl
	deals.append({"give": {"emas": int(round(bq * float(RATES[br]) * 2.2))}, "get": {br: bq}, "done": false})
	armour.offer(deals)   # now and then a coat from across the sea
	return deals

# ---------- the barter market ----------

## The market, once it stands; null before.
func market() -> Bld:
	var b := find("tukar")
	return b if b != null and not works.is_site(b) else null

func market_rate() -> float:
	var b := market()
	return float(D.MARKET_RATE[clampi(b.lvl, 1, 3)]) + study("charts") if b != null else 0.0

# ---------- the score ----------

const SCORE_ROWS := ["people", "happy", "palace", "buildings", "levels", "beauty", "treasury", "heroes", "learning"]
const SCORE_ICON := {"people": "people", "happy": "heart", "palace": "star", "buildings": "home", "levels": "up", "beauty": "tree", "treasury": "emas", "heroes": "shield", "learning": "learn"}

## What the kampung has come to, row by row: {row: [what there is, the points for it]}. The total is the sum of the points.
func score_parts() -> Dictionary:
	var n := 0
	var ups := 0
	for b in blds:
		if Works.takes(b.id) and D.B[b.id]["cat"] != "decor" and not works.is_site(b):
			n += 1
			ups += maxi(0, b.lvl - 1)
	var champs := 0
	for h: String in heroes:
		if int(heroes[h]) > 0:
			champs += 1
	var done := 0
	for k: String in studies:
		if float(studies[k]) >= 1.0:
			done += 1
	var gold := int(res.get("emas", 0.0))
	return {
		"people": [pop, pop * 10],
		"happy": [int(round(happy)), int(round(happy)) * 5],
		"palace": [istana_lvl(), istana_lvl() * 300],
		"buildings": [n, n * 5],
		"levels": [ups, ups * 15],
		"beauty": [seri, maxi(0, seri) * 2],
		"treasury": [gold, mini(gold, 20000) / 20],
		"heroes": [champs, champs * 100],
		"learning": [done, done * 150],
	}

static func score_of(parts: Dictionary) -> int:
	var s := 0
	for k: String in parts:
		s += int((parts[k] as Array)[1])
	return s

# ---------- the town planner ----------

var plan_q: Array[Vector2i] = []   # a chosen plan's tiles still to be laid, in order
var plan_n := 0                    # how many of it lie already
var plan_far := false              # it may pave a bank that nobody can walk or row to as well (Repave: where buildings stand, lanes may lie)
var _plan_t := 0.0

func planner_ok() -> bool:
	return istana_lvl() >= Planner.UNLOCK

## The player has chosen a plan: "" when the laying begins, else why not. Each path is paid as it is laid.
func plan_lay(tiles: Array) -> String:
	if not planner_ok():
		return L.t("need_istana", [Planner.UNLOCK])
	if tiles.is_empty() or not afford(repave.cost_for(tiles.size())):   # (paving that is kept is laid first, for nothing)
		return L.t("not_enough")
	plan_q.clear()
	plan_far = false
	repave.want.clear()
	for t: Vector2i in tiles:
		plan_q.append(t)
	plan_n = 0
	toast.emit(L.t("plan_begun", [tiles.size()]), 0)
	return ""

func _tick_plan(dt: float) -> void:
	if plan_q.is_empty():
		return
	_plan_t += dt
	while _plan_t >= 0.05 and not plan_q.is_empty():
		_plan_t -= 0.05
		var t: Vector2i = plan_q.pop_front()
		var no := can_place("jalan", t.x, t.y)
		if no != "" and not (no == "need_boat" and plan_far):
			continue   # something stands there by now
		if count("jalan") >= D.limit("jalan", istana_lvl()) or not afford(repave.road_cost(t)):
			plan_q.clear()
			toast.emit(L.t("plan_stopped", [plan_n]), 1)
			return
		place("jalan", t.x, t.y)
		plan_n += 1
		if plan_n % 5 == 1:
			sound.emit("build", Vector3(t.x + 0.5, 0.1, t.y + 0.5))
		if plan_q.is_empty():
			toast.emit(L.t("plan_done", [plan_n]), 2)
			changed.emit()
	if plan_q.is_empty():
		_plan_t = 0.0
		repave.want.clear()

# ---------- the academy's studies ----------

var studies := {}        # study -> how far it has got (1 = done, for good)
var study_now := ""      # the one the scholars are at

## What a finished study is worth (0 while it is not finished).
func study(k: String) -> float:
	return float(D.STUDIES[k]["v"]) if float(studies.get(k, 0.0)) >= 1.0 else 0.0

func academy() -> Bld:
	var b := find("akademi")
	return b if b != null and not works.busy(b) else null

func study_pick(k: String) -> void:
	if D.STUDIES.has(k) and float(studies.get(k, 0.0)) < 1.0:
		study_now = k
		changed.emit()

## The share of the present study done in a second (0: nobody at the desks, or nothing left to study).
func study_rate() -> float:
	var b := academy()
	if b == null or study_now == "" or not b.staffed() or not on_shift(b):
		return 0.0
	var at := clampf(float(maxi(b.active, b.manned)) / maxf(1.0, float(D.B["akademi"]["workers"])), 0.0, 1.5)
	return at * (0.5 + 0.5 * b.lvl) / (float(D.STUDIES[study_now]["days"]) * DaySky.DAY_LEN)

func _tick_studies(dt: float) -> void:
	if academy() == null:
		return
	if study_now == "" or float(studies.get(study_now, 0.0)) >= 1.0:
		study_now = ""
		for k: String in D.STUDY_ORDER:   # the next one, in the usual order, unless the player says otherwise
			if float(studies.get(k, 0.0)) < 1.0:
				study_now = k
				break
		if study_now == "":
			return
	var p := float(studies.get(study_now, 0.0)) + study_rate() * dt
	studies[study_now] = minf(p, 1.0)
	if p >= 1.0:
		toast.emit(L.t("study_done", [L.t("study_" + study_now)]) + " — " + L.t("sd_" + study_now, [int(round(float(D.STUDIES[study_now]["v"]) * 100.0))]), 2)
		sound.emit("unlock", academy().center())
		study_now = ""
		recompute()
		changed.emit()

func study_rows(b: Bld) -> Array:
	var out: Array = []
	if b.id != "akademi" or works.busy(b):
		return out
	if study_now == "":
		out.append(_row("learn", L.t("st_all"), "good", "tip_study"))
	else:
		out.append(_row(str(D.STUDIES[study_now]["icon"]), "%s %d%%" % [L.t("study_" + study_now), int(float(studies.get(study_now, 0.0)) * 100.0)], "" if study_rate() > 0.0 else "warn", "tip_study"))
	return out

static func market_worth(r: String) -> float:
	return 1.0 if r == "emas" else float(D.PRICE.get(r, 0.0))

## How much of `to` the market hands over for n of `from` (whole units; 0 when it is not a trade it does).
func market_get(from: String, to: String, n: float) -> int:
	if from == to or not D.MARKET.has(from) or not D.MARKET.has(to) or not good_known(from) or not good_known(to):
		return 0
	return int(floor(n * market_worth(from) * market_rate() / market_worth(to) + 0.0001))

## Why this trade cannot be done right now: "" when it can, otherwise the key of the line to show.
func market_block(from: String, to: String, n: float) -> String:
	var b := market()
	if b == null:
		return "mk_none"
	if b.workers <= 0:
		return "mk_no_trader"
	var got := market_get(from, to, n)
	if got <= 0:
		return "mk_small"
	if float(res.get(from, 0.0)) < n:
		return "not_enough"
	if to != "emas" and float(res[to]) + got > cap:
		return "mk_full"
	return ""

## Gives n of `from` and takes what the market hands over for it. Returns how much that was (0: no trade).
func market_trade(from: String, to: String, n: float) -> int:
	if market_block(from, to, n) != "":
		return 0
	var got := market_get(from, to, n)
	var b := market()
	pay({from: n})
	add(to, float(got), b.center() + Vector3(0, 1.0, 0.6))
	gathered.emit(b.center() + Vector3(0, 1.0, 0.6), {to: got}, b)
	stats["trades"] = int(stats["trades"]) + 1
	changed.emit()
	return got

## Why this deal with the ship cannot be done right now: "" when it can, otherwise the key of the line to show.
func deal_block(k: int) -> String:
	var deal: Dictionary = (ship["deals"] as Array)[k]
	if not afford(deal["give"]):
		return "not_enough"
	for r: String in deal["get"]:   # (as at the market: nothing is paid for that the stores cannot take)
		if res.has(r) and r != "emas" and float(res[r]) + float(deal["get"][r]) > cap:
			return "mk_full"
	return ""

func do_deal(k: int) -> bool:
	if ship.is_empty() or not ship.get("docked", false):
		return false
	var deal: Dictionary = (ship["deals"] as Array)[k]
	if deal["done"] or deal_block(k) != "":
		return false
	pay(deal["give"])
	var pel := find("pelabuhan")
	if deal["get"].has(Later.of("armour").COAT):
		armour.bought(pel)   # (no good of the stores: it goes straight to a warrior)
	else:
		for r: String in deal["get"]:
			add(r, float(deal["get"][r]), pel.center() + Vector3(0, 1.2, 1.5))
	gathered.emit(pel.center() + Vector3(0, 1.2, 1.5), deal["get"], pel)
	deal["done"] = true
	stats["trades"] = int(stats["trades"]) + 1
	story.dealt()
	changed.emit()
	return true

# ---------- main loop ----------

## One frame. A long frame (a slow device, or the fast-forward used by the automated checks) is cut into steps of
## at most 0.2 s, so that the kampung keeps pace with the sky: a working day must stay a working day.
func _process(dt: float) -> void:
	var n := clampi(int(ceil(dt / 0.2)), 1, 4) if dt > 0.1 else 1
	var h := minf(dt / n, 0.2)
	for k in n:
		stamp += 1
		_step(h)
		stamp += 1
		agents.tick(h)
		moving.tick(h)
		customs.tick(h)
		selling.tick(h)
		stall.tick(h)
		court.tick(h)
		outing.tick(h)
		works.tick(h)   # site
		piles.tick(h)
		homewater.tick(h)
		day_life.tick(h)
		tours.tick(h)
	_tick_plan(dt)
	repave.tick(dt)
	# every 20 seconds, by the clock on the wall: what is built while the game stands still is kept too. (Then only the
	# player changes anything: without a tap or a key since the last time there is nothing to write.)
	var now := Luck.ms()
	_save_t += minf((now - _save_at) / 1000.0, 1.0)
	_save_at = now
	if dt > 0.0:
		_save_due = true
	if _save_t > 20.0 and _save_due and not Loading.busy:
		_save_t = 0.0
		_save_due = false
		save_game()

func _input(ev: InputEvent) -> void:
	if ev.is_pressed():
		_save_due = true

func _step(dt: float) -> void:
	var night := sky.is_night()
	if was_night and not night:
		if agents.dawn():   # whoever came in the night is gone with it
			toast.emit(L.t("dawn_gone"), 0)
		day += 1
		_new_day()
		story.new_day()
		hayat.new_day()
		changed.emit()
	if night and not was_night and not calm():
		if (quest_id() == "q_tiger" or randf() < rule("tiger", float(Terrain.site()["tiger"]))):
			tiger_cd = randf_range(6.0, 22.0)
	was_night = night
	_full_t -= dt
	_hungry_t -= dt
	# production
	var rainy := 1.2 if sky.raining else 1.0
	var share := Turns.now() if run == null else 1
	var pic := Engine.get_process_frames()
	for b in blds:
		var def: Dictionary = D.B[b.id]
		# work goes on only while workers are at their posts (not at night, not while they carry goods away)
		# and stops when the site's own stock is full
		if b.slots > 0:
			if share <= 1 or (pic - b.uid) % share == 0:   # (a slow machine asks them in turns: Turns)
				b.idle_reason = idle_reason(b)
				b.hint = work_hint(b) if b.idle_reason == "" else ""
			b.fetch_t -= dt
		if def.has("cycle") and b.eff > 0.0 and b.woe == "" and stock_of(b) < stock_cap(b) - 0.01 and b.idle_reason != "enough":
			# a workshop takes the ingredients for a batch out of its own stock when it starts one
			var recipe := is_recipe(b)
			if recipe and b.prog <= 0.0 and has_inputs(b):
				use_inputs(b)
				b.prog = 0.01
			if not recipe or b.prog > 0.0:
				var sp := b.eff / b.slots * work_mult()
				if b.id == "sawah" or b.id == "kebun" or b.id == "ladang":
					sp *= rainy
				b.prog += dt * sp / float(recipe(b)["cycle"])
				if b.prog >= 1.0:
					b.prog = 0.0
					_made(b)
					changed.emit()
		if b.rice:
			_update_rice(b)
		elif b.fruit:
			_update_fruit(b)
		elif def.get("chain", "") == "wood":
			WoodScene.update(self, b, dt)   # the log that opens, the mound that is covered and drawn
		elif def.get("chain", "") == "cloth":
			ClothScene.update(self, b, dt)   # the cloth that grows on the loom, the lines that fill with colour
		elif MetalScene.AT.has(b.id) and run == null:
			if b.id == "lombong":
				ways.settle(b)   # tin or ore: what lies there of the other is brought in when the work changes
			MetalScene.update(self, b, dt)   # the furnace that breathes with the bellows, the blocks in their moulds
		elif b.id == "zirah" and run == null:
			Later.of("armour_scene").update(self, b, dt)   # the hide that is scraped clean, the cuirass on its post
	# tax
	_tax_acc += tax_rate() / 60.0 * dt
	_tax_t += dt
	if _tax_t > 20.0:
		_tax_t = 0.0
		var n := floorf(_tax_acc)
		_tax_acc -= n
		if n >= 1.0:
			add("emas", n, find("istana").center() + Vector3(0, 2.2, 0))
			changed.emit()
	# food
	_food_acc += pop * D.EAT * rule("eat") / 60.0 * dt
	if _food_acc >= 1.0:
		var need := floorf(_food_acc)
		_food_acc -= need
		# cooked meals are eaten first, and each goes further than raw food
		var meals := minf(ceilf(need / D.MEAL_FEEDS), floorf(float(res["makanan"])))
		res["makanan"] = float(res["makanan"]) - meals
		# how much of what the kampung eats is cooked, averaged over about a day (the food need reads this)
		meal_share = lerpf(meal_share, minf(1.0, meals * D.MEAL_FEEDS / need), clampf(need / maxf(1.0, pop * D.EAT * rule("eat") * DaySky.DAY_LEN / 60.0), 0.0, 1.0))
		need = maxf(0.0, need - meals * D.MEAL_FEEDS)
		for r: String in D.FOOD:
			var take := minf(need, float(res[r]))
			res[r] = float(res[r]) - take
			need -= take
		var hung := food() < 1.0
		if hung and not hungry and _hungry_t <= 0.0:
			_hungry_t = 60.0
			toast.emit(L.t("hungry"), 1)
		hungry = hung
		if not hung and _warn_t <= 0.0 and food_days() < D.FOOD_WARN_DAYS:
			_warn_t = 150.0
			toast.emit(L.t("food_low"), 1)
		changed.emit()
	_warn_t -= dt
	_thirst_t -= dt
	if _thirst_t <= 0.0:   # tavern
		_thirst_t = 20.0
		_thirst(false)
	# hunger that lasts drives villagers away, one at a time
	if hungry and pop > D.MIN_POP and not santai:
		_starve_t += dt
		if _starve_t >= D.STARVE_FIRST:
			_starve_t -= D.STARVE_NEXT
			_leave("left_hungry")
	else:
		_starve_t = 0.0
	# so does having no bed
	if homeless > 0 and pop > D.MIN_POP and not santai:
		_homeless_t += dt
		if _homeless_t >= D.homeless_secs():
			_homeless_t -= D.HOMELESS_NEXT
			_leave("left_homeless")
	# growth: a newcomer needs a free bed and food in the stores
	_grow_t += dt * rule("grow") * (1.0 + D.HAPPY_GROW * (happy - 50.0) / 50.0)   # a happy kampung draws people sooner
	if _grow_t > 13.0:
		_grow_t = 0.0
		if pop < pop_cap and homeless == 0 and not hungry and food() >= maxf(15.0, pop * D.EAT * rule("eat") * D.GROW_FOOD_DAYS * DaySky.DAY_LEN / 60.0):
			_arrive()
	_arrive_t -= dt
	_need_t += dt
	if _need_t >= 0.5:
		_need_t = 0.0
		_refresh_needs()
		_arm_guards()
		armour.tick(0.5)
	_sick_t += dt
	if _sick_t >= D.SICK_CHECK:
		_sick_t = 0.0
		if day > 1 and sick < 1 + pop / 12 and randf() < D.SICK_RATE * pop * (1.3 - float(needs.get("health", 0.5))):
			agents.fall_ill()
	_clear_t += dt
	if _clear_t >= 1.0:
		_tick_clearings(_clear_t)
		_tick_studies(_clear_t)
		_clear_t = 0.0
	# training
	if train_t >= 0.0:
		train_t -= dt
		if train_t < 0.0:
			troops = mini(troop_cap, troops + 1)
			if _train_keris:
				armed += 1
			recompute(false)
	# events
	if tiger_cd >= 0.0:
		tiger_cd -= dt
		if tiger_cd < 0.0 and not agents.has_foe():
			agents.spawn_tiger()
			spot.emit(L.t("tiger_warn"), 1, agents.foe_at)
			alert.emit(true)
	if istana_lvl() >= 3 and not calm():   # pirates land under cover of night only (the owner's rule)
		raid_cd -= dt
		if raid_cd <= 0.0 and raid_hour() and not agents.has_foe():
			raid_cd = randf_range(420.0, 900.0)
			agents.spawn_raid(1 + istana_lvl())
			var who: String = agents.raid.get("who", "lanun")
			spot.emit(L.t("raid_warn" if who == "lanun" else "raid_warn_" + who), 1, agents.foe_at)
			alert.emit(true)
	kancil_cd -= dt
	if kancil_cd <= 0.0:
		kancil_cd = randf_range(150.0, 260.0)
		agents.spawn_kancil()
		spot.emit(L.t("kancil"), 2, func() -> Vector3:
			return Vector3(agents.kancil.pos.x, 0, agents.kancil.pos.y) if agents.kancil != null else Vector3.INF)
	_ship_tick(dt)
	story.tick(dt)
	hayat.tick(dt)
	kisah.tick(dt)
	finds.tick(dt)
	_yard_t -= dt
	if _yard_t <= 0.0:
		_yard_t = 2.0
		yards()
	orders.tick(dt)
	bonds.tick(dt)
	haz.tick(dt)
	glim.tick(dt)
	# quests
	_quest_t += dt
	if _quest_t > 0.5:
		_quest_t = 0.0
		while quest < tasks().size() and not quest_ok:
			var p := quest_progress()
			if int(p[0]) < int(p[1]):
				break
			quest_ok = true
			if run != null:   # no time to lose: paid at once, and on to the next, which may be met already
				claim_quest()
				sound.emit("coin", find("istana").center())
				if quest < tasks().size():
					toast.emit(L.t("cab_task_done", [quest, tasks().size()]), 2)
			else:
				toast.emit(L.t("quest_done"), 2)
			changed.emit()
	if run != null:
		run.tick(self, dt)

## The builders leave the water jar of a workshop full.  # tavern
func _fill_jar(b: Bld) -> void:
	if D.B[b.id].get("in", {}).has("air"):
		b.stock["air"] = float(wants(b)["air"])

## Workers in the shops that need water.  # tavern
func thirsty() -> int:
	var n := 0
	for b in blds:
		if D.B[b.id].get("in", {}).has("air"):
			n += b.workers
	return n

var _thirst_t := 5.0
## Shops that need water, none in the stores and nobody at a well: say so (once in a while).  # tavern
func _thirst(now: bool) -> void:
	if float(res["air"]) >= 6.0:
		return
	var need := now
	for b in blds:
		if b.id == "perigi" and b.workers > 0:
			return
		if b.workers > 0 and D.B[b.id].get("in", {}).has("air"):
			need = true
	if need:
		_thirst_t = 240.0
		toast.emit(L.t("need_well" if count("perigi") == 0 else "need_drawer"), 1)

## Dawn: fold yesterday's deliveries into each site's day average (used for earnings while away).
func _new_day() -> void:
	haz.new_day()
	if run != null:
		run.new_day(self)
	for b in blds:
		b.sold = 0.0
		if out_res(b) == "" and b.id != "pemburu":
			continue
		var per := b.del_day / (DaySky.DAY_LEN / 60.0)
		b.del_avg = per if b.del_avg < 0.0 else lerpf(b.del_avg, per, 0.6)
		b.del_day = 0.0

func quest_id() -> String:
	return quest_def()[0] if quest < tasks().size() else ""

## The present task; in a peaceful kampung the ones about tigers and pirates are exchanged for quieter ones.
func quest_def() -> Array:
	var q: Array = tasks()[quest]
	return D.PEACE_QUESTS.get(q[0], q) if peace else q

## Owner's rule: a kampung begins in peace. Tigers and pirates come only once it keeps guards: a watchtower or a
## silat ground stands. (The peaceful setting keeps them away for good.)
func guarded() -> bool:
	return find("menara") != null or find("gelanggang") != null

## The hours in which raiders set out: from bedtime, and early enough to be gone again by first light.
func raid_hour() -> bool:
	return sky.t >= D.SLEEP_AT and sky.t < D.WAKE_AT - 0.1

func calm() -> bool:
	return peace or (run == null and not guarded())   # (a short run does not wait for the guards)

## Peaceful mode on or off. Whoever is attacking just now goes home.
func set_santai(on: bool) -> void:
	santai = on
	_starve_t = 0.0
	_homeless_t = 0.0
	save_game()

func set_peace(on: bool) -> void:
	peace = on
	if on:
		tiger_cd = -1.0
		if agents != null:
			for u in agents.foes:
				u.dead = true
				agents._vanish(u)
			agents.foes.clear()
			agents.raid = {}
			if agents.raid_boat != null:
				agents.raid_boat.queue_free()
				agents.raid_boat = null
			agents._all_clear()
	if quest_ok:   # the task may be another one now
		quest_ok = false
	_quest_t = 1.0
	_refresh_needs()
	changed.emit()

func _ship_tick(dt: float) -> void:
	var pel := find("pelabuhan")
	if pel == null:
		if not ship.is_empty():   # the harbour has been pulled down under her: she sails, rather than lie there for good
			ship = {}
			ship_cd = 50.0
			agents.ship_leave()
			toast.emit(L.t("ship_gone"), 0)
			ship_changed.emit()
		return
	if ship.is_empty():
		ship_cd -= dt
		if ship_cd <= 0.0:
			var from = story.ship_from()   # whose ships the wind of the season brings
			var kind: String = Story.ORIGIN[from]["kind"]
			ship = {"kind": kind, "from": from, "t": 0.0, "docked": false, "deals": make_deals(kind)}
			agents.ship_arrive(kind, pel)
	else:
		ship["t"] = float(ship["t"]) + dt
		if not ship["docked"] and float(ship["t"]) > 9.0:
			ship["docked"] = true
			spot.emit(L.t("ship_in", [L.t("ship_" + str(ship.get("from", ship["kind"])))]), 2, func() -> Vector3:
				var hb := find("pelabuhan")
				return hb.center() if hb != null and not ship.is_empty() else Vector3.INF)
			if ship.has("from"):
				story.ship_came(str(ship["from"]))
			ship_changed.emit()
		elif float(ship["t"]) > 9.0 + 80.0:
			ship = {}
			ship_cd = randf_range(80.0, 130.0) * story.ship_gap()   # few sails in the calm between the monsoons
			agents.ship_leave()
			toast.emit(L.t("ship_gone"), 0)
			ship_changed.emit()

# ---------- save / load ----------

## The place the save was settled in (saves from before there was a choice are at the river mouth).
static func saved_site() -> int:
	return 0 if SAVE_OFF else int(SaveFile.newest().get("site", 0))

## Does the saved kampung stand in the jungle a new one begins in? (One from before that keeps its open country;
## with no save there is a new kampung to found.)
static func saved_wild() -> bool:
	if SAVE_OFF:
		return true
	var d := SaveFile.newest()
	return bool(d.get("wild", false)) if d.has("blds") else true

var _save_failed := false   # said once, not every 20 seconds

## Writes the kampung to this device. Returns the text of the save, for the cloud ("" when there is nothing to save).
func save_game() -> String:
	if SAVE_OFF or Loading.busy or not settled or (run != null and run.over != ""):   # (Loading: never a kampung half put together)
		return ""
	var text := save_text()
	var bad := not SaveFile.write(text)
	if bad and not _save_failed:
		toast.emit(L.t("save_failed"), 1)
	_save_failed = bad
	if not bad:
		album.saved()
	return text

## The kampung as it stands, as the text of a save. Nothing is written.
func save_text() -> String:
	var bl: Array = []
	var held = agents.hands_for_save() if agents != null else {}   # (nor is what people have in their arms: it counts as lying there, or in the stores)
	var stores := with_goods(res, held.get(null, {}))
	for b in blds:
		var e: Array = [b.id, b.lvl, b.i, b.j, b.variant & 15, snappedf(b.prog, 0.01), b.workers, b.res, with_goods(moving.stock_for_save(b), held.get(b, {})), snappedf(b.del_avg, 0.01)]   # (with what a sledge or a raft has taken from there: vehicles are not saved)
		if b.turn > 0 or not b.pref.is_empty():
			e.append(b.turn)
		if not b.pref.is_empty():
			e.append(b.pref)
		bl.append(e)
	var cl := clearings_save()
	# v 2 adds the communities (comm, tcomm, welcomed) and the warriors' keris (armed); the needs are worked out afresh
	var off: Array = []   # stand
	for k in blds.size():
		if blds[k].off:
			off.append([blds[k].i, blds[k].j])
	var d := {"v": 2, "kid": kid, "off": off, "n": Terrain.N, "site": Terrain.site_id, "res": stores, "pop": pop, "troops": troops, "heroes": heroes, "quest": quest, "qid": tasks()[quest][0] if quest < tasks().size() else "", "stats": stats, "day": day,
		"comm": comm, "tcomm": tcomm, "armed": armed, "welcomed": welcomed.keys(), "meal_share": meal_share,
		"peace": peace, "santai": santai, "story": story.save(), "hayat": hayat.save(), "customs": customs.save(), "court": court.save(), "outing": outing.save(), "kisah": kisah.save(), "finds": finds.save(), "orders": orders.to_save(), "bonds": bonds.to_save(),
		"cleared": cl, "opened": terrain.opened_tiles(), "marked": marked.keys().map(func(t: Vector2i) -> int: return t.y * Terrain.N + t.x), "wild": Terrain.wild_on, "fest": fest.save(), "sport": sports.save(),  # fest
		"studies": studies, "study_now": study_now,
		"folk": agents.to_save() if agents else [], "kin": agents.kith.to_save() if agents else [],   # who lives here (life stage); older saves have neither
		"works": works.to_save(),   # site
		"haz": haz.to_save(),
		"blds": bl, "t": sky.t, "time": Luck.date(), "won": won, "lang": L.lang}
	if not firsts.seen.is_empty():   # (a kampung without the wood chain is saved as it always was)
		d["firsts"] = firsts.to_save()
	if run == null and not album.empty():
		d["album"] = album.to_save()
	var mid: Array = []   # workshops whose batch under way was begun the better way (Ways): it is finished that way
	for b in blds:
		if b.better and b.prog > 0.0:
			mid.append([b.i, b.j])
	if not mid.is_empty():
		d["better"] = mid
	if guide != "":
		d["guide"] = guide
	if guide_me != "":
		d["guide_me"] = guide_me
	if run == null and not stall.days.is_empty():   # (nobody has bought a set of clothes: the save is as it always was)
		d["dress"] = stall.to_save()
	if not logs.lying.is_empty():
		d["logs"] = logs.to_save()
	if repave.up():
		d["repave"] = repave.save()
	if train_t >= 0.0:   # a warrior at their lessons: they are paid for
		d["train"] = [snappedf(train_t, 0.1), _train_keris]
	if run != null:
		d["run"] = run.to_save()
	else:
		d["homewater"] = homewater.save()
		if blds.any(func(b: Bld) -> bool: return b.laid > 1):   # how old the roofs are
			d["laid"] = blds.map(func(b: Bld) -> int: return b.laid)
		var trod: String = terrain.look.trails.to_save()
		if trod != "":   # the paths people have worn in the grass
			d["trails"] = trod
		if agents != null and agents.wounded() > 0:
			d["hurt"] = Wounded.to_save(agents)   # (never in a short run: its fights stay as they were)
		d["piala"] = Piala.to_save()   # what was won in the short runs goes wherever the kampung goes
		armour.save_into(d)   # (a kampung without armour is saved as it always was)
	return JSON.stringify(d)

## These goods and those, in a new list (the first as it is when there is nothing to add).
static func with_goods(a: Dictionary, more: Dictionary) -> Dictionary:
	if more.is_empty():
		return a
	var out := a.duplicate()
	for r: String in more:
		out[r] = float(out.get(r, 0.0)) + float(more[r])
	return out

## Reads the kampung kept on this device, or its backup when the file is damaged (SaveFile.trouble says so).
func load_game() -> bool:
	SaveFile.trouble = ""
	if SAVE_OFF or not SaveFile.exists():
		return false
	var file := SaveFile.at(SaveFile.PATH)
	var backup := SaveFile.at(SaveFile.BACKUP)
	for path: String in [file, backup]:
		var d := SaveFile.read(path)
		if d.is_empty():
			continue
		if int(d.get("site", 0)) != Terrain.site_id:
			if path == file:
				return false   # started with --site=N: another place, another game
			continue
		if _load_from(d):
			if path == backup and FileAccess.file_exists(file):   # (no file at all: stopped in the middle of a save, nothing is damaged)
				SaveFile.trouble = "backup"
				SaveFile.set_aside(file)
			return true
		_unload()
	SaveFile.trouble = "damaged"
	SaveFile.set_aside(file)
	SaveFile.set_aside(backup)
	return false

## Clears away what a save that stopped half way has left standing.
func _unload() -> void:
	loading = false
	if agents:
		agents.clear_all()
	works.clear()
	for b in blds.duplicate():
		_unseat(b)
		_remove_node(b)
	blds.clear()
	occ.clear()
	piers.clear()   # boats
	terrain.ferry.clear()
	terrain.mark_ferry()
	_reach_old = true
	cleared.clear()
	under.clear()
	repave.clear()

func _load_from(d: Dictionary) -> bool:
	run = Cabaran.from_save(d.get("run")) if SaveFile.slot == "run" else null
	if (run == null) != (SaveFile.slot != "run"):
		return false   # a short run without its rules is no run
	if run == null:
		Piala.merge(d.get("piala"))
	kid = str(d.get("kid", ""))
	if kid == "":   # a save from before kampungs could be told apart
		kid = Shelf.new_id()
	saved_at = float(d.get("time", 0.0))
	if day_life != null:
		day_life.clear()
	works.clear()   # site
	market_raft.clear()
	loading = true
	res = {}
	for r: String in D.RES:
		res[r] = float((d["res"] as Dictionary).get(r, 0.0))
	pop = int(d["pop"])
	troops = int(d.get("troops", 0))
	var lesson: Variant = d.get("train")
	train_t = -1.0
	_train_keris = false
	if lesson is Array and (lesson as Array).size() == 2 and typeof(lesson[0]) in [TYPE_FLOAT, TYPE_INT]:
		train_t = clampf(float(lesson[0]), 0.0, 12.0)
		_train_keris = lesson[1] is bool and lesson[1]
	comm = {}
	tcomm = {}
	welcomed = {}
	if typeof(d.get("comm")) == TYPE_DICTIONARY:
		for c: String in d["comm"]:
			if D.COMM.has(c):
				comm[c] = int(d["comm"][c])
		for c: String in d.get("tcomm", {}):
			if D.COMM.has(c):
				tcomm[c] = int(d["tcomm"][c])
		for c: String in d.get("welcomed", []):
			welcomed[c] = true
	else:
		comm = {"melayu": pop}   # a save from before the communities: everyone is Malay
	armed = int(d.get("armed", 0))
	armour.load_from(d)
	peace = bool(d.get("peace", false))   # (a kampung from before there was a choice stays as it was)
	santai = bool(d.get("santai", false))
	orders.load_from(d.get("orders", []))
	bonds.load_from(d.get("bonds"))
	under.clear()
	meal_share = float(d.get("meal_share", 0.0))
	heroes = {}
	for h: String in d["heroes"]:
		if D.HEROES.has(h):
			heroes[h] = int(d["heroes"][h])
	quest = _quest_from(d)
	guide = str(d.get("guide", ""))
	guide_me = str(d.get("guide_me", ""))
	for s: String in d["stats"]:
		stats[s] = int(d["stats"][s])
	day = int(d.get("day", 1))
	fest.load_from(d.get("fest", {}))  # fest
	sports.load_from(d.get("sport", {}) if typeof(d.get("sport")) == TYPE_DICTIONARY else {})
	boats.clear()   # (nothing of them is saved: the boats lie at their piers, everybody is on land)
	won = bool(d.get("won", false))
	story.load_from(d.get("story", {}) if typeof(d.get("story")) == TYPE_DICTIONARY else {})
	hayat.load_from(d.get("hayat", {}) if typeof(d.get("hayat")) == TYPE_DICTIONARY else {})
	customs.load_from(d.get("customs"))
	selling.clear()
	stall.clear()
	court.load_from(d.get("court"))
	stall.load_from(d.get("dress"))
	outing.load_from(d.get("outing"))
	kisah.load_from(d.get("kisah", {}) if typeof(d.get("kisah")) == TYPE_DICTIONARY else {})
	finds.load_from(d.get("finds"))
	firsts.load_from(d.get("firsts"))
	album.load_from(d.get("album") if run == null else null)
	sky.t = float(d.get("t", 0.36))
	var gone := maxf(0.0, Luck.date() - float(d.get("time", 0.0))) if d.has("time") and run == null else 0.0   # (a run's clock stands still while the player is away)
	var away := minf(gone, 4.0 * 3600.0)
	_regrow_all()
	_old_n = int(d.get("n", 32))
	var small := _old_n != Terrain.N   # saved on a smaller land (32 or 48 tiles): every tile has moved
	studies = (d.get("studies", {}) as Dictionary).duplicate() if typeof(d.get("studies")) == TYPE_DICTIONARY else {}
	study_now = str(d.get("study_now", ""))
	if not D.STUDIES.has(study_now):
		study_now = ""
	felling.reset()   # (a tree on its way down belongs to the land as it was)
	water.clear()
	moving.clear()
	var cl := clearings_load([] if small else d.get("cleared", []), away)
	_set_cleared(cl)
	if not small:
		terrain.set_opened(d.get("opened", []) if typeof(d.get("opened")) == TYPE_ARRAY else [])
		for key: int in terrain.opened_tiles():
			@warning_ignore("integer_division")
			opened[Vector2i(key % Terrain.N, key / Terrain.N)] = true
		for key: Variant in (d.get("marked", []) if typeof(d.get("marked")) == TYPE_ARRAY else []):
			@warning_ignore("integer_division")
			var t := Vector2i(int(key) % Terrain.N, int(key) / Terrain.N)
			if terrain.can_open(t.x, t.y):   # (saved while the player was marking: a felled one is opened below)
				marked[t] = true
		_show_marks()
	logs.load_from([] if small else d.get("logs", []))
	repave.load_from(d.get("repave"), small)
	terrain.look.trails.load_from(null if small else d.get("trails"))
	var legacy := false
	var laid: Array = d["laid"] if typeof(d.get("laid")) == TYPE_ARRAY else []   # (a save from before: as old as the kampung)
	var nth := -1
	for e: Array in d["blds"]:
		nth += 1
		if not D.B.has(e[0]):
			continue
		var at := Vector2i(int(e[2]), int(e[3]))
		if small:
			at = _resettle(e[0], at)
			if at.x < 0:
				for r: String in D.cost(e[0], 0):   # no ground for it on the new land: what it cost comes back
					res[r] = float(res.get(r, 0.0)) + float(D.cost(e[0], 0)[r])
				continue
		var tn := int(e[10]) % 4 if e.size() > 10 and can_turn(e[0]) else 0
		var b := place(e[0], at.x, at.y, true, int(e[4]), tn)
		b.lvl = int(e[1])
		b.laid = clampi(int(laid[nth]), 1, int(d.get("day", 1))) if nth < laid.size() else 1
		b.prog = float(e[5])
		if e.size() > 9:
			b.workers = int(e[6])
			b.res = int(e[7])
			if typeof(e[8]) == TYPE_DICTIONARY:
				for r: String in e[8]:
					if (D.RES.has(r) or (r == "kain_halus" and b.id == Later.of("cloth_stall").ID)) and float(e[8][r]) > 0.0:
						b.stock[r] = float(e[8][r])
			b.del_avg = float(e[9])
			if e.size() > 11 and typeof(e[11]) == TYPE_ARRAY:
				for c in e[11]:
					if D.COMM.has(c) and D.may_work(c, b.id):
						b.pref.append(c)
		else:
			legacy = true   # a save from before workers were deployed by hand
		_make_node(b)
	for e: Array in d.get("off", []):   # stand
		var at := Terrain.from_old(_old_n, int(e[0]), int(e[1]))
		var b: Bld = occ.get(at)
		if b != null:
			b.off = b.workers == 0
	var mid = d.get("better")   # (older saves have none: such a batch is finished the usual way, as it was until now)
	if typeof(mid) == TYPE_ARRAY:
		for e in mid:
			if typeof(e) == TYPE_ARRAY and e.size() == 2:
				var b: Bld = occ.get(Terrain.from_old(_old_n, int(e[0]), int(e[1])))
				if b != null and b.prog > 0.0:
					b.better = true
	loading = false
	works.load_from(d.get("works", []), small)   # site
	haz.load_from(d.get("haz"))
	for b in blds:   # everything stands: fences and paths can find their neighbours
		_refit(b)
	if find("istana") == null:
		return false
	for c: String in welcome():
		welcomed[c] = true   # nobody is announced again after loading
	if agents:
		agents.remember(d)
		Wounded.remember(agents, d.get("hurt") if run == null else null, away)   # (a save from before, or a short run: nobody)
	recompute()
	settle_marks()
	if legacy:
		auto_staff()
	homewater.load_from(d.get("homewater"))   # the house jars (full ones for a kampung saved before there were any)
	if not (d["res"] as Dictionary).has("air"):   # tavern: saved before water was a good: a full jar to go on with, and somebody at the well
		res["air"] = minf(D.WATER_GIFT, cap)
		for b in blds:
			_fill_jar(b)
			if b.id == "perigi" and b.workers == 0 and free_pop > 0:
				assign(b, 1)
	# what the kampung earned while the player was away (half speed, up to 4 hours)
	# (each site counts with what it really delivered per minute over its recent days and nights)
	if away > 90.0:
		var gain := {}
		for b in blds:
			var k := "daging" if b.id == "pemburu" else out_res(b)
			if k == "" or D.B[b.id].has("in") or D.B[b.id].has("sell"):
				continue
			gain[k] = float(gain.get(k, 0.0)) + day_rate(b) * away / 60.0 * 0.5
		gain["emas"] = float(gain.get("emas", 0.0)) + tax_rate() * away / 60.0 * 0.5
		var eaten := pop * D.EAT * away / 60.0 * 0.5
		gain["padi"] = float(gain.get("padi", 0.0)) - eaten
		offline_gain = {}
		for k: String in gain:
			var before: float = res[k]
			var after := maxf(0.0, before + float(gain[k]))
			if k != "emas":
				after = minf(after, maxf(before, float(cap)))
			res[k] = after
			if absf(after - before) >= 1.0:
				offline_gain[k] = int(round(after - before))
	story.came_back(gone)
	return true

## The task a save was at. Saves name it since the well has a task of its own; before that they only had its number.
func _quest_from(d: Dictionary) -> int:   # tavern
	var n := int(d["quest"])
	if run != null:
		return clampi(n, 0, tasks().size())
	if d.has("qid"):
		for k in D.QUESTS.size():
			if D.QUESTS[k][0] == d["qid"]:
				return k
		return D.QUESTS.size() if str(d["qid"]) == "" else mini(n, D.QUESTS.size())   # (all done stays all done when a task is added)
	var then: Array[String] = ["q_sawah", "q_rumah", "q_balak"]   # the order of those days: before the well, and before the camp came first
	for q: Array in D.QUESTS:
		if not then.has(q[0]) and q[0] != "q_perigi" and q[0] != "q_buka":
			then.append(q[0])
	if n >= then.size():
		return D.QUESTS.size()
	for k in D.QUESTS.size():
		if D.QUESTS[k][0] == then[n]:
			return k
	return n

## A building from a save of the old land: the same spot relative to the palace, or the nearest free one.
## Roads that would run into water or trees are dropped.
func _resettle(id: String, at: Vector2i) -> Vector2i:
	var p := Terrain.from_old(_old_n, at.x, at.y)
	if can_place(id, p.x, p.y) == "":
		return p
	var best := Vector2i(-1, -1)
	if id == "jalan":
		return best
	var bd := 1 << 30
	for j in Terrain.N:
		for i in Terrain.N:
			var dd := (i - p.x) * (i - p.x) + (j - p.y) * (j - p.y)
			if dd < bd and can_place(id, i, j) == "":
				bd = dd
				best = Vector2i(i, j)
	return best

func reset_game() -> void:
	SaveFile.clear()
	if not SAVE_OFF and SaveFile.slot == "":
		Album.forget(kid)   # (unless it has been put on the shelf: then its pictures wait with it)
	fest.restart()  # fest
	agents.clear_all()
	terrain.look.trails.clear()
	new_game()
	sky.t = 0.06
	recompute()

# ---------- the five communities ----------
# Every villager belongs to one community (D.COMM). `comm` counts them, warriors included; `tcomm` says how many of
# each are warriors. The founding families follow the place; the others come once the kampung has something of theirs.

## The community of the founding families at this place.
func founder() -> String:
	return D.founder(str(Terrain.site().get("id", "")))

## Communities with at least one villager here.
func communities() -> Array[String]:
	var out: Array[String] = []
	for c: String in D.COMM:
		if int(comm.get(c, 0)) > 0:
			out.append(c)
	return out

## Communities whose people will come to settle: the founders, and any that has something of its own in the
## kampung — its place of worship or one of its signature buildings (D.COMM_INFO "sig").
func welcome() -> Array[String]:
	var out: Array[String] = [founder()]
	for c: String in D.COMM:
		if out.has(c):
			continue
		for id: String in D.COMM_INFO[c]["sig"]:
			if find(id) != null:
				out.append(c)
				break
	return out

## The community of the next newcomer: of those that are welcome, the one with the fewest people here, so that a
## kampung where all five are welcome ends up mixed.
func _next_comm() -> String:
	var best := ""
	for c: String in welcome():
		if best == "" or int(comm.get(c, 0)) < int(comm.get(best, 0)):
			best = c
	return best

## A newcomer moves in.
func _arrive() -> void:
	var c := _next_comm()
	var first := int(comm.get(c, 0)) == 0
	pop += 1
	comm[c] = int(comm.get(c, 0)) + 1
	if first:
		spot.emit(L.t("comm_first", [L.t("c_" + c)]), 2, func() -> Vector3:
			var ist := find("istana")
			return ist.center() + Vector3(0, 0, 1.5) if ist != null else Vector3.INF)
		story.note("comm", ["c:" + c])
		_arrive_t = D.ARRIVE_TOAST
	elif _arrive_t <= 0.0:
		toast.emit(L.t("comm_new", [L.t("c_" + c)]), 0)
		_arrive_t = D.ARRIVE_TOAST
	recompute(false)

## Someone has left: the community with the most villagers (warriors aside) has one fewer.
func _depart() -> void:
	var best := ""
	var bn := 0
	for c: String in D.COMM:
		var n := int(comm.get(c, 0)) - int(tcomm.get(c, 0))
		if n > bn:
			bn = n
			best = c
	if best != "":
		comm[best] = int(comm[best]) - 1

## Keep the community counts in step with the head counts (pop, troops) however those were changed.
func _fit_comm() -> void:
	var total := 0
	for c: String in D.COMM:
		comm[c] = maxi(0, int(comm.get(c, 0)))
		tcomm[c] = maxi(0, int(tcomm.get(c, 0)))
		total += int(comm[c])
	while total < pop:
		var c := _next_comm()
		comm[c] = int(comm[c]) + 1
		total += 1
	while total > pop:
		var big := ""
		for c: String in D.COMM:
			if big == "" or int(comm[c]) > int(comm[big]):
				big = c
		comm[big] = int(comm[big]) - 1
		total -= 1
	var tt := 0
	for c: String in D.COMM:
		tcomm[c] = mini(int(tcomm[c]), int(comm[c]))
		tt += int(tcomm[c])
	while tt < troops:   # a new warrior comes from the community with the most villagers
		var big := ""
		var bn := 0
		for c: String in D.COMM:
			var n := int(comm[c]) - int(tcomm[c])
			if n > bn:
				bn = n
				big = c
		if big == "":
			break
		tcomm[big] = int(tcomm[big]) + 1
		tt += 1
	while tt > troops:
		var big := ""
		for c: String in D.COMM:
			if big == "" or int(tcomm[c]) > int(tcomm[big]):
				big = c
		tcomm[big] = int(tcomm[big]) - 1
		tt -= 1
	armed = clampi(armed, 0, troops)
	armour.fit_count()

## Tell the player, once, when a community becomes welcome (something of theirs has been built).
func _greet_communities() -> void:
	for c: String in welcome():
		if not welcomed.has(c):
			welcomed[c] = true
			if c != founder() and int(comm.get(c, 0)) == 0:
				toast.emit(L.t("comm_welcome", [L.t("c_" + c)]), 2)

# ---------- places of worship, needs, happiness ----------

## What the places of worship give (D.EFFECT) and how many communities have theirs (harmony).
func _refresh_effects() -> void:
	fx = {}
	harmony = 0
	for b in blds:
		if D.B[b.id].has("faith"):
			harmony += 1
			var e := D.effects(b.id, b.lvl)
			for k: String in e:
				fx[k] = float(fx.get(k, 0.0)) + float(e[k])

## Medicine at hand: in the stores and on the healers' shelves.
func ubat() -> float:
	var n := float(res["ubat"])
	for b in blds:
		if D.B[b.id].has("keep"):
			n += stock_of(b, "ubat")
	return n

## How well the kampung is defended, in warriors' worth, against D.THREAT.
func defence() -> float:
	var n = float(troops) + D.KERIS_ATK * armed + D.ARMOUR_GUARD * armour.count()
	for b in blds:
		if b.id == "menara" and b.workers > 0:   # a tower with nobody on it guards nothing
			n += 0.5 + 0.5 * b.lvl
	for h: String in ["awang", "laksamana"]:
		if hero_lvl(h) > 0:
			n += 1.0
	return n * (1.0 + effect("guard"))

## The six needs (0..1 each) and happiness, from what stands, who works there and what is in the stores.
## Called twice a second and whenever buildings or people change — never per villager.
func _refresh_needs() -> void:
	svc = {"health": 0.0, "learn": 0.0, "fun": 0.0}
	var faiths := {}
	var rest := false
	var wine := has_wine()  # tavern
	var cups := 0.0        # those the taverns have a stool for this evening
	for b in blds:
		var def: Dictionary = D.B[b.id]
		if def.has("faith"):
			faiths[def["faith"]] = true
		if def.get("rest", false):
			rest = true
		if def.has("serve"):
			var open := 1.0 if b.slots <= 0 else float(b.workers) / b.slots   # a service needs its people
			for n: String in def["serve"]:
				var looks := D.serve(b.id, n, b.lvl) * open
				if def.has("pour"):   # tavern: only for those who drink, and only while there is something to pour
					cups += looks if wine else 0.0
					continue
				svc[n] = float(svc[n]) + looks
	var p := maxf(1.0, float(pop))
	var v := D.VARIETY_MEAL * clampf(meal_share / D.MEAL_FULL, 0.0, 1.0)
	for r: String in D.FOOD:
		if float(res[r]) >= p * 0.5:
			v += D.VARIETY_RAW
	if float(res["cili"]) >= 1.0:
		v += D.VARIETY_CILI
	needs["food"] = minf(1.0, v)
	needs["health"] = clampf(D.HEALTH_BASE + D.HEALTH_CARE * minf(1.0, float(svc["health"]) / p) + (D.HEALTH_UBAT if ubat() >= 1.0 else 0.0) - D.HEALTH_SICK * sick / p, 0.0, 1.0)
	var faithful := 0
	var drinkers := 0
	for c: String in D.COMM:
		if faiths.has(c):
			faithful += int(comm.get(c, 0))
		if D.COMM_INFO[c]["tuak"]:
			drinkers += int(comm.get(c, 0))
	needs["faith"] = clampf(D.FAITH_SHARE * faithful / p + (D.FAITH_REST if rest else 0.0), 0.0, 1.0)
	needs["learn"] = clampf(float(svc["learn"]) / p, 0.0, 1.0)
	# tavern: an evening there stands in for the general pleasure of having rice wine about (FUN_TUAK), it does not come on top of it:
	# whichever of the two is worth more counts. So a tavern helps a kampung that is short of places to go, and changes nothing in one that is not.
	cups = minf(cups, float(drinkers))
	var spots := D.FUN_PLACES * minf(1.0, float(svc["fun"]) / p)
	var pub := D.FUN_PLACES * minf(1.0, (float(svc["fun"]) + cups) / p) - spots
	svc["fun"] = float(svc["fun"]) + cups
	needs["fun"] = clampf(spots + maxf(pub, D.FUN_TUAK * drinkers / p if wine else 0.0) + D.BEAUTY_FUN * minf(1.0, beauty / (p * D.BEAUTY_EACH)), 0.0, 1.0)
	var threat := float(D.THREAT[clampi(istana_lvl(), 0, D.THREAT.size() - 1)]) * (D.PEACE_THREAT if calm() else 1.0)
	var ease := float(D.CALM[clampi(istana_lvl(), 0, D.CALM.size() - 1)])
	needs["safety"] = 1.0 if threat <= 0.0 else lerpf(ease, 1.0, clampf(defence() / threat, 0.0, 1.0))
	var sum := 0.0
	var wsum := 0.0
	for n: String in D.NEEDS:
		sum += float(needs[n]) * float(D.NEED_W[n])
		wsum += float(D.NEED_W[n])
	var m := sum / wsum
	var h := 50.0 * m / D.HAPPY_BASE if m < D.HAPPY_BASE else 50.0 + 50.0 * (m - D.HAPPY_BASE) / (1.0 - D.HAPPY_BASE)
	happy = clampf(h + float(D.HARMONY_HAPPY[harmony]), 0.0, 100.0)
	happy = clampf(happy + (fest.happy_bonus() if fest != null else 0.0), 0.0, 100.0)  # fest
	happy = minf(happy + orders.joy() + bonds.joy() + water.joy() + story.lift() + court.joy() + stall.joy(), 100.0)   # (the durian season cheers everybody)
	happy = maxf(happy - homewater.dip(), 0.0)   # (homes short of water: a little, never more than HomeWater.DIP)
	if day <= spirit_day:
		happy = minf(happy + D.SPIRIT_HAPPY, 100.0)   # they stood by one another when it mattered

## Spare keris in the stores go to warriors who have none.
func _arm_guards() -> void:
	if armed < troops and float(res["keris"]) >= 1.0:
		res["keris"] = float(res["keris"]) - 1.0
		armed += 1
		var gel := find("gelanggang")
		if gel != null:
			floater.emit(gel.center() + Vector3(0, 1.4, 0), "+1", "keris")
		recompute(false)

# ---------- workshops and sales ----------

## A batch is finished: the goods go into the building's own stock until someone carries them to the stores.
func _made(b: Bld) -> void:
	if D.B[b.id].get("abroad", false):
		_sell_abroad(b)
		return
	var r := out_res(b)
	var n := batch(b)
	b.stock[r] = stock_of(b) + n
	piles.note_made(r, n)
	piles.show(b)   # a piece is put down
	firsts.made(b, r, n)
	if r == "makanan":
		stats["meals"] = float(stats["meals"]) + n
	elif r == "keris":
		stats["keris"] = float(stats["keris"]) + n

## The Chitty merchant sells one lot of the most valuable surplus in the house; the gold waits to be carried to the palace.
func _sell_abroad(b: Bld) -> void:
	var r := _lot(b)
	if r == "":
		return
	var n := stock_take(b, r, float(D.B[b.id]["sell"][r]) * D.level_mult(b.lvl))
	var gold := n * float(D.PRICE[r]) * (D.CHETTI_MARKUP + 0.1 * (b.lvl - 1)) * bonus(b)
	b.stock["emas"] = stock_of(b, "emas") + gold

## What a worker carries off in one go: a finished batch; at the Chitty house, all the gold taken so far.
func load_of(b: Bld) -> float:
	if D.B[b.id].get("abroad", false):
		return stock_of(b) if stock_of(b) >= 1.0 else 0.0
	if moving.holds(b):
		return 0.0   # a buffalo sledge is coming for this pile (Moving)
	return piles.load_of(b)   # only when something asks for it, and then a proper load (SiteStock)

## An evening visitor of community `c` is served at a warung (a meal), a bazaar stall (whatever is on the tables) or
## where rice wine is poured (rice-wine house, harvest and Gawai grounds, the great hall). Returns the good served
## ("" if there was nothing, or nobody to serve it). The gold goes straight to the treasury.
func serve(b: Bld, c: String, at: Vector3) -> String:
	var def: Dictionary = D.B[b.id]
	var drinks: bool = D.COMM_INFO[c]["tuak"]
	var got := ""
	var gold := 0.0
	if b.id == "warung":
		if b.staffed() and (stock_take(b, "makanan", 1.0) >= 1.0 or _take_store("makanan")):
			got = "makanan"
			gold = D.WARUNG_PRICE
	elif def.has("pour"):   # tavern
		if drinks and b.staffed() and stock_take(b, "tuak", 1.0) >= 1.0:
			got = "tuak"
			gold = D.CUP_PRICE
	elif def.has("grill"):   # seaside grill: a fish from the stores, over the coals
		if b.staffed() and _take_store("ikan"):
			got = "ikan"
			gold = D.GRILL_PRICE
	elif def.has("sell") and not def.get("abroad", false):
		if b.staffed():
			var pool: Array[String] = []
			for r: String in def["sell"]:
				if stock_of(b, r) >= 1.0 and (r != "tuak" or drinks):
					pool.append(r)
			if not pool.is_empty():
				got = pool[randi() % pool.size()]
				stock_take(b, got, 1.0)
				gold = maxf(1.0, float(D.PRICE[got]) * D.PASAR_MARKUP)
	elif drinks and (stock_take(b, "tuak", 1.0) >= 1.0 or _take_store("tuak")):
		got = "tuak"
	if got != "":
		stats["served"] = int(stats["served"]) + 1
	if gold > 0.0:
		b.sold += gold
		add("emas", gold, at)
		changed.emit()
	return got

func _take_store(r: String) -> bool:
	if float(res[r]) < 1.0:
		return false
	res[r] = float(res[r]) - 1.0
	return true

## A sick villager is given medicine, from the healer's shelf or else the stores. True if there was some.
func dose(b: Bld) -> bool:
	return (b != null and stock_take(b, "ubat", 1.0) >= 1.0) or _take_store("ubat")

# ---------- what the interface shows ----------
# The contract with the interface: every row is {"icon", "text", "tone", "tip"}. icon is a resource id or one of the
# glyph names (worker idle sleep home food heart health faith learn fun shield clock cart box road tree ore warn ok
# lock up coin star people smile sad moon sun c_melayu c_cina c_india c_kadazan c_iban, and the interface's own
# bed seri tax target hit trade); text is short; tone is "", "good", "warn" or "bad"; tip is a lang.gd key for one
# sentence shown on tap, with optional "tip_args" to fill it.

func _row(icon: String, text: String, tone := "", tip := "", tip_args: Array = []) -> Dictionary:
	var r := {"icon": icon, "text": text, "tone": tone, "tip": tip}
	if not tip_args.is_empty():
		r["tip_args"] = tip_args   # fills the %s / %d of the tip sentence
	return r

func _num(n: float) -> String:
	return str(int(round(n))) if absf(n) >= 10.0 or absf(n - round(n)) < 0.05 else "%.1f" % n

func _per_min(n: float) -> String:
	return _num(n) + L.t("per_min_s")

const FX_ICON := {"work": "worker", "seri": "seri", "trade": "coin", "spice": "rempah", "padi": "padi", "hunt": "daging", "guard": "shield"}

## The one status chip of a building: working, or the reason it is not (an empty dictionary: nothing to say).
func status_row(b: Bld) -> Dictionary:
	var def: Dictionary = D.B[b.id]
	match b.woe:
		"flood": return _row("rain", L.t("st_flood"), "warn", "w_flood")
		"fire": return _row("fire", L.t("st_fire"), "bad", "w_fire")
		"scorch": return _row("fire", L.t("st_scorch", [Later.of("hazard").mend_cost(b)]), "bad", "w_scorch", [Later.of("hazard").mend_cost(b)])
		"mend": return _row("build", L.t("st_mend"), "warn", "w_mend")
	if b.slots <= 0:
		if def.has("pop") or b.id == "istana":
			if homeless > 0:
				return _row("home", L.t("st_homeless", [homeless]), "bad", "homeless_n", [homeless])
			if b.id == "istana":
				return _row("star", L.t("era%d" % b.lvl))
			if b.res < beds(b):
				return _row("bed", L.t("st_beds"), "", "home_wait")
			return _row("ok", L.t("st_full"), "good")
		if def.has("faith"):
			var n := int(comm.get(def["faith"], 0))
			return _row("c_" + str(def["faith"]), str(n), "good" if n > 0 else "", "tip_faithful")
		if b.id == "gudang" and not b.road and not repave.up():
			return _row("road", L.t("st_no_road"), "warn", "no_road")
		return {}
	match b.idle_reason:
		"no_worker": return _row("idle", L.t("st_no_worker"), "bad", "w_zero")
		"no_tree": return _row("tree", L.t("st_no_tree"), "bad", "no_tree")
		"no_fish": return _row("ikan", L.t("st_no_fish"), "bad", "tip_no_fish")
		"store_full": return _row("box", L.t("st_store_full"), "bad", "store_full_w")
		"stock_full": return _row("box", L.t("st_stock_full"), "warn", "stock_full")
		"asleep": return _row("sleep", L.t("st_asleep"), "", "w_asleep")
		"evening": return _row("moon", L.t("st_evening"), "", "w_evening")
		"closed": return _row("clock", L.t("st_closed"), "", "tip_closed")
		"holiday": return _row("f_" + fest.sign_of(), L.t("st_holiday"), "good", "tip_holiday")  # fest
		"enough": return _row("box", L.t("st_enough"), "", "tip_enough" if (D.B["chetti"]["sell"] as Dictionary).has(out_res(b)) else "tip_enough2")
		"no_input":
			var m := missing(b)
			if m.is_empty():
				return _row("box", L.t("st_no_goods"), "warn", "tip_no_goods")
			var names: PackedStringArray = []
			for r: String in m:
				names.append(L.t(r))
			return _row(m[0], L.t("st_no_input", [names[0]]), "bad", "w_input", [", ".join(names)])
	match b.hint:
		"hungry": return _row("food", L.t("st_hungry"), "bad", "w_hungry")
		"far": return _row("clock", L.t("st_far"), "warn", "far")
		"no_road": return _row("road", L.t("st_no_road"), "", "no_road")
	return _row("ok", L.t("st_work"), "good", "tip_working")

## The nursery's chips: saplings growing and bare ground still to plant within its reach.
func replant_rows(b: Bld) -> Array:
	if not D.B[b.id].get("replant", false):
		return []
	var n := clearings(b)
	var out: Array = []
	if int(n[0]) > 0:
		out.append(_row("tree", L.t("st_saplings", [n[0]]), "good", "tip_saplings"))
	if int(n[1]) > 0:
		out.append(_row("tree", L.t("st_bare", [n[1]]), "warn", "tip_bare"))
	if out.is_empty():
		out.append(_row("ok", L.t("st_all_green"), "good", "tip_saplings"))
	return out

## Everything the building panel shows beyond the name, level, picture and worker row.
func info_rows(b: Bld) -> Array:
	var def: Dictionary = D.B[b.id]
	var out: Array = []
	if def.has("pop"):
		out.append(_row("bed", "%d/%d" % [b.res, beds(b)], "", "tip_beds"))
		if not homewater.row(b).is_empty():
			out.append(homewater.row(b))   # the water jar by the steps
	if def.has("store"):
		out.append(_row("box", "+%d" % int((def["store"] as Array)[b.lvl]), "", "tip_store"))
	if def.has("troops"):
		out.append(_row("shield", "%d/%d" % [troops, troop_cap], "", "tip_troops"))
		out.append(_row("keris", "%d/%d" % [armed, troops], "", "tip_armed"))
		out.append_array(armour.rows())
		if agents != null and agents.wounded() > 0:   # how many are fit and how many are not; who waits for a bed is said below (Chain.lack)
			out.append(_row("ok", L.t("st_fit", [agents.guards.size() - agents.wounded_guards()]), "good", "tip_fit"))
			out.append(_row("health", L.t("st_wounded", [agents.wounded()]), "warn", "tip_wounded"))
	out.append_array(replant_rows(b))
	out.append_array(study_rows(b))
	if int(def.get("seri", 0)) > 0:
		out.append(_row("seri", "+%d" % (int(def["seri"]) * b.lvl), "", "tip_seri"))
	if def.has("beauty"):
		out.append(_row("smile", "+%s" % _num(float(def["beauty"])), "good", "tip_beauty"))
	# what it makes, what reaches the stores, what waits here, how far the stores are
	var r := out_res(b)
	if r != "":
		if def.has("cycle"):
			out.append(_row(r, _per_min(float(rate(b).get(r, 0.0))), "", "tip_out"))
		if def.has("cycle"):
			var full := stock_of(b) >= stock_cap(b) - 0.01
			out.append(_row(r, "%d/%d" % [int(stock_of(b)), int(round(stock_cap(b)))], "warn" if full else "", "tip_stock"))
		elif def.get("fell", false):
			out.append(_row(r, "×%d" % int(round(batch(b))), "", "tip_load"))
			out.append_array(piles.rows(b))
		if b.drop != null and is_far(b):   # only worth a chip when the walk is the problem
			out.append(_row("clock", "%d s" % int(round(b.trip)), "warn", "tip_walk"))
	# ingredients: in stock here / needed for one batch
	var rec := recipe(b)
	for k: String in rec.get("in", {}):
		var need := float(rec["in"][k])
		out.append(_row(k, "%d/%d" % [int(stock_of(b, k)), int(need)], "bad" if stock_of(b, k) < need - 0.01 else "", "tip_in"))
	var any: Dictionary = def.get("any", {})
	for k: String in any:
		if not good_known(k):
			continue
		out.append(_row(k, "%d/%d" % [int(stock_of(b, k)), int(any[k])], "bad" if _any_pick(b) == "" else "", "tip_any"))
	if b.id == Later.of("cloth_stall").ID:
		out.append_array(stall.rows(b))
	for k: String in (def.get("keep", {}) if b.id != Later.of("cloth_stall").ID else {}):
		out.append(_row(k, "%d/%d" % [int(stock_of(b, k)), int(round(stock_cap(b, k)))], "warn" if stock_of(b, k) < 1.0 else "", "tip_keep"))
	for k: String in def.get("pour", {}):   # tavern
		out.append(_row(k, "%d/%d" % [int(stock_of(b, k)), int(round(stock_cap(b, k)))], "bad" if stock_of(b, k) < 1.0 else "", "tip_pour"))
	if def.has("sell"):
		var abroad: bool = def.get("abroad", false)
		for k: String in def["sell"]:
			if not good_known(k):
				continue
			out.append(_row(k, "×%d" % int(stock_of(b, k)), "", "tip_sell_abroad" if abroad else "tip_sell"))
	if int(b.sold) > 0 and (b.id == "warung" or b.id == Later.of("cloth_stall").ID or def.has("pour") or def.has("grill") or (def.has("sell") and not def.get("abroad", false))):
		out.append(_row("coin", "+%d" % int(b.sold), "", "tip_sold"))
	if b.id == Tours.LODGE and tours != null:   # the guides out with visitors, what the visitors paid today, who stays the night
		out.append(_row("people", "%d/%d" % [tours.guides_out(), b.workers], "warn" if b.workers == 0 else "", "tip_guides"))
		out.append(_row("coin", "+%d" % int(b.sold), "", "tip_tour_gold", [tours.guided]))
		if tours.beds() > 0:
			out.append(_row("bed", "%d/%d" % [tours.staying(), tours.beds()], "", "tip_tour_beds"))
		else:
			out.append(_row("bed", "–", "", "tip_tour_nobeds"))
	# services: how many villagers this building looks after, and how many of the villagers are covered in all
	for n: String in def.get("serve", {}):
		var open := 1.0 if b.slots <= 0 else float(b.workers) / maxi(1, b.slots)
		out.append(_row(D.NEED_ICON[n], "+%d" % int(D.serve(b.id, n, b.lvl) * open), "", "tip_serve_" + n))
		if float(svc.get(n, 0.0)) < pop:   # the village panel has the full picture; here only when villagers go without
			out.append(_row("people", "%d/%d" % [int(float(svc.get(n, 0.0))), pop], "warn", "tip_cover"))
	if agents != null and agents.places(b) > 0:
		out.append(_row("health" if def.has("keep") else "moon", "%d/%d" % [agents.guests(b), agents.places(b)], "", "tip_patients" if def.has("keep") else "tip_guests"))
	# a place of worship: its people, what it gives, harmony
	if def.has("faith"):
		var c: String = def["faith"]
		out.append(_row("c_" + c, str(int(comm.get(c, 0))), "", "tip_faithful"))
		var e := D.effects(b.id, b.lvl)
		for k: String in e:
			out.append(_row(FX_ICON[k], "+%d" % int(e[k]) if k == "seri" else "+%d%%" % int(round(float(e[k]) * 100.0)), "good", "tip_fx_" + k))
		out.append(_row("heart", "%d/5" % harmony, "good" if harmony >= 3 else "", "tip_harmony"))
	if def.get("rest", false):
		out.append(_row("faith", "+%d%%" % int(D.FAITH_REST * 100.0), "good", "tip_rest"))
	if b.boost > 0.0:
		out.append(_row("up", "+%d%%" % int(round(b.boost * 100.0)), "good", "tip_forest" if b.id == "pondok_serat" else "tip_boosted"))
	if b.silt > 0.0:
		out.append(_row("rain", "+%d%%" % int(round(Later.of("hazard").SILT * 100.0)), "good", "tip_silt"))
	elif b.woe == "" and b.id != "bomba" and haz.stops(b) and haz.low_ground(b):
		out.append(_row("rain", L.t("low_ground"), "", "tip_low_ground"))
	match b.id:
		"istana":
			out.append(_row("tax", "+%.1f%s" % [tax_rate(), L.t("per_min_s")], "", "tip_tax"))
			out.append(_row("people", "%d/%d" % [pop, pop_cap], "bad" if homeless > 0 else "", "tip_pop"))
		"perigi": out.append(_row("up", "+%d%%" % (5 + 5 * b.lvl), "good", "tip_boost"))
		"bomba": out.append(_row("target", str(int(Later.of("hazard").reach_of(b.lvl))), "", "tip_bomba_range"))
		"menara":
			out.append(_row("target", str(4 + b.lvl), "", "tip_range"))
			out.append(_row("hit", str(5 + 4 * b.lvl), "", "tip_dmg"))
		"pemburu": out.append(_row("daging", "×%.1f" % D.per_worker(b.id, b.lvl), "", "tip_hunt"))
		"pelabuhan": out.append(_row("trade", "×%d" % (2 + b.lvl), "", "tip_deals"))
		"jalan": out.append(_row("road", "×%.1f" % float(D.ROAD_SPEED[b.lvl]), "", "tip_speed"))
	out.append_array(moving.rows(b))   # the pen's sledge, the logs at a Log Landing
	return out

## The town overview: happiness, the six needs, harmony, then people, food, idle hands, warriors, prosperity, tax,
## the sick, and the people by community.
func town_rows() -> Array:
	var out: Array = []
	var mood := "good" if happy >= 60.0 else ("" if happy >= 45.0 else ("warn" if happy >= 30.0 else "bad"))
	out.append(_row("smile" if happy >= 45.0 else "sad", str(int(round(happy))), mood, "tip_happy"))
	for n: String in D.NEEDS:   # (a need nobody answers yet is a wish, not an alarm: no red here)
		var v := float(needs.get(n, 0.0))
		out.append(_row(D.NEED_ICON[n], "%d%%" % int(round(v * 100.0)), "good" if v >= 0.66 else ("" if v >= 0.33 else "warn"), "tip_need_" + n))
	out.append(_row("heart", "%d/5" % harmony, "good" if harmony >= 3 else "", "tip_harmony"))
	out.append(_row("people", "%d/%d" % [pop, pop_cap], "bad" if homeless > 0 else "", "tip_pop"))
	var fd := food_days()
	var ft := "0" if hungry else (L.t("food_fine") if fd >= 99.0 else L.t("n_days", ["%.1f" % fd if fd < 9.95 else "9+"]))
	out.append(_row("food", ft, "bad" if (hungry or fd < D.FOOD_WARN_DAYS) else ("warn" if fd < 1.5 else "good"), "tip_food"))
	out.append(_row("idle", str(free_pop), "good" if free_pop > 0 else "", "tip_idle"))
	if homeless > 0:
		out.append(_row("home", L.t("st_homeless", [homeless]), "bad", "homeless_n", [homeless]))
	if troop_cap > 0:
		out.append(_row("shield", "%d/%d" % [troops, troop_cap], "", "tip_troops"))
	out.append(_row("seri", str(seri), "", "tip_seri"))
	out.append(_row("tax", "+%.1f%s" % [tax_rate(), L.t("per_min_s")], "", "tip_tax"))
	if sick > 0:
		out.append(_row("health", str(sick), "warn", "tip_sick"))
	for c: String in D.COMM:
		if int(comm.get(c, 0)) > 0:
			out.append(_row("c_" + c, str(int(comm[c])), "", "tip_c_" + c))
	return out
