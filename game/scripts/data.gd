class_name D
extends RefCounted
## Game data: resources, buildings, heroes, quests.

const RES := ["padi", "ikan", "daging", "kayu", "rempah", "timah", "emas", "cili", "makanan", "tuak", "keris", "ubat", "air",   # (air = water, from the well)
	"tarah", "arang",   # hewn timber and charcoal (the wood chain)
	"serat", "kain", "kain_celup",   # fibre, plain cloth and dyed cloth (the cloth chain)
	"bijih",            # tin ore (the metal chain): like water it has no price and only moves inside the kampung
	"baju_kulit"]       # a set of hide armour (metal, cloth and wood meet at the Armourer's Shed)
## Goods made by the workshops of the product chains. Each is in RES too, at its end. The player meets one only
## once it is known (Game.good_known).
const WORKSHOP_GOODS: Array[String] = ["tarah", "arang", "serat", "kain", "kain_celup", "bijih", "baju_kulit"]
const FOOD := ["padi", "ikan", "daging"]   # raw food: always feeds everyone
const MEAL_FEEDS := 2.0     # one cooked meal (makanan) feeds as much as this many units of raw food, and is eaten first
const MAX_LVL := 3
const EAT := 1.4            # food each villager eats per minute
const LVL_OUT := [0.0, 1.0, 1.6, 2.4]

# ---- villagers: work, homes, hunger ----
# The villagers' day, in fractions of a day (the sky's clock `sky.t`, 0..1) — NOT in seconds, so the schedule
# keeps its shape whatever DaySky.DAY_LEN is. Work from WAKE_AT (dawn) round to WORK_END; the evening is free
# until SLEEP_AT; then everyone is at home until dawn.
const WAKE_AT := 0.97       # up at first light (the sky's night ends at about 0.973)
const WORK_END := 0.5       # tools down
const SLEEP_AT := 0.62      # bedtime; WORK_END..SLEEP_AT is the evening, kept free for leisure
# The night out. Most of the kampung goes to bed at SLEEP_AT, but the tavern and the warung keep their lamps lit, and
# every night one villager in OWLS (each in turn) stays up for a cup or a late supper before going home.
const SUPPER_SHUT := 0.74   # the warung closes
const LATE_SHUT := 0.82     # the tavern closes
const LATE_LAST := 0.03     # nobody sets out when a place has less of the day than this left
const OWLS := 3
const DAY_FRAC := WORK_END + 1.0 - WAKE_AT   # share of a day spent working (0.53)
const MIN_POP := 4          # the founding families never leave
const DECOR_ROOM := 2       # how many times the listed number of each decoration may be put up (their charm is capped by the people, see BEAUTY_EACH)
const GROW_FOOD_DAYS := 0.5 # newcomers only move in when there is a free bed and this many days of food
const STARVE_FIRST := 90.0  # seconds without any food before the first villager leaves...
const STARVE_NEXT := 60.0   # ...and between the ones after
const HOMELESS_DAYS := 1.0  # a villager without a bed camps by the palace for this many days, then leaves
const FOOD_WARN_DAYS := 0.5 # the "food is running out" warning comes when the stores hold less than this
const HOMELESS_NEXT := 60.0
# ---- delivery ----
const WALK := 0.85          # tiles per second on grass (an unhurried walk; faster looks like scurrying)
const ROAD_SPEED := [1.0, 1.3, 1.5, 1.7]   # walking speed on a path of level 1..3
const STOCK_BATCHES := 3    # a work site holds this many finished batches, then stops until someone carries them off
const HANDLE := 2.0         # seconds a porter loses picking up and setting down
const FAR_EFF := 0.7        # below this share of working time, the panel says storage is too far
const FAR_TRIP := 10.0        # seconds from the trees to storage beyond which a lumber camp is "far"
const SLACK := 0.9            # share of a working day left after walking between tasks (keeps the panel's estimate honest)
# ---- felling ----
const CHOP_TIME := 9.0      # seconds to cut one load of logs
const TREE_CHOPS := 3       # loads in one tile of trees before it is cleared (was 6: the land is free twice as soon; a load, and so the wood a minute, is what it was)
const CHOP_RANGE := 9.0     # how far from their camp woodcutters go (tiles)
const SPIRIT_HAPPY := 4.0    # happier for the rest of that day and the next: the whole kampung turned out for a neighbour
const BUTCHER_SECS := 2.6    # a hunter kneeling over the kill to cut and tie one load of meat
const KILL_MEAT := 2.0       # a kill cut up properly gives this much more than one carried off whole used to: the trips
                             #   back and forth take as long again, so a lodge brings in what it always did
## How many loads a kill comes home in: a deer three, small game two.
static func cuts(kind: String) -> int:
	return 3 if kind == "rusa" else 2

const MARK_CHOPS := 1       # loads in a tile the player has marked for clearing: it is felled and dragged off in one go (the land matters there, not the last log)
const MARK_RANGE := 24.0    # how far from their camp woodcutters go for land marked for clearing
const PLANT_RANGE := 11.0   # how far from their nursery the foresters go to replant a clearing (tiles)
const PLANT_TIME := 9.0     # seconds one forester spends setting and watering the saplings of one clearing
const SAPLING_SECS := 70.0  # a replanted clearing is forest again after this long: about a tenth of the wait when left to itself
## Farms whose fruit is seen to set, swell, ripen and be picked with each batch: id -> [fruit mesh, unripe, ripe].
const FRUIT := {"ladang": ["fruit_chilli", Color(0.5, 0.75, 0.2), Color(0.86, 0.13, 0.09)], "kebun": ["fruit_pepper", Color(0.5, 0.72, 0.25), Color(0.86, 0.2, 0.12)]}
## The barter market: any of these for any other, gold included. What is given is worth MARKET_RATE of its ship
## price (a little more at each level of the market), so selling to the ships and filling orders still pay better.
const MARKET := ["emas", "kayu", "padi", "ikan", "daging", "cili", "makanan", "rempah", "timah", "tuak", "ubat", "keris", "tarah", "arang", "serat", "kain", "kain_celup", "baju_kulit"]   # (a workshop good only once it is known)
const MARKET_RATE := [0.0, 0.6, 0.66, 0.72]
const MARKET_LOTS := [10, 50, 100, 500]
const FOREST_EXTRA := 0.1    # what the Fibre Shelter gathers more with forest at its back
const FOREST_TREES := 5      # tiles of trees within four steps of it that count as forest
const REGROW_DAYS := 0.85   # days before an unpaved clearing grows back (about ten minutes with a 12-minute day)
const TIN_FROM := 2         # warriors after this many cost tin to equip
const TIN_TRAIN := 10
# tin needed for a level-3 upgrade
const TIN3 := {"gelanggang": 30, "menara": 15, "kedai": 30, "pelabuhan": 40, "gudang": 20, "tukang": 30, "hospital": 30, "balai": 40, "masjid": 20, "tokong": 20, "kuil": 20}
# who loses a worker first when there are too few villagers (food producers last)
const SHED := ["akademi", "rumah_pelawat", "wayang", "kedai_tuak", "ikan_bakar", "chetti", "pasar", "sekolah", "kedai", "zirah", "gerai_kain", "celup", "tenun", "pondok_serat", "busut", "bangsal", "relau", "tukang", "lihing", "sinseh", "hospital", "tabib", "warung", "perigi", "kebun", "ladang", "lombong", "balak", "semaian", "tukar", "pemburu", "kandang", "jeti", "sawah"]

