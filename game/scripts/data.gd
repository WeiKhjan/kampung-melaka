class_name D
extends RefCounted
## Game data: resources, buildings, heroes, quests.

const RES := ["padi", "ikan", "daging", "kayu", "rempah", "emas"]
const FOOD := ["padi", "ikan", "daging"]
const MAX_LVL := 3
const EAT := 1.4            # food each villager eats per minute
const LVL_OUT := [0.0, 1.0, 1.6, 2.4]

const B := {
	"istana": {"w": 4, "d": 4, "cat": "core", "max": 5, "unique": true, "cost": {}},
	"rumah": {"w": 2, "d": 2, "cat": "basic", "cost": {"kayu": 30}, "unlock": 1, "pop": [0, 4, 6, 9], "lim": [2, 3]},
	"balak": {"w": 2, "d": 2, "cat": "basic", "cost": {"kayu": 15, "padi": 10}, "unlock": 1, "workers": 2, "cycle": 22.0, "out": {"kayu": 10}, "job": "petani", "lim": [1, 1]},
	"gudang": {"w": 2, "d": 2, "cat": "basic", "cost": {"kayu": 70}, "unlock": 1, "store": [0, 300, 650, 1200], "lim": [0, 1]},
	"perigi": {"w": 1, "d": 1, "cat": "basic", "cost": {"kayu": 25, "emas": 10}, "unlock": 2, "lim": [0, 1]},
	"sawah": {"w": 3, "d": 3, "cat": "food", "cost": {"kayu": 20}, "unlock": 1, "workers": 2, "cycle": 34.0, "out": {"padi": 16}, "job": "petani", "lim": [1, 2]},
	"jeti": {"w": 2, "d": 2, "cat": "food", "cost": {"kayu": 40}, "unlock": 1, "workers": 2, "cycle": 26.0, "out": {"ikan": 10}, "water": true, "job": "nelayan", "lim": [0, 1]},
	"pemburu": {"w": 2, "d": 2, "cat": "food", "cost": {"kayu": 50, "padi": 20}, "unlock": 1, "workers": 2, "job": "pemburu", "lim": [0, 1]},
	"kandang": {"w": 2, "d": 2, "cat": "food", "cost": {"kayu": 60, "padi": 40}, "unlock": 2, "workers": 1, "cycle": 38.0, "out": {"daging": 7}, "job": "petani_f", "lim": [0, 1]},
	"kebun": {"w": 3, "d": 2, "cat": "trade", "cost": {"kayu": 80, "emas": 40}, "unlock": 2, "workers": 2, "cycle": 40.0, "out": {"rempah": 8}, "job": "petani_f", "lim": [0, 1]},
	"kedai": {"w": 2, "d": 3, "cat": "trade", "cost": {"kayu": 150, "emas": 120}, "unlock": 3, "workers": 2, "cycle": 36.0, "in": {"rempah": 4, "padi": 4}, "out": {"emas": 24}, "job": "nyonya", "lim": [-1, 1]},
	"pelabuhan": {"w": 3, "d": 3, "cat": "trade", "cost": {"kayu": 250, "emas": 150}, "unlock": 3, "unique": true, "water": true, "sea": true},
	"gelanggang": {"w": 3, "d": 3, "cat": "guard", "cost": {"kayu": 120, "padi": 80, "emas": 50}, "unlock": 2, "unique": true, "troops": [0, 3, 5, 8]},
	"menara": {"w": 1, "d": 1, "cat": "guard", "cost": {"kayu": 60, "emas": 20}, "unlock": 2, "lim": [0, 1]},
	"jalan": {"w": 1, "d": 1, "cat": "decor", "cost": {"kayu": 2}, "unlock": 1, "seri": 0, "lim": [200, 0]},
	"pelita": {"w": 1, "d": 1, "cat": "decor", "cost": {"kayu": 5, "emas": 5}, "unlock": 1, "seri": 2, "lim": [4, 4]},
	"kelapa": {"w": 1, "d": 1, "cat": "decor", "cost": {"emas": 8}, "unlock": 1, "seri": 2, "lim": [4, 4]},
	"taman": {"w": 2, "d": 2, "cat": "decor", "cost": {"emas": 40}, "unlock": 2, "seri": 6, "lim": [0, 1]},
}
const CATS := ["basic", "food", "trade", "guard", "decor"]
const ORDER := ["rumah", "balak", "gudang", "perigi", "sawah", "jeti", "pemburu", "kandang", "kebun", "kedai", "pelabuhan", "gelanggang", "menara", "jalan", "pelita", "kelapa", "taman"]

# Requirements to raise the palace to level index+1
const ISTANA := [
	{},
	{},
	{"cost": {"kayu": 150, "padi": 150}, "pop": 8},
	{"cost": {"kayu": 400, "padi": 300, "emas": 200}, "pop": 16},
	{"cost": {"kayu": 900, "emas": 800, "rempah": 200}, "pop": 26},
	{"cost": {"kayu": 1800, "emas": 2500, "rempah": 600}, "pop": 38},
]

const HEROES := {
	"timah": {"kind": "timah", "unlock": "start", "per": 4},
	"jaafar": {"kind": "jaafar", "unlock": "pemburu", "per": 5},
	"awang": {"kind": "awang", "unlock": "gelanggang", "per": 5},
	"meilan": {"kind": "nyonya", "unlock": "kedai", "per": 5},
	"nakhoda": {"kind": "nakhoda", "unlock": "pelabuhan", "per": 3},
	"laksamana": {"kind": "laksamana", "unlock": "istana4", "per": 5},
}
const HERO_ORDER := ["timah", "jaafar", "awang", "meilan", "nakhoda", "laksamana"]
const HERO_MAX := 20

# id, kind of check, argument(s), reward
const QUESTS := [
	["q_sawah", "build", "sawah", 1, {"kayu": 30}],
	["q_rumah", "build", "rumah", 2, {"padi": 30}],
	["q_balak", "build", "balak", 1, {"padi": 30, "emas": 10}],
	["q_pop", "pop", "", 8, {"kayu": 40, "emas": 10}],
	["q_pemburu", "build", "pemburu", 1, {"emas": 15}],
	["q_hunt", "stat", "hunts", 3, {"emas": 20, "padi": 30}],
	["q_jeti", "build", "jeti", 1, {"kayu": 40}],
	["q_up", "stat", "upgrades", 1, {"emas": 20, "kayu": 30}],
	["q_ist2", "istana", "", 2, {"emas": 60, "kayu": 60}],
	["q_gel", "build", "gelanggang", 1, {"emas": 30}],
	["q_train", "troops", "", 2, {"padi": 60}],
	["q_tiger", "stat", "tigers", 1, {"emas": 60}],
	["q_kebun", "build", "kebun", 1, {"emas": 40}],
	["q_hero", "herolvl", "", 3, {"emas": 50}],
	["q_gudang", "build", "gudang", 1, {"kayu": 80}],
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
]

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
	return out

## How many of a building the settlement may have at a palace level (-1 = not yet).
static func limit(id: String, ist: int) -> int:
	var def: Dictionary = B[id]
	if def.get("unique", false):
		return 1
	var lim: Array = def.get("lim", [1, 1])
	return maxi(0, int(lim[0]) + int(lim[1]) * ist)

static func hero_cost(lvl: int) -> Dictionary:
	return {"emas": 25 * lvl + 8 * lvl * lvl, "padi": 20 * lvl}