# The buildings. What the player's villager can do at each comes from deeds.gd by itself; "kind" (one of Deeds.KINDS) says which sort of
# place it is where the other keys do not tell, for instance "kind": "guide" for a tourist centre. See docs/ROLEPLAY.md.
const B := {
	"istana": {"w": 4, "d": 4, "cat": "core", "max": 5, "unique": true, "cost": {}},
	"rumah": {"w": 2, "d": 2, "cat": "basic", "cost": {"kayu": 30}, "unlock": 1, "pop": [0, 4, 6, 9], "lim": [2, 3]},
	"jalan": {"w": 1, "d": 1, "cat": "basic", "cost": {"kayu": 2}, "unlock": 1, "seri": 0, "lim": [120, 40]},
	"tebang": {"w": 1, "d": 1, "cat": "basic", "cost": {}, "unlock": 1, "tool": true},   # not a building: the tool that marks jungle for clearing
	"balak": {"w": 2, "d": 2, "cat": "basic", "cost": {"kayu": 15, "padi": 10}, "unlock": 1, "workers": 2, "fell": true, "out": {"kayu": 10}, "job": "petani", "lim": [1, 1]},
	"semaian": {"w": 2, "d": 2, "cat": "basic", "cost": {"kayu": 10, "padi": 15}, "unlock": 1, "workers": 2, "replant": true, "job": "petani", "lim": [1, 1]},
	"gudang": {"w": 2, "d": 2, "cat": "basic", "cost": {"kayu": 70}, "unlock": 1, "store": [0, 300, 650, 1200], "lim": [0, 1]},
	"perigi": {"w": 1, "d": 1, "cat": "basic", "cost": {"kayu": 25, "emas": 10}, "unlock": 1, "workers": 1, "cycle": 10.0, "out": {"air": 12}, "enough": 200, "job": "petani_f", "lim": [0, 1]},   # tavern: draws water
	"sawah": {"w": 3, "d": 3, "cat": "food", "cost": {"kayu": 20}, "unlock": 1, "workers": 2, "cycle": 16.0, "out": {"padi": 20}, "job": "petani", "lim": [1, 2]},
	"pangkalan": {"w": 2, "d": 2, "cat": "basic", "max": 1, "cost": {"kayu": 30}, "unlock": 1, "water": true, "lim": [2, 1]},   # boats: a boat landing (see Game._lay_ferry)
	"jeti": {"w": 2, "d": 2, "cat": "food", "cost": {"kayu": 40}, "unlock": 1, "workers": 2, "cycle": 12.5, "out": {"ikan": 14}, "water": true, "job": "nelayan", "lim": [0, 1]},
	"pemburu": {"w": 2, "d": 2, "cat": "food", "cost": {"kayu": 50, "padi": 20}, "unlock": 1, "workers": 2, "job": "pemburu", "lim": [0, 1]},
	"kandang": {"w": 2, "d": 2, "cat": "food", "cost": {"kayu": 60, "padi": 40}, "unlock": 2, "workers": 1, "cycle": 18.0, "out": {"daging": 11}, "job": "petani_f", "lim": [0, 1]},
	"kebun": {"w": 3, "d": 2, "cat": "trade", "cost": {"kayu": 80, "emas": 40}, "unlock": 2, "workers": 2, "cycle": 20.0, "out": {"rempah": 10}, "job": "petani_f", "lim": [0, 1]},
	"lombong": {"w": 2, "d": 2, "cat": "trade", "cost": {"kayu": 90, "emas": 40}, "unlock": 2, "workers": 2, "cycle": 22.0, "out": {"timah": 7}, "job": "pelombong", "ore": true, "lim": [0, 1]},
	"kedai": {"w": 2, "d": 3, "cat": "trade", "cost": {"kayu": 150, "emas": 120}, "unlock": 3, "workers": 2, "cycle": 18.0, "in": {"rempah": 5, "padi": 5, "air": 1}, "out": {"emas": 32}, "job": "nyonya", "comm": "cina", "lim": [-1, 1]},
	"tukar": {"w": 2, "d": 2, "cat": "trade", "cost": {"kayu": 60, "emas": 30}, "unlock": 2, "unique": true, "workers": 1, "market": true},
	"pelabuhan": {"w": 3, "d": 3, "cat": "trade", "cost": {"kayu": 250, "emas": 150}, "unlock": 3, "unique": true, "water": true, "sea": true},
	"gelanggang": {"w": 3, "d": 3, "cat": "guard", "cost": {"kayu": 120, "padi": 80, "emas": 50}, "unlock": 2, "unique": true, "troops": [0, 3, 5, 8]},
	"menara": {"w": 1, "d": 1, "cat": "guard", "cost": {"kayu": 60, "emas": 20}, "unlock": 2, "lim": [0, 1], "workers": 1, "shift": [SLEEP_AT, WAKE_AT], "watch": true},   # its guards keep the night watch
	"bomba": {"w": 2, "d": 2, "cat": "guard", "cost": {"kayu": 60, "emas": 20}, "unlock": 2, "lim": [0, 1], "workers": 1},   # the fire watch (Hazard)
	"pelita": {"w": 1, "d": 1, "cat": "decor", "cost": {"kayu": 5, "emas": 5}, "unlock": 1, "seri": 2, "lim": [4, 4]},
	"kelapa": {"w": 1, "d": 1, "cat": "decor", "cost": {"emas": 8}, "unlock": 1, "seri": 2, "lim": [4, 4]},
	"taman": {"w": 2, "d": 2, "cat": "decor", "cost": {"emas": 40}, "unlock": 2, "seri": 6, "serve": {"fun": [0, 6, 9, 12]}, "lim": [0, 1]},
	# ---- play stage: communities, production chains, services ----
	# Keys used below (all optional):
	#   comm    the community whose signature building this is: it welcomes that community and is staffed by them first
	#   faith   a place of worship of that community (its ritual leader stands there; counts for faith and harmony)
	#   any     the recipe also needs ONE of these ingredients (whichever is at hand), on top of everything under "in"
	#   keep    goods the building keeps in stock for its own use, per level-1 (fetched from the stores by its workers)
	#   sell    goods it sells: {resource: units per sale}; "abroad" (Chitty house) or to evening visitors (bazaar)
	#   shift   [from, to] in fractions of a day when its workers are at their posts (default: dawn to D.WORK_END)
	#   serve   service capacity per level: {need: [0, lvl1, lvl2, lvl3]} — how many villagers it looks after
	#   variant a fixed model variant (the two burial grounds are one model, two menu entries; see models_play.gd)
	#   counter finished goods a shop keeps back for its own guests instead of sending them to the stores (per level-1)
	#   enough  the workshop rests once the stores hold this many of its product (unless a Chitty house sells the surplus)
	#   rest    a burial ground: gives the kampung peace of mind (D.FAITH_REST)
	#   door    where people enter, in the footprint's own coordinates (default: the middle of the front edge)
	"rumah_panjang": {"w": 4, "d": 2, "cat": "basic", "cost": {"kayu": 90, "padi": 30}, "unlock": 2, "pop": [0, 10, 14, 18], "comm": "iban", "lim": [-1, 1]},
	"ladang": {"w": 2, "d": 2, "cat": "food", "cost": {"kayu": 25}, "unlock": 1, "workers": 2, "cycle": 18.0, "out": {"cili": 4}, "enough": 150, "job": "petani_f", "lim": [1, 1]},
	"tukang": {"w": 2, "d": 2, "cat": "trade", "cost": {"kayu": 90, "emas": 50}, "unlock": 2, "workers": 2, "cycle": 30.0, "in": {"timah": 5, "kayu": 3, "air": 1}, "out": {"keris": 1}, "enough": 12, "comm": "melayu", "lim": [-1, 1]},
	# the wood chain: logs hewn into timber with wedge and adze (no saws in this century), and burnt to charcoal under earth.
	# "chain": a workshop of the product chains, not offered inside a Cabaran run (Game.offered)
	"bangsal": {"w": 2, "d": 2, "cat": "trade", "cost": {"kayu": 60}, "unlock": 2, "workers": 2, "cycle": 14.0, "in": {"kayu": 4}, "out": {"tarah": 3}, "enough": 80, "chain": "wood", "lim": [-1, 1]},
	"busut": {"w": 2, "d": 2, "cat": "trade", "cost": {"kayu": 40}, "unlock": 2, "workers": 2, "cycle": 24.0, "in": {"kayu": 6}, "out": {"arang": 4}, "enough": 60, "chain": "wood", "lim": [-1, 1]},
	# the cloth chain: fibre from bark and wild plants, spun and woven on a loom tied to a house post, dyed in jars.
	# (The shelter takes nothing in, so it gathers while the player is away, as the farms do; and it works anywhere.)
	"pondok_serat": {"w": 2, "d": 2, "cat": "trade", "cost": {"kayu": 25}, "unlock": 2, "workers": 2, "cycle": 24.0, "out": {"serat": 6}, "enough": 80, "chain": "cloth", "lim": [-1, 1]},
	"tenun": {"w": 2, "d": 2, "cat": "trade", "cost": {"kayu": 70, "emas": 40}, "unlock": 2, "workers": 2, "cycle": 30.0, "in": {"serat": 6}, "out": {"kain": 2}, "enough": 40, "chain": "cloth", "lim": [-1, 1]},
	"celup": {"w": 2, "d": 2, "cat": "trade", "cost": {"kayu": 60, "emas": 50}, "unlock": 3, "workers": 2, "cycle": 24.0, "in": {"kain": 2, "kayu": 1, "air": 2}, "out": {"kain_celup": 2}, "enough": 40, "chain": "cloth", "lim": [-2, 1]},
	# the metal chain: the Smelting House washes the mine's ore, smelts it with charcoal over the twin piston bellows and
	# casts it into small blocks, tied with rattan in tens (the account of 1433). The mine alone goes on as it always did.
	"relau": {"w": 2, "d": 2, "cat": "trade", "cost": {"kayu": 90, "emas": 60}, "unlock": 3, "workers": 2, "cycle": 12.0, "in": {"bijih": 6, "arang": 1}, "out": {"timah": 6}, "chain": "metal", "lim": [-2, 1]},
	# where the three chains meet: buffalo hide over kapok and cloth, a few plates of horn, laced with rattan (Armour).
	# It rests, as the smithy does, once enough sets lie in the stores: no cloth and no tin is used up for nothing.
	"zirah": {"w": 2, "d": 2, "cat": "trade", "cost": {"kayu": 80, "emas": 60}, "unlock": 3, "workers": 2, "cycle": 40.0, "in": {"timah": 2, "kain": 1, "tarah": 1}, "out": {"baju_kulit": 1}, "enough": 12, "chain": "armour", "lim": [-2, 1]},
	"lihing": {"w": 2, "d": 2, "cat": "trade", "cost": {"kayu": 70, "padi": 40}, "unlock": 2, "workers": 2, "cycle": 22.0, "in": {"padi": 6, "air": 2}, "out": {"tuak": 5}, "enough": 80, "comm": "kadazan", "serve": {"fun": [0, 4, 5, 6]}, "lim": [-1, 1]},
	"sinseh": {"w": 2, "d": 2, "cat": "trade", "cost": {"kayu": 110, "emas": 90}, "unlock": 3, "workers": 2, "cycle": 22.0, "in": {"rempah": 4, "air": 1}, "out": {"ubat": 4}, "enough": 40, "comm": "cina", "lim": [-2, 1]},
	"chetti": {"w": 2, "d": 2, "cat": "trade", "cost": {"kayu": 180, "emas": 200}, "unlock": 5, "unique": true, "workers": 1, "cycle": 16.0, "in": {}, "sell": {"keris": 1, "tuak": 5, "ubat": 4, "rempah": 6}, "abroad": true, "out": {"emas": 30}, "comm": "india"},
	"tabib": {"w": 2, "d": 2, "cat": "town", "cost": {"kayu": 40, "emas": 10}, "unlock": 1, "workers": 1, "keep": {"ubat": 6}, "serve": {"health": [0, 10, 16, 24]}, "lim": [1, 0]},
	"warung": {"w": 2, "d": 2, "cat": "town", "cost": {"kayu": 50, "padi": 20}, "unlock": 1, "workers": 2, "cycle": 15.0, "in": {"padi": 4, "cili": 2, "air": 2}, "any": {"ikan": 3, "daging": 3}, "out": {"makanan": 8}, "counter": 8, "shift": [0.25, SUPPER_SHUT], "comm": "india", "serve": {"fun": [0, 8, 8, 9]}, "lim": [0, 1]},
	# the step after the school: scholars whose studies, once done, hold for good (see STUDIES)
	"akademi": {"w": 3, "d": 3, "cat": "town", "cost": {"kayu": 220, "emas": 180, "timah": 20}, "unlock": 4, "unique": true, "workers": 2, "serve": {"learn": [0, 60, 100, 150]}, "study": true},
	# The Visitors' Lodge: stands near the sight of the place only ("sight", see Tours.near_sight). Its workers are the
	# guides: each takes one party of visitors round, who then pay (Tours.PAY); from level 2 they may stay the night.
	"rumah_pelawat": {"w": 3, "d": 3, "cat": "town", "cost": {"kayu": 240, "emas": 160}, "unlock": 4, "unique": true, "workers": 2, "sight": true, "kind": "guide", "seri": 3},
	"sekolah": {"w": 2, "d": 3, "cat": "town", "cost": {"kayu": 90, "emas": 40}, "unlock": 2, "workers": 1, "serve": {"learn": [0, 25, 50, 90]}, "lim": [1, 0]},
	"balai": {"w": 4, "d": 4, "cat": "town", "cost": {"kayu": 300, "padi": 100, "emas": 250}, "unlock": 3, "unique": true, "seri": 5, "serve": {"fun": [0, 20, 30, 40]}},
	"pasar": {"w": 3, "d": 3, "cat": "town", "cost": {"kayu": 160, "emas": 120}, "unlock": 4, "unique": true, "workers": 2, "sell": {"makanan": 1, "tuak": 1, "cili": 1, "ikan": 1, "rempah": 1}, "shift": [0.42, 0.62], "serve": {"fun": [0, 20, 30, 45]}, "door": [0.51, 3.45]},
	#   pour    a drink it serves by the cup from its own jars, in the evening and into the night, to the communities that drink
	"wakaf": {"w": 2, "d": 2, "cat": "town", "cost": {"kayu": 50, "emas": 30}, "unlock": 2, "water": true, "kind": "seat", "seri": 4, "serve": {"fun": [0, 6, 9, 12]}, "lim": [0, 1]},   # seaside pavilion
	# places for play (sports.gd): visited in free time, and where Sports Day (Hari Sukan) holds its contests
	"padang": {"w": 4, "d": 3, "cat": "town", "cost": {"kayu": 120, "emas": 80}, "unlock": 2, "unique": true, "seri": 4, "serve": {"fun": [0, 14, 20, 28]}},   # sports ground
	"sepak_raga": {"w": 2, "d": 2, "cat": "town", "cost": {"kayu": 30, "emas": 15}, "unlock": 1, "seri": 2, "serve": {"fun": [0, 6, 9, 12]}, "lim": [1, 0]},   # sepak raga court
	"sasar": {"w": 3, "d": 2, "cat": "town", "cost": {"kayu": 60, "emas": 30}, "unlock": 2, "seri": 2, "serve": {"fun": [0, 6, 9, 12]}, "lim": [1, 0]},   # target ground
	"tepian": {"w": 2, "d": 2, "cat": "town", "cost": {"kayu": 60, "emas": 30}, "unlock": 2, "water": true, "seri": 3, "serve": {"fun": [0, 8, 12, 16]}, "lim": [1, 0]},   # bathing landing
	"ikan_bakar": {"w": 2, "d": 2, "cat": "town", "cost": {"kayu": 70, "emas": 40}, "unlock": 2, "workers": 1, "water": true, "kind": "stall", "grill": {"ikan": 1}, "shift": [0.45, LATE_SHUT], "serve": {"fun": [0, 8, 12, 16]}, "lim": [0, 1]},   # seaside grill
	# shadow-play stage (wayang kulit): the dalang and his drummer play behind the lit screen from dusk; the kampung
	# sits on the mats before it. Not in the rain: the audience sits in the open.
	"wayang": {"w": 3, "d": 3, "cat": "town", "cost": {"kayu": 90, "emas": 60}, "unlock": 2, "workers": 2, "shift": [0.5, LATE_SHUT], "seri": 3, "serve": {"fun": [0, 12, 18, 24]}, "lim": [0, 1]},
	"kedai_tuak": {"w": 3, "d": 2, "cat": "town", "cost": {"kayu": 80, "emas": 50}, "unlock": 2, "workers": 1, "pour": {"tuak": 10}, "shift": [0.5, LATE_SHUT], "serve": {"fun": [0, 8, 12, 18]}, "lim": [-1, 1]},   # tavern
	"hospital": {"w": 3, "d": 3, "cat": "town", "cost": {"kayu": 200, "emas": 150}, "unlock": 4, "unique": true, "workers": 2, "keep": {"ubat": 12}, "serve": {"health": [0, 25, 45, 75]}},
	"masjid": {"w": 3, "d": 3, "cat": "faith", "cost": {"kayu": 140, "emas": 60}, "unlock": 2, "unique": true, "faith": "melayu", "comm": "melayu", "seri": 3},
	"kaamatan": {"w": 3, "d": 3, "cat": "faith", "cost": {"kayu": 120, "padi": 80}, "unlock": 2, "unique": true, "faith": "kadazan", "comm": "kadazan", "seri": 3},
	"gawai": {"w": 3, "d": 3, "cat": "faith", "cost": {"kayu": 130, "padi": 60}, "unlock": 2, "unique": true, "faith": "iban", "comm": "iban", "seri": 3},
	"tokong": {"w": 3, "d": 3, "cat": "faith", "cost": {"kayu": 160, "emas": 150}, "unlock": 3, "unique": true, "faith": "cina", "comm": "cina", "seri": 3},
	"kuil": {"w": 3, "d": 3, "cat": "faith", "cost": {"kayu": 160, "emas": 150}, "unlock": 3, "unique": true, "faith": "india", "comm": "india", "seri": 3},
	"kubur": {"w": 3, "d": 3, "cat": "faith", "cost": {"kayu": 40, "emas": 30}, "unlock": 2, "unique": true, "variant": 0, "rest": true, "seri": 2},
	"kubur_cina": {"w": 3, "d": 3, "cat": "faith", "cost": {"kayu": 40, "emas": 60}, "unlock": 3, "unique": true, "variant": 1, "rest": true, "seri": 2},
	# the resting grounds of the other communities (ModelsRest; GRAVE_OF says whose each is)
	"kubur_india": {"w": 3, "d": 3, "cat": "faith", "cost": {"kayu": 40, "emas": 60}, "unlock": 3, "unique": true, "variant": 0, "rest": true, "seri": 2},
	"kubur_kadazan": {"w": 3, "d": 3, "cat": "faith", "cost": {"kayu": 40, "padi": 30}, "unlock": 2, "unique": true, "variant": 0, "rest": true, "seri": 2},
	"kubur_iban": {"w": 3, "d": 3, "cat": "faith", "cost": {"kayu": 50, "padi": 20}, "unlock": 2, "unique": true, "variant": 0, "rest": true, "seri": 2},
	# ---- decorations (the pieces of ModelsDecor.CATALOGUE) ----
	#   grp     the tab they stand under (border, garden, street, monument)
	#   beauty  what a piece adds to the fun people have in the kampung (see BEAUTY_FUN)
	"pagar": {"w": 1, "d": 1, "cat": "decor", "grp": "border", "max": 1, "cost": {"kayu": 1}, "unlock": 1, "beauty": 0.1, "lim": [40, 20]},
	"gate": {"w": 1, "d": 1, "cat": "decor", "grp": "border", "max": 1, "cost": {"kayu": 8, "emas": 3}, "unlock": 1, "beauty": 0.5, "lim": [2, 2]},
	"laluan": {"w": 1, "d": 1, "cat": "decor", "grp": "border", "max": 1, "cost": {"kayu": 1, "emas": 1}, "unlock": 1, "beauty": 0.1, "lim": [40, 20]},
	"bunga": {"w": 1, "d": 1, "cat": "decor", "grp": "garden", "max": 1, "cost": {"emas": 6}, "unlock": 1, "beauty": 1.0, "lim": [6, 4]},
	"pokok": {"w": 1, "d": 1, "cat": "decor", "grp": "garden", "max": 1, "cost": {"emas": 8}, "unlock": 1, "beauty": 1.0, "lim": [6, 4]},
	"pasu": {"w": 1, "d": 1, "cat": "decor", "grp": "garden", "max": 1, "cost": {"emas": 8}, "unlock": 1, "beauty": 1.0, "lim": [4, 3]},
	"kebun_mini": {"w": 1, "d": 1, "cat": "decor", "grp": "garden", "max": 1, "cost": {"kayu": 10, "emas": 4}, "unlock": 1, "beauty": 1.0, "lim": [2, 2]},
	"kolam": {"w": 1, "d": 1, "cat": "decor", "grp": "garden", "max": 1, "cost": {"emas": 20}, "unlock": 2, "beauty": 1.5, "lim": [2, 2]},
	"kolam_teratai": {"w": 2, "d": 2, "cat": "decor", "grp": "garden", "max": 1, "cost": {"kayu": 10, "emas": 60}, "unlock": 3, "beauty": 4.0, "lim": [0, 1]},
	"pokok_hujan": {"w": 2, "d": 2, "cat": "decor", "grp": "garden", "max": 1, "cost": {"emas": 50}, "unlock": 2, "beauty": 4.0, "lim": [1, 1]},
	"lampu": {"w": 1, "d": 1, "cat": "decor", "grp": "street", "max": 1, "cost": {"kayu": 8, "emas": 8}, "unlock": 1, "beauty": 1.0, "lim": [6, 4]},
	"bangku": {"w": 1, "d": 1, "cat": "decor", "grp": "street", "max": 1, "cost": {"kayu": 12}, "unlock": 1, "beauty": 1.0, "lim": [4, 3]},
	"tiang_panji": {"w": 1, "d": 1, "cat": "decor", "grp": "street", "max": 1, "cost": {"kayu": 10, "emas": 8}, "unlock": 1, "beauty": 1.0, "lim": [4, 3]},
	"unggun": {"w": 1, "d": 1, "cat": "decor", "grp": "street", "max": 1, "cost": {"kayu": 20}, "unlock": 1, "beauty": 1.0, "lim": [1, 1]},
	"wau": {"w": 1, "d": 1, "cat": "decor", "grp": "street", "max": 1, "cost": {"kayu": 10, "emas": 12}, "unlock": 1, "beauty": 1.0, "lim": [2, 1]},
	"congkak": {"w": 1, "d": 1, "cat": "decor", "grp": "street", "max": 1, "cost": {"kayu": 12, "emas": 8}, "unlock": 1, "beauty": 1.0, "lim": [1, 1]},
	"sangkar_merbok": {"w": 1, "d": 1, "cat": "decor", "grp": "street", "max": 1, "cost": {"kayu": 15, "emas": 12}, "unlock": 2, "beauty": 1.5, "lim": [1, 1]},
	"rumah_merpati": {"w": 1, "d": 1, "cat": "decor", "grp": "street", "max": 1, "cost": {"kayu": 25, "emas": 10}, "unlock": 2, "beauty": 1.5, "lim": [0, 1]},
	"papan_tanda": {"w": 1, "d": 1, "cat": "decor", "grp": "street", "max": 1, "cost": {"kayu": 10, "emas": 4}, "unlock": 1, "beauty": 0.5, "lim": [2, 1]},
	"gerai": {"w": 1, "d": 1, "cat": "decor", "grp": "street", "max": 1, "cost": {"kayu": 30, "emas": 15}, "unlock": 2, "beauty": 1.5, "lim": [1, 1]},
	"kereta_lembu": {"w": 2, "d": 1, "cat": "decor", "grp": "street", "max": 1, "cost": {"kayu": 30, "emas": 10}, "unlock": 2, "beauty": 2.0, "lim": [0, 1]},
	"perahu": {"w": 2, "d": 1, "cat": "decor", "grp": "street", "max": 1, "cost": {"kayu": 30, "emas": 5}, "unlock": 2, "beauty": 2.0, "lim": [0, 1]},
	"tugu_kancil": {"w": 1, "d": 1, "cat": "decor", "grp": "monument", "max": 1, "cost": {"kayu": 20, "emas": 80}, "unlock": 2, "beauty": 4.0, "lim": [0, 1]},
	"tugu_keris": {"w": 1, "d": 1, "cat": "decor", "grp": "monument", "max": 1, "cost": {"kayu": 20, "emas": 100}, "unlock": 3, "beauty": 4.0, "lim": [-1, 1]},
	"tugu_timah": {"w": 1, "d": 1, "cat": "decor", "grp": "monument", "max": 1, "cost": {"emas": 100}, "unlock": 3, "beauty": 4.0, "lim": [-1, 1]},
	"tugu_enggang": {"w": 1, "d": 1, "cat": "decor", "grp": "monument", "max": 1, "cost": {"kayu": 40, "emas": 80}, "unlock": 2, "beauty": 4.0, "lim": [0, 1]},
	"singa_batu": {"w": 1, "d": 1, "cat": "decor", "grp": "monument", "max": 1, "cost": {"emas": 60}, "unlock": 2, "beauty": 2.0, "lim": [0, 2]},
	"kolam_rangoli": {"w": 1, "d": 1, "cat": "decor", "grp": "monument", "max": 1, "cost": {"emas": 15}, "unlock": 1, "beauty": 1.0, "lim": [2, 1]},
	"gong_besar": {"w": 1, "d": 1, "cat": "decor", "grp": "monument", "max": 1, "cost": {"kayu": 30, "emas": 60}, "unlock": 2, "beauty": 3.0, "lim": [0, 1]},
	"pintu_gerbang": {"w": 1, "d": 1, "cat": "decor", "grp": "monument", "max": 1, "cost": {"kayu": 50, "emas": 60}, "unlock": 2, "beauty": 3.0, "lim": [0, 1]},
	"tiang_matahari": {"w": 1, "d": 1, "cat": "decor", "grp": "monument", "max": 1, "cost": {"kayu": 40, "emas": 60}, "unlock": 2, "beauty": 3.0, "lim": [0, 1]},
	"taman_batu": {"w": 2, "d": 2, "cat": "decor", "grp": "monument", "max": 1, "cost": {"emas": 120}, "unlock": 3, "beauty": 6.0, "lim": [-1, 1]},
	"pentas_kecil": {"w": 2, "d": 2, "cat": "decor", "grp": "monument", "max": 1, "cost": {"kayu": 80, "emas": 60}, "unlock": 3, "beauty": 5.0, "lim": [-1, 1]},
	# ---- trophies: each is won in one short run (Cabaran.ALL names it), and stands in the player's own kampung ----
	"rumah_api": {"w": 2, "d": 2, "cat": "decor", "grp": "trophy", "max": 1, "cost": {"kayu": 60, "emas": 60}, "unlock": 1, "beauty": 8.0, "unique": true},
	"taman_rafflesia": {"w": 2, "d": 2, "cat": "decor", "grp": "trophy", "max": 1, "cost": {"kayu": 20, "emas": 60}, "unlock": 1, "beauty": 8.0, "unique": true},
	"tugu_helang": {"w": 2, "d": 2, "cat": "decor", "grp": "trophy", "max": 1, "cost": {"kayu": 20, "emas": 80}, "unlock": 1, "beauty": 8.0, "unique": true},
	"tugu_harimau": {"w": 2, "d": 2, "cat": "decor", "grp": "trophy", "max": 1, "cost": {"kayu": 20, "emas": 80}, "unlock": 1, "beauty": 8.0, "unique": true},
	"tempayan_naga": {"w": 2, "d": 2, "cat": "decor", "grp": "trophy", "max": 1, "cost": {"kayu": 60, "emas": 60}, "unlock": 1, "beauty": 8.0, "unique": true},
	"astaka_juara": {"w": 2, "d": 2, "cat": "decor", "grp": "trophy", "max": 1, "cost": {"kayu": 80, "emas": 120}, "unlock": 1, "beauty": 12.0, "unique": true},
	# decorations: a shrine, a drum, an altar or a memorial of each community
	"datuk_kong": {"w": 1, "d": 1, "cat": "decor", "grp": "monument", "max": 1, "cost": {"kayu": 20, "emas": 60}, "unlock": 2, "beauty": 3.0, "lim": [0, 1]},
	"beduk": {"w": 1, "d": 1, "cat": "decor", "grp": "monument", "max": 1, "cost": {"kayu": 50, "emas": 40}, "unlock": 2, "beauty": 3.0, "lim": [0, 1]},
	"kuil_kecil": {"w": 1, "d": 1, "cat": "decor", "grp": "monument", "max": 1, "cost": {"kayu": 20, "emas": 60}, "unlock": 2, "beauty": 3.0, "lim": [0, 1]},
	"sininggazanak": {"w": 1, "d": 1, "cat": "decor", "grp": "monument", "max": 1, "cost": {"kayu": 50, "emas": 30}, "unlock": 2, "beauty": 3.0, "lim": [0, 1]},
	"pandong": {"w": 1, "d": 1, "cat": "decor", "grp": "monument", "max": 1, "cost": {"kayu": 40, "emas": 40}, "unlock": 2, "beauty": 3.0, "lim": [0, 1]},
	# moving goods: the Log Landing on a river bank, where the woodcutters stack logs for a raft (see Moving). No workers of its own.
	"pangkalan_balak": {"w": 1, "d": 1, "cat": "trade", "max": 1, "cost": {"kayu": 30}, "unlock": 2, "water": true, "chain": "move", "lim": [0, 1]},
	# the cloth stall: one keeper sells the cloth of the kampung by the length, a set of clothes at a time (see ClothStall).
	# It opens in the late morning for whoever is free, and is busiest after work.
	"gerai_kain": {"w": 2, "d": 2, "cat": "trade", "max": 1, "cost": {"kayu": 80, "emas": 80, "tarah": 10}, "unlock": 3, "workers": 1, "keep": {"kain": 6, "kain_celup": 6}, "shift": [0.16, SLEEP_AT], "chain": "cloth", "kind": "shop", "lim": [-2, 1]},
}
## Where each community lays its dead to rest.
const GRAVE_OF := {"melayu": "kubur", "cina": "kubur_cina", "india": "kubur_india", "kadazan": "kubur_kadazan", "iban": "kubur_iban"}
const GRAVES := ["kubur", "kubur_cina", "kubur_india", "kubur_kadazan", "kubur_iban"]
const CATS := ["basic", "food", "trade", "town", "faith", "guard", "decor"]
# (new buildings are appended, so that the old ones keep their places in the thumbnail atlas)
const BOAT_SPEED := 1.6   # boats: a sampan between two landings, against a walk over open ground
const ORDER := ["rumah", "jalan", "tebang", "balak", "semaian", "gudang", "perigi", "sawah", "jeti", "pemburu", "kandang", "kebun", "lombong", "tukar", "kedai", "pelabuhan", "gelanggang", "menara", "pelita", "kelapa", "taman",
	"rumah_panjang", "ladang", "tukang", "lihing", "sinseh", "chetti", "warung", "wakaf", "ikan_bakar", "wayang", "tabib", "sekolah", "akademi", "rumah_pelawat", "balai", "pasar", "hospital",
	"masjid", "kaamatan", "gawai", "tokong", "kuil", "kubur", "kubur_cina",
	"pagar", "gate", "laluan", "bunga", "pokok", "pasu", "kebun_mini", "kolam", "kolam_teratai", "pokok_hujan", "lampu",
	"bangku", "tiang_panji", "unggun", "wau", "congkak", "sangkar_merbok", "rumah_merpati", "papan_tanda", "gerai", "kereta_lembu", "perahu",
	"tugu_kancil", "tugu_keris", "tugu_timah", "tugu_enggang", "singa_batu", "kolam_rangoli", "gong_besar", "pintu_gerbang", "tiang_matahari", "taman_batu", "pentas_kecil",
	"kedai_tuak",   # tavern
	"bomba",
	"kubur_india", "kubur_kadazan", "kubur_iban",
	"pangkalan",   # boats
	"rumah_api", "taman_rafflesia", "tugu_helang", "tugu_harimau", "tempayan_naga", "astaka_juara",   # trophies (Cabaran)
	"datuk_kong", "beduk", "kuil_kecil", "sininggazanak", "pandong",   # decorations
	"padang", "sepak_raga", "sasar", "tepian",   # sports
	"bangsal", "busut",   # the wood chain
	"pondok_serat", "tenun", "celup",   # the cloth chain
	"relau",   # the metal chain
	"pangkalan_balak",   # moving goods
	"zirah",   # the Armourer's Shed
	"gerai_kain"]   # the cloth stall

# ---- decorations ----
const DECOR_GROUPS := ["border", "garden", "street", "monument"]
const OLD_DECOR := {"pelita": "street", "kelapa": "garden", "taman": "garden"}   # the tab of the pieces from before the catalogue
# Decorations add to the "fun" need: at most BEAUTY_FUN (0..1 of the need), reached with BEAUTY_EACH points of beauty per villager.
const BEAUTY_FUN := 0.15
const BEAUTY_EACH := 1.0
const PATH_SPEED := 1.15    # walking speed on a garden path (a road of level 1 gives 1.3)

# ---- the night ----
const DAY_LEN := 720.0      # seconds for a full day (12 minutes at normal speed)
const NIGHT_PACE := 5.0     # how many times faster the hours go by while the whole kampung is asleep (Prefs.quick_night)

# ---- peaceful mode ----
const PEACE_DEFAULT := false # the peaceful setting of a new kampung. Off: it still begins in peace, and tigers and raids start with its first watchtower or silat ground (Game.calm)
const PEACE_THREAT := 0.5   # how much the guard still counts for people's feeling of safety (share of THREAT)
# the tasks about tigers and pirates, in a peaceful kampung
const PEACE_QUESTS := {
	"q_gel": ["q_gel_p", "build", "taman", 1, {"emas": 30}],
	"q_train": ["q_train_p", "stat", "orders", 2, {"padi": 60}],
	"q_tiger": ["q_tiger_p", "stat", "hunts", 40, {"emas": 60}],
	"q_raid": ["q_raid_p", "stat", "trades", 4, {"emas": 200}],
	"q_army": ["q_army_p", "seri", "", 60, {"emas": 300}],
}

# ---- orders: now and then somebody asks for goods ----
# who asks ("home" or "ship"), what, how much at palace level 1, the building the kampung must have for it
const ORDERS := [
	["home", "ikan", 20, "jeti"], ["home", "padi", 30, "sawah"], ["home", "daging", 10, "pemburu"], ["home", "kayu", 25, "balak"],
	["home", "cili", 6, "ladang"], ["home", "makanan", 10, "warung"], ["home", "ubat", 3, "sinseh"],
	["ship", "kayu", 50, "balak"], ["ship", "padi", 50, "sawah"], ["ship", "rempah", 25, "kebun"], ["ship", "timah", 15, "lombong"],
	["ship", "keris", 3, "tukang"], ["ship", "tuak", 12, "lihing"],
	["home", "tarah", 10, "bangsal"], ["ship", "arang", 15, "busut"],
	["ship", "kain", 6, "tenun"], ["ship", "kain_celup", 5, "celup"],
]
const ORDER_MAX := 3                # open at the same time
const ORDER_FROM := 4               # none before this many tasks are done
const ORDER_EVERY := [120.0, 260.0] # seconds between two
const ORDER_GROW := 0.3             # so much more is asked for per palace level
const ORDER_PAY := {"home": 1.3, "ship": 1.6}   # times the ship price of the goods
const ORDER_JOY := 1.5              # happiness for an order filled, fading over a day...
const ORDER_JOY_MAX := 4.5          # ...and the most that several give together
const ORDER_DAYS := 3               # then they have found it elsewhere, no harm done

# ---- the five communities ----
# Every villager belongs to one community and wears its dress ("m" / "f" are costumes in chars.gd).
# faith: their place of worship; leader: the ritual leader who stands there (not a villager, not a worker).
# sig: buildings that are "something of theirs" — once one stands, newcomers of that community start to arrive.
# tuak: whether they drink rice wine (the Malay community does not).
const COMM := ["melayu", "cina", "india", "kadazan", "iban"]
const COMM_INFO := {
	"melayu": {"m": "petani", "f": "petani_f", "faith": "masjid", "leader": "imam", "sig": ["masjid", "tukang"], "tuak": false},
	"cina": {"m": "cina", "f": "cina_f", "faith": "tokong", "leader": "tokong_sami", "sig": ["tokong", "sinseh", "kedai"], "tuak": true},
	"india": {"m": "india", "f": "india_f", "faith": "kuil", "leader": "sami", "sig": ["kuil", "chetti", "warung"], "tuak": true},
	"kadazan": {"m": "kadazan", "f": "kadazan_f", "faith": "kaamatan", "leader": "bobohizan", "sig": ["kaamatan", "lihing"], "tuak": true},
	"iban": {"m": "iban", "f": "iban_f", "faith": "gawai", "leader": "lemambang", "sig": ["gawai", "rumah_panjang"], "tuak": true},
}
# The founding families of each place (Terrain.SITES ids). Old saves, and anywhere not listed, are Malay.
const FOUNDERS := {"melaka": "melayu", "kinabalu": "kadazan", "langkawi": "melayu", "negara": "melayu", "rajang": "iban", "niah": "iban", "kinabatangan": "kadazan", "cameron": "melayu", "redang": "melayu", "chini": "melayu", "bujang": "melayu", "bengoh": "melayu"}
const ARRIVE_TOAST := 45.0  # seconds between "a newcomer has arrived" messages (the first family of a community is always announced)

# ---- what the places of worship do, per level [0, 1, 2, 3] ----
# work: Malay villagers work this much faster (and "seri" prosperity is added) · trade: ships pay this much more, and
# the shophouse and Chitty house earn this much more · spice: spice garden and chilli plot yield · padi: paddy yield ·
# hunt: meat per hunt · guard: warriors hit this much harder.
const EFFECT := {
	"masjid": {"work": [0.0, 0.05, 0.08, 0.10], "seri": [0, 4, 7, 10]},
	"tokong": {"trade": [0.0, 0.08, 0.12, 0.16]},
	"kuil": {"spice": [0.0, 0.10, 0.15, 0.20]},
	"kaamatan": {"padi": [0.0, 0.10, 0.15, 0.20]},
	"gawai": {"hunt": [0.0, 0.10, 0.15, 0.20], "guard": [0.0, 0.10, 0.15, 0.20]},
}
# Harmony (muhibbah): index = how many of the five communities have their place of worship standing.
const HARMONY_HAPPY := [0, 0, 0, 8, 8, 16]   # points of happiness: a bonus at three, a bigger one at all five
const HARMONY_SERI := [0, 0, 0, 6, 6, 15]     # prosperity, likewise

# ---- needs and happiness ----
# Six needs, each 0..1. Happiness (0..100) comes from their weighted mean (HAPPY_BASE is 50, all needs met is 100)
# plus the harmony bonus.
const NEEDS := ["food", "health", "faith", "learn", "fun", "safety"]
const NEED_W := {"food": 1.0, "health": 1.0, "faith": 1.0, "learn": 0.7, "fun": 1.0, "safety": 0.8}
const NEED_ICON := {"food": "food", "health": "health", "faith": "faith", "learn": "learn", "fun": "fun", "safety": "shield"}
# The weighted mean of a plain hamlet (rice, fish and game in the stores, nobody to fear, nothing else) counts as
# happiness 50, so that only real trouble - hunger, sickness, raiders - makes a kampung sad.
const HAPPY_BASE := 0.28
const HAPPY_WORK := 0.10    # work speed runs from -10 % (happiness 0) to +10 % (happiness 100)
const HAPPY_TAX := 0.10     # tax likewise
const HAPPY_GROW := 0.25    # newcomers come this much sooner (or later)
# food variety: each kind of raw food in the stores, chilli, and above all cooked meals
const VARIETY_RAW := 0.15   # per kind of raw food in stock (three kinds)
const VARIETY_CILI := 0.10
const MEAL_FULL := 0.25      # the cooked-meal part of the food need is full when a quarter of what is eaten is cooked
const VARIETY_MEAL := 0.45  # for cooked meals from the warung (see MEAL_FULL)
# health: a healthy kampung starts at HEALTH_BASE; healers add up to HEALTH_CARE (capacity / villagers); medicine in
# stock adds HEALTH_UBAT; every sick villager takes away HEALTH_SICK times their share of the people
const HEALTH_BASE := 0.4
const HEALTH_CARE := 0.4
const HEALTH_UBAT := 0.2
const HEALTH_SICK := 1.5
const SICK_CHECK := 25.0    # seconds between chances that someone falls ill
const SICK_RATE := 0.007    # chance per check and per villager, times (1.3 - health)
const SICK_HOME := 110.0    # seconds resting at home with no healer...
const SICK_TABIB := 60.0    # ...on the healer's couch...
const SICK_WARD := 40.0     # ...in an infirmary bed
## A warrior struck down in a fight is out of it for days: least in an infirmary bed, longer on the healer's couch,
## longest with no bed at all (sitting it out at the arena). Medicine cuts what is left, as for the sick. The beds
## are the same ones the sick lie in, so a hard fight needs room in the infirmary.
## What the academy's scholars work out, one study at a time. days: how long two scholars take at level 1 (the
## academy's level and how many are at their desks change that); v: what it is worth for good once it is done.
##   almanac: fields, farms and gardens bear more     physic: the sick and the wounded mend sooner
##   ledger: more tax                                 charts: better prices at the shop, the chetti and the barter market
##   arms: warriors and watchtowers strike harder
const STUDIES := {
	"almanac": {"days": 1.5, "v": 0.1, "icon": "padi"},
	"physic": {"days": 1.5, "v": 0.25, "icon": "health"},
	"ledger": {"days": 2.0, "v": 0.1, "icon": "tax"},
	"charts": {"days": 2.0, "v": 0.08, "icon": "trade"},
	"arms": {"days": 3.0, "v": 0.2, "icon": "shield"},
}
const STUDY_ORDER := ["almanac", "physic", "ledger", "charts", "arms"]
const WOUND_WARD := 1.5 * 720.0
const WOUND_TABIB := 2.5 * 720.0
const WOUND_ALONE := 4.0 * 720.0
const SICK_UBAT := 0.5      # one dose of medicine cuts what is left of the cure to this share
# faith: the share of villagers whose own community has its place of worship (x FAITH_SHARE), plus FAITH_REST when
# a burial ground gives the families somewhere to remember their dead
const FAITH_SHARE := 0.9
const FAITH_REST := 0.1
# fun: places for the evening (D.B "serve" fun) against villagers, plus FUN_TUAK when rice wine is in the stores
# (scaled by the share of villagers who drink it)
const FUN_PLACES := 0.85
const FUN_TUAK := 0.15
# safety: warriors (x1, +KERIS_ATK when they carry a keris), towers (0.5 + 0.5 per level) and the two fighting heroes,
# against a threat that grows with the palace: THREAT[palace level]; no threat, no worry
const THREAT := [0, 0, 4, 6, 8, 10]
const CALM := [1.0, 1.0, 0.6, 0.4, 0.2, 0.0]   # how safe people feel with nobody on guard, by palace level (a market town is not in a panic the day it is founded)
const KERIS_ATK := 0.25     # a warrior with a keris hits this much harder
const ARMOUR_ATK := [0.0, 0.25, 0.5]   # ... and so much harder in cloth, in hide armour, in a coat from across the sea (Armour)
const ARMOUR_GUARD := 0.25   # what each armoured warrior adds to the defence, as each keris does
const COATS_MOST := 3        # plated coats a kampung ever has: they stay rare
const COAT_GOLD := 90
const COAT_PALACE := 4       # the palace level from which a ship may bring one
# ---- shops and carriers ----
const CARRY := 24.0         # the most a villager carries when fetching ingredients
const WARUNG_PRICE := 2.0   # gold a guest pays for a meal at the warung
const GRILL_PRICE := 3.0    # seaside grill: gold a guest pays for a grilled fish (one fish from the stores)
const CUP_PRICE := 3.0      # tavern: gold a guest pays for a cup of rice wine (one unit of tuak)
const CUPS_MAX := 2         # tavern: cups one guest drinks in an evening
const WATER_JAR := 2.0      # tavern: a workshop's water jar holds this many times the usual store of an ingredient, so that few trips go for water
const WATER_GIFT := 120.0   # tavern: water a kampung saved before there was any finds in its stores
const PASAR_MARKUP := 1.5   # the night bazaar sells at this many times the ship price
const PASAR_STOCK := 8.0    # units of each good a bazaar keeps on its tables at level 1
const CHETTI_MARKUP := 1.3  # the Chitty merchant sells abroad at this many times the ship price (+0.1 per level above 1)
# what the Chitty merchant leaves in the stores: only the surplus above this is sold abroad
const CHETTI_KEEP := {"keris": 6.0, "tuak": 30.0, "ubat": 30.0, "rempah": 150.0}
# what a full ship pays for one unit (gold); the bazaar and the Chitty house build on these
const PRICE := {"rempah": 3.2, "timah": 3.0, "daging": 1.1, "ikan": 0.8, "padi": 0.55, "kayu": 0.45, "cili": 0.9, "makanan": 1.6, "tuak": 2.4, "keris": 26.0, "ubat": 4.0,
	"tarah": 1.0, "arang": 1.2,   # (four logs, 1.8 of gold, make three beams, 3.0; six logs, 2.7, make four charcoal, 4.8)
	"serat": 0.7, "kain": 5.0, "kain_celup": 7.5, "baju_kulit": 22.0}   # (six fibre, 4.2, make two cloths, 10.0; two cloths and a log, 10.45, make two dyed, 15.0)

# ---- the cloth stall ----
## What it sells, by the grade of the set that is made of it (Outfits.GRADES): plain, dyed and fine cloth, and what one length
## costs whoever buys it. Fine cloth is no good of the stores (it is not in RES): it lies at a Cloth Stall and nowhere else.
const STALL_GOODS: Array[String] = ["kain", "kain_celup", "kain_halus"]
const STALL_GOLD: Array[int] = [6, 10, 24]
const FINE_ROOM := 4        # lengths of fine cloth a stall has room for
const FINE_FOR := 2         # bolts of dyed cloth that a ship's trader gives one bolt of it for
const DRESSED_HAPPY := 5.0  # happiness when every grown-up owns a fine set ...
const DRESSED_WORTH: Array[float] = [0.4, 0.7, 1.0]   # ... and what a plain, a good and a fine one count

# ---- the better way: raw still works, refined is better ----
## A workshop, or the builders ("build": every cost of a building, a raising, a path or a mending), may know a better
## way of working. It is taken whenever what it asks for is at hand, and silently left for the usual way when not:
## nothing ever waits for it. Not on a short run (Ways.on). The keys, all optional:
##   swap   {good: [better good, how many of it stand for one]}  the better good is used in place of the other
##   keep   {good: n}   so much of a good is left in the stores whatever is paid (builders only)
##   out    {good: n}   what a batch gives this way, in place of "out"
##   cycle  the seconds a batch takes this way
##   needs  a building that must stand for it
##   manned a building that must stand, have somebody at work in it and be whole (not alight, flooded or being mended)
##   ahead  {good: n}   it is left for the usual way while so much of what it makes lies unused in the kampung
## Hewn timber goes twice as far as logs in anything that is built, and the builders keep 20 beams back for what
## only beams will do. A smithy with charcoal burns two of it in place of three logs and forges a third faster. A mine
## sends ore to a Smelting House that is at work, eleven a batch for its seven of tin, and the house makes a block of
## every one: but only while the ore is being used. When ORE_AHEAD of it lies about unsmelted (no charcoal, say), or
## the house stands empty or burns, the mine casts its own tin again as it always did: no kampung is ever left
## without tin by this. Weavers with a Harbour get cotton thread
## off the ships and make three cloths of a batch, not two.
const ORE_AHEAD := 44.0
const BETTER := {
	"build": {"swap": {"kayu": ["tarah", 0.5]}, "keep": {"tarah": 20.0}},
	"tukang": {"swap": {"kayu": ["arang", 2.0 / 3.0]}, "cycle": 20.0},
	"lombong": {"out": {"bijih": 11}, "manned": "relau", "ahead": {"bijih": ORE_AHEAD}},
	"tenun": {"out": {"kain": 3}, "needs": "pelabuhan"},   # cotton thread off the ships, which the weavers fetch: three cloths, not two
}

# Requirements to raise the palace to level index+1
const ISTANA := [
	{},
	{},
	{"cost": {"kayu": 150, "padi": 150}, "pop": 8},
	{"cost": {"kayu": 400, "padi": 300, "emas": 200}, "pop": 16},
	{"cost": {"kayu": 900, "emas": 800, "rempah": 200, "timah": 80}, "pop": 26},
	{"cost": {"kayu": 1800, "emas": 2500, "rempah": 600, "timah": 250}, "pop": 38},
]

const HEROES := {
	"timah": {"kind": "timah", "unlock": "start", "per": 4},
	"jaafar": {"kind": "jaafar", "unlock": "pemburu", "per": 5},
	"awang": {"kind": "awang", "unlock": "gelanggang", "per": 5},
	"meilan": {"kind": "nyonya", "unlock": "kedai", "per": 5},
	"nakhoda": {"kind": "nakhoda", "unlock": "pelabuhan", "per": 3},
	"laksamana": {"kind": "laksamana", "unlock": "istana4", "per": 5},
	"jaga": {"kind": "jaga", "unlock": "bomba", "per": 5},   # captain of the fire watch: every rescue goes faster
}
const HERO_ORDER := ["timah", "jaafar", "awang", "meilan", "nakhoda", "laksamana", "jaga"]
const HERO_MAX := 20

# id, kind of check, argument(s), reward
const QUESTS := [
	["q_balak", "build", "balak", 1, {"padi": 30, "emas": 10}],   # wood first, then room: the first guide (Tutor) leads through these in this order
	["q_buka", "stat", "opened", 1, {"kayu": 20}],
	["q_sawah", "build", "sawah", 1, {"kayu": 30}],
	["q_rumah", "build", "rumah", 2, {"padi": 30}],
	["q_pop", "pop", "", 8, {"kayu": 40, "emas": 10}],
	["q_perigi", "build", "perigi", 1, {"kayu": 30, "emas": 10}],   # tavern
	["q_pemburu", "build", "pemburu", 1, {"emas": 15}],
	["q_hunt", "stat", "hunts", 3, {"emas": 20, "padi": 30}],
	["q_jeti", "build", "jeti", 1, {"kayu": 40}],
	["q_ist2", "istana", "", 2, {"emas": 60, "kayu": 60}],
	["q_up", "stat", "upgrades", 2, {"emas": 20, "kayu": 30}],   # (after the palace: before it is raised nothing else can be)
	["q_gel", "build", "gelanggang", 1, {"emas": 30}],
	["q_train", "troops", "", 2, {"padi": 60}],
	["q_tiger", "stat", "tigers", 1, {"emas": 60}],
	["q_kebun", "build", "kebun", 1, {"emas": 40}],
	["q_hero", "herolvl", "", 3, {"emas": 50}],
	["q_gudang", "build", "gudang", 1, {"kayu": 80}],
	["q_lombong", "build", "lombong", 1, {"emas": 60}],
	["q_ist3", "istana", "", 3, {"emas": 150, "rempah": 30}],
	["q_pel", "build", "pelabuhan", 1, {"emas": 80}],
	["q_trade", "stat", "trades", 2, {"emas": 100}],
	["q_kedai", "build", "kedai", 1, {"rempah": 40}],
	["q_raid", "stat", "raids", 1, {"emas": 200}],
	["q_decor", "seri", "", 20, {"emas": 120}],
	["q_ist4", "istana", "", 4, {"emas": 400}],
	["q_army", "troops", "", 6, {"emas": 300}],
	["q_rich", "have", "emas", 2000, {"rempah": 200}],
	["q_ist5", "istana", "", 5, {"emas": 2000}],
	# ---- chapter two: the communities, the workshops and the evening ----
	# new kinds of check: "sig" (signature buildings of any community), "comm" (communities living here),
	# "faith" (places of worship standing), "happy" (happiness)
	["q_sig", "sig", "", 1, {"emas": 60, "padi": 60}],
	["q_comm2", "comm", "", 2, {"emas": 80}],
	["q_ladang", "build", "ladang", 1, {"kayu": 60}],
	["q_meal", "stat", "meals", 60, {"emas": 100}],
	["q_tabib", "build", "tabib", 1, {"emas": 60}],
	["q_sekolah", "build", "sekolah", 1, {"emas": 80}],
	["q_faith", "faith", "", 1, {"emas": 120}],
	["q_keris", "stat", "keris", 5, {"emas": 150}],
	["q_balai", "build", "balai", 1, {"emas": 200}],
	["q_harmony3", "faith", "", 3, {"emas": 300}],
	["q_pasar", "build", "pasar", 1, {"emas": 200}],
	["q_happy", "happy", "", 80, {"emas": 400}],
	["q_harmony5", "faith", "", 5, {"emas": 1500}],
	["q_fest", "stat", "fests", 8, {"emas": 500}],  # fest
	# ---- chapter three: a kampung to live in. Nothing to fight and little to build: the years go by. ----
	["q_wed", "stat", "weddings", 2, {"emas": 200}],
	["q_orders", "stat", "orders", 10, {"emas": 300}],
	["q_seri60", "seri", "", 60, {"emas": 300}],
	["q_pop60", "pop", "", 60, {"emas": 400}],
	["q_births", "stat", "births", 3, {"emas": 400}],
	["q_fest16", "stat", "fests", 16, {"emas": 600}],
	["q_seri120", "seri", "", 120, {"emas": 800}],
	["q_happy95", "happy", "", 95, {"emas": 800}],
	["q_pop90", "pop", "", 90, {"emas": 1000}],
	["q_fest30", "stat", "fests", 30, {"emas": 1500}],
	# ---- after everything else, and only if one likes: the wood chain ----
	["q_tarah", "stat", "hewn", 1, {"emas": 40}],
	["q_timah", "stat", "cast", 1, {"emas": 40}],   # the metal chain: the first block from a Smelting House
	["q_zirah", "stat", "armour", 1, {"emas": 40}],   # the first set of hide armour
	["q_dress", "stat", "dressed", 10, {"emas": 40}],   # the cloth stall: ten people in a set of their own
]

static func is_decor(id: String) -> bool:
	return B[id].has("grp")

## Pieces that take their shape from their neighbours; pieces that lie flat; pieces people walk over or through; the ones that
## stand over a path.
static func joins(id: String) -> bool:
	return id == "pagar" or id == "gate" or id == "laluan"

static func flat(id: String) -> bool:
	return is_decor(id) and Later.of("models_decor").CATALOGUE[id].get("flat", false)

static func passable(id: String) -> bool:
	return is_decor(id) and Later.of("models_decor").CATALOGUE[id].get("pass", false)

static func spans(id: String) -> bool:
	return id == "gate" or id == "pintu_gerbang"

## Does a piece reach out to a neighbour of this kind?
static func joined(id: String, other: String) -> bool:
	return other == "gate" or other == "pagar" and id != "laluan" or id == "laluan" and other == "laluan"

## Laid by dragging, like a road.
static func paints(id: String) -> bool:
	return id == "jalan" or id == "pagar" or id == "laluan" or id == "tebang"

## The buildings that produce a kind of goods, in build-menu order (hunters bring meat without an "out" of their own).
static func makers(r: String) -> Array:
	var out: Array = []
	for id: String in ORDER:
		if B.has(id) and ((B[id].get("out", {}) as Dictionary).has(r) or (r == "daging" and id == "pemburu")):
			out.append(id)
		elif (BETTER.get(id, {}).get("out", {}) as Dictionary).has(r):   # (made there the better way only: ore at the mine)
			out.append(id)
	return out

## Entries of the build menu that are tools: nothing is built, the land is told what to become.
static func tool(id: String) -> bool:
	return B[id].get("tool", false)

static func decor_group(id: String) -> String:
	return B[id].get("grp", OLD_DECOR.get(id, "garden"))

static func size(id: String) -> Vector2i:
	return Vector2i(B[id]["w"], B[id]["d"])

static func max_lvl(id: String) -> int:
	return B[id].get("max", MAX_LVL)

## Cost to build (lvl 0) or to upgrade from lvl to lvl+1.
static func cost(id: String, lvl: int) -> Dictionary:
	if id == "istana":
		return (ISTANA[lvl + 1] as Dictionary).get("cost", {}) if lvl + 1 < ISTANA.size() else {}
	var base: Dictionary = B[id]["cost"]
	if lvl == 0:
		return base
	var out := {}
	for k: String in base:
		out[k] = int(round(float(base[k]) * (1.2 + lvl * 1.3) / 5.0)) * 5
	out["emas"] = int(out.get("emas", 0)) + (3 if id == "jalan" else (10 if B[id]["cat"] == "decor" else 25)) * lvl * lvl
	if lvl == 2 and TIN3.has(id):
		out["timah"] = int(TIN3[id])
	return out

## Worker places at a level: the base number, plus one for each level above the first.
## Buildings that hold the town's common stores: goods dropped here are counted in the top bar,
## and carriers may take goods out of them for a workshop.
const STORES := ["istana", "gudang"]

## Per-day rules turned into seconds with the sky's day length (so changing DaySky.DAY_LEN needs no edit here).
static func regrow_secs() -> float:
	return REGROW_DAYS * DAY_LEN

static func homeless_secs() -> float:
	return HOMELESS_DAYS * DAY_LEN

static func is_store(id: String) -> bool:
	return id in STORES

## When a building's workers are at their posts: [from, to] in fractions of a day (the sky's clock).
static func shift(id: String) -> Array:
	return B[id].get("shift", [WAKE_AT, WORK_END])

## Share of a day its workers are at their posts.
static func shift_frac(id: String) -> float:
	var s := shift(id)
	return fposmod(float(s[1]) - float(s[0]), 1.0)

## True at time t (0..1) for a building's shift.
static func in_shift(id: String, t: float) -> bool:
	var s := shift(id)
	var a := float(s[0])
	var b := float(s[1])
	return (t >= a and t < b) if a <= b else (t >= a or t < b)

## How many villagers a building looks after for a need at a level (0 if it does not serve that need).
static func serve(id: String, need: String, lvl: int) -> int:
	var sv: Dictionary = B[id].get("serve", {})
	return int((sv[need] as Array)[lvl]) if sv.has(need) else 0

## What a place of worship gives at a level: {effect: amount} (see EFFECT).
static func effects(id: String, lvl: int) -> Dictionary:
	var out := {}
	for k: String in EFFECT.get(id, {}):
		out[k] = (EFFECT[id][k] as Array)[lvl]
	return out

## The community that founds a kampung at a place (Terrain.SITES id).
static func founder(site: String) -> String:
	return FOUNDERS.get(site, "melayu")

## Premises where rice wine is made or poured are not halal.
static func halal(id: String) -> bool:
	var def: Dictionary = B[id]
	return not (def.has("pour") or (def.get("out", {}) as Dictionary).has("tuak"))

## May somebody of this community work there? Muslims (the communities that do not drink: COMM_INFO "tuak") never
## work at premises that are not halal.
static func may_work(comm_id: String, id: String) -> bool:
	return halal(id) or bool(COMM_INFO[comm_id]["tuak"])

static func slots(id: String, lvl: int) -> int:
	var base := int(B[id].get("workers", 0))
	return base + maxi(0, lvl - 1) if base > 0 else 0

## What one finished batch (or one load of logs / one hunt) is worth at a level, before bonuses.
## Full crews at each level give 1.0 / 1.6 / 2.4 times the level-1 output, as before.
static func level_mult(lvl: int) -> float:
	return float(LVL_OUT[lvl])

## Share of a full crew's output that one hunter or woodcutter brings in per trip at a level.
static func per_worker(id: String, lvl: int) -> float:
	return float(LVL_OUT[lvl]) * float(B[id]["workers"]) / float(slots(id, lvl))

## How many of a building the settlement may have at a palace level (-1 = not yet).
static func limit(id: String, ist: int) -> int:
	var def: Dictionary = B[id]
	if def.get("unique", false):
		return 1
	var lim: Array = def.get("lim", [1, 1])
	var n := maxi(0, int(lim[0]) + int(lim[1]) * ist)
	return n * DECOR_ROOM if def.has("grp") else n   # decorations: room to make the kampung one's own

static func hero_cost(lvl: int) -> Dictionary:
	return {"emas": 25 * lvl + 8 * lvl * lvl, "padi": 20 * lvl}
